# =====================================================================
# 02_audit.R
# Read-only inspection of the raw Census file. Nothing is cleaned,
# renamed or filtered, and the raw file is never changed.
# Saves two small summary tables to output/tables/ for documentation/data_audit.md.
# =====================================================================

# install.packages(c("dplyr", "readr", "jsonlite", "tibble"))   # run once if needed
library(dplyr)
library(readr)
library(jsonlite)
library(tibble)

raw_file <- "data/raw/census_imports_hs_raw.csv"
dict_url <- "https://api.census.gov/data/timeseries/intltrade/imports/hs/variables.json"

if (!file.exists("README.md")) stop("Working directory is not the project folder.")
if (!file.exists(raw_file)) stop("Run scripts/01_pull_census.R first.")

# Read everything as text so nothing is changed on the way in
apparel <- read_csv(raw_file, col_types = cols(.default = col_character()),
                    na = character(), show_col_types = FALSE)

# ---- Data dictionary, quoted from the source ------------------------
dict <- tryCatch(fromJSON(dict_url)$variables, error = function(e) NULL)
dict_label <- function(col) {
  if (is.null(dict)) return("undocumented (dictionary could not be downloaded)")
  lab <- dict[[col]]$label
  if (is.null(lab)) "undocumented" else lab
}

# ---- Column report --------------------------------------------------
id_like <- c("CTY_CODE", "CTY_NAME", "I_COMMODITY", "time")

col_report <- tibble(
  column          = names(apparel),
  pct_missing     = sapply(apparel, function(x) round(100 * mean(is.na(x) | x == ""), 2)),
  pct_exact_zero  = sapply(apparel, function(x) round(100 * mean(x == "0", na.rm = TRUE), 2)),
  numeric_looking = sapply(apparel, function(x) {
    v <- x[!is.na(x) & x != ""]
    length(v) > 0 && all(!is.na(suppressWarnings(as.numeric(v))))
  }),
  distinct_values = sapply(apparel, function(x) length(unique(x)))
) |>
  mutate(kind = if_else(column %in% id_like, "categorical/identifier",
                if_else(numeric_looking, "numeric", "categorical")),
         dictionary = sapply(column, dict_label))

# ---- Summary figures ------------------------------------------------
wgt_air <- suppressWarnings(as.numeric(apparel$AIR_WGT_MO))
wgt_ves <- suppressWarnings(as.numeric(apparel$VES_WGT_MO))
qty1    <- suppressWarnings(as.numeric(apparel$GEN_QY1_MO))
is_country <- grepl("^[1-7][0-9]{3}$", apparel$CTY_CODE)

summary_tbl <- tibble(
  item = c("rows", "columns",
           "numeric columns", "categorical/identifier columns",
           "categorical columns with exactly two values",
           "earliest month", "latest month",
           "duplicated identifiers (CTY_CODE + I_COMMODITY + time)",
           "rows for totals or groupings (not individual countries)",
           "rows for individual countries",
           "rows where air and vessel weight are both zero",
           "rows where GEN_QY1_MO is zero (share)",
           "row count stated on the source page"),
  value = c(nrow(apparel), ncol(apparel),
            sum(col_report$kind == "numeric"),
            sum(col_report$kind != "numeric"),
            paste(col_report$column[col_report$kind != "numeric" &
                                    col_report$distinct_values == 2], collapse = ", "),
            min(apparel$time), max(apparel$time),
            sum(duplicated(apparel[, c("CTY_CODE", "I_COMMODITY", "time")])),
            sum(!is_country), sum(is_country),
            sum(wgt_air == 0 & wgt_ves == 0, na.rm = TRUE),
            paste0(round(100 * mean(qty1 == 0, na.rm = TRUE), 2), "%"),
            "not stated")
)

# ---- Print everything ------------------------------------------------
options(width = 200)
cat("\n=== SUMMARY ===\n");        print(summary_tbl, n = Inf, width = Inf)
cat("\n=== COLUMN REPORT ===\n");  print(col_report, n = Inf, width = Inf)

set.seed(1)
cat("\n=== FIVE SAMPLE ROWS ===\n")
print(apparel[sample(nrow(apparel), 5), ], width = Inf)

cat("\n=== VERIFY: row count and duplicated identifiers ===\n")
cat("Rows in file:", nrow(apparel), "| stated on source page: not stated\n")
cat("Duplicated identifiers:",
    sum(duplicated(apparel[, c("CTY_CODE", "I_COMMODITY", "time")])), "\n")

# ---- Save the two tables --------------------------------------------
dir.create("output/tables", showWarnings = FALSE, recursive = TRUE)
write_csv(summary_tbl, "output/tables/audit_summary.csv")
write_csv(col_report,  "output/tables/audit_columns.csv")
cat("\nSaved output/tables/audit_summary.csv and output/tables/audit_columns.csv\n")
