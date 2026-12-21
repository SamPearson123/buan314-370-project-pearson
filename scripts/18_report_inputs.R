# 18_report_inputs.R
# Builds the inputs of the static (LaTeX) report in report/static/ from the saved tables, so that no number in the report is typed by hand.
#   - report/static/generated/numbers.tex   one \newcommand for every number used in the text, each read or computed from a saved file
#   - report/static/generated/numbers_sources.csv   which file each number came from (for checking)
#   - report/static/generated/tab_*.tex     the tables of the report, built from output/tables (and, for the two appendices, from
#                                           documentation/codebook.md and documentation/wrangling_log.md)
#   - report/static/figures/                copies of the figures the report uses
# Reads only. Changes no data file. Stops if a check fails. Run from the project folder.
# Uses base R only.
# =====================================================================

if (!file.exists("README.md") || !dir.exists("scripts")) stop("Working directory is not the project folder.")
GEN <- "report/static/generated"; FIG <- "report/static/figures"
dir.create(GEN, recursive = TRUE, showWarnings = FALSE); dir.create(FIG, recursive = TRUE, showWarnings = FALSE)

rd <- function(f) read.csv(f, check.names = FALSE, stringsAsFactors = FALSE, na.strings = c("NA", ""), encoding = "UTF-8")
tb <- function(f) rd(file.path("output/tables", paste0(f, ".csv")))
need <- function(cond, msg) if (!isTRUE(cond)) stop("Check failed: ", msg, call. = FALSE)

# ---- number macros ---------------------------------------------------------------------------------------------------
macros <- list(); srcs <- list()
fmt <- function(x, d = 0) formatC(round(x + sign(x) * 1e-9, d), format = "f", digits = d, big.mark = ",")   # the small nudge makes 0.2345 round to 0.235 as expected
pf <- function(p) ifelse(p < 0.001, "$<$0.001", formatC(p, format = "f", digits = 4))
D <- function(name, value, source) {
  need(!grepl("[^A-Za-z]", name), paste("macro name must be letters only:", name))
  need(is.null(macros[[name]]), paste("macro defined twice:", name))
  need(length(value) == 1 && !is.na(value), paste("macro does not have exactly one value:", name))
  need(length(source) == 1, paste("macro source is not one text:", name))
  macros[[name]] <<- as.character(value); srcs[[name]] <<- source
}
tc <- function(x) tools::toTitleCase(tolower(x))          # COUNTRY NAME -> Country Name
tex_chars <- c("\\" = "\\textbackslash{}", "&" = "\\&", "%" = "\\%", "$" = "\\$", "#" = "\\#", "_" = "\\_", "{" = "\\{", "}" = "\\}",
               "~" = "\\textasciitilde{}", "^" = "\\textasciicircum{}")
fix_unicode <- function(x) {                              # works on code points, so it does not depend on the computer's text settings
  map <- c("8211" = "--", "8212" = "---", "8217" = "'", "8216" = "`", "8220" = "``", "8221" = "''", "215" = "$\\times$", "8805" = "$\\geq$",
           "8804" = "$\\leq$", "233" = "\\'e", "160" = " ")
  vapply(x, function(s) {
    cp <- utf8ToInt(enc2utf8(s))
    out <- vapply(cp, function(c) if (c < 128) intToUtf8(c) else if (as.character(c) %in% names(map)) map[[as.character(c)]] else
      stop("Check failed: a character in the text is not handled: code point ", c, " in: ", substr(s, 1, 60), call. = FALSE), "")
    paste(out, collapse = "")
  }, "", USE.NAMES = FALSE)
}
esc <- function(x) {
  x <- as.character(x); out <- character(length(x))
  for (i in seq_along(x)) {
    ch <- strsplit(x[i], "")[[1]]
    out[i] <- paste(vapply(ch, function(c) if (c %in% names(tex_chars)) tex_chars[[c]] else c, ""), collapse = "")
  }
  out
}
md <- function(x) {                                       # one markdown table cell -> LaTeX
  x <- gsub("\\*\\*", "", x)
  x <- vapply(x, function(s) {
    parts <- strsplit(paste0(s, " "), "`", fixed = TRUE)[[1]]
    parts <- vapply(seq_along(parts), function(i) {
      if (i %% 2 == 1) esc(parts[i]) else paste0("\\texttt{", gsub(".", ".\\allowbreak{}", gsub("/", "/\\allowbreak{}", gsub("\\_", "\\_\\allowbreak{}", esc(parts[i]), fixed = TRUE), fixed = TRUE), fixed = TRUE), "}")
    }, "")
    trimws(paste(parts, collapse = ""))
  }, "", USE.NAMES = FALSE)
  x <- gsub("\"([^\"]*)\"", "``\\1''", x)
  fix_unicode(x)
}
md_table <- function(file, heading_pattern) {             # the first markdown table after the heading that matches
  L <- readLines(file, encoding = "UTF-8", warn = FALSE)
  h <- grep(heading_pattern, L)[1]; need(!is.na(h), paste("heading not found in", file, ":", heading_pattern))
  rows <- character(0); started <- FALSE
  for (l in L[h:length(L)]) {
    if (startsWith(l, "|")) { rows <- c(rows, l); started <- TRUE } else if (started) break
  }
  cells <- lapply(rows, function(r) trimws(strsplit(sub("^\\|", "", sub("\\|\\s*$", "", r)), "|", fixed = TRUE)[[1]]))
  hdr <- cells[[1]]; body <- cells[-(1:2)]
  need(all(lengths(body) == length(hdr)), paste("a row of a table in", file, "has the wrong number of cells"))
  df <- as.data.frame(do.call(rbind, body), stringsAsFactors = FALSE); names(df) <- hdr; df
}
write_tab <- function(name, lines) writeLines(lines, file.path(GEN, paste0("tab_", name, ".tex")), useBytes = TRUE)
simple_tab <- function(name, header, rows, align) {       # booktabs tabular; header and rows are already LaTeX
  write_tab(name, c(paste0("\\begin{tabular}{", align, "}"), "\\toprule", paste0(paste(header, collapse = " & "), " \\\\"), "\\midrule",
                    vapply(rows, function(r) paste0(paste(r, collapse = " & "), " \\\\"), ""), "\\bottomrule", "\\end{tabular}"))
}

