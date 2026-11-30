
# 0. Set up --------------------------------------------------------------

## skip tests on CRAN because they take too much time
skip_if(Sys.getenv("TEST_ONE") != "")
testthat::skip_on_cran()
testthat::skip_if_not_installed("duckdb")
testthat::skip_if_not_installed("duckspatial")

## create duckdb connection
conn_test <- duckh3::ddbh3_default_conn()

## Load example data
points_tbl <- read.csv(
  system.file("extdata/example_pts.csv", package = "duckh3")
)


# 1. ddbh3_create_conn() -----------------------------------------------------

testthat::describe("ddbh3_create_conn()", {

  testthat::it("registers the ddbh3 macros, so they work inside mutate()", {
    conn <- ddbh3_create_conn(threads = 1)
    on.exit(duckspatial::ddbs_stop_conn(conn), add = TRUE)

    ## Use the connection without passing through any ddbh3_* function first
    duckdb::dbWriteTable(conn, "cells", data.frame(h3 = "8928308280fffff"))
    res <- dplyr::tbl(conn, "cells") |>
      dplyr::mutate(res = ddbh3_get_resolution(h3)) |>
      dplyr::collect()

    expect_equal(res$res, 9)
  })

})


# 2. ddbh3_default_conn() ----------------------------------------------------

testthat::describe("ddbh3_default_conn()", {

  testthat::it("returns the existing connection when called again", {
    expect_identical(ddbh3_default_conn(), conn_test)
  })

  testthat::it("returns NULL without error when create = FALSE and no connection exists", {
    old <- options(duckspatial_conn = NULL)
    on.exit(options(old), add = TRUE)
    expect_null(ddbh3_default_conn(create = FALSE))
  })

})


# 3. check_installed_h3() ----------------------------------------------------

testthat::describe("check_installed_h3()", {

  testthat::it("passes on the default connection and on a new h3 connection", {
    expect_true(check_installed_h3(conn_test))
    conn <- ddbh3_create_conn(threads = 1)
    on.exit(duckspatial::ddbs_stop_conn(conn), add = TRUE)
    expect_true(check_installed_h3(conn))
  })

  testthat::it("loads h3 on a connection where it is installed but not loaded", {
    conn <- duckspatial::ddbs_create_conn(threads = 1)
    on.exit(duckspatial::ddbs_stop_conn(conn), add = TRUE)
    expect_true(check_installed_h3(conn))
    loaded <- DBI::dbGetQuery(
      conn, "SELECT loaded FROM duckdb_extensions() WHERE extension_name = 'h3'"
    )$loaded
    expect_true(loaded)
  })

})


# Regressions (review, Nov 2026) ------------------------------------------------

testthat::describe("default connection setup", {

  testthat::it("functions set up the default connection when there is none", {
    old_conn <- getOption("duckspatial_conn")
    options(duckspatial_conn = NULL)
    .ddbh3_env$h3_conn <- NULL
    on.exit({
      new_conn <- getOption("duckspatial_conn")
      if (!is.null(new_conn) && !identical(new_conn, old_conn)) {
        duckspatial::ddbs_stop_conn(new_conn)
      }
      options(duckspatial_conn = old_conn)
      .ddbh3_env$h3_conn <- old_conn
    }, add = TRUE)

    ## vectorized mode
    expect_type(ddbh3_h3_to_lat("8a1fb46622dffff"), "double")
    ## table mode, on a fresh session too
    options(duckspatial_conn = NULL)
    .ddbh3_env$h3_conn <- NULL
    res <- ddbh3_get_resolution(data.frame(h3string = "8a1fb46622dffff")) |>
      dplyr::collect()
    expect_equal(res$h3resolution, 10)
    expect_identical(getOption("duckspatial_conn")@bigint, "integer64")
  })

  testthat::it("applies threads to an existing default connection", {
    ddbh3_default_conn(threads = 2)
    on.exit(ddbh3_default_conn(threads = 1), add = TRUE)
    threads <- DBI::dbGetQuery(
      ddbh3_default_conn(), "SELECT current_setting('threads') AS t"
    )$t
    expect_equal(as.integer(threads), 2L)
  })

  testthat::it("warns about arguments that cannot be applied to an existing connection", {
    expect_warning(ddbh3_default_conn(dbdir = "memory"), "ignored")
  })

  testthat::it("ddbh3_create_conn() warns with bigint = 'numeric'", {
    expect_warning(
      conn <- ddbh3_create_conn(threads = 1, bigint = "numeric"),
      "integer64"
    )
    duckspatial::ddbs_stop_conn(conn)
  })

})


testthat::describe("writing tables with `name`", {

  testthat::it("overwriting a schema-qualified table keeps it in its schema", {
    conn <- reset_conn_alt()
    DBI::dbExecute(conn, "CREATE SCHEMA IF NOT EXISTS s1")
    on.exit(DBI::dbExecute(conn, "DROP SCHEMA IF EXISTS s1 CASCADE"), add = TRUE)

    ddbh3_lonlat_to_h3(data.frame(lon = 1, lat = 1), resolution = 8, conn = conn, name = "s1.pts", quiet = TRUE)
    ddbh3_lonlat_to_h3(
      data.frame(lon = 2, lat = 2), resolution = 8, conn = conn, name = "s1.pts",
      overwrite = TRUE, quiet = TRUE
    )
    schemas <- DBI::dbGetQuery(conn, "
      SELECT table_schema FROM information_schema.tables WHERE table_name = 'pts'
    ")$table_schema
    expect_equal(schemas, "s1")
    expect_equal(DBI::dbGetQuery(conn, "SELECT lon FROM s1.pts")$lon, 2)
  })

})


# Regressions (second review, Nov 2026) -------------------------------------------

testthat::describe("connection regressions (2)", {

  testthat::it("ddbh3_default_conn() ignores bigint with a warning", {
    expect_warning(conn <- ddbh3_default_conn(bigint = "numeric"), "integer64")
    expect_identical(conn@bigint, "integer64")
  })

})
