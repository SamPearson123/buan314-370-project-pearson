# =====================================================================
# 05_last_update.R
# Asks the Census API for the LAST_UPDATE field for the same months and
# HS codes as 01_pull_census.R, to settle the "Version" field in
# documentation/data_provenance.md.
#
# This is a separate, small pull. It does not touch or change the raw
# file from script 01. It writes a NEW file and a summary table.
# Needs: CENSUS_API_KEY in your .Renviron (same as script 01).
# Run from the project folder. Takes several minutes (about 210 requests).
# =====================================================================

library(httr)
library(jsonlite)
library(dplyr)
library(readr)

# ---- Settings (same as script 01) -----------------------------------
api_url     <- "https://api.census.gov/data/timeseries/intltrade/imports/hs"
start_month <- "2018-01"
end_month   <- "2026-09"
hs_codes    <- c("610910", "620342")
fields      <- c("CTY_CODE", "LAST_UPDATE")
out_file    <- "data/raw/census_last_update_raw.csv"
summary_file <- "output/tables/last_update_summary.csv"

# ---- Safety checks --------------------------------------------------
if (!file.exists("README.md")) stop("Working directory is not the project folder.")
key <- Sys.getenv("CENSUS_API_KEY")
if (nchar(key) != 40) stop("CENSUS_API_KEY not found or not 40 characters.")
if (file.exists(out_file)) stop(out_file, " already exists. Not overwriting.")

pull_one <- function(month, code) {
  status <- NA_integer_
  for (attempt in 1:3) {
    resp <- tryCatch(
      GET(api_url, timeout(30),
          query = list(get = paste(fields, collapse = ","),
                       time = month, I_COMMODITY = code, key = key)),
      error = function(e) NULL)
    if (!is.null(resp)) {
      status <- status_code(resp)
      if (status %in% c(200, 204)) break
    }
    Sys.sleep(2)
  }
  df <- NULL
  if (!is.na(status) && status == 200) {
    df <- tryCatch({
      raw <- fromJSON(content(resp, "text", encoding = "UTF-8"))
      out <- as.data.frame(raw[-1, , drop = FALSE], stringsAsFactors = FALSE)
      names(out) <- raw[1, ]
      out
    }, error = function(e) NULL)
  }
  list(status = status, data = df)
}

months <- format(seq(as.Date(paste0(start_month, "-01")),
                     as.Date(paste0(end_month, "-01")), by = "month"), "%Y-%m")

pieces <- list(); statuses <- list()
for (m in months) {
  for (cd in hs_codes) {
    res <- pull_one(m, cd)
    pieces[[paste(m, cd)]] <- res$data
    statuses[[paste(m, cd)]] <- res$status
    cat(m, cd, "status", res$status, "\n")
    Sys.sleep(0.2)
  }
}
bad <- sum(!(unlist(statuses) %in% c(200, 204)))
if (bad > 0) stop(bad, " requests failed. Check your connection and run again.")

dat <- bind_rows(pieces)
write_csv(dat, out_file)

# ---- Summary: what LAST_UPDATE values exist, and how many rows each --
summ <- dat |>
  count(LAST_UPDATE, name = "rows") |>
  arrange(LAST_UPDATE)
write_csv(summ, summary_file)

cat("\nRows returned:", nrow(dat), "(script 01 returned 25,558)\n")
cat("Distinct LAST_UPDATE values:", nrow(summ), "\n")
print(as_tibble(summ), n = 50)
cat("\nSaved", out_file, "and", summary_file, "\n")
