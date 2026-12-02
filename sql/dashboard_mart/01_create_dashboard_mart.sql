-- DRAFT ONLY. Execute each statement separately after approval, in US.
-- Create-only by design. An existing dataset or view is a collision to investigate.
CREATE SCHEMA `walmart-513512.dashboard_mart`
OPTIONS(location = 'US', description = 'IT3107 Dataset v2 dashboard logical views');

CREATE VIEW `walmart-513512.dashboard_mart.v_sales_daily`
OPTIONS(description = 'Daily CA_1 observed M5 units and reconstructed sales measures, Dataset v2.') AS
WITH calendar AS (
  SELECT Date_Key, ANY_VALUE(Full_Date) AS sales_date
  FROM `walmart-513512.walmart_dw.Dim_Date`
  WHERE Date_Key BETWEEN 20150101 AND 20150629
  GROUP BY Date_Key
  HAVING COUNT(*) = 1
     AND COUNTIF(SAFE.PARSE_DATE('%Y%m%d', CAST(Date_Key AS STRING)) = Full_Date) = 1
),
sales AS (
  SELECT Date_Key, SUM(Quantity) AS observed_units, COUNT(*) AS reconstructed_sales_lines,
    COUNT(DISTINCT Sale_ID) AS reconstructed_receipts,
    SUM(CAST(ROUND(Sales_Amount * 100) AS INT64)) AS estimated_sales_cents
  FROM `walmart-513512.walmart_dw.Fact_Sales`
  WHERE Date_Key BETWEEN 20150101 AND 20150629
  GROUP BY Date_Key
)
SELECT c.sales_date, c.Date_Key AS date_key,
  COALESCE(s.observed_units, 0) AS observed_units,
  COALESCE(s.reconstructed_sales_lines, 0) AS reconstructed_sales_lines,
  COALESCE(s.reconstructed_receipts, 0) AS reconstructed_receipts,
  CAST(COALESCE(s.estimated_sales_cents, 0) AS NUMERIC) / 100 AS estimated_sales_usd
FROM calendar c LEFT JOIN sales s USING (Date_Key);

CREATE VIEW `walmart-513512.dashboard_mart.v_product_performance_daily`
OPTIONS(description = 'Daily CA_1 reconstructed sales lines by product, Dataset v2.') AS
WITH calendar AS (
  SELECT Date_Key, ANY_VALUE(Full_Date) AS sales_date
  FROM `walmart-513512.walmart_dw.Dim_Date`
  WHERE Date_Key BETWEEN 20150101 AND 20150629
  GROUP BY Date_Key
  HAVING COUNT(*) = 1
     AND COUNTIF(SAFE.PARSE_DATE('%Y%m%d', CAST(Date_Key AS STRING)) = Full_Date) = 1
),
product_rollup AS (
  SELECT Date_Key, Product_Key, SUM(Quantity) AS observed_units,
    COUNT(*) AS reconstructed_sales_lines,
    SUM(CAST(ROUND(Sales_Amount * 100) AS INT64)) AS estimated_sales_cents
  FROM `walmart-513512.walmart_dw.Fact_Sales`
  WHERE Date_Key BETWEEN 20150101 AND 20150629
  GROUP BY Date_Key, Product_Key
),
product_lookup AS (
  SELECT Product_Key, ANY_VALUE(Product_ID) AS Product_ID, ANY_VALUE(Product_Name) AS Product_Name
  FROM `walmart-513512.walmart_dw.Dim_Product`
  GROUP BY Product_Key HAVING COUNT(*) = 1
)
SELECT c.sales_date, c.Date_Key AS date_key, f.Product_Key AS product_key,
  p.Product_ID AS product_id, p.Product_Name AS product_name,
  f.observed_units, f.reconstructed_sales_lines,
  CAST(f.estimated_sales_cents AS NUMERIC) / 100 AS estimated_sales_usd
FROM product_rollup f JOIN calendar c USING (Date_Key)
LEFT JOIN product_lookup p USING (Product_Key);

