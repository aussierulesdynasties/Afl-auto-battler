"""Harbour Esplanade beside Marvel Stadium: the Norfolk pines, the plaza trees and the round glass office (26 Dec 2026).

    python esplanade.py LANDMARKS_IN.glb LANDMARKS_OUT.glb               # needs numpy, scipy, pillow

The pines were stacks of solid wedges. The 2023 harbour photo (Wikimedia Commons "Docklands Stadium, Melbourne, southwest view
20230219 1") shows open whorls about 0.9 m apart, five to seven branches each, every branch a feather of needles that lifts to
its tip, sky between the whorls, the lowest fifth of the trunk bare. The register's places and heights stay.
The round office stood 22 m tall as a plain drum. In that photo it is 34 m: six storeys and a crown over an open undercroft on
raking concrete legs, dark louvre blades round every floor, dark and mint panes, pale strips and yellow fins.
The plaza's round clumps go to the game's own leafy crowns (backdrop_trees.bin).
"""
import io, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from glbkit import Kit
rng = np.random.default_rng(57); k = Kit(sys.argv[1]); HERE = os.path.dirname(os.path.abspath(__file__)); D = os.path.join(HERE, "..", "..", "..", "assets", "grounds", "marvel")


def pieces(p):
    V = p.V; _, ix = np.unique(np.round(V.reshape(-1, 3) * 100).astype(np.int64), axis=0, return_inverse=True); ix = ix.ravel().reshape(-1, 3); n = ix.max() + 1
    return connected_components(coo_matrix((np.ones(len(ix) * 2), (np.r_[ix[:, 0], ix[:, 1]], np.r_[ix[:, 1], ix[:, 2]])), shape=(n, n)), directed=False)[1][ix[:, 0]]


bark = next(p for p in k.prims if p.mat == "pine_bark"); c = pieces(bark); PINES = []
for i in range(c.max() + 1):
    v = bark.V[c == i].reshape(-1, 3); a, b = v.min(0), v.max(0); PINES.append(((a[0] + b[0]) / 2, a[1] + .5, (a[2] + b[2]) / 2, b[1] - a[1] - .5))
