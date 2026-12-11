# Hospital Spending and Patient Mortality

A normalized MySQL database of 3,107 U.S. acute care hospitals that links 30-day mortality rates with Medicare spending before, during, and after a hospital stay.

**Question:** Do hospitals that spend more have lower mortality? And which stage of spending matters most?

## Key findings

| Finding | Result |
|---|---|
| Hospitals with above-average inpatient spending during the stay have lower mortality | 3.64% vs. 4.05% |
| Rural hospitals have higher mortality than large urban hospitals | 4.37% vs. 3.72% |
| Local government hospitals have the highest mortality among ownership types | 4.30% (national average 3.93%) |
| Michigan hospitals spend less than the national average on 6 of 7 post-discharge services | Hospice is the only exception |

These are associations, not causal effects.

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

The raw files were not normalized. For example, each hospital's name and address repeated 20 times in the mortality file, and national averages repeated for every hospital in the spending file. The data was normalized into six tables:

| Table | Type | Description |
|---|---|---|
| `hospitals` | core | One row per hospital: CMS ID, name, state, ownership, beds, teaching ratio, urban/rural |
| `ownership_types` | lookup | Ownership categories (e.g., Proprietary, Voluntary non-profit) |
| `measures` | lookup | Mortality measures and MSPB, with measurement periods |
| `spending_categories` | lookup | 22 combinations of episode period × service type, with national averages |
| `hospital_measures` | connector | Hospital × measure scores |
| `hospital_spending` | connector | Hospital × spending category amounts |

Every table uses an auto-increment `id` as its primary key. Five foreign keys (ON DELETE RESTRICT) connect the tables, and `hospitals.facility_id` has a unique key.

ERD: https://lucid.app/lucidchart/c108ab8a-9ab9-45cd-a29d-908577f43366/view

## Repository contents

```
sql/schema_and_data.sql   MySQL dump: table structure and all data
sql/queries.sql           Six analysis queries
data/clean/               Import-ready CSVs used to load the database
```

## How to run

```sql
create database hospital_project;
use hospital_project;
source sql/schema_and_data.sql;
```

Then run the queries in `sql/queries.sql`.

## Import process

1. Raw files were cleaned into seven CSVs: filtered to acute care hospitals and eight measures, "Not Available" converted to NULL, percent signs removed, dates converted to YYYY-MM-DD, and hospital IDs padded to six digits.
2. Tables were created with temporary text columns (for example, `facility_temp`) and a staging table for the IPPS data.
3. Foreign keys were filled with UPDATE statements, using both a subquery and UPDATE … JOIN.
4. Temporary columns and the staging table were dropped, and foreign key constraints were added last.

## Tools

MySQL 8.0 · DataGrip · Lucidchart
