# scripts/13_candidate_predictors.R
# Purpose: the numbers behind the choice of predictors. Fits NOTHING. For each of the two targets
# (unit_value_kg and rise_5pct, with 1 = a rise of 5% or more counted as yes) it prints and saves:
#   q13a  every numeric variable: correlation with each target, the rows behind it, whether it is
#         known at the prediction moment (the start of the month, from earlier months only), and
#         whether it is another version of a target
#   q13b  the categorical candidates (garment, country, month of the year): the group averages
#         at the two ends, the rows behind them, and the share of variation the groups explain
#   q13c  garment: average and median of each target for each garment, with rows
#   q13d  how strongly the proposed candidates go together (pairs above 0.8 are marked)
# Reads data/processed/apparel_imports_analysis.csv. Changes no data. Run from the project folder.

library(readr)
library(dplyr)

proc_file <- "data/processed/apparel_imports_analysis.csv"
out_dir   <- "output/tables"
MIN_ROWS  <- 30                 # countries with fewer rows are left out (decision of 2026-12-20)
if (!file.exists(proc_file)) stop("File not found: ", proc_file)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

d <- read_csv(proc_file, show_col_types = FALSE,
              col_types = cols(country_code = col_character(), country_name = col_character(),
                               hs_code = col_character(), garment = col_character(),
                               month = col_date(), year = col_integer(),
                               month_of_year = col_integer(), rise_5pct = col_integer(),
                               charges_exceed_value = col_integer(),
                               extreme_unit_value = col_integer(), .default = col_double()))
if (nrow(d) != 16656) stop("Expected 16,656 rows, found ", nrow(d))
d$garment_trousers <- as.integer(d$garment == "Trousers")      # 1 = trousers, 0 = T-shirts (for correlations only)
fmt <- function(x) format(x, big.mark = ",")

pair_cor <- function(x, y) {
  ok <- !is.na(x) & !is.na(y)
  n <- sum(ok)
  r <- if (n >= 3 && sd(x[ok]) > 0 && sd(y[ok]) > 0) cor(x[ok], y[ok]) else NA_real_
  list(n = n, r = r)
}
save_table <- function(tbl, stem, title) {
  cat("\n", strrep("=", 70), "\n", title, "\n(file: ", out_dir, "/", stem, ".csv)\n", sep = "")
  options(width = 250); print(as.data.frame(tbl), row.names = FALSE)
  write_csv(tbl, file.path(out_dir, paste0(stem, ".csv")), na = "")
}

# ---- Targets and the moment ---------------------------------------------------------------
# Prediction moment (proposal.md): the start of each month, using only information from earlier months.
# The yes/no target is defined only where a value from a year earlier exists (12,876 rows).
cat("Rows in the file:", fmt(nrow(d)), "| rows with a value for rise_5pct:", fmt(sum(!is.na(d$rise_5pct))),
    "| share of those with rise_5pct = 1:", round(mean(d$rise_5pct == 1, na.rm = TRUE), 4), "\n")

# ---- q13a: numeric variables ---------------------------------------------------------------
# Judgments written by Claude from proposal.md and codebook.md, for the student to confirm.
judge <- tribble(
  ~variable,            ~known_at_start_of_month, ~version_of_a_target,
  "unit_value_lag12",   "YES (value for the same month a year earlier)", "",
  "year",               "YES (calendar)", "",
  "month_of_year",      "YES (calendar)", "",
  "freight_per_kg",     "NO (this month's charges)", "",
  "weight_kg",          "NO (this month's weight)", "",
  "duty_rate",          "NO (this month's duty)", "",
  "charges",            "NO (this month's value)", "",
  "import_value",       "NO (this month's value)", "part of unit_value_kg (the value divided by weight)",
  "cif_value",          "NO (this month's value)", "part of landed_cost_kg and close to unit_value_kg",
  "calculated_duty",    "NO (this month's value)", "",
  "dutiable_value",     "NO (this month's value)", "",
  "air_weight_kg",      "NO (this month's weight)", "part of the weight under unit_value_kg",
  "vessel_weight_kg",   "NO (this month's weight)", "part of the weight under unit_value_kg",
  "landed_cost_kg",     "NO (this month's value)", "another version of unit_value_kg (built from CIF value and the same weight)",
  "yoy_change",         "NO (uses this month's unit value)", "another version of rise_5pct (rise_5pct = 1 if yoy_change is 0.05 or more)",
  "extreme_unit_value", "NO (uses this month's unit value)", "built from unit_value_kg (flags unusual values of the target)",
  "charges_exceed_value", "NO (this month's values)", ""
)
q13a <- bind_rows(lapply(seq_len(nrow(judge)), function(i) {
  v <- judge$variable[i]
  a <- pair_cor(d[[v]], d$unit_value_kg); b <- pair_cor(d[[v]], d$rise_5pct)
  tibble(variable = v, r_with_unit_value_kg = round(a$r, 3), rows_unit_value_kg = a$n,
         r_with_rise_5pct = round(b$r, 3), rows_rise_5pct = b$n,
         known_at_start_of_month = judge$known_at_start_of_month[i],
         version_of_a_target = judge$version_of_a_target[i])
}))
save_table(q13a, "q13a_numeric_candidates", "Q13a. Numeric variables: correlation with each target and the rows behind it")

