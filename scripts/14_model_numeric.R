# scripts/14_model_numeric.R
# Purpose: the numeric model. An ordinary linear regression (no splitting, no selection, no
# transformation) of unit_value_kg on country_name, unit_value_lag12 and garment, fitted on every
# row of the processed data that has all four values. Plan: documentation/model_plan.md.
# Reference categories (the group every other group is compared with):
#   country_name -> CHINA      garment -> T-shirts
# Saves in output/tables:  q14a_numeric_estimates.csv, q14b_numeric_fit_summary.csv,
#   q14c_numeric_fitted_values.csv, q14d_numeric_equation.txt, q14e_numeric_three_rows.txt
# Saves in output/figures: fig14a_predicted_vs_actual (.png, .pdf), fig14b_errors_vs_predicted (.png, .pdf)
# Reads data/processed/apparel_imports_analysis.csv. Changes no data. Run from the project folder.

library(readr)
library(dplyr)

source("scripts/11_figure_style.R")

proc_file     <- "data/processed/apparel_imports_analysis.csv"
codebook_file <- "documentation/codebook.md"
out_dir       <- "output/tables"
fig_dir       <- "output/figures"
for (f in c(proc_file, codebook_file)) if (!file.exists(f)) stop("File not found: ", f)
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

# Label of the target from the codebook (same method as 12_figures.R)
cb <- readLines(codebook_file, encoding = "UTF-8")
cb <- cb[grepl("^\\| `", cb)]
cb_name  <- sub("^\\| `([^`]+)`.*$", "\\1", cb)
cb_label <- vapply(strsplit(cb, " | ", fixed = TRUE), function(p) p[2], character(1))
cb_label <- gsub("^\"|\"$", "", cb_label)
cb_label <- sub(" \\(student label; UNDOCUMENTED in the dictionary\\)$", "", cb_label)
keep <- !duplicated(cb_name)
labels <- setNames(cb_label[keep], cb_name[keep])
uv_label <- labels[["unit_value_kg"]]
if (is.null(uv_label) || is.na(uv_label)) stop("No codebook label for unit_value_kg")

# ---- Model data ------------------------------------------------------------------------------
target <- "unit_value_kg"
preds  <- c("country_name", "unit_value_lag12", "garment")
d$garment      <- factor(d$garment, levels = c("T-shirts", "Trousers"))          # reference: T-shirts
if (!"CHINA" %in% d$country_name) stop("CHINA is not in country_name")
d$country_name <- relevel(factor(d$country_name), ref = "CHINA")                 # reference: China
d$row_id <- seq_len(nrow(d))                                                      # position in the file

# Rows left out: any row missing the target or a predictor, and which variable caused it
miss <- sapply(c(target, preds), function(v) sum(is.na(d[[v]])))
used <- complete.cases(d[, c(target, preds)])
n_all <- nrow(d); n_used <- sum(used); n_out <- n_all - n_used
cat("\n=== Rows used ===\n")
cat("Rows in the processed file:", fmt(n_all), "\n")
cat("Rows left out because of a missing value:", fmt(n_out), "\n")
cat("Missing values by variable (rows can be counted under more than one):\n")
print(data.frame(variable = names(miss), rows_missing = as.integer(miss)), row.names = FALSE)
cat("Rows used to fit the model:", fmt(n_used), "\n")
if (n_out != sum(is.na(d$unit_value_lag12)) || sum(miss[c(target, "country_name", "garment")]) > 0)
  cat("NOTE: the rows left out are not only the rows missing unit_value_lag12; see the table above.\n")
if (n_used != 12876 || n_out != 3780) stop("Expected 12,876 rows used and 3,780 left out (model_plan.md); found ",
                                           n_used, " and ", n_out)
m <- d[used, ]
m$country_name <- droplevels(m$country_name)
cat("Countries in the data:", fmt(nlevels(d$country_name)), "| countries with at least one row used:",
    fmt(nlevels(m$country_name)), "(countries with no row used cannot get an estimate)\n")

