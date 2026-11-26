SELECT d.full_date,
       SUM(f.total_revenue_usd) AS revenue_usd,
       SUM(f.total_revenue_usd / x.usd_per_eur) AS revenue_eur
FROM dbo.FactTaxiDaily f
JOIN dbo.DimDate d ON d.date_key = f.date_key
JOIN dbo.DimFX   x ON x.date_key = f.date_key
GROUP BY d.full_date;


SELECT COUNT(*) AS rows, SUM(trips) AS total_trips,
       MIN(date_key) AS first_day, MAX(date_key) AS last_day
FROM dbo.FactTaxiDaily;


SELECT [year],
       COUNT(*) AS days,
       SUM(CASE WHEN trips   IS NULL THEN 1 ELSE 0 END) AS days_no_taxi,
       SUM(CASE WHEN no2_ppb IS NULL THEN 1 ELSE 0 END) AS days_no_no2,
       ROUND(AVG(trips), 0)   AS avg_daily_trips,
       ROUND(AVG(no2_ppb), 2) AS avg_no2
FROM dbo.vw_daily_analysis
GROUP BY [year] ORDER BY [year];


select * 
from dbo.FactTaxiHourly;

select * from dbo.DimDate;

SELECT 'fx_not_in_date' AS check_name, COUNT(*) AS n
FROM dbo.DimFX x
LEFT JOIN dbo.DimDate d ON d.date_key = x.date_key
WHERE d.date_key IS NULL
UNION ALL
SELECT 'date_not_in_fx', COUNT(*)
FROM dbo.DimDate d
LEFT JOIN dbo.DimFX x ON x.date_key = d.date_key
WHERE x.date_key IS NULL;

SELECT d.full_date
FROM dbo.DimDate d
LEFT JOIN dbo.DimFX x ON x.date_key = d.date_key
WHERE x.date_key IS NULL
ORDER BY d.full_date;


select * from dbo.DimFX
order by date_key asc;


EXEC dbo.sp_refresh_gold;

SELECT SUM(trips) FROM dbo.FactTaxiDaily;

SELECT MAX(rate_date) FROM silver.dbo.fx_rates_daily;
