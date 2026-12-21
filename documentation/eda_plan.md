# Exploratory analysis plan (descriptive problem statement)

No analysis has been run. "What I expect" was written by the student on 2026-12-20, before looking at any result, and is copied in unchanged. "What I found" is blank until the analysis is run.

## Descriptive problem statement (from `proposal.md`)

A sourcing director at a mid-size U.S. apparel importer wants to **understand, before the next supplier review, how import unit value differs and has changed across supplier countries and across two garments**.

- **Outcome measure:** import unit value, USD per kg of air plus vessel shipping weight (`unit_value_kg`). The currency is not documented (see `codebook.md`).
- **Main drivers (what it is compared across):** supplier country (`country_name`), garment (`garment`) and month (`month`).
- **Supporting measures named for this version in `proposal.md`:** `weight_kg`, `freight_per_kg`, `duty_rate`.
- **Scope:** one row is one supplier country, one HS code (610910 knit cotton T-shirts or 620342 men's cotton trousers) and one month of U.S. imports. Individual countries only (194 in the data). January 2018 to September 2026. 16,656 rows.
- **Value:** shows **which suppliers have become relatively cheaper or costlier**, so the director knows which relationships to review.

## What the exploration must cover, and where it is covered

| Requirement | Sub-questions |
|---|---|
| 1. One variable at a time: center, spread, shape, unusual values, for the outcome and each main driver | 1, 2 |
| 2. Two at a time: the outcome against each main driver, with a numeric-by-numeric, a numeric-by-category and a category-by-category comparison | 3 and 4 (numeric by category), 5 (numeric by numeric), 6 (category by category) |
| 3. Three at a time: a relationship examined within groups | 9 (also 7 and 8) |
| 4. Time or place | 7, 8, 10 (time and place) |
| 5. Missing and unusual values: where they are and whether they move the results | 11 |
| 6. Correlation matrix and heat map | 12 |

## Plan

The "Serves" column quotes the words of the problem statement that each sub-question traces to. Variable names are those in `data/processed/apparel_imports_analysis.csv`. "Place" in this data is the supplier country; there is no finer location.

| # | Sub-question | Variables involved | Summary or comparison that would answer it | Chart form | Serves (words from the problem statement) | What I expect | What I found |
|---|---|---|---|---|---|---|---|
| 1 | What does import unit value look like across all rows: where is the middle, how spread out is it, how lopsided is it, and which values are unusual? (one variable) | `unit_value_kg` | Count, minimum, quartiles, median, mean, standard deviation and maximum; the number of values outside the screening range (`extreme_unit_value`) | Histogram, plus a boxplot to show the unusual values. Use a log scale on the horizontal axis only if the values are very lopsided. | "import unit value" | I'm not sure what the spread would look like but I would assume that the countries where the most imports come from will look unusual compared the rest that have a lot less. | |
| 2 | What does each main driver and each supporting measure look like on its own: how many rows per country, per garment and per month, and what are the center, spread and shape of weight, freight per kg and duty rate? (one variable at a time) | `country_name`, `garment`, `month`, `weight_kg`, `freight_per_kg`, `duty_rate` | Row counts per country (sorted), per garment and per month; for the three numbers, count, quartiles, mean, maximum and number of blanks | Horizontal bar chart of the countries with the most rows, two-bar chart for garment, line or bar chart of rows per month, and a histogram for each of the three numbers | "across supplier countries and across two garments", "supporting measures" (`weight_kg`, `freight_per_kg`, `duty_rate`) | I expect that countries that we would expect to have more imports, like mexico or china would have more fabrics/types of fabrics. | |
| 3 | How does unit value differ between T-shirts and trousers? (numeric by category) | `garment`, `unit_value_kg` | Median, mean and spread of unit value for each garment | Side-by-side boxplot, one box per garment | "across two garments" | I would expect t shirts to be higher then trousers. | |
| 4 | How does unit value differ across supplier countries? (numeric by category) | `country_name`, `unit_value_kg` | Median and spread of unit value per country, for the countries with enough rows (the cut-off is the student's decision, taken after question 2) | Horizontal boxplot or dot plot, countries sorted by median | "differs ... across supplier countries" | I'm not sure | |
| 5 | Which of weight, freight per kg and duty rate move together with unit value? (numeric by numeric) | `unit_value_kg`, `weight_kg`, `freight_per_kg`, `duty_rate` | Correlation of unit value with each of the three, and the same on the country medians | Three scatter plots against unit value (log axes if the values are very lopsided) | "how import unit value differs" (supporting measures) | I'm not sure | |
| 6 | In which countries, and for which garment, does unit value rise by 5% or more from a year earlier most often? (category by category) | `rise_5pct`, `country_name`, `garment` (12,876 rows have a year-earlier value) | Two-way tables of the share of rows with `rise_5pct` = 1: by country and by garment, with the row counts behind each | Sorted bar chart of the share by country; two-bar chart by garment | "which suppliers have become relatively ... costlier" | I'm not sure | |
| 7 | How has unit value changed from 2018 to 2026, overall and separately for T-shirts and trousers? (time, three variables) | `month`, `garment`, `unit_value_kg` | Median unit value for each month, overall and for each garment | Line chart over time, one line per garment plus the overall line | "has changed ... across two garments" | I think it will be higher | |
| 8 | How has unit value changed within each major supplier country? (place and time, three variables) | `country_name`, `year`, `unit_value_kg` | Median unit value for each country and year, for the countries with the most rows | Small-multiple line charts, one panel per country | "has changed across supplier countries" | I think the major suppliers unit values will have increased | |
| 9 | Do the relationships hold inside every group, or only overall? Do the country differences look the same for T-shirts and for trousers, and does the link between weight (or freight per kg) and unit value hold within each garment and within each major country? (three variables, within groups) | `country_name`, `garment`, `unit_value_kg`, `weight_kg`, `freight_per_kg` | Median unit value for each country and garment pair; correlation of unit value with weight and with freight per kg overall and within each group | Heatmap or grouped dot plot of country by garment; scatter plots in one panel per garment (and per major country) | "differs ... across supplier countries and across two garments" | I think they will hold inside every group | |
| 10 | Which suppliers have become relatively cheaper or costlier in the most recent 12 months compared with a year earlier? (place, time and change) | `country_name`, `month`, `yoy_change` | Median year-over-year change for each country over the latest 12 months (October 2025 to September 2026), with the number of rows behind each | Dot plot sorted from most negative to most positive change | "before the next supplier review" and "which suppliers have become relatively cheaper or costlier" | Possibly places like Vietnam | |
| 11 | Where are the missing and unusual values, and do they move the results? | `unit_value_lag12`, `yoy_change`, `rise_5pct`, `duty_rate`, `calculated_duty`, `landed_cost_kg`, `extreme_unit_value`, `charges_exceed_value`, `country_name`, `garment`, `year` | Counts and shares of blanks and of flagged rows by country, garment and year; then repeat the country medians (question 4) and monthly medians (question 7) with the flagged rows left out, and compare | Bar charts of blank and flagged shares by country and year; paired dot plot of the country medians with and without flagged rows | "how import unit value differs" (do unusual rows drive the differences) | I think they would be in the major suppliers and would move the results when left out | |
| 12 | Which numeric variables move together, and which move with the yes/no target? | Numeric columns of the processed file except `quantity_1` (all missing): the value, charge, duty and weight columns, the per-kg columns, `duty_rate`, `unit_value_lag12`, `yoy_change`, `year`, plus `rise_5pct` | Correlation matrix as a table, using rows where both values exist (the number of rows behind each pair to be noted) | Heat map of the matrix | "how import unit value differs" (which variables go with it); the starting point for the models in Part 8 | I think things like weight and price, or similar variables. | |

## Notes

- Questions 1 and 2 give the one-variable views. Questions 3 and 4 are numeric by category, 5 is numeric by numeric and 6 is category by category. Question 9 checks relationships within groups. Questions 7, 8 and 10 cover time and place. Question 11 covers missing and unusual values. Question 12 is the correlation matrix.
- Correlation shows which variables move together and does not show that one causes the other. Several columns are built from the same weight (`unit_value_kg`, `freight_per_kg` and the rest), so some of their correlation is built in. Read the matrix with that in mind.
- Question 6 uses the yes/no column `rise_5pct`, which is a flag and not an amount.
- Questions 4, 6, 8, 9 and 10 need a minimum number of rows per country. That cut-off is the student's decision, to be made after question 2.
- Weights cover air and vessel only, and the currency of the values is undocumented. Any results should say so.
- Questions 5, 9, 11 and 12 trace to the statement through its wording "how import unit value differs" and the supporting measures that `proposal.md` lists for this version.
