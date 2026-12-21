# =====================================================================
# 06_profile_audit.R
# Profiles every column of the raw Census file and lists problems with
# counts and three example rows each. Report only.
#   - Fixes nothing, drops nothing, saves no new data file.
#   - The only file written is documentation/data_audit.md (a report).
#   - Everything is read as text, exactly as saved by scripts/01.
#
# One row is: one supplier country, one HS code and one month of U.S. imports.
# Identified by: CTY_CODE + I_COMMODITY + time.
# =====================================================================

# install.packages(c("readr", "jsonlite"))   # run once if needed
library(readr)
library(jsonlite)

raw_file     <- "data/raw/census_imports_hs_raw.csv"
dict_file    <- "data/raw/variables.json"
out_file     <- "documentation/data_audit.md"
period_start <- "2018-01"
period_end   <- "2026-09"
hs_expected  <- c("610910", "620342")
num_cols     <- c("GEN_VAL_MO", "GEN_QY1_MO", "GEN_CHA_MO", "GEN_CIF_MO",
                  "CAL_DUT_MO", "DUT_VAL_MO", "AIR_WGT_MO", "VES_WGT_MO")
cat_cols     <- c("CTY_CODE", "CTY_NAME", "time", "I_COMMODITY")

if (!file.exists("README.md")) stop("Working directory is not the project folder.")
if (!file.exists(raw_file))    stop("Raw file not found: ", raw_file)
if (!file.exists(dict_file))   stop("Dictionary not found: ", dict_file,
                                    " (run scripts/04_provenance.R first).")

# ---- Read everything as text, change nothing ------------------------
dat <- as.data.frame(read_csv(raw_file, col_types = cols(.default = col_character()),
                              na = character(), show_col_types = FALSE),
                     stringsAsFactors = FALSE)
data_cols <- names(dat)
dat$csv_line <- seq_len(nrow(dat)) + 1          # line number in the CSV (header is line 1)
show_cols <- c("csv_line", data_cols)

# ---- Helpers --------------------------------------------------------
fmt <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)
fmt2 <- function(x) format(round(x, 2), big.mark = ",", scientific = FALSE, trim = TRUE, nsmall = 0)
is_missing <- function(x) is.na(x) | trimws(x) == ""
md_table <- function(df) {
  if (nrow(df) == 0) return("(none)")
  df[] <- lapply(df, function(x) {
    x <- as.character(x); x[is.na(x)] <- ""; gsub("|", "\\|", x, fixed = TRUE)
  })
  hdr  <- paste0("| ", paste(names(df), collapse = " | "), " |")
  sep  <- paste0("|", paste(rep("---", ncol(df)), collapse = "|"), "|")
  rows <- apply(df, 1, function(r) paste0("| ", paste(r, collapse = " | "), " |"))
  c(hdr, sep, rows)
}

num <- lapply(dat[num_cols], function(x) suppressWarnings(as.numeric(x)))
n_rows <- nrow(dat)

# ---- 1. Column profile ----------------------------------------------
profile <- do.call(rbind, lapply(data_cols, function(cn) {
  x <- dat[[cn]]
  non_missing <- x[!is_missing(x)]
  parses <- length(non_missing) > 0 &&
            all(!is.na(suppressWarnings(as.numeric(non_missing))))
  data.frame(column = cn,
             stored_as = "text",
             rows_missing = fmt(sum(is_missing(x))),
             share_missing_pct = fmt2(100 * mean(is_missing(x))),
             distinct_values = fmt(length(unique(x))),
             every_value_parses_as_number = if (parses) "yes" else "no",
             stringsAsFactors = FALSE)
}))

num_stats <- do.call(rbind, lapply(num_cols, function(cn) {
  v <- num[[cn]]
  data.frame(column = cn, minimum = fmt2(min(v, na.rm = TRUE)),
             median = fmt2(median(v, na.rm = TRUE)),
             mean = fmt2(mean(v, na.rm = TRUE)),
             maximum = fmt2(max(v, na.rm = TRUE)),
             stringsAsFactors = FALSE)
}))

