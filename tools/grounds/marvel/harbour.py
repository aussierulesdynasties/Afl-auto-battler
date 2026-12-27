"""Victoria Harbour's edge and the square by Gate 1, after esplanade.py (26 Dec 2026).

    python harbour.py LANDMARKS_IN.glb LANDMARKS_OUT.glb GROUND_DIR      # needs numpy, scipy, pillow

The old wharf's timber piles stood black on pale painted ground. The 2023 harbour photo (Wikimedia Commons "Docklands Stadium, Melbourne, southwest view
20230219 1", taken from the wharf at their south end) and the Google aerial (10 cm a pixel) show them in open water: grey weathered timber, dark and wet near
the foot, white capped cones, long dark beams along each row just above the water. The land's height grid held the harbour bed above the water there.
South of the round office the esplanade's two rows are Norfolk pines like the rest, not round trees; the grove by the wharf is four broad dark trees.
The square's trees were trunks with a crown on every third one, and its beds faceted lumps: they go to the game's own leafy crowns (backdrop_trees.bin).
"""
import io, json, os, struct, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from glbkit import Kit, box
from norfolk import pines
from harbour_kit import pieces, inside, away, WET, WATER, TURF, SHORE, land
SRC, OUT, D = sys.argv[1:4]; rng = np.random.default_rng(91); k = Kit(SRC)


# ---- the land goes down to the water between the piles, and slopes up under the rocks over 4 m
f = os.path.join(D, "terrain.bin"); b = open(f, "rb").read(); fh, fs, nf = struct.unpack("<3f", b[:12]); nf = int(nf); h = np.frombuffer(b[32:32 + 2 * nf * nf], "<i2").reshape(nf, nf).copy()
j, i = np.mgrid[0:nf, 0:nf]; xz = np.c_[(-fh + i * fs).ravel(), (fh - j * fs).ravel()]; d = np.min([away(xz, p) for p in WET], 0).reshape(nf, nf); low = (WATER - TURF) * 100; t = np.clip(d / 4.0, 0, 1); h2 = np.where(d < 4, np.minimum(h, low + (h - low) * t), h)
print("land lowered in", int((h2 < h - .5).sum()), "cells"); open(f, "wb").write(b[:32] + np.round(h2).astype("<i2").tobytes() + b[32 + 2 * nf * nf:])

# ---- the piles, where the register has them
a2 = next(p for p in k.prims if p.mat == "atlas2"); ix = np.flatnonzero(a2.keep); c = pieces(a2.V[ix]); n = np.bincount(c); lo = np.full((len(n), 3), 1e9); hi = -lo
np.minimum.at(lo, c, a2.V[ix].min(1)); np.maximum.at(hi, c, a2.V[ix].max(1)); s = hi - lo; m = (lo + hi) / 2; wet = np.min([away(m[:, [0, 2]], p) for p in WET], 0) < 6
cap = wet & (n == 24) & (s.max(1) < 1.6); post = wet & (n == 16) & (s[:, [0, 2]].max(1) < 1.6); a2.keep[ix[np.isin(c, np.flatnonzero(cap | post))]] = False; P = m[cap][:, [0, 2]]
P = P[np.min([away(P, p) for p in WET], 0) < 1.5]; print("piles", len(P), "posts", int(post.sum()))
im = Image.new("RGB", (128, 256)); px = np.zeros((256, 128, 3)); y = np.linspace(0, 1, 256)[:, None, None]; grain = np.array(Image.fromarray(rng.integers(0, 255, (16, 128)).astype("u1")).resize((128, 256), Image.BICUBIC)).astype(float)[..., None] / 255
spot = np.array(Image.fromarray(rng.integers(0, 255, (20, 24)).astype("u1")).resize((128, 256), Image.BICUBIC)).astype(float)[..., None] / 255
wood = np.where(grain * .7 + spot * .3 > .47, np.array((152, 144, 134.)), np.array((74, 66, 58.))) * (.82 + .36 * grain); wetc = np.array((52, 44, 34.)) * (.7 + .6 * grain); t = np.clip((y - .5 - .18 * (spot - .5)) / .16, 0, 1); px = wood * (1 - t) + wetc * t
q = io.BytesIO(); Image.fromarray(np.clip(px, 0, 255).astype("u1")).filter(ImageFilter.GaussianBlur(.7)).save(q, "PNG"); k.paint("pile_wood", rough=.95, tex=q.getvalue()); k.paint("pile_cap", (226, 225, 220), rough=.7); k.paint("pile_beam", (60, 50, 40), rough=.95)
A = np.linspace(0, 2 * np.pi, 9); ring = np.c_[np.cos(A), np.sin(A)]; W, U, C, B = [], [], [], []
for x, z in P:
    r = rng.uniform(.21, .25); top = rng.uniform(-.55, -.25); foot = WATER - .5; turn = rng.uniform(0, 1); o = np.array((x, z)); g = lambda rr, yy, i: np.array((x + rr * ring[i, 0], yy, z + rr * ring[i, 1]))
    for i in range(8):
        u0, u1 = turn + i / 8, turn + (i + 1) / 8; p0, p1, p2, p3 = g(r, foot, i + 1), g(r, foot, i), g(r * .97, top, i), g(r * .97, top, i + 1); W += [[p0, p1, p2], [p0, p2, p3]]; U += [[(u1, 1), (u0, 1), (u0, 0)], [(u1, 1), (u0, 0), (u1, 0)]]
        rc = r + .035; a, b_, c_, d_ = g(rc, top - .06, i + 1), g(rc, top - .06, i), g(rc, top + .28, i), g(rc, top + .28, i + 1); C += [[a, b_, c_], [a, c_, d_], [d_, c_, (x, top + .52, z)]]
