cluster_selector <- function(pheno_data, clusters, cluster_number){
  cluster_gene_symbol <- merge(clusters, unique(pheno_data[, c("gene_accession_id", "gene_symbol")]), by.x = "row.names", by.y = "gene_accession_id")
  names(cluster_gene_symbol) <- c("MGI accession ID","K medoid cluster", "Gene Symbol") 
  return(cluster_gene_symbol[cluster_gene_symbol[, 2] == cluster_number, ])
}
