"""Small things on shelves, counters and pallets. Each stands on y 0 around the origin."""

from kit import ball, rod, rounded, slab, tube, turned

from room import box, flat, place, sleeve

TONES = ("red_promo", "yellow_market", "mint", "indigo_light", "coral", "cream", "terracotta")


def can(tone, band="cream_light", tall=0.16):
    return [turned(((0.06, 0), (0.06, tall - 0.01), (0.052, tall)), (0, 0, 0), tone, sides=8),
            sleeve(0.0615, tall * 0.27, tall * 0.72, band)]


def bottle(tone, cap="red_promo"):
    return [turned(((0.056, 0), (0.056, 0.15), (0.02, 0.215), (0.02, 0.25)), (0, 0, 0), tone, sides=8),
            sleeve(0.058, 0.05, 0.12, "cream_light"), rod(0.026, 0.03, (0, 0.262, 0), cap, sides=6, bevel=0)]


def carton(tone, band="cream_light", wide=0.16, tall=0.26, deep=0.08):
    return [box((wide, tall, deep), (0, tall / 2, 0), tone, bevel=0),
            box((wide * 0.72, tall * 0.34, deep + 0.006), (0, tall * 0.6, 0), band, bevel=0)]


def jar(tone):
    return [turned(((0.066, 0), (0.068, 0.11), (0.05, 0.13)), (0, 0, 0), tone, sides=8),
            rod(0.056, 0.035, (0, 0.145, 0), "gold_sky_dark", sides=8, bevel=0)]


def paper_bag(tone="wood_honey_light"):
    parts = [box((0.26, 0.28, 0.16), (0, 0.14, 0), tone, bevel=0.012),
             box((0.12, 0.1, 0.165), (0, 0.15, 0), "red_promo", bevel=0.004)]
    for side in (-1, 1):
        parts.append(tube([(-0.06, 0.28, side * 0.05), (-0.05, 0.345, side * 0.05), (0.05, 0.345, side * 0.05),
                           (0.06, 0.28, side * 0.05)], 0.009, "wood_honey_dark", sides=4))
    return parts


def parcel(wide, tall, deep, tone="wood_honey_light", tape="cream_light"):
    """A cardboard box with tape and a label."""
    return [box((wide, tall, deep), (0, tall / 2, 0), tone, bevel=0.018),
            box((0.07, tall + 0.008, deep + 0.008), (0, tall / 2, 0), tape, bevel=0.002),
            box((wide * 0.26, tall * 0.3, 0.01), (wide * 0.28, tall * 0.42, deep / 2 + 0.002), "cream_light", bevel=0),
            box((wide * 0.2, tall * 0.05, 0.012), (wide * 0.28, tall * 0.46, deep / 2 + 0.003), "indigo_dark", bevel=0)]


def crate(wide, tall, deep, wood="wood_honey", frame="wood_honey_dark"):
    """Of planks, with a frame on each face that is seen."""
    parts = [box((wide - 0.05, tall - 0.04, deep - 0.05), (0, tall / 2, 0), wood, bevel=0.008)]
    for side in (-1, 1):
        for level in (0.045, tall - 0.045):
            parts.append(box((wide, 0.08, 0.035), (0, level, side * (deep / 2 - 0.014)), frame, bevel=0.01))
            parts.append(box((0.035, 0.08, deep), (side * (wide / 2 - 0.014), level, 0), frame, bevel=0.01))
        for across in (-1, 1):
            parts.append(box((0.075, tall, 0.075), (side * (wide / 2 - 0.03), tall / 2, across * (deep / 2 - 0.03)), frame, bevel=0.014))
    return parts


def pallet(wide, deep, tall=0.14):
    parts = []
    for i in range(5):
        parts.append(box((wide, 0.035, deep / 5 - 0.03), (0, tall - 0.018, -deep / 2 + deep * (i + 0.5) / 5),
                         "wood_honey_light" if i % 2 else "wood_honey", bevel=0.008))
    for side in (-1, 0, 1):
        parts.append(box((0.1, tall - 0.035, deep), (side * (wide / 2 - 0.06), (tall - 0.035) / 2, 0), "wood_honey_dark", bevel=0.01))
    return parts


def file_box(tone):
    """For papers, with a label and a hole to pull it by."""
    return [box((0.34, 0.27, 0.42), (0, 0.135, 0), tone, bevel=0.014),
            box((0.37, 0.07, 0.45), (0, 0.27, 0), tone, bevel=0.014),
            box((0.01, 0.1, 0.2), (0.172, 0.12, 0), "cream_light", bevel=0)]


def papers(count, rng, wide=0.22, deep=0.3):
    return [box((wide, 0.016, deep), (rng.uniform(-0.015, 0.015), 0.008 + i * 0.016, rng.uniform(-0.015, 0.015)),
                ("cream_light", "cream")[i % 2], bevel=0, turn=(0, rng.uniform(-9, 9), 0)) for i in range(count)]


