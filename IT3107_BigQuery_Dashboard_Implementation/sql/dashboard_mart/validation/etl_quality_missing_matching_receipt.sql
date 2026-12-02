-- Read-only regression using the production quality SELECT with filtered source relations.
-- Remove one matched receipt from both facts. Integrity and reconciliation still pass.
WITH removed_receipt AS (
  SELECT MIN(Sale_ID) AS sale_id
  FROM `walmart-513512.walmart_dw.Fact_Payment` p
  WHERE EXISTS (
    SELECT 1 FROM `walmart-513512.walmart_dw.Fact_Sales` s WHERE s.Sale_ID = p.Sale_ID
  )
),
removed_sales AS (
  SELECT COUNT(*) AS lines, COUNT(DISTINCT Sale_ID) AS receipts, SUM(Quantity) AS units,
    CAST(SUM(ROUND(CAST(Sales_Amount AS NUMERIC), 2)) * 100 AS INT64) AS cents
  FROM `walmart-513512.walmart_dw.Fact_Sales` WHERE Sale_ID = (SELECT sale_id FROM removed_receipt)
),
removed_payments AS (
  SELECT COUNT(*) AS events_rows, COUNT(DISTINCT Sale_ID) AS receipts, SUM(Payment_Count) AS events,
    CAST(SUM(ROUND(CAST(Payment_Amount AS NUMERIC), 2)) * 100 AS INT64) AS cents
  FROM `walmart-513512.walmart_dw.Fact_Payment` WHERE Sale_ID = (SELECT sale_id FROM removed_receipt)
),
quality AS (
  SELECT * FROM {{v_etl_quality_missing_matching_receipt}}
),
actual AS (
  SELECT source_name, check_name, observed_count, expected_count, passed
  FROM quality WHERE passed IS DISTINCT FROM TRUE
),
expected AS (
  SELECT source_name, check_name, observed_count, expected_count, FALSE AS passed
  FROM removed_sales s CROSS JOIN removed_payments p CROSS JOIN UNNEST([
    STRUCT('Fact_Sales' AS source_name, 'snapshot_sales_lines' AS check_name,
      188635 - s.lines AS observed_count, 188635 AS expected_count),
    STRUCT('Fact_Sales' AS source_name, 'snapshot_reconstructed_receipts' AS check_name,
      72633 - s.receipts AS observed_count, 72633 AS expected_count),
    STRUCT('Fact_Sales' AS source_name, 'snapshot_observed_units' AS check_name,
      224990 - s.units AS observed_count, 224990 AS expected_count),
    STRUCT('Fact_Sales' AS source_name, 'snapshot_estimated_sales_cents' AS check_name,
      47091146 - s.cents AS observed_count, 47091146 AS expected_count),
    STRUCT('Fact_Payment' AS source_name, 'snapshot_payment_rows' AS check_name,
      72633 - p.events_rows AS observed_count, 72633 AS expected_count),
    STRUCT('Fact_Payment' AS source_name, 'snapshot_payment_receipts' AS check_name,
      72633 - p.receipts AS observed_count, 72633 AS expected_count),
    STRUCT('Fact_Payment' AS source_name, 'snapshot_simulated_payment_events' AS check_name,
      72633 - p.events AS observed_count, 72633 AS expected_count),
    STRUCT('Fact_Payment' AS source_name, 'snapshot_simulated_payment_cents' AS check_name,
      47091146 - p.cents AS observed_count, 47091146 AS expected_count)
  ])
)
SELECT
  (SELECT COUNT(*) FROM actual) AS actual_rows,
  (SELECT COUNT(*) FROM expected) AS expected_rows,
  (SELECT COUNT(*) FROM (SELECT * FROM actual EXCEPT DISTINCT SELECT * FROM expected))
    + IF((SELECT COUNT(*) FROM quality) = 57
      AND (SELECT COUNT(*) FROM quality WHERE source_name = 'Receipt reconciliation' AND passed) = 5
      AND (SELECT LOGICAL_AND(passed) FROM quality) IS FALSE, 0, 1) AS unexpected_rows,
  (SELECT COUNT(*) FROM (SELECT * FROM expected EXCEPT DISTINCT SELECT * FROM actual)) AS missing_rows,
  (SELECT COUNT(*) FROM (SELECT source_name, check_name FROM quality
    GROUP BY source_name, check_name HAVING COUNT(*) > 1)) AS duplicate_grain_groups,
  (SELECT COUNT(*) FROM quality WHERE source_name = 'Receipt reconciliation' AND passed) AS passing_receipt_reconciliation_checks,
  (SELECT AS STRUCT COUNT(*) AS check_count, LOGICAL_AND(passed) AS all_checks_passed FROM quality) AS quality_summary,
  ARRAY(SELECT AS STRUCT * FROM actual ORDER BY source_name, check_name) AS failed_coverage_checks;
