# calibration_figures.R
# Supplemental Figures 1 and 2: nitrate and phosphate calibration curves, read directly from the shipboard calc sheets.
# Same style as figures.R (white background, horizontal gridlines). Needs packages: readxl, ggplot2, patchwork not needed.
# Inputs (in cal_dir): CalcNO3_VGriess_July23Update.xlsx (sheet "Calibration (08hrs)", the curve used for the sample values)
#                      CalcPO4.xls (sheet "Standards")
suppressPackageStartupMessages({library(readxl); library(ggplot2)})
if (!exists("cal_dir")) cal_dir <- "data_raw"
if (!exists("fig_dir")) fig_dir <- "results/figures"
if (!exists("fig_ext")) fig_ext <- "png"
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

save_cal <- function(name, plot) {
  f <- file.path(fig_dir, paste0(name, ".", fig_ext))
  if (fig_ext == "tiff") ggsave(f, plot, width = 5, height = 3.5, dpi = 300, compression = "lzw", bg = "white")
  else ggsave(f, plot, width = 5, height = 3.5, dpi = 300, bg = "white")
}
theme_cal <- theme_minimal(base_size = 10) +
  theme(axis.text = element_text(colour = "black"), panel.grid = element_blank(),
        panel.grid.major.y = element_line(colour = "grey85", linewidth = 0.4))

cal_plot <- function(d, xlab, ylab, eq_digits) {
  fit <- lm(abs ~ conc, data = d)
  b <- coef(fit)[1]; m <- coef(fit)[2]; r2 <- summary(fit)$r.squared
  lab <- sprintf("y = %s%s %s %s\nR\u00b2 = %s",
                 formatC(m, format = "f", digits = eq_digits[1]), "x",
                 ifelse(b < 0, "\u2212", "+"), formatC(abs(b), format = "f", digits = eq_digits[2]),
                 formatC(r2, format = "f", digits = eq_digits[3]))
  p <- ggplot(d, aes(conc, abs)) +
    geom_abline(intercept = b, slope = m, colour = "grey30", linewidth = 0.6) +
    { if ("sd" %in% names(d)) geom_errorbar(aes(ymin = abs - sd, ymax = abs + sd), width = 0, colour = "grey40") } +
    geom_point(size = 2.2, colour = "black") +
    annotate("text", x = min(d$conc), y = max(d$abs), label = lab, hjust = 0, vjust = 1, size = 3.4) +
    labs(x = xlab, y = ylab) + theme_cal
  list(plot = p, slope = m, intercept = b, r2 = r2)
}

# ---- Supplemental Figure 1: nitrate + nitrite (vanadium-Griess), 8-hour calibration, standards in triplicate ----
no3 <- read_excel(file.path(cal_dir, "CalcNO3_VGriess_July23Update.xlsx"), sheet = "Calibration (08hrs)",
                  range = "B11:E15", col_names = c("conc", "A", "B", "C"))
no3$abs <- rowMeans(no3[, c("A", "B", "C")]); no3$sd <- apply(no3[, c("A", "B", "C")], 1, sd)
s1 <- cal_plot(no3, "Nitrate standard concentration (\u00b5M)", "Mean absorbance at 543 nm", c(4, 4, 3))
save_cal("SuppFigure1_nitrate_calibration", s1$plot)

# ---- Supplemental Figure 2: phosphate (molybdenum blue), blank-corrected absorbance, single readings ----
po4 <- read_excel(file.path(cal_dir, "CalcPO4.xls"), sheet = "Standards", range = "B4:D9",
                  col_names = c("conc", "raw", "abs"))
s2 <- cal_plot(po4[, c("conc", "abs")], "Phosphate standard concentration (\u00b5M)",
               "Blank-corrected absorbance at 885 nm", c(4, 4, 4))
save_cal("SuppFigure2_phosphate_calibration", s2$plot)

cat(sprintf("Nitrate:   slope %.6f, intercept %.6f, R2 %.4f\nPhosphate: slope %.6f, intercept %.6f, R2 %.6f\n",
            s1$slope, s1$intercept, s1$r2, s2$slope, s2$intercept, s2$r2))