# ---- q13b: categorical candidates ----------------------------------------------------------
# share of the variation in the target that the groups explain (the R-squared of a regression on the groups)
eta_sq <- function(y, g) {
  ok <- !is.na(y) & !is.na(g); y <- y[ok]; g <- g[ok]
  ss_tot <- sum((y - mean(y))^2)
  ss_btw <- sum(tapply(y, g, function(z) length(z) * (mean(z) - mean(y))^2))
  k <- length(unique(g)); n <- length(y)
  e <- ss_btw / ss_tot
  c(eta_sq = e, adj = 1 - (1 - e) * (n - 1) / (n - k), groups = k, rows = n)
}
cands <- list(garment = "garment", month_of_year = "month_of_year", country_name = "country_name")
dc <- d
dc$country_name <- ifelse(dc$country_name %in% names(which(table(dc$country_name) >= MIN_ROWS)), dc$country_name, NA)
cat_rows <- list()
for (cn in names(cands)) for (tg in c("unit_value_kg", "rise_5pct")) {
  y <- as.numeric(dc[[tg]]); g <- as.character(dc[[cn]]); ok <- !is.na(y) & !is.na(g)
  gm <- tapply(y[ok], g[ok], mean); gn <- tapply(y[ok], g[ok], length)
  lo <- names(which.min(gm)); hi <- names(which.max(gm)); e <- eta_sq(y, g)
  cat_rows[[length(cat_rows) + 1]] <- tibble(
    candidate = cn, target = tg, rows = e[["rows"]], groups = e[["groups"]],
    lowest_group = lo, lowest_group_average = round(gm[[lo]], 4), lowest_group_rows = gn[[lo]],
    highest_group = hi, highest_group_average = round(gm[[hi]], 4), highest_group_rows = gn[[hi]],
    share_of_variation_explained = round(e[["eta_sq"]], 4), adjusted_for_number_of_groups = round(e[["adj"]], 4))
}
q13b <- bind_rows(cat_rows)
save_table(q13b, "q13b_categorical_candidates",
           "Q13b. Categorical candidates (country: the 99 countries with 30 or more rows): group averages at the two ends and the variation the groups explain")

# ---- q13c: garment, group averages -----------------------------------------------------------
q13c <- bind_rows(
  d |> filter(!is.na(unit_value_kg)) |> group_by(garment) |>
    summarise(target = "unit_value_kg", rows = n(), average = mean(unit_value_kg), median = median(unit_value_kg), .groups = "drop"),
  d |> filter(!is.na(rise_5pct)) |> group_by(garment) |>
    summarise(target = "rise_5pct (share = 1)", rows = n(), average = mean(rise_5pct), median = median(rise_5pct), .groups = "drop")) |>
  mutate(average = round(average, 4), median = round(median, 4)) |>
  select(target, garment, rows, average, median)
save_table(q13c, "q13c_garment_group_averages", "Q13c. Garment: average and median of each target, with the rows behind each")

# ---- q13d: how strongly the proposed candidates go together --------------------------------
numc <- c("unit_value_lag12", "year", "month_of_year", "garment_trousers")
pairs <- list()
for (i in 1:(length(numc) - 1)) for (j in (i + 1):length(numc)) {
  pc <- pair_cor(d[[numc[i]]], d[[numc[j]]])
  pairs[[length(pairs) + 1]] <- tibble(candidate_a = numc[i], candidate_b = numc[j], kind = "correlation (r)",
                                       strength = round(pc$r, 3), rows = pc$n)
}
# country with each numeric candidate: the correlation ratio (square root of the share explained), same 0-to-1 scale as |r|
for (v in numc) {
  e <- eta_sq(d[[v]], dc$country_name)
  pairs[[length(pairs) + 1]] <- tibble(candidate_a = "country_name", candidate_b = v, kind = "correlation ratio (0 to 1)",
                                       strength = round(sqrt(max(e[["eta_sq"]], 0)), 3), rows = e[["rows"]])
}
cramers_v <- function(a, b) {
  ok <- !is.na(a) & !is.na(b); t <- table(a[ok], b[ok])
  suppressWarnings(ch <- chisq.test(t, correct = FALSE)$statistic)
  c(v = sqrt(as.numeric(ch) / (sum(t) * (min(dim(t)) - 1))), rows = sum(t))
}
for (v in c("garment", "month_of_year")) {
  cv <- cramers_v(dc$country_name, d[[v]])
  pairs[[length(pairs) + 1]] <- tibble(candidate_a = "country_name", candidate_b = v, kind = "association (Cramer's V, 0 to 1)",
                                       strength = round(cv[["v"]], 3), rows = cv[["rows"]])
}
q13d <- bind_rows(pairs) |> mutate(above_0.8 = ifelse(abs(strength) > 0.8, "YES", ""))
save_table(q13d, "q13d_candidate_pair_strength",
           "Q13d. How strongly the proposed candidates go together (a pair above 0.8 is marked)")
cat("\nPairs above 0.8 among the proposed candidates:", sum(q13d$above_0.8 == "YES"), "\n")

# ---- Also: pairs above 0.8 among all the numeric variables in q13a (these are the ones flagged as not known) ----
nv <- q13a$variable
big <- list()
for (i in 1:(length(nv) - 1)) for (j in (i + 1):length(nv)) {
  pc <- pair_cor(d[[nv[i]]], d[[nv[j]]])
  if (!is.na(pc$r) && abs(pc$r) > 0.8) big[[length(big) + 1]] <- tibble(variable_a = nv[i], variable_b = nv[j], r = round(pc$r, 3), rows = pc$n)
}
q13e <- if (length(big) > 0) bind_rows(big) |> arrange(desc(abs(r))) else tibble(variable_a = character(), variable_b = character(), r = numeric(), rows = integer())
save_table(q13e, "q13e_numeric_pairs_above_0.8", "Q13e. Pairs of the numeric variables in Q13a with a correlation above 0.8 in absolute value")
cat("\nSaved in", out_dir, ": q13a, q13b, q13c, q13d, q13e (.csv)\n")
