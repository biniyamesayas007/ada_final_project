# Data access and local setup

The individual-level SEER case listing is not included in this repository because SEER data are subject to data-use restrictions. Do not commit or upload the case-level export to GitHub.

## Required input file

After obtaining authorized access to SEER Research Plus and recreating the case listing in SEER*Stat, save the tab-delimited export as:

`data/pancreatic_cancer_seer_2010_2022.txt`

The file should have no header row and should contain these nine fields in this order:

1. Age at diagnosis
2. Sex
3. Year of diagnosis
4. Race and origin recode
5. Summary stage
6. Histology
7. Primary site
8. Behavior
9. Sequence number

The R script assigns column names during import. Do not add or remove columns unless you also update the import code and data dictionary.

See `../documentation/seer_stat_selection_criteria.md` for the cohort selection summary.
