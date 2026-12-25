"""Optus Stadium's street front (25 Dec 2026): the cladding's planks level right round, stepping at the top and at the east entrance; the entrance in its real place, its glass,
columns and door canopy; the five gate pavilions with the two screens on the east pair; the white-arched arbour from the east plaza round the south to the river.

Measured on photo 4a (Commons, December 2017) unrolled on the model's own wall through its solved camera (the arch and pavilion feet it gives stand on the ground, 1-2 m from where the
aerial has them) and on the aerial photo in the model's metres (x east, z south). Photo 4c (June 2025) and 4d (July 2023) show the same pavilions, screens and arches.

finish.py calls `build(G)` on its last step. The two ticket "houses" and their like leave the backdrop with
    python front.py --backdrop IN.glb --out OUT.glb      (optus_backdrop_part1)
    python front.py --trees IN.glb --out OUT.glb         (optus_backdrop_part2: the trees standing in the arbour)
"""
import argparse, io, json, math, os
import numpy as np
from PIL import Image
import shape as SH

HERE = os.path.dirname(os.path.abspath(__file__)); FJ = json.load(open(os.path.join(HERE, "facade.json")))
NEW = {"front_glass": (56, 52, 50), "hall_stair": (118, 124, 128), "hall_far": (102, 110, 114), "hall_edge": (140, 147, 148), "front_door": (64, 54, 48), "front_canopy": (113, 97, 95), "gate_wall": (100, 83, 80), "gate_lip": (108, 98, 100), "front_apron": (150, 128, 112), "gate_roof": (168, 170, 174), "gate_glass": (26, 26, 28),
       "gate_screen": (20, 20, 24), "gate_fence": (52, 50, 52), "arbour_white": (214, 208, 200), "arbour_gold": (176, 128, 62), "arbour_brown": (104, 74, 42),
       "facade_rail": (62, 65, 66), "facade_lip": (150, 156, 152), "facade_column": (186, 194, 190)}

# ------------------------------------------------------------------------------------------------ the wall's own surface (as build.py draws it)
N, NB = 800, SH.NBAY
_ts = [float(SH.truss_s(b)) for b in range(NB)] + [float(SH.truss_s(0)) + SH.PERIMETER]
TH = np.array([float(SH.th_at_s(_ts[b] + (_ts[b + 1] - _ts[b]) * k / 16)) for b in range(NB) for k in range(16)])
EP, EN = SH.edge_xy(TH), SH.edge_normal(TH); CP = (90.0 - np.degrees(TH)) % 360.0
_FC = np.load(os.path.join(HERE, "survey", "fac_coef.npy")); _FK = np.array([0, 5, 9, 13, 17, 21, 25, 29, 33, 37, 41.0])
FAN = np.stack([np.ones(N)] + [f(n * TH) for n in (1, 2, 3) for f in (np.cos, np.sin)], 1)


def FAC0(i, h): return np.clip(((np.clip(1 - abs(np.asarray(h, float)[..., None] - _FK) / 4.0, 0, None)[..., None] * FAN[i][..., None, :]).reshape(*np.shape(h), -1)) @ _FC, -2.0, 6.0)


def FP(i, h, dd=0.0):
    """The wall `dd` metres out at station i, height h: x, y, z as the glb has them."""
    i = np.asarray(i) % N; h = np.broadcast_to(np.asarray(h, float), i.shape); d = (FAC(i, h) + dd)[..., None]; p = EP[i] + d * EN[i]; return np.stack([p[..., 0], h, -p[..., 1]], -1)


def per(table):
    k = np.array(sorted((float(a), float(v)) for a, v in table.items())); x = np.r_[k[:, 0] - 360, k[:, 0], k[:, 0] + 360]; y = np.tile(k[:, 1], 3); return lambda c: np.interp(c, x, y)


HB = per(FJ["top"])(CP)                                                              # the cladding's top
FOOT = per({0: 6.0, 30: 6.5, 46: 7.0, 100: 7.5, 130: 8.5, 160: 9.0, 190: 10.0, 220: 10.5, 250: 11.0, 280: 13.0, 300: 13.0, 320: 10.0, 340: 7.0})(CP)
C = np.array([-27.32, 5.16]); AX = math.radians(-11.07); _w = np.stack([EP[:, 0], 0 * TH, -EP[:, 1]], 1)
ANG = np.degrees((np.arctan2(_w[:, 2] - C[1], _w[:, 0] - C[0]) - AX + np.pi) % (2 * np.pi) - np.pi)      # degrees round from the ground's long axis, south positive

LOW = 3.6; EAST = np.clip(np.minimum((ANG + 60) / 8, (32 - ANG) / 5.5), 0, 1)                 # the cladding's foot on the street side; 1 where the wall runs down to it
_z = np.linspace(3.5, 37, 68); _t = lambda h: (np.asarray(h, float) - 20) / 17; _q = np.linalg.lstsq(np.vander(_t(_z), 5), np.stack([FAC0(np.arange(N), np.full(N, z)) for z in _z]), rcond=None)[0].T      # one smooth bend a station
_k = np.exp(-.5 * (np.arange(-12, 13) / 5.) ** 2); _k /= _k.sum(); _q = np.stack([np.convolve(np.r_[_q[-12:, c], _q[:, c], _q[:12, c]], _k, "valid") for c in range(5)], 1)


def FAC(i, h):
    """How far the wall stands out: the survey's profile (4 m steps, their kinks 1 m off) as one smooth bend, as the photos have it; the survey's own at the foot off the street side, at the glass head and by the west volume."""
    i = np.asarray(i) % N; h = np.asarray(h, float); hd = SH.edge_z(TH)[i] - 4.4; w = np.minimum(np.clip(np.maximum((h - FOOT[i]) / 3, EAST[i]), 0, 1), np.clip((hd - h) / 2, 0, 1)) * np.clip((150 - abs(ANG[i])) / 15, 0, 1)
    t = _t(h)[..., None]; q = _q[i]; s = q[..., 0:1]
    for c in range(1, 5): s = s * t + q[..., c:c + 1]
    return FAC0(i, h) * (1 - w) + s[..., 0] * w


