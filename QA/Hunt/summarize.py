"""Check the ABBA window runs before reporting the median of each timed series."""
import re
import sys
from collections import defaultdict
from pathlib import Path
from statistics import median


def parse(path):
    lines = path.read_text().splitlines()
    if "PASS" not in lines:
        raise ValueError(f"{path.name} did not complete")
    metrics = defaultdict(list)
    fingerprints = {}
    for line in lines:
        fields = line.split()
        if len(fields) < 2:
            continue
        kind, sample = fields[:2]

        def value(name):
            return float(fields[fields.index(name) + 1])

        if kind == "HANDLER":
            # A trial of 150 edits or 96 playback commands. Keep checksums per trial.
            case = re.sub(r"[0-2]$", "", sample)
            metrics[case + ".thread-us"].append(value("avgCPU"))
            fingerprints[sample] = fields[-1]
        elif kind == "LOADED":
            metrics[sample + ".load-ms"].append(value("wallMS"))
            metrics[sample + ".load-cpu-ms"].append(value("cpuMS"))
        elif kind == "PLAY":
            metrics[sample + ".source-cpu-ms"].append(value("cpuMS"))
            metrics[sample + ".source-ms"].append(value("elapsedMS"))
            metrics[sample + ".drawn"].append(value("indices"))
            metrics[sample + ".ticks"].append(value("ticks"))
            fingerprints[sample + ".expected"] = value("of")
        elif kind == "UTIL":
            metrics[sample + ".one-core-%"].append(value("core%"))
        elif kind == "MEMORY":
            metrics[sample + ".footprint-MiB"].append(value("MiB"))
    if not metrics:
        raise ValueError(f"No timings in {path.name}")
    return metrics, fingerprints


def compare(paths):
    groups = [defaultdict(list), defaultdict(list)]
    reference = None
    for group, path in paths:
        values, fingerprints = parse(path)
        signature = ({k: len(v) for k, v in values.items()}, fingerprints)
        if reference is None:
            reference = signature
        elif signature != reference:
            raise ValueError(f"Different trials or checksums in {path.name}")
        for key, measurements in values.items():
            groups[group][key].extend(measurements)
    print(f"{'Operation':40s} {'n/arm':>5s} {'A':>11s} {'B':>11s} {'A/B':>9s}")
    for key in sorted(groups[0]):
        a, b = (group[key] for group in groups)
        left, right = median(a), median(b)
        ratio = f"{left/right:.2f}" if right else "-"
        print(f"{key:40s} {len(a):5d} {left:11.3f} {right:11.3f} {ratio:>9s}")


if __name__ == "__main__":
    directory = Path(sys.argv[1])
    compare((ord(tag[0]) - ord("A"), directory / (tag + ".log")) for tag in ["A1", "B1", "B2", "A2"])
