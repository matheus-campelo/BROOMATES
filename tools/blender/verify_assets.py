"""Headless Blender 5.3.1 QA verifier for BROOMMATES GLB deliverables.

Usage:
  blender --background --factory-startup --python tools/blender/verify_assets.py -- \
    [--out path/to/qa_batch.png] [--no-render] [--silhouette] [--json path/to/report.json] <glb_or_dir ...>

--silhouette draws the wizard, creatures, brooms, hats and beards as black shapes seen from 25 m,
front, side and 3/4, and names each pair of the same kind that looks too alike at that distance.
"""

import itertools
import json
import math
import os
import sys
from collections.abc import Callable
from typing import Any

import bpy
import numpy as np
from mathutils import Vector

EXPECTED_WIZARD_BONES: set[str] = {
    "root", "hips", "spine", "chest", "neck",
    "HeadBone", "HatBone", "BeardBone",
    "upper_arm_r", "forearm_r", "hand_r",
    "upper_arm_l", "forearm_l", "hand_l",
    "thigh_r", "shin_r", "foot_r",
    "thigh_l", "shin_l", "foot_l",
}
EXPECTED_WIZARD_EMPTIES: set[str] = {"HandL", "HandR"}
EXPECTED_WIZARD_MESHES: set[str] = {
    "beard", "belly", "boots", "eyes", "hat", "head", "nose_mouth", "robe",
}
EXPECTED_WIZARD_SHAPE_KEYS: tuple[str, ...] = ("blink", "mouth_o", "effort_grimace")

MODULE_CONNECTORS: dict[str, list[str]] = {
    "module_02_entrance": ["Connector_South", "Connector_North", "Connector_East", "Connector_West"],
    "module_03_aisle_a": ["Connector_South", "Connector_North"],
    "module_04_aisle_b": ["Connector_South", "Connector_East", "Connector_North"],
    "module_05_aisle_c": ["Connector_South", "Connector_North", "Connector_West"],
    "module_06_cold_storage": ["Connector_South", "Connector_East"],
    "module_07_stockroom": ["Connector_South", "Connector_North", "Connector_West"],
    "module_08_checkouts": ["Connector_South", "Connector_North", "Connector_East", "Connector_West"],
    "module_09_manager_office": ["Connector_South"],
    "module_10_loading_dock": ["Connector_South", "Connector_West"],
}

# A flag of two faces back to back is closed but holds nothing, so its volume is only rounding.
FLAT_PART_M3 = 1e-6

BEAUTY_TILE_PX = 448
SILHOUETTE_DISTANCE_M = 25.0
# The player's camera (docs/CONTRACTS.md, 72 degrees tall) at 1080p, so one pixel here is one pixel on screen.
GAME_CAMERA_FOV_DEG = 72.0
GAME_SCREEN_HEIGHT_PX = 1080
SILHOUETTE_TILE_PX = 336
# Side of the square rendered at 25 m, per kind. Each divides SILHOUETTE_TILE_PX, so the sheet enlarges whole pixels.
SILHOUETTE_FRAME_PX: dict[str, int] = {"creature": 112, "broom": 168, "hat": 42, "beard": 42}
SILHOUETTE_VIEWS: dict[str, tuple[float, float, float]] = {
    "FRONT": (0.0, 1.0, 0.0), "SIDE": (1.0, 0.0, 0.0), "3/4": (0.69, 0.69, 0.2),
}
SILHOUETTE_BACKGROUND = 0.96
# The closest pair told apart by eye at 25 m, the chef's hat and the top hat, shares 0.73 of its shape.
TOO_ALIKE_OVERLAP = 0.8

