"""What stands on the counter of the Guild, by the mirror and in the workshop (crt_screen.tscn,
sale_counter.tscn, cosmetic_stand.tscn, broom_stand.tscn, mirror_corner.tscn)."""

import math

from kit import ball, box, fresh, rod, rounded, save, shape, slab, smooth_to, tube, turned


def screen():
    """The round television of an office that never buys a new one. Its words float at z 0.375 and
    the star map at 0.37, so the glass bulges less than that."""
    fresh(80)
    body = []
    body.append(_drum(((0.31, 1.0, 0.16), (0.27, 1.02, 0.17), (0.02, 1.0, 0.17), (-0.2, 0.9, 0.16), (-0.31, 0.72, 0.13)),
                      2.3, 1.72, "cream"))
    body.append(slab(rounded(2.12, 1.42, 0.13, 3), 0.08, (0, 0.09, 0.29), "wood_honey_dark", bevel=0.022))
    for i in range(7):
        body.append(box((0.055, 0.05, 0.03), (-0.92 + i * 0.1, -0.75, 0.31), "wood_honey_dark", bevel=0.008))
    for x in (0.9, 0.69):
        body.append(turned(((0.085, 0), (0.085, 0.03), (0.066, 0.036), (0.06, 0.08), (0.045, 0.088)), (x, -0.75, 0.3),
                           "gold_sky_dark", sides=12, turn=(90, 0, 0), mat="metal"))
        body.append(box((0.016, 0.075, 0.012), (x, -0.75, 0.39), "wood_honey_dark", bevel=0))
    # The crest of the Guild between the knobs and the grille.
    body.append(slab(_star_points(0.062), 0.03, (0.0, -0.75, 0.32), "gold_sky", bevel=0.008))
    glass = [_bulge(2.0, 1.3, 0.12, (0, 0.09, 0.332), 0.028)]
    save("hub_crt_screen", {"Body": body, "Glass": glass}, 1500)


def _drum(rings, width, height, tone):
    """Rounded rectangles one behind the other: (z, share of the size, corner)."""
    outlines = [[(x * share, y * share, z) for x, y in rounded(width, height, corner / share, 3)]
                for z, share, corner in rings]
    count = len(outlines[0])
    faces = [list(range(count)), [len(outlines) * count - 1 - k for k in range(count)]]
    for r in range(len(outlines) - 1):
        faces += [[r * count + k, (r + 1) * count + k, (r + 1) * count + (k + 1) % count, r * count + (k + 1) % count]
                  for k in range(count)]
    made = shape([p for outline in outlines for p in outline], faces, tone, 0.0)
    smooth_to(made, 40)
    return made


def _bulge(width, height, corner, at, depth):
    """A pane that swells to the middle, seen only from the front."""
    points, faces, rings = [(0, 0, depth)], [], 3
    for r in range(1, rings + 1):
        share = r / rings
        points += [(x * share, y * share, depth * (1 - share ** 2)) for x, y in rounded(width, height, corner, 3)]
    count = (len(points) - 1) // rings
    for k in range(count):
        faces.append([0, 1 + k, 1 + (k + 1) % count])
        for r in range(rings - 1):
            a, b = 1 + r * count, 1 + (r + 1) * count
            faces.append([a + k, b + k, b + (k + 1) % count, a + (k + 1) % count])
    return shape(points, faces, "indigo_dark", at=at)


def _star_points(radius):
    return [((radius if k % 2 == 0 else radius * 0.45) * math.cos(math.pi / 2 + math.tau * k / 10),
             (radius if k % 2 == 0 else radius * 0.45) * math.sin(math.pi / 2 + math.tau * k / 10)) for k in range(10)]


