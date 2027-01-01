"""Etiquetas diegeticas de tier/preco nos 10 GLBs de loot da main.

Uso (da raiz do repo):
  blender -b --factory-startup --python tools/blender/loot_props/build_tier_tags.py
  ... -- --out-dir /tmp/tier_out   # nao sobrescreve assets/models

Linguagem (kit de referencia tier_tag_kit_ref, adaptada aos meshes atuais):
  T0 sucata (<60, is_scrap)  etiqueta reta 0,17 m, numero do valor
  T1 uso duplo (40-90)       etiqueta 0,24 m; >=60 ganha chevron duplo coral
                             (degrau do Fiscal, CONTRACTS: persegue quem
                             carrega peca de 60 moedas ou mais)
  T2 hero (>=220)            etiqueta 0,28 m sobre starburst dourado + chevron
Pequena e ao lado da frente, para nao tapar tela, gaveta, painel ou rosto. A 0 %
um X coral risca o preco (<stem>_tier_tag_Scrap, so na aparencia de sucata). O
valor vai tambem como extra do no (value), que tests/loot_wear_tests.gd confere.
O numero e o base_value de data/items/*.tres, em geometria (segmentos
gordinhos dos dois lados da placa), nunca textura nova: tudo e UV de ponto
do palette_atlas.png 512x512 compartilhado e material Mat_Toy_Matte que o
GLB ja embute, entao o PlainPaint/MeshMerge funde a etiqueta na mesma
malha do item (+0 draw calls, sem atlas/Label3D exceptuado). A largura e
dividida pela escala do Model na cena do item, para o tamanho no mundo ser
o da tabela em qualquer item. O mesh existente nao e tocado: a etiqueta
entra como no proprio (<stem>_tier_tag), pendurada na frente (+Y Blender), que
olha para quem carrega o item, com argola e cordao ate uma ancora do item.
Rodar de novo substitui a etiqueta anterior (idempotente).
"""

import json
import math
import os
import re
import sys

import bmesh
import bpy
from mathutils import Euler, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import MODELS_DIR, REPO_ROOT, ToyBuilder, export_objects_glb  # noqa: E402

# item (data/items/<item>.tres) -> GLB, centro da etiqueta e ancora do cordao
# em coordenadas Blender (x direita, y frente, z cima), inclinacao/gingado.
ITEMS = {
    "expired_can": ("loot_scrap_expired_can", (0.15, 0.185, 0.11), (0.125, 0.135, 0.28), 0.10, -0.05),
    "broken_part": ("loot_scrap_broken_part", (0.0, 0.335, 0.055), (0.0, 0.20, 0.10), 0.50, 0.03),
    "car_battery": ("loot_scrap_battery_pack", (-0.15, 0.168, 0.075), (-0.205, 0.145, 0.235), 0.08, 0.04),
    "truck_horn": ("loot_truck_horn", (0.21, -0.27, 0.10), (0.11, -0.14, 0.20), -0.09, -0.03),
    "bottle_crate": ("loot_scrap_bottle_crate", (-0.20, 0.295, 0.12), (-0.385, 0.27, 0.33), 0.08, 0.05),
    "cursed_toaster": ("loot_cursed_toaster", (-0.25, 0.145, 0.095), (-0.212, 0.05, 0.19), 0.10, -0.04),
    "arcane_extinguisher": ("loot_arcane_extinguisher", (0.14, 0.15, 0.15), (0.03, 0.04, 0.47), 0.08, 0.03),
    "portable_generator": ("loot_portable_generator", (0.21, 0.23, 0.29), (0.22, 0.19, 0.47), 0.08, -0.02),
    "golden_register": ("loot_cash_register", (-0.31, 0.20, 0.275), (-0.22, 0.0, 0.33), 0.09, 0.03),
    "golden_monitor": ("loot_crt_monitor", (-0.27, 0.255, 0.16), (-0.325, 0.11, 0.235), 0.08, -0.03),
}

TAG_WORLD_W = {0: 0.17, 1: 0.24, 2: 0.28}
# Meia espessura da placa: frente e verso sao iguais, e os numeros saem 5 mm dela.
FACE_Y = 0.011
TRIM = {0: "wood_dark", 1: "amber_base", 2: "indigo_base"}
# Segmentos de sete segmentos: a b c d e f g
SEGMENTS = {
    "0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc",
    "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abfgcd",
}


def read_item(item_id):
    """base_value, is_scrap e escala do Model, lidos das fontes do repo."""
    tres = open(os.path.join(REPO_ROOT, "data", "items", item_id + ".tres")).read()
    value = int(re.search(r"base_value = (\d+)", tres).group(1))
    is_scrap = "is_scrap = true" in tres
    tscn_path = re.search(r'path="res://(scenes/objects/loot/[^"]+\.tscn)"', tres).group(1)
    tscn = open(os.path.join(REPO_ROOT, tscn_path)).read()
    model = re.search(r'\[node name="Model"[^\]]*\]\ntransform = Transform3D\(([^)]*)\)', tscn)
    scale = abs(float(model.group(1).split(",")[0])) if model else 1.0
    return value, is_scrap, scale


