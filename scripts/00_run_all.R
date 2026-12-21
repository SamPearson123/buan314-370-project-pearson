# =====================================================================
# 00_run_all.R  (master script)
# Runs every numbered script in the scripts/ folder, in order, each one in its own fresh
# R process, and reports each step as it finishes. At the end it prints the total time and
# the list of files that were written or changed during the run.
#
# How to run (from the project folder; in RStudio, open the project first):
#     source("scripts/00_run_all.R")
# or, from a terminal in the project folder:
#     Rscript scripts/00_run_all.R
#
# Rules this script follows:
#   - Raw files are never overwritten. Scripts 01 and 05 pull data from the Census API and
#     refuse to replace a file that exists, so this script skips them when their raw file
#     is already in data/raw/. They need CENSUS_API_KEY (in your .Renviron) only when they run.
#   - Scripts run in name order (01, 02, ... 10, 11, 11a, 12, ... 16). A script that fails stops
#     the run, and the last lines of its output are shown.
#   - Scripts are found by name (two digits, optional letter, underscore). Add a numbered
#     script to scripts/ and it is run; nothing is listed here by hand except the skip rules.
#   - Nothing is installed. If a package is missing, the script stops and says which.
# =====================================================================

# ---- Skip rules (raw files are never overwritten) -------------------------------------------
SKIP_IF_PRESENT <- c("01_pull_census.R" = "data/raw/census_imports_hs_raw.csv",
                     "05_last_update.R" = "data/raw/census_last_update_raw.csv")
OPTIONAL_PACKAGES <- "digest"      # used by 04_provenance.R for a checksum if installed; the script runs without it

# ---- Where am I? --------------------------------------------------------------------------------
if (!file.exists("README.md") || !dir.exists("scripts")) {
  stop("Working directory is not the project folder. In RStudio, open the project, ",
       "or use Session > Set Working Directory > To Project Directory.")
}
all_scripts <- sort(list.files("scripts", pattern = "^[0-9]{2}[a-z]?_.*\\.R$"), method = "radix")
steps <- setdiff(all_scripts, "00_run_all.R")
n <- length(steps)
if (n == 0) stop("No numbered scripts found in scripts/.")

cat("==============================================================\n")
cat("Master script: ", n, " numbered scripts\n", sep = "")
cat("R: ", R.version.string, " | started ", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n", sep = "")
cat("Project folder: ", normalizePath(".", winslash = "/"), "\n", sep = "")
cat("==============================================================\n")

# ---- Pre-flight: packages and the API key --------------------------------------------------------
pkgs <- unique(unlist(lapply(file.path("scripts", steps), function(f) {
  txt <- readLines(f, warn = FALSE)
  txt <- txt[!grepl("^\\s*#", txt)]
  m <- regmatches(txt, regexpr("(library|require)\\(([A-Za-z0-9.]+)\\)", txt))
  sub("^(library|require)\\(([A-Za-z0-9.]+)\\)$", "\\2", m)
})))
pkgs <- sort(unique(c(pkgs)))
missing_pkgs <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing_pkgs) > 0) {
  stop("These packages are used by the scripts but are not installed: ", paste(missing_pkgs, collapse = ", "), ".\n",
       "Install them once, then run this script again:\n",
       "  install.packages(c(", paste0("\"", missing_pkgs, "\"", collapse = ", "), "))")
}
cat("Packages needed (all installed): ", paste(pkgs, collapse = ", "), "\n", sep = "")
for (p in OPTIONAL_PACKAGES) {
  if (!requireNamespace(p, quietly = TRUE))
    cat("Optional package not installed: ", p, " (04_provenance.R will say 'not computed' for the checksum it provides)\n", sep = "")
}

will_skip <- vapply(steps, function(s) s %in% names(SKIP_IF_PRESENT) && file.exists(SKIP_IF_PRESENT[[s]]), logical(1))
pull_steps <- steps[steps %in% names(SKIP_IF_PRESENT) & !will_skip]
if (length(pull_steps) > 0 && nchar(Sys.getenv("CENSUS_API_KEY")) != 40) {
  stop("The data pull(s) ", paste(pull_steps, collapse = ", "), " will run, and they need a free Census API key.\n",
       "Get one at https://api.census.gov/data/key_signup.html, then in the Console run  file.edit(\"~/.Renviron\"),\n",
       "add the line  CENSUS_API_KEY=your_40_character_key  save, and restart R (Session > Restart R).\n",
       "The key stays on your computer; it is never written to a project file.")
}