def scale():
    """In four models: the beam swings and the pans hang from it. Their origins are where they turn."""
    fresh(81)
    stand = [turned(((0.27, 0), (0.28, 0.03), (0.25, 0.07), (0.19, 0.09), (0.16, 0.14), (0.17, 0.17)), (0, 0, 0), "indigo", sides=18),
             turned(((0.19, 0), (0.2, 0.015), (0.18, 0.03)), (0, 0.16, 0), "gold_sky_dark", sides=16, mat="metal"),
             turned(((0.07, 0), (0.045, 0.1), (0.04, 0.45), (0.06, 0.5), (0.04, 0.55), (0.036, 0.78), (0.05, 0.82)),
                    (0, 0.19, 0), "gold_sky_dark", sides=12, mat="metal"),
             ball(0.055, (0, 1.05, 0), "gold_sky", sides=12, rings=8, mat="metal"),
             slab(_star_points(0.12), 0.04, (0, 1.2, 0), "gold_sky", bevel=0.012),
             tube([(0, 1.05, 0), (0, 1.14, 0)], 0.016, "gold_sky_dark", sides=6, mat="metal")]
    for i in range(8):
        angle = math.tau * i / 8
        stand.append(ball(0.014, (0.262 * math.cos(angle), 0.05, 0.262 * math.sin(angle)), "gold_sky", sides=5, rings=4))
    save("hub_scale_stand", {"Stand": stand}, 1400)

    beam = [tube([(-0.54, 0, 0), (-0.3, 0.035, 0), (0, 0.05, 0), (0.3, 0.035, 0), (0.54, 0, 0)],
                 [0.02, 0.028, 0.038, 0.028, 0.02], "gold_sky_dark", sides=8, mat="metal")]
    for side in (-1, 1):
        beam.append(ball(0.036, (side * 0.56, 0, 0), "gold_sky", sides=8, rings=6, mat="metal"))
        curl = [(side * (0.2 + 0.05 * math.cos(a)), -0.035 + 0.05 * math.sin(a), 0) for a in
                (math.pi * i / 6 for i in range(-1, 9))]
        beam.append(tube(curl, 0.012, "gold_sky_dark", sides=5, mat="metal"))
    save("hub_scale_beam", {"Beam": beam}, 700)

    pan = [turned(((0.05, -0.035), (0.13, -0.03), (0.2, 0.0), (0.24, 0.045), (0.25, 0.045), (0.235, 0.02), (0.19, 0.012),
                   (0.0, 0.008)), (0, -0.56, 0), "gold_sky_dark", sides=18, mat="metal"),
           ball(0.022, (0, -0.01, 0), "gold_sky", sides=7, rings=5, mat="metal")]
    for i in range(3):
        angle = math.tau * i / 3 + math.pi / 6
        pan.append(tube([(0, -0.015, 0), (0.235 * math.cos(angle), -0.52, 0.235 * math.sin(angle))], 0.008, "tile_cold_dark",
                        sides=5, mat="metal"))
    save("hub_scale_pan", {"Pan": pan}, 700)

    weight = [turned(((0.1, 0), (0.105, 0.02), (0.08, 0.13), (0.06, 0.15)), (0, -0.55, 0), "tile_cold_dark", sides=12, mat="metal"),
              tube([(0.035 * math.cos(a), -0.4 + 0.04 * math.sin(a), 0) for a in (math.pi * i / 6 for i in range(7))], 0.011,
                   "tile_cold_dark", sides=5, mat="metal"),
              slab(_star_points(0.035), 0.012, (0, -0.48, 0.09), "gold_sky", bevel=0.003)]
    save("hub_scale_weight", {"Weight": weight}, 500)

    book = []
    for side in (-1, 1):
        book.append(box((0.3, 0.014, 0.23), (0, side * 0.034, 0), "indigo", bevel=0.006))
    book.append(box((0.28, 0.055, 0.21), (0.006, 0, 0), "cream_light", bevel=0.005))
    book.append(tube([(-0.148, 0, -0.112), (-0.148, 0, 0.112)], 0.038, "indigo_dark", sides=8))
    book.append(slab(_star_points(0.055), 0.012, (0, 0.044, 0), "gold_sky", bevel=0.003, turn=(-90, 0, 0)))
    for x in (-0.13, 0.13):
        for z in (-0.095, 0.095):
            book.append(box((0.045, 0.084, 0.045), (x, 0, z), "gold_sky_dark", bevel=0.008, mat="metal"))
    save("hub_scale_book", {"Book": book}, 700)

    scrap = [turned(((0.06, 0), (0.062, 0.01), (0.058, 0.02), (0.058, 0.13), (0.062, 0.14), (0.055, 0.15)), (0, -0.075, 0),
                    "red_promo", sides=12),
             turned(((0.0595, 0), (0.0595, 0.05)), (0, -0.03, 0), "cream_light", sides=12),
             tube([(0.1, -0.03, 0.05), (0.14, 0.02, 0.07), (0.19, 0.0, 0.03)], 0.014, "tile_cold", sides=6, mat="metal"),
             turned(((0.05, 0), (0.05, 0.03), (0.02, 0.035)), (-0.12, -0.075, 0.03), "yellow_market", sides=6, mat="metal")]
    save("hub_scale_scrap", {"Scrap": scrap}, 500)


