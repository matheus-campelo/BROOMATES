"""Render 2560x1440 studio beauty + 25m silhouette sheet for all 4 brooms & 8 hero/vehicle props."""

import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import toy_lib as tl

OUT_PATH = os.path.join(tl.REPO_ROOT, "builds", "previews", "brooms_hero_preview.png")

BROOMS = [
    "veh_broom_apprentice.glb",
    "veh_broom_reinforced.glb",
    "veh_broom_caravel.glb",
    "veh_broom_turbo.glb",
]

PROPS = [
    ("prop_winch.glb", 2.9, (math.radians(-16.0), 0.0, math.radians(148.0)), -2.65),
    ("prop_broom_anchor.glb", 2.6, (math.radians(-10.0), 0.0, math.radians(28.0)), -2.10),
    ("prop_broom_shield.glb", 0.62, (math.radians(-12.0), 0.0, math.radians(148.0)), -2.60),
    ("prop_broom_halo.glb", 0.42, (math.radians(-18.0), 0.0, 0.0), -2.65),
    ("prop_broom_seat.glb", 2.4, (math.radians(-18.0), 0.0, math.radians(142.0)), -2.85),
    ("prop_arcane_horn.glb", 3.6, (math.radians(-14.0), 0.0, math.radians(120.0)), -2.65),
    ("prop_bait_chicken.glb", 3.0, (math.radians(-12.0), 0.0, math.radians(142.0)), -2.80),
    ("prop_grimoire.glb", 1.35, (math.radians(38.0), 0.0, math.radians(-16.0)), -2.60),
    ("prop_contract.glb", 1.5, (math.radians(-12.0), 0.0, math.radians(-24.0)), -1.95),
    ("prop_book_stand.glb", 1.4, (math.radians(-18.0), 0.0, math.radians(-30.0)), -3.35),
    ("prop_altar.glb", 0.85, (math.radians(-18.0), 0.0, math.radians(-30.0)), -3.35),
]

# Light is mapped for its own fading material, off the palette, and would hide the altar.
LIGHT_SHAFTS = {"Beam", "Beacon"}
HIDDEN = LIGHT_SHAFTS | {"Thread", "Husk"}

REQUIRED_SUBMESHES = {
    "prop_winch.glb": {"Bracket", "Drum", "Hook"},
    "prop_broom_anchor.glb": {"Anchor", "Rope"},
    "prop_broom_shield.glb": {"Glass", "Frame"},
    "prop_arcane_horn.glb": {"Clamp", "Bell", "Bulb"},
    "prop_bait_chicken.glb": {"Body", "Key"},
    "prop_altar.glb": {"AltarPedestal", "rune_glow", "RuneRing", "Crystal", "Husk", "Beam", "Thread"},
}


