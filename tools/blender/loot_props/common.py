"""Shared Stylized Toy PBR geometry, palette UV, and glTF export helpers for BROOMMATES loot & props."""

import math
import os
import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ATLAS_PATH = os.path.join(REPO_ROOT, "assets", "materials", "palette_atlas.png")
MODELS_DIR = os.path.join(REPO_ROOT, "assets", "models")

# Exact palette UV coordinates (Blender UV space: v=1 top, v=0 bottom)
_COLS = {
    "col0": 0.125,
    "col1": 0.375,
    "col2": 0.625,
    "col3": 0.875,
}

_ROWS = {
    "row0": {"light": 0.96875, "base": 0.875, "dark": 0.78125},
    "row1": {"light": 0.71875, "base": 0.625, "dark": 0.53125},
    "row2": {"light": 0.46875, "base": 0.375, "dark": 0.28125},
    "row3": {"light": 0.21875, "base": 0.125, "dark": 0.03125},
}

_FAMILIES = {
    "wood": ("row0", "col0"),
    "terracotta": ("row0", "col1"),
    "cream": ("row0", "col2"),
    "gold": ("row0", "col3"),
    "mint": ("row1", "col0"),
    "yellow": ("row1", "col1"),
    "promo_red": ("row1", "col2"),
    "cold_tile": ("row1", "col3"),
    "indigo": ("row2", "col0"),
    "amber": ("row2", "col1"),
    "acid_green": ("row2", "col2"),
    "coral": ("row2", "col3"),
    "p_blue": ("row3", "col0"),
    "p_red": ("row3", "col1"),
    "p_yellow": ("row3", "col2"),
    "p_green": ("row3", "col3"),
}

PALETTE = {}
for _name, (_row, _col) in _FAMILIES.items():
    for _shade, _v in _ROWS[_row].items():
        PALETTE[f"{_name}_{_shade}"] = (_COLS[_col], _v)

MAT_MATTE = 0
MAT_METAL = 1
MAT_GLASS = 2
MAT_EMISSIVE = 3


def reset_scene():
    """Reset Blender to an empty scene cleanly."""
    bpy.ops.wm.read_factory_settings(use_empty=True)


def _load_atlas_image():
    """Load palette_atlas.png once with sRGB color space."""
    for img in bpy.data.images:
        if os.path.abspath(bpy.path.abspath(img.filepath)) == os.path.abspath(ATLAS_PATH):
            return img
    img = bpy.data.images.load(ATLAS_PATH, check_existing=True)
    img.colorspace_settings.name = "sRGB"
    return img


def create_material_library():
    """Create the 4 standardized Stylized Toy PBR materials sharing palette_atlas.png."""
    atlas = _load_atlas_image()
    specs = [
        ("Mat_Toy_Matte", 0.0, 0.83, 0.0, False),
        ("Mat_Toy_Metal", 0.80, 0.35, 0.0, False),
        ("Mat_Toy_Glass", 0.0, 0.25, 0.45, False),
        ("Mat_Toy_Emissive", 0.0, 0.55, 0.0, True),
    ]
    mats = []
    for mat_name, metallic, roughness, coat, is_emissive in specs:
        mat = bpy.data.materials.new(name=mat_name)
        mat.use_nodes = True
        nt = mat.node_tree
        nt.nodes.clear()

        out = nt.nodes.new("ShaderNodeOutputMaterial")
        out.location = (400, 0)

        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        bsdf.location = (100, 0)
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
        if "Coat Weight" in bsdf.inputs:
            bsdf.inputs["Coat Weight"].default_value = coat
        if mat_name == "Mat_Toy_Glass" and "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.85

        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.location = (-250, 0)
        tex.image = atlas
        tex.extension = "CLIP"

        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        if is_emissive:
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = 1.5
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
        mats.append(mat)
    return mats