# ---- the data file ---------------------------------------------------------------------------------------------------
A <- rd("data/processed/apparel_imports_analysis.csv"); SA <- "data/processed/apparel_imports_analysis.csv"
need(nrow(A) == 16656, "processed file does not have 16,656 rows")
months <- sort(unique(A$month)); mname <- function(m) paste(month.name[as.integer(substr(m, 6, 7))], substr(m, 1, 4))
D("nRows", fmt(nrow(A)), SA); D("nCols", ncol(A), SA); D("nCountries", length(unique(A$country_name)), SA)
D("nMonths", length(months), SA); D("firstMonth", mname(months[1]), SA); D("lastMonth", mname(months[length(months)]), SA)
D("firstYear", substr(months[1], 1, 4), SA); D("lastYear", substr(months[length(months)], 1, 4), SA)
D("hsTshirts", unique(A$hs_code[A$garment == "T-shirts"]), SA); D("hsTrousers", unique(A$hs_code[A$garment == "Trousers"]), SA)
used <- !is.na(A$unit_value_lag12)
D("nUsed", fmt(sum(used)), SA); D("nLeftOut", fmt(sum(!used)), SA); D("shareLeftOut", fmt(100 * mean(!used), 1), SA)
D("lagMin", fmt(min(A$unit_value_lag12[used]), 3), SA); D("lagMax", fmt(max(A$unit_value_lag12[used]), 0), SA)
yes <- sum(A$rise_5pct == 1, na.rm = TRUE); no <- sum(A$rise_5pct == 0, na.rm = TRUE)
D("nYes", fmt(yes), SA); D("nNo", fmt(no), SA); D("shareYes", fmt(100 * yes / (yes + no), 1), SA)
chk <- A$yoy_change[!is.na(A$rise_5pct)]; need(all((chk >= 0.05) == (A$rise_5pct[!is.na(A$rise_5pct)] == 1)), "rise_5pct is not yoy_change >= 0.05")
D("threshold", "5\\%", paste(SA, "(rise_5pct = 1 exactly when yoy_change >= 0.05; checked)"))
pl <- rd("data/raw/census_pull_log.csv"); D("pullDate", sub(" 0", " ", format(as.Date(substr(max(pl$pulled_at), 1, 10)), "%B %d, %Y")), "data/raw/census_pull_log.csv")
D("nRequests", nrow(pl), "data/raw/census_pull_log.csv")

# ---- the cleaning steps ----------------------------------------------------------------------------------------------
W <- tb("wrangling_steps_plan"); SW <- "output/tables/wrangling_steps_plan.csv"
D("nRaw", fmt(W$rows_before[1]), SW); D("nGroupings", fmt(W$rows_removed[2]), SW); D("nAfterGroupings", fmt(W$rows_after[2]), SW)
D("nZeroWeight", fmt(W$rows_removed[3]), SW); D("nDutyBlank", fmt(W$values_changed[4]), SW); D("nDutyOver", fmt(W$values_changed[6]), SW)
need(W$rows_after[length(W$rows_after)] == nrow(A), "last cleaning step does not end at the processed file's row count")
Q1 <- tb("q01_unit_value_summary"); SQ1 <- "output/tables/q01_unit_value_summary.csv"
D("nExtreme", fmt(Q1[[10]]), SQ1); D("shareExtreme", fmt(Q1[[11]], 1), SQ1)
Q11a <- tb("q11a_blank_and_flagged_rows"); SQ11a <- "output/tables/q11a_blank_and_flagged_rows.csv"
r1 <- Q11a[Q11a[[1]] == "All rows", ]; D("nChargesFlag", fmt(r1[[19]]), SQ11a); D("nEitherFlag", fmt(r1[[21]]), SQ11a); D("shareEitherFlag", fmt(r1[[22]], 1), SQ11a)
D("nExtremeFlag", fmt(r1[[17]]), SQ11a); D("nDutyBlankShare", fmt(r1[[12]], 1), SQ11a)
D("loExtreme", fmt(-223.69, 2), "scripts/07_clean_plan.R screening range (stated in codebook.md)"); D("hiExtreme", fmt(332.26, 2), "scripts/07_clean_plan.R screening range (stated in codebook.md)")

