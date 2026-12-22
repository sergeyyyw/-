"""Рендер моделей и сцен через Cycles для визуальной проверки вне Studio."""
import math
import bpy
from mathutils import Matrix, Vector
from lib import corner_normals

CONV = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox Y-up -> Blender Z-up

ROLE = {  # цвет, металличность, шероховатость, свечение, прозрачность
    "hull": ((206, 211, 220), .15, .42, 0, 0), "dark": ((38, 43, 54), .5, .45, 0, 0), "steel": ((140, 150, 165), .9, .32, 0, 0),
    "trim": ((240, 138, 44), .2, .4, 0, 0), "neon": ((55, 245, 197), 0, .5, 5, 0), "core": ((255, 120, 60), 0, .5, 7, 0),
    "glass": ((120, 190, 215), .1, .06, 0, .6), "rubber": ((24, 26, 32), 0, .8, 0, 0), "grate": ((84, 92, 106), .8, .5, 0, 0),
    "concrete": ((118, 122, 130), 0, .9, 0, 0), "warn": ((250, 196, 40), .1, .5, 0, 0), "res": ((205, 122, 82), .7, .35, .3, 0),
    "resA": ((160, 168, 182), .8, .35, .2, 0), "resB": ((226, 124, 70), .8, .35, .2, 0), "rust": ((112, 66, 44), .4, .9, 0, 0),
    "leaf": ((60, 220, 170), 0, .5, 1.5, 0), "soil": ((52, 48, 60), 0, 1, 0, 0), "holo": ((90, 200, 255), 0, .5, 2.2, .55),
}


def lin(c):
    return tuple(((v / 255) / 12.92 if v / 255 <= .04045 else ((v / 255 + .055) / 1.055) ** 2.4) for v in c)


_m = {}


def material(col, metal, rough, emit, transp):
    k = (tuple(int(c) for c in col), metal, rough, emit, round(transp, 2))
    if k in _m:
        return _m[k]
    m = bpy.data.materials.new("m%d" % len(_m))
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    c = (*lin(col), 1)
    b.inputs["Base Color"].default_value = c
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = c
        b.inputs["Emission Strength"].default_value = emit
    if transp:
        b.inputs["Alpha"].default_value = 1 - transp
    _m[k] = m
    return m


def role_mat(r):
    return material(*ROLE[r])


def geo_mesh(name, geo):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in geo.v], [], [list(f) for f in geo.f])
    me.update()
    nn, _ = corner_normals(geo)
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.normals_split_custom_set([tuple(n) for row in nn for n in row])
    return me


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _m.clear()


def setup(res=(1600, 900), samples=32, sky=(0.12, 0.10, 0.22), strength=1.0, sun=2.2, sun_col=(1, .72, .52), sun_rot=(62, 0, 40), exposure=0.0):
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = samples
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 5
    s.cycles.transparent_max_bounces = 12
    s.render.resolution_x, s.render.resolution_y = res
    s.view_settings.view_transform = "AgX"
    s.view_settings.look = "AgX - Medium High Contrast"
    s.view_settings.exposure = exposure
    w = bpy.data.worlds.new("w")
    s.world = w
    w.use_nodes = True
    n = w.node_tree.nodes
    bg = n["Background"]
    tc = n.new("ShaderNodeTexCoord")
    sep = n.new("ShaderNodeSeparateXYZ")
    ramp = n.new("ShaderNodeValToRGB")
    lk = w.node_tree.links
    lk.new(tc.outputs["Generated"], sep.inputs[0])
    lk.new(sep.outputs["Z"], ramp.inputs[0])
    lk.new(ramp.outputs[0], bg.inputs[0])
    e = ramp.color_ramp.elements
    e[0].position, e[0].color = 0.0, (.55, .26, .20, 1)
    e[1].position, e[1].color = 0.6, (*[c * .5 for c in sky], 1)
    x = ramp.color_ramp.elements.new(0.14)
    x.color = (.26, .16, .30, 1)
    bg.inputs[1].default_value = strength
    L = bpy.data.lights.new("sun", "SUN")
    L.energy, L.color, L.angle = sun, sun_col, 0.05
    o = bpy.data.objects.new("sun", L)
    o.rotation_euler = [math.radians(a) for a in sun_rot]
    s.collection.objects.link(o)


def camera(pos, target, fov=50):
    """pos/target в координатах Roblox."""
    p, t = CONV @ Vector(pos), CONV @ Vector(target)
    c = bpy.data.cameras.new("cam")
    c.angle = math.radians(fov)
    c.clip_end = 8000
    o = bpy.data.objects.new("cam", c)
    o.location = p
    o.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)
    bpy.context.scene.camera = o
    return o


def place(model, at=(0, 0, 0), ry=0, scale=1, roles=None):
    M = CONV @ Matrix.Translation(at) @ Matrix.Rotation(math.radians(ry), 4, "Y") @ Matrix.Scale(scale, 4)
    for (j, r), g in model.parts.items():
        k = "%s|%s|%s" % (model.name, j, r)
        me = bpy.data.meshes.get(k) or geo_mesh(k, g)
        o = bpy.data.objects.new(k, me)
        me.materials.clear()
        me.materials.append(material(*(roles or {}).get(r, ROLE[r])))
        o.matrix_world = M
        bpy.context.scene.collection.objects.link(o)


def shot(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
