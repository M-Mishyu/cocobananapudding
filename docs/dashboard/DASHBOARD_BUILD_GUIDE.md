# Reproduce the refined Walmart dashboard

The existing report uses five restricted Google Sheets tabs populated from validated BigQuery exports. Each worksheet is connected as its own Data Studio source. Access to the report and workbook depends on their Google sharing settings.

[Sales & Payment Analytics](https://datastudio.google.com/reporting/e561304e-f21d-4435-86c2-78bb66584a1f/page/RVnEG) · [Data Quality](https://datastudio.google.com/reporting/e561304e-f21d-4435-86c2-78bb66584a1f/page/p_xpt99j3t9d) · [Google Sheets workbook](https://docs.google.com/spreadsheets/d/1E_un8I7LdtVGKuJwc9IdDX-HqAbSTT7fZ7NPrOJysj0/edit)

## 1. Obtain and validate the snapshot

Use the team's five approved CSVs when reproducing the original snapshot. The repository includes the [export manifest](evidence/EXPORT_PROVENANCE_AND_VALIDATION_MANIFEST.json), which records the exact GoogleSQL, original SHA-256 hashes, schemas, row counts, extraction details and job IDs. Keep the CSVs in an approved local folder or under the ignored repository directory `outputs/dashboard-exports`.

From the repository root, run:

```text
python scripts/verify_dashboard_exports.py outputs/dashboard-exports
```

For a fresh extract, first confirm that the deployed views and their base tables are still readable using an authorized BigQuery CLI session in the US location. The historical [deployment completion report](evidence/DEPLOYMENT_COMPLETION_REPORT.md) documents the Sandbox expiry and the [ten passed checks](evidence/deployed-validation/validation_receipt.json). The original report remains usable through the retained Sheets snapshot when the underlying warehouse is unavailable.

```text
python sql/dashboard_mart/verify_dashboard.py --deployed --output-dir outputs/dashboard-checks
```

Choose a new validation output directory for each run. The validator submits read-only SELECTs and validates sales, payments, the independent date drill-across, the tested date windows, and the quality checks. The reviewed [create-only DDL](../../sql/dashboard_mart/01_create_dashboard_mart.sql) records the deployed definitions. Creation requires its own approval.

Use the `exports.*.query` statements from the manifest to obtain complete CSV results. In BigQuery Console, save the complete result for each query as a CSV and use the exact `exports.*.file` filename. With the authenticated BigQuery CLI, use `bq --project_id=walmart-513512 --location=US --format=csv query --use_legacy_sql=false --maximum_bytes_billed=134217728 --max_rows=20000` and pass the exact statement on standard input. Write the result in UTF-8. Keep all rows, including both the first and last dates. Compare the CLI CSV with the recorded schema and the row counts below.

| Export | Data rows |
|---|---:|
| `v_sales_daily.csv` | 180 |
| `v_product_performance_daily.csv` | 16,125 |
| `v_payment_method_mix_daily.csv` | 720 |
| `v_date_drill_across.csv` | 180 |
| `v_etl_quality.csv` | 57 |

Run `python scripts/verify_dashboard_exports.py outputs/dashboard-exports --regenerated` on a fresh serialization. This checks schema, types, grain, per-date reconciliations, exact decimal totals, ranking, quality and the filtered payment denominator. For a byte-for-byte check against the historical exports, use the command without `--regenerated`. Keep the original manifest as the record of the historical export.

## 2. Connect and reproduce the two pages

Import the files according to the [Sheets guide](GOOGLE_SHEETS_IMPORT_GUIDE.md). Use the [field mapping](DASHBOARD_FIELD_MAPPING.md) for connector types, date dimensions and aggregation. Connect each tab separately with row 1 as headers.

### Sales & Payment Analytics

- Use `v_sales_daily` for SUM scorecards for observed units, estimated sales, and reconstructed receipts. Use `v_date_drill_across` for the simulated payment event scorecard.
- Build the monthly combination chart from `v_sales_daily`, grouped by Year Month of `sales_date` in chronological order. Plot estimated sales in USD and observed units on separately labeled axes. Mark June 2015 as partial.
- Plot `product_name` from `v_product_performance_daily` in a descending Top 5 bar chart by SUM of `observed_units`. Turn off the Others category and show whole-unit labels.
- Plot all four `payment_method` categories as a pie using SUM of `simulated_payment_events`. The date control sets the time window. Keep method and product filters outside this chart's scope so the denominator remains all methods.
- From `v_date_drill_across`, display Date, Est. Sales, Paid and Difference, ordered by date. Use USD with two decimals for the three value columns. The underlying view reconciles independently aggregated sales and payments.
- Use `sales_date` as the date-range dimension for all four dated sources. Keep the supported scope in the header and retain the existing provenance note about observed, estimated, reconstructed and simulated measures.

### Data Quality

Use `v_etl_quality` for the total-count scorecard, a status table grouped by `passed`, and a detail table keyed by source and check. Use the original Boolean values. Explain TRUE as Passed and count the live rows by status. The quality snapshot uses no date-range filter.

## 3. Validate in the viewer

Compare the four scorecards, 180 reconciliation dates and 57 passing checks to the [refinement report](DASHBOARD_REFINEMENT_REPORT.md). Apply January 1–7, 2015 and verify 8,609 units, $18,724.34 estimated sales, 2,773 reconstructed receipts and 2,773 simulated events. The seven dates must each have a $0.00 difference. Confirm the credit-card tooltip shows 1,185 events, about 42.73% of the 2,773 in-period events. Reset the report after testing.

Inspect both pages in Viewer mode and compare against the three [final Slide 8 captures](evidence/slide-08/). Keep the workbook and report restricted and verify the intended viewer has access.

## 4. Reproduce the optional Slide 13 execution evidence

From the repository root with an authorized BigQuery CLI session, run:

```text
python sql/dashboard_mart/record_slide13.py --output-dir outputs/slide13-capture
python sql/dashboard_mart/record_slide13.py --replay outputs/slide13-capture/slide_13_bigquery_execution.cast
```

The recorder reads the approved [source SELECT](../../sql/dashboard_mart/evidence/slide13_source_preview.sql), records an actual successful query and writes a receipt with the job ID and seven reconciliation rows. Its replay plays back the saved terminal capture locally. Keep recordings and credentials out of Git.
