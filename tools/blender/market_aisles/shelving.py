"""The shelves of the three aisles, at the sizes of their colliders in the scenes."""

from goods import decal, frame, moved, plate
from kit import box, rod

SHELVES_Y = (0.62, 1.24, 1.86)
DECK_Y = 0.22
GONDOLA_HIGH = 2.2
## Of the wall rack, whose front is its +z.
RACK_Y = (0.2, 0.74, 1.28, 1.8)
RACK_HIGH = 2.25
RACK_DEEP = 0.65


def price_rail(rng, length, at, turn, tone):
    """The strip at the edge of a shelf, looking to +z, with the prices that did not fall off."""
    parts = [box((length, 0.085, 0.03), (0, 0, 0), tone, bevel=0.008)]
    x = rng.uniform(0.1, 0.3) - length / 2
    while x < length / 2 - 0.1:
        offer = rng.random() < 0.22
        parts.append(decal((0.13, 0.065) if not offer else (0.17, 0.1), (x, 0 if not offer else -0.01, 0.021),
                           "red_promo" if offer else "cream_light"))
        x += rng.uniform(0.3, 0.75)
    return moved(parts, frame(at, turn))


def gondola(rng, length, panel, ends, cut=None):
    """Two-faced, along z, its foot at the origin. cut leaves out what is past that z, where the
    floor already hides it."""
    low, high = -length / 2, length / 2 if cut is None else cut
    long, mid = high - low, (high + low) / 2
    parts = [box((1.1, 0.12, long - 0.06), (0, 0.06, mid), "tile_cold_dark", bevel=0.01),
             box((1.25, 0.1, long - 0.04), (0, DECK_Y - 0.05, mid), "cream", bevel=0.018),
             box((0.1, 1.94, long - 0.1), (0, 1.18, mid), panel, bevel=0.012)]
    bays = max(2, round(long / 1.25))
    for bay in range(1, bays):
        parts.append(box((0.17, 1.96, 0.06), (0, 1.19, low + long * bay / bays), "tile_cold", bevel=0.01))
    for y in SHELVES_Y:
        parts.append(box((1.14, 0.05, long - 0.3), (0, y + 0.012, mid), "cream_light", bevel=0.01))
        for side in (-1, 1):
            parts += price_rail(rng, long - 0.32, (side * 0.585, y, mid), (-10, side * 90, 0), "yellow_market")
    for end in (-1, 1) if cut is None else (-1,):
        z = end * (length / 2 - 0.09)
        parts.append(plate((1.26, GONDOLA_HIGH), 0.13, 0.16, (0, 0, z), ends))
        parts.append(plate((1.02, 1.62), 0.08, 0.03, (0, 0.42, z + end * 0.085), "cream_light", bevel=0.008))
        parts.append(box((1.14, 0.2, 0.03), (0, 0.2, z + end * 0.085), "yellow_market", bevel=0.008))
    return parts


def stock_gondola(stock, tiers, length, where=frame(), full=0.72, sides=(-1, 1), least_y=None, fallen=0.08):
    """tiers names the goods of the deck and of each shelf, from the bottom up."""
    levels = (DECK_Y, *(y + 0.037 for y in SHELVES_Y))
    tops = (*SHELVES_Y, GONDOLA_HIGH + 0.2)
    for names, y, top in zip(tiers, levels, tops):
        for side in sides:
            stock.row(names, where @ frame((side * 0.36, y, 0), (0, side * 90, 0)), length - 0.46, top - y - 0.06,
                      full, fallen, least_y)


