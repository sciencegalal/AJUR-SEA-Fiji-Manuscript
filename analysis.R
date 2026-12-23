
# analysis.R
# Site comparisons and correlations on the rebuilt survey-area dataset (data_clean/survey_area_summary.csv).
# Outputs (in out_dir): table1_kruskal_wallis.csv, pairwise_wilcoxon_holm.csv, correlations_spearman.csv
# Decisions (18 Dec 2026): live coral cover (hard + soft); diversity on hard genera + soft coral as one taxon;
# nitrate from the calibration-line intercept (regression values).
suppressPackageStartupMessages({library(dplyr); library(readr); library(tidyr)})
if (!exists("data_dir")) data_dir <- "data_clean"
if (!exists("out_dir")) out_dir <- "results"
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
sa <- read_csv(file.path(data_dir, "survey_area_summary.csv"), show_col_types = FALSE) %>%
  mutate(site = factor(site, levels = c("DB","GA","PR")))
vars <- c(cover_live_pct = "Live coral cover (%)", diversity_H_live = "Coral diversity (H')",
          height_cm = "Coral height (cm)", rugosity = "Rugosity",
          no3_no2_regression_umol_L = "Nitrate + nitrite (umol/L)", po4_umol_L = "Phosphate (umol/L)",
          chla_ug_L = "Chlorophyll a (ug/L)")

eta2H <- function(H, n, k) (H - k + 1) / (n - k)
kw_one <- function(y, g) { ok <- !is.na(y); kruskal.test(y[ok], droplevels(g[ok])) }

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
         n_DB = sum(g == "DB"), n_GA = sum(g == "GA"), n_PR = sum(g == "PR"),
         H = unname(kt$statistic), df = unname(kt$parameter), p = kt$p.value,
         eta2H = unname(eta2H(kt$statistic, n, k)),
         eta2H_CI_low = unname(quantile(boot, 0.025, na.rm = TRUE)),
         eta2H_CI_high = unname(quantile(boot, 0.975, na.rm = TRUE)),
         tied_values = n - length(unique(y)))
}))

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

reef <- c("rugosity","cover_live_pct","diversity_H_live"); wq <- c("no3_no2_regression_umol_L","po4_umol_L","chla_ug_L")
cor_set <- function(d, scope) {
  res <- bind_rows(lapply(reef, function(r) bind_rows(lapply(wq, function(w) {
    ok <- !is.na(d[[r]]) & !is.na(d[[w]]); x <- d[[r]][ok]; y <- d[[w]][ok]; n <- sum(ok)
    if (n < 3 || length(unique(x)) < 2 || length(unique(y)) < 2)
      return(tibble(scope = scope, reef_variable = r, water_variable = w, n = n, rho = NA_real_, p = NA_real_, method = "not computable"))
    ties <- any(duplicated(x)) || any(duplicated(y))
    ct <- suppressWarnings(cor.test(x, y, method = "spearman", exact = !ties))
    tibble(scope = scope, reef_variable = r, water_variable = w, n = n, rho = unname(ct$estimate), p = ct$p.value,
           method = ifelse(ties, "asymptotic (ties)", "exact"))
  }))))
  res %>% mutate(p_holm = p.adjust(p, "holm"), interpretation = case_when(
    scope == "All sites" ~ "pooled across sites",
    n <= 3 ~ "reported only; n too small to interpret",
    TRUE ~ "exploratory"))
}
correlations <- bind_rows(cor_set(sa, "All sites"),
                          bind_rows(lapply(c("PR","DB","GA"), function(s) cor_set(filter(sa, site == s), s))))

write_csv(table1, file.path(out_dir, "table1_kruskal_wallis.csv"))
write_csv(pairwise, file.path(out_dir, "pairwise_wilcoxon_holm.csv"))
write_csv(correlations, file.path(out_dir, "correlations_spearman.csv"))

