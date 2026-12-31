-- Queries used to check the dashboard numbers against the fact table.

-- Overall Completion Rate across all years
SELECT
  COUNT(*) AS total_flights,
  COUNTIF(isCancelled = 0) AS completed_flights,
  COUNTIF(isCancelled = 1) AS cancelled_flights,
  ROUND(COUNTIF(isCancelled = 0) / COUNT(*) * 100, 2) AS completion_rate_pct
FROM `efap-platform-501017.gold_aviation.fact_flights`;

-- Overall On-Time Performance across all years
SELECT
  COUNT(*) AS total_flights,
  COUNTIF(isArrivalDelayed15Plus = 0 AND isCancelled = 0) AS on_time_flights,
  ROUND(COUNTIF(isArrivalDelayed15Plus = 0 AND isCancelled = 0) / COUNT(*) * 100, 2) AS otp_pct
FROM `efap-platform-501017.gold_aviation.fact_flights`;

-- Cross-check dashboard: ORD + United + Jan 2025
SELECT
  COUNT(*) AS total_flights,
  -- On-Time Performance %
  ROUND(COUNTIF(isArrivalDelayed15Plus = 0 AND isCancelled = 0) / COUNT(*) * 100, 2) AS otp_pct,
  -- Completion Rate %
  ROUND(COUNTIF(isCancelled = 0) / COUNT(*) * 100, 2) AS completion_rate_pct,
  -- Delay Rate %
  ROUND(COUNTIF(isArrivalDelayed15Plus = 1) / COUNT(*) * 100, 2) AS delay_rate_pct
FROM `efap-platform-501017.gold_aviation.fact_flights`
WHERE originAirportCode = 'ORD'
  AND airlineCode = 'UA'
  AND flightDate BETWEEN '2025-01-01' AND '2025-01-31';

-- Compare the derived on-time field vs raw definition, same filters
SELECT
  COUNT(*) AS total_flights,
  -- Dashboard's field
  ROUND(SUM(isOnTimeAndNotCancelled) / COUNT(*) * 100, 2) AS otp_from_derived_field,
  -- Raw definition
  ROUND(COUNTIF(isArrivalDelayed15Plus = 0 AND isCancelled = 0) / COUNT(*) * 100, 2) AS otp_from_raw_logic
FROM `efap-platform-501017.gold_aviation.fact_flights`
WHERE originAirportCode = 'ORD'
  AND airlineCode = 'UA'
  AND flightDate BETWEEN '2025-01-01' AND '2025-01-31';

-- Cross-check SkyWest's OTP% directly against the source data
SELECT
  airlineCode,
  COUNT(*) AS totalFlights,
  SUM(isOnTimeAndNotCancelled) AS onTimeFlights,
  ROUND(100 * SUM(isOnTimeAndNotCancelled) / COUNT(*), 2) AS otpPercentage
FROM `efap-platform-501017.gold_aviation.fact_flights`
WHERE airlineCode = 'OO'
GROUP BY airlineCode;
