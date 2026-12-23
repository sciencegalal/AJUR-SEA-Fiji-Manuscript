
# build_dataset.R
# Rebuilds the S317 Fiji reef dataset from the source sheets.
# Run from the project folder (setwd to it first). Needs packages readxl, dplyr, tidyr, readr.
# Inputs (in raw_dir): S317_Coral_Height.xlsx, S317_CPCe_ID_Datasheet_{A,B,C}.xlsx, S317_reef_input.xls
# Outputs (in out_dir): survey_areas.csv, coral_height.csv, benthic_points.csv, water_quality.csv,
#                       transect_summary.csv, survey_area_summary.csv, benthic_composition.csv, genus_composition.csv
# Every record is keyed by site, day, group and transect. Values are never paired by position or order.
suppressPackageStartupMessages({library(readxl); library(dplyr); library(tidyr); library(readr)})
if (!exists("raw_dir")) raw_dir <- "data_raw"
if (!exists("out_dir")) out_dir <- "data_clean"
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

# ---- Sampling design ----------------------------------------------------------
days <- tibble(day = 1:5,
               date = as.Date(c("2024-07-28","2024-07-29","2024-07-31","2024-08-01","2024-08-05")),
               site = c("PR","PR","DB","DB","GA"),
               site_name = c("Point Reef","Point Reef","Dere Bay","Dere Bay","Great Astrolabe Reef"))
survey_areas <- days %>% tidyr::crossing(group = c("A","B","C")) %>%
  mutate(survey_area = sprintf("%s-D%d-%s", site, day, group)) %>%
  select(survey_area, site, site_name, day, date, group)

# ---- Coral height (master sheet; one block of 8 columns per watch group) ------
h_raw <- read_excel(file.path(raw_dir, "S317_Coral_Height.xlsx"), col_names = FALSE, .name_repair = "minimal")
blocks <- c(A = 1, B = 9, C = 17)
coral_height <- bind_rows(lapply(names(blocks), function(g) {
  b <- h_raw[-(1:2), blocks[[g]] + 0:7]
  names(b) <- c("date","day","transect","site_name","site","watch","position_cm","height_cm")
  b %>% filter(!is.na(position_cm)) %>%
    transmute(site = as.character(site), day = as.integer(day), group = g,
              transect = as.integer(transect), position_cm = as.numeric(position_cm),
              height_cm = as.numeric(height_cm))
})) %>% arrange(site, day, group, transect, position_cm)

# Correction H1: PR day 1 group B heights are a copy of group A's (verified against group A's slates;
# no group B slates exist). Excluded from height and rugosity.
coral_height <- coral_height %>%
  mutate(exclude = site == "PR" & day == 1 & group == "B",
         exclude_reason = ifelse(exclude, "H1: duplicate of PR day 1 group A; no group B field record", NA))

# ---- Benthic points (group CPCe datasheets) ----------------------------------
read_cpce <- function(g) {
  d <- read_excel(file.path(raw_dir, sprintf("S317_CPCe_ID_Datasheet_%s.xlsx", g)), sheet = "DATA")[, 1:11]
  names(d) <- c("date","day","transect","site_name","site","watch","frame","point","category_raw","genus_raw","growth_form_raw")
  d %>% transmute(site = as.character(site), day = as.integer(day), group = g, transect = as.integer(transect),
                  frame = as.integer(frame), point = as.character(point),
                  category_raw, genus_raw, growth_form_raw)
}
# Site is filled from the trip day: in group C's sheet only the first row of each Dere Bay transect carries
# the site label (the other 997 rows have date, day, transect, group, frame and point but a blank site).
bp <- bind_rows(lapply(c("A","B","C"), read_cpce)) %>% filter(!is.na(day), !is.na(transect), !is.na(frame)) %>%
  select(-site) %>% left_join(days %>% select(day, site), by = "day") %>% relocate(site)

