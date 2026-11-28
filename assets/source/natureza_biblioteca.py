"""Biblioteca de natureza do Island Tycoon: gera todos os assets, salva o .blend, exporta FBX, manifesto e render.

Roda no Blender em segundo plano (MCP execute_code, cwd = raiz do projeto, ou ISLAND_ASSETS_DIR).
Estagios (variavel STAGES definida antes, padrao tudo): "build" (gera, exporta, manifesto, layout, .blend),
"render" (imagem de apresentacao), "validate" (reimporta alguns FBX).
Usa natureza_lib.py (mesma pasta).
"""

import importlib
import json
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

SRC = os.path.join(os.environ.get("ISLAND_ASSETS_DIR", os.path.join(os.getcwd(), "assets")), "source")
if SRC not in sys.path:
    sys.path.insert(0, SRC)
import natureza_lib as L  # noqa: E402

importlib.reload(L)

ROOT = L.ROOT
OUT_BLEND = ROOT + "/source/natureza_biblioteca.blend"
OUT_MANIFEST = ROOT + "/exports/natureza_manifesto.json"
OUT_PNG = ROOT + "/references/natureza_biblioteca.png"
STAGES = globals().get("STAGES", ("build", "render", "validate"))

ROWS = [
    ("Arvores", ["palmeira_v2", "palmeira_v2_b", "palmeira_v2_c", "arvore_tropical_a", "arvore_tropical_b"]),
    ("Rochas e veios", ["rocha_a", "rocha_b", "rocha_c", "veio_pedra", "veio_cobre"]),
    ("Arbustos, flores e rasteira", ["arbusto_a", "arbusto_b", "arbusto_c", "flores_a", "flores_b",
                                       "vegetacao_rasteira_a", "vegetacao_rasteira_b"]),
]

PALM_COLLISION = "Tronco: caixa/cilindro fino (CanCollide); folhas e cocos: sem colisao"
TREE_COLLISION = "Tronco: caixa/cilindro (CanCollide); copa e flores: sem colisao"
ROCK_COLLISION = "Caixa ou casco simples cobrindo a malha (CanCollide)"
VEIO_COLLISION = "Base: caixa (CanCollide); Top_*: sem colisao propria (somem na recuperacao)"
BUSH_COLLISION = "Sem colisao (opcional: caixa baixa)"
GROUND_COLLISION = "Sem colisao"

FOLIAGE = ("LeafDark", "Leaf", "LeafLight", "LeafTip")
BUSHF = ("LeafDark", "Bush", "LeafLight", "LeafTip")


# ---------------------------------------------------------------- palmeiras
def palmeira(a, seed, H=13.0, lean=1.9, wob=0.85, ysway=0.55, rscale=1.0, layers=(4, 5, 4), ls=1.0, cocos=4,
             coco_subdiv=2, coco_scale=1.0):
    rng = random.Random(seed)

    def center(t):
        x = lean * t * t + wob * math.sin(2 * math.pi * t) * math.sin(math.pi * t)
        y = ysway * math.sin(math.pi * t * 1.2) * t
        return Vector((x, y, H * t))

    def radius(t):
        return rscale * (0.56 + 0.44 * (1 - t) + 0.55 * math.exp(-t * 13.0))

    L.trunk(a, "Tronco", ["Trunk", "TrunkDark"], center, radius, rng)
    top = center(1.0)
    base = top + Vector((0, 0, 0.3))
    L.blob(a, "Folhas", "LeafDark", center=top + Vector((0.05, 0, 0.3)), radii=(0.8 * ls, 0.8 * ls, 0.52 * ls), subdiv=1)
    roles = ["LeafDark", "Leaf", "LeafLight", "LeafTip", "LeafRib"]
    n1, n2, n3 = layers
    for k in range(n1):
        L.leaf(a, "Folhas", roles, base, yaw=k * 2 * math.pi / n1 + rng.uniform(-0.25, 0.25), length=rng.uniform(8.0, 9.0) * ls,
               hscale=1.0, rise=rng.uniform(2.6, 3.4) * ls, droop=rng.uniform(4.4, 5.2) * ls, width=1.7 * ls,
               twist=rng.uniform(-0.4, 0.4), bend=rng.uniform(-1.0, 1.0), layer=0)
    for k in range(n2):
        L.leaf(a, "Folhas", roles, base, yaw=0.63 + k * 2 * math.pi / n2 + rng.uniform(-0.2, 0.2), length=rng.uniform(6.4, 7.2) * ls,
               hscale=1.0, rise=rng.uniform(2.8, 3.5) * ls, droop=rng.uniform(2.4, 3.2) * ls, width=1.55 * ls,
               twist=rng.uniform(-0.45, 0.45), bend=rng.uniform(-0.9, 0.9), layer=1)
    for k in range(n3):
        L.leaf(a, "Folhas", roles, base, yaw=0.78 + k * 2 * math.pi / n3 + rng.uniform(-0.3, 0.3), length=rng.uniform(4.4, 5.0) * ls,
               hscale=0.68, rise=rng.uniform(3.4, 4.0) * ls, droop=rng.uniform(0.6, 1.2) * ls, width=1.3 * ls,
               twist=rng.uniform(-0.5, 0.5), bend=rng.uniform(-0.5, 0.5), layer=2)
    for ang, dz, rad, role in ((0.3, -0.75, 0.52, "Coconut"), (1.6, -1.35, 0.5, "Coconut"), (2.9, -0.8, 0.54, "CoconutDark"),
                               (4.5, -1.4, 0.49, "Coconut"))[:cocos]:
        rad *= coco_scale
        pos = top + Vector((math.cos(ang) * 1.25 + 0.1, math.sin(ang) * 1.25, dz))
        m = Matrix.Translation(pos) @ Matrix.Rotation(rng.uniform(-0.4, 0.4), 4, "X") @ Matrix.Diagonal((rad, rad, rad * 1.22, 1.0))
        L.blob(a, "Cocos", role, matrix=m, subdiv=coco_subdiv)


