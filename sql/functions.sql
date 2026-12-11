-- Shared scalar functions. They need no data, so tests can load this file on an empty connection.

-- Analysis period: Jan 2017 to Aug 2018 (full months only, see docs/decisions.md).
CREATE OR REPLACE MACRO in_period(ts) AS
    ts >= TIMESTAMP '2017-01-01' AND ts < TIMESTAMP '2018-09-01';

-- Great-circle distance in km between two lat/lng points (straight line, not road distance).
CREATE OR REPLACE MACRO haversine_km(lat1, lng1, lat2, lng2) AS
    2 * 6371 * ASIN(SQRT(
        POW(SIN(RADIANS(lat2 - lat1) / 2), 2)
        + COS(RADIANS(lat1)) * COS(RADIANS(lat2)) * POW(SIN(RADIANS(lng2 - lng1) / 2), 2)
    ));
