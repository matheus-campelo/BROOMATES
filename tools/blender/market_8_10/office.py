"""Module 09: the office of whoever managed the market, and the vault."""

import math
import random

from kit import ball, leaf, rod, rounded, sag, slab, tube, turned
from toy_helpers import add_room_shell, add_striped_awning

import goods
from room import Room, box, flat_shape, letters, place, sheets, square, vine, window

WALL = 7.5
## z of each cabinet, and how far its second drawer is out.
CABINETS = ((3.2, 0.25), (1.6, 0.4), (0.0, 0.25), (-2.4, 0.4), (-4.0, 0.25))


def build():
    rng = random.Random(909)
    room = Room("module_09_manager_office")
    add_room_shell(room.solid, connectors={"South"}, floor_color="honey_wood", wall_color="cream", trim_color="honey_wood_dark",
                   stripe_color="terracotta", roof_mode="solid")
    _roof(room, rng)
    _outside(room)
    _floor(room, rng)
    _panels(room)
    room.put("Pedestal", place(_pedestal(), (0, 0, 0.6)))
    room.put("Desk", place(_desk(rng), (-2.3, 0, -4.2), (0, -10, 0)))
    room.put("Desk", place(goods.old_computer(), (-2.95, 0.97, -4.35), (0, 184, 0)))
    room.put("Chair", place(_chair(), (-2.3, 0, -5.35), (0, 12, 0)))
    room.put("Vault", place(_vault(), (3.2, 0, -6.15)))
    for side in (-1, 1):
        for i, (z, out) in enumerate(CABINETS):
            room.put("Cabinets", place(_cabinet(i + (side > 0), out, rng), (side * 6.7, 0, z), (0, 90 if side < 0 else -90, 0)))
    _plant(room, rng)
    _walls(room, rng)
    _ceiling(room, rng)
    room.save()


def _roof(room, rng):
    """Two steps of clay tiles, and on top a lantern that stays lit. Each step fills its collider."""
    parts = [box((16.6, 0.3, 16.6), (0, 4.95, 0), "wood_honey_dark", bevel=0.05),
             box((14.3, 0.95, 14.3), (0, 5.555, 0), "terracotta_dark", bevel=0.05),
             box((11.1, 0.36, 11.1), (0, 6.15, 0), "terracotta_dark", bevel=0.05)]
    tones = ("terracotta", "terracotta", "terracotta_light", "coral_dark")
    for yaw in (0, 90, 180, 270):
        tiles = []
        for half, levels in ((7.16, (5.82, 5.5, 5.2)), (5.56, (6.18,))):
            count = int(half * 2 / 0.86)
            for row, y in enumerate(levels):
                for i in range(count + row % 2):
                    x = -half + (i + 0.5 - 0.5 * (row % 2)) * half * 2 / count
                    if rng.random() < 0.05 or abs(x) > half + 0.01:
                        continue
                    tiles.append(box((half * 2 / count - 0.05, 0.36, 0.06), (x, y, half + 0.05 + 0.012 * row), rng.choice(tones), turn=(-9, 0, 0)))
        tiles.append(box((14.5, 0.1, 0.34), (0, 6.02, 7.05), "terracotta_light", bevel=0.04))
        tiles.append(box((11.3, 0.1, 0.34), (0, 6.3, 5.46), "terracotta_light", bevel=0.04))
        for i in range(-7, 8, 2):
            tiles.append(box((0.2, 0.2, 0.42), (i, 4.72, 8.24), "wood_honey", bevel=0))
        room.put("Roof_Crown", place(tiles, (0, 0, 0), (0, yaw, 0)))
    parts += [box((3.4, 0.32, 3.4), (0, 6.45, 0), "cream", bevel=0.05), box((3.6, 0.2, 3.6), (0, 7.38, 0), "wood_honey_dark", bevel=0.05),
              turned(((1.86, 0), (1.62, 0.12), (1.25, 0.38), (1.2, 0.41)), (0, 7.48, 0), "terracotta", sides=4, turn=(0, 45, 0)),
              ball(0.16, (0, 7.98, 0), "gold_sky"), box((2.6, 0.72, 2.6), (0, 6.95, 0), "amber", bevel=0, mat="emissive")]
    for yaw in (0, 90, 180, 270):
        bars = [box((0.16, 0.74, 0.16), (1.32, 6.95, 1.32), "wood_honey_dark")]
        bars += [box((0.08, 0.74, 0.08), (x, 6.95, 1.32), "wood_honey_dark", bevel=0.015) for x in (-0.45, 0.45)]
        bars.append(box((2.6, 0.08, 0.08), (0, 7.02, 1.32), "wood_honey_dark", bevel=0.015))
        parts += place(bars, (0, 0, 0), (0, yaw, 0))
    chimney = [box((1.36, 1.3, 1.36), (0, 0.65, 0), "terracotta_dark", bevel=0.05), box((1.55, 0.22, 1.55), (0, 1.35, 0), "cream_dark", bevel=0.05)]
    for x in (-0.34, 0.34):
        chimney.append(turned(((0.2, 0), (0.17, 0.3), (0.21, 0.32), (0.21, 0.37), (0.13, 0.37), (0.13, 0.3)), (x, 1.44, 0), "terracotta", sides=10))
    for yaw in (0, 90, 180, 270):
        bricks = [box((0.34, 0.15, 0.03), (x, y, 0.69), tone, bevel=0) for x, y, tone in
                  ((-0.4, 0.3, "terracotta"), (0.1, 0.5, "terracotta_light"), (0.42, 0.9, "terracotta"), (-0.2, 1.05, "coral_dark"))]
        chimney += place(bricks, (0, 0, 0), (0, yaw, 0))
    parts += sheets(5.4, 0.9, 6.334, ("terracotta_dark", "terracotta"), rng, hole=1.7)
    room.put("Roof_Crown", parts + place(chimney, (-4.8, 5.85, -4.8)))


