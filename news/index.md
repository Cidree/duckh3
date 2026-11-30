# Changelog

## duckh3 0.3.0

- New introductory vignette, “Getting started”
  ([`vignette("duckh3")`](https://cidree.github.io/duckh3/articles/duckh3.md)).
- Updated the `duckdb` dependency to v2.0.0 See
  <https://r.duckdb.org/news/index.html#duckdb-200>.

### BREAKING CHANGES

- `resolution` no longer defaults to `8`: it is now required in
  [`ddbh3_lonlat_to_h3()`](https://cidree.github.io/duckh3/reference/ddbh3_lonlat_to.md),
  [`ddbh3_lonlat_to_spatial()`](https://cidree.github.io/duckh3/reference/ddbh3_lonlat_to.md),
  [`ddbh3_get_parent()`](https://cidree.github.io/duckh3/reference/ddbh3_get_hierarchy.md),
  [`ddbh3_get_children()`](https://cidree.github.io/duckh3/reference/ddbh3_get_hierarchy.md),
  [`ddbh3_get_center_child()`](https://cidree.github.io/duckh3/reference/ddbh3_get_hierarchy.md),
  [`ddbh3_get_n_children()`](https://cidree.github.io/duckh3/reference/ddbh3_get_hierarchy.md)
  and
  [`ddbh3_get_child_pos()`](https://cidree.github.io/duckh3/reference/ddbh3_get_child_pos.md),
  as it already was in `ddbh3_points_to_*()`, `ddbh3_polygons_to_*()`
  and `ddbh3_lines_to_*()`. A fixed default is rarely right for relative
  operations (e.g. the parent at resolution 8 of a resolution 6 cell is
  `NA`) ([\#40](https://github.com/Cidree/duckh3/issues/40)).
- Consistent argument order: `containment` (and `buffer_scale`) now come
  right after `resolution` in
  [`ddbh3_polygons_to_spatial()`](https://cidree.github.io/duckh3/reference/ddbh3_geom_to.md)
  and
  [`ddbh3_lines_to_spatial()`](https://cidree.github.io/duckh3/reference/ddbh3_geom_to.md),
  as in
  [`ddbh3_polygons_to_h3()`](https://cidree.github.io/duckh3/reference/ddbh3_geom_to.md)
  and
  [`ddbh3_lines_to_h3()`](https://cidree.github.io/duckh3/reference/ddbh3_geom_to.md);
  and `nested` comes right after `new_column` in every function. Only
  calls that pass these arguments by position are affected
  ([\#40](https://github.com/Cidree/duckh3/issues/40)).
- In vectorized mode,
  [`ddbh3_h3_to_spatial()`](https://cidree.github.io/duckh3/reference/ddbh3_h3_to.md)
  and
  [`ddbh3_h3_to_points()`](https://cidree.github.io/duckh3/reference/ddbh3_h3_to.md)
  now follow `mode`: they return a `duckspatial_df`
  (`mode = "duckspatial"`, the default) or an `sf` (`mode = "sf"`), both
  with the indexes and their geometry in EPSG:4326. Before, they
  returned a `wk_wkb` vector without CRS
  ([\#37](https://github.com/Cidree/duckh3/issues/37)).

### BUG FIXES

- [`ddbh3_default_conn()`](https://cidree.github.io/duckh3/reference/ddbh3_default_conn.md)
  no longer reuses a default connection created by `duckspatial` with
  `bigint = "numeric"`, which silently rounded UBIGINT H3 indexes. It
  now warns and replaces it with an `integer64` connection.
- Column-name arguments (`new_column`, `h3`, `h3vertex`, `lon`, `lat`)
  and the geometry column name are now quoted as SQL identifiers, so
  names with spaces or quotes work and SQL expressions passed as column
  names are no longer executed.
- When the input already has a column named like `new_column`, the
  result now replaces that column. Before, the result was added as
  `<new_column>_1` and the original column kept its old values.
- Writing the result to the input table itself (`name` equal to the
  source table and `overwrite = TRUE`) no longer deletes the source
  table: the result is now built in a staging table and swapped in
  place.
- [`ddbh3_create_conn()`](https://cidree.github.io/duckh3/reference/ddbh3_create_conn.md)
  now registers the `ddbh3_*` macros, so they work inside
  [`dplyr::mutate()`](https://dplyr.tidyverse.org/reference/mutate.html)
  on user-created connections.
- `ddbh3_default_conn(create = FALSE)` no longer errors when no default
  connection exists.
- [`ddbh3_vertex_to_lon()`](https://cidree.github.io/duckh3/reference/ddbh3_vertex.md),
  [`ddbh3_vertex_to_lat()`](https://cidree.github.io/duckh3/reference/ddbh3_vertex.md)
  and
  [`ddbh3_is_vertex()`](https://cidree.github.io/duckh3/reference/ddbh3_is.md)
  no longer reject valid H3 vertexes in vectorized mode, and
  [`ddbh3_is_vertex()`](https://cidree.github.io/duckh3/reference/ddbh3_is.md)
  returns `FALSE` for invalid input instead of erroring.
- [`ddbh3_create_conn()`](https://cidree.github.io/duckh3/reference/ddbh3_create_conn.md)
  and
  [`ddbh3_default_conn()`](https://cidree.github.io/duckh3/reference/ddbh3_default_conn.md)
  set `geometry_always_xy = true`, which DuckDB \>= 2.0 requires before
  spheroid functions such as
  [`duckspatial::ddbs_area()`](https://cidree.github.io/duckspatial/reference/ddbs_measure_funs.html)
  can run on H3 geometries. This keeps the pre-2.0 axis convention that
  duckspatial’s measure functions are written for.
- [`ddbh3_child_pos_to_cell()`](https://cidree.github.io/duckh3/reference/ddbh3_child_pos_to_cell.md)
  no longer errors when the child position column is stored as a double
  (e.g. `data.frame(h3child_pos = 0)`).
- Writing to a schema-qualified table with `overwrite = TRUE`
  (e.g. `name = "my_schema.my_table"`) no longer moves the table to the
  `main` schema ([\#25](https://github.com/Cidree/duckh3/issues/25)).
- Functions no longer fail when they are called before
  [`ddbh3_default_conn()`](https://cidree.github.io/duckh3/reference/ddbh3_default_conn.md):
  the default connection is now set up with the h3 extension (and
  `bigint = "integer64"`) when needed, in vectorized and table modes
  ([\#26](https://github.com/Cidree/duckh3/issues/26)).
- [`ddbh3_get_base_cell_number()`](https://cidree.github.io/duckh3/reference/ddbh3_get_base_cell_number.md),
  [`ddbh3_grid_disk()`](https://cidree.github.io/duckh3/reference/ddbh3_grid_disk.md),
  [`ddbh3_grid_disk_distances()`](https://cidree.github.io/duckh3/reference/ddbh3_grid_disk.md),
  [`ddbh3_grid_ring()`](https://cidree.github.io/duckh3/reference/ddbh3_grid_disk.md),
  [`ddbh3_grid_path_cells()`](https://cidree.github.io/duckh3/reference/ddbh3_grid_path_cells.md)
  and
  [`ddbh3_grid_distance()`](https://cidree.github.io/duckh3/reference/ddbh3_grid_distance.md)
  now quote column names, so names with spaces or quotes work
  ([\#27](https://github.com/Cidree/duckh3/issues/27)).
- [`ddbh3_grid_disk_distances()`](https://cidree.github.io/duckh3/reference/ddbh3_grid_disk.md)
  now returns all the cells within distance `k` (it only returned the
  cells at distance 1), also in vectorized mode
  ([\#28](https://github.com/Cidree/duckh3/issues/28)).
- [`ddbh3_h3_to_spatial()`](https://cidree.github.io/duckh3/reference/ddbh3_h3_to.md)
  and
  [`ddbh3_h3_to_points()`](https://cidree.github.io/duckh3/reference/ddbh3_h3_to.md)
  now accept a
  [`bit64::integer64`](https://bit64.r-lib.org/reference/bit64-package.html)
  vector of cells in vectorized mode
  ([\#31](https://github.com/Cidree/duckh3/issues/31)).
- The hexagons created by
  [`ddbh3_h3_to_spatial()`](https://cidree.github.io/duckh3/reference/ddbh3_h3_to.md),
  [`ddbh3_lonlat_to_spatial()`](https://cidree.github.io/duckh3/reference/ddbh3_lonlat_to.md)
  and
  [`ddbh3_h3_to_points()`](https://cidree.github.io/duckh3/reference/ddbh3_h3_to.md)
  are always stored with the EPSG:4326 CRS. Before, a spatial input in
  another CRS gave its CRS to the new geometries when writing a table
  with `name` ([\#31](https://github.com/Cidree/duckh3/issues/31)).
- [`ddbh3_vertex_to_spatial()`](https://cidree.github.io/duckh3/reference/ddbh3_vertex.md)
  on a nested vertex column now builds the `MULTIPOINT` geometries in a
  single query. It now works with `name`, and with spatial inputs
  whatever their geometry column is called
  ([\#32](https://github.com/Cidree/duckh3/issues/32)).
- [`ddbh3_edge_to_spatial()`](https://cidree.github.io/duckh3/reference/ddbh3_edge.md)
  and
  [`ddbh3_vertex_to_spatial()`](https://cidree.github.io/duckh3/reference/ddbh3_vertex.md)
  now detect nested columns in table names and lazy tables
  ([\#32](https://github.com/Cidree/duckh3/issues/32)).
- [`ddbh3_grid_path_cells()`](https://cidree.github.io/duckh3/reference/ddbh3_grid_path_cells.md),
  [`ddbh3_grid_distance()`](https://cidree.github.io/duckh3/reference/ddbh3_grid_distance.md)
  and
  [`ddbh3_child_pos_to_cell()`](https://cidree.github.io/duckh3/reference/ddbh3_child_pos_to_cell.md)
  give an informative error when `x` is a vector (they need a table with
  two columns) instead of an obscure SQL error
  ([\#30](https://github.com/Cidree/duckh3/issues/30)).
- Better argument validation: `k` must be between 0 and 1500,
  `buffer_scale` must be a positive number, `h3_format` must be a single
  string, and inputs without a CRS give the “CRS must be EPSG:4326”
  error ([\#33](https://github.com/Cidree/duckh3/issues/33)).
- [`ddbh3_compact()`](https://cidree.github.io/duckh3/reference/ddbh3_compact.md)
  errors when `new_column` is one of the `by` columns
  ([\#33](https://github.com/Cidree/duckh3/issues/33)).
- [`ddbh3_default_conn()`](https://cidree.github.io/duckh3/reference/ddbh3_default_conn.md)
  now applies `threads` and `memory_limit_gb` to an existing default
  connection, instead of silently ignoring them
  ([\#33](https://github.com/Cidree/duckh3/issues/33)).
- Vectorized mode no longer warns about invalid elements when the input
  has `NA`s ([\#33](https://github.com/Cidree/duckh3/issues/33)).
- [`ddbh3_create_conn()`](https://cidree.github.io/duckh3/reference/ddbh3_create_conn.md)
  warns when `bigint` is not `"integer64"`, since H3 indexes stored as
  `UBIGINT` are then rounded
  ([\#33](https://github.com/Cidree/duckh3/issues/33)).
- `mode` is now validated: values other than `"duckspatial"` or `"sf"`
  give an error, instead of silently returning a `duckspatial_df`
  ([\#36](https://github.com/Cidree/duckh3/issues/36), reported upstream
  as Cidree/duckspatial#197).
- In vectorized mode, results that are `NA` for valid cells
  (e.g. [`ddbh3_get_parent()`](https://cidree.github.io/duckh3/reference/ddbh3_get_hierarchy.md)
  to a finer resolution) now warn that the other arguments may be
  incompatible with the input, instead of saying that `x` is invalid.
  Empty list results
  (e.g. [`ddbh3_get_children()`](https://cidree.github.io/duckh3/reference/ddbh3_get_hierarchy.md)
  to a coarser resolution) now warn too
  ([\#37](https://github.com/Cidree/duckh3/issues/37)).
- [`ddbh3_compact()`](https://cidree.github.io/duckh3/reference/ddbh3_compact.md)
  and
  [`ddbh3_uncompact()`](https://cidree.github.io/duckh3/reference/ddbh3_compact.md)
  return a zero-length vector for a zero-length input (they returned
  `NULL`), and validate and compute in a single query in vectorized mode
  ([\#37](https://github.com/Cidree/duckh3/issues/37)).
- `ddbh3_default_conn(bigint = ...)` warns that `bigint` is ignored,
  instead of failing with
  `formal argument "bigint" matched by multiple actual arguments`
  ([\#38](https://github.com/Cidree/duckh3/issues/38)).
- Vectorized mode accepts factors and all-`NA` logical vectors
  (e.g. `NA`), and other logical vectors give an informative error.
  Before, factors were taken as table names
  ([\#38](https://github.com/Cidree/duckh3/issues/38)).
- [`ddbh3_h3_to_vertexes()`](https://cidree.github.io/duckh3/reference/ddbh3_vertex.md)
  now works inside
  [`dplyr::mutate()`](https://dplyr.tidyverse.org/reference/mutate.html)
  ([\#39](https://github.com/Cidree/duckh3/issues/39)).

### DOCUMENTATION

- The examples no longer say that
  [`ddbh3_default_conn()`](https://cidree.github.io/duckh3/reference/ddbh3_default_conn.md)
  is mandatory: it is created when needed since
  [\#26](https://github.com/Cidree/duckh3/issues/26)
  ([\#42](https://github.com/Cidree/duckh3/issues/42)).
- Documented that `nested` is ignored in vectorized mode, that
  [`ddbh3_polygons_to_spatial()`](https://cidree.github.io/duckh3/reference/ddbh3_geom_to.md)
  and
  [`ddbh3_lines_to_spatial()`](https://cidree.github.io/duckh3/reference/ddbh3_geom_to.md)
  drop features without cells, that `resolution` must be compatible with
  the input cells in hierarchy functions, and that replacing a
  `bigint = "numeric"` default connection leaves the old one open
  ([\#42](https://github.com/Cidree/duckh3/issues/42)).

### ENHANCEMENTS

- Remove arrow lambda syntax for compatibility with DuckDB v2.0
  ([\#6](https://github.com/Cidree/duckh3/issues/6)).

- The `@returns` documentation now states that spatial outputs are
  returned as `sf` with `mode = "sf"`, that `*_to_spatial()` functions
  and
  [`ddbh3_h3_to_points()`](https://cidree.github.io/duckh3/reference/ddbh3_h3_to.md)
  always return spatial output, and that `mode` is ignored for
  non-spatial results
  ([\#10](https://github.com/Cidree/duckh3/issues/10)).

- Internal helpers now reuse those of `duckspatial` (e.g. identifier
  quoting with `sql_ident()`, table names with `sql_table()`, and
  extension checks), so both packages handle names and connections the
  same way. Two related problems were reported upstream:
  Cidree/duckspatial#195 (schema-qualified table names as input) and
  Cidree/duckspatial#196 (length-2 `name`).

- Vectorized mode is up to ~40x faster: input validation and evaluation
  now run in a single query, and the default connection is no longer
  re-initialised on every call. The h3 extension check is cached for the
  default connection.

- Faster polygon/line to H3 conversion: polyfill reads WKB instead of
  WKT, the geometry type is validated on the already-prepared input
  instead of preparing it twice, and the cell list is no longer
  de-duplicated twice.

- Internal clean-up: the input preparation shared by every function is
  now a single helper (`ddbh3_points_to_*()` use the templates too), and
  SQL string literals are always quoted with the `duckspatial` helper
  ([\#43](https://github.com/Cidree/duckh3/issues/43)).

### NEW FEATURES

- All functions gain a `mode` argument that can be set to “sf” or
  “duckspatial” to return the output in that format. Alternatively, the
  user can use
  [`duckspatial::ddbs_options()`](https://cidree.github.io/duckspatial/reference/ddbs_options.html)
  to set the mode globally.

- H3 directed edges:
  [`ddbh3_h3_to_edge()`](https://cidree.github.io/duckh3/reference/ddbh3_edge.md),
  [`ddbh3_h3_to_edges()`](https://cidree.github.io/duckh3/reference/ddbh3_edge.md),
  [`ddbh3_edge_to_origin()`](https://cidree.github.io/duckh3/reference/ddbh3_edge.md),
  [`ddbh3_edge_to_destination()`](https://cidree.github.io/duckh3/reference/ddbh3_edge.md),
  [`ddbh3_edge_to_h3()`](https://cidree.github.io/duckh3/reference/ddbh3_edge.md),
  [`ddbh3_reverse_edge()`](https://cidree.github.io/duckh3/reference/ddbh3_edge.md),
  [`ddbh3_get_edge_length()`](https://cidree.github.io/duckh3/reference/ddbh3_edge.md)
  and
  [`ddbh3_edge_to_spatial()`](https://cidree.github.io/duckh3/reference/ddbh3_edge.md)
  create directed edges from H3 cells and convert them to cells, lengths
  and lines. They also work inside
  [`dplyr::mutate()`](https://dplyr.tidyverse.org/reference/mutate.html)
  on lazy tables (except
  [`ddbh3_edge_to_spatial()`](https://cidree.github.io/duckh3/reference/ddbh3_edge.md)).

- [`ddbh3_compact()`](https://cidree.github.io/duckh3/reference/ddbh3_compact.md)
  and
  [`ddbh3_uncompact()`](https://cidree.github.io/duckh3/reference/ddbh3_compact.md):
  compact a set of H3 cells into the smallest set of cells covering the
  same area (optionally per group with `by`), and uncompact cells back
  to a single resolution.
  [`ddbh3_compact()`](https://cidree.github.io/duckh3/reference/ddbh3_compact.md)
  also works inside
  [`dplyr::summarise()`](https://dplyr.tidyverse.org/reference/summarise.html),
  and
  [`ddbh3_uncompact()`](https://cidree.github.io/duckh3/reference/ddbh3_compact.md)
  inside
  [`dplyr::mutate()`](https://dplyr.tidyverse.org/reference/mutate.html)
  on list columns.

- [`ddbh3_h3_to_local_ij()`](https://cidree.github.io/duckh3/reference/ddbh3_local_ij.md)
  and
  [`ddbh3_local_ij_to_h3()`](https://cidree.github.io/duckh3/reference/ddbh3_local_ij.md)
  convert H3 cells to local IJ coordinates relative to an origin cell,
  and back. They also work inside
  [`dplyr::mutate()`](https://dplyr.tidyverse.org/reference/mutate.html)
  on lazy tables.

- [`ddbh3_is_index()`](https://cidree.github.io/duckh3/reference/ddbh3_is.md)
  checks if an index is any valid H3 index (cell, directed edge or
  vertex), and
  [`ddbh3_digits_to_h3()`](https://cidree.github.io/duckh3/reference/ddbh3_digits_to_h3.md)
  builds H3 cells from a base cell and a list of digits. They also work
  inside
  [`dplyr::mutate()`](https://dplyr.tidyverse.org/reference/mutate.html)
  on lazy tables.

- H3 metrics:
  [`ddbh3_get_area()`](https://cidree.github.io/duckh3/reference/ddbh3_get_area.md)
  gets the area of H3 cells,
  [`ddbh3_great_circle_distance()`](https://cidree.github.io/duckh3/reference/ddbh3_great_circle_distance.md)
  gets the great circle distance between two points, and
  [`ddbh3_get_hexagon_area_avg()`](https://cidree.github.io/duckh3/reference/ddbh3_get_hexagon_avg.md)
  and
  [`ddbh3_get_hexagon_edge_length_avg()`](https://cidree.github.io/duckh3/reference/ddbh3_get_hexagon_avg.md)
  get the average hexagon area and edge length at one or more
  resolutions. They also work inside
  [`dplyr::mutate()`](https://dplyr.tidyverse.org/reference/mutate.html)
  on lazy tables.

- [`ddbh3_is_edge()`](https://cidree.github.io/duckh3/reference/ddbh3_is.md):
  check if an index is a valid H3 directed edge.

- [`ddbh3_is_neighbor()`](https://cidree.github.io/duckh3/reference/ddbh3_is_neighbor.md):
  check if two H3 cells are neighbors.

- [`ddbh3_grid_path_cells()`](https://cidree.github.io/duckh3/reference/ddbh3_grid_path_cells.md):
  find a grid path connecting two H3 cells.

- [`ddbh3_grid_distance()`](https://cidree.github.io/duckh3/reference/ddbh3_grid_distance.md):
  get the grid distance between two H3 cells.

- [`ddbh3_grid_disk()`](https://cidree.github.io/duckh3/reference/ddbh3_grid_disk.md),
  [`ddbh3_grid_disk_distances()`](https://cidree.github.io/duckh3/reference/ddbh3_grid_disk.md),
  [`ddbh3_grid_ring()`](https://cidree.github.io/duckh3/reference/ddbh3_grid_disk.md):
  get H3 grid neighborhoods (disks, rings, and distances).
  [`ddbh3_grid_disk_distances()`](https://cidree.github.io/duckh3/reference/ddbh3_grid_disk.md)
  returns the grid distance of each cell in a second column
  (`new_column = c("h3neighbors", "h3distance")`), and all three use the
  pentagon-safe algorithm by default (`safe = TRUE`).

- [`ddbh3_max_grid_disk_size()`](https://cidree.github.io/duckh3/reference/ddbh3_max_grid_disk_size.md):
  get the maximum grid disk size for a given distance k.

- [`ddbh3_child_pos_to_cell()`](https://cidree.github.io/duckh3/reference/ddbh3_child_pos_to_cell.md):
  get an H3 child cell from a parent and child position.

- [`ddbh3_get_base_cell_number()`](https://cidree.github.io/duckh3/reference/ddbh3_get_base_cell_number.md):
  get the base cell number of an H3 cell.

- The neighborhood functions,
  [`ddbh3_get_base_cell_number()`](https://cidree.github.io/duckh3/reference/ddbh3_get_base_cell_number.md)
  and
  [`ddbh3_child_pos_to_cell()`](https://cidree.github.io/duckh3/reference/ddbh3_child_pos_to_cell.md)
  also work inside
  [`dplyr::mutate()`](https://dplyr.tidyverse.org/reference/mutate.html)
  on lazy tables ([\#30](https://github.com/Cidree/duckh3/issues/30)).

- Documentation fixes: roxygen templates, aliases, examples and
  DESCRIPTION ([\#34](https://github.com/Cidree/duckh3/issues/34)).

## duckh3 0.2.0

CRAN release: 2026-10-11

### BUILD

- Requires DuckDB \>= 1.5.6

- Requires `duckspatial` \>= 1.3.0

### ENHANCEMENTS

- Functions in vectorized mode automatically parse to UBIGINT when the
  input is a numeric vector.

- Error message on wrong CRS is now displayed correctly
  ([\#3](https://github.com/Cidree/duckh3/issues/3)).

### NEW FEATURES

- New functions to convert polygon and linestring geometries to H3 cells
  ([\#2](https://github.com/Cidree/duckh3/issues/2)):
  - [`ddbh3_polygons_to_h3()`](https://cidree.github.io/duckh3/reference/ddbh3_geom_to.md)
    /
    [`ddbh3_lines_to_h3()`](https://cidree.github.io/duckh3/reference/ddbh3_geom_to.md)
    add a list column with the H3 cells intersecting each feature
    (string or `UBIGINT`).
  - [`ddbh3_polygons_to_spatial()`](https://cidree.github.io/duckh3/reference/ddbh3_geom_to.md)
    /
    [`ddbh3_lines_to_spatial()`](https://cidree.github.io/duckh3/reference/ddbh3_geom_to.md)
    return one row per intersecting cell, with geometry replaced by the
    cell hexagon boundary.
  - Polygons use DuckDB’s experimental polygon polyfill (`overlap`
    containment by default); lines are polyfilled via a
    buffer-then-exact-trim strategy since they have no native polyfill
    (`buffer_scale` argument).

## duckh3 0.1.0

CRAN release: 2026-04-24

Learn more about this release
[here](https://adrian-cidre.com/posts/016_duckh3/).

- Initial CRAN submission.
