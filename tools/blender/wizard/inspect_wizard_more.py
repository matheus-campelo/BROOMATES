import bpy
import math
import mathutils
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "models", "char_wizard.glb"))

for obj in bpy.data.objects:
    if obj.type == 'EMPTY':
        print(f"EMPTY {obj.name}: parent={obj.parent.name if obj.parent else None}, parent_type={obj.parent_type}, parent_bone={obj.parent_bone}, loc={tuple(round(x,4) for x in obj.location)}, matrix_world_loc={tuple(round(x,4) for x in obj.matrix_world.translation)}")
    elif obj.type == 'MESH':
        me = obj.data
        print(f"MESH {obj.name}: shade_smooth_polys={sum(1 for p in me.polygons if p.use_smooth)}/{len(me.polygons)}, mats={[(i, m.name if m else None) for i, m in enumerate(me.materials)]}")

# Also render front/3-4/back view of original char_wizard
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 16
scene.cycles.device = 'CPU'
scene.render.resolution_x = 1024
scene.render.resolution_y = 512

# World lighting
world = bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes.get("Background")
if bg:
    bg.inputs["Color"].default_value = (0.25, 0.25, 0.28, 1.0)
    bg.inputs["Strength"].default_value = 0.8

# Sun light
light_data = bpy.data.lights.new(name="Sun", type='SUN')
light_data.energy = 3.0
light_obj = bpy.data.objects.new(name="Sun", object_data=light_data)
light_obj.rotation_euler = (math.radians(45), math.radians(20), math.radians(150))
scene.collection.objects.link(light_obj)

# Camera
cam_data = bpy.data.cameras.new("Cam")
cam_obj = bpy.data.objects.new("Cam", cam_data)
scene.collection.objects.link(cam_obj)
scene.camera = cam_obj

# Place camera looking at +Y facing wizard from +Y (front) + slight X
cam_obj.location = (1.6, 3.2, 1.35)
direction = mathutils.Vector((0.0, 0.0, 1.0)) - cam_obj.location
cam_obj.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()

scene.render.filepath = os.path.join(ROOT, "builds", "previews", "orig_wizard_preview.png")
bpy.ops.render.render(write_still=True)
