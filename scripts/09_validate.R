# =====================================================================
# 09_validate.R
# Checks the processed file against the codebook and the wrangling log.
#   - Only checks. Changes nothing and saves nothing.
#   - Runs every test, prints the list with PASS or FAIL beside each one,
#     then stops with a clear message if any test failed.
#   - If a test fails, the test is NOT to be changed to make it pass.
#     Report the failure and decide what to do about the data.
# =====================================================================

# install.packages("readr")   # run once if needed
library(readr)

proc_file     <- "data/processed/apparel_imports_analysis.csv"
raw_file      <- "data/raw/census_imports_hs_raw.csv"
steps_file    <- "output/tables/wrangling_steps_plan.csv"
codebook_file <- "documentation/codebook.md"
wrangle_file  <- "documentation/wrangling_log.md"
N_EXPECTED    <- 16656      # rows the processed file should have

for (f in c(proc_file, raw_file, steps_file, codebook_file, wrangle_file)) {
  if (!file.exists(f)) stop("File not found: ", f)
}
fmt <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)

d <- read_csv(proc_file, show_col_types = FALSE,
              col_types = cols(country_code = col_character(), country_name = col_character(),
                               hs_code = col_character(), garment = col_character(),
                               month = col_date(), year = col_integer(),
                               month_of_year = col_integer(), rise_5pct = col_integer(),
                               charges_exceed_value = col_integer(),
                               extreme_unit_value = col_integer(), .default = col_double()))

results <- data.frame(test = character(), result = character(), detail = character(),
                      stringsAsFactors = FALSE)
run_test <- function(name, expr) {
  out <- tryCatch(expr, error = function(e) list(ok = FALSE, detail = paste("test could not run:", conditionMessage(e))))
  results[nrow(results) + 1, ] <<- list(name, if (isTRUE(out$ok)) "PASS" else "FAIL", out$detail)
}

# ---- 1. Identifier is unique ----------------------------------------
run_test("Identifier (country_code + hs_code + month) is unique", {
  key <- paste(d$country_code, d$hs_code, as.character(d$month), sep = "|")
  n_dup <- sum(duplicated(key) | duplicated(key, fromLast = TRUE))
  list(ok = n_dup == 0, detail = paste(fmt(n_dup), "rows share an identifier"))
})

# ---- 2. Row count ---------------------------------------------------
run_test(paste0("Row count equals ", fmt(N_EXPECTED)), {
  list(ok = nrow(d) == N_EXPECTED, detail = paste("file has", fmt(nrow(d)), "rows"))
})

# ---- 3. Every variable inside its codebook range or value set -------
# The "expected" text must be identical to the Expected text in the codebook (tested below).
nonneg_txt <- "0 or more (project expectation; the dictionary gives no range)"
rules <- list(
  country_code         = list("4 digits, first digit 1 to 7", function(x) grepl("^[1-7][0-9]{3}$", x)),
  country_name         = list("any non-blank text", function(x) nzchar(trimws(x))),
  hs_code              = list("610910 or 620342", function(x) x %in% c("610910", "620342")),
  garment              = list("T-shirts or Trousers", function(x) x %in% c("T-shirts", "Trousers")),
  month                = list("first day of a month from 2018-01 to 2026-09",
                              function(x) x >= as.Date("2018-01-01") & x <= as.Date("2026-09-01") & format(x, "%d") == "01"),
  year                 = list("2018 to 2026", function(x) x >= 2018 & x <= 2026),
  month_of_year        = list("1 to 12", function(x) x >= 1 & x <= 12),
  import_value         = list(nonneg_txt, function(x) x >= 0),
  quantity_1           = list("every value missing (project expectation)", function(x) rep(FALSE, length(x))),
  charges              = list(nonneg_txt, function(x) x >= 0),
  cif_value            = list(nonneg_txt, function(x) x >= 0),
  calculated_duty      = list(nonneg_txt, function(x) x >= 0),
  dutiable_value       = list(nonneg_txt, function(x) x >= 0),
  air_weight_kg        = list(nonneg_txt, function(x) x >= 0),
  vessel_weight_kg     = list(nonneg_txt, function(x) x >= 0),
  weight_kg            = list("above 0", function(x) x > 0),
  unit_value_kg        = list("above 0", function(x) x > 0),
  freight_per_kg       = list("0 or more", function(x) x >= 0),
  landed_cost_kg       = list("above 0", function(x) x > 0),
  duty_rate            = list("0 or more", function(x) x >= 0),
  unit_value_lag12     = list("above 0", function(x) x > 0),
  yoy_change           = list("above -1", function(x) x > -1),
  rise_5pct            = list("0 or 1 (1 = yes, 0 = no)", function(x) x %in% c(0L, 1L)),
  charges_exceed_value = list("0 or 1 (1 = yes, 0 = no)", function(x) x %in% c(0L, 1L)),
  extreme_unit_value   = list("0 or 1 (1 = yes, 0 = no)", function(x) x %in% c(0L, 1L)))

