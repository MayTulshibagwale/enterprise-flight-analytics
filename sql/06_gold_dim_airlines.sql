/*
  GOLD LAYER  --  dim_airlines
  A lookup table: one row per unique airline, mapping the short
  reporting code to its full official name (verified against the
  official BTS airline codes list).

  17 airlines total, based on the codes present in this dataset.

  Built in two simple steps:
    1. Create an empty table with the two columns
    2. Insert each airline as a normal row
*/

-- STEP 1: Create an empty table with the columns defined
CREATE OR REPLACE TABLE `efap-platform-501017.gold_aviation.dim_airlines` (
  airlineCode STRING,
  airlineName STRING
);

-- STEP 2: Add each airline as a row
INSERT INTO `efap-platform-501017.gold_aviation.dim_airlines` (airlineCode, airlineName)
VALUES
  ('WN', 'Southwest Airlines Co.'),
  ('DL', 'Delta Air Lines Inc.'),
  ('AA', 'American Airlines Inc.'),
  ('OO', 'SkyWest Airlines Inc.'),
  ('UA', 'United Air Lines Inc.'),
  ('YX', 'Republic Airline'),
  ('MQ', 'Envoy Air Inc.'),
  ('B6', 'JetBlue Airways'),
  ('AS', 'Alaska Airlines Inc.'),
  ('NK', 'Spirit Air Lines'),
  ('OH', 'PSA Airlines Inc.'),
  ('9E', 'Endeavor Air Inc.'),
  ('F9', 'Frontier Airlines Inc.'),
  ('G4', 'Allegiant Air'),
  ('HA', 'Hawaiian Airlines Inc.'),
  ('YV', 'Mesa Airlines Inc.'),
  ('QX', 'Horizon Air');
