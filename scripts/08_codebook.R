# =====================================================================
# 08_codebook.R
# Writes documentation/codebook.md: one row per column of the processed file.
#   - Type, share missing and observed ranges are COMPUTED from the processed file.
#   - Labels of source columns are QUOTED from the publisher's data dictionary
#     (data/raw/variables.json). Where the dictionary is silent the label is
#     UNDOCUMENTED and is left for the student to write.
#   - Units, "from", transformation and notes are written by hand below,
#     following documentation/cleaning_plan.md and wrangling_log.md.
# Report only: no data file is changed or saved.
# =====================================================================

# install.packages(c("readr", "jsonlite"))   # run once if needed
library(readr)
library(jsonlite)

proc_file <- "data/processed/apparel_imports_analysis.csv"
dict_file <- "data/raw/variables.json"
out_file  <- "documentation/codebook.md"

if (!file.exists("README.md"))  stop("Working directory is not the project folder.")
if (!file.exists(proc_file))    stop("Run scripts/07_clean_plan.R first.")
if (!file.exists(dict_file))    stop("Dictionary not found: ", dict_file)

# The CSV carries no type information, so the types are set here (codes stay text).
d <- read_csv(proc_file, show_col_types = FALSE,
              col_types = cols(country_code = col_character(), country_name = col_character(),
                               hs_code = col_character(), garment = col_character(),
                               month = col_date(), year = col_integer(),
                               month_of_year = col_integer(), rise_5pct = col_integer(),
                               charges_exceed_value = col_integer(),
                               extreme_unit_value = col_integer(), .default = col_double()))
n_rows <- nrow(d)
dict <- fromJSON(dict_file)$variables

# ---- Hand-written parts, one entry per variable ---------------------
meta <- list(); checks <- list()
v <- function(name, from, dict_col, units, rule, check, transform, notes) {
  meta[[name]]   <<- list(from = from, dict_col = dict_col, units = units, rule = rule,
                          transform = transform, notes = notes)
  checks[[name]] <<- check
}
cur_unknown <- "UNDOCUMENTED. The dictionary gives no unit and no Census page read gives the currency (see `data_provenance.md`)."
kg_note     <- "The dictionary gives no unit. Kilograms comes from the Census Guide to International Trade Statistics, section 2 (shipping weight), not from the dictionary."
nonneg <- function(x) x >= 0

v("country_code", "`CTY_CODE`", "CTY_CODE", "not applicable", "4 digits, first digit 1 to 7",
  function(x) grepl("^[1-7][0-9]{3}$", x),
  "Renamed. Rows for totals and country groupings removed first (4,224 rows, step 7.1).",
  "Text because a code is a label, not an amount. Individual countries only.")
v("country_name", "`CTY_NAME`", "CTY_NAME", "not applicable", "any non-blank text",
  function(x) nzchar(trimws(x)), "Renamed.", "Each name goes with one code and each code with one name (checked in step 7.11).")
v("hs_code", "`I_COMMODITY`", "I_COMMODITY", "not applicable", "610910 or 620342",
  function(x) x %in% c("610910", "620342"), "Renamed.",
  "Text because a code is a label, not an amount. Only the two HS codes requested in the pull.")
v("garment", "`I_COMMODITY`", NA, "not applicable", "T-shirts or Trousers",
  function(x) x %in% c("T-shirts", "Trousers"),
  "Created: T-shirts if `hs_code` is 610910, Trousers if 620342 (plan item 12).",
  "Short labels chosen by the analyst. They match the HTS product descriptions of 6109.10 and 6203.42 in the 2018 (Revision 8) and 2026 (Revision 20) editions (see `data_provenance.md`).")
v("month", "`time`", "time", "calendar month, stored as the first day of the month",
  "first day of a month from 2018-01 to 2026-09",
  function(x) x >= as.Date("2018-01-01") & x <= as.Date("2026-09-01") & format(x, "%d") == "01",
  "Renamed. Year-month text turned into a date, first day of the month (plan items 10 and 11).",
  "The day is always 01 and carries no meaning. The data are monthly.")
v("year", "`time`", NA, "calendar year", "2018 to 2026", function(x) x >= 2018 & x <= 2026,
  "Created: the year of `month` (plan item 12).", "")
