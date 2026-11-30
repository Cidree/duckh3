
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
  if (is.null(conn) && is_vector_input(x)) {
    if (!is.null(base_fun)) return(get_vectorized_result(x, base_fun, validate))
    ## Functions without a vectorized mode (e.g. they need two columns) would
    ## otherwise take a vector for a table name and fail with an obscure error
    if (is.null(build_query) && !(is.character(x) && length(x) == 1)) {
      cli::cli_abort(c(
        "This function has no vectorized mode.",
        "i" = "{.arg x} must be a data frame, {.cls sf}, lazy table, or a table name together with {.arg conn}."
      ))
    }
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

  # 1. Prepare the input in the target connection
  prep <- prepare_h3_input(x, conn, name, mode, overwrite, quiet)
  on.exit(prep$cleanup(), add = TRUE)
  x_geom <- prep$x_geom
  crs_x  <- prep$crs_x

  # 2. Build the query
  if (!is.null(build_query)) {
    ## custom query (e.g. aggregations): the output has no geometry
    base.query <- build_query(prep$x_list$query_name)
    x_geom     <- character(0)
    crs_x      <- NULL
  } else {
    ## (replaces new_column if x already has it)
    select_list <- build_new_column_select(
      prep$conn, prep$x_list$query_name, new_column, fun, exclude = x_geom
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
        {prep$x_list$query_name};
    ")
  }

  # 3. Write the table if name is provided, or return the result
  handle_h3_output(base.query, prep$conn, name, prep$mode, overwrite, quiet, crs_x, x_geom)

}



#' Template for H3 indexes -> new geometry (hexagons, points, lines)
#'
#' The geometry column of `x` (or a new `geometry` column, if `x` is not
#' spatial) is replaced by `fun`. The new geometry is always EPSG:4326.
#' @param index_col Name of the index column in the vectorized-mode output
#' @inheritParams template_h3_base
#' @keywords internal
#' @noRd
template_h3_to_spatial <- function(
    x,
    conn = NULL,
    name = NULL,
    mode = NULL,
    overwrite = FALSE,
    quiet = FALSE,
    fun = NULL,
    base_fun = NULL,
    validate = "h3_is_valid_cell",
    index_col = "h3string"
) {

  ## First, try vectorized option (character or integer64 vector of indexes):
  ## a duckspatial_df or an sfc, depending on mode
  if (is.null(conn) && is_vector_input(x) && !is.null(base_fun)) {
    assert_mode(mode)
    return(get_vectorized_spatial(x, base_fun, validate, index_col, mode))
  }

  # 1. Prepare the input in the target connection
  prep <- prepare_h3_input(x, conn, name, mode, overwrite, quiet)
  on.exit(prep$cleanup(), add = TRUE)

  # 2. Build the query (the new geometry is always EPSG:4326, whatever the
  # CRS of the input)
  new_geom <- duckspatial:::build_geom_query(fun, name, "EPSG:4326", prep$mode)
  if (length(prep$x_geom) == 0) {
    x_geom      <- "geometry"
    cols_clause <- glue::glue("*, {new_geom} AS geometry")
  } else {
    x_geom      <- prep$x_geom
    cols_clause <- glue::glue("* REPLACE ({new_geom} AS {duckspatial:::sql_ident(x_geom)})")
  }

  base.query <- glue::glue("
    SELECT
      {cols_clause}
    FROM
      {prep$x_list$query_name};
  ")

  # 3. Write the table if name is provided, or return the result
  handle_h3_output(base.query, prep$conn, name, prep$mode, overwrite, quiet, "EPSG:4326", x_geom)

}



#' Template for point geometries -> H3 hexagons or H3 indexes
#'
#' @param resolution H3 resolution
#' @param new_column Name of the new column, or `NULL` to replace the
#'   geometry with the cell's hexagon instead (`*_to_spatial()`)
#' @param h3_format `"string"` or `"bigint"` (only with `new_column`)
#' @inheritParams template_h3_base
#' @keywords internal
#' @noRd
template_h3_points <- function(
    x,
    resolution,
    new_column = NULL,
    h3_format = "string",
    conn = NULL,
    name = NULL,
    mode = NULL,
    overwrite = FALSE,
    quiet = FALSE
) {

  # 0. Validate inputs
  if (!is.null(new_column)) {
    duckspatial:::assert_character_scalar(new_column, "new_column")
    assert_h3_format(h3_format)
    h3_fun <- if (h3_format == "string") "h3_latlng_to_cell_string" else "h3_latlng_to_cell"
  }
  assert_resolution(resolution)

  # 1. Prepare the input in the target connection (EPSG:4326 points)
  prep <- prepare_h3_input(
    x, conn, name, mode, overwrite, quiet,
    crs_4326 = TRUE, require_geom = TRUE, geom_type = "POINT"
  )
  on.exit(prep$cleanup(), add = TRUE)
  x_geom_q <- duckspatial:::sql_ident(prep$x_geom)

  # 2. Build the query
  if (is.null(new_column)) {
    ## replace the point by the hexagon of its cell
    x_rest <- duckspatial:::get_geom_name(
      prep$conn, prep$x_list$query_name, rest = TRUE, collapse = TRUE
    )
    hex_fun <- glue::glue(
      "ST_GeomFromWKB(h3_cell_to_boundary_wkb(h3_latlng_to_cell(ST_Y({x_geom_q}), ST_X({x_geom_q}), {resolution})))"
    )
    cols_clause <- glue::glue(
      "{x_rest} {duckspatial:::build_geom_query(hex_fun, name, 'EPSG:4326', prep$mode)} AS {x_geom_q}"
    )
  } else {
    ## add the cell of each point (replaces new_column if x already has it)
    h3_expr     <- glue::glue("{h3_fun}(ST_Y({x_geom_q}), ST_X({x_geom_q}), {resolution})")
    select_list <- build_new_column_select(
      prep$conn, prep$x_list$query_name, new_column, h3_expr, exclude = prep$x_geom
    )
    cols_clause <- glue::glue(
      "{select_list}, {duckspatial:::build_geom_query(x_geom_q, name, prep$crs_x, 'duckspatial')} AS {x_geom_q}"
    )
  }

  base.query <- glue::glue("
    SELECT
      {cols_clause}
    FROM
      {prep$x_list$query_name};
  ")

  # 3. Write the table if name is provided, or return the result
  handle_h3_output(base.query, prep$conn, name, prep$mode, overwrite, quiet, "EPSG:4326", prep$x_geom)

}



#' Template for polygon/line -> spatial H3 hexagons
#'
#' One output row per (input feature, intersecting H3 cell); the geometry
#' column is replaced with the cell's hexagon boundary. Features without any
#' cell are dropped.
#'
#' @param geom_family Either `"POLYGON"` or `"LINESTRING"` — controls which
#' geometry assertion and cells-lateral builder is used.
#' @keywords internal
#' @noRd
template_h3_geom_to_spatial <- function(
    x,
    resolution,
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
  assert_resolution(resolution)
  containment <- assert_containment(containment)
  duckspatial:::assert_strict_positive_numeric(buffer_scale, "buffer_scale")

  # 1. Prepare the input in the target connection (EPSG:4326 polygons/lines)
  prep <- prepare_h3_input(
    x, conn, name, mode, overwrite, quiet,
    crs_4326 = TRUE, require_geom = TRUE, geom_type = geom_family
  )
  on.exit(prep$cleanup(), add = TRUE)

  # 2. Build the query
  ## 2.1. Names of the rest of the columns
  x_rest <- duckspatial:::get_geom_name(
    prep$conn,
    prep$x_list$query_name,
    rest = TRUE,
    collapse = TRUE
  )

  ## 2.2. Per-feature cells LATERAL
  cells_lateral <- build_cells_lateral(prep$x_geom, resolution, containment, buffer_scale, geom_family)

  base.query <- glue::glue("
    SELECT
      {x_rest}
      ST_GeomFromWKB(h3_cell_to_boundary_wkb(cells.h3)) AS {duckspatial:::sql_ident(prep$x_geom)}
    FROM
      {prep$x_list$query_name} AS src,
    LATERAL (
      {cells_lateral}
    ) AS cells;
  ")

  # 3. Write the table if name is provided, or return the result
  handle_h3_output(base.query, prep$conn, name, prep$mode, overwrite, quiet, "EPSG:4326", prep$x_geom)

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
  assert_h3_format(h3_format)
  assert_resolution(resolution)
  containment <- assert_containment(containment)
  duckspatial:::assert_strict_positive_numeric(buffer_scale, "buffer_scale")

  # 1. Prepare the input in the target connection (EPSG:4326 polygons/lines)
  prep <- prepare_h3_input(
    x, conn, name, mode, overwrite, quiet,
    crs_4326 = TRUE, require_geom = TRUE, geom_type = geom_family
  )
  on.exit(prep$cleanup(), add = TRUE)
  x_geom_q <- duckspatial:::sql_ident(prep$x_geom)

  # 2. Build the query
  ## 2.1. Per-feature cells as a correlated subquery. The lateral already
  ## yields distinct cells, so a plain list() is enough
  cells_lateral <- build_cells_lateral(prep$x_geom, resolution, containment, buffer_scale, geom_family)
  cell_expr <- if (h3_format == "string") "h3_h3_to_string(agg.h3)" else "agg.h3"
  list_expr <- glue::glue("(SELECT list({cell_expr}) FROM ({cells_lateral}) AS agg)")

  ## 2.2. Base query (replaces new_column if x already has it)
  select_list <- build_new_column_select(
    prep$conn, prep$x_list$query_name, new_column, list_expr,
    exclude = prep$x_geom, star = "src.*"
  )
  base.query <- glue::glue("
    SELECT
      {select_list},
      {duckspatial:::build_geom_query(x_geom_q, name, prep$crs_x, 'duckspatial')} AS {x_geom_q}
    FROM
      {prep$x_list$query_name} AS src;
  ")

  # 3. Write the table if name is provided, or return the result
  handle_h3_output(base.query, prep$conn, name, prep$mode, overwrite, quiet, "EPSG:4326", prep$x_geom)

}
