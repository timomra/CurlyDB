# CurlyDB <br>
#### An SQL database and RShiny Dashboard for Mouse genotype-phenotype exploration<br>

<img src="Dashboard/Images/CurlyMouse_Big_blank.png" alt="CurlyMouse" width="200">

### `Dashboard/`

The Dashboard can be run from `app.R`. (Note: you must load the database first) 

### `Database/`

> see `Database/dump-curlydb-202611282215.sql` to download the full database.

> see `Database/README.md` to for download instructions.

### `scripts/`

> Scripts required to run the dashboard are found under `scripts/App_Analysis`

> Cleaning Scripts are found under `scripts/Cleaning`

> SQL scripts used to populate/query the database `scripts/database`

### `Results/`

Results of QC checks and Data Cleaning

> See `QC/` for quality check results 

> See `Cleaned_data` for cleaned datasets

### `Data/` 

A full collection of unprocessed datasets used to create the database.

> See ``Data/README.md`` for details of external datasets used.


### `renv/`

To ensure reproducibility, we created a renv environment so that our collaborator can use the exact same R and Package versions as us when running/editing our code.




# Author Contribution Statement:


> T.O. coordinated the project, egressed data from the TRE, integrated the data-cleaning pipeline, and finalised the database schema with input from all members. T.O. implemented the clustering analyses and developed the interactive dashboard, including the querying, distance calculation, and dimension-reduction scripts.
M.B. developed the IMPC data cleaning and validation scripts, including the capitalisation quality-control checks.
E.-M.C. developed the quality-control checks for the raw and Group 13 datasets, designed the parameter groupings and implemented them, generating the associated results tables.
U.A.K. implemented the database creation script, populated the database, and rebuilt and validated the parameter identifiers.











