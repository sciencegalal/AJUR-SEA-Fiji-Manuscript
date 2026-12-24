# analysis.R
# Statistics for "Site-Specific Patterns of Coral Community Composition, Reef Structure,
# and Water Quality Across Coral Reefs in Fiji" (AJUR, in revision).
#
# Needs R packages: dplyr, readr.  Tested with R 4.4.
# Input  (in data_dir): survey_area_summary.csv  (one row per survey area, n = 15; made by build_dataset.R)
# Outputs (in out_dir): table1_kruskal_wallis.csv  (Kruskal-Wallis H, p, eta-squared(H) with bootstrap 95% CI)
#                       pairwise_wilcoxon_holm.csv (pairwise Wilcoxon rank-sum tests, Holm-adjusted)
#                       site_means_table.csv       (mean, SE, range and n per site)
#
# Reef structure vs water quality is shown descriptively only (Supplemental Figure 3, drawn by
# figures.R). No correlation tests are run: with three sites and 3-6 survey areas per site,
# pooled correlations mostly reflect differences between sites.
#
# Run from the repository folder:  Rscript analysis.R
# To use other folders, set data_dir and/or out_dir before sourcing this file.

suppressPackageStartupMessages({library(dplyr); library(readr)})
if (!exists("data_dir")) data_dir <- "data_clean"
if (!exists("out_dir"))  out_dir  <- "results/tables"
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

# ---- Data ---------------------------------------------------------------------------------
# Blank cells are data left out: Point Reef day 1 group B coral height and rugosity (could not be
# verified against original field records; correction H1 in DATA_LOG.md) and one Dere Bay
# chlorophyll a value (missing in the source data).
sa <- read_csv(file.path(data_dir, "survey_area_summary.csv"), show_col_types = FALSE) %>%
  mutate(site = factor(site, levels = c("PR", "DB", "GA")),   # Point Reef, Dere Bay, Great Astrolabe
         # Round to 6 decimals so values that are equal in the data are treated as ties
         # (averaging can leave tiny floating-point differences that would hide ties).
         across(where(is.numeric) & !c(day), ~ round(.x, 6)))

vars <- c(cover_live_pct            = "Live coral cover (%)",
          diversity_H_live          = "Coral diversity (H')",
          height_cm                 = "Coral height (cm)",
          rugosity                  = "Rugosity",
          no3_no2_regression_umol_L = "Nitrate + nitrite (umol/L)",
          po4_umol_L                = "Phosphate (umol/L)",
          chla_ug_L                 = "Chlorophyll a (ug/L)")

# ---- 1. Do the sites differ? Kruskal-Wallis -------------------------------------------------
# Effect size eta-squared(H) = (H - k + 1) / (n - k) (Tomczak & Tomczak 2014), with a 95% CI
# from 2,000 bootstrap resamples drawn within each site.
eta2H <- function(H, n, k) (H - k + 1) / (n - k)

set.seed(2024)
table1 <- bind_rows(lapply(names(vars), function(v) {
  y <- sa[[v]]; g <- sa$site; ok <- !is.na(y); y <- y[ok]; g <- droplevels(g[ok])
  kt <- kruskal.test(y, g); n <- length(y); k <- nlevels(g)
  boot <- replicate(2000, {
    yb <- unlist(lapply(levels(g), function(s) { x <- y[g == s]; x[sample.int(length(x), replace = TRUE)] }))
    gb <- factor(rep(levels(g), table(g)[levels(g)]), levels = levels(g))
    if (length(unique(yb)) < 2) NA_real_ else eta2H(suppressWarnings(kruskal.test(yb, gb))$statistic, n, k)
  })
  tibble(variable = v, label = vars[[v]],
         n_PR = sum(g == "PR"), n_DB = sum(g == "DB"), n_GA = sum(g == "GA"),
         H = unname(kt$statistic), df = unname(kt$parameter), p = kt$p.value,
         eta2H = unname(eta2H(kt$statistic, n, k)),
         eta2H_CI_low  = unname(quantile(boot, 0.025, na.rm = TRUE)),
         eta2H_CI_high = unname(quantile(boot, 0.975, na.rm = TRUE)),
         tied_values = n - length(unique(y)))
}))

# ---- 2. Which sites differ? Pairwise Wilcoxon rank-sum, Holm --------------------------------
# Only for variables with Kruskal-Wallis p < 0.05. Exact tests unless values are tied.
# Holm adjusts the three p-values within each variable. These set the letters in Figure 4.
pairwise <- bind_rows(lapply(table1$variable[table1$p < 0.05], function(v) {
  y <- sa[[v]]; g <- sa$site
  prs <- combn(levels(droplevels(g[!is.na(y)])), 2, simplify = FALSE)
  out <- bind_rows(lapply(prs, function(p) {
    a <- y[g == p[1] & !is.na(y)]; b <- y[g == p[2] & !is.na(y)]
    ties <- length(unique(c(a, b))) < length(c(a, b))
    wt <- suppressWarnings(wilcox.test(a, b, exact = !ties, correct = TRUE))
    tibble(variable = v, comparison = paste(p, collapse = " vs "), n1 = length(a), n2 = length(b),
           W = unname(wt$statistic), p_raw = wt$p.value,
           method = ifelse(ties, "normal approximation (ties)", "exact"))
  }))
  out %>% mutate(p_holm = p.adjust(p_raw, "holm"))
}))

# ---- 3. Site means for the Results text and Supplemental Table 2 ----------------------------
site_means <- bind_rows(lapply(names(vars), function(v) sa %>% filter(!is.na(.data[[v]])) %>% group_by(site) %>%
  summarise(variable = vars[[v]], n = n(), mean = mean(.data[[v]]), se = sd(.data[[v]]) / sqrt(n()),
            min = min(.data[[v]]), max = max(.data[[v]]), .groups = "drop"))) %>%
  relocate(variable) %>% arrange(factor(variable, levels = vars), site)

# ---- Save and print -----------------------------------------------------------------------
write_csv(table1,     file.path(out_dir, "table1_kruskal_wallis.csv"))
write_csv(pairwise,   file.path(out_dir, "pairwise_wilcoxon_holm.csv"))
write_csv(site_means, file.path(out_dir, "site_means_table.csv"))

print(table1 %>% select(label, n_PR, n_DB, n_GA, H, p, eta2H, eta2H_CI_low, eta2H_CI_high) %>%
        mutate(across(c(H, eta2H, eta2H_CI_low, eta2H_CI_high), ~ round(.x, 2)), p = signif(p, 2)))
print(pairwise %>% mutate(across(c(p_raw, p_holm), ~ signif(.x, 2))))
