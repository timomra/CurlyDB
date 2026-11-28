
-- Group 13 DB
--
-- This database mirrors what has been graphically represented on the schema
-- Names with spaces such as exon stable id have had spaces replaced with underscores
-- because SQL names cannot contain spaces.
--
-- Data sources for each column are given in comments. MGI reports come from
-- from https://www.informatics.jax.org/downloads/reports/
--
-- 
-- Safe to re-run: it deletes any old CurlyDB first.
-- ============================================================================

DROP DATABASE IF EXISTS CurlyDB;
CREATE DATABASE CurlyDB CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE CurlyDB;


-- MOUSE GENE DATA

-- Source: MGI IDs and symbols from MRK_ENSEMBL.rpt / MGI_PhenotypicAllele.rpt;
-- gene_stable_id (Ensembl) from MRK_ENSEMBL.rpt
CREATE TABLE Mouse_genes(
gene_accession_id VARCHAR(15) PRIMARY KEY, -- PK e.g MGI:105903
gene_stable_id CHAR(18)    UNIQUE,      -- FK e.g. ENSMUSG00000008939
Gene_symbol VARCHAR(50) NOT NULL
);
-- gene_stable id is the column the schema diagram links to Mouse_transcripts.
-- UNIQUE is needed so that Mouse_transcripts can point to it

-- Source: chrom3.txt
CREATE TABLE Mouse_transcripts(
transcript_stable_ID CHAR(18) PRIMARY KEY, -- PK, ENSMUST...
Gene_stable_id CHAR(18) NOT NULL,    -- FK
FOREIGN KEY (Gene_stable_id) REFERENCES Mouse_genes (gene_stable_id)
);

-- Source: chrom3.txt
CREATE TABLE Mouse_exons(
Exon_stable_ID    CHAR(18) PRIMARY KEY,   -- PK, ENSMUSE...
Exon_region_start INT UNSIGNED NOT NULL,
Exon_region_end   INT UNSIGNED NOT NULL
);

-- Joining table. Source: chrom3.txt
CREATE TABLE Mouse_Exon_Transcripts(
Exon_stable_ID CHAR(18) NOT NULL,    -- PK
Transcript_stable_id  CHAR(18) NOT NULL, -- PK
Exon_rank_in_transcript SMALLINT UNSIGNED NOT NULL,
PRIMARY KEY (Exon_stable_ID, Transcript_stable_id),
FOREIGN KEY (Exon_stable_ID) REFERENCES Mouse_exons (Exon_stable_ID),
FOREIGN KEY (Transcript_stable_id) REFERENCES Mouse_transcripts (transcript_stable_ID)
);

-- Source: MGI_PhenotypicAllele.rpt (allele accession ID, symbol, gene);
-- only alleles used in the IMPC analysis files are needed
CREATE TABLE Mouse_alleles(
allele_id VARCHAR(15) PRIMARY KEY,  -- PK, MGI allele ID, e.g MGI:1111111
gene_accession_id VARCHAR(15) NOT NULL,     -- FK
Allele_symbol VARCHAR(80) NOT NULL,
FOREIGN KEY (gene_accession_id) REFERENCES Mouse_genes (gene_accession_id)
);

-- HUMAN GENE DATA

-- SOurce: HGNC ID and symbol from HOM_MouseHumanSequence.rpt; name from
-- Disease_information.txt; Entrez ID from bespokeTask.txt
CREATE TABLE Human_genes(
HGNC_id VARCHAR(15) PRIMARY KEY,  -- PK, e.g HGNC:0000
Human_gene_name VARCHAR(200),
Human_gene_symbol VARCHAR(30) NOT NULL,
Human_Entrez_Gene_ID INT
);

-- ORTHOLOGS

-- Joining table between human and mouse genes. Source: bespoke.txt
CREATE TABLE Orthologs_human_mouse(
Ortholog_id INT AUTO_INCREMENT PRIMARY KEY,  -- PK
HGNC_id     VARCHAR(15) NOT NULL,            -- PK
Mouse_gene_id VARCHAR(15) NOT NULL,
FOREIGN KEY (HGNC_id) REFERENCES Human_genes (HGNC_id),
FOREIGN KEY (Mouse_gene_id) REFERENCES Mouse_genes (gene_accession_id)
);

