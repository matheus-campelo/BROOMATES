import bpy
import math
import mathutils
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=r"tools\blender\wizard\char_wizard_backup.glb")

ico = bpy.data.objects.get("Icosphere")
if ico:
    ico.hide_render = True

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

# Light from back too so back view is lit
light2_data = bpy.data.lights.new(name="SunBack", type='SUN')
light2_data.energy = 1.5
light2_obj = bpy.data.objects.new(name="SunBack", object_data=light2_data)
light2_obj.rotation_euler = (math.radians(45), math.radians(-15), math.radians(-35))
scene.collection.objects.link(light2_obj)

cam_data = bpy.data.cameras.new("Cam")
cam_obj = bpy.data.objects.new("Cam", cam_data)
scene.collection.objects.link(cam_obj)
scene.camera = cam_obj

# Full body framing from back-3/4
cam_obj.location = (-1.8, -3.5, 1.15)
direction = mathutils.Vector((0.0, 0.0, 1.0)) - cam_obj.location
cam_obj.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
scene.render.filepath = os.path.join(ROOT, "builds", "previews", "orig_wizard_back.png")
bpy.ops.render.render(write_still=True)

# Full body framing from front-3/4 (further back to see boots + hat tip)
cam_obj.location = (2.2, 4.5, 1.15)
direction = mathutils.Vector((0.0, 0.0, 1.0)) - cam_obj.location
cam_obj.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
scene.render.filepath = os.path.join(ROOT, "builds", "previews", "orig_wizard_front_full.png")
bpy.ops.render.render(write_still=True)
