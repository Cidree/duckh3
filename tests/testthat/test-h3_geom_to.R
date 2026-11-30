# 0. Set up --------------------------------------------------------------

## skip tests on CRAN because they take too much time
skip_if(Sys.getenv("TEST_ONE") != "")
testthat::skip_on_cran()
testthat::skip_if_not_installed("duckdb")
testthat::skip_if_not_installed("duckspatial")
testthat::skip_if_not_installed("sf")

## create duckdb connection
conn_test <- duckh3::ddbh3_default_conn()

## Build a small polygon and a small line in EPSG:4326
poly_sf <- sf::st_as_sf(
  sf::st_sfc(
    sf::st_polygon(list(rbind(
      c(-0.5, -0.5), c(0.5, -0.5), c(0.5, 0.5), c(-0.5, 0.5), c(-0.5, -0.5)
    ))),
    crs = 4326
  )
)

line_sf <- sf::st_as_sf(
  sf::st_sfc(
    sf::st_linestring(rbind(c(-0.5, -0.5), c(0.5, 0.5))),
    crs = 4326
  )
)


# 1. polygons_to_h3() ------------------------------------------------------

## 1.1. Input data in different formats ----------

testthat::describe("ddbh3_polygons_to_h3() works in different formats", {

  ## FORMAT 1 - SF
  testthat::it("returns the correct data for sf", {
    res <- ddbh3_polygons_to_h3(poly_sf, resolution = 3)
    expect_s3_class(res, "duckspatial_df")
    res_col <- dplyr::collect(res)
    expect_in("h3string", colnames(res_col))
    expect_type(res_col$h3string, "list")
  })

  ## FORMAT 2 - DUCKSPATIAL_DF
  testthat::it("returns the correct data for duckspatial_df", {
    poly_ddbs <- duckspatial::as_duckspatial_df(poly_sf)
    res <- ddbh3_polygons_to_h3(poly_ddbs, resolution = 3)
    expect_s3_class(res, "duckspatial_df")
    res_col <- dplyr::collect(res)
    expect_in("h3string", colnames(res_col))
  })

  ## FORMAT 3 - TABLE IN DUCKDB
  testthat::it("returns the correct data for table", {
    conn_test2 <- reset_conn_alt()
    duckspatial::ddbs_write_table(conn_test2, poly_sf, "poly_pts")
    res <- ddbh3_polygons_to_h3("poly_pts", resolution = 3, conn = conn_test2)
    expect_s3_class(res, "duckspatial_df")
    res_col <- dplyr::collect(res)
    expect_in("h3string", colnames(res_col))
  })

  ## OUTPUT MODES
  testthat::it("returns different output formats (duckspatial_df, sf)", {
    output_ddbs <- ddbh3_polygons_to_h3(poly_sf, resolution = 3, mode = "duckspatial")
    output_sf   <- ddbh3_polygons_to_h3(poly_sf, resolution = 3, mode = "sf")
    expect_s3_class(output_ddbs, "duckspatial_df")
    expect_s3_class(output_sf, "sf")
    expect_equal(duckspatial::ddbs_collect(output_ddbs), output_sf, ignore_attr = "class")
    expect_s3_class(ddbh3_polygons_to_h3(duckspatial::as_duckspatial_df(poly_sf), resolution = 3, mode = "sf"), "sf")
  })

})

testthat::test_that("returns one row per input feature", {
  res <- ddbh3_polygons_to_h3(poly_sf, resolution = 3) |> dplyr::collect()
  expect_equal(nrow(res), nrow(poly_sf))
})

testthat::test_that("string format returns character list, bigint returns integer64 list", {
  res_string <- ddbh3_polygons_to_h3(poly_sf, resolution = 3, h3_format = "string") |>
    dplyr::collect()
  expect_type(res_string$h3string[[1]], "character")

  res_bigint <- ddbh3_polygons_to_h3(poly_sf, resolution = 3, h3_format = "bigint") |>
    dplyr::collect()
  expect_s3_class(res_bigint$h3string[[1]], "integer64")
})

testthat::test_that("finer resolution returns more cells", {
  res_fine <- ddbh3_polygons_to_h3(poly_sf, resolution = 5) |> dplyr::collect()
  res_coarse <- ddbh3_polygons_to_h3(poly_sf, resolution = 2) |> dplyr::collect()
  expect_gt(length(res_fine$h3string[[1]]), length(res_coarse$h3string[[1]]))
})

