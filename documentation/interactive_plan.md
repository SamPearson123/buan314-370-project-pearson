# Interactive plan for the HTML report

Plan only. Nothing in this file has been built. Written 2026-12-21.

**Decision-maker:** a sourcing director at a mid-size U.S. apparel importer (from `proposal.md`).

**Rules this plan follows (from the course and `CLAUDE.md`):** the HTML report is one hand-written file with its CSS and JavaScript inside it, no libraries loaded from the web, and every figure redrawn in the page (not pasted as an image). Colors come from `output/figure_colors.json`, so the page matches the LaTeX report. At least three views are interactive, and the page has one explorer with at least two controls that change a chart and a summary number or table. Each view uses at most about 5,000 data points.

**Where the interactions came from.** The only interaction tested so far is hover on Figure 4 (trial in `scratch/trial_fig04_hover.R`, the student confirmed it works on 2026-12-21). The interactions for the other figures below are **proposed** by Claude and are for the student to accept, change or drop.

**Figures in the report.** Six, from the five findings chosen on 2026-12-21 (see the Notes in `eda_plan.md`). The fifth finding names two pictures, the freight scatter plot (question 5) and the correlation heat map (question 12), so they are counted as two figures here. Question 10 is not a figure (every country in it has fewer than 30 rows). Questions 1 to 3, 6 and 7 are not figures.

## The plan

| Figure | Sub-question it serves | Static or interactive in the page | What the reader can do | What changes on screen | Data the page needs (from the processed file, summarized by a numbered script) | Points drawn |
|---|---|---|---|---|---|---|
| 4. Unit value by country | 4: How does unit value differ across supplier countries? | Interactive (hover) | Move the pointer over any dot | A box shows the country, its rank of 99, the median, the 25th and 75th percentile, and the rows behind them | `q04_unit_value_by_country.csv`: the 99 countries with 30 or more rows (columns: country, rows, median, 25th percentile, 75th percentile) | 99 dots, 99 bars |
| 8. Twelve major suppliers by year | 8: How has unit value changed within each major supplier country? | Static | None | Nothing. Twelve small panels, one line per country, medians 2018 to 2026 | `q08_unit_value_by_country_and_year.csv` filtered to the 12 panel countries (columns: country, year, rows, median) | 108 (12 countries by 9 years) |
| 9. T-shirts and trousers within each country | 9: Do the country differences look the same for T-shirts and for trousers? | Interactive (hover and sort buttons) | Hover over a country; choose the order of the countries: by T-shirt median, by trousers median, or by the gap between them | The box shows both medians and both row counts for that country; the vertical order of the countries changes | `q09a_unit_value_by_country_and_garment.csv` filtered to the same 99 countries as Figure 4 (columns: country, garment, rows, median) | 198 (99 countries by 2 garments) |
| 11. Country medians with and without flagged rows | 11: Do the flagged rows move the results? | Interactive (hover and one toggle) | Hover over a country; switch between "show both medians" and "show only countries that change" | The box shows the median with all rows, the median with flagged rows left out, and the rows left out; the toggle hides the countries that do not change | `q11b_country_medians_with_and_without_flagged.csv` filtered to the 99 countries (columns: country, rows all, rows without flagged, median all, median without flagged, difference). **To confirm:** the figure uses the 99 countries, as Figure 4 does, and not all 194 | 198 (99 countries by 2 medians) |
| 5. Freight per kg against unit value | 5: Which of weight, freight per kg and duty rate move together with unit value? | Static | None | Nothing. A scatter plot with log axes and the correlation printed in the caption | A fixed random sample of 4,000 rows from the rows that have both `freight_per_kg` and `unit_value_kg` (seed set in the script). The correlation in the caption is computed on all of those rows, not on the sample | 4,000 (sample; see "What is lost" below) |
| 12. Correlation heat map | 12: Which numeric variables move together, and which move with the yes/no target? | Interactive (hover) | Move the pointer over any cell | The box shows the two variable names (in plain words from the codebook), the correlation, and the number of rows behind that pair | The saved correlation matrix table and its table of row counts per pair, from the question 12 step of `10_explore.R` | At most 400 cells (the matrix is no more than about 20 by 20; exact size to be read from the saved table) |
| Explorer: unit value by country | 4 and 11, with garment (the Figure 9 split) | Interactive (see below) | Two controls | Chart and summary table (see below) | New summary table, 594 rows (see below) | 99 dots at a time |

## The explorer

**Question it answers:** for the garment and the row set I choose, which countries have the lowest and highest unit value?

