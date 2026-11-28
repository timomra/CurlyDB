
-- Group 13: load the data into CurlyDB (simple version)
-- 
-- Run AFTER 1_create_database_group_13_DCDM.sql
--
-- HOW TO RUN (DBeaver) if you want to do this locally
--   1. CHange @set project line below to folder that holds the Data folder 
--   2. Click connection settings -> Driver proerties: allowLoadllocalInfile = true
--   3. Alt+X to eun whole script should take around a minute.
--
-- HOW IT WORKS
-- Step 1  All fioles are copied into a "staging" table, has all the same columns as
-- file and is all text
-- Step 2  Tidy staging tables: remove spaces, NA -> NULL for SQL 
-- Step 3  Fill real tables, parents first (Primary key holding)
-- Step 4  CHeck what didnt load, delete staging tables and count rows as a final check
--
-- FILES EXPECTED IN <project>/Data/
--   Cleaned_Data_1.csv, Parameters_withGroups.csv, Procedures_extra_info.csv,
--   Parameter_group.csv, Parameter_group_member.csv,
--   Disease_information_clean.txt, bespokeTask_clean.txt, chrom3_clean.txt,
--   MRK_ENSEMBL.rpt, MGI_PhenotypicAllele.rpt, HOM_MouseHumanSequence.rpt
-- ============================================================================

-- CHANGE THIS ONE LINE to your project folder 
@set project = C:/Users/ozzie/Desktop/DCDM_GROUP_PROJECT/dump    
-- 

USE CurlyDB;

DROP TABLE IF EXISTS stg_analysis, stg_params, stg_proc, stg_members, stg_disease,
                     stg_bespoke, stg_chrom3, stg_mrk, stg_allele, stg_hom,
                     stg_seq, stg_pairs, stg_genes, stg_allele_pick, stg_lacz;

-- This is done to have a fresh new load each time the code is run, if there are 
-- any remnants from prior runs,also if anything goes wrong can start afresh

-- 
-- STEP 1: COPY EACH FILE INTO A STAGING TABLE
-- 
-- Each staging table has the same columns as its file, in the same order.
-- CSV files:  fields terminated by ','   values are separated by commas
--             enclosed by  '"'            values may be in "quotes"
--             ignore 1 lines             skip the header row of file
-- Tab files:  fields terminated by '\t'  values are separated by tabs
-- The INDEX lines make look-ups in Step 3 fast (like the index of a book).

-- Analysis data (Cleaned_Data_1.csv)
-- allele_symbol is COLLATE utf8mb4_bin: compared letter by letter, so
-- capitals matter (MGI has alleles that differ only in their capitals)
CREATE TABLE stg_analysis (
  row_no VARCHAR(10), analysis_id VARCHAR(20), gene_accession_id VARCHAR(20),
  strain_name VARCHAR(60), mouse_life_stage VARCHAR(30), parameter_stable_id VARCHAR(40),          -- all columns in same order as file
  parameter_name VARCHAR(200), p_value VARCHAR(40),                                                -- everything varchar staging table has no rules
  allele_symbol VARCHAR(100) COLLATE utf8mb4_bin,
  lacz_blood VARCHAR(40), lacz_brain VARCHAR(40), lacz_colon VARCHAR(40), lacz_eye VARCHAR(40),
  lacz_heart VARCHAR(40), lacz_kidney VARCHAR(40), lacz_liver VARCHAR(40), lacz_lung VARCHAR(40),
  lacz_skeletal_muscle VARCHAR(40), lacz_skin VARCHAR(40), lacz_vascular_system VARCHAR(40),
  file VARCHAR(40), gene_symbol VARCHAR(60),
  INDEX (analysis_id), INDEX (gene_accession_id), INDEX (allele_symbol),
  INDEX (parameter_stable_id));
LOAD DATA LOCAL INFILE '${project}/Data/Cleaned_Data.csv' INTO TABLE stg_analysis
  FIELDS TERMINATED BY ',' 
  IGNORE 1 LINES;

-- Parameters (Parameters_withGroups.csv)
CREATE TABLE stg_params (
  parameterId VARCHAR(40), impcParameterOrigId VARCHAR(20), name VARCHAR(200),
  description TEXT, group_id VARCHAR(10),
  INDEX (parameterId), INDEX (impcParameterOrigId));
LOAD DATA LOCAL INFILE '${project}/Data/Parameters_withGroups.csv' INTO TABLE stg_params
  FIELDS TERMINATED BY ',' ENCLOSED BY '"'
  IGNORE 1 LINES;

-- Procedures (Procedures_extra_info.csv)
CREATE TABLE stg_proc (
  row_no VARCHAR(10), impcParameterOrigId VARCHAR(20), name VARCHAR(200),
  description TEXT, isMandatory VARCHAR(10), procedure_stable_id VARCHAR(40),
  procedure_key VARCHAR(40),
  INDEX (impcParameterOrigId));
