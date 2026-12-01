import sys, os
from collections import defaultdict

# Script to extract individual molecules from a multi-Mol2 file
# Infile should be a text file with one number per line describing
# all Mol2 indices to be saved starting from ZERO

# also note this reads through the entire Mol2

try:
    infile = sys.argv[1]
    mol2file = sys.argv[2]
    outfile = sys.argv[3]
except:
    print("provide infile mol2file outfile")

# collect indexes of molecules that should be saved from "infile"
to_save_idxs = []
with open(infile, 'r') as f:
    for line in f.readlines():
        to_save_idxs.append(int(line.strip()))


mol = []  # array of strings (each string is a line with endline and all)
delim = "##########"
prevline = delim
keep = True # status updated at each mol
curr_idx = 0

if curr_idx in to_save_idxs: keep = True
else: keep = False

# read through every line of Mol2, keeping track of mol index,
# and only save file lines when the index matches with user request
with open(mol2file, 'r') as f:
    for line in f.readlines():
        if delim in line and delim not in prevline:
            with open(outfile, 'a') as f:
                f.write("".join(mol))
            mol = []
            curr_idx += 1
            if curr_idx in to_save_idxs: keep = True
            else: keep = False 
        if keep: mol.append(line)
        prevline = line

# concat all the kept lines to the specified outfile
with open(outfile, 'a') as f:
    f.write("".join(mol))
        