def barrel(glows, rng):
    """Of ether, 1.02 m tall: two ribs, a warning band and, when it leaks, the acid on top."""
    parts = [turned(((0.32, 0), (0.345, 0.02), (0.345, 0.3), (0.36, 0.33), (0.345, 0.36), (0.345, 0.66), (0.36, 0.69),
                     (0.345, 0.72), (0.345, 0.98), (0.35, 1.0), (0.335, 1.02), (0.31, 1.02), (0.31, 0.985)), (0, 0, 0), "indigo", sides=18),
             turned(((0.349, 0), (0.349, 0.24)), (0, 0.39, 0), "coral", sides=18),
             slab([(-0.1, -0.075), (0.1, -0.075), (0, 0.105)], 0.02, (0, 0.5, 0.35), "yellow_market", bevel=0.006)]
    parts.append(rod(0.05, 0.035, (0.16, 1.0, 0.08), "tile_cold", sides=8, bevel=0.008))
    if glows:
        parts.append(rod(0.3, 0.012, (0, 0.994, 0), "acid_green", sides=16, bevel=0, mat="emissive"))
        for _ in range(3):
            angle = rng.uniform(-60, 60)
            drip = [ball(0.035, (0, 0.98, 0.35), "acid_green", sides=7, rings=5, scale=(1, 1, 0.6), mat="emissive"),
                    box((0.05, rng.uniform(0.2, 0.45), 0.02), (0, 0.86, 0.352), "acid_green", bevel=0.009, mat="emissive")]
            parts += place(drip, (0, 0, 0), (0, angle, 0))
    return place(flat(parts), (0, 0, 0), (0, rng.uniform(-35, 35), 0))


def old_computer():
    """Inside 0.55 x 0.54 x 0.48 m, its screen at +z."""
    return [box((0.5, 0.07, 0.44), (0, 0.035, 0), "cream_dark", bevel=0.016),
            box((0.52, 0.42, 0.34), (0, 0.3, -0.03), "cream", bevel=0.04),
            box((0.34, 0.3, 0.14), (0, 0.29, -0.2), "cream_dark", bevel=0.03),
            slab(rounded(0.42, 0.31, 0.05, 3), 0.03, (0, 0.32, 0.145), "indigo_dark", bevel=0.01),
            slab(rounded(0.36, 0.25, 0.04, 3), 0.03, (0, 0.32, 0.153), "mint_light", bevel=0.006, mat="emissive"),
            box((0.24, 0.018, 0.012), (-0.03, 0.38, 0.172), "mint_dark", bevel=0),
            box((0.18, 0.018, 0.012), (-0.06, 0.33, 0.172), "mint_dark", bevel=0),
            box((0.28, 0.018, 0.012), (-0.01, 0.28, 0.172), "red_promo", bevel=0)]


def mixed(count, rng):
    """Goods of a shelf of the market, no two neighbours of one colour."""
    things, last = [], ""
    for _ in range(count):
        tone = rng.choice([t for t in TONES if t != last])
        last = tone
        kind = rng.randrange(5)
        band = "cream_light" if tone != "cream" else "red_promo"
        if kind == 0:
            things.append(bottle(tone, rng.choice(("red_promo", "yellow_market"))))
        elif kind == 1:
            things.append(jar(tone))
        elif kind == 2:
            things.append(carton(tone, band, rng.uniform(0.14, 0.2), rng.uniform(0.2, 0.28)))
        else:
            things.append(can(tone, band) + (place(can(tone, band), (0.01, 0.16, 0)) if rng.random() < 0.35 else []))
    return things


def wall_shelf(length, levels, rng, wood="wood_honey_dark", gap=0.4, deep=0.3):
    """Its back is at z 0 and its lowest board at y 0. Goods stand on each board, with holes:
    the market was raided before."""
    parts = []
    for side in (-1, 1):
        parts.append(box((0.05, levels * gap, deep), (side * length / 2, levels * gap / 2 - 0.02, deep / 2), wood, bevel=0.012))
    for level in range(levels):
        parts.append(box((length, 0.045, deep), (0, level * gap, deep / 2), wood, bevel=0.012))
        parts.append(box((length - 0.06, 0.06, 0.02), (0, level * gap, deep + 0.005), "red_promo" if level % 2 else "yellow_market", bevel=0.006))
        count = int(length / 0.21)
        things = mixed(count, rng)
        for i, thing in enumerate(things):
            if rng.random() < 0.3:
                continue
            x = -length / 2 + 0.12 + (length - 0.24) * (i + 0.5) / count
            parts += place(thing, (x, level * gap + 0.023, deep * 0.52 + rng.uniform(-0.03, 0.03)), (0, rng.uniform(-16, 16), 0))
    return parts
