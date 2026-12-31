/*
  Add a "totalFlights" helper column to fact_flights, set to 1 for every
  row. This lets Looker Studio blends SUM this column to get an accurate
  total flight count per airline, instead of relying on COUNT(flightNumber)
  which behaves unreliably inside a blend (it appears to collapse to the
  blend's grouping grain rather than counting actual flight rows).

  With both isOnTimeAndNotCancelled and totalFlights as plain SUM-able
  columns, the OTP% formula becomes:
    SUM(isOnTimeAndNotCancelled) / SUM(totalFlights)
  -- both are simple SUMs, which we've already proven work correctly
  inside the blend.
*/

DROP TABLE IF EXISTS `efap-platform-501017.gold_aviation.fact_flights`;

CREATE TABLE `efap-platform-501017.gold_aviation.fact_flights`
PARTITION BY flightDate
CLUSTER BY airlineCode, originAirportCode
AS

SELECT
  flightDate                  AS flightDate,
  airlineCode                 AS airlineCode,
  originAirportCode           AS originAirportCode,
  destinationAirportCode      AS destinationAirportCode,
  aircraftTailNumber,
  flightNumber,
  departureDelayMinutes,
  arrivalDelayMinutes,
  isArrivalDelayed15Plus,
  isCancelled,
  cancellationReasonCode,
  isDiverted,
  flightDistanceMiles,
  carrierDelayMinutes,
  weatherDelayMinutes,
  nasDelayMinutes,
  securityDelayMinutes,
  lateAircraftDelayMinutes,

  -- Pre-calculated flag: 1 if on-time AND not cancelled, else 0
  CASE
    WHEN isArrivalDelayed15Plus = 0 AND isCancelled = 0 THEN 1
    ELSE 0
  END AS isOnTimeAndNotCancelled,

  -- Helper column: always 1, so SUM(totalFlights) gives an accurate flight count
  1 AS totalFlights

FROM `efap-platform-501017.silver_aviation.vwFlightPerformance`;
