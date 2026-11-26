let
    Source = Json.Document(Web.Contents("https://api.worldbank.org/v2/country/USA/indicator/NY.GDP.MKTP.CD?format=json&per_page=100")),
    Data = Source{1},
    ToTable = Table.FromList(Data, Splitter.SplitByNothing(), null, null, ExtraValues.Error),
    Expanded = Table.ExpandRecordColumn(ToTable, "Column1", {"countryiso3code", "date", "value", "indicator"}, {"country_iso3", "year", "gdp_usd", "indicator"}),
    WithIndicator = Table.ExpandRecordColumn(Expanded, "indicator", {"id", "value"}, {"indicator_id", "indicator_name"}),
    Typed = Table.TransformColumnTypes(WithIndicator, {{"year", Int64.Type}, {"gdp_usd", type number}, {"country_iso3", type text}, {"indicator_id", type text}, {"indicator_name", type text}}),
    NoNulls = Table.SelectRows(Typed, each [gdp_usd] <> null),
    Sorted = Table.Sort(NoNulls, {{"year", Order.Ascending}})
in
    Sorted