def rack(rng, length, panel, trim):
    """Against a wall, along x, its foot at the origin and looking to +z."""
    back = -RACK_DEEP / 2
    parts = [box((length, RACK_HIGH - 0.08, 0.06), (0, RACK_HIGH / 2, back + 0.03), panel, bevel=0.01),
             box((length, 0.14, RACK_DEEP - 0.08), (0, 0.07, -0.04), "tile_cold_dark", bevel=0.01),
             box((length, 0.07, RACK_DEEP), (0, RACK_HIGH - 0.035, 0), trim, bevel=0.02)]
    bays = round(length / 1.6)
    for bay in range(bays + 1):
        x = (bay / bays - 0.5) * (length - 0.07)
        parts.append(box((0.07, RACK_HIGH - 0.06, RACK_DEEP - 0.05), (x, RACK_HIGH / 2, -0.02), "cream", bevel=0.014))
    for y in RACK_Y:
        parts.append(box((length - 0.1, 0.045, RACK_DEEP - 0.1), (0, y - 0.022, -0.03), "cream_light", bevel=0.01))
        parts += price_rail(rng, length - 0.1, (0, y - 0.03, RACK_DEEP / 2 - 0.03), (-10, 0, 0), "yellow_market")
    return parts


def stock_rack(stock, tiers, length, where, full=0.6):
    """Bay by bay, so that nothing stands in an upright."""
    bays = round(length / 1.6)
    wide = (length - 0.07) / bays
    for names, y, top in zip(tiers, RACK_Y, (*RACK_Y[1:], RACK_HIGH - 0.03)):
        for bay in range(bays):
            x = (bay + 0.5) * wide - (length - 0.07) / 2
            stock.row(names, where @ frame((x, y, 0.02)), wide - 0.12, top - y - 0.07, full)


def cooler(length, deep, high):
    """Against a wall, along x and looking to +z: three doors, the last one without its glass.
    Gives the cabinet and the panes, which have a material of their own."""
    front, bay = deep / 2, (length - 0.2) / 3
    parts = [box((length, high - 0.3, 0.1), (0, high / 2, -front + 0.05), "cream", bevel=0.02),
             box((length, 0.34, deep), (0, 0.17, 0), "tile_cold_dark", bevel=0.03, rounds=2),
             box((length, 0.5, deep), (0, high - 0.25, 0), "mint_dark", bevel=0.05, rounds=2),
             box((length - 0.3, 0.26, 0.02), (0, high - 0.25, front + 0.004), "cream_light", bevel=0.006),
             box((length - 0.24, 1.8, 0.02), (0, 1.24, -front + 0.11), "mint_light", bevel=0.0, mat="emissive"),
             box((length - 0.3, 0.05, 0.1), (0, high - 0.52, front - 0.16), "cream_light", bevel=0.01, mat="emissive_warm")]
    for side in (-1, 1):
        parts.append(box((0.1, high - 0.6, deep - 0.02), (side * (length / 2 - 0.05), high / 2 - 0.1, 0), "cream", bevel=0.02))
    for y in COOLER_Y[1:]:
        parts.append(box((length - 0.2, 0.03, deep - 0.34), (0, y - 0.015, -0.06), "tile_cold_light", bevel=0.006))
    panes = []
    for door in range(3):
        x = (door - 1) * bay
        ajar = frame((x - bay / 2, 0, front - 0.04), (0, -18 if door == 2 else 0, 0)) @ frame((bay / 2, 0, 0))
        edge = [box((0.07, 1.72, 0.06), (side * (bay / 2 - 0.045), 1.24, 0), "cream_light", bevel=0.014) for side in (-1, 1)]
        edge += [box((bay - 0.02, 0.07, 0.06), (0, 1.24 + up * 0.825, 0), "cream_light", bevel=0.014) for up in (-1, 1)]
        edge.append(rod(0.024, 0.5, (bay / 2 - 0.1, 1.2, 0.07), "gold_sky", sides=8, bevel=0.006, mat="metal"))
        if door != 2:
            panes.append(box((bay - 0.14, 1.6, 0.014), (x, 1.24, front - 0.04), "mint_light", bevel=0.0, mat="glass"))
        parts += moved(edge, ajar)
    return parts, panes


COOLER_Y = (0.35, 0.86, 1.34, 1.78)


def stock_cooler(stock, tiers, length, where, full=0.72):
    for names, y, top in zip(tiers, COOLER_Y, (*COOLER_Y[1:], 2.2)):
        stock.row(names, where @ frame((0, y, 0.3)), length - 0.3, top - y - 0.05, full, 0.05)
