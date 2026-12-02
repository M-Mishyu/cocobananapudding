WITH calendar AS (
  SELECT Full_Date AS sales_date, Date_Key AS date_key
  FROM `walmart-513512.walmart_dw.Dim_Date` WHERE Full_Date BETWEEN DATE '2015-01-01' AND DATE '2015-06-29'
),
actual AS (SELECT sales_date, date_key, payment_method_key, payment_method, simulated_payment_events, simulated_payment_usd, daily_event_share FROM {{v_payment_method_mix_daily}}),
daily_denominator AS (
  SELECT Date_Key, SUM(Payment_Count) AS events
  FROM `walmart-513512.walmart_dw.Fact_Payment` WHERE Date_Key BETWEEN 20150101 AND 20150629 GROUP BY Date_Key
),
expected AS (
  SELECT d.sales_date, d.date_key, p.Payment_Method_Key AS payment_method_key,
    m.Payment_Method AS payment_method, SUM(p.Payment_Count) AS simulated_payment_events, COALESCE(SUM(ROUND(CAST(p.Payment_Amount AS NUMERIC), 2)), 0) AS simulated_payment_usd,
    SAFE_DIVIDE(CAST(SUM(p.Payment_Count) AS NUMERIC), dd.events) AS daily_event_share
  FROM `walmart-513512.walmart_dw.Fact_Payment` p JOIN calendar d ON p.Date_Key = d.date_key
  JOIN daily_denominator dd ON p.Date_Key = dd.Date_Key
  LEFT JOIN `walmart-513512.walmart_dw.Dim_Payment_Method` m USING (Payment_Method_Key)
  GROUP BY d.sales_date, d.date_key, p.Payment_Method_Key, m.Payment_Method, dd.events
)
SELECT
  (SELECT COUNT(*) FROM actual) AS actual_rows,
  (SELECT COUNT(*) FROM expected) AS expected_rows,
  (SELECT COUNT(*) FROM (SELECT * FROM actual EXCEPT DISTINCT SELECT * FROM expected)) AS unexpected_rows,
  (SELECT COUNT(*) FROM (SELECT * FROM expected EXCEPT DISTINCT SELECT * FROM actual)) AS missing_rows,
  (SELECT COUNT(*) FROM (SELECT date_key, payment_method_key FROM actual GROUP BY date_key, payment_method_key HAVING COUNT(*) > 1)) AS duplicate_grain_groups;
