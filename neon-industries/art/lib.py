"""Моделирование NEON INDUSTRIES: геометрия строится через bmesh сразу в координатах
Roblox (Y вверх, студы), разбивается по ролям материалов и по подвижным узлам."""
import math
import bpy  # noqa: F401  (инициализирует bmesh и mathutils)
import bmesh
from mathutils import Matrix, Vector

SMOOTH = math.radians(50)


class Geo:
    def __init__(self, v=None, f=None):
        self.v = v or []
        self.f = f or []

    def __add__(self, o):
        n = len(self.v)
        return Geo(self.v + o.v, self.f + [tuple(i + n for i in t) for t in o.f])

    def tf(self, m):
        flip = m.determinant() < 0
        return Geo([m @ p for p in self.v], [tuple(reversed(t)) if flip else t for t in self.f])

    def at(self, x=0, y=0, z=0):
        return self.tf(Matrix.Translation((x, y, z)))

    def rx(self, d):
        return self.tf(Matrix.Rotation(math.radians(d), 4, "X"))

    def ry(self, d):
        return self.tf(Matrix.Rotation(math.radians(d), 4, "Y"))

    def rz(self, d):
        return self.tf(Matrix.Rotation(math.radians(d), 4, "Z"))

    def sc(self, x=1, y=1, z=1):
        return self.tf(Matrix.Diagonal((x, y, z, 1)))

    def mx(self):
        """Копия + отражение по X."""
        return self + self.sc(-1, 1, 1)

    def mz(self):
        return self + self.sc(1, 1, -1)

    def ring(self, n, start=0):
        """n копий вокруг оси Y."""
        out = Geo()
        for i in range(n):
            out = out + self.ry(start + 360 * i / n)
        return out

    def row(self, n, dx=0, dy=0, dz=0):
        out = Geo()
        for i in range(n):
            k = i - (n - 1) / 2
            out = out + self.at(dx * k, dy * k, dz * k)
        return out


def _from_bm(bm):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.verts.index_update()
    g = Geo([v.co.copy() for v in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces])
    bm.free()
    return g


