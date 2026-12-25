"""Render Cycles CPU (24 samples) multi-angle exterior + interior/cutaway sheets for all 15 assets."""

import math
import os
import sys
import bpy
import numpy as np
from mathutils import Euler, Vector

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
MODELS_DIR = os.path.join(REPO_ROOT, "assets", "models")
BRAIN_DIR = r"C:\Users\mathe\.gemini\antigravity\brain\ca4ea535-f31e-4112-b292-f8e37ac8d129"
OUT_MAIN = os.path.join(BRAIN_DIR, "hub_batch1_preview.png")
OUT_DETAIL = os.path.join(BRAIN_DIR, "hub_batch1_modules_detail.png")

# Sheet 1 (4x4 = 16 slots): All 15 assets in hero 3/4 view + 1 Hub close-up
SHEET_MAIN = [
    ("hub_dock_island.glb", (0.78, -0.82, 0.60), 0.80, False),
    ("hub_dock_island.glb", (0.20, -0.95, 0.35), 0.50, False),
    ("hub_guild_terminal.glb", (0.55, 0.85, 0.38), 1.12, False),
    ("hub_arcane_scale.glb", (0.55, 0.85, 0.35), 1.12, False),
    ("hub_star_map.glb", (0.55, 0.85, 0.45), 1.12, False),
    ("hub_cosmetic_mirror.glb", (0.55, 0.85, 0.35), 1.12, False),
    ("hub_repair_workbench.glb", (0.55, 0.85, 0.42), 1.12, False),
    ("prop_skylight_shop.glb", (0.65, 0.80, 0.55), 1.05, False),
    ("prop_sky_rock.glb", (0.72, -0.75, 0.22), 1.05, False),
    ("prop_toy_tree.glb", (0.70, 0.72, 0.32), 1.10, False),
    ("prop_stylized_cloud.glb", (0.60, -0.85, 0.28), 1.08, False),
    ("module_01_parking_lot.glb", (0.75, -0.80, 0.60), 0.98, False),
    ("module_02_entrance.glb", (0.75, -0.80, 0.72), 0.98, False),
    ("module_03_aisle_a.glb", (0.62, -0.75, 0.90), 0.98, False),
    ("module_04_aisle_b.glb", (0.68, -0.72, 0.88), 0.98, False),
    ("module_05_aisle_c.glb", (0.62, -0.75, 0.92), 0.98, False),
]

# Sheet 2 (4x2 = 8 slots): Multi-angle exterior/cliff + cutaway interior views of modules 1-5 & skylight shop
SHEET_DETAIL = [
    ("module_01_parking_lot.glb", (-0.82, 0.55, -0.22), 1.02, False),
    ("module_02_entrance.glb", (0.45, -0.55, 1.15), 0.78, True),
    ("module_03_aisle_a.glb", (0.48, -0.52, 1.20), 0.74, True),
    ("module_04_aisle_b.glb", (0.50, -0.52, 1.18), 0.76, True),
    ("module_05_aisle_c.glb", (0.45, -0.52, 1.22), 0.76, True),
    ("module_03_aisle_a.glb", (-0.85, 0.55, -0.18), 1.02, False),
    ("prop_skylight_shop.glb", (0.45, 0.55, 1.10), 0.82, True),
    ("hub_dock_island.glb", (-0.80, 0.62, -0.25), 0.86, False),
]


def _clear_all():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for col in (bpy.data.meshes, bpy.data.curves, bpy.data.materials,
                bpy.data.cameras, bpy.data.lights, bpy.data.images):
        for item in list(col):
            if item.users == 0:
                col.remove(item)


def _setup_cycles_and_lights(tile_w: int, tile_h: int):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x = tile_w
    scene.render.resolution_y = tile_h
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"

    if scene.world is None:
        scene.world = bpy.data.worlds.new("PreviewWorld")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.34, 0.38, 0.48, 1.0)
        bg.inputs[1].default_value = 0.85

    scene.view_settings.view_transform = "AgX"

    sun_data = bpy.data.lights.new("WarmKey", type="SUN")
    sun_data.energy = 3.4
    sun_data.color = (1.0, 0.945, 0.839)
    sun_obj = bpy.data.objects.new("WarmKey", sun_data)
    sun_obj.rotation_euler = Euler((math.radians(46), math.radians(16), math.radians(-38)), "XYZ")
    scene.collection.objects.link(sun_obj)

    fill_data = bpy.data.lights.new("CoolRim", type="SUN")
    fill_data.energy = 1.05
    fill_data.color = (0.74, 0.86, 1.0)
    fill_obj = bpy.data.objects.new("CoolRim", fill_data)
    fill_obj.rotation_euler = Euler((math.radians(70), math.radians(-22), math.radians(142)), "XYZ")
    scene.collection.objects.link(fill_obj)


