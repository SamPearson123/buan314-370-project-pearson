# =====================================================================
# 10_explore.R
# Exploration script for the descriptive problem statement.
# One summary table per sub-question in documentation/eda_plan.md.
#   - Reads data/processed/apparel_imports_analysis.csv. Changes no data.
#   - Saves each table in output/tables/ with the sub-question number in
#     the file name (q01_..., q02a_..., q02b_... when a question needs
#     more than one table).
#   - Numbers only: no interpretation and no charts.
#   - Every mean, median and percentage has the count behind it in the
#     same row. A group with fewer than 30 rows behind the statistic is
#     marked YES in the "Flag: fewer than 30 rows" column.
#   - Column headings in the saved files use the variable labels from
#     documentation/codebook.md (label, then the variable name in [ ]).
#   - Nothing is dropped or filled in. A blank stays blank, and the
#     count of rows with a value is shown beside each statistic.
#   - No cut-off for "countries with enough rows" has been chosen yet,
#     so the country tables show EVERY country with its count and flag.
# No random numbers are used.
# =====================================================================

# install.packages(c("readr", "dplyr"))   # run once if needed
library(readr)
library(dplyr)

proc_file     <- "data/processed/apparel_imports_analysis.csv"
codebook_file <- "documentation/codebook.md"
out_dir       <- "output/tables"
MIN_ROWS      <- 30          # groups with fewer rows than this are flagged

for (f in c(proc_file, codebook_file)) if (!file.exists(f)) stop("File not found: ", f)
if (!dir.exists(out_dir)) dir.create(out_dir, recursive = TRUE)

# ---- Read the processed file (same column types as 09_validate.R) -----
d <- read_csv(proc_file, show_col_types = FALSE,
              col_types = cols(country_code = col_character(), country_name = col_character(),
                               hs_code = col_character(), garment = col_character(),
                               month = col_date(), year = col_integer(),
                               month_of_year = col_integer(), rise_5pct = col_integer(),
                               charges_exceed_value = col_integer(),
                               extreme_unit_value = col_integer(), .default = col_double()))
if (nrow(d) != 16656) stop("Expected 16,656 rows, found ", nrow(d), ". Run 07_clean_plan.R and 09_validate.R first.")
d$garment <- factor(d$garment, levels = c("T-shirts", "Trousers"))

# ---- Variable labels from the codebook --------------------------------
cb <- readLines(codebook_file, encoding = "UTF-8")
cb <- cb[grepl("^\\| `", cb)]
cb_name  <- sub("^\\| `([^`]+)`.*$", "\\1", cb)
cb_label <- vapply(strsplit(cb, " | ", fixed = TRUE), function(p) p[2], character(1))
cb_label <- gsub("^\"|\"$", "", cb_label)                                  # quotes around dictionary labels
cb_label <- sub(" \\(student label; UNDOCUMENTED in the dictionary\\)$", "", cb_label)
keep <- !duplicated(cb_name)
labels <- setNames(cb_label[keep], cb_name[keep])
missing_labels <- setdiff(names(d), names(labels))
if (length(missing_labels) > 0) stop("No codebook label for: ", paste(missing_labels, collapse = ", "))
lab <- function(v) paste0(labels[[v]], " [", v, "]")

# Words used in headings. A column called "median__unit_value_kg" becomes
# "Median - <label of unit_value_kg> [unit_value_kg]".
stat_words <- c(
  n = "Rows with a value", min = "Minimum", q1 = "25th percentile",
  median = "Median", mean = "Mean", q3 = "75th percentile", max = "Maximum",
  sd = "Standard deviation",
  nblank = "Rows blank", pblank = "Share of rows blank (%)",
  nflag = "Rows with flag = 1", pflag = "Share of rows with flag = 1 (%)",
  n_uv = "Rows with both values (unit value per kg and)", r_uv = "Correlation of unit value per kg with",
  flag_under_30 = "Flag: fewer than 30 rows behind the correlation with")
