# scripts/19_interactive_data.R
# Purpose: build, from the processed data, exactly the data the views of the interactive HTML report need,
# and save them as ONE data file: docs/interactive_data.json. The views are listed in
# documentation/interactive_plan.md (Figures 4, 8, 9, 11, 5 and 12, and the explorer). Nothing else is saved.
# What this script summarizes, samples and rounds is recorded in documentation/wrangling_log.md (steps 19.1 to 19.8).
#   - Summaries: medians and quartiles (R's default quantile rule, the same as scripts/10_explore.R) by country,
#     year and garment; correlations and pair counts (same method as scripts/10_explore.R).
#   - Sample: Figure 5 uses a fixed random sample of 4,000 rows (set.seed(314), the same rows as scripts/12_figures.R).
#   - Rounding: every number that is not a whole number is rounded to 4 decimal places.
#   - Variable names in the file are the project's column names; labels are the codebook labels (documentation/codebook.md).
#   - The file holds countries, garments and numbers only; there are no identifiers of people. It has no time stamp,
#     so running the script again gives the same file.
# At the end the script compares one total or average from each view with the same number in output/tables and
# stops if any pair differs.
# Reads data/processed/apparel_imports_analysis.csv, documentation/codebook.md and tables in output/tables.
# Changes no data. Run from the project folder.

library(readr)
library(dplyr)
library(jsonlite)

proc_file     <- "data/processed/apparel_imports_analysis.csv"
codebook_file <- "documentation/codebook.md"
out_dir       <- "docs"
out_file      <- file.path(out_dir, "interactive_data.json")
MIN_ROWS      <- 30     # a group with fewer rows than this is marked "fewer than 30 rows" (same rule as scripts 10 and 12)
N_SAMPLE      <- 4000   # Figure 5 (decision of 2026-12-21, documentation/interactive_plan.md)
DEC           <- 4      # decimal places kept in the file

for (f in c(proc_file, codebook_file)) if (!file.exists(f)) stop("File not found: ", f)
for (f in c("country_selection", "q01_unit_value_summary", "q04_unit_value_by_country", "q05a_correlation_with_unit_value",
            "q08_unit_value_by_country_and_year", "q09a_unit_value_by_country_and_garment",
            "q11b_country_medians_with_and_without_flagged", "q12c_correlation_matrix_all_numeric",
            "q12d_pair_counts_all_numeric", "fig05_sample_rows"))
  if (!file.exists(file.path("output/tables", paste0(f, ".csv")))) stop("File not found: output/tables/", f, ".csv. Run scripts 10 and 12 first.")

d <- read_csv(proc_file, show_col_types = FALSE,
              col_types = cols(country_code = col_character(), country_name = col_character(),
                               hs_code = col_character(), garment = col_character(),
                               month = col_date(), year = col_integer(),
                               month_of_year = col_integer(), rise_5pct = col_integer(),
                               charges_exceed_value = col_integer(),
                               extreme_unit_value = col_integer(), .default = col_double()))
if (nrow(d) != 16656) stop("Expected 16,656 rows, found ", nrow(d), ". Run 07_clean_plan.R and 09_validate.R first.")
fmt <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)
options(width = 200)

# ---- Labels from the codebook (same method as scripts 10 and 12) ---------------------------------------------------
cb <- readLines(codebook_file, encoding = "UTF-8")
cb <- cb[grepl("^\\| `", cb)]
cb_name  <- sub("^\\| `([^`]+)`.*$", "\\1", cb)
cb_label <- vapply(strsplit(cb, " | ", fixed = TRUE), function(p) p[2], character(1))
cb_label <- gsub("^\"|\"$", "", cb_label)
cb_label <- sub(" \\(student label; UNDOCUMENTED in the dictionary\\)$", "", cb_label)
keep <- !duplicated(cb_name)
labels <- setNames(cb_label[keep], cb_name[keep])
need_labels <- c("country_name", "garment", "year", "unit_value_kg", "freight_per_kg")
if (anyNA(labels[need_labels])) stop("A codebook label is missing for one of: ", paste(need_labels, collapse = ", "))

