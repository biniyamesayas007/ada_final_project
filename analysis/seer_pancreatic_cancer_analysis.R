# ADA Final Project
# Racial and Ethnic Disparities in Stage at Diagnosis of Pancreatic Cancer
# SEER Research Plus, 2010-2022
#
# Run from the repository root. The restricted SEER input file must be placed
# at data/pancreatic_cancer_seer_2010_2022.txt. Do not upload that file to GitHub.

# 0. Packages -----------------------------------------------------------------

required_packages <- c("readr", "dplyr", "tidyr", "splines", "broom", "tibble","rlang")

missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]

if (length(missing_packages) > 0) {
  stop(
    "Install the following packages before running this script: ",
    paste(missing_packages, collapse = ", ")
  )
}

library(readr)
library(dplyr)
library(tidyr)
library(splines)
library(broom)
library(tibble)
library(rlang)

dir.create("results", showWarnings = FALSE, recursive = TRUE)

# 1. Import data ---------------------------------------------------------------

data_file <- file.path("data", "pancreatic_cancer_seer_2010_2022.txt")

if (!file.exists(data_file)) {
  stop(
    "SEER input file not found. Obtain authorized access and place the ",
    "tab-delimited export at: ", data_file
  )
}

pancreatic_cancer_SEER_2010_2022 <- read_delim(
  data_file,
  delim = "\t",
  col_names = FALSE,
  show_col_types = FALSE,
  trim_ws = TRUE
)

if (ncol(pancreatic_cancer_SEER_2010_2022) != 9) {
  stop("Expected 9 columns in the SEER export; found ",
       ncol(pancreatic_cancer_SEER_2010_2022), ". Check the export and dictionary.")
}

colnames(pancreatic_cancer_SEER_2010_2022) <- c(
  "age", "sex", "year", "race_ethnicity", "stage",
  "histology", "primary_site", "behavior", "sequence"
)

cat("Records imported:", nrow(pancreatic_cancer_SEER_2010_2022), "\n")

# 2. Create analytic variables -------------------------------------------------

analysis_seer <- pancreatic_cancer_SEER_2010_2022

analysis_seer$advanced_stage <- ifelse(
  analysis_seer$stage == "Localized only", 0,
  ifelse(grepl("^Regional|^Distant", analysis_seer$stage), 1, NA)
)

analysis_seer$race_ethnicity <- factor(
  analysis_seer$race_ethnicity,
  levels = c(
    "Non-Hispanic White",
    "Non-Hispanic Black",
    "Non-Hispanic American Indian/Alaska Native",
    "Non-Hispanic Asian or Pacific Islander",
    "Hispanic (All Races)"
  )
)

analysis_seer$sex <- factor(
  analysis_seer$sex,
  levels = c("Female", "Male")
)

analysis_seer$age_numeric <- suppressWarnings(
  as.numeric(sub(" years", "", analysis_seer$age))
)

analysis_seer$age_90plus <- ifelse(
  analysis_seer$age == "90+ years", 1, 0
)

analysis_seer$age_model <- ifelse(
  analysis_seer$age == "90+ years", 90,
  analysis_seer$age_numeric
)

analysis_seer$year <- as.numeric(analysis_seer$year)

analysis_seer$period <- factor(
  ifelse(analysis_seer$year <= 2016, "2010-2016", "2017-2022"),
  levels = c("2010-2016", "2017-2022")
)

analysis_seer$age_category <- cut(
  analysis_seer$age_model,
  breaks = c(17, 49, 59, 69, 79, Inf),
  labels = c("18-49", "50-59", "60-69", "70-79", "80+")
)

analysis_seer$stage_table <- factor(
  ifelse(analysis_seer$advanced_stage == 1, "Advanced", "Localized"),
  levels = c("Localized", "Advanced")
)

# Verify key cohort counts
cat("Final analytic cohort:", nrow(analysis_seer), "\n")
cat("Missing outcome:", sum(is.na(analysis_seer$advanced_stage)), "\n")
cat("Missing race/ethnicity:", sum(is.na(analysis_seer$race_ethnicity)), "\n")
cat("Missing sex:", sum(is.na(analysis_seer$sex)), "\n")
print(table(analysis_seer$stage_table, useNA = "ifany"))
print(table(analysis_seer$race_ethnicity, useNA = "ifany"))

# Stop if unexpected missing values would change the complete-case cohort
if (anyNA(analysis_seer$advanced_stage) ||
    anyNA(analysis_seer$race_ethnicity) ||
    anyNA(analysis_seer$sex) ||
    anyNA(analysis_seer$age_model) ||
    anyNA(analysis_seer$year)) {
  stop("Missing values detected in key analysis variables. Review data before modeling.")
}

# 3. Table 1: descriptive characteristics -------------------------------------

p_age <- chisq.test(
  table(analysis_seer$race_ethnicity, analysis_seer$age_category)
)$p.value

