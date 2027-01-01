"""Builds modules 08 to 10 of the market (M4.5a), all of them or the ones named after --:

  blender --background --factory-startup --python tools/blender/market_8_10/build.py -- [checkouts ...]
  python3 tools/blender/fix_glb_imports.py   # before Godot opens a new model for the second time
"""

import importlib
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path += [HERE, os.path.join(HERE, "..", "hub_final"), os.path.join(HERE, "..", "world_batch2")]

MODULES = ["checkouts", "office", "dock"]


def main():
    named = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for module in named or MODULES:
        importlib.import_module(module).build()


main()
