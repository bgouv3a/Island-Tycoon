"""Biblioteca de arte 2.0 do Island Tycoon: construcoes, maquinas e decoracoes (vila tropical artesanal).

Roda no Blender em segundo plano (MCP execute_code, cwd = raiz do projeto ou ISLAND_ASSETS_DIR).
STAGES (definir antes; padrao tudo): "build" (gera, exporta FBX, manifesto, layout, .blend), "render", "validate".
Usa arte2_lib.py e natureza_lib.py (mesma pasta). 1 unidade = 1 stud; frente = -Y no Blender (= -Z no Roblox).
"""

import importlib
import json
import math
import os
import random
import sys

import bpy
from mathutils import Vector

SRC = os.path.join(os.environ.get("ISLAND_ASSETS_DIR", os.path.join(os.getcwd(), "assets")), "source")
if SRC not in sys.path:
    sys.path.insert(0, SRC)
import natureza_lib as NL  # noqa: E402
import arte2_lib as L  # noqa: E402

importlib.reload(NL)
importlib.reload(L)
from arte2_lib import (barrel, box, crate, disc_x, extrude, fruit, gable_end, gable_roof, lamp_head, loft,  # noqa: E402
                       octagon_slab, pennant, pillar, plank_wall, sack, slab_between, stone_row, thatch_roof, tube,
                       wheel_x, blob)

ROOT = L.ROOT
OUT_BLEND = ROOT + "/source/arte2_biblioteca.blend"
OUT_MANIFEST = ROOT + "/exports/arte2_manifesto.json"
OUT_PNG = ROOT + "/references/arte2_biblioteca.png"
STAGES = globals().get("STAGES", ("build", "render", "validate"))

ROWS = [
    ("Lote A - maquinas (nivel 1 | nivel maximo)",
     [("serraria", 1), ("serraria", 5), ("pedreira", 1), ("pedreira", 4), ("carpintaria", 1), ("carpintaria", 3)]),
    ("Lote A - construcoes", [("cabana", 0), ("mercado", 0), ("armazem", 0), ("loja", 0), ("capitania", 0), ("farol", 0),
                              ("pier_modulo", 0), ("placa_expansao", 0)]),
    ("Lote B - decoracoes", [(n, 0) for n in ("barril", "caixote", "caixote_aberto", "lanterna_poste", "lanterna_mesa", "rolo_corda",
                                              "banco", "placa_madeira", "ferramentas", "pilha_tabuas", "saco", "rede_pesca")]),
]


def R(seed):
    return random.Random(seed)


def rock_fn(nz, cz, n=None):
    return "RockLight" if nz > 0.55 else ("Rock" if nz > -0.2 else "RockDark")


# ======================================================================= LOTE B (decoracoes)
def d_barril(a):
    barrel(a, (0, 0, 0), 1.0)


def d_caixote(a):
    crate(a, (0, 0, 0), 2.0, rot=0.06)
    box(a, "Diagonal", "PlankDark", (0.0, -1.03, 1.0), (0.16, 0.08, 2.3), rot=(0, 0.75, 0.06))


def d_caixote_aberto(a):
    r = R(11)
    s, h, t = 2.2, 1.3, 0.16
    box(a, "Fundo", "PlankDark", (0, 0, 0.1), (s, s, 0.2))
    for sx in (-1, 1):
        box(a, "Parede", "Plank", (sx * (s / 2 - t / 2), 0, h / 2 + 0.1), (t, s, h), bottom=False)
    for sy in (-1, 1):
        box(a, "Parede", "PlankLight", (0, sy * (s / 2 - t / 2), h / 2 + 0.1), (s - 2 * t, t, h), bottom=False)
    for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        box(a, "Quina", "PlankDark", (dx * (s / 2 - 0.1), dy * (s / 2 - 0.1), h / 2 + 0.12), (0.22, 0.22, h + 0.05))
    roles = ["FruitRed", "FlowerOrange", "FlowerYellow", "FruitRed", "Leaf", "FlowerOrange", "FruitRed"]
    pos = [(-0.55, -0.45, 1.45), (0.5, -0.4, 1.5), (0.0, 0.1, 1.7), (-0.5, 0.5, 1.45), (0.6, 0.55, 1.4), (-0.05, -0.6, 1.3), (0.05, 0.6, 1.2)]
    for role, p in zip(roles, pos):
        fruit(a, p, 0.46, role)
    fruit(a, (0.0, -0.05, 1.15), 0.5, "FlowerYellow")


def d_lanterna_poste(a):
    r = R(12)
    pillar(a, "Poste", "Amarra", "TrunkDark", "RopeFiber", 0, 0, 0, 4.2, r=0.26, lean=(0.05, 0.0), ropes=(0.3, 0.6))
    box(a, "Braco", "PlankDark", (0.65, 0.0, 4.0), (1.4, 0.22, 0.22), rot=(0, 0, 0))
    box(a, "Escora", "PlankDark", (0.35, 0.0, 3.5), (0.9, 0.16, 0.16), rot=(0, -0.7, 0))
    tube(a, "Corrente", "IronDark", (1.2, 0, 3.85), (1.2, 0, 3.55), 0.04, 0.04, sides=4)
    lamp_head(a, (1.2, 0, 2.55), 1.0)
    sphere_cap = (0.05, 0, 4.25)
    blob(a, "Topo", "Gold", center=sphere_cap, radii=(0.22, 0.22, 0.22), subdiv=1)


def d_lanterna_mesa(a):
    loft(a, "Base", "PlankDark", [(0, 0, 0, 0.62, 0.62), (0, 0, 0.18, 0.55, 0.55)], sides=8)
    lamp_head(a, (0, 0, 0.18), 0.9, prefix="Lamp")
    tube(a, "Alca", "IronDark", (0, 0, 1.3), (0, 0, 1.55), 0.05, 0.05, sides=4)
    blob(a, "Alca", "IronDark", center=(0, 0, 1.62), radii=(0.18, 0.04, 0.12), subdiv=1)


def d_rolo_corda(a):
    r = R(14)
    loft(a, "Rolo", "RopeFiber", [(0, 0, 0, 0.82, 0.82), (0, 0, 0.18, 0.95, 0.95), (0, 0, 0.5, 0.95, 0.95), (0, 0, 0.7, 0.8, 0.8)], sides=10, rot=0.1)
    loft(a, "Miolo", "DirtDark", [(0, 0, 0.05, 0.34, 0.34), (0, 0, 0.72, 0.34, 0.34)], sides=8, cap_bot=False)
    for z in (0.28, 0.52):
        tube(a, "Fiada", "RopeFiber", (0, 0, z - 0.04), (0, 0, z + 0.04), 1.0, 1.0, sides=10, cap_top=True)
    tube(a, "PontaCorda", "RopeFiber", (0.95, 0.1, 0.12), (1.9, 0.8, 0.12), 0.1, 0.07, sides=4)
    tube(a, "PontaCorda", "RopeFiber", (1.9, 0.8, 0.12), (2.4, 0.5, 0.1), 0.07, 0.05, sides=4)


def d_banco(a):
    r = R(15)
    for i, y in enumerate((-0.42, 0.42)):
        box(a, "Assento", "Plank" if i == 0 else "PlankLight", (0, y, 1.45), (3.4, 0.76, 0.2), rot=(0, 0, r.uniform(-0.01, 0.01)))
    for x in (-1.4, 1.4):
        for y in (-0.5, 0.5):
            box(a, "Perna", "PlankDark", (x, y, 0.72), (0.28, 0.28, 1.45), rot=(0.06 * (1 if y > 0 else -1), 0, 0))
    box(a, "Travessa", "PlankDark", (0, 0, 0.55), (3.0, 0.15, 0.15))
    for y in (0.62,):
        box(a, "Encosto", "Plank", (0, y + 0.05, 2.15), (3.3, 0.18, 0.5), rot=(-0.12, 0, 0))
    for x in (-1.4, 1.4):
        box(a, "Montante", "PlankDark", (x, 0.7, 1.9), (0.22, 0.2, 0.95), rot=(-0.12, 0, 0))


def d_placa_madeira(a):
    pillar(a, "Poste", "Amarra", "TrunkDark", "RopeFiber", 0, 0, 0, 3.4, r=0.24, lean=(0.04, 0), ropes=(0.8,))
    box(a, "Tabua", "Plank", (0.05, -0.28, 2.55), (2.6, 0.22, 1.1), rot=(0, 0, 0.04))
    prof = [(0, 0), (1.9, 0), (2.5, 0.35), (1.9, 0.7), (0, 0.7)]
    extrude(a, "Seta", "PlankLight", prof, (-0.9, -0.5, 1.2), (1, 0, 0), (0, 0, 1), (0, 1, 0), 0.18)
    box(a, "Moldura", "PlankDark", (0.05, -0.4, 3.12), (2.7, 0.1, 0.1), rot=(0, 0, 0.04))
    box(a, "Moldura", "PlankDark", (0.05, -0.4, 1.98), (2.7, 0.1, 0.1), rot=(0, 0, 0.04))


def d_ferramentas(a):
    loft(a, "Toco", "Trunk", [(0, 0, 0, 1.0, 0.9), (0, 0, 0.9, 0.85, 0.8)], sides=8, rot=0.2)
    tube(a, "TocoTopo", "TrunkDark", (0, 0, 0.88), (0, 0, 0.94), 0.8, 0.8, sides=8)
    # machado apoiado no toco
    tube(a, "CaboMachado", "Plank", (-0.2, 0.0, 0.9), (-0.9, -0.1, 3.4), 0.12, 0.1, sides=5)
    box(a, "CabecaMachado", "Metal", (-1.0, -0.1, 3.2), (0.18, 0.9, 0.8), rot=(0, 0.25, 0), taper=(1, 1.0))
    box(a, "GumeMachado", "MetalDark", (-1.0, -0.1, 2.8), (0.12, 0.9, 0.2), rot=(0, 0.25, 0))
    # pa apoiada
    tube(a, "CaboPa", "Plank", (0.4, 0.2, 0.9), (1.2, 0.35, 3.3), 0.1, 0.1, sides=5)
    box(a, "PuxadorPa", "PlankDark", (1.2, 0.35, 3.35), (0.5, 0.14, 0.14), rot=(0, 0, 0.1))
    box(a, "LaminaPa", "Metal", (0.2, 0.18, 0.4), (0.7, 0.18, 0.95), rot=(0.0, -0.3, 0.0), taper=(0.7, 1.0))


def d_pilha_tabuas(a):
    r = R(17)
    for i in range(4):
        for j in range(3):
            box(a, "Tabua", "PlankLight" if (i + j) % 2 else "Plank", (r.uniform(-0.08, 0.08), (j - 1) * 0.5, 0.16 + i * 0.3),
                (3.4 + r.uniform(-0.1, 0.1), 0.46, 0.26), rot=(0, 0, r.uniform(-0.02, 0.02)))
    for x in (-1.2, 1.2):
        box(a, "Calco", "PlankDark", (x, 0, 1.45), (0.3, 1.6, 0.2))
    for j in range(2):
        box(a, "TabuaTopo", "PlankLight", (0.2, -0.3 + j * 0.6, 1.64), (2.6, 0.46, 0.2), rot=(0, 0, 0.05))


def d_saco(a):
    sack(a, (0, 0, 0), 1.0)


