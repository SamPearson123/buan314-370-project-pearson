# Model plan

Decisions by the student. Nothing has been fitted yet. Written 2026-12-21.

## Predictors chosen (2026-12-21)

The student kept Claude's recommendation. The evidence is in `output/tables/q13a` to `q13e`, from `scripts/13_candidate_predictors.R`.

| Model | Target | Predictors kept | Left out (and why) |
|---|---|---|---|
| Numeric: ordinary linear regression | `unit_value_kg` (16,656 rows) | `country_name`, `unit_value_lag12`, `garment` | `month_of_year` (explains 0.05%) and `year` (r = 0.005) were not kept. Anything from the same month (weight, freight, duty, value) is not known at the start of the month. `landed_cost_kg`, `yoy_change` and `extreme_unit_value` are versions of a target. |
| Yes/no: linear probability model | `rise_5pct`, 1 = yes (12,876 rows have a value) | `country_name`, `unit_value_lag12`, `garment` | `month_of_year` (explains 0.02%) and `year` (r = -0.025) were not kept. The same exclusions as above. |

Prediction moment: the start of each month, using only information from earlier months (`proposal.md`).

## Still to decide before fitting (asked on 2026-12-21, not yet answered)

1. **Missing `unit_value_lag12`:** 3,780 of 16,656 rows (22.69%) have no value. For the numeric model, fit on the 12,876 rows that have one, or approve another way to handle the rest. (The yes/no model already uses only the 12,876 rows with a value.)
2. **Countries with few rows:** the evidence used the 99 countries with 30 or more rows. The file has 194. Decide how the other countries are handled, since the course rule is to fit on all rows. For example, Norway has 9 rows with a value for `rise_5pct`.
3. **Skewed unit values:** the largest values (Canada's average is 11,366.56 against 7.99 for China) will pull an ordinary linear regression. Decide whether to look at this before fitting.
