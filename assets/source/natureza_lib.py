"""Biblioteca de geometria compartilhada da natureza do Island Tycoon (Blender, bmesh).

Reaproveita as funcoes da palmeira V2 (folha com nervura em V, tronco com aneis variados, cocos).
1 unidade Blender = 1 stud, Z-up, base em Z=0. Cada parte exportada tem UMA cor (papel de cor da Palette):
objetos nomeados <Parte>_<PapelDeCor>. Sem caminho de usuario: ISLAND_ASSETS_DIR ou cwd/assets.

Convencao de exportacao FBX (escala 1): cena com unit_settings.scale_length = 0.01 (1 unidade = 1 cm no FBX)
+ apply_unit_scale=True + FBX_SCALE_NONE -> vertices gravados crus (1 stud = 1 unidade), sem escala de objeto.
"""

import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = os.environ.get("ISLAND_ASSETS_DIR", os.path.join(os.getcwd(), "assets")).replace("\\", "/")

# Papeis de cor (sRGB 0-255). (*) = tom novo, ainda fora de src/shared/Art/Palette.luau.
PALETTE = {
    "Trunk": (168, 118, 72),
    "TrunkDark": (132, 88, 52),
    "LeafDark": (48, 120, 70),
    "Leaf": (70, 152, 82),
    "LeafLight": (104, 170, 88),
    "LeafTip": (148, 198, 98),  # (*)
    "LeafRib": (182, 216, 130),  # (*)
    "Coconut": (120, 78, 46),
    "CoconutDark": (86, 54, 34),  # (*)
    "Bush": (70, 146, 84),
    "Moss": (110, 152, 76),
    "Fern": (92, 170, 88),
    "FernDark": (52, 128, 74),
    "RockLight": (176, 178, 184),
    "Rock": (150, 154, 162),
    "RockDark": (118, 124, 136),
    "RuinStone": (184, 178, 158),
    "RuinStoneDark": (140, 134, 118),
    "StoneEdge": (172, 164, 150),
    "OreRock": (134, 128, 150),
    "OreRockLight": (172, 166, 190),
    "OreRockDark": (98, 94, 114),
    "CopperRock": (128, 104, 96),
    "CopperRockLight": (166, 138, 124),
    "CopperRockDark": (92, 74, 70),
    "CopperVein": (240, 138, 72),
    "Patina": (90, 188, 158),
    "FlowerPink": (255, 120, 170),
    "FlowerYellow": (255, 214, 80),
    "FlowerWhite": (255, 250, 240),
    "Gold": (246, 196, 64),
    "FlowerFlame": (232, 84, 48),  # (*) vermelho-alaranjado
    "FlowerOrange": (248, 150, 56),  # (*)
    "FlowerViolet": (170, 120, 220),  # (*)
    "CrystalWhite": (226, 234, 248),  # (*)
    "CrystalBlue": (160, 196, 236),  # (*)
}
NEW_TONES = ["LeafTip", "LeafRib", "CoconutDark", "FlowerFlame", "FlowerOrange", "FlowerViolet", "CrystalWhite", "CrystalBlue"]


def hexof(role):
    r, g, b = PALETTE[role]
    return "#%02X%02X%02X" % (r, g, b)


