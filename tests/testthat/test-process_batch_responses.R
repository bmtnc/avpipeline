# Tests for process_batch_responses and parse_response_by_type

# --- parse_response_by_type ---

test_that("parse_response_by_type errors on unknown data_type", {
  expect_error(
    parse_response_by_type(NULL, "AAPL", "unknown_type"),
    "Unknown data_type"
  )
})

# --- process_batch_responses ---

test_that("process_batch_responses handles error responses gracefully", {
  err <- simpleError("Connection timed out")

  request_specs <- list(
    list(
      ticker = "AAPL",
      data_type = "price",
      extra_params = list(outputsize = "full")
    ),
    list(ticker = "AAPL", data_type = "splits", extra_params = list())
  )

  responses <- list(err, err)

  results <- process_batch_responses(
    responses,
    request_specs,
    "test-bucket",
    "us-east-1"
  )

  expect_true("AAPL" %in% names(results))
  expect_false(results$AAPL$price$success)
  expect_equal(results$AAPL$price$error, "Connection timed out")
  expect_false(results$AAPL$splits$success)
})

test_that("process_batch_responses groups results by ticker", {
  err <- simpleError("test error")

  request_specs <- list(
    list(
      ticker = "AAPL",
      data_type = "price",
      extra_params = list(outputsize = "full")
    ),
    list(
      ticker = "MSFT",
      data_type = "price",
      extra_params = list(outputsize = "full")
    ),
    list(ticker = "AAPL", data_type = "splits", extra_params = list())
  )

  responses <- list(err, err, err)

  results <- process_batch_responses(
    responses,
    request_specs,
    "test-bucket",
    "us-east-1"
  )

  expect_equal(sort(names(results)), c("AAPL", "MSFT"))
  expect_true("price" %in% names(results$AAPL))
  expect_true("splits" %in% names(results$AAPL))
  expect_true("price" %in% names(results$MSFT))
})

test_that("process_batch_responses preserves outputsize_used", {
  err <- simpleError("test error")

  request_specs <- list(
    list(
      ticker = "AAPL",
      data_type = "price",
      extra_params = list(outputsize = "full")
    )
  )

  responses <- list(err)

  results <- process_batch_responses(
    responses,
    request_specs,
    "test-bucket",
    "us-east-1"
  )
  expect_equal(results$AAPL$price$outputsize_used, "full")
})

test_that("process_batch_responses handles empty response list", {
  results <- process_batch_responses(list(), list(), "test-bucket", "us-east-1")
  expect_length(results, 0)
})

# --- the price history guard ---

# Runs the batch step on histories of the given lengths (named by ticker) and
# returns its results with the files that went to S3.
store_histories <- function(days, published_days, data_type = "price") {
  uploaded <- character(0)
  testthat::local_mocked_bindings(
    parse_response_by_type = function(response, ...) response,
    system2_with_timeout = function(command, args, ...) {
      uploaded <<- list.files(args[4], recursive = TRUE)
      character(0)
    }
  )
  specs <- lapply(names(days), function(ticker) {
    list(
      ticker = ticker,
      data_type = data_type,
      extra_params = list(outputsize = "full")
    )
  })
  histories <- lapply(days, function(n) {
    tibble::tibble(date = as.Date("2026-12-21") - seq_len(n), close = 1)
  })
  results <- process_batch_responses(
    unname(histories),
    specs,
    "test-bucket",
    "us-east-1",
    published_days = published_days
  )
  list(results = results, uploaded = uploaded)
}

test_that("a much shorter price history does not replace the stored one", {
  stored <- store_histories(
    days = c(AXL = 1, AAPL = 5528),
    published_days = c(AXL = 5400L, AAPL = 5527L)
  )
  expect_equal(stored$uploaded, "AAPL/price.parquet")

  refused <- stored$results$AXL$price
  expect_true(refused$success)
  expect_null(refused$data)
  expect_equal(
    refused$refused,
    tibble::tibble(
      ticker = "AXL",
      days = 1L,
      published_days = 5400L,
      last_date = as.Date("2026-12-20")
    )
  )
  expect_null(stored$results$AAPL$price$refused)
})

test_that("new tickers, small corrections and other data types are stored", {
  expect_equal(
    store_histories(c(IPO = 3), published_days = c(AAPL = 5527L))$uploaded,
    "IPO/price.parquet"
  )
  expect_equal(
    store_histories(c(CWAN = 1191), published_days = c(CWAN = 1197L))$uploaded,
    "CWAN/price.parquet"
  )
  expect_equal(
    store_histories(c(AXL = 1), c(AXL = 5400L), data_type = "splits")$uploaded,
    "AXL/splits.parquet"
  )
})

test_that("without a baseline every history is stored", {
  expect_equal(
    store_histories(c(AXL = 1), published_days = NULL)$uploaded,
    "AXL/price.parquet"
  )
})

test_that("a history is refused below nine tenths of the published days", {
  expect_true(is_truncated_price_history(899, 1000))
  expect_false(is_truncated_price_history(900, 1000))
  expect_false(is_truncated_price_history(1, NA))
  expect_false(is_truncated_price_history(1, integer(0)))
  expect_false(is_truncated_price_history(NULL, 1000))
})

test_that("the baseline counts the published days of each ticker", {
  testthat::local_mocked_bindings(
    load_price_artifact = function(bucket_name, region, columns) {
      expect_equal(columns, "ticker")
      tibble::tibble(ticker = c("AXL", "AAPL", "AAPL"))
    }
  )
  expect_equal(count_published_price_days("bucket"), c(AAPL = 2L, AXL = 1L))
})

test_that("kept histories of tickers that still trade stand out", {
  kept <- tibble::tibble(
    ticker = c("AXL", "PNFP"),
    days = c(1L, 245L),
    published_days = c(5400L, 5500L),
    last_date = as.Date(c("2025-11-05", "2026-12-24"))
  )
  both <- describe_kept_histories(kept, as.Date("2026-12-27"))
  expect_equal(both$n_to_check, 1L)
  expect_match(both$text, "please check: PNFP (245 of 5500 days)\n", fixed = TRUE)
  expect_match(both$text, "No longer trading: AXL (1 of 5400 days)\n", fixed = TRUE)

  dead <- describe_kept_histories(kept[1, ], as.Date("2026-12-27"))
  expect_equal(dead$n_to_check, 0L)
  expect_no_match(dead$text, "please check")

  nothing <- list(text = "", n_to_check = 0L)
  expect_equal(describe_kept_histories(NULL, as.Date("2026-12-27")), nothing)
  expect_equal(describe_kept_histories(kept[0, ], as.Date("2026-12-27")), nothing)
})
