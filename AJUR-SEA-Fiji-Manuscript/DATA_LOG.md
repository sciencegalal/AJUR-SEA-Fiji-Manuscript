# DATA_LOG — S317 Fiji reef dataset rebuild (16 Dec 2026)

Every survey-area value is now computed by `build_dataset.R` from four tables keyed by site, day, group and transect.
No value is paired by row order or position. This log lists every change made to the source data and why.

## Sources
| Clean table | Built from | Checked against |
|---|---|---|
| coral_height.csv | S317_Coral_Height.xlsx | Group height datasheets A, B, C; Master_Coral_Height_Sheet.xlsx; group A slate photos (PR days 1–2) |
| benthic_points.csv | S317_CPCe_ID_Datasheet_A/B/C.xlsx | S317_Coral_ID.xlsx (ID master): genus counts identical on every transect |
| water_quality.csv | S317_reef_input.xls | water_qual_and_structure_all_together_now.xlsx; S317-Chla-Run1.xls and Run2.xls; calc sheets |

### Group 1: build inputs (read by build_dataset.R from data_raw/)
Each copy is byte-identical (MD5 checked, 18 Dec 2026) to the original on the Desktop. Paths are inside Desktop/Personal/SEA Fiji 2024/.

| File in data_raw/ | Original |
|---|---|
| S317_Coral_Height.xlsx | Master Datasheets/S317 Coral Height.xlsx |
| S317_CPCe_ID_Datasheet_A.xlsx | S317 CPCe ID Datasheet A.xlsx (the A Watch/Datasheets copy is identical) |
| S317_CPCe_ID_Datasheet_B.xlsx | S317 CPCe ID Datasheet B.xlsx (top of folder) |
| S317_CPCe_ID_Datasheet_C.xlsx | S317 CPCe ID Datasheet C.xlsx (top of folder) |
| S317_reef_input.xls | datasheets/reef/S317_reef_input.xls |

Not used, and not identical to the files above: B Watch/Datasheets/S317 CPCe ID Datasheet B.xlsx, C Watch/Datasheets/S317 CPCe ID Datasheet C.xlsx, datasheets/S317_reef_input.xls (older, smaller).

### Group 2: cross-check files (archived by the authors; not read by the scripts and not in this repository, except the two calibration sheets in data_raw/, which calibration_figures.R reads)
| File | Used to check |
|---|---|
| S317_Coral_ID.xlsx | Coral ID master (Master Datasheets/S317 Coral ID.xlsx); genus counts matched on every transect; confirmed Dere Bay group C data |
| Master_Coral_Height_Sheet.xlsx | Coral height; second copy of the master |
| S317_Coral_Height_Datasheet_A.xlsx, _B.xlsx, _C.xlsx | Coral height; group datasheets |
| water_qual_and_structure_all_together_now.xlsx | Water-quality and structure values |
| CalcNO3_VGriess_July23Update.xlsx | Nitrate calibration (source of the W3 constants in build_dataset.R); contains 11 cell comments |
| CalcPO4.xls | Phosphate calibration |
| S317-Chla-Run1.xls, S317-Chla - Run2.xls | Chl a; Run 2 holds Great Astrolabe (label 0022A = 0052A) |
| coral cover with soft coral minus pvc - by rylie!.xlsx | Rylie's cover summary; rebuilt cover matched it |
| Fiji_Stats_OLD.csv | Old stats file, for comparison only |
| Group A coral height slate photos (A Watch/Coral Height Slates/) | PR days 1–2 heights; not copied |

Independent check: every transect value was recomputed in Python from the alternative sources above.
All 26–30 comparable values per variable matched, except one Dere Bay transect's cover (41.3 % vs 41.1 %,
one blank point counted differently; the group datasheet is followed).

## Corrections

Each correction has an ID: the letter gives the data type and the number is its order. The same IDs appear in the `note`, `exclude_reason` and `po4_flag` columns of the clean tables and in comments in build_dataset.R.

- **H** = coral height
- **W** = water quality
- **B** = benthic (CPCe photo points)
- **S** = spelling standardisation

