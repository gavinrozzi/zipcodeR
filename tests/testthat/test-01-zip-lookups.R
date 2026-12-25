# Legacy lookup API. tools/compatibility-check.R compares exact return values,
# conditions and datasets with 0.3.5 in CI. These tests are the fast local and
# CRAN safety net: one value check and one error check per function.

test_that("is_zcta() separates ZCTAs from other ZIP codes", {
  expect_identical(is_zcta(c("07762", "08999")), c(TRUE, FALSE))
})

test_that("geocode_zip() returns coordinates and rejects unknown ZIP codes", {
  result <- suppressWarnings(geocode_zip("08731"))
  expect_equal(result, dplyr::tibble(zipcode = "08731", lat = 39.9, lng = -74.3))
  expect_error(suppressWarnings(geocode_zip("08999")), "No results found")
})

test_that("reverse_zipcode() returns one row per ZIP code, with NA for misses", {
  expect_warning(
    result <- reverse_zipcode(c("08731", "08999")),
    "No data found for ZIP code 08999"
  )
  expect_s3_class(result, "tbl_df")
  expect_identical(result$zipcode, c("08731", "08999"))
  expect_identical(result$county, c("Ocean County", NA))
  expect_error(reverse_zipcode("099999"), "expected 5 digit ZIP code, got 6")
})

test_that("reverse_zipcode() accepts the output of a search", {
  nj <- search_state("NJ")
  expect_identical(reverse_zipcode(nj$zipcode), nj)
})

test_that("search_county() matches exact and similar names", {
  expect_identical(unique(search_county("ocean", "nj")$county), "Ocean County")

  similar <- search_county("ST BERNARD", "LA", similar = TRUE)
  expect_setequal(similar$county, c("St. Bernard Parish", "St Bernard Parish"))
  loose <- search_county("ST BERNARD", "LA", similar = TRUE, max.distance = 0.5)
  expect_gt(nrow(loose), nrow(similar))

  expect_error(search_county("Kenosha", "NJ"), "No ZIP codes found for county")
})

test_that("search_state() returns only the requested states", {
  expect_setequal(search_state(c("nj", "NY", "CT"))$state, c("NJ", "NY", "CT"))
  expect_error(search_state("XY"), "No ZIP codes found for state")
})

test_that("search_city() ignores first-letter case and filters by state", {
  expect_identical(search_city("wayne", "nj")$zipcode, c("07470", "07474", "07477"))
  expect_error(search_city("anytown", "NJ"), "No ZIP codes found for city")
})

test_that("search_tz() returns only the requested timezone", {
  expect_identical(unique(search_tz("Mountain")$timezone), "Mountain")
  expect_error(search_tz("Western"), "No ZIP codes found for timezone")
})

test_that("search_radius() finds the ZIP code centred on the query point", {
  result <- suppressWarnings(search_radius(39.9, -74.3, 1))
  expect_equal(result, dplyr::tibble(zipcode = "08731", distance = 0))
})
