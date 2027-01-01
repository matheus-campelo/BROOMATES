"""The sounds of wizards, objects, creatures, traps, spells and screens: id -> takes.

Each function returns one take; `take` changes the noise seed, the recording and the pitch.
The broom, its winch and its basket are in broom_sounds.py.
"""
import math

from dsp import (TAU, env, filtered, glide, loop, mix, modes, noise, osc, room, sample,
                 saturate, shaped, voice)


def thump(seconds, start, end, decay):
    return env(osc(seconds, glide(start, end, seconds * 0.5)), 0.002, decay)


def hiss(seconds, seed, kind, freq, q=0.707, attack=0.003, decay=None, release=0.02):
    return env(filtered(noise(seconds, seed), kind, freq, q), attack, decay, release)


def bell(seconds, note, ring=0.35, seed=1):
    return modes(seconds, [(note, 1.0, ring), (note * 2.76, 0.45, ring * 0.45),
            (note * 5.4, 0.2, ring * 0.2), (note * 1.003, 0.5, ring)], seed, 0.15)


# --- The wizard ---------------------------------------------------------------

def footstep(take):
    return mix(0.16,
            (sample(f"footstep0{take * 2}", 0.9), 1.0),
            (thump(0.1, 105, 65, 0.025), 0.35))


def jump(take):
    return mix(0.32,
            (sample("cloth2", 1.2), 0.7),
            (hiss(0.3, 3, "bandpass", glide(400, 1600, 0.25), 1.4, 0.05, 0.09), 0.5),
            (env(osc(0.2, glide(260, 560, 0.18)), 0.02, 0.07), 0.25))


def land(take):
    return mix(0.3,
            (sample("footstep05", 0.7), 0.9),
            (thump(0.25, 140, 50, 0.07), 0.9),
            (sample("cloth4", 0.9), 0.35, 0.01),
            (hiss(0.2, 4, "lowpass", 500, decay=0.05), 0.4))


def tumble(take):
    return mix(0.95,
            (sample("wood_falling_05", 0.72), 0.8),
            (thump(0.3, 150, 55, 0.09), 0.9),
            (sample("cloth1", 0.85), 0.5, 0.08),
            (thump(0.25, 120, 50, 0.07), 0.7, 0.27),
            (sample("wood_hit_04", 0.7), 0.5, 0.27),
            (thump(0.25, 100, 45, 0.06), 0.5, 0.52),
            (sample("footstep02", 0.65), 0.5, 0.52),
            (hiss(0.4, 5, "bandpass", glide(900, 300, 0.4), 0.8, 0.05, 0.15), 0.25, 0.5))


def boing(seconds, start, end, rate, depth):
    wobble = lambda t: glide(start, end, seconds * 0.6)(t) * (1.0 + depth * math.exp(-3.0 * t) * math.sin(TAU * rate * t))
    body = [a + 0.35 * b for a, b in zip(osc(seconds, wobble), osc(seconds, lambda t: wobble(t) * 2.01))]
    return env(body, 0.004, seconds * 0.35)


def hat_detach(take):
    return mix(0.5, (boing(0.5, 430, 900, 14, 0.35), 0.8), (sample("spring_04", 1.5), 0.45),
            (sample("cloth4", 1.4), 0.3))


def beard_detach(take):
    return mix(0.55, (boing(0.55, 240, 520, 11, 0.4), 0.8), (sample("spring_04", 1.0), 0.45),
            (sample("cloth2", 1.0), 0.3))


def hat_bounce(take):
    return mix(0.24,
            (sample("dropLeather", (1.0, 1.15, 0.9)[take]), 0.9),
            (env(osc(0.18, glide(320, 180, 0.15)), 0.003, 0.05), 0.3))


def grab(take):
    return mix(0.18,
            (sample("handleSmallLeather", 1.15), 0.7),
            (env(osc(0.12, glide(230, 620, 0.08)), 0.004, 0.035), 0.7))


def throw(take):
    swell = lambda t: math.sin(math.pi * min(t / 0.4, 1.0)) ** 2
    return mix(0.42,
            (shaped(filtered(noise(0.42, 7), "bandpass", glide(1800, 450, 0.4), 1.6), swell), 0.9),
            (sample("cloth3", 1.3), 0.35, 0.04))


