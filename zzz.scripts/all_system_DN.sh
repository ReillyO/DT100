#!/bin/bash

# originally by Owen for GA tests
# adapted by Di for DN tests
# Script will run DOCK pose reproduction on every system listed in the
# zzz.parameters/system_list.txt file and write out 100 scored poses for
# sucess/scorefail/samplefail analysis. 

# ARGUMENTS:
#  - label for trial (ex. seed1)
#  - simplex random seed (ex. 1)

# sample usage:
# bash all_system_DN_test.sh "seed1" 1

# run de novo on DT100 systems
dockhome="${DT_DOCKHOME}"
dockbin="${dockhome}/bin/"
dockparamdir="${dockhome}/parameters/"
rootdir="${DT_MAINDIR}"
sysdir="${DT_SYSDIR}"
dtparamdir="${rootdir}/zzz.parameters"
scriptdir="${rootdir}/zzz.scripts"

# set label and random seed
label=${1}
seed=${2}

# Set counter for batching
nrun=1

while read system; do

    if [ -s ${sysdir}/${system}/003.DNFL_${label}/ ]; then rm -r ${sysdir}/${system}/003.DNFL_${label}/; fi
    mkdir ${sysdir}/${system}/003.DNFL_${label}/
    cd ${sysdir}/${system}/003.DNFL_${label}/

    ln ${sysdir}/${system}/001.files/${system}.lig.am1bcc.mol2 ./

# do a quick DOCK in-and-out to give the ligand a proper header
	cat > calc_stats.in << EOF
