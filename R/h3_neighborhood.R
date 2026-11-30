
#' Get H3 grid neighborhoods (disks, rings, and distances)
#'
#' Functions to generate surrounding H3 neighborhood cells based on step-by-step 
#' grid distances (k-rings and hollow rings).
#'
#' @template x
#' @param k Integer. The grid distance (number of neighbor hops), between 0 and
#'   1500. Defaults to `1`.
#' @template h3
#' @param new_column Name of the new column to create on the input data. If
#'   the input already has a column with this name, it is replaced by the
#'   result. In `ddbh3_grid_disk_distances()`, two names: one for the cells
#'   and one for their grid distance to the origin (defaults to
#'   `c("h3neighbors", "h3distance")`).
#' @template nested
#' @template safe
#' @template conn_null
#' @template name
#' @template mode
#' @template overwrite
#' @template quiet
#' 
#' @details
#' These functions differ in how they traverse and select neighborhood cells:
#' * __`ddbh3_grid_disk()`__: Returns all H3 cells within a grid distance 
#'     \code{k} from the origin cell (inclusive of all rings from distance 0 up to `k`).
#' * __`ddbh3_grid_disk_distances()`__: Returns the same cells as
#'     `ddbh3_grid_disk()`, ordered by distance to the origin, plus a second
#'     column with the grid distance (0 to `k`) of each cell. With
#'     `nested = TRUE`, both columns are lists. In vectorized mode, it returns
#'     one list per input cell with `k + 1` elements: the cells at distance
#'     0, 1, ..., `k`.
#' * __`ddbh3_grid_ring()`__: Returns only the exact hollow ring of H3 cells 
#'     located at the specific distance `k` from the origin cell, excluding 
#'     all inner cells.
#'
#' @template returns_tbl
#' @name ddbh3_grid_disk
#' @rdname ddbh3_grid_disk
#' @export
#'
#' @examples
#' library(duckh3)
#' library(dplyr)
#' 
#' ddbh3_default_conn(threads = 1)
#' points_tbl <- read.csv(system.file("extdata/example_pts.csv", package = "duckh3"))
#' points_tbl <- ddbh3_lonlat_to_h3(points_tbl, resolution = 6)
#' 
#' # Get grid disk (k = 1)
#' ddbh3_grid_disk(points_tbl, k = 1)
#' 
#' # Same cells, with their grid distance to the origin
#' ddbh3_grid_disk_distances(points_tbl, k = 1)
#' 
#' # Vectorized mode: one list of cells per distance
#' ddbh3_grid_disk_distances("8928308280fffff", k = 1)
#' 
#' # Only the cells at exactly k = 2 steps (hollow ring), nested
#' ddbh3_grid_ring(points_tbl, k = 2, nested = TRUE)
NULL


#' @rdname ddbh3_grid_disk
#' @export
ddbh3_grid_disk <- function(
    x,
    k = 1,
    h3 = "h3string",
    new_column = "h3neighbors",
    nested = FALSE,
    safe = TRUE,
    conn = NULL,
    name = NULL,
    mode = NULL,
    overwrite = FALSE,
    quiet = FALSE
) {
  
  # 0. Handle function-specific errors
  duckspatial:::assert_logic(nested, "nested")
  duckspatial:::assert_logic(safe, "safe")
  duckspatial:::assert_character_scalar(h3, "h3")
  duckspatial:::assert_integer_scalar(k, "k")
  duckspatial:::assert_numeric_interval(k, 0, 1500, "k")

  # Select safe vs unsafe function variant
  base_fname <- if (isTRUE(safe)) "h3_grid_disk" else "h3_grid_disk_unsafe"

  # 1. Build parameters string
  if (isTRUE(nested)) {
    built_fun <- glue::glue("{base_fname}({duckspatial:::sql_ident(h3)}, {k})")
  } else {
    built_fun <- glue::glue("UNNEST({base_fname}({duckspatial:::sql_ident(h3)}, {k}))")
  }

  # 2. Pass to template
  template_h3_base(
    x = x,
    conn = conn,
    name = name,
    mode = mode,
    new_column = new_column,
    overwrite = overwrite,
    quiet = quiet,
    fun = built_fun,
    base_fun = glue::glue("{base_fname}(x, {k})")
  ) 

}