class ToyBuilder:
    """Builds multi-part beveled Stylized Toy PBR meshes into a single clean BMesh."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.uv_layer = self.bm.loops.layers.uv.new("UVMap")
        self._part_uvs = []  # list of (face_list, (u, v), mat_index)

    def _stamp_part(self, temp_bm, color_key, mat_idx=MAT_MATTE, xform=None):
        """Copy temp_bm into self.bm with transform, material index, and tight palette UVs."""
        if color_key not in PALETTE:
            raise KeyError(f"Unknown palette color: {color_key}")
        u, v = PALETTE[color_key]

        if xform is not None:
            bmesh.ops.transform(temp_bm, matrix=xform, verts=temp_bm.verts)

        temp_bm.verts.ensure_lookup_table()
        temp_bm.faces.ensure_lookup_table()

        vert_map = {}
        for tv in temp_bm.verts:
            nv = self.bm.verts.new(tv.co)
            vert_map[tv.index] = nv

        # Tiny micro-offset within +-0.004 keeps tangent space valid & well within +-0.015
        for tf in temp_bm.faces:
            try:
                nf = self.bm.faces.new([vert_map[v.index] for v in tf.verts])
            except ValueError:
                continue
            nf.material_index = mat_idx
            nf.smooth = True
            n_loops = len(nf.loops)
            for idx, loop in enumerate(nf.loops):
                ang = (idx / max(1, n_loops)) * (2.0 * math.pi)
                du = 0.003 * math.cos(ang)
                dv = 0.003 * math.sin(ang)
                loop[self.uv_layer].uv = (u + du, v + dv)

        temp_bm.free()

    @staticmethod
    def _xform(pos=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
        m_loc = Matrix.Translation(Vector(pos))
        m_rot = Euler(tuple(rot), "XYZ").to_matrix().to_4x4()
        m_sca = Matrix.Diagonal(Vector((scale[0], scale[1], scale[2], 1.0)))
        return m_loc @ m_rot @ m_sca

    def add_box(
        self,
        size,
        color_key,
        pos=(0, 0, 0),
        rot=(0, 0, 0),
        bevel=0.015,
        segments=2,
        mat_idx=MAT_MATTE,
        taper_top=None,
    ):
        """Add a centered beveled box (size=(sx, sy, sz))."""
        tbm = bmesh.new()
        bmesh.ops.create_cube(tbm, size=1.0)
        bmesh.ops.scale(tbm, vec=Vector(size), verts=tbm.verts)
        if taper_top is not None:
            tx, ty = taper_top
            for v in tbm.verts:
                if v.co.z > 0.0:
                    v.co.x *= tx
                    v.co.y *= ty
        if bevel > 0.0:
            bmesh.ops.bevel(
                tbm,
                geom=list(tbm.edges),
                offset=bevel,
                offset_type="OFFSET",
                segments=segments,
                profile=0.5,
                affect="EDGES",
                clamp_overlap=True,
            )
        self._stamp_part(tbm, color_key, mat_idx, self._xform(pos, rot))

    def add_cylinder(
        self,
        radius,
        depth,
        color_key,
        pos=(0, 0, 0),
        rot=(0, 0, 0),
        segs=16,
        radius2=None,
        bevel=0.012,
        bevel_segs=2,
        mat_idx=MAT_MATTE,
        cap_ends=True,
    ):
        """Add a beveled cylinder or frustum centered at pos."""
        r2 = radius if radius2 is None else radius2
        tbm = bmesh.new()
        bmesh.ops.create_cone(
            tbm,
            cap_ends=cap_ends,
            cap_tris=False,
            segments=segs,
            radius1=radius,
            radius2=r2,
            depth=depth,
        )
        if bevel > 0.0 and cap_ends:
            cap_edges = [
                e for e in tbm.edges
                if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-4
            ]
            if cap_edges:
                bmesh.ops.bevel(
                    tbm,
                    geom=cap_edges,
                    offset=bevel,
                    offset_type="OFFSET",
                    segments=bevel_segs,
                    profile=0.5,
                    affect="EDGES",
                    clamp_overlap=True,
                )
        self._stamp_part(tbm, color_key, mat_idx, self._xform(pos, rot))

    def add_sphere(
        self,
        radius,
        color_key,
        pos=(0, 0, 0),
        rot=(0, 0, 0),
        scale=(1, 1, 1),
        u_segs=16,
        v_segs=10,
        mat_idx=MAT_MATTE,
    ):
        """Add a smooth UV sphere or ellipsoid."""
        tbm = bmesh.new()
        bmesh.ops.create_uvsphere(
            tbm,
            u_segments=u_segs,
            v_segments=v_segs,
            radius=radius,
        )
        self._stamp_part(tbm, color_key, mat_idx, self._xform(pos, rot, scale))

    def add_torus(
        self,
        major_r,
        minor_r,
        color_key,
        pos=(0, 0, 0),
        rot=(0, 0, 0),
        major_segs=24,
        minor_segs=10,
        arc=2.0 * math.pi,
        mat_idx=MAT_MATTE,
    ):
        """Add a torus or circular arc tube in the XY plane around Z."""
        tbm = bmesh.new()
        closed = abs(arc - 2.0 * math.pi) < 1e-4
        steps = major_segs if closed else major_segs + 1
        rings = []
        for i in range(steps):
            theta = (i / major_segs) * arc
            cx = math.cos(theta) * major_r
            cy = math.sin(theta) * major_r
            radial = Vector((math.cos(theta), math.sin(theta), 0.0))
            up = Vector((0.0, 0.0, 1.0))
            ring = []
            for j in range(minor_segs):
                phi = (j / minor_segs) * 2.0 * math.pi
                p = Vector((cx, cy, 0.0)) + radial * (math.cos(phi) * minor_r) + up * (math.sin(phi) * minor_r)
                ring.append(tbm.verts.new(p))
            rings.append(ring)

        for i in range(len(rings) - (0 if closed else 1)):
            r_a = rings[i]
            r_b = rings[(i + 1) % len(rings)]
            for j in range(minor_segs):
                jn = (j + 1) % minor_segs
                tbm.faces.new([r_a[j], r_a[jn], r_b[jn], r_b[j]])

        if not closed:
            tbm.faces.new(list(reversed(rings[0])))
            tbm.faces.new(rings[-1])

        bmesh.ops.recalc_face_normals(tbm, faces=tbm.faces)
        self._stamp_part(tbm, color_key, mat_idx, self._xform(pos, rot))

    def add_tube_path(
        self,
        points,
        radii,
        color_key,
        segs=10,
        mat_idx=MAT_MATTE,
        cap_ends=True,
    ):
        """Sweep a circular cross-section along 3D points with per-point radius (float or list)."""
        tbm = bmesh.new()
        n_pts = len(points)
        if isinstance(radii, (int, float)):
            r_list = [float(radii)] * n_pts
        else:
            r_list = list(radii)

        pts = [Vector(p) for p in points]
        rings = []
        prev_up = Vector((0.0, 0.0, 1.0))

        for i, p in enumerate(pts):
            if i == 0:
                tangent = (pts[1] - pts[0]).normalized()
            elif i == n_pts - 1:
                tangent = (pts[-1] - pts[-2]).normalized()
            else:
                tangent = (pts[i + 1] - pts[i - 1]).normalized()
            if tangent.length < 1e-6:
                tangent = Vector((0.0, 0.0, 1.0))

            if abs(tangent.dot(prev_up)) > 0.95:
                ref = Vector((1.0, 0.0, 0.0)) if abs(tangent.x) < 0.9 else Vector((0.0, 1.0, 0.0))
            else:
                ref = prev_up
            binorm = tangent.cross(ref).normalized()
            norm = binorm.cross(tangent).normalized()
            prev_up = norm

            r = r_list[i]
            ring = []
            for j in range(segs):
                phi = (j / segs) * 2.0 * math.pi
                vp = p + (binorm * math.cos(phi) + norm * math.sin(phi)) * r
                ring.append(tbm.verts.new(vp))
            rings.append(ring)

        for i in range(n_pts - 1):
            r_a = rings[i]
            r_b = rings[i + 1]
            for j in range(segs):
                jn = (j + 1) % segs
                tbm.faces.new([r_a[j], r_a[jn], r_b[jn], r_b[j]])

        if cap_ends:
            tbm.faces.new(list(reversed(rings[0])))
            tbm.faces.new(rings[-1])

        bmesh.ops.recalc_face_normals(tbm, faces=tbm.faces)
        self._stamp_part(tbm, color_key, mat_idx)

    def add_lathe(
        self,
        profile,
        color_key,
        pos=(0, 0, 0),
        rot=(0, 0, 0),
        segs=16,
        mat_idx=MAT_MATTE,
        cap_bottom=True,
        cap_top=True,
    ):
        """Revolve a 2D (radius, z) profile around the Z axis."""
        tbm = bmesh.new()
        rings = []
        for r, z in profile:
            ring = []
            for j in range(segs):
                theta = (j / segs) * 2.0 * math.pi
                ring.append(tbm.verts.new((r * math.cos(theta), r * math.sin(theta), z)))
            rings.append(ring)

        for i in range(len(rings) - 1):
            r_a = rings[i]
            r_b = rings[i + 1]
            for j in range(segs):
                jn = (j + 1) % segs
                tbm.faces.new([r_a[j], r_a[jn], r_b[jn], r_b[j]])

        if cap_bottom and profile[0][0] > 1e-4:
            tbm.faces.new(list(reversed(rings[0])))
        if cap_top and profile[-1][0] > 1e-4:
            tbm.faces.new(rings[-1])

        bmesh.ops.recalc_face_normals(tbm, faces=tbm.faces)
        self._stamp_part(tbm, color_key, mat_idx, self._xform(pos, rot))

    def add_striped_lathe(
        self,
        profile,
        color_keys,
        pos=(0, 0, 0),
        rot=(0, 0, 0),
        segs=16,
        mat_idx=MAT_MATTE,
    ):
        """Revolve a (radius, z) profile with alternating vertical slice colors."""
        tbm = bmesh.new()
        rings = []
        for r, z in profile:
            ring = []
            for j in range(segs):
                theta = (j / segs) * 2.0 * math.pi
                ring.append(tbm.verts.new((r * math.cos(theta), r * math.sin(theta), z)))
            rings.append(ring)

        uv_temp = tbm.loops.layers.uv.new("UVMap")
        n_colors = len(color_keys)
        for i in range(len(rings) - 1):
            r_a = rings[i]
            r_b = rings[i + 1]
            for j in range(segs):
                jn = (j + 1) % segs
                f = tbm.faces.new([r_a[j], r_a[jn], r_b[jn], r_b[j]])
                ck = color_keys[j % n_colors]
                u, v = PALETTE[ck]
                f.material_index = mat_idx
                f.smooth = True
                for li, loop in enumerate(f.loops):
                    ang = (li / 4.0) * 2.0 * math.pi
                    loop[uv_temp].uv = (u + 0.003 * math.cos(ang), v + 0.003 * math.sin(ang))

        bmesh.ops.recalc_face_normals(tbm, faces=tbm.faces)
        bmesh.ops.transform(tbm, matrix=self._xform(pos, rot), verts=tbm.verts)

        # Copy directly preserving per-face UVs
        vert_map = {}
        for tv in tbm.verts:
            vert_map[tv.index] = self.bm.verts.new(tv.co)
        for tf in tbm.faces:
            nf = self.bm.faces.new([vert_map[v.index] for v in tf.verts])
            nf.material_index = tf.material_index
            nf.smooth = True
            for tl, nl in zip(tf.loops, nf.loops):
                nl[self.uv_layer].uv = tl[uv_temp].uv
        tbm.free()

    def to_object(self, mats, obj_name=None, origin=(0, 0, 0), shift_z0=False):
        """Convert this builder's BMesh into a smoothed, weighted-normal Blender mesh object."""
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        self.bm.verts.ensure_lookup_table()

        if shift_z0:
            min_z = min(v.co.z for v in self.bm.verts)
            if abs(min_z) > 1e-5:
                bmesh.ops.translate(self.bm, vec=Vector((0.0, 0.0, -min_z)), verts=self.bm.verts)

        mesh = bpy.data.meshes.new(obj_name or self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()

        for m in mats:
            mesh.materials.append(m)

        obj = bpy.data.objects.new(obj_name or self.name, mesh)
        obj.location = Vector(origin)
        bpy.context.scene.collection.objects.link(obj)
        bpy.ops.object.select_all(action="DESELECT")
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)

        bpy.ops.object.shade_smooth()
        wn = obj.modifiers.new(name="WeightedNormal", type="WEIGHTED_NORMAL")
        wn.weight = 50
        wn.keep_sharp = False

        bpy.ops.object.convert(target="MESH")
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

        used_mat_indices = {p.material_index for p in obj.data.polygons}
        for idx in reversed(range(len(obj.data.materials))):
            if idx not in used_mat_indices:
                obj.active_material_index = idx
                bpy.ops.object.material_slot_remove()

        return obj

    def build_and_export(self, filename, mats, center_z=False):
        """Finalize mesh, ground pivot to Z=0 (or center_z), verify contracts, and export GLB."""
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        self.bm.verts.ensure_lookup_table()

        if center_z:
            zs = [v.co.z for v in self.bm.verts]
            xs = [v.co.x for v in self.bm.verts]
            ys = [v.co.y for v in self.bm.verts]
            shift = Vector((
                -0.5 * (min(xs) + max(xs)),
                -0.5 * (min(ys) + max(ys)),
                -0.5 * (min(zs) + max(zs)),
            ))
            bmesh.ops.translate(self.bm, vec=shift, verts=self.bm.verts)
        else:
            min_z = min(v.co.z for v in self.bm.verts)
            if abs(min_z) > 1e-5:
                bmesh.ops.translate(self.bm, vec=Vector((0.0, 0.0, -min_z)), verts=self.bm.verts)

        obj = self.to_object(mats, obj_name=self.name, origin=(0, 0, 0), shift_z0=False)
        return export_objects_glb(filename, [obj], expect_z0=not center_z)


