import math
import os
import bpy
import bmesh
from mathutils import Vector, Euler

WORKSPACE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
PALETTE_PATH = os.path.join(WORKSPACE, "assets", "materials", "palette_atlas.png")
MODELS_DIR = os.path.join(WORKSPACE, "assets", "models")
MAX_SINGLE_MESH_TRIS = 4200

PALETTE = {
    # Row 0 - Ilha-Base
    "honey_wood_light": (0.125, 0.96875),
    "honey_wood": (0.125, 0.875),
    "honey_wood_dark": (0.125, 0.78125),
    "terracotta_light": (0.375, 0.96875),
    "terracotta": (0.375, 0.875),
    "terracotta_dark": (0.375, 0.78125),
    "cream_light": (0.625, 0.96875),
    "cream": (0.625, 0.875),
    "cream_dark": (0.625, 0.78125),
    "sky_gold_light": (0.875, 0.96875),
    "sky_gold": (0.875, 0.875),
    "sky_gold_dark": (0.875, 0.78125),
    # Row 1 - Supermercado
    "mint_light": (0.125, 0.71875),
    "mint": (0.125, 0.625),
    "mint_dark": (0.125, 0.53125),
    "yellow_light": (0.375, 0.71875),
    "yellow": (0.375, 0.625),
    "yellow_dark": (0.375, 0.53125),
    "promo_red_light": (0.625, 0.71875),
    "promo_red": (0.625, 0.625),
    "promo_red_dark": (0.625, 0.53125),
    "cold_tile_light": (0.875, 0.71875),
    "cold_tile": (0.875, 0.625),
    "cold_tile_dark": (0.875, 0.53125),
    # Row 2 - Arcano / Perigo
    "indigo_light": (0.125, 0.46875),
    "indigo": (0.125, 0.375),
    "indigo_dark": (0.125, 0.28125),
    "amber_light": (0.375, 0.46875),
    "amber": (0.375, 0.375),
    "amber_dark": (0.375, 0.28125),
    "acid_light": (0.625, 0.46875),
    "acid": (0.625, 0.375),
    "acid_dark": (0.625, 0.28125),
    "coral_light": (0.875, 0.46875),
    "coral": (0.875, 0.375),
    "coral_dark": (0.875, 0.28125),
    # Row 3 - Jogador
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


def reset_scene() -> None:
    """Clear all objects and data-blocks in the current scene cleanly."""
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for block_col in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.lights, bpy.data.cameras, bpy.data.worlds):
        for item in list(block_col):
            block_col.remove(item, do_unlink=True)


def get_or_load_palette_image() -> bpy.types.Image:
    for img in bpy.data.images:
        if os.path.normcase(bpy.path.abspath(img.filepath)) == os.path.normcase(PALETTE_PATH):
            return img
    img = bpy.data.images.load(PALETTE_PATH, check_existing=True)
    img.colorspace_settings.name = "sRGB"
    return img


def get_materials() -> dict[str, bpy.types.Material]:
    """Build or return the 4 standardized Stylized Toy PBR materials."""
    img = get_or_load_palette_image()
    specs = {
        "matte": {
            "name": "Mat_Toy_Matte",
            "roughness": 0.84,
            "metallic": 0.0,
            "alpha": 1.0,
            "emission": 0.0,
        },
        "metal": {
            "name": "Mat_Toy_Metal",
            "roughness": 0.35,
            "metallic": 0.80,
            "alpha": 1.0,
            "emission": 0.0,
        },
        "glass": {
            "name": "Mat_Toy_Glass",
            "roughness": 0.25,
            "metallic": 0.0,
            "alpha": 0.52,
            "emission": 0.0,
        },
        "emissive": {
            "name": "Mat_Toy_Emissive",
            "roughness": 0.80,
            "metallic": 0.0,
            "alpha": 1.0,
            "emission": 1.5,
        },
    }
    mats: dict[str, bpy.types.Material] = {}
    for key, spec in specs.items():
        mat = bpy.data.materials.get(spec["name"])
        if mat is None:
            mat = bpy.data.materials.new(name=spec["name"])
        mat.use_nodes = True
        nt = mat.node_tree
        nt.nodes.clear()

        out = nt.nodes.new("ShaderNodeOutputMaterial")
        out.location = (400, 0)

        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        bsdf.location = (100, 0)
        bsdf.inputs["Roughness"].default_value = spec["roughness"]
        bsdf.inputs["Metallic"].default_value = spec["metallic"]
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.35
        if spec["alpha"] < 1.0:
            bsdf.inputs["Alpha"].default_value = spec["alpha"]
            if hasattr(mat, "blend_method"):
                mat.blend_method = "BLEND"

        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.location = (-250, 0)
        tex.image = img
        tex.interpolation = "Closest"
        tex.extension = "CLIP"

        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        if spec["emission"] > 0.0:
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = spec["emission"]
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
        mats[key] = mat
    return mats


