# =====================================================================
# 01_pull_census.R
# Pulls monthly U.S. import data for two apparel garments from the
# U.S. Census Bureau API and saves it, unchanged, to data/raw/.
#
# Source:  https://api.census.gov/data/timeseries/intltrade/imports/hs
# Needs:   a free Census API key stored as CENSUS_API_KEY in your .Renviron
# Run from the project folder (open the .Rproj or set the working directory there).
# Takes several minutes: about 210 requests are made.
# =====================================================================

# install.packages(c("httr", "jsonlite", "dplyr", "readr"))   # run once if needed
library(httr)
library(jsonlite)
library(dplyr)
library(readr)

# ---- Settings (change only here) ------------------------------------
api_url     <- "https://api.census.gov/data/timeseries/intltrade/imports/hs"
start_month <- "2018-01"
end_month   <- "2026-09"          # fixed so the project can be rebuilt the same way
hs_codes    <- c("610910",        # knit cotton T-shirts
                 "620342")        # men's cotton trousers
fields <- c("CTY_CODE", "CTY_NAME",
            "GEN_VAL_MO", "GEN_QY1_MO", "GEN_CHA_MO", "GEN_CIF_MO",
            "CAL_DUT_MO", "DUT_VAL_MO", "AIR_WGT_MO", "VES_WGT_MO")
raw_file <- "data/raw/census_imports_hs_raw.csv"
log_file <- "data/raw/census_pull_log.csv"

# ---- Safety checks --------------------------------------------------
if (!file.exists("README.md")) {
  stop("Working directory is not the project folder. In RStudio, open the project, ",
       "or use Session > Set Working Directory.")
}
key <- Sys.getenv("CENSUS_API_KEY")
if (nchar(key) != 40) {
  stop("CENSUS_API_KEY not found or not 40 characters. Run usethis::edit_r_environ(), ",
       "add the line CENSUS_API_KEY=your_key, save, and restart R.")
}
if (file.exists(raw_file)) {
  stop(raw_file, " already exists. Raw files are never overwritten. ",
       "To re-pull, move or rename the old file yourself first.")
}

# ---- One request ----------------------------------------------------
# Returns the HTTP status and the data (or NULL). 200 = data, 204 = no data.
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
    Sys.sleep(2)   # wait, then retry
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

# ---- Loop over months and garment codes -----------------------------
months <- format(seq(as.Date(paste0(start_month, "-01")),
                     as.Date(paste0(end_month, "-01")), by = "month"), "%Y-%m")

pieces  <- list()
log_rows <- list()
for (m in months) {
  for (cd in hs_codes) {
    res <- pull_one(m, cd)
    n   <- if (is.null(res$data)) 0L else nrow(res$data)
    pieces[[paste(m, cd)]]   <- res$data
    log_rows[[paste(m, cd)]] <- data.frame(time = m, hs_code = cd,
                                           http_status = res$status, rows = n)
    cat(m, cd, "status", res$status, "rows", n, "\n")
    Sys.sleep(0.2)
  }
}
pull_log <- bind_rows(log_rows)
pull_log$pulled_at <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")

# ---- Stop before saving if any request truly failed -----------------
failed <- pull_log |> filter(is.na(http_status) | !http_status %in% c(200, 204))
if (nrow(failed) > 0) {
  write_csv(pull_log, log_file)
  print(failed)
  stop("Some requests failed (listed above, log saved to ", log_file, "). ",
       "Delete that log file, check your internet connection, and run the script again.")
}

# ---- Save the raw data exactly as returned (all columns as text) ----
raw_data <- bind_rows(pieces)
write_csv(raw_data, raw_file)
write_csv(pull_log, log_file)

size_mb <- file.size(raw_file) / 1e6
cat("\nSaved", nrow(raw_data), "rows to", raw_file, "\n")
cat("File size:", round(size_mb, 2), "MB\n")
cat("Months with no data (status 204):", sum(pull_log$http_status == 204), "\n")
if (size_mb > 50) warning("File is over 50 MB. Do not commit it to GitHub.")
cat("The exploration run returned 25,558 rows through 2026-09. The Census revises\n",
    "earlier months each April, so a small difference is possible.\n")
