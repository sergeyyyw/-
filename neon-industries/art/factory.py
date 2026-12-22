"""Оборудование фабрики. Лента идёт вдоль +X, верх ленты y=3, ширина 4."""
from lib import *


def base_plate(m, sx, sz, x=0, z=0, h=0.8, warn=True):
    m.add("dark", box(sx, h, sz, x, h / 2, z, b=0.15))
    m.add("grate", box(sx - 1.2, 0.12, sz - 1.2, x, h + 0.04, z))
    if warn:
        for s in (-1, 1):
            m.add("warn", box(sx - 2, 0.16, 0.28, x, h + 0.06, z + s * (sz / 2 - 0.42)))
    for a in (-1, 1):
        for c in (-1, 1):
            m.add("steel", cyl(0.42, 0.3, x + a * (sx / 2 - 0.7), h + 0.12, z + c * (sz / 2 - 0.7), n=6, b=0.08))


def panel_lines(sx, sy, n, z, y, x=0, t=0.14):
    """Рёбра жёсткости на боковой панели."""
    g = Geo()
    for i in range(n):
        g += box(0.28, sy, t, x + (i - (n - 1) / 2) * sx / n, y, z, b=0.05)
    return g


def vent(w, h, n=5):
    g = box(w, h, 0.2, b=0.05)
    slats = Geo()
    for i in range(n):
        slats += box(w - 0.4, 0.1, 0.3, 0, (i - (n - 1) / 2) * (h - 0.4) / n, 0.08).rx(0)
    return g, slats


def add_vent(m, w, h, x, y, z, ry=0, n=5):
    a, s = vent(w, h, n)
    m.add("dark", a.ry(ry).at(x, y, z))
    m.add("steel", s.ry(ry).at(x, y, z))