def _outside(room):
    # Clear of the pillars of the shell, and where _walls has a blind.
    for x, z, yaw, wide in ((-6.0, 7.98, 0, 1.9), (6.0, 7.98, 0, 1.9), (-7.98, 5.6, 270, 2.0), (-7.98, -5.6, 270, 2.0),
                            (7.98, 5.6, 90, 2.0), (7.98, -5.6, 90, 2.0), (2.0, -7.98, 180, 2.2), (-2.0, -7.98, 180, 2.2)):
        room.put("Exterior_Windows", window((x, 2.9, z), wide, 1.5, (0, yaw, 0), "wood_honey_dark", "cream", "amber_light"))
        slats = [box((wide - 0.1, 0.1, 0.02), (0, 0.66 - i * 0.16, 0.055), "cream_light", bevel=0, turn=(24, 0, 2 * (i == 5))) for i in range(6)]
        room.put("Exterior_Windows", place(slats, (x, 2.9, z), (0, yaw, 0)))
    add_striped_awning(room.solid, (0, -8.0, 3.84), 4.5, 0.46, 180, "terracotta", "cream", "honey_wood_dark")
    cooler = [box((0.6, 0.65, 1.04), (0, 0, 0), "cream_dark", bevel=0.04)]
    cooler += [box((0.02, 0.05, 0.84), (-0.3, -0.2 + i * 0.1, 0), "tile_cold_dark", bevel=0) for i in range(5)]
    room.put("Exterior_Cooler", place(cooler, (-8.16, 2.205, 0)))


