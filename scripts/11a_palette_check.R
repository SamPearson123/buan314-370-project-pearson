# scripts/11a_palette_check.R
# Purpose: check the project palette for color-vision deficiency and save a sample figure.
# Reads no data and changes no data. Run from the project folder.
#
# How the check works (base R only):
#  1. Each color is turned into the color a person with protanopia, deuteranopia or
#     tritanopia would see, using the Machado, Oliveira and Fernandes (2009) matrices at
#     full severity, applied to linear RGB.
#  2. Each color (normal and simulated) is converted to CIE Lab, and the distance
#     between every pair of categories of the same variable is measured (Delta E, CIE76).
#  3. A variable PASSES if its closest pair is at least 15 apart in all four views.
#     (About 2 is the smallest difference an eye can see; 15 or more is easy to tell apart.)
#  4. The contrast of each color against the white background is also reported.
#     Colors under 3:1 (light orange, sky blue, light gray) are for filled shapes or
#     thick lines only, never thin lines or small text.

source("scripts/11_figure_style.R")

# --- color math ---
hex_to_rgb <- function(h) t(col2rgb(h)) / 255                      # n x 3, 0 to 1
to_linear <- function(c) ifelse(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055)^2.4)
to_srgb   <- function(c) { c <- pmin(pmax(c, 0), 1)
                           ifelse(c <= 0.0031308, 12.92 * c, 1.055 * c^(1 / 2.4) - 0.055) }

cvd <- list(
  normal = diag(3),
  protanopia = matrix(c( 0.152286,  1.052583, -0.204868,
                         0.114503,  0.786281,  0.099216,
                        -0.003882, -0.048116,  1.051998), 3, byrow = TRUE),
  deuteranopia = matrix(c( 0.367322,  0.860646, -0.227968,
                           0.280085,  0.672501,  0.047413,
                          -0.011820,  0.042940,  0.968881), 3, byrow = TRUE),
  tritanopia = matrix(c( 1.255528, -0.076749, -0.178779,
                        -0.078411,  0.930809,  0.147602,
                         0.004733,  0.691367,  0.303900), 3, byrow = TRUE)
)

xyz_matrix <- matrix(c(0.4124564, 0.3575761, 0.1804375,
                       0.2126729, 0.7151522, 0.0721750,
                       0.0193339, 0.1191920, 0.9503041), 3, byrow = TRUE)
white <- c(0.95047, 1, 1.08883)

linear_rgb <- function(h) to_linear(hex_to_rgb(h))                  # n x 3

simulate_linear <- function(h, view) {                              # n x 3 linear RGB
  lin <- t(cvd[[view]] %*% t(linear_rgb(h)))
  # keep values inside the displayable range
  pmin(pmax(lin, 0), 1)
}

to_lab <- function(lin) {                                           # lin: n x 3 linear RGB
  xyz <- t(xyz_matrix %*% t(lin)) / matrix(white, nrow(lin), 3, byrow = TRUE)
  f <- ifelse(xyz > 216 / 24389, xyz^(1 / 3), (24389 / 27 * xyz + 16) / 116)
  cbind(L = 116 * f[, 2] - 16, a = 500 * (f[, 1] - f[, 2]), b = 200 * (f[, 2] - f[, 3]))
}

# contrast ratio against a white background
contrast_white <- function(h) {
  y <- (xyz_matrix %*% t(linear_rgb(h)))[2, ]
  1.05 / (y + 0.05)
}

min_pair_distance <- function(h, view) {
  if (length(h) < 2) return(NA_real_)
  lab <- to_lab(simulate_linear(h, view))
  d <- as.matrix(dist(lab))
  min(d[upper.tri(d)])
}

