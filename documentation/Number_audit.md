# Number audit of the static report text

Scope: every section file in report/static/sections (executive summary, sections 1 to 8, Appendix C), the generated tables in report/static/generated, and the number macros in numbers.tex. Nothing in your project was changed. Source set allowed: output/tables and the wrangling log.

## How the check was done

- All 205 number macros were expanded in place, so each sentence below shows the value the reader sees.
- 148 macros were recomputed independently in Python from `data/processed/apparel_imports_analysis.csv` (medians, counts, correlations, and both regressions rebuilt from scratch with the same predictors and reference groups). The rest were read from the saved tables and compared by hand-mapped cell.
- Rounding: a value counts as matching when it equals the source rounded to the number of decimals shown (for example 3,183.93 shown as 3,184; 15.8274 shown as 15.83; p-values below 0.001 shown as "<0.001").
- The generated tables were also checked: estimates (all terms, both models) and correlations (17 rows, values and row counts) by script against the saved tables; fit, 2x2, cases and garment by reading them against the saved tables. All matched. The key-variables table has no numbers from data.
- Digits typed by hand in the sentences: only "BUAN 381" (a course number) and list formatting. No other typed digits were found.

## Result in one line

No number differs from its source beyond rounding, and the two items from the first version of this audit are fixed. Four numbers still have no source in the allowed set (list 2).

## What changed since the first version of this audit

- Predictions below 0 and above 1 (Section 5.4): the report now says 5 below zero, 1 above one, 6 in all, 0.05% of 12,876 rows (was 10, 2, 12 and 0.09%). Script 15 ignores rounding noise smaller than one billionth; the lowest (-0.893) and highest (1.013) predictions did not change. The saved table `q15b_yesno_fit_summary.csv` and my own recomputation now agree.
- "USD": the Section 5.4 slope sentences now carry the same note as Section 5.3, that USD per kg is an assumption because the currency is undocumented.
- References: the three Census references now have the year "n.d", so there are no BibTeX warnings.
- Only those four count macros changed in `numbers.tex`; every other number and table is as before.

## List 1: numbers that do not match their source

None. 148 of the 205 macros match my independent recomputation. The 57 others were read from saved tables and matched by cell, or are text (country names, dates); the five apparent differences in my recomputation have plain explanations: p-values below 0.001 are shown as "<0.001"; the slope per thousand is shown without its minus sign because the sentence says "lower"; the 6 duty values (2 rows) are counted from the cleaning log.

## List 2: numbers with no source in output/tables or the wrangling log

| Macro | Value in report | Where it comes from instead | Where used |
|---|---|---|---|
| pullDate | December 9, 2026 | data/raw/census_pull_log.csv (not in the allowed set) | 02_data, 07_limitations |
| nRequests | 210 | data/raw/census_pull_log.csv (not in the allowed set) | 02_data |
| capShare | 40% | documentation/proposal.md (the 40% concentration cap) | 08_next_steps |
| minCountries | three | documentation/proposal.md (at least three countries) | 08_next_steps |

Also without a source in the allowed set, but not numbers from data: "ten-digit code level" (Census statement quoted in the codebook), "three problem statements" and "five-part form" (course/proposal), "three predictors" (model plan; q14a shows the three kinds of term). The numbers in Appendix A (codebook: shares missing, observed ranges) come from `documentation/codebook.md`, not output/tables; I did not have your current codebook.md, so I could not recheck them. The ones I could test against the data file (194 countries, 16,656 rows, 4,224 rows removed, 2018 to 2026, 610910 and 620342) agree.

## Notes on rounding and wording (all fine, listed so you can see where I allowed for them)

- `nDutyBlank` (1,016): Log says 1,016 (step 3). The final file has 1,018 blank (q11a): the 2 extra are the rows set missing in step 5. Text says "blank in 1,016 rows where dutiable value is zero", which matches the step-3 wording.
- `nDutyBlankShare` (6.1): 6.1 is 1,018 / 16,656 (q11a). 1,016 / 16,656 also rounds to 6.1.
- `nDutyOver` (6): Report says "the 6 affected values". Matches the log (6 values in 2 rows). A reader may take 6 as rows.
- `nBelowZero` (5): Fixed since the first audit: script 15 now ignores rounding noise smaller than one billionth. Saved table and my recomputation (with the same tolerance) both give 5.
- `nAboveOne` (1): Fixed: the saved table and my recomputation both give 1 (Qatar, 1.013). Bermuda at 1.0000000000 is no longer counted.
- `nOutside` (6): 5 + 1 = 6 (was 12).
- `shareOutside` (0.05): 6 / 12,876 = 0.047%, shown as 0.05% (was 0.09%).
- `bLagYesPerThousandPts` (0.58): Slope is negative (-0.0000058); the sentence says "lower", so the sign is right.
- `pLagNum` (2.44e-27): Shown as 2.44e-27 in source; my recomputation agrees to 1%.
- `nMedianChanged` (66): 66 of the 99 countries with at least 30 rows have a different median (112 of all 194).
- `rmseOverMedian` (93): 3,399.91 / 36.39 = 93.4; rounded to 93.
- `topCountryMedian` (3,184): 3,184 from 3,183.93 (rounded).
- `uvSD` (3,292): 3,292 from 3,291.94 (rounded).
- `monthMedianFirst` (42.14): q07 row for 2018-01 (all garments).

## Every number macro: value, source file, check