leaf = next(p for p in k.prims if p.mat == "atlas6_leaf"); c = pieces(leaf); n = np.bincount(c); P = np.array(PINES)
m = np.zeros((len(n), 3)); np.add.at(m, c, leaf.V.mean(1)); m /= n[:, None]
near = np.min(np.hypot(m[:, None, 0] - P[None, :, 0], m[:, None, 2] - P[None, :, 2]) - .36 * P[None, :, 3], 1) < 0
gone = near & np.isin(n, (2, 10, 20)); rest = np.isin(n, (2, 10, 20)) & ~near; print("left", np.round(m[rest][:: max(1, rest.sum() // 12)], 0).tolist()); print("pine pieces", gone.sum(), "of", np.isin(n, (2, 10, 20)).sum())
lobe = np.flatnonzero((n == 56) & ~near); used = set(); rows = []
for i in lobe:          # the plaza trees: a wide clump and the two set into it
    if i in used: continue
    g = [j for j in lobe if j not in used and np.linalg.norm(m[j] - m[i]) < 3.4]
    if len(g) != 3 and len(rows) and len(g) < 3: continue
    used |= set(g); v = leaf.V[np.isin(c, g)].reshape(-1, 3); a, b = v.min(0), v.max(0); r = .25 * (b - a)[[0, 2]].sum(); y0 = a[1] - .55 * (b[1] - a[1]); rows.append(((a[0] + b[0]) / 2, y0, (a[2] + b[2]) / 2, b[1] - y0, r)); gone[g] = True
leaf.keep &= ~gone[c]; print("plaza trees", len(rows), "heights", np.round([x[3] for x in rows][:8], 1))

f = os.path.join(D, "backdrop_trees.bin"); R = np.array(rows); lin = lambda c: (np.array(c) / 255.0) ** 2.2
np.c_[R, rng.random(len(R)) * .98].astype("<f4").tofile(f); (lin((58, 68, 42)) * rng.uniform(.88, 1.15, (len(R), 1))).astype("<f4").tofile(f.replace(".bin", "_col.bin"))

# ---- a branch: a feather of needles, stem along u, tip at u = 1
W, H = 1024, 512; S = 2; im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
def stroke(a, b, w, col): d.line([tuple(a), tuple(b)], fill=col + (255,), width=w)
def green(t): t = np.clip(t, 0, 1); a, b = np.array((44, 58, 30)), np.array((104, 124, 62)); return tuple((a + (b - a) * t).astype(int))
stems = []
for s in np.linspace(.03, .97, 34):
    for sg in (-1, 1):
        L = (.94 - .55 * s) * min(1, .45 + s * 3) * rng.uniform(.82, 1.06) * H * .52; th = np.radians(rng.uniform(46, 58) - 22 * s); a = np.array([s * W, H / 2 + sg * 3]); pts = [a]
        for q in range(9): th_ = th - q * np.radians(3.2); pts.append(pts[-1] + np.array([np.cos(th_), sg * np.sin(th_)]) * L / 9)
        stems.append((rng.random(), pts))
for _, pts in sorted(stems, key=lambda x: x[0]):
    tone = rng.uniform(.1, .5); pts = np.array(pts); stroke(pts[0], pts[-1], 4, green(tone * .5))
    for q in np.linspace(0, .999, 46):
        j = int(q * 9); p = pts[j] + (pts[j + 1] - pts[j]) * (q * 9 - j); u = (pts[j + 1] - pts[j]); u = u / np.linalg.norm(u); v = np.array([-u[1], u[0]]); l = 15 * (1.05 - .5 * q)
        for sg in (-1, 1): stroke(p, p + (u * .75 + v * sg * .8) * l * rng.uniform(.8, 1.2), 4, green(tone + .45 * q + rng.uniform(-.12, .12)))
stroke((0, H / 2), (W * .97, H / 2), 7, (70, 58, 42))
a = np.asarray(im).copy(); al = a[..., 3:4] / 255.0; bl = np.asarray(Image.fromarray(a).filter(ImageFilter.GaussianBlur(9))).astype(float); fill = bl[..., :3] / np.maximum(bl[..., 3:4], 1) * 255    # the colour runs on past the edge: no dark rim
a[..., :3] = np.where(a[..., 3:4] > 0, a[..., :3], np.where(bl[..., 3:4] > 2, np.clip(fill, 0, 255), (60, 76, 40))).astype("u1"); b = io.BytesIO(); Image.fromarray(a).resize((512, 256), Image.LANCZOS).save(b, "PNG")
k.paint("pine_card_leaf", rough=1.0, tex=b.getvalue(), cut=True)

T, UV = [], []
def card(p0, p1, e0, e1, u0, u1, v0, v1):
    T.append(np.array([[p0, p1, p1 + e1], [p0, p1 + e1, p0 + e0]])); UV.append(np.array([[[u0, v0], [u1, v0], [u1, v1]], [[u0, v0], [u1, v1], [u0, v1]]]))
for x, y, z, h in PINES:
    base = np.array((x, y, z)); z0 = h * rng.uniform(.17, .23); gap = np.clip(h * .062, .62, 1.0); nt = int((h - .5 - z0) / gap); RR = h * rng.uniform(.2, .25); a0 = rng.uniform(0, 6.28)
    for i in range(nt + 1):
        f = 1 - i / max(nt, 1); r = .35 + (RR - .35) * f ** .8; nb = 7 if f > .5 else 6 if f > .2 else 5; a0 += np.pi / nb + rng.uniform(-.25, .25); yy = z0 + gap * i + rng.uniform(-.12, .12)
        for j in range(nb):
            a = a0 + 2 * np.pi * j / nb + rng.uniform(-.14, .14); q = np.array((np.cos(a), 0, np.sin(a))); s = np.array((-q[2], 0, q[0])); L = r * rng.uniform(.85, 1.1); rise = (.02 if f > .75 else .16 + .5 * (1 - f)) + rng.uniform(-.05, .06)
            p = [base + np.array((0, yy, 0)), base + q * L * .5 + np.array((0, yy + L * rise * .35, 0)), base + q * L + np.array((0, yy + L * (rise + .1), 0))]; w = max(.3, .34 * L) * np.array((1.0, 1.0, .9)); up = np.array((0, .42, 0))
            for t in (0, 1):
                u0, u1 = t * .5, t * .5 + .5
                for sg in (-1, 1): card(p[t], p[t + 1], (s * sg + up) * w[t], (s * sg + up) * w[t + 1], u0, u1, .5, .5 + .5 * sg)
            card(p[0] + s * 0, p[2], np.array((0, .5, 0)) * w[1], np.array((0, .5, 0)) * w[2], 0, 1, .5, .02)
    t = base + np.array((0, h - .6, 0))
    for q in ((1, 0, 0), (0, 0, 1)): q = np.array(q, float); card(t - q * .3, t - q * .3 + np.array((0, 1.3, 0)), q * .6, q * .6, 0, 1, 0, 1)
k.add("pine_card_leaf", np.concatenate(T), uv=np.concatenate(UV), node="pines"); print("pines", len(PINES), "triangles", 2 * len(T))

# ---- the round office: its own ring (from the old drum), floors read off the photo with its solved camera
at2 = next(p for p in k.prims if p.mat == "atlas2"); m = at2.V.mean(1); old = (m[:, 0] > -128) & (m[:, 0] < -70) & (m[:, 2] > 90) & (m[:, 2] < 150) & (at2.V[..., 1].max(1) > 14); at2.keep &= ~old
arc = np.array([(-84.6, 152.7), (-91.0, 149.5), (-98.0, 144.2), (-104.7, 137.6), (-107.6, 131.7), (-107.4, 126.6), (-105.4, 119.6)])
for _ in range(2): arc = np.r_[arc[:1], np.concatenate([[.75 * a + .25 * b, .25 * a + .75 * b] for a, b in zip(arc[:-1], arc[1:])]), arc[-1:]]
ring = np.r_[arc, [(-89.1, 116.4), (-55.6, 140.5)]]; mid = np.array((-88.0, 134.0)); FL = [11.6, 14.9, 18.2, 21.5, 24.9, 28.3, 31.7, 34.0]; s_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.r_[ring, ring[:1]], axis=0), axis=1))]
PX = 40; W, H = int(36 * PX), int(22.4 * PX); im = Image.new("RGB", (W, H), (60, 78, 84)); d = ImageDraw.Draw(im); y = lambda v: H - (v - 11.6) * PX; cuts = [0]
while cuts[-1] < 36: cuts.append(cuts[-1] + rng.choice([.75, .9, 1.5, 1.5, 1.6]))
cuts[-1] = 36
for f in range(7):
    z0, z1 = FL[f], FL[f + 1]
    for j, (a, b) in enumerate(zip(cuts[:-1], cuts[1:])):
        mint = np.array((112, 150, 144)) + rng.normal(0, 5, 3); dark = np.array((38, 62, 84)) * rng.uniform(.75, 1.35); kind = (j * 7) % 23
        lo = mint; hi = mint * .97 if (f == 6 or rng.random() < .16) else dark
        if kind == 3: lo = hi = np.array((158, 176, 200))          # pale strips up the whole face
        if kind == 11 and 1 <= f <= 5: lo = hi = np.array((222, 206, 120))
        d.rectangle([a * PX, y(z1), b * PX, y(z0 + 1.0)], fill=tuple(int(v) for v in np.clip(hi, 0, 255))); d.rectangle([a * PX, y(z0 + 1.0), b * PX, y(z0)], fill=tuple(int(v) for v in np.clip(lo, 0, 255)))
        d.line([(a * PX, y(z1)), (a * PX, y(z0))], fill=(42, 52, 56), width=3)
    for v in (z0, z0 + 1.0): d.line([(0, y(v)), (W, y(v))], fill=(42, 52, 56), width=3)