def _floor(room, rng):
    """Boards, and a rug that says how much the boss thought of themselves."""
    boards = {"wood_honey": [], "wood_honey_light": [], "wood_honey_dark": []}
    for i in range(25):
        x, z = -7.2 + i * 0.6, -WALL
        while z < WALL:
            length = min(rng.uniform(1.8, 4.2), WALL - z)
            if length > 0.3:
                tone = rng.choice(("wood_honey", "wood_honey", "wood_honey_light", "wood_honey_light", "wood_honey_dark"))
                boards[tone].append(square(x, z + length / 2, 0.575, length - 0.03))
            z += length
    room.put("Floor_Boards", [flat_shape(some, 0.007, tone) for tone, some in boards.items()])
    rug = []
    for wide, deep, top, tone in ((7.2, 8.4, 0.022, "indigo_dark"), (6.9, 8.1, 0.026, "gold_sky"), (6.76, 7.96, 0.03, "red_promo_dark"),
                                  (5.7, 6.9, 0.034, "gold_sky"), (5.6, 6.8, 0.038, "indigo")):
        rug.append(slab(rounded(wide, deep, 0.16, 2), top, (0, top / 2, -0.5), tone, bevel=0, turn=(-90, 0, 0)))
    diamonds, small = [], []
    for i in range(-3, 4):
        for side in (-1, 1):
            small.append(square(i * 0.86, -0.5 + side * 3.7, 0.3, 0.3, 45))
    for i in range(-4, 5):
        for side in (-1, 1):
            small.append(square(side * 3.1, -0.5 + i * 0.78, 0.3, 0.3, 45))
    for x, z in ((0, 2.1), (0, -3.1), (-1.9, -0.5), (1.9, -0.5)):
        diamonds.append(square(x, z, 0.95, 0.95, 45))
    rug.append(flat_shape(small, 0.034, "cream"))
    rug.append(flat_shape(diamonds, 0.042, "gold_sky"))
    rug.append(flat_shape([square(0.5 * (one[0][0] + one[2][0]), 0.5 * (one[0][1] + one[2][1]), 0.6, 0.6, 45) for one in diamonds], 0.045,
                          "red_promo_dark"))
    fringe = [square(-3.5 + i * 0.28, -0.5 + side * 4.3, 0.09, 0.26, rng.uniform(-9, 9)) for i in range(26) for side in (-1, 1)]
    rug.append(flat_shape(fringe, 0.012, "cream"))
    room.put("Rug", rug)
    # What fell out of the open drawers.
    sheets = [square(side * rng.uniform(4.2, 5.7), rng.choice((1.6, -2.4)) + rng.gauss(0, 0.7), 0.22, 0.3, rng.uniform(0, 180))
              for side in (-1, 1) for _ in range(15)]
    sheets += [square(rng.uniform(-4.4, -0.4), rng.uniform(-3.2, -1.6), 0.22, 0.3, rng.uniform(0, 180)) for _ in range(9)]
    room.dress([flat_shape(sheets[::2], 0.05, "cream_light"), flat_shape(sheets[1::2], 0.054, "cream")])


def _panels(room):
    """Wood up to the height of a hand, all around, and a rail over it."""
    for yaw, runs in ((0, ((-7.4, 7.4),)), (180, ((-7.4, -2.3), (2.3, 7.4))), (90, ((-7.4, 7.4),)), (270, ((-7.4, 7.4),))):
        parts = []
        for start, end in runs:
            length, middle = end - start, (start + end) / 2
            parts.append(box((length, 1.2, 0.02), (middle, 0.6, 0.045), "wood_honey", bevel=0))
            parts.append(box((length, 0.1, 0.1), (middle, 1.24, 0.05), "wood_honey_dark", bevel=0.025))
            parts.append(box((length, 0.2, 0.06), (middle, 0.1, 0.05), "wood_honey_dark", bevel=0))
            count = round(length / 1.05)
            for i in range(count):
                x = start + length * (i + 0.5) / count
                parts.append(box((length / count - 0.24, 0.76, 0.03), (x, 0.68, 0.055), "wood_honey_light", bevel=0))
        c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        room.put("Wall_Panels", place(parts, (-WALL * s, 0, -WALL * c), (0, yaw, 0)))


def _pedestal():
    """Of the altar: two steps of stone with a line of light between them."""
    parts = [slab(rounded(1.8, 1.8, 0.16, 2), 0.28, (0, 0.14, 0), "tile_cold", bevel=0.04, turn=(-90, 0, 0)),
             slab(rounded(1.36, 1.36, 0.14, 2), 0.05, (0, 0.3, 0), "indigo_light", bevel=0, turn=(-90, 0, 0), mat="emissive"),
             slab(rounded(1.42, 1.42, 0.14, 2), 0.28, (0, 0.46, 0), "indigo", bevel=0.03, turn=(-90, 0, 0)),
             slab(rounded(1.46, 1.46, 0.16, 2), 0.07, (0, 0.635, 0), "gold_sky", bevel=0.02, turn=(-90, 0, 0))]
    for yaw in (0, 90, 180, 270):
        side = [slab([(0, -0.1), (0.1, 0), (0, 0.1), (-0.1, 0)], 0.03, (x, 0.46, 0.715), "gold_sky", bevel=0.008) for x in (-0.42, 0, 0.42)]
        side.append(box((0.3, 0.1, 0.3), (0.72, 0.31, 0.72), "gold_sky", bevel=0.03))
        parts += place(side, (0, 0, 0), (0, yaw, 0))
    return parts


