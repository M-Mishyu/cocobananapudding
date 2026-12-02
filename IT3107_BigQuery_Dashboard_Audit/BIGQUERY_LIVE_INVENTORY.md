# BigQuery live inventory

**Project** `walmart-513512` · **Inspection** December 1, 2026, Asia/Manila · **Warehouse location** US

The authenticated Cloud CLI exposed one fully inventoried warehouse dataset with eight tables and one logical view. The two other dataset names were visible in the project listing, with table access denied. The warehouse has 60-day default table and partition expiry. Every listed warehouse object has an explicit expiration on **January 2, 2027 UTC**.

| Dataset | Location | Tables and views | Routine listing |
|---|---|---|---|
| `walmart_dw` | US | Eight tables and one view listed | Returned no visible routines |
| `_6261a94ebaa3f483e222b34ea41a3b77ff76066e` | US | `bigquery.tables.list` denied | Returned no visible routines |
| `_66120d9fd7c22dab2fa2a3e535db3ed64e876002` | US | `bigquery.tables.list` denied | Returned no visible routines |

## Objects and storage metadata

No time or range partitioning was recorded. All expirations below are UTC. Stored rows and bytes come from `bq show` table metadata. A separate SELECT supplied the logical view's row count.

| Object | Type | Rows | Storage bytes | Clustering, in order | Expires (UTC) |
|---|---|---:|---:|---|---|
| `Dim_Date` | TABLE | 180 | 11,599 | None | 2027-01-02 12:22:52 |
| `Dim_Employee` | TABLE | 15 | 960 | None | 2027-01-02 12:24:49 |
| `Dim_Payment_Method` | TABLE | 4 | 79 | None | 2027-01-02 12:25:44 |
| `Dim_Product` | TABLE | 100 | 2,966 | None | 2027-01-02 12:26:23 |
| `Fact_Sales` | TABLE | 188,635 | 12,072,640 | None | 2027-01-02 12:27:13 |
| `Fact_Payment` | TABLE | 72,633 | 4,067,448 | None | 2027-01-02 12:27:55 |
| `Fact_Sales_clustered` | TABLE | 188,635 | 12,072,640 | `Employee_SK`, `Date_Key` | 2027-01-02 12:35:56 |
| `Fact_Payment_clustered` | TABLE | 72,633 | 4,067,448 | `Employee_SK`, `Date_Key` | 2027-01-02 12:35:58 |
| `v_employee_month` | Logical view | 72 queried | No stored rows | None | 2027-01-02 12:39:58 |

Both clustered tables have the same row fingerprints as their base tables. The existing employee-month view aggregates the two base facts independently by `Employee_ID, Year, Month` and then full-outer-joins the summaries. It returned 72 unique groups, 224,990 units and 72,633 simulated payment events. All groups reconciled on dollars within one half cent.

## Exact live schemas

All reported fields are nullable, including fields with an omitted mode in the CLI metadata. No declared primary or foreign key constraints were reported by `bq show`. The QA SELECT checks the logical keys in the data.

- **Dim_Date** — `Date_Key INT64`, `Full_Date DATE`, `Day INT64`, `Month INT64`, `Month_Name STRING`, `Quarter INT64`, `Year INT64`, `Day_Of_Week STRING`.
- **Dim_Employee** — `Employee_SK INT64`, `Employee_ID INT64`, `Employee_Name STRING`, `Start_Date DATE`, `End_Date DATE`, `Is_Current INT64`.
- **Dim_Payment_Method** — `Payment_Method_Key INT64`, `Payment_Method STRING`.
- **Dim_Product** — `Product_Key INT64`, `Product_ID INT64`, `Product_Name STRING`.
- **Fact_Sales** — `Sales_Fact_ID INT64`, `Date_Key INT64`, `Product_Key INT64`, `Employee_SK INT64`, `Sale_ID INT64`, `Quantity INT64`, `Sale_Unit_Price FLOAT64`, `Sales_Amount FLOAT64`.
- **Fact_Payment** — `Payment_Fact_ID INT64`, `Date_Key INT64`, `Employee_SK INT64`, `Payment_Method_Key INT64`, `Sale_ID INT64`, `Payment_Amount FLOAT64`, `Payment_Count INT64`.
- **Fact_Sales_clustered** — `Sales_Fact_ID INT64`, `Date_Key INT64`, `Product_Key INT64`, `Employee_SK INT64`, `Sale_ID INT64`, `Quantity INT64`, `Sale_Unit_Price FLOAT64`, `Sales_Amount FLOAT64`.
- **Fact_Payment_clustered** — `Payment_Fact_ID INT64`, `Date_Key INT64`, `Employee_SK INT64`, `Payment_Method_Key INT64`, `Sale_ID INT64`, `Payment_Amount FLOAT64`, `Payment_Count INT64`.
- **v_employee_month** — `Employee_ID INT64`, `Year INT64`, `Month INT64`, `total_sales FLOAT64`, `units_sold INT64`, `sales_txns INT64`, `total_payments FLOAT64`, `payment_events INT64`.

