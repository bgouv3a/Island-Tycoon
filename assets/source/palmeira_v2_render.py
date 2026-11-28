"""Renders da palmeira V2 (Cycles CPU, 1024x1024, luz quente lateral, fundo claro como na V1).

Defina VIEWS antes (lista com 'frente','lateral','topo','34','comparacao') ou o padrao renderiza todas.
Le palmeira_v2.blend (e palmeira_teste.blend para a comparacao) sem altera-los.
"""

import math
import os

import bpy
from mathutils import Vector

ROOT = os.environ.get("ISLAND_ASSETS_DIR", os.path.join(os.getcwd(), "assets")).replace("\\", "/")
V2 = ROOT + "/source/palmeira_v2.blend"
V1 = ROOT + "/source/palmeira_teste.blend"
try:
    VIEWS
except NameError:
    VIEWS = ["frente", "lateral", "topo", "34", "comparacao"]
try:
    SAMPLES
except NameError:
    SAMPLES = 32


def load(path, names, prefix, loc):
    with bpy.data.libraries.load(path, link=False) as (src, dst):
        dst.objects = [n for n in names if n in src.objects]
    out = []
    for o in dst.objects:
        o.name = prefix + o.name
        bpy.context.scene.collection.objects.link(o)
        o.location = loc
        out.append(o)
    return out


def setup(radius):
    scene = bpy.context.scene
    world = bpy.data.worlds.new("Fundo")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.86, 0.9, 0.93, 1.0)
    bg.inputs["Strength"].default_value = 1.7
    bpy.ops.mesh.primitive_circle_add(vertices=32, radius=radius, fill_type="NGON", location=(0, 0, -0.02))
    ground = bpy.context.active_object
    gm = bpy.data.materials.new("ChaoRender")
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
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = SAMPLES
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1024
    scene.render.resolution_y = 1024
    scene.render.image_settings.file_format = "PNG"
    return scene


def shoot(scene, name, loc, target, lens, ortho=None):
    cam_data = bpy.data.cameras.new("Cam" + name)
    cam_data.lens = lens
    cam = bpy.data.objects.new("Cam" + name, cam_data)
    scene.collection.objects.link(cam)
    cam.location = loc
    cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    scene.render.filepath = ROOT + "/references/" + name + ".png"
    bpy.ops.render.render(write_still=True)
    print("OK render", scene.render.filepath)


for view in VIEWS:
    bpy.ops.wm.read_homefile(use_empty=True)
    if view == "comparacao":
        load(V1, ["Tronco", "Folhas", "Cocos"], "V1_", (-8.5, 0, 0))
        load(V2, ["Tronco", "Folhas", "Cocos"], "V2_", (4.5, 0, 0))
        scene = setup(24)
        shoot(scene, "palmeira_v1_v2_comparacao", (22, -36, 11), (-1.5, 0, 8.0), 35)
        continue
    load(V2, ["Tronco", "Folhas", "Cocos"], "", (0, 0, 0))
    scene = setup(11)
    if view == "frente":
        shoot(scene, "palmeira_v2_frente", (0, -34, 9.5), (1.2, 0, 8.5), 40)
    elif view == "lateral":
        shoot(scene, "palmeira_v2_lateral", (34, 0, 9.5), (0.5, 0, 8.5), 40)
    elif view == "topo":
        shoot(scene, "palmeira_v2_topo", (0.0, -0.01, 34), (1.0, 0, 0), 35)
    elif view == "34":
        shoot(scene, "palmeira_v2_34", (17, -19, 9.5), (1.2, 0, 8.0), 35)