# ---- Helpers ---------------------------------------------------------------------------------------------------------
nice_name <- function(x) tools::toTitleCase(tolower(x))        # "DOMINICAN REPUBLIC" -> "Dominican Republic"
rnd  <- function(x) round(x, DEC)
smed <- function(x) if (length(x) == 0 || all(is.na(x))) NA_real_ else median(x, na.rm = TRUE)
qnt  <- function(x, p) if (length(x) == 0 || all(is.na(x))) NA_real_ else as.numeric(quantile(x, p, na.rm = TRUE, names = FALSE))
rd_tab <- function(stem) read_csv(file.path("output/tables", paste0(stem, ".csv")), show_col_types = FALSE, name_repair = "minimal",
                                  col_types = cols(.default = col_guess()))
d$flagged_any <- d$extreme_unit_value %in% 1 | d$charges_exceed_value %in% 1     # same definition as scripts 10 and 11
dv <- d[!is.na(d$unit_value_kg), ]                                               # rows with a unit value (every row has one)
if (nrow(dv) != nrow(d)) stop("Some rows have no unit value")

# ---- The 99 countries with at least 30 rows (as in Figure 4) --------------------------------------------------------
cty <- dv |> group_by(country_name) |>
  summarise(rows = n(), median = smed(unit_value_kg), q25 = qnt(unit_value_kg, 0.25), q75 = qnt(unit_value_kg, 0.75), .groups = "drop")
cty99 <- cty |> filter(rows >= MIN_ROWS) |> arrange(desc(median)) |> mutate(rank_highest_first = row_number())
countries99 <- cty99$country_name
cs <- rd_tab("country_selection")
panel <- cs[[1]][cs[[7]] %in% "YES"]; panel_order <- cs[[6]][cs[[7]] %in% "YES"]
panel <- panel[order(panel_order)]
if (length(panel) != 12 || !all(panel %in% countries99)) stop("The 12 panel countries are not all in the 99 countries")

# ---- Figure 4: country dot plot (99 records) ------------------------------------------------------------------------
v_fig04 <- cty99 |>
  transmute(country = nice_name(country_name), rank_highest_first, rows,
            median = rnd(median), q25 = rnd(q25), q75 = rnd(q75), panel_country = country_name %in% panel)

# ---- Figure 8: twelve panel countries by year (108 records) ---------------------------------------------------------
v_fig08 <- dv |> filter(country_name %in% panel) |> group_by(country_name, year) |>
  summarise(rows = n(), median = smed(unit_value_kg), months_in_year = n_distinct(month), .groups = "drop") |>
  mutate(panel_order = match(country_name, panel)) |> arrange(panel_order, year) |>
  transmute(country = nice_name(country_name), panel_order, year, rows, median = rnd(median), partial_year = months_in_year < 12)

# ---- Figure 9: T-shirts and trousers within each of the 99 countries (198 records) ----------------------------------
v_fig09 <- expand.grid(country_name = countries99, garment = c("T-shirts", "Trousers"), stringsAsFactors = FALSE) |>
  left_join(dv |> group_by(country_name, garment) |> summarise(rows = n(), median = smed(unit_value_kg), .groups = "drop"),
            by = c("country_name", "garment")) |>
  mutate(rows = ifelse(is.na(rows), 0L, rows)) |>
  arrange(match(country_name, countries99), garment) |>
  transmute(country = nice_name(country_name), garment, rows, median = rnd(median), fewer_than_30_rows = rows < MIN_ROWS)

# ---- Figure 11: medians with and without flagged rows, 99 countries (99 records, 198 medians) -----------------------
a11 <- dv |> group_by(country_name) |> summarise(rows_all = n(), median_all = smed(unit_value_kg), .groups = "drop")
b11 <- dv[!dv$flagged_any, ] |> group_by(country_name) |> summarise(rows_without_flagged = n(), median_without_flagged = smed(unit_value_kg), .groups = "drop")
v_fig11 <- tibble(country_name = countries99) |> left_join(a11, by = "country_name") |> left_join(b11, by = "country_name") |>
  mutate(rows_without_flagged = ifelse(is.na(rows_without_flagged), 0L, rows_without_flagged),
         rows_left_out = rows_all - rows_without_flagged,
         difference = median_without_flagged - median_all,
         fewer_than_30_rows = pmin(rows_all, rows_without_flagged) < MIN_ROWS) |>
  transmute(country = nice_name(country_name), rows_all, rows_without_flagged, rows_left_out,
            median_all = rnd(median_all), median_without_flagged = rnd(median_without_flagged), difference = rnd(difference), fewer_than_30_rows)

