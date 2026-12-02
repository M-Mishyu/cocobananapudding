-- walmart-513512 / US / GoogleSQL
-- Select and run one labeled block at a time. Every block is a read-only SELECT.
-- Dry-run first. The audit used maximum bytes billed 67108864 per block
-- except fingerprints, which used 100663296 due to per-table billing minimums.
-- No configured destination table was used. The demo block has editable dates.
--
-- Block integrity | Live job it3107_audit_integrity_1796137495842
-- current_flag_mismatch tests the null-end convention. Dataset v2 instead
-- uses a finite June 29 end date for its 12 current SCD2 rows.
WITH
  date_quality AS (
    SELECT COUNT(*) AS n, COUNTIF(Date_Key IS NULL) AS null_key,
      COUNTIF(Full_Date IS NULL) AS null_date, COUNT(Date_Key)-COUNT(DISTINCT Date_Key) AS duplicate_key,
      COUNT(Full_Date)-COUNT(DISTINCT Full_Date) AS duplicate_date,
      COUNTIF(SAFE.PARSE_DATE('%Y%m%d', CAST(Date_Key AS STRING)) IS DISTINCT FROM Full_Date) AS key_date_mismatch,
      MIN(Full_Date) AS first_date, MAX(Full_Date) AS last_date
    FROM `walmart-513512.walmart_dw.Dim_Date`
  ),
  product_quality AS (
    SELECT COUNT(*) AS n, COUNTIF(Product_Key IS NULL OR Product_ID IS NULL) AS null_key,
      COUNT(Product_Key)-COUNT(DISTINCT Product_Key) AS duplicate_key,
      COUNT(Product_ID)-COUNT(DISTINCT Product_ID) AS duplicate_business_id
    FROM `walmart-513512.walmart_dw.Dim_Product`
  ),
  method_quality AS (
    SELECT COUNT(*) AS n, COUNTIF(Payment_Method_Key IS NULL OR Payment_Method IS NULL) AS null_key,
      COUNT(Payment_Method_Key)-COUNT(DISTINCT Payment_Method_Key) AS duplicate_key,
      COUNT(Payment_Method)-COUNT(DISTINCT Payment_Method) AS duplicate_business_label
    FROM `walmart-513512.walmart_dw.Dim_Payment_Method`
  ),
  employee_quality AS (
    SELECT COUNT(*) AS n, COUNT(DISTINCT Employee_ID) AS employees,
      COUNTIF(Employee_SK IS NULL OR Employee_ID IS NULL OR Start_Date IS NULL) AS null_key,
      COUNT(Employee_SK)-COUNT(DISTINCT Employee_SK) AS duplicate_key,
      COUNTIF(Is_Current IS DISTINCT FROM IF(End_Date IS NULL, 1, 0)) AS current_flag_mismatch,
      COUNTIF(End_Date < Start_Date) AS inverted_range,
      MIN(Start_Date) AS first_start, MAX(Start_Date) AS last_start, MAX(End_Date) AS last_closed_end,
      (SELECT COUNT(*) FROM (
        SELECT Employee_ID FROM `walmart-513512.walmart_dw.Dim_Employee` GROUP BY Employee_ID HAVING COUNTIF(Is_Current=1) != 1
      )) AS incorrect_current_count,
      (SELECT COUNT(*) FROM (
        SELECT Start_Date, MAX(COALESCE(End_Date, DATE '9999-12-31')) OVER (
          PARTITION BY Employee_ID ORDER BY Start_Date, Employee_SK
          ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING) AS prior_end
        FROM `walmart-513512.walmart_dw.Dim_Employee`
      ) WHERE Start_Date <= prior_end) AS inclusive_overlap
    FROM `walmart-513512.walmart_dw.Dim_Employee`
  ),
  sales_quality AS (
    SELECT COUNT(*) AS n, COUNT(DISTINCT s.Sale_ID) AS receipts,
      COUNTIF(s.Sales_Fact_ID IS NULL OR s.Sale_ID IS NULL) AS null_id,
      COUNT(s.Sales_Fact_ID)-COUNT(DISTINCT s.Sales_Fact_ID) AS duplicate_key,
      COUNT(*)-COUNT(DISTINCT TO_JSON_STRING(STRUCT(s.Sale_ID,s.Product_Key))) AS duplicate_receipt_product,
      COUNTIF(s.Date_Key IS NULL) AS null_date_fk, COUNTIF(s.Employee_SK IS NULL) AS null_employee_fk,
      COUNTIF(s.Product_Key IS NULL) AS null_product_fk,
      COUNTIF(s.Date_Key IS NOT NULL AND d.Date_Key IS NULL) AS date_orphans,
      COUNTIF(s.Employee_SK IS NOT NULL AND e.Employee_SK IS NULL) AS employee_orphans,
      COUNTIF(s.Product_Key IS NOT NULL AND p.Product_Key IS NULL) AS product_orphans,
      COUNTIF(d.Full_Date < e.Start_Date OR d.Full_Date > e.End_Date) AS outside_employee_version,
      MIN(s.Date_Key) AS min_date_key, MAX(s.Date_Key) AS max_date_key,
      MIN(d.Full_Date) AS first_date, MAX(d.Full_Date) AS last_date,
      SUM(s.Quantity) AS units, ROUND(SUM(s.Sales_Amount),2) AS estimated_sales,
      COUNTIF(s.Quantity IS NULL OR s.Quantity <= 0 OR s.Sale_Unit_Price IS NULL OR s.Sale_Unit_Price < 0
        OR s.Sales_Amount IS NULL OR ABS(s.Sales_Amount-s.Quantity*s.Sale_Unit_Price)>0.005) AS measure_errors,
      COUNTIF(ABS(s.Sales_Amount-ROUND(s.Sales_Amount,2))>1e-8 OR
        ABS(s.Sale_Unit_Price-ROUND(s.Sale_Unit_Price,2))>1e-8
        OR IS_NAN(s.Sales_Amount) OR IS_INF(s.Sales_Amount) OR IS_NAN(s.Sale_Unit_Price)
        OR IS_INF(s.Sale_Unit_Price)) AS invalid_cent_precision
    FROM `walmart-513512.walmart_dw.Fact_Sales` s
    LEFT JOIN `walmart-513512.walmart_dw.Dim_Date` d ON s.Date_Key=d.Date_Key
    LEFT JOIN `walmart-513512.walmart_dw.Dim_Employee` e ON s.Employee_SK=e.Employee_SK
    LEFT JOIN `walmart-513512.walmart_dw.Dim_Product` p ON s.Product_Key=p.Product_Key
  ),
  payment_quality AS (
    SELECT COUNT(*) AS n, COUNT(DISTINCT p.Sale_ID) AS receipts,
      COUNTIF(p.Payment_Fact_ID IS NULL OR p.Sale_ID IS NULL) AS null_id,
      COUNT(p.Payment_Fact_ID)-COUNT(DISTINCT p.Payment_Fact_ID) AS duplicate_key,
      COUNT(p.Sale_ID)-COUNT(DISTINCT p.Sale_ID) AS duplicate_receipt,
      COUNTIF(p.Date_Key IS NULL) AS null_date_fk, COUNTIF(p.Employee_SK IS NULL) AS null_employee_fk,
      COUNTIF(p.Payment_Method_Key IS NULL) AS null_method_fk,
      COUNTIF(p.Date_Key IS NOT NULL AND d.Date_Key IS NULL) AS date_orphans,
      COUNTIF(p.Employee_SK IS NOT NULL AND e.Employee_SK IS NULL) AS employee_orphans,
      COUNTIF(p.Payment_Method_Key IS NOT NULL AND m.Payment_Method_Key IS NULL) AS method_orphans,
      COUNTIF(d.Full_Date < e.Start_Date OR d.Full_Date > e.End_Date) AS outside_employee_version,
      MIN(p.Date_Key) AS min_date_key, MAX(p.Date_Key) AS max_date_key,
      MIN(d.Full_Date) AS first_date, MAX(d.Full_Date) AS last_date,
      SUM(p.Payment_Count) AS payment_events, ROUND(SUM(p.Payment_Amount),2) AS simulated_payment_amount,
      COUNTIF(p.Payment_Count IS DISTINCT FROM 1 OR p.Payment_Amount IS NULL OR p.Payment_Amount < 0) AS measure_errors,
      COUNTIF(ABS(p.Payment_Amount-ROUND(p.Payment_Amount,2))>1e-8 OR
        IS_NAN(p.Payment_Amount) OR IS_INF(p.Payment_Amount)) AS invalid_cent_precision
    FROM `walmart-513512.walmart_dw.Fact_Payment` p
    LEFT JOIN `walmart-513512.walmart_dw.Dim_Date` d ON p.Date_Key=d.Date_Key
    LEFT JOIN `walmart-513512.walmart_dw.Dim_Employee` e ON p.Employee_SK=e.Employee_SK
    LEFT JOIN `walmart-513512.walmart_dw.Dim_Payment_Method` m ON p.Payment_Method_Key=m.Payment_Method_Key
  )