def stamper():
    fresh(82)
    parts = [box((0.32, 0.03, 0.22), (0, 0.015, 0), "coral", bevel=0.008),
             box((0.3, 0.075, 0.2), (0, 0.065, 0), "wood_honey_dark", bevel=0.022, rounds=2),
             turned(((0.075, 0.1), (0.08, 0.115), (0.04, 0.14), (0.034, 0.19), (0.05, 0.23), (0.068, 0.285), (0.055, 0.335),
                     (0.02, 0.355)), (0, 0, 0), "terracotta", sides=14),
             turned(((0.042, 0), (0.045, 0.012), (0.04, 0.025)), (0, 0.16, 0), "gold_sky_dark", sides=12, mat="metal")]
    save("hub_stamper", {"Stamper": parts}, 700)


def bust():
    """A wizard's head turned in wood, with the nose the trade asks for. Hats rest at y 1.2 and beards
    at 0.94, so the crown and the chin stay where they were; its front is -z."""
    fresh(83)
    parts = [turned(((0.25, 0), (0.26, 0.025), (0.235, 0.06), (0.1, 0.085), (0.06, 0.13), (0.045, 0.22), (0.05, 0.34),
                     (0.072, 0.4), (0.05, 0.46), (0.045, 0.6), (0.06, 0.68)), (0, 0, 0), "wood_honey_dark", sides=14),
             turned(((0.085, 0), (0.095, 0.02), (0.095, 0.045), (0.08, 0.06)), (0, 0.68, 0), "gold_sky_dark", sides=14, mat="metal"),
             turned(((0.085, 0.72), (0.12, 0.745), (0.2, 0.8), (0.262, 0.9), (0.292, 1.02), (0.298, 1.1), (0.28, 1.2),
                     (0.225, 1.3), (0.13, 1.36), (0.03, 1.38)), (0, 0, 0), "wood_honey_light", sides=18, scale=(1, 1, 0.8)),
             ball(0.072, (0, 1.03, -0.28), "wood_honey_light", sides=10, rings=8, scale=(0.9, 0.95, 1.15), turn=(-18, 0, 0))]
    for side in (-1, 1):
        parts.append(ball(0.075, (side * 0.295, 1.05, 0.01), "wood_honey_light", sides=8, rings=6, scale=(0.45, 1.1, 0.75)))
        brow = [(side * x, 1.135 + 0.022 * math.sin(math.pi * k / 4), -z) for k, (x, z) in enumerate(
            ((0.05, 0.24), (0.08, 0.236), (0.115, 0.224), (0.15, 0.206), (0.18, 0.184)))]
        parts.append(tube(brow, [0.008, 0.016, 0.018, 0.014, 0.007], "wood_honey_dark", sides=6))
        # Shut eyes: two lines cut in the wood.
        eye = [(side * x, 1.065 - 0.016 * math.sin(math.pi * k / 4), -z) for k, (x, z) in enumerate(
            ((0.07, 0.233), (0.09, 0.229), (0.11, 0.222), (0.13, 0.213), (0.15, 0.202)))]
        parts.append(tube(eye, 0.007, "wood_honey_dark", sides=5))
    parts.append(box((0.6, 0.29, 0.045), (0, 0.19, -0.6), "gold_sky_dark", bevel=0.016, turn=(40, 0, 0)))
    parts.append(box((0.54, 0.23, 0.03), (0, 0.19 + 0.0129, -0.6 - 0.0153), "indigo", bevel=0.008, turn=(40, 0, 0)))
    parts.append(tube([(0, 0.05, -0.2), (0, 0.06, -0.42), (0, 0.15, -0.58)], 0.026, "wood_honey_dark", sides=6))
    save("hub_cosmetic_bust", {"Bust": parts}, 2200)