def set_uniform_uv(mesh: bpy.types.Mesh, uv_coord: tuple[float, float]) -> None:
    """Place every UV loop tightly around (u, v) within +-0.002 to prevent mipmap bleeding."""
    if not mesh.uv_layers:
        mesh.uv_layers.new(name="UVMap")
    uv_layer = mesh.uv_layers.active.data
    u, v = uv_coord
    offsets = ((-0.0015, -0.0015), (0.0015, -0.0015), (0.0015, 0.0015), (-0.0015, 0.0015))
    for poly in mesh.polygons:
        for i, loop_idx in enumerate(poly.loop_indices):
            du, dv = offsets[i % 4]
            uv_layer[loop_idx].uv = (u + du, v + dv)


def count_mesh_tris(mesh: bpy.types.Mesh) -> int:
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    tris = len(bm.faces)
    bm.free()
    return tris


def finalize_part(
    obj: bpy.types.Object,
    uv_coord: tuple[float, float],
    mat_key: str,
    mats: dict[str, bpy.types.Material],
    bevel_width: float = 0.02,
    bevel_segments: int = 2,
    weighted_normal: bool = True,
) -> int:
    """Apply transforms, bevel + weighted normal, smooth shading, UV swatch, and return tri count."""
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    for poly in obj.data.polygons:
        poly.use_smooth = True

    if bevel_width > 0.0 and len(obj.data.edges) > 0:
        bev = obj.modifiers.new(name="Bevel", type="BEVEL")
        bev.width = bevel_width
        bev.segments = bevel_segments
        bev.limit_method = "ANGLE"
        bev.angle_limit = math.radians(30.0)
        bev.use_clamp_overlap = True

    if weighted_normal and len(obj.data.polygons) > 0:
        wn = obj.modifiers.new(name="WeightedNormal", type="WEIGHTED_NORMAL")
        wn.keep_sharp = False
        wn.weight = 50

    bpy.ops.object.convert(target="MESH")
    for poly in obj.data.polygons:
        poly.use_smooth = True

    set_uniform_uv(obj.data, uv_coord)
    obj.data.materials.clear()
    obj.data.materials.append(mats[mat_key])
    obj.select_set(False)
    return count_mesh_tris(obj.data)


