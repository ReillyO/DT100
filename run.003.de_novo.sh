#!/bin/bash

#SBATCH --time=8:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=40
#SBATCH --job-name=DT100_dn
#SBATCH --output=DT100_dn_leftovers.out
#SBATCH -p long-40core

# run de novo on DT100 systems
rootdir="${DT_MAINDIR}"
paramdir="${DT_MAINDIR}/zzz.parameters"
scriptdir="${DT_MAINDIR}/zzz.scripts"
resultdir="${RESULTDIR}"
sourcedir="${DT_MAINDIR}/zzz.DT_systems"
dockbin="${DT_DOCKHOME}/bin"
DT_PREF="DT${DT_MODE}"

# set some random seeds
seeds=(1 2 3 4 5 6 7 8 9 10)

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

while read system; do
    if [ ${verbose} = "true" ]; then echo -n "${system},"; fi
    sysdir="${DT_SYSDIR}/${system}"
    
    for seed in ${seeds[@]}; do
	echo "initiate process for system ${system}, seed ${seed}"
        
        seedlabel=seed${seed}
        
        if [ -s ${sysdir}/003.DN_fl_${seedlabel} ]; then 
            if [ ${overwrite} = "true" ]; then
                rm -r ${sysdir}/003.DN_fl_${seedlabel};
            else
                echo "Skipping ${s} due to existing data. Use -O to overwrite."
                continue
            fi
        fi
        mkdir ${sysdir}/003.DN_fl_${seedlabel}

        cat <<EOF>>${sysdir}/003.DN_fl_${seedlabel}/dn.in
conformer_search_type					denovo
dn_fraglib_scaffold_file				${sysdir}/000.fraglib/${system}_fraglib_scaffold.mol2
dn_fraglib_linker_file					${sysdir}/000.fraglib/${system}_fraglib_linker.mol2
dn_fraglib_sidechain_file				${sysdir}/000.fraglib/${system}_fraglib_sidechain.mol2
dn_user_specified_anchor				no
dn_torenv_table						${sysdir}/000.fraglib/${system}_fraglib_torenv.dat
dn_bias_torsions					no
dn_name_identifier					generic
dn_sampling_method					graph
dn_graph_max_picks					30
dn_graph_breadth					3
dn_graph_depth						2
dn_graph_temperature					100.0
dn_bias_with_fragments					no
dn_pruning_conformer_score_cutoff			100.0
dn_pruning_conformer_score_scaling_factor		2.0
dn_pruning_clustering_cutoff				100.0
dn_remove_duplicates					yes
dn_max_duplicates_per_mol                               0
dn_write_pruned_duplicates                              no
dn_advanced_pruning                                     yes
dn_prune_initial_sample                                 yes
dn_sample_torsions                                      yes
dn_prune_individual_torsions                            yes
dn_prune_combined_torsions                              yes
dn_random_root_selection                                no
dn_mol_wt_cutoff_type                                   soft
dn_upper_constraint_mol_wt                              750.0
dn_lower_constraint_mol_wt                              0.0
dn_mol_wt_std_dev                                       35.0
dn_constraint_rot_bon                                   15
dn_constraint_formal_charge                             2.0
dn_heur_unmatched_num                                   1
dn_heur_matched_rmsd                                    2.0
dn_unique_anchors                                       1
dn_max_grow_layers                                      9
dn_max_root_size                                        50
dn_max_layer_size                                       50
dn_max_current_aps                                      5
dn_max_scaffolds_per_layer                              1
dn_max_successful_att_per_root                          50000
dn_write_checkpoints                                    yes
dn_write_prune_dump                                     no
dn_write_orients                                        yes
dn_write_growth_trees                                   no
dn_output_prefix                                        ${system}_out
use_internal_energy                                     yes
internal_energy_rep_exp                                 12
internal_energy_cutoff                                  100.0
use_database_filter                                     no
orient_ligand                                           no
bump_filter                                             no
score_molecules                                         yes
contact_score_primary                                   no
grid_score_primary                                      yes
grid_score_rep_rad_scale                                1
grid_score_vdw_scale                                    1
grid_score_es_scale                                     1
grid_lig_efficiency                                     no
grid_score_grid_prefix					${sysdir}/002.grid_gen/${system}.rec
minimize_ligand						yes
minimize_anchor						no
minimize_flexible_growth				yes
use_advanced_simplex_parameters				yes
simplex_grow_max_iterations				500
simplex_grow_tors_premin_iterations			0
simplex_grow_max_cycles					1
simplex_grow_score_converge				0.1
simplex_grow_cycle_converge				1.0
simplex_grow_trans_step					1.0
simplex_grow_rot_step					0.1
simplex_grow_tors_step					10.0
simplex_final_min					no
simplex_random_seed					${seed}
simplex_restraint_min					no
atom_model						all
vdw_defn_file						${paramdir}/vdw_de_novo.defn
flex_defn_file						${paramdir}/flex.defn
flex_drive_file						${paramdir}/flex_drive.tbl
EOF

        echo "finished writing dn.in file for ${seed}"
        cat <<EOF>${sysdir}/003.DN_fl_${seedlabel}/run_dn.sh
#!/bin/bash

${dockbin}/dock6 -i dn.in -o dn.out
EOF
        
        
        cd ${sysdir}/003.DN_fl_${seedlabel}
        bash ${sysdir}/003.DN_fl_${seedlabel}/run_dn.sh
        


    done

done < ${paramdir}/system_leftovers.txt
