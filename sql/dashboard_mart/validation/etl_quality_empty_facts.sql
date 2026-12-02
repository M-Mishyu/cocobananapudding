-- Read-only regression using the production quality SELECT with filtered source relations.
-- Read zero rows from both facts. Empty sums must report zero and fail coverage.
WITH quality AS (
  SELECT * FROM {{v_etl_quality_empty_facts}}
),
actual AS (
  SELECT source_name, check_name, observed_count, expected_count, passed
  FROM quality WHERE passed IS DISTINCT FROM TRUE
),
expected AS (
  SELECT source_name, check_name, observed_count, expected_count, FALSE AS passed
  FROM UNNEST([
    STRUCT('Fact_Sales' AS source_name, 'snapshot_sales_lines' AS check_name,
      0 AS observed_count, 188635 AS expected_count),
    STRUCT('Fact_Sales' AS source_name, 'snapshot_reconstructed_receipts' AS check_name,
      0 AS observed_count, 72633 AS expected_count),
    STRUCT('Fact_Sales' AS source_name, 'snapshot_observed_units' AS check_name,
      0 AS observed_count, 224990 AS expected_count),
    STRUCT('Fact_Sales' AS source_name, 'snapshot_estimated_sales_cents' AS check_name,
      0 AS observed_count, 47091146 AS expected_count),
    STRUCT('Fact_Payment' AS source_name, 'snapshot_payment_rows' AS check_name,
      0 AS observed_count, 72633 AS expected_count),
    STRUCT('Fact_Payment' AS source_name, 'snapshot_payment_receipts' AS check_name,
      0 AS observed_count, 72633 AS expected_count),
    STRUCT('Fact_Payment' AS source_name, 'snapshot_simulated_payment_events' AS check_name,
      0 AS observed_count, 72633 AS expected_count),
    STRUCT('Fact_Payment' AS source_name, 'snapshot_simulated_payment_cents' AS check_name,
      0 AS observed_count, 47091146 AS expected_count)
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