p_sex <- chisq.test(
  table(analysis_seer$race_ethnicity, analysis_seer$sex)
)$p.value

p_period <- chisq.test(
  table(analysis_seer$race_ethnicity, analysis_seer$period)
)$p.value

p_stage <- chisq.test(
  table(analysis_seer$race_ethnicity, analysis_seer$stage_table)
)$p.value

make_section <- function(data, variable, section_name, p_value) {
  variable_sym <- rlang::sym(variable)

  data %>%
    count(race_ethnicity, !!variable_sym, name = "n") %>%
    group_by(race_ethnicity) %>%
    mutate(
      denominator = sum(n),
      percent = 100 * n / denominator,
      value = sprintf("%s (%.1f%%)", format(n, big.mark = ","), percent)
    ) %>%
    ungroup() %>%
    mutate(
      Characteristic = paste0(section_name, ": ", as.character(!!variable_sym)),
      P_value = p_value
    ) %>%
    select(Characteristic, race_ethnicity, value, P_value)
}

table1_long <- bind_rows(
  make_section(analysis_seer, "age_category", "Age", p_age),
  make_section(analysis_seer, "sex", "Sex", p_sex),
  make_section(analysis_seer, "period", "Diagnosis period", p_period),
  make_section(analysis_seer, "stage_table", "Stage", p_stage)
)

table1_final <- table1_long %>%
  pivot_wider(names_from = race_ethnicity, values_from = value) %>%
  mutate(
    P_value = ifelse(P_value < 0.001, "<0.001", sprintf("%.3f", P_value))
  )

write.csv(table1_final, "results/table1_descriptive_characteristics.csv",
          row.names = FALSE)

# 4. Table 2: primary logistic regression -------------------------------------

model_crude <- glm(
  advanced_stage ~ race_ethnicity,
  data = analysis_seer,
  family = binomial(link = "logit")
)

model_adjusted <- glm(
  advanced_stage ~ race_ethnicity +
    ns(age_model, df = 4) + sex + year,
  data = analysis_seer,
  family = binomial(link = "logit")
)

results_crude <- tidy(model_crude, conf.int = TRUE, exponentiate = TRUE)
results_adjusted <- tidy(model_adjusted, conf.int = TRUE, exponentiate = TRUE)

table2_final <- results_crude %>%
  filter(grepl("^race_ethnicity", term)) %>%
  select(term, estimate, conf.low, conf.high, p.value) %>%
  rename(
    Crude_OR = estimate,
    Crude_CI_lower = conf.low,
    Crude_CI_upper = conf.high,
    Crude_p = p.value
  ) %>%
  left_join(
    results_adjusted %>%
      filter(grepl("^race_ethnicity", term)) %>%
      select(term, estimate, conf.low, conf.high, p.value) %>%
      rename(
        Adjusted_OR = estimate,
        Adjusted_CI_lower = conf.low,
        Adjusted_CI_upper = conf.high,
        Adjusted_p = p.value
      ),
    by = "term"
  )

race_test <- drop1(model_adjusted, test = "Chisq")

write.csv(table2_final, "results/table2_primary_regression_results.csv",
          row.names = FALSE)
write.csv(
  as.data.frame(race_test) %>% tibble::rownames_to_column("Term"),
  "results/table2_overall_race_test.csv",
  row.names = FALSE
)

# 5. Interaction analyses ------------------------------------------------------

model_interaction_sex <- glm(
  advanced_stage ~ race_ethnicity * sex +
    ns(age_model, df = 4) + year,
  data = analysis_seer,
  family = binomial(link = "logit")
)

test_interaction_sex <- anova(
  model_adjusted,
  model_interaction_sex,
  test = "Chisq"
)

model_interaction_period <- glm(
  advanced_stage ~ race_ethnicity * period +
    ns(age_model, df = 4) + sex + year,
  data = analysis_seer,
  family = binomial(link = "logit")
)

test_interaction_period <- anova(
  model_adjusted,
  model_interaction_period,
  test = "Chisq"
)

table3_interactions <- tibble(
  Analysis = c(
    "Race/ethnicity x sex",
    "Race/ethnicity x diagnosis period"
  ),
  Chi_square = c(
    test_interaction_sex$Deviance[2],
    test_interaction_period$Deviance[2]
  ),
  df = c(
    test_interaction_sex$Df[2],
    test_interaction_period$Df[2]
  ),
  P_value = c(
    test_interaction_sex$`Pr(>Chi)`[2],
    test_interaction_period$`Pr(>Chi)`[2]
  )
)

write.csv(table3_interactions, "results/table3a_interaction_tests.csv",
          row.names = FALSE)

# 6. Sex-stratified models -----------------------------------------------------

model_female <- glm(
  advanced_stage ~ race_ethnicity +
    ns(age_model, df = 4) + year,
  data = subset(analysis_seer, sex == "Female"),
  family = binomial(link = "logit")
)