#' @rdname ddbh3_grid_disk
#' @export
ddbh3_grid_disk_distances <- function(
    x,
    k = 1,
    h3 = "h3string",
    new_column = c("h3neighbors", "h3distance"),
    nested = FALSE,
    safe = TRUE,
    conn = NULL,
    name = NULL,
    mode = NULL,
    overwrite = FALSE,
    quiet = FALSE
) {
  
  # 0. Handle function-specific errors
  duckspatial:::assert_logic(nested, "nested")
  duckspatial:::assert_logic(safe, "safe")
  duckspatial:::assert_character_scalar(h3, "h3")
  duckspatial:::assert_integer_scalar(k, "k")
  duckspatial:::assert_numeric_interval(k, 0, 1500, "k")
  if (
    !is.character(new_column) || length(new_column) != 2L || anyNA(new_column) ||
      tolower(new_column[1]) == tolower(new_column[2])
  ) {
    cli::cli_abort("{.arg new_column} must be a character vector with 2 different names (cells and distances).")
  }

  # Select safe vs unsafe function variant
  base_fname <- if (isTRUE(safe)) "h3_grid_disk_distances" else "h3_grid_disk_distances_unsafe"

  # 1. Build parameters string. The extension returns one list of cells per
  # distance (0 to k): they are flattened into one list of cells, and a
  # parallel list holds the distance of each cell
  disk      <- glue::glue("{base_fname}({duckspatial:::sql_ident(h3)}, {k})")
  cells     <- glue::glue("flatten({disk})")
  distances <- glue::glue(
    "flatten(list_transform({disk}, lambda l, i: list_resize([]::INTEGER[], len(l), i - 1)))"
  )
  built_fun <- c(cells, distances)
  if (!isTRUE(nested)) built_fun <- glue::glue("UNNEST({built_fun})")

  # 2. Pass to template
  template_h3_base(
    x = x,
    conn = conn,
    name = name,
    mode = mode,
    new_column = new_column,
    overwrite = overwrite,
    quiet = quiet,
    fun = built_fun,
    base_fun = glue::glue("{base_fname}(x, {k})")
  ) 

}


#' @rdname ddbh3_grid_disk
#' @export
ddbh3_grid_ring <- function(
    x,
    k = 1,
    h3 = "h3string",
    new_column = "h3neighbors",
    nested = FALSE,
    safe = TRUE,
    conn = NULL,
    name = NULL,
    mode = NULL,
    overwrite = FALSE,
    quiet = FALSE
) {
  
  # 0. Handle function-specific errors
  duckspatial:::assert_logic(nested, "nested")
  duckspatial:::assert_logic(safe, "safe")
  duckspatial:::assert_character_scalar(h3, "h3")
  duckspatial:::assert_integer_scalar(k, "k")
  duckspatial:::assert_numeric_interval(k, 0, 1500, "k")

  # Select safe vs unsafe function variant
  base_fname <- if (isTRUE(safe)) "h3_grid_ring" else "h3_grid_ring_unsafe"

  # 1. Build parameters string
  if (isTRUE(nested)) {
    built_fun <- glue::glue("{base_fname}({duckspatial:::sql_ident(h3)}, {k})")
  } else {
    built_fun <- glue::glue("UNNEST({base_fname}({duckspatial:::sql_ident(h3)}, {k}))")
  }

  # 2. Pass to template
  template_h3_base(
    x = x,
    conn = conn,
    name = name,
    mode = mode,
    new_column = new_column,
    overwrite = overwrite,
    quiet = quiet,
    fun = built_fun,
    base_fun = glue::glue("{base_fname}(x, {k})")
  ) 

}



