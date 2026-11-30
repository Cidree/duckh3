

create_ddbh3_macros <- function(conn) {

  macros <- list(

    # ── lonlat to --------------------------------------------------------------
    "CREATE OR REPLACE MACRO ddbh3_lonlat_to_h3(lon, lat, resolution) AS
      h3_latlng_to_cell_string(lat, lon, CAST(resolution AS INTEGER))",

    # ── h3 to  -----------------------------------------------------------------
    "CREATE OR REPLACE MACRO ddbh3_bigint_to_strings(h3) AS
      h3_h3_to_string(h3)",

    "CREATE OR REPLACE MACRO ddbh3_h3_to_lat(h3) AS
      h3_cell_to_lat(h3)",

    "CREATE OR REPLACE MACRO ddbh3_h3_to_lon(h3) AS
      h3_cell_to_lng(h3)",

    "CREATE OR REPLACE MACRO ddbh3_strings_to_bigint(h3) AS
      h3_string_to_h3(h3)",

    # ── H3 properties ----------------------------------------------------------
    "CREATE OR REPLACE MACRO ddbh3_get_resolution(h3) AS
      h3_get_resolution(h3)",

    "CREATE OR REPLACE MACRO ddbh3_is_pentagon(h3) AS
      h3_is_pentagon(h3)",

    "CREATE OR REPLACE MACRO ddbh3_is_res_class_iii(h3) AS
      h3_is_res_class_iii(h3)",

    "CREATE OR REPLACE MACRO ddbh3_is_h3(h3) AS
      h3_is_valid_cell(h3)",

    "CREATE OR REPLACE MACRO ddbh3_is_vertex(h3vertex) AS
      h3_is_valid_vertex(h3vertex)",

    # ── H3 hierarchy -----------------------------------------------------------
    "CREATE OR REPLACE MACRO ddbh3_get_parent(h3, resolution) AS
      h3_cell_to_parent(h3, CAST(resolution AS INTEGER))",

    "CREATE OR REPLACE MACRO ddbh3_get_children(h3, resolution) AS
      h3_cell_to_children(h3, CAST(resolution AS INTEGER))",

    "CREATE OR REPLACE MACRO ddbh3_get_center_child(h3, resolution) AS
      h3_cell_to_center_child(h3, CAST(resolution AS INTEGER))",

    "CREATE OR REPLACE MACRO ddbh3_get_n_children(h3, resolution) AS
      h3_cell_to_children_size(h3, CAST(resolution AS INTEGER))",

    "CREATE OR REPLACE MACRO ddbh3_get_child_pos(h3, resolution) AS
      h3_cell_to_child_pos(h3, CAST(resolution AS INTEGER))",
      
    "CREATE OR REPLACE MACRO ddbh3_get_icosahedron_faces(h3) AS
      h3_get_icosahedron_faces(h3)",

    "CREATE OR REPLACE MACRO ddbh3_get_base_cell_number(h3) AS
      h3_get_base_cell_number(h3)",

    "CREATE OR REPLACE MACRO ddbh3_child_pos_to_cell(child_pos, parent, resolution) AS
      h3_child_pos_to_cell(CAST(child_pos AS BIGINT), parent, CAST(resolution AS INTEGER))",

    # ── H3 neighborhood (safe algorithms, as the R functions by default) -------
    "CREATE OR REPLACE MACRO ddbh3_grid_disk(h3, k) AS
      h3_grid_disk(h3, CAST(k AS INTEGER))",

    "CREATE OR REPLACE MACRO ddbh3_grid_disk_distances(h3, k) AS
      h3_grid_disk_distances(h3, CAST(k AS INTEGER))",

    "CREATE OR REPLACE MACRO ddbh3_grid_ring(h3, k) AS
      h3_grid_ring(h3, CAST(k AS INTEGER))",

    "CREATE OR REPLACE MACRO ddbh3_grid_distance(h3start, h3end) AS
      h3_grid_distance(h3start, h3end)",

    "CREATE OR REPLACE MACRO ddbh3_grid_path_cells(h3start, h3end) AS
      h3_grid_path_cells(h3start, h3end)",

    # ── H3 vertices -------------------------------------------------------------
    "CREATE OR REPLACE MACRO ddbh3_h3_to_vertex(h3, n) AS
      h3_cell_to_vertex(h3, CAST(n AS INTEGER))",

    "CREATE OR REPLACE MACRO ddbh3_h3_to_vertexes(h3) AS
      h3_cell_to_vertexes(h3)",

    "CREATE OR REPLACE MACRO ddbh3_vertex_to_lat(h3vertex) AS
      h3_vertex_to_lat(h3vertex)",

    "CREATE OR REPLACE MACRO ddbh3_vertex_to_lon(h3vertex) AS
      h3_vertex_to_lng(h3vertex)",

    # ── H3 directed edges -------------------------------------------------------
    "CREATE OR REPLACE MACRO ddbh3_h3_to_edge(h3start, h3end) AS
      h3_cells_to_directed_edge(h3start, h3end)",

    "CREATE OR REPLACE MACRO ddbh3_h3_to_edges(h3) AS
      h3_origin_to_directed_edges(h3)",

    "CREATE OR REPLACE MACRO ddbh3_edge_to_origin(h3edge) AS
      h3_get_directed_edge_origin(h3edge)",

    "CREATE OR REPLACE MACRO ddbh3_edge_to_destination(h3edge) AS
      h3_get_directed_edge_destination(h3edge)",

    "CREATE OR REPLACE MACRO ddbh3_edge_to_h3(h3edge) AS
      h3_directed_edge_to_cells(h3edge)",

    "CREATE OR REPLACE MACRO ddbh3_reverse_edge(h3edge) AS
      h3_reverse_directed_edge(h3edge)",

    "CREATE OR REPLACE MACRO ddbh3_get_edge_length(h3edge, unit := 'm') AS
      h3_edge_length(h3edge, unit)",

    "CREATE OR REPLACE MACRO ddbh3_is_edge(h3edge) AS
      h3_is_valid_directed_edge(h3edge)",

    "CREATE OR REPLACE MACRO ddbh3_is_neighbor(h3start, h3end) AS
      h3_are_neighbor_cells(h3start, h3end)",

    ## metrics
    "CREATE OR REPLACE MACRO ddbh3_get_area(h3, unit := 'm^2') AS
      h3_cell_area(h3, unit)",

    "CREATE OR REPLACE MACRO ddbh3_great_circle_distance(lon_start, lat_start, lon_end, lat_end, unit := 'm') AS
      h3_great_circle_distance(lat_start, lon_start, lat_end, lon_end, unit)",

    "CREATE OR REPLACE MACRO ddbh3_get_hexagon_area_avg(resolution, unit := 'm^2') AS
      h3_get_hexagon_area_avg(resolution::INTEGER, unit)",

    "CREATE OR REPLACE MACRO ddbh3_get_hexagon_edge_length_avg(resolution, unit := 'm') AS
      h3_get_hexagon_edge_length_avg(resolution::INTEGER, unit)",

    ## compact (aggregate, for summarise()) and uncompact (list column)
    "CREATE OR REPLACE MACRO ddbh3_compact(h3) AS
      h3_compact_cells(list_distinct(list(h3)))",

    "CREATE OR REPLACE MACRO ddbh3_uncompact(h3, resolution) AS
      h3_uncompact_cells(h3, resolution::INTEGER)",

    ## local IJ coordinates
    "CREATE OR REPLACE MACRO ddbh3_h3_to_local_ij(origin, h3) AS
      h3_cell_to_local_ij(origin, h3)",

    "CREATE OR REPLACE MACRO ddbh3_local_ij_to_h3(origin, i, j) AS
      h3_local_ij_to_cell(origin, i::INTEGER, j::INTEGER)",

    ## index inspection and digits
    "CREATE OR REPLACE MACRO ddbh3_is_index(h3) AS
      h3_is_valid_index(h3)",

    "CREATE OR REPLACE MACRO ddbh3_digits_to_h3(base_cell, digits) AS
      h3_construct_cell_string(base_cell::INTEGER, digits::INTEGER[])"

  )

  invisible(lapply(macros, DBI::dbExecute, conn = conn))

}


