# One bulk response: the first `n_closes` symbols have a close, the rest are the
# blanks Alpha Vantage sends overnight.
fake_quotes <- function(n_closes) {
  function(symbols, api_key = NULL) {
    close <- ifelse(seq_along(symbols) <= n_closes, 100, NA_real_)
    tibble::tibble(
      ticker = symbols,
      date = as.Date("2026-12-22"),
      open = close,
      high = close,
      low = close,
      close = close,
      volume = 1000
    )
  }
}

capture_store <- function(n_closes, ...) {
  written <- NULL
  testthat::local_mocked_bindings(
    fetch_bulk_quotes = fake_quotes(n_closes),
    s3_read_interim_quotes = function(...) NULL,
    s3_write_interim_quotes = function(data, ...) written <<- data
  )
  result <- tryCatch(
    suppressMessages(fetch_and_store_interim_quotes(LETTERS[1:4], "bucket", ...)),
    error = conditionMessage
  )
  list(result = result, written = written)
}

test_that("only quotes with a close are stored", {
  stored <- capture_store(n_closes = 3)
  expect_equal(stored$written$ticker, c("A", "B", "C"))
  expect_equal(stored$result, stored$written)
})

test_that("a pull of blanks passes by default and stores no bars", {
  expect_equal(nrow(capture_store(n_closes = 0)$written), 0)
})

test_that("too few closes fail the call before anything is stored", {
  stored <- capture_store(n_closes = 1, min_close_share = 0.5)
  expect_match(stored$result, "1 of 4 symbols")
  expect_null(stored$written)
  expect_equal(nrow(capture_store(n_closes = 2, min_close_share = 0.5)$written), 2)
})
