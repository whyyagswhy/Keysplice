"""Recompute the five ranked A/B ratios from local measurements, without network access."""
import csv
import math
from pathlib import Path
from statistics import median

# PR, experiment, operation, clock, displayed units per clock unit
MEASURES = (
    (1, "source-median", "holds-sweep", "elapsed-ms", 1),
    (2, "edit-archive", "sparse-square-large", "thread-us", 1),
    (3, "take-assembly", "holds", "elapsed-ms", 1),
    (4, "ruler-getter", "128-hits", "thread-ns", 0.001),
    (5, "decoder", "sparse-square", "elapsed-ms", 1),
)


def read_rows():
    with Path(__file__).with_name("samples.csv").open(newline="", encoding="utf-8") as file:
        reader = csv.reader(file)
        fields = next(reader)
        if fields != ["experiment", "operation", "unit", "revision", "run",
                      "trial_1", "trial_2", "trial_3"]:
            raise ValueError("Unexpected columns")
        records = {}
        for experiment, operation, unit, revision, run, *values in reader:
            key = (experiment, operation, unit, run)
            data = tuple(float(value) for value in values if value)
            if len(values) != 3 or not data or any(v < 0 or not math.isfinite(v) for v in data):
                raise ValueError(f"Invalid data for {key}")
            if key in records or not run.startswith("A" if revision == "06d0f2a" else "B"):
                raise ValueError(f"Duplicate or mislabeled trial {key}")
            records[key] = data
    for (experiment, operation, unit, run), values in records.items():
        other = ("B" if run.startswith("A") else "A") + run[1:]
        opposite = records.get((experiment, operation, unit, other))
        if not opposite or len(values) != len(opposite):
            raise ValueError(f"Unpaired trial {experiment} {operation} {unit} {run}")
    return records


def ranked(records):
    results = []
    for pr, name, case, unit, factor in MEASURES:
        a, b = (median(value for (experiment, operation, clock, run), series in records.items()
                       if (experiment, operation, clock) == (name, case, unit) and run[0] == side
                       for value in series) * factor for side in "AB")
        displayed = unit if factor == 1 else "thread-us"
        results.append((a / b, pr, case, displayed, a, b))
    return sorted(results, reverse=True)


def verify_result_table(results):
    report = Path(__file__).resolve().parents[2] / "10WH.md"
    table = report.read_text(encoding="utf-8").split("## Running rank", 1)[1].split("## ", 1)[0]
    entries = [line for line in table.splitlines() if line.startswith("| ") and "](https://" in line]
    if len(entries) != len(results):
        raise ValueError("Missing or extra ranked PRs")
    ratings = []
    for n, ((ratio, pr, _, clock, before, after), line) in enumerate(zip(results, entries), 1):
        position, link, _, times, gain, size, risk = (s.strip() for s in line.strip("|").split("|"))
        label = f"[#{pr}](https://github.com/whyyagswhy/Keysplice/pull/{pr})"
        expected = "High" if ratio >= 10 else "Medium" if ratio >= 2 else "Low"
        if position != str(n) or link != label or expected != size or risk not in {"Low", "Medium", "High"}:
            raise ValueError(f"Stale ranking or missing risk for #{pr}")
        if gain != (f"{ratio:.0f}×" if ratio >= 100 else f"{ratio:.2f}×"):
            raise ValueError(f"Unexpected speedup for #{pr}")
        original, revised = times.split(" → ")
        for published, value in [(original, before), (revised, after)]:
            number, unit = published.split()
            places = len(number.partition(".")[2])
            correct_unit = "µs" if clock == "thread-us" else "ms"
            if number != f"{value:,.{places}f}" or unit != correct_unit:
                raise ValueError(f"Unexpected {published} for #{pr}")
        ratings.append((size, risk))
    return ratings


if __name__ == "__main__":
    data = read_rows()
    print(f"{len(data):,} rows with matched A and B measurements")
    results = ranked(data)
    ratings = verify_result_table(results)
    for index, ((ratio, pr, case, unit, before, after), (size, risk)) in enumerate(zip(results, ratings), 1):
        print(f"{index}. #{pr}  {case:20} {unit:12} {before:10.4f} → {after:9.4f}  "
              f"{ratio:7.2f}× {size} win, {risk} risk")