testthat::test_that("rejects non-EPSG:4326 input", {
  poly_3857 <- duckspatial::ddbs_transform(poly_sf, 3857)
  expect_error(ddbh3_polygons_to_h3(poly_3857, resolution = 3))
})

testthat::test_that("rejects non-polygon geometry", {
  expect_error(ddbh3_polygons_to_h3(line_sf, resolution = 3))
})


## 1.2. Arguments work ------------

testthat::describe("ddbh3_polygons_to_h3() arguments work", {

  ## ARGUMENT 1 - NEW_COLUMN
  testthat::it("new_column argument works", {
    res <- ddbh3_polygons_to_h3(poly_sf, resolution = 3, new_column = "cells")
    expect_true("cells" %in% colnames(res))
  })

  ## ARGUMENT 2 - CONTAINMENT
  testthat::it("containment argument works", {
    for (cont in c("overlap", "full", "center", "overlap_bbox")) {
      res <- ddbh3_polygons_to_h3(poly_sf, resolution = 3, containment = cont) |>
        dplyr::collect()
      expect_true(is.list(res$h3string))
    }
  })

  ## ARGUMENT 3 - DATABASE ARGUMENTS
  testthat::it("database arguments work", {
    conn_test2 <- reset_conn_alt()
    expect_message(ddbh3_polygons_to_h3(
      poly_sf,
      resolution = 3,
      conn = conn_test2,
      name = "poly_h3_tbl"
    ))
    expect_no_message(ddbh3_polygons_to_h3(
      poly_sf,
      resolution = 3,
      conn = conn_test2,
      name = "poly_h3_tbl2",
      quiet = TRUE
    ))
    expect_error(ddbh3_polygons_to_h3(
      poly_sf,
      resolution = 3,
      conn = conn_test2,
      name = "poly_h3_tbl"
    ))
    expect_true(ddbh3_polygons_to_h3(
      poly_sf,
      resolution = 3,
      conn = conn_test2,
      name = "poly_h3_tbl",
      overwrite = TRUE
    ))
  })

})


## 1.3. Errors on weird inputs -----------

describe("errors", {

  it("requires resolution to be an integer scalar", {
    expect_error(ddbh3_polygons_to_h3(poly_sf, resolution = NULL))
    expect_error(ddbh3_polygons_to_h3(poly_sf, resolution = "a"))
    expect_error(ddbh3_polygons_to_h3(poly_sf, resolution = 1.5))
  })

  it("requires resolution to be in the range 0-15", {
    expect_error(ddbh3_polygons_to_h3(poly_sf, resolution = -1))
    expect_error(ddbh3_polygons_to_h3(poly_sf, resolution = 16))
  })

  it("requires new_column argument as character", {
    expect_error(ddbh3_polygons_to_h3(poly_sf, resolution = 3, new_column = NULL))
    expect_error(ddbh3_polygons_to_h3(poly_sf, resolution = 3, new_column = 25))
  })

  it("requires h3_format to be a valid option", {
    expect_error(ddbh3_polygons_to_h3(poly_sf, resolution = 3, h3_format = "invalid"))
  })

  it("requires containment to be a valid option", {
    expect_error(ddbh3_polygons_to_h3(poly_sf, resolution = 3, containment = "invalid"))
  })

  it("validates x argument type", {
    expect_error(ddbh3_polygons_to_h3(x = 999, resolution = 3))
  })

  it("validates conn argument type", {
    expect_error(ddbh3_polygons_to_h3(poly_sf, resolution = 3, conn = 999))
  })

  it("validates overwrite argument type", {
    expect_error(ddbh3_polygons_to_h3(poly_sf, resolution = 3, overwrite = 999))
  })

  it("validates quiet argument type", {
    expect_error(ddbh3_polygons_to_h3(poly_sf, resolution = 3, quiet = 999))
  })

})


# 2. polygons_to_spatial() --------------------------------------------------