LOAD DATA LOCAL INFILE '${project}/Data/Procedures_extra_info.csv' INTO TABLE stg_proc
  FIELDS TERMINATED BY ',' ENCLOSED BY '"'
  IGNORE 1 LINES;

-- Parameter groups (Parameter_group.csv): already the right shape, so they
-- go straight into the real table
LOAD DATA LOCAL INFILE '${project}/Data/Parameter_group.csv' INTO TABLE Parameter_groups
  FIELDS TERMINATED BY ',' ENCLOSED BY '"'
  IGNORE 1 LINES;

-- Parameter group members (Parameter_group_member.csv)
CREATE TABLE stg_members (group_id VARCHAR(10), parameter_stable_id VARCHAR(40));
LOAD DATA LOCAL INFILE '${project}/Data/Parameter_group_member.csv' INTO TABLE stg_members
  FIELDS TERMINATED BY ',' ENCLOSED BY '"'
  IGNORE 1 LINES;

-- Disease information (Disease_information_clean.txt): starts with 18 '#' lines
CREATE TABLE stg_disease (
  human_symbol VARCHAR(400), human_name VARCHAR(400), hgnc_id VARCHAR(40),
  do_term VARCHAR(400), do_id VARCHAR(40), genotype_ids TEXT,
  mouse_symbol VARCHAR(60), mgi_id VARCHAR(40),
  INDEX (hgnc_id), INDEX (mgi_id));
LOAD DATA LOCAL INFILE '${project}/Data/Disease_information.txt' INTO TABLE stg_disease
  FIELDS TERMINATED BY '\t'
  IGNORE 18 LINES;           -- top of file has #comments

-- Human Phenotype file (bespokeTask_clean.txt): no header; each line ends
-- with a tab, which makes an empty 6th column
CREATE TABLE stg_bespoke (
  human_symbol VARCHAR(60), entrez_id VARCHAR(40), mouse_symbol VARCHAR(60),
  mgi_id VARCHAR(40), mp_ids TEXT, empty_end VARCHAR(200),                      -- mp ids given TEXT as can have many
  INDEX (mgi_id), INDEX (entrez_id));
LOAD DATA LOCAL INFILE '${project}/Data/bespokeTask.txt' INTO TABLE stg_bespoke
  FIELDS TERMINATED BY '\t';

-- Chromosome 3 genes, transcripts and exons (chrom3_clean.txt)
CREATE TABLE stg_chrom3 (
  gene_stable_id VARCHAR(40), transcript_stable_id VARCHAR(40), gene_name VARCHAR(60),
  exon_stable_id VARCHAR(40), exon_start VARCHAR(20), exon_end VARCHAR(20), exon_rank VARCHAR(10),
  INDEX (gene_stable_id), INDEX (transcript_stable_id));
LOAD DATA LOCAL INFILE '${project}/Data/chrom3.txt' INTO TABLE stg_chrom3
  FIELDS TERMINATED BY '\t'
  IGNORE 1 LINES;

-- MGI genes (MRK_ENSEMBL.rpt): 13 columns, no header.
-- Only mgi_id, symbol and ensembl_id are used.
CREATE TABLE stg_mrk (
  mgi_id VARCHAR(20), symbol VARCHAR(60), name TEXT, cm_position TEXT, chromosome TEXT,    -- unused columns are designated with TEXT
  ensembl_id VARCHAR(40), ensembl_transcripts TEXT, ensembl_proteins TEXT,
  feature_types TEXT, genome_start TEXT, genome_end TEXT, strand TEXT, biotypes TEXT,
  INDEX (mgi_id));
LOAD DATA LOCAL INFILE '${project}/Data/MRK_ENSEMBL.rpt' INTO TABLE stg_mrk
  FIELDS TERMINATED BY '\t';

-- MGI alleles (MGI_PhenotypicAllele.rpt): 13 columns, starts with 7 '#' lines.
-- Only allele_id, symbol and gene_mgi_id are used.
CREATE TABLE stg_allele (
  allele_id VARCHAR(20), symbol VARCHAR(150) COLLATE utf8mb4_bin, allele_name TEXT,
  allele_type TEXT, allele_attribute TEXT, pubmed_id TEXT, gene_mgi_id VARCHAR(20),
  gene_symbol TEXT, refseq_id TEXT, ensembl_id TEXT, mp_ids TEXT, synonyms TEXT,
  gene_name TEXT,
  INDEX (allele_id), INDEX (symbol));
LOAD DATA LOCAL INFILE '${project}/Data/MGI_PhenotypicAllele.rpt' INTO TABLE stg_allele
  FIELDS TERMINATED BY '\t'
  IGNORE 7 LINES;                   -- #comment of 7 lines at top of file

