CREATE OR REPLACE VIEW `efap-platform-501017.gold_aviation.vw_airline_monthly_delay` AS
SELECT
  f.airlineCode,
  a.airlineName,
  DATE_TRUNC(f.flightDate, MONTH)              AS flightMonth,
  COUNT(*)                                      AS totalFlights,
  ROUND(SUM(f.arrivalDelayMinutes)/COUNT(*), 1) AS avgDelayPerFlight
FROM `efap-platform-501017.gold_aviation.fact_flights` f
LEFT JOIN `efap-platform-501017.gold_aviation.dim_airlines` a
  ON f.airlineCode = a.airlineCode
GROUP BY f.airlineCode, a.airlineName, DATE_TRUNC(f.flightDate, MONTH);
