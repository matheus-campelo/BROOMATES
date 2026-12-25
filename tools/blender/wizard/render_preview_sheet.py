import bpy
import math
import mathutils
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
MODELS = os.path.join(ROOT, "assets", "models")
OUT_PNG = os.path.join(ROOT, "builds", "previews", "wizard_cosmetics_preview.png")

HAT_FILES = [
    ("cosmetic_hat_pointy.glb", "Pointy"),
    ("cosmetic_hat_cone.glb", "Cone"),
    ("cosmetic_hat_chef.glb", "Chef"),
    ("cosmetic_hat_tophat.glb", "Tophat"),
    ("cosmetic_hat_bucket.glb", "Bucket"),
]

BEARD_FILES = [
    ("cosmetic_beard_classic.glb", "Classic"),
    ("cosmetic_beard_mustache.glb", "Mustache"),
    ("cosmetic_beard_braided.glb", "Braided"),
]


def import_glb_to_collection(filepath, col_name):
    col = bpy.data.collections.new(col_name)
    bpy.context.scene.collection.children.link(col)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=filepath)
    added = [o for o in bpy.data.objects if o not in before]
    for o in added:
        for c in list(o.users_collection):
            c.objects.unlink(o)
        col.objects.link(o)
    return added


def clone_wizard_at(base_objs, offset, rot_z=0.0, expr=None, hide_hat=False, hide_beard=False, head_only=False, black_sil=False):
    root = bpy.data.objects.new(f"Wiz_{offset.x:.1f}_{offset.z:.1f}", None)
    bpy.context.scene.collection.objects.link(root)
    root.location = offset
    root.rotation_euler = (0.0, 0.0, rot_z)

    black_mat = None
    if black_sil:
        black_mat = bpy.data.materials.get("MatBlackSil")
        if black_mat is None:
            black_mat = bpy.data.materials.new("MatBlackSil")
            black_mat.use_nodes = True
            nt = black_mat.node_tree
            nt.nodes.clear()
            out = nt.nodes.new("ShaderNodeOutputMaterial")
            em = nt.nodes.new("ShaderNodeEmission")
            em.inputs["Color"].default_value = (0.0, 0.0, 0.0, 1.0)
            em.inputs["Strength"].default_value = 1.0
            nt.links.new(em.outputs["Emission"], out.inputs["Surface"])

    for o in base_objs:
        if o.name == "Icosphere" or o.type != 'MESH':
            continue
        if hide_hat and o.name == "hat":
            continue
        if hide_beard and o.name == "beard":
            continue
        if head_only and o.name not in ("head", "eyes", "nose_mouth", "hat", "beard"):
            continue

        copy = o.copy()
        copy.data = o.data.copy()
        copy.hide_render = False
        copy.hide_viewport = False
        bpy.context.scene.collection.objects.link(copy)
        copy.modifiers.clear()
        copy.parent = root
        if expr and copy.data.shape_keys:
            for k in copy.data.shape_keys.key_blocks:
                if k.name != "Basis":
                    k.value = 1.0 if k.name == expr else 0.0
        if black_sil:
            copy.data.materials.clear()
            copy.data.materials.append(black_mat)
    return root


