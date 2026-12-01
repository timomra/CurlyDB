library(glue)
library(ggplot2)
library(RColorBrewer)

phewas_plot <-function(connection,gene,random_seed,sig_level){
  set.seed(random_seed)
  
  # Query the database
  q <- glue(
    "
    SELECT a.p_value , p.parameter_name, pg.group_name 
    FROM mouse_genes mg 
    JOIN analyses a 
      ON a.gene_accession_id = mg.gene_accession_id
    JOIN parameters p 
      ON p.parameter_stable_id = a.parameter_id 
    LEFT JOIN parameter_group_members pgm 
      ON pgm.parameter_stable_id  =  p.parameter_stable_id
    LEFT JOIN parameter_groups pg 
      ON pg.group_id = pgm.group_id 
    WHERE mg.gene_symbol = '{gene}'
    ORDER BY pg.group_name DESC
    "
  )
  
  phewas_data <- dbGetQuery(connection, q)
  
  # replace ungrouped parameters with "other" so that they still look nice on our plot
  phewas_data$group_name[is.na(phewas_data$group_name)] <- "Other"
  
  # replace missing p-values with 1 to show that it was measured, but 
  # that we have no reason to think it's significant
  phewas_data$p_value[is.na(phewas_data$p_value)] <- 1
  
  
  phewas_data$log10 <- -log10(phewas_data$p_value)
  
  colourCount <- length(unique(phewas_data$group_name))
  getPalette <- colorRampPalette(brewer.pal(9, "Set1"))
  
  # Create the plot 
  p <- ggplot(data=phewas_data, aes(x=group_name,y=log10, color=group_name)) +
    scale_colour_manual(values = getPalette(colourCount)) +
    theme(axis.text.x = element_text(angle = 45, hjust = 1, vjust = 1), legend.position = "none") +
    geom_jitter(width = 0.1,)+
    geom_hline(yintercept =  -log10(sig_level),)+
    labs(color="group_name", 
         size="log10",
         x="Parameter Group", 
         y="-log10(p-value)",
         main = "PheWAS plot")
  
  
  # Finally, reformat the data table to be presented.
  phewas_data_clean <- phewas_data[order(phewas_data$p_value), c("parameter_name", "group_name", "p_value", "log10")]
  names(phewas_data_clean) <- c("Parameter", "Group", "P-value", "-log10(P)")
  phewas_data_clean[, 3:4] <- signif(phewas_data_clean[, 3:4], 3)

  return(list(
    plot=p,
    phewas_data = phewas_data))
}


