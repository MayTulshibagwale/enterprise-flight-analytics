# Enterprise Flight Analytics Platform

Which U.S. airlines and airports run late the most, and what does that delay cost?

This project takes five years of public flight records from the U.S. Bureau of Transportation Statistics (BTS), cleans and models them in Google BigQuery, tests the data, and shows the results in a Looker Studio dashboard. The main table holds 34.2 million flights.

![Executive dashboard](images/dashboard.png)

## What the dashboard shows

For January 2024 to December 2025, across 14.1 million flights:

- **77.4%** of flights arrived on time and **98.6%** were completed.
- On-time performance dropped each summer, to about 70% or lower in July of both years.
- American Airlines had the most delay hours (700,850) with 72.9% of flights on time. Delta had about the same number of flights, with 451,327 delay hours and 80.7% on time.
- Dallas/Fort Worth (DFW) had the most delay hours of any origin airport (209,677).
- Delays added up to about 3.6 million hours. At $100 per minute, that is an estimated **$21.6 billion**. The $100 is an assumption, and a slider on the dashboard changes it.

## How it works

```mermaid
flowchart TB
  A[BTS monthly files] --> B[Python scripts]
  B --> C[(Bronze<br/>Cloud Storage)]
  C --> D[(Silver<br/>flights_cleaned<br/>business view)]
  D --> E[12 data quality tests]
  D --> F[(Gold<br/>star schema)]
  F --> G[Looker Studio dashboard]
```

| Layer | What is in it |
| --- | --- |
| **Bronze** | The original monthly files, compressed, in a Cloud Storage bucket |
| **Silver** | Cleaned flights, plus a view with clear column names |
| **Gold** | One fact table and three dimension tables, plus two views for the dashboard |

### Star schema

```mermaid
erDiagram
  dim_dates ||--o{ fact_flights : "flightDate"
  dim_airlines ||--o{ fact_flights : "airlineCode"
  dim_airports ||--o{ fact_flights : "origin and destination"
```

- `fact_flights` has one row per flight. It is partitioned by date and clustered by airline and origin airport, so a filtered query reads less data.
- `dim_airports` is used twice, once for the origin and once for the destination.

### Data quality tests

`sql/03_data_quality_tests.sql` runs 12 checks and saves a PASS, WARN or FAIL result for each one.

| Type | Example |
| --- | --- |
| Completeness | Flight date and airline code are never missing |
| Validity | Airport codes have 3 letters, and origin and destination differ |
| Consistency | The "15+ minutes late" flag matches the actual delay |
| Timeliness | No dates before 2021 or in the future |

## What is in this repo

```
ingestion/
  download_flight_data.py    downloads 60 monthly files (2021-2025), with retries
  convert_to_csv_gz.py       turns each .zip into a .csv.gz that BigQuery can read
  monthly_job/               Docker job that loads one new month and checks its row count
sql/
  01-03                      silver layer and data quality tests
  04-10                      gold layer: star schema and dashboard views
  11                         queries used to check the dashboard numbers
images/
```

## How to run it

1. Install the one library needed with `pip install requests`, then run these from the `ingestion` folder:
   ```
   python download_flight_data.py
   python convert_to_csv_gz.py
   ```
   The files take about 1.7 GB in each format.
2. Upload the `.csv.gz` files to a Cloud Storage bucket and load them into a BigQuery table named `flights_raw`.
3. Create `flights_cleaned` from `flights_raw` (see the first limit below).
4. Replace `efap-platform-501017` with your own project ID, then run `sql/02` to `sql/10` in order.

`sql/01_silver_append_month.sql` is only for adding a new month later. No keys are stored in this repo.

## Limits

- The query that first built `flights_cleaned` was not saved. `sql/01` shows how a later month was added, including the column type fixes.
- Cancelled flights count as not on time, so these on-time rates can differ from figures that leave them out.
- The average delay in `vw_airline_monthly_delay` divides by all flights, and early arrivals lower it.
- The dashboard shows where and when delays happen. It does not prove why.

## Data

[BTS Airline On-Time Performance data](https://www.transtats.bts.gov/), a public dataset from the U.S. Department of Transportation. The data files are too large to include here.
