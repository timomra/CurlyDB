# source scripts.
source("../scripts/App_Analysis/pheno_cluster_query.R")
source("../scripts/App_Analysis/Eval_Grouping.R")
source("../scripts/App_Analysis/Distance.R")
source("../scripts/App_Analysis/ClusterHeatMap.R")
source("../scripts/App_Analysis/K_medoids.R")
source("../scripts/App_Analysis/DimRed.R")
source("../scripts/App_Analysis/connect_database.R")
source("../scripts/App_Analysis/View_Clusters.R")
source("../scripts/App_Analysis/disease_enrichment.R")
source("../scripts/App_Analysis/PheWAS.R")
source("../scripts/App_Analysis/Phenotype_targetted.R")

# ============================================================================ #
# ================================== Server ================================== #
# ============================================================================ #
server <- function(input, output, session){
  
  # ====================================================== # 
  # ======= Connect to the Database (home page) ========== #
  # ==== (also update UI features that rely on the db) === #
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
  
  
  # Now use the database connection to update the available parameter groupings.
  # Create a reactive endpoint which is triggered by a change in conn()
  observeEvent(
    eventExpr = conn(),
    {
      # to prevent an error from arising, we only trigger this block if a 
      # connection has been established.
      req(!isFALSE(conn()))
      
      # Query the group names. doing it like this means that if we add more 
      # groupings in the future they will show up on the dashboard automatically.    
      group_names <- dbGetQuery(conn(), "SELECT group_name FROM parameter_groups")
      group_names <- setNames(group_names$group_name, group_names$group_name)
      
      # Display the possible groupings that can be selected.
      updateCheckboxGroupInput(
        session,
        inputId="Phenotype_param_group_selection",
        label = h3("Parameter Grouping"), 
        choices = group_names,
        selected= group_names
      ) 
    })
  
  
  # ====================================================== #
  # ============== Targeted Gene Analysis ================ #
  # ====================================================== #
  # update the selectable genes
  genes <- eventReactive(
    eventExpr = conn(),
    {
      # to prevent an error from arising, we only trigger this block if a 
      # connection has been established.
      req(!isFALSE(conn()))
      
      # Query the gene names for which we have analysis data.  
      genes <- dbGetQuery(conn(),
                          "                    
                          SELECT DISTINCT mg.gene_symbol
                          FROM mouse_genes mg 
                          JOIN analyses a 
                            ON a.gene_accession_id = mg.gene_accession_id;")
      
      output$Genes_Selection <- renderDataTable(genes,selection = "single",  rownames = FALSE)
      
      return(genes)
    }
  )
  
  # outputs the name of the selected gene to the screen 
  # (while conveniently also ensuring that the lazy reactive expression gets triggered)
  output$gene_shower <- renderText({
    genes()[input$Genes_Selection_rows_selected,1]
  })
  
  observeEvent(
    input$Genes_Selection_rows_selected,
    {
      phewas <- phewas_plot(
        connection = conn(),
        gene=genes()[input$Genes_Selection_rows_selected,1],
        random_seed=input$randomseed,    # <- as we're using a jitter plot, we need to use a random seed.
        sig_level = input$Signif_level
      )
      
      output$PheWas_plot <- renderPlot(phewas$plot)
      output$gene_phenotype_scores<- renderDataTable(phewas$phewas_data)
    }
  )

  # ====================================================== #
  # =========== Targeted Phenotype Analysis ============== #
  # ====================================================== #
  
  # update the selectable phenotypes 
  pheneotypes <- eventReactive(
    eventExpr = conn(),
    {
      # to prevent an error from arising, we only trigger this block if a 
      # connection has been established.
      req(!isFALSE(conn()))
      
      # Query the gene names for which we have analysis data.  
      pheneotypes <- dbGetQuery(conn(),
                                      "
                                      SELECT p.parameter_stable_id, p.parameter_name, ip.procedure_name 
                                      FROM parameters p
                                      LEFT JOIN impc_procedures ip 
                                      	ON ip.procedure_id = p.procedure_id 
                                      WHERE p.parameter_stable_id IN (SELECT parameter_id FROM analyses)
                                      ")
      
      output$Phenotype_Selection <- renderDataTable(pheneotypes(),selection = "single",  rownames = FALSE)
      return(pheneotypes)})
  
  output$pheno_shower <- renderText({
      pheneotypes()[input$Phenotype_Selection_rows_selected,1]})
  
  
  observeEvent(
    input$Phenotype_Selection_rows_selected,
    {
      phen_target  <- targetted_phenotype_plot(
        connection = conn(),
        phen_id = pheneotypes()[input$Phenotype_Selection_rows_selected,1],
        sig_lev = input$Signif_level)
      
      # As we dont know how many gene's phenotype scores will arise from the query, 
      # we use this lamba expression to dynamically set height
      output$Gene_assoc_with_pheno <- renderPlot(phen_target$target_phen_plot, height = function(){100 + 15 * nrow(phen_target$target_phen_data)})
      
      output$phenotargetdatatable <- renderDataTable(phen_target$target_phen_data)
      
      
    } 
  )
  
  
  # ====================================================== #
  # =============== Phenotype Clustering ================= #
  # ====================================================== #
  
  
  # ======= Query and evaluate Phenotype Data ============ #
  # ====================================================== #
  # Create a reactive expression to store the result of the query, and to help 
  # prevent the app from crashing if the user tries to skip a step.
  pheno_query <- eventReactive(
    input$Phenotype_Query,
    { 
      # Take inputs from the UI and query the phenotypes data
      pheno_data <- query_phenotype_sql(
          connection  = conn(),
          life_stages = input$Phenotype_life_stage_selection,
          param_grouping_selections = input$Phenotype_param_group_selection
        )
      
      # Evaluate the groupings selected
      evaluations <- eval_phenogroups(pheno_data)

      return(list(
        evaluations = evaluations,
        data = pheno_data
      ))
    }
  )
  
  # Output the data evaluations to the screen
  output$total_records <- renderText({paste("Total Records:",pheno_query()$evaluations[1])})
  output$total_genes <- renderText({paste("Total Genes:",pheno_query()$evaluations[2])})
  output$total_params <- renderText({paste("Total Parameters:",pheno_query()$evaluations[3]) })
  
  
  
  # = Calculate a distance matrix for the phenotype data = #
  # ====================================================== #
  dist_matrix <- eventReactive(
    input$Phenotype_distance,
    {
      # Give the user some guidance if they havn't clicked the query button yet.
      validate(need(input$Phenotype_Query > 0, "Please query the database first!"))
      
      
      # Depending on the settings, the distance calculation can be slow, let the 
      # user know it's in progress so they dont assume it's broken.
      withProgress(message="Calculating distances..... this may take a few seconds",
                   { # Run the function to calculate Gower distances from our dataset
                     pheno_dist_matrix <- pheno_distmatrix(
                       in_pheno_data = pheno_query()$data,
                       distance = input$DistanceChoice,
                       in_sig_level = input$Signif_level
                       )
                   })
        return(
          list(
            phenotye_dist_matrix_calculated = TRUE,
            d_matrix = pheno_dist_matrix
          )  
        )
      }
  )
  
  # Tell the user when the calculation is finished
  output$distance_status <- renderText({
    dist_matrix()
    "Distance Matrix Complete!"
  })
  
  output$matrix_heatmap <- renderPlot(cluster_heatmap(dist_matrix()$d_matrix))
  
  
  
  # ============== Run phenotype clustering ============== #
  # ====================================================== #

  # generate phenotype elbow plot.
  # dont need to capture this output so it can be a reactive endpoint
  observeEvent(
    input$PhenoElbow,
    {
    output$phenoelbow_plot <- renderPlot(optimise_k(in_d_matrix=dist_matrix()$d_matrix, randomseed=input$randomseed))
    }
  )
  
  # We want to store clusters as a reactive expression, so do an eventreactive
  clusters <- eventReactive(
    input$run_pheno_clustering,
    {
      validate(need(input$Phenotype_distance > 0, "Please Generate a distance matrix!"))
      withProgress(message="Running Clustering",
      clusters <- clustering(
        in_d_matrix = dist_matrix()$d_matrix,
        randomseed=input$randomseed,
        cluster_method = input$select_pheno_clustering,
        k= input$k_pheno
      ))
      
      # Update the select cluster widget with the number of clusters we now have
      updateSelectInput(session, "select_cluster",
                        choices = seq_len(input$k_pheno),
                        selected = 1)
      
      return (clusters)
    }
  )
  
  # Clustering can take a while, let the user know it's on it's way
  output$cluster_status <- renderText({
    clusters()
    "Clustering Complete!"
  })
  
  
  
  # ==== Visualise phenotypes dimension reduction plot === #
  # ====================================================== #
  
  # Because we're only using UMAP and tSNE, there isnt much we can do with their embeddings 
  # apart from visualisation, so we simply Use reactive endpoints for this section 
  # rather than storing them in a reactive expression.
  observeEvent(
    input$Generate_pheno_dimred_plot,
    {
      output$pheno_dimred_plot <- renderPlot(
        # This also takes a while, so we wrap it in WithProgress
        plot_dimred(
          embeddings_df = withProgress(message = "Calculating Embeddings...",
                                       get_embeddings(
                                          in_dist_matrix = dist_matrix()$d_matrix,
                                          random_seed=input$randomseed,
                                          dimred_method = input$pheno_dimred,
                                          hyper_param = if (input$pheno_dimred == "tsne") input$tsne_perplexity else input$umap_neighbours)),
          # Decide whether to highlight the clusters
          include_clusters=input$pheno_include_clustering,
          cluster_df = clusters()
        )
      )})
  
  
  # ============= Display Selected Clusters ============== #
  # ====================================================== #
  # We will be using the selected cluster data as a reactive conductor, so we use 
  # event reactive
  display_table <- eventReactive(
    input$select_cluster,
    {
      validate(need(input$run_pheno_clustering > 0,
                    "Run clustering first!"))
      display_table <- cluster_selector(
        pheno_data = pheno_query()$data,
        clusters = clusters(),
        cluster_number = as.numeric(input$select_cluster))
      
      return(display_table)
      })
  
  output$cluster_table <-renderDataTable(display_table())
  observeEvent(
    input$run_DO_enrichment,
    {
      output$DO_result <- renderDataTable(
                              disease_enrichment_sql(
                                connection = conn(),
                                genes = display_table()[,c("MGI accession ID")])
                              )      
    } 
  )
  }
