b = io.BytesIO(); im.save(b, "PNG"); k.paint("round_office", rough=.22, tex=b.getvalue()); k.paint("round_louvre", (44, 46, 48), rough=.6); k.paint("round_leg", (150, 146, 138), rough=.9); k.paint("round_roof", (92, 84, 76), rough=.9); k.paint("round_shop", (70, 92, 96), rough=.25)
def P3(p, y_): return np.array((p[0], y_, p[1]))
def inn(p, w): v = mid - p; return p + v / np.linalg.norm(v) * w
def Q4(a, b, c_, d_): return np.array([[a, b, c_], [a, c_, d_]])
G, U, LV, LG, RF, SH = [], [], [], [], [], []; n = len(ring)
for i in range(n):
    a, b = ring[i], ring[(i + 1) % n]; G.append(Q4(P3(a, 11.6), P3(b, 11.6), P3(b, 34.0), P3(a, 34.0))); u0, u1 = s_[i] / 36, s_[i + 1] / 36; U.append(np.array([[[u0, 1], [u1, 1], [u1, 0]], [[u0, 1], [u1, 0], [u0, 0]]]))
    ai, bi = inn(a, 4.0), inn(b, 4.0); SH.append(Q4(P3(ai, 0), P3(bi, 0), P3(bi, 11.6), P3(ai, 11.6))); RF += [np.array([[P3(a, 11.6), P3(b, 11.6), P3(mid, 11.6)]]), np.array([[P3(a, 34.0), P3(b, 34.0), P3(mid, 34.0)]])]
    c0, c1 = inn(a, 3.0), inn(b, 3.0); RF.append(Q4(P3(c0, 34.0), P3(c1, 34.0), P3(c1, 35.6), P3(c0, 35.6))); RF.append(np.array([[P3(c0, 35.6), P3(c1, 35.6), P3(mid, 35.6)]]))
    if i < len(arc) - 1 or i == n - 1:
        for f in FL[1:7]:
            for dy, w in ((-.28, .75), (.02, .95), (.32, .75)):
                o0, o1 = inn(a, -w), inn(b, -w); LV += [Q4(P3(a, f + dy), P3(b, f + dy), P3(o1, f + dy), P3(o0, f + dy)), Q4(P3(o0, f + dy - .05), P3(o1, f + dy - .05), P3(o1, f + dy + .05), P3(o0, f + dy + .05))]
for t in np.linspace(.06, .94, 7):      # raking legs under the rim
    j = t * (len(arc) - 1); i = int(j); p = arc[i] + (arc[i + 1] - arc[i]) * (j - i); q = arc[min(i + 1, len(arc) - 1)] - arc[max(i - 1, 0)]; q /= np.linalg.norm(q); a, b = P3(inn(p, 2.6) - q * 1.3, 0), P3(inn(p, .7) + q * 1.3, 11.6)
    from glbkit import tube
    LG.append(tube(a, b, .55, .42, 10))
k.add("round_office", np.concatenate(G), uv=np.concatenate(U), node="round"); k.add("round_louvre", np.concatenate(LV), node="round"); k.add("round_leg", np.concatenate(LG), node="round"); k.add("round_roof", np.concatenate(RF), node="round"); k.add("round_shop", np.concatenate(SH), node="round")
print("round office", old.sum(), "old triangles out"); k.save(sys.argv[2])
