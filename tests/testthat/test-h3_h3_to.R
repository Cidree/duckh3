

# 0. Set up --------------------------------------------------------------

## skip tests on CRAN because they take too much time
skip_if(Sys.getenv("TEST_ONE") != "")
testthat::skip_on_cran()
testthat::skip_if_not_installed("duckdb")
testthat::skip_if_not_installed("duckspatial")

## create duckdb connection
conn_test <- duckh3::ddbh3_default_conn()

## Load example data
test_data <- read.csv(
  system.file("extdata/example_pts.csv", package = "duckh3")
) |>
  ddbh3_lonlat_to_h3(resolution = 10)

## Original point coordinates, to compare with the cell centres
points_lonlat <- dplyr::collect(test_data)[, c("lon", "lat")]


# 1. h3_to_lon() ---------------------------------------------------------

## 1.1. Input data in different formats ----------

testthat::describe("ddbh3_h3_to_lon() works in different formats", {

  ## FORMAT 1 - TBL_DUCKDB_CONNECTION
  testthat::it("returns the correct data for tbl_duckdb_connection", {
    ## Check class
    res <- ddbh3_h3_to_lon(test_data)
    expect_s3_class(res, "tbl_duckdb_connection")
    ## Check resolution is the same as created
    res_col <- dplyr::collect(res)
    expect_equal(res_col$lon, points_lonlat$lon, tolerance = 0.0001)
  })

  ## FORMAT 2 - DATA.FRAME
  testthat::it("returns the correct data for data.frame", {
    ## Check class
    test_data_df <- dplyr::collect(test_data)
    res <- ddbh3_h3_to_lon(test_data_df)
    expect_s3_class(res, "tbl_duckdb_connection")
    ## Check resolution is the same as created
    res_col <- dplyr::collect(res)
    expect_equal(res_col$lon, points_lonlat$lon, tolerance = 0.0001)
  })


  ## FORMAT 3 - SF
  testthat::it("returns the correct data for sf", {
    ## Convert to sf
    test_data_sf <- test_data |> 
      dplyr::collect() |> 
      sf::st_as_sf(
        coords = c("lon", "lat"), 
        crs = 4326,
        remove = FALSE
      )
    ## Check class
    res <- ddbh3_h3_to_lon(test_data_sf)
    expect_s3_class(res, "duckspatial_df")
    ## Check resolution is the same as created
    res_col <- duckspatial::ddbs_collect(res)
    expect_equal(res_col$lon, points_lonlat$lon, tolerance = 0.0001)
  })


  ## FORMAT 4 - DUCKSPATIAL_DF
  testthat::it("returns the correct data for duckspatial_df", {
    ## Convert to duckspatial_df
    test_data_ddbs <- test_data |> 
      duckspatial::ddbs_as_points(coords = c("lon", "lat"), crs = 4326, remove = FALSE)
    ## Check class
    res <- ddbh3_h3_to_lon(test_data_ddbs)
    expect_s3_class(res, "duckspatial_df")
    ## Check resolution is the same as created
    res_col <- duckspatial::ddbs_collect(res)
    expect_equal(res_col$lon, points_lonlat$lon, tolerance = 0.0001)
  })


  ## FORMAT 5 - TABLE IN DUCKDB
  testthat::it("returns the correct resolution for table", {
    ## Create connection
    conn_test <- reset_conn_alt()
    ## Convert to duckspatial_df
    test_data_sf <- test_data |> 
      dplyr::collect() |> 
      sf::st_as_sf(
        coords = c("lon", "lat"), 
        crs = 4326,
        remove = FALSE
      )
    ## Store table in connection
    duckspatial::ddbs_write_table(conn_test, test_data_sf, "sf_pts")
    ## Apply operation
    res <- ddbh3_h3_to_lon("sf_pts", conn = conn_test)
    ## Check
    expect_s3_class(res, "duckspatial_df")
    ## Check resolution is the same as created
    res_col <-duckspatial::ddbs_collect(res)
    expect_equal(res_col$lon, points_lonlat$lon, tolerance = 0.0001)
  })

  ## OUTPUT MODES
  testthat::it("returns different output formats (duckspatial_df, sf)", {
    ## Same data in other formats
    test_data_df   <- dplyr::collect(test_data)
    test_data_sf   <- sf::st_as_sf(test_data_df, coords = c("lon", "lat"), crs = 4326, remove = FALSE)
    test_data_ddbs <- duckspatial::as_duckspatial_df(test_data_sf)
    ## Non-spatial input: always lazy, mode is ignored
    expect_s3_class(ddbh3_h3_to_lon(test_data_df, mode = "sf"), "tbl_duckdb_connection")
    ## Spatial input
    output_ddbs <- ddbh3_h3_to_lon(test_data_sf, mode = "duckspatial")
    output_sf   <- ddbh3_h3_to_lon(test_data_sf, mode = "sf")
    expect_s3_class(output_ddbs, "duckspatial_df")
    expect_s3_class(output_sf, "sf")
    expect_equal(duckspatial::ddbs_collect(output_ddbs), output_sf, ignore_attr = "class")
    expect_s3_class(ddbh3_h3_to_lon(test_data_ddbs, mode = "sf"), "sf")
  })

})


## 1.2. Arguments work ------------

testthat::describe("ddbh3_h3_to_lon() arguments work", {
  
  ## ARGUMENT 1 - H3
  testthat::it("h3 argument works", {
    ## Rename h3string column
    test_data_mod <- test_data |> 
      dplyr::rename(h3 = h3string)
    ## Apply operation with new h3 column name
    res <- ddbh3_h3_to_lon(test_data_mod, h3 = "h3")
    ## Checks
    expect_false("lon_1" %in% colnames(res))
    res_col <- dplyr::collect(res)
    expect_equal(res_col$lon, points_lonlat$lon, tolerance = 0.0001)
  })

  ## ARGUMENT 2 - NEW_COLUMN
  testthat::it("new_column argument works", {
    res <- ddbh3_h3_to_lon(test_data, new_column = "res")
    expect_true("res" %in% colnames(res))
    res_col <- dplyr::collect(res)
    expect_equal(res_col$lon, res_col$res, tolerance = 0.0001)
  })

  ## ARGUMENT 3 - DATABASE ARGUMENTS
  testthat::it("database arguments work", {
    ## Create connection
    conn_test <- reset_conn_alt()
    ## Apply operation with connection
    expect_message(ddbh3_h3_to_lon(
      dplyr::collect(test_data), 
      new_column = "res",
      conn = conn_test, 
      name = "test_data_tbl"
    ))
    ## Apply operation with connection
    expect_no_message(ddbh3_h3_to_lon(
      dplyr::collect(test_data), 
      new_column = "res",
      conn = conn_test, 
      name = "test_data_tbl2",
      quiet = TRUE
    ))
    ## Doesn't overwrite existing table
    expect_error(ddbh3_h3_to_lon(
      dplyr::collect(test_data), 
      new_column = "res",
      conn = conn_test, 
      name = "test_data_tbl"
    ))
    ## Overwrites existing table when overwrite = TRUE
    expect_true(ddbh3_h3_to_lon(
      dplyr::collect(test_data), 
      new_column = "res",
      conn = conn_test, 
      name = "test_data_tbl",
      overwrite = TRUE
    ))

  })
  
})

