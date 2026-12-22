#' Describe the Price Histories the Guard Kept
#'
#' A refused history that is current belongs to a ticker that still trades: Alpha
#' Vantage restarted its series, often after a merger. Interim quotes still add
#' its daily bars, but no split or dividend reaches the stored history until
#' someone looks at it. The other tickers stopped trading and need nothing.
#'
#' @param kept_histories tibble or NULL: One row per refused history, from
#'   process_batch_responses()
#' @param as_of Date: The run date
#' @param max_days_old integer: Age of the newest price in a refused history up
#'   to which the ticker still trades (default: 10)
#' @return list: `text` for the email ("" when nothing was kept) and
#'   `n_to_check`, the number of tickers that still trade
#' @keywords internal
describe_kept_histories <- function(
  kept_histories,
  as_of,
  max_days_old = 10
) {
  validate_date_type(as_of, name = "as_of")

  if (is.null(kept_histories) || nrow(kept_histories) == 0) {
    return(list(text = "", n_to_check = 0L))
  }

  still_trades <- kept_histories$last_date >= as_of - max_days_old
  tickers <- sprintf(
    "%s (%d of %d days)",
    kept_histories$ticker,
    kept_histories$days,
    kept_histories$published_days
  )
  list_tickers <- function(label, which_ones) {
    if (any(which_ones)) {
      paste0("  ", label, ": ", paste(tickers[which_ones], collapse = ", "), "\n")
    }
  }

  list(
    text = paste0(
      "Price histories kept, the new ones were much shorter:\n",
      list_tickers("Still trading, please check", still_trades),
      list_tickers("No longer trading", !still_trades),
      "\n"
    ),
    n_to_check = sum(still_trades)
  )
}
