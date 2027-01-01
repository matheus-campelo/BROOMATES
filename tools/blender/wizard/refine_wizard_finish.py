#!/usr/bin/env python3
"""Refino do mago BROOMMATES (char_wizard.glb) — Blender headless, reproduzivel.

Uso (da raiz do repo):
  blender -b --python tools/blender/wizard/refine_wizard_finish.py -- \
      [entrada.glb] [saida.glb]
A entrada e o GLB pre-refino da main 3f89a8d, que nao esta mais na arvore:
  git show 3f89a8d:assets/models/char_wizard.glb > /tmp/char_wizard_in.glb
Saida padrao tools/blender/wizard/char_wizard_refined.glb (intermediario, nao
commitar; o destino final e assets/models/char_wizard.glb).
NAO confundir com refine_wizard.py vizinho: aquele gera o mago a partir do
modelo base/backup; este e o passe de acabamento sobre o GLB da main.
Passe unico: a guarda de entrada aborta se o GLB ja estiver refinado
(8 meshes) — nao reaplicar sobre a propria saida.

REBASE 26/12 sobre a main 3f89a8d (GLB 1.726.140 B, 18.030 tris, 17 surfaces,
3 materiais). O que a main ja absorveu do refino original: atlas rough 0,80 e
split do metal (mat_wizard_atlas_metal rough 0,35/metal 0,80 em fivelas/
estrela) + aparada de ~1 cm na casca traseira da barba + fivela nova no
belt_bag (+160 tris). O que este rebase ainda faz: metal p/ rough 0,70
(faixa CONTRACTS), glossy restante (olhos/frasco, rough 0,18) fosco, e os
itens geometricos 1-5.
CONTRATO NOVO da main (wizard_visual.gd): INSIDE = ["belly", "eyes",
"nose_mouth"] recebe cast_shadow OFF via get_node(nome) — fundir essas tres
em "robe" QUEBRA o visual. "head" tambem fica fora: fundida, leva os shape
keys do rosto para o manto inteiro, que sai da sombra unica do corpo
(BodyShadow) e passa a deformar 6,6 mil vertices por causa de um piscar.
Fusao parcial: arms+belt_bag+hands+legs em "robe"; belly/head/eyes/
nose_mouth/boots/hat/beard separados. 17 -> 11 surfaces, 12 -> 8 meshes.
Convencoes do asset (medidas, nao assumidas):
  - glTF: frente -Z, pivo y=0. No Blender (import glTF): frente +Y, pivo z=0.
  - Meshes destacaveis: "hat" e "beard" (WizardVisual procura por nome sob o
    Skeleton3D); testes tambem procuram "boots" (AABB no chao) e "robe"
    (superficie 0 recebe a variante P2-P4). Esses 4 nomes sao preservados.
  - Shader de variante mascara o matiz-fonte teal 0,547 do atlas: nenhuma
    celula teal/trim e repintada; a barriga e remapeada PARA a celula teal
    do manto, entao ela acompanha a variante junto com o manto.
  - Rig: 18 ossos + sockets vazios HandR/HandL + HatBone/BeardBone. Nenhum
    osso, peso ou socket e alterado; deformacoes sao so de posicao de vertice
    (pesos viajam com o vertice) e UV da barriga.

Refinos (relatorio 01-personagem.md):
  1. Barriga/manto continuo: UV da belly pele -> celula teal do manto +
     achatamento leve da frente + dobras verticais sutis (volume da panca fica).
  2. Barba sem wrap 360: casca das costas comprimida p/ dentro da cabeca,
     bainha traseira levantada/estreitada; mechas frontais (lobulos +
     ponta recortada) abaixo da boca.
  3. Calcanhar: tampao arredondado (heel counter) nas duas botas +
     bevel ponderado nas arestas externas da bota.
  4. Expressoes que se leem de longe: no piscar o globo achata na linha
     das palpebras (antes o branco vazava pelo lado); a boca "O" vira um anel
     a frente da barba, que abre caminho com a shape key de mesmo nome; no
     esforco, dentes cerrados, um olho fechado e o outro apertado. Pesos
     exportados em 0.
  5. Aba do chapeu: ondulacao suave + bevel ponderado na borda.
     Estrela/cordao intocados. Shape keys hat_needle, hat_flat e hat_rolled:
     o mesmo chapeu com outra silhueta para P2, P3 e P4 (WizardPalette), lida
     sem cor de frente e de costas.
  6. Materiais: atlas fosco rough 0,80 metal 0 (ja assim na main);
     mat_wizard_atlas_metal (0,35/0,80) vira mat_wizard_metal rough 0,70
     (piso da faixa CONTRACTS) metal 0,85 SO p/ fivelas/estrela; glossy
     restante (olhos/frasco, 0,18) extinto, vira fosco. 3 -> 2 materiais.
  7. Fusao PARCIAL de surfaces: arms+belt_bag+hands+legs fundem em
     "robe" (superficie 0 = atlas, 1 = metal); belly/eyes/nose_mouth ficam
     separados pelo contrato INSIDE, head pelos shape keys, boots/hat/beard
     pelos contratos de teste/destaque. 17 surfaces -> 11, 12 -> 8 meshes.
"""
import bpy
import bmesh
import collections
import math
import os
import sys
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "..", ".."))
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
SRC = argv[0] if len(argv) > 0 else os.path.join(
    ROOT, "assets", "models", "char_wizard.glb")