## 1.3. Errors on weird inputs -----------


describe("errors", {

  ## Get h3strings
  conn_test <- reset_conn_alt()
  duckdb::dbWriteTable(conn_test, "test_data_tbl", dplyr::collect(test_data))
    
  ## Tests
  it("requires h3 argument as character", {
    expect_error(ddbh3_h3_to_lon(test_data, h3 = NULL))
    expect_error(ddbh3_h3_to_lon(test_data, h3 = TRUE))
    expect_error(ddbh3_h3_to_lon(test_data, h3 = 2))
  })

  it("requires new_column argument as character", {
    expect_error(ddbh3_h3_to_lon(test_data, new_column = NULL))
    expect_error(ddbh3_h3_to_lon(test_data, new_column = FALSE))
    expect_error(ddbh3_h3_to_lon(test_data, new_column = 25))
  })
  
  it("requires connection when using table names", {
    expect_error(
      ddbh3_h3_to_lon("test_data_tbl", conn = NULL),
      "If `x` is a table, `conn` cannot be NULL"
    )
  })
  
  it("validates x argument type", {
    expect_error(ddbh3_h3_to_lon(x = 999))
  })
  
  it("validates conn argument type", {
    expect_error(ddbh3_h3_to_lon(test_data, conn = 999))
  })
  
  it("validates overwrite argument type", {
    expect_error(ddbh3_h3_to_lon(test_data, overwrite = 999))
  })
  
  it("validates quiet argument type", {
    expect_error(ddbh3_h3_to_lon(test_data, quiet = 999))
  })
  
  it("validates table name exists", {
    expect_error(ddbh3_h3_to_lon(x = "999", conn = conn_test))
  })
  
  it("requires name to be single character string", {
    expect_error(ddbh3_h3_to_lon(test_data, conn = conn_test, name = c('banana', 'banana')))
  })
})
  


# 2. h3_to_lat() ---------------------------------------------------------

## 2.1. Input data in different formats ----------

testthat::describe("ddbh3_h3_to_lat() works in different formats", {

  ## FORMAT 1 - TBL_DUCKDB_CONNECTION
  testthat::it("returns the correct data for tbl_duckdb_connection", {
    ## Check class
    res <- ddbh3_h3_to_lat(test_data)
    expect_s3_class(res, "tbl_duckdb_connection")
    ## Check resolution is the same as created
    res_col <- dplyr::collect(res)
    expect_equal(res_col$lat, points_lonlat$lat, tolerance = 0.0001)
  })

  ## FORMAT 2 - DATA.FRAME
  testthat::it("returns the correct data for data.frame", {
    ## Check class
    test_data_df <- dplyr::collect(test_data)
    res <- ddbh3_h3_to_lat(test_data_df)
    expect_s3_class(res, "tbl_duckdb_connection")
    ## Check resolution is the same as created
    res_col <- dplyr::collect(res)
    expect_equal(res_col$lat, points_lonlat$lat, tolerance = 0.0001)
  })


  ## FORMAT 3 - SF
  testthat::it("returns the correct data for sf", {
    ## Convert to sf
    test_data_sf <- test_data |> 
      dplyr::collect() |> 
      sf::st_as_sf(
        coords = c("lon", "lat"), 
        crs = 4326,
        remove = FALSE
      )
    ## Check class
    res <- ddbh3_h3_to_lat(test_data_sf)
    expect_s3_class(res, "duckspatial_df")
    ## Check resolution is the same as created
    res_col <- duckspatial::ddbs_collect(res)
    expect_equal(res_col$lat, points_lonlat$lat, tolerance = 0.0001)
  })


  ## FORMAT 4 - DUCKSPATIAL_DF
  testthat::it("returns the correct data for duckspatial_df", {
    ## Convert to duckspatial_df
    test_data_ddbs <- test_data |> 
      dplyr::collect() |> 
      duckspatial::ddbs_as_points(coords = c("lon", "lat"), crs = 4326, remove = FALSE)
    ## Check class
    res <- ddbh3_h3_to_lat(test_data_ddbs)
    expect_s3_class(res, "duckspatial_df")
    ## Check resolution is the same as created
    res_col <- duckspatial::ddbs_collect(res)
    expect_equal(res_col$lat, points_lonlat$lat, tolerance = 0.0001)
  })


  ## FORMAT 5 - TABLE IN DUCKDB
  testthat::it("returns the correct resolution for table", {
    ## Create connection
    conn_test <- reset_conn_alt()
    ## Convert to duckspatial_df
    test_data_sf <- test_data |> 
      dplyr::collect() |> 
      sf::st_as_sf(
        coords = c("lon", "lat"), 
        crs = 4326,
        remove = FALSE
      )
    ## Store table in connection
    duckspatial::ddbs_write_table(conn_test, test_data_sf, "sf_pts")
    ## Apply operation
    res <- ddbh3_h3_to_lat("sf_pts", conn = conn_test)
    ## Check
    expect_s3_class(res, "duckspatial_df")
    ## Check resolution is the same as created
    res_col <-duckspatial::ddbs_collect(res)
    expect_equal(res_col$lat, points_lonlat$lat, tolerance = 0.0001)
  })

  ## OUTPUT MODES
  testthat::it("returns different output formats (duckspatial_df, sf)", {
    ## Same data in other formats
    test_data_df   <- dplyr::collect(test_data)
    test_data_sf   <- sf::st_as_sf(test_data_df, coords = c("lon", "lat"), crs = 4326, remove = FALSE)
    test_data_ddbs <- duckspatial::as_duckspatial_df(test_data_sf)
    ## Non-spatial input: always lazy, mode is ignored
    expect_s3_class(ddbh3_h3_to_lat(test_data_df, mode = "sf"), "tbl_duckdb_connection")
    ## Spatial input
    output_ddbs <- ddbh3_h3_to_lat(test_data_sf, mode = "duckspatial")
    output_sf   <- ddbh3_h3_to_lat(test_data_sf, mode = "sf")
    expect_s3_class(output_ddbs, "duckspatial_df")
    expect_s3_class(output_sf, "sf")
    expect_equal(duckspatial::ddbs_collect(output_ddbs), output_sf, ignore_attr = "class")
    expect_s3_class(ddbh3_h3_to_lat(test_data_ddbs, mode = "sf"), "sf")
  })

})


## 2.2. Arguments work ------------

