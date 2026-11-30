# Get H3 grid neighborhoods (disks, rings, and distances)

Functions to generate surrounding H3 neighborhood cells based on
step-by-step grid distances (k-rings and hollow rings).

## Usage

``` r
ddbh3_grid_disk(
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
)

ddbh3_grid_disk_distances(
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
)

ddbh3_grid_ring(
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

- k:

  Integer. The grid distance (number of neighbor hops), between 0
  and 1500. Defaults to `1`.

- h3:

  The name of a column in `x` containing the H3 strings or H3 unsigned
  64-bit integers (`UBIGINT`)

- new_column:

  Name of the new column to create on the input data. If the input
  already has a column with this name, it is replaced by the result. In
  `ddbh3_grid_disk_distances()`, two names: one for the cells and one
  for their grid distance to the origin (defaults to
  `c("h3neighbors", "h3distance")`).

- nested:

  Logical. If `TRUE`, the result is returned as a list column (one row
  per input row). If `FALSE` (default), the list is unnested so each
  element occupies its own row (rows with an empty result are dropped).
  Ignored in vectorized mode, which always returns a list with one
  element per input index.

- safe:

  Logical. If `TRUE` (default), uses the safe algorithm, which correctly
  handles pentagons. If `FALSE`, uses the faster unsafe algorithm, which
  returns no cells when it hits a pentagon (so, with `nested = FALSE`,
  those rows are dropped).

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

## Details

These functions differ in how they traverse and select neighborhood
cells:

- **`ddbh3_grid_disk()`**: Returns all H3 cells within a grid distance
  `k` from the origin cell (inclusive of all rings from distance 0 up to
  `k`).

- **`ddbh3_grid_disk_distances()`**: Returns the same cells as
  `ddbh3_grid_disk()`, ordered by distance to the origin, plus a second
  column with the grid distance (0 to `k`) of each cell. With
  `nested = TRUE`, both columns are lists. In vectorized mode, it
  returns one list per input cell with `k + 1` elements: the cells at
  distance 0, 1, ..., `k`.

- **`ddbh3_grid_ring()`**: Returns only the exact hollow ring of H3
  cells located at the specific distance `k` from the origin cell,
  excluding all inner cells.

## Examples

``` r
library(duckh3)
library(dplyr)

ddbh3_default_conn(threads = 1)
points_tbl <- read.csv(system.file("extdata/example_pts.csv", package = "duckh3"))
points_tbl <- ddbh3_lonlat_to_h3(points_tbl, resolution = 6)

# Get grid disk (k = 1)
ddbh3_grid_disk(points_tbl, k = 1)
#> # A query:  ?? x 7
#> # Database: DuckDB 2.0.1 [unknown@Linux 7.0.0-1020-azure:R 4.6.2/:memory:]
#>        X    id   lat   lon category h3string        h3neighbors    
#>    <int> <int> <dbl> <dbl> <chr>    <chr>           <chr>          
#>  1     1     1 -43.1  16.2 B        86d02dcc7ffffff 86d02dcc7ffffff
#>  2     1     1 -43.1  16.2 B        86d02dcc7ffffff 86d02dcf7ffffff
#>  3     1     1 -43.1  16.2 B        86d02dcc7ffffff 86d02dcd7ffffff
#>  4     1     1 -43.1  16.2 B        86d02dcc7ffffff 86d02dcdfffffff
#>  5     1     1 -43.1  16.2 B        86d02dcc7ffffff 86d02dccfffffff
#>  6     1     1 -43.1  16.2 B        86d02dcc7ffffff 86d02dcefffffff
#>  7     1     1 -43.1  16.2 B        86d02dcc7ffffff 86d02dce7ffffff
#>  8     2     2  29.2  61.9 C        864221ac7ffffff 864221ac7ffffff
#>  9     2     2  29.2  61.9 C        864221ac7ffffff 864221af7ffffff
#> 10     2     2  29.2  61.9 C        864221ac7ffffff 864221ad7ffffff
#> # ℹ more rows

# Same cells, with their grid distance to the origin
ddbh3_grid_disk_distances(points_tbl, k = 1)
#> # A query:  ?? x 8
#> # Database: DuckDB 2.0.1 [unknown@Linux 7.0.0-1020-azure:R 4.6.2/:memory:]
#>        X    id   lat   lon category h3string        h3neighbors     h3distance
#>    <int> <int> <dbl> <dbl> <chr>    <chr>           <chr>                <int>
#>  1     1     1 -43.1  16.2 B        86d02dcc7ffffff 86d02dcc7ffffff          0
#>  2     1     1 -43.1  16.2 B        86d02dcc7ffffff 86d02dcf7ffffff          1
#>  3     1     1 -43.1  16.2 B        86d02dcc7ffffff 86d02dcd7ffffff          1
#>  4     1     1 -43.1  16.2 B        86d02dcc7ffffff 86d02dcdfffffff          1
#>  5     1     1 -43.1  16.2 B        86d02dcc7ffffff 86d02dccfffffff          1
#>  6     1     1 -43.1  16.2 B        86d02dcc7ffffff 86d02dcefffffff          1
#>  7     1     1 -43.1  16.2 B        86d02dcc7ffffff 86d02dce7ffffff          1
#>  8     2     2  29.2  61.9 C        864221ac7ffffff 864221ac7ffffff          0
#>  9     2     2  29.2  61.9 C        864221ac7ffffff 864221af7ffffff          1
#> 10     2     2  29.2  61.9 C        864221ac7ffffff 864221ad7ffffff          1
#> # ℹ more rows

# Vectorized mode: one list of cells per distance
ddbh3_grid_disk_distances("8928308280fffff", k = 1)
#> [[1]]
#> [[1]][[1]]
#> [1] "8928308280fffff"
#> 
#> [[1]][[2]]
#> [1] "8928308280bffff" "89283082873ffff" "89283082877ffff" "8928308283bffff"
#> [5] "89283082807ffff" "89283082803ffff"
#> 
#> 

# Only the cells at exactly k = 2 steps (hollow ring), nested
ddbh3_grid_ring(points_tbl, k = 2, nested = TRUE)
#> # A query:  ?? x 7
#> # Database: DuckDB 2.0.1 [unknown@Linux 7.0.0-1020-azure:R 4.6.2/:memory:]
#>        X    id    lat    lon category h3string        h3neighbors
#>    <int> <int>  <dbl>  <dbl> <chr>    <chr>           <list>     
#>  1     1     1 -43.1   16.2  B        86d02dcc7ffffff <chr [12]> 
#>  2     2     2  29.2   61.9  C        864221ac7ffffff <chr [12]> 
#>  3     3     3 -20.7   51.3  C        86a20e8f7ffffff <chr [12]> 
#>  4     4     4  50.9  -14.0  B        86181c6cfffffff <chr [12]> 
#>  5     5     5 -57.6    8.71 C        86e6cece7ffffff <chr [12]> 
#>  6     6     6 -56.2   21.5  B        86e69d237ffffff <chr [12]> 
#>  7     7     7 -33.7  -17.0  C        86c188077ffffff <chr [12]> 
#>  8     8     8 -32.7  -31.9  A        86c52b36fffffff <chr [12]> 
#>  9     9     9  -7.39  39.0  C        867b6b577ffffff <chr [12]> 
#> 10    10    10  10.0  -89.9  A        866d424afffffff <chr [12]> 
#> # ℹ more rows
```
