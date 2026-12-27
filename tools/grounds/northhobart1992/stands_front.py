"""stands_front.py: the covered stands of North Hobart Oval, their fronts and benches (run on polish.py's glb, before face_right.py).

    python stands_front.py IN.glb OUT.glb

The stand by the works (node "se"), from the June 1990 broadcast (Q/north_hobart/tv f3124, f3310, f4185) and the 2023 photos of the same stand: a pale wall 2.95 m high along its foot, landings in it at both ends
and at a third and two thirds of its length, a flight down each way from the two in the middle and one inward from each end, white solid sides, a dark door half way between; two pipe rails along the
wall's top; a way up through the rows behind every landing; planks on legs, not solid blocks; two posts under the roof; framed panes in the back part of both ends.
Letitia Street and Lewis Street: their benches were solid blocks too, now planks on legs. The standing terrace's risers darker than its treads, as the stained steps are in every photo."""
import sys, os, io, json, math
import numpy as np
from PIL import Image
import shapely
from shapely.geometry import Polygon
from shapely.ops import unary_union
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(HERE))
from glbkit import Kit, quad, box, beam, tube
IN, OUT = sys.argv[1:3]; k = Kit(IN); UP = np.array([0, 1., 0])
def mean(name):
    m = next(m for m in k.j["materials"] if m["name"] == name); t = m["pbrMetallicRoughness"].get("baseColorTexture")
    if t is None: return 1.0
    x = k.j["textures"][t["index"]]; s = x.get("source", x.get("extensions", {}).get("EXT_texture_webp", {}).get("source")); a = np.asarray(Image.open(io.BytesIO(k.raw(k.j["images"][s]["bufferView"]))).convert("RGB")) / 255.; return float((a ** 2.2).mean())
MH = mean("nh_hard"); lin = lambda c: (np.asarray(c, float) / 255) ** 2.2; srgb = lambda c: np.clip(c, 0, 1) ** (1 / 2.2) * 255
WALL, SIDE, TREAD, RISE, PLANK, LEG, PIPE, DARK = (134, 132, 121), (160, 158, 147), (112, 110, 102), (92, 90, 83), (138, 132, 118), (70, 68, 64), (142, 144, 141), (44, 43, 42)
def hard(t, col, node="se"):          # the game's own concrete, 1 m of it to a metre
    t = np.asarray(t, float); n = np.abs(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])); flat = n[:, 1] > .7 * np.linalg.norm(n, axis=1); along = t @ np.array([AX[0], 0, AX[1]]); back = t @ np.array([-AX[1], 0, AX[0]])
    k.add("nh_hard", t, np.stack([along, np.where(flat[:, None], back, t[..., 1])], -1) / 3.0, node, srgb(lin(col) / MH))
def plain(t, col, node="se"): k.add("nh_plain", t, None, node, col)

# ---------------------------------------------------------------- the stand by the works
F0, F1, B0, B1 = (np.array(p) for p in ((-7.92, 79.44), (-46.52, 77.11), (-8.63, 92.99), (-46.14, 91.15))); L = float(np.linalg.norm(F1 - F0)); D = 13.8; AX = (F1 - F0) / L
def P(t, s, y): f = F0 + (F1 - F0) * (t / L); b = B0 + (B1 - B0) * (t / L); q = f + (b - f) * (s / D); return np.array([q[0], y, q[1]])
v3 = lambda d: np.array([d[0], 0, d[1]]); T_ = v3(AX); S_ = P(L / 2, D, 0) - P(L / 2, 0, 0); S_ /= np.linalg.norm(S_)
for n, m in (("se", "tread_se"), ("se", "concrete_se"), ("se", "render_se"), ("se_bench", ""), ("se_glass", "")): k.drop(n, m)
def slab(t0, t1, s0, s1, y0, y1, col, top=None, faces="tfblr"):
    """a solid between two lines along and two back: top, front, back, both ends"""
    p = lambda t, s, y: P(t, s, y)
    if "t" in faces: hard(quad(p(t0, s0, y1), p(t1, s0, y1), p(t1, s1, y1), p(t0, s1, y1)), top or col)
    if "f" in faces: hard(quad(p(t0, s0, y0), p(t1, s0, y0), p(t1, s0, y1), p(t0, s0, y1)), col)
    if "b" in faces: hard(quad(p(t1, s1, y0), p(t0, s1, y0), p(t0, s1, y1), p(t1, s1, y1)), col)
    if "l" in faces: hard(quad(p(t0, s1, y0), p(t0, s0, y0), p(t0, s0, y1), p(t0, s1, y1)), col)
    if "r" in faces: hard(quad(p(t1, s0, y0), p(t1, s1, y0), p(t1, s1, y1), p(t1, s0, y1)), col)
