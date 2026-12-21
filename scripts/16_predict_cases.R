# scripts/16_predict_cases.R
# Purpose: predictions from both fitted models for three cases. Each case gives a value for every
# predictor (country_name, garment, unit_value_lag12). For each case the table shows
#   - the numeric model's prediction of unit_value_kg (currency UNDOCUMENTED; assumed USD per kg)
#   - the yes/no model's predicted probability that rise_5pct = 1 (a rise of 5% or more from a year earlier)
#   - a flag when a predictor value lies outside what the data show (the prediction then reaches beyond the data)
# The models are the same as in scripts/14_model_numeric.R and scripts/15_model_yesno.R: ordinary linear
# regressions on the 12,876 rows with every value present; comparison categories CHINA and T-shirts.
# No prediction is adjusted: no trimming, capping or rounding of the numbers used.
# The three cases below are ILLUSTRATIVE, chosen by Claude because none were supplied (2026-12-21).
# To use other cases, change only the CASES table. Reads data/processed/apparel_imports_analysis.csv.
# Saves in output/tables: q16a_case_predictions.csv, q16b_case_arithmetic.txt. Changes no data.

library(readr)
library(dplyr)

proc_file <- "data/processed/apparel_imports_analysis.csv"
out_dir   <- "output/tables"
if (!file.exists(proc_file)) stop("File not found: ", proc_file)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ---- The three cases (change here) -------------------------------------------------------------------
CASES <- data.frame(
  case = c("Case 1", "Case 2", "Case 3"),
  country_name     = c("MEXICO", "CHINA", "VIETNAM"),
  garment          = c("Trousers", "T-shirts", "T-shirts"),
  unit_value_lag12 = c(157.49, 10.47, 500000),   # unit value one year earlier, same month (USD per kg, assumed)
  note = c("Mexico trousers at about its median (157.49)",
           "China T-shirts at a low value (10.47)",
           "Vietnam T-shirts with a very large value a year earlier (500,000), chosen to test the range flag"),
  stringsAsFactors = FALSE)

d <- read_csv(proc_file, show_col_types = FALSE,
              col_types = cols(country_code = col_character(), country_name = col_character(),
                               hs_code = col_character(), garment = col_character(),
                               month = col_date(), year = col_integer(),
                               month_of_year = col_integer(), rise_5pct = col_integer(),
                               charges_exceed_value = col_integer(),
                               extreme_unit_value = col_integer(), .default = col_double()))
if (nrow(d) != 16656) stop("Expected 16,656 rows, found ", nrow(d))
fmt <- function(x) format(x, big.mark = ",", scientific = FALSE)
f6  <- function(x) formatC(x, digits = 6, format = "g", flag = "#")

# ---- Refit both models exactly as scripts 14 and 15 do ---------------------------------------------------
d$garment      <- factor(d$garment, levels = c("T-shirts", "Trousers"))
d$country_name <- relevel(factor(d$country_name), ref = "CHINA")
used_num <- complete.cases(d[, c("unit_value_kg", "country_name", "unit_value_lag12", "garment")])
used_yn  <- complete.cases(d[, c("rise_5pct", "country_name", "unit_value_lag12", "garment")])
if (sum(used_num) != 12876 || sum(used_yn) != 12876 || !identical(used_num, used_yn))
  stop("Expected the same 12,876 rows for both models")
m <- d[used_num, ]; m$country_name <- droplevels(m$country_name)
fit_num <- lm(unit_value_kg ~ country_name + unit_value_lag12 + garment, data = m)
fit_yn  <- lm(rise_5pct     ~ country_name + unit_value_lag12 + garment, data = m)
cat("Rows used to fit each model:", fmt(nrow(m)), "\n")

# ---- What the data show (the rows the models were fitted on) ------------------------------------------------
lag_min <- min(m$unit_value_lag12); lag_max <- max(m$unit_value_lag12)
rows_by_country <- table(m$country_name)
cat("Range of unit_value_lag12 in the 12,876 rows: ", f6(lag_min), " to ", f6(lag_max), "\n", sep = "")
cat("Countries with at least one row used:", nlevels(m$country_name), "| garments: T-shirts, Trousers (both in the data)\n")

# ---- Predictions ---------------------------------------------------------------------------------------------------
res <- CASES
res$country_name <- toupper(res$country_name)
bad_g <- setdiff(res$garment, levels(m$garment)); if (length(bad_g)) stop("Unknown garment: ", paste(bad_g, collapse = ", "))
res$rows_used_for_country <- ifelse(res$country_name %in% names(rows_by_country),
                                    as.integer(rows_by_country[res$country_name]), 0L)
