# figures.R
# Figures 3-6 and Supplemental Figure 3 for the Fiji manuscript, in the style of the original figures
# (filled semi-transparent boxes, jittered points, theme_minimal, default ggplot colours, Reef Site legend).
# Reads the clean datasheets in data_clean/. Needs packages: dplyr, tidyr, readr, ggplot2, patchwork.
# Writes PNG files (300 dpi) to results/figures/. Set fig_ext <- "tiff" before sourcing for LZW-compressed TIFFs.
suppressPackageStartupMessages({library(dplyr); library(tidyr); library(readr); library(ggplot2); library(patchwork)})
if (!exists("data_dir")) data_dir <- "data_clean"
if (!exists("fig_dir")) fig_dir <- "results/figures"
if (!exists("fig_ext")) fig_ext <- "png"
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

save_fig <- function(name, plot, width, height) {
  f <- file.path(fig_dir, paste0(name, ".", fig_ext))
  if (fig_ext == "tiff") ggsave(f, plot, width = width, height = height, dpi = 300, compression = "lzw", bg = "white")
  else ggsave(f, plot, width = width, height = height, dpi = 300, bg = "white")
}

site_levels <- c("PR", "DB", "GA")   # same order as the manuscript's site map
site_names  <- c(DB = "Dere Bay", GA = "Great Astrolabe", PR = "Point Reef")
# ggplot's default colours, as in the original figures (DB = red, GA = green, PR = blue)
site_cols   <- c(DB = "#F8766D", GA = "#00BA38", PR = "#619CFF")

sa <- read_csv(file.path(data_dir, "survey_area_summary.csv"), show_col_types = FALSE) %>%
  mutate(site = factor(site, levels = site_levels))

theme_fiji <- theme_minimal(base_size = 10) +
  theme(axis.text = element_text(colour = "black"), plot.tag = element_text(face = "bold", size = 14),
        panel.grid = element_blank(),                                          # white background...
        panel.grid.major.y = element_line(colour = "grey85", linewidth = 0.4)) # ...with horizontal gridlines only

# Original style: filled boxes (alpha 0.6, no outlier points) + jittered survey areas; n under each site name
site_panel <- function(var, ylab, letters = NULL, hlines = NULL) {
  d <- sa %>% filter(!is.na(.data[[var]]))
  n_lab <- d %>% count(site) %>% mutate(lab = paste0(site_names[as.character(site)], "\n(n = ", n, ")"))
  p <- ggplot(d, aes(site, .data[[var]], fill = site)) +
    geom_boxplot(alpha = 0.6, outlier.shape = NA) +
    geom_point(position = position_jitter(width = 0.15, height = 0, seed = 1), alpha = 0.6, size = 1.6) +
    scale_fill_manual(values = site_cols, labels = site_names, name = "Reef Site") +
    scale_x_discrete(labels = setNames(n_lab$lab, n_lab$site)) +
    labs(x = "", y = ylab) + theme_fiji
  if (!is.null(hlines)) {
    p <- p + geom_hline(data = hlines, aes(yintercept = y), linetype = hlines$lty, colour = "grey40", linewidth = 0.4) +
      annotate("text", x = hlines$x, y = hlines$y, label = hlines$label, hjust = hlines$hjust, vjust = -0.4,
               size = 2.8, colour = "grey30")
  }
  if (!is.null(letters)) {
    top <- max(d[[var]]) * 1.13
    p <- p + annotate("text", x = names(letters), y = top, label = letters, size = 4) + expand_limits(y = top * 1.03)
  }
  p
}
# Panels side by side with one shared Reef Site legend and A, B, C tags
combine <- function(...) wrap_plots(...) + plot_layout(guides = "collect") + plot_annotation(tag_levels = "A")

# ---- Figure 5: coral height and rugosity (no site differences) ----------------
fig3 <- combine(site_panel("height_cm", "Coral Height (cm)"), site_panel("rugosity", "Rugosity"))
save_fig("Figure5_height_rugosity", fig3, width = 8, height = 3.5)

# ---- Figure 4: live coral cover and diversity, letters from Holm-adjusted Wilcoxon tests --------
# Cover: all three pairs differ (Holm p <= 0.048). Diversity: only PR vs DB differs (Holm p = 0.0065).
# Letters run a, b, c left to right in the site order PR, DB, GA. Update them if the pairwise results change.
fig4 <- combine(site_panel("cover_live_pct", "Live Coral Cover (%)", letters = c(PR = "a", DB = "b", GA = "c")),
                site_panel("diversity_H_live", "Coral Diversity (H')", letters = c(PR = "a", DB = "b", GA = "ab")))
save_fig("Figure4_cover_diversity", fig4, width = 8, height = 3.5)

# ---- Figure 6: water quality (no site differences); limit of quantification on each panel --------
# Nitrate: 10 x blank SD / slope (CalcNO3 sheet). Phosphate: 10 x residual SD of the calibration standards / slope
# (CalcPO4 sheet; only one blank). Chl a: 10 x SD of the four fluorometer blanks. Labels sit at the right end of each line.
loq <- function(y) data.frame(y = y, lty = "dotted", label = "LOQ", x = 3.55, hjust = 1)
fig5 <- combine(site_panel("no3_no2_regression_umol_L", expression("Nitrate + Nitrite ("*mu*"mol L"^-1*")"), hlines = loq(9.54)),
                site_panel("po4_umol_L", expression("Phosphate ("*mu*"mol L"^-1*")"), hlines = loq(0.12)),
                site_panel("chla_ug_L", expression("Chlorophyll "*italic(a)*" ("*mu*"g L"^-1*")"), hlines = loq(0.06)))