# ---------------------------------------------------------------- arvores
def arvore_a(a):
    rng = random.Random(31)
    H = 7.0
    cx = 0.4

    def center(t):
        return Vector((cx * t * t + 0.35 * math.sin(2 * math.pi * t) * math.sin(math.pi * t), 0.2 * t, H * t))

    def radius(t):
        return 0.55 + 0.42 * (1 - t) + 0.55 * math.exp(-t * 10.0)

    L.trunk(a, "Tronco", ["Trunk", "TrunkDark"], center, radius, rng, ring_t0=0.15, gap=(0.09, 0.16))
    fol = L.foliage_roles(*BUSHF, rng)
    for ang, rr, z in ((0.2, 3.7, 7.0), (1.5, 3.9, 7.2), (2.7, 3.6, 7.0), (3.9, 3.8, 7.3), (5.1, 3.7, 7.1)):
        L.blob(a, "Folhas", fol, center=(cx + math.cos(ang) * rr, math.sin(ang) * rr, z), radii=(2.1, 2.1, 1.35),
               subdiv=2, jitter=0.12, rng=rng, rotz=ang)
    L.blob(a, "Folhas", fol, center=(cx, 0, 7.9), radii=(4.5, 4.3, 1.7), subdiv=3, jitter=0.09, rng=rng)
    L.blob(a, "Folhas", fol, center=(cx + 0.3, 0.2, 9.4), radii=(3.5, 3.3, 1.5), subdiv=3, jitter=0.09, rng=rng)
    L.blob(a, "Folhas", fol, center=(cx, 0, 10.7), radii=(2.2, 2.1, 1.2), subdiv=3, jitter=0.09, rng=rng)
    top = center(1.0)
    for ang in (0.9, 3.5):
        L.tube(a, "Tronco", "TrunkDark", top - Vector((0, 0, 0.8)), Vector((cx + math.cos(ang) * 2.2, math.sin(ang) * 2.2, 7.3)),
               0.38, 0.28, sides=5)


