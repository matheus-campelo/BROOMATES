import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from toy_helpers import MODELS_DIR, PALETTE, reset_scene

BRAIN_DIR = r"C:\Users\mathe\.gemini\antigravity\brain\f39c9fd9-1972-491f-ac14-af93f9e299ec"
EXTERIOR_PREVIEW_PATH = os.path.join(BRAIN_DIR, "world_batch2_preview.png")
INTERIOR_PREVIEW_PATH = os.path.join(BRAIN_DIR, "world_batch2_interior_preview.png")

MODULES = [
    ("module_06_cold_storage.glb", {"Connector_South", "Connector_East"}),
    ("module_07_stockroom.glb", {"Connector_South", "Connector_North", "Connector_West"}),
    ("module_08_checkouts.glb", {"Connector_South", "Connector_North", "Connector_East", "Connector_West"}),
    ("module_09_manager_office.glb", {"Connector_South"}),
    ("module_10_loading_dock.glb", {"Connector_South", "Connector_West"}),
]

PROPS = [
    "env_gondola_shelf.glb",
    "env_ether_barrel.glb",
    "env_promo_sign.glb",
    "env_wooden_pallet.glb",
]

VALID_UVS = list(PALETTE.values())


def count_tris(obj: bpy.types.Object) -> int:
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    tris = len(bm.faces)
    bm.free()
    return tris


def check_uv_bounds(obj: bpy.types.Object, fname: str) -> None:
    mesh = obj.data
    if not mesh.uv_layers:
        raise RuntimeError(f"{fname} / {obj.name} has no UV layer!")
    uv_data = mesh.uv_layers.active.data
    for i, loop in enumerate(uv_data):
        u, v = loop.uv.x, loop.uv.y
        if not any(abs(u - tu) <= 0.015 and abs(v - tv) <= 0.015 for tu, tv in VALID_UVS):
            raise RuntimeError(f"{fname} / {obj.name} UV out of palette bounds at loop {i}: ({u:.4f}, {v:.4f})")


def audit_single_glb(filename: str, expected_connectors: set[str], max_total_tris: int) -> tuple[int, int]:
    """Import one GLB into an empty scene and verify all contracts strictly (incl. <= 4500 per mesh)."""
    reset_scene()
    path = os.path.join(MODELS_DIR, filename)
    if not os.path.isfile(path):
        raise FileNotFoundError(f"Missing GLB: {path}")

    bpy.ops.import_scene.gltf(filepath=path)
    imported = list(bpy.data.objects)

    total_tris = 0
    max_mesh_tris = 0
    found_connectors: set[str] = set()
    meshes: list[bpy.types.Object] = []
    for o in imported:
        for s in o.scale:
            if abs(s - 1.0) > 1e-3:
                raise RuntimeError(f"{filename} / {o.name} non-unit scale: {tuple(o.scale)}")
        if o.type == "MESH":
            meshes.append(o)
            mtris = count_tris(o)
            if mtris > 4500:
                raise RuntimeError(f"{filename} / {o.name} single mesh tris {mtris} > 4500!")
            max_mesh_tris = max(max_mesh_tris, mtris)
            total_tris += mtris
            check_uv_bounds(o, filename)
        elif o.type == "EMPTY" and o.name.startswith("Connector_"):
            found_connectors.add(o.name)
            if abs(o.location.z) > 0.05:
                raise RuntimeError(f"{filename} / {o.name} Z not ~0: {o.location}")

    if not meshes or total_tris == 0:
        raise RuntimeError(f"{filename} has empty geometry!")
    if total_tris > max_total_tris:
        raise RuntimeError(f"{filename} tri count {total_tris} > {max_total_tris}")
    if found_connectors != expected_connectors:
        raise RuntimeError(f"{filename} connectors mismatch: got {found_connectors}, expected {expected_connectors}")

    print(
        f"AUDIT PASS {filename}: total={total_tris} tris, max_mesh={max_mesh_tris} tris, "
        f"meshes={len(meshes)}, connectors={sorted(found_connectors)}"
    )
    return total_tris, max_mesh_tris


def import_for_stage(filename: str) -> list[bpy.types.Object]:
    path = os.path.join(MODELS_DIR, filename)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.data.objects if o not in before]


def hide_roof_for_preview(objs: list[bpy.types.Object], z_cut: float = 4.49) -> None:
    """Temporarily delete faces above z_cut in preview scene so module interiors are clearly visible."""
    for o in objs:
        if o.type != "MESH":
            continue
        bm = bmesh.new()
        bm.from_mesh(o.data)
        to_del = [f for f in bm.faces if f.calc_center_median().z > z_cut]
        if to_del:
            bmesh.ops.delete(bm, geom=to_del, context="FACES")
            bm.to_mesh(o.data)
            o.data.update()
        bm.free()


