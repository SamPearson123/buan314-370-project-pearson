# scripts/12_figures.R
# Purpose: the report figures, one section per figure (4, 5, 8, 9, 11, 12), saved as PNG and PDF in output/figures.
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
# Helpers shared by the figures below
# =====================================================================================

# Title (states the finding) and caption in the same places fig_plot() puts them, for figures
# that are not a single plot (the panel figure and the heat map). Inches from the figure edges.
fig_title_caption <- function(title, caption) {
  tl <- fig_wrap(title, 70); cl <- fig_wrap(caption, 112)
  H <- par("din")[2]
  par(fig = c(0, 1, 0, 1), new = TRUE, mai = c(0, 0, 0, 0))
  plot(NA, xlim = c(0, 1), ylim = c(0, 1), axes = FALSE, xlab = "", ylab = "", xaxs = "i", yaxs = "i")
  for (i in seq_along(tl))
    text(0.015, 1 - (0.32 + (i - 1) * 0.25) / H, tl[i], adj = c(0, 0.5), xpd = NA,
         font = 2, cex = 1.1, col = fig_style$text)
  for (i in seq_along(cl))
    text(0.015, (0.12 + (length(cl) - i) * 0.19) / H, cl[i], adj = c(0, 0.5), xpd = NA,
         cex = 0.7, col = fig_style$caption)
  c(title_in = 0.25 + 0.25 * length(tl) + 0.2, caption_in = 0.2 + 0.19 * length(cl) + 0.1)
}

# Height in inches that the title and caption need (same rules as above), to size the panels.
fig_text_heights <- function(title, caption) {
  c(title_in = 0.25 + 0.25 * length(fig_wrap(title, 70)) + 0.2,
    caption_in = 0.2 + 0.19 * length(fig_wrap(caption, 112)) + 0.1)
}

# A legend (colors taken from the palette) placed between the title and the plot.
# Use with fig_plot(..., top_extra = 0.25).
fig_legend_above <- function(variable, values = fig_levels(variable), kind = "point", ...) {
  usr <- par("usr")
  cols <- fig_color(variable, values); labs <- fig_label(variable, values)
  # everything is placed in inches, so it works on linear and log axes alike
  # (on a log axis, grconvert works in data values, so the log10 limits are turned back first)
  x_left <- if (par("xlog")) 10^usr[1] else usr[1]
  y_top  <- if (par("ylog")) 10^usr[4] else usr[4]
  x_in <- grconvertX(x_left, "user", "inches")
  y_in <- grconvertY(y_top, "user", "inches") + 0.14
  to_x <- function(v) grconvertX(v, "inches", "user")
  to_y <- function(v) grconvertY(v, "inches", "user")
  for (i in seq_along(labs)) {
    if (kind == "line") segments(to_x(x_in), to_y(y_in), to_x(x_in + 0.25), to_y(y_in), col = cols[i], lwd = 3, xpd = NA)
    else points(to_x(x_in + 0.06), to_y(y_in), pch = 19, col = cols[i], cex = 1, xpd = NA)
    off <- if (kind == "line") 0.32 else 0.17
    text(to_x(x_in + off), to_y(y_in), labs[i], adj = c(0, 0.5), cex = 0.8, col = fig_style$text, xpd = NA)
    x_in <- x_in + off + strwidth(labs[i], units = "inches", cex = 0.8) + 0.3
  }
  invisible(NULL)
}

