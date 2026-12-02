# Walmart Sales & Demand Analytics dashboard refinement

## Executive summary

On December 2, 2026, both pages of the existing private Data Studio report were refined in place. The report uses five Google Sheets worksheets populated with verified Dataset v2 exports from the BigQuery dashboard mart. Both periods passed regression testing, and the report was returned to its full-period view.

## Original dashboard issues

The original pages used default styling, uneven KPI card widths, and field names that were shortened by the table layout. The revenue KPI omitted the dollar sign. The top-products chart lacked exact bar labels, and the Data Quality page needed a clearer explanation of the Boolean status and the meaning of the checks.

## Visual refinements

- Both pages use navy headers, a light neutral canvas, darker text, and subtle borders. The Sales header identifies Store CA_1, 100 selected product series, and the January 1–June 29, 2015 scope. It identifies June as partial.
- The four KPI cards measure 250 × 150 report pixels. The sales KPI displays an explicit dollar sign and two decimals. Counts retain their complete precision and grouping separators.
- The monthly chart shows the estimated-sales series in blue and the observed-units series in yellow. Its axis and legend labels identify each unit, and the months run from January through June.
- The products chart uses Walmart-blue bars, exact whole-unit labels, and full M5 identifiers. The chart uses the available width for the bars after removal of its single-series legend.
- The reconciliation table shows Date, Est. Sales, Paid, and Difference with readable headers. Paid represents simulated payments. All three monetary columns use USD with two decimals.
- The Data Quality page includes a status summary and a complete detail table with the headings Source Table, Validation Check, Status, Observed Count, and Expected Count. Long check identifiers can wrap.
- The page notes explain the provenance of the values, the independent aggregation of sales and payments, and what the ETL checks establish.

## Functional behavior and implementation choices

Display titles, aliases, currency formats, colors, and card geometry changed at the report level. The original chart sources, field definitions, sums, filters, and grains were retained. The date selector still drives sales, product ranking, payment mix, and reconciliation. The payment pie divides the in-period event count for each method by the sum of events across the four methods in that period.

The status summary counts records grouped by the imported Boolean field. The caption identifies TRUE as Passed. The detail table and status summary provide coverage for both status values as present in the snapshot.

## Features evaluated and remaining limitations

- The earlier verification documented connector errors for calculated Boolean scorecards. This refinement uses the live total scorecard and the verified status summary. The zero failures and 100% pass rate below are regression results derived from the underlying 57 records.
- The authorized payment chart retains its pie layout, source category labels, and event counts in tooltips. A donut layout and category display aliases were left as optional changes.
- Data Studio sizes the KPI type to fit each card label. The tables retain their internal scrollbar and pagination for rows beyond the visible area. Some long validation identifiers wrap onto a second line.
- Conditional exception colors and additional controls were left outside the refinement.

## Full-period regression

| Metric | Verified result |
|---|---:|
| M5 observed units | 224,990 |
| Estimated sales | $470,911.46 |
| Reconstructed receipts | 72,633 |
| Simulated payment events | 72,633 |
| Reconciliation dates | 180 |
| Dates with a monetary or receipt/payment count difference | 0 |
| Total ETL checks | 57 |
| Passing ETL checks | 57 |
| Failed ETL checks | 0 |
| ETL validation pass rate | 100% |

The viewer showed the four KPI values, 180 reconciliation dates, and 57 checks under TRUE. Independent comparisons of all 180 exported rows found exact agreement between daily sales and payment amounts and counts. The viewer chart displayed January through June in chronological order.

| Rank | M5 product | Observed units |
|---:|---|---:|
| 1 | FOODS_3_090 | 8,682 |
| 2 | FOODS_3_586 | 8,021 |
| 3 | FOODS_3_120 | 7,889 |
| 4 | FOODS_3_252 | 7,117 |
| 5 | FOODS_3_282 | 6,485 |

The ranking and exact bar labels matched an independent aggregation of the product export.

## January 1–7, 2015 regression

| Metric | Verified result |
|---|---:|
| M5 observed units | 8,609 |
| Estimated sales | $18,724.34 |
| Reconstructed receipts | 2,773 |
| Simulated payment events | 2,773 |
| Reconciliation dates | 7 |
| Dates with a difference | 0 |
| Simulated credit-card events | 1,185 |
| Credit-card share | 42.73% |

The viewer tooltip showed 1,185 and 42.7% using its one-decimal display. The checked export ratio was 1,185 divided by 2,773 events. The product chart reordered for the date range. Reset cleared the selected range and restored the four full-period KPIs and the 180-date table.

## Visual quality assurance and screenshot inventory

Both viewer pages were inspected for clipped chart titles, unreadable headers, overlapping components, broken visuals, and missing provenance. The four reconciliation headers are visible after shortening them. The final screenshots are 2400 × 1800 pixels and contain the complete report canvas with browser controls and transient tooltips outside the capture.

| File | Viewer state |
|---|---|
| [SLIDE_08_SALES_PAYMENT_REFINED.png](evidence/slide-08/SLIDE_08_SALES_PAYMENT_REFINED.png) | Sales and payments, full period |
| [SLIDE_08_FILTERED_WEEK_REFINED.png](evidence/slide-08/SLIDE_08_FILTERED_WEEK_REFINED.png) | Sales and payments, January 1–7, 2015 |
| [SLIDE_08_DATA_QUALITY_REFINED.png](evidence/slide-08/SLIDE_08_DATA_QUALITY_REFINED.png) | ETL status and detail table |

The original Slide 8 screenshots and historical verification entries remain available.

## Report and source links

- [Sales & Payment Analytics](https://datastudio.google.com/reporting/e561304e-f21d-4435-86c2-78bb66584a1f/page/RVnEG)
- [Data Quality & ETL Validation](https://datastudio.google.com/reporting/e561304e-f21d-4435-86c2-78bb66584a1f/page/p_xpt99j3t9d)
- [IT3107_Walmart_Dashboard_Data](https://docs.google.com/spreadsheets/d/1E_un8I7LdtVGKuJwc9IdDX-HqAbSTT7fZ7NPrOJysj0/edit)

## Preservation and access

The same report and five worksheet connections were preserved. BigQuery warehouse and mart resources, source data, the workbook, billing, and the Canva presentation were outside the edit scope. The report's sharing dialog was checked after the refinement and showed Restricted access.
