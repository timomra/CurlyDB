
library(glue)
library(ggplot2)

targetted_phenotype_plot <- function(connection,phen_id,sig_lev){
  
  q <- glue("
        SELECT DISTINCT mg.gene_symbol 'Gene Symbol',mg.gene_accession_id 'MGI Accession ID',-LOG10(a.p_value) 'log10[p]' FROM analyses a
        JOIN mouse_genes mg
        	ON mg.gene_accession_id = a.gene_accession_id 
        WHERE a.parameter_id = '{phen_id}'
        ORDER BY 'log10[p]' DESC
    ")
  
  df <- dbGetQuery(connection, q)
  
  # insert a p-value of 1 so that we can show this, but also tell the user that we 
  # have no reason to think this gene is significantly associated with this parameter
  df$`log10[p]`[is.na(df$`log10[p]`)] <- -log10(1)
  
  # NoTE: some genes have multiple measurements for the same parameter
  # (because we dont have sex-level or zygosity-level resolution,) 
  # so in these cases 
  p <- ggplot(data = df, aes(x=`log10[p]`,y = reorder(`Gene Symbol`, `log10[p]`))) +
    geom_point() + 
    geom_vline(xintercept=-log10(sig_lev)) + 
    labs(
      title    = paste("Gene associations") ,
      x        = "-log10[p]",
      y        = "Gene symbol", 
      )
  
  return(
    list(
      target_phen_data = df,
      target_phen_plot = p
      
    ))
}