def srgb_to_linear(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def get_material(role):
    name = "%s_%s" % (role, hexof(role)[1:])
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    r, g, b = PALETTE[role]
    mat = bpy.data.materials.new(name)
    lin = (srgb_to_linear(r), srgb_to_linear(g), srgb_to_linear(b), 1.0)
    mat.diffuse_color = lin
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = lin
    bsdf.inputs["Roughness"].default_value = 0.9
    return mat


def reset_scene():
    bpy.ops.wm.read_homefile(use_empty=True)
    bpy.context.scene.unit_settings.scale_length = 0.01  # 1 unidade = 1 stud (FBX entra com fator 1)


# ------------------------------------------------------------------ Asset
class Asset:
    """Acumula poligonos por (grupo, papel de cor); build() cria um objeto por par."""

    def __init__(self, name):
        self.name = name
        self.bms = {}

    def bm(self, group, role):
        key = (group, role)
        if key not in self.bms:
            self.bms[key] = bmesh.new()
        return self.bms[key]

    def poly(self, group, role, pts, outward=None):
        pts = [Vector(p) for p in pts]
        if outward is not None and len(pts) >= 3:
            n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
            if n.dot(outward) < 0:
                pts = pts[::-1]
        bm = self.bm(group, role)
        try:
            bm.faces.new([bm.verts.new(p) for p in pts])
        except ValueError:
            pass

    def build(self, center_xy=False):
        for bm in self.bms.values():
            loose = [v for v in bm.verts if not v.link_faces]
            if loose:
                bmesh.ops.delete(bm, geom=loose, context="VERTS")
        pts = [v.co for bm in self.bms.values() for v in bm.verts]
        minz = min(p.z for p in pts)
        cx = (max(p.x for p in pts) + min(p.x for p in pts)) / 2 if center_xy else 0.0
        cy = (max(p.y for p in pts) + min(p.y for p in pts)) / 2 if center_xy else 0.0
        shift = Vector((-cx, -cy, -minz))
        objs, parts = [], []
        for (group, role), bm in self.bms.items():
            bmesh.ops.translate(bm, vec=shift, verts=bm.verts)
            oname = "%s_%s" % (group, role)
            mesh = bpy.data.meshes.new("%s.%s" % (self.name, oname))
            bm.to_mesh(mesh)
            bm.free()
            obj = bpy.data.objects.new(oname, mesh)
            bpy.context.scene.collection.objects.link(obj)
            obj.data.materials.append(get_material(role))
            for poly in mesh.polygons:
                poly.use_smooth = False
            mesh.calc_loop_triangles()
            tris = len(mesh.loop_triangles)
            objs.append(obj)
            parts.append({"object": oname, "group": group, "colorRole": role, "hex": hexof(role), "triangles": tris})
        self.bms = {}
        xs = [v.co.x for o in objs for v in o.data.vertices]
        ys = [v.co.y for o in objs for v in o.data.vertices]
        zs = [v.co.z for o in objs for v in o.data.vertices]
        self.objs, self.parts = objs, parts
        self.size = (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs))
        self.bounds = (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))
        self.tris = sum(p["triangles"] for p in parts)
        return objs


# ------------------------------------------------------------------ primitivas
def frame(axis):
    w = Vector(axis).normalized()
    a = Vector((0, 0, 1)) if abs(w.z) < 0.9 else Vector((1, 0, 0))
    u = w.cross(a).normalized()
    v = w.cross(u).normalized()
    return u, v, w


def foliage_roles(dark, mid, light, tip, rng, noise=0.18):
    def fn(nz, cz, n=None):
        s = nz + rng.uniform(-noise, noise)
        if s < -0.1:
            return dark
        if s < 0.35:
            return mid
        if s < 0.75:
            return light
        return tip

    return fn


def blob(asset, group, role_fn, center=(0, 0, 0), radii=(1, 1, 1), subdiv=1, jitter=0.0, rng=None, rotz=0.0,
         flat_z=None, matrix=None):
    """Icosfera facetada (80 tris em subdiv 1, 320 em 2). role_fn: papel (str) ou f(nz, cz, normal)."""
    tmp = bmesh.new()
    bmesh.ops.create_icosphere(tmp, subdivisions=subdiv, radius=1.0)
    m = matrix if matrix is not None else (
        Matrix.Translation(Vector(center)) @ Matrix.Rotation(rotz, 4, "Z") @ Matrix.Diagonal((radii[0], radii[1], radii[2], 1.0))
    )
    for v in tmp.verts:
        p = v.co.copy()
        if jitter:
            p = p * (1.0 + rng.uniform(-jitter, jitter))
        q = m @ p
        if flat_z is not None and q.z < flat_z:
            q.z = flat_z
        v.co = q
    ctr = m @ Vector((0, 0, 0))
    for f in tmp.faces:
        pts = [v.co.copy() for v in f.verts]
        cen = sum(pts, Vector()) / len(pts)
        if flat_z is not None and all(p.z <= flat_z + 1e-4 for p in pts):
            continue
        n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
        if n.dot(cen - ctr) < 0:
            pts.reverse()
            n = -n
        n.normalize()
        role = role_fn if isinstance(role_fn, str) else role_fn(n.z, cen.z, n)
        asset.poly(group, role, pts)
    tmp.free()
    return ctr