def d_rede_pesca(a):
    r = R(19)
    for x in (-2.0, 2.0):
        pillar(a, "Poste", "Amarra", "TrunkDark", "RopeFiber", x, 0, 0, 3.6, r=0.22, lean=(-x * 0.04, 0), ropes=(0.85,))
    nx, nz = 8, 4
    for i in range(nx):
        for j in range(nz):
            if (i + j) % 2:
                continue
            def pt(ii, jj):
                u = ii / nx
                x = -2.0 + 4.0 * u
                z = 3.3 - jj * 0.62 - math.sin(u * math.pi) * (-0.1 * jj)
                y = 0.18 * math.sin(u * math.pi) * jj * 0.5
                return Vector((x, y, z - 0.35 * math.sin(u * math.pi) * (jj / nz)))
            q = [pt(i, j), pt(i + 1, j), pt(i + 1, j + 1), pt(i, j + 1)]
            a.poly("Rede", "RopeFiber", q)
            a.poly("Rede", "RopeFiber", q[::-1])
    tube(a, "Corda", "RopeFiber", (-2.0, 0, 3.3), (2.0, 0, 3.15), 0.07, 0.07, sides=4)
    for k in range(4):
        blob(a, "Boia", "BuoyRed", center=(-1.4 + k * 0.95, 0.0, 3.0), radii=(0.24, 0.24, 0.24), subdiv=1)
    for x in (-1.5, 0, 1.5):
        blob(a, "Peso", "MetalDark", center=(x, 0.1, 1.2), radii=(0.12, 0.12, 0.12), subdiv=1)


# ======================================================================= LOTE A - construcoes
def gable_roof_y(a, g_main, r_main, g_trim, r_trim, half_span, z_eave, rise, y_front, y_back, thick=0.35, ov=0.45, ribs=8):
    """Telhado de duas aguas com a cumeeira ao longo de Y (empena voltada para a frente -Y), telha em fiadas."""
    zr = z_eave + rise
    depth = y_back - y_front
    yc = (y_front + y_back) / 2
    for side in (-1, 1):
        lo = Vector((side * half_span, z_eave))
        hi = Vector((0.0, zr))
        d = (hi - lo).normalized()
        lo2, hi2 = lo - d * ov, hi + d * 0.12
        length = (hi2 - lo2).length
        mid = (lo2 + hi2) / 2
        th = -math.atan2(d.y, d.x)
        box(a, g_main, r_main, (mid.x, yc, mid.y), (length, depth, thick), rot=(0, th, 0))
        up = Vector((side * abs(d.y), abs(d.x)))  # normal que aponta para cima/fora
        for i in range(ribs):
            u = (i + 0.5) / ribs
            c = lo2 + (hi2 - lo2) * u + up * (thick / 2 + 0.05)
            box(a, g_trim, r_trim, (c.x, yc, c.y), (0.26, depth * 0.985, 0.14), rot=(0, th, 0), bottom=False)
    prof = [(-0.34, 0.0), (0.34, 0.0), (0.0, 0.36)]
    extrude(a, g_trim, r_trim, prof, (0, y_front - 0.1, zr + thick / 2 - 0.02), (1, 0, 0), (0, 0, 1), (0, 1, 0), depth + 0.2)


def cabana(a):
    r = R(21)
    # base (porta da frente em -Y) e fundacao de pedra
    octagon_slab(a, "Base", "StonePlaza", (0, -0.4), 8.8, 9.2, 0.4, cut=1.0)
    stone_row(a, "Fundacao", ["StoneEdge", "Rock"],
              [(-3.4, -4.5), (-4.1, -3.8), (-4.1, 3.3), (-3.7, 3.8), (3.7, 3.8), (4.1, 3.3), (4.1, -3.8), (3.4, -4.5)],
              r, size=(0.5, 0.42, 0.26), spacing=1.25, z=0.3)
    # paredes de creme + empenas (frontal visivel)
    box(a, "Parede", "Cream", (0, 0, 2.15), (6.4, 5.4, 3.5), rot=(0, 0, 0.01), taper=(0.99, 0.99))
    prof = [(-3.3, 3.9), (3.3, 3.9), (0.0, 6.25)]
    extrude(a, "Empena", "Cream", prof, (0, -2.7, 0), (1, 0, 0), (0, 0, 1), (0, 1, 0), 0.25)
    extrude(a, "Empena", "Cream", prof, (0, 2.45, 0), (1, 0, 0), (0, 0, 1), (0, 1, 0), 0.25)
    for sx in (-1, 1):
        for sy in (-1, 1):
            pillar(a, "Pilar", "Amarra", "Plank", "RopeFiber", sx * 3.25, sy * 2.75, 0.3, 3.95, r=0.28, lean=(-sx * 0.03, -sy * 0.03), ropes=(0.9,))
    # telhado de duas aguas, cumeeira para a frente, beiral generoso na frente (cobre a varanda)
    gable_roof_y(a, "Telhado", "Terracotta", "Telha", "TerracottaDark", 3.6, 3.9, 2.6, -4.9, 3.1, thick=0.35, ov=0.5, ribs=8)
    # tesoura aparente na frente sob a empena
    box(a, "Viga", "PlankDark", (0, -3.0, 3.85), (7.0, 0.28, 0.28))
    box(a, "Viga", "PlankDark", (0, -3.0, 4.7), (0.24, 0.24, 1.7))
    # janela do oitao
    box(a, "MolduraOitao", "PlankDark", (0, -2.82, 5.0), (1.35, 0.1, 1.35))
    box(a, "JanelaOitao", "Window", (0, -2.9, 5.0), (1.0, 0.1, 1.0))
    box(a, "MolduraOitao", "PlankDark", (0, -2.95, 5.0), (1.2, 0.06, 0.12))
    box(a, "MolduraOitao", "PlankDark", (0, -2.95, 5.0), (0.12, 0.06, 1.2))
    # porta e janelas na frente (-Y)
    box(a, "Porta", "Door", (0, -2.76, 1.85), (1.4, 0.14, 2.9))
    box(a, "Batente", "PlankDark", (-0.85, -2.8, 1.9), (0.25, 0.2, 3.1))
    box(a, "Batente", "PlankDark", (0.85, -2.8, 1.9), (0.25, 0.2, 3.1))
    box(a, "Batente", "PlankDark", (0, -2.8, 3.45), (2.0, 0.2, 0.25))
    for sx in (-1, 1):
        x = sx * 2.2
        box(a, "Janela", "Window", (x, -2.74, 2.7), (1.1, 0.1, 1.0))
        box(a, "Peitoril", "PlankDark", (x, -2.82, 2.12), (1.5, 0.22, 0.12))
        for side in (-1, 1):
            xs = x + side * 0.84
            box(a, "Persiana", "TerracottaDark", (xs, -2.8, 2.7), (0.4, 0.1, 1.2))
            for k in range(3):
                box(a, "Veneziana", "Terracotta", (xs, -2.87, 2.35 + k * 0.35), (0.36, 0.06, 0.12))
        box(a, "Jardineira", "Plank", (x, -3.0, 1.82), (1.5, 0.4, 0.34))
        for k, role in enumerate(("FlowerPink", "FlowerYellow")):
            blob(a, "Flor", role, center=(x - 0.3 + k * 0.6, -3.0, 2.2), radii=(0.22, 0.22, 0.22), subdiv=1)
        blob(a, "Folha", "Leaf", center=(x, -3.0, 2.06), radii=(0.7, 0.2, 0.14), subdiv=1)
    box(a, "Janela", "Window", (-3.24, 0.4, 2.7), (0.1, 1.1, 1.0))
    box(a, "Persiana", "TerracottaDark", (-3.3, -0.4, 2.7), (0.12, 0.38, 1.15))
    box(a, "Persiana", "TerracottaDark", (-3.3, 1.2, 2.7), (0.12, 0.38, 1.15))
    # varanda com pilares sob o beiral
    box(a, "Varanda", "PlankLight", (0, -3.7, 0.5), (6.8, 2.0, 0.2), rot=(0, 0, 0.008))
    box(a, "Degrau", "StonePlaza", (0, -4.85, 0.42), (2.6, 0.5, 0.2))
    for sx in (-1, 1):
        for xx in (3.0, 1.25):
            pillar(a, "Pilar", "Amarra", "Plank", "RopeFiber", sx * xx, -4.45, 0.45, 3.85, r=0.26, lean=(0, 0), ropes=(0.88,))
    box(a, "Viga", "PlankDark", (0, -4.45, 3.75), (6.9, 0.3, 0.3))
    # jardineiras com flores na frente da varanda
    for sx in (-1, 1):
        x = sx * 2.1
        box(a, "Jardineira", "Plank", (x, -4.45, 0.95), (1.5, 0.4, 0.5))
        for k, role in enumerate(("FlowerYellow", "FlowerPink", "FlowerYellow")):
            blob(a, "Flor", role, center=(x - 0.5 + k * 0.5, -4.45, 1.38), radii=(0.24, 0.24, 0.24), subdiv=1)
        blob(a, "Folha", "Leaf", center=(x, -4.45, 1.28), radii=(0.7, 0.22, 0.16), subdiv=1)
    # chamine de pedra atravessando a agua direita
    box(a, "Chamine", "RockLight", (2.1, 0.9, 5.9), (0.95, 0.95, 2.4), rot=(0, 0.0, 0.1), taper=(0.88, 0.88))
    box(a, "ChamineTopo", "RockDark", (2.1, 0.9, 7.15), (1.2, 1.2, 0.2), rot=(0, 0, 0.1))
    # arbustos com flores nos cantos da frente
    for sx in (-1, 1):
        blob(a, "Arbusto", lambda nz, cz, n=None: "LeafLight" if nz > 0.4 else "Leaf", center=(sx * 4.0, -4.1, 0.9), radii=(0.7, 0.7, 0.65),
             subdiv=2, jitter=0.1, rng=r, flat_z=0.3)
        for k in range(2):
            ang = r.uniform(0, 6.28)
            fruit(a, (sx * 4.0 + math.cos(ang) * 0.5, -4.1 + math.sin(ang) * 0.5 - 0.15, 1.1 + r.uniform(-0.1, 0.3)), 0.2,
                  ("FlowerPink", "FlowerYellow")[k % 2], group="Flor")


