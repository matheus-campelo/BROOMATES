"""What stands in the training yard of arena_base.tscn: the promotion gate, the wind rings, the lookout
and its ramp, the abyss, and the low ceiling of low_ceiling.tscn. Each fills the colliders it is drawn
for, and is lean: the yard has the budget of one module of the island, and it is all seen at once."""

import math

from kit import ball, box, fresh, rod, save, shape, slab, smooth_to, tube, turned

## The layers of the rock around the abyss, from the floor down: how high and in what tone.
LAYERS = ((0.5, "tile_cold"), (0.75, "terracotta"), (0.95, "terracotta_dark"), (0.8, "terracotta"), (1.1, "terracotta_dark"),
          (1.3, "indigo"), (1.75, "indigo_dark"))
HOLE = 4.0


def gate_pillar():
    """0.8 m wide and 4.4 m high, standing on its origin."""
    fresh(120)
    parts = [box((0.92, 0.3, 0.92), (0, 0.15, 0), "tile_cold_dark", bevel=0.05),
             box((0.7, 3.9, 0.7), (0, 2.15, 0), "red_promo", bevel=0.07),
             box((0.9, 0.2, 0.9), (0, 4.28, 0), "yellow_market", bevel=0.05),
             box((0.8, 0.1, 0.8), (0, 4.14, 0), "yellow_market_dark", bevel=0.03)]
    for y in (0.95, 2.1, 3.25):
        parts.append(box((0.76, 0.5, 0.76), (0, y, 0), "cream", bevel=0.05))
        for side in (-1, 1):
            parts.append(box((0.79, 0.055, 0.79), (0, y + side * 0.28, 0), "yellow_market", bevel=0))
    for z in (-1, 1):
        # A star on the middle band of each face that a broom comes to.
        parts.append(slab(star(0.19, 0.085), 0.05, (0, 2.1, z * 0.39), "red_promo", bevel=0, turn=(0, 0 if z > 0 else 180, 0)))
    save("hub_gate_pillar", {"Pillar": parts}, 600)


def star(out, inner):
    return [((out if k % 2 == 0 else inner) * math.cos(math.pi / 2 + math.tau * k / 10),
             (out if k % 2 == 0 else inner) * math.sin(math.pi / 2 + math.tau * k / 10)) for k in range(10)]


def gate_lintel():
    """6 m long and 0.8 m high around its origin, with a valance under it and lamps on both faces."""
    fresh(121)
    parts = [box((5.9, 0.62, 0.66), (0, 0.03, 0), "red_promo", bevel=0.05),
             box((6.06, 0.13, 0.84), (0, 0.35, 0), "yellow_market", bevel=0.045),
             box((6.0, 0.1, 0.78), (0, -0.31, 0), "yellow_market", bevel=0.035)]
    lamps = []
    for z in (-1, 1):
        parts.append(box((3.0, 0.36, 0.06), (0, 0.03, z * 0.35), "cream_light", bevel=0.02))
        for i in range(5):
            # Arrows that run to the middle, where the broom goes.
            x = -1.16 + i * 0.58
            arrow = [(-0.13, 0.12), (-0.02, 0.12), (0.11, 0.0), (-0.02, -0.12), (-0.13, -0.12), (0.0, 0.0)]
            arrow.reverse()
            parts.append(slab(arrow, 0.03, (x, 0.03, z * 0.385), "red_promo" if i % 2 else "yellow_market_dark", bevel=0,
                              turn=(0, 0 if z > 0 else 180, 90)))
        for side in (-1, 1):
            for i in range(3):
                x = side * (1.78 + i * 0.44)
                parts.append(rod(0.095, 0.05, (x, 0.03, z * 0.34), "yellow_market_dark", sides=8, bevel=0, turn=(90, 0, 0)))
                lamps.append(ball(0.07, (x, 0.03, z * 0.37), "amber_light", sides=6, rings=4, mat="emissive_warm"))
    for i in range(10):
        # Round tongues of cloth between the pillars.
        x = -1.98 + i * 0.44
        tongue = [(0.21, 0.1)] + [(0.21 * math.cos(a), -0.05 - 0.13 * math.sin(a)) for a in (math.pi * k / 4 for k in range(5))] + [(-0.21, 0.1)]
        tongue.reverse()
        parts.append(slab(tongue, 0.05, (x, -0.4, 0), "red_promo" if i % 2 else "cream_light", bevel=0))
    save("hub_gate_lintel", {"Lintel": parts, "Lamps": lamps}, 1600)