model_male <- glm(
  advanced_stage ~ race_ethnicity +
    ns(age_model, df = 4) + year,
  data = subset(analysis_seer, sex == "Male"),
  family = binomial(link = "logit")
)

female_results <- tidy(model_female, conf.int = TRUE, exponentiate = TRUE) %>%
  filter(grepl("^race_ethnicity", term)) %>%
  mutate(Sex = "Female")

male_results <- tidy(model_male, conf.int = TRUE, exponentiate = TRUE) %>%
  filter(grepl("^race_ethnicity", term)) %>%
  mutate(Sex = "Male")

table3_sex <- bind_rows(female_results, male_results) %>%
  mutate(
    Race_ethnicity = recode(
      term,
      "race_ethnicityNon-Hispanic Black" = "NH Black",
      "race_ethnicityNon-Hispanic American Indian/Alaska Native" = "NH AIAN",
      "race_ethnicityNon-Hispanic Asian or Pacific Islander" = "NH API",
      "race_ethnicityHispanic (All Races)" = "Hispanic"
    )
  ) %>%
  transmute(
    Sex,
    Race_ethnicity,
    Adjusted_OR = estimate,
    CI_lower = conf.low,
    CI_upper = conf.high,
    P_value = p.value
  )

write.csv(table3_sex, "results/table3b_sex_stratified_results.csv",
          row.names = FALSE)

# Omnibus race tests within each sex
female_race_test <- drop1(model_female, test = "Chisq")
male_race_test <- drop1(model_male, test = "Chisq")

write.csv(
  as.data.frame(female_race_test) %>% tibble::rownames_to_column("Term"),
  "results/table3b_female_overall_race_test.csv",
  row.names = FALSE
)
write.csv(
  as.data.frame(male_race_test) %>% tibble::rownames_to_column("Term"),
  "results/table3b_male_overall_race_test.csv",
  row.names = FALSE
)

# 7. Sensitivity analyses ------------------------------------------------------

# 7a. Exclude diagnosis year 2020
analysis_no2020 <- subset(analysis_seer, year != 2020)

model_no2020 <- glm(
  advanced_stage ~ race_ethnicity +
    ns(age_model, df = 4) + sex + year,
  data = analysis_no2020,
  family = binomial(link = "logit")
)

results_no2020 <- tidy(
  model_no2020, conf.int = TRUE, exponentiate = TRUE
) %>%
  filter(grepl("^race_ethnicity", term))

race_test_no2020 <- drop1(model_no2020, test = "Chisq")

# 7b. Restrict to histology code 8500
analysis_histology8500 <- subset(analysis_seer, histology == "8500")

model_histology8500 <- glm(
  advanced_stage ~ race_ethnicity +
    ns(age_model, df = 4) + sex + year,
  data = analysis_histology8500,
  family = binomial(link = "logit")
)

results_histology8500 <- tidy(
  model_histology8500, conf.int = TRUE, exponentiate = TRUE
) %>%
  filter(grepl("^race_ethnicity", term))

race_test_histology8500 <- drop1(model_histology8500, test = "Chisq")

table3_sensitivity <- tibble(
  Sensitivity_analysis = c(
    "Excluding diagnosis year 2020",
    "Histology code 8500 only"
  ),
  N = c(nrow(analysis_no2020), nrow(analysis_histology8500)),
  Chi_square = c(
    race_test_no2020["race_ethnicity", "LRT"],
    race_test_histology8500["race_ethnicity", "LRT"]
  ),
  df = c(
    race_test_no2020["race_ethnicity", "Df"],
    race_test_histology8500["race_ethnicity", "Df"]
  ),
  Overall_race_P_value = c(
    race_test_no2020["race_ethnicity", "Pr(>Chi)"],
    race_test_histology8500["race_ethnicity", "Pr(>Chi)"]
  )
)

write.csv(results_no2020, "results/sensitivity_excluding_2020_race_estimates.csv",
          row.names = FALSE)
write.csv(results_histology8500,
          "results/sensitivity_histology_8500_race_estimates.csv",
          row.names = FALSE)
write.csv(table3_sensitivity, "results/table3c_sensitivity_analyses.csv",
          row.names = FALSE)

# 8. Study flow counts and session information --------------------------------

flow_counts <- tibble(
  Stage = c(
    "SEER*Stat selected cases",
    "Records imported into R",
    "Final analytic cohort",
    "Missing outcome",
    "Missing race/ethnicity",
    "Missing sex"
  ),
  N = c(
    117094,
    nrow(pancreatic_cancer_SEER_2010_2022),
    nrow(analysis_seer),
    sum(is.na(analysis_seer$advanced_stage)),
    sum(is.na(analysis_seer$race_ethnicity)),
    sum(is.na(analysis_seer$sex))
  )
)

write.csv(flow_counts, "results/study_flow_counts.csv", row.names = FALSE)
writeLines(capture.output(sessionInfo()), "results/session_info.txt")

cat("\nAnalysis completed. Result files are saved in the results/ directory.\n")
print(flow_counts)
