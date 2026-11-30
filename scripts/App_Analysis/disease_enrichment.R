# ============================================================
# Disease Ontology Enrichment
# ============================================================

library(clusterProfiler)
library(MariaDB)

#conn <- dbConnect(
#  MariaDB(),
#  host="localhost",
#  # arguments that can 
#  port = 3306,
#  username = "root",
#  password = "YOUR PASSWORD",
#  dbname   = "curlydb"
# )


disease_enrichment_sql <- function(genes, connection,
                               fdr_cutoff = 0.05,
                               min_overlap = 2) {
  
  # Returns disease terms with BH-adjusted p < 0.05
  # and at least two overlapping genes by default
  # Optional background_genes specifies the eligible gene universe
  
  # Prepare unique disease–gene associations
  term2gene <- dbGetQuery(connection, "SELECT dg.disease_ontology_id, ohm.mouse_gene_id FROM disease_genes dg JOIN orthologs_human_mouse ohm ON dg.ortholog_id = ohm.ortholog_id;")
  term2name <- dbGetQuery(connection, "SELECT * FROM human_disease_ontologies hdo") 
  
  background_genes <- unique(term2gene$mouse_gene_id)
  
  
  # Clean the list of input genes
  genes <- intersect(unique(genes[!is.na(genes) & genes != ""]),
                     background_genes)
  
  # Return an empty table if there are no matching input genes
  if (length(genes) == 0) return(data.frame())
  
  # Perform enrichment with BH multiple-testing correction
  results <- enricher(
    gene = genes,
    universe = background_genes,
    TERM2GENE = term2gene,
    TERM2NAME = term2name,
    pAdjustMethod = "BH",
    pvalueCutoff = 1,
    qvalueCutoff = 1,
    minGSSize = 1
  )
  
  # Handle analyses with no enrichment results
  if (is.null(results)) return(data.frame())
  
  
  results <- as.data.frame(results)
  
  # Retain significant terms with sufficient gene overlap
  results <- results[
    !is.na(results$p.adjust) &
      results$p.adjust < fdr_cutoff &
      results$Count >= min_overlap,
    ,
    drop = FALSE]
  
  return(results)
}