# ---- Figure 5: freight per kg against unit value: fixed random sample of 4,000 rows ---------------------------------
pool5 <- d |> filter(!is.na(freight_per_kg), !is.na(unit_value_kg), freight_per_kg > 0, unit_value_kg > 0)
set.seed(314)                                            # the same 4,000 rows as scripts/12_figures.R
tab5 <- pool5[sort(sample(nrow(pool5), N_SAMPLE)), ]
pc <- function(x, y) { ok <- !is.na(x) & !is.na(y); list(r = cor(x[ok], y[ok]), n = sum(ok)) }
c_fr <- pc(d$unit_value_kg, d$freight_per_kg); c_wt <- pc(d$unit_value_kg, d$weight_kg); c_du <- pc(d$unit_value_kg, d$duty_rate)
v_fig05 <- list(
  correlations = list(freight_per_kg = list(r = rnd(c_fr$r), rows = c_fr$n), weight_kg = list(r = rnd(c_wt$r), rows = c_wt$n),
                      duty_rate = list(r = rnd(c_du$r), rows = c_du$n)),
  rows_with_freight_above_0 = nrow(pool5),
  rows_shown = nrow(tab5),
  points = list(garment = tab5$garment, freight_per_kg = rnd(tab5$freight_per_kg), unit_value_kg = rnd(tab5$unit_value_kg)))

# ---- Figure 12: correlation heat map (19 variables; 361 cells) ------------------------------------------------------
short_names <- c(year = "Calendar year", month_of_year = "Month number", import_value = "Total import value",
                 charges = "Import charges", cif_value = "CIF value", calculated_duty = "Calculated duty",
                 dutiable_value = "Dutiable value", air_weight_kg = "Air shipping weight",
                 vessel_weight_kg = "Vessel shipping weight", weight_kg = "Total shipping weight",
                 unit_value_kg = "Unit value per kg", freight_per_kg = "Freight per kg",
                 landed_cost_kg = "Landed cost per kg", duty_rate = "Duty rate",
                 unit_value_lag12 = "Unit value a year earlier",
                 yoy_change = "Change in unit value from a year earlier",
                 rise_5pct = "Rose 5% or more from a year earlier (0/1)",
                 charges_exceed_value = "Charges exceed value (0/1)",
                 extreme_unit_value = "Extreme unit value (0/1)")      # same short names as scripts/12_figures.R
vars12 <- names(short_names)
if (anyNA(labels[vars12])) stop("A codebook label is missing for a heat map variable")
if (!all(vars12 %in% names(d))) stop("A heat map variable is not in the processed file")
cells <- vector("list", length(vars12)^2); k <- 0L
for (i in vars12) for (j in vars12) {
  x <- as.numeric(d[[i]]); y <- as.numeric(d[[j]]); ok <- !is.na(x) & !is.na(y)
  r <- if (sum(ok) >= 3 && sd(x[ok]) > 0 && sd(y[ok]) > 0) cor(x[ok], y[ok]) else NA_real_
  k <- k + 1L; cells[[k]] <- data.frame(row_variable = i, column_variable = j, r = rnd(r), rows = sum(ok), stringsAsFactors = FALSE)
}
v_fig12 <- list(
  variables = data.frame(name = vars12, label = unname(labels[vars12]), short_label = unname(short_names[vars12]), stringsAsFactors = FALSE),
  cells = bind_rows(cells))