# ---- The regression (ordinary least squares, every used row) --------------------------------------
fit <- lm(unit_value_kg ~ country_name + unit_value_lag12 + garment, data = m)
if (any(is.na(coef(fit)))) stop("Some estimates could not be computed: ",
                                paste(names(coef(fit))[is.na(coef(fit))], collapse = ", "))
if (nobs(fit) != n_used) stop("The fit used a different number of rows than counted")

res  <- residuals(fit); pred <- fitted(fit); act <- m$unit_value_kg
r2   <- summary(fit)$r.squared
adj  <- summary(fit)$adj.r.squared
rmse <- sqrt(mean(res^2))                 # root mean squared error: square root of the average squared error, in the target's units
rse  <- summary(fit)$sigma                # for reference: residual standard error (divides by rows minus estimates)
n_est <- length(coef(fit))

cat("\n=== Fit ===\n")
cat("Target:", uv_label, "[unit_value_kg] (currency UNDOCUMENTED; assumed USD per kg)\n")
cat("Rows used:", fmt(n_used), "| estimates (intercept + slopes):", n_est, "\n")
cat("R-squared:", round(r2, 4), "| adjusted R-squared:", round(adj, 4), "\n")
cat("Root mean squared error (same units as the target):", round(rmse, 4), "\n")
cat("Residual standard error (rows minus estimates in the divisor):", round(rse, 4), "\n")

# ---- Table of estimates -------------------------------------------------------------------------
sm <- summary(fit)$coefficients
est <- data.frame(term = rownames(sm), estimate = sm[, 1], std_error = sm[, 2],
                  t_value = sm[, 3], p_value = sm[, 4], row.names = NULL, stringsAsFactors = FALSE)
est$variable <- ifelse(est$term == "(Intercept)", "intercept",
                ifelse(est$term == "unit_value_lag12", "unit_value_lag12",
                ifelse(est$term == "garmentTrousers", "garment", "country_name")))
est$category <- ifelse(est$variable == "country_name", sub("^country_name", "", est$term),
                ifelse(est$variable == "garment", "Trousers", ""))
est$compared_with <- ifelse(est$variable == "country_name", "CHINA",
                     ifelse(est$variable == "garment", "T-shirts", ""))
rows_by_country <- table(m$country_name)
est$rows_in_group <- ifelse(est$variable == "country_name", as.integer(rows_by_country[est$category]),
                     ifelse(est$variable == "garment", sum(m$garment == "Trousers"), NA_integer_))
est <- est[, c("term", "variable", "category", "compared_with", "rows_in_group",
               "estimate", "std_error", "t_value", "p_value")]
write_csv(est, file.path(out_dir, "q14a_numeric_estimates.csv"), na = "")

summ <- data.frame(item = c("rows_in_file", "rows_left_out", "rows_used", "estimates", "r_squared",
                            "adjusted_r_squared", "rmse_target_units", "residual_standard_error",
                            "countries_with_rows_used"),
                   value = c(n_all, n_out, n_used, n_est, r2, adj, rmse, rse, nlevels(m$country_name)))
write_csv(summ, file.path(out_dir, "q14b_numeric_fit_summary.csv"))

fv <- data.frame(row_in_file = m$row_id, country_name = as.character(m$country_name),
                 garment = as.character(m$garment), month = m$month,
                 unit_value_lag12 = m$unit_value_lag12, actual = act, predicted = pred, error = act - pred)
write_csv(fv, file.path(out_dir, "q14c_numeric_fitted_values.csv"))

cat("\n=== Table of estimates (saved: ", out_dir, "/q14a_numeric_estimates.csv) ===\n", sep = "")
cat("Compared with: each country is compared with CHINA; Trousers is compared with T-shirts.\n")
options(width = 250)
show <- est; num <- c("estimate", "std_error", "t_value"); show[num] <- lapply(show[num], round, 4)
show$p_value <- signif(show$p_value, 3)
print(show, row.names = FALSE)