# ------------------------------------------------------------------------------------------------ the east entrance (photo 4a unrolled)
MID = 1.2                                                                            # the opening's middle, the cladding's foot on the street side
STEP = [(19.75, 0.), (19.4, 4.6), (17.45, 6.9), (17.1, 6.2), (15.5, 10.1), (15.05, 9.7), (13.5, 11.6), (13.1, 12.6), (11.5, 13.6), (11.1, 13.2), (9.4, 14.7), (8.1, 15.5), (6.6, 16.6), (5.2, 17.2), (0., 17.9)]      # above this height, half this wide (degrees): the red planks stand a little further in


def half(z): return next((w for h, w in STEP if z >= h), 17.9)


def quad(a, b, c, d): return [[a, b, c], [a, c, d]]


def box(p, ax, ay, az):
    """A box centred on p with half-axes ax, ay, az."""
    p, ax, ay, az = (np.asarray(v, float) for v in (p, ax, ay, az)); T = []
    for a, b, c in ((ax, ay, az), (ay, az, ax), (az, ax, ay)):
        for s in (1, -1): T += quad(p + s * a - b - c, p + s * a + b - c, p + s * a + b + c, p + s * a - b + c)
    return T


def tube(P, r, n=6):
    """A round bar through the points P: triangles and their smooth normals."""
    P = np.asarray(P, float); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; ref = np.array([.31, .2, .93]); u = np.cross(d, ref); u /= np.linalg.norm(u, axis=1)[:, None]; v = np.cross(d, u)
    a = np.arange(n) * 2 * math.pi / n; R = np.cos(a)[None, :, None] * u[:, None] + np.sin(a)[None, :, None] * v[:, None]; Q = P[:, None] + r * R; T, M = [], []
    for i in range(len(P) - 1):
        for k in range(n): j = (k + 1) % n; T += quad(Q[i, k], Q[i, j], Q[i + 1, j], Q[i + 1, k]); M += quad(R[i, k], R[i, j], R[i + 1, j], R[i + 1, k])
    return T, M


def planks(G):
    """The cladding again on its own surface, its planks level: whole planks step along the top edge, the entrance and the foot (before, every plank sloped with the roofline)."""
    P = 20.65 / 66; ZR = 36.6; signs = []; idx = lambda c: int(np.argmin(np.minimum(abs(CP - c), 360 - abs(CP - c))))
    tops = lambda u: 3.6 if u < .745 else 2.5                                         # how far under the sign picture's top its letters start
    for c in FJ["signs"]:
        a0 = (idx(c) - FJ["sign_segments"]) % N; w = FJ["sign_segments"] * 2; hb = HB[(a0 + np.arange(w + 1)) % N]; z = min(hb.mean(), min(h + tops(k / w) - .35 for k, h in enumerate(hb) if .06 < k / w < .94))
        signs.append((a0, a0 + w, ZR - math.ceil((ZR - z) / P) * P))
    cut = sorted(set(range(0, N, 2)) | {a % N for s in signs for a in s[:2]}); sF = np.r_[0, np.cumsum(np.linalg.norm(np.diff(FP(np.r_[np.arange(N), 0], 20.0), axis=0), axis=1))]; BAY2 = 2 * sF[N] / NB
    foot = FOOT.copy(); k = (ANG > -60) & (ANG < 26.5); foot[k] = np.where(ANG[k] > -52, LOW, LOW + (FOOT[k] - LOW) * np.clip((-52 - ANG[k]) / 8, 0, 1))      # north of the entrance the planks run down to the pavilion roof as far as photo 4a sees
    out = {"bronze": ([], [], []), "sign_a": ([], [], [])}; edge = []; east = lambda i: -21 < ANG[i % N] < 23
    for q, i in enumerate(cut):
        j = cut[(q + 1) % len(cut)]; jj = j if j > i else N; sg = next((s for s in signs if s[0] <= i < s[1] or s[0] <= i + N < s[1]), None); oV, oN, oU = out["sign_a" if sg else "bronze"]
        nt = [np.array([EN[k % N][0], 0, -EN[k % N][1]]) for k in (i, j)]; hi, lo = max(HB[i], HB[j]), min(foot[i], foot[j]); a_, b_ = ANG[i], ANG[j]
        for m in range(int((ZR - hi) / P), int((ZR - lo) / P) + 1):
            z1 = ZR - m * P; z0 = z1 - P
            if z0 > hi - .02 or z1 < max(foot[i], foot[j]) + .05: continue
            spans = [(0., 1.)]
            if east(i) or east(j):
                w = half((z0 + z1) / 2); f = sorted(((MID + s * w) - a_) / (b_ - a_) for s in (-1, 1)); spans = [(0., min(1., f[0])), (max(0., f[1]), 1.)] if w else spans
                if w:
                    for g in f:
                        if 0 <= g < 1: edge.append((i, j, g, z0, z1))
            for s0, s1 in spans:
                if s1 - s0 < 1e-3: continue
                pt = lambda s, z, d: FP(i, z, d) * (1 - s) + FP(j, z, d) * s; u = (lambda s: ((i if i >= sg[0] else i + N) - sg[0] + (jj - i) * s) / (sg[1] - sg[0])) if sg else (lambda s: (sF[i] + (sF[jj] - sF[i]) * s) / BAY2)
                v = (lambda z: 1 - (sg[2] - z) / FJ["sign_drop_m"]) if sg else (lambda z: 1 - (ZR - z) / 20.65); A, B, D, E = pt(s0, z0, .008), pt(s1, z0, .008), pt(s1, z1, .07), pt(s0, z1, .07); n0, n1 = (nt[0] * (1 - s) + nt[1] * s for s in (s0, s1))
                gv = lambda z: 1 - v(z)
                oV += quad(A, B, D, E); oN += quad(n0, n1, n1, n0); oU += quad((u(s0), gv(z0)), (u(s1), gv(z0)), (u(s1), gv(z1)), (u(s0), gv(z1)))
                F, H = pt(s1, z1, 0.), pt(s0, z1, 0.); oV += quad(E, D, F, H); oN += quad(n0, n1, n1, n0); oU += quad((u(s0), gv(z1 - .06 * P)), (u(s1), gv(z1 - .06 * P)), (u(s1), gv(z1 - .25 * P)), (u(s0), gv(z1 - .25 * P)))
    for m, (v, n, u) in out.items():
        V0, N0, U0 = G.tris("optus", m); keep = np.zeros(len(V0), bool)
        if m == "bronze":                                                            # the west volume stands well out from the wall: its cladding stays as it is
            c = V0.mean(1); th = np.arctan2(-c[:, 2] - SH.OC[1], c[:, 0] - SH.OC[0]); o = np.argsort(TH % (2 * np.pi)); i = o[np.searchsorted((TH % (2 * np.pi))[o], th % (2 * np.pi)) % N]; d = ((np.c_[c[:, 0], -c[:, 2]] - EP[i]) * EN[i]).sum(1) - FAC0(i, c[:, 1]); keep = d > .45
        G.put("optus", m, np.r_[V0[keep], np.array(v)], np.r_[N0[keep], np.array(n)], np.r_[U0[keep], np.array(u)]); print("planks", m, len(V0), "->", len(v), "kept", keep.sum())
    return edge


