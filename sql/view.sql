CREATE VIEW dbo.vw_daily_analysis AS
WITH taxi AS (
    SELECT date_key,
           SUM(trips)             AS trips,
           SUM(total_revenue_usd) AS revenue_usd,
           SUM(total_distance_miles) AS distance_miles,
           SUM(total_trip_minutes)   AS trip_minutes
    FROM dbo.FactTaxiDaily
    GROUP BY date_key
),
aq AS (
    SELECT date_key,
           SUM(CASE WHEN pollutant = 'no2'  THEN sum_value END)
             / NULLIF(SUM(CASE WHEN pollutant = 'no2'  THEN station_count END), 0) AS no2_ppb,
           SUM(CASE WHEN pollutant = 'pm25' THEN sum_value END)
             / NULLIF(SUM(CASE WHEN pollutant = 'pm25' THEN station_count END), 0) AS pm25_ugm3,
           SUM(CASE WHEN pollutant = 'o3'   THEN sum_value END)
             / NULLIF(SUM(CASE WHEN pollutant = 'o3'   THEN station_count END), 0) AS o3_ppb
    FROM dbo.FactAirQualityDaily
    GROUP BY date_key
)
SELECT
    d.date_key, d.full_date, d.[year], d.[month], d.season,
    d.day_of_week, d.is_weekend,
    t.trips, t.revenue_usd, t.distance_miles, t.trip_minutes,
    t.revenue_usd / NULLIF(x.usd_per_eur, 0) AS revenue_eur,
    x.usd_per_eur, x.is_filled AS fx_is_filled,
    a.no2_ppb, a.pm25_ugm3, a.o3_ppb,
    g.gdp_usd, g.gdp_yoy_pct
FROM dbo.DimDate d
LEFT JOIN taxi      t ON t.date_key = d.date_key
LEFT JOIN aq        a ON a.date_key = d.date_key
LEFT JOIN dbo.DimFX x ON x.date_key = d.date_key
LEFT JOIN dbo.DimGDP g ON g.[year] = d.[year] AND g.country_iso3 = 'USA';