"""Check the exported example against its text cues, without using the app's decoder or painter.

Optional. Requires Python 3, NumPy and a local FFmpeg install.
The only inputs are the two shipped examples and the app's copied text.
"""

from pathlib import Path
import json
import os
import re
import subprocess

os.environ["OPENBLAS_NUM_THREADS"] = "1"
os.environ["OMP_NUM_THREADS"] = "1"
import numpy as np


ROOT = Path(__file__).resolve().parents[1]
EXAMPLE = ROOT / "Documentation" / "Example"
SOURCE = ROOT / "Keysplice" / "Resources" / "Delivery.mp4"
TAKE = EXAMPLE / "Delivery-Take.mp4"


def inspect(url):
    result = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries",
         "stream=codec_type,width,height,avg_frame_rate,nb_frames", "-of", "json", url],
        capture_output=True, timeout=15, check=True
    )
    streams = json.loads(result.stdout)["streams"]
    assert len(streams) == 1 and streams[0]["codec_type"] == "video"
    return streams[0]


def frames(url, width, height, count):
    # Read in presentation order and sample every third row/column. Keep peak
    # working memory small even though full resolution RGB goes through the pipe.
    with subprocess.Popen(
        ["ffmpeg", "-nostdin", "-v", "error", "-threads", "1", "-filter_threads", "1",
         "-i", url, "-map", "0:v:0", "-fps_mode", "passthrough", "-pix_fmt", "rgb24",
         "-f", "rawvideo", "pipe:1"], stdout=subprocess.PIPE
    ) as decoder:
        try:
            for _ in range(count):
                raw = decoder.stdout.read(width * height * 3)
                picture = np.frombuffer(raw, dtype=np.uint8).reshape(height, width, 3)
                yield picture[::3, ::3].astype(np.int16)
            assert not decoder.stdout.read(1)
            assert decoder.wait(timeout=10) == 0
        finally:
            if decoder.poll() is None:
                decoder.terminate()


def main():
    sheet = (EXAMPLE / "Timing.txt").read_text()
    source, result = inspect(SOURCE), inspect(TAKE)
    for field in ("width", "height", "avg_frame_rate"):
        assert source[field] == result[field]
    width, height = result["width"], result["height"]
    rate, divisor = map(int, result["avg_frame_rate"].split("/"))
    assert divisor == 1 and f"at {rate} fps" in sheet
    length = int(result["nb_frames"])
    assert f"({length} frames)" in sheet
    assert f"{width} × {height} px" in sheet
    areas = {}
    for letter, x, y, w, h, first, stop in re.findall(
        r"([ASDF])  \((\d+), (\d+), (\d+), (\d+)\)\n  Source (\d+) ms to (\d+) ms", sheet
    ):
        x, y, w, h, first, stop = map(int, (x, y, w, h, first, stop))
        region = (slice((y + 2) // 3, (y + h + 2) // 3), slice((x + 2) // 3, (x + w + 2) // 3))
        areas[letter] = region, round(first * rate / 1000), round(stop * rate / 1000) - 1
    cues = re.findall(r"(?m)^ *(\d+) ms +([ASDF]) +([+-]?\d+) ms +(?:frame )?(\d+)$", sheet)
    assert len(areas) == 3 and len(cues) == 3 and [c[1] for c in cues] == list("DSA")
    originals = list(frames(SOURCE, width, height, int(source["nb_frames"])))
    # Compare each area's actual pixels directly with its scheduled source
    # picture, including all holds. No edited or synthetic movie is generated.
    covered = np.zeros(originals[0].shape[:2], dtype=bool)
    worst = {letter: 0.0 for letter in areas}
    for region, _, _ in areas.values():
        assert not covered[region].any()
        covered[region] = True
    worst_still = 0.0
    for index, actual in enumerate(frames(TAKE, width, height, length)):
        worst_still = max(worst_still, np.abs(actual - originals[0])[~covered].mean())
        for ms, letter, offset, cue in cues:
            region, first, last = areas[letter]
            cue = int(cue)
            assert round(cue * 1000 / rate) == int(ms)
            assert round((cue - first) * 1000 / rate) == int(offset)
            original = 0 if index < cue else min(first + index - cue, last)
            error = np.abs(actual[region] - originals[original][region]).mean()
            worst[letter] = max(worst[letter], float(error))
    print(f"Checked {length} frames at {width} × {height}, {rate} fps, no audio")
    print("Worst per-frame mean absolute RGB error on a 0 to 255 scale, sampled every third pixel per axis")
    for letter, value in [*worst.items(), ("Background", worst_still)]:
        print(f"{letter}  {value:.3f}")
        assert value < 6
    print("PASS")


if __name__ == "__main__":
    main()
