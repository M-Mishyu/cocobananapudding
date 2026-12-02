# Google Data Studio field mapping

Connect each worksheet as a separate source and use row 1 as field names. The four dated views use `sales_date` as a Date and date-range dimension. Keep `date_key` and the numeric product and payment-method keys as unaggregated identifiers.

| Worksheet and grain | Dimensions | Metrics and use in the refined report |
|---|---|---|
| `v_sales_daily` · date | `sales_date`, `date_key` | SUM `observed_units`, `estimated_sales_usd` and `reconstructed_receipts` for scorecards. The monthly combination chart groups estimated sales and observed units by Year Month. `reconstructed_sales_lines` is also additive. |
| `v_product_performance_daily` · date × product | `sales_date`, `date_key`, `product_key`, `product_id`, `product_name` | Top five `product_name` M5 identifiers sorted descending by SUM `observed_units`. This view also supports SUM `reconstructed_sales_lines` and `estimated_sales_usd`. Receipt counts are held at the daily sales grain. |
| `v_payment_method_mix_daily` · date × method | `sales_date`, `date_key`, `payment_method_key`, `payment_method` | SUM `simulated_payment_events` for the four-method pie. `simulated_payment_usd` is additive. `daily_event_share` is a precomputed ratio scoped to one date and method. |
| `v_date_drill_across` · date | `sales_date`, `date_key` | SUM `simulated_payment_events` for the fourth scorecard. The daily table shows `estimated_sales_usd`, `simulated_payment_usd` and `difference_usd`. Read each day's difference independently because an overall total could conceal offsetting differences. |
| `v_etl_quality` · source × check | `source_name`, `check_name`, `passed` (Boolean) | Record Count for the total and the status table grouped by `passed`. Display `observed_count` and `expected_count` for each unique source/check key. The viewer caption identifies TRUE as Passed. |

The pie percentage is the selected method's event count divided by the count across all four methods in the selected period. Bind the date control to all four dated sources and leave the payment pie outside any method filter, product filter, or Top N restriction. The filtered baseline is 1,185 credit-card events divided by 2,773 total events, or 42.73%. Keep the snapshot quality page outside the date-control scope.

Keep `observed_units` labeled as M5 observations. Use USD formatting for listed-price estimated sales and the simulated payment amounts. Call receipt counts reconstructed and identify all payment activity as simulated.
