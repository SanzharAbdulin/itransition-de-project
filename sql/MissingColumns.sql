ALTER TABLE dbo.DimDate ADD year_month_key INT NULL, year_month VARCHAR(7) NULL;

UPDATE dbo.DimDate
SET year_month_key = ([year] * 100) + [month],
    year_month      = CAST([year] AS VARCHAR(4)) + '-' + RIGHT('0' + CAST([month] AS VARCHAR(2)), 2);