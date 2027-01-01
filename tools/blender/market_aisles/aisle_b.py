"""Module 4, aisle B, drinks and the fruit market. Its landmark is the pyramid of cans on offer."""

import math

from kit import ball, box, rod, slab, tube, turned

import build_modules_batch as market
from goods import decal, frame, moved
from shelving import cooler, gondola, stock_cooler, stock_gondola
from shell import Room

SODA = ["soda_red", "soda_orange", "soda_lime", "water"]
CARTONS = ["milk", "juice"]
SNACKS = ["chips_red", "chips_mint", "crackers"]
ISLAND = (-1.5, 0)


def build():
    room = Room(104, ("North", "South", "East"), "yellow_market")
    room.tiles([(-8, -8, 8, 8)], "cream_dark", "cream")
    market._build_floor_slab(room.floor, room.cliff, tone="cream_dark", trim="tile_cold_dark", underside_seed=104)
    moved(room.floor[1:2], frame((0, -0.012, 0)))
    _roof(room)
    for z in (-4.4, 0, 4.4):
        where = frame((-6.74, 0, z), (0, 90, 0))
        cabinet, panes = cooler(3.84, 1.28, 2.65)
        room.fittings += moved(cabinet, where)
        room.glass += moved(panes, where)
        stock_cooler(room.stock, (CARTONS + ["water"], SODA, SODA, CARTONS + ["can_yellow"]), 3.84, where, full=0.39)
    for z in (-4.4, 4.4):
        where = frame((4.4, 0, z), (0, 90, 0))
        room.fittings += moved(gondola(room.rng, 3.6, "cream_dark", "mint_dark"), where)
        stock_gondola(room.stock, (["case", "can_big_mint"], SNACKS + ["juice"], SODA, SNACKS), 3.6, where, full=0.48)
        _fruit_bin(room, (-3.8, z), ("apple", "orange") if z < 0 else ("lemon", "melon"))
    _island(room)
    for x, z, name in ((1.1, 1.9, "soda_orange"), (0.9, -4.6, "can_red"), (-4.4, 2.5, "orange"), (2.4, -6.7, "chips_red"),
                       (6.4, 2.6, "water"), (-2.2, -5.6, "apple"), (-5.3, -3.0, "lemon"), (6.9, -2.6, "can_green")):
        room.stock.scatter(name, (x, 0.075, z), (90 if name not in ("orange", "apple", "lemon") else 0,
                                                 room.rng.uniform(0, 360), 0))
    room.save("module_04_aisle_b", "AisleB", roof="RoofDuctsAndHVAC")


def _island(room):
    """Three steps of cans, as the colliders go, and the pole with the boards of the offer."""
    x, z = ISLAND
    steps = ((1.85, 0.0, 0.36, "red_promo", "can_big", 18), (1.28, 0.36, 0.77, "yellow_market", "can_big_mint", 12),
             (0.74, 0.77, 1.2, "red_promo", "can_big", 6))
    for radius, low, high, tone, name, count in steps:
        room.fittings.append(turned(((radius - 0.05, low), (radius, low + 0.05), (radius, high - 0.06),
                                     (radius - 0.05, high)), (x, 0, z), tone, sides=24))
        room.fittings.append(turned(((radius + 0.012, high - 0.14), (radius + 0.012, high - 0.08)), (x, 0, z),
                                    "cream_light", sides=24))
        for k in range(count):
            if name == "can_big" and count == 18 and k in (4, 5, 11):
                continue
            angle = math.tau * (k + 0.5) / count
            r = radius - 0.25
            room.stock.scatter(name, (x + r * math.cos(angle), high, z + r * math.sin(angle)),
                               (0, room.rng.uniform(0, 360), 0))
    for k in range(3):
        room.stock.scatter("can_big_mint", (x + 0.17 * math.cos(k * math.tau / 3), 1.53, z + 0.17 * math.sin(k * math.tau / 3)))
    room.fittings.append(rod(0.07, 1.4, (x, 1.86, z), "gold_sky", sides=10, mat="metal"))
    room.fittings.append(turned(((0.5, 2.4), (0.86, 2.5), (0.9, 2.56), (0.9, 2.78), (0.84, 2.84), (0.3, 2.9)), (x, 0, z),
                                "yellow_market_light", sides=16))
    for k in range(12):
        # Bulbs around the crown.
        angle = math.tau * (k + 0.5) / 12
        room.fittings.append(ball(0.045, (x + 0.9 * math.cos(angle), 2.67, z + 0.9 * math.sin(angle)),
                                  "amber_light" if k % 5 else "tile_cold", sides=5, rings=3,
                                  mat="emissive_warm" if k % 5 else "matte"))
    star = [((0.3 if k % 2 == 0 else 0.14) * math.cos(math.pi / 2 + math.tau * k / 10),
             (0.3 if k % 2 == 0 else 0.14) * math.sin(math.pi / 2 + math.tau * k / 10)) for k in range(10)]
    room.fittings.append(slab(star, 0.1, (x, 3.1, z), "gold_sky", bevel=0.03, turn=(0, 45, 0)))