testthat::describe("ddbh3_h3_to_lat() arguments work", {
  
  ## ARGUMENT 1 - H3
  testthat::it("h3 argument works", {
    ## Rename h3string column
    test_data_mod <- test_data |> 
      dplyr::rename(h3 = h3string)
    ## Apply operation with new h3 column name
    res <- ddbh3_h3_to_lat(test_data_mod, h3 = "h3")
    ## Checks
    expect_false("lat_1" %in% colnames(res))
    res_col <- dplyr::collect(res)
    expect_equal(res_col$lat, points_lonlat$lat, tolerance = 0.0001)
  })

  ## ARGUMENT 2 - NEW_COLUMN
  testthat::it("new_column argument works", {
    res <- ddbh3_h3_to_lat(test_data, new_column = "res")
    expect_true("res" %in% colnames(res))
    res_col <- dplyr::collect(res)
    expect_equal(res_col$lat, res_col$res, tolerance = 0.0001)
  })

  ## ARGUMENT 3 - DATABASE ARGUMENTS
  testthat::it("database arguments work", {
    ## Create connection
    conn_test <- reset_conn_alt()
    ## Apply operation with connection
    expect_message(ddbh3_h3_to_lat(
      dplyr::collect(test_data), 
      new_column = "res",
      conn = conn_test, 
      name = "test_data_tbl"
    ))
    ## Apply operation with connection
    expect_no_message(ddbh3_h3_to_lat(
      dplyr::collect(test_data), 
      new_column = "res",
      conn = conn_test, 
      name = "test_data_tbl2",
      quiet = TRUE
    ))
    ## Doesn't overwrite existing table
    expect_error(ddbh3_h3_to_lat(
      dplyr::collect(test_data), 
      new_column = "res",
      conn = conn_test, 
      name = "test_data_tbl"
    ))
    ## Overwrites existing table when overwrite = TRUE
    expect_true(ddbh3_h3_to_lat(
      dplyr::collect(test_data), 
      new_column = "res",
      conn = conn_test, 
      name = "test_data_tbl",
      overwrite = TRUE
    ))

  })
  
})

## 2.3. Errors on weird inputs -----------


describe("errors", {

  ## Get h3strings
  conn_test <- reset_conn_alt()
  duckdb::dbWriteTable(conn_test, "test_data_tbl", dplyr::collect(test_data))
    
  ## Tests
  it("requires h3 argument as character", {
    expect_error(ddbh3_h3_to_lat(test_data, h3 = NULL))
    expect_error(ddbh3_h3_to_lat(test_data, h3 = TRUE))
    expect_error(ddbh3_h3_to_lat(test_data, h3 = 2))
  })

  it("requires new_column argument as character", {
    expect_error(ddbh3_h3_to_lat(test_data, new_column = NULL))
    expect_error(ddbh3_h3_to_lat(test_data, new_column = FALSE))
    expect_error(ddbh3_h3_to_lat(test_data, new_column = 25))
  })
  
  it("requires connection when using table names", {
    expect_error(
      ddbh3_h3_to_lat("test_data_tbl", conn = NULL)
    )
  })
  
  it("validates x argument type", {
    expect_error(ddbh3_h3_to_lat(x = 999))
  })
  
  it("validates conn argument type", {
    expect_error(ddbh3_h3_to_lat(test_data, conn = 999))
  })
  
  it("validates overwrite argument type", {
    expect_error(ddbh3_h3_to_lat(test_data, overwrite = 999))
  })
  
  it("validates quiet argument type", {
    expect_error(ddbh3_h3_to_lat(test_data, quiet = 999))
  })
  
  it("validates table name exists", {
    expect_error(ddbh3_h3_to_lat(x = "999", conn = conn_test))
  })
  
  it("requires name to be single character string", {
    expect_error(ddbh3_h3_to_lat(test_data, conn = conn_test, name = c('banana', 'banana')))
  })
})



# 3. h3_to_bigint --------------------------------------------------------

## 3.1. Input data in different formats ----------

testthat::describe("ddbh3_strings_to_bigint() works in different formats", {

  ## FORMAT 1 - TBL_DUCKDB_CONNECTION
  testthat::it("returns the correct data for tbl_duckdb_connection", {
    ## Check class
    res <- ddbh3_strings_to_bigint(test_data)
    expect_s3_class(res, "tbl_duckdb_connection")
    ## Check data type
    res_col <- dplyr::collect(res)
    expect_s3_class(res_col$h3bigint, "integer64")
  })

  ## FORMAT 2 - DATA.FRAME
  testthat::it("returns the correct data for data.frame", {
    ## Check class
    test_data_df <- dplyr::collect(test_data)
    res <- ddbh3_strings_to_bigint(test_data_df)
    expect_s3_class(res, "tbl_duckdb_connection")
    ## Check data type
    res_col <- dplyr::collect(res)
    expect_s3_class(res_col$h3bigint, "integer64")
  })


  ## FORMAT 3 - SF
  testthat::it("returns the correct data for sf", {
    ## Convert to sf
    test_data_sf <- test_data |> 
      dplyr::collect() |> 
      sf::st_as_sf(
        coords = c("lon", "lat"), 
        crs = 4326,
        remove = FALSE
      )
    ## Check class
    res <- ddbh3_strings_to_bigint(test_data_sf)
    expect_s3_class(res, "duckspatial_df")
    ## Check data type
    res_col <- duckspatial::ddbs_collect(res)
    expect_s3_class(res_col$h3bigint, "integer64")
  })


  ## FORMAT 4 - DUCKSPATIAL_DF
  testthat::it("returns the correct data for duckspatial_df", {
    ## Convert to duckspatial_df
    test_data_ddbs <- test_data |> 
      dplyr::collect() |> 
      duckspatial::ddbs_as_points(coords = c("lon", "lat"), crs = 4326)
    ## Check class
    res <- ddbh3_strings_to_bigint(test_data_ddbs)
    expect_s3_class(res, "duckspatial_df")
    ## Check data type
    res_col <- duckspatial::ddbs_collect(res)
    expect_s3_class(res_col$h3bigint, "integer64")
  })


  ## FORMAT 5 - TABLE IN DUCKDB
  testthat::it("returns the correct resolution for table", {
    ## Create connection
    conn_test <- reset_conn_alt()
    ## Convert to duckspatial_df
    test_data_sf <- test_data |> 
      dplyr::collect() |> 
      sf::st_as_sf(
        coords = c("lon", "lat"), 
        crs = 4326,
        remove = FALSE
      )
    ## Store table in connection
    duckspatial::ddbs_write_table(conn_test, test_data_sf, "sf_pts")
    ## Apply operation
    res <- ddbh3_strings_to_bigint("sf_pts", conn = conn_test)
    ## Check
    expect_s3_class(res, "duckspatial_df")
    ## Check data type
    res_col <-duckspatial::ddbs_collect(res)
    expect_s3_class(res_col$h3bigint, "integer64")
  })

  ## OUTPUT MODES
  testthat::it("returns different output formats (duckspatial_df, sf)", {
    ## Same data in other formats
    test_data_df   <- dplyr::collect(test_data)
    test_data_sf   <- sf::st_as_sf(test_data_df, coords = c("lon", "lat"), crs = 4326, remove = FALSE)
    test_data_ddbs <- duckspatial::as_duckspatial_df(test_data_sf)
    ## Non-spatial input: always lazy, mode is ignored
    expect_s3_class(ddbh3_strings_to_bigint(test_data_df, mode = "sf"), "tbl_duckdb_connection")
    ## Spatial input
    output_ddbs <- ddbh3_strings_to_bigint(test_data_sf, mode = "duckspatial")
    output_sf   <- ddbh3_strings_to_bigint(test_data_sf, mode = "sf")
    expect_s3_class(output_ddbs, "duckspatial_df")
    expect_s3_class(output_sf, "sf")
    expect_equal(duckspatial::ddbs_collect(output_ddbs), output_sf, ignore_attr = "class")
    expect_s3_class(ddbh3_strings_to_bigint(test_data_ddbs, mode = "sf"), "sf")
  })

})