| Macro | Shown | Source (table or log) | Check | Sections |
|---|---|---|---|---|
| nRows | 16,656 | q01_unit_value_summary.csv, column "Rows with a value" | matches (recomputed) | 00_summary, 02_data, 03_preparing, 04_exploratory |
| nCols | 25 | wrangling_log.md, line under step 7: "25 columns" | matches (recomputed) | 02_data |
| nCountries | 194 | q11b_country_medians_with_and_without_flagged.csv (194 rows, one per country) | matches (recomputed) | 02_data, 04_exploratory, 07_limitations |
| nMonths | 105 | q02c_rows_per_month.csv (105 rows, one per month) | matches (recomputed) | 02_data |
| firstMonth | January 2018 | q07_unit_value_by_month.csv, first row | matches (recomputed) | 00_summary, 01_business_problem, 02_data, 04_exploratory |
| lastMonth | September 2026 | q07_unit_value_by_month.csv, last row | matches (recomputed) | 00_summary, 01_business_problem, 02_data, 04_exploratory |
| firstYear | 2018 | q08_unit_value_by_country_and_year.csv, year column (min) | matches (read from table) |  |
| lastYear | 2026 | q08_unit_value_by_country_and_year.csv, year column (max) | matches (read from table) |  |
| hsTshirts | 610910 | q02b_rows_per_garment.csv, column heading | matches (read from table) | 02_data |
| hsTrousers | 620342 | q02b_rows_per_garment.csv, column heading | matches (read from table) | 02_data |
| nUsed | 12,876 | q14b_numeric_fit_summary.csv, row rows_used | matches (recomputed) | 00_summary, 03_preparing, 05_models |
| nLeftOut | 3,780 | q14b_numeric_fit_summary.csv, row rows_left_out | matches (recomputed) | 03_preparing, 05_models |
| shareLeftOut | 22.7 | q11a_blank_and_flagged_rows.csv, All rows, share blank lag12 (22.6945) | matches (recomputed) | 03_preparing, 05_models |
| lagMin | 0.658 | q16a_case_predictions.csv, flag text of Case 3 (0.657895) | matches (recomputed) | 05_models, 07_limitations |
| lagMax | 245,002 | q16a_case_predictions.csv, flag text of Case 3 (245002) | matches (recomputed) | 05_models, 07_limitations |
| nYes | 5,668 | q15e_yesno_two_by_two.csv, Sum row, Actual yes | matches (recomputed) | 03_preparing |
| nNo | 7,208 | q15e_yesno_two_by_two.csv, Sum row, Actual no | matches (recomputed) | 03_preparing |
| shareYes | 44.0 | q15b_yesno_fit_summary.csv, row share_actual_yes (0.4402) | matches (recomputed) |  |
| threshold | 5% | q15a/q15b headings ("at least 5% above") | matches (read from table) | 00_summary, 01_business_problem, 03_preparing, 04_exploratory, 05_models |
| pullDate | December 9, 2026 | NO SOURCE in allowed set | NO SOURCE in output/tables or wrangling log | 02_data, 07_limitations |
| nRequests | 210 | NO SOURCE in allowed set | NO SOURCE in output/tables or wrangling log | 02_data |
| nRaw | 25,558 | output/tables/wrangling_steps_plan.csv | matches (read from table) | 02_data, 03_preparing |
| nGroupings | 4,224 | output/tables/wrangling_steps_plan.csv | matches (read from table) | 03_preparing |
| nAfterGroupings | 21,334 | output/tables/wrangling_steps_plan.csv | matches (read from table) | 03_preparing |
| nZeroWeight | 4,678 | output/tables/wrangling_steps_plan.csv | matches (read from table) | 03_preparing, 07_limitations |
| nDutyBlank | 1,016 | output/tables/wrangling_steps_plan.csv | matches (read from table) | 03_preparing |
| nDutyOver | 6 | wrangling_steps_plan.csv, step 5, values_changed (this is 6 VALUES in 2 rows) | matches (recomputed) | 03_preparing |
| nExtreme | 1,293 | output/tables/q01_unit_value_summary.csv | matches (recomputed) | 04_exploratory |
| shareExtreme | 7.8 | output/tables/q01_unit_value_summary.csv | matches (recomputed) | 04_exploratory |
| nChargesFlag | 71 | output/tables/q11a_blank_and_flagged_rows.csv | matches (recomputed) | 03_preparing |
| nEitherFlag | 1,364 | output/tables/q11a_blank_and_flagged_rows.csv | matches (recomputed) | 00_summary, 03_preparing, 04_exploratory, 07_limitations |
| shareEitherFlag | 8.2 | output/tables/q11a_blank_and_flagged_rows.csv | matches (recomputed) | 00_summary, 03_preparing, 04_exploratory |
| nExtremeFlag | 1,293 | output/tables/q11a_blank_and_flagged_rows.csv | matches (recomputed) | 03_preparing |
| nDutyBlankShare | 6.1 | q11a_blank_and_flagged_rows.csv, All rows, share blank duty_rate (6.1119) | matches (recomputed) |  |
| loExtreme | -223.69 | q12c_correlation_matrix_all_numeric.csv, heading of extreme_unit_value | matches (read from table) | 03_preparing, 04_exploratory |
| hiExtreme | 332.26 | q12c_correlation_matrix_all_numeric.csv, heading of extreme_unit_value | matches (read from table) | 03_preparing, 04_exploratory |
| uvMin | 0.571 | output/tables/q01_unit_value_summary.csv | matches (recomputed) |  |
| uvLowerQ | 15.49 | output/tables/q01_unit_value_summary.csv | matches (recomputed) | 04_exploratory |
| uvMedian | 36.39 | output/tables/q01_unit_value_summary.csv | matches (recomputed) | 04_exploratory, 06_findings |
| uvMean | 247.38 | output/tables/q01_unit_value_summary.csv | matches (recomputed) | 04_exploratory |
| uvUpperQ | 108.51 | output/tables/q01_unit_value_summary.csv | matches (recomputed) | 04_exploratory |
| uvMax | 245,002 | output/tables/q01_unit_value_summary.csv | matches (recomputed) | 04_exploratory |
| uvSD | 3,292 | output/tables/q01_unit_value_summary.csv | matches (recomputed) | 04_exploratory |
| uvMeanRatio | 6.8 | output/tables/q01_unit_value_summary.csv (mean divided by median) | matches (recomputed) | 04_exploratory |
| nTshirts | 8,690 | output/tables/q02b_rows_per_garment.csv | matches (recomputed) | 02_data, 04_exploratory |
| nTrousers | 7,966 | output/tables/q02b_rows_per_garment.csv | matches (recomputed) | 02_data, 04_exploratory |
| shareTshirts | 52.2 | output/tables/q02b_rows_per_garment.csv | matches (recomputed) | 02_data |
| shareTrousers | 47.8 | output/tables/q02b_rows_per_garment.csv | matches (recomputed) | 02_data |
| medianTshirts | 35.29 | output/tables/q03_unit_value_by_garment.csv | matches (recomputed) | 04_exploratory |
| meanTshirts | 113.14 | output/tables/q03_unit_value_by_garment.csv | matches (recomputed) | 04_exploratory |
| maxTshirts | 35,923 | output/tables/q03_unit_value_by_garment.csv | matches (recomputed) |  |
| medianTrousers | 37.87 | output/tables/q03_unit_value_by_garment.csv | matches (recomputed) | 04_exploratory |
| meanTrousers | 393.82 | output/tables/q03_unit_value_by_garment.csv | matches (recomputed) | 04_exploratory |
| maxTrousers | 245,002 | output/tables/q03_unit_value_by_garment.csv | matches (recomputed) |  |
| minRows | 30 | output/tables/q04_unit_value_by_country.csv (column heading: Flag: fewer than N rows) | matches (read from table) | 00_summary, 04_exploratory, 07_limitations |
| nCountryFull | 99 | output/tables/q04_unit_value_by_country.csv | matches (recomputed) | 00_summary, 04_exploratory |
| nCountryFew | 95 | output/tables/q04_unit_value_by_country.csv and data/processed/apparel_imports_analysis.csv | matches (recomputed) | 04_exploratory, 07_limitations |
| topCountry | Canada | output/tables/q04_unit_value_by_country.csv | matches (recomputed) | 00_summary, 04_exploratory |
| topCountryMedian | 3,184 | output/tables/q04_unit_value_by_country.csv | matches (recomputed) | 00_summary, 04_exploratory, 06_findings |
| topCountryRows | 208 | output/tables/q04_unit_value_by_country.csv | matches (recomputed) | 04_exploratory |
| lowCountry | Senegal | output/tables/q04_unit_value_by_country.csv | matches (recomputed) | 00_summary, 04_exploratory |
| lowCountryMedian | 4.3 | output/tables/q04_unit_value_by_country.csv | matches (recomputed) | 00_summary, 04_exploratory, 06_findings |
| chinaMedian | 7.83 | output/tables/q04_unit_value_by_country.csv | matches (recomputed) | 00_summary, 04_exploratory |
| mexicoMedian | 68.74 | output/tables/q04_unit_value_by_country.csv | matches (recomputed) | 04_exploratory |
| chinaRank | 3 | output/tables/q04_unit_value_by_country.csv | matches (recomputed) |  |
| rFreight | 0.683 | output/tables/q05a_correlation_with_unit_value.csv | matches (recomputed) | 04_exploratory |
| rWeight | -0.022 | output/tables/q05a_correlation_with_unit_value.csv | matches (recomputed) | 04_exploratory |
| rDuty | 0.003 | output/tables/q05a_correlation_with_unit_value.csv | matches (recomputed) | 04_exploratory |
| nDutyPairs | 15,638 | output/tables/q05a_correlation_with_unit_value.csv | matches (recomputed) | 04_exploratory |
| nBoth | 80 | output/tables/q09a_unit_value_by_country_and_garment.csv | matches (recomputed) | 04_exploratory |
| nTrousersHigher | 61 | output/tables/q09a_unit_value_by_country_and_garment.csv | matches (recomputed) | 04_exploratory |
| nTshirtsHigher | 19 | output/tables/q09a_unit_value_by_country_and_garment.csv | matches (recomputed) | 04_exploratory |
| nDroppedBoth | 19 | output/tables/q09a_unit_value_by_country_and_garment.csv and output/tables/q04_unit_value_by_country.csv | matches (recomputed) | 04_exploratory |
| rFreightTshirts | 0.261 | output/tables/q09b_correlations_within_groups.csv | matches (recomputed) | 04_exploratory |
| rFreightRowsTshirts | 8,690 | output/tables/q09b_correlations_within_groups.csv | matches (recomputed) | 04_exploratory |
| rFreightTrousers | 0.887 | output/tables/q09b_correlations_within_groups.csv | matches (recomputed) | 04_exploratory |
| rFreightRowsTrousers | 7,966 | output/tables/q09b_correlations_within_groups.csv | matches (recomputed) | 04_exploratory |
| riseShareTshirts | 43.2 | output/tables/q06b_rise_5pct_by_garment.csv | matches (recomputed) | 04_exploratory |
| riseYesTshirts | 2,897 | output/tables/q06b_rise_5pct_by_garment.csv | matches (recomputed) | 04_exploratory |
| riseRowsTshirts | 6,712 | output/tables/q06b_rise_5pct_by_garment.csv | matches (recomputed) | 04_exploratory |
| riseShareTrousers | 45.0 | output/tables/q06b_rise_5pct_by_garment.csv | matches (recomputed) | 04_exploratory |
| riseYesTrousers | 2,771 | output/tables/q06b_rise_5pct_by_garment.csv | matches (recomputed) | 04_exploratory |
| riseRowsTrousers | 6,164 | output/tables/q06b_rise_5pct_by_garment.csv | matches (recomputed) | 04_exploratory |
| nRiseCountries | 87 | output/tables/q06a_rise_5pct_by_country.csv | matches (recomputed) | 04_exploratory |
| riseLowCountry | India | output/tables/q06a_rise_5pct_by_country.csv | matches (recomputed) | 04_exploratory |
| riseLowShare | 24.2 | output/tables/q06a_rise_5pct_by_country.csv | matches (recomputed) | 04_exploratory |
| riseLowRows | 186 | output/tables/q06a_rise_5pct_by_country.csv | matches (recomputed) | 04_exploratory |
| riseHighCountry | Ireland | output/tables/q06a_rise_5pct_by_country.csv | matches (recomputed) | 04_exploratory |
| riseHighShare | 60.4 | output/tables/q06a_rise_5pct_by_country.csv | matches (recomputed) | 04_exploratory |
| riseHighRows | 53 | output/tables/q06a_rise_5pct_by_country.csv | matches (recomputed) | 04_exploratory |
| monthMedianFirst | 42.14 | output/tables/q07_unit_value_by_month.csv | matches (recomputed) | 04_exploratory |
| monthMedianLast | 52.15 | output/tables/q07_unit_value_by_month.csv | matches (recomputed) | 04_exploratory |
| monthRowsFirst | 153 | output/tables/q07_unit_value_by_month.csv | matches (recomputed) | 04_exploratory |
| monthRowsLast | 177 | output/tables/q07_unit_value_by_month.csv | matches (recomputed) | 04_exploratory |
| yearStart | 2018 | q08, year column | matches (read from table) | 00_summary, 04_exploratory, 06_findings |
| yearEnd | 2025 | q08, year column | matches (read from table) | 00_summary, 04_exploratory, 06_findings |
| yearPartial | 2026 | q08, year column | matches (read from table) | 04_exploratory |
| mexicoStart | 72.8 | output/tables/q08_unit_value_by_country_and_year.csv | matches (recomputed) | 00_summary, 04_exploratory, 06_findings |
| mexicoEnd | 235.5 | output/tables/q08_unit_value_by_country_and_year.csv | matches (recomputed) | 00_summary, 04_exploratory, 06_findings |
| hondurasStart | 9.9 | output/tables/q08_unit_value_by_country_and_year.csv | matches (recomputed) | 04_exploratory, 06_findings |
| hondurasEnd | 15.0 | output/tables/q08_unit_value_by_country_and_year.csv | matches (recomputed) | 04_exploratory, 06_findings |
| nicaraguaStart | 9.6 | output/tables/q08_unit_value_by_country_and_year.csv | matches (recomputed) | 04_exploratory, 06_findings |
| nicaraguaEnd | 13.2 | output/tables/q08_unit_value_by_country_and_year.csv | matches (recomputed) | 04_exploratory, 06_findings |
| chinaStart | 10.5 | output/tables/q08_unit_value_by_country_and_year.csv | matches (recomputed) | 00_summary, 04_exploratory, 06_findings |
| chinaEnd | 6.6 | output/tables/q08_unit_value_by_country_and_year.csv | matches (recomputed) | 00_summary, 04_exploratory, 06_findings |
| indiaStart | 13.6 | output/tables/q08_unit_value_by_country_and_year.csv | matches (recomputed) | 04_exploratory, 06_findings |
| indiaEnd | 11.4 | output/tables/q08_unit_value_by_country_and_year.csv | matches (recomputed) | 04_exploratory, 06_findings |
| rowsPerPanelYear | 24 | output/tables/q08_unit_value_by_country_and_year.csv | matches (read from table) | 04_exploratory, 06_findings |
| nPanel | 12 | output/tables/country_selection.csv | matches (read from table) | 04_exploratory, 06_findings |
| windowMonths | 12 | NO SOURCE in allowed set | matches (read from table) | 04_exploratory, 07_limitations |
| maxRowsWindow | 24 | output/tables/q10_yoy_change_latest_12_months.csv | matches (read from table) | 04_exploratory |
| nCountriesWindow | 141 | output/tables/q10_yoy_change_latest_12_months.csv | matches (read from table) | 04_exploratory |
| nFlaggedWindow | 141 | output/tables/q10_yoy_change_latest_12_months.csv | matches (read from table) | 04_exploratory |
| nMedianChanged | 66 | output/tables/q11b_country_medians_with_and_without_flagged.csv | matches (read from table) | 04_exploratory |
| nMedianCountries | 99 | output/tables/q11b_country_medians_with_and_without_flagged.csv | matches (read from table) | 04_exploratory |
| flagAllCanada | 3,183.9 | output/tables/q11b_country_medians_with_and_without_flagged.csv | matches (read from table) | 00_summary, 04_exploratory, 06_findings |
| flagLeftCanada | 84.9 | output/tables/q11b_country_medians_with_and_without_flagged.csv | matches (read from table) | 00_summary, 04_exploratory, 06_findings |
| flagRowsAllCanada | 208 | output/tables/q11b_country_medians_with_and_without_flagged.csv | matches (read from table) | 04_exploratory |
| flagRowsLeftCanada | 4 | output/tables/q11b_country_medians_with_and_without_flagged.csv | matches (read from table) | 04_exploratory |
| flagAllMexico | 68.7 | output/tables/q11b_country_medians_with_and_without_flagged.csv | matches (read from table) | 04_exploratory |
| flagLeftMexico | 55.0 | output/tables/q11b_country_medians_with_and_without_flagged.csv | matches (read from table) | 04_exploratory |
| flagRowsAllMexico | 210 | output/tables/q11b_country_medians_with_and_without_flagged.csv | matches (read from table) | 04_exploratory |
| flagRowsLeftMexico | 175 | output/tables/q11b_country_medians_with_and_without_flagged.csv | matches (read from table) | 04_exploratory |
| rLag | 0.235 | output/tables/q12c_correlation_matrix_all_numeric.csv | matches (recomputed) | 04_exploratory |
| rLagUV | 0.235 | output/tables/q12c_correlation_matrix_all_numeric.csv | matches (read from table) |  |
| rFreightMatrix | 0.683 | output/tables/q12c_correlation_matrix_all_numeric.csv | matches (read from table) | 04_exploratory |
| riseTopVar | texttt{extreme_allowbreak{}unit_allowbreak{}value} | output/tables/q12c_correlation_matrix_all_numeric.csv | matches (read from table) | 04_exploratory |
| riseTopR | 0.17 | output/tables/q12c_correlation_matrix_all_numeric.csv | matches (read from table) |  |
| riseMaxAbs | 0.17 | output/tables/q12c_correlation_matrix_all_numeric.csv | matches (read from table) | 04_exploratory |
| nPairsMin | 12,131 | output/tables/q12d_pair_counts_all_numeric.csv | matches (read from table) | 04_exploratory |
| nPairsMax | 16,656 | output/tables/q12d_pair_counts_all_numeric.csv | matches (read from table) | 04_exploratory |
| capShare | 40% | NO SOURCE in allowed set | NO SOURCE in output/tables or wrangling log | 08_next_steps |
| minCountries | three | NO SOURCE in allowed set | NO SOURCE in output/tables or wrangling log | 08_next_steps |
| nEstimates | 123 | output/tables/q14b_numeric_fit_summary.csv | matches (recomputed) | 05_models |
| nCountryTerms | 120 | output/tables/q14b_numeric_fit_summary.csv (estimates minus intercept, lag and garment) | matches (recomputed) | 05_models |
| nCountriesUsed | 121 | output/tables/q14b_numeric_fit_summary.csv | matches (recomputed) |  |
| rsqNum | 0.1583 | output/tables/q14b_numeric_fit_summary.csv | matches (recomputed) |  |
| rsqNumPct | 15.83 | output/tables/q14b_numeric_fit_summary.csv | matches (recomputed) | 00_summary, 05_models, 06_findings |
| adjRsqNum | 0.1503 | output/tables/q14b_numeric_fit_summary.csv | matches (recomputed) |  |
| rmseNum | 3,399.91 | output/tables/q14b_numeric_fit_summary.csv | matches (recomputed) | 00_summary, 05_models, 06_findings |
| rmseOverMedian | 93 | output/tables/q14b_numeric_fit_summary.csv divided by the median in output/tables/q01_unit_value_summary.csv | matches (recomputed) | 00_summary, 06_findings |
| rsqYes | 0.0256 | output/tables/q15b_yesno_fit_summary.csv | matches (recomputed) |  |
| rsqYesPct | 2.56 | output/tables/q15b_yesno_fit_summary.csv | matches (recomputed) | 00_summary, 05_models |
| adjRsqYes | 0.0163 | output/tables/q15b_yesno_fit_summary.csv | matches (recomputed) |  |
| bInterceptNum | -151.219 | output/tables/q14a_numeric_estimates.csv | matches (recomputed) | 05_models |
| bLagNum | 0.0954 | output/tables/q14a_numeric_estimates.csv | matches (recomputed) | 05_models |
| seLagNum | 0.0088 | output/tables/q14a_numeric_estimates.csv | matches (recomputed) |  |
| bGarNum | 316.16 | output/tables/q14a_numeric_estimates.csv | matches (recomputed) | 05_models |
| seGarNum | 62.28 | output/tables/q14a_numeric_estimates.csv | matches (recomputed) |  |
| pGarNum | $<$0.001 | output/tables/q14a_numeric_estimates.csv | matches (recomputed) |  |
| pLagNum | 2.44e-27 | output/tables/q14a_numeric_estimates.csv | matches (recomputed) |  |
| bCtyNumCanada | 10,964.11 | output/tables/q14a_numeric_estimates.csv | matches (recomputed) | 05_models |
| seCtyNumCanada | 372.68 | output/tables/q14a_numeric_estimates.csv | matches (recomputed) |  |
| pCtyNumCanada | $<$0.001 | output/tables/q14a_numeric_estimates.csv | matches (read from table) |  |
| nCtyNumCanada | 182 | output/tables/q14a_numeric_estimates.csv | matches (recomputed) | 05_models |
| bCtyNumMexico | 290.08 | output/tables/q14a_numeric_estimates.csv | matches (recomputed) | 05_models |
| seCtyNumMexico | 354.26 | output/tables/q14a_numeric_estimates.csv | matches (recomputed) | 05_models |
| pCtyNumMexico | 0.4129 | output/tables/q14a_numeric_estimates.csv | matches (recomputed) |  |
| nCtyNumMexico | 186 | output/tables/q14a_numeric_estimates.csv | matches (recomputed) |  |
| bInterceptYes | 0.234 | output/tables/q15a_yesno_estimates.csv | matches (recomputed) | 05_models |
| bLagYes | -0.0000058 | output/tables/q15a_yesno_estimates.csv | matches (recomputed) | 05_models |
| seLagYes | 0.0000013 | output/tables/q15a_yesno_estimates.csv | matches (recomputed) |  |
| bGarYes | 0.0274 | output/tables/q15a_yesno_estimates.csv | matches (recomputed) | 05_models |
| seGarYes | 0.0090 | output/tables/q15a_yesno_estimates.csv | matches (recomputed) |  |
| pGarYes | 0.0023 | output/tables/q15a_yesno_estimates.csv | matches (recomputed) |  |
| pLagYes | 4.90e-06 | output/tables/q15a_yesno_estimates.csv | matches (recomputed) |  |
| bCtyYesCanada | 0.2645 | output/tables/q15a_yesno_estimates.csv | matches (recomputed) |  |
| seCtyYesCanada | 0.0537 | output/tables/q15a_yesno_estimates.csv | matches (recomputed) |  |
| pCtyYesCanada | $<$0.001 | output/tables/q15a_yesno_estimates.csv | matches (recomputed) |  |
| nCtyYesCanada | 182 | output/tables/q15a_yesno_estimates.csv | matches (recomputed) |  |
| bCtyYesMexico | 0.2165 | output/tables/q15a_yesno_estimates.csv | matches (recomputed) |  |
| seCtyYesMexico | 0.0511 | output/tables/q15a_yesno_estimates.csv | matches (recomputed) |  |
| pCtyYesMexico | $<$0.001 | output/tables/q15a_yesno_estimates.csv | matches (recomputed) |  |
| nCtyYesMexico | 186 | output/tables/q15a_yesno_estimates.csv | matches (recomputed) |  |
| bLagYesPerThousandPts | 0.58 | output/tables/q15a_yesno_estimates.csv (1,000 times the slope, in percentage points) | matches (recomputed) | 05_models |
| bGarYesPts | 2.74 | output/tables/q15a_yesno_estimates.csv (slope in percentage points) | matches (recomputed) | 05_models |
| bMexicoYesPts | 21.65 | output/tables/q15a_yesno_estimates.csv (slope in percentage points) | matches (recomputed) | 05_models |
| bIndiaYesPts | -0.53 | output/tables/q15a_yesno_estimates.csv (slope in percentage points) | matches (recomputed) |  |
| nIndiaYes | 186 | output/tables/q15a_yesno_estimates.csv | matches (recomputed) |  |
| predMin | -0.893 | output/tables/q15b_yesno_fit_summary.csv | matches (recomputed) | 05_models |
| predMax | 1.013 | output/tables/q15b_yesno_fit_summary.csv | matches (recomputed) | 05_models |
| nBelowZero | 5 | output/tables/q15b_yesno_fit_summary.csv | matches (recomputed) | 05_models |
| nAboveOne | 1 | output/tables/q15b_yesno_fit_summary.csv | matches (recomputed) | 05_models |
| shareOutside | 0.05 | output/tables/q15b_yesno_fit_summary.csv | matches (recomputed) | 05_models |
| nOutside | 6 | output/tables/q15b_yesno_fit_summary.csv | matches (recomputed) | 05_models |
| cutoff | 0.5 | output/tables/q15b_yesno_fit_summary.csv | matches (read from table) | 05_models |
| nCorrect | 7,446 | output/tables/q15e_yesno_two_by_two.csv | matches (recomputed) | 05_models |
| shareCorrect | 57.83 | output/tables/q15e_yesno_two_by_two.csv | matches (recomputed) | 00_summary, 05_models, 06_findings |
| shareAlwaysNo | 55.98 | output/tables/q15e_yesno_two_by_two.csv | matches (recomputed) | 00_summary, 05_models, 06_findings |
| nAlwaysNo | 7,208 | output/tables/q15e_yesno_two_by_two.csv | matches (recomputed) | 05_models |
| nPredYes | 2,390 | output/tables/q15e_yesno_two_by_two.csv | matches (recomputed) | 05_models |
| nPredYesRight | 1,314 | output/tables/q15e_yesno_two_by_two.csv | matches (recomputed) | 05_models |
| caseOneLag | 157.49 | output/tables/q16a_case_predictions.csv | matches (recomputed) |  |
| caseOneNum | 470.05 | output/tables/q16a_case_predictions.csv | matches (recomputed) |  |
| caseOneYes | 0.477 | output/tables/q16a_case_predictions.csv | matches (recomputed) |  |
| caseOneRows | 186 | output/tables/q16a_case_predictions.csv | matches (recomputed) |  |
| caseTwoLag | 10.47 | output/tables/q16a_case_predictions.csv | matches (recomputed) |  |
| caseTwoNum | -150.22 | output/tables/q16a_case_predictions.csv | matches (recomputed) |  |
| caseTwoYes | 0.234 | output/tables/q16a_case_predictions.csv | matches (recomputed) |  |
| caseTwoRows | 186 | output/tables/q16a_case_predictions.csv | matches (recomputed) |  |
| caseThreeLag | 500,000 | output/tables/q16a_case_predictions.csv | matches (recomputed) | 05_models |
| caseThreeNum | 47,566.76 | output/tables/q16a_case_predictions.csv | matches (recomputed) | 05_models |
| caseThreeYes | -2.570 | output/tables/q16a_case_predictions.csv | matches (recomputed) | 05_models |
| caseThreeRows | 186 | output/tables/q16a_case_predictions.csv | matches (recomputed) |  |
| nPanelShown | 11 | output/tables/country_selection.csv (panel countries other than China) | matches (read from table) | 05_models |