def arvore_b(a):
    rng = random.Random(47)
    H = 4.7
    cx = 0.3

    def center(t):
        return Vector((cx * t + 0.4 * math.sin(math.pi * t) * math.sin(math.pi * t), 0.15 * t, H * t))

    def radius(t):
        return 0.5 + 0.28 * (1 - t) + 0.5 * math.exp(-t * 11.0)

    L.trunk(a, "Tronco", ["Trunk", "TrunkDark"], center, radius, rng, ring_t0=0.15, gap=(0.1, 0.18))
    top = center(1.0)
    for k in range(3):
        ang = 0.4 + k * 2.1
        L.tube(a, "Tronco", "TrunkDark", top - Vector((0, 0, 0.3)), Vector((cx + math.cos(ang) * 3.7, math.sin(ang) * 3.7, 7.1)),
               0.52, 0.3, sides=6)
    fol = L.foliage_roles("LeafDark", "Leaf", "LeafLight", "LeafTip", rng)
    lobes = [(L.blob(a, "Folhas", fol, center=(cx, 0, 8.2), radii=(6.3, 6.1, 1.35), subdiv=3, jitter=0.07, rng=rng), (6.3, 6.1, 1.35))]
    for k in range(5):
        ang = 0.5 + k * 2 * math.pi / 5
        c = (cx + math.cos(ang) * 4.3, math.sin(ang) * 4.3, 7.8)
        lobes.append((L.blob(a, "Folhas", fol, center=c, radii=(2.7, 2.7, 1.0), subdiv=2, jitter=0.1, rng=rng, rotz=ang), (2.7, 2.7, 1.0)))
    for dx, dy in ((-1.5, 0.6), (1.8, -0.8)):
        c = (cx + dx, dy, 9.2)
        lobes.append((L.blob(a, "Folhas", fol, center=c, radii=(2.6, 2.6, 0.8), subdiv=2, jitter=0.1, rng=rng), (2.6, 2.6, 0.8)))
    weights = [4, 1, 1, 1, 1, 1, 2, 2]
    picks = []
    for lb, w in zip(lobes, weights):
        picks += [lb] * w
    n = 0
    while n < 70:
        c, r = rng.choice(picks)
        d = L.sphere_dirs(rng, 1, 0.55, 1.0)[0]
        pos = Vector((c.x + d.x * r[0], c.y + d.y * r[1], c.z + d.z * r[2]))
        role = "FlowerFlame" if rng.random() < 0.62 else "FlowerOrange"
        L.cone(a, "Flores", role, pos - d * 0.05, d, rng.uniform(0.65, 0.95), 0.35, sides=5, rot=rng.uniform(0, 1.2))
        n += 1


# ---------------------------------------------------------------- rochas
def rock_roles(rng, dark, mid, light, moss_above=None):
    def fn(nz, cz, n=None):
        s = nz + rng.uniform(-0.15, 0.15)
        if moss_above is not None and s > 0.6 and cz > moss_above:
            return "Moss"
        if s < 0.05:
            return dark
        if s < 0.6:
            return mid
        return light

    return fn


def rocha_a(a):
    rng = random.Random(5)
    fn = rock_roles(rng, "RockDark", "Rock", "RockLight")
    L.blob(a, "Rocha", fn, center=(0, 0, 1.0), radii=(1.9, 1.5, 1.45), subdiv=2, jitter=0.2, rng=rng, rotz=0.4, flat_z=0.0)
    L.blob(a, "Rocha", fn, center=(1.7, 0.7, 0.55), radii=(0.95, 0.85, 0.7), subdiv=2, jitter=0.2, rng=rng, flat_z=0.0)
    L.blob(a, "Rocha", fn, center=(-1.5, -0.9, 0.45), radii=(0.8, 0.75, 0.55), subdiv=2, jitter=0.2, rng=rng, flat_z=0.0)


def rocha_b(a):
    rng = random.Random(9)
    fn = rock_roles(rng, "RuinStoneDark", "StoneEdge", "RuinStone")
    for c, r in (((0, 0, 0.55), (2.5, 1.7, 0.95)), ((2.3, 0.9, 0.4), (1.2, 1.0, 0.65)), ((-2.0, 0.6, 0.35), (1.1, 0.9, 0.55)),
                 ((0.6, -1.6, 0.35), (1.3, 0.9, 0.5))):
        L.blob(a, "Rocha", fn, center=c, radii=r, subdiv=2, jitter=0.2, rng=rng, rotz=rng.uniform(0, 3), flat_z=0.0)