def mercado(a):
    r = R(22)
    octagon_slab(a, "Base", "StonePlaza", (0, 0), 7.6, 5.8, 0.25, cut=0.8)
    for sx in (-1, 1):
        pillar(a, "Pilar", "Amarra", "Trunk", "RopeFiber", sx * 3.1, -2.3, 0.25, 4.2, r=0.28, lean=(-sx * 0.05, 0.0), ropes=(0.88, 0.4))
        pillar(a, "Pilar", "Amarra", "Trunk", "RopeFiber", sx * 3.1, 2.1, 0.25, 5.2, r=0.28, lean=(-sx * 0.05, 0.0), ropes=(0.9, 0.4))
    box(a, "Viga", "PlankDark", (0, -2.3, 4.15), (6.9, 0.32, 0.3))
    box(a, "Viga", "PlankDark", (0, 2.1, 5.1), (6.9, 0.32, 0.3))
    # toldo listrado: 8 faixas inclinadas (alto atras, baixo na frente)
    n = 8
    w = 7.6 / n
    for i in range(n):
        role = "Awning" if i % 2 == 0 else "Cream"
        slab_between(a, "Toldo", role, -3.8 + i * w, -3.8 + (i + 1) * w, (-3.1, 3.95), (2.4, 5.2), 0.14, ext_low=0.2, ext_high=0.1)
        # franja serrilhada da frente
        x0 = -3.8 + i * w
        a.poly("Franja", role, [Vector((x0, -3.16, 3.95)), Vector((x0 + w, -3.16, 3.95)), Vector((x0 + w / 2, -3.3, 3.45))])
        a.poly("Franja", role, [Vector((x0 + w, -3.16, 3.95)), Vector((x0, -3.16, 3.95)), Vector((x0 + w / 2, -3.3, 3.45))])
    box(a, "Letreiro", "Gold", (0, -3.28, 3.0), (3.4, 0.14, 0.7), rot=(0, 0, -0.015))
    box(a, "MolduraLetreiro", "PlankDark", (0, -3.22, 3.0), (3.7, 0.1, 0.95))
    # balcao (contrato: Counter, uma cor, na frente)
    box(a, "Counter", "Plank", (0, -1.6, 1.2), (6.2, 1.3, 2.0), rot=(0, 0, 0.0))
    box(a, "Counter", "Plank", (0, -1.7, 2.3), (6.8, 1.7, 0.26), rot=(0, 0, 0.0))
    box(a, "FaixaBalcao", "PlankDark", (0, -2.31, 1.6), (6.0, 0.12, 0.35))
    # mercadorias no balcao
    crate(a, (-2.3, -1.7, 2.43), 1.1, rot=0.1, prefix="CaixaFruta")
    for p, role in (((-2.5, -1.8, 3.6), "FruitRed"), ((-2.1, -1.6, 3.6), "FlowerOrange"), ((-2.3, -1.7, 3.85), "FruitRed")):
        fruit(a, p, 0.26, role)
    loft(a, "Cesta", "PlankLight", [(0.4, -1.7, 2.43, 0.5, 0.5), (0.4, -1.7, 2.9, 0.62, 0.62), (0.4, -1.7, 3.0, 0.6, 0.6)], sides=8)
    for p, role in (((0.3, -1.7, 3.1), "FlowerYellow"), ((0.55, -1.65, 3.15), "FlowerYellow"), ((0.4, -1.8, 3.3), "FlowerOrange")):
        fruit(a, p, 0.26, role)
    sack(a, (2.4, -1.7, 2.43), 0.6)
    # fundos: prateleira, barril, sacos
    box(a, "Prateleira", "PlankDark", (0, 2.5, 2.2), (5.2, 0.8, 0.18))
    box(a, "Prateleira", "PlankDark", (0, 2.5, 3.5), (5.2, 0.8, 0.18))
    for x in (-2.4, 2.4):
        box(a, "Montante", "PlankDark", (x, 2.5, 2.4), (0.2, 0.7, 2.6))
    for k, role in enumerate(("FlowerYellow", "FruitRed", "Leaf", "FlowerOrange", "FruitRed")):
        fruit(a, (-2.0 + k * 1.0, 2.5, 2.5), 0.3, role)
    barrel(a, (3.05, 1.2, 0.25), 0.9)
    sack(a, (-3.0, 1.0, 0.25), 0.8)
    sack(a, (-2.2, 1.5, 0.25), 0.7)


def armazem(a):
    r = R(23)
    octagon_slab(a, "Base", "StonePlaza", (0, 0), 12.6, 9.2, 0.35, cut=1.0)
    stone_row(a, "Fundacao", ["StoneEdge", "Rock"], [(-5.0, -3.8), (5.0, -3.8), (5.5, -3.2), (5.5, 3.2), (5.0, 3.8), (-5.0, 3.8), (-5.5, 3.2), (-5.5, -3.2), (-5.0, -3.8)],
              r, size=(0.55, 0.45, 0.3), spacing=1.5, z=0.3)
    z0, z1 = 0.35, 4.0
    plank_wall(a, "Parede", ["Cream", "Wall"], (-4.8, -3.55), (4.8, -3.55), z0, z1, 16, r)
    plank_wall(a, "Parede", ["Cream", "Wall"], (-4.8, 3.55), (4.8, 3.55), z0, z1, 16, r)
    plank_wall(a, "Parede", ["Cream", "Wall"], (-4.8, -3.55), (-4.8, 3.55), z0, z1, 10, r)
    plank_wall(a, "Parede", ["Cream", "Wall"], (4.8, -3.55), (4.8, 3.55), z0, z1, 10, r)
    for sx in (-1, 1):
        for sy in (-1, 1):
            pillar(a, "Pilar", "Amarra", "PlankDark", "RopeFiber", sx * 4.85, sy * 3.6, 0.3, 4.2, r=0.34, lean=(0, 0), ropes=(0.88,))
    for x in (-2.4, 0.0, 2.4):
        pillar(a, "Pilar", "Amarra", "PlankDark", "RopeFiber", x, -3.65, 0.3, 4.0, r=0.2, ropes=(0.85,))
    box(a, "Viga", "PlankDark", (0, -3.7, 4.15), (10.4, 0.3, 0.32))
    gable_roof(a, "Telhado", "TealDark", "Telha", "Awning", -4.9, 4.9, 0, 3.7, 4.2, 2.3, thick=0.4, ov=1.4, ov_side=0.75, tile=True, ribs=9)
    box(a, "Friso", "Gold", (0, 0, 6.85), (10.9, 0.3, 0.14), rot=(0, 0, 0))
    for sx in (-1, 1):
        gable_end(a, "Empena", "Cream", sx * 4.95 - 0.1, 0, 3.6, 4.2, 2.1)
    # porta dupla (frente) com ferragem dourada
    for sx in (-1, 1):
        box(a, "Porta", "TealDark", (sx * 0.85, -3.7, 2.1), (1.65, 0.14, 3.4), rot=(0, 0, sx * 0.0))
        box(a, "Ferragem", "Gold", (sx * 0.2, -3.8, 2.0), (0.14, 0.1, 0.5))
    box(a, "Batente", "PlankDark", (0, -3.72, 3.95), (3.7, 0.2, 0.3))
    box(a, "Batente", "PlankDark", (-1.9, -3.72, 2.1), (0.3, 0.2, 3.6))
    box(a, "Batente", "PlankDark", (1.9, -3.72, 2.1), (0.3, 0.2, 3.6))
    # janela do oitao e caixote de carga
    box(a, "Janela", "Window", (0, -3.65, 5.0), (1.0, 0.1, 0.9))
    box(a, "Janela", "Window", (-4.95, 0, 4.9), (0.1, 1.0, 0.9))
    box(a, "Janela", "Window", (4.95, 0, 4.9), (0.1, 1.0, 0.9))
    box(a, "Guincho", "PlankDark", (0, -4.3, 5.7), (0.2, 1.2, 0.2))
    tube(a, "Corda", "RopeFiber", (0, -4.7, 5.6), (0, -4.7, 4.2), 0.05, 0.05, sides=4)
    # toldo da porta
    n = 6
    w = 4.8 / n
    for i in range(n):
        role = "Awning" if i % 2 == 0 else "Cream"
        slab_between(a, "Toldo", role, -2.4 + i * w, -2.4 + (i + 1) * w, (-3.85, 4.25), (-5.0, 3.55), 0.12)
    # cargas na frente
    crate(a, (3.6, -4.9, 0.35), 1.5, rot=0.1)
    crate(a, (5.2, -4.5, 0.35), 1.5, rot=-0.05)
    crate(a, (4.3, -4.8, 1.85), 1.3, rot=0.3)
    barrel(a, (-3.6, -4.9, 0.35), 0.85)
    barrel(a, (-4.8, -4.4, 0.35), 0.85)
    sack(a, (-2.4, -4.8, 0.35), 0.7)
    sack(a, (-1.8, -5.1, 0.35), 0.65)
    lamp_head(a, (-2.4, -3.9, 3.0), 0.8)
    lamp_head(a, (2.4, -3.9, 3.0), 0.8)


def loja(a):
    r = R(24)
    octagon_slab(a, "Base", "StonePlaza", (0, 0), 9.6, 7.8, 0.35, cut=1.0)
    plank_wall(a, "Parede", ["Cream", "Wall"], (-4.0, -3.0), (4.0, -3.0), 0.35, 4.6, 14, r)
    plank_wall(a, "Parede", ["Cream", "Wall"], (-4.0, 3.0), (4.0, 3.0), 0.35, 4.6, 14, r)
    plank_wall(a, "Parede", ["Cream", "Wall"], (-4.0, -3.0), (-4.0, 3.0), 0.35, 4.6, 10, r)
    plank_wall(a, "Parede", ["Cream", "Wall"], (4.0, -3.0), (4.0, 3.0), 0.35, 4.6, 10, r)
    for sx in (-1, 1):
        for sy in (-1, 1):
            pillar(a, "Pilar", "Amarra", "PlankDark", "RopeFiber", sx * 4.05, sy * 3.05, 0.3, 4.8, r=0.3, ropes=(0.9, 0.25))
    # fachada falsa com platibanda escalonada
    box(a, "Platibanda", "Cream", (0, -3.05, 5.4), (8.8, 0.4, 1.7), rot=(0, 0, 0.0))
    box(a, "Platibanda", "Cream", (0, -3.05, 6.7), (4.0, 0.4, 0.9))
    box(a, "Platibanda", "Cream", (0, -3.05, 7.3), (1.6, 0.4, 0.35))
    box(a, "FrisoPlatibanda", "TealDark", (0, -3.28, 6.1), (8.9, 0.14, 0.2))
    box(a, "FrisoPlatibanda", "TealDark", (0, -3.28, 7.2), (4.2, 0.14, 0.18))
    box(a, "Letreiro", "Gold", (0, -3.32, 6.65), (3.2, 0.14, 0.7), rot=(0, 0, -0.02))
    box(a, "MolduraLetreiro", "PlankDark", (0, -3.27, 6.65), (3.5, 0.1, 0.95))
    # telhado de uma agua atras da fachada
    slab_between(a, "Telhado", "TealDark", -4.4, 4.4, (-2.6, 4.9), (3.6, 4.1), 0.4, ext_low=0.3, ext_high=0.6, rib_role="Awning", ribs=9, rib_w=0.3, rib_h=0.15)
    box(a, "CumeeiraLateral", "Gold", (0, -2.6, 5.15), (9.0, 0.3, 0.14))
    # janela de vitrine (esquerda) e porta (direita)
    box(a, "Vitrine", "Window", (-2.1, -3.0, 2.5), (3.0, 0.12, 1.7))
    for dx in (-3.7, -0.5):
        box(a, "Moldura", "TealDark", (dx + 0.0, -3.04, 2.5), (0.22, 0.2, 2.0))
    box(a, "Moldura", "TealDark", (-2.1, -3.04, 3.55), (3.4, 0.2, 0.22))
    box(a, "Moldura", "TealDark", (-2.1, -3.04, 1.45), (3.4, 0.2, 0.22))
    box(a, "Moldura", "TealDark", (-2.1, -3.04, 2.5), (0.12, 0.2, 1.8))
    box(a, "Peitoril", "PlankDark", (-2.1, -3.3, 1.35), (3.8, 0.55, 0.22))
    box(a, "Porta", "Door", (2.4, -3.04, 2.0), (1.5, 0.14, 3.0))
    box(a, "Batente", "TealDark", (1.55, -3.1, 2.1), (0.25, 0.2, 3.2))
    box(a, "Batente", "TealDark", (3.25, -3.1, 2.1), (0.25, 0.2, 3.2))
    box(a, "Batente", "TealDark", (2.4, -3.1, 3.7), (2.0, 0.2, 0.25))
    box(a, "Macaneta", "Gold", (2.9, -3.15, 1.9), (0.14, 0.14, 0.14))
    # toldo listrado
    n = 10
    w = 8.4 / n
    for i in range(n):
        role = "Awning" if i % 2 == 0 else "Cream"
        slab_between(a, "Toldo", role, -4.2 + i * w, -4.2 + (i + 1) * w, (-3.1, 4.25), (-4.6, 3.55), 0.12)
        x0 = -4.2 + i * w
        a.poly("Franja", role, [Vector((x0, -4.58, 3.55)), Vector((x0 + w, -4.58, 3.55)), Vector((x0 + w / 2, -4.72, 3.1))])
        a.poly("Franja", role, [Vector((x0 + w, -4.58, 3.55)), Vector((x0, -4.58, 3.55)), Vector((x0 + w / 2, -4.72, 3.1))])
    for sx in (-1, 1):
        pillar(a, "PostoToldo", "Amarra", "Trunk", "RopeFiber", sx * 4.1, -4.4, 0.35, 3.8, r=0.2, ropes=(0.8,))
    barrel(a, (3.4, -4.1, 0.35), 0.8)
    crate(a, (-4.7, -3.9, 0.35), 1.2, rot=0.2)
    blob(a, "Vaso", "Terracotta", center=(-3.5, -3.9, 0.8), radii=(0.5, 0.5, 0.45), subdiv=1, flat_z=0.35)
    for k, role in enumerate(("FlowerPink", "FlowerYellow", "FlowerPink")):
        fruit(a, (-3.7 + k * 0.25, -3.9 + (k % 2) * 0.15, 1.3), 0.22, role, group="Flor")
    lamp_head(a, (-0.8, -4.2, 2.3), 0.7)


