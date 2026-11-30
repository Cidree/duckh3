#' @returns One of the following, depending on the inputs:
#'   \describe{
#'     \item{`tbl_lazy`}{If the output has no geometry, i.e. `x` is not spatial
#'       and the function adds a column. `mode` is ignored in this case.}
#'     \item{`duckspatial_df`}{If the output has geometry (`x` is spatial, e.g. an
#'       `sf` or `duckspatial_df` object, or the function builds geometries, as
#'       `*_to_spatial()` and `ddbh3_h3_to_points()` do) and `mode = "duckspatial"`
#'       (default).}
#'     \item{`sf`}{If the output has geometry and `mode = "sf"`.}
#'     \item{`TRUE` (invisibly)}{If `name` is provided, a table is created in the connection
#'       and `TRUE` is returned invisibly.}
#'     \item{vector}{If `x` is a vector of indexes (character, or `bit64::integer64`)
#'       and `conn = NULL`, the function operates in vectorized mode, returning a
#'       vector (or a list, for functions returning several cells per index) of the
#'       same length as `x`. Not every function has a vectorized mode. The
#'       `*_to_spatial()` functions and `ddbh3_h3_to_points()` follow `mode`
#'       instead: a `duckspatial_df` (`mode = "duckspatial"`) or an `sf`
#'       (`mode = "sf"`), both with the indexes and their geometry in
#'       EPSG:4326, one row per element of `x`.}
#'   }