| Part | Plan |
|---|---|
| Control 1: garment | Three choices: All, T-shirts, Trousers. **Starting value: All** |
| Control 2: flagged rows | Two choices: Include all rows, Leave flagged rows out. **Starting value: Include all rows** (this matches Figure 4) |
| Chart that changes | The country dot plot from Figure 4 (median per country, bar from the 25th to the 75th percentile, countries sorted by the median), redrawn for the chosen garment and row set. The panel countries keep the same dark color as in Figure 4 |
| Summary that updates | A small table showing: the median of all selected rows and the number of rows behind it; the number of countries shown; the five lowest and five highest country medians, each with its rows |
| Data needed | One new summary table with a row for each country, garment choice and row-set choice: 99 countries by 3 garment choices by 2 row-set choices = 594 rows. Columns: country, garment choice, row set, rows, 25th percentile, median, 75th percentile. A country with fewer than 30 rows under a choice is shown with a "fewer than 30 rows" mark and not dropped. Also 6 overall rows (3 garment choices by 2 row sets) for the "all selected rows" summary |
| Points drawn | At most 99 dots at a time |
| Why a reader would use it | It lets the director look at the garment they buy and ignore the flagged rows, which Figures 9 and 11 show only in fixed form |

## What is lost where the data are larger than the limit

- **Figure 5:** the processed file has 16,656 rows. Drawing all of them is over the limit of about 5,000. The plan is a fixed random sample of 4,000 rows. What is lost: about three quarters of the rows are not drawn, and a rare extreme value may be missing from the picture. The correlation printed in the caption and the row count come from all rows, so the number is not affected. The caption would say "Rows shown: 4,000 of N" where N is the number of rows with both values.
- **Explorer:** the page never needs the 16,656 rows. It uses the 594-row summary table, so nothing is sampled. What is lost: any other filter (such as month) is not available, because the summary was not computed for it.
- **Every other view** is built from summary tables, so nothing is sampled or lost beyond what the summaries already hide (individual rows).

## Checks asked for

**The reason for each interaction, in one sentence**

- Figure 4 (hover): the figure names 17 of 99 countries, and hover lets the reader identify and read the numbers for the other 82.
- Figure 9 (hover and sort): one fixed order can show only one comparison, and the sort lets the director see which countries differ most between garments, or rank by the garment they buy.
- Figure 11 (hover and toggle): most countries do not change when flagged rows are left out, so the toggle shows the countries that do change without the unchanged ones crowding the picture.
- Figure 12 (hover): the picture shows the correlation as a color only, and the row count behind each pair is not visible without hovering.
- Explorer: it lets the reader choose a garment and a row set, which would need up to six separate static figures.

**Views where the same thing could be shown as well without interaction**

- **Figure 11's toggle is the weakest.** A static version could show only the countries that change, with the unchanged count stated in the caption. Keep it interactive only if the student wants the full list of 99 available.
- **Figure 12's hover** could be replaced by printing the correlation in each cell; it would be crowded at about 20 by 20, but the row count would still be missing. Keeping the hover is reasonable.
- **Figure 8 and Figure 5 are planned as static** because their numbers can be read directly from the picture (Figure 8 has only 108 points). Hover on Figure 8 would add only the exact value and row count for a year, so it is not planned.

**Count of requirements**

- Interactive views: Figure 4, Figure 9, Figure 11, Figure 12 and the explorer, which is five. The requirement is at least three plus one explorer.
- Explorer: two controls (garment and flagged rows), both change the chart and the summary table.

**Report figures missing from the plan:** none, if the question 5 scatter plot and the question 12 heat map are two figures. If the student counts them as one figure (five in total), the course minimum of six figures would not be met, so six is the number planned. The questions on `eda_plan.md` that are not figures (1, 2, 3, 6, 7, 10) are not shown in the page, apart from the explorer, which draws on question 4 and the garment split of question 9.

## Student's answers (2026-12-21)

The student answered "yes to all" to the four questions:

1. The list of interactions above is accepted (Figures 4, 9, 11 and 12 and the explorer interactive; Figures 8 and 5 static).
2. Figure 11 uses the same 99 countries as Figure 4.
3. A fixed random sample of 4,000 rows is acceptable for Figure 5.
4. The explorer starts with garment = All and flagged rows = Include all rows.

## Addendum (2026-12-21): the model figures

The static report has three more figures than this plan covers: Figure 7 (predicted against actual unit value), Figure 8 (prediction errors against predictions) and Figure 9 (share of rows by band of predicted probability). The student accepted this plan for them ("yes"):

| Figure | Static or interactive | Data in the page | Points drawn |
|---|---|---|---|
| 7 and 8 | Static | A fixed random sample of 4,000 of the 12,876 fitted rows (`set.seed(314)`), plus the 100 rows with the largest absolute error and the rows with the highest and lowest actual value, predicted value and error (76 rows were not already in the sample) | 4,076 |
| 9 | Static | Counts of rows in each 0.05-wide band of predicted probability, for actual yes and actual no rows; no sampling | 39 bands |

What is lost in Figures 7 and 8: about two thirds of the rows are not drawn, so the dense middle of the picture is thinner than it really is; the extreme points are all drawn. The caption says how many rows are shown.

