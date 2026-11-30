#' @param mode Character. Controls the return type. Options:
#'   \itemize{
#'     \item \code{"duckspatial"} (default): Lazy spatial data frame backed by dbplyr/DuckDB
#'     \item \code{"sf"}: Eagerly collected sf object (uses memory)
#'   }
#'   Can be set globally via \code{\link[duckspatial]{ddbs_options}(mode = "...")} or
#'   per-function via this argument. Per-function overrides global setting.
#'   It only applies when the output has a geometry column, and is ignored
#'   otherwise.
#'   In vectorized mode, `*_to_spatial()` and `ddbh3_h3_to_points()` return a
#'   `duckspatial_df` (`"duckspatial"`) or an `sf` (`"sf"`) with the indexes
#'   and their geometry.
