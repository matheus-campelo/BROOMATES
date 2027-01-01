"""Builds the models of the home island (M4.4a), all of them or the modules named after --:

  blender --background --factory-startup --python tools/blender/hub_final/build.py -- [ground ...]
  python3 tools/blender/fix_glb_imports.py   # before Godot opens a new model for the second time
"""

import importlib
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

MODULES = ["ground", "dock", "village", "office", "furniture", "signs", "power", "yard", "menu", "carried"]


def main():
    named = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for module in named or MODULES:
        importlib.import_module(module).build()


main()
