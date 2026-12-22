#' List Recent Price Sessions
#'
#' The dates on which most of the usual names have a price. A date with a few
#' stray bars is not a session: Presidents' Day 2026 has two, for example.
#'
#' @param price_data tibble: Daily prices, one row per ticker and date
#' @param n_dates integer: Most recent dates to look at (default: 60)
#' @param min_name_share numeric: Share of the usual number of names a date
#'   needs, against the median of those dates (default: 0.95)
#' @return Date vector: Sessions, oldest first
#' @keywords internal
list_price_sessions <- function(
  price_data,
  n_dates = 60,
  min_name_share = 0.95
) {
  validate_df_cols(price_data, c("ticker", "date"))
  validate_non_empty(price_data, name = "price_data")

  price_data %>%
    dplyr::count(date) %>%
    dplyr::slice_max(date, n = n_dates) %>%
    dplyr::filter(n >= min_name_share * stats::median(n)) %>%
    dplyr::arrange(date) %>%
    dplyr::pull(date)
}
