/*
  DATA QUALITY TEST SUITE  --  dqTestResults
  Runs 12 data quality tests against the business view (vwFlightPerformance)
  and saves the results into a table you can build a dashboard on.

  Each test produces one row with: which test, what it checks, how many
  records were checked, how many failed, the pass rate %, and a PASS/WARN/FAIL status.

  Re-run this anytime to refresh the results (CREATE OR REPLACE rebuilds the table).

  Test categories:
    Completeness  = is the data present / not missing?
    Validity      = are the values in the allowed format / range?
    Consistency   = do related columns agree with each other?
    Timeliness    = are the dates sensible (not future / out of range)?
*/

CREATE OR REPLACE TABLE `efap-platform-501017.silver_aviation.dqTestResults` AS

-- TEST 1: Flight date should never be missing
SELECT
  'DQ01' AS testId,
  'Flight date is never null' AS testName,
  'Completeness' AS testCategory,
  'flightDate' AS columnTested,
  COUNT(*) AS recordsChecked,
  COUNTIF(flightDate IS NULL) AS recordsFailed,
  ROUND(100 * (1 - SAFE_DIVIDE(COUNTIF(flightDate IS NULL), COUNT(*))), 2) AS passRatePct,
  CASE WHEN COUNTIF(flightDate IS NULL) = 0 THEN 'PASS' ELSE 'FAIL' END AS testStatus,
  CURRENT_TIMESTAMP() AS testRunTime
FROM `efap-platform-501017.silver_aviation.vwFlightPerformance`

UNION ALL
-- TEST 2: Airline code should never be missing
SELECT 'DQ02', 'Airline code is never null', 'Completeness', 'airlineCode',
  COUNT(*), COUNTIF(airlineCode IS NULL OR TRIM(airlineCode) = ''),
  ROUND(100 * (1 - SAFE_DIVIDE(COUNTIF(airlineCode IS NULL OR TRIM(airlineCode) = ''), COUNT(*))), 2),
  CASE WHEN COUNTIF(airlineCode IS NULL OR TRIM(airlineCode) = '') = 0 THEN 'PASS' ELSE 'FAIL' END,
  CURRENT_TIMESTAMP()
FROM `efap-platform-501017.silver_aviation.vwFlightPerformance`

UNION ALL
-- TEST 3: Origin airport code must be exactly 3 letters
SELECT 'DQ03', 'Origin airport code is 3 characters', 'Validity', 'originAirportCode',
  COUNT(*), COUNTIF(LENGTH(originAirportCode) != 3),
  ROUND(100 * (1 - SAFE_DIVIDE(COUNTIF(LENGTH(originAirportCode) != 3), COUNT(*))), 2),
  CASE WHEN COUNTIF(LENGTH(originAirportCode) != 3) = 0 THEN 'PASS' ELSE 'FAIL' END,
  CURRENT_TIMESTAMP()
FROM `efap-platform-501017.silver_aviation.vwFlightPerformance`

UNION ALL
-- TEST 4: Destination airport code must be exactly 3 letters
SELECT 'DQ04', 'Destination airport code is 3 characters', 'Validity', 'destinationAirportCode',
  COUNT(*), COUNTIF(LENGTH(destinationAirportCode) != 3),
  ROUND(100 * (1 - SAFE_DIVIDE(COUNTIF(LENGTH(destinationAirportCode) != 3), COUNT(*))), 2),
  CASE WHEN COUNTIF(LENGTH(destinationAirportCode) != 3) = 0 THEN 'PASS' ELSE 'FAIL' END,
  CURRENT_TIMESTAMP()
FROM `efap-platform-501017.silver_aviation.vwFlightPerformance`

UNION ALL
-- TEST 5: Cancelled flag must be 0 or 1
SELECT 'DQ05', 'Cancelled flag is 0 or 1', 'Validity', 'isCancelled',
  COUNT(*), COUNTIF(isCancelled NOT IN (0, 1)),
  ROUND(100 * (1 - SAFE_DIVIDE(COUNTIF(isCancelled NOT IN (0, 1)), COUNT(*))), 2),
  CASE WHEN COUNTIF(isCancelled NOT IN (0, 1)) = 0 THEN 'PASS' ELSE 'FAIL' END,
  CURRENT_TIMESTAMP()
FROM `efap-platform-501017.silver_aviation.vwFlightPerformance`

UNION ALL
-- TEST 6: Cancellation reason must be A/B/C/D (or null when not cancelled)
SELECT 'DQ06', 'Cancellation reason code is valid (A/B/C/D)', 'Validity', 'cancellationReasonCode',
  COUNT(*), COUNTIF(cancellationReasonCode IS NOT NULL AND cancellationReasonCode NOT IN ('A','B','C','D')),
  ROUND(100 * (1 - SAFE_DIVIDE(COUNTIF(cancellationReasonCode IS NOT NULL AND cancellationReasonCode NOT IN ('A','B','C','D')), COUNT(*))), 2),
  CASE WHEN COUNTIF(cancellationReasonCode IS NOT NULL AND cancellationReasonCode NOT IN ('A','B','C','D')) = 0 THEN 'PASS' ELSE 'FAIL' END,
  CURRENT_TIMESTAMP()
FROM `efap-platform-501017.silver_aviation.vwFlightPerformance`