SELECT date_quality, product_quality, method_quality, employee_quality, sales_quality, payment_quality
FROM date_quality CROSS JOIN product_quality CROSS JOIN method_quality
CROSS JOIN employee_quality CROSS JOIN sales_quality CROSS JOIN payment_quality;

-- Block receipts | Live job it3107_audit_receipts_1796137495202
WITH
  sales AS (
    SELECT Sale_ID, COUNT(*) AS lines, COUNT(DISTINCT Date_Key) AS dates,
      COUNT(DISTINCT Employee_SK) AS employees, MIN(Date_Key) AS date_key,
      MIN(Employee_SK) AS employee_sk, SUM(CAST(ROUND(Sales_Amount*100) AS INT64)) AS cents
    FROM `walmart-513512.walmart_dw.Fact_Sales` GROUP BY Sale_ID
  ),
  payments AS (
    SELECT Sale_ID, COUNT(*) AS events, COUNT(DISTINCT Date_Key) AS dates,
      COUNT(DISTINCT Employee_SK) AS employees, MIN(Date_Key) AS date_key,
      MIN(Employee_SK) AS employee_sk, SUM(CAST(ROUND(Payment_Amount*100) AS INT64)) AS cents
    FROM `walmart-513512.walmart_dw.Fact_Payment` GROUP BY Sale_ID
  )
