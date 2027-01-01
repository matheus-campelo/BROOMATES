"""Module 10: the loading dock, whose last step is the sky."""

import math
import random

from kit import ball, rod, sag, slab, tube, turned
from toy_helpers import add_room_shell

import goods
from room import Room, arrow, box, crack, flat_shape, place, ribbon, sheets, square, tube_lamp, tuft, vine

WALL = 7.5
TOP = 0.76
RAMP = 14.5


def build():
    rng = random.Random(1010)
    room = Room("module_10_loading_dock")
    add_room_shell(room.solid, connectors={"South", "West"}, floor_color="cold_tile", wall_color="cold_tile_light", trim_color="terracotta_dark",
                   stripe_color="yellow", roof_mode="solid", open_walls={"North"})
    _bay(room)
    _canopy(room)
    _roof(room, rng)
    _platform(room, rng)
    _cargo(room, rng)
    _crane(room, rng)
    _floor(room, rng)
    _walls(room, rng)
    for x, z, turn in ((-5.6, 3.6, 90), (5.6, 3.6, 90), (0, 5.2, 0), (0, -2.6, 0)):
        room.dress(tube_lamp((x, 4.5 if x else 4.42, z), 2.2, (0, turn, 0)))
    room.save()


def _hazard(length, tall, at, turn=(0, 0, 0), step=0.34):
    """Slanted stripes of yellow and dark on a strip whose face is +z."""
    dark = [[(x - 0.09, 0), (x + 0.08, 0), (x + 0.08 + tall * 0.7, tall), (x - 0.09 + tall * 0.7, tall)]
            for x in [-length / 2 + step * (i + 0.3) for i in range(int((length - tall * 0.7) / step))]]
    parts = [box((length, tall, 0.03), (0, 0, 0), "yellow_market", bevel=0)]
    parts += [slab(outline, 0.014, (0, -tall / 2, 0.015), "indigo_dark", bevel=0) for outline in dark]
    return place(parts, at, turn)


def _bay(room):
    """The gate that jammed half way, for good."""
    for side in (-1, 1):
        room.put("Structure_Walls", [box((3.0, 4.5, 0.5), (side * 6.5, 2.25, -7.75), "tile_cold_light", bevel=0.025),
                                     box((2.96, 0.36, 0.56), (side * 6.5, 0.18, -7.75), "terracotta_dark", bevel=0.02)])
        room.put("Gate", [box((0.26, 3.9, 0.62), (side * 5.0, 2.6, -7.75), "tile_cold_dark", bevel=0.03),
                          place(_hazard(1.5, 0.16, (0, 0, 0)), (side * 4.99, 1.6, -7.43), (0, 0, 90))])
    room.put("Gate", box((10.0, 0.5, 0.5), (0, 4.3, -7.75), "terracotta_dark", bevel=0.04))
    gate = []
    for i in range(7):
        gate.append(box((9.72, 0.12, 0.07), (0, 0.4 - i * 0.128, 0), "mint" if i % 2 else "mint_dark", bevel=0.02))
    gate.append(box((9.72, 0.14, 0.14), (0, -0.5, 0), "tile_cold_dark", bevel=0.03))
    gate += _hazard(9.5, 0.12, (0, -0.5, 0.075), step=0.5)
    gate += [box((0.5, 0.09, 0.09), (-1.2, -0.6, 0.02), "indigo_dark", bevel=0.02)]
    room.put("Gate", place(gate, (0, 3.86, -7.7), (0, 0, 1.3)))


def _canopy(room):
    """A wavy sheet over the gate, on two arms. Some nights there is a room on that side, so it ends where
    the hoods do."""
    wave, count = [], 58
    for i in range(count + 1):
        wave.append((-5.8 + 11.6 * i / count, 0.06 if i % 4 in (1, 2) else -0.02))
    sheet = [slab(wave + [(x, y - 0.05) for x, y in reversed(wave)], 0.56, (0, 0, 0), "terracotta", bevel=0)]
    sheet.append(box((11.7, 0.26, 0.1), (0, -0.02, -0.33), "terracotta_dark", bevel=0.03))
    sheet += place(_hazard(11.5, 0.16, (0, 0, 0), step=0.5), (0, -0.02, -0.395), (0, 180, 0))
    for x in (-5.1, 0.0, 5.1):
        sheet.append(box((0.16, 0.14, 0.5), (x, -0.14, 0), "tile_cold_dark", bevel=0.02))
    room.put("Canopy", place(sheet, (0, 4.66, -8.04), (-6, 0, 0)))
    for x in (-5.1, 5.1):
        room.put("Canopy", tube([(x, 3.2, -8.0), (x, 4.46, -8.3)], 0.07, "tile_cold_dark", sides=8))
    for x in (-3.2, 3.2):
        room.put("Canopy", [box((0.66, 0.16, 0.4), (x, 4.44, -8.2), "indigo_dark", bevel=0.04), box((0.54, 0.05, 0.3), (x, 4.35, -8.2), "amber_light", bevel=0, mat="emissive")])