## 2.2. Arguments work ------------

testthat::describe("ddbh3_strings_to_bigint() arguments work", {
  
  ## ARGUMENT 1 - H3
  testthat::it("h3 argument works", {
    ## Rename h3string column
    test_data_mod <- test_data |> 
      dplyr::rename(h3 = h3string)
    ## Apply operation with new h3 column name
    res <- ddbh3_strings_to_bigint(test_data_mod, h3 = "h3")
    ## Checks
    expect_true("h3bigint" %in% colnames(res))
    res_col <- dplyr::collect(res)
    expect_s3_class(res_col$h3bigint, "integer64")
  })

  ## ARGUMENT 2 - NEW_COLUMN
  testthat::it("new_column argument works", {
    res <- ddbh3_strings_to_bigint(test_data, new_column = "res")
    expect_true("res" %in% colnames(res))
    res_col <- dplyr::collect(res)
    expect_s3_class(res_col$res, "integer64")
  })

  ## ARGUMENT 3 - DATABASE ARGUMENTS
  testthat::it("database arguments work", {
    ## Create connection
    conn_test <- reset_conn_alt()
    ## Apply operation with connection
    expect_message(ddbh3_strings_to_bigint(
      dplyr::collect(test_data), 
      new_column = "res",
      conn = conn_test, 
      name = "test_data_tbl"
    ))
    ## Apply operation with connection
    expect_no_message(ddbh3_strings_to_bigint(
      dplyr::collect(test_data), 
      new_column = "res",
      conn = conn_test, 
      name = "test_data_tbl2",
      quiet = TRUE
    ))
    ## Doesn't overwrite existing table
    expect_error(ddbh3_strings_to_bigint(
      dplyr::collect(test_data), 
      new_column = "res",
      conn = conn_test, 
      name = "test_data_tbl"
    ))
    ## Overwrites existing table when overwrite = TRUE
    expect_true(ddbh3_strings_to_bigint(
      dplyr::collect(test_data), 
      new_column = "res",
      conn = conn_test, 
      name = "test_data_tbl",
      overwrite = TRUE
    ))

  })

  testthat::it("returns numeric", {
    ## Create a conn
    expect_warning(
      conn_test <- ddbh3_create_conn(threads = 1, bigint = "numeric"),
      "integer64"
    )
    ## Check class
    res <- ddbh3_strings_to_bigint(dplyr::collect(test_data), conn = conn_test)
    expect_s3_class(res, "tbl_duckdb_connection")
    ## Check data type
    res_col <- dplyr::collect(res)
    expect_type(res_col$h3bigint, "double")
    expect_false(inherits(res_col$h3bigint, "integer64"))
    duckspatial::ddbs_stop_conn(conn_test)
  })
  
})

## 2.3. Errors on weird inputs -----------


describe("errors", {

  ## Get h3strings
  conn_test <- reset_conn_alt()
  duckdb::dbWriteTable(conn_test, "test_data_tbl", dplyr::collect(test_data))
    
  ## Tests
  it("requires h3 argument as character", {
    expect_error(ddbh3_strings_to_bigint(test_data, h3 = NULL))
    expect_error(ddbh3_strings_to_bigint(test_data, h3 = TRUE))
    expect_error(ddbh3_strings_to_bigint(test_data, h3 = 2))
  })

  it("requires new_column argument as character", {
    expect_error(ddbh3_strings_to_bigint(test_data, new_column = NULL))
    expect_error(ddbh3_strings_to_bigint(test_data, new_column = FALSE))
    expect_error(ddbh3_strings_to_bigint(test_data, new_column = 25))
  })
  
  it("requires connection when using table names", {
    expect_error(
      ddbh3_strings_to_bigint("test_data_tbl", conn = NULL)
    )
  })
  
  it("validates x argument type", {
    expect_error(ddbh3_strings_to_bigint(x = 999))
  })
  
  it("validates conn argument type", {
    expect_error(ddbh3_strings_to_bigint(test_data, conn = 999))
  })
  
  it("validates overwrite argument type", {
    expect_error(ddbh3_strings_to_bigint(test_data, overwrite = 999))
  })
  
  it("validates quiet argument type", {
    expect_error(ddbh3_strings_to_bigint(test_data, quiet = 999))
  })
  
  it("validates table name exists", {
    expect_error(ddbh3_strings_to_bigint(x = "999", conn = conn_test))
  })
  
  it("requires name to be single character string", {
    expect_error(ddbh3_strings_to_bigint(test_data, conn = conn_test, name = c('banana', 'banana')))
  })
})


# 4. bigint_to_h3 --------------------------------------------------------

## 4.1. Input data in different formats ----------