# Compact 3x5 bitmap font for labeling contact sheet tiles without PIL.
FONT_3X5: dict[str, tuple[int, ...]] = {
    "A": (0b010, 0b101, 0b111, 0b101, 0b101), "B": (0b110, 0b101, 0b110, 0b101, 0b110),
    "C": (0b011, 0b100, 0b100, 0b100, 0b011), "D": (0b110, 0b101, 0b101, 0b101, 0b110),
    "E": (0b111, 0b100, 0b110, 0b100, 0b111), "F": (0b111, 0b100, 0b110, 0b100, 0b100),
    "G": (0b011, 0b100, 0b101, 0b101, 0b011), "H": (0b101, 0b101, 0b111, 0b101, 0b101),
    "I": (0b111, 0b010, 0b010, 0b010, 0b111), "J": (0b001, 0b001, 0b001, 0b101, 0b010),
    "K": (0b101, 0b101, 0b110, 0b101, 0b101), "L": (0b100, 0b100, 0b100, 0b100, 0b111),
    "M": (0b101, 0b111, 0b111, 0b101, 0b101), "N": (0b110, 0b101, 0b101, 0b101, 0b101),
    "O": (0b010, 0b101, 0b101, 0b101, 0b010), "P": (0b110, 0b101, 0b110, 0b100, 0b100),
    "Q": (0b010, 0b101, 0b101, 0b111, 0b011), "R": (0b110, 0b101, 0b110, 0b101, 0b101),
    "S": (0b011, 0b100, 0b010, 0b001, 0b110), "T": (0b111, 0b010, 0b010, 0b010, 0b010),
    "U": (0b101, 0b101, 0b101, 0b101, 0b111), "V": (0b101, 0b101, 0b101, 0b101, 0b010),
    "W": (0b101, 0b101, 0b111, 0b111, 0b101), "X": (0b101, 0b101, 0b010, 0b101, 0b101),
    "Y": (0b101, 0b101, 0b010, 0b010, 0b010), "Z": (0b111, 0b001, 0b010, 0b100, 0b111),
    "0": (0b111, 0b101, 0b101, 0b101, 0b111), "1": (0b010, 0b110, 0b010, 0b010, 0b111),
    "2": (0b110, 0b001, 0b010, 0b100, 0b111), "3": (0b110, 0b001, 0b010, 0b001, 0b110),
    "4": (0b101, 0b101, 0b111, 0b001, 0b001), "5": (0b111, 0b100, 0b110, 0b001, 0b110),
    "6": (0b011, 0b100, 0b111, 0b101, 0b111), "7": (0b111, 0b001, 0b010, 0b010, 0b010),
    "8": (0b111, 0b101, 0b111, 0b101, 0b111), "9": (0b111, 0b101, 0b111, 0b001, 0b110),
    "_": (0b000, 0b000, 0b000, 0b000, 0b111), "-": (0b000, 0b000, 0b111, 0b000, 0b000),
    ".": (0b000, 0b000, 0b000, 0b000, 0b010), ":": (0b000, 0b010, 0b000, 0b010, 0b000),
    "/": (0b001, 0b001, 0b010, 0b100, 0b100), " ": (0b000, 0b000, 0b000, 0b000, 0b000),
    "(": (0b010, 0b100, 0b100, 0b100, 0b010), ")": (0b010, 0b001, 0b001, 0b001, 0b010),
}


def draw_text(img: np.ndarray, x: int, y_top: int, text: str,
              color: tuple[float, float, float, float], scale: int = 2) -> None:
    """Blits crisp ASCII text onto an RGBA float32 numpy image (origin bottom-left)."""
    h, w, _ = img.shape
    cx = x
    for ch in text.upper():
        glyph = FONT_3X5.get(ch, FONT_3X5[" "])
        for row_idx, bits in enumerate(glyph):
            for col_idx in range(3):
                if (bits >> (2 - col_idx)) & 1:
                    py0 = h - 1 - (y_top + (row_idx + 1) * scale)
                    py1 = h - 1 - (y_top + row_idx * scale)
                    px0 = cx + col_idx * scale
                    px1 = px0 + scale
                    if px1 > 0 and px0 < w and py1 > 0 and py0 < h:
                        img[max(0, py0):min(h, py1), max(0, px0):min(w, px1)] = color
        cx += 4 * scale


def clear_scene() -> None:
    """Removes all datablocks so each GLB loads into a clean scene without addon_utils resets."""
    for col in (
        bpy.data.objects, bpy.data.meshes, bpy.data.armatures, bpy.data.materials,
        bpy.data.images, bpy.data.cameras, bpy.data.lights, bpy.data.actions,
        bpy.data.collections, bpy.data.worlds, bpy.data.node_groups,
    ):
        for item in list(col):
            col.remove(item, do_unlink=True)


def get_budget_for_stem(stem: str) -> tuple[int, str]:
    """Returns (max_tris, category) per docs/CONTRACTS.md §10."""
    if stem == "char_wizard":
        return 20000, "character"
    if stem.startswith("veh_broom_"):
        return 12000, "broom"
    if stem.startswith("enemy_"):
        return 5000, "enemy"
    if stem in ("hub_dock_island", "hub_ground", "market_walkway", "menu_home") or stem.startswith("module_"):
        return 60000, "module"
    if stem in ("prop_hat_house", "prop_skylight_shop", "hub_office"):
        return 40000, "building"
    return 5000, "prop"


def silhouette_kind(stem: str) -> str | None:
    """Which shapes this one must be told apart from at 25 m, or None when it needs no silhouette."""
    if stem == "char_wizard" or stem.startswith("enemy_"):
        return "creature"
    if stem.startswith("veh_broom_"):
        return "broom"
    if stem.startswith("cosmetic_hat_"):
        return "hat"
    if stem.startswith("cosmetic_beard_"):
        return "beard"
    return None