Y0, RI, TR, NR = 2.95, .45, .80, 15; W = .62; ends = (.22, L - .22); MID = [ends[0] + W, L / 3, 2 * L / 3, ends[1] - W]; LAND, OUTW, RUN, NS = 2.35, 1.5, .25, 12
gaps = [(m - W, m + W) for m in MID]; seg = [(gaps[i][1], gaps[i + 1][0]) for i in range(3)]          # the rows' three blocks between the ways up
for r in range(NR):
    s0, s1, y = TR * r, TR * (r + 1) if r < NR - 1 else D - .15, Y0 + RI * r
    for a, b in seg:
        slab(a, b, s0, s1, y - RI, y, RISE, TREAD, "tf" if r else "t")
        if r == NR - 1: continue
        q0, q1 = a + .08, b - .08; n = int(math.ceil((q1 - q0) / 3.8)); w = (q1 - q0) / n          # planks of about 3.8 m on legs of angle iron
        for i in range(n):
            c = (P(q0 + w * (i + .5), s0 + .52, y)); plain(box(c + UP * .405, T_ * (w / 2 - .02), UP * .024, S_ * .155), PLANK, "se_bench")
        for i in range(2 * n + 1): plain(box(P(np.clip(q0 + w * i / 2, q0 + .1, q1 - .1), s0 + .52, y + .19), T_ * .025, UP * .19, S_ * .13), LEG, "se_bench")
    for g0, g1 in gaps:
        if r: slab(g0, g1, s0, s1, y - RI, y, RISE, TREAD, "tf"); slab(g0, g1, s0 - TR / 2, s0, y - RI, y - RI / 2, RISE, TREAD, "tflr")
        else: slab(g0, g1, .2, s1, LAND, y, RISE, TREAD, "tf")
for g0, g1 in gaps:                    # from the landing up to the front row through the wall
    slab(g0, g1, -.30, -.05, LAND, LAND + .2, RISE, TREAD, "tf"); slab(g0, g1, -.05, .2, LAND + .2, LAND + .4, RISE, TREAD, "tf")
    for x in (g0, g1): hard(quad(P(x, 0, LAND), P(x, .8, LAND), P(x, .8, Y0), P(x, 0, Y0)), WALL)
# the wall along its foot: doors half way between the landings, openings behind them
doors = [((a + b) / 2 - .5, (a + b) / 2 + .5) for a, b in seg]; xs = sorted({ends[0], ends[1], *[x for g in gaps + doors for x in g]})
for a, b in zip(xs[:-1], xs[1:]):
    m = (a + b) / 2; lo, hi = -.3, Y0
    if any(d[0] < m < d[1] for d in doors): lo = 2.10; plain(quad(P(a, .28, -.3), P(b, .28, -.3), P(b, .28, lo), P(a, .28, lo)), DARK); [hard(quad(P(x, 0, -.3), P(x, .28, -.3), P(x, .28, lo), P(x, 0, lo)), WALL) for x in (a, b)]; hard(quad(P(a, 0, lo), P(b, 0, lo), P(b, .28, lo), P(a, .28, lo)), WALL)
    if any(g[0] < m < g[1] for g in gaps): hi = LAND
    hard(quad(P(a, 0, lo), P(b, 0, lo), P(b, 0, hi), P(a, 0, hi)), WALL)