def _desk(rng):
    """The client stands at +z, and sees the best side of it."""
    parts = [slab(rounded(2.85, 1.48, 0.12, 3), 0.1, (0, 0.92, 0), "wood_honey", bevel=0.03, turn=(-90, 0, 0)),
             slab(rounded(2.62, 1.26, 0.06, 2), 0.02, (0, 0.968, 0), "gold_sky", bevel=0, turn=(-90, 0, 0)),
             slab(rounded(2.54, 1.18, 0.05, 2), 0.02, (0, 0.972, 0), "player_green_dark", bevel=0, turn=(-90, 0, 0)),
             box((2.6, 0.72, 0.1), (0, 0.48, 0.56), "wood_honey_dark", bevel=0.02)]
    for x in (-0.86, 0, 0.86):
        parts.append(box((0.74, 0.54, 0.05), (x, 0.5, 0.625), "wood_honey", bevel=0))
        parts.append(box((0.6, 0.4, 0.03), (x, 0.5, 0.655), "wood_honey_light", bevel=0))
    parts.append(slab([(0, -0.14), (0.12, 0), (0, 0.14), (-0.12, 0)], 0.04, (0, 0.5, 0.68), "gold_sky", bevel=0.01))
    for side in (-1, 1):
        parts.append(box((0.72, 0.78, 1.2), (side * 0.98, 0.47, 0), "wood_honey_dark", bevel=0.03))
        parts.append(box((0.8, 0.1, 1.32), (side * 0.98, 0.05, 0), "wood_honey", bevel=0.025))
        for i in range(3):
            parts.append(box((0.6, 0.2, 0.04), (side * 0.98, 0.25 + i * 0.235, -0.61), "wood_honey", bevel=0))
            parts.append(box((0.16, 0.035, 0.04), (side * 0.98, 0.25 + i * 0.235, -0.64), "gold_sky", bevel=0))
    # Low enough to see over, all within a hand of the top.
    lamp = [turned(((0.15, 0), (0.16, 0.02), (0.05, 0.05), (0.025, 0.08), (0.025, 0.34)), (0, 0, 0), "gold_sky", sides=12),
            turned(((0.1, 0), (0.1, 0.34)), (-0.17, 0.35, 0), "player_green", sides=12, turn=(0, 0, -90), scale=(1, 1, 1)),
            box((0.3, 0.02, 0.15), (0, 0.262, 0), "amber_light", bevel=0, mat="emissive")]
    parts += place(lamp, (0.98, 0.98, -0.1), (0, 14, 0))
    phone = [box((0.24, 0.09, 0.2), (0, 0.045, 0), "red_promo", bevel=0.025), rod(0.065, 0.03, (0, 0.1, 0.02), "cream_light", sides=12, bevel=0.006),
             box((0.3, 0.045, 0.06), (0, 0.15, -0.05), "red_promo_dark", bevel=0)]
    for side in (-1, 1):
        phone.append(ball(0.045, (side * 0.13, 0.13, -0.05), "red_promo_dark", sides=8, rings=5))
    parts += place(phone, (0.42, 0.98, -0.3), (0, 200, 0))
    for x, z, count, yaw in ((0.1, 0.22, 9, 12), (0.52, 0.26, 4, -20), (-0.28, -0.2, 2, 30)):
        parts += place(goods.papers(count, rng), (x, 0.98, z), (0, yaw, 0))
    mug = [turned(((0.05, 0), (0.055, 0.01), (0.055, 0.11), (0.045, 0.11), (0.045, 0.08)), (0, 0, 0), "cream_light", sides=10),
           tube([(0.05, 0.085, 0), (0.09, 0.08, 0), (0.09, 0.035, 0), (0.05, 0.03, 0)], 0.01, "cream_light", sides=5)]
    parts += place(mug, (1.2, 0.98, 0.34), (0, 50, 0))
    parts.append(slab([(-0.24, 0), (0.24, 0), (0.24, 0.1), (-0.24, 0.1)], 0.05, (-0.1, 0.98, 0.5), "gold_sky", bevel=0.008))
    return parts