CREATE VIEW `walmart-513512.dashboard_mart.v_payment_method_mix_daily`
OPTIONS(description = 'Daily simulated tender events and amounts by method, Dataset v2.') AS
WITH calendar AS (
  SELECT Date_Key, ANY_VALUE(Full_Date) AS sales_date
  FROM `walmart-513512.walmart_dw.Dim_Date`
  WHERE Date_Key BETWEEN 20150101 AND 20150629
  GROUP BY Date_Key
  HAVING COUNT(*) = 1
     AND COUNTIF(SAFE.PARSE_DATE('%Y%m%d', CAST(Date_Key AS STRING)) = Full_Date) = 1
),
method_rollup AS (
  SELECT Date_Key, Payment_Method_Key, SUM(Payment_Count) AS simulated_payment_events,
    SUM(CAST(ROUND(Payment_Amount * 100) AS INT64)) AS simulated_payment_cents
  FROM `walmart-513512.walmart_dw.Fact_Payment`
  WHERE Date_Key BETWEEN 20150101 AND 20150629
  GROUP BY Date_Key, Payment_Method_Key
),
method_lookup AS (
  SELECT Payment_Method_Key, ANY_VALUE(Payment_Method) AS Payment_Method
  FROM `walmart-513512.walmart_dw.Dim_Payment_Method`
  GROUP BY Payment_Method_Key HAVING COUNT(*) = 1
)
SELECT c.sales_date, c.Date_Key AS date_key, f.Payment_Method_Key AS payment_method_key,
  m.Payment_Method AS payment_method, f.simulated_payment_events,
  CAST(f.simulated_payment_cents AS NUMERIC) / 100 AS simulated_payment_usd,
  SAFE_DIVIDE(CAST(f.simulated_payment_events AS NUMERIC),
    SUM(f.simulated_payment_events) OVER (PARTITION BY f.Date_Key)) AS daily_event_share
FROM method_rollup f JOIN calendar c USING (Date_Key)
LEFT JOIN method_lookup m USING (Payment_Method_Key);

CREATE VIEW `walmart-513512.dashboard_mart.v_date_drill_across`
OPTIONS(description = 'Independent daily sales and payment aggregates for the reconstructed Dataset v2 snapshot.') AS
WITH payment_by_date AS (
  SELECT Date_Key, SUM(Payment_Count) AS simulated_payment_events,
    SUM(CAST(ROUND(Payment_Amount * 100) AS INT64)) AS simulated_payment_cents
  FROM `walmart-513512.walmart_dw.Fact_Payment`
  WHERE Date_Key BETWEEN 20150101 AND 20150629
  GROUP BY Date_Key
)
SELECT s.sales_date, s.date_key, s.observed_units, s.reconstructed_sales_lines,
  s.reconstructed_receipts, s.estimated_sales_usd,
  COALESCE(p.simulated_payment_events, 0) AS simulated_payment_events,
  CAST(COALESCE(p.simulated_payment_cents, 0) AS NUMERIC) / 100 AS simulated_payment_usd,
  s.estimated_sales_usd - CAST(COALESCE(p.simulated_payment_cents, 0) AS NUMERIC) / 100 AS difference_usd
FROM `walmart-513512.dashboard_mart.v_sales_daily` s LEFT JOIN payment_by_date p ON p.Date_Key = s.date_key;