class AssetBuilder:
    """Collects beveled, palette-UV-locked parts into named sub-meshes capped <= 4,200 tris each."""

    def __init__(self, name: str, max_chunk_tris: int = MAX_SINGLE_MESH_TRIS) -> None:
        self.name = name
        self.max_chunk_tris = max_chunk_tris
        self.mats = get_materials()
        # key: (group, mat_key) -> list of (obj, tris)
        self.buckets: dict[tuple[str, str], list[tuple[bpy.types.Object, int]]] = {}
        self.empties: list[bpy.types.Object] = []
        self._counter = 0

    def _push(self, obj: bpy.types.Object, group: str, mat: str, tris: int) -> bpy.types.Object:
        self.buckets.setdefault((group, mat), []).append((obj, tris))
        return obj

    def _new_obj(self, bm: bmesh.types.BMesh, label: str = "part") -> bpy.types.Object:
        self._counter += 1
        mesh = bpy.data.meshes.new(f"{self.name}_{label}_{self._counter}")
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(mesh.name, mesh)
        bpy.context.collection.objects.link(obj)
        return obj

    def add_box(
        self,
        center: tuple[float, float, float],
        size: tuple[float, float, float],
        color: str,
        mat: str = "matte",
        rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
        bevel: float = 0.02,
        segments: int = 2,
        group: str = "Structure",
    ) -> bpy.types.Object:
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=size, verts=bm.verts)
        obj = self._new_obj(bm, "box")
        obj.location = Vector(center)
        obj.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
        tris = finalize_part(obj, PALETTE[color], mat, self.mats, bevel_width=bevel, bevel_segments=segments)
        return self._push(obj, group, mat, tris)

    def add_cylinder(
        self,
        center: tuple[float, float, float],
        radius: float,
        height: float,
        color: str,
        mat: str = "matte",
        segments: int = 16,
        rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
        bevel: float = 0.015,
        radius_top: float | None = None,
        bev_segments: int = 1,
        group: str = "Props",
    ) -> bpy.types.Object:
        bm = bmesh.new()
        r2 = radius if radius_top is None else radius_top
        bmesh.ops.create_cone(
            bm,
            cap_ends=True,
            cap_tris=False,
            segments=segments,
            radius1=radius,
            radius2=r2,
            depth=height,
        )
        obj = self._new_obj(bm, "cyl")
        obj.location = Vector(center)
        obj.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
        tris = finalize_part(obj, PALETTE[color], mat, self.mats, bevel_width=bevel, bevel_segments=bev_segments)
        return self._push(obj, group, mat, tris)

    def add_sphere(
        self,
        center: tuple[float, float, float],
        radius: float,
        color: str,
        mat: str = "matte",
        scale: tuple[float, float, float] = (1.0, 1.0, 1.0),
        u_segs: int = 14,
        v_segs: int = 10,
        rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
        group: str = "Props",
    ) -> bpy.types.Object:
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=u_segs, v_segments=v_segs, radius=radius)
        bmesh.ops.scale(bm, vec=scale, verts=bm.verts)
        obj = self._new_obj(bm, "sph")
        obj.location = Vector(center)
        obj.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
        tris = finalize_part(obj, PALETTE[color], mat, self.mats, bevel_width=0.0, weighted_normal=False)
        return self._push(obj, group, mat, tris)

    def add_torus(
        self,
        center: tuple[float, float, float],
        major_r: float,
        minor_r: float,
        color: str,
        mat: str = "metal",
        major_segs: int = 18,
        minor_segs: int = 8,
        rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
        group: str = "Hardware",
    ) -> bpy.types.Object:
        bm = bmesh.new()
        verts_rings: list[list[bmesh.types.BMVert]] = []
        for i in range(major_segs):
            theta = 2.0 * math.pi * i / major_segs
            ct, st = math.cos(theta), math.sin(theta)
            ring: list[bmesh.types.BMVert] = []
            for j in range(minor_segs):
                phi = 2.0 * math.pi * j / minor_segs
                r = major_r + minor_r * math.cos(phi)
                ring.append(bm.verts.new((r * ct, r * st, minor_r * math.sin(phi))))
            verts_rings.append(ring)
        for i in range(major_segs):
            ni = (i + 1) % major_segs
            for j in range(minor_segs):
                nj = (j + 1) % minor_segs
                bm.faces.new((
                    verts_rings[i][j],
                    verts_rings[ni][j],
                    verts_rings[ni][nj],
                    verts_rings[i][nj],
                ))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        obj = self._new_obj(bm, "torus")
        obj.location = Vector(center)
        obj.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
        tris = finalize_part(obj, PALETTE[color], mat, self.mats, bevel_width=0.0, weighted_normal=False)
        return self._push(obj, group, mat, tris)

    def add_prism(
        self,
        verts_2d: list[tuple[float, float]],
        z_min: float,
        z_max: float,
        color: str,
        mat: str = "matte",
        center: tuple[float, float, float] = (0.0, 0.0, 0.0),
        rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
        bevel: float = 0.015,
        segments: int = 1,
        group: str = "Structure",
    ) -> bpy.types.Object:
        bm = bmesh.new()
        bot = [bm.verts.new((x, y, z_min)) for x, y in verts_2d]
        top = [bm.verts.new((x, y, z_max)) for x, y in verts_2d]
        bm.faces.new(list(reversed(bot)))
        bm.faces.new(top)
        n = len(verts_2d)
        for i in range(n):
            ni = (i + 1) % n
            bm.faces.new((bot[i], bot[ni], top[ni], top[i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        obj = self._new_obj(bm, "prism")
        obj.location = Vector(center)
        obj.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
        tris = finalize_part(obj, PALETTE[color], mat, self.mats, bevel_width=bevel, bevel_segments=segments)
        return self._push(obj, group, mat, tris)

    def add_crystal_chunk(
        self,
        center: tuple[float, float, float],
        radius: float,
        height: float,
        color: str,
        mat: str = "glass",
        rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
        group: str = "Ice",
    ) -> bpy.types.Object:
        """Sculpted beveled 7-sided ice/crystal block with tapered faceted crown."""
        bm = bmesh.new()
        sides = 7
        bot_r = radius
        mid_r = radius * 1.06
        top_r = radius * 0.62
        bot = [bm.verts.new((bot_r * math.cos(2 * math.pi * i / sides), bot_r * math.sin(2 * math.pi * i / sides), 0.0)) for i in range(sides)]
        mid = [bm.verts.new((mid_r * math.cos(2 * math.pi * (i + 0.12) / sides), mid_r * math.sin(2 * math.pi * (i + 0.12) / sides), height * 0.62)) for i in range(sides)]
        top = [bm.verts.new((top_r * math.cos(2 * math.pi * (i + 0.2) / sides), top_r * math.sin(2 * math.pi * (i + 0.2) / sides), height * 0.92)) for i in range(sides)]
        apex = bm.verts.new((0.05 * radius, -0.04 * radius, height))
        bm.faces.new(list(reversed(bot)))
        for i in range(sides):
            ni = (i + 1) % sides
            bm.faces.new((bot[i], bot[ni], mid[ni], mid[i]))
            bm.faces.new((mid[i], mid[ni], top[ni], top[i]))
            bm.faces.new((top[i], top[ni], apex))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        obj = self._new_obj(bm, "crystal")
        obj.location = Vector(center)
        obj.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
        tris = finalize_part(obj, PALETTE[color], mat, self.mats, bevel_width=0.02, bevel_segments=1)
        return self._push(obj, group, mat, tris)

    def add_text_3d(
        self,
        text: str,
        center: tuple[float, float, float],
        size: float,
        extrude: float,
        color: str,
        mat: str = "matte",
        rot_deg: tuple[float, float, float] = (90.0, 0.0, 0.0),
        bevel: float = 0.0,
        group: str = "Sign_Text",
    ) -> bpy.types.Object:
        curve = bpy.data.curves.new(type="FONT", name=f"{self.name}_txt")
        curve.body = text
        curve.align_x = "CENTER"
        curve.align_y = "CENTER"
        curve.size = size
        curve.extrude = extrude
        curve.bevel_depth = bevel
        curve.bevel_resolution = 0
        curve.resolution_u = 1
        obj = bpy.data.objects.new(f"{self.name}_txt_obj", curve)
        bpy.context.collection.objects.link(obj)
        obj.location = Vector(center)
        obj.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")

        bpy.ops.object.select_all(action="DESELECT")
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.convert(target="MESH")
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        for poly in obj.data.polygons:
            poly.use_smooth = True
        set_uniform_uv(obj.data, PALETTE[color])
        obj.data.materials.clear()
        obj.data.materials.append(self.mats[mat])
        obj.select_set(False)
        tris = count_mesh_tris(obj.data)
        return self._push(obj, group, mat, tris)

    def add_connector(self, name: str, location: tuple[float, float, float], rot_z_deg: float = 0.0) -> bpy.types.Object:
        empty = bpy.data.objects.new(name, None)
        empty.empty_display_type = "ARROWS"
        empty.empty_display_size = 0.8
        empty.location = Vector(location)
        empty.rotation_euler = Euler((0.0, 0.0, math.radians(rot_z_deg)), "XYZ")
        bpy.context.collection.objects.link(empty)
        self.empties.append(empty)
        return empty

    def build_and_export(self, filename: str) -> tuple[list[bpy.types.Object], int]:
        """Join parts per (group, mat) into chunks <= max_chunk_tris, apply origins, and export GLB."""
        final_objs: list[bpy.types.Object] = []
        total_tris = 0
        max_single = 0

        for (group, mat_key), items in sorted(self.buckets.items()):
            # Pack into chunks whose sum <= self.max_chunk_tris
            chunks: list[list[bpy.types.Object]] = []
            cur_chunk: list[bpy.types.Object] = []
            cur_tris = 0
            for obj, tris in items:
                if cur_chunk and (cur_tris + tris > self.max_chunk_tris):
                    chunks.append(cur_chunk)
                    cur_chunk = [obj]
                    cur_tris = tris
                else:
                    cur_chunk.append(obj)
                    cur_tris += tris
            if cur_chunk:
                chunks.append(cur_chunk)

            for ci, chunk in enumerate(chunks):
                bpy.ops.object.select_all(action="DESELECT")
                for o in chunk:
                    o.select_set(True)
                bpy.context.view_layer.objects.active = chunk[0]
                if len(chunk) > 1:
                    bpy.ops.object.join()
                joined = bpy.context.view_layer.objects.active
                suffix = f"_{ci + 1:02d}" if len(chunks) > 1 else ""
                node_name = f"{group}_{mat_key}{suffix}" if group != mat_key else f"{self.name}_{mat_key}{suffix}"
                joined.name = node_name
                joined.data.name = f"{node_name}_mesh"

                bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
                tris = count_mesh_tris(joined.data)
                total_tris += tris
                max_single = max(max_single, tris)
                if tris > 4500:
                    raise RuntimeError(f"{filename}/{node_name} exceeded 4,500 tris single-mesh cap: {tris}")
                final_objs.append(joined)

        bpy.ops.object.select_all(action="DESELECT")
        for o in final_objs:
            o.select_set(True)
        for e in self.empties:
            e.select_set(True)

        os.makedirs(MODELS_DIR, exist_ok=True)
        out_path = os.path.join(MODELS_DIR, filename)
        bpy.ops.export_scene.gltf(
            filepath=out_path,
            export_format="GLB",
            use_selection=True,
            export_yup=True,
            export_apply=True,
            export_normals=True,
            export_materials="EXPORT",
            export_image_format="AUTO",
        )
        print(
            f"EXPORTED {filename}: total={total_tris} tris, max_mesh={max_single} tris, "
            f"meshes={len(final_objs)}, connectors={len(self.empties)}"
        )
        return final_objs, total_tris


def add_striped_awning(
    b: AssetBuilder,
    center: tuple[float, float, float],
    width: float,
    depth: float,
    yaw_deg: float,
    col_a: str = "promo_red",
    col_b: str = "cream",
    trim_col: str = "mint_dark",
    group: str = "Exterior_Awnings",
) -> None:
    """Sloped retro striped awning projecting outward from a wall/doorway."""
    cx, cy, cz = center
    rad = math.radians(yaw_deg)
    ca, sa = math.cos(rad), math.sin(rad)

    def lx(x: float, y: float, z: float) -> tuple[float, float, float]:
        return (cx + x * ca - y * sa, cy + x * sa + y * ca, cz + z)

    stripes = 6
    sw = width / stripes
    for i in range(stripes):
        sx = -width * 0.5 + (i + 0.5) * sw
        col = col_a if i % 2 == 0 else col_b
        b.add_box(lx(sx, depth * 0.5, 0.0), (sw - 0.01, depth, 0.12), col, "matte", rot_deg=(-22.0, 0.0, yaw_deg), bevel=0.015, segments=1, group=group)
    # Scalloped front valence & support brackets
    b.add_box(lx(0.0, depth * 0.94, -0.22), (width + 0.06, 0.10, 0.24), trim_col, "matte", rot_deg=(0, 0, yaw_deg), bevel=0.015, segments=1, group=group)
    for sx in (-width * 0.44, width * 0.44):
        b.add_box(lx(sx, depth * 0.42, -0.24), (0.10, depth * 0.85, 0.10), trim_col, "metal", rot_deg=(24.0, 0.0, yaw_deg), bevel=0.01, segments=1, group=group)


def add_beveled_window(
    b: AssetBuilder,
    center: tuple[float, float, float],
    width: float,
    height: float,
    yaw_deg: float,
    frame_col: str = "mint_dark",
    sill_col: str = "cream",
    with_blinds: bool = False,
    group: str = "Exterior_Windows",
) -> None:
    """Chunky architectural exterior window frame with sill, glass pane, and optional Venetian blinds."""
    cx, cy, cz = center
    rad = math.radians(yaw_deg)
    ca, sa = math.cos(rad), math.sin(rad)

    def lx(x: float, y: float, z: float) -> tuple[float, float, float]:
        return (cx + x * ca - y * sa, cy + x * sa + y * ca, cz + z)

    # Outer frame (4 bars) + thick window sill
    b.add_box(lx(0.0, 0.0, height * 0.5), (width + 0.22, 0.22, 0.16), frame_col, "matte", rot_deg=(0, 0, yaw_deg), bevel=0.015, segments=1, group=group)
    b.add_box(lx(0.0, 0.04, -height * 0.5), (width + 0.34, 0.32, 0.18), sill_col, "matte", rot_deg=(0, 0, yaw_deg), bevel=0.02, segments=1, group=group)
    for sx in (-width * 0.5 - 0.04, width * 0.5 + 0.04):
        b.add_box(lx(sx, 0.0, 0.0), (0.16, 0.22, height), frame_col, "matte", rot_deg=(0, 0, yaw_deg), bevel=0.015, segments=1, group=group)
    # Center mullion + glass pane
    b.add_box(lx(0.0, 0.0, 0.0), (0.10, 0.14, height - 0.10), frame_col, "matte", rot_deg=(0, 0, yaw_deg), bevel=0.01, segments=1, group=group)
    b.add_box(lx(0.0, 0.0, 0.0), (width - 0.08, 0.05, height - 0.08), "mint_light", "glass", rot_deg=(0, 0, yaw_deg), bevel=0.0, segments=1, group=group)
    if with_blinds:
        for bi in range(4):
            bz = height * 0.32 - bi * (height * 0.16)
            b.add_box(lx(0.0, -0.06, bz), (width - 0.16, 0.08, 0.04), "honey_wood_light", "matte", rot_deg=(28.0, 0.0, yaw_deg), bevel=0.004, segments=1, group=group)


def add_room_shell(
    b: AssetBuilder,
    connectors: set[str],
    floor_color: str = "cold_tile",
    wall_color: str = "cream",
    trim_color: str = "mint_dark",
    stripe_color: str = "promo_red",
    wall_height: float = 4.5,
    wall_thick: float = 0.5,
    half_x: float = 8.0,
    half_y: float = 8.0,
    door_w: float = 4.0,
    door_h: float = 3.5,
    roof_mode: str = "solid",  # 'solid', 'skylight', 'none'
    open_walls: set[str] | None = None,
) -> None:
    """Build standard 16x16m module shell with exterior architectural pilasters, cornice, plinth & 4x3.5m doorways."""
    open_walls = open_walls or set()

    # Floor slab (Z=-0.4..0.0) + chunky stepped exterior foundation plinth skirt
    b.add_box((0.0, 0.0, -0.2), (half_x * 2.0, half_y * 2.0, 0.4), floor_color, "matte", bevel=0.025, group="Structure_Floor")

    def build_wall_x(y_center: float, out_sign: float, has_door: bool, is_open: bool, yaw_out: float) -> None:
        if is_open:
            return
        span = half_x * 2.0
        if not has_door:
            b.add_box((0.0, y_center, wall_height * 0.5), (span, wall_thick, wall_height), wall_color, "matte", bevel=0.025, group="Structure_Walls")
            b.add_box((0.0, y_center, 0.18), (span - 0.04, wall_thick + 0.06, 0.36), trim_color, "matte", bevel=0.015, group="Structure_Walls")
            b.add_box((0.0, y_center, 2.2), (span - 0.04, wall_thick + 0.04, 0.22), stripe_color, "matte", bevel=0.01, group="Structure_Walls")
            # Exterior structural pilasters & parapet cornice
            for px in (-4.0, 0.0, 4.0):
                b.add_box((px, y_center + out_sign * 0.12, wall_height * 0.5), (0.52, 0.36, wall_height + 0.08), trim_color, "matte", bevel=0.025, segments=1, group="Exterior_Architecture")
            b.add_box((0.0, y_center + out_sign * 0.08, wall_height - 0.14), (span + 0.12, wall_thick + 0.26, 0.32), trim_color, "matte", bevel=0.025, segments=1, group="Exterior_Architecture")
            return

        seg_w = (span - door_w) * 0.5
        for sign in (-1.0, 1.0):
            cx = sign * (door_w * 0.5 + seg_w * 0.5)
            b.add_box((cx, y_center, wall_height * 0.5), (seg_w, wall_thick, wall_height), wall_color, "matte", bevel=0.025, group="Structure_Walls")
            b.add_box((cx, y_center, 0.18), (seg_w - 0.02, wall_thick + 0.06, 0.36), trim_color, "matte", bevel=0.015, group="Structure_Walls")
            b.add_box((cx, y_center, 2.2), (seg_w - 0.02, wall_thick + 0.04, 0.22), stripe_color, "matte", bevel=0.01, group="Structure_Walls")
            b.add_box((sign * 4.5, y_center + out_sign * 0.12, wall_height * 0.5), (0.48, 0.34, wall_height + 0.08), trim_color, "matte", bevel=0.025, segments=1, group="Exterior_Architecture")

        hdr_h = wall_height - door_h
        if hdr_h > 0.05:
            b.add_box((0.0, y_center, door_h + hdr_h * 0.5), (door_w + 0.1, wall_thick, hdr_h), wall_color, "matte", bevel=0.025, group="Structure_Walls")
        b.add_box((0.0, y_center + out_sign * 0.08, wall_height - 0.14), (span + 0.12, wall_thick + 0.26, 0.32), trim_color, "matte", bevel=0.025, segments=1, group="Exterior_Architecture")

        # Doorframe jambs & lintel + exterior protective doorway canopy
        for sign in (-1.0, 1.0):
            b.add_box((sign * (door_w * 0.5 + 0.08), y_center, door_h * 0.5), (0.16, wall_thick + 0.10, door_h), trim_color, "matte", bevel=0.02, group="Doorframes")
        b.add_box((0.0, y_center, door_h + 0.08), (door_w + 0.32, wall_thick + 0.10, 0.16), trim_color, "matte", bevel=0.02, group="Doorframes")
        # Exterior chunky doorframe overhang hood (stays within +-8.6m above Z=3.55 so never blocks walkways)
        b.add_box((0.0, y_center + out_sign * 0.42, door_h + 0.28), (door_w + 0.7, 0.85, 0.20), stripe_color, "matte", rot_deg=(out_sign * 10.0, 0, 0), bevel=0.02, segments=1, group="Exterior_Architecture")

    def build_wall_y(x_center: float, out_sign: float, has_door: bool, is_open: bool, yaw_out: float) -> None:
        if is_open:
            return
        span = (half_y - wall_thick) * 2.0
        if not has_door:
            b.add_box((x_center, 0.0, wall_height * 0.5), (wall_thick, span, wall_height), wall_color, "matte", bevel=0.025, group="Structure_Walls")
            b.add_box((x_center, 0.0, 0.18), (wall_thick + 0.06, span - 0.04, 0.36), trim_color, "matte", bevel=0.015, group="Structure_Walls")
            b.add_box((x_center, 0.0, 2.2), (wall_thick + 0.04, span - 0.04, 0.22), stripe_color, "matte", bevel=0.01, group="Structure_Walls")
            for py in (-4.0, 0.0, 4.0):
                b.add_box((x_center + out_sign * 0.12, py, wall_height * 0.5), (0.36, 0.52, wall_height + 0.08), trim_color, "matte", bevel=0.025, segments=1, group="Exterior_Architecture")
            b.add_box((x_center + out_sign * 0.08, 0.0, wall_height - 0.14), (wall_thick + 0.26, span + 0.12, 0.32), trim_color, "matte", bevel=0.025, segments=1, group="Exterior_Architecture")
            return

        seg_w = (span - door_w) * 0.5
        for sign in (-1.0, 1.0):
            cy = sign * (door_w * 0.5 + seg_w * 0.5)
            b.add_box((x_center, cy, wall_height * 0.5), (wall_thick, seg_w, wall_height), wall_color, "matte", bevel=0.025, group="Structure_Walls")
            b.add_box((x_center, cy, 0.18), (wall_thick + 0.06, seg_w - 0.02, 0.36), trim_color, "matte", bevel=0.015, group="Structure_Walls")
            b.add_box((x_center, cy, 2.2), (wall_thick + 0.04, seg_w - 0.02, 0.22), stripe_color, "matte", bevel=0.01, group="Structure_Walls")
            b.add_box((x_center + out_sign * 0.12, sign * 4.5, wall_height * 0.5), (0.34, 0.48, wall_height + 0.08), trim_color, "matte", bevel=0.025, segments=1, group="Exterior_Architecture")

        hdr_h = wall_height - door_h
        if hdr_h > 0.05:
            b.add_box((x_center, 0.0, door_h + hdr_h * 0.5), (wall_thick, door_w + 0.1, hdr_h), wall_color, "matte", bevel=0.025, group="Structure_Walls")
        b.add_box((x_center + out_sign * 0.08, 0.0, wall_height - 0.14), (wall_thick + 0.26, span + 0.12, 0.32), trim_color, "matte", bevel=0.025, segments=1, group="Exterior_Architecture")

        for sign in (-1.0, 1.0):
            b.add_box((x_center, sign * (door_w * 0.5 + 0.08), door_h * 0.5), (wall_thick + 0.10, 0.16, door_h), trim_color, "matte", bevel=0.02, group="Doorframes")
        b.add_box((x_center, 0.0, door_h + 0.08), (wall_thick + 0.10, door_w + 0.32, 0.16), trim_color, "matte", bevel=0.02, group="Doorframes")
        b.add_box((x_center + out_sign * 0.42, 0.0, door_h + 0.28), (0.85, door_w + 0.7, 0.20), stripe_color, "matte", rot_deg=(0, -out_sign * 10.0, 0), bevel=0.02, segments=1, group="Exterior_Architecture")

    build_wall_x(half_y - wall_thick * 0.5, 1.0, "North" in connectors, "North" in open_walls, 0.0)
    build_wall_x(-half_y + wall_thick * 0.5, -1.0, "South" in connectors, "South" in open_walls, 180.0)
    build_wall_y(half_x - wall_thick * 0.5, 1.0, "East" in connectors, "East" in open_walls, -90.0)
    build_wall_y(-half_x + wall_thick * 0.5, -1.0, "West" in connectors, "West" in open_walls, 90.0)

    # Chunky corner buttresses
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            b.add_box(
                (sx * (half_x - 0.30), sy * (half_y - 0.30), wall_height * 0.5 + 0.10),
                (0.76, 0.76, wall_height + 0.22),
                trim_color,
                "matte",
                bevel=0.03,
                group="Exterior_Architecture",
            )
            b.add_box(
                (sx * (half_x - 0.30), sy * (half_y - 0.30), wall_height + 0.32),
                (0.90, 0.90, 0.22),
                stripe_color,
                "matte",
                bevel=0.025,
                segments=1,
                group="Exterior_Architecture",
            )

    # Connector Empties at doorway ground centers (Z=0)
    if "North" in connectors:
        b.add_connector("Connector_North", (0.0, half_y, 0.0), rot_z_deg=0.0)
    if "South" in connectors:
        b.add_connector("Connector_South", (0.0, -half_y, 0.0), rot_z_deg=180.0)
    if "East" in connectors:
        b.add_connector("Connector_East", (half_x, 0.0, 0.0), rot_z_deg=-90.0)
    if "West" in connectors:
        b.add_connector("Connector_West", (-half_x, 0.0, 0.0), rot_z_deg=90.0)

    # Roof slabs + parapet rim
    rz = wall_height + 0.18
    if roof_mode == "solid":
        b.add_box((0.0, 0.0, rz), (half_x * 2.0, half_y * 2.0, 0.36), trim_color, "matte", bevel=0.025, group="Structure_Roof")
        for bx in (-4.0, 4.0):
            b.add_box((bx, 0.0, wall_height - 0.15), (0.3, half_y * 2.0 - 1.0, 0.3), "cold_tile_dark", "matte", bevel=0.02, group="Structure_Roof")
        # Parapet coping rim around roof perimeter
        b.add_box((0.0, half_y - 0.22, rz + 0.30), (half_x * 2.0 + 0.16, 0.44, 0.26), trim_color, "matte", bevel=0.02, segments=1, group="Structure_Roof")
        b.add_box((0.0, -half_y + 0.22, rz + 0.30), (half_x * 2.0 + 0.16, 0.44, 0.26), trim_color, "matte", bevel=0.02, segments=1, group="Structure_Roof")
        b.add_box((half_x - 0.22, 0.0, rz + 0.30), (0.44, half_y * 2.0 - 0.72, 0.26), trim_color, "matte", bevel=0.02, segments=1, group="Structure_Roof")
        b.add_box((-half_x + 0.22, 0.0, rz + 0.30), (0.44, half_y * 2.0 - 0.72, 0.26), trim_color, "matte", bevel=0.02, segments=1, group="Structure_Roof")
    elif roof_mode == "skylight":
        hole_h = 3.2
        band_y = half_y - hole_h
        b.add_box((0.0, half_y - band_y * 0.5, rz), (half_x * 2.0, band_y, 0.36), trim_color, "matte", bevel=0.025, group="Structure_Roof")
        b.add_box((0.0, -half_y + band_y * 0.5, rz), (half_x * 2.0, band_y, 0.36), trim_color, "matte", bevel=0.025, group="Structure_Roof")
        band_x = half_x - hole_h
        b.add_box((half_x - band_x * 0.5, 0.0, rz), (band_x, hole_h * 2.0, 0.36), trim_color, "matte", bevel=0.025, group="Structure_Roof")
        b.add_box((-half_x + band_x * 0.5, 0.0, rz), (band_x, hole_h * 2.0, 0.36), trim_color, "matte", bevel=0.025, group="Structure_Roof")
        # Parapet rim
        b.add_box((0.0, half_y - 0.22, rz + 0.30), (half_x * 2.0 + 0.16, 0.44, 0.26), trim_color, "matte", bevel=0.02, segments=1, group="Structure_Roof")
        b.add_box((0.0, -half_y + 0.22, rz + 0.30), (half_x * 2.0 + 0.16, 0.44, 0.26), trim_color, "matte", bevel=0.02, segments=1, group="Structure_Roof")
        b.add_box((half_x - 0.22, 0.0, rz + 0.30), (0.44, half_y * 2.0 - 0.72, 0.26), trim_color, "matte", bevel=0.02, segments=1, group="Structure_Roof")
        b.add_box((-half_x + 0.22, 0.0, rz + 0.30), (0.44, half_y * 2.0 - 0.72, 0.26), trim_color, "matte", bevel=0.02, segments=1, group="Structure_Roof")
        # Torn skylight steel rim + bent girders + broken glass shards
        for sx in (-1.0, 1.0):
            b.add_box((sx * hole_h, 0.0, rz + 0.18), (0.28, hole_h * 2.0 + 0.28, 0.36), "yellow", "matte", bevel=0.02, group="Skylight_Frame")
            b.add_box((0.0, sx * hole_h, rz + 0.18), (hole_h * 2.0 + 0.28, 0.28, 0.36), "yellow", "matte", bevel=0.02, group="Skylight_Frame")
        # Bent torn girders arching over skylight opening
        b.add_box((-1.6, 1.2, rz + 0.42), (0.16, 6.6, 0.18), "cold_tile_dark", "metal", rot_deg=(7.0, 11.0, 16.0), bevel=0.01, group="Skylight_Frame")
        b.add_box((1.9, -1.4, rz + 0.36), (0.16, 4.8, 0.18), "cold_tile_dark", "metal", rot_deg=(-9.0, -6.0, -18.0), bevel=0.01, group="Skylight_Frame")
        # Broken glass corner pane remnants
        b.add_prism([(-3.1, -3.1), (-1.4, -3.1), (-3.1, -1.5)], rz + 0.18, rz + 0.24, "mint_light", "glass", bevel=0.005, group="Skylight_Glass")
        b.add_prism([(3.1, 3.1), (1.3, 3.1), (3.1, 1.6)], rz + 0.18, rz + 0.24, "mint_light", "glass", bevel=0.005, group="Skylight_Glass")
