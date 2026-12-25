import bpy
import bmesh
import math
import mathutils

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=r"tools\blender\wizard\char_wizard_backup.glb")

# Inspect eyes & nose_mouth by merging duplicates temporarily on a copy to see true islands
for name in ["eyes", "nose_mouth", "head", "hat", "beard", "robe", "belt_bag", "boots", "hands", "arms"]:
    obj = bpy.data.objects[name]
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    before_v = len(bm.verts)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
    after_v = len(bm.verts)
    bm.verts.ensure_lookup_table()
    # Find connected islands after welding
    visited = set()
    islands = []
    for v in bm.verts:
        if v.index in visited:
            continue
        stack = [v]
        comp = []
        visited.add(v.index)
        while stack:
            cur = stack.pop()
            comp.append(cur)
            for e in cur.link_edges:
                o = e.other_vert(cur)
                if o.index not in visited:
                    visited.add(o.index)
                    stack.append(o)
        islands.append(comp)
    print(f"{name}: verts {before_v}->{after_v}, islands={len(islands)}")
    if name in ("eyes", "nose_mouth", "head"):
        for idx, comp in enumerate(islands):
            xs = [v.co.x for v in comp]
            ys = [v.co.y for v in comp]
            zs = [v.co.z for v in comp]
            mats = set(f.material_index for v in comp for f in v.link_faces)
            # Sample average UV
            uv_layer = bm.loops.layers.uv.active
            uvs = []
            if uv_layer:
                for v in comp:
                    for l in v.link_loops:
                        uvs.append(l[uv_layer].uv)
            uv_str = f"uv=({sum(u.x for u in uvs)/len(uvs):.2f},{sum(u.y for u in uvs)/len(uvs):.2f})" if uvs else ""
            print(f"  island {idx}: v={len(comp)} x=({min(xs):.3f},{max(xs):.3f}) y=({min(ys):.3f},{max(ys):.3f}) z=({min(zs):.3f},{max(zs):.3f}) mats={mats} {uv_str}")
    bm.free()