SELECT COUNT(*) AS reconciled_key_universe,
  COUNTIF(s.Sale_ID IS NULL) AS payment_only,
  COUNTIF(p.Sale_ID IS NULL) AS sales_only,
  COUNTIF(s.lines>1) AS multi_line_receipts,
  COUNTIF(p.events>1) AS multi_payment_receipts,
  COUNTIF(s.dates!=1 OR s.employees!=1 OR p.dates!=1 OR p.employees!=1) AS inconsistent_receipt_grain,
  COUNTIF(s.Sale_ID IS NOT NULL AND p.Sale_ID IS NOT NULL
    AND (s.date_key IS DISTINCT FROM p.date_key OR s.employee_sk IS DISTINCT FROM p.employee_sk))
    AS shared_dimension_mismatches,
  COUNTIF(s.Sale_ID IS NOT NULL AND p.Sale_ID IS NOT NULL AND s.cents IS DISTINCT FROM p.cents) AS amount_mismatches,
  SUM(s.cents) AS sales_cents, SUM(p.cents) AS payment_cents
FROM sales s FULL OUTER JOIN payments p USING (Sale_ID);

-- Block demo | Live job it3107_audit_demo_1796137495204
-- Slide 13 input. To try another window, change both INT64 date keys below.
WITH params AS (
  SELECT 20150101 AS first_date_key, 20150107 AS last_date_key
),
sales AS (
  SELECT Date_Key, COUNT(*) AS reconstructed_sales_lines,
    COUNT(DISTINCT Sale_ID) AS reconstructed_receipts, SUM(Quantity) AS units,
    SUM(CAST(ROUND(Sales_Amount*100) AS INT64)) AS sales_cents
  FROM `walmart-513512.walmart_dw.Fact_Sales` CROSS JOIN params
  WHERE Date_Key BETWEEN first_date_key AND last_date_key GROUP BY Date_Key
),
payments AS (
  SELECT Date_Key, SUM(Payment_Count) AS simulated_payment_events,
    SUM(CAST(ROUND(Payment_Amount*100) AS INT64)) AS payment_cents
  FROM `walmart-513512.walmart_dw.Fact_Payment` CROSS JOIN params
  WHERE Date_Key BETWEEN first_date_key AND last_date_key GROUP BY Date_Key
)
SELECT d.Full_Date AS date,
  COALESCE(s.reconstructed_sales_lines,0) AS reconstructed_sales_lines,
  COALESCE(s.reconstructed_receipts,0) AS reconstructed_receipts,
  COALESCE(s.units,0) AS units,
  CAST(COALESCE(s.sales_cents,0) AS NUMERIC)/100 AS estimated_sales_usd,
  COALESCE(p.simulated_payment_events,0) AS simulated_payment_events,
  CAST(COALESCE(p.payment_cents,0) AS NUMERIC)/100 AS simulated_payment_usd,
  CAST(COALESCE(s.sales_cents,0)-COALESCE(p.payment_cents,0) AS NUMERIC)/100 AS difference_usd