#' Get the maximum grid disk size for a given distance k
#'
#' Computes the theoretical maximum number of cells contained within a 
#' grid disk of a specified grid distance \code{k}.
#'
#' @param k Integer. The maximum grid distance (k-ring radius).
#' @param conn A DuckDB connection object. If `NULL`, uses (or creates) the
#'   default connection from [ddbh3_default_conn()].
#'
#' @return An integer scalar representing the maximum number of cells.
#' @export
#'
#' @examples
#' library(duckh3)
#' ddbh3_max_grid_disk_size(k = 2)
ddbh3_max_grid_disk_size <- function(k = 1, conn = NULL) {
  
  # 0. Handle function-specific errors
  duckspatial:::assert_integer_scalar(k, "k")
  duckspatial:::assert_numeric_interval(k, 0, 1500, "k")

  # 1. Ensure connection exists
  conn <- conn %||% ddbh3_default_conn()
  check_installed_h3(conn = conn)

  # 2. Query DuckDB for the scalar result
  query <- glue::glue("SELECT h3_max_grid_disk_size({k}) AS max_size;")
  res <- DBI::dbGetQuery(conn, query)
  
  return(as.integer(res$max_size[1]))
}






#' Find a grid path connecting two H3 cells
#'
#' Given a starting H3 cell and a destination H3 cell, returns a 
#' minimal-length contiguous path of cells between them (inclusive).
#'
#' @template x
#' @template h3start
#' @template h3end
#' @param new_column Character. Name of the new column to be created. 
#'   Defaults to `"h3path"`.
#' @template nested
#' @template conn_null
#' @template name
#' @template mode
#' @template overwrite
#' @template quiet
#'
#' @template returns_tbl
#' @export
#' 
#' @examples
#' ## Load packages
#' library(duckh3)
#' library(duckspatial)
#' ddbh3_default_conn(threads = 1)
#' 
#' ## Create a data frame with the start and end of the path
#' h3_tbl <- data.frame(
#'   h3start = "883923059bfffff",
#'   h3end   = "883923d04dfffff"
#' )
#' 
#' ## Get the cells of the path between them
#' h3path_tbl <- ddbh3_grid_path_cells(
#'   h3_tbl,
#'   h3start = "h3start",
#'   h3end = "h3end"
#' )
#' 
#' ## Convert path to spatial
#' h3path_sf <- ddbh3_h3_to_spatial(h3path_tbl, "h3path") |>
#'   ddbs_collect()
#' 
#' ## Convert start and end to spatial
#' start_sf <- ddbh3_h3_to_spatial(h3_tbl, "h3start") |>
#'   ddbs_collect()
#' 
#' end_sf <- ddbh3_h3_to_spatial(h3_tbl, "h3end") |>
#'   ddbs_collect()
#' 
#' ## Visualize the path
#' if (requireNamespace("sf", quietly = TRUE)) {
#'   plot(sf::st_geometry(h3path_sf))
#'   plot(sf::st_geometry(start_sf), add = TRUE, col = "red")
#'   plot(sf::st_geometry(end_sf), add = TRUE, col = "blue")
#' }
ddbh3_grid_path_cells <- function(
    x,
    h3start = "h3string",
    h3end,
    new_column = "h3path",
    nested = FALSE,
    conn = NULL,
    name = NULL,
    mode = NULL,
    overwrite = FALSE,
    quiet = FALSE
) {
  
  # 0. Handle function-specific errors
  duckspatial:::assert_logic(nested, "nested")
  duckspatial:::assert_character_scalar(h3start, "h3start")
  duckspatial:::assert_character_scalar(h3end, "h3end")

  # 1. Build parameters string
  if (isTRUE(nested)) {
    built_fun <- glue::glue("h3_grid_path_cells({duckspatial:::sql_ident(h3start)}, {duckspatial:::sql_ident(h3end)})")
  } else {
    built_fun <- glue::glue("unnest(h3_grid_path_cells({duckspatial:::sql_ident(h3start)}, {duckspatial:::sql_ident(h3end)}))")
  }

  # 2. Pass to template
  template_h3_base(
    x = x,
    conn = conn,
    name = name,
    mode = mode,
    new_column = new_column,
    overwrite = overwrite,
    quiet = quiet,
    fun = built_fun
  ) 
}




