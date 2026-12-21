# scripts/11_figure_style.R
# Purpose: one figure style and one fixed color for every category, for the whole project.
# Every figure script starts with:   source("scripts/11_figure_style.R")
# Sourcing this file only defines things. The one thing it writes is the small color
# file output/figure_colors.json, which the HTML report copies its colors from.
# It reads no data and changes no data.
#
# Run from the project folder (the RStudio project) so the relative paths work.

library(jsonlite)

# ---------------------------------------------------------------------------
# 1. Style settings (white background, light gridlines, large text)
# ---------------------------------------------------------------------------
fig_style <- list(
  background = "#FFFFFF",
  text       = "#1F1F1F",   # titles and axis labels
  axis       = "#4D4D4D",   # axis lines and tick labels
  grid       = "#E3E3E3",   # light gridlines
  caption    = "#595959",
  font       = "sans",
  pointsize  = 11,          # base text size in points, at the size it appears in the report
  width_in   = 6.5,         # report column width; figures are not rescaled in LaTeX
  height_in  = 4.8,
  dpi        = 300
)

# ---------------------------------------------------------------------------
# 2. The palette: one row per category of each variable colored by
#    variable = name of the data column (or "flagged_row" / "row_set", which are
#    drawing groups, not data columns). value = exactly how the category appears
#    in the data. label = plain words for legends.
#    Order within a variable is the order used in legends and axes.
# ---------------------------------------------------------------------------
pal <- function(variable, value, label, color) {
  data.frame(variable = variable, value = value, label = label, color = color,
             stringsAsFactors = FALSE)
}

fig_palette <- rbind(
  # garment (2 categories): blue and orange, the classic color-vision-safe pair
  pal("garment", "T-shirts",  "T-shirts (HS 610910)",  "#0072B2"),
  pal("garment", "Trousers",  "Trousers (HS 620342)",  "#E69F00"),

  # rise_5pct (coded 1 and 0): the rise is the highlighted category, "no rise" is gray
  pal("rise_5pct", "1", "Rose 5% or more from a year earlier",       "#D55E00"),
  pal("rise_5pct", "0", "Did not rise 5% or more from a year earlier", "#7F7F7F"),

  # flagged_row: a row with extreme_unit_value or charges_exceed_value = 1 (drawing group)
  pal("flagged_row", "Flagged",     "Flagged row",     "#882255"),
  pal("flagged_row", "Not flagged", "Not flagged row", "#A6A6A6"),

  # row_set: used for comparisons with and without the flagged rows (drawing group)
  pal("row_set", "All rows",               "All rows",                  "#4D4D4D"),
  pal("row_set", "Flagged rows left out",  "Flagged rows left out",     "#009E73"),

  # country: the 12 panel countries of sub-question 8, in order of total import value.
  # Twelve colors cannot all be told apart by everyone at a glance, so figures that
  # show these countries also use panels or direct labels (see 11a_palette_check.R).
  pal("country", "BANGLADESH", "Bangladesh", "#1D2DFB"),
  pal("country", "MEXICO",     "Mexico",     "#DA6608"),
  pal("country", "VIETNAM",    "Vietnam",    "#56B4E9"),
  pal("country", "NICARAGUA",  "Nicaragua",  "#A662F6"),
  pal("country", "CHINA",      "China",      "#000000"),
  pal("country", "HONDURAS",   "Honduras",   "#C58453"),
  pal("country", "PAKISTAN",   "Pakistan",   "#892683"),
  pal("country", "INDIA",      "India",      "#7F2D0D"),
  pal("country", "GUATEMALA",  "Guatemala",  "#878CA6"),
  pal("country", "HAITI",      "Haiti",      "#8D6F62"),
  pal("country", "INDONESIA",  "Indonesia",  "#7415B3"),
  pal("country", "EGYPT",      "Egypt",      "#543531"),
  # for figures that show many countries and name only some: the 12 above as one group
  # (dark indigo), and every other country (mid gray)
  pal("country", "PANEL",      "12 panel countries", "#090269"),
  pal("country", "OTHER",      "Other countries",    "#B3B3B3")
)

# Colors for a number that runs from negative to positive (the correlation heat map):
# blue = negative, near-white = 0, red = positive. Blue and red also differ in lightness,
# so the two ends stay apart under the common forms of color-vision deficiency.
fig_diverging <- c(negative = "#2166AC", zero = "#F7F7F7", positive = "#B2182B")