v("month_of_year", "`time`", NA, "month number, 1 = January", "1 to 12", function(x) x >= 1 & x <= 12,
  "Created: the month number of `month` (plan item 12).",
  "A category stored as a number: 12 is December, not twelve of anything. Needed as a driver for the predictive version.")
v("import_value", "`GEN_VAL_MO`", "GEN_VAL_MO", cur_unknown, "0 or more (project expectation; the dictionary gives no range)", nonneg,
  "Renamed. Converted from text to a number.",
  "General imports, customs value. Excludes freight, insurance and duties (Census statistics guide, section 2).")
v("quantity_1", "`GEN_QY1_MO`", "GEN_QY1_MO", "UNDOCUMENTED in the dictionary. All values are missing.",
  "every value missing (project expectation)", function(x) rep(FALSE, length(x)),
  "Renamed. Converted to a number, then every value marked missing (plan item 3, step 7.6).",
  "Raw values were 0 in every row. Census says quantity is only used at the 10-digit HS level and this pull is 6-digit, so the zeros were not real counts. Not used in the analysis.")
v("charges", "`GEN_CHA_MO`", "GEN_CHA_MO", cur_unknown, "0 or more (project expectation; the dictionary gives no range)", nonneg,
  "Renamed. Converted from text to a number.",
  "General imports, import charges: freight, insurance and other costs of getting the goods to the U.S. (Census statistics guide, section 2).")
v("cif_value", "`GEN_CIF_MO`", "GEN_CIF_MO", cur_unknown, "0 or more (project expectation; the dictionary gives no range)", nonneg,
  "Renamed. Converted from text to a number.",
  "General imports basis. Census guide, section 2: CIF is customs value plus import charges.")
v("calculated_duty", "`CAL_DUT_MO`", "CAL_DUT_MO", cur_unknown, "0 or more (project expectation; the dictionary gives no range)", nonneg,
  "Renamed. Converted to a number. Marked missing in the 2 rows where it exceeded `dutiable_value` (plan item 4, step 7.5).",
  "Imports-for-consumption basis. Calculated duty, not duty actually paid, and excludes antidumping and countervailing duties (Census statistics guide, section 2).")
v("dutiable_value", "`DUT_VAL_MO`", "DUT_VAL_MO", cur_unknown, "0 or more (project expectation; the dictionary gives no range)", nonneg,
  "Renamed. Converted from text to a number.", "Imports-for-consumption basis, so not on the same basis as `import_value`.")
v("air_weight_kg", "`AIR_WGT_MO`", "AIR_WGT_MO", paste("Kilograms.", kg_note), "0 or more (project expectation; the dictionary gives no range)", nonneg,
  "Renamed. Converted from text to a number.", "Air shipments only. Goods moved by truck or rail have no weight.")
v("vessel_weight_kg", "`VES_WGT_MO`", "VES_WGT_MO", paste("Kilograms.", kg_note), "0 or more (project expectation; the dictionary gives no range)", nonneg,
  "Renamed. Converted from text to a number.", "Vessel shipments only. Goods moved by truck or rail have no weight.")
v("weight_kg", "`AIR_WGT_MO`, `VES_WGT_MO`", NA, paste("Kilograms.", kg_note), "above 0", function(x) x > 0,
  "Created: `air_weight_kg` + `vessel_weight_kg`. Rows where it is 0 removed (4,678 rows, step 7.2).",
  "Air plus vessel only, so it understates goods moved by truck or rail.")
v("unit_value_kg", "`GEN_VAL_MO`, `AIR_WGT_MO`, `VES_WGT_MO`", NA, "currency UNDOCUMENTED per kilogram", "above 0", function(x) x > 0,
  "Created: `import_value` / `weight_kg` (step 7.3).", "The outcome measure. Customs value excludes freight and duties.")
v("freight_per_kg", "`GEN_CHA_MO`, `AIR_WGT_MO`, `VES_WGT_MO`", NA, "currency UNDOCUMENTED per kilogram", "0 or more", nonneg,
  "Created: `charges` / `weight_kg` (step 7.3).", "Both this column and `unit_value_kg` are divided by the same weight, so they may be linked partly by construction.")