def _chair():
    """A throne with wheels. Whoever sits looks at +z."""
    parts = [rod(0.05, 0.26, (0, 0.2, 0), "tile_cold_dark"),
             slab(rounded(0.78, 0.72, 0.14, 3), 0.1, (0, 0.38, 0), "wood_honey_dark", bevel=0.02, turn=(-90, 0, 0)),
             slab(rounded(0.72, 0.66, 0.16, 3), 0.18, (0, 0.5, 0.02), "red_promo", bevel=0.06, turn=(-90, 0, 0), rounds=2)]
    for i in range(5):
        foot = [box((0.06, 0.05, 0.34), (0, 0.1, 0.17), "tile_cold_dark"),
                ball(0.05, (0, 0.05, 0.33), "indigo_dark", sides=8, rings=5)]
        parts += place(foot, (0, 0, 0), (0, 72 * i, 0))
    back = [(-0.38, 0), (0.38, 0), (0.38, 0.72), (0.3, 0.86), (0.14, 0.93), (-0.14, 0.93), (-0.3, 0.86), (-0.38, 0.72)]
    rest = [slab(back, 0.1, (0, 0, -0.06), "wood_honey_dark", bevel=0.03),
            slab([(x * 0.84, 0.06 + y * 0.86) for x, y in back], 0.16, (0, 0, 0.03), "red_promo", bevel=0.05, rounds=2)]
    for across, up in ((-0.18, 0.28), (0.18, 0.28), (0, 0.44), (-0.18, 0.6), (0.18, 0.6)):
        rest.append(ball(0.03, (across, up, 0.115), "gold_sky", sides=8, rings=5))
    parts += place(rest, (0.15 * math.cos(0.2), 0.585, -0.36), (-5, 0, 0))
    for side in (-1, 1):
        parts.append(box((0.1, 0.07, 0.5), (side * 0.37, 0.78, 0.0), "wood_honey_dark", bevel=0.025))
        parts.append(box((0.07, 0.3, 0.07), (side * 0.37, 0.62, 0.18), "wood_honey_dark", bevel=0.02))
    return parts


def _cabinet(tone_index, out, rng):
    """Its face is at +z, 0.48 m from the middle. The second drawer from the top is out."""
    tone, face = (("mint_dark", "mint"), ("tile_cold_dark", "tile_cold"))[tone_index % 2]
    parts = [box((1.16, 1.62, 0.92), (0, 0.89, -0.02), tone, bevel=0.03), box((1.08, 0.1, 0.84), (0, 0.05, -0.02), "indigo_dark", bevel=0)]
    for i, y in enumerate((0.28, 0.66, 1.25, 1.55)):
        tall = (0.34, 0.34, 0.42, 0.16)[i]
        z = 0.455 + (out if i == 2 else 0.0)
        parts.append(box((1.0, tall, 0.045), (0, y, z), face, bevel=0))
        parts.append(box((0.26, 0.05, 0.05), (0, y - 0.04, z + 0.045), "gold_sky", bevel=0))
        parts.append(box((0.24, 0.08, 0.012), (0, y + 0.05, z + 0.026), "cream_light", bevel=0))
    for side in (-1, 1):
        parts.append(box((0.03, 0.34, out), (side * 0.47, 1.25, 0.44 + out / 2), face, bevel=0))
    for i in range(int(out / 0.055)):
        parts.append(box((rng.uniform(0.8, 0.88), rng.uniform(0.34, 0.42), 0.02), (rng.uniform(-0.03, 0.03), 1.25, 0.47 + i * 0.055),
                         rng.choice(("cream_light", "cream", "wood_honey_light", "yellow_market")), bevel=0, turn=(rng.uniform(-8, 8), 0, rng.uniform(-3, 3))))
    for x in (-0.33, 0.1):
        if rng.random() < 0.55:
            parts += place(goods.file_box(rng.choice(("wood_honey_light", "terracotta", "indigo", "coral"))), (x, 1.7, -0.05), (0, rng.uniform(80, 100), 0))
        elif rng.random() < 0.6:
            parts += place(goods.papers(rng.randint(4, 12), rng), (x, 1.7, 0), (0, rng.uniform(-20, 20), 0))
    return parts


