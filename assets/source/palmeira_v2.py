"""Palmeira tropical low-poly V2 (redesenho) do Island Tycoon.

Reprodutivel: roda no Blender em segundo plano (MCP execute_code ou `blender --background --python`).
1 unidade Blender = 1 stud, base em Z=0, altura ~16-17. Z-up no Blender; FBX/glTF convertem para Y-up.
Malhas separadas: Tronco, Folhas, Cocos. Um material por cor, hex no nome.
Cores base de src/shared/Art/Palette.luau (sRGB); variacoes novas marcadas com (*).
Gera .blend, .fbx e .glb. Renders: palmeira_v2_render.py.
"""

import math
import os
import random

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = os.environ.get("ISLAND_ASSETS_DIR", os.path.join(os.getcwd(), "assets")).replace("\\", "/")
OUT_BLEND = ROOT + "/source/palmeira_v2.blend"
OUT_FBX = ROOT + "/exports/palmeira_v2.fbx"
OUT_GLB = ROOT + "/exports/palmeira_v2.glb"

PALETTE = {
    "Trunk": (168, 118, 72),
    "TrunkDark": (132, 88, 52),
    "LeafDark": (48, 120, 70),
    "Leaf": (70, 152, 82),
    "LeafLight": (104, 170, 88),
    "LeafTip": (148, 198, 98),  # (*) ponta/topo
    "LeafRib": (182, 216, 130),  # (*) nervura
    "Coconut": (120, 78, 46),
    "CoconutDark": (86, 54, 34),  # (*)
}

rng = random.Random(21)


