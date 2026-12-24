#!/usr/bin/env python3
"""Turns broom_spike logs into the numbers CONTRACTS section 7 records.

A client's correction in one frame is how far the broom moved beyond what the
host's own velocity explains at that point of the path. A perfect replay is 0.
"""
import bisect
import json
import math
import pathlib
import sys


def rows(path):
    return [[float(x) for x in line.split(",")] for line in path.read_text().split()]


def percentile(values, q):
    ordered = sorted(values)
    return ordered[min(len(ordered) - 1, math.ceil(q * len(ordered)) - 1)]


def analyze(folder):
    host = rows(folder / "host.csv")
    origin, end = host[0][1:4], host[-1][1:4]
    length = math.dist(origin, end)
    axis = [(b - a) / length for a, b in zip(origin, end)]
    along = lambda p: sum((c - o) * a for c, o, a in zip(p, origin, axis))
    path = [along(r[1:4]) for r in host]
    result = {"run": folder.name, "path_m": round(length, 1),
              "top_speed": round(max(math.hypot(*r[4:7]) for r in host), 2)}
    corrections, lags, freezes, gaps, locked, frames, rtts, up, down = ([] for _ in range(9))
    for n in (1, 2, 3):
        client = rows(folder / f"client{n}.csv")
        frozen = 0.0
        for before, now in zip(client, client[1:]):
            s = along(before[1:4])
            if not path[0] + 0.05 < s < path[-1] - 0.05:
                continue
            i = bisect.bisect_left(path, s)
            step = now[0] - before[0]
            expected = [v * step for v in host[i][4:7]]
            moved = [b - a for a, b in zip(before[1:4], now[1:4])]
            corrections.append(math.dist(moved, expected))
            lags.append((before[0] - host[i][0]) * 1000)
            frozen = frozen + step if math.hypot(*moved) < 0.1 * math.hypot(*expected) else 0.0
            freezes.append(frozen * 1000)
            frames.append(step * 1000)
            gaps.append(before[4])
            locked.append(before[5])
        stats = json.loads((folder / f"client{n}.csv.json").read_text())
        rtts += stats["rtts_ms"]
        up.append(100 * (1 - stats["host_saw"] / stats["sent"]))
        down.append(100 * (1 - len(stats["rtts_ms"]) / stats["host_saw"]))
    result |= {
        "correction_max_m": round(max(corrections), 3),
        "correction_p99_m": round(percentile(corrections, 0.99), 3),
        "longest_freeze_ms": round(max(freezes)),
        "display_lag_p50_ms": round(percentile(lags, 0.5)),
        "frame_max_ms": round(max(frames), 1),
        "seat_gap_child_max_m": round(max(gaps), 4),
        "seat_gap_physics_lock_max_m": round(max(locked), 3),
        "rtt_p50_ms": round(percentile(rtts, 0.5)), "rtt_p95_ms": round(percentile(rtts, 0.95)),
        "loss_up_pct": round(sum(up) / 3, 2), "loss_down_pct": round(sum(down) / 3, 2),
    }
    samples = [line.split() for line in (folder / "host_bytes.txt").read_text().splitlines()]
    window = [(float(t), int(p), int(b)) for t, _, p, _, b in samples if host[0][0] <= float(t) <= host[-1][0]]
    span = window[-1][0] - window[0][0]
    result["host_upload_kbit_s"] = round((window[-1][2] - window[0][2]) * 8 / span / 1000)
    result["host_packets_s"] = round((window[-1][1] - window[0][1]) / span)
    return result


if __name__ == "__main__":
    print(json.dumps([analyze(pathlib.Path(p)) for p in sys.argv[1:]], indent=1))
