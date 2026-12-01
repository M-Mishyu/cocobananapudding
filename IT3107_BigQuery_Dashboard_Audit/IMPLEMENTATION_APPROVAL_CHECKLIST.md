# Implementation approval checklist

This checklist gates a separate implementation decision. The current phase gathered metadata and ran bounded SELECTs against existing warehouse objects.

- [ ] Confirm the team accepts Dataset v2 fingerprint parity as the dashboard source baseline and approves the use of reconstructed receipts, synthetic staff assignments and simulated tenders in course materials.
- [ ] Confirm who owns the BigQuery project and the BI asset. Identify the relevant dataset/view permissions, the viewer credential model, and who can reopen the report during the demo. Access to two hidden datasets was partial and is unnecessary for the proposed warehouse views unless the owner identifies further dependencies.
- [ ] Approve source and view retention explicitly. The current objects expire January 2, 2027 UTC. Confirm each object lifetime after implementation and avoid silently inheriting a 60-day default. Agree on export/evidence retention and data-use terms.
- [ ] Approve the US view dataset name or an approved US alternative. Approve the five view contracts, base fact selection, date window, cents rounding, employee SCD boundary conventions and provenance copy.
- [ ] Confirm projected refresh volume, budget, and an operator’s byte cap. Dry-run each query against final permissions. Keep benchmark clustered copies separate from dashboard selection. Assess partitioning only if measured workload justifies it.
- [ ] Require source-schema and fingerprint records, zero unexpected null or orphan keys, zero grain mismatches, equality of receipt-level cents, 72 employee-month groups for the baseline, and aggregate parity on dashboard cards.
- [ ] Validate positive and empty date ranges, filter isolation, payment-share denominator, partial-month disclosure, BI permissions, expected field formats and readiness of the backup demo recording.
- [ ] Agree on a rollback owner and documented prior BI connection. Keep the baseline tables and previously captured evidence available for the rollback.
- [ ] Approve any GitHub commit separately. Review proposed files for credentials, private details, policies on raw M5 material, and unapproved simulation outputs.
- [ ] Approve each intended BigQuery change before executing it. A future M5 load requires a separate grain, policy, provenance, cost and permissions review.
