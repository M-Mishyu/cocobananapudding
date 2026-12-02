-- Data Studio BigQuery custom query. Enable built-in date range parameters.
-- Method selection happens in the outer BI chart, after this query calculates shares.
WITH period AS (
  SELECT payment_method_key, payment_method, SUM(simulated_payment_events) AS simulated_payment_events,
    SUM(simulated_payment_usd) AS simulated_payment_usd
  FROM `walmart-513512.dashboard_mart.v_payment_method_mix_daily`
  WHERE sales_date BETWEEN PARSE_DATE('%Y%m%d', @DS_START_DATE) AND PARSE_DATE('%Y%m%d', @DS_END_DATE)
  GROUP BY payment_method_key, payment_method
)
SELECT payment_method_key, payment_method, simulated_payment_events, simulated_payment_usd,
  SUM(simulated_payment_events) OVER () AS all_method_events,
  SAFE_DIVIDE(CAST(simulated_payment_events AS NUMERIC),
    SUM(simulated_payment_events) OVER ()) AS period_event_share
FROM period