testthat::describe("ddbh3_polygons_to_spatial() works in different formats", {

  ## FORMAT 1 - SF
  testthat::it("returns the correct data for sf", {
    res <- ddbh3_polygons_to_spatial(poly_sf, resolution = 3)
    expect_s3_class(res, "duckspatial_df")
    expect_true(all(duckspatial::ddbs_geometry_type(res) == "POLYGON"))
  })

  ## FORMAT 2 - DUCKSPATIAL_DF
  testthat::it("returns the correct data for duckspatial_df", {
    res <- ddbh3_polygons_to_spatial(duckspatial::as_duckspatial_df(poly_sf), resolution = 3)
    expect_s3_class(res, "duckspatial_df")
  })

  ## FORMAT 3 - TABLE IN DUCKDB
  testthat::it("returns the correct data for table", {
    conn_test2 <- reset_conn_alt()
    duckspatial::ddbs_write_table(conn_test2, poly_sf, "geom_tbl")
    res <- ddbh3_polygons_to_spatial("geom_tbl", resolution = 3, conn = conn_test2)
    expect_s3_class(res, "duckspatial_df")
  })

  ## OUTPUT MODES
  testthat::it("returns different output formats (duckspatial_df, sf)", {
    output_ddbs <- ddbh3_polygons_to_spatial(poly_sf, resolution = 3, mode = "duckspatial")
    output_sf   <- ddbh3_polygons_to_spatial(poly_sf, resolution = 3, mode = "sf")
    expect_s3_class(output_ddbs, "duckspatial_df")
    expect_s3_class(output_sf, "sf")
    expect_equal(duckspatial::ddbs_collect(output_ddbs), output_sf, ignore_attr = "class")
    expect_s3_class(ddbh3_polygons_to_spatial(duckspatial::as_duckspatial_df(poly_sf), resolution = 3, mode = "sf"), "sf")
  })

})

testthat::test_that("returns one row per intersecting cell (POLYGON geometry)", {
  res <- ddbh3_polygons_to_spatial(poly_sf, resolution = 3) |> dplyr::collect()
  expect_true(nrow(res) >= 1)
  expect_s3_class(res$x, "sfc_POLYGON")
})

testthat::test_that("geometry column contains polygons", {
  res <- ddbh3_polygons_to_spatial(poly_sf, resolution = 3)
  expect_true(all(duckspatial::ddbs_geometry_type(res) == "POLYGON"))
})

testthat::test_that("finer resolution returns more rows", {
  res_fine <- ddbh3_polygons_to_spatial(poly_sf, resolution = 5) |> dplyr::collect()
  res_coarse <- ddbh3_polygons_to_spatial(poly_sf, resolution = 2) |> dplyr::collect()
  expect_gt(nrow(res_fine), nrow(res_coarse))
})

describe("errors", {

  it("requires resolution to be in the range 0-15", {
    expect_error(ddbh3_polygons_to_spatial(poly_sf, resolution = -1))
    expect_error(ddbh3_polygons_to_spatial(poly_sf, resolution = 16))
  })

  it("rejects non-polygon geometry", {
    expect_error(ddbh3_polygons_to_spatial(line_sf, resolution = 3))
  })

  it("validates x argument type", {
    expect_error(ddbh3_polygons_to_spatial(x = 999, resolution = 3))
  })

})


# 3. lines_to_h3() -----------------------------------------------------------

testthat::describe("ddbh3_lines_to_h3() works in different formats", {

  ## FORMAT 1 - SF
  testthat::it("returns the correct data for sf", {
    res <- ddbh3_lines_to_h3(line_sf, resolution = 3)
    expect_s3_class(res, "duckspatial_df")
    expect_type(dplyr::collect(res)$h3string, "list")
  })

  ## FORMAT 2 - DUCKSPATIAL_DF
  testthat::it("returns the correct data for duckspatial_df", {
    res <- ddbh3_lines_to_h3(duckspatial::as_duckspatial_df(line_sf), resolution = 3)
    expect_s3_class(res, "duckspatial_df")
  })

  ## FORMAT 3 - TABLE IN DUCKDB
  testthat::it("returns the correct data for table", {
    conn_test2 <- reset_conn_alt()
    duckspatial::ddbs_write_table(conn_test2, line_sf, "geom_tbl")
    res <- ddbh3_lines_to_h3("geom_tbl", resolution = 3, conn = conn_test2)
    expect_s3_class(res, "duckspatial_df")
  })

  ## OUTPUT MODES
  testthat::it("returns different output formats (duckspatial_df, sf)", {
    output_ddbs <- ddbh3_lines_to_h3(line_sf, resolution = 3, mode = "duckspatial")
    output_sf   <- ddbh3_lines_to_h3(line_sf, resolution = 3, mode = "sf")
    expect_s3_class(output_ddbs, "duckspatial_df")
    expect_s3_class(output_sf, "sf")
    expect_equal(duckspatial::ddbs_collect(output_ddbs), output_sf, ignore_attr = "class")
    expect_s3_class(ddbh3_lines_to_h3(duckspatial::as_duckspatial_df(line_sf), resolution = 3, mode = "sf"), "sf")
  })

})

