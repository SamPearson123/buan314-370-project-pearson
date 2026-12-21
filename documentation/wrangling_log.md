# Wrangling log

All steps are performed by `scripts/03_clean.R`, which reads `data/raw/census_imports_hs_raw.csv` and writes `data/processed/apparel_imports_clean.csv`. The raw file is never changed. Row counts come from `output/tables/wrangling_steps.csv`.

| Step | Script | What was done | Rows before | Rows after | Reason |
|---|---|---|---|---|---|
| 0 | 03_clean.R | Read the raw file and converted the 8 numeric columns from text to numbers. No rows changed. | 25,558 | 25,558 | The API returns every field as text, so the numbers must be converted before any arithmetic. |
| 1 | 03_clean.R | Removed 4,224 rows for totals and country groupings (for example North America, Asia, Total for all countries). Kept individual countries, identified by a 4-digit country code starting with 1 to 7. | 25,558 | 21,334 | Groupings overlap the individual countries, so keeping them would count the same imports more than once. Approved by the student. |
| 2 | 03_clean.R | Created `weight_kg` (air weight + vessel weight). Removed 4,678 rows where `weight_kg` is zero. | 21,334 | 16,656 | A value per kg cannot be computed without weight. The audit found 4,688 such rows across all 25,558 rows, and 10 of them were grouping rows already removed in step 1. Approved by the student. |
| 3 | 03_clean.R | Created `unit_value_kg`, `freight_per_kg`, `landed_cost_kg` and `duty_rate`. No rows removed. `duty_rate` is blank in 1,016 rows where dutiable value is zero. The rule that blanks the per-kg columns when customs value is zero affected 0 rows. | 16,656 | 16,656 | The quantity field is zero in every row, so the outcome has to be measured per kg of shipping weight (accepted by the instructor). Approved by the student. |
| 4 | 03_clean.R | Created `unit_value_lag12`, `yoy_change` and `rise_5pct`, matching each row to the same country and HS code in the same month one year earlier. No rows removed. 3,780 rows have no value from a year earlier, so these three columns are blank there. | 16,656 | 16,656 | Builds the yes/no target for the predictive problem (a rise of 5% or more year over year). Approved by the student. |

Final file: 16,656 rows, 20 columns, 194 distinct countries, 2.91 MB.

## Steps from `scripts/07_clean_plan.R` (plan approved 2026-12-20)

This script rebuilds the file from the raw data and applies the approved cleaning plan (`documentation/cleaning_plan.md`) in order. It writes `data/processed/apparel_imports_analysis.csv` (16,656 rows, 25 columns, 3.32 MB) and `output/tables/wrangling_steps_plan.csv`. Every step's count matched the plan's prediction, or fell within its "at most" limit, so the script did not stop. Steps 1 to 4 repeat the earlier `03_clean.R` steps. The earlier file `apparel_imports_clean.csv` is unchanged.

| Step | Script | What was done | Rows before | Rows after | Reason |
|---|---|---|---|---|---|
| 7.0 | 07_clean_plan.R | Read the raw file and converted the 8 measure columns from text to numbers. | 25,558 | 25,558 | The API returns text. Plan item 11 (numbers). |
| 7.1 | 07_clean_plan.R | Removed 4,224 rows for totals and country groupings. | 25,558 | 21,334 | Groupings overlap the individual countries. Plan item 1, option A, approved 2026-12-20. |
| 7.2 | 07_clean_plan.R | Created `weight_kg` (air + vessel, kg). Removed 4,678 rows where it is zero. | 21,334 | 16,656 | A value per kg cannot be computed without weight. Plan item 2, option A, approved 2026-12-20. |
| 7.3 | 07_clean_plan.R | Created `unit_value_kg`, `freight_per_kg`, `landed_cost_kg` and `duty_rate`. `duty_rate` is blank in 1,016 rows where dutiable value is 0. No rows removed. | 16,656 | 16,656 | Per-kg outcome accepted by the instructor. Plan item 8, option A. |
| 7.4 | 07_clean_plan.R | Created `unit_value_lag12`, `yoy_change` and `rise_5pct`. 3,780 rows are blank because there is no value a year earlier (rise_5pct: 5,668 yes, 7,208 no). No rows removed. | 16,656 | 16,656 | Plan item 7, option B: keep the rows and leave the three columns blank. |
| 7.5 | 07_clean_plan.R | Kept the 2 rows where calculated duty is above dutiable value. Marked `CAL_DUT_MO`, `duty_rate` and `landed_cost_kg` as missing in them (6 values). | 16,656 | 16,656 | Plan item 4, option B. Predicted at most 2 rows. |
| 7.6 | 07_clean_plan.R | Kept `GEN_QY1_MO` and marked all 16,656 values as missing. | 16,656 | 16,656 | Census says quantity is only used at the 10-digit HS level, so the zeros are not real counts. Plan item 3, option C. |
| 7.7 | 07_clean_plan.R | Added `charges_exceed_value` (71 rows marked 1) and `extreme_unit_value` (1,293 rows marked 1). No values changed. | 16,656 | 16,656 | Plan items 5 and 6, option C. Predicted at most 72 and at most 1,383. The extreme-value bounds, -223.69 to 332.26, come from all 25,558 raw rows as in the audit. |
| 7.8 | 07_clean_plan.R | Left gaps as they are. Counted 8,106 missing country-garment-months inside 212 of 346 series. | 16,656 | 16,656 | Plan item 9, option A. Count only, nothing changed. |
| 7.9 | 07_clean_plan.R | Turned the month into a date (first day of the month). Added `year`, `month_of_year` and `garment`. | 16,656 | 16,656 | Plan items 11 and 12. Garment labels are the analyst's, not official HTS names. |
| 7.10 | 07_clean_plan.R | Renamed the 12 source columns (for example `GEN_VAL_MO` to `import_value`, `time` to `month`) and reordered the columns. No values changed. | 16,656 | 16,656 | Plan item 10, option B. |
| 7.11 | 07_clean_plan.R | Ran checks for duplicates, unexpected blanks, negatives, CIF below value, other HS codes, months outside the period, and country names or codes spelled two ways. All passed. | 16,656 | 16,656 | Plan item 13, option B. |

Accounting: 25,558 raw rows - 4,224 (groupings) - 4,678 (zero weight) = 16,656 rows in `apparel_imports_analysis.csv`.

