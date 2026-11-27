# NYC Mobility, Air Quality and Economy — Microsoft Fabric

Medallion-architecture data platform combining NYC taxi trips, air quality,
FX rates and US GDP. Built on Microsoft Fabric, covering the 7-year range (from 2019-2026) to see the trends of the long-term picture

## Architecture

Bronze (raw landing) -> Silver (cleaned Delta) -> Gold (star schema) -> Power BI

- Lakehouse `bronze` — raw files and API tables
- Lakehouse `silver` — cleaned, typed, deduplicated Delta tables
- Warehouse `gold` — star schema for reporting
- Semantic model `sm_gold_mobility` (Direct Lake) + report with 4 pages

## Sources

| Source | Format | Tool | Range |
|---|---|---|---|
| NYC TLC yellow taxi | monthly Parquet | Data Factory pipeline | 2019-01 .. 2026-08 |
| ECB daily FX (USD/EUR) | CSV API | Dataflow Gen2 | 2018-12 .. 2026-08 |
| World Bank GDP (USA) | JSON API | Dataflow Gen2 | 1960 .. 2025 |
| OpenAQ air quality | JSON API v3 | Dataflow Gen2 | 2019-01 .. 2026-09 |

Analysis window is 2019-01-01 to 2026-09-01. Taxi data goes back to 2019 so the
COVID period is included — it is the clearest natural experiment in the dataset.

## Repo layout

    notebooks/silver/   PySpark notebooks (exported .ipynb with outputs)
    sql/gold/           Warehouse DDL, view, stored procedure
    dataflows/          Power Query M scripts
    pipelines/          Pipeline definitions and notes
    documentation/      Project documentation, graph, governance, dictionary

## Running it

1. Bronze: run `pl_bronze_nyc_taxi` with a `months` array, plus the three dataflows
2. Silver: run the four notebooks (set `bronze` as default Lakehouse first)
3. Gold: `EXEC dbo.sp_refresh_gold;`

`pl_master_refresh` does all of this on a daily schedule.

## Visualization

1. Pipeline of the whole process:![Orchestrating Pipeline](tests/pipeline.jpg)

## Results
Dashboard could be present to you only via pdf, due to sharing restrictions of my school domain on account: [rpt_mobility.pdf](results/rpt_mobility.pdf)

## Notes

- OpenAQ needs an API key (`X-API-Key`). Not stored in this repo — set it in the dataflow.
- Taxi volumes are large (~325M rows). The Silver notebook has a `SAMPLE_ONLY`
  flag for testing on one month.
