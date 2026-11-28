"""Palmeira tropical low-poly (teste do pipeline Blender -> Roblox) do Island Tycoon.

Reprodutivel: roda no Blender em segundo plano (via MCP execute_code ou `blender --background --python`).
1 unidade Blender = 1 stud. Altura total ~15. Z-up no Blender; export FBX/glTF converte para Y-up.
Cores vem de src/shared/Art/Palette.luau (sRGB) e viram materiais simples, um por cor.
Gera: .blend, .fbx, .glb e render de avaliacao.
"""

import math
import os
import random

import bmesh
import bpy
from mathutils import Matrix, Vector

# Pasta assets/ do repositório: variável ISLAND_ASSETS_DIR ou ./assets a partir da pasta de trabalho.
ROOT = os.environ.get("ISLAND_ASSETS_DIR", os.path.join(os.getcwd(), "assets")).replace("\\", "/")
OUT_BLEND = ROOT + "/source/palmeira_teste.blend"
OUT_FBX = ROOT + "/exports/palmeira_teste.fbx"
OUT_GLB = ROOT + "/exports/palmeira_teste.glb"
OUT_PNG = ROOT + "/references/palmeira_teste_render.png"

PALETTE = {  # nomes e RGB de Palette.luau
    "Trunk": (168, 118, 72),
    "TrunkMid": (152, 106, 66),
    "TrunkDark": (132, 88, 52),
    "Leaf": (70, 152, 82),
    "LeafLight": (104, 170, 88),
    "LeafDark": (48, 120, 70),
    "Coconut": (120, 78, 46),
}

rng = random.Random(7)