row = np.array((.957, -.290)); side = np.array((.290, .957))      # the rows run a little north of east
for i, p in enumerate(P):
    v = P - p; al, ac = v @ row, np.abs(v @ side); j = np.flatnonzero((al > .8) & (al < 4.2) & (ac < .9))
    if len(j): q_ = P[j[np.argmin(al[j])]]; mid = (p + q_) / 2; e = (q_ - p) / 2; L = np.linalg.norm(e); e = e * (L + .12) / L; w = np.array((-e[1], e[0])) / np.linalg.norm(e) * .11; o = np.array((w[0], 0, w[1])) * 3.1; B.append(box((mid[0] + o[0], WATER + rng.uniform(.42, .5), mid[1] + o[2]), (e[0], 0, e[1]), (0, .15, 0), (w[0], 0, w[1])))
k.add("pile_wood", W, uv=U, node="piles"); k.add("pile_cap", C, node="piles"); k.add("pile_beam", np.concatenate(B), node="piles"); print("beams", len(B))

# ---- the bank of basalt rocks between the water and the quay (the photo's right hand side; the aerial shows it at all four)
CUBE = np.array([[a, b_, c_] for a in (-1, 1) for b_ in (-1, 1) for c_ in (-1, 1)], float); FACE = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]; RK, BD = [[], [], []], []; ground = land(D)
TOP = {3: [(-174.1, 95), (-165.9, 118), (-158.2, 140), (-153, 155.5), (-161, 162.3), (-181, 169.8)]}      # the south bank's upper edge is the quay's kerb (kiosk.py); the others run 4.6 m up
for n_, line in enumerate(SHORE):
    A = np.array(line, float); e = np.gradient(A, axis=0); e /= np.linalg.norm(e, axis=1)[:, None]; o = np.c_[-e[:, 1], e[:, 0]]; o[o @ np.array((1, 0.4)) < 0] *= -1; Z = np.array(TOP[n_], float) if n_ in TOP else A + o * 4.6
    def bed(p, w): return np.maximum(WATER - .45 + 1.5 * w, ground(p) + .07)
    for a, b_, c_, d_ in zip(A, A[1:], Z, Z[1:]):
        L = np.linalg.norm(b_ - a); W_ = (np.linalg.norm(c_ - a) + np.linalg.norm(d_ - b_)) / 2; at = lambda u, w: (a * (1 - u) + b_ * u) * (1 - w) + (c_ * (1 - u) + d_ * u) * w; nu, nw = max(1, int(L / 1.6)), 5
        g = np.array([[at(i / nu, j / nw * 1.12 - .12) for j in range(nw + 1)] for i in range(nu + 1)]); y = bed(g.reshape(-1, 2), np.tile(np.arange(nw + 1) / nw * 1.12 - .12, nu + 1)).reshape(nu + 1, nw + 1); G3 = np.dstack([g[..., 0], y, g[..., 1]])
        for i in range(nu):
            for j in range(nw): BD += [[G3[i, j], G3[i + 1, j], G3[i + 1, j + 1]], [G3[i, j], G3[i + 1, j + 1], G3[i, j + 1]]]
        for _ in range(int(L * W_ / .40)):
            u, w_ = rng.uniform(0, 1), rng.uniform(-.08, .97); q_ = at(u, w_); r = rng.choice((.32, .44, .58), p=(.45, .38, .17)) * rng.uniform(.85, 1.15) * (1.08 - .2 * max(w_, 0)); m3 = np.linalg.qr(rng.normal(size=(3, 3)))[0] * (r, r * rng.uniform(.6, .9), r * rng.uniform(.65, 1.0))
            v = CUBE * rng.uniform(.6, 1.0, (8, 3)) @ m3.T + (q_[0], float(bed(q_, w_)[0]) + r * .12 + rng.uniform(-.08, .06), q_[1]); RK[int(rng.choice(3, p=(.25, .4, .35))) if w_ > .3 else 0] += [v[[f_[0], f_[1], f_[2]]] for f_ in FACE] + [v[[f_[0], f_[2], f_[3]]] for f_ in FACE]