testthat::test_that("returns one row per input feature", {
  res <- ddbh3_lines_to_h3(line_sf, resolution = 3) |> dplyr::collect()
  expect_equal(nrow(res), nrow(line_sf))
  expect_true(length(res$h3string[[1]]) >= 1)
})

testthat::test_that("string format returns character list, bigint returns integer64 list", {
  res_string <- ddbh3_lines_to_h3(line_sf, resolution = 3, h3_format = "string") |>
    dplyr::collect()
  expect_type(res_string$h3string[[1]], "character")

  res_bigint <- ddbh3_lines_to_h3(line_sf, resolution = 3, h3_format = "bigint") |>
    dplyr::collect()
  expect_s3_class(res_bigint$h3string[[1]], "integer64")
})

testthat::test_that("larger buffer_scale never loses cells found with the default", {
  res_default <- ddbh3_lines_to_h3(line_sf, resolution = 4) |> dplyr::collect()
  res_bigger  <- ddbh3_lines_to_h3(line_sf, resolution = 4, buffer_scale = 3) |> dplyr::collect()
  expect_true(all(res_default$h3string[[1]] %in% res_bigger$h3string[[1]]))
})

describe("errors", {

  it("requires resolution to be in the range 0-15", {
    expect_error(ddbh3_lines_to_h3(line_sf, resolution = -1))
    expect_error(ddbh3_lines_to_h3(line_sf, resolution = 16))
  })

  it("rejects non-line geometry", {
    expect_error(ddbh3_lines_to_h3(poly_sf, resolution = 3))
  })

  it("validates x argument type", {
    expect_error(ddbh3_lines_to_h3(x = 999, resolution = 3))
  })

})


# 4. lines_to_spatial() -------------------------------------------------------

testthat::describe("ddbh3_lines_to_spatial() works in different formats", {

  ## FORMAT 1 - SF
  testthat::it("returns the correct data for sf", {
    res <- ddbh3_lines_to_spatial(line_sf, resolution = 3)
    expect_s3_class(res, "duckspatial_df")
    expect_true(all(duckspatial::ddbs_geometry_type(res) == "POLYGON"))
  })

  ## FORMAT 2 - DUCKSPATIAL_DF
  testthat::it("returns the correct data for duckspatial_df", {
    res <- ddbh3_lines_to_spatial(duckspatial::as_duckspatial_df(line_sf), resolution = 3)
    expect_s3_class(res, "duckspatial_df")
  })

  ## FORMAT 3 - TABLE IN DUCKDB
  testthat::it("returns the correct data for table", {
    conn_test2 <- reset_conn_alt()
    duckspatial::ddbs_write_table(conn_test2, line_sf, "geom_tbl")
    res <- ddbh3_lines_to_spatial("geom_tbl", resolution = 3, conn = conn_test2)
    expect_s3_class(res, "duckspatial_df")
  })

  ## OUTPUT MODES
  testthat::it("returns different output formats (duckspatial_df, sf)", {
    output_ddbs <- ddbh3_lines_to_spatial(line_sf, resolution = 3, mode = "duckspatial")
    output_sf   <- ddbh3_lines_to_spatial(line_sf, resolution = 3, mode = "sf")
    expect_s3_class(output_ddbs, "duckspatial_df")
    expect_s3_class(output_sf, "sf")
    expect_equal(duckspatial::ddbs_collect(output_ddbs), output_sf, ignore_attr = "class")
    expect_s3_class(ddbh3_lines_to_spatial(duckspatial::as_duckspatial_df(line_sf), resolution = 3, mode = "sf"), "sf")
  })

})

testthat::test_that("returns one row per intersecting cell (LINESTRING geometry)", {
  res <- ddbh3_lines_to_spatial(line_sf, resolution = 3) |> dplyr::collect()
  expect_true(nrow(res) >= 1)
  expect_s3_class(res$x, "sfc_POLYGON")
})

testthat::test_that("every returned cell truly intersects the original line", {
  res <- ddbh3_lines_to_spatial(line_sf, resolution = 4)
  ## re-derive intersection with the source line; should keep every row
  intersects <- duckspatial::ddbs_intersects(res, line_sf) |> dplyr::collect()
  expect_equal(nrow(intersects), nrow(dplyr::collect(res)))
})

