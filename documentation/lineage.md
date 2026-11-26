# Lineage

```mermaid
flowchart LR
  TLC["NYC TLC<br/>Parquet"] --> P1["pl_bronze_nyc_taxi<br/><i>pipeline</i>"]
  MISC["taxi_zone_lookup.csv"] --> P2["pl_bronze_reference<br/><i>pipeline</i>"]
  ECB["ECB API<br/>CSV"] --> D1["df_bronze_ecb_fx<br/><i>dataflow</i>"]
  WB["World Bank API<br/>JSON"] --> D2["df_bronze_worldbank_gdp<br/><i>dataflow</i>"]
  AQ["OpenAQ API v3<br/>JSON"] --> D3["df_bronze_openaq<br/><i>dataflow</i>"]

  P1 --> F1["Files/bronze/nyc_taxi/yellow/{YYYY}/{MM}/"]
  P2 --> F2["Files/bronze/reference/"]
  D1 --> T1["dbo.bronze_ecb_fx"]
  D2 --> T2["dbo.bronze_worldbank_gdp"]
  D3 --> T3["dbo.bronze_openaq_measurements"]

  F1 --> N1["nb_silver_taxi"] --> S1["silver.taxi_trips"]
  F2 --> N1b["zones cell"] --> S5["silver.zones"]
  T1 --> N2["nb_silver_fx"] --> S2["silver.fx_rates_daily"]
  T2 --> N3["nb_silver_gdp"] --> S3["silver.gdp_annual"]
  T3 --> N4["nb_silver_air_quality"] --> S4["silver.air_quality_daily"]

  S1 --> G["sp_refresh_gold"]
  S2 --> G
  S3 --> G
  S4 --> G
  S5 --> G
  G --> STAR["gold: 5 dims + 4 facts"]
  STAR --> SM["sm_gold_mobility<br/>Direct Lake"] --> RPT["Power BI report<br/>4 pages"]
```

`pl_master_refresh` orchestrates Bronze -> Silver -> Gold on a daily schedule.