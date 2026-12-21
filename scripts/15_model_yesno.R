# scripts/15_model_yesno.R
# Purpose: the yes/no model. A linear probability model: an ordinary linear regression of the 0/1 target
# rise_5pct (1 = unit value at least 5% above the same month a year earlier, 0 = otherwise) on
# country_name, unit_value_lag12 and garment, fitted on every row that has all four values.
# No other kind of model, no splitting, no selection, no transformation. Plan: documentation/model_plan.md.
# The 0/1 target already exists: it was created in scripts/07_clean_plan.R and its coding is recorded in
# documentation/codebook.md, so this script only checks that it is coded 1/0 and creates nothing new.
# Reference categories: country_name -> CHINA, garment -> T-shirts.
# Predicted probabilities are NOT trimmed, rounded or capped. A prediction of 0.5 or more counts as a yes.
# Saves in output/tables:  q15a_yesno_estimates.csv, q15b_yesno_fit_summary.csv, q15c_yesno_fitted_values.csv,
#   q15d_yesno_equation.txt, q15e_yesno_two_by_two.csv
# Saves in output/figures: fig15_predicted_probability_by_actual (.png, .pdf)
# Reads data/processed/apparel_imports_analysis.csv. Changes no data. Run from the project folder.

library(readr)
library(dplyr)

source("scripts/11_figure_style.R")

proc_file <- "data/processed/apparel_imports_analysis.csv"
out_dir   <- "output/tables"
fig_dir   <- "output/figures"
CUTOFF    <- 0.5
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
fmt <- function(x) format(x, big.mark = ",")
pct <- function(x) paste0(formatC(100 * x, format = "f", digits = 2), "%")

# ---- The 0/1 target: check its coding --------------------------------------------------------------
if (!all(d$rise_5pct %in% c(0L, 1L, NA))) stop("rise_5pct has values other than 0, 1 and blank")
chk_yoy <- !is.na(d$yoy_change)
if (!all(d$rise_5pct[chk_yoy] == as.integer(d$yoy_change[chk_yoy] >= 0.05))) stop("rise_5pct does not match yoy_change >= 0.05")
cat("\n=== The 0/1 target: rise_5pct (1 = unit value at least 5% above the same month a year earlier, 0 = otherwise) ===\n")
cat("Coding checked against yoy_change >= 0.05 in", fmt(sum(chk_yoy)), "rows. Created in scripts/07_clean_plan.R; coding recorded in documentation/codebook.md.\n")
cat("rise_5pct = 1:", fmt(sum(d$rise_5pct == 1, na.rm = TRUE)), "| = 0:", fmt(sum(d$rise_5pct == 0, na.rm = TRUE)),
    "| blank:", fmt(sum(is.na(d$rise_5pct))), "\n")

# ---- Model data ------------------------------------------------------------------------------------------
target <- "rise_5pct"
preds  <- c("country_name", "unit_value_lag12", "garment")
d$garment      <- factor(d$garment, levels = c("T-shirts", "Trousers"))
if (!"CHINA" %in% d$country_name) stop("CHINA is not in country_name")
d$country_name <- relevel(factor(d$country_name), ref = "CHINA")
d$row_id <- seq_len(nrow(d))

miss <- sapply(c(target, preds), function(v) sum(is.na(d[[v]])))
used <- complete.cases(d[, c(target, preds)])
n_all <- nrow(d); n_used <- sum(used); n_out <- n_all - n_used
cat("\n=== Rows used ===\n")
cat("Rows in the processed file:", fmt(n_all), "\n")
cat("Rows left out because of a missing value:", fmt(n_out), "\n")
cat("Missing values by variable (rows can be counted under more than one):\n")
print(data.frame(variable = names(miss), rows_missing = as.integer(miss)), row.names = FALSE)
cat("Rows used to fit the model:", fmt(n_used), "\n")
if (n_used != 12876 || n_out != 3780) stop("Expected 12,876 rows used and 3,780 left out (model_plan.md); found ", n_used, " and ", n_out)
if (!identical(is.na(d$rise_5pct), is.na(d$unit_value_lag12)))
  cat("NOTE: rise_5pct and unit_value_lag12 are not missing in exactly the same rows; see the table above.\n")
