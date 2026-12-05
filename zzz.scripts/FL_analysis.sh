#!/bin/bash

# Script to collect RMSDs and Tanimotos from a Focused Library run

dockdir="${DT_DOCKHOME}/bin/"
dockparamdir="${DT_DOCKHOME}/parameters/"
rootdir="${DT_MAINDIR}"
sysdir="${DT_SYSDIR}"
dtparamdir="${rootdir}/zzz.parameters"
scriptdir="${rootdir}/zzz.scripts"
rmsddir="${rootdir}/zzz.rmsds"
anldir="${rootdir}/zzz.analysis"

# read in random seeds
IFS=' ' read -r -a random_seeds <<< "${DT_SEEDS}"

dtpref="${1}"
out_mol2="${2}"

rmsd_dump_file="${anldir}/${dtpref}_all_rmsds.csv"
tan_dump_file="${anldir}/${dtpref}_all_tan.csv"

while read system; do
	if [ -s ${sysdir}/${system}/004.analysis ]; then rm -r ${sysdir}/${system}/004.analysis; fi
	mkdir ${sysdir}/${system}/004.analysis
	cd ${sysdir}/${system}/004.analysis
	cp ${sysdir}/${system}/001.files/${system}.lig.am1bcc.mol2 ./

	for seed in ${random_seeds[@]}; do
        if [ ! -e ${sysdir}/${system}/003.${dtpref}_seed${seed} ]; then continue; fi

		seedlabel="seed${seed}"

		if [ ! -s ${sysdir}/${system}/003.${dtpref}_seed${seed}/${system}_${out_mol2} ]; then
			echo "${system}_${seedlabel} incomplete"
			echo "${system}_${seedlabel},12345678" >> ${rmsd_dump_file}
			echo "${system}_${seedlabel},-1.0" >> ${tan_dump_file}
		else

			cat <<EOF> tan_sim.in
conformer_search_type                                        rigid
use_internal_energy                                          no
ligand_atom_file                                             ${sysdir}/${system}/003.${dtpref}_seed${seed}/${system}_${out_mol2}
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
vdw_defn_file                                                ${dockparamdir}/vdw_AMBER_parm99.defn
flex_defn_file                                               ${dockparamdir}/flex.defn
flex_drive_file                                              ${dockparamdir}/flex_drive.tbl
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
		        len=`wc -l < tmp_rmsds.csv`
		        if ((len == 0)); then echo "12345678.0" >> tmp_rmsds.csv; fi
			sed -i "s/-1000.0/1000.0/g" tmp_rmsds.csv
			perl -0pe 's/\n(?!$)/,/g' tmp_rmsds.csv > rmsds_${seedlabel}.csv && rm tmp_rmsds.csv

			echo -n "${system}_${seedlabel}," >> ${rmsd_dump_file}
			cat rmsds_${seedlabel}.csv >> ${rmsd_dump_file}
		fi
	done
done < ${dtparamdir}/system_list.txt

cd ${rootdir}

# generate a summary using standard script
python ${scriptdir}/FL_generate_summary.py ${rmsd_dump_file} ${tan_dump_file} ${dtparamdir}/ref_${dtpref}_Performance_Summary.txt ${dtpref}

mv ${dtpref}_Raw_RMSDs.csv ${anldir}/
mv ${dtpref}_Raw_Tanimoto.csv ${anldir}/
mv ${dtpref}_System_Performance.csv ${anldir}/