UNION ALL
-- TEST 7: The 15-min-late flag must agree with the actual arrival delay
SELECT 'DQ07', 'Late flag matches arrival delay (>=15 -> 1)', 'Consistency', 'isArrivalDelayed15Plus',
  COUNT(*), COUNTIF(arrivalDelayMinutes >= 15 AND isArrivalDelayed15Plus != 1),
  ROUND(100 * (1 - SAFE_DIVIDE(COUNTIF(arrivalDelayMinutes >= 15 AND isArrivalDelayed15Plus != 1), COUNT(*))), 2),
  CASE WHEN COUNTIF(arrivalDelayMinutes >= 15 AND isArrivalDelayed15Plus != 1) = 0 THEN 'PASS' ELSE 'FAIL' END,
  CURRENT_TIMESTAMP()
FROM `efap-platform-501017.silver_aviation.vwFlightPerformance`

UNION ALL
-- TEST 8: A flight should not start and end at the same airport
SELECT 'DQ08', 'Origin and destination are different', 'Validity', 'originAirportCode / destinationAirportCode',
  COUNT(*), COUNTIF(originAirportCode = destinationAirportCode),
  ROUND(100 * (1 - SAFE_DIVIDE(COUNTIF(originAirportCode = destinationAirportCode), COUNT(*))), 2),
  CASE WHEN COUNTIF(originAirportCode = destinationAirportCode) = 0 THEN 'PASS' ELSE 'FAIL' END,
  CURRENT_TIMESTAMP()
FROM `efap-platform-501017.silver_aviation.vwFlightPerformance`

UNION ALL
-- TEST 9: Flight dates must fall within the expected 2021-2025 range (nothing in the future)
SELECT 'DQ09', 'Flight date within expected range', 'Timeliness', 'flightDate',
  COUNT(*), COUNTIF(flightDate > CURRENT_DATE() OR flightDate < DATE '2021-01-01'),
  ROUND(100 * (1 - SAFE_DIVIDE(COUNTIF(flightDate > CURRENT_DATE() OR flightDate < DATE '2021-01-01'), COUNT(*))), 2),
  CASE WHEN COUNTIF(flightDate > CURRENT_DATE() OR flightDate < DATE '2021-01-01') = 0 THEN 'PASS' ELSE 'FAIL' END,
  CURRENT_TIMESTAMP()
FROM `efap-platform-501017.silver_aviation.vwFlightPerformance`

UNION ALL
-- TEST 10: Arrival delays should be within a plausible range (-2h to +48h). Small % of outliers = WARN.
SELECT 'DQ10', 'Arrival delay within sane range', 'Validity', 'arrivalDelayMinutes',
  COUNT(*), COUNTIF(arrivalDelayMinutes < -120 OR arrivalDelayMinutes > 2880),
  ROUND(100 * (1 - SAFE_DIVIDE(COUNTIF(arrivalDelayMinutes < -120 OR arrivalDelayMinutes > 2880), COUNT(*))), 2),
  CASE
    WHEN COUNTIF(arrivalDelayMinutes < -120 OR arrivalDelayMinutes > 2880) = 0 THEN 'PASS'
    WHEN SAFE_DIVIDE(COUNTIF(arrivalDelayMinutes < -120 OR arrivalDelayMinutes > 2880), COUNT(*)) < 0.01 THEN 'WARN'
    ELSE 'FAIL'
  END,
  CURRENT_TIMESTAMP()
FROM `efap-platform-501017.silver_aviation.vwFlightPerformance`

UNION ALL
-- TEST 11: On-time flights should have zero delay-cause minutes
SELECT 'DQ11', 'Delay causes are zero when flight is on time', 'Consistency', 'delay cause columns',
  COUNT(*), COUNTIF(isArrivalDelayed15Plus = 0 AND (
      COALESCE(carrierDelayMinutes,0) + COALESCE(weatherDelayMinutes,0) + COALESCE(nasDelayMinutes,0)
    + COALESCE(securityDelayMinutes,0) + COALESCE(lateAircraftDelayMinutes,0)) > 0),
  ROUND(100 * (1 - SAFE_DIVIDE(COUNTIF(isArrivalDelayed15Plus = 0 AND (
      COALESCE(carrierDelayMinutes,0) + COALESCE(weatherDelayMinutes,0) + COALESCE(nasDelayMinutes,0)
    + COALESCE(securityDelayMinutes,0) + COALESCE(lateAircraftDelayMinutes,0)) > 0), COUNT(*))), 2),
  CASE WHEN COUNTIF(isArrivalDelayed15Plus = 0 AND (
      COALESCE(carrierDelayMinutes,0) + COALESCE(weatherDelayMinutes,0) + COALESCE(nasDelayMinutes,0)
    + COALESCE(securityDelayMinutes,0) + COALESCE(lateAircraftDelayMinutes,0)) > 0) = 0 THEN 'PASS' ELSE 'FAIL' END,
  CURRENT_TIMESTAMP()
FROM `efap-platform-501017.silver_aviation.vwFlightPerformance`

UNION ALL
-- TEST 12: Track how many aircraft tail numbers are UNKNOWN. Under 1% = WARN, over = FAIL.
SELECT 'DQ12', 'Aircraft tail number is known', 'Completeness', 'aircraftTailNumber',
  COUNT(*), COUNTIF(aircraftTailNumber = 'UNKNOWN'),
  ROUND(100 * (1 - SAFE_DIVIDE(COUNTIF(aircraftTailNumber = 'UNKNOWN'), COUNT(*))), 2),
  CASE
    WHEN COUNTIF(aircraftTailNumber = 'UNKNOWN') = 0 THEN 'PASS'
    WHEN SAFE_DIVIDE(COUNTIF(aircraftTailNumber = 'UNKNOWN'), COUNT(*)) < 0.01 THEN 'WARN'
    ELSE 'FAIL'
  END,
  CURRENT_TIMESTAMP()
FROM `efap-platform-501017.silver_aviation.vwFlightPerformance`

ORDER BY testId;
