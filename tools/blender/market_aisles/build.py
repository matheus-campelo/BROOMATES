"""Builds the three aisles of the market (M4.4b, modules 3 to 5), all or the ones named after --:

  blender --background --factory-startup --python tools/blender/market_aisles/build.py -- [aisle_a ...]

goods.py is what they sell, shelving.py the shelves, shell.py the room, and each aisle its own file.
The solids are in the scenes and do not move: what is drawn here keeps to them (docs/CONTRACTS.md 10).
"""

import importlib
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..", "hub_final")]

AISLES = ["aisle_a", "aisle_b", "aisle_c"]


def main():
    named = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for aisle in named or AISLES:
        importlib.import_module(aisle).build()


main()