def effort(seconds, start, end, vowel, seed, decay):
    body = voice(seconds, glide(start, end, seconds), vowel, seed, 0.25, 0.02)
    return env(body, 0.025, decay, 0.06)


def effort_grunt(take):
    return mix(0.42,
            (effort(0.4, 150, 105, [(620, 6, 1.0), (1050, 8, 0.6), (2500, 9, 0.2)], 8, 0.16), 1.0),
            (hiss(0.15, 9, "bandpass", 700, 1.0, 0.01, 0.04), 0.2))


def effort_light(take):
    return mix(0.24,
            (effort(0.22, 235, 185, [(520, 6, 1.0), (1500, 8, 0.5), (2600, 9, 0.2)], 10, 0.07), 1.0))


def pant(take):
    breath = lambda t: math.exp(-((t - 0.13) / 0.07) ** 2) + 0.5 * math.exp(-((t - 0.32) / 0.05) ** 2)
    return mix(0.42,
            (shaped(filtered(noise(0.42, 11), "bandpass", 850, 1.1), breath), 1.0),
            (shaped(filtered(noise(0.42, 12), "bandpass", 2400, 2.0), breath), 0.35))


def chute_open(take):
    return mix(0.55,
            (sample("cloth1", 0.8), 0.8),
            (hiss(0.5, 13, "lowpass", glide(300, 2200, 0.15), attack=0.07, decay=0.14), 0.7),
            (env(osc(0.4, glide(150, 330, 0.3)), 0.05, 0.14), 0.3),
            (sample("clothBelt", 1.1), 0.4, 0.06))


def pocket_horn(take):
    def toot(seconds):
        body = [a + b for a, b in zip(osc(seconds, glide(520, 545, 0.1), "square"),
                osc(seconds, glide(783, 815, 0.1), "saw"))]
        return env(filtered(filtered(body, "lowpass", 3200), "highpass", 500), 0.015, None, 0.05)
    return mix(0.72, (toot(0.24), 0.9), (toot(0.38), 1.0, 0.3))


# --- Screens and signals ------------------------------------------------------

def ui_click(take):
    return mix(0.09, (sample("metalClick", 1.35), 0.6),
            (env(osc(0.06, glide(1400, 950, 0.04)), 0.001, 0.014), 0.7))


def ui_denied(take):
    def buzz(note):
        return env(filtered(osc(0.13, note, "square"), "lowpass", 1100), 0.006, None, 0.03)
    return mix(0.32, (buzz(233), 0.9), (buzz(185), 1.0, 0.15))


def ui_confirm(take):
    return mix(0.4, (bell(0.25, 784, 0.07), 0.8), (bell(0.28, 1047, 0.1), 1.0, 0.1))


def ping_call(take):
    return room(mix(0.62, (bell(0.5, 880, 0.18), 0.9), (bell(0.4, 1175, 0.18), 0.9, 0.12),
            (bell(0.38, 1568, 0.2), 1.0, 0.24)), 0.12)


def ring_success(take):
    return room(mix(0.85, (bell(0.85, 1047, 0.3), 0.9), (bell(0.7, 1319, 0.3), 0.9, 0.11),
            (bell(0.6, 1568, 0.35), 1.0, 0.22)), 0.18)


def hand_bell(take):
    return room(mix(0.55, (bell(0.55, 1568, 0.2), 1.0), (bell(0.4, 2093, 0.16), 0.8, 0.13)), 0.1)


def abyss_return(take):
    notes = [(0.0, 220), (0.16, 294), (0.32, 392), (0.48, 523)]
    swell = [(env([a + 0.4 * b for a, b in zip(osc(1.1 - start, glide(note, note * 2, 0.7)),
            osc(1.1 - start, note * 3.01))], 0.18, 0.35, 0.1), 0.5, start) for start, note in notes]
    swell.append((hiss(1.1, 14, "bandpass", glide(300, 4000, 0.9), 1.5, 0.6, 0.15), 0.35))
    swell.append((bell(0.5, 1760, 0.2), 0.3, 0.6))
    return room(mix(1.1, *swell), 0.35)