def entrance(G, W, edge):
    """The entrance: the old bay goes; reveals round the stepped edge, glass .6 m back, white columns every 3.43 degrees, rails, the canopy over the doors."""
    for m in ("entrance", "column", "white", "steel", "dark", "storey"):
        V, Nn, U = G.tris("optus", m); c = V.mean(1); a = np.degrees((np.arctan2(c[:, 2] - C[1], c[:, 0] - C[0]) - AX + np.pi) % (2 * np.pi) - np.pi); r = np.hypot(c[:, 0] - C[0], c[:, 2] - C[1]); i = np.array([np.argmin(abs(ANG - x)) for x in a]) if len(a) else a
        h = np.clip(c[:, 1], 0, 40); w = EP[i] + FAC0(i, h)[:, None] * EN[i]; d = r - np.hypot(w[:, 0] - C[0], -w[:, 1] - C[1]); go = (a > -20) & (a < 24.5) & (d > -2.2) & (d < 1.8) & (c[:, 1] < 17.75) | (m == "entrance")
        G.put("optus", m, V[~go], Nn[~go], None if U is None else U[~go]); print("entrance: out", m, go.sum())
    at = lambda a, z, d: (lambda f: FP(int(f) % N, z, d) * (1 - f % 1) + FP((int(f) + 1) % N, z, d) * (f % 1))(float(np.interp(a, A_, I_)))
    k = np.where(abs(ANG) < 60)[0]; o = np.argsort(ANG[k]); A_, I0 = ANG[k][o], k[o]; I_ = np.where(I0 > N / 2, I0 - N, I0).astype(float) if abs(np.diff(I0)).max() > 5 else I0.astype(float)
    st = lambda a, b, n=1.25: np.linspace(a, b, max(1, int(math.ceil((b - a) / n))) + 1)

    def band(m, a0, a1, z0, d0, z1, d1):
        S = st(a0, a1)
        for a, b in zip(S, S[1:]): W.setdefault(m, []).extend(quad(at(a, z0, d0), at(b, z0, d0), at(b, z1, d1), at(a, z1, d1)))
    zs = [LOW - .3] + list(np.arange(5.2, 19.9, 2.0)) + [20.3]
    for z0, z1 in zip(zs, zs[1:]): w = half(z0) + 3.0; band("front_glass", MID - w, MID + w, z0, -2.9, z1, -2.9)      # the dark hall behind the glass

    def flat(m, P, d, deep):                                                           # a pale shape in the hall: its face, and its edges running back
        S = [q for (a0, z0), (a1, z1) in zip(P, P[1:] + P[:1]) for q in ((a0 + (a1 - a0) * f, z0 + (z1 - z0) * f) for f in np.linspace(0, 1, max(1, int(abs(a1 - a0) / 1.25)) + 1)[:-1])]
        c = (sum(a for a, _ in P) / len(P), sum(z for _, z in P) / len(P))
        for (a0, z0), (a1, z1) in zip(S, S[1:] + S[:1]): W.setdefault(m, []).append([at(*c, d), at(a0, z0, d), at(a1, z1, d)]); W[m].extend(quad(at(a0, z0, d), at(a1, z1, d), at(a1, z1, d - deep), at(a0, z0, d - deep)))
    # the two big flights that cross behind the glass, their landings, the floor's white edge either side of them (photo 4a, solved through its camera)
    flat("hall_stair", [(4.5, 11.25), (3.75, 13.0), (-2.96, 3.5), (-.7, 3.5)], -1.4, .5); flat("hall_far", [(-1.25, 11.4), (-.25, 13.0), (5.9, 3.5), (3.7, 3.5)], -2.3, .4)
    flat("hall_edge", [(5.75, 11.5), (5.75, 13.0), (5.4, 14.5), (4.0, 14.5), (3.75, 13.0), (4.5, 11.5)], -1.9, .6); flat("hall_edge", [(-1.25, 14.5), (-3.25, 14.5), (-4.25, 13.25), (-4.25, 11.6), (-1.25, 11.6)], -1.9, .6)
    for P in ([(11.8, 11.5), (11.8, 13.0), (5.75, 13.0), (5.75, 11.5)], [(-4.25, 11.6), (-4.25, 13.2), (-9.4, 13.2), (-9.4, 11.6)], [(9.25, 3.5), (9.25, 6.75), (7.6, 6.75), (6.6, 5.6), (6.6, 3.5)], [(-4.25, 3.5), (-4.25, 5.6), (-5.0, 6.75), (-6.6, 6.75), (-6.6, 3.5)]): flat("hall_far", P, -2.0, .5)
    for i, j, g, z0, z1 in edge: p = lambda z, d: FP(i, z, d) * (1 - g) + FP(j, z, d) * g; W.setdefault("gate_wall", []).extend(quad(p(z0, .02), p(z1, .06), p(z1, -.62), p(z0, -.62)))
    for (h, w), (_, w2) in zip(STEP, STEP[1:]):                                       # undersides where a row steps out over the opening
        if w2 > w:
            for a, b in ((MID - w2, MID - w), (MID + w, MID + w2)) if w else ((MID - w2, MID + w2),): band("gate_wall", a, b, h, .04, h, -.62)
    cols = [ANG[i] for i in range(0, N, 8) if abs(ANG[i] - MID) < 18]
    for a in cols: z1 = next((h for h, w in STEP if w > abs(a - MID) - .4), LOW) + .3; W.setdefault("facade_column", []).extend(tube([at(a, z, -.55) for z in np.linspace(LOW - .1, z1, 9)], .2)[0])
    for z in np.arange(5.2, 19.6, 1.5): w = half(z) + .1; band("facade_rail", MID - w, MID + w, z, -.32, z + .1, -.32); band("facade_lip", MID - w, MID + w, z + .1, -.32, z + .16, -.32)
    for a in [ANG[i] for i in range(4, N, 8) if abs(ANG[i] - MID) < 17]:
        z1 = next((h for h, w in STEP if w > abs(a - MID)), LOW)
        if z1 > 5: P = [at(a, z, -.56) for z in np.linspace(LOW, z1 + .1, 8)]; t = at(a + .03, 10., -.5) - at(a - .03, 10., -.5); W.setdefault("facade_rail", []).extend(x for p, q in zip(P, P[1:]) for x in quad(p - t / 2, p + t / 2, q + t / 2, q - t / 2))
    # the doors, set back under a canopy that runs the opening's width
    e = 16.4; band("front_door", MID - e, MID + e, 0., -1.5, LOW, -1.5); band("front_canopy", MID - e, MID + e, LOW - .55, 1.9, LOW - .1, 2.0); band("front_canopy", MID - e, MID + e, LOW - .1, 2.0, LOW + .05, -.6); band("gate_wall", MID - e, MID + e, LOW - .55, 1.9, LOW - .55, -1.5)
    for s in (-1, 1): a = MID + s * e; W["front_canopy"] += quad(at(a, LOW - .55, 1.9), at(a, LOW - .1, 2.0), at(a, LOW + .05, -.6), at(a, LOW - .55, -.6))
    for a in np.arange(MID - e, MID + e + .1, 1.0): p, q = at(a, 0., -1.42), at(a, LOW - .55, -1.42); t = at(a + .05, 1., -1.42) - at(a - .05, 1., -1.42); W["front_canopy"] += quad(p - t / 2, p + t / 2, q + t / 2, q - t / 2)
    for a, b in ((-40., MID - e), (MID + e, 26.)): band("gate_wall", a, b, 0., .02, LOW + .1, .02)      # the plain wall under the cladding on the street side
    for s in (-1, 1): a = MID + s * e; W["gate_wall"] += quad(at(a, 0., .02), at(a, LOW, .02), at(a, LOW, -1.5), at(a, 0., -1.5))