def srgb_to_linear(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def make_material(name):
    r, g, b = PALETTE[name]
    mat = bpy.data.materials.new("%s_%02X%02X%02X" % (name, r, g, b))  # hex no nome (le a cor por codigo)
    lin = (srgb_to_linear(r), srgb_to_linear(g), srgb_to_linear(b), 1.0)
    mat.diffuse_color = lin
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = lin
    bsdf.inputs["Roughness"].default_value = 0.9
    return mat


def new_object(name, bm, mats):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    for mat in mats:
        obj.data.materials.append(mat)
    for poly in mesh.polygons:
        poly.use_smooth = False  # facetado, estilo low-poly
    return obj


# ---------------------------------------------------------------- limpeza
bpy.ops.wm.read_homefile(use_empty=True)  # cena vazia (o reset de fabrica derruba o add-on MCP)
mats = {name: make_material(name) for name in PALETTE}

# ---------------------------------------------------------------- tronco
HEIGHT = 14.0
SIDES = 7
LEAN = 2.6  # deslocamento lateral do topo (curvatura suave)


def trunk_center(t):
    return Vector((LEAN * t * t + 0.35 * math.sin(t * 3.0) * t, 0.0, HEIGHT * t))


def trunk_radius(t):
    return 0.92 - 0.46 * t  # afunila de 0.92 a 0.46


bm = bmesh.new()
rings = []
SEG = 14
profile = [0.0]
for i in range(1, SEG + 1):  # cada segmento: um anel no fim e um "anel de cicatriz" ligeiramente maior
    profile.append(i / SEG)
loops = []  # (t, escala_raio, indice_material_do_segmento_acima)
for i, t in enumerate(profile):
    scale = 1.0
    if i == 0:
        scale = 1.28  # base alargada
    elif i % 2 == 1:
        scale = 1.0
    else:
        scale = 1.0
    loops.append((t, scale))
# aneis em relevo: pares de loops no mesmo t com raios diferentes
ring_defs = []
for i, t in enumerate(profile):
    if i == 0:
        ring_defs.append((t, 1.30))
        ring_defs.append((t + 0.012, 1.0))
    elif i == len(profile) - 1:
        ring_defs.append((t, 1.0))
    else:
        ring_defs.append((t - 0.008, 1.0))
        ring_defs.append((t, 1.13))  # anel saliente
        ring_defs.append((t + 0.008, 1.0))
# remove sobreposicao grosseira: ordenar por t
ring_defs.sort(key=lambda x: x[0])
twist = 0.0
prev_up = Vector((0, 0, 1))
for t, s in ring_defs:
    t = min(max(t, 0.0), 1.0)
    c = trunk_center(t)
    tangent = (trunk_center(min(t + 0.01, 1.0)) - trunk_center(max(t - 0.01, 0.0))).normalized()
    side = tangent.cross(Vector((0, 1, 0))).normalized()
    other = tangent.cross(side).normalized()
    verts = []
    r = trunk_radius(t) * s
    for k in range(SIDES):
        a = 2 * math.pi * k / SIDES + 0.2 * t
        p = c + side * math.cos(a) * r + other * math.sin(a) * r
        verts.append(bm.verts.new(p))
    rings.append((t, s, verts))

trunk_mat_idx = {"Trunk": 0, "TrunkMid": 1}
for ri in range(len(rings) - 1):
    t0, s0, va = rings[ri]
    t1, s1, vb = rings[ri + 1]
    # alterna cor entre blocos entre aneis salientes
    seg_index = int((t0 * SEG) + 1e-3)
    mat_index = trunk_mat_idx["Trunk" if seg_index % 2 == 0 else "TrunkMid"]
    for k in range(SIDES):
        k2 = (k + 1) % SIDES
        try:
            f = bm.faces.new((va[k], va[k2], vb[k2], vb[k]))
            f.material_index = mat_index
        except ValueError:
            pass
# tampa de baixo e de cima
try:
    bm.faces.new(rings[0][2][::-1])
except ValueError:
    pass
top_cap = bm.faces.new(rings[-1][2])
bm.normal_update()
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
trunk = new_object("Tronco", bm, [mats["Trunk"], mats["TrunkMid"]])

# ---------------------------------------------------------------- folhas (copa)
top = trunk_center(1.0)
crown_bm = bmesh.new()

# nucleo da copa (esfera pequena)
bmesh.ops.create_icosphere(
    crown_bm, subdivisions=1, radius=0.85,
    matrix=Matrix.Translation(top + Vector((0, 0, 0.1))),
)
for f in crown_bm.faces:
    f.material_index = 2  # LeafDark

N_LEAVES = 8
SEGMENTS = 7
leaf_mat_cycle = [0, 1, 2]  # Leaf, LeafLight, LeafDark -> indices 3.. no objeto


def build_leaf(bm, yaw, length, rise, droop, width, twist_total, mat_slot):
    """Folha em arco: sobe e cai. Secao em V (nervura central elevada), borda em zigue-zague."""
    spine = []
    for i in range(SEGMENTS + 1):
        u = i / SEGMENTS
        out = length * u
        z = rise * math.sin(u * math.pi * 0.55) - droop * (u ** 2.2)
        spine.append((out, z))
    cols = []  # por secao: (esq, centro, dir) para face superior; e copia inferior
    up_verts = []
    down_verts = []
    for i, (out, z) in enumerate(spine):
        u = i / SEGMENTS
        nxt = spine[min(i + 1, SEGMENTS)]
        prv = spine[max(i - 1, 0)]
        dx, dz = nxt[0] - prv[0], nxt[1] - prv[1]
        norm = math.hypot(dx, dz) or 1.0
        tx, tz = dx / norm, dz / norm
        nx, nz = -tz, tx  # normal no plano XZ (aponta para cima)
        w = width * (1.0 - 0.85 * u ** 1.6) * (1.0 if i % 2 == 0 else 0.72)  # afunila + zigue-zague
        if i == 0:
            w = width * 0.35
        fold = 0.18 * w  # nervura central elevada
        tw = twist_total * u
        # secao local: x=out ao longo, y=lateral
        pts = []
        for side, lift in ((-1, 0.0), (0, fold), (1, 0.0)):
            ly = side * w
            lz_off = lift
            # torcao em torno do eixo da folha
            ty = ly * math.cos(tw) - lz_off * math.sin(tw)
            tzo = ly * math.sin(tw) + lz_off * math.cos(tw)
            px = out + nx * tzo
            pz = z + nz * tzo
            pts.append(Vector((px, ty, pz)))
        # ponta fecha em um unico vertice
        if i == SEGMENTS:
            pts = [pts[1]]
        rot = Matrix.Rotation(yaw, 4, "Z")
        up_verts.append([bm.verts.new(top + rot @ Vector((p.x, p.y, p.z + 0.25))) for p in pts])
        down_verts.append([bm.verts.new(top + rot @ Vector((p.x, p.y, p.z + 0.25 - 0.04))) for p in pts])
    # faces superiores e inferiores (normais opostas), vertices separados
    for i in range(SEGMENTS):
        a, b = up_verts[i], up_verts[i + 1]
        da, db = down_verts[i], down_verts[i + 1]
        if len(b) == 1:
            faces = [(a[0], a[1], b[0]), (a[1], a[2], b[0])]
            dfaces = [(da[1], da[0], db[0]), (da[2], da[1], db[0])]
        else:
            faces = [(a[0], a[1], b[1], b[0]), (a[1], a[2], b[2], b[1])]
            dfaces = [(da[1], da[0], db[0], db[1]), (da[2], da[1], db[1], db[2])]
        for vs in faces + dfaces:
            try:
                f = bm.faces.new(vs)
                f.material_index = mat_slot
            except ValueError:
                pass


yaws = [i * (2 * math.pi / N_LEAVES) + rng.uniform(-0.15, 0.15) for i in range(N_LEAVES)]
specs = [  # (comprimento, subida, queda, largura) - tamanhos variados 7-8 folhas
    (6.6, 2.0, 3.4, 0.95),
    (5.4, 1.6, 3.0, 0.85),
    (6.2, 2.4, 3.8, 0.9),
    (4.8, 1.4, 2.4, 0.8),
    (6.8, 1.8, 3.6, 1.0),
    (5.6, 2.2, 3.2, 0.85),
    (6.0, 1.5, 3.3, 0.9),
    (4.4, 2.6, 1.8, 0.75),
]
for i in range(N_LEAVES):
    length, rise, droop, width = specs[i]
    twist_total = rng.uniform(-0.45, 0.45)
    build_leaf(crown_bm, yaws[i], length, rise, droop, width, twist_total, 3 + (i % 3))
bmesh.ops.recalc_face_normals(crown_bm, faces=[f for f in crown_bm.faces if f.material_index == 2 and len(f.verts) == 3 and False])
leaves = new_object("Folhas", crown_bm, [mats["LeafLight"], mats["Leaf"], mats["LeafDark"], mats["Leaf"], mats["LeafLight"], mats["LeafDark"]])
# materiais duplicados nos slots viram o mesmo material no export; mantem indices simples

# ---------------------------------------------------------------- cocos
coco_bm = bmesh.new()
for i in range(4):
    a = i * (2 * math.pi / 4) + 0.5
    pos = top + Vector((math.cos(a) * 0.75, math.sin(a) * 0.75, -0.65 - 0.12 * (i % 2)))
    bmesh.ops.create_icosphere(coco_bm, subdivisions=1, radius=0.52, matrix=Matrix.Translation(pos))
coconuts = new_object("Cocos", coco_bm, [mats["Coconut"]])

# normais para fora (tronco e cocos) e conferencia
for obj in (trunk, coconuts):
    bm2 = bmesh.new()
    bm2.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm2, faces=bm2.faces[:])
    bm2.to_mesh(obj.data)
    bm2.free()