uv <- lab("unit_value_kg")
plain_names <- c(
  n_rows = "Rows in group", share_rows = "Share of all rows (%)",
  flag_under_30 = "Flag: fewer than 30 rows",
  country_total_rows = "Rows for this country (all months and garments)",
  dimension = "Grouped by", group = "Group", group_type = "Group type",
  row_variable = "Variable", country_set = "Countries included",
  n_countries = "Countries behind the correlation", n_pairs = "Rows with both values",
  r = "Correlation (Pearson)",
  n_blank = "Rows blank", n = "Rows with a value", min = "Minimum", q1 = "25th percentile",
  median = "Median", mean = "Mean", q3 = "75th percentile", max = "Maximum", sd = "Standard deviation",
  n_either_flag = "Rows with either flag = 1 (extreme_unit_value or charges_exceed_value)",
  p_either_flag = "Share of rows with either flag = 1 (%)",
  n_prior_year = "Rows with a value a year earlier (rise_5pct not blank)",
  n_rise = "Rows with rise_5pct = 1", share_rise = "Share of those rows with rise_5pct = 1 (%)",
  n_all = paste0("Rows with a value, all rows - ", uv),
  n_without = paste0("Rows with a value, flagged rows left out - ", uv),
  median_all = paste0("Median, all rows - ", uv),
  median_without = paste0("Median, flagged rows left out - ", uv),
  difference = "Median with flagged rows left out minus median of all rows")
pretty_name <- function(nm) {
  if (nm %in% names(labels)) return(lab(nm))
  if (grepl("__", nm, fixed = TRUE)) {
    p <- strsplit(nm, "__", fixed = TRUE)[[1]]
    if (!(p[1] %in% names(stat_words)) || !(p[2] %in% names(labels))) stop("Unknown column name: ", nm)
    return(paste0(stat_words[[p[1]]], " - ", lab(p[2])))
  }
  if (nm %in% names(plain_names)) return(plain_names[[nm]])
  stop("Unknown column name: ", nm)
}

# ---- Helpers -----------------------------------------------------------
q <- function(x, p) if (all(is.na(x))) NA_real_ else as.numeric(quantile(x, p, na.rm = TRUE, names = FALSE))
smin  <- function(x) if (all(is.na(x))) NA_real_ else min(x, na.rm = TRUE)
smax  <- function(x) if (all(is.na(x))) NA_real_ else max(x, na.rm = TRUE)
smean <- function(x) if (all(is.na(x))) NA_real_ else mean(x, na.rm = TRUE)
smed  <- function(x) if (all(is.na(x))) NA_real_ else median(x, na.rm = TRUE)
flag_small <- function(n) ifelse(n < MIN_ROWS, "YES", "")
fmt <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)

# Count, median, quartiles, mean, sd, min, max of one variable by group(s).
# "n" is the number of rows WITH a value; the statistics use only those rows.
summ_by <- function(data, groups, var) {
  out <- data |>
    group_by(across(all_of(groups))) |>
    summarise(n = sum(!is.na(.data[[var]])),
              median = smed(.data[[var]]), q1 = q(.data[[var]], 0.25), q3 = q(.data[[var]], 0.75),
              mean = smean(.data[[var]]), sd = sd(.data[[var]], na.rm = TRUE),
              min = smin(.data[[var]]), max = smax(.data[[var]]), .groups = "drop")
  out$flag_under_30 <- flag_small(out$n)
  out <- out[, c(groups, "n", "flag_under_30", "median", "q1", "q3", "mean", "sd", "min", "max")]
  st <- c("n", "median", "q1", "q3", "mean", "sd", "min", "max")
  names(out)[names(out) %in% st] <- paste0(names(out)[names(out) %in% st], "__", var)
  out
}