testthat::describe("ddbh3_bigint_to_strings() works in different formats", {

  test_data_bigint <- ddbh3_strings_to_bigint(test_data) |> 
    dplyr::select(-h3string)

  ## FORMAT 1 - TBL_DUCKDB_CONNECTION
  testthat::it("returns the correct data for tbl_duckdb_connection", {
    ## Check class
    res <- ddbh3_bigint_to_strings(test_data_bigint)
    expect_s3_class(res, "tbl_duckdb_connection")
    ## Check data type
    res_col <- dplyr::collect(res)
    expect_type(res_col$h3string, "character")
  })

  ## FORMAT 2 - DATA.FRAME
  testthat::it("returns the correct data for data.frame", {
    ## Check class
    test_data_bigint_df <- dplyr::collect(test_data_bigint)
    res <- ddbh3_bigint_to_strings(test_data_bigint_df)
    expect_s3_class(res, "tbl_duckdb_connection")
    ## Check data type
    res_col <- dplyr::collect(res)
    expect_type(res_col$h3string, "character")
  })


  ## FORMAT 3 - SF
  testthat::it("returns the correct data for sf", {
    ## Convert to sf
    test_data_bigint_sf <- test_data_bigint |> 
      dplyr::collect() |> 
      sf::st_as_sf(
        coords = c("lon", "lat"), 
        crs = 4326,
        remove = FALSE
      )
    ## Check class
    res <- ddbh3_bigint_to_strings(test_data_bigint_sf)
    expect_s3_class(res, "duckspatial_df")
    ## Check data type
    res_col <- duckspatial::ddbs_collect(res)
    expect_type(res_col$h3string, "character")
  })


  ## FORMAT 4 - DUCKSPATIAL_DF
  testthat::it("returns the correct data for duckspatial_df", {
    ## Convert to duckspatial_df
    test_data_bigint_ddbs <- test_data_bigint |> 
      dplyr::collect() |> 
      duckspatial::ddbs_as_points(coords = c("lon", "lat"), crs = 4326)
    ## Check class
    res <- ddbh3_bigint_to_strings(test_data_bigint_ddbs)
    expect_s3_class(res, "duckspatial_df")
    ## Check data type
    res_col <- duckspatial::ddbs_collect(res)
    expect_type(res_col$h3string, "character")
  })


  ## FORMAT 5 - TABLE IN DUCKDB
  testthat::it("returns the correct resolution for table", {
    ## Create connection
    conn_test <- reset_conn_alt()
    ## Convert to duckspatial_df
    test_data_bigint_sf <- test_data_bigint |> 
      dplyr::collect() |> 
      sf::st_as_sf(
        coords = c("lon", "lat"), 
        crs = 4326,
        remove = FALSE
      )
    ## Store table in connection
    duckspatial::ddbs_write_table(conn_test, test_data_bigint_sf, "sf_pts")
    ## Apply operation
    res <- ddbh3_bigint_to_strings("sf_pts", conn = conn_test)
    ## Check
    expect_s3_class(res, "duckspatial_df")
    ## Check data type
    res_col <-duckspatial::ddbs_collect(res)
    expect_type(res_col$h3string, "character")
  })

  ## OUTPUT MODES
  testthat::it("returns different output formats (duckspatial_df, sf)", {
    ## Same data in other formats
    test_data_df   <- dplyr::collect(test_data_bigint)
    test_data_sf   <- sf::st_as_sf(test_data_df, coords = c("lon", "lat"), crs = 4326, remove = FALSE)
    test_data_ddbs <- duckspatial::as_duckspatial_df(test_data_sf)
    ## Non-spatial input: always lazy, mode is ignored
    expect_s3_class(ddbh3_bigint_to_strings(test_data_df, mode = "sf"), "tbl_duckdb_connection")
    ## Spatial input
    output_ddbs <- ddbh3_bigint_to_strings(test_data_sf, mode = "duckspatial")
    output_sf   <- ddbh3_bigint_to_strings(test_data_sf, mode = "sf")
    expect_s3_class(output_ddbs, "duckspatial_df")
    expect_s3_class(output_sf, "sf")
    expect_equal(duckspatial::ddbs_collect(output_ddbs), output_sf, ignore_attr = "class")
    expect_s3_class(ddbh3_bigint_to_strings(test_data_ddbs, mode = "sf"), "sf")
  })

})


## 4.2. Arguments work ------------

testthat::describe("ddbh3_bigint_to_strings() arguments work", {

  test_data_bigint <- ddbh3_strings_to_bigint(test_data) |> 
    dplyr::select(-h3string)
  
  ## ARGUMENT 1 - H3
  testthat::it("h3 argument works", {
    ## Rename h3string column
    test_data_bigint_mod <- test_data_bigint |> 
      dplyr::rename(h3 = h3bigint)
    ## Apply operation with new h3 column name
    res <- ddbh3_bigint_to_strings(test_data_bigint_mod, h3 = "h3")
    ## Checks
    expect_true("h3string" %in% colnames(res))
    res_col <- dplyr::collect(res)
    expect_type(res_col$h3string, "character")
  })

  ## ARGUMENT 2 - NEW_COLUMN
  testthat::it("new_column argument works", {
    res <- ddbh3_bigint_to_strings(test_data_bigint, new_column = "res")
    expect_true("res" %in% colnames(res))
    res_col <- dplyr::collect(res)
    expect_type(res_col$res, "character")
  })

  ## ARGUMENT 3 - DATABASE ARGUMENTS
  testthat::it("database arguments work", {
    ## Create connection
    conn_test <- reset_conn_alt()
    ## Apply operation with connection
    expect_message(ddbh3_bigint_to_strings(
      dplyr::collect(test_data_bigint), 
      new_column = "res",
      conn = conn_test, 
      name = "test_data_bigint_tbl"
    ))
    ## Apply operation with connection
    expect_no_message(ddbh3_bigint_to_strings(
      dplyr::collect(test_data_bigint), 
      new_column = "res",
      conn = conn_test, 
      name = "test_data_bigint_tbl2",
      quiet = TRUE
    ))
    ## Doesn't overwrite existing table
    expect_error(ddbh3_bigint_to_strings(
      dplyr::collect(test_data_bigint), 
      new_column = "res",
      conn = conn_test, 
      name = "test_data_bigint_tbl"
    ))
    ## Overwrites existing table when overwrite = TRUE
    expect_true(ddbh3_bigint_to_strings(
      dplyr::collect(test_data_bigint), 
      new_column = "res",
      conn = conn_test, 
      name = "test_data_bigint_tbl",
      overwrite = TRUE
    ))

  })
  
})

## 4.3. Errors on weird inputs -----------


describe("errors", {

  ## Create data
  test_data_bigint <- ddbh3_strings_to_bigint(test_data) |> 
    dplyr::select(-h3string)

  ## Get h3strings
  conn_test <- reset_conn_alt()
  duckdb::dbWriteTable(conn_test, "test_data_bigint_tbl", dplyr::collect(test_data_bigint))
    
  ## Tests
  it("requires h3 argument as character", {
    expect_error(ddbh3_bigint_to_strings(test_data_bigint, h3 = NULL))
    expect_error(ddbh3_bigint_to_strings(test_data_bigint, h3 = TRUE))
    expect_error(ddbh3_bigint_to_strings(test_data_bigint, h3 = 2))
  })

  it("requires new_column argument as character", {
    expect_error(ddbh3_bigint_to_strings(test_data_bigint, new_column = NULL))
    expect_error(ddbh3_bigint_to_strings(test_data_bigint, new_column = FALSE))
    expect_error(ddbh3_bigint_to_strings(test_data_bigint, new_column = 25))
  })
  
  it("requires connection when using table names", {
    expect_error(ddbh3_bigint_to_strings("test_data_bigint_tbl", conn = NULL))
  })
  
  it("validates x argument type", {
    expect_error(ddbh3_bigint_to_strings(x = 999))
  })
  
  it("validates conn argument type", {
    expect_error(ddbh3_bigint_to_strings(test_data_bigint, conn = 999))
  })
  
  it("validates overwrite argument type", {
    expect_error(ddbh3_bigint_to_strings(test_data_bigint, overwrite = 999))
  })
  
  it("validates quiet argument type", {
    expect_error(ddbh3_bigint_to_strings(test_data_bigint, quiet = 999))
  })
  
  it("validates table name exists", {
    expect_error(ddbh3_bigint_to_strings(x = "999", conn = conn_test))
  })
  
  it("requires name to be single character string", {
    expect_error(ddbh3_bigint_to_strings(test_data_bigint, conn = conn_test, name = c('banana', 'banana')))
  })
})



# 5. h3_to_spatial -------------------------------------------------------

## 5.1. Input data in different formats ----------

