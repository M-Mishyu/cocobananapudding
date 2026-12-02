WITH actual AS (
  SELECT COUNT(*) AS calendar_days, MIN(sales_date) AS first_day, MAX(sales_date) AS last_day,
    SUM(observed_units) AS observed_units, SUM(reconstructed_sales_lines) AS reconstructed_sales_lines,
    SUM(reconstructed_receipts) AS reconstructed_receipts, SUM(estimated_sales_usd) AS estimated_sales_usd,
    SUM(simulated_payment_events) AS simulated_payment_events, SUM(simulated_payment_usd) AS simulated_payment_usd,
    SUM(difference_usd) AS difference_usd, COUNTIF(difference_usd IS DISTINCT FROM NUMERIC '0') AS mismatch_days
  FROM {{v_date_drill_across}}
),
expected AS (
  -- Recorded independently from the normalized CSV audit and raw M5 replay.
  SELECT 180 AS calendar_days, DATE '2015-01-01' AS first_day, DATE '2015-06-29' AS last_day,
    224990 AS observed_units, 188635 AS reconstructed_sales_lines, 72633 AS reconstructed_receipts,
    NUMERIC '470911.46' AS estimated_sales_usd, 72633 AS simulated_payment_events,
    NUMERIC '470911.46' AS simulated_payment_usd, NUMERIC '0' AS difference_usd, 0 AS mismatch_days
)
SELECT
  (SELECT COUNT(*) FROM actual) AS actual_rows,
  (SELECT COUNT(*) FROM expected) AS expected_rows,
  (SELECT COUNT(*) FROM (SELECT * FROM actual EXCEPT DISTINCT SELECT * FROM expected)) AS unexpected_rows,
  (SELECT COUNT(*) FROM (SELECT * FROM expected EXCEPT DISTINCT SELECT * FROM actual)) AS missing_rows,
  (SELECT COUNT(*) FROM (SELECT first_day, last_day FROM actual GROUP BY first_day, last_day HAVING COUNT(*) > 1)) AS duplicate_grain_groups;
