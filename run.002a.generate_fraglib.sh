#!/bin/bash

# generating focus library

rootdir="${DT_MAINDIR}"
paramdir="${DT_MAINDIR}/zzz.parameters"
scriptdir="${DT_MAINDIR}/zzz.scripts"
resultdir="${RESULTDIR}"
sourcedir="${DT_MAINDIR}/zzz.DT_systems"
dockbin="${DT_DOCKHOME}/bin"
DT_PREF="DT${DT_MODE}"

overwrite="false"
verbose="false"
while getopts 'Ov' flag; do
  case "${flag}" in
    O) overwrite="true" ;;
    v) verbose="true" ;;
    *) echo "Overwrite with -O"
       exit 1 ;;
  esac
done

for s in `ls ${DT_SYSDIR}`; do 
	if [ ${verbose} = "true" ]; then echo -n "${s},"; fi

	sysdir="${DT_SYSDIR}/${s}"
	
	if [ -s ${sysdir}/000.fraglib ]; then 
		if [ ${overwrite} = "true" ]; then
			rm -r ${sysdir}/000.fraglib;
		else
			echo "Skipping ${s} due to existing data. Use -O to overwrite."
			continue
		fi
	fi
	mkdir ${sysdir}/000.fraglib
	
		
	cat <<EOF>${sysdir}/000.fraglib/fraglib_gen.in
conformer_search_type                                        flex
write_fragment_libraries                                     yes
fragment_library_prefix                                      ${s}_fraglib
fragment_library_freq_cutoff                                 1
fragment_library_sort_method                                 freq
fragment_library_trans_origin                                no
fragment_library_write_smiles                                yes
use_internal_energy                                          no
ligand_atom_file                                             ${sysdir}/001.files/${s}.lig.am1bcc.mol2
limit_max_ligands                                            no
skip_molecule                                                no
read_mol_solvation                                           no
calculate_rmsd                                               no
use_database_filter                                          no
orient_ligand                                                no
bump_filter                                                  no
score_molecules                                              no
atom_model                                                   all
vdw_defn_file                                                ${paramdir}/vdw_de_novo.defn
flex_defn_file                                               ${paramdir}/flex.defn
flex_drive_file                                              ${paramdir}/flex_drive.tbl
ligand_outfile_prefix                                        ${s}_out
write_mol_solvation                                          no
write_orientations                                           no
num_final_scored_poses                                       1
num_preclustered_conformers                                  1
score_threshold                                              100.0
rank_ligands                                                 no
EOF

	cat <<EOF>${sysdir}/000.fraglib/run.sh
#!/bin/bash

${dockbin}/dock6 -i fraglib_gen.in -o fraglib_gen.out
EOF

	cd ${sysdir}/000.fraglib
	bash ${sysdir}/000.fraglib/run.sh


done

