import math
import os
import sys
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import common

OUT_IMG = r"C:\Users\mathe\.gemini\antigravity\brain\88cb03d7-a14b-43a1-b58d-d26d7aef822b\enemies_traps_preview.png"

ASSETS = [
    ("enemy_pigeon.glb", True, 12000),
    ("enemy_inspector.glb", True, 12000),
    ("enemy_mannequin.glb", True, 12000),
    ("enemy_rift_shadow.glb", False, 12000),
    ("trap_industrial_fan.glb", False, 5000),
    ("trap_spring_mine.glb", False, 5000),
    ("trap_conveyor.glb", False, 5000),
    ("puzzle_weight_plate_door.glb", False, 5000),
    ("puzzle_launch_seesaw.glb", False, 5000),
]


def audit_glb(filename, expect_rig, max_tris):
    common.reset_scene()
    path = os.path.join(common.MODELS_DIR, filename)
    bpy.ops.import_scene.gltf(filepath=path)

    arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]
    bone_shapes = {
        pb.custom_shape
        for a in arms
        for pb in a.pose.bones
        if pb.custom_shape is not None
    }
    meshes = [o for o in bpy.data.objects if o.type == "MESH" and o not in bone_shapes]
    assert meshes, f"{filename}: no meshes imported"
    if expect_rig:
        assert arms, f"{filename}: expected armature, found none"

    tris = common.tri_count(meshes)
    assert tris <= max_tris, f"{filename}: {tris} tris > {max_tris}"

    per_mesh = {}
    min_z, max_z = 1e9, -1e9
    min_x, max_x = 1e9, -1e9
    min_y, max_y = 1e9, -1e9
    valid_centers = list(common.PALETTE.values())

    for obj in meshes:
        mtris = common.tri_count([obj])
        per_mesh[obj.name] = mtris
        assert mtris <= 4500, f"{filename}/{obj.name}: {mtris} tris > 4500 single-mesh cap"
        for s in obj.scale:
            assert abs(s - 1.0) < 1e-3, f"{filename}/{obj.name}: unapplied scale {tuple(obj.scale)}"
        mw = obj.matrix_world
        for v in obj.data.vertices:
            wp = mw @ v.co
            min_x = min(min_x, wp.x)
            max_x = max(max_x, wp.x)
            min_y = min(min_y, wp.y)
            max_y = max(max_y, wp.y)
            min_z = min(min_z, wp.z)
            max_z = max(max_z, wp.z)
        if obj.data.uv_layers:
            uv_data = obj.data.uv_layers.active.data
            for loop in uv_data:
                u, v = loop.uv.x, loop.uv.y
                ok = any(
                    abs(u - cu) <= 0.015 and abs(v - cv) <= 0.015
                    for cu, cv in valid_centers
                )
                assert ok, f"{filename}/{obj.name}: UV ({u:.4f}, {v:.4f}) outside palette tolerance"

    if filename == "trap_industrial_fan.glb":
        assert any(o.name == "Blades" for o in meshes), "trap_industrial_fan.glb missing 'Blades' mesh"

    print(
        f"AUDIT OK {filename}: total={tris}/{max_tris}, per_mesh={per_mesh}, "
        f"bounds X[{min_x:.2f},{max_x:.2f}] Y[{min_y:.2f},{max_y:.2f}] Z[{min_z:.2f},{max_z:.2f}], "
        f"arms={[a.name for a in arms]}"
    )
    return tris, per_mesh


def import_at(filename, loc, scale=1.0, rot_z=0.0, make_black=False):
    before = set(bpy.data.objects)
    path = os.path.join(common.MODELS_DIR, filename)
    bpy.ops.import_scene.gltf(filepath=path)
    added = [o for o in bpy.data.objects if o not in before]
    roots = [o for o in added if o.parent is None]
    for r in roots:
        r.scale *= scale
        r.rotation_euler.z += rot_z
        r.location += Vector(loc)

    if make_black:
        bmat = bpy.data.materials.get("SilhouetteBlack")
        if bmat is None:
            bmat = bpy.data.materials.new("SilhouetteBlack")
            bmat.use_nodes = True
            nodes = bmat.node_tree.nodes
            links = bmat.node_tree.links
            nodes.clear()
            out = nodes.new("ShaderNodeOutputMaterial")
            emis = nodes.new("ShaderNodeEmission")
            emis.inputs["Color"].default_value = (0.0, 0.0, 0.0, 1.0)
            emis.inputs["Strength"].default_value = 0.0
            links.new(emis.outputs["Emission"], out.inputs["Surface"])
        for o in added:
            if o.type == "MESH":
                o.data.materials.clear()
                o.data.materials.append(bmat)