def rocha_c(a):
    rng = random.Random(14)
    fn = rock_roles(rng, "RockDark", "Rock", "RockLight", moss_above=1.7)
    L.blob(a, "Rocha", fn, center=(0, 0, 1.9), radii=(1.35, 1.2, 2.2), subdiv=2, jitter=0.2, rng=rng, rotz=0.9, flat_z=0.0)
    L.blob(a, "Rocha", fn, center=(1.1, 0.5, 0.8), radii=(0.9, 0.8, 0.95), subdiv=2, jitter=0.2, rng=rng, flat_z=0.0)
    L.blob(a, "Rocha", fn, center=(-0.9, -0.6, 0.6), radii=(0.8, 0.7, 0.75), subdiv=2, jitter=0.2, rng=rng, flat_z=0.0)


def veio_pedra(a):
    rng = random.Random(61)

    def base_fn(nz, cz, n=None):
        return "OreRockDark" if nz < 0.4 else "OreRock"

    def band_fn(nz, cz, n=None):
        if (cz * 1.5) % 1.0 < 0.3:
            return "OreRockLight"
        return "OreRock" if nz > 0.1 else "OreRockDark"

    L.blob(a, "Base", base_fn, center=(0, 0, 0.8), radii=(2.5, 2.1, 1.25), subdiv=2, jitter=0.12, rng=rng, flat_z=0.0)
    L.blob(a, "Top_Rocha", band_fn, center=(0, 0, 2.2), radii=(1.6, 1.4, 1.5), subdiv=2, jitter=0.1, rng=rng, rotz=0.3)
    L.blob(a, "Top_Rocha", band_fn, center=(0.2, -0.1, 3.5), radii=(1.0, 0.9, 1.2), subdiv=2, jitter=0.1, rng=rng, rotz=1.0)
    for k, (ang, tilt, h, r) in enumerate(((0.3, 0.55, 2.4, 0.48), (1.5, 0.45, 2.0, 0.42), (2.6, 0.6, 2.7, 0.5), (3.7, 0.5, 1.9, 0.4),
                                            (4.7, 0.4, 2.3, 0.45), (5.5, 0.55, 1.7, 0.38), (0.0, 0.15, 3.0, 0.5))):
        rad = 0.0 if k == 6 else 1.5
        base = Vector((math.cos(ang) * rad * 0.95, math.sin(ang) * rad * 0.95, 1.9 if k < 6 else 4.1))
        axis = Vector((math.cos(ang) * tilt, math.sin(ang) * tilt, 1.0))
        L.crystal(a, "Top_Cristais", "CrystalWhite" if k % 3 else "CrystalBlue", base, axis, r, h)


def veio_cobre(a):
    rng = random.Random(73)

    def base_fn(nz, cz, n=None):
        return "CopperRockDark" if nz < 0.35 else "CopperRock"

    def upper_fn(nz, cz, n=None):
        s = nz + rng.uniform(-0.12, 0.12)
        if 0.0 < s < 0.7 and rng.random() < 0.3:
            return "Patina"
        if s > 0.55:
            return "CopperRockLight"
        return "CopperRock" if s > 0.0 else "CopperRockDark"

    L.blob(a, "Base", base_fn, center=(0, 0, 0.8), radii=(3.0, 2.5, 1.3), subdiv=2, jitter=0.2, rng=rng, flat_z=0.0)
    L.blob(a, "Base", base_fn, center=(2.2, 1.2, 0.5), radii=(1.3, 1.1, 0.8), subdiv=2, jitter=0.2, rng=rng, flat_z=0.0)
    ups = []
    for c, r in (((-0.5, 0.2, 1.9), (1.9, 1.7, 1.3)), ((0.9, -0.5, 2.2), (1.3, 1.2, 1.2)), ((-1.4, -0.9, 1.4), (1.0, 0.9, 0.8))):
        ups.append((L.blob(a, "Top_Rocha", upper_fn, center=c, radii=r, subdiv=2, jitter=0.2, rng=rng, rotz=rng.uniform(0, 3)), r))
    for i in range(9):
        c, r = ups[i % 3]
        d = L.sphere_dirs(rng, 1, 0.0, 0.85)[0]
        pos = Vector((c.x + d.x * r[0] * 0.92, c.y + d.y * r[1] * 0.92, c.z + d.z * r[2] * 0.92))
        tang = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.2, 1)))
        role = "Patina" if i % 4 == 3 else "CopperVein"
        L.slab(a, "Top_Vetas", role, pos, d, tang, rng.uniform(0.7, 1.3), rng.uniform(0.28, 0.45), 0.32)