def frames(G, W):
    """The glass band's framing right round (photo 4a): thin dark rails 1.5 m apart, white columns every half truss bay, every second one carried up to the roof's edge, thin mullions between."""
    head = SH.edge_z(TH) - 4.4
    for m in ("white", "steel", "white_out", "steel_out"):
        if G.prim("optus", m)[1] is None: continue
        V, Nn, U = G.tris("optus", m); p = V.reshape(-1, 3); th = np.arctan2(-p[:, 2] - SH.OC[1], p[:, 0] - SH.OC[0]) % (2 * np.pi); o = np.argsort(TH % (2 * np.pi)); i = o[np.searchsorted((TH % (2 * np.pi))[o], th) % N]
        d = ((np.c_[p[:, 0], -p[:, 2]] - EP[i]) * EN[i]).sum(1) - FAC0(i, p[:, 1]); go = ((d > -.12) & (d < .22) & (p[:, 1] > HB[i] - .3) & (p[:, 1] < head[i] + .1)).reshape(-1, 3).all(1)
        G.put("optus", m, V[~go], Nn[~go], None if U is None else U[~go]); print("glass band: out", m, go.sum(), "of", len(go))
    S = np.arange(0, N, 4); gV, gU = [], []; u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(FP(np.r_[np.arange(N), 0], 30.0), axis=0), axis=1))]; u *= 25 / u[-1]
    for i in S:                                                                       # the glass itself, on the smooth wall: one row of its tone a pane
        j = i + 4; z = [head[k % N] - .1 - 1.5 * np.arange(15) for k in (i, j)]; z[0][0] += .1; z[1][0] += .1
        for m in range(14):
            if max(z[0][m] - HB[i], z[1][m] - HB[j % N]) < -.4: break
            lo = [max(z[k][m + 1], HB[q % N] - .4) for k, q in enumerate((i, j))]; hi = [max(z[k][m], HB[q % N] - .4) for k, q in enumerate((i, j))]; gV += quad(FP(i, lo[0]), FP(j, lo[1]), FP(j, hi[1]), FP(i, hi[0])); v0 = .1277 + .0733 * m; gU += quad((u[i], v0 + .07), (u[j], v0 + .07), (u[j], v0), (u[i], v0))
    gV = np.array(gV); n = np.cross(gV[:, 1] - gV[:, 0], gV[:, 2] - gV[:, 0]); g = np.linalg.norm(n, axis=1) > 1e-6; gV, gU = gV[g], np.array(gU)[g]; th = np.arctan2(-gV[..., 2] - SH.OC[1], gV[..., 0] - SH.OC[0]) % (2 * np.pi); o = np.argsort(TH % (2 * np.pi)); i = o[np.searchsorted((TH % (2 * np.pi))[o], th) % N]
    dz = (FAC(i, gV[..., 1] + .4) - FAC(i, gV[..., 1] - .4)) / .8; n = np.stack([EN[i][..., 0], -dz, -EN[i][..., 1]], -1); G.put("optus", "glass", gV, n / np.linalg.norm(n, axis=-1, keepdims=True), gU); print("glass band", len(gV))
    for m in range(14):
        for i in S:
            j = (i + 4) % N; z = [head[k] - .1 - 1.5 * m for k in (i, j)]
            if min(z[0] - HB[i], z[1] - HB[j]) < .1: continue
            for mat, a, b in (("facade_rail", 0, .1), ("facade_lip", .1, .16)): W.setdefault(mat, []).extend(quad(FP(i, z[0] + a, .1), FP(j, z[1] + a, .1), FP(j, z[1] + b, .1), FP(i, z[0] + b, .1)))
    for i in range(0, N, 8):
        P = [FP(i, z, -.12) for z in np.linspace(HB[i] - .2, head[i], 8)]; W.setdefault("facade_column", []).extend(tube(P, .2)[0])
        if i % 16 == 0: W["facade_column"].extend(tube([P[-1], [EP[i][0] - .35 * EN[i][0], SH.edge_z(TH)[i] - .55, -(EP[i][1] - .35 * EN[i][1])]], .2)[0])
        k = (i + 4) % N; P = [FP(k, z, .07) for z in np.linspace(HB[k] - .2, head[k], 6)]; t = np.array([-EN[k][1], 0, -EN[k][0]]) * .03; W["facade_rail"].extend(x for p, q in zip(P, P[1:]) for x in quad(p - t, p + t, q + t, q - t))