def setup_studio_lighting_and_render(
    out_path: str,
    cam_loc: tuple[float, float, float],
    target: tuple[float, float, float],
    ortho_scale: float,
) -> None:
    scene = bpy.context.scene

    bpy.ops.mesh.primitive_plane_add(size=200.0, location=(0.0, 2.0, -0.45))
    bg_plane = bpy.context.active_object
    bg_mat = bpy.data.materials.new("Preview_Floor")
    bg_mat.use_nodes = True
    bsdf = bg_mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.16, 0.19, 0.23, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.9
    bg_plane.data.materials.append(bg_mat)

    sun_data = bpy.data.lights.new(name="KeySun", type="SUN")
    sun_data.energy = 3.3
    sun_data.color = (1.0, 0.945, 0.84)
    sun_obj = bpy.data.objects.new("KeySun", sun_data)
    bpy.context.collection.objects.link(sun_obj)
    sun_obj.rotation_euler = (math.radians(48), math.radians(15), math.radians(-35))

    fill_data = bpy.data.lights.new(name="FillLight", type="AREA")
    fill_data.energy = 22000.0
    fill_data.size = 70.0
    fill_data.color = (0.76, 0.88, 1.0)
    fill_obj = bpy.data.objects.new("FillLight", fill_data)
    bpy.context.collection.objects.link(fill_obj)
    fill_obj.location = Vector((-30.0, -50.0, 48.0))
    fill_obj.rotation_euler = (math.radians(55), 0.0, math.radians(-25))

    world = bpy.data.worlds.new("PreviewWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.30, 0.37, 0.46, 1.0)
    bg.inputs["Strength"].default_value = 0.85
    scene.view_settings.view_transform = "AgX"

    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_obj = bpy.data.objects.new("PreviewCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    cam_obj.location = Vector(cam_loc)
    direction = Vector(target) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam_obj

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 1920
    scene.render.resolution_y = 1080
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = out_path

    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    bpy.ops.render.render(write_still=True)
    print(f"PREVIEW RENDERED: {out_path}")


def render_exterior_sheet() -> None:
    reset_scene()
    module_slots_x = [-40.0, -20.0, 0.0, 20.0, 40.0]
    module_y = 13.5
    for (fname, _), sx in zip(MODULES, module_slots_x):
        objs = import_for_stage(fname)
        root = bpy.data.objects.new(f"Stage_{fname}", None)
        bpy.context.collection.objects.link(root)
        for o in objs:
            if o.parent is None:
                o.parent = root
        root.location = Vector((sx, module_y, 0.0))
        # Angle each module so two exterior facades + rooftop silhouettes read clearly
        yaw = -155.0 if "loading_dock" in fname else -28.0
        root.rotation_euler = (0.0, 0.0, math.radians(yaw))

    prop_slots_x = [-27.0, -9.0, 9.0, 27.0]
    prop_y = -11.5
    for fname, sx in zip(PROPS, prop_slots_x):
        objs = import_for_stage(fname)
        root = bpy.data.objects.new(f"Stage_{fname}", None)
        bpy.context.collection.objects.link(root)
        for o in objs:
            if o.parent is None:
                o.parent = root
        root.location = Vector((sx, prop_y, 0.0))
        root.scale = Vector((4.2, 4.2, 4.2))
        if "promo_sign" in fname:
            yaw = 165.0
        elif "ether_barrel" in fname:
            yaw = 150.0
        else:
            yaw = 25.0
        root.rotation_euler = (0.0, 0.0, math.radians(yaw))

    setup_studio_lighting_and_render(
        EXTERIOR_PREVIEW_PATH,
        cam_loc=(0.0, -56.0, 34.0),
        target=(0.0, 2.0, 2.0),
        ortho_scale=100.0,
    )


def render_interior_sheet() -> None:
    reset_scene()
    module_slots_x = [-40.0, -20.0, 0.0, 20.0, 40.0]
    for (fname, _), sx in zip(MODULES, module_slots_x):
        objs = import_for_stage(fname)
        hide_roof_for_preview(objs, z_cut=4.49)
        root = bpy.data.objects.new(f"Stage_{fname}", None)
        bpy.context.collection.objects.link(root)
        for o in objs:
            if o.parent is None:
                o.parent = root
        root.location = Vector((sx, 0.0, 0.0))
        root.rotation_euler = (0.0, 0.0, math.radians(22.0))

    setup_studio_lighting_and_render(
        INTERIOR_PREVIEW_PATH,
        cam_loc=(0.0, -48.0, 48.0),
        target=(0.0, 0.0, 1.5),
        ortho_scale=104.0,
    )


def main() -> None:
    # Phase 1: strict isolated audit per GLB (including max single-mesh <= 4500 tris)
    for fname, conns in MODULES:
        audit_single_glb(fname, conns, 40000)
    for fname in PROPS:
        audit_single_glb(fname, set(), 5000)

    # Phase 2: render both exterior + env props sheet AND cutaway interior sheet (CYCLES CPU 24 samples)
    render_exterior_sheet()
    render_interior_sheet()


if __name__ == "__main__":
    main()