def ring():
    """A wind ring of the crossing for the yard: 4 m wide, facing z. Light is the part that says whose turn it is."""
    fresh(126)

    def round_at(radius, angle, z=0.0):
        return radius * math.cos(angle), radius * math.sin(angle), z
    frame = [tube([round_at(1.77, math.tau * k / 32) for k in range(32)], 0.115, "indigo", sides=6, closed=True)]
    for k in range(8):
        angle = math.tau * k / 8
        frame.append(box((0.3, 0.21, 0.3), round_at(1.77, angle), "cream_light", bevel=0.045, turn=(0, 0, math.degrees(angle))))
    light = [tube([round_at(1.63, math.tau * k / 32) for k in range(32)], 0.078, "amber_light", sides=5, closed=True, mat="emissive")]
    for k in range(6):
        # A swirl of wind curling in from the hoop: fat where it leaves it, and a point inside.
        steps = [step / 6 for step in range(7)]
        light.append(tube([round_at(1.61 - 0.48 * t ** 1.6, math.tau * k / 6 + 0.8 * t) for t in steps],
                          [0.009 + 0.084 * math.sin(math.pi * (0.12 + 0.88 * t) ** 0.75) for t in steps], "amber_light", sides=5, mat="emissive"))
    save("hub_training_ring", {"Frame": frame, "Light": light}, 1600)


def low_ceiling():
    """A canopy 6 by 5.2 m from y 4.3 to 4.7, striped where a broom comes to it, on its two posts and two stubs."""
    fresh(122)
    parts = [box((5.84, 0.3, 5.04), (0, 4.52, 0), "mint_dark", bevel=0.03)]
    for i in range(9):
        parts.append(box((0.07, 0.07, 5.0), (-2.6 + i * 0.65, 4.69, 0), "mint", bevel=0.02))
    for z in (-2.56, 2.56):
        parts.append(box((6.0, 0.34, 0.12), (0, 4.5, z), "yellow_market", bevel=0.035, rounds=2))
        for i in range(8):
            lean = [(0.0, -0.13), (0.3, -0.13), (0.5, 0.13), (0.2, 0.13)]
            parts.append(slab([(x - 0.25, y) for x, y in lean], 0.02, (-2.52 + i * 0.72, 4.5, z + math.copysign(0.062, z)), "indigo_dark",
                              bevel=0.004, turn=(0, 0 if z > 0 else 180, 0)))
    for x in (-2.96, 2.96):
        parts.append(box((0.1, 0.3, 5.1), (x, 4.5, 0), "mint", bevel=0.03, rounds=2))
    lamps = []
    for x in (-1.9, 0.0, 1.9):
        for z in (-1.68, 0.0, 1.68):
            # Coffers, and a lamp in every other one.
            lit = (x != 0.0) == (z != 0.0)
            parts.append(box((1.66, 0.06, 1.44), (x, 4.35, z), "cream" if lit else "mint_light", bevel=0.02))
            if lit:
                lamps.append(box((0.95, 0.05, 0.62), (x, 4.315, z), "amber_light", bevel=0.016, mat="emissive_warm"))
    for x in (-0.95, 0.95):
        parts.append(box((0.14, 0.12, 5.0), (x, 4.34, 0), "mint", bevel=0.025))
    for z in (-0.84, 0.84):
        parts.append(box((5.7, 0.1, 0.14), (0, 4.35, z), "mint", bevel=0.025))
    for x in (-2.3, 2.3):
        parts.append(turned(((0.27, 0), (0.28, 0.1), (0.22, 0.2), (0.185, 0.3), (0.18, 3.95), (0.24, 4.05), (0.27, 4.2), (0.27, 4.34)),
                            (x, 0, -2), "red_promo", sides=16))
        for y in (0.9, 2.1, 3.3):
            parts.append(turned(((0.19, 0), (0.205, 0.03), (0.205, 0.21), (0.19, 0.24)), (x, y, -2), "cream_light", sides=16))
        parts.append(turned(((0.1, 0), (0.2, 0.05), (0.21, 0.13), (0.18, 0.2), (0.18, 0.76), (0.24, 0.86), (0.27, 1.0), (0.27, 1.14)),
                            (x, 3.2, 2), "red_promo", sides=16))
        parts.append(turned(((0.19, 0), (0.205, 0.03), (0.205, 0.21), (0.19, 0.24)), (x, 3.58, 2), "cream_light", sides=16))
    save("hub_low_ceiling", {"Ceiling": parts, "Lamps": lamps}, 5000)


