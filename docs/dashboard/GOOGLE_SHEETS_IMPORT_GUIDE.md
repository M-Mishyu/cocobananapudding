# Google Sheets import guide

Create one restricted Google Sheets workbook for the five validated CSVs. Use the original UTF-8 CSVs from this export. Keep the [provenance manifest](evidence/EXPORT_PROVENANCE_AND_VALIDATION_MANIFEST.json) and [SHA-256 list](evidence/SHA256SUMS.txt) with the source files. To verify a file on Windows, use `Get-FileHash -Algorithm SHA256 -LiteralPath .\v_sales_daily.csv` and compare it with the listed hash. These CSVs are dated snapshots of the deployed views.

## Import the five tabs

1. Open a blank workbook and set **File → Settings → Locale** to **United States** before importing. This makes decimal points and ISO date conversion consistent. Give it a dated name such as IT3107 Walmart Dataset v2 Dashboard Snapshot.
2. For each CSV, choose **File → Import → Upload**, select the file, and choose **Insert new sheet(s)**. Use comma as the separator. Enable conversion of text to numbers, dates, and formulas for these validated exports. String fields were checked for spreadsheet-formula prefixes. Retain the original CSVs as the checksum reference.
3. Rename the imported worksheets exactly as shown. Each tab should have headers on row 1 and data beginning in row 2. Keep the rectangles free of totals, blank header rows, merged cells, formulas, footnotes, and extra columns. Freeze the first row if useful. Delete only the initial empty tab when the five imports are present.
4. On each dated tab format column A as a date and display it as `yyyy-mm-dd`. Verify a cell such as A2 is a date serial with `=ISNUMBER(A2)`. If conversion left ISO strings as text, convert a copy of the column in a scratch sheet using `DATE(VALUE(LEFT(A2,4)),VALUE(MID(A2,6,2)),VALUE(RIGHT(A2,2)))`, paste values back into column A and remove temporary formulas. Keep `date_key` a whole number and an identifier.
5. Format unit/event/line counts and ID keys as plain whole numbers, dollar metrics as USD with two displayed decimal places, and `daily_event_share` as a percent from its stored 0–1 value. Keep spend and share cells numeric. Verify `passed` is Boolean with `ISLOGICAL(E2)`; if imported as text, normalize in a scratch range using `=UPPER(E2)="TRUE"` and paste values only. Preserve case and underscores in product and payment labels.

| CSV | Worksheet | Data rows | Used range |
|---|---|---:|---|
| `v_sales_daily.csv` | `v_sales_daily` | 180 | A1:F181 |
| `v_product_performance_daily.csv` | `v_product_performance_daily` | 16,125 | A1:H16126 |
| `v_payment_method_mix_daily.csv` | `v_payment_method_mix_daily` | 720 | A1:G721 |
| `v_date_drill_across.csv` | `v_date_drill_across` | 180 | A1:I181 |
| `v_etl_quality.csv` | `v_etl_quality` | 57 | A1:E58 |

## Verify the workbook before connecting

Run the checks temporarily outside the connector ranges or in a separate scratch workbook. Keep the finished workbook at five tabs.

| Check | Example formula or value |
|---|---|
| Data rows | `=COUNTA(v_sales_daily!A2:A)` returns 180. Repeat for each tab using the counts above. |
| Dates | On each dated tab, `COUNT` of column A's data range equals its row count. The minimum and maximum are January 1 and June 29, 2015. |
| Volume and estimate | `=SUM(v_sales_daily!C2:C181)` returns 224,990. `=ROUND(SUM(v_sales_daily!F2:F181),2)` returns 470,911.46. |
| Product rollup | Columns F, G, H of the product tab sum to 224,990 units, 188,635 reconstructed lines, and 470,911.46 estimated USD. |
| Simulated tenders | Columns E and F of the payment tab sum to 72,633 events and 470,911.46 simulated USD. |
| Reconciliation | `=COUNTIF(v_date_drill_across!I2:I181,"<>0")` returns zero. The 180-row count is also required. |
| Quality | `=COUNTIF(v_etl_quality!E2:E58,TRUE)` returns 57. Verify all 57 source/check keys are present and unique. |

If numeric cells are text or dates are misread, correct the locale/import before connecting. Keep the workbook and dashboard access restricted. A later refresh should replace the ranges from a new validated export, remove any stale trailing rows, and rerun these checks before changing the connected snapshot date.

[Google guidance for a connector-ready worksheet](https://docs.cloud.google.com/data-studio/tutorial-create-a-google-sheets-data-source)