def _vault():
    """Its door faces +z: whatever is behind it still glows through the gap."""
    parts = [box((2.4, 2.62, 1.66), (0, 1.39, -0.1), "indigo_dark", bevel=0.07, rounds=2), box((2.3, 0.12, 1.7), (0, 0.06, -0.08), "tile_cold_dark", bevel=0.03),
             slab(rounded(2.2, 2.4, 0.2, 3), 0.12, (0, 1.38, 0.76), "tile_cold_dark", bevel=0.03),
             _disc(1.02, 0.06, 0.82, "amber", "emissive", 28), _disc(0.95, 0.12, 0.85, "tile_cold", "matte", 28),
             _disc(0.8, 0.05, 0.92, "gold_sky", "matte", 28), _disc(0.74, 0.07, 0.93, "tile_cold_light", "matte", 28)]
    for i in range(12):
        angle = math.tau * i / 12
        parts.append(rod(0.05, 0.06, (0.87 * math.cos(angle), 1.38 + 0.87 * math.sin(angle), 0.92), "gold_sky", sides=8, bevel=0, turn=(90, 0, 0)))
    wheel = [tube([(0.4 * math.cos(math.tau * i / 18), 0.4 * math.sin(math.tau * i / 18), 0) for i in range(18)], 0.045, "gold_sky", sides=7,
                  closed=True), ball(0.12, (0, 0, 0.02), "gold_sky", sides=12, rings=7, scale=(1, 1, 0.7))]
    for i in range(5):
        angle = math.tau * i / 5 + 0.3
        wheel.append(tube([(0, 0, 0), (0.52 * math.cos(angle), 0.52 * math.sin(angle), 0)], 0.028, "gold_sky", sides=6))
        wheel.append(ball(0.055, (0.54 * math.cos(angle), 0.54 * math.sin(angle), 0), "red_promo", sides=8, rings=6))
    parts += place(wheel, (0, 1.38, 1.06))
    for y in (0.78, 1.98):
        parts.append(rod(0.09, 0.42, (-1.04, y, 0.88), "gold_sky", sides=10))
        parts.append(box((0.36, 0.16, 0.07), (-0.86, y, 0.93), "tile_cold_dark", bevel=0.02))
    for x in (-1.0, 1.0):
        for y in (0.28, 2.48):
            parts.append(ball(0.05, (x, y, 0.83), "gold_sky", sides=8, rings=5, scale=(1, 1, 0.6)))
    # Three lamps that say it is locked.
    for i, tone in enumerate(("coral", "coral", "acid_green")):
        parts.append(ball(0.05, (0.62 + i * 0.16, 2.5, 0.83), tone, sides=8, rings=6, mat="emissive"))
    return parts


def _disc(radius, depth, z, tone, mat, sides):
    edge = min(0.03, depth / 3)
    return turned(((radius, 0), (radius, depth - edge), (radius - edge, depth)), (0, 1.38, z - depth / 2), tone, sides=sides, turn=(90, 0, 0), mat=mat)


def _plant(room, rng):
    """As tall as its collider: a bush in the middle, and the leaves around it are only looks."""
    at = (-6.2, 0, -6.2)
    room.put("Plant", place([turned(((0.3, 0), (0.33, 0.03), (0.42, 0.52), (0.45, 0.54), (0.45, 0.66), (0.38, 0.66), (0.37, 0.58)), (0, 0, 0), "terracotta",
                                    sides=14),
                             turned(((0.12, 0.55), (0.34, 0.74), (0.43, 1.0), (0.4, 1.28), (0.24, 1.52), (0.06, 1.62)), (0, 0, 0), "player_green_dark", sides=12)], at))
    for i in range(20):
        row = i // 7
        long = (0.72, 0.66, 0.55)[row] * rng.uniform(0.85, 1.1)
        blade = leaf((0, 0.95 + row * 0.27, (0.34, 0.3, 0.12)[row]), long, 0.34, ("player_green", "player_green_light", "player_green_dark")[i % 3],
                     (180 - (72, 50, 22)[row], 0, 0), 0.22)
        room.dress(place(blade, at, (0, i * 360 / 7 + row * 26 + rng.uniform(-9, 9), 0)))


def _walls(room, rng):
    for side, yaw in ((-1, 90), (1, 270)):
        for z in (-5.6, 5.6):
            room.dress(place(_blind(2.0, 1.3, rng), (side * WALL, 2.95, z), (0, yaw, 0)))
        room.dress(place(_blind(1.9, 1.3, rng), (side * 5.9, 2.95, WALL), (0, 180, 0)))
    # The worker of the month, four times, over the cabinets to the west.
    faces = (_wizard("indigo", "cream_light"), _wizard("red_promo", "terracotta"), _pigeon(), [])
    for i, face in enumerate(faces):
        frame = [box((0.72, 0.94, 0.05), (0, 0, 0.03), "gold_sky", bevel=0), box((0.6, 0.82, 0.02), (0, 0, 0.055), ("mint", "yellow_market", "coral", "cream_dark")[i], bevel=0)]
        room.dress(place(frame + face, (-WALL, 2.78 - 0.05 * (i == 3), 1.65 - i * 1.0), (0, 90, 9 if i == 3 else rng.uniform(-3, 3))))
    room.dress(place(_evidence(rng), (-3.3, 2.38, -WALL)))
    clock = [rod(0.42, 0.07, (0, 0, 0.04), "wood_honey_dark", sides=20, turn=(90, 0, 0)), rod(0.36, 0.02, (0, 0, 0.08), "cream_light", sides=20, bevel=0, turn=(90, 0, 0)),
             box((0.035, 0.2, 0.012), (-0.06, 0.06, 0.1), "indigo_dark", bevel=0, turn=(0, 0, 48)), box((0.025, 0.29, 0.012), (0.1, 0.09, 0.104), "indigo_dark", bevel=0, turn=(0, 0, -50))]
    for i in range(12):
        angle = math.tau * i / 12
        clock.append(box((0.022, 0.06, 0.01), (0.31 * math.cos(angle), 0.31 * math.sin(angle), 0.092), "indigo_dark", bevel=0, turn=(0, 0, math.degrees(angle) - 90)))
    room.dress(place(clock, (WALL, 3.1, 0), (0, 270, 4)))
    for x, length in ((7.1, 2.4), (6.6, 1.2), (-6.95, 1.5)):
        room.dress(vine((x, 4.62, 7.3), length, rng, (0, 180, 0)))


