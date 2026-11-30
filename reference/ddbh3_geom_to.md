# Convert polygon or linestring geometries to H3 cell representations

Convert polygon or linestring geometries into the H3 cells that
intersect them, at a specified resolution. Input must be a
`duckspatial_df`, `sf`, or table with POLYGON/MULTIPOLYGON or
LINESTRING/MULTILINESTRING geometries

## Usage

``` r
ddbh3_polygons_to_spatial(
  x,
  resolution,
  containment = "overlap",
  conn = NULL,
  name = NULL,
  mode = NULL,
  overwrite = FALSE,
  quiet = FALSE
)

ddbh3_lines_to_spatial(
  x,
  resolution,
  containment = "overlap",
  buffer_scale = 1,
  conn = NULL,
  name = NULL,
  mode = NULL,
  overwrite = FALSE,
  quiet = FALSE
)

ddbh3_polygons_to_h3(
  x,
  resolution,
  new_column = "h3string",
  h3_format = "string",
  containment = "overlap",
  conn = NULL,
  name = NULL,
  mode = NULL,
  overwrite = FALSE,
  quiet = FALSE
)

ddbh3_lines_to_h3(
  x,
  resolution,
  new_column = "h3string",
  h3_format = "string",
  containment = "overlap",
  buffer_scale = 1,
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

- containment:

  Character. Polyfill containment mode: `"overlap"` (default), `"full"`,
  `"center"`, or `"overlap_bbox"`. See the DuckDB H3 extension
  documentation for details on each mode.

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

- buffer_scale:

  Numeric. Line-buffer size as a multiple of one cell footprint (default
  `1`). Only used in `ddbh3_lines_to_h3()` and
  `ddbh3_lines_to_spatial()`, since a line has zero width and therefore
  no native polyfill: candidate cells are found by buffering the line,
  and the result is trimmed back to the exact intersecting set. Larger
  values are safer (slower) but never change correctness.

- new_column:

  Name of the new column to create on the input data. If the input
  already has a column with this name, it is replaced by the result

- h3_format:

  Character. Output format for the H3 cell indexes stored in
  `new_column`. Either `"string"` (default) or `"bigint"`. Only used in
  `ddbh3_polygons_to_h3()` and `ddbh3_lines_to_h3()`.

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

The four functions differ in the input geometry family and output
format:

- `ddbh3_polygons_to_h3()` / `ddbh3_lines_to_h3()` add a list column
  with the H3 cells intersecting each feature, as strings or `UBIGINT`

- `ddbh3_polygons_to_spatial()` / `ddbh3_lines_to_spatial()` return one
  row per (feature, intersecting cell), with the geometry replaced by
  the H3 cell hexagon boundary. Features without any cell (e.g. a
  polygon smaller than a cell with `containment = "center"`, or an empty
  geometry) are dropped, while `*_to_h3()` keeps them with `NULL` in
  `new_column`

Polygons are polyfilled directly with DuckDB's experimental polygon
polyfill using the `overlap` containment mode by default, so boundary
cells are included. Lines have no native polyfill: a buffer is built
around the line (sized from one cell's footprint in degrees, so it stays
latitude-correct), the buffer is polyfilled, and the candidate cells are
trimmed back to the exact intersecting set with `ST_Intersects` against
the original line. For lines, `containment` is therefore applied to the
buffer, not to the line itself: `"full"` or `"center"` only keep cells
fully inside, or centred in, the buffer, and still intersecting the
line.

## Examples

``` r
# \donttest{
## Load needed packages
library(duckh3)
library(duckspatial)
library(sf)
#> Linking to GEOS 3.14.1, GDAL 3.12.2, PROJ 9.7.1; sf_use_s2() is TRUE

## Optional: set up the default connection (e.g. to limit the threads)
ddbh3_default_conn(threads = 1)

## Build a small polygon and a small line in EPSG:4326
poly_sf <- st_as_sf(
  st_sfc(
    st_polygon(list(rbind(
      c(-0.5, -0.5), c(0.5, -0.5), c(0.5, 0.5), c(-0.5, 0.5), c(-0.5, -0.5)
    ))),
    crs = 4326
  )
)

line_sf <- st_as_sf(
  st_sfc(
    st_linestring(rbind(c(-0.5, -0.5), c(0.5, 0.5))),
    crs = 4326
  )
)

## POLYGONS TO H3 -------------

## Add a list column with the intersecting h3 strings
poly_h3_tbl <- ddbh3_polygons_to_h3(poly_sf, resolution = 4)

## POLYGONS TO SPATIAL --------

## One row per intersecting cell, geometry = cell hexagon
poly_cells_ddbs <- ddbh3_polygons_to_spatial(poly_sf, resolution = 4)

## LINES TO H3 ----------------

line_h3_tbl <- ddbh3_lines_to_h3(line_sf, resolution = 4)

## LINES TO SPATIAL -----------

line_cells_ddbs <- ddbh3_lines_to_spatial(line_sf, resolution = 4)
# }
```