DST = argv[1] if len(argv) > 1 else os.path.join(
    SCRIPT_DIR, "char_wizard_refined.glb")


def clamp01(t):
    return max(0.0, min(1.0, t))


def smoothstep(a, b, x):
    """0 em a, 1 em b (a>b inverte)."""
    t = clamp01((x - a) / (b - a)) if a != b else 0.0
    return t * t * (3.0 - 2.0 * t)


def tris(obj):
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


def welded_components(obj):
    """Componentes conexos soldando vertices coincidentes (o import glTF
    separa vertices em costuras de UV/normal). Retorna lista de sets de
    indices de vertice."""
    me = obj.data
    key = {}
    wid = []
    for v in me.vertices:
        k = (round(v.co.x, 4), round(v.co.y, 4), round(v.co.z, 4))
        wid.append(key.setdefault(k, len(key)))
    parent = list(range(len(me.polygons)))

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    v2p = {}
    for pi, p in enumerate(me.polygons):
        for v in p.vertices:
            w = wid[v]
            if w in v2p:
                ra, rb = find(pi), find(v2p[w])
                if ra != rb:
                    parent[ra] = rb
            else:
                v2p[w] = pi
    comp = collections.defaultdict(list)
    for pi in range(len(me.polygons)):
        comp[find(pi)].append(pi)
    out = []
    for pis in comp.values():
        verts = set()
        for pi in pis:
            verts.update(me.polygons[pi].vertices)
        out.append((pis, verts))
    return out


def clear_custom_normals(obj):
    if obj.data.has_custom_normals:
        bpy.ops.object.select_all(action='DESELECT')
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
        bpy.ops.object.mode_set(mode='OBJECT')


def set_principled(mat, roughness, metallic):
    for node in mat.node_tree.nodes:
        if node.type == 'BSDF_PRINCIPLED':
            node.inputs['Roughness'].default_value = roughness
            node.inputs['Metallic'].default_value = metallic


# ---------------------------------------------------------------- import
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
ico = bpy.data.objects.get('Icosphere')  # custom shape dos ossos, nao e asset
if ico:
    bpy.data.objects.remove(ico, do_unlink=True)

meshes = {o.name: o for o in bpy.context.scene.objects if o.type == 'MESH'}
EXPECTED_IN = {'arms', 'beard', 'belly', 'belt_bag', 'boots', 'eyes',
               'hands', 'hat', 'head', 'legs', 'nose_mouth', 'robe'}
if set(meshes) != EXPECTED_IN:
    raise SystemExit(
        f"entrada inesperada {sorted(meshes)}: este passe espera o GLB "
        "pre-refino da main 3f89a8d (12 meshes); nao reaplicar sobre a "
        "propria saida refinada (8 meshes)")
before = {name: tris(o) for name, o in meshes.items()}
print("ANTES tris", sum(before.values()), before)
print("ANTES surfaces", sum(len(o.data.materials) for o in meshes.values()))

atlas = bpy.data.materials['mat_wizard_atlas']
glossy = bpy.data.materials['mat_wizard_atlas_glossy']
# main 3f89a8d: fivelas/estrela ja separadas em mat_wizard_atlas_metal
# (rough 0,35 — fora da faixa fosca); normaliza p/ o mesmo metal do refino.
src_metal = bpy.data.materials.get('mat_wizard_atlas_metal')

# ------------------------------------------------- 6. materiais (antes da fusao)
# mat_wizard_metal: copia do glossy (mesmo atlas), so fivela/estrela.
metal = glossy.copy()
metal.name = 'mat_wizard_metal'
set_principled(atlas, 0.80, 0.0)
set_principled(metal, 0.70, 0.85)


