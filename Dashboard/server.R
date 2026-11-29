# Plotting packages
library(ggplot2)



# Give source scripts.
source("../Scripts/Cluster/Query.R")
source("../Scripts/Cluster/Eval_Grouping.R")
source("../Scripts/Cluster/Distance.R")
source("../Scripts/Cluster/ClusterHeatMap.R")
source("../Scripts/Cluster/K_medoids.R")
source("../Scripts/Cluster/DimRed.R")

phenotype_data_queried = FALSE
phenotye_dist_matrix_calculated   = FALSE

# ============================================================================ #
# ================================== Server ================================== #
# ============================================================================ #
server <- function(input, output, session){
  # ======= Query and evaluate Phenotype Data ============ #
  # ====================================================== #  
  observeEvent(
    input$Phenotype_Query, # <- Observes the reactive value of the actionbutton.
    # Runs when the reactive value changes.
    {
      # Take inputs from the UI and query the phenotypes data
      pheno_data <<- query_phenotype(
        life_stages = input$Phenotype_life_stage_selection,
        param_grouping = input$Param_Grouping)
      # Evaluate the groupings selected
      evaluations <- eval_phenogroups(pheno_data,input$Param_Grouping)
      
      # Output the phenotype data to the screen
      output$total_records <- renderText({paste("Total Records:",evaluations[1])})
      output$total_genes <- renderText({paste("Total Genes:",evaluations[2])})
      output$total_params <- renderText({paste("Total Parameters:",evaluations[3]) })
      output$evaluate_groupings <- renderPlot(evaluations[4])
      
      # Set this parameter to be TRUE (in the global namespace)
      # so the user can be allowed to do the next step.
      phenotype_data_queried <<- TRUE
    }
  )
  
  
  # = Calculate a distance matrix for the phenotype data = #
  # ====================================================== #
  observeEvent(
    input$Phenotype_distance,
    {
      if (phenotype_data_queried){
        # Tell the user that the calculation has started
        output$distance_status <- renderText({"Calculating distances..... this may take a few seconds"})
        
        # Do the calculation
        pheno_dist_matrix <<- pheno_distmatrix(
          in_pheno_data = pheno_data,
          distance = input$DistanceChoice,
          in_sig_level = input$Signif_level)
        
        # outputs
        output$distance_status <- renderText({"Distance Matrix Complete!"})
        phenotye_dist_matrix_calculated <<- TRUE        
        
      }
      else{
        output$distance_status <- renderText({"Please Query the Database First!"})
      }
    }
  )
  # ======== Visualise phenotypes distance matrix ======== #
  # ====================================================== #
  observeEvent(
    input$Visualise_pheno_heatmap,
    {
      if (phenotye_dist_matrix_calculated){
        output$matrix_heatmap <- renderPlot(cluster_heatmap(pheno_dist_matrix))
        
      }else{
        print("Generate distance matrix first")
      }})
  
  # generate phenotype elbow plot.
  observeEvent(
    input$PhenoElbow,
    output$phenoelbow_plot <- renderPlot(optimise_k(in_d_matrix=pheno_dist_matrix, randomseed=input$randomseed))
  )
  
  # ============== Run phenotype clustering ============== #
  # ====================================================== #
  observeEvent(
    input$run_pheno_clustering,
    {
      clusters <<- clustering(
        in_d_matrix = pheno_dist_matrix,
        randomseed=input$randomseed,
        cluster_method = input$select_pheno_clustering,
        k= input$k_pheno
        
        
      )
      
      
      updateSelectInput(session, "select_cluster",
                        choices = seq_len(input$k_pheno),
                        selected = 1)
      
      
    }
    
    
  )
  
  
  
  # ==== Visualise phenotypes dimension reduction plot === #
  # ====================================================== #
  observeEvent(
    input$Visualise_pheno_heatmap,
    {
      if (phenotye_dist_matrix_calculated){
        output$matrix_heatmap <- renderPlot(cluster_heatmap(pheno_dist_matrix))
        
      }else{
        print("Generate distance matrix first")
      }})
  
  # generate phenotype elbow plot.
  observeEvent(
    input$Generate_pheno_dimred_plot,
    {
      output$pheno_dimred_plot <- renderPlot(
        
        plot_dimred(embeddings_df = get_embeddings(
          
          in_dist_matrix = pheno_dist_matrix,
          random_seed=input$randomseed,
          dimred_method = input$pheno_dimred,
          hyper_param = input$hyper_param),
          
          include_clusters=input$pheno_include_clustering,
          cluster_df = clusters
        )
      )})
  
}