cat_map <- c("stony coral"="Stony Coral","soft coral"="Soft Coral","sponge"="Sponge",
             "fleshy macroalgae"="Fleshy Macroalgae","fleshy macro algae"="Fleshy Macroalgae",
             "encrusting algae"="Encrusting Algae","crystaline coralline algae"="Encrusting Algae",
             "sea grass"="Sea Grass","sand"="Sand","turf algae"="Turf Algae","tturf algae"="Turf Algae",
             "rock"="Rock","rubble/dead coral"="Rubble/Dead Coral","other - invertebrate"="Other - Invertebrate",
             "other - vertebrate"="Other - Vertebrate","other - shadow/pvc/tape"="Other - Shadow/PVC/Tape",
             "unknown"="Unknown","diploastrea heliopora"="Stony Coral","missing picture"="Missing Picture")
genus_map <- c("seriatophora"="Seriatopora","seriatopora"="Seriatopora","pocillapora"="Pocillopora",
               "stylocoeniellia"="Stylocoeniella","tubinaria"="Turbinaria","diploastrea heliopora"="Diploastrea",
               "dipsastrea"="Dipsastraea")
tidy_str <- function(x) { x <- tolower(trimws(as.character(x))); x[x %in% c("","na","nan")] <- NA; x }
title1 <- function(x) ifelse(is.na(x), NA, paste0(toupper(substr(x,1,1)), substr(x,2,nchar(x))))

benthic_points <- bp %>%
  mutate(c0 = tidy_str(category_raw), g0 = tidy_str(genus_raw), f0 = tidy_str(growth_form_raw),
         # Correction B4: "Diploastrea Heliopora" entered as a category -> stony coral of that genus group
         g0 = ifelse(c0 == "diploastrea heliopora" & !is.na(c0), "diploastrea heliopora", g0),
         category = ifelse(is.na(c0), "Not Recorded", unname(cat_map[c0])),  # Correction B3: blank category -> Not Recorded
         genus = ifelse(is.na(g0), NA, ifelse(g0 %in% names(genus_map), unname(genus_map[g0]), title1(g0))),
         growth_form = case_when(is.na(f0) ~ NA_character_, f0 %in% c("plate","plating") ~ "Plate", f0 == "dead coral" ~ "Dead Coral",
                                 TRUE ~ title1(f0)),
         note = NA_character_) %>%
  # Correction B1: stony coral points recorded with growth form "Dead Coral" are dead coral
  # Correction B6: one point entered as Soft Coral with genus Pocillopora (branching) -> Stony Coral, Pocillopora
  mutate(note = ifelse(category == "Soft Coral" & genus %in% "Pocillopora",
                       "B6: soft coral with genus Pocillopora -> Stony Coral", note),
         category = ifelse(!is.na(note) & grepl("^B6", note), "Stony Coral", category)) %>%
  # Correction B7: "Diploastrea Heliopora" entries recorded as Diploastrea (decision, 18 Dec 2026)
  mutate(note = ifelse(genus %in% "Diploastrea" & is.na(note), "B7: Diploastrea Heliopora recorded as Diploastrea", note)) %>%
  mutate(note = ifelse(category == "Stony Coral" & growth_form %in% "Dead Coral",
                       "B1: stony coral with growth form Dead Coral -> Rubble/Dead Coral", note),
         category = ifelse(!is.na(note) & grepl("^B1", note), "Rubble/Dead Coral", category),
         genus = ifelse(!is.na(note) & grepl("^B1", note), NA, genus)) %>%
  select(site, day, group, transect, frame, point, category, genus, growth_form, note,
         category_raw, genus_raw, growth_form_raw)

stopifnot(!any(is.na(benthic_points$category)))

# ---- Water quality (final values per station) --------------------------------
w <- read_excel(file.path(raw_dir, "S317_reef_input.xls"))
names(w) <- c("station","po4_umol_L","no3_no2_umol_L","chla_ug_L","ph","alk","notes")
w <- w %>% mutate(across(c(po4_umol_L, no3_no2_umol_L, chla_ug_L, ph, alk), ~ suppressWarnings(as.numeric(.x))))
water_quality <- w %>% filter(grepl("^S317-", station)) %>%
  tidyr::extract(station, c("day","transect","group"), "^S317-(\\d{3})-(\\d+)([ABC])$", remove = FALSE, convert = TRUE) %>%
  left_join(days %>% select(day, site), by = "day") %>%
  mutate(station_type = ifelse(transect %in% 1:2, "transect", "non-transect"),
         po4_flag = NA_character_)
