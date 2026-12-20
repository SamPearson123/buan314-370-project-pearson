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
