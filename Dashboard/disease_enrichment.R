# ============================================================
# Disease Ontology Enrichment
# ============================================================

# Requires clusterProfiler (tested with version 4.20.3)
# Input: Data/Disease_information.txt
# Gene identifiers: mouse MGI accession IDs
# Run from the CurlyDB project directory
# Identify enriched disease terms for a selected list of mouse genes

# Import the supplied disease ontology data
disease_data <- read.delim(
  "Data/Disease_information.txt",
  header = FALSE,
  comment.char = "#",
  quote = "",
  stringsAsFactors = FALSE,
  strip.white = TRUE
)

# Assign column names
names(disease_data) <- c(
  "human_gene_symbol",
  "human_gene_name",
  "hgnc_id",
  "disease_name",
  "disease_id",
  "mouse_genotype_ids",
  "mouse_gene_symbol",
  "mgi_gene_id"
)

### Disease Enrichment Function

disease_enrichment <- function(genes, disease_data,
                               background_genes = NULL,
                               fdr_cutoff = 0.05,
                               min_overlap = 2) {
  
  # Returns disease terms with BH-adjusted p < 0.05
  # and at least two overlapping genes by default
  # Optional background_genes specifies the eligible gene universe
  
  # Prepare unique disease–gene associations
  term2gene <- unique(disease_data[, c("disease_id", "mgi_gene_id")])
  term2name <- unique(disease_data[, c("disease_id", "disease_name")])
  
  # Remove missing identifiers
  term2gene <- term2gene[
    !is.na(term2gene$disease_id) &
      !is.na(term2gene$mgi_gene_id) &
      term2gene$disease_id != "" &
      term2gene$mgi_gene_id != "",
  ]
  
  # Use all annotated genes when no background is supplied
  if (is.null(background_genes)) {
    background_genes <- unique(term2gene$mgi_gene_id)
  }
  
  # Retain unique, annotated background and input genes
  background_genes <- intersect(unique(background_genes),
    term2gene$mgi_gene_id)
  
  genes <- intersect(unique(genes[!is.na(genes) & genes != ""]),
    background_genes)
  
  # Return an empty table if there are no matching input genes
  if (length(genes) == 0) return(data.frame())
  
  # Perform enrichment with BH multiple-testing correction
  results <- clusterProfiler::enricher(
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
    drop = FALSE
  ]
  
  return(results)
}