# ---- Fitted equation, with the estimated numbers --------------------------------------------------
b <- setNames(est$estimate, est$term)
f6 <- function(x) formatC(x, digits = 6, format = "g", flag = "#")
eq <- c(
  "Fitted equation (ordinary linear regression)",
  paste0("Rows used: ", fmt(n_used), ". Currency per kg is UNDOCUMENTED (assumed USD per kg)."),
  "",
  "unit_value_kg =",
  paste0("    ", f6(b[["(Intercept)"]])),
  paste0("  + ", f6(b[["unit_value_lag12"]]), " x unit_value_lag12"),
  paste0("  + ", f6(b[["garmentTrousers"]]), " x [garment is Trousers]"),
  paste0("  + (country term, one of the ", nlevels(m$country_name) - 1, " below; CHINA has no term, its term is 0)"),
  "",
  "[garment is Trousers] is 1 for trousers and 0 for T-shirts.",
  "Country terms: each is added only to rows from that country; every other country term is 0.",
  paste0("    + ", f6(est$estimate[est$variable == "country_name"]), "  [country is ",
         est$category[est$variable == "country_name"], "]  (rows: ", est$rows_in_group[est$variable == "country_name"], ")")
)
writeLines(eq, file.path(out_dir, "q14d_numeric_equation.txt"))
cat("\n=== Fitted equation (saved: ", out_dir, "/q14d_numeric_equation.txt) ===\n", sep = "")
cat(eq, sep = "\n")

# ---- Check: three rows worked by hand -------------------------------------------------------------
set.seed(314)
pick <- sort(sample(which(used), 3))                       # three rows of the file that were used in the fit
chk <- character(0)
chk <- c(chk, "Three rows worked out step by step from the fitted equation (rows chosen with set.seed(314)).", "")
max_gap <- 0
for (i in seq_along(pick)) {
  r <- d[pick[i], ]
  cn <- as.character(r$country_name)
  b_c <- if (cn == "CHINA") 0 else b[[paste0("country_name", cn)]]
  b_g <- if (as.character(r$garment) == "Trousers") b[["garmentTrousers"]] else 0
  steps <- c(b[["(Intercept)"]], b_c, b[["unit_value_lag12"]] * r$unit_value_lag12, b_g)
  by_hand <- sum(steps)
  from_r  <- unname(predict(fit, newdata = m[m$row_id == r$row_id, ]))
  max_gap <- max(max_gap, abs(by_hand - from_r))
  chk <- c(chk,
    paste0("Row ", i, " (row ", pick[i], " of the processed file, ", format(r$month), ")"),
    paste0("  Predictor values: country_name = ", cn, "; unit_value_lag12 = ", f6(r$unit_value_lag12),
           "; garment = ", as.character(r$garment)),
    paste0("  Intercept                              = ", f6(steps[1])),
    paste0("  Country term (", cn, if (cn == "CHINA") ", the comparison country" else "", ")  = ", f6(steps[2])),
    paste0("  unit_value_lag12 term: ", f6(b[["unit_value_lag12"]]), " x ", f6(r$unit_value_lag12), " = ", f6(steps[3])),
    paste0("  Garment term (", as.character(r$garment), if (r$garment == "T-shirts") ", the comparison garment" else "", ") = ", f6(steps[4])),
    paste0("  Prediction = ", paste(f6(steps), collapse = " + "), " = ", f6(by_hand)),
    paste0("  Prediction from R's predict()          = ", f6(from_r)),
    paste0("  Actual unit_value_kg                   = ", f6(r$unit_value_kg)),
    paste0("  Actual minus prediction                = ", f6(r$unit_value_kg - by_hand)), "")
}
chk <- c(chk, paste0("Largest gap between the by-hand prediction and R's predict(): ", format(max_gap, digits = 3)))
if (max_gap > 1e-6) stop("By-hand prediction does not match predict()")
writeLines(chk, file.path(out_dir, "q14e_numeric_three_rows.txt"))
cat("\n=== Check: three rows (saved: ", out_dir, "/q14e_numeric_three_rows.txt) ===\n", sep = "")
cat(chk, sep = "\n")