def _blind(wide, tall, rng):
    """A window from the inside: day comes between the slats, and some of them gave up."""
    parts = [box((wide, tall, 0.02), (0, 0, 0.015), "amber_light", bevel=0, mat="emissive"), box((wide + 0.2, 0.14, 0.14), (0, tall / 2 + 0.05, 0.07), "wood_honey_dark", bevel=0.03),
             box((wide + 0.3, 0.08, 0.2), (0, -tall / 2 - 0.05, 0.1), "wood_honey_dark", bevel=0.025)]
    for side in (-1, 1):
        parts.append(box((0.1, tall, 0.09), (side * (wide / 2 + 0.03), 0, 0.045), "wood_honey_dark", bevel=0))
        parts.append(tube([(side * wide * 0.3, tall / 2, 0.09), (side * wide * 0.3, -tall / 2 + 0.06, 0.09)], 0.008, "cream_dark", sides=3))
    count = int(tall / 0.125)
    for i in range(count):
        fell = rng.uniform(-7, 7) if rng.random() < 0.2 else 0.0
        parts.append(box((wide - 0.06, 0.1, 0.014), (0, tall / 2 - 0.08 - i * 0.125, 0.075), "cream" if i % 2 else "cream_light", bevel=0, turn=(26, 0, fell)))
    return parts


def _wizard(hat, beard):
    return [slab([(-0.17, -0.3), (0.17, -0.3), (0.13, -0.05), (-0.13, -0.05)], 0.02, (0, -0.06, 0.075), hat, bevel=0),
            rod(0.12, 0.02, (0, -0.02, 0.085), "coral_light", sides=12, bevel=0, turn=(90, 0, 0)),
            slab([(0, -0.24), (0.13, -0.06), (0.1, 0.0), (-0.1, 0.0), (-0.13, -0.06)], 0.02, (0, -0.02, 0.095), beard, bevel=0),
            slab(rounded(0.4, 0.06, 0.028, 2), 0.02, (0, 0.07, 0.1), hat, bevel=0),
            slab([(-0.13, 0), (0.13, 0), (0.03, 0.2), (0.08, 0.27), (-0.02, 0.24)], 0.02, (0, 0.08, 0.098), hat, bevel=0),
            ball(0.032, (0, -0.025, 0.11), "coral", sides=8, rings=5, scale=(1, 1, 0.5))]


def _pigeon():
    """The worker of the month of the last month there was."""
    return [slab([(-0.2, -0.3), (0.2, -0.3), (0.18, -0.12), (0.08, 0.02), (-0.08, 0.02), (-0.18, -0.12)], 0.02, (0, -0.06, 0.075), "tile_cold_dark", bevel=0),
            rod(0.13, 0.02, (0, 0.05, 0.085), "tile_cold", sides=12, bevel=0, turn=(90, 0, 0)),
            slab([(0, -0.07), (0.05, 0.02), (-0.05, 0.02)], 0.02, (0, 0.02, 0.1), "yellow_market", bevel=0),
            rod(0.032, 0.012, (-0.06, 0.09, 0.1), "red_promo", sides=8, bevel=0, turn=(90, 0, 0)), rod(0.032, 0.012, (0.06, 0.09, 0.1), "red_promo", sides=8, bevel=0, turn=(90, 0, 0)),
            slab([(-0.06, -0.02), (0, 0.02), (0.06, -0.02), (0.06, 0.05), (0, 0.01), (-0.06, 0.05)], 0.02, (0, -0.13, 0.09), "red_promo", bevel=0)]


