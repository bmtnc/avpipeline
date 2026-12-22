# Twenty names with a price on every weekday of the given range, except `closed`.
prices_on <- function(from, to, closed = NULL, n_names = 20) {
  days <- seq(as.Date(from), as.Date(to), by = "day")
  open <- days[!format(days, "%u") %in% c("6", "7") & !days %in% as.Date(closed)]
  tidyr::expand_grid(date = open, ticker = paste0("T", seq_len(n_names)))
}

# November 2026 as it really was: Thanksgiving is the one closed weekday.
november <- prices_on("2026-11-02", "2026-12-04", closed = "2026-11-26")

test_that("a file that stops is a gap, although nothing is missing inside it", {
  gaps <- find_price_gaps(november, as_of = as.Date("2026-12-09"))
  expect_equal(
    gaps,
    tibble::tibble(
      last_session = as.Date("2026-12-04"),
      last_missed = as.Date("2026-12-08"),
      weekdays_missed = 2L
    )
  )
})

test_that("one missed weekday is not a gap, because a holiday looks the same", {
  expect_equal(nrow(find_price_gaps(november, as.Date("2026-12-08"))), 0)
})

test_that("weekends and long weekends are not gaps", {
  expect_equal(nrow(find_price_gaps(november, as.Date("2026-12-06"))), 0)

  christmas_friday <- prices_on("2026-11-30", "2026-12-28", closed = "2026-12-25")
  expect_equal(nrow(find_price_gaps(christmas_friday, as.Date("2026-12-29"))), 0)
})

test_that("a hole inside the file is a gap too", {
  later <- prices_on("2026-12-11", "2026-12-11")
  gaps <- find_price_gaps(
    dplyr::bind_rows(november, later),
    as_of = as.Date("2026-12-12")
  )
  expect_equal(gaps$last_session, as.Date("2026-12-04"))
  expect_equal(gaps$last_missed, as.Date("2026-12-10"))
  expect_equal(gaps$weekdays_missed, 4L)
})

test_that("a few stray prices do not hide a gap", {
  strays <- prices_on("2026-12-07", "2026-12-08", n_names = 2)
  gaps <- find_price_gaps(
    dplyr::bind_rows(november, strays),
    as_of = as.Date("2026-12-09")
  )
  expect_equal(gaps$weekdays_missed, 2L)
})

test_that("a session needs most of the usual names", {
  thin <- prices_on("2026-12-07", "2026-12-07", n_names = 18)
  full <- prices_on("2026-12-07", "2026-12-07", n_names = 19)
  newest <- function(day) max(list_price_sessions(dplyr::bind_rows(november, day)))
  expect_equal(newest(thin), as.Date("2026-12-04"))
  expect_equal(newest(full), as.Date("2026-12-07"))
})

test_that("the email names each gap and is silent without one", {
  gaps <- find_price_gaps(november, as_of = as.Date("2026-12-11"))
  expect_match(
    format_price_gaps(gaps),
    "No prices on 4 weekdays in a row after 2026-12-04 (through 2026-12-10)",
    fixed = TRUE
  )
  expect_equal(format_price_gaps(gaps[0, ]), "")
})

test_that("bad input fails", {
  expect_error(find_price_gaps(november, as_of = "2026-12-09"), "as_of")
  expect_error(find_price_gaps(november[0, ], as.Date("2026-12-09")), "at least one row")
  expect_error(find_price_gaps(tibble::tibble(x = 1), as.Date("2026-12-09")), "ticker")
})