def compute_world_bounds(mesh_objs: list[bpy.types.Object]) -> tuple[Vector, Vector]:
    """Returns (min_corner, max_corner) across all vertices in world space."""
    min_v = Vector((math.inf, math.inf, math.inf))
    max_v = Vector((-math.inf, -math.inf, -math.inf))
    for obj in mesh_objs:
        mw = obj.matrix_world
        for v in obj.data.vertices:
            wp = mw @ v.co
            min_v.x = min(min_v.x, wp.x)
            min_v.y = min(min_v.y, wp.y)
            min_v.z = min(min_v.z, wp.z)
            max_v.x = max(max_v.x, wp.x)
            max_v.y = max(max_v.y, wp.y)
            max_v.z = max(max_v.z, wp.z)
    return min_v, max_v


def check_scales(objs: list[bpy.types.Object], errors: list[str]) -> None:
    """Verifies scale ~(1,1,1) and zero unapplied negative scale on all objects."""
    for obj in objs:
        sx, sy, sz = obj.scale
        if sx <= 0.0 or sy <= 0.0 or sz <= 0.0:
            errors.append(f"Negative/zero scale on '{obj.name}': ({sx:.3f}, {sy:.3f}, {sz:.3f})")
        elif abs(sx - 1.0) > 1e-3 or abs(sy - 1.0) > 1e-3 or abs(sz - 1.0) > 1e-3:
            errors.append(f"Unapplied non-unit scale on '{obj.name}': ({sx:.3f}, {sy:.3f}, {sz:.3f})")


def check_winding(meshes: list[bpy.types.Object], errors: list[str]) -> None:
    """Finds closed parts whose faces look inward. Inside a bigger part that is right: a hollow one's inner wall."""
    for obj in meshes:
        # The file splits a corner for each normal and UV, so the place says which faces touch.
        places = [tuple(round(c, 4) for c in vert.co) for vert in obj.data.vertices]
        faces = [tuple(places[i] for i in tri.vertices) for tri in obj.data.loop_triangles]
        faces = [face for face in faces if len(set(face)) == 3]
        at_place: dict[tuple[float, ...], list[int]] = {}
        for index, face in enumerate(faces):
            for place in face:
                at_place.setdefault(place, []).append(index)
        closed: list[tuple[float, Vector, Vector]] = []
        while at_place:
            part: set[int] = set()
            reached = [next(iter(at_place))]
            while reached:
                for index in at_place.pop(reached.pop(), ()):
                    if index not in part:
                        part.add(index)
                        reached.extend(faces[index])
            corners = [faces[index] for index in part]
            edges = {edge for a, b, c in corners for edge in ((a, b), (b, c), (c, a))}
            if any((b, a) not in edges for a, b in edges):
                continue
            volume = sum(Vector(a).dot(Vector(b).cross(Vector(c))) for a, b, c in corners) / 6.0
            points = list(zip(*(place for face in corners for place in face)))
            closed.append((volume, Vector(map(min, points)), Vector(map(max, points))))
        for volume, low, high in closed:
            inner_wall = any(
                other > -volume and all(low[i] >= o_low[i] and high[i] <= o_high[i] for i in range(3))
                for other, o_low, o_high in closed
            )
            if volume < -FLAT_PART_M3 and not inner_wall:
                middle = [round(c, 2) for c in (low + high) * 0.5]
                errors.append(f"Part of '{obj.name}' at {middle} is wound inside out ({volume:.6f} m3)")