pair_cor <- function(x, y) {
  ok <- !is.na(x) & !is.na(y)
  n <- sum(ok)
  r <- if (n >= 3 && sd(x[ok]) > 0 && sd(y[ok]) > 0) cor(x[ok], y[ok]) else NA_real_
  list(n = n, r = r)
}

saved <- character()
save_table <- function(tbl, file_stem, title, max_print = 20) {
  cat("\n", strrep("=", 70), "\n", title, "\n(file: ", out_dir, "/", file_stem, ".csv)\n", sep = "")
  # console view: short column names, rounded
  view <- as.data.frame(tbl)
  view[] <- lapply(view, function(x) if (is.numeric(x)) round(x, 3) else x)
  options(width = 250)
  print(head(view, max_print), row.names = FALSE)
  if (nrow(view) > max_print) cat("... ", nrow(view) - max_print, " more rows; the full table is in the file.\n", sep = "")
  if ("flag_under_30" %in% names(tbl))
    cat("Rows in this table: ", nrow(tbl), ". Groups flagged (fewer than ", MIN_ROWS, " rows): ",
        sum(tbl$flag_under_30 == "YES"), ".\n", sep = "")
  for (f in grep("^flag_under_30__", names(tbl), value = TRUE))
    cat("Rows flagged in ", f, ": ", sum(tbl[[f]] == "YES"), " of ", nrow(tbl), ".\n", sep = "")
  # saved file: codebook labels in the headings, numbers rounded to 4 places
  out <- as.data.frame(tbl, stringsAsFactors = FALSE)
  out[] <- lapply(out, function(x) if (is.numeric(x) && !is.integer(x)) round(x, 4) else x)
  names(out) <- vapply(names(out), pretty_name, character(1))
  write_csv(out, file.path(out_dir, paste0(file_stem, ".csv")), na = "")
  saved <<- c(saved, paste0(file_stem, ".csv"))
}

check <- function(ok, msg) if (!isTRUE(ok)) stop("Check failed: ", msg)

N <- nrow(d)
country_rows <- d |> count(country_name, name = "country_total_rows")

# =====================================================================
# Q1. Unit value on its own (one variable)
# =====================================================================
x <- d$unit_value_kg
q1_tbl <- tibble(n__unit_value_kg = sum(!is.na(x)), flag_under_30 = flag_small(sum(!is.na(x))),
                 min__unit_value_kg = smin(x), q1__unit_value_kg = q(x, 0.25),
                 median__unit_value_kg = smed(x), mean__unit_value_kg = smean(x),
                 q3__unit_value_kg = q(x, 0.75), max__unit_value_kg = smax(x),
                 sd__unit_value_kg = sd(x, na.rm = TRUE),
                 nflag__extreme_unit_value = sum(d$extreme_unit_value %in% 1),
                 pflag__extreme_unit_value = 100 * mean(d$extreme_unit_value %in% 1))
save_table(q1_tbl, "q01_unit_value_summary", "Q1. Unit value per kg, all rows")

# =====================================================================
# Q2. Each main driver and each supporting measure on its own
# =====================================================================
q2a <- d |> count(country_name, name = "n_rows") |> arrange(desc(n_rows), country_name) |>
  mutate(share_rows = 100 * n_rows / N, flag_under_30 = flag_small(n_rows))
check(sum(q2a$n_rows) == N, "Q2 country counts do not add to the row total")
save_table(q2a, "q02a_rows_per_country", "Q2a. Rows per supplier country (sorted, most rows first)")

q2b <- d |> count(garment, name = "n_rows") |>
  mutate(share_rows = 100 * n_rows / N, flag_under_30 = flag_small(n_rows))
check(sum(q2b$n_rows) == N, "Q2 garment counts do not add to the row total")
save_table(q2b, "q02b_rows_per_garment", "Q2b. Rows per garment")

q2c <- d |> count(month, name = "n_rows") |> arrange(month) |>
  mutate(share_rows = 100 * n_rows / N, flag_under_30 = flag_small(n_rows))