# Rule that keeps a category's color the same everywhere: figures never pick a color
# by hand. They ask for it here, and asking for a category that is not listed is an error.
fig_levels <- function(variable) {
  fig_palette$value[fig_palette$variable == variable]
}

fig_color <- function(variable, values) {
  p <- fig_palette[fig_palette$variable == variable, ]
  if (nrow(p) == 0) stop("No palette for variable: ", variable)
  values <- as.character(values)
  bad <- setdiff(unique(values), p$value)
  if (length(bad) > 0) {
    stop("No color is defined for ", variable, " = ", paste(bad, collapse = ", "),
         ". Add it to scripts/11_figure_style.R first.")
  }
  unname(p$color[match(values, p$value)])
}

fig_label <- function(variable, values) {
  p <- fig_palette[fig_palette$variable == variable, ]
  values <- as.character(values)
  unname(p$label[match(values, p$value)])
}

# ---------------------------------------------------------------------------
# 3. Drawing helpers (base R graphics only, so nothing needs installing)
# ---------------------------------------------------------------------------

# Open a PNG or PDF file (decided by the file name) with the project's size and text settings.
fig_open <- function(file, width = fig_style$width_in, height = fig_style$height_in) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  if (grepl("\\.pdf$", file, ignore.case = TRUE)) {
    pdf(file, width = width, height = height, pointsize = fig_style$pointsize,
        family = "Helvetica", bg = fig_style$background)
  } else {
    png(file, width = width, height = height, units = "in", res = fig_style$dpi,
        bg = fig_style$background, pointsize = fig_style$pointsize,
        family = fig_style$font)
  }
  par(mar = c(6.4, 6.9, 4.8, 1.6), mgp = c(3.7, 0.9, 0), las = 1,
      col.axis = fig_style$axis, col.lab = fig_style$text, col.main = fig_style$text,
      fg = fig_style$axis, cex.axis = 0.95, cex.lab = 1.05, bg = fig_style$background)
  invisible(file)
}

fig_close <- function() invisible(dev.off())

# Draw one figure into both a PNG and a PDF with the same code.
#   stem : path without extension, e.g. "output/figures/fig04_unit_value_by_country"
#   draw : a function with no arguments that draws the figure
fig_save <- function(stem, draw, width = fig_style$width_in, height = fig_style$height_in) {
  for (ext in c("png", "pdf")) {
    fig_open(paste0(stem, ".", ext), width, height)
    draw()
    fig_close()
  }
  invisible(paste0(stem, c(".png", ".pdf")))
}

# The caption every figure must carry: data source and the number of rows shown.
fig_source <- function(rows, note = NULL) {
  txt <- paste0("Source: U.S. Census Bureau, monthly U.S. imports by HS code ",
                "(610910 and 620342), Jan 2018 to Sep 2026. Rows shown: ",
                format(rows, big.mark = ","), ".")
  if (!is.null(note)) txt <- paste(txt, note)
  txt
}

# Put several lines of text beside an axis. mtext() cannot wrap, so long labels and
# captions are cut into lines here and each line is placed separately.
fig_wrap <- function(text, width) strwrap(text, width = width)