-- MGI mouse/human homology (HOM_MouseHumanSequence.rpt): 13 columns, header.
-- Only organism, symbol, entrez_id and hgnc_id are used.
CREATE TABLE stg_hom (
  class_key TEXT, organism VARCHAR(40), taxon_id TEXT, symbol VARCHAR(60),
  entrez_id VARCHAR(20), mgi_id TEXT, hgnc_id VARCHAR(20), omim_id TEXT,
  genetic_location TEXT, coordinates TEXT, refseq_nucleotide TEXT,
  refseq_protein TEXT, swissprot_id TEXT,
  INDEX (entrez_id), INDEX (hgnc_id));
LOAD DATA LOCAL INFILE '${project}/Data/HOM_MouseHumanSequence.rpt' INTO TABLE stg_hom
  FIELDS TERMINATED BY '\t'
  IGNORE 1 LINES;



-- STEP 2: TIDY THE STAGING TABLES

-- TRIM(x)          removes spaces at both ends, otherwise same values with different spacing wouldn't match
-- NULLIF(x, 'NA')  gives NULL if x is 'NA' (how R writes a missing value) - basically converting na to null for SQL

UPDATE stg_analysis SET
  row_no               = NULLIF(TRIM(BOTH '"' FROM TRIM(row_no)), 'NA'),
  analysis_id          = NULLIF(TRIM(BOTH '"' FROM TRIM(analysis_id)), 'NA'),
  gene_accession_id    = NULLIF(TRIM(BOTH '"' FROM TRIM(gene_accession_id)), 'NA'),
  strain_name          = NULLIF(TRIM(BOTH '"' FROM TRIM(strain_name)), 'NA'),
  mouse_life_stage     = NULLIF(TRIM(BOTH '"' FROM TRIM(mouse_life_stage)), 'NA'),
  parameter_stable_id  = NULLIF(TRIM(BOTH '"' FROM TRIM(parameter_stable_id)), 'NA'),
  parameter_name       = NULLIF(TRIM(BOTH '"' FROM TRIM(parameter_name)), 'NA'),
  p_value              = NULLIF(TRIM(BOTH '"' FROM TRIM(p_value)), 'NA'),
  allele_symbol        = NULLIF(TRIM(BOTH '"' FROM TRIM(allele_symbol)), 'NA'),
  lacz_blood           = NULLIF(TRIM(BOTH '"' FROM TRIM(lacz_blood)), 'NA'),
  lacz_brain           = NULLIF(TRIM(BOTH '"' FROM TRIM(lacz_brain)), 'NA'),
  lacz_colon           = NULLIF(TRIM(BOTH '"' FROM TRIM(lacz_colon)), 'NA'),
  lacz_eye             = NULLIF(TRIM(BOTH '"' FROM TRIM(lacz_eye)), 'NA'),
  lacz_heart           = NULLIF(TRIM(BOTH '"' FROM TRIM(lacz_heart)), 'NA'),
  lacz_kidney          = NULLIF(TRIM(BOTH '"' FROM TRIM(lacz_kidney)), 'NA'),
  lacz_liver           = NULLIF(TRIM(BOTH '"' FROM TRIM(lacz_liver)), 'NA'),
  lacz_lung            = NULLIF(TRIM(BOTH '"' FROM TRIM(lacz_lung)), 'NA'),
  lacz_skeletal_muscle = NULLIF(TRIM(BOTH '"' FROM TRIM(lacz_skeletal_muscle)), 'NA'),
  lacz_skin            = NULLIF(TRIM(BOTH '"' FROM TRIM(lacz_skin)), 'NA'),
  lacz_vascular_system = NULLIF(TRIM(BOTH '"' FROM TRIM(lacz_vascular_system)), 'NA'),
  file                 = NULLIF(TRIM(BOTH '"' FROM TRIM(file)), 'NA'),
  gene_symbol          = NULLIF(TRIM(BOTH '"' FROM TRIM(gene_symbol)), 'NA');
DELETE FROM stg_analysis WHERE analysis_id IS NULL;          -- empty rows at bottom of data full of NA

UPDATE stg_params SET parameterId = TRIM(parameterId), name = TRIM(name),
  description = NULLIF(TRIM(description), 'NA');
UPDATE stg_proc SET name = NULLIF(TRIM(name), 'NA'), description = NULLIF(TRIM(description), 'NA');
UPDATE stg_members SET parameter_stable_id = TRIM(parameter_stable_id);

-- The disease and bespoke files are padded with spaces
UPDATE stg_disease SET human_symbol = TRIM(human_symbol), human_name = TRIM(human_name),
  hgnc_id = TRIM(hgnc_id), do_term = TRIM(do_term), do_id = TRIM(do_id),
  genotype_ids = TRIM(genotype_ids), mouse_symbol = TRIM(mouse_symbol), mgi_id = TRIM(mgi_id);
UPDATE stg_bespoke SET human_symbol = TRIM(human_symbol), entrez_id = TRIM(entrez_id),
  mouse_symbol = TRIM(mouse_symbol), mgi_id = TRIM(mgi_id), mp_ids = TRIM(mp_ids);