-- MAMMALIAN PHENOTYPE DATA

-- Source: bespokeTask.txt (IDs). Name and desc supply later
CREATE TABLE Mammalian_phenotypes(
mammalian_phenotype_id CHAR(10) PRIMARY KEY,  -- PK, e.g.MP:0001111
mammalian_phenotype_name VARCHAR(200),
mammalian_phenotype_description TEXT 
);

-- Joining table. SOurce: bespokeTask.txt 
CREATE TABLE Mammalian_phenotypes_orthologs (
mammalian_phenotype_id CHAR(10) NOT NULL, -- PK
Ortholog_id            INT NOT NULL,       -- PK
PRIMARY KEY (mammalian_phenotype_id, Ortholog_id),
FOREIGN KEY (mammalian_phenotype_id) REFERENCES Mammalian_phenotypes (mammalian_phenotype_id),
FOREIGN KEY (Ortholog_id) REFERENCES Orthologs_human_mouse (Ortholog_id)
);


-- DISEASE

-- Source: Disease_Information.txt
CREATE TABLE Human_disease_ontologies (
Disease_ontology_id VARCHAR(15) PRIMARY KEY,  -- PK e.g. DOID:11111
Disease_ontology_term VARCHAR(200) NOT NULL
);

-- Joining table. Source: Disease_information.txt
CREATE TABLE Disease_genes(
Ortholog_id INT NOT NULL,  -- PK
Disease_ontology_id VARCHAR(15) NOT NULL, -- PK
PRIMARY KEY (Ortholog_id, Disease_ontology_id),
FOREIGN KEY (Ortholog_id) REFERENCES Orthologs_human_mouse (Ortholog_id),
FOREIGN KEY (Disease_ontology_id) REFERENCES Human_disease_ontologies (Disease_ontology_id)
);

-- Source: Disease_Information.txt
-- Change - primary key was genotype + disease together. With genotype
-- alone, genotype could modelonly one disease, genotypes modelling multi
-- disease could not be stored
CREATE TABLE Disease_models_Mice(
Mouse_genotype_id VARCHAR(15) NOT NULL,  -- PK, e.g. MGI:5554444
Disease_ontology_id VARCHAR(15) NOT NULL,
PRIMARY KEY (Mouse_genotype_id, Disease_ontology_id),
FOREIGN KEY (Disease_ontology_id) REFERENCES Human_disease_ontologies (Disease_ontology_id)
);

-- IMPC DATA

-- Source: IMPC analysis files (strain_name, mouse_life_stage)
CREATE TABLE Mouse_id(
mouse_id INT AUTO_INCREMENT PRIMARY KEY,   -- PK (sql will number)
strain_name VARCHAR(60) NOT NULL,
mouse_life_stage VARCHAR(20)
);

-- Source: IMPC_procedure.txt. PROCEDURE is a reserved word in SQL
-- name is written as IMPC_procedures
-- Change - one row per procedure, with its own key and name. Before, the 
-- description was repeated for every parameter and no name or key
CREATE TABLE IMPC_Procedures(
procedure_id VARCHAR(20) PRIMARY KEY,   -- PK e.g. IMPC_XRY (first part of para ID)
procedure_name VARCHAR (100),           -- e.g. X-ray (NULL if not in file)
description TEXT
);


-- Source: IMPC analysis files + IMPC_parameter_description.txt + IMPC_procedure.txt
-- Change: parameter_description added, procedure_id links to procedure,
-- and Parameter_Group moved to their own tables below.
CREATE TABLE Parameters(
parameter_stable_id VARCHAR(30) PRIMARY KEY,  -- PK, e.g. IMPC_XRY_019_001
parameter_name VARCHAR(150) NOT NULL,
parameter_description VARCHAR(400),
procedure_id VARCHAR(20) NOT NULL,            -- FK
IsMandatory BOOLEAN,
FOREIGN KEY (procedure_id) REFERENCES IMPC_Procedures (procedure_id)
);