# An empty plot with light gridlines, left and bottom axes only, a left-aligned title
# that states the finding, plain-word axis labels and the caption.
# Long titles, axis labels and captions are wrapped onto more lines automatically.
#   xat / xlabels : tick positions and text for a category axis (otherwise automatic)
#   yat / ylabels : the same for the vertical axis
fig_plot <- function(xlim, ylim, xlab, ylab, title, caption,
                     log = "", xat = NULL, xlabels = NULL, yat = NULL, ylabels = NULL,
                     xgrid = TRUE, ygrid = TRUE, yaxis = TRUE, top_extra = 0, left_extra = 0) {
  if (missing(title) || missing(caption)) stop("Every figure needs a title and a caption.")
  # make room for however many lines the title, horizontal axis label and caption need
  tl <- fig_wrap(title, 70)
  xl <- fig_wrap(xlab, 62)
  cl <- fig_wrap(caption, 112)
  m <- par("mar")
  m[1] <- 3.3 + (length(xl) - 1) * 1.15 + 1.1 + (0.2 + 0.19 * length(cl)) / par("csi")
  # top_extra: extra inches above the plot, for a legend placed between the title and the plot
  m[3] <- (0.25 + 0.25 * length(tl) + 0.15 + top_extra) / par("csi")
  # left_extra: extra lines of room on the left for wide tick labels (for example 250,000)
  m[2] <- m[2] + left_extra
  par(mar = m)
  plot(NA, xlim = xlim, ylim = ylim, log = log, axes = FALSE, xlab = "", ylab = "",
       xaxs = "r", yaxs = "r")
  if (is.null(xat)) xat <- axTicks(1)
  if (is.null(yat)) yat <- if (yaxis) axTicks(2) else numeric(0)
  if (xgrid) abline(v = xat, col = fig_style$grid, lwd = 1)
  if (ygrid) abline(h = yat, col = fig_style$grid, lwd = 1)
  # one connected frame on the left and bottom, with tick marks
  box(bty = "l", col = fig_style$axis, lwd = 1)
  axis(1, at = xat, labels = if (is.null(xlabels)) TRUE else xlabels,
       lwd = 0, lwd.ticks = 1, col.ticks = fig_style$axis)
  if (yaxis) axis(2, at = yat, labels = if (is.null(ylabels)) TRUE else ylabels,
                  lwd = 0, lwd.ticks = 1, col.ticks = fig_style$axis)
  # horizontal axis label
  for (i in seq_along(xl)) {
    mtext(xl[i], side = 1, line = 3.3 + (i - 1) * 1.15, cex = 1.05, col = fig_style$text)
  }
  # vertical axis label: first line outermost, so it reads bottom to top, left to right
  yl <- fig_wrap(ylab, 30)
  for (i in seq_along(yl)) {
    mtext(yl[i], side = 2, line = 3.5 + left_extra + (length(yl) - i) * 1.15, las = 0,
          cex = 1, col = fig_style$text)
  }
  # title: states the finding, left-aligned with the left edge of the figure, wrapped
  # onto up to three lines. Positions are measured in inches from the top edge.
  height_in <- par("din")[2]
  x_left <- grconvertX(0.015, "ndc", "user")
  for (i in seq_along(tl)) {
    text(x_left, grconvertY(1 - (0.32 + (i - 1) * 0.25) / height_in, "ndc", "user"),
         tl[i], adj = c(0, 0.5), xpd = NA, font = 2, cex = 1.1, col = fig_style$text)
  }
  # caption: source and rows shown, wrapped, in the bottom-left corner of the figure
  for (i in seq_along(cl)) {
    text(x_left, grconvertY((0.12 + (length(cl) - i) * 0.19) / height_in, "ndc", "user"),
         cl[i], adj = c(0, 0.5), xpd = NA, cex = 0.7, col = fig_style$caption)
  }
  invisible(NULL)
}
# A legend built from the palette, so labels and colors cannot drift apart.
fig_legend <- function(variable, values = fig_levels(variable), where = "topright",
                       kind = c("fill", "line", "point"), ...) {
  kind <- match.arg(kind)
  cols <- fig_color(variable, values)
  labs <- fig_label(variable, values)
  if (kind == "fill")  legend(where, legend = labs, fill = cols, border = NA, bty = "n", ...)
  if (kind == "line")  legend(where, legend = labs, col = cols, lwd = 3, bty = "n", ...)
  if (kind == "point") legend(where, legend = labs, col = cols, pch = 19, bty = "n", ...)
}

# ---------------------------------------------------------------------------
# 4. The color file for the HTML report (the two reports must match)
# ---------------------------------------------------------------------------
fig_write_colors <- function(path = "output/figure_colors.json") {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  vars <- unique(fig_palette$variable)
  categories <- lapply(vars, function(v) {
    p <- fig_palette[fig_palette$variable == v, ]
    lapply(seq_len(nrow(p)), function(i) {
      list(value = p$value[i], label = p$label[i], color = p$color[i])
    })
  })
  names(categories) <- vars
  out <- list(
    note = paste("Written by scripts/11_figure_style.R. Do not edit by hand.",
                 "A category keeps its color in every figure, static or interactive."),
    style = list(background = fig_style$background, text = fig_style$text,
                 axis = fig_style$axis, grid = fig_style$grid,
                 caption = fig_style$caption, font = "sans-serif"),
    categories = categories,
    diverging = list(negative = unname(fig_diverging["negative"]), zero = unname(fig_diverging["zero"]),
                     positive = unname(fig_diverging["positive"]),
                     note = "For a number that runs from negative to positive (the correlation heat map).")
  )
  txt <- toJSON(out, auto_unbox = TRUE, pretty = TRUE)
  old <- if (file.exists(path)) paste(readLines(path, warn = FALSE), collapse = "\n") else ""
  if (!identical(as.character(txt), old)) writeLines(as.character(txt), path)
  invisible(path)
}

fig_write_colors()
