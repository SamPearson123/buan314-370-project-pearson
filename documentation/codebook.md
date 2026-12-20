# Codebook

File: `data/processed/apparel_imports_clean.csv` (16,656 rows, 20 columns). One row is one country, one HS code and one month of U.S. imports. Descriptions of source columns are quoted from the Census data dictionary (`variables.json`). Where the dictionary gives no units, the cell says UNDOCUMENTED.

| Variable | Description | Type | Units | Allowed values or range | Source column | Derived? (formula) |
|---|---|---|---|---|---|---|
| CTY_CODE | "4-character Country Code" | text | not applicable | 4-digit codes starting 1 to 7 (individual countries, after cleaning) | CTY_CODE | No |
| CTY_NAME | "50-character Country Name" | text | not applicable | 194 distinct countries | CTY_NAME | No |
| GEN_VAL_MO | "15-digit General Imports, Total Value" | numeric | UNDOCUMENTED | Greater than 0 in the cleaned file | GEN_VAL_MO | No |
| GEN_QY1_MO | "15-digit General Imports, Quantity 1" | numeric | UNDOCUMENTED | 0 in every row, so not used | GEN_QY1_MO | No |
| GEN_CHA_MO | "15-digit General Imports, Charges" | numeric | UNDOCUMENTED | 0 or more | GEN_CHA_MO | No |
| GEN_CIF_MO | "15-digit General Imports, CIF Value" | numeric | UNDOCUMENTED | 0 or more | GEN_CIF_MO | No |
| CAL_DUT_MO | "15-digit Imports for Consumption, Calculated Duty" | numeric | UNDOCUMENTED | 0 or more | CAL_DUT_MO | No |
| DUT_VAL_MO | "15-digit Imports for Consumption, Dutiable Value" | numeric | UNDOCUMENTED | 0 or more | DUT_VAL_MO | No |
| AIR_WGT_MO | "15-digit Air Shipping Weight" | numeric | UNDOCUMENTED | 0 or more | AIR_WGT_MO | No |
| VES_WGT_MO | "15-digit Vessel Shipping Weight" | numeric | UNDOCUMENTED | 0 or more | VES_WGT_MO | No |
| time | "ISO-8601 Date/Time value" | text | year-month | 2018-01 to 2026-09 | time | No |
| I_COMMODITY | "2-, 4-, 6-, or 10-character Import Harmonized Code" | text | not applicable | 610910 or 620342. The garment names used in this project (knit cotton T-shirts and men's cotton trousers) are the analyst's labels and have not been checked against the HS schedule. | I_COMMODITY | No |
| weight_kg | Total shipping weight | numeric | UNDOCUMENTED. The column name assumes kilograms, which is not confirmed. | Greater than 0 | AIR_WGT_MO, VES_WGT_MO | Yes: AIR_WGT_MO + VES_WGT_MO |
| unit_value_kg | Import value per unit of shipping weight (the numeric outcome) | numeric | UNDOCUMENTED. Assumed USD per kg, not confirmed. | Greater than 0 | GEN_VAL_MO, weight_kg | Yes: GEN_VAL_MO / weight_kg |
| freight_per_kg | Charges per unit of shipping weight | numeric | UNDOCUMENTED. Assumed USD per kg, not confirmed. | 0 or more | GEN_CHA_MO, weight_kg | Yes: GEN_CHA_MO / weight_kg |
| landed_cost_kg | CIF value plus calculated duty, per unit of shipping weight | numeric | UNDOCUMENTED. Assumed USD per kg, not confirmed. | Greater than 0 | GEN_CIF_MO, CAL_DUT_MO, weight_kg | Yes: (GEN_CIF_MO + CAL_DUT_MO) / weight_kg. CIF is on a General Imports basis and duty on an Imports for Consumption basis. |
| duty_rate | Calculated duty as a share of dutiable value | numeric | proportion | 0 or more; blank in 1,016 rows where dutiable value is 0 | CAL_DUT_MO, DUT_VAL_MO | Yes: CAL_DUT_MO / DUT_VAL_MO |
| unit_value_lag12 | `unit_value_kg` for the same country and HS code in the same month one year earlier | numeric | same as unit_value_kg | Greater than 0; blank in 3,780 rows with no value a year earlier | unit_value_kg | Yes: value from the row with the same CTY_CODE and I_COMMODITY and the same month of the previous year |
| yoy_change | Year-over-year change in unit value | numeric | proportion | Any number above -1; blank in 3,780 rows | unit_value_kg, unit_value_lag12 | Yes: unit_value_kg / unit_value_lag12 - 1 |
| rise_5pct | Yes/no target: 1 if unit value is at least 5% above the same month a year earlier, otherwise 0 | integer (0/1) | not applicable | 1 (5,668 rows), 0 (7,208 rows), blank (3,780 rows) | yoy_change | Yes: 1 if yoy_change >= 0.05, else 0 |
