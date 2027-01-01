"""Procedural Stylized Toy PBR geometry & glTF export helpers for BROOMMATES."""

import math
import os
import random
import bpy
import bmesh
from mathutils import Euler, Vector

from palette_materials import get_materials, pin_uv_to_tone


def clear_scene():
    """Reset the current Blender scene to an empty state."""
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for collection in (bpy.data.meshes, bpy.data.curves, bpy.data.metaballs,
                       bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        for item in list(collection):
            if item.users == 0:
                collection.remove(item)


def _link_obj(obj):
    if obj.name not in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.link(obj)
    return obj


def _finalize_part(obj, tone_key: str, mat_key: str, bevel: float,
                   segments: int, jitter: float = 0.004):
    """Apply transforms, bevel, smooth shading, weighted normals, and pin UVs."""
    _link_obj(obj)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj

    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    mats = get_materials()
    mat = mats[mat_key]
    if len(obj.data.materials) == 0:
        obj.data.materials.append(mat)
    else:
        obj.data.materials[0] = mat

    if bevel > 0.0005:
        bev = obj.modifiers.new(name="Bevel", type="BEVEL")
        bev.width = bevel
        bev.segments = segments
        bev.limit_method = "ANGLE"
        bev.angle_limit = math.radians(30.0)
        bev.use_clamp_overlap = True
        bpy.ops.object.modifier_apply(modifier=bev.name)

    for poly in obj.data.polygons:
        poly.use_smooth = True

    pin_uv_to_tone(obj.data, tone_key, jitter=jitter)

    wn = obj.modifiers.new(name="WeightedNormal", type="WEIGHTED_NORMAL")
    wn.keep_sharp = True
    bpy.ops.object.modifier_apply(modifier=wn.name)

    obj.select_set(False)
    return obj


def make_box(name: str, size, center, tone: str, mat_key: str = "matte",
             bevel: float = 0.02, segments: int = 2, rot=(0.0, 0.0, 0.0)):
    """Create a beveled toy box centered at `center` with dimensions `size` (x,y,z)."""
    mesh = bpy.data.meshes.new(name + "_mesh")
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(center)
    obj.rotation_euler = Euler(rot, "XYZ")
    return _finalize_part(obj, tone, mat_key, bevel, segments)


def make_cyl(name: str, radius: float, depth: float, center, tone: str,
             mat_key: str = "matte", vertices: int = 16, bevel: float = 0.015,
             segments: int = 2, rot=(0.0, 0.0, 0.0), radius2: float = None):
    """Create a beveled cylinder or truncated cone centered at `center`."""
    r2 = radius if radius2 is None else radius2
    mesh = bpy.data.meshes.new(name + "_mesh")
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=vertices,
        radius1=radius,
        radius2=r2,
        depth=depth,
    )
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(center)
    obj.rotation_euler = Euler(rot, "XYZ")
    return _finalize_part(obj, tone, mat_key, bevel, segments)


def make_sphere(name: str, radius: float, center, tone: str, mat_key: str = "matte",
                u_seg: int = 14, v_seg: int = 10, scale=(1.0, 1.0, 1.0),
                rot=(0.0, 0.0, 0.0)):
    """Create a smooth stylized sphere/ellipsoid centered at `center`."""
    mesh = bpy.data.meshes.new(name + "_mesh")
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u_seg, v_segments=v_seg, radius=radius)
    # Blender gives these faces in another order each time it runs, and the same model came out with other bytes.
    bm.verts.index_update()
    places = {face: place for place, face in enumerate(sorted(bm.faces, key=lambda face: [v.index for v in face.verts]))}
    bm.faces.sort(key=places.get)
    bmesh.ops.scale(bm, vec=Vector(scale), verts=bm.verts)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(center)
    obj.rotation_euler = Euler(rot, "XYZ")
    return _finalize_part(obj, tone, mat_key, bevel=0.0, segments=1)


