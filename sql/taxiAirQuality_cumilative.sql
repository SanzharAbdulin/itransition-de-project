DROP TABLE IF EXISTS dbo.FactTaxiDaily;

CREATE TABLE dbo.FactTaxiDaily (
    date_key             INT    NOT NULL,
    pickup_zone_id       INT    NOT NULL,
    trips                BIGINT NULL,
    total_passengers     BIGINT NULL,
    total_distance_miles FLOAT  NULL,
    total_trip_minutes   FLOAT  NULL,
    total_fare_usd       FLOAT  NULL,
    total_tips_usd       FLOAT  NULL,
    total_revenue_usd    FLOAT  NULL
);

INSERT INTO dbo.FactTaxiDaily
    (date_key, pickup_zone_id, trips, total_passengers,
     total_distance_miles, total_trip_minutes,
     total_fare_usd, total_tips_usd, total_revenue_usd)
SELECT
    (YEAR(pickup_date) * 10000) + (MONTH(pickup_date) * 100) + DAY(pickup_date),
    pickup_zone_id,
    COUNT(*),
    SUM(CAST(passenger_count AS BIGINT)),
    SUM(trip_distance),
    SUM(trip_minutes),
    SUM(fare_amount),
    SUM(tip_amount),
    SUM(total_amount)
FROM silver.dbo.taxi_trips
GROUP BY pickup_date, pickup_zone_id;


DROP TABLE IF EXISTS dbo.FactAirQualityDaily;

CREATE TABLE dbo.FactAirQualityDaily (
    date_key      INT         NOT NULL,
    pollutant     VARCHAR(10) NOT NULL,
    units         VARCHAR(10) NULL,
    station_count INT         NULL,
    sum_value     FLOAT       NULL,
    min_value     FLOAT       NULL,
    max_value     FLOAT       NULL
);

INSERT INTO dbo.FactAirQualityDaily
    (date_key, pollutant, units, station_count, sum_value, min_value, max_value)
SELECT
    (YEAR(measurement_date) * 10000) + (MONTH(measurement_date) * 100) + DAY(measurement_date),
    pollutant,
    MAX(units),
    COUNT(*),
    SUM(value),
    MIN(value),
    MAX(value)
FROM silver.dbo.air_quality_daily
GROUP BY measurement_date, pollutant;


DROP TABLE IF EXISTS dbo.FactTaxiHourly;

CREATE TABLE dbo.FactTaxiHourly (
    date_key           INT    NOT NULL,
    pickup_hour        INT    NOT NULL,
    trips              BIGINT NULL,
    total_revenue_usd  FLOAT  NULL,
    total_trip_minutes FLOAT  NULL
);


INSERT INTO dbo.FactTaxiHourly
    (date_key, pickup_hour, trips, total_revenue_usd, total_trip_minutes)
SELECT
    (YEAR(pickup_date) * 10000) + (MONTH(pickup_date) * 100) + DAY(pickup_date),
    pickup_hour,
    COUNT_BIG(*),
    SUM(total_amount),
    SUM(trip_minutes)
FROM silver.dbo.taxi_trips
GROUP BY pickup_date, pickup_hour;