testthat::describe("ddbh3_h3_to_spatial() works in different formats", {

  test_data_bigint <- ddbh3_strings_to_bigint(test_data) |> 
    dplyr::select(-h3string)

  ## FORMAT 1 - TBL_DUCKDB_CONNECTION
  testthat::it("returns the correct data for tbl_duckdb_connection", {
    ## Check class
    res <- ddbh3_h3_to_spatial(test_data)
    expect_s3_class(res, "duckspatial_df")
  })

  ## FORMAT 2 - DATA.FRAME
  testthat::it("returns the correct data for data.frame", {
    ## Check class
    test_data_df <- dplyr::collect(test_data)
    res <- ddbh3_h3_to_spatial(test_data_df)
    expect_s3_class(res, "duckspatial_df")
  })


  ## FORMAT 3 - SF
  testthat::it("returns the correct data for sf", {
    ## Convert to sf
    test_data_sf <- test_data |> 
      dplyr::collect() |> 
      sf::st_as_sf(
        coords = c("lon", "lat"), 
        crs = 4326,
        remove = FALSE
      )
    ## Check class
    res <- ddbh3_h3_to_spatial(test_data_sf)
    expect_s3_class(res, "duckspatial_df")
  })


  ## FORMAT 4 - DUCKSPATIAL_DF
  testthat::it("returns the correct data for duckspatial_df", {
    ## Convert to duckspatial_df
    test_data_ddbs <- test_data |> 
      dplyr::collect() |> 
      duckspatial::ddbs_as_points(coords = c("lon", "lat"), crs = 4326)
    ## Check class
    res <- ddbh3_h3_to_spatial(test_data_ddbs)
    expect_s3_class(res, "duckspatial_df")
  })


  ## FORMAT 5 - TABLE IN DUCKDB
  testthat::it("returns the correct resolution for table", {
    ## Create connection
    conn_test <- reset_conn_alt()
    ## Convert to duckspatial_df
    test_data_sf <- test_data |> 
      dplyr::collect() |> 
      sf::st_as_sf(
        coords = c("lon", "lat"), 
        crs = 4326,
        remove = FALSE
      )
    ## Store table in connection
    duckspatial::ddbs_write_table(conn_test, test_data_sf, "sf_pts")
    ## Apply operation
    res <- ddbh3_h3_to_spatial("sf_pts", conn = conn_test)
    ## Check
    expect_s3_class(res, "duckspatial_df")
  })

  testthat::it("works for bigint/strings", {
    ## Convert to spatial
    res1 <- ddbh3_h3_to_spatial(test_data_bigint, h3 = "h3bigint")
    res2 <- ddbh3_h3_to_spatial(test_data)
    ## Check class
    expect_s3_class(res1, "duckspatial_df")
    expect_s3_class(res2, "duckspatial_df")
    ## Check they are the same
    geom1 <- duckspatial::ddbs_collect(res1) |> 
      dplyr::pull(geometry)

    geom2 <- duckspatial::ddbs_collect(res2) |> 
      dplyr::pull(geometry)

    expect_equal(geom1, geom2)

  })

  ## OUTPUT MODES
  testthat::it("returns different output formats (duckspatial_df, sf)", {
    ## Same data in other formats
    test_data_df   <- dplyr::collect(test_data)
    test_data_sf   <- sf::st_as_sf(test_data_df, coords = c("lon", "lat"), crs = 4326, remove = FALSE)
    test_data_ddbs <- duckspatial::as_duckspatial_df(test_data_sf)
    ## Builds geometries, so the output is spatial for any input
    output_ddbs <- ddbh3_h3_to_spatial(test_data_df, mode = "duckspatial")
    output_sf   <- ddbh3_h3_to_spatial(test_data_df, mode = "sf")
    expect_s3_class(output_ddbs, "duckspatial_df")
    expect_s3_class(output_sf, "sf")
    expect_equal(duckspatial::ddbs_collect(output_ddbs), output_sf, ignore_attr = "class")
    expect_s3_class(ddbh3_h3_to_spatial(test_data, mode = "sf"), "sf")
    expect_s3_class(ddbh3_h3_to_spatial(test_data_sf, mode = "sf"), "sf")
    expect_s3_class(ddbh3_h3_to_spatial(test_data_ddbs, mode = "sf"), "sf")
  })

})


## 5.2. Arguments work ------------

testthat::describe("ddbh3_h3_to_spatial() arguments work", {
  
  ## ARGUMENT 1 - H3
  testthat::it("h3 argument works", {
    ## Rename h3string column
    test_data_mod <- test_data |> 
      dplyr::rename(h3 = h3string)
    ## Apply operation with new h3 column name
    res <- ddbh3_h3_to_spatial(test_data_mod, h3 = "h3")
    ## Checks
    expect_s3_class(res, "duckspatial_df")
  })

  ## ARGUMENT 2 - DATABASE ARGUMENTS
  testthat::it("database arguments work", {
    ## Create connection
    conn_test <- reset_conn_alt()
    ## Apply operation with connection
    expect_message(ddbh3_h3_to_spatial(
      dplyr::collect(test_data),
      conn = conn_test, 
      name = "test_data_tbl"
    ))
    ## Apply operation with connection
    expect_no_message(ddbh3_h3_to_spatial(
      dplyr::collect(test_data), 
      conn = conn_test, 
      name = "test_data_tbl2",
      quiet = TRUE
    ))
    ## Doesn't overwrite existing table
    expect_error(ddbh3_h3_to_spatial(
      dplyr::collect(test_data), 
      conn = conn_test, 
      name = "test_data_tbl"
    ))
    ## Overwrites existing table when overwrite = TRUE
    expect_true(ddbh3_h3_to_spatial(
      dplyr::collect(test_data), 
      conn = conn_test, 
      name = "test_data_tbl",
      overwrite = TRUE
    ))

  })
  
})

## 5.3. Errors on weird inputs -----------


describe("errors", {

  ## Get h3strings
  conn_test <- reset_conn_alt()
  duckdb::dbWriteTable(conn_test, "test_data_tbl", dplyr::collect(test_data))
    
  ## Tests
  it("requires h3 argument as character", {
    expect_error(ddbh3_h3_to_spatial(test_data, h3 = NULL))
    expect_error(ddbh3_h3_to_spatial(test_data, h3 = TRUE))
    expect_error(ddbh3_h3_to_spatial(test_data, h3 = 2))
  })
  
  it("requires connection when using table names", {
    expect_error(
      ddbh3_h3_to_spatial("test_data_tbl", conn = NULL)
    )
  })
  
  it("validates x argument type", {
    expect_error(ddbh3_h3_to_spatial(x = 999))
  })
  
  it("validates conn argument type", {
    expect_error(ddbh3_h3_to_spatial(test_data, conn = 999))
  })
  
  it("validates overwrite argument type", {
    expect_error(ddbh3_h3_to_spatial(test_data, overwrite = 999))
  })
  
  it("validates quiet argument type", {
    expect_error(ddbh3_h3_to_spatial(test_data, quiet = 999))
  })
  
  it("validates table name exists", {
    expect_error(ddbh3_h3_to_spatial(x = "999", conn = conn_test))
  })
  
  it("requires name to be single character string", {
    expect_error(ddbh3_h3_to_spatial(test_data, conn = conn_test, name = c('banana', 'banana')))
  })
})