def _roof(room, rng):
    """The tank is full of who knows what: pigeons love it. The ring is for who lands by broom."""
    room.put("Roof_Paint", sheets(7.5, 1.5, 4.866, ("terracotta_dark", "terracotta"), rng))
    ring = [(3.4 + 2.1 * math.cos(math.tau * i / 28), -2.2 + 2.1 * math.sin(math.tau * i / 28)) for i in range(29)]
    room.put("Roof_Paint", [flat_shape(ribbon(ring, 0.26), 4.874, "yellow_market"), flat_shape([arrow(3.4, -2.2, 2.6, 1.3, 180)], 4.874, "cream_light")])
    tank = [turned(((1.24, 0), (1.27, 0.05), (1.27, 1.6), (1.3, 1.64)), (0, 0, 0), "yellow_market", sides=22),
            turned(((1.38, 1.6), (1.38, 1.66), (0.62, 2.05), (0.6, 2.09)), (0, 0, 0), "coral", sides=22)]
    for y in (0.22, 0.82, 1.4):
        tank.append(turned(((1.3, 0), (1.32, 0.02), (1.32, 0.08), (1.3, 0.1)), (0, y, 0), "tile_cold_dark", sides=22))
    for i in range(11):
        tank += place(box((0.05, 1.5, 0.03), (0, 0.82, 1.275), "yellow_market_dark", bevel=0), (0, 0, 0), (0, i * 360 / 11, 0))
    for side in (-1, 1):
        tank.append(tube([(side * 0.2, 0, 1.44), (side * 0.2, 1.7, 1.44), (side * 0.2, 1.78, 1.2)], 0.028, "tile_cold", sides=6))
    for i in range(6):
        tank.append(box((0.4, 0.035, 0.035), (0, 0.2 + i * 0.27, 1.44), "tile_cold", bevel=0))
    room.put("Roof_Tank", place(tank, (-4.2, 4.86, -3.8), (0, 35, 0)))
    hatch = [box((3.4, 0.42, 2.6), (0, 0, 0), "tile_cold_dark", bevel=0.05), box((3.0, 0.05, 2.2), (0, 0.2, 0), "mint_light", bevel=0)]
    hatch += [box((0.09, 0.1, 2.3), (x, 0.21, 0), "tile_cold", bevel=0.02) for x in (-1.0, 0, 1.0)]
    hatch += [box((3.1, 0.1, 0.09), (0, 0.215, z), "tile_cold", bevel=0.02) for z in (-0.5, 0.5)]
    room.put("Roof_Hatch", place(hatch, (-3.2, 5.07, 2.6)))
    pipe = [turned(((0.5, 0), (0.5, 0.06), (0.4, 0.1), (0.4, 0.62), (0.43, 0.65), (0.43, 0.72), (0.4, 0.75), (0.4, 1.36)), (0, 0, 0), "tile_cold_dark", sides=14),
            turned(((0.56, 1.31), (0.56, 1.4), (0.1, 1.6)), (0, 0, 0), "terracotta_dark", sides=14)]
    room.put("Roof_Pipe", place(pipe, (4.8, 4.86, 4.2)))
    for z in (-5.6, -2.8, 0.0, 2.8, 5.6):
        room.put("Exterior_Ribs", box((0.22, 4.3, 0.45), (8.12, 2.2, z), "tile_cold_dark", bevel=0.04))
    for y in (1.1, 3.0):
        room.put("Exterior_Ribs", box((0.1, 0.16, 15.0), (8.06, y, 0), "yellow_market", bevel=0.02))