# --- Things and loot ----------------------------------------------------------

def fragile_impact(take):
    return mix(0.7,
            (sample("bfh1_glass_breaking_03", 1.05), 1.0),
            (sample("bfh1_glass_falling_01", 1.2), 0.45, 0.2),
            (sample("bfh1_glass_hit_01"), 0.6),
            (thump(0.12, 300, 120, 0.03), 0.3))


def spring(take):
    return mix(1.0, (boing(1.0, 150, 240, 11, 0.45), 0.8), (sample("spring_02", 0.8), 0.7),
            (sample("metal_spring_01", 0.8), 0.4))


def stamp(take):
    return mix(0.26, (sample("wood_slam_01", 0.9), 0.8), (thump(0.2, 180, 62, 0.04), 0.9),
            (sample("bookPlace1"), 0.5, 0.01))


def seizure_stamp(take):
    hit = mix(0.24, (sample("wood_slam_01", 0.72), 0.9), (thump(0.2, 150, 55, 0.05), 1.0),
            (sample("bookPlace2", 0.8), 0.4))
    return mix(0.5, (hit, 0.9), (hit, 1.0, 0.13), (sample("metalLatch", 0.8), 0.25, 0.14))


def balloon_pop(take):
    return mix(0.28, (hiss(0.25, 15, "highpass", 600, attack=0.0005, decay=0.03), 1.0),
            (thump(0.15, 900, 150, 0.03), 0.6), (hiss(0.28, 16, "bandpass", 2500, 1.0, 0.02, 0.09), 0.25))


def register_rattle(take):
    return mix(0.42, (sample("handleCoins2", (1.0, 1.1, 0.92)[take]), 1.0),
            (bell(0.4, (1500, 1580, 1420)[take], 0.1, take + 1), 0.35),
            (sample("metalLatch", 1.1), 0.45, 0.18))


def truck_horn(take):
    reeds = [a + b + c for a, b, c in zip(*(osc(1.0, glide(note * 0.94, note, 0.08), "saw")
            for note in (196.0, 246.9, 294.5)))]
    body = filtered(filtered(saturate(reeds, 2.5), "lowpass", 2600), "highpass", 150)
    return env(body, 0.03, None, 0.12)


def toaster_pop(take):
    return mix(0.6, (sample("metal_spring_02", 1.2), 0.8), (sample("metalLatch", 0.9), 0.8),
            (boing(0.4, 500, 1200, 26, 0.12), 0.4, 0.02), (bell(0.45, 2093, 0.12), 0.45, 0.13))


def toaster_buzz(take):
    mains = [a * 0.7 + b * 0.5 for a, b in zip(osc(1.45, 120, "square"), osc(1.45, 240, "saw"))]
    crackle = [v if abs(v) > 0.985 else 0.0 for v in noise(1.45, 17)]
    return loop(mix(1.45, (filtered(mains, "bandpass", 900, 0.8), 0.8),
            (filtered(crackle, "highpass", 1500), 0.45), (osc(1.45, 120), 0.35)))


def generator_start(take):
    layers = [(mix(0.16, (thump(0.14, 110, 55, 0.035), 1.0), (hiss(0.14, 18 + n, "lowpass", 900, decay=0.03), 0.6),
            (sample("metal_hit_04", 0.6), 0.25)), 0.55 + 0.1 * n, n * 0.18) for n in range(3)]
    rev = env(filtered(osc(0.4, glide(40, 96, 0.35), "saw"), "lowpass", 500), 0.05, None, 0.08)
    return mix(0.9, *layers, (rev, 0.9, 0.5))


def generator_hum(take):
    chug = lambda t: 0.6 + 0.4 * max(0.0, math.sin(TAU * 14.0 * t)) ** 2
    engine = filtered(osc(1.75, 70, "saw"), "lowpass", 420)
    return loop(mix(1.75, (shaped(engine, chug), 1.0), (osc(1.75, 140), 0.3),
            (shaped(filtered(noise(1.75, 19), "bandpass", 1100, 0.8), chug), 0.25)))