v("landed_cost_kg", "`GEN_CIF_MO`, `CAL_DUT_MO`, `AIR_WGT_MO`, `VES_WGT_MO`", NA, "currency UNDOCUMENTED per kilogram", "above 0", function(x) x > 0,
  "Created: (`cif_value` + `calculated_duty`) / `weight_kg` (step 7.3). Marked missing in the 2 duty rows (step 7.5).",
  "CIF is on a general-imports basis and duty on an imports-for-consumption basis.")
v("duty_rate", "`CAL_DUT_MO`, `DUT_VAL_MO`", NA, "proportion (0.05 = 5%)", "0 or more", nonneg,
  "Created: `calculated_duty` / `dutiable_value` (step 7.3). Blank where `dutiable_value` is 0 and in the 2 duty rows (step 7.5).",
  "Blank, not 0, where no dutiable value was reported.")
v("unit_value_lag12", "`GEN_VAL_MO`, `AIR_WGT_MO`, `VES_WGT_MO`", NA, "currency UNDOCUMENTED per kilogram", "above 0", function(x) x > 0,
  "Created: `unit_value_kg` for the same country and HS code in the same calendar month one year earlier (step 7.4). Blank if there is none.",
  "Matched on the calendar month, not on row position.")
v("yoy_change", "`GEN_VAL_MO`, `AIR_WGT_MO`, `VES_WGT_MO`", NA, "proportion (0.05 = 5%)", "above -1", function(x) x > -1,
  "Created: `unit_value_kg` / `unit_value_lag12` - 1 (step 7.4). Blank where `unit_value_lag12` is blank.", "")
v("rise_5pct", "`GEN_VAL_MO`, `AIR_WGT_MO`, `VES_WGT_MO`", NA, "none", "0 or 1 (1 = yes, 0 = no)", function(x) x %in% c(0L, 1L),
  "Created: 1 if `yoy_change` is 0.05 or more, otherwise 0 (step 7.4). Blank where `yoy_change` is blank.",
  "A yes-or-no category, not an amount. The yes/no target for the predictive version.")
v("charges_exceed_value", "`GEN_CHA_MO`, `GEN_VAL_MO`", NA, "none", "0 or 1 (1 = yes, 0 = no)", function(x) x %in% c(0L, 1L),
  "Created: 1 if `charges` is above `import_value`, otherwise 0 (plan item 5, step 7.7). No values changed.",
  "A marker only. The rows were kept.")
v("extreme_unit_value", "`GEN_VAL_MO`, `AIR_WGT_MO`, `VES_WGT_MO`", NA, "none", "0 or 1 (1 = yes, 0 = no)", function(x) x %in% c(0L, 1L),
  "Created: 1 if `unit_value_kg` is below -223.69 or above 332.26, otherwise 0 (plan item 6, step 7.7). Bounds are Q1 - 3 x IQR and Q3 + 3 x IQR over the 25,558 raw rows with weight above 0.",
  "A marker only, from a screening rule the analyst chose. It is not a Census rule and not a finding of error. The rows were kept.")

if (!setequal(names(d), names(meta))) {
  stop("Codebook entries and file columns differ. In the file only: ",
       paste(setdiff(names(d), names(meta)), collapse = ", "),
       ". In the codebook only: ", paste(setdiff(names(meta), names(d)), collapse = ", "))
}

# ---- Student labels (drafted by the assistant from each formula, approved by the student 2026-12-20)
# These columns are not in the publisher's dictionary, so the label is the student's own.
student_labels <- c(
  garment = "Garment name for the HS code: T-shirts for 610910, Trousers for 620342",
  year = "Calendar year of the month",
  month_of_year = "Calendar month number, 1 (January) to 12 (December); a category, not an amount",
  weight_kg = "Total shipping weight in kilograms: air weight plus vessel weight",
  unit_value_kg = "Import value per kilogram of shipping weight (currency not documented)",
  freight_per_kg = "Import charges per kilogram of shipping weight",
  landed_cost_kg = "CIF value plus calculated duty, per kilogram of shipping weight",
  duty_rate = "Calculated duty as a share of dutiable value",
  unit_value_lag12 = "Import value per kilogram for the same country and garment in the same month one year earlier",
  yoy_change = "Change in value per kilogram from the same month a year earlier, as a proportion",
  rise_5pct = "Yes/no flag: 1 if value per kilogram is at least 5% above the same month a year earlier, 0 if not",
  charges_exceed_value = "Yes/no flag: 1 if import charges are larger than the import value, 0 if not",
  extreme_unit_value = "Yes/no flag: 1 if value per kilogram is below -223.69 or above 332.26, the screening range chosen for this project, 0 if not")