def rail(pts, h=(1.0, .55), r=.024, col=PIPE):
    for y in h:
        for a, b in zip(pts[:-1], pts[1:]): plain(tube(a + UP * y, b + UP * y, r, n=6), col, "se_rails")
    for p in pts: plain(tube(p, p + UP * h[0], r, n=6), col, "se_rails")
for a, b in seg: rail([P(t, .10, Y0) for t in np.linspace(a + .03, b - .03, 6)], (.88, .46))
for i, m in enumerate(MID):
    slab(m - W - .1 * (i > 0), m + W + .1 * (i < 3), -OUTW, 0 if i in (0, 3) else -.0, -.3, LAND, SIDE, TREAD, "tflr")
    ways = [1] if i == 0 else [-1] if i == 3 else [-1, 1]; o = -OUTW + .07
    for w in ways:
        e = m + w * (W + .1); rs = (LAND + .02) / NS
        for j in range(NS - 1):         # the flight: each step solid to the ground, seen from its open side as one white wall with a straight top
            y = LAND - rs * (j + 1); a, b = sorted((e + w * RUN * j, e + w * RUN * (j + 1))); hard(quad(P(a, -OUTW + .14, y), P(b, -OUTW + .14, y), P(b, 0, y), P(a, 0, y)), TREAD); x = e + w * RUN * j; hard(quad(P(x, -OUTW + .14, y), P(x, 0, y), P(x, 0, y + rs), P(x, -OUTW + .14, y + rs)), RISE)
        f = e + w * RUN * (NS - 1); x = f; hard(quad(P(x, -OUTW + .14, -.3), P(x, 0, -.3), P(x, 0, rs), P(x, -OUTW + .14, rs)), RISE)
        for s in (-OUTW, -OUTW + .14): hard(np.array([[P(e, s, -.3), P(f, s, -.3), P(f, s, rs + .06)], [P(e, s, -.3), P(f, s, rs + .06), P(e, s, LAND + .06)]]), SIDE)
        hard(quad(P(e, -OUTW, LAND + .06), P(f, -OUTW, rs + .06), P(f, -OUTW + .14, rs + .06), P(e, -OUTW + .14, LAND + .06)), SIDE); hard(quad(P(f, -OUTW, -.3), P(f, -OUTW + .14, -.3), P(f, -OUTW + .14, rs + .06), P(f, -OUTW, rs + .06)), SIDE)
        rail([P(e, o, LAND + .06), P((e + f) / 2, o, (LAND + rs) / 2 + .06), P(f, o, rs + .06)], (.95, .50))
    rail([P(m - W - (.07 if i else -.05), o, LAND), P(m + W + (.07 if i < 3 else -.05), o, LAND)])
    if i in (0, 3): x = ends[0] + .05 if i == 0 else ends[1] - .05; rail([P(x, o, LAND), P(x, -.35, LAND)])
# the ends: a raked concrete wall, a rail on its open part, panes in a dark frame behind
RK = lambda s: 3.5 + (10.3 - 3.5) * s / D
for t, inn in ((0.0, .22), (L, L - .22)):
    for x in (t, inn): hard(np.array([[P(x, 0, -.3), P(x, D, -.3), P(x, D, RK(D))], [P(x, 0, -.3), P(x, D, RK(D)), P(x, 0, RK(0))]]), WALL)
    hard(quad(P(t, 0, RK(0)), P(t, D, RK(D)), P(inn, D, RK(D)), P(inn, 0, RK(0))), WALL); hard(quad(P(t, 0, -.3), P(inn, 0, -.3), P(inn, 0, RK(0)), P(t, 0, RK(0))), WALL)
    c = (t + inn) / 2; rail([P(c, s, RK(s)) for s in np.linspace(.15, D * .39, 4)], (.55, .28)); g = D * .40; TOP = 12.28
    plain(np.array([[P(c, g, RK(g)), P(c, D, RK(D)), P(c, D, TOP)], [P(c, g, RK(g)), P(c, D, TOP), P(c, g, TOP)]]), (112, 124, 128), "se_glass")
    for s in np.linspace(g, D - .1, 4): plain(box((P(c, s, RK(s)) + P(c, s, TOP)) / 2, T_ * .06, UP * (TOP - RK(s)) / 2, S_ * .045), LEG, "se_glass")
    for y in (7.6, 9.2, 10.8): s = max(g, (y - 3.5) / 6.8 * D); plain(beam(P(c, s, y), P(c, D, y), .12, .07), LEG, "se_glass")
    plain(box((P(inn + (.25 if t == 0 else -.25), g, 7.0) + UP * 2.0), T_ * .14, UP * 2.5, S_ * .14), LEG, "se")
