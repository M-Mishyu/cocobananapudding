# BigQuery Sandbox deployment completion

**Deployed and verified on December 2, 2026, Asia/Manila.** The US dataset and all five logical views were created from the approved Git blob. The live definitions match the reviewed SELECT bodies. All ten deployed-mode validation checks passed.

## Authorization and permission gate

Project: walmart-513512. Target: dashboard_mart. Location: US.
Reviewed commit: 30fc6e76fd5c553e02c7e2b946601fb9f491a918.
Approved DDL SHA-256: a2e6f4933ef142fd07332081582766393a2fe6c63d667cf5410cf5b608c3ded0.

Before creation, the target dataset returned NOT_FOUND. After the dataset CREATE, its metadata confirmed the US location, the creator's direct OWNER access and an empty namespace. Each approved statement then ran as a separate job. The CLI temporarily reported a Windows shell memory error during post-deployment verification. The reviewed deployed-mode validator completed successfully and the independent verification was rerun serially. No CREATE was retried and no deployed SQL was changed.

## Created objects and expiration

| Order | Object | Operation | BigQuery job ID |
|---|---|---|---|
| 1 | dashboard_mart | CREATE_SCHEMA DONE | it3107_sandbox_deploy_20261201_223514_370228_01_dashboard_mart |
| 2 | v_sales_daily | CREATE_VIEW DONE | it3107_sandbox_deploy_20261201_223514_370228_02_v_sales_daily |
| 3 | v_product_performance_daily | CREATE_VIEW DONE | it3107_sandbox_deploy_20261201_223514_370228_03_v_product_performance_daily |
| 4 | v_payment_method_mix_daily | CREATE_VIEW DONE | it3107_sandbox_deploy_20261201_223514_370228_04_v_payment_method_mix_daily |
| 5 | v_date_drill_across | CREATE_VIEW DONE | it3107_sandbox_deploy_20261201_223514_370228_05_v_date_drill_across |
| 6 | v_etl_quality | CREATE_VIEW DONE | it3107_sandbox_deploy_20261201_223514_370228_06_v_etl_quality |

The dataset default and each view TTL are 60 days. The dates below are the actual BigQuery expiration times.

| View | Verified rows | Expiration UTC | Expiration Manila |
|---|---:|---|---|
| v_sales_daily | 180 | 2027-01-30 22:36:49.925 | 2027-01-31 06:36:49.925 |
| v_product_performance_daily | 16,125 | 2027-01-30 22:37:04.570 | 2027-01-31 06:37:04.570 |
| v_payment_method_mix_daily | 720 | 2027-01-30 22:37:20.651 | 2027-01-31 06:37:20.651 |
| v_date_drill_across | 180 | 2027-01-30 22:37:38.595 | 2027-01-31 06:37:38.595 |
| v_etl_quality | 57 | 2027-01-30 22:37:55.916 | 2027-01-31 06:37:55.916 |

The earliest source dependency, Dim_Date, was previously verified to expire on January 2, 2027 at 8:22:52 p.m. Manila time. If that occurs, the views can stop returning results before their own expiration.

## Deployed data checks

- All ten reviewed validation checks passed in deployed mode. The two loss regressions use filtered SELECT subqueries and verify that coverage fails when matching records disappear.
- All 57 ETL checks were present and passed. There were zero failed checks.
- All 180 dates reconciled at cent precision. Zero dates had nonzero dollar differences.
- The Dataset v2 snapshot contains 224,990 M5 observed units, 188,635 reconstructed sales lines, and 72,633 reconstructed receipts. Estimated sales at M5 weekly listed prices were $470,911.46. The 72,633 simulated payment events summed to $470,911.46.

### Independent verification job IDs

- view_definitions_and_expiry — it3107_sandbox_deploy_20261201_223514_370228_verify_view_definitions_and_expiry
- view_access_and_cardinality — it3107_sandbox_deploy_20261201_223514_370228_verify_view_access_and_cardinality
- kpis_and_reconciliation — it3107_sandbox_deploy_20261201_223514_370228_verify_kpis_and_reconciliation
- quality_health — it3107_sandbox_deploy_20261201_223514_370228_verify_quality_health

The [deployed validator receipt](deployed-validation/validation_receipt.json) holds the ten check job IDs and the prototype evidence SELECT job ID.

## Evidence files

- [Reviewed create-only SQL](../../../sql/dashboard_mart/01_create_dashboard_mart.sql)
- [Deployed validator receipt](deployed-validation/validation_receipt.json)
- [Subsequent export provenance and validation](EXPORT_PROVENANCE_AND_VALIDATION_MANIFEST.json)

Billing remained disabled. Source dataset metadata retained the same US location and default expiration settings. The release only created the six approved target objects. No source-table, retention or billing change, rollback, or PR merge was performed.