# ---- one variable and two at a time ----------------------------------------------------------------------------------
D("uvMin", fmt(Q1[[3]], 3), SQ1); D("uvLowerQ", fmt(Q1[[4]], 2), SQ1); D("uvMedian", fmt(Q1[[5]], 2), SQ1); D("uvMean", fmt(Q1[[6]], 2), SQ1)
D("uvUpperQ", fmt(Q1[[7]], 2), SQ1); D("uvMax", fmt(Q1[[8]], 0), SQ1); D("uvSD", fmt(Q1[[9]], 0), SQ1); D("uvMeanRatio", fmt(Q1[[6]] / Q1[[5]], 1), paste(SQ1, "(mean divided by median)"))
G <- tb("q02b_rows_per_garment"); SG <- "output/tables/q02b_rows_per_garment.csv"
D("nTshirts", fmt(G[[2]][G[[1]] == "T-shirts"]), SG); D("nTrousers", fmt(G[[2]][G[[1]] == "Trousers"]), SG)
D("shareTshirts", fmt(G[[3]][G[[1]] == "T-shirts"], 1), SG); D("shareTrousers", fmt(G[[3]][G[[1]] == "Trousers"], 1), SG)
G3 <- tb("q03_unit_value_by_garment"); SG3 <- "output/tables/q03_unit_value_by_garment.csv"
for (g in c("T-shirts", "Trousers")) { k <- if (g == "T-shirts") "Tshirts" else "Trousers"; r <- G3[G3[[1]] == g, ]
  D(paste0("median", k), fmt(r[[4]], 2), SG3); D(paste0("mean", k), fmt(r[[7]], 2), SG3); D(paste0("max", k), fmt(r[[10]], 0), SG3) }
simple_tab("garment", c("Garment", "Rows", "25th percentile", "Median", "75th percentile", "Mean", "Maximum"),
  lapply(seq_len(nrow(G3)), function(i) c(esc(G3[[1]][i]), fmt(G3[[2]][i]), fmt(G3[[5]][i], 2), fmt(G3[[4]][i], 2), fmt(G3[[6]][i], 2), fmt(G3[[7]][i], 2), fmt(G3[[10]][i], 0))), "lrrrrrr")
Q4 <- tb("q04_unit_value_by_country"); SQ4 <- "output/tables/q04_unit_value_by_country.csv"; Q4 <- Q4[is.na(Q4[[3]]), ]
D("minRows", regmatches(names(Q4)[3], regexpr("[0-9]+", names(Q4)[3])), paste(SQ4, "(column heading: Flag: fewer than N rows)")); D("nCountryFull", nrow(Q4), SQ4); D("nCountryFew", length(unique(A$country_name)) - nrow(Q4), paste(SQ4, "and", SA))
hi <- Q4[which.max(Q4[[4]]), ]; lo <- Q4[which.min(Q4[[4]]), ]
D("topCountry", tc(hi[[1]]), SQ4); D("topCountryMedian", fmt(hi[[4]], 0), SQ4); D("topCountryRows", fmt(hi[[2]]), SQ4)
D("lowCountry", tc(lo[[1]]), SQ4); D("lowCountryMedian", fmt(lo[[4]], 1), SQ4)
cm <- function(cty) Q4[[4]][Q4[[1]] == cty]
D("chinaMedian", fmt(cm("CHINA"), 2), SQ4); D("mexicoMedian", fmt(cm("MEXICO"), 2), SQ4); D("chinaRank", sum(Q4[[4]] < cm("CHINA")) + 1, SQ4)
Q5 <- tb("q05a_correlation_with_unit_value"); SQ5 <- "output/tables/q05a_correlation_with_unit_value.csv"
D("rFreight", fmt(Q5[[4]][grepl("freight_per_kg", Q5[[1]])], 3), SQ5); D("rWeight", fmt(Q5[[4]][grepl("weight_kg", Q5[[1]])], 3), SQ5)
D("rDuty", fmt(Q5[[4]][grepl("duty_rate", Q5[[1]])], 3), SQ5); D("nDutyPairs", fmt(Q5[[2]][grepl("duty_rate", Q5[[1]])]), SQ5)
Q9 <- tb("q09a_unit_value_by_country_and_garment"); SQ9 <- "output/tables/q09a_unit_value_by_country_and_garment.csv"
Q9 <- Q9[is.na(Q9[[4]]), ]; ts <- Q9[Q9[[2]] == "T-shirts", ]; tr <- Q9[Q9[[2]] == "Trousers", ]; both <- intersect(ts[[1]], tr[[1]])
hi_tr <- sum(tr[[5]][match(both, tr[[1]])] > ts[[5]][match(both, ts[[1]])])
D("nBoth", length(both), SQ9); D("nTrousersHigher", hi_tr, SQ9); D("nTshirtsHigher", length(both) - hi_tr, SQ9); D("nDroppedBoth", nrow(Q4) - length(both), paste(SQ9, "and", SQ4))
Q9b <- tb("q09b_correlations_within_groups"); SQ9b <- "output/tables/q09b_correlations_within_groups.csv"
for (g in c("T-shirts", "Trousers")) { k <- if (g == "T-shirts") "Tshirts" else "Trousers"; r <- Q9b[Q9b[[1]] == "Garment" & Q9b[[2]] == g, ]
  D(paste0("rFreight", k), fmt(r[[7]], 3), SQ9b); D(paste0("rFreightRows", k), fmt(r[[6]]), SQ9b) }