### Summary
| ID | Correction |
|---|---|
| H1 | Point Reef day 1 group B height excluded (copy of group A's data) |
| W1 | Phosphate outlier at S317-001-1A set to missing |
| W2 | Surface "13" water stations not used (not on transects) |
| W3 | Nitrate recalculated with the calibration-line intercept |
| B1 | Hard coral with "dead coral" growth form moved to rubble/dead coral (37 points) |
| B2 | Site label filled in for Dere Bay group C (997 points) |
| B3 | Blank point marked "Not Recorded" and excluded |
| B4 | "Diploastrea Heliopora" typed in the category column, recoded to hard coral |
| B5 | Missing-photo points excluded (25 points) |
| B6 | Soft coral point recorded as *Pocillopora*, recoded to hard coral |
| B7 | *Diploastrea/Heliopora* recorded as *Diploastrea* (5 points) |
| B8 | Unidentified hard coral kept in cover, left out of diversity (5 points) |
| S1 | Genus, growth form and substrate spellings standardised |

### Details
W3 is described under "Nitrate columns" below.

| ID | Change | Records | Reason / evidence |
|---|---|---|---|
| H1 | PR day 1 group B coral height excluded (height, rugosity) | 2 transects, 42 points | Identical point-for-point to group A's PR day 1 data. Group A's values match its own slate photos; the photos filed under group B are group A's slates; no group B slates exist. Group B's cover, diversity and water samples from that day are independent and kept. |
| W1 | Phosphate at S317-001-1A set to missing | 1 value (0.870 µmol/L) | Nearly twice the highest of all other transect samples (0.061–0.489). Transect 2A (0.204) kept for that survey area. |
| W2 | Non-transect water stations ("13A/B/C") not used | 11 stations | Not paired with reef surveys. |
| B1 | Stony coral points with growth form "Dead Coral" reclassified as Rubble/Dead Coral | 37 points (20 before group C's Dere Bay points were restored, B2) | Dead coral is not live coral cover. |
| B2 | Site filled from trip day for group C's Dere Bay coral ID | 997 points (4 transects) | In group C's sheet and the ID master, only the first row of each Dere Bay transect carries the site label; the rest have date, day, transect, group, frame and point. Verified: identical in both sheets; cover reproduces the class summary (29.9, 53.7, 48.1, 63.1 %) before correction B1. |
| B3 | Blank category at one point recorded as "Not Recorded", excluded from cover denominator | 1 point (DB day 4, A, T1, frame 4, point O) | Blank in source sheet. |
| B4 | "Diploastrea Heliopora" entered as a category recoded to Stony Coral | 1 point | Entry error. |
| B6 | Point entered as Soft Coral with genus Pocillopora (branching) recoded to Stony Coral, Pocillopora | 1 point (Dere Bay) | Pocillopora is a hard coral genus; category entry error (decision 18 Dec 2026). |
| B7 | "Diploastrea Heliopora" recorded as genus Diploastrea | 5 points (Point Reef) | The CPCe code combined two genera; recorded as Diploastrea (decision 18 Dec 2026). |
| B8 | Stony coral points with no genus kept in cover, left out of diversity | 5 points (PR 2, DB 3) | Cannot be assigned to a genus. |
| B5 | Points marked "Missing Picture" excluded | 25 points (PR day 1, B, T1; one photo) | No image. |
| S1 | Spelling standardised: Seriatophora→Seriatopora, Pocillapora→Pocillopora, Stylocoeniellia→Stylocoeniella, Tubinaria→Turbinaria; Plating/plate→Plate; substrate case and typos (Tturf, Fleshy Macro Algae, Crystaline Coralline Algae→Encrusting Algae) | — | Seriatopora was split across two spellings, inflating diversity. |

## Data left out, in summary
| Data | Amount | Removed or missing | Survey areas with data |
|---|---|---|---|
| Coral height and rugosity, PR day 1, group B | 2 transects | Removed (H1) | PR height/rugosity n = 5 |
| Phosphate, S317-001-1A | 1 value | Removed (W1) | PR phosphate n = 6 (transect 2A kept) |
| Chlorophyll a, S317-004-1B and 004-2B (DB day 4, group B) | 2 samples | Missing in source: in neither fluorometer run | DB chl a n = 5 |
| Photo points | 25 (missing photo) + 1 blank | Not scorable (B3, B5) | no change |

## Decisions made (18 Dec 2026)
- **Soft coral.** Coral cover = live coral cover (`cover_live_pct`, hard + soft). Diversity = hard coral genera plus soft coral as one taxon (`diversity_H_live`). Hard-only columns are kept for reference.
- **Nitrate (W3).** Use the regression-corrected values (`no3_no2_regression_umol_L`) and report detection limits.
- **Figure 3.** Correlation heatmaps replaced by stacked bars of benthic and genus composition.
- **Correlations (20 Dec 2026).** No correlation tests. Reef variables vs water quality are shown descriptively in Supplemental Figure 3 (one point per survey area, coloured by site). Pooled correlations confound site differences; within-site n is 3–6 (Great Astrolabe cannot reach p < 0.33).
- **pH and alkalinity (20 Dec 2026).** Not tested or reported. The columns are kept in water_quality.csv for reference.

## Nitrate columns
- **Nitrate (W3).** `no3_no2_reported_umol_L` is the value from the shipboard sheet, (absorbance − blank) ÷ slope. `no3_no2_regression_umol_L` uses the calibration intercept, (absorbance − intercept) ÷ slope = reported − 1.284 µmol/L (slope 0.016013, intercept 0.073892, blank 0.053333, blank SD 0.015275; CalcNO3_VGriess_July23Update.xlsx, run 6 Aug 2024). The regression values are rounded to 4 decimals so that equal reported values stay tied. `no3_no2_detection` flags the regression value against LOD 2.86 µmol/L and LOQ 9.54 µmol/L (3× and 10× blank SD ÷ slope): 6 below LOD, 13 between LOD and LOQ, 11 quantified.

## Known gaps
- Chlorophyll a missing for Dere Bay day 4, group B (see above).
- Group B height slates: none exist for any site. PR day 2 and DB group B heights are in the group datasheet and master; GA group B heights are in the master sheet only (no duplication found; kept).
- Phosphate: one blank only, so LOD and LOQ (0.04 and 0.12 µmol/L) were estimated from the residual standard deviation of the calibration line instead of blank replicates; 5 of 30 transect samples fall below the lowest standard (0.15 µmol/L).
- Found during the Desktop search (were listed as gaps before): nutrient calibration sheets (CalcNO3_VGriess_July23Update.xlsx, CalcPO4.xls), analysis dates (nitrate 6 Aug 2024; other files saved 7 Aug 2024), Great Astrolabe chl a (S317-Chla - Run2.xls; label 0022A is 0052A).

## Definitions used in build_dataset.R
- Survey area: two 10 m transects surveyed by one group on one day (independent sampling unit).
- Rugosity: per transect, sum of Euclidean distances between 21 height points (0–1000 cm, 50 cm spacing) ÷ 1000 cm.
- Scored points: all points except shadow/PVC/tape, missing picture and not recorded.
- Coral cover: hard (stony) coral points, soft coral points, or both ÷ scored points.
- Diversity: Shannon H′ (natural log) per transect on stony coral genera (`_hard`), or stony genera plus soft coral as one taxon (`_live`).
- Survey-area value: mean of its transects with data (n transects in the `__n` columns of survey_area_summary.csv).

## Files and columns
| File | One row per | Key columns |
|---|---|---|
| survey_areas.csv | survey area (15) | survey_area (e.g. PR-D1-A), site, site_name, day, date, group |
| coral_height.csv | height point (21 per transect) | site, day, group, transect, position_cm, height_cm, exclude, exclude_reason |
| benthic_points.csv | CPCe point | site, day, group, transect, frame, point, category, genus, growth_form, note (correction applied); *_raw = as entered |
| water_quality.csv | transect water sample (30) | station, site, day, group, transect, no3_no2_reported_umol_L, no3_no2_regression_umol_L, no3_no2_detection, po4_umol_L, chla_ug_L, ph, alk (mmol/kg), po4_flag |
| transect_summary.csv | transect (30) | n_height_points, rugosity, height_cm (mean), n_points, n_valid (scored), n_hard, n_soft, cover_hard_pct, cover_soft_pct, cover_live_pct, n_genera_hard, diversity_H_hard, diversity_H_live, water columns |
| survey_area_summary.csv | survey area (15) | mean of each transect variable, with `__n` = transects used |
| benthic_composition.csv | transect × benthic class | benthic_class (hard coral, soft coral, rubble/dead coral, rock, sand, turf algae, encrusting algae, macroalgae, other), n, pct of scored points |
| genus_composition.csv | transect × hard coral genus | genus, n, pct_of_hard_coral |

Site codes: PR = Point Reef, DB = Dere Bay, GA = Great Astrolabe Reef. Groups A, B, C = watch groups.

