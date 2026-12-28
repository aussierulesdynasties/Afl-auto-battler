"""Manuka Oval's polish pass (26 Dec 2026): from the untouched model to the finished files, no Blender, run again and again.

    python polish.py BASE OUT        BASE holds manuka.glb, its three backdrop glbs and backdrop_trees*.bin as they were; OUT gets the same, and the seat files

The plan is the February 2026 aerial (high things put back west by 0.075 of their height); the heights come off three photos whose
cameras were solved together on the six light towers, the fence and the building's own corners: the media centre from the Bradman
side, the same from the south-east, and the whole ground from the south. Built by Part, one node a building, over glbkit.

Model metres: x east, y up, z south. off(b, d) is the point d metres past the fence along its outward normal at bearing b (the fence is
manuka.json's Fourier curve)."""

import glob, io, json, math, os, struct, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from shapely.geometry import Polygon, LineString, box as sbox
from shapely.ops import polygonize, unary_union
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(HERE))
import face_right
from glbkit import Kit, box, beam, tube, pipe
J = json.load(open(os.path.join(HERE, "model", "manuka.json"))); FC = np.array(J["fence"]["fourier"]); C = np.array(J["C"]); K = np.arange(1, (len(FC) - 1) // 2 + 1)
# metres a texture covers (width, height), as model/paint.py drew them
TILE = dict(conc=(6, 3), conc_dk=(6, 3), concourse=(6, 3), tread=(4, 1), riser=(4, .5), tier_wall=(6, 2), plinth=(6, 2), render_white=(8, 8), render_cream=(6, 6), backwall=(6, 4), roof_grey=(8, 8),
            roof_white=(8, 8), roof_soffit=(8, 4), fascia_dark=(6, 1), fascia_white=(6, 2.6), rim_dark=(6, 1), tower=(3, 6), glass_rail=(3, 1), box_glass=(6, 3), glass_dark=(6, 3.4), plant=(3, 2), grass_bank=(10, 10),
            path=(4, 4), kerb=(2, .4), gravel=(6, 6), hedge=(3, 1.5), stone=(2, 2), paving=(6, 6), mk_clad=(4.8, 1.2), mk_brick=(1.92, .688), mk_tan=(1.92, .688), mk_rib=(1.652, 1), mk_wave=(1.2, 1), mk_asphalt=(3, 3), mk_block=(.8, .8), mk_stones=(3, 3), mk_stone=(1.8, 1.6), mk_path=(4, 4), mk_dirt=(9, 9), mk_dry=(9, 9), mk_bare=(8, 8), mk_blockh=(1.68, 2.08), mk_hedge=(1.1, 2.2), mk_bank=(17, 13), mk_gravel=(7, 7))


def _r(b): a = np.radians(b); return FC[0] + np.cos(np.multiply.outer(a, K)) @ FC[1::2] + np.sin(np.multiply.outer(a, K)) @ FC[2::2]
def _fp(b): a = np.radians(b); r = _r(b); return np.stack([C[0] + r * np.sin(a), -(C[1] + r * np.cos(a))], -1)


def nrm(b):
    """the fence's outward normal in plan (x, z)"""
    b = np.asarray(b, float); t = _fp(b + .01) - _fp(b - .01); t /= np.linalg.norm(t, axis=-1, keepdims=True); return np.stack([-t[..., 1], t[..., 0]], -1) * -1


if float(nrm(90.)[0]) < 0:
    _n = nrm
    def nrm(b): return -_n(b)


def tan(b):
    """clockwise along the fence, in plan"""
    n = nrm(b); return np.stack([-n[..., 1], n[..., 0]], -1)


def off(b, d): b = np.asarray(b, float); return _fp(b) + np.asarray(d, float)[..., None] * nrm(b)
def Q(b, d, y): p = off(b, d); return np.stack([p[..., 0], np.broadcast_to(np.asarray(y, float), p[..., 0].shape), p[..., 1]], -1)


_B = np.arange(0, 360, .1); _F = _fp(_B)


def bd(x, z):
    """the bearing and the metres past the fence of a plan point"""
    p = np.array([x, z], float); i = int(np.argmin(((p - _F) ** 2).sum(1))); lo, hi = _B[i] - .2, _B[i] + .2
    for _ in range(40):
        a, c = lo + (hi - lo) / 3, hi - (hi - lo) / 3
        if ((p - _fp(a)) ** 2).sum() < ((p - _fp(c)) ** 2).sum(): hi = c
        else: lo = a
    b = (lo + hi) / 2; return b % 360, float((p - _fp(b)) @ nrm(b))


def arc(b0, b1, step=1.0): return np.linspace(b0, b1, max(1, int(round(abs(b1 - b0) / step))) + 1)


def ring_len(b0, b1, d):
    p = off(np.linspace(b0, b1, max(2, int(abs(b1 - b0) / .1) + 2)), d); return float(np.linalg.norm(np.diff(p, axis=0), axis=1).sum())


def along(b0, b1, d, every, ends=True):
    """bearings about every so many metres along the ring d"""
    B = np.linspace(b0, b1, 400); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(off(B, d), axis=0), axis=1))]; n = max(1, int(round(s[-1] / every)))
    t = np.linspace(0, s[-1], n + 1); return np.interp(t if ends else t[:-1] + t[1] / 2, s, B)


def ring_at(b0, d, s):
    """the bearing s metres along the ring d from b0"""
    B = b0 + np.linspace(0, 1.4 * abs(s) / 60 * 57.3 + .5, 400) * (1 if s >= 0 else -1); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(off(B, d), axis=0), axis=1))]; return float(np.interp(abs(s), L, B))


def area(P): P = np.asarray(P, float); q = np.roll(P, -1, 0); return float((P[:, 0] * q[:, 1] - q[:, 0] * P[:, 1]).sum() / 2)


def earclip(P):
    """triangles of a plan polygon (n, 2)"""
    P = [tuple(map(float, p[:2])) for p in P]; P = P if area(P) > 0 else P[::-1]; out = []; guard = 0
    def ins(p, a, b, c):
        d1 = (p[0] - b[0]) * (a[1] - b[1]) - (a[0] - b[0]) * (p[1] - b[1]); d2 = (p[0] - c[0]) * (b[1] - c[1]) - (b[0] - c[0]) * (p[1] - c[1]); d3 = (p[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (p[1] - a[1])
        return not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0))
    while len(P) > 3 and guard < 9999:
        guard += 1; n = len(P)
        for i in range(n):
            a, b, c = P[i - 1], P[i], P[(i + 1) % n]
            if (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]) <= 1e-9 or any(ins(p, a, b, c) for p in P if p not in (a, b, c)): continue
            out.append([a, b, c]); P.pop(i); break
        else: out.append(P[:3]); P.pop(1)
    return np.array(out + [P])


def _uv(T, mat):
    """metres over the texture's size: walls run along the wall and up it, flats x and z"""
    tu, tv = TILE.get(mat, (1, 1)); n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); L = np.linalg.norm(n, axis=1); L[L == 0] = 1; n = n / L[:, None]; flat = np.abs(n[:, 1]) > .7
    h = np.hypot(n[:, 0], n[:, 2]); h[h < 1e-6] = 1; tx, tz = n[:, 2] / h, -n[:, 0] / h
    w = np.stack([(T[..., 0] * tx[:, None] + T[..., 2] * tz[:, None]) / tu, -T[..., 1] / tv], -1); f = np.stack([T[..., 0] / tu, T[..., 2] / tv], -1); return np.where(flat[:, None, None], f, w)


class Part:
    """one node of the model: faces by paint, handed to the kit by done()"""
    def __init__(s, k, node): s.k, s.node, s.n = k, node, 0

    def add(s, mat, T, uv=None):
        T = np.asarray(T, float).reshape(-1, 3, 3)
        if len(T): s.k.add(mat, T, _uv(T, mat) if uv is None else uv, node=s.node); s.n += len(T)

    def face(s, P, mat, uv=None):
        """a flat convex face; uv one pair a corner, v up"""
        P = np.asarray(P, float); i = np.array([(0, j, j + 1) for j in range(1, len(P) - 1)])
        s.add(mat, P[i], None if uv is None else (np.asarray(uv, float) * [1, -1] + [0, 1])[i])

    def quads(s, A, B, mat, u=None, v=None):
        """a band between two lines of points A and B (n, 3); u metres along, v metres across, else the usual rule"""
        A, B = np.asarray(A, float), np.asarray(B, float); T = np.concatenate([np.stack([A[:-1], A[1:], B[1:]], 1), np.stack([A[:-1], B[1:], B[:-1]], 1)]); uv = None
        if u is not None:
            tu, tv = TILE.get(mat, (1, 1)); a = np.stack([u / tu, np.full(len(u), 0.)], -1); w = np.linalg.norm(B - A, axis=1) if v is None else np.full(len(u), v); b = np.stack([u / tu, -w / tv], -1)
            uv = np.concatenate([np.stack([a[:-1], a[1:], b[1:]], 1), np.stack([a[:-1], b[1:], b[:-1]], 1)])
        s.add(mat, T, uv)

    def ring(s, bs, a, b, mat):
        """a band round the ground from (d, y) a to (d, y) b; each may be a function of the bearing"""
        fa, fb = (np.array([(q(x) if callable(q) else q) for x in bs], float) for q in (a, b)); A, B = Q(bs, fa[:, 0], fa[:, 1]), Q(bs, fb[:, 0], fb[:, 1])
        u = np.r_[0, np.cumsum(np.linalg.norm(np.diff((A + B) / 2, axis=0), axis=1))]; s.quads(A, B, mat, u)

    def sec(s, b, S, mat):
        """a cut end at bearing b: the polygon S of (d, y)"""
        for t in earclip(S): s.face(Q(np.full(3, b), t[:, 0], t[:, 1]), mat)

    def wall(s, P, y0, y1, mat, closed=False):
        """an upright wall along the plan line P (n, 2); y one value or one a point"""
        P = np.asarray(P, float); P = np.r_[P, P[:1]] if closed else P; n = len(P); y0, y1 = (np.broadcast_to(np.r_[y, y[:1]] if closed and np.ndim(y) else y, (n,)) for y in (y0, y1)); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
        A, B = np.c_[P[:, 0], y0, P[:, 1]], np.c_[P[:, 0], y1, P[:, 1]]; s.quads(A, B, mat, u)

    def flat(s, P, y, mat):
        """a flat polygon at height y (a number, or a function of x and z)"""
        T = earclip(P); Y = y(T[..., 0], T[..., 1]) if callable(y) else np.full(T.shape[:2], float(y)); s.add(mat, np.stack([T[..., 0], Y, T[..., 1]], -1))

    def slab(s, P, y0, y1, side, top=None, bot=None): s.wall(P, y0, y1, side, closed=True); s.flat(P, y1, top or side); s.flat(P, y0, bot or side)

    def bar(s, a, b, w, mat, h=None): s.add(mat, beam(a, b, w, h))
    def rod(s, a, b, r, mat, r2=None, n=8): s.add(mat, tube(a, b, r, r2, n))
    def box(s, c, ax, ay, az, mat): s.add(mat, box(c, ax, ay, az))

    def rail(s, P, h, mat="steel_galv", every=1.8, bars=.13, w=.05):
        """a steel balustrade along the 3D line P (n, 3): posts, a top and a bottom rail, upright flats between"""
        P = np.asarray(P, float); up = np.array([0, h, 0]); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; at = lambda t: np.stack([np.interp(t, L, P[:, c]) for c in range(3)], -1)
        for a, b in zip(P[:-1], P[1:]):
            s.bar(a + up, b + up, w, mat)
            if bars: s.bar(a + [0, .1, 0], b + [0, .1, 0], w * .8, mat)
        for q in at(np.linspace(0, L[-1], max(1, int(round(L[-1] / every))) + 1)): s.bar(q, q + up, w, mat)
        if bars:
            t = np.arange(bars / 2, L[-1], bars); a = at(t); d = at(np.minimum(t + .02, L[-1])) - at(np.maximum(t - .02, 0)); d[:, 1] = 0; d /= np.linalg.norm(d, axis=1, keepdims=True); e = d * .011; lo, hi = a + [0, .1, 0], a + up
            s.add(mat, np.concatenate([np.stack([lo - e, lo + e, hi + e], 1), np.stack([lo - e, hi + e, hi - e], 1)]))


    def pipe_rail(s, P, h=1.1, every=1.75, mat="steel_galv"):
        """the terraces' pipe rail (January 2026, 11 and 12): round posts with a ball on each, a top pipe, wire mesh in a frame from .13 m to .3 m under the top"""
        P = np.asarray(P, float); up = np.array([0, 1., 0])
        for i, (a, b) in enumerate(zip(P[:-1], P[1:])):
            n = max(1, int(round(np.linalg.norm(b - a) / every))); t = np.linspace(0, 1, n + 1)[:, None]; q = a + (b - a) * t; s.rod(a + up * h, b + up * h, .034, mat, n=6)
            for v in q[: None if i == len(P) - 2 else -1]: s.rod(v, v + up * h, .03, mat, n=6); s.rod(v + up * (h - .03), v + up * (h + .012), .036, mat, .046, 6); s.rod(v + up * (h + .012), v + up * (h + .055), .046, mat, .018, 6)
            for v, w in zip(q[:-1], q[1:]):
                e = (w - v) / np.linalg.norm(w - v) * .05; lo, hi = up * .13, up * (h - .27); v, w = v + e, w - e
                for f in (lo, hi): s.bar(v + f, w + f, .03, mat)
                L = np.linalg.norm(w - v); s.face([v + lo, w + lo, w + hi, v + hi], "mk_mesh", [(0, 0), (L / .3, 0), (L / .3, (h - .4) / .3), (0, (h - .4) / .3)])