top_vals <- do.call(rbind, lapply(cat_cols, function(cn) {
  tb <- sort(table(dat[[cn]]), decreasing = TRUE)
  tb <- head(tb, 10)
  data.frame(column = cn, rank = seq_along(tb), value = names(tb),
             count = fmt(as.integer(tb)), stringsAsFactors = FALSE)
}))

# ---- 2. Problems ----------------------------------------------------
problems <- data.frame(problem = character(), rows_affected = character(),
                       stringsAsFactors = FALSE)
detail <- character()
add_problem <- function(title, how, idx, note = NULL, cols = show_cols) {
  idx[is.na(idx)] <- FALSE
  n <- sum(idx)
  problems <<- rbind(problems, data.frame(problem = title, rows_affected = fmt(n),
                                          stringsAsFactors = FALSE))
  detail <<- c(detail, "", paste0("### ", title), "",
               paste0("How found: ", how), "",
               paste0("Rows affected: ", fmt(n), " of ", fmt(n_rows)), "")
  if (!is.null(note)) detail <<- c(detail, note, "")
  if (n > 0) {
    ex <- dat[which(idx)[seq_len(min(3, n))], cols, drop = FALSE]
    detail <<- c(detail, "Three example rows (first three in file order):", "", md_table(ex), "")
  } else {
    detail <<- c(detail, "No rows found.", "")
  }
}

# Duplicated identifiers
key <- paste(dat$CTY_CODE, dat$I_COMMODITY, dat$time, sep = "|")
dup_key <- duplicated(key) | duplicated(key, fromLast = TRUE)
add_problem("Duplicated identifiers (CTY_CODE + I_COMMODITY + time)",
            "Rows whose country code, HS code and month all appear on another row.", dup_key,
            note = paste0("Distinct identifiers that repeat: ", fmt(length(unique(key[dup_key])))))
dup_row <- duplicated(dat[data_cols]) | duplicated(dat[data_cols], fromLast = TRUE)
add_problem("Fully duplicated rows (all 12 columns identical)",
            "Rows identical to another row in every column.", dup_row)

# Missing / blank cells
any_missing <- Reduce(`|`, lapply(data_cols, function(cn) is_missing(dat[[cn]])))
add_problem("Missing or blank values in any column",
            "Cell is empty or only spaces.", any_missing)

# Non-numeric text and negatives in numeric columns
bad_text <- Reduce(`|`, lapply(num_cols, function(cn) !is_missing(dat[[cn]]) & is.na(num[[cn]])))
add_problem("Text that is not a number in a numeric column",
            "Non-blank value in one of the eight measure columns that cannot be read as a number.",
            bad_text)
negative <- Reduce(`|`, lapply(num_cols, function(cn) !is.na(num[[cn]]) & num[[cn]] < 0))
add_problem("Negative values in a measure column",
            "Any of the eight measure columns below 0.", negative)

# Impossible / implausible values
add_problem("GEN_QY1_MO equal to 0 (quantity)",
            "Value is exactly 0. Rows shown are the first three; the column profile shows whether every row is 0.",
            !is.na(num$GEN_QY1_MO) & num$GEN_QY1_MO == 0)
wgt <- rowSums(cbind(num$AIR_WGT_MO, num$VES_WGT_MO), na.rm = TRUE)
add_problem("Import value above 0 but air + vessel weight is 0",
            "GEN_VAL_MO > 0 and AIR_WGT_MO + VES_WGT_MO = 0.",
            !is.na(num$GEN_VAL_MO) & num$GEN_VAL_MO > 0 & wgt == 0,
            note = "This count includes country-grouping rows, which are listed separately below.")
