WITH method_totals AS (
  SELECT payment_method_key, payment_method, SUM(simulated_payment_events) AS simulated_payment_events,
    SUM(simulated_payment_usd) AS simulated_payment_usd
  FROM `walmart-513512.dashboard_mart.v_payment_method_mix_daily`
  WHERE sales_date BETWEEN @start_date AND @end_date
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
WHERE @method_key IS NULL OR payment_method_key = @method_key
ORDER BY simulated_payment_events DESC, payment_method_key;