## Every sentence with a number

Each macro appears as `value [name]`; look the name up in the table above for its source.


### 00_summary

- The data are Census Bureau monthly import records: **16,656** [nRows] rows, one for each supplier country, garment and month from **January 2018** [firstMonth] to **September 2026** [lastMonth].
- Among the **99** [nCountryFull] countries with at least **30** [minRows] rows, the median runs from **4.3** [lowCountryMedian] per kg for **Senegal** [lowCountry] to **3,184** [topCountryMedian] for **Canada** [topCountry]; China, at **7.83** [chinaMedian], is third lowest.
- Mexico's yearly median rose from **72.8** [mexicoStart] in **2018** [yearStart] to **235.5** [mexicoEnd] in **2025** [yearEnd], while China's fell from **10.5** [chinaStart] to **6.6** [chinaEnd].
- Third, unusual values drive some country medians: leaving out the **1,364** [nEitherFlag] flagged rows (**8.2** [shareEitherFlag]%) cuts Canada's median from **3,183.9** [flagAllCanada] to **84.9** [flagLeftCanada].
- The regression for unit value explains **15.83** [rsqNumPct]% of the variation, and its typical error, **3,399.91** [rmseNum] per kg, is about **93** [rmseOverMedian] times the overall median.
- The yes/no model for a rise of **5%** [threshold] or more explains **2.56** [rsqYesPct]% and classifies **57.83** [shareCorrect]% of rows correctly, against **55.98** [shareAlwaysNo]% for always answering "no".
- Both were judged on the **12,876** [nUsed] rows they were fitted on.