def _compute_bounds(objs):
    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    for obj in objs:
        if obj.type != "MESH":
            continue
        for corner in obj.bound_box:
            wc = obj.matrix_world @ Vector(corner)
            mins.x = min(mins.x, wc.x)
            mins.y = min(mins.y, wc.y)
            mins.z = min(mins.z, wc.z)
            maxs.x = max(maxs.x, wc.x)
            maxs.y = max(maxs.y, wc.y)
            maxs.z = max(maxs.z, wc.z)
    return mins, maxs


def _render_grid(items, out_path: str, cols: int, rows: int, tile_w: int, tile_h: int):
    out_path = os.path.abspath(out_path)
    out_dir = os.path.dirname(out_path)
    if out_dir and not os.path.isdir(out_dir):
        os.makedirs(out_dir, exist_ok=True)

    sheet = np.zeros((rows * tile_h, cols * tile_w, 4), dtype=np.float32)
    sheet[:, :, :3] = 0.16
    sheet[:, :, 3] = 1.0
    tmp_tile = os.path.join(out_dir, "_tmp_tile_cycles.png")

    for idx, (fname, dir_vec, dist_mult, hide_roof) in enumerate(items):
        glb_path = os.path.join(MODELS_DIR, fname)
        if not os.path.exists(glb_path):
            raise FileNotFoundError(f"Missing GLB: {glb_path}")

        _clear_all()
        _setup_cycles_and_lights(tile_w, tile_h)
        bpy.ops.import_scene.gltf(filepath=glb_path)
        meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        if hide_roof:
            for m in meshes:
                if "Roof" in m.name:
                    m.hide_render = True

        visible_meshes = [m for m in meshes if not m.hide_render]
        mins, maxs = _compute_bounds(visible_meshes)
        center = (mins + maxs) * 0.5
        radius = (maxs - mins).length * 0.5

        cam_dir = Vector(dir_vec).normalized()
        dist = max(1.8, radius * 2.15 * dist_mult)
        cam_data = bpy.data.cameras.new("PreviewCam")
        cam_data.lens = 38.0
        cam_data.clip_end = 500.0
        cam_obj = bpy.data.objects.new("PreviewCam", cam_data)
        cam_obj.location = center + cam_dir * dist
        cam_obj.rotation_euler = (center - cam_obj.location).normalized().to_track_quat("-Z", "Y").to_euler()
        bpy.context.scene.collection.objects.link(cam_obj)
        bpy.context.scene.camera = cam_obj

        bpy.context.scene.render.filepath = tmp_tile
        bpy.ops.render.render(write_still=True)

        img = bpy.data.images.load(tmp_tile)
        px = np.array(img.pixels[:], dtype=np.float32).reshape((tile_h, tile_w, 4))
        bpy.data.images.remove(img)

        r = idx // cols
        c = idx % cols
        y0 = (rows - 1 - r) * tile_h
        x0 = c * tile_w
        sheet[y0:y0 + tile_h, x0:x0 + tile_w, :] = px

    if os.path.exists(tmp_tile):
        os.remove(tmp_tile)

    out_img = bpy.data.images.new("PreviewSheet", width=cols * tile_w, height=rows * tile_h, alpha=True)
    out_img.pixels.foreach_set(sheet.ravel())
    out_img.filepath_raw = out_path
    out_img.file_format = "PNG"
    out_img.save()
    print(f"[PREVIEW SAVED] {out_path} ({cols * tile_w}x{rows * tile_h})")


if __name__ == "__main__":
    _render_grid(SHEET_MAIN, OUT_MAIN, cols=4, rows=4, tile_w=480, tile_h=360)
    _render_grid(SHEET_DETAIL, OUT_DETAIL, cols=4, rows=2, tile_w=480, tile_h=360)