def capitania(a):
    r = R(25)
    octagon_slab(a, "Base", "StonePlaza", (0, 0), 11.4, 9.6, 0.4, cut=1.2)
    stone_row(a, "Fundacao", ["StoneEdge", "Rock"], [(-4.4, -4.0), (4.4, -4.0), (5.0, -3.4), (5.0, 3.4), (4.4, 4.0), (-4.4, 4.0), (-5.0, 3.4), (-5.0, -3.4), (-4.4, -4.0)],
              r, size=(0.55, 0.45, 0.3), spacing=1.6, z=0.35)
    # andar terreo
    box(a, "Parede", "Cream", (0, 0, 2.5), (8.8, 7.0, 4.2), rot=(0, 0, 0.01), taper=(0.99, 0.99))
    for sx in (-1, 1):
        for sy in (-1, 1):
            pillar(a, "Pilar", "Amarra", "Plank", "RopeFiber", sx * 4.4, sy * 3.5, 0.35, 4.7, r=0.32, ropes=(0.9, 0.2))
    box(a, "Terraco", "PlankLight", (0, 0, 4.7), (9.6, 7.8, 0.3))
    # balaustrada
    pts = [(-4.7, -3.8), (4.7, -3.8), (4.7, 3.8), (-4.7, 3.8)]
    for x in (-4.2, -2.8, -1.4, 0, 1.4, 2.8, 4.2):
        box(a, "Balaustre", "PlankDark", (x, -3.8, 5.3), (0.16, 0.16, 0.9))
    for y in (-2.4, -1.0, 0.4, 1.8, 3.2):
        for sx in (-1, 1):
            box(a, "Balaustre", "PlankDark", (sx * 4.7, y, 5.3), (0.16, 0.16, 0.9))
    box(a, "Corrimao", "PlankLight", (0, -3.8, 5.8), (9.6, 0.24, 0.2))
    for sx in (-1, 1):
        box(a, "Corrimao", "PlankLight", (sx * 4.7, 0, 5.8), (0.24, 7.8, 0.2))
    # andar de cima
    box(a, "Cabine", "WorkshopWall", (0, 0.4, 6.4), (5.8, 4.6, 3.0), rot=(0, 0, 0.0), taper=(0.99, 0.99))
    for sx in (-1, 1):
        box(a, "CabineQuina", "WorkshopTrim", (sx * 2.9, -1.9, 6.4), (0.3, 0.3, 3.0))
    gable_roof(a, "Telhado", "TealDark", "Telha", "Awning", -2.9, 2.9, 0.4, 2.6, 7.9, 2.0, thick=0.38, ov=1.1, ov_side=0.7, tile=True, ribs=7)
    box(a, "Friso", "Gold", (0, 0.4, 10.0), (6.6, 0.28, 0.14))
    for sx in (-1, 1):
        gable_end(a, "Empena", "WorkshopWall", sx * 2.9 + (0.1 if sx < 0 else -0.3), 0.4, 2.5, 7.9, 1.8)
    # janelas redondas (escotilhas) e porta
    for x in (-1.6, 0, 1.6):
        blob(a, "Escotilha", "Window", center=(x, -1.9, 6.6), radii=(0.5, 0.08, 0.5), subdiv=1)
        blob(a, "AroEscotilha", "Gold", center=(x, -1.86, 6.6), radii=(0.62, 0.05, 0.62), subdiv=1)
    box(a, "Porta", "Door", (0, -3.55, 2.2), (1.8, 0.15, 3.2))
    box(a, "Batente", "TealDark", (-1.1, -3.6, 2.3), (0.28, 0.2, 3.4))
    box(a, "Batente", "TealDark", (1.1, -3.6, 2.3), (0.28, 0.2, 3.4))
    box(a, "Batente", "TealDark", (0, -3.6, 4.0), (2.5, 0.2, 0.28))
    for sx in (-1, 1):
        box(a, "Janela", "Window", (sx * 3.0, -3.52, 2.9), (1.3, 0.1, 1.2))
        box(a, "Persiana", "TealDark", (sx * 3.0 - 0.85, -3.58, 2.9), (0.4, 0.12, 1.35))
        box(a, "Persiana", "TealDark", (sx * 3.0 + 0.85, -3.58, 2.9), (0.4, 0.12, 1.35))
    box(a, "Letreiro", "Gold", (0, -3.7, 4.4), (3.2, 0.14, 0.6))
    for i in range(3):
        box(a, "Degrau", "StonePlaza", (0, -4.0 - i * 0.55, 0.5 - i * 0.12), (3.0 - i * 0.4, 0.55, 0.3))
    # torre de vigia na cumeeira
    box(a, "Torre", "Cream", (0, 0.4, 10.5), (2.0, 2.0, 1.4), taper=(0.96, 0.96))
    for sx in (-1, 1):
        box(a, "JanelaTorre", "Window", (sx * 1.02, 0.4, 10.6), (0.08, 0.8, 0.7))
    box(a, "JanelaTorre", "Window", (0, -0.62, 10.6), (0.8, 0.08, 0.7))
    NL.cone(a, "TorreTelhado", "TealDark", (0, 0.4, 11.2), (0, 0, 1), 1.7, 1.3, sides=4, rot=math.pi / 4)
    tube(a, "Mastro", "TrunkDark", (0, 0.4, 12.4), (0, 0.4, 15.0), 0.1, 0.07, sides=5)
    blob(a, "Pomo", "Gold", center=(0, 0.4, 15.1), radii=(0.18, 0.18, 0.18), subdiv=1)
    pennant(a, "Bandeira", "BuoyRed", (0, 0.4, 14.9), (1.7, 0.4, 14.9), drop=1.0)
    pennant(a, "Bandeira", "Awning", (0, 0.4, 14.2), (1.3, 0.4, 14.2), drop=0.7)
    # ancora de decoracao, barril e corda
    box(a, "Ancora", "IronDark", (-4.2, -4.6, 1.5), (0.26, 0.26, 2.6))
    box(a, "Ancora", "IronDark", (-4.2, -4.6, 2.5), (1.5, 0.26, 0.26))
    box(a, "Ancora", "IronDark", (-4.2, -4.6, 0.4), (1.5, 0.26, 0.26), rot=(0, 0, 0))
    box(a, "Ancora", "IronDark", (-4.9, -4.6, 0.7), (0.26, 0.26, 0.9), rot=(0, -0.5, 0))
    box(a, "Ancora", "IronDark", (-3.5, -4.6, 0.7), (0.26, 0.26, 0.9), rot=(0, 0.5, 0))
    barrel(a, (3.8, -4.9, 0.4), 0.85)
    sack(a, (4.8, -4.6, 0.4), 0.65)


def farol(a):
    r = R(26)
    loft(a, "Base", "StonePlaza", [(0, 0, 0, 4.4, 4.4), (0, 0, 0.45, 4.2, 4.2)], sides=12, rot=0.26)
    stone_row(a, "Rochedo", ["Rock", "StoneEdge"], [(2.6 * math.cos(t), 2.6 * math.sin(t) - 0.0) for t in [i * math.pi / 5 for i in range(11)]], r,
              size=(0.7, 0.6, 0.45), spacing=1.1, z=0.4)
    heights = [(0.45, 2.55), (3.3, 2.28), (6.0, 2.0), (8.6, 1.75), (11.1, 1.5)]
    roles = ["Cream", "TealDark", "Cream", "TealDark"]
    for i in range(4):
        z0, r0 = heights[i]
        z1, r1 = heights[i + 1]
        loft(a, "Torre", roles[i], [(0, 0, z0, r0, r0), (0, 0, z1, r1, r1)], sides=10, rot=0.15, cap_bot=(i == 0), cap_top=False)
    # porta e janelas
    box(a, "Porta", "Door", (0, -2.5, 1.8), (1.3, 0.2, 2.5), rot=(0, 0, 0))
    box(a, "Batente", "PlankDark", (-0.78, -2.55, 1.85), (0.2, 0.2, 2.8))
    box(a, "Batente", "PlankDark", (0.78, -2.55, 1.85), (0.2, 0.2, 2.8))
    box(a, "Batente", "PlankDark", (0, -2.55, 3.2), (1.8, 0.2, 0.22))
    for z, rr in ((5.2, 2.15), (7.8, 1.87)):
        box(a, "Janela", "Window", (0, -rr, z), (0.7, 0.14, 1.0))
    # galeria com balaustrada
    loft(a, "Galeria", "PlankDark", [(0, 0, 11.0, 2.4, 2.4), (0, 0, 11.35, 2.75, 2.75), (0, 0, 11.65, 2.75, 2.75)], sides=10, rot=0.15, cap_bot=True)
    n = 10
    for k in range(n):
        ang = 0.15 + 2 * math.pi * k / n
        box(a, "Balaustre", "IronDark", (math.cos(ang) * 2.6, math.sin(ang) * 2.6, 12.1), (0.14, 0.14, 0.9), rot=(0, 0, ang))
        ang2 = 0.15 + 2 * math.pi * (k + 0.5) / n
        box(a, "Corrimao", "IronDark", (math.cos(ang2) * 2.57, math.sin(ang2) * 2.57, 12.6), (0.14, 1.65, 0.14), rot=(0, 0, ang2))
    # sala da lanterna
    loft(a, "Vidro", "LampGlow", [(0, 0, 11.65, 1.45, 1.45), (0, 0, 13.45, 1.35, 1.35)], sides=8, rot=0.2, cap_bot=False, cap_top=False)
    for k in range(8):
        ang = 0.2 + 2 * math.pi * k / 8
        box(a, "Montante", "IronDark", (math.cos(ang) * 1.44, math.sin(ang) * 1.44, 12.55), (0.18, 0.18, 1.9), rot=(0, 0, ang))
    loft(a, "Aro", "IronDark", [(0, 0, 13.35, 1.55, 1.55), (0, 0, 13.65, 1.55, 1.55)], sides=8, rot=0.2, cap_bot=True)
    loft(a, "Cupula", "Terracotta", [(0, 0, 13.65, 1.7, 1.7), (0, 0, 14.4, 1.0, 1.0), (0, 0, 15.1, 0.18, 0.18)], sides=8, rot=0.2, cap_bot=True)
    blob(a, "Pomo", "Gold", center=(0, 0, 15.3), radii=(0.26, 0.26, 0.26), subdiv=1)
    blob(a, "Luz", "LampGlow", center=(0, 0, 12.5), radii=(0.5, 0.5, 0.5), subdiv=1)
    for sx in (-1, 1):
        box(a, "BancoPe", "PlankDark", (sx * 3.2, -3.0, 0.9), (0.9, 0.5, 0.35))


