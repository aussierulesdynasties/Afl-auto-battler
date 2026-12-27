"""The round windows under the roof of the Shane Warne Stand (MCG), and the pale disc at each roof frame.

Photos 07 (2013) and 06 (2022), both cameras solved: three round windows in every bay of the back wall above the top
row, sky through each one. Both photos put them 3.02 m apart in the middle of the bay; photo 07 reads them 0.72 m across.
Their height is the December 2025 photo's, its camera solved from these windows, the light towers and the deck's front edge: 28.75 m
in the model, 1.5 m over the top row's floor. Photo 22 (2023) shows the same row from the ground outside,
in a concrete band under the roof. At each frame a pale disc 0.87 m across hangs 0.44 m higher (photo 07). The discs
carry the bay's number; no photo we hold is sharp enough to trace the numerals, so they are left off.

build.bowl_all calls cut() on the bowl before it is made. The openings are cut out of the wall's own faces.
"""
import math

import numpy as np

GAP, DIA, Z = 3.02, 0.72, 28.75
DISC_D, DISC_UP, DISC_OUT = 0.87, 0.44, 0.05
IN_M, OUT_M, BAND_M, RIM_M, DISC_M = 'sw_soffit', 'glass', 'conc_light', 'steel_dark', 'conc_light'
BAND_Z = Z - 1.58    # the outside concrete band's foot (photo 22)
HALF = DIA / 2 + 0.06  # the square cut out of the wall round each opening
N = 16
WALL = (70.3, 233.7)   # the wall runs between the two video screens (degrees from north)


def _bearing(p): return math.degrees(math.atan2(p[0], p[1])) % 360


def _clip(P, k, lim, keep_low):
    """polygon P (points with uv, [x, y, z, s, u, v], s = metres along the wall) cut at coordinate k = lim"""
    out = []
    for i, p in enumerate(P):
        q = P[(i + 1) % len(P)]; a, b = (p[k] - lim, q[k] - lim) if keep_low else (lim - p[k], lim - q[k])
        if a <= 0: out.append(p)
        if (a < 0 < b) or (b < 0 < a): out.append(p + (q - p) * (a / (a - b)))
    return out if len(out) >= 3 else []


def cut(mb, frames):
    fr = sorted(b for b in frames if WALL[0] - 3 < b < WALL[1] + 0.5); bays = list(zip(fr, fr[1:]))
    wall = []   # the wall's own faces: [index, first bearing, last bearing, foot, top]
    for i, (f, m) in enumerate(zip(mb.F, mb.M)):
        if m not in (IN_M, OUT_M): continue
        P = np.array([mb.V[j] for j in f]); z0, z1 = P[:, 2].min(), P[:, 2].max()
        if z1 < 28.3 or z1 - z0 < 1.0: continue
        bs = [_bearing(p) for p in P]; a, b = min(bs), max(bs)
        if a < WALL[0] - 0.1 or b > WALL[1] + 0.1 or b - a > 2 or b - a < 0.02: continue
        n = np.cross(P[1] - P[0], P[2] - P[0]); L = np.linalg.norm(n)
        if L < 1e-9 or abs(n[2]) / L > 0.05: continue
        wall.append([i, a, b, z0, z1])
    face = {IN_M: [], OUT_M: []}   # each side of the wall as it stands before the cuts: first and last bearing, their radii, foot, top
    for i, a, c, z0, z1 in wall:
        P = np.array([mb.V[j] for j in mb.F[i]]); bs = np.array([_bearing(p) for p in P]); r = np.hypot(P[:, 0], P[:, 1])
        face[mb.M[i]].append((a, c, r[bs < (a + c) / 2].mean(), r[bs >= (a + c) / 2].mean(), z0, z1))
    def at(b, m=IN_M):   # the wall's face at bearing b, inside or outside: (radius, foot, top)
        for a, c, ra, rc, z0, z1 in face[m]:
            if a - 1e-6 <= b <= c + 1e-6: return float(np.interp(b, [a, c], [ra, rc])), z0, z1
    holes = []
    for a, c in bays:
        w = at((a + c) / 2)
        if not w: continue
        st = math.degrees(GAP / w[0])
        for j in (-1, 0, 1):
            b = (a + c) / 2 + j * st; h = at(b); half = math.degrees(HALF / w[0])
            if not h or b - half < WALL[0] or b + half > WALL[1]: continue
            if h[1] < Z - HALF - 0.3 and Z + HALF < h[2] - 0.05: holes.append((b, Z, h[0]))   # none where the rows climb over them
    F, M, UV = [], [], []; dead = set(); nc = 0
    for i, a, c, z0, z1 in wall:
        f, m, uv = mb.F[i], mb.M[i], mb.UV[i]; P = np.array([mb.V[j] for j in f]); r = float(np.hypot(P[:, 0], P[:, 1]).mean())
        near = [h for h in holes if a - 0.5 < h[0] < c + 0.5 and z0 < h[1] < z1]
        if not near and m == IN_M: continue
        S = [np.array([*p, math.radians(_bearing(p)) * r, *(uv[k] if uv is not None else (0, 0))]) for k, p in enumerate(P)]
        parts = [(S, m)] if m == IN_M else [(q, n) for q, n in ((_clip(S, 2, BAND_Z, True), OUT_M), (_clip(S, 2, BAND_Z, False), BAND_M)) if q]
        for hb, hz, _ in near:
            s0, s1 = (math.radians(hb) * r - HALF, math.radians(hb) * r + HALF); nxt = []
            for q, n in parts:
                for k, lim, low in ((3, s0, True), (3, s1, False)):   # beside the square
                    o = _clip(q, k, lim, low)
                    if o: nxt.append((o, n))
                q = _clip(q, 3, s0, False); q = q and _clip(q, 3, s1, True)
                for lim, low in ((hz - HALF, True), (hz + HALF, False)):   # under and over it
                    o = q and _clip(q, 2, lim, low)
                    if o: nxt.append((o, n))
            parts = nxt
        dead.add(i)
        for q, n in parts:
            i0 = len(mb.V); mb.V += [tuple(map(float, p[:3])) for p in q]; F.append(list(range(i0, i0 + len(q)))); M.append(n)
            UV.append([(float(p[4]), float(p[5])) for p in q] if uv is not None and n == m else None); nc += 1
    keep = [k for k in range(len(mb.F)) if k not in dead]
    mb.F = [mb.F[k] for k in keep] + F; mb.M = [mb.M[k] for k in keep] + M; mb.UV = [mb.UV[k] for k in keep] + UV
    for b, z, r in holes: _opening(mb, b, z, r, at)
    nd = 0
    for b in fr:
        h = at_disc(b, holes)
        if not h: continue
        e = math.degrees(DISC_D / 2 / h[0]); w = [at(b + k * e) for k in (-1, -0.5, 0, 0.5, 1)]; w = [x[0] for x in w if x]
        _disc(mb, b, h[1], min(w) - DISC_OUT if w else h[0]); nd += 1   # on the wall behind it, not at the windows' own depth
    print('portholes: %d round windows in %d bays, %d frame discs, %d wall faces cut' % (len(holes), len(bays), nd, len(dead)))