def extinguisher_jet(take):
    return loop(mix(1.55, (filtered(noise(1.55, 20), "highpass", 1800), 0.5),
            (filtered(noise(1.55, 21), "bandpass", 3800, 0.9), 0.7),
            (filtered(noise(1.55, 22), "lowpass", 500), 0.35)))


def shutter(take):
    slats = [(sample(f"metal_sheet_0{1 + n}", 0.75 + 0.03 * n), 0.55, n * 0.2) for n in range(6)]
    motor = env(filtered(osc(1.4, glide(90, 140, 1.2), "saw"), "lowpass", 600), 0.05, None, 0.2)
    return mix(1.4, *slats, (motor, 0.3), (sample("metal_slam_01", 0.8), 0.6, 1.1))


# --- Traps and puzzles --------------------------------------------------------

def fan_wind(take):
    blades = lambda t: 0.75 + 0.25 * math.sin(TAU * 10.0 * t)
    return loop(mix(1.85, (shaped(filtered(noise(1.85, 23), "lowpass", 700), blades), 1.0),
            (filtered(noise(1.85, 24), "bandpass", 1600, 0.7), 0.25), (osc(1.85, 70), 0.2)))


def conveyor_hum(take):
    rollers = [(sample("wood_hit_07", 0.6, 900), 0.25, n * 0.2) for n in range(7)]
    belt = shaped(filtered(noise(1.45, 25), "lowpass", 280), lambda t: 0.8 + 0.2 * math.sin(TAU * 5.0 * t))
    motor = filtered(osc(1.45, 55, "saw"), "lowpass", 300)
    return loop(mix(1.45, (motor, 0.8), (belt, 0.6), *rollers))


def weight_plate(take):
    return mix(0.35, (sample("metal_hit_05", 0.7), 0.8), (thump(0.2, 180, 85, 0.04), 0.9),
            (sample("metalLatch", 0.8), 0.6, 0.07))


def door_tick(take):
    return mix(0.12, (sample("metalClick", 0.9), 0.9), (modes(0.1, [(880, 1.0, 0.02), (2350, 0.4, 0.01)]), 0.7))


def seesaw(take):
    return mix(0.9, (sample("creak2", 0.9), 0.7), (boing(0.7, 110, 340, 16, 0.3), 0.7, 0.08),
            (sample("wood_slam_02", 0.8), 0.9))


def gust_breath(take):
    return mix(2.0,
            (env(filtered(noise(2.0, 26), "bandpass", glide(180, 650, 1.9), 2.2), 1.5, None, 0.2), 1.0),
            (env(filtered(noise(2.0, 27), "lowpass", 400), 1.0, None, 0.25), 0.5))


def gust_blow(take):
    roar = filtered(noise(2.3, 28), "lowpass", glide(2600, 500, 2.0))
    whistle = filtered(noise(2.3, 29), "bandpass", lambda t: 700 + 180 * math.sin(TAU * 1.7 * t), 7.0)
    return mix(2.3, (env(roar, 0.12, 0.9, 0.3), 1.0), (env(whistle, 0.25, 0.8, 0.3), 0.35))


# --- Creatures ----------------------------------------------------------------

def coo(seconds, start, end, roll, seed):
    body = voice(seconds, glide(start, end, seconds), [(420, 5, 1.0), (900, 7, 0.5), (2300, 8, 0.12)], seed, 0.12)
    return env(shaped(body, lambda t: 0.6 + 0.4 * math.sin(TAU * roll * t)), 0.05, None, 0.1)


def flap(seed):
    return hiss(0.09, seed, "bandpass", 700, 0.8, 0.015, 0.025)


def pigeon_dive(take):
    return mix(0.85, (coo(0.6, 400, 250, 17, 30), 1.0),
            (hiss(0.8, 31, "bandpass", glide(2200, 500, 0.8), 1.5, 0.35, 0.2), 0.45), (flap(32), 0.5, 0.65))


def pigeon_steal(take):
    return mix(0.7, (coo(0.45, 300, 540, 22, 33), 0.9),
            *[(flap(34 + n), 0.8, 0.08 + n * 0.14) for n in range(4)])