def _platform(room, rng):
    room.put("Platform", box((15.0, 0.74, 7.0), (0, 0.37, -4.65), "tile_cold_dark", bevel=0.04))
    plates = {"tile_cold": [], "tile_cold_light": []}
    for column in range(10):
        for line in range(4):
            tone = "tile_cold" if (column + line) % 2 else "tile_cold_light"
            plates[tone].append(square(-6.75 + column * 1.5, -7.2 + line * 1.5, 1.45, 1.45))
    room.put("Platform", [flat_shape(some, 0.745, tone) for tone, some in plates.items()])
    for start, end in ((-7.5, -2.35), (2.35, 7.5)):
        room.put("Platform", _hazard(end - start, 0.2, ((start + end) / 2, 0.62, -1.145)))
        for i in range(3):
            x = start + (end - start) * (i + 0.5) / 3
            room.put("Platform", box((1.2, 0.3, 0.03), (x, 0.27, -1.145), "tile_cold", bevel=0))
    edge = [[(x, -7.95), (x + 0.3, -7.95), (x + 0.1, -7.45), (x - 0.2, -7.45)] for x in [-4.7 + i * 0.6 for i in range(16)]]
    room.put("Platform", [flat_shape([square(0, -7.7, 9.9, 0.52)], 0.75, "yellow_market"), flat_shape(edge, 0.755, "red_promo")])
    # Tyres, for lorries that would have to fly to get here.
    for x in (-3.6, -1.2, 1.2, 3.6):
        tyre = [tube([(0.25 * math.cos(math.tau * i / 14), 0.25 * math.sin(math.tau * i / 14), 0) for i in range(14)], 0.11, "indigo_dark", sides=8, closed=True),
                rod(0.03, 0.3, (0, 0.38, 0), "tile_cold", sides=6, bevel=0)]
        room.put("Platform", place(tyre, (x, 0.36, -8.25)))
    ramp = [box((4.6, 0.14, 3.1), (0, -0.01, 0), "tile_cold_dark", bevel=0.03)]
    ramp += [box((3.9, 0.03, 0.07), (0, 0.07, -1.35 + i * 0.225), "tile_cold", bevel=0) for i in range(13)]
    for side in (-1, 1):
        ramp.append(box((0.18, 0.16, 3.1), (side * 2.2, 0.04, 0), "yellow_market", bevel=0.035))
    room.put("Ramp", place(ramp, (0, 0.34, 0.15), (RAMP, 0, 0)))
    for side in (-1, 1):
        room.put("Ramp", [rod(0.1, 0.4, (side * 1.6, 0.2, -0.7), "coral", sides=10), rod(0.055, 0.4, (side * 1.6, 0.36, -0.7), "tile_cold_light", sides=8)])
    for side in (-1, 1):
        post = [turned(((0.2, 0), (0.2, 0.03), (0.155, 0.05), (0.155, 1.0), (0.12, 1.06), (0.05, 1.08)), (0, 0, 0), "yellow_market", sides=14)]
        post += [turned(((0.16, 0), (0.16, 0.14)), (0, y, 0), "red_promo", sides=14) for y in (0.34, 0.74)]
        room.put("Bollards", place(post, (side * 5.1, TOP, -7.2)))


def _cargo(room, rng):
    for x, z, glows in ((5.5, -4.6, True), (6.3, -5.2, False), (5.3, -5.6, True), (-4.8, -5.8, True)):
        room.put("Barrels", place(goods.barrel(glows, rng), (x, TOP, z), (0, rng.uniform(-30, 30), 0)))
    for x, z, reach in ((5.35, -5.05, 0.95), (-4.8, -5.7, 0.6)):
        blot = []
        for i in range(18):
            angle = math.tau * i / 18
            far = reach * (1 + 0.16 * math.sin(angle * 3 + x) + rng.uniform(-0.05, 0.05))
            blot.append((x + far * math.cos(angle), z + far * math.sin(angle)))
        room.put("Spill", flat_shape([[(x + (a - x) * 1.07, z + (b - z) * 1.07) for a, b in blot]], TOP + 0.006, "acid_green_dark"))
        glow = flat_shape([blot], TOP + 0.012, "acid_green")
        glow.data.materials[0] = ball(0.01, (0, -9, 0), "acid_green", mat="emissive").data.materials[0]
        room.put("Spill", glow)
    for at, yaw, size, tall, second in (((-5.4, TOP, -3.6), 15, (1.15, 0.95), 0.62, (0.42, 0.36, 0.4)), ((4.8, TOP, -2.4), -10, (1.04, 0.86), 0.56, (0.5, 0.3, 0.36))):
        load = goods.pallet(*size)
        load += place(goods.crate(0.52, tall, 0.58), (-0.26, 0.13, 0), (0, 0, 0)) + place(goods.crate(0.48, tall - 0.12, 0.54, "wood_honey_light"), (0.25, 0.13, 0), (0, 4, 0))
        load += place(goods.parcel(*second), (-0.2, 0.13 + tall, 0), (0, 24, 0))
        room.put("Cargo", place(load, at, (0, yaw, 0)))
    # More of the same where no one can walk.
    shelf = [box((2.8, 0.06, 0.62), (0, 0, 0.31), "wood_honey_dark", bevel=0)]
    shelf += [tube([(x, -0.4, 0.03), (x, -0.02, 0.56)], 0.025, "tile_cold_dark", sides=5) for x in (-1.1, 1.1)]
    shelf += place(goods.crate(0.6, 0.5, 0.5), (-0.95, 0.03, 0.32), (0, 6, 0)) + place(goods.parcel(0.62, 0.4, 0.44), (-0.2, 0.03, 0.3), (0, -9, 0))
    shelf += place(goods.parcel(0.44, 0.32, 0.36, "wood_honey", "red_promo"), (-0.16, 0.43, 0.3), (0, 12, 0))
    shelf += place(goods.crate(0.56, 0.44, 0.46, "wood_honey_light"), (0.72, 0.03, 0.32), (0, -5, 0))
    room.dress(place(shelf, (WALL, 2.75, 4.6), (0, 270, 0)))