# Correction W2: non-transect stations ("13") are not paired with reef surveys -> excluded
water_quality <- water_quality %>% filter(station_type == "transect")
# Correction W1: phosphate at S317-001-1A (0.87 umol/L) is 4-14x every other transect sample -> set to NA
water_quality <- water_quality %>%
  mutate(po4_flag = ifelse(station == "S317-001-1A", "W1: implausible single value (0.870) excluded", NA),
         po4_umol_L = ifelse(station == "S317-001-1A", NA, po4_umol_L)) %>%
  select(station, site, day, group, transect, no3_no2_umol_L, po4_umol_L, chla_ug_L, ph, alk, po4_flag)

# Nitrate note W3 (decision pending): the shipboard sheet (CalcNO3_VGriess_July23Update.xlsx, run 6 Aug 2024)
# computed (abs - blank) / slope. Using the calibration intercept instead gives (abs - intercept) / slope,
# i.e. reported - (intercept - blank) / slope. Detection limits from 3x and 10x the blank SD / slope.
no3_slope <- 0.016013; no3_intercept <- 0.073892; no3_blank <- 0.053333; no3_blank_sd <- 0.015275
no3_offset <- (no3_intercept - no3_blank) / no3_slope
no3_lod <- 3 * no3_blank_sd / no3_slope; no3_loq <- 10 * no3_blank_sd / no3_slope
water_quality <- water_quality %>%
  rename(no3_no2_reported_umol_L = no3_no2_umol_L) %>%
  # Rounded to 4 decimals so equal reported values stay exactly equal (tied) after the subtraction
  mutate(no3_no2_regression_umol_L = round(no3_no2_reported_umol_L - no3_offset, 4),
         no3_no2_detection = case_when(is.na(no3_no2_regression_umol_L) ~ NA_character_,
                                       no3_no2_regression_umol_L < no3_lod ~ "below LOD",
                                       no3_no2_regression_umol_L < no3_loq ~ "below LOQ",
                                       TRUE ~ "quantified")) %>%
  relocate(no3_no2_regression_umol_L, no3_no2_detection, .after = no3_no2_reported_umol_L)

# ---- Transect-level metrics ---------------------------------------------------
rug <- coral_height %>% filter(!exclude) %>% group_by(site, day, group, transect) %>%
  arrange(position_cm, .by_group = TRUE) %>%
  summarise(n_height_points = n(), span_cm = max(position_cm) - min(position_cm),
            rugosity = sum(sqrt(diff(position_cm)^2 + diff(height_cm)^2)) / (max(position_cm) - min(position_cm)),
            height_cm = mean(height_cm),
            .groups = "drop")
shannon <- function(x) { p <- table(x) / length(x); if (length(p) == 0) NA_real_ else -sum(p * log(p)) }
benth <- benthic_points %>% group_by(site, day, group, transect) %>%
  summarise(n_points = sum(!category %in% c("Missing Picture","Not Recorded")),
            n_valid = sum(!category %in% c("Missing Picture","Not Recorded","Other - Shadow/PVC/Tape")),
            n_hard = sum(category == "Stony Coral"),
            n_soft = sum(category == "Soft Coral"),
            cover_hard_pct = 100 * n_hard / n_valid,
            cover_soft_pct = 100 * n_soft / n_valid,
            cover_live_pct = 100 * (n_hard + n_soft) / n_valid,
            n_genera_hard = n_distinct(genus[category == "Stony Coral" & !is.na(genus)]),
            # Decision pending: hard-coral-only diversity vs hard genera + soft coral as one taxon
            diversity_H_hard = shannon(genus[category == "Stony Coral" & !is.na(genus)]),
            diversity_H_live = shannon(c(genus[category == "Stony Coral" & !is.na(genus)],
                                         rep("Soft coral", n_soft))),
            .groups = "drop")
