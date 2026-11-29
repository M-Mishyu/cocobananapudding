#!/usr/bin/env python3
"""Verify original input files, M5 CSV signatures and supplied notebook JSON. No third-party dependencies."""
from pathlib import Path
from zipfile import ZipFile
import csv
import hashlib
import json
import sys

ROOT = Path(__file__).resolve().parents[1]
EXPECTED_MD5 = {
    "calendar.csv": "3ffeab2991b0c8e861d008b39ea4c95c",
    "sales_train_evaluation.csv": "b806dfc9f30a745102b708c09951f6aa",
    "sell_prices.csv": "08c591caa99e55daf3e0ccac913f7c85",
}
EXPECTED_COLUMNS = {
    "calendar.csv": ["date", "wm_yr_wk", "weekday", "wday", "month", "year", "d"],
    "sales_train_evaluation.csv": ["id", "item_id", "dept_id", "cat_id", "store_id", "state_id", "d_1"],
    "sell_prices.csv": ["store_id", "item_id", "wm_yr_wk", "sell_price"],
}


def digest_stream(stream, header=False):
    md5 = hashlib.md5()
    first_line = b""
    while True:
        block = stream.read(1024 * 1024)
        if not block:
            break
        if header and not first_line:
            first_line = block.split(b"\n", 1)[0].strip()
        md5.update(block)
    return md5.hexdigest(), first_line.decode("utf-8-sig")


def verify_sources():
    for name in EXPECTED_MD5:
        outer = ROOT / "data" / "raw" / (name if name == "calendar.csv" else name + ".zip")
        if not outer.is_file():
            raise FileNotFoundError(f"Missing source: {outer}")
        if outer.suffix == ".zip":
            with ZipFile(outer) as z:
                if name not in z.namelist():
                    raise ValueError(f"Expected ZIP member {name} not found in {outer}")
                with z.open(name) as stream:
                    got, line = digest_stream(stream, header=True)
        else:
            with outer.open("rb") as stream:
                got, line = digest_stream(stream, header=True)
        if got != EXPECTED_MD5[name]:
            raise ValueError(f"Source MD5 mismatch for {name}: {got}")
        actual_cols = next(csv.reader([line]))
        missing = set(EXPECTED_COLUMNS[name]) - set(actual_cols)
        if missing:
            raise ValueError(f"Missing original columns in {name}: {sorted(missing)}")
        print(f"OK original M5: {name} | MD5 {got} | columns={len(actual_cols)}")


def verify_notebooks():
    for filename in ["cocobananapudding_walmart.ipynb", "Assignment7_Data_Mining_DWHM.ipynb"]:
        p = ROOT / "notebooks" / filename
        notebook = json.loads(p.read_text(encoding="utf-8"))
        if notebook.get("nbformat") != 4 or "cells" not in notebook:
            raise ValueError(f"Invalid notebook format: {p}")
        code_cells = [c for c in notebook["cells"] if c["cell_type"] == "code"]
        print(f"OK notebook JSON: {filename} | cells={len(notebook['cells'])} | code={len(code_cells)}")


def verify_sha256():
    for line in (ROOT / "SHA256SUMS.txt").read_text(encoding="utf-8").splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        expected, relpath = line.split("  ", 1)
        p = ROOT / relpath
        h = hashlib.sha256()
        with p.open("rb") as stream:
            for chunk in iter(lambda: stream.read(1024 * 1024), b""):
                h.update(chunk)
        if h.hexdigest() != expected:
            raise ValueError(f"SHA256 mismatch: {relpath}")
    print("OK source and notebook SHA-256 manifest")


if __name__ == "__main__":
    try:
        verify_sha256()
        verify_sources()
        verify_notebooks()
        print("PASS: Input bundle intact. Notebook execution has NOT been tested by this script.")
    except Exception as exc:
        print(f"FAIL: {type(exc).__name__}: {exc}", file=sys.stderr)
        sys.exit(1)
