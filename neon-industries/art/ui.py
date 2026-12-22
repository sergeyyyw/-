"""Превращает дамп интерфейса (tests/client.luau dump … ui) в HTML и PNG. ViewportFrame рисует Blender."""
import json, os, subprocess, sys, html, hashlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *
import render, factory, world, bpy
from mathutils import Matrix
data = json.load(open(sys.argv[1])); out = sys.argv[2]
W, H = int(sys.argv[3]) if len(sys.argv) > 3 else 1600, int(sys.argv[4]) if len(sys.argv) > 4 else 900
tmp = os.path.join(os.path.dirname(out), "vp"); os.makedirs(tmp, exist_ok=True)
factory.build(); world.build()
GEO = {"%s.%s.%s" % (m.name, j or "_", r): g for m in Model.all.values() for (j, r), g in m.parts.items()}
EM = {"Neon": 1.0}
jobs = {}


def vp(n):
    k = hashlib.md5(json.dumps([[p.get("m"), p["c"]] for p in n["parts"]] + [round(v, 1) for v in n["cam"][0]]).encode()).hexdigest()[:12]
    jobs[k] = n
    return k


def css(c): return "#" + c.lstrip("#")


def node(n, pw, ph, list_ctx=None):
    if not n.get("v", True) or n.get("bt") is None and n["k"] not in ("ScreenGui",):
        return ""
    st = []
    if n["k"] == "ScreenGui":
        w, h = pw, ph
    else:
        s, p, a = n["size"], n["pos"], n["a"]
        w, h = s[0] * pw + s[1], s[2] * ph + s[3]
        if list_ctx and "grid" in list_ctx:
            w, h = list_ctx["grid"][0], list_ctx["grid"][1]
        k = n.get("sc", 1)
        if list_ctx:
            st.append("position:relative;flex:none;width:%.1fpx;height:%.1fpx" % (w, h))
        else:
            st.append("position:absolute;left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx" % (p[0] * pw + p[1] - a[0] * w, p[2] * ph + p[3] - a[1] * h, w, h))
        tf = ""
        if k != 1: tf += "scale(%.3f)" % k; st.append("transform-origin:%d%% %d%%" % (a[0] * 100, a[1] * 100))
        if n.get("rot"): tf += " rotate(%.2fdeg)" % n["rot"]
        if tf: st.append("transform:" + tf)
        if n["bt"] < 1:
            c = css(n["bg"]); al = "%02x" % int((1 - n["bt"]) * 255)
            if "gr" in n and n["k"] == "Frame":
                g = ",".join("color-mix(in srgb, %s, transparent 0%%) %d%%" % (mulc(n["bg"], q[1]) + al, q[0] * 100) for q in n["gr"][0])
                st.append("background:linear-gradient(%ddeg,%s)" % (90 + n["gr"][1], g))
            else: st.append("background:" + c + al)
        if "r" in n: st.append("border-radius:%.0fpx" % max(n["r"][0] * h, n["r"][1]))
        if "st" in n: st.append("box-shadow:0 0 0 %.1fpx %s%02x" % (n["st"][1], css(n["st"][0]), int((1 - n["st"][2]) * 255)))
        if n["k"] == "ScrollingFrame": st.append("overflow:hidden")
        elif n.get("clip"): st.append("overflow:hidden")
        st.append("z-index:%d" % n.get("z", 1))
    o = '<div style="%s">' % ";".join(st)
    if n.get("t"):
        ww = {"Medium": 500, "SemiBold": 600, "Bold": 700, "ExtraBold": 800}.get(n["w"], 400)
        ff = "Michroma,Montserrat" if "Michroma" in n["ff"] else "Montserrat"
        jc = {"Left": "flex-start", "Center": "center", "Right": "flex-end"}[n["ta"]]
        ai = {"Top": "flex-start", "Center": "center", "Bottom": "flex-end"}[n["ty"]]
        o += '<div style="position:absolute;inset:0;display:flex;justify-content:%s;align-items:%s;font:%d %.0fpx/1.18 %s;color:%s;opacity:%.2f;white-space:%s;text-align:%s"><span>%s</span></div>' % (jc, ai, ww, n["ts"], ff, css(n["tc"]), 1 - n["tt"], "normal" if n["wrap"] else "nowrap", n["ta"].lower(), html.escape(n["t"]))
    if n.get("parts"): o += '<img src="vp/%s.png" style="position:absolute;inset:0;width:100%%;height:100%%;object-fit:contain">' % vp(n)
    ch = [c for c in n["ch"]]
    pad = n.get("pad", [0, 0, 0, 0])
    if "list" in n or "grid" in n:
        ch.sort(key=lambda c: c["lo"])
        J = {"Left": "flex-start", "Top": "flex-start", "Center": "center", "Right": "flex-end", "Bottom": "flex-end"}
        if "grid" in n: fl, ctx = "flex-wrap:wrap;gap:%dpx;align-content:flex-start" % n["grid"][2], {"grid": n["grid"]}
        else:
            d, g, ha, va = n["list"]; row = d == "Horizontal"
            fl, ctx = "flex-direction:%s;gap:%dpx;justify-content:%s" % ("row" if row else "column", g, J[ha if row else va]), {"list": 1}
        o += '<div style="position:absolute;inset:0;display:flex;padding:%dpx %dpx %dpx %dpx;%s">' % (pad[1], pad[2], pad[3], pad[0], fl)
        o += "".join(node(c, w - pad[0] - pad[2], h, ctx) for c in ch) + "</div>"
    else:
        if n["k"] == "ScrollingFrame": h = max(h, 440)
        o += "".join(node(c, w, h) for c in ch)
    return o + "</div>"


