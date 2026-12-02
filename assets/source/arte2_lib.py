"""Biblioteca de geometria da Evolucao Artistica 2.0 (vila tropical artesanal) - Blender, bmesh.

Reaproveita natureza_lib (Asset, materiais, export_fbx, blob, tube, frame). 1 unidade = 1 stud, Z-up,
frente = -Y no Blender (= -Z no Roblox). Cada parte tem UMA cor (papel da Palette). Funcoes novas:
telhado de palha/telha, pilar com amarracao, parede de tabuas, base de pedra, disco (serra/roda/polia),
loft (barril, torre, saco), caixa torta, extrusao de perfil.
"""

import math
import os
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

SRC = os.path.join(os.environ.get("ISLAND_ASSETS_DIR", os.path.join(os.getcwd(), "assets")), "source")
if SRC not in sys.path:
    sys.path.insert(0, SRC)
import natureza_lib as N  # noqa: E402

ROOT = N.ROOT
export_fbx = N.export_fbx
reset_scene = N.reset_scene
blob = N.blob
tube = N.tube
frame = N.frame

# Papeis de cor: os da Palette.luau (sRGB) + (*) tons novos da Arte 2.0.
ARTE2 = {
    "Plank": (196, 140, 86), "PlankDark": (150, 100, 60), "PlankLight": (226, 184, 128),
    "TrunkMid": (152, 106, 66), "Wall": (250, 232, 196), "Cream": (252, 242, 218),
    "Roof": (226, 96, 72), "RoofDark": (190, 72, 56), "Terracotta": (200, 90, 62), "TerracottaDark": (164, 68, 48),
    "Door": (120, 76, 48), "Window": (140, 210, 240), "Marker": (255, 236, 140),
    "Metal": (172, 180, 190), "MetalDark": (104, 112, 124), "Sawdust": (230, 200, 146),
    "Dirt": (184, 144, 98), "DirtDark": (158, 120, 80), "Industrial": (240, 146, 44), "IndustrialDark": (192, 104, 30),
    "Copper": (214, 120, 64), "Awning": (64, 178, 196), "TealDark": (32, 118, 136),
    "GoldDark": (204, 150, 44), "BuoyRed": (240, 96, 80),
    "QuarryYard": (176, 166, 150), "WorkshopYard": (214, 194, 150), "ThatchRoof": (214, 176, 96), "ThatchDark": (176, 136, 70),
    "WorkshopWall": (92, 170, 164), "WorkshopTrim": (58, 124, 126), "RopeFiber": (222, 200, 150),
    "StonePlaza": (214, 207, 192), "Grass": (108, 170, 84), "GrassDark": (92, 146, 78), "Sand": (244, 224, 170),
    # tons novos
    "FruitRed": (220, 70, 60),  # (*)
    "IronDark": (62, 66, 78),  # (*)
    "LampGlow": (255, 226, 140),  # (*)
    "SackCloth": (206, 184, 146),  # (*)
}
NEW_TONES = ["FruitRed", "IronDark", "LampGlow", "SackCloth"]
N.PALETTE.update(ARTE2)
hexof = N.hexof


# ------------------------------------------------------------------ Asset com nomes funcionais
class Asset(N.Asset):
    """Como Asset da natureza, mas pecas funcionais de uma cor so ganham o NOME EXATO (ex.: 'Blade')."""

    FUNC = ("Base", "Output", "Input", "Counter", "Board", "Blade", "Wheel", "Log", "Drill", "Pulley", "Saw")

    def build(self, center_xy=False):
        objs = super().build(center_xy)
        self.functional = {}
        for fn in self.FUNC:
            mine = [(o, p) for o, p in zip(objs, self.parts) if p["group"] == fn]
            if len(mine) == 1:
                o, p = mine[0]
                o.name = fn
                o.data.name = "%s.%s" % (self.name, fn)
                p["object"] = fn
                self.functional[fn] = fn
            elif len(mine) > 1:
                for o, p in mine:
                    self.functional.setdefault(fn, []).append(p["object"])
        return objs


    def merge_groups(self, keep):
        """Funde grupos nao listados em 'keep' em 'Detalhe' (por nivel e papel) para reduzir o numero de pecas."""
        for (g, role), bm in list(self.bms.items()):
            if g in keep or g in self.FUNC:
                continue
            tier = g[:5] if (g.startswith("Tier") and g[4:5].isdigit()) else ""
            ng = (tier + "_Detalhe") if tier else "Detalhe"
            tgt = self.bm(ng, role)
            for f in bm.faces:
                vs = [tgt.verts.new(v.co) for v in f.verts]
                try:
                    tgt.faces.new(vs)
                except ValueError:
                    pass
            bm.free()
            del self.bms[(g, role)]


