# Data dictionary and analytic recoding

The source file is a tab-delimited SEER*Stat case listing. It is not distributed in this repository.

| Variable in R | Source field | Description / coding |
|---|---|---|
| `age` | Age at diagnosis | SEER age category as exported (for example, `52 years`, `90+ years`). |
| `sex` | Sex | Female or Male. Female is the reference level in the R factor coding. |
| `year` | Year of diagnosis | Numeric diagnosis year, 2010–2022. |
| `race_ethnicity` | Race and origin recode | Five groups: Non-Hispanic White, Non-Hispanic Black, Non-Hispanic American Indian/Alaska Native, Non-Hispanic Asian or Pacific Islander, and Hispanic (All Races). Non-Hispanic White is the regression reference group. |
| `stage` | Summary stage | Exported localized, regional, or distant summary stage categories. |
| `histology` | Histology | Histology code as character text. Sensitivity analysis uses code `8500`. |
| `primary_site` | Primary site | Pancreatic site code, C25.0–C25.9. |
| `behavior` | Behavior | Malignant behavior. |
| `sequence` | Sequence number | Sequence category selected in SEER*Stat. |
| `advanced_stage` | Derived | 0 = localized; 1 = regional or distant (advanced). |
| `age_numeric` | Derived | Numeric age parsed from the age field; 90+ produces `NA` here by design. |
| `age_90plus` | Derived | 1 for `90+ years`, otherwise 0. |
| `age_model` | Derived | Numeric age for modeling; top-coded 90+ is assigned 90. |
| `period` | Derived | 2010–2016 versus 2017–2022. |
| `age_category` | Derived | 18–49, 50–59, 60–69, 70–79, and 80+. |
| `stage_table` | Derived | Localized versus Advanced factor for descriptive tables. |

## Notes

- The source age field uses grouped age values. The script assigns age 90 to the 90+ category for spline modeling; this top-coding should be acknowledged as a limitation.
- The analytic outcome compares localized with regional/distant stage. Unknown or unstaged cases were excluded during SEER*Stat selection.
- The sequence-number selection used “One primary only” and “First of two or more primaries.” Confirm this selection against the final protocol before claiming that all cases are exclusively first primary cancers.
- The histology code 8500 restriction is a narrower sensitivity analysis and should not be labeled as all exocrine adenocarcinomas.