conformer_search_type                                        rigid
use_internal_energy                                          no
ligand_atom_file                                             ${system}.lig.am1bcc.mol2
limit_max_ligands                                            no
skip_molecule                                                no
read_mol_solvation                                           no
calculate_rmsd                                               no
use_database_filter                                          yes
dbfilter_max_heavy_atoms                                     999
dbfilter_min_heavy_atoms                                     0
dbfilter_max_rot_bonds                                       999
dbfilter_min_rot_bonds                                       0
dbfilter_max_hb_donors                                       999
dbfilter_min_hb_donors                                       0
dbfilter_max_hb_acceptors                                    999
dbfilter_min_hb_acceptors                                    0
dbfilter_max_molwt                                           9999.0
dbfilter_min_molwt                                           0.0
dbfilter_max_formal_charge                                   10.0
dbfilter_min_formal_charge                                   -10.0
orient_ligand                                                no
bump_filter                                                  no
score_molecules                                              no
atom_model                                                   all
vdw_defn_file                                                ${dockparamdir}/vdw_AMBER_parm99.defn
flex_defn_file                                               ${dockparamdir}/flex.defn
flex_drive_file                                              ${dockparamdir}/flex_drive.tbl
ligand_outfile_prefix                                        ${system}_lig_stat
write_mol_solvation                                          no
write_orientations                                           no
num_final_scored_poses                                       1
num_preclustered_conformers                                  1
score_threshold                                              100.0
rank_ligands                                                 no
EOF

    ${dockbin}/dock6 -i calc_stats.in -o calc_stats.out

    # extract relevant crystal ligand parameters and if they are outside the standard ranges, update
    dn_constraint_upper_mol_wt="500.0"
    dn_constraint_rot_bon="10"
    dn_constraint_H_accept="10"
    dn_constraint_H_don="5"
    dn_constraint_formal_charge="2"

    grep "Molecular_Weight:" ${system}_lig_stat_scored.mol2 > TMP_stat.txt
    sed -i "s/#* *Molecular_Weight: *//g" TMP_stat.txt
    stat=`cat TMP_stat.txt`
    if (( $(echo "${stat} > ${dn_constraint_upper_mol_wt}" | bc -l) )); then
        dn_constraint_upper_mol_wt=${stat}
    fi

    grep "DOCK_Rotatable_Bonds:" ${system}_lig_stat_scored.mol2 > TMP_stat.txt; 
    sed -i "s/#* *DOCK_Rotatable_Bonds: *//g" TMP_stat.txt; 
    stat=`cat TMP_stat.txt`
    if (( $(echo "${stat} > ${dn_constraint_rot_bon}" | bc -l) )); then
    	dn_constraint_rot_bon=${stat}
    fi	

    grep "HBond_Acceptors:" ${system}_lig_stat_scored.mol2 > TMP_stat.txt; 
    sed -i "s/#* *HBond_Acceptors: *//g" TMP_stat.txt
    stat=`cat TMP_stat.txt`
    if (( $(echo "${stat} > ${dn_constraint_H_accept}" | bc -l) )); then
        dn_constraint_H_accept=${stat}
    fi

    grep "HBond_Donors:" ${system}_lig_stat_scored.mol2 > TMP_stat.txt; 
    sed -i "s/#* *HBond_Donors: *//g" TMP_stat.txt
    stat=`cat TMP_stat.txt`
    if (( $(echo "${stat} > ${dn_constraint_H_don}" | bc -l) )); then
        dn_constraint_H_don=${stat}
    fi

    # backwards compatibility       
    if grep -q "FC_Rounded" ${system}_lig_stat_scored.mol2; then
        grep "FC_Rounded:" ${system}_lig_stat_scored.mol2 > TMP_stat.txt;
        sed -i "s/#* *FC_Rounded: *//g" TMP_stat.txt
    else
        grep "Formal_Charge:" ${system}_lig_stat_scored.mol2 > TMP_stat.txt;
        sed -i "s/#* *Formal_Charge: *//g" TMP_stat.txt
    fi
    stat=`cat TMP_stat.txt`
    stat=${stat//-/} # absolute value
    if (( $(echo "${stat} > ${dn_constraint_formal_charge}" | bc -l) )); then
        dn_constraint_formal_charge=${stat}
    fi

       
# create DOCK input file with system-specific nomenclature
########################################################################################
    cat > dn.in<<EOF
conformer_search_type					denovo
dn_fraglib_scaffold_file				${sysdir}/${system}/003.fraglib/fraglib_scaffold.mol2
dn_fraglib_linker_file					${sysdir}/${system}/003.fraglib/fraglib_linker.mol2
dn_fraglib_sidechain_file				${sysdir}/${system}/003.fraglib/fraglib_sidechain.mol2
dn_user_specified_anchor				no
dn_torenv_table						${sysdir}/${system}/003.fraglib/fraglib_torenv.dat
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
dn_upper_constraint_mol_wt                              ${dn_constraint_upper_mol_wt}
dn_lower_constraint_mol_wt                              0.0
dn_mol_wt_std_dev                                       35.0
dn_constraint_rot_bon                                   ${dn_constraint_rot_bon}
dn_constraint_formal_charge                             ${dn_constraint_formal_charge}
dn_heur_unmatched_num                                   1
dn_heur_matched_rmsd                                    2.0
dn_unique_anchors                                       3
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
grid_score_grid_prefix					${sysdir}/${system}/002.grid_gen/${system}.rec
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
vdw_defn_file						${dockparamdir}/vdw_de_novo.defn
flex_defn_file						${dockparamdir}/flex.defn
flex_drive_file						${dockparamdir}/flex_drive.tbl
EOF
################################################################################
 
    # run DOCK as background process
    ${dockbin}/dock6 -i dn.in -o dn.out &	
    
    cd ${sysdir}

    # Batch jobs based on number of processors
    if ((nrun % DT_NPROC == 0)); then
    	echo "batch $((nrun / DT_NPROC))" 
    	wait
    fi

    nrun=$((nrun+1))
        
        
done < ${dtparamdir}/system_list.txt

# ensure all background DOCKing finishes
wait

while read sys; do
    cd ${sysdir}/${sys}/003.DNFL_${label}/
    rm -f ${system}.lig.am1bcc.mol2 ${system}.rec.clean.mol2 ${system}.rec.clust.close.sph
    cd ${sysdir}
done < ${dtparamdir}/system_list.txt

wait
