# scripts/12_figures.R
# Purpose: the report figures, one section per figure, saved as PNG and PDF in output/figures.
# Every figure is drawn from the processed data only, loads the project style, and prints
# the summary table behind it plus a list of what is mapped to each part of the picture.
# Reads data/processed/apparel_imports_analysis.csv and documentation/codebook.md.
# Changes no data. Run from the project folder.

library(readr)
library(dplyr)

source("scripts/11_figure_style.R")

proc_file     <- "data/processed/apparel_imports_analysis.csv"
codebook_file <- "documentation/codebook.md"
fig_dir       <- "output/figures"
MIN_ROWS      <- 30          # countries with fewer rows in the file are left out (decision of 2026-12-20)

for (f in c(proc_file, codebook_file)) if (!file.exists(f)) stop("File not found: ", f)

# ---- Processed data (same column types as 09_validate.R and 10_explore.R) -------------
d <- read_csv(proc_file, show_col_types = FALSE,
              col_types = cols(country_code = col_character(), country_name = col_character(),
                               hs_code = col_character(), garment = col_character(),
                               month = col_date(), year = col_integer(),
                               month_of_year = col_integer(), rise_5pct = col_integer(),
                               charges_exceed_value = col_integer(),
                               extreme_unit_value = col_integer(), .default = col_double()))
if (nrow(d) != 16656) stop("Expected 16,656 rows, found ", nrow(d), ". Run 07_clean_plan.R and 09_validate.R first.")

# ---- Variable labels from the codebook (same method as 10_explore.R) ------------------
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

# Small helper: names in the data are capitals ("DOMINICAN REPUBLIC"); figures show "Dominican Republic".
nice_name <- function(x) tools::toTitleCase(tolower(x))

# A country label that does not collide with its neighbors: spread the y positions so
# neighboring labels are at least `gap` apart, keeping them as close to their dots as possible.
spread_labels <- function(y, gap, lo, hi) {
  o <- order(y); ys <- y[o]
  # first push labels up so no two are closer than `gap`, then, if the top one went past
  # the top of the plot, pull the crowded ones back down; labels far from any crowd stay put
  for (i in seq_along(ys)[-1]) ys[i] <- max(ys[i], ys[i - 1] + gap)
  ys[length(ys)] <- min(ys[length(ys)], hi)
  for (i in rev(seq_along(ys))[-1]) ys[i] <- min(ys[i], ys[i + 1] - gap)
  out <- numeric(length(ys)); out[o] <- ys
  pmax(out, lo)
}

# =====================================================================================
# Figure 4 (sub-question 4): how does unit value differ across supplier countries?
# =====================================================================================
rows_per_country <- d |> count(country_name, name = "rows_in_file")
keep_countries   <- rows_per_country$country_name[rows_per_country$rows_in_file >= MIN_ROWS]
if (length(keep_countries) != 99) stop("Expected 99 countries with ", MIN_ROWS, " or more rows, found ", length(keep_countries))

tab4 <- d |>
  filter(country_name %in% keep_countries, !is.na(unit_value_kg)) |>
  group_by(country_name) |>
  summarise(rows = n(),
            p25    = quantile(unit_value_kg, 0.25, names = FALSE),
            median = median(unit_value_kg),
            p75    = quantile(unit_value_kg, 0.75, names = FALSE),
            .groups = "drop") |>
  arrange(median) |>
  mutate(rank = row_number(),
         panel = country_name %in% setdiff(fig_levels("country"), c("PANEL", "OTHER")),
         color = fig_color("country", ifelse(panel, "PANEL", "OTHER")))

# the title is the student's finding sentence; stop if the numbers in it stop matching the data
low <- tab4[1, ]; high <- tab4[nrow(tab4), ]
stopifnot(low$country_name == "SENEGAL", round(low$median, 1) == 4.3,
          high$country_name == "CANADA", round(high$median, 0) == 3184, nrow(tab4) == 99)
title4 <- "Median unit value runs from 4.3 per kg in Senegal to 3,184 in Canada across the 99 countries with 30 or more rows."

cat("\n=== Figure 4: summary table behind the figure (sorted from lowest to highest median) ===\n")
cat("Median and percentiles of", uv_label, "[unit_value_kg], by country; countries with", MIN_ROWS, "or more rows.\n")
print(as.data.frame(tab4 |> transmute(rank, country = country_name, rows,
                                      p25 = round(p25, 4), median = round(median, 4),
                                      p75 = round(p75, 4),
                                      panel_country = ifelse(panel, "YES", ""))),
      row.names = FALSE)
