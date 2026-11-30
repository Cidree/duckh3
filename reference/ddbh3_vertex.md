# Convert H3 cell indexes to vertex representations

Convert H3 cell indexes stored as strings or unsigned 64-bit integers
(`UBIGINT`) to their vertex representations

## Usage

``` r
ddbh3_h3_to_vertex(
  x,
  n = 0,
  h3 = "h3string",
  new_column = "h3vertex",
  conn = NULL,
  name = NULL,
  mode = NULL,
  overwrite = FALSE,
  quiet = FALSE
)

ddbh3_vertex_to_lon(
  x,
  h3vertex = "h3vertex",
  new_column = "lon_vertex",
  conn = NULL,
  name = NULL,
  mode = NULL,
  overwrite = FALSE,
  quiet = FALSE
)

ddbh3_vertex_to_lat(
  x,
  h3vertex = "h3vertex",
  new_column = "lat_vertex",
  conn = NULL,
  name = NULL,
  mode = NULL,
  overwrite = FALSE,
  quiet = FALSE
)

ddbh3_h3_to_vertexes(
  x,
  h3 = "h3string",
  new_column = "h3vertex",
  nested = FALSE,
  conn = NULL,
  name = NULL,
  mode = NULL,
  overwrite = FALSE,
  quiet = FALSE
)

ddbh3_vertex_to_spatial(
  x,
  h3vertex = "h3vertex",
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

- n:

  Integer. Vertex number to retrieve. Must be in the range 0–5 for
  hexagons and 0–4 for pentagons. Only used in `ddbh3_h3_to_vertex()`.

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

- h3vertex:

  Name of the column containing H3 vertex strings. Defaults to
  `"h3vertex"`

- nested:

  Logical. If `TRUE`, the result is returned as a list column (one row
  per input row). If `FALSE` (default), the list is unnested so each
  element occupies its own row (rows with an empty result are dropped).
  Ignored in vectorized mode, which always returns a list with one
  element per input index.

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

The functions cover the full vertex workflow:

- `ddbh3_h3_to_vertex()` returns a single vertex of an H3 cell,
  identified by its vertex number `n` (0–5 for hexagons, 0–4 for
  pentagons), as an H3 vertex string

- `ddbh3_h3_to_vertexes()` returns all vertices of an H3 cell as H3
  vertex strings — either nested (one row per cell) or unnested (one row
  per vertex) depending on `nested`

- `ddbh3_vertex_to_lat()` returns the latitude of an H3 vertex string

- `ddbh3_vertex_to_lon()` returns the longitude of an H3 vertex string

- `ddbh3_vertex_to_spatial()` converts H3 vertex strings to spatial
  point geometries. If the input column is nested, vertices are
  automatically unnested and aggregated into a `MULTIPOINT` geometry per
  cell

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
points_tbl <- ddbh3_lonlat_to_h3(points_tbl, resolution = 8)

## TO VERTEX ---------------

## Add second vertex
vertex_2_tbl <- ddbh3_h3_to_vertex(points_tbl, n = 2)

## Add all vertexes (unnested)
vertexes_tbl <- ddbh3_h3_to_vertexes(points_tbl)

## Add all vertexes (nested)
vertexes_nested_tbl <- ddbh3_h3_to_vertexes(points_tbl, nested = TRUE)

## Add some vertexes with mutate
points_tbl |> 
  mutate(
    v1 = ddbh3_h3_to_vertex(h3string, 1),
    v3 = ddbh3_h3_to_vertex(h3string, 3)
  )
#> # A query:  ?? x 8
#> # Database: DuckDB 2.0.1 [unknown@Linux 7.0.0-1020-azure:R 4.6.2/:memory:]
#>        X    id    lat    lon category h3string        v1               v3       
#>    <int> <int>  <dbl>  <dbl> <chr>    <chr>           <chr>            <chr>    
#>  1     1     1 -43.1   16.2  B        88d02dcc19fffff 218d02dcc19fffff 258d02dc…
#>  2     2     2  29.2   61.9  C        884221ac65fffff 2184221ac65fffff 2384221a…
#>  3     3     3 -20.7   51.3  C        88a20e8f69fffff 238a20e8a97fffff 258a20e8…
#>  4     4     4  50.9  -14.0  B        88181c6c95fffff 238181c6c83fffff 238181c6…
#>  5     5     5 -57.6    8.71 C        88e6cece5dfffff 258e6cece43fffff 218e6cec…
#>  6     6     6 -56.2   21.5  B        88e69d233dfffff 258e69d2323fffff 218e69d2…
#>  7     7     7 -33.7  -17.0  C        88c1880751fffff 218c1880751fffff 238c1880…
#>  8     8     8 -32.7  -31.9  A        88c52b36c5fffff 238c52b3613fffff 238c52b3…
#>  9     9     9  -7.39  39.0  C        887b6b5701fffff 2187b6b5701fffff 2387b6b5…
#> 10    10    10  10.0  -89.9  A        886d424ae1fffff 2186d424ae1fffff 2386d424…
#> # ℹ more rows

## VERTEX TO LON/LAT ------

## Add coords
coords_vertex_tbl <- vertex_2_tbl |> 
  ddbh3_vertex_to_lon(new_column = "lon_v2") |> 
  ddbh3_vertex_to_lat(new_column = "lat_v2")

## Add coords in mutate
vertex_2_tbl |> 
  mutate(
    lon_v2 = ddbh3_vertex_to_lon(h3vertex),
    lat_v2 = ddbh3_vertex_to_lat(h3vertex)
  )
#> # A query:  ?? x 9
#> # Database: DuckDB 2.0.1 [unknown@Linux 7.0.0-1020-azure:R 4.6.2/:memory:]
#>        X    id    lat    lon category h3string        h3vertex     lon_v2 lat_v2
#>    <int> <int>  <dbl>  <dbl> <chr>    <chr>           <chr>         <dbl>  <dbl>
#>  1     1     1 -43.1   16.2  B        88d02dcc19fffff 208d02dcc11…  16.2  -43.1 
#>  2     2     2  29.2   61.9  C        884221ac65fffff 2284221ac65…  61.9   29.2 
#>  3     3     3 -20.7   51.3  C        88a20e8f69fffff 208a20e8f61…  51.3  -20.7 
#>  4     4     4  50.9  -14.0  B        88181c6c95fffff 228181c6c95… -14.0   50.9 
#>  5     5     5 -57.6    8.71 C        88e6cece5dfffff 248e6cece43…   8.70 -57.6 
#>  6     6     6 -56.2   21.5  B        88e69d233dfffff 248e69d2323…  21.5  -56.2 
#>  7     7     7 -33.7  -17.0  C        88c1880751fffff 228c1880751… -17.0  -33.7 
#>  8     8     8 -32.7  -31.9  A        88c52b36c5fffff 228c52b36c5… -31.9  -32.7 
#>  9     9     9  -7.39  39.0  C        887b6b5701fffff 2287b6b5701…  39.0   -7.38
#> 10    10    10  10.0  -89.9  A        886d424ae1fffff 2286d424ae1… -89.9   10.0 
#> # ℹ more rows

## VERTEX TO SPATIAL ------

## Convert unnested vertexes (returns POINTS)
ddbh3_h3_to_vertexes(points_tbl) |> 
  ddbh3_vertex_to_spatial()
#> # A duckspatial lazy spatial table
#> # ● CRS: EPSG:4326 
#> # ● Geometry column: geometry 
#> # ● Geometry type: POINT 
#> # ● Bounding box: xmin: -97.944 ymin: -59.99 xmax: 94.807 ymax: 59.812 
#> # Data backed by DuckDB (dbplyr lazy evaluation)
#> # Use ddbs_collect() or st_as_sf() to materialize to sf
#> #
#> # A query:  ?? x 8
#> # Database: DuckDB 2.0.1 [unknown@Linux 7.0.0-1020-azure:R 4.6.2/:memory:]
#>        X    id   lat   lon category h3string        h3vertex         geometry   
#>    <int> <int> <dbl> <dbl> <chr>    <chr>           <chr>            <wk_wkb>   
#>  1     1     1 -43.1  16.2 B        88d02dcc19fffff 208d02dcc19fffff <POINT (16…
#>  2     1     1 -43.1  16.2 B        88d02dcc19fffff 218d02dcc19fffff <POINT (16…
#>  3     1     1 -43.1  16.2 B        88d02dcc19fffff 208d02dcc11fffff <POINT (16…
#>  4     1     1 -43.1  16.2 B        88d02dcc19fffff 258d02dcc11fffff <POINT (16…
#>  5     1     1 -43.1  16.2 B        88d02dcc19fffff 248d02dcc19fffff <POINT (16…
#>  6     1     1 -43.1  16.2 B        88d02dcc19fffff 258d02dcc19fffff <POINT (16…
#>  7     2     2  29.2  61.9 C        884221ac65fffff 2084221ac65fffff <POINT (61…
#>  8     2     2  29.2  61.9 C        884221ac65fffff 2184221ac65fffff <POINT (61…
#>  9     2     2  29.2  61.9 C        884221ac65fffff 2284221ac65fffff <POINT (61…
#> 10     2     2  29.2  61.9 C        884221ac65fffff 2384221ac65fffff <POINT (61…
#> # ℹ more rows


## Convert nested vertexes (returns MULTIPOINTS)
ddbh3_h3_to_vertexes(points_tbl, nested = TRUE) |> 
  ddbh3_vertex_to_spatial()
#> # A duckspatial lazy spatial table
#> # ● CRS: EPSG:4326 
#> # ● Geometry column: geometry 
#> # ● Geometry type: MULTIPOINT 
#> # ● Bounding box: xmin: -97.944 ymin: -59.99 xmax: 94.807 ymax: 59.812 
#> # Data backed by DuckDB (dbplyr lazy evaluation)
#> # Use ddbs_collect() or st_as_sf() to materialize to sf
#> #
#> # A query:  ?? x 8
#> # Database: DuckDB 2.0.1 [unknown@Linux 7.0.0-1020-azure:R 4.6.2/:memory:]
#>        X    id    lat    lon category h3string        h3vertex  geometry        
#>    <int> <int>  <dbl>  <dbl> <chr>    <chr>           <list>    <wk_wkb>        
#>  1     1     1 -43.1   16.2  B        88d02dcc19fffff <chr [6]> <MULTIPOINT ((1…
#>  2     2     2  29.2   61.9  C        884221ac65fffff <chr [6]> <MULTIPOINT ((6…
#>  3     3     3 -20.7   51.3  C        88a20e8f69fffff <chr [6]> <MULTIPOINT ((5…
#>  4     4     4  50.9  -14.0  B        88181c6c95fffff <chr [6]> <MULTIPOINT ((-…
#>  5     5     5 -57.6    8.71 C        88e6cece5dfffff <chr [6]> <MULTIPOINT ((8…
#>  6     6     6 -56.2   21.5  B        88e69d233dfffff <chr [6]> <MULTIPOINT ((2…
#>  7     7     7 -33.7  -17.0  C        88c1880751fffff <chr [6]> <MULTIPOINT ((-…
#>  8     8     8 -32.7  -31.9  A        88c52b36c5fffff <chr [6]> <MULTIPOINT ((-…
#>  9     9     9  -7.39  39.0  C        887b6b5701fffff <chr [6]> <MULTIPOINT ((3…
#> 10    10    10  10.0  -89.9  A        886d424ae1fffff <chr [6]> <MULTIPOINT ((-…
#> # ℹ more rows
```