m <- d[used, ]
m$country_name <- droplevels(m$country_name)
cat("Countries in the data:", fmt(nlevels(d$country_name)), "| countries with at least one row used:", fmt(nlevels(m$country_name)),
    "(countries with no row used cannot get an estimate)\n")

# ---- The regression: ordinary least squares on the 0/1 target ---------------------------------------
fit <- lm(rise_5pct ~ country_name + unit_value_lag12 + garment, data = m)
if (any(is.na(coef(fit)))) stop("Some estimates could not be computed: ", paste(names(coef(fit))[is.na(coef(fit))], collapse = ", "))
if (nobs(fit) != n_used) stop("The fit used a different number of rows than counted")
pred <- unname(fitted(fit)); act <- m$rise_5pct
r2 <- summary(fit)$r.squared; adj <- summary(fit)$adj.r.squared
n_est <- length(coef(fit))

cat("\n=== Fit ===\n")
cat("Target: rise_5pct (1 = rise of 5% or more from a year earlier)\n")
cat("Rows used:", fmt(n_used), "| estimates (intercept + slopes):", n_est, "\n")
cat("R-squared:", round(r2, 4), "| adjusted R-squared:", round(adj, 4), "\n")

# ---- Predicted probabilities (no trimming, rounding or capping) --------------------------------------
# A prediction that is exactly 0 or 1 in theory can come out as -1e-13 or 1.0000000000001 in the computer.
# Those are rounding noise, not predictions outside zero to one, so a tolerance of one billionth is used.
TOL <- 1e-9
n_below <- sum(pred < -TOL); n_above <- sum(pred > 1 + TOL)
cat("\n=== Predicted probabilities (as fitted) ===\n")
cat("Smallest:", format(min(pred), digits = 6), "| largest:", format(max(pred), digits = 6), "\n")
cat("Below 0:", fmt(n_below), "(", pct(n_below / n_used), ") | above 1:", fmt(n_above), "(", pct(n_above / n_used), ")",
    "| below 0 or above 1:", fmt(n_below + n_above), "(", pct((n_below + n_above) / n_used), ") of", fmt(n_used), "rows\n")

# ---- Table of estimates ---------------------------------------------------------------------------------
sm <- summary(fit)$coefficients
est <- data.frame(term = rownames(sm), estimate = sm[, 1], std_error = sm[, 2], t_value = sm[, 3], p_value = sm[, 4],
                  row.names = NULL, stringsAsFactors = FALSE)
est$variable <- ifelse(est$term == "(Intercept)", "intercept",
                ifelse(est$term == "unit_value_lag12", "unit_value_lag12",
                ifelse(est$term == "garmentTrousers", "garment", "country_name")))
est$category <- ifelse(est$variable == "country_name", sub("^country_name", "", est$term),
                ifelse(est$variable == "garment", "Trousers", ""))
est$compared_with <- ifelse(est$variable == "country_name", "CHINA", ifelse(est$variable == "garment", "T-shirts", ""))
rows_by_country <- table(m$country_name)
est$rows_in_group <- ifelse(est$variable == "country_name", as.integer(rows_by_country[est$category]),
                     ifelse(est$variable == "garment", sum(m$garment == "Trousers"), NA_integer_))
est <- est[, c("term", "variable", "category", "compared_with", "rows_in_group", "estimate", "std_error", "t_value", "p_value")]
write_csv(est, file.path(out_dir, "q15a_yesno_estimates.csv"), na = "")

