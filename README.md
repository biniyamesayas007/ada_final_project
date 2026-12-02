# ADA Final Project: Racial and Ethnic Disparities in Pancreatic Cancer Stage at Diagnosis

## Project Description

This repository contains the R analysis code and supporting documentation for a population-based study of racial and ethnic differences in stage at diagnosis among people diagnosed with pancreatic cancer in the United States from 2010 through 2022.

The analysis uses Surveillance, Epidemiology, and End Results (SEER) Research Plus data accessed through SEER*Stat. The primary outcome is advanced-stage disease (regional or distant) versus localized disease at diagnosis. The primary exposure is race/ethnicity, with non-Hispanic White patients as the reference group.

This project was completed for the Advanced Data Analysis (ADA) final project.

## Files Included

- `analysis/seer_pancreatic_cancer_analysis.R`: R script for data import, data preparation, descriptive statistics, regression, interaction analyses, sensitivity analyses, and export of results.
- `documentation/data_dictionary.md`: Description of the variables and recoding used in the analysis.
- `documentation/seer_stat_selection_criteria.md`: Summary of the SEER*Stat cohort selection criteria.
- `data/README.md`: Instructions for obtaining and placing the restricted SEER extract locally.
- `results/`: Directory where the R script writes analysis tables when it is run.
- `.gitignore`: Excludes local data, temporary files, and R project artifacts from version control.

## Data Availability and Restrictions

The individual-level SEER extract is **not included** in this public repository. SEER data are subject to data-use terms and access restrictions. Do not upload the case-level SEER `.txt` export, a copy of the SEER database, or any other restricted individual-level data to GitHub unless SEER has explicitly authorized redistribution.

Eligible researchers should obtain access through the official SEER data access process, create the corresponding SEER*Stat case listing using the selection criteria documented here, and save the tab-delimited export locally as:

`data/pancreatic_cancer_seer_2010_2022.txt`

The exported file is expected to contain nine tab-delimited fields and no header row. See `data/README.md` and `documentation/seer_stat_selection_criteria.md`.

## What the Code Does

- Imports the nine-column SEER*Stat tab-delimited case listing.
- Creates the binary outcome: localized (0) versus advanced (1; regional or distant).
- Recodes race/ethnicity into five groups and sets non-Hispanic White as the reference category.
- Derives age, diagnosis period, and age categories.
- Produces descriptive statistics by race/ethnicity and chi-square tests.
- Fits crude and adjusted logistic regression models.
- Models age as a continuous linear variable in the adjusted logistic regression models.
- Adjusts the primary regression model for age, sex, and diagnosis year.
- Tests race/ethnicity interactions with sex and diagnosis period using likelihood-ratio tests.
- Fits sex-stratified adjusted models to examine race/ethnicity associations separately among women and men.
- Performs sensitivity analyses excluding 2020 diagnoses and restricting the sample to histology code 8500.
- Exports analysis tables as CSV files and prints cohort verification counts.

## How to Run the Code

1. Obtain authorized SEER Research Plus data access and create the case listing in SEER*Stat using the documented criteria.
2. Place the tab-delimited export at `data/pancreatic_cancer_seer_2010_2022.txt`.
3. Open this repository as an RStudio Project, or set the working directory to the repository root.
4. Install the required R packages if they are not already installed:

   ```r
   install.packages(c("readr", "dplyr", "tidyr", "broom", "tibble"))
   ```

5. Open `analysis/seer_pancreatic_cancer_analysis.R` in RStudio and run the script from top to bottom.
6. The script writes CSV result tables to the `results/` directory.

The script uses a relative data path so it can be run from the repository root. It stops with an informative error if the restricted input file is not present.

## Key Analysis Notes

- The final analytic cohort contains 117,094 records.
- The outcome, race/ethnicity, and sex variables had no missing values in the imported analytic file.
- Age was modeled as a continuous linear variable in the adjusted regression models. Age 90 years and older was top-coded and assigned a value of 90.
- Diagnosis year was included as a continuous adjustment variable.
- The primary outcome was advanced-stage diagnosis, defined as regional or distant disease, compared with localized disease.
- Non-Hispanic White patients served as the reference group for race/ethnicity comparisons.
- The overall association between race/ethnicity and stage at diagnosis was evaluated using a likelihood-ratio test.
- Race-by-sex and race-by-period interactions were examined to assess potential effect modification.
- Sensitivity analyses evaluated whether findings changed after excluding 2020 diagnoses and restricting the sample to histology code 8500.
- Histology code 8500 represents a narrower histology subgroup and should not be described as representing all exocrine adenocarcinomas.
- Odds ratios describe associations and should not be interpreted as causal effects.
- The SEER*Stat sequence selection included “One primary only” and “First of two or more primaries.” The cohort should not be described as exclusively first-primary cancers.

## Author

- **Name:** Biniyam Esayas Dana
- **Course:** Advanced Data Analysis (ADA)
- **Date:** December 2026