def tier_of(value, is_scrap):
    if value >= 220:
        return 2
    if value >= 60 or not is_scrap:
        return 1
    return 0


def add_prism(builder, points_xz, y_front, y_back, color):
    """Prisma reto de um poligono no plano XZ (placa/starburst da etiqueta)."""
    tbm = bmesh.new()
    front = [tbm.verts.new((x, y_front, z)) for x, z in points_xz]
    back = [tbm.verts.new((x, y_back, z)) for x, z in points_xz]
    tbm.faces.new(front)
    tbm.faces.new(list(reversed(back)))
    for i in range(len(points_xz)):
        j = (i + 1) % len(points_xz)
        tbm.faces.new([back[i], back[j], front[j], front[i]])
    bmesh.ops.recalc_face_normals(tbm, faces=tbm.faces)
    builder._stamp_part(tbm, color, 0, None)


def clipped_rect(w, h, clip):
    x, z, c = w / 2, h / 2, clip
    return [(-x + c, -z), (x - c, -z), (x, -z + c), (x, z - c),
            (x - c, z), (-x + c, z), (-x, z - c), (-x, -z + c)]


def star_points(radius, points=12, inner=0.72):
    pts = []
    for i in range(points * 2):
        r = radius if i % 2 == 0 else radius * inner
        a = math.pi / 2 + i * math.pi / points
        pts.append((r * math.cos(a), r * math.sin(a) * 0.92))
    return pts


def add_digits(builder, text, width, height, y, mirror):
    """Numero em segmentos gordinhos numa face da placa (mirror = verso)."""
    n = len(text)
    gap = 0.16 * width / max(n, 1)
    digit_w = (0.80 * width - gap * (n - 1)) / n
    digit_h = min(digit_w / 0.58, height)
    digit_w = digit_h * 0.58
    total = digit_w * n + gap * (n - 1)
    stroke = max(0.20 * digit_w, 0.006)
    thick = 0.010
    # (dx, dz, sx, sz) de cada segmento em fracoes do digito
    seg = {
        "a": (0, 0.5, 1.0, 0), "g": (0, 0, 1.0, 0), "d": (0, -0.5, 1.0, 0),
        "f": (-0.5, 0.25, 0, 0.5), "b": (0.5, 0.25, 0, 0.5),
        "e": (-0.5, -0.25, 0, 0.5), "c": (0.5, -0.25, 0, 0.5),
    }
    for i, ch in enumerate(text):
        cx = -total / 2 + digit_w / 2 + i * (digit_w + gap)
        for name in SEGMENTS[ch]:
            dx, dz, fx, fz = seg[name]
            sx = digit_w if fx else stroke
            sz = digit_h * fz if fz else stroke
            px = cx + dx * (digit_w - stroke)
            pz = dz * (digit_h - stroke)
            if mirror:
                px = -px
            builder.add_box((sx, thick, sz), "indigo_dark",
                            pos=(px, y, pz), bevel=0.0)


def add_chevrons(builder, width, z, y, mirror):
    """Chevron duplo ^^: o degrau de 60 moedas, legivel sem cor."""
    arm = 0.16 * width
    stroke = max(0.045 * width, 0.008)
    for cx in (-0.17 * width, 0.17 * width):
        for side in (-1, 1):
            px = cx + side * arm * 0.34
            slope = side
            if mirror:
                px = -px
                slope = -side
            builder.add_box((arm, 0.010, stroke), "coral_base",
                            pos=(px, y, z), rot=(0, slope * 0.72, 0), bevel=0.0)


def build_tag(stem, value, tier, scale, matte):
    """Objeto da etiqueta em espaco local (frente +Y, centro na origem)."""
    w = TAG_WORLD_W[tier] / scale
    h = 0.58 * w
    b = ToyBuilder(stem + "_tier_tag")
    if tier == 2:
        add_prism(b, star_points(0.66 * w), 0.002, -0.002, "indigo_dark")
        add_prism(b, star_points(0.63 * w), 0.005, -0.005, "gold_base")
    add_prism(b, clipped_rect(w * 1.10, h * 1.14, 0.10 * w), 0.008, -0.008, TRIM[tier])
    add_prism(b, clipped_rect(w, h, 0.09 * w), FACE_Y, -FACE_Y, "cream_light")
    chevron = value >= 60
    digit_h = 0.52 * h if chevron else 0.68 * h
    # Frente +Y: quem olha a frente ve +X a esquerda, entao o layout da
    # face frontal e espelhado em x para o numero ler certo; verso normal.
    for mirror, y in ((True, FACE_Y), (False, -FACE_Y)):
        # digitos deslocados para cima quando ha banda de chevron embaixo
        sub = ToyBuilder("tmp")
        add_digits(sub, str(value), w, digit_h, 0.0, mirror)
        # reaproveita a geometria do sub-builder com offset em z/y
        dz = 0.10 * h if chevron else 0.0
        sub.bm.verts.ensure_lookup_table()
        for v in sub.bm.verts:
            v.co.y += y
            v.co.z += dz
        _merge_builder(b, sub)
        if chevron:
            add_chevrons(b, w, -0.34 * h, y, mirror)
    # Argola no canto superior esquerdo
    ring_r = max(0.055 * w, 0.012)
    b.add_torus(ring_r, max(0.16 * ring_r, 0.0035), "indigo_dark",
                pos=(-0.40 * w, 0.004, 0.34 * h), rot=(math.pi / 2, 0, 0),
                major_segs=12, minor_segs=6)
    obj = b.to_object([matte], obj_name=stem + "_tier_tag")
    return obj, w, h, ring_r


