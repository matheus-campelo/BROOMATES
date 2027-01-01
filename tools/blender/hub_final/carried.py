"""What a wizard has on: the lantern lent at the hip (lent_lantern.tscn) and the round patch on the
back (WizardPalette), whose sign says which player it is."""

import math

from kit import fresh, save, shape, smooth_to, tube, turned


def hand_lantern():
    """0.35 m high, its flame around its origin."""
    fresh(140)
    metal = [turned(((0.1, -0.13), (0.116, -0.12), (0.116, -0.098), (0.1, -0.084), (0.088, -0.078)), (0, 0, 0), "tile_cold_dark",
                    sides=14, mat="metal"),
             turned(((0.112, 0.078), (0.12, 0.086), (0.116, 0.098), (0.07, 0.126), (0.05, 0.136), (0.052, 0.152), (0.034, 0.168),
                     (0.014, 0.172)), (0, 0, 0), "tile_cold_dark", sides=14, mat="metal"),
             turned(((0.02, 0.166), (0.024, 0.174), (0.014, 0.184)), (0, 0, 0), "gold_sky_dark", sides=8, mat="metal"),
             tube([(0.046 * math.cos(a), 0.21 + 0.046 * math.sin(a), 0) for a in (math.tau * k / 14 for k in range(14))], 0.0095,
                  "gold_sky_dark", sides=6, mat="metal", closed=True)]
    for k in range(4):
        # The bars that keep the glass whole when its bearer does not.
        a = math.radians(45 + 90 * k)
        metal.append(tube([(r * math.cos(a), y, r * math.sin(a)) for r, y in ((0.1, -0.092), (0.108, -0.035), (0.104, 0.03), (0.088, 0.088))],
                          0.0075, "gold_sky_dark", sides=5, mat="metal"))
    metal.append(tube([(0.107 * math.cos(a), -0.01, 0.107 * math.sin(a)) for a in (math.tau * k / 14 for k in range(14))], 0.006,
                      "gold_sky_dark", sides=5, mat="metal", closed=True))
    glass = turned(((0.078, -0.082), (0.092, -0.045), (0.092, 0.01), (0.076, 0.082)), (0, 0, 0), "amber_light", sides=14, mat="emissive_warm")
    save("prop_hand_lantern", {"Lantern": metal, "Glass": [glass]}, 1400)


def raised(outline, rings, tone):
    """An outline of (x, y) from its foot to its face, which looks to +z: rings are (scale, z)."""
    count = len(outline)
    points = [(x * scale, y * scale, z) for scale, z in rings for x, y in outline]
    faces = [[r * count + k, r * count + (k + 1) % count, (r + 1) * count + (k + 1) % count, (r + 1) * count + k]
             for r in range(len(rings) - 1) for k in range(count)]
    faces.append([(len(rings) - 1) * count + k for k in range(count)])
    made = shape(points, faces, tone)
    smooth_to(made, 40)
    return made


def circle(radius, sides, start=0.0):
    return [(radius * math.cos(start + math.tau * k / sides), radius * math.sin(start + math.tau * k / sides)) for k in range(sides)]


def back_emblem():
    """Patch, and Emblem0 to Emblem3 on it, one for each player. Nobody sees its flat back. At most
    340 triangles are drawn for a wizard (wizard_visual_tests.gd)."""
    fresh(141)
    patch = [raised(circle(0.218, 20), ((1.0, -0.019), (1.01, 0.002), (0.965, 0.014), (0.9, 0.014)), "wood_honey_dark"),
             raised(circle(0.197, 20), ((1.0, 0.012), (0.95, 0.019)), "cream_light")]
    forms = (circle(0.125, 16), [(0.0, 0.16), (-0.152, -0.117), (0.152, -0.117)], circle(0.1414, 4), circle(0.152, 4, math.pi / 4))
    meshes = {"Patch": patch}
    for player, tone in enumerate(("player_blue", "player_red", "player_yellow", "player_green")):
        # Dark around it, or the yellow one would be lost on the cream.
        meshes["Emblem%d" % player] = [raised(forms[player], ((1.17, 0.016), (1.15, 0.03)), "indigo_dark"),
                                       raised(forms[player], ((1.0, 0.028), (0.93, 0.044)), tone)]
    save("prop_back_emblem", meshes, 800)


def build():
    hand_lantern()
    back_emblem()
