# =====================================================================
# 17_record_versions.R
# Records the version of R and of every package the scripts load, so that a reader can reinstall
# the same versions. Package updates can change results.
#   - Scans every script in scripts/ (by reading its code, not its comments or text strings) for
#     library(), require(), requireNamespace() and pkg:: calls. Packages that come with R itself
#     (tools, utils and so on) are covered by the R version and are listed separately.
#   - Looks up the installed version of each package.
#   - Writes documentation/software_versions.txt (plain text, with the restore code) and
#     documentation/software_versions.csv (package, version, whether it is required).
#   - Ends by listing any package the scripts load that is missing from the record. The list should be empty.
# Reads only the scripts. Changes no data. Run from the project folder.
# =====================================================================

if (!file.exists("README.md") || !dir.exists("scripts")) stop("Working directory is not the project folder.")
out_txt <- "documentation/software_versions.txt"
out_csv <- "documentation/software_versions.csv"
dir.create("documentation", showWarnings = FALSE)

# ---- Find the packages each script uses (from the code itself) -----------------------------------------------
LOAD_FUNS <- c("library", "require")                 # these load a package (name written as a word or in quotes)
CHECK_FUNS <- c("requireNamespace", "loadNamespace")  # these only test for a package (name must be in quotes)
find_pkgs <- function(file) {
  exprs <- parse(file, keep.source = FALSE)
  lib <- character(0); ns <- character(0); chk <- character(0)
  walk <- function(e) {
    if (is.call(e)) {
      f <- e[[1]]
      if (is.name(f) && as.character(f) %in% c("::", ":::")) {
        ns <<- c(ns, as.character(e[[2]]))
      } else if (is.name(f) && as.character(f) %in% LOAD_FUNS && length(e) >= 2) {
        a <- e[[2]]
        nm <- if (is.character(a)) a else if (is.name(a)) as.character(a) else NA_character_
        if (!is.na(nm)) lib <<- c(lib, nm)
      } else if (is.name(f) && as.character(f) %in% CHECK_FUNS && length(e) >= 2 && is.character(e[[2]])) {
        chk <<- c(chk, e[[2]])
      }
      for (i in seq_along(e)) if (!identical(e[[i]], quote(expr = ))) walk(e[[i]])     # empty arguments are skipped
    } else if (is.expression(e) || is.pairlist(e)) {
      for (i in seq_along(e)) if (!identical(e[[i]], quote(expr = ))) walk(e[[i]])
    }
    invisible(NULL)
  }
  for (ex in exprs) walk(ex)
  data.frame(package = unique(c(lib, ns, chk)), stringsAsFactors = FALSE) |>
    transform(loaded = package %in% lib, tested = package %in% chk)
}

scripts <- sort(list.files("scripts", pattern = "\\.R$"), method = "radix")
uses <- do.call(rbind, lapply(scripts, function(s) {
  r <- find_pkgs(file.path("scripts", s))
  if (nrow(r) == 0) return(NULL)
  cbind(script = s, r, stringsAsFactors = FALSE)
}))
base_pkgs <- rownames(installed.packages(priority = "base"))
base_used <- sort(intersect(unique(uses$package), base_pkgs))
uses <- uses[!uses$package %in% base_pkgs, ]
pk <- sort(unique(uses$package))
cat("Scripts scanned:", length(scripts), "| packages found (not counting those that come with R):", length(pk), "\n")

# ---- Versions ---------------------------------------------------------------------------------------------------------------
installed <- rownames(installed.packages())
info <- do.call(rbind, lapply(pk, function(p) {
  u <- uses[uses$package == p, ]
  ver <- if (p %in% installed) as.character(packageVersion(p)) else NA_character_
  repo <- if (p %in% installed) { r <- packageDescription(p)$Repository; if (is.null(r)) "unknown" else r } else NA_character_
  data.frame(package = p, version = ver, source = repo, required = if (any(u$tested) && !any(u$loaded)) "optional" else "required",
             used_by = paste(sort(unique(u$script)), collapse = ", "), stringsAsFactors = FALSE)
}))
not_installed <- info$package[is.na(info$version)]
if (length(not_installed) > 0)
  cat("WARNING: used by the scripts but not installed here (no version can be recorded):", paste(not_installed, collapse = ", "), "\n")

# ---- Write the record --------------------------------------------------------------------------------------------------------
rver <- R.version.string
os   <- tryCatch(utils::sessionInfo()$running, error = function(e) NA_character_)
fmt_row <- function(i) sprintf("%-12s %-10s %-10s %-9s %s", info$package[i], ifelse(is.na(info$version[i]), "NOT INSTALLED", info$version[i]),
                               ifelse(is.na(info$source[i]), "", info$source[i]), info$required[i], info$used_by[i])
txt <- c(
  "SOFTWARE VERSIONS USED BY THIS PROJECT",
  "Written by scripts/17_record_versions.R when the master script is run.",
  "",
  paste0("R: ", rver),
  paste0("Platform: ", R.version$platform),
  if (!is.na(os)) paste0("Operating system: ", os),
  paste0("Packages that come with R and are covered by the R version above: ", paste(base_used, collapse = ", ")),
  "",
  "Packages loaded by the scripts:",
  sprintf("%-12s %-10s %-10s %-9s %s", "package", "version", "source", "needed", "used by"),
  vapply(seq_len(nrow(info)), fmt_row, character(1)),
  "('optional' means a script uses the package only if it is installed.)",
  "",
  "How to restore these versions:",
  "Install the R version named above, then run the restore code below, which installs each listed package at its recorded version with remotes::install_version().",
  "The packages these depend on are installed at the newest versions that fit, unless you also pin them (the renv package can do that).",
  "",
  "Restore code (run in the R Console from the project folder):",
  "  install.packages(\"remotes\")",
  "  v <- read.csv(\"documentation/software_versions.csv\")",
  "  for (i in seq_len(nrow(v))) remotes::install_version(v$package[i], version = v$version[i])")
writeLines(txt[!vapply(txt, is.null, logical(1))], out_txt)
write.csv(info[, c("package", "version", "required")], out_csv, row.names = FALSE, na = "")

# ---- Check: packages loaded by the scripts but missing from the record ------------------------------------------------------
recorded <- read.csv(out_csv, stringsAsFactors = FALSE)$package
missing_from_record <- setdiff(unique(uses$package), recorded)
cat("\n=== Record saved ===\n", out_txt, "\n", out_csv, "\n\n", sep = "")
cat(readLines(out_txt), sep = "\n")
cat("\n=== Check ===\n")
cat("Packages the scripts load that are missing from the record: ",
    if (length(missing_from_record) == 0) "none" else paste(missing_from_record, collapse = ", "), "\n", sep = "")
cat("Packages in the record without a version (not installed): ",
    if (length(not_installed) == 0) "none" else paste(not_installed, collapse = ", "), "\n", sep = "")
