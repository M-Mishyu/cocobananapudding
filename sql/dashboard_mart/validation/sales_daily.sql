WITH calendar AS (
  SELECT Full_Date AS sales_date, Date_Key AS date_key
  FROM `walmart-513512.walmart_dw.Dim_Date` WHERE Full_Date BETWEEN DATE '2015-01-01' AND DATE '2015-06-29'
),
actual AS (
  SELECT sales_date, date_key, observed_units, reconstructed_sales_lines, reconstructed_receipts, estimated_sales_usd FROM {{v_sales_daily}}
),
expected AS (
  SELECT d.sales_date, d.date_key, COALESCE(SUM(s.Quantity), 0) AS observed_units, COUNT(s.Sales_Fact_ID) AS reconstructed_sales_lines,
    COUNT(DISTINCT s.Sale_ID) AS reconstructed_receipts, COALESCE(SUM(ROUND(CAST(s.Sales_Amount AS NUMERIC), 2)), 0) AS estimated_sales_usd
  FROM calendar d LEFT JOIN `walmart-513512.walmart_dw.Fact_Sales` s ON d.date_key = s.Date_Key
  GROUP BY d.sales_date, d.date_key
)
SELECT
  (SELECT COUNT(*) FROM actual) AS actual_rows,
  (SELECT COUNT(*) FROM expected) AS expected_rows,
  (SELECT COUNT(*) FROM (SELECT * FROM actual EXCEPT DISTINCT SELECT * FROM expected)) AS unexpected_rows,
  (SELECT COUNT(*) FROM (SELECT * FROM expected EXCEPT DISTINCT SELECT * FROM actual)) AS missing_rows,
  (SELECT COUNT(*) FROM (SELECT date_key FROM actual GROUP BY date_key HAVING COUNT(*) > 1)) AS duplicate_grain_groups;