-- Safety net for file has more '#' comment lines than expected
DELETE FROM stg_disease WHERE human_symbol LIKE '#%';
DELETE FROM stg_allele  WHERE allele_id LIKE '#%';

-- Only human genes with an HGNC ID needed from homology report
DELETE FROM stg_hom WHERE organism <> 'human' OR hgnc_id = '';



-- STEP 2b: HELPER TABLES

-- The numbers 1 to 1000, used to split lists such as "MP:0001, MP:0002".
-- WITH RECURSIVE counts up: start at 1, add 1 until 1000.
CREATE TABLE stg_seq (n INT PRIMARY KEY);
INSERT INTO stg_seq (n)
WITH RECURSIVE numbers AS (
  SELECT 1 AS n
  UNION ALL
  SELECT n + 1 FROM numbers WHERE n < 1000)
SELECT n FROM numbers;

-- Human-mouse gene pairs (orthologs):
--   from the bespoke file: human Entrez ID -> HGNC ID through the homology report (HOM_MouseHUmansequence.rpt)
--   from the disease file: HGNC ID given directly
-- UNION puts the two lists together and removes repeated pairs.
CREATE TABLE stg_pairs (hgnc_id VARCHAR(20), mgi_id VARCHAR(20), PRIMARY KEY (hgnc_id, mgi_id));  -- stops same pair being stored twice
INSERT INTO stg_pairs (hgnc_id, mgi_id)
SELECT h.hgnc_id, b.mgi_id                                                                        -- a letter with a dot preceding variable is an assigned nickname
FROM stg_bespoke b
JOIN stg_hom h ON h.entrez_id = b.entrez_id
UNION
SELECT hgnc_id, mgi_id FROM stg_disease WHERE hgnc_id <> '' AND mgi_id <> '';

-- Which MGI allele ID each allele symbol in the data stands for.
-- Both symbol columns are utf8mb4_bin, so = compares capitals exactly.
CREATE TABLE stg_allele_pick (
  allele_symbol VARCHAR(100) COLLATE utf8mb4_bin PRIMARY KEY,
  allele_id VARCHAR(20), gene_mgi_id VARCHAR(20));

-- (a) Symbols spelled exactly as in MGI
INSERT INTO stg_allele_pick (allele_symbol, allele_id)
SELECT d.allele_symbol, MIN(a.allele_id)                                                     -- MIN, picks only one id instead of multiple
FROM (SELECT DISTINCT allele_symbol FROM stg_analysis WHERE allele_symbol IS NOT NULL) d     -- query in brackets lists different allele symbol in data once
JOIN stg_allele a ON a.symbol = d.allele_symbol                                              -- brackets after FROM allow use of query's result like a table (d)
GROUP BY d.allele_symbol;                                                                    -- one result row per symbol

-- (b) The rest: match ignoring capitals (LOWER makes both sides lower case),
--     but only if exactly one MGI symbol matches (HAVING ... = 1)
INSERT INTO stg_allele_pick (allele_symbol, allele_id)
SELECT d.allele_symbol, MIN(a.allele_id)
FROM (SELECT DISTINCT allele_symbol FROM stg_analysis WHERE allele_symbol IS NOT NULL) d
JOIN stg_allele a ON LOWER(a.symbol) = LOWER(d.allele_symbol)
WHERE d.allele_symbol NOT IN (SELECT allele_symbol FROM stg_allele_pick)
GROUP BY d.allele_symbol
HAVING COUNT(DISTINCT a.symbol) = 1;

-- Add the gene each allele belongs to
UPDATE stg_allele_pick p
JOIN stg_allele a ON a.allele_id = p.allele_id
SET p.gene_mgi_id = a.gene_mgi_id;

-- Every mouse gene the database needs (Mouse_genes is the parent of many
-- tables): genes in the analysis data, in the gene pairs, the alleles'
-- genes, and the chromosome 3 genes
CREATE TABLE stg_genes (mgi_id VARCHAR(20) PRIMARY KEY);
INSERT INTO stg_genes (mgi_id)
SELECT gene_accession_id FROM stg_analysis WHERE gene_accession_id IS NOT NULL
UNION SELECT mgi_id FROM stg_pairs
UNION SELECT gene_mgi_id FROM stg_allele_pick WHERE gene_mgi_id <> ''
UNION SELECT m.mgi_id FROM stg_mrk m WHERE m.ensembl_id IN (SELECT gene_stable_id FROM stg_chrom3);




-- STEP 3: FILL THE REAL TABLES (parents first)


-- INSERT INTO ... SELECT  inserts the result of a query
-- MIN(x)                  picks one value when several rows match
-- COALESCE(a, b, ...)     the first of a, b, ... that is not NULL