# ---------------------------------------------------------------- arbustos
def arbusto_a(a):
    rng = random.Random(81)
    fol = L.foliage_roles(*BUSHF, rng)
    for ang in range(5):
        t = ang * 2 * math.pi / 5 + 0.3
        L.blob(a, "Folhas", fol, center=(math.cos(t) * 1.4, math.sin(t) * 1.4, 0.95), radii=(1.3, 1.3, 1.1), subdiv=2,
               jitter=0.14, rng=rng, flat_z=0.0)
    L.blob(a, "Folhas", fol, center=(0.1, 0, 1.55), radii=(1.6, 1.5, 1.3), subdiv=2, jitter=0.14, rng=rng)
    L.blob(a, "Folhas", fol, center=(-0.4, 0.4, 2.3), radii=(1.0, 1.0, 0.9), subdiv=2, jitter=0.14, rng=rng)


def arbusto_b(a):
    rng = random.Random(83)
    fol = L.foliage_roles(*BUSHF, rng)
    lobes = []
    for ang in range(4):
        t = ang * math.pi / 2 + 0.5
        r = (1.25, 1.25, 1.05)
        lobes.append((L.blob(a, "Folhas", fol, center=(math.cos(t) * 1.25, math.sin(t) * 1.25, 0.9), radii=r, subdiv=2,
                             jitter=0.14, rng=rng, flat_z=0.0), r))
    for c, r in (((0, 0, 1.5), (1.5, 1.4, 1.2)), ((0.3, -0.3, 2.1), (0.9, 0.9, 0.8))):
        lobes.append((L.blob(a, "Folhas", fol, center=c, radii=r, subdiv=2, jitter=0.14, rng=rng), r))
    cols = ["FlowerPink", "FlowerYellow", "FlowerWhite", "FlowerPink"]
    for i in range(20):
        c, r = lobes[i % len(lobes)]
        d = L.sphere_dirs(rng, 1, 0.1, 1.0)[0]
        pos = Vector((c.x + d.x * r[0], c.y + d.y * r[1], c.z + d.z * r[2]))
        L.cone(a, "Flores", cols[i % 4], pos - d * 0.05, d, rng.uniform(0.5, 0.65), 0.32, sides=5, rot=rng.uniform(0, 1.2))


def arbusto_c(a):
    rng = random.Random(87)
    roles = ["LeafDark", "Leaf", "LeafLight", "LeafTip", "LeafRib"]
    L.blob(a, "Folhas", "LeafDark", center=(0, 0, 0.35), radii=(0.7, 0.7, 0.5), subdiv=2, flat_z=0.0)
    for k in range(9):
        L.leaf(a, "Folhas", roles, (0, 0, 0.3), yaw=k * 2 * math.pi / 9 + rng.uniform(-0.2, 0.2), length=rng.uniform(2.6, 3.3),
               hscale=1.0, rise=rng.uniform(2.8, 3.4) if k % 2 == 0 else rng.uniform(2.0, 2.5), droop=rng.uniform(1.8, 2.4),
               width=rng.uniform(1.5, 1.8), twist=rng.uniform(-0.2, 0.2), bend=rng.uniform(-0.3, 0.3), layer=k % 3,
               nsec=6, thick=0.1, out0=0.25)


# ---------------------------------------------------------------- flores
def flores_a(a):
    rng = random.Random(91)
    fol = L.foliage_roles(*BUSHF, rng)
    L.blob(a, "Folhas", fol, center=(0, 0, 0.35), radii=(1.7, 1.7, 0.85), subdiv=2, jitter=0.1, rng=rng, flat_z=0.0)
    roles = ["FernDark", "Fern", "LeafLight", "LeafTip", "LeafRib"]
    for k in range(5):
        L.leaf(a, "Folhas", roles, (0, 0, 0.3), yaw=k * 2 * math.pi / 5 + 0.3, length=1.2, hscale=1.0, rise=0.9, droop=0.7, width=0.8,
               twist=0.1, bend=0.2, layer=0, nsec=4, thick=0.08, out0=0.9)
    spots = ((0.0, 0.0, 1.3, 0.9, "FlowerPink"), (1.0, 0.4, 0.95, 0.75, "FlowerFlame"), (-0.9, 0.5, 0.95, 0.75, "FlowerYellow"),
             (0.2, -1.0, 0.9, 0.75, "FlowerPink"), (-0.4, 1.0, 0.85, 0.7, "FlowerFlame"))
    for x, y, z, r, role in spots:
        axis = Vector((x * 0.35, y * 0.35, 1.0))
        L.hibiscus(a, "Flores", role, (x, y, z), axis, r)