res$pred_unit_value_kg <- NA_real_; res$pred_probability_rise_5pct <- NA_real_; res$flag <- ""
for (i in seq_len(nrow(res))) {
  fl <- character(0)
  if (!res$country_name[i] %in% levels(m$country_name)) {
    fl <- c(fl, "OUTSIDE THE DATA: no row for this country was used to fit the models, so there is no estimate for it and no prediction")
  } else {
    nd <- data.frame(country_name = factor(res$country_name[i], levels = levels(m$country_name)),
                     unit_value_lag12 = res$unit_value_lag12[i],
                     garment = factor(res$garment[i], levels = levels(m$garment)))
    res$pred_unit_value_kg[i]          <- unname(predict(fit_num, newdata = nd))
    res$pred_probability_rise_5pct[i]  <- unname(predict(fit_yn,  newdata = nd))
  }
  if (res$unit_value_lag12[i] < lag_min || res$unit_value_lag12[i] > lag_max)
    fl <- c(fl, paste0("OUTSIDE THE DATA: unit_value_lag12 = ", fmt(res$unit_value_lag12[i]), " is outside the range seen (",
                       f6(lag_min), " to ", f6(lag_max), ")"))
  res$flag[i] <- if (length(fl)) paste(fl, collapse = "; ") else "inside the range seen in the data"
}
out <- res[, c("case", "country_name", "garment", "unit_value_lag12", "rows_used_for_country",
               "pred_unit_value_kg", "pred_probability_rise_5pct", "flag", "note")]
write_csv(out, file.path(out_dir, "q16a_case_predictions.csv"), na = "")

options(width = 250)
cat("\n=== Predictions for the three cases (saved: ", out_dir, "/q16a_case_predictions.csv) ===\n", sep = "")
cat("pred_unit_value_kg: numeric model, currency per kg UNDOCUMENTED (assumed USD per kg).\n")
cat("pred_probability_rise_5pct: yes/no model (linear probability model), not capped.\n")
show <- out
show$pred_unit_value_kg <- signif(show$pred_unit_value_kg, 7); show$pred_probability_rise_5pct <- signif(show$pred_probability_rise_5pct, 7)
print(show[, c("case", "country_name", "garment", "unit_value_lag12", "rows_used_for_country",
               "pred_unit_value_kg", "pred_probability_rise_5pct")], row.names = FALSE)
cat("\nFlags (a flagged prediction reaches beyond the data; no prediction was adjusted):\n")
for (i in seq_len(nrow(out))) cat(" ", out$case[i], ":", out$flag[i], "\n")

# ---- Check: the arithmetic for one case, from the fitted equations --------------------------------------------------
vi <- 1
r <- res[vi, ]
bn <- coef(fit_num); by <- coef(fit_yn)
cterm <- function(b) if (r$country_name == "CHINA") 0 else b[[paste0("country_name", r$country_name)]]
gterm <- function(b) if (r$garment == "Trousers") b[["garmentTrousers"]] else 0
steps_n <- c(bn[["(Intercept)"]], cterm(bn), bn[["unit_value_lag12"]] * r$unit_value_lag12, gterm(bn))
steps_y <- c(by[["(Intercept)"]], cterm(by), by[["unit_value_lag12"]] * r$unit_value_lag12, gterm(by))
chk_n <- sum(steps_n); chk_y <- sum(steps_y)
if (abs(chk_n - r$pred_unit_value_kg) > 1e-6 || abs(chk_y - r$pred_probability_rise_5pct) > 1e-9)
  stop("By-hand arithmetic does not match predict()")
arith <- c(
  paste0("Arithmetic for ", r$case, ": country ", r$country_name, ", garment ", r$garment, ", unit_value_lag12 = ", f6(r$unit_value_lag12)),
  "",
  "Numeric model (unit_value_kg, assumed USD per kg):",
  paste0("  Intercept                          = ", f6(steps_n[1])),
  paste0("  Country term (", r$country_name, if (r$country_name == "CHINA") ", the comparison country" else "", ")  = ", f6(steps_n[2])),
  paste0("  unit_value_lag12 term: ", f6(bn[["unit_value_lag12"]]), " x ", f6(r$unit_value_lag12), " = ", f6(steps_n[3])),
  paste0("  Garment term (", r$garment, if (r$garment == "T-shirts") ", the comparison garment" else "", ") = ", f6(steps_n[4])),
  paste0("  Prediction = ", paste(f6(steps_n), collapse = " + "), " = ", f6(chk_n)),
  paste0("  From R's predict()                 = ", f6(r$pred_unit_value_kg)),
  "",
  "Yes/no model (probability that rise_5pct = 1):",
  paste0("  Intercept                          = ", f6(steps_y[1])),
  paste0("  Country term (", r$country_name, if (r$country_name == "CHINA") ", the comparison country" else "", ")  = ", f6(steps_y[2])),
  paste0("  unit_value_lag12 term: ", f6(by[["unit_value_lag12"]]), " x ", f6(r$unit_value_lag12), " = ", f6(steps_y[3])),
  paste0("  Garment term (", r$garment, if (r$garment == "T-shirts") ", the comparison garment" else "", ") = ", f6(steps_y[4])),
  paste0("  Probability = ", paste(f6(steps_y), collapse = " + "), " = ", f6(chk_y)),
  paste0("  From R's predict()                 = ", f6(r$pred_probability_rise_5pct)))
writeLines(arith, file.path(out_dir, "q16b_case_arithmetic.txt"))
cat("\n=== Check: arithmetic for one case (saved: ", out_dir, "/q16b_case_arithmetic.txt) ===\n", sep = "")
cat(arith, sep = "\n")
