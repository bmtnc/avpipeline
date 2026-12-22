#' Is This Price History Too Short to Store?
#'
#' After a company is bought, renamed or restructured, Alpha Vantage may answer
#' for its ticker with a few days of prices. Stored, that answer would replace
#' the full history: 44 companies lost theirs that way in 2026. From one week to
#' the next a real history hardly shrinks, so one with less than `min_share` of
#' the published days is refused.
#'
#' @param days integer: Days in the new history
#' @param published_days integer: Days last published for the ticker (NA or
#'   empty for a new ticker, which is never refused)
#' @param min_share numeric: Share of the published days a new history needs
#'   (default: 0.9)
#' @return logical: TRUE when the stored history should be kept instead
#' @keywords internal
is_truncated_price_history <- function(days, published_days, min_share = 0.9) {
  isTRUE(days < min_share * published_days)
}
