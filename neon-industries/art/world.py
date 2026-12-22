"""Модели мира: город, хаб, районы, декор, 3D-иконки интерфейса."""
import random
from lib import *


def windows(m, sx, sz, y0, y1, step, seed, role="neon", lit=.45):
    """Ленты окон башни: часть светится, остальные — стекло."""
    r = random.Random(seed)
    y = y0
    while y < y1:
        for s in (-1, 1):
            for ax in (0, 1):
                L = (sx if ax == 0 else sz) - 3
                n = max(2, int(L // 7))
                for i in range(n):
                    if r.random() < .22:
                        continue
                    g = box(L / n - 1.2, 1.5, .3)
                    o = (i - (n - 1) / 2) * L / n
                    g = g.at(o, y, s * (sz / 2 + .05)) if ax == 0 else g.ry(90).at(s * (sx / 2 + .05), y, o)
                    m.add(role if r.random() < lit else "glass", g)
        y += step


def build():
    # ---------------------------------------------------------------- башни
    m = Model("tower_a")
    m.add("dark", box(30, 6, 30, 0, 3, 0, b=.8))
    m.add("hull", box(26, 60, 26, 0, 36, 0, b=1.6))
    m.add("dark", box(20, 40, 20, 0, 86, 0, b=1.4))
    m.add("hull", box(12, 18, 12, 0, 115, 0, b=1))
    for a in range(4):
        m.add("steel", box(2, 62, 3, 13.4, 36, 8, b=.3).ry(90 * a) + box(2, 62, 3, 13.4, 36, -8, b=.3).ry(90 * a))
        m.add("neon", box(.5, 56, .6, 14.6, 36, 8).ry(90 * a))
    windows(m, 26, 26, 12, 62, 6, 1)
    windows(m, 20, 20, 72, 104, 6, 2, "core", .35)
    m.add("neon", box(20.6, .8, 20.6, 0, 106.4, 0) + box(26.8, .8, 26.8, 0, 66.4, 0))
    m.add("steel", cyl(.8, 34, 0, 141, 0, n=8, r2=.2)).add("core", sphere(1.2, 0, 158, 0, n=8, m=6))
    m.col(30, 66, 30)

    m = Model("tower_b")
    m.add("dark", lathe([(17, 0), (17, 5), (15, 7)], 8))
    m.add("hull", lathe([(13, 6), (13, 40), (11, 44), (11, 84), (8, 92), (8, 110), (0, 114)], 8))
    for i in range(8):
        m.add("steel", box(1.4, 100, 1.4, 12.6, 50, 0, b=.2).ry(45 * i + 22.5).sc(.98, 1, .98))
        m.add("glass", box(.4, 30, 7, 12.1, 24, 0).ry(45 * i + 22.5 - 22.5))
        for y in range(6):
            if (i * 3 + y) % 4:
                m.add("neon" if (i + y) % 3 else "core", box(.5, 1.2, 6, 12.2, 12 + y * 5, 0).ry(45 * i + 22.5 - 22.5))
    for y in (42, 60, 78, 94):
        m.add("neon", tube(12.4 if y < 90 else 9, 10.4 if y < 90 else 7.6, .9, 0, y, 0, n=8))
    m.add("steel", tube(20, 17.4, 1.6, 0, 88, 0, n=32, b=.3)).add("neon", tube(20.2, 19.6, .5, 0, 88, 0, n=32))
    for i in range(4):
        m.add("steel", box(9, .8, 1, 13, 88, 0).ry(90 * i))
    m.col(30, 66, 30)

    m = Model("tower_c")
    for i, (w, h, x, z) in enumerate(((18, 74, 0, 0), (14, 52, 13, 5), (12, 38, -12, -6), (13, 60, -4, 13))):
        m.add("hull" if i % 2 == 0 else "dark", box(w, h, w, x, h / 2, z, b=.9))
        t = Model("_t"); windows(t, w, w, 8, h - 6, 5.5, 10 + i, "core" if i == 1 else "neon", .4)
        for (j, r), g in t.parts.items(): m.add(r, g.at(x, 0, z))
        del Model.all["_t"]
        m.add("neon", box(w + .4, .6, w + .4, x, h - 2, z))
        m.add("dark", box(w * .5, 3, w * .4, x, h + 1.2, z, b=.4))
    m.add("trim", box(3, 30, 1, 0, 50, 9.4, b=.2))
    m.col(40, 40, 36)

    m = Model("factory_block")  # цех промышленного района
    m.add("concrete", box(44, 2, 30, 0, 1, 0, b=.3))
    m.add("hull", box(40, 14, 26, 0, 9, 0, b=.8))
    for i in range(4):
        m.add("dark", prism([(-4.8, 0), (4.8, 0), (4.8, 5.5), (3.8, 5.5)], 25, b=.2).at(-15 + 10 * i, 16, 0))
        m.add("glass", box(8.6, .3, 22).rz(31).at(-15.6 + 10 * i, 18.9, 0))
        m.add("steel", box(1, 14, .8, -15 + 10 * i, 9, 13.3, b=.15))
    m.add("core", box(9, .9, .4, -10, 11.5, 13.1) + box(9, .9, .4, 0, 11.5, 13.1) + box(9, .9, .4, 10, 11.5, 13.1))
    m.add("rubber", box(9, 9, .5, 10, 6.4, 13.1)).add("warn", box(9.8, .6, .7, 10, 11, 13.2))
    for x in (-14, -7):
        m.add("steel", lathe([(2.4, 0), (2, 20), (2.3, 21), (2.3, 24), (1.8, 24)], 14).at(x, 16, -8))
        m.add("warn", tube(2.5, 2.2, 1, x, 36, -8, n=14)).add("neon", tube(2.4, 2.2, .5, x, 39, -8, n=14))
        m.emit("smoke", x, 41, -8)
    m.add("steel", pipe([(-20, 6, 8), (-24, 6, 8), (-24, 20, 8), (-24, 20, -8), (-16, 24, -8)], .9, bend=2))
    m.col(44, 16, 30)

    # ---------------------------------------------------------------- хаб
    m = Model("hub_monument")
    m.add("concrete", lathe([(17, 0), (17, 1), (15.6, 1.2), (15.6, 2.2), (14, 2.4)], 40))
    m.add("neon", tube(16.4, 16.0, .2, 0, 1.12, 0, n=48))
    m.add("dark", lathe([(9.5, 2.2), (9, 3.6), (5.4, 5.4), (4.8, 6)], 12))
    for i in range(6):
        g = prism([(4.6, 5), (6.8, 5), (9.2, 14), (7.4, 26), (6.4, 26), (7.6, 14)], 1.5, b=.25)
        m.add("hull", g.ry(60 * i)).add("neon", box(.3, 8, .5, 0, 0, 0).rz(-15).at(8.3, 10, 0).ry(60 * i))
    m.joint("globe", "spin", (0, 21, 0), "Y", speed=.05)
    m.add("holo", sphere(5.4, 0, 21, 0, n=24, m=14), "globe")
    for a in range(3):
        m.add("neon", torus(5.5, .1, 0, 21, 0, n=36, m=4, axis="X"). at(0, -21, 0).ry(60 * a).at(0, 21, 0), "globe")
    m.add("core", gear(3.2, .9, 10, axis="Z").at(0, 21, 0), "globe")
    for nm, R, sp, t in (("h1", 8.4, .12, 14), ("h2", 9.6, -.08, -20)):
        m.joint(nm, "spin", (0, 21, 0), "Y", speed=sp)
        m.add("steel", tube(R, R - .5, .4, n=44).rz(t).at(0, 21, 0), nm)
        for i in range(4): m.add("trim", box(1, .9, 1.8, R - .2, 0, 0, b=.15).ry(90 * i).rz(t).at(0, 21, 0), nm)
    m.light(0, 21, 0, "neon", 60, 3).emit("sparkle", 0, 21, 0).col(33, 2.2, 33).col(11, 26, 11)

    m = Model("kiosk")  # терминал
    m.add("dark", lathe([(3.2, 0), (3.2, .5), (2.6, .8), (1.6, .9)], 6))
    m.add("hull", prism([(-1.4, 0), (1.4, 0), (1.0, 3.4), (-1.0, 3.4)], 1.4, b=.18).at(0, .8, 0))
    m.add("dark", box(5.4, 3.6, .5, b=.16).rx(-14).at(0, 5.9, .2)).add("holo", box(4.9, 3.1, .1).rx(-14).at(0, 5.95, .52))
    m.add("neon", box(5.5, .16, .6).rx(-14).at(0, 7.75, -.24) + box(.3, 2.6, .1, 0, 2.4, .74))
    m.add("trim", box(3.4, .4, 1.6, 0, 4.1, .5, b=.1))
    m.light(0, 6, 2, "holo", 12, 1.6).col(4.6, 7.6, 2.6)

    m = Model("portal")
    m.add("dark", lathe([(6.4, 0), (6.4, .5), (5.6, .9)], 24)).add("neon", tube(5.4, 5, .2, 0, .95, 0, n=32))
    m.add("hull", torus(5.8, .75, 0, 6.6, 0, n=36, m=10, axis="Z"))
    for i in range(8): m.add("trim", box(1.1, 1.7, 1.9, 5.8, 0, 0, b=.2).rz(45 * i + 22.5).at(0, 6.6, 0))
    m.add("neon", torus(5.1, .14, 0, 6.6, 0, n=36, m=6, axis="Z"))
    m.joint("sw", "spin", (0, 6.6, 0), "Z", speed=.15)
    m.add("holo", cyl(4.9, .12, 0, 6.6, 0, n=32, axis="Z"), "sw")
    for i in range(5): m.add("neon", box(.12, 3.4, .16, 0, 2.6, 0).rx(0).rz(72 * i + 12).at(0, 6.6, 0), "sw")
    m.light(0, 6.6, 0, "holo", 22, 2.4).emit("sparkle", 0, 6, 0).col(12.6, .8, 12.6).col(1.6, 13, 2, 6, 6.5, 0).col(1.6, 13, 2, -6, 6.5, 0)

    m = Model("trade_center")
    m.add("concrete", lathe([(44, 0), (44, 1.2), (42, 1.6)], 32))
    m.add("dark", lathe([(35, 1.6), (35, 4), (34, 4.4)], 32, start=-60, arc=300) + lathe([(35, 14.6), (36, 16), (35, 17.4)], 32))
    m.add("glass", lathe([(33.4, 4), (33.4, 14.8)], 30, start=-60, arc=300))
    for i in range(16):
        a = -60 + i * 20
        if a <= 240: m.add("hull", box(1.6, 14, 2.4, 34, 8.4, 0, b=.25).ry(-a))
    m.add("hull", lathe([(36.5, 16.6), (37, 18), (30, 23), (16, 27), (9, 28)], 32))
    m.add("glass", sphere(9.4, 0, 27, 0, n=20, m=6, lo=0, hi=90)).add("neon", tube(37.2, 36.5, .6, 0, 17.6, 0, n=40) + tube(9.8, 9.2, .5, 0, 28, 0, n=24))
    for i in range(8): m.add("trim", prism([(10, 27.6), (30, 22.8), (30, 23.8), (10, 29.2)], 1.6, b=.2).ry(45 * i))
    m.joint("sign", "spin", (0, 42, 0), "Y", speed=.08)
    m.add("steel", cyl(.8, 10, 0, 36, 0, n=10, r2=.4)).add("core", (tube(5, 3.8, 1, 0, 42, 0, n=28, axis="Z") + box(1, 7.4, 1.1, 0, 42, 0)), "sign")
    for i in range(6):  # прилавки
        a = 20 + i * 28
        g = box(7, 3.4, 3, b=.3).at(24, 3.4, 0)
        m.add("trim", g.ry(-a + 90 - 90)).add("glass", box(6, 1.6, 2.2, 24, 5.9, 0, b=.1).ry(-a)).add("neon", box(7.1, .2, 3.1, 24, 5, 0).ry(-a))
    m.light(0, 12, 0, "core", 50, 3).light(20, 8, 20, rng=24).light(-20, 8, 20, rng=24)
    for i in range(16):
        a = -50 + i * 20
        if a <= 230: m.cols.append(((2.4, 15, 12.4), (34 * math.cos(math.radians(a)), 7.5, 34 * math.sin(math.radians(a)), -a)))
    m.col(84, 1.5, 84)

    m = Model("research_dome")
    m.add("concrete", lathe([(42, 0), (42, 1.2), (40, 1.6)], 10))
    m.add("hull", lathe([(17, 1.6), (17, 12), (16, 13)], 24, start=-250, arc=320))
    m.add("glass", sphere(16, 0, 13, 0, n=28, m=8, lo=0, hi=90))
    for i in range(6): m.add("steel", torus(16.1, .35, 0, 0, 0, n=16, m=6, axis="X", arc=90, start=180).ry(60 * i + 90).at(0, 13, 0))
    m.add("neon", tube(17.3, 16.8, .5, 0, 11, 0, n=36) + tube(17.3, 16.8, .5, 0, 4, 0, n=36, b=0))
    for s, (x, z) in enumerate(((-26, -10), (26, -10), (0, -30))):
        m.add("hull", lathe([(8, 1.6), (8, 9), (7, 10)], 18).at(x, 0, z)).add("glass", sphere(7, x, 10, z, n=18, m=6, lo=0, hi=90))
        m.add("neon", tube(8.2, 7.8, .4, x, 8, z, n=24)).add("core", (crystal(1.6, 5)).at(x, 10, z))
        m.add("steel", pipe([(x * .78, 5, z * .78), (x * .5, 5, z * .5)], 2.6, n=12)).col(15, 14, 15, x, 7, z)
    m.joint("atom", "spin", (0, 34, 0), "Y", speed=.1)
    m.add("steel", cyl(.6, 7, 0, 31, 0, n=8)).add("core", sphere(1.6, 0, 38, 0, n=14, m=8), "atom")
    for i in range(3): m.add("neon", torus(6, .16, n=36, m=5).sc(1, 1, .42).rx(60 * i).rz(25).at(0, 38, 0), "atom")
    m.light(0, 14, 0, "core", 40, 3).light(0, 6, 22, rng=24)
    m.col(80, 1.5, 80).col(5, 12, 26, -15, 6, -2).col(5, 12, 26, 15, 6, -2).col(28, 12, 5, 0, 6, -15)

    m = Model("launch_tower")
    for a in (-1, 1):
        for c in (-1, 1): m.add("trim", box(1.6, 92, 1.6, a * 6, 46, c * 6, b=.2))
    for i in range(9):
        y = 6 + i * 10
        for a in (-1, 1):
            m.add("steel", box(12, .8, .8, 0, y, a * 6) + box(.8, .8, 12, a * 6, y, 0))
            m.add("steel", box(15, .5, .5).rz(40 * (1 if i % 2 else -1)).at(0, y + 5, a * 6))
        if i % 2: m.add("grate", box(13, .4, 13, 0, y + .5, 0))
    m.add("neon", box(.4, 88, .4, 7, 46, 7).ring(4))
    for y in (34, 58, 76):
        m.add("hull", box(14, 2.4, 3, 13, y, 0, b=.3)).add("dark", box(2, 3.4, 5, 20, y, 0, b=.3))
    m.add("core", sphere(1.2, 0, 94, 0, n=10, m=6)).add("dark", box(14, 2, 14, 0, 92, 0, b=.4))
    m.light(0, 92, 0, "core", 30, 3).col(14, 92, 14)

    m = Model("rocket")
    m.add("hull", lathe([(5, 8), (6.2, 14), (6.4, 40), (6, 54), (4.4, 66), (2.2, 74), (0, 78)], 24))
    m.add("trim", tube(6.6, 6.2, 3, 0, 20, 0, n=24, b=.3) + tube(6.4, 5.8, 1.4, 0, 50, 0, n=24, b=.2))
    m.add("glass", sphere(2.0, 0, 58, 4.6, n=14, m=8).sc(1, 1.4, 1).at(0, -23.2, 0)).add("neon", tube(6.65, 6.3, .5, 0, 24, 0, n=28) + tube(6.65, 6.3, .5, 0, 36, 0, n=28))
    for i in range(4):
        g = prism([(5.4, 26), (6, 26), (12.4, 10), (12.4, 2), (10.8, 2), (9, 9), (5.6, 12)], 1.2, b=.25)
        m.add("dark", g.ry(90 * i + 45)).add("neon", box(.3, 7, .5, 12.5, 6, 0).ry(90 * i + 45))
    m.add("steel", lathe([(4.6, 3.4), (3, 6.4), (3.6, 8.4)], 20)).add("core", cyl(3.6, .3, 0, 4.4, 0, n=18)).emit("rocket", 0, 3, 0).light(0, 2, 0, "core", 40, 2).col(12, 70, 12, 0, 40, 0)

    m = Model("secret_lab")
    m.add("dark", lathe([(26, 0), (26, 1.4), (24, 1.8)], 12))
    for i in range(12):
        if i in (3,): continue
        a = i * 30
        m.add("dark", prism([(20, 1), (24, 1), (23, 12), (17, 18), (15.6, 16.6), (19.6, 11)], 9.6, b=.4).ry(-a))
        m.add("neon", box(.3, 7, .4, 19.8, 6.4, 0).ry(-a - 15)).cols.append(((3, 16, 11), (21.5 * math.cos(math.radians(a)), 8, 21.5 * math.sin(math.radians(a)), -a)))
    m.add("steel", tube(17, 14.6, 1.6, 0, 17.4, 0, n=24, b=.3)).add("core", tube(14.8, 14.2, .5, 0, 17, 0, n=24))
    m.add("hull", lathe([(6, 1.8), (6, 2.8), (4.6, 3.6)], 16))
    m.joint("c", "spin", (0, 9, 0), "Y", speed=.2)
    m.add("core", (crystal(2.4, 5) + crystal(2.4, 5).rx(180)).at(0, 9, 0), "c")
    for i in range(4):
        m.joint("k%d" % i, "spin", (0, 9, 0), "YXZY"[i], speed=.3 + i * .1)
        m.add("steel", torus(4.2 + i * .7, .14, 0, 9, 0, n=32, m=5, axis="YXZX"[i]), "k%d" % i)
    for a in (60, 120, 240, 300):
        m.add("glass", cyl(2, 6, 12.5, 5, 0, n=14).ry(a)).add("dark", (cyl(2.3, .9, 12.5, 2, 0, n=14, b=.15) + cyl(2.3, .9, 12.5, 8.2, 0, n=14, b=.15)).ry(a)).add("res", sphere(1, 12.5, 5, 0, n=10, m=6).ry(a))
    m.light(0, 9, 0, "core", 40, 3.5).emit("energy", 0, 9, 0).col(50, 1.7, 50).col(9, 3, 9)

    # ---------------------------------------------------------------- декор
    m = Model("lamp")
    m.add("dark", lathe([(1, 0), (.9, .8), (.4, 1.2), (.28, 13)], 8)).add("hull", prism([(-.3, 12.6), (5, 14.4), (5, 14.8), (-.3, 13.8)], .8, b=.1))
    m.add("neon", box(3.6, .16, .5).rz(19).at(3, 13.5, 0) + tube(1.0, .8, .2, 0, .9, 0, n=10)).light(3.4, 13, 0, "neon", 26, 1.6).col(1.4, 13, 1.4)

    m = Model("billboard")
    m.add("dark", box(1.6, 16, 1.6, -8, 8, 0, b=.2) + box(1.6, 16, 1.6, 8, 8, 0, b=.2) + box(26, 14, 1.4, 0, 21, 0, b=.4))
    m.add("neon", box(26.4, .3, 1.6, 0, 28.2, 0) + box(26.4, .3, 1.6, 0, 13.9, 0)).add("steel", box(15, .5, .5).rz(30).at(0, 8, 0) + box(15, .5, .5).rz(-30).at(0, 8, 0)).col(2, 16, 2, -8).col(2, 16, 2, 8).pt("sign", 0, 21, .72)

    m = Model("tree")
    m.add("concrete", lathe([(3, 0), (3.1, 1.2), (2.7, 1.5)], 8)).add("neon", tube(3.15, 3.0, .16, 0, 1, 0, n=8)).add("soil", cyl(2.6, .3, 0, 1.35, 0, n=8))
    m.add("rust", pipe([(0, 1.2, 0), (.3, 4, .2), (-.4, 7, 0), (.4, 9.4, .3)], .42) + pipe([(-.2, 5.6, 0), (2, 8, .4)], .22) + pipe([(-.3, 6.4, 0), (-2.2, 8.4, -.6)], .22))
    for i, (x, y, z, r) in enumerate(((.4, 10.8, .3, 2.9), (2.5, 8.8, .6, 1.9), (-2.5, 9.2, -.7, 2.1), (.2, 9.4, 2.1, 1.7))): m.add("leaf", rock(r, 40 + i, x, y, z, .7))
    m.col(5.6, 1.5, 5.6).col(1, 9, 1)

    m = Model("bench")
    m.add("hull", box(7, .5, 2.2, 0, 1.7, 0, b=.15) + box(7, 1.6, .4, 0, 2.9, -1, b=.12)).add("dark", box(.6, 1.6, 2, -2.6, .8, 0, b=.1) + box(.6, 1.6, 2, 2.6, .8, 0, b=.1)).add("neon", box(6.6, .14, .14, 0, 1.4, 1.02)).col(7, 2, 2.4)

    m = Model("container")
    m.add("trim", box(16, 7, 7, 0, 3.7, 0, b=.2))
    for i in range(12): m.add("dark", box(.35, 6, 7.2, -6.9 + i * 1.25, 3.7, 0))
    for a in (-1, 1): m.add("steel", box(.6, 7.2, .6, a * 7.8, 3.7, 3.3, b=.08) + box(.6, 7.2, .6, a * 7.8, 3.7, -3.3, b=.08))
    m.add("neon", box(.12, .8, 3, 8.02, 5.4, 0)).col(16, 7.4, 7)

    m = Model("bridge")  # секция длиной 40 вдоль X, проезжая часть отдельной плитой
    for s in (-1, 1):
        m.add("hull", box(40, 1.6, 1.4, 0, .8, s * 13, b=.25)).add("neon", box(40, .2, .3, 0, 1.5, s * 12.25))
        m.add("steel", torus(26, .9, 0, -14, s * 13.4, n=14, m=6, axis="Z", arc=84, start=48))
        for x in (-15, -9, -3, 3, 9, 15):
            top = math.sqrt(26 * 26 - x * x) - 14
            m.add("steel", box(.5, top, .5, x, top / 2, s * 13.4))
        m.add("dark", box(3, 26, 2.4, -20, -13, s * 11, b=.3)).cols.append(((40, 5, 1.6), (0, 2.5, s * 13.2)))
    for x in (-10, 10): m.add("steel", box(1, 1, 27, x, -1.6, 0))
    m.add("dark", box(40, 1.2, 22, 0, -2, 0, b=.2))

    m = Model("hovercar")
    m.add("trim", prism([(-6, 1.4), (-5.4, .6), (5, .6), (6.6, 1.4), (5.4, 2.2), (2.6, 2.6), (-5.6, 2.8)], 5, b=.35)).add("glass", prism([(-3.6, 2.7), (3, 2.5), (.8, 4.2), (-2.8, 4.3)], 4, b=.3))
    m.add("dark", box(9.6, .6, 4.4, 0, .5, 0, b=.2)).add("neon", box(8, .16, 4.9, 0, .3, 0) + box(.2, .4, 4.4, -6.0, 2, 0)).add("core", box(.2, .3, 1.2, 6.2, 1.5, 1.6) + box(.2, .3, 1.2, 6.2, 1.5, -1.6))

    m = Model("crystal_node")
    m.add("concrete", rock(3.4, 21, 0, .6, 0, .45) + rock(2, 22, 2.4, .5, 1.2, .5))
    for r, h, a, t in ((1.1, 7, 0, 4), (.8, 5, 80, 24), (.75, 4.4, 170, 30), (.7, 4.8, 250, 22), (.5, 3.4, 320, 38)): m.add("res", crystal(r, h).rz(-t).at(.6, .6, 0).ry(a))
    m.light(0, 4, 0, "res", 18, 2).emit("sparkle", 0, 4, 0).col(5.6, 3, 5.6)

    m = Model("mountain")
    for i, (x, z, r) in enumerate(((0, 0, 24), (22, 8, 17), (-20, 12, 18), (4, -20, 19), (-16, -14, 14), (20, -16, 12))): m.add("soil", rock(r, 60 + i, x, r * .35, z, .95))
    for i, (x, y, z, t, a) in enumerate(((10, 14, 14, 30, 60), (-14, 14, 20, 34, 200), (24, 12, 2, 28, 10), (0, 22, 4, 6, 0))): m.add("res", crystal(2.2, 13).rz(-t).ry(a).at(x, y, z))
    m.light(0, 26, 4, "res", 50, 2).cols.append(((40, 24, 40), (0, 12, 0)))

    m = Model("tank_farm")
    for x in (-11, 0, 11):
        m.add("hull", sphere(5, x, 7.6, 0, n=18, m=10)).add("steel", tube(5.15, 4.9, .6, x, 7.6, 0, n=20)).add("neon", tube(5.2, 5.0, .2, x, 7.6, 0, n=20))
        for a in range(4): m.add("dark", box(.6, 7, .6, 4.2, 3.5, 0, b=.08).ry(90 * a + 45).at(x, 0, 0))
    m.add("steel", pipe([(-14, 1.4, 4), (14, 1.4, 4)], .7) + pipe([(-14, 1.4, 5.8), (14, 1.4, 5.8)], .5) + pipe([(0, 12.6, 0), (0, 15, 0), (11, 15, 0), (11, 12.6, 0)], .5, bend=1)).col(33, 13, 10)

    m = Model("mega_crane")
    m.add("trim", box(4, 70, 4, 0, 35, 0, b=.4)).add("dark", box(12, 3, 12, 0, 1.5, 0, b=.4))
    m.joint("jib", "swing", (0, 72, 0), "Y", amp=60, speed=.02)
    m.add("trim", box(74, 3, 3, 20, 74, 0, b=.3), "jib").add("dark", box(9, 5, 6, -14, 72, 0, b=.5) + box(6, 6, 5, 3, 70, 3.5, b=.5), "jib").add("neon", box(74.4, .3, 3.2, 20, 75.6, 0), "jib").add("steel", box(.4, 34, .4, 46, 56, 0) + pipe([(0, 86, 0), (54, 76, 0)], .25) + pipe([(0, 86, 0), (-16, 76, 0)], .25) + box(2, 14, 2, 0, 80, 0), "jib").add("res", box(6, 5, 6, 46, 37, 0, b=.3), "jib")
    m.add("core", sphere(.9, 0, 87.6, 0, n=8, m=6), "jib").col(12, 70, 12)

    m = Model("fragment")
    m.joint("s", "spin", (0, 2.4, 0), "Y", speed=.3)
    m.add("core", box(1.5, 2.1, .3, 0, 2.4, 0, b=.1), "s").add("dark", box(1.7, .3, .4, 0, 3.3, 0, b=.05) + box(1.7, .3, .4, 0, 1.5, 0, b=.05), "s").add("neon", torus(1.7, .06, 0, 2.4, 0, n=24, m=4), "s").light(0, 2.4, 0, "core", 12, 2).emit("sparkle", 0, 2.4, 0)

    m = Model("lab_door")
    m.joint("up", "door", (0, 7, 0), "Y", amp=13)
    m.add("dark", box(12, 14, 1.4, 0, 7, 0, b=.3), "up").add("core", box(8, .3, 1.5, 0, 7, 0) + box(.3, 8, 1.5, 0, 7, 0), "up").add("warn", box(12.1, .8, 1.5, 0, 1, 0), "up").add("steel", tube(3, 2.4, 1.7, 0, 7, 0, n=20, axis="Z"), "up")

    # ---------------------------------------------------------------- 3D-иконки (вписаны в куб ~2, лицом к +Z)
    def ic(n): return Model("icon_" + n)
    ic("upgrades").add("hull", gear(1, .4, 9, axis="Z")).add("trim", prism([(-.32, -.35), (.32, -.35), (.32, .1), (.6, .1), (0, .72), (-.6, .1), (-.32, .1)], .62, b=.03))
    ic("shop").add("trim", prism([(-.8, -.9), (.8, -.9), (.95, .45), (-.95, .45)], .8, b=.1)).add("steel", torus(.45, .08, 0, .45, 0, n=14, m=6, axis="Z", arc=180)).add("neon", prism([(-.3, -.6), (.05, -.6), (.3, .1), (-.02, .0), (.1, .3), (-.25, -.25), (.02, -.2)][:3] + [(.0, .1)], .9))
    ic("quests").add("hull", box(1.5, 1.9, .24, b=.1)).add("dark", box(.7, .3, .4, 0, .95, 0, b=.08)).add("neon", Geo() + box(.75, .13, .3, .2, .4, .02) + box(.75, .13, .3, .2, 0, .02) + box(.75, .13, .3, .2, -.4, .02)).add("trim", box(.2, .2, .32, -.45, .4, .02) + box(.2, .2, .32, -.45, 0, .02) + box(.2, .2, .32, -.45, -.4, .02))
    ic("teleport").add("hull", torus(.82, .16, n=24, m=8, axis="Z")).add("neon", cyl(.66, .1, n=20, axis="Z")).add("trim", (box(.3, .42, .42, .82, 0, 0, b=.05)).rz(90) + box(.3, .42, .42, .82, 0, 0, b=.05).rz(210) + box(.3, .42, .42, .82, 0, 0, b=.05).rz(330))
    ic("build").add("steel", box(.24, 1.5, .24, b=.05).rz(38).at(-.1, -.2, 0)).add("trim", box(1.25, .5, .5, b=.1).rz(38).at(-.55, .5, 0)).add("neon", box(.9, .3, .3, b=.03).rz(-52).at(.55, .35, 0))
    ic("research").add("glass", lathe([(.75, -.9), (.8, -.8), (.24, .15), (.24, .8), (.32, .85)], 16)).add("neon", lathe([(.7, -.84), (.42, -.25), (0, -.22)], 16)).add("trim", tube(.34, .2, .16, 0, .82, 0, n=16))
    ic("trophy").add("trim", lathe([(.5, -.95), (.5, -.75), (.14, -.55), (.14, -.2), (.62, .2), (.72, .9), (.6, .9), (.4, .3), (0, .1)], 18) + torus(.32, .07, .72, .5, 0, n=14, m=6, axis="Z") + torus(.32, .07, -.72, .5, 0, n=14, m=6, axis="Z")).add("neon", box(.5, .1, .9, 0, -.84, .1))
    ic("energy").add("warn", prism([(.15, 1), (-.62, -.12), (-.08, -.12), (-.2, -1), (.62, .2), (.08, .2), (.4, 1)], .4, b=.05))
    ic("storage").add("trim", box(1.5, 1.4, 1.5, b=.1)).add("dark", box(1.56, .26, 1.56) + box(.26, 1.46, 1.56)).add("neon", box(.5, .3, 1.6, .4, -.4, 0))
    ic("cash").add("warn", cyl(.95, .24, n=28, b=.06, axis="Z")).add("hull", tube(.8, .68, .3, n=28, axis="Z") + box(.16, .95, .34, 0, 0, 0) + box(.5, .14, .34, 0, .22, 0) + box(.5, .14, .34, 0, -.22, 0))
    ic("gem").add("neon", (crystal(.8, .7, 8, tip=.72) + lathe([(0, -.95), (.8, 0)], 8)).at(0, .12, 0))
    ic("contract").add("hull", box(1.4, 1.8, .16, b=.06)).add("dark", box(.9, .1, .22, 0, .5, 0) + box(.9, .1, .22, 0, .22, 0) + box(.6, .1, .22, -.15, -.06, 0)).add("trim", cyl(.3, .26, .35, -.5, 0, n=14, b=.04, axis="Z"))
    ic("social").add("hull", sphere(.36, 0, .5, 0, n=14, m=8) + lathe([(.72, -.8), (.7, -.45), (.4, -.05), (0, .02)], 16)).add("neon", sphere(.24, .72, .3, -.3, n=12, m=6) + sphere(.24, -.72, .3, -.3, n=12, m=6) + lathe([(.42, -.7), (.4, -.4), (0, -.05)], 12).at(.72, 0, -.3) + lathe([(.42, -.7), (.4, -.4), (0, -.05)], 12).at(-.72, 0, -.3))
    ic("settings").add("steel", box(1.7, .12, .12, 0, .55, 0) + box(1.7, .12, .12, 0, 0, 0) + box(1.7, .12, .12, 0, -.55, 0)).add("trim", cyl(.24, .3, .4, .55, 0, n=14, b=.05, axis="Z") + cyl(.24, .3, -.4, 0, 0, n=14, b=.05, axis="Z") + cyl(.24, .3, .15, -.55, 0, n=14, b=.05, axis="Z"))
    pts = [((1 if i % 2 == 0 else .45) * math.sin(i * math.pi / 5), (1 if i % 2 == 0 else .45) * math.cos(i * math.pi / 5)) for i in range(10)]
    ic("star").add("warn", prism(pts, .4, b=.05))
    ic("event").add("core", prism(pts, .3).rz(36).sc(.75, .75, 1)).add("neon", torus(.92, .07, n=28, m=6, axis="Z"))
    ic("lock").add("dark", box(1.3, 1.1, .5, 0, -.35, 0, b=.12)).add("steel", torus(.42, .11, 0, .25, 0, n=14, m=6, axis="Z", arc=180) + box(.22, .3, .22, .42, .2, 0) + box(.22, .3, .22, -.42, .2, 0)).add("neon", box(.18, .4, .54, 0, -.35, 0))