cat("\n=== Table of estimates (saved: ", out_dir, "/q15a_yesno_estimates.csv; the saved file has every row) ===\n", sep = "")
cat("Compared with: each country is compared with CHINA; Trousers is compared with T-shirts.\n")
options(width = 250, max.print = 5000)
show <- est; num <- c("estimate", "std_error", "t_value"); show[num] <- lapply(show[num], round, 4)
show$p_value <- signif(show$p_value, 3)
print(show, row.names = FALSE)

# ---- Fitted equation -----------------------------------------------------------------------------------------
b <- setNames(est$estimate, est$term)
f6 <- function(x) formatC(x, digits = 6, format = "g", flag = "#")
eq <- c(
  "Fitted equation (linear probability model: ordinary linear regression of the 0/1 target)",
  paste0("Rows used: ", fmt(n_used), "."),
  "",
  "predicted probability that rise_5pct = 1 =",
  paste0("    ", f6(b[["(Intercept)"]])),
  paste0("  + ", f6(b[["unit_value_lag12"]]), " x unit_value_lag12"),
  paste0("  + ", f6(b[["garmentTrousers"]]), " x [garment is Trousers]"),
  paste0("  + (country term, one of the ", nlevels(m$country_name) - 1, " below; CHINA has no term, its term is 0)"),
  "",
  "[garment is Trousers] is 1 for trousers and 0 for T-shirts.",
  "Country terms: each is added only to rows from that country; every other country term is 0.",
  paste0("    + ", f6(est$estimate[est$variable == "country_name"]), "  [country is ",
         est$category[est$variable == "country_name"], "]  (rows: ", est$rows_in_group[est$variable == "country_name"], ")"))
writeLines(eq, file.path(out_dir, "q15d_yesno_equation.txt"))
cat("\n=== Fitted equation (saved: ", out_dir, "/q15d_yesno_equation.txt) ===\n", sep = "")
cat(eq, sep = "\n")

# ---- Classification at the 0.5 cutoff -------------------------------------------------------------------------
pred_yes <- as.integer(pred >= CUTOFF)
tab <- table(Predicted = factor(pred_yes, levels = c(0, 1), labels = c("Predicted no (below 0.5)", "Predicted yes (0.5 or more)")),
             Actual    = factor(act,      levels = c(0, 1), labels = c("Actual no", "Actual yes")))
correct   <- sum(diag(tab)) / n_used
n_yes     <- sum(act == 1); n_no <- sum(act == 0)
share_yes <- n_yes / n_used
always    <- max(share_yes, 1 - share_yes)
always_is <- if (share_yes >= 0.5) "yes" else "no"
cat("\n=== Two-by-two table: predicted against actual (prediction of", CUTOFF, "or more counted as a yes) ===\n")
print(addmargins(tab))
cat("\nRows:", fmt(n_used), "| actual yes:", fmt(n_yes), "(", pct(share_yes), ") | actual no:", fmt(n_no), "(", pct(1 - share_yes), ")\n")
cat("Classified correctly by the model:", fmt(sum(diag(tab))), "of", fmt(n_used), "=", pct(correct), "\n")
cat("Correct by always guessing the more common category (", always_is, "): ",
    fmt(if (always_is == "yes") n_yes else n_no), " of ", fmt(n_used), " = ", pct(always), "\n", sep = "")
tab_out <- as.data.frame.matrix(addmargins(tab)); tab_out <- cbind(row = rownames(tab_out), tab_out)
write_csv(tab_out, file.path(out_dir, "q15e_yesno_two_by_two.csv"))

# ---- Summary and fitted values -------------------------------------------------------------------------------------
summ <- data.frame(item = c("rows_in_file", "rows_left_out", "rows_used", "estimates", "r_squared", "adjusted_r_squared",
                            "predicted_min", "predicted_max", "predictions_below_0", "predictions_above_1",
                            "share_below_0_or_above_1", "cutoff", "correct_share_model", "correct_share_always_guess_more_common",
                            "more_common_category", "share_actual_yes", "mean_predicted_probability", "countries_with_rows_used"),
                   value = c(n_all, n_out, n_used, n_est, r2, adj, min(pred), max(pred), n_below, n_above,
                             (n_below + n_above) / n_used, CUTOFF, correct, always, always_is, share_yes, mean(pred),
                             nlevels(m$country_name)))