def inspector_whistle(take):
    pea = lambda t: 1.0 + 0.035 * math.sin(TAU * 27 * t)
    tone = osc(0.75, lambda t: glide(2050, 2250, 0.5)(t) * pea(t))
    air = filtered(noise(0.75, 38), "bandpass", 2200, 9.0)
    return env(mix(0.75, (tone, 1.0), (air, 0.35),
            (osc(0.75, lambda t: 4300 * pea(t)), 0.08)), 0.02, None, 0.12)


def mannequin_step(take):
    pitch = (1.0, 1.12, 0.9)[take]
    click = mix(0.06, (sample("wood_hit_05", 1.6 * pitch), 1.0),
            (modes(0.05, [(980 * pitch, 1.0, 0.012), (2400 * pitch, 0.5, 0.006)], take + 2), 0.6))
    return mix(0.13, (click, 1.0), (click, 0.75, 0.05))


def mannequin_grab(take):
    screech = saturate(osc(0.75, lambda t: glide(1450, 320, 0.7)(t) * (1.0 + 0.2 * math.sin(TAU * 31 * t)), "saw"), 2.0)
    return mix(0.75, (env(filtered(screech, "bandpass", glide(2400, 900, 0.7), 1.2), 0.004, 0.4, 0.08), 0.8),
            (sample("wood_cracking_02", 0.8), 0.9), (sample("wood_cracking_04", 0.7), 0.7, 0.06),
            (sample("wood_cracking_01", 0.9), 0.6, 0.12), (thump(0.3, 200, 60, 0.08), 0.5))


def rift_whisper(take):
    swell = lambda t: math.sin(math.pi * min(t / 2.4, 1.0)) ** 2
    base = (64, 58)[take]
    drone = [a + b for a, b in zip(osc(2.4, glide(base, base * 1.4, 2.4), "saw"), osc(2.4, base * 1.51, "saw"))]
    breaths = voice(2.4, base * 2.0, [(500, 9, 1.0), (1500, 12, 0.7)], 41 + take, 2.5, 0.2)
    return room(mix(2.4, (shaped(filtered(drone, "lowpass", 260), swell), 0.8),
            (shaped(breaths, lambda t: swell(t) * (0.6 + 0.4 * math.sin(TAU * 5.5 * t))), 0.6),
            (shaped(filtered(noise(2.4, 43 + take), "bandpass", glide(900, 300, 2.4), 3.0), swell), 0.35)), 0.3, 1.4)


# --- Spells -------------------------------------------------------------------

def spell_copy(take):
    scratches, notes = [], [294, 350, 416, 495, 589, 701]
    for n, note in enumerate(notes):
        scratches.append((bell(0.6, note, 0.25, n + 1), 0.6 + 0.07 * n, n * 0.5))
        scratches.append((sample(f"bookFlip{1 + n % 3}", 1.5), 0.3, n * 0.5 + 0.1))
        quill = shaped(filtered(noise(0.3, 44 + n), "bandpass", 3500, 2.0),
                lambda t: math.sin(math.pi * t / 0.3) * abs(math.sin(TAU * 9 * t)))
        scratches.append((quill, 0.25, n * 0.5 + 0.18))
    return room(mix(3.0, *scratches), 0.2)


def spell_push(take):
    return mix(0.6, (env(saturate(osc(0.6, glide(190, 45, 0.35)), 1.8), 0.008, 0.18), 1.0),
            (hiss(0.6, 50, "lowpass", glide(3500, 150, 0.4), attack=0.01, decay=0.13), 0.75),
            (sample("slam_07", 0.6), 0.4))


def spell_swap(take):
    def warble(start):
        return env(osc(0.3, lambda t: glide(start, start * 3, 0.28)(t) * (1.0 + 0.1 * math.sin(TAU * 18 * t))), 0.02, 0.15, 0.05)
    return room(mix(0.5, (warble(420), 0.8), (warble(315), 0.8, 0.14),
            (hiss(0.45, 51, "bandpass", glide(600, 5000, 0.4), 3.0, 0.1, 0.12), 0.4)), 0.25)