-- Mouse_genes: Ensembl ID and symbol from MGI. If MGI has no symbol, the
-- symbol from the group's files is used.
INSERT INTO Mouse_genes (gene_accession_id, gene_stable_id, Gene_symbol)
SELECT g.mgi_id,
(SELECT MIN(m.ensembl_id) FROM stg_mrk m WHERE m.mgi_id = g.mgi_id AND m.ensembl_id <> ''),
COALESCE((SELECT MIN(m.symbol)        FROM stg_mrk m        WHERE m.mgi_id = g.mgi_id),
(SELECT MIN(a.gene_symbol)   FROM stg_analysis a   WHERE a.gene_accession_id = g.mgi_id),
(SELECT MIN(b.mouse_symbol)  FROM stg_bespoke b    WHERE b.mgi_id = g.mgi_id),
(SELECT MIN(d.mouse_symbol)  FROM stg_disease d    WHERE d.mgi_id = g.mgi_id),
(SELECT MIN(p.allele_symbol) FROM stg_allele_pick p WHERE p.gene_mgi_id = g.mgi_id))
FROM stg_genes g;

-- Mouse_transcripts: one row per transcript whose gene is in Mouse_genes
INSERT INTO Mouse_transcripts (transcript_stable_ID, Gene_stable_id)
SELECT DISTINCT c.transcript_stable_id, c.gene_stable_id
FROM stg_chrom3 c
JOIN Mouse_genes g ON g.gene_stable_id = c.gene_stable_id;

-- Mouse_exons: one row per exon (GROUP BY), for the transcripts kept above
INSERT INTO Mouse_exons (Exon_stable_ID, Exon_region_start, Exon_region_end)
SELECT c.exon_stable_id, MIN(c.exon_start), MIN(c.exon_end)
FROM stg_chrom3 c
JOIN Mouse_transcripts t ON t.transcript_stable_ID = c.transcript_stable_id
GROUP BY c.exon_stable_id;

-- mouse_Exon_Transcripts: which exons in transcript and order
INSERT INTO Mouse_Exon_Transcripts (Exon_stable_ID, Transcript_stable_id, Exon_rank_in_transcript)
SELECT c.exon_stable_id, c.transcript_stable_id, MIN(c.exon_rank)
FROM stg_chrom3 c
JOIN Mouse_transcripts t ON t.transcript_stable_ID = c.transcript_stable_id
GROUP BY c.exon_stable_id, c.transcript_stable_id;

-- Mouse_alleles: the MGI alleles used in the analysis data
INSERT INTO Mouse_alleles (allele_id, gene_accession_id, Allele_symbol)
SELECT p.allele_id, MIN(p.gene_mgi_id), MIN(a.symbol)
FROM stg_allele_pick p
JOIN stg_allele a ON a.allele_id = p.allele_id
GROUP BY p.allele_id;

-- Human_genes: symbol and Entrez ID from the homology report, name from the
-- disease file. NULLIF(..., '') turns an empty Entrez ID into NULL.
INSERT INTO Human_genes (HGNC_id, Human_gene_name, Human_gene_symbol, Human_Entrez_Gene_ID)
SELECT p.hgnc_id,
(SELECT MIN(d.human_name) FROM stg_disease d WHERE d.hgnc_id = p.hgnc_id),
COALESCE((SELECT MIN(h.symbol)       FROM stg_hom h     WHERE h.hgnc_id = p.hgnc_id),
(SELECT MIN(d.human_symbol) FROM stg_disease d WHERE d.hgnc_id = p.hgnc_id)),
(SELECT NULLIF(MIN(h.entrez_id), '') FROM stg_hom h WHERE h.hgnc_id = p.hgnc_id)
FROM (SELECT DISTINCT hgnc_id FROM stg_pairs) p;

-- Orthologs_human_mouse: one row per pair; MySQL numbers them (AUTO_INCREMENT).
-- ORDER BY makes the numbering the same every time.
INSERT INTO Orthologs_human_mouse (HGNC_id, Mouse_gene_id)
SELECT hgnc_id, mgi_id FROM stg_pairs ORDER BY hgnc_id, mgi_id;

-- SPLITTING A LIST, e.g. mp_ids = 'MP:1, MP:2, MP:3'
--   number of items = number of commas + 1
--                   = LENGTH(mp_ids) - LENGTH(mp_ids without commas) + 1  -> 3
--   JOIN stg_seq with n <= 3 gives 3 copies of the row: n = 1, 2, 3
--   SUBSTRING_INDEX(mp_ids, ',', n)  = everything before the n-th comma
--   SUBSTRING_INDEX(that, ',', -1)   = the last item of that,  e.g. ' MP:2'
--   TRIM                             = 'MP:2'

