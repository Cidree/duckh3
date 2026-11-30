#' @param safe Logical. If `TRUE` (default), uses the safe algorithm, which
#'   correctly handles pentagons. If `FALSE`, uses the faster unsafe algorithm,
#'   which returns no cells when it hits a pentagon (so, with `nested = FALSE`,
#'   those rows are dropped).
