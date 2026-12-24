#!/usr/bin/env python3
"""Measures run_voice.sh recordings: left channel is the mouth, right the ear.

Delay comes from cross-correlating 1 s windows, level from the speech parts, and
intelligibility from the share of the spoken words a speech recogniser finds.
Needs numpy, and faster-whisper for the words.
Usage: analyze_voice.py SPOKEN_TEXT_FILE RECORDING.wav...
"""
import json
import math
import pathlib
import re
import sys
import wave

import numpy as np

RATE = 48000
MAX_DELAY_S = 1.5
MIN_CORRELATION = 0.3


def read(path):
    with wave.open(str(path)) as f:
        assert (f.getframerate(), f.getnchannels(), f.getsampwidth()) == (RATE, 2, 2)
        data = np.frombuffer(f.readframes(f.getnframes()), dtype="<i2")
    return data.reshape(-1, 2).T.astype(np.float64) / 32768


def delays_ms(mouth, ear):
    found = []
    window, reach = RATE, int(MAX_DELAY_S * RATE)
    for start in range(0, len(mouth) - window - reach, RATE // 4):
        spoken = mouth[start:start + window]
        heard = ear[start:start + window + reach]
        if np.sqrt(np.mean(spoken**2)) < 0.02:
            continue
        size = 2 ** math.ceil(math.log2(len(heard) + window))
        products = np.fft.irfft(np.fft.rfft(heard, size) * np.conj(np.fft.rfft(spoken, size)), size)[:reach]
        energy = np.cumsum(np.concatenate([[0.0], heard**2]))
        norms = np.sqrt((energy[window:window + reach] - energy[:reach]) * np.sum(spoken**2)) + 1e-9
        match = products / norms
        best = int(np.argmax(match))
        if match[best] > MIN_CORRELATION:
            found.append(best * 1000 / RATE)
    return found


def level_db(signal):
    frames = signal[: len(signal) // 960 * 960].reshape(-1, 960)
    rms = np.sqrt(np.mean(frames**2, axis=1))
    loud = rms[rms > 0.1 * rms.max()] if rms.max() > 1e-4 else rms
    return 20 * math.log10(max(float(np.sqrt(np.mean(loud**2))), 1e-6))


def words(text):
    return re.findall(r"\w+", text.lower())


def heard_words(model, ear):
    segments, _ = model.transcribe(ear[::3].astype(np.float32), language="pt", vad_filter=True)
    return " ".join(s.text.strip() for s in segments)


def main():
    from faster_whisper import WhisperModel
    model = WhisperModel("small", device="cpu", compute_type="int8")
    spoken = words(pathlib.Path(sys.argv[1]).read_text())
    report = []
    for path in map(pathlib.Path, sys.argv[2:]):
        mouth, ear = read(path)
        delays = delays_ms(mouth, ear)
        text = heard_words(model, ear)
        left = words(text)
        hits = sum(1 for w in spoken if w in left and not left.remove(w))
        report.append({
            "run": path.stem, "windows": len(delays),
            "delay_p50_ms": round(float(np.median(delays))) if delays else None,
            "delay_max_ms": round(max(delays)) if delays else None,
            "level_db": round(level_db(ear), 1),
            "words_pct": round(100 * hits / len(spoken)), "heard": text})
    print(json.dumps(report, indent=1, ensure_ascii=False))


if __name__ == "__main__":
    main()
