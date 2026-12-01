# Dashboard connection and prototype evidence

The live integration is pending retention, billing and data-source approval. The prototype reads the verified Dataset v2 snapshot from the current warehouse through inlined SELECTs and captures only aggregate evidence.

## Connection plan

1. Duplicate or identify the existing internal report before switching its data source. An existing live Looker Studio connection has not been verified. After approval, use the BigQuery connector and an approved billed project. Connect to the five `walmart-513512.dashboard_mart` views. Use viewer credentials for the internal pilot. If broader access is required, review authorized-view access and avoid exposing the warehouse base facts to report-only viewers. [BigQuery connector](https://docs.cloud.google.com/data-studio/connect-to-google-bigquery) · [Data credentials](https://docs.cloud.google.com/data-studio/data-credentials)
2. Set the report default date range to **January 1–June 29, 2015**. Use `sales_date` as the date control for date-grain sources and display the CA_1, 100-product scope. June is partial. Product controls bind only to the product source. Payment controls bind only to the payment panel. The ETL page shows snapshot checks and follows no report date range.
3. Use the sales view for cards and trends, the product view for ranks, the payment view for the labeled POS simulation, and the date-drill-across view for reconciliation. Show only additive metric fields with SUM. Receipt counts can roll up across dates in this verified snapshot, because each receipt belongs to one date. Product rows intentionally omit receipt counts. Use the ETL view for count, expectation and pass status. Show healthy only when the Dataset v2 quality source loads successfully with all 57 checks present and passing. Treat missing rows, source errors, or failures as a release block. The eight completeness checks compare the facts to independent Dataset v2 totals so paired record loss cannot pass. These numbers apply only to CA_1, the selected 100 series, and January 1 through June 29, 2015. Re-audit any intentional scope or snapshot change before changing the expected values.
4. `daily_event_share` is a single-day measure. For a selectable date range, use the [range payment query](03_payment_share_query.sql) or the [BI custom query](05_looker_payment_share.sql). In the BI connector, enable the built-in date-range parameters and apply the payment-method chart filter outside the query's denominator computation. Display the resulting range-level share as a percentage with no SUM. Validate the denominator with a one-method filter and with all methods. [Custom query parameters](https://docs.cloud.google.com/data-studio/use-parameters-in-a-custom-query)
5. Test as an intended viewer and record identity role, source names, date range, freshness, chart filters and query-cost settings. Check that report and exported slides label estimated value and simulated tenders distinctly from M5 observed units. Capture the evidence before swapping any shared connection.

## Slide 7 · Separate-fact drill across

Show sales lines and simulated payment events rolling up independently to `Date_Key`. Join the one-row-per-date aggregates and show the seven-day reconciliation table. State that all 72,633 receipt IDs passed the Phase 1 independent amount/date/employee comparison. The live warehouse recorded 188,635 reconstructed lines. Joining the two raw facts would repeat a payment over its receipt's multiple product lines. Use the [drill-across exhibit](evidence/slide_07_drill_across.png) and [reconciliation CSV](evidence/slide_07_13_daily_reconciliation.csv) for the visible check. The equality reflects the construction of the payment simulation.

## Slide 8 · OLAP dashboard evidence

Use the [KPI exhibit](evidence/slide_08_warehouse_kpis.png) and the [verified monthly CSV](evidence/slide_08_monthly_units.csv). The headline cards are 224,990 M5 units, $470,911.46 estimated listed-price sales, and 72,633 reconstructed receipts. The top five products and method counts are in the aggregate JSON receipt. Apply the snapshot scope caption and mark June as partial.

## Slide 13 · One-minute prototype

Use the [actual BigQuery CLI recording](evidence/slide_13_bigquery_execution.cast) and [job receipt with seven result rows](evidence/slide_13_bigquery_execution.json). The [rendered comparison table](evidence/slide_13_demo_result.png) is a fallback for presenting the values.

Run these commands from the repository root with Python and an authenticated BigQuery CLI. Choose a new output directory.

```powershell
$Dashboard = "IT3107_BigQuery_Dashboard_Implementation/sql/dashboard_mart"
python "$Dashboard/record_slide13.py" --output-dir slide13-capture
python "$Dashboard/record_slide13.py" --replay slide13-capture/slide_13_bigquery_execution.cast
```

The capture displays the exact [source SELECT](evidence/slide13_source_preview.sql) for January 1–7, its dry-run estimate, the actual CLI run, and a separate job metadata lookup. Only a successful, uncached SELECT with the same SQL, job ID and seven expected dates produces the companion JSON. The recording includes the returned rows. Replay uses the original capture timings and works locally without cloud access. It records only the command, SQL and non-sensitive output shown by the capture tool.

For an MP4, start an approved screen recorder with only the BigQuery query editor or terminal in frame. In the Console, paste the same source SELECT, check its byte estimate, click **Run**, show the successful job and job ID, then show all seven result rows. In a terminal, use the capture command above and frame the printed input, run, success and result. Keep the uncut original locally, remove account identifiers from any shared copy, and retain the job ID with the recording. Use a wide terminal or editor so the result columns stay legible. [Run a BigQuery query](https://docs.cloud.google.com/bigquery/docs/running-queries)

- **0:00–0:15** Show the query input and highlight January 1–7, 2015.
- **0:15–0:40** Point out the separate aggregation paths, show the run, and display job success.
- **0:40–1:00** Show seven rows, 8,609 M5 observed units, $18,724.34 estimated listed-price sales and 2,773 simulated payment events. The daily difference is zero throughout.

Use the [deployed version](04_slide13_demo.sql) after approved view creation and validation.

## Reproduce the validation

Run `python sql/dashboard_mart/verify_dashboard.py --output-dir <new-directory>` with the authenticated CLI. Preview mode executes individual read-only SELECTs against the candidates inlined from the view definitions. Use `--dry-run-only` to estimate all queries without executing them, or add `--deployed` after deployment to read the five actual view objects. The runner rejects non-SELECT statements, caps bytes billed per query, and exits nonzero on a mismatch. It compares daily, product and payment results to direct base-fact aggregations, the drill-across to an independently constructed UNION ALL reference, filtered period share to an unfiltered base-fact denominator, and snapshot totals and quality checks to the independently audited Dataset v2 baseline. The two read-only loss regressions always run on the candidate view with filtered source subqueries. Re-audit the baseline if the source scope is extended.

The report connection is pending. Reproduce the images and CSVs from the receipt with the [render script](evidence/render_slide_evidence.py) using Python and Matplotlib.