def uv_centroid(obj, poly):
    uv = obj.data.uv_layers.active.data
    us = [uv[li].uv for li in poly.loop_indices]
    return (sum(u.x for u in us) / len(us), sum(u.y for u in us) / len(us))


def is_gold_uv(u, v):
    # celulas douradas do atlas: fivela (x .75-.875, y .125-.25) e
    # estrela (x .875-1, y .125-.25). Frasco sage (y<.125) e olhos
    # (branco/preto, y<.125) ficam foscos.
    return 0.125 <= v <= 0.25 and u >= 0.75


for obj in meshes.values():
    me = obj.data
    if glossy not in list(me.materials) and src_metal not in list(me.materials):
        continue
    # garante slots [atlas, metal]
    poly_mats = []
    for p in me.polygons:
        cur = me.materials[p.material_index]
        if cur == glossy:
            u, v = uv_centroid(obj, p)
            poly_mats.append(metal if is_gold_uv(u, v) else atlas)
        elif cur == src_metal:
            poly_mats.append(metal)
        else:
            poly_mats.append(cur)
    me.materials.clear()
    me.materials.append(atlas)
    if metal in poly_mats:
        me.materials.append(metal)
    for p, m in zip(me.polygons, poly_mats):
        p.material_index = 0 if m == atlas else 1
bpy.data.materials.remove(glossy)
if src_metal is not None:
    bpy.data.materials.remove(src_metal)

# ------------------------------------------------- 1. barriga -> manto continuo
belly = meshes['belly']
uv = belly.data.uv_layers.active.data
for d in uv:  # celula de pele (.188,.188) -> celula teal do manto (.25,.75)
    d.uv.x += 0.062
    d.uv.y += 0.562
for v in belly.data.vertices:
    x, y, z = v.co
    front = smoothstep(0.16, 0.30, y) * smoothstep(0.66, 0.56, z)
    if front > 0:
        # tecido, nao pele: frente um pouco menos estufada + dobras verticais
        v.co.y = y - 0.014 * front + 0.006 * math.sin(x * 42.0) * front
belly.data.update()
clear_custom_normals(belly)

# ------------------------------------------------- 2. barba: sem wrap + mechas
beard = meshes['beard']
for v in beard.data.vertices:
    x, y, z = v.co
    back = smoothstep(-0.02, -0.30, y)          # 1 = casca profunda das costas
    low = smoothstep(1.02, 0.78, z)             # 1 = bainha inferior
    if y < 0:
        # -0,352 -> -0,303: casca de cabelo atras da cabeca (nuca em
        # y=-0,238) sem a gola que cobria ombros/manto/emblema. Comprimir
        # mais fura a casca (cabeca careca aparece no centro das costas);
        # quem libera ombro/emblema e a bainha levantada, nao a espessura.
        y = y * (1.0 - 0.14 * back)
    z = z + 0.20 * back * low                   # bainha traseira sobe, libera manto/emblema
    x = x * (1.0 - 0.25 * back * low)
    # mechas frontais abaixo da boca (boca/dentes em z>=0,92 intocados)
    front = smoothstep(0.10, 0.30, y) * smoothstep(0.98, 0.88, z)
    if front > 0:
        strand = math.cos(x * 34.0)             # lobulos em x=0, +-0,185, +-0,37
        y = y + 0.020 * strand * front
        z = z - 0.038 * (0.5 + 0.5 * strand) * front * smoothstep(0.88, 0.72, z)
    # laterais nao colam no ombro
    z = z + 0.030 * smoothstep(0.28, 0.40, abs(x)) * smoothstep(0.95, 0.80, z) * (1.0 - front)
    v.co = (x, y, z)
beard.data.update()
clear_custom_normals(beard)

# gola do manto fecha a fenda de pele no pescoco (costas, sob a barba nova)
robe_pre = meshes['robe']
for v in robe_pre.data.vertices:
    if v.co.z > 0.92 and v.co.y < -0.08:
        t = smoothstep(0.92, 1.04, v.co.z) * smoothstep(-0.08, -0.20, v.co.y)
        v.co.y -= 0.035 * t
        v.co.z += 0.008 * t
# The raised collar would show through the middle of the beard that covers it.
for v in beard.data.vertices:
    if v.co.y < -0.20:
        v.co.y -= 0.022 * (smoothstep(0.15, 0.06, abs(v.co.x))
                           * smoothstep(0.97, 1.01, v.co.z) * smoothstep(1.10, 1.06, v.co.z))