# ---- Explorer: 99 countries by 3 garment choices by 2 row sets (594 records) plus 6 overall records -----------------
garment_choices <- c("All", "T-shirts", "Trousers"); row_sets <- c("All rows", "Flagged rows left out")
summ_explorer <- function(data, by_country) {
  out <- vector("list", 0)
  for (g in garment_choices) for (rs in row_sets) {
    s <- dv
    if (g != "All") s <- s[s$garment == g, ]
    if (rs == "Flagged rows left out") s <- s[!s$flagged_any, ]
    if (by_country) {
      for (cn in countries99) {
        x <- s$unit_value_kg[s$country_name == cn]
        out[[length(out) + 1]] <- data.frame(country = nice_name(cn), garment_choice = g, row_set = rs, rows = length(x),
                                             q25 = rnd(qnt(x, 0.25)), median = rnd(smed(x)), q75 = rnd(qnt(x, 0.75)),
                                             fewer_than_30_rows = length(x) < MIN_ROWS, stringsAsFactors = FALSE)
      }
    } else {
      x <- s$unit_value_kg
      out[[length(out) + 1]] <- data.frame(garment_choice = g, row_set = rs, rows = length(x),
                                           q25 = rnd(qnt(x, 0.25)), median = rnd(smed(x)), q75 = rnd(qnt(x, 0.75)), stringsAsFactors = FALSE)
    }
  }
  bind_rows(out)
}
v_explorer_country <- summ_explorer(dv, TRUE)
v_explorer_overall <- summ_explorer(dv, FALSE)

# ---- Save the one data file -------------------------------------------------------------------------------------------
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
about <- list(
  source_file = "data/processed/apparel_imports_analysis.csv", rows_in_source = nrow(d), min_rows = MIN_ROWS, decimals = DEC,
  countries_shown = length(countries99), panel_countries = nice_name(panel),
  flagged_rows_definition = "extreme_unit_value = 1 or charges_exceed_value = 1",
  rank_note = "rank_highest_first: 1 = the country with the highest median unit value",
  explorer_garment_choices = garment_choices, explorer_row_sets = row_sets,
  labels = as.list(labels[need_labels]))
all_views <- list(
  about = about,
  fig04_country_dots = v_fig04,
  fig08_panel_by_year = v_fig08,
  fig09_garment_within_country = v_fig09,
  fig11_flagged_rows_effect = v_fig11,
  fig05_freight_vs_unit_value = v_fig05,
  fig12_correlation_heat_map = v_fig12,
  explorer_by_country = v_explorer_country,
  explorer_overall = v_explorer_overall)
write_json(all_views, out_file, dataframe = "rows", digits = NA, na = "null", auto_unbox = TRUE, pretty = FALSE)
size_bytes <- file.size(out_file)

# ---- Report: size and records per view ---------------------------------------------------------------------------------
recs <- c("Figure 4: countries" = nrow(v_fig04), "Figure 8: panel country by year" = nrow(v_fig08),
          "Figure 9: country by garment" = nrow(v_fig09), "Figure 11: countries (two medians each)" = nrow(v_fig11),
          "Figure 5: sampled rows" = length(v_fig05$points$unit_value_kg), "Figure 12: heat map cells" = nrow(v_fig12$cells),
          "Explorer: country by garment choice by row set" = nrow(v_explorer_country), "Explorer: overall records" = nrow(v_explorer_overall))
cat("\n=== Interactive data file ===\n")
cat("Saved: ", out_file, "\n", "Size: ", fmt(size_bytes), " bytes (", round(size_bytes / 1024, 1), " KB)\n", sep = "")
cat("\nRecords per view:\n"); print(data.frame(view = names(recs), records = as.integer(recs)), row.names = FALSE)
if (any(recs[c("Figure 4: countries", "Figure 11: countries (two medians each)")] != 99) || recs[["Figure 8: panel country by year"]] != 108 ||
    recs[["Figure 9: country by garment"]] != 198 || recs[["Figure 5: sampled rows"]] != N_SAMPLE ||
    recs[["Explorer: country by garment choice by row set"]] != 594 || recs[["Explorer: overall records"]] != 6)
  stop("A view does not have the number of records in documentation/interactive_plan.md")
if (recs[["Figure 12: heat map cells"]] > 400) stop("The heat map has more than 400 cells")