def make_metaball_cluster(name: str, lobes, resolution: float, target_tris: int,
                          tone: str, mat_key: str = "matte", flat_bottom_z: float = None):
    """Create a unified seamless Pixar-style puffy mesh from metaball lobes `(x, y, z, radius, sx, sy, sz)`."""
    mball = bpy.data.metaballs.new(name + "_mb")
    mball.resolution = resolution
    mball.threshold = 0.6
    for lobe in lobes:
        x, y, z, r = lobe[0], lobe[1], lobe[2], lobe[3]
        sx, sy, sz = (lobe[4], lobe[5], lobe[6]) if len(lobe) >= 7 else (1.0, 1.0, 1.0)
        el = mball.elements.new(type="ELLIPSOID")
        el.co = (x, y, z)
        el.radius = r
        el.size_x = sx
        el.size_y = sy
        el.size_z = sz

    mb_obj = bpy.data.objects.new(name, mball)
    _link_obj(mb_obj)
    bpy.ops.object.select_all(action="DESELECT")
    mb_obj.select_set(True)
    bpy.context.view_layer.objects.active = mb_obj
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.active_object

    if flat_bottom_z is not None:
        for v in obj.data.vertices:
            if v.co.z < flat_bottom_z:
                v.co.z = flat_bottom_z + (v.co.z - flat_bottom_z) * 0.15

    # Decimate cleanly to target triangle budget while keeping puffy silhouette
    obj.data.calc_loop_triangles()
    cur_tris = len(obj.data.loop_triangles)
    if cur_tris > target_tris:
        dec = obj.modifiers.new(name="Decimate", type="DECIMATE")
        dec.ratio = max(0.05, float(target_tris) / float(cur_tris))
        bpy.ops.object.modifier_apply(modifier=dec.name)

    return _finalize_part(obj, tone, mat_key, bevel=0.0, segments=1)


def make_faceted_cliff(name: str, rx: float, ry: float, height: float,
                       center, seed: int, tone: str, mat_key: str = "matte",
                       subdivs: int = 2, taper: float = 0.25):
    """Build a sculpted stylized floating cliff rock mass with crisp beveled strata."""
    rng = random.Random(seed)
    mesh = bpy.data.meshes.new(name + "_mesh")
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdivs, radius=1.0)
    for v in bm.verts:
        z_norm = v.co.z  # -1..1
        # Taper dramatically toward bottom while keeping full top width flush
        t_factor = taper + (1.0 - taper) * ((z_norm + 1.0) * 0.5) ** 0.65
        noise = 1.0 + rng.uniform(-0.15, 0.15)
        v.co.x *= rx * t_factor * noise
        v.co.y *= ry * t_factor * noise
        v.co.z *= height * 0.5
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(center)
    return _finalize_part(obj, tone, mat_key, bevel=0.025, segments=1)


def make_curved_branch(name: str, points_radii, tone: str, mat_key: str = "matte",
                       bevel_res: int = 2, res_u: int = 6):
    """Build a smooth tapered curved wooden branch/trunk from `[(x, y, z, radius), ...]`."""
    curve_data = bpy.data.curves.new(name + "_curve", type="CURVE")
    curve_data.dimensions = "3D"
    curve_data.resolution_u = res_u
    curve_data.bevel_depth = 1.0
    curve_data.bevel_resolution = bevel_res
    curve_data.use_fill_caps = True

    spline = curve_data.splines.new("NURBS")
    spline.points.add(len(points_radii) - 1)
    for idx, (x, y, z, r) in enumerate(points_radii):
        spline.points[idx].co = (x, y, z, 1.0)
        spline.points[idx].radius = r
    spline.use_endpoint_u = True
    spline.order_u = min(4, len(points_radii))

    curve_obj = bpy.data.objects.new(name, curve_data)
    _link_obj(curve_obj)
    bpy.ops.object.select_all(action="DESELECT")
    curve_obj.select_set(True)
    bpy.context.view_layer.objects.active = curve_obj
    bpy.ops.object.convert(target="MESH")
    mesh_obj = bpy.context.active_object
    return _finalize_part(mesh_obj, tone, mat_key, bevel=0.0, segments=1)