HOLE = {-175: 38, -165: 39, -155: 40, -145: 41, -135: 39, -125: 26, -115: 20, -105: 15, -95: 15, -85: 8, -75: 4, -65: 6, -55: 6, -45: 6, -35: 6, -25: 5, -15: 5, -5: 5, 5: 7, 15: 12, 25: 18, 35: 17, 45: 16, 55: 13, 65: 13, 75: 18, 85: 21, 95: 20, 105: 17, 115: 14, 125: 14, 135: 23, 145: 40, 155: 40, 165: 40, 175: 36}      # how far out from the wall (metres, by ANG) the surrounds' ground has its hole


def apron(W):
    """Paving at the wall's foot, out over the hole in the surrounds' ground: the river's plane showed through it."""
    k = sorted(range(0, N, 4), key=lambda i: ANG[i]); g = np.interp(ANG, list(HOLE), list(HOLE.values()), period=360); f = lambda i, d: np.array([EP[i][0] + d * EN[i][0], .15, -(EP[i][1] + d * EN[i][1])])
    for i, j in zip(k, k[1:] + k[:1]):
        for u, v in ((0, .5), (.5, 1)): W.setdefault("front_apron", []).extend(quad(f(i, -5 + u * (g[i] + 5)), f(i, -5 + v * (g[i] + 5)), f(j, -5 + v * (g[j] + 5)), f(j, -5 + u * (g[j] + 5))))


# ------------------------------------------------------------------------------------------------ the gate pavilions (aerial outlines, clockwise from above; heights photo 4a)
GATES = [[(137.5, -10.), (139.5, -12.), (145.5, -12.), (147., -10.5), (147.3, 28.), (145., 30.5), (138.5, 30.5)], [(117., -76.5), (118.5, -80.), (122., -82.), (125., -79.), (141., -43.), (139.5, -39.5), (133., -38.), (130.5, -40.5)],
         [(-172., -128.), (-139.5, -144.), (-136.5, -143.5), (-133.7, -136.), (-166., -120.5)], [(36., 137.), (38., 134.5), (66.5, 120.), (72., 128.), (69., 131.), (41., 144.)],
         [(-157., 175.), (-148., 163.), (-141.5, 157.5), (-134., 153.), (-118., 147.5), (-115.5, 148.5), (-112.5, 154.), (-124., 159.), (-136., 166.), (-148., 176.), (-152.5, 181.5)]]
SCREENS = [((143.5, -4.1), (143.5, 8.0)), ((137.6, -44.6), (132.7, -55.3))]      # on the two east pavilions' roofs, facing the plaza
FENCE = [[(139.5, -38.5), (142., -29.), (142., -12.)], [(125., -81.5), (127.5, -99.)], [(122.5, -57.), (117., -53.3), (99., -68.), (84., -85.)]]


def inset(P, d):
    P = np.array(P, float); n = len(P); area = sum(P[k][0] * P[(k + 1) % n][1] - P[(k + 1) % n][0] * P[k][1] for k in range(n)); s = 1 if area > 0 else -1; out = []
    for k in range(n):
        a, b = P[k] - P[k - 1], P[(k + 1) % n] - P[k]; a, b = a / np.linalg.norm(a), b / np.linalg.norm(b); na, nb = s * np.array([-a[1], a[0]]), s * np.array([-b[1], b[0]]); m = (na + nb) / max(.35, 1 + na @ nb); out.append(P[k] + m * d)
    return np.array(out)


def fill(P):
    """Ear-clipped triangles of a plain outline."""
    P = [tuple(p) for p in P]; ar = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]); s = 1 if sum(P[k][0] * P[(k + 1) % len(P)][1] - P[(k + 1) % len(P)][0] * P[k][1] for k in range(len(P))) > 0 else -1; T = []
    while len(P) > 3:
        for k in range(len(P)):
            a, b, c = P[k - 1], P[k], P[(k + 1) % len(P)]
            if s * ar(a, b, c) <= 0 or any(s * ar(a, b, p) > 0 and s * ar(b, c, p) > 0 and s * ar(c, a, p) > 0 for p in P if p not in (a, b, c)): continue
            T.append((a, b, c)); del P[k]; break
        else: break
    return T + [tuple(P)]