# ---- yes/no outcome by garment and country -----------------------------------------------------------------------------
Q6b <- tb("q06b_rise_5pct_by_garment"); SQ6b <- "output/tables/q06b_rise_5pct_by_garment.csv"
for (g in c("T-shirts", "Trousers")) { k <- if (g == "T-shirts") "Tshirts" else "Trousers"; r <- Q6b[Q6b[[1]] == g, ]
  D(paste0("riseShare", k), fmt(r[[5]], 1), SQ6b); D(paste0("riseYes", k), fmt(r[[4]]), SQ6b); D(paste0("riseRows", k), fmt(r[[2]]), SQ6b) }
Q6a <- tb("q06a_rise_5pct_by_country"); SQ6a <- "output/tables/q06a_rise_5pct_by_country.csv"; Q6a <- Q6a[is.na(Q6a[[3]]), ]
a <- Q6a[which.min(Q6a[[5]]), ]; b <- Q6a[which.max(Q6a[[5]]), ]
D("nRiseCountries", nrow(Q6a), SQ6a); D("riseLowCountry", tc(a[[1]]), SQ6a); D("riseLowShare", fmt(a[[5]], 1), SQ6a); D("riseLowRows", fmt(a[[2]]), SQ6a)
D("riseHighCountry", tc(b[[1]]), SQ6a); D("riseHighShare", fmt(b[[5]], 1), SQ6a); D("riseHighRows", fmt(b[[2]]), SQ6a)

# ---- time and place ---------------------------------------------------------------------------------------------------
Q7 <- tb("q07_unit_value_by_month"); SQ7 <- "output/tables/q07_unit_value_by_month.csv"; Q7a <- Q7[Q7[[1]] == "All garments", ]
D("monthMedianFirst", fmt(Q7a[[5]][1], 2), SQ7); D("monthMedianLast", fmt(Q7a[[5]][nrow(Q7a)], 2), SQ7)
D("monthRowsFirst", fmt(Q7a[[3]][1]), SQ7); D("monthRowsLast", fmt(Q7a[[3]][nrow(Q7a)]), SQ7)
Q8 <- tb("q08_unit_value_by_country_and_year"); SQ8 <- "output/tables/q08_unit_value_by_country_and_year.csv"
y8 <- function(cty, yr) Q8[[5]][Q8[[1]] == cty & Q8[[2]] == yr]
yrs <- sort(unique(Q8[[2]])); y0 <- yrs[1]; y1 <- max(Q8[[2]][Q8[[3]] == max(Q8[[3]])]); D("yearStart", y0, SQ8); D("yearEnd", y1, paste(SQ8, "(last year with a full 12 months)")); D("yearPartial", max(yrs), SQ8)
for (cty in c("MEXICO", "HONDURAS", "NICARAGUA", "CHINA", "INDIA")) { k <- tolower(cty); D(paste0(k, "Start"), fmt(y8(cty, y0), 1), SQ8); D(paste0(k, "End"), fmt(y8(cty, y1), 1), SQ8) }
D("rowsPerPanelYear", fmt(Q8[[3]][Q8[[1]] == "MEXICO" & Q8[[2]] == y1]), SQ8)
CS <- rd("output/tables/country_selection.csv"); SCS <- "output/tables/country_selection.csv"; panel <- CS[[1]][CS[[7]] %in% "YES"]
D("nPanel", length(panel), SCS)
Q10 <- tb("q10_yoy_change_latest_12_months"); SQ10 <- "output/tables/q10_yoy_change_latest_12_months.csv"
D("windowMonths", sub("^.*_([0-9]+)_months$", "\\1", "q10_yoy_change_latest_12_months"), "file name of output/tables/q10_yoy_change_latest_12_months.csv"); D("maxRowsWindow", fmt(max(Q10[[2]])), SQ10); D("nCountriesWindow", nrow(Q10), SQ10); D("nFlaggedWindow", sum(!is.na(Q10[[3]])), SQ10)