def lookout():
    """A deck 4.5 m wide and 0.6 m thick around its origin, which the Guild's crystals hold in the air."""
    rng = fresh(123)
    parts, crystals = [], []
    for i in range(9):
        x = -1.84 + i * 0.46
        parts.append(box((0.43, 0.12, 3.94), (x, 0.24 - rng.uniform(0.002, 0.014), 0), rng.choice(("wood_honey", "wood_honey_light", "wood_honey_dark")),
                         bevel=0.022))
    parts.append(box((4.3, 0.28, 4.3), (0, 0.03, 0), "mint_dark", bevel=0.04))
    for side in (-1, 1):
        for i in range(6):
            # The edge, striped: who walks over it falls.
            along, tone = -1.875 + i * 0.75, "yellow_market" if i % 2 else "cream_light"
            parts.append(box((0.73, 0.4, 0.24), (along, 0.1, side * 2.13), tone, bevel=0.035))
            if 0 < i < 5:
                parts.append(box((0.24, 0.4, 0.73), (side * 2.13, 0.1, along), tone, bevel=0.035))
        parts.append(box((0.2, 0.2, 4.2), (side * 1.3, -0.2, 0), "mint", bevel=0))
        parts.append(box((4.2, 0.16, 0.18), (0, -0.19, side * 1.3), "mint", bevel=0))
        for z in (-1, 1):
            at = (side * 1.3, -0.26, z * 1.3)
            parts.append(turned(((0.12, -0.16), (0.25, -0.1), (0.27, 0.0), (0.2, 0.06)), at, "gold_sky_dark", sides=8))
            crystals.append(crystal(rng, (at[0], at[1] - 0.1, at[2]), 0.14, -0.46))
    save("hub_lookout", {"Deck": parts, "Crystals": crystals}, 1800)


def crystal(rng, at, radius, height, tone="indigo_light", lean=0.0):
    """Five sides to a point; it hangs when height is under zero."""
    made = turned(((radius * 0.72, 0), (radius, height * 0.3), (radius * 0.1, height)), at, tone, sides=5, mat="emissive",
                  turn=(rng.uniform(-lean, lean), rng.uniform(0, 72), rng.uniform(-lean, lean)))
    smooth_to(made, 20)
    return made


def ramp():
    """3 m wide, 13.5 m long and 0.4 m thick around its origin, its high end to -z. The scene leans it."""
    rng = fresh(124)
    parts = [box((2.7, 0.2, 13.4), (0, -0.04, 0), "mint_dark", bevel=0.02)]
    for i in range(12):
        z = -6.75 + 1.125 * (i + 0.5)
        parts.append(box((2.64, 0.13, 1.09), (0, 0.128 - rng.uniform(0, 0.006), z), "mint_dark" if i % 2 else "mint", bevel=0.02))
    for i in range(6):
        # Which way is up.
        z = -5.25 + i * 2.25
        arrow = [(-0.95, -0.34), (-0.95, -0.08), (0.0, 0.42), (0.95, -0.08), (0.95, -0.34), (0.0, 0.16)]
        arrow.reverse()
        parts.append(slab(arrow, 0.03, (0, 0.19, z), "yellow_market", bevel=0, turn=(-90, 0, 0)))
    for side in (-1, 1):
        parts.append(box((0.18, 0.36, 13.5), (side * 1.41, 0.04, 0), "yellow_market", bevel=0.045))
        parts.append(box((0.16, 0.2, 13.0), (side * 0.95, -0.2, 0), "mint", bevel=0))
        for i in range(6):
            parts.append(rod(0.05, 0.03, (side * 1.505, 0.04, -5.625 + i * 2.25), "gold_sky_dark", sides=8, bevel=0, turn=(0, 0, 90)))
    for i in range(8):
        parts.append(box((1.9, 0.12, 0.16), (0, -0.19, -5.9 + i * 1.69), "mint", bevel=0))
    save("hub_lookout_ramp", {"Ramp": parts}, 1400)


