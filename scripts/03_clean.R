# =====================================================================
# 03_clean.R
# Builds the analysis-ready file from the raw Census pull.
# Approved steps only:
#   1. Remove totals and groupings (keep individual countries)
#   2. Remove rows where air and vessel weight are both zero
#   3. Build per-kg columns: unit value, freight, landed cost, duty rate
#   4. Build the 5% year-over-year flag, matched on calendar month
# The raw file is only read, never changed.
# Writes: data/processed/apparel_imports_clean.csv
#         output/tables/wrangling_steps.csv (rows before and after each step)
#         output/tables/clean_summary.csv   (counts for the codebook and log)
# Nothing here is random, so no seed is needed.
# =====================================================================

# install.packages(c("dplyr", "readr", "tibble"))   # run once if needed
library(dplyr)
library(readr)
library(tibble)

raw_file <- "data/raw/census_imports_hs_raw.csv"
out_file <- "data/processed/apparel_imports_clean.csv"
num_cols <- c("GEN_VAL_MO", "GEN_QY1_MO", "GEN_CHA_MO", "GEN_CIF_MO",
              "CAL_DUT_MO", "DUT_VAL_MO", "AIR_WGT_MO", "VES_WGT_MO")

if (!file.exists("README.md")) stop("Working directory is not the project folder.")
if (!file.exists(raw_file)) stop("Raw file not found. Run scripts/01_pull_census.R first.")
dir.create("data/processed", showWarnings = FALSE, recursive = TRUE)
dir.create("output/tables",  showWarnings = FALSE, recursive = TRUE)

steps <- list()
add_step <- function(step, what, before, after) {
  steps[[length(steps) + 1]] <<- tibble(
    step = step, script = "03_clean.R", what_changed = what,
    rows_before = before, rows_after = after, rows_removed = before - after)
}

# ---- Step 0: read the raw file (all text) and convert numbers -------
d <- read_csv(raw_file, col_types = cols(.default = col_character()),
              na = character(), show_col_types = FALSE)
n0 <- nrow(d)
d <- d |> mutate(across(all_of(num_cols), as.numeric))
stopifnot(!anyNA(d[num_cols]))     # every numeric column must convert cleanly
add_step(0, "Read raw file; converted the 8 numeric columns from text to numbers (no rows changed)", n0, nrow(d))

# ---- Step 1: remove totals and groupings ----------------------------
# Individual countries have 4-digit numeric codes starting 1 to 7.
# Totals and groupings (e.g. 1XXX, 5XXX, 0017, "-") do not.
n <- nrow(d)
d <- d |> filter(grepl("^[1-7][0-9]{3}$", CTY_CODE))
add_step(1, "Removed rows for totals and country groupings; kept individual countries", n, nrow(d))

# ---- Step 2: remove rows where air and vessel weight are both zero --
n <- nrow(d)
d <- d |> mutate(weight_kg = AIR_WGT_MO + VES_WGT_MO) |>
          filter(weight_kg > 0)
add_step(2, "Created weight_kg (air + vessel); removed rows where weight_kg is zero", n, nrow(d))

# ---- Step 3: per-kg columns -----------------------------------------
# A zero customs value would give a per-kg value of 0 ("free"), which is not
# the same as "no trade", so those are left blank (NA). No rows are removed.
n <- nrow(d)
d <- d |> mutate(
  unit_value_kg  = if_else(GEN_VAL_MO > 0, GEN_VAL_MO / weight_kg, NA_real_),
  freight_per_kg = if_else(GEN_VAL_MO > 0, GEN_CHA_MO / weight_kg, NA_real_),
  landed_cost_kg = if_else(GEN_VAL_MO > 0, (GEN_CIF_MO + CAL_DUT_MO) / weight_kg, NA_real_),
  duty_rate      = if_else(DUT_VAL_MO > 0, CAL_DUT_MO / DUT_VAL_MO, NA_real_))
add_step(3, "Created unit_value_kg, freight_per_kg, landed_cost_kg, duty_rate (blank where the denominator condition fails; no rows removed)", n, nrow(d))

# ---- Step 4: 5% year-over-year flag, matched on calendar month ------
n <- nrow(d)
d <- d |> mutate(prev_time = paste0(as.integer(substr(time, 1, 4)) - 1L, substr(time, 5, 7)))
lag_tbl <- d |> select(CTY_CODE, I_COMMODITY, prev_time = time, unit_value_lag12 = unit_value_kg)
d <- d |> left_join(lag_tbl, by = c("CTY_CODE", "I_COMMODITY", "prev_time"))
stopifnot(nrow(d) == n)            # the join must not add or remove rows
d <- d |> mutate(
  yoy_change = unit_value_kg / unit_value_lag12 - 1,
  rise_5pct  = if_else(is.finite(yoy_change), as.integer(yoy_change >= 0.05), NA_integer_)) |>
  select(-prev_time) |>
  arrange(CTY_CODE, I_COMMODITY, time)
add_step(4, "Created unit_value_lag12, yoy_change, rise_5pct (blank where no value exists for the same month a year earlier; no rows removed)", n, nrow(d))

# ---- Save ------------------------------------------------------------
write_csv(d, out_file)
steps_tbl <- bind_rows(steps)
write_csv(steps_tbl, "output/tables/wrangling_steps.csv")

summary_tbl <- tibble(
  item = c("final rows", "final columns",
           "unit_value_kg blank (customs value zero)",
           "duty_rate blank (dutiable value zero)",
           "unit_value_lag12 blank",
           "rise_5pct = 1 (yes)", "rise_5pct = 0 (no)", "rise_5pct blank",
           "distinct countries", "output file size (MB)"),
  value = c(nrow(d), ncol(d),
            sum(is.na(d$unit_value_kg)), sum(is.na(d$duty_rate)),
            sum(is.na(d$unit_value_lag12)),
            sum(d$rise_5pct == 1, na.rm = TRUE), sum(d$rise_5pct == 0, na.rm = TRUE),
            sum(is.na(d$rise_5pct)),
            n_distinct(d$CTY_CODE), round(file.size(out_file) / 1e6, 2))
)
write_csv(summary_tbl, "output/tables/clean_summary.csv")

options(width = 200)
cat("\n=== STEPS (rows before and after) ===\n"); print(steps_tbl, width = Inf)
cat("\n=== SUMMARY ===\n");                       print(summary_tbl, n = Inf, width = Inf)
cat("\nSaved", out_file, "\n")