def pedestal():
    """The brass fork on top holds a broom at y 1.62, which turns with nothing else of it."""
    fresh(84)
    parts = [turned(((0.56, 0), (0.57, 0.03), (0.53, 0.075), (0.48, 0.1), (0.455, 0.14), (0.45, 0.24), (0.48, 0.27)), (0, 0, 0),
                    "indigo", sides=24),
             turned(((0.49, 0), (0.505, 0.012), (0.505, 0.035), (0.47, 0.045), (0.3, 0.05)), (0, 0.265, 0), "gold_sky_dark",
                    sides=24, mat="metal"),
             turned(((0.16, 0), (0.12, 0.03), (0.06, 0.07), (0.042, 0.14), (0.042, 1.02), (0.06, 1.05), (0.06, 1.1), (0.03, 1.13)),
                    (0, 0.31, 0), "tile_cold_dark", sides=12, mat="metal")]
    for i in range(8):
        angle = math.tau * (i + 0.5) / 8
        parts.append(slab(_star_points(0.05), 0.02, (0.462 * math.sin(angle), 0.19, 0.462 * math.cos(angle)), "gold_sky",
                          bevel=0.005, turn=(0, math.degrees(angle), 0)))
    for side in (-1, 1):
        parts.append(tube([(0, 1.42, 0), (side * 0.07, 1.45, 0), (side * 0.09, 1.52, 0)], 0.018, "gold_sky_dark", sides=6,
                          mat="metal"))
    save("hub_broom_pedestal", {"Pedestal": parts}, 2000)


def rug():
    """The Guild's round rug, its moon and its fringe. 1.35 m of radius, flat enough to walk over."""
    rng = fresh(85)
    parts = []
    for radius, top, tone in ((1.35, 0.018, "gold_sky_dark"), (1.27, 0.022, "indigo"), (1.02, 0.025, "gold_sky"),
                              (0.97, 0.028, "indigo_dark")):
        parts.append(turned(((radius, 0), (radius, top - 0.005), (radius - 0.01, top)), (0, 0, 0), tone, sides=40))
    for i in range(12):
        angle = math.tau * i / 12
        parts.append(slab(_star_points(0.07), 0.006, (1.145 * math.cos(angle), 0.024, 1.145 * math.sin(angle)), "gold_sky", bevel=0,
                          turn=(-90, 90 - math.degrees(angle), 0)))
    moon = [(0.62 * math.cos(a), 0.62 * math.sin(a)) for a in (math.radians(50 + 260 * k / 16) for k in range(17))]
    inner = [(0.2 + 0.5 * math.cos(a), 0.5 * math.sin(a)) for a in (math.radians(290 - 220 * k / 14) for k in range(15))]
    parts.append(_flat(moon + inner, 0.031, "gold_sky"))
    parts.append(slab(_star_points(0.2), 0.006, (0.3, 0.03, 0), "gold_sky", bevel=0, turn=(-90, 0, 0)))
    for i in range(44):
        angle = math.tau * i / 44 + rng.uniform(-0.03, 0.03)
        parts.append(box((0.045, 0.014, 0.12), (1.39 * math.cos(angle), 0.008, 1.39 * math.sin(angle)), "cream_dark", bevel=0,
                         turn=(0, 90 - math.degrees(angle) + rng.uniform(-9, 9), 0)))
    save("hub_mirror_rug", {"Rug": parts}, 2600)


def _flat(outline, y, tone):
    return shape([(x, y, -z) for x, z in outline], [list(range(len(outline)))], tone)


def build():
    screen()
    scale()
    stamper()
    bust()
    pedestal()
    rug()