run_test("Every column in the file has a test, and every test has a column", {
  ok <- setequal(names(d), names(rules))
  list(ok = ok, detail = if (ok) paste(ncol(d), "columns") else
    paste("no test for:", paste(setdiff(names(d), names(rules)), collapse = ", "),
          "| no column for:", paste(setdiff(names(rules), names(d)), collapse = ", ")))
})

for (nm in names(rules)) {
  local({
    nm <- nm
    run_test(paste0("Range: ", nm, " (", rules[[nm]][[1]], ")"), {
      x <- d[[nm]]; nn <- x[!is.na(x)]
      bad <- sum(!rules[[nm]][[2]](nn))
      list(ok = bad == 0, detail = paste(fmt(bad), "of", fmt(length(nn)), "non-missing values outside"))
    })
  })
}

# ---- 4. The tests use the codebook's own wording --------------------
run_test("Each range above matches the Expected text in documentation/codebook.md", {
  cb <- readLines(codebook_file, warn = FALSE)
  mismatched <- character()
  for (nm in names(rules)) {
    line <- cb[grepl(paste0("^\\| `", nm, "` \\|"), cb)]
    if (length(line) != 1 || !grepl(paste0("Expected: ", rules[[nm]][[1]], "."), line, fixed = TRUE))
      mismatched <- c(mismatched, nm)
  }
  list(ok = length(mismatched) == 0,
       detail = if (length(mismatched)) paste("differ or missing:", paste(mismatched, collapse = ", ")) else
         paste(length(rules), "variables match"))
})

# ---- 5. Row accounting from the wrangling log adds up ---------------
steps <- read_csv(steps_file, show_col_types = FALSE)
raw_n <- nrow(read_csv(raw_file, col_types = cols(.default = col_character()),
                       na = character(), show_col_types = FALSE))
removed <- sum(steps$rows_removed)

run_test("Raw rows - rows removed in all steps = rows in the processed file", {
  list(ok = raw_n - removed == nrow(d),
       detail = paste0(fmt(raw_n), " - ", fmt(removed), " = ", fmt(raw_n - removed), "; file has ", fmt(nrow(d))))
})
run_test("Each step's rows after = the next step's rows before", {
  ok <- all(steps$rows_after[-nrow(steps)] == steps$rows_before[-1])
  list(ok = ok, detail = paste(nrow(steps), "steps in", steps_file))
})
run_test("First step starts at the raw row count and last step ends at the file's row count", {
  ok <- steps$rows_before[1] == raw_n && steps$rows_after[nrow(steps)] == nrow(d)
  list(ok = ok, detail = paste0("first step starts at ", fmt(steps$rows_before[1]), " (raw file ", fmt(raw_n),
                                "); last step ends at ", fmt(steps$rows_after[nrow(steps)])))
})
run_test("The accounting line in documentation/wrangling_log.md states the same numbers", {
  r1 <- steps$rows_removed[steps$step == 1]; r2 <- steps$rows_removed[steps$step == 2]
  line <- paste0("Accounting: ", fmt(raw_n), " raw rows - ", fmt(r1), " (groupings) - ", fmt(r2),
                 " (zero weight) = ", fmt(nrow(d)), " rows")
  ok <- any(grepl(line, readLines(wrangle_file, warn = FALSE), fixed = TRUE))
  list(ok = ok, detail = paste0("looked for: \"", line, "\""))
})

# ---- Report ---------------------------------------------------------
options(width = 250)
cat("\n=== VALIDATION RESULTS ===\n")
print(results, right = FALSE, row.names = FALSE)
n_fail <- sum(results$result == "FAIL")
cat("\nTests run:", nrow(results), "| passed:", sum(results$result == "PASS"), "| failed:", n_fail, "\n")
if (n_fail > 0) {
  stop("VALIDATION FAILED. ", n_fail, " test(s) did not pass:\n  ",
       paste(results$test[results$result == "FAIL"], collapse = "\n  "),
       "\nNothing was changed. Do not edit the tests to make them pass. ",
       "Tell the analyst's assistant which tests failed.", call. = FALSE)
}
cat("All tests passed. Nothing was changed.\n")