cat("Rows behind the figure:", format(sum(tab4$rows), big.mark = ","), "\n")

# which countries get a name on the figure: the 12 panel countries, the 5 lowest and the 5 highest
label_idx <- sort(unique(c(which(tab4$panel), 1:5, (nrow(tab4) - 4):nrow(tab4))))

draw_fig4 <- function() {
  n <- nrow(tab4)
  xlim <- c(min(tab4$p25) * 0.8, max(tab4$p75) * 1.3)
  xat  <- c(1, 3, 10, 30, 100, 300, 1000, 3000, 10000)
  xat  <- xat[xat >= xlim[1] & xat <= xlim[2]]
  fig_plot(xlim = xlim, ylim = c(0.5, n + 0.5),
           xlab = paste0(uv_label, ", log scale"),
           ylab = "Supplier country, from lowest to highest median (99 countries)",
           title = title4,
           caption = fig_source(sum(tab4$rows),
             note = "Dot = country median; bar = 25th to 75th percentile. Dark = the 12 panel countries. Medians pool T-shirts and trousers; see Figure 9 for the split by garment."),
           log = "x", xat = xat, xlabels = format(xat, big.mark = ",", trim = TRUE),
           yaxis = FALSE, ygrid = FALSE)
  # bars and dots: gray countries first so colored ones are drawn on top
  ord <- order(tab4$panel, tab4$rank)
  segments(tab4$p25[ord], tab4$rank[ord], tab4$p75[ord], tab4$rank[ord],
           col = tab4$color[ord], lwd = ifelse(tab4$panel[ord], 2.2, 1.6))
  points(tab4$median[ord], tab4$rank[ord], pch = 19, col = tab4$color[ord],
         cex = ifelse(tab4$panel[ord], 1, 0.8))
  # names: lower half on the right, upper half on the left, spread so they do not overlap
  usr <- par("usr"); y_per_in <- diff(usr[3:4]) / par("pin")[2]
  gap <- 0.135 * y_per_in
  lab <- tab4[label_idx, ]
  lab$lab_name <- nice_name(lab$country_name)
  lab$lab_name[lab$panel] <- fig_label("country", lab$country_name[lab$panel])
  right <- lab$rank <= n / 2
  for (side in c("right", "left")) {
    idx <- if (side == "right") which(right) else which(!right)
    if (length(idx) == 0) next
    yy <- spread_labels(lab$rank[idx], gap, 1, n)
    # on a log axis usr is already log10, so each label column sits a fixed distance from an edge
    x_col <- if (side == "right") 10^(usr[2] - 1.15) else 10^(usr[1] + 1.15)
    # the line from a dot to its name takes the dot's color (gray for the other countries)
    segments(lab$median[idx], lab$rank[idx], x_col, yy,
             col = ifelse(lab$panel[idx], lab$color[idx], "#9A9A9A"), lwd = 0.7)
    text(x_col, yy, lab$lab_name[idx], pos = if (side == "right") 4 else 2, offset = 0.25,
         cex = 0.78, col = fig_style$text, font = ifelse(lab$panel[idx] | lab$country_name[idx] %in% c("SENEGAL", "CANADA"), 2, 1))
  }
}

fig_save(file.path(fig_dir, "fig04_unit_value_by_country"), draw_fig4, height = 7)

cat("\nSaved: output/figures/fig04_unit_value_by_country.png and .pdf (6.5 inches wide)\n")
cat("\nWhat is mapped to what in figure 4\n")
cat("  Horizontal axis : median of", uv_label, "[unit_value_kg] per country (numeric, continuous, log scale)\n")
cat("                    with a bar from the 25th to the 75th percentile (numeric)\n")
cat("  Vertical axis   : country, in order of its median (categorical, ordered by the median)\n")
cat("  Color           : the 12 panel countries in one dark color, all others gray (categorical, 2 groups, unordered)\n")
cat("  Size            : slightly larger dots for the panel countries (same variable as color; no new variable)\n")
cat("  Bold names      : the 12 panel countries, and the two countries named in the title (Senegal and Canada)\n")
cat("  Shape / panel   : not used\n")
