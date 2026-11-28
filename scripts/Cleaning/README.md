# Data Cleaning Scripts

The shell script `Run_Cleaning.sh` can be used to execute the scripts in the appropriate sequence, generating a QC report and the final datasets which can be found under ``Results/`` 

A final cleaned datasets can be found under `Results/Cleaned_Data`

The scripts should be run in the following order: 
---

1. ``1-1_Initial_SOP_QualityChecks.R``  Runs the initial quality checks and generates a report which can be found under `Results/QC/` (By Ella)
2. `2-1_data_cleaning_structural_validation.R` Imports and validates Group 13 CSV files, identifies and repairs structural errors in memory, and combines records into a single data frame. Additionally, flags duplicate and conflicting analyses for further investigation. (by Melissa)
3. `2-2_data_cleaning_sop.R` Quality control undertaken based on sop - including missing-value assessment, p-value validation, standardisation of categorical values and biological identifiers, reference checks, duplicate removal and documentation of unresolved inconsistencies. (by Melissa)
4. `3-1_SpellCheck_Cleaning.R`  calls the previous scripts, and uses them to clean the data and create the final cleaned dataframe. (By Tim)
5. `3-2_Dataset_Structuring.R` Performs the final cleaning modifications (removing duplicate rows etc...) and adds additional information (parameter groupings, procedure IDs) to the dataset before it is added to the database (By Tim, Ella, Melissa)

---

**Function Scripts**

`SpellCheck_Function.R` defines a function which is uses Levenshtein distance for spell checks. (see ``SpellCheck_cleaning_function.svg`` for a visualisation of how it works)


<img src="images/SpellCheck_cleaning_function.svg" alt="lev_function" width="300">
