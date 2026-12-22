#' Find Gaps in the Price Calendar
#'
#' Finds weekdays in a row with no prices, up to the day before the run. The end
#' comes from the run date, not from the data: a file that simply stops has no
#' gap inside it, which is how two weeks of missing prices went unseen in
#' December 2026.
#'
#' One missed weekday is allowed, because a holiday looks the same. Two in a row
#' are not. Since 2005 the exchange closed for two only at New Year 2007
#' (President Ford's funeral) and for Hurricane Sandy in 2012.
#'
#' @param price_data tibble: Daily prices, one row per ticker and date
#' @param as_of Date: The run date; prices are due through the day before
#' @param max_missed_weekdays integer: Weekdays in a row that may have no prices
#'   (default: 1)
#' @return tibble: One row per gap with last_session, last_missed and
#'   weekdays_missed; no rows when nothing is missing
#' @keywords internal
find_price_gaps <- function(price_data, as_of, max_missed_weekdays = 1) {
  validate_date_type(as_of, name = "as_of")
  validate_numeric_scalar(
    max_missed_weekdays,
    name = "max_missed_weekdays",
    gte = 0
  )

  sessions <- list_price_sessions(price_data)

  # Each session starts a group; the weekdays after it with no prices join it.
  tibble::tibble(date = seq(min(sessions), as_of - 1, by = "day")) %>%
    dplyr::filter(lubridate::wday(date, week_start = 1) <= 5) %>%
    dplyr::group_by(session_id = cumsum(date %in% sessions)) %>%
    dplyr::summarise(
      last_session = min(date),
      last_missed = max(date),
      weekdays_missed = dplyr::n() - 1L,
      .groups = "drop"
    ) %>%
    dplyr::filter(weekdays_missed > max_missed_weekdays) %>%
    dplyr::select(last_session, last_missed, weekdays_missed)
}