def at_disc(b, holes):
    """radius and height of the frame disc at bearing b: the windows either side, DISC_UP higher"""
    near = sorted(holes, key=lambda h: abs(h[0] - b))[:2]
    if not near or abs(near[0][0] - b) > 4: return None
    if len(near) > 1 and abs(near[1][0] - b) > 4: near = near[:1]
    return min(h[2] for h in near) - DISC_OUT, sum(h[1] for h in near) / len(near) + DISC_UP


def _ring(b, z, r, rad, n=N, half=0.0):
    u = np.array([math.cos(math.radians(b)), -math.sin(math.radians(b)), 0.0]); c = np.array([r * math.sin(math.radians(b)), r * math.cos(math.radians(b)), z])
    return [c + u * rad * math.cos(2 * math.pi * (k + half) / n) + np.array([0, 0, rad * math.sin(2 * math.pi * (k + half) / n)]) for k in range(n)]


def _square(b, z, r, half=HALF):
    """N points round the square, one on the ray of each point of the round opening"""
    out = []
    u = np.array([math.cos(math.radians(b)), -math.sin(math.radians(b)), 0.0]); c = np.array([r * math.sin(math.radians(b)), r * math.cos(math.radians(b)), z])
    for k in range(N):
        a = 2 * math.pi * k / N; x, y = math.cos(a), math.sin(a); t = half / max(abs(x), abs(y)); out.append(c + u * x * t + np.array([0, 0, y * t]))
    return out


def _opening(mb, b, z, r, at):
    n = np.array([math.sin(math.radians(b)), math.cos(math.radians(b)), 0.0])
    def on(P, off, m):   # the points put on the wall's own face there (it runs up to 11 degrees off square), off metres out
        out = []
        for p in P:
            c = _bearing(p); w = at(c, m) or (at(c) and (at(c)[0] + 0.10,)) or (r,); a = math.radians(c); out.append(np.array([(w[0] + off) * math.sin(a), (w[0] + off) * math.cos(a), p[2]]))
        return out
    def quad(P, m, toward):
        P = [np.asarray(p) for p in P]; k = np.cross(P[1] - P[0], P[2] - P[0]); mb.face(P if k @ toward > 0 else P[::-1], m)
    for side, off, m, d, hf in ((IN_M, -0.01, IN_M, -n, HALF + 0.04), (OUT_M, 0.01, BAND_M, n, HALF + 0.04)):   # the plate round the opening, each side, lapping the wall
        A, Q = on(_ring(b, z, r, DIA / 2), off, side), on(_square(b, z, r, hf), off, side)
        for k in range(N): quad([A[k], A[(k + 1) % N], Q[(k + 1) % N], Q[k]], m, d)
    A, B, C = on(_ring(b, z, r, DIA / 2), -0.01, IN_M), on(_ring(b, z, r, DIA / 2), 0.05, OUT_M), on(_ring(b, z, r, DIA / 2 + 0.05), 0.05, OUT_M)
    c = np.array([r * n[0], r * n[1], z])
    for k in range(N):
        j = (k + 1) % N; mid = (A[k] + A[j]) / 2 - c
        quad([A[k], A[j], B[j], B[k]], IN_M, -mid)     # the opening's edge
        quad([B[k], B[j], C[j], C[k]], RIM_M, n)        # the rim outside


def _disc(mb, b, z, r):
    n = np.array([math.sin(math.radians(b)), math.cos(math.radians(b)), 0.0]); P = _ring(b, z, r, DISC_D / 2)
    k = np.cross(P[1] - P[0], P[2] - P[0]); mb.face(P if k @ -n > 0 else P[::-1], DISC_M)