def flores_b(a):
    rng = random.Random(97)
    cols = ["FlowerPink", "FlowerYellow", "FlowerWhite", "FlowerViolet", "FlowerFlame"]
    for k in range(10):
        ang = k * 2.4 + rng.uniform(-0.3, 0.3)
        rr = 0.3 + 0.9 * math.sqrt(k / 10.0)
        base = Vector((math.cos(ang) * rr, math.sin(ang) * rr, 0.0))
        h = rng.uniform(1.3, 2.4)
        lean = Vector((math.cos(ang) * rng.uniform(0.2, 0.55), math.sin(ang) * rng.uniform(0.2, 0.55), 0))
        tip = base + lean + Vector((0, 0, h))
        L.tube(a, "Hastes", "Fern", base, tip, 0.17, 0.14, sides=3, cap_top=False)
        d = (tip - base).normalized()
        L.hibiscus(a, "Flores", cols[k % 5], tip, d + Vector((0, 0, 0.6)), rng.uniform(0.5, 0.65), center_role="FlowerYellow" if k % 5 != 1 else "Gold")
    for k in range(9):
        ang = k * 2 * math.pi / 9 + rng.uniform(-0.2, 0.2)
        L.grass_blade(a, "Folhas", ("FernDark", "Fern", "LeafLight"), (math.cos(ang) * 0.4, math.sin(ang) * 0.4, 0.0), ang, rng.uniform(0.9, 1.4),
                      0.22, rng.uniform(0.3, 0.5))


# ---------------------------------------------------------------- rasteira
def rasteira_a(a):
    rng = random.Random(101)
    for k in range(22):
        ang = k * 2.39996 + rng.uniform(-0.2, 0.2)
        rr = 0.15 + 0.9 * math.sqrt(k / 22.0)
        L.grass_blade(a, "Capim", ("Leaf", "LeafLight", "LeafTip"), (math.cos(ang) * rr, math.sin(ang) * rr, 0.0), ang + rng.uniform(-0.3, 0.3),
                      rng.uniform(1.2, 2.3), 0.3, rng.uniform(0.2, 0.5))


def rasteira_b(a):
    rng = random.Random(103)
    roles = ["FernDark", "Fern", "LeafLight", "LeafTip", "LeafRib"]
    for k in range(6):
        L.leaf(a, "Samambaia", roles, (0, 0, 0.1), yaw=k * 2 * math.pi / 6 + rng.uniform(-0.2, 0.2), length=rng.uniform(2.6, 3.2), hscale=1.0,
               rise=rng.uniform(0.9, 1.3), droop=rng.uniform(1.2, 1.7), width=0.95, twist=rng.uniform(-0.2, 0.2), bend=rng.uniform(-0.3, 0.3),
               layer=k % 3, nsec=4, thick=0.07, out0=0.25)


