WITH
  drill AS (SELECT * FROM {{v_date_drill_across}}),
  product AS (SELECT * FROM {{v_product_performance_daily}}),
  mix AS (SELECT * FROM {{v_payment_method_mix_daily}})
SELECT
  (SELECT AS STRUCT COUNT(*) AS days, SUM(observed_units) AS observed_units,
    SUM(reconstructed_sales_lines) AS reconstructed_sales_lines,
    SUM(reconstructed_receipts) AS reconstructed_receipts,
    SUM(estimated_sales_usd) AS estimated_sales_usd, SUM(simulated_payment_events) AS simulated_payment_events,
    SUM(simulated_payment_usd) AS simulated_payment_usd, COUNTIF(difference_usd != 0) AS mismatch_days
    FROM drill) AS summary,
  ARRAY(SELECT AS STRUCT DATE_TRUNC(sales_date, MONTH) AS month_start, COUNT(*) AS days,
    SUM(observed_units) AS observed_units, SUM(estimated_sales_usd) AS estimated_sales_usd
    FROM drill GROUP BY month_start ORDER BY month_start) AS monthly,
  ARRAY(SELECT AS STRUCT product_key, product_name, SUM(observed_units) AS observed_units,
    SUM(estimated_sales_usd) AS estimated_sales_usd
    FROM product GROUP BY product_key, product_name ORDER BY observed_units DESC, product_key LIMIT 5) AS top_products,
  ARRAY(SELECT AS STRUCT payment_method_key, payment_method, SUM(simulated_payment_events) AS simulated_payment_events,
    SUM(simulated_payment_usd) AS simulated_payment_usd
    FROM mix GROUP BY payment_method_key, payment_method ORDER BY simulated_payment_events DESC, payment_method_key) AS payment_methods,
  ARRAY(SELECT AS STRUCT * FROM drill
    WHERE sales_date BETWEEN DATE '2015-01-01' AND DATE '2015-01-07' ORDER BY sales_date) AS demo;