FROM `walmart-513512.walmart_dw.Dim_Date` d CROSS JOIN params
LEFT JOIN sales s USING (Date_Key) LEFT JOIN payments p USING (Date_Key)
WHERE d.Date_Key BETWEEN first_date_key AND last_date_key ORDER BY date;

-- Block fingerprints | Live job it3107_audit_fingerprints_verified_1796137542836
SELECT 'Dim_Date' AS object, COUNT(*) AS row_count,
  LOWER(TO_HEX(SHA256(STRING_AGG(digest, '' ORDER BY digest)))) AS row_multiset_sha256
FROM (SELECT LOWER(TO_HEX(SHA256(TO_JSON_STRING([CAST(Date_Key AS STRING), CAST(Full_Date AS STRING), CAST(Day AS STRING), CAST(Month AS STRING), CAST(Month_Name AS STRING), CAST(Quarter AS STRING), CAST(Year AS STRING), CAST(Day_Of_Week AS STRING)])))) AS digest
      FROM `walmart-513512.walmart_dw.Dim_Date`)
UNION ALL
SELECT 'Dim_Employee' AS object, COUNT(*) AS row_count,
  LOWER(TO_HEX(SHA256(STRING_AGG(digest, '' ORDER BY digest)))) AS row_multiset_sha256
FROM (SELECT LOWER(TO_HEX(SHA256(TO_JSON_STRING([CAST(Employee_SK AS STRING), CAST(Employee_ID AS STRING), CAST(Employee_Name AS STRING), CAST(Start_Date AS STRING), CAST(End_Date AS STRING), CAST(Is_Current AS STRING)])))) AS digest
      FROM `walmart-513512.walmart_dw.Dim_Employee`)
UNION ALL
SELECT 'Dim_Payment_Method' AS object, COUNT(*) AS row_count,
  LOWER(TO_HEX(SHA256(STRING_AGG(digest, '' ORDER BY digest)))) AS row_multiset_sha256
FROM (SELECT LOWER(TO_HEX(SHA256(TO_JSON_STRING([CAST(Payment_Method_Key AS STRING), CAST(Payment_Method AS STRING)])))) AS digest
      FROM `walmart-513512.walmart_dw.Dim_Payment_Method`)
UNION ALL
SELECT 'Dim_Product' AS object, COUNT(*) AS row_count,
  LOWER(TO_HEX(SHA256(STRING_AGG(digest, '' ORDER BY digest)))) AS row_multiset_sha256
FROM (SELECT LOWER(TO_HEX(SHA256(TO_JSON_STRING([CAST(Product_Key AS STRING), CAST(Product_ID AS STRING), CAST(Product_Name AS STRING)])))) AS digest
      FROM `walmart-513512.walmart_dw.Dim_Product`)
UNION ALL
SELECT 'Fact_Payment' AS object, COUNT(*) AS row_count,
  LOWER(TO_HEX(SHA256(STRING_AGG(digest, '' ORDER BY digest)))) AS row_multiset_sha256
FROM (SELECT LOWER(TO_HEX(SHA256(TO_JSON_STRING([CAST(Payment_Fact_ID AS STRING), CAST(Date_Key AS STRING), CAST(Employee_SK AS STRING), CAST(Payment_Method_Key AS STRING), CAST(Sale_ID AS STRING), CAST(CAST(ROUND(Payment_Amount*100) AS INT64) AS STRING), CAST(Payment_Count AS STRING)])))) AS digest
      FROM `walmart-513512.walmart_dw.Fact_Payment`)
UNION ALL
SELECT 'Fact_Payment_clustered' AS object, COUNT(*) AS row_count,
  LOWER(TO_HEX(SHA256(STRING_AGG(digest, '' ORDER BY digest)))) AS row_multiset_sha256
FROM (SELECT LOWER(TO_HEX(SHA256(TO_JSON_STRING([CAST(Payment_Fact_ID AS STRING), CAST(Date_Key AS STRING), CAST(Employee_SK AS STRING), CAST(Payment_Method_Key AS STRING), CAST(Sale_ID AS STRING), CAST(CAST(ROUND(Payment_Amount*100) AS INT64) AS STRING), CAST(Payment_Count AS STRING)])))) AS digest
      FROM `walmart-513512.walmart_dw.Fact_Payment_clustered`)
UNION ALL
SELECT 'Fact_Sales' AS object, COUNT(*) AS row_count,
  LOWER(TO_HEX(SHA256(STRING_AGG(digest, '' ORDER BY digest)))) AS row_multiset_sha256
