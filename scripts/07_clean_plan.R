# =====================================================================
# 07_clean_plan.R
# Applies the cleaning plan approved on 2026-12-20
# (documentation/cleaning_plan.md), in order, and nothing else.
#
# Reads:  data/raw/census_imports_hs_raw.csv   (only read, never changed)
# Writes: data/processed/apparel_imports_analysis.csv   (new file)
#         output/tables/wrangling_steps_plan.csv        (rows before/after each step)
# The earlier file data/processed/apparel_imports_clean.csv (from 03_clean.R)
# is not touched.
#
# Plan items 1, 2, 7 and 8 and the number conversion repeat what 03_clean.R
# already did, so this script can rebuild the whole file from the raw data.
# Each step states the count the plan predicted. If the real count differs,
# the script STOPS with a message and writes nothing.
# Nothing here is random, so no seed is needed.
# =====================================================================

# install.packages(c("dplyr", "readr", "tibble"))   # run once if needed
library(dplyr)
library(readr)
library(tibble)

raw_file <- "data/raw/census_imports_hs_raw.csv"
out_file <- "data/processed/apparel_imports_analysis.csv"
num_cols <- c("GEN_VAL_MO", "GEN_QY1_MO", "GEN_CHA_MO", "GEN_CIF_MO",
              "CAL_DUT_MO", "DUT_VAL_MO", "AIR_WGT_MO", "VES_WGT_MO")

if (!file.exists("README.md")) stop("Working directory is not the project folder.")
if (!file.exists(raw_file)) stop("Raw file not found. Run scripts/01_pull_census.R first.")
dir.create("data/processed", showWarnings = FALSE, recursive = TRUE)
dir.create("output/tables",  showWarnings = FALSE, recursive = TRUE)

fmt <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)
check <- function(ok, msg) if (!isTRUE(ok)) stop("STOP. The plan predicted something different: ", msg,
                                                 "\nNothing was saved. Tell the analyst's assistant before going on.",
                                                 call. = FALSE)
steps <- list()
add_step <- function(step, plan_item, what, before, after, values_changed = NA_integer_) {
  steps[[length(steps) + 1]] <<- tibble(
    step = step, plan_item = plan_item, what_changed = what,
    rows_before = before, rows_after = after, rows_removed = before - after,
    values_changed = values_changed)
  cat(sprintf("Step %s (plan item %s): rows before %s, rows after %s, removed %s, values changed %s\n",
              step, plan_item, fmt(before), fmt(after), fmt(before - after),
              if (is.na(values_changed)) "n/a" else fmt(values_changed)))
}

# ---- Step 0: read the raw file (all text), convert the 8 numbers ----
d <- read_csv(raw_file, col_types = cols(.default = col_character()),
              na = character(), show_col_types = FALSE)
n_raw <- nrow(d)
check(n_raw == 25558, paste0("the raw file has ", fmt(n_raw), " rows, not 25,558"))
d <- d |> mutate(across(all_of(num_cols), as.numeric))
check(!anyNA(d[num_cols]), "a numeric column did not convert cleanly")
add_step(0, "11 (numbers)", "Read raw file; converted the 8 measure columns from text to numbers", n_raw, nrow(d))

# Reference bounds for the extreme-value marker (plan item 6), computed exactly
# as in scripts/06_profile_audit.R: all 25,558 raw rows with air + vessel weight above 0.
wgt_raw <- d$AIR_WGT_MO + d$VES_WGT_MO
uv_raw  <- ifelse(wgt_raw > 0, d$GEN_VAL_MO / wgt_raw, NA_real_)
qq      <- quantile(uv_raw, c(0.25, 0.75), na.rm = TRUE)
uv_lo   <- qq[[1]] - 3 * (qq[[2]] - qq[[1]])
uv_hi   <- qq[[2]] + 3 * (qq[[2]] - qq[[1]])
extreme_raw <- sum(!is.na(uv_raw) & (uv_raw < uv_lo | uv_raw > uv_hi))
check(extreme_raw == 1383, paste0("the extreme-value screen finds ", fmt(extreme_raw), " raw rows, not 1,383"))

