"""Optus Stadium's big stairs from the east plaza up to the podium, on the finished glb (after plaza.py): NP east_stairs.py IN.glb OUT.glb
NP east_stairs.py --backdrop IN.glb OUT.glb takes the made-up house off the garden east of the plaza and puts the long concrete shelter there.

Read off the aerial (Google, 3 cm a pixel): the podium stays level at 7 m to a line across the stadium's side; from there two flights, 18 and 22 risers with a
landing between, run down to the plaza, six rows of handrails, a low wall each side of the wide flight, a narrow flight against the building, dark tactile
strips at the head and foot, short two-headed lamps on the landing and the head. Ours sloped down as a ramp and ended in a 4.7 m drop."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE), HERE]
from glbkit import Kit, box, pipe, quad

TOP, FOOT, R1, R2 = 7.0, .15, 18, 22; RISE = (TOP - FOOT) / (R1 + R2); L1, LAND, L2 = 5.2, 1.4, 6.3; S1, S2 = L1 + LAND, L1 + LAND + L2
T0 = np.array([112.5, 40.6]); D = np.array([.9483, .3173]); N = np.array([.3173, -.9483])      # the head's inner corner, along the steps, down them
IN, ROWS = -4.1, (1.1, 3.05, 5.0, 6.95, 8.9, 10.85); wall_in = lambda s: -.035 * s; out = lambda s: 12.1 + .05 * s
at = lambda w, s, y: np.array([T0[0] + D[0] * w + N[0] * s, y, T0[1] + D[1] * w + N[1] * s])


def side(P): q = np.asarray(P)[..., [0, 2]] - T0; return q @ D, q @ N


def line(s):
    """The line of the step edges (what a rail or a wall follows): level at the head, on the landing and at the foot."""
    return np.interp(s, [0, L1, S1, S2], [TOP, TOP - R1 * RISE, TOP - R1 * RISE, FOOT])


def clip(V, f):
    """The part of the triangles where f(corner) <= 0."""
    keep = []
    for t in V:
        d = f(t); o = []
        for i in range(3):
            a, b, p, q = t[i], t[(i + 1) % 3], d[i], d[(i + 1) % 3]
            if p <= 0: o.append(a)
            if (p < 0 < q) or (q < 0 < p): o.append(a + (b - a) * p / (p - q))
        keep += [[o[0], o[i], o[i + 1]] for i in range(1, len(o) - 1)]
    return np.array(keep).reshape(-1, 3, 3)


def lamp(p, to, h=4.6):
    d = (to - p) * [1, 0, 1]; d /= np.linalg.norm(d); s = np.array([-d[2], 0, d[0]]); T = [pipe([p, p + [0, h - .08, 0]], [.08, .05], 7)]
    for g in (1, -1): a = p + [0, h - .1, 0]; T += [pipe([a, a + s * g * .45 + [0, .06, 0]], .03, 5), box(a + s * g * .85 + [0, .08, 0], s * .42, [0, .04, 0], d * .15)]
    return np.concatenate(T)


def raking(w, thick, top, s0, s1, foot=-.3):
    """A solid wall down the side: w(s) its middle, top(s) its top."""
    S = sorted({s0, s1, *[s for s in (0., L1, S1, S2) if s0 < s < s1]}); T = []; h = thick / 2
    for a, b in zip(S, S[1:]):
        A = [at(w(a) + g * h, a, y) for g in (-1, 1) for y in (foot, top(a))]; B = [at(w(b) + g * h, b, y) for g in (-1, 1) for y in (foot, top(b))]
        T += [quad(A[0], B[0], B[1], A[1]), quad(B[2], A[2], A[3], B[3]), quad(A[1], B[1], B[3], A[3])]
        if a == s0: T.append(quad(A[2], A[0], A[1], A[3]))
        if b == s1: T.append(quad(B[0], B[2], B[3], B[1]))
    return np.concatenate(T)


def rail(w, a, b, base=line, post=.9, h=.95):
    S = np.unique(np.r_[np.arange(a, b, post), b, [s for s in (0., L1, S1, S2) if a < s < b]]); P = [at(w(s), s, base(s) + h) for s in S]
    return np.concatenate([pipe(P, .024, 6)] + [pipe([at(w(s), s, base(s) - .1), at(w(s), s, base(s) + h)], .02, 5) for s in S if s in (a, b) or abs((s - a) / post % 1) < 1e-6])


def build(src, dst):
    k = Kit(src); tri = {}
    edge = next(p for p in k.prims if p.node == "optus" and p.mat == "terrace").V.reshape(-1, 3); g = (edge[:, 0] > 100) & (edge[:, 2] < 60) & (edge[:, 2] > 20); edge = np.unique(edge[g].round(3), axis=0)
    outer = edge[side(edge)[0] > 2]; outer = outer[np.argsort(outer[:, 2])]
    slope = lambda z: np.interp(z, outer[:, 2], outer[:, 1])      # how high the old ramp is at an outer edge place, by its z
    def near(m): w, s = side(m); return (m[:, 0] > 100) & (s > -14) & (s < 9) & (w < 14) & (m[:, 2] < 57) & (m[:, 1] < 8.5)
    ramp = lambda m: near(m) & (m[:, 1] > 4.4); wall = lambda m: near(m) & (side(m)[0] > -4) & (m[:, 0] < 127)
    p = next(p for p in k.prims if p.node == "optus" and p.mat == "terrace"); V = p.V[ramp(p.V.mean(1)) & p.keep].copy(); V[..., 1] = TOP
    tri["terrace"] = np.concatenate([clip(V, lambda t: side(t)[1]), clip(clip(V, lambda t: -side(t)[1]), lambda t: side(t)[0] - IN + 1.6)])      # up to the head of the stairs, and inside the building
    p = next(p for p in k.prims if p.node == "optus" and p.mat == "podwall"); V = p.V[wall(p.V.mean(1)) & p.keep].copy(); V[..., 1] += np.where(V[..., 1] > 4, TOP - np.clip(slope(V[..., 2] + .06), 4.5, TOP), 0); tri["podwall"] = clip(V, lambda t: side(t)[1])
    print("level again:", k.drop("optus", "terrace", ramp), k.drop("optus", "podwall", wall))
    lost = k.drop("optus", "lamp", lambda m: (m[:, 0] > 110) & (side(m)[1] > -9) & (side(m)[0] > 0) & (m[:, 2] < 54) & (m[:, 1] > 4.4)); print("old lamps taken off", lost)
    for mat in ("column", "dark", "storey", "white", "steel"): k.bend("optus", mat, lambda V: V + np.where((V[..., 0] > 104.5) & (V[..., 0] < 108) & (V[..., 2] > 37) & (V[..., 2] < 45) & (V[..., 1] > 5.3) & (V[..., 1] < 7.8), 1.6, 0)[..., None] * [0, 1, 0])      # the kiosk that stood on the slope
    wall_uv = lambda V: np.stack([side(V)[1] / 4.8, 1 - V[..., 1] / 2.4], -1)
    k.add("terrace", tri["terrace"], node="optus_podium", uv=np.stack([tri["terrace"][..., 0] / 12, tri["terrace"][..., 2] / 12 + 1], -1)); k.add("podwall", tri["podwall"], node="optus_podium", uv=wall_uv(tri["podwall"]))
    k.paint("stair_tread", (158, 112, 94), .85); k.paint("stair_riser", (118, 82, 70), .85); k.paint("stair_edge", (186, 142, 122), .8); k.paint("stair_strip", (58, 56, 58), .8); k.paint("stair_wall", (172, 126, 106), .85)
    tread, riser, nose, strip = [], [], [], []
    # the steps' front edges: s of riser i (0 at the head); after riser R1 comes the landing
    F = [L1 / R1 * i for i in range(R1)] + [S1 + L2 / R2 * i for i in range(R2)]
    for i, s in enumerate(F):
        y = TOP - RISE * (i + 1); e = F[i + 1] if i + 1 < len(F) else S2 + .4; riser.append(quad(at(out(s), s, y), at(IN, s, y), at(IN, s, y + RISE), at(out(s), s, y + RISE)))
        nose.append(quad(at(IN, s, y + RISE + .004), at(out(s), s, y + RISE + .004), at(out(s), s - .055, y + RISE + .004), at(IN, s - .055, y + RISE + .004)))
        if i + 1 < len(F): tread.append(quad(at(IN, s, y), at(IN, e, y), at(out(e), e, y), at(out(s), s, y)))
    for a, b, y in ((-.75, -.12, TOP + .006), (S2 + .12, S2 + .75, FOOT + .03)):
        for u, v in zip((wall_in(a) + .3,) + ROWS, ROWS + (out(a) - .3,)): strip.append(quad(at(u + .12, a, y), at(u + .12, b, y), at(v - .12, b, y), at(v - .12, a, y)))
    k.add("stair_tread", np.concatenate(tread)[:, ::-1], node="east_stairs"); k.add("stair_riser", np.concatenate(riser), node="east_stairs"); k.add("stair_edge", np.concatenate(nose), node="east_stairs"); k.add("stair_strip", np.concatenate(strip)[:, ::-1], node="east_stairs")
    walls = [raking(wall_in, .34, lambda s: line(s) + .9, -.4, S2 + .5), raking(lambda s: out(s), .3, lambda s: TOP + 1.1 if s <= S1 - .8 else line(s) + 1.1, 0., S1 - .8), raking(lambda s: out(s), .3, lambda s: line(s) + 1.1, S1 - .8, S2 + .6)]
    k.add("stair_wall", walls[0], node="east_stairs"); W = np.concatenate(walls[1:]); k.add("podwall", W, node="east_stairs", uv=wall_uv(W)); R = []
    for w in ROWS: R += [rail(lambda s: w, -.35, L1 + .3), rail(lambda s: w, S1 - .3, S2 + .35)]
    R += [rail(lambda s: wall_in(s) + .3, -.35, S2 + .35, post=1.6), rail(lambda s: out(s) - .28, -.35, S2 + .35, post=1.6), rail(lambda s: IN + .35, -.35, S2 + .35, post=1.6), rail(lambda s: (IN + wall_in(s)) / 2, -.35, S2 + .35)]
    k.add("plaza_steel", np.concatenate(R), node="east_stairs"); c = np.array([-27.32, 0, 5.16]); y1 = TOP - R1 * RISE
    k.add("plaza_steel", np.concatenate([lamp(np.array([x, y, z]), c) for x, z, y in ((119.5, 37.0, y1), (125.0, 39.1, y1), (117.1, 43.0, TOP), (122.5, 45.1, TOP), (120.2, 51.4, TOP))]), node="east_stairs")
    k.save(dst); print("stairs", sum(len(x) for x in tread + riser + nose + strip + walls + R), "triangles")


def backdrop(src, dst):
    k = Kit(src); here = lambda m: (m[:, 0] > 219) & (m[:, 0] < 237) & (m[:, 2] > -9) & (m[:, 2] < 12) & (m[:, 1] < 9)
    print("the house taken off:", [k.drop(p.node, p.mat, here) for p in list(k.prims) if "house" in p.node and here(p.V.mean(1)).any()])
    g = next(p for p in k.prims if p.node == "bg_near_ground"); m = g.V.mean(1); y = float(np.median(m[here(m), 1])); print("ground there", y)
    A, B, C, E = [np.array(v, float) for v in ((229.1, -7.6), (231.9, -7.3), (224.6, 7.1), (221.9, 5.8))]; up = lambda p, h: np.array([p[0], h, p[1]]); T = []

    def slab(q, y0, y1):
        lo, hi = [up(p, y0) for p in q], [up(p, y1) for p in q]; o = [quad(hi[0], hi[3], hi[2], hi[1]), quad(lo[0], lo[1], lo[2], lo[3])]
        for i in range(4): j = (i + 1) % 4; o.append(quad(lo[j], lo[i], hi[i], hi[j]))
        return o
    T += slab((A, B, C, E), y + 2.45, y + 2.72); f = (C - B) / np.linalg.norm(C - B); r = (A - B) / np.linalg.norm(A - B)
    T += slab((B + r * .3, B, C, C + r * .3), y - .6, y + 2.45) + slab((E - f * .3, C - f * .3, C, E), y - .6, y + 2.45)
    a, b = np.array([226.9, -8.2]), np.array([221.3, 2.9]); q = (b - a) / np.linalg.norm(b - a); s = np.array([-q[1], q[0]]) * .19; T += slab((a - s, a + s, b + s, b - s) if np.cross(np.r_[b - a, 0], np.r_[s, 0])[2] > 0 else (a + s, a - s, b - s, b + s), y - .4, y + .5)
    k.paint("shelter_concrete", (192, 182, 154), .9); k.add("shelter_concrete", np.concatenate(T), node="bg_plaza_shelter"); k.save(dst)


if __name__ == "__main__": (lambda a: backdrop(*a[1:3]) if a[0] == "--backdrop" else build(*a[:2]))(sys.argv[1:])
