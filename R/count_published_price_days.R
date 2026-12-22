#' Count the Days of Prices Last Published per Ticker
#'
#' The baseline for is_truncated_price_history(). It reads one small column of
#' the latest price artifact.
#'
#' @param bucket_name character: S3 bucket name
#' @param region character: AWS region (default: "us-east-1")
#' @return integer: Days of prices, named by ticker
#' @keywords internal
count_published_price_days <- function(bucket_name, region = "us-east-1") {
  load_price_artifact(bucket_name, region = region, columns = "ticker") %>%
    dplyr::count(ticker) %>%
    tibble::deframe()
}
