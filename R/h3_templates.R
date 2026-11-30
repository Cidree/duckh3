
#' Template for main h3 operations
#'
#' @template x
#' @template new_column
#' @template conn_null
#' @template name
#' @param mode Testing mode
#' @template overwrite
#' @template quiet
#' @param fun The duckdb function to use
#' @param base_fun The duckdb function applied to `x` in vectorized mode
#' @param validate SQL predicate used to validate `x` in vectorized mode
#'   (NULL to skip validation)
#' @param build_query Optional function `function(query_name)` returning the
#'   full SELECT query, used instead of adding `fun` as a new column (e.g. for
#'   aggregations). The result is never spatial.
#' 
#' @keywords internal
#' @noRd
template_h3_base <- function(
    x,
    new_column = "h3string",
    conn = NULL,
    name = NULL,
    mode = NULL,
    overwrite = FALSE,
    quiet = FALSE,
    fun = NULL,
    base_fun = NULL,
    validate = "h3_is_valid_cell",
    build_query = NULL
) {

  ## First, try vectorized option
  if (is.null(conn) && (is.character(x) | is.numeric(x)) && !is.null(base_fun)) {
    res <- get_vectorized_result(x, base_fun, validate)
    return(res)
  }

  ## Functions without a vectorized mode (e.g. they need two columns) would
  ## otherwise take a vector for a table name and fail with an obscure error
  if (is.null(conn) && is.null(build_query) && (is.numeric(x) || (is.character(x) && length(x) > 1))) {
    cli::cli_abort(c(
      "This function has no vectorized mode.",
      "i" = "{.arg x} must be a data frame, {.cls sf}, lazy table, or a table name together with {.arg conn}."
    ))
  }

  # 0. Validate inputs
  ## `new_column` can have several names when `fun` has one expression each
  if (length(new_column) == 1L) {
    duckspatial:::assert_character_scalar(new_column, "new_column")
  } else if (
    !is.character(new_column) || anyNA(new_column) || anyDuplicated(tolower(new_column)) > 0 ||
      (is.null(build_query) && length(fun) != length(new_column))
  ) {
    cli::cli_abort(
      "{.arg new_column} must be a character vector of {length(fun)} unique name{?s}."
    )
  }
  duckspatial:::assert_conn_character(conn, x)
  duckspatial:::assert_name(name)
  duckspatial:::assert_logic(overwrite, "overwrite")
  duckspatial:::assert_logic(quiet, "quiet")
  duckspatial:::assert_name(mode, "mode")
  ## set up the duckh3 default connection if it will be needed
  ensure_default_conn(x, conn)


  # 1. Prepare inputs

  ## 1.1. Pre-extract CRS  
  sf_col_x <- attr(x, "sf_column")
  
  ## 1.2. Normalize inputs (coerce tbl_duckdb_connection to duckspatial_df, 
  ## validate character table names)
  x <- suppressWarnings(duckspatial:::normalize_spatial_input(x, conn))

  ## 1.3. Extract CRS
  crs_x    <- tryCatch(
    suppressWarnings(duckspatial::ddbs_crs(x, conn)), 
    error = function(e) NULL
  )

  ## 1.4. Resolve spatial connections and handle imports
  resolve_conn <- duckspatial:::resolve_spatial_connections(x, y = NULL, conn = conn, quiet = quiet)
  target_conn  <- resolve_conn$conn
  x            <- resolve_conn$x
  ## register cleanup of the connection
  on.exit(resolve_conn$cleanup(), add = TRUE)

  ## Check if h3 is installed
  check_installed_h3(conn = target_conn)

  ## 1.5. Get list with query names for the input data
  x_list <- duckspatial:::get_query_list(x, target_conn)
  on.exit(x_list$cleanup(), add = TRUE)

  ## 1.6. Resolve mode
  mode <- duckspatial:::get_mode(mode, name)

  ## 1.6. Install and load h3 on target connection
  ## TODO - add argument in duckspatial:::resolve_spatial_connections() to manage it
  # duckspatial::ddbs_install(target_conn, upgrade = FALSE, quiet = TRUE, extension = "h3")
  # duckspatial::ddbs_load(target_conn, quiet = TRUE, extension = "h3")


  # 2. Prepare the query

  ## 2.1. Get names of geometry columns (use saved sf_col_x from before transformation)
  ## since the input of this function can be a non-spatial data frame, x_geom can return
  ## an empty value
  x_geom <- sf_col_x %||% duckspatial:::get_geom_name(target_conn, x_list$query_name)
  if (length(x_geom) != 0) duckspatial:::assert_geometry_column(x_geom, x_list)

  ## 2.2. Build the base query
  if (!is.null(build_query)) {
    ## custom query (e.g. aggregations): the output has no geometry
    base.query <- build_query(x_list$query_name)
    x_geom     <- character(0)
    crs_x      <- NULL
  } else {
    ## (replaces new_column if x already has it)
    select_list <- build_new_column_select(
      target_conn, x_list$query_name, new_column, fun, exclude = x_geom
    )
    geom_clause <- if (length(x_geom) > 0) {
      glue::glue("
        {select_list},
        {duckspatial:::build_geom_query(duckspatial:::sql_ident(x_geom), name, crs_x, 'duckspatial')} AS {duckspatial:::sql_ident(x_geom)}"
      )
    } else {
      select_list
    }
    base.query <- glue::glue("
      SELECT
        {geom_clause}
      FROM
        {x_list$query_name};
    ")
  }

  # 3. Table creation if name is provided, or 
  # create duckspatial_df or sf object if name is NULL
  if (!is.null(name)) {
    create_h3_table(
      conn      = target_conn,
      name      = name,
      query     = base.query,
      overwrite = overwrite,
      quiet     = quiet
    )
  } else {
   duckspatial::: ddbs_handle_query(
      query  = base.query,
      conn   = target_conn,
      mode   = mode,
      crs    = crs_x,
      x_geom = x_geom
    )
  }

}



template_h3_to_spatial <- function(
    x,
    conn = NULL,
    name = NULL,
    mode = NULL,
    overwrite = FALSE,
    quiet = FALSE,
    fun = NULL,
    base_fun = NULL,
    validate = "h3_is_valid_cell"
) {

  ## First, try vectorized option (character or integer64 vector of indexes)
  if (is.null(conn) && (is.character(x) | is.numeric(x)) && !is.null(base_fun)) {
    res <- get_vectorized_result(x, base_fun, validate)
    return(res)
  }

  # 0. Validate inputs
  duckspatial:::assert_conn_character(conn, x)
  duckspatial:::assert_name(name)
  duckspatial:::assert_logic(overwrite, "overwrite")
  duckspatial:::assert_logic(quiet, "quiet")
  duckspatial:::assert_name(mode, "mode")
  ## set up the duckh3 default connection if it will be needed
  ensure_default_conn(x, conn)

  ## 1.1. Pre-extract attributes  
  sf_col_x <- attr(x, "sf_column")
  mode     <- duckspatial:::get_mode(mode, name)
  
  ## 1.2. Normalize inputs (coerce tbl_duckdb_connection to duckspatial_df, 
  ## validate character table names)
  x <- suppressWarnings(duckspatial:::normalize_spatial_input(x, conn))

  ## 1.3. Extract CRS
  crs_x    <- tryCatch(
    suppressWarnings(duckspatial::ddbs_crs(x, conn)), 
    error = function(e) NULL
  )

  ## 1.4. Resolve spatial connections and handle imports
  resolve_conn <- duckspatial:::resolve_spatial_connections(x, y = NULL, conn = conn, quiet = quiet)
  target_conn  <- resolve_conn$conn
  x            <- resolve_conn$x
  ## register cleanup of the connection
  on.exit(resolve_conn$cleanup(), add = TRUE)

  ## Check if h3 is installed
  check_installed_h3(conn = target_conn)

  ## 1.5. Get list with query names for the input data
  x_list <- duckspatial:::get_query_list(x, target_conn)
  on.exit(x_list$cleanup(), add = TRUE)

  ## 1.6. Install and load h3 on target connection
  # duckspatial::ddbs_install(target_conn, upgrade = FALSE, quiet = TRUE, extension = "h3")
  # duckspatial::ddbs_load(target_conn, quiet = TRUE, extension = "h3")


  # 2. Prepare the query

  ## 2.1. Get the geometry column name (try to extract from attributes, if not 
  ## available get it from the database)
  x_geom <- sf_col_x %||% duckspatial:::get_geom_name(target_conn, x_list$query_name)
  if (length(x_geom) != 0) duckspatial:::assert_geometry_column(x_geom, x_list)

  ## 3.3. Build the columns clause
  if (length(x_geom) == 0) {
    x_geom <- "geometry"
    cols_clause <- glue::glue("*, {duckspatial:::build_geom_query(fun, name, 'EPSG:4326', mode)} AS geometry")
  } else {
    ## the new geometry is always EPSG:4326, whatever the CRS of the input
    cols_clause <- glue::glue("* REPLACE ({duckspatial:::build_geom_query(fun, name, 'EPSG:4326', mode)} AS {duckspatial:::sql_ident(x_geom)})")
  }

  ## 3.3. Build the base query
  base.query <- glue::glue("
    SELECT
      {cols_clause}
    FROM
      {x_list$query_name};
  ")


  # 3. Table creation if name is provided, or 
  # create duckspatial_df or sf object if name is NULL
  if (!is.null(name)) {
    create_h3_table(
      conn      = target_conn,
      name      = name,
      query     = base.query,
      overwrite = overwrite,
      quiet     = quiet
    )
  } else {
    duckspatial:::ddbs_handle_query(
      query  = base.query,
      conn   = target_conn,
      mode   = mode,
      crs    = "EPSG:4326",
      x_geom = x_geom
    )
  }

}






#' Template for polygon/line -> spatial H3 hexagons
#'
#' One output row per (input feature, intersecting H3 cell); the geometry
#' column is replaced with the cell's hexagon boundary.
#'
#' @param geom_family Either `"POLYGON"` or `"LINESTRING"` — controls which
#' geometry assertion and cells-lateral builder is used.
#' @keywords internal
#' @noRd
template_h3_geom_to_spatial <- function(
    x,
    resolution,
    conn = NULL,
    name = NULL,
    mode = NULL,
    overwrite = FALSE,
    quiet = FALSE,
    containment = "overlap",
    buffer_scale = 1,
    geom_family = c("POLYGON", "LINESTRING")
) {

  geom_family <- match.arg(geom_family)

  # 0. Validate inputs
  duckspatial:::assert_conn_character(conn, x)
  duckspatial:::assert_name(name)
  duckspatial:::assert_logic(overwrite, "overwrite")
  duckspatial:::assert_logic(quiet, "quiet")
  duckspatial:::assert_integer_scalar(resolution, "resolution")
  duckspatial:::assert_numeric_interval(resolution, 0, 15, "resolution")
  duckspatial:::assert_name(mode, "mode")
  ## set up the duckh3 default connection if it will be needed
  ensure_default_conn(x, conn)
  containment <- assert_containment(containment)
  duckspatial:::assert_strict_positive_numeric(buffer_scale, "buffer_scale")

  # 1. Manage connection to DB

  ## 1.1. Pre-extract attributes + CRS check (must be EPSG:4326)
  crs_x    <- duckspatial::ddbs_crs(x, conn)
  sf_col_x <- attr(x, "sf_column")
  mode     <- duckspatial:::get_mode(mode, name)

  assert_crs_4326(crs_x)

  ## 1.2. Normalize inputs: coerce tbl_duckdb_connection to duckspatial_df,
  ## validate character table names
  x <- suppressWarnings(duckspatial:::normalize_spatial_input(x, conn))

  # 2. Manage connection to DB

  ## 2.1. Resolve connections and handle imports
  resolve_conn <- duckspatial:::resolve_spatial_connections(x, y = NULL, conn = conn, quiet = quiet)
  target_conn  <- resolve_conn$conn
  x            <- resolve_conn$x
  on.exit(resolve_conn$cleanup(), add = TRUE)

  ## Check if h3 is installed
  check_installed_h3(conn = target_conn)

  ## 2.2. Get query list of table names
  x_list <- duckspatial:::get_query_list(x, target_conn)
  on.exit(x_list$cleanup(), add = TRUE)

  # 3. Prepare parameters for the query

  ## 3.1. Get names of geometry columns (use saved sf_col_x from before transformation)
  x_geom <- sf_col_x %||% duckspatial:::get_geom_name(target_conn, x_list$query_name)
  duckspatial:::assert_geometry_column(x_geom, x_list)
  assert_geom_type_query(target_conn, x_list$query_name, x_geom, geom_family)

  ## 3.2. Get names of the rest of the columns
  x_rest <- duckspatial:::get_geom_name(
    target_conn,
    x_list$query_name,
    rest = TRUE,
    collapse = TRUE
  )

  ## 3.3. Build the per-feature cells LATERAL and the base query
  cells_lateral <- if (geom_family == "POLYGON") {
    build_polygon_cells_lateral(x_geom, resolution, containment)
  } else {
    build_line_cells_lateral(x_geom, resolution, containment, buffer_scale)
  }

  base.query <- glue::glue("
    SELECT
      {x_rest}
      ST_GeomFromWKB(h3_cell_to_boundary_wkb(cells.h3)) AS {duckspatial:::sql_ident(x_geom)}
    FROM
      {x_list$query_name} AS src,
    LATERAL (
      {cells_lateral}
    ) AS cells;
  ")

  # 4. Table creation if name is provided, or
  # create duckspatial_df or sf object if name is NULL
  if (!is.null(name)) {
    create_h3_table(
      conn      = target_conn,
      name      = name,
      query     = base.query,
      overwrite = overwrite,
      quiet     = quiet
    )
  } else {
    duckspatial:::ddbs_handle_query(
      query  = base.query,
      conn   = target_conn,
      mode   = mode,
      crs    = "EPSG:4326",
      x_geom = x_geom
    )
  }

}



#' Template for polygon/line -> H3 list column
#'
#' One output row per input feature; `new_column` holds the list of H3 cells
#' (string or `UBIGINT`) intersecting that feature. Geometry is preserved.
#'
#' @inheritParams template_h3_geom_to_spatial
#' @keywords internal
#' @noRd
template_h3_geom_to_h3 <- function(
    x,
    resolution,
    new_column = "h3string",
    h3_format = "string",
    containment = "overlap",
    buffer_scale = 1,
    conn = NULL,
    name = NULL,
    mode = NULL,
    overwrite = FALSE,
    quiet = FALSE,
    geom_family = c("POLYGON", "LINESTRING")
) {

  geom_family <- match.arg(geom_family)

  # 0. Validate inputs
  duckspatial:::assert_character_scalar(new_column, "new_column")
  duckspatial:::assert_character_scalar(h3_format, "h3_format")
  duckspatial:::assert_conn_character(conn, x)
  duckspatial:::assert_name(name)
  duckspatial:::assert_logic(overwrite, "overwrite")
  duckspatial:::assert_logic(quiet, "quiet")
  duckspatial:::assert_integer_scalar(resolution, "resolution")
  duckspatial:::assert_numeric_interval(resolution, 0, 15, "resolution")
  containment <- assert_containment(containment)
  duckspatial:::assert_strict_positive_numeric(buffer_scale, "buffer_scale")
  duckspatial:::assert_name(mode, "mode")
  ## set up the duckh3 default connection if it will be needed
  ensure_default_conn(x, conn)
  if (!h3_format %in% c("string", "bigint")) {
    cli::cli_abort("The {.arg h3_format} is not valid. Valid options: {.val {c('string', 'bigint')}}")
  }

  # 1. Prepare inputs

  ## 1.1. Pre-extract attributes + CRS check
  crs_x    <- duckspatial::ddbs_crs(x, conn)
  sf_col_x <- attr(x, "sf_column")
  mode     <- duckspatial:::get_mode(mode, name)

  assert_crs_4326(crs_x)

  ## 1.2. Normalize inputs
  x <- suppressWarnings(duckspatial:::normalize_spatial_input(x, conn))

  ## 1.3. Resolve connections and handle imports
  resolve_conn <- duckspatial:::resolve_spatial_connections(x, y = NULL, conn = conn, quiet = quiet)
  target_conn  <- resolve_conn$conn
  x            <- resolve_conn$x
  on.exit(resolve_conn$cleanup(), add = TRUE)
  
  ## Check if h3 is installed
  check_installed_h3(conn = target_conn)

  ## 1.4. Get query list of table names
  x_list <- duckspatial:::get_query_list(x, target_conn)
  on.exit(x_list$cleanup(), add = TRUE)

  # 2. Prepare the query

  ## 2.1. Get names of geometry columns
  x_geom <- sf_col_x %||% duckspatial:::get_geom_name(target_conn, x_list$query_name)
  duckspatial:::assert_geometry_column(x_geom, x_list)
  assert_geom_type_query(target_conn, x_list$query_name, x_geom, geom_family)

  ## 2.2. Build the per-feature cells LATERAL as a correlated subquery,
  ## producing a distinct list of bigint cells, cast to strings if requested
  cells_lateral <- if (geom_family == "POLYGON") {
    build_polygon_cells_lateral(x_geom, resolution, containment)
  } else {
    build_line_cells_lateral(x_geom, resolution, containment, buffer_scale)
  }

  ## The lateral already yields distinct cells, so a plain list() is enough
  cell_expr <- if (h3_format == "string") "h3_h3_to_string(agg.h3)" else "agg.h3"
  list_expr <- glue::glue("(SELECT list({cell_expr}) FROM ({cells_lateral}) AS agg)")

  ## 2.3. Build the base query (replaces new_column if x already has it)
  select_list <- build_new_column_select(
    target_conn, x_list$query_name, new_column, list_expr,
    exclude = x_geom, star = "src.*"
  )
  base.query <- glue::glue("
    SELECT
      {select_list},
      {duckspatial:::build_geom_query(duckspatial:::sql_ident(x_geom), name, crs_x, 'duckspatial')} AS {duckspatial:::sql_ident(x_geom)}
    FROM
      {x_list$query_name} AS src;
  ")

  # 3. Table creation if name is provided, or
  # create duckspatial_df or sf object if name is NULL
  if (!is.null(name)) {
    create_h3_table(
      conn      = target_conn,
      name      = name,
      query     = base.query,
      overwrite = overwrite,
      quiet     = quiet
    )
  } else {
    duckspatial:::ddbs_handle_query(
      query  = base.query,
      conn   = target_conn,
      mode   = mode,
      crs    = "EPSG:4326",
      x_geom = x_geom
    )
  }

}