def render_sheet():
    common.reset_scene()
    scene = bpy.context.scene

    world = bpy.data.worlds.new("PreviewWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.85, 0.84, 0.81, 1.0)
        bg.inputs["Strength"].default_value = 0.85

    enemy_files = ["enemy_pigeon.glb", "enemy_inspector.glb", "enemy_mannequin.glb", "enemy_rift_shadow.glb"]
    enemy_xs = [-5.0, -1.7, 1.7, 5.0]

    # Row 1 (top): Closeups (zoomed 1.65x, angled slightly for sculpting inspection)
    closeup_zs = [6.4, 5.6, 5.8, 5.5]
    for fn, x, cz in zip(enemy_files, enemy_xs, closeup_zs):
        import_at(fn, (x, 0.0, cz), scale=1.65, rot_z=math.radians(15))

    # Row 2: 3/4 Full Views at true relative scale
    for fn, x in zip(enemy_files, enemy_xs):
        import_at(fn, (x, 0.0, 3.1), scale=1.0)

    # Row 3: 25m Black Silhouette Check
    for fn, x in zip(enemy_files, enemy_xs):
        import_at(fn, (x, 0.0, 0.1), scale=1.0, make_black=True)

    # Row 4 (bottom): Traps & Coop Puzzles (positioned cleanly with full margin)
    tp_specs = [
        ("trap_industrial_fan.glb", (-6.2, 0.0, -3.0)),
        ("trap_spring_mine.glb", (-3.7, 0.0, -3.0)),
        ("trap_conveyor.glb", (-1.0, 0.0, -3.0)),
        ("puzzle_weight_plate_door.glb", (2.6, 0.0, -3.0)),
        ("puzzle_launch_seesaw.glb", (6.2, 0.0, -3.0)),
    ]
    for fn, pos in tp_specs:
        import_at(fn, pos, scale=1.0)

    # Bright white card behind Silhouette Row 3
    bpy.ops.mesh.primitive_plane_add(size=1.0, location=(0, -2.2, 1.35), rotation=(math.radians(90), 0, 0))
    card = bpy.context.active_object
    card.scale = (15.0, 3.4, 1.0)
    wmat = bpy.data.materials.new("SilCardWhite")
    wmat.use_nodes = True
    wnodes = wmat.node_tree.nodes
    wlinks = wmat.node_tree.links
    wnodes.clear()
    wout = wnodes.new("ShaderNodeOutputMaterial")
    wemis = wnodes.new("ShaderNodeEmission")
    wemis.inputs["Color"].default_value = (0.96, 0.95, 0.93, 1.0)
    wemis.inputs["Strength"].default_value = 1.0
    wlinks.new(wemis.outputs["Emission"], wout.inputs["Surface"])
    card.data.materials.append(wmat)

    # Warm key (#FFF1D6) + cool rim fill
    key_data = bpy.data.lights.new("KeySun", type="SUN")
    key_data.color = (1.0, 0.945, 0.839)
    key_data.energy = 3.2
    key_obj = bpy.data.objects.new("KeySun", key_data)
    bpy.context.collection.objects.link(key_obj)
    key_obj.rotation_euler = (math.radians(52), math.radians(15), math.radians(215))

    fill_data = bpy.data.lights.new("FillSun", type="SUN")
    fill_data.color = (0.76, 0.86, 1.0)
    fill_data.energy = 1.15
    fill_obj = bpy.data.objects.new("FillSun", fill_data)
    bpy.context.collection.objects.link(fill_obj)
    fill_obj.rotation_euler = (math.radians(65), 0, math.radians(120))

    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 18.8
    cam_obj = bpy.data.objects.new("PreviewCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    target = Vector((0.0, 0.0, 2.55))
    cam_pos = Vector((5.5, 18.0, 6.2))
    cam_obj.location = cam_pos
    direction = (target - cam_pos).normalized()
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 2200
    scene.render.resolution_y = 1650
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = OUT_IMG
    scene.view_settings.view_transform = "AgX"

    os.makedirs(os.path.dirname(OUT_IMG), exist_ok=True)
    bpy.ops.render.render(write_still=True)
    print(f"RENDERED PREVIEW: {OUT_IMG}")


def main():
    for fn, rigged, max_tris in ASSETS:
        audit_glb(fn, rigged, max_tris)
    render_sheet()


if __name__ == "__main__":
    main()
