# Governance

## Access

Workspace `itransision_de_project` on a Fabric trial capacity. Owner has Admin.
Report consumers get Viewer on the workspace, which gives read access to the
report and semantic model but not to the Lakehouses or Warehouse directly.

Row-level security was considered and not implemented — there is no sensitive
or per-user data here. All sources are public open data.

## Secrets

The OpenAQ API key lives in the Fabric dataflow only. It is not in this repo
and not in any notebook. If the key is rotated, update the dataflow.

## Refresh

`pl_master_refresh` runs daily:

Bronze (4 parallel) -> Silver (4 notebooks, 1:1 with their source) -> Gold

Taxi ingestion uses a sliding two-month window because TLC publishes about two
months behind. Old months are never re-fetched; they do not change.

## Data quality rules

Applied in Silver, counted rather than silently dropped:

- Taxi: invalid timestamps, non-positive fares/distances, out-of-range zones,
  implausible durations and speeds. Roughly 8% of rows are rejected.
- Trips with no passenger count are **kept** with a null, not dropped —
  5.8% of trips, and passenger count is not central to the analysis.
- Air quality: only reference-grade monitors, only days with >= 75% hourly
  coverage, negative readings removed. No upper bound — the June 2023
  wildfire smoke (PM2.5 ~200 µg/m³) is real data, not an outlier.
- FX: forward-filled across weekends and holidays, flagged with `is_filled`.

Reconciliation: Gold fact totals must equal Silver row counts. Taxi trips
reconcile at 324,634,052 across both FactTaxiDaily and FactTaxiHourly.

## Known limitations

- The OpenAQ radius (25 km from Manhattan) includes **New Jersey** monitors
  such as Elizabeth and Bayonne. These sit near port and refinery sources and
  show the highest NO2 readings. The dataset is therefore the NYC metropolitan
  airshed, not New York City strictly.
- NO2 coverage is thin in early years — 151 days of 2021 have no reading.
- Ozone monitors run seasonally, so O3 has fewer days per year by design.
- GDP is annual and US-wide. With three to eight data points it provides
  context, not correlation.

## Design decisions

- **Bronze stores files byte-for-byte.** TLC changed column names and types
  three times between 2019 and 2026. Because Bronze was unparsed, this was a
  one-cell fix in Silver rather than a re-ingestion.
- **TRUNCATE + INSERT, not DROP + CREATE,** in `sp_refresh_gold`. Dropping a
  table breaks every relationship and measure in the semantic model.
- **Full refresh, not incremental.** At this volume a full rebuild is cheap,
  idempotent, and cannot drift out of sync. Production would partition by month.
- **Facts store sums and counts only.** Averages of averages are wrong when
  rolled up.
- **Revenue stored in USD**, converted to EUR at query time via DimFX, so an
  ECB restatement flows through automatically.