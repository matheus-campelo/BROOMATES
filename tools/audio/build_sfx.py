#!/usr/bin/env python3
"""Makes the game's sound files: assets/audio/sfx_<id>[_<take>].ogg.

    tools/audio/build_sfx.py              makes all of them
    tools/audio/build_sfx.py tumble jump  makes only these

Each file is levelled and then measured again from the OGG, by the rule of
docs/contracts/10-assets.md. Needs Python 3 and ffmpeg with libvorbis.
"""
import array
import math
import re
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import broom_sounds
import sounds
from dsp import RATE

OUT = Path(__file__).resolve().parents[2] / "assets" / "audio"
SOUNDS = {**sounds.SOUNDS, **broom_sounds.SOUNDS}
SHORT_SEC = 0.4
TARGET_LUFS = -16.0
TOLERANCE_LU = 0.5
SHORT_PEAK_DB = -3.0
CEILING_DB = -1.0


def amplitude(db):
    return 10.0 ** (db / 20.0)


def limit(x, ceiling):
    """Looks 2 ms ahead and recovers in 60 ms, so that no sample passes the ceiling."""
    ahead = int(0.002 * RATE)
    release = math.exp(-1.0 / (0.06 * RATE))
    need = [min(1.0, ceiling / abs(v)) if v else 1.0 for v in x]
    held = [min(need[i:i + ahead + 1]) for i in range(len(need))]
    gain, out = 1.0, []
    for i, v in enumerate(x):
        target = held[i]
        gain = target if target < gain else target + (gain - target) * release
        out.append(v * gain)
    return out


def measure(path):
    """Integrated loudness and true peak of a file, as ffmpeg's EBU R128 scanner reads them."""
    report = subprocess.run(["ffmpeg", "-nostats", "-i", str(path), "-af", "ebur128=peak=true",
            "-f", "null", "-"], capture_output=True, text=True)
    if report.returncode:
        raise SystemExit(f"{path.name}: ffmpeg {report.returncode}: {report.stderr[-1500:]}")
    report = report.stderr
    summary = report[report.rfind("Summary"):]
    loudness = float(re.search(r"I:\s+(-?[\d.]+)", summary).group(1))
    peak = float(re.search(r"Peak:\s+(-?[\d.]+|-inf)", summary).group(1))
    return loudness, peak


def encode(x, path):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1",
            "-i", "-", "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1",
            "-fflags", "+bitexact", "-flags:a", "+bitexact", str(path)],
            input=array.array("f", x).tobytes(), check=True)


def level(samples, path):
    """Writes the OGG and returns (seconds, loudness or None, true peak)."""
    seconds = len(samples) / RATE
    short = seconds < SHORT_SEC
    peak = max(map(abs, samples))
    gain_db = SHORT_PEAK_DB - 20.0 * math.log10(peak)
    ceiling_db = CEILING_DB - 1.0
    for _ in range(24):
        out = [v * amplitude(gain_db) for v in samples]
        if not short:
            out = limit(out, amplitude(ceiling_db))
        encode(out, path)
        loudness, true_peak = measure(path)
        over = true_peak - CEILING_DB
        off = (SHORT_PEAK_DB - true_peak) if short else (TARGET_LUFS - loudness)
        if over > 0.0:
            ceiling_db -= over + 0.1
        elif abs(off) <= (0.3 if short else TOLERANCE_LU):
            return seconds, None if short else loudness, true_peak
        gain_db += off
    raise SystemExit(f"{path.name}: cannot be levelled (loudness {loudness}, peak {true_peak})")


def build(name):
    make, takes, _ = SOUNDS[name]
    rows = []
    for take in range(takes):
        file = f"sfx_{name}.ogg" if takes == 1 else f"sfx_{name}_{take + 1}.ogg"
        rows.append((file, *level(make(take), OUT / file)))
    return rows


def main():
    names = sys.argv[1:] or list(SOUNDS)
    OUT.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(4) as pool:
        rows = [row for result in pool.map(build, names) for row in result]
    print("| file | seconds | LUFS integrated | true peak dBFS |\n| --- | --- | --- | --- |")
    for file, seconds, loudness, peak in sorted(rows):
        shown = "short" if loudness is None else f"{loudness:.1f}"
        print(f"| {file} | {seconds:.2f} | {shown} | {peak:.1f} |")


if __name__ == "__main__":
    main()