-- Mammalian_phenotypes: every MP ID in the bespoke file
INSERT INTO Mammalian_phenotypes (mammalian_phenotype_id)
SELECT DISTINCT TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(b.mp_ids, ',', s.n), ',', -1))     -- trick to slplit a list up
FROM stg_bespoke b
JOIN stg_seq s ON s.n <= LENGTH(b.mp_ids) - LENGTH(REPLACE(b.mp_ids, ',', '')) + 1      -- trick to get right count regardless of length of list
WHERE b.mp_ids <> '';


-- mammalian_phenotypes_orthologs: which phenotypes each gene pair has
-- (a) split the MP lists once into a small table: one row per gene pair + MP ID                        
CREATE TABLE stg_mp_split (entrez_id VARCHAR(40), mgi_id VARCHAR(40), mp_id VARCHAR(20),     -- done as prior to this mysql would hang up on trim substring code
  INDEX (entrez_id));
INSERT INTO stg_mp_split (entrez_id, mgi_id, mp_id)
SELECT DISTINCT b.entrez_id, b.mgi_id, TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(b.mp_ids, ',', s.n), ',', -1))
FROM stg_bespoke b
JOIN stg_seq s ON s.n <= LENGTH(b.mp_ids) - LENGTH(REPLACE(b.mp_ids, ',', '')) + 1
WHERE b.mp_ids <> '';

-- (b) link each MP ID to its ortholog pair
INSERT INTO Mammalian_phenotypes_orthologs (mammalian_phenotype_id, Ortholog_id)
SELECT DISTINCT m.mp_id, o.Ortholog_id
FROM stg_mp_split m
JOIN stg_hom h ON h.entrez_id = m.entrez_id
JOIN Orthologs_human_mouse o ON o.HGNC_id = h.hgnc_id AND o.Mouse_gene_id = m.mgi_id;
DROP TABLE stg_mp_split;

-- Human_disease_ontologies: one row per disease
INSERT INTO Human_disease_ontologies (Disease_ontology_id, Disease_ontology_term)
SELECT do_id, MIN(do_term)
FROM stg_disease
WHERE do_id <> ''
GROUP BY do_id;

-- disease_genes: which gene pairs are linked to which disease
INSERT INTO Disease_genes (Ortholog_id, Disease_ontology_id)
SELECT DISTINCT o.Ortholog_id, d.do_id
FROM stg_disease d
JOIN Orthologs_human_mouse o ON o.HGNC_id = d.hgnc_id AND o.Mouse_gene_id = d.mgi_id
WHERE d.do_id <> '';

-- disease_models_Mice: the genotype IDs are a list separated by "|"
-- (split the same way as the MP list above)
INSERT INTO Disease_models_Mice (Mouse_genotype_id, Disease_ontology_id)
SELECT DISTINCT TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(d.genotype_ids, '|', s.n), '|', -1)), d.do_id
FROM stg_disease d
JOIN stg_seq s ON s.n <= LENGTH(d.genotype_ids) - LENGTH(REPLACE(d.genotype_ids, '|', '')) + 1
WHERE d.genotype_ids <> '' AND d.do_id <> '';

-- Mouse_id: each strain + life stage combination once - mysql numbers them
INSERT INTO Mouse_id (strain_name, mouse_life_stage)
SELECT DISTINCT strain_name, mouse_life_stage
FROM stg_analysis
WHERE strain_name IS NOT NULL
ORDER BY strain_name, mouse_life_stage;

-- IMPC_Procedures: the procedure code is the first two parts of a parameter
-- ID: SUBSTRING_INDEX(id, '_', 2) turns IMPC_XRY_019_001 into IMPC_XRY.
-- (a) every code used by a parameter, from the reference list and the data
INSERT INTO IMPC_Procedures (procedure_id)
SELECT SUBSTRING_INDEX(parameterId, '_', 2) FROM stg_params
UNION
SELECT SUBSTRING_INDEX(parameter_stable_id, '_', 2) FROM stg_analysis
WHERE parameter_stable_id IS NOT NULL;

-- (b) name and description from Procedures_extra_info.csv, linked through
--     the parameters' orig IDs
UPDATE IMPC_Procedures p SET
 procedure_name = (SELECT MIN(pr.name) FROM stg_proc pr
                    JOIN stg_params pa ON pa.impcParameterOrigId = pr.impcParameterOrigId
                    WHERE SUBSTRING_INDEX(pa.parameterId, '_', 2) = p.procedure_id),
 description    = (SELECT MIN(pr.description) FROM stg_proc pr
                    JOIN stg_params pa ON pa.impcParameterOrigId = pr.impcParameterOrigId
                    WHERE SUBSTRING_INDEX(pa.parameterId, '_', 2) = p.procedure_id);

-- (c) procedures from other pipelines (e.g. MGP_CSD) with no name copy the
--     name of the IMPC procedure of the same type (IMPC_CSD)
UPDATE IMPC_Procedures p
JOIN IMPC_Procedures i ON i.procedure_id = CONCAT('IMPC_', SUBSTRING_INDEX(p.procedure_id, '_', -1))
SET p.procedure_name = i.procedure_name, p.description = i.description
WHERE p.procedure_name IS NULL;

