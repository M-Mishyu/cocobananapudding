"""Run only SELECT-based dashboard checks, inline before deployment by default."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import re
import shutil
import subprocess

ROOT = Path(__file__).resolve().parent
PROJECT = "walmart-513512"
MART = f"{PROJECT}.dashboard_mart"
LOCATION = "US"
WAREHOUSE = f"{PROJECT}.walmart_dw"
QUALITY_FIXTURES = {
    "v_etl_quality_missing_matching_receipt": "Sale_ID IS DISTINCT FROM (SELECT sale_id FROM removed_receipt)",
    "v_etl_quality_empty_facts": "FALSE",
}
VIEW_PATTERN = re.compile(
    rf"CREATE VIEW {re.escape(chr(96) + MART)}\.(v_\w+){chr(96)}\s+"
    r"OPTIONS\(description = '[^']*'\) AS\s+(.*?);",
    flags=re.DOTALL,
)
TOKEN = re.compile(r"\{\{(v_\w+)\}\}")
DEPLOYED = re.compile(rf"{re.escape(chr(96) + MART)}\.(v_\w+){chr(96)}")
CAP_BYTES = 128 * 2**20
REQUIRED_VIEWS = {
    "v_sales_daily", "v_product_performance_daily", "v_payment_method_mix_daily",
    "v_date_drill_across", "v_etl_quality",
}


def render_query(path, bodies, deployed):
    def source(name):
        if name in QUALITY_FIXTURES:
            body = bodies["v_etl_quality"]
            for table in ("Fact_Sales", "Fact_Payment"):
                relation = f"{chr(96)}{WAREHOUSE}.{table}{chr(96)}"
                filtered = f"(SELECT * FROM {relation} WHERE {QUALITY_FIXTURES[name]})"
                body = body.replace(relation, filtered)
            return f"(\n{body}\n)"
        if name not in bodies:
            raise ValueError(f"Unknown candidate view {name}")
        if deployed:
            return f"{chr(96)}{MART}.{name}{chr(96)}"
        body = DEPLOYED.sub(lambda match: source(match[1]), bodies[name])
        return f"(\n{body}\n)"

    sql = TOKEN.sub(lambda match: source(match[1]), path.read_text(encoding="utf-8-sig"))
    scrubbed = re.sub(r"(?m)^\s*--[^\n]*$", "", sql).strip().removesuffix(";").strip()
    if "{" in scrubbed or ";" in scrubbed or not re.match(r"^(SELECT|WITH)\b", scrubbed):
        raise ValueError(f"Only a single resolved SELECT is allowed in {path.name}")
    if re.search(r"\b(CREATE|ALTER|DROP|INSERT|UPDATE|TRUNCATE|DELETE|MERGE|EXPORT|LOAD|CALL)\b",
                 scrubbed, re.IGNORECASE):
        raise ValueError(f"Found a non-SELECT operation in {path.name}")
    return scrubbed


def cli_environment():
    env = dict(os.environ)
    executable = shutil.which("bq") or shutil.which("bq.cmd")
    if not executable and env.get("LOCALAPPDATA"):
        candidate = (Path(env["LOCALAPPDATA"]) / "Google/Cloud SDK/google-cloud-sdk/bin/bq.cmd")
        if candidate.is_file():
            executable = str(candidate)
    if not executable:
        raise FileNotFoundError("The authenticated BigQuery CLI is required.")
    env["PATH"] = str(Path(executable).parent) + os.pathsep + env.get("PATH", "")
    env.setdefault("PYTHONWARNINGS", "ignore::Warning")
    return executable, env


def invoke(executable, env, sql, flags, job_id=None):
    command = [executable, f"--project_id={PROJECT}", f"--location={LOCATION}",
               "--format=prettyjson", "--quiet"]
    if job_id:
        command.append(f"--job_id={job_id}")
    command += ["query", "--use_legacy_sql=false", *flags]
    result = subprocess.run(command, input=sql, capture_output=True, text=True,
                            encoding="utf-8", env=env, timeout=120, check=False)
    if result.returncode != 0:
        raise RuntimeError(f"{job_id or 'Dry run'} returned {result.returncode}: "
                           f"{result.stdout.strip()} {result.stderr.strip()}")
    return json.loads(result.stdout)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--deployed", action="store_true", help="Read the existing deployed views for post-approval verification.")
    parser.add_argument("--dry-run-only", action="store_true")
    parser.add_argument("--output-dir", type=Path, required=True, help="New output directory for audit receipts.")
    args = parser.parse_args()
    if args.output_dir.exists():
        parser.error("Choose a new output directory to preserve existing evidence.")

    view_sql = (ROOT / "01_create_dashboard_mart.sql").read_text(encoding="utf-8-sig")
    bodies = dict(VIEW_PATTERN.findall(view_sql))
    if bodies.keys() != REQUIRED_VIEWS:
        raise ValueError("The five candidate view bodies could not be extracted.")
    executable, env = cli_environment()
    started = datetime.now(timezone.utc)
    prefix = started.strftime("it3107_dashboard_%Y%m%d_%H%M%S_%f")
    sql_paths = sorted((ROOT / "validation").glob("*.sql"))
    evidence_path = ROOT / "evidence" / "prototype_evidence.sql"
    jobs = [*sql_paths, evidence_path]

    def run(path):
        name = path.stem
        sql = render_query(path, bodies, args.deployed)
        dry = invoke(executable, env, sql, ["--dry_run"])
        meta = dry["statistics"]["query"]
        processed = int(meta["totalBytesProcessed"])
        if meta["statementType"] != "SELECT" or processed > CAP_BYTES:
            raise RuntimeError(f"{name}: expected SELECT within {CAP_BYTES} dry-run bytes")
        entry = {"name": name, "dry_run_bytes": processed}
        if args.dry_run_only:
            return entry
        job_id = f"{prefix}_{name}"
        rows = invoke(executable, env, sql, ["--use_cache=false",
                      f"--maximum_bytes_billed={CAP_BYTES}", "--max_rows=100"], job_id=job_id)
        if len(rows) != 1:
            raise RuntimeError(f"{name}: expected exactly one aggregate result row")
        return {**entry, "job_id": job_id, "result": rows[0]}

    results = []
    with ThreadPoolExecutor(max_workers=3) as executor:
        for path, task in zip(jobs, [executor.submit(run, item) for item in jobs]):
            try:
                results.append(task.result())
            except (RuntimeError, ValueError, subprocess.TimeoutExpired) as error:
                results.append({"name": path.stem, "error": str(error)})

    failed = []
    for entry in results:
        if "error" in entry:
            failed.append(entry["name"])
        if "result" in entry and entry["name"] != evidence_path.stem:
            row = entry["result"]
            entry["passed"] = (row["actual_rows"] == row["expected_rows"] and
                               all(int(row[key]) == 0 for key in
                                   ("unexpected_rows", "missing_rows", "duplicate_grain_groups")))
            if not entry["passed"]:
                failed.append(entry["name"])

    args.output_dir.mkdir(parents=True)
    for entry in results:
        state = "FAILED" if entry["name"] in failed else "checked"
        print(f"{state} {entry['name']}: {entry.get('dry_run_bytes', '?'):,} bytes"
              if isinstance(entry.get("dry_run_bytes"), int) else f"{state} {entry['name']}: {entry.get('error')}")
    record = {"project": PROJECT, "location": LOCATION, "run_utc": started.isoformat(),
              "mode": "deployed_selects" if args.deployed else "inlined_candidate_selects",
              "dry_run_only": args.dry_run_only, "bytes_billed_cap_per_select": CAP_BYTES,
              "failed": failed, "checks": results}
    (args.output_dir / "validation_receipt.json").write_text(
        json.dumps(record, indent=2) + "\n", encoding="utf-8")
    if failed:
        raise SystemExit("Validation failures: " + ", ".join(failed))


if __name__ == "__main__":
    main()
