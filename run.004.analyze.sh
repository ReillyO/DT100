#!/bin/bash

# note that analysis expects Python3 to be installed and available
# Script will:
#  - from all: catalogue systems that completed
#  - from complete: use DOCK Tanimoto sim score determine if any have sim=1.0
#    - if yes, collect all 1.0 molecules and their ranks
#    - if no, report highest Tanimoto sim and report R-Samf
#  - from reconstructed: 
#    - if highest-ranked is also reconstructed, R-Succ and keep all for poserep
#    - if highest-rank is not reconstructed, R-Scof
#  - from poserep:
#    - analyze pose collection for Succ/Scof/Samf

# assumes pose reproduction (step 003) has been run successfully
# (script will note if any systems appear to have suffered errors)

# set some paths
dockdir="${DT_DOCKHOME}/bin/"
rootdir="${DT_MAINDIR}"
sysdir="${DT_SYSDIR}"
paramdir="${rootdir}/zzz.parameters"
scriptdir="${rootdir}/zzz.scripts"
rmsddir="${rootdir}/zzz.rmsds"
anldir="${rootdir}/zzz.analysis"
dtpref="DT${DT_MODE}"

seeds=(1 2 3 4 5 6 7 8 9 10)

if [ -s ${anldir} ]; then rm -r ${anldir}; fi
mkdir ${anldir}
echo "Case,Result" >> ${anldir}/per_case_result.csv

rmsd_dump_file="${anldir}/all_rmsds.csv"
tan_dump_file="${anldir}/all_tan.csv"

while read system; do
	if [ -e ${sysdir}/${system}/004.analysis ]; then rm -r ${sysdir}/${system}/004.analysis; fi
	mkdir ${sysdir}/${system}/004.analysis
	cd ${sysdir}/${system}/004.analysis
	cp ${sysdir}/${system}/001.files/${system}.lig.am1bcc.mol2 ./

	touch incomplete.csv
	touch complete.csv

	for seed in ${seeds[@]}; do
                if [ ! -e ${sysdir}/${system}/003.de_novo_fl_seed${seed} ]; then continue; fi
		seedlabel="seed${seed}"
		if [ ! -s ${sysdir}/${system}/003.de_novo_fl_seed${seed}/${system}_out.completed.denovo_build.mol2 ]; then
			echo "${system}_${seedlabel} incomplete"
			echo "${system}_${seedlabel},12345678.0" >> ${rmsd_dump_file}
			echo "${system}_${seedlabel},-1.0" >> ${tan_dump_file}
		else

			cat <<EOF> tan_sim.in
conformer_search_type                                        rigid
use_internal_energy                                          no
ligand_atom_file                                             ${sysdir}/${system}/003.de_novo_fl_seed${seed}/${system}_out.completed.denovo_build.mol2
limit_max_ligands                                            no
skip_molecule                                                no
read_mol_solvation                                           no
calculate_rmsd                                               yes
use_rmsd_reference_mol                                       yes
rmsd_reference_filename                                      ${system}.lig.am1bcc.mol2
use_database_filter                                          no
orient_ligand                                                no
bump_filter                                                  no
score_molecules                                              yes
contact_score_primary                                        no
grid_score_primary                                           no
gist_score_primary                                           no
multigrid_score_primary                                      no
dock3.5_score_primary                                        no
continuous_score_primary                                     no
footprint_similarity_score_primary                           no
pharmacophore_score_primary                                  no
hbond_score_primary                                          no
internal_energy_score_primary                                no
descriptor_score_primary                                     yes
descriptor_use_grid_score                                    no
descriptor_use_multigrid_score                               no
descriptor_use_continuous_score                              no
descriptor_use_footprint_similarity                          no
descriptor_use_pharmacophore_score                           no
descriptor_use_tanimoto                                      yes
descriptor_use_hungarian                                     no
descriptor_use_volume_overlap                                no
descriptor_use_gist                                          no
descriptor_use_dock3.5                                       no
descriptor_fingerprint_ref_filename                          ${system}.lig.am1bcc.mol2
descriptor_weight_fingerprint_tanimoto                       1.0
minimize_ligand                                              no
simplex_final_min                                            no
atom_model                                                   all
vdw_defn_file                                                ${paramdir}/vdw_AMBER_parm99.defn
flex_defn_file                                               ${paramdir}/flex.defn
flex_drive_file                                              ${paramdir}/flex_drive.tbl
ligand_outfile_prefix                                        output_${seedlabel}
write_mol_solvation                                          no
write_orientations                                           no
num_final_scored_poses                                       1
num_preclustered_conformers                                  1
score_threshold                                              100.0
rank_ligands                                                 no
EOF

			${dockdir}/dock6 -i tan_sim.in -o tan_sim_${seedlabel}.out 

			grep "Tanimoto_Score" output_${seedlabel}_scored.mol2 > tmp_similarities.csv
			sed -i "s/########## *Tanimoto_Score: *//g" tmp_similarities.csv
			perl -0pe 's/\n(?!$)/,/g' tmp_similarities.csv > similarities_${seedlabel}.csv && rm tmp_similarities.csv

			echo -n "${system}_${seedlabel}," >> ${tan_dump_file}
			cat similarities_${seedlabel}.csv >> ${tan_dump_file}

			grep "RMSDh" output_${seedlabel}_scored.mol2 > tmp_rmsds.csv
	                sed -i "s/########## *HA_RMSDh: *//g" tmp_rmsds.csv
			perl -0pe 's/\n(?!$)/,/g' tmp_rmsds.csv > rmsds_${seedlabel}.csv && rm tmp_rmsds.csv

			echo -n "${system}_${seedlabel}," >> ${rmsd_dump_file}
			cat rmsds_${seedlabel}.csv >> ${rmsd_dump_file}
		fi
	done
done < ${paramdir}/system_list.txt

# generate a summary using standard script
python ${scriptdir}/DN_generate_summary.py ${tan_dump_file} ${rmsd_dump_file} ${paramdir}/ref_${dtpref}_Performance_Summary.txt ${dtpref}

mv ${dtpref}_Raw_RMSDs.csv ${anldir}/
mv ${dtpref}_Raw_Tanimoto.csv ${anldir}/
mv ${dtpref}_System_Performance.csv ${anldir}/

echo "Done! Above summary printed to `realpath --relative-to=${rootdir} ${dtpref}_Performance_Summary.txt`."
echo "Finer-grain data stored in zzz.analysis folder."
