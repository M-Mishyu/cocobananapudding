"""Capture or replay the real, read-only Slide 13 BigQuery terminal session."""
import argparse
from datetime import datetime, timezone
from decimal import Decimal
import hashlib
import json
from pathlib import Path
import subprocess
import time

from verify_dashboard import LOCATION, PROJECT, ROOT, cli_environment, invoke, render_query

QUERY = ROOT / "evidence" / "slide13_source_preview.sql"
CAP_BYTES = 64 * 2**20


def capture(destination):
    sql = render_query(QUERY, {}, False)
    executable, env = cli_environment()
    started = datetime.now(timezone.utc)
    job_id = started.strftime("it3107_slide13_%Y%m%d_%H%M%S_%f")
    destination.mkdir(parents=True)
    recording = destination / "slide_13_bigquery_execution.cast"
    with recording.open("x", encoding="utf-8", newline="\n") as stream:
        start = time.monotonic()

        def emit(text):
            print(text, flush=True)
            event = [round(time.monotonic() - start, 6), "o", text.replace("\n", "\r\n") + "\r\n"]
            stream.write(json.dumps(event, ensure_ascii=False) + "\n")
            stream.flush()

        stream.write(json.dumps({
            "version": 2, "width": 150, "height": 60, "timestamp": int(started.timestamp()),
            "title": "IT3107 Slide 13 | BigQuery SELECT execution",
        }) + "\n")
        emit("IT3107 Slide 13 | Dataset v2 | CA_1 | January 1-7, 2015")
        emit("Query input: evidence/slide13_source_preview.sql\n" + sql + ";")
        dry = invoke(executable, env, sql, ["--dry_run"])["statistics"]["query"]
        if dry["statementType"] != "SELECT" or int(dry["totalBytesProcessed"]) > CAP_BYTES:
            raise ValueError("The demo dry run must be a SELECT within the bytes cap.")
        emit(f"\nDry run: {int(dry['totalBytesProcessed']):,} bytes processed (estimate)")
        emit(f"Run: bq --project_id={PROJECT} --location={LOCATION} --format=prettyjson --quiet "
             f"--job_id={job_id}\n     query --use_legacy_sql=false --use_cache=false "
             f"--maximum_bytes_billed={CAP_BYTES} --max_rows=7 < query input shown above")
        rows = invoke(executable, env, sql, ["--use_cache=false", f"--maximum_bytes_billed={CAP_BYTES}",
                      "--max_rows=7"], job_id=job_id)
        emit(f"Verify job: bq --project_id={PROJECT} --location={LOCATION} --format=prettyjson show -j {job_id}")
        response = subprocess.run(
            [executable, f"--project_id={PROJECT}", f"--location={LOCATION}", "--format=prettyjson",
             "--quiet", "show", "-j", job_id], capture_output=True, text=True,
            encoding="utf-8", env=env, timeout=120, check=True,
        )
        job = json.loads(response.stdout)
        status = job["status"]
        metrics = job["statistics"]["query"]
        reference = job["jobReference"]
        if (status["state"] != "DONE" or "errorResult" in status or metrics["statementType"] != "SELECT"
                or metrics.get("cacheHit") is not False or reference["jobId"] != job_id
                or job["configuration"]["query"]["query"].strip() != sql.strip()):
            raise ValueError("BigQuery did not confirm a successful uncached run of the recorded SELECT.")
        dates = [f"2015-01-{day:02d}" for day in range(1, 8)]
        if [row["sales_date"] for row in rows] != dates:
            raise ValueError("Expected exactly the seven demo dates in the live query result.")
        emit(f"Job ID: {job_id}\nBigQuery job status: DONE (SUCCESS), SELECT, cache hit: false\n"
             f"Processed: {int(metrics['totalBytesProcessed']):,} bytes | Billed: "
             f"{int(metrics['totalBytesBilled']):,} bytes\nReturned rows: {len(rows)}")
        emit(f"{'Date':12} {'M5 units':>11} {'Estimated sales USD':>20} {'Simulated events':>18}"
             f" {'Simulated payments USD':>24} {'Difference USD':>16}")
        for row in rows:
            emit(f"{row['sales_date']:12} {int(row['observed_units']):11,}"
                 f" {Decimal(row['estimated_sales_usd']):20,.2f} {int(row['simulated_payment_events']):18,}"
                 f" {Decimal(row['simulated_payment_usd']):24,.2f} {Decimal(row['difference_usd']):16,.2f}")

    receipt = {
        "project": PROJECT, "location": LOCATION, "job_id": job_id,
        "capture_started_utc": started.isoformat(), "state": status["state"],
        "statement_type": metrics["statementType"], "cache_hit": metrics["cacheHit"],
        "bytes_processed": int(metrics["totalBytesProcessed"]), "bytes_billed": int(metrics["totalBytesBilled"]),
        "source_file": "evidence/slide13_source_preview.sql",
        "executed_query_sha256": hashlib.sha256(sql.encode("utf-8")).hexdigest(),
        "recording_sha256": hashlib.sha256(recording.read_bytes()).hexdigest(),
        "result_rows": rows,
    }
    (destination / "slide_13_bigquery_execution.json").write_text(
        json.dumps(receipt, indent=2) + "\n", encoding="utf-8",
    )


def replay(recording):
    with recording.open(encoding="utf-8") as stream:
        if json.loads(next(stream))["version"] != 2:
            raise ValueError("Expected an asciicast v2 recording.")
        previous = 0
        for line in stream:
            timestamp, event, text = json.loads(line)
            time.sleep(max(0, timestamp - previous))
            if event == "o":
                print(text.replace("\r\n", "\n"), end="", flush=True)
            previous = timestamp


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_mutually_exclusive_group(required=True)
    modes.add_argument("--output-dir", type=Path, help="New directory for a live capture.")
    modes.add_argument("--replay", type=Path, help="Replay a capture locally without contacting BigQuery.")
    args = parser.parse_args()
    if args.replay:
        replay(args.replay)
    else:
        capture(args.output_dir)