### 01_business_problem

- One row is one supplier country, one garment and one month of U.S. imports, from **January 2018** [firstMonth] to **September 2026** [lastMonth].
- Know, at the start of each month and using only earlier months, (a) the expected unit value for that month and (b) whether it will be **5%** [threshold] or more above the same month a year earlier.

### 02_data

- The data were pulled from the Census Bureau's data interface on **December 9, 2026** [pullDate] in **210** [nRequests] requests, one for each month and garment code, and combined without changing any value into a raw file of **25,558** [nRaw] rows.
- The two garments are knit cotton T-shirts (HS code **610910** [hsTshirts]) and men's cotton trousers (HS code **620342** [hsTrousers]).
- The analysis file has **16,656** [nRows] rows and **25** [nCols] columns, covering **194** [nCountries] supplier countries and **105** [nMonths] months from **January 2018** [firstMonth] to **September 2026** [lastMonth].
- There are **8,690** [nTshirts] T-shirt rows (**52.2** [shareTshirts]%) and **7,966** [nTrousers] trousers rows (**47.8** [shareTrousers]%).

### 03_preparing

- -  Remove totals and country groupings (**4,224** [nGroupings] rows).
- Rows go from **25,558** [nRaw] to **21,334** [nAfterGroupings].
- -  Remove rows with zero shipping weight (**4,678** [nZeroWeight] rows).
- Rows go from **21,334** [nAfterGroupings] to **16,656** [nRows], the file used in everything that follows.
- The duty rate is blank in **1,016** [nDutyBlank] rows where dutiable value is zero.
- Of all rows, **3,780** [nLeftOut] (**22.7** [shareLeftOut]%) have no such value, so the three columns built from it are left blank there.
- Of the other **12,876** [nUsed] rows, **5,668** [nYes] are a rise of **5%** [threshold] or more and **7,208** [nNo] are not.
- **1,293** [nExtremeFlag] rows have a unit value outside the screening range of **-223.69** [loExtreme] to **332.26** [hiExtreme], and **71** [nChargesFlag] rows have charges above the import value; **1,364** [nEitherFlag] rows (**8.2** [shareEitherFlag]%) have at least one of the two.
- Rows where calculated duty is above dutiable value are kept, and the **6** [nDutyOver] affected values are marked missing.