def _fruit_bin(room, at, kinds):
    """A crate of boards with the fruit heaped up, and a smaller one on top of the heap."""
    x, z = at
    rng, stock = room.rng, room.stock
    parts = [box((1.29, 0.5, 1.04), (0, 0.33, 0), "wood_honey_dark", bevel=0.01)]
    for side in (-1, 1):
        for k in range(3):
            y = 0.17 + k * 0.235
            parts.append(box((1.35, 0.19, 0.04), (0, y, side * 0.53), "wood_honey_light" if k % 2 else "wood_honey", bevel=0.01))
            parts.append(box((0.04, 0.19, 1.04), (side * 0.655, y, 0), "wood_honey_light" if k % 2 else "wood_honey", bevel=0.01))
        for end in (-1, 1):
            parts.append(box((0.08, 0.78, 0.08), (side * 0.63, 0.39, end * 0.51), "wood_honey_dark", bevel=0.012))
        parts.append(decal((0.6, 0.2), (0, 0.41, side * 0.556), "cream_light", turn=(0, 0 if side > 0 else 180, 0)))
    room.fittings += moved(parts, frame((x, 0, z)))
    small = [box((0.62, 0.04, 0.55), (0, 0.75, 0), "wood_honey", bevel=0.01)]
    for side in (-1, 1):
        small.append(box((0.62, 0.3, 0.035), (0, 0.9, side * 0.26), "wood_honey_light", bevel=0.01))
        small.append(box((0.035, 0.3, 0.5), (side * 0.295, 0.9, 0), "wood_honey_light", bevel=0.01))
    room.fittings += moved(small, frame((x, 0, z), (0, 11, 0)))
    for k in range(4):
        for j in range(3):
            here = frame((x, 0.9, z), (0, 11, 0)) @ frame(((k - 1.5) * 0.14, rng.uniform(0, 0.07), (j - 1) * 0.16))
            if kinds[0] != "melon":
                stock.put(kinds[0], here @ frame((0, 0, 0), (0, rng.uniform(0, 360), 0)))
    far = 0.19 if kinds[1] != "melon" else 0.36
    for i in range(int(1.24 / far)):
        for j in range(int(1.0 / far)):
            dx, dz = (i + 0.5) * far - 0.62, (j + 0.5) * far - 0.5
            if max(abs(dx) / 0.4, abs(dz) / 0.36) > 1 and rng.random() < 0.9:
                stock.scatter(kinds[1], (x + dx, 0.57 + rng.uniform(0, 0.05), z + dz), (0, rng.uniform(0, 360), 0))


def _roof(room):
    roof = room.roof
    for x in (-5.2, 0, 5.2):
        roof.append(box((0.36, 0.32, 15.4), (x, 5.14, 0), "tile_cold_dark", rounds=2))
    roof.append(box((0.85, 0.55, 13.8), (-3.2, 4.65, 0), "tile_cold", bevel=0.05, rounds=2))
    for k in range(7):
        # The joints of the duct, and its mouths.
        roof.append(box((0.91, 0.61, 0.09), (-3.2, 4.65, (k - 3) * 2.2), "tile_cold_light", bevel=0.02))
    for z in (-5.5, -1.1, 3.3):
        for k in range(3):
            roof.append(box((0.03, 0.05, 0.8), (-2.77, 4.53 + k * 0.12, z), "tile_cold_dark", bevel=0.0, turn=(0, 0, 25)))
    roof.append(box((6.5, 0.25, 15.6), (-4.5, 5.15, 0), "tile_cold_dark", rounds=2))
    roof.append(box((5.5, 0.25, 15.6), (5.0, 5.15, 0), "tile_cold_dark", rounds=2))
    market._build_torn_skylight_trusses(roof, -1.5, 2.5, -5.0, 5.0, z_roof=5.15, prefix="aisleb_sky")
    market._build_rooftop_hvac(roof, (-4.8, 4.6, 5.28), prefix="b_hvac")
    for z in (-4.8, 4.8):
        roof.append(rod(0.45, 0.28, (5.2, 5.42, z), "tile_cold", sides=12, bevel=0.015, mat="metal", rounds=2))
        roof.append(rod(0.52, 0.36, (5.2, 5.72, z), "tile_cold_light", sides=12, bevel=0.02, top=0.3, mat="metal", rounds=2))
    room.hung([(-3.6, 3.9, 4.55), (-4.05, 3.88, -4.3), (-2.72, 4.34, 4.0), (-3.4, 4.2, -4.0),
               (4.68, 3.12, 4.55), (5.2, 3.1, -4.1), (3.78, 3.66, 3.95), (4.56, 3.44, -3.75)])
    for side in (-1, 1):
        x = 0.5 + side * 2.1
        roof.append(tube([(x, 5.27, -2.55), (0.5 + side * 1.7, 5.85, -2.55), (0.4 + side * 1.05, 6.52, -2.55)], 0.035,
                         "tile_cold", mat="metal"))
    for z in (-5.6, 5.6):
        room.lamp((3.6, 4.74, z), 90)
    room.lamp((4.6, 4.74, 0), 0, lit=False, fallen=34)
    room.lamp((-5.9, 4.74, 2.3), 0)
    room.lamp((-5.9, 4.74, -2.3), 0)
    for x in (-0.7, 1.7):
        roof.append(tube([(x, 4.26, 0), (x, 4.9, 0)], 0.02, "tile_cold_dark", sides=5))
    for z in (1.6, 3.8):
        roof.append(tube([(-2.45, 3.92, z), (-2.9, 4.4, z)], 0.02, "tile_cold_dark", sides=5))
