# Get the icosahedron faces of H3 cell indexes

Get the icosahedron faces intersected by H3 cell indexes stored as
strings or unsigned 64-bit integers (`UBIGINT`). Each H3 cell maps onto
one or more of the 20 faces of the underlying icosahedron used to
construct the H3 grid.

## Usage

``` r
ddbh3_get_icosahedron_faces(
  x,
  h3 = "h3string",
  new_column = "h3faces",
  nested = FALSE,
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

- h3:

  The name of a column in `x` containing the H3 strings or H3 unsigned
  64-bit integers (`UBIGINT`)

- new_column:

  Name of the new column to create on the input data. If the input
  already has a column with this name, it is replaced by the result

- nested:

  Logical. If `TRUE`, the result is returned as a list column (one row
  per input row). If `FALSE` (default), the list is unnested so each
  element occupies its own row (rows with an empty result are dropped).
  Ignored in vectorized mode, which always returns a list with one
  element per input index.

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
library(dplyr)

## Optional: set up the default connection (e.g. to limit the threads)
ddbh3_default_conn(threads = 1)

## Load example data
points_tbl <- read.csv(
  system.file("extdata/example_pts.csv", package = "duckh3")
)

## Add H3 string column
points_tbl <- ddbh3_lonlat_to_h3(points_tbl, resolution = 6)

## Get faces (unnested)
faces_tbl <- ddbh3_get_icosahedron_faces(points_tbl)

## Get faces (nested)
faces_nested_tbl <- ddbh3_get_icosahedron_faces(points_tbl, nested = TRUE)

## Add using mutate (nested)
points_tbl |> 
  mutate(faces = ddbh3_get_icosahedron_faces(h3string))
#> # A query:  ?? x 7
#> # Database: DuckDB 2.0.1 [unknown@Linux 7.0.0-1020-azure:R 4.6.2/:memory:]
#>        X    id    lat    lon category h3string        faces    
#>    <int> <int>  <dbl>  <dbl> <chr>    <chr>           <list>   
#>  1     1     1 -43.1   16.2  B        86d02dcc7ffffff <int [1]>
#>  2     2     2  29.2   61.9  C        864221ac7ffffff <int [1]>
#>  3     3     3 -20.7   51.3  C        86a20e8f7ffffff <int [1]>
#>  4     4     4  50.9  -14.0  B        86181c6cfffffff <int [1]>
#>  5     5     5 -57.6    8.71 C        86e6cece7ffffff <int [1]>
#>  6     6     6 -56.2   21.5  B        86e69d237ffffff <int [1]>
#>  7     7     7 -33.7  -17.0  C        86c188077ffffff <int [1]>
#>  8     8     8 -32.7  -31.9  A        86c52b36fffffff <int [1]>
#>  9     9     9  -7.39  39.0  C        867b6b577ffffff <int [1]>
#> 10    10    10  10.0  -89.9  A        866d424afffffff <int [1]>
#> # ℹ more rows

## Add using mutate (unnested)
points_tbl |> 
  mutate(faces = ddbh3_get_icosahedron_faces(h3string)) |> 
  mutate(faces_unnested = unnest(faces))
#> # A query:  ?? x 8
#> # Database: DuckDB 2.0.1 [unknown@Linux 7.0.0-1020-azure:R 4.6.2/:memory:]
#>        X    id    lat    lon category h3string        faces     faces_unnested
#>    <int> <int>  <dbl>  <dbl> <chr>    <chr>           <list>             <int>
#>  1     1     1 -43.1   16.2  B        86d02dcc7ffffff <int [1]>             13
#>  2     2     2  29.2   61.9  C        864221ac7ffffff <int [1]>              0
#>  3     3     3 -20.7   51.3  C        86a20e8f7ffffff <int [1]>             14
#>  4     4     4  50.9  -14.0  B        86181c6cfffffff <int [1]>              3
#>  5     5     5 -57.6    8.71 C        86e6cece7ffffff <int [1]>             18
#>  6     6     6 -56.2   21.5  B        86e69d237ffffff <int [1]>             18
#>  7     7     7 -33.7  -17.0  C        86c188077ffffff <int [1]>             13
#>  8     8     8 -32.7  -31.9  A        86c52b36fffffff <int [1]>             13
#>  9     9     9  -7.39  39.0  C        867b6b577ffffff <int [1]>              9
#> 10    10    10  10.0  -89.9  A        866d424afffffff <int [1]>             12
#> # ℹ more rows
```