### 04_exploratory

- Countries are shown only when they have at least **30** [minRows] rows in the comparison (**99** [nCountryFull] of the **194** [nCountries] countries; **95** [nCountryFew] have fewer).
- Across all **16,656** [nRows] rows the median unit value is **36.39** [uvMedian] per kg and the middle half runs from **15.49** [uvLowerQ] to **108.51** [uvUpperQ].
- The mean is **247.38** [uvMean], about **6.8** [uvMeanRatio] times the median, and the maximum is **245,002** [uvMax] (standard deviation **3,292** [uvSD]).
- The distribution is therefore very lopsided: **1,293** [nExtreme] rows (**7.8** [shareExtreme]%) fall outside the screening range of **-223.69** [loExtreme] to **332.26** [hiExtreme].
- T-shirts have a median of **35.29** [medianTshirts] (**8,690** [nTshirts] rows) and trousers **37.87** [medianTrousers] (**7,966** [nTrousers] rows).
- The means are **113.14** [meanTshirts] and **393.82** [meanTrousers], so a few very large trousers values pull the trousers mean far above its median.
- Figure  shows the median and the middle half of unit value for each of the **99** [nCountryFull] countries.
- Medians run from **4.3** [lowCountryMedian] for **Senegal** [lowCountry] to **3,184** [topCountryMedian] for **Canada** [topCountry] (**208** [topCountryRows] rows).
- China's median is **7.83** [chinaMedian], the third lowest, and Mexico's is **68.74** [mexicoMedian].
- [figure caption] Median unit value by supplier country, for the countries with at least **30** [minRows] rows.
- Bars show the lower to upper quartile; dark points are the **12** [nPanel] panel countries of Figure .
- Figure  splits the medians by garment for the **80** [nBoth] countries that have at least **30** [minRows] rows for both garments.
- Trousers have the higher median in **61** [nTrousersHigher] of them and T-shirts in **19** [nTshirtsHigher]; **19** [nDroppedBoth] countries are left out because one garment has too few rows.
- They move together (correlation **0.683** [rFreight], **16,656** [nRows] rows), while unit value barely moves with total weight (**-0.022** [rWeight], **16,656** [nRows] rows) or duty rate (**0.003** [rDuty], **15,638** [nDutyPairs] rows).
- The link to freight is not the same in both garments: the correlation is **0.261** [rFreightTshirts] for T-shirts (**8,690** [rFreightRowsTshirts] rows) and **0.887** [rFreightTrousers] for trousers (**7,966** [rFreightRowsTrousers] rows).
- The monthly median over both garments was **42.14** [monthMedianFirst] in **January 2018** [firstMonth] (**153** [monthRowsFirst] rows) and **52.15** [monthMedianLast] in **September 2026** [lastMonth] (**177** [monthRowsLast] rows).
- Figure  shows the yearly median for the **12** [nPanel] countries that have every month and the highest total import value.
- Mexico's rises from **72.8** [mexicoStart] in **2018** [yearStart] to **235.5** [mexicoEnd] in **2025** [yearEnd], Honduras's from **9.9** [hondurasStart] to **15.0** [hondurasEnd] and Nicaragua's from **9.6** [nicaraguaStart] to **13.2** [nicaraguaEnd].
- China's falls from **10.5** [chinaStart] to **6.6** [chinaEnd] and India's from **13.6** [indiaStart] to **11.4** [indiaEnd].
- Every point rests on **24** [rowsPerPanelYear] rows or fewer, fewer than the **30** [minRows] used elsewhere; **2026** [yearPartial] is a partial year.
- [figure caption] Median unit value by calendar year for the **12** [nPanel] panel countries (same vertical scale in every panel).
- The latest **12** [windowMonths] months cannot be ranked by country.
- Each of the **141** [nCountriesWindow] countries has at most **24** [maxRowsWindow] rows in the window, and all **141** [nFlaggedWindow] are on fewer than **30** [minRows] rows, so no figure is drawn.
- T-shirts rose by **5%** [threshold] or more in **43.2** [riseShareTshirts]% of rows (**2,897** [riseYesTshirts] of **6,712** [riseRowsTshirts]) and trousers in **45.0** [riseShareTrousers]% (**2,771** [riseYesTrousers] of **6,164** [riseRowsTrousers]).
- Among the **87** [nRiseCountries] countries with at least **30** [minRows] rows that have a value from a year earlier, the share runs from **24.2** [riseLowShare]% in **India** [riseLowCountry] (**186** [riseLowRows] rows) to **60.4** [riseHighShare]% in **Ireland** [riseHighCountry] (**53** [riseHighRows] rows).
- In all, **1,364** [nEitherFlag] rows (**8.2** [shareEitherFlag]%) carry at least one flag.
- The median changes in **66** [nMedianChanged] of the **99** [nMedianCountries] countries.
- Canada's falls from **3,183.9** [flagAllCanada] (**208** [flagRowsAllCanada] rows) to **84.9** [flagLeftCanada] (**4** [flagRowsLeftCanada] rows), and Mexico's from **68.7** [flagAllMexico] (**210** [flagRowsAllMexico] rows) to **55.0** [flagLeftMexico] (**175** [flagRowsLeftMexico] rows).
- Open green dots mark countries with fewer than **30** [minRows] rows left.
- Each pair uses the rows where both values exist, from **12,131** [nPairsMin] to **16,656** [nPairsMax] rows.
- Leaving out the columns built from unit value itself, the strongest link is with freight per kg (**0.683** [rFreightMatrix]), then with its own value a year earlier (**0.235** [rLag]).
- For the yes/no outcome, the largest correlation in absolute value is **0.17** [riseMaxAbs], with **extreme_{unit_}** [riseTopVar].

