-- SEPARATE RETENTION APPROVAL REQUIRED. These affect metadata only.
-- After linking billing and securing backups, run each statement separately in US.
-- Confirm the owner's selected policy before using this no-expiry variant.
ALTER TABLE `walmart-513512.walmart_dw.Dim_Date` SET OPTIONS(expiration_timestamp = NULL);
ALTER TABLE `walmart-513512.walmart_dw.Dim_Employee` SET OPTIONS(expiration_timestamp = NULL);
ALTER TABLE `walmart-513512.walmart_dw.Dim_Payment_Method` SET OPTIONS(expiration_timestamp = NULL);
ALTER TABLE `walmart-513512.walmart_dw.Dim_Product` SET OPTIONS(expiration_timestamp = NULL);
ALTER TABLE `walmart-513512.walmart_dw.Fact_Sales` SET OPTIONS(expiration_timestamp = NULL);
ALTER TABLE `walmart-513512.walmart_dw.Fact_Payment` SET OPTIONS(expiration_timestamp = NULL);
ALTER VIEW `walmart-513512.walmart_dw.v_employee_month` SET OPTIONS(expiration_timestamp = NULL);
-- Optional future-object policy, only with separate approval.
-- Dataset defaults alone do not change the current objects' expiration timestamps.
ALTER SCHEMA `walmart-513512.walmart_dw`
SET OPTIONS(default_table_expiration_days = NULL, default_partition_expiration_days = NULL);
-- Preserve the clustered benchmark copies separately if their owner approves retention.
