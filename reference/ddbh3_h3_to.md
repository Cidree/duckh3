# Convert H3 string or UBIGINT indexes to other representations

Convert H3 cell indexes stored as strings or UBIGINT into other
representations (e.g. `lon`, `lat`, `spatial`)

## Usage

``` r
ddbh3_h3_to_lon(
  x,
  h3 = "h3string",
  new_column = "lon",
  conn = NULL,
  name = NULL,
  mode = NULL,
  overwrite = FALSE,
  quiet = FALSE
)

ddbh3_h3_to_lat(
  x,
  h3 = "h3string",
  new_column = "lat",
  conn = NULL,
  name = NULL,
  mode = NULL,
  overwrite = FALSE,
  quiet = FALSE
)

ddbh3_h3_to_spatial(
  x,
  h3 = "h3string",
  conn = NULL,
  name = NULL,
  mode = NULL,
  overwrite = FALSE,
  quiet = FALSE
)

ddbh3_strings_to_bigint(
  x,
  h3 = "h3string",
  new_column = "h3bigint",
  conn = NULL,
  name = NULL,
  mode = NULL,
  overwrite = FALSE,
  quiet = FALSE
)

ddbh3_bigint_to_strings(
  x,
  h3 = "h3bigint",
  new_column = "h3string",
  conn = NULL,
  name = NULL,
  mode = NULL,
  overwrite = FALSE,
  quiet = FALSE
)

ddbh3_h3_to_points(
  x,
  h3 = "h3string",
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
  `ddbh3_h3_to_points()` return a `duckspatial_df` (`"duckspatial"`) or
  an `sf` (`"sf"`) with the indexes and their geometry.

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
  `*_to_spatial()` and `ddbh3_h3_to_points()` do) and
  `mode = "duckspatial"` (default).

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
  The `*_to_spatial()` functions and `ddbh3_h3_to_points()` follow
  `mode` instead: a `duckspatial_df` (`mode = "duckspatial"`) or an `sf`
  (`mode = "sf"`), both with the indexes and their geometry in
  EPSG:4326, one row per element of `x`.

## Details

The six functions differ only in the output format:

- `ddbh3_h3_to_spatial()` converts H3 indexes to spatial hexagon
  polygons

- `ddbh3_h3_to_lon()` extracts the longitude of the H3 cell centroid

- `ddbh3_h3_to_lat()` extracts the latitude of the H3 cell centroid

- `ddbh3_strings_to_bigint()` converts H3 indexes to unsigned 64-bit
  integers (`UBIGINT`)

- `ddbh3_bigint_to_strings()` converts H3 indexes to strings (e.g.
  `"8928308280fffff"`)

- `ddbh3_h3_to_points()` converts H3 indexes to spatial points located
  at the centroid of the H3 cell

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

## Add H3 string column
points_tbl <- ddbh3_lonlat_to_h3(points_tbl, resolution = 6) |> 
  select(-lon, -lat)

## TO LON/LAT ------------

## Add longitude and latitude of the H3 string
points_coords_tbl <- points_tbl |> 
  ddbh3_h3_to_lat() |> 
  ddbh3_h3_to_lon()

## Add lon/lat with other names
points_coords_2_tbl <- points_tbl |> 
  ddbh3_h3_to_lat(new_column = "latitude") |> 
  ddbh3_h3_to_lon(new_column = "longitude")

## Add using mutate
points_tbl |> 
  mutate(
    lon = ddbh3_h3_to_lon(h3string),
    lat = ddbh3_h3_to_lat(h3string)
  )
#> # A query:  ?? x 6
#> # Database: DuckDB 2.0.1 [unknown@Linux 7.0.0-1020-azure:R 4.6.2/:memory:]
#>        X    id category h3string           lon    lat
#>    <int> <int> <chr>    <chr>            <dbl>  <dbl>
#>  1     1     1 B        86d02dcc7ffffff  16.2  -43.1 
#>  2     2     2 C        864221ac7ffffff  62.0   29.2 
#>  3     3     3 C        86a20e8f7ffffff  51.3  -20.7 
#>  4     4     4 B        86181c6cfffffff -14.1   50.9 
#>  5     5     5 C        86e6cece7ffffff   8.71 -57.6 
#>  6     6     6 B        86e69d237ffffff  21.5  -56.2 
#>  7     7     7 C        86c188077ffffff -17.0  -33.7 
#>  8     8     8 A        86c52b36fffffff -31.9  -32.7 
#>  9     9     9 C        867b6b577ffffff  39.0   -7.39
#> 10    10    10 A        866d424afffffff -89.9   10.0 
#> # ℹ more rows

## TO SPATIAL -----------------

## Convert h3 strings to spatial polygons
points_ddbs <- ddbh3_h3_to_spatial(points_tbl)

## Collect as sf
points_sf <- ddbs_collect(points_ddbs)

## FROM STRING TO UBIGINT -----

## Add ubigint, and remove strings
points_bigint_tbl <- ddbh3_strings_to_bigint(
  points_tbl, 
  new_column = "h3_integers"
) |> 
  select(-h3string)

## Add using mutate
points_tbl |> 
  mutate(h3int = ddbh3_strings_to_bigint(h3string))
#> # A query:  ?? x 5
#> # Database: DuckDB 2.0.1 [unknown@Linux 7.0.0-1020-azure:R 4.6.2/:memory:]
#>        X    id category h3string          h3int
#>    <int> <int> <chr>    <chr>           <int64>
#>  1     1     1 B        86d02dcc7ffffff    6e17
#>  2     2     2 C        864221ac7ffffff    6e17
#>  3     3     3 C        86a20e8f7ffffff    6e17
#>  4     4     4 B        86181c6cfffffff    6e17
#>  5     5     5 C        86e6cece7ffffff    6e17
#>  6     6     6 B        86e69d237ffffff    6e17
#>  7     7     7 C        86c188077ffffff    6e17
#>  8     8     8 A        86c52b36fffffff    6e17
#>  9     9     9 C        867b6b577ffffff    6e17
#> 10    10    10 A        866d424afffffff    6e17
#> # ℹ more rows

## FROM UBIGINT TO STRING -----

## Add column with strings
points_strings_tbl <- ddbh3_bigint_to_strings(
  points_bigint_tbl, 
  h3 = "h3_integers"
) 

## Add using mutate
points_bigint_tbl |> 
  mutate(h3string = ddbh3_bigint_to_strings(h3_integers))
#> # A query:  ?? x 5
#> # Database: DuckDB 2.0.1 [unknown@Linux 7.0.0-1020-azure:R 4.6.2/:memory:]
#>        X    id category h3_integers h3string       
#>    <int> <int> <chr>        <int64> <chr>          
#>  1     1     1 B               6e17 86d02dcc7ffffff
#>  2     2     2 C               6e17 864221ac7ffffff
#>  3     3     3 C               6e17 86a20e8f7ffffff
#>  4     4     4 B               6e17 86181c6cfffffff
#>  5     5     5 C               6e17 86e6cece7ffffff
#>  6     6     6 B               6e17 86e69d237ffffff
#>  7     7     7 C               6e17 86c188077ffffff
#>  8     8     8 A               6e17 86c52b36fffffff
#>  9     9     9 C               6e17 867b6b577ffffff
#> 10    10    10 A               6e17 866d424afffffff
#> # ℹ more rows
```