save_fig("Figure6_water_quality", fig5, width = 11, height = 3.5)

# ---- Figure 3: benthic composition and coral composition by site ----------------------------------
# A: mean % of scored points per survey area, averaged per site (same basis as coral cover).
bc <- read_csv(file.path(data_dir, "benthic_composition.csv"), show_col_types = FALSE)
class_order <- c("Hard coral", "Soft coral", "Rubble/dead coral", "Rock", "Sand",
                 "Turf algae", "Encrusting algae", "Macroalgae", "Other")
class_cols <- c("Hard coral" = "#882255", "Soft coral" = "#CC6677", "Rubble/dead coral" = "#AAAAAA",
                "Rock" = "#555555", "Sand" = "#DDCC77", "Turf algae" = "#117733",
                "Encrusting algae" = "#88CCEE", "Macroalgae" = "#44AA99", "Other" = "#E5E5E5")
comp_site <- bc %>% group_by(site, survey_area, benthic_class) %>% summarise(pct = mean(pct), .groups = "drop") %>%
  group_by(site, benthic_class) %>% summarise(pct = mean(pct), .groups = "drop") %>%
  mutate(site = factor(site, levels = site_levels), benthic_class = factor(benthic_class, levels = rev(class_order)))
p6a <- ggplot(comp_site, aes(site, pct, fill = benthic_class)) +
  geom_col(width = 0.65, colour = "white", linewidth = 0.2) +
  scale_fill_manual(values = class_cols, breaks = class_order, name = "Benthic Cover") +
  scale_x_discrete(labels = site_names) + scale_y_continuous(expand = c(0, 0)) +
  labs(x = "", y = "Benthic Cover (% of points)") + theme_fiji

# B: share of all coral points at each site by taxon (hard coral genera + soft coral), i.e. the diversity taxa.
bp <- read_csv(file.path(data_dir, "benthic_points.csv"), show_col_types = FALSE)
top_genera <- c("Acropora", "Pocillopora", "Montipora", "Porites", "Seriatopora")
taxa_order <- c(top_genera, "Other hard coral", "Soft coral")
taxa_cols <- c(Acropora = "#4477AA", Pocillopora = "#66CCEE", Montipora = "#228833", Porites = "#CCBB44",
               Seriatopora = "#AA3377", "Other hard coral" = "#BBBBBB", "Soft coral" = "#CC6677")
coral_site <- bp %>% filter(category %in% c("Stony Coral", "Soft Coral")) %>%
  mutate(taxon = case_when(category == "Soft Coral" ~ "Soft coral",
                           genus %in% top_genera ~ genus, TRUE ~ "Other hard coral")) %>%
  count(site, taxon) %>% group_by(site) %>% mutate(pct = 100 * n / sum(n)) %>% ungroup() %>%
  mutate(site = factor(site, levels = site_levels), taxon = factor(taxon, levels = rev(taxa_order)))
p6b <- ggplot(coral_site, aes(site, pct, fill = taxon)) +
  geom_col(width = 0.65, colour = "white", linewidth = 0.2) +
  scale_fill_manual(values = taxa_cols, breaks = taxa_order, name = "Coral Taxon",
                    labels = function(x) ifelse(x %in% top_genera, paste0("italic('", x, "')"), paste0("'", x, "'")) %>% parse(text = .)) +
  scale_x_discrete(labels = site_names) + scale_y_continuous(expand = c(0, 0)) +
  labs(x = "", y = "Coral Points (%)") + theme_fiji + theme(legend.text = element_text(hjust = 0))
fig6 <- p6a + p6b + plot_annotation(tag_levels = "A")
save_fig("Figure3_composition", fig6, width = 10, height = 4)

# ---- Supplemental Figure 3: reef variables vs water quality, descriptive only ------------------
# One point per survey area, coloured by site (same colours as the other figures). No fitted lines or tests:
# with three sites and 3-6 survey areas per site the design cannot test these relationships.
reef_lab  <- c(rugosity = "Rugosity", cover_live_pct = "Live Coral Cover (%)", diversity_H_live = "Coral Diversity (H')")
water_lab <- c(no3_no2_regression_umol_L = "Nitrate + Nitrite (\u00b5mol/L)", po4_umol_L = "Phosphate (\u00b5mol/L)",
               chla_ug_L = "Chlorophyll a (\u00b5g/L)")
sc <- sa %>% select(survey_area, site, all_of(names(reef_lab)), all_of(names(water_lab))) %>%
  pivot_longer(all_of(names(reef_lab)), names_to = "reef", values_to = "reef_value") %>%
  pivot_longer(all_of(names(water_lab)), names_to = "water", values_to = "water_value") %>%
  filter(!is.na(reef_value), !is.na(water_value)) %>%
  mutate(reef = factor(reef_lab[reef], levels = reef_lab), water = factor(water_lab[water], levels = water_lab),
         site = factor(site, levels = site_levels))
figS1 <- ggplot(sc, aes(water_value, reef_value, colour = site)) +
  geom_point(size = 2, alpha = 0.8) +
  facet_grid(reef ~ water, scales = "free", switch = "both") +
  scale_colour_manual(values = site_cols, labels = site_names, name = "Reef Site") +
  labs(x = NULL, y = NULL) + theme_fiji +
  theme(strip.placement = "outside", panel.border = element_rect(fill = NA, colour = "black", linewidth = 0.5))
save_fig("SuppFigure3_reef_vs_water_quality", figS1, width = 9, height = 7)