def tube(asset, group, role, p0, p1, r0, r1, sides=6, cap_top=True, cap_bot=False):
    p0, p1 = Vector(p0), Vector(p1)
    u, v, w = frame(p1 - p0)
    ring0 = [p0 + (u * math.cos(2 * math.pi * k / sides) + v * math.sin(2 * math.pi * k / sides)) * r0 for k in range(sides)]
    ring1 = [p1 + (u * math.cos(2 * math.pi * k / sides) + v * math.sin(2 * math.pi * k / sides)) * r1 for k in range(sides)]
    for k in range(sides):
        k2 = (k + 1) % sides
        q = [ring0[k], ring0[k2], ring1[k2], ring1[k]]
        cen = sum(q, Vector()) / 4
        asset.poly(group, role, q, outward=cen - (p0 + w * (cen - p0).dot(w)))
    if cap_top:
        asset.poly(group, role, ring1, outward=w)
    if cap_bot:
        asset.poly(group, role, ring0, outward=-w)


def cone(asset, group, role, base, axis, radius, height, sides=5, rot=0.0):
    base = Vector(base)
    u, v, w = frame(axis)
    apex = base + w * height
    ring = [base + (u * math.cos(rot + 2 * math.pi * k / sides) + v * math.sin(rot + 2 * math.pi * k / sides)) * radius for k in range(sides)]
    for k in range(sides):
        tri = [ring[k], ring[(k + 1) % sides], apex]
        cen = sum(tri, Vector()) / 3
        asset.poly(group, role, tri, outward=cen - base)
    asset.poly(group, role, ring, outward=-w)


def slab(asset, group, role, center, normal, tangent, length, width, thick):
    """Octaedro achatado (8 tris): veia/lasca saliente da rocha."""
    c = Vector(center)
    n = Vector(normal).normalized()
    a = (Vector(tangent) - n * Vector(tangent).dot(n)).normalized()
    b = n.cross(a)
    pa, na_, pb, nb_ = c + a * length, c - a * length, c + b * width, c - b * width
    top, bot = c + n * thick, c - n * thick * 0.4
    for e0, e1 in ((pa, pb), (pb, na_), (na_, nb_), (nb_, pa)):
        asset.poly(group, role, [e0, e1, top], outward=(e0 + e1 + top) / 3 - c)
        asset.poly(group, role, [e0, e1, bot], outward=(e0 + e1 + bot) / 3 - c)


def crystal(asset, group, role, base, axis, radius, height, sides=6):
    """Cristal: prisma hexagonal com ponta (18 tris, sem fundo)."""
    base = Vector(base)
    u, v, w = frame(axis)
    ring0 = [base + (u * math.cos(2 * math.pi * k / sides) + v * math.sin(2 * math.pi * k / sides)) * radius for k in range(sides)]
    mid = base + w * height * 0.68
    ring1 = [mid + (u * math.cos(2 * math.pi * k / sides) + v * math.sin(2 * math.pi * k / sides)) * radius * 0.92 for k in range(sides)]
    apex = base + w * height
    for k in range(sides):
        k2 = (k + 1) % sides
        q = [ring0[k], ring0[k2], ring1[k2], ring1[k]]
        cen = sum(q, Vector()) / 4
        asset.poly(group, role, q, outward=cen - (base + w * (cen - base).dot(w)))
        t = [ring1[k], ring1[k2], apex]
        asset.poly(group, role, t, outward=(sum(t, Vector()) / 3) - mid)


def hibiscus(asset, group, role, center, axis, radius, center_role="Gold"):
    """Flor de hibisco estilizada: 5 petalas em funil (20 tris) + pistilo (6 tris)."""
    c = Vector(center)
    u, v, w = frame(axis)
    for k in range(5):
        a = 2 * math.pi * k / 5
        da = 2 * math.pi / 5 * 0.46

        def pt(ang, r, h):
            return c + (u * math.cos(ang) + v * math.sin(ang)) * r + w * h

        quad = [pt(a, 0.15 * radius, 0.0), pt(a - da, radius * 0.85, radius * 0.42), pt(a, radius, radius * 0.5), pt(a + da, radius * 0.85, radius * 0.42)]
        asset.poly(group, role, quad)
        asset.poly(group, role, quad[::-1])
    cone(asset, group, center_role, c, w, radius * 0.22, radius * 0.7, sides=4)