#' Pin the pre-v2.0 axis order on a connection
#'
#' Since DuckDB v2.0, spheroid functions such as `ST_Area_Spheroid()` error
#' unless `geometry_always_xy` is set explicitly.
#' @keywords internal
#' @noRd
set_geometry_axis_order <- function(conn) {
  try(DBI::dbExecute(conn, "SET geometry_always_xy = true"), silent = TRUE)
  invisible(conn)
}


## Package-level cache: the default connection on which h3 is known to be
## installed and loaded, so check_installed_h3() can skip the catalog query
.ddbh3_env <- new.env(parent = emptyenv())

is_h3_ready_conn <- function(conn) {
  ready <- .ddbh3_env$h3_conn
  !is.null(ready) && identical(conn, ready) && DBI::dbIsValid(conn)
}



#' Check whether a column of `x` is a list (nested) column
#'
#' Local data (data.frame, sf) is checked in R. Lazy tables, `duckspatial_df`
#' and table names are prepared with `duckspatial:::get_query_list()` and the
#' column type is read with `DESCRIBE`, so it works whatever the input was
#' built from (no `compute()` side effects).
#' @keywords internal
#' @noRd
check_nested_column <- function(x, column, conn = NULL) {

  ## Local R data: look at the column itself
  if (inherits(x, "data.frame") && !inherits(x, "tbl_lazy")) {
    col <- x[[column]]
    return(is.list(col) && !inherits(col, "sfc"))
  }

  ## Lazy tables and table names: query the column type in DuckDB
  is_table_name <- is.character(x) && length(x) == 1 && !is.null(conn)
  if (inherits(x, "tbl_lazy") || is_table_name) {
    if (inherits(x, "tbl_lazy")) conn <- dbplyr::remote_con(x)
    x_list <- duckspatial:::get_query_list(x, conn)
    on.exit(x_list$cleanup(), add = TRUE)
    info <- DBI::dbGetQuery(conn, glue::glue("DESCRIBE {x_list$query_name}"))
    col_type <- info$column_type[tolower(info$column_name) == tolower(column)]
    return(length(col_type) > 0 && any(grepl("\\[\\]$", col_type)))
  }

  ## Anything else (e.g. vectors): not nested, let downstream handle it
  FALSE
}


