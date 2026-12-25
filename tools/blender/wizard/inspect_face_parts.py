import bpy
import bmesh
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "models", "char_wizard.glb"))

for name in ["eyes", "nose_mouth", "head", "Icosphere"]:
    obj = bpy.data.objects.get(name)
    if not obj:
        continue
    me = obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    # Find connected components
    visited = set()
    comps = []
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
                other = e.other_vert(cur)
                if other.index not in visited:
                    visited.add(other.index)
                    stack.append(other)
        comps.append(comp)
    print(f"=== {name}: {len(comps)} connected components ===")
    for i, comp in enumerate(comps):
        xs = [v.co.x for v in comp]
        ys = [v.co.y for v in comp]
        zs = [v.co.z for v in comp]
        # Check material indices of faces touching these verts
        mat_idxs = set()
        for v in comp:
            for f in v.link_faces:
                mat_idxs.add(f.material_index)
        print(f"  comp {i}: verts={len(comp)} x=({min(xs):.3f},{max(xs):.3f}) y=({min(ys):.3f},{max(ys):.3f}) z=({min(zs):.3f},{max(zs):.3f}) mats={mat_idxs}")
    bm.free()

# Also check material slots on belt_bag, boots, hat, robe
for name in ["belt_bag", "boots", "hat", "robe", "beard"]:
    obj = bpy.data.objects.get(name)
    me = obj.data
    mat_counts = {}
    for p in me.polygons:
        mat_counts[p.material_index] = mat_counts.get(p.material_index, 0) + 1
    print(f"MAT_POLYS {name}: {mat_counts}")
