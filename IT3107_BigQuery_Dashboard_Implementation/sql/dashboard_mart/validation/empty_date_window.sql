WITH actual AS (
  SELECT sales_date FROM {{v_date_drill_across}} WHERE sales_date BETWEEN DATE '2016-01-01' AND DATE '2016-01-07'
),
expected AS (SELECT sales_date FROM UNNEST(ARRAY<DATE>[]) AS sales_date)
SELECT
  (SELECT COUNT(*) FROM actual) AS actual_rows,
  (SELECT COUNT(*) FROM expected) AS expected_rows,
  (SELECT COUNT(*) FROM (SELECT * FROM actual EXCEPT DISTINCT SELECT * FROM expected)) AS unexpected_rows,
  (SELECT COUNT(*) FROM (SELECT * FROM expected EXCEPT DISTINCT SELECT * FROM actual)) AS missing_rows,
  (SELECT COUNT(*) FROM (SELECT sales_date FROM actual GROUP BY sales_date HAVING COUNT(*) > 1)) AS duplicate_grain_groups;
