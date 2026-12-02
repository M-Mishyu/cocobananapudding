# Warehouse reference versus live deployment

The six base tables in `walmart_dw` match Dataset v2. All six ordered column lists, row counts and normalized row-multiset SHA-256 hashes match the supplied CSV reference. The audit calculated the hashes from every row on both sides. It preserved field order and duplicate rows, serialized typed values as a JSON array of strings with nulls preserved, normalized amounts and prices to integer cents, hashed each row, sorted the hex hashes, and hashed the concatenation. Live base facts had zero invalid cent-precision rows. Hash equality establishes data parity at the stated normalization.

| Object | Reference / live grain | Reference / live rows | Date coverage in both | Missing or extra columns | Provenance | Finding |
|---|---|---:|---|---|---|---|
| `Dim_Date` | Calendar date / same | 180 / 180 | 2015-01-01 to 2015-06-29 | None | Source calendar | Match |
| `Dim_Employee` | SCD2 employee version / same (12 employee IDs) | 15 / 15 | Start dates Jan 1 to May 6, 2015. Latest inclusive end Jun 29, 2015 | None | 12 simulated employees and generated history | Match |
| `Dim_Payment_Method` | Tender method / same | 4 / 4 | Not dated | None | Simulated tender labels | Match |
| `Dim_Product` | Imported product / same | 100 / 100 | Not dated | None | Selected M5 item identifiers. Local numeric surrogate and business keys | Match |
| `Fact_Sales` | Receipt-product line / same | 188,635 / 188,635 | 2015-01-01 to 2015-06-29 | None | M5 units and listed-price estimates. Reconstructed receipt lines and staff | Match |
| `Fact_Payment` | Payment per receipt / same | 72,633 / 72,633 | 2015-01-01 to 2015-06-29 | None | Simulated tenders, payments and staff. Payment amount set from constructed sales | Match |

## Differences and missing layers

| Item | Live result | Disposition |
|---|---|---|
| Prior Dataset v1 | The six live base tables match Dataset v2, including `Employee_SK` and all six SCD2 columns. | Treat the prior fully randomized design and `Employee_Key` references as historical. No base-table replacement is indicated. |
| Key and type enforcement | Key fields are nullable in metadata and no PK/FK declarations were reported. Amounts and unit price are FLOAT64. | Data checks passed for this snapshot. Publish cents-based NUMERIC metrics in the proposed views. Add ongoing checks before any refresh. |
| Employee end-date convention | All 12 `Is_Current=1` rows have inclusive `End_Date=2015-06-29` in both the CSV and live table. A null-end convention test flags all 12, and the actual bounded history has zero overlap or out-of-period fact links. | Treat `Is_Current` as current within the snapshot. Decide explicitly how open-ended intervals will be represented before any incremental load. |
| Clustered fact tables | Two additional physical copies, clustered by `Employee_SK, Date_Key`. Full normalized fingerprints match their base facts. No partitions were reported. | Keep as performance comparison objects. Exclude them from production aggregation to avoid counting records twice. |
| Dashboard views | `v_employee_month` exists and reconciles. Dedicated daily sales, product performance, payment mix, date drill-across and ETL quality views were absent from the visible warehouse listing. `dashboard_mart` was absent from the accessible project dataset list. | Reuse source facts and the validated view. Add the proposed view layer only after retention and permission approval. |
| M5 daily and entity marts | No table in the visible warehouse has either grain or a corresponding schema. Hidden-dataset contents were inaccessible. | Keep notebook evidence separate and avoid claiming project-wide absence or POS-to-cluster lineage. |
| Scope and metadata | The visible POS fact schemas have no store identifier, no item-store entity key, and no raw transaction timestamp. CA_1 is established through reference parity and source replay. | Show the fixed store scope as provenance. Scope dashboard filters to dimensions the facts actually support. |
| Retention | All nine visible objects have a January 2, 2027 UTC expiration. | Resolve retention before relying on the warehouse for a persistent dashboard or assigning view refresh expectations. |

## Source replay and mining boundary

The two handoff archives agree on the shared substantive files. Their checksum manifests verified 25 and 28 members respectively. The inner CSV manifest verified all six members. The full bundle's three M5 CSV payloads matched the historical MD5 signatures. A direct local replay of the raw M5 sales and prices mapped `Dim_Product.Product_Name` to the selected original CA_1 item codes. All **18,000 of 18,000** product-day quantities matched the reference, including **1,875** zero-unit cells. The replay matched the weekly listed price for every reference sales line. This establishes the source basis for the **224,990 units** and **$470,911.46 listed-price estimate**. Receipts, cashier assignments and payment methods remain reconstructed or simulated.

The executed Assignment 6/7 notebooks describe a different window and grain. Assignment 6 produced 11,128,850 item-store-day rows from May 24, 2015 through May 22, 2016. Assignment 7 produced 30,490 item-store entities. Holdout silhouette was 0.280713. Both notebooks' executed outputs were inspected from the supplied archive. No direct lineage connects those clusters with the live POS facts.

## Comparison fingerprints

| Object | Normalized row-multiset SHA-256 |
|---|---|
| `Dim_Date` | `f4cf71655fa6e6f1bd7fe1758d1d6fc947c25792916845421b60e5b5cfcb394d` |
| `Dim_Employee` | `1fa32b24e2e86d660e72986e9397824b949a9e0ea4d500242db1bee4c6b72636` |
| `Dim_Payment_Method` | `4d2ced5c390ce93f3fe08a9b05c9b5e8bde8fe44ed91bd63d586cac0b5fc66a7` |
| `Dim_Product` | `651021c287d60623260cf96a5352097c02e4c5d5749a7067fd5a5a7cfab89790` |
| `Fact_Payment` | `00e9b525393a719139dee89dabfdb500f6ee394ed996eb89f6013f3a48960e5e` |
| `Fact_Payment_clustered` | `00e9b525393a719139dee89dabfdb500f6ee394ed996eb89f6013f3a48960e5e` |
| `Fact_Sales` | `60c2382b1b548c37cc3673ea0ae1da11ba1af5dfd21d8d15389b89b4a9c2b7bf` |
| `Fact_Sales_clustered` | `60c2382b1b548c37cc3673ea0ae1da11ba1af5dfd21d8d15389b89b4a9c2b7bf` |

The private [GitHub repository](https://github.com/M-Mishyu/cocobananapudding) was readable at main commit `1f3d5d6d151d83f2ea9a8691285fab58fc9e0457` dated November 29, 2026 Manila time. The tracked tree contains source and corrected mining notebooks plus run and verification scripts. The tree did not contain the executed outputs, the warehouse import, dashboard SQL, or a Looker Studio link. The README describes the original starter package. Use the handoff execution outputs and live inventory for the current evidence.

Historical references include the Master SOT v2.3, the inner CSV archive and manifest, the executed Assignment 6/7 notebooks, and the Batch 3 analytical quality audit and SQL. The [live inventory](BIGQUERY_LIVE_INVENTORY.md) records job IDs and access limits.
