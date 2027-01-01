"""Module 3, aisle A, the groceries. Its landmark is the shelf that the Rift swallowed halfway."""

import math

from kit import box, slab, tube
from mathutils import Matrix

import build_modules_batch as market
from goods import decal, frame, moved, retone
from shelving import gondola, rack, stock_gondola, stock_rack
from shell import Room

CEREAL = ["cereal_red", "cereal_yellow", "cereal_mint", "crackers"]
CANS = ["can_red", "can_green", "can_yellow", "jam", "pickles"]
BULK = ["can_big", "can_big_mint", "flour", "rice"]
## GondolaFallenBaseShape of the scene, whose middle is 0.11 m over the foot.
FALLEN = Matrix(((0.97809, -0.16406, -0.12818, 4.28), (0.0, 0.61567, -0.788, 0.62), (0.2082, 0.77073, 0.60218, 0.58),
                 (0, 0, 0, 1))) @ Matrix.Translation((0, -0.11, 0))
## The SpilledBox shapes: where, and how they are turned.
SPILLED = (((3.1, -1.8), 68), ((2.9, 1.3), 22), ((2.2, -0.6), 44), ((2.6, -3.0), 1), ((1.9, 0.8), 24), ((2.4, 2.2), 0))


def build():
    room = Room(103, ("North", "South"), "red_promo")
    room.tiles([(-8, -8, 8, 8)], "tile_cold_light", "mint_light")
    market._build_floor_slab(room.floor, room.cliff, tone="tile_cold", trim="tile_cold_dark", underside_seed=103)
    moved(room.floor[1:2], frame((0, -0.012, 0)))
    _roof(room)
    _standing_shelves(room)
    _fallen_shelf(room)
    _floor_things(room)
    room.save("module_03_aisle_a", "AisleA")


def _standing_shelves(room):
    stock = room.stock
    for z, long in ((-2.2, 5.2), (4.0, 4.4)):
        where = frame((-4.4, 0, z))
        room.fittings += moved(gondola(room.rng, long, "mint_light", "red_promo"), where)
        stock_gondola(stock, (BULK, CEREAL, CANS, CEREAL + CANS), long, where, full=0.5)
    for side in (-1, 1):
        where = frame((side * 6.85, 0, 0), (0, -side * 90, 0))
        room.fittings += moved(rack(room.rng, 11.2, "mint_light", "red_promo"), where)
        stock_rack(stock, (["case", "rice", "flour"], ["case", "can_big", "flour"], ["roll", "case", "can_big_mint"],
                           ["roll", "case"]), 11.2, where, full=0.36)


def _fallen_shelf(room):
    """It stands on its end in a hole of the floor, and what it sold slid down to there."""
    stock, rng = room.stock, room.rng
    room.fittings += moved(gondola(rng, 7.2, "mint_light", "red_promo", cut=2.9), FALLEN)
    stock_gondola(stock, (["rice"], CEREAL, CANS, CEREAL), 7.2, FALLEN, full=0.2, sides=(1,), least_y=0.5, fallen=0.5)
    for i in range(15):
        # A ring around where the shelf goes through the floor.
        angle = math.tau * (i + rng.uniform(-0.25, 0.25)) / 15
        x, z = 4.15 + 0.98 * math.cos(angle), 2.3 + 1.72 * math.sin(angle)
        wide = rng.uniform(0.34, 0.6)
        piece = slab([(-wide * 0.5, -wide * 0.34), (wide * 0.42, -wide * 0.44), (wide * 0.52, wide * 0.2),
                      (-wide * 0.1, wide * 0.5)], 0.1, (x, 0.07, z), rng.choice(("mint_light", "tile_cold_light")),
                     bevel=0.02, turn=(-90 + rng.uniform(12, 34) * math.sin(angle), 0, rng.uniform(-24, 24)))
        room.fittings.append(piece)
    for _ in range(20):
        x, z = rng.uniform(3.2, 4.9), rng.uniform(0.9, 3.9)
        name = rng.choice(CEREAL + CANS)
        stock.scatter(name, (x, 0.1, z), (rng.choice((90, -90, 78)), rng.uniform(0, 360), 0))