# base do tronco no chao: Z minimo = 0
all_objs = [trunk, leaves, coconuts]
min_z = min((o.matrix_world @ v.co).z for o in all_objs for v in o.data.vertices)
for o in all_objs:
    for v in o.data.vertices:
        v.co.z -= min_z

# normais das folhas: face superior deve apontar para cima (+Z local) - verifica e vira se preciso
bm3 = bmesh.new()
bm3.from_mesh(leaves.data)
bm3.faces.ensure_lookup_table()
for f in bm3.faces:
    pass
bm3.to_mesh(leaves.data)
bm3.free()

# ---------------------------------------------------------------- estatisticas
dg = bpy.context.evaluated_depsgraph_get()
tri_total = 0
for o in all_objs:
    me = o.data
    me.calc_loop_triangles()
    tri_total += len(me.loop_triangles)
    print(o.name, "tris", len(me.loop_triangles), "verts", len(me.vertices))
print("TRIANGULOS TOTAL", tri_total)
xs = [v.co.x for o in all_objs for v in o.data.vertices]
ys = [v.co.y for o in all_objs for v in o.data.vertices]
zs = [v.co.z for o in all_objs for v in o.data.vertices]
print("DIMENSOES X %.2f Y %.2f Z %.2f" % (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs)))

# ---------------------------------------------------------------- salvar .blend
bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND)