CREATE VIEW `walmart-513512.dashboard_mart.v_etl_quality`
OPTIONS(description = 'Whole-snapshot checks for source keys, grains, amounts and reconstructed receipt reconciliation.') AS
WITH date_lookup AS (
  SELECT Date_Key, ANY_VALUE(Full_Date) AS full_date
  FROM `walmart-513512.walmart_dw.Dim_Date` GROUP BY Date_Key HAVING COUNT(*) = 1
),
employee_lookup AS (
  SELECT Employee_SK, ANY_VALUE(Start_Date) AS start_date, ANY_VALUE(End_Date) AS end_date
  FROM `walmart-513512.walmart_dw.Dim_Employee` GROUP BY Employee_SK HAVING COUNT(*) = 1
),
product_lookup AS (SELECT DISTINCT Product_Key FROM `walmart-513512.walmart_dw.Dim_Product`),
method_lookup AS (SELECT DISTINCT Payment_Method_Key FROM `walmart-513512.walmart_dw.Dim_Payment_Method`),
employee_intervals AS (
  SELECT Start_Date, MAX(COALESCE(End_Date, DATE '9999-12-31')) OVER (
    PARTITION BY Employee_ID ORDER BY Start_Date, Employee_SK
    ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
  ) AS prior_end
  FROM `walmart-513512.walmart_dw.Dim_Employee`
),
date_checks AS (
  SELECT COUNTIF(Date_Key IS NULL) AS null_key_rows,
    COUNT(Date_Key) - COUNT(DISTINCT Date_Key) AS duplicate_key_rows,
    COUNTIF(Full_Date IS NULL OR SAFE.PARSE_DATE('%Y%m%d', CAST(Date_Key AS STRING)) IS DISTINCT FROM Full_Date) AS invalid_calendar_rows,
    COUNT(Full_Date) - COUNT(DISTINCT Full_Date) AS duplicate_full_dates,
    COUNTIF(Full_Date BETWEEN DATE '2015-01-01' AND DATE '2015-06-29') AS scope_day_count
  FROM `walmart-513512.walmart_dw.Dim_Date`
),
product_checks AS (
  SELECT COUNTIF(Product_Key IS NULL) AS null_key_rows,
    COUNT(Product_Key) - COUNT(DISTINCT Product_Key) AS duplicate_key_rows,
    COUNTIF(Product_ID IS NULL OR Product_Name IS NULL) AS missing_product_identity,
    COUNT(Product_ID) - COUNT(DISTINCT Product_ID) AS duplicate_product_id
  FROM `walmart-513512.walmart_dw.Dim_Product`
),
method_checks AS (
  SELECT COUNTIF(Payment_Method_Key IS NULL) AS null_key_rows,
    COUNT(Payment_Method_Key) - COUNT(DISTINCT Payment_Method_Key) AS duplicate_key_rows,
    COUNTIF(Payment_Method IS NULL) AS missing_payment_method,
    COUNT(Payment_Method) - COUNT(DISTINCT Payment_Method) AS duplicate_payment_method
  FROM `walmart-513512.walmart_dw.Dim_Payment_Method`
),
employee_checks AS (
  SELECT COUNTIF(Employee_SK IS NULL) AS null_key_rows,
    COUNT(Employee_SK) - COUNT(DISTINCT Employee_SK) AS duplicate_key_rows,
    COUNTIF(Employee_ID IS NULL OR Start_Date IS NULL OR End_Date IS NULL OR End_Date < Start_Date OR Is_Current IS NULL OR Is_Current NOT IN (0, 1) OR (Is_Current = 1 AND End_Date != DATE '2015-06-29')) AS invalid_version_rows,
    (SELECT COUNT(*) FROM (SELECT Employee_ID FROM `walmart-513512.walmart_dw.Dim_Employee` GROUP BY Employee_ID HAVING COUNTIF(Is_Current = 1) != 1)) AS employees_without_one_current_version,
    (SELECT COUNTIF(Start_Date <= prior_end) FROM employee_intervals) AS overlapping_employee_versions
  FROM `walmart-513512.walmart_dw.Dim_Employee`
),
-- Coverage targets below are from the independently audited, frozen Dataset v2 snapshot.
-- The full facts must equal the CA_1 100-series contract for 2015-01-01 through 2015-06-29.
sales_checks AS (
  SELECT COUNT(*) AS snapshot_sales_lines,
    COUNT(DISTINCT s.Sale_ID) AS snapshot_reconstructed_receipts,
    COALESCE(SUM(s.Quantity), 0) AS snapshot_observed_units,
    COALESCE(SUM(SAFE_CAST(ROUND(s.Sales_Amount * 100) AS INT64)), 0) AS snapshot_estimated_sales_cents,
    COUNTIF(s.Sales_Fact_ID IS NULL OR s.Sale_ID IS NULL) AS null_fact_id_or_receipt,
    COUNT(s.Sales_Fact_ID) - COUNT(DISTINCT s.Sales_Fact_ID) AS duplicate_fact_id,
    COUNTIF(s.Date_Key IS NULL) AS null_date_fk,
    COUNTIF(s.Employee_SK IS NULL) AS null_employee_fk,
    COUNTIF(s.Product_Key IS NULL) AS null_subject_fk,
    COUNTIF(s.Date_Key IS NOT NULL AND d.Date_Key IS NULL) AS unresolved_date_fk,
    COUNTIF(s.Employee_SK IS NOT NULL AND e.Employee_SK IS NULL) AS unresolved_employee_fk,
    COUNTIF(s.Product_Key IS NOT NULL AND k.Product_Key IS NULL) AS unresolved_subject_fk,
    COUNTIF(d.full_date NOT BETWEEN DATE '2015-01-01' AND DATE '2015-06-29') AS outside_snapshot_date,
    COUNTIF(d.full_date < e.start_date OR d.full_date > e.end_date) AS outside_employee_version,
    COUNTIF(IS_NAN(s.Sales_Amount) OR IS_INF(s.Sales_Amount) OR ABS(s.Sales_Amount - ROUND(s.Sales_Amount,2)) > 1e-8) AS invalid_amount_cents,
    COUNT(*) - COUNT(DISTINCT TO_JSON_STRING(STRUCT(s.Sale_ID, s.Product_Key))) AS duplicate_receipt_product_rows,
    COUNTIF(s.Quantity IS NULL OR s.Quantity <= 0 OR s.Sale_Unit_Price IS NULL OR s.Sale_Unit_Price < 0 OR IS_NAN(s.Sale_Unit_Price) OR IS_INF(s.Sale_Unit_Price) OR s.Sales_Amount IS NULL OR s.Sales_Amount < 0 OR ABS(s.Sales_Amount - s.Quantity*s.Sale_Unit_Price) > 0.005 OR ABS(s.Sale_Unit_Price - ROUND(s.Sale_Unit_Price,2)) > 1e-8) AS invalid_measure_rows
  FROM `walmart-513512.walmart_dw.Fact_Sales` s
  LEFT JOIN date_lookup d ON s.Date_Key = d.Date_Key
  LEFT JOIN employee_lookup e ON s.Employee_SK = e.Employee_SK
  LEFT JOIN product_lookup k ON s.Product_Key = k.Product_Key
),
payment_checks AS (
  SELECT COUNT(*) AS snapshot_payment_rows,
    COUNT(DISTINCT p.Sale_ID) AS snapshot_payment_receipts,
    COALESCE(SUM(p.Payment_Count), 0) AS snapshot_simulated_payment_events,
    COALESCE(SUM(SAFE_CAST(ROUND(p.Payment_Amount * 100) AS INT64)), 0) AS snapshot_simulated_payment_cents,
    COUNTIF(p.Payment_Fact_ID IS NULL OR p.Sale_ID IS NULL) AS null_fact_id_or_receipt,
    COUNT(p.Payment_Fact_ID) - COUNT(DISTINCT p.Payment_Fact_ID) AS duplicate_fact_id,
    COUNTIF(p.Date_Key IS NULL) AS null_date_fk,
    COUNTIF(p.Employee_SK IS NULL) AS null_employee_fk,
    COUNTIF(p.Payment_Method_Key IS NULL) AS null_subject_fk,
    COUNTIF(p.Date_Key IS NOT NULL AND d.Date_Key IS NULL) AS unresolved_date_fk,
    COUNTIF(p.Employee_SK IS NOT NULL AND e.Employee_SK IS NULL) AS unresolved_employee_fk,
    COUNTIF(p.Payment_Method_Key IS NOT NULL AND k.Payment_Method_Key IS NULL) AS unresolved_subject_fk,
    COUNTIF(d.full_date NOT BETWEEN DATE '2015-01-01' AND DATE '2015-06-29') AS outside_snapshot_date,
    COUNTIF(d.full_date < e.start_date OR d.full_date > e.end_date) AS outside_employee_version,
    COUNTIF(IS_NAN(p.Payment_Amount) OR IS_INF(p.Payment_Amount) OR ABS(p.Payment_Amount - ROUND(p.Payment_Amount,2)) > 1e-8) AS invalid_amount_cents,
    COUNT(p.Sale_ID) - COUNT(DISTINCT p.Sale_ID) AS duplicate_payment_receipt_rows,
    COUNTIF(p.Payment_Count IS DISTINCT FROM 1 OR p.Payment_Amount IS NULL OR p.Payment_Amount < 0) AS invalid_measure_rows
  FROM `walmart-513512.walmart_dw.Fact_Payment` p
  LEFT JOIN date_lookup d ON p.Date_Key = d.Date_Key
  LEFT JOIN employee_lookup e ON p.Employee_SK = e.Employee_SK
  LEFT JOIN method_lookup k ON p.Payment_Method_Key = k.Payment_Method_Key
),
receipt_sales AS (
  SELECT Sale_ID, MIN(Date_Key) AS date_key, MIN(Employee_SK) AS employee_sk,
    COUNT(DISTINCT Date_Key) AS dates, COUNT(DISTINCT Employee_SK) AS employees,
    SUM(SAFE_CAST(ROUND(Sales_Amount * 100) AS INT64)) AS cents
  FROM `walmart-513512.walmart_dw.Fact_Sales` WHERE Sale_ID IS NOT NULL GROUP BY Sale_ID
),
receipt_payments AS (
  SELECT Sale_ID, MIN(Date_Key) AS date_key, MIN(Employee_SK) AS employee_sk,
    COUNT(DISTINCT Date_Key) AS dates, COUNT(DISTINCT Employee_SK) AS employees,
    SUM(SAFE_CAST(ROUND(Payment_Amount * 100) AS INT64)) AS cents
  FROM `walmart-513512.walmart_dw.Fact_Payment` WHERE Sale_ID IS NOT NULL GROUP BY Sale_ID
),
pair_checks AS (
  SELECT COUNTIF(s.Sale_ID IS NULL) AS payment_only_receipts,
    COUNTIF(p.Sale_ID IS NULL) AS sales_only_receipts,
    COUNTIF(s.dates != 1 OR s.employees != 1 OR p.dates != 1 OR p.employees != 1) AS inconsistent_receipt_grain,
    COUNTIF(s.Sale_ID IS NOT NULL AND p.Sale_ID IS NOT NULL
      AND (s.date_key IS DISTINCT FROM p.date_key OR s.employee_sk IS DISTINCT FROM p.employee_sk))
      AS receipt_dimension_mismatches,
    COUNTIF(s.Sale_ID IS NOT NULL AND p.Sale_ID IS NOT NULL AND s.cents IS DISTINCT FROM p.cents)
      AS receipt_cents_mismatches
  FROM receipt_sales s FULL OUTER JOIN receipt_payments p USING (Sale_ID)
),
checks AS (
  SELECT 'Dim_Date' AS source_name, check_name, observed_count, expected_count
  FROM date_checks CROSS JOIN UNNEST([
    STRUCT('null_key_rows' AS check_name, null_key_rows AS observed_count, 0 AS expected_count),
    STRUCT('duplicate_key_rows' AS check_name, duplicate_key_rows AS observed_count, 0 AS expected_count),
    STRUCT('invalid_calendar_rows' AS check_name, invalid_calendar_rows AS observed_count, 0 AS expected_count),
    STRUCT('duplicate_full_dates' AS check_name, duplicate_full_dates AS observed_count, 0 AS expected_count),
    STRUCT('scope_day_count' AS check_name, scope_day_count AS observed_count, 180 AS expected_count)
  ])
  UNION ALL
  SELECT 'Dim_Product' AS source_name, check_name, observed_count, expected_count
  FROM product_checks CROSS JOIN UNNEST([
    STRUCT('null_key_rows' AS check_name, null_key_rows AS observed_count, 0 AS expected_count),
    STRUCT('duplicate_key_rows' AS check_name, duplicate_key_rows AS observed_count, 0 AS expected_count),
    STRUCT('missing_product_identity' AS check_name, missing_product_identity AS observed_count, 0 AS expected_count),
    STRUCT('duplicate_product_id' AS check_name, duplicate_product_id AS observed_count, 0 AS expected_count)
  ])
  UNION ALL
  SELECT 'Dim_Payment_Method' AS source_name, check_name, observed_count, expected_count
  FROM method_checks CROSS JOIN UNNEST([
    STRUCT('null_key_rows' AS check_name, null_key_rows AS observed_count, 0 AS expected_count),
    STRUCT('duplicate_key_rows' AS check_name, duplicate_key_rows AS observed_count, 0 AS expected_count),
    STRUCT('missing_payment_method' AS check_name, missing_payment_method AS observed_count, 0 AS expected_count),
    STRUCT('duplicate_payment_method' AS check_name, duplicate_payment_method AS observed_count, 0 AS expected_count)
  ])
  UNION ALL
  SELECT 'Dim_Employee' AS source_name, check_name, observed_count, expected_count
  FROM employee_checks CROSS JOIN UNNEST([
    STRUCT('null_key_rows' AS check_name, null_key_rows AS observed_count, 0 AS expected_count),
    STRUCT('duplicate_key_rows' AS check_name, duplicate_key_rows AS observed_count, 0 AS expected_count),
    STRUCT('invalid_version_rows' AS check_name, invalid_version_rows AS observed_count, 0 AS expected_count),
    STRUCT('employees_without_one_current_version' AS check_name, employees_without_one_current_version AS observed_count, 0 AS expected_count),
    STRUCT('overlapping_employee_versions' AS check_name, overlapping_employee_versions AS observed_count, 0 AS expected_count)
  ])
  UNION ALL
  SELECT 'Fact_Sales' AS source_name, check_name, observed_count, expected_count
  FROM sales_checks CROSS JOIN UNNEST([
    STRUCT('snapshot_sales_lines' AS check_name, snapshot_sales_lines AS observed_count, 188635 AS expected_count),
    STRUCT('snapshot_reconstructed_receipts' AS check_name, snapshot_reconstructed_receipts AS observed_count, 72633 AS expected_count),
    STRUCT('snapshot_observed_units' AS check_name, snapshot_observed_units AS observed_count, 224990 AS expected_count),
    STRUCT('snapshot_estimated_sales_cents' AS check_name, snapshot_estimated_sales_cents AS observed_count, 47091146 AS expected_count),
    STRUCT('null_fact_id_or_receipt' AS check_name, null_fact_id_or_receipt AS observed_count, 0 AS expected_count),
    STRUCT('duplicate_fact_id' AS check_name, duplicate_fact_id AS observed_count, 0 AS expected_count),
    STRUCT('null_date_fk' AS check_name, null_date_fk AS observed_count, 0 AS expected_count),
    STRUCT('null_employee_fk' AS check_name, null_employee_fk AS observed_count, 0 AS expected_count),
    STRUCT('null_subject_fk' AS check_name, null_subject_fk AS observed_count, 0 AS expected_count),
    STRUCT('unresolved_date_fk' AS check_name, unresolved_date_fk AS observed_count, 0 AS expected_count),
    STRUCT('unresolved_employee_fk' AS check_name, unresolved_employee_fk AS observed_count, 0 AS expected_count),
    STRUCT('unresolved_subject_fk' AS check_name, unresolved_subject_fk AS observed_count, 0 AS expected_count),
    STRUCT('outside_snapshot_date' AS check_name, outside_snapshot_date AS observed_count, 0 AS expected_count),
    STRUCT('outside_employee_version' AS check_name, outside_employee_version AS observed_count, 0 AS expected_count),
    STRUCT('invalid_amount_cents' AS check_name, invalid_amount_cents AS observed_count, 0 AS expected_count),
    STRUCT('duplicate_receipt_product_rows' AS check_name, duplicate_receipt_product_rows AS observed_count, 0 AS expected_count),
    STRUCT('invalid_measure_rows' AS check_name, invalid_measure_rows AS observed_count, 0 AS expected_count)
  ])
  UNION ALL
  SELECT 'Fact_Payment' AS source_name, check_name, observed_count, expected_count
  FROM payment_checks CROSS JOIN UNNEST([
    STRUCT('snapshot_payment_rows' AS check_name, snapshot_payment_rows AS observed_count, 72633 AS expected_count),
    STRUCT('snapshot_payment_receipts' AS check_name, snapshot_payment_receipts AS observed_count, 72633 AS expected_count),
    STRUCT('snapshot_simulated_payment_events' AS check_name, snapshot_simulated_payment_events AS observed_count, 72633 AS expected_count),
    STRUCT('snapshot_simulated_payment_cents' AS check_name, snapshot_simulated_payment_cents AS observed_count, 47091146 AS expected_count),
    STRUCT('null_fact_id_or_receipt' AS check_name, null_fact_id_or_receipt AS observed_count, 0 AS expected_count),
    STRUCT('duplicate_fact_id' AS check_name, duplicate_fact_id AS observed_count, 0 AS expected_count),
    STRUCT('null_date_fk' AS check_name, null_date_fk AS observed_count, 0 AS expected_count),
    STRUCT('null_employee_fk' AS check_name, null_employee_fk AS observed_count, 0 AS expected_count),
    STRUCT('null_subject_fk' AS check_name, null_subject_fk AS observed_count, 0 AS expected_count),
    STRUCT('unresolved_date_fk' AS check_name, unresolved_date_fk AS observed_count, 0 AS expected_count),
    STRUCT('unresolved_employee_fk' AS check_name, unresolved_employee_fk AS observed_count, 0 AS expected_count),
    STRUCT('unresolved_subject_fk' AS check_name, unresolved_subject_fk AS observed_count, 0 AS expected_count),
    STRUCT('outside_snapshot_date' AS check_name, outside_snapshot_date AS observed_count, 0 AS expected_count),
    STRUCT('outside_employee_version' AS check_name, outside_employee_version AS observed_count, 0 AS expected_count),
    STRUCT('invalid_amount_cents' AS check_name, invalid_amount_cents AS observed_count, 0 AS expected_count),
    STRUCT('duplicate_payment_receipt_rows' AS check_name, duplicate_payment_receipt_rows AS observed_count, 0 AS expected_count),
    STRUCT('invalid_measure_rows' AS check_name, invalid_measure_rows AS observed_count, 0 AS expected_count)
  ])
  UNION ALL
  SELECT 'Receipt reconciliation' AS source_name, check_name, observed_count, expected_count
  FROM pair_checks CROSS JOIN UNNEST([
    STRUCT('payment_only_receipts' AS check_name, payment_only_receipts AS observed_count, 0 AS expected_count),
    STRUCT('sales_only_receipts' AS check_name, sales_only_receipts AS observed_count, 0 AS expected_count),
    STRUCT('inconsistent_receipt_grain' AS check_name, inconsistent_receipt_grain AS observed_count, 0 AS expected_count),
    STRUCT('receipt_dimension_mismatches' AS check_name, receipt_dimension_mismatches AS observed_count, 0 AS expected_count),
    STRUCT('receipt_cents_mismatches' AS check_name, receipt_cents_mismatches AS observed_count, 0 AS expected_count)
  ])
)
SELECT source_name, check_name, observed_count, expected_count,
  observed_count = expected_count AS passed
FROM checks;