# The shorter beard uncovers the strap where the robe bulges through it.
for v in meshes['belt_bag'].data.vertices:
    if v.co.y < -0.15:
        v.co.y -= 0.014 * smoothstep(0.76, 0.82, v.co.z) * smoothstep(0.95, 0.90, v.co.z)
robe_pre.data.update()
clear_custom_normals(robe_pre)

# ------------------------------------------------- 4. expressions that read at a glance
# Blender takes the weight 1 of each key from the input: every face would be worn at once.
for obj in meshes.values():
    if obj.data.shape_keys:
        for key in obj.data.shape_keys.key_blocks:
            key.value = 0.0


def parts_of(obj):
    """(vertex indices, their rest points, mean u, mean v) of each connected part."""
    for pis, verts in welded_components(obj):
        uvs = [uv_centroid(obj, obj.data.polygons[pi]) for pi in pis]
        idx = sorted(verts)
        yield (idx, np.array([obj.data.vertices[i].co for i in idx]),
               sum(u for u, _ in uvs) / len(uvs), sum(v for _, v in uvs) / len(uvs))


eyes = meshes['eyes'].data
blink, grimace = (eyes.shape_keys.key_blocks[n].data for n in ('blink', 'effort_grimace'))
# The lids alone never covered the side of the eyeball. It now flattens into the line where
# they meet, and the iris and the pupil become that line. Under a weight one eye shuts and
# the big one only squints, so the wizard still sees where it goes.
for side in (1, -1):
    here = [part for part in parts_of(meshes['eyes']) if part[1][:, 0].mean() * side > 0]
    ball = next(pts for _, pts, u, v in here if u < 0.1 and v < 0.1 and len(pts) > 30)
    centre = (ball.max(axis=0) + ball.min(axis=0)) / 2
    reach = max(ball.max(axis=0) - centre) + 0.022
    for idx, pts, u, v in here:
        if v > 0.25:
            shut = None if u > 0.25 else np.array([blink[i].co for i in idx])   # brow or lid
        else:
            shut = pts.copy()
            on_line = u > 0.1
            wide = 0.72 * (ball[:, 0].max() - centre[0]) / (pts[:, 0].max() - centre[0]) if on_line else 1.0
            shut[:, 0] = centre[0] + (pts[:, 0] - centre[0]) * wide
            sag = 0.014 * (1.0 - ((shut[:, 0] - centre[0]) / reach) ** 2)
            shut[:, 2] = centre[2] - sag + (pts[:, 2] - centre[2]) * (0.10 if on_line else 0.03)
            if on_line:
                flat = np.hypot(shut[:, 0] - centre[0], shut[:, 2] - centre[2])
                shut[:, 1] = centre[1] + np.sqrt(np.maximum(reach ** 2 - flat ** 2, 0.0)) + (pts[:, 1] - 0.25) * 0.1
            else:
                shut[:, 1] -= 0.02
        if shut is not None:
            how_far = 0.45 if side > 0 else 1.0
            for i, p, q in zip(idx, pts, shut):
                blink[i].co = Vector(q)
                grimace[i].co = Vector(p + (q - p) * how_far)

mouth = meshes['nose_mouth'].data
mouth_o, grimace = (mouth.shape_keys.key_blocks[n].data for n in ('mouth_o', 'effort_grimace'))
# The O lies on the slope of the face, and its edge runs back into the skin: in a tumble the
# beard flies off, and a mouth that stands clear of the chin would hang in the air.
O_AT = np.array([0.0, 0.249, 0.987])
O_SLOPE = 0.36
O_RADIUS = 0.060
face = BVHTree.FromObject(meshes['head'], bpy.context.evaluated_depsgraph_get())


def skin_y(x, z):
    return face.ray_cast(Vector((x, 1.0, z)), Vector((0.0, -1.0, 0.0)))[0].y


