"""The shutter without electricity of a shop, its switch and the room behind it (power_door.tscn).
Its front is +z. It counts in the 60 thousand triangles of the module that has it."""

import math

from kit import box, face_out, fresh, save, shape, slab, smooth_to, tube, turned

WIDE, HIGH = 4.0, 3.6
RIBS = 16


def shutter():
    """Steel ribs on one sheet, a bar with a warning at the foot and the handle nobody can lift."""
    fresh(120)
    outline = [(-0.15, 0.0), (0.11, 0.0)]
    rib = (HIGH - 0.24) / RIBS
    for i in range(RIBS):
        low = 0.24 + rib * i
        outline += [(0.1, low + rib * 0.1), (0.15, low + rib * 0.3), (0.15, low + rib * 0.72), (0.1, low + rib * 0.92)]
    outline += [(0.1, HIGH), (-0.15, HIGH)]
    count = len(outline)
    points = [(-WIDE / 2, y, z) for z, y in outline] + [(WIDE / 2, y, z) for z, y in outline]
    faces = [[k, count + k, count + (k + 1) % count, (k + 1) % count] for k in range(count)]
    faces += [list(range(count)), list(range(2 * count - 1, count - 1, -1))]
    sheet = shape(points, faces, "mint_dark", mat="matte")
    face_out(sheet)
    smooth_to(sheet, 20)
    parts = [sheet, box((WIDE, 0.24, 0.1), (0, 0.125, 0.14), "yellow_market", bevel=0.02)]
    for i in range(7):
        x = -1.71 + i * 0.57
        parts.append(shape([(x - 0.16, 0.01, 0.194), (x + 0.02, 0.01, 0.194), (x + 0.16, 0.24, 0.194), (x - 0.02, 0.24, 0.194)],
                           [[0, 1, 2, 3]], "indigo_dark"))
    parts.append(tube([(-0.34, 0.5, 0.14), (-0.32, 0.5, 0.235), (0.32, 0.5, 0.235), (0.34, 0.5, 0.14)], 0.032, "tile_cold_dark",
                      sides=7, mat="metal"))
    for x in (-0.34, 0.34):
        parts.append(box((0.12, 0.16, 0.03), (x, 0.5, 0.155), "tile_cold_dark", bevel=0.01, mat="metal"))
    save("prop_power_shutter", {"Leaf": parts}, 900)


def panel():
    """Case and Bulb are two meshes: power_door.gd turns the bulb green when there is power."""
    fresh(121)
    bolt = [(0.055, 0.17), (-0.075, -0.02), (-0.01, -0.02), (-0.055, -0.17), (0.085, 0.045), (0.015, 0.045)]
    case = [box((0.48, 0.66, 0.13), (0, 0, 0), "tile_cold_dark", bevel=0.032, rounds=2),
            box((0.38, 0.38, 0.03), (0, -0.09, 0.07), "indigo", bevel=0.01),
            slab(bolt, 0.022, (0, -0.09, 0.093), "yellow_market", bevel=0.004),
            tube([(0, 0.3, -0.02), (0, 2.85, -0.02)], 0.04, "tile_cold_dark", sides=8),
            turned(((0.085, 0), (0.09, 0.012), (0.075, 0.03)), (0, 0.2, 0.06), "gold_sky_dark", sides=12, turn=(90, 0, 0)),
            tube([(0.25, -0.05, 0), (0.33, -0.05, 0.02), (0.345, 0.1, 0.06)], 0.02, "tile_cold_dark", sides=6),
            turned(((0.02, 0), (0.042, 0.03), (0.02, 0.07)), (0.345, 0.09, 0.06), "red_promo", sides=8)]
    for y in (0.95, 1.9):
        case.append(box((0.17, 0.05, 0.05), (0, y, -0.04), "tile_cold_dark", bevel=0.012))
    for x in (-0.19, 0.19):
        for y in (-0.28, 0.28):
            case.append(turned(((0.018, 0), (0.016, 0.01)), (x, y, 0.065), "gold_sky_dark", sides=6, turn=(90, 0, 0)))
    bulb = [turned(((0.065, 0), (0.066, 0.02), (0.05, 0.05), (0.02, 0.066)), (0, 0.2, 0.08), "coral", sides=12,
                   turn=(90, 0, 0), mat="emissive_warm")]
    save("prop_power_panel", {"Case": case, "Bulb": bulb}, 700)


