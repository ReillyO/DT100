# DT Test Set Series
DOCKTest: Test sets of protein-ligand systems and workflows to quickly check DOCK6 performance.

# Variants

## System Collections

 * 100R: "Representative" set of systems that generally reproduces DOCK6 re-docking performance on the larger SB2025 test set.
 * 100S: "Successful" set of systems that usually generate successes in DOCK6 re-docking; readily interpretable sanity check for new changes.
 * 1244: All systems in the SB2025 test set; more computationally intensive but more thorough picture of current DOCK6 performance.
 * FRMA: Systems containing an approved drug and corresponding target. Derived from the FARMA set presented in SB2025.

## Tests

 * Flexible Docking Pose Reproduction (FDPR) - re-docks the ligand of each system to its receptor and checks accuracy
 * De Novo Focused Library (DNFL) - generates a focused fragment library from the system ligand, then attempts to reconstruct the ligand using the library
 * Genetic Algorithm Focused Library (GAFL) - shuffles the original ligand via 10 rounds of roulette using the standard fragment library, then attempts to reconstruct the ligand with 10 rounds of elitism using a focused fragment library

# Usage
## 1) Clone the repository from GitHub

To clone the scripts from GitHub, create an empty directory and run the command

`git clone https://github.com/ReillyO/DT100.git`

The `run.xxx` files and `zzz.scripts` folder should download automatically to your current directory. 

## 2) Customize the Scripts

Before running any scripts, open the `run.000.prepare_env.sh` in a text editor and:
* Change the `DT_SYS` variable to the desired option (100S, 100R, 1244)
* Change the `DT_MODE` variable to the desired option (FDPR, DNFL, GAFL)
* Change the `DT_MAINDIR` environment variable definition to the desired absolute path
* Change the `DT_DOCKHOME` variable to an absolute path to a DOCK installation (Note: path should not point to the `bin` folder, but to the folder above it)

Optionally, the following settings can also be changed depending on user need:

* Change the `DT_SEEDS` variable to the desired random seeds for the run (by default, runs seeds 1 2 4). 
* Change the `DT_SYSDIR` environment variable definition to desired path if storage space is a concern. (defaults to MAINDIR, recommend ~50GB of storage free)
* Change the `DT_NPROC` environment variable to reflect the number of processors that DockTest should attempt to use (defaults to number of available processors according to `nproc`).

## 3) Run The Scripts 
### a) Interactive

The steps can be run one-by-one in an interactive bash terminal in the order indicated by the prefix numbers (000, 001, 002, etc).

1) `source run.000.setup_env.sh` will set environment variables including paths, options, and download URL.
2) `bash run.001.fetch_and_organize.sh` will use `wget` to retrieve a tarball of system files from the Rizzo Lab server, and unpack them into a standardized directory structure.
3) `bash run.002.generate_grids.sh` will use `grid` to generate receptor grids - this step is computationally intensive and will initiate one process per core.
4) `bash run.003.experiments.sh` will use `dock6` to perform the desired benchmark trials using all random seeds in the file - this step is computationally intensive and will initiate one process per core.
5) `bash run.004.analyze.sh` will collect the results of each case and report system successes as well as how they compare to the provided reference file.

### b) Automated

The steps can also be ran in series using the `run_all_steps.sh` script located in the `zzz.scripts` directory. This script will run each step as described above, and wait for a step's completion before beginning the next one.

If the user has access to a Slurm-enabled computer cluster, the `run_all_steps.slurm` script in the `zzz.scripts` directory can be submitted to run in the queue instead of in the user's session. Note that some Slurm parameters in the file will need to be manually edited prior to job submission.

## 4) Interpreting Results

The analysis scripts will output a high-level summary file with suffix `_Performance_Summary.txt` for each test, which provides comparison to the reference file in `zzz.parameters` as well as a list of system-seed combinations (hereafter "cases") that produce errors. This should be sufficient for the majority of quick "sanity check" analyses. 