def check_wizard(objs: list[bpy.types.Object], errors: list[str], warnings: list[str]) -> dict[str, Any]:
    """Enforces all CI contracts for char_wizard.glb (tests/wizard_visual_tests.gd)."""
    armatures = [o for o in objs if o.type == "ARMATURE"]
    meshes = [o for o in objs if o.type == "MESH"]
    empties = [o for o in objs if o.type == "EMPTY"]

    info: dict[str, Any] = {}
    if len(armatures) != 1:
        errors.append(f"char_wizard expected 1 Armature, found {len(armatures)}")
    else:
        bones = {b.name for b in armatures[0].data.bones}
        info["bone_count"] = len(bones)
        if bones != EXPECTED_WIZARD_BONES:
            missing = sorted(EXPECTED_WIZARD_BONES - bones)
            extra = sorted(bones - EXPECTED_WIZARD_BONES)
            errors.append(f"Wizard bones mismatch (count={len(bones)}): missing={missing}, extra={extra}")

    empty_names = {o.name for o in empties}
    if not EXPECTED_WIZARD_EMPTIES.issubset(empty_names):
        errors.append(f"Missing wizard empties: {sorted(EXPECTED_WIZARD_EMPTIES - empty_names)}")

    mesh_names = {o.name for o in meshes}
    if mesh_names != EXPECTED_WIZARD_MESHES:
        missing_m = sorted(EXPECTED_WIZARD_MESHES - mesh_names)
        extra_m = sorted(mesh_names - EXPECTED_WIZARD_MESHES)
        errors.append(f"Wizard mesh names mismatch: missing={missing_m}, extra={extra_m}")

    boots = next((o for o in meshes if o.name == "boots"), None)
    if boots is not None:
        b_min, _ = compute_world_bounds([boots])
        info["boots_min_z"] = round(b_min.z, 4)
        if not (-0.05 < b_min.z < 0.08):
            errors.append(f"Wizard boots min Z {b_min.z:.4f} outside (-0.05, 0.08)")

    visible_meshes = [o for o in meshes if o.visible_get()] or meshes
    if visible_meshes:
        w_min, w_max = compute_world_bounds(visible_meshes)
        height = w_max.z - w_min.z
        info["height"] = round(height, 4)
        if not (1.90 <= height <= 2.15):
            errors.append(f"Wizard total height {height:.3f}m outside expected ~2.02m [1.90, 2.15]")

    found_keys: set[str] = set()
    for m in meshes:
        if m.data.shape_keys and m.data.shape_keys.key_blocks:
            for kb in m.data.shape_keys.key_blocks:
                if kb.name in EXPECTED_WIZARD_SHAPE_KEYS:
                    found_keys.add(kb.name)
    info["shape_keys"] = sorted(found_keys)
    missing_keys = [k for k in EXPECTED_WIZARD_SHAPE_KEYS if k not in found_keys]
    if missing_keys:
        errors.append(f"Wizard missing shape keys: {missing_keys}")

    img_names = [img.name for img in bpy.data.images]
    has_atlas = any(name.startswith("atlas_1024_p1") for name in img_names)
    info["images"] = img_names
    if not has_atlas:
        errors.append(f"Wizard missing preserved 'atlas_1024_p1' image (found: {img_names})")

    return info


def check_module_connectors(stem: str, objs: list[bpy.types.Object], errors: list[str]) -> dict[str, list[float]]:
    """Checks required Connector_* empties at module edges and Z~0."""
    expected = MODULE_CONNECTORS.get(stem, [])
    empties = {o.name: o for o in objs if o.type == "EMPTY"}
    found_coords: dict[str, list[float]] = {}

    for cname in expected:
        obj = empties.get(cname)
        if obj is None:
            errors.append(f"Missing connector Empty '{cname}'")
            continue
        loc = obj.matrix_world.translation
        found_coords[cname] = [round(loc.x, 3), round(loc.y, 3), round(loc.z, 3)]
        if abs(loc.z) > 0.15:
            errors.append(f"Connector '{cname}' Z={loc.z:.3f}m not near Z=0")
        if cname == "Connector_North" and (loc.y < 6.0 or abs(loc.x) > 4.0):
            errors.append(f"Connector_North at unexpected pos {found_coords[cname]} (expected +Y edge)")
        elif cname == "Connector_South" and (loc.y > -6.0 or abs(loc.x) > 4.0):
            errors.append(f"Connector_South at unexpected pos {found_coords[cname]} (expected -Y edge)")
        elif cname == "Connector_East" and (loc.x < 6.0 or abs(loc.y) > 4.0):
            errors.append(f"Connector_East at unexpected pos {found_coords[cname]} (expected +X edge)")
        elif cname == "Connector_West" and (loc.x > -6.0 or abs(loc.y) > 4.0):
            errors.append(f"Connector_West at unexpected pos {found_coords[cname]} (expected -X edge)")

    return found_coords


REQUIRED_SUBNODES: dict[str, tuple[str, ...]] = {
    "prop_arcane_horn": ("Bell", "Bulb"),
    "prop_bait_chicken": ("Key",),
    "prop_winch": ("Drum", "Hook"),
    "prop_broom_anchor": ("Anchor", "Rope"),
    "prop_broom_shield": ("Glass", "Frame"),
    "prop_broom_halo": ("Ring",),
    "prop_street_phone": ("Body", "Hood", "Handset"),
    "prop_altar": ("AltarPedestal", "rune_glow", "RuneRing", "Crystal", "Husk", "Beam", "Thread"),
    "prop_grimoire": ("Left", "Right", "Spine"),
    "prop_grimoire_rescue": ("Balloon", "Rope", "Beacon"),
    "prop_contract": ("TopRod", "Sheet", "Bar", "BottomRod"),
    "prop_contract_stamp": ("Stamp",),
    "trap_industrial_fan": ("Blades",),
    "crossing_balloon_chest": ("Balloon", "Whole", "Worn", "Scrap"),
    **dict.fromkeys(
        ("veh_broom_apprentice", "veh_broom_reinforced", "veh_broom_caravel", "veh_broom_turbo"),
        ("Basket", "BasketMesh", "Rim", "WinchMount", "HornMount", "ShieldMount", "AnchorMount"),
    ),
}