def _evidence(rng):
    """A board of cork: somebody was close to finding out who ate the pancakes."""
    parts = [box((3.1, 1.5, 0.05), (0, 0, 0.03), "wood_honey_light", bevel=0)]
    for side in (-1, 1):
        parts.append(box((3.24, 0.1, 0.09), (0, side * 0.75, 0.045), "wood_honey_dark", bevel=0.02))
        parts.append(box((0.1, 1.5, 0.09), (side * 1.57, 0, 0.045), "wood_honey_dark", bevel=0.02))
    pins = []
    for i, (x, y, wide, tall, tone) in enumerate(((-1.2, 0.35, 0.4, 0.46, "cream_light"), (-0.6, -0.28, 0.34, 0.44, "yellow_market_light"), (-0.05, 0.4, 0.5, 0.38, "cream_light"),
                                                  (0.08, -0.36, 0.3, 0.3, "coral_light"), (0.62, 0.0, 0.36, 0.46, "cream"), (1.16, 0.4, 0.4, 0.34, "mint_light"),
                                                  (1.18, -0.34, 0.42, 0.44, "cream_light"), (-1.2, -0.38, 0.36, 0.3, "mint_light"))):
        lean = rng.uniform(-9, 9)
        sheet = [box((wide, tall, 0.012), (0, 0, 0), tone, bevel=0)]
        if i % 2 == 0:
            sheet.append(box((wide * 0.8, tall * 0.56, 0.01), (0, tall * 0.1, 0.006), ("indigo_light", "tile_cold", "terracotta", "indigo")[i // 2], bevel=0))
        else:
            sheet += [box((wide * (0.74 - 0.2 * (k == 2)), 0.02, 0.008), (0, tall * 0.2 - k * 0.07, 0.006), "indigo_dark", bevel=0) for k in range(3)]
        parts += place(sheet, (x, y, 0.064), (0, 0, lean))
        pins.append((x, y + tall * 0.42, 0.09))
        parts.append(ball(0.028, pins[-1], "red_promo", sides=7, rings=5))
    for a, b in ((0, 2), (2, 4), (4, 1), (1, 3), (3, 6), (6, 5), (5, 2), (7, 1), (4, 6)):
        parts.append(tube(sag(pins[a], pins[b], 0.03, 3), 0.008, "red_promo", sides=4))
    parts.append(letters("?", 0.3, (0.64, -0.02, 0.085), "red_promo", depth=0.012))
    return parts


def _ceiling(room, rng):
    fan = [rod(0.035, 0.34, (0, -0.17, 0), "gold_sky", sides=8, bevel=0), turned(((0.1, 0), (0.17, 0.05), (0.17, 0.14), (0.08, 0.2)), (0, -0.5, 0), "wood_honey_dark", sides=14),
           ball(0.15, (0, -0.55, 0), "amber_light", sides=12, rings=8, scale=(1, 0.75, 1), mat="emissive")]
    for i in range(5):
        fan += place([box((0.2, 0.03, 1.15), (0, -0.4, 0.86), "wood_honey", bevel=0, turn=(0, 0, 11)), box((0.07, 0.025, 0.3), (0, -0.4, 0.24), "gold_sky", bevel=0)],
                     (0, 0, 0), (0, 72 * i + 10, -2 if i == 2 else 0))
    room.dress(place(fan, (0, 4.5, 1.6)))
    # The one of the desk hangs under the line from the door to the sign of the sector.
    for x, z, drop in ((-2.3, -3.9, 1.6), (3.2, -3.6, 0.75), (-3.4, 4.9, 0.8), (3.4, 4.9, 0.8)):
        lamp = [tube([(0, 0, 0), (0, -drop, 0)], 0.012, "indigo_dark", sides=4), rod(0.07, 0.05, (0, -0.025, 0), "gold_sky", sides=10),
                turned(((0.34, 0), (0.33, 0.03), (0.2, 0.17), (0.07, 0.22), (0.05, 0.3)), (0, -drop - 0.22, 0), "player_green_dark", sides=16),
                ball(0.1, (0, -drop - 0.2, 0), "amber_light", sides=10, rings=7, mat="emissive")]
        room.dress(place(lamp, (x, 4.5, z), (0, 0, rng.uniform(-2, 2))))
