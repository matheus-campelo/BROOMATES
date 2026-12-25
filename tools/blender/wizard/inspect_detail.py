import bpy
import bmesh

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=r"tools\blender\wizard\char_wizard_backup.glb")

def inspect_islands(name):
    obj = bpy.data.objects[name]
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
    bm.verts.ensure_lookup_table()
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
    print(f"=== {name} ({len(islands)} islands, {len(bm.verts)} verts) ===")
    uv_layer = bm.loops.layers.uv.active
    for i, comp in enumerate(islands):
        xs = [v.co.x for v in comp]
        ys = [v.co.y for v in comp]
        zs = [v.co.z for v in comp]
        cx = sum(xs)/len(xs)
        cy = sum(ys)/len(ys)
        cz = sum(zs)/len(zs)
        mats = sorted(set(f.material_index for v in comp for f in v.link_faces))
        uvs = [l[uv_layer].uv for v in comp for l in v.link_loops] if uv_layer else []
        uv_avg = (sum(u.x for u in uvs)/len(uvs), sum(u.y for u in uvs)/len(uvs)) if uvs else (0,0)
        print(f"  [{i}] n={len(comp)} center=({cx:.3f},{cy:.3f},{cz:.3f}) x=({min(xs):.3f},{max(xs):.3f}) y=({min(ys):.3f},{max(ys):.3f}) z=({min(zs):.3f},{max(zs):.3f}) mats={mats} uv=({uv_avg[0]:.3f},{uv_avg[1]:.3f})")
    bm.free()

inspect_islands("eyes")
inspect_islands("nose_mouth")
inspect_islands("belt_bag")
inspect_islands("boots")
inspect_islands("hat")
