DROP TABLE IF EXISTS dbo.DimDate;

CREATE TABLE dbo.DimDate AS
WITH digits AS (
    SELECT d FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS v(d)
),
numbers AS (
    SELECT ones.d + tens.d * 10 + hundreds.d * 100 + thousands.d * 1000 AS day_offset
    FROM digits AS ones
    CROSS JOIN digits AS tens
    CROSS JOIN digits AS hundreds
    CROSS JOIN digits AS thousands
),
calendar_dates AS (
    SELECT DATEADD(DAY, day_offset, CAST('2019-01-01' AS DATE)) AS full_date
    FROM numbers
    WHERE day_offset <= DATEDIFF(DAY, CAST('2019-01-01' AS DATE), CAST('2026-09-01' AS DATE))
),
enriched_dates AS (
    SELECT
        full_date,
        YEAR(full_date)                AS [year],
        DATEPART(QUARTER, full_date)   AS [quarter],
        MONTH(full_date)               AS [month],
        CAST(DATENAME(MONTH, full_date)   AS VARCHAR(12)) AS month_name,
        DAY(full_date)                 AS [day],
        CAST(DATENAME(WEEKDAY, full_date) AS VARCHAR(12)) AS day_name,
        DATEPART(ISO_WEEK, full_date)  AS iso_week,
        ((DATEPART(WEEKDAY, full_date) + @@DATEFIRST - 2) % 7) + 1 AS iso_day_of_week,
        CAST(CASE
            WHEN MONTH(full_date) IN (12, 1, 2) THEN 'Winter'
            WHEN MONTH(full_date) IN (3, 4, 5)  THEN 'Spring'
            WHEN MONTH(full_date) IN (6, 7, 8)  THEN 'Summer'
            ELSE 'Autumn'
        END AS VARCHAR(6)) AS season
    FROM calendar_dates
)
SELECT
    ([year] * 10000) + ([month] * 100) + [day] AS date_key,
    full_date, [year], [quarter], [month], month_name, [day],
    iso_day_of_week AS day_of_week,
    day_name,
    CAST(CASE WHEN iso_day_of_week IN (6, 7) THEN 1 ELSE 0 END AS BIT) AS is_weekend,
    iso_week,
    season
FROM enriched_dates;


select * from dbo.DimDate;

-- =====================================================

CREATE TABLE dbo.DimZone AS
SELECT zone_id, borough, zone_name, service_zone
FROM silver.dbo.zones;
-- =====================================================

CREATE TABLE dbo.DimFX AS
SELECT
    YEAR(rate_date) * 10000 + MONTH(rate_date) * 100 + DAY(rate_date) AS date_key,
    rate_date,
    usd_per_eur,
    eur_per_usd,
    is_filled
FROM silver.dbo.fx_rates_daily;
-- =====================================================

CREATE TABLE dbo.DimGDP AS
SELECT [year], country_iso3, gdp_usd, gdp_trillions_usd, gdp_yoy_pct
FROM silver.dbo.gdp_annual;



SELECT 'DimDate' t, COUNT(*) n FROM dbo.DimDate
UNION ALL SELECT 'DimZone', COUNT(*) FROM dbo.DimZone
UNION ALL SELECT 'DimFX',   COUNT(*) FROM dbo.DimFX
UNION ALL SELECT 'DimGDP',  COUNT(*) FROM dbo.DimGDP;



SELECT TOP 8 full_date, day_of_week, day_name, is_weekend, season
FROM dbo.DimDate ORDER BY full_date;

-- =====================================================


DROP TABLE IF EXISTS dbo.DimStation;

CREATE TABLE dbo.DimStation (
    location_id   INT NOT NULL,
    location_name VARCHAR(100) NULL,
    latitude      FLOAT NULL,
    longitude     FLOAT NULL
);

INSERT INTO dbo.DimStation (location_id, location_name, latitude, longitude)
SELECT location_id, MAX(location_name), MAX(latitude), MAX(longitude)
FROM silver.dbo.air_quality_daily
GROUP BY location_id;
-- =====================================================

DROP TABLE IF EXISTS dbo.FactAirQualityStationDaily;

CREATE TABLE dbo.FactAirQualityStationDaily (
    date_key     INT NOT NULL,
    location_id  INT NOT NULL,
    pollutant    VARCHAR(10) NOT NULL,
    units        VARCHAR(10) NULL,
    value        FLOAT NULL,
    coverage_pct FLOAT NULL
);

INSERT INTO dbo.FactAirQualityStationDaily
    (date_key, location_id, pollutant, units, value, coverage_pct)
SELECT
    (YEAR(measurement_date) * 10000) + (MONTH(measurement_date) * 100) + DAY(measurement_date),
    location_id, pollutant, units, value, coverage_pct
FROM silver.dbo.air_quality_daily;

-- =====================================================