#' Is `x` a plain vector (vectorized mode candidate)?
#'
#' Character, numeric (including `bit64::integer64`), factor and logical
#' vectors. Table names are character too: the callers also check `conn`.
#' @keywords internal
#' @noRd
is_vector_input <- function(x) {
  is.atomic(x) && is.null(dim(x)) &&
    (is.character(x) || is.numeric(x) || is.factor(x) || is.logical(x))
}


#' Coerce a vectorized-mode input to a type DuckDB can take as H3 indexes
#'
#' Factors become character, and all-`NA` logical vectors (e.g. `NA`) become
#' character `NA`s. Other logical vectors are not H3 indexes.
#' @keywords internal
#' @noRd
normalize_vector_input <- function(x) {
  if (is.factor(x)) return(as.character(x))
  if (is.logical(x)) {
    if (all(is.na(x))) return(as.character(x))
    cli::cli_abort(
      "{.arg x} must be a character or {.cls integer64} vector of H3 indexes, not a logical vector.",
      call = NULL
    )
  }
  x
}


#' Abort for plain doubles in vectorized mode
#'
#' H3 indexes do not fit in a double, so precision is already lost.
#' @keywords internal
#' @noRd
assert_not_plain_double <- function(x) {
  if (is.numeric(x) && !bit64::is.integer64(x)) {
    cli::cli_abort(c(
      "`x` contains invalid H3 (e.g. {head(x)})",
      "i" = "If `x` originated as plain numeric/double, precision may already be lost",
      "i" = "Recreate `x` as a character h3string, or as int64 using {.code bit64::as.integer64('x')}"
    ), call = NULL)
  }
  invisible(x)
}


#' Get the h3-ready default connection used in vectorized mode
#'
#' Reuses the default connection when h3 is known to be ready on it (setting
#' it up again re-creates the macros on every call). Otherwise sets it up with
#' ddbh3_default_conn(): duckspatial's default has no h3 and rounds UBIGINT.
#' @keywords internal
#' @noRd
vectorized_conn <- function() {
  conn <- getOption("duckspatial_conn", NULL)
  if (!is_h3_ready_conn(conn)) conn <- ddbh3_default_conn()
  conn
}


#' Abort listing the invalid H3 indexes of a vectorized input
#' @keywords internal
#' @noRd
abort_invalid_h3 <- function(x, invalid_h3) {
  hints <- if (is.character(x)) {
    c(
      "*" = "If `x` is a table, `conn` cannot be NULL.",
      "*" = "Check if `x` contain invalid h3strings"
    )
  } else {
    c(
      "i" = "If `x` originated as plain numeric/double, precision may already be lost",
      "i" = "Recreate `x` as a character h3string, or as int64 using {.code bit64::as.integer64('x')}"
    )
  }
  cli::cli_abort(c("`x` contains invalid H3 (e.g. {head(invalid_h3)})", hints), call = NULL)
}