def _crane(room, rng):
    """It still holds the last crate. Nobody stands under it for long."""
    room.put("Crane", [box((0.16, 1.54, 0.65), (7.42, 2.95, -4.195), "terracotta_dark", bevel=0.03), rod(0.14, 1.44, (7.05, 2.95, -4.2), "yellow_market", sides=14),
                       box((0.42, 0.14, 0.4), (7.2, 3.62, -4.195), "terracotta_dark", bevel=0.03), box((0.42, 0.14, 0.4), (7.2, 2.28, -4.195), "terracotta_dark", bevel=0.03)])
    for y in (2.35, 3.55):
        for z in (-0.24, 0.24):
            room.put("Crane", ball(0.045, (7.33, y, -4.195 + z), "tile_cold", sides=7, rings=5, mat="metal"))
    arm = [box((3.5, 0.06, 0.24), (0, 0.11, 0), "yellow_market", bevel=0), box((3.5, 0.06, 0.24), (0, -0.11, 0), "yellow_market", bevel=0), box((3.44, 0.2, 0.07), (0, 0, 0), "yellow_market_dark", bevel=0)]
    arm += [box((0.06, 0.2, 0.2), (-1.5 + i * 0.6, 0, 0), "yellow_market", bevel=0) for i in range(6)]
    arm += _hazard(0.9, 0.24, (-1.28, 0, 0.125)) + place(_hazard(0.9, 0.24, (0, 0, 0)), (-1.28, 0, -0.125), (0, 180, 0))
    room.put("Crane", place(arm, (5.45, 3.55, -4.65), (0, -15, 0)))
    room.put("Crane", tube([(7.0, 2.4, -4.24), (5.6, 3.42, -4.61)], 0.055, "terracotta", sides=8))
    room.put("Crane", place([box((0.42, 0.26, 0.36), (0, 0, 0), "terracotta_dark", bevel=0.04), rod(0.1, 0.42, (0, -0.02, 0), "tile_cold", sides=12, turn=(90, 0, 0), mat="metal")],
                            (4.1, 3.45, -5.0), (0, -15, 0)))
    load = place(goods.crate(0.72, 0.5, 0.6, "wood_honey", "red_promo_dark"), (0, -0.62, 0), (0, 0, 0))
    for side in (-1, 1):
        for across in (-1, 1):
            load.append(tube([(0, 0.02, 0), (side * 0.33, -0.12, across * 0.27)], 0.016, "cream_dark", sides=4))
    load.append(tube([(0, 0.0, 0), (0.05, 0.05, 0), (0, 0.11, 0), (0, 0.2, 0)], 0.028, "tile_cold", sides=6, mat="metal"))
    room.dress(place(load, (4.1, 3.2, -5.0), (3, 22, -4)))
    # The switch of the crane: green to lift, red to drop.
    switch = [box((0.56, 0.76, 0.16), (0, 0, 0.08), "yellow_market", bevel=0.035), box((0.44, 0.62, 0.03), (0, 0, 0.165), "indigo_dark", bevel=0),
              rod(0.085, 0.06, (-0.1, 0.17, 0.19), "acid_green", sides=12, bevel=0.012, turn=(90, 0, 0), mat="emissive"),
              rod(0.085, 0.06, (-0.1, -0.06, 0.19), "coral", sides=12, bevel=0.012, turn=(90, 0, 0), mat="emissive"),
              box((0.05, 0.3, 0.05), (0.13, 0.08, 0.2), "tile_cold", bevel=0, turn=(-18, 0, 0), mat="metal"), ball(0.055, (0.13, 0.24, 0.155), "red_promo", sides=8, rings=6)]
    switch.append(tube([(0, 0.38, 0.05), (0, 1.0, 0.05), (-0.2, 1.2, 0.05), (-1.9, 1.2, 0.05)], 0.03, "tile_cold_dark", sides=6))
    room.put("Switch", place(switch, (WALL, 1.65, -2.2), (0, 270, 0)))


