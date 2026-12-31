/*
  GOLD LAYER  --  dim_dates
  A calendar reference table: one row per date that actually appears
  in the flight data, with useful date parts broken out (year, month,
  day of week, quarter). fact_flights will link to this table by date.

  Source: silver_aviation.vwFlightPerformance (the business view)
*/

CREATE OR REPLACE TABLE `efap-platform-501017.gold_aviation.dim_dates` AS

SELECT DISTINCT
  flightDate                          AS date,
  EXTRACT(YEAR FROM flightDate)       AS year,
  EXTRACT(MONTH FROM flightDate)      AS month,
  EXTRACT(QUARTER FROM flightDate)    AS quarter,
  EXTRACT(DAY FROM flightDate)        AS dayOfMonth,
  FORMAT_DATE('%A', flightDate)       AS dayOfWeekName,
  EXTRACT(DAYOFWEEK FROM flightDate)  AS dayOfWeekNumber,
  -- Weekend flag: BigQuery's DAYOFWEEK gives 1=Sunday, 7=Saturday
  CASE
    WHEN EXTRACT(DAYOFWEEK FROM flightDate) IN (1, 7) THEN TRUE
    ELSE FALSE
  END                                  AS isWeekend,
  FORMAT_DATE('%B', flightDate)       AS monthName

FROM `efap-platform-501017.silver_aviation.vwFlightPerformance`
WHERE flightDate IS NOT NULL

ORDER BY date;