## `validate` is the SQL predicate used to check `x` before applying `fun`
## (NULL skips validation, e.g. for the `ddbh3_is_*` predicates themselves).
## With `aggregate = TRUE`, `fun` is a function that takes the SQL list of
## the VALID cells and aggregates them (e.g. compact); the single result is
## returned. Invalid elements are collected in the same query, and are never
## passed to `fun` (uncompacting an invalid index can expand it to billions
## of cells).
get_vectorized_result <- function(x, fun, validate = "h3_is_valid_cell", aggregate = FALSE) {

  x <- normalize_vector_input(x)
  if (!is.null(validate)) assert_not_plain_double(x)

  conn      <- vectorized_conn()
  view_name <- duckspatial:::ddbs_temp_view_name()

  duckdb::duckdb_register(conn, view_name, data.frame(x = x))
  on.exit(duckdb::duckdb_unregister(conn, view_name))

  ## Validate and evaluate in a single query
  if (isTRUE(aggregate)) {
    if (is.null(validate)) {
      invalid_sql <- "NULL"
      cells_sql   <- "list(x)"
    } else {
      invalid_sql <- glue::glue("list(x) FILTER (WHERE NOT {validate}(x))")
      cells_sql   <- glue::glue("list(x) FILTER (WHERE {validate}(x))")
    }
    query <- glue::glue("SELECT {invalid_sql} AS invalid, {fun(cells_sql)} AS res FROM {view_name}")
  } else if (is.null(validate)) {
    query <- glue::glue("SELECT {fun} AS res FROM {view_name}")
  } else {
    query <- glue::glue("
      SELECT
        {validate}(x) AS ok,
        CASE WHEN {validate}(x) THEN {fun} END AS res
      FROM {view_name}
    ")
  }
  out <- DBI::dbGetQuery(conn, query)

  ## NA inputs are not invalid H3: they just return NA
  invalid_h3 <- if (isTRUE(aggregate)) {
    unlist(out$invalid[[1]])
  } else if (!is.null(validate)) {
    x[!is.na(out$ok) & !out$ok]
  }
  if (length(invalid_h3) > 0) abort_invalid_h3(x, invalid_h3)

  ## Aggregations return a single value (an empty input aggregates to NULL)
  if (isTRUE(aggregate)) {
    res <- out$res[[1]]
    if (is.null(res)) {
      if (any(!is.na(x))) {
        cli::cli_warn(c(
          "The result is empty.",
          "i" = "Check that the other arguments (e.g. {.arg resolution}) are compatible with the input."
        ))
      }
      res <- x[0]
    }
    return(res)
  }

  res <- out$res

  ## Only warn about NA results that do not come from NA inputs. List
  ## results (several cells per index) are NULL instead of NA
  res_na <- if (is.list(res)) vapply(res, is.null, logical(1)) else is.na(res)
  n_na   <- sum(res_na & !is.na(x))
  if (n_na > 0) {
    cli::cli_warn(c(
      "{n_na} element{?s} of {.arg x} returned NA.",
      "i" = "Check that the other arguments (e.g. {.arg resolution}) are compatible with the input."
    ))
  }

  return(res)
}


#' Vectorized mode of the `*_to_spatial()` functions
#'
#' Returns the indexes (column `index_col`) and their geometry (EPSG:4326),
#' one row per element of `x` (`NA` indexes give empty geometries): an `sf`
#' with `mode = "sf"`, or a `duckspatial_df` with `mode = "duckspatial"`
#' (default).
#'
#' @param fun SQL expression building the geometry from the column `x`
#' @param validate SQL predicate used to validate `x`
#' @param index_col name of the column with the indexes in the output
#' @param mode `NULL`, `"duckspatial"` or `"sf"` (already validated)
#' @keywords internal
#' @noRd
get_vectorized_spatial <- function(x, fun, validate, index_col, mode = NULL) {

  mode <- duckspatial:::get_mode(mode, NULL)

  x <- normalize_vector_input(x)
  assert_not_plain_double(x)

  conn      <- vectorized_conn()
  view_name <- duckspatial:::ddbs_temp_view_name()
  duckdb::duckdb_register(conn, view_name, data.frame(x = x))
  on.exit(duckdb::duckdb_unregister(conn, view_name))

  ## Validate first, so invalid indexes are never evaluated
  invalid_h3 <- DBI::dbGetQuery(conn, glue::glue(
    "SELECT list(x) FILTER (WHERE NOT {validate}(x)) AS invalid FROM {view_name}"
  ))$invalid[[1]]
  if (length(invalid_h3) > 0) abort_invalid_h3(x, unlist(invalid_h3))

  ## Same columns in both modes (WKB for sf, typed GEOMETRY for duckspatial)
  geom  <- duckspatial:::build_geom_query(fun, NULL, "EPSG:4326", mode)
  query <- glue::glue("
    SELECT
      x AS {duckspatial:::sql_ident(index_col)},
      CASE WHEN x IS NOT NULL THEN {geom} END AS geometry
    FROM {view_name}
  ")

  ## sf: collected while the view is still registered
  if (mode == "sf") {
    return(duckspatial:::ddbs_handle_query(
      query, conn, mode = "sf", crs = "EPSG:4326", x_geom = "geometry"
    ))
  }

  ## duckspatial: new_duckspatial_df() materializes the lazy query into a temp
  ## table, so the result outlives the registered view
  duckspatial:::new_duckspatial_df(
    duckdb::tbl_function(conn, paste0("(", query, ")")),
    crs         = "EPSG:4326",
    geom_col    = "geometry",
    source_conn = conn
  )
}


#' Validate the `mode` argument
#' @keywords internal
#' @noRd
assert_mode <- function(mode) {
  if (is.null(mode)) return(invisible(NULL))
  valid <- c("duckspatial", "sf")
  if (!is.character(mode) || length(mode) != 1 || is.na(mode) || !mode %in% valid) {
    cli::cli_abort(
      "{.arg mode} must be one of {.or {.val {valid}}}.",
      call = parent.frame()
    )
  }
  invisible(mode)
}


#' Prepare the input of a template
#'
#' Validates the arguments shared by every table-mode function, sets up the
#' default connection when needed, and prepares `x` in the target connection
#' (normalize, resolve connections, check h3, register the query).
#'
#' @param crs_4326 Logical. If `TRUE`, the input must be in EPSG:4326 (checked
#'   on the raw input, before it is normalized)
#' @param require_geom Logical. If `TRUE`, the input must have a geometry column
#' @param geom_type `NULL`, or the geometry family the input must have (e.g.
#'   `"POINT"`, `"POLYGON"`); MULTI* types are allowed too
#' @returns A list with `conn`, `x_list` (from `get_query_list()`), `x_geom`
#'   (geometry column name, `character(0)` if none), `crs_x`, `mode` and
#'   `cleanup`, a function the caller must register with `on.exit()`
#' @keywords internal
#' @noRd
prepare_h3_input <- function(
    x,
    conn,
    name,
    mode,
    overwrite,
    quiet,
    crs_4326 = FALSE,
    require_geom = FALSE,
    geom_type = NULL
) {

  ## 0. Validate the shared arguments
  duckspatial:::assert_conn_character(conn, x)
  duckspatial:::assert_name(name)
  duckspatial:::assert_logic(overwrite, "overwrite")
  duckspatial:::assert_logic(quiet, "quiet")
  assert_mode(mode)

  ## set up the duckh3 default connection if it will be needed
  ensure_default_conn(x, conn)

  ## 1. Attributes that are lost when normalizing (geometry column, CRS)
  sf_col_x <- attr(x, "sf_column")
  if (isTRUE(crs_4326)) {
    crs_x <- duckspatial::ddbs_crs(x, conn)
    assert_crs_4326(crs_x)
  }

  ## 2. Normalize inputs (coerce tbl_duckdb_connection to duckspatial_df,
  ## validate character table names)
  x <- suppressWarnings(duckspatial:::normalize_spatial_input(x, conn))
  if (!isTRUE(crs_4326)) {
    crs_x <- tryCatch(
      suppressWarnings(duckspatial::ddbs_crs(x, conn)),
      error = function(e) NULL
    )
  }

  ## 3. Resolve connections and handle imports
  cleanups <- list()
  cleanup  <- function() for (f in rev(cleanups)) f()
  resolve_conn <- duckspatial:::resolve_spatial_connections(x, y = NULL, conn = conn, quiet = quiet)
  cleanups     <- c(cleanups, resolve_conn$cleanup)
  target_conn  <- resolve_conn$conn

  ## from here on, clean up if anything fails before returning
  ok <- FALSE
  on.exit(if (!ok) cleanup(), add = TRUE)

  check_installed_h3(conn = target_conn)

  ## 4. Register the input in the target connection
  x_list   <- duckspatial:::get_query_list(resolve_conn$x, target_conn)
  cleanups <- c(cleanups, x_list$cleanup)

  ## 5. Geometry column (from the sf attribute, or from the database). Since
  ## the input can be a non-spatial data frame, it can be empty
  x_geom <- sf_col_x %||% duckspatial:::get_geom_name(target_conn, x_list$query_name)
  if (length(x_geom) != 0 || isTRUE(require_geom)) {
    duckspatial:::assert_geometry_column(x_geom, x_list)
  }
  if (!is.null(geom_type)) {
    assert_geom_type_query(target_conn, x_list$query_name, x_geom, geom_type)
  }

  ok <- TRUE
  list(
    conn    = target_conn,
    x_list  = x_list,
    x_geom  = x_geom %||% character(0),
    crs_x   = crs_x,
    mode    = duckspatial:::get_mode(mode, name),
    cleanup = cleanup
  )
}


#' Write the result of a template query, or return it
#'
#' Creates the table `name` when given; otherwise returns the lazy result
#' (`tbl_lazy`, `duckspatial_df` or `sf`, depending on `mode` and geometry).
#' @keywords internal
#' @noRd
handle_h3_output <- function(query, conn, name, mode, overwrite, quiet, crs, x_geom) {
  if (!is.null(name)) {
    create_h3_table(
      conn      = conn,
      name      = name,
      query     = query,
      overwrite = overwrite,
      quiet     = quiet
    )
  } else {
    duckspatial:::ddbs_handle_query(
      query  = query,
      conn   = conn,
      mode   = mode,
      crs    = crs,
      x_geom = x_geom
    )
  }
}




#' Build the LINESTRING of an H3 directed edge
#'
#' `h3_directed_edge_to_boundary_wkb()` returns a closed line (A -> B -> A),
#' so the closing point is dropped to keep only the edge itself.
#'
#' @param h3edge SQL expression (e.g. a quoted column) with the directed edge
#' @keywords internal
#' @noRd
build_edge_line <- function(h3edge) {
  geom <- glue::glue("ST_GeomFromWKB(h3_directed_edge_to_boundary_wkb({h3edge}))")
  glue::glue("
    CASE WHEN ST_IsClosed({geom}) AND ST_NPoints({geom}) > 2
      THEN ST_MakeLine(list_transform(
        range(1, ST_NPoints({geom})),
        lambda i: ST_PointN({geom}, i::INTEGER)
      ))
      ELSE {geom}
    END
  ")
}



#' Validate the `containment` argument shared by the geometry-to-H3 functions
#' @keywords internal
#' @noRd
assert_containment <- function(containment) {
  switch(
    containment,
    "overlap"      = ,
    "full"         = ,
    "center"       = ,
    "overlap_bbox" = containment,
    cli::cli_abort(
      "The {.arg containment} is not valid. Valid options: {.val {c('overlap', 'full', 'center', 'overlap_bbox')}}"
    )
  )
}


#' Validate the `resolution` argument (a single integer between 0 and 15)
#' @keywords internal
#' @noRd
assert_resolution <- function(resolution) {
  duckspatial:::assert_integer_scalar(resolution, "resolution")
  duckspatial:::assert_numeric_interval(resolution, 0, 15, "resolution")
  invisible(resolution)
}


#' Validate the `h3_format` argument (`"string"` or `"bigint"`)
#' @keywords internal
#' @noRd
assert_h3_format <- function(h3_format) {
  duckspatial:::assert_character_scalar(h3_format, "h3_format")
  if (!h3_format %in% c("string", "bigint")) {
    cli::cli_abort("The {.arg h3_format} is not valid. Valid options: {.val {c('string', 'bigint')}}")
  }
  invisible(h3_format)
}


#' Quote a `unit` argument as a SQL string literal
#' @keywords internal
#' @noRd
sql_unit <- function(unit) {
  duckspatial:::ddbs_quote_sql_string(NULL, unit)
}


#' Validate a `unit` argument against the units accepted by an h3 function
#' @keywords internal
#' @noRd
assert_unit <- function(unit, valid) {
  duckspatial:::assert_character_scalar(unit, "unit")
  if (!unit %in% valid) {
    cli::cli_abort(
      "The {.arg unit} is not valid. Valid options: {.val {valid}}"
    )
  }
  invisible(unit)
}


#' Abort unless the CRS of the input is EPSG:4326
#'
#' Uses `duckspatial:::crs_equal()`, so equivalent CRS representations pass
#' and a missing CRS (NULL or NA) gives the informative error.
#' @param crs_x CRS of the input, as returned by `duckspatial::ddbs_crs()`
#' @keywords internal
#' @noRd
assert_crs_4326 <- function(crs_x) {
  if (!duckspatial:::crs_equal(crs_x, "EPSG:4326")) {
    crs_input <- crs_x$input
    if (length(crs_input) != 1 || is.na(crs_input) || !nzchar(crs_input)) crs_input <- "none"
    cli::cli_abort(
      "The CRS of the input must be {.val EPSG:4326}, not {.val {crs_input}}.",
      call = parent.frame()
    )
  }
  invisible(TRUE)
}


#' Make sure the default connection is set up for duckh3
#'
#' Templates resolve the target connection with
#' `duckspatial:::resolve_spatial_connections()`, which falls back to
#' `duckspatial::ddbs_default_conn()` (no h3, `bigint = "numeric"`). When no
#' connection is given and the input does not carry one, set up the duckh3
#' default first so it is the one picked.
#' @keywords internal
#' @noRd
ensure_default_conn <- function(x, conn) {
  if (!is.null(conn) || inherits(x, "tbl_lazy") || !is.null(attr(x, "source_conn"))) {
    return(invisible(NULL))
  }
  if (!is_h3_ready_conn(getOption("duckspatial_conn", NULL))) ddbh3_default_conn()
  invisible(NULL)
}


#' Evaluate an h3 function that takes a resolution and a unit
#'
#' Used by the per-resolution averages (e.g. `h3_get_hexagon_area_avg`).
#' Returns one value per element of `resolution`, in the same order.
#' @keywords internal
#' @noRd
get_resolution_constant <- function(resolution, fun, unit, conn = NULL) {

  if (
    !is.numeric(resolution) || length(resolution) == 0 || anyNA(resolution) ||
      any(resolution %% 1 != 0) || any(resolution < 0 | resolution > 15)
  ) {
    cli::cli_abort(
      "{.arg resolution} must be a vector of integers between 0 and 15."
    )
  }

  conn <- conn %||% ddbh3_default_conn()
  check_installed_h3(conn = conn)

  res_list <- paste(as.integer(resolution), collapse = ", ")
  unit_sql <- duckspatial:::ddbs_quote_sql_string(NULL, unit)
  query <- glue::glue(
    "SELECT list_transform([{res_list}], lambda r: {fun}(r::INTEGER, {unit_sql})) AS v;"
  )
  DBI::dbGetQuery(conn, query)$v[[1]]

}


#' Validate the geometry types of an already-prepared input
#'
#' Same check as `duckspatial:::assert_geom_type()`, but it runs on the view
#' returned by `get_query_list()`, so the input is not normalized/registered a
#' second time. Only the offending types are returned by the query.
#' @keywords internal
#' @noRd
assert_geom_type_query <- function(conn, query_name, x_geom, geom, multi = TRUE) {
  if (isTRUE(multi)) geom <- c(geom, paste0("MULTI", geom))
  allowed <- paste0("'", geom, "'", collapse = ", ")
  invalid_types <- DBI::dbGetQuery(conn, glue::glue("
    SELECT DISTINCT ST_GeometryType({duckspatial:::sql_ident(x_geom)})::VARCHAR AS type
    FROM {query_name}
    WHERE ST_GeometryType({duckspatial:::sql_ident(x_geom)})::VARCHAR NOT IN ({allowed})
  "))$type
  if (length(invalid_types) > 0) {
    cli::cli_abort(c(
      "Invalid geometry type{?s} found: {.val {invalid_types}}",
      i = "Allowed type{?s}: {.val {geom}}"
    ))
  }
  invisible(TRUE)
}


#' Build the cells LATERAL for polygons or lines
#' @keywords internal
#' @noRd
build_cells_lateral <- function(x_geom, resolution, containment, buffer_scale, geom_family) {
  if (geom_family == "POLYGON") {
    build_polygon_cells_lateral(x_geom, resolution, containment)
  } else {
    build_line_cells_lateral(x_geom, resolution, containment, buffer_scale)
  }
}


#' Builds polygon cells lateral
#'
#' Build a LATERAL subquery yielding one row per (feature, intersecting h3
#' cell) for POLYGON/MULTIPOLYGON features. MULTI* geometries are split with
#' ST_Dump so the experimental polyfill only ever sees single polygons; the
#' outer DISTINCT dedupes cells shared across parts. `src.{x_geom}` must be
#' in scope at the call site (this is meant to be used inside a `LATERAL (...)`
#' or a correlated subquery against a `src` alias).
#' @keywords internal
#' @noRd
build_polygon_cells_lateral <- function(x_geom, resolution, containment) {
  glue::glue("
    SELECT DISTINCT pc.h3
    FROM (
      SELECT (unnest(ST_Dump(src.{duckspatial:::sql_ident(x_geom)}))).geom AS geom
    ) AS parts,
    LATERAL (
      SELECT unnest(
        h3_polygon_wkb_to_cells_experimental(
          ST_AsWKB(parts.geom), {resolution}, {duckspatial:::ddbs_quote_sql_string(NULL, containment)}
        )
      ) AS h3
    ) AS pc
  ")
}


#' Builds line cells lateral
#'
#' Same as build_polygon_cells_lateral, for LINESTRING/MULTILINESTRING
#' features. A line has zero width, so there is no native line-to-cells: a
#' candidate superset is generated by buffering the line by `buffer_scale`
#' times one cell's footprint (measured in degrees at the feature's own
#' location, so it stays latitude-correct), the buffer is polyfilled, and the
#' result is trimmed back to the exact intersecting set with `ST_Intersects`
#' against the ORIGINAL line. The buffer only needs to be generous, never
#' precise, because the exact predicate does the trimming.
#' @keywords internal
#' @noRd
build_line_cells_lateral <- function(x_geom, resolution, containment, buffer_scale) {
  glue::glue("
    SELECT DISTINCT pc.h3
    FROM (
      SELECT {buffer_scale} * greatest(
               ST_XMax(env) - ST_XMin(env),
               ST_YMax(env) - ST_YMin(env)
             ) AS buf
      FROM (
        SELECT ST_Envelope(
                 ST_GeomFromWKB(
                   h3_cell_to_boundary_wkb(
                     h3_latlng_to_cell(
                       ST_Y(ST_Centroid(src.{duckspatial:::sql_ident(x_geom)})),
                       ST_X(ST_Centroid(src.{duckspatial:::sql_ident(x_geom)})),
                       {resolution}
                     )
                   )
                 )
               ) AS env
      ) AS e
    ) AS r,
    LATERAL (
      SELECT (unnest(ST_Dump(ST_Buffer(src.{duckspatial:::sql_ident(x_geom)}, r.buf)))).geom AS geom
    ) AS parts,
    LATERAL (
      SELECT unnest(
        h3_polygon_wkb_to_cells_experimental(
          ST_AsWKB(parts.geom), {resolution}, {duckspatial:::ddbs_quote_sql_string(NULL, containment)}
        )
      ) AS h3
    ) AS pc
    WHERE ST_Intersects(
      src.{duckspatial:::sql_ident(x_geom)},
      ST_GeomFromWKB(h3_cell_to_boundary_wkb(pc.h3))
    )
  ")
}


#' Checks if the h3 extension is installed for duckh3
#' @template conn_null
#' @noRd
#' @keywords internal
check_installed_h3 <- function(conn = NULL) {

  ## The default connection is cached once h3 is known to be ready on it
  if (is_h3_ready_conn(conn)) return(invisible(TRUE))
  duckspatial:::dbConnCheck(conn)

  ## Installed and loaded (loads it if it is installed but not loaded)
  if (!isTRUE(duckspatial:::check_loaded_extension(conn, "h3"))) {
    cli::cli_abort(c(
      "i" = "Extension {.val h3} is not installed in this connection.",
      "*" = "Create a default connection with {.run duckh3::ddbh3_default_conn()} to set it up",
      "*" = "Or create one with {.fn duckh3::ddbh3_create_conn}"
    ))
  }

  ## Only cache the default connection (already kept alive by options())
  if (identical(conn, getOption("duckspatial_conn", NULL))) .ddbh3_env$h3_conn <- conn

  invisible(TRUE)

}



#' Build the SELECT list that adds (or replaces) `new_column`
#'
#' Returns `* [EXCLUDE (...)], <expr> AS new_column` when `new_column` is not a
#' column of the input, and `* [EXCLUDE (...)] REPLACE (<expr> AS new_column)`
#' when it is, so an existing column is overwritten in place instead of DuckDB
#' adding a duplicate with a `_1` suffix. `new_column` and `expr` can be
#' equal-length vectors to add several columns at once.
#'
#' @template conn_null
#' @param query_name name of the table/view with the input data
#' @template new_column
#' @param expr SQL expression for the new column
#' @param exclude columns to exclude from `*` (e.g. the geometry column)
#' @param star the star expression (e.g. `"src.*"`)
#'
#' @keywords internal
#' @noRd
#' @returns a character string with the SELECT list
build_new_column_select <- function(
    conn,
    query_name,
    new_column,
    expr,
    exclude = character(0),
    star = "*"
) {

  ## Columns of the input (DuckDB identifiers are case-insensitive)
  x_cols <- names(DBI::dbGetQuery(conn, glue::glue("SELECT * FROM {query_name} LIMIT 0")))
  exclude_clause <- if (length(exclude) > 0) {
    glue::glue(" EXCLUDE ({paste(duckspatial:::sql_ident(exclude), collapse = ', ')})")
  } else {
    ""
  }

  ## `new_column` and `expr` can be equal-length vectors (several new columns):
  ## existing columns are replaced in place, the rest are appended
  items    <- paste(expr, "AS", duckspatial:::sql_ident(new_column))
  existing <- tolower(new_column) %in% tolower(x_cols)

  replace_clause <- if (any(existing)) {
    paste0(" REPLACE (", paste(items[existing], collapse = ", "), ")")
  } else {
    ""
  }
  append_clause <- if (any(!existing)) {
    paste0(", ", paste(items[!existing], collapse = ", "))
  } else {
    ""
  }

  glue::glue("{star}{exclude_clause}{replace_clause}{append_clause}")
}



#' Create a table from a query, safely overwriting existing tables
#'
#' Wrapper around `duckspatial:::create_duckdb_table()`. When `overwrite = TRUE`,
#' the result is first written to a staging table and only then swapped in
#' place of `name` (inside a transaction). This keeps the source data intact
#' when `name` is the same table that `query` reads from (directly or through
#' a view or lazy query).
#'
#' @template conn_null
#' @template name
#' @param query SQL `SELECT` query that produces the table
#' @template overwrite
#' @template quiet
#'
#' @keywords internal
#' @noRd
#' @returns invisible TRUE
create_h3_table <- function(conn, name, query, overwrite, quiet) {

  ## Without overwrite there's nothing to drop: use the duckspatial helper
  if (!isTRUE(overwrite)) {
    return(duckspatial:::create_duckdb_table(
      conn      = conn,
      name      = name,
      query     = query,
      overwrite = overwrite,
      quiet     = quiet
    ))
  }

  ## Names of the target and of the staging table (same schema as the target)
  ## (get_query_name() splits "schema.table", so the staging table is created
  ## in the target's schema and the rename keeps it there)
  name_list     <- duckspatial:::get_query_name(name)
  staging_table <- duckspatial:::ddbs_temp_table_name()
  staging_name  <- duckspatial:::sql_table(c(name_list$schema_name, staging_table))

  ## 1. Materialize the result before touching the target table
  DBI::dbExecute(conn, glue::glue("CREATE TABLE {staging_name} AS {query}"))
  on.exit(
    DBI::dbExecute(conn, glue::glue("DROP TABLE IF EXISTS {staging_name}")),
    add = TRUE
  )

  ## 2. Swap the staging table in place of the target (overwrite_table() drops
  ## the target, whether it is a table or a view, and reports it)
  DBI::dbWithTransaction(conn, {
    duckspatial:::overwrite_table(name_list$query_name, conn, quiet, overwrite = TRUE)
    DBI::dbExecute(
      conn,
      glue::glue(
        "ALTER TABLE {staging_name} RENAME TO {duckspatial:::sql_ident(name_list$table_name)}"
      )
    )
  })

  duckspatial:::feedback_query(quiet)
  invisible(TRUE)
}
