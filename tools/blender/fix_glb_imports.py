"""Ensure all GLB imports (except char_wizard.glb) embed textures uncompressed.

Sets `gltf/embedded_image_handling=3` in every `assets/models/*.glb.import`
except `char_wizard.glb.import` so Godot does not extract duplicate
`*_palette_atlas.png` files during import.
"""

from pathlib import Path
import re
import sys


MODELS_DIR = Path(__file__).resolve().parents[2] / "assets" / "models"
SKIP_IMPORTS = {"char_wizard.glb.import"}
TARGET_LINE = "gltf/embedded_image_handling=3"
PATTERN = re.compile(r"^gltf/embedded_image_handling=\d+\s*$", re.MULTILINE)


def update_import_file(import_path: Path) -> bool:
	"""Update or insert gltf/embedded_image_handling=3 in an existing .glb.import file."""
	original = import_path.read_text(encoding="utf-8")
	if PATTERN.search(original):
		updated = PATTERN.sub(TARGET_LINE, original, count=1)
	elif "[params]" in original:
		suffix = "" if original.endswith("\n") else "\n"
		updated = f"{original}{suffix}{TARGET_LINE}\n"
	else:
		suffix = "" if original.endswith("\n") else "\n"
		updated = f"{original}{suffix}\n[params]\n\n{TARGET_LINE}\n"

	if updated == original:
		return False
	import_path.write_text(updated, encoding="utf-8", newline="\n")
	return True


def seed_missing_import(glb_path: Path) -> bool:
	"""Create a minimal .glb.import stub so first Godot import uses embedded images."""
	import_path = Path(f"{glb_path}.import")
	if import_path.exists():
		return False
	stub = (
		"[remap]\n\n"
		'importer="scene"\n'
		'type="PackedScene"\n\n'
		"[params]\n\n"
		f"{TARGET_LINE}\n"
	)
	import_path.write_text(stub, encoding="utf-8", newline="\n")
	return True


def main() -> int:
	if not MODELS_DIR.is_dir():
		print(f"ERROR: Models directory not found: {MODELS_DIR}", file=sys.stderr)
		return 1

	updated_count = 0
	seeded_count = 0
	untouched_count = 0

	for glb_path in sorted(MODELS_DIR.glob("*.glb")):
		import_path = Path(f"{glb_path}.import")
		if import_path.name in SKIP_IMPORTS:
			continue
		if not import_path.exists():
			if seed_missing_import(glb_path):
				seeded_count += 1

	for import_path in sorted(MODELS_DIR.glob("*.glb.import")):
		if import_path.name in SKIP_IMPORTS:
			continue
		if update_import_file(import_path):
			updated_count += 1
		else:
			untouched_count += 1

	print(
		f"fix_glb_imports: updated={updated_count}, seeded={seeded_count}, "
		f"already_ok={untouched_count}, skipped={sorted(SKIP_IMPORTS)}"
	)
	return 0


if __name__ == "__main__":
	raise SystemExit(main())
