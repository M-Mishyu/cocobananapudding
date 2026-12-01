-- Date defaults match the captured SELECT evidence. Run after deployment.
SELECT sales_date, observed_units, reconstructed_receipts, estimated_sales_usd,
  simulated_payment_events, simulated_payment_usd, difference_usd
FROM `walmart-513512.dashboard_mart.v_date_drill_across`
WHERE sales_date BETWEEN DATE '2015-01-01' AND DATE '2015-01-07'
ORDER BY sales_date;
