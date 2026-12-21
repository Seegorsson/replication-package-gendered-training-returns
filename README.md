# Replication package

**Gendered Returns to Further Training: Can Non-Formal Training Help Close the Gender Pay Gap?**  
Marco Seegers and Martin Ehlert — *European Sociological Review*

## 1. Data access

The analyses use the National Educational Panel Study (NEPS), Starting Cohort 6 (Adults), Scientific Use File (SUF), **version 16.0.0, download access (D)**: https://doi.org/10.5157/NEPS:SC6:16.0.0.

The NEPS is conducted by the Leibniz Institute for Educational Trajectories (LIfBi, Bamberg) in cooperation with a nationwide network. Access requires a valid data use agreement with LIfBi. The microdata are not included in this package; obtain the exact SUF version from the [NEPS Research Data Center](https://www.neps-data.de/Data-Center/Data-and-Documentation/SC6-Adults/105157-NEPSSC61600) and extract the Stata files to a local directory.

## 2. Software and setup

The scripts use Stata 18. Stata/MP is required to run the master as distributed because it sets `maxvar` to 100,000. Install the following user-written packages before running the scripts (if not already installed):

```stata
net install nepstools, from("http://nocrypt.neps-data.de/stata")
ssc install fre
ssc install copydesc
ssc install schemepack
ssc install estout
ssc install mimrgns
ssc install outreg2
ssc install coefplot
net install grc1leg, from("https://www.stata.com/users/vwiggins")
```

The `schemepack` package provides the `tab2` graph scheme; Georgia is used as the graph font.

In Section 1 of `1_0_master.do`, replace the existing paths with your local directories:

| Setting | Directory |
|---|---|
| `neps set directory` | Extracted NEPS SC6 SUF 16.0.0 Stata files |
| `DATANEU` | Working directory for generated datasets |
| `TEMP` | Directory for intermediate files |
| `OUTPUT` | Directory for tables, figures and estimation results |

Create all three working directories before running the scripts. Keep the original NEPS files separate from the generated datasets.

## 3. Replication procedure

Run the six do-files in the following order **in the same Stata session**. The master configures the paths and NEPS settings but does not execute subsequent scripts automatically.

| Do-file | Purpose and main outputs |
|---|---|
| `1_0_master.do` | Prepares NEPS data and the analytical sample; creates `master_total.dta` and `master_sample.dta`. |
| `1_1_imputation.do` | Prepares course-level records and performs multiple imputation using chained equations; creates `imp_FurtherEducation1_inc.dta`, 20 imputed datasets and imputation trace files. |
| `1_2_merge.do` | Merges imputed course records with the analytical sample and constructs cumulative training indicators; creates `Analysis_data.dta`. |
| `2_1_descriptives.do` | Table S1 and Figures S1–S6 (first imputed dataset, unweighted). |
| `2_2_multivariat.do` | Main fixed-effects models and average marginal effects; Figures 1–2 and Tables S2–S4, S7–S8. |
| `2_3_robustness_checks.do` | Heterogeneity analyses, gender-neutral models and robustness checks; Figures 3–4, Figures S7–S9 and Tables S5–S6, S9. |

All random seeds are specified in the scripts. The imputation step is computationally intensive; retain the resulting datasets to avoid repeating it unnecessarily. The analysis scripts can be rerun using the generated `Analysis_data.dta` once the paths and software settings are configured.

Tables (Word/RTF), figures (GPH, EPS and PNG) and saved estimation results (STER) are exported to `OUTPUT`. Some supplementary tables are exported in separate files by training type.

## 4. Replication checks

| Dataset | Expected observations |
|---|---:|
| `master_total.dta` | 126,628 person-wave records |
| `master_sample.dta` | 40,596 person-wave records (6,168 individuals; waves 3–16) |
| `imp_FurtherEducation1_inc.dta` | 41,512 course records |
| `Analysis_data.dta` | 852,516 records (40,596 × 21: 20 imputations and the original dataset) |

The final dataset is uniquely identified by `mi ID_t wave`. The analysis variables in the 20 imputed datasets (`mi > 0`) contain no missing values.