for idx, pts, u, v in parts_of(meshes['nose_mouth']):
    x, y, z = pts.T
    if z.mean() > 1.06:                                     # the nose, as it came
        continue
    half = (pts.max(axis=0) - pts.min(axis=0)) / 2
    mid = (pts.max(axis=0) + pts.min(axis=0)) / 2
    o, strain = pts.copy(), pts.copy()
    rim = np.zeros(len(x))
    if u > 0.38:                                            # the two buck teeth
        o[:] = np.stack([x * 0.62, (y - mid[1]) * 0.6 - 0.004,
                         O_AT[2] + O_RADIUS * 0.62 + (z - mid[2]) * 0.55], axis=1)
        near = (np.abs(x) - 0.004) / 0.052                  # clenched: a full row, edge to edge
        strain[:] = np.stack([np.sign(x) * (0.002 + near * 0.098), y + 0.022 - 0.03 * near ** 2,
                              0.968 + (z - mid[2]) * 1.0], axis=1)
    elif u > 0.33 and half[0] > 0.1:                        # the lip: a smile into a ring
        smile, deep = np.polyfit(x, z, 2), np.polyfit(x, y, 2)
        thick = (z - np.polyval(smile, x)) / np.hypot(1.0, np.polyval(np.polyder(smile), x))
        turn = -np.pi / 2 + x / half[0] * np.radians(174.0)
        out = O_RADIUS - thick * 1.1
        o[:] = np.stack([out * np.cos(turn), (y - np.polyval(deep, x)) * 1.1,
                         O_AT[2] + out * np.sin(turn)], axis=1)
        strain[:, 2] = 0.917 + thick + 0.012 * (x / half[0]) ** 2
        strain[:, 1] += 0.012
    else:                                                   # the dark inside and the tongue
        way = np.stack([(x - mid[0]) / half[0], (z - mid[2]) / half[2]], axis=1)
        far = np.minimum(np.hypot(*way.T), 1.0)
        turn = np.arctan2(way[:, 1], way[:, 0])
        if half[0] > 0.15:                                  # the frame: from the lip back into the skin
            rim = (far - far.min()) / (1.0 - far.min())
            out, at_y = O_RADIUS + 0.012 * rim, np.full(len(x), -0.006)
        else:
            small = half[0] < 0.08
            out = O_RADIUS * (0.6 if small else 1.0) * far
            at_y = np.full(len(x), -0.008 if small else -0.013) + (y - mid[1]) * 0.1
        o[:] = np.stack([out * np.cos(turn), at_y,
                         O_AT[2] + out * np.sin(turn) - (0.02 if half[0] < 0.08 else 0.0)], axis=1)
        strain[:, 2] = 0.962 + (z - mid[2]) * 0.8
    o[:, 1] += O_AT[1] + O_SLOPE * (o[:, 2] - O_AT[2])
    for p, back in zip(o, rim):
        if back > 0.0:
            p[1] += back * (skin_y(p[0], p[2]) - 0.01 - p[1])
    for i, p, q in zip(idx, o, strain):
        mouth_o[i].co = Vector(p)
        grimace[i].co = Vector(q)

# The beard flies up by as much as 33 degrees in a fall, which hid the whole mouth. Around
# the O it opens, more upwards and downwards than to the sides, and hangs as much lower as
# most of that flight lifts it: the O shows all the way, and the tips still fly.
beard.shape_key_add(name='Basis', from_mix=False)
open_beard = beard.shape_key_add(name='mouth_o', from_mix=False)
chin = bpy.data.objects['wizard_rig'].data.bones['BeardBone'].head_local
HOLE_Z, HOLE, HOLE_REACH, HOLE_TALL = 0.972, 0.105, 0.21, 1.7
for v, key in zip(beard.data.vertices, open_beard.data):
    x, y, z = v.co
    if y < 0.05:
        continue
    up = (z - HOLE_Z) / HOLE_TALL
    off = math.hypot(x, up)
    if 0.0 < off < HOLE_REACH:
        wide = HOLE / off + 1.0 - HOLE / HOLE_REACH
        x, up = x * wide, up * wide
    near = smoothstep(0.32, 0.16, math.hypot(v.co.x, v.co.z - HOLE_Z))
    key.co = Vector((x, y, HOLE_Z + up * HOLE_TALL - math.sin(math.radians(25.0)) * (y - chin.y) * near))
open_beard.value = 0.0

# ------------------------------------------------- 5. aba do chapeu: onda + bevel
hat = meshes['hat']
# The ring under the crown joined each point of its outer edge (z 1.285) to the mirrored
# one of its inner edge (z 1.27): a sheet twisted across the opening, torn in front.
def ring_edge(poly, z):
    return [i for i in poly.vertices if abs(hat.data.vertices[i].co.z - z) < 0.001
            and math.hypot(*hat.data.vertices[i].co[:2]) < 0.32]


ring = [p for p in hat.data.polygons if ring_edge(p, 1.27) and ring_edge(p, 1.285)]
inner = {i: hat.data.vertices[i].co for p in ring for i in ring_edge(p, 1.27)}
for p in ring:
    for loop in (hat.data.loops[i] for i in p.loop_indices):
        if loop.vertex_index in inner:
            x, y, _z = inner[loop.vertex_index]
            loop.vertex_index = min(
                inner, key=lambda i: math.hypot(inner[i].x + x, inner[i].y - y))
