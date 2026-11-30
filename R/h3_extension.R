

#' Create a DuckDB connection with spatial and h3 extensions
#'
#' It creates a DuckDB connection, and then it installs and loads the
#' spatial and h3 extensions
#'
#' @param dbdir String. Either "tempdir", "memory", or file path with .duckdb 
#' or .db extension. Defaults to "memory".
#' @template threads
#' @template memory_limit_gb
#' @param bigint String. How to handle 64-bit integers. One of `"integer64"`
#' (default) or `"numeric"`. Use `"integer64"`: with `"numeric"`, H3 indexes
#' stored as `UBIGINT` are silently rounded.
#' @param ... Other parameters passed to [duckspatial::ddbs_create_conn()]
#'
#' @returns A `duckdb_connection`
#' @export
#'
#' @examples
#' \donttest{
#' # load packages
#' library(duckspatial)
#' library(duckh3)
#'
#' # create a duckdb database in memory
#' conn <- ddbh3_create_conn(dbdir = "memory", threads = 1)
#' 
#' # create an in-memory connection with 1 thread and 2GB memory limit
#' conn <- ddbh3_create_conn(threads = 1, memory_limit_gb = 2)
#'
#' # Create a persistent database in disk
#' # conn <- ddbh3_create_conn(dbdir = "my_database.duckdb")
#'
#' ddbs_stop_conn(conn)
#' }
ddbh3_create_conn <- function(
  dbdir = "memory", 
  threads = NULL, 
  memory_limit_gb = NULL,
  bigint = "integer64",
  ...
) {

  # Warn about rounded UBIGINT H3 indexes
  if (!identical(bigint, "integer64")) {
    cli::cli_warn(c(
      "{.code bigint = \"{bigint}\"} rounds H3 indexes stored as UBIGINT.",
      "i" = "Use {.code bigint = \"integer64\"} to keep them exact."
    ))
  }

  # Creates a connection with the Spatial extension
  conn <- duckspatial::ddbs_create_conn(
    dbdir = dbdir,
    threads = threads,
    memory_limit_gb = memory_limit_gb,
    bigint = bigint,
    ...
  )
  
  # Checks and installs the h3 extension
  duckspatial::ddbs_install(conn, upgrade = FALSE, quiet = TRUE, extension = "h3")
  duckspatial::ddbs_load(conn, quiet = TRUE, extension = "h3", create_macros = FALSE)

  # Create macros so ddbh3_* work inside dplyr verbs on this connection
  create_ddbh3_macros(conn)

  # Required by spheroid functions (e.g. duckspatial::ddbs_area()) on DuckDB >= 2.0
  set_geometry_axis_order(conn)

  return(conn)
}




#' Get or create default DuckDB connection
#' 
#' Setup the default connection with h3 and spatial extensions installed and loaded.
#' It will be used internally by the package functions if no other connection is provided
#'
#' @param create Logical. If TRUE and no connection exists, create one.
#' Default is TRUE.
#' @param upgrade_h3 Logical. If TRUE, will attempt to upgrade the h3 extension
#' @param ... Additional parameters to pass to [duckspatial::ddbs_create_conn()]
#' (e.g. `threads`). If a default connection already exists, `threads` and
#' `memory_limit_gb` are applied to it, and the rest are ignored with a warning.
#' `bigint` is always ignored (with a warning).
#'
#' @details
#' The default connection is shared with `duckspatial` (it is stored in
#' `options("duckspatial_conn")`). It always uses `bigint = "integer64"`, so
#' H3 indexes stored as `UBIGINT` are not rounded: if `duckspatial` already
#' created a default connection with `bigint = "numeric"`, it is replaced with
#' a warning. The old connection is not closed, so lazy tables that use it
#' keep working.
#'
#' @returns Invisibly, the default `duckdb_connection`
#'
#' @export
#' @examples
#' ## Get or create the default connection
#' conn <- ddbh3_default_conn(threads = 1)
#'
#' ## Calling it again returns the same connection
#' identical(conn, ddbh3_default_conn())
ddbh3_default_conn <- function(
  create = TRUE,
  upgrade_h3 = FALSE,
  ...
) {
  conn <- getOption("duckspatial_conn", NULL)

  # The default connection always uses bigint = "integer64"
  dots <- list(...)
  if ("bigint" %in% names(dots)) {
    cli::cli_warn(c(
      "{.arg bigint} is ignored: the default connection always uses {.code bigint = \"integer64\"}.",
      "i" = "Use {.fn ddbh3_create_conn} to create a connection with other settings."
    ))
    dots$bigint <- NULL
  }

  # Check if existing connection is still valid

  if (!is.null(conn)) {
    if (!DBI::dbIsValid(conn)) {
      options(duckspatial_conn = NULL)
      conn <- NULL
    }
  }

  # A default connection created by duckspatial uses bigint = "numeric", which
  # rounds UBIGINT H3 indexes, so replace it with an integer64 connection
  if (!is.null(conn) && create && !identical(conn@bigint, "integer64")) {
    cli::cli_warn(c(
      "The existing default connection uses {.code bigint = \"{conn@bigint}\"}, which rounds H3 indexes.",
      "i" = "Replacing it with a new default connection that uses {.code bigint = \"integer64\"}.",
      "i" = "The old connection is not closed, so lazy tables that use it keep working.",
      "i" = "Call {.fn ddbh3_default_conn} before any {.pkg duckspatial} function to avoid this."
    ))
    conn <- NULL
  }

  # If a connection already exists, apply the settings that can be changed on
  # it (threads, memory limit) and warn about the rest
  if (!is.null(conn) && length(dots) > 0) {
    duckspatial::ddbs_set_resources(
      conn, threads = dots$threads, memory_limit_gb = dots$memory_limit_gb
    )
    ignored <- setdiff(names(dots), c("threads", "memory_limit_gb"))
    if (length(ignored) > 0) {
      cli::cli_warn(c(
        "A default connection already exists, so {.arg {ignored}} {?is/are} ignored.",
        "i" = "Stop it with {.code duckspatial::ddbs_stop_conn(duckh3::ddbh3_default_conn())} to create a new one."
      ))
    }
  }

  # Create new connection if needed
  if (is.null(conn) && create) {
    conn <- do.call(
      duckspatial::ddbs_create_conn,
      c(list(dbdir = "memory", bigint = "integer64"), dots)
    )
    options(duckspatial_conn = conn)
  }

  # Nothing to set up if no connection exists and none was created
  if (is.null(conn)) return(invisible(NULL))

  # Install and load h3 extension
  duckspatial::ddbs_install(conn, upgrade = upgrade_h3, quiet = TRUE, extension = "h3")
  duckspatial::ddbs_load(conn, quiet = TRUE, extension = "h3", create_macros = FALSE)

  # Required by spheroid functions (e.g. duckspatial::ddbs_area()) on DuckDB >= 2.0
  set_geometry_axis_order(conn)

  # Create macros in the default connection
  create_ddbh3_macros(conn)
  .ddbh3_env$h3_conn <- conn

  invisible(conn)
}

