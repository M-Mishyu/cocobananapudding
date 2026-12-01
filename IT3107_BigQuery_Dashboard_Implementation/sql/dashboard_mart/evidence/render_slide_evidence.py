"""Render slide evidence from a successful dashboard validation receipt."""
import argparse
import csv
from decimal import Decimal
import json
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch
from matplotlib.ticker import StrMethodFormatter

NAVY = "#173146"
TEAL = "#18796e"
PALE = "#edf6f5"
LINE = "#d3e2e4"
MUTED = "#516875"


def slide(title, subtitle):
    fig = plt.figure(figsize=(13.333, 7.5), facecolor="white")
    fig.text(.06, .925, title, color=NAVY, fontsize=27, weight="bold")
    fig.text(.06, .872, subtitle, color=MUTED, fontsize=13)
    return fig


def card(fig, x, y, width, height, title, value, detail=None):
    fig.add_artist(FancyBboxPatch((x, y), width, height, boxstyle="round,pad=0.012,rounding_size=.012",
                                 transform=fig.transFigure, facecolor=PALE, edgecolor=LINE))
    fig.text(x + .014, y + height - .035, title, fontsize=12, color=MUTED)
    fig.text(x + .014, y + height - .09, value, fontsize=23, color=NAVY, weight="bold")
    if detail:
        fig.text(x + .014, y + .03, detail, fontsize=12, color=NAVY, linespacing=1.25)


def save(fig, path):
    fig.savefig(path, dpi=150, facecolor="white")
    plt.close(fig)


def save_csv(path, rows):
    with path.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


def count(value):
    return f"{int(value):,}"


def dollars(value):
    return "$" + f"{Decimal(value):,.2f}"


def reconciliation(evidence, path):
    data = evidence["summary"]
    fig = slide("Drill across at one row per date", "Dataset v2 · CA_1 · Jan 1–Jun 29, 2015 · Source-backed preview")
    card(fig, .085, .55, .36, .20, "Sales fact", count(data["reconstructed_sales_lines"]) + " lines",
         "Aggregate M5 units, reconstructed receipts\nand estimated sales value by date.")
    card(fig, .55, .55, .36, .20, "Payment fact", count(data["simulated_payment_events"]) + " events",
         "Aggregate simulated payment events\nand amounts by date.")
    ax = fig.add_axes((0, 0, 1, 1), frameon=False)
    ax.axis("off")
    for x in (.265, .73):
        ax.annotate("", xy=(.5, .40), xytext=(x, .53), xycoords="axes fraction",
                    arrowprops={"arrowstyle": "-|>", "color": TEAL, "lw": 1.8})
    card(fig, .27, .175, .45, .19, "Join only the date aggregates",
         count(data["days"]) + " dates",
         f'{count(data["mismatch_days"])} dates with a dollar difference · {dollars(data["estimated_sales_usd"])} on each side')
    fig.text(.06, .08, "The simulated payment amount comes from reconstructed lines. Agreement verifies reconciliation.",
             fontsize=11, color=MUTED)
    save(fig, path)


def warehouse(evidence, path):
    data = evidence["summary"]
    fig = slide("Warehouse performance", "Dataset v2 · CA_1 · 100 selected products · Jan 1–Jun 29, 2015")
    marks = [("M5 observed units", count(data["observed_units"])),
             ("Estimated sales value", dollars(data["estimated_sales_usd"])),
             ("Reconstructed receipts", count(data["reconstructed_receipts"]))]
    for i, (label, value) in enumerate(marks):
        card(fig, .073 + .299 * i, .665, .25, .126, label, value)
    ax = fig.add_axes((.105, .22, .79, .35))
    values = [int(month["observed_units"]) for month in evidence["monthly"]]
    bars = ax.bar(["Jan", "Feb", "Mar", "Apr", "May", "Jun 1–29"], values,
                  color=[TEAL] * 5 + ["#68a69f"], width=.62)
    ax.set_ylabel("Observed units", color=NAVY, labelpad=12)
    ax.set_ylim(0, max(values) * 1.24)
    ax.bar_label(bars, labels=[count(v) for v in values], padding=4, color=NAVY, fontsize=10)
    ax.yaxis.set_major_formatter(StrMethodFormatter("{x:,.0f}"))
    ax.grid(axis="y", color=LINE, linewidth=.8)
    ax.set_axisbelow(True)
    ax.spines[["top", "right", "left"]].set_visible(False)
    ax.spines["bottom"].set_color(LINE)
    ax.tick_params(axis="both", length=0, pad=6, colors=MUTED)
    fig.text(.06, .08, "Source  BigQuery walmart_dw · Value uses M5 weekly listed prices · Receipts are reconstructed",
             fontsize=11, color=MUTED)
    save(fig, path)


def demo_result(evidence, path):
    demo = evidence["demo"]
    fig = slide("One-week query output", "January 1–7, 2015 · Two fact aggregates joined at date grain")
    headers = ("Date", "M5 units", "Estimated sales", "Simulated\nevents", "Simulated\npayments", "Difference")
    rows = [[r["sales_date"], count(r["observed_units"]), dollars(r["estimated_sales_usd"]),
             count(r["simulated_payment_events"]), dollars(r["simulated_payment_usd"]), dollars(r["difference_usd"])]
            for r in demo]
    ax = fig.add_axes((.06, .19, .88, .61))
    ax.axis("off")
    table = ax.table(cellText=rows, colLabels=headers, cellLoc="center", bbox=(0, 0, 1, 1))
    table.auto_set_font_size(False)
    table.set_fontsize(12)
    for (row, _), cell in table.get_celld().items():
        cell.set_facecolor(NAVY if row == 0 else PALE if row % 2 == 0 else "white")
        cell.set_edgecolor(LINE)
        cell.set_text_props(color="white" if row == 0 else NAVY, weight="bold" if row == 0 else "normal")
    totals = [sum(Decimal(entry[field]) for entry in demo) for field in
              ("observed_units", "estimated_sales_usd", "simulated_payment_events")]
    fig.text(.06, .085, f"{count(totals[0])} units · {dollars(totals[1])} estimated sales · "
                        f"{count(totals[2])} simulated events", fontsize=12, color=MUTED)
    save(fig, path)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("receipt", type=Path)
    parser.add_argument("--output-dir", type=Path, required=True)
    args = parser.parse_args()
    receipt = json.loads(args.receipt.read_text(encoding="utf-8"))
    if receipt["failed"] or receipt["dry_run_only"]:
        raise ValueError("Slide evidence needs a successful executed validation receipt.")
    evidence = next(item["result"] for item in receipt["checks"] if item["name"] == "prototype_evidence")
    if len(evidence["demo"]) != 7 or len(evidence["monthly"]) != 6:
        raise ValueError("Unexpected snapshot or demo coverage.")
    out = args.output_dir
    out.mkdir(parents=True, exist_ok=True)
    save_csv(out / "slide_07_13_daily_reconciliation.csv", evidence["demo"])
    save_csv(out / "slide_08_monthly_units.csv", evidence["monthly"])
    reconciliation(evidence, out / "slide_07_drill_across.png")
    warehouse(evidence, out / "slide_08_warehouse_kpis.png")
    demo_result(evidence, out / "slide_13_demo_result.png")


if __name__ == "__main__":
    main()