add_problem("Import value equal to 0",
            "GEN_VAL_MO = 0.", !is.na(num$GEN_VAL_MO) & num$GEN_VAL_MO == 0)
add_problem("CIF value below customs value",
            "GEN_CIF_MO < GEN_VAL_MO. Per the Census statistics guide (section 2), CIF is customs value plus charges, so it should not be lower.",
            !is.na(num$GEN_CIF_MO) & !is.na(num$GEN_VAL_MO) & num$GEN_CIF_MO < num$GEN_VAL_MO)
add_problem("Calculated duty above dutiable value",
            "CAL_DUT_MO > DUT_VAL_MO.",
            !is.na(num$CAL_DUT_MO) & !is.na(num$DUT_VAL_MO) & num$CAL_DUT_MO > num$DUT_VAL_MO)
add_problem("Charges above import value",
            "GEN_CHA_MO > GEN_VAL_MO.",
            !is.na(num$GEN_CHA_MO) & !is.na(num$GEN_VAL_MO) & num$GEN_CHA_MO > num$GEN_VAL_MO)
uv <- ifelse(wgt > 0, num$GEN_VAL_MO / wgt, NA_real_)
q  <- quantile(uv, c(0.25, 0.75), na.rm = TRUE)
lo <- q[1] - 3 * (q[2] - q[1]); hi <- q[2] + 3 * (q[2] - q[1])
add_problem("Extreme import value per kg of weight",
            paste0("GEN_VAL_MO / (AIR_WGT_MO + VES_WGT_MO) outside Q1 - 3 x IQR and Q3 + 3 x IQR, computed on rows with weight above 0. ",
                   "Lower bound ", fmt2(lo), ", upper bound ", fmt2(hi), ". This is a screening rule I chose, not a Census rule."),
            !is.na(uv) & (uv < lo | uv > hi),
            note = "Value per kg is a derived figure shown here only to find unusual rows; it is not added to any file.")

# Categories
add_problem("Country codes that are not individual countries",
            "CTY_CODE does not match four digits starting 1 to 7. These are totals, regions and other groupings.",
            !grepl("^[1-7][0-9]{3}$", dat$CTY_CODE))
names_per_code <- tapply(dat$CTY_NAME, dat$CTY_CODE, function(x) length(unique(x)))
multi_code <- names(names_per_code)[names_per_code > 1]
add_problem("One country code with more than one country name",
            "Same CTY_CODE appears with different CTY_NAME spellings.",
            dat$CTY_CODE %in% multi_code,
            note = paste0("Codes affected: ", if (length(multi_code)) paste(head(multi_code, 10), collapse = ", ") else "none"))
codes_per_name <- tapply(dat$CTY_CODE, dat$CTY_NAME, function(x) length(unique(x)))
multi_name <- names(codes_per_name)[codes_per_name > 1]
add_problem("One country name with more than one country code",
            "Same CTY_NAME appears with different CTY_CODE values.",
            dat$CTY_NAME %in% multi_name,
            note = paste0("Names affected: ", if (length(multi_name)) paste(head(multi_name, 10), collapse = "; ") else "none"))
norm <- gsub("[^a-z0-9]", "", tolower(dat$CTY_NAME))
spell_per_norm <- tapply(dat$CTY_NAME, norm, function(x) length(unique(x)))
multi_spell <- names(spell_per_norm)[spell_per_norm > 1]
add_problem("Country names that differ only by capitals, spaces or punctuation",
            "Names that are identical after lower-casing and removing spaces and punctuation, but spelled differently.",
            norm %in% multi_spell,
            note = paste0("Spelling groups affected: ", length(multi_spell)))
add_problem("HS code other than the two requested",
            paste0("I_COMMODITY is not ", paste(hs_expected, collapse = " or "), "."),
            !(dat$I_COMMODITY %in% hs_expected))

# Dates
fmt_ok <- grepl("^[0-9]{4}-[0-9]{2}$", dat$time)
add_problem("Month not written as YYYY-MM",
            "time does not match four digits, a dash and two digits.", !fmt_ok)
