"""Контактный лист моделей: python3 sheet.py out.png cols cell имя..."""
import sys
sys.path.insert(0, __file__.rsplit("/", 1)[0] or ".")
from lib import *
import render, factory, bpy
try:
    import world
except ImportError:
    world = None
render.reset()
factory.build()
if world: world.build()
out, cols, cell = sys.argv[1], int(sys.argv[2]), float(sys.argv[3])
names = sys.argv[4:]
render.setup((1700, int(1700 / cols * ((len(names) + cols - 1) // cols) * .82)), 24, strength=1.6, sun=3)
g = Geo([Vector((-900, 0, -900)), Vector((-900, 0, 900)), Vector((900, 0, 900)), Vector((900, 0, -900))], [(0, 1, 2, 3)])
f = Model("_floor"); f.add("dark", g); render.place(f)
rows = (len(names) + cols - 1) // cols
for i, n in enumerate(names):
    render.place(Model.all[n], ((i % cols - (cols - 1) / 2) * cell, 0, (i // cols - (rows - 1) / 2) * cell * 1.15))
c = render.camera((cell * .5, cell * 2.6, cell * 2.9), (0, cell * .12, 0), 40)
c.data.type = "ORTHO"; c.data.ortho_scale = cols * cell * 1.05
render.shot(out)