check(sum(q2c$n_rows) == N, "Q2 month counts do not add to the row total")
save_table(q2c, "q02c_rows_per_month", "Q2c. Rows per month", max_print = 12)

# In this table the variable is the row, so its codebook label is in the first column.
q2d <- do.call(rbind, lapply(c("weight_kg", "freight_per_kg", "duty_rate"), function(v) {
  x <- d[[v]]
  data.frame(row_variable = lab(v), n = sum(!is.na(x)), n_blank = sum(is.na(x)),
             flag_under_30 = flag_small(sum(!is.na(x))),
             min = smin(x), q1 = q(x, 0.25), median = smed(x), mean = smean(x),
             q3 = q(x, 0.75), max = smax(x), sd = sd(x, na.rm = TRUE), stringsAsFactors = FALSE)
}))
save_table(q2d, "q02d_supporting_measures_summary", "Q2d. Weight, freight per kg and duty rate on their own")

# =====================================================================
# Q3. Unit value by garment
# =====================================================================
q3 <- summ_by(d, "garment", "unit_value_kg")
check(sum(q3$n__unit_value_kg) == N, "Q3 counts do not add to the row total")
save_table(q3, "q03_unit_value_by_garment", "Q3. Unit value per kg by garment")

# =====================================================================
# Q4. Unit value by supplier country (all countries; sorted by median)
# =====================================================================
q4 <- summ_by(d, "country_name", "unit_value_kg") |> arrange(desc(median__unit_value_kg))
check(sum(q4$n__unit_value_kg) == N, "Q4 counts do not add to the row total")
save_table(q4, "q04_unit_value_by_country", "Q4. Unit value per kg by supplier country (sorted by median, highest first)")

# =====================================================================
# Q5. Which supporting measures move with unit value (numeric by numeric)
# =====================================================================
q5a <- do.call(rbind, lapply(c("weight_kg", "freight_per_kg", "duty_rate"), function(v) {
  pc <- pair_cor(d$unit_value_kg, d[[v]])
  data.frame(row_variable = lab(v), n_pairs = pc$n, flag_under_30 = flag_small(pc$n), r = pc$r,
             stringsAsFactors = FALSE)
}))
save_table(q5a, "q05a_correlation_with_unit_value",
           "Q5a. Correlation of unit value per kg with each supporting measure (rows with both values)")

cm <- d |> group_by(country_name) |>
  summarise(n_rows = n(), median__unit_value_kg = smed(unit_value_kg), median__weight_kg = smed(weight_kg),
            median__freight_per_kg = smed(freight_per_kg), median__duty_rate = smed(duty_rate), .groups = "drop") |>
  mutate(flag_under_30 = flag_small(n_rows)) |> arrange(desc(n_rows), country_name)
cm <- cm[, c("country_name", "n_rows", "flag_under_30", "median__unit_value_kg", "median__weight_kg",
             "median__freight_per_kg", "median__duty_rate")]
save_table(cm, "q05b_country_medians", "Q5b. Median of each measure for each country (the values the next table correlates)")

q5c <- do.call(rbind, lapply(
  list(list("All countries", cm), list("Countries with 30 or more rows", cm[cm$n_rows >= MIN_ROWS, ])),
  function(s) do.call(rbind, lapply(c("weight_kg", "freight_per_kg", "duty_rate"), function(v) {
    pc <- pair_cor(s[[2]]$median__unit_value_kg, s[[2]][[paste0("median__", v)]])
    data.frame(country_set = s[[1]], row_variable = lab(v), n_countries = pc$n,
               flag_under_30 = flag_small(pc$n), r = pc$r, stringsAsFactors = FALSE)
  }))))
save_table(q5c, "q05c_correlation_of_country_medians",
           "Q5c. Correlation of unit value per kg with each measure, across country medians")