# ---- Step 1 (plan item 1, option A): drop country groupings ---------
n <- nrow(d)
d <- d |> filter(grepl("^[1-7][0-9]{3}$", CTY_CODE))
check(n - nrow(d) == 4224, paste0("groupings removed: ", fmt(n - nrow(d)), ", predicted 4,224"))
add_step(1, "1", "Removed rows for totals and country groupings; kept individual countries", n, nrow(d))

# ---- Step 2 (plan item 2, option A): drop zero-weight rows ----------
n <- nrow(d)
d <- d |> mutate(weight_kg = AIR_WGT_MO + VES_WGT_MO) |> filter(weight_kg > 0)
check(n - nrow(d) == 4678, paste0("zero-weight rows removed: ", fmt(n - nrow(d)), ", predicted 4,678"))
check(nrow(d) == 16656, paste0("rows left: ", fmt(nrow(d)), ", predicted 16,656"))
add_step(2, "2", "Created weight_kg (air + vessel, kg); removed rows where weight_kg is zero", n, nrow(d))

# ---- Step 3 (plan item 8, option A): per-kg columns, blanks kept ----
n <- nrow(d)
d <- d |> mutate(
  unit_value_kg  = if_else(GEN_VAL_MO > 0, GEN_VAL_MO / weight_kg, NA_real_),
  freight_per_kg = if_else(GEN_VAL_MO > 0, GEN_CHA_MO / weight_kg, NA_real_),
  landed_cost_kg = if_else(GEN_VAL_MO > 0, (GEN_CIF_MO + CAL_DUT_MO) / weight_kg, NA_real_),
  duty_rate      = if_else(DUT_VAL_MO > 0, CAL_DUT_MO / DUT_VAL_MO, NA_real_))
check(sum(is.na(d$unit_value_kg)) == 0, paste0("unit_value_kg blank in ", sum(is.na(d$unit_value_kg)), " rows, predicted 0"))
check(sum(is.na(d$duty_rate)) == 1016, paste0("duty_rate blank in ", fmt(sum(is.na(d$duty_rate))), " rows, predicted 1,016"))
add_step(3, "8", "Created unit_value_kg, freight_per_kg, landed_cost_kg, duty_rate; duty_rate left blank where dutiable value is 0", n, nrow(d), 1016)

# ---- Step 4 (plan item 7, option B): year-earlier columns, blanks kept
n <- nrow(d)
d <- d |> mutate(prev_time = paste0(as.integer(substr(time, 1, 4)) - 1L, substr(time, 5, 7)))
lag_tbl <- d |> select(CTY_CODE, I_COMMODITY, prev_time = time, unit_value_lag12 = unit_value_kg)
d <- d |> left_join(lag_tbl, by = c("CTY_CODE", "I_COMMODITY", "prev_time"))
check(nrow(d) == n, "the year-earlier join changed the number of rows")
d <- d |> mutate(
  yoy_change = unit_value_kg / unit_value_lag12 - 1,
  rise_5pct  = if_else(is.finite(yoy_change), as.integer(yoy_change >= 0.05), NA_integer_)) |>
  select(-prev_time) |>
  arrange(CTY_CODE, I_COMMODITY, time)
check(sum(is.na(d$unit_value_lag12)) == 3780, paste0("year-earlier blanks: ", fmt(sum(is.na(d$unit_value_lag12))), ", predicted 3,780"))
check(sum(d$rise_5pct == 1, na.rm = TRUE) == 5668 && sum(d$rise_5pct == 0, na.rm = TRUE) == 7208,
      "rise_5pct counts differ from 5,668 (yes) and 7,208 (no)")
add_step(4, "7", "Created unit_value_lag12, yoy_change, rise_5pct; left blank (3,780 rows) where no value exists a year earlier", n, nrow(d), 3780)