hat.data.update(calc_edges=True)
assert not hat.data.validate()

# componente da aba = o que tem vertice com maior raio horizontal em z<1,36
brim_verts = set()
best_r = 0.0
for pis, verts in welded_components(hat):
    r = max(math.hypot(hat.data.vertices[i].co.x, hat.data.vertices[i].co.y)
            for i in verts if hat.data.vertices[i].co.z < 1.36) \
        if any(hat.data.vertices[i].co.z < 1.36 for i in verts) else 0.0
    if r > best_r:
        best_r, brim_verts = r, verts
for i in brim_verts:
    co = hat.data.vertices[i].co
    r = math.hypot(co.x, co.y)
    if r > 0.30:
        ang = math.atan2(co.y, co.x)
        co.z += 0.024 * math.sin(ang * 5.0 + 0.6) * smoothstep(0.32, 0.54, r)
hat.data.update()


def bevel_weighted(obj, width, edge_ok):
    """Bevel so nas arestas marcadas (bevel_weight_edge), sem tocar no rig:
    remove o modifier Armature, aplica o bevel, recoloca o Armature."""
    me = obj.data
    if 'bevel_weight_edge' in me.attributes:
        me.attributes.remove(me.attributes['bevel_weight_edge'])
    attr = me.attributes.new(name='bevel_weight_edge', type='FLOAT', domain='EDGE')
    # angulo entre faces adjacentes (por posicao soldada)
    me.calc_loop_triangles()
    edge_faces = collections.defaultdict(list)
    for p in me.polygons:
        vs = list(p.vertices)
        for a, b in zip(vs, vs[1:] + vs[:1]):
            edge_faces[tuple(sorted((a, b)))].append(p)
    marked = 0
    for ei, e in enumerate(me.edges):
        a, b = e.vertices
        if not edge_ok(me.vertices[a].co, me.vertices[b].co):
            continue
        faces = edge_faces.get(tuple(sorted((a, b))), [])
        if len(faces) == 2:
            ang = faces[0].normal.angle(faces[1].normal)
            if ang < math.radians(38):
                continue
        attr.data[ei].value = 1.0
        marked += 1
    print(f"bevel {obj.name}: {marked} arestas marcadas, largura {width}")
    arm_mod = None
    for m in list(obj.modifiers):
        if m.type == 'ARMATURE':
            arm_mod = m.object
            obj.modifiers.remove(m)
    mod = obj.modifiers.new(name='refine_bevel', type='BEVEL')
    mod.limit_method = 'WEIGHT'
    mod.width = width
    mod.segments = 2
    mod.miter_outer = 'MITER_ARC'
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)
    if arm_mod is not None:
        m = obj.modifiers.new(name='Armature', type='ARMATURE')
        m.object = arm_mod
    clear_custom_normals(obj)


# borda externa da aba (r>0,47), longe da estrela/cordao (x<-0,38, z>1,36)
bevel_weighted(hat, 0.012,
               lambda a, b: math.hypot(a.x, a.y) > 0.47 and math.hypot(b.x, b.y) > 0.47
               and a.z < 1.38 and b.z < 1.38)

# ------------------------------------------------- 5b. one hat shape per player
CROWN = [(0.0, 0.0, 1.30), (0.0, 0.0, 1.50), (-0.015, 0.0, 1.60), (-0.04, -0.01, 1.70),
         (-0.085, -0.025, 1.80), (-0.16, -0.045, 1.88), (-0.27, -0.065, 1.91),
         (-0.40, -0.085, 1.90), (-0.557, -0.092, 1.865)]
# Where the star's cord is tied, as the x of the cord in the hat of player 1.
TIED_AT_X = -0.468


def curve_through(points, count=400):
    """Evenly spaced points of a smooth curve, and a frame at each that never twists."""
    pts = np.array(points, dtype=float)
    pts = np.vstack([2 * pts[0] - pts[1], pts, 2 * pts[-1] - pts[-2]])
    dense = []
    for a, b, c, d in zip(pts, pts[1:], pts[2:], pts[3:]):
        for t in np.linspace(0.0, 1.0, 60, endpoint=False):
            dense.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2
                                + (3 * b - a - 3 * c + d) * t ** 3))
    dense = np.array(dense + [pts[-2]])
    run = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(dense, axis=0), axis=1))])
    at = np.linspace(0.0, run[-1], count)
    line = np.stack([np.interp(at, run, dense[:, i]) for i in range(3)], axis=1)
    along = np.gradient(line, axis=0)
    along /= np.linalg.norm(along, axis=1)[:, None]
    side = np.array([1.0, 0.0, 0.0])
    sides = []
    for way in along:
        side = side - way * side.dot(way)
        side /= np.linalg.norm(side)
        sides.append(side)
    sides = np.array(sides)
    return line, along, sides, np.cross(along, sides)