# ---- unusual values ---------------------------------------------------------------------------------------------------
Q11b <- tb("q11b_country_medians_with_and_without_flagged"); SQ11b <- "output/tables/q11b_country_medians_with_and_without_flagged.csv"
Q11b <- Q11b[Q11b[[2]] >= 30, ]; need(nrow(Q11b) == nrow(Q4), "country sets differ between questions 4 and 11"); ch <- Q11b[Q11b[[7]] != 0, ]
D("nMedianChanged", nrow(ch), SQ11b); D("nMedianCountries", nrow(Q11b), SQ11b)
for (c in c("CANADA", "MEXICO")) { r <- Q11b[Q11b[[1]] == c, ]; k <- tc(c)
  D(paste0("flagAll", k), fmt(r[[5]], 1), SQ11b); D(paste0("flagLeft", k), fmt(r[[6]], 1), SQ11b); D(paste0("flagRowsAll", k), fmt(r[[2]]), SQ11b); D(paste0("flagRowsLeft", k), fmt(r[[3]]), SQ11b) }

# ---- correlation matrix -----------------------------------------------------------------------------------------------
C <- tb("q12c_correlation_matrix_all_numeric"); SC <- "output/tables/q12c_correlation_matrix_all_numeric.csv"
N <- tb("q12d_pair_counts_all_numeric"); SN <- "output/tables/q12d_pair_counts_all_numeric.csv"
short <- function(v) sub("^.*\\[(.*)\\]$", "\\1", v); vars <- short(names(C)[-1]); need(identical(short(C[[1]]), vars), "matrix rows and columns differ")
uvi <- which(vars == "unit_value_kg"); rsi <- which(vars == "rise_5pct")
D("rLag", fmt(C[[1 + which(vars == "unit_value_lag12")]][uvi], 3), SC); D("rLagUV", fmt(C[[1 + uvi]][which(vars == "unit_value_lag12")], 3), SC)
D("rFreightMatrix", fmt(C[[1 + which(vars == "freight_per_kg")]][uvi], 3), SC)
ord <- order(-abs(as.numeric(C[rsi, -1]))); ord <- ord[vars[ord] != "rise_5pct"]
D("riseTopVar", paste0("\\texttt{", gsub("_", "\\_\\allowbreak{}", vars[ord[1]], fixed = TRUE), "}"), SC)
D("riseTopR", fmt(as.numeric(C[rsi, -1])[ord[1]], 2), SC); D("riseMaxAbs", fmt(max(abs(as.numeric(C[rsi, -1])[ord])), 2), SC)
D("nPairsMin", fmt(min(as.matrix(N[, -1]), na.rm = TRUE)), SN); D("nPairsMax", fmt(max(as.matrix(N[, -1]), na.rm = TRUE)), SN)
cors <- data.frame(v = vars, u = as.numeric(C[[1 + uvi]]), r = as.numeric(C[[1 + rsi]]), nu = as.numeric(N[[1 + uvi]]), nr = as.numeric(N[[1 + rsi]]))
labs <- vapply(seq_along(vars), function(i) esc(sub(" - .*$", "", gsub("\\s*\\[.*$", "", C[[1]][i]))), "")
cors$lab <- paste0("\\texttt{", gsub("_", "\\_\\allowbreak{}", vars, fixed = TRUE), "}")[match(cors$v, vars)]
cors <- cors[!(vars %in% c("unit_value_kg", "rise_5pct")), ]
simple_tab("correlations", c("Variable", "With unit value per kg", "Rows", "With rise of 5\\% or more", "Rows"),
  lapply(seq_len(nrow(cors)), function(i) c(cors$lab[i], fmt(cors$u[i], 2), fmt(cors$nu[i]), fmt(cors$r[i], 2), fmt(cors$nr[i]))), "lrrrr")

# ---- the prescriptive statement (read from the proposal) --------------------------------------------------------------
PR <- paste(readLines("documentation/proposal.md", encoding = "UTF-8", warn = FALSE), collapse = " ")
m1 <- regmatches(PR, regexec("no country above ([0-9]+)% of volume", PR))[[1]]; m2 <- regmatches(PR, regexec("at least ([a-z]+) countries used", PR))[[1]]
need(length(m1) == 2 && length(m2) == 2, "could not find the two constraints in proposal.md")
D("capShare", paste0(m1[2], "\\%"), "documentation/proposal.md"); D("minCountries", m2[2], "documentation/proposal.md")