# Names written just left of their dots (right-aligned), with a thin white outline so they
# stay readable over gridlines. Names whose rows are crowded are moved apart vertically and
# joined to their dot by a short line. `rank_y` = row of the dot, `x_dot` = leftmost dot of the row.
fig_name_column <- function(names, rank_y, x_dot, ymin, ymax, bold = rep(FALSE, length(names)),
                            line_col = "#9A9A9A", cex = 0.78) {
  usr <- par("usr"); y_per_in <- diff(usr[3:4]) / par("pin")[2]
  x_per_in <- diff(usr[1:2]) / par("pin")[1]               # log10 units per inch on a log axis
  yy <- spread_labels(rank_y, 0.135 * y_per_in, ymin, ymax)
  x_lab <- log10(x_dot) - 0.1
  moved <- abs(yy - rank_y) > 0.05 * y_per_in
  if (any(moved)) segments(10^(x_lab[moved] + 0.01), yy[moved], x_dot[moved], rank_y[moved], col = line_col, lwd = 0.7)
  fnt <- ifelse(bold, 2, 1)
  for (ox in c(-1, 0, 1)) for (oy in c(-1, 0, 1)) if (ox != 0 || oy != 0)
    text(10^(x_lab + ox * 0.012 * x_per_in), yy + oy * 0.012 * y_per_in, names, adj = c(1, 0.5),
         cex = cex, col = "white", font = fnt)
  text(10^x_lab, yy, names, adj = c(1, 0.5), cex = cex, col = fig_style$text, font = fnt)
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

# =====================================================================================
# Figure 5 (sub-question 5): does unit value move with freight per kg?
# =====================================================================================
cor_with_uv <- function(v) {
  ok <- !is.na(d$unit_value_kg) & !is.na(d[[v]])
  list(r = cor(d$unit_value_kg[ok], d[[v]][ok]), n = sum(ok))
}
c_freight <- cor_with_uv("freight_per_kg")
c_weight  <- cor_with_uv("weight_kg")
c_duty    <- cor_with_uv("duty_rate")
# the numbers in the title are the ones in "What I found" for question 5; stop if the data disagree
stopifnot(round(c_freight$r, 3) == 0.683, c_freight$n == 16656,
          round(c_weight$r, 3) == -0.022, round(c_duty$r, 3) == 0.003, c_duty$n == 15638)
title5 <- sprintf("Unit value per kg moves with freight per kg (r = %.3f) but barely with total weight (r = %.3f) or duty rate (r = %.3f).",
                  c_freight$r, c_weight$r, c_duty$r)

# a log axis cannot show a value of 0, so those rows are left out of the picture only
pool5   <- d |> filter(!is.na(freight_per_kg), !is.na(unit_value_kg), freight_per_kg > 0, unit_value_kg > 0)
n_zero5 <- sum(!is.na(d$freight_per_kg) & d$freight_per_kg <= 0)
N_SAMPLE <- 4000                                   # decision of 2026-12-21 (documentation/interactive_plan.md)
set.seed(314)                                      # the same 4,000 rows every run
tab5 <- pool5[sort(sample(nrow(pool5), N_SAMPLE)), ]
dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
write_csv(tab5 |> select(country_name, garment, month, freight_per_kg, unit_value_kg),
          "output/tables/fig05_sample_rows.csv")   # the HTML report draws exactly these rows

cat("\n=== Figure 5: numbers behind the figure ===\n")
print(data.frame(measure = c("freight_per_kg", "weight_kg", "duty_rate"),
                 correlation_with_unit_value_kg = round(c(c_freight$r, c_weight$r, c_duty$r), 3),
                 rows_used = c(c_freight$n, c_weight$n, c_duty$n)), row.names = FALSE)
cat("Rows with freight per kg above 0 and a unit value:", format(nrow(pool5), big.mark = ","),
    "| rows with freight per kg of 0 (not shown on a log axis):", n_zero5, "\n")
cat("Rows drawn (random sample, seed 314):", format(nrow(tab5), big.mark = ","), "\n")
print(as.data.frame(tab5 |> count(garment, name = "rows_drawn")), row.names = FALSE)
cat("Sample saved: output/tables/fig05_sample_rows.csv\n")

draw_fig5 <- function() {
  xlim <- range(tab5$freight_per_kg) * c(0.8, 1.25)
  ylim <- range(tab5$unit_value_kg) * c(0.8, 1.25)
  xat <- 10^(-2:4); xat <- xat[xat >= xlim[1] & xat <= xlim[2]]
  yat <- 10^(-1:6); yat <- yat[yat >= ylim[1] & yat <= ylim[2]]
  fig_plot(xlim = xlim, ylim = ylim,
           xlab = paste0(labels[["freight_per_kg"]], ", log scale"),
           ylab = paste0(uv_label, ", log scale"),
           title = title5,
           caption = fig_source(nrow(tab5), note = paste0(
             "Each dot is one row; a random sample of ", format(N_SAMPLE, big.mark = ","), " of the ",
             format(nrow(pool5), big.mark = ","), " rows with freight per kg above 0. Correlations use all rows with both values (",
             format(c_freight$n, big.mark = ","), " rows; ", format(c_duty$n, big.mark = ","), " for duty rate).")),
           log = "xy", xat = xat, xlabels = vapply(xat, format, character(1), big.mark = ",", scientific = FALSE),
           yat = yat, ylabels = vapply(yat, format, character(1), big.mark = ",", scientific = FALSE),
           top_extra = 0.25)
  points(tab5$freight_per_kg, tab5$unit_value_kg, pch = 19, cex = 0.4,
         col = adjustcolor(fig_color("garment", tab5$garment), alpha.f = 0.45))
  fig_legend_above("garment")
}
fig_save(file.path(fig_dir, "fig05_freight_vs_unit_value"), draw_fig5, height = 5.4)

cat("\nSaved: output/figures/fig05_freight_vs_unit_value.png and .pdf (6.5 inches wide)\n")
cat("\nWhat is mapped to what in figure 5\n")
cat("  Horizontal axis : freight_per_kg (numeric, continuous, log scale)\n")
cat("  Vertical axis   : unit_value_kg (numeric, continuous, log scale)\n")
cat("  Color           : garment (categorical, 2 groups, unordered; dots are partly see-through)\n")
cat("  Size / shape    : not used (every dot is the same)\n")
cat("  Panel           : not used (both garments are drawn on top of each other)\n")

# =====================================================================================
# Figure 8 (sub-question 8): how has unit value changed within each major supplier country?
# =====================================================================================
panel_countries <- setdiff(fig_levels("country"), c("PANEL", "OTHER"))   # 12, in order of total import value
tab8 <- d |>
  filter(country_name %in% panel_countries, !is.na(unit_value_kg)) |>
  group_by(country_name, year) |>
  summarise(rows = n(), median = median(unit_value_kg), .groups = "drop")
stopifnot(nrow(tab8) == 12 * 9, all(tab8$rows[tab8$year < 2026] == 24), all(tab8$rows[tab8$year == 2026] == 18))
m8 <- function(cn, yr) tab8$median[tab8$country_name == cn & tab8$year == yr]
stopifnot(round(m8("MEXICO", 2018), 3) == 72.810, round(m8("MEXICO", 2025), 3) == 235.529,
          round(m8("CHINA", 2018), 3) == 10.466, round(m8("CHINA", 2025), 3) == 6.634)
title8 <- sprintf("Mexico's median rises from %.1f per kg in 2018 to %.1f in 2025, while China's falls from %.1f to %.1f.",
                  m8("MEXICO", 2018), m8("MEXICO", 2025), m8("CHINA", 2018), m8("CHINA", 2025))
cap8 <- fig_source(sum(tab8$rows), note = paste0(
  "Each point is the median of 24 rows (18 in 2026, January to September), so every point rests on fewer than 30 rows. ",
  "Open circle = 2026, a partial year. Same vertical scale in every panel."))
ylab8 <- paste0("Median ", tolower(substr(uv_label, 1, 1)), substring(uv_label, 2), ", log scale")

cat("\n=== Figure 8: summary table behind the figure (median by country and year) ===\n")
w8 <- reshape(as.data.frame(tab8[, c("country_name", "year", "median")]), idvar = "country_name",
              timevar = "year", direction = "wide")
names(w8) <- sub("median\\.", "", names(w8))
w8 <- w8[match(panel_countries, w8$country_name), ]
w8[-1] <- lapply(w8[-1], round, 3)
print(w8, row.names = FALSE)
cat("Rows per country and year: 24 (18 in 2026). Rows behind the figure:", format(sum(tab8$rows), big.mark = ","), "\n")

draw_fig8 <- function() {
  W <- par("din")[1]; H <- par("din")[2]
  th <- fig_text_heights(title8, cap8)
  left <- 1.0; right <- 0.1; bottom <- th[["caption_in"]] + 0.5; top <- th[["title_in"]] + 0.05
  ncol_ <- 3; nrow_ <- 4
  pw <- (W - left - right) / ncol_; ph <- (H - top - bottom) / nrow_
  g <- 0.1; pad_left <- 0.42; bm <- 0.3; tm <- 0.24
  ylim <- range(tab8$median) * c(0.8, 1.25)
  yat <- c(3, 10, 30, 100, 300); yat <- yat[yat >= ylim[1] & yat <= ylim[2]]
  xlim <- c(2016.8, 2027.2); xat <- c(2018, 2022, 2026)
  for (k in seq_along(panel_countries)) {
    cn <- panel_countries[k]; r <- (k - 1) %/% ncol_; ci <- (k - 1) %% ncol_
    x0 <- left + ci * pw; y1 <- H - top - r * ph; y0 <- y1 - ph
    pl <- if (ci == 0) pad_left else g
    par(fig = c((x0 + g - pl) / W, (x0 + pw - g) / W, y0 / H, y1 / H),
        mai = c(bm, pl, tm, 0), new = (k > 1))
    plot(NA, xlim = xlim, ylim = ylim, log = "y", axes = FALSE, xlab = "", ylab = "", xaxs = "i", yaxs = "i")
    abline(h = yat, v = xat, col = fig_style$grid, lwd = 1)
    box(bty = "l", col = fig_style$axis, lwd = 1)
    axis(1, at = xat, lwd = 0, lwd.ticks = 1, col.ticks = fig_style$axis, cex.axis = 0.8, mgp = c(3, 0.45, 0))
    if (ci == 0) axis(2, at = yat, labels = format(yat, trim = TRUE), lwd = 0, lwd.ticks = 1,
                      col.ticks = fig_style$axis, cex.axis = 0.8, mgp = c(3, 0.6, 0))
    mtext(fig_label("country", cn), side = 3, line = 0.25, adj = 0, font = 2, cex = 0.9, col = fig_style$text)
    t <- tab8[tab8$country_name == cn, ]; t <- t[order(t$year), ]
    col <- fig_color("country", cn)
    lines(t$year, t$median, col = col, lwd = 2)
    full <- t$year < 2026
    points(t$year[full], t$median[full], pch = 19, col = col, cex = 0.7)
    points(t$year[!full], t$median[!full], pch = 21, col = col, bg = "white", cex = 0.8, lwd = 1.5)
  }
  fig_title_caption(title8, cap8)
  # outer axis labels, drawn on a full-page overlay in inches
  par(fig = c(0, 1, 0, 1), new = TRUE, mai = c(0, 0, 0, 0))
  plot(NA, xlim = c(0, W), ylim = c(0, H), axes = FALSE, xlab = "", ylab = "", xaxs = "i", yaxs = "i")
  text(left + (W - left - right) / 2, bottom - 0.4, "Calendar year (2026 is January to September)",
       cex = 0.85, col = fig_style$text, xpd = NA)
  yl <- fig_wrap(ylab8, 34)
  for (i in seq_along(yl))
    text(0.17 + (i - 1) * 0.17, bottom + (H - top - bottom) / 2, yl[i], srt = 90, cex = 0.85,
         col = fig_style$text, xpd = NA)
}
fig_save(file.path(fig_dir, "fig08_unit_value_by_country_year"), draw_fig8, height = 7.6)

cat("\nSaved: output/figures/fig08_unit_value_by_country_year.png and .pdf (6.5 inches wide)\n")
cat("\nWhat is mapped to what in figure 8\n")
cat("  Horizontal axis : calendar year, 2018 to 2026 (numeric, discrete steps, shared by all panels)\n")
cat("  Vertical axis   : median of", uv_label, "[unit_value_kg] (numeric, continuous, log scale, same in every panel)\n")
cat("  Panel           : country (categorical, the 12 panel countries, in order of total import value)\n")
cat("  Color           : country again, one fixed color each (same variable as the panel; no new variable)\n")
cat("  Shape           : filled dot = full year, open dot = 2026 (partial year)\n")
cat("  Size            : not used\n")

# =====================================================================================
# Figure 9 (sub-question 9): do the country differences look the same for T-shirts and trousers?
# =====================================================================================
tab9 <- d |>
  filter(country_name %in% keep_countries, !is.na(unit_value_kg)) |>
  group_by(country_name, garment) |>
  summarise(rows = n(), median = median(unit_value_kg), .groups = "drop")
w9 <- inner_join(filter(tab9, garment == "T-shirts"), filter(tab9, garment == "Trousers"),
                 by = "country_name", suffix = c("_ts", "_tr")) |>
  select(-garment_ts, -garment_tr)
n_left_out9 <- length(keep_countries) - sum(w9$rows_ts >= MIN_ROWS & w9$rows_tr >= MIN_ROWS)
w9 <- w9 |>
  filter(rows_ts >= MIN_ROWS, rows_tr >= MIN_ROWS) |>
  mutate(ratio = median_tr / median_ts) |>
  arrange(ratio) |>
  mutate(rank = row_number())
n9 <- nrow(w9); n_tr_higher <- sum(w9$ratio > 1); n_ts_higher <- sum(w9$ratio < 1)
g9 <- function(cn, col) w9[[col]][w9$country_name == cn]
stopifnot(n9 == 80, n_tr_higher == 61, n_ts_higher == 19,
          round(g9("MEXICO", "median_ts"), 3) == 157.486, round(g9("MEXICO", "median_tr"), 3) == 46.177,
          round(g9("FRANCE", "median_ts"), 3) == 122.195, round(g9("FRANCE", "median_tr"), 3) == 263.950)
title9 <- sprintf("Trousers have the higher median unit value in %d of the %d countries with 30 or more rows for both garments.",
                  n_tr_higher, n9)
cap9 <- fig_source(sum(w9$rows_ts + w9$rows_tr), note = sprintf(paste0(
  "Dot = median for that garment. Dashed line: below it T-shirts have the higher median (%d countries), above it trousers (%d). ",
  "%d of the %d countries are left out because one garment has fewer than 30 rows."),
  n_ts_higher, n_tr_higher, n_left_out9, length(keep_countries)))

cat("\n=== Figure 9: summary table behind the figure (median by country and garment, ordered by trousers / T-shirts) ===\n")
print(as.data.frame(w9 |> transmute(rank, country = country_name, rows_tshirts = rows_ts, median_tshirts = round(median_ts, 3),
                                    rows_trousers = rows_tr, median_trousers = round(median_tr, 3),
                                    trousers_over_tshirts = round(ratio, 3))), row.names = FALSE)
cat("Countries shown:", n9, "| T-shirts higher:", n_ts_higher, "| trousers higher:", n_tr_higher,
    "| of the", length(keep_countries), "countries,", n_left_out9, "left out (one garment under", MIN_ROWS, "rows)\n")
cat("Rows behind the figure:", format(sum(w9$rows_ts + w9$rows_tr), big.mark = ","), "\n")

names9 <- unique(c(intersect(panel_countries, w9$country_name), "FRANCE", "JAPAN"))
names9 <- names9[names9 %in% w9$country_name]
draw_fig9 <- function() {
  vals <- c(w9$median_ts, w9$median_tr)
  xlim <- c(min(vals) / 10^0.9, max(vals) * 1.3)
  xat <- c(3, 10, 30, 100, 300, 1000, 3000, 10000); xat <- xat[xat >= min(vals) * 0.9 & xat <= xlim[2]]
  fig_plot(xlim = xlim, ylim = c(0.5, n9 + 0.5),
           xlab = paste0("Median ", tolower(substr(uv_label, 1, 1)), substring(uv_label, 2), ", log scale"),
           ylab = "Supplier country, from T-shirts higher (bottom) to trousers higher (top)",
           title = title9, caption = cap9, log = "x", xat = xat,
           xlabels = format(xat, big.mark = ",", trim = TRUE), yaxis = FALSE, ygrid = FALSE, top_extra = 0.25)
  abline(h = n_ts_higher + 0.5, lty = 2, col = "#8C8C8C")
  segments(w9$median_ts, w9$rank, w9$median_tr, w9$rank, col = "#B3B3B3", lwd = 1.4)
  points(w9$median_ts, w9$rank, pch = 19, cex = 0.8, col = fig_color("garment", "T-shirts"))
  points(w9$median_tr, w9$rank, pch = 19, cex = 0.8, col = fig_color("garment", "Trousers"))
  sel <- w9[w9$country_name %in% names9, ]
  nm <- ifelse(sel$country_name %in% panel_countries, fig_label("country", sel$country_name), nice_name(sel$country_name))
  fig_name_column(nm, sel$rank, pmin(sel$median_ts, sel$median_tr), 1, n9,
                  bold = sel$country_name %in% panel_countries)
  fig_legend_above("garment")
}
fig_save(file.path(fig_dir, "fig09_garment_gap_by_country"), draw_fig9, height = 7.4)

cat("\nSaved: output/figures/fig09_garment_gap_by_country.png and .pdf (6.5 inches wide)\n")
cat("\nWhat is mapped to what in figure 9\n")
cat("  Horizontal axis : median of", uv_label, "[unit_value_kg] for each garment (numeric, continuous, log scale)\n")
cat("  Vertical axis   : country, ordered by trousers median divided by T-shirt median (categorical, ordered by a ratio)\n")
cat("  Color           : garment (categorical, 2 groups, unordered); the gray line joins the two garments of one country\n")
cat("  Named countries : the panel countries present, plus France and Japan (names only; no extra variable)\n")
cat("  Size / shape / panel : not used\n")

# =====================================================================================
# Figure 11 (sub-question 11): do the flagged rows move the country medians?
# =====================================================================================
d$flagged_any <- d$extreme_unit_value %in% 1 | d$charges_exceed_value %in% 1
stopifnot(sum(d$flagged_any) == 1364)
base11 <- d |> filter(country_name %in% keep_countries, !is.na(unit_value_kg))
tab11 <- base11 |>
  group_by(country_name) |>
  summarise(n_all = n(), median_all = median(unit_value_kg), .groups = "drop") |>
  left_join(base11 |> filter(!flagged_any) |> group_by(country_name) |>
              summarise(n_without = n(), median_without = median(unit_value_kg), .groups = "drop"),
            by = "country_name") |>
  mutate(n_without = ifelse(is.na(n_without), 0L, n_without),
         change = median_without - median_all,
         unchanged = !is.na(change) & abs(change) < 1e-9) |>
  arrange(median_all) |>
  mutate(rank = row_number(), few_left = n_without < MIN_ROWS)
n_unchanged11 <- sum(tab11$unchanged); n_changed11 <- nrow(tab11) - n_unchanged11
g11 <- function(cn, col) tab11[[col]][tab11$country_name == cn]
stopifnot(nrow(tab11) == 99, n_unchanged11 == 33,
          round(g11("CANADA", "median_all"), 3) == 3183.928, round(g11("CANADA", "median_without"), 3) == 84.912,
          round(g11("SWITZERLAND", "median_all"), 3) == 111.213, round(g11("SWITZERLAND", "median_without"), 3) == 63.722)
title11 <- sprintf("Leaving out flagged rows changes the median in %d of the %d countries; Canada's falls from %s to %s.",
                   n_changed11, nrow(tab11), format(round(g11("CANADA", "median_all")), big.mark = ","),
                   format(round(g11("CANADA", "median_without")), big.mark = ","))
cap11 <- fig_source(sum(tab11$n_all), note = sprintf(paste0(
  "Dot = country median. Flagged = extreme unit value or charges above value (%s of %s rows in the file, %.1f%%). ",
  "%s of the %s rows shown are left once flagged rows are removed. Open green dot = fewer than 30 rows left (%d countries)."),
  format(sum(d$flagged_any), big.mark = ","), format(nrow(d), big.mark = ","), 100 * mean(d$flagged_any),
  format(sum(tab11$n_without), big.mark = ","), format(sum(tab11$n_all), big.mark = ","), sum(tab11$few_left)))

cat("\n=== Figure 11: summary table behind the figure (country medians with and without flagged rows) ===\n")
print(as.data.frame(tab11 |> transmute(rank, country = country_name, rows_all = n_all, median_all = round(median_all, 3),
                                       rows_without_flagged = n_without, median_without_flagged = round(median_without, 3),
                                       change = round(change, 3), fewer_than_30_left = ifelse(few_left, "YES", ""))),
      row.names = FALSE)
cat("Countries unchanged:", n_unchanged11, "| changed:", n_changed11, "| of", nrow(tab11), "\n")
cat("Rows behind the figure (all rows):", format(sum(tab11$n_all), big.mark = ","),
    "| rows left without flagged:", format(sum(tab11$n_without), big.mark = ","), "\n")

names11 <- c("CANADA", "SWITZERLAND", "HUNGARY", "BELGIUM", "MEXICO", "FRANCE", "JAPAN", "BANGLADESH", "CHINA", "INDIA")
names11 <- names11[names11 %in% tab11$country_name]
draw_fig11 <- function() {
  vals <- c(tab11$median_all, tab11$median_without)
  xlim <- c(min(vals, na.rm = TRUE) / 10^0.9, max(vals, na.rm = TRUE) * 1.3)
  xat <- c(3, 10, 30, 100, 300, 1000, 3000, 10000); xat <- xat[xat >= min(vals, na.rm = TRUE) * 0.9 & xat <= xlim[2]]
  fig_plot(xlim = xlim, ylim = c(0.5, nrow(tab11) + 0.5),
           xlab = paste0("Median ", tolower(substr(uv_label, 1, 1)), substring(uv_label, 2), ", log scale"),
           ylab = "Supplier country, from lowest to highest median with all rows (99 countries)",
           title = title11, caption = cap11, log = "x", xat = xat,
           xlabels = format(xat, big.mark = ",", trim = TRUE), yaxis = FALSE, ygrid = FALSE, top_extra = 0.25)
  has <- !is.na(tab11$median_without)
  segments(tab11$median_without[has], tab11$rank[has], tab11$median_all[has], tab11$rank[has], col = "#B3B3B3", lwd = 1.4)
  col_without <- fig_color("row_set", "Flagged rows left out"); col_all <- fig_color("row_set", "All rows")
  # green first, dark on top: a country that does not change shows only its dark dot
  closed <- has & !tab11$few_left; open <- has & tab11$few_left
  points(tab11$median_without[closed], tab11$rank[closed], pch = 19, cex = 0.8, col = col_without)
  points(tab11$median_without[open], tab11$rank[open], pch = 21, cex = 0.8, col = col_without, bg = "white", lwd = 1.5)
  points(tab11$median_all, tab11$rank, pch = 19, cex = 0.8, col = col_all)
  sel <- tab11[tab11$country_name %in% names11, ]
  fig_name_column(nice_name(sel$country_name), sel$rank, pmin(sel$median_all, sel$median_without, na.rm = TRUE),
                  1, nrow(tab11), bold = sel$country_name == "CANADA")
  fig_legend_above("row_set")
}
fig_save(file.path(fig_dir, "fig11_flagged_rows_effect"), draw_fig11, height = 7.4)

cat("\nSaved: output/figures/fig11_flagged_rows_effect.png and .pdf (6.5 inches wide)\n")
cat("\nWhat is mapped to what in figure 11\n")
cat("  Horizontal axis : median of", uv_label, "[unit_value_kg] per country (numeric, continuous, log scale)\n")
cat("  Vertical axis   : country, in order of its median with all rows (categorical, ordered by the median)\n")
cat("  Color           : row set, all rows or flagged rows left out (categorical, 2 groups, unordered)\n")
cat("  Shape           : filled dot = 30 or more rows left, open dot = fewer than 30 (green dot only)\n")
cat("  Gray line       : joins the two medians of one country; its length is the effect of the flagged rows\n")
cat("  Size / panel    : not used\n")

# =====================================================================================
# Figure 12 (sub-question 12): which numeric variables move together?
# =====================================================================================
pair_cor <- function(x, y) {
  ok <- !is.na(x) & !is.na(y)
  n <- sum(ok)
  r <- if (n >= 3 && sd(x[ok]) > 0 && sd(y[ok]) > 0) cor(x[ok], y[ok]) else NA_real_
  list(n = n, r = r)
}
num_vars <- names(d)[vapply(d, is.numeric, logical(1))]
num_vars <- setdiff(num_vars, "flagged_any")
all_vars <- num_vars[vapply(num_vars, function(v) length(unique(d[[v]][!is.na(d[[v]])])) > 1, logical(1))]
bin_vars <- all_vars[vapply(all_vars, function(v) all(d[[v]][!is.na(d[[v]])] %in% c(0, 1)), logical(1))]
stopifnot(length(all_vars) == 19)
r_all <- matrix(NA_real_, 19, 19, dimnames = list(all_vars, all_vars)); n_all <- r_all
for (i in all_vars) for (j in all_vars) {
  pc <- pair_cor(as.numeric(d[[i]]), as.numeric(d[[j]]))
  r_all[i, j] <- pc$r; n_all[i, j] <- pc$n
}
off12 <- upper.tri(n_all)
stopifnot(round(r_all["weight_kg", "import_value"], 2) == 0.92, round(r_all["weight_kg", "unit_value_kg"], 3) == -0.022)
title12 <- sprintf("Weight moves strongly with total value (r = %.3f) but not with unit value per kg (r = %.3f).",
                   r_all["weight_kg", "import_value"], r_all["weight_kg", "unit_value_kg"])
cap12 <- fig_source(nrow(d), note = paste0(
  "Each pair uses the rows where both values exist (", format(min(n_all[off12]), big.mark = ","), " to ",
  format(max(n_all[off12]), big.mark = ","), " rows). Blue = negative, red = positive; numbers shown where r is 0.2 or more in absolute value. ",
  "(0/1) = yes/no variable. Names are shortened; full definitions are in the codebook. Outlined cells: weight with total value and with unit value per kg."))
# Short plain-word names for the axes (display only; the full definitions are in codebook.md)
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
                 extreme_unit_value = "Extreme unit value (0/1)")