def add_hat_look(name, crown, width, brim, star_on_tip):
    """A shape key that bends the crown along `crown`, `width(t)` times as thick at share t
    of its way, and moves each vertex of the brim with `brim(x, y, z)`."""
    old_line, old_along, old_side, old_up = curve_through(CROWN)
    line, along, side, up = curve_through(crown)
    tied = int(np.argmin(np.abs(old_line[:, 0] - TIED_AT_X)))
    key = hat.shape_key_add(name=name, from_mix=False)
    for _pis, verts in welded_components(hat):
        co = np.array([hat.data.vertices[i].co for i in verts])
        if co[:, 2].max() < 1.36 and np.hypot(co[:, 0], co[:, 1]).max() > 0.47:
            new = np.array([brim(*p) for p in co])
        elif co[:, 2].max() < 1.88 and co[:, 0].max() < -0.38:
            # The cord, its bead and the star hang: they move but never bend.
            new = co + line[tied] - old_line[tied]
            if star_on_tip:
                star = co[:, 2].min() < 1.60
                new = (co - np.array([TIED_AT_X, -0.095, 1.663]) if star
                       else np.zeros_like(co)) + line[-1] + along[-1] * (0.05 if star else -0.06)
        else:
            near = np.argmin(np.linalg.norm(co[:, None] - old_line[None], axis=2), axis=1)
            off = co - old_line[near]
            thick = np.array([width(n / (len(line) - 1)) for n in near])
            new = (line[near] + along[near] * np.sum(off * old_along[near], axis=1)[:, None]
                   + side[near] * (thick * np.sum(off * old_side[near], axis=1))[:, None]
                   + up[near] * (thick * np.sum(off * old_up[near], axis=1))[:, None])
        for i, p in zip(verts, new):
            key.data[i].co = Vector(p)
    key.value = 0.0


def wider_brim(x, y, z):
    grow = 1.0 + 0.24 * smoothstep(0.25, 0.55, math.hypot(x, y))
    return x * grow, y * grow, 1.30 + (z - 1.30) * 0.6


def rolled_brim(x, y, z):
    r = math.hypot(x, y)
    roll = smoothstep(0.27, 0.55, r) * (x / r) ** 2
    return x * (1.0 - 0.16 * roll), y, z + 0.30 * roll


hat.shape_key_add(name='Basis', from_mix=False)
# The name over the wizard starts at 2.13 m (remote_wizard.tscn): no hat may reach it.
add_hat_look('hat_needle',
             [(0.0, 0.0, 1.30), (0.0, 0.0, 1.48), (0.012, 0.0, 1.66), (-0.012, 0.0, 1.83),
              (0.0, 0.0, 1.98)],
             lambda t: 1.0 - 0.22 * smoothstep(0.1, 0.5, t), lambda x, y, z: (x, y, z), True)
add_hat_look('hat_flat',
             [(0.0, 0.0, 1.30), (0.0, 0.0, 1.44), (-0.01, 0.0, 1.53), (-0.04, 0.0, 1.60)],
             lambda t: 1.0 + 0.1 * smoothstep(0.1, 0.4, t), wider_brim, True)
add_hat_look('hat_rolled',
             [(0.0, 0.0, 1.30), (0.0, 0.0, 1.50), (0.0, -0.03, 1.64), (0.0, -0.12, 1.75),
              (0.0, -0.26, 1.76), (0.0, -0.38, 1.70)],
             lambda t: 1.0, rolled_brim, False)

