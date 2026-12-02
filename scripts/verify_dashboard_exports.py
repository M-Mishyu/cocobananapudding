"""Verify the five Dataset v2 dashboard CSVs locally, without cloud credentials."""

import argparse
import csv
import hashlib
import json
from collections import Counter
from datetime import date
from decimal import Decimal
from pathlib import Path


MANIFEST = (
    Path(__file__).resolve().parents[1]
    / "docs/dashboard/evidence/EXPORT_PROVENANCE_AND_VALIDATION_MANIFEST.json"
)
WINDOW_START = date(2015, 1, 1)
WINDOW_END = date(2015, 6, 29)
WEEK_END = date(2015, 1, 7)
SALES_FIELDS = (
    "observed_units", "reconstructed_sales_lines", "reconstructed_receipts",
    "estimated_sales_usd",
)
PAYMENT_FIELDS = ("simulated_payment_events", "simulated_payment_usd")
RANKING = [
    ("FOODS_3_090", 8682), ("FOODS_3_586", 8021), ("FOODS_3_120", 7889),
    ("FOODS_3_252", 7117), ("FOODS_3_282", 6485),
]


def require(condition, message):
    if not condition:
        raise ValueError(message)


def typed(value, field_type):
    if field_type in ("INTEGER", "INT64"):
        return int(value)
    if field_type in ("NUMERIC", "FLOAT", "FLOAT64"):
        number = Decimal(value)
        require(number.is_finite(), "Expected a finite number")
        return number
    if field_type == "DATE":
        day = date.fromisoformat(value)
        require(value == day.isoformat(), f"Expected an ISO date, found {value}")
        require(WINDOW_START <= day <= WINDOW_END, f"Date outside the snapshot: {day}")
        return day
    if field_type in ("BOOLEAN", "BOOL"):
        require(value.lower() in ("true", "false"), f"Expected a Boolean, found {value}")
        return value.lower() == "true"
    require(field_type == "STRING" and bool(value), f"Unexpected type or empty {field_type}")
    return value


def load_view(directory, metadata, regenerated):
    path = directory / metadata["file"]
    actual_hash = hashlib.sha256(path.read_bytes()).hexdigest()
    if not regenerated:
        require(actual_hash == metadata["sha256"], f"{path.name}: SHA-256 mismatch")
    schema = {field["name"]: field["bigquery_type"] for field in metadata["schema"]}
    rows = []
    with path.open(encoding="utf-8-sig", newline="") as handle:
        reader = csv.DictReader(handle)
        require(reader.fieldnames == list(schema), f"{path.name}: headers differ from the manifest")
        for raw in reader:
            require(None not in raw and all(raw.values()), f"{path.name}:{reader.line_num}: incomplete row")
            try:
                rows.append({field: typed(raw[field], kind) for field, kind in schema.items()})
            except (ValueError, ArithmeticError) as err:
                raise ValueError(f"{path.name}:{reader.line_num}: {err}") from err

    keys = {tuple(row[column] for column in metadata["unique_key_columns"]) for row in rows}
    require(len(keys) == len(rows) == metadata["required_rows"], f"{path.name}: row count or grain mismatch")
    return rows


def rollup(rows, key, field):
    amounts = Counter()
    for row in rows:
        amounts[row[key]] += row[field]
    return amounts


def validate(views, metadata):
    sales = views["v_sales_daily"]
    products = views["v_product_performance_daily"]
    payments = views["v_payment_method_mix_daily"]
    drill = views["v_date_drill_across"]
    quality = views["v_etl_quality"]

    for name, rows in views.items():
        for row in rows:
            if "sales_date" in row:
                require(int(row["sales_date"].strftime("%Y%m%d")) == row["date_key"],
                        f"{name}: date disagrees with date_key")
        for field, expected in metadata[name]["validated_totals"].items():
            if field in rows[0]:
                require(sum(row[field] for row in rows) == Decimal(expected),
                        f"{name}: unexpected total for {field}")

    for field in SALES_FIELDS:
        require(rollup(sales, "date_key", field) == rollup(drill, "date_key", field),
                f"Sales and drill-across disagree on {field}")
        if field != "reconstructed_receipts":
            require(rollup(sales, "date_key", field) == rollup(products, "date_key", field),
                    f"Sales and product rollup disagree on {field}")
    for field in PAYMENT_FIELDS:
        require(rollup(payments, "date_key", field) == rollup(drill, "date_key", field),
                f"Payments and drill-across disagree on {field}")

    require(all(row["difference_usd"] == 0 and row["estimated_sales_usd"] == row["simulated_payment_usd"]
                and row["reconstructed_receipts"] == row["simulated_payment_events"] for row in drill),
            "One or more reconciliation dates have a difference")
    require(all(row["passed"] and row["observed_count"] == row["expected_count"] for row in quality),
            "One or more quality checks failed")
    require(rollup(products, "product_name", "observed_units").most_common(5) == RANKING,
            "Full-period product ranking changed")

    week = [row for row in drill if row["sales_date"] <= WEEK_END]
    require(len(week) == 7, "Expected seven reconciliation dates in the test week")
    for field, expected in (("observed_units", 8609), ("estimated_sales_usd", Decimal("18724.34")),
                            ("reconstructed_receipts", 2773), ("simulated_payment_events", 2773)):
        require(sum(row[field] for row in week) == expected, f"January 1–7 total changed for {field}")
    week_payments = [row for row in payments if row["sales_date"] <= WEEK_END]
    by_method = rollup(week_payments, "payment_method", "simulated_payment_events")
    require(by_method == {"credit_card": 1185, "debit_card": 688, "cash": 631, "digital_wallet": 269},
            "January 1–7 payment distribution changed")
    share = Decimal(by_method["credit_card"]) / sum(by_method.values())
    print(f"Validated {len(drill)} reconciled dates, {len(quality)} passing checks, "
          f"and a January 1–7 credit-card share of {share:.2%}.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="Local directory containing the five CSV files")
    parser.add_argument("--regenerated", action="store_true",
                        help="Verify schema, grain, and baseline totals without matching historical CSV bytes")
    args = parser.parse_args()
    try:
        manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
        metadata = manifest["exports"]
        views = {name: load_view(args.directory, spec, args.regenerated) for name, spec in metadata.items()}
        validate(views, metadata)
    except (OSError, ValueError, KeyError) as err:
        parser.exit(1, f"Verification failed: {err}\n")


if __name__ == "__main__":
    main()