def build():
    # ---------------------------------------------------------------- энергия
    m = Model("generator_small")
    base_plate(m, 10, 8)
    m.add("hull", cyl(2.3, 6, -0.6, 3.6, 0, n=18, b=0.3, axis="X"))
    for x in (-3.1, -1.4, 0.3, 2.0):
        m.add("steel", tube(2.52, 2.2, 0.35, x, 3.6, 0, n=18, b=0.08, axis="X"))
    m.add("trim", box(5.2, 0.7, 2.2, -0.6, 5.85, 0, b=0.18))
    m.add("dark", box(4.6, 1.8, 4.2, -0.6, 1.6, 0, b=0.2))
    m.add("neon", tube(1.72, 1.45, 0.2, -3.75, 3.6, 0, n=18, axis="X"))
    m.joint("fan", "spin", (-3.8, 3.6, 0), "X", speed=1.6)
    m.add("steel", (box(0.16, 1.35, 0.5, 0, 0.75, 0, b=0.04)).rx(0).at(-3.75, 3.6, 0), "fan")
    for i in range(1, 6):
        m.add("steel", box(0.16, 1.35, 0.5, 0, 0.75, 0, b=0.04).rx(60 * i).at(-3.75, 3.6, 0), "fan")
    m.add("trim", cyl(0.36, 0.5, -3.8, 3.6, 0, n=10, b=0.1, axis="X"), "fan")
    for x in (-2, 0.8):
        m.add("steel", pipe([(x, 5.9, 0.6), (x, 7.4, 0.6), (x, 7.8, 1.2)], 0.32, bend=0.4))
        m.add("dark", tube(0.46, 0.3, 0.4, x, 7.2, 0.6, n=10))
    m.add("dark", box(1.8, 3.4, 3.2, 3.6, 2.5, 0, b=0.2))
    m.add("glass", box(0.12, 1.3, 2.2, 4.54, 3.1, 0))
    for i in range(4):
        m.add("neon", box(0.12, 0.7 - i * 0.12, 0.3, 4.56, 2.85, -0.75 + i * 0.5))
    m.add("rubber", pipe([(3.6, 1.2, 1.6), (3.6, 1.0, 2.8), (1.2, 1.0, 3.0), (-2.5, 1.0, 2.9)], 0.2, bend=0.5))
    m.light(-3.9, 3.6, 0).emit("smoke", 0.8, 8, 1.2).emit("smoke", -2, 8, 1.2).col(10, 6.5, 8).pt("pips", 3.6, 4.45, 0)

    m = Model("turbine")
    base_plate(m, 14, 14)
    m.add("hull", lathe([(4.6, 0.8), (4.8, 1.4), (4.2, 3.2), (3.6, 4.2), (3.5, 5)], 20))
    for i in range(8):
        m.add("dark", prism([(0, 0), (1.6, 0), (0.5, 4), (0, 4)], 0.4, b=0.06).at(3.4, 0.8, 0).ry(45 * i))
    m.add("neon", torus(4.0, 0.16, 0, 4.2, 0, n=28, m=6))
    m.add("glass", lathe([(3.1, 5), (3.1, 10.4)], 20))
    m.add("steel", tube(3.5, 3.0, 0.5, 0, 5.1, 0, n=20, b=0.1))
    m.add("steel", tube(3.5, 3.0, 0.6, 0, 10.4, 0, n=20, b=0.1))
    for i in range(4):
        m.add("steel", box(0.35, 5.2, 0.35, 3.25, 7.7, 0, b=0.06).ry(90 * i + 45))
    m.joint("rot", "spin", (0, 7.7, 0), "Y", speed=0.9)
    for lv in range(3):
        for i in range(6):
            m.add("trim" if lv == 1 else "steel", box(2.3, 0.14, 0.95, 1.4, 0, 0, b=0.04).rx(28).at(0, 6.2 + lv * 1.5, 0).ry(60 * i + lv * 20), "rot")
    m.add("neon", cyl(0.42, 5.2, 0, 7.7, 0, n=10), "rot")
    m.add("hull", lathe([(3.3, 10.7), (2.5, 11.8), (1.6, 12.2), (1.5, 13.2), (1.1, 13.2)], 20))
    m.add("neon", tube(1.62, 1.4, 0.2, 0, 12.8, 0, n=20))
    for s in (-1, 1):
        m.add("steel", pipe([(s * 4.4, 2.2, 3), (s * 5.8, 2.2, 3), (s * 5.8, 2.2, -4), (s * 3, 2.2, -4)], 0.45, bend=0.8))
        m.add("trim", tube(0.68, 0.4, 0.4, s * 5.8, 2.2, 0, n=12, axis="Z"))
        m.add("trim", tube(0.68, 0.4, 0.4, s * 5.8, 2.2, -2.4, n=12, axis="Z"))
    m.light(0, 7.7, 0, rng=22, br=2).emit("spark", 0, 7.7, 0).emit("smoke", 0, 13.6, 0).col(14, 1, 14).col(9, 12, 9).pt("pips", 0, 3, 4.6)

    m = Model("reactor")
    base_plate(m, 22, 22, h=1.2)
    m.add("concrete", lathe([(9.4, 1.2), (9.6, 1.8), (9.2, 3.2), (8.2, 3.6)], 28))
    m.add("hull", lathe([(7.6, 3.4), (7.8, 4.2), (7.2, 5.6), (5.6, 6.6), (5.2, 6.6)], 28))
    m.add("glass", lathe([(4.7, 6.4), (5.1, 8), (5.2, 11), (5.1, 14), (4.7, 15.6)], 28))
    m.add("hull", lathe([(5.2, 15.4), (5.8, 15.6), (7.0, 16.8), (6.8, 18), (4.6, 19.2), (3.2, 19.4)], 28))
    m.add("steel", lathe([(3.2, 19.3), (3.0, 21), (2.2, 21.4), (2.0, 23), (1.6, 23)], 20))
    for i in range(6):
        g = prism([(0, 0), (2.4, 0), (1.5, 6), (1.5, 13), (2.2, 16), (0, 16), (0.4, 13), (0.4, 6)], 0.9, b=0.12).at(5.4, 3, 0)
        m.add("dark", g.ry(60 * i))
        m.add("neon", box(0.14, 6, 0.3, 7.02, 12, 0).ry(60 * i))
        m.add("trim", box(0.5, 1.2, 1.3, 7.1, 6.6, 0, b=0.12).ry(60 * i))
    m.add("neon", torus(7.7, 0.2, 0, 4.5, 0, n=36, m=6))
    m.add("neon", torus(6.95, 0.18, 0, 17.4, 0, n=36, m=6))
    m.joint("core", "slide", (0, 11, 0), "Y", amp=0.5, speed=0.35)
    m.add("core", sphere(2.1, 0, 11, 0, n=20, m=12), "core")
    for k, (nm, ax, sp) in enumerate((("r1", "X", 0.45), ("r2", "Z", -0.6), ("r3", "Y", 0.8))):
        m.joint(nm, "spin", (0, 11, 0), ax, speed=sp)
        R = 3.9 - k * 0.45
        m.add("steel", torus(R, 0.2, 0, 11, 0, n=30, m=6, axis="Y" if ax != "Y" else "X"), nm)
        for s in (0, 180):
            m.add("neon", box(0.7, 0.5, 0.7, R, 0, 0, b=0.1).ry(s).rz(0 if ax != "Y" else 90).at(0, 11, 0), nm)
    for i in range(3):
        a = 60 + 120 * i
        m.add("steel", pipe([(8.6, 2.6, 0), (10, 2.6, 0), (10, 9, 0), (6.6, 16.2, 0)], 0.5, bend=1.2).ry(a))
        m.add("trim", tube(0.75, 0.45, 0.6, 10, 5, 0, n=12).ry(a))
        m.add("trim", tube(0.75, 0.45, 0.6, 10, 7.4, 0, n=12).ry(a))
    m.add("neon", tube(2.12, 1.9, 0.3, 0, 22.4, 0, n=20))
    m.light(0, 11, 0, "core", 40, 4).light(0, 4, 8, rng=16).emit("energy", 0, 11, 0).emit("smoke", 0, 23.4, 0)
    m.col(22, 1.2, 22).col(16, 20, 16).pt("pips", 0, 2.6, 9.6)

    m = Model("quantum_gen")
    base_plate(m, 26, 26, h=1.2)
    m.add("hull", lathe([(10.6, 1.2), (10.8, 2), (9.4, 3.4), (6, 4), (5, 4)], 8).ry(22.5))
    m.add("dark", lathe([(5.4, 3.8), (4.6, 5.6), (3.2, 6.4), (0, 6.6)], 16))
    for i in range(4):
        g = prism([(0, 0), (3.2, 0), (3.6, 6), (2.0, 15), (-2.2, 20), (-2.6, 19), (0.6, 14), (1.6, 6), (0.4, 1.5)], 1.6, b=0.22).at(7.6, 2.4, 0)
        m.add("hull", g.ry(90 * i + 45))
        m.add("neon", prism([(3.66, 1), (3.98, 6.1), (2.4, 15.1), (2.2, 15), (3.7, 6)], 0.5).at(7.6, 2.4, 0).ry(90 * i + 45))
        m.add("steel", cyl(0.9, 1.6, 5.0, 21.4, 0, n=12, b=0.2, r2=0.4).ry(90 * i + 45))
        m.add("neon", box(6, 0.18, 0.5, 8.6, 1.4, 0).ry(90 * i))
        m.add("trim", box(2.4, 1.6, 3.4, 9.4, 2.6, 0, b=0.3).ry(90 * i))
        m.add("glass", box(0.14, 0.9, 2.4, 10.66, 2.8, 0).ry(90 * i))
    m.joint("core", "slide", (0, 13.5, 0), "Y", amp=0.7, speed=0.25)
    m.joint("cs", "spin", (0, 13.5, 0), "Y", speed=0.5, parent="core")
    m.add("core", (crystal(1.9, 3.6, 6) + crystal(1.9, 3.6, 6).rx(180)).at(0, 13.5, 0), "cs")
    for nm, R, ax, sp, tilt in (("o1", 6.2, "Y", 0.35, 12), ("o2", 5.0, "X", -0.5, 0), ("o3", 3.9, "Z", 0.75, 90)):
        m.joint(nm, "spin", (0, 13.5, 0), ax, speed=sp)
        m.add("steel", tube(R, R - 0.45, 0.5, n=36, b=0.1).rz(tilt).at(0, 13.5, 0), nm)
        m.add("neon", tube(R + 0.06, R - 0.1, 0.16, n=36).rz(tilt).at(0, 13.5, 0), nm)
        for i in range(3):
            m.add("trim", box(0.9, 0.9, 1.4, R - 0.2, 0, 0, b=0.15).ry(120 * i).rz(tilt).at(0, 13.5, 0), nm)
    m.light(0, 13.5, 0, "core", 46, 5).emit("energy", 0, 13.5, 0).emit("spark", 0, 20, 0)
    m.col(26, 1.2, 26).col(19, 4, 19).col(9, 14, 9, 0, 12, 0).pt("pips", 0, 2.4, 10.8)

    # ---------------------------------------------------------------- добыча
    m = Model("extractor_drill")
    base_plate(m, 14, 14, 0, 0)
    for a in (-1, 1):
        for c in (-1, 1):
            m.add("hull", box(0.9, 14.6, 0.9, b=0.14).rx(-c * 9).rz(a * 9).at(a * 3.5 - 1.4, 7.6, c * 3.5))
    for y, s in ((4.2, 7.6), (8.4, 6.2), (12.0, 5.0)):
        for a in (-1, 1):
            m.add("steel", box(s, 0.45, 0.45, -1.4, y, a * s / 2, b=0.08))
            m.add("steel", box(0.45, 0.45, s, -1.4 + a * s / 2, y, 0, b=0.08))
    for a in (-1, 1):
        L = 8.6
        m.add("steel", box(L, 0.28, 0.28).rz(32).at(-1.4, 6.3, a * 3.5))
        m.add("steel", box(L, 0.28, 0.28).rz(-32).at(-1.4, 6.3, a * 3.5))
    m.add("trim", box(5.6, 1.5, 5.6, -1.4, 14.6, 0, b=0.25))
    m.add("dark", box(3.6, 2.2, 3.0, -1.4, 16.3, 0, b=0.25))
    m.add("neon", box(3.7, 0.3, 2.0, -1.4, 16.6, 0))
    m.joint("bob", "slide", (-1.4, 8, 0), "Y", amp=1.5, speed=0.4)
    m.joint("drill", "spin", (-1.4, 8, 0), "Y", speed=1.8, parent="bob")
    m.add("dark", box(3.2, 2.0, 3.2, -1.4, 10.6, 0, b=0.25), "bob")
    m.add("neon", box(3.3, 0.35, 1.2, -1.4, 10.6, 0) + box(1.2, 0.35, 3.3, -1.4, 10.6, 0), "bob")
    m.add("steel", cyl(0.6, 5, -1.4, 7.4, 0, n=12), "drill")
    m.add("steel", lathe([(0, 1.6), (0.35, 2.4), (1.5, 4.6), (1.6, 5.2), (0.7, 5.6)], 12).at(-1.4, 0, 0), "drill")
    for i in range(10):
        m.add("res", box(1.35, 0.22, 0.45, 0.75 + 0.09 * i, 0, 0, b=0.04).rx(20).sc(0.55 + i * 0.05, 1, 1).at(0, 2.5 + i * 0.3, 0).ry(40 * i).at(-1.4, 0, 0), "drill")
    m.add("res", rock(1.3, 3, -3.4, 1.2, 2) + rock(1.1, 5, 0.4, 1.1, -2.2) + rock(0.9, 8, -3.2, 1.0, -2.0) + rock(0.8, 9, 0.6, 1, 2.3))
    m.add("dark", prism([(2.6, 0.8), (7.6, 0.8), (7.6, 2.4), (5.4, 6.8), (2.6, 6.8)], 5.4, b=0.2))
    m.add("trim", prism([(3.2, 6.9), (5.3, 6.9), (7.5, 2.5), (7.9, 2.5), (5.6, 7.4), (3.2, 7.4)], 4.2, b=0.08))
    m.add("rubber", box(0.3, 1.7, 3.6, 7.55, 3.9, 0))
    m.add("neon", box(0.2, 0.22, 4, 7.72, 5.0, 0))
    m.add("steel", pipe([(-1.4, 14.2, 2.8), (3.6, 14.2, 2.8), (4.4, 12, 2.8), (4.4, 6.6, 2.2)], 0.35, bend=0.8))
    m.light(-1.4, 10, 0).light(7.8, 5, 0, rng=9).emit("dust", -1.4, 1.6, 0).col(14, 1, 14).col(7, 15, 7, -1.4, 8, 0).col(5, 6, 5.4, 5.1, 3.6, 0).pt("pips", 5.1, 5.4, 2.8)

    m = Model("extractor_crystal")
    base_plate(m, 14, 14)
    m.add("concrete", lathe([(5.4, 0.8), (5.0, 1.8), (3.6, 2.2)], 10).at(-1.4, 0, 0))
    for i, (r, h, a, t) in enumerate(((1.3, 7.2, 0, 0), (0.9, 5, 40, 22), (0.8, 4.4, 130, 26), (0.95, 4.8, 215, 20), (0.7, 3.8, 300, 30))):
        m.add("res", crystal(r, h).rz(-t).at(0.5 if t else 0, 0, 0).ry(a).at(-1.4, 1.8, 0))
    for i in range(3):
        a = 60 + 120 * i
        g = prism([(4.8, 0.8), (6.4, 0.8), (6.2, 8), (3.6, 12.2), (2.8, 11.4), (4.8, 7.6)], 1.3, b=0.18)
        m.add("hull", g.ry(a).at(-1.4, 0, 0))
        m.add("neon", box(0.16, 5.5, 0.35, 6.36, 4.6, 0).ry(a).at(-1.4, 0, 0))
    m.add("dark", tube(3.8, 2.2, 1.4, -1.4, 12, 0, n=20, b=0.25))
    m.add("neon", tube(2.3, 2.05, 0.4, -1.4, 11.6, 0, n=20))
    m.joint("beam", "spin", (-1.4, 10, 0), "Y", speed=0.5)
    for i in range(3):
        m.add("steel", cyl(0.34, 2.0, 1.7, 10.4, 0, n=8, r2=0.1).rz(0).ry(120 * i).at(-1.4, 0, 0), "beam")
    m.add("steel", tube(2.1, 1.5, 0.5, -1.4, 11.2, 0, n=18, b=0.08), "beam")
    m.joint("beam2", "slide", (-1.4, 6, 0), "Y", amp=2.4, speed=0.3)
    m.add("steel", tube(3.3, 2.9, 0.4, -1.4, 6, 0, n=24, b=0.06), "beam2")
    m.add("neon", tube(2.92, 2.75, 0.24, -1.4, 6, 0, n=24), "beam2")
    m.add("dark", prism([(2.6, 0.8), (7.6, 0.8), (7.6, 2.4), (5.4, 6.4), (3.4, 6.4)], 5.4, b=0.2))
    m.add("glass", prism([(3.8, 6.5), (5.5, 6.5), (7.5, 2.5), (7.7, 2.6), (5.7, 6.8), (3.8, 6.8)], 3.8))
    m.add("rubber", box(0.3, 1.7, 3.6, 7.55, 3.9, 0))
    m.light(-1.4, 6, 0, "res", 22, 2.5).emit("sparkle", -1.4, 6, 0).col(14, 1, 14).col(8, 12, 8, -1.4, 6, 0).col(5, 6, 5.4, 5.1, 3.6, 0).pt("pips", 5.1, 5, 2.8)

    m = Model("mixer")
    base_plate(m, 14, 14)
    for s, r in ((-1, "resA"), (1, "resB")):
        m.add("hull", lathe([(1.1, 5.4), (2.6, 7.6), (2.7, 12), (2.3, 12.6), (0, 12.9)], 18).at(-3, 0, s * 3.4))
        m.add(r, tube(2.78, 2.6, 0.9, -3, 9.8, s * 3.4, n=18))
        m.add("glass", box(0.2, 3.4, 0.9, -0.35, 10, s * 3.4))
        m.add(r, box(0.16, 2.3, 0.6, -0.36, 9.5, s * 3.4))
        for a in (0, 90, 180, 270):
            m.add("dark", box(0.4, 7, 0.4, 2.2, 4, 0, b=0.06).ry(a + 45).at(-3, 0, s * 3.4))
        m.add("steel", pipe([(-3, 5.8, s * 3.4), (-3, 4.2, s * 3.4), (1.2, 4.2, s * 1.4)], 0.55, bend=1))
        m.add("steel", pipe([(-3, 12.6, s * 3.4), (-3, 14.4, s * 3.4), (-3, 14.4, 0)], 0.35, bend=0.8))
    m.add("steel", sphere(0.6, -3, 14.4, 0, n=12, m=8))
    m.add("dark", lathe([(3.4, 0.8), (3.6, 1.6), (3.6, 5.6), (3.2, 6)], 20).at(3.2, 0, 0))
    m.add("trim", tube(3.75, 3.4, 0.7, 3.2, 5.6, 0, n=20, b=0.1))
    m.add("core", cyl(3.0, 0.3, 3.2, 5.6, 0, n=20))
    m.joint("stir", "spin", (3.2, 7, 0), "Y", speed=0.7)
    m.add("steel", cyl(0.35, 3.4, 3.2, 7.2, 0, n=10), "stir")
    for i in range(3):
        m.add("steel", box(2.5, 0.8, 0.3, 1.3, 5.9, 0, b=0.06).ry(120 * i).at(3.2, 0, 0), "stir")
    m.add("hull", box(1.4, 1.4, 7.2, 3.2, 9, 0, b=0.2))
    for s in (-1, 1):
        m.add("hull", box(1.2, 8.6, 0.9, 3.2, 5, s * 3.9, b=0.15))
        m.add("neon", box(0.4, 6, 0.12, 3.2, 5, s * 4.38))
    m.add("dark", box(2.4, 5, 5.4, 6.4, 3.3, 0, b=0.2))
    m.add("rubber", box(0.3, 1.7, 3.6, 7.6, 3.9, 0))
    m.add("neon", box(0.2, 0.22, 4, 7.7, 5.1, 0))
    m.light(3.2, 7, 0, "core", 18, 2.2).emit("smoke", 3.2, 6.5, 0).col(14, 1, 14).col(6, 13, 12, -3, 6.5, 0).col(9, 9, 8, 3.4, 4.5, 0).pt("pips", 6.4, 4.6, 2.8)

    m = Model("collider")
    base_plate(m, 15, 15)
    m.add("hull", torus(5.2, 1.15, -0.8, 7.6, 0, n=36, m=12, axis="X"))
    for i in range(12):
        m.add("dark", tube(1.5, 1.1, 0.9, 0, 0, 0, n=12, b=0.1, axis="Y").at(5.2, 0, 0).rz(0).ry(30 * i).rz(-90).at(-0.8, 7.6, 0))
    for i in range(12):
        m.add("neon", tube(1.24, 1.0, 0.25, n=12).at(5.2, 0, 0).ry(30 * i + 15).rz(-90).at(-0.8, 7.6, 0))
    for s in (-1, 1):
        m.add("dark", prism([(-2.4, 0), (2.4, 0), (1.3, 3.8), (-1.3, 3.8)], 2.0, b=0.2).at(-0.8, 0.8, s * 3.6))
    m.joint("in", "spin", (-0.8, 7.6, 0), "X", speed=0.9)
    m.add("steel", torus(3.4, 0.24, -0.8, 7.6, 0, n=30, m=6, axis="X"), "in")
    for i in range(3):
        m.add("steel", box(0.3, 3.2, 0.3, 0, 1.8, 0).rx(120 * i).at(-0.8, 7.6, 0), "in")
        m.add("res", sphere(0.5, 0, 3.4, 0, n=10, m=6).rx(120 * i).at(-0.8, 7.6, 0), "in")
    m.joint("core", "slide", (-0.8, 7.6, 0), "X", amp=0.3, speed=0.8)
    m.add("core", sphere(1.2, -0.8, 7.6, 0, n=16, m=10), "core")
    m.add("steel", pipe([(0.4, 7.6, 0), (3.6, 7.6, 0), (5.6, 6, 0), (6, 4.4, 0)], 0.6, bend=1.2))
    m.add("dark", box(3.2, 4.6, 5.4, 6.2, 3.1, 0, b=0.22))
    m.add("trim", box(3.3, 0.6, 5.5, 6.2, 4.6, 0, b=0.1))
    m.add("rubber", box(0.3, 1.7, 3.6, 7.7, 3.9, 0))
    m.add("neon", box(0.2, 0.22, 4, 7.86, 5.2, 0))
    m.light(-0.8, 7.6, 0, "core", 26, 3).emit("energy", -0.8, 7.6, 0).col(15, 1, 15).col(4, 13, 13, -0.8, 7, 0).col(4, 5, 5.4, 6, 3, 0).pt("pips", 6.2, 3.4, 2.75)

    # ---------------------------------------------------------------- обработка (туннель вдоль X)
    def shell(m, L=12, W=8, H=7.4, role="hull"):
        base_plate(m, L, W + 2)
        for s in (-1, 1):
            m.add(role, box(L - 0.8, H - 1.2, 1.5, 0, 0.8 + (H - 1.2) / 2, s * (W / 2 - 0.75), b=0.25))
            m.add("steel", panel_lines(L - 2, H - 3, 6, s * (W / 2 + 0.02), H / 2 + 0.4))
            m.add("neon", box(L - 2.4, 0.22, 0.16, 0, 1.5, s * (W / 2 + 0.03)))
        m.add(role, box(L - 0.8, 1.4, W, 0, H, 0, b=0.3))
        for s in (-1, 1):
            x = s * (L / 2 - 0.35)
            m.add("dark", box(0.7, H - 0.4, 1.3, x, H / 2 + 0.4, -W / 2 + 0.75, b=0.15) + box(0.7, H - 0.4, 1.3, x, H / 2 + 0.4, W / 2 - 0.75, b=0.15))
            m.add("dark", box(0.7, 1.4, W - 0.4, x, H, 0, b=0.15))
            m.add("neon", box(0.12, 0.2, W - 3.2, s * (L / 2 + 0.02), H - 0.9, 0))
            m.add("rubber", box(0.14, 1.6, W - 3.1, s * (L / 2 - 0.5), H - 1.6, 0))
        m.col(L, H + 0.6, W + 2)

    m = Model("smelter")
    shell(m)
    m.add("dark", lathe([(3.0, 7.6), (3.1, 8.4), (2.6, 11), (2.7, 11.6), (2.2, 11.6)], 18))
    m.add("core", cyl(2.25, 0.2, 0, 11.3, 0, n=18))
    m.add("core", box(3.4, 1.7, 0.2, 0, 4.6, 4.02) + box(3.4, 1.7, 0.2, 0, 4.6, -4.02))
    for s in (-1, 1):
        m.add("dark", box(4.2, 0.4, 0.4, 0, 5.65, s * 4.05, b=0.08) + box(4.2, 0.4, 0.4, 0, 3.55, s * 4.05, b=0.08))
        for i in range(4):
            m.add("dark", box(0.22, 1.8, 0.3, -1.35 + i * 0.9, 4.6, s * 4.08))
        m.add("steel", cyl(1.0, 5.4, s * 4.2, 10.2, 0, n=14, b=0.15, r2=0.75))
        m.add("trim", tube(0.98, 0.7, 0.6, s * 4.2, 11.6, 0, n=14, b=0.08))
        m.add("neon", tube(0.86, 0.6, 0.18, s * 4.2, 12.9, 0, n=14))
        m.add("steel", pipe([(s * 3.4, 8.6, 1.4), (s * 2, 9.4, 1.4)], 0.35))
    m.light(0, 5, 5, "core", 16, 2.5).light(0, 12, 0, "core", 14, 2).emit("smoke", 4.2, 13, 0).emit("smoke", -4.2, 13, 0).emit("ember", 0, 11.6, 0).pt("pips", 0, 6.7, 4.1)

    m = Model("refinery")
    shell(m)
    m.add("glass", box(8, 3, 5.2, 0, 9.2, 0, b=0.4))
    m.add("steel", box(8.6, 0.4, 5.8, 0, 7.8, 0, b=0.1) + box(8.6, 0.5, 5.8, 0, 10.8, 0, b=0.12))
    m.joint("laser", "slide", (0, 9.6, 0), "X", amp=2.6, speed=0.35)
    m.add("steel", box(1.2, 0.8, 1.2, 0, 10, 0, b=0.12) + cyl(0.3, 1, 0, 9.2, 0, n=8, r2=0.4), "laser")
    m.add("core", cyl(0.12, 1.4, 0, 8.5, 0, n=6), "laser")
    for x in (-2.4, 0, 2.4):
        m.add("res", crystal(0.4, 1.1, x=x, y=7.95))
    for s in (-1, 1):
        m.add("dark", box(2.4, 3.2, 2.4, s * 4.4, 12.2, 0, b=0.25) if s > 0 else box(1.2, 1.2, 1.2, s * 3.4, 11.4, 0, b=0.15))
        m.add("glass", box(4.4, 1.9, 0.16, 0, 4.6, s * 4.05))
        m.add("core", box(4.0, 0.25, 0.14, 0, 4.6, s * 4.04))
    m.joint("dish", "spin", (-3.4, 12, 0), "Y", speed=0.25)
    m.add("steel", lathe([(0, 0), (0.9, 0.25), (1.5, 0.8), (1.6, 0.8), (1.0, 0.1), (0.1, -0.2)], 14).rz(35).at(-3.4, 12.6, 0), "dish")
    m.add("neon", box(2.5, 0.2, 2.5, 4.4, 12.8, 0))
    m.light(0, 9, 0, "core", 18, 2.5).emit("sparkle", 0, 8.4, 0).pt("pips", 0, 6.7, 4.1)

    m = Model("foundry")
    shell(m, H=6.6)
    for x in (-3.4, 3.4):
        for s in (-1, 1):
            m.add("steel", cyl(0.55, 8, x, 10, s * 2.6, n=12, b=0.1))
    m.add("hull", box(9.4, 2.2, 7, 0, 14.4, 0, b=0.35))
    m.add("trim", box(9.5, 0.6, 7.1, 0, 14.0, 0, b=0.1))
    m.add("dark", cyl(1.6, 1.8, 0, 16, 0, n=16, b=0.2))
    m.joint("press", "slide", (0, 10.6, 0), "Y", amp=1.7, speed=0.5)
    m.add("dark", box(8.6, 1.7, 6.4, 0, 10.4, 0, b=0.3), "press")
    m.add("neon", box(8.7, 0.24, 4.4, 0, 10.4, 0) + box(6.4, 0.24, 6.5, 0, 10.4, 0), "press")
    m.add("steel", cyl(0.95, 3.4, 0, 12.4, 0, n=14), "press")
    m.add("core", box(5.2, 0.25, 3.6, 0, 7.4, 0))
    m.add("dark", tube(3, 2.6, 0.4, 0, 7.45, 0, n=4).ry(45).sc(1.35, 1, 0.95))
    m.joint("g1", "spin", (0, 4.2, 4.3), "Z", speed=0.3)
    m.joint("g2", "spin", (2.78, 4.2, 4.3), "Z", speed=-0.45, phase=0.5)
    m.add("steel", gear(1.7, 0.4, 14, axis="Z").at(0, 4.2, 4.3), "g1")
    m.add("trim", gear(1.2, 0.4, 10, axis="Z").at(2.78, 4.2, 4.3), "g2")
    m.light(0, 8.2, 0, "core", 18, 2.8).emit("ember", 0, 7.6, 0).emit("spark", 0, 7.8, 0).col(10, 9, 7, 0, 11, 0).pt("pips", -3.6, 5.4, 4.1)

    m = Model("assembler")
    shell(m, H=7)
    m.add("dark", lathe([(4.4, 7.6), (4.5, 8.2), (3.9, 8.8), (3.4, 8.8)], 8).ry(22.5))
    m.add("glass", sphere(3.5, 0, 8.8, 0, n=20, m=7, lo=0, hi=90))
    m.joint("core", "slide", (0, 10.2, 0), "Y", amp=0.25, speed=0.7)
    m.add("core", sphere(0.95, 0, 10.2, 0, n=14, m=8), "core")
    for nm, ax, sp, R in (("a", "X", 0.9, 1.9), ("b", "Z", -0.7, 2.4)):
        m.joint(nm, "spin", (0, 10.2, 0), ax, speed=sp)
        m.add("steel", torus(R, 0.13, 0, 10.2, 0, n=26, m=6), nm)
        m.add("neon", box(0.4, 0.4, 0.4, R, 10.2, 0, b=0.06) + box(0.4, 0.4, 0.4, -R, 10.2, 0, b=0.06), nm)
    for i in range(4):
        m.add("hull", prism([(3.9, 7.6), (5.2, 7.6), (4.6, 10.6), (3.4, 12.8), (3.1, 12.4), (4.0, 10.2)], 0.8, b=0.1).ry(90 * i + 45))
        m.add("neon", box(0.5, 0.5, 0.5, 3.2, 12.7, 0, b=0.08).ry(90 * i + 45))
    for s in (-1, 1):
        m.add("glass", box(6, 1.9, 0.16, 0, 4.4, s * 4.05))
        m.add("neon", box(5.6, 0.16, 0.14, 0, 3.8, s * 4.04) + box(5.6, 0.16, 0.14, 0, 5.0, s * 4.04))
    m.light(0, 10.2, 0, "core", 24, 3.2).emit("energy", 0, 10.2, 0).col(8, 5, 8, 0, 10, 0).pt("pips", 0, 6.3, 4.1)

    # ---------------------------------------------------------------- лента
    m = Model("conveyor")  # секция длиной 8 вдоль X
    for s in (-1, 1):
        m.add("hull", prism([(-0.35, 0), (0.35, 0), (0.35, 1.05), (0.15, 1.25), (-0.35, 1.25)], 8, b=0.06).ry(90 * s).at(0, 2.2, s * 2.25))
        m.add("neon", box(7.96, 0.14, 0.1, 0, 2.75, s * 2.64))
        for x in (-2.6, 2.6):
            m.add("dark", box(0.6, 2.4, 0.5, x, 1.2, s * 2.0, b=0.08))
            m.add("steel", box(1.3, 0.24, 1.0, x, 0.12, s * 2.0, b=0.05))
        m.add("steel", box(0.3, 0.3, 4.2, s * 2.6, 1.0, 0))
    m.add("rubber", box(8, 0.35, 3.9, 0, 2.8, 0))
    for i in range(8):
        m.add("steel", cyl(0.17, 3.96, -3.5 + i, 2.5, 0, n=6, axis="Z"))

    m = Model("conveyor_joint")  # узел поворота/слияния
    m.add("hull", box(5.4, 1.2, 5.4, 0, 2.2, 0, b=0.2))
    m.add("rubber", cyl(2.0, 0.3, 0, 2.86, 0, n=20))
    m.add("neon", tube(2.25, 2.02, 0.2, 0, 2.9, 0, n=20))
    m.add("dark", cyl(1.5, 2, 0, 1, 0, n=12, b=0.15))
    m.add("steel", cyl(2.1, 0.3, 0, 0.15, 0, n=12, b=0.08))

    m = Model("arm")  # манипулятор: лента находится в -Z
    m.add("dark", lathe([(2.1, 0), (2.1, 0.7), (1.5, 1.2), (1.4, 2.2)], 16))
    m.add("warn", tube(2.14, 1.9, 0.25, 0, 0.45, 0, n=16))
    m.joint("yaw", "swing", (0, 2.2, 0), "Y", amp=55, speed=0.22)
    m.add("hull", cyl(1.35, 1.0, 0, 2.7, 0, n=16, b=0.15), "yaw")
    for s in (-1, 1):
        m.add("hull", box(0.5, 2.2, 1.6, s * 0.95, 4, 0, b=0.15), "yaw")
    m.joint("sh", "swing", (0, 4.6, 0), "X", amp=16, speed=0.44, parent="yaw", phase=0.25)
    m.add("steel", cyl(0.7, 2.5, 0, 4.6, 0, n=14, b=0.1, axis="X"), "sh")
    m.add("trim", box(1.1, 4.8, 1.1, 0, 2.2, 0, b=0.2).rx(-18).at(0, 4.6, 0), "sh")
    m.add("neon", box(1.16, 3.0, 0.3, 0, 2.2, 0).rx(-18).at(0, 4.6, 0), "sh")
    ey, ez = 4.6 + 4.6 * math.cos(math.radians(18)), -4.6 * math.sin(math.radians(18))
    m.joint("el", "swing", (0, ey, ez), "X", amp=20, speed=0.44, parent="sh", phase=0.6)
    m.add("steel", cyl(0.62, 1.7, 0, ey, ez, n=14, b=0.08, axis="X"), "el")
    m.add("hull", box(0.85, 0.85, 4.2, 0, ey - 0.75, ez - 2.0, b=0.15).rx(0), "el")
    m.add("dark", cyl(0.42, 1.2, 0, ey - 1.2, ez - 3.9, n=10), "el")
    for s in (-1, 1):
        m.add("steel", box(0.22, 1.3, 0.5, s * 0.5, ey - 2.3, ez - 3.9, b=0.05).rz(0), "el")
    m.add("neon", cyl(0.5, 0.16, 0, ey - 1.75, ez - 3.9, n=10), "el")
    m.emit("spark", 0, 3.6, -5).light(0, 5, -2, rng=9, br=1).col(3.6, 7, 3.6).pt("pips", 0, 1.7, 1.5)

    m = Model("sorter")  # арка-сканер над лентой
    for s in (-1, 1):
        m.add("hull", box(5.4, 7.4, 1.4, 0, 3.7, s * 3.7, b=0.25))
        m.add("glass", box(3.6, 2.0, 0.14, 0, 5.2, s * 4.44))
        m.add("neon", box(0.3, 1.4, 0.12, -1.1, 5.2, s * 4.42) + box(0.3, 0.9, 0.12, 0, 5.0, s * 4.42) + box(0.3, 1.7, 0.12, 1.1, 5.3, s * 4.42))
        m.add("dark", box(6.2, 0.6, 2.4, 0, 0.3, s * 3.8, b=0.12))
    m.add("hull", box(5.4, 1.8, 8.8, 0, 7.6, 0, b=0.35))
    m.add("trim", box(5.5, 0.5, 8.9, 0, 7.4, 0, b=0.1))
    m.add("core", box(0.18, 0.18, 6.0, 0, 6.6, 0))
    m.joint("scan", "slide", (0, 6.4, 0), "X", amp=1.9, speed=0.6)
    m.add("holo", box(0.06, 3.2, 5.9, 0, 4.9, 0), "scan")
    m.add("dark", box(0.8, 0.4, 6, 0, 6.5, 0, b=0.08), "scan")
    m.joint("dish", "spin", (0, 9, 0), "Y", speed=0.4)
    m.add("steel", cyl(0.25, 1.4, 0, 9, 0, n=8) + box(2.6, 0.7, 0.2, 0, 9.8, 0, b=0.05), "dish")
    m.add("neon", box(2.2, 0.2, 0.24, 0, 9.8, 0), "dish")
    m.light(0, 6, 0, "core", 12, 2).col(5.6, 8, 1.8, 0, 4, 3.7).col(5.6, 8, 1.8, 0, 4, -3.7).col(5.6, 2, 9, 0, 7.6, 0).pt("pips", 0, 8.0, 4.46)

    # ---------------------------------------------------------------- склад, офис, лаборатория, космопорт
    m = Model("warehouse")
    base_plate(m, 26, 14, h=0.8)
    m.add("concrete", box(24, 1.6, 12, 0, 1.4, 0, b=0.2))
    for i in range(3):
        x = -8 + 8 * i
        m.add("hull", lathe([(3.4, 2.2), (3.5, 3), (3.5, 13), (3.2, 14), (1.2, 15.4), (0, 15.6)], 22).at(x, 0, -1))
        for y in (4, 7.4, 10.8):
            m.add("steel", tube(3.68, 3.4, 0.5, x, y, -1, n=22, b=0.1))
        m.add("dark", box(1.8, 9.4, 0.5, x, 8, 2.4, b=0.12))
        m.add("glass", box(1.3, 8.8, 0.3, x, 8, 2.62))
        m.add("neon", tube(1.4, 1.1, 0.25, x, 15.2, -1, n=16))
        m.add("steel", pipe([(x, 15.4, -1), (x, 17, -1)], 0.4))
    m.add("steel", pipe([(-8, 17, -1), (8, 17, -1)], 0.55))
    m.add("steel", pipe([(8, 17, -1), (11.4, 17, -1), (11.4, 2, -1)], 0.45, bend=1))
    for s in (-1, 1):
        m.add("dark", box(0.5, 5, 0.5, s * 12.2, 3.5, 6, b=0.08))
    m.add("steel", pipe([(-12.2, 6, 6), (12.2, 6, 6)], 0.12) + pipe([(-12.2, 4.6, 6), (12.2, 4.6, 6)], 0.12))
    m.add("trim", box(5.4, 2.4, 4.6, 0, 3.6, -6.2, b=0.3))
    m.add("rubber", box(4.2, 1.9, 0.3, 0, 3.7, -8.45))
    m.add("neon", box(4.8, 0.2, 0.2, 0, 5.0, -8.5))
    m.light(-8, 8, 4, rng=12).light(8, 8, 4, rng=12).col(26, 2.4, 14).col(23, 14, 7.2, 0, 9, -1).pt("pips", 0, 2.1, 6.1)
    for i in range(3):
        m.pt("gauge%d" % (i + 1), -8 + 8 * i, 3.7, 2.72)

    m = Model("office")
    base_plate(m, 20, 16, warn=False)
    m.add("concrete", box(18.4, 0.7, 14.4, 0, 1.1, 0, b=0.15))
    m.add("hull", box(17, 1.1, 13, 0, 1.9, 0, b=0.2))
    m.add("glass", box(16, 4.6, 12, 0, 4.7, 0, b=0.1))
    for x in (-8, -4, 4, 8):
        for s in (-1, 1):
            m.add("dark", box(0.4, 4.8, 0.4, x, 4.7, s * 6.05, b=0.06))
    for z in (-3, 3):
        for s in (-1, 1):
            m.add("dark", box(0.4, 4.8, 0.4, s * 8.05, 4.7, z, b=0.06))
    m.add("hull", box(18.4, 1.3, 14.4, 0, 7.6, 0, b=0.35))
    m.add("neon", box(18.6, 0.18, 14.6, 0, 7.3, 0))
    m.add("glass", box(10.4, 4.2, 8.6, 2.6, 10.3, -1.2, b=0.1))
    for x in (-2.4, 0.9, 4.3, 7.6):
        for s in (-1, 1):
            m.add("dark", box(0.34, 4.4, 0.34, x, 10.3, -1.2 + s * 4.35, b=0.05))
    m.add("trim", box(11.8, 1.0, 10, 2.6, 12.9, -1.2, b=0.3))
    m.add("neon", box(11.95, 0.16, 10.15, 2.6, 12.7, -1.2))
    m.add("steel", pipe([(6.8, 13.2, -4), (6.8, 18.4, -4)], 0.16) + box(1.8, 0.14, 0.14, 6.8, 16, -4) + box(1.2, 0.14, 0.14, 6.8, 17, -4))
    m.add("neon", sphere(0.32, 6.8, 18.6, -4, n=10, m=6))
    add_vent(m, 2.4, 1.4, -0.6, 14.2, -3, ry=90)
    m.add("dark", box(2, 1.4, 2.2, -0.8, 14.0, -3, b=0.15))
    # терраса с лаунджем
    m.add("steel", pipe([(-8.6, 9.6, 6.6), (-3.6, 9.6, 6.6)], 0.1) + pipe([(-8.6, 9.6, 6.6), (-8.6, 9.6, -6.6)], 0.1))
    for p in ((-8.6, 6.6), (-3.8, 6.6), (-8.6, 0), (-8.6, -6.6)):
        m.add("steel", box(0.16, 1.5, 0.16, p[0], 8.9, p[1]))
    m.add("trim", box(3, 0.6, 1.2, -6.4, 8.55, 3.6, b=0.15) + box(3, 1.2, 0.4, -6.4, 9, 4.2, b=0.12))
    m.joint("holo", "spin", (-5.4, 11, 0), "Y", speed=0.12)
    m.add("neon", (gear(1.5, 0.3, 10, axis="X")).at(-5.4, 11, 0), "holo")
    m.add("dark", cyl(0.9, 0.5, -5.4, 8.5, 0, n=12, b=0.1))
    # дверь
    m.add("dark", box(5.4, 5, 0.8, 0, 3.7, 6.3, b=0.15))
    m.joint("doorL", "door", (-1.1, 3.5, 6.75), "X", amp=-1.7)
    m.joint("doorR", "door", (1.1, 3.5, 6.75), "X", amp=1.7)
    m.add("steel", box(2.0, 4.1, 0.2, -1.05, 3.4, 6.78, b=0.05), "doorL")
    m.add("steel", box(2.0, 4.1, 0.2, 1.05, 3.4, 6.78, b=0.05), "doorR")
    m.add("neon", box(0.12, 3.2, 0.24, -0.35, 3.4, 6.8), "doorL")
    m.add("neon", box(0.12, 3.2, 0.24, 0.35, 3.4, 6.8), "doorR")
    m.add("neon", box(4.6, 0.22, 0.2, 0, 5.85, 6.75))
    m.light(0, 6, 8, rng=16).light(2.6, 10, 3, rng=14).col(20, 1.4, 16).col(17, 7, 12.6, 0, 4.6, 0).col(11, 5, 9.6, 2.6, 10.6, -1.2).pt("sign", 0, 9.6, 7.0)

    m = Model("lab")
    base_plate(m, 18, 16, warn=False)
    m.add("hull", box(15, 5, 12, 0, 3.4, -0.6, b=0.5))
    m.add("dark", box(15.2, 0.8, 12.2, 0, 1.4, -0.6, b=0.15))
    m.add("glass", box(6, 2.4, 0.3, -3.6, 4, 5.5) + box(4, 2.4, 0.3, 4.4, 4, 5.5))
    m.add("neon", box(15.1, 0.2, 12.1, 0, 5.2, -0.6))
    m.add("steel", lathe([(4.9, 5.8), (5.0, 6.4), (4.6, 6.7)], 24).at(-1.6, 0, -1))
    m.add("glass", sphere(4.6, -1.6, 6.5, -1, n=24, m=8, lo=0, hi=90))
    m.add("dark", torus(4.65, 0.12, -1.6, 6.5, -1, n=24, m=6, axis="X", arc=180, start=90) + torus(4.65, 0.12, -1.6, 6.5, -1, n=24, m=6, axis="Z", arc=180, start=0))
    for i in range(12):  # спираль ДНК
        a = i * 32
        m.add("core", sphere(0.3, 1.0, 6.9 + i * 0.29, 0, n=8, m=5).ry(a), "dna")
        m.add("neon", sphere(0.3, -1.0, 6.9 + i * 0.29, 0, n=8, m=5).ry(a), "dna")
        m.add("steel", box(1.8, 0.09, 0.09, 0, 6.9 + i * 0.29, 0).ry(a), "dna")
    m.joint("dna", "spin", (-1.6, 8, -1), "Y", speed=0.25)
    for r in ("core", "neon", "steel"):
        m.parts[("dna", r)] = m.parts[("dna", r)].at(-1.6, 0, -1)
    for z in (-4, -0.6, 2.8):
        m.add("steel", cyl(0.95, 3.8, 5.4, 7.8, z, n=14, b=0.3))
        m.add("glass", cyl(1.02, 1.6, 5.4, 7.9, z, n=14))
        m.add("core", cyl(0.98, 1.0, 5.4, 7.6, z, n=14))
    m.add("dark", box(3.4, 4.4, 0.6, 1.0, 3.2, 5.5, b=0.12))
    m.joint("doorL", "door", (0.3, 3, 5.86), "X", amp=-1.2)
    m.joint("doorR", "door", (1.7, 3, 5.86), "X", amp=1.2)
    m.add("steel", box(1.35, 3.6, 0.18, 0.3, 3, 5.86, b=0.04), "doorL")
    m.add("steel", box(1.35, 3.6, 0.18, 1.7, 3, 5.86, b=0.04), "doorR")
    m.light(-1.6, 9, -1, "core", 18, 2.5).light(1, 5, 7, rng=12).emit("bubble", 5.4, 9.8, -0.6).col(18, 0.8, 16).col(15, 5.4, 12, 0, 3.4, -0.6).col(8, 4, 8, -1.6, 8, -1).pt("pips", 4.4, 2.2, 5.5)

    m = Model("cargo_station")
    base_plate(m, 34, 26, h=1)
    m.add("concrete", lathe([(9.6, 1), (9.4, 1.8), (8.6, 2)], 32).at(4, 0, 0))
    m.add("neon", tube(8.4, 8.0, 0.2, 4, 2.02, 0, n=36))
    m.add("warn", tube(9.3, 8.9, 0.12, 4, 1.98, 0, n=36))
    for i in range(4):
        m.add("trim", box(3, 0.14, 0.9, 5.2, 2.04, 0).ry(90 * i).at(4, 0, 0))
    m.add("hull", box(7, 9, 20, -12, 5.5, 0, b=0.5))
    m.add("glass", box(0.3, 3, 14, -8.4, 7.4, 0))
    m.add("neon", box(7.1, 0.24, 20.1, -12, 9.2, 0))
    m.add("dark", box(6, 2.6, 8, -12, 11.2, -4, b=0.4))
    m.add("steel", pipe([(-12, 12, -4), (-12, 19, -4)], 0.3))
    m.joint("radar", "spin", (-12, 19, -4), "Y", speed=0.2)
    m.add("steel", lathe([(0, 0), (1.6, 0.4), (2.8, 1.4), (2.95, 1.4), (1.8, 0.2), (0.2, -0.3)], 18).rz(-55).at(-12, 19.4, -4), "radar")
    m.add("neon", sphere(0.3, -10.6, 20.4, -4, n=8, m=5), "radar")
    # портальный кран
    for s in (-1, 1):
        m.add("trim", box(1, 16, 1, 4, 9, s * 11.4, b=0.15))
        m.add("trim", box(4, 0.8, 1.4, 4, 1.4, s * 11.4, b=0.15))
        m.add("steel", box(6.4, 0.4, 0.4).rz(52).at(6, 5, s * 11.4))
    m.add("trim", box(1.6, 1.6, 24, 4, 17.4, 0, b=0.2))
    m.joint("trolley", "slide", (4, 16, 0), "Z", amp=7, speed=0.06)
    m.add("dark", box(2.6, 1.2, 2.6, 4, 16.2, 0, b=0.2), "trolley")
    for s in (-1, 1):
        m.add("steel", box(0.1, 5, 0.1, 4 + s * 0.7, 13.2, 0), "trolley")
    m.add("res", box(3.2, 2.2, 3.2, 4, 9.8, 0, b=0.15), "trolley")
    m.add("neon", box(3.3, 0.2, 3.3, 4, 9.8, 0), "trolley")
    m.light(4, 3, 0, rng=26, br=2).light(-8, 7, 0, rng=16).col(34, 1, 26).col(19, 1, 19, 4, 1.5, 0).col(7, 12, 20, -12, 6, 0).col(4, 17, 1.4, 4, 8.5, 11.4).col(4, 17, 1.4, 4, 8.5, -11.4).pt("ship", 4, 2.2, 0)

    m = Model("cargo_ship")
    m.add("hull", prism([(-6.4, 0.6), (-5.6, 0), (4, 0), (7.6, 1.4), (7.2, 2), (4.2, 3.4), (-5.6, 3.4), (-6.6, 2.6)], 4.6, b=0.4).at(0, 1, 0))
    m.add("glass", prism([(3.4, 3.2), (6.4, 2.0), (6.6, 2.3), (4.2, 4.0), (3.0, 4.0)], 3.2, b=0.12).at(0, 1, 0))
    for s in (-1, 1):
        m.add("trim", prism([(-5.4, 0), (1.4, 0), (-2.6, 0.5), (-5.6, 0.5)], 3.4, b=0.08).rx(s * -6).at(0, 2.4, s * 3.8))
        m.add("dark", cyl(1.0, 4.2, -4.2, 2.6, s * 5.4, n=14, b=0.2, axis="X"))
        m.add("neon", cyl(0.75, 0.3, -6.35, 2.6, s * 5.4, n=14, axis="X"))
        m.add("steel", box(0.4, 1.3, 0.4, 3, 0.6, s * 1.6) + box(0.4, 1.3, 0.4, -4, 0.6, s * 1.6))
    m.add("res", box(5.6, 1.2, 3.4, -1.6, 4.8, 0, b=0.15))
    m.add("neon", box(8, 0.16, 4.7, -0.8, 2.2, 0))
    m.emit("thrust", -6.8, 2.6, 5.4).emit("thrust", -6.8, 2.6, -5.4)

    # ---------------------------------------------------------------- участок
    m = Model("upgrade_core")  # семь шкал уровней по 15 сегментов строятся клиентом поверх
    m.add("dark", lathe([(7.6, 0), (7.6, 0.6), (6.8, 1.2), (3, 1.4)], 14))
    m.add("trim", tube(7.7, 7.3, 0.3, 0, 0.75, 0, n=28))
    m.add("neon", tube(3.4, 3.0, 0.2, 0, 1.42, 0, n=24))
    m.add("hull", lathe([(2.4, 1.3), (1.6, 3.4), (1.4, 5)], 7))
    m.joint("orb", "slide", (0, 8, 0), "Y", amp=0.4, speed=0.3)
    m.joint("orbs", "spin", (0, 8, 0), "Y", speed=0.3, parent="orb")
    m.add("core", (crystal(1.2, 2.4) + crystal(1.2, 2.4).rx(180)).at(0, 8, 0), "orbs")
    m.joint("ring", "spin", (0, 8, 0), "Y", speed=-0.15)
    m.add("steel", torus(2.6, 0.16, 0, 8, 0, n=28, m=6), "ring")
    for i in range(7):
        m.add("dark", box(1.5, 0.5, 1.5, 5.4, 1.4, 0, b=0.12).ry(i * 360 / 7))
    m.light(0, 8, 0, "core", 20, 2.5).col(14, 1.3, 14).col(4, 9, 4)

    m = Model("pad")
    m.add("dark", lathe([(3.0, 0), (3.0, 0.3), (2.6, 0.5), (2.3, 0.5)], 24))
    m.add("neon", tube(2.45, 2.2, 0.16, 0, 0.5, 0, n=28))
    m.add("glass", cyl(2.2, 0.1, 0, 0.46, 0, n=24))
    for i in range(4):
        m.add("steel", box(0.8, 0.24, 1.1, 2.9, 0.26, 0, b=0.06).ry(90 * i + 45))

    m = Model("gate")  # въездные ворота участка, проезд по Z
    for s in (-1, 1):
        m.add("hull", prism([(-1.8, 0), (2.2, 0), (1.6, 9), (0.2, 13), (-1.8, 13)], 3.4, b=0.3).sc(s, 1, 1).at(s * 10, 0, 0))
        m.add("dark", box(5.4, 1.4, 5, s * 10, 0.7, 0, b=0.25))
        m.add("neon", box(0.24, 9, 0.3, s * 8.1, 5.6, 1.6) + box(0.24, 9, 0.3, s * 8.1, 5.6, -1.6))
        m.add("trim", box(1.2, 4, 3.6, s * 10.6, 6, 0, b=0.2))
        m.joint("wing%d" % s, "door", (s * 4, 4, 0), "X", amp=s * 6.6)
        m.add("steel", box(7.4, 6.6, 0.5, s * 3.95, 4.0, 0, b=0.12), "wing%d" % s)
        m.add("dark", box(6.4, 0.5, 0.7, s * 3.95, 2.4, 0, b=0.08) + box(6.4, 0.5, 0.7, s * 3.95, 5.8, 0, b=0.08), "wing%d" % s)
        m.add("neon", box(5.6, 0.2, 0.76, s * 3.95, 4.1, 0), "wing%d" % s)
        m.add("warn", box(0.4, 6.4, 0.62, s * 0.5, 4.0, 0), "wing%d" % s)
        m.light(s * 7.6, 6, 0, rng=14)
        m.col(5.4, 13, 5, s * 10, 6.5, 0)
    m.add("hull", box(24, 2.6, 3, 0, 14.2, 0, b=0.4))
    m.add("trim", box(24.1, 0.5, 3.1, 0, 13.4, 0, b=0.1))
    m.add("dark", box(16, 3.6, 0.8, 0, 17, 0, b=0.2))
    m.add("neon", box(16.4, 0.2, 0.9, 0, 15.3, 0) + box(16.4, 0.2, 0.9, 0, 18.8, 0))
    m.col(24, 6, 3, 0, 16, 0).pt("sign", 0, 17, 0.45)

    m = Model("fence")  # секция 10
    m.add("dark", box(0.8, 5.4, 0.8, -5, 2.7, 0, b=0.12))
    m.add("concrete", box(10, 1.2, 0.9, 0, 0.6, 0, b=0.12))
    m.add("glass", box(9.0, 2.9, 0.16, 0, 2.9, 0))
    m.add("steel", box(9.4, 0.3, 0.4, 0, 4.5, 0, b=0.06))
    m.add("neon", box(9.4, 0.12, 0.2, 0, 4.75, 0))
    m.add("neon", box(0.5, 0.4, 0.5, -5, 5.5, 0, b=0.08))

    m = Model("debris")  # заброшенный участок до покупки территории
    import random
    rnd = random.Random(7)
    for i in range(9):
        a, r = rnd.random() * 360, 2 + rnd.random() * 6
        m.add("concrete", rock(0.8 + rnd.random() * 1.3, i, r, 0.6, 0, 0.7).ry(a))
    for i in range(6):
        g = box(0.35, 0.35, 5 + rnd.random() * 4, b=0.05).rx(rnd.random() * 40 - 10).ry(rnd.random() * 360)
        m.add("rust", g.at(rnd.random() * 10 - 5, 1.2, rnd.random() * 10 - 5))
    m.add("rust", lathe([(1.6, 0), (1.7, 0.4), (1.6, 3.6), (1.3, 3.6)], 12).rz(74).at(-3, 1.6, 3))
    m.add("rust", box(4.2, 2.6, 3, 3.4, 1.2, -2.6, b=0.2).rz(9).ry(20))
    m.add("rust", gear(2.2, 0.6, 10).rx(70).at(4.6, 1.6, 3.2))
    m.add("concrete", box(5, 0.5, 3.6, 0, 0.6, -5, b=0.1).rz(12).ry(35))

    # ---------------------------------------------------------------- роботы
    m = Model("robot")
    m.joint("bob", "slide", (0, 2, 0), "Y", amp=0.08, speed=1.2)
    for s in (-1, 1):
        m.joint("w%d" % s, "spin", (s * 0.95, 0.62, 0), "X", speed=1.0)
        m.add("rubber", cyl(0.62, 0.5, s * 0.95, 0.62, 0, n=14, b=0.1, axis="X"), "w%d" % s)
        m.add("neon", tube(0.34, 0.22, 0.54, s * 0.95, 0.62, 0, n=12, axis="X"), "w%d" % s)
        m.add("steel", box(0.3, 1.0, 0.5, s * 0.62, 1.1, 0, b=0.06), "bob")
        m.add("dark", pipe([(s * 0.95, 2.4, 0), (s * 1.3, 2.0, 0.2), (s * 1.25, 1.6, 0.8)], 0.15, bend=0.2), "bob")
        m.add("trim", box(0.34, 0.34, 0.5, s * 1.22, 1.55, 1.0, b=0.06), "bob")
    m.add("hull", box(1.7, 1.5, 1.4, 0, 2.1, 0, b=0.3), "bob")
    m.add("dark", cyl(0.45, 0.35, 0, 3.0, 0, n=12), "bob")
    m.joint("head", "swing", (0, 3.2, 0), "Y", amp=22, speed=0.18, parent="bob")
    m.add("hull", box(1.9, 1.25, 1.4, 0, 3.75, 0, b=0.32), "head")
    m.add("dark", box(1.5, 0.8, 0.2, 0, 3.75, 0.68, b=0.09), "head")
    m.add("neon", (box(0.3, 0.4, 0.1, 0.38, 3.78, 0.8, b=0.05)).mx(), "head")
    m.add("steel", pipe([(0.6, 4.3, 0), (0.75, 5.0, 0)], 0.06), "head")
    m.add("neon", sphere(0.16, 0.76, 5.05, 0, n=8, m=5), "head")
    m.add("trim", box(1.0, 0.5, 0.2, 0, 2.2, 0.72, b=0.06), "bob")

    m = Model("drone")
    m.joint("bob", "slide", (0, 4, 0), "Y", amp=0.3, speed=0.6)
    m.add("hull", lathe([(0, 3.4), (0.8, 3.5), (1.15, 4), (0.9, 4.45), (0, 4.6)], 16), "bob")
    m.add("neon", torus(1.12, 0.08, 0, 4, 0, n=24, m=6), "bob")
    m.add("dark", sphere(0.36, 0, 3.7, 0.86, n=10, m=6), "bob")
    m.add("core", sphere(0.2, 0, 3.7, 1.12, n=8, m=5), "bob")
    for i in range(4):
        a = 45 + 90 * i
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        m.add("steel", box(1.5, 0.16, 0.22, 1.6, 4.1, 0, b=0.03).ry(-a), "bob")
        m.add("trim", tube(0.95, 0.82, 0.3, 2.6 * c, 4.2, 2.6 * s, n=16), "bob")
        m.joint("p%d" % i, "spin", (2.6 * c, 4.2, 2.6 * s), "Y", speed=6 if i % 2 else -6, parent="bob")
        m.add("steel", box(1.5, 0.05, 0.2, 2.6 * c, 4.25, 2.6 * s), "p%d" % i)
    m.add("steel", pipe([(0.5, 3.5, 0), (0.6, 2.7, 0), (0.25, 2.4, 0)], 0.07) + pipe([(-0.5, 3.5, 0), (-0.6, 2.7, 0), (-0.25, 2.4, 0)], 0.07), "bob")

    m = Model("sentinel")
    m.joint("bob", "slide", (0, 3.4, 0), "Y", amp=0.25, speed=0.45)
    m.add("hull", sphere(1.15, 0, 3.4, 0, n=18, m=10), "bob")
    m.add("dark", cyl(0.75, 0.3, 0, 3.4, 1.0, n=16, b=0.08, axis="Z"), "bob")
    m.add("core", cyl(0.5, 0.36, 0, 3.4, 1.02, n=16, b=0.1, axis="Z"), "bob")
    for nm, ax, sp, R in (("ra", "Y", 0.6, 1.8), ("rb", "X", -0.5, 2.15)):
        m.joint(nm, "spin", (0, 3.4, 0), ax, speed=sp, parent="bob")
        m.add("steel", tube(R, R - 0.16, 0.3, 0, 3.4, 0, n=28), nm)
        m.add("neon", box(0.3, 0.42, 0.5, R, 3.4, 0, b=0.05) + box(0.3, 0.42, 0.5, -R, 3.4, 0, b=0.05), nm)
    m.add("trim", prism([(-0.3, 0), (0.3, 0), (0.12, 1.1), (-0.12, 1.1)], 0.2, b=0.03).at(0, 4.45, 0), "bob")
    m.add("neon", cyl(0.4, 0.5, 0, 2.2, 0, n=12, r2=0.7), "bob")

    # ---------------------------------------------------------------- ресурсы на ленте
    Model("raw_ore").add("res", rock(0.72, 11, 0, 0.6, 0) + rock(0.5, 12, 0.5, 0.42, 0.35) + rock(0.42, 14, -0.5, 0.36, -0.3)).add("dark", rock(0.4, 13, -0.35, 0.4, 0.45))
    Model("ingot").add("res", prism([(-0.62, 0), (0.62, 0), (0.44, 0.6), (-0.44, 0.6)], 1.9, b=0.07)).add("steel", box(0.5, 0.06, 1.1, 0, 0.61, 0))
    Model("raw_crystal").add("res", crystal(0.42, 1.5) + crystal(0.3, 1.1).rz(-28).at(0.35, 0, 0) + crystal(0.26, 1.0).rz(30).at(-0.35, 0, 0.1) + crystal(0.24, 0.9).rx(30).at(0, 0, 0.35)).add("dark", rock(0.55, 4, 0, 0.12, 0, 0.4))
    g = crystal(0.55, 0.9, 8, tip=0.75) + lathe([(0.55, -0.0), (0.0, -0.75)][::-1], 8)
    Model("cut_crystal").add("res", g.at(0, 0.95, 0)).add("steel", tube(0.62, 0.5, 0.14, 0, 1.0, 0, n=8))
    Model("raw_alloy").add("resA", box(0.8, 0.7, 1.4, -0.42, 0.35, 0, b=0.08)).add("resB", box(0.8, 0.7, 1.4, 0.42, 0.35, 0, b=0.08)).add("steel", box(1.8, 0.16, 0.3, 0, 0.42, 0))
    Model("alloy").add("res", prism([(-0.7, 0), (0.7, 0), (0.7, 0.34), (0.44, 0.62), (-0.44, 0.62), (-0.7, 0.34)], 2.0, b=0.06)).add("neon", box(0.16, 0.06, 1.7, 0, 0.63, 0) + box(1.46, 0.1, 0.16, 0, 0.28, 0.6) + box(1.46, 0.1, 0.16, 0, 0.28, -0.6))
    Model("raw_core").add("dark", tube(0.7, 0.5, 0.3, 0, 0.3, 0, n=14) + tube(0.7, 0.5, 0.3, 0, 1.3, 0, n=14)).add("res", sphere(0.36, 0, 0.8, 0, n=12, m=8)).add("steel", box(0.1, 1, 0.1, 0.6, 0.8, 0).ring(3))
    Model("core").add("dark", box(1.3, 0.24, 1.3, 0, 0.12, 0, b=0.06) + box(1.3, 0.24, 1.3, 0, 1.56, 0, b=0.06)).add("steel", box(0.14, 1.4, 0.14, 0.52, 0.85, 0.52).ring(4)).add("res", sphere(0.46, 0, 0.84, 0, n=14, m=9)).add("glass", box(1.0, 1.2, 1.0, 0, 0.84, 0))
