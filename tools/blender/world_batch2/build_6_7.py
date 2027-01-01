"""Builds the cold room and the stockroom (M4.5a): the two rooms and the models that fill them.

  blender --background --factory-startup --python tools/blender/world_batch2/build_6_7.py -- [rooms|cold_room|stockroom ...]
  python3 tools/blender/fix_glb_imports.py   # before Godot opens a new model for the second time
"""

import importlib
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..", "hub_final")]


def build_rooms():
    from build_modules_6_to_10 import build_module_06_cold_storage, build_module_07_stockroom
    build_module_06_cold_storage()
    build_module_07_stockroom()


def main():
    named = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for part in named or ["rooms", "cold_room", "stockroom"]:
        if part == "rooms":
            build_rooms()
        else:
            importlib.import_module(part).build()


main()
