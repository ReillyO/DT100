#!/bin/bash

# Script to collect RMSDs from a pose reproduction run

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

rmsd_dump_file="${rootdir}/${dtpref}_all_rmsd_dump.txt"

while read system; do
	if [ -e ${sysdir}/${system}/004.analysis ]; then rm -r ${sysdir}/${system}/004.analysis; fi
	mkdir ${sysdir}/${system}/004.analysis
	cd ${sysdir}/${system}

	rawfile="${sysdir}/${system}/004.analysis/system_rmsds.txt"
	if [ -s ${rawfile} ]; then rm ${rawfile}; fi

	for dir in `ls -d 003.${dtpref}*`; do
		echo -n "${system}_${dir//003.${dtpref}_/}," >> ${rawfile}
		grep "RMSDh" ${dir}/${system}.*out_conformers.mol2 >> ${rawfile}
		sed -i "s/########## *HA_RMSDh: *//g" ${rawfile}
		len=`wc -l ${rawfile}`
		if ((len == 1)); then echo "12345678" >> ${rawfile}; fi
		perl -0pe 's/\n(?!$)/,/g' ${rawfile} >> ${rmsd_dump_file}
		rm ${rawfile}
	done

done < ${paramdir}/system_list.txt

out_prefix=${rootdir}/${dtpref}
ref_file=${paramdir}/ref_${dtpref}_Performance_Summary.txt


echo "Analyzing RMSDs..."

# python3  generate_summary.py                RMSDfile        OutPrefix            ReferenceFile
python3 ${scriptdir}/PR_generate_summary.py  ${rmsd_dump_file} ${out_prefix} `realpath --relative-to=./ ${ref_file}`

if [ -s ${anldir} ]; then rm -r ${anldir}; fi
mkdir ${anldir}

mv ${rmsd_dump_file} ${anldir}
mv ${rootdir}/${dtpref}_Raw_Data.csv ${anldir}
mv ${rootdir}/${dtpref}_System_Performance.csv ${anldir}
