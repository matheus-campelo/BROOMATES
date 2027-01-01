"""Shared palette UV lookup and Stylized Toy PBR material builders for BROOMMATES.

Follows docs/ART_DIRECTION.md section 2 and docs/CONTRACTS.md section 10:
- Uses assets/materials/palette_atlas.png (512x512).
- Pins UV islands within +/- 0.005 of target (u, v) after bevel/modifier apply.
- Matte Roughness 0.82 (0.78-0.88), Metallic 0.0.
- Hardware Roughness 0.70, Metallic 0.0: only buckles and the winch are metal.
- Emissive accents Emission Strength 1.5 (1.2-1.8).
- Stylized Glass Roughness 0.25.
"""

import math
import os
import bpy
import bmesh

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ATLAS_PATH = os.path.join(REPO_ROOT, "assets", "materials", "palette_atlas.png")

# Palette UV coordinates in Blender space (v=0 bottom, v=1 top)
PALETTE = {
    # Row 0: Ilha-Base
    "wood_honey_light": (0.125, 0.96875),
    "wood_honey": (0.125, 0.875),
    "wood_honey_dark": (0.125, 0.78125),
    "terracotta_light": (0.375, 0.96875),
    "terracotta": (0.375, 0.875),
    "terracotta_dark": (0.375, 0.78125),
    "cream_light": (0.625, 0.96875),
    "cream": (0.625, 0.875),
    "cream_dark": (0.625, 0.78125),
    "gold_sky_light": (0.875, 0.96875),
    "gold_sky": (0.875, 0.875),
    "gold_sky_dark": (0.875, 0.78125),
    # Row 1: Supermercado
    "mint_light": (0.125, 0.71875),
    "mint": (0.125, 0.625),
    "mint_dark": (0.125, 0.53125),
    "yellow_market_light": (0.375, 0.71875),
    "yellow_market": (0.375, 0.625),
    "yellow_market_dark": (0.375, 0.53125),
    "red_promo_light": (0.625, 0.71875),
    "red_promo": (0.625, 0.625),
    "red_promo_dark": (0.625, 0.53125),
    "tile_cold_light": (0.875, 0.71875),
    "tile_cold": (0.875, 0.625),
    "tile_cold_dark": (0.875, 0.53125),
    # Row 2: Arcano / Perigo
    "indigo_light": (0.125, 0.46875),
    "indigo": (0.125, 0.375),
    "indigo_dark": (0.125, 0.28125),
    "amber_light": (0.375, 0.46875),
    "amber": (0.375, 0.375),
    "amber_dark": (0.375, 0.28125),
    "acid_green_light": (0.625, 0.46875),
    "acid_green": (0.625, 0.375),
    "acid_green_dark": (0.625, 0.28125),
    "coral_light": (0.875, 0.46875),
    "coral": (0.875, 0.375),
    "coral_dark": (0.875, 0.28125),
    # Row 3: Jogador
    "player_blue_light": (0.125, 0.21875),
    "player_blue": (0.125, 0.125),
    "player_blue_dark": (0.125, 0.03125),
    "player_red_light": (0.375, 0.21875),
    "player_red": (0.375, 0.125),
    "player_red_dark": (0.375, 0.03125),
    "player_yellow_light": (0.625, 0.21875),
    "player_yellow": (0.625, 0.125),
    "player_yellow_dark": (0.625, 0.03125),
    "player_green_light": (0.875, 0.21875),
    "player_green": (0.875, 0.125),
    "player_green_dark": (0.875, 0.03125),
}


def get_atlas_image():
    """Load palette_atlas.png once into bpy.data.images."""
    if not os.path.exists(ATLAS_PATH):
        raise FileNotFoundError(f"Palette atlas not found at: {ATLAS_PATH}")
    for img in bpy.data.images:
        if os.path.abspath(bpy.path.abspath(img.filepath)) == os.path.abspath(ATLAS_PATH):
            return img
    img = bpy.data.images.load(ATLAS_PATH, check_existing=True)
    img.colorspace_settings.name = "sRGB"
    return img


def _make_atlas_material(name: str, roughness: float, metallic: float,
                         emission_strength: float = 0.0, alpha: float = 1.0):
    """Create or reuse a Principled BSDF material sampling palette_atlas.png."""
    existing = bpy.data.materials.get(name)
    if existing is not None:
        return existing

    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (300, 0)

    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (0, 0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Alpha" in bsdf.inputs:
        bsdf.inputs["Alpha"].default_value = alpha
    if "Emission Strength" in bsdf.inputs:
        bsdf.inputs["Emission Strength"].default_value = emission_strength

    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.location = (-320, 0)
    tex.image = get_atlas_image()
    tex.interpolation = "Closest"
    tex.extension = "EXTEND"

    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    if emission_strength > 0.0 and "Emission Color" in bsdf.inputs:
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    if alpha < 0.99 and hasattr(mat, "blend_method"):
        mat.blend_method = "BLEND"

    return mat


def get_materials():
    """Return dict of standard Stylized Toy PBR materials."""
    return {
        "matte": _make_atlas_material("ToyMatteAtlas", roughness=0.82, metallic=0.0),
        "matte_soft": _make_atlas_material("ToyMatteSoftAtlas", roughness=0.86, metallic=0.0),
        "metal": _make_atlas_material("ToyMetalHardware", roughness=0.70, metallic=0.0),
        "emissive": _make_atlas_material("ToyEmissiveArcane", roughness=0.80, metallic=0.0, emission_strength=1.5),
        "emissive_warm": _make_atlas_material("ToyEmissiveWarm", roughness=0.80, metallic=0.0, emission_strength=1.35),
        "glass": _make_atlas_material("ToyGlassStylized", roughness=0.25, metallic=0.0, alpha=0.72),
        "acid": _make_atlas_material("ToyAcidGlow", roughness=0.25, metallic=0.0, emission_strength=1.3),
    }


def pin_uv_to_tone(mesh_data, tone_key: str, jitter: float = 0.004):
    """Set every UV loop in mesh_data strictly within +/- jitter of PALETTE[tone_key]."""
    u, v = PALETTE[tone_key]
    if not mesh_data.uv_layers:
        mesh_data.uv_layers.new(name="UVMap")
    uv_layer = mesh_data.uv_layers.active
    uv_layer.name = "UVMap"

    bm = bmesh.new()
    bm.from_mesh(mesh_data)
    uv_bm = bm.loops.layers.uv.verify()
    for face in bm.faces:
        n = len(face.loops)
        for idx, loop in enumerate(face.loops):
            ang = (2.0 * math.pi * idx) / max(n, 3)
            loop[uv_bm].uv = (u + jitter * math.cos(ang), v + jitter * math.sin(ang))
    bm.to_mesh(mesh_data)
    bm.free()
    mesh_data.update()