def _floor(room, rng):
    """Slabs of concrete, lanes for the forklift that somebody sold, and its skid marks."""
    light, other = [], []
    for column in range(6):
        for line in range(4):
            x, z = -6.25 + column * 2.5, -0.03 + line * 2.15
            (light if (column + line) % 2 else other).append(square(x, z, 2.45, 2.1))
    room.put("Floor_Slabs", [flat_shape(light, 0.007, "tile_cold_light"), flat_shape(other, 0.007, "tile_cold")])
    lines = [square(side * 2.5, 4.75, 0.14, 5.3) for side in (-1, 1)] + [square(-5.0, 2.1, 5.0, 0.14), square(5.0, 2.1, 5.0, 0.14)]
    for side in (-1, 1):
        lines += [square(side * 5.9, 3.0 + i * 0.62, 1.9, 0.12, side * 45) for i in range(5)]
    room.put("Floor_Paint", [flat_shape(lines, 0.013, "yellow_market"), flat_shape([arrow(0, 5.6, 1.7, 0.95), arrow(0, 3.0, 1.7, 0.95)], 0.013, "cream_light")])
    skids = []
    for x, z, bend in ((-1.1, 7.2, 0.55), (1.5, 5.6, -0.8)):
        for side in (-0.36, 0.36):
            skids += ribbon([(x + side + bend * math.sin(i * 0.3) * i * 0.28, z - i * 0.42) for i in range(9)], 0.13)
    room.dress(flat_shape(skids, 0.016, "tile_cold_dark"))
    cracks = [piece for x, z, reach, way in ((-6.6, 3.2, 1.5, 250), (6.9, 5.0, 1.3, 90), (2.0, 7.0, 1.1, 20)) for arm in (0, 70, -55)
              for piece in crack(x, z, reach * (1 if arm == 0 else 0.6), way + arm, rng)]
    room.dress(flat_shape(cracks, 0.019, "indigo_dark"))
    for x, z in ((-7.1, 7.0), (7.1, 7.1), (-6.7, 3.1), (7.2, 2.4), (2.9, -0.95), (-7.2, -0.9)):
        room.dress(tuft((x, 0, z), rng))
    # A grate for the rain that comes in through the bay.
    room.put("Floor_Slabs", [flat_shape([square(0, 2.05, 4.3, 0.34)], 0.011, "indigo_dark"), flat_shape([square(-2.05 + i * 0.16, 2.05, 0.07, 0.3) for i in range(26)], 0.015, "tile_cold_dark")])