# =====================================================================
# Q6. Share of rows with a rise of 5% or more, by country and garment
# =====================================================================
d6 <- d[!is.na(d$rise_5pct), ]
check(nrow(d6) == 12876, "Q6 expected 12,876 rows with a value a year earlier")
rise_by <- function(groups) {
  out <- d6 |> group_by(across(all_of(groups))) |>
    summarise(n_prior_year = n(), n_rise = sum(rise_5pct == 1), .groups = "drop") |>
    mutate(share_rise = 100 * n_rise / n_prior_year, flag_under_30 = flag_small(n_prior_year))
  out[, c(groups, "n_prior_year", "flag_under_30", "n_rise", "share_rise")]
}
q6a <- rise_by("country_name") |> arrange(desc(share_rise), desc(n_prior_year))
check(sum(q6a$n_prior_year) == 12876, "Q6 country counts do not add up")
save_table(q6a, "q06a_rise_5pct_by_country", "Q6a. Share of rows with a rise of 5% or more, by country (highest share first)")
q6b <- rise_by("garment")
save_table(q6b, "q06b_rise_5pct_by_garment", "Q6b. Share of rows with a rise of 5% or more, by garment")
q6c <- rise_by(c("country_name", "garment")) |> arrange(desc(n_prior_year), country_name, garment)
save_table(q6c, "q06c_rise_5pct_by_country_and_garment",
           "Q6c. Share of rows with a rise of 5% or more, by country and garment (most rows first)")

# =====================================================================
# Q7. Median unit value each month, overall and by garment
# =====================================================================
q7_all <- d |> group_by(month) |>
  summarise(n__unit_value_kg = sum(!is.na(unit_value_kg)), median__unit_value_kg = smed(unit_value_kg), .groups = "drop") |>
  mutate(group = "All garments")
q7_g <- d |> group_by(month, garment) |>
  summarise(n__unit_value_kg = sum(!is.na(unit_value_kg)), median__unit_value_kg = smed(unit_value_kg), .groups = "drop") |>
  mutate(group = as.character(garment))
q7 <- bind_rows(q7_all, q7_g[, names(q7_all)])
q7$flag_under_30 <- flag_small(q7$n__unit_value_kg)
q7$group_order <- match(q7$group, c("All garments", "T-shirts", "Trousers"))
q7 <- q7 |> arrange(group_order, month)
q7 <- q7[, c("group", "month", "n__unit_value_kg", "flag_under_30", "median__unit_value_kg")]
save_table(q7, "q07_unit_value_by_month",
           "Q7. Median unit value per kg for each month, all garments then each garment", max_print = 12)

# =====================================================================
# Q8. Median unit value by country and year (all countries)
# =====================================================================
q8 <- summ_by(d, c("country_name", "year"), "unit_value_kg")
q8 <- q8[, c("country_name", "year", "n__unit_value_kg", "flag_under_30", "median__unit_value_kg")] |>
  left_join(country_rows, by = "country_name") |>
  arrange(desc(country_total_rows), country_name, year)
check(sum(q8$n__unit_value_kg) == N, "Q8 counts do not add to the row total")
save_table(q8, "q08_unit_value_by_country_and_year",
           "Q8. Median unit value per kg by country and year (countries with the most rows first)", max_print = 18)

# =====================================================================
# Q9. Within groups
# =====================================================================
q9a <- summ_by(d, c("country_name", "garment"), "unit_value_kg")
q9a <- q9a[, c("country_name", "garment", "n__unit_value_kg", "flag_under_30", "median__unit_value_kg")] |>
  left_join(country_rows, by = "country_name") |>
  arrange(desc(country_total_rows), country_name, garment)
check(sum(q9a$n__unit_value_kg) == N, "Q9a counts do not add to the row total")
save_table(q9a, "q09a_unit_value_by_country_and_garment",
           "Q9a. Median unit value per kg by country and garment (countries with the most rows first)")

