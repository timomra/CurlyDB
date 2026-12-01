# GUI packages
library(shiny)
library(shinythemes)
library(shinydashboard)
library(shinyFiles)
library(DT)


addResourcePath("images", "Images")
addResourcePath("db","../database/images")

# ============================================================================ #
# ============================== User interface ============================== #
# ============================================================================ #
ui <-  dashboardPage(
  skin="green",
  # ==============================
  # =========== Header ===========
  # ==============================
  dashboardHeader(
    title = tags$span(   # <- using a tag to design the interface.
      tags$img(src = "images/CurlyMouse_Big.png", height = "35px",
               style = "margin-right: 8px;"), 
      "CurlyDB",
    )
  ),
  
  # ==============================  # ==============================
  # =========== Sidebar ==========  # ==============================
  # ==============================  # ==============================  
  dashboardSidebar(
    sidebarMenu(
      menuItem("Home", tabName="Home", icon=icon("book", lib = "glyphicon")),
      menuItem("Targetted Gene Analysis", tabName="Target_gene_analysis", icon=icon("flash",lib = "glyphicon")),
      menuItem("Targetted Phenotype Analysis", tabName="Target_phene_analysis", icon=icon("eye-open",lib = "glyphicon")),
      menuItem("Phenotype Clustering", tabName="Phenotype_Clustering", icon=icon("search",lib = "glyphicon"))
    )),
  
  # ==============================  # ==============================
  # =========== Body =============  # ==============================
  # ==============================  # ==============================
  dashboardBody(
    tabItems(
      # ==============================
      # ========= Home tab ===========
      # ==============================
      tabItem(
        tabName = "Home",
        fixedRow(
          column(
            width=6,
              box(
                width = 12,
                title=h1(strong("Welcome to CurlyDB!")),
                p(strong("Setup Instructions:")),
                p("1. Connect to the database"),
                p("2. Adjust desired significance level and random seed"),
    
                tags$img(src = "images/CurlyMouse_Big_white.png", height = "250px",
                         style = "display: block; margin: 0 auto;"),
                
                style="display: block; margin: 0 auto;"
              ),
              box(
                width = 12,
                title=h1("Additional Information"),
                h4(strong("Links:")),
                "Our Github:",
                tags$a(href="https://github.com/timomra/CurlyDB", "https://github.com/timomra/CurlyDB"),br(),br(),
                
                h4(strong("Database Schema:")),            
                tags$img(src = "db/Schema_workbench_img_D2.png", height = "350px",
                         style = "display: block; margin: 0 auto;")            
                ),
          ),
          column(
            width=6,
              box(
                width = 12,
                # DB connection
                title=h3("Database Connection"),
                uiOutput("connection_status"),
                textInput(inputId = "db_host",
                          label="Server Host:","localhost"),
                numericInput(inputId = "db_port",
                          label="port:",3306),
                textInput(inputId = "db_dbname",
                          label="Database Name:","curlydb"),
                textInput(inputId = "db_username",
                          label="Username:","root"),
                passwordInput(inputId = "db_password",
                          label="Password:",""),
                actionButton("test_connection", strong("test_connection"), class="btn-info"),
                verbatimTextOutput("connection_failure")

                
              ),
              box(
                width = 12,
                title=h3("Adjust Parameters"),
                h4(strong("Significance Level")),
                "We recomend using IMPC's standard cutoff of P < 0.0001",
                tags$a(href="https://www.mousephenotype.org/help/data-analysis/statistical-analysis/", "(IMPC official website)"),
                br(),
                br(),
                numericInput("Signif_level", label="Enter Significance Level:", value = 0.0001),
                
                h4(strong("Random Seed")),
                "This ensures the clustering output is reproducible",
                br(),
                br(),
                numericInput("randomseed", label="Enter any number:", value = 67)

              ),
        )
        )
      ),
      # ==============================
      # === Targeted Gene Analysis === 
      # ==============================
      # 1. They want the ability to select a particular knockout mouse and visualise the statistical scores of all phenotypes tested. The plot should intuitively show the phenotypes that are significantly affected by the gene knockout.
      tabItem(
        tabName ="Target_gene_analysis",
        fixedRow(
          column(
            #### SELECT gene for analysis
            width=4,
            box(
              width = 12,
              h2(strong("Targeted Gene Analysis")),
              dataTableOutput("Genes_Selection")
              )
            ), 
          column(
            width=8,
            box(
              width = 12,
              h3(strong(textOutput("gene_shower"))),
              
              plotOutput("PheWas_plot", height = 500, width = 600),
              
              dataTableOutput("gene_phenotype_scores")
            )
          ) 
        )
      ),
      # ==============================
      # = Targeted Phenotype Analysis 
      # ==============================
      # The collaborator also wishes to visualise the statistical scores of all knockout mice for a selected phenotype.
      tabItem(
        tabName ="Target_phene_analysis",
        fixedRow(
          #### SELECT Phenotype 
            box(
              width=12,
              h2(strong("Targeted Phenotype Analysis")),
              dataTableOutput("Phenotype_Selection")),
        ),
        fixedRow(
          column(
            width=6,
            box(
              width=12,
              # Show the name (parameter ID) of the phenotype we are viewing.
              h3(strong(textOutput("pheno_shower"))),
              plotOutput("Gene_assoc_with_pheno", height = "auto", width = 600)
            )),
          column(
            width=6,
            box(
              h4(strong("Examine Phenotype Scores")),
              width=12,
              dataTableOutput("phenotargetdatatable"))
                
            ))),


      # === Phenotype Clustering =====
      # ==============================
      tabItem(
        tabName = "Phenotype_Clustering",
        
        fluidRow(
          # Data Selection
          box(
            h3(strong("1. Data Selection")),
            width = 6,
            # select life stage for analysis
            checkboxGroupInput("Phenotype_life_stage_selection", label = h4("Mouse Life Stage (Select Multiple to Pool)"), 
                               choices = list("E9.5"="E9.5","E12.5" = "E12.5","E15.5" = "E15.5","E18.5" = "E18.5","Early adult"="Early adult","Middle aged adult"="Middle aged adult","Late adult"="Late adult"), 
                               selected = "Early adult"),
            
            # Select groupings to apply...
            checkboxGroupInput("Phenotype_param_group_selection",
                               label = tagList(
                                 h3("Parameter Grouping"),
                                 h5("Deselect any parameter groupings you don't want CurlyDB to make")
                               ),
                               choices = NULL),
            
            # Query the database
            actionButton("Phenotype_Query", strong("Query Database"), class="btn-success"),
            
            # Show some summaries about the data the user has selected 
            verbatimTextOutput("total_records"),
            verbatimTextOutput("total_genes"),
            verbatimTextOutput("total_params"),
          ), 
          
          box(
            # Do the distance calculation
            h3(strong("2. Distance Calculation")),
            width = 6,
            
            selectInput("DistanceChoice", label = ("Select Distance Metric:"),
                        choices = list("Gower (Asymmetric Binary)" = "gower_Asym", "Gower (Symmetric Binary)"="gower_Sym"),
                        selected = "gower_Sym"),
            actionButton("Phenotype_distance", strong("Calculate Distances"), class="btn-warning"),
            verbatimTextOutput("distance_status"),
            
            plotOutput("matrix_heatmap",height = 500, width = 500),
          )
        ),
        
        # Results Display
        fixedRow(
          height=5000,width=1500,
          box(
            h2(strong("3. Clustering")),
            h4("Click 'run clustering' to perform clustering"),
            h4("Optional** you may generate an elbow plot to select an optimal value for k"),
            plotOutput("phenoelbow_plot", height = 500, width = 500)
          ),
          box(
            h2(strong("4. Dimension Reduction Plot")),
            plotOutput("pheno_dimred_plot", height = 500, width = 600)
          )
        ),
        
        fixedRow(
          # Control panel for clustering
          box(
            actionButton("run_pheno_clustering",strong("Run Clustering"),class="btn-danger"),
            verbatimTextOutput("cluster_status"),
            conditionalPanel(
              condition = "input.select_pheno_clustering == 'kmedoid'", 
              actionButton("PhenoElbow",strong("Generate Elbow Plot"),class="btn-info"),
              
              # Run the clustering
              selectInput("select_pheno_clustering", label = h3("Clustering"),
                          choices = list("k-Medoids" = "kmedoid"),
                          selected = "kmedoid"),
              
              numericInput("k_pheno", label=h3("k"), value = 10)
            )),
          
          box(
            # Generate the dimension reduction plot.
            actionButton("Generate_pheno_dimred_plot",strong("Generate Plot"),class="btn-danger"),
            checkboxInput("pheno_include_clustering", "Include clustering labels?",TRUE),
            
            selectInput("pheno_dimred", label = h3("Dimension Reduction"), 
                        choices = list("UMAP" = "umap", "t-SNE" = "tsne"), 
                        selected = "umap"),
            
            # Allow users to select the hyperparameters perplexity OR n neighbours 
            # depending on whether t-SNE or UMAP were selected. 
            # While other hyperparameters exist for these algorithms, these were 
            # included as they can allow the user to select whether they are more 
            # interested in local or global structure depending on the value 
            # for k they picked.
            conditionalPanel(
              condition = "input.pheno_dimred == 'tsne'",
              numericInput("tsne_perplexity", label=h3("t-SNE perplexity"), value = 30)
            ),
            conditionalPanel(
              condition = "input.pheno_dimred == 'umap'",
              numericInput("umap_neighbours", label=h3("UMAP n neighbours"), value = 30)
            )
          ),
        ),
        fixedRow(
          height=5000,width=1500,
          
          box(
          title= h3(strong("5. Disease Gene Enrichment")),
          selectInput("select_cluster", label =  h4(strong("Select Cluster")), choices = NULL),
          actionButton("run_DO_enrichment",label ="Run Disease Ontology Enrichment Analysis", class="btn-danger"),
          
          conditionalPanel(
            condition="input.run_DO_enrichment > 0",
            dataTableOutput("DO_result")
          )
          ),
          box(
            h4(strong("View Clusters")),
            dataTableOutput("cluster_table")
          ) 
        )
      )
    )))




