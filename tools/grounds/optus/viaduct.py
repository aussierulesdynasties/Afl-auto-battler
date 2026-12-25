"""The road beside Optus Stadium's east plaza as the one deck it is, on the finished surroundings: python viaduct.py IN_backdrop_part1.glb near_land.webp OUT.glb

Ours was four plain white slabs with solid walls, at two heights. The aerial (Google, 2025) shows one curved deck from the plaza to the railway: asphalt each way, a red middle with a blue-grey paver panel, a
footpath on the outer side, plain walls, an opening where the plaza runs under it. Photo 4a, taken from it, gives its height (3.4 m) and its white rail: four flat rails on beige posts 2.35 m apart, 1.2 m high.
The top carries our own traced ground colours (near_land.webp)."""
import io, os, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE)]
from glbkit import Kit, box, quad
from scipy.spatial import cKDTree
from shapely import box as shapely_box, contains_xy, distance, points
from shapely.geometry import Polygon

# read off the aerial, model metres (x east, z south): the stadium-side edge, the outer edge, the middle strip's two sides
IN = [(226.6, 20), (231.8, 4.4), (243.4, -14.9), (248.1, -22.7), (260.9, -42.5), (272.4, -60.7), (287.5, -77.4), (304, -95.6), (318.75, -111.8), (340.2, -133.7), (364.0, -158.4)]
OUT = [(251, 20), (256.8, 9.6), (265.1, -1.4), (271.9, -9.2), (283.9, -24.8), (293.2, -38.3), (307.3, -59.2), (318.75, -71.7), (336.5, -93.0), (355.3, -115.6), (381.3, -143.0)]
MIN = [(234.9, 20), (252.3, -11.2), (268.8, -38.3), (293.7, -73.7), (319.3, -99.8), (346.0, -128.2), (371.9, -150.8)]
MOUT = [(237.5, 20), (257.3, -9.2), (273.4, -34.2), (297.9, -65.4), (319.3, -88.3), (349.5, -121.5), (373.4, -150.5)]
HIGH = ([0, .1, .25, .4, .58, .68, 1.], [1.65, 2.6, 3.4, 3.7, 6.1, 6.6, 6.2]); N = 78; UNDER = (.2, .31)      # the deck's height along it; where the plaza runs under
SPAN = 640.