cor_row <- function(sub, type, grp) {
  a <- pair_cor(sub$unit_value_kg, sub$weight_kg)
  b <- pair_cor(sub$unit_value_kg, sub$freight_per_kg)
  tibble(group_type = type, group = grp,
         n_uv__weight_kg = a$n, r_uv__weight_kg = a$r, flag_under_30__weight_kg = flag_small(a$n),
         n_uv__freight_per_kg = b$n, r_uv__freight_per_kg = b$r, flag_under_30__freight_per_kg = flag_small(b$n))
}
q9b_top <- bind_rows(cor_row(d, "All rows", "All rows"),
                     cor_row(d[d$garment == "T-shirts", ], "Garment", "T-shirts"),
                     cor_row(d[d$garment == "Trousers", ], "Garment", "Trousers"))
q9b_cty <- bind_rows(lapply(split(d, d$country_name), function(s) cor_row(s, "Country", s$country_name[1]))) |>
  arrange(desc(n_uv__weight_kg), group)
q9b <- bind_rows(q9b_top, q9b_cty)
save_table(q9b, "q09b_correlations_within_groups",
           "Q9b. Correlation of unit value per kg with weight and with freight per kg: overall, by garment, by country")

# =====================================================================
# Q10. Change from a year earlier in the latest 12 months, by country
# =====================================================================
latest <- max(d$month)
first_month <- seq(latest, by = "-11 months", length.out = 2)[2]
d10 <- d[d$month >= first_month, ]
check(length(unique(d10$month)) == 12, "Q10 expected 12 distinct months")
cat("\nQ10 window: ", format(first_month), " to ", format(latest), " (", fmt(nrow(d10)), " rows)\n", sep = "")
q10 <- summ_by(d10, "country_name", "yoy_change")
q10 <- q10[, c("country_name", "n__yoy_change", "flag_under_30", "median__yoy_change")] |>
  arrange(median__yoy_change)
save_table(q10, "q10_yoy_change_latest_12_months",
           paste0("Q10. Median change from a year earlier, ", format(first_month), " to ", format(latest),
                  ", by country (most negative first)"))

# =====================================================================
# Q11. Missing and flagged rows, and whether they move the results
# =====================================================================
blank_vars <- c("unit_value_lag12", "yoy_change", "rise_5pct", "duty_rate", "calculated_duty", "landed_cost_kg")
flag_vars  <- c("extreme_unit_value", "charges_exceed_value")
d11 <- d
d11$all_rows <- "All rows"
d11$year_chr <- as.character(d11$year)
blank_flag_table <- function(group_col, dim_name) {
  out <- d11 |> group_by(group = .data[[group_col]]) |>
    summarise(n_rows = n(),
              across(all_of(blank_vars), list(nblank = ~sum(is.na(.x)), pblank = ~100 * mean(is.na(.x))),
                     .names = "{.fn}__{.col}"),
              across(all_of(flag_vars), list(nflag = ~sum(.x %in% 1), pflag = ~100 * mean(.x %in% 1)),
                     .names = "{.fn}__{.col}"),
              n_either_flag = sum(extreme_unit_value %in% 1 | charges_exceed_value %in% 1),
              .groups = "drop") |>
    mutate(p_either_flag = 100 * n_either_flag / n_rows, flag_under_30 = flag_small(n_rows),
           dimension = dim_name, group = as.character(group))
  first <- c("dimension", "group", "n_rows", "flag_under_30")
  out[, c(first, setdiff(names(out), first))]
}
q11a <- bind_rows(blank_flag_table("all_rows", "All rows"),
                  blank_flag_table("garment", "Garment"),
                  blank_flag_table("year_chr", "Year"),
                  blank_flag_table("country_name", "Country") |> arrange(desc(n_rows), group))
