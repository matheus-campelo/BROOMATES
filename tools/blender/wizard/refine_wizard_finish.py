#!/usr/bin/env python3
"""Refino do mago BROOMMATES (char_wizard.glb) — Blender headless, reproduzivel.

Uso (da raiz do repo):
  blender -b --python tools/blender/wizard/refine_wizard_finish.py -- \
      [entrada.glb] [saida.glb]
Padrao: entrada assets/models/char_wizard.glb (pre-refino, main 3f89a8d),
saida tools/blender/wizard/char_wizard_refined.glb (intermediario, nao
commitar; o destino final e assets/models/char_wizard.glb).
NAO confundir com refine_wizard.py vizinho: aquele gera o mago a partir do
modelo base/backup; este e o passe de acabamento sobre o GLB da main.
Passe unico: a guarda de entrada aborta se o GLB ja estiver refinado
(7 meshes) — nao reaplicar sobre a propria saida.

REBASE 26/12 sobre a main 3f89a8d (GLB 1.726.140 B, 18.030 tris, 17 surfaces,
3 materiais). O que a main ja absorveu do refino original: atlas rough 0,80 e
split do metal (mat_wizard_atlas_metal rough 0,35/metal 0,80 em fivelas/
estrela) + aparada de ~1 cm na casca traseira da barba + fivela nova no
belt_bag (+160 tris). O que este rebase ainda faz: metal p/ rough 0,70
(faixa CONTRACTS), glossy restante (olhos/frasco, rough 0,18) fosco, e os
itens geometricos 1-5.
CONTRATO NOVO da main (wizard_visual.gd): INSIDE = ["belly", "eyes",
"nose_mouth"] recebe cast_shadow OFF via get_node(nome) — fundir essas tres
em "robe" QUEBRA o visual. Fusao parcial: arms+belt_bag+hands+head+legs em
"robe"; belly/eyes/nose_mouth/boots/hat/beard separados. 17 -> 10 surfaces,
12 -> 7 meshes, zero mudanca de codigo (drop-in).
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
  4. Olhos embutidos: globo/iris/pupila/brilho recuam e achatam em Y;
     X/Z intocados (estrabismo preservado), pupila +12%.
  5. Aba do chapeu: ondulacao suave + bevel ponderado na borda.
     Estrela/cordao intocados.
  6. Materiais: atlas fosco rough 0,80 metal 0 (ja assim na main);
     mat_wizard_atlas_metal (0,35/0,80) vira mat_wizard_metal rough 0,70
     (piso da faixa CONTRACTS) metal 0,85 SO p/ fivelas/estrela; glossy
     restante (olhos/frasco, 0,18) extinto, vira fosco. 3 -> 2 materiais.
  7. Fusao PARCIAL de surfaces: arms+belt_bag+hands+head+legs fundem em
     "robe" (superficie 0 = atlas, 1 = metal); belly/eyes/nose_mouth ficam
     separados pelo contrato INSIDE, boots/hat/beard pelos contratos de
     teste/destaque. 17 surfaces -> 10, 12 -> 7 meshes.
"""
import bpy
import bmesh
import collections
import math
import os
import sys
from mathutils import Vector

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
        "propria saida refinada (7 meshes)")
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
robe_pre.data.update()
clear_custom_normals(robe_pre)

# ------------------------------------------------- 4. olhos embutidos (estrabismo fica)
eyes = meshes['eyes']
for pis, verts in welded_components(eyes):
    pts = [eyes.data.vertices[i].co for i in verts]
    cx = sum(p.x for p in pts) / len(pts)
    cy = sum(p.y for p in pts) / len(pts)
    cz = sum(p.z for p in pts) / len(pts)
    us = [uv_centroid(eyes, eyes.data.polygons[pi]) for pi in pis]
    au = sum(u for u, _ in us) / len(us)
    av = sum(v for _, v in us) / len(us)
    is_brow = av > 0.25 and au > 0.25 and cz > 1.20       # sobrancelha creme
    is_skin_lid = av > 0.25 and au < 0.25                 # palpebra pele
    if is_brow or is_skin_lid:
        continue
    # globo/iris/pupila/brilho: recua e achata em Y, X/Z intactos
    is_pupil = au > 0.125 and av < 0.125                  # celula preta
    for i in verts:
        co = eyes.data.vertices[i].co
        co.y = cy + (co.y - cy) * 0.82 - 0.020
        if is_pupil:
            co.x = cx + (co.x - cx) * 1.12
            co.z = cz + (co.z - cz) * 1.12
eyes.data.update()
clear_custom_normals(eyes)

# ------------------------------------------------- 5. aba do chapeu: onda + bevel
hat = meshes['hat']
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
join_names = ['arms', 'belt_bag', 'hands', 'head', 'legs']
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
assert {'hat', 'beard', 'boots', 'robe', 'belly', 'eyes',
        'nose_mouth'} <= set(final), "nome de contrato sumiu"
assert bbox[2][0] > -0.01, "pivo saiu da base"

os.makedirs(os.path.dirname(DST), exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(
    filepath=DST, export_format='GLB', use_selection=True,
    export_yup=True, export_apply=False, export_animations=False,
    export_skins=True, export_materials='EXPORT',
    export_image_format='AUTO', export_texcoords=True, export_normals=True)
print("EXPORTADO", DST, os.path.getsize(DST), "bytes")