# ---- Step 5 (plan item 4, option B): duty above dutiable value ------
n <- nrow(d)
duty_bad <- d$CAL_DUT_MO > d$DUT_VAL_MO
n_duty <- sum(duty_bad)
check(n_duty <= 2, paste0(n_duty, " rows have duty above dutiable value, predicted at most 2"))
d$CAL_DUT_MO[duty_bad]    <- NA_real_
d$duty_rate[duty_bad]     <- NA_real_
d$landed_cost_kg[duty_bad] <- NA_real_
add_step(5, "4", "Kept the rows where calculated duty is above dutiable value; marked CAL_DUT_MO, duty_rate and landed_cost_kg as missing for them", n, nrow(d), 3L * n_duty)

# ---- Step 6 (plan item 3, option C): quantity marked missing --------
n <- nrow(d)
check(all(d$GEN_QY1_MO == 0), "GEN_QY1_MO is not 0 in every row")
d$GEN_QY1_MO <- NA_real_
add_step(6, "3", "Kept GEN_QY1_MO but marked every value as missing (Census: quantity is only used at the 10-digit HS level)", n, nrow(d), nrow(d))
check(nrow(d) == 16656, "row count changed")

# ---- Step 7 (plan items 5 and 6, option C): marker columns ----------
n <- nrow(d)
d <- d |> mutate(
  charges_exceed_value = as.integer(GEN_CHA_MO > GEN_VAL_MO),
  extreme_unit_value   = as.integer(unit_value_kg < uv_lo | unit_value_kg > uv_hi))
check(!anyNA(d$extreme_unit_value), "unit_value_kg is blank in some rows, so the extreme-value marker is blank")
check(sum(d$charges_exceed_value) <= 72, paste0(sum(d$charges_exceed_value), " rows have charges above value, predicted at most 72"))
check(sum(d$extreme_unit_value) <= 1383, paste0(sum(d$extreme_unit_value), " rows are extreme, predicted at most 1,383"))
add_step(7, "5 and 6", "Added markers charges_exceed_value and extreme_unit_value (1 = yes); no values changed", n, nrow(d))
cat("  Marked charges above value:", fmt(sum(d$charges_exceed_value)),
    "| marked extreme value per kg:", fmt(sum(d$extreme_unit_value)),
    "| bounds used:", round(uv_lo, 2), "to", round(uv_hi, 2), "\n")

# ---- Step 8 (plan item 9, option A): count gaps, change nothing -----
d$mi <- as.integer(substr(d$time, 1, 4)) * 12L + as.integer(substr(d$time, 6, 7))
gap_tbl <- d |> group_by(CTY_CODE, I_COMMODITY) |>
  summarise(first = min(mi), last = max(mi), present = n(), .groups = "drop") |>
  mutate(missing = (last - first + 1L) - present)
gaps_total <- sum(gap_tbl$missing); series_with_gaps <- sum(gap_tbl$missing > 0)
d$mi <- NULL
add_step(8, "9", paste0("Left gaps as they are. Counted ", fmt(gaps_total), " missing country-garment-months inside ",
                        fmt(series_with_gaps), " of ", fmt(nrow(gap_tbl)), " series"), nrow(d), nrow(d))

# ---- Step 9 (plan items 11 and 12): month as a date, new variables --
n <- nrow(d)
d <- d |> mutate(
  month         = as.Date(paste0(time, "-01")),
  year          = as.integer(format(month, "%Y")),
  month_of_year = as.integer(format(month, "%m")),
  garment       = case_when(I_COMMODITY == "610910" ~ "T-shirts",
                            I_COMMODITY == "620342" ~ "Trousers",
                            TRUE ~ NA_character_))
check(!anyNA(d$month) && !anyNA(d$garment), "a month or garment could not be set")
d$time <- NULL
add_step(9, "11 and 12", "Turned the month into a date (first day of the month); added year, month_of_year and garment (labels are the analyst's, not official HTS names)", n, nrow(d))