def make_prism(name: str, points_2d, z_min: float, z_max: float, tone: str,
               mat_key: str = "matte", bevel: float = 0.02, segments: int = 2,
               loc=(0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0)):
    """Extrude a 2D polygon from z_min to z_max into a chunky beveled solid."""
    mesh = bpy.data.meshes.new(name + "_mesh")
    bm = bmesh.new()
    verts_bot = [bm.verts.new((p[0], p[1], z_min)) for p in points_2d]
    face_bot = bm.faces.new(verts_bot)
    bmesh.ops.recalc_face_normals(bm, faces=[face_bot])
    res = bmesh.ops.extrude_face_region(bm, geom=[face_bot])
    extruded_verts = [g for g in res["geom"] if isinstance(g, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, verts=extruded_verts, vec=(0.0, 0.0, z_max - z_min))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(loc)
    obj.rotation_euler = Euler(rot, "XYZ")
    return _finalize_part(obj, tone, mat_key, bevel, segments)


def make_arch(name: str, span: float, height: float, thickness: float,
              depth: float, center, tone: str, mat_key: str = "matte",
              arch_segs: int = 10, bevel: float = 0.015, rot=(0.0, 0.0, 0.0)):
    """Build a chunky Guild arch (legs + semicircular/segmental header)."""
    r_inner = max(0.2, (span - 2.0 * thickness) * 0.5)
    r_outer = r_inner + thickness
    leg_h = max(0.2, height - r_outer)

    bm = bmesh.new()
    ring_pts_in = []
    ring_pts_out = []
    for i in range(arch_segs + 1):
        ang = math.pi * (1.0 - i / arch_segs)
        ca, sa = math.cos(ang), math.sin(ang)
        ring_pts_in.append((r_inner * ca, leg_h + r_inner * sa))
        ring_pts_out.append((r_outer * ca, leg_h + r_outer * sa))

    hy = depth * 0.5
    v0 = bm.verts.new((-r_outer, -hy, 0.0))
    v1 = bm.verts.new((-r_inner, -hy, 0.0))
    v2 = bm.verts.new((-r_inner, -hy, leg_h))
    v3 = bm.verts.new((-r_outer, -hy, leg_h))
    bm.faces.new((v0, v1, v2, v3))

    v4 = bm.verts.new((r_inner, -hy, 0.0))
    v5 = bm.verts.new((r_outer, -hy, 0.0))
    v6 = bm.verts.new((r_outer, -hy, leg_h))
    v7 = bm.verts.new((r_inner, -hy, leg_h))
    bm.faces.new((v4, v5, v6, v7))

    for i in range(arch_segs):
        a0 = bm.verts.new((ring_pts_out[i][0], -hy, ring_pts_out[i][1]))
        a1 = bm.verts.new((ring_pts_in[i][0], -hy, ring_pts_in[i][1]))
        a2 = bm.verts.new((ring_pts_in[i + 1][0], -hy, ring_pts_in[i + 1][1]))
        a3 = bm.verts.new((ring_pts_out[i + 1][0], -hy, ring_pts_out[i + 1][1]))
        bm.faces.new((a0, a1, a2, a3))

    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0001)
    res = bmesh.ops.extrude_face_region(bm, geom=list(bm.faces))
    ext_verts = [g for g in res["geom"] if isinstance(g, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, verts=ext_verts, vec=(0.0, depth, 0.0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    mesh = bpy.data.meshes.new(name + "_mesh")
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(center)
    obj.rotation_euler = Euler(rot, "XYZ")
    return _finalize_part(obj, tone, mat_key, bevel, segments=1)


def make_tube(name: str, points, radius: float, tone: str, mat_key: str = "matte",
              bevel_res: int = 2, res_u: int = 6, cyclic: bool = False):
    """Build a smooth chunky tube/pipe/cable along 3D polyline `points`."""
    curve_data = bpy.data.curves.new(name + "_curve", type="CURVE")
    curve_data.dimensions = "3D"
    curve_data.resolution_u = res_u
    curve_data.bevel_depth = radius
    curve_data.bevel_resolution = bevel_res
    curve_data.use_fill_caps = True

    spline = curve_data.splines.new("POLY")
    spline.points.add(len(points) - 1)
    for idx, pt in enumerate(points):
        spline.points[idx].co = (pt[0], pt[1], pt[2], 1.0)
    spline.use_cyclic_u = cyclic

    curve_obj = bpy.data.objects.new(name, curve_data)
    _link_obj(curve_obj)
    bpy.ops.object.select_all(action="DESELECT")
    curve_obj.select_set(True)
    bpy.context.view_layer.objects.active = curve_obj
    bpy.ops.object.convert(target="MESH")
    mesh_obj = bpy.context.active_object
    return _finalize_part(mesh_obj, tone, mat_key, bevel=0.0, segments=1)


def make_3d_text(name: str, text_str: str, size: float, depth: float, loc, rot,
                 tone: str, mat_key: str = "matte", bevel: float = 0.004):
    """Create chunky beveled 3D extruded signage text."""
    font_curve = bpy.data.curves.new(name + "_font", type="FONT")
    font_curve.body = text_str
    font_curve.size = size
    font_curve.extrude = depth * 0.5
    font_curve.bevel_depth = bevel
    font_curve.bevel_resolution = 0
    font_curve.resolution_u = 1
    font_curve.align_x = "CENTER"
    font_curve.align_y = "CENTER"

    obj = bpy.data.objects.new(name, font_curve)
    obj.location = Vector(loc)
    obj.rotation_euler = Euler(rot, "XYZ")
    _link_obj(obj)

    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.convert(target="MESH")
    mesh_obj = bpy.context.active_object
    return _finalize_part(mesh_obj, tone, mat_key, bevel=0.0, segments=1)


def make_rock_underside(name_prefix: str, rx: float, ry: float, depth: float,
                        center_xy, seed: int, tone_main: str, tone_dark: str,
                        ring_count: int = 8, include_pipes: bool = True):
    """Build stepped, chunky multi-clustered floating cliff strata + dangling pipes & roots."""
    rng = random.Random(seed)
    parts = []
    cx, cy = center_xy

    # Under-slab structural steel cross-beams & rim brackets
    for rot_z in (0.0, math.pi * 0.5):
        parts.append(make_box(f"{name_prefix}_ibeam_{int(rot_z*10)}", (rx * 1.75, 0.42, 0.36), (cx, cy, -0.58), "tile_cold_dark", mat_key="metal", bevel=0.02, rot=(0.0, 0.0, rot_z)))

    # 6 Overlapping chunky stepped cliff clusters forming an organic asymmetrical crag
    cluster_count = max(5, min(8, ring_count))
    for i in range(cluster_count):
        ang = (2.0 * math.pi * i) / cluster_count + rng.uniform(-0.22, 0.22)
        dist = rng.uniform(0.28, 0.62)
        bx = cx + rx * dist * math.cos(ang)
        by = cy + ry * dist * math.sin(ang)
        c_rx = rx * rng.uniform(0.38, 0.54)
        c_ry = ry * rng.uniform(0.38, 0.52)
        c_h = depth * rng.uniform(0.58, 0.95)
        tone = tone_main if i % 2 == 0 else tone_dark
        parts.append(make_faceted_cliff(
            f"{name_prefix}_cluster_{i}",
            rx=c_rx,
            ry=c_ry,
            height=c_h,
            center=(bx, by, -0.45 - c_h * 0.46),
            seed=seed + i * 7 + 3,
            tone=tone,
            subdivs=2,
            taper=0.22,
        ))
        # Secondary stepped shelf ledge jutting horizontally under the slab
        parts.append(make_faceted_cliff(
            f"{name_prefix}_ledge_{i}",
            rx=c_rx * 0.72,
            ry=c_ry * 0.72,
            height=c_h * 0.45,
            center=(bx * 1.12, by * 1.12, -0.50 - c_h * 0.20),
            seed=seed + i * 11 + 5,
            tone=tone_dark if i % 2 == 0 else tone_main,
            subdivs=1,
            taper=0.45,
        ))

    # Deep central crag spire tying the clusters together
    parts.append(make_faceted_cliff(
        f"{name_prefix}_spire",
        rx=rx * 0.55,
        ry=ry * 0.55,
        height=depth * 1.05,
        center=(cx + rng.uniform(-0.4, 0.4), cy + rng.uniform(-0.4, 0.4), -0.50 - depth * 0.50),
        seed=seed + 99,
        tone=tone_dark,
        subdivs=2,
        taper=0.16,
    ))

    if include_pipes:
        # Dangling bent industrial pipes & gnarled roots under the floating island
        for pi in range(4):
            ang = pi * (math.pi * 0.5) + rng.uniform(0.2, 0.6)
            px = cx + rx * 0.66 * math.cos(ang)
            py = cy + ry * 0.66 * math.sin(ang)
            drop = rng.uniform(1.6, 2.8)
            is_pipe = (pi % 2 == 0)
            parts.append(make_tube(
                f"{name_prefix}_hang_{pi}",
                [(px, py, -0.45), (px + 0.18 * math.cos(ang), py + 0.18 * math.sin(ang), -0.45 - drop * 0.55),
                 (px + 0.42 * math.cos(ang + 0.4), py + 0.42 * math.sin(ang + 0.4), -0.45 - drop)],
                radius=0.085 if is_pipe else 0.06,
                tone="tile_cold" if is_pipe else "wood_honey_dark",
                mat_key="metal" if is_pipe else "matte",
                bevel_res=1,
                res_u=4,
            ))
    return parts


def _obj_tris(obj) -> int:
    if obj.type != "MESH":
        return 0
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)


def join_objects(objs, name: str):
    """Join a list of mesh objects into a single clean object at origin."""
    valid = [o for o in objs if o is not None and o.type == "MESH"]
    if not valid:
        raise ValueError(f"No mesh objects to join for {name}")
    if len(valid) == 1:
        valid[0].name = name
        return valid[0]

    bpy.ops.object.select_all(action="DESELECT")
    for obj in valid:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = valid[0]
    bpy.ops.object.join()
    joined = bpy.context.active_object
    joined.name = name

    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    joined.select_set(False)
    return joined


def pack_into_submeshes(groups: list, max_single_tris: int = 4200):
    """Join each `(group_name, parts_list)` into chunks guaranteed <= `max_single_tris` each."""
    out_objs = []
    for group_name, parts in groups:
        valid = [p for p in parts if p is not None and p.type == "MESH"]
        if not valid:
            continue
        # Bin-pack parts sequentially into buckets <= max_single_tris
        buckets = []
        cur_bucket = []
        cur_tris = 0
        for p in valid:
            pt = _obj_tris(p)
            if pt > max_single_tris:
                raise RuntimeError(f"Single part {p.name} has {pt} tris > {max_single_tris}")
            if cur_bucket and (cur_tris + pt > max_single_tris):
                buckets.append(cur_bucket)
                cur_bucket = [p]
                cur_tris = pt
            else:
                cur_bucket.append(p)
                cur_tris += pt
        if cur_bucket:
            buckets.append(cur_bucket)

        for idx, bucket in enumerate(buckets):
            mesh_name = group_name if len(buckets) == 1 else f"{group_name}_{idx + 1}"
            out_objs.append(join_objects(bucket, mesh_name))
    return out_objs


def add_connector_empty(name: str, location, rot_z: float = 0.0):
    """Create a standardized doorway connector Empty at ground center (Z=0)."""
    empty = bpy.data.objects.new(name, None)
    empty.empty_display_type = "ARROWS"
    empty.empty_display_size = 0.8
    empty.location = Vector(location)
    empty.rotation_euler = Euler((0.0, 0.0, rot_z), "XYZ")
    empty.scale = Vector((1.0, 1.0, 1.0))
    _link_obj(empty)
    return empty


def count_triangles(objs) -> int:
    """Count total triangulated polygons across mesh objects."""
    depsgraph = bpy.context.evaluated_depsgraph_get()
    total = 0
    for obj in objs:
        if obj.type != "MESH":
            continue
        eval_obj = obj.evaluated_get(depsgraph)
        mesh = eval_obj.to_mesh()
        mesh.calc_loop_triangles()
        total += len(mesh.loop_triangles)
        eval_obj.to_mesh_clear()
    return total


def export_glb(objects, glb_path: str, max_tris: int, max_single_mesh_tris: int = 4500):
    """Validate scale/rotation/tri-budgets (total & per-mesh) and export selected objects as GLB."""
    os.makedirs(os.path.dirname(glb_path), exist_ok=True)
    max_single = 0
    for obj in objects:
        if obj.type == "MESH":
            for s in obj.scale:
                if abs(s - 1.0) > 1e-4:
                    raise RuntimeError(f"Unapplied scale on {obj.name}: {tuple(obj.scale)}")
            for r in obj.rotation_euler:
                if abs(r) > 1e-4:
                    raise RuntimeError(f"Unapplied rotation on {obj.name}: {tuple(obj.rotation_euler)}")
            t = count_triangles([obj])
            max_single = max(max_single, t)
            if t > max_single_mesh_tris:
                raise RuntimeError(
                    f"Single-mesh budget exceeded in {os.path.basename(glb_path)} "
                    f"({obj.name}: {t} > {max_single_mesh_tris})"
                )

    tris = count_triangles(objects)
    if tris == 0:
        raise RuntimeError(f"Zero triangles for {glb_path}")
    if tris > max_tris:
        raise RuntimeError(f"Triangle budget exceeded for {glb_path}: {tris} > {max_tris}")

    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]

    bpy.ops.export_scene.gltf(
        filepath=glb_path,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    size_kb = os.path.getsize(glb_path) / 1024.0
    print(f"[EXPORT OK] {os.path.basename(glb_path)} | tris={tris}/{max_tris} | max_mesh={max_single}/{max_single_mesh_tris} | {size_kb:.1f} KB")
    return tris
