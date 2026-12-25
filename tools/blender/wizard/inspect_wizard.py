import bpy
import sys
import mathutils
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "models", "char_wizard.glb"))

print("=== OBJECTS ===")
for obj in bpy.data.objects:
    print(f"OBJ: {obj.name} | type={obj.type} | parent={obj.parent.name if obj.parent else None} | loc={tuple(round(x,4) for x in obj.location)} | rot={tuple(round(x,4) for x in obj.rotation_euler)} | scale={tuple(round(x,4) for x in obj.scale)}")
    if obj.type == 'ARMATURE':
        print("  BONES:", len(obj.data.bones))
        for b in obj.data.bones:
            print(f"    BONE: {b.name} | parent={b.parent.name if b.parent else None} | head={tuple(round(x,4) for x in b.head_local)} | tail={tuple(round(x,4) for x in b.tail_local)}")
    elif obj.type == 'MESH':
        me = obj.data
        verts = [obj.matrix_world @ v.co for v in me.vertices]
        if verts:
            xs = [v.x for v in verts]
            ys = [v.y for v in verts]
            zs = [v.z for v in verts]
            bbox = (round(min(xs),4), round(max(xs),4), round(min(ys),4), round(max(ys),4), round(min(zs),4), round(max(zs),4))
        else:
            bbox = None
        tris = sum(max(0, len(p.vertices) - 2) for p in me.polygons)
        mats = [m.name if m else None for m in me.materials]
        sk = [k.name for k in me.shape_keys.key_blocks] if me.shape_keys else []
        vgroups = [g.name for g in obj.vertex_groups]
        uvs = [u.name for u in me.uv_layers]
        mods = [(m.name, m.type) for m in obj.modifiers]
        print(f"  MESH: verts={len(me.vertices)} polys={len(me.polygons)} tris={tris} bbox(x,y,z)={bbox} mats={mats} sk={sk} uvs={uvs} mods={mods} vgroups={len(vgroups)} ({vgroups[:6]})")
        # Check UV range
        if me.uv_layers.active:
            uv_data = me.uv_layers.active.data
            us = [d.uv.x for d in uv_data]
            vs = [d.uv.y for d in uv_data]
            if us:
                print(f"    UV range: u=({min(us):.3f}, {max(us):.3f}), v=({min(vs):.3f}, {max(vs):.3f})")

print("=== MATERIALS & IMAGES ===")
for m in bpy.data.materials:
    print(f"MAT: {m.name} | use_nodes={m.use_nodes}")
    if m.use_nodes:
        for n in m.node_tree.nodes:
            if n.type == 'BSDF_PRINCIPLED':
                r = n.inputs['Roughness'].default_value
                met = n.inputs['Metallic'].default_value
                bc = n.inputs['Base Color'].default_value[:]
                print(f"  Principled: rough={r:.3f}, metal={met:.3f}, base_color={tuple(round(c,3) for c in bc)}")
            elif n.type == 'TEX_IMAGE' and n.image:
                print(f"  TexImage: {n.image.name} | size={n.image.size[:]} | filepath={n.image.filepath}")

print("=== IMAGES ===")
for img in bpy.data.images:
    print(f"IMG: {img.name} | size={img.size[:]} | packed={img.packed_file is not None}")
