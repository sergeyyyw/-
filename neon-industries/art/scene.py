"""Рендер сцены, собранной настоящим игровым кодом (tests/client.luau dump). python3 art/scene.py scene.json out.png [w h samples]"""
import json
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
import render, factory, world, bpy
from mathutils import Matrix

data = json.load(open(sys.argv[1]))
W, H, SM = (int(a) for a in (sys.argv[3:6] or (1600, 900, 40)))
render.reset()
factory.build(); world.build()
GEO = {}
for m in Model.all.values():
    for (j, r), g in m.parts.items():
        GEO["%s.%s.%s" % (m.name, j or "_", r)] = g
MAT = {"Neon": (0, .5, 3.2), "Metal": (.75, .38, 0), "DiamondPlate": (.7, .5, 0), "Glass": (.1, .08, 0), "SmoothPlastic": (.1, .38, 0), "Plastic": (0, .6, 0), "Concrete": (0, .85, 0), "Asphalt": (0, .8, 0), "Slate": (0, .75, 0), "CorrodedMetal": (.4, .85, 0), "ForceField": (0, .5, .6)}
cache = {}


def mesh(p):
    k = p.get("m") or p.get("sh") or "Block"
    if k not in cache:
        if p.get("m"):
            g = GEO[k]
            lo = [min(v[i] for v in g.v) for i in range(3)]
            hi = [max(v[i] for v in g.v) for i in range(3)]
            g = g.at(*[-(a + b) / 2 for a, b in zip(lo, hi)])
            sz = [max(b - a, .05) for a, b in zip(lo, hi)]
        elif k == "Cylinder":
            g, sz = cyl(.5, 1, n=48, axis="X"), (1, 1, 1)
        elif k == "Ball":
            g, sz = sphere(.5), (1, 1, 1)
        else:
            g, sz = box(1, 1, 1), (1, 1, 1)
        cache[k] = (g, sz, {})
    return cache[k]


render.setup((W, H), SM, sky=(.10, .09, .22), strength=1.1, sun=2.4, sun_rot=(64, 0, 130), exposure=.25)
sc = bpy.context.scene.collection
for p in data["parts"]:
    if p["cf"][1] < -300:
        continue
    g, sz, me = mesh(p)
    met, ro, em = MAT.get(p["mat"], (0, .6, 0))
    mat = render.material(p["c"], met, ro, em, p["t"])
    if mat.name not in me:
        x = render.geo_mesh("g", g)
        x.materials.append(mat)
        me[mat.name] = x
    o = bpy.data.objects.new("o", me[mat.name])
    x, y, z, a, b, c, d, e, f, gg, h, i = p["cf"]
    M = Matrix(((a, b, c, x), (d, e, f, y), (gg, h, i, z), (0, 0, 0, 1)))
    o.matrix_world = render.CONV @ M @ Matrix.Diagonal((*[s / q for s, q in zip(p["s"], sz)], 1))
    sc.objects.link(o)
w = Model("_w"); w.add("dark", Geo([Vector((-3000, -10, -3000)), Vector((-3000, -10, 3000)), Vector((3000, -10, 3000)), Vector((3000, -10, -3000))], [(0, 1, 2, 3)]))
render.place(w, roles={"dark": ((16, 44, 66), .3, .12, 0, 0)})
render.camera(*data["cam"], fov=70 if W > H else 50)
render.shot(sys.argv[2])