# ---- Step 10 (plan item 10, option B): clearer column names ---------
n <- nrow(d)
d <- d |> rename(country_code = CTY_CODE, country_name = CTY_NAME,
                 import_value = GEN_VAL_MO, quantity_1 = GEN_QY1_MO,
                 charges = GEN_CHA_MO, cif_value = GEN_CIF_MO,
                 calculated_duty = CAL_DUT_MO, dutiable_value = DUT_VAL_MO,
                 air_weight_kg = AIR_WGT_MO, vessel_weight_kg = VES_WGT_MO,
                 hs_code = I_COMMODITY)
d <- d |> select(country_code, country_name, hs_code, garment, month, year, month_of_year,
                 import_value, quantity_1, charges, cif_value, calculated_duty, dutiable_value,
                 air_weight_kg, vessel_weight_kg, weight_kg,
                 unit_value_kg, freight_per_kg, landed_cost_kg, duty_rate,
                 unit_value_lag12, yoy_change, rise_5pct,
                 charges_exceed_value, extreme_unit_value)
add_step(10, "10", "Renamed the 12 source columns (month is the renamed time column); reordered columns, no values changed", n, nrow(d), 12L)

# ---- Step 11 (plan item 13, option B): checks that stop the script --
n <- nrow(d)
check(!any(duplicated(d[c("country_code", "hs_code", "month")])), "duplicated country + HS code + month")
check(!any(duplicated(d)), "fully duplicated rows")
check(!anyNA(d[c("country_code", "country_name", "hs_code", "month", "import_value",
                 "charges", "cif_value", "dutiable_value", "air_weight_kg", "vessel_weight_kg")]),
      "an unexpected blank in a column that should be complete")
check(all(d$import_value >= 0, d$charges >= 0, d$cif_value >= 0, d$dutiable_value >= 0,
          d$air_weight_kg >= 0, d$vessel_weight_kg >= 0, d$calculated_duty >= 0, na.rm = TRUE), "a negative value")
check(all(d$cif_value >= d$import_value), "CIF value below customs value")
check(all(d$hs_code %in% c("610910", "620342")), "an HS code other than the two requested")
check(all(d$month >= as.Date("2018-01-01") & d$month <= as.Date("2026-09-01")), "a month outside 2018-01 to 2026-09")
check(all(tapply(d$country_name, d$country_code, function(x) length(unique(x))) == 1), "a country code with more than one name")
check(all(tapply(d$country_code, d$country_name, function(x) length(unique(x))) == 1), "a country name with more than one code")
check(ncol(d) == 25, paste0("the file has ", ncol(d), " columns, predicted 25"))
add_step(11, "13", "Checked for duplicates, unexpected blanks, negatives, CIF below value, other HS codes, months out of period, and country names or codes spelled two ways; all passed, nothing changed", n, nrow(d))

# ---- Save -------------------------------------------------------------
write_csv(d, out_file)
steps_tbl <- bind_rows(steps)
write_csv(steps_tbl, "output/tables/wrangling_steps_plan.csv")

# ---- Accounting --------------------------------------------------------
rm1 <- steps_tbl$rows_removed[steps_tbl$step == 1]
rm2 <- steps_tbl$rows_removed[steps_tbl$step == 2]
options(width = 200)
cat("\n=== STEPS ===\n"); print(steps_tbl, n = Inf, width = Inf)
cat("\n=== ACCOUNTING ===\n")
cat("Rows in the raw file:             ", fmt(n_raw), "\n")
cat("minus step 1 (groupings):         ", fmt(rm1), "\n")
cat("minus step 2 (zero weight):       ", fmt(rm2), "\n")
cat("equals                            ", fmt(n_raw - rm1 - rm2), "\n")
cat("Rows in the processed file:       ", fmt(nrow(d)), "\n")
check(n_raw - rm1 - rm2 == nrow(d), "the accounting does not add up")
cat("\nColumns:", ncol(d), "| countries:", n_distinct(d$country_code),
    "| file size (MB):", round(file.size(out_file) / 1e6, 2), "\n")
cat("Saved", out_file, "and output/tables/wrangling_steps_plan.csv\n")
