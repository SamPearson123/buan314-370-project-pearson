# Interpretation sentences (draft)

Written by Claude on 2026-12-21 at the student's request, because the student had no sentences of their own. The student edits and owns these. Every number comes from `output/tables/q14a_numeric_estimates.csv`, `q14b_numeric_fit_summary.csv`, `q15a_yesno_estimates.csv`, `q15b_yesno_fit_summary.csv` and `q15e_yesno_two_by_two.csv`, as printed in the console logs of scripts 14 and 15. Currency per kg is UNDOCUMENTED (assumed USD per kg). Each country is compared with China, and trousers with T-shirts.

## Numeric model (unit_value_kg, in USD per kg, assumed)

1. Holding the country and the garment fixed, a row whose unit value a year earlier was 1 USD per kg higher has a unit value that is, on average, 0.0954 USD per kg higher.
   Rests on: `unit_value_lag12` estimate 0.0954200 (numeric model).

2. Holding the country and the unit value a year earlier fixed, trousers rows have a unit value that is, on average, 316.16 USD per kg higher than T-shirt rows.
   Rests on: `garmentTrousers` estimate 316.157 (numeric model).

3. Holding the garment and the unit value a year earlier fixed, Canada rows have a unit value that is, on average, 10,964.11 USD per kg higher than China rows (182 rows for Canada).
   Rests on: `country_nameCANADA` estimate 10964.1131, standard error 372.6774, t 29.42.

4. Holding the garment and the unit value a year earlier fixed, the difference between Mexico and China is 290.08 USD per kg, but this estimate is small next to its standard error of 354.26, so the data do not separate it from zero.
   Rests on: `country_nameMEXICO` estimate 290.0833, standard error 354.2564, p-value 0.413.

5. The model accounts for 15.83% of the variation in unit value across the 12,876 rows it was fitted on, and its typical error on those rows is 3,399.91 USD per kg (root mean squared error).
   Rests on: R-squared 0.1583; root mean squared error 3,399.905.

## Yes/no model (rise_5pct, linear probability model)

6. Holding the country and the garment fixed, each additional 1,000 USD per kg in the unit value a year earlier goes with a 0.58 percentage point lower probability of a rise of 5% or more.
   Rests on: `unit_value_lag12` estimate -5.78979e-06 (yes/no model), p-value 4.90e-06; 1,000 x -0.00000578979 = -0.00579, which is 0.58 percentage points.

7. Holding the country and the unit value a year earlier fixed, trousers rows have a probability of a rise of 5% or more that is 2.74 percentage points higher than T-shirt rows, and Mexico rows have a probability that is 21.65 percentage points higher than China rows.
   Rests on: `garmentTrousers` estimate 0.0273872 (std error 0.0090, p 0.00228); `country_nameMEXICO` estimate 0.2165 (std error 0.0511, p 2.25e-05).

8. The model accounts for 2.56% of the variation in the yes/no outcome. At the 0.5 cutoff it classifies 57.83% of the 12,876 rows correctly, against 55.98% for always guessing "no".
   Rests on: R-squared 0.0256; 7,446 of 12,876 correct; 7,208 of 12,876 for always guessing no.

## Limits that go with every sentence above

9. These are associations in monthly data, not evidence that changing a predictor would change the unit value or the chance of a rise.

10. All fit figures (R-squared, root mean squared error, share classified correctly) describe the 12,876 rows the models were fitted on. No rows were held back, so they do not show how well the models would predict new months or new cases. Predictions for a unit value a year earlier outside 0.657895 to 245,002 reach beyond the data.