def rot_m(rot):
    return Euler(rot, "XYZ").to_matrix().to_4x4()


# ------------------------------------------------------------------ primitivas
def box(a, g, role, c, s, rot=(0, 0, 0), bottom=True, taper=(1.0, 1.0), top_off=(0.0, 0.0)):
    """Caixa (12 tris, 10 sem fundo). s=(sx,sy,sz), rot Euler XYZ, taper escala o topo, top_off desloca o topo (xy)."""
    sx, sy, sz = s[0] / 2, s[1] / 2, s[2] / 2
    M = Matrix.Translation(Vector(c)) @ rot_m(rot)
    loc = [
        (-sx, -sy, -sz), (sx, -sy, -sz), (sx, sy, -sz), (-sx, sy, -sz),
        (-sx * taper[0] + top_off[0], -sy * taper[1] + top_off[1], sz), (sx * taper[0] + top_off[0], -sy * taper[1] + top_off[1], sz),
        (sx * taper[0] + top_off[0], sy * taper[1] + top_off[1], sz), (-sx * taper[0] + top_off[0], sy * taper[1] + top_off[1], sz),
    ]
    v = [M @ Vector(p) for p in loc]
    ctr = M @ Vector((top_off[0] / 2, top_off[1] / 2, 0))
    faces = [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    if bottom:
        faces.append((0, 3, 2, 1))
    for f in faces:
        pts = [v[i] for i in f]
        a.poly(g, role, pts, outward=sum(pts, Vector()) / 4 - ctr)


def extrude(a, g, role, outline, origin, U, V, W, length, cap0=True, cap1=True, scale1=1.0):
    """Extrude um perfil 2D (u,v) ao longo de W. outline em ordem anti-horaria quando visto de +W."""
    o = Vector(origin)
    U, V, W = Vector(U).normalized(), Vector(V).normalized(), Vector(W).normalized()
    cu = sum(p[0] for p in outline) / len(outline)
    cv = sum(p[1] for p in outline) / len(outline)
    r0 = [o + U * p[0] + V * p[1] for p in outline]
    r1 = [o + W * length + U * (cu + (p[0] - cu) * scale1) + V * (cv + (p[1] - cv) * scale1) for p in outline]
    ctr = o + U * cu + V * cv + W * length / 2
    n = len(outline)
    for i in range(n):
        j = (i + 1) % n
        q = [r0[i], r0[j], r1[j], r1[i]]
        a.poly(g, role, q, outward=sum(q, Vector()) / 4 - ctr)
    if cap0:
        a.poly(g, role, r0, outward=-W)
    if cap1:
        a.poly(g, role, r1, outward=W)


def loft(a, g, role, rings, sides=8, rot=0.0, cap_bot=True, cap_top=True):
    """Aneis empilhados: rings = [(cx, cy, z, rx, ry)] -> barril, torre, saco, pilar."""
    pts = []
    for (cx, cy, z, rx, ry) in rings:
        pts.append([Vector((cx + math.cos(rot + 2 * math.pi * k / sides) * rx, cy + math.sin(rot + 2 * math.pi * k / sides) * ry, z)) for k in range(sides)])
    for i in range(len(rings) - 1):
        c0 = Vector((rings[i][0], rings[i][1], rings[i][2]))
        c1 = Vector((rings[i + 1][0], rings[i + 1][1], rings[i + 1][2]))
        for k in range(sides):
            k2 = (k + 1) % sides
            q = [pts[i][k], pts[i][k2], pts[i + 1][k2], pts[i + 1][k]]
            cen = sum(q, Vector()) / 4
            m = (c0 + c1) / 2
            a.poly(g, role, q, outward=Vector((cen.x - m.x, cen.y - m.y, 0.0)))
    if cap_bot:
        a.poly(g, role, pts[0], outward=Vector((0, 0, -1)))
    if cap_top:
        a.poly(g, role, pts[-1], outward=Vector((0, 0, 1)))


def disc_x(a, g, role, c, radius, thick, sides=12, teeth=0.0, inner=0.0):
    """Disco no plano YZ com eixo X (serra, polia, roda): bbox simetrico no eixo. teeth>0 alterna raio (dentes)."""
    cx, cy, cz = c
    x0, x1 = cx - thick / 2, cx + thick / 2
    outer = []
    for k in range(sides):
        ang = 2 * math.pi * k / sides
        r = radius * (1.0 if (teeth == 0 or k % 2 == 0) else (1 - teeth))
        outer.append((math.cos(ang) * r, math.sin(ang) * r))
    if inner > 0:
        inn = [(math.cos(2 * math.pi * k / sides) * inner, math.sin(2 * math.pi * k / sides) * inner) for k in range(sides)]
        for k in range(sides):
            k2 = (k + 1) % sides
            for x, sgn in ((x0, -1), (x1, 1)):
                q = [Vector((x, cy + outer[k][0], cz + outer[k][1])), Vector((x, cy + outer[k2][0], cz + outer[k2][1])),
                     Vector((x, cy + inn[k2][0], cz + inn[k2][1])), Vector((x, cy + inn[k][0], cz + inn[k][1]))]
                a.poly(g, role, q, outward=Vector((sgn, 0, 0)))
            q = [Vector((x0, cy + inn[k][0], cz + inn[k][1])), Vector((x1, cy + inn[k][0], cz + inn[k][1])),
                 Vector((x1, cy + inn[k2][0], cz + inn[k2][1])), Vector((x0, cy + inn[k2][0], cz + inn[k2][1]))]
            cen = sum(q, Vector()) / 4
            a.poly(g, role, q, outward=Vector((0, cy - cen.y, cz - cen.z)))
    else:
        for x, sgn in ((x0, -1), (x1, 1)):
            a.poly(g, role, [Vector((x, cy + p[0], cz + p[1])) for p in outer], outward=Vector((sgn, 0, 0)))
    for k in range(sides):
        k2 = (k + 1) % sides
        q = [Vector((x0, cy + outer[k][0], cz + outer[k][1])), Vector((x1, cy + outer[k][0], cz + outer[k][1])),
             Vector((x1, cy + outer[k2][0], cz + outer[k2][1])), Vector((x0, cy + outer[k2][0], cz + outer[k2][1]))]
        cen = sum(q, Vector()) / 4
        a.poly(g, role, q, outward=Vector((0, cen.y - cy, cen.z - cz)))


def wheel_x(a, g, role, c, radius, thick, spokes=6, rim=0.35, sides=12):
    """Roda de raios (eixo X): aro + cubo + raios, tudo no mesmo papel."""
    disc_x(a, g, role, c, radius, thick, sides=sides, inner=radius - rim)
    disc_x(a, g, role, c, 0.42, thick * 1.5, sides=6)
    for i in range(spokes):
        ang = math.pi * i / spokes
        box(a, g, role, c, (thick * 0.8, 2 * (radius - rim * 0.5), rim * 0.55), rot=(ang, 0, 0))


def gable_end(a, g, role, x, y_center, half_span, z_eave, rise, thick=0.2):
    """Empena triangular (parede do oitao) no plano YZ em x."""
    prof = [(y_center - half_span, z_eave), (y_center + half_span, z_eave), (y_center, z_eave + rise)]
    extrude(a, g, role, prof, (x, 0, 0), (0, 1, 0), (0, 0, 1), (1, 0, 0), thick, scale1=1.0)


def slab_between(a, g, role, x0, x1, p_low, p_high, thick, ext_low=0.0, ext_high=0.0, rib_role=None, ribs=0, rib_w=0.28, rib_h=0.16,
                 skew=0.0):
    """Placa inclinada entre dois pontos (y,z) ao longo de X: telhado. Estende nas pontas; opcionalmente nervuras (telha)."""
    lo = Vector((0, p_low[0], p_low[1]))
    hi = Vector((0, p_high[0], p_high[1]))
    d = (hi - lo).normalized()
    lo2, hi2 = lo - d * ext_low, hi + d * ext_high
    length = (hi2 - lo2).length
    mid = (lo2 + hi2) / 2
    ang = math.atan2(d.z, d.y)
    xc, wx = (x0 + x1) / 2, x1 - x0
    box(a, g, role, (xc, mid.y, mid.z), (wx, length, thick), rot=(ang, 0, skew))
    if ribs and rib_role:
        nrm = Vector((0, -d.z, d.y))  # normal para cima
        for i in range(ribs):
            u = (i + 0.5) / ribs
            x = x0 + wx * u
            cen = mid + nrm * (thick / 2 + rib_h / 2 - 0.02)
            box(a, g, rib_role, (x, cen.y, cen.z), (rib_w, length * 0.98, rib_h), rot=(ang, 0, 0), bottom=False)


def gable_roof(a, g_main, r_main, g_trim, r_trim, x0, x1, yc, half_span, z_eave, rise, thick=0.35, ov=1.1, ov_side=0.6,
               tile=False, ribs=7, rng=None):
    """Telhado de duas aguas com beiral; tile=True adiciona nervuras de telha; cumeeira em r_trim."""
    zr = z_eave + rise
    for side in (-1, 1):
        slab_between(a, g_main, r_main, x0 - ov_side, x1 + ov_side, (yc + side * half_span, z_eave), (yc, zr), thick, ext_low=ov, ext_high=0.12,
                     rib_role=r_trim if tile else None, ribs=ribs if tile else 0, rib_w=0.3, rib_h=0.16)
    # cumeeira: prisma triangular ao longo de X
    prof = [(-0.3, 0.0), (0.3, 0.0), (0.0, 0.34)]
    extrude(a, g_trim, r_trim, prof, (x0 - ov_side - 0.15, yc, zr + thick / 2 - 0.02), (0, 1, 0), (0, 0, 1), (1, 0, 0), (x1 - x0) + 2 * ov_side + 0.3)


def thatch_roof(a, g_main, r_main, g_dark, r_dark, x0, x1, p_low, p_high, thick=0.45, ext_low=1.0, ext_high=0.25, rng=None, ov_side=0.5,
                bands=3):
    """Telhado de palha de uma agua: placa + fiadas escuras + franja dentada no beiral."""
    slab_between(a, g_main, r_main, x0 - ov_side, x1 + ov_side, p_low, p_high, thick, ext_low=ext_low, ext_high=ext_high)
    lo = Vector((0, p_low[0], p_low[1]))
    hi = Vector((0, p_high[0], p_high[1]))
    d = (hi - lo).normalized()
    nrm = Vector((0, -d.z, d.y))
    ang = math.atan2(d.z, d.y)
    L0 = (hi - lo).length
    xa, xb = x0 - ov_side, x1 + ov_side
    for i in range(bands):
        u = (i + 1) / (bands + 1)
        cen = lo + d * (L0 * u) + nrm * (thick / 2 + 0.06)
        box(a, g_dark, r_dark, ((xa + xb) / 2, cen.y, cen.z), (xb - xa + 0.1, 0.32, 0.12), rot=(ang, 0, 0), bottom=False)
    # franja dentada pendurada na ponta baixa
    start = lo - d * ext_low
    n = int((xb - xa) / 0.7)
    for i in range(n):
        x = xa + (i + 0.5) * (xb - xa) / n
        tip = start + Vector((0, 0, -0.55 - (0.25 if i % 2 else 0.0)))
        top0 = start + nrm * (thick / 2) + Vector((0, 0, 0))
        w = (xb - xa) / n / 2
        tri = [Vector((x - w, start.y, start.z + 0.05)), Vector((x + w, start.y, start.z + 0.05)), Vector((x, tip.y - 0.05, tip.z))]
        a.poly(g_dark, r_dark, tri)
        a.poly(g_dark, r_dark, tri[::-1])


def pillar(a, g, g_rope, role, rope_role, x, y, z0, z1, r=0.28, lean=(0.0, 0.0), sides=6, ropes=(0.82, 0.55)):
    """Pilar de madeira levemente inclinado com amarracao de corda."""
    p0 = Vector((x, y, z0))
    p1 = Vector((x + lean[0], y + lean[1], z1))
    tube(a, g, role, p0, p1, r, r * 0.92, sides=sides, cap_top=True, cap_bot=False)
    for t in ropes:
        c = p0 + (p1 - p0) * t
        tube(a, g_rope, rope_role, c - Vector((0, 0, 0.1)), c + Vector((0, 0, 0.1)), r * 1.28, r * 1.28, sides=sides, cap_top=True, cap_bot=True)


def plank_wall(a, g, roles, p0, p1, z0, z1, n, rng, thick=0.22, jitter=0.12, lean=0.02):
    """Parede de tabuas verticais entre dois pontos (x,y): n tabuas, alturas e inclinacoes levemente variadas."""
    p0, p1 = Vector((p0[0], p0[1], 0)), Vector((p1[0], p1[1], 0))
    d = p1 - p0
    L0 = d.length
    ang = math.atan2(d.y, d.x)
    w = L0 / n
    for i in range(n):
        c = p0 + d * ((i + 0.5) / n)
        h = (z1 - z0) + rng.uniform(-jitter, 0.0)
        box(a, g, roles[i % len(roles)], (c.x, c.y, z0 + h / 2), (w * 0.96, thick, h), rot=(rng.uniform(-lean, lean), 0, ang),
            bottom=False)


def stone_row(a, g, role_list, pts, rng, size=(0.62, 0.5, 0.34), spacing=0.95, z=0.0):
    """Pedras arredondadas (icosfera 20 tris) ao longo de uma polilinha (x,y)."""
    pts = [Vector((p[0], p[1], 0)) for p in pts]
    count = 0
    for i in range(len(pts) - 1):
        d = pts[i + 1] - pts[i]
        n = max(1, int(d.length / spacing))
        for k in range(n):
            c = pts[i] + d * ((k + 0.5) / n)
            role = role_list[count % len(role_list)]
            rx = size[0] * rng.uniform(0.8, 1.15)
            blob(a, g, role, center=(c.x, c.y, z + size[2] * 0.7), radii=(rx, size[1] * rng.uniform(0.8, 1.15), size[2] * rng.uniform(0.8, 1.2)),
                 subdiv=1, jitter=0.12, rng=rng, rotz=rng.uniform(0, 3.14), flat_z=z)
            count += 1


def octagon_slab(a, g, role, c, sx, sy, h, cut=1.0, z0=0.0):
    """Laje de cantos chanfrados (octogono), pivo no chao."""
    hx, hy = sx / 2, sy / 2
    prof = [(-hx + cut, -hy), (hx - cut, -hy), (hx, -hy + cut), (hx, hy - cut), (hx - cut, hy), (-hx + cut, hy), (-hx, hy - cut), (-hx, -hy + cut)]
    extrude(a, g, role, prof, (c[0], c[1], z0), (1, 0, 0), (0, 1, 0), (0, 0, 1), h, cap0=False)


def sphere(a, g, role, c, r, subdiv=1, squash=1.0):
    blob(a, g, role, center=c, radii=(r, r, r * squash), subdiv=subdiv)


def lamp_post_box(a, g, role, c, s):
    box(a, g, role, c, s)


# ------------------------------------------------------------------ utilitarios de coletas
def triangles(obj):
    return N.triangles(obj)


# ------------------------------------------------------------------ props reutilizaveis (decoracao e edificios)
def barrel(a, c, scale=1.0, rng=None, role="Plank", hoop="MetalDark", prefix="Barril"):
    cx, cy, cz = c
    s = scale
    zs = [0.0, 0.45, 0.9, 1.35, 1.8]
    rs = [0.78, 0.93, 1.0, 0.93, 0.78]
    loft(a, prefix, role, [(cx, cy, cz + z * s, r * s * 0.85, r * s * 0.85) for z, r in zip(zs, rs)], sides=8, rot=0.2)
    for z, r in ((0.45, 0.93), (1.35, 0.93)):
        tube(a, prefix + "Aro", hoop, (cx, cy, cz + (z - 0.06) * s), (cx, cy, cz + (z + 0.06) * s), r * s * 0.9, r * s * 0.9, sides=8, cap_top=False)
    loft(a, prefix + "Tampa", "PlankLight", [(cx, cy, cz + 1.8 * s, 0.7 * s, 0.7 * s), (cx, cy, cz + 1.86 * s, 0.7 * s, 0.7 * s)], sides=8, rot=0.2, cap_bot=False)


def crate(a, c, size=2.0, rot=0.0, role="Plank", slat="PlankDark", prefix="Caixote"):
    cx, cy, cz = c
    s = size
    box(a, prefix, role, (cx, cy, cz + s / 2), (s, s, s), rot=(0, 0, rot))
    ca, sa = math.cos(rot), math.sin(rot)
    for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        px, py = dx * s * 0.47, dy * s * 0.47
        box(a, prefix + "Quina", slat, (cx + px * ca - py * sa, cy + px * sa + py * ca, cz + s / 2), (s * 0.12, s * 0.12, s * 1.02), rot=(0, 0, rot))
    for z in (0.08, 0.92):
        for ax in (0, 1):
            ox = (s * 0.52 if ax else 0.0)
            oy = (0.0 if ax else s * 0.52)
            for sg in (-1, 1):
                px, py = sg * (ox), sg * (oy)
                box(a, prefix + "Cinta", slat, (cx + px * ca - py * sa, cy + px * sa + py * ca, cz + z * s), (s * 0.12 if ax else s * 0.9, s * 0.9 if ax else s * 0.12, s * 0.1), rot=(0, 0, rot), bottom=False)


def sack(a, c, scale=1.0, rng=None, role="SackCloth", tie="RopeFiber", prefix="Saco"):
    cx, cy, cz = c
    s = scale
    rings = [(cx, cy, cz, 0.55 * s, 0.45 * s), (cx, cy, cz + 0.4 * s, 0.78 * s, 0.62 * s), (cx, cy, cz + 0.95 * s, 0.66 * s, 0.54 * s),
             (cx, cy, cz + 1.25 * s, 0.28 * s, 0.24 * s), (cx + 0.05 * s, cy, cz + 1.5 * s, 0.4 * s, 0.34 * s)]
    loft(a, prefix, role, rings, sides=7, rot=0.3)
    tube(a, prefix + "Nodo", tie, (cx, cy, cz + 1.2 * s), (cx, cy, cz + 1.3 * s), 0.34 * s, 0.34 * s, sides=7, cap_top=False)


def fruit(a, c, r, role, group="Fruta"):
    blob(a, group, role, center=c, radii=(r, r, r * 0.92), subdiv=1)


def lamp_head(a, c, scale=1.0, prefix="Lanterna"):
    """Lanterna pendente: capuz, vidro luminoso, base de ferro."""
    cx, cy, cz = c
    s = scale
    loft(a, prefix + "Vidro", "LampGlow", [(cx, cy, cz, 0.38 * s, 0.38 * s), (cx, cy, cz + 0.55 * s, 0.5 * s, 0.5 * s), (cx, cy, cz + 1.0 * s, 0.34 * s, 0.34 * s)], sides=6)
    loft(a, prefix + "Ferro", "IronDark", [(cx, cy, cz - 0.1 * s, 0.34 * s, 0.34 * s), (cx, cy, cz, 0.42 * s, 0.42 * s)], sides=6, cap_bot=True)
    loft(a, prefix + "Capuz", "IronDark", [(cx, cy, cz + 1.0 * s, 0.56 * s, 0.56 * s), (cx, cy, cz + 1.3 * s, 0.14 * s, 0.14 * s)], sides=6, cap_bot=True)


def pennant(a, group, role, p0, p1, drop=0.9):
    """Flamula triangular dupla face presa entre dois pontos."""
    p0, p1 = Vector(p0), Vector(p1)
    tip = (p0 + p1) / 2 + Vector((0, 0, -drop))
    a.poly(group, role, [p0, p1, tip])
    off = Vector((0, 0.03, 0))
    a.poly(group, role, [p1 + off, p0 + off, tip + off])
