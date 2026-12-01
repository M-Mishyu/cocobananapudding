WITH calendar AS (
  SELECT Full_Date AS sales_date, Date_Key AS date_key
  FROM `walmart-513512.walmart_dw.Dim_Date` WHERE Full_Date BETWEEN DATE '2015-01-01' AND DATE '2015-06-29'
),
actual AS (SELECT sales_date, date_key, observed_units, reconstructed_sales_lines, reconstructed_receipts, estimated_sales_usd, simulated_payment_events, simulated_payment_usd, difference_usd FROM {{v_date_drill_across}}),
streams AS (
  SELECT Date_Key, Sale_ID, Quantity, Sales_Fact_ID, ROUND(CAST(Sales_Amount AS NUMERIC), 2) AS sales_value,
    CAST(NULL AS INT64) AS events, CAST(NULL AS NUMERIC) AS payment_value
  FROM `walmart-513512.walmart_dw.Fact_Sales` WHERE Date_Key BETWEEN 20150101 AND 20150629
  UNION ALL
  SELECT Date_Key, NULL, NULL, NULL, NULL, Payment_Count, ROUND(CAST(Payment_Amount AS NUMERIC), 2)
  FROM `walmart-513512.walmart_dw.Fact_Payment` WHERE Date_Key BETWEEN 20150101 AND 20150629
),
expected AS (
  SELECT d.sales_date, d.date_key, COALESCE(SUM(f.Quantity),0) AS observed_units,
    COUNT(f.Sales_Fact_ID) AS reconstructed_sales_lines, COUNT(DISTINCT f.Sale_ID) AS reconstructed_receipts,
    COALESCE(SUM(f.sales_value),0) AS estimated_sales_usd,
    COALESCE(SUM(f.events),0) AS simulated_payment_events,
    COALESCE(SUM(f.payment_value),0) AS simulated_payment_usd,
    COALESCE(SUM(f.sales_value),0) - COALESCE(SUM(f.payment_value),0) AS difference_usd
  FROM calendar d LEFT JOIN streams f ON d.date_key = f.Date_Key
  GROUP BY d.sales_date, d.date_key
)
SELECT
  (SELECT COUNT(*) FROM actual) AS actual_rows,
  (SELECT COUNT(*) FROM expected) AS expected_rows,
  (SELECT COUNT(*) FROM (SELECT * FROM actual EXCEPT DISTINCT SELECT * FROM expected)) AS unexpected_rows,
  (SELECT COUNT(*) FROM (SELECT * FROM expected EXCEPT DISTINCT SELECT * FROM actual)) AS missing_rows,
  (SELECT COUNT(*) FROM (SELECT date_key FROM actual GROUP BY date_key HAVING COUNT(*) > 1)) AS duplicate_grain_groups;