def spell_float(take):
    notes = [(env([a + 0.3 * b for a, b in zip(osc(0.75, lambda t, f=f: f * (1.0 + 0.04 * math.sin(TAU * 5 * t))),
            osc(0.75, f * 2.005))], 0.06, 0.3, 0.15), 0.7, n * 0.13) for n, f in enumerate((247, 294, 370, 440))]
    return room(mix(1.2, *notes, (hiss(1.2, 52, "bandpass", glide(500, 1800, 1.1), 2.0, 0.5, 0.4), 0.2)), 0.35)


def spell_magnet(take):
    sweep = lambda t: glide(58, 174, 1.0)(t) * (1.0 + 0.1 * math.sin(TAU * 13 * t))
    hum = [a + b for a, b in zip(osc(1.1, sweep, "saw"), osc(1.1, lambda t: sweep(t) * 1.503, "square"))]
    zap = filtered(noise(1.1, 53), "bandpass", glide(200, 2600, 1.0), 6.0)
    return mix(1.1, (env(filtered(hum, "lowpass", glide(300, 1600, 1.0), 2.5), 0.12, None, 0.2), 1.0),
            (env(zap, 0.5, None, 0.2), 0.35))


# --- Radio --------------------------------------------------------------------

def radio_speaker(x):
    return filtered(filtered(saturate(x, 1.6), "highpass", 350), "lowpass", 3200)


def radio_chime(take):
    chime = mix(1.3, (bell(1.0, 784, 0.35), 1.0), (bell(0.92, 622, 0.4), 1.0, 0.38))
    return mix(1.3, (radio_speaker(chime), 1.0), (hiss(1.3, 54, "highpass", 2500, attack=0.05), 0.02))


def radio_voice(take):
    """Syllables of a loudspeaker voice, with no words."""
    vowels = [(730, 1090), (570, 840), (440, 1720), (300, 2200), (530, 1840)]
    syllables = []
    for n in range(8):
        first, second = vowels[(n * 3 + take * 2) % len(vowels)]
        note = 150 + 22 * ((n * 5 + take * 3) % 4) - n * 3
        seconds = 0.15 + 0.03 * ((n + take) % 3)
        body = voice(seconds, glide(note * 1.08, note * 0.92, seconds),
                [(first, 7, 1.0), (second, 10, 0.6), (2600, 10, 0.25)], 55 + n + take * 10)
        syllables.append((env(body, 0.025, None, 0.04), 1.0 - 0.04 * n, n * 0.22 + (0.08 if n > 3 else 0.0)))
    return mix(1.9, (radio_speaker(mix(1.9, *syllables)), 1.0),
            (hiss(1.9, 70 + take, "highpass", 2500, attack=0.05), 0.02))


# id -> (function, takes, loops). The id "bell" is hand_bell: `bell` is the struck note above.
SOUNDS = {name: (globals()[name], 1, False) for name in [
    "jump", "land", "tumble", "hat_detach", "beard_detach", "grab", "throw", "effort_grunt",
    "effort_light", "pant", "chute_open", "pocket_horn", "ui_click", "ui_denied", "ui_confirm",
    "ping_call", "ring_success", "abyss_return", "fragile_impact", "spring", "stamp",
    "seizure_stamp", "balloon_pop", "truck_horn", "toaster_pop", "generator_start", "shutter",
    "weight_plate", "door_tick", "seesaw", "gust_breath", "gust_blow", "pigeon_dive",
    "pigeon_steal", "inspector_whistle", "mannequin_grab", "spell_copy", "spell_push",
    "spell_swap", "spell_float", "spell_magnet", "radio_chime"]}
SOUNDS.update({name: (globals()[name], takes, False) for name, takes in [
    ("footstep", 4), ("hat_bounce", 3), ("register_rattle", 3), ("mannequin_step", 3),
    ("rift_whisper", 2), ("radio_voice", 3)]})
SOUNDS.update({name: (globals()[name], 1, True) for name in [
    "toaster_buzz", "generator_hum", "extinguisher_jet", "fan_wind", "conveyor_hum"]})
SOUNDS["bell"] = (hand_bell, 1, False)
