import bpy
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
MODELS = os.path.join(ROOT, "assets", "models")

EXPECTED_BONES = [
    "root", "hips", "spine", "chest", "neck", "HeadBone", "HatBone", "BeardBone",
    "upper_arm_r", "forearm_r", "hand_r", "upper_arm_l", "forearm_l", "hand_l",
    "thigh_r", "shin_r", "foot_r", "thigh_l", "shin_l", "foot_l",
]
EXPECTED_MESHES = {
    "arms", "beard", "belly", "belt_bag", "boots", "eyes",
    "hands", "hat", "head", "legs", "nose_mouth", "robe", "Icosphere"
}
PALETTE_TARGETS = [
    (0.125, 0.96875), (0.125, 0.875), (0.125, 0.78125),
    (0.375, 0.875), (0.375, 0.78125),
    (0.625, 0.96875), (0.625, 0.875), (0.625, 0.78125),
    (0.875, 0.96875), (0.875, 0.875),
    (0.125, 0.71875), (0.125, 0.625), (0.125, 0.53125),
    (0.375, 0.625), (0.625, 0.625), (0.625, 0.53125),
    (0.875, 0.71875), (0.875, 0.625), (0.875, 0.53125),
    (0.125, 0.46875), (0.125, 0.375), (0.125, 0.28125),
    (0.375, 0.46875), (0.375, 0.375),
    (0.875, 0.375), (0.875, 0.46875),
]

COSMETIC_GLBS = [
    "cosmetic_hat_pointy.glb",
    "cosmetic_hat_cone.glb",
    "cosmetic_hat_chef.glb",
    "cosmetic_hat_tophat.glb",
    "cosmetic_hat_bucket.glb",
    "cosmetic_beard_classic.glb",
    "cosmetic_beard_mustache.glb",
    "cosmetic_beard_braided.glb",
]


def audit_wizard():
    path = os.path.join(MODELS, "char_wizard.glb")
    size = os.path.getsize(path)
    assert size > 100000, f"char_wizard.glb too small: {size}"

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)

    rig = bpy.data.objects.get("wizard_rig")
    assert rig and rig.type == 'ARMATURE', "Missing wizard_rig"
    bones = [b.name for b in rig.data.bones]
    assert set(bones) == set(EXPECTED_BONES) and len(bones) == 20, f"Bone mismatch: {bones}"

    empties = {o.name for o in bpy.data.objects if o.type == 'EMPTY'}
    assert empties == {"HandL", "HandR"}, f"Empty mismatch: {empties}"

    meshes = {o.name for o in bpy.data.objects if o.type == 'MESH'}
    assert meshes == EXPECTED_MESHES, f"Mesh mismatch: {meshes}"

    total_tris = 0
    min_z_all, max_z_all = 999.0, -999.0
    for o in bpy.data.objects:
        if o.type == 'MESH' and o.name != "Icosphere":
            tris = sum(max(0, len(p.vertices) - 2) for p in o.data.polygons)
            total_tris += tris
            zs = [(o.matrix_world @ v.co).z for v in o.data.vertices]
            min_z_all = min(min_z_all, min(zs))
            max_z_all = max(max_z_all, max(zs))
    assert total_tris <= 20000, f"Wizard tris {total_tris} > 20000"

    boots = bpy.data.objects["boots"]
    boots_min_z = min((boots.matrix_world @ v.co).z for v in boots.data.vertices)
    assert -0.05 < boots_min_z < 0.08, f"Boots min Z out of range: {boots_min_z}"

    for fname in ("eyes", "nose_mouth", "head"):
        sks = [k.name for k in bpy.data.objects[fname].data.shape_keys.key_blocks]
        for req in ("blink", "mouth_o", "effort_grimace"):
            assert req in sks, f"Missing shape key {req} on {fname}"

    imgs = [i.name for i in bpy.data.images]
    assert any("atlas_1024_p1" in i for i in imgs), f"Missing atlas_1024_p1 in {imgs}"

    print(f"PASS char_wizard.glb: tris={total_tris}, size={size}B, boots_min_z={boots_min_z:.4f}, height={max_z_all - min_z_all:.3f}m, bones=20, meshes=13, shape_keys=OK")


def audit_prop_glb(fname, max_total_tris, max_submesh_tris=4500, check_base_z=False):
    path = os.path.join(MODELS, fname)
    size = os.path.getsize(path)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)

    meshes = [o for o in bpy.data.objects if o.type == 'MESH']
    assert len(meshes) >= 1, f"{fname} has no meshes"

    total_tris = 0
    max_drift = 0.0
    xs, ys, zs = [], [], []
    sub_info = []
    for obj in meshes:
        assert tuple(round(s, 4) for s in obj.scale) == (1.0, 1.0, 1.0), f"{fname}:{obj.name} bad scale {obj.scale}"
        tris = sum(max(0, len(p.vertices) - 2) for p in obj.data.polygons)
        assert 0 < tris <= max_submesh_tris, f"{fname}:{obj.name} tris={tris} > {max_submesh_tris}"
        total_tris += tris
        sub_info.append(f"{obj.name}:{tris}")
        uv_layer = obj.data.uv_layers.active
        assert uv_layer is not None, f"{fname}:{obj.name} missing UV"
        for d in uv_layer.data:
            u, v = d.uv.x, d.uv.y
            best = min(max(abs(u - tu), abs(v - tv)) for tu, tv in PALETTE_TARGETS)
            max_drift = max(max_drift, best)
        for v in obj.data.vertices:
            wp = obj.matrix_world @ v.co
            xs.append(wp.x); ys.append(wp.y); zs.append(wp.z)

    assert 0 < total_tris <= max_total_tris, f"{fname} total tris={total_tris} > {max_total_tris}"
    assert max_drift <= 0.015, f"{fname} UV drift {max_drift:.4f} > 0.015"
    if check_base_z:
        assert -0.05 <= min(zs) <= 0.05, f"{fname} base min Z={min(zs):.3f}"
    print(f"PASS {fname}: tris={total_tris} ({', '.join(sub_info)}), size={size}B, uv_drift={max_drift:.4f}, dims=({max(xs)-min(xs):.2f}x{max(ys)-min(ys):.2f}x{max(zs)-min(zs):.2f}m), z=({min(zs):.2f}..{max(zs):.2f})")


if __name__ == "__main__":
    audit_wizard()
    for c in COSMETIC_GLBS:
        audit_prop_glb(c, max_total_tris=2500, max_submesh_tris=2500, check_base_z=False)
    audit_prop_glb("prop_hat_house.glb", max_total_tris=5000, max_submesh_tris=4500, check_base_z=True)
