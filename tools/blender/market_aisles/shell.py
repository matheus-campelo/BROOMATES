"""What the three aisles have alike: floor, walls, roof, lamps, and how a model is saved."""

import math
import os

from kit import MODELS_DIR, box, fresh, mesh_kit, shape, tube

import build_modules_batch as market
from goods import Stock, frame, moved, retone

HALF = 8.0
DOOR = 2.35
INNER_WALL = 7.42
ROOF_UNDER_Y = 5.0
## tests/perf_check.gd allows 5000 in one mesh, and the contract 60 thousand in a module with its altar.
MOST_IN_A_MESH = 4200
MOST_IN_A_MODEL = 56000


class Room:
    def __init__(self, seed, doors, stripe):
        self.stock = Stock(fresh(seed))
        self.rng = self.stock.rng
        self.doors = doors
        self.floor, self.cliff, self.walls, self.roof = [], [], [], []
        self.fittings, self.glass = [], []
        for side in ("North", "South", "East", "West"):
            market._build_architectural_wall(side, side in doors, self.walls)
            self._stripe(side, stripe)

    def _stripe(self, side, tone):
        """The color of the aisle, around the room over the shelves."""
        spans = ((-5, 5.1), (5, 5.1)) if side in self.doors else ((0, 2 * INNER_WALL),)
        turn = {"North": 0, "South": 180, "East": -90, "West": 90}[side]
        for x, long in spans:
            x = math.copysign((DOOR + INNER_WALL) / 2, x) if x else 0
            stripe = [box((long - 0.03, 0.2, 0.03), (x, 2.72, -INNER_WALL + 0.01), tone, bevel=0.008),
                      box((long - 0.03, 0.06, 0.03), (x, 2.56, -INNER_WALL + 0.01), "cream_light", bevel=0.008)]
            self.walls += moved(stripe, frame((0, 0, 0), (0, turn, 0)))

    def tiles(self, areas, even, odd):
        """The top of the floor, on y 0: squares of 1 m in two tones. areas are (x0, z0, x1, z1)."""
        points, faces, tones = [], [], []
        for x0, z0, x1, z1 in areas:
            for i in range(math.floor(x0), math.ceil(x1)):
                for j in range(math.floor(z0), math.ceil(z1)):
                    west, east, north, south = max(i, x0), min(i + 1, x1), max(j, z0), min(j + 1, z1)
                    first = len(points)
                    points += [(west, 0, south), (east, 0, south), (east, 0, north), (west, 0, north)]
                    faces.append([first, first + 1, first + 2, first + 3])
        made = shape(points, faces, even)
        self.floor.append(retone(made, odd, lambda x, y, z: (math.floor(x) + math.floor(z)) % 2))

    def lamp(self, at, turn=0, lit=True, fallen=0):
        """A tube lamp under the roof. fallen is how many degrees it hangs from one end."""
        x, y, z = at
        drop = math.sin(math.radians(fallen)) * 0.75
        body = [box((0.3, 0.09, 1.5), (0, 0.05, 0), "cream_dark", bevel=0.02),
                box((0.16, 0.06, 1.36), (0, -0.01, 0), "amber_light" if lit else "tile_cold", bevel=0.016,
                    mat="emissive_warm" if lit else "matte")]
        where = frame((x, y - drop, z), (0, turn, 0)) @ frame(turn=(fallen, 0, 0))
        self.roof += moved(body, where)
        for end in (-1, 1) if not fallen else (-1,):
            foot = where @ frame((0, 0.09, end * 0.6))
            self.roof.append(tube([tuple(foot.translation), (foot.translation.x, ROOF_UNDER_Y + 0.02, foot.translation.z)],
                                  0.016, "tile_cold_dark", sides=5))

    def hung(self, points, top=ROOF_UNDER_Y + 0.02):
        """Cables from a torn sheet to the roof, which is what holds it there."""
        for x, y, z in points:
            self.roof.append(tube([(x, y - 0.02, z), (x, top, z)], 0.02, "tile_cold_dark", sides=5))

    def save(self, name, aisle, floor="FloorSlab", roof="RoofSkylightAndHVAC"):
        """aisle starts the name of the meshes that the scene gives a material to."""
        meshes = mesh_kit.pack_into_submeshes([
            (floor, self.floor), ("CliffUnderside", self.cliff), (aisle + "Walls", self.walls), (roof, self.roof),
            ("Fittings", self.fittings), ("Goods", self.stock.made), ("Glass", self.glass)], MOST_IN_A_MESH)
        meshes += market._build_connectors(self.doors)
        mesh_kit.export_glb(meshes, os.path.join(MODELS_DIR, name + ".glb"), MOST_IN_A_MODEL, MOST_IN_A_MESH + 300)