transect_summary <- survey_areas %>% select(survey_area, site, day, group) %>%
  tidyr::crossing(transect = 1:2) %>%
  left_join(rug, by = c("site","day","group","transect")) %>%
  left_join(benth, by = c("site","day","group","transect")) %>%
  left_join(water_quality %>% select(site, day, group, transect, no3_no2_reported_umol_L, no3_no2_regression_umol_L,
                                     po4_umol_L, chla_ug_L, ph, alk),
            by = c("site","day","group","transect"))

# ---- Benthic and genus composition (% of scored points / % of hard coral points) --
comp_group <- c("Stony Coral"="Hard coral","Soft Coral"="Soft coral","Rubble/Dead Coral"="Rubble/dead coral",
                "Rock"="Rock","Sand"="Sand","Turf Algae"="Turf algae","Encrusting Algae"="Encrusting algae",
                "Fleshy Macroalgae"="Macroalgae")
scored <- benthic_points %>% filter(!category %in% c("Missing Picture","Not Recorded","Other - Shadow/PVC/Tape")) %>%
  mutate(benthic_class = ifelse(category %in% names(comp_group), unname(comp_group[category]), "Other"))
benthic_composition <- scored %>% count(site, day, group, transect, benthic_class) %>%
  group_by(site, day, group, transect) %>% mutate(pct = 100 * n / sum(n)) %>% ungroup() %>%
  tidyr::complete(tidyr::nesting(site, day, group, transect), benthic_class, fill = list(n = 0L, pct = 0)) %>%
  left_join(survey_areas %>% select(survey_area, site, day, group), by = c("site","day","group")) %>%
  relocate(survey_area) %>% arrange(factor(site, c("PR","DB","GA")), day, group, transect, benthic_class)
genus_composition <- scored %>% filter(category == "Stony Coral") %>%
  mutate(genus = ifelse(is.na(genus), "Unidentified", genus)) %>%
  count(site, day, group, transect, genus) %>%
  group_by(site, day, group, transect) %>% mutate(pct_of_hard_coral = 100 * n / sum(n)) %>% ungroup() %>%
  left_join(survey_areas %>% select(survey_area, site, day, group), by = c("site","day","group")) %>%
  relocate(survey_area) %>% arrange(factor(site, c("PR","DB","GA")), day, group, transect, desc(n))

# ---- Survey-area summary (mean of the two transects; n = transects used) -------
vars <- c("height_cm","rugosity","cover_hard_pct","cover_soft_pct","cover_live_pct","diversity_H_hard","diversity_H_live",
          "no3_no2_reported_umol_L","no3_no2_regression_umol_L","po4_umol_L","chla_ug_L","ph","alk")
survey_area_summary <- transect_summary %>% group_by(survey_area, site, day, group) %>%
  summarise(across(all_of(vars), list(mean = ~ if (all(is.na(.x))) NA_real_ else mean(.x, na.rm = TRUE),
                                      n = ~ sum(!is.na(.x))), .names = "{.col}__{.fn}"), .groups = "drop") %>%
  rename_with(~ sub("__mean$", "", .x)) %>%
  left_join(survey_areas %>% select(survey_area, date), by = "survey_area") %>%
  relocate(date, .after = day) %>% arrange(factor(site, c("PR","DB","GA")), day, group)

# ---- Write -------------------------------------------------------------------
write_csv(survey_areas, file.path(out_dir, "survey_areas.csv"))
write_csv(coral_height, file.path(out_dir, "coral_height.csv"), na = "")
write_csv(benthic_points, file.path(out_dir, "benthic_points.csv"), na = "")
write_csv(water_quality, file.path(out_dir, "water_quality.csv"), na = "")
write_csv(transect_summary, file.path(out_dir, "transect_summary.csv"), na = "")
write_csv(survey_area_summary, file.path(out_dir, "survey_area_summary.csv"), na = "")
write_csv(benthic_composition, file.path(out_dir, "benthic_composition.csv"), na = "")
write_csv(genus_composition, file.path(out_dir, "genus_composition.csv"), na = "")

