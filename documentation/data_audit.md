# Data audit (raw data, before cleaning)

Audit run on 2026-12-09 with `scripts/02_audit.R`, which reads `data/raw/census_imports_hs_raw.csv` without changing it. Summary tables are saved in `output/tables/audit_summary.csv` and `output/tables/audit_columns.csv`.

**What one row represents:** one country (or country grouping), one HS code (610910 knit cotton T-shirts or 620342 men's cotton trousers) and one month of U.S. imports.

| Check | Result | How it was checked | Concern or action needed |
|---|---|---|---|
| Rows and columns | 25,558 rows, 12 columns | `nrow()` and `ncol()` on the raw file, read with every column as text | None. Matches the count from the pull. |
| Row count stated on the source page | Not stated | Read the Census developer page for the endpoint | Cannot be verified against the publisher. Record the pull log instead. |
| Period covered | 2018-01 to 2026-09, 105 distinct months | Minimum, maximum and distinct count of `time` | The span from January 2018 to September 2026 is 105 months, so every month is present in the file. Per-series gaps appear only after later cleaning steps. |
| Identifier uniqueness | 0 duplicated rows on `CTY_CODE` + `I_COMMODITY` + `time` | `duplicated()` on those three columns | None. These columns identify a row. |
| Column types | All returned as text. 8 columns parse as numbers, 4 are categorical or identifier columns | Tested whether every value in each column converts to a number | Convert the 8 numeric columns to numbers in the cleaning script. |
| Missing values | 0% blank in every column | Share of empty or missing values per column | None, but see the zeros below, which stand in for missing data. |
| Quantity field `GEN_QY1_MO` | 100% zero, 1 distinct value | Share of exact zeros and distinct count | The quantity is unusable, so unit value per piece cannot be built. Use air plus vessel shipping weight and report USD per kg. The instructor accepted per kg (add the date). |
| Zero values in other measures | Zero in about 18% of rows for value and CIF, 19.9% for charges, 21.8% for calculated duty, 21.7% for dutiable value, 23.5% for air weight and 42.6% for vessel weight | Share of exact zeros per column | The API returns a row even when nothing was imported (the sampled Djibouti row is all zeros). Treat zeros as "no trade," not as measured values. |
| Rows where both weights are zero | 4,688 rows | Count of rows with air weight and vessel weight both zero | Unit value per kg cannot be computed for these rows. Drop them in cleaning and log the count. |
| Totals and groupings mixed with countries | 4,224 rows have codes that are not individual countries (for example `1XXX` North America in the sample), against 21,334 individual-country rows | Country codes tested against the pattern of four digits starting 1 to 7 | These overlap the country rows and would double-count imports. Filter to individual countries in cleaning and log the count. |
| Distinct countries | 216 country codes and 216 names, groupings included | Distinct counts of `CTY_CODE` and `CTY_NAME` | Re-count after the grouping rows are removed. |
| Two-category column | Only `I_COMMODITY` (610910 and 620342) | Distinct count of every categorical column | It has two values only because these two codes were chosen when the data was pulled. |
| Data dictionary | Every column has a label in the Census `variables.json` file | Labels read from the dictionary by the script | The labels give no units (for example "15-digit General Imports, Total Value"). Confirm units for value and weight in the Guide to International Trade Datasets before documenting them. |
| Mixed measurement bases | Value, charges and CIF are labelled "General Imports". Calculated duty and dutiable value are labelled "Imports for Consumption" | Dictionary labels for each column | Landed cost and duty rate combine two bases. State this as a limitation. |
| Shipment modes covered by weight | Only air and vessel weight are in the file | Column list | Possible concern, not yet measured: goods moved by truck or rail would not appear in weight, which could distort unit values for nearby suppliers such as Mexico. Check how Mexico compares with other suppliers after cleaning. |
| Sample rows | Five random rows (seed 1) include a grouping row and an all-zero row | `sample()` with `set.seed(1)` | Confirms the grouping and zero-trade issues above. |
