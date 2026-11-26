# Data dictionary

## Units — read this first

| Field | Unit |
|---|---|
| `trip_distance`, `total_distance_miles` | **miles** (TLC native) |
| `no2`, `o3` values | **ppb** (converted from ppm in Silver) |
| `pm25` values | **µg/m³** |
| `usd_per_eur` | USD per 1 EUR — divide USD by this to get EUR |
| all money | USD unless the column says EUR |

## Silver

### `silver.dbo.taxi_trips`
One row per trip. ~325M rows.

| Column | Type | Notes |
|---|---|---|
| pickup_ts, dropoff_ts | timestamp | |
| pickup_date | date | partition key with pickup_year/month |
| pickup_year, pickup_month, pickup_day, pickup_hour | int | derived |
| pickup_dow | int | Spark convention, 1 = Sunday |
| is_weekend | bool | |
| pickup_zone_id, dropoff_zone_id | int | join to DimZone, 1..265 |
| passenger_count | double | **null** where the vendor did not record it (~5.8%) |
| trip_distance | double | miles |
| trip_minutes, avg_speed_mph | double | derived |
| fare_amount, tip_amount, tolls_amount, total_amount | double | USD |

Rows removed: null timestamps, dropoff <= pickup, dates outside the window,
distance <= 0 or > 200, fare or total <= 0, zone id out of range, duration
outside 1..360 min, implied speed > 80 mph. Deduplicated on
(pickup_ts, dropoff_ts, both zones, distance, total).

### `silver.dbo.fx_rates_daily`
One row per calendar day.

| Column | Notes |
|---|---|
| rate_date | every day, including weekends |
| usd_per_eur | ECB reference rate |
| eur_per_usd | 1 / usd_per_eur |
| is_filled | **true = carried forward** from the last business day |

The ECB only publishes on business days, so about 29% of rows are filled.

### `silver.dbo.air_quality_daily`
One row per station per pollutant per day. 50,918 rows.

| Column | Notes |
|---|---|
| measurement_date, location_id, location_name, latitude, longitude | |
| sensor_id, pollutant | pm25, no2, o3 only |
| value, units | normalised — see units table above |
| coverage_pct | % of the day's hours actually observed |

Only reference-grade monitors (`isMonitor = true`) and only days with
**coverage >= 75%** are kept. Low-coverage days produce misleading daily means.

### `silver.dbo.gdp_annual`
US GDP by year, 1960-2025, with `gdp_yoy_pct` derived by a lag window.

### `silver.dbo.zones`
265 taxi zones from the TLC lookup file.

## Gold

| Table | Grain |
|---|---|
| DimDate | day, 2019-01-01 .. 2026-08-31 |
| DimZone | taxi zone |
| DimStation | air quality monitor |
| DimFX | day |
| DimGDP | year |
| FactTaxiDaily | date x pickup zone |
| FactTaxiHourly | date x hour |
| FactAirQualityDaily | date x pollutant (city level) |
| FactAirQualityStationDaily | date x station x pollutant |

Facts hold only **additive** measures — sums and counts, no averages.
Averages are computed in DAX as SUM/SUM so they stay correct when rolled up.