LEAN = .075          # the aerial shows a thing h metres up this much of h too far east
def A(P, y=0.0): P = np.asarray(P, float).copy(); P[..., 0] -= LEAN * y; return P
def lerp(a, b, t): return np.asarray(a, float) + (np.asarray(b, float) - np.asarray(a, float)) * t
def at3(p, y): return np.array([p[0], y, p[1]], float)
def line3(P, y): P = np.asarray(P, float); return np.c_[P[:, 0], np.broadcast_to(np.asarray(y, float), (len(P),)), P[:, 1]]
def resample(P, every):
    P = np.asarray(P, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; t = np.linspace(0, L[-1], max(1, int(round(L[-1] / every))) + 1); return np.stack([np.interp(t, L, P[:, i]) for i in range(P.shape[1])], -1)
def curve(P, n=4):
    """a smooth line through every point (Catmull-Rom), n steps a span"""
    P = np.asarray(P, float); X = np.r_[[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]]; t = np.arange(n)[:, None] / n
    return np.r_[np.concatenate([.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(X, X[1:], X[2:], X[3:])]), P[-1:]]
def normals(P):
    """unit plan normals at each point of a line, to the right of its run seen from above (x east, z south): left of it is the other side"""
    d = np.gradient(np.asarray(P, float), axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); return np.stack([-d[:, 1], d[:, 0]], -1)


# ---------------------------------------------------------------- the ground outside the stands
# It is not level with the field: 2 m over it in the north and the south-west, near level in the east (cameras of five January 2026
# photos solved on the towers and the stands; the steps counted from the drive up to the back walk). Bearing, metres over the field.
GROUND = [(0, 2.1), (25, 1.8), (41, 1.45), (57, 1.0), (75, .5), (95, .15), (115, .1), (127, .25), (140, .55), (155, .9), (162, 1.0), (175, 1.25), (195, 1.6), (222, 2.05), (240, 2.05), (253, 1.45), (262, 1.15), (285, 1.25), (298, 1.45), (312, 1.8), (335, 2.1), (360, 2.1)]
BASE = [""]
_ga = np.arange(-60, 421); _gt = np.interp(_ga % 360, *np.array(GROUND).T); _gk = np.exp(-.5 * (np.arange(-14, 15) / 4.5) ** 2); _gt = np.convolve(_gt, _gk / _gk.sum(), "same"); GFAR = 1.3
def G(x, z):
    """height of the ground outside at a plan point; far away it settles to one figure"""
    x, z = np.asarray(x, float), np.asarray(z, float); a = np.degrees(np.arctan2(x - C[0], -z - C[1])) % 360; r = np.hypot(x - C[0], z + C[1]); w = np.clip((r - 180) / 220, 0, 1); return np.interp(a, _ga, _gt) * (1 - w) + GFAR * w
def bd2(x, z): return np.vectorize(lambda a, b: bd(a, b)[1])(np.asarray(x, float), np.asarray(z, float))
def Gb(b, d=22.0): p = off(b, d); return float(G(p[0], p[1]))


# ---------------------------------------------------------------- heights and rows
KERB, FENCE = .42, 1.2                                # the kerb under the pickets, the pickets' tops
LOW = dict(d0=.9, d1=7.3, y0=.0, y1=1.4, n=8, back=9.3)          # the low front terrace; it stood a metre too high
TIER = dict(d0=11.3, d1=19.1, y0=2.06, y1=5.1, n=10)             # the mixed seats: one tier from the south-east round to the Bradman, another in the north (heights off January 2026, north end)
NORTH, SOUTH = (302.0, 386.9), (162.3, 258.65)
BR = dict(b0=263.05, b1=297.0, d0=1.4, d1=14.2, y0=.0, y1=4.8, n=16, face=15.5)
BRX = 262.1, 297.9                                       # its roof and the building behind reach further than its rows
RACE = [272.85, 287.35]; RACE_W, RACE_T, RACE_ROWS = .85, .2, 12     # the two players' races through the Bradman's rows: half width, wall, rows cut
SHELTER = [(263.3, 272.14, .9, 3.9), (278.05, 282.3, .9, 3.7), (288.06, 296.8, .9, 3.9)]     # the benches' roofs: bearings, metres past the fence
AISLE = 1.2
# Aisles: (bearing, width, first row, row it stops at). The lower terrace's are measured on the aerial of February 2026; the upper tier's
# on two photos that show both tiers (January 2026, the north end; the media centre from the air): each stands opposite one below. The
# upper ones no photo shows (166, 188, 221 to 259, 302, 313, 354 to 383) stand opposite the lower ones too.
def aw(a): return tuple(a) + (AISLE, 0, 99)[len(a) - 1:] if isinstance(a, tuple) else (a, AISLE, 0, 99)
LOW_AISLES = [aw(a) for a in (134.6, 144.05, 153.0, 161.7, 166.45, 174.6, 179.3, 187.8, 196.2, 204.45, 212.9, 221.3, 230.0, 238.9, 248.3, (258.1, 1.7), 262.35, (302.72, 1.3), 312.55, 321.9, 330.5, 338.7, 346.45, 354.15, 361.8, 368.3, 374.7, 382.6, 390.9, 399.45, 408.05, 416.8)]
UP_AISLES = [aw(a) for a in (166.45, 174.65, 179.3, 187.8, 196.15, 204.5, 212.9, 221.3, 230.0, 238.9, 248.3, 258.2, 302.55, 312.55, (319.2, AISLE, 4), (321.4, AISLE, 0, 9), (330.2, AISLE, 0, 9), (338.55, AISLE, 0, 9), 346.35, 354.15, 361.8, 368.3, 374.7, 382.6)]
BAND = 320.12, 321.02                                         # the raked concrete between the north tier's two parts; the part beside the Bradman has a row less and a wall behind it


def rows(t):
    """[(d at the riser, y of the tread), ...] with the back of the last tread"""
    run, rise = (t["d1"] - t["d0"]) / t["n"], (t["y1"] - t["y0"]) / t["n"]; return [(t["d0"] + k * run, t["y0"] + (k + 1) * rise) for k in range(t["n"])], run, rise


def tier(m, b0, b1, t, aisles=(), first=0, skip=()):
    """stepped rows round the ground, a half step in every row of an aisle; skip: bearing ranges (a, b, rows from the front left out)"""
    R, run, rise = rows(t); cuts = sorted({b0, b1} | {x for s in skip for x in s[:2] if b0 < x < b1})
    for a, b in zip(cuts, cuts[1:]):
        lo = max([s[2] for s in skip if s[0] <= (a + b) / 2 <= s[1]] + [first]); bs = arc(a, b)
        for k in range(lo, t["n"]):
            d, y = R[k]; m.ring(bs, (d, y - rise if k > lo or lo == 0 else 0.0), (d, y), "riser"); m.ring(bs, (d, y), (d + run, y), "tread")
    for c, wide, k0, k1 in aisles:
        if not b0 < c < b1: continue
        w = wide / 2 / ring_len(c - .5, c + .5, (t["d0"] + t["d1"]) / 2)
        for k in range(max([s[2] for s in skip if s[0] <= c <= s[1]] + [first, k0]) + (first == 0), min(t["n"], k1)):
            d, y = R[k]; e, h = d - run * .45, y - rise / 2; q = lambda b, d, y: Q(b, d, y)
            m.face([q(c - w, e, h), q(c + w, e, h), q(c + w, d, h), q(c - w, d, h)], "tread"); m.face([q(c - w, e, y - rise), q(c + w, e, y - rise), q(c + w, e, h), q(c - w, e, h)], "riser")
            for s in (-w, w): m.face([q(c + s, e, y - rise), q(c + s, d, y - rise), q(c + s, d, h), q(c + s, e, h)], "riser")


def cut_end(m, b, t, mat, floor=0.0, back=None):
    """a tier's end wall: its stepped outline down to the floor"""
    R, run, rise = rows(t); S = [(t["d0"], floor)]
    for d, y in R: S += [(d, y), (d + run, y)]
    S += ([] if back is None else [back]) + [(S[-1][0] if back is None else back[0], floor)]; m.sec(b, S, mat)


# ---------------------------------------------------------------- the paints this pass adds
def font(px, name="arialbd.ttf"): return ImageFont.truetype("C:/Windows/Fonts/" + name, px)
def png(im): b = io.BytesIO(); im.save(b, "PNG", optimize=True); return b.getvalue()


def burst(d, x, y, r):
    """the Corroboree Group Oval's emblem: spokes from a gold middle, dots of white, red and blue at their ends (its signs, January 2026)"""
    n = 20
    for i in range(n):
        a = 2 * math.pi * i / n + .16; long = r if i % 2 == 0 else r * .72; c, s = math.cos(a), math.sin(a); col = (244, 244, 240)
        d.line([(x + c * r * .3, y + s * r * .3), (x + c * long * .9, y + s * long * .9)], fill=col, width=max(2, int(r * .035)))
        q = r * (.1 if i % 4 == 0 else .055); dot = (150, 50, 44) if i % 8 == 0 else (92, 128, 160) if i % 8 == 4 else col; X, Y = x + c * long * .92, y + s * long * .92
        d.ellipse([X - q, Y - q, X + q, Y + q], fill=dot, outline=col, width=max(1, int(r * .025)))
    d.ellipse([x - r * .27, y - r * .27, x + r * .27, y + r * .27], fill=(226, 158, 62), outline=(244, 244, 240), width=max(2, int(r * .05)))


SIGN = {}          # name: (u0, v0, u1, v1) in the one sheet of signs, v up
def signs():
    """every sign of the ground on one 1024 sheet, letter for letter as the photos show them"""
    S = Image.new("RGB", (1024, 1024), (20, 21, 24)); d = ImageDraw.Draw(S); black, white = (20, 21, 24), (240, 240, 236)
    def put(name, x, y, w, h, bg): d.rectangle([x, y, x + w - 1, y + h - 1], fill=bg); SIGN[name] = ((x + 1.5) / 1024, 1 - (y + h - 1.5) / 1024, (x + w - 1.5) / 1024, 1 - (y + 1.5) / 1024)
    put("band", 0, 0, 1024, 218, black); burst(d, 122, 109, 96); d.text((246, 46), "Corroboree Group Oval", font=font(68), fill=white); d.text((716, 140), "M  A  N  U  K  A", font=font(32), fill=white)
    put("banner", 0, 226, 300, 700, black); burst(d, 150, 555, 96)
    for i, t in enumerate(("Corroboree", "Group Oval")): f = font(46); w = d.textlength(t, font=f); d.text((150 - w / 2, 732 + i * 58), t, font=f, fill=white)
    f = font(25); t = "M  A  N  U  K  A"; d.text((150 - d.textlength(t, font=f) / 2, 862), t, font=f, fill=white)
    for i, t in enumerate("GHIJKL"): put(t, 320 + i * 116, 226, 108, 108, white); f = font(94); w = d.textlength(t, font=f); d.text((374 + i * 116 - w / 2, 226), t, font=f, fill=(176, 34, 38))
    for i in (1, 2, 3): put("hill%d" % i, 320 + (i - 1) * 226, 344, 220, 96, (228, 228, 222)); d.text((352 + (i - 1) * 226, 378), "Hill Stand %d" % i, font=font(19), fill=(70, 72, 74))
    put("bradman", 320, 450, 700, 60, (226, 226, 220)); f = font(34); t = "SIR DONALD BRADMAN STAND"; d.text((670 - d.textlength(t, font=f) / 2, 460), t, font=f, fill=(74, 78, 80))
    # the hand-worked scoreboard's own lettering
    gold, blk = (124, 106, 78), (30, 32, 35); cond = lambda px: font(px, "impact.ttf")
    def word(name, t, x, y, w, h, bg, fg, f):
        put(name, x, y, w, h, bg); L = f.getbbox(t); g = Image.new("L", (L[2] - L[0], L[3] - L[1]), 0); ImageDraw.Draw(g).text((-L[0], -L[1]), t, font=f, fill=255); g = g.resize((w - 8, h - 8), Image.LANCZOS); S.paste(fg, (x + 4, y + 4), g)
    put("fb_name", 0, 932, 980, 40, (234, 234, 228)); f = font(80, "arialbd.ttf"); t = "JACK   FINGLETON   SCOREBOARD"; L = f.getbbox(t); g = Image.new("L", (L[2] - L[0], L[3] - L[1]), 0); ImageDraw.Draw(g).text((-L[0], -L[1]), t, font=f, fill=255); S.paste(gold, (180, 940), g.resize((594, 24), Image.LANCZOS)); word("fb_out", "BATSMEN OUT", 320, 580, 250, 60, blk, white, cond(90)); word("fb_bat", "BATTING", 580, 580, 146, 60, blk, white, cond(90)); word("fb_bowl", "BOWLERS", 736, 580, 156, 60, blk, white, cond(90)); word("fb_blr", "BLR", 902, 580, 66, 60, blk, white, cond(90))
    put("fb_how", 320, 650, 62, 64, blk); f = font(27, "impact.ttf"); d.text((325, 648), "HOW", font=f, fill=(170, 170, 168)); d.text((325, 679), "OUT", font=f, fill=white); word("fb_w", "W", 392, 650, 76, 60, white, (190, 40, 40), font(80, "arial.ttf")); word("fb_ex", "EXTRAS", 480, 650, 184, 42, blk, white, font(60)); word("fb_for", "OUT FOR", 676, 650, 168, 40, blk, white, font(60))
    put("flag", 690, 720, 120, 180, (226, 92, 30)); d.polygon([(716, 772), (790, 772), (776, 840), (730, 840)], fill=(58, 60, 64))          # orange with a charcoal patch
    put("A", 820, 720, 108, 108, (228, 230, 228)); f = font(86); d.text((874 - d.textlength("A", font=f) / 2, 724), "A", font=f, fill=(44, 47, 48))
    put("fb_no", 984, 580, 38, 440, (196, 36, 44)); f = font(32)
    for i in range(12): t = str(i + 1); d.text((1003 - d.textlength(t, font=f) / 2, 580 + i * 36.6), t, font=f, fill=white)
    return png(S)


def paints(k):
    clad = Image.new("RGB", (384, 96), (29, 28, 30)); d = ImageDraw.Draw(clad)          # dark pressed-metal boards 0.3 m deep with staggered joints
    r = np.random.default_rng(3); a = np.asarray(clad).astype(float)
    for i in range(4): a[i * 24:(i + 1) * 24] *= 1 + .05 * (i % 2); a[i * 24:i * 24 + 2] *= .55; a[i * 24 + 2:i * 24 + 4] *= 1.22;
    a *= 1 + r.normal(0, .025, a.shape[:2])[..., None]; k.paint("mk_clad", rough=.6, metal=.15, tex=png(Image.fromarray(a.clip(0, 255).astype("u1"))))
    br = np.full((86, 240, 3), (150, 140, 128), float)          # red-brown bricks, 240 x 86 mm
    for i in range(8):
        for j in range(-1, 9): x = j * 30 + (15 if i % 2 else 0); y = i * 86 // 8; br[y + 1:(i + 1) * 86 // 8, max(0, x + 1):max(0, x + 29)] = np.array((124, 66, 50)) * r.uniform(.82, 1.14)
    k.paint("mk_brick", rough=.9, tex=png(Image.fromarray(br.clip(0, 255).astype("u1")))); k.paint("mk_tan", rough=.9, tex=png(Image.fromarray((br * [1.4, 1.86, 1.5]).clip(0, 172).astype("u1"))))          # and tan ones (January 2026_06)
    rib = np.full((8, 210, 3), (84, 87, 84), float); u = np.arange(210) % 30; rib *= np.select([u == 0, u == 1, u == 2, u == 3], [.62, 1.24, 1.3, .7], 1.0 + .02 * np.sin(u / 30 * 6.283))[None, :, None]; k.paint("mk_rib", rough=.7, tex=png(Image.fromarray(rib.clip(0, 255).astype("u1")).resize((256, 64), Image.LANCZOS)))          # dark sheet walls: flat pans, a thin rib every 236 mm (January 2026_12)
    a = np.full((128, 128), 92.) + r.normal(0, 7, (128, 128)); a = (a + np.roll(a, 1, 0) + np.roll(a, 1, 1)) / 3; k.paint("mk_asphalt", rough=.95, tex=png(Image.fromarray(np.stack([a, a * .985, a * .96], -1).clip(0, 255).astype("u1"))))
    bl = np.full((96, 128, 3), (62, 62, 60), float)          # weathered grey blocks, 400 x 200 mm
    for i in range(4):
        for j in range(-1, 3): x = j * 64 + (32 if i % 2 else 0); bl[i * 24 + 1:(i + 1) * 24, max(0, x + 1):max(0, x + 63)] = np.array((112, 111, 106)) * r.uniform(.8, 1.12)
    bl *= 1 + r.normal(0, .06, (96, 128))[..., None]; k.paint("mk_block", rough=.95, tex=png(Image.fromarray(bl.clip(0, 255).astype("u1"))))
    w = np.full((8, 96, 3), (116, 142, 114), float); w *= (.86 + .2 * (.5 + .5 * np.sin(np.arange(96) / 96 * 2 * np.pi * 8)))[None, :, None]; k.paint("mk_wave", rough=.7, tex=png(Image.fromarray(w.clip(0, 255).astype("u1")).resize((128, 64), Image.LANCZOS)))          # (the engine cannot shrink a picture 8 px high) the scoreboard's green corrugated base
    def specks(n, base, var, dots, tone=0.0, soft=3):          # a ground of soft patches with stones or blades on it
        q = r.normal(0, 1, (n, n, 1)); w = sum(np.asarray(Image.fromarray(r.normal(0, 1, (c, c))).resize((n, n), Image.BICUBIC))[..., None] for c in (5, 11, 27)) / 1.7; im = Image.fromarray((np.array(base) * (1 + var * w + .05 * q)).clip(0, 255).astype("u1")); d = ImageDraw.Draw(im)
        for col, count, a, b in dots:
            for _ in range(count): x, y, t = r.uniform(0, n), r.uniform(0, n), r.uniform(0, 6.283); f = r.uniform(.75, 1.2); P = [(x + math.cos(t + e) * (a if i % 2 else b) * r.uniform(.7, 1.2), y + math.sin(t + e) * (a if i % 2 else b) * r.uniform(.7, 1.2)) for i, e in enumerate(np.arange(4) * 1.571)]; d.polygon(P, fill=tuple(int(min(255, v * f)) for v in col))
        return png(im)
    def soft(n, m, f):          # soft noise that joins up at its edges, f pixels wide
        q = np.fft.fft2(r.normal(0, 1, (n, m))); a, b = np.fft.fftfreq(n)[:, None], np.fft.fftfreq(m)[None]; q = np.real(np.fft.ifft2(q * np.exp(-2 * (math.pi * f) ** 2 * (a * a + b * b) / 4))); return q / q.std()
    y, x = np.mgrid[:512, :512].astype(float); x, y = x + 2.2 * soft(512, 512, 14) + 1.0 * soft(512, 512, 4), y + 1.8 * soft(512, 512, 14) + .8 * soft(512, 512, 4); row = np.floor(y / 64).astype(int); u = x / 128 + .5 * (row % 2) + .07 * (row % 3); col = np.floor(u).astype(int); e = np.minimum(np.minimum(u - col, 1 - u + col) * 128, np.minimum(y / 64 - row, 1 - y / 64 + row) * 64)          # split-faced blocks, 450 x 200 mm, tan to grey, with dark open joints (January 2026, 12)
    tone = np.array([(138, 126, 108), (126, 116, 102), (115, 107, 95), (143, 130, 110), (121, 113, 102), (106, 99, 89)])[r.integers(6, size=(8, 4))]; face = tone[row % 8, col % 4] * (1 + .06 * r.normal(0, 1, (8, 4)))[row % 8, col % 4][..., None]; h = .9 * soft(512, 512, 16) + .7 * soft(512, 512, 7) + .35 * soft(512, 512, 3) + 2.6 * np.clip(e / 9, 0, 1); lit = np.roll(h, 2, 0) - np.roll(h, -2, 0) + .5 * (np.roll(h, 2, 1) - np.roll(h, -2, 1))
    face = face * (1 - .13 * lit)[..., None] * (1 + .05 * soft(512, 512, 40))[..., None]; g = np.clip((e - 1.2) / 2.2, 0, 1)[..., None]; k.paint("mk_stone", rough=.97, tex=png(Image.fromarray((face * g + np.array((40, 36, 31)) * (1 - g)).clip(0, 255).astype("u1"))))
    y, x = np.mgrid[:96, :96] / 96. * 6; w = np.minimum(np.abs((x + y) % 2 - 1), np.abs((x - y) % 2 - 1)); w = np.where((np.abs((x + y) % 2 - 1) > .74) | (np.abs((x - y) % 2 - 1) > .74), 225, 0); q = np.full((96, 96, 4), 150, "u1"); q[..., 3] = w; k.paint("mk_mesh", rough=.5, metal=.3, tex=png(Image.fromarray(q)), alpha=1.0)
    k.paint("mk_kerb", (158, 149, 128), rough=.95); q = np.array((182, 169, 145)) * (1 + .035 * soft(256, 256, 30) + .03 * soft(256, 256, 6) + .04 * r.normal(0, 1, (256, 256)))[..., None]; k.paint("mk_path", rough=.95, tex=png(Image.fromarray(q.clip(0, 255).astype("u1"))))
    y, x = np.mgrid[:384, :384]; row = y // 24; u = x / 96 + .5 * (row % 2); col = np.floor(u).astype(int); e = np.minimum(np.minimum(u - col, 1 - u + col) * 96, np.minimum(y % 24, 23 - y % 24) + .5); q = (.86 + .2 * r.random((16, 4)))[row, col % 4] * (1 + .11 * soft(384, 384, 60) + .08 * soft(384, 384, 14) + .06 * soft(384, 384, 3)); q = np.where(e < 1.6, q * 1.22 + .1, q); k.paint("mk_blockh", rough=.97, tex=png(Image.fromarray((np.array((90, 91, 90)) * q[..., None]).clip(0, 255).astype("u1"))))
    k.paint("mk_stones", rough=.98, tex=specks(256, (150, 132, 118), .06, [((186, 166, 152), 1500, 2.4, 3.6), ((128, 110, 98), 900, 2.0, 3.2), ((204, 190, 178), 500, 2.0, 3.0)]))
    k.paint("mk_dirt", rough=.98, tex=specks(512, (160, 127, 100), .09, [((140, 106, 80), 3600, .9, 1.7), ((186, 158, 132), 3600, .8, 1.6), ((128, 118, 82), 300, .5, 3.5)]))
    k.paint("mk_dry", rough=.98, tex=specks(512, (130, 118, 90), .16, [((112, 110, 72), 5600, .5, 3.0), ((156, 142, 108), 4600, .5, 3.0), ((92, 96, 60), 2600, .5, 3.0), ((146, 122, 96), 700, 1.4, 2.4)]))
    k.paint("mk_bare", rough=.98, tex=specks(512, (150, 130, 106), .13, [((128, 108, 86), 2600, .7, 1.8), ((174, 156, 132), 2600, .7, 1.6), ((112, 112, 70), 900, .5, 3.2), ((150, 140, 104), 700, .5, 3.2)]))
    q = np.asarray(leaf_tex().crop((516, 516, 764, 1020)).convert("RGB").resize((256, 512), Image.LANCZOS)) / 255.; q = 255 * ((q ** 2.2 * HEDGE_C * .85) ** (1 / 2.2)); k.paint("mk_hedge", rough=.98, tex=png(Image.fromarray(q.clip(0, 255).astype("u1")))); k.paint("mk_lamp", (40, 42, 46), rough=.25); k.paint("mk_paneglass", (38, 58, 50), rough=.1, alpha=.36); k.paint("mk_slat", (176, 184, 192), rough=.5, metal=.1); k.paint("mk_desk", (126, 134, 130), rough=.6)
    k.paint("mk_door", (142, 162, 132), rough=.6); k.paint("mk_board", (58, 60, 64), rough=.85); k.paint("mk_shed", (140, 164, 146), rough=.7); k.paint("mk_white", (234, 234, 228), rough=.7)
    k.paint("mk_panel", (182, 178, 168), rough=.8)
    k.paint("mk_mulch", (112, 90, 70), rough=.98)
    k.paint("mk_bronze", (74, 58, 44), rough=.5, metal=.5)
    k.paint("mk_batten", (78, 60, 47), rough=.55, metal=.2)
    k.paint("mk_glass", (122, 150, 142), rough=.08, alpha=.34)
    k.paint("mk_green", (58, 74, 62), rough=.6)
    k.paint("mk_olive", (92, 104, 76), rough=.6)
    k.paint("mk_frost", (186, 202, 212), rough=.35, alpha=.8)
    k.paint("mk_lining", (198, 197, 188), rough=.7)
    k.paint("mk_shelter", (104, 132, 172), rough=.5)
    k.paint("mk_beige", (212, 202, 178), rough=.85)
    k.paint("mk_sign", tex=signs(), rough=.6)
    # tones read off the air photographs beside the white fence and the grass (February 2026 first): bare sandy concrete, slate-grey low roofs
    for name, c in dict(concourse=(146, 138, 121), tread=(140, 134, 121), riser=(128, 123, 113), conc=(150, 145, 133), path=(150, 143, 127), plinth=(152, 147, 135), tier_wall=(146, 141, 130), roof_grey=(103, 104, 101)).items(): retone(k, name, c)
    n = 768; w = np.clip(.5 + .2 * soft(n, n, 60), 0, 1)[..., None]; q = np.array((86, 126, 51)) * (1 - w) + np.array((98, 127, 56)) * w; q = q * (1 + .02 * soft(n, n, 34) + .035 * soft(n, n, 9) + .05 * soft(n, n, 3) + .05 * r.normal(0, 1, (n, n)))[..., None]; k.paint("mk_bank", rough=.97, tex=png(Image.fromarray(q.clip(0, 255).astype("u1"))))          # mown grass, a little darker than the field
    n = 512; q = np.array((141, 110, 85)) * (1 + .025 * soft(n, n, 40) + .03 * soft(n, n, 9) + .06 * soft(n, n, 2) + .05 * r.normal(0, 1, (n, n)))[..., None]; k.paint("mk_gravel", rough=.97, tex=png(Image.fromarray(q.clip(0, 255).astype("u1"))))          # the bare tan terrace


def retone(k, name, c):
    """the base file's own texture of a paint, its mean brought to c (sRGB), its grain kept"""
    m = next(m for m in k.j["materials"] if m["name"] == name); im = k.j["images"][k.j["textures"][m["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]; f = lambda v: np.where(v <= .04045, v / 12.92, ((v + .055) / 1.055) ** 2.4)
    A = f(np.asarray(Image.open(io.BytesIO(k.raw(im["bufferView"]))).convert("RGB")) / 255.); B = A * (f(np.array(c) / 255.) / A.mean((0, 1))); B = np.where(B <= .0031308, B * 12.92, 1.055 * np.maximum(B, 1e-9) ** (1 / 2.4) - .055) * 255
    b = io.BytesIO(); Image.fromarray(B.clip(0, 255).round().astype("u1")).save(b, "PNG", optimize=True); im.pop("bufferView"); im.update(_blob="tone_" + name, mimeType="image/png"); k.blobs["tone_" + name] = b.getvalue()


def sign(m, a, b, y0, y1, name, a1=None, b1=None):
    """a sign's face from plan point a to b (left to right as it is read), y0 to y1; a1, b1 its top corners where the cloth is cut narrower"""
    u0, v0, u1, v1 = SIGN[name]; c = 0.0
    if a1 is None: a1, b1 = a, b
    else: c = (u1 - u0) / 2 * (1 - np.linalg.norm(np.subtract(b1, a1)) / np.linalg.norm(np.subtract(b, a)))
    m.face([at3(a, y0), at3(b, y0), at3(b1, y1), at3(a1, y1)], "mk_sign", uv=[(u0, v0), (u1, v0), (u1 - c, v1), (u0 + c, v1)])


# ---------------------------------------------------------------- the picket fence and the low terrace
def pickets(m, b, c, y0, y1):
    """flat boards 115 mm wide with cut top corners, at plan points c facing the fence's normal at bearings b"""
    t = tan(b); q = lambda u, y: np.c_[c[:, 0] + t[:, 0] * u, np.broadcast_to(y, (len(b),)), c[:, 1] + t[:, 1] * u]; y1 = np.asarray(y1, float); R = [q(-.057, y0), q(.057, y0), q(.057, y1 - .04), q(.03, y1), q(-.03, y1), q(-.057, y1 - .04)]
    m.add("steel_white", np.concatenate([np.stack([R[0], R[i], R[i + 1]], 1) for i in range(1, 5)]))


def fence(k):
    """White pickets on a concrete kerb all the way round (the photo from behind the southern fence), posts every 2.4 m."""
    m = Part(k, "boundary_fence"); B = arc(0, 360, 1.2)
    m.ring(B, (-.02, -.05), (-.02, KERB), "kerb"); m.ring(B, (-.02, KERB), (.3, KERB), "kerb"); m.ring(B, (.3, KERB), (.3, -.05), "kerb")
    P = along(0, 360, .12, .15)[:-1]; pickets(m, P, off(P, .1), KERB + .05, FENCE)
    for y in (KERB + .14, FENCE - .2): m.ring(B, (.13, y), (.13, y + .08), "steel_white"); m.ring(B, (.13, y + .08), (.18, y + .08), "steel_white")
    for b in along(0, 360, .16, 2.4)[:-1]: p = off(b, .17); t = tan(b); n = nrm(b); m.box([p[0], (KERB + FENCE - .06) / 2, p[1]], at3(t * .045, 0), [0, (FENCE - .06 - KERB) / 2, 0], at3(n * .04, 0), "steel_white")


LOWS = [(133.7, 263.05), (302.0, 417.5)]
# the paved ground behind the stands: (from, to, inner edge, outer edge) in metres past the fence; the town's own ground takes over from there
APRON = [(301.6, 332.0, 16.8, 24.0), (332.0, 341.0, 16.8, 34.0), (341.0, 376.5, 16.8, 24.0), (376.5, 386.9, 16.8, 26.0), (386.9, 417.5, 12.6, 38.5), (62.3, 69.6, 12.95, 38.5), (69.6, 157.4, 22.6, 35.0), (157.4, 162.3, 22.0, 33.0), (162.3, 165.0, 19.8, 26.0), (165.0, 203.0, 19.8, 36.0), (203.0, 220.0, 19.8, 24.0), (220.0, 226.0, 19.8, 33.0), (226.0, 254.0, 19.8, 24.0), (253.3, 259.9, 19.8, 38.5), (259.4, 301.6, 26.0, 46.0)]
_LAND = []
def land(x, z, base=None):
    """height of the ground a thing outside the stands sits on: the town's own land where that lies over the stands' (its mesh, looked up on a 1 m grid)"""
    if not _LAND:
        b = open(os.path.join(BASE[0], "manuka_backdrop_part1.glb"), "rb").read(); h = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + h]); me = next(m for m in j["meshes"] if m["name"].startswith("town_ground"))["primitives"][0]
        def acc(i, t, n): a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; return np.frombuffer(b, t, a["count"] * n, 28 + h + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, n)
        V = acc(me["attributes"]["POSITION"], "<f4", 3).astype(float); I = acc(me["indices"], "<u4" if j["accessors"][me["indices"]]["componentType"] == 5125 else "<u2", 1).reshape(-1, 3); T = V[I]; T = T[(np.abs(T[:, :, [0, 2]]).max(2) < 262).any(1)]; T[..., 1] += G(T[..., 0], T[..., 2])
        from embreex import rtcore_scene as rs; from embreex.mesh_construction import TriangleMesh
        sc = rs.EmbreeScene(); TriangleMesh(sc, T.astype("f4")); g = np.arange(-260, 261.); X, Z = np.meshgrid(g, g); o = np.stack([X.ravel(), np.full(X.size, 99.), Z.ravel()], 1).astype("f4"); q = sc.run(o, np.tile(np.array([0, -1, 0], "f4"), (len(o), 1)), output=1); _LAND.append(np.where(q["primID"] >= 0, 99 - q["tfar"], -99.).reshape(X.shape))
    L = _LAND[0]; x, z = np.asarray(x, float), np.asarray(z, float); a, c = np.clip(x + 260, 0, 519.99), np.clip(z + 260, 0, 519.99); i, k = a.astype(int), c.astype(int); f, e = a - i, c - k; h = (L[k, i] * (1 - f) + L[k, i + 1] * f) * (1 - e) + (L[k + 1, i] * (1 - f) + L[k + 1, i + 1] * f) * e; return np.maximum(G(x, z), np.where(h > -20, h + .06, -99))


# The drives, kerbs and beds round the stands, traced off the February 2026 aerial (x, z); the January 2026 photos 11 and 14 show the
# south-east one from the ground. ROAD is the outer line of all the asphalt, once round from the north-west; it runs in under the stands.
ROAD = [(-62, -91.5), (-57, -96), (-45, -102.5), (-30, -106), (-10, -108), (5, -108.5), (15.5, -107), (16.5, -98), (33, -94), (47, -88.5), (57.5, -84.5), (62, -82), (70, -76.5), (76, -71.5), (80, -73.5), (82, -78.5), (90, -82), (95, -80.5), (96.5, -76.5), (100, -75), (104, -69), (108.5, -61), (114, -41.5), (112.5, -37.5), (116.5, -30), (114.5, -22), (111, -17), (110.3, -7.5), (110, 7), (118.5, 7.5), (119, 15), (118, 23), (118, 28.3), (125.5, 27), (125.5, 30), (124, 36.5), (140, 41), (152, 45), (151, 48.5), (125, 43), (118, 41.5), (113, 40.5), (109, 39.5), (106, 43), (103, 50), (100, 56), (97.5, 60),
        (97, 62.5), (94.5, 65.5), (98.5, 69.5), (97, 72), (93, 77), (88, 83), (83, 88.5), (80, 92), (76, 95.5), (71, 99), (66, 102), (57.5, 107), (53, 107.6), (47.9, 109), (43.4, 111), (39.2, 113.2), (34, 116.2), (31, 118.5), (31, 124), (18.5, 124.5), (0, 128), (-14, 127), (-14, 121), (-28.5, 116), (-37, 112.5), (-45, 108.8), (-52, 105), (-60, 100.5), (-64, 98.5), (-68, 95.5), (-73, 91), (-77, 86.5), (-80, 83), (-83.5, 80), (-86.5, 79.5), (-90.5, 78.5), (-92.5, 74), (-96, 70), (-96, 66), (-94.5, 57), (-93, 54), (-91.5, 50), (-92, 45), (-97, 44), (-107, 42), (-107.5, 26), (-108.5, 20), (-107.5, 15), (-109, 12), (-110, 2), (-108, -3), (-107.5, -14), (-105, -20), (-103, -33), (-97, -38.5), (-92, -42), (-90, -45), (-88, -50), (-89, -58), (-86, -64), (-78, -64), (-71, -66), (-69.5, -70), (-66, -74.8), (-63.5, -77), (-61, -80.5), (-60, -85), (-60.3, -88)]
KERBS = [[(-86.5, 79.5), (-83.5, 80), (-80, 83), (-77, 86.5), (-73, 91), (-68, 95.5), (-64, 98.5), (-60, 100.5), (-52, 105), (-45, 108.8), (-37, 112.5), (-28.5, 116)], [(98.5, 69.5), (97, 72), (93, 77), (88, 83), (83, 88.5), (80, 92), (76, 95.5), (71, 99), (66, 102), (57.5, 107)], [(125.5, 27), (118, 28.3), (115, 30.5), (113.7, 34), (113, 38.5)], [(113, 40.5), (109, 39.5), (106, 43), (103, 50), (100, 56), (97.5, 60)], [(97, 62.5), (94.5, 65.5), (98.5, 69.5)], [(57.5, 107), (53, 107.6), (47.9, 109), (43.4, 111), (39.2, 113.2), (34, 116.2), (31, 118.5)], [(-65.5, -93.5), (-62, -91.5), (-60.3, -88), (-60, -85), (-61, -80.5), (-63.5, -77), (-66, -74.8)]]
def smooth(P):
    """a traced line as one curve, its corners of more than 45 degrees kept"""
    P = np.array(P, float); d = np.diff(P, axis=0); a = np.abs((np.diff(np.degrees(np.arctan2(d[:, 1], d[:, 0]))) + 180) % 360 - 180); c = np.r_[0, np.nonzero(a > 45)[0] + 1, len(P) - 1]
    return np.concatenate([curve(P[i:j + 1], 6)[: None if j == c[-1] else -1] for i, j in zip(c, c[1:])])
SMOOTH = [smooth(K_) for K_ in KERBS]
def follow(S):
    """a ground's edge moved from the traced corners onto the curve wherever a strip runs along it"""
    for K_, M in zip(KERBS, SMOOTH):
        l = LineString(K_)
        if S.boundary.buffer(.05).intersection(l).length > .6 * l.length: S = S.symmetric_difference(unary_union(list(polygonize(unary_union([l, LineString(M)]))))).buffer(0)
    return S
STONES = [[(-68, 95.5), (-64, 98.5), (-60, 100.5), (-52, 105), (-45, 108.8), (-46, 111), (-52, 110.5), (-58, 111.5), (-63, 108.5), (-70, 103), (-75, 99), (-72.5, 94.5)]]
DRIVE = [(-107, 20.6), (-108.2, 21), (-109.4, 19.3), (-110.1, 18.3), (-112.95, 17.56), (-117.5, 17.4), (-119.2, 20.4), (-124.5, 20.4), (-127, 21.5), (-129.5, 24), (-131, 10), (-129.5, 12), (-127, 13), (-122, 13.4), (-118.5, 13), (-115, 11), (-107, 9)]
DIRT = [[(-117.5, 17.4), (-112.95, 17.56), (-110.1, 18.3), (-109.4, 19.3), (-108.2, 21), (-107.4, 24), (-107.7, 27.5), (-117.3, 27.3)], [(-114.5, -8.8), (-107, -8.8), (-107.6, .5), (-114.5, -.5)], [(-130.2, 7), (-125, 6), (-121.5, 13.4), (-127, 13), (-129.5, 11.5)], [(98.5, 69.5), (100, 71), (107, 74.5), (103, 80), (98.5, 84), (95.5, 88), (92, 92), (88, 95.5), (80, 92), (83, 88.5), (88, 83), (93, 77), (97, 72)], [(16.5, -98), (16, -107), (18, -112), (30, -112), (44, -108), (52, -103), (50, -90), (47, -88.5), (33, -94)], [(-90.5, 78.5), (-86.5, 79.5), (-83.5, 80), (-80, 83), (-84, 85), (-89, 84)], [(-34, 121), (-38, 128), (-28, 132), (-14, 133), (-2, 132), (-2, 128), (-14, 127)]]
BARE = [[(57.5, 107), (53, 107.6), (47.9, 109), (43.4, 111), (39.2, 113.2), (34, 116.2), (31, 118.5), (31, 126), (38, 129), (50, 128), (62, 123), (76, 113), (86, 104), (92, 97), (88, 95.5), (80, 92), (76, 95.5), (71, 99), (66, 102)]]
VERGE = [(150, 58), (138, 72), (128, 80.5), (118, 90.5), (108, 100.5), (100, 109.5), (90, 122), (80, 130.5), (69, 136), (56, 138.5), (38, 138.8), (20, 139), (0, 138.8), (-15, 137.3), (-30, 134.3), (-43, 130.3), (-55, 125), (-66, 119), (-78, 111.5), (-88, 103.5), (-98, 92.5), (-106, 81.5), (-113, 71.5), (-120, 58), (-124, 45), (-126.5, 30), (-127.5, 15), (-127, 0), (-125, -20)]          # the grass as far as Manuka Circle's kerb, clockwise from the east
LAWN = [(46, -96), (52, -103), (57, -103), (66, -100), (73, -93.5), (84, -86), (86, -80.5), (83, -76), (81, -71), (76, -71), (62, -81.5), (52, -86), (47, -88)]          # the caretaker's garden behind the north stand's east end
PATHS = [([(-101, 82), (-95, 89), (-88, 96), (-76, 104), (-62, 113.5), (-50, 119.5), (-40, 122.5), (-30, 124.8), (-14, 128), (0, 129.5)], 2.0), ([(76, 125), (88, 113), (98, 103), (107, 94), (115, 88), (123, 84), (128, 78), (131, 71), (137, 66)], 1.8)]


def ground(p, up=0.0): p = np.asarray(p, float); return np.c_[p[:, 0], G(p[:, 0], p[:, 1]) + up, p[:, 1]]
def drape(m, S, mat, up=0.0, cell=4.0):
    """a flat region (shapely) laid on the land, cut into cells so that it follows it"""
    x0, z0, x1, z1 = S.bounds
    for i in range(int(x0 // cell), int(x1 // cell) + 1):
        col = S.intersection(sbox(i * cell, z0 - 1, (i + 1) * cell, z1 + 1))
        if col.is_empty: continue
        for k in range(int(col.bounds[1] // cell), int(col.bounds[3] // cell) + 1):
            q = col.intersection(sbox(i * cell, k * cell, (i + 1) * cell, (k + 1) * cell))
            for g in getattr(q, "geoms", [q]):
                if g.geom_type != "Polygon" or g.area < .004: continue
                for h in ([g] if not g.interiors else [p for a, b in ((-99, g.interiors[0].centroid.x), (g.interiors[0].centroid.x, 999)) for w in [g.intersection(sbox(a, -999, b, 999))] for p in getattr(w, "geoms", [w]) if p.geom_type == "Polygon"]): m.flat(np.array(h.exterior.coords)[:-1], lambda x, z: land(x, z) + up, mat)


def outside(k):
    m = Part(k, "outside_ground"); sect = lambda a, b, d0, d1: Polygon(np.r_[off(arc(a, b, 1.2), d0), off(arc(a, b, 1.2), d1)[::-1]]).buffer(0)
    under = Polygon(off(np.arange(0, 360, 1.), 12.0)).buffer(0); in_ = unary_union([sect(a, b, d0 - .3, 75) for a, b, d0, _ in APRON]); beds = [(303.0, 385.0, 23.6), (198.5, 224.5, 23.4), (376.5, 388.0, 33.0)]; bed = unary_union([sect(a, b, 19.0, d1 + .1) for a, b, d1 in beds]); road = follow(Polygon(ROAD).buffer(0).union(Polygon(DRIVE).buffer(0))); agg = sect(266.6, 297.0, 33.4, 36.4).union(Polygon([tuple(off(266.7, 32.4)), tuple(off(266.7, 36.4)), (-104.57, 8.96), (-104.19, 10.23), (-103.85, 11.8), (-103.68, 13.35), (-103.59, 15.0), (-103.5, 17.5), (-103.45, 18.05), (-94.2, 18.05), (-94.2, 14.6), (-100.6, 14.6)]))          # the stones between the Bradman and the drive, the drive's edge as on January 2026_10
    agg = agg.buffer(0)
    kerb = unary_union([LineString(K_).buffer(.28, cap_style=2, join_style=2) for K_ in SMOOTH]); paths = unary_union([LineString(P).buffer(w / 2, cap_style=2) for P, w in PATHS]); stones, dirt = follow(unary_union([Polygon(P).buffer(0) for P in STONES])), follow(unary_union([Polygon(P).buffer(0) for P in DIRT])); bare = follow(unary_union([Polygon(P).buffer(0) for P in BARE])).difference(unary_union([dirt, road, kerb]))
    pad = Polygon([(97, 62.5), (94.5, 65.5), (98.5, 69.5), (102, 66)]); asphalt = road.intersection(in_).union(Polygon(DRIVE).buffer(0)).difference(unary_union([bed, kerb, pad, agg])); drape(m, asphalt, "mk_asphalt", -.02); drape(m, pad.difference(kerb), "conc", -.02); drape(m, agg, "mk_stones", -.02); drape(m, bare.difference(paths), "mk_bare", -.01)
    drape(m, stones.difference(unary_union([kerb, road])), "mk_stones", .0); drape(m, dirt.difference(unary_union([kerb, road.intersection(in_), stones])).difference(sect(0, 32, -20, 16.7)), "mk_dirt", .0)
    drape(m, paths.difference(unary_union([road, dirt])), "mk_asphalt", .0); verge = Polygon(VERGE + [(-100, -20), (0, 0), (100, 30), (150, 45)]).buffer(0).intersection(in_.union(Polygon(off(np.arange(0, 360, 2.), 400)).difference(Polygon(off(np.arange(0, 360, 1.), 74))))); drape(m, verge.difference(unary_union([road, kerb, stones, dirt, paths, bed, pad, agg, bare])), "mk_dry", -.01, 5.0)
    drape(m, Polygon(LAWN).difference(unary_union([road.intersection(in_), dirt, sect(0, 32, -20, 16.7)])), "mk_dry", -.01)
    for a, b in (((61.8, -84.2), (71.8, -77.4)), ((73.6, -76.6), (77.6, -73.6))): y = float(land(*a)); hedgerow(m, [a, b], 2.3, y + 1.7, y - .1)          # its clipped hedge along the path
    for K_ in SMOOTH:          # a strip of concrete half a metre wide, nearly flush (January 2026_06, 07 and 14)
        P = resample(np.array(K_, float), 1.0); n = normals(P); a, b = P + n * .26, P - n * .26; y = land(P[:, 0], P[:, 1]) + .035
        m.quads(line3(a, y), line3(b, y), "mk_kerb")
        for e in (a, b): m.quads(line3(e, y - .3), line3(e, y), "mk_kerb")
    hedgerow(m, [(-59.9, -71.8), (-64.6, -65.9), (-69.2, -59.6)], 1.0, 3.2)          # the low growth under the row of cypresses behind the north pale stand
    hedgerow(m, off(arc(265.4, 269.5), 34.15), .9, 1.62, 1.1)
    # the planted beds behind the two mixed-seat stands
    for a, b, d1 in beds: bs = arc(a, b); m.quads(ground(off(bs, 19.0), .02), ground(off(bs, d1), .02), "mk_mulch"); m.quads(ground(off(bs, d1), .16), ground(off(bs, d1 + .2), .16), "mk_kerb"); m.quads(ground(off(bs, d1 + .2), -.05), ground(off(bs, d1 + .2), .16), "mk_kerb"); m.quads(ground(off(bs, d1), 0), ground(off(bs, d1), .16), "mk_kerb")




# ---------------------------------------------------------------- the trees round the ground, leaf by leaf
# Every tree within 235 m of the middle: near_trees.json holds its place, height, crown radius, kind and colour (places, widths, kinds
# and colours off the February 2026 aerial; heights off the photos where one shows the tree against a tower or the media centre, else
# as the town had them). They go into a fourth part of the backdrop; the trees further out stay in backdrop_trees.bin.
_LT = []
def leaf_tex():
    if not _LT: _LT.append(draw_leaves())
    return _LT[0]
def draw_leaves(n=1024, big=2):
    """one sheet of drawn leaves: two broad-leaf sprays, one needle spray, a solid mat of leaves, bark"""
    r = np.random.default_rng(11); c = n * big // 2; S = np.zeros((n * big, n * big, 4), float)
    def leaf(d, x, y, a, L, w, v, hue):
        ca, sa = math.cos(a), math.sin(a); P = [(-1, 0), (-.45, -.8), (.25, -.75), (1, 0), (.25, .75), (-.45, .8)]; q = [(x + ca * p * L - sa * s * w, y + sa * p * L + ca * s * w) for p, s in P]
        col = np.array((150, 158, 104)) * v * np.array((1 + .16 * hue, 1, 1 - .2 * hue)); d.polygon(q, fill=tuple(int(t) for t in col.clip(0, 255)) + (255,))
    def spray(kind):
        im = Image.new("RGBA", (c, c), (0, 0, 0, 0)); d = ImageDraw.Draw(im); R = c * .47
        if kind < 2:          # twigs of leaves in a loose clump with gaps in it
            tw = [(c / 2 + R * .8 * math.sqrt(u) * math.cos(t), c / 2 + R * .8 * math.sqrt(u) * math.sin(t)) for u, t in zip(r.uniform(0, 1, 120), r.uniform(0, 6.283, 120))]; tw.sort(key=lambda p: -p[1] + r.normal(0, c * .1))
            for i, (x, y) in enumerate(tw):
                a0 = math.atan2(y - c / 2, x - c / 2) + r.normal(0, .8); shade = .42 + .5 * i / len(tw)
                for j in range(17): s = r.normal(0, R * .075); t = r.uniform(0, R * .3); leaf(d, x + math.cos(a0) * t - math.sin(a0) * s, y + math.sin(a0) * t + math.cos(a0) * s, a0 + r.normal(0, .9), c * r.uniform(.015, .024), c * r.uniform(.008, .012), shade * r.uniform(.7, 1.3), r.normal(0, .6))
        else:          # flat sprigs of needles rising from the foot
            for i in range(150):
                x, y = c / 2 + r.normal(0, R * .34), c * r.uniform(.16, 1.0); a0 = -math.pi / 2 + (x - c / 2) / R * .9 + r.normal(0, .25); L = R * r.uniform(.2, .36); shade = (.4 + .5 * i / 150) * r.uniform(.8, 1.2)
                for t in np.linspace(0, 1, 15):
                    for s in (-1, 1): leaf(d, x + math.cos(a0) * L * t, y + math.sin(a0) * L * t, a0 + s * (.75 - .3 * t), c * .03 * (1.15 - .6 * t), c * .0042, shade * r.uniform(.8, 1.2), r.normal(-.2, .4))
        return np.asarray(im).astype(float)
    S[:c, :c], S[:c, c:], S[c:, :c] = spray(0), spray(1), spray(2)
    im = Image.new("RGBA", (c, c), (44, 48, 32, 255)); d = ImageDraw.Draw(im)
    for i in range(5200): leaf(d, r.uniform(0, c), r.uniform(0, c), r.uniform(0, 6.283), c * r.uniform(.014, .024), c * r.uniform(.007, .012), (.3 + .62 * i / 5200) * r.uniform(.75, 1.25), r.normal(0, .6))
    m = np.asarray(im).astype(float).copy(); g = r.normal(0, 1, (c // 8, c // 2)); g = np.asarray(Image.fromarray(g).resize((c // 2, c), Image.BICUBIC)) + .5 * r.normal(0, 1, (c, c // 2)); m[:, c // 2:, :3] = (np.array((84, 76, 66)) * (1 + .16 * g[..., None])).clip(20, 230); S[c:, c:] = m
    a = S[..., 3:] / 255; k = S[..., :3] * a; w = a.copy(); s = S.shape[0]          # colour bled into the gaps, so no edge pales
    sm = np.zeros((s, s, 3)); sw = np.zeros((s, s, 1))
    for f in (4, 16, 64):
        q = lambda v: np.stack([np.asarray(Image.fromarray(v[..., i]).resize((s // f, s // f), Image.BOX).resize((s, s), Image.BILINEAR)) for i in range(v.shape[2])], -1); K2, W2 = q(k), q(w); u = (sw < .02) & (W2 > .02); sm = np.where(u, K2 / np.maximum(W2, 1e-6), sm); sw = np.where(u, 1., sw)
    rgb = np.where(a > .02, S[..., :3], np.where(sw > 0, sm, (110, 116, 78))); out = np.concatenate([rgb, S[..., 3:]], -1).clip(0, 255).astype("u1"); return Image.fromarray(out).resize((n, n), Image.LANCZOS)


CELL = {"a": (0, 0, .5, .5), "b": (.5, 0, 1, .5), "n": (0, .5, .5, 1), "mat": (.502, .502, .748, .998), "bark": (.752, .502, .998, .998)}
_g = (1 + 5 ** .5) / 2; ICO = np.array([(-1, _g, 0), (1, _g, 0), (-1, -_g, 0), (1, -_g, 0), (0, -1, _g), (0, 1, _g), (0, -1, -_g), (0, 1, -_g), (_g, 0, -1), (_g, 0, 1), (-_g, 0, -1), (-_g, 0, 1)]) / math.sqrt(1 + _g * _g)
ICOF = np.array([0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]).reshape(-1, 3)
def unit(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


class Leaves:
    """triangles of leaves and bark, a texture place, a tint (linear) and a crown normal at every corner"""
    def __init__(s): s.P, s.U, s.C, s.N = [], [], [], []
    def put(s, P, U, C_, N): s.P.append(np.asarray(P, "f4").reshape(-1, 3)); s.U.append(np.asarray(U, "f4").reshape(-1, 2)); s.C.append(np.asarray(C_, "f4").reshape(-1, 3)); s.N.append(np.asarray(N, "f4").reshape(-1, 3))
    def cards(s, c, n, up, w, h, cell, tint, crown, rng, both=False, flip=True):
        """square cards: middles c, facing n, tops towards up, w wide and h high; lit as the crown's skin there (crown: a normal each)"""
        c, n, up, crown, tint = (np.broadcast_to(np.asarray(a, float), (len(c), 3)) for a in (c, n, up, crown, tint)); n = unit(n); rt = unit(np.cross(up, n)); u = np.cross(n, rt); w, h = (np.broadcast_to(a, (len(c),))[:, None] / 2 for a in (w, h))
        Q_ = np.stack([c - rt * w - u * h, c + rt * w - u * h, c + rt * w + u * h, c - rt * w + u * h], 1); cells = np.array([CELL[t] for t in cell]) if not isinstance(cell, str) else np.tile(CELL[cell], (len(c), 1)); f = rng.random(len(c)) < .5 if flip else np.zeros(len(c), bool); u0, u1 = np.where(f, cells[:, 2], cells[:, 0]), np.where(f, cells[:, 0], cells[:, 2])
        UV = np.stack([np.stack([u0, cells[:, 3]], -1), np.stack([u1, cells[:, 3]], -1), np.stack([u1, cells[:, 1]], -1), np.stack([u0, cells[:, 1]], -1)], 1); N = unit(crown[:, None] * .8 + n[:, None] * .45 + unit(Q_ - c[:, None]) * .22 + np.array([0, .9, 0]))
        for t in ((0, 1, 2), (0, 2, 3)): s.put(Q_[:, t], UV[:, t], np.repeat(tint[:, None], 3, 1), N[:, t])
        if both:
            for t in ((0, 2, 1), (0, 3, 2)): s.put(Q_[:, t], UV[:, t], np.repeat(tint[:, None], 3, 1) * .9, N[:, t])
    def matuv(s, T, rng, d=46.):
        """each triangle (n, 3, 3) laid flat on a place of its own in the solid leaf mat, d texels a metre"""
        a, b = T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]; L = np.linalg.norm(a, axis=1); x = (a * b).sum(1) / np.maximum(L, 1e-6); y = np.linalg.norm(np.cross(a, b), axis=1) / np.maximum(L, 1e-6); w = rng.uniform(0, 6.283, len(T)); ca, sa = np.cos(w), np.sin(w); P = np.stack([np.stack([ca * u - sa * v, sa * u + ca * v], -1) for u, v in ((L * 0, L * 0), (L, L * 0), (x, y))], 1) * d / 1024; P -= P.min(1, keepdims=True); x0, y0, x1, y1 = CELL["mat"]; ext = P.max(1); f = np.minimum(1, .98 * np.array([x1 - x0, y1 - y0]) / np.maximum(ext, 1e-6)).min(1); P *= f[:, None, None]; ext *= f[:, None]
        return P + [x0, y0] + (rng.random((len(T), 2)) * (np.array([x1 - x0, y1 - y0]) - ext))[:, None]
    def pad(s, c, ax, tint, rng, k=.4):
        """the same for a flat bough: two six-sided cones base to base"""
        w = np.arange(6) * 1.0472 + rng.uniform(0, 1); D = np.r_[np.stack([np.cos(w), np.zeros(6), np.sin(w)], -1), [[0, 1, 0], [0, -1, 0]]]; V = c + D * ax * k * rng.uniform(.88, 1.1, (8, 1)); i = np.arange(6); F_ = np.r_[np.stack([np.full(6, 6), (i + 1) % 6, i], -1), np.stack([np.full(6, 7), i, (i + 1) % 6], -1)];
        s.put(V[F_], s.matuv(V[F_], rng), np.broadcast_to(tint, (12, 3, 3)), unit(D[F_] + D[F_].mean(1, keepdims=True)))
    def lump(s, c, ax, tint, rng, k=.72):
        """a dark ball of leaves under the cards, axes ax (3)"""
        V = c + ICO * ax * k * rng.uniform(.86, 1.12, (12, 1));
        s.put(V[ICOF], s.matuv(V[ICOF], rng), np.broadcast_to(tint, (20, 3, 3)), ICO[ICOF])
    def inner(s, L, tint, rng, n=16):
        """a tree seen from close by has dark sprays inside its crown in place of a solid heart"""
        for l in L: d = unit(rng.normal(0, 1, (n, 3))); s.cards(l[:3] + d * l[3:] * rng.uniform(.1, .62, (n, 1)), rng.normal(0, 1, (n, 3)), rng.normal(0, 1, (n, 3)), np.full(n, l[3] * .75), np.full(n, l[3] * .75), [("a", "b")[v] for v in rng.integers(2, size=n)], tint * 1.2, d, rng)
    def limb(s, a, b, r0, r1, n=6, tint=(1., 1., 1.)):
        a, b = np.asarray(a, float), np.asarray(b, float); d = unit(b - a); e = unit(np.cross(d, [.3, .1, 1.])); f = np.cross(d, e); w = 2 * np.pi * np.arange(n + 1) / n; q = np.cos(w)[:, None] * e + np.sin(w)[:, None] * f; A0, B0 = a + q * r0, b + q * r1; x0, y0, x1, y1 = CELL["bark"]; u = x0 + (x1 - x0) * np.arange(n + 1) / n; v = min(1, np.linalg.norm(b - a) / 6)
        i = np.arange(n); U0, U1 = np.stack([u, np.full(n + 1, y0)], -1), np.stack([u, np.full(n + 1, y0 + (y1 - y0) * v)], -1); tt = np.broadcast_to(np.asarray(tint, float), (n, 3, 3))
        s.put(np.stack([A0[i], A0[i + 1], B0[i + 1]], 1), np.stack([U0[i], U0[i + 1], U1[i + 1]], 1), tt, np.stack([q[i], q[i + 1], q[i + 1]], 1)); s.put(np.stack([A0[i], B0[i + 1], B0[i]], 1), np.stack([U0[i], U1[i + 1], U1[i]], 1), tt, np.stack([q[i], q[i + 1], q[i]], 1))

    def crown(s, L, mid, half, tint, rng, cover, size, cell=("a", "b"), up=None, floor=0.0):
        """leaf cards over lobes L (n, 6: middle, axes) of a crown about mid; cover = cards a square metre of a card's own size"""
        for i, l in enumerate(L):
            c, ax = l[:3], l[3:]; rad = float(np.cbrt(ax.prod())); w = size * rad; n = max(6, int(round(cover * 4 * math.pi * rad * rad / (w * w)))); k = np.arange(n) + rng.uniform(0, 1); y = 1 - 2 * (k + .5) / n; q = np.sqrt(np.maximum(0, 1 - y * y)); a = k * 2.39996 + rng.uniform(0, 6); d = np.stack([np.cos(a) * q, y, np.sin(a) * q], -1); p = c + d * ax * rng.uniform(.74, 1.02, (n, 1))
            hid = np.zeros(n, bool)
            for j, o in enumerate(L):
                if j != i: hid |= (((p - o[:3]) / o[3:]) ** 2).sum(1) < .62
            keep = ~hid & (p[:, 1] > floor); p, d = p[keep], d[keep]; n = len(p)
            if not n: continue
            out = unit((p - mid) / half); cr = unit(out * .62 + d * .55 + [0, .12, 0]); lit = (.5 + .5 * np.clip((np.linalg.norm((p - mid) / half, axis=1) - .45) / .5, 0, 1)) * (.8 + .22 * np.clip((p[:, 1] - mid[1]) / half[1], -1, 1)) * rng.uniform(.72, 1.28, n); f = unit(d * [1, .6, 1] + rng.normal(0, .5, (n, 3))); u = np.cross(f, rng.normal(0, 1, (n, 3))) if up is None else np.tile(np.asarray(up, float), (n, 1)) + d * [.8, 0, .8]
            s.cards(p, f, u, w * rng.uniform(.85, 1.2, n), w * rng.uniform(.85, 1.2, n), [cell[int(v)] for v in rng.integers(len(cell), size=n)], tint * lit[:, None] * (1 + rng.normal(0, .05, (n, 3))), cr, rng, flip=True)

    def tree(s, x, y, z, h, r, kind, tint, rng, fine=1.0, low=False, base=None):
        """kind: b broad crown, c cedar in tiers, d dark conifer, y cypress column, g a gum's open crown, u a bush to the ground"""
        tint = np.asarray(tint, float); g = np.array([x, y, z]); dark = tint * .34
        if kind == "y":
            n = max(3, int(h / max(r * 1.5, 1.6))); ys = np.linspace(.12, .86, n) * h; w = np.interp(ys / h, [0, .12, .4, .7, .9, 1], [.7, .9, 1, .92, .62, .3]) * r; L = np.array([[x + rng.normal(0, .05 * r), y + a, z + rng.normal(0, .05 * r), b, h / n * .85, b] for a, b in zip(ys, w)])
            for l in L: s.lump(l[:3], l[3:] * [1, 1.15, 1], dark, rng, .7)
            for l in L:
                m = max(20, int(40 * fine)); a = rng.uniform(0, 6.283, m) + np.arange(m) * 2.4; d = np.stack([np.cos(a), np.zeros(m), np.sin(a)], -1); p = l[:3] + d * l[3] * .82 + np.c_[np.zeros(m), rng.uniform(-1, .8, m) * l[4], np.zeros(m)]; q = rng.uniform(.7, 1.25, m); s.cards(p, d + rng.normal(0, .3, (m, 3)) + [0, .12, 0], np.array([0, 1., 0]) - d * .1, np.full(m, l[3] * .95), np.full(m, l[3] * 1.2), [("b", "n", "a")[v] for v in rng.integers(3, size=m)], tint * q[:, None] * (.75 + .3 * (p[:, 1:2] - y) / h), unit(d + [0, .2, 0]), rng)
            s.limb(g - [0, .8, 0], g + [0, h * .2, 0], .14 * r + .05, .1 * r, 5); return
        if kind == "u":
            L = [np.r_[g + [0, h * .5, 0], r * .8, h * .5, r * .8]] + [np.r_[g + [math.cos(a) * r * .5, h * rng.uniform(.3, .62), math.sin(a) * r * .5], [r * .5, h * .36, r * .5]] for a in np.arange(5) * 1.257 + rng.uniform(0, 1)]; L = np.array(L)
            for l in L: s.lump(l[:3], l[3:], dark, rng, .74)
            s.crown(L, g + [0, h * .5, 0], np.array([r, h * .55, r]), tint, rng, 1.5 * fine, .8, floor=y); return
        if kind == "c":
            hb = max(1.6, h * .12); N = int(np.clip((h - hb) / 2.1, 4, 9)); L = []
            for i in range(N):
                t = (i + .5) / N; yy = hb + (h - hb) * t * .96; R = r * (1 - t) ** .72 * (1.0 if i else .86) + .35; m = max(3, int(round(6 - 3 * t))); a0 = rng.uniform(0, 6.283)
                for j in range(m): a = a0 + 6.283 * j / m + rng.normal(0, .22); q = R * rng.uniform(.5, .66); L.append([x + math.cos(a) * q, y + yy + rng.normal(0, .3), z + math.sin(a) * q, R * .5, max(.6, (h - hb) / N * .6), R * .5])
            L.append([x, y + h * .93, z, .5 + r * .05, h * .075, .5 + r * .05]); L = np.array(L); mid = g + [0, h * .42, 0]; half = np.array([r, h * .55, r])
            for l in L: s.pad(l[:3], l[3:], dark, rng)
            s.crown(L, mid, half, tint, rng, 1.75 * fine, 1.0, ("n", "b", "n"), up=None); s.limb(g - [0, .8, 0], g + [0, h * .9, 0], .035 * h * .6 + .1, .06, 6); return
        if kind == "d":
            L = []
            for t, m in ((.09, 7), (.25, 6), (.41, 6), (.57, 5), (.72, 4), (.85, 3)):
                R = r * (1 - t ** 2.4) ** .75; e = min(.5 * r, .62 * R + .3); a0 = rng.uniform(0, 6.283)
                for j_ in range(m): a = a0 + 6.283 * j_ / m + rng.normal(0, .14); q = max(0, R - e) * rng.uniform(.9, 1.08); L.append([x + math.cos(a) * q, y + h * t + rng.normal(0, .3), z + math.sin(a) * q, e, h * .115, e])
            L.append([x, y + h * .94, z, .22 * r + .3, h * .07, .22 * r + .3]); L = np.array(L); mid = g + [0, h * .42, 0]; half = np.array([r, h * .58, r])
            if fine <= 1:
                for l in L: s.lump(l[:3], l[3:], dark, rng, .62)
            else: s.inner(L, dark, rng, 26)
            s.crown(L, mid, half, tint, rng, 1.35 * min(fine, 1.15), .85 * min(1, fine ** -.5), ("n", "b", "n"), up=(0, -1, 0), floor=y + .3); s.limb(g - [0, .8, 0], g + [0, h * .8, 0], .03 * h, .06, 6); return
        hb = {"b": max(1.8, h * .12) if low else max(2.6, h * .2), "g": h * .3}[kind]; hb = min(hb, h * .5) if base is None else base; half = np.array([r, (h - hb) / 2, r]); mid = g + [0, (h + hb) / 2, 0]; N = int(np.clip(6 + r * 1.05, 6, 17)); L = [np.r_[mid - [0, half[1] * .05, 0], half * .58]]
        for i in range(N):
            v = .95 - 1.55 * (i + .3) / N; q = math.sqrt(max(0, 1 - v * v)); a = i * 2.39996 + rng.uniform(-.25, .25); e = rng.uniform(.34, .47) * (1.12 - .2 * max(v, 0)); d = np.array([math.cos(a) * q, v, math.sin(a) * q]); L.append(np.r_[mid + d * half * (1 - e) * rng.uniform(.94, 1.1), np.array([r, .5 * r + .5 * half[1], r]) * e])
        L = np.array(L)
        for l in L:
            if kind != "g" and fine <= 1: s.lump(l[:3], l[3:], dark, rng, .44)
        if kind != "g" and fine <= 1: s.inner(L, dark, rng, 8)          # sprays between the heart and the skin, so no hard edge shows from under the tree
        if fine > 1: s.inner(L, dark, rng)
        s.crown(L, mid, half, tint, rng, (1.1 if kind == "g" else 1.45) * min(fine, 1), .8 * min(1, fine ** -.5)); t0 = .024 * h + .02 * r; fk = g + [rng.normal(0, .2), hb + half[1] * .25, rng.normal(0, .2)]; s.limb(g - [0, .8, 0], fk, t0, t0 * .7, 7)
        for l in L[np.argsort(L[:, 1])[:6]]: s.limb(fk - [0, half[1] * .3, 0], l[:3], t0 * .5, t0 * .16, 5)


LEAVES = Leaves()          # the hedges' and bushes' leaves, gathered as the stands are built
def leafy(out):
    """near_trees.json's trees, and the hedges' and bushes' leaves the stands' parts asked for, as the backdrop's fourth part"""
    N = json.load(open(os.path.join(HERE, "near_trees.json"))); S = {}
    for i, (x, z, h, r, kind, *tint) in enumerate(N):          # nine numbers: the ninth is how high the crown starts
        a = int(((math.degrees(math.atan2(x - 5, -(z - 5))) + 360) % 360) // 45); d = math.hypot(x - 4.7, z - 5); close = any(math.hypot(x - a_, z - b_) < c_ for a_, b_, c_ in ((-118.7, 17.3, 20), (51.3, 120.4, 14), (91, 94.1, 17))); S.setdefault(a, Leaves()).tree(x, float(land(x, z)) - .1, z, h, r, kind, np.array(tint[:3]), np.random.default_rng(1000 + i), 2.2 if close else 1.0 if d < 150 else .72 if d < 190 else .55, d > 128, tint[3] if len(tint) > 3 else None)
    if LEAVES.P: S["hedges"] = LEAVES
    write_leaves(S, os.path.join(out, "manuka_backdrop_part4.glb"))


def write_leaves(S, path):
    im = leaf_tex(); b = io.BytesIO(); im.save(b, "PNG", optimize=True); buf = bytearray(); views, acc, meshes, nodes = [], [], [], []; tot = 0
    def view(raw, tgt=None): buf.extend(b"\0" * (-len(buf) % 4)); views.append(dict(buffer=0, byteOffset=len(buf), byteLength=len(raw), **({"target": tgt} if tgt else {}))); buf.extend(raw); return len(views) - 1
    for name, L in S.items():
        P, U, C_, N = (np.concatenate(a) for a in (L.P, L.U, L.C, L.N)); C4 = np.c_[C_.clip(0, 1), np.ones(len(C_))].astype("<f4"); at = {}; W = np.ascontiguousarray(np.c_[P, unit(N), U, C4].astype("<f4")); _, first, inv = np.unique(W.view(np.dtype((np.void, W.shape[1] * 4))).ravel(), return_index=True, return_inverse=True); o = np.argsort(first); back = np.empty(len(o), int); back[o] = np.arange(len(o)); I = back[inv.ravel()]; P, N, U, C4 = (a[first[o]] for a in (P, N, U, C4))          # corners two triangles share are kept once
        for k, a, ty in (("POSITION", P, "VEC3"), ("NORMAL", unit(N), "VEC3"), ("TEXCOORD_0", U, "VEC2"), ("COLOR_0", C4, "VEC4")): acc.append(dict(bufferView=view(a.astype("<f4").tobytes(), 34962), componentType=5126, count=len(a), type=ty, **(dict(min=a.min(0).astype(float).tolist(), max=a.max(0).astype(float).tolist()) if k == "POSITION" else {}))); at[k] = len(acc) - 1
        acc.append(dict(bufferView=view(I.astype("<u4").tobytes(), 34963), componentType=5125, count=len(I), type="SCALAR")); meshes.append(dict(name="mk_leaves_%s" % name, primitives=[dict(attributes=at, indices=len(acc) - 1, material=0)])); nodes.append(dict(name="mk_leaves_%s" % name, mesh=len(meshes) - 1)); tot += len(I) // 3
    iv = view(b.getvalue()); j = dict(asset=dict(version="2.0", generator="polish.py"), scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes, accessors=acc, bufferViews=views, images=[dict(bufferView=iv, mimeType="image/png")], samplers=[dict(magFilter=9729, minFilter=9987)], textures=[dict(source=0, sampler=0)], buffers=[dict(byteLength=len(buf))],
             materials=[dict(name="mk_leaf", alphaMode="MASK", alphaCutoff=.5, doubleSided=False, pbrMetallicRoughness=dict(baseColorTexture=dict(index=0), roughnessFactor=1.0, metallicFactor=0.0))])
    js = json.dumps(j, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4); buf.extend(b"\0" * (-len(buf) % 4)); open(path, "wb").write(b"glTF" + struct.pack("<II", 2, 28 + len(js) + len(buf)) + struct.pack("<I", len(js)) + b"JSON" + js + struct.pack("<I", len(buf)) + b"BIN\0" + bytes(buf)); print("   leaves", tot, "triangles in", len(S), "parts")


def hedgerow(m, P, w, top, foot=None, lean=.12, tint=None):
    """a hedge along a plan line: w metres through, its top at a height (one or one a point), rounded shoulders, closed ends; lean = how unevenly it has grown"""
    P = resample(np.asarray(P, float), 1.1); n = normals(P); N = len(P); top = np.full(N, float(top)) if np.ndim(top) == 0 else np.interp(np.linspace(0, 1, N), np.linspace(0, 1, len(top)), top); y0 = G(P[:, 0], P[:, 1]) - .1 if foot is None else np.full(N, foot); r = np.random.default_rng(int(abs(P[0]).sum() * 10)); h = top - y0
    S = np.array([(-.48, 0), (-.51, .3), (-.52, .6), (-.47, .85), (-.33, .97), (0, 1), (.33, .97), (.47, .85), (.52, .6), (.51, .3), (.48, 0)]); e, f = r.uniform(-lean, lean, (2, N, len(S))); e[:, [0, -1]] = 0; f[:, [0, 1, -2, -1]] = 0; c, k = P, 1.0
    if lean >= .2:          # a grown one swells out at its ends too
        t0, t1 = P[0] - P[1], P[-1] - P[-2]; q = .22 * min(1, w / 2); c = np.r_[[P[0] + t0 / np.linalg.norm(t0) * q], P, [P[-1] + t1 / np.linalg.norm(t1) * q]]; grow = lambda v: np.concatenate([v[:1], v, v[-1:]]); n, y0, h, e, f = map(grow, (n, y0, h, e, f)); k = np.ones(N + 2); k[[0, -1]] = .72; h = h * (1 - (1 - k) * .4)
    L = [np.c_[c[:, 0] + n[:, 0] * (u * w * k + e[:, i]), y0 + h * v + f[:, i] * .5, c[:, 1] + n[:, 1] * (u * w * k + e[:, i])] for i, (u, v) in enumerate(S)]
    mid = np.mean(L, 0); B_ = [mid + (a - mid) * .93 for a in L]
    for a, b in zip(B_, B_[1:]): m.quads(a, b, "mk_hedge")
    for i in (0, -1): m.face([a[i] for a in B_], "mk_hedge")
    tint = HEDGE_C if tint is None else np.array(tint); L = np.array(L); hedge_leaves(L, mid, r, tint=tint)
    for i, j in ((0, 1), (-1, -2)): c_ = mid[i]; hedge_leaves(np.stack([c_ + (L[:, i] - c_) * v for v in (1., .55, .05)], 1), np.tile(c_ + (mid[j] - c_) * .8, (3, 1)), r, tint=tint)          # and over its two ends


HEDGE_C = np.array([.34, .41, .28])
def hedge_leaves(L, mid, r, size=.62, tint=None):
    """leaf cards all over a hedge's skin: L (lines round it, points along it, 3)"""
    A_, B_, C_, D_ = L[:-1, :-1], L[1:, :-1], L[1:, 1:], L[:-1, 1:]; a = np.linalg.norm(np.cross(C_ - A_, D_ - B_), axis=-1) / 2; n = r.poisson(a / (size * size) * 1.9); i, k = np.nonzero(n); N = n[i, k]; i, k = np.repeat(i, N), np.repeat(k, N)
    if not len(i): return
    u, v = r.random((2, len(i))); u, v = u[:, None], v[:, None]
    p = (A_[i, k] * (1 - u) + B_[i, k] * u) * (1 - v) + (D_[i, k] * (1 - u) + C_[i, k] * u) * v; d = np.cross(C_ - A_, D_ - B_)[i, k]; c = mid[k] * (1 - v) + mid[k + 1] * v; c[:, 1] = np.minimum(c[:, 1] + .2, p[:, 1]); d = unit(d); d *= np.sign(((p - c) * d).sum(1, keepdims=True) + 1e-9); low = (p[:, 1] - L[..., 1].min()) / max(.1, np.ptp(L[..., 1])); up = np.cross(d + r.normal(0, .4, d.shape), r.normal(0, 1, d.shape))
    LEAVES.cards(p + d * r.uniform(-.06, .05, (len(p), 1)), d + r.normal(0, .42, d.shape), up, size * r.uniform(.8, 1.25, len(p)), size * r.uniform(.8, 1.25, len(p)), [("a", "b")[q] for q in r.integers(2, size=len(p))], tint * ((.55 + .5 * low) * r.uniform(.75, 1.25, len(p)))[:, None], unit(d + [0, .25, 0]), r)


def pole(m, p, name, foot, o):
    """a light pole with the bay's letter, read from outside: letter 9.3 to 9.9, four lamps at 11.9 (January 2026, from the south-east and from behind the Hill Stands)"""
    p, o = np.asarray(p, float), np.asarray(o, float) / np.linalg.norm(o); e = np.array([o[1], -o[0]]); q = p + o * .13; m.rod(at3(p, foot), at3(p, 11.75), .1, "steel_galv", .075); sign(m, q - e * .36, q + e * .36, 9.25, 9.97, name); m.box(at3(p + o * .06, 9.61), at3(e * .37, 0), [0, .37, 0], at3(o * .05, 0), "steel_white")
    for a in (.4, 1.97, 3.54, 5.11):
        v = np.array([math.cos(a), math.sin(a)]); t = np.array([-v[1], v[0]]); c = at3(p + v * .42, 11.85); m.box(c, at3(v * .24, -.12), [0, .1, 0], at3(t * .2, 0), "steel_white"); m.bar(at3(p, 11.7), at3(p + v * .3, 11.8), .06, "steel_galv")
def low(k):
    m = Part(k, "lower_terrace"); t = LOW
    for b0, b1 in LOWS:
        bs = arc(b0, b1); tier(m, b0, b1, t, LOW_AISLES); m.ring(bs, (.3, 0), (t["d0"], 0), "concourse"); m.ring(bs, (t["d1"], t["y1"]), (t["back"], t["y1"]), "concourse")
        for b in (b0, b1): cut_end(m, b, t, "conc", -.05, (t["back"], t["y1"]))
    # where nothing stands behind it the walk runs on to its own kerb (the aerial: 4 m more from the north stand's end to the bank)
    bs = arc(NORTH[1], LOWS[1][1]); m.ring(bs, (t["back"], t["y1"]), (12.6, t["y1"]), "concourse"); m.ring(bs, (12.6, t["y1"]), (12.6, 0), "conc")
    m.sec(LOWS[1][1], [(t["back"], -.05), (12.6, -.05), (12.6, t["y1"]), (t["back"], t["y1"])], "conc")
    bs = arc(NORTH[1] + .8, LOWS[1][1]); m.rail(Q(bs, np.full(len(bs), 12.5), t["y1"]), 1.05)
    m.rail(Q(np.full(2, LOWS[1][1]), np.array([t["d1"], 12.5]), t["y1"]), 1.05)
    # the ways in beside the Bradman: level ground from outside to the north, a ramp up to the walk to the south
    def way(b0, b1, S, mat="path"):          # a sloping floor: S (metres past the fence, height or None for the ground outside)
        bs = arc(b0, b1, .5); H = [ground(off(bs, d)) if y is None else Q(bs, d, y) for d, y in S]
        for p, q in zip(H, H[1:]): m.quads(p, q, mat)
        return H
    way(BR["b1"], LOWS[1][0], [(.3, .02), (5, .03), (9.4, .32)]); H = way(297.0, NORTH[0], [(9.4, .32), (15.5, .75), (21, 1.2), (26.2, None)]); way(SOUTH[1] - .05, 263.0, [(t["back"], t["y1"]), (15.5, 1.3), (21, 1.25), (26.2, None)])
    m.sec(LOWS[1][0], [(9.3, -.05), (TIER["d0"], -.05), (TIER["d0"], 1.4), (9.3, 1.4)], "conc")
    # the north-east gap: up from the field to the ground outside between two low walls
    way(LOWS[1][1] - 360, 62.3, [(.3, .02), (4, .03), (12.6, None), (24.2, None), (38.5, None)], "mk_asphalt")
    m.rail(Q(np.full(2, LOWS[1][0]), np.array([t["d0"], t["back"]]), np.array([.05, t["y1"]])), 1.0)


# ---------------------------------------------------------------- the mixed-seat tiers, their flat roof sheets and masts
ROOF_F, ROOF_B, TH = 8.0, 7.9, .28          # the sheets' tops at the front and the back edge, their depth
# each sheet: front left, front right, back right, back left on the aerial (left and right as the field sees them are swapped: this runs clockwise)
N_ROOF = [((-50.5, -64.2), (-42.3, -72.8), (-48.7, -78.6), (-57.2, -70.5)), ((-41.3, -73.8), (-31.5, -81.0), (-36.4, -87.0), (-46.2, -80.9)), ((-30.2, -81.6), (-19.3, -87.0), (-23.6, -95.0), (-33.4, -88.8)),
          ((-18.3, -87.5), (-6.6, -91.0), (-9.1, -99.3), (-20.4, -96.0)), ((-5.2, -91.0), (6.8, -92.6), (5.5, -101.4), (-5.7, -100.0)), ((8.2, -92.2), (21.8, -91.2), (22.8, -100.6), (9.7, -102.1)),
          ((23.4, -90.8), (36.6, -87.1), (39.1, -96.2), (26.2, -98.8)), ((38.0, -86.6), (50.1, -80.3), (53.3, -87.8), (42.6, -95.0))]
S_ROOF = [((36.3, 93.3), (17.2, 100.0), (20.5, 109.2), (40.0, 102.0)), ((-21.5, 97.3), (-34.3, 92.4), (-38.0, 101.2), (-24.4, 106.6)), ((-35.9, 92.0), (-46.3, 84.5), (-51.3, 92.0), (-40.6, 99.6)),
          ((-47.8, 83.5), (-56.8, 74.0), (-62.9, 80.8), (-54.4, 89.0)), ((-58.1, 72.8), (-65.3, 61.9), (-72.6, 67.0), (-65.2, 77.2)), ((-66.2, 60.5), (-71.2, 49.5), (-79.6, 53.4), (-74.6, 64.2))]


def sheet(m, P, yf, yb, top, side, under, th=TH):
    """a flat roof sheet: P front a, front b, back b, back a in plan"""
    a, b, c, d = (np.asarray(p, float) for p in P); T = [at3(a, yf), at3(b, yf), at3(c, yb), at3(d, yb)]; U = [q - [0, th, 0] for q in T]; m.face(T, top); m.face(U, under)
    for i in range(4): j = (i + 1) % 4; m.face([U[i], U[j], T[j], T[i]], side)


HEAD = 9.6          # how high a mast's head stands
MAST_AT = {("S", 0): (.73, .56), ("S", .8): (-1.0, .83), ("S", 1): (-1.66, .56), ("S", 2): (-1.42, .83), ("S", 3): (-1.13, .86), ("S", 4): (-1.29, .83), ("S", 5): (-1.05, .52),
           ("N", 0): (-.79, -1.32), ("N", 1): (-1.19, -1.62), ("N", 2): (-.99, -1.52), ("N", 3): (-.6, -.99), ("N", 4): (-.43, -1.13), ("N", 5): (-.33, -.73), ("N", 6): (.13, -.76), ("N", 7): (.07, -.79)}          # from .95 m behind the roof's edge to where the aerial has the head, east and south
def mast(m, back_mid, inward, banner, at=(0, 0), feet=True):
    """Three steel box legs behind the stand on concrete feet: two splayed in front, a wider one behind them towards the stand; a slim
    wedge for a head, two struts down to the roof, a ring of beams at 7.3 m tied to the roof's back edge, and the oval's banner between
    the front legs (January 2026, from the north drive; "Back of Manuka Oval", 2026, from the west drive)."""
    t = np.array([-inward[1], inward[0]]); base = back_mid - inward * .95 + at; g = float(G(*base)); y0 = g + .55; top = at3(base, HEAD); hl = HEAD - .1; sp = 1.4; rb = base + inward * min(1.75, (base - back_mid) @ -inward - .35); rl = 7.3
    leg = lambda s, y: base + t * s * (sp + (.14 - sp) * (y - y0) / (hl - y0)); rear = lambda y: rb + (base + inward * .3 - rb) * (y - y0) / (hl - y0)
    for s in (-1, 1):
        foot = leg(s, y0); m.bar(at3(foot, y0), at3(leg(s, hl), hl), .26, "steel_galv", .2); feet and m.box(at3(foot, g + .2), at3(t * .28, 0), [0, .4, 0], at3(inward * .28, 0), "conc")
        land = back_mid + inward * 4.7 + t * s * 2.15; e = top + at3(inward * .75 + t * s * .16, -.3); m.rod(e, at3(land, ROOF_F - .02), .07, "steel_galv")
        m.bar(at3(leg(s, rl), rl), at3(rear(rl), rl), .1, "steel_galv", .22)
    m.bar(at3(rear(y0), y0), at3(rear(hl), hl), .2, "steel_galv", .4); feet and m.box(at3(rear(y0), g + .2), at3(t * .28, 0), [0, .4, 0], at3(inward * .28, 0), "conc")
    a, b = (top + at3(-inward * .24 + t * s * .19, .1) for s in (-1, 1)); c, d = (top + at3(inward * .8 + t * s * .19, -.22) for s in (-1, 1)); w = np.array([0, .5, 0])
    m.face([a, b, d, c], "steel_galv"); m.face([a - w, b - w, d - w * .35, c - w * .35], "steel_galv"); m.face([a, b, b - w, a - w], "steel_galv"); m.face([c, d, d - w * .35, c - w * .35], "steel_galv")
    for p, q in ((a, c), (b, d)): m.face([p, q, q - w * .35, p - w], "steel_galv")
    m.bar(at3(leg(-1, rl), rl), at3(leg(1, rl), rl), .1, "steel_galv", .22); m.bar(at3(rear(rl), rl), at3(back_mid + inward * .5, ROOF_B - TH - .1), .14, "steel_galv", .22)
    if banner:
        lo, hi = g + .65, 6.8; q = lambda s, y: leg(s, y) - inward * .17 - t * s * .24; sign(m, q(-1, lo), q(1, lo), lo, hi, "banner", q(-1, hi), q(1, hi)); m.face([at3(q(s, y) + inward * .02, y) for s, y in ((-1, lo), (1, lo), (1, hi), (-1, hi))], "steel_dark")


GAP = 238.66, 239.4                                     # the way from the steel stair's landing onto the back walk (aerial of February 2026)
STAIR = np.array([(-81.12, 57.2), (-81.0, 52.6)]), .95, 51.45          # the stair behind the south stand's west end: foot and head, width, and the landing's far side
PALE_POSTS = [258.42, 253.33, 248.2, 243.1]          # the big posts behind the south pale stand, 8.2 m apart (January 2026, from behind)
def glazing(m, a, b, d, y0, y1, y2, wide=.95):
    """the windows behind a pale stand's last row: frosted panes under clear ones, dark frames, up to the roof's edge"""
    q = arc(a, b); m.ring(q, (d, y0), (d, y1), "mk_frost"); m.ring(q, (d, y1), (d, y2), "mk_glass")
    for y in (y0, y1, y2):
        for x in (-.05, .05): m.ring(q, (d + x, y - .035), (d + x, y + .035), "steel_dark")
        for u in (-.035, .035): m.ring(q, (d - .05, y + u), (d + .05, y + u), "steel_dark")
    for x in along(a, b, d, wide): m.bar(Q(x, d, y0), Q(x, d, y2), .06, "steel_dark", .1)


def store_end(m, o, back):
    """the back of the south stand's east end (January 2026_11 and 12): a pair of steel posts with the roof's round downpipe between them, a slim post at the corner, a
    canopy 2 m deep over the store's double doors as far as the photos show it, a plate bracket under it, an empty lamp bracket on the raked wall"""
    B = 162.4; at = lambda u: B + u / ring_len(B, B + 1, back); top = ROOF_B - .19
    for u in (.7, 1.03): m.bar(Q(at(u), back + .08, 4.42), Q(at(u), back + .08, top), .09, "steel_dark", .16)
    m.rod(Q(at(.865), back + .16, 4.44), Q(at(.865), back + .16, top), .095, "steel_galv"); m.bar(Q(at(.02), back + .03, 4.42), Q(at(.02), back + .03, top), .06, "steel_dark")
    a, b = at(-.05), at(3.6); w = 2.0; sheet(m, [off(a, back + w), off(b, back + w), off(b, back), off(a, back)], 4.33, 4.42, "roof_grey", "steel_galv", "steel_dark", .05); q = np.array([a, b]); m.slab([off(a, back + w), off(b, back + w), off(b, back + w - .14), off(a, back + w - .14)], 4.17, 4.335, "steel_galv")          # the canopy and its gutter
    for u in (.27, .285): m.sec(at(u), [(back, 4.33), (back + 1.45, 4.28), (back + 1.45, 4.2), (back, 3.95)], "steel_galv")
    g = Gb(B + .6, back + .1)
    for u in (1.0, 2.05, 3.1): m.bar(Q(at(u), back + .02, g), Q(at(u), back + .02, 3.27), .05, "steel_dark", .05)
    m.bar(Q(at(1.0), back + .02, 3.27), Q(at(3.1), back + .02, 3.27), .05, "steel_dark", .05)
    c = o - .01; e = c - .5 / ring_len(B, B + 1, 19); m.bar(Q(c, 19.3, 5.4), Q(e, 19.3, 5.4), .05, "steel_galv"); m.bar(Q(c, 19.3, 5.13), Q(e + .03, 19.3, 5.37), .04, "steel_galv"); m.rod(Q(e, 19.3, 5.38), Q(e, 19.3, 5.56), .03, "steel_galv"); m.rod(Q(e, 19.3, 5.55), Q(e, 19.3, 5.57), .08, "steel_galv"); m.bar(Q(c - .005, 19.3, 5.08), Q(c - .005, 19.3, 5.48), .03, "steel_galv", .1)


AWNING = 311.7          # how far the kiosks' green canopy runs from the north pale stand's end by the Bradman (aerial of February 2026)
def awning(d): return 5.9 - (d - 18.52) * .57
def kiosks(m, b0, d, deep):
    """behind the north pale stand, beside the Bradman (December 2019_02; the canopy again on January 2026_06 and the aerial): a green ribbed canopy from the foot of the
    glass out over the drive, a cream wall under it, two roller shutters with a steel post between them"""
    q = arc(b0, AWNING); e = 21.55; n = 1 / ring_len(b0, b0 + 1, d); at = lambda s: b0 + s * n; m.ring(q, (d, awning(d)), (e, awning(e)), "mk_wave"); m.ring(q, (d, awning(d) - .06), (e, awning(e) - .06), "mk_green"); m.ring(q, (e, awning(e) - .14), (e, awning(e) + .02), "mk_green"); m.ring(q, (e, awning(e) - .14), (e - .1, awning(e) - .14), "mk_green")
    for b in (q[0], q[-1]): m.sec(b, [(d, awning(d) - .5), (e, awning(e) - .14), (e, awning(e)), (d, awning(d))], "mk_green")
    m.sec(AWNING, [(deep, -.05), (d, -.05), (d, 4.2), (deep, 4.2)], "mk_beige"); y = 3.75; doors = ((1.4, 4.1), (4.4, 8.2)); w = [b0] + [at(s) for a in doors for s in a] + [AWNING]
    for a, b in zip(w[::2], w[1::2]): m.ring(arc(a, b), (d, -.05), (d, 4.6), "mk_beige")
    for a, b in doors:
        z = np.array([at(a), at((a + b) / 2), at(b)]); m.ring(z, (d, y), (d, 4.6), "mk_beige"); m.ring(z, (d, y), (d - .14, y), "conc_dk"); g = Gb(at(a), d) - .05
        for h in np.arange(g, y, .1): m.ring(z, (d - .12, h), (d - .12, min(h + .075, y)), "mk_beige"); m.ring(z, (d - .12, min(h + .075, y)), (d - .145, min(h + .0875, y)), "conc_dk"); m.ring(z, (d - .145, min(h + .0875, y)), (d - .12, min(h + .1, y)), "mk_beige")
        for x in z[::2]: m.sec(x, [(d - .15, g), (d, g), (d, y), (d - .15, y)], "mk_beige")
    m.bar(Q(at(4.25), d + .06, 1.4), Q(at(4.25), d + .06, 4.6), .2, "steel_galv", .12)


def mixed(k):
    t = TIER; back = t["d1"] + .75; F = t["d0"] - .18; R, run, rise = rows(t); stp = 1.6; go = .27; walk = LOW["y1"]; hs = (R[0][1] - walk) / 5; f0 = t["d0"] - 4 * go
    for node, (b0, b1), roofs in (("stand_north", NORTH, N_ROOF), ("stand_south", SOUTH, S_ROOF)):
        m = Part(k, node); bs = arc(b0, b1); north = node == "stand_north"; ups = [a for a in UP_AISLES if b0 < a[0] < b1]; up = [a[0] for a in ups if a[2] == 0]; c0 = BAND[1] if north else b0
        if north: t9 = dict(t, n=9, d1=t["d1"] - run, y1=t["y1"] - rise); tier(m, b0, BAND[0], t9, ups); cut_end(m, b0, t9, "conc", -.05)
        tier(m, c0, b1, t, ups)
        # the front wall and its rail, open at every aisle, where a solid block of steps comes up from the walk
        w = [race_w(c, stp / 2, 10.7) for c in up]; ends = [b0] + [x for c, q in zip(up, w) for x in (max(b0, c - q), min(b1, c + q))] + [b1]
        for a, b in zip(ends[::2], ends[1::2]):
            if b - a < .1: continue
            q = arc(a, b); m.ring(q, (F, walk), (F, 2.6), "tier_wall"); m.ring(q, (F, 2.6), (t["d0"], 2.6), "tier_wall"); m.ring(q, (t["d0"], 2.6), (t["d0"], R[0][1]), "tier_wall")
            for x in (a, b): m.sec(x, [(F, walk), (t["d0"], walk), (t["d0"], 2.6), (F, 2.6)], "tier_wall")
            m.rail(Q(q, np.full(len(q), F + .09), 2.6), .36, bars=0, every=1.9)
        m.ring(bs, (LOW["back"], walk), (F, walk), "concourse")
        for c, q in zip(up, w):
            a, b = max(b0, c - q), min(b1, c + q); B = np.array([a, b]); S = [(f0, walk)]
            for i in range(4): d, y = f0 + i * go, walk + i * hs; m.ring(B, (d, y), (d, y + hs), "riser"); m.ring(B, (d, y + hs), (d + go, y + hs), "tread"); S += [(d, y + hs), (d + go, y + hs)]
            for x in (a, b): m.sec(x, S + [(t["d0"], walk)], "conc")
            if c == 196.15: m.rail(Q(np.full(2, b - .03), np.array([f0, F]), np.array([walk, R[0][1] - hs])), .95, bars=0, every=1.2)          # the one block with a handrail in the photo
        # behind the last row: a walk's width of slab, its wall down to the ground
        bc = arc(c0, b1); m.ring(bc, (t["d1"], t["y1"]), (back, t["y1"]), "conc"); m.ring(bc if north else arc(b0, 239.4), (back, t["y1"]), (back, t["y1"] - .5), "conc"); deep = 17.0
        if north:          # open and dark under the back walk (January 2026, from the north drive)
            m.ring(bc, (back, t["y1"] - .5), (deep, 4.1), "conc_dk"); m.ring(bs, (deep, 4.1), (deep, -.05), "mk_rib")
            # beside the Bradman: the wall behind the ninth row with glass on it, the raked band at its end, a rail across the rows (January 2026, from the south-east)
            d9 = t9["d1"]; o9 = d9 + .2; ba = arc(b0, BAND[1]); m.ring(ba, (d9, t9["y1"] - .3), (d9, 5.95), "conc"); m.ring(ba, (d9, 5.95), (o9, 5.95), "conc"); m.ring(ba, (o9, 5.95), (o9, 4.2), "conc"); m.ring(ba, (o9, 4.2), (deep, 4.1), "conc_dk"); kiosks(m, b0, o9, deep)
            for x in (b0, BAND[1]): m.sec(x, [(d9, 4.2), (o9, 4.2), (o9, 5.95), (d9, 5.95)], "conc")
            glazing(m, b0, BAND[0], d9 + .1, 5.98, 6.9, 7.65)
            S = [(F - .02, walk), (F - .02, 2.62), (t["d0"], R[0][1] + .12), (d9, t9["y1"] + run * .39 + .12), (d9, walk)]; B = np.array(BAND)
            for x in B: m.sec(x, S, "plinth")
            for p, q in zip(S[:4], S[1:4]): m.ring(B, p, q, "plinth")
            q = arc(317.6, BAND[0], .8); d, y = R[4]; m.rail(Q(q, np.full(len(q), d - .03), y - .25), .97, bars=0, every=1.4)
        else:
            pw = 239.4; m.ring(arc(b0, 174.05), (back, t["y1"] - .5), (back, 4.42), "conc"); m.ring(arc(b0, 174.05), (back, 4.42), (back, -.05), "mk_rib"); m.ring(arc(174.05, pw), (back, t["y1"] - .5), (back, -.05), "mk_rib"); q = arc(pw, b1); m.ring(q, (back, 5.77), (back, -.05), "mk_block"); m.ring(q, (back - .2, 5.77), (back, 5.77), "mk_block"); m.ring(q, (back - .2, t["y1"]), (back - .2, 5.77), "mk_block")
            for x in (pw, b1): m.sec(x, [(back - .2, t["y1"]), (back, t["y1"]), (back, 5.77), (back - .2, 5.77)], "mk_block")
            glazing(m, pw, b1, back - .1, 5.8, 6.84, 7.5)
            for c in PALE_POSTS:
                g = float(G(*off(c, 20.2))); y = 3.58 if c == PALE_POSTS[0] else g - .1; h = race_w(c, .23, 20)
                for x in (c - h, c + h): m.bar(Q(x, back + .16, y), Q(x, back + .16, 7.5), .07, "mk_green", .3)
                m.ring(np.array([c - h, c + h]), (back + .16, y), (back + .16, 7.5), "mk_green")
        for b in (c0, b1):
            cut_end(m, b, t, "mk_block" if b == SOUTH[1] else "conc", -.05, (back, t["y1"]))
            if b == SOUTH[0]:          # the south-east end: a raked concrete wall standing over the rows, rough blocks below it (January 2026)
                o = b - race_w(b, .22, 14); top = [(9.85, 2.75), (t["d1"], t["y1"] + .75), (back, t["y1"] + .75)]; m.sec(o, [(9.85, 1.2)] + top + [(back, 3.75)], "plinth"); m.sec(o, [(9.85, -.05), (9.85, 1.2), (back, 3.75), (back, -.05)], "mk_blockh"); m.sec(b + .01, [(9.85, 1.4)] + top + [(back, t["y1"])], "plinth")
                for x, y in zip(top, top[1:]): m.quads(Q(np.array([o, b + .01]), x[0], x[1]), Q(np.array([o, b + .01]), y[0], y[1]), "conc")
                for x, y0, y, w_ in ((9.85, -.05, 2.75, "conc"), (back, 3.75, t["y1"] + .75, "conc"), (back, -.05, 3.75, "mk_blockh")): m.quads(Q(np.array([o, b + .01]), x, y0), Q(np.array([o, b + .01]), x, y), w_)
                store_end(m, o, back)
            elif b == SOUTH[1]:          # beside the Bradman: a raked sheet wall standing over the row ends
                o = b - race_w(b, .08, 15); S = [(F + .02, R[0][1] - .2), (F + .02, 2.85), (back - .2, 5.77), (back - .2, t["y1"] - .1), (t["d1"], t["y1"] - .4)]
                for x in (o, b + .012): m.sec(x, S, "steel_galv")
                for p, q in zip(S[:3], S[1:4]): m.ring(np.array([o, b + .012]), p, q, "steel_galv")
            elif b == BAND[1]: m.rail(Q(np.full(2, b + .02), np.array([o9, back - .1]), t["y1"]), 1.25, bars=0)
            else: m.rail(Q(np.full(2, b), np.array([t["d0"], back]), np.array([R[0][1], t["y1"]])), 1.0)
        if north: m.rail(Q(np.full(2, b0), np.array([t["d0"], d9]), np.array([R[0][1], t9["y1"]])), 1.0)
        # glass along the back walk: dark frames in the north and the west, tall steel ones by the media centre (from the air, and January 2026 at the south-east end), open at the two ways down
        for a, b, kind in (((c0, b1, "steel_dark"),) if north else ((b0, 174.05, "steel_galv"), (175.25, 181.5, "steel_galv"), (181.5, 196.6, ""), (196.6, GAP[0], "steel_dark"))):
            q = arc(a, b)
            if not kind: m.rail(Q(q, np.full(len(q), back - .1), t["y1"]), 1.1, bars=.12); continue
            hg = 1.29 if kind == "steel_dark" else 1.5; th = .06 if kind == "steel_dark" else .09
            m.ring(q, (back - .06, t["y1"] + .12), (back - .06, t["y1"] + hg - .08), "mk_glass"); m.ring(q, (back - .1, t["y1"] + hg - .08), (back - .1, t["y1"] + hg), kind); m.ring(q, (back - .1, t["y1"] + hg), (back - .02, t["y1"] + hg), kind); m.ring(q, (back - .1, t["y1"]), (back - .1, t["y1"] + .12), kind)
            if b == 174.05:
                for y in (.06, hg - .2): m.ring(q, (back - .03, t["y1"] + y - .03), (back - .03, t["y1"] + y + .03), kind)
            for x in along(a, b, back, 1.33 if b == 174.05 else 2.0): m.bar(Q(x, back - .08, t["y1"]), Q(x, back - .08, t["y1"] + hg - .02), th, kind)
        if not north:          # the aisle at the media centre's end: a raked concrete kerb wall on its east side, two rails down it (from the air)
            c = 179.3; o = c - race_w(c, AISLE / 2 + .02, 15); i = c - race_w(c, AISLE / 2 - .16, 15); B = np.array([o, i]); D = np.array([F, t["d1"]]); Y = np.array([R[0][1] + .5, t["y1"] + .5]); S = [(F, walk), (D[0], Y[0]), (D[1], Y[1]), (D[1], R[-1][1] - .4)]
            for x in B: m.sec(x, S, "plinth")
            m.ring(B, (D[0], Y[0]), (D[1], Y[1]), "conc"); m.ring(B, (F, walk), (F, Y[0]), "conc"); m.ring(B, (D[1], Y[1]), (D[1], t["y1"] - .4), "conc"); m.rail(Q(np.full(2, i + .05), D, Y - .5), .95, bars=0, every=2.0); m.bar(Q(i + .05, D[0], Y[0] - .02), Q(i + .05, D[1], Y[1] - .02), .04, "steel_galv")
        for i, P in enumerate(roofs):
            P = A(np.array(P), 8.0); se = node == "stand_south" and i == 0; rf = ROOF_F + (.4 if se else 0); T_ = .19 if se else TH; sheet(m, P, rf, ROOF_B, "roof_grey", "steel_galv", "mk_lining", T_); fa, fb, bb, ba = P
            n = (fa + fb) / 2 - (ba + bb) / 2; n /= np.linalg.norm(n)
            if not se: c = lerp(fa, fb, .5) - n * .45; m.box(at3(c, rf - TH - .28), at3(tan(bd(*c)[0]) * .24, 0), [0, .2, 0], at3(n * .17, 0), "steel_white"); m.bar(at3(c, rf - TH - .1), at3(c, rf - TH), .05, "steel_dark")          # the white box under the middle of each sheet
            for f in ((.2, .8) if not se else (.06, .5, .88)):          # a pair of rafters and posts under each sheet
                a, b = lerp(fa, fb, f), lerp(ba, bb, f); m.bar(at3(lerp(a, b, .04), rf - T_ - .1), at3(lerp(a, b, .96), ROOF_B - T_ - .16), .16, "steel_galv", .24)
                p = b + n * max(0, (bd(*b)[1] - back - .02)); y0 = t["y1"] if bd(*p)[1] <= back + .3 else 0; f == .06 or m.bar(at3(p, y0), at3(p, ROOF_B - T_), .2, "steel_dark")
            if i + 1 < len(roofs) and not (node == "stand_south" and i == 0):          # the narrower sheet between two, a hand lower and set back
                nx = A(np.array(roofs[i + 1]), 8.0); m_a = [lerp(fb, bb, .07), lerp(nx[0], nx[3], .07), nx[3], bb]; sheet(m, m_a, ROOF_F - .1, ROOF_B - .1, "roof_grey", "steel_dark", "mk_lining", .12)
            for f in ((.5,) if not se else (.27, .8)): mast(m, lerp(ba, bb, f), n, node == "stand_north" and i in (0, 1, 2, 3), MAST_AT["N" if north else "S", f if f == .8 else i], north or i < 5)
        if north: e = A(np.array(roofs[2]), 8.0); u = (e[1] - e[0]) / np.linalg.norm(e[1] - e[0]); n = nrm(342.81); p = lerp(e[0], e[1], .5) - n * .09; sign(m, p - u * .33, p + u * .33, 7.54, 8.18, "A"); m.box(at3(p + n * .05, 7.86), at3(u * .34, 0), [0, .33, 0], at3(n * .03, 0), "steel_white")          # the bay's letter over the third sheet's box (January 2026_12 and 13)
        else:          # tall dark panes from the walk to the roof above the store, a round white post among them ("Back of Manuka Oval", 2026)
            q = np.array([231.43, 232.1, 232.72, 232.88, 233.56, 234.28]); o = [(Q(x, back + .0, t["y1"]), Q(x, back + .0, ROOF_B - TH - .02)) for x in q]
            for (a, a1), (c, c1) in zip(o, o[1:]): m.face([a, c, c1, a1], "mk_board"); m.face([a1, c1, c, a], "mk_board")
            for a, a1 in o: m.bar(a, a1, .07, "steel_dark")
            for h in (.04, ROOF_B - TH - .06 - t["y1"]): m.bar(o[0][0] + [0, h, 0], o[-1][0] + [0, h, 0], .06, "steel_dark")
            m.rod(Q(232.8, back + .1, t["y1"] - .6), Q(232.8, back + .1, ROOF_B - TH), .085, "steel_galv")
            for name, b in (("K", 200.3), ("L", 216.9)):          # the bays' letters on the roof's front edge
                p = off(b, 10.1); u = tan(b); a, c = p - u * .42, p + u * .42; sign(m, a, c, 7.75, 8.6, name); n = nrm(b); m.box(at3(p + n * .05, 8.17), at3(u * .43, 0), [0, .43, 0], at3(n * .03, 0), "steel_white")
            p = off(178.72, 19.3); u = tan(178.72); n = nrm(178.72); m.bar(at3(p, t["y1"]), at3(p, 7.45), .07, "steel_galv"); q = p - n * .06; sign(m, q - u * .4, q + u * .4, 6.55, 7.35, "J"); m.box(at3(p, 6.95), at3(u * .41, 0), [0, .41, 0], at3(n * .03, 0), "steel_white")


S_PALE = dict(front=[(-79, 19.6), (-78.4, 23), (-77.2, 30), (-75.6, 37.5), (-73.8, 43.5), (-72.0, 48.6)], back=[(-89.2, 20.7), (-88.6, 25), (-87.0, 33), (-85.0, 40.5), (-83.2, 46.6), (-81.7, 52.3)])
N_PALE = dict(front=[(-52.0, -64.0), (-55.0, -60.4), (-58.6, -55.4), (-62.2, -50.2), (-65.6, -44.4), (-68.3, -39.2)], back=[(-60.0, -70.8), (-63.4, -66.6), (-67.2, -61.6), (-71.0, -56.0), (-74.6, -49.9), (-77.4, -44.0)])
FLAGS = [(-88.1, 21.7), (-85.7, 37.0), (-81.2, 51.1), (-68.7, -57.0), (-72.7, -50.4), (-76.35, -43.7)]
def flag(m, p, y0, y1, i):
    """a white pole with a cap, and a flag hanging still on it in loose folds: orange with a charcoal patch"""
    m.rod(at3(p, y0), at3(p, y1), .055, "steel_white", .035); m.rod(at3(p, y1), at3(p, y1 + .06), .09, "steel_white", .05); a = 2.0 + i * .5; e, n = np.array([math.cos(a), math.sin(a)]), np.array([-math.sin(a), math.cos(a)])
    top = y1 - .2; V = np.linspace(0, 1, 7); U = np.linspace(0, 1, 7); fold = np.array([0, .8, -.7, .9, -.6, .7, -.2]); u0, v0, u1, v1 = SIGN["flag"]
    X = np.array([[at3(p + e * (.05 + u * (.04 + .42 * v ** .8)) + n * f * (.03 + .1 * v), top - 1.75 * v - .5 * u * (.3 + .7 * v)) for u, f in zip(U, fold)] for v in V]); W = np.array([[(u0 + (u1 - u0) * u, 1 - (v1 + (v0 - v1) * v)) for u in U] for v in V])
    for r in range(6):
        for c in range(6):
            q, w = [X[r, c], X[r, c + 1], X[r + 1, c + 1], X[r + 1, c]], [W[r, c], W[r, c + 1], W[r + 1, c + 1], W[r + 1, c]]
            for o in ((0, 1, 2, 3), (3, 2, 1, 0)): m.add("mk_sign", [[q[o[0]], q[o[1]], q[o[2]]], [q[o[0]], q[o[2]], q[o[3]]]], np.array([[w[o[0]], w[o[1]], w[o[2]]], [w[o[0]], w[o[2]], w[o[3]]]]))


def pale(k):
    """the two solid white roofs either side of the Bradman: white sheet, a deep dark-green edge, a lined underside, glass behind the last row"""
    m = Part(k, "pale_roofs")
    for R in (S_PALE, N_PALE):
        f, b = resample(A(np.array(R["front"]), 8.7), 2.4), resample(A(np.array(R["back"]), 8.0), 2.4); n = min(len(f), len(b)); f, b = (np.stack([np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(p)), p[:, i]) for i in (0, 1)], -1) for p in (f, b))
        yf, yb = 8.75, 7.95; F, B = line3(f, yf), line3(b, yb); dn, db = np.array([0, .45, 0]), np.array([0, .8 if R is S_PALE else .5, 0]); m.quads(F, B, "roof_white"); m.quads(F - dn, B - db * .7, "mk_lining"); m.quads(F - dn, F, "mk_green"); m.quads(B - db, B, "mk_olive"); I = B + (F - B) * .03; m.quads(I - db, B - db, "mk_olive"); m.quads(I - db, I - db * .6, "mk_olive")
        o = (B - F) * [1, 0, 1]; o = o / np.linalg.norm(o, axis=1)[:, None] * .03
        for h in np.arange(1, 4 if R is S_PALE else 3) * (.2 if R is S_PALE else .17): m.quads(B + o - [0, h, 0], B + o - [0, h - .035, 0], "mk_olive"); m.quads(B - [0, h, 0], B + o - [0, h, 0], "mk_olive"); m.quads(B - [0, h - .035, 0], B + o - [0, h - .035, 0], "mk_olive")
        for i in (0, -1): m.face([F[i] - dn, B[i] - db, B[i], F[i]], "mk_green")
        L = range(0, n, 2)
        if R is S_PALE: f, b = (np.stack([off(c, bd(*(P_[0] if c > 250 else P_[-1]))[1]) for c in PALE_POSTS]) for P_ in (f, b)); L = range(len(f))          # one beam to each big post
        for i in L:
            u = (b[i] - f[i]) / np.linalg.norm(b[i] - f[i]); p, q = at3(f[i] + u * .5, yf - .62), at3(b[i] - u * .3, yb - .5); m.bar(p, q, .12, "mk_green", .24)
            w = f[i] + u * (19.6 - bd(*f[i])[1]); m.bar(at3(w, TIER["y1"] if R is S_PALE else awning(19.6) if bd(*w)[0] < AWNING else float(G(*w)) - .1), at3(w, lerp(yb, yf, np.linalg.norm(w - b[i]) / np.linalg.norm(f[i] - b[i])) - .3), .16, "mk_green")
    # the flagpoles on the two roofs (their feet off the aerial of February 2026, their height off January 2026_10), a flag hanging on each as on the club's match days ("Back of Manuka Oval", 2026)
    for i, p in enumerate(FLAGS): flag(m, np.asarray(p, float), 7.95, 12.6, i)
    # the lamp on the west drive: a grey pole and one flat head reaching towards the stand (January 2026_10)
    p = np.array([-110.6, 20.9]); g = float(G(*p)); t = g + 8.1; e = nrm(258.0) * -1; e = e if e[0] > 0 else -e; n = np.array([-e[1], e[0]]); m.rod(at3(p, g - .1), at3(p, t), .105, "steel_galv", .07); m.box(at3(p + e * .46, t - .17), at3(e * .38, 0), [0, .035, 0], at3(n * .21, 0), "steel_galv"); m.box(at3(p + e * .5, t - .21), at3(e * .3, 0), [0, .01, 0], at3(n * .17, 0), "steel_dark")


# ---------------------------------------------------------------- the Sir Donald Bradman Stand
def rake(d): return BR["y0"] + (d - BR["d0"]) * (BR["y1"] - BR["y0"]) / (BR["d1"] - BR["d0"]) + (BR["y1"] - BR["y0"]) / BR["n"]
def race_w(b, w, d): return w / ring_len(b - .5, b + .5, d)


# the ACT's coat of arms on the north end's wall: its outline and its shield traced off a square-on photo (January 2026), 4.5 mm a unit
ARMS = [(50, 119), (36, 136), (36, 146), (31, 147), (29, 169), (33, 176), (33, 187), (24, 200), (15, 202), (12, 210), (23, 213), (18, 239), (28, 249), (39, 241), (66, 244), (63, 259), (31, 273), (39, 286), (92, 297), (284, 295), (325, 286), (335, 276), (323, 263), (307, 256), (307, 243), (312, 238), (333, 241), (342, 246), (351, 235), (345, 206), (350, 201), (335, 181), (335, 143), (330, 131), (319, 120), (321, 107), (319, 89), (310, 81), (295, 80), (269, 90), (255, 103), (228, 103), (222, 99), (219, 47), (207, 46), (208, 31), (189, 20), (186, 13), (180, 21), (162, 30), (163, 47), (151, 47), (152, 94), (146, 102), (116, 102), (97, 87), (77, 80), (57, 84), (47, 102)]
SHIELD = [(127, 108), (246, 108), (246, 180), (240, 215), (222, 250), (188, 268), (155, 250), (135, 215), (127, 180)]
SOFFIT = lambda d: 12.2 - .0418 * (np.asarray(d, float) - 15.5)          # the Bradman's lining, falling to the back
def bradman_end(m, bf, sg, lo, hi):
    """One end of the Bradman, measured on January 2026_10 (the south end) and the same on December 2019_02 (the north end): grey panels with
    dark joints and a strip of glass over them, a glass corner, larger panes towards the field (four of dark glass at the north end), a deep concrete band, under it a glass room set
    in behind a pier, brick, a stair of 21 steps up to the back walk and a bare concrete wall beyond it.
    d: metres past the fence along the face; s: metres out from the face."""
    P0, P1 = off(bf, 15.5), off(bf, 33.4); u = (P1 - P0) / np.linalg.norm(P1 - P0); w = np.array([-u[1], u[0]]); w = w if (off(bf + sg, 20.) - off(bf, 20.)) @ w > 0 else -w; p = lambda d, s: P0 + u * (d - 15.5) + w * s; V = lambda d, s, y: at3(p(d, s), y)
    top = BR["y1"]; g = lambda d, s=1.2: float(G(*p(d, s))); wall = lambda d0, d1, s, y0, y1, mat: m.wall(np.array([p(d0, s), p(d1, s)]), y0, y1, mat); bk = 33.4; deep = 3.88; head = lambda d: float(SOFFIT(d)) - .3; g0 = g(33) - .05
    # the face over the band: one pane, seven panels, then wide panes (panels at the north end); widths off January 2026_06 and 10
    J = np.r_[bk, bk - .61 - 1.43 * np.arange(8)]; K = np.linspace(J[-1], 15.5, 6 if sg < 0 else 5); up = lambda a, b, y, mat: m.face([V(a, 0, y), V(b, 0, y), V(b, 0, head(b)), V(a, 0, head(a))], mat)
    for i, (a, b) in enumerate(zip(J[:-1], J[1:])): wall(a, b, 0, hi, 7.72, "mk_slat" if i else "glass_dark"); wall(a, b, 0, 7.72, 8.2, "mk_slat"); wall(a, b, 0, 8.2, 10.1, "mk_slat" if i else "glass_dark"); up(a, b, 10.1, "glass_dark")
    for a, b in zip(K[:-1], K[1:]):
        if sg > 0: wall(a, b, 0, hi, 8.75, "glass_dark"); up(a, b, 8.75, "glass_dark")          # dark glass: near black from the shade (January 2026_06), the sky in it on December 2019_02
        else: wall(a, b, 0, hi, 6.2, "mk_slat"); wall(a, b, 0, 6.2, 6.68, "mk_slat"); wall(a, b, 0, 6.68, 9.05, "glass_dark"); wall(a, b, 0, 9.05, 9.55, "mk_slat"); up(a, b, 9.55, "glass_dark")
    for d in np.r_[J[1:], K[1:-1]]: m.bar(V(d, .005, hi), V(d, .005, head(d)), .03, "steel_dark", .03)
    for y, a, b in [(7.72, J[0], J[-1]), (8.2, J[0], J[-1]), (10.1, J[1], J[-1])] + ([(8.75, K[0], K[-1])] if sg > 0 else [(y, K[0], K[-1]) for y in (6.2, 6.68, 7.45, 9.05, 9.55)]): m.bar(V(a, .005, y), V(b, .005, y), .03, "steel_dark", .03)
    m.face([V(bk, .03, head(bk)), V(15.5, .03, head(15.5)), V(15.5, .03, head(15.5) + .32), V(bk, .03, head(bk) + .32)], "mk_lining"); m.face([V(bk, .03, head(bk)), V(15.5, .03, head(15.5)), V(15.5, 0, head(15.5)), V(bk, 0, head(bk))], "mk_lining"); m.bar(V(bk, .0, hi), V(bk, .0, head(bk)), .06, "steel_galv")
    if sg < 0:          # the air vent low in the wide bays
        a, b = K[1], K[3]; wall(a - .06, b + .06, .012, hi + .15, 6.12, "steel_dark")
        for y in np.arange(hi + .2, 6.05, .11): m.quads(np.array([V(a - .06, .075, y), V(b + .06, .075, y)]), np.array([V(a - .06, .02, y + .07), V(b + .06, .02, y + .07)]), "mk_slat")
    # the band: a deep piece round the corner, a thinner one on over the brick
    m.slab([p(28.9, .1), p(bk + .35, .1), p(bk + .35, -3.05), p(28.9, -3.05)], deep, hi, "conc", "conc", "conc_dk"); m.slab([p(20.4, .06), p(28.9, .06), p(28.9, -.3), p(20.4, -.3)], lo, hi, "conc", "conc", "conc_dk")
    # under it: the pier with a grey clad duct beside it, the glass room with its door, brick
    m.slab([p(32.55, -3.05), p(bk + .35, -3.05), p(bk + .35, -3.31), p(32.55, -3.31)], g0, lo, "conc"); m.slab([p(bk + .05, -3.31), p(bk + .39, -3.31), p(bk + .39, -3.58), p(bk + .05, -3.58)], g0, lo, "mk_slat")
    for y in np.arange(1.75, 4.1, .62): m.bar(V(bk + .392, -3.32, y), V(bk + .392, -3.57, y), .012, "steel_dark", .012)
    gd = 32.63; a, b, c = -.18, -1.98, -3.05; y0 = g(33) + .04; F = lambda s, y, o=0.0: V(gd + o, s, y); m.wall(np.array([p(gd, b), p(gd, a), p(29.3, a)]), y0, 3.77, "glass_dark"); m.wall(np.array([p(gd, c), p(gd, b)]), y0, 3.77 if sg < 0 else 3.48, "glass_dark")
    if sg > 0: m.wall(np.array([p(gd, c), p(gd, b)]), 3.48, 3.77, "mk_batten")
    m.wall(np.array([p(gd, c), p(gd, a), p(29.3, a)]), 3.77, deep, "mk_board"); m.slab([p(29.3, a), p(gd + .06, a), p(gd + .06, b), p(gd - .1, b), p(gd - .1, a - .1), p(29.3, a - .1)], g0, y0, "conc")
    for q in ((gd, c + .03), (gd, b), (gd, a), ((gd + 29.3) / 2, a), (29.33, a)): m.bar(V(*q, y0), V(*q, 3.77), .06, "steel_galv")
    for q, r, y in ((F(c, 3.77), F(a, 3.77), 0), (F(a, 3.77), V(29.3, a, 3.77), 0), (F(c, 3.48), F(b, 3.48), 0), (F(b, y0 + .03), F(a, y0 + .03), 0), (F(a, y0 + .03), V(29.3, a, y0 + .03), 0)): m.bar(q, r, .055, "steel_galv")
    m.rod(F(b - .13, 1.48, .07), F(b - .13, 3.02, .07), .02, "steel_galv", n=6)
    for y in (1.62, 2.88): m.rod(F(b - .13, y, .07), F(b - .13, y, 0), .012, "steel_galv", n=6)
    m.wall(np.array([p(29.3, a), p(29.3, -.04), p(15.5, -.04)]), -.05, lo, "mk_brick")
    if sg < 0: m.slab([p(bk + .5, -1.55), p(bk + .5, -3.4), p(bk + .5 - .33, -3.4), p(bk + .5 - .33, -1.55)], g0, 1.6, "conc")          # the low concrete wall before the door
    # the stair: thirteen steps, a landing, eight more; rails at the sides and down the middle
    n0, n1, tr, land = 13, 8, .25, 1.1; d0 = d = 28.0; y = foot = g(d); h = (top - y) / (n0 + n1); a, b = .02, 2.57; X = [d]
    for i in range(n0 + n1):
        m.face([V(d, a, y), V(d, b, y), V(d, b, y + h), V(d, a, y + h)], "riser"); r = tr + (land if i == n0 - 1 else 0); y += h
        if i < n0 + n1 - 1: m.face([V(d, a, y), V(d, b, y), V(d - r, b, y), V(d - r, a, y)], "tread"); m.bar(V(d - .02, a, y), V(d - .02, b, y), .05, "conc"); d -= r; X.append(d)
    end = d; mid = X[n0]; ym = foot + n0 * h
    for s in (a + .07, (a + b) / 2, b - .07): m.rail([V(d0, s, foot), V(mid + land, s, ym), V(mid, s, ym), V(end, s, top)], .95, bars=0, every=2.6)
    for s in (a, b): m.face([V(d0, s, foot - .3), V(mid + land, s, ym - .5), V(mid + land, s, ym), V(d0, s, foot)], "conc"); m.face([V(mid + land, s, ym - .5), V(mid, s, ym - .5), V(mid, s, ym), V(mid + land, s, ym)], "conc"); m.face([V(mid, s, ym - .5), V(end, s, top - .5), V(end, s, top), V(mid, s, ym)], "conc")
    m.face([V(d0, a, foot - .3), V(d0, b, foot - .3), V(mid + land, b, ym - .5), V(mid + land, a, ym - .5)], "conc_dk"); m.face([V(mid + land, a, ym - .5), V(mid + land, b, ym - .5), V(mid, b, ym - .5), V(mid, a, ym - .5)], "conc_dk"); m.face([V(mid, a, ym - .5), V(mid, b, ym - .5), V(end, b, top - .5), V(end, a, top - .5)], "conc_dk")
    # the landing at its head, joined to the walk behind the last row, and the concrete box round it towards the field
    be = BRX[0] - .1 if sg < 0 else BRX[1] + .1; c0 = off(be, 14.2); L = [off(bf, 14.2), c0, p(14.2, 2.9), p(end, 2.6), p(end, 0), p(15.5, 0)]; m.flat(L, top + .005, "concourse"); m.flat(L, top - .5, "conc_dk"); m.wall(np.array([p(end, 2.6), p(end, 0)]), top - .5, top, "conc")
    P = np.array([c0, p(14.2, 2.9), p(18.2, 2.9)]); n = np.array([u * .25, u * .25 - w * .25, -w * .25]); I = P + n; m.wall(P, 4.0, 5.4, "conc"); m.wall(I, 4.0, 5.4, "conc"); m.quads(line3(P, 5.4), line3(I, 5.4), "conc"); m.quads(line3(P, 4.0), line3(I, 4.0), "conc"); m.wall(lerp(P, I, .5), 5.4, 5.78, "mk_glass")
    # the bare wall beyond the stair
    m.slab([p(17.8, 2.65), p(27.4, 2.65), p(27.4, 2.95), p(17.8, 2.95)], -.05, 5.95, "conc")
    if sg > 0:
        o = p(24.3, 2.96); f = lambda q, t: np.array([at3(o + u * (x - 183) * .0045 + w * t, 4.92 - (y - 13) * .0045) for x, y in q])
        for O, t in ((ARMS, .05), (SHIELD, .09)):
            T = earclip(O); X = f(T.reshape(-1, 2), t).reshape(-1, 3, 3); m.add("mk_bronze" if O is ARMS else "steel_dark", X); m.quads(f(O + O[:1], 0), f(O + O[:1], t), "mk_bronze")


def bradman(k):
    t = BR; b0, b1 = t["b0"], t["b1"]; m = Part(k, "bradman"); R, run, rise = rows(t); dp = t["d0"] + RACE_ROWS * run; out = RACE_W + RACE_T
    # the rows, cut out over the two races and under the three players' shelters
    tb = lambda b, w, d: b + race_w(b, w, d); cuts = [(r, out) for r in RACE]
    for kk in range(t["n"]):
        d, y = R[kk]; dm = d + run / 2; seg = [b0] + ([x for r, w in cuts for x in (tb(r, -w, dm), tb(r, w, dm))] if kk < RACE_ROWS else []) + [b1]
        for a, b in zip(seg[::2], seg[1::2]):
            if kk < 3: inner = [s for s in SHELTER if a - .5 < s[0] and s[1] < b + .5]
            else: inner = []
            pts = [a] + [x for s in inner for x in s[:2]] + [b]
            for p, q in zip(pts[::2], pts[1::2]):
                if q - p > .05: bs = arc(p, q); m.ring(bs, (d, y - rise), (d, y), "riser"); m.ring(bs, (d, y), (d + run, y), "tread")
    for a, b, d0, d1 in SHELTER:          # the benches: level floor, a wall behind and at the ends, a bench, the blue roof on posts
        bs = arc(a, b); dw = t["d0"] + 3 * run; m.ring(bs, (.3, .02), (dw, .02), "concourse"); m.ring(bs, (dw, 0), (dw, R[3][1]), "steel_dark"); m.ring(bs, (dw - .02, R[3][1]), (dw - .02, 2.0), "steel_dark")
        for x in (a, b): m.sec(x, [(d0 + .2, 0), (dw, 0), (dw, 2.05), (d0 + .2, 2.15)], "steel_dark")
        m.ring(bs, (dw - .9, .45), (dw - .35, .45), "steel_galv"); m.ring(bs, (dw - .9, .02), (dw - .9, .45), "steel_dark"); m.ring(bs, (d0, 2.32), (d1, 2.12), "mk_shelter"); m.ring(bs, (d0, 2.2), (d1, 2.0), "steel_dark"); m.ring(bs, (d0, 2.2), (d0, 2.32), "steel_white"); m.ring(bs, (d1, 2.0), (d1, 2.12), "steel_white")
        for x in (a, b): m.sec(x, [(d0, 2.2), (d1, 2.0), (d1, 2.12), (d0, 2.32)], "steel_white")
        for x in along(a, b, d0 + .1, 3.0): m.bar(Q(x, d0 + .12, .02), Q(x, d0 + .12, 2.2), .07, "steel_white")
    for a, b in zip([b0] + [s[1] for s in SHELTER], [s[0] for s in SHELTER] + [b1]): m.ring(arc(a, b), (.3, .02), (t["d0"], .02), "concourse")
    # the races: level from the field's edge, concrete walls standing 0.95 m over the rows each side, in under the last four rows
    for r in RACE:
        P = lambda w, d, y: Q(tb(r, w, d), d, y); D = np.linspace(.9, dp, 9); m.quads(np.array([P(-RACE_W, d, .03) for d in (.3, 6, 12, 17.5)]), np.array([P(RACE_W, d, .03) for d in (.3, 6, 12, 17.5)]), "path")
        for s in (-1, 1):
            hi = lambda d: max(1.0, rake(d) + .95); i, o = s * RACE_W, s * out; m.quads(np.array([P(i, d, 0) for d in D]), np.array([P(i, d, hi(d)) for d in D]), "plinth"); m.quads(np.array([P(o, d, 0) for d in D]), np.array([P(o, d, hi(d)) for d in D]), "plinth")
            m.quads(np.array([P(i, d, hi(d)) for d in D]), np.array([P(o, d, hi(d)) for d in D]), "conc"); m.face([P(i, D[0], 0), P(o, D[0], 0), P(o, D[0], hi(D[0])), P(i, D[0], hi(D[0]))], "conc")
            m.quads(np.array([P(i, d, 0) for d in (dp, 17.5)]), np.array([P(i, d, 2.5) for d in (dp, 17.5)]), "conc_dk")
        top = rake(dp) + .95; hp = dp - .3; m.face([P(-out, hp, 2.45), P(out, hp, 2.45), P(out, hp, top), P(-out, hp, top)], "plinth"); m.face([P(-out, hp, top), P(out, hp, top), P(out, dp, top), P(-out, dp, top)], "conc"); m.face([P(-out, dp, top), P(out, dp, top), P(out, dp, rake(dp) - .1), P(-out, dp, rake(dp) - .1)], "plinth")
        for w in (-out, out): m.face([P(w, hp, 2.45), P(w, dp, 2.45), P(w, dp, top), P(w, hp, top)], "plinth")
        m.face([P(-out, hp, 2.45), P(out, hp, 2.45), P(out, 17.5, 2.45), P(-out, 17.5, 2.45)], "conc_dk"); m.face([P(-out, 17.5, 0), P(out, 17.5, 0), P(out, 17.5, 2.45), P(-out, 17.5, 2.45)], "steel_dark")
    # aisles: half steps, and the raked end walls
    for c, *_ in BR_AISLES:
        w = race_w(c, AISLE / 2, 8)
        for kk in range(1, t["n"]):
            if kk < 4 and any(s[0] < c < s[1] for s in SHELTER): continue
            d, y = R[kk]; e, h = d - run * .45, y - rise / 2; m.face([Q(c - w, e, h), Q(c + w, e, h), Q(c + w, d, h), Q(c - w, d, h)], "tread"); m.face([Q(c - w, e, y - rise), Q(c + w, e, y - rise), Q(c + w, e, h), Q(c - w, e, h)], "riser")
    for b, s, low_mat in ((b0, -1, "mk_brick"), (b1, 1, "conc")):
        o = b + s * race_w(b, .28, 8); D = [t["d0"] - .3, t["d1"], t["face"] + .3]; top = [1.15, rake(t["d1"]) - rise + 1.0, rake(t["d1"]) - rise + 1.0]
        for x, mm in ((b, "plinth"), (o, "plinth")): m.sec(x, [(D[0], top[0] - 1.05), (D[1], top[1] - 1.5), (D[2], top[2] - 1.5), (D[2], top[2]), (D[1], top[1]), (D[0], top[0])], mm)
        m.sec(o, [(D[0], 0), (D[2], 0), (D[2], top[2] - 1.5), (D[1], top[1] - 1.5), (D[0], top[0] - 1.05)], low_mat)
        for i in (0, 1): m.quads(Q(np.array([b, o]), D[i], top[i]), Q(np.array([b, o]), D[i + 1], top[i + 1]), "conc")
        m.quads(Q(np.array([b, o]), D[0], 0), Q(np.array([b, o]), D[0], top[0]), "conc")
    # behind the last row: the walk, then the glazed boxes (south), the lettered block (middle) and the tall glass hall (north)
    fc, y1 = t["face"], t["y1"]; bs_, bx, by, bz = BRX[0] + .9, 275.4, 282.6, BRX[1] - .9; inn = fc + 5.0; bk = 33.4; m.ring(arc(b0, b1), (t["d1"], y1), (fc + 1.6, y1), "concourse")
    S = arc(bs_, bx); m.ring(S, (fc, y1), (fc, 7.4), "render_white"); m.ring(S, (fc - .3, 8.6), (fc - .3, 10.15), "render_white"); m.ring(S, (fc - .3, 8.6), (fc + .3, 8.6), "render_white"); m.ring(S, (fc - .3, 10.15), (fc + .3, 10.15), "render_white"); m.ring(S, (fc - .06, 7.4), (fc + .3, 7.4), "render_white")
    for y0, y2 in ((7.4, 8.6), (10.15, 11.85)):
        m.ring(S, (fc + .12, y0), (fc + .12, y2), "mk_glass"); m.ring(S, (fc + .3, y0 + .02), (inn, y0 + .02), "conc_dk"); m.ring(S, (inn, y0), (inn, y2 + .4), "mk_board")
        for x in along(bs_, bx, fc, 1.9): m.bar(Q(x, fc + .1, y0), Q(x, fc + .1, y2), .07, "steel_galv")
    m.ring(S, (fc, 11.85), (fc, 12.2), "steel_dark"); m.ring(S, (fc + .3, 8.62), (inn, 8.62), "mk_lining")
    M = arc(bx, by); m.ring(M, (fc - .55, 7.3), (fc - .55, 8.9), "render_white"); m.ring(M, (fc - .55, 8.9), (fc + .2, 8.9), "render_white"); m.ring(M, (fc - .55, 7.3), (fc + 1.6, 7.3), "render_white")
    for b in (bx, by): m.sec(b, [(fc - .55, 7.3), (fc + .3, 7.3), (fc + .3, 8.9), (fc - .55, 8.9)], "render_white"); m.sec(b, [(fc - .1, 8.9), (fc + .2, 8.9), (fc + .2, 12.0), (fc - .1, 12.0)], "render_white")
    m.ring(M, (fc, 8.9), (fc, 11.85), "mk_glass"); m.ring(M, (fc + 1.6, y1), (fc + 1.6, 7.3), "mk_glass"); m.ring(M, (inn, y1), (inn, 8.92), "mk_board"); m.ring(M, (inn, 8.92), (inn, 12.2), "conc_dk"); m.ring(M, (fc + .2, 8.92), (inn, 8.92), "conc_dk"); m.ring(M, (fc + 1.6, y1 + .01), (inn, y1 + .01), "conc_dk")
    for x in along(bx, by, fc, 1.75): m.bar(Q(x, fc - .02, 8.9), Q(x, fc - .02, 11.85), .08, "steel_white"); m.bar(Q(x, fc + 1.58, y1), Q(x, fc + 1.58, 7.3), .07, "steel_dark")
    for x in along(bx, by, fc, 4.0): m.rod(Q(x, fc - .3, y1), Q(x, fc - .3, 7.3), .11, "steel_white")
    s0, s1 = 277.0, 281.0; sign(m, off(s0, fc - .57), off(s1, fc - .57), 7.75, 8.25, "bradman")
    N = arc(by, bz); m.ring(N, (fc, y1), (fc, 11.95), "mk_glass"); m.ring(N, (24.0, y1), (24.0, 12.0), "conc_dk"); m.ring(N, (fc, y1 + .01), (24.0, y1 + .01), "concourse")
    for x in along(by, bz, fc, 1.7): m.bar(Q(x, fc, y1), Q(x, fc, 11.95), .07, "mk_green", .14)
    for y in (7.3, 9.6): m.ring(N, (fc - .03, y), (fc - .03, y + .07), "mk_green")
    # the building behind (January 2026_10, from the south-west): a cream wall, a band of bare concrete, dark windows, then two floors of glass behind louvre screens, a screen between each two posts
    W = arc(bs_, bz); lo, hi = 4.2, 4.85; full = ring_len(bs_, bz, bk + .35); nb = int(round((full - 1.56) / 2.4)); at = lambda t: ring_at(bs_, bk + .35, t); posts = np.array([at(t) for t in np.linspace(.78, full - .78, nb + 1)]); half = np.sort(np.r_[posts, (posts[:-1] + posts[1:]) / 2])
    m.ring(np.r_[at(3.4), posts[2:-2], at(full - 3.4)], (bk, -.05), (bk, lo), "render_cream"); U = np.r_[at(3.05), posts[2:-2], at(full - 3.05)]
    for q, r, mat in (((bk + .35, lo), (bk + .35, hi), "conc"), ((bk + .35, lo), (bk, lo), "conc_dk"), ((bk + .35, hi), (bk, hi), "conc")): m.ring(U, q, r, mat)
    m.ring(posts, (bk, hi), (bk, 5.88), "glass_dark"); m.ring(posts[:2], (bk + .012, hi + .03), (bk + .012, 5.85), "mk_board"); m.ring(posts, (bk, 5.88), (bk, 5.98), "steel_dark"); m.ring(posts, (bk, 5.98), (bk, 11.0), "glass_dark"); m.ring(W, (bk, 11.0), (bk, float(SOFFIT(bk)) + .02), "mk_lining")
    for x in half: m.bar(Q(x, bk + .02, hi), Q(x, bk + .02, 5.9), .055, "steel_galv"); m.bar(Q(x, bk + .02, 5.98), Q(x, bk + .02, 11.0), .05, "mk_board")
    for y in (7.63, 10.36): m.ring(posts, (bk + .03, y - .03), (bk + .03, y + .03), "mk_board")
    for q, r, mat in (((bk + .5, 5.98), (bk + .5, 6.07), "mk_slat"), ((bk, 5.98), (bk + .5, 5.98), "steel_dark"), ((bk + .42, 6.07), (bk + .5, 6.07), "mk_slat"), ((bk + .5, 10.88), (bk + .5, 10.96), "mk_slat"), ((bk + .4, 10.88), (bk + .5, 10.88), "mk_slat"), ((bk + .4, 10.96), (bk + .5, 10.96), "mk_slat")): m.ring(posts, q, r, mat)
    for y in 6.11 + .1375 * np.arange(35): m.ring(posts, (bk + .49, y), (bk + .42, y + .08), "mk_slat")
    for x in posts: m.bar(Q(x, bk + .47, 5.98), Q(x, bk + .47, 10.98), .18, "steel_galv"); m.bar(Q(x, bk + .47, 10.98), Q(x, bk + .47, float(SOFFIT(bk + .47)) + .02), .1, "steel_galv"); m.bar(Q(x, bk + .43, 4.66), Q(x, bk + .43, 5.98), .11, "steel_galv")
    for c0, c1, s in ((bs_, posts[0], 1), (posts[-1], bz, 0)):          # the glass corners: a floor's depth of grey panel between two panes
        z = np.array([c0, c1])
        for q, r, mat in ((hi, 7.7, "glass_dark"), (7.7, 8.18, "mk_slat"), (8.18, 11.0, "glass_dark")): m.ring(z, (bk, q), (bk, r), mat)
        for q in (7.7, 8.18, 10.97): m.ring(z, (bk + .025, q - .03), (bk + .025, q + .03), "steel_galv")
        for x in [c1 if s else c0] + ([] if s else [(c0 + c1) / 2]): m.bar(Q(x, bk + .01, hi), Q(x, bk + .01, 11.0), .06, "steel_galv")
    for b, sg in ((bs_, -1), (bz, 1)): bradman_end(m, b, sg, lo, hi)
    # the roof: one white plane falling to the back, a thin front edge, a lined underside with tapering rafters
    m = Part(k, "bradman_roof"); bs = arc(BRX[0] - .1, BRX[1] + .1); f, bb = 10.9, 35.1; top = lambda d: 13.0 - 1.5 * (d - f) / (bb - f); m.ring(bs, (f, 13.0), (bb, top(bb)), "roof_white"); m.ring(bs, (f, 12.78), (f, 13.0), "steel_galv"); m.ring(bs, (f, 12.78), (fc, 12.2), "mk_lining"); m.ring(bs, (fc, 12.2), (bb, float(SOFFIT(bb))), "mk_lining"); m.ring(bs, (bb, float(SOFFIT(bb))), (bb, top(bb)), "steel_galv")
    eb = arc(BRX[0] + .12, BRX[1] - .12)
    for q, r in (((bb - .05, 11.12), (bb - .05, 11.42)), ((bb - .05, 11.12), (bb - .17, 11.12)), ((bb - .17, 11.12), (bb - .17, 11.42))): m.ring(eb, q, r, "steel_dark")          # the dark gutter beam under the back edge
    for b in (bs[0], bs[-1]): m.sec(b, [(f, 12.78), (fc, 12.2), (bb, float(SOFFIT(bb))), (bb, top(bb)), (f, 13.0)], "steel_galv")
    for x in along(BRX[0] + .8, BRX[1] - .8, f, 5.6):
        w = race_w(x, .1, 13); m.quads(Q(np.array([x - w, x + w]), f + .5, 12.62), Q(np.array([x - w, x + w]), fc, 11.75), "mk_green")
        for s in (-w, w): m.face([Q(x + s, f + .5, 12.62), Q(x + s, fc, 11.75), Q(x + s, fc, 12.25), Q(x + s, f + .5, 12.75)], "mk_green")
    for x, z, a, b, h in ((-91.7, -20.4, 1.0, 1.0, .9), (-94.1, -17.2, 1.7, 1.7, .9), (-96.6, -18.6, 1.7, 1.4, 1.0), (-92.2, 10.0, .8, .8, .6)):          # the fans on the deck
        d = bd(x, z)[1]; m.box([x - .9, top(d) + h / 2 - .1, z], [a / 2, 0, 0], [0, h / 2, 0], [0, 0, b / 2], "plant")


# the Bradman's aisles, off the aerial; the photo of it empty has them in the same places
BR_AISLES = [aw(b) for b in (267.3, 275.8, 284.45, 292.8)]


# ---------------------------------------------------------------- the media centre over the southern seats
class Line:
    """a plan line by metres along it: at(s), and n(s) the unit normal to the right of its run (for a line running east, south)"""
    def __init__(s, P): s.P = np.asarray(P, float); s.s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(s.P, axis=0), axis=1))]; s.len = float(s.s[-1])
    def at(s, t): return np.stack([np.interp(t, s.s, s.P[:, i]) for i in (0, 1)], -1)
    def n(s, t): d = s.at(np.minimum(t + .3, s.len)) - s.at(np.maximum(np.asarray(t) - .3, 0)); d = d / np.linalg.norm(d, axis=-1, keepdims=True); return np.stack([-d[..., 1], d[..., 0]], -1)
    def sub(s, a, b, inset=0.0, every=1.6): t = np.linspace(a, b, max(1, int(round((b - a) / every))) + 1); return s.at(t) + s.n(t) * inset
    def moved(s, inset, every=1.2): return Line(s.sub(0, s.len, inset, every))


def front(P): P = np.asarray(P, float); c = np.polyfit(P[:, 0], P[:, 1], 4); x = np.linspace(P[0, 0], P[-1, 0], 25); return Line(np.c_[x, np.polyval(c, x)])
UPF, LOF = front([(-23.4, 101.7), (-15.5, 104), (-6.5, 105.2), (3.5, 105.3), (13.2, 104.5)]), front([(-23.6, 102.8), (-15.6, 105.2), (-6.5, 106.5), (3.5, 106.6), (13.88, 105.93)])
E_END, W_END = np.array([(13.2, 104.5), (14.0, 108.3)]), np.array([(-24.52, 104.9), (-23.4, 101.7)])
DECK = Line(curve([(14.0, 108.3), (15.0, 108.5), (15.6, 109.4), (16.0, 112), (16.1, 114.4), (15.5, 115.5), (13.5, 116.5), (3.5, 118.0), (-3.5, 119.5), (-9.5, 120.2), (-15.5, 119.5), (-19.5, 117.8), (-23.5, 115), (-26.0, 112.5), (-26.6, 110), (-25.7, 105.8), (-24.52, 104.9)]))          # the white roof's edge, east end round the back to the west end
UPPER = DECK.moved(-.55 if ((DECK.at(25.) + DECK.n(25.) - [-5, 110]) ** 2).sum() < ((DECK.at(25.) - [-5, 110]) ** 2).sum() else .55)          # the boards of the upper drum stand out from it
MIDDLE = Line(curve([(14.5, 110.0), (16.8, 110.4), (18.3, 112), (18.9, 114.3), (18.5, 116.6), (17.0, 118.9), (14.5, 120.6), (10, 121.7), (2.5, 121.9), (-3.0, 121.4), (-10, 121.2), (-17.5, 120.4), (-23.3, 119.2), (-27.3, 117.2), (-29.5, 114.4), (-30.0, 111.6), (-29.0, 108.8), (-27.4, 106.9), (-25.6, 105.8)]))          # the wide drum with the terrace on it
LOWER = MIDDLE.moved(-.8 if MIDDLE.n(5.)[0] > 0 else .8)          # the drum under it, 0.8 m in


def battens(m, L, s0, s1, y0, y1, step=.29, posts=2.4):
    """brown boards on edge round a drum, 0.29 m apart, on dark posts just inside"""
    P = L.sub(s0, s1, 0, 1.5); n = normals(P); inn = np.sign(((np.array([-5., 112.]) - P) * n).sum(1).mean()); Q0, Q1 = P, P + n * inn * .13
    for y in np.arange(y0, y1 - .02, step):
        a, b = line3(Q0, y), line3(Q0, y + .07); c, d = line3(Q1, y), line3(Q1, y + .07); m.quads(a, b, "mk_batten"); m.quads(b, d, "mk_batten"); m.quads(a, c, "mk_batten")
    for t in np.linspace(s0, s1, max(1, int(round((s1 - s0) / posts))) + 1): p = L.at(t) + L.n(t) * inn * .2; m.bar(at3(p, y0 - .05), at3(p, y1), .09, "steel_dark")


def media(k):
    m = Part(k, "media_centre"); band = lambda L, a, b, y0, y1, mat, ins=0.0: m.wall(L.sub(a, b, ins), y0, y1, mat); flatb = lambda L, a, b, i0, i1, y, mat: m.quads(line3(L.sub(a, b, i0), y), line3(L.sub(a, b, i1), y), mat)
    U, O = UPF, LOF; nU, nO = U.len, O.len
    # solid bands of the front and the two end walls; a band's top and foot are closed back to the glass
    band(U, 0, nU, 17.65, 20.4, "mk_clad"); band(U, 0, nU, 13.2, 15.05, "mk_clad"); band(O, 0, nO, 12.7, 13.2, "mk_clad"); band(O, 0, nO, 9.1, 10.95, "mk_clad")
    for y, L in ((17.65, U), (15.05, U), (12.7, O), (10.95, O)): flatb(L, 0, L.len, 0, .45, y, "mk_clad")
    m.quads(line3(U.sub(0, nU), 13.2), line3(O.at(np.linspace(0, nO, len(U.sub(0, nU)))), 13.2), "mk_clad")
    q, r = U.sub(2.1, 19.3), U.sub(2.1, 19.3, -.28); m.quads(line3(q, 14.0), line3(r, 14.0), "steel_dark"); m.quads(line3(q, 14.08), line3(r, 14.08), "steel_dark"); m.quads(line3(r, 14.0), line3(r, 14.08), "steel_dark")          # the thin ledge below the balcony
    # the raking end windows: (wall line from the front corner back, storey, back edge at the head and at the sill)
    lowE, lowW = np.array([(13.88, 105.93), (14.5, 110.0)]), np.array([(-23.6, 102.8), (-25.6, 105.8)])
    for W, y0, y1, bt, bb, z0, z1 in ((E_END, 15.05, 17.65, 2.26, 3.2, 13.2, 20.4), (W_END[::-1], 15.05, 17.65, 1.5, 2.25, 13.2, 20.4), (lowE, 10.95, 12.7, 2.05, 2.55, 9.1, 13.2), (lowW, 10.95, 12.7, 2.05, 2.6, 9.1, 13.2)):
        a, b = W; u = (b - a) / np.linalg.norm(b - a); F = np.linalg.norm(b - a); g = lambda s, y: at3(a + u * s, y); m.face([g(0, z0), g(F, z0), g(F, y0), g(0, y0)], "mk_clad"); m.face([g(0, y1), g(F, y1), g(F, z1), g(0, z1)], "mk_clad")
        m.face([g(bb, y0), g(F, y0), g(F, y1), g(bt, y1)], "mk_clad"); m.face([g(.03, y0), g(bb, y0), g(bt, y1), g(.03, y1)], "mk_paneglass"); e = np.array([u[1], -u[0]]) * .3; e = -e if ((a + e - [-5, 110]) ** 2).sum() > ((a - e - [-5, 110]) ** 2).sum() else e
        m.face([g(bb, y0), g(bt, y1), g(bt, y1) + at3(e, 0), g(bb, y0) + at3(e, 0)], "steel_dark"); m.bar(g(.03, y0), g(.03, y1), .05, "steel_galv")
    # the upper floor: a glass box at the west end, an open balcony with its rail, a dark way in, then glass to the east end
    def glazed(L, a, b, y0, y1, ins=.1, every=1.45):
        band(L, a, b, y0, y1, "mk_paneglass", ins)
        for t in np.linspace(a, b, max(1, int(round((b - a) / every))) + 1): p = L.at(t) + L.n(t) * (ins + .03); m.bar(at3(p, y0), at3(p, y1), .035, "steel_dark", .06)
    for L, a, b in ((U, 0, 4.8), (U, 16.7, nU), (O, 0, nO)): y0, y1 = (15.05, 17.65) if L is U else (10.95, 12.7); glazed(L, a, b, y0, y1)
    for t in (4.8, 13.9, 16.7): p, n = U.at(t), U.n(t); m.face([at3(p + n * .1, 15.05), at3(p + n * 2.4, 15.05), at3(p + n * 2.4, 17.65), at3(p + n * .1, 17.65)], "mk_glass" if t < 10 else "mk_clad")
    glazed(U, 4.8, 13.9, 15.05, 17.65, 2.4); band(U, 13.9, 16.7, 15.05, 17.65, "steel_dark", 2.4); band(U, 4.8, 13.9, 15.05, 16.05, "mk_glass", .12); P = U.sub(4.8, 13.9, .14)
    for y in (16.1, 15.75): 
        for p, r in zip(P[:-1], P[1:]): m.bar(at3(p, y), at3(r, y), .05, "steel_dark")
    for p in P: m.bar(at3(p, 15.05), at3(p, 16.1), .05, "steel_dark")
    # inside both floors: floor, ceiling, back wall, the white desks in groups and the glass screens before them
    for L, y0, y1 in ((U, 15.05, 17.65), (O, 10.95, 12.7)):
        e = L.len; flatb(L, .2, e - .2, .1, 6.0, y0 + .02, "conc_dk"); flatb(L, .2, e - .2, .1, 6.0, y1 - .02, "mk_lining"); ends = np.linspace(.2, e - .2, 9)
        for i, (a, b) in enumerate(zip(ends, ends[1:])): band(L, a, b, y0, y1, ("mk_board", "bronze_wall", "mk_panel", "mk_board")[i % 4], 5.9)
        for i, a in enumerate(np.arange(1.2, e - 2.4, 1.62)):
            if i % 5 == 4 or (L is U and 3.4 < a < 16.8): continue
            band(L, a, a + 1.4, y0, y0 + .82, "mk_desk", .75); flatb(L, a, a + 1.4, .75, 1.35, y0 + .82, "mk_desk")
    # the sunshade under the roof, on small arms
    SS = np.array([(-25, 97.8), (-16.5, 100), (-11.5, 101), (-1.5, 101.8), (8.5, 101.5), (16, 100.3)]); inner = U.at(np.array([0, 8.1, 13.0, 23.0, 32.6, nU])); quad = [np.array([SS[i], SS[i + 1], inner[i + 1], inner[i]]) for i in range(5)] + [np.array([(16, 100.3), (17, 106.7), (13.68, 106.7), (13.2, 104.5)]), np.array([(-23.4, 101.7), (-24.3, 104.3), (-27.5, 103.5), (-25, 97.8)])]
    for P in quad: m.flat(P, 19.36, "roof_grey"); m.flat(P, 19.27, "steel_dark")
    rim = np.r_[[(-24.3, 104.3), (-27.5, 103.5)], SS, [(17, 106.7), (13.68, 106.7)]]; m.wall(rim, 19.27, 19.36, "steel_dark")
    for t in np.arange(1.0, nU, 2.4): p, n = U.at(t), U.n(t); m.bar(at3(p, 19.2), at3(p - n * 3.2, 19.24), .06, "steel_dark", .1)
    # the roof: white, a dark upright edge; the drums of brown boards round the ends and the back
    R = np.r_[U.sub(0, nU), DECK.sub(0, DECK.len, 0, 1.2)]; m.flat(R, 20.38, "roof_white"); e = UPPER.sub(0, UPPER.len, 0, 1.2); m.wall(e, 19.75, 20.42, "steel_dark"); f = DECK.at(np.linspace(0, DECK.len, len(e))); m.quads(line3(e, 20.42), line3(f, 20.42), "steel_dark"); m.wall(f, 20.3, 20.42, "steel_dark")
    ins = np.sign(((np.array([-5., 112.]) - UPPER.at(20.)) @ UPPER.n(20.))); body = UPPER.sub(0, UPPER.len, ins * .55, 1.4); m.wall(body, 13.95, 20.3, "mk_clad"); m.flat(np.r_[U.sub(0, nU), body], 13.95, "steel_dark"); m.wall(DECK.sub(8.0, DECK.len, 0, 1.4), 9.1, 13.95, "mk_clad"); battens(m, UPPER, 0, UPPER.len, 14.05, 19.75)
    battens(m, MIDDLE, 0, MIDDLE.len, 10.35, 16.2); P = MIDDLE.sub(0, MIDDLE.len, 0, 1.5)
    for p, q in zip(P[:-1], P[1:]): m.bar(at3(p, 16.8), at3(q, 16.8), .07, "mk_batten")
    for p in P: m.bar(at3(p, 16.1), at3(p, 16.8), .05, "mk_batten")
    ii = ins * np.sign(MIDDLE.n(25.) @ UPPER.n(25.)); half = MIDDLE.len * .56; m.wall(MIDDLE.sub(1.2, half, ii * .55, 1.5), 10.35, 14.75, "mk_clad"); m.wall(MIDDLE.sub(.6, MIDDLE.len - .5, ii * .3, 1.5), 15.0, 16.15, "steel_dark")
    n = max(len(P), 40); up = UPPER.at(np.linspace(0, UPPER.len, n)); mt = np.linspace(0, MIDDLE.len, n); mid = MIDDLE.at(mt) + MIDDLE.n(mt) * ii * .25; lowi = LOWER.at(np.linspace(0, LOWER.len, n))
    for y0, y1, mat in ((14.75, 15.0, "path"), (10.05, 10.35, "conc_dk")):          # the terrace and the floor under it
        m.quads(line3(up + (np.array([-5., 112.]) - up) * .05, y1), line3(mid, y1), mat); m.quads(line3(up + (np.array([-5., 112.]) - up) * .05, y0), line3(mid, y0), "steel_dark"); m.quads(line3(mid, y0), line3(mid, y1), "steel_dark")
    c = [(-3.9, 120.8), (1.6, 121.2), (6.6, 121.3), (11.6, 120.9), (14.6, 119.8), (16.6, 118), (17.2, 116), (16.6, 112.5), (14.5, 112.5), (13.5, 116), (3.5, 117.6), (-3.5, 119.2)]; m.slab(c, 18.75, 18.9, "steel_white", "roof_white", "mk_lining")          # the white canopy over the south-east terrace
    for x, z in ((16.7, 117.3), (12.5, 120.4), (6.6, 121.0), (1.6, 120.8)): m.rod(at3((x, z), 15), at3((x, z), 18.75), .07, "steel_dark")
    for x, z in ((-29.2, 111.6), (-27.6, 115.2)): m.rod(at3((x, z), 15), at3((x, z), 15.75), .5, "plant", n=12)
    battens(m, LOWER, 3.2, LOWER.len - 2.6, 5.45, 10.05); m.wall(LOWER.sub(3.4, LOWER.len * .56, ii * .5, 1.5), 5.45, 10.05, "mk_clad"); core = UPPER.sub(0, UPPER.len, ins * 1.0, 1.4)
    # under it: a dark wall behind the last row's walk, the building's core down to the ground, the posts under the drums
    U5 = O.sub(0, nO, 5.0, 1.6); m.wall(U5, 0, 9.1, "mk_clad"); m.wall(core, -.05, 9.1, "mk_clad"); m.wall(np.array([U5[0], core[-1]]), 0, 9.1, "mk_clad"); m.wall(np.array([U5[-1], core[0]]), 0, 9.1, "mk_clad")
    m.quads(line3(O.sub(0, nO, 0, 1.6), 9.1), line3(U5, 9.1), "steel_dark"); m.wall(np.array([(13.88, 105.93), (14.5, 110.0), core[0]]), 9.0, 9.1, "mk_clad")
    for t in (6.3, 14.2, 21.0, 28.5): a, b = O.at(t) + O.n(t) * 4.9, O.at(t + 2.6) + O.n(t + 2.6) * 4.9; m.face([at3(a, 5.3), at3(b, 5.3), at3(b, 7.9), at3(a, 7.9)], "steel_dark")
    fl = arc(175.35, 196.55); pp = Q(fl, np.full(len(fl), TIER["d1"] + .75), TIER["y1"]); m.quads(pp, line3(O.at(np.interp(fl, [175.35, 196.55], [nO, 0])) + O.n(np.interp(fl, [175.35, 196.55], [nO, 0])) * 5.0, TIER["y1"]), "conc_dk")
    for t in np.linspace(5, LOWER.len - 4, 11): p = LOWER.at(t); m.bar(at3(p, 0), at3(p, 5.5), .16, "steel_dark")
    # the two rows of windows in the back wall's west part, seen between the boards
    for y0, y1 in ((10.9, 13.6), (6.0, 8.8)):
        for t in np.arange(UPPER.len - 24, UPPER.len - 9, 2.5): a, b = (UPPER.at(q) + UPPER.n(q) * ins * (.5 if y0 > 9 else .95) for q in (t, t + 2.1)); m.face([at3(a, y0), at3(b, y0), at3(b, y1), at3(a, y1)], "win_dark"); [m.bar(at3(lerp(a, b, f), y0), at3(lerp(a, b, f), y1), .06, "steel_white") for f in (0, .5, 1)]
    # the way down behind the last row at the east end, under the drum
    b0, b1, d0, n = 174.05, 175.25, TIER["d1"] + .75, 22; w = .28; g = Gb(174.6, 26.); y = lambda i: g + (TIER["y1"] - g) * (1 - i / n); B = np.array([b0, b1])
    for i in range(n): m.ring(B, (d0 + i * w, y(i)), (d0 + i * w, y(i + 1)), "riser"); m.ring(B, (d0 + i * w, y(i + 1)), (d0 + (i + 1) * w, y(i + 1)), "tread")
    for b in B: m.sec(b, [(d0, 0), (d0 + n * w, 0), (d0 + n * w, g + .15), (d0, y(0))], "conc_dk"); m.rail(Q(np.full(2, b), np.array([d0, d0 + n * w]), np.array([y(0), g + .05])), 1.0, bars=0)


# ---------------------------------------------------------------- the east: the grass bank, its walk and picket fence, the three Hill Stands
def walk_y(b): return np.interp(b, [57, 110, 133.7], [1.1, 1.1, 1.4])
HILL = {1: ((89.0, 24.0), (80.5, 48.7), (89.6, 51.4), (97.3, 26.5), (4.9, 5.1)), 2: ((79.5, 50.5), (65.5, 72.0), (73.1, 76.9), (87.6, 54.5), (5.1, 5.1)), 3: ((64.2, 73.8), (45.3, 90.5), (50.6, 97.0), (69.6, 80.0), (5.3, 4.1))}          # front left, front right, back right, back left as the field sees them; metres from each end to a stair's middle
H_Y0, H_Y1, H_N, H_RUN, H_D = 2.5, 6.2, 10, .883, 9.1          # first and last tread, rows, a tread's depth, the whole depth (January 2026, the south-east end square on, and the aerial)
SLAB = 2.1                                                      # the terrace they stand on


def hframe(i):
    fl, fr, br, bl, st = HILL[i]; fl, fr, br, bl = map(np.array, (fl, fr, br, bl)); L = np.linalg.norm(fr - fl); u = (fr - fl) / L; w = np.array([-u[1], u[0]]); w = w if (bl - fl) @ w > 0 else -w
    return fl, u, w, L, H_D, (st[0], L - st[1]), lambda s, t: fl + u * s + w * t


def hill(k):
    m = Part(k, "hill_stands"); run, t0 = H_RUN, .15
    for i in HILL:
        o, u, w, L, D, st, at = hframe(i); rise = (H_Y1 - H_Y0) / (H_N - 1); base = SLAB; F = lambda s, t, y: at3(at(s, t), y); hw = 1.0
        for r in range(H_N):
            t, y = t0 + r * run, H_Y0 + r * rise; m.face([F(0, t, y - rise if r else base), F(L, t, y - rise if r else base), F(L, t, y), F(0, t, y)], "steel_dark" if r == 0 else "riser"); m.face([F(0, t, y), F(L, t, y), F(L, t + run, y), F(0, t + run, y)], "steel_galv")
            for c in st:          # half steps up the two stairs, bright metal
                if r: m.box(at3(at(c, t - run * .24), y - rise * .75), at3(u * hw, 0), [0, rise * .25, 0], at3(w * run * .24, 0), "steel_galv")
        for c in st: m.box(at3(at(c, t0 - .17), base + .1), at3(u * hw, 0), [0, .1, 0], at3(w * .17, 0), "steel_galv")
        for a, b in ((0, st[0] - 1.0), (st[1] + 1.0, L)):          # no seats in the front row of the end bays: a dark platform there
            m.box(at3(at((a + b) / 2, .43), H_Y0 + .03), at3(u * (b - a) / 2, 0), [0, .03, 0], at3(w * .6, 0), "steel_dark"); m.rail([F(a, -.12, H_Y0), F(b, -.12, H_Y0)], 1.0, every=2.0)
        # the ends: sheeting under the steps, a barred rail stepping up; the back: panels, the band with the oval's name between two pale bays, bright sheet over it, the rail
        for s in (0, L):
            for r in range(H_N): t = t0 + r * run; y = H_Y0 + r * rise; m.face([F(s, t, base - .1), F(s, t + run, base - .1), F(s, t + run, y), F(s, t, y)], "mk_beige")
            for r in range(0, H_N, 2): t = t0 + r * run; y = H_Y0 + min(r + 1, H_N - 1) * rise; m.rail([F(s, t, y), F(s, min(t + 2 * run, D), y)], 1.05, every=1.5)
        yb, y1, y2 = 5.05, 6.5, 7.1; n = int(round(L / 2.45)); S = np.linspace(0, L, n + 1); m.face([F(0, D - .12, base), F(L, D - .12, base), F(L, D - .12, H_Y1), F(0, D - .12, H_Y1)], "steel_dark")
        for j, (a, b) in enumerate(zip(S, S[1:])): m.face([F(a, D, base - .1), F(b, D, base - .1), F(b, D, yb), F(a, D, yb)], ("render_white", "mk_panel", "mk_beige")[(j * 2 + i) % 3])
        way = np.array([w[1], -w[0]]) @ u > 0; pp = lambda s: at(s if way else L - s, D + .03)          # read from behind, left to right
        m.face([F(0, D, yb), F(L, D, yb), F(L, D, y2), F(0, D, y2)], "steel_galv"); e = 2.5; q = np.linspace(e, L - e, 4)
        for a, b, name in [(0, e, "hill%d" % i), (L - e, L, "hill%d" % i)] + [(x, y, "band") for x, y in zip(q, q[1:])]: sign(m, pp(a), pp(b), yb, y1, name)
        m.rail([F(0, D, y2), F(L, D, y2)], .7, every=2.45, bars=.12)
        for s in S: m.bar(F(s, D - .06, H_Y1), F(s, D - .06, 7.8), .09, "steel_galv")
    # the bank, the walk along it and the white picket fence behind the walk
    m = Part(k, "east_bank"); b0, b1 = 62.3, 133.7; bs = arc(b0, b1); g = [(.3 + 8.8 * f, .4 + .7 * math.sin(f * math.pi / 2)) for f in np.linspace(0, 1, 7)]
    for a, b in zip(g, g[1:]): m.ring(bs, a, b, "mk_bank")
    m.ring(bs, lambda b: (9.1, 1.1), lambda b: (9.1, walk_y(b)), "kerb"); m.ring(bs, lambda b: (9.1, walk_y(b)), lambda b: (11.35, walk_y(b)), "path")
    m.sec(b0, [(.3, 0), (11.35, 0), (11.35, 1.1), (9.1, 1.1)] + g[::-1][1:], "render_white"); m.sec(b1, [(.3, -.05), (9.3, -.05), (9.3, 1.4), (9.1, 1.1)] + g[::-1][1:], "conc")
    # behind the walk the ground is a terrace at 2.1 m: a low wall of rough blocks along the walk with the white pickets on it, unbroken to the south-east way in
    m.ring(arc(133.7, 157.4), (9.3, 1.4), (11.35, 1.4), "concourse"); PB = arc(69.6, 157.4); m.ring(PB, lambda b: (11.35, walk_y(b)), (11.35, SLAB), "stone"); pick = along(69.6, 157.4, 11.5, .15); pickets(m, pick, off(pick, 11.5), SLAB + .06, SLAB + 1.0)
    for h in (.2, .76): m.ring(PB, (11.53, SLAB + h), (11.53, SLAB + h + .08), "steel_white")
    for b in along(69.6, 157.4, 11.57, 2.4): m.box(at3(off(b, 11.57), SLAB + .5), at3(tan(b) * .05, 0), [0, .52, 0], at3(nrm(b) * .05, 0), "steel_white")
    # the red gravel terrace and its hedge
    T = arc(69.6, 101.7); m.ring(T, (11.35, SLAB), (12.7, SLAB), "path"); m.ring(T, (12.7, SLAB), (24.2, SLAB), "mk_gravel"); m.ring(T, (24.2, SLAB), (24.2, SLAB + .12), "kerb"); m.ring(T, (24.2, SLAB + .12), (27.7, SLAB + .12), "path"); m.ring(T, (27.7, SLAB + .12), (27.7, -.05), "stone"); m.sec(69.6, [(11.35, -.05), (27.7, -.05), (27.7, SLAB + .12), (24.2, SLAB), (11.35, SLAB)], "stone")
    for a, b in ((69.3, 82.3), (84.4, 100.2)): hedgerow(m, off(along(a, b, 26.2, 2.0), 26.2), 2.4, 4.2, SLAB)
    # by the scoreboard the walk is a wide landing, and a paved way climbs from it to the gravel between two low white walls; pickets turn along it (the aerial)
    e = 67.95; m.ring(arc(b0, 69.6), (11.35, 1.1), (12.95, 1.1), "path"); m.ring(arc(b0, e), (12.95, 1.1), (12.95, -.05), "conc"); m.sec(b0, [(11.35, -.05), (12.95, -.05), (12.95, 1.1), (11.35, 1.1)], "conc"); m.rail(Q(arc(b0, e), 12.85, 1.1), 1.05); m.rail(Q(np.full(2, b0), np.array([9.1, 12.9]), 1.1), 1.05)
    d = np.linspace(12.95, 23.4, 12); y = np.minimum(1.1 + (d - 12.95) / 9.0, SLAB); m.quads(Q(np.full(12, e), d, y), Q(np.full(12, 69.6), d, y), "path"); P = off(np.full(12, e), d); P2 = off(np.full(12, e - .12), d); m.wall(P2, -.05, y + .25, "render_white"); m.wall(P, y - .05, y + .25, "render_white"); m.quads(line3(P, y + .25), line3(P2, y + .25), "render_white"); m.rail(line3((P + P2) / 2, y + .25), .85); m.rail(Q(np.array([e, 69.6]), 23.4, SLAB), 1.05); m.wall(off(np.array([e, 69.6]), 23.4), -.05, SLAB, "conc")
    i = np.linspace(11.5, 20.5, 61); p = off(np.full(61, 69.6), i); u = p[-1] - p[0]; u /= np.linalg.norm(u); q = np.maximum(SLAB, 0)
    for h in (.2, .76): m.bar(at3(p[0], q + h), at3(p[-1], q + h), .06, "steel_white")
    for x in p: m.box(at3(x, q + .53), at3(u * .036, 0), [0, .47, 0], at3(np.array([-u[1], u[0]]) * .01, 0), "steel_white")
    # the pipe rails along the walk's edge over the lawn, ten metres each with three between (the aerial)
    s0 = [(62.95, 68.0)]; b = 69.6
    while b < 132: s0.append((b, min(ring_at(b, 9.25, 10.1), 133.2))); b = ring_at(b, 9.25, 13.05)
    for a, b in s0:
        q = along(a, b, 9.25, 2.5); 
        for h in (.5, 1.0):
            L = Q(q, 9.25, [walk_y(x) + h for x in q])
            for v, w in zip(L, L[1:]): m.rod(v, w, .024, "steel_galv", n=6)
        for x in q: y = float(walk_y(x)); m.rod(Q(x, 9.25, y), Q(x, 9.25, y + 1.0), .026, "steel_galv", n=6)
    # four metal tables with their benches on the gravel's edge (the aerial)
    for x, z in ((88.35, -19.7), (89.15, -16.6), (88.9, -11.2), (89.45, -8.8)):
        b = bd(x, z)[0]; u, n = tan(b), nrm(b); c = np.array([x, z])
        for o, h, w in ((0, .74, .36), (-.72, .44, .14), (.72, .44, .14)): m.box(at3(c + n * o, SLAB + h), at3(u * .95, 0), [0, .02, 0], at3(n * w, 0), "steel_galv")
        for g_ in (-.6, .6): m.bar(at3(c + u * g_ - n * .8, SLAB + .4), at3(c + u * g_ + n * .8, SLAB + .4), .05, "steel_galv"); m.bar(at3(c + u * g_, SLAB), at3(c + u * g_, SLAB + .74), .06, "steel_galv"); m.bar(at3(c + u * g_ - n * .4, SLAB + .02), at3(c + u * g_ + n * .4, SLAB + .02), .05, "steel_galv")
    # the paved terrace under the three stands, its outer wall of rough blocks with a rail on it, and the long ramp down to the drive on its outside (the aerial; January 2026, from behind)
    inner, outer = np.array([(91.9, 57.2), (94.8, 50.0), (96.4, 45.0), (98.0, 40.0), (99.3, 35.8)]), np.array([(94.0, 58.0), (97.0, 50.6), (98.8, 45.0), (100.3, 40.0), (101.6, 36.3)])
    A0, AB, A1, B0, B1, R0, R1 = (np.array(p) for p in ((38.5, 92.8), (39.9, 95.3), (43.95, 102.3), (41.2, 93.7), (45.8, 102.35), (41.9, 90.8), (46.1, 97.4))); BM = lerp(B0, B1, .5)          # the two rough walls of the lower ramp, the rail beside the upper one
    edge = np.r_[[B0, B1], off(np.array([154.3, 148.8, 145.6, 142.7, 137.9]), np.array([24.5, 24.0, 24.7, 24.9, 25.9])), [(81.5, 70.2), (86.0, 69.5), (88.5, 67.0), (91.0, 63.5), outer[0]]]; tail = np.r_[inner[-1:], [(99.8, 29.1)], [off(101.7, 25.3)]]
    m.flat(np.r_[off(arc(101.7, 157.4), 11.35), [R0, R1, BM], edge[1:], inner, tail[1:]], SLAB, "mk_path"); m.quads(Q(np.full(2, 101.7), np.array([25.3, 27.7]), -.05), Q(np.full(2, 101.7), np.array([25.3, 27.7]), SLAB + .12), "mk_stone")
    m.wall(edge[1:], -.05, SLAB, "mk_stone"); m.wall(tail, -.05, SLAB, "mk_stone"); m.pipe_rail(line3(edge[1:], SLAB)); m.pipe_rail(line3(tail, SLAB)); m.pipe_rail(line3(inner, SLAB))
    f = np.r_[0, np.cumsum(np.linalg.norm(np.diff((inner + outer) / 2, axis=0), axis=1))]; f /= f[-1]; ry = SLAB + (G(*((inner + outer) / 2)[-1]) - SLAB) * f; m.quads(np.c_[inner[:, 0], ry, inner[:, 1]], np.c_[outer[:, 0], ry, outer[:, 1]], "mk_path"); m.wall(inner, ry, SLAB, "mk_stone"); m.wall(outer, -.05, ry + .02, "mk_stone"); m.pipe_rail(np.c_[outer[:, 0], ry, outer[:, 1]], 1.05)
    # the south-east way in: a near-level path to the walk, and beside it, between two rough walls, a ramp up to the terrace, turning in at its head (January 2026, square on from the road)
    se = np.array([(35.13, 93.74), (39.6, 103.3)]); g, mid = float(G(43., 103.)), 1.68; N0 = off(157.4, 11.35)
    m.flat([se[0], A0, AB, A1, se[1]], lambda x, z: g + (1.4 - g) * np.clip((103.0 - z) / 9.0, 0, 1), "mk_path"); m.flat([off(162.35, 9.3), off(157.4, 9.3), N0, R0, A0, se[0]], 1.4, "concourse")
    m.flat([A0, R0, B0, AB], mid, "mk_path"); t = np.linspace(0, 1, 9)[:, None]; a, b = AB + (A1 - AB) * t, B0 + (B1 - B0) * t; y = mid + (g - mid) * t[:, 0]; m.quads(np.c_[a[:, 0], y, a[:, 1]], np.c_[b[:, 0], y, b[:, 1]], "mk_path")
    a, b = B0 + (BM - B0) * t, R0 + (R1 - R0) * t; y = mid + (SLAB - mid) * t[:, 0]; m.quads(np.c_[a[:, 0], y, a[:, 1]], np.c_[b[:, 0], y, b[:, 1]], "mk_path"); m.wall(b, y - .05, SLAB, "mk_stone")          # it doubles back: the upper ramp, up to the terrace
    def rough(a, b, y0, y1, t=.17, mat="mk_stone"):
        u = (b - a) / np.linalg.norm(b - a); n = np.array([-u[1], u[0]]) * t
        for s in (-1, 1): m.face([at3(a + n * s, 0), at3(b + n * s, 0), at3(b + n * s, y1), at3(a + n * s, y0)], mat)
        for e, y in ((a, y0), (b, y1)): m.face([at3(e - n, 0), at3(e + n, 0), at3(e + n, y), at3(e - n, y)], mat)
        m.face([at3(a - n, y0), at3(a + n, y0), at3(b + n, y1), at3(b - n, y1)], mat)
    rough(A0, AB, 2.25, 2.25); rough(AB, A1, 1.92, 1.92); rough(A0, R0, 2.25, 2.25, .15, "mk_beige"); rough(R0, N0, 2.25, 2.25, .15, "mk_beige"); rough(B0, B1, SLAB, SLAB)
    m.pipe_rail([at3(B0, SLAB), at3(B1, SLAB)]); m.pipe_rail([at3(R0, SLAB), at3(R1, SLAB)], 1.05)
    # the planted bed at the foot of the terrace wall: mulch sloping up to the blocks behind a kerb, and the grey cabinet in it (January 2026_14); the gravel in the terrace's bend (the aerial)
    W = resample(np.r_[edge[3:8], [lerp(edge[7], edge[8], .97)]], 1.2); o = normals(W); o = o if o[0] @ (W[0] - C * [1, -1]) > 0 else -o; f = np.r_[0, np.cumsum(np.linalg.norm(np.diff(W, axis=0), axis=1))]; f /= f[-1]; wd = np.interp(f, [0, .06, .7, 1], [.3, 1.45, 1.3, .16])[:, None]; g = lambda p: G(p[:, 0], p[:, 1]); K, L = W + o * wd, W + o * (wd + .13); h = np.interp(f, [0, .1, .75, 1], [.2, .55, .42, .18])
    m.quads(np.c_[W[:, 0], g(W) + h, W[:, 1]], np.c_[K[:, 0], g(K) + .15, K[:, 1]], "mk_mulch"); m.quads(np.c_[K[:, 0], g(K) + .165, K[:, 1]], np.c_[L[:, 0], g(L) + .165, L[:, 1]], "conc"); m.quads(np.c_[L[:, 0], g(L) + .165, L[:, 1]], np.c_[L[:, 0], g(L) - .1, L[:, 1]], "conc")
    for i in (0, -1): m.face([at3(p, y) for p, y in ((W[i], -.05), (L[i], -.05), (L[i], g(L)[i] + .165), (W[i], g(W)[i] + h[i]))], "conc")
    u = (edge[7] - edge[6]) / np.linalg.norm(edge[7] - edge[6]); m.box(at3((79.3, 74.05), 1.2), at3(u * .3, 0), [0, .83, 0], at3(np.array([-u[1], u[0]]) * .2, 0), "steel_galv"); m.flat([(86.85, 62.0), (89.0, 62.5), (85.85, 68.75), (82.75, 69.3)], SLAB + .015, "mk_gravel")
    # clipped blocks of hedge at the foot of the terrace wall
    for a, b, w, h in (((75.4, 78.9), (74.7, 80.8), 1.9, 3.2), ((76.35, 78.8), (76.85, 78.05), 1.0, 2.85), ((77.05, 77.8), (77.45, 77.2), .68, 1.88), ((78.6, 75.7), (79.0, 75.1), .75, 1.87), ((81.3, 72.6), (82.0, 71.6), 1.5, 1.68), ((71.7, 83.3), (70.4, 84.7), 2.0, 3.3), ((68.7, 86.4), (66.8, 88.5), 2.4, 3.3), ((65.4, 89.3), (64.2, 90.7), 2.0, 3.0)): hedgerow(m, [a, b], w, h)
    for p, name, o in (((46.6, 101.3), "I", (.34, .94)), ((72.0, 79.5), "H", nrm(140.3)), ((89.0, 53.5), "G", nrm(121.2))): pole(m, p, name, SLAB, o)


# ---------------------------------------------------------------- the light towers
MASTS = [(54.0, 105.07), (-76.12, 82.88), (-109.37, -14.51), (-44.74, -95.14), (84.6, -72.6), (107.4, 22.8)]
LAMPS = (9, 9, 8, 8, 8, 7, 7, 6, 6, 5, 5, 4, 4, 3, 3, 2)          # a row, top to bottom (photo from the Bradman side)
def towers(k):
    m = Part(k, "light_towers"); mid = np.array([4.7, 5.0]); half = lambda f: np.interp(f, [0, .25, .5, .75, 1], [.8, 1.93, 2.75, 3.5, 4.2])
    for x, z in MASTS:
        inw = mid - [x, z]; inw /= np.linalg.norm(inw); lean = math.radians(6.4); ax = at3(inw * math.sin(lean), math.cos(lean)); side = np.cross(ax, at3(inw, 0)); side /= np.linalg.norm(side); fr = np.cross(side, ax); fr = fr if fr @ at3(inw, 0) > 0 else -fr; base = np.array([x, 0, z]); hn = 34.2; HH = 14.7
        def ring(h, r, n=10): a = 2 * np.pi * np.arange(n + 1) / n; return base + ax * h + r * (np.outer(np.cos(a), side) + np.outer(np.sin(a), fr))
        for (h0, r0), (h1, r1) in zip([(-.3, .74), (12, .69), (24, .64), (hn - 2, .6)], [(12, .69), (24, .64), (hn - 2, .6), (hn, .72)]): m.quads(ring(h0, r0), ring(h1, r1), "tower")
        g = float(G(x, z)); m.rod((x, g - .3, z), (x, g + .35, z), 1.3, "conc", n=14)
        # the head: bends forward a little more towards its top
        fs = np.linspace(0, 1, 17); ang = lean + np.radians(11) * fs; step = np.diff(np.r_[0, fs]) * HH; up = np.stack([at3(inw * math.sin(a), math.cos(a)) for a in ang]); C0 = base + ax * hn + np.cumsum(up * step[:, None], 0); fwd = np.stack([at3(inw * math.cos(a), -math.sin(a)) for a in ang])
        at = lambda f, u, w=0.0: np.array([np.interp(f, fs, C0[:, i]) for i in range(3)]) + side * u + np.array([np.interp(f, fs, fwd[:, i]) for i in range(3)]) * w
        for s in (-1, 1):
            for a, b in zip(fs[::2], fs[2::2]): m.rod(at(a, s * half(a)), at(b, s * half(b)), .17, "tower", n=6)
        top = [at(1, u) + up[-1] * .35 * (1 - (u / 4.2) ** 2) for u in np.linspace(-4.2, 4.2, 7)]
        for a, b in zip(top, top[1:]): m.rod(a, b, .17, "tower", n=6)
        m.face([at(0, -.8, -.12), at(0, .8, -.12), at(0, .8, .12), at(0, -.8, .12)], "tower"); a, b = ring(hn - 2, .6), ring(hn, .72); m.quads(np.array([at(0, -.8), base + ax * (hn - 2.2) - side * .6]), np.array([at(0, .8), base + ax * (hn - 2.2) + side * .6]), "tower")
        n = len(LAMPS)
        for i, c in enumerate(LAMPS):
            f = 1 - (i + .75) / (n + .35); w = half(f) - .55; T = []
            if i % 2 == 0: m.bar(at(f - .5 / n, -half(f - .5 / n)), at(f - .5 / n, half(f - .5 / n)), .07, "steel_galv")
            for u in (np.linspace(-w, w, c) if c > 1 else [0]):
                p = at(f, u, .25); q = at(f, u, -.18); m.rod(q, p, .2, "steel_dark", .27, n=6); d = p - q; d /= np.linalg.norm(d); v = np.cross(d, side); a = 2 * np.pi * np.arange(6) / 6; R = p + d * .012 + .25 * (np.outer(np.cos(a), side) + np.outer(np.sin(a), v)); m.face(R, "mk_lamp")


# ---------------------------------------------------------------- the big screen, the open camera gantry, the lawn
def screen(k):
    m = Part(k, "video_screen"); a, b = np.array([67.95, -68.8]), np.array([81.5, -52.35]); u = (b - a) / np.linalg.norm(b - a); L = np.linalg.norm(b - a); n = np.array([-u[1], u[0]]); n = n if n @ (np.array([4.7, 5]) - a) > 0 else -n; F = lambda s, y, o=0.0: at3(a + u * s + n * o, y); D = 2.6
    m.slab([a, b, b - n * .5, a - n * .5], 3.0, 11.2, "steel_dark"); r = 1 if np.cross(at3(u, 0), [0, 1, 0]) @ at3(n, 0) > 0 else 0          # the face as the field reads it, left to right
    e = [(.3, 3.3), (L - .3, 3.3), (L - .3, 10.9), (.3, 10.9)]; e = e if r else [(L - s, y) for s, y in e]; m.face([F(s, y, .05) for s, y in e], "screen", uv=[(0, 0), (1, 0), (1, 1), (0, 1)])
    S = np.linspace(.15, L - .15, 9)
    for s in S:
        for o in (-.6, -D): m.bar(F(s, 0, o), F(s, 12, o), .16, "steel_dark")
        for y0 in (0, 3, 6, 9): m.bar(F(s, y0, -.6), F(s, y0 + 3, -D), .09, "steel_dark"); m.bar(F(s, y0 + 3, -.6), F(s, y0 + 3, -D), .09, "steel_dark")
    for o in (-.6, -D):
        for y in (3, 6, 9, 12): m.bar(F(0, y, o), F(L, y, o), .12, "steel_dark")
        for s0, s1 in zip(S, S[1:]):
            for y0 in ((0, 3, 6, 9) if o < -1 else (0, 9)): m.bar(F(s0, y0, o), F(s1, y0 + 3, o), .08, "steel_dark")
    # the gantry behind the north roof: a deck and a roof on posts, open all round, on braced legs (January 2026, from the south-east)
    m = Part(k, "camera_box"); P = np.array([(15.6, -106.2), (33.9, -103.3), (33.6, -100.2), (15.1, -103.1)]) - [1.1, 0]; c = P.mean(0); m.slab(P, 15.7, 16.0, "steel_dark", "roof_white", "steel_dark"); Pd = c + (P - c) * .97; m.slab(Pd, 12.5, 13.1, "steel_dark", "steel_galv", "steel_dark"); edge = lambda i, f: lerp(Pd[i], Pd[(i + 1) % 4], f)
    for i, N in ((0, 6), (2, 6)):
        for f in np.linspace(0, 1, N + 1): m.bar(at3(edge(i, f), 13.1), at3(edge(i, f), 15.7), .1, "steel_dark")
    m.rail(line3(np.r_[Pd, Pd[:1]], 13.1), 1.1, "steel_dark", every=3.0, bars=0)
    for e0, e1 in ((0, 3), (1, 2)):
        for p in (Pd[e0], Pd[e1]): m.bar(at3(p, 0), at3(p, 12.6), .22, "steel_dark")
        for y0 in (0, 4.2, 8.4): m.bar(at3(Pd[e0], y0), at3(Pd[e1], y0 + 4.2), .1, "steel_dark"); m.bar(at3(Pd[e1], y0), at3(Pd[e0], y0 + 4.2), .1, "steel_dark"); m.bar(at3(Pd[e0], y0 + 4.2), at3(Pd[e1], y0 + 4.2), .1, "steel_dark")
    for f in (.12, .88):
        for i in (0, 2): a = edge(i, 0 if (f < .5) == (i == 0) else 1); b = edge(i, .22 if (f < .5) == (i == 0) else .78); m.bar(at3(a, 8.4), at3(b, 12.5), .1, "steel_dark")
    # the lawn with its tables between the north stand's end and the screen, a low white kerb wall behind it
    m = Part(k, "lawn"); L0 = np.array([off(b, 12.6) for b in arc(29.6, 41.6, 2)]); O_ = np.array([(68.2, -69.6), (74.6, -70.4), (68.0, -75.4), (56.7, -82.6)]); ly = lambda x, z: 1.38 + (G(x, z) + .06 - 1.38) * np.clip((bd2(x, z) - 12.6) / 5, 0, 1); m.flat(np.r_[L0, O_], ly, "grass_bank"); W = np.r_[L0[:1], O_[::-1], L0[-1:]]; W2 = W + (L0.mean(0) - W) * .02; top = G(W[:, 0], W[:, 1]) + .28
    m.wall(W, -.05, top, "render_white"); m.wall(W2, top - .3, top, "render_white"); m.quads(np.c_[W[:, 0], top, W[:, 1]], np.c_[W2[:, 0], top, W2[:, 1]], "render_white"); m.rail(np.c_[W[:, 0], top, W[:, 1]], .9)
    for x, z in ((55.6, -79.2), (57.7, -77.4), (59.9, -74.9), (63.4, -74.4)):
        d = np.array([.55, .83]); e = np.array([-d[1], d[0]]); g = float(ly(x, z)) - 1.38; m.box((x, 2.1 + g, z), at3(d * .95, 0), [0, .03, 0], at3(e * .38, 0), "bronze_wall")
        for s in (-1, 1): m.box((x + e[0] * s * .72, 1.82 + g, z + e[1] * s * .72), at3(d * .95, 0), [0, .025, 0], at3(e * .14, 0), "bronze_wall"); m.box((x + d[0] * s * .6, 1.72 + g, z + d[1] * s * .6), at3(e * .72, 0), [0, .36, 0], at3(d * .04, 0), "bronze_wall")


# ---------------------------------------------------------------- the Jack Fingleton Scoreboard, square on from the seats (the one clear photo, October 2010; the aerial photo of the ground shows the same board)
def board(k):
    m = Part(k, "fingleton_board"); a, b = np.array([85.3, -46.7]), np.array([91.3, -28.6]); L = 19.05; u = (b - a) / np.linalg.norm(b - a); n = np.array([u[1], -u[0]]); n = n if n @ (np.array([4.7, 5]) - a) > 0 else -n; y0 = float(G(*(lerp(a, b, .5) + n * 2))); D = 4.9
    F = lambda s, y, w=0.0: at3(a + u * s + n * w, y0 + y); bx = lambda s0, s1, h0, h1, w0, w1, mat: m.box(F((s0 + s1) / 2, (h0 + h1) / 2, (w0 + w1) / 2), at3(u * (s1 - s0) / 2, 0), [0, (h1 - h0) / 2, 0], at3(n * (w1 - w0) / 2, 0), mat); fc = lambda s0, s1, h0, h1, w, mat: m.face([F(s0, h0, w), F(s1, h0, w), F(s1, h1, w), F(s0, h1, w)], mat)
    # the white upper storey on its green base
    fc(0, L, 2.75, 4.0, .05, "mk_white"); m.face([F(0, 2.75, .05), F(L, 2.75, .05), F(L, 2.75, -D), F(0, 2.75, -D)], "mk_white"); m.face([F(0, 4, .05), F(L, 4, .05), F(L, 4, -.16), F(0, 4, -.16)], "mk_white")
    for s in (0, L): m.face([F(s, 2.75, .05), F(s, 2.75, -D), F(s, 11.1, -D), F(s, 11.1, .05)], "mk_white")
    m.face([F(0, 2.75, -D), F(L, 2.75, -D), F(L, 11.1, -D), F(0, 11.1, -D)], "mk_white"); m.face([F(0, 11.1, .05), F(L, 11.1, .05), F(L, 11.1, -D), F(0, 11.1, -D)], "roof_white"); fc(0, .15, 4, 10.8, .05, "mk_white"); fc(L - .3, L, 4, 10.8, .05, "mk_white"); bx(-.15, L + .0, 10.75, 11.52, -.05, .6, "mk_white")
    for s in (.15, L - .3): m.face([F(s, 4, .05), F(s, 4, -.16), F(s, 10.8, -.16), F(s, 10.8, .05)], "mk_white")
    P = [a + u * 1.0 - n * .08, a + u * (L - .5) - n * .08, a + u * (L - .5) - n * (D - .1), a + u * 1.0 - n * (D - .1)]; dr = ((1.6, 6.28), (7.3, 11.9)); h = 2.13
    for i in (1, 2, 3): m.wall([P[i], P[(i + 1) % 4]], y0 - .2, y0 + 2.75, "mk_wave")
    for s0, s1, g0 in ((1.0, 1.6, -.2), (1.6, 6.28, h), (6.28, 7.3, -.2), (7.3, 11.9, h), (11.9, L - .5, -.2)): m.wall([a + u * s0 - n * .08, a + u * s1 - n * .08], y0 + g0, y0 + 2.75, "mk_wave")
    for s0, s1 in dr:          # two roller doors, their slats
        ys = np.r_[-.1, np.arange(0, h - .01, .0533), h]; ds = np.where(np.arange(len(ys)) % 2, -.27, -.248)
        for a0, a1, d0, d1 in zip(ys, ys[1:], ds, ds[1:]): m.face([F(s0, a0, d0), F(s1, a0, d0), F(s1, a1, d1), F(s0, a1, d1)], "mk_door")
        for s in (s0, s1): m.face([F(s, -.1, -.08), F(s, -.1, -.28), F(s, h, -.28), F(s, h, -.08)], "mk_wave")
        m.face([F(s0, h, -.08), F(s1, h, -.08), F(s1, h, -.28), F(s0, h, -.28)], "mk_door")
    bx(6.56, 6.96, 1.3, 1.88, -.08, -.05, "mk_bronze")
    # the black boards: twelve shutters a column, ribbed black panels between the columns
    fc(.15, L - .3, 4, 10.8, -.16, "mk_board"); C_ = [(.28, 3.42), (3.46, 4.08), (4.12, 4.46), (5.9, 7.26), (8.72, 11.75), (13.7, 16.55)]
    for s0, s1 in C_:
        for i in range(13): y = 9.95 - i * .492; bx(s0, s1, y - .016, y + .016, -.16, -.115, "steel_dark")
        for s in (s0, s1): bx(s - .014, s + .014, 4.03, 9.95, -.16, -.115, "steel_dark")
    for s0, s1 in ((4.52, 5.66), (7.34, 8.6), (11.85, 13.05), (16.62, L - .32)):
        bx(s0, s1, 4.02, 10.78, -.16, .0, "steel_dark")
        for y in np.arange(4.1, 10.7, .2): bx(s0 + .02, s1 - .02, y, y + .1, 0, .018, "steel_dark")
    t = lambda name, s0, s1, h0, h1, w=-.11: sign(m, a + u * s0 + n * w, a + u * s1 + n * w, y0 + h0, y0 + h1, name)
    for q in (("fb_name", -.15, 19.05, 10.75, 11.52, .606), ("fb_out", .22, 3.02, 10.0, 10.66), ("fb_how", 3.4, 4.08, 10.0, 10.7), ("fb_blr", 5.8, 6.52, 10.0, 10.62), ("fb_bat", 8.72, 10.32, 9.98, 10.66), ("fb_bowl", 13.4, 15.12, 10.0, 10.66), ("fb_w", 15.65, 16.48, 10.0, 10.66), ("fb_ex", 8.8, 10.82, 8.5, 8.94), ("fb_for", 9.72, 11.56, 8.02, 8.44), ("fb_no", 13.2, 13.62, 4.05, 10.0)): t(*q)
    # the green shed across the drive behind it: two slopes of pale green sheet (the aerial for its plan; the photo from the air for its heights and its colour)
    q = Part(k, "yard_shed"); P = A([(98.0, -57.3), (106.6, -38.3), (113.7, -41.5), (105.1, -60.5)], 3.6); E = A(np.array([lerp(P[0], P[3], .5), lerp(P[1], P[2], .5)]) + [LEAN * 3.6, 0], 4.8); w = lerp(P, P.mean(0), .05); gy = min(float(G(*p)) for p in P) - .2; e, r = gy + 3.7, gy + 4.9
    q.wall(w, gy, e, "mk_wave", closed=True)
    for i, j in ((0, 3), (1, 2)): t = 0 if i == 0 else 1; q.face([at3(w[i], e), at3(w[j], e), at3(lerp(E[t], E[1 - t], .025), r)], "mk_wave")
    for i, j in ((0, 1), (3, 2)):
        for o in (0, -.12): q.face([at3(P[i], e - .05 + o), at3(P[j], e - .05 + o), at3(E[1], r + .05 + o), at3(E[0], r + .05 + o)], "mk_shed")
        q.face([at3(P[i], e - .17), at3(P[j], e - .17), at3(P[j], e - .05), at3(P[i], e - .05)], "mk_white")
    # the clock on the roof: a green drum, a white face, twelve marks, the hands as in the photo
    c = F(9.2, 13.25, -1.4); e = at3(n, 0); m.rod(c - e * .4, c, 1.1, "mk_green", n=28); g = np.linspace(0, 2 * np.pi, 33)[:-1]; pt = lambda r, w, o: c + at3(u, 0) * (r * math.sin(w)) + np.array([0, r * math.cos(w), 0]) + e * o
    m.face([pt(1.0, w, .012) for w in g], "mk_white"); T = np.array([pt(1.1, w, 0.0) for w in np.r_[g, 0]]); T2 = np.array([pt(1.0, w, .0) for w in np.r_[g, 0]]); m.quads(T, T2, "mk_green"); m.face([pt(1.09, w, -.4) for w in g], "mk_green")
    for i in range(12): w = i * math.pi / 6; m.bar(pt(.78, w, .02), pt(.94, w, .02), .05 if i % 3 == 0 else .03, "steel_dark")
    m.bar(pt(-.12, math.radians(171), .03), pt(.48, math.radians(171), .03), .07, "steel_dark"); m.bar(pt(-.12, math.radians(252), .035), pt(.66, math.radians(252), .035), .045, "steel_dark")
    for s in (-.35, .35): m.bar(F(9.2 + s, 11.1, -1.6), F(9.2 + s, 12.4, -1.6), .1, "mk_white")


# ---------------------------------------------------------------- behind the south stand and the pale roof beside it: planting, the steel stair, the block store
def backs(k):
    m = Part(k, "stand_backs"); back = TIER["d1"] + .75; g = lambda p: float(G(p[0], p[1]))
    for a, b, w, h in (((-28, 108.5), (-39, 103), 3.4, 7.0), ((-43, 100), (-58, 89), 3.4, 7.0)): hedgerow(m, [a, lerp(a, b, .5) + [-.6, .8], b], w, h, tint=(.56, .63, .40))          # pale lime from the air
    hedgerow(m, off(np.array([241.0, 243.5, 246, 248.3, 252, 254, 256.5, 257.7]), 21.85), 3.3, [6.75, 6.8, 6.5, 6.2, 6.05, 6.0, 5.85, 5.5], lean=.25); hedgerow(m, [off(242.5, 22.2), (-83.35, 51.3), (-82.5, 54.35)], 1.8, [6.75, 6.65, 6.25], lean=.2)
    # its low block wall, and the end wall to the stair's side
    lw = np.r_[arc(257.88, 238.6, 1.0), bd(-82.66, 55.05)[0]]; o, i = off(lw, np.full(len(lw), 23.25)), off(lw, np.full(len(lw), 23.05)); y = np.array([g(x) + .78 for x in o])
    for L in (o, i): m.wall(L, y - .95, y, "mk_blockh")
    m.quads(line3(i, y), line3(o, y), "mk_blockh"); a = o[-1]; b = np.array([-81.6, 54.5]); v = (b - a) / np.linalg.norm(b - a); v = np.array([v[1], -v[0]]); v = v if v @ np.array([0, -1]) > 0 else -v; m.slab([a, b, b + v * .2, a + v * .2], g(a) - .15, y[-1], "mk_blockh")
    pb = np.array([SOUTH[1] - race_w(258, .5, 20), SOUTH[1] + .012]); P = np.array([off(pb[0], back), off(pb[0], 20.55), off(pb[1], 20.55), off(pb[1], back)]); m.slab(P, .6, 3.58, "mk_blockh")          # the pier under the first big post
    c, e = off(258.3, 23.25), off(257.88, 23.25); W = np.array([off(pb[0] + .05, 20.5), c, e]); n = np.array([off(pb[0] - .08, 20.5), off(258.17, 23.05), off(257.88, 23.05)]); y = [3.17, 3.1, 3.03]
    for p in (W, n): m.wall(p, .9, y, "mk_blockh")
    m.quads(line3(W, y), line3(n, y), "mk_blockh"); m.face([at3(e, .9), at3(n[2], .9), at3(n[2], 3.03), at3(e, 3.03)], "mk_blockh")
    hedgerow(m, [(-68.2, 79.6), (-65, 84), (-61.2, 88.0)], 1.6, 3.4)
    # eighteen steps from the drive up to a gate at their head, a landing behind it onto the back walk
    (S0, S1), wd, zl = STAIR; n = 18; yt = TIER["y1"]; y0 = g(S0); y = np.linspace(yt, y0, n + 1); w = np.array([wd / 2, 0]); L = [lerp(S1, S0, i / (n - 1)) for i in range(n)]
    for i in range(n - 1):
        a, b = L[i], L[i + 1]; c = (a + b) / 2; m.box(at3(c, y[i + 1] - .02), [wd / 2 - .03, 0, 0], [0, .02, 0], at3((b - a) * .54, 0), "steel_galv"); m.quads(line3([b - w, b + w], y[i + 1] - .02), line3([b - w, b + w], y[i + 1] - .06), "steel_galv")
    for s in (-1, 1): p, q = at3(L[0] + w * s, yt - .1), at3(L[-1] + w * s, y0 + .06); m.bar(p, q, .05, "steel_galv", .22); m.rail([p + [0, .1, 0], q], 1.0, bars=0, every=2.4); m.bar(p + [0, .6, 0], q + [0, .5, 0], .04, "steel_galv")
    A_, B_ = S1 - w, S1 + w; C_, D_ = off(GAP[0], back), off(GAP[1], back); E_ = np.array([A_[0], zl]); m.slab([A_, B_, C_, D_, E_], yt - .14, yt, "steel_galv")
    for p in (A_, E_): m.bar(at3(p + [.06, 0], g(p) - .1), at3(p + [.06, 0], yt - .1), .12, "steel_galv")
    m.rail(line3([A_, E_, D_], yt), 1.1); m.rail(line3([B_, C_], yt), 1.1, every=.6); m.quads(line3([A_, B_], yt + .08), line3([A_, B_], yt + 1.42), "mk_glass")
    for p, q in ((at3(A_, yt), at3(A_, yt + 1.55)), (at3(B_, yt), at3(B_, yt + 1.55)), (at3(A_, yt + 1.5), at3(B_, yt + 1.5)), (at3(A_, yt + .06), at3(B_, yt + .06))): m.bar(p, q, .07, "steel_white")
    # the concrete path at its foot; the bed between it and the stand: a low stepped block wall, ivy over it as high as the mast's legs
    m.flat([(-82.66, 55.2), (-81.75, 58.0), (-79.95, 63.3), (-79.6, 62.9), (-80.0, 60.4), (-80.5, 58.9), (-80.45, 54.6), (-81.6, 54.5)], lambda x, z: G(x, z) + .02, "conc"); m.box(at3((-81.12, 57.62), y0 + .03), [.45, 0, 0], [0, .008, 0], [0, 0, .16], "steel_dark")
    W0, W1 = np.array([(-80.45, 54.6), (-80.45, 57.4), (-80.5, 58.9), (-80.0, 60.4)]), np.array([(-80.0, 60.4), (-79.7, 61.3), (-79.58, 62.98)])
    for W, h in ((W0, 2.7), (W1, 2.46)): I = W + [.2, .02]; m.wall(W, 1.7, h, "mk_blockh"); m.wall(I, 1.7, h, "mk_blockh"); m.quads(line3(W, h), line3(I, h), "mk_blockh"); [m.wall(np.array([W[j], I[j]]), 1.7, h, "mk_blockh") for j in (0, -1)]
    hedgerow(m, [(-79.95, 55.4), (-79.98, 57.4), (-79.98, 59.0), (-79.5, 60.6), (-79.1, 62.75)], .9, [2.9, 3.6, 4.2, 3.7, 4.2], 2.3, lean=.2)
    # the store of weathered blocks with its pale roller door (its plan off the aerial)
    P = np.array([off(232.3, back), (-79.6, 63.0), (-75.2, 70.95), off(227.99, back)]); top = 4.75; gy = min(g(p) for p in P) - .1; u = P[2] - P[1]; Ls = np.linalg.norm(u); u /= Ls; o = P[1] - P[0]; o /= np.linalg.norm(o); a, b = P[1] + u * .45, P[1] + u * 6.0; ds = g(a) + 2.08
    m.wall(P[:2], gy, top, "mk_blockh"); m.wall(P[2:], gy, top, "mk_blockh"); m.wall(np.array([P[1], a]), gy, top, "mk_blockh"); m.wall(np.array([b, P[2]]), gy, top, "mk_blockh"); m.wall(np.array([a, b]), ds, top, "mk_blockh")
    r = lambda p: p - o * .18
    for yy in np.arange(gy, ds, .077):          # the door's slats: a flat, then a rib standing out
        S = [(0, 0), (.046, 0), (.056, .016), (.068, .016), (.077, 0)]
        for (h0, e0), (h1, e1) in zip(S, S[1:]): y0_, y1_ = min(yy + h0, ds), min(yy + h1, ds); m.quads(line3([r(a) + o * e0, r(b) + o * e0], y0_), line3([r(a) + o * e1, r(b) + o * e1], y1_), "mk_slat" if e0 == e1 == 0 else "steel_dark" if e0 > e1 else "mk_slat")
    for p in (a, b): m.wall(np.array([p, r(p)]), gy, ds, "mk_blockh")
    m.quads(line3([a, b], ds), line3([r(a), r(b)], ds), "conc_dk"); m.flat(P, top - .25, "conc_dk"); P2 = P + ([-u * -.2, u * .2 - o * .2, -u * .2 - o * .2, -u * .2]); m.quads(line3(P, top), line3(P2, top), "mk_blockh"); m.wall(P2, top - .25, top, "mk_blockh"); m.rod(at3(P[1] + o * .08 - u * .02, gy), at3(P[1] + o * .08 - u * .02, top - .15), .05, "steel_white")


# ---------------------------------------------------------------- the town behind: lifted on to the real ground, its trees set right by the aerial
GONE = [490, 504, 506, 686, 1110, 1111]          # trees that stand where the aerial has a road or a roof
NEAR = 235.0          # metres from the oval's middle: nearer trees are near_trees.json's, drawn leaf by leaf
def trees(base, out):
    T, K = np.fromfile(os.path.join(base, "backdrop_trees.bin"), "<f4").reshape(-1, 6).copy(), np.fromfile(os.path.join(base, "backdrop_trees_col.bin"), "<f4").reshape(-1, 3).copy(); keep = np.hypot(T[:, 0] - 4.7, T[:, 2] - 5) > NEAR; keep[GONE] = False; T[:, 1] += G(T[:, 0], T[:, 2])
    T[keep].astype("<f4").tofile(os.path.join(out, "backdrop_trees.bin")); K[keep].astype("<f4").tofile(os.path.join(out, "backdrop_trees_col.bin")); print("   far trees", int(keep.sum()))


def shrink(X, top):
    """how much each block of the town comes down: a 2 m map of the tallest thing in each block (joined over gaps of 6 m); over 9 m only .36 of the rest is left"""
    n = 520; H = np.zeros((n, n)); i, k = (((X[:, q] + n) / 2).astype(int).clip(0, n - 1) for q in (0, 2)); np.maximum.at(H, (k, i), top); B = H > 2.2
    for f in (np.logical_or, np.logical_or, np.logical_and, np.logical_and):
        P = np.pad(B, 1); B = f.reduce([P[1:-1, 1:-1], P[:-2, 1:-1], P[2:, 1:-1], P[1:-1, :-2], P[1:-1, 2:]])
    B |= H > 2.2; F = np.ones((n, n)); seen = ~B
    for a, b in zip(*np.nonzero(B)):
        if seen[a, b]: continue
        seen[a, b] = True; st, out_ = [(a, b)], []
        while st:
            y, x = st.pop(); out_.append((y, x))
            for y2, x2 in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= y2 < n and 0 <= x2 < n and not seen[y2, x2]: seen[y2, x2] = True; st.append((y2, x2))
        o = tuple(np.array(out_).T); t = H[o].max(); F[o] = 1.0 if t < 9 else (9 + (t - 9) * .36) / t
    return np.where((np.abs(X[:, 0]) < n - 2) & (np.abs(X[:, 2]) < n - 2), F[k, i], 1.0)


CHURCH = (126.0, 142.0, 213.0, 232.0)          # St Christopher's tower stands in here; the town's own is a square box twice as tall
ROOMS = (-88.2, -75.6, -78.2, -66.2)          # the town had the rooms by the north drive six metres too far west: rooms() builds them
def backdrop(base, out):
    """the town, lifted on to the real ground. Its paints were stored as they should look (sRGB) and read as light, so all of it stood pale; its blocks
    stood about twice their height (the ground from the Bradman side and the media centre from the air show none over the trees)"""
    blocks = {}
    for part in (1, 2, 3):
        b = open(os.path.join(base, "manuka_backdrop_part%d.glb" % part), "rb").read(); h = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + h])
        for q, me in enumerate(j["meshes"]):
            p = me["primitives"][0]
            if not me["name"].startswith(("town_wall", "town_roof")): continue
            A_ = j["accessors"][p["attributes"]["POSITION"]]; v = j["bufferViews"][A_["bufferView"]]; blocks[part, q] = np.frombuffer(b, "<f4", A_["count"] * 3, 28 + h + v.get("byteOffset", 0) + A_.get("byteOffset", 0)).reshape(-1, 3)
    X = np.concatenate(list(blocks.values())); F = shrink(X, X[:, 1]); at_ = 0
    for q, V in blocks.items(): blocks[q] = F[at_:at_ + len(V)]; at_ += len(V)
    for part in (1, 2, 3):
        n = "manuka_backdrop_part%d.glb" % part; b = bytearray(open(os.path.join(base, n), "rb").read()); h = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + h]); at = 28 + h; done = set()
        for me in j["meshes"]:
            for p in me["primitives"]:
                a = p["attributes"]["POSITION"]
                if a in done: continue
                done.add(a); A_ = j["accessors"][a]; v = j["bufferViews"][A_["bufferView"]]; o = at + v.get("byteOffset", 0) + A_.get("byteOffset", 0); V = np.frombuffer(b, "<f4", A_["count"] * 3, o).reshape(-1, 3).copy(); V0 = V.copy(); q = (part, next(i for i, x in enumerate(j["meshes"]) if x is me))
                if q in blocks: V[:, 1] *= blocks[q]
                V[:, 1] += G(V[:, 0], V[:, 2]); b[o:o + V.nbytes] = V.astype("<f4").tobytes(); A_["min"], A_["max"] = V.min(0).astype(float).tolist(), V.max(0).astype(float).tolist()
                if "COLOR_0" in p["attributes"]: C_ = j["accessors"][p["attributes"]["COLOR_0"]]; v = j["bufferViews"][C_["bufferView"]]; o = at + v.get("byteOffset", 0) + C_.get("byteOffset", 0); c = np.frombuffer(b, "u1", C_["count"] * 4, o).reshape(-1, 4).copy(); f = (c[:, :3] / 255.) ** 2.2; q_ = {"far_": .6, "town_leaf": .25, "town_roof": .45, "town_wall": .4}.get(next((x for x in ("far_", "town_leaf", "town_roof", "town_wall") if me["name"].startswith(x)), ""), 0.); f = f * (1 - q_) + (f @ [.21, .72, .07])[:, None] * np.array([.95, 1.0, 1.0]) * q_; c[:, :3] = np.round(255 * f); b[o:o + c.nbytes] = c.tobytes()
                bark, tower = me["name"].startswith("town_bark"), me["name"].startswith(("town_wall", "town_roof"))
                if bark or tower:          # triangles that go: the trunks of the trees drawn leaf by leaf, the church's square tower, the rooms by the north drive
                    I_ = j["accessors"][p["indices"]]; v = j["bufferViews"][I_["bufferView"]]; o = at + v.get("byteOffset", 0) + I_.get("byteOffset", 0); ty = {5125: "<u4", 5123: "<u2", 5121: "u1"}[I_["componentType"]]; I = np.frombuffer(b, ty, I_["count"], o).reshape(-1, 3).copy(); W = V0[I]
                    go = (np.hypot(W[:, 0, 0] - 4.7, W[:, 0, 2] - 5) < NEAR) if bark else ((W[..., 0] > CHURCH[0]) & (W[..., 0] < CHURCH[1]) & (W[..., 2] > CHURCH[2]) & (W[..., 2] < CHURCH[3])).all(1) & (W[..., 1].max(1) > 15) | ((W[..., 0] > ROOMS[0]) & (W[..., 0] < ROOMS[1]) & (W[..., 2] > ROOMS[2]) & (W[..., 2] < ROOMS[3])).all(1); keep = I[~go]
                    if go.any(): keep = keep if len(keep) else I[:1] * 0; b[o:o + keep.nbytes] = keep.astype(ty).tobytes(); I_["count"] = int(keep.size); print("   ", me["name"], "less", int(go.sum()), "triangles")
        js = json.dumps(j, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4); rest = bytes(b[20 + h:]); open(os.path.join(out, n), "wb").write(b"glTF" + struct.pack("<II", 2, 20 + len(js) + len(rest)) + struct.pack("<I", len(js)) + b"JSON" + js + rest); print("   backdrop", part, len(done), "meshes lifted")


def rooms(k):
    """the brick rooms with a green ribbed hip roof across the drive from the north pale stand (January 2026_06 and the aerial; their far sides are under the trees)"""
    m = Part(k, "north_rooms"); a, b = np.array([-1, -1]) / 2 ** .5, np.array([-1, 1]) / 2 ** .5; o = np.array([-71.9, -69.5]); LA, LB, e = 10.0, 8.5, .6; p = lambda u, v: o + a * u + b * v; g = min(float(G(*p(u, v))) for u in (0, LA) for v in (0, LB)); y = g + 2.75; top = y + 1.55
    R = [p(0, 0), p(LA, 0), p(LA, LB), p(0, LB)]; r0, r1 = at3(p(LB / 2, LB / 2), top), at3(p(LA - LB / 2, LB / 2), top); E = [at3(q, y) for q in R]
    for q in ([E[0], E[1], r1, r0], [E[2], E[3], r0, r1], [E[1], E[2], r1], [E[3], E[0], r0]): m.face(q, "mk_wave")
    m.wall(R, y - .16, y + .01, "mk_green", closed=True); m.flat(R, y - .15, "mk_lining"); m.wall([p(e, e), p(LA - e, e), p(LA - e, LB - e), p(e, LB - e)], g - .3, y - .14, "mk_brick", closed=True)
    m.wall(np.array([p(e, e - .01), p(5.6, e - .01)]), g - .3, y - .14, "mk_tan"); A_, B_ = p(2.9, e - .03), p(5.6, e - .03); m.wall(np.array([A_, B_]), y - .72, y - .26, "glass_dark")          # its strip of high windows in a white frame
    for h in (y - .72, y - .26): m.bar(at3(A_, h), at3(B_, h), .06, "steel_white")
    for t in np.linspace(0, 1, 4): m.bar(at3(lerp(A_, B_, t), y - .72), at3(lerp(A_, B_, t), y - .26), .06, "steel_white")


def church(k):
    """St Christopher's brick tower over the Hill Stands (the ground from the Bradman side): eight-sided, tall arched lights, a dome, a cross; its place off the aerial"""
    m = Part(k, "church_tower"); c = np.array([127.9, 228.7]); g = float(land(*c)) - .3; lift = 3.2; w = np.arange(9) * math.pi / 4 + math.pi / 8; ring = lambda r, y: np.c_[c[0] + r * np.cos(w), np.full(9, y + (lift if y > 9 else 0)), c[1] + r * np.sin(w)]
    for r0, y0, r1, y1, mat in ((2.6, g, 2.6, 10.6, "mk_brick"), (2.6, 10.6, 2.35, 10.9, "mk_brick"), (2.35, 10.9, 2.35, 11.6, "mk_brick"), (2.35, 14.6, 2.35, 15.5, "mk_brick"), (2.35, 15.5, 2.5, 15.6, "mk_brick"), (2.5, 15.6, 2.5, 15.95, "mk_brick"), (1.75, 11.4, 1.75, 14.8, "mk_board")): m.quads(ring(r0, y0), ring(r1, y1), mat)
    A0, B0 = ring(2.35, 11.6), ring(2.35, 14.6)
    for i in range(8):          # a pier at each corner and an arched light between
        l = lambda t, y: lerp(A0[i], A0[i + 1], t) * [1, 0, 1] + [0, y + lift, 0]
        for a, b in ((0, .28), (.72, 1)): m.face([l(a, 11.6), l(b, 11.6), l(b, 14.6), l(a, 14.6)], "mk_brick")
        t = np.linspace(0, math.pi, 7); X = [l(.5 - .22 * math.cos(q), 13.7 + .4 * math.sin(q)) for q in t]; Y = [l(.5 - .22 * math.cos(q), 14.6) for q in t]; m.quads(np.array(X), np.array(Y), "mk_brick")
    R_ = [(2.42 * math.cos(a), 15.95 + 1.95 * math.sin(a)) for a in np.linspace(0, math.pi / 2, 6)]
    for (r0, y0), (r1, y1) in zip(R_, R_[1:]): m.quads(ring(max(r0, .02), y0), ring(max(r1, .02), y1), "mk_brick")
    m.bar((c[0], 21.0, c[1]), (c[0], 22.8, c[1]), .12, "steel_dark"); m.bar((c[0] - .5, 22.15, c[1] - .4), (c[0] + .5, 22.15, c[1] + .4), .12, "steel_dark")


# ---------------------------------------------------------------- the seats
SW, BACK = .5, .30
MIX = ("blue", "teal", "red", "orange", "grey"), (.30, .28, .20, .11, .11)
def seat_rows(out, b0, b1, t, aisles, colour, skip=lambda b, k: False, bay=None):
    R, run, rise = rows(t); rng = np.random.default_rng(1929)
    for kk, (d, y) in enumerate(R):
        ds = d + run - BACK; w = [(c, (wide / 2 + .3) / ring_len(c - .5, c + .5, ds)) for c, wide, k0, k1 in aisles if b0 < c < b1 and k0 <= kk < k1]; ends = [b0 + race_w(b0, .3, ds)] + [x for c, q in w for x in (c - q, c + q)] + [b1 - race_w(b1, .3, ds)]
        for j, (a, b) in enumerate(zip(ends[::2], ends[1::2])):
            if ring_len(a, b, ds) < .8: continue          # no chair on its own
            n = int(ring_len(a, b, ds) / SW) + 1; Lr = ring_len(a, b, ds); pad = (Lr - (n - 1) * SW) / 2; B = np.linspace(a, b, 200); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(off(B, ds), axis=0), axis=1))]
            for q in np.interp(pad + SW * np.arange(n), s, B):
                if skip(q, kk): continue
                col = colour(q, kk, j) if callable(colour) else colour; col = str(rng.choice(MIX[0], p=MIX[1])) if col == "mix" else col; p = off(q, ds); v = nrm(q); out.setdefault(col, []).append((p[0], y, p[1], v[0], v[1]))


def seats():
    out = {}
    side = lambda b, k, j: "teal" if (k == LOW["n"] - 1 or 248.3 < b < 263.1 or 301 < b < 312.55) else "sky"          # dark green: the back row all round and the bays either side of the Bradman (photos from the Bradman side and the south-east)
    for b0, b1 in LOWS: seat_rows(out, b0, b1, LOW, LOW_AISLES, side)
    run, rise = rows(TIER)[1:]; seat_rows(out, NORTH[0], BAND[0], dict(TIER, n=9, d1=TIER["d1"] - run, y1=TIER["y1"] - rise), UP_AISLES, "mix")
    for b0, b1 in ((BAND[1], NORTH[1]), SOUTH): seat_rows(out, b0, b1, TIER, UP_AISLES, "mix")
    skip = lambda b, kk: (kk < RACE_ROWS and any(abs(b - r) < race_w(r, RACE_W + RACE_T + .32, BR["d0"] + (kk + .7) * .8) for r in RACE)) or (kk < 4 and any(s[0] - .25 < b < s[1] + .25 for s in SHELTER))
    seat_rows(out, BR["b0"], BR["b1"], BR, BR_AISLES, "navy", skip)
    for i in HILL:
        o, u, w, L, D, st, at = hframe(i); rise = (H_Y1 - H_Y0) / (H_N - 1); v = w
        for r in range(H_N):
            t = .15 + (r + 1) * H_RUN - BACK; cut = [.35] + [x for c in st for x in (c - 1.32, c + 1.32)] + [L - .35]; bays = list(zip(cut[::2], cut[1::2]))
            for a, b in bays[1:2] if r == 0 else bays:
                n = int((b - a) / SW) + 1; pad = (b - a - (n - 1) * SW) / 2
                for s in a + pad + SW * np.arange(n): p = at(s, t); out.setdefault("red", []).append((p[0], H_Y0 + r * rise, p[1], v[0], v[1]))
    return out


def write_seats(out, folder):
    os.makedirs(folder, exist_ok=True); tot = 0
    for c, S in out.items():
        S = np.array(S); n = len(S); T = np.zeros((n, 3, 4), "<f4"); vx, vz = S[:, 3], S[:, 4]; T[:, 0, 0], T[:, 2, 0] = -vz, vx; T[:, 1, 1] = 1; T[:, 0, 2], T[:, 2, 2] = -vx, -vz; T[:, :, 3] = S[:, :3]; T.reshape(n, 12).tofile(os.path.join(folder, "seats_seat_mk_%s.bin" % c)); tot += n; print("   seats", c, n)
    print("   seats in all", tot)


OUT = ("apron", "bradman", "bradman_roof", "camera_box", "canopies", "east_bank", "light_towers", "lower_terrace", "media_centre", "red_terraces", "stand_north", "stand_southeast", "stand_west", "video_screen")
def main(base, out):
    """base files -> finished files; last, every face whose corners run against its light is turned round (face_right.py)"""
    BASE[0] = base
    k = Kit(os.path.join(base, "manuka.glb")); n0 = sum(int(p.keep.sum()) for p in k.prims)
    for node in OUT:
        print("   out", node, k.drop(node, ""))
    gone = {i for i, x in enumerate(k.j["nodes"]) if x.get("name") in OUT}          # their empty nodes leave the scene, so the new ones keep the names
    for x in k.j["scenes"] + k.j["nodes"]:
        for c in ("nodes", "children"):
            if c in x: x[c] = [i for i in x[c] if i not in gone]
    paints(k); k.bend("residence", "", lambda V: V + [0, float(G(72.2, -88.4)), 0]); k.drop("fingleton_board", "")
    for f in (outside, fence, low, mixed, pale, bradman, media, hill, towers, screen, board, backs, rooms, church): f(k)
    os.makedirs(out, exist_ok=True); k.save(os.path.join(out, "manuka.glb")); T = {}
    for (nd, mat, _), v in k.new.items(): T[nd] = T.get(nd, 0) + sum(len(t[0]) for t in v)
    print("   triangles", n0, "->", sum(int(p.keep.sum()) for p in k.prims) + sum(T.values()), T); write_seats(seats(), out); trees(base, out); leafy(out); os.environ.get("NOTOWN") or backdrop(base, out)
    print("   faces turned to the light", sum(face_right.fix(f) for f in sorted(glob.glob(os.path.join(out, "*.glb")))))


if __name__ == "__main__": main(*sys.argv[1:3])
