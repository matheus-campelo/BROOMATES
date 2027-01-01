"""The sounds of the broom, its shield, winch, basket and bait: id -> takes."""
import math

from dsp import (TAU, env, filtered, glide, loop, mix, modes, noise, osc, sample, shaped, voice)
from sounds import hiss, thump


def board(take):
    return mix(0.55, (sample("creak1", 0.95), 0.9), (thump(0.2, 180, 100, 0.05), 0.6),
            (sample("wood_hit_02", 0.8), 0.6, 0.22), (sample("cloth4"), 0.3, 0.05))


def disembark(take):
    return mix(0.4, (sample("creak3", 0.9), 0.8), (sample("footstep06", 0.8), 0.8, 0.17),
            (sample("cloth4", 1.2), 0.3))


def seat_swap(take):
    return mix(0.34, (sample("clothBelt2", 1.6), 0.7),
            (env(filtered(noise(0.34, 80), "bandpass", glide(500, 2200, 0.3), 1.8), 0.08, 0.09), 0.7),
            (env(osc(0.3, glide(260, 700, 0.28)), 0.05, 0.1), 0.25))


def anchor(take):
    links = [(sample(f"metal_hit_0{1 + n}", 0.9), 0.5 - 0.1 * n, 0.13 + n * 0.13) for n in range(3)]
    return mix(0.7, (sample("metal_slam_01", 0.85), 0.9), (thump(0.3, 220, 65, 0.08), 0.8), *links)


def anchor_release(take):
    return mix(0.45, (sample("metalLatch", 0.9), 1.0), (sample("metal_hit_04", 1.2), 0.5, 0.11),
            (env(osc(0.3, glide(170, 340, 0.25)), 0.01, 0.09), 0.35, 0.08))


def shield_up(take):
    ring = [(env(osc(0.42 - n * 0.06, glide(note, note * 1.4, 0.2)), 0.02, 0.12), 0.6, n * 0.06)
            for n, note in enumerate((620, 828, 1105))]
    return mix(0.42, *ring, (hiss(0.4, 81, "highpass", 3000, attack=0.15, decay=0.08), 0.15))


def shield_hit(take):
    return mix(0.6, (sample("bfh1_glass_hit_02", 0.85), 0.8),
            (modes(0.6, [(1180, 1.0, 0.18), (1710, 0.6, 0.12), (2930, 0.35, 0.07)], 82), 0.8),
            (thump(0.15, 320, 140, 0.035), 0.4))


def winch_fire(take):
    ratchet = [(sample("metalClick", 1.3 + 0.04 * n), 0.5, n * 0.035) for n in range(9)]
    whistle = env(filtered(noise(0.42, 83), "bandpass", glide(700, 4200, 0.38), 6.0), 0.02, 0.2, 0.05)
    return mix(0.42, (sample("metal_spring_02", 1.1), 0.6), (whistle, 0.8), *ratchet)


def winch_catch(take):
    clang = sample("metal_hit_01", 0.9)
    return mix(0.5, (clang, 0.9), (sample("metalLatch"), 0.6), (clang, 1.0, 0.11),
            (modes(0.38, [(560, 1.0, 0.09), (1290, 0.5, 0.06)], 84), 0.4, 0.11))


def crane_lock(take):
    notes = [(modes(0.5, [(note, 1.0, 0.18), (note * 2.0, 0.3, 0.1)], 85 + n), 0.8, n * 0.1)
            for n, note in enumerate((294, 441, 588))]
    return mix(0.7, *notes, (sample("metalLatch", 0.7), 0.5))


def arcane_horn(take):
    wobble = lambda t: 1.0 + 0.012 * math.sin(TAU * 7.5 * t)
    voices = [a + b for a, b in zip(osc(1.15, lambda t: glide(196, 165, 1.0)(t) * wobble(t), "saw"),
            osc(1.15, lambda t: glide(247, 208, 1.0)(t) * wobble(t), "saw"))]
    brass = filtered(voices, "lowpass", lambda t: 500 + 1900 * min(t / 0.18, 1.0), 1.4)
    return env(brass, 0.06, None, 0.25)


def cargo_lost(take):
    return mix(0.85, (sample("wood_falling_02", 1.15), 0.9), (sample("wood_hit_03", 1.1), 0.9, 0.17),
            (sample("wood_falling_04", 1.25), 0.8, 0.34), (thump(0.2, 320, 140, 0.04), 0.4),
            (sample("bfh1_wood_falling_02", 1.1), 0.5, 0.45))


def squawk(take):
    def cry(seconds, start, end, seed):
        bend = lambda t: glide(start, end, seconds * 0.6)(t) * (1.0 + 0.12 * math.sin(TAU * 26 * t))
        return env(voice(seconds, bend, [(1100, 5, 1.0), (1900, 7, 0.8), (3100, 9, 0.4)], seed, 0.15, 0.03), 0.012, None, 0.05)
    return mix(0.46, (cry(0.17, 520, 760, 39), 0.8), (cry(0.32, 620, 980, 40), 1.0, 0.13))


def turbo_loop(take):
    gusting = lambda t: 0.8 + 0.2 * math.sin(TAU * 1.25 * t)
    wind = filtered(noise(1.85, 86), "bandpass", lambda t: 650 + 220 * math.sin(TAU * 1.25 * t), 0.9)
    hum = [a + 0.4 * b for a, b in zip(osc(1.85, 90), osc(1.85, 180))]
    return loop(mix(1.85, (shaped(wind, gusting), 1.0), (filtered(noise(1.85, 87), "lowpass", 220), 0.7),
            (hum, 0.25), (shaped(filtered(noise(1.85, 88), "highpass", 4000), gusting), 0.08)))


SOUNDS = {name: (globals()[name], 1, False) for name in [
    "board", "disembark", "seat_swap", "anchor", "anchor_release", "shield_up", "shield_hit",
    "winch_fire", "winch_catch", "crane_lock", "arcane_horn", "squawk", "cargo_lost"]}
SOUNDS["turbo_loop"] = (turbo_loop, 1, True)