def build_strike(stem, w, h, matte):
    """O X que risca o preco de uma sucata, dos dois lados, no espaco da etiqueta."""
    b = ToyBuilder(stem + "_tier_tag_Scrap")
    for y in (FACE_Y + 0.007, -FACE_Y - 0.007):
        for side in (-1, 1):
            b.add_box((1.02 * w, 0.006, 0.10 * w), "promo_red_base", pos=(0, y, 0),
                      rot=(0, side * math.atan2(h, w), 0), bevel=0.0)
    return b.to_object([matte], obj_name=b.name)


def _merge_builder(dst, src):
    """Copia faces/UVs de src para dst (mesmo material 0) e libera src."""
    vmap = {v: dst.bm.verts.new(v.co) for v in src.bm.verts}
    for f in src.bm.faces:
        nf = dst.bm.faces.new([vmap[v] for v in f.verts])
        nf.material_index = 0
        nf.smooth = True
        for src_loop, dst_loop in zip(f.loops, nf.loops):
            dst_loop[dst.uv_layer].uv = src_loop[src.uv_layer].uv
    src.bm.free()


def add_cord(tag_obj, ring_world, anchor, width, matte):
    """Cordao da argola ate a ancora, fundido no objeto da etiqueta."""
    mid = (Vector(ring_world) + Vector(anchor)) / 2 + Vector((0, 0.02, 0.015))
    b = ToyBuilder("tier_cord")
    b.add_tube_path([tuple(ring_world), tuple(mid), tuple(anchor)],
                    max(0.018 * width, 0.005), "wood_dark", segs=8)
    cord = b.to_object([matte], obj_name="tier_cord")
    bpy.ops.object.select_all(action="DESELECT")
    tag_obj.select_set(True)
    cord.select_set(True)
    bpy.context.view_layer.objects.active = tag_obj
    bpy.ops.object.join()
    for poly in tag_obj.data.polygons:
        poly.material_index = 0
    tag_obj.data.materials.clear()
    tag_obj.data.materials.append(matte)


def process(item_id, out_dir):
    stem, center, anchor, tilt, roll = ITEMS[item_id]
    value, is_scrap, scale = read_item(item_id)
    tier = tier_of(value, is_scrap)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS_DIR, stem + ".glb"))
    existing = [o for o in bpy.data.objects if o.type == "MESH"
                and "_tier_tag" not in o.name]
    for old in [o for o in bpy.data.objects if "_tier_tag" in o.name]:
        bpy.data.objects.remove(old, do_unlink=True)
    matte = bpy.data.materials["Mat_Toy_Matte"]
    tris_before = sum(len(o.data.polygons) for o in existing)
    tag, w, h, _ring = build_tag(stem, value, tier, scale, matte)
    strike = build_strike(stem, w, h, matte)
    for part in (tag, strike):
        part.location = Vector(center)
        part.rotation_euler = Euler((tilt, 0, roll), "XYZ")
    bpy.context.view_layer.update()
    ring_local = Vector((-0.40 * w, 0.004, 0.34 * h))
    ring_world = tag.matrix_world @ ring_local
    # cordao em espaco do mundo: aplica a transformacao da etiqueta antes
    bpy.ops.object.select_all(action="DESELECT")
    tag.select_set(True)
    strike.select_set(True)
    bpy.context.view_layer.objects.active = tag
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    add_cord(tag, ring_world, anchor, w, matte)
    tag["value"] = value
    tag_tris = len(tag.data.polygons) + len(strike.data.polygons)
    if out_dir:
        import common
        common.MODELS_DIR = out_dir
        os.makedirs(out_dir, exist_ok=True)
    info = export_objects_glb(stem + ".glb", existing + [tag, strike])
    info.update({"item": item_id, "value": value, "tier": tier,
                 "scene_scale": scale, "tag_world_w": round(w * scale, 3),
                 "tris_before": tris_before, "tag_tris": tag_tris})
    print("TIER_TAG " + json.dumps(info))
    return info


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out_dir = None
    if "--out-dir" in argv:
        out_dir = os.path.abspath(argv[argv.index("--out-dir") + 1])
    only = [a for a in argv if a in ITEMS]
    for item_id in (only or list(ITEMS)):
        process(item_id, out_dir)


if __name__ == "__main__":
    main()