def _audit_mesh_object(obj):
    """Return (tri_count, bbox_min, bbox_max, max_uv_err) for one mesh object."""
    me = obj.data
    tri_count = sum(max(0, len(p.vertices) - 2) for p in me.polygons)
    verts_co = [obj.matrix_world @ v.co for v in me.vertices]
    bmin = Vector((min(v.x for v in verts_co), min(v.y for v in verts_co), min(v.z for v in verts_co)))
    bmax = Vector((max(v.x for v in verts_co), max(v.y for v in verts_co), max(v.z for v in verts_co)))

    uv_layer = me.uv_layers.active
    max_uv_err = 0.0
    if uv_layer:
        targets = list(PALETTE.values())
        for d in uv_layer.data:
            u, v = d.uv.x, d.uv.y
            err = min(max(abs(u - tu), abs(v - tv)) for tu, tv in targets)
            if err > max_uv_err:
                max_uv_err = err
    return tri_count, bmin, bmax, max_uv_err


def export_objects_glb(filename, objects, expect_z0=True, max_mesh_tris=4500):
    """Audit all mesh objects (<= 4500 tris each), select them, and export a single GLB."""
    bpy.ops.object.select_all(action="DESELECT")
    total_tris = 0
    max_single_tris = 0
    max_uv_err = 0.0
    gmin = Vector((1e9, 1e9, 1e9))
    gmax = Vector((-1e9, -1e9, -1e9))

    bpy.context.view_layer.update()
    for obj in objects:
        obj.select_set(True)
        tris, bmin, bmax, uv_err = _audit_mesh_object(obj)
        assert tris <= max_mesh_tris, f"{filename} sub-mesh '{obj.name}' exceeded {max_mesh_tris} tris: {tris}"
        assert uv_err <= 0.015, f"{filename} sub-mesh '{obj.name}' UV drift {uv_err:.4f} > 0.015"
        total_tris += tris
        max_single_tris = max(max_single_tris, tris)
        max_uv_err = max(max_uv_err, uv_err)
        for ax in range(3):
            gmin[ax] = min(gmin[ax], bmin[ax])
            gmax[ax] = max(gmax[ax], bmax[ax])

    if expect_z0:
        assert abs(gmin.z) < 1e-3, f"{filename} base Z not 0: {gmin.z}"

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
        export_texcoords=True,
        export_extras=True,
    )
    size_kb = os.path.getsize(out_path) / 1024.0
    return {
        "file": filename,
        "tris": total_tris,
        "max_mesh_tris": max_single_tris,
        "size_kb": size_kb,
        "dims": (
            round(gmax.x - gmin.x, 3),
            round(gmax.y - gmin.y, 3),
            round(gmax.z - gmin.z, 3),
        ),
        "min_z": round(gmin.z, 4),
        "max_uv_err": round(max_uv_err, 4),
    }
