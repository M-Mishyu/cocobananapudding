# Codex workspace guidelines — IT3107 Assignment 6 + 7

Read `CODEX_TASK.md` and `README.md` before editing. Work entirely from the input files included under `data/raw/` and `notebooks/`. Read the assignment brief under `assignment/` for G1–G6 evidence requirements.

- Preserve original notebooks: create `work/Assignment6_verified.ipynb` and `work/Assignment7_verified.ipynb` rather than overwriting `notebooks/` originals.
- Preserve raw files. Never silently invent transactions, product observations, features, cluster labels, personas, or metrics.
- Remove misleading synthetic stand-in/fallback branches in Assignment 7 and any hard-coded 'PASS' or sample result that is not computed from actual data. Raise clear failures on missing dependencies.
- Keep an auditable handoff: actual cleaned **daily** item-store records from Assignment 6 into the entity-level data mart of Assignment 7. Output `cleaned_daily_sales.csv` or Parquet (recommended for size) and document schema and SHA-256.
- Align all source paths to this extracted project and allow override by environment variables or one project config cell. Do not require Google Drive credentials for local runs; keep verified versions Colab-compatible.
- Avoid leakage: split before training transformations and fit learned preprocessing only on training data. Ensure no duplicate entity/day observations after stacking and no unexpected row losses.
- Entity for clustering is item-store series `id`; document 7 meaningful numeric behavior features and unit/price provenance. Weekend/event share definitions should measure sales behavior, not just calendar coverage; align the definitions with the team's approval.
- Compute gate metrics and plots from real data. Report failed targets honestly; no cherry-picking or silent removal of difficult observations.
- Keep memory bounded: original evaluation sales CSV uncompresses to ~122 MB; wide-to-long over 365 days gives roughly 11.1 million item/day records. Benchmark a small genuine slice only for diagnostics, not as final result, and label any subset clearly.
- Run from fresh kernel with complete logs. Record exact input/output paths, row counts, versions, skipped steps, errors, and every G1–G6 gate result. Use random_state=42 where randomness is needed.
- Do not publish or redistribute M5 source files outside the user's requested private bundle without checking their dataset terms.