def check_special_contracts(stem: str, objs: list[bpy.types.Object], errors: list[str], warnings: list[str]) -> None:
    """Checks per-asset special structural contracts from artist briefs & scenes."""
    names = {o.name for o in objs}
    if stem in ("enemy_pigeon", "enemy_inspector", "enemy_mannequin"):
        if not any(o.type == "ARMATURE" for o in objs):
            errors.append(f"{stem} missing Armature rig")
    for req_node in REQUIRED_SUBNODES.get(stem, ()):
        if req_node not in names:
            errors.append(f"{stem} missing required sub-node '{req_node}' (found: {sorted(names)})")
    if stem.startswith("module_"):
        pass


def setup_studio_render(scene: bpy.types.Scene, res: int) -> bpy.types.Object:
    """Configures fast Cycles CPU studio lighting and camera."""
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 16
    scene.cycles.use_denoising = False
    scene.cycles.max_bounces = 3
    scene.cycles.diffuse_bounces = 2
    scene.cycles.glossy_bounces = 1
    scene.render.resolution_x = res
    scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "AgX"

    world = bpy.data.worlds.new("QAStudioWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.38, 0.42, 0.48, 1.0)
        bg.inputs[1].default_value = 0.7

    key_data = bpy.data.lights.new("QAKey", type="SUN")
    key_data.energy = 3.2
    key_data.color = (1.0, 0.945, 0.839)  # #FFF1D6 warm sunlight
    key_obj = bpy.data.objects.new("QAKey", key_data)
    scene.collection.objects.link(key_obj)
    key_obj.rotation_euler = (math.radians(52), math.radians(15), math.radians(-35))

    fill_data = bpy.data.lights.new("QAFill", type="SUN")
    fill_data.energy = 1.0
    fill_data.color = (0.78, 0.86, 1.0)
    fill_obj = bpy.data.objects.new("QAFill", fill_data)
    scene.collection.objects.link(fill_obj)
    fill_obj.rotation_euler = (math.radians(120), 0.0, math.radians(140))

    cam_data = bpy.data.cameras.new("QACam")
    cam_data.lens = 42.0
    cam_data.clip_end = 500.0
    cam_obj = bpy.data.objects.new("QACam", cam_data)
    scene.collection.objects.link(cam_obj)
    scene.camera = cam_obj
    return cam_obj


def aim_camera(cam_obj: bpy.types.Object, target: Vector, cam_pos: Vector) -> None:
    cam_obj.location = cam_pos
    direction = target - cam_pos
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def render_to_array(scene: bpy.types.Scene, tmp_png: str) -> np.ndarray:
    """Renders current scene to PNG and loads pixel buffer as (H, W, 4) float32."""
    scene.render.filepath = tmp_png
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(tmp_png, check_existing=False)
    w, h = img.size
    arr = np.array(img.pixels[:], dtype=np.float32).reshape((h, w, 4))
    bpy.data.images.remove(img)
    return arr


def render_tiles_for_asset(
    stem: str,
    mesh_objs: list[bpy.types.Object],
    tmp_dir: str,
) -> list[tuple[str, np.ndarray]]:
    """Renders beauty 3/4 tile and (when applicable) 25m + close black silhouette tiles."""
    scene = bpy.context.scene
    cam = setup_studio_render(scene, BEAUTY_TILE_PX)
    b_min, b_max = compute_world_bounds(mesh_objs)
    center = (b_min + b_max) * 0.5
    size = b_max - b_min
    radius = max(size.length * 0.5, 0.25)

    view_dir = Vector((0.72, 0.65, 0.34)).normalized()
    dist = radius / math.tan(math.radians(17.0)) * 1.15
    aim_camera(cam, center, center + view_dir * dist)
    tmp_png = os.path.join(tmp_dir, "_qa_tile_tmp.png")
    tiles: list[tuple[str, np.ndarray]] = [("BEAUTY", render_to_array(scene, tmp_png))]

    if silhouette_kind(stem) in ("creature", "broom"):
        sil_dir = Vector((0.88, 0.42, 0.14)).normalized()
        tiles.append(("SIL_ZOOM", render_silhouette(scene, center, sil_dir * dist, tmp_png)))
        cam.data.lens = 50.0
        tiles.append(("SIL_25M", render_silhouette(scene, center, sil_dir * SILHOUETTE_DISTANCE_M, tmp_png)))

    if os.path.exists(tmp_png):
        os.remove(tmp_png)
    return tiles


def render_silhouette(scene: bpy.types.Scene, center: Vector, offset: Vector, tmp_png: str) -> np.ndarray:
    """How much of each pixel the asset covers, 0 to 1, as (H, W)."""
    scene.render.film_transparent = True
    aim_camera(scene.camera, center, center + offset)
    return render_to_array(scene, tmp_png)[:, :, 3]


def render_silhouette_views(
    stem: str,
    mesh_objs: list[bpy.types.Object],
    tmp_dir: str,
) -> list[tuple[str, np.ndarray]]:
    """Renders the front, side and 3/4 shapes at the size they have on the player's screen from 25 m."""
    scene = bpy.context.scene
    frame_px = SILHOUETTE_FRAME_PX[silhouette_kind(stem)]
    cam = setup_studio_render(scene, frame_px)
    half_screen = math.tan(math.radians(GAME_CAMERA_FOV_DEG * 0.5))
    cam.data.angle = 2.0 * math.atan(half_screen * frame_px / GAME_SCREEN_HEIGHT_PX)
    b_min, b_max = compute_world_bounds(mesh_objs)
    center = (b_min + b_max) * 0.5
    tmp_png = os.path.join(tmp_dir, "_qa_tile_tmp.png")
    tiles: list[tuple[str, np.ndarray]] = []
    for view, direction in SILHOUETTE_VIEWS.items():
        offset = Vector(direction).normalized() * SILHOUETTE_DISTANCE_M
        shape = render_silhouette(scene, center, offset, tmp_png)
        if max(shape[0].max(), shape[-1].max(), shape[:, 0].max(), shape[:, -1].max()) > 0.0:
            raise ValueError(f"{stem} does not fit SILHOUETTE_FRAME_PX: {frame_px} px in the {view} view")
        tiles.append((view, shape))
    os.remove(tmp_png)
    return tiles


def compare_silhouettes(entries: list[tuple[dict[str, Any], list[tuple[str, np.ndarray]]]]) -> None:
    """Writes into each report its closest shape of the same kind, and warns about pairs too alike at 25 m."""
    for (rep_a, tiles_a), (rep_b, tiles_b) in itertools.combinations(entries, 2):
        if silhouette_kind(rep_a["stem"]) != silhouette_kind(rep_b["stem"]):
            continue
        overlaps = [
            float(np.minimum(a, b).sum() / np.maximum(a, b).sum())
            for (_, a), (_, b) in zip(tiles_a, tiles_b)
        ]
        overlap = round(sum(overlaps) / len(overlaps), 2)
        for rep, other in ((rep_a, rep_b), (rep_b, rep_a)):
            if overlap > rep.get("closest_silhouette", ("", -1.0))[1]:
                rep["closest_silhouette"] = (other["stem"], overlap)
            if overlap > TOO_ALIKE_OVERLAP:
                rep["warnings"].append(f"Silhouette covers {overlap:.0%} of the same area as '{other['stem']}' at 25 m")


TileRenderer = Callable[[str, list[bpy.types.Object], str], list[tuple[str, np.ndarray]]]


def audit_single_glb(
    glb_path: str, renderer: TileRenderer | None, tmp_dir: str
) -> tuple[dict[str, Any], list[tuple[str, np.ndarray]]]:
    """Audits one GLB in a clean scene and draws the tiles the renderer makes of it."""
    clear_scene()
    abs_path = os.path.abspath(glb_path)
    stem = os.path.splitext(os.path.basename(abs_path))[0]
    errors: list[str] = []
    warnings: list[str] = []

    if not os.path.isfile(abs_path):
        return {
            "file": glb_path, "stem": stem, "passed": False,
            "errors": [f"File not found: {abs_path}"], "warnings": [],
        }, []

    file_bytes = os.path.getsize(abs_path)
    # The importer would count its own mark for the bones, 80 triangles that are not in the file.
    bpy.ops.import_scene.gltf(filepath=abs_path, disable_bone_shape=True)
    objs = list(bpy.data.objects)
    meshes = [o for o in objs if o.type == "MESH"]

    if not meshes:
        errors.append("No MESH objects imported")

    total_tris = 0
    max_mesh_tris = 0
    max_mesh_name = ""
    for m in meshes:
        m.data.calc_loop_triangles()
        m_tris = len(m.data.loop_triangles)
        total_tris += m_tris
        if m_tris > max_mesh_tris:
            max_mesh_tris = m_tris
            max_mesh_name = m.name
    if total_tris <= 0:
        errors.append("Geometry has 0 triangles")

    check_scales(objs, errors)
    check_winding(meshes, errors)
    budget, category = get_budget_for_stem(stem)
    if total_tris > budget:
        errors.append(f"Tri count {total_tris} exceeds {category} budget {budget}")
    if stem != "char_wizard" and max_mesh_tris > 5000:
        errors.append(
            f"Single mesh '{max_mesh_name}' has {max_mesh_tris} tris > 5000 perf_check.gd cap (split into sub-meshes)"
        )
    elif stem != "char_wizard" and max_mesh_tris > 4500:
        warnings.append(f"Single mesh '{max_mesh_name}' has {max_mesh_tris} tris > 4500 target (near 5000 cap)")
    if stem.startswith("cosmetic_") and total_tris > 2500:
        warnings.append(f"Cosmetic tri count {total_tris} exceeds brief target 2500 (still <= 5000)")

    if stem == "char_wizard" and file_bytes <= 100 * 1024:
        errors.append(f"char_wizard.glb size {file_bytes} B <= 100 KB minimum")

    mat_count = sum(len(m.data.materials) for m in meshes)
    if meshes and mat_count == 0:
        warnings.append("No materials assigned on any mesh")

    visible_meshes = [o for o in meshes if o.visible_get()] or meshes
    b_min, b_max = compute_world_bounds(visible_meshes) if visible_meshes else (Vector((0, 0, 0)), Vector((0, 0, 0)))
    dims = b_max - b_min

    extra: dict[str, Any] = {}
    if stem == "char_wizard":
        extra["wizard"] = check_wizard(objs, errors, warnings)
    elif stem.startswith("module_"):
        extra["connectors"] = check_module_connectors(stem, objs, errors)
    check_special_contracts(stem, objs, errors, warnings)

    tiles: list[tuple[str, np.ndarray]] = []
    if renderer is not None and visible_meshes:
        tiles = renderer(stem, visible_meshes, tmp_dir)

    report = {
        "file": glb_path.replace("\\", "/"),
        "stem": stem,
        "category": category,
        "size_kb": round(file_bytes / 1024.0, 1),
        "tris": total_tris,
        "budget_tris": budget,
        "max_mesh_tris": max_mesh_tris,
        "max_mesh_name": max_mesh_name,
        "min_z": round(b_min.z, 3),
        "max_z": round(b_max.z, 3),
        "dims": [round(dims.x, 3), round(dims.y, 3), round(dims.z, 3)],
        "passed": len(errors) == 0,
        "errors": errors,
        "warnings": warnings,
        **extra,
    }
    return report, tiles


def paint_silhouette(coverage: np.ndarray, tile_px: int) -> np.ndarray:
    """Black on white, enlarged by whole pixels to the tile's size."""
    zoom = tile_px // coverage.shape[0]
    tone = np.repeat(np.repeat(1.0 - coverage, zoom, axis=0), zoom, axis=1) * SILHOUETTE_BACKGROUND
    return np.dstack((tone, tone, tone, np.ones_like(tone)))


def save_contact_sheet(
    entries: list[tuple[dict[str, Any], list[tuple[str, np.ndarray]]]],
    out_path: str,
    tile_px: int = BEAUTY_TILE_PX,
    max_cols: int = 4,
) -> None:
    """Assembles labeled tiles into a grid contact sheet PNG."""
    flat_tiles: list[tuple[dict[str, Any], str, np.ndarray]] = []
    for rep, tiles in entries:
        for tag, arr in tiles:
            flat_tiles.append((rep, tag, paint_silhouette(arr, tile_px) if arr.ndim == 2 else arr))
    if not flat_tiles:
        return

    tile_h = tile_w = tile_px
    label_h = 34
    cell_h = tile_h + label_h
    cols = min(max_cols, len(flat_tiles))
    rows = math.ceil(len(flat_tiles) / cols)
    sheet = np.full((rows * cell_h, cols * tile_w, 4), (0.11, 0.12, 0.14, 1.0), dtype=np.float32)

    for idx, (rep, tag, arr) in enumerate(flat_tiles):
        r = idx // cols
        c = idx % cols
        y_img0 = (rows - 1 - r) * cell_h
        x0 = c * tile_w
        sheet[y_img0:y_img0 + tile_h, x0:x0 + tile_w] = arr

        # Label bar above the tile (remember origin is bottom-left in Blender image buffer).
        bar_y0 = y_img0 + tile_h
        status = "PASS" if rep["passed"] else "FAIL"
        bar_col = (0.12, 0.30, 0.18, 1.0) if rep["passed"] else (0.42, 0.12, 0.12, 1.0)
        sheet[bar_y0:bar_y0 + label_h, x0:x0 + tile_w] = bar_col

        y_text_top = r * cell_h + 6
        line1 = f"{rep['stem'][:24]} [{tag}]"
        line2 = f"{status} {rep['tris']}/{rep['budget_tris']}T Z:{rep['min_z']}"
        if "closest_silhouette" in rep:
            line2 = "CLOSEST {} {:.2f}".format(*rep["closest_silhouette"])
        draw_text(sheet, x0 + 8, y_text_top, line1, (1.0, 1.0, 1.0, 1.0), scale=2)
        draw_text(sheet, x0 + 8, y_text_top + 14, line2, (0.90, 0.92, 0.80, 1.0), scale=2)

    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    out_img = bpy.data.images.new("QAContactSheet", width=cols * tile_w, height=rows * cell_h, alpha=True)
    out_img.pixels.foreach_set(sheet.ravel())
    out_img.filepath_raw = out_path
    out_img.file_format = "PNG"
    out_img.save()
    bpy.data.images.remove(out_img)


def expand_targets(raw_args: list[str]) -> list[str]:
    paths: list[str] = []
    for arg in raw_args:
        if os.path.isdir(arg):
            for name in sorted(os.listdir(arg)):
                if name.lower().endswith(".glb"):
                    paths.append(os.path.join(arg, name))
        else:
            paths.append(arg)
    return paths


def main() -> int:
    argv = sys.argv
    args = argv[argv.index("--") + 1:] if "--" in argv else []

    out_png: str | None = None
    out_json: str | None = None
    render_tiles = True
    silhouettes_only = False
    targets: list[str] = []

    i = 0
    while i < len(args):
        if args[i] == "--out" and i + 1 < len(args):
            out_png = args[i + 1]
            i += 2
        elif args[i] == "--json" and i + 1 < len(args):
            out_json = args[i + 1]
            i += 2
        elif args[i] == "--no-render":
            render_tiles = False
            i += 1
        elif args[i] == "--silhouette":
            silhouettes_only = True
            i += 1
        else:
            targets.append(args[i])
            i += 1

    glbs = expand_targets(targets)
    if silhouettes_only:
        glbs = [glb for glb in glbs if silhouette_kind(os.path.splitext(os.path.basename(glb))[0])]
    if not glbs:
        print("ERROR: No .glb files specified.", file=sys.stderr)
        return 2

    tmp_dir = os.path.dirname(os.path.abspath(out_png)) if out_png else os.getcwd()
    os.makedirs(tmp_dir, exist_ok=True)

    renderer: TileRenderer | None = None
    if silhouettes_only:
        renderer = render_silhouette_views
    elif render_tiles and out_png:
        renderer = render_tiles_for_asset

    entries: list[tuple[dict[str, Any], list[tuple[str, np.ndarray]]]] = []
    all_passed = True
    for glb in glbs:
        rep, tiles = audit_single_glb(glb, renderer, tmp_dir)
        entries.append((rep, tiles))
        if not rep["passed"]:
            all_passed = False

    if silhouettes_only:
        compare_silhouettes(entries)
        if out_png:
            # Two assets a row, three views each.
            save_contact_sheet(entries, out_png, SILHOUETTE_TILE_PX, 6)
    elif renderer is not None:
        save_contact_sheet(entries, out_png)
    if out_png and renderer is not None:
        print(f"CONTACT_SHEET: {out_png}")

    reports = [rep for rep, _ in entries]
    if out_json:
        os.makedirs(os.path.dirname(os.path.abspath(out_json)), exist_ok=True)
        with open(out_json, "w", encoding="utf-8") as fh:
            json.dump(reports, fh, indent=2)

    print("=== QA VERIFICATION SUMMARY ===")
    for rep in reports:
        tag = "PASS" if rep["passed"] else "FAIL"
        print(
            f"[{tag}] {rep['file']} | {rep.get('size_kb', 0)} KB | "
            f"{rep.get('tris', 0)}/{rep.get('budget_tris', 0)} tris "
            f"(max_mesh={rep.get('max_mesh_name', '')}:{rep.get('max_mesh_tris', 0)}) | "
            f"Z=[{rep.get('min_z')}, {rep.get('max_z')}] | dims={rep.get('dims')}"
        )
        if "closest_silhouette" in rep:
            print("  SIL : closest is {} ({:.2f} of the area in common)".format(*rep["closest_silhouette"]))
        for w in rep.get("warnings", []):
            print(f"  WARN: {w}")
        for e in rep.get("errors", []):
            print(f"  ERR : {e}")
        if "connectors" in rep:
            print(f"  CONN: {rep['connectors']}")
        if "wizard" in rep:
            print(f"  WIZ : {rep['wizard']}")

    return 0 if all_passed else 1


if __name__ == "__main__":
    sys.exit(main())
