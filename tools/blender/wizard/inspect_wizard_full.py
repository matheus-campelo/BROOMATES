import bpy
import math
import mathutils
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "models", "char_wizard.glb"))

print("=== TRI COUNT TOTAL ===")
total_tris = 0
for obj in bpy.data.objects:
    if obj.type == 'MESH':
        tris = sum(max(0, len(p.vertices) - 2) for p in obj.data.polygons)
        total_tris += tris
        # Also check connected components or vertices in eyes, nose_mouth, head
        print(f"{obj.name}: {tris} tris, {len(obj.data.vertices)} verts")
print("TOTAL TRIS:", total_tris)

# Check eyes and nose_mouth vertex Z/Y/X distributions
for name in ["eyes", "nose_mouth", "head", "hat", "beard", "boots"]:
    obj = bpy.data.objects.get(name)
    if obj:
        me = obj.data
        # Check non-zero vertex groups
        vg_counts = {}
        for v in me.vertices:
            for g in v.groups:
                if g.weight > 0.01:
                    gname = obj.vertex_groups[g.group].name
                    vg_counts[gname] = vg_counts.get(gname, 0) + 1
        print(f"VGROUPS for {name}: {vg_counts}")

# Render 3 views: front-right 3/4, side, back
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 16
scene.cycles.device = 'CPU'
scene.render.resolution_x = 1200
scene.render.resolution_y = 600

world = bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes.get("Background")
bg.inputs["Color"].default_value = (0.28, 0.28, 0.32, 1.0)
bg.inputs["Strength"].default_value = 0.8

light_data = bpy.data.lights.new(name="Sun", type='SUN')
light_data.energy = 3.0
light_obj = bpy.data.objects.new(name="Sun", object_data=light_data)
light_obj.rotation_euler = (math.radians(45), math.radians(15), math.radians(145))
scene.collection.objects.link(light_obj)

# Duplicate wizard twice for side and back views (hide Icosphere since it's a 1m stray sphere? wait let's see where Icosphere is!)
ico = bpy.data.objects.get("Icosphere")
if ico:
    print("Icosphere hide_render:", ico.hide_render, "loc:", ico.location, "scale:", ico.scale)
    ico.hide_render = True

# Let's render single wizard full body from front-3/4 first
cam_data = bpy.data.cameras.new("Cam")
cam_obj = bpy.data.objects.new("Cam", cam_data)
scene.collection.objects.link(cam_obj)
scene.camera = cam_obj

cam_obj.location = (1.6, 4.2, 1.25)
direction = mathutils.Vector((0.0, 0.0, 1.0)) - cam_obj.location
cam_obj.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()

scene.render.filepath = os.path.join(ROOT, "builds", "previews", "orig_wizard_full.png")
bpy.ops.render.render(write_still=True)