def pavilions(W):
    up = lambda p, y: np.array([p[0], y, p[1]]); add = lambda m, T: W.setdefault(m, []).extend(T)
    for g, P in enumerate(GATES):
        lip, top, wall = np.array(P, float), inset(P, 1.3), inset(P, 1.7); n = len(P)
        add("gate_roof", [[up(p, 4.23) for p in t] for t in fill(top)]); add("gate_wall", [[up(p, 3.5) for p in t] for t in fill(lip)])
        for k in range(n): j = (k + 1) % n; add("gate_lip", quad(up(lip[k], 3.72), up(lip[j], 3.72), up(top[j], 4.23), up(top[k], 4.23)) + quad(up(lip[k], 3.5), up(lip[j], 3.5), up(lip[j], 3.72), up(lip[k], 3.72))); add("gate_wall", quad(up(wall[k], 0), up(wall[j], 0), up(wall[j], 3.5), up(wall[k], 3.5)))
        k = max(range(n), key=lambda k: np.linalg.norm(wall[(k + 1) % n] - wall[k]) + .01 * abs(((wall[k] + wall[(k + 1) % n]) / 2 - C) @ (wall[k] - C) / 100) if ((wall[(k + 1) % n] + wall[k]) / 2 - C) @ ((wall[(k + 1) % n] + wall[k]) / 2 - lip.mean(0)) > 0 else 0)
        a, b = wall[k], wall[(k + 1) % n]; L = np.linalg.norm(b - a); t = (b - a) / L; o = (a + b) / 2 - lip.mean(0); o -= t * (o @ t); o /= np.linalg.norm(o); m = (a + b) / 2 + o * .05; h = min(6.8, L * .3)      # the ticket window on the side away from the ground
        add("gate_glass", quad(up(m - t * h, .62), up(m + t * h, .62), up(m + t * (h - .8), 1.95), up(m - t * (h - .8), 1.95)))
    for a, b in SCREENS:
        a, b = np.array(a), np.array(b); t = (b - a) / np.linalg.norm(b - a); o = np.array([-t[1], t[0]]); m = (a + b) / 2; h = np.linalg.norm(b - a) / 2
        add("gate_screen", box(up(m, 6.13), [t[0] * h, 0, t[1] * h], [0, 1.5, 0], [o[0] * .45, 0, o[1] * .45]))
        for s in (-.8, -.3, .3, .8): add("gate_fence", box(up(m + t * h * s, 4.4), [t[0] * .1, 0, t[1] * .1], [0, .35, 0], [o[0] * .3, 0, o[1] * .3]))
    for F in FENCE:
        for a, b in zip(F, F[1:]):
            a, b = np.array(a), np.array(b); L = np.linalg.norm(b - a); t = (b - a) / L
            for y in (.25, 1.2, 2.2): add("gate_fence", quad(up(a, y), up(b, y), up(b, y + .05), up(a, y + .05)))
            for s in np.arange(0, L, .3): w = .05 if round(s / .3) % 8 == 0 else .014; p = a + t * s; add("gate_fence", quad(up(p - t * w, .05), up(p + t * w, .05), up(p + t * w, 2.3), up(p - t * w, 2.3)))


# ------------------------------------------------------------------------------------------------ the arbour (aerial: each arch's foot by the ground, a point on it, its foot on the outer side)
ARCH = [((179, -.5), (185, 3), (189.5, 8)), ((172.5, 6), (177, 11), (186, 13.5)), ((166, 14.5), (170, 18), (179, 21)), ((160, 23), (165, 26.5), (174, 29.5)), ((154.5, 31), (160, 35), (169, 38)), ((150, 39), (153, 42.5), (160, 45.5)), ((146, 48.5), (150, 52), (159, 54)),
        ((141.5, 57.5), (144.5, 60.5), (152.5, 63)), ((137, 66), (140, 69), (148, 72)), ((131.5, 74), (135, 77), (142.5, 81)), ((126, 81), (129, 85), (136, 89)), ((120, 88.5), (123, 93), (130.5, 97.5)), ((113.5, 97), (117, 102), (125, 105.5)), ((107.5, 105), (110, 109.5), (118, 113.5)),
        ((100, 111), (103, 117), (109.5, 121)), ((92.5, 119.5), (95.5, 124), (102, 128)), ((83.5, 123.5), (87, 130.5), (92.5, 135)), ((75, 129), (78, 137), (82, 141.5)), ((66, 133), (69, 142), (73, 147)), ((56.5, 137), (59.5, 146), (64, 152.5)), ((48, 142), (50, 149.5), (53.5, 157)),
        ((37.5, 144), (40, 153), (43.5, 161)), ((28.5, 148), (30, 156), (33.5, 163)), ((18.5, 150), (20, 158), (21.5, 165.5)), ((8.5, 151), (9.5, 160), (11.5, 167)), ((-2, 153), (-1, 162), (1, 169)), ((-13, 154), (-12.5, 162), (-11, 169)), ((-24, 154), (-23.5, 162), (-23, 169.5)),
        ((-34, 153), (-34.5, 161), (-34.5, 169)), ((-45, 152), (-45.5, 160.5), (-46, 168.5)), ((-55.5, 151.5), (-56, 160), (-56.5, 168)), ((-66, 151), (-66, 159), (-66, 167.5)), ((-77, 151.5), (-76.5, 159.5), (-75.5, 167.5)), ((-87.5, 153), (-86.5, 161), (-84.5, 168.5)), ((-98, 154), (-97, 162), (-93, 171)),
        ((-108.5, 157.5), (-106, 165), (-102, 172.5)), ((-118, 162.5), (-115, 169), (-109.5, 176)), ((-127.5, 167.5), (-124, 174), (-118, 180)), ((-136, 174.5), (-133, 180), (-124, 186)), ((-144.5, 180), (-141, 186), (-131, 191.5)), ((-152, 187), (-147, 193), (-136, 197.5)), ((-155, 199), (-150, 202), (-140, 204.5)), ((-157.5, 206), (-151, 212), (-141, 209))]


