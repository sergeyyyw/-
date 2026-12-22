"""Экспорт: геометрия -> src/shared/MeshData/*.luau, описания -> src/shared/Models.luau.
Запуск: python3 art/export.py [--blend]  (нужны bpy и zstandard)"""
import base64
import os
import struct
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
import factory
import world
import zstandard

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "src/shared/MeshData")
CHUNK = 170_000  # Studio не принимает исходники длиннее 200 000 символов


def encode(geo):
    nn, area = corner_normals(geo)
    lo = [min(v[i] for v in geo.v) for i in range(3)]
    hi = [max(v[i] for v in geo.v) for i in range(3)]
    c = [(a + b) / 2 for a, b in zip(lo, hi)]
    size = [max(b - a, 0.05) for a, b in zip(lo, hi)]
    verts, tris, idx = [], [], {}

    def vid(k, n):
        p = geo.v[k]
        q = tuple(int(round(max(0, min(1, (p[i] - c[i]) / size[i] + .5)) * 65535)) for i in range(3))
        s = abs(n.x) + abs(n.y) + abs(n.z)
        a, b = n.x / s, n.z / s
        if n.y < 0:
            a, b = (1 - abs(b)) * (1 if a >= 0 else -1), (1 - abs(a)) * (1 if b >= 0 else -1)
        o = (int(round((a * .5 + .5) * 255)), int(round((b * .5 + .5) * 255)))
        key = q + o
        if key not in idx:
            idx[key] = len(verts)
            verts.append(key)
        return idx[key]

    for i, t in enumerate(geo.f):
        if area[i] < 1e-9:
            continue
        ids = [vid(k, nn[i][j]) for j, k in enumerate(t)]
        for j in range(1, len(ids) - 1):
            a, b, d = ids[0], ids[j], ids[j + 1]
            if len({verts[a][:3], verts[b][:3], verts[d][:3]}) == 3:
                tris.append((a, b, d))
    assert len(verts) < 60000 and len(tris) < 20000, (len(verts), len(tris))
    used = sorted({i for t in tris for i in t})
    re = {o: n for n, o in enumerate(used)}
    raw = struct.pack("<HH", len(used), len(tris)) + struct.pack("<6f", *c, *size)
    raw += b"".join(struct.pack("<HHHBB", *verts[i]) for i in used)
    raw += b"".join(struct.pack("<HHH", *(re[i] for i in t)) for t in tris)
    return raw, c, size, len(tris)


def n(v):
    s = "%.3f" % v
    s = s.rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def vec(v):
    return "V(%s)" % ",".join(n(x) for x in v)


def main():
    factory.build()
    world.build()
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT):
        os.remove(os.path.join(OUT, f))
    cx = zstandard.ZstdCompressor(level=19)
    chunks, cur, size, tri = [], [], 0, 0
    where = {}
    L = ["--!strict", "-- Сгенерировано art/export.py. Не редактировать вручную.", "local V = Vector3.new", "local M: { [string]: any } = {}"]
    for name, m in Model.all.items():
        parts = []
        for (joint, role), g in m.parts.items():
            key = "%s.%s.%s" % (name, joint or "_", role)
            raw, c, sz, t = encode(g)
            tri += t
            b64 = base64.b64encode(cx.compress(raw)).decode()
            if size + len(b64) > CHUNK:
                chunks.append(cur)
                cur, size = [], 0
            cur.append((key, b64))
            size += len(b64) + 40
            where[key] = len(chunks) + 1
            parts.append('{m="%s",c=%d,r="%s",j="%s",o=%s,s=%s,t=%d}' % (key, where[key], role, joint, vec(c), vec(sz), t))
        js = ['{n="%s",k="%s",p=%s,a=%s,amp=%s,sp=%s,up="%s",ph=%s}' % (
            j["name"], j["kind"], vec(j["pivot"]), {"X": "V(1,0,0)", "Y": "V(0,1,0)", "Z": "V(0,0,1)"}[j["axis"]],
            n(j["amp"]), n(j["speed"]), j["parent"], n(j["phase"])) for j in m.joints]
        names = [""] + [j["name"] for j in m.joints]
        assert all(j in names for j, _ in m.parts), name
        for i, j in enumerate(m.joints):
            assert j["parent"] in names[:i + 1], (name, j["name"])
        cs = ["{s=%s,o=%s,ry=%s}" % (vec(c[0]), vec(c[1]), n(c[1][3] if len(c[1]) > 3 else 0)) if len(c[1]) == 3 else
              "{s=%s,o=%s,ry=%s}" % (vec(c[0]), vec(c[1][:3]), n(c[1][3])) for c in m.cols]
        ls = ['{o=%s,r="%s",rng=%s,b=%s}' % (vec(p), r, n(g), n(b)) for p, r, g, b in m.lights]
        fs = ['{k="%s",o=%s}' % (k, vec(p)) for k, p in m.fx]
        ps = ["%s=%s" % (k, vec(p)) for k, p in m.points.items()]
        L.append("M.%s = {\n\tparts = {\n\t\t%s,\n\t},\n\tjoints = { %s },\n\tcols = { %s },\n\tlights = { %s },\n\tfx = { %s },\n\tpts = { %s },\n}" % (
            name, ",\n\t\t".join(parts), ", ".join(js), ", ".join(cs), ", ".join(ls), ", ".join(fs), ", ".join(ps)))
    chunks.append(cur)
    L.append("return M\n")
    open(os.path.join(ROOT, "src/shared/Models.luau"), "w").write("\n".join(L))
    for i, ch in enumerate(chunks):
        open(os.path.join(OUT, "Chunk%d.luau" % (i + 1)), "w").write("return {\n" + "".join('\t["%s"] = "%s",\n' % kv for kv in ch) + "}\n")
    print("models %d, meshes %d, tris %d, chunks %d, %.2f MB" % (len(Model.all), len(where), tri, len(chunks), sum(len(b) for c in chunks for _, b in c) / 1e6))

    if "--blend" in sys.argv:
        import render
        import bpy
        render.reset()
        for i, m in enumerate(Model.all.values()):
            if m.name.startswith("icon_"):
                render.place(m, (i % 10 * 60, 0, 700 + i // 10 * 6))
            else:
                render.place(m, (i % 10 * 60, 0, i // 10 * 90))
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art/neon_industries.blend"), compress=True)


main()
