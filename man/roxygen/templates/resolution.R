#' @param resolution A number specifying the resolution level of the H3
#' cells (between 0 and 15). For hierarchy functions it is relative to the
#' input cells: it must be coarser than (for parents) or finer than (for
#' children) the resolution of each cell, otherwise the result is `NA` (or empty).