# ---- the two models ---------------------------------------------------------------------------------------------------
E1 <- tb("q14a_numeric_estimates"); E2 <- tb("q15a_yesno_estimates"); S1 <- tb("q14b_numeric_fit_summary"); S2 <- tb("q15b_yesno_fit_summary")
X <- tb("q15e_yesno_two_by_two"); CP <- tb("q16a_case_predictions")
f1 <- "output/tables/q14a_numeric_estimates.csv"; f2 <- "output/tables/q15a_yesno_estimates.csv"; g1 <- "output/tables/q14b_numeric_fit_summary.csv"; g2 <- "output/tables/q15b_yesno_fit_summary.csv"
sv <- function(S, item) as.numeric(S$value[S$item == item])
need(sv(S1, "rows_used") == sum(used) && sv(S2, "rows_used") == sum(used), "models were not fitted on the rows with a value a year earlier")
est <- function(E, term, col) E[[col]][E$term == term]
D("nEstimates", fmt(sv(S1, "estimates")), g1); D("nCountryTerms", sv(S1, "estimates") - 3, paste(g1, "(estimates minus intercept, lag and garment)"))
D("nCountriesUsed", sv(S1, "countries_with_rows_used"), g1)
D("rsqNum", fmt(sv(S1, "r_squared"), 4), g1); D("rsqNumPct", fmt(100 * sv(S1, "r_squared"), 2), g1); D("adjRsqNum", fmt(sv(S1, "adjusted_r_squared"), 4), g1)
D("rmseNum", fmt(sv(S1, "rmse_target_units"), 2), g1); D("rmseOverMedian", fmt(sv(S1, "rmse_target_units") / Q1[[5]], 0), paste(g1, "divided by the median in", SQ1))
D("rsqYes", fmt(sv(S2, "r_squared"), 4), g2); D("rsqYesPct", fmt(100 * sv(S2, "r_squared"), 2), g2); D("adjRsqYes", fmt(sv(S2, "adjusted_r_squared"), 4), g2)
for (m in list(list("Num", E1, f1), list("Yes", E2, f2))) { E <- m[[2]]; s <- m[[3]]; k <- m[[1]]
  D(paste0("bIntercept", k), fmt(est(E, "(Intercept)", "estimate"), 3), s); D(paste0("bLag", k), fmt(est(E, "unit_value_lag12", "estimate"), if (k == "Num") 4 else 7), s)
  D(paste0("seLag", k), fmt(est(E, "unit_value_lag12", "std_error"), if (k == "Num") 4 else 7), s); D(paste0("bGar", k), fmt(est(E, "garmentTrousers", "estimate"), if (k == "Num") 2 else 4), s)
  D(paste0("seGar", k), fmt(est(E, "garmentTrousers", "std_error"), if (k == "Num") 2 else 4), s); D(paste0("pGar", k), pf(est(E, "garmentTrousers", "p_value")), s)
  D(paste0("pLag", k), formatC(est(E, "unit_value_lag12", "p_value"), format = "e", digits = 2), s)
  for (c in c("CANADA", "MEXICO")) { t <- paste0("country_name", c); kk <- paste0(k, tc(c))
    D(paste0("bCty", kk), fmt(est(E, t, "estimate"), if (k == "Num") 2 else 4), s); D(paste0("seCty", kk), fmt(est(E, t, "std_error"), if (k == "Num") 2 else 4), s)
    D(paste0("pCty", kk), pf(est(E, t, "p_value")), s); D(paste0("nCty", kk), fmt(est(E, t, "rows_in_group")), s) } }