check(sum(q11a$n_rows[q11a$dimension == "Country"]) == N, "Q11a country counts do not add to the row total")
save_table(q11a, "q11a_blank_and_flagged_rows",
           "Q11a. Blank values and flagged rows: overall, by garment, by year, by country", max_print = 14)

d$flagged_any <- d$extreme_unit_value %in% 1 | d$charges_exceed_value %in% 1
cat("\nQ11 'flagged rows' = rows with extreme_unit_value = 1 OR charges_exceed_value = 1: ",
    fmt(sum(d$flagged_any)), " rows.\n", sep = "")
with_without <- function(group_col) {
  a <- d |> group_by(group = .data[[group_col]]) |>
    summarise(n_all = sum(!is.na(unit_value_kg)), median_all = smed(unit_value_kg), .groups = "drop")
  b <- d[!d$flagged_any, ] |> group_by(group = .data[[group_col]]) |>
    summarise(n_without = sum(!is.na(unit_value_kg)), median_without = smed(unit_value_kg), .groups = "drop")
  out <- left_join(a, b, by = "group")
  out$n_without[is.na(out$n_without)] <- 0L
  out$difference <- out$median_without - out$median_all
  out$flag_under_30 <- flag_small(pmin(out$n_all, out$n_without))
  out[, c("group", "n_all", "n_without", "flag_under_30", "median_all", "median_without", "difference")]
}
q11b <- with_without("country_name") |> arrange(desc(n_all), group)
save_table(q11b, "q11b_country_medians_with_and_without_flagged",
           "Q11b. Country median unit value per kg, all rows and with flagged rows left out (flag = fewer than 30 rows in either count)")
q11c <- with_without("month") |> arrange(group)
q11c$group <- format(q11c$group)
save_table(q11c, "q11c_monthly_medians_with_and_without_flagged",
           "Q11c. Monthly median unit value per kg (all garments), all rows and with flagged rows left out", max_print = 12)

# =====================================================================
# Q12. Correlation matrix (rows where both values exist, pair by pair)
# =====================================================================
cor_vars <- c("import_value", "charges", "cif_value", "calculated_duty", "dutiable_value",
              "air_weight_kg", "vessel_weight_kg", "weight_kg", "unit_value_kg", "freight_per_kg",
              "landed_cost_kg", "duty_rate", "unit_value_lag12", "yoy_change", "year", "rise_5pct")
r_mat <- matrix(NA_real_, length(cor_vars), length(cor_vars), dimnames = list(cor_vars, cor_vars))
n_mat <- r_mat
for (i in cor_vars) for (j in cor_vars) {
  pc <- pair_cor(as.numeric(d[[i]]), as.numeric(d[[j]]))
  r_mat[i, j] <- pc$r; n_mat[i, j] <- pc$n
}
save_matrix <- function(m, stem, title, digits) {
  cat("\n", strrep("=", 70), "\n", title, "\n(file: ", out_dir, "/", stem, ".csv)\n", sep = "")
  view <- data.frame(variable = cor_vars, round(m, 2), check.names = FALSE, row.names = NULL)
  options(width = 300); print(view, row.names = FALSE)
  w <- data.frame(Variable = vapply(cor_vars, lab, character(1)), round(m, digits), check.names = FALSE, row.names = NULL)
  names(w) <- c("Variable", vapply(cor_vars, lab, character(1)))
  write_csv(w, file.path(out_dir, paste0(stem, ".csv")), na = "")
  saved <<- c(saved, paste0(stem, ".csv"))
}
save_matrix(r_mat, "q12a_correlation_matrix", "Q12a. Correlation matrix (Pearson; blank = could not be computed)", 4)
save_matrix(n_mat, "q12b_correlation_pair_counts", "Q12b. Number of rows behind each correlation in Q12a", 0)

cat("\n", strrep("=", 70), "\nTables saved in ", out_dir, ":\n", paste0("  ", saved, collapse = "\n"), "\n", sep = "")
cat("Done. No data were changed.\n")