def _floor_things(room):
    stock, rng = room.stock, room.rng
    for i, ((x, z), turn) in enumerate(SPILLED):
        where = frame((x, 0, z), (0, turn, 0))
        if i % 3 == 0:
            stock.put("case", where)
        elif i % 3 == 1:
            stock.put("cereal_red", where @ frame((-0.1, 0.06, 0.02), (-90, 12, 0)))
            stock.put("cereal_yellow", where @ frame((0.1, 0.16, 0.05), (-84, -38, 0)))
            stock.put("can_green", where @ frame((0.24, 0.075, 0.1), (90, 30, 0)))
        else:
            for k, name in enumerate(("can_red", "can_yellow", "can_red")):
                stock.put(name, where @ frame((-0.15 + k * 0.17, 0, 0.03 * (-1) ** k)))
            stock.put("can_green", where @ frame((0.02, 0.2, 0), (0, 40, 0)))
    for x, z, name in ((1.2, -1.6, "can_red"), (0.7, 1.4, "can_yellow"), (1.5, 3.6, "jam"), (-2.9, 1.0, "cereal_mint"),
                       (-5.8, -0.4, "can_green"), (1.0, -5.2, "roll"), (3.0, 4.4, "crackers")):
        wide = 0.1 if "cereal" in name else 0.15
        stock.scatter(name, (x, wide / 2, z), (90, rng.uniform(0, 360), 0))

    sign = []
    for side in (-1, 1):
        face = [box((0.46, 0.7, 0.035), (0, 0.35, 0), "yellow_market", bevel=0.014, rounds=2),
                slab([(-0.16, 0), (0.16, 0), (0, 0.28)], 0.012, (0, 0.27, 0.02), "indigo_dark", bevel=0.004),
                box((0.032, 0.1, 0.01), (0, 0.4, 0.029), "yellow_market_light", bevel=0.0),
                box((0.034, 0.03, 0.01), (0, 0.325, 0.029), "yellow_market_light", bevel=0.0),
                decal((0.34, 0.07), (0, 0.16, 0.02), "indigo_dark")]
        sign += moved(face, frame((0, 0, side * 0.15), (0, 0 if side > 0 else 180, 0)) @ frame(turn=(-12, 0, 0)))
    room.fittings += moved(sign, frame((-1.45, 0, 2.5), (0, 17, 0)))

    where = frame((4.8, 0, -5.2))
    pallet = [box((1.35, 0.045, 0.2), (0, 0.118, (k - 2) * 0.25), "wood_honey", bevel=0.01) for k in range(5)]
    pallet += [box((0.12, 0.095, 1.18), (k * 0.58, 0.048, 0), "wood_honey_dark", bevel=0.01) for k in (-1, 0, 1)]
    room.fittings += moved(pallet, where)
    stock.put("case_big", where @ frame((0, 0.14, 0), (0, 11, 0)))
    stock.put("case", where @ frame((0.46, 0.14, 0.36), (0, -8, 0)))


def _roof(room):
    roof = room.roof
    for z in (-5.8, 5.8):
        roof.append(box((16.0, 0.32, 4.4), (0, 5.16, z), "tile_cold_dark", rounds=2))
        for x in range(-7, 8, 2):
            roof.append(box((0.28, 0.12, 4.2), (x, 5.36, z), "tile_cold", bevel=0.012))
    for x in (-5.7, 5.7):
        roof.append(box((4.6, 0.32, 7.2), (x, 5.16, 0), "tile_cold_dark", rounds=2))
    market._build_torn_skylight_trusses(roof, -3.4, 3.4, -3.6, 3.6, z_roof=5.16, prefix="aislea_sky")
    market._build_rooftop_hvac(roof, (-5.4, -5.6, 5.32), prefix="a_hvac1")
    market._build_rooftop_hvac(roof, (5.4, 5.6, 5.32), prefix="a_hvac2")
    room.hung([(-4.52, 3.54, 2.8), (-5.0, 3.38, -2.6), (-5.35, 3.08, 3.25), (-5.64, 3.06, -2.8),
               (5.55, 2.66, 3.25), (5.94, 2.66, -2.65), (4.68, 3.2, 2.65), (5.35, 2.98, -2.35)])
    for x in (-1.9, 0.1, 1.9):
        # What is left of the ribs of the roof still holds the sheet that was torn up.
        roof.append(tube([(x, 5.3, -3.75), (x, 5.42, -3.1), (x + 0.04, 6.0, -2.1), (x + 0.06, 6.16, -1.45)], 0.035,
                         "tile_cold", mat="metal"))
    for x in (-5.5, 5.5):
        room.lamp((x, 4.72, 4.9), 90)
    room.lamp((-2.0, 4.72, -5.6), 90)
    room.lamp((2.3, 4.72, -5.6), 90, lit=False, fallen=38)
    room.lamp((-5.5, 4.72, -5.0), 90, lit=False)
    for x in (-1.2, 1.2):
        roof.append(tube([(x, 4.24, 0), (x, 4.9, 0)], 0.02, "tile_cold_dark", sides=5))
