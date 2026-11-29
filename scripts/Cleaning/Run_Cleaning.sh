#!/bin/bash -l

#SBATCH -p msc_appbio        # <- to run on the msc_appbio node (change this if necessary)
#SBATCH --job-name=Run_DCDM13_cleaning
#SBATCH --nodes=1
#SBATCH --time=48:00:00


# EDIT the script here depending on where you are running it!
# >>> If on HPC
# module load r/4.5.1


# >>> if on local
# export PATH="/path/to/R/bin:$PATH"

cd ../..


#====== 1. run the initial quality checks script
## this is actually uneccessary as 2-1_data_cleaning_structural_validation.R already sources this script 
## to avoid repeating the slow step of reading all files into memory.
## and thus generates the report automatically

#Rscript Scripts/Cleaning/1-1_Initial_SOP_QualityChecks.R


#====== 2. run the SOP cleaning

Rscript Scripts/Cleaning/2-1_data_cleaning_structural_validation.R

Rscript Scripts/Cleaning/2-2_data_cleaning_sop.R


## 3. Run the spelling corrections and Dataset Restructuring and generate the final datasets
Rscript Scripts/Cleaning/3-1_SpellCheck_Cleaning.R

Rscript Scripts/Cleaning/3-2_Dataset_Structuring.R