write_csv(summ, file.path(out_dir, "q15b_yesno_fit_summary.csv"))
fv <- data.frame(row_in_file = m$row_id, country_name = as.character(m$country_name), garment = as.character(m$garment),
                 month = m$month, unit_value_lag12 = m$unit_value_lag12, actual = act, predicted_probability = pred,
                 predicted_class = pred_yes)
write_csv(fv, file.path(out_dir, "q15c_yesno_fitted_values.csv"))

# ---- Check: share of yes rows against the average predicted probability --------------------------------------------
cat("\n=== Check: share of yes rows against the average predicted probability ===\n")
cat("Share of yes rows in the data (", fmt(n_yes), " of ", fmt(n_used), "): ", format(share_yes, digits = 12), "\n", sep = "")
cat("Average predicted probability:                    ", format(mean(pred), digits = 12), "\n", sep = "")
cat("Difference:", format(share_yes - mean(pred), digits = 3), "\n")
if (abs(share_yes - mean(pred)) > 1e-9) stop("Share of yes rows and average predicted probability differ")

# ---- Figure: predicted probability for the actual yes rows and the actual no rows -----------------------------------
draw_15 <- function() {
  lo <- floor(min(pred) * 20) / 20; hi <- ceiling(max(pred) * 20) / 20
  brk <- seq(lo, hi, by = 0.05)
  h1 <- hist(pred[act == 1], breaks = brk, plot = FALSE)
  h0 <- hist(pred[act == 0], breaks = brk, plot = FALSE)
  s1 <- h1$counts / n_yes; s0 <- h0$counts / n_no
  ymax <- max(s1, s0) * 1.3
  yat <- pretty(c(0, ymax)); yat <- yat[yat <= ymax]
  xat <- pretty(c(lo, hi)); xat <- xat[xat >= lo & xat <= hi]
  fig_plot(xlim = c(lo, hi), ylim = c(0, ymax), xat = xat, xlabels = format(xat, nsmall = 1, trim = TRUE),
           yat = yat, ylabels = paste0(round(100 * yat), "%"),
           xlab = "Predicted probability of a rise of 5% or more (as fitted, not capped)",
           ylab = "Share of the rows in the group",
           title = sprintf("Predicted probability for actual yes rows (%s) and actual no rows (%s); smallest %.3f, largest %.3f",
                           fmt(n_yes), fmt(n_no), min(pred), max(pred)),
           caption = fig_source(n_used, note = "Bars show the share of actual yes rows and of actual no rows in each 0.05-wide band. Dashed line = 0.5 cutoff."),
           top_extra = 0)
  rect(h0$breaks[-length(h0$breaks)], 0, h0$breaks[-1], s0, col = adjustcolor(fig_color("rise_5pct", "0"), 0.55), border = "white", lwd = 0.5)
  rect(h1$breaks[-length(h1$breaks)], 0, h1$breaks[-1], s1, col = adjustcolor(fig_color("rise_5pct", "1"), 0.55), border = "white", lwd = 0.5)
  abline(v = CUTOFF, lty = 2, lwd = 1.5, col = fig_style$text)
  fig_legend("rise_5pct", values = c("1", "0"), where = "topleft", kind = "fill", cex = 0.8)
}
fs <- fig_save(file.path(fig_dir, "fig15_predicted_probability_by_actual"), draw_15)
cat("\n=== Figure saved ===\n", paste(fs, collapse = "\n"), "\n", sep = "")
cat("Colors: rise_5pct palette from scripts/11_figure_style.R (orange-red = actual yes, gray = actual no); where bars overlap the colors blend. Rows behind the figure:", fmt(n_used), "\n")
