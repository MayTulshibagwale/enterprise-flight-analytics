/*
  GOLD LAYER  --  dim_airports
  A lookup table: one row per unique airport, with its city and state.
  Since every airport can appear as either an origin or a destination
  in the flight data, we combine both lists and keep only unique airports.

  fact_flights will link to this table TWICE -- once for originAirportCode
  and once for destinationAirportCode (a "role-playing dimension").
*/

CREATE OR REPLACE TABLE `efap-platform-501017.gold_aviation.dim_airports` AS

WITH origin_airports AS (
  SELECT DISTINCT
    originAirportCode AS airportCode,
    originCity         AS city,
    originState        AS state
  FROM `efap-platform-501017.silver_aviation.vwFlightPerformance`
),

destination_airports AS (
  SELECT DISTINCT
    destinationAirportCode AS airportCode,
    destinationCity         AS city,
    destinationState        AS state
  FROM `efap-platform-501017.silver_aviation.vwFlightPerformance`
),

combined AS (
  SELECT * FROM origin_airports
  UNION DISTINCT
  SELECT * FROM destination_airports
)

SELECT
  airportCode,
  city,
  state
FROM combined
ORDER BY airportCode;
