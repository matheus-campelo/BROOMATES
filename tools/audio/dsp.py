"""Mono 48 kHz building blocks for build_sfx.py. Standard library only, plus ffmpeg to decode."""
import array
import math
import random
import subprocess
from pathlib import Path

RATE = 48000
CC0 = Path(__file__).resolve().parent / "cc0"
TAU = math.tau


def frames(seconds):
    return max(1, int(seconds * RATE))


def at(value, t):
    return value(t) if callable(value) else value


def glide(start, end, seconds):
    """Exponential sweep from start to end over `seconds`, then held."""
    return lambda t: start * (end / start) ** min(t / seconds, 1.0)


def noise(seconds, seed):
    rng = random.Random(seed)
    return [rng.uniform(-1.0, 1.0) for _ in range(frames(seconds))]


def _blep(phase, step):
    if phase < step:
        x = phase / step
        return x + x - x * x - 1.0
    if phase > 1.0 - step:
        x = (phase - 1.0) / step
        return x * x + x + x + 1.0
    return 0.0


def osc(seconds, freq, shape="sine"):
    """`saw` and `square` are band limited (polyBLEP)."""
    out, phase = [], 0.0
    for i in range(frames(seconds)):
        step = at(freq, i / RATE) / RATE
        phase = (phase + step) % 1.0
        if shape == "saw":
            out.append(2.0 * phase - 1.0 - _blep(phase, step))
        elif shape == "square":
            value = 1.0 if phase < 0.5 else -1.0
            out.append(value + _blep(phase, step) - _blep((phase + 0.5) % 1.0, step))
        else:
            out.append(math.sin(TAU * phase))
    return out


def filtered(x, kind, freq, q=0.707):
    """RBJ biquad: lowpass, highpass or bandpass (0 dB peak). `freq` may move with time."""
    out = []
    x1 = x2 = y1 = y2 = 0.0
    b0 = b1 = b2 = a1 = a2 = 0.0
    for i, v in enumerate(x):
        if i % 32 == 0:
            w = TAU * min(at(freq, i / RATE), RATE * 0.45) / RATE
            alpha, cos = math.sin(w) / (2.0 * q), math.cos(w)
            a0 = 1.0 + alpha
            if kind == "lowpass":
                b = ((1.0 - cos) / 2.0, 1.0 - cos, (1.0 - cos) / 2.0)
            elif kind == "highpass":
                b = ((1.0 + cos) / 2.0, -1.0 - cos, (1.0 + cos) / 2.0)
            else:
                b = (alpha, 0.0, -alpha)
            b0, b1, b2 = b[0] / a0, b[1] / a0, b[2] / a0
            a1, a2 = -2.0 * cos / a0, (1.0 - alpha) / a0
        y = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, v, y1, y
        out.append(y)
    return out


def env(x, attack=0.003, decay=None, release=0.01, hold=0.0):
    """Linear attack, exponential decay (time constant `decay`) after `hold`, linear release."""
    n = len(x)
    out = []
    for i, v in enumerate(x):
        t = i / RATE
        level = min(1.0, t / attack) if attack > 0 else 1.0
        if decay is not None and t > attack + hold:
            level *= math.exp(-(t - attack - hold) / decay)
        level *= min(1.0, (n - i) / (release * RATE)) if release > 0 else 1.0
        out.append(v * level)
    return out


def shaped(x, curve):
    return [v * curve(i / RATE) for i, v in enumerate(x)]


def modes(seconds, partials, seed=1, strike=0.0):
    """A struck object: decaying partials (frequency, level, time constant)."""
    rng = random.Random(seed)
    out = [0.0] * frames(seconds)
    for freq, level, tau in partials:
        phase = rng.uniform(0.0, 0.3)
        for i in range(len(out)):
            t = i / RATE
            out[i] += level * math.exp(-t / tau) * math.sin(TAU * freq * t + phase)
    if strike:
        click = env(filtered(noise(0.012, seed), "highpass", 2000), 0.0005, 0.003)
        for i, v in enumerate(click):
            out[i] += strike * v
    return env(out, 0.001, None, 0.02)


def voice(seconds, pitch, formants, seed=1, breath=0.08, rough=0.0):
    """A throat: a saw with jitter through band-pass formants (frequency, q, level)."""
    rng = random.Random(seed)
    jitter = [0.0]
    for _ in range(int(seconds * 60) + 2):
        jitter.append(rng.uniform(-1.0, 1.0))
    source = osc(seconds, lambda t: at(pitch, t) * (1.0 + (0.012 + rough) * jitter[int(t * 60)]), "saw")
    air = noise(seconds, seed + 1)
    source = [s + breath * a for s, a in zip(source, air)]
    out = [0.0] * len(source)
    for freq, q, level in formants:
        for i, v in enumerate(filtered(source, "bandpass", freq, q)):
            out[i] += level * v
    return out


def sample(name, pitch=1.0, cutoff=None):
    """A CC0 recording from tools/audio/cc0, resampled by `pitch`, its leading silence cut."""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(CC0 / f"{name}.ogg"), "-f", "f32le",
            "-ac", "1", "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
    data = array.array("f")
    data.frombytes(raw)
    peak = max(map(abs, data))
    start = next(i for i, v in enumerate(data) if abs(v) > peak * 0.05)
    data = data[max(0, start - 48):]
    count = int((len(data) - 1) / pitch)
    out = []
    for i in range(count):
        position = i * pitch
        index = int(position)
        frac = position - index
        out.append(data[index] * (1.0 - frac) + data[index + 1] * frac)
    if cutoff:
        out = filtered(out, "lowpass", cutoff)
    return env(out, 0.0, None, 0.01)


def mix(seconds, *layers):
    """Layers of (signal, level[, start]). Each signal is first brought to a peak of 1."""
    out = [0.0] * frames(seconds)
    for signal, level, *start in layers:
        offset = int((start[0] if start else 0.0) * RATE)
        peak = max(map(abs, signal)) or 1.0
        gain = level / peak
        for i, v in enumerate(signal[:max(0, len(out) - offset)]):
            out[offset + i] += v * gain
    return out


def saturate(x, drive):
    peak = max(map(abs, x)) or 1.0
    return [math.tanh(drive * v / peak) for v in x]


def room(x, wet=0.2, size=1.0, tail=0.0):
    """A small Schroeder reverb, for the ring of bells and spells (the places add their own)."""
    dry = list(x) + [0.0] * frames(tail) if tail else list(x)
    total = [0.0] * len(dry)
    for delay, feedback in ((0.0297, 0.74), (0.0371, 0.72), (0.0411, 0.70), (0.0437, 0.68)):
        d = int(delay * size * RATE)
        line = [0.0] * len(dry)
        for i in range(len(dry)):
            line[i] = (dry[i - d] + feedback * line[i - d]) if i >= d else 0.0
        total = [a + b * 0.25 for a, b in zip(total, line)]
    for delay in (0.005, 0.0017):
        d = int(delay * RATE)
        out = [0.0] * len(total)
        for i in range(len(total)):
            out[i] = -0.7 * total[i] + ((total[i - d] + 0.7 * out[i - d]) if i >= d else 0.0)
        total = out
    return env([a + wet * b for a, b in zip(dry, total)], 0.0, None, 0.03)


def loop(x, fade=0.25):
    """Folds the last `fade` seconds over the start, so that the end meets the beginning."""
    n = frames(fade)
    body = x[:len(x) - n]
    for i in range(n):
        w = i / n
        body[i] = body[i] * math.sqrt(w) + x[len(body) + i] * math.sqrt(1.0 - w)
    return body