# --- the check table: one row per variable ---
vars <- unique(fig_palette$variable)
check <- do.call(rbind, lapply(vars, function(v) {
  p <- fig_palette[fig_palette$variable == v, ]
  d <- sapply(names(cvd), function(view) min_pair_distance(p$color, view))
  data.frame(
    variable = v,
    categories = nrow(p),
    closest_pair_normal = round(d["normal"], 1),
    closest_pair_protanopia = round(d["protanopia"], 1),
    closest_pair_deuteranopia = round(d["deuteranopia"], 1),
    closest_pair_tritanopia = round(d["tritanopia"], 1),
    lowest_contrast_with_white = round(min(contrast_white(p$color)), 2),
    result = ifelse(min(d) >= 15, "PASS (15 or more in all four views)",
                    "FAIL (closest pair under 15)"),
    row.names = NULL, stringsAsFactors = FALSE
  )
}))

# the same hex code must not appear twice inside one variable, and each variable's
# categories must be unique
stopifnot(!any(duplicated(fig_palette[c("variable", "value")])))
stopifnot(!any(tapply(fig_palette$color, fig_palette$variable, function(x) any(duplicated(x)))))

dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
write.csv(check, "output/tables/palette_cvd_check.csv", row.names = FALSE, na = "")
print(check, row.names = FALSE)

# --- sample figure: every category in its color ---
swatch_rows <- fig_palette
# layout from the top: a heading line, then one line per category, then a blank line
swatch_rows$row <- NA_real_
heading_y <- c()
y <- 0
for (v in unique(swatch_rows$variable)) {
  idx <- which(swatch_rows$variable == v)
  heading_y[v] <- y
  swatch_rows$row[idx] <- y - seq_along(idx)
  y <- y - length(idx) - 1.6
}
y_bottom <- y + 0.8
variable_titles <- c(garment = "Garment", rise_5pct = "Unit value rose 5% or more (rise_5pct)",
                     flagged_row = "Flagged rows", row_set = "Rows used in a comparison",
                     country = "The 12 panel countries (question 8)")

draw_swatches <- function(file, view = "normal", title) {
  fig_open(file, width = 8, height = 8)
  par(mar = c(5.2, 1, 4.4, 1))
  plot(NA, xlim = c(0, 10), ylim = c(y_bottom, 0.8), axes = FALSE,
       xlab = "", ylab = "")
  shown <- if (view == "normal") swatch_rows$color else {
    rgb(to_srgb(simulate_linear(swatch_rows$color, view)), maxColorValue = 1)
  }
  y_extra <- 0
  for (v in unique(swatch_rows$variable)) {
    idx <- which(swatch_rows$variable == v)
    text(0, heading_y[[v]], variable_titles[[v]], adj = c(0, 0.5), font = 2, cex = 0.9,
         col = fig_style$text)
    rect(0, swatch_rows$row[idx] - 0.38, 1.2, swatch_rows$row[idx] + 0.38,
         col = shown[idx], border = NA)
    text(1.5, swatch_rows$row[idx], swatch_rows$label[idx], adj = c(0, 0.5), cex = 0.85,
         col = fig_style$text)
    text(9.9, swatch_rows$row[idx], swatch_rows$color[idx], adj = c(1, 0.5), cex = 0.7,
         col = fig_style$caption)
  }
  title(main = title, adj = 0, line = 2.4, font.main = 2, cex.main = 1.1)
  mtext(paste0("Source: colors defined in scripts/11_figure_style.R. Categories shown: ",
               nrow(swatch_rows), " (no data rows are used in this figure)."),
        side = 1, line = 3.6, adj = 0, cex = 0.62, col = fig_style$caption)
  fig_close()
}

draw_swatches("output/figures/palette_sample.png", "normal",
              "Each category keeps one color in every figure")
# the same swatches as seen with each kind of color-vision deficiency
for (view in c("protanopia", "deuteranopia", "tritanopia")) {
  draw_swatches(paste0("output/figures/palette_sample_", view, ".png"), view,
                paste0("The same palette as seen with ", view, " (simulated)"))
}

cat("\nSaved: output/tables/palette_cvd_check.csv\n",
    "       output/figures/palette_sample.png and three simulated versions\n",
    "       output/figure_colors.json (written by 11_figure_style.R)\n", sep = "")
