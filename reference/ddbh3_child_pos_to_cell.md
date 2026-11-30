# Get an H3 child cell from a parent and child position

Get the child H3 cell at a given position within a parent cell at a
specified child resolution.

## Usage

``` r
ddbh3_child_pos_to_cell(
  x,
  child_pos = "h3child_pos",
  parent = "h3string",
  resolution,
  new_column = "h3child",
  conn = NULL,
  name = NULL,
  mode = NULL,
  overwrite = FALSE,
  quiet = FALSE
)
```

## Arguments

- x:

  Input data. One of:

  `duckspatial_df`

  :   A lazy spatial data frame via dbplyr.

  `sf`

  :   A spatial data frame.

  `tbl_lazy`

  :   A lazy data frame from dbplyr.

  `data.frame`

  :   A standard R data frame.

  character string

  :   A table or view name in `conn`.

  character vector

  :   A vector of values to operate on in vectorized mode (requires
      `conn = NULL`).

- child_pos:

  Character. Name of the column containing the child position (a whole
  number, as returned by
  [`ddbh3_get_child_pos()`](https://cidree.github.io/duckh3/reference/ddbh3_get_child_pos.md)).

- parent:

  Character. Name of the column containing the parent H3 cell.

- resolution:

  A number specifying the resolution level of the H3 cells (between 0
  and 15). For hierarchy functions it is relative to the input cells: it
  must be coarser than (for parents) or finer than (for children) the
  resolution of each cell, otherwise the result is `NA` (or empty).

- new_column:

  Name of the new column to create on the input data. If the input
  already has a column with this name, it is replaced by the result

- conn:

  A connection object to a DuckDB database. Required when `x` is a table
  name. If `NULL` (the default), the connection of a lazy input
  (`tbl_lazy` or `duckspatial_df`) is used when there is one; otherwise
  the default connection from
  [`ddbh3_default_conn()`](https://cidree.github.io/duckh3/reference/ddbh3_default_conn.md)
  is used.

- name:

  A character string of length one specifying the name of the table to
  create in `conn`. Use `"schema.table"` to create it in a schema other
  than `main`. If `NULL` (the default), no table is written and the
  result is returned as described in the Value section.

- mode:

  Character. Controls the return type. Options:

  - `"duckspatial"` (default): Lazy spatial data frame backed by
    dbplyr/DuckDB

  - `"sf"`: Eagerly collected sf object (uses memory)

  Can be set globally via
  [`ddbs_options`](https://cidree.github.io/duckspatial/reference/ddbs_options.html)`(mode = "...")`
  or per-function via this argument. Per-function overrides global
  setting. It only applies when the output has a geometry column, and is
  ignored otherwise. In vectorized mode, `*_to_spatial()` and
  [`ddbh3_h3_to_points()`](https://cidree.github.io/duckh3/reference/ddbh3_h3_to.md)
  return a `duckspatial_df` (`"duckspatial"`) or an `sf` (`"sf"`) with
  the indexes and their geometry.

- overwrite:

  Boolean. whether to overwrite the existing table if it exists.
  Defaults to `FALSE`. This argument is ignored when `name` is `NULL`.

- quiet:

  A logical value. If `TRUE`, suppresses any informational messages.
  Defaults to `FALSE`.

## Value

One of the following, depending on the inputs:

- `tbl_lazy`:

  If the output has no geometry, i.e. `x` is not spatial and the
  function adds a column. `mode` is ignored in this case.

- `duckspatial_df`:

  If the output has geometry (`x` is spatial, e.g. an `sf` or
  `duckspatial_df` object, or the function builds geometries, as
  `*_to_spatial()` and
  [`ddbh3_h3_to_points()`](https://cidree.github.io/duckh3/reference/ddbh3_h3_to.md)
  do) and `mode = "duckspatial"` (default).

- `sf`:

  If the output has geometry and `mode = "sf"`.

- `TRUE` (invisibly):

  If `name` is provided, a table is created in the connection and `TRUE`
  is returned invisibly.

- vector:

  If `x` is a vector of indexes (character, or
  [`bit64::integer64`](https://bit64.r-lib.org/reference/bit64-package.html))
  and `conn = NULL`, the function operates in vectorized mode, returning
  a vector (or a list, for functions returning several cells per index)
  of the same length as `x`. Not every function has a vectorized mode.
  The `*_to_spatial()` functions and
  [`ddbh3_h3_to_points()`](https://cidree.github.io/duckh3/reference/ddbh3_h3_to.md)
  follow `mode` instead: a `duckspatial_df` (`mode = "duckspatial"`) or
  an `sf` (`mode = "sf"`), both with the indexes and their geometry in
  EPSG:4326, one row per element of `x`.

## Examples

``` r
## Load needed packages
library(duckh3)

## Optional: set up the default connection (e.g. to limit the threads)
ddbh3_default_conn(threads = 1)
#> duckdb keeps downloaded extensions and secrets in a temporary directory:
#> ℹ /tmp/Rtmp8fUTqw/duckdb
#> This is removed when the R session ends.
#> • Extensions are re-downloaded each session.
#> • Secrets are lost.
#> ℹ Run duckdb(shared_home = TRUE) (or create ~/.duckdb) to keep them (suitable for most users).
#> ℹ Run duckdb(shared_home = FALSE) to accept the temporary directory (and silence this message).
#> ℹ See ?duckdb_storage for details and alternatives.

## Position of a resolution 8 cell within its resolution 6 parent
cells_tbl <- data.frame(h3string = "88283470a1fffff") |>
  ddbh3_get_child_pos(resolution = 6) |>
  ddbh3_get_parent(resolution = 6)

## Back to the resolution 8 cell from the parent and the position
ddbh3_child_pos_to_cell(cells_tbl, parent = "h3parent", resolution = 8)
#> # A query:  ?? x 4
#> # Database: DuckDB 2.0.1 [unknown@Linux 7.0.0-1020-azure:R 4.6.2/:memory:]
#>   h3string        h3child_pos h3parent        h3child        
#>   <chr>               <int64> <chr>           <chr>          
#> 1 88283470a1fffff          14 86283470fffffff 88283470a1fffff
```
