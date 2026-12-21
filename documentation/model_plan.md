# Model plan

Decisions by the student. Nothing has been fitted yet. Written 2026-12-21.

## Predictors chosen (2026-12-21)

The student kept Claude's recommendation. The evidence is in `output/tables/q13a` to `q13e`, from `scripts/13_candidate_predictors.R`.

| Model | Target | Predictors kept | Left out (and why) |
|---|---|---|---|
| Numeric: ordinary linear regression | `unit_value_kg` (16,656 rows) | `country_name`, `unit_value_lag12`, `garment` | `month_of_year` (explains 0.05%) and `year` (r = 0.005) were not kept. Anything from the same month (weight, freight, duty, value) is not known at the start of the month. `landed_cost_kg`, `yoy_change` and `extreme_unit_value` are versions of a target. |
| Yes/no: linear probability model | `rise_5pct`, 1 = yes (12,876 rows have a value) | `country_name`, `unit_value_lag12`, `garment` | `month_of_year` (explains 0.02%) and `year` (r = -0.025) were not kept. The same exclusions as above. |

Prediction moment: the start of each month, using only information from earlier months (`proposal.md`).

## Answers to the three questions (2026-12-21)

The student asked Claude to answer them. These are Claude's answers, recorded as the plan unless the student changes them. Nothing in the data file is changed by any of them.

1. **Missing `unit_value_lag12`.** Fit the numeric model on the 12,876 rows that have a value from a year earlier, the same rows as the yes/no model. No value is filled in. The 3,780 rows without one (22.69%) stay in the data file and are not used by either model. The modeling script prints the number of rows used by each model.
2. **Countries with few rows.** Keep all 194 countries as they are, with no grouping and no recoding, since the course rule is to fit on all rows and not recode categories without approval. Coefficients for countries with few rows are expected to be unstable, so the results table shows the rows behind every country. The reference country (the one the others are compared with) is China, which has 210 rows. Combining the small countries into one "other" group would be a recode and needs the student's approval first.
3. **Skewed unit values.** No new look is needed first, because the unusual values are already counted (`extreme_unit_value`, 1,364 flagged rows in all, see `eda_plan.md` question 11). Fit the ordinary regression on the original `unit_value_kg` with all rows, and say in the report that the largest values (Canada) pull the fit. No transformation and no rows left out unless the student approves it.

## What each predictor is expected to do (written 2026-12-21, before fitting anything)

Nothing has been fitted. These expectations use only the descriptive tables already in the project (questions 3, 4, 8 and 9 in `eda_plan.md`, and `q13a` to `q13e`). The student asked Claude to write them; they are for the student to change.

**Numeric model: `unit_value_kg` (ordinary linear regression)**

| Predictor | Expected direction | One sentence |
|---|---|---|
| `unit_value_lag12` | Positive | A supplier's price for a garment tends to stay close to what it was a year earlier, so a higher value a year ago should go with a higher value now. |
| `garment` (trousers compared with T-shirts) | Small, if any; trousers slightly higher | Nothing about the two products says that one costs much more per kilogram, and the medians already in the project are close (35.29 for T-shirts, 37.87 for trousers), so I expect this to matter little. |
| `country_name` (each country compared with China) | Positive for most countries, largest for countries such as Canada | Which country supplies the goods sets the price level, and China is among the lowest-priced suppliers (3rd lowest median among the 99 countries with 30 or more rows), so most countries should come out above it. |

**Yes/no model: `rise_5pct`, 1 = unit value at least 5% above the same month a year earlier (linear probability model)**

| Predictor | Expected direction | One sentence |
|---|---|---|
| `unit_value_lag12` | Negative | The yes/no outcome compares this month with that same value, so a high value a year earlier makes a 5% rise harder and a low one makes it easier. |
| `garment` (trousers compared with T-shirts) | Close to zero; direction uncertain | I have no reason to think one garment's price rises more often than the other's, and the shares already found are close (0.4316 for T-shirts, 0.4495 for trousers). |
| `country_name` (each country compared with China) | Positive for countries whose prices have been climbing (for example Mexico, Honduras, Nicaragua) and near zero or negative for India | Some suppliers' prices have been climbing year after year and China's has been falling (question 8), so countries with a rising trend should have more rise months than China. |

These are expectations, not findings. If the fitted results go the other way, that is reported as it is.

