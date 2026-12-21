# U.S. Apparel Import Unit Values: Which Suppliers Are Getting Costlier?

**Interactive report:** https://sampearson123.github.io/buan314-370-project-pearson/

**Postmortem on working with the AI assistant:** [documentation/postmortem.md](documentation/postmortem.md)

**Author:** Sam Pearson
**Course:** BUAN 314-370, University of San Diego
**Language:** R (RStudio)

An exploratory analysis and two linear regression models of U.S. import unit values by supplier country, garment and month, built so that anyone can reproduce every number and figure from the raw data with one script.

## Deliverables

| Deliverable | Link |
|---|---|
| Static report (PDF, compiled from LaTeX in Overleaf) | [report/static/main.pdf](report/static/main.pdf) |
| LaTeX source (build in Overleaf: main file `main.tex`) | [report/static/](report/static/) |
| Interactive report | [https://sampearson123.github.io/buan314-370-project-pearson/](https://sampearson123.github.io/buan314-370-project-pearson/) |
| Recorded presentation | Not recorded; the slides are linked in the next row. |
| Slides (PDF) | [presentation/slides.pdf](presentation/slides.pdf) |
| Proposal (problem statements and viability scorecard) | [documentation/proposal.md](documentation/proposal.md) |
| Postmortem on working with the AI assistant | [documentation/postmortem.md](documentation/postmortem.md) |

## The decision and the three problem statements

The decision-maker is a sourcing director at a mid-size U.S. apparel importer. One row of the data is one supplier country, one garment (HS code 610910, knit cotton T-shirts, or 620342, men's cotton trousers) and one month of U.S. imports, January 2018 to September 2026: 16,656 rows, 194 supplier countries. The unit value is import value per kilogram of shipping weight. The Census dictionary gives no currency or unit for value and weight, so "USD per kg" is an assumption that is not confirmed.

1. **Descriptive (what happened).** Before the next supplier review, understand how import unit value (`unit_value_kg`) differs and has changed across supplier countries and across the two garments, so the director knows which supplier relationships to review.
2. **Predictive (what could happen).** At the start of each month, using only information from earlier months, know (a) the expected unit value for that month, fitted with an ordinary linear regression, and (b) whether it will be at least 5% above the same month a year earlier (`rise_5pct`, 1 for yes and 0 for no), fitted with a linear probability model. Part (b) uses the 12,876 rows that have a value from a year earlier.
3. **Prescriptive (what should be done).** Decide what share of planned volume to give each supplier country for a season, to minimize expected landed cost per kg (`landed_cost_kg`), with no country above 40% of volume and at least three countries used. This statement is stated in the proposal and not modeled in this project.

The full statements, with the five parts of each, are in [documentation/proposal.md](documentation/proposal.md).

## Data

| | |
|---|---|
| Source | U.S. Census Bureau, "Time Series International Trade: Monthly U.S. Imports by Harmonized System (HS) Code" |
| Address | https://api.census.gov/data/timeseries/intltrade/imports/hs |
| License | CC0 1.0 public domain dedication (http://creativecommons.org/publicdomain/zero/1.0/). The Census Bureau's Terms of Service also apply. |
| Attribution | This product uses the Census Bureau Data API but is not endorsed or certified by the Census Bureau. (Wording to be checked against the Terms of Service page.) |
| Pulled | 2026-12-09, 210 requests (one per month and HS code), 25,558 raw rows. The Census revises earlier months each April, so a later pull can differ slightly. |
| Full record | [documentation/data_provenance.md](documentation/data_provenance.md) |

**How to obtain the data.** The raw files are written by `scripts/01_pull_census.R`, which needs a free Census API key (sign up at https://api.census.gov/data/key_signup.html). If `data/raw/census_imports_hs_raw.csv` is already in your copy of the repository, you do not need a key: the master script skips the pull and works from that file. The key is never stored in the repository. It lives only in the `.Renviron` file in your own home folder.

## Software

- **R**, version 4.6.1 (the version used for this project), and **RStudio** (any recent version).
- **R packages:** `dplyr`, `httr`, `jsonlite`, `readr`, `tibble` (all required) and `digest` (optional; used for one checksum in the provenance record). Figures use base R graphics only.
- **Exact package versions:** recorded by `scripts/17_record_versions.R` in [documentation/software_versions.txt](documentation/software_versions.txt) (and `software_versions.csv`), with the code to restore them.
- **Internet** is needed for scripts 02 and 04 (they read the Census data dictionary) and for scripts 01 and 05 when they run.

## How to run everything

1. **Install R and RStudio.**
2. **Get the project.** On GitHub choose Code, then Download ZIP, and unzip it (or clone the repository). In RStudio use File, then Open Project, or Session, then Set Working Directory, and choose the project folder.
3. **Install the packages once.** In the RStudio Console, run:
   `install.packages(c("dplyr", "httr", "jsonlite", "readr", "tibble", "digest"))`
4. **Only if `data/raw/census_imports_hs_raw.csv` is not in the folder:** get a free Census API key (link above). In the Console run `file.edit("~/.Renviron")`, add the line `CENSUS_API_KEY=your_40_character_key`, save, then choose Session, then Restart R.
5. **Run the master script.** In the Console, run `source("scripts/00_run_all.R")`. It runs every numbered script in order, prints a line as each one finishes, and ends with the total time and the list of files it wrote.

If a script fails, the master script stops, shows the last lines of that script's output and names the step.

**Expected run time:** about 20 seconds when the raw data files are already present (19.2 seconds in the timed run on 2026-12-21, which was before script 17 was added: 15 scripts run, 2 skipped, 82 files written). The two data pulls (scripts 01 and 05, about 210 requests each) add several minutes each when they run, for example in a copy that has no raw data.

## Folder map

| Folder or file | Contents |
|---|---|
| `data/raw/` | Files exactly as downloaded: the Census pull, its log, the data dictionary. Never edited. |
| `data/processed/` | Analysis-ready files written by scripts 03 and 07 (`apparel_imports_analysis.csv` is the one used for all analysis). |
| `scripts/` | Numbered scripts and the master script `00_run_all.R`. |
| `documentation/` | Proposal, data provenance, data audit, cleaning plan, codebook, wrangling log, exploration plan, interactive plan, model plan, draft interpretation, prompt log, postmortem. |
| `output/tables/` | Every summary table, model estimate, equation and prediction table, as CSV or text. |
| `output/figures/` | The figures, as PNG and PDF, drawn by the scripts. |
| `output/figure_colors.json` | The project's colors, written by `scripts/11_figure_style.R` and used by the interactive report. |
| `report/static/` | LaTeX source of the static report (`main.tex`, `sections/`, `references.bib`), the tables and numbers that script 18 writes into `generated/`, copies of the figures, and the compiled PDF. |
| `presentation/` | Slides (PDF). |
| `docs/` | The interactive report (`index.html`, hand-written; script 19 fills its marked blocks), served by GitHub Pages, and its data file (`interactive_data.json`, written by script 19). |
| `scratch/` | Throwaway trials; not part of the analysis and not tracked by git. |
| `CLAUDE.md` | The working rules for the AI assistant. |

## Script table

Run order is the order in the table. All scripts are run from the project folder. "Packages" lists the packages a script loads; scripts that load none use base R only.

| Order | Script | What it does | Reads | Writes | Packages |
|---|---|---|---|---|---|
| 0 | `00_run_all.R` | Master script: runs every numbered script below in order, each in a fresh R process (or a fresh environment if the computer cannot start one); skips 01 and 05 when their raw file already exists; reports each step, the total time and the files written. | the scripts folder | nothing of its own | none |
| 1 | `01_pull_census.R` | Pulls monthly U.S. imports for HS 610910 and 620342, January 2018 to September 2026, from the Census API (210 requests) and saves them unchanged. Refuses to overwrite an existing raw file. Needs `CENSUS_API_KEY`. | Census API | `data/raw/census_imports_hs_raw.csv`, `data/raw/census_pull_log.csv` | httr, jsonlite, dplyr, readr |
| 2 | `02_audit.R` | Read-only inspection of the raw file and the Census data dictionary; changes nothing. | raw data file; dictionary from the Census website | `output/tables/audit_summary.csv`, `output/tables/audit_columns.csv` | dplyr, readr, jsonlite, tibble |
| 3 | `03_clean.R` | First cleaning pass: removes totals and groupings, removes rows with zero air and vessel weight, builds per-kg columns and the 5% year-over-year flag. Superseded by script 07; kept because script 10 compares the two files. | raw data file | `data/processed/apparel_imports_clean.csv`, `output/tables/wrangling_steps.csv`, `output/tables/clean_summary.csv` | dplyr, readr, tibble |
| 4 | `04_provenance.R` | Downloads the data dictionary `variables.json` if absent; records addresses, date, size and checksums of the data files; replaces the auto-generated section of the provenance record. | raw data file and pull log; Census dictionary address | `data/raw/variables.json` (if absent), `documentation/data_provenance.md` (auto-generated section only) | httr, jsonlite (digest optional) |
| 5 | `05_last_update.R` | Requests the `LAST_UPDATE` field for the same months and HS codes, to settle the "Version" field of the provenance record. Skipped when its raw file exists. Needs `CENSUS_API_KEY`. | Census API | `data/raw/census_last_update_raw.csv`, `output/tables/last_update_summary.csv` | httr, jsonlite, dplyr, readr |
| 6 | `06_profile_audit.R` | Profiles every column of the raw file, listing problems with counts and example rows. Report only. | raw data file, `data/raw/variables.json` | `documentation/data_audit.md` | readr, jsonlite |
| 7 | `07_clean_plan.R` | Applies the cleaning plan approved on 2026-12-20, step by step, checking each predicted row count. Builds the analysis file. | raw data file | `data/processed/apparel_imports_analysis.csv`, `output/tables/wrangling_steps_plan.csv` | dplyr, readr, tibble |
| 8 | `08_codebook.R` | Writes the codebook: one row per column of the analysis file, with computed type, missing share and ranges, and labels quoted from the Census dictionary. | analysis file, `data/raw/variables.json` | `documentation/codebook.md` | readr, jsonlite |
| 9 | `09_validate.R` | Checks the analysis file against the codebook and the wrangling log. Prints PASS or FAIL for each test and stops if any test fails. | analysis file, raw file, `wrangling_steps_plan.csv`, codebook, wrangling log | nothing | readr |
| 10 | `10_explore.R` | One summary table per sub-question in the exploration plan, with the row count behind every statistic, plus the correlation matrix and heat map and a comparison with the file from script 03. | analysis file, codebook, `apparel_imports_clean.csv` | `output/tables/q01_...` to `q12h_...` (29 tables), `output/tables/country_selection.csv`, `output/figures/q12_correlation_heatmap.png` | readr, dplyr |
| 11 | `11_figure_style.R` | The project's figure style: palette, drawing helpers and the color-blind-safe color rules. Loaded by scripts 11a, 12, 14 and 15. When run on its own it writes the color file. | nothing | `output/figure_colors.json` | none |
| 11a | `11a_palette_check.R` | Checks the palette for color-vision deficiency (three simulated views) and saves sample figures. | nothing | `output/tables/palette_cvd_check.csv`, `output/figures/palette_sample.png` and three simulated versions | none |
| 12 | `12_figures.R` | Draws the six report figures (4, 5, 8, 9, 11, 12) with their numbers checked against the exploration results. Uses seed 314 for the 4,000-row sample in Figure 5. | analysis file, codebook | `output/figures/fig04_...` to `fig12_...` (PNG and PDF), `output/tables/fig05_sample_rows.csv` | readr, dplyr |
| 13 | `13_candidate_predictors.R` | The numbers behind the choice of predictors: correlations, group averages and how strongly the candidates go together. Fits nothing. | analysis file | `output/tables/q13a_...` to `q13e_...` (5 tables) | readr, dplyr |
| 14 | `14_model_numeric.R` | Ordinary linear regression of `unit_value_kg` on country, `unit_value_lag12` and garment, on the 12,876 rows with every value. Estimates, equation, fit, three-row hand check, two figures. | analysis file, codebook | `output/tables/q14a_...` to `q14e_...`, `output/figures/fig14a_...` and `fig14b_...` (PNG and PDF) | readr, dplyr |
| 15 | `15_model_yesno.R` | Linear probability model of `rise_5pct` on the same predictors and rows. Estimates, equation, predictions outside 0 to 1, two-by-two table at a 0.5 cutoff, share of yes rows against the average prediction, one figure. | analysis file | `output/tables/q15a_...` to `q15e_...`, `output/figures/fig15_...` (PNG and PDF) | readr, dplyr |
| 16 | `16_predict_cases.R` | Predictions from both models for three cases, flagged when a predictor value lies outside the data, with the arithmetic for one case. | analysis file | `output/tables/q16a_case_predictions.csv`, `output/tables/q16b_case_arithmetic.txt` | readr, dplyr |
| 17 | `17_record_versions.R` | Records the R version and the version of every package the scripts load (found by reading the scripts' code), and lists any package that is loaded but missing from the record. | the scripts | `documentation/software_versions.txt`, `documentation/software_versions.csv` | none |
| 18 | `18_report_inputs.R` | Builds the inputs of the static report from the saved tables: one LaTeX file of numbers (each read or computed from a table, with its source listed), the report's tables, and copies of the nine figures it uses. Reads only. | the tables, the analysis file, codebook, wrangling log, proposal | `report/static/generated/` (numbers, `numbers_sources.csv`, 9 table files), `report/static/figures/` | none |
| 19 | `19_interactive_data.R` | Builds the data for the interactive report's views (Figures 4, 8, 9, 11, 5 and 12 of the plan, the model Figures 7 to 9 of the report, and the explorer) from the analysis file as one JSON file, rounded to 4 decimals, with Figure 5 as a fixed random sample of 4,000 rows. Compares one number per view with `output/tables` and stops if any differs. Also writes the colors, numbers, tables and data into the marked blocks of `docs/index.html` and checks that the page loads nothing from the web. | the analysis file, codebook, `output/tables` (including the model tables `q14` and `q15`), `output/figure_colors.json`, `report/static/generated` | `docs/interactive_data.json`, marked blocks of `docs/index.html` | readr, dplyr, jsonlite |

Scripts that rewrite a file in `documentation/` (04, 06, 08, 17) replace only the part they generate. The wrangling log, the plans, the prompt log and the postmortem are written by hand and are never changed by a script.

## AI-use statement

<!-- Draft written by Claude from the project record. Sam: edit this so it says what you want it to say. -->

I built this project with Claude (Anthropic's chat assistant), used as my assistant while I made the decisions. Claude wrote and revised the R scripts, drafted the documentation (plans, the codebook text, the logs and this README), drafted the interpretation sentences in `documentation/interpretation_draft.md` at my request, and tested the figure and model scripts on stand-in data in its own workspace. I chose the problem statements, the data source, the cleaning steps, the supplier-country rule, the predictors and the 0.5 cutoff. I ran every script on my own computer, checked the results against the logs, approved each commit message, and ran every git command myself. Claude did not run code on my computer or push to GitHub. The working rules the assistant followed are in `CLAUDE.md`, and every prompt I gave and what it changed are recorded in `documentation/prompt_log.md`. My instructor allows AI assistance on this project.