describe("errors", {

  it("requires resolution to be in the range 0-15", {
    expect_error(ddbh3_lines_to_spatial(line_sf, resolution = -1))
    expect_error(ddbh3_lines_to_spatial(line_sf, resolution = 16))
  })

  it("rejects non-line geometry", {
    expect_error(ddbh3_lines_to_spatial(poly_sf, resolution = 3))
  })

  it("validates x argument type", {
    expect_error(ddbh3_lines_to_spatial(x = 999, resolution = 3))
  })

})


## Column names are quoted as identifiers ----------

testthat::describe("geometry-to-H3 functions quote column names", {

  poly_sp <- sf::st_set_geometry(poly_sf, "my geom")
  line_sp <- sf::st_set_geometry(line_sf, "my geom")

  testthat::it("ddbh3_polygons_to_h3() works with a geometry column and new_column with spaces", {
    res <- ddbh3_polygons_to_h3(poly_sp, resolution = 5, new_column = "h3 cells") |> dplyr::collect()
    expected <- ddbh3_polygons_to_h3(poly_sf, resolution = 5) |> dplyr::pull(h3string)
    expect_identical(sort(res[["h3 cells"]][[1]]), sort(expected[[1]]))
  })

  testthat::it("ddbh3_lines_to_spatial() works with a geometry column with spaces", {
    res <- ddbh3_lines_to_spatial(line_sp, resolution = 5) |> dplyr::collect()
    expect_equal(nrow(res), nrow(dplyr::collect(ddbh3_lines_to_spatial(line_sf, resolution = 5))))
  })
})



# 5. Replacing an existing column ----------------------------------------

testthat::describe("ddbh3_polygons_to_h3() replaces an existing new_column", {

  testthat::it("overwrites the column instead of adding <name>_1", {
    poly_attr <- poly_sf
    poly_attr$h3string <- "old value"
    res <- sf::st_as_sf(ddbh3_polygons_to_h3(poly_attr, resolution = 3))
    expect_false("h3string_1" %in% names(res))
    expect_type(res$h3string, "list")
    expect_equal(
      sort(res$h3string[[1]]),
      sort(sf::st_as_sf(ddbh3_polygons_to_h3(poly_sf, resolution = 3))$h3string[[1]])
    )
  })
})            

# 6. Overwriting the source table ----------------------------------------

testthat::describe("polygon/line functions can overwrite their own source table", {

  testthat::it("ddbh3_polygons_to_h3() keeps one row per feature", {
    conn_src <- ddbh3_create_conn(threads = 1)
    duckspatial::ddbs_write_table(conn_src, poly_sf, "poly_tbl", quiet = TRUE)

    expect_true(ddbh3_polygons_to_h3(
      "poly_tbl", resolution = 3,
      conn = conn_src, name = "poly_tbl", overwrite = TRUE, quiet = TRUE
    ))
    expect_equal(
      as.integer(DBI::dbGetQuery(conn_src, "SELECT COUNT(*) AS n FROM poly_tbl")$n),
      nrow(poly_sf)
    )
    expect_true("h3string" %in% DBI::dbListFields(conn_src, "poly_tbl"))

    DBI::dbDisconnect(conn_src, shutdown = TRUE)
  })

  testthat::it("ddbh3_polygons_to_spatial() writes the cells into the source name", {
    conn_src <- ddbh3_create_conn(threads = 1)
    duckspatial::ddbs_write_table(conn_src, poly_sf, "poly_tbl", quiet = TRUE)
    n_cells <- length(
      sf::st_as_sf(ddbh3_polygons_to_h3(poly_sf, resolution = 3))$h3string[[1]]
    )

    expect_true(ddbh3_polygons_to_spatial(
      "poly_tbl", resolution = 3,
      conn = conn_src, name = "poly_tbl", overwrite = TRUE, quiet = TRUE
    ))
    expect_equal(
      as.integer(DBI::dbGetQuery(conn_src, "SELECT COUNT(*) AS n FROM poly_tbl")$n),
      n_cells
    )

    DBI::dbDisconnect(conn_src, shutdown = TRUE)
  })

})


# 7. Lambda syntax (DuckDB v2.0) ----------------------------------------------

