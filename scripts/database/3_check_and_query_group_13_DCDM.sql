-- Group 13 DCDM Project: query the genes of interest in CurlyDB 

-- To query other genes, edit the gene list in the WHERE clauses.

-- How queries work
-- Every query starts from Mouse_genes (g) and JOINs to the tables it needs.
-- JOIN keeps only rows that have a match in the other table
-- LEFT JOIN - keeps row even if there is no mathc(other table's columns are then null),
-- so a gene with no disease, can still show up as an example
-- GROUP BY - squashes many rows into one row per group, e.g. per gene;
-- COUNT,SUM and GROUP_CONCAT then summarise each group
-- The single letters are table nicknames: Mouse_genes g ... g.Gene_symbol
-- = gene symbol column of Mouse_genes


USE CurlyDB;

-- Q1. Overview: allele, number of tests and significant resultsper gene
SELECT g.Gene_symbol,g.gene_accession_id, al.allele_id, al.Allele_symbol,
COUNT(*) AS tests,
SUM(an.p_value < 0.05) AS


-- CHECK - are all five genes in the database

SELECT g.Gene_symbol, g.gene_accession_id, g.gene_stable_id
FROM Mouse_genes g
WHERE g.Gene_symbol IN ('Mmp15', 'Aldh3a1', 'Nr1h3', 'Rb12', 'Ednra')
ORDER BY g.Gene_symbol;


-- Q1. Overview: alleles, number of tests and significant results per gene

-- Analyses are found through the gene (an.gene_accession_id), not through the
-- allele, so anlayses whose allele symbol was not found in MGI are still
-- counted. These show as extra row with NULL in the allele columns.
-- p_value < 0.05 is 1 (true) or 0 (false), so SUM counts the true ones

SELECT g.Gene_symbol, g.gene_accession_id, al.allele_id,al.Allele_symbol,
COUNT(*) AS tests,
SUM(an.p_value < 0.05) AS p_below_0_005,
SUM(an.p_value < 1e-4) AS p_below_1e_4      -- 1e-4 = 0.0001
FROM Mouse_genes g 
JOIN Analyses an ON an.gene_accession_id = g.gene_accession_id
LEFT JOIN Mouse_alleles al ON al.allele_id = an.allele.id
WHERE g.Gene_symbol IN ('Mmp15', 'Aldh3a1', 'Nr1h3', 'Rb12', 'Ednra')
GROUP BY g.Gene_symbol, g.gene_accession_id, al.allele_id, al.Allele_symbol
ORDER BY g.Gene_symbol;


-- Q2. Significant results (p < 0.05): what was measured, in which procedure and parameter group, 
-- and in which mice

-- Path of tables: gene -> analyses -> mice strain + life stage -> parameter -> parameter procedure
-- -> parameter group
-- Parameter can be in more than one group ( brain weight is in brain and weight)
-- GROUP_CONCAT(DISTINCT ...) puts all its groups in one cell,
-- GROUP BY an.analyst_id keeps one row per analysis.
-- LEFT JOIN: parameters with no name or no group still show
SELECT g.Gene_symbol, p.parameter_name,
GROUP_CONCAT(DISTINCT pg.group_name ORDER BY pg.group_name SEPARATOR', ')
pr.procedure_name, m.strain_name, m.mouse_life_stage, an.p_value
FROM Mouse_genes g
JOIN Analyses an ON an.gene_accession_id = g.gene_accession_id
JOIN Mouse_id m ON m.mouse_id = an.mouse_id
JOIN Parameters p ON p.parameter_stable_id = an.parameter_id
LEFT JOIN IMPC_Procedures pr ON pr.procedure_id = p.procedure_id
LEFT JOIN Parameter_group_members gm ON gm.parameter_stable_id = p.parameter_stable_id
LEFT JOIN Parameter_groups pg        ON pg.group_id = gm.group_id
WHERE g.Gene_symbol IN ('Mmp15', 'Aldh3a1', 'Nr1h3', 'Rbl2', 'Ednra')
  AND an.p_value < 0.05
GROUP BY an.analysis_id, g.Gene_symbol, p.parameter_name, pr.procedure_name,
m.strain_name, m.mouse_life_stage, an.p_value
ORDER BY g.Gene_symbol, an.p_value;                -- smallest p-value first


-- Q3. Human disease linked to each gene, through its human ortholog

-- Path: mouse gene -> ortholog pair -> human gene -> ortholog pair -> Disease_genes
-- -> disease name
-- LEFT JOIN on the disease tables: a gene with no known disease still shows,
-- with NULL in the disease columns.
SELECT g.Gene_symbol, h.Human_gene_symbol, h.HGNC_id,
d.Disease_ontology_id, d.Disease_ontology_term
FROM Mouse_genes g
JOIN Orthologs_human_mouse o  ON o.Mouse_gene_id = g.gene_accession_id
JOIN Human_genes h ON h.HGNC_id = o.HGNC_id
LEFT JOIN Disease_genes dg ON dg.Ortholog_id = o.Ortholog_id
LEFT JOIN Human_disease_ontologies d  ON d.Disease_ontology_id = dg.Disease_ontology_id
WHERE g.Gene_symbol IN ('Mmp15', 'Aldh3a1', 'Nr1h3', 'Rbl2', 'Ednra')
ORDER BY g.Gene_symbol, d.Disease_ontology_term;

-- Q4. Mammalian Phenotype (MP) terms for each gene pair (bespoke task)

-- Path: mouse gene -> ortholog pair -> human gene, and ortholog pair -> its MP terms
-- GROUP_CONCAT lists all the MP terms of a pair in one cell, in order.
SELECT g.Gene_symbol, h.Human_gene_symbol,
COUNT(mp.mammalian_phenotype_id) AS n_mp_terms,
GROUP_CONCAT(mp.mammalian_phenotype_id ORDER BY mp.mammalian_phenotype_id
SEPARATOR ', ') AS mp_terms
FROM Mouse_genes g
JOIN Orthologs_human_mouse o                ON o.Mouse_gene_id = g.gene_accession_id
JOIN Human_genes h                          ON h.HGNC_id = o.HGNC_id
LEFT JOIN Mammalian_phenotypes_orthologs mp ON mp.Ortholog_id = o.Ortholog_id
WHERE g.Gene_symbol IN ('Mmp15', 'Aldh3a1', 'Nr1h3', 'Rbl2', 'Ednra')
GROUP BY g.Gene_symbol, h.Human_gene_symbol
ORDER BY g.Gene_symbol;


-- Q5.Gene structure: Ensembl ID, number of transcripts and exons

-- Transcripts and exons were only supplied for chromosome 3, so genes on other chromosomes
-- show 0. LEFT JOIN keepsthose genes in the list.
-- COUNT(DISTINCT ...) counts each transcript / exon once (exon can be in several transcript).
SELECT g.Gene_symbol, g.gene_stable_id,
COUNT(DISTINCT t.transcript_stable_ID) AS transcripts,
COUNT(DISTINCT et.Exon_stable_ID)      AS exons
FROM Mouse_genes g
LEFT JOIN Mouse_transcripts t        ON t.Gene_stable_id = g.gene_stable_id
LEFT JOIN Mouse_Exon_Transcripts et  ON et.Transcript_stable_id = t.transcript_stable_ID
WHERE g.Gene_symbol IN ('Mmp15', 'Aldh3a1', 'Nr1h3', 'Rbl2', 'Ednra')
GROUP BY g.Gene_symbol, g.gene_stable_id
ORDER BY g.Gene_symbol;


-- Q6. Where each gene is expressed (lacZ reporter)
-- Path: gene -> analyses -> lacZ result per tissue -> tissue name
-- Only real results are counted ('expression/ no expression'), not
-- 'tissue not available' or 'no data'
-- COUNT(*) number of analyses that gave the result
SELECT g.Gene_symbol, ti.tissue_name, x.expression_level, COUNT(*) AS analyses
FROM Mouse_genes g
JOIN Analyses an                   ON an.gene_accession_id = g.gene_accession_id
JOIN Analysis_tissue_expression x  ON x.analysis_id = an.analysis_id
JOIN Tissues ti                    ON ti.tissue_id = x.tissue_id
WHERE g.Gene_symbol IN ('Mmp15', 'Aldh3a1', 'Nr1h3', 'Rbl2', 'Ednra')
AND x.expression_level IN ('expression', 'no expression')
GROUP BY g.Gene_symbol, ti.tissue_name, x.expression_level
ORDER BY g.Gene_symbol, ti.tissue_name;

-- Q7 Human phenotype overlap flag (bespoke task)

-- Human_phenotype_overlap is the VIEW made in the create script: a saved query
-- that is worked out each time it is read. in_IMPC_data = 1 means the 
-- mouse gene of the pair has IMPC analyses in our database, 0 means it does not.
-- (a) the flag for our five genes
SELECT *
FROM Human_phenotype_overlap
WHERE mouse_gene_symbol IN ('Mmp15', 'Aldh3a1', 'Nr1h3', 'Rbl2', 'Ednra')
ORDER BY mouse_gene_symbol;

-- (b) how many gene pairs overall do / do not overlap with the IMPC data
SELECT in_IMPC_data, COUNT(*) AS gene_pairs
FROM Human_phenotype_overlap
GROUP BY in_IMPC_data;