# ---- Figures ----------------------------------------------------------------------------------------
tick_fmt <- function(x) format(x, big.mark = ",", trim = TRUE, scientific = FALSE)
axis_ticks <- function(r) { at <- pretty(r); at[at >= r[1] & at <= r[2]] }
cap_note <- paste0("Each dot is one country-garment-month row. Rows left out for a missing unit_value_lag12: ",
                   fmt(n_out), ".")

draw_14a <- function() {
  lim <- range(c(act, pred)); lim <- lim + c(-1, 1) * 0.03 * diff(lim)
  at <- axis_ticks(lim)
  fig_plot(xlim = lim, ylim = lim, xat = at, xlabels = tick_fmt(at), yat = at, ylabels = tick_fmt(at), left_extra = 0.9,
           xlab = paste0("Actual: ", uv_label),
           ylab = paste0("Predicted: ", uv_label),
           title = sprintf("Predicted against actual unit value: R-squared %.3f, root mean squared error %s (%s rows)",
                           r2, format(round(rmse, 2), big.mark = ","), fmt(n_used)),
           caption = fig_source(n_used, note = cap_note))
  points(act, pred, pch = 19, cex = 0.5, col = adjustcolor(fig_color("garment", m$garment), alpha.f = 0.4))
  abline(0, 1, col = fig_style$text, lwd = 1.5, lty = 2)
  fig_legend("garment", where = "topleft", kind = "point", cex = 0.85)
  legend("bottomright", legend = "45-degree line (predicted = actual)", lty = 2, lwd = 1.5,
         col = fig_style$text, bty = "n", cex = 0.85)
}
draw_14b <- function() {
  xl <- range(pred); xl <- xl + c(-1, 1) * 0.03 * diff(xl)
  yl <- range(res);  yl <- yl + c(-1, 1) * 0.03 * diff(yl)
  fig_plot(xlim = xl, ylim = yl, xat = axis_ticks(xl), xlabels = tick_fmt(axis_ticks(xl)),
           yat = axis_ticks(yl), ylabels = tick_fmt(axis_ticks(yl)), left_extra = 0.9,
           xlab = paste0("Predicted: ", uv_label),
           ylab = "Prediction error (actual minus predicted), same units",
           title = sprintf("Prediction errors against predicted values: errors range from %s to %s (%s rows)",
                           format(round(min(res), 1), big.mark = ","), format(round(max(res), 1), big.mark = ","), fmt(n_used)),
           caption = fig_source(n_used, note = cap_note))
  points(pred, res, pch = 19, cex = 0.5, col = adjustcolor(fig_color("garment", m$garment), alpha.f = 0.4))
  abline(h = 0, col = fig_style$text, lwd = 1.5, lty = 2)
  fig_legend("garment", where = "topleft", kind = "point", cex = 0.85)
  legend("topright", legend = "Zero error", lty = 2, lwd = 1.5, col = fig_style$text, bty = "n", cex = 0.85)
}
fs_a <- fig_save(file.path(fig_dir, "fig14a_predicted_vs_actual"), draw_14a)
fs_b <- fig_save(file.path(fig_dir, "fig14b_errors_vs_predicted"), draw_14b)
cat("\n=== Figures saved ===\n", paste(c(fs_a, fs_b), collapse = "\n"), "\n", sep = "")
cat("Colors: garment (blue = T-shirts, orange = trousers) from scripts/11_figure_style.R. Dashed line = 45-degree line / zero error.\n")
cat("Rows behind each figure:", fmt(n_used), "\n")