## The string format must keep working when the deprecated single-arrow
## lambda syntax is disabled
testthat::describe("works with lambda_syntax = 'DISABLE_SINGLE_ARROW'", {

  conn_lambda <- reset_conn_alt()
  DBI::dbExecute(conn_lambda, "SET lambda_syntax = 'DISABLE_SINGLE_ARROW'")

  testthat::it("polygons_to_h3() works for sf and table inputs", {
    res <- ddbh3_polygons_to_h3(poly_sf, resolution = 3, conn = conn_lambda) |>
      dplyr::collect()
    expect_type(res$h3string[[1]], "character")

    duckspatial::ddbs_write_table(conn_lambda, poly_sf, "poly_lambda", quiet = TRUE)
    res <- ddbh3_polygons_to_h3("poly_lambda", resolution = 3, conn = conn_lambda) |>
      dplyr::collect()
    expect_type(res$h3string[[1]], "character")
  })

  testthat::it("polygons_to_h3() works when materializing a table", {
    expect_true(ddbh3_polygons_to_h3(
      poly_sf,
      resolution = 3,
      conn = conn_lambda,
      name = "poly_h3_lambda",
      quiet = TRUE
    ))
  })

  testthat::it("lines_to_h3() works", {
    res <- ddbh3_lines_to_h3(line_sf, resolution = 3, conn = conn_lambda) |>
      dplyr::collect()
    expect_type(res$h3string[[1]], "character")
  })

  DBI::dbExecute(conn_lambda, "RESET lambda_syntax")

})


# Geometry type validation ---------------------------------------------------

testthat::describe("geometry type is validated on the prepared input", {

  testthat::it("rejects the wrong geometry family with an informative error", {
    expect_error(ddbh3_polygons_to_h3(line_sf, resolution = 3), "Invalid geometry type")
    expect_error(ddbh3_polygons_to_spatial(line_sf, resolution = 3), "Invalid geometry type")
    expect_error(ddbh3_lines_to_h3(poly_sf, resolution = 3), "Invalid geometry type")
    expect_error(ddbh3_points_to_h3(poly_sf, resolution = 3), "Invalid geometry type")
  })

  testthat::it("accepts MULTI geometries", {
    multi_sf <- sf::st_cast(poly_sf, "MULTIPOLYGON")
    res <- dplyr::collect(ddbh3_polygons_to_h3(multi_sf, resolution = 3))
    expect_gt(length(res$h3string[[1]]), 0)
  })

})


# Regressions (review, Nov 2026) ------------------------------------------------

testthat::describe("geometry to H3 regressions", {

  testthat::it("validates buffer_scale", {
    expect_error(ddbh3_lines_to_h3(line_sf, 7, buffer_scale = "a"), "buffer_scale")
    expect_error(ddbh3_lines_to_spatial(line_sf, 7, buffer_scale = -1), "buffer_scale")
  })

  testthat::it("errors informatively on inputs without CRS", {
    poly_no_crs <- sf::st_set_crs(poly_sf, NA)
    expect_error(ddbh3_polygons_to_h3(poly_no_crs, 3), "EPSG:4326")
    expect_error(ddbh3_polygons_to_spatial(poly_no_crs, 3), "EPSG:4326")
  })

})


# Regressions (second review, Nov 2026) -------------------------------------------

testthat::describe("geometry to H3 regressions (2)", {

  pt <- sf::st_sf(
    id = 1, geometry = sf::st_sfc(sf::st_point(c(-3.7, 40.4)), crs = 4326)
  )
  poly <- sf::st_sf(
    id = 1, geometry = sf::st_sfc(sf::st_buffer(sf::st_point(c(-3.7, 40.4)), 0.01), crs = 4326)
  )

  testthat::it("invalid mode errors", {
    expect_error(ddbh3_points_to_h3(pt, 8, mode = "foo"), "mode")
    expect_error(ddbh3_points_to_spatial(pt, 8, mode = "foo"), "mode")
    expect_error(ddbh3_polygons_to_spatial(poly, 8, mode = "foo"), "mode")
    expect_error(ddbh3_polygons_to_h3(poly, 8, mode = "foo"), "mode")
  })

  testthat::it("containment is the third argument of *_to_spatial()", {
    full   <- ddbh3_polygons_to_spatial(poly, 8, "full", mode = "sf")
    center <- ddbh3_polygons_to_spatial(poly, 8, containment = "full", mode = "sf")
    expect_equal(nrow(full), nrow(center))
  })

  testthat::it("ddbh3_points_to_h3() rejects a NULL new_column", {
    expect_error(ddbh3_points_to_h3(pt, 8, new_column = NULL), "new_column")
  })

})