# nome -> (funcao, centralizar XY, colisao, grupos base, grupos top, orcamento)
PALM = dict(collision=PALM_COLLISION, base=["Tronco"], top=["Folhas", "Cocos"], budget=2500)
TREE = dict(collision=TREE_COLLISION, base=["Tronco"], top=["Folhas", "Flores"], budget=3000)
ASSETS = {
    "palmeira_v2": (lambda a: palmeira(a, 21), False, PALM),
    "palmeira_v2_b": (lambda a: palmeira(a, 33, H=16.5, lean=4.6, wob=0.6, ysway=0.8, rscale=1.0, layers=(4, 4, 3), ls=1.0,
                                         coco_subdiv=2), False, PALM),
    "palmeira_v2_c": (lambda a: palmeira(a, 45, H=7.0, lean=3.4, wob=1.3, ysway=0.9, rscale=0.82, layers=(4, 3, 3), ls=0.72,
                                         cocos=2, coco_subdiv=2, coco_scale=0.85), False, PALM),
    "arvore_tropical_a": (arvore_a, False, TREE),
    "arvore_tropical_b": (arvore_b, False, TREE),
    "rocha_a": (rocha_a, True, dict(collision=ROCK_COLLISION, base=None, top=None, budget=400)),
    "rocha_b": (rocha_b, True, dict(collision=ROCK_COLLISION, base=None, top=None, budget=400)),
    "rocha_c": (rocha_c, True, dict(collision=ROCK_COLLISION, base=None, top=None, budget=400)),
    "veio_pedra": (veio_pedra, True, dict(collision=VEIO_COLLISION, base=["Base"], top=["Top_Rocha", "Top_Cristais"], budget=800)),
    "veio_cobre": (veio_cobre, True, dict(collision=VEIO_COLLISION, base=["Base"], top=["Top_Rocha", "Top_Vetas"], budget=800)),
    "arbusto_a": (arbusto_a, False, dict(collision=BUSH_COLLISION, base=None, top=None, budget=800)),
    "arbusto_b": (arbusto_b, False, dict(collision=BUSH_COLLISION, base=None, top=None, budget=800)),
    "arbusto_c": (arbusto_c, False, dict(collision=BUSH_COLLISION, base=None, top=None, budget=800)),
    "flores_a": (flores_a, False, dict(collision=GROUND_COLLISION, base=None, top=None, budget=500)),
    "flores_b": (flores_b, False, dict(collision=GROUND_COLLISION, base=None, top=None, budget=500)),
    "vegetacao_rasteira_a": (rasteira_a, False, dict(collision=GROUND_COLLISION, base=None, top=None, budget=300)),
    "vegetacao_rasteira_b": (rasteira_b, False, dict(collision=GROUND_COLLISION, base=None, top=None, budget=300)),
}


def stage_build():
    L.reset_scene()
    scene = bpy.context.scene
    manifest = {
        "unidade": "1 unidade Blender = 1 stud; Z-up no Blender; FBX Y-up (x, altura, profundidade)",
        "exportFbx": "scale_length=0.01, apply_unit_scale=True, apply_scale_options=FBX_SCALE_NONE, global_scale=1.0, "
                     "axis_forward=-Z, axis_up=Y, bake_space_transform=True, mesh_smooth_type=FACE; importar no Studio com fator 1",
        "novosTons": {k: L.hexof(k) for k in L.NEW_TONES},
        "assets": {},
    }
    built = {}
    for name, (fn, center_xy, meta) in ASSETS.items():
        a = L.Asset(name)
        fn(a)
        objs = a.build(center_xy=center_xy)
        L.export_fbx(objs, ROOT + "/exports/%s.fbx" % name)
        coll = bpy.data.collections.new(name)
        scene.collection.children.link(coll)
        for o in objs:
            scene.collection.objects.unlink(o)
            coll.objects.link(o)
            o.name = "%s.%s" % (name, o.name)
        sx, sy, sz = a.size
        manifest["assets"][name] = {
            "fbx": "assets/exports/%s.fbx" % name,
            "triangles": a.tris,
            "triangleBudget": meta["budget"],
            "sizeStuds": {"x": round(sx, 2), "y_altura": round(sz, 2), "z_profundidade": round(sy, 2)},
            "parts": a.parts,
            "baseGroups": meta["base"],
            "topGroups": meta["top"],
            "suggestedCollision": meta["collision"],
        }
        built[name] = (objs, a.bounds, a.size)
        print("%-22s tris %5d  orcamento %5d  dim x%.1f y%.1f z%.1f  objetos %d" % (name, a.tris, meta["budget"], sx, sy, sz, len(objs)))
    # layout de apresentacao
    rows = []
    for ri, (title, names) in enumerate(ROWS):
        gap = 1.6 if ri else 3.0
        widths = [max(built[n][2][0], built[n][2][1]) for n in names]
        total = sum(widths) + gap * (len(names) - 1)
        x = -total / 2
        row_y = ri * 90.0
        hmax = max(built[n][2][2] for n in names)
        for n, w in zip(names, widths):
            objs, b, size = built[n]
            cx, cy = (b[0] + b[1]) / 2, (b[2] + b[3]) / 2
            if n.startswith("palmeira"):  # palmeira: centraliza no tronco/copa, nao na base
                cx = cx
            for o in objs:
                o.location = (x + w / 2 - cx, row_y - cy, 0.0)
            x += w + gap
        rows.append({"title": title, "y": row_y, "span": total, "h": hmax, "names": names})
    scene["layout_rows"] = json.dumps(rows)
    with open(OUT_MANIFEST, "w", encoding="utf-8") as fh:
        json.dump(manifest, fh, indent=2, ensure_ascii=False)
    bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND)
    print("BUILD OK; tons novos:", manifest["novosTons"])


