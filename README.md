# IT3107 Walmart M5 | Codex execution bundle

This package has the **authentic M5 source files**, the **two unmodified, user-provided assignment notebooks**, and the Assignment 7 workflow brief. It contains everything needed to start a local, reproducible Assignment 6 -> Assignment 7 integration. The **cleaned Assignment 6 daily table has not yet been created** in this package: Codex should generate it through actual Assignment 6 processing.


## Walmart Sales & Demand Analytics dashboard

The existing private Google Data Studio report reads five Google Sheets tabs. Each tab holds a verified export from a US BigQuery view in `walmart-513512.dashboard_mart`. The BigQuery views aggregate sales and simulated payment facts separately and reconcile them at the date grain. The report reads the versioned Sheets snapshot, so viewer access uses Google sharing and the dashboard can be viewed without a direct warehouse connection.

[Sales & Payment Analytics](https://datastudio.google.com/reporting/e561304e-f21d-4435-86c2-78bb66584a1f/page/RVnEG) · [Data Quality](https://datastudio.google.com/reporting/e561304e-f21d-4435-86c2-78bb66584a1f/page/p_xpt99j3t9d) · [Restricted workbook](https://docs.google.com/spreadsheets/d/1E_un8I7LdtVGKuJwc9IdDX-HqAbSTT7fZ7NPrOJysj0/edit)

Dataset v2 covers Store CA_1, 100 selected item series, and January 1–June 29, 2015. June is partial. Units are observed in M5. Sales dollars are estimates using weekly listed prices. Receipts are reconstructed, and payment events and amounts are simulated. Reconciliation validates internal consistency of these measures.

The validated dashboard shows **224,990 observed units**, **$470,911.46 estimated sales**, **72,633 reconstructed receipts**, and **72,633 simulated payment events**. All 180 dates reconcile and all 57 ETL checks passed.

To reproduce the dashboard, obtain the five restricted CSVs, verify them with `python scripts/verify_dashboard_exports.py <csv-directory>`, and follow the [build guide](docs/dashboard/DASHBOARD_BUILD_GUIDE.md) and [field mapping](docs/dashboard/DASHBOARD_FIELD_MAPPING.md). Authorized warehouse users can rerun the SELECT-only validation described in the guide. Deployment SQL is preserved separately from reproduction steps.

- [Reviewed mart SQL and validation scripts](sql/dashboard_mart/)
- [Refinement report and final regression results](docs/dashboard/DASHBOARD_REFINEMENT_REPORT.md)
- [Deployment and export evidence](docs/dashboard/evidence/)
- [Final Slide 8 screenshots](docs/dashboard/evidence/slide-08/)

The assignment bundle layout below describes the separately supplied M5 inputs. Dashboard exports and the raw M5 payloads are kept outside Git.

## Project layout

- `notebooks/cocobananapudding_walmart.ipynb` — original Assignment 6 notebook (preprocessing).
- `notebooks/Assignment7_Data_Mining_DWHM.ipynb` — original Assignment 7 notebook (segmentation).
- `data/raw/calendar.csv` — original M5 calendar.
- `data/raw/sales_train_evaluation.csv.zip` — original M5 evaluation sales, ZIP contains `sales_train_evaluation.csv`.
- `data/raw/sell_prices.csv.zip` — original M5 item/store/week shelf prices, ZIP contains `sell_prices.csv`.
- `assignment/Assignment7_Data_Mining_Workflow_5_Members.pdf` — detailed team roles, requirements, G1–G6 gates.
- `AGENTS.md` — instructions Codex can read when opening this folder.
- `CODEX_TASK.md` — copyable, detailed mission specification.
- `requirements.txt` — suggested local packages.
- `scripts/verify_inputs.py` — Python standard-library verifier; does not execute notebooks.
- `SHA256SUMS.txt` — SHA-256 checksums of original input files and the two notebooks.

## Use with Codex (desktop/CLI/IDE)

1. **Extract this ZIP to a folder** and open that folder as your Codex project/workspace.
2. Ask Codex to read `AGENTS.md`, `CODEX_TASK.md`, and the provided notebooks.
3. Verify inputs first: `python scripts/verify_inputs.py`.
4. Use a virtual environment and install dependencies if needed:

   ```bash
   python -m venv .venv
   # Windows PowerShell: .venv\Scripts\Activate.ps1
   # macOS/Linux: source .venv/bin/activate
   python -m pip install -r requirements.txt
   ```

5. Let Codex **copy** the original notebooks to `work/` (create the folder), update their paths for local execution, and run them in sequence using a **fresh Python kernel**. The notebooks as provided still have Colab-specific `/content` paths and require integration work.
6. Store generated intermediate datasets, execution reports, and figures under `outputs/`. Keep `data/raw/` unchanged.
7. Inspect generated row counts, missing-data controls, clustering metrics, and evidence for gates G1–G6 **before considering the results verified**.

## Very important: input grain and provenance

The genuine M5 sales source is **one row per item-store series and one separate column per day** (`d_1` ... `d_1941`), not POS receipts. The prices source has one observation per `(store_id, item_id, wm_yr_wk)` and the calendar maps `d` to `date` and `wm_yr_wk`.

Assignment 6 constructs a **long, cleaned item-store-day table**. Assignment 7 requires that table as its input, then aggregates it to **one row per item-store entity (`id`)** and derives seven numeric behavioral features. Do not mistake the six previously reconstructed warehouse dimension/fact CSVs for the Assignment 6 cleaned output; those have a different grain and are intentionally not bundled here.

The notebooks currently contain synthetic data fallbacks, fixed example outputs, and partially Colab-specific assumptions. **Codex must remove or isolate these** and must never treat synthetic outputs as observed M5 results. If a source or variable is missing, fail with a clear error rather than fabricate data.

M5 `sell_price` is a **weekly listed price**; sales value computed as `units_sold * sell_price` is a **price-based estimate**, not verified transaction revenue. Missing price records may be meaningful; investigate them before filling or dropping. Zero units sold are legitimate observations and must not be treated as null.

## Dataset integrity

The original uncompressed M5 source contents have been checked against previously verified MD5 hashes:

| Original CSV | MD5 of uncompressed CSV |
| --- | --- |
| `calendar.csv` | `3ffeab2991b0c8e861d008b39ea4c95c` |
| `sales_train_evaluation.csv` | `b806dfc9f30a745102b708c09951f6aa` |
| `sell_prices.csv` | `08c591caa99e55daf3e0ccac913f7c85` |

Run `python scripts/verify_inputs.py` after extracting to verify the archive members, checksums, and notebook JSON. **No claim is made that either original notebook currently passes end-to-end execution.**