for m in (MID[1], MID[2]): r = int(D * .40 // TR); y = Y0 + RI * r; q = P(m + 1.5, TR * r + .12, (y + 11.3) / 2); plain(box(q, T_ * .14, UP * (11.3 - y) / 2, S_ * .14), (92, 92, 88), "se")          # the two posts in frame 4185

# ---------------------------------------------------------------- the other two: the blocks become planks, on legs
legs = 0
for node in ("letitia_bench", "lewis_bench"):
    tops = {}
    for p in k.prims:
        if p.node != node: continue
        for t in p.V[p.keep]:
            if np.ptp(t[:, 1]) < .01: tops.setdefault(round(float(t[0, 1]), 2), []).append(Polygon(t[:, [0, 2]]))
    ys = np.array(sorted(tops)); hi = np.array([y for y in ys if unary_union([q.buffer(.003) for q in tops[y]]).area > .5])
    def lift(V): d = hi[None] - V[:, 1:2]; a = np.where(np.abs(d - .42) < .012, d, 9).min(1); W_ = V.copy(); W_[:, 1] = np.where(a < 1, V[:, 1] + a - .06, V[:, 1]); return W_
    print(node, "rows", hi.tolist()); k.bend(node, "", lift)
    for y in hi:
        u = unary_union([q.buffer(.003) for q in tops[y]])
        for g in getattr(u, "geoms", [u]):
            c = g.buffer(-.13, join_style=2); c = max(getattr(c, "geoms", [c]), key=lambda q: q.area) if not c.is_empty else c
            if c.is_empty: continue
            n = max(2, int(c.exterior.length / 2 / 1.9) + 1); r = np.array(c.exterior.coords); o = c.minimum_rotated_rectangle; d = np.array(o.exterior.coords); e = d[1:] - d[:-1]; e = e[np.argmax(np.linalg.norm(e, axis=1))]; e /= np.linalg.norm(e); h = r @ e
            for a in np.linspace(h.min() + .15, h.max() - .15, n):
                w = c.intersection(shapely.LineString([e * a + np.array([-e[1], e[0]]) * v for v in (-400, 400)])); w = max(getattr(w, "geoms", [w]), key=lambda q: q.length) if not w.is_empty else None
                if w is None or w.length < .01: continue
                q = np.array(w.centroid.coords[0]); plain(box((q[0], y - .06 - .18, q[1]), v3(e) * .025, UP * .18, v3((-e[1], e[0])) * .12), LEG, node); legs += 1
print("legs under the two", legs)
# ---------------------------------------------------------------- the standing terrace: darker risers
i = next(i for i, m in enumerate(k.j["materials"]) if m["name"] == "concrete"); m = json.loads(json.dumps(k.j["materials"][i])); m["name"] = "nt_riser"; m["pbrMetallicRoughness"]["baseColorFactor"] = [.42, .42, .43, 1]; k.j["materials"].append(m)
for p in k.prims:
    if p.node == "north_terrace" and p.mat == "concrete": p.src["material"] = len(k.j["materials"]) - 1; p.mat = "nt_riser"
k.save(OUT)