# ------------------------------------------------- 3. botas: tampao do calcanhar + bevel
boots = meshes['boots']
plugs = []
for side, cx in (('r', 0.170), ('l', -0.170)):
    bpy.ops.mesh.primitive_cube_add(location=(cx, -0.045, 0.085))
    plug = bpy.context.active_object
    plug.name = f'heel_plug_{side}'
    plug.dimensions = (0.190, 0.150, 0.115)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    mod = plug.modifiers.new(name='round', type='BEVEL')
    mod.width = 0.028
    mod.segments = 3
    bpy.ops.object.modifier_apply(modifier=mod.name)
    # UV chapada na celula marrom da bota + material fosco
    uv_layer = plug.data.uv_layers.active
    for d in uv_layer.data:
        d.uv = (0.625, 0.375)
    plug.data.materials.append(atlas)
    for p in plug.data.polygons:
        p.use_smooth = True
    # pesos: segue o pe com um pouco da canela (como o couro do calcanhar)
    plug.parent = boots.parent
    for gname, w in ((f'foot_{side}', 0.7), (f'shin_{side}', 0.3)):
        grp = plug.vertex_groups.new(name=gname)
        grp.add(list(range(len(plug.data.vertices))), w, 'REPLACE')
    arm = plug.modifiers.new(name='Armature', type='ARMATURE')
    arm.object = bpy.data.objects['wizard_rig']
    plugs.append(plug)

# funde os tampoes nas botas (mesmos grupos de peso por nome)
bpy.ops.object.select_all(action='DESELECT')
for plug in plugs:
    plug.select_set(True)
boots.select_set(True)
bpy.context.view_layer.objects.active = boots
bpy.ops.object.join()

# bevel nas arestas externas da bota (nao na fivela dourada nem nos cadarcos:
# limita por z<0,30 e aresta longa o bastante p/ ser silhueta, nao detalhe)
bevel_weighted(boots, 0.009,
               lambda a, b: a.z < 0.30 and b.z < 0.30
               and (a - b).length > 0.035
               and abs(a.x) > 0.04 and abs(b.x) > 0.04)

# ------------------------------------------------- 7. fusao parcial em "robe"
# belly/eyes/nose_mouth NAO fundem: wizard_visual.gd (main) faz
# get_node(nome) nelas p/ cast_shadow OFF (INSIDE). Fundir quebraria o
# visual e/ou apagaria a sombra do manto inteiro.
robe = meshes['robe']
join_names = ['arms', 'belt_bag', 'hands', 'legs']
bpy.ops.object.select_all(action='DESELECT')
for name in join_names:
    meshes[name].select_set(True)
robe.select_set(True)
bpy.context.view_layer.objects.active = robe
bpy.ops.object.join()
robe.name = 'robe'
robe.data.name = 'robe'
# ordem de slots do contrato: superficie 0 = atlas (variante), 1 = metal
me = robe.data
poly_mats = [me.materials[p.material_index] for p in me.polygons]
me.materials.clear()
me.materials.append(atlas)
if metal in poly_mats:
    me.materials.append(metal)
for p, m in zip(me.polygons, poly_mats):
    p.material_index = 0 if m == atlas else 1

# ------------------------------------------------- verificacao + export
final = {o.name: o for o in bpy.context.scene.objects if o.type == 'MESH'}
after = {name: tris(o) for name, o in final.items()}
surfaces = sum(len(o.data.materials) for o in final.values())
all_pts = [o.matrix_world @ v.co for o in final.values() for v in o.data.vertices]
bbox = [(min(p[i] for p in all_pts), max(p[i] for p in all_pts)) for i in range(3)]
print("DEPOIS tris", sum(after.values()), after)
print("DEPOIS surfaces", surfaces, "meshes", sorted(final))
print("DEPOIS bbox Blender X/Y/Z", [(round(a, 3), round(b, 3)) for a, b in bbox])
for m in (atlas, metal):
    for node in m.node_tree.nodes:
        if node.type == 'BSDF_PRINCIPLED':
            print("MAT", m.name, "rough", node.inputs['Roughness'].default_value,
                  "metal", node.inputs['Metallic'].default_value)
arm = bpy.data.objects['wizard_rig']
print("OSSOS", [b.name for b in arm.data.bones])
print("OBJETOS", [(o.name, o.type) for o in bpy.context.scene.objects])
assert sum(after.values()) <= 20000, "orcamento de tris estourado"
assert set(final) == {'hat', 'beard', 'boots', 'robe', 'belly', 'head', 'eyes',
                      'nose_mouth'}, "nome de contrato sumiu"
assert bbox[2][0] > -0.01, "pivo saiu da base"

os.makedirs(os.path.dirname(DST), exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(
    filepath=DST, export_format='GLB', use_selection=True,
    export_yup=True, export_apply=False, export_animations=False,
    export_skins=True, export_materials='EXPORT',
    export_image_format='AUTO', export_texcoords=True, export_normals=True)
print("EXPORTADO", DST, os.path.getsize(DST), "bytes")
