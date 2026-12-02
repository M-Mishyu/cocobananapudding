WITH actual AS (
  WITH method_totals AS (
  SELECT payment_method_key, payment_method, SUM(simulated_payment_events) AS simulated_payment_events,
    SUM(simulated_payment_usd) AS simulated_payment_usd
  FROM {{v_payment_method_mix_daily}}
  WHERE sales_date BETWEEN DATE '2015-01-01' AND DATE '2015-01-07'
  GROUP BY payment_method_key, payment_method
),
shares AS (
  SELECT payment_method_key, payment_method, simulated_payment_events, simulated_payment_usd,
    SUM(simulated_payment_events) OVER () AS all_method_events,
    SAFE_DIVIDE(CAST(simulated_payment_events AS NUMERIC),
      SUM(simulated_payment_events) OVER ()) AS period_event_share
  FROM method_totals
)
SELECT * FROM shares
WHERE payment_method_key = 1
),
expected AS (
  SELECT p.Payment_Method_Key AS payment_method_key, m.Payment_Method AS payment_method,
    SUM(p.Payment_Count) AS simulated_payment_events, COALESCE(SUM(ROUND(CAST(p.Payment_Amount AS NUMERIC), 2)), 0) AS simulated_payment_usd,
    (SELECT SUM(Payment_Count) FROM `walmart-513512.walmart_dw.Fact_Payment` WHERE Date_Key BETWEEN 20150101 AND 20150107)
      AS all_method_events,
    SAFE_DIVIDE(CAST(SUM(p.Payment_Count) AS NUMERIC),
      (SELECT SUM(Payment_Count) FROM `walmart-513512.walmart_dw.Fact_Payment` WHERE Date_Key BETWEEN 20150101 AND 20150107))
      AS period_event_share
  FROM `walmart-513512.walmart_dw.Fact_Payment` p JOIN `walmart-513512.walmart_dw.Dim_Payment_Method` m USING (Payment_Method_Key)
  WHERE p.Date_Key BETWEEN 20150101 AND 20150107 AND p.Payment_Method_Key = 1
  GROUP BY p.Payment_Method_Key, m.Payment_Method
)
SELECT
  (SELECT COUNT(*) FROM actual) AS actual_rows,
  (SELECT COUNT(*) FROM expected) AS expected_rows,
  (SELECT COUNT(*) FROM (SELECT * FROM actual EXCEPT DISTINCT SELECT * FROM expected)) AS unexpected_rows,
  (SELECT COUNT(*) FROM (SELECT * FROM expected EXCEPT DISTINCT SELECT * FROM actual)) AS missing_rows,
  (SELECT COUNT(*) FROM (SELECT payment_method_key FROM actual GROUP BY payment_method_key HAVING COUNT(*) > 1)) AS duplicate_grain_groups;
