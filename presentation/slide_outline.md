# Slide outline: 20-minute presentation

**Audience:** the sourcing director at a mid-size U.S. apparel importer.
**Format:** a regular live presentation (no recording). Target 20:00; 18 to 22 minutes is within the buffer.
**Figures:** all from `output/figures`, the same files the report uses. Numbers are the report's (`report/static/generated/numbers.tex`).

| # | Course segment | Slide title (states the point) | Figure | Seconds |
|---|---|---|---|---|
| 0 | | Title slide | none | 0 |
| 1 | The decision and why it matters | A sourcing director must decide which supplier relationships to review first | none | 120 |
| 2 | Three problem statements | The project answers three questions, from describing prices to deciding what to do | none | 120 |
| 3 | The data | One row is one supplier country, one garment and one month: 16,656 rows from January 2018 to September 2026 | none | 120 |
| 4 | Preparing the data | Removing country totals and zero-weight rows cut 25,558 raw rows to 16,656 | none | 60 |
| 5 | Preparing the data | Unusual values were marked, not removed: 1,364 rows (8.2%) are flagged | none | 60 |
| 6 | Findings | The supplier country sets the level: medians run from 4.3 per kg for Senegal to 3,184 for Canada | `fig04_unit_value_by_country` | 60 |
| 7 | Findings | Mexico's yearly median rose from 72.8 to 235.5 while China's fell from 10.5 to 6.6 | `fig08_unit_value_by_country_year` | 60 |
| 8 | Findings | Unusual values drive some medians: Canada's falls from 3,183.9 to 84.9 without them | `fig11_flagged_rows_effect` | 60 |
| 9 | Findings | Trousers have the higher median in 61 of 80 countries, but it depends on the country | `fig09_garment_gap_by_country` | 60 |
| 10 | Findings | Unit value and freight per kg move together (0.683) while total weight does not (-0.022) | `fig05_freight_vs_unit_value` | 60 |
| 11 | Predictive models | The unit value regression explains 15.83% of the variation and is off by about 93 times the median | `fig14a_predicted_vs_actual` | 45 |
| 12 | Predictive models | The yes/no model is right for 57.83% of rows, against 55.98% for always saying "no" | `fig15_predicted_probability_by_actual` | 45 |
| 13 | Predictive models | For Mexico trousers at 157.49 a year earlier, the models predict 470.05 per kg and a 0.477 chance of a rise | none | 30 |
| 14 | Live look | Live look at the interactive report (T-shirts, with and without flagged rows) | none (the page itself) | 120 |
| 15 | Recommendation and postmortem | Review Mexico, Honduras and Nicaragua first | none | 40 |
| 16 | Recommendation and postmortem | The models are not forecasts, and the currency is undocumented | none | 30 |
| 17 | Recommendation and postmortem | Next: further predictive work and a prescriptive step | none | 30 |
| 18 | Recommendation and postmortem | Postmortem: one strong task, one that left more to be desired, what I would change (title to be written from your postmortem points) | none | 80 |

**Total: 1,200 seconds = 20:00.** By segment: decision 120, problem statements 120, data 120, preparing 120, findings 300, models 120, live 120, recommendation and postmortem 180.

## If you run long
Cut slide 10 (freight and weight, 60 seconds) first: it supports the models and does not change the recommendation. Slide 9 (garment gap) is next.

## If you run short
- Slide 8 (flagged rows): it changes how the country medians should be read, so it can take 30 to 60 seconds more.
- Slide 14: use a second explorer setting, such as trousers.
- Slide 11: add `fig14b_errors_vs_predicted`, which is not in the outline.

## Notes
- Slides 4, 5 and 13 are a few numbers in three short lines at most; `output/figures` has no figure for those ideas.
- Slide 13 uses the illustrative case (Mexico trousers). The static report still marks the three cases as illustrative; if you replace them, this slide changes.
- Slide 14 shows the page itself. Keep a local copy of `docs/index.html` open as a backup in case the network fails.
- Slide 18 needs your postmortem points.
- No slide has more than three short lines of text.
