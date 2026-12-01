# A script containing functions to query our SQL database
library(glue)


query_phenotype_sql <- function(connection,life_stages,param_grouping_selections){
  # Import the Data
  # ======================== # 
  # ** Replace this with the SQL query
  # The SQL query must retrieve the gene id and the ENSEMBL ID.
  
  # Convert the life stages into a format that can be inserted into the query. 
  life_stage_format <- glue_collapse(single_quote(life_stages), sep = ", ")
  
  # Create the query with the selected life stages inside it
  q <- glue(
      "SELECT 
          mg.gene_accession_id,mg.gene_symbol, a.p_value, p.parameter_stable_id, pg.group_id, pg.group_name 
      FROM Mouse_genes mg 
      JOIN analyses a 
        ON a.gene_accession_id = mg.gene_accession_id 
      JOIN mouse_id mi 
        ON a.mouse_id = mi.mouse_id LEFT 
      JOIN parameters p 
        ON p.parameter_stable_id = a.parameter_id 
      LEFT JOIN parameter_group_members pgm 
        ON pgm.parameter_stable_id = p.parameter_stable_id 
      LEFT JOIN parameter_groups pg
        ON pg.group_id = pgm.group_id 
      WHERE mi.mouse_life_stage IN ({life_stage_format});")
  
  analysis_Data <- dbGetQuery(connection, q)
  
  
  # We now want to make a column that mixes the groupings with individual parameter IDs 
  # so that we can perform a groupby() operation on the groupings while leaving the unselected 
  # ones untouched. (this next part occurs within the pheno_distmatrix() function)  
  
  # To start, set the individual grouping IDs as the default
  analysis_Data$selected_groupings <- analysis_Data$parameter_stable_id
  # Then, if a parameter is within the selected groups, replace it with it's collective group name
  analysis_Data$selected_groupings[analysis_Data$group_name %in% param_grouping_selections] <- analysis_Data$group_name[analysis_Data$group_name %in% param_grouping_selections]
  
  return (analysis_Data)
}