BD = np.array(BD); f_ = np.cross(BD[:, 1] - BD[:, 0], BD[:, 2] - BD[:, 0])[:, 1] < 0; BD[f_] = BD[f_][:, ::-1]
for n_, (nm, col) in enumerate((("rock_wet", (58, 52, 46)), ("rock_grey", (104, 97, 90)), ("rock_brown", (124, 106, 88)))): k.paint(nm, col, rough=.95); k.add(nm, RK[n_], node="rocks")
k.paint("rock_bed", (66, 58, 50), rough=1.0); k.add("rock_bed", BD, node="rocks"); print("rocks", sum(len(r) for r in RK) // 12)
# dark timbers fallen between the piles in front of the south bank, and the shaded water between the piles
FT = [box(np.array((x, WATER + .75, z)), np.array((np.cos(t), .34, np.sin(t))) * l_ / 2, np.array((0, .14, 0)), np.array((-np.sin(t), 0, np.cos(t))) * .15) for x, z, t, l_ in ((-172.6, 126, .5, 4.6), (-171.6, 131.5, -.9, 4.0), (-169.8, 137, .8, 4.4), (-168.6, 143.5, -.4, 3.8), (-167.4, 149, 1.1, 4.4), (-172.4, 121, -.7, 3.6), (-168.0, 153.4, .3, 4.0), (-170.4, 140, 2.4, 3.8))]
k.add("pile_beam", np.concatenate(FT), node="piles"); k.paint("dock_water", (27, 36, 40), rough=.22); from shapely.geometry import Polygon; from shapely import constrained_delaunay_triangles
DW = np.array([[(x, WATER + .04, z) for x, z in list(t.exterior.coords)[:3]] for p_ in WET for t in constrained_delaunay_triangles(Polygon(p_).buffer(0)).geoms]); f_ = np.cross(DW[:, 1] - DW[:, 0], DW[:, 2] - DW[:, 0])[:, 1] < 0; DW[f_] = DW[f_][:, ::-1]; k.add("dock_water", DW, node="nocast_dock")

# ---- the esplanade's pines run on south past the round office
tr = [p for p in k.prims if p.mat == "pine_trunk"]; V = np.concatenate([p.V[p.keep] for p in tr]); c = pieces(V); L = []
for i in range(c.max() + 1): v = V[c == i].reshape(-1, 3); L.append((*((v.min(0) + v.max(0)) / 2)[[0, 2]], v[:, 1].min(), v[:, 1].max()))
L = np.array(L); L = L[np.argsort(L[:, 2])]; PN = []
for x, z, y0, y1 in L:
    e = [q for q in PN if np.hypot(q[0] - x, q[2] - z) < .5]
    if e: e[0][3] = max(e[0][3], y1 - e[0][1])
    else: PN.append([x, y0 + .3, z, y1 - y0 - .3])
f = os.path.join(D, "trees.bin"); T = np.fromfile(f, "<f4").reshape(-1, 5); fc = f.replace(".bin", "_col.bin"); TC = np.fromfile(fc, "<f4").reshape(len(T), -1)
east = lambda z: -119.0 + (z - 108) * .287      # the east row's line, and the west row 12 to 16 m beyond the tram lines
rowed = (T[:, 1] > 100) & (T[:, 1] < 235) & (np.abs(T[:, 0] - np.interp(T[:, 1], [107, 200, 235], [-119, -88.5, -78])) < 6) & (T[:, 2] < 13); rowed |= (T[:, 1] > 180) & (T[:, 1] < 240) & (np.abs(T[:, 0] - np.interp(T[:, 1], [184, 232, 240], [-118, -106, -104])) < 6) & (T[:, 2] < 10)
grove = (T[:, 0] > -160) & (T[:, 0] < -142) & (T[:, 1] > 160) & (T[:, 1] < 184); by = np.median([p[1] for p in PN]); new = 0
for x, z, hh in T[rowed][:, :3]:
    if min(np.hypot(p[0] - x, p[2] - z) for p in PN) > 3.2: PN.append([x, by, z, float(np.clip(hh, 8.5, 12)) * rng.uniform(.95, 1.08)]); new += 1
print("pines", len(PN), "new", new, "round trees out", int(rowed.sum()), "grove", int(grove.sum()))
for p in k.prims:
    if p.mat.startswith("pine_"): p.keep &= False
for m_ in k.j["materials"]:
    if m_["name"].startswith("pine_"): m_["name"] = "old_" + m_["name"]
pines(k, PN)
G = np.array([(-150, 165, 9.5, 5.6), (-156, 170, 8.5, 4.4), (-145, 176, 9.5, 5.2), (-153, 179, 9.0, 4.8)]); T2 = np.r_[T[~(rowed | grove)], np.c_[G, rng.random(4)]]; TC2 = np.r_[TC[~(rowed | grove)], np.repeat(np.median(TC, 0)[None] * (.8, .85, .75), 4, 0)]
T2.astype("<f4").tofile(f); TC2.astype("<f4").tofile(fc)

# ---- the square: its trees and beds
box_ = lambda q: (q[:, 0] > -32) & (q[:, 0] < 62) & (q[:, 2] > 147.5) & (q[:, 2] < 214); gone = 0
for p in k.prims:
    if p.mat not in ("atlas6_leaf", "atlas2"): continue
    ix = np.flatnonzero(p.keep & box_(p.V.mean(1)))
    if not len(ix): continue
    c = pieces(p.V[ix]); n = np.bincount(c); lo = np.full((len(n), 3), 1e9); hi = -lo; np.minimum.at(lo, c, p.V[ix].min(1)); np.maximum.at(hi, c, p.V[ix].max(1)); s = hi - lo
    g = (np.isin(n, (48, 56)) if p.mat == "atlas6_leaf" else (n == 12) & (s[:, [0, 2]].max(1) < .9) & (s[:, 1] > 2) & (s[:, 1] < 6)) & (lo[:, 1] < 18); p.keep[ix[np.isin(c, np.flatnonzero(g))]] = False; gone += int(g.sum())
S = [(16, 164.5), (23, 166), (10.5, 169), (16, 171.5), (6.5, 173), (9.5, 176), (14.5, 176.5), (20, 175.5), (23.5, 172.5), (12, 179), (7, 179), (3, 180.5), (20.5, 169.5)]; R = [(x, 9.4, z, rng.uniform(5.6, 7.4), rng.uniform(2.3, 3.1)) for x, z in S]
def bed(cx, cz, ax, az, turn, n_):
    for _ in range(n_): r = np.sqrt(rng.random()); a = rng.uniform(0, 6.28); x, z = ax * r * np.cos(a), az * r * np.sin(a); R.append((cx + x * np.cos(turn) - z * np.sin(turn), 9.3, cz + x * np.sin(turn) + z * np.cos(turn), rng.uniform(1.3, 2.4), rng.uniform(1.0, 1.7)))
bed(-11.5, 194.5, 9.0, 6.0, -.35, 34); bed(-9, 171, 4.4, 2.0, -.9, 9); [bed(x, z, 4.6, 3.0, -.45, 8) for x, z in ((-60, 172), (-52, 166), (-44, 161), (-36, 157), (-30, 154))]; bed(-33, 212, 4.0, 2.4, -.8, 8); print("the square: lumps and bare trunks out", gone, "trees and shrubs in", len(R))
f = os.path.join(D, "backdrop_trees.bin"); O = np.fromfile(f, "<f4").reshape(-1, 6); fc = f.replace(".bin", "_col.bin"); OC = np.fromfile(fc, "<f4").reshape(len(O), 3); kp = ~box_(O[:, :3]); R = np.array(R)
one = np.hypot(O[:, 0:1] - T2[:, 0], O[:, 2:3] - T2[:, 1]) < np.maximum(2.5, T2[:, 3] * .9); pn = np.array([[p[0], p[2]] for p in PN]); two = np.hypot(O[:, 0:1] - pn[:, 0], O[:, 2:3] - pn[:, 1]) < 3.5; kp &= ~(one.any(1) | two.any(1)); print("trees in both lists", int(one.any(1).sum()), "on a pine", int(two.any(1).sum()))
lin = lambda c: (np.array(c) / 255.0) ** 2.2
np.r_[O[kp], np.c_[R, rng.random(len(R)) * .98]].astype("<f4").tofile(f); np.r_[OC[kp], lin((56, 70, 40)) * rng.uniform(.85, 1.2, (len(R), 1))].astype("<f4").tofile(fc)
k.save(OUT)