def place_asset_at(filepath, col_name, loc, rot_euler=(0.0, 0.0, 0.0), scale=1.0):
    objs = import_glb_to_collection(filepath, col_name)
    root = bpy.data.objects.new(col_name + "_root", None)
    bpy.context.scene.collection.objects.link(root)
    root.location = loc
    root.rotation_euler = rot_euler
    root.scale = (scale, scale, scale)
    for o in objs:
        if o.type == 'MESH' and o.parent is None:
            o.parent = root
    return root


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    wiz_objs = import_glb_to_collection(os.path.join(MODELS, "char_wizard.glb"), "BaseWizard")
    for o in wiz_objs:
        o.hide_render = True
        o.hide_viewport = True

    # Row 1 (Z=2.6): Full Wizard Front, Back, 25m Black Silhouette, 3 Expressions
    clone_wizard_at(wiz_objs, mathutils.Vector((-4.2, 0.0, 2.55)), rot_z=math.radians(-18))
    clone_wizard_at(wiz_objs, mathutils.Vector((-2.7, 0.0, 2.55)), rot_z=math.radians(162))
    clone_wizard_at(wiz_objs, mathutils.Vector((-1.2, 0.0, 2.55)), rot_z=math.radians(-25), black_sil=True)

    for idx, expr in enumerate(["blink", "mouth_o", "effort_grimace"]):
        r = clone_wizard_at(wiz_objs, mathutils.Vector((0.45 + idx * 1.35, 0.0, 2.15)), rot_z=math.radians(-12), expr=expr, head_only=True)
        r.scale = (1.35, 1.35, 1.35)

    # Row 2 (Z=0.3): 5 Polished Hats fitted on wizard heads
    for idx, (fname, label) in enumerate(HAT_FILES):
        x = -3.8 + idx * 1.7
        clone_wizard_at(wiz_objs, mathutils.Vector((x, 0.0, 0.15)), rot_z=math.radians(-18), hide_hat=True, head_only=True)
        place_asset_at(os.path.join(MODELS, fname), f"Hat_{label}", (x, 0.0, 1.43), (0.0, 0.0, math.radians(-18)))

    # Row 3 (Z=-2.2): 3 Overhauled Beards (closeup front-3/4) + prop_hat_house.glb (front-3/4 & back-3/4!)
    for idx, (fname, label) in enumerate(BEARD_FILES):
        x = -3.6 + idx * 1.75
        yaw = math.radians(-20)
        clone_wizard_at(wiz_objs, mathutils.Vector((x, 0.0, -2.05)), rot_z=yaw, hide_beard=True, hide_hat=True, head_only=True)
        rot = mathutils.Euler((0.0, 0.0, yaw)).to_matrix()
        sock = mathutils.Vector((x, 0.0, -2.05)) + rot @ mathutils.Vector((0.0, 0.02, 1.02))
        place_asset_at(os.path.join(MODELS, fname), f"Beard_{label}", sock, (0.0, 0.0, yaw))

    # prop_hat_house.glb Front-3/4 and Back-3/4 at right side of Row 3
    house_glb = os.path.join(MODELS, "prop_hat_house.glb")
    place_asset_at(house_glb, "HatHouse_Front", (1.4, 0.0, -1.95), (0.0, 0.0, math.radians(-24)), scale=0.36)
    place_asset_at(house_glb, "HatHouse_Back", (3.8, 0.0, -1.95), (0.0, 0.0, math.radians(145)), scale=0.36)

    # Studio lighting: warm key + cool rim
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 24
    scene.cycles.device = 'CPU'
    scene.render.resolution_x = 2048
    scene.render.resolution_y = 1360

    world = bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.34, 0.36, 0.40, 1.0)
    bg.inputs["Strength"].default_value = 0.55

    key = bpy.data.objects.new("WarmKey", bpy.data.lights.new("WarmKey", 'SUN'))
    key.data.energy = 3.2
    key.data.color = (1.0, 0.945, 0.84)  # #FFF1D6 warm key
    key.rotation_euler = (math.radians(46), math.radians(18), math.radians(145))
    scene.collection.objects.link(key)

    rim = bpy.data.objects.new("CoolRim", bpy.data.lights.new("CoolRim", 'SUN'))
    rim.data.energy = 1.6
    rim.data.color = (0.72, 0.86, 1.0)  # cool rim
    rim.rotation_euler = (math.radians(60), math.radians(-25), math.radians(-40))
    scene.collection.objects.link(rim)

    cam_data = bpy.data.cameras.new("OrthoCam")
    cam_data.type = 'ORTHO'
    cam_data.ortho_scale = 10.6
    cam = bpy.data.objects.new("OrthoCam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.location = (-0.2, 10.0, 1.35)
    cam.rotation_euler = (math.radians(90), 0.0, math.radians(180))

    scene.render.filepath = OUT_PNG
    bpy.ops.render.render(write_still=True)
    print("Saved preview sheet:", OUT_PNG)


if __name__ == "__main__":
    main()
