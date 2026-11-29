"""Execute one corrected notebook in a fresh kernel and preserve its evidence."""
from importlib.metadata import version
import json
from pathlib import Path
import sys
from threading import Event, Thread
from time import perf_counter
import traceback

import nbformat
from nbclient import NotebookClient
import psutil

root = Path(__file__).resolve().parents[1]
number = sys.argv[1]
out = root / "outputs"
out.mkdir(exist_ok=True)
notebook = nbformat.read(root / "work" / f"Assignment{number}_verified.ipynb", as_version=4)
execution = out / f"Assignment{number}_executed.ipynb"
log = out / f"Assignment{number}_execution.log"
record = out / f"Assignment{number}_execution.json"
packages = ["numpy", "pandas", "scipy", "scikit-learn", "matplotlib", "pyarrow",
            "ipykernel", "nbformat", "nbclient", "nbconvert", "threadpoolctl", "psutil"]
versions = {package: version(package) for package in packages}
process = psutil.Process()
done = Event()
peak_rss = [0]

def monitor():
    while not done.is_set():
        sizes = []
        for child in process.children(recursive=True):
            try:
                sizes.append(child.memory_info().rss)
            except psutil.Error:
                continue
        peak_rss[0] = max(peak_rss[0], sum(sizes))
        done.wait(0.2)

watcher = Thread(target=monitor, daemon=True)
watcher.start()
start = perf_counter()
status = "failed"
with log.open("w", encoding="utf-8") as stream:
    def write(message):
        stream.write(message + "\n")
        stream.flush()

    def cell_done(cell, cell_index):
        write(f"\nCell {cell_index + 1} | execution count {cell.execution_count}")
        for output in cell.outputs:
            if output.output_type == "stream":
                write(output.text)
            elif output.output_type == "error":
                write("\n".join(output.traceback))
            elif "text/plain" in output.get("data", {}):
                write(output.data["text/plain"])

    write(sys.version)
    write(json.dumps(versions, indent=2))
    try:
        client = NotebookClient(notebook, timeout=1800, kernel_name="python3",
                                resources={"metadata": {"path": str(root)}},
                                on_cell_execute=lambda cell, cell_index: write(f"Starting cell {cell_index + 1}"))
        client.execute()
        status = "completed"
    except BaseException:
        write(traceback.format_exc())
        raise
    finally:
        done.set()
        watcher.join()
        for index, cell in enumerate(notebook.cells):
            if cell.cell_type == "code" and cell.execution_count is not None:
                cell_done(cell, index)
        nbformat.write(notebook, execution)
        receipt = {"status": status, "elapsed_seconds": round(perf_counter() - start, 2),
                   "peak_child_rss_mib": round(peak_rss[0] / 2**20, 1),
                   "python": sys.version, "dependencies": versions}
        write(json.dumps(receipt, indent=2))
        record.write_text(json.dumps(receipt, indent=2), encoding="utf-8")

