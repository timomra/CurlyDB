
eval_phenogroups <- function(in_pheno_data){
  # Evaluate the phenotype groupings
  
  # Generate some summaries about the data that has been retrieved
  total_records <- nrow(in_pheno_data)
  total_genes <- n_distinct(in_pheno_data$gene_accession_id)
  total_params <- n_distinct(in_pheno_data$selected_groupings)
  
  return(c(total_records,total_genes,total_params))
}