## Logical grain and integrity

| Object | Key and relationships | Observed integrity |
|---|---|---|
| `Dim_Date` | `Date_Key` (YYYYMMDD), unique `Full_Date` | 180 daily rows. Zero duplicate or null keys/dates and zero key/date mismatches. |
| `Dim_Product` | `Product_Key`, business identifier `Product_ID`; imported M5 item code in `Product_Name` | 100 rows. Zero null or duplicate keys and zero duplicate business IDs. |
| `Dim_Employee` | `Employee_SK` identifies a version; `Employee_ID` identifies the simulated person | 15 rows for 12 employees. Zero null/duplicate surrogate keys, inverted intervals, overlaps, or employee IDs with anything other than one current version. The 12 current versions end at the snapshot boundary, June 29, 2015. |
| `Dim_Payment_Method` | `Payment_Method_Key`, unique method label | Four rows. Zero null or duplicate keys and zero duplicate labels. |
| `Fact_Sales` | `Sales_Fact_ID`, unique `(Sale_ID, Product_Key)`. FKs `Date_Key`, `Product_Key`, `Employee_SK`. | 188,635 reconstructed lines and 72,633 receipts. Zero tested null IDs/FKs, duplicate grain keys, orphans, out-of-version employee dates, and quantity or money formula errors. |
| `Fact_Payment` | `Payment_Fact_ID`, unique `Sale_ID`. FKs `Date_Key`, `Employee_SK`, `Payment_Method_Key`. | 72,633 simulated payments. Zero tested null IDs/FKs, duplicates, orphans, out-of-version employee dates, and event-count or amount errors. |

Facts cover January 1 through June 29, 2015. The receipt reconciliation first grouped each fact by `Sale_ID`. All 72,633 reconstructed receipts had multiple sales lines and one simulated payment. No sales-only or payment-only receipt, inconsistent receipt grain, date or employee mismatch, or cents mismatch was observed. Each fact summed to **47,091,146 cents** using its own rows.

## Evidence and limits

- Dataset metadata. `bq --project_id=walmart-513512 ls --all --max_results=10000` and `bq show walmart-513512:walmart_dw`.
- Tables and routines. `bq ls --max_results=10000 walmart-513512:walmart_dw`, `bq show walmart-513512:walmart_dw.OBJECT` per object, and `bq ls --routines --max_results=1000 walmart-513512:DATASET` per visible dataset. The inaccessible table listings returned the permission error above.
- Query evidence. Each SQL block in [the validation file](PROPOSED_READ_ONLY_VALIDATION.sql) was dry-run before execution. The jobs were US GoogleSQL SELECTs with no specified destination table. Actual bytes and job identifiers were retrieved with `bq --location=US show -j JOB_ID`.

| Validation block | Dry-run bytes | Processed bytes | Billed bytes | Job ID |
|---|---:|---:|---:|---|
| integrity | 16,145,247 | 16,145,247 | 62,914,560 | `it3107_audit_integrity_1796137495842` |
| receipts | 8,360,576 | 8,360,576 | 20,971,520 | `it3107_audit_receipts_1796137495202` |
| demo | 7,782,392 | 7,782,392 | 31,457,280 | `it3107_audit_demo_1796137495204` |
| fingerprints | 32,295,780 (upper bound) | 32,295,780 | 83,886,080 | `it3107_audit_fingerprints_verified_1796137542836` |
| dashboard | 8,946,279 | 8,946,279 | 52,428,800 | `it3107_audit_dashboard_1796137495204` |
| kpi | 7,551,486 | 7,551,486 | 41,943,040 | `it3107_audit_kpi_1796137583507` |

The first fingerprint attempt stopped at a 64 MiB cap. BigQuery required 80 MiB because billing minimums applied per table. The successful retry used a 96 MiB cap. All other checks used a 64 MiB cap. Successful jobs reported 280 MiB billed in aggregate, before any billing-plan allowance. There were no changes to named BigQuery resources, permissions, or source rows.

The disclosed Canva asset is a presentation reference. The handoff and inspected GitHub source contained no Looker Studio report or connection identifier. A live Looker Studio connection could not be verified from the available evidence. BigQuery metadata does not establish whether an external dashboard exists.