def pier_modulo(a):
    r = R(27)
    for x in (-1.45, 0.0, 1.45):
        box(a, "Base", "PlankDark", (x, 0, 0.62), (0.4, 6.0, 0.34))
    for y in (-2.2, 0.0, 2.2):
        box(a, "Base", "PlankDark", (0, y, 0.38), (3.9, 0.36, 0.28))
    for i in range(6):
        box(a, "Tabuas", "Plank" if i % 2 == 0 else "PlankLight", (r.uniform(-0.04, 0.04), -2.5 + i * 1.0, 0.9), (4.0, 0.9, 0.16),
            rot=(0, 0, r.uniform(-0.012, 0.012)))
    for sx in (-1, 1):
        for sy in (-1, 1):
            pillar(a, "Estaca", "Amarra", "TrunkDark", "RopeFiber", sx * 1.85, sy * 2.5, 0.0, 1.9, r=0.26, lean=(-sx * 0.02, 0), ropes=(0.9, 0.55))
        tube(a, "Corrimao", "RopeFiber", (sx * 1.85, -3.0, 1.6), (sx * 1.85, 3.0, 1.6), 0.07, 0.07, sides=4, cap_top=False)
    loft(a, "Cabeco", "IronDark", [(1.2, 1.2, 0.98, 0.26, 0.26), (1.2, 1.2, 1.3, 0.2, 0.2), (1.2, 1.2, 1.42, 0.34, 0.34)], sides=6)


def placa_expansao(a):
    r = R(28)
    for sx in (-1, 1):
        pillar(a, "Poste", "Amarra", "TrunkDark", "RopeFiber", sx * 2.5, 0.2, 0.0, 5.4, r=0.3, lean=(-sx * 0.05, 0), ropes=(0.55, 0.9))
        blob(a, "Pomo", "Gold", center=(sx * 2.45, 0.2, 5.65), radii=(0.3, 0.3, 0.3), subdiv=1)
    box(a, "Board", "Marker", (0, 0.0, 3.7), (4.6, 0.3, 2.2), rot=(0, 0, 0.015))
    box(a, "MolduraPlaca", "PlankDark", (0, 0.0, 4.85), (5.0, 0.5, 0.26), rot=(0, 0, 0.015))
    box(a, "MolduraPlaca", "PlankDark", (0, 0.0, 2.55), (5.0, 0.5, 0.26), rot=(0, 0, 0.015))
    for sx in (-1, 1):
        box(a, "MolduraPlaca", "PlankDark", (sx * 2.38, 0.0, 3.7), (0.26, 0.5, 2.4), rot=(0, 0, 0.015))
    for sx in (-1, 1):
        pennant(a, "Flamula", "Awning" if sx > 0 else "BuoyRed", (sx * 2.5, -0.1, 5.2), (sx * 1.35, -0.1, 5.2), drop=0.8)
    stone_row(a, "Pedras", ["Rock", "StoneEdge"], [(-3.3, 0.2), (-1.8, 0.2)], r, size=(0.5, 0.4, 0.3), spacing=0.8, z=0.0)
    stone_row(a, "Pedras", ["Rock", "StoneEdge"], [(1.8, 0.2), (3.3, 0.2)], r, size=(0.5, 0.4, 0.3), spacing=0.8, z=0.0)
    fruit(a, (-2.0, -0.8, 0.3), 0.3, "FlowerPink", group="Flor")
    fruit(a, (2.0, -0.8, 0.3), 0.3, "FlowerYellow", group="Flor")


# ======================================================================= LOTE A - maquinas
def common_yard_border(a, r, pts, size=(0.55, 0.45, 0.3), spacing=1.0, role="StoneEdge", role2="Rock"):
    stone_row(a, "Borda", [role, role2], pts, r, size=size, spacing=spacing, z=0.3)


def serraria(a):
    r = R(31)
    octagon_slab(a, "Base", "Dirt", (0, 0), 9.0, 8.0, 0.3, cut=1.0)
    common_yard_border(a, r, [(-3.4, -3.75), (3.4, -3.75), (4.3, -2.8), (4.3, 2.8), (3.4, 3.75), (-3.4, 3.75), (-4.3, 2.8), (-4.3, -2.8), (-3.4, -3.75)], spacing=1.35)
    for i in range(4):
        box(a, "Piso", "Plank" if i % 2 == 0 else "PlankLight", (0, 0.45 + i * 1.0, 0.4), (8.0, 0.95, 0.16), rot=(0, 0, r.uniform(-0.01, 0.01)))
    # postes: frente (y 0.75) e fundo (y 3.7); telhado alto e recuado para tras
    for x in (-3.8, 3.8):
        for y in (0.75, 3.7):
            pillar(a, "Pilar", "Amarra", "TrunkDark", "RopeFiber", x, y, 0.3, 6.3, r=0.28, lean=(-x * 0.01, 0), ropes=(0.9, 0.5))
    box(a, "Viga", "Industrial", (0, 0.75, 6.3), (8.6, 0.42, 0.42))
    box(a, "Viga", "PlankDark", (0, 3.7, 6.3), (8.6, 0.4, 0.4))
    plank_wall(a, "Parede", ["PlankDark", "Plank"], (-3.6, 3.7), (3.6, 3.7), 0.4, 6.1, 10, r)
    # telhado leve de duas aguas (palha), cumeeira ao longo de X, beiral fino
    gable_roof(a, "Telhado", "ThatchRoof", "Palha", "ThatchDark", -3.9, 3.9, 2.4, 1.65, 6.5, 1.7, thick=0.3, ov=0.55, ov_side=0.6, tile=True, ribs=9)
    # estrutura aparente: tesouras nas pontas e no meio
    for x in (-3.9, 0.0, 3.9):
        box(a, "TiranteTesoura", "PlankDark", (x, 2.2, 6.25), (0.26, 3.6, 0.26))
        box(a, "Pendural", "PlankDark", (x, 2.4, 6.9), (0.22, 0.22, 1.1))
        for side in (-1, 1):
            slab_between(a, "Caibro", "PlankDark", x - 0.13, x + 0.13, (2.4 + side * 1.65, 6.28), (2.4, 8.0), 0.18, ext_low=0.5, ext_high=0.0)
    # bancada de corte
    box(a, "Mesa", "Plank", (0, 2.0, 2.1), (7.0, 1.7, 0.34))
    for x in (-3.0, 3.0):
        for y in (1.4, 2.6):
            box(a, "PernaMesa", "PlankDark", (x, y, 1.2), (0.4, 0.4, 1.7), rot=(0, 0, 0))
    tube(a, "Log", "Trunk", (-3.3, 2.0, 2.85), (0.4, 2.0, 2.85), 0.52, 0.5, sides=8, cap_top=True, cap_bot=True)
    disc_x(a, "Blade", "Metal", (1.7, 2.0, 3.5), 1.5, 0.2, sides=24, teeth=0.18)
    disc_x(a, "CuboLamina", "Industrial", (1.7, 2.0, 3.5), 0.4, 0.5, sides=8)
    box(a, "Braco", "MetalDark", (1.7, 2.0, 4.85), (0.28, 0.3, 1.5))
    box(a, "Motor", "IndustrialDark", (2.6, 2.0, 2.9), (0.9, 1.0, 1.0))
    wheel_x(a, "Wheel", "Industrial", (-4.3, 1.8, 2.1), 1.28, 0.28, spokes=6, rim=0.34, sides=12)
    tube(a, "Eixo", "MetalDark", (-4.5, 1.8, 2.1), (-3.6, 1.8, 2.1), 0.14, 0.14, sides=5)
    box(a, "Biela", "MetalDark", (-3.9, 1.8, 2.6), (0.12, 0.14, 1.0), rot=(0.1, 0, 0))
    # saida (frente-direita) e entrada de toras (frente-esquerda)
    box(a, "Palete", "PlankDark", (2.4, -2.6, 0.45), (2.9, 1.9, 0.2))
    for i in range(4):
        box(a, "Output", "PlankLight", (2.4 + (0.1 if i % 2 else -0.05), -2.6, 0.7 + i * 0.26), (2.5, 1.7, 0.22), rot=(0, 0, 0.05 * (1 if i % 2 else -1)))
    for i, (y, z) in enumerate(((-3.0, 0.75), (-2.1, 0.75), (-2.55, 1.45))):
        tube(a, "Pilha", "Trunk", (-4.2, y, z), (-1.8, y, z), 0.46, 0.44, sides=7, cap_top=True, cap_bot=True)
    box(a, "Serragem", "Sawdust", (1.8, 2.0, 0.5), (2.2, 1.6, 0.05), rot=(0, 0, 0.3))
    # --- nivel 2: prateleira de ferramentas e lanternas
    box(a, "Tier2_Prateleira", "PlankDark", (-1.8, 3.3, 3.5), (3.2, 0.5, 0.16))
    box(a, "Tier2_Ferramenta", "Industrial", (-2.7, 3.3, 3.9), (0.5, 0.2, 0.65))
    box(a, "Tier2_Ferramenta", "Metal", (-1.8, 3.3, 3.9), (0.34, 0.3, 0.55))
    box(a, "Tier2_Ferramenta", "Plank", (-0.9, 3.3, 3.85), (0.5, 0.3, 0.45))
    for x in (-3.3, 3.3):
        tube(a, "Tier2_Corrente", "IronDark", (x, 0.75, 6.1), (x, 0.75, 5.5), 0.04, 0.04, sides=4)
        lamp_head(a, (x, 0.75, 4.4), 0.85, prefix="Tier2_Lanterna")
    # --- nivel 3: segunda lamina, friso dourado na cumeeira e flamulas
    disc_x(a, "Tier3_LaminaExtra", "Metal", (-1.2, 2.0, 3.15), 1.0, 0.12, sides=20, teeth=0.16)
    disc_x(a, "Tier3_CuboExtra", "Industrial", (-1.2, 2.0, 3.15), 0.28, 0.36, sides=8)
    box(a, "Tier3_Friso", "Gold", (0, 2.4, 8.3), (9.4, 0.26, 0.14))
    for k, x in enumerate((-2.2, 0.0, 2.2)):
        pennant(a, "Tier3_Flamula", "Awning" if k != 1 else "Cream", (x - 0.6, 0.55, 6.15), (x + 0.6, 0.55, 6.15), drop=0.8)
    # --- nivel 4: alpendre da saida, barris e correia
    pillar(a, "Tier4_Poste", "Tier4_Amarra", "TrunkDark", "RopeFiber", 3.9, -3.5, 0.3, 3.5, r=0.22, ropes=(0.85,))
    pillar(a, "Tier4_Poste", "Tier4_Amarra", "TrunkDark", "RopeFiber", 0.9, -3.5, 0.3, 3.5, r=0.22, ropes=(0.85,))
    thatch_roof(a, "Tier4_Alpendre", "ThatchRoof", "Tier4_Palha", "ThatchDark", 0.7, 4.1, (-3.9, 3.3), (-1.0, 3.9), thick=0.35, ext_low=0.5, ext_high=0.3, bands=2)
    barrel(a, (-3.4, -3.6, 0.3), 0.75, prefix="Tier4_Barril")
    barrel(a, (-2.4, -3.8, 0.3), 0.75, prefix="Tier4_Barril")
    box(a, "Tier4_Correia", "IronDark", (2.4, -0.4, 1.45), (1.2, 2.2, 0.16), rot=(-0.16, 0, 0))
    box(a, "Tier4_ApoioCorreia", "PlankDark", (2.4, 0.6, 0.9), (1.4, 0.3, 1.0))
    # --- nivel 5: topos dourados, mastro com bandeira e viga dourada
    for x in (-3.8, 3.8):
        for y in (0.75, 3.7):
            blob(a, "Tier5_Topo", "Gold", center=(x, y, 6.55), radii=(0.34, 0.34, 0.34), subdiv=1)
    tube(a, "Tier5_Mastro", "TrunkDark", (-3.9, 0.75, 6.4), (-3.9, 0.75, 9.8), 0.1, 0.08, sides=5)
    pennant(a, "Tier5_Bandeira", "Industrial", (-3.9, 0.75, 9.7), (-2.0, 0.75, 9.7), drop=1.1)
    blob(a, "Tier5_PomoBandeira", "Gold", center=(-3.9, 0.75, 9.95), radii=(0.2, 0.2, 0.2), subdiv=1)
    box(a, "Tier5_VigaOuro", "GoldDark", (0, 0.75, 6.0), (8.8, 0.46, 0.14))
    lamp_head(a, (0, 0.75, 4.6), 0.9, prefix="Tier5_Lanterna")