def abyss():
    """A hole 8 m wide and 7 m deep around its origin: its striped rim, broken rock, and the Rift at the bottom."""
    rng = fresh(125)
    rim = []
    for side in (-1, 1):
        for i in range(9):
            along, tone = -3.7333 + i * 0.9333, "cream_light" if i % 2 else "coral"
            rim.append(box((0.915, 0.16, 0.4), (along, 0.06, side * 4.2), tone, bevel=0.04))
            rim.append(box((0.4, 0.16, 0.915), (side * 4.2, 0.06, along), tone, bevel=0.04))
        for x in (-1, 1):
            rim.append(box((0.46, 0.2, 0.46), (x * 4.2, 0.07, side * 4.2), "yellow_market", bevel=0.045))
    rock, top = [], -0.01
    for depth, (high, tone) in enumerate(LAYERS):
        for turn in range(4):
            front, x = [], -HOLE - 0.1
            while x < HOLE:
                # In front of the collider, which stands 0.2 m before the edge, by no more than a hand.
                front.append((x, HOLE - 0.04 if depth == 0 else HOLE - rng.uniform(0.06, 0.3)))
                x += 1.2 if depth == 0 else rng.uniform(0.6, 1.3)
            front.append((HOLE + 0.1, HOLE - 0.1))
            rock.append(side_of(front, top, top - high - 0.04, turn, tone))
        top -= high
    rock.append(box((8.2, 0.3, 8.2), (0, top - 0.1, 0), "indigo_dark", bevel=0.0))
    glow = []
    # The crack it goes on through, from corner to corner.
    path = [(-3.6, -2.9, 0.1), (-2.3, -1.2, 0.35), (-1.1, -1.5, 0.3), (0.1, 0.3, 0.75), (1.3, 0.2, 0.4), (2.2, 1.9, 0.3), (3.7, 2.7, 0.08)]
    edge = [(x - wide * 0.5, z + wide) for x, z, wide in path] + [(x + wide * 0.5, z - wide) for x, z, wide in reversed(path)]
    glow.append(shape([(x, top + 0.07, z) for x, z in edge], [list(range(len(edge)))], "indigo_light", mat="emissive"))
    for x, z, high in ((-3.3, 2.6, 1.9), (-2.7, 3.2, 1.2), (-3.5, 3.4, 0.9), (3.2, -3.0, 2.2), (2.5, -3.3, 1.3), (3.4, -2.2, 1.0), (-3.3, -0.4, 0.8),
                       (3.3, 0.9, 0.9), (0.4, 3.3, 1.1), (-0.6, -3.3, 1.4)):
        glow.append(crystal(rng, (x, top, z), 0.2 + high * 0.1, high, rng.choice(("indigo_light", "indigo_light", "player_blue_light")), 14))
    for x, z, y in ((3.66, -1.6, -2.3), (-3.66, 1.9, -3.1), (1.2, -3.66, -3.2), (-1.7, 3.66, -2.2)):
        glow.append(crystal(rng, (x, y, z), 0.12, 0.5, "indigo_light", 30))
    save("hub_abyss", {"Rim": rim, "Rock": rock, "Glow": glow}, 3600)


def side_of(front, top, low, turn, tone):
    """A layer of rock on one side of the hole: front is its edge, from above, and its back is straight."""
    def around(x, z):
        for _ in range(turn):
            x, z = -z, x
        return x, z
    outline = front + [(HOLE + 0.1, HOLE + 0.3), (-HOLE - 0.1, HOLE + 0.3)]
    count = len(outline)
    points = [(around(x, z)[0], y, around(x, z)[1]) for y in (top, low) for x, z in outline]
    faces = [list(range(count - 1, -1, -1)), list(range(count, 2 * count))]
    faces += [[k, (k + 1) % count, count + (k + 1) % count, count + k] for k in range(count)]
    made = shape(points, faces, tone)
    smooth_to(made, 30)
    return made


def build():
    gate_pillar()
    gate_lintel()
    ring()
    low_ceiling()
    lookout()
    ramp()
    abyss()