def arbour(W):
    """White steel arches, steep on the ground's side and long on the other, crown 8.4 m on the east side, 7.5 on the south (6.5 at the plaza end); folded plates on cables between them over the crown (photos 4a, 4b, 4d)."""
    rng = np.random.default_rng(4); B = lambda t, a, b, c, d: (1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * b + 3 * (1 - t) * t * t * c + t ** 3 * d; arcs = []

    def arc(k, t):
        a, m, b = (np.array(p, float) for p in ARCH[k]); H = float(np.interp(k, [0, 1, 7, 10, 41, 42], [6.5, 8.4, 8.2, 7.5, 7.5, 6.8])); t = np.asarray(t, float); s = B(t, 0, .02, .5, 1.); h = B(t, 0, 1.23, 1.45, 0) * H; sm = np.clip(np.linalg.norm(m - a) / (np.linalg.norm(m - a) + np.linalg.norm(b - m)), .25, .75)
        q = (m - (1 - sm) ** 2 * a - sm ** 2 * b) / (2 * sm * (1 - sm)); p = (1 - s)[..., None] ** 2 * a + 2 * ((1 - s) * s)[..., None] * q + s[..., None] ** 2 * b; return np.stack([p[..., 0], h, p[..., 1]], -1)
    V, M = [], []
    for k in range(len(ARCH)): T, n = tube(arc(k, np.linspace(0, 1, 15)), .19); V += T; M += n
    W.setdefault("arbour_white", []).extend(V); RIB = np.linspace(.17, .71, 12); tiles = 0
    for k in range(len(ARCH) - 1):
        A, D = arc(k, RIB), arc(k + 1, RIB); up_ = np.gradient(A, axis=0) + np.gradient(D, axis=0)
        for r in range(len(RIB)):
            a, d = A[r], D[r]; L = np.linalg.norm(d - a); c = (d - a) / L; g = up_[r] - c * (up_[r] @ c); g /= np.linalg.norm(g); n = np.cross(c, g); n = n if n[1] > 0 else -n
            sag = lambda s: -.35 * 4 * s * (1 - s); w = np.cross(c, [0, 1., 0]) * .012; W.setdefault("strut_dark", []).extend(x for s0, s1 in ((0, .5), (.5, 1)) for x in quad(a + (d - a) * s0 + [0, sag(s0), 0] - w, a + (d - a) * s0 + [0, sag(s0), 0] + w, a + (d - a) * s1 + [0, sag(s1), 0] + w, a + (d - a) * s1 + [0, sag(s1), 0] - w))
            for s in np.arange(.55 + rng.random() * .6, L - .4, 1.12):
                if rng.random() < .17: continue
                p = a + (d - a) * s / L + [0, sag(s / L), 0]; h, e = .43, .52; f = math.radians(rng.uniform(18, 42)); x = c * h; y = g * math.cos(f) * e; dn = -n * math.sin(f) * e; q = "arbour_gold" if rng.random() < .55 else "arbour_brown"; tiles += 1      # folded along the cable, both leaves hanging
                W.setdefault(q, []).extend(quad(p - x, p + x, p + x + y + dn, p - x + y + dn) + quad(p - x, p + x, p + x - y + dn, p - x - y + dn))
    print("arbour: arches", len(ARCH), "plates", tiles)


def build(G, table):
    """Everything above into finish.py's model; `table` is its colour table for new materials."""
    table.update(NEW); W = {}; e = planks(G); entrance(G, W, e); frames(G, W); apron(W); pavilions(W); arbour(W); n0 = 0
    for m, T in W.items():
        T = np.array(T, float); old = G.tris("portals", m)[0] if m in G.name and G.prim("portals", m)[1] is not None else np.zeros((0, 3, 3)); n0 += len(T)
        if len(old): No = G.tris("portals", m)[1]; n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); L = np.linalg.norm(n, axis=1); g = L > 1e-9; G.put("portals", m, np.r_[old, T[g]], np.r_[No, np.repeat((n[g] / L[g][:, None])[:, None], 3, 1)])
        else: G.put("portals", m, T)
    G.j["materials"][G.name.index("front_glass")]["pbrMetallicRoughness"]["roughnessFactor"] = .4; print("street front", n0, "triangles", {k: len(v) for k, v in W.items()})