### 05_models

- The classification problem is to predict whether that unit value will be **5%** [threshold] or more above the same month a year earlier (the yes/no outcome).
- Those are the **12,876** [nUsed] rows that have a value from a year earlier; the other **3,780** [nLeftOut] rows (**22.7** [shareLeftOut]%) cannot be used, and nothing was filled in for them.
- There are **120** [nCountryTerms] country terms, one for each country except China that appears in the rows used.
- With **123** [nEstimates] estimates in all, the equation is
- {{unit value}} =& (**-151.219** [bInterceptNum]) + (**0.0954** [bLagNum]){(unit value a year earlier)} &+ (**316.16** [bGarNum]){Trousers} + _{c}_c\,{Country}_c ,
- where Trousers equals one for trousers and zero for T-shirts, Country$_c$ equals one for country $c$ and zero otherwise, and the **120** [nCountryTerms] country terms $_c$ are in the saved table.
- Table  shows the intercept, the two other slopes and the **11** [nPanelShown] panel countries other than China.
- -  Holding the country and the garment fixed, a row whose unit value a year earlier was one USD per kg higher has a unit value that is, on average, **0.0954** [bLagNum] USD per kg higher.
- -  Holding the country and the unit value a year earlier fixed, trousers rows have a unit value that is, on average, **316.16** [bGarNum] USD per kg higher than T-shirt rows.
- -  Holding the garment and the unit value a year earlier fixed, Canada rows have a unit value that is, on average, **10,964.11** [bCtyNumCanada] USD per kg higher than China rows (**182** [nCtyNumCanada] rows for Canada).
- -  Holding the garment and the unit value a year earlier fixed, the difference between Mexico and China is **290.08** [bCtyNumMexico] USD per kg, but this estimate is small next to its standard error of **354.26** [seCtyNumMexico], so the data do not separate it from zero.
- The model accounts for **15.83** [rsqNumPct]% of the variation in unit value across the **12,876** [nUsed] rows it was fitted on, and its typical error on those rows is **3,399.91** [rmseNum] USD per kg (root mean squared error).
- [figure caption] Predicted against actual unit value for the **12,876** [nUsed] rows used.
- {P({rise})} =& (**0.234** [bInterceptYes]) + (**-0.0000058** [bLagYes]){(unit value a year earlier)} &+ (**0.0274** [bGarYes]){Trousers} + _{c}_c\,{Country}_c .
- {enumi}{4}
- -  Holding the country and the garment fixed, each additional thousand USD per kg in the unit value a year earlier goes with a **0.58** [bLagYesPerThousandPts] percentage point lower probability of a rise of **5%** [threshold] or more.
- -  Holding the country and the unit value a year earlier fixed, trousers rows have a probability of a rise of **5%** [threshold] or more that is **2.74** [bGarYesPts] percentage points higher than T-shirt rows, and Mexico rows have a probability that is **21.65** [bMexicoYesPts] percentage points higher than China rows.
- The model accounts for **2.56** [rsqYesPct]% of the variation in the yes/no outcome.
- At the **0.5** [cutoff] cutoff it classifies **57.83** [shareCorrect]% of the **12,876** [nUsed] rows correctly (**7,446** [nCorrect] rows), against **55.98** [shareAlwaysNo]% for always guessing "no" (**7,208** [nAlwaysNo] rows).
- The model predicts "yes" for **2,390** [nPredYes] rows and is right for **1,314** [nPredYesRight] of them.
- The predictions run from **-0.893** [predMin] to **1.013** [predMax].
- Counting a value within one billionth of 0 or 1 as 0 or 1, the number below zero is **5** [nBelowZero] and the number above one is **1** [nAboveOne], **6** [nOutside] in all, or **0.05** [shareOutside]% of the **12,876** [nUsed] rows.
- The dashed line is the **0.5** [cutoff] cutoff.
- Case three uses a value a year earlier of **500,000** [caseThreeLag], far beyond the largest value in the data (**245,002** [lagMax]), to show what happens outside the data: the regression predicts **47,566.76** [caseThreeNum] and the yes/no model predicts a probability of **-2.570** [caseThreeYes], which is impossible.
- Predictions outside the range of the data (**0.658** [lagMin] to **245,002** [lagMax]) are not trustworthy.