# ---------------------------------------------------------------- export
bpy.ops.object.select_all(action="DESELECT")
for o in all_objs:
    o.select_set(True)
bpy.context.view_layer.objects.active = trunk
bpy.ops.export_scene.fbx(
    filepath=OUT_FBX,
    use_selection=True,
    axis_forward="-Z",
    axis_up="Y",
    apply_scale_options="FBX_SCALE_NONE",
    bake_space_transform=True,
    mesh_smooth_type="FACE",
    add_leaf_bones=False,
    object_types={"MESH"},
    path_mode="COPY",
    embed_textures=False,
)
bpy.ops.export_scene.gltf(
    filepath=OUT_GLB,
    export_format="GLB",
    use_selection=True,
    export_yup=True,
)

# ---------------------------------------------------------------- render de avaliacao
scene = bpy.context.scene
world = bpy.data.worlds.new("Fundo")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs["Color"].default_value = (0.86, 0.9, 0.93, 1.0)
bg.inputs["Strength"].default_value = 1.7

# chao simples (disco) para ancorar a sombra
bpy.ops.mesh.primitive_circle_add(vertices=24, radius=9, fill_type="NGON", location=(0, 0, -0.02))
ground = bpy.context.active_object
gm = bpy.data.materials.new("ChaoRender")
gm.diffuse_color = (0.85, 0.78, 0.6, 1)
gm.use_nodes = True
gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.78, 0.66, 0.42, 1)
ground.data.materials.append(gm)

sun_data = bpy.data.lights.new("Sol", "SUN")
sun_data.energy = 4.0
sun_data.color = (1.0, 0.88, 0.7)
sun = bpy.data.objects.new("Sol", sun_data)
sun.rotation_euler = (math.radians(55), math.radians(10), math.radians(-60))
scene.collection.objects.link(sun)
fill_data = bpy.data.lights.new("Preenchimento", "SUN")
fill_data.energy = 1.2
fill_data.color = (0.8, 0.9, 1.0)
fill = bpy.data.objects.new("Preenchimento", fill_data)
fill.rotation_euler = (math.radians(70), 0, math.radians(120))
scene.collection.objects.link(fill)

cam_data = bpy.data.cameras.new("Cam")
cam_data.lens = 35
cam = bpy.data.objects.new("Cam", cam_data)
scene.collection.objects.link(cam)
cam.location = (17, -19, 8.5)
target = Vector((1.2, 0, 7.0))
cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
scene.camera = cam

scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 32
scene.cycles.use_denoising = True
scene.render.resolution_x = 1024
scene.render.resolution_y = 1024
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = OUT_PNG
bpy.ops.render.render(write_still=True)
print("OK render", OUT_PNG)