def backdrop(src, dst):
    """The gate pavilions leave the backdrop (they stood there as pitched-roof houses), and the service path painted across the plaza as a black road is paved over."""
    import finish, cv2
    G = finish.Glb(src)
    for node in [n["name"] for n in G.j["nodes"] if "mesh" in n]:
        for m in [G.name[p["material"]] for p in G.j["meshes"][G.node(node)["mesh"]]["primitives"]]:
            if not ("house" in m or "block" in m): continue
            V, Nn, U = G.tris(node, m); c = V.mean(1)[:, [0, 2]]; go = np.zeros(len(V), bool)
            for P in GATES: go |= cv2_in(inset(P, -4.0), c)
            if go.any(): G.drop(node, m, go); print("out of the backdrop", node, m, go.sum())
    ROAD = np.array([(100, -112), (108, -122), (168, -84), (208, -14), (196, 6), (160, -48)], float)      # a service road the map drew across the plaza: the aerial has none
    for node, m in (("bg_roads", "road_asphalt"), ("bg_road_lines", "road_line"), ("bg_road_kerbs", "road_kerb")):
        V = G.tris(node, m)[0]; c = V.mean(1)[:, [0, 2]]; go = cv2_in(ROAD, c)
        if m == "road_asphalt":                                                       # shards of road sticking out of the ground: small loose pieces near the stadium (the road is painted on the ground too)
            l = pieces(V); ar = np.bincount(l, np.linalg.norm(np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]), axis=1) / 2); go |= (ar[l] < 60) & (np.hypot(c[:, 0] - C[0], c[:, 1] - C[1]) < 330)
        G.drop(node, m, go); print("out of the backdrop", node, m, go.sum())
    V, _, U = G.tris("bg_near_ground", "ground"); M = np.linalg.lstsq(np.c_[V.reshape(-1, 3)[:, [0, 2]], np.ones(len(V) * 3)], U.reshape(-1, 2), rcond=None)[0]; im = next(i for i in G.j["images"] if i.get("name") == "ground_baked"); a = np.asarray(Image.open(io.BytesIO(G.raw(im["bufferView"]))).convert("RGB")).copy(); H, Wd = a.shape[:2]
    to = lambda P: np.int32(np.round((np.c_[np.array(P, float), np.ones(len(P))] @ M) * [Wd, H])); mask = np.zeros((H, Wd), np.uint8); cv2.fillPoly(mask, [to(ROAD)], 255); lum = a.astype(int).max(2); dark = ((mask > 0) & (lum < 96)).astype(np.uint8); dark = cv2.dilate(dark, np.ones((5, 5), np.uint8)) & (mask > 0); a = cv2.inpaint(a, dark, 9, cv2.INPAINT_TELEA)
    # the plaza's paving, its red, grey and sand swirls and planting beds drawn from the aerial (plaza_plan.png: 0 nothing, 60 red, 120 grey, 180 sand, 240 planting; 2.73 px a metre from x 80, z -125)
    pl = np.asarray(Image.open(os.path.join(HERE, "plaza_plan.png"))); h, w = pl.shape; PX = 4096 / 3000 * 2; X0, Y0 = to([(80, -125)])[0]; X1, Y1 = to([(80 + w / PX, -125 + h / PX)])[0]; base = np.median(a[Y0:Y1, X0:X1][cv2.resize(pl, (X1 - X0, Y1 - Y0), interpolation=cv2.INTER_NEAREST) == 60], 0); tone = {60: (189, 147, 128), 120: (172, 150, 129), 180: (210, 178, 153)}
    mean = np.mean(list(tone.values()), 0); rgb = np.zeros((h, w, 3), np.float32)
    for k, c in tone.items(): rgb[pl == k] = base * (.93, .89, .97) * np.array(c) / mean
    rgb[pl == 240] = (84, 84, 54); al = (pl > 0).astype(np.float32); sm = lambda q: cv2.resize(cv2.GaussianBlur(q, (0, 0), 1.0), (X1 - X0, Y1 - Y0), interpolation=cv2.INTER_AREA); al2 = sm(al)[..., None]; old = a[Y0:Y1, X0:X1].astype(np.float32); a[Y0:Y1, X0:X1] = np.clip(sm(rgb * al[..., None]) + old * (1 - al2), 0, 255).astype(np.uint8)
    t = io.BytesIO(); Image.fromarray(a).save(t, "WEBP", quality=88, method=6); G.j["bufferViews"].append(dict(buffer=0, byteLength=t.tell(), _b=t.getvalue())); im["bufferView"] = len(G.j["bufferViews"]) - 1; print("plaza base colour", base, im.get("mimeType"), t.tell())
    G.save(dst)


def trees(src, dst):
    """The backdrop's trees that stood where the arbour and the pavilions are go (each tree is one closed crown)."""
    import finish
    G = finish.Glb(src); A = np.array(ARCH, float); bands = [np.r_[[A[k, 0]], [A[k + 1, 0]], [A[k + 1, 2]], [A[k, 2]]] for k in range(len(A) - 1)] + [inset(P, -3.) for P in GATES]; n0 = 0
    for node in [n["name"] for n in G.j["nodes"] if "mesh" in n]:
        for m in [G.name[p["material"]] for p in G.j["meshes"][G.node(node)["mesh"]]["primitives"]]:
            V, Nn, U = G.tris(node, m); l = pieces(V)
            w = np.bincount(l); c = V.mean(1); P = np.stack([np.bincount(l, c[:, 0]) / w, np.bincount(l, c[:, 2]) / w], 1); go = np.zeros(len(P), bool)
            for b in bands + [NETS]: go |= cv2_in(b, P)
            R = np.sqrt(np.bincount(l, ((c[:, [0, 2]] - P[l]) ** 2).sum(1)) / w) * 1.4; go |= np.min(np.hypot(P[:, None, 0] - EP[None, ::4, 0], P[:, None, 1] + EP[None, ::4, 1]), 1) < R + 1.0      # crowns reaching into the stadium's wall
            if go.any(): n0 += go.sum(); G.drop(node, m, go[l])
    print("trees out", n0); G.save(dst)


NETS = [(-60, -178), (0, -178), (0, -140), (-60, -140)]                                # the practice nets: no tree stands in them


def pieces(V):
    """Which connected piece each triangle belongs to."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    i = np.unique(np.round(V.reshape(-1, 3), 2), axis=0, return_inverse=True)[1].ravel().reshape(-1, 3); n = i.max() + 1; l = connected_components(coo_matrix((np.ones(2 * len(i)), (np.r_[i[:, 0], i[:, 1]], np.r_[i[:, 1], i[:, 2]])), (n, n)), False)[1][i[:, 0]]; return np.unique(l, return_inverse=True)[1].ravel()


def cv2_in(P, c):
    import cv2
    return np.array([cv2.pointPolygonTest(np.float32(P), (float(x), float(z)), False) >= 0 for x, z in c])


if __name__ == "__main__":
    ap = argparse.ArgumentParser(); ap.add_argument("--backdrop"); ap.add_argument("--trees"); ap.add_argument("--out", required=True); o = ap.parse_args(); backdrop(o.backdrop, o.out) if o.backdrop else trees(o.trees, o.out)
