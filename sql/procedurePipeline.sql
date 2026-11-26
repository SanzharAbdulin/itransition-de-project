CREATE PROCEDURE dbo.sp_refresh_gold AS
BEGIN
    TRUNCATE TABLE dbo.DimFX;
    INSERT INTO dbo.DimFX (date_key, rate_date, usd_per_eur, eur_per_usd, is_filled)
    SELECT (YEAR(rate_date) * 10000) + (MONTH(rate_date) * 100) + DAY(rate_date),
           rate_date, usd_per_eur, eur_per_usd, is_filled
    FROM silver.dbo.fx_rates_daily;

    TRUNCATE TABLE dbo.DimGDP;
    INSERT INTO dbo.DimGDP ([year], country_iso3, gdp_usd, gdp_trillions_usd, gdp_yoy_pct)
    SELECT [year], country_iso3, gdp_usd, gdp_trillions_usd, gdp_yoy_pct
    FROM silver.dbo.gdp_annual;

    TRUNCATE TABLE dbo.DimZone;
    INSERT INTO dbo.DimZone (zone_id, borough, zone_name, service_zone)
    SELECT zone_id, borough, zone_name, service_zone FROM silver.dbo.zones;

    TRUNCATE TABLE dbo.DimStation;
    INSERT INTO dbo.DimStation (location_id, location_name, latitude, longitude)
    SELECT location_id, MAX(location_name), MAX(latitude), MAX(longitude)
    FROM silver.dbo.air_quality_daily GROUP BY location_id;

    TRUNCATE TABLE dbo.FactTaxiDaily;
    INSERT INTO dbo.FactTaxiDaily (date_key, pickup_zone_id, trips, total_passengers,
        total_distance_miles, total_trip_minutes, total_fare_usd, total_tips_usd, total_revenue_usd)
    SELECT (YEAR(pickup_date) * 10000) + (MONTH(pickup_date) * 100) + DAY(pickup_date),
           pickup_zone_id, COUNT_BIG(*), SUM(CAST(passenger_count AS BIGINT)),
           SUM(trip_distance), SUM(trip_minutes), SUM(fare_amount), SUM(tip_amount), SUM(total_amount)
    FROM silver.dbo.taxi_trips GROUP BY pickup_date, pickup_zone_id;

    TRUNCATE TABLE dbo.FactTaxiHourly;
    INSERT INTO dbo.FactTaxiHourly (date_key, pickup_hour, trips, total_revenue_usd, total_trip_minutes)
    SELECT (YEAR(pickup_date) * 10000) + (MONTH(pickup_date) * 100) + DAY(pickup_date),
           pickup_hour, COUNT_BIG(*), SUM(total_amount), SUM(trip_minutes)
    FROM silver.dbo.taxi_trips GROUP BY pickup_date, pickup_hour;

    TRUNCATE TABLE dbo.FactAirQualityDaily;
    INSERT INTO dbo.FactAirQualityDaily (date_key, pollutant, units, station_count, sum_value, min_value, max_value)
    SELECT (YEAR(measurement_date) * 10000) + (MONTH(measurement_date) * 100) + DAY(measurement_date),
           pollutant, MAX(units), COUNT(*), SUM(value), MIN(value), MAX(value)
    FROM silver.dbo.air_quality_daily GROUP BY measurement_date, pollutant;

    TRUNCATE TABLE dbo.FactAirQualityStationDaily;
    INSERT INTO dbo.FactAirQualityStationDaily (date_key, location_id, pollutant, units, value, coverage_pct)
    SELECT (YEAR(measurement_date) * 10000) + (MONTH(measurement_date) * 100) + DAY(measurement_date),
           location_id, pollutant, units, value, coverage_pct
    FROM silver.dbo.air_quality_daily;
END;