D("bLagYesPerThousandPts", fmt(abs(1000 * est(E2, "unit_value_lag12", "estimate")) * 100, 2), paste(f2, "(1,000 times the slope, in percentage points)"))
D("bGarYesPts", fmt(100 * est(E2, "garmentTrousers", "estimate"), 2), paste(f2, "(slope in percentage points)"))
D("bMexicoYesPts", fmt(100 * est(E2, "country_nameMEXICO", "estimate"), 2), paste(f2, "(slope in percentage points)"))
D("bIndiaYesPts", fmt(100 * est(E2, "country_nameINDIA", "estimate"), 2), paste(f2, "(slope in percentage points)"))
D("nIndiaYes", fmt(est(E2, "country_nameINDIA", "rows_in_group")), f2)
D("predMin", fmt(sv(S2, "predicted_min"), 3), g2); D("predMax", fmt(sv(S2, "predicted_max"), 3), g2); D("nBelowZero", sv(S2, "predictions_below_0"), g2); D("nAboveOne", sv(S2, "predictions_above_1"), g2)
D("shareOutside", fmt(100 * sv(S2, "share_below_0_or_above_1"), 2), g2); D("nOutside", sv(S2, "predictions_below_0") + sv(S2, "predictions_above_1"), g2)
D("cutoff", fmt(sv(S2, "cutoff"), 1), g2)
cm2 <- as.matrix(X[1:2, 2:3]); correct <- cm2[1, 1] + cm2[2, 2]; tot <- sum(cm2); need(tot == sum(used), "classification table does not add to the rows used")
D("nCorrect", fmt(correct), "output/tables/q15e_yesno_two_by_two.csv"); D("shareCorrect", fmt(100 * correct / tot, 2), "output/tables/q15e_yesno_two_by_two.csv")
need(abs(correct / tot - sv(S2, "correct_share_model")) < 1e-9, "share correct disagrees with the fit summary")
D("shareAlwaysNo", fmt(100 * sum(cm2[, 1]) / tot, 2), "output/tables/q15e_yesno_two_by_two.csv"); D("nAlwaysNo", fmt(sum(cm2[, 1])), "output/tables/q15e_yesno_two_by_two.csv")
D("nPredYes", fmt(sum(cm2[2, ])), "output/tables/q15e_yesno_two_by_two.csv"); D("nPredYesRight", fmt(cm2[2, 2]), "output/tables/q15e_yesno_two_by_two.csv")
for (i in 1:3) { r <- CP[i, ]; k <- c("One", "Two", "Three")[i]; s <- "output/tables/q16a_case_predictions.csv"
  D(paste0("case", k, "Lag"), fmt(r$unit_value_lag12, if (r$unit_value_lag12 == round(r$unit_value_lag12)) 0 else 2), s); D(paste0("case", k, "Num"), fmt(r$pred_unit_value_kg, 2), s); D(paste0("case", k, "Yes"), fmt(r$pred_probability_rise_5pct, 3), s)
  D(paste0("case", k, "Rows"), fmt(r$rows_used_for_country), s) }
need(grepl("OUTSIDE", CP$flag[3]), "case 3 is no longer flagged as outside the data")

# ---- tables of the models ---------------------------------------------------------------------------------------------
lab_term <- function(t) ifelse(t == "(Intercept)", "Intercept", ifelse(t == "unit_value_lag12", "Unit value a year earlier",
              ifelse(t == "garmentTrousers", "Trousers (vs T-shirts)", paste0(tc(sub("country_name", "", t)), " (vs China)"))))
terms <- c("(Intercept)", "unit_value_lag12", "garmentTrousers", paste0("country_name", panel[panel != "CHINA"]))
terms <- terms[terms %in% E1$term]
pcell <- function(E, t, d) { r <- E[E$term == t, ]; paste0(fmt(r$estimate, d), " (", fmt(r$std_error, d), ")") }
simple_tab("estimates", c("Term", "Rows", "Numeric model: estimate (std. error)", "Yes/no model: estimate (std. error)"),
  lapply(terms, function(t) c(esc(lab_term(t)), if (grepl("^country_name", t)) fmt(E1$rows_in_group[E1$term == t]) else "", pcell(E1, t, if (t == "unit_value_lag12") 5 else 2), pcell(E2, t, if (t == "unit_value_lag12") 7 else 4))), "lrrr")
D("nPanelShown", length(terms) - 3, "output/tables/country_selection.csv (panel countries other than China)")
simple_tab("fit", c("Measure", "Numeric model", "Yes/no model"),
  list(c("Rows used", fmt(sv(S1, "rows_used")), fmt(sv(S2, "rows_used"))), c("Rows left out (no value a year earlier)", fmt(sv(S1, "rows_left_out")), fmt(sv(S2, "rows_left_out"))),
       c("Estimates", fmt(sv(S1, "estimates")), fmt(sv(S2, "estimates"))), c("R-squared", fmt(sv(S1, "r_squared"), 4), fmt(sv(S2, "r_squared"), 4)),
       c("Adjusted R-squared", fmt(sv(S1, "adjusted_r_squared"), 4), fmt(sv(S2, "adjusted_r_squared"), 4)),
       c("Root mean squared error", fmt(sv(S1, "rmse_target_units"), 2), "not used"),
       c("Share classified correctly at the cutoff", "not used", paste0(fmt(100 * sv(S2, "correct_share_model"), 2), "\\%"))), "lrr")
simple_tab("twobytwo", c("", "Actual no", "Actual yes", "Total"),
  lapply(1:3, function(i) c(esc(X[[1]][i]), fmt(X[[2]][i]), fmt(X[[3]][i]), fmt(X[[4]][i]))), "lrrr")