### 06_findings

- Among the **12** [nPanel] major suppliers in Figure , Mexico, Honduras and Nicaragua have become costlier: Mexico's yearly median went from **72.8** [mexicoStart] to **235.5** [mexicoEnd], Honduras's from **9.9** [hondurasStart] to **15.0** [hondurasEnd] and Nicaragua's from **9.6** [nicaraguaStart] to **13.2** [nicaraguaEnd] between **2018** [yearStart] and **2025** [yearEnd].
- China and India have become cheaper, from **10.5** [chinaStart] to **6.6** [chinaEnd] and from **13.6** [indiaStart] to **11.4** [indiaEnd].
- These yearly medians rest on **24** [rowsPerPanelYear] rows or fewer each.
- Levels also differ widely across countries: medians run from **4.3** [lowCountryMedian] to **3,184** [topCountryMedian] (Figure ), and the garment comparison depends on the country (Figure ).
- The regression explains **15.83** [rsqNumPct]% of the variation in unit value and is wrong by **3,399.91** [rmseNum] per kg on typical rows, about **93** [rmseOverMedian] times the overall median of **36.39** [uvMedian].
- The yes/no model gets **57.83** [shareCorrect]% of rows right, against **55.98** [shareAlwaysNo]% for always saying "no".
- -  Read country averages with the unusual values in mind: Canada's median falls from **3,183.9** [flagAllCanada] to **84.9** [flagLeftCanada] without them (Figure ).

### 07_limitations

- The data cover two garments, T-shirts and men's cotton trousers, in **194** [nCountries] supplier countries.
- Of the **194** [nCountries] countries, **95** [nCountryFew] have fewer than **30** [minRows] rows, so their results are unstable and they are left out of the country comparisons.
- Months are shown as the Census Bureau reported them on **December 9, 2026** [pullDate]; the Census Bureau revises earlier months, so a later pull can differ.
- Rows with zero shipping weight (**4,678** [nZeroWeight]) were removed because a value per kilogram cannot be computed for them, and totals and groupings were removed to avoid double counting.
- Rows flagged as unusual (**1,364** [nEitherFlag]) are kept, and they move some country medians a great deal (Figure ).
- In the by-year and latest-**12** [windowMonths]-month views every group has fewer than **30** [minRows] rows.
- Predictions for a unit value a year earlier outside **0.658** [lagMin] to **245,002** [lagMax] reach beyond the data, as case three shows.

### 08_next_steps

- Testing and improving the predictions (BUAN 381).
- The constraints are that no country exceeds **40%** [capShare] of volume and that at least **three** [minCountries] countries are used.

### C_ai_use
