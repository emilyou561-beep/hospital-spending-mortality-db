# Hospital Spending and Patient Mortality

This project links CMS 30-day mortality rates with Medicare spending before, during, and after a hospital stay for U.S. acute care hospitals. It has three parts:

1. **SQL database**: a normalized MySQL database of 3,107 hospitals
2. **Regression**: multiple linear regression of mortality on spending at each stage, with hospital controls
3. **Machine learning**: random forest and XGBoost on the same data, with SHAP to check for non-linear patterns

**Question:** Do hospitals that spend more have lower mortality? Which stage of spending matters most?

## Key findings

| Finding | Result |
|---|---|
| Hospitals with above-average spending during the stay have lower mortality | 3.64% vs. 4.05% |
| Rural hospitals have higher mortality than large urban hospitals | 4.37% vs. 3.72% |
| Local government hospitals have the highest mortality of all ownership types | 4.30% (national average 3.93%) |
| Michigan hospitals spend less than the national average on 6 of 7 post-discharge services | Hospice is the only exception |

## Regression analysis

Notebook: `regression/hospital_regression.ipynb`. One row per hospital, 2,862 hospitals with complete data. The outcome is the CMS hybrid hospital-wide 30-day mortality rate. Controls are ownership, emergency services, patient volume, beds, teaching status, urban/rural, DSH percentage, and state.

| Spending stage (per $1K) | Slope on mortality (% points) | p-value |
|---|---|---|
| 3 days before admission | +0.053 | 0.146 |
| During the stay | -0.016 | <0.001 |
| 30 days after discharge | +0.048 | <0.001 |

Hospitals that spend more during the stay have lower mortality. Hospitals that spend more after discharge have higher mortality. A one standard deviation increase in post-discharge spending ($2.9K) is linked to 0.14 points higher mortality, about 3.5% of the average rate. If the stages are added into one total, both relationships are hidden.

Checks:
- Bootstrap 95% confidence intervals (1,000 resamples) do not include zero for either slope.
- Spending during the stay is highly correlated with the case mix index (CMI) (r = 0.98). After adding CMI and its interaction with major teaching status, the extra slope for major teaching hospitals is no longer significant (p = 0.44). The post-discharge slope stays around +0.045 in every model.
- Spending covers calendar year 2024 and mortality covers July 2024 to June 2025, so the two periods only overlap for six months.

## Machine learning

Script: `ml/ml_models.py`. Same 2,862 hospitals and controls, plus CMI. The data is split 80/20 into training and test sets, with 5-fold cross validation on the training set.

| Model | CV R² | Test R² | Test RMSE |
|---|---|---|---|
| Linear regression | 0.318 | 0.358 | 0.570 |
| Random forest | 0.321 | 0.345 | 0.576 |
| XGBoost | 0.358 | 0.361 | 0.569 |

The tree models predict only a little better than linear regression. The SHAP plots from XGBoost are more useful than the accuracy numbers:

- **Post-discharge spending** has a threshold pattern. Below about $10K, it barely changes predicted mortality. From $10K to $15K, predicted mortality goes up by about 0.4 points, and then it stays flat.
- **Spending during the stay** has diminishing returns. Hospitals that spend less than about $11K have clearly higher predicted mortality, and the curve becomes flat above about $15K. Most of these low-spending hospitals also have a low CMI.
- The most important features are patient volume, rural location, spending during the stay, and post-discharge spending.

![Post-discharge spending](ml/figures/shap_spend_post.png)

## Data sources

All data is public and comes from the Centers for Medicare & Medicaid Services (CMS). The raw files are not included in this repository.

| File | Link |
|---|---|
| Hospital General Information | https://data.cms.gov/provider-data/dataset/xubh-q36u |
| Complications and Deaths – Hospital | https://data.cms.gov/provider-data/dataset/ynj2-r877 |
| Medicare Spending Per Beneficiary – Hospital | https://data.cms.gov/provider-data/dataset/rrqw-56er |
| Medicare Hospital Spending by Claim | https://data.cms.gov/provider-data/dataset/nrth-mfg3 |
| FY2026 IPPS Final Rule Impact File | https://www.cms.gov/medicare/payment/prospective-payment-systems/acute-inpatient-pps |

## Database design

The raw files were not normalized. For example, each hospital's name and address appeared 20 times in the mortality file, and the national averages appeared again for every hospital in the spending file. The data was normalized into six tables:

| Table | Type | Description |
|---|---|---|
| `hospitals` | core | One row per hospital: CMS ID, name, state, ownership, beds, teaching ratio, urban/rural |
| `ownership_types` | lookup | Ownership types (for example, Proprietary, Voluntary non-profit) |
| `measures` | lookup | Mortality measures and MSPB, with their measurement periods |
| `spending_categories` | lookup | 22 combinations of period × service type, with national averages |
| `hospital_measures` | connector | Hospital × measure scores |
| `hospital_spending` | connector | Hospital × spending category amounts |

Every table uses an auto-increment `id` as the primary key. Five foreign keys (ON DELETE RESTRICT) connect the tables, and `hospitals.facility_id` has a unique key.

![ERD](docs/erd.png)

Lucidchart version: https://lucid.app/lucidchart/c108ab8a-9ab9-45cd-a29d-908577f43366/view

## Repository contents

```
sql/schema_and_data.sql                MySQL dump: table structure and all data
sql/queries.sql                        Six analysis queries
data/clean/                            Clean CSVs used to load the database
data/analytic_dataset.csv              One row per hospital, used by the regression and ML
regression/hospital_regression.ipynb   Regression notebook
ml/ml_models.py                        Random forest and XGBoost
ml/figures/                            SHAP plots
docs/erd.png                           Database diagram
```

## How to run

```sql
create database hospital_project;
use hospital_project;
source sql/schema_and_data.sql;
```

Then run the queries in `sql/queries.sql`.

To run the regression notebook, first download the CMS files above into `data/raw/`. To run the ML script:

```
pip install pandas numpy matplotlib scikit-learn xgboost
cd ml
python ml_models.py
```

## Import process

1. The raw files were cleaned into seven CSVs: only acute care hospitals and eight measures were kept, "Not Available" was changed to NULL, percent signs were removed, dates were changed to YYYY-MM-DD, and hospital IDs were padded to six digits.
2. Tables were created with temporary text columns (for example, `facility_temp`) and a staging table for the IPPS data.
3. Foreign keys were filled with UPDATE statements, using both a subquery and UPDATE … JOIN.
4. The temporary columns and the staging table were dropped, and the foreign key constraints were added last.

## Tools

MySQL 8.0 · DataGrip · Lucidchart · Python (pandas, statsmodels, scikit-learn, XGBoost)
