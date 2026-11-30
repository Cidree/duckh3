# Convert spatial points to H3 cell representations

Convert spatial point geometries into H3 cell representations at a
specified resolution. Input must be an `duckspatial_df`, `sf`, or table
with point geometries

## Usage

``` r
ddbh3_points_to_spatial(
  x,
  resolution,
  conn = NULL,
  name = NULL,
  mode = NULL,
  overwrite = FALSE,
  quiet = FALSE
)

ddbh3_points_to_h3(
  x,
  resolution,
  new_column = "h3string",
  h3_format = "string",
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

- resolution:

  A number specifying the resolution level of the H3 cells (between 0
  and 15). For hierarchy functions it is relative to the input cells: it
  must be coarser than (for parents) or finer than (for children) the
  resolution of each cell, otherwise the result is `NA` (or empty).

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

- new_column:

  Name of the new column to create on the input data. If the input
  already has a column with this name, it is replaced by the result

- h3_format:

  Character. Output format for the H3 cell index. Either `"string"`
  (default) or `"bigint"`. Only used in `ddbh3_points_to_h3()`.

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

The two functions differ in the output format:

- `ddbh3_points_to_h3()` returns the H3 cell index containing each
  point, either as a string or `UBIGINT` depending on `h3_format`

- `ddbh3_points_to_spatial()` returns the H3 cell hexagon polygon
  containing each point as a spatial geometry

## Examples

``` r
## Load needed packages
library(duckh3)
library(duckspatial)

## Optional: set up the default connection (e.g. to limit the threads)
ddbh3_default_conn(threads = 1)

## Load example data
points_tbl <- read.csv(
  system.file("extdata/example_pts.csv", package = "duckh3")
)

## Convert to duckspatial_df
points_ddbs <- ddbs_as_points(points_tbl)

## TO H3 strings/ubigint ------------

## Add column with h3 strings at resolution 8
points_strings_ddbs <- ddbh3_points_to_h3(points_ddbs, 8)

## Add column with h3 ubigint at resolution 8
points_bigint_ddbs <- ddbh3_points_to_h3(
  points_ddbs, 
  resolution = 8,
  new_column = "h3bigint",
  h3_format = "bigint"
)

## TO SPATIAL -----------------

## Convert from POINTS to H3 POLYGONS of res 8
polygons_8_ddbs <- ddbh3_points_to_spatial(points_ddbs, 8)

## Collect as sf
polygons_8_sf <- ddbs_collect(polygons_8_ddbs)
```