def setup_studio():
    tl.clear_scene()
    scene = bpy.context.scene
    try:
        scene.render.engine = "CYCLES"
        scene.cycles.device = "CPU"
        scene.cycles.samples = 24
        scene.cycles.use_denoising = True
    except Exception:
        scene.render.engine = "BLENDER_EEVEE"

    scene.render.resolution_x = 2560
    scene.render.resolution_y = 1440
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"

    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    nt = world.node_tree
    bg = nt.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.13, 0.15, 0.20, 1.0)
        bg.inputs["Strength"].default_value = 0.85

    # Warm key directional light (#FFF1D6)
    key_data = bpy.data.lights.new("WarmKey", type="SUN")
    key_data.color = (1.0, 0.945, 0.839)
    key_data.energy = 3.2
    key_data.angle = math.radians(4.0)
    key_obj = bpy.data.objects.new("WarmKey", key_data)
    scene.collection.objects.link(key_obj)
    key_obj.rotation_euler = (math.radians(48.0), math.radians(15.0), math.radians(-35.0))

    # Cool rim/fill area light
    fill_data = bpy.data.lights.new("CoolFill", type="AREA")
    fill_data.color = (0.72, 0.85, 1.0)
    fill_data.energy = 450.0
    fill_data.size = 14.0
    fill_obj = bpy.data.objects.new("CoolFill", fill_data)
    scene.collection.objects.link(fill_obj)
    fill_obj.location = (-8.0, -9.0, 6.0)
    direction = Vector((0.0, 0.0, 0.0)) - fill_obj.location
    fill_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()

    # Light neutral sky card behind middle silhouette row (Row 2)
    bm_card = tl.bm_box((18.0, 0.05, 2.55), center=(0.0, 2.5, 0.35))
    card_mat = bpy.data.materials.new("SilhouetteCardMat")
    card_mat.use_nodes = True
    bsdf = card_mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (0.86, 0.82, 0.74, 1.0)
        bsdf.inputs["Emission Color"].default_value = (0.86, 0.82, 0.74, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 0.85
        bsdf.inputs["Roughness"].default_value = 1.0
    mesh_c = bpy.data.meshes.new("SilCard")
    bm_card.to_mesh(mesh_c)
    bm_card.free()
    obj_c = bpy.data.objects.new("SilCard", mesh_c)
    scene.collection.objects.link(obj_c)
    obj_c.data.materials.append(card_mat)

    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 17.6
    cam_obj = bpy.data.objects.new("PreviewCam", cam_data)
    scene.collection.objects.link(cam_obj)
    cam_obj.location = (0.0, -14.0, 0.1)
    cam_obj.rotation_euler = (math.radians(90.0), 0.0, 0.0)
    scene.camera = cam_obj


def audit_glb(filename, added):
    total_limit = 12000 if filename.startswith("veh_broom_") else 5000
    sub_limit = 4200
    tris_total = 0
    max_sub_tris = 0
    max_uv_drift = 0.0
    mesh_names = set()
    targets = list(tl.PALETTE.values())

    for o in added:
        if o.type != "MESH":
            continue
        mesh_names.add(o.name)
        for v in o.scale:
            assert abs(v - 1.0) < 1e-4, f"{filename} {o.name} non-unit scale {o.scale}"
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        t = len(bm.faces)
        bm.free()
        tris_total += t
        max_sub_tris = max(max_sub_tris, t)
        assert t <= sub_limit, f"{filename} submesh '{o.name}' has {t} > {sub_limit} tris!"
        if o.data.uv_layers and o.name not in LIGHT_SHAFTS:
            uvs = o.data.uv_layers.active.data
            for loop in uvs:
                u, v = loop.uv.x, loop.uv.y
                d = min(max(abs(u - tu), abs(v - tv)) for tu, tv in targets)
                if d > max_uv_drift:
                    max_uv_drift = d

    assert 0 < tris_total <= total_limit, f"{filename} total tris {tris_total} > {total_limit}"
    assert max_uv_drift <= 0.015, f"{filename} UV drift {max_uv_drift:.5f} > 0.015"
    if filename in REQUIRED_SUBMESHES:
        missing = REQUIRED_SUBMESHES[filename] - mesh_names
        assert not missing, f"{filename} missing required meshes {missing} (got {sorted(mesh_names)})"

    print(
        f"[AUDIT PASS] {filename}: total={tris_total}/{total_limit} tris, "
        f"max_sub={max_sub_tris}/{sub_limit}, uv_drift={max_uv_drift:.5f}, meshes={sorted(mesh_names)}"
    )


def import_and_place(filename, loc, scale_val, rot_euler, audit=True, black_mat=None):
    path = os.path.join(tl.MODELS_DIR, filename)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    added = [o for o in bpy.data.objects if o not in before]
    if audit:
        audit_glb(filename, added)

    parent = bpy.data.objects.new(filename + "_Root", None)
    bpy.context.collection.objects.link(parent)
    for o in added:
        if o.parent is None:
            o.parent = parent
        o.hide_render = o.name in HIDDEN
        if black_mat is not None and o.type == "MESH":
            o.data.materials.clear()
            o.data.materials.append(black_mat)
    parent.location = loc
    parent.scale = (scale_val, scale_val, scale_val)
    parent.rotation_euler = rot_euler


def main():
    setup_studio()

    # Pure black matte silhouette material for 25m readability row
    black_mat = bpy.data.materials.new("SilhouetteBlack")
    black_mat.use_nodes = True
    bsdf = black_mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (0.01, 0.01, 0.012, 1.0)
        bsdf.inputs["Roughness"].default_value = 1.0
        bsdf.inputs["Specular IOR Level"].default_value = 0.0

    # Row 1: 4 Brooms 3/4 closeup
    xs_brooms = [-6.0, -2.0, 2.0, 6.0]
    for fname, bx in zip(BROOMS, xs_brooms):
        import_and_place(
            fname,
            (bx, 0.0, 3.15),
            0.96,
            (math.radians(20.0), math.radians(-14.0), math.radians(-42.0)),
            audit=True,
        )

    # Row 2: 4 Brooms 25m black silhouette check (profile + slight elevation)
    for fname, bx in zip(BROOMS, xs_brooms):
        import_and_place(
            fname,
            (bx, 0.0, 0.35),
            0.88,
            (math.radians(10.0), math.radians(-4.0), math.radians(-82.0)),
            audit=False,
            black_mat=black_mat,
        )

    # Row 3: All Hero & Vehicle Props
    step = 16.8 / len(PROPS)
    xs_props = [-8.4 + step * (i + 0.5) for i in range(len(PROPS))]
    for (fname, sc, rot, pz), px in zip(PROPS, xs_props):
        import_and_place(fname, (px, 0.0, pz), sc * step / 2.1, rot, audit=True)

    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    bpy.context.scene.render.filepath = OUT_PATH
    bpy.ops.render.render(write_still=True)
    print(f"[PREVIEW] Rendered to {OUT_PATH}")


if __name__ == "__main__":
    main()
