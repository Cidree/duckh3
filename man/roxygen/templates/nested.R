#' @param nested Logical. If `TRUE`, the result is returned as a list column
#'   (one row per input row). If `FALSE` (default), the list is unnested so
#'   each element occupies its own row (rows with an empty result are
#'   dropped). Ignored in vectorized mode, which always returns a list with one
#'   element per input index.
