let
    ApiKey   = "my_api_key_here",
    Base     = "https://api.openaq.org",
    Headers  = [#"X-API-Key" = ApiKey],
    DateFrom = "2019-01-01",
    DateTo   = "2026-09-01",
    Pages    = {1, 2, 3},

    GetJson = (relPath as text, query as record) as record =>
        Json.Document(Web.Contents(Base, [RelativePath = relPath, Query = query, Headers = Headers])),

     FetchPage = (sid as number, pageNo as number) as list =>
        Function.InvokeAfter(
            () => try GetJson("v3/sensors/" & Text.From(sid) & "/days",
                              [date_from = DateFrom, date_to = DateTo,
                               limit = "1000", page = Text.From(pageNo)])[results]
                  otherwise {},
            #duration(0, 0, 0, 1)),

    LocRes    = GetJson("v3/locations", [coordinates = "40.7128,-74.0060", radius = "25000", limit = "1000"]),
    Locations = Table.FromList(LocRes[results], Splitter.SplitByNothing(), null, null, ExtraValues.Error),
    LocExp    = Table.ExpandRecordColumn(Locations, "Column1", {"id", "name", "isMonitor", "coordinates", "sensors"}, {"location_id", "location_name", "is_monitor", "coordinates", "sensors"}),
    Monitors  = Table.SelectRows(LocExp, each [is_monitor] = true),
    LatLon    = Table.ExpandRecordColumn(Monitors, "coordinates", {"latitude", "longitude"}, {"latitude", "longitude"}),

    SensorRows = Table.ExpandListColumn(LatLon, "sensors"),
    SensorExp  = Table.ExpandRecordColumn(SensorRows, "sensors", {"id", "parameter"}, {"sensor_id", "parameter"}),
    ParamExp   = Table.ExpandRecordColumn(SensorExp, "parameter", {"name", "units"}, {"pollutant", "units"}),
    Wanted     = Table.SelectRows(ParamExp, each List.Contains({"pm25", "no2", "o3"}, [pollutant])),

    AddDays = Table.AddColumn(Wanted, "daily", each
        List.Combine(List.Transform(Pages, (p) => FetchPage([sensor_id], p)))),
    Alive   = Table.SelectRows(AddDays, each [daily] <> null and List.Count([daily]) > 0),

    DayRows = Table.ExpandListColumn(Alive, "daily"),
    DayExp  = Table.ExpandRecordColumn(DayRows, "daily", {"value", "period", "coverage"}, {"value", "period", "coverage"}),
    CovExp  = Table.ExpandRecordColumn(DayExp, "coverage", {"percentComplete"}, {"coverage_pct"}),
    Good    = Table.SelectRows(CovExp, each [coverage_pct] <> null and [coverage_pct] >= 75),
    PerExp  = Table.ExpandRecordColumn(Good, "period", {"datetimeFrom"}, {"datetimeFrom"}),
    DtExp   = Table.ExpandRecordColumn(PerExp, "datetimeFrom", {"local"}, {"local_ts"}),
    AddDate = Table.AddColumn(DtExp, "measurement_date", each Date.From(Text.Start([local_ts], 10)), type date),

    Final = Table.SelectColumns(AddDate, {"location_id", "location_name", "latitude", "longitude", "sensor_id", "pollutant", "units", "measurement_date", "value", "coverage_pct"}),
    Typed = Table.TransformColumnTypes(Final, {
        {"location_id",      Int64.Type},
        {"location_name",    type text},
        {"latitude",         type number},
        {"longitude",        type number},
        {"sensor_id",        Int64.Type},
        {"pollutant",        type text},
        {"units",            type text},
        {"measurement_date", type date},
        {"value",            type number},
        {"coverage_pct",     type number}
    })
in
    Typed