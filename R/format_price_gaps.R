#' Format Price Gaps for the Pipeline Email
#'
#' @param price_gaps tibble: Output of find_price_gaps()
#' @return character: A warning with one line per gap, or "" when there is none
#' @keywords internal
format_price_gaps <- function(price_gaps) {
  validate_df_cols(
    price_gaps,
    c("last_session", "last_missed", "weekdays_missed")
  )

  if (nrow(price_gaps) == 0) {
    return("")
  }

  gap_lines <- sprintf(
    "  No prices on %d weekdays in a row after %s (through %s)\n",
    price_gaps$weekdays_missed,
    price_gaps$last_session,
    price_gaps$last_missed
  )

  paste0(
    "WARNING: prices are missing\n",
    paste(gap_lines, collapse = ""),
    "\n"
  )
}