#' Get the grid distance between two H3 cells
#'
#' Computes the minimum number of step-by-step neighbor hops required 
#' to travel from a starting H3 cell to a destination H3 cell.
#'
#' @template x
#' @template h3start
#' @template h3end
#' @param new_column Character. Name of the new column to be created. 
#'   Defaults to `"grid_distance"`.
#' @template conn_null
#' @template name
#' @template mode
#' @template overwrite
#' @template quiet
#'
#' @template returns_tbl
#' @export
#' 
#' @examples
#' ## Load packages
#' library(duckh3)
#' library(duckspatial)
#' ddbh3_default_conn(threads = 1)
#' 
#' ## Create a data frame with the start and end of the path
#' h3_tbl <- data.frame(
#'   h3start = "883923059bfffff",
#'   h3end   = "883923d04dfffff"
#' )
#' 
#' ## Get the number of cells distance between them
#' ddbh3_grid_distance(
#'   h3_tbl,
#'   h3start = "h3start",
#'   h3end = "h3end"
#' )
ddbh3_grid_distance <- function(
    x,
    h3start = "h3string",
    h3end,
    new_column = "grid_distance",
    conn = NULL,
    name = NULL,
    mode = NULL,
    overwrite = FALSE,
    quiet = FALSE
) {
  
  # 0. Handle function-specific errors
  duckspatial:::assert_character_scalar(h3start, "h3start")
  duckspatial:::assert_character_scalar(h3end, "h3end")

  # 1. Build parameters string
  built_fun <- glue::glue("h3_grid_distance({duckspatial:::sql_ident(h3start)}, {duckspatial:::sql_ident(h3end)})")

  # 2. Pass to template
  template_h3_base(
    x = x,
    conn = conn,
    name = name,
    mode = mode,
    new_column = new_column,
    overwrite = overwrite,
    quiet = quiet,
    fun = built_fun
  ) 
}






#' Check if two H3 cells are neighbors
#'
#' Checks whether two H3 cells share an edge (i.e. they are directly
#' adjacent). Cells at different resolutions are never neighbors.
#'
#' @template x
#' @template h3start
#' @template h3end
#' @param new_column Character. Name of the new column to be created.
#'   Defaults to `"isneighbor"`.
#' @template conn_null
#' @template name
#' @template mode
#' @template overwrite
#' @template quiet
#'
#' @template returns_tbl
#' @export
#'
#' @examples
#' ## Load packages
#' library(duckh3)
#' library(dplyr)
#' ddbh3_default_conn(threads = 1)
#'
#' ## Create a data frame with pairs of cells
#' h3_tbl <- data.frame(
#'   h3start = c("8a1fb46622dffff", "883923059bfffff"),
#'   h3end   = c("8a1fb46622d7fff", "883923d04dfffff")
#' )
#'
#' ## Check if they are neighbors
#' ddbh3_is_neighbor(h3_tbl, h3start = "h3start", h3end = "h3end")
#'
#' ## Check in mutate
#' h3_tbl |>
#'   ddbh3_is_neighbor(h3start = "h3start", h3end = "h3end") |>
#'   mutate(edge = ddbh3_h3_to_edge(h3start, h3end))
ddbh3_is_neighbor <- function(
    x,
    h3start = "h3string",
    h3end,
    new_column = "isneighbor",
    conn = NULL,
    name = NULL,
    mode = NULL,
    overwrite = FALSE,
    quiet = FALSE
) {

  # 0. Handle function-specific errors
  duckspatial:::assert_character_scalar(h3start, "h3start")
  duckspatial:::assert_character_scalar(h3end, "h3end")

  # 1. Build parameters string
  built_fun <- glue::glue(
    "h3_are_neighbor_cells({duckspatial:::sql_ident(h3start)}, {duckspatial:::sql_ident(h3end)})"
  )

  # 2. Pass to template
  template_h3_base(
    x = x,
    conn = conn,
    name = name,
    mode = mode,
    new_column = new_column,
    overwrite = overwrite,
    quiet = quiet,
    fun = built_fun
  )
}
