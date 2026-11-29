# Import DBI for generic (front-end) interfacing with database management systems.
library(DBI)

# Using RMariaDB for MySQL database interface (back-end) as it is a more 
# up to date replacement of the traditional RMySQL package.
# https://rdocumentation.org/packages/RMariaDB/versions/1.3.5
library(RMariaDB)




# test the connection using our connection_tester function.
# uses the values from the input boxes as reactive sources
# returns a connector object, OR FALSE depending on the outcome 
# of the test.
connection_tester <- function(host_in,port_in,username_in, password_in, dbname_in){
  # Use exception handling to check if these credentials can successfully connect to a
  # database.
  conn <- tryCatch(
    # Try run this chunk, and return it's output if it works, else run the error handler and return it's output
    {dbConnect(
      MariaDB(),
      host     = host_in,
      port     = port_in,
      username = username_in,
      password = password_in,
      dbname   = dbname_in)
      },
    error = function(e){FALSE} # <-- error handler
  )
  return (conn)
}


conn_status_message <- function(conn_conductor){
  if (isFALSE(conn_conductor)){
    return(span(h4(strong("Not connected")), style=paste0("color:","red")))
  }else {return(span(h4(strong("Connected!")), style=paste0("color:","green")))}}


# connection_tester(
#   host_in="localhost",
#   port_in=3306,
#   username_in="root", 
#   password_in="Diphenyleneiodonium",
#   dbname_in="curlydb")