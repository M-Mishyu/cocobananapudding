WITH calendar AS (
  SELECT Full_Date AS sales_date, Date_Key AS date_key
  FROM `walmart-513512.walmart_dw.Dim_Date` WHERE Full_Date BETWEEN DATE '2015-01-01' AND DATE '2015-06-29'
),
actual AS (SELECT sales_date, date_key, product_key, product_id, product_name, observed_units, reconstructed_sales_lines, estimated_sales_usd FROM {{v_product_performance_daily}}),
expected AS (
  SELECT d.sales_date, d.date_key, s.Product_Key AS product_key,
    p.Product_ID AS product_id, p.Product_Name AS product_name,
    SUM(s.Quantity) AS observed_units, COUNT(*) AS reconstructed_sales_lines, COALESCE(SUM(ROUND(CAST(s.Sales_Amount AS NUMERIC), 2)), 0) AS estimated_sales_usd
  FROM `walmart-513512.walmart_dw.Fact_Sales` s
  JOIN calendar d ON s.Date_Key = d.date_key
  LEFT JOIN `walmart-513512.walmart_dw.Dim_Product` p USING (Product_Key)
  GROUP BY d.sales_date, d.date_key, s.Product_Key, p.Product_ID, p.Product_Name
)
SELECT
  (SELECT COUNT(*) FROM actual) AS actual_rows,
  (SELECT COUNT(*) FROM expected) AS expected_rows,
  (SELECT COUNT(*) FROM (SELECT * FROM actual EXCEPT DISTINCT SELECT * FROM expected)) AS unexpected_rows,
  (SELECT COUNT(*) FROM (SELECT * FROM expected EXCEPT DISTINCT SELECT * FROM actual)) AS missing_rows,
  (SELECT COUNT(*) FROM (SELECT date_key, product_key FROM actual GROUP BY date_key, product_key HAVING COUNT(*) > 1)) AS duplicate_grain_groups;
