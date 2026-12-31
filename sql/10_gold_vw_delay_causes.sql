CREATE OR REPLACE VIEW `efap-platform-501017.gold_aviation.vw_delay_causes` AS
SELECT flightDate, airlineCode, originAirportCode, 'Carrier' AS delayCause, carrierDelayMinutes AS delayMinutes, TRUE AS isControllable
FROM `efap-platform-501017.gold_aviation.fact_flights` WHERE carrierDelayMinutes > 0
UNION ALL
SELECT flightDate, airlineCode, originAirportCode, 'Late Aircraft', lateAircraftDelayMinutes, TRUE
FROM `efap-platform-501017.gold_aviation.fact_flights` WHERE lateAircraftDelayMinutes > 0
UNION ALL
SELECT flightDate, airlineCode, originAirportCode, 'Weather', weatherDelayMinutes, FALSE
FROM `efap-platform-501017.gold_aviation.fact_flights` WHERE weatherDelayMinutes > 0
UNION ALL
SELECT flightDate, airlineCode, originAirportCode, 'NAS', nasDelayMinutes, FALSE
FROM `efap-platform-501017.gold_aviation.fact_flights` WHERE nasDelayMinutes > 0
UNION ALL
SELECT flightDate, airlineCode, originAirportCode, 'Security', securityDelayMinutes, FALSE
FROM `efap-platform-501017.gold_aviation.fact_flights` WHERE securityDelayMinutes > 0;