The scripts also provide per-case performance data with appropriate labels for the given benchmark in a CSV file with suffix `_System_Performance.csv` for ready analysis, stored in the `zzz.analysis` folder. Rows are labeled with system PDB code (eg, 1A28), and columns with seed labels. See below for a description of how performance is categorized for different benchmarks.

Finally, per-case RMSDs and Tanimoto similarity scores are collected in `zzz.analysis` if needed for other analyses. 

### Pose Reproduction (PR) Performance Categories

 * Success: the top-scoring pose reproduces the experimental pose within 2Å RMSD
 * Scoring Failure: a pose within 2Å RMSD was produced, but was not the top-scored pose
 * Sampling Failure: a pose within 2Å RMSD was not produced
 * No Poses Generated: no molecules were produced

### Focused-Library (FL) Performance Categories

 * PerfectID: the top-scoring molecule is the original molecule (TAN=1) and reproduces its pose within 2Å RMSD
 * UniqPoseID: the highest-scoring molecule matching the original molecule (TAN=1) reproduces its pose within 2Å RMSD
 * BuiltPoseID: any molecule matching the original molecule (TAN=1) reproduces its pose within 2Å RMSD
 * BuiltChemID: any molecule matches the original molecule (TAN=1)
 * BuiltFail: no molecules match the original molecule
 * Incomplete: no "complete" molecules were reported

## 5) Cleaning 

If desired, specific parts of the DockTest directory can be removed in anticipation of recalculation using the `clean.sh` script located in `zzz.scripts`. Running `bash zzz.scripts/clean.sh` will provide a series of interactive prompts for removing different parts of the directory. Be careful in what you remove. 

# Modifications

## Adding Systems

After unpacking the downloaded TAR file, the `$DT_SYSDIR` directory contains a directory for every system, labeled as its 4-letter PDB code. To add a system for analysis:
1) Create a new directory in `$DT_SYSDIR` named as the system's 4-character PDB code (eg 1A29)
2) Create a directory `001.files` in the newly created 4-character folder (`$DT_SYSDIR/1A29/001.files`)
3) In `001.files`, add:
* a charged receptor Mol2 file with name format SYSCODE.rec.clean.mol2 
* charged ligand Mol2 file with name format SYSCODE.lig.am1bcc.mol2 
* and a receptor sphere file with name format SYSCODE.rec.clust.close.sph
4) In the `zzz.parameters` directory, there is a file named `system_list.txt` that is referenced by the scripts. Open it in a text editor, and add the new system PDB code on a new line.
The new system should now be recognized and integrated into the benchmark the next time it is run. If this system is to be permanently integrated into the testset, any errors it produces should be added to the appropriate reference file in `zzz.parameters` for future distribution.

## Generating New Reference Files

Reference files (`zzz.parameters/ref_????_Performance_Summary`) can be generated using existing Python analysis scripts. To generate a reference file, pass `"GENERATE_REFERENCE"` in place of a standard reference file to the appropriate Python script in `zzz.scripts` (current options of `FL_analysis.py` and `PR_analysis.py`). 

The main use case of this functionality is updating reference files in the DT tarballs after new releases. In this case, references should be created based on a 1244-system 10-seed benchmark. To generate a pose reproduction reference file in a directory where all steps (_including_ 004) have completed, one would run:

`python zzz.scripts/PR_analysis.py zzz.analysis/FDPR_all_rmsds.csv GENERATE_REFERENCE FDPR`

The reference file `ref_FDPR_Performance_Summary` will be output to the working directory, and can be moved to `zzz.parameters` for future reference, or copied into the DT tarballs' `params` directories.

# Citation

If you use this test suite, please cite "Pose Reproduction, Cross Docking, Database Enrichment, and Reverse Docking Benchmarks for DOCK6, Vina, and AutoDock 4 with Emphasis on Approved Drugs" published in JCIM by Corbo et al. (2026), from which the system files and preparation protocols were derived.

