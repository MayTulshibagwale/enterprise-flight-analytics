CREATE OR REPLACE VIEW `efap-platform-501017.silver_aviation.vwFlightPerformance` AS
SELECT
  -- Dates
  FlightDate                        AS flightDate,
  Year                              AS flightYear,
  Month                             AS flightMonth,

  -- Airline & aircraft
  Reporting_Airline                 AS airlineCode,
  Tail_Number                       AS aircraftTailNumber,
  Flight_Number_Reporting_Airline   AS flightNumber,

  -- Origin
  Origin                            AS originAirportCode,
  OriginCityName                    AS originCity,
  OriginState                       AS originState,

  -- Destination
  Dest                              AS destinationAirportCode,
  DestCityName                      AS destinationCity,
  DestState                         AS destinationState,

  -- Delays (in minutes)
  DepDelay                          AS departureDelayMinutes,
  ArrDelay                          AS arrivalDelayMinutes,
  ArrDel15                          AS isArrivalDelayed15Plus,

  -- Cancellation & diversion
  Cancelled                         AS isCancelled,
  CancellationCode                  AS cancellationReasonCode,
  Diverted                          AS isDiverted,

  -- Flight facts
  Distance                          AS flightDistanceMiles,

  -- Delay causes (in minutes)
  CarrierDelay                      AS carrierDelayMinutes,
  WeatherDelay                      AS weatherDelayMinutes,
  NASDelay                          AS nasDelayMinutes,
  SecurityDelay                     AS securityDelayMinutes,
  LateAircraftDelay                 AS lateAircraftDelayMinutes

FROM `efap-platform-501017.silver_aviation.flights_cleaned`;