## Default connection reused from duckspatial ----------

testthat::describe("ddbh3_default_conn() replaces a bigint = 'numeric' default connection", {

  testthat::it("warns and keeps UBIGINT H3 indexes exact", {
    ## Simulate a default connection created by duckspatial (bigint = "numeric")
    old_conn     <- getOption("duckspatial_conn")
    numeric_conn <- duckspatial::ddbs_create_conn(dbdir = "memory")
    options(duckspatial_conn = numeric_conn)
    on.exit({
      new_conn <- getOption("duckspatial_conn")
      options(duckspatial_conn = old_conn)
      DBI::dbDisconnect(numeric_conn)
      if (!identical(new_conn, numeric_conn)) DBI::dbDisconnect(new_conn)
    }, add = TRUE)

    expect_warning(conn <- ddbh3_default_conn(), "rounds H3 indexes")
    expect_identical(conn@bigint, "integer64")
    expect_identical(getOption("duckspatial_conn"), conn)

    ## Known value: 8f2830828052d25 is 644721767721807141 as UBIGINT
    res <- ddbh3_strings_to_bigint("8f2830828052d25")
    expect_s3_class(res, "integer64")
    expect_identical(as.character(res), "644721767721807141")
    expect_identical(ddbh3_bigint_to_strings(res), "8f2830828052d25")
  })

  testthat::it("does not warn when the default connection already uses integer64", {
    expect_no_warning(ddbh3_default_conn())
  })
})

# 6. Replacing an existing column ----------------------------------------

testthat::describe("new_column replaces an existing column", {

  test_data_df <- dplyr::collect(test_data)
  ## Cell latitudes computed into a new column (no collision)
  cell_lat <- dplyr::collect(
    ddbh3_h3_to_lat(test_data_df, new_column = "cell_lat")
  )$cell_lat

  testthat::it("overwrites the column instead of adding <name>_1", {
    res <- dplyr::collect(ddbh3_h3_to_lat(test_data_df))
    expect_false("lat_1" %in% names(res))
    expect_equal(names(res), names(test_data_df))
    expect_equal(res$lat, cell_lat, tolerance = 1e-9)
  })

  testthat::it("matches the existing column case-insensitively", {
    res <- dplyr::collect(ddbh3_h3_to_lat(test_data_df, new_column = "LAT"))
    expect_equal(sum(tolower(names(res)) == "lat"), 1)
    expect_equal(res$LAT, cell_lat, tolerance = 1e-9)
  })

  testthat::it("can convert a column in place", {
    res <- dplyr::collect(ddbh3_strings_to_bigint(test_data_df, new_column = "h3string"))
    expect_s3_class(res$h3string, "integer64")
    expect_equal(ddbh3_bigint_to_strings(res$h3string), test_data_df$h3string)
  })
})

# 7. Overwriting the source table ----------------------------------------

testthat::describe("ddbh3_h3_to_spatial() can overwrite its own source table", {

  testthat::it("keeps the data and the CRS when name is the input table", {
    conn_src <- ddbh3_create_conn(threads = 1)
    src_data <- dplyr::collect(test_data)
    duckdb::dbWriteTable(conn_src, "src_tbl", src_data)

    expect_true(ddbh3_h3_to_spatial(
      "src_tbl", conn = conn_src, name = "src_tbl", overwrite = TRUE, quiet = TRUE
    ))
    expect_equal(
      as.integer(DBI::dbGetQuery(conn_src, "SELECT COUNT(*) AS n FROM src_tbl")$n),
      nrow(src_data)
    )
    expect_equal(
      DBI::dbGetQuery(conn_src, "SELECT typeof(geometry) AS t FROM src_tbl LIMIT 1")$t,
      "GEOMETRY('EPSG:4326')"
    )

    DBI::dbDisconnect(conn_src, shutdown = TRUE)
  })
})



# 8. h3_to_points --------------------------------------------------------

## 8.1. Input data in different formats ----------

testthat::describe("ddbh3_h3_to_points() works in different formats", {

  ## Same data in other formats
  test_data_df   <- dplyr::collect(test_data)
  test_data_sf   <- sf::st_as_sf(test_data_df, coords = c("lon", "lat"), crs = 4326, remove = FALSE)
  test_data_ddbs <- duckspatial::as_duckspatial_df(test_data_sf)

  ## FORMAT 1 - TBL_DUCKDB_CONNECTION
  testthat::it("returns the correct data for tbl_duckdb_connection", {
    res <- ddbh3_h3_to_points(test_data)
    expect_s3_class(res, "duckspatial_df")
    expect_true(all(duckspatial::ddbs_geometry_type(res) == "POINT"))
  })

  ## FORMAT 2 - DATA.FRAME
  testthat::it("returns the correct data for data.frame", {
    res <- ddbh3_h3_to_points(test_data_df)
    expect_s3_class(res, "duckspatial_df")
    ## Points are the cell centres, close to the original coordinates
    coords <- sf::st_coordinates(duckspatial::ddbs_collect(res))
    expect_equal(unname(coords[, "X"]), points_lonlat$lon, tolerance = 0.0001)
    expect_equal(unname(coords[, "Y"]), points_lonlat$lat, tolerance = 0.0001)
  })

  ## FORMAT 3 - SF
  testthat::it("returns the correct data for sf", {
    res <- ddbh3_h3_to_points(test_data_sf)
    expect_s3_class(res, "duckspatial_df")
    expect_true(all(duckspatial::ddbs_geometry_type(res) == "POINT"))
  })

  ## FORMAT 4 - DUCKSPATIAL_DF
  testthat::it("returns the correct data for duckspatial_df", {
    res <- ddbh3_h3_to_points(test_data_ddbs)
    expect_s3_class(res, "duckspatial_df")
    expect_true(all(duckspatial::ddbs_geometry_type(res) == "POINT"))
  })

  ## FORMAT 5 - TABLE IN DUCKDB
  testthat::it("returns the correct data for table", {
    conn_test <- reset_conn_alt()
    duckspatial::ddbs_write_table(conn_test, test_data_sf, "sf_pts")
    res <- ddbh3_h3_to_points("sf_pts", conn = conn_test)
    expect_s3_class(res, "duckspatial_df")
  })

  ## FORMAT 6 - UBIGINT
  testthat::it("works for bigint/strings", {
    test_data_bigint <- ddbh3_strings_to_bigint(test_data) |>
      dplyr::select(-h3string)
    geom_bigint <- ddbh3_h3_to_points(test_data_bigint, h3 = "h3bigint") |>
      duckspatial::ddbs_collect() |>
      sf::st_geometry()
    geom_string <- ddbh3_h3_to_points(test_data) |>
      duckspatial::ddbs_collect() |>
      sf::st_geometry()
    expect_equal(geom_bigint, geom_string)
  })

  ## OUTPUT MODES
  testthat::it("returns different output formats (duckspatial_df, sf)", {
    ## Builds geometries, so the output is spatial for any input
    output_ddbs <- ddbh3_h3_to_points(test_data_df, mode = "duckspatial")
    output_sf   <- ddbh3_h3_to_points(test_data_df, mode = "sf")
    expect_s3_class(output_ddbs, "duckspatial_df")
    expect_s3_class(output_sf, "sf")
    expect_equal(duckspatial::ddbs_collect(output_ddbs), output_sf, ignore_attr = "class")
    expect_s3_class(ddbh3_h3_to_points(test_data, mode = "sf"), "sf")
    expect_s3_class(ddbh3_h3_to_points(test_data_sf, mode = "sf"), "sf")
    expect_s3_class(ddbh3_h3_to_points(test_data_ddbs, mode = "sf"), "sf")
  })

})


