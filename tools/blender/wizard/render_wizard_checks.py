import bpy
import math
import mathutils
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
GLB_PATH = os.path.join(ROOT, "assets", "models", "char_wizard.glb")
PREVIEW_DIR = os.path.join(ROOT, "builds", "previews")

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=GLB_PATH)

ico = bpy.data.objects.get("Icosphere")
if ico:
    ico.hide_render = True

# Verify contracts on re-imported GLB
rig = bpy.data.objects["wizard_rig"]
print("BONES:", [b.name for b in rig.data.bones], "count=", len(rig.data.bones))
print("EMPTIES:", [o.name for o in bpy.data.objects if o.type == 'EMPTY'])
print("MESHES:", sorted([o.name for o in bpy.data.objects if o.type == 'MESH']))
total_tris = sum(sum(max(0, len(p.vertices) - 2) for p in o.data.polygons) for o in bpy.data.objects if o.type == 'MESH')
print("TOTAL TRIS (incl Icosphere):", total_tris)
for n in ["eyes", "nose_mouth", "head"]:
    o = bpy.data.objects[n]
    print(f"SK {n}:", [k.name for k in o.data.shape_keys.key_blocks] if o.data.shape_keys else None)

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

l1 = bpy.data.objects.new("Sun1", bpy.data.lights.new("Sun1", 'SUN'))
l1.data.energy = 3.0
l1.rotation_euler = (math.radians(45), math.radians(15), math.radians(145))
scene.collection.objects.link(l1)

l2 = bpy.data.objects.new("Sun2", bpy.data.lights.new("Sun2", 'SUN'))
l2.data.energy = 1.5
l2.rotation_euler = (math.radians(45), math.radians(-15), math.radians(-35))
scene.collection.objects.link(l2)

cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scene.collection.objects.link(cam)
scene.camera = cam

# 1. Back view
cam.location = (-1.8, -3.5, 1.15)
cam.rotation_euler = (mathutils.Vector((0, 0, 1.0)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
scene.render.filepath = os.path.join(PREVIEW_DIR, "refined_wizard_back.png")
bpy.ops.render.render(write_still=True)

# 2. Front close-up grid: render 4 expressions (Basis, blink, mouth_o, effort_grimace)
scene.render.resolution_x = 512
scene.render.resolution_y = 512
cam.location = (0.35, 1.75, 1.18)
cam.rotation_euler = (mathutils.Vector((0, 0.15, 1.10)) - cam.location).to_track_quat('-Z', 'Y').to_euler()

for expr in ["Basis", "blink", "mouth_o", "effort_grimace"]:
    for n in ["eyes", "nose_mouth", "head"]:
        sks = bpy.data.objects[n].data.shape_keys
        for k in sks.key_blocks:
            if k.name != "Basis":
                k.value = 1.0 if k.name == expr else 0.0
    bpy.context.view_layer.update()
    scene.render.filepath = os.path.join(PREVIEW_DIR, f"expr_{expr}.png")
    bpy.ops.render.render(write_still=True)
