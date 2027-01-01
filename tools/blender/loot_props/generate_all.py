"""Generate all 27 loot, scrap, crossing, lore, and active-scene GLBs + render preview sheets.

  blender -b --factory-startup --python tools/blender/loot_props/generate_all.py
  ... -- build_crt_monitor build_truck_horn   # only these, with no preview

The pieces of loot come out without their price tags: run build_tier_tags.py after it.
"""

import math
import os
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

import bpy
from mathutils import Vector

from common import MODELS_DIR, REPO_ROOT, create_material_library, reset_scene
from build_dual_loot import (
    build_arcane_extinguisher,
    build_cash_register,
    build_crt_monitor,
    build_cursed_toaster,
    build_portable_generator,
    build_truck_horn,
)
from build_scrap_loot import (
    build_scrap_barcode_scanner,
    build_scrap_battery_pack,
    build_scrap_bottle_crate,
    build_scrap_broken_part,
    build_scrap_cans_crate,
    build_scrap_expired_can,
    build_scrap_toilet_paper,
)
from build_crossing_and_props import (
    build_crossing_balloon_chest,
    build_crossing_floating_debris,
    build_crossing_gust_cloud,
    build_crossing_wind_ring,
    build_radio_fenda,
    build_shopping_cart,
)
from build_active_props import (
    build_cardboard_box,
    build_landing_pad,
    build_lantern,
    build_mooring_post,
    build_shared_crate,
    build_street_phone,
    build_tumble_pad,
    build_wood_signpost,
)

PREVIEW_DIR = os.path.join(REPO_ROOT, "builds", "previews")
PREVIEW_ALL_PATH = os.path.join(PREVIEW_DIR, "loot_props_preview.png")
PREVIEW_CLOSEUP_PATH = os.path.join(PREVIEW_DIR, "active_props_closeup.png")

BUILDERS = [
    ("CRT Monitor", build_crt_monitor),
    ("Cash Register", build_cash_register),
    ("Generator", build_portable_generator),
    ("Extinguisher", build_arcane_extinguisher),
    ("Cursed Toaster", build_cursed_toaster),
    ("Truck Horn", build_truck_horn),
    ("Expired Can", build_scrap_expired_can),
    ("Broken Part", build_scrap_broken_part),
    ("Bottle Crate", build_scrap_bottle_crate),
    ("Toilet Paper", build_scrap_toilet_paper),
    ("Barcode Scanner", build_scrap_barcode_scanner),
    ("Cans Crate", build_scrap_cans_crate),
    ("Battery Pack", build_scrap_battery_pack),
    ("Wind Ring", build_crossing_wind_ring),
    ("Balloon Chest", build_crossing_balloon_chest),
    ("Floating Debris", build_crossing_floating_debris),
    ("Gust Cloud", build_crossing_gust_cloud),
    ("Radio Fenda", build_radio_fenda),
    ("Shopping Cart", build_shopping_cart),
    ("Shared Crate", build_shared_crate),
    ("Mooring Post", build_mooring_post),
    ("Street Phone", build_street_phone),
    ("Lantern", build_lantern),
    ("Landing Pad", build_landing_pad),
    ("Tumble Pad", build_tumble_pad),
    ("Wood Signpost", build_wood_signpost),
    ("Cardboard Box", build_cardboard_box),
]

CLOSEUP_FILES = {
    "crossing_wind_ring.glb",
    "crossing_floating_debris.glb",
    "prop_shopping_cart.glb",
    "prop_shared_crate.glb",
    "prop_mooring_post.glb",
    "prop_street_phone.glb",
    "prop_lantern.glb",
    "prop_landing_pad.glb",
    "prop_tumble_pad.glb",
    "prop_wood_signpost.glb",
    "prop_cardboard_box.glb",
}


