# Proposal

Decision-maker for all three versions: a sourcing director at a mid-size U.S. apparel importer. Data: U.S. Census Bureau monthly imports by HS code, cleaned in `scripts/03_clean.R` (16,656 rows, 20 columns). Units for value and weight are not given in the Census dictionary (see `codebook.md`), so "USD per kg" is an assumption that is still to be confirmed.

## Problem statements

| Version | Decision-maker | Decision or need | Outcome measure (units) | Scope (one row, population, place, period) | Value |
|---|---|---|---|---|---|
| Descriptive (what happened) | Sourcing director at a mid-size U.S. apparel importer | Understand, before the next supplier review, how import unit value differs and has changed across supplier countries and across two garments | Import unit value, USD per kg of air plus vessel shipping weight (`unit_value_kg`) | One row is one supplier country, one HS code (610910 knit cotton T-shirts or 620342 men's cotton trousers) and one month of U.S. imports. Individual countries only (194 in the cleaned data). January 2018 to September 2026. 16,656 rows. | Shows which suppliers have become relatively cheaper or costlier, so the director knows which relationships to review. |
| Predictive (what could happen) | Same | Know in advance, at the start of each month and using only information from earlier months, (a) the expected unit value for that month and (b) whether it will be at least 5% above the same month a year earlier | (a) `unit_value_kg`, USD per kg, fitted with an ordinary linear regression. (b) `rise_5pct`, 1 if unit value is at least 5% above the same month a year earlier and 0 otherwise, fitted with a linear probability model. | Same row. All 16,656 rows are used for (a). (b) uses the 12,876 rows that have a value from a year earlier. Prediction moment: the start of each month. | An early warning of price rises, so orders can be adjusted before the season is committed. |
| Prescriptive (what should be done) | Same | Decide what share of planned volume to allocate to each supplier country for a season | Expected landed cost per kg, USD per kg, to be minimized (`landed_cost_kg` = (CIF value + calculated duty) / shipping weight) | Same row, using historical landed cost by country and garment as the cost inputs. Decision variable: the share of planned volume given to each country (0 to 100%). Constraints: no country above 40% of volume, and at least three countries used. | An allocation rule that lowers cost without concentrating supply in one country. |

## Variables each version needs

- **Descriptive.** Outcome: `unit_value_kg`. Dimensions to compare across: country (`CTY_CODE`, `CTY_NAME`), garment (`I_COMMODITY`) and month (`time`). Supporting measures: `weight_kg`, `freight_per_kg`, `duty_rate`.
- **Predictive.** Outcomes: `unit_value_kg` and `rise_5pct`. Drivers known at the start of the month: `unit_value_lag12`, country, garment and the month of the year (to be created from `time`; not yet in the data). Values from earlier months other than the same month a year earlier have not been built yet. This month's weight, freight and duty are not known at the prediction moment, so they are left out.
- **Prescriptive.** Decision variable: the share of volume per country, which is a choice and not a data column. Outcome: `landed_cost_kg`. Cost inputs by country and garment: `unit_value_kg`, `freight_per_kg`, `duty_rate`.

## Viability scorecard

Instructor approvals: the original yes/no target is acceptable even though its correlations are weak, as long as the student shows the task can be done (verbal approval, 2026-12-09). Measuring the outcome per kg instead of per piece is acceptable (verbal approval, 2026-12-09).

| Criterion | Rating (pass / concern / fail) | Evidence | What would resolve a concern |
|---|---|---|---|
| Access | Concern | The data was pulled from the Census API, free of charge, and the raw file is saved (25,558 rows). Every query needs a free API key, which requires signing up with the Census Bureau. | Ask the instructor whether a free key counts as "asking permission". |
| License | Pass | The endpoint's catalog record lists CC0 (public domain): http://creativecommons.org/publicdomain/zero/1.0/. The Census Terms of Service page was not read. | Read the Terms of Service page to confirm nothing narrows the license. |
| Relevance | Pass (by instructor approval) | The quantity field is zero in every row, so unit value per piece is not available. The outcome is per kg of shipping weight, which the instructor accepted. Unit value per kg and the 5% flag are built columns, not source columns. | None. The approval was verbal, so there is no written record. |
| Granularity | Pass | One row is a country, an HS code and a month, with 0 duplicated identifiers. | None. |
| Size | Pass | 16,656 rows in the cleaned file, 12,876 of them with a value for the yes/no target. | None. |
| Variable mix | Pass | Several numeric variables (some are built from each other) and categorical variables for country, garment and month. Garment has exactly two categories, but only because two HS codes were chosen when pulling the data. | None. |
| Correlation | Pass (by instructor approval) | The yes/no target `rise_5pct` has a strongest correlation of 0.09 in absolute value, below the 0.2 benchmark. The numeric target `unit_value_kg` correlates 0.68 with `freight_per_kg` (both divide by the same weight, so part of this may be built in, not yet tested) and 0.23 with `unit_value_lag12`. | Show that the classification model can be built and reported honestly, as the instructor asked. |
| Documentation | Concern | The Census dictionary labels every column, but the labels give no units. | Confirm units for value and weight in the Census Guide to International Trade Datasets and update the codebook. |
| Provenance | Pass | The Census developer page says import statistics are compiled mainly from automated submissions to U.S. Customs' Automated Commercial Environment (ACE). The data came directly from the Census Bureau API, and the pull date is recorded in `data_provenance.md`. | None. |
| Privacy and ethics | Pass | Rows are totals by country, product and month, with no personal identifiers. | None. |
| Room to grow | Concern | Freight, duty and CIF value allow a landed cost per kg. The decision variable (share of volume per country) is not in the data, and the 40% cap and three-country minimum are the student's assumptions. Weight covers only air and vessel shipments, so goods moved by truck or rail may be understated (not yet measured). | State what is missing: supplier capacity, lead times, reliability and the importer's own contract prices. Check how Mexico compares with other suppliers. |
