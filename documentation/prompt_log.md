# Prompt log

| Date | What I asked | What came back | What I did with it | How I checked it |
|---|---|---|---|---|
| [add date] | "yeah lets do all four, do i need to re run pull census and audit because you had me close R?" | Said the pull and audit do not need re-running because their results are saved as files, and supplied `scripts/03_clean.R` with the four approved cleaning steps. Files created: `scripts/03_clean.R`. | Saved the script in `scripts/` and ran it with Source in RStudio. | The script printed rows before and after each step, which are recorded in `wrangling_log.md`. It wrote `data/processed/apparel_imports_clean.csv`, `output/tables/wrangling_steps.csv` and `output/tables/clean_summary.csv`. |
| [add date] | "make sure youre not doing anything past the directions i gave you, let me know when youve reached the last direction" (followed by the printed output of `03_clean.R`) | Updated `documentation/wrangling_log.md`, `documentation/codebook.md` and this file, using the printed counts. | Replaced the three local files with the new versions. | Counts were checked by hand: 25,558 - 4,224 - 4,678 = 16,656, and 5,668 + 7,208 + 3,780 = 16,656. |