def _walls(room, rng):
    """Everything here hugs a wall or hangs over the head."""
    for x, z, yaw, length in ((7.5, 0, 270, 14.9), (-4.85, 7.5, 180, 5.1), (4.85, 7.5, 180, 5.1), (-7.5, 4.85, 90, 5.1), (-7.5, -4.85, 90, 5.1)):
        room.put("Wall_Band", place([box((length, 0.95, 0.02), (0, 0.83, 0.005), "mint_dark", bevel=0), box((length, 0.05, 0.03), (0, 1.32, 0.005), "cream_light", bevel=0)],
                                    (x, 0, z), (0, yaw, 0)))
    wave = [(-7.4 + 14.8 * i / 74, 0.035 if i % 4 in (1, 2) else 0.0) for i in range(75)]
    room.put("Ceiling", slab(wave + [(x, y + 0.02) for x, y in reversed(wave)], 14.9, (0, 4.44, 0), "tile_cold", bevel=0))
    for z in (-6.2, -1.6, 1.8, 6.6):
        room.put("Wall_Ribs", box((0.1, 4.2, 0.3), (7.47, 2.15, z), "tile_cold", bevel=0.025))
    for x in (-6.9, -2.9, 2.9, 6.9):
        room.put("Wall_Ribs", box((0.3, 4.2, 0.1), (x, 2.15, 7.47), "tile_cold", bevel=0.025))
    # Pipes along the east wall and over the door to the south.
    for y, tone, radius in ((4.12, "red_promo", 0.075), (3.92, "mint", 0.055)):
        room.dress(tube([(7.32, y, -7.3), (7.32, y, 7.3), (-7.3, y, 7.3)], radius, tone, sides=8))
        for z in (-6.2, -1.6, 1.8, 6.6):
            room.dress(box((0.14, 0.07, 0.1), (7.4, y, z), "tile_cold_dark", bevel=0))
    wheel = [tube([(0.17 * math.cos(math.tau * i / 12), 0.17 * math.sin(math.tau * i / 12), 0) for i in range(12)], 0.025, "red_promo", sides=5, closed=True),
             box((0.32, 0.03, 0.03), (0, 0, 0), "red_promo", bevel=0), box((0.03, 0.32, 0.03), (0, 0, 0), "red_promo", bevel=0), rod(0.03, 0.2, (0, 0, -0.1), "tile_cold", sides=6, bevel=0, turn=(90, 0, 0))]
    room.dress(place(wheel, (7.12, 4.12, 3.1), (0, 270, 0)))
    # A hose for fires, and next to it what is left of an extinguisher: the nail.
    hose = [box((0.9, 0.9, 0.12), (0, 0, 0.06), "red_promo_dark", bevel=0.03)]
    for i, radius in enumerate((0.34, 0.27, 0.2)):
        hose.append(tube([(radius * math.cos(math.tau * k / 18), radius * math.sin(math.tau * k / 18), 0.17 + 0.02 * (i % 2)) for k in range(18)], 0.045, "red_promo", sides=6, closed=True))
    hose += [rod(0.13, 0.2, (0, 0, 0.18), "gold_sky", sides=12, turn=(90, 0, 0)), tube([(0.34, 0, 0.17), (0.36, -0.4, 0.2), (0.28, -0.66, 0.16), (0.2, -0.5, 0.15)], 0.045, "red_promo", sides=6),
             rod(0.05, 0.18, (0.2, -0.4, 0.15), "gold_sky", sides=8, top=0.03)]
    room.dress(place(hose, (WALL, 1.55, 3.0), (0, 270, 0)))
    for x, tone in ((-6.0, "indigo"), (-5.3, "coral"), (-4.6, "mint")):
        coat = [rod(0.022, 0.12, (0, 0, 0.06), "gold_sky", sides=6, bevel=0, turn=(90, 0, 0)),
                turned(((0.21, 0), (0.22, 0.03), (0.19, 0.06), (0.17, 0.16), (0.1, 0.23), (0.02, 0.25)), (0, -0.14, 0.14), tone, sides=14, turn=(68, 0, 0))]
        room.dress(place(coat, (x, 1.95, WALL), (0, 180, rng.uniform(-8, 8))))
    room.dress(box((2.1, 0.12, 0.04), (-5.3, 1.97, 7.48), "wood_honey_dark", bevel=0))
    # Chains between the gate and the two posts, and one that waits for a load.
    for side in (-1, 1):
        room.dress(tube(sag((side * 5.1, 1.72, -7.2), (side * 7.4, 1.72, -7.35), 0.3, 8), 0.028, "red_promo", sides=5))
    for x, z, low in ((-5.4, -1.9, 3.3), (-4.6, -2.3, 3.5)):
        room.dress([tube([(x, 4.5, z), (x, low + 0.2, z)], 0.022, "tile_cold_dark", sides=4), tube([(x, low + 0.22, z), (x + 0.07, low + 0.1, z), (x, low, z), (x - 0.08, low + 0.06, z)], 0.026, "coral", sides=6)])
    for x, z, length, yaw in ((-7.2, -7.3, 2.0, 0), (5.5, -7.35, 1.2, 0), (6.9, -7.35, 1.8, 0), (-7.35, 6.6, 1.5, 90)):
        room.dress(vine((x, 4.5, z), length, rng, (0, yaw, 0)))