# ---- Snapshot of the project files before the run -----------------------------------------------------
snapshot <- function() {
  f <- list.files(".", recursive = TRUE, include.dirs = FALSE)          # hidden folders such as .git are not listed
  f <- f[!grepl("^(scratch|renv)/|\\.Rproj$|\\.Rhistory$", f)]
  info <- file.info(f)
  data.frame(file = f, mtime = as.numeric(info$mtime), size = info$size, stringsAsFactors = FALSE)
}
before <- snapshot()

# ---- Run the steps -------------------------------------------------------------------------------------------------
# Each script runs in a separate, fresh R process (a "clean session"). The folder that holds Rscript is put
# at the front of PATH for this run only, so the command is simply "Rscript" and needs no quoting
# (folder names with spaces, such as an OneDrive path, break quoted commands on Windows).
Sys.setenv(PATH = paste(normalizePath(R.home("bin")), Sys.getenv("PATH"), sep = .Platform$path.sep))
can_launch <- tryCatch(identical(trimws(paste(suppressWarnings(system2("Rscript", c("-e", "\"cat('ok')\""), stdout = TRUE, stderr = TRUE)), collapse = "")), "ok"),
                       error = function(e) FALSE)
if (!can_launch) {
  cat("Note: separate R processes could not be started here, so each script runs in a fresh environment\n",
      "inside this R session instead (same results; packages stay loaded between steps).\n", sep = "")
}

run_script <- function(s, log_file) {                      # returns TRUE if the script finished without an error
  path <- file.path("scripts", s)
  if (can_launch) {
    code <- suppressWarnings(system2("Rscript", path, stdout = log_file, stderr = log_file))
    return(identical(as.integer(code), 0L))
  }
  zz <- file(log_file, open = "wt")
  sink(zz); sink(zz, type = "message")
  ok <- tryCatch({ source(path, local = new.env(), echo = FALSE); TRUE },
                 error = function(e) { cat("Error:", conditionMessage(e), "\n"); FALSE },
                 finally = { sink(type = "message"); sink(); close(zz) })
  ok
}

results <- data.frame(step = seq_len(n), script = steps, status = "", seconds = NA_real_, stringsAsFactors = FALSE)
t_start <- proc.time()[["elapsed"]]

for (i in seq_len(n)) {
  s <- steps[i]
  cat(sprintf("[%2d/%d] %-26s ", i, n, s)); flush.console()
  if (will_skip[i]) {
    cat("skipped (", SKIP_IF_PRESENT[[s]], " is already present; raw files are never overwritten)\n", sep = "")
    results$status[i] <- "skipped"; next
  }
  log_file <- tempfile(fileext = ".log")
  t0 <- proc.time()[["elapsed"]]
  ok <- run_script(s, log_file)
  secs <- proc.time()[["elapsed"]] - t0
  results$seconds[i] <- secs
  if (!ok) {
    results$status[i] <- "FAILED"
    cat("FAILED after ", sprintf("%.1f", secs), " s\n", sep = "")
    out <- if (file.exists(log_file)) readLines(log_file, warn = FALSE) else character(0)
    cat("\n--- last lines of the output of ", s, " ---\n", sep = "")
    if (length(out) == 0) cat("(no output: the script could not be started. Command tried: Rscript scripts/", s, ")\n", sep = "")
    cat(tail(out, 30), sep = "\n")
    cat("--- end ---\n")
    stop("Step ", i, " of ", n, " (", s, ") failed. The run was stopped; later scripts were not run.")
  }
  results$status[i] <- "done"
  cat("done in ", sprintf("%.1f", secs), " s\n", sep = "")
}

# ---- Report ------------------------------------------------------------------------------------------------------------
total <- proc.time()[["elapsed"]] - t_start
fmt_time <- function(x) if (x >= 60) sprintf("%d min %04.1f s", floor(x / 60), x %% 60) else sprintf("%.1f s", x)
after <- snapshot()
m <- merge(after, before, by = "file", all.x = TRUE, suffixes = c("", "_before"))
written <- m[is.na(m$mtime_before) | m$mtime != m$mtime_before | m$size != m$size_before, ]
written <- written[order(written$file), ]

cat("\n==============================================================\n")
cat("Finished: ", sum(results$status == "done"), " scripts run, ", sum(results$status == "skipped"), " skipped, 0 failed.\n", sep = "")
cat("Total time: ", fmt_time(total), "\n", sep = "")
cat("\nTime per step:\n")
print(transform(results, seconds = round(seconds, 1)), row.names = FALSE)
cat("\nFiles written or changed during this run: ", nrow(written), "\n", sep = "")
if (nrow(written) > 0) cat(paste0("  ", written$file, "  (", formatC(written$size, big.mark = ",", format = "d"), " bytes)"), sep = "\n")
cat("\n")