def box(sx, sy, sz, x=0, y=0, z=0, b=0.0, seg=1):
    """Коробка с фаской. (x,y,z) — центр."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=(sx, sy, sz), verts=bm.verts)
    b = min(b, sx * 0.45, sy * 0.45, sz * 0.45)
    if b > 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=seg, profile=0.5, affect="EDGES")
    return _from_bm(bm).at(x, y, z)


def lathe(profile, n=16, start=0, arc=360):
    """Тело вращения вокруг Y. profile: [(r,y)...] снизу вверх."""
    v, f = [], []
    full = arc >= 360
    cols = n if full else n + 1
    rings = []
    for r, y in profile:
        if r <= 1e-6:
            rings.append([len(v)] * cols)
            v.append(Vector((0, y, 0)))
        else:
            ids = []
            for i in range(cols):
                a = math.radians(start + arc * i / n)
                ids.append(len(v))
                v.append(Vector((r * math.cos(a), y, r * math.sin(a))))
            rings.append(ids)
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % cols
            q = [a[i], b[i], b[j], a[j]]
            q = [k for t, k in enumerate(q) if k not in q[:t]]
            if len(q) >= 3:
                f.append(tuple(q))
    if full:
        if profile[0][0] > 1e-6:
            f.append(tuple(rings[0]))
        if profile[-1][0] > 1e-6:
            f.append(tuple(reversed(rings[-1])))
    return Geo(v, f)


def cyl(r, h, x=0, y=0, z=0, n=16, b=0.0, r2=None, axis="Y"):
    """Цилиндр/конус, центр в (x,y,z)."""
    r2 = r if r2 is None else r2
    b = min(b, h * 0.45, max(r, r2) * 0.45)
    if b > 0:
        p = [(r - b, -h / 2), (r, -h / 2 + b), (r2, h / 2 - b), (max(r2 - b, 0), h / 2)]
    else:
        p = [(r, -h / 2), (r2, h / 2)]
    g = lathe(p, n)
    if axis == "X":
        g = g.rz(-90)
    elif axis == "Z":
        g = g.rx(90)
    return g.at(x, y, z)


def tube(ro, ri, h, x=0, y=0, z=0, n=20, b=0.0, axis="Y"):
    """Труба/кольцо прямоугольного сечения."""
    p = [(ri, -h / 2), (ro - b, -h / 2)] + ([(ro, -h / 2 + b), (ro, h / 2 - b)] if b else [(ro, -h / 2)][:0])
    if b:
        p += [(ro - b, h / 2), (ri, h / 2)]
    else:
        p += [(ro, h / 2), (ri, h / 2)]
    v, f = [], []
    k = len(p)
    for i in range(n):
        a = 2 * math.pi * i / n
        for r, yy in p:
            v.append(Vector((r * math.cos(a), yy, r * math.sin(a))))
    for i in range(n):
        j = (i + 1) % n
        for s in range(k):
            t = (s + 1) % k
            f.append((i * k + s, i * k + t, j * k + t, j * k + s))
    g = Geo(v, f)
    if axis == "X":
        g = g.rz(-90)
    elif axis == "Z":
        g = g.rx(90)
    return g.at(x, y, z)


def torus(R, r, x=0, y=0, z=0, n=24, m=8, axis="Y", arc=360, start=0):
    v, f = [], []
    full = arc >= 360
    cols = n if full else n + 1
    for i in range(cols):
        a = math.radians(start + arc * i / n)
        for j in range(m):
            t = 2 * math.pi * j / m
            q = R + r * math.cos(t)
            v.append(Vector((q * math.cos(a), r * math.sin(t), q * math.sin(a))))
    for i in range(n):
        i2 = (i + 1) % cols
        for j in range(m):
            j2 = (j + 1) % m
            f.append((i * m + j, i * m + j2, i2 * m + j2, i2 * m + j))
    if not full:
        f.append(tuple(range(m))[::-1])
        f.append(tuple(n * m + j for j in range(m)))
    g = Geo(v, f)
    if axis == "X":
        g = g.rz(-90)
    elif axis == "Z":
        g = g.rx(-90)  # угол дуги отсчитывается от +X к +Y
    return g.at(x, y, z)


def sphere(r, x=0, y=0, z=0, n=16, m=10, lo=-90, hi=90):
    p = []
    for i in range(m + 1):
        a = math.radians(lo + (hi - lo) * i / m)
        p.append((max(r * math.cos(a), 0) if abs(math.cos(a)) > 1e-5 else 0, r * math.sin(a)))
    return lathe(p, n).at(x, y, z)


def prism(pts, depth, x=0, y=0, z=0, b=0.0):
    """Выдавленный по Z многоугольник pts в плоскости XY."""
    bm = bmesh.new()
    lo = [bm.verts.new((px, py, -depth / 2)) for px, py in pts]
    face = bm.faces.new(lo)
    ext = bmesh.ops.extrude_face_region(bm, geom=[face])
    up = [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=(0, 0, depth), verts=up)
    if b > 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=1, profile=0.5, affect="EDGES")
    return _from_bm(bm).at(x, y, z)


def gear(r, h, teeth=12, depth=None, hole=0.35, b=0.0, x=0, y=0, z=0, axis="Y"):
    depth = depth or r * 0.18
    pts = []
    for i in range(teeth):
        for off, rr in ((-0.30, r - depth), (-0.17, r), (0.17, r), (0.30, r - depth)):
            a = 2 * math.pi * (i + off) / teeth
            pts.append((rr * math.cos(a), rr * math.sin(a)))
    k = len(pts)
    ri = r * hole
    v, f = [], []
    for s in (-h / 2, h / 2):
        v += [Vector((p[0], s, p[1])) for p in pts]
        v += [Vector((ri * math.cos(math.atan2(p[1], p[0])), s, ri * math.sin(math.atan2(p[1], p[0])))) for p in pts]
    for i in range(k):
        j = (i + 1) % k
        f.append((i, j, k + j, k + i))
        f.append((2 * k + i, 3 * k + i, 3 * k + j, 2 * k + j))
        f.append((i, 2 * k + i, 2 * k + j, j))
        f.append((k + i, k + j, 3 * k + j, 3 * k + i))
    g = Geo(v, f)
    if axis == "X":
        g = g.rz(-90)
    elif axis == "Z":
        g = g.rx(90)
    return g.at(x, y, z)


def pipe(points, r, n=8, bend=0.0):
    """Труба по ломаной; bend скругляет углы."""
    P = [Vector(p) for p in points]
    if bend > 0:
        Q = [P[0]]
        for a, b, c in zip(P, P[1:], P[2:]):
            d1 = (a - b).normalized() * min(bend, (a - b).length * 0.49)
            d2 = (c - b).normalized() * min(bend, (c - b).length * 0.49)
            for t in (0, 0.33, 0.67, 1):
                s, e = b + d1, b + d2
                Q.append(s.lerp(b, t).lerp(b.lerp(e, t), t))
        Q.append(P[-1])
        P = Q
    v, f = [], []
    prev = None
    for i, p in enumerate(P):
        d = ((P[min(i + 1, len(P) - 1)] - p).normalized() + (p - P[max(i - 1, 0)]).normalized())
        d = d.normalized() if d.length > 1e-6 else Vector((0, 1, 0))
        ref = prev or (Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0)))
        u = (ref - d * ref.dot(d)).normalized()
        w = d.cross(u)
        prev = u
        for j in range(n):
            a = 2 * math.pi * j / n
            v.append(p + (u * math.cos(a) + w * math.sin(a)) * r)
    for i in range(len(P) - 1):
        for j in range(n):
            j2 = (j + 1) % n
            f.append((i * n + j, i * n + j2, (i + 1) * n + j2, (i + 1) * n + j))
    f.append(tuple(range(n))[::-1])
    f.append(tuple((len(P) - 1) * n + j for j in range(n)))
    return Geo(v, f)


def crystal(r, h, n=6, x=0, y=0, z=0, tip=0.35):
    """Огранённый кристалл с основанием в (x,y,z)."""
    return lathe([(0, 0), (r * 0.7, h * 0.02), (r, h * 0.22), (r * 0.82, h * (1 - tip)), (0, h)], n).at(x, y, z)


def rock(r, seed, x=0, y=0, z=0, squash=0.75):
    import random
    rnd = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r)
    for v in bm.verts:
        v.co *= 0.75 + rnd.random() * 0.45
        v.co.y *= squash
    return _from_bm(bm).at(x, y, z)


class Model:
    all = {}

    def __init__(self, name):
        self.name = name
        self.parts = {}      # (joint, role) -> Geo
        self.joints = []
        self.cols = []
        self.lights = []
        self.fx = []
        self.points = {}
        Model.all[name] = self

    def add(self, role, geo, joint=""):
        k = (joint, role)
        self.parts[k] = self.parts.get(k, Geo()) + geo
        return self

    def joint(self, name, kind, pivot, axis, amp=0, speed=1, parent="", phase=0):
        """kind: spin (об/с), swing (град), slide (студы)."""
        self.joints.append(dict(name=name, kind=kind, pivot=pivot, axis=axis, amp=amp, speed=speed, parent=parent, phase=phase))
        return self

    def col(self, sx, sy, sz, x=0, y=None, z=0):
        self.cols.append(((sx, sy, sz), (x, sy / 2 if y is None else y, z)))
        return self

    def light(self, x, y, z, role="neon", rng=14, br=1.5):
        self.lights.append(((x, y, z), role, rng, br))
        return self

    def emit(self, kind, x, y, z):
        self.fx.append((kind, (x, y, z)))
        return self

    def pt(self, name, x, y, z):
        self.points[name] = (x, y, z)
        return self


def corner_normals(geo):
    """Нормали по углам граней: взвешенное по площади сглаживание с порогом SMOOTH."""
    fn, fa = [], []
    for t in geo.f:
        n = Vector((0, 0, 0))
        o = geo.v[t[0]]
        for i in range(1, len(t) - 1):
            n += (geo.v[t[i]] - o).cross(geo.v[t[i + 1]] - o)
        fa.append(n.length)
        fn.append(n.normalized() if n.length > 1e-12 else Vector((0, 1, 0)))
    at = {}
    for i, t in enumerate(geo.f):
        for k in t:
            at.setdefault(k, []).append(i)
    lim = math.cos(SMOOTH)
    out = []
    for i, t in enumerate(geo.f):
        row = []
        for k in t:
            n = Vector((0, 0, 0))
            for j in at[k]:
                if fn[i].dot(fn[j]) >= lim:
                    n += fn[j] * fa[j]
            row.append(n.normalized() if n.length > 1e-12 else fn[i])
        out.append(row)
    return out, fa