def pedreira(a):
    r = R(32)
    octagon_slab(a, "Base", "QuarryYard", (0, 0), 9.0, 8.0, 0.3, cut=1.0)
    common_yard_border(a, r, [(-4.3, 2.8), (-4.3, -2.8), (-3.4, -3.75), (3.4, -3.75), (4.3, -2.8), (4.3, 2.8)], role="Rock", role2="RockDark", spacing=1.3)
    # parede de rocha ao fundo
    blob(a, "Rocha", rock_fn, center=(-2.4, 3.1, 1.8), radii=(2.5, 1.8, 1.9), subdiv=2, jitter=0.1, rng=r, flat_z=0.3)
    blob(a, "Rocha", rock_fn, center=(1.4, 3.4, 2.3), radii=(2.5, 1.7, 2.4), subdiv=2, jitter=0.1, rng=r, flat_z=0.3)
    blob(a, "Rocha", rock_fn, center=(3.5, 1.9, 1.1), radii=(1.2, 1.2, 1.0), subdiv=2, jitter=0.1, rng=r, flat_z=0.3)
    blob(a, "Rocha", rock_fn, center=(-4.0, 1.4, 1.0), radii=(1.0, 1.1, 0.95), subdiv=2, jitter=0.1, rng=r, flat_z=0.3)
    NL.slab(a, "Veio", "CopperVein", (1.3, 1.85, 2.5), (0, -1, 0.15), (1, 0, 0.5), 0.8, 0.22, 0.14)
    NL.slab(a, "Veio", "CopperVein", (-2.4, 1.5, 1.6), (0, -1, 0.2), (1, 0, -0.3), 0.6, 0.18, 0.12)
    NL.slab(a, "Veio", "CopperVein", (2.2, 1.75, 3.3), (0, -1, 0.2), (1, 0, 0.2), 0.5, 0.16, 0.12)
    # guindaste de madeira (A-frame): pernas, viga, polia, corda, balde e broca
    for sx in (-1, 1):
        x = sx * 2.7
        pillar(a, "Perna", "Amarra", "TrunkDark", "RopeFiber", x, -1.3, 0.3, 7.4, r=0.26, lean=(-sx * 0.4, 1.7), ropes=(0.88, 0.5, 0.2))
        pillar(a, "Perna", "Amarra", "TrunkDark", "RopeFiber", x, 2.1, 0.3, 7.4, r=0.26, lean=(-sx * 0.4, -1.7), ropes=(0.88, 0.5, 0.2))
    box(a, "VigaTopo", "TrunkMid", (0, 0.4, 7.7), (6.4, 0.42, 0.42), rot=(0, 0, 0.01))
    for sx in (-1, 1):
        box(a, "SuportePolia", "MetalDark", (sx * 0.45, 0.4, 7.2), (0.14, 0.22, 0.9))
    disc_x(a, "Pulley", "MetalDark", (0, 0.4, 6.5), 0.85, 0.3, sides=12, inner=0.25)
    tube(a, "Cabo", "RopeFiber", (0, -0.45, 6.5), (0, -0.45, 3.6), 0.06, 0.06, sides=4, cap_top=False)
    tube(a, "Cabo", "RopeFiber", (0, 1.25, 6.5), (0, 1.25, 5.4), 0.06, 0.06, sides=4, cap_top=False)
    loft(a, "Balde", "Industrial", [(0, -0.45, 2.7, 0.45, 0.45), (0, -0.45, 3.5, 0.62, 0.62)], sides=8, cap_top=False)
    loft(a, "BordaBalde", "IndustrialDark", [(0, -0.45, 3.45, 0.66, 0.66), (0, -0.45, 3.6, 0.66, 0.66)], sides=8, cap_bot=False, cap_top=False)
    tube(a, "Drill", "Metal", (0, 1.25, 5.4), (0, 1.25, 2.6), 0.28, 0.24, sides=6, cap_top=True, cap_bot=False)
    NL.cone(a, "Drill", "Metal", (0, 1.25, 2.6), (0, 0, -1), 0.24, 0.9, sides=6)
    for z in (4.9, 4.2):
        tube(a, "Drill", "Metal", (0, 1.25, z), (0, 1.25, z + 0.18), 0.4, 0.4, sides=6, cap_top=True, cap_bot=True)
    # saida: pedras cortadas em caixa
    for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        box(a, "Caixa", "PlankDark", (2.4 + dx * 1.25, -2.6 + dy * 0.9, 0.7), (0.3, 0.3, 0.9))
    box(a, "Caixa", "PlankDark", (2.4, -3.5, 0.55), (2.5, 0.16, 0.5))
    box(a, "Caixa", "PlankDark", (2.4, -1.7, 0.55), (2.5, 0.16, 0.5))
    for k, (dx, dy, dz, sz, rt) in enumerate(((-0.55, 0.2, 0.0, 0.95, 0.2), (0.45, -0.2, 0.0, 0.9, -0.25), (-0.1, -0.15, 0.7, 0.85, 0.5), (0.65, 0.35, 0.65, 0.7, 0.1), (-0.7, -0.45, 0.65, 0.6, 0.9))):
        box(a, "Output", "RockLight", (2.4 + dx, -2.6 + dy, 0.68 + dz), (sz * 1.1, sz, sz * 0.85), rot=(0, 0, rt), taper=(0.92, 0.92))
    for k in range(3):
        blob(a, "Minerio", "CopperVein", center=(-1.6 + k * 0.5, -3.0 + (k % 2) * 0.4, 0.5), radii=(0.3, 0.26, 0.24), subdiv=1, rng=r, jitter=0.1, flat_z=0.3)
    # ferramenta apoiada
    tube(a, "Picareta", "Plank", (-3.3, -2.6, 0.3), (-3.0, -2.0, 2.2), 0.1, 0.09, sides=5)
    box(a, "CabecaPicareta", "Metal", (-3.0, -2.0, 2.3), (0.9, 0.16, 0.16), rot=(0, 0, 0.5))
    for x in (-3.9, 3.9):
        tube(a, "Estaca", "Industrial", (x, -3.5, 0.3), (x, -3.5, 1.3), 0.17, 0.17, sides=5, cap_top=True)
    # --- nivel 2: carrinho sobre trilhos e lanternas
    for x in (-3.15, -2.15):
        box(a, "Tier2_Trilho", "IronDark", (x, -1.4, 0.38), (0.12, 4.6, 0.1))
    for y in (-3.2, -2.2, -1.2, -0.2):
        box(a, "Tier2_Dormente", "PlankDark", (-2.65, y, 0.34), (1.6, 0.3, 0.1))
    box(a, "Tier2_Carrinho", "PlankDark", (-2.65, -2.0, 1.05), (1.5, 1.7, 0.6), taper=(1.12, 1.1))
    box(a, "Tier2_CargaCarrinho", "RockLight", (-2.65, -2.0, 1.55), (1.0, 1.2, 0.4), taper=(0.8, 0.8))
    for x in (-3.4, -1.9):
        for y in (-2.5, -1.5):
            disc_x(a, "Tier2_RodaCarrinho", "Metal", (x, y, 0.62), 0.28, 0.12, sides=8)
    for sx in (-1, 1):
        tube(a, "Tier2_Corrente", "IronDark", (sx * 2.45, 0.4, 7.3), (sx * 2.45, 0.4, 6.8), 0.04, 0.04, sides=4)
        lamp_head(a, (sx * 2.45, 0.4, 5.85), 0.7, prefix="Tier2_Lanterna")
    # --- nivel 3: blocos extras, faixa dourada na viga e bandeira
    for k, (dx, dy, dz, sz, rt) in enumerate(((1.45, 0.25, 0.0, 0.8, 0.2), (1.5, -0.4, 0.7, 0.7, -0.3), (-1.55, 0.0, 0.0, 0.75, 0.4))):
        box(a, "Tier3_Blocos", "RockLight", (2.4 + dx, -2.6 + dy, 0.68 + dz), (sz * 1.1, sz, sz * 0.85), rot=(0, 0, rt), taper=(0.92, 0.92))
    box(a, "Tier3_FriseOuro", "Gold", (0, 0.4, 7.4), (6.5, 0.46, 0.14))
    tube(a, "Tier3_Mastro", "TrunkDark", (-2.9, 0.4, 7.8), (-2.9, 0.4, 9.3), 0.08, 0.07, sides=5)
    pennant(a, "Tier3_Bandeira", "Industrial", (-2.9, 0.4, 9.2), (-1.3, 0.4, 9.2), drop=1.0)
    # --- nivel 4: cristais, topo dourado
    NL.crystal(a, "Tier4_Cristal", "CrystalBlue", (-0.6, 3.0, 1.9), (0.1, -0.5, 1), 0.35, 1.7)
    NL.crystal(a, "Tier4_Cristal", "CrystalWhite", (0.2, 2.6, 3.0), (-0.1, -0.5, 1), 0.28, 1.3)
    NL.crystal(a, "Tier4_Cristal", "CrystalBlue", (2.4, 2.4, 4.0), (0.2, -0.6, 1), 0.3, 1.4)
    blob(a, "Tier4_PomoOuro", "Gold", center=(0, 0.4, 8.15), radii=(0.3, 0.3, 0.3), subdiv=1)
    for sx in (-1, 1):
        blob(a, "Tier4_PomoOuro", "Gold", center=(sx * 3.15, 0.4, 7.95), radii=(0.24, 0.24, 0.24), subdiv=1)


