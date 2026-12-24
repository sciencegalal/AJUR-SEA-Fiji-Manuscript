# AJUR-SEA-Fiji-Manuscript

Data, R code and figures for:

> Peterlin, H. M., Meier, M., Bahr, K. D., & Good, A. M. Site-Specific Patterns of Coral Community Composition, Reef Structure, and Water Quality Across Coral Reefs in Fiji. *American Journal of Undergraduate Research* (in revision).

Data were collected during Sea Education Association cruise S317 aboard the SSV *Robert C. Seamans*, 28 July to 5 August 2024, at three reef sites in Fiji: Point Reef (PR, Savusavu), Dere Bay (DB, Koro Island) and Great Astrolabe Reef (GA, Ono Island). Research was approved by the Government of the Republic of Fiji, Ministry of Foreign Affairs (Note No. 502/2024).

## Study design in brief

- **Survey area** = two 10 m transects surveyed by one group on one day. It is the independent sampling unit for all analyses: PR n = 6, DB n = 6, GA n = 3 (total n = 15).
- **Reef variables:** live coral cover (hard + soft), Shannon-Wiener diversity (hard coral genera plus soft coral as one taxon), coral height and rugosity.
- **Water quality:** nitrate + nitrite (vanadium(III)-Griess), phosphate (molybdenum blue) and chlorophyll *a* (fluorometry).
- **Statistics:** Kruskal-Wallis tests with eta-squared(H) and bootstrap 95% confidence intervals; pairwise exact Wilcoxon rank-sum tests with Holm adjustment for variables that differ among sites. Reef variables vs water quality are shown descriptively only (Supplemental Figure 3); no correlation tests were run.

## Folder layout

```
data_raw/          Original datasheets (read by the scripts; not edited)
data_clean/        Clean tables built from data_raw/ by build_dataset.R
results/tables/    Statistics tables (made by analysis.R)
results/figures/   Figures (made by figures.R and calibration_figures.R)
build_dataset.R    data_raw/  -> data_clean/
analysis.R         data_clean/ -> results/tables/
figures.R          data_clean/ -> results/figures/ (Figures 3-6, Supplemental Figure 3)
calibration_figures.R  data_raw/ -> results/figures/ (Supplemental Figures 1-2)
DATA_LOG.md        Every correction made to the source data, with reasons
```

## How to reproduce the results

Open R in this folder and run the scripts in order:

```r
source("build_dataset.R")        # rebuild the clean tables from the original datasheets
source("analysis.R")             # Kruskal-Wallis, pairwise Wilcoxon and site means
source("figures.R")              # Figures 3-6 and Supplemental Figure 3
source("calibration_figures.R")  # Supplemental Figures 1 and 2
```

Or from a terminal: `Rscript build_dataset.R && Rscript analysis.R && Rscript figures.R && Rscript calibration_figures.R`

`build_dataset.R` overwrites `data_clean/` with identical files. To skip it, start from `analysis.R`. Figures are written as PNG (300 dpi). For TIFF, run `fig_ext <- "tiff"` before sourcing `figures.R` or `calibration_figures.R`.

**Software.** Last run with R 4.5.3 and dplyr 1.2.1, tidyr 1.3.2, readr 2.2.0, readxl 1.5.0.1, ggplot2 4.0.3 and patchwork 1.3.2. Install the packages with:

```r
install.packages(c("dplyr", "tidyr", "readr", "readxl", "ggplot2", "patchwork"))
```

## Files

### data_raw/

| File | Contents |
|---|---|
| S317_Coral_Height.xlsx | Coral height at 21 points per transect (0.5 m spacing) |
| S317_CPCe_ID_Datasheet_A.xlsx, _B.xlsx, _C.xlsx | CPCe photo-point classifications for groups A, B and C |
| S317_reef_input.xls | Water-quality results (nitrate + nitrite, phosphate, chlorophyll *a*) |
| CalcNO3_VGriess_July23Update.xlsx | Nitrate + nitrite calibration (sheet "Calibration (08hrs)") |
| CalcPO4.xls | Phosphate calibration (sheet "Standards") |

### data_clean/

| File | One row per | Notes |
|---|---|---|
| survey_areas.csv | survey area (15) | survey_area ID (e.g. PR-D1-A = Point Reef, day 1, group A), site, date, group |
| coral_height.csv | height point (21 per transect) | height_cm; `exclude` and `exclude_reason` mark data left out |
| benthic_points.csv | CPCe point | category, genus, growth_form after correction; `*_raw` columns as entered; `note` gives the correction ID |
| water_quality.csv | transect water sample (30) | see "Nitrate + nitrite" below; `po4_flag` marks the excluded phosphate value; pH and alkalinity (mmol/kg) kept for reference, not analysed |
| transect_summary.csv | transect (30) | rugosity, mean height, point counts, cover, diversity, water values |
| survey_area_summary.csv | survey area (15) | mean of each transect variable; `__n` columns give the number of transects used. **This is the table analysed in the paper.** |
| benthic_composition.csv | transect x benthic class | percentage of scored points (Figure 3A) |
| genus_composition.csv | transect x hard coral genus | percentage of hard coral points |

**Units:** cover in % of scored points; height in cm; rugosity unitless (1 = flat); nitrate + nitrite and phosphate in µmol/L; chlorophyll *a* in µg/L.

**Nitrate + nitrite.** Use `no3_no2_regression_umol_L`, which is calculated with the calibration intercept and is the column used in the paper. `no3_no2_reported_umol_L` is the original shipboard value, which subtracted the blank instead of the intercept and is 1.284 µmol/L higher. `no3_no2_detection` flags each value against the limit of detection (2.86 µmol/L) and limit of quantification (9.54 µmol/L).

**Blank cells** are data left out: coral height and rugosity for one Point Reef survey area (could not be verified against original field records; correction H1) and chlorophyll *a* for one Dere Bay survey area (missing in the source data). See DATA_LOG.md.

### results/

| File | Manuscript item |
|---|---|
| tables/table1_kruskal_wallis.csv | Supplemental Table 2 (test results) and Results text |
| tables/site_means_table.csv | Supplemental Table 2 (mean ± SE, n) and Results text |
| tables/pairwise_wilcoxon_holm.csv | Pairwise tests and Figure 4 letters |
| figures/Figure3_composition.png | Figure 3 |
| figures/Figure4_cover_diversity.png | Figure 4 |
| figures/Figure5_height_rugosity.png | Figure 5 |
| figures/Figure6_water_quality.png | Figure 6 |
| figures/SuppFigure1_nitrate_calibration.png | Supplemental Figure 1 |
| figures/SuppFigure2_phosphate_calibration.png | Supplemental Figure 2 |
| figures/SuppFigure3_reef_vs_water_quality.png | Supplemental Figure 3 |
| figures/SuppTable1_reagents.png | Supplemental Table 1 |

Figures 1 (site map) and 2 (quadrat photographs) are not made by code and are not included.

## Data corrections

The original datasheets contained entry errors, a duplicated dataset and a nitrate calculation error. All corrections are made in code by `build_dataset.R` (the files in `data_raw/` are not edited), and each one is listed in `DATA_LOG.md` with an ID (H = coral height, W = water quality, B = benthic points, S = spelling). The same IDs appear in the `note`, `exclude_reason` and `po4_flag` columns of the clean tables.

## License

Code is released under the MIT License and data, figures and tables under CC BY 4.0. See LICENSE.

## Contact

Halle M. Peterlin (hallepeterlin@gmail.com) or Alexandra M. Good (alexxgood@gmail.com).
