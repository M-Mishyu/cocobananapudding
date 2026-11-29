# Mission for Codex — reproduce Assignments 6 and 7 using *authentic* M5 data

Please operate inside this extracted folder and read `AGENTS.md`, `README.md`, and `assignment/Assignment7_Data_Mining_Workflow_5_Members.pdf` first.

## Scope

1. Inspect both untouched notebooks (`notebooks/*.ipynb`) and all original input schemas in `data/raw/`; confirm the SHA-256 and source ZIP integrity with `python scripts/verify_inputs.py`.
2. Identify cells that require Colab-only paths, upload prompts, interactive Drive mounts, missing dependencies, synthetic stand-ins, ungrounded fixed labels/personas, or outputs manually declared as PASS.
3. Create corrected copies under `work/` while preserving originals. Make the notebook execution runnable locally **and** portable to Colab using a configurable project data path.
4. Execute Assignment 6 on the real M5 data. Preserve the team's intended five stages (preparation/profiling, cleaning, outlier handling, scaling/encoding, assembly). Produce an actual cleaned, unscaled item-store-day output to `outputs/assignment6/cleaned_daily_sales.parquet` (or CSV if Parquet unavailable). Its columns must support Assignment 7: `id`, `d` and/or `date`, `units_sold`, `sell_price`, available event and weekday fields, and `sales_amount` or explicit estimated alternative. Report any retained missing fields and never impute without documenting the rationale.
5. In Assignment 7, **load the actual Assignment 6 output**. No synthetic fake rows. Build `mart` (one row per item-store series) and `feature_cols`, validate unique entity keys, zero missing values and finite numerical features, document count, numeric profiles, skewness and histograms. Flag meaningless constant features. Do not misrepresent source prices as transaction revenue. Preserve reproducible ratios and denominator conventions.
6. Finish the leak-free ColumnTransformer / Hopkins clustering tendency stage (G2/G3), K-Means SSE and silhouette K=2..8 with justified final K (G5), compare at least two algorithm families on a consistently sampled population (G4), and derive data-supported personas and charts and a documented checklist (G6).
7. Run both corrected notebooks top-to-bottom in fresh kernels (for instance with nbclient/nbconvert) and save executed copies and logs in `outputs/`. Assess RAM/runtime needs; if resource constraints prevent full execution, report this explicitly rather than claim success.

## Non-negotiable acceptance checks

- All input data is authentic M5; no stand-in sales, cluster labels, personas, hard-coded metrics, or fake PASS output.
- Input and output grains and period are reported (the original Assignment 6 currently uses the last 365 M5 day columns; do not silently substitute a different window).
- No train/holdout leakage in learned data transformations; document and test the split.
- Assignment 7's G1 prints number of entities, list of features, unique IDs and null/missing counts, plus skew tables/figures; G2–G6 report genuine computed outcomes, even if targets are missed.
- The original notebooks and data files remain unchanged. Summarize all code edits in an execution report, with final paths, dependency versions, and unresolved risks.

## First reply

Briefly present your input inventory and intended execution plan, including estimated memory pressure, then begin the audit and implementation. Do not say the notebooks passed before you've run them.