## 8.2. Arguments work ------------

testthat::describe("ddbh3_h3_to_points() arguments work", {

  testthat::it("h3 argument works", {
    res <- test_data |>
      dplyr::rename(h3 = h3string) |>
      ddbh3_h3_to_points(h3 = "h3")
    expect_s3_class(res, "duckspatial_df")
  })

  testthat::it("database arguments work", {
    conn_test <- reset_conn_alt()
    test_data_df <- dplyr::collect(test_data)
    expect_message(ddbh3_h3_to_points(test_data_df, conn = conn_test, name = "test_tbl"))
    expect_no_message(ddbh3_h3_to_points(test_data_df, conn = conn_test, name = "test_tbl2", quiet = TRUE))
    expect_error(ddbh3_h3_to_points(test_data_df, conn = conn_test, name = "test_tbl"))
    expect_true(ddbh3_h3_to_points(test_data_df, conn = conn_test, name = "test_tbl", overwrite = TRUE))
  })

})


## 8.3. Errors on weird inputs -----------

describe("ddbh3_h3_to_points() errors", {

  it("requires h3 argument as character", {
    expect_error(ddbh3_h3_to_points(test_data, h3 = NULL))
    expect_error(ddbh3_h3_to_points(test_data, h3 = TRUE))
    expect_error(ddbh3_h3_to_points(test_data, h3 = 2))
  })

  it("fails on a missing column", {
    expect_error(ddbh3_h3_to_points(test_data, h3 = "missing"))
  })

  it("validates x, conn, overwrite and quiet", {
    expect_error(ddbh3_h3_to_points(x = 999))
    expect_error(ddbh3_h3_to_points(test_data, conn = 999))
    expect_error(ddbh3_h3_to_points(test_data, overwrite = 999))
    expect_error(ddbh3_h3_to_points(test_data, quiet = 999))
  })

})


# Regressions (review, Nov 2026) ------------------------------------------------

testthat::describe("H3 to spatial regressions", {

  testthat::it("accepts integer64 vectors in vectorized mode", {
    h3_int <- ddbh3_strings_to_bigint("8a1fb46622dffff")
    expect_equal(nrow(ddbh3_h3_to_spatial(h3_int, mode = "sf")), 1)
    expect_equal(nrow(ddbh3_h3_to_points(h3_int, mode = "sf")), 1)
    expect_equal(nrow(duckspatial::ddbs_collect(ddbh3_h3_to_spatial(h3_int))), 1)
  })

  testthat::it("stores hexagons from a projected input as EPSG:4326", {
    conn <- reset_conn_alt()
    sf_3857 <- sf::st_as_sf(
      data.frame(h3string = "8a1fb46622dffff", x = 0, y = 0),
      coords = c("x", "y"), crs = 3857
    )
    ddbh3_h3_to_spatial(sf_3857, conn = conn, name = "hexs", quiet = TRUE)
    geom_type <- DBI::dbGetQuery(conn, "SELECT typeof(geometry) AS t FROM hexs")$t
    expect_match(geom_type, "4326")
  })

})


# Regressions (second review, Nov 2026) -------------------------------------------

testthat::describe("H3 to spatial regressions (2)", {

  h9 <- "8928308280fffff"

  testthat::it("vectorized *_to_spatial() return sf in EPSG:4326 with mode = 'sf'", {
    poly <- ddbh3_h3_to_spatial(c(h9, NA), mode = "sf")
    expect_s3_class(poly, "sf")
    expect_equal(names(poly), c("h3string", "geometry"))
    expect_equal(poly$h3string, c(h9, NA))
    expect_s3_class(sf::st_geometry(poly), "sfc_POLYGON")
    expect_equal(sf::st_crs(poly)$input, "EPSG:4326")
    expect_true(sf::st_is_empty(poly[2, ]))
    expect_s3_class(sf::st_geometry(ddbh3_h3_to_points(h9, mode = "sf")), "sfc_POINT")
    edges_sf <- ddbh3_edge_to_spatial(ddbh3_h3_to_edges(h9)[[1]][1], mode = "sf")
    expect_equal(names(edges_sf), c("h3edge", "geometry"))
    expect_s3_class(sf::st_geometry(edges_sf), "sfc_LINESTRING")
  })

  testthat::it("vectorized *_to_spatial() return a duckspatial_df by default", {
    res <- ddbh3_h3_to_spatial(c(h9, NA))
    expect_s3_class(res, "duckspatial_df")
    expect_equal(duckspatial::ddbs_crs(res)$input, "EPSG:4326")
    res_sf <- duckspatial::ddbs_collect(res)
    expect_equal(colnames(res_sf), c("h3string", "geometry"))
    expect_equal(res_sf$h3string, c(h9, NA))
    ## same output as mode = "sf"
    expect_equal(
      as.data.frame(res_sf),
      as.data.frame(ddbh3_h3_to_spatial(c(h9, NA), mode = "sf")),
      ignore_attr = TRUE
    )
    ## the index column is named after `h3` / `h3edge`
    expect_equal(colnames(ddbh3_h3_to_points(h9, h3 = "id")), c("id", "geometry"))
    edge <- ddbh3_h3_to_edges(h9)[[1]][1]
    expect_equal(colnames(ddbh3_edge_to_spatial(edge)), c("h3edge", "geometry"))
    ## invalid indexes error, as with mode = "sf"
    expect_error(ddbh3_h3_to_spatial(c(h9, "abc")), "abc")
  })

  testthat::it("vectorized *_to_spatial() follow the global mode option", {
    old <- getOption("duckspatial.mode")
    on.exit(options(duckspatial.mode = old))
    options(duckspatial.mode = "sf")
    expect_s3_class(ddbh3_h3_to_spatial(h9), "sf")
  })

  testthat::it("invalid mode errors", {
    df <- data.frame(h3string = h9)
    expect_error(ddbh3_h3_to_lat(df, mode = "foo"), "mode")
    expect_error(ddbh3_h3_to_spatial(df, mode = "foo"), "mode")
    expect_error(ddbh3_h3_to_spatial(df, mode = c("sf", "duckspatial")), "mode")
  })

})
