# source scripts.
source("../Scripts/Cluster/Query.R")
source("../Scripts/Cluster/Eval_Grouping.R")
source("../Scripts/Cluster/Distance.R")
source("../Scripts/Cluster/ClusterHeatMap.R")
source("../Scripts/Cluster/K_medoids.R")
source("../Scripts/Cluster/DimRed.R")
source("../Scripts/Cluster/connect_database.R")


phenotype_data_queried          = FALSE
phenotye_dist_matrix_calculated = FALSE

# ============================================================================ #
# ================================== Server ================================== #
# ============================================================================ #
server <- function(input, output, session){
  
  # ============ Connect to the Database ================= #
  # ====================================================== #
  
  # The eventReactive function creates a reactive conductor (a reactive expression)
    # It treats the action button's reactive variable as a reactive 
    # source, an executes the it's code block whenever that value changes. 
  
    # Unlike observeEvent, it returns a reactive expression, which can
    # then be read by other reactive endpoints (or conductors) can read
  conn <- eventReactive(
    input$test_connection,{
      withProgress(message="attempting to connect...",
                   {connection_tester(
                       host_in=input$db_host,
                       port_in=input$db_port,
                       username_in=input$db_username,
                       password_in=input$db_password,
                       dbname_in = input$db_dbname)})})
  
  # Now create reactive endpoints which are dependent on conn() and which change 
  # the connection message on the screen.
  # Pass either conn(), or just a plain FALSE value into the conn_status_message function depending on whether the button has been pressed yet, allowing the connection
  output$connection_status <- renderUI(conn_status_message(if (input$test_connection) conn() else FALSE)) 
  
  output$connection_failure <- renderText(if (isFALSE(conn())) "Connection failed, please check credentials" else NULL)
  
  
  # ======= Query and evaluate Phenotype Data ============ #
  # ====================================================== #  
  observeEvent(
    input$Phenotype_Query,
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
        pheno_dist_matrix <- pheno_distmatrix(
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