-- Parameters (a): the IMPC reference list. isMandatory = 'TRUE' gives 1 or 0;
-- MAX gives 1 if any version of the parameter is mandatory.
INSERT INTO Parameters (parameter_stable_id, parameter_name, parameter_description, procedure_id, IsMandatory)
SELECT pa.parameterId, MIN(pa.name), MIN(pa.description), SUBSTRING_INDEX(pa.parameterId, '_', 2),
(SELECT MAX(pr.isMandatory = 'TRUE') FROM stg_proc pr
JOIN stg_params p2 ON p2.impcParameterOrigId = pr.impcParameterOrigId
WHERE p2.parameterId = pa.parameterId)
FROM stg_params pa
GROUP BY pa.parameterId;

-- Parameters (b): parameters tested in the data but not in the reference list.
-- Only correctly formed IDs are added (PIPELINE_XXX_000_000). REGEXP checks
-- the pattern: ^ start, [A-Z0-9]{3} exactly 3 letters/digits, [0-9]{3}
-- exactly 3 digits, $ end. A broken ID is counted in Step 4 instead.
INSERT INTO Parameters (parameter_stable_id, parameter_name, procedure_id)
SELECT a.parameter_stable_id, MIN(a.parameter_name), SUBSTRING_INDEX(a.parameter_stable_id, '_', 2)
FROM stg_analysis a
WHERE a.parameter_stable_id REGEXP '^[A-Z][A-Z0-9-]*_[A-Z0-9]{3}_[0-9]{3}_[0-9]{3}$'
AND a.parameter_stable_id NOT IN (SELECT parameter_stable_id FROM Parameters)
GROUP BY a.parameter_stable_id;

-- Parameter_versions: every pipeline version (orig ID) of each parameter
INSERT INTO Parameter_versions (impc_parameter_orig_id, parameter_stable_id, version_name)
SELECT impcParameterOrigId, MIN(parameterId), MIN(name)
FROM stg_params
GROUP BY impcParameterOrigId;

-- Parameter_group_members: only parameters that exist
INSERT INTO Parameter_group_members (group_id, parameter_stable_id)
SELECT m.group_id, m.parameter_stable_id
FROM stg_members m
JOIN Parameters p ON p.parameter_stable_id = m.parameter_stable_id;

-- Analyses:
--   mouse_id is looked up from strain + life stage. <=> means "equal, and
--   NULL matches NULL" (plain = would lose rows with no life stage)
--   allele_id is looked up from the allele symbol. LEFT JOIN keeps the
--   analysis even if no allele matched (allele_id is then NULL)
--   p_value + 0 turns the text into a number
--   analyses with an unknown parameter ID are left out (counted in Step 4)
INSERT INTO Analyses (analysis_id, gene_accession_id, allele_id, mouse_id, parameter_id, p_value)
SELECT a.analysis_id, a.gene_accession_id, p.allele_id, m.mouse_id, a.parameter_stable_id,
       a.p_value + 0
FROM stg_analysis a
JOIN Mouse_id m ON m.strain_name = a.strain_name AND m.mouse_life_stage <=> a.mouse_life_stage
LEFT JOIN stg_allele_pick p ON p.allele_symbol = a.allele_symbol
WHERE a.parameter_stable_id IS NULL
OR a.parameter_stable_id IN (SELECT parameter_stable_id FROM Parameters);

-- Analysis_tissue_expression: the 11 lacZ columns become rows.
-- (a) each SELECT takes one lacZ column and labels it with its tissue name;
--     UNION ALL stacks the 11 results
CREATE TABLE stg_lacz (analysis_id VARCHAR(20), tissue_name VARCHAR(40), expression_level VARCHAR(40));
INSERT INTO stg_lacz
SELECT analysis_id, 'blood',           lacz_blood           FROM stg_analysis
UNION ALL SELECT analysis_id, 'brain',           lacz_brain           FROM stg_analysis
UNION ALL SELECT analysis_id, 'colon',           lacz_colon           FROM stg_analysis
UNION ALL SELECT analysis_id, 'eye',             lacz_eye             FROM stg_analysis
UNION ALL SELECT analysis_id, 'heart',           lacz_heart           FROM stg_analysis
UNION ALL SELECT analysis_id, 'kidney',          lacz_kidney          FROM stg_analysis
UNION ALL SELECT analysis_id, 'liver',           lacz_liver           FROM stg_analysis
UNION ALL SELECT analysis_id, 'lung',            lacz_lung            FROM stg_analysis
UNION ALL SELECT analysis_id, 'skeletal muscle', lacz_skeletal_muscle FROM stg_analysis
UNION ALL SELECT analysis_id, 'skin',            lacz_skin            FROM stg_analysis
UNION ALL SELECT analysis_id, 'vascular system', lacz_vascular_system FROM stg_analysis;

