-- Read-only, validated candidate SELECT. This file uses existing source tables only.
SELECT *
FROM (
WITH payment_by_date AS (
  SELECT Date_Key, SUM(Payment_Count) AS simulated_payment_events,
    SUM(CAST(ROUND(Payment_Amount * 100) AS INT64)) AS simulated_payment_cents
  FROM `walmart-513512.walmart_dw.Fact_Payment`
  WHERE Date_Key BETWEEN 20150101 AND 20150629
  GROUP BY Date_Key
)
SELECT s.sales_date, s.date_key, s.observed_units, s.reconstructed_sales_lines,
  s.reconstructed_receipts, s.estimated_sales_usd,
  COALESCE(p.simulated_payment_events, 0) AS simulated_payment_events,
  CAST(COALESCE(p.simulated_payment_cents, 0) AS NUMERIC) / 100 AS simulated_payment_usd,
  s.estimated_sales_usd - CAST(COALESCE(p.simulated_payment_cents, 0) AS NUMERIC) / 100 AS difference_usd
FROM (
WITH calendar AS (
  SELECT Date_Key, ANY_VALUE(Full_Date) AS sales_date
  FROM `walmart-513512.walmart_dw.Dim_Date`
  WHERE Date_Key BETWEEN 20150101 AND 20150629
  GROUP BY Date_Key
  HAVING COUNT(*) = 1
     AND COUNTIF(SAFE.PARSE_DATE('%Y%m%d', CAST(Date_Key AS STRING)) = Full_Date) = 1
),
sales AS (
  SELECT Date_Key, SUM(Quantity) AS observed_units, COUNT(*) AS reconstructed_sales_lines,
    COUNT(DISTINCT Sale_ID) AS reconstructed_receipts,
    SUM(CAST(ROUND(Sales_Amount * 100) AS INT64)) AS estimated_sales_cents
  FROM `walmart-513512.walmart_dw.Fact_Sales`
  WHERE Date_Key BETWEEN 20150101 AND 20150629
  GROUP BY Date_Key
)
SELECT c.sales_date, c.Date_Key AS date_key,
  COALESCE(s.observed_units, 0) AS observed_units,
  COALESCE(s.reconstructed_sales_lines, 0) AS reconstructed_sales_lines,
  COALESCE(s.reconstructed_receipts, 0) AS reconstructed_receipts,
  CAST(COALESCE(s.estimated_sales_cents, 0) AS NUMERIC) / 100 AS estimated_sales_usd
FROM calendar c LEFT JOIN sales s USING (Date_Key)
) s LEFT JOIN payment_by_date p ON p.Date_Key = s.date_key
)
WHERE sales_date BETWEEN DATE '2015-01-01' AND DATE '2015-01-07'
ORDER BY sales_date;