def srgb_to_linear(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def make_material(name):
    r, g, b = PALETTE[name]
    mat = bpy.data.materials.new("%s_%02X%02X%02X" % (name, r, g, b))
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
        poly.use_smooth = False
    return obj


bpy.ops.wm.read_homefile(use_empty=True)
mats = {name: make_material(name) for name in PALETTE}

# ---------------------------------------------------------------- tronco
HEIGHT = 13.0
SIDES = 8


def trunk_center(t):
    x = 1.9 * t * t + 0.85 * math.sin(2 * math.pi * t) * math.sin(math.pi * t)  # curva em S suave
    y = 0.55 * math.sin(math.pi * t * 1.2) * t
    return Vector((x, y, HEIGHT * t))


def trunk_radius(t):
    return 0.56 + 0.44 * (1 - t) + 0.55 * math.exp(-t * 13.0)  # afunila + base alargada


# aneis: espacamento e espessura variados
rings = []
t = 0.085
while t < 0.95:
    rings.append({
        "t": t,
        "w": rng.uniform(0.007, 0.018),
        "bump": rng.uniform(1.13, 1.24),
        "tilt": rng.uniform(0.05, 0.14),
        "phase": rng.uniform(0, 6.28),
        "rot": rng.uniform(-0.12, 0.12),
    })
    t += rng.uniform(0.04, 0.095)

loops = []  # (t, escala, tilt, phase, rot)
for bt in (0.0, 0.014, 0.034, 0.06):
    loops.append((bt, 1.0, 0.0, 0.0, 0.0))
for rg in rings:
    loops.append((rg["t"] - rg["w"], 1.0, rg["tilt"] * 0.5, rg["phase"], rg["rot"]))
    loops.append((rg["t"], rg["bump"], rg["tilt"], rg["phase"], rg["rot"]))
    loops.append((rg["t"] + rg["w"], 1.0, rg["tilt"] * 0.5, rg["phase"], rg["rot"]))
loops.append((1.0, 1.0, 0.0, 0.0, 0.0))
loops.sort(key=lambda x: x[0])

bm = bmesh.new()
ring_verts = []
for (t, s, tilt, phase, rot) in loops:
    c = trunk_center(t)
    tangent = (trunk_center(min(t + 0.01, 1.0)) - trunk_center(max(t - 0.01, 0.0))).normalized()
    side = tangent.cross(Vector((0, 1, 0))).normalized()
    other = tangent.cross(side).normalized()
    verts = []
    for k in range(SIDES):
        a = 2 * math.pi * k / SIDES + 0.25 * t + rot
        r = trunk_radius(t) * s
        r *= 1.0 + 0.55 * math.exp(-t * 22.0) * (0.5 + 0.5 * math.cos(3 * a + 0.7))  # raizes
        p = c + side * math.cos(a) * r + other * math.sin(a) * r
        p += tangent * tilt * r * math.cos(a - phase)  # anel levemente inclinado
        verts.append(bm.verts.new(p))
    ring_verts.append((t, verts))

ring_ts = [rg["t"] for rg in rings]
for i in range(len(ring_verts) - 1):
    t0, va = ring_verts[i]
    t1, vb = ring_verts[i + 1]
    band = sum(1 for rt in ring_ts if rt <= (t0 + t1) / 2)
    for k in range(SIDES):
        k2 = (k + 1) % SIDES
        f = bm.faces.new((va[k], va[k2], vb[k2], vb[k]))
        f.material_index = band % 2
bm.faces.new(ring_verts[0][1][::-1])
bm.faces.new(ring_verts[-1][1])
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
trunk = new_object("Tronco", bm, [mats["Trunk"], mats["TrunkDark"]])

# ---------------------------------------------------------------- folhas
top = trunk_center(1.0)
crown_bm = bmesh.new()
# coroa: miolo baixo e orgânico (base das folhas)
bmesh.ops.create_icosphere(
    crown_bm, subdivisions=1, radius=0.8,
    matrix=Matrix.Translation(top + Vector((0.05, 0, 0.3))) @ Matrix.Diagonal((1.0, 1.0, 0.65, 1.0)),
)
for f in crown_bm.faces:
    f.material_index = 0  # LeafDark

# indices: 0 Dark, 1 Leaf, 2 Light, 3 Tip, 4 Rib
NSEC = 9
THICK = 0.08


def build_leaf(bm, yaw, length, hscale, rise, droop, width, twist, bend, layer):
    secs = []
    for i in range(NSEC + 1):
        u = i / NSEC
        out = 0.45 + length * hscale * u
        z = rise * math.sin(u * math.pi * 0.6) - droop * u ** 2.0
        secs.append((out, bend * u * u, z))
    up_v, dn_v = [], []
    rot = Matrix.Rotation(yaw, 4, "Z")
    base = top + Vector((0.0, 0.0, 0.3))
    for i, (out, y, z) in enumerate(secs):
        u = i / NSEC
        nxt, prv = secs[min(i + 1, NSEC)], secs[max(i - 1, 0)]
        tx, tz = nxt[0] - prv[0], nxt[2] - prv[2]
        n = math.hypot(tx, tz) or 1.0
        tx, tz = tx / n, tz / n
        nrm = Vector((-tz, 0.0, tx))
        tw = twist * u
        lat = Vector((0, 1, 0)) * math.cos(tw) + nrm * math.sin(tw)
        upv = nrm * math.cos(tw) - Vector((0, 1, 0)) * math.sin(tw)
        c = Vector((out, y, z))
        if i == NSEC:
            pts = [c]
        else:
            w = width * (0.22 + 0.78 * math.sin(math.pi * u ** 0.75) ** 0.9)
            tooth_l = 1.0 if i % 2 == 0 else 0.58  # recortes alternados
            tooth_r = 0.58 if i % 2 == 0 else 1.0
            if i == 0:
                tooth_l = tooth_r = 1.0
            wl, wr = w * tooth_l, w * tooth_r
            rw = 0.07 + 0.07 * (1 - u)
            pts = [
                c + lat * (-wl) + upv * (0.30 * wl),
                c + lat * (-rw),
                c + lat * rw,
                c + lat * wr + upv * (0.30 * wr),
            ]  # secao em V: nervura no fundo, bordas erguidas
        up_v.append([bm.verts.new(base + rot @ p) for p in pts])
        dn_v.append([bm.verts.new(base + rot @ (p - upv * THICK)) for p in pts])
    for i in range(NSEC):
        a, b = up_v[i], up_v[i + 1]
        da, db = dn_v[i], dn_v[i + 1]
        u = (i + 0.5) / NSEC
        blade = layer + (1 if u > 0.4 else 0)
        if len(b) == 1:
            specs = [((a[0], b[0], a[1]), blade), ((a[1], b[0], a[2]), 4), ((a[2], b[0], a[3]), blade)]
            # triangulos: borda esq, nervura, borda dir (normal para cima)
            specs = [((a[0], b[0], a[1]), blade), ((a[1], b[0], a[2]), 4), ((a[2], b[0], a[3]), blade)]
            dspecs = [((da[1], db[0], da[0]), blade), ((da[2], db[0], da[1]), 4), ((da[3], db[0], da[2]), blade)]
        else:
            specs = [
                ((a[0], b[0], b[1], a[1]), blade),
                ((a[1], b[1], b[2], a[2]), 4),
                ((a[2], b[2], b[3], a[3]), blade),
            ]
            dspecs = [
                ((da[1], db[1], db[0], da[0]), blade),
                ((da[2], db[2], db[1], da[1]), 4),
                ((da[3], db[3], db[2], da[2]), blade),
            ]
        for vs, m in specs + dspecs:
            try:
                f = bm.faces.new(vs)
                f.material_index = m
            except ValueError:
                pass


leaf_specs = []
# camada inferior: longa e caida
for k in range(4):
    leaf_specs.append(dict(yaw=k * 1.5708 + rng.uniform(-0.25, 0.25), length=rng.uniform(8.0, 9.0), hscale=1.0,
                           rise=rng.uniform(2.6, 3.4), droop=rng.uniform(4.4, 5.2), width=1.7,
                           twist=rng.uniform(-0.4, 0.4), bend=rng.uniform(-1.0, 1.0), layer=0))
# camada media
for k in range(5):
    leaf_specs.append(dict(yaw=0.63 + k * 1.2566 + rng.uniform(-0.2, 0.2), length=rng.uniform(6.4, 7.2), hscale=1.0,
                           rise=rng.uniform(2.8, 3.5), droop=rng.uniform(2.4, 3.2), width=1.55,
                           twist=rng.uniform(-0.45, 0.45), bend=rng.uniform(-0.9, 0.9), layer=1))
# camada superior: curta e erguida
for k in range(4):
    leaf_specs.append(dict(yaw=0.78 + k * 1.5708 + rng.uniform(-0.3, 0.3), length=rng.uniform(4.4, 5.0), hscale=0.68,
                           rise=rng.uniform(3.4, 4.0), droop=rng.uniform(0.6, 1.2), width=1.3,
                           twist=rng.uniform(-0.5, 0.5), bend=rng.uniform(-0.5, 0.5), layer=2))
for sp in leaf_specs:
    build_leaf(crown_bm, **sp)
leaves = new_object("Folhas", crown_bm, [mats["LeafDark"], mats["Leaf"], mats["LeafLight"], mats["LeafTip"], mats["LeafRib"]])

# ---------------------------------------------------------------- cocos
coco_bm = bmesh.new()
for ang, dz, rad, mi in ((0.3, -0.75, 0.52, 1), (1.6, -1.35, 0.5, 1), (2.9, -0.8, 0.54, 0), (4.5, -1.4, 0.49, 1)):
    pos = top + Vector((math.cos(ang) * 1.25 + 0.1, math.sin(ang) * 1.25, dz))
    m = Matrix.Translation(pos) @ Matrix.Rotation(rng.uniform(-0.4, 0.4), 4, "X") @ Matrix.Diagonal((rad, rad, rad * 1.22, 1.0))
    ret = bmesh.ops.create_icosphere(coco_bm, subdivisions=2, radius=1.0, matrix=m)
    for f in {f for v in ret["verts"] for f in v.link_faces}:
        f.material_index = mi
coconuts = new_object("Cocos", coco_bm, [mats["CoconutDark"], mats["Coconut"]])

for obj in (trunk, coconuts):
    b2 = bmesh.new()
    b2.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(b2, faces=b2.faces[:])
    b2.to_mesh(obj.data)
    b2.free()

all_objs = [trunk, leaves, coconuts]
min_z = min(v.co.z for o in all_objs for v in o.data.vertices)
for o in all_objs:
    for v in o.data.vertices:
        v.co.z -= min_z

# ---------------------------------------------------------------- estatisticas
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
up = [f for f in leaves.data.polygons if f.normal.z > 0.2]
print("folhas: faces com normal para cima", len(up), "de", len(leaves.data.polygons))

# ---------------------------------------------------------------- salvar e exportar
bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND)
bpy.ops.object.select_all(action="DESELECT")
for o in all_objs:
    o.select_set(True)
bpy.context.view_layer.objects.active = trunk
bpy.ops.export_scene.fbx(
    filepath=OUT_FBX, use_selection=True, axis_forward="-Z", axis_up="Y",
    apply_scale_options="FBX_SCALE_NONE", bake_space_transform=True, mesh_smooth_type="FACE",
    add_leaf_bones=False, object_types={"MESH"}, path_mode="COPY", embed_textures=False,
)
bpy.ops.export_scene.gltf(filepath=OUT_GLB, export_format="GLB", use_selection=True, export_yup=True)
print("OK exportado")