# ---- Computed parts --------------------------------------------------
fmt <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)
num_fmt <- function(x, big = TRUE) format(round(x, 4), big.mark = if (big) "," else "", scientific = FALSE, trim = TRUE)
type_of <- function(x) if (inherits(x, "Date")) "date" else if (is.character(x)) "text" else
  if (is.integer(x)) "whole number" else "number"
observed <- function(x, big = TRUE) {
  nn <- x[!is.na(x)]
  if (length(nn) == 0) return("no values (all missing)")
  if (is.character(nn)) {
    u <- sort(unique(nn))
    if (length(u) <= 6) paste0("values ", paste(u, collapse = ", ")) else paste0(fmt(length(u)), " distinct values")
  } else if (inherits(nn, "Date")) {
    paste0(format(min(nn)), " to ", format(max(nn)))
  } else paste0(num_fmt(min(nn), big), " to ", num_fmt(max(nn), big))
}
esc <- function(s) gsub("|", "\\|", s, fixed = TRUE)

rows <- character(); verify <- data.frame(variable = character(), stated = character(),
                                          rows_outside = integer(), stringsAsFactors = FALSE)
undocumented <- character()
for (nm in names(d)) {
  m <- meta[[nm]]; x <- d[[nm]]; nn <- x[!is.na(x)]
  n_na <- sum(is.na(x))
  outside <- sum(!checks[[nm]](nn))
  verify[nrow(verify) + 1, ] <- list(nm, m$rule, outside)
  if (!is.na(m$dict_col)) {
    lab <- dict[[m$dict_col]]$label
    if (is.null(lab)) stop("Dictionary has no label for ", m$dict_col)
    label <- paste0("\"", lab, "\"")
    notes <- paste0("Label quoted from `data/raw/variables.json`, entry `", m$dict_col, "`. ", m$notes)
  } else {
    if (nm %in% names(student_labels)) {
      label <- paste0(student_labels[[nm]], " (student label; UNDOCUMENTED in the dictionary)")
      notes <- paste0("Not in `variables.json`. Label written by the student (drafted by the assistant from the formula, approved by the student 2026-12-20). ", m$notes)
    } else {
      label <- "UNDOCUMENTED"
      notes <- paste0("Not in `variables.json`. Label left for the student. ", m$notes)
    }
    undocumented <- c(undocumented, nm)
  }
  rows <- c(rows, paste0("| ", paste(esc(c(
    paste0("`", nm, "`"), label, type_of(x), m$units,
    paste0("Observed: ", observed(x, big = (nm != "year")), ". Expected: ", m$rule, "."),
    paste0(format(round(100 * n_na / n_rows, 2), nsmall = 2), "% (", fmt(n_na), " of ", fmt(n_rows), ")"),
    m$from, m$transform, trimws(notes))), collapse = " | "), " |"))
}

bad <- verify[verify$rows_outside > 0, ]
# ---- Yes/no variables coded 0 and 1 ----------------------------------
# Found from the data: numeric columns whose values are only 0, 1 or blank.
# The meaning of each code is written by hand here; the counts are computed.
# (Rows of this table start with the bold name, not the backticked name, so that
# 09_validate.R still finds exactly one codebook row per variable.)
coding <- list(
  rise_5pct = c(one = "`unit_value_kg` is 5% or more above the same month a year earlier for the same country and garment (`yoy_change` is 0.05 or more)",
                zero = "`unit_value_kg` is less than 5% above the same month a year earlier (a smaller rise, no change or a fall)",
                blank = "No value for the same country and garment a year earlier"),
  charges_exceed_value = c(one = "`charges` is larger than `import_value`",
                           zero = "`charges` is not larger than `import_value`",
                           blank = "Never blank"),
  extreme_unit_value = c(one = "`unit_value_kg` is below -223.69 or above 332.26 (the screening range chosen for this project)",
                         zero = "`unit_value_kg` is inside that range",
                         blank = "Never blank"))
