# Get the resolution of H3 cell indexes

Get the resolution of H3 cell indexes stored as strings or unsigned
64-bit integers (`UBIGINT`) from an existing column.

## Usage

``` r
ddbh3_get_resolution(
  x,
  h3 = "h3string",
  new_column = "h3resolution",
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
library(duckspatial)
library(dplyr)

## Optional: set up the default connection (e.g. to limit the threads)
ddbh3_default_conn(threads = 1)

## Load example data
points_tbl <- read.csv(
  system.file("extdata/example_pts.csv", package = "duckh3")
)

## Add h3 strings
points_tbl <- ddbh3_lonlat_to_h3(points_tbl, resolution = 10)

## Convert to duckspatial_df
points_ddbs <- ddbs_as_points(points_tbl)
#> Warning: Could not auto-detect CRS for <tbl_duckdb_connection> object.
#> ℹ This typically occurs when reopening a persistent DuckDB database created
#>   without recoverable CRS metadata (for example, pre-1.5 files without
#>   duckspatial comments) or when the table/file has an unknown or missing CRS.
#> ℹ Use `as_duckspatial_df(x, crs = ...)` to set the CRS explicitly.

## Get resolution of the h3 strings
ddbh3_get_resolution(points_tbl)
#> # A query:  ?? x 7
#> # Database: DuckDB 2.0.1 [unknown@Linux 7.0.0-1020-azure:R 4.6.2/:memory:]
#>        X    id    lat    lon category h3string        h3resolution
#>    <int> <int>  <dbl>  <dbl> <chr>    <chr>                  <int>
#>  1     1     1 -43.1   16.2  B        8ad02dcc1947fff           10
#>  2     2     2  29.2   61.9  C        8a4221ac6507fff           10
#>  3     3     3 -20.7   51.3  C        8aa20e8f6997fff           10
#>  4     4     4  50.9  -14.0  B        8a181c6c824ffff           10
#>  5     5     5 -57.6    8.71 C        8ae6cece5d37fff           10
#>  6     6     6 -56.2   21.5  B        8ae69d233d17fff           10
#>  7     7     7 -33.7  -17.0  C        8ac188075167fff           10
#>  8     8     8 -32.7  -31.9  A        8ac52b36c52ffff           10
#>  9     9     9  -7.39  39.0  C        8a7b6b570027fff           10
#> 10    10    10  10.0  -89.9  A        8a6d424ae00ffff           10
#> # ℹ more rows
ddbh3_get_resolution(points_ddbs, new_column = "res")
#> # A duckspatial lazy spatial table
#> # ● CRS: EPSG:4326 
#> # ● Geometry column: geom 
#> # ● Geometry type: POINT 
#> # ● Bounding box: xmin: -97.934 ymin: -59.987 xmax: 94.802 ymax: 59.805 
#> # Data backed by DuckDB (dbplyr lazy evaluation)
#> # Use ddbs_collect() or st_as_sf() to materialize to sf
#> #
#> # A query:  ?? x 6
#> # Database: DuckDB 2.0.1 [unknown@Linux 7.0.0-1020-azure:R 4.6.2/:memory:]
#>        X    id category h3string          res geom                         
#>    <int> <int> <chr>    <chr>           <int> <wk_wkb>                     
#>  1     1     1 B        8ad02dcc1947fff    10 <POINT (16.19255 -43.06925)> 
#>  2     2     2 C        8a4221ac6507fff    10 <POINT (61.93297 29.18512)>  
#>  3     3     3 C        8aa20e8f6997fff    10 <POINT (51.25918 -20.68259)> 
#>  4     4     4 B        8a181c6c824ffff    10 <POINT (-14.04381 50.85681)> 
#>  5     5     5 C        8ae6cece5d37fff    10 <POINT (8.706529 -57.62037)> 
#>  6     6     6 B        8ae69d233d17fff    10 <POINT (21.49123 -56.21054)> 
#>  7     7     7 C        8ac188075167fff    10 <POINT (-17.00882 -33.70216)>
#>  8     8     8 A        8ac52b36c52ffff    10 <POINT (-31.87905 -32.71897)>
#>  9     9     9 C        8a7b6b570027fff    10 <POINT (39.03139 -7.388245)> 
#> 10    10    10 A        8a6d424ae00ffff    10 <POINT (-89.91508 10.01199)> 
#> # ℹ more rows

## Add using mutate
points_tbl |> 
  mutate(res = ddbh3_get_resolution(h3string))
#> # A query:  ?? x 7
#> # Database: DuckDB 2.0.1 [unknown@Linux 7.0.0-1020-azure:R 4.6.2/:memory:]
#>        X    id    lat    lon category h3string          res
#>    <int> <int>  <dbl>  <dbl> <chr>    <chr>           <int>
#>  1     1     1 -43.1   16.2  B        8ad02dcc1947fff    10
#>  2     2     2  29.2   61.9  C        8a4221ac6507fff    10
#>  3     3     3 -20.7   51.3  C        8aa20e8f6997fff    10
#>  4     4     4  50.9  -14.0  B        8a181c6c824ffff    10
#>  5     5     5 -57.6    8.71 C        8ae6cece5d37fff    10
#>  6     6     6 -56.2   21.5  B        8ae69d233d17fff    10
#>  7     7     7 -33.7  -17.0  C        8ac188075167fff    10
#>  8     8     8 -32.7  -31.9  A        8ac52b36c52ffff    10
#>  9     9     9  -7.39  39.0  C        8a7b6b570027fff    10
#> 10    10    10  10.0  -89.9  A        8a6d424ae00ffff    10
#> # ℹ more rows
```
