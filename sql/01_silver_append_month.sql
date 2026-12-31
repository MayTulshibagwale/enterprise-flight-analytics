-- SILVER LAYER: add one new month from the raw table to flights_cleaned.
-- Fixes two column types and drops an empty trailing column from the BTS file.
INSERT INTO `efap-platform-501017.silver_aviation.flights_cleaned`
SELECT * EXCEPT(string_field_109) REPLACE(
  CAST(Flight_Number_Reporting_Airline AS STRING) AS Flight_Number_Reporting_Airline,
  CAST(ArrDel15 AS INT64) AS ArrDel15
)
FROM `efap-platform-501017.silver_aviation.flights_raw`
WHERE FlightDate BETWEEN '2026-01-01' AND '2026-01-31';
