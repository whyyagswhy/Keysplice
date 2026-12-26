"""Check each group of window runs before reporting its median."""
import re
import subprocess
import sys
from collections import defaultdict
from pathlib import Path
from statistics import median


def parse(path, include_cpu):
    lines = path.read_text().splitlines()
    if "PASS" not in lines:
        raise ValueError(f"{path.name} did not complete")
    metrics = defaultdict(list)
    fingerprints = {}
    pending = None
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
            if include_cpu:
                metrics[case + ".thread-us"].append(value("avgCPU"))
            pending = case
            fingerprints[sample] = fields[-1]
        elif kind == "p" and pending:
            metrics[pending + ".elapsed-us"].append(value("mean"))
            pending = None
        elif kind == "IMAGE":
            fingerprints[sample] = tuple(fields[2:])
        elif kind == "LOADED":
            metrics[sample + ".load-ms"].append(value("wallMS"))
            if include_cpu:
                metrics[sample + ".load-cpu-ms"].append(value("cpuMS"))
        elif kind == "SCORE":
            metrics[sample + ".bar-builds"].append(value("calls"))
            fingerprints.setdefault(sample + ".frames", []).append(value("frames"))
            if include_cpu:
                metrics[sample + ".bars-thread-us"].append(value("threadUS"))
                metrics[sample + ".replay-cpu-ms"].append(value("cpuMS"))
        elif kind in ("PLAY", "REPLAY"):
            mode = "take" if kind == "REPLAY" else "source"
            if include_cpu:
                metrics[f"{sample}.{mode}-cpu-ms"].append(value("cpuMS"))
            metrics[f"{sample}.{mode}-ms"].append(value("elapsedMS"))
            metrics[sample + ".drawn"].append(value("indices"))
            metrics[sample + ".ticks"].append(value("ticks"))
            fingerprints[sample + ".expected"] = value("of")
        elif kind == "UTIL" and include_cpu:
            metrics[sample + ".one-core-%"].append(value("core%"))
        elif kind == "MEMORY":
            metrics[sample + ".footprint-MiB"].append(value("MiB"))
        elif kind == "HEAP":
            metrics[sample + ".heap-MiB"].append(value("MiB"))
    if not metrics:
        raise ValueError(f"No timings in {path.name}")
    return metrics, fingerprints


def compare(paths, include_cpu):
    groups = [defaultdict(list), defaultdict(list)]
    reference = None
    for group, path in paths:
        values, fingerprints = parse(path, include_cpu)
        signature = ({k: len(v) for k, v in values.items()}, fingerprints)
        if reference is None:
            reference = signature
        elif signature != reference:
            raise ValueError(f"The trials or checksums in {path.name} differ from the other runs.")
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
    labels = ["A1", "B1", "B2", "A2"]
    binary = directory / "A/Keysplice.app/Contents/MacOS/Keysplice"
    architecture = subprocess.check_output(["/usr/bin/file", "-b", str(binary)], text=True, timeout=10)
    # The measured Intel runs under translation reported inconsistent thread clocks.
    # Use elapsed timings only for that build, even when revisiting an old result.
    include_cpu = "arm64" in architecture
    if not include_cpu:
        print("Skipping CPU readings for this architecture. Compare elapsed times instead.")
    paths = [(ord(tag[0]) - ord("A"), directory / (tag + ".log")) for tag in labels]
    compare(paths, include_cpu)
    images = sorted((directory / "A1").glob("*.png"))
    if images:
        different = []
        for image in images:
            original = image.read_bytes()
            for label in labels[1:]:
                if (directory / label / image.name).read_bytes() != original:
                    different.append((label, image.name))
        if different:
            print("Check these PNG differences", different)
            sys.exit(1)
        print("Identical PNGs at", len(images), "checkpoints in all four runs")