# ---- Check: one total or average per view, data file against output/tables ------------------------------------------
back <- fromJSON(out_file)                                   # read the saved file back, so the file itself is what is checked
q04 <- rd_tab("q04_unit_value_by_country");   q04 <- q04[is.na(q04[[3]]), ]
q08 <- rd_tab("q08_unit_value_by_country_and_year"); q08 <- q08[q08[[1]] %in% panel, ]
q09 <- rd_tab("q09a_unit_value_by_country_and_garment"); q09 <- q09[q09[[1]] %in% countries99, ]
q11 <- rd_tab("q11b_country_medians_with_and_without_flagged"); q11 <- q11[q11[[1]] %in% countries99, ]
q05 <- rd_tab("q05a_correlation_with_unit_value")
q01 <- rd_tab("q01_unit_value_summary")
q12c <- rd_tab("q12c_correlation_matrix_all_numeric"); q12d <- rd_tab("q12d_pair_counts_all_numeric")
ri <- grep("\\[unit_value_kg\\]$", q12c[[1]]); ci <- grep("\\[freight_per_kg\\]$", names(q12c))
ex_all <- back$explorer_overall[back$explorer_overall$garment_choice == "All" & back$explorer_overall$row_set == "All rows", ]
chk <- data.frame(
  view = c("Figure 4", "Figure 8", "Figure 9", "Figure 11", "Figure 5", "Figure 12", "Explorer", "Explorer"),
  measure = c("total rows behind the 99 countries", "total rows behind the 108 points", "total rows behind the 198 country-garment records",
              "number of countries whose median changes when flagged rows are left out", "correlation of unit value with freight per kg",
              "correlation of unit value with freight per kg (heat map cell)", "overall median unit value, all garments, all rows",
              "rows behind the overall median"),
  data_file = c(sum(back$fig04_country_dots$rows), sum(back$fig08_panel_by_year$rows), sum(back$fig09_garment_within_country$rows),
                sum(abs(back$fig11_flagged_rows_effect$difference) > 1e-9), back$fig05_freight_vs_unit_value$correlations$freight_per_kg$r,
                back$fig12_correlation_heat_map$cells$r[back$fig12_correlation_heat_map$cells$row_variable == "unit_value_kg" &
                                                       back$fig12_correlation_heat_map$cells$column_variable == "freight_per_kg"],
                ex_all$median, ex_all$rows),
  output_tables = c(sum(q04[[2]]), sum(q08[[3]]), sum(q09[[3]]), sum(abs(q11[[7]]) > 1e-9),
                    q05[[4]][grepl("freight_per_kg", q05[[1]])], as.numeric(q12c[[ci]][ri]), q01[[5]], q01[[1]]),
  table_file = c("q04_unit_value_by_country.csv", "q08_unit_value_by_country_and_year.csv", "q09a_unit_value_by_country_and_garment.csv",
                 "q11b_country_medians_with_and_without_flagged.csv", "q05a_correlation_with_unit_value.csv",
                 "q12c_correlation_matrix_all_numeric.csv", "q01_unit_value_summary.csv", "q01_unit_value_summary.csv"),
  stringsAsFactors = FALSE)
chk$match <- abs(chk$data_file - chk$output_tables) < 10^-DEC
cat("\nCheck: one number per view, from the data file and from output/tables:\n")
print(data.frame(chk[, c("view", "measure")], data_file = round(chk$data_file, 4), output_tables = round(chk$output_tables, 4), match = chk$match), row.names = FALSE)
if (!all(chk$match)) stop("A number in the data file differs from output/tables")
# the Figure 5 sample is the sample saved by scripts/12_figures.R
s12 <- rd_tab("fig05_sample_rows")
if (nrow(s12) != N_SAMPLE || any(abs(s12$unit_value_kg - back$fig05_freight_vs_unit_value$points$unit_value_kg) > 10^-DEC) ||
    any(abs(s12$freight_per_kg - back$fig05_freight_vs_unit_value$points$freight_per_kg) > 10^-DEC)) stop("The Figure 5 sample differs from output/tables/fig05_sample_rows.csv")
cat("Figure 5 sample: the 4,000 rows are the same as in output/tables/fig05_sample_rows.csv (values agree to ", DEC, " decimals).\n", sep = "")
cat("All checks passed.\n")