add_problem(paste0("Month outside the stated period (", period_start, " to ", period_end, ")"),
            "time is in YYYY-MM form but earlier than the start or later than the end.",
            fmt_ok & (dat$time < period_start | dat$time > period_end))

# ---- 3. Wrong type --------------------------------------------------
all_parse <- vapply(data_cols, function(cn) {
  v <- dat[[cn]][!is_missing(dat[[cn]])]
  length(v) > 0 && all(!is.na(suppressWarnings(as.numeric(v))))
}, logical(1))
stored_text_but_numeric <- data_cols[all_parse]
type_issue <- c("", "### Columns stored as the wrong type", "",
  paste0("How found: every non-blank value in the column reads as a number, but the file stores it as text. ",
         "All 12 columns are text in the raw file by design (script 01 saves the API's text unchanged)."),
  "", paste0("Columns affected: ", length(stored_text_but_numeric), " (",
             paste(stored_text_but_numeric, collapse = ", "), ")"), "",
  "Three example rows (first three in file order, only these columns):", "",
  md_table(dat[1:min(3, n_rows), c("csv_line", stored_text_but_numeric), drop = FALSE]), "",
  paste0("Also stored as text: `time` (a year-month) and `CTY_CODE` / `I_COMMODITY` (codes; text is the correct type for codes)."), "")

# ---- 4. Columns the dictionary does not explain ---------------------
dict <- fromJSON(dict_file)$variables
dict_tbl <- do.call(rbind, lapply(data_cols, function(cn) {
  lab <- dict[[cn]]$label
  data.frame(column = cn,
             in_dictionary = if (is.null(lab)) "NO" else "yes",
             dictionary_label = if (is.null(lab)) "NOT IN DICTIONARY" else lab,
             label_states_a_unit = if (is.null(lab)) "not applicable" else
               if (grepl("kg|kilogram|dollar|usd|\\$", lab, ignore.case = TRUE)) "yes" else "no",
             stringsAsFactors = FALSE)
}))
not_in_dict <- sum(dict_tbl$in_dictionary == "NO")
no_unit_numeric <- sum(dict_tbl$column %in% num_cols & dict_tbl$label_states_a_unit == "no")
dict_issue <- c("", "### Columns the data dictionary does not explain", "",
  paste0("How found: each column name looked up in `data/raw/variables.json`. ",
         "Columns not in the dictionary: ", not_in_dict, ". ",
         "Measure columns whose label states no unit: ", no_unit_numeric, " of ", length(num_cols), "."),
  "", md_table(dict_tbl), "")

# ---- 5. Write the report --------------------------------------------
report <- c(
  "# Data audit (raw Census file)",
  "",
  paste0("Generated by `scripts/06_profile_audit.R` on ", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), " (local time)."),
  "Report only: nothing was fixed, dropped or recoded, and no data file was saved.",
  "",
  paste0("File: `", raw_file, "`. ", fmt(n_rows), " rows, ", length(data_cols), " columns."),
  "One row is one supplier country, one HS code and one month of U.S. imports, identified by CTY_CODE + I_COMMODITY + time.",
  paste0("Stated period: ", period_start, " to ", period_end, ". Data dictionary: `", dict_file, "`."),
  "",
  "## Column profile",
  "",
  md_table(profile),
  "",
  "## Numeric columns: minimum, median, mean, maximum",
  "",
  md_table(num_stats),
  "",
  "## Categorical columns: ten most common values and counts",
  "",
  md_table(top_vals),
  "",
  "## Problems found (summary)",
  "",
  md_table(problems),
  "",
  "## Problem details with example rows",
  detail,
  type_issue,
  dict_issue
)
writeLines(report, out_file, useBytes = TRUE)

cat("Saved", out_file, "\n\n")
print(problems, row.names = FALSE)