bin_found <- names(d)[vapply(d, function(x) is.numeric(x) && any(!is.na(x)) && all(x[!is.na(x)] %in% c(0, 1)), logical(1))]
if (!setequal(bin_found, names(coding)))
  stop("Yes/no variables in the data (", paste(bin_found, collapse = ", "), ") differ from those with coding text above (",
       paste(names(coding), collapse = ", "), "). Add or remove coding text.")
bin_rows <- vapply(bin_found, function(nm) {
  x <- d[[nm]]; cd <- coding[[nm]]
  paste0("| **", nm, "** | ", esc(cd[["one"]]), " | ", esc(cd[["zero"]]), " | ", esc(cd[["blank"]]), " | ",
         fmt(sum(x == 1, na.rm = TRUE)), " | ", fmt(sum(x == 0, na.rm = TRUE)), " | ", fmt(sum(is.na(x))), " |")
}, character(1), USE.NAMES = FALSE)

report <- c(
  "# Codebook",
  "",
  paste0("File: `", proc_file, "`. ", fmt(n_rows), " rows, ", ncol(d), " columns. One row is one supplier country, one HS code and one month of U.S. imports."),
  paste0("Generated by `scripts/08_codebook.R` on ", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), " (local time)."),
  "",
  "How to read it:",
  "- Type, share missing and the observed range are computed from the processed file.",
  "- A label in quotes is quoted from the publisher's data dictionary (`data/raw/variables.json`), and the entry it came from is named in Notes. The dictionary gives a label for each source column and nothing else: no units, no allowed values.",
  "- UNDOCUMENTED means the dictionary is silent. Where that is so, the label is the student's own, written from the formula in the Transformation column and marked as a student label.",
  "- \"Expected\" is the project's own rule, not the publisher's. It is what the verification below tests.",
  "- Value columns (`import_value`, `charges`, `cif_value`, `calculated_duty`, `dutiable_value`) have no documented currency. Weights are kilograms per the Census statistics guide, not the dictionary.",
  "",
  "| Name | Label | Type | Units | Allowed values or range | Share missing | From | Transformation | Notes |",
  "|---|---|---|---|---|---|---|---|---|",
  rows,
  "",
  "## Verification",
  "",
  paste0("- Rows in this codebook: ", nrow(verify), ". Columns in the processed file: ", ncol(d), ". Equal: ", if (nrow(verify) == ncol(d)) "yes" else "NO", "."),
  paste0("- Variables whose observed values fall outside the expected range: ",
         if (nrow(bad) == 0) "none." else paste0(nrow(bad), ".")),
  if (nrow(bad) > 0) c("", "| Variable | Expected | Rows outside |", "|---|---|---|",
                       paste0("| `", bad$variable, "` | ", bad$stated, " | ", fmt(bad$rows_outside), " |")) else character(),
  "",
  "## Yes/no variables (coded 0 and 1)",
  "",
  "Each is a category, not an amount. The counts are computed from the processed file.",
  "",
  "| Variable | Coded 1 means | Coded 0 means | Blank means | Rows coded 1 | Rows coded 0 | Rows blank |",
  "|---|---|---|---|---|---|---|",
  bin_rows,
  "",
  "## Variables not in the data dictionary (labels written by the student)",
  "",
  paste0("- `", undocumented, "`")
)
writeLines(report, out_file, useBytes = TRUE)

cat("Saved", out_file, "\n")
cat("Rows in codebook:", nrow(verify), "| columns in processed file:", ncol(d),
    "| equal:", nrow(verify) == ncol(d), "\n")
cat("Variables outside expected range:", if (nrow(bad) == 0) "none" else "", "\n")
if (nrow(bad) > 0) print(bad, row.names = FALSE)
cat("Variables not in the dictionary (student labels):", paste(undocumented, collapse = ", "), "\n")