-- Source: IMPC_parameter)_description.txt
-- Change - one parameter can have severalpipeline versions (orig IDs),
-- sometime with different name; a single column held by only one of them.
CREATE TABLE Parameter_versions(
impc_parameter_orig_id INT PRIMARY KEY,   -- PK
parameter_stable_id VARCHAR(30) NOT NULL, -- FK
version_name VARCHAR(150) NOT NULL,
FOREIGN KEY (parameter_stable_id) REFERENCES Parameters (parameter_stable_id)
);

-- Change: parameter groupings the brief asks for (weight, images, brain)
-- as their own table, with the rule used to build each group
CREATE TABLE Parameter_groups(
group_id INT PRIMARY KEY,   -- PK
group_name VARCHAR(50) NOT NULL UNIQUE,    -- e.g. weight
group_rule VARCHAR(400) NOT NULL           -- how members were chosen
);

-- Change - joining table, so para can be in several groups 
-- ("Brain weight" is in weight and brain)

CREATE TABLE Parameter_group_members(
group_id INT NOT NULL,        -- PK, FK
parameter_stable_id   VARCHAR(30)  NOT NULL,        -- PK, FK
PRIMARY KEY (group_id, parameter_stable_id),
FOREIGN KEY (group_id) REFERENCES Parameter_groups (group_id),
FOREIGN KEY (parameter_stable_id)   REFERENCES Parameters (parameter_stable_id)
);

-- SOURCE: IMPC analysis files
-- Change - gene_accession_id added. some analyses have allele missing
-- without doing this column couldn't be linked to gene
CREATE TABLE Analyses(
analysis_id CHAR(12) PRIMARY KEY,     -- PK e.g. an1212121212
gene_accession_id VARCHAR(15) NOT NULL,  -- FK
allele_id VARCHAR(15),                   -- FK
mouse_id INT NOT NULL,                   -- FK
parameter_id VARCHAR(30),                -- FK
p_value DOUBLE,
FOREIGN KEY (gene_accession_id) REFERENCES Mouse_genes (gene_accession_id),
FOREIGN KEY (allele_id) REFERENCES Mouse_alleles (allele_id),
FOREIGN KEY (mouse_id) REFERENCES Mouse_id (mouse_id),
FOREIGN KEY (parameter_id) REFERENCES Parameters (parameter_stable_id)
);

-- SOURCE: the 11 lacz_* field names IN IMPC analysis files
CREATE TABLE Tissues(
tissue_id TINYINT AUTO_INCREMENT PRIMARY KEY,  -- PK (sql will number)
tissue_name VARCHAR(30) NOT NULL UNIQUE
);

INSERT INTO Tissues (tissue_name) VALUES
('blood'), ('brain'), ('colon'), ('eye'), ('heart'), ('kidney'),
('liver'), ('lung'), ('skeletal muscle'), ('skin'), ('vascular system');

-- Joining table. SOurce:lacz_* values in IMPC analysis files
CREATE TABLE Analysis_tissue_expression(
analysis_id CHAR(12) NOT NULL,       -- PK
tissue_id TINYINT NOT NULL,          -- PK
expression_level VARCHAR(30) NOT NULL,
PRIMARY KEY (analysis_id, tissue_id),
FOREIGN KEY (analysis_id) REFERENCES Analyses (analysis_id),
FOREIGN KEY (tissue_id) REFERENCES Tissues (tissue_id)
);

-- Bespoke task: overlap flag
-- brief asks to flag human phenotype data that overlaps IMPC
-- data. View is a saved query: works out each time read
-- therefore, flag can never become obsolete when new data loaded
-- use like table: SELECT * FROM Human_phenotype_overlap WHERE in_IMPC_data = 1;
CREATE VIEW Human_phenotype_overlap AS
SELECT o.Ortholog_id,
h.Human_gene_symbol,
h.HGNC_id,
g.Gene_symbol AS mouse_gene_symbol,
g.gene_accession_id,
EXISTS (SELECT 1 FROM Analyses a
WHERE a.gene_accession_id = g.gene_accession_id) AS in_IMPC_data
FROM Orthologs_human_mouse o
JOIN Human_genes h ON h.HGNC_id = o.HGNC_id
JOIN Mouse_genes g ON g.gene_accession_id = o.Mouse_gene_id;