-- (b) swap the tissue name for its number, keep only loaded analyses and
--     only real values (not empty or NA)
INSERT INTO Analysis_tissue_expression (analysis_id, tissue_id, expression_level)
SELECT l.analysis_id, t.tissue_id, TRIM(l.expression_level)
FROM stg_lacz l
JOIN Tissues t ON t.tissue_name = l.tissue_name
JOIN Analyses an ON an.analysis_id = l.analysis_id
WHERE l.expression_level IS NOT NULL AND TRIM(l.expression_level) NOT IN ('', 'NA');



-- STEP 4: CHECKS, CLEAN-UP, ROW COUNTS



-- Every number here should be 0. If not, the cleaned files still contain
-- errors (those rows were NOT loaded).
SELECT 'analyses not loaded' AS check_name, COUNT(*) AS n
FROM stg_analysis WHERE analysis_id NOT IN (SELECT analysis_id FROM Analyses)
UNION ALL
SELECT 'analyses with a badly formed parameter ID', COUNT(*)
FROM stg_analysis WHERE parameter_stable_id NOT REGEXP '^[A-Z][A-Z0-9-]*_[A-Z0-9]{3}_[0-9]{3}_[0-9]{3}$'
UNION ALL
SELECT 'group members whose parameter is unknown', COUNT(*)
FROM stg_members WHERE parameter_stable_id NOT IN (SELECT parameter_stable_id FROM Parameters);

-- For information (not an error): analyses with no allele ID, because their
-- allele symbol was not found in MGI. These analyses DID load.
SELECT 'analyses with an allele symbol not found in MGI' AS info, COUNT(*) AS n
FROM stg_analysis
WHERE allele_symbol IS NOT NULL
AND allele_symbol NOT IN (SELECT allele_symbol FROM stg_allele_pick);

-- Delete the staging tables (so they are not in the database dump)
DROP TABLE stg_analysis, stg_params, stg_proc, stg_members, stg_disease, stg_bespoke,
stg_chrom3, stg_mrk, stg_allele, stg_hom, stg_seq, stg_pairs, stg_genes,
stg_allele_pick, stg_lacz;

-- Row counts (expected numbers from our test build with corrected parameter IDs)
SELECT 'Mouse_genes' AS table_name, COUNT(*) AS n_rows FROM Mouse_genes  -- 23,292
UNION ALL SELECT 'Mouse_transcripts',              COUNT(*) FROM Mouse_transcripts               -- 13,964
UNION ALL SELECT 'Mouse_exons',                    COUNT(*) FROM Mouse_exons                     -- 37,522
UNION ALL SELECT 'Mouse_Exon_Transcripts',         COUNT(*) FROM Mouse_Exon_Transcripts          -- 62,847
UNION ALL SELECT 'Mouse_alleles',                  COUNT(*) FROM Mouse_alleles                   -- 2,854
UNION ALL SELECT 'Human_genes',                    COUNT(*) FROM Human_genes                     -- 19,365
UNION ALL SELECT 'Orthologs_human_mouse',          COUNT(*) FROM Orthologs_human_mouse           -- 28,879
UNION ALL SELECT 'Mammalian_phenotypes',           COUNT(*) FROM Mammalian_phenotypes            -- 27
UNION ALL SELECT 'Mammalian_phenotypes_orthologs', COUNT(*) FROM Mammalian_phenotypes_orthologs  -- 87,310
UNION ALL SELECT 'Human_disease_ontologies',       COUNT(*) FROM Human_disease_ontologies        -- 5,727
UNION ALL SELECT 'Disease_genes',                  COUNT(*) FROM Disease_genes                   -- 13,912
UNION ALL SELECT 'Disease_models_Mice',            COUNT(*) FROM Disease_models_Mice             -- 7,339
UNION ALL SELECT 'Mouse_id',                       COUNT(*) FROM Mouse_id                        -- 36
UNION ALL SELECT 'IMPC_Procedures',                COUNT(*) FROM IMPC_Procedures                 -- 147
UNION ALL SELECT 'Parameters',                     COUNT(*) FROM Parameters                      -- 4,630
UNION ALL SELECT 'Parameter_versions',             COUNT(*) FROM Parameter_versions              -- 5,311
UNION ALL SELECT 'Parameter_groups',               COUNT(*) FROM Parameter_groups                -- 19
UNION ALL SELECT 'Parameter_group_members',        COUNT(*) FROM Parameter_group_members         -- 1,558
UNION ALL SELECT 'Analyses',                       COUNT(*) FROM Analyses                        -- 26,759
UNION ALL SELECT 'Tissues',                        COUNT(*) FROM Tissues                         -- 11
UNION ALL SELECT 'Analysis_tissue_expression',     COUNT(*) FROM Analysis_tissue_expression;     -- 291,407
