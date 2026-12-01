# Slide 7 8 and 13 evidence plan

This plan follows the supplied **Final Project Workflow Presentation and Report**, pages 2–3. It uses validated BigQuery SELECT results. Capture the queries and results before the defense and use the captured demo during the presentation.

## Slide 7 · Drill across at a shared grain

Show two paths into the shared date grain. Aggregate `Fact_Sales` to one row per `Date_Key` and `Fact_Payment` to one row per `Date_Key` independently. Attach both aggregates once to `Dim_Date`. For the optional employee-month drill, show `Employee_SK` as the fact binding and `Employee_ID` as the rollup identity. Highlight 72 unique employee-month groups and zero amount mismatches.

Use the observed distinction in the defense. There are 188,635 sales lines, 72,633 reconstructed receipts and 72,633 simulated payment events. Every receipt had multiple lines. Direct row-level joining would repeat payment amounts. The independent receipt summaries reconcile all 72,633 IDs, with zero date/employee or cents mismatches. This is a model and ETL check because the simulated payment amounts were constructed from the lines.

## Slide 8 · Dashboard and OLAP results

Plot one daily or monthly series for **M5 observed units** and show the three baseline cards for January 1–June 29, 2015. Use CA_1 and 100 selected product series in the source caption.

| Card | Live result | Presentation wording |
|---|---:|---|
| Units | 224,990 | M5 observed units for the selected slice |
| Sales value | $470,911.46 | Estimated sales value from M5 weekly listed prices |
| Receipts | 72,633 | Reconstructed receipt count, in the simulation block |

May had 40,973 units, the highest calendar-month total in this slice. June captures only the first 29 days. If the slide includes product drill, the leading observed-volume product was `FOODS_3_090` with 8,682 units. If it includes payment mix, label the whole panel simulated and show count of events. Credit card 31,496, debit card 18,018, cash 15,927, digital wallet 7,192. Keep the title and units visible when exporting the figure. The query-backed exhibit can be prepared from the validated results without a new BigQuery view.

## Slide 13 · One-minute prototype demo

| Time | Show |
|---|---|
| 0:00–0:15 | Open the saved SELECT text. Show the date input `20150101`–`20150107` and the source scope. |
| 0:15–0:40 | Show the separate sales and payment CTEs grouping by `Date_Key`, then the calendar join and the run action from the captured recording. |
| 0:40–1:00 | Show seven output rows, the zero difference column, and the totals of 8,609 units, $18,724.34 estimated sales, and 2,773 simulated payments. Explain that the equality confirms reconciliation within the reconstructed dataset. |

| Date | Units | Estimated sales USD | Simulated payment events | Simulated payment USD | Difference USD |
|---|---:|---:|---:|---:|---:|
| 2015-01-01 | 849 | 1,827.93 | 272 | 1,827.93 | 0.00 |
| 2015-01-02 | 1,298 | 2,849.03 | 422 | 2,849.03 | 0.00 |
| 2015-01-03 | 1,370 | 3,138.26 | 442 | 3,138.26 | 0.00 |
| 2015-01-04 | 1,799 | 4,006.43 | 582 | 4,006.43 | 0.00 |
| 2015-01-05 | 1,253 | 2,772.84 | 406 | 2,772.84 | 0.00 |
| 2015-01-06 | 1,049 | 2,162.87 | 332 | 2,162.87 | 0.00 |
| 2015-01-07 | 991 | 1,966.98 | 317 | 1,966.98 | 0.00 |

Use the block named `demo` in [the validation SQL](PROPOSED_READ_ONLY_VALIDATION.sql). Dry-run estimate 7,782,392 bytes. Executed job `it3107_audit_demo_1796137495204`. Capture visible filters, source labels, query success and result rows. A recording and slide deck are separate deliverables from this audit plan.

## Assignment 10 evidence

Archive the audited schemas, exact query text and job IDs, snapshot fingerprints, ETL validation results, and exported dashboard exhibits together. Document why POS and mining use different grains and periods. The reproducibility section should record the data source, cent rounding, versioned employee joins and the per-fact aggregation steps.
