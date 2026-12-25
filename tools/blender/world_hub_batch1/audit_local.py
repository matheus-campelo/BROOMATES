"""Local verification audit for all 15 Hub, Module 1-5, and World Prop GLBs."""

import os
import sys
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
from palette_materials import PALETTE

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
MODELS_DIR = os.path.join(REPO_ROOT, "assets", "models")

EXPECTED = {
    "hub_dock_island.glb": {"max_tris": 40000, "max_mesh": 4500, "connectors": []},
    "hub_guild_terminal.glb": {"max_tris": 5000, "max_mesh": 4500, "connectors": []},
    "hub_arcane_scale.glb": {"max_tris": 5000, "max_mesh": 4500, "connectors": []},
    "hub_star_map.glb": {"max_tris": 5000, "max_mesh": 4500, "connectors": []},
    "hub_cosmetic_mirror.glb": {"max_tris": 5000, "max_mesh": 4500, "connectors": []},
    "hub_repair_workbench.glb": {"max_tris": 5000, "max_mesh": 4500, "connectors": []},
    "module_01_parking_lot.glb": {"max_tris": 40000, "max_mesh": 4500, "connectors": ["Connector_North"]},
    "module_02_entrance.glb": {"max_tris": 40000, "max_mesh": 4500, "connectors": ["Connector_South", "Connector_North", "Connector_East", "Connector_West"]},
    "module_03_aisle_a.glb": {"max_tris": 40000, "max_mesh": 4500, "connectors": ["Connector_South", "Connector_North"]},
    "module_04_aisle_b.glb": {"max_tris": 40000, "max_mesh": 4500, "connectors": ["Connector_South", "Connector_East", "Connector_North"]},
    "module_05_aisle_c.glb": {"max_tris": 40000, "max_mesh": 4500, "connectors": ["Connector_South", "Connector_North", "Connector_West"]},
    "prop_skylight_shop.glb": {"max_tris": 18000, "max_mesh": 4500, "connectors": []},
    "prop_sky_rock.glb": {"max_tris": 4500, "max_mesh": 4500, "connectors": []},
    "prop_toy_tree.glb": {"max_tris": 4500, "max_mesh": 4500, "connectors": []},
    "prop_stylized_cloud.glb": {"max_tris": 3000, "max_mesh": 4500, "connectors": []},
}

CONN_POS = {
    "Connector_North": Vector((0.0, 8.0, 0.0)),
    "Connector_South": Vector((0.0, -8.0, 0.0)),
    "Connector_East": Vector((8.0, 0.0, 0.0)),
    "Connector_West": Vector((-8.0, 0.0, 0.0)),
}


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for col in (bpy.data.meshes, bpy.data.materials, bpy.data.images):
        for item in list(col):
            if item.users == 0:
                col.remove(item)


def check_uv_palette(mesh_obj):
    uv_layer = mesh_obj.data.uv_layers.active
    if uv_layer is None:
        return False, "Missing UV layer"
    pts = list(PALETTE.values())
    bad = 0
    for loop_uv in uv_layer.data:
        u, v = loop_uv.uv.x, loop_uv.uv.y
        if not any(abs(u - pu) <= 0.015 and abs(v - pv) <= 0.015 for pu, pv in pts):
            bad += 1
    if bad > 0:
        return False, f"{bad} UV loops outside +/-0.015 palette bands"
    return True, "UVs pinned within +/-0.015"


def check_doorway_clearance(conn_name):
    pos = CONN_POS[conn_name]
    depsgraph = bpy.context.evaluated_depsgraph_get()
    if "North" in conn_name or "South" in conn_name:
        sign = 1.0 if "North" in conn_name else -1.0
        for dx in (-1.8, 0.0, 1.8):
            for dz in (0.2, 1.75, 3.3):
                origin = Vector((dx, pos.y - sign * 1.2, dz))
                direction = Vector((0.0, sign, 0.0))
                hit, loc, _, _, obj, _ = bpy.context.scene.ray_cast(depsgraph, origin, direction, distance=2.0)
                if hit:
                    return False, f"{conn_name} blocked at ({dx}, {dz}) by {obj.name} ({loc})"
    else:
        sign = 1.0 if "East" in conn_name else -1.0
        for dy in (-1.8, 0.0, 1.8):
            for dz in (0.2, 1.75, 3.3):
                origin = Vector((pos.x - sign * 1.2, dy, dz))
                direction = Vector((sign, 0.0, 0.0))
                hit, loc, _, _, obj, _ = bpy.context.scene.ray_cast(depsgraph, origin, direction, distance=2.0)
                if hit:
                    return False, f"{conn_name} blocked at ({dy}, {dz}) by {obj.name} ({loc})"
    return True, f"{conn_name} clear"


def run_audit():
    failures = []
    for fname, spec in EXPECTED.items():
        path = os.path.join(MODELS_DIR, fname)
        if not os.path.exists(path):
            failures.append(f"{fname}: MISSING")
            continue

        clear_scene()
        bpy.ops.import_scene.gltf(filepath=path)
        objs = list(bpy.context.scene.objects)
        meshes = [o for o in objs if o.type == "MESH"]
        empties = {o.name: o for o in objs if o.type == "EMPTY"}

        if not meshes:
            failures.append(f"{fname}: no meshes")
            continue

        total_tris = 0
        max_mesh_tris = 0
        min_z = 1e9
        max_z = -1e9
        for m in meshes:
            m.data.calc_loop_triangles()
            mt = len(m.data.loop_triangles)
            total_tris += mt
            max_mesh_tris = max(max_mesh_tris, mt)
            if mt > spec["max_mesh"]:
                failures.append(f"{fname} / {m.name}: mesh tris {mt} > {spec['max_mesh']}")
            for s in m.scale:
                if abs(s - 1.0) > 1e-3:
                    failures.append(f"{fname} / {m.name}: non-unit scale {tuple(m.scale)}")
            ok_uv, uv_msg = check_uv_palette(m)
            if not ok_uv:
                failures.append(f"{fname} / {m.name}: {uv_msg}")
            for corner in m.bound_box:
                wc = m.matrix_world @ Vector(corner)
                min_z = min(min_z, wc.z)
                max_z = max(max_z, wc.z)

        if total_tris > spec["max_tris"]:
            failures.append(f"{fname}: tris {total_tris} > {spec['max_tris']}")

        for cname in spec["connectors"]:
            if cname not in empties:
                failures.append(f"{fname}: missing Empty {cname}")
            else:
                dist = (empties[cname].location - CONN_POS[cname]).length
                if dist > 0.02:
                    failures.append(f"{fname}: {cname} at {tuple(empties[cname].location)}, expected {tuple(CONN_POS[cname])}")
                ok_clr, clr_msg = check_doorway_clearance(cname)
                if not ok_clr:
                    failures.append(f"{fname}: {clr_msg}")

        print(f"[AUDIT] {fname}: tris={total_tris}/{spec['max_tris']} | max_mesh={max_mesh_tris}/{spec['max_mesh']} | Z=[{min_z:.2f}, {max_z:.2f}] | conns={len(spec['connectors'])}")

    if failures:
        print("\nAUDIT FAILURES:")
        for f in failures:
            print("  -", f)
        sys.exit(1)
    else:
        print(f"\nALL {len(EXPECTED)} ASSETS PASSED LOCAL AUDIT!")


if __name__ == "__main__":
    run_audit()
