#' @param conn A connection object to a DuckDB database. Required when `x` is a
#'        table name. If `NULL` (the default), the connection of a lazy input
#'        (`tbl_lazy` or `duckspatial_df`) is used when there is one; otherwise
#'        the default connection from [ddbh3_default_conn()] is used.