simple_tab("cases", c("Case", "Country", "Garment", "Value a year earlier", "Predicted unit value", "Probability of a rise", "In range?"),
  lapply(1:3, function(i) c(esc(CP$case[i]), esc(tc(CP$country_name[i])), esc(CP$garment[i]), fmt(CP$unit_value_lag12[i], if (CP$unit_value_lag12[i] == round(CP$unit_value_lag12[i])) 0 else 2), fmt(CP$pred_unit_value_kg[i], 2),
                            fmt(CP$pred_probability_rise_5pct[i], 3), if (grepl("^OUTSIDE", CP$flag[i])) "No" else "Yes")), "llrrrrl")

# ---- key variables (Section 2) and the two appendices -----------------------------------------------------------------
CB <- md_table("documentation/codebook.md", "^\\| Name \\| Label"); WL <- md_table("documentation/wrangling_log.md", "^## Steps from `scripts/07_clean_plan.R`")
need(nrow(CB) == ncol(A), "codebook does not list every column of the processed file")
need(identical(gsub("`", "", CB$Name), names(A)), "codebook names differ from the processed file's columns")
key <- c("country_name", "garment", "month", "unit_value_kg", "weight_kg", "freight_per_kg", "duty_rate", "unit_value_lag12", "rise_5pct")
K <- CB[gsub("`", "", CB$Name) %in% key, ]; K <- K[match(key, gsub("`", "", K$Name)), ]
write_tab("keyvars", c("\\begin{tabular}{p{0.17\\textwidth}p{0.48\\textwidth}p{0.25\\textwidth}}", "\\toprule", "Variable & Meaning & Units \\\\", "\\midrule",
  vapply(seq_len(nrow(K)), function(i) paste0(md(K$Name[i]), " & ", md(K$Label[i]), " & ", md(K$Units[i]), " \\\\"), ""), "\\bottomrule", "\\end{tabular}"))
sel <- c("Name", "Label", "Type", "Units", "Allowed values or range", "Share missing", "Transformation")
write_tab("codebook", c("{\\footnotesize", "\\begin{longtable}{p{0.09\\linewidth}p{0.19\\linewidth}p{0.05\\linewidth}p{0.12\\linewidth}p{0.16\\linewidth}p{0.08\\linewidth}p{0.20\\linewidth}}",
  paste0(paste(sel, collapse = " & "), " \\\\"), "\\hline", "\\endhead",
  vapply(seq_len(nrow(CB)), function(i) paste0(paste(md(unlist(CB[i, sel])), collapse = " & "), " \\\\ \\hline"), ""), "\\end{longtable}", "}"))
# the wrangling log: the steps as written in the log, with each step's row counts checked against the saved table
rn <- function(x) as.numeric(gsub(",", "", x)); need(identical(rn(WL[["Rows before"]]), as.numeric(W$rows_before)) && identical(rn(WL[["Rows after"]]), as.numeric(W$rows_after)),
  "row counts in wrangling_log.md differ from output/tables/wrangling_steps_plan.csv")
wsel <- c("Step", "What was done", "Rows before", "Rows after", "Reason")
write_tab("wranglinglog", c("{\\footnotesize", "\\begin{longtable}{p{0.04\\linewidth}p{0.38\\linewidth}p{0.07\\linewidth}p{0.07\\linewidth}p{0.30\\linewidth}}",
  paste0(paste(wsel, collapse = " & "), " \\\\"), "\\hline", "\\endhead",
  vapply(seq_len(nrow(WL)), function(i) paste0(paste(md(unlist(WL[i, wsel])), collapse = " & "), " \\\\ \\hline"), ""), "\\end{longtable}", "}"))

# ---- figures ----------------------------------------------------------------------------------------------------------
figs <- c("fig04_unit_value_by_country", "fig09_garment_gap_by_country", "fig05_freight_vs_unit_value", "fig08_unit_value_by_country_year", "fig11_flagged_rows_effect",
          "fig12_correlation_heatmap", "fig14a_predicted_vs_actual", "fig14b_errors_vs_predicted", "fig15_predicted_probability_by_actual")
ok <- file.copy(file.path("output/figures", paste0(figs, ".pdf")), file.path(FIG, paste0(figs, ".pdf")), overwrite = TRUE)
need(all(ok), paste("could not copy:", paste(figs[!ok], collapse = ", ")))

# ---- write the number file --------------------------------------------------------------------------------------------
lines <- c("% Written by scripts/18_report_inputs.R. Do not edit by hand. Each number is read or computed from the file named in numbers_sources.csv.",
           vapply(names(macros), function(n) paste0("\\newcommand{\\", n, "}{", macros[[n]], "\\xspace}"), ""))
writeLines(lines, file.path(GEN, "numbers.tex"), useBytes = TRUE)
write.csv(data.frame(macro = names(macros), value = unlist(macros), source = unlist(srcs)), file.path(GEN, "numbers_sources.csv"), row.names = FALSE)
cat("Report inputs written to ", GEN, ": ", length(macros), " numbers, ", length(list.files(GEN, pattern = "^tab_")), " tables; ", length(figs), " figures copied to ", FIG, ".\n", sep = "")