def grass_blade(asset, group, roles, base, yaw, height, width, bend, segs=3):
    """Folha de capim: tira afilada e curvada, dupla face (10 tris com 3 segmentos)."""
    d = Vector((math.cos(yaw), math.sin(yaw), 0.0))
    lat = Vector((-d.y, d.x, 0.0))
    base = Vector(base)
    pts = []
    for i in range(segs + 1):
        u = i / segs
        c = base + d * (bend * u * u * height) + Vector((0, 0, height * u * (1.0 - 0.18 * u)))
        w = width * (1.0 - 0.92 * u)
        pts.append((c - lat * w, c + lat * w))
    for i in range(segs):
        role = roles[0] if i == 0 else (roles[1] if i < segs - 1 else roles[2])
        a, b = pts[i], pts[i + 1]
        if i == segs - 1:
            tri = [a[0], a[1], (b[0] + b[1]) / 2]
            asset.poly(group, role, tri)
            asset.poly(group, role, tri[::-1])
        else:
            q = [a[0], a[1], b[1], b[0]]
            asset.poly(group, role, q)
            asset.poly(group, role, q[::-1])


# ------------------------------------------------------------------ da palmeira V2
def leaf(asset, group, roles, base, yaw, length, hscale, rise, droop, width, twist, bend, layer, nsec=9, thick=0.08, out0=0.45):
    """Folha com nervura em V, bordas serrilhadas e dupla face. roles = [escuro, medio, claro, ponta, nervura]."""
    secs = []
    for i in range(nsec + 1):
        u = i / nsec
        out = out0 + length * hscale * u
        z = rise * math.sin(u * math.pi * 0.6) - droop * u ** 2.0
        secs.append((out, bend * u * u, z))
    up_v, dn_v = [], []
    rot = Matrix.Rotation(yaw, 4, "Z")
    base = Vector(base)
    for i, (out, y, z) in enumerate(secs):
        u = i / nsec
        nxt, prv = secs[min(i + 1, nsec)], secs[max(i - 1, 0)]
        tx, tz = nxt[0] - prv[0], nxt[2] - prv[2]
        n = math.hypot(tx, tz) or 1.0
        tx, tz = tx / n, tz / n
        nrm = Vector((-tz, 0.0, tx))
        tw = twist * u
        lat = Vector((0, 1, 0)) * math.cos(tw) + nrm * math.sin(tw)
        upv = nrm * math.cos(tw) - Vector((0, 1, 0)) * math.sin(tw)
        c = Vector((out, y, z))
        if i == nsec:
            pts = [c]
        else:
            w = width * (0.22 + 0.78 * math.sin(math.pi * u ** 0.75) ** 0.9)
            tooth_l = 1.0 if i % 2 == 0 else 0.58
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
            ]
        up_v.append([base + rot @ p for p in pts])
        dn_v.append([base + rot @ (p - upv * thick) for p in pts])
    for i in range(nsec):
        a, b = up_v[i], up_v[i + 1]
        da, db = dn_v[i], dn_v[i + 1]
        u = (i + 0.5) / nsec
        blade = layer + (1 if u > 0.4 else 0)
        if len(b) == 1:
            specs = [((a[0], b[0], a[1]), blade), ((a[1], b[0], a[2]), 4), ((a[2], b[0], a[3]), blade)]
            dspecs = [((da[1], db[0], da[0]), blade), ((da[2], db[0], da[1]), 4), ((da[3], db[0], da[2]), blade)]
        else:
            specs = [((a[0], b[0], b[1], a[1]), blade), ((a[1], b[1], b[2], a[2]), 4), ((a[2], b[2], b[3], a[3]), blade)]
            dspecs = [((da[1], db[1], db[0], da[0]), blade), ((da[2], db[2], db[1], da[1]), 4), ((da[3], db[3], db[2], da[2]), blade)]
        for vs, m in specs + dspecs:
            asset.poly(group, roles[m], vs)