def carpintaria(a):
    r = R(33)
    octagon_slab(a, "Base", "WorkshopYard", (0, 0), 9.0, 8.0, 0.3, cut=1.0)
    for y, ln in ((-3.85, 8.6), (3.85, 8.6)):
        box(a, "Borda", "TrunkDark", (0, y, 0.42), (ln, 0.34, 0.3), rot=(0, 0, r.uniform(-0.01, 0.01)))
    for x in (-4.35, 4.35):
        box(a, "Borda", "TrunkDark", (x, 0, 0.42), (0.34, 7.4, 0.3))
    for x in (-4.1, 4.1):
        tube(a, "Estaca", "WorkshopWall", (x, -3.6, 0.3), (x, -3.6, 1.4), 0.17, 0.17, sides=5, cap_top=True)
    for i in range(2):
        box(a, "Piso", "PlankLight" if i == 0 else "Plank", (0, 1.4 + i * 2.0, 0.4), (8.0, 1.9, 0.16))
    # postes: frente baixa (y 1.0) e fundo alto (y 3.6) sustentam a meia-agua inclinada
    for x in (-3.9, 3.9):
        pillar(a, "Pilar", "Amarra", "WorkshopTrim", "RopeFiber", x, 1.0, 0.3, 6.2, r=0.27, ropes=(0.88, 0.5))
        pillar(a, "Pilar", "Amarra", "WorkshopTrim", "RopeFiber", x, 3.6, 0.3, 7.35, r=0.27, ropes=(0.9, 0.5))
    box(a, "Viga", "WorkshopTrim", (0, 1.0, 6.05), (8.6, 0.4, 0.4))
    box(a, "Viga", "WorkshopTrim", (0, 3.6, 7.2), (8.6, 0.4, 0.4))
    plank_wall(a, "Parede", ["WorkshopWall", "Awning"], (-3.6, 3.75), (3.6, 3.75), 0.4, 7.0, 10, r)
    plank_wall(a, "Parede", ["WorkshopWall", "Awning"], (-3.75, 0.5), (-3.75, 3.5), 0.4, 5.4, 6, r)
    box(a, "Janela", "Window", (0, 3.58, 4.0), (1.8, 0.1, 1.2))
    box(a, "MolduraJanela", "WorkshopTrim", (0, 3.62, 4.0), (2.1, 0.1, 1.5))
    # telhado: meia-agua em chapa laranja corrugada (forma e cor diferentes da palha da serraria), alto e recuado
    slab_between(a, "Telhado", "Industrial", -3.9, 3.9, (1.0, 6.3), (4.2, 7.8), 0.3, ext_low=0.6, ext_high=0.25,
                 rib_role="IndustrialDark", ribs=10, rib_w=0.26, rib_h=0.14)
    for x in (-3.6, -1.2, 1.2, 3.6):
        slab_between(a, "Caibro", "PlankDark", x - 0.12, x + 0.12, (1.0, 6.05), (4.2, 7.55), 0.18, ext_low=0.4, ext_high=0.0)
    # bancada e serra grande com protecao colorida
    box(a, "Mesa", "Plank", (0, 2.0, 2.1), (6.4, 1.7, 0.3))
    for x in (-2.7, 2.7):
        box(a, "PernaMesa", "PlankDark", (x, 2.0, 1.2), (0.4, 1.4, 1.7))
    disc_x(a, "Saw", "Metal", (0.9, 2.0, 3.45), 1.5, 0.2, sides=24, teeth=0.2)
    disc_x(a, "CuboSerra", "IndustrialDark", (0.9, 2.0, 3.45), 0.4, 0.46, sides=8)
    box(a, "Protecao", "BuoyRed", (0.9, 2.0, 5.1), (0.7, 2.2, 0.3), taper=(1.0, 0.8))
    box(a, "ProtecaoFundo", "BuoyRed", (0.9, 3.0, 4.2), (0.7, 0.26, 1.6))
    box(a, "Braco", "MetalDark", (0.9, 2.0, 5.9), (0.3, 0.3, 1.0))
    box(a, "Tabua", "PlankLight", (-1.2, 2.0, 2.4), (2.2, 0.6, 0.16), rot=(0, 0, 0.04))
    box(a, "Serragem", "Sawdust", (0.9, 2.0, 0.5), (1.8, 1.4, 0.05), rot=(0, 0, 0.2))
    # calhas
    slab_between(a, "CalhaEntrada", "PlankDark", -3.4, -2.2, (-1.2, 1.55), (1.2, 2.1), 0.18)
    slab_between(a, "CalhaSaida", "PlankLight", 1.8, 3.0, (-1.8, 1.4), (1.2, 2.1), 0.18)
    # ENTRADA (frente-esquerda): caixa de toras com funil
    box(a, "Input", "TrunkDark", (-3.0, -2.4, 0.9), (2.3, 2.3, 1.2), rot=(0, 0, 0.03))
    for sy in (-1, 1):
        box(a, "Funil", "WorkshopWall", (-3.0, -2.4 + sy * 1.05, 1.75), (2.6, 0.14, 0.9), rot=(-sy * 0.6, 0, 0))
        box(a, "Funil", "WorkshopWall", (-3.0 + sy * 1.05, -2.4, 1.75), (0.14, 2.6, 0.9), rot=(0, sy * 0.6, 0))
    for y, z in ((-2.7, 1.9), (-2.1, 1.9)):
        tube(a, "ToraEntrada", "Trunk", (-3.9, y, z), (-2.1, y, z), 0.34, 0.32, sides=6, cap_top=True, cap_bot=True)
    # SAIDA (frente-direita)
    box(a, "Palete", "PlankDark", (2.4, -2.6, 0.45), (2.9, 1.9, 0.2))
    for i in range(3):
        box(a, "Output", "PlankLight", (2.4 + (0.1 if i % 2 else -0.05), -2.6, 0.75 + i * 0.27), (2.5, 1.7, 0.24), rot=(0, 0, 0.05 * (1 if i % 2 else -1)))
    # --- nivel 2: prateleira de parede + segunda bancada frontal com ferramentas e lanternas
    box(a, "Tier2_Prateleira", "PlankDark", (-1.6, 3.5, 3.9), (3.2, 0.5, 0.16))
    box(a, "Tier2_Ferramenta", "Industrial", (-2.5, 3.5, 4.3), (0.5, 0.25, 0.6))
    box(a, "Tier2_Ferramenta", "Metal", (-1.6, 3.5, 4.25), (0.4, 0.3, 0.5))
    box(a, "Tier2_Ferramenta", "Plank", (-0.7, 3.5, 4.2), (0.5, 0.3, 0.4))
    box(a, "Tier2_Bancada", "Plank", (-0.3, -0.9, 1.62), (2.2, 1.0, 0.28))
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(a, "Tier2_PernaBancada", "PlankDark", (-0.3 + sx * 0.9, -0.9 + sy * 0.38, 0.85), (0.24, 0.24, 1.5))
    box(a, "Tier2_FerramentaBancada", "Industrial", (0.35, -0.9, 1.95), (0.5, 0.3, 0.4))
    box(a, "Tier2_FerramentaBancada", "Metal", (0.0, -1.1, 1.9), (0.7, 0.14, 0.3))
    box(a, "Tier2_TabuaBancada", "PlankLight", (-0.6, -0.8, 1.88), (1.0, 0.5, 0.14), rot=(0, 0, 0.1))
    lamp_head(a, (-1.0, -0.9, 1.76), 0.6, prefix="Tier2_LanternaBancada")
    for x in (-3.3, 3.3):
        tube(a, "Tier2_Corrente", "IronDark", (x, 1.0, 5.85), (x, 1.0, 5.35), 0.04, 0.04, sides=4)
        lamp_head(a, (x, 1.0, 4.2), 0.8, prefix="Tier2_Lanterna")
    # --- nivel 3: segunda serra, chamine, guindaste de tabuas, cumeeira dourada e bandeirolas
    disc_x(a, "Tier3_Saw", "Metal", (-1.7, 2.0, 3.3), 1.1, 0.16, sides=20, teeth=0.18)
    disc_x(a, "Tier3_CuboSerra", "Industrial", (-1.7, 2.0, 3.3), 0.3, 0.34, sides=8)
    box(a, "Tier3_GuardaSerra", "BuoyRed", (-1.7, 2.0, 4.55), (0.5, 1.6, 0.26), taper=(1.0, 0.8))
    box(a, "Tier3_Chamine", "RockLight", (3.0, 3.1, 7.5), (1.0, 1.0, 4.6), taper=(0.9, 0.9))
    box(a, "Tier3_ChamineTopo", "RockDark", (3.0, 3.1, 9.9), (1.35, 1.35, 0.22))
    tube(a, "Tier3_GuindastePoste", "TrunkDark", (-4.2, -0.5, 0.3), (-4.2, -0.5, 6.4), 0.22, 0.2, sides=6, cap_top=True)
    tube(a, "Tier3_GuindasteBraco", "TrunkDark", (-4.2, -0.5, 6.2), (-3.0, -2.4, 6.2), 0.15, 0.13, sides=5, cap_top=True, cap_bot=True)
    tube(a, "Tier3_Corda", "RopeFiber", (-3.0, -2.4, 6.2), (-3.0, -2.4, 3.7), 0.05, 0.05, sides=4)
    for k in range(3):
        box(a, "Tier3_PacoteTabuas", "PlankLight" if k % 2 == 0 else "Plank", (-3.0, -2.4, 3.1 + k * 0.17), (1.3, 0.55, 0.15), rot=(0, 0, 0.05 * (k - 1)))
    tube(a, "Tier3_AmarraPacote", "RopeFiber", (-3.0, -2.4, 3.0), (-3.0, -2.4, 3.7), 0.4, 0.4, sides=6, cap_top=False, cap_bot=False)
    box(a, "Tier3_Friso", "Gold", (0, 4.3, 7.92), (8.9, 0.3, 0.14), rot=(0.44, 0, 0))
    for k, x in enumerate((-2.2, 0.0, 2.2)):
        pennant(a, "Tier3_Flamula", "Awning" if k != 1 else "Marker", (x - 0.6, 0.85, 5.9), (x + 0.6, 0.85, 5.9), drop=0.8)
    for sx in (-1, 1):
        blob(a, "Tier3_Pomo", "Gold", center=(sx * 3.9, 3.6, 7.65), radii=(0.28, 0.28, 0.28), subdiv=1)


def build_mercado_unused():
    pass