def along(P, n=N):
    P = np.array(P, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; t = np.linspace(0, s[-1], n + 1); Q = np.stack([np.interp(t, s, P[:, i]) for i in (0, 1)], -1)
    for _ in range(6): Q[1:-1] = (Q[:-2] + 2 * Q[1:-1] + Q[2:]) / 4      # a road's curve, not a chain of straights
    return Q


def build(src, near, dst):
    k = Kit(src); a, b, m0, m1 = (along(P) for P in (IN, OUT, MIN, MOUT)); t = np.linspace(0, 1, N + 1); y = np.interp(t, *HIGH); road = Polygon(np.r_[a, b[::-1]]); wide = road.buffer(1.2)
    # the old slabs, and the painted lines, kerbs and road pieces that lay under the new deck
    big = lambda c: contains_xy(road.buffer(5), c[:, 0], c[:, 2]) & (c[:, 0] < 362)
    print("old slabs off", k.drop("bg_bridges", "bridge", big), "lines, kerbs, patches off", [k.drop(n, m, lambda c: contains_xy(wide, c[:, 0], c[:, 2])) for n, m in (("bg_road_lines", "road_line"), ("bg_road_kerbs", "road_kerb"), ("bg_roads", "road_asphalt"))])
    # the land under the deck and just outside it stays below it
    A, B = a[:, None], b[:, None]; mid = (a + b) / 2; tree = lambda V: np.linalg.norm(V[..., None, [0, 2]] - mid, axis=-1).argmin(-1); zone = road.buffer(22)
    def low(V):
        W = V.reshape(-1, 3).copy(); near_ = np.flatnonzero(contains_xy(zone, W[:, 0], W[:, 2])); h = y[tree(W[near_])] - np.where(contains_xy(wide.buffer(4), W[near_, 0], W[near_, 2]), .45, .1); W[near_, 1] = np.minimum(W[near_, 1], h); return W.reshape(V.shape)
    # the railway passes under it: its bed was laid over the old road's bank, 4 to 6 m too high here
    rail = road.intersection(shapely_box(290, -160, 390, -40)); bed = np.unique(np.concatenate([p.V.reshape(-1, 3) for p in k.find("bg_rail_bed", "rail_bed")])[:, [0, 2]].round(0), axis=0); bed = bed[np.abs(bed - [330, -100]).max(1) < 160]; bt = cKDTree(bed)
    cap = lambda W, up, base: base + np.maximum(0, distance(rail, points(W[:, 0], W[:, 2])) - 5) * up
    def lower(up, base):
        def f(V): W = V.reshape(-1, 3).copy(); W[:, 1] = np.minimum(W[:, 1], cap(W, up, base)); return W.reshape(V.shape)
        return f
    def cut(V):
        W = low(V).reshape(-1, 3); d = bt.query(W[:, [0, 2]])[0]; W[:, 1] = np.minimum(W[:, 1], np.where(d < 7, cap(W, .035, .75), cap(W, .3, 1.) + np.maximum(0, d - 7) * .3)); return W.reshape(V.shape)
    k.bend("bg_rail_bed", "rail_bed", lower(.035, 1.0)); k.bend("bg_rails", "rail", lower(.035, 1.12)) if k.find("bg_rails", "rail") else k.bend("bg_rails", "rails", lower(.035, 1.12)); k.bend("bg_near_ground", "ground", cut)
    # its top: the traced colours, by place; past the trace's edge plain asphalt with the red middle
    im = Image.open(near).convert("RGB"); s = im.width / SPAN; x0, x1, z0, z1 = 222, 320, -118, 24; crop = im.crop([int((v + SPAN / 2) * s) for v in (x0, z0, x1, z1)]).resize((512, 742), Image.LANCZOS); o = io.BytesIO(); crop.save(o, "PNG")
    k.paint("viaduct_top", rough=.95, tex=o.getvalue()); k.paint("viaduct_road", (108, 113, 110), .95); k.paint("viaduct_red", (172, 100, 78), .95); k.paint("viaduct_side", (176, 168, 152), .9); k.paint("viaduct_rail", (232, 232, 228), .5); k.paint("viaduct_line", (222, 222, 218), .8)
    P = lambda q, i, dy=0.: np.array([q[i, 0], y[i] + dy, q[i, 1]]); up = lambda *q: quad(*q) if np.cross(q[1] - q[0], q[2] - q[0])[1] > 0 else quad(*q[::-1]); top, plain, red, side, rails, lines = [], [], [], [], [], []
    for i in range(N):
        j = i + 1
        if max(a[j, 0], b[j, 0]) < x1:
            for u, v in ((a, m0), (m0, m1), (m1, b)): top.append(up(P(u, i), P(v, i), P(v, j), P(u, j)))
        else: plain += [up(P(a, i), P(m0, i), P(m0, j), P(a, j)), up(P(m1, i), P(b, i), P(b, j), P(m1, j))]; red.append(up(P(m0, i), P(m1, i), P(m1, j), P(m0, j)))
        open_ = UNDER[0] < (t[i] + t[j]) / 2 < UNDER[1]
        for q in (a, b): f = [P(q, i), P(q, j), P(q, j), P(q, i)]; d = 1.1 if open_ or t[i] > .55 else 6.; side.append(quad(f[0], f[1], f[2] - [0, d, 0], f[3] - [0, d, 0]))
        if open_ or t[i] > .55: side.append(up(P(a, i, -1.1), P(b, i, -1.1), P(b, j, -1.1), P(a, j, -1.1))[:, ::-1])
        if i % 4 == 0 and i:      # the lane lines: 3 m dashes 9 m apart
            for u, v in ((a, m0), (m1, b)): w = .5 if u is a else .36; c0, c1 = (u[i] * (1 - w) + v[i] * w), (u[j] * (1 - w) + v[j] * w); d = (c1 - c0) / np.linalg.norm(c1 - c0); c1 = c0 + d * 3; g = np.array([-d[1], d[0]]) * .07; yy = y[i] + .02; y2 = y[i] + (y[j] - y[i]) * min(1, 3 / np.linalg.norm(u[j] - u[i])) + .02; lines.append(up(np.array([*(c0 - g), yy])[[0, 2, 1]], np.array([*(c0 + g), yy])[[0, 2, 1]], np.array([*(c1 + g), y2])[[0, 2, 1]], np.array([*(c1 - g), y2])[[0, 2, 1]]))
    for i in range(int(.58 * N), N, 5):      # the piers over the railway
        for u in (.12, .5, .88): c = a[i] * (1 - u) + b[i] * u; side.append(box([c[0], y[i] / 2 - 1.5, c[1]], [.45, 0, 0], [0, y[i] / 2 + .8, 0], [0, 0, .45]))
    for e in [np.abs(t - u).argmin() for u in (*UNDER, .555)]: side.append(quad(P(a, e), P(b, e), P(b, e, -6), P(a, e, -6)))
    for q, inward in ((a, 1), (b, -1)):      # the white rail on both edges
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; n = int(L[-1] / 2.35); S = np.linspace(.2, L[-1] - .2, n + 1); X = np.stack([np.interp(S, L, q[:, 0]), np.interp(S, L, y), np.interp(S, L, q[:, 1])], -1)
        D = np.gradient(X, axis=0); D /= np.linalg.norm(D, axis=1)[:, None]; G = np.stack([-D[:, 2], 0 * D[:, 0], D[:, 0]], -1); G *= np.sign(((np.stack([np.interp(S / L[-1], t, mid[:, 0]), 0 * S, np.interp(S / L[-1], t, mid[:, 1])], -1) - X * [1, 0, 1]) * G).sum(1))[:, None]; X = X + G * .25
        for c, d, g in zip(X, D, G): side.append(box(c + [0, .55, 0], d * .06, [0, .55, 0], g * .09))
        for h in (.2, .55, .87, 1.16):
            for i in range(n): c, e = X[i] + G[i] * .1 + [0, h, 0], X[i + 1] + G[i + 1] * .1 + [0, h, 0]; r = (e - c) / 2; rails.append(box((c + e) / 2, r, [0, .055, 0], G[i] * .03))
    T = np.concatenate(top); k.add("viaduct_top", T, node="bg_viaduct", uv=np.stack([(T[..., 0] - x0) / (x1 - x0), (T[..., 2] - z0) / (z1 - z0)], -1))
    for m, v in (("viaduct_road", plain), ("viaduct_red", red), ("viaduct_side", side), ("viaduct_rail", rails), ("viaduct_line", lines)): k.add(m, np.concatenate(v), node="bg_viaduct")
    # the other road bridges' white tops become asphalt
    p = next(p for p in k.prims if p.node == "bg_bridges"); c = p.V.mean(1); n = np.cross(p.V[:, 1] - p.V[:, 0], p.V[:, 2] - p.V[:, 0]); L = np.linalg.norm(n, axis=1); g = p.keep & (n[:, 1] > .9 * L) & (L > 12) & (c[:, 0] > 300); k.add("viaduct_road", p.V[g] + [0, .01, 0], node="bg_viaduct"); print("other tops painted", g.sum())
    k.save(dst); print("viaduct", sum(len(x) for v in (top, plain, red, side, rails, lines) for x in v), "triangles")


if __name__ == "__main__": build(*sys.argv[1:4])