stopifnot(all(all_vars %in% names(short_names)))
short_label <- function(v) paste(strwrap(short_names[[v]], width = 24), collapse = "\n")
lab12 <- vapply(all_vars, short_label, character(1))

cat("\n=== Figure 12: correlation matrix behind the figure (Pearson r, rounded to 2 decimals) ===\n")
options(width = 250)
print(data.frame(variable = all_vars, round(r_all, 2), check.names = FALSE, row.names = NULL), row.names = FALSE)
cat("Pair counts: smallest", format(min(n_all[off12]), big.mark = ","), "rows, largest", format(max(n_all[off12]), big.mark = ","),
    "rows. Variables:", length(all_vars), "(", length(bin_vars), "yes/no). Rows in the file:", format(nrow(d), big.mark = ","), "\n")

th12 <- fig_text_heights(title12, cap12)
side12 <- 4.15
height12 <- th12[["title_in"]] + 0.05 + side12 + 1.3 + th12[["caption_in"]]
draw_fig12 <- function() {
  W <- par("din")[1]; H <- par("din")[2]
  n <- length(all_vars); left <- 1.55; bottom <- th12[["caption_in"]] + 1.3
  cols <- colorRampPalette(unname(fig_diverging))(201)
  par(fig = c(left / W, (left + side12) / W, bottom / H, (bottom + side12) / H), mai = c(0, 0, 0, 0))
  image(x = 1:n, y = 1:n, z = r_all[, n:1], zlim = c(-1, 1), col = cols, axes = FALSE, xlab = "", ylab = "")
  abline(h = 0.5 + 0:n, v = 0.5 + 0:n, col = "white", lwd = 0.5)
  text(x = 1:n, y = 0.2, labels = lab12, srt = 90, adj = c(1, 0.5), xpd = NA, cex = 0.55, col = fig_style$text)
  text(x = 0.2, y = n:1, labels = lab12, adj = c(1, 0.5), xpd = NA, cex = 0.55, col = fig_style$text)
  for (i in 1:n) for (j in 1:n) {
    v <- r_all[i, j]
    if (i != j && !is.na(v) && abs(v) >= 0.2)
      text(i, n + 1 - j, sprintf("%.2f", v), cex = 0.42, col = ifelse(abs(v) > 0.6, "white", "black"))
  }
  for (p in list(c("weight_kg", "import_value"), c("weight_kg", "unit_value_kg"))) {
    a <- match(p[1], all_vars); b <- match(p[2], all_vars)
    rect(a - 0.5, n + 1 - b - 0.5, a + 0.5, n + 1 - b + 0.5, border = fig_style$text, lwd = 1.8)
    rect(b - 0.5, n + 1 - a - 0.5, b + 0.5, n + 1 - a + 0.5, border = fig_style$text, lwd = 1.8)
  }
  box(col = fig_style$axis, lwd = 1)
  # color scale
  par(fig = c((left + side12 + 0.2) / W, (left + side12 + 0.42) / W, bottom / H, (bottom + side12) / H),
      new = TRUE, mai = c(0, 0, 0, 0))
  image(x = 1, y = seq(-1, 1, length.out = 201), z = matrix(seq(-1, 1, length.out = 201), nrow = 1),
        zlim = c(-1, 1), col = cols, axes = FALSE, xlab = "", ylab = "")
  axis(4, at = seq(-1, 1, by = 0.5), labels = c("-1", "-0.5", "0", "0.5", "1"), las = 1, cex.axis = 0.7,
       lwd = 0, lwd.ticks = 1, col.ticks = fig_style$axis, mgp = c(3, 0.5, 0))
  box(col = fig_style$axis, lwd = 0.8)
  mtext("r", side = 3, line = 0.2, cex = 0.8, col = fig_style$text)
  fig_title_caption(title12, cap12)
}
fig_save(file.path(fig_dir, "fig12_correlation_heatmap"), draw_fig12, height = height12)

cat("\nSaved: output/figures/fig12_correlation_heatmap.png and .pdf (6.5 inches wide)\n")
cat("\nWhat is mapped to what in figure 12\n")
cat("  Horizontal axis : the 19 numeric variables (categorical, in the order of the file)\n")
cat("  Vertical axis   : the same 19 variables, in the same order, top to bottom\n")
cat("  Color           : Pearson correlation of the two variables (numeric, from -1 to 1; blue negative, red positive)\n")
cat("  Numbers         : the correlation, printed where it is 0.2 or more in absolute value\n")
cat("  Outline         : the two pairs named in the title (weight with total value, weight with unit value per kg)\n")
cat("  Size / shape / panel : not used\n")