# ======================================================================= tabela de assets
# nome: (funcao, orcamento de triangulos, base_groups, top_groups, colisao sugerida)
COL_BUILD = "Base e Parede/Pilar: caixas (CanCollide); telhado, enfeites e flores: sem colisao"
COL_MACH = "Base: caixa (CanCollide); tudo o mais sem colisao; Output/Input sao os pontos de prompt (frente)"
COL_DECO = "Sem colisao (opcional: caixa baixa no corpo principal)"
ASSETS = {
    "cabana": (cabana, 2000, ["Base", "Fundacao", "Parede", "Pilar"], ["Telhado", "Telha", "Empena", "Chamine"], COL_BUILD),
    "serraria": (serraria, 4000, ["Base", "Borda", "Piso"], ["Telhado", "Palha"], COL_MACH),
    "pedreira": (pedreira, 4000, ["Base", "Borda"], ["VigaTopo", "Perna"], COL_MACH),
    "carpintaria": (carpintaria, 4000, ["Base", "Borda", "Piso"], ["Telhado", "Palha"], COL_MACH),
    "mercado": (mercado, 3000, ["Base"], ["Toldo", "Franja"], "Base e Counter: caixa (CanCollide); toldo e mercadorias: sem colisao"),
    "armazem": (armazem, 3000, ["Base", "Fundacao", "Parede", "Pilar"], ["Telhado", "Telha", "Empena", "Friso"], COL_BUILD),
    "loja": (loja, 3000, ["Base", "Parede", "Pilar"], ["Telhado", "Telha", "Platibanda", "Toldo"], COL_BUILD),
    "capitania": (capitania, 3000, ["Base", "Fundacao", "Parede", "Pilar", "Terraco"], ["Cabine", "Telhado", "Torre", "TorreTelhado", "Mastro"], COL_BUILD),
    "farol": (farol, 3000, ["Base", "Rochedo"], ["Galeria", "Vidro", "Cupula"], "Base e Torre: cilindro/caixa (CanCollide); galeria e topo: sem colisao"),
    "pier_modulo": (pier_modulo, 600, ["Base", "Estaca"], ["Tabuas"], "Base: caixa (CanCollide); tabuas como superficie caminhavel"),
    "placa_expansao": (placa_expansao, 600, ["Pedras"], ["Board", "MolduraPlaca"], "Postes: caixa fina (CanCollide); placa e flamulas: sem colisao"),
    "barril": (d_barril, 300, ["Barril"], [], COL_DECO),
    "caixote": (d_caixote, 300, ["Caixote"], [], COL_DECO),
    "caixote_aberto": (d_caixote_aberto, 300, ["Parede", "Fundo"], ["Fruta"], COL_DECO),
    "lanterna_poste": (d_lanterna_poste, 300, ["Poste"], ["Lanterna", "Braco"], COL_DECO),
    "lanterna_mesa": (d_lanterna_mesa, 300, ["Base"], ["Lamp"], COL_DECO),
    "rolo_corda": (d_rolo_corda, 300, ["Rolo"], [], COL_DECO),
    "banco": (d_banco, 300, ["Perna"], ["Assento", "Encosto"], COL_DECO),
    "placa_madeira": (d_placa_madeira, 300, ["Poste"], ["Tabua", "Seta"], COL_DECO),
    "ferramentas": (d_ferramentas, 300, ["Toco"], ["CaboMachado", "CaboPa"], COL_DECO),
    "pilha_tabuas": (d_pilha_tabuas, 300, ["Tabua"], [], COL_DECO),
    "saco": (d_saco, 300, ["Saco"], [], COL_DECO),
    "rede_pesca": (d_rede_pesca, 300, ["Poste"], ["Rede", "Boia"], COL_DECO),
}
LOTE_A = ("cabana", "serraria", "pedreira", "carpintaria", "mercado", "armazem", "loja", "capitania", "farol", "pier_modulo", "placa_expansao")
MACHINES = {"serraria": 5, "pedreira": 4, "carpintaria": 3}
FUNCTIONAL_NOTE = {
    "Base": "PrimaryPart/chao", "Output": "ponto de coleta (frente-direita)", "Input": "ponto de entrega (frente-esquerda)",
    "Counter": "balcao (recebe o prompt)", "Board": "placa (recebe prompt/rotulo)", "Blade": "gira no X local", "Wheel": "gira no X local",
    "Log": "oscila no X local", "Drill": "sobe/desce (Y)", "Pulley": "gira no X local", "Saw": "gira no X local",
}


def tier_of(group):
    if group.startswith("Tier") and group[4:5].isdigit():
        return int(group[4])
    return 1


def stage_build():
    L.reset_scene()
    scene = bpy.context.scene
    manifest = {
        "unidade": "1 unidade Blender = 1 stud; Z-up no Blender; FBX Y-up (x, altura, profundidade); frente = -Y Blender (-Z Roblox); pivo no chao",
        "exportFbx": "scale_length=0.01, apply_unit_scale=True, apply_scale_options=FBX_SCALE_NONE, global_scale=1.0, "
                     "axis_forward=-Z, axis_up=Y, bake_space_transform=True, mesh_smooth_type=FACE; importar no Studio com fator 1",
        "novosTons": {k: L.hexof(k) for k in L.NEW_TONES},
        "assets": {},
    }
    built = {}
    for name, (fn, budget, base_g, top_g, coll) in ASSETS.items():
        a = L.Asset(name)
        fn(a)
        if name in LOTE_A:
            a.merge_groups(set(base_g) | set(top_g))
        objs = a.build(center_xy=False)
        if globals().get("ONLY_EXPORT") is None or name in ONLY_EXPORT:
            L.export_fbx(objs, ROOT + "/exports/%s.fbx" % name)
        coll = bpy.data.collections.new(name) if False else None
        sx, sy, sz = a.size
        entry = {
            "fbx": "assets/exports/%s.fbx" % name,
            "triangles": a.tris,
            "triangleBudget": budget,
            "sizeStuds": {"x": round(sx, 2), "y_altura": round(sz, 2), "z_profundidade": round(sy, 2)},
            "parts": a.parts,
            "baseGroups": base_g,
            "topGroups": top_g,
            "suggestedCollision": ASSETS[name][4],
        }
        if name == "rede_pesca":
            entry["adiado"] = True
        if a.functional:
            entry["functional"] = {k: v for k, v in a.functional.items()}
            entry["functionalNotes"] = {k: FUNCTIONAL_NOTE[k] for k in a.functional}
        if name in MACHINES:
            tiers = {}
            for p in a.parts:
                t = tier_of(p["group"])
                if t > 1:
                    tiers.setdefault(str(t), []).append(p["object"])
            entry["tiers"] = tiers
            entry["maxTier"] = MACHINES[name]
            entry["trianglesByTier"] = {str(t): sum(p["triangles"] for p in a.parts if tier_of(p["group"]) == t) for t in range(1, MACHINES[name] + 1)}
        manifest["assets"][name] = entry
        built[name] = (a, objs)
        print("%-16s tris %5d  orc %5d  dim x%.1f y%.1f z%.1f  objetos %d  %s" % (name, a.tris, budget, sx, sy, sz, len(objs),
              "OK" if a.tris <= budget else "ACIMA"))
    # layout de apresentacao (copias compartilham a malha)
    layout = []
    ri = 0
    for title, items in ROWS:
        row_y = ri * 120.0
        entries = []
        for name, level in items:
            a, objs = built[name]
            if name in MACHINES and level:
                show = [o for o, p in zip(objs, a.parts) if tier_of(p["group"]) <= level]
            else:
                show = objs
            entries.append((name, level, show))
        sizes = []
        for name, level, show in entries:
            xs = [v.co.x for o in show for v in o.data.vertices]
            ys = [v.co.y for o in show for v in o.data.vertices]
            zs = [v.co.z for o in show for v in o.data.vertices]
            sizes.append(((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, max(max(xs) - min(xs), max(ys) - min(ys)), max(zs)))
        gap = 2.2 if ri == 2 else 2.6
        total = sum(s[2] for s in sizes) + gap * (len(entries) - 1)
        x = -total / 2
        used = set()
        for (name, level, show), (cx, cy, w, h) in zip(entries, sizes):
            for o in show:
                key = (name, level, o.name)
                inst = o.copy()
                scene.collection.objects.link(inst)
                inst.name = "%s_L%d.%s" % (name, level, o.name) if name in MACHINES else "%s.%s" % (name, o.name)
                inst.location = (x + w / 2 - cx, row_y - cy, 0.0)
            x += w + gap
        layout.append({"title": title, "y": row_y, "span": total, "h": max(s[3] for s in sizes), "names": [e[0] for e in entries]})
        ri += 1
    for name, (a, objs) in built.items():
        for o in objs:
            scene.collection.objects.unlink(o)
    scene["layout_rows"] = json.dumps(layout)
    with open(OUT_MANIFEST, "w", encoding="utf-8") as fh:
        json.dump(manifest, fh, indent=2, ensure_ascii=False)
    bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND)
    print("BUILD OK; tons novos:", manifest["novosTons"])


def stage_render():
    import numpy as np

    scene = bpy.context.scene
    rows = json.loads(scene["layout_rows"])
    res_y = [420, 470, 210]
    W = 1800
    for o in [o for o in bpy.data.objects if o.name.startswith("_pres_")]:
        bpy.data.objects.remove(o)
    mesh = bpy.data.meshes.new("_pres_ground")
    s = 500.0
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
    cam_data.clip_end = 900
    cam = bpy.data.objects.new("_pres_cam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    r = scene.render
    r.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = int(globals().get("SAMPLES", 24))
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "Standard"
    r.image_settings.file_format = "PNG"
    r.resolution_percentage = 100
    elev = math.radians(20)
    paths = []
    only = globals().get("ROWS_ONLY", None)
    for i, row in enumerate(rows):
        ry = res_y[i]
        r.resolution_x, r.resolution_y = W, ry
        ortho = max(row["span"] * 1.05, row["h"] * 1.35 * W / ry)
        cam_data.ortho_scale = ortho
        target = Vector((0, row["y"], row["h"] * 0.42))
        d = Vector((0, -math.cos(elev), math.sin(elev)))
        cam.location = target + d * 300
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        path = ROOT + "/references/_arte2_row%d.png" % i
        r.filepath = path
        if only is None or i in only:
            bpy.ops.render.render(write_still=True)
        paths.append(path)
        print("render linha", i, "ok")
    imgs = [bpy.data.images.load(p) for p in paths]
    arrs = [np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4) for im in imgs]
    full = np.concatenate(arrs[::-1], axis=0)
    out = bpy.data.images.new("arte2_biblioteca", W, full.shape[0], alpha=False)
    out.pixels = full.reshape(-1).tolist()
    out.filepath_raw = OUT_PNG
    out.file_format = "PNG"
    out.save()
    for p in paths:
        os.remove(p)
    print("IMAGEM", OUT_PNG, full.shape)


def stage_validate():
    for name in ("serraria", "capitania", "barril"):
        L.reset_scene()
        bpy.ops.import_scene.fbx(filepath=ROOT + "/exports/%s.fbx" % name)
        objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        bpy.context.view_layer.update()
        wc = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
        dims = [max(p[i] for p in wc) - min(p[i] for p in wc) for i in range(3)]
        o = objs[0]
        print(name, "objetos", len(objs), [x.name for x in objs][:6], "dim mundo (x,y,z Blender) %.2f %.2f %.2f" % tuple(dims),
              "escala obj", tuple(round(v, 3) for v in o.scale), "minZ %.3f" % min(p[2] for p in wc))


if "build" in STAGES:
    stage_build()
if "render" in STAGES:
    stage_render()
if "validate" in STAGES:
    stage_validate()