def room():
    """The back wall with its tiles, the checkered floor and a shelf that somebody searched in a hurry."""
    rng = fresh(122)
    back = [box((WIDE, HIGH, 0.3), (0, HIGH / 2, -5.05), "mint_dark", bevel=0),
            box((WIDE, 0.1, 0.06), (0, 1.1, -4.88), "yellow_market_dark", bevel=0.012)]
    for column in range(5):
        for row in range(6):
            tone = "cream_dark" if (column + row) % 2 == 0 else "tile_cold"
            x, z = -2 + 0.8 * column, -4.9 + 4.9 / 6 * row
            back.append(shape([(x, 0.04, z), (x, 0.04, z + 4.9 / 6), (x + 0.8, 0.04, z + 4.9 / 6), (x + 0.8, 0.04, z)],
                              [[0, 1, 2, 3]], tone))
    shelf = []
    for x in (-1.62, 1.62):
        for z in (-4.38, -4.82):
            shelf.append(box((0.08, 2.15, 0.08), (x, 1.075, z), "wood_honey_dark", bevel=0.014))
    for y in (0.3, 0.85, 1.75):
        shelf.append(box((3.4, 0.07, 0.54), (0, y, -4.6), "wood_honey", bevel=0.016))
        shelf.append(box((3.3, 0.06, 0.02), (0, y, -4.32), "yellow_market", bevel=0))
    for y, goods in ((0.335, ((-1.1, "sack"), (-0.2, "box"), (0.9, "sack"))),
                     (0.885, ((-1.25, "can"), (-1.02, "can"), (-0.55, "box"), (0.1, "bottle"), (0.32, "bottle"), (1.0, "box"))),
                     (1.785, ((-1.0, "box"), (-0.3, "can"), (0.35, "bottle"), (1.05, "can"), (1.27, "can")))):
        for x, kind in goods:
            shelf += _goods(rng, kind, x + rng.uniform(-0.04, 0.04), y)
    save("prop_power_room", {"Room": back, "Shelf": shelf}, 2200)


def _goods(rng, kind, x, y):
    tone = rng.choice(("red_promo", "yellow_market", "mint", "player_blue"))
    turn = (0, rng.uniform(-14, 14), 0)
    if kind == "can":
        return [turned(((0.1, 0), (0.1, 0.26), (0.085, 0.27)), (x, y, -4.56), "tile_cold_light", sides=10),
                turned(((0.103, 0), (0.103, 0.17)), (x, y + 0.045, -4.56), tone, sides=10)]
    if kind == "bottle":
        return [turned(((0.075, 0), (0.08, 0.2), (0.03, 0.3), (0.03, 0.38)), (x, y, -4.56), tone, sides=9),
                turned(((0.036, 0), (0.036, 0.04)), (x, y + 0.37, -4.56), "cream_light", sides=8)]
    if kind == "sack":
        return [turned(((0.19, 0), (0.24, 0.1), (0.2, 0.27), (0.08, 0.33), (0.12, 0.4)), (x, y, -4.58), "cream_dark", sides=10,
                       scale=(1.25, 1, 0.85), turn=turn)]
    high = rng.uniform(0.34, 0.46)
    return [box((0.34, high, 0.16), (x, y + high / 2, -4.56), tone, bevel=0.012, turn=turn),
            box((0.24, high * 0.4, 0.17), (x, y + high * 0.58, -4.56), "cream_light", bevel=0.006, turn=turn)]


def build():
    shutter()
    panel()
    room()