def stage_render():
    import numpy as np

    scene = bpy.context.scene
    rows = json.loads(scene["layout_rows"])
    res_y = [500, 250, 250]
    # chao, luz, mundo (uma vez)
    for o in [o for o in bpy.data.objects if o.name.startswith("_pres_")]:
        bpy.data.objects.remove(o)
    mesh = bpy.data.meshes.new("_pres_ground")
    s = 400.0
    mesh.from_pydata([(-s, -s, -0.02), (s, -s, -0.02), (s, s, -0.02), (-s, s, -0.02)], [], [(0, 1, 2, 3)])
    ground = bpy.data.objects.new("_pres_ground", mesh)
    scene.collection.objects.link(ground)
    gm = bpy.data.materials.new("_pres_ground_mat")
    gm.use_nodes = True
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.80, 0.74, 0.60, 1)
    gm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
    ground.data.materials.append(gm)
    sun_data = bpy.data.lights.new("_pres_sun", "SUN")
    sun_data.energy = 4.0
    sun_data.color = (1.0, 0.88, 0.70)
    sun_data.angle = 0.1
    sun = bpy.data.objects.new("_pres_sun", sun_data)
    sun.rotation_euler = (math.radians(52), 0, math.radians(-35))
    scene.collection.objects.link(sun)
    world = bpy.data.worlds.new("_pres_world")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.94, 0.90, 0.80, 1)
    bg.inputs["Strength"].default_value = 0.9
    scene.world = world
    cam_data = bpy.data.cameras.new("_pres_cam")
    cam_data.type = "ORTHO"
    cam_data.clip_end = 600
    cam = bpy.data.objects.new("_pres_cam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    r = scene.render
    r.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "Standard"
    r.image_settings.file_format = "PNG"
    r.resolution_percentage = 100
    elev = math.radians(20)
    paths = []
    for i, row in enumerate(rows):
        ry = res_y[i]
        r.resolution_x, r.resolution_y = 1600, ry
        ortho = max(row["span"] * 1.06, row["h"] * 1.3 * 1600 / ry)
        cam_data.ortho_scale = ortho
        target = Vector((0, row["y"], row["h"] * 0.46))
        d = Vector((0, -math.cos(elev), math.sin(elev)))
        cam.location = target + d * 200
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        path = ROOT + "/references/_natureza_row%d.png" % i
        r.filepath = path
        bpy.ops.render.render(write_still=True)
        paths.append(path)
        print("render linha", i, "ok")
    imgs = [bpy.data.images.load(p) for p in paths]
    arrs = [np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4) for im in imgs]
    full = np.concatenate(arrs[::-1], axis=0)  # origem embaixo: ultima linha primeiro
    out = bpy.data.images.new("natureza_biblioteca", 1600, full.shape[0], alpha=False)
    out.pixels = full.reshape(-1).tolist()
    out.filepath_raw = OUT_PNG
    out.file_format = "PNG"
    out.save()
    for p in paths:
        os.remove(p)
    print("IMAGEM", OUT_PNG, full.shape)


def stage_validate():
    for name in ("palmeira_v2", "veio_cobre", "rocha_c"):
        L.reset_scene()
        bpy.ops.import_scene.fbx(filepath=ROOT + "/exports/%s.fbx" % name)
        objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        bpy.context.view_layer.update()
        wc = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
        dims = [max(p[i] for p in wc) - min(p[i] for p in wc) for i in range(3)]
        o = objs[0]
        print(name, "objetos", len(objs), [x.name for x in objs][:4], "dim mundo (x,y,z Blender) %.2f %.2f %.2f" % tuple(dims),
              "escala obj", tuple(round(v, 3) for v in o.scale), "rot(graus)", tuple(round(math.degrees(v), 1) for v in o.rotation_euler),
              "minZ mundo %.3f" % min(p[2] for p in wc))


if "build" in STAGES:
    stage_build()
if "render" in STAGES:
    stage_render()
if "validate" in STAGES:
    stage_validate()