def render_sheet(stats, out_path, cols, spacing_x, spacing_z, target_span, ortho_scale, cam_z, look_z, samples=24):
    """Import GLBs into a clean studio grid with warm key + cool rim lighting and render."""
    reset_scene()
    scene = bpy.context.scene

    world = bpy.data.worlds.new("PreviewWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.85, 0.79, 0.71, 1.0)
        bg.inputs["Strength"].default_value = 0.70

    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"

    bpy.ops.mesh.primitive_plane_add(size=60.0, location=(0, 0, -0.02))
    floor = bpy.context.active_object
    floor_mat = bpy.data.materials.new("StudioFloor")
    floor_mat.use_nodes = True
    bsdf = floor_mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (0.74, 0.68, 0.60, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.92
    floor.data.materials.append(floor_mat)

    rows = math.ceil(len(stats) / cols)
    for idx, info in enumerate(stats):
        glb_path = os.path.join(MODELS_DIR, info["file"])
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=glb_path)
        imported = [o for o in bpy.data.objects if o not in before]

        roots = [o for o in imported if o.parent is None]
        meshes = [o for o in imported if o.type == "MESH"]

        min_v = Vector((1e9, 1e9, 1e9))
        max_v = Vector((-1e9, -1e9, -1e9))
        for m in meshes:
            for v in m.data.vertices:
                wv = m.matrix_world @ v.co
                min_v.x = min(min_v.x, wv.x)
                min_v.y = min(min_v.y, wv.y)
                min_v.z = min(min_v.z, wv.z)
                max_v.x = max(max_v.x, wv.x)
                max_v.y = max(max_v.y, wv.y)
                max_v.z = max(max_v.z, wv.z)

        ext = max_v - min_v
        max_dim = max(ext.x, ext.y, ext.z, 0.01)
        preview_scale = target_span / max_dim

        col = idx % cols
        row = idx // cols
        slot_x = (col - (cols - 1) * 0.5) * spacing_x
        slot_y = 0.0
        slot_z = (rows - 1 - row) * spacing_z

        bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=target_span * 0.56, depth=0.04, location=(slot_x, slot_y, slot_z - 0.02))
        ped = bpy.context.active_object
        ped_mat = bpy.data.materials.new(f"Ped_{idx}")
        ped_mat.use_nodes = True
        p_bsdf = ped_mat.node_tree.nodes.get("Principled BSDF")
        p_bsdf.inputs["Base Color"].default_value = (0.90, 0.85, 0.77, 1.0)
        p_bsdf.inputs["Roughness"].default_value = 0.85
        ped.data.materials.append(ped_mat)

        cx = 0.5 * (min_v.x + max_v.x)
        cy = 0.5 * (min_v.y + max_v.y)
        yaw = -0.58
        cos_y, sin_y = math.cos(yaw), math.sin(yaw)
        rcx = (cx * cos_y - cy * sin_y) * preview_scale
        rcy = (cx * sin_y + cy * cos_y) * preview_scale

        # Group all root objects under one slot empty so multi-mesh GLBs preserve relative offsets!
        slot_root = bpy.data.objects.new(f"SlotRoot_{idx}", None)
        scene.collection.objects.link(slot_root)
        for r in roots:
            r.parent = slot_root
        slot_root.rotation_mode = "XYZ"
        slot_root.scale = (preview_scale, preview_scale, preview_scale)
        slot_root.rotation_euler = (0.0, 0.0, yaw)
        slot_root.location = (
            slot_x - rcx,
            slot_y - rcy,
            slot_z - min_v.z * preview_scale,
        )

    # Warm key directional light (#FFF1D6) + cool rim/fill light
    key_data = bpy.data.lights.new("KeyLight", type="SUN")
    key_data.energy = 2.7
    key_data.color = (1.0, 0.945, 0.839)
    key_obj = bpy.data.objects.new("KeyLight", key_data)
    key_obj.rotation_euler = (math.radians(50), math.radians(15), math.radians(28))
    scene.collection.objects.link(key_obj)

    rim_data = bpy.data.lights.new("RimLight", type="SUN")
    rim_data.energy = 1.05
    rim_data.color = (0.74, 0.86, 1.0)
    rim_obj = bpy.data.objects.new("RimLight", rim_data)
    rim_obj.rotation_euler = (math.radians(60), 0.0, math.radians(-135))
    scene.collection.objects.link(rim_obj)

    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_obj = bpy.data.objects.new("PreviewCam", cam_data)
    cam_obj.location = (0.0, 14.0, cam_z)
    direction = Vector((0.0, 0.0, look_z)) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 1920
    scene.render.resolution_y = 1280
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = out_path

    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    bpy.ops.render.render(write_still=True)
    print(f"Rendered preview sheet -> {out_path}")


def main():
    only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    stats = []
    for label, builder_fn in BUILDERS:
        if only and builder_fn.__name__ not in only:
            continue
        reset_scene()
        mats = create_material_library()
        info = builder_fn(mats)
        stats.append(info)
        print(
            f"[OK] {label:16s} | {info['file']:32s} | total={info['tris']:4d} "
            f"| max_mesh={info['max_mesh_tris']:4d} | dims={info['dims']} "
            f"| min_z={info['min_z']:+.4f} | uv_err={info['max_uv_err']:.4f} | {info['size_kb']:.1f} KB"
        )

    if only:
        return
    render_sheet(
        stats,
        PREVIEW_ALL_PATH,
        cols=6,
        spacing_x=1.85,
        spacing_z=1.55,
        target_span=1.15,
        ortho_scale=11.6,
        cam_z=6.2,
        look_z=2.3,
        samples=24,
    )

    closeup_stats = [s for s in stats if s["file"] in CLOSEUP_FILES]
    render_sheet(
        closeup_stats,
        PREVIEW_CLOSEUP_PATH,
        cols=4,
        spacing_x=2.25,
        spacing_z=1.95,
        target_span=1.45,
        ortho_scale=9.6,
        cam_z=5.4,
        look_z=1.95,
        samples=24,
    )
    print(f"\nALL {len(stats)} GLBs EXPORTED AND VERIFIED.")


if __name__ == "__main__":
    main()