FROM (SELECT LOWER(TO_HEX(SHA256(TO_JSON_STRING([CAST(Sales_Fact_ID AS STRING), CAST(Date_Key AS STRING), CAST(Product_Key AS STRING), CAST(Employee_SK AS STRING), CAST(Sale_ID AS STRING), CAST(Quantity AS STRING), CAST(CAST(ROUND(Sale_Unit_Price*100) AS INT64) AS STRING), CAST(CAST(ROUND(Sales_Amount*100) AS INT64) AS STRING)])))) AS digest
      FROM `walmart-513512.walmart_dw.Fact_Sales`)
UNION ALL
SELECT 'Fact_Sales_clustered' AS object, COUNT(*) AS row_count,
  LOWER(TO_HEX(SHA256(STRING_AGG(digest, '' ORDER BY digest)))) AS row_multiset_sha256
FROM (SELECT LOWER(TO_HEX(SHA256(TO_JSON_STRING([CAST(Sales_Fact_ID AS STRING), CAST(Date_Key AS STRING), CAST(Product_Key AS STRING), CAST(Employee_SK AS STRING), CAST(Sale_ID AS STRING), CAST(Quantity AS STRING), CAST(CAST(ROUND(Sale_Unit_Price*100) AS INT64) AS STRING), CAST(CAST(ROUND(Sales_Amount*100) AS INT64) AS STRING)])))) AS digest
      FROM `walmart-513512.walmart_dw.Fact_Sales_clustered`)
ORDER BY object;

-- Block dashboard | Live job it3107_audit_dashboard_1796137495204
WITH
  methods AS (
    SELECT m.Payment_Method, COUNT(*) AS simulated_payment_rows,
      ROUND(SUM(p.Payment_Amount),2) AS simulated_payment_usd
    FROM `walmart-513512.walmart_dw.Fact_Payment` p JOIN `walmart-513512.walmart_dw.Dim_Payment_Method` m USING (Payment_Method_Key)
    GROUP BY m.Payment_Method
  ),
  view_check AS (
    SELECT COUNT(*) AS group_rows, COUNT(DISTINCT TO_JSON_STRING(STRUCT(Employee_ID,Year,Month))) AS distinct_groups,
      SUM(units_sold) AS units, ROUND(SUM(total_sales),2) AS estimated_sales,
      SUM(payment_events) AS simulated_payment_events, ROUND(SUM(total_payments),2) AS simulated_payment_amount,
      COUNTIF(ABS(total_sales-total_payments)>0.005) AS amount_mismatch_groups
    FROM `walmart-513512.walmart_dw.v_employee_month`
  )
SELECT view_check, ARRAY(SELECT AS STRUCT * FROM methods ORDER BY simulated_payment_rows DESC, Payment_Method) AS payment_mix
FROM view_check;

-- Block kpi | Live job it3107_audit_kpi_1796137583507
WITH
  monthly AS (
    SELECT DATE_TRUNC(d.Full_Date, MONTH) AS month_start, COUNT(DISTINCT d.Full_Date) AS days_with_lines,
      SUM(s.Quantity) AS observed_units, COUNT(DISTINCT s.Sale_ID) AS reconstructed_receipts,
      SUM(CAST(ROUND(s.Sales_Amount*100) AS INT64)) AS estimated_sales_cents
    FROM `walmart-513512.walmart_dw.Fact_Sales` s JOIN `walmart-513512.walmart_dw.Dim_Date` d USING (Date_Key)
    GROUP BY month_start
  ),
  product AS (
    SELECT p.Product_Key,p.Product_ID,p.Product_Name,SUM(s.Quantity) AS observed_units,
      SUM(CAST(ROUND(s.Sales_Amount*100) AS INT64)) AS estimated_sales_cents
    FROM `walmart-513512.walmart_dw.Fact_Sales` s JOIN `walmart-513512.walmart_dw.Dim_Product` p USING (Product_Key)
    GROUP BY p.Product_Key,p.Product_ID,p.Product_Name
    ORDER BY observed_units DESC, Product_Key LIMIT 5
  )
SELECT ARRAY(SELECT AS STRUCT * FROM monthly ORDER BY month_start) AS monthly,
  ARRAY(SELECT AS STRUCT * FROM product ORDER BY observed_units DESC, Product_Key) AS top_product,
  ARRAY(SELECT AS STRUCT Is_Current, End_Date, COUNT(*) AS versions
        FROM `walmart-513512.walmart_dw.Dim_Employee` GROUP BY Is_Current, End_Date ORDER BY Is_Current, End_Date) AS scd_end_dates;
