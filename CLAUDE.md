# Standing rules for this project

This is the BUAN 314-370 course project (BUAN 314 Project PEARSON): a reproducible exploratory data analysis in R. The student is not a programmer, so explain what each script does in plain language.

## Rules

1. Never edit anything in `data/raw/`. Raw files stay exactly as downloaded.
2. Every cleaning step goes in a numbered script in `scripts/` and is logged in `documentation/wrangling_log.md`.
3. Scripts run in order from one master script. Re-running them from scratch must rebuild `data/processed/`, `output/tables/` and `output/figures/`.
4. Never write passwords or API keys into any file in this folder. Keys live in `.Renviron` outside the repository.
5. Do not guess what a column means. Quote the data dictionary, or write "undocumented."
6. Do not describe any correlation as causal.
7. Keep every file under 50 MB.
8. Do not create or change files outside this folder.
9. Log each substantive prompt and its result in `documentation/prompt_log.md`.
10. Do not write analysis code until the student asks for it.