def trunk(asset, group, roles, center_fn, radius_fn, rng, sides=8, ring_t0=0.085, ring_t1=0.95, gap=(0.04, 0.095)):
    """Tronco com aneis de espacamento/espessura/inclinacao variados e base com raizes. roles = [claro, escuro]."""
    rings = []
    t = ring_t0
    while t < ring_t1:
        rings.append({
            "t": t,
            "w": rng.uniform(0.007, 0.018),
            "bump": rng.uniform(1.13, 1.24),
            "tilt": rng.uniform(0.05, 0.14),
            "phase": rng.uniform(0, 6.28),
            "rot": rng.uniform(-0.12, 0.12),
        })
        t += rng.uniform(*gap)
    loops = []
    for bt in (0.0, 0.014, 0.034, 0.06):
        loops.append((bt, 1.0, 0.0, 0.0, 0.0))
    for rg in rings:
        loops.append((rg["t"] - rg["w"], 1.0, rg["tilt"] * 0.5, rg["phase"], rg["rot"]))
        loops.append((rg["t"], rg["bump"], rg["tilt"], rg["phase"], rg["rot"]))
        loops.append((rg["t"] + rg["w"], 1.0, rg["tilt"] * 0.5, rg["phase"], rg["rot"]))
    loops.append((1.0, 1.0, 0.0, 0.0, 0.0))
    loops.sort(key=lambda x: x[0])
    ring_pts = []
    for (t, s, tilt, phase, rot) in loops:
        c = center_fn(t)
        tangent = (center_fn(min(t + 0.01, 1.0)) - center_fn(max(t - 0.01, 0.0))).normalized()
        side = tangent.cross(Vector((0, 1, 0))).normalized()
        other = tangent.cross(side).normalized()
        pts = []
        for k in range(sides):
            a = 2 * math.pi * k / sides + 0.25 * t + rot
            r = radius_fn(t) * s
            r *= 1.0 + 0.55 * math.exp(-t * 22.0) * (0.5 + 0.5 * math.cos(3 * a + 0.7))
            p = c + side * math.cos(a) * r + other * math.sin(a) * r
            p += tangent * tilt * r * math.cos(a - phase)
            pts.append(p)
        ring_pts.append((t, c, tangent, pts))
    ring_ts = [rg["t"] for rg in rings]
    for i in range(len(ring_pts) - 1):
        t0, c0, _, va = ring_pts[i]
        t1, c1, _, vb = ring_pts[i + 1]
        band = sum(1 for rt in ring_ts if rt <= (t0 + t1) / 2)
        role = roles[band % 2]
        mid = (c0 + c1) / 2
        for k in range(sides):
            k2 = (k + 1) % sides
            q = [va[k], va[k2], vb[k2], vb[k]]
            asset.poly(group, role, q, outward=sum(q, Vector()) / 4 - mid)
    asset.poly(group, roles[0], ring_pts[0][3], outward=-ring_pts[0][2])
    asset.poly(group, roles[0], ring_pts[-1][3], outward=ring_pts[-1][2])


def sphere_dirs(rng, n, nz_lo=-0.2, nz_hi=1.0):
    """n direcoes unitarias aleatorias com componente z em [nz_lo, nz_hi]."""
    out = []
    for _ in range(n):
        nz = rng.uniform(nz_lo, nz_hi)
        ph = rng.uniform(0, 2 * math.pi)
        s = math.sqrt(max(0.0, 1 - nz * nz))
        out.append(Vector((s * math.cos(ph), s * math.sin(ph), nz)))
    return out


# ------------------------------------------------------------------ export / validacao
def export_fbx(objs, path):
    """FBX em escala 1: exige scene.unit_settings.scale_length == 0.01 (ver reset_scene)."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(
        filepath=path, use_selection=True, axis_forward="-Z", axis_up="Y",
        apply_unit_scale=True, apply_scale_options="FBX_SCALE_NONE", global_scale=1.0,
        bake_space_transform=True, mesh_smooth_type="FACE", add_leaf_bones=False,
        object_types={"MESH"}, path_mode="COPY", embed_textures=False,
    )


def triangles(obj):
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)