def mulc(a, b):
    a, b = a.lstrip("#"), b.lstrip("#")
    return "#" + "".join("%02x" % (int(a[i:i + 2], 16) * int(b[i:i + 2], 16) // 255) for i in (0, 2, 4))


F = os.environ.get("NI_FONTS", "")
FONTS = "".join("@font-face{font-family:%s;src:url(file://%s/%s);font-weight:%s;unicode-range:%s}" % x for x in (
    ("Montserrat", F, "fontsource-variable-montserrat-5.3.1/files/montserrat-cyrillic-wght-normal.woff2", "100 900", "U+0400-04FF"),
    ("Montserrat", F, "fontsource-variable-montserrat-5.3.1/files/montserrat-latin-wght-normal.woff2", "100 900", "U+0000-00FF,U+2000-206F"),
    ("Michroma", F, "fontsource-michroma-5.3.1/files/michroma-latin-400-normal.woff2", "400", "U+0000-00FF")))
bg = sys.argv[5] if len(sys.argv) > 5 else ""
body = node(data["ui"], W, H)
open(out.replace(".png", ".html"), "w").write('<meta charset=utf-8><style>'+FONTS+'*{box-sizing:border-box}body{margin:0;width:%dpx;height:%dpx;overflow:hidden;position:relative;background:#2a2440 url("%s") center/cover}</style>%s' % (W, H, bg, body))
todo = {k: n for k, n in jobs.items() if not os.path.exists("%s/%s.png" % (tmp, k))}
print("viewport:", len(jobs), "рендерим", len(todo))
if todo:
    render.reset()
    render.setup((160, 160), 6, strength=2.2, sun=3.2, sun_col=(1, .95, .9), sun_rot=(50, 10, 30), exposure=.3)
    s = bpy.context.scene; s.render.film_transparent = True; s.cycles.max_bounces = 2
    for k, n in todo.items():
        obs = []
        for p in n["parts"]:
            if not p.get("m"): continue
            g = GEO[p["m"]]
            lo = [min(v[i] for v in g.v) for i in range(3)]; hi = [max(v[i] for v in g.v) for i in range(3)]
            sz = [max(b - a, .05) for a, b in zip(lo, hi)]
            me = render.geo_mesh("g", g.at(*[-(a + b) / 2 for a, b in zip(lo, hi)]))
            me.materials.append(render.material(p["c"], .1, .5, EM.get(p["mat"], 0), p["t"]))
            o = bpy.data.objects.new("o", me)
            x, y, z, a, b, c, d, e, f, gg, hh, i = p["cf"]
            o.matrix_world = render.CONV @ Matrix(((a, b, c, x), (d, e, f, y), (gg, hh, i, z), (0, 0, 0, 1))) @ Matrix.Diagonal((*[q / w for q, w in zip(p["s"], sz)], 1))
            s.collection.objects.link(o); obs.append(o)
        cam = render.camera(*n["cam"], fov=28)
        render.shot("%s/%s.png" % (tmp, k))
        for o in obs + [cam]: bpy.data.objects.remove(o)
js = "const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:%d,height:%d}});await p.goto('file://%s');await p.waitForTimeout(400);await p.screenshot({path:'%s'});await b.close()})()" % (W, H, os.path.abspath(out.replace(".png", ".html")), os.path.abspath(out))
subprocess.run(["node", "-e", js], check=True)
