#!/bin/bash

# note that analysis expects Python3 to be installed and available
# Script will run the appropriate analysis scripts for the 
# requested experiments

# assumes pose reproduction (step 003) has been run successfully
# (script will note if any systems appear to have suffered errors)

# set some paths
rootdir="${DT_MAINDIR}"
scriptdir="${rootdir}/zzz.scripts"
anldir="${rootdir}/zzz.analysis"


if [ -s ${anldir} ]; then rm -r ${anldir}; fi
mkdir ${anldir}


if [[ ${DT_MODE} =~ "GAFL" ]]; then
	echo "GAFL analysis"
	bash ${scriptdir}/FL_analysis.sh "GAFL" "GA_elite.restart0010.mol2"
fi

if [[ ${DT_MODE} =~ "DNFL" ]]; then
	echo "DNFL analysis"
	bash ${scriptdir}/FL_analysis.sh "DNFL" "out.completed.denovo_build.mol2"
fi

if [[ ${DT_MODE} =~ "FDPR" ]]; then
	echo "FDPR analysis"
	bash ${scriptdir}/PR_analysis.sh "FDPR" "out_conformers.mol2"
fi

echo "Done! Provided summaries are printed to files with suffix _Performance_Summary.txt."
echo "Finer-grain data stored in zzz.analysis folder."
