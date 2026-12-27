"""WACA, Perth, as in its AFL years (1990 to 2000), rebuilt on the measured plan with real stepped rows and seats.

    python tools/grounds/waca/polish.py ORIGINAL.glb OUTDIR [PART1.glb PART2.glb backdrop_trees.bin]
    # writes waca.glb and seats_*.bin there; with the last three also the land round it (car parks, bays, cars, map colours, street trees)

ORIGINAL.glb is the ground as build.py left it: all of it is taken out and built here (the paints are kept).
Plan and heights: three 1987 aerials and the 1992 one solved together (towers, wicket square, aisles, roof corners; about
half a metre), then the 1987 photo from the field for the two northern stands (cameras and points: README.md). Plan metres
x east, y north, z up; the model has z = -y. Lillee-Marsh Stand (1988): the 1992 aerial and today's aerial.
"""
import io, sys
from pathlib import Path
import numpy as np
from PIL import Image
sys.path.insert(0, str(Path(__file__).resolve().parents[1]) if (Path(__file__).resolve().parents[1] / "glbkit.py").exists() else "D:/Temp/claude/wt_two/tools/grounds")
from glbkit import Kit, quad

rng = np.random.default_rng(7)
k = Kit(sys.argv[1]); OUT = Path(sys.argv[2])
for p in {(p.node, p.mat) for p in k.prims}:
    if p[1] not in ("land", "road", "path"): k.drop(*p)

# ------------------------------------------------------------------------------------------------ paints
def noise(col, amp=7, size=256, blot=3):
    a = np.array(col, float)[None, None] + np.asarray(Image.fromarray((rng.random((size // 16, size // 16)) * 255).astype("u1")).resize((size, size), 3), float)[..., None] / 255 * 2 * blot - blot + rng.normal(0, amp, (size, size, 1))
    f = io.BytesIO(); Image.fromarray(a.clip(0, 255).astype("u1")).save(f, "PNG"); return f.getvalue()
k.paint("wa_step", tex=noise((176, 170, 158), 6), rough=.95)          # terrace concrete
k.paint("wa_bank", tex=noise((104, 121, 72), 9, blot=9), rough=1.0)   # the grass banks
k.paint("wa_yard", tex=noise((112, 108, 102), 6, blot=6), rough=.95)  # bitumen round the stands
k.paint("wa_fence", (92, 98, 100), rough=.6, metal=.2)
k.paint("wa_steel", (188, 190, 190), rough=.55, metal=.3)
k.paint("wa_panel", tex=noise((226, 228, 230), 3, blot=2), rough=.7)  # white painted concrete and sheet
k.paint("wa_beige", (196, 186, 160), rough=.8)
k.paint("wa_blueroof", tex=noise((168, 186, 208), 4), rough=.5, metal=.15)
k.paint("wa_greyroof", tex=noise((138, 134, 128), 5), rough=.6, metal=.15)
k.paint("wa_under", (150, 150, 146), rough=.8)                        # roof sheets from below
k.paint("wa_brick", (138, 66, 48), rough=.9)
k.paint("wa_rail", (214, 176, 40), rough=.5)
k.paint("wa_dark", (38, 38, 42), rough=.6)
k.paint("wa_glass", (52, 60, 68), rough=.15, metal=.35)
k.paint("wa_shaft", tex=noise((170, 174, 181), 4, blot=4), rough=.85)
k.paint("wa_ebrick", tex=noise((166, 114, 76), 7, blot=4), rough=.9)      # the Inverarity Stand's tan brick
k.paint("wa_eband", (150, 149, 153), rough=.8)                         # and the grey sheets under its eaves
k.paint("wa_red", (190, 38, 48), rough=.6); k.paint("wa_black", (46, 47, 48), rough=.8); k.paint("wa_slot", (20, 20, 22), rough=.8); k.paint("wa_plate", (72, 74, 70), rough=.7); k.paint("wa_frame", (118, 108, 98), rough=.7)      # the scoreboard
k.paint("wa_box", (184, 194, 194), rough=.7)      # the box fronts
k.paint("wa_slab", tex=noise((204, 187, 160), 5, blot=6), rough=.95)      # the pale slab it stands on
k.paint("lamp_lens", (236, 240, 242), rough=.25)

G = {}
def emit(mat, tris, node="stands", uv=None, tile=4.0):
    """plan triangles (n, 3, 3) into the model; texture laid flat on each face, tile metres to a picture"""
    t = np.asarray(tris, float).reshape(-1, 3, 3)
    if not len(t): return
    n = np.abs(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])); a = n.argmax(1)
    if uv is None: uv = np.where((a == 2)[:, None, None], t[..., [0, 1]], np.where((a == 0)[:, None, None], t[..., [1, 2]], t[..., [0, 2]])) / tile
    G.setdefault((node, mat), []).append((np.stack([t[..., 0], t[..., 2], -t[..., 1]], -1), uv))
SEATS = {}
def seat(col, P, N):
    """P (n, 3) plan points on the tread, N (n, 2) the way a back faces (out from the ground)"""
    P, N = np.asarray(P, float).reshape(-1, 3), np.asarray(N, float).reshape(-1, 2)
    z = np.stack([N[:, 0], 0 * N[:, 0], -N[:, 1]], 1); y = np.tile([0., 1, 0], (len(P), 1)); x = np.cross(y, z); p = np.stack([P[:, 0], P[:, 2], -P[:, 1]], 1)
    SEATS.setdefault(col, []).append(np.stack([x, y, z, p], 2).reshape(-1, 12))

# ------------------------------------------------------------------------------------------------ frames
FENCE_PTS = [(-73.9, .9), (-72.6, 14.5), (-67, 28.5), (-58.4, 39.6), (-47.6, 48.9), (-37.6, 55), (-25.5, 59.3), (-10.8, 62.3), (10, 63.4), (27, 62.3), (41.5, 59.4), (58.8, 51.6), (73, 41), (84.4, 29), (92.3, 14), (95.2, .9), (94.2, -15.8), (90.2, -29),
             (83.8, -39.5), (76.4, -49.3), (62.7, -60), (47.2, -66.6), (26.4, -71.8), (9.7, -72.7), (-11.5, -71), (-27.6, -67), (-46, -57.4), (-59, -47.6), (-68.5, -33), (-73, -18.5), (-74.6, -8.4)]
FC = np.array([10.5, -4.5])
class Ring:
    """the fence line: s metres along it (0 at the south, clockwise: west, north, east), d metres out from it"""
    def __init__(self):
        q = np.array(FENCE_PTS) - FC; a = np.arctan2(q[:, 1], q[:, 0]); r = np.hypot(*q.T); B = lambda t: np.stack([np.ones_like(t)] + [f(i * t) for i in range(1, 6) for f in (np.cos, np.sin)], 1)
        w = np.linalg.lstsq(np.r_[B(a), np.diag([0] + [.02 * i ** 2 for i in range(1, 6) for _ in (0, 1)])], np.r_[r, np.zeros(11)], rcond=None)[0]
        t = -np.pi / 2 - np.linspace(0, 2 * np.pi, 7201); self.p = FC + (B(t) @ w)[:, None] * np.stack([np.cos(t), np.sin(t)], 1); self.err = np.abs(B(a) @ w - r).max()
        self.s = np.r_[0, np.hypot(*np.diff(self.p, axis=0).T).cumsum()]; self.L = self.s[-1]; g = np.gradient(self.p, axis=0); g[0] = g[-1] = self.p[1] - self.p[-2]; g /= np.hypot(*g.T)[:, None]; self.n = np.stack([-g[:, 1], g[:, 0]], 1)
        if ((self.p - FC) * self.n).sum() < 0: self.n = -self.n
    def at(self, s, d=0.):
        s = np.asarray(s, float) % self.L; f = lambda c: np.interp(s, self.s, c); P = np.stack([f(self.p[:, 0]), f(self.p[:, 1])], -1); N = np.stack([f(self.n[:, 0]), f(self.n[:, 1])], -1); return P + N * np.asarray(d, float)[..., None], N
    def of(self, x, y): i = ((self.p - (x, y)) ** 2).sum(1).argmin(); return float(self.s[i])
    def cuts(self, a, b, step=2.5): return np.linspace(a, b, max(2, int(np.ceil(abs(b - a) / step)) + 1))
    def spread(self, a, b, d, pitch):
        """places along the row at depth d between a and b, pitch apart, centred"""
        s = np.linspace(a, b, max(2, int(abs(b - a) / .1))); P = self.at(s, np.full(len(s), d))[0]; l = np.r_[0, np.hypot(*np.diff(P, axis=0).T).cumsum()]; n = int(l[-1] / pitch + 1e-6)
        return np.interp((l[-1] - n * pitch) / 2 + pitch * (np.arange(n) + .5), l, s) if n > 0 else np.zeros(0)
class Rect:
    """a straight stand: s along its front, d back from it (away from the ground)"""
    def __init__(self, a, b): self.a = np.array(a, float); e = np.array(b, float) - a; self.L = float(np.hypot(*e)); self.e = e / self.L; self.n = np.array([-self.e[1], self.e[0]])
    def at(self, s, d=0.): s, d = np.broadcast_arrays(np.asarray(s, float), np.asarray(d, float)); return self.a + s[..., None] * self.e + d[..., None] * self.n, np.broadcast_to(self.n, s.shape + (2,))
    def cuts(self, a, b, step=0): return np.array([a, b], float)
    def spread(self, a, b, d, pitch): n = int((b - a) / pitch + 1e-6); return (a + b) / 2 + pitch * (np.arange(n) - (n - 1) / 2)
    def inv(self, x, y): q = np.stack([np.asarray(x, float), np.asarray(y, float)], -1) - self.a; return q @ self.e, q @ self.n
def pts(M, s, d, z): P = M.at(s, d)[0]; return np.concatenate([P, np.broadcast_to(np.asarray(z, float), P.shape[:-1])[..., None]], -1)
def sweep(M, a, b, prof, mat, node="stands", step=2.5, close=False, **kw):
    """the line prof [(d, z), ...] drawn along the stand from a to b"""
    prof = list(prof) + ([prof[0]] if close else []); s = M.cuts(a, b, step); d, z = np.array(prof, float).T
    P = pts(M, s[:, None] + 0 * d, d[None] + 0 * s[:, None], z[None] + 0 * s[:, None]); A, B, C, D = P[:-1, :-1], P[1:, :-1], P[1:, 1:], P[:-1, 1:]
    emit(mat, np.concatenate([np.stack([A, B, C], -2).reshape(-1, 3, 3), np.stack([A, C, D], -2).reshape(-1, 3, 3)]), node, **kw)
def ears(P):
    P = [np.array(p, float) for p in P]; x = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]); area = sum(P[i - 1][0] * P[i][1] - P[i][0] * P[i - 1][1] for i in range(len(P)))
    if area < 0: P = P[::-1]
    I = list(range(len(P))); T = []
    while len(I) > 3:
        for q in range(len(I)):
            a, b, c = I[q - 1], I[q], I[(q + 1) % len(I)]
            if x(P[a], P[b], P[c]) <= 1e-9: continue
            if any(x(P[a], P[b], P[i]) >= -1e-9 and x(P[b], P[c], P[i]) >= -1e-9 and x(P[c], P[a], P[i]) >= -1e-9 for i in I if i not in (a, b, c)): continue
            T.append((P[a], P[b], P[c])); I.pop(q); break
        else: I.pop(next((q for q in range(len(I)) if abs(x(P[I[q - 1]], P[I[q]], P[I[(q + 1) % len(I)]])) <= 1e-9), 0))
    T.append(tuple(P[i] for i in I)); return np.array(T)
def end(M, s, poly, mat, node="stands", th=0.):
    """a flat side: the shape poly [(d, z), ...] at s, th thick"""
    T = ears(poly)
    for q in ((s,) if not th else (s - th / 2, s + th / 2)): emit(mat, pts(M, np.full(T.shape[:2], q), T[..., 0], T[..., 1]), node)
    if th: sweep(M, s - th / 2, s + th / 2, poly, mat, node, close=True)
def bx(M, s0, s1, d0, d1, z0, z1, mat, node="stands", step=2.5):
    """a block between s0-s1, d0-d1, z0-z1"""
    p = [(d0, z0), (d1, z0), (d1, z1), (d0, z1)]; sweep(M, s0, s1, p, mat, node, step, close=True); end(M, s0, p, mat, node); end(M, s1, p, mat, node)
def bar(a, b, w, h, mat, node="stands"):
    """a square bar between two plan points"""
    a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.linalg.norm(b - a); s = np.cross(d, (0, 0, 1.) if abs(d[2]) < .98 else (1., 0, 0)); s /= np.linalg.norm(s); u = np.cross(s, d); c = [i * s * w / 2 + j * u * h / 2 for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    emit(mat, np.concatenate([quad(a + c[i], a + c[(i + 1) % 4], b + c[(i + 1) % 4], b + c[i]) for i in range(4)] + [quad(*[a + q for q in c]), quad(*[b + q for q in c])]), node)
def rail(M, line, h=1.0, mat="wa_steel", posts=2.0, w=.05, mid=True, node="rails"):
    """a handrail over the line [(s, d, z), ...] of floor points"""
    P = np.array(line, float); W = pts(M, P[:, 0], P[:, 1], P[:, 2])
    for a, b in zip(W, W[1:]):
        for f in ((h, h * .5) if mid else (h,)): bar(a + (0, 0, f), b + (0, 0, f), w, w, mat, node)
        n = max(1, int(round(np.linalg.norm(b - a) / posts)))
        for i in range(n + 1): q = a + (b - a) * i / n; bar(q, q + (0, 0, h), w * .9, w * .9, mat, node)
def rows(M, a, b, d0, z0, n, p, r, aisles, col, aw=1.4, mat="wa_step", pitch=.52, skip=None, back=None, noseat=()):
    """n stepped rows from a to b: the first tread at d0, z0; aisles [s, ...] aw wide with a step or more a row; seats between. col a name, or f(s, row)"""
    prof = [(d0, z0 - r)]
    for i in range(n): prof += [(d0 + i * p, z0 + i * r), (d0 + (i + 1) * p, z0 + i * r)]
    sweep(M, a, b, prof, mat, "rows"); st = int(np.ceil(r / .192)) - 1
    for q in aisles:
        for i in range(1, n):
            for j in range(1, st + 1):      # the aisle's own steps, up against the next row
                t = .29 * (st + 1 - j) if st < 3 else .26 * (st + 1 - j); dd = d0 + i * p; bx(M, q - aw / 2, q + aw / 2, dd - t, dd, z0 + (i - 1) * r, z0 + (i - 1) * r + r * j / (st + 1), "wa_panel" if st else mat, "rows", 9)
    cut = [a + .12] + [v for q in aisles for v in (q - aw / 2, q + aw / 2)] + [b - .12]
    for i in range(n):
        if i in noseat: continue
        for u, v in zip(cut[::2], cut[1::2]):
            if v - u < .5: continue
            s = M.spread(u, v, d0 + (i + .5) * p, pitch)
            if skip is not None: s = s[~np.array([skip(q, i) for q in s], bool)] if len(s) else s
            if not len(s): continue
            P, N = M.at(s, np.full(len(s), d0 + i * p + .06)); P = np.c_[P, np.full(len(s), z0 + i * r)]; c = np.array([col(q, i) if callable(col) else col for q in s])
            for m in set(c): seat(m, P[c == m], N[c == m])
    return d0 + n * p, z0 + (n - 1) * r

def wall(M, a, b, d, z0, z1, holes, mat, node, back="wa_glass", rec=.18, bars=0.):
    """an upright wall at depth d with real openings [(s0, s1, z0, z1), ...], each with its sides and a pane rec behind; bars: an upright every so many metres"""
    S_ = sorted({a, b} | {v for h in holes for v in h[:2]}); Z_ = sorted({z0, z1} | {v for h in holes for v in h[2:]})
    for u, v in zip(S_, S_[1:]):
        for p, q in zip(Z_, Z_[1:]):
            m = ((u + v) / 2, (p + q) / 2)
            if not any(h[0] < m[0] < h[1] and h[2] < m[1] < h[3] for h in holes): sweep(M, u, v, [(d, p), (d, q)], mat, node)
    for u, v, p, q in holes:
        sweep(M, u, v, [(d + rec, p), (d + rec, q)], back, node); sweep(M, u, v, [(d, p), (d + rec, p)], mat, node); sweep(M, u, v, [(d, q), (d + rec, q)], mat, node)
        for x in (u, v): end(M, x, [(d, p), (d + rec, p), (d + rec, q), (d, q)], mat, node)
        if bars: [bx(M, x - .035, x + .035, d + rec - .07, d + rec, p, q, "wa_panel", node, 9) for x in np.linspace(u, v, max(2, round((v - u) / bars) + 1))[1:-1]]
def face(M, poly, d0, d1, mat, node):
    """the outline poly [(s, z), ...] seen from the front, from d0 back to d1"""
    T = ears(poly)
    for d in (d0, d1): emit(mat, pts(M, T[..., 0], np.full(T.shape[:2], d), T[..., 1]), node)
    q = np.array(list(poly) + [poly[0]], float); A, B = pts(M, q[:, 0], np.full(len(q), d0), q[:, 1]), pts(M, q[:, 0], np.full(len(q), d1), q[:, 1]); emit(mat, np.concatenate([quad(A[i], A[i + 1], B[i + 1], B[i]) for i in range(len(q) - 1)]), node)

# ------------------------------------------------------------------------------------------------ the bowl
R = Ring(); print("fence off the traced points by at most %.2f m, %.1f m round" % (R.err, R.L)); S = R.of
D0, Z0, P, RR = 1.35, .34, .84, .17
def fence():
    for a, b in zip(R.cuts(0, R.L, 2.4), R.cuts(0, R.L, 2.4)[1:]):
        sweep(R, a, b, [(.0, 0), (.0, .98), (.05, .98), (.05, 0)], "wa_fence", "fence"); sweep(R, a, b, [(-.02, .98), (-.02, 1.06), (.08, 1.06), (.08, .98)], "wa_panel", "fence", close=True); p = R.at(a, .09)[0]; bar((*p, 0), (*p, 1.0), .07, .07, "wa_panel", "fence")
    sweep(R, 0, R.L, [(-5, -.02), (-.3, .0)], "wa_bank", "banks")      # grass under the turf's own edge: the match's oval is not quite this one
    sweep(R, 0, R.L, [(-.35, .012), (.05, .03), (D0, .1), (D0, Z0 - RR)], "wa_step", "rows")
fence()
def terrace(a, b, aisles, n, col, wall=1.1, wallmat="wa_panel", ground=1.2, gaps=True, **kw):
    """rows, then a walk 1.6 m deep behind the last one and a wall behind that, open at the head of each aisle"""
    d, z = rows(R, a, b, D0, Z0, n, P, RR, aisles, col, **kw); sweep(R, a, b, [(d, z), (d + 1.6, z)], "wa_step", "rows")
    if wall: sweep(R, a, b, [(d + 1.6, ground), (d + 1.6, z + wall), (d + 1.76, z + wall), (d + 1.76, ground)], wallmat, "rows")
    for q in aisles: rail(R, [(q + .62, D0 + P * 1.5, Z0 + RR), (q + .62, D0 + P * (n - .5), Z0 + RR * (n - 1))], .95, posts=2.5) if n > 6 and False else None
    return d, z
def ramp(a, b, d1, z1, mat="wa_step"):
    """a pale flat way up through the terrace, with a rail each side"""
    sweep(R, a, b, [(D0 - .3, .09), (d1, z1), (d1 + 1.6, z1)], mat, "rows")
    for q in (a + .08, b - .08): sweep(R, q - .07, q + .07, [(D0, -.1), (D0, .5), (d1, z1 + .35), (d1, -.1)], "wa_panel", "rows"); end(R, q, [(D0, -.1), (D0, .5), (d1, z1 + .35), (d1, -.1)], "wa_panel", "rows"); rail(R, [(q, D0, .1), (q, d1, z1)], 1.05, posts=2.2)
W0, W1 = S(-28.5, -69), S(-73.9, 9.3); WA = [S(*q) for q in ((-37.3, -62.9), (-48, -56.8), (-57.2, -48.8), (-64.2, -39.7), (-70.8, -30.1), (-74, -19.6), (-75.7, -8.4), (-74.8, 3.3))]
terrace(W0, W1, WA, 15, "seat_wa_brown", ground=1.0)
G1 = S(-25.5, 59.6); GA = [S(*q) for q in ((-71.5, 15), (-66.3, 25.2), (-59.7, 35.2), (-51, 45.5), (-41.6, 52.5), (-32, 57.3))]; GM = S(-66.3, 25.2) - .7
terrace(W1, GM, GA[:1], 14, "seat_wa_green", ground=1.0); terrace(GM, G1 - 1.6, GA[1:], 11, "seat_wa_green", wall=1.25)
ramp(G1 - 1.6, G1 + .6, D0 + 11 * P, Z0 + 10 * RR)
T1 = S(62, 49.5); TA = [S(*q) for q in ((-17.5, 61), (-5, 63), (8, 63.5), (20, 63), (31, 61.7), (43, 58.8), (54, 54.5))]; TP = S(20, 63)
terrace(G1 + .6, TP, TA[:3], 15, "seat_wa_tan", wall=0); terrace(TP, T1, TA[4:], 11, "seat_wa_tan", wall=0)
N0, N1 = S(88.3, 26.5), S(92, 19.5); OA = [S(70, 43.5), S(79, 35)]
rows(R, T1, N0, D0, Z0, 7, P, RR, OA, "seat_wa_old"); rows(R, T1, N0, D0 + 7 * P + 1.0, Z0 + 7 * RR, 9, P, RR, OA, "seat_wa_bench"); sweep(R, T1, N0, [(D0 + 7 * P, Z0 + 6 * RR), (D0 + 7 * P + 1.0, Z0 + 6 * RR)], "wa_step", "rows")
ramp(N0, N1, D0 + 15 * P, Z0 + 14 * RR)
E0, E1 = S(95.2, -16.6), S(95.1, -20.6); terrace(N1, E0, [S(94, 11), S(95.4, -2)], 15, "seat_wa_tan", ground=1.1)
ramp(E0, E1, D0 + 15 * P, Z0 + 14 * RR)
E9 = S(46.6, -67.2); terrace(E1, E9, [S(91.1, -29.6), S(84.4, -39), S(77.8, -48.8), S(68.1, -55.8), S(58, -62.4)], 15, "seat_wa_clay", ground=1.1)
DB, ZB = D0 + 15 * P + 1.76, Z0 + 14 * RR
# the banks behind the west and south-east terraces: grass from the walk's wall down to the street side (1987 and 1992 aerials)
def bank(a, b, wa, wb, z1=1.2):
    """grass from behind the terrace's wall down to a low white wall wa (at a) to wb (at b) metres out"""
    s = R.cuts(a, b, 3); w = np.interp(s, [a, b], [wa, wb]); Q = [(DB + 0 * w, ZB - .25 + 0 * w), (DB + np.minimum(2.5, w * .3), ZB - .2 + 0 * w), (DB + w, z1 + 0 * w), (DB + w, z1 + 1.1 + 0 * w), (DB + w + .15, z1 + 1.1 + 0 * w), (DB + w + .15, z1 - .5 + 0 * w)]
    for i, m in enumerate(("wa_bank", "wa_bank", "wa_panel", "wa_panel", "wa_panel")): A, B = pts(R, s, *Q[i]), pts(R, s, *Q[i + 1]); emit(m, np.concatenate([quad(A[k], A[k + 1], B[k + 1], B[k]) for k in range(len(s) - 1)]), "banks")
    for q, v in ((a, wa), (b, wb)): end(R, q, [(DB, .5), (DB, ZB - .25), (DB + min(2.5, v * .3), ZB - .2), (DB + v, z1), (DB + v, .5)], "wa_panel", "banks")
bank(S(-50, -55), S(-74, 6), 2.6, 11); bank(E1 + 3, S(79, -47.5), 9, 14); bank(S(76, -50.5), E9 - 5, 14, 12)
sweep(R, S(79, -47.5), S(76, -50.5), [(DB, ZB - .3), (DB + 14, 1.22)], "wa_step", "banks")      # the path between the two hills

# ------------------------------------------------------------------------------------------------ Lillee-Marsh Stand (1988)
def lillee():
    a, b = E9 - R.L + .2, W0 - .2; N = "lillee_marsh"; L = b - a; AI = a + L * (np.arange(1, 8) / 8); F, B = 9.6, 21.2
    a2, b2 = a + .6, b - .6
    rows(R, a2, b2, D0, Z0, 14, P, RR, list(AI), "seat_wa_lgreen"); d, z = D0 + 14 * P, Z0 + 13 * RR; sweep(R, a2, b2, [(d, z), (d + 2.2, z)], "wa_step", N); sweep(R, a2, b2, [(d + 2.2, 0), (d + 2.2, 5.6)], "wa_beige", N)
    for q in AI:      # the doorways at the head of each aisle between white wing walls
        bx(R, q - .7, q + .7, d + 2.12, d + 2.24, z, z + 2.3, "wa_dark", N, 9)
        for t in (-.85, .85): end(R, q + t, [(d - 3.4, Z0 + 9 * RR), (d - 3.4, Z0 + 9 * RR + .95), (d - .6, z + 1.35), (d - .6, z)], "wa_panel", N, .14)
    # the upper deck: 14 rows, a doorway through it on every second aisle
    n, p, r, zf = 14, .8, .375, 5.0; VO = list(AI[::2]) if len(AI) % 2 else list(AI)
    rows(R, a2, b2, F + .25, zf, n, p, r, list(AI), "seat_wa_navy", skip=lambda s, i: (2 <= i <= 6 and min(abs(s - v) for v in VO) < 1.35) or (i >= 12 and .25 < (s - a) / L < .65), mat="wa_step")
    for v in VO:
        q0, q1 = F + .25 + 2 * p, F + .25 + 7 * p
        for t in (-1.2, 1.2): end(R, v + t, [(q0, zf + 2 * r), (q0, zf + 2 * r + 1.0), (q1, zf + 7 * r + .9), (q1, zf + 6 * r)], "wa_beige", N, .14)
        bx(R, v - 1.13, v + 1.13, q1 - .1, q1, zf + 3.4 * r, zf + 7 * r + .9, "wa_dark", N, 9)
    db, zb = F + .25 + n * p, zf + (n - 1) * r
    sweep(R, a, b, [(F, 4.35), (F, 5.55), (F + .16, 5.55), (F + .16, 4.35)], "wa_panel", N, close=True); rail(R, [(q, F + .08, 5.55) for q in R.cuts(a, b, 6)], .35, "wa_rail", 3, mid=False)
    sweep(R, a, b, [(F + .1, 4.4), (F + 5.5, 4.75), (db, zb - .45), (db + .2, zb - .45)], "wa_beige", N)      # its underside
    sweep(R, a, b, [(db, zb), (db + 1.4, zb)], "wa_step", N); g = db + 1.4
    # the wall behind the walk (December 2004 photos): white, a low dark strip at its eastern end, five windows at the western, a glass strip under the roof, and the glazed media box standing forward over the walk
    at = lambda t: a + L * t; zw = [(at(t) - .85, at(t) + .85, zb + 1.15, zb + 2.25) for t in (.718, .757, .804, .85, .975)]
    wall(R, a, b, g, zb, 15.25, [(at(.02), at(.23), zb + .95, zb + 2.1), (at(.27), at(.78), 13.0, 14.45)] + zw, "wa_panel", N, bars=2.4)
    b0, b1, f, zf_ = at(.27), at(.645), db - 2 * p + .05, zb - 2 * r; wall(R, b0, b1, f, zf_, zb + 2.95, [(b0 + .15, b1 - .15, zb + .75, zb + 2.8)], "wa_panel", N, rec=.1, bars=2.2); sweep(R, b0, b1, [(f - .12, zb + 2.95), (f - .12, zb + 3.12), (g, zb + 3.12), (g, zb + 2.95)], "wa_panel", N, close=True)
    for q in (b0, b1): end(R, q, [(f, zf_), (f, zb + 2.95), (g, zb + 2.95), (g, zf_)], "wa_panel", N, .12)
    t0, t1, dt = at(.43), at(.595), f - .5; q = np.linspace(t0, t1, 11); lo, hi = pts(R, q, 0 * q + dt, 0 * q + 13.05), pts(R, q, 0 * q + dt, 0 * q + 13.75)      # the white lattice hung before it
    for i in range(10): [bar(u[i], u[i + 1], .11, .11, "wa_panel", N) for u in (lo, hi)]; bar(*((lo[i], hi[i + 1]) if i % 2 else (hi[i], lo[i + 1])), .07, .07, "wa_panel", N)
    for i in (0, 5, 10): bar(lo[i], (*hi[i][:2], 15.0), .1, .1, "wa_panel", N)
    # roof: white, falling a little to the back, tapered beams under it, the raised middle
    RF, RBK = 8.0, 28.4; zr = lambda d: 16.6 - (d - RF) * .092
    sweep(R, a - .5, b + .5, [(RF, zr(RF)), (RBK, zr(RBK))], "roof", N); sweep(R, a - .5, b + .5, [(RF, zr(RF) - .5), (g, zr(g) - .5)], "wa_under", N); sweep(R, a - .5, b + .5, [(RF, zr(RF)), (RF, zr(RF) - .5)], "wa_panel", N)
    for q in (a - .5, b + .5): end(R, q, [(RF, zr(RF) - .5), (RF, zr(RF)), (RBK, zr(RBK)), (RBK, zr(RBK) - .5)], "wa_panel", N)
    for q in R.cuts(a + .4, b - .4, 7.2): end(R, q, [(RF + .3, zr(RF) - .52), (RF + .3, zr(RF) - .8), (g, zr(g) - 1.5), (g, zr(g) - .52)], "wa_panel", N, .25)
    r0, r1 = S(-11, -71) , S(32, -70) - R.L
    sweep(R, r1, r0, [(17, zr(17)), (18.5, 17.3), (27, 17.3), (27.6, zr(27))], "roof", N); [end(R, q, [(17, zr(17)), (18.5, 17.3), (27, 17.3), (27.6, zr(27))], "wa_panel", N) for q in (r0, r1)]
    for q in list(R.cuts(a + 3, r1 - 3, 7)) + list(R.cuts(r0 + 3, b - 3, 7)):      # yellow stays over the roof beside it (1992 photo)
        x = pts(R, [q, q, q], [16.5, 19, 24], [zr(16.5), zr(19) + 1.9, zr(24)]); bar(x[0], x[1], .14, .14, "wa_rail", N); bar(x[1], x[2], .14, .14, "wa_rail", N); bar((x[1][0], x[1][1], zr(19)), x[1], .3, .3, "wa_panel", N)
    # back and the two white end walls with their stairs
    sweep(R, a, b, [(27.8, .8), (27.8, zr(27.8) - .1)], "wa_panel", N)
    for z0, z1 in ((3.0, 4.6), (7.2, 9.2), (11.5, 13.6)): sweep(R, a + 2, b - 2, [(27.86, z0), (27.86, z1)], "wa_glass", N)
    for q in (a, b):
        end(R, q, [(.75, 0), (.75, .55), (10.1, 2.0), (10.4, 5.6), (18.4, 9.9), (19.6, 12.9), (18.4, 14.9), (27.8, 14.4), (27.8, .8)], "wa_panel", N, .3)
        o = q + (.15 if q == b else -.15); t = o + (2.6 if q == b else -2.6)      # the open stair beside it: landings with yellow rails
        for i, h in enumerate((4.4, 7.4, 10.4)):
            bx(R, min(o, t), max(o, t), 19.5, 27.6, h - .18, h, "wa_panel", N, 9); rail(R, [(t, 19.5, h), (t, 27.6, h)], 1.0, "wa_rail"); rail(R, [(o, 19.5, h), (t, 19.5, h)], 1.0, "wa_rail")
        for h0, h1 in ((1.2, 4.4), (4.4, 7.4), (7.4, 10.4)):
            ns = 18; dr = (h1 - h0) / ns; mm = (o + t) / 2
            for i in range(ns): bx(R, min(o, mm), max(o, mm), 20.6 + i * .3, 20.9 + i * .3, h0 + dr * i - .1, h0 + dr * (i + 1), "wa_step", N, 9)
        for dd in (19.6, 27.5): x = R.at(t, dd)[0]; bar((*x, .8), (*x, 14.6), .3, .3, "wa_panel", N)
lillee()

# ------------------------------------------------------------------------------------------------ the two northern stands
YARD = 1.24
def fillto(M, a, b, n, d, z, dz, back, mat="wa_step", zz=None):
    """the floor between the terrace's back (ring, d out) and the line back in a straight stand's own measure"""
    s = np.linspace(a, b, n); P = np.stack([M.at(q, np.linspace(-45, 5, 1001))[0] for q in s]); out = []
    for i in range(n):
        q = ((P[i][:, None] - R.p[None, ::8]) ** 2).sum(-1); near = np.sqrt(q.min(1)); m = np.linspace(-45, 5, 1001); ins = np.argmin(near); j = ins + np.argmax(near[ins:] >= d); out.append(m[j])
    A, B = pts(M, s, np.minimum(np.array(out), back), z), pts(M, s, np.full(n, back), dz); emit(mat, np.concatenate([quad(A[i], A[i + 1], B[i + 1], B[i]) for i in range(n - 1)]), "rows"); return np.array(out)
def inverarity():
    """the Inverarity Stand (EMU Club behind it), 1987 photo from the field and the 1992 aerial"""
    M = Rect((-91, 41.5), (-40, 81)); L = M.L; N = "inverarity"; F = -7.2; zf, p, r, n = 6.25, .8, .29, 21; AI = [u for u in (10.3, 22.1, 33.9, 45.7, 57.5)]
    def col(u, i):
        q = [0] + AI + [L]; j = np.searchsorted(q, u) - 1; f = (u - q[j]) / (q[j + 1] - q[j]); return "seat_wa_blue" if 0 < j < 5 and .34 < f < .68 else "seat_wa_orange"
    rows(M, .2, L - .2, F + .2, zf, n, p, r, AI, col, aw=1.25, noseat=(19, 20)); db, zb = F + .2 + n * p, zf + (n - 1) * r
    cut = [.2] + [v for q in AI for v in (q - .62, q + .62)] + [L - .2]
    for u, v in zip(cut[::2], cut[1::2]): bx(M, u, v, db - 2 * p - .02, db - 2 * p + .08, zb - r * 2, zb + .55, "wa_beige", N)      # the cream boards behind the last seats
    bx(M, 0, L, F - .02, F + .14, 5.95, 7.1, "wa_panel", N); rail(M, [(0, F + .06, 7.1), (L, F + .06, 7.1)], .3, "wa_steel", 3, mid=False)
    sweep(M, 0, L, [(F, 5.95), (F + 1.2, 5.75), (db, zb - .5), (14.8, zb - .5)], "wa_beige", N); sweep(M, 0, L, [(db, zb), (14.8, zb)], "wa_step", N)
    BK = 14.9; zr = lambda d: 15.7 - (d + .9) * .038
    sweep(M, 0, L, [(BK, zb), (BK, 14.95)], "wa_beige", N)
    sweep(M, -.5, L + .5, [(-1.0, zr(-1)), (15.6, zr(15.6))], "wa_greyroof", N); sweep(M, -.5, L + .5, [(-1.0, zr(-1) - .35), (15.6, zr(15.6) - .35)], "wa_under", N)
    for d in (-1.0, 15.6): sweep(M, -.5, L + .5, [(d, zr(d)), (d, zr(d) - .35)], "wa_panel", N)
    for q in (-.5, L + .5): end(M, q, [(-1, zr(-1) - .35), (-1, zr(-1)), (15.6, zr(15.6)), (15.6, zr(15.6) - .35)], "wa_panel", N)
    PO = np.linspace(.6, L - .6, 7)
    for u in PO:
        end(M, u, [(-.6, zr(-.6) - .36), (-.6, zr(-.6) - .6), (10.2, zr(10) - 1.1), (14.8, zr(14) - 1.1), (14.8, zr(14) - .36)], "wa_panel", N, .22)
        x = M.at(u, 10.4)[0]; bar((*x, zb - .4), (*x, zr(10) - 1.0), .24, .24, "wa_panel", N)
        end(M, u, [(F + .3, 5.9), (F + .3, 5.5), (7.4, 8.9), (7.4, 9.9)], "wa_beige", N, .3)      # rakers
        for d, z in ((-2.6, 6.6), (7.4, 9.3)): x = M.at(u, d)[0]; bar((*x, YARD), (*x, z), .4, .4, "wa_beige", N)
    # end walls: the white raking side, brick below it at the back
    for u in (0, L): end(M, u, [(F, 5.9), (F, 7.1), (-2.1, 8.9), (db, zb + 1.0), (BK, zb + 1.9), (BK, zb - .6), (db, zb - .6)], "wa_panel", N, .2); end(M, u, [(7.6, YARD - .3), (7.6, 9.6), (BK, zb - .5), (BK, YARD - .3)], "wa_ebrick", N, .3); end(M, u, [(9.7, zb + .8), (9.7, 14.9), (BK, 14.9), (BK, zb + .8)], "wa_beige", N, .15)
    # the open concourse below: floor, brick club rooms, the low white wall in front
    z = Z0 + 10 * RR; bx(M, 0, L, -8.6, 7.7, z - .3, z, "wa_step", N); sweep(M, 0, L, [(7.7, z), (7.7, 9.7)], "wa_ebrick", N)
    for u in np.arange(4, L - 5, 9.8): bx(M, u, u + 5.6, 7.55, 7.72, z + .9, z + 2.6, "wa_glass", N); bx(M, u + 6.6, u + 8.2, 7.55, 7.72, z, z + 2.2, "wa_dark", N)
    # street side (1992 aerial): steel posts and braces, grey sheets under the eaves, an open dark deck, two brick rooms standing forward over the yard
    T = lambda d: BK + .1 - d
    sweep(M, 0, L, [(T(0), 12.15), (T(0), 13.9)], "wa_eband", N); sweep(M, 0, L, [(T(.5), 13.9), (T(.5), 14.95)], "wa_dark", N); sweep(M, 0, L, [(T(0), 12.15), (T(2.6), 12.15)], "wa_eband", N); sweep(M, 0, L, [(T(2.6), YARD - .3), (T(2.6), 12.15)], "wa_dark", N)
    for f0, f1 in ((.115, .185), (.29, .465), (.505, .70)): bx(M, L * (1 - f1), L * (1 - f0), T(2.6), T(.2), 8.1, 8.4, "wa_step", N); rail(M, [(L * (1 - f), T(.35), 8.4) for f in (f1, f0)], 1.0, "wa_steel", 2.2)
    for f0, f1 in ((.29, .465), (.555, .70)): u, v = L * (1 - f1), L * (1 - f0); bx(M, u, v, T(1.0), T(-1.3), 4.95, 7.7, "wa_ebrick", N); bx(M, u - .1, v + .1, T(1.0), T(-1.45), 7.7, 7.85, "wa_step", N); bx(M, u - .1, v + .1, T(-1.4), T(-1.5), 7.62, 7.88, "wa_rail", N)      # the two brick rooms standing forward, yellow edge
    for f0, f1 in ((.035, .10), (.90, .955)): bx(M, L * (1 - f1), L * (1 - f0), T(2.4), T(.6), YARD - .3, 9.0, "wa_ebrick", N)
    for f0, f1 in ((.10, .155), (.505, .555)): rail(M, [(L * (1 - f), T(.2), 8.4) for f in (f1, f0)], 1.15, "wa_rail", 1.2)      # the stair landings' yellow rails
    u, v = L * (1 - .465), L * (1 - .30); [bx(M, q, q + .16, T(.5), T(.42), YARD, 4.3, "wa_panel", N) for q in np.arange(u, v, .42)]; bx(M, L * (1 - .69), L * (1 - .635), T(1.0), T(.3), YARD - .3, 4.7, "wa_panel", N); bx(M, L * (1 - .675), L * (1 - .65), T(.31), T(.27), 2.5, 3.9, "wa_glass", N)
    P2 = np.linspace(.8, L - .8, 6)
    for i, u in enumerate(P2):
        x = M.at(u, T(-.05))[0]; bar((*x, YARD), (*x, 14.9), .32, .32, "emutruss", N)
        if i < 5:
            v = P2[i + 1]
            for q0, q1 in ((u, u + 3), (v, v - 3)): A, B = M.at(q0, T(-.12))[0], M.at(q1, T(-.12))[0]; bar((*A, 14.0), (*B, 12.2), .12, .2, "emutruss", N)
            c = (u + v) / 2      # the steel lattice lying on the roof
            for q in (u, v):
                for d0, d1 in ((2.2, 7.5), (15.2, 7.5)): A, B = M.at(c, d0)[0], M.at(q, d1)[0]; bar((*A, zr(d0) + .25), (*B, zr(d1) + .75), .25, .25, "emutruss", N)
    bx(M, 31.2, 33.6, T(1.0), T(-1.0), YARD - .3, 16.1, "wa_ebrick", N)      # the brick pier through the roof line
    w = fillto(M, 0, L, 30, D0 + 11 * P + 1.7, Z0 + 10 * RR, Z0 + 10 * RR, -8.6)
    return M
def prindiville():
    """the Prindiville Stand, 1987 photo from the field; street side from the 1992 aerial"""
    M = Rect((-28, 82.4), (10.9, 89.7)); L = 40.5; N = "prindiville"; CO = np.linspace(.35, L - .35, 7); U0, U1 = -6.2, L + 1.2; z = Z0 + 14 * RR
    fillto(M, U0, U1, 26, D0 + 15 * P, z, z, -8.3)
    AI = [8.0, 21.5, 35.0]
    # level 1: a white wall with a yellow rail, six rows, then the glazed rooms
    cut = [U0] + [v for q in AI for v in (q - .6, q + .6)] + [U1]
    for u, v in zip(cut[::2], cut[1::2]): bx(M, u, v, -8.3, -8.16, z, z + .85, "wa_panel", N); rail(M, [(u, -8.23, z + .85), (v, -8.23, z + .85)], .22, "wa_rail", 2.2, .07, False)
    d, zt = rows(M, U0, U1, -7.0, z + .19, 6, .85, .19, AI, "seat_wa_dark"); sweep(M, U0, U1, [(-8.3, z), (-7.0, z), (-7.0, z + .19)], "wa_step", N); sweep(M, U0, U1, [(d, zt), (.9, zt)], "wa_step", N)
    sweep(M, 0, L, [(.9, zt), (.9, 5.1)], "wa_panel", N); sweep(M, 0, L, [(.9, 5.1), (.9, 7.35)], "wa_glass", N)
    for u in (U0, U1): end(M, u, [(-8.3, YARD), (-8.3, z + .9), (-3, zt + 1.0), (.9, zt + 1.0), (.9, YARD)], "wa_panel", N, .15)
    for i, u in enumerate(CO): bx(M, u - .3, u + .3, .1, .85, zt - .2, 7.4, "wa_panel", N)
    for u in np.arange(0, L, 2.25): bx(M, u - .04, u + .04, .84, .92, 5.1, 7.35, "wa_steel", N)
    # level 2: the middle deck
    F2 = -2.0; d2, z2 = rows(M, .15, L - .15, F2 + .2, 7.65, 10, .8, .375, AI, "seat_wa_dark", aw=1.2); bx(M, 0, L, F2 - .02, F2 + .16, 7.35, 8.4, "wa_panel", N); rail(M, [(0, F2 + .07, 8.4), (L, F2 + .07, 8.4)], .22, "wa_rail", 2.2, .06, False)
    sweep(M, 0, L, [(F2, 7.35), (.9, 7.35), (7.4, 7.35)], "wa_beige", N); sweep(M, 0, L, [(d2, z2), (7.4, z2)], "wa_step", N); sweep(M, 0, L, [(7.4, z2), (7.4, 12.35)], "wa_panel", N); sweep(M, 0, L, [(7.4, 12.35), (7.4, 14.2)], "wa_glass", N)
    for u in CO: bx(M, u - .3, u + .3, 6.9, 7.5, z2, 14.2, "wa_panel", N)
    for u in np.arange(0, L, 2.25): bx(M, u - .04, u + .04, 7.33, 7.42, 12.35, 14.2, "wa_steel", N)
    # level 3 (1987 and November 2021 photos): five full rows, a walk, a white wall, then four rows of boxes, each a pale front in pairs with an aisle between, up to the glass doors under the roof
    F3 = 2.4; AT = [7.2, 20.4, 34.0]; d3, z3 = rows(M, .15, L - .15, F3 + .2, 14.05, 5, .82, .42, AT, "seat_wa_maroon", aw=1.2); bx(M, 0, L, F3 - .02, F3 + .16, 13.65, 14.85, "wa_panel", N); rail(M, [(0, F3 + .07, 14.85), (L, F3 + .07, 14.85)], .2, "wa_rail", 2.2, .06, False)
    sweep(M, 0, L, [(F3, 13.65), (F3 + 1, 13.65), (7.4, 14.2), (12.5, 14.2)], "wa_beige", N)
    for q in AT: rail(M, [(q - .52, F3 + .9, 14.05), (q - .52, d3 - .5, z3)], .9, "wa_rail", 1.7, .05)
    B0, BP, BR, zb = 7.6, 1.15, .75, 16.9; GP = [2.05 + 5.2 * i for i in range(8)]; WE, ww = [10.35, 31.15], .7; fl = lambda i: zb + BR * i
    sweep(M, .15, L - .15, [(d3, z3), (B0, z3)], "wa_step", N); pc = sorted([.15, L - .15] + [v for q in GP for v in (q - .55, q + .55)])
    wc = [.15] + [v for q in WE for v in (q - ww, q + ww)] + [L - .15]
    for u, v in zip(wc[::2], wc[1::2]): sweep(M, u, v, [(B0, z3), (B0, zb), (B0 + BP, zb), (B0 + BP, fl(1)), (B0 + 2 * BP, fl(1)), (B0 + 2 * BP, fl(2))], "wa_panel", N)
    sweep(M, .15, L - .15, [(B0 + 2 * BP, fl(2)), (B0 + 3 * BP, fl(2)), (B0 + 3 * BP, fl(3)), (12.5, fl(3))], "wa_panel", N)
    for q in WE:      # the two ways up from below: open through the first two rows, a door at the end
        for x in (q - ww, q + ww): end(M, x, [(B0, z3), (B0, fl(0) + .5), (B0 + BP, fl(1) + .5), (B0 + 2 * BP, fl(1) + .5), (B0 + 2 * BP, fl(2) - .22), (10.9, fl(2) - .22), (10.9, z3)], "wa_panel", N, .1)
        sweep(M, q - ww, q + ww, [(B0, z3), (10.9, z3)], "wa_step", N); sweep(M, q - ww, q + ww, [(B0 + 2 * BP, fl(2)), (B0 + 2 * BP, fl(2) - .22), (10.9, fl(2) - .22)], "wa_panel", N); sweep(M, q - ww, q + ww, [(10.88, z3), (10.88, fl(2) - .22)], "wa_dark", N)
        rail(M, [(q - ww, B0 + .04, zb + .5), (q - ww, B0 + 2 * BP, fl(1) + .5)], .3, "wa_rail", 1.1, .05, False); rail(M, [(q + ww, B0 + .04, zb + .5), (q + ww, B0 + 2 * BP, fl(1) + .5)], .3, "wa_rail", 1.1, .05, False)
    for i in range(4):
        d0, f0 = B0 + BP * i, fl(i)
        for u, v in zip(pc[::2], pc[1::2]):
            if v - u < .8: continue
            part = [(u, v)]
            if i < 2:
                for q in WE:
                    if u < q < v: part = [(u, q - ww - .05), (q + ww + .05, v)]
            for x, y in part: bx(M, x, y, d0 - .03, d0 + .05, f0 - .02, f0 + .5, "wa_box", N); bx(M, x, y, d0 - .04, d0 + .06, f0 + .5, f0 + .53, "wa_rail", N); s = M.spread(x + .12, y - .12, 0, .54); mid = (u + v) / 2; s = s[(abs(s - mid) > .34) | (v - u < 3)] if len(s) and y - x > 1.3 else s[:0]; seat("seat_wa_maroon", np.stack([*M.at(s, np.full(len(s), d0 + .34))[0].T, np.full(len(s), f0)], 1), M.at(s, d0 + .34 + 0 * s)[1]) if len(s) else None
            if v - u > 3 and not (i < 2 and any(u < q < v for q in WE)): end(M, (u + v) / 2, [(d0, f0), (d0, f0 + .5), (d0 + BP - .02, f0 + 1.1), (d0 + BP - .02, f0)], "wa_box", N, .05)      # the low sloping screen between two boxes
        for q in GP:
            if i == 0: rail(M, [(q - .55, d0 + .1, f0), (q + .55, d0 + .1, f0)], .95, "wa_rail", 1.1, .05)
            elif i == 3: bx(M, q - .55, q + .55, d0 - .03, d0 + .05, f0 - .02, f0 + .5, "wa_box", N); bx(M, q - .55, q + .55, d0 - .04, d0 + .06, f0 + .5, f0 + .53, "wa_rail", N)      # the last row's front runs through
            else: [bx(M, q - .55, q + .55, d0 - .27 * (3 - j), d0, fl(i - 1) + BR / 4 * j, fl(i - 1) + BR / 4 * (j + 1), "wa_step", N) for j in range(3)]
    for u, v in ((.15, WE[0] - 3.2), (WE[0] + 6.6, WE[1] - 3.2)):      # the white wall stands higher between the two ways up, its ends sloping down
        a_, b_ = u if u < 1 else u - 1.5, v + 1.5; face(M, [(a_, zb - .05), (b_, zb - .05), (v, zb + .33), (u, zb + .33)], B0 - .1, B0 - .03, "wa_panel", N)
    for q in WE:
        for x in (q - ww - 1.0, q + 4.4): bx(M, x - .36, x + .36, B0 - .06, B0 - .01, 16.12, 16.62, "wa_panel", N); bx(M, x - .28, x + .28, B0 - .07, B0 - .055, 16.2, 16.54, "wa_dark", N)      # the small windows beside them
        for u, v in ((q - 3.2, q - ww), (q + ww, min(q + 6.6, L - .2))): rail(M, [(u, B0 - .02, zb), (v, B0 - .02, zb)], .85, "wa_rail", 1.6, .05)
    d4, z4 = B0 + 4 * BP, fl(3); DR = [(CO[i] + CO[i + 1]) / 2 + x for i in range(6) for x in (-.55, .55)]
    sweep(M, 0, L, [(12.5, z4), (12.5, 22.9)], "wa_glass", N)      # glass to the floor, a pair of white-framed doors in each bay and a sloping screen each side of them
    for q in DR:
        for x in (q - .47, q + .47): bx(M, x - .05, x + .05, 12.4, 12.5, z4, 21.35, "wa_panel", N)
        bx(M, q - .47, q + .47, 12.4, 12.5, 21.25, 21.35, "wa_panel", N)
    for i in range(6):
        for x in ((CO[i] + CO[i + 1]) / 2, CO[i] if i else None):
            if x is not None: end(M, x, [(B0 + 3 * BP + .5, z4), (B0 + 3 * BP + .5, z4 + .5), (12.4, z4 + 1.5), (12.4, z4)], "wa_box", N, .05)
    sweep(M, 0, L, [(12.44, 22.25), (12.44, 22.9)], "wa_beige", N)
    for u in CO: bx(M, u - .25, u + .25, 12.1, 12.6, z4, 22.8, "wa_panel", N)
    # roof: up and forward from the glass, flat behind, posts with stays over it
    zr = lambda d: 25.75 - (d - .8) * .205 if d < 12.6 else 23.33 + (d - 12.6) * .06
    sweep(M, -.3, L + .3, [(.8, zr(.8)), (12.6, zr(12.6)), (20.6, zr(20.6))], "roof", N); sweep(M, -.3, L + .3, [(.8, zr(.8) - .28), (12.6, zr(12.6) - .28)], "wa_under", N); sweep(M, -.3, L + .3, [(.8, zr(.8)), (.8, zr(.8) - .28)], "wa_panel", N)
    for u in (-.3, L + .3): end(M, u, [(.8, zr(.8) - .28), (.8, zr(.8)), (12.6, zr(12.6)), (20.6, zr(20.6)), (20.6, zr(20.6) - .6), (12.6, zr(12.6) - .6)], "wa_panel", N)
    for d in np.arange(2.2, 12, 1.65): bar((*M.at(0, d)[0], zr(d) - .36), (*M.at(L, d)[0], zr(d) - .36), .1, .16, "wa_panel", N)
    for u in CO:
        end(M, u, [(1.2, zr(1.2) - .3), (1.2, zr(1.2) - .52), (12.5, zr(12.5) - 1.25), (12.5, zr(12.5) - .3)], "wa_panel", N, .22)
        x = pts(M, [u, u, u], [5.5, 13.0, 18.5], [zr(5.5), zr(13) + 2.2, zr(18.5)]); bar(x[0], x[1], .22, .22, "wa_panel", N); bar(x[1], x[2], .22, .22, "wa_panel", N); bar((x[1][0], x[1][1], zr(13)), x[1], .4, .4, "wa_panel", N)
    # white stepped end walls
    V = 19.9
    for u in (0, L):
        end(M, u, [(.9, YARD - .3), (.9, 7.35), (F2, 7.35), (F2, 8.4), (6.2, z2 + 1.0), (7.4, z2 + 1.3), (7.4, 13.65), (F3, 13.65), (F3, 14.85), (d4, z4 + 1.05), (12.5, z4 + 1.05), (12.5, 22.9), (V, 23.2), (V, YARD - .3)], "wa_panel", N, .24)
    # street side: bays of windows, balconies and the two stair towers (1992 aerial, bands as measured in north.py)
    k_ = 40.5 / 59; Q = lambda s: s * k_
    MAIN = [(1.0, 1.8, "wa_glass", 1.7), (1.8, 3.1, "wa_panel", 1.7), (3.1, 8.1, "wa_panel", 1.0), (8.1, 10.1, "wa_glass", 1.0), (10.1, 11.5, "wa_panel", 0), (11.5, 13.1, "wa_glass", .7), (13.1, 16.3, "wa_panel", 0), (16.3, 17.9, "wa_glass", .7), (17.9, 20.2, "wa_panel", 1.0), (20.2, 21.5, "wa_panel", 0), (21.5, 22.6, "wa_glass", .7), (22.6, 23.6, "wa_panel", 0)]
    UP = [q for q in MAIN if q[0] >= 16.3]; WIN = [(1, 2.9, "wa_panel", 0), (2.9, 3.5, "wa_rail", 0), (3.5, 4.8, "wa_panel", 0), (4.8, 6.7, "wa_glass", .4), (6.7, 8.3, "wa_panel", 0), (8.3, 10.4, "wa_glass", .4), (10.4, 12.5, "wa_panel", 0), (12.5, 14.9, "wa_glass", .4), (14.9, 16.7, "wa_panel", 0), (16.7, 18.3, "wa_glass", .4), (18.3, 20.7, "wa_panel", 1.0), (20.7, 22, "wa_panel", 0), (22, 22.8, "wa_glass", .7), (22.8, 23.6, "wa_panel", 0)]
    st = lambda rr: [(1, 17.4, "wa_dark", .8)] + [(q, q + .9, "wa_rail", .05) for q in rr] + [(17.4, 17.9, "wa_panel", 0)] + UP
    for s0, s1, bands in ((0, 12.3, WIN), (12.3, 15.2, st([3.0, 6.6, 10.2, 13.8])), (15.2, 22.6, [(1, 16.7, "wa_panel", 0)] + [q for q in UP if q[0] > 16.4 or True]), (22.6, 27, st([1.9, 5.1, 8.7, 12.2, 15.6])), (27, 34.5, [q for q in MAIN if q[1] <= 16.3] + UP), (34.5, 46.8, MAIN), (46.8, 51.7, MAIN), (51.7, 59, MAIN)):
        for z0, z1, m, sb in bands:
            sb = max(sb, .02); o = V + 1.1 - sb; sweep(M, Q(s0), Q(s1), [(V, z0), (o, z0), (o, z1), (V, z1)], m if m != "wa_glass" and m != "wa_dark" else "wa_panel", N)
            if m in ("wa_glass", "wa_dark"): sweep(M, Q(s0), Q(s1), [(o + .02, z0), (o + .02, z1)], m, N)
            if sb < .5:
                for u in (Q(s0), Q(s1)): end(M, u, [(V, z0), (o, z0), (o, z1), (V, z1)], "wa_panel", N)
    for s0, s1, out, h in ((46.8, 51.7, 3.8, 28.6), (27.0, 34.5, 1.1, 20.4)): bx(M, Q(s0), Q(s1), V, V + 1.1 + out, YARD - .3, h, "wa_panel", N)
    end(M, Q(36.1), [(V + 1.1, 3.2), (V + 2.0, 2.2), (V + 1.1, 2.2)], "wa_rail", N); sweep(M, Q(36.1), Q(45.2), [(V + 1.1, 3.2), (V + 2.0, 2.2)], "wa_rail", N)
    # the low rooms between the two stands
    bx(M, -13.4, -1.2, 9.0, 15.5, YARD - .3, 8.3, "wa_panel", N); bx(M, -9, -6.6, 11, 13, 8.3, 9.3, "wa_steel", N); [bx(M, u, u + 1.9, 15.45, 15.53, 5.0, 6.0, "wa_dark", N) for u in (-12.4, -9.0, -5.6)]
    zl = zt; bx(M, -10.4, -.15, .95, 14.5, YARD - .3, zl, "wa_panel", N); bx(M, -10.4, -.15, 1.0, 14.5, zl, zl + .5, "wa_panel", N); bx(M, -10.4, -.15, 1.0, 14.5, zl + .5, 6.5, "wa_glass", N); bx(M, -10.6, 0, -.6, 14.7, 6.5, 7.35, "wa_panel", N)
    for u in (-10.2, -6.9, -3.6): bx(M, u - .2, u + .2, .2, .6, zl - .2, 6.5, "wa_panel", N)
    sweep(M, -10.4, U0, [(-3, YARD), (-3, zl), (1.0, zl)], "wa_step", N); rail(M, [(-10.4, -2.9, zl), (U0, -2.9, zl)], 1.0)
    return M
MI = inverarity(); MP = prindiville()

# ------------------------------------------------------------------------------------------------ the old members' side, north-east (gone since 2002; 1987 aerials)
def hip(M, d0, d1, z0, z1, rise, mat, N, o=.0, hipin=6.):
    a, b = -o, M.L + o; c, r0, r1 = (d0 + d1) / 2, a + hipin, b - hipin; Q = lambda s, d, z: pts(M, s, d, z); zc = max(z0, z1) + rise
    emit(mat, np.concatenate([quad(Q(a, d0, z0), Q(b, d0, z0), Q(r1, c, zc), Q(r0, c, zc)), quad(Q(b, d1, z1), Q(a, d1, z1), Q(r0, c, zc), Q(r1, c, zc)), [[Q(a, d1, z1), Q(a, d0, z0), Q(r0, c, zc)], [Q(b, d0, z0), Q(b, d1, z1), Q(r1, c, zc)]]]), N)
def pavilion():
    M = Rect((27.1, 76.7), (59.9, 70.1)); L = M.L; N = "pavilion"; z = Z0 + 10 * RR
    hip(M, -.4, 21.9, 9.7, 9.7, 2.6, "wa_blueroof", N, .5); sweep(M, -.5, L + .5, [(-.4, 9.7), (-.4, 9.35), (6, 9.35)], "wa_under", N)
    zl = 3.4; bx(M, 0, L, 5.6, 21.5, YARD - .3, 9.4, "wa_brick", N); sweep(M, .6, L - .6, [(5.55, zl + .6), (5.55, 8.6)], "wa_glass", N)
    for u in np.arange(.6, L, 2.1): bx(M, u - .05, u + .05, 5.47, 5.56, zl, 8.7, "wa_panel", N)
    for u in np.linspace(.4, L - .4, 6): x = M.at(u, .3)[0]; bar((*x, zl), (*x, 9.4), .3, .3, "wa_panel", N)
    for u in np.arange(2, L - 3, 4.4):
        for z0 in (2.6, 6.2): bx(M, u, u + 2.4, 21.45, 21.56, z0, z0 + 1.5, "wa_glass", N)
    bx(M, 0, L, -1.6, 5.6, YARD - .3, zl, "wa_brick", N); sweep(M, 0, L, [(-1.6, zl + .01), (5.6, zl + .01)], "wa_step", N); rail(M, [(u, -1.5, zl) for u in np.linspace(0, L, 6)], 1.0, "wa_panel"); fillto(M, -10.5, L + 6, 24, D0 + 11 * P, z, z, -1.6)
    n = 6; dr = (zl - z) / n
    for u in (4, L - 6): [bx(M, u, u + 1.8, -1.6 - .3 * (n - i), -1.6 - .3 * (n - i - 1), z, z + dr * (i + 1), "wa_step", N) for i in range(n - 1)]
    # the white lower roof and the camera box at its western end
    bx(M, -9.5, -.2, 2.5, 13, YARD - .3, 7.0, "wa_panel", N); bx(M, -9.9, 0, 1.6, 13.4, 7.0, 7.3, "roof", N); sweep(M, -9.2, -.5, [(2.44, 4.2), (2.44, 6.4)], "wa_glass", N); bx(M, -10.2, .5, -1.6, 2.5, YARD - .3, z, "wa_step", N)
    bx(M, -4.6, -1.0, 2.7, 5.2, 7.3, 9.3, "wa_panel", N); sweep(M, -4.4, -1.2, [(2.66, 8.1), (2.66, 9.0)], "wa_dark", N)
def farley():
    M = Rect((65.1, 65.1), (84.8, 62.3)); L = M.L; N = "farley"; zr = lambda d: 13.55 - d * .1
    sweep(M, -.3, L + .3, [(-.6, zr(-.6)), (16.5, zr(16.5))], "wa_greyroof", N); sweep(M, -.3, L + .3, [(-.6, zr(-.6) - .3), (16.5, zr(16.5) - .3)], "wa_under", N)
    for d in (-.6, 16.5): sweep(M, -.3, L + .3, [(d, zr(d)), (d, zr(d) - .3)], "wa_panel", N)
    for u in (-.3, L + .3): end(M, u, [(-.6, zr(-.6) - .3), (-.6, zr(-.6)), (16.5, zr(16.5)), (16.5, zr(16.5) - .3)], "wa_panel", N)
    AI = [L / 2]; d, z = rows(M, .3, L - .3, 1.0, 5.2, 12, .8, .3, AI, "seat_wa_bench"); bx(M, 0, L, .7, .95, 4.6, 6.1, "wa_brick", N); sweep(M, 0, L, [(d, z), (d + 1.4, z)], "wa_step", N); sweep(M, .2, L - .2, [(1, 4.7), (d + 1.4, z - .5)], "wa_beige", N)
    bx(M, 0, L, d + 1.4, d + 1.65, YARD - .3, 11.9, "wa_brick", N); bx(M, .1, L - .1, 2.4, 2.6, YARD - .3, 5.0, "wa_brick", N)
    for u in np.arange(2.2, L - 3, 4.6): bx(M, u, u + 2.2, 2.34, 2.42, 1.4, 3.6, "wa_dark", N); bx(M, u, u + 2.6, d + 1.62, d + 1.7, 5.6, 7.2, "wa_glass", N); bx(M, u, u + 2.6, d + 1.62, d + 1.7, 2.3, 3.9, "wa_glass", N)
    for u in (0, L): end(M, u, [(.7, 4.6), (.7, 6.2), (d + 1.4, z + 1.3), (d + 1.4, YARD - .3), (2.4, YARD - .3), (2.4, 4.6)], "wa_brick", N, .25)
    for u in (.6, L / 2, L - .6):
        for dd, z0 in ((1.6, 5.2), (12.2, z)): x = M.at(u + (.9 if u == L / 2 else 0), dd)[0]; bar((*x, z0), (*x, zr(dd) - .3), .22, .22, "wa_steel", N)
        end(M, u, [(0, zr(0) - .32), (0, zr(0) - .5), (12.4, zr(12.4) - 1.0), (12.4, zr(12.4) - .32)], "wa_steel", N, .16)
def shed():
    M = Rect((88.6, 53.2), (108.6, 35.1)); L = M.L; N = "shed"; zr = lambda d: 6.7 - d * .13
    sweep(M, 0, L, [(-.3, zr(-.3)), (10.6, zr(10.6))], "wa_greyroof", N); sweep(M, 0, L, [(-.3, zr(-.3) - .2), (10.6, zr(10.6) - .2)], "wa_under", N); [sweep(M, 0, L, [(d, zr(d)), (d, zr(d) - .2)], "wa_panel", N) for d in (-.3, 10.6)]
    bx(M, .3, L - .3, 10.2, 10.4, YARD - .3, zr(10.4) - .2, "wa_panel", N); sweep(M, 0, L, [(-1, YARD), (10.3, YARD + .03)], "wa_step", N)
    for u in np.linspace(.4, L - .4, 7):
        for d in (.2, 10): x = M.at(u, d)[0]; bar((*x, YARD - .2), (*x, zr(d) - .2), .16, .16, "wa_steel", N)
        end(M, u, [(0, zr(0) - .22), (0, zr(0) - .4), (10.2, zr(10.2) - .5), (10.2, zr(10.2) - .22)], "wa_steel", N, .1)
def street():
    """the low white store and the red brick wall along the street (1992 aerial)"""
    M = Rect((-58.6, 97.8), (-46.0, 103.0)); N = "street"; bx(M, 0, M.L, 0, 11.6, YARD - .5, 4.6, "wa_panel", N); bx(M, -.2, M.L + .2, -.2, 11.8, 4.6, 4.8, "wa_panel", N)
    for u, w in ((2.2, 1.1), (7.4, 1.8)): bx(M, u, u + w, 11.55, 11.64, YARD - .2, 3.6, "wa_steel", N)
    for a, b in (((0, 124.5), (-36, 117)), ((-43.5, 116), (-51, 115.2)), ((-64.4, 109.6), (-92, 101.5)), ((-92, 101.5), (-95.2, 89)), ((-95.2, 89), (-97.3, 78)), ((-99.5, 60.5), (-100.3, 51))):
        W = Rect(b, a); bx(W, 0, W.L, -.15, .15, .4, 3.1, "wa_brick", N); bx(W, -.03, W.L + .03, -.2, .2, 3.1, 3.2, "wa_brick", N)
        for u in np.arange(0, W.L + .1, W.L / max(1, round(W.L / 4))): bx(W, u - .22, u + .22, -.24, .24, .4, 3.3, "wa_brick", N)
def scoreboard():
    """the hand-worked board at the south-east end (1987 and 1992 aerials, photos of 2004 and 2005): black number board in a white and red building, clock gable, flagpoles; the game's live score is its middle. No sponsor's name (director 2026-11-18)."""
    M = Rect((124.4, -13.6), (121.5, -34.1)); L = M.L; N = "scoreboard"; D = 4.7; gz = .7
    for d in (.35, D - .35):
        P_ = np.linspace(.35, L - .35, 7)
        for u in P_: x = M.at(u, d)[0]; bar((*x, gz), (*x, 2.3), .22, .22, "wa_steel", N)
        for u, v in zip(P_[::2], P_[1::2]): p, q = M.at(u, d)[0], M.at(v, d)[0]; bar((*p, gz + .3), (*q, 2.1), .08, .08, "wa_steel", N); bar((*p, 2.1), (*q, gz + .3), .08, .08, "wa_steel", N)
    bx(M, 0, L, 0, D, 2.2, 2.4, "wa_panel", N); bx(M, -.03, L + .03, -.08, 0, 2.2, 3.2, "wa_red", N)
    O = (6.2, 14.5, 3.6, 11.3); SL = []      # the live score's opening
    for c0 in (.5, 14.95):
        for i in range(11): z = 3.55 + i * .7; bx(M, c0, c0 + 3.35, -.04, .01, z, z + .5, "wa_plate", N); SL += [(c0 + 3.55, c0 + 4.3, z, z + .5), (c0 + 4.5, c0 + 5.25, z, z + .5)]
    for u, v, p, q in ((0, O[0], 3.2, 11.6), (O[1], L, 3.2, 11.6), (O[0], O[1], 3.2, O[2]), (O[0], O[1], O[3], 11.6)): wall(M, u, v, 0, p, q, [h for h in SL if u <= h[0] < v and q - p > 5], "wa_black", N, back="wa_slot", rec=.12)
    face(M, [(O[0], O[2]), (O[1], O[2]), (O[1], O[3]), (O[0], O[3])], .27, .4, "sbface", N)
    for u, v in ((O[0], O[0] + .02), (O[1] - .02, O[1])): bx(M, u, v, 0, .3, O[2], O[3], "wa_black", N)
    for z in O[2:]: sweep(M, O[0], O[1], [(0, z), (.3, z)], "wa_black", N)
    W = Rect(M.at(0, D)[0], M.at(0, 0)[0]); wall(W, 0, D, 0, 2.2, 13.0, [(1.7, 3.0, 6.9, 8.1)], "wa_panel", N, bars=.65)      # the north side, its one window
    end(M, L, [(0, 2.2), (D, 2.2), (D, 12.9), (0, 13.2)], "wa_panel", N); sweep(M, 0, L, [(D, 2.2), (D, 12.9)], "wa_panel", N)
    e = .45; bx(M, -e, L + e, -e, .02, 11.6, 13.5, "wa_red", N)      # the red band, stepping down round the sides
    for u, v in ((-e, .01), (L - .01, L + e)): bx(M, u, v, .02, 1.7, 11.6, 13.5, "wa_red", N); bx(M, u, v, 1.7, 3.3, 11.6, 13.2, "wa_red", N); bx(M, u, v, 3.3, D + .05, 11.6, 12.9, "wa_red", N)
    sweep(M, 0, L, [(0, 13.3), (D / 2, 13.75), (D + .15, 12.85)], "roof", N); [end(M, u, [(0, 12.9), (0, 13.3), (D / 2, 13.75), (D, 12.9)], "wa_panel", N) for u in (0, L)]
    def cap(s0, s1, up, side):      # a white curved top on the band, edged red
        t = np.linspace(0, 1, 13); top = [(s0 + (s1 - s0) * q, 13.5 + side + (up - side) * np.sin(np.pi * q) ** .8) for q in t]; face(M, [(s0, 13.3), (s1, 13.3)] + top[::-1], -e - .05, -e + .12, "wa_red", N)
        c = (s0 + s1) / 2; face(M, [(c + (x - c) * .972, 13.42 if i < 2 else z - .13) for i, (x, z) in enumerate([(s0, 0), (s1, 0)] + top[::-1])], -e - .09, -e - .05, "wa_panel", N)
    cap(.6, 7.3, .85, .25); cap(L - 6.0, L, .85, .25)
    c = 11.1; q = np.linspace(0, 1, 7); H = 13.5; half = [(3.2 - 2.1 * v, H + .25 + 1.1 * np.sin(np.pi / 2 * v)) for v in q] + [(.95 - .95 * v, H + 1.35 + .55 * np.sin(np.pi / 2 * v)) for v in q]      # the clock's gable
    g = [(c - 3.2, H - .2), (c + 3.2, H - .2)] + [(c + x, z) for x, z in half] + [(c - x, z) for x, z in half[::-1][1:]]; face(M, g, -e - .12, -e + .3, "wa_red", N); face(M, [(c + (x - c) * .955, H - .1 if z < H else z - .14) for x, z in g], -e - .17, -e - .12, "wa_panel", N)
    zc = H + 1.0; disc = lambda r, n=28: [(c + r * np.cos(t), zc + r * np.sin(t)) for t in np.arange(n) * 2 * np.pi / n]; face(M, disc(.78), -e - .24, -e - .17, "wa_black", N); face(M, disc(.71), -e - .27, -e - .24, "wa_panel", N); fd = -e - .29
    def tick(r0, r1, ang, w): p, q = (pts(M, c + r * np.sin(ang), fd, zc + r * np.cos(ang)) for r in (r0, r1)); bar(p, q, w, w if w < .04 else .03, "wa_black", N)
    for i in range(12): tick(.52, .66, i * np.pi / 6, .07 if i % 3 == 0 else .045)
    tick(-.08, .36, 2 * np.pi * (1 + 5 / 60) / 12, .08); tick(-.1, .56, 2 * np.pi * 5 / 60, .055)
    for sg in (-1, 1):      # the scrolls each side of it
        for r0, cx, cz, a0, a1 in ((.42, 1.75, .72, -.5, 4.6), (.24, 2.45, .42, 3.6, -1.6)):
            t = np.linspace(a0, a1, 12); rr = r0 * np.linspace(1, .35, 12); p = pts(M, c + sg * (cx + rr * np.cos(t)), 0 * t - e - .2, H + cz + rr * np.sin(t)); [bar(u, v, .05, .05, "wa_black", N) for u, v in zip(p, p[1:])]
    for s_ in (2.2, 4.4, 7.1, 9.6, 12.7, 14.2, 16.4, 18.7): x = M.at(s_, .25)[0]; bar((*x, 13.2), (*x, 17.6), .09, .09, "wa_steel", N)
    # the two white boards on the hills beside it (1987 and 1992 aerials), blank
    for a, b in (((118.7, -43.2), (112, -55.2)), ((110.6, -57), (103.5, -68.4))):
        B = Rect(a, b); bx(B, 0, B.L, 0, .2, 4.0, 10.05, "wa_panel", "scoreboard")
        for u, v, p, q in ((-.18, .18, 3.85, 10.2), (B.L - .18, B.L + .18, 3.85, 10.2), (0, B.L, 3.85, 4.15), (0, B.L, 9.9, 10.2)): bx(B, u, v, -.06, .26, p, q, "wa_frame", N)
        for u in np.linspace(.6, B.L - .6, 5): p, q = B.at(u, .35)[0], B.at(u, 2.6)[0]; bar((*p, .4), (*p, 9.9), .2, .2, "wa_steel", N); bar((*q, .4), (*p, 7.6), .14, .14, "wa_steel", N)
pavilion(); farley(); shed(); street(); scoreboard()

# ------------------------------------------------------------------------------------------------ the six light towers (lattice heads from the 1987 photo)
TW = [(-94.8, 68.1), (-40.3, 107.7), (94.8, 76.4), (122.4, -37.0), (63.1, -95.8), (-66.5, -74.0)]
def tower(x, y, H=50.5):
    N = "towers"; c = np.array([x, y]); f = FC - c; f /= np.hypot(*f); a = np.array([-f[1], f[0]]); n = 8
    ring = lambda r, z: np.array([(*(c + r * (np.cos(t) * f + np.sin(t) * a)), z) for t in np.pi / 8 + np.arange(n + 1) * 2 * np.pi / n]); A, B = ring(2.35, .3), ring(1.85, H); emit("wa_shaft", np.concatenate([quad(A[i], A[i + 1], B[i + 1], B[i]) for i in range(n)]), N)
    t = np.radians(7); up = np.array([*(f * np.sin(t)), np.cos(t)]); fw = np.array([*(f * np.cos(t)), -np.sin(t)]); al = np.array([*a, 0]); O = np.array([*(c + f * .2), H]); W, HH, D = 8.6, 17.6, 2.6; Q = lambda u, v, w: O + al * u + up * v + fw * w
    bar(Q(0, .05, -D / 2), Q(0, .05, D / 2 + .4), W + .6, .7, "wa_panel", N)
    for u in np.linspace(-W / 2, W / 2, 4):
        for w in (-D / 2, D / 2): bar(Q(u, 0, w), Q(u, HH, w), .16, .16, "wa_panel", N)
    for i, v in enumerate(np.linspace(0, HH, 11)):
        for w in (-D / 2, D / 2): bar(Q(-W / 2, v, w), Q(W / 2, v, w), .11, .11, "wa_panel", N)
        for u in (-W / 2, W / 2):
            bar(Q(u, v, -D / 2), Q(u, v, D / 2), .1, .1, "wa_panel", N)
            if i < 10: bar(Q(u, v, -D / 2 if i % 2 else D / 2), Q(u, v + HH / 10, D / 2 if i % 2 else -D / 2), .09, .09, "wa_panel", N)
        if i < 10:
            for u in (np.arange(8) - 3.5) * 1.03:      # a row of lamps: a round face, its housing behind
                m = Q(u, v + .95, D / 2 + .1); T = np.linspace(0, 2 * np.pi, 9)[:-1]; tip = fw * np.cos(.45) - up * np.sin(.45); lu = np.cross(al, tip); C = [m + .4 * (np.cos(q) * al + np.sin(q) * lu) for q in T]; emit("lamp_lens", [[m, C[j], C[(j + 1) % 8]] for j in range(8)], N)
                b = m - tip * .42; C2 = [b + .2 * (np.cos(q) * al + np.sin(q) * lu) for q in T]; emit("wa_steel", np.concatenate([quad(C[j], C[(j + 1) % 8], C2[(j + 1) % 8], C2[j]) for j in range(8)] + [[[b, C2[j], C2[(j + 1) % 8]] for j in range(8)]]), N)
            bar(Q(-W / 2, v + .5, D / 2 - .1), Q(W / 2, v + .5, D / 2 - .1), .5, .06, "wa_steel", N)
            if i % 2 == 0: bar(Q(-W / 2 if i % 4 else W / 2, v, -D / 2), Q(W / 2 if i % 4 else -W / 2, v + HH / 5, -D / 2), .09, .09, "wa_panel", N)
for q in TW: tower(*q)

# ------------------------------------------------------------------------------------------------ the yard: the ground between the stands and the streets, tied to the streets' own height
def yard():
    """bitumen and the pale slab at the scoreboard: clean outlines, every corner on the land's own height (region.py; the lawn beside them goes with the land round the ground)"""
    H = np.load(Path(__file__).resolve().parent / "yard.npz"); emit("wa_yard", H["A"], "yard", tile=6); emit("wa_slab", H["S"], "yard", tile=5)
yard()

def prune():
    """the paints nothing uses any more, and their pictures, out of the file"""
    use = {p.mat for p in k.prims if p.keep.any()} | {m for _, m in G}; j = k.j; old = j["materials"]; keep = [i for i, m in enumerate(old) if m["name"] in use]; at = {i: n for n, i in enumerate(keep)}; j["materials"] = [old[i] for i in keep]
    for p in k.prims:
        if p.keep.any(): p.src = dict(p.src, material=at[p.src["material"]])
    T = lambda m: [v for v in (m.get("pbrMetallicRoughness", {}).get("baseColorTexture"), m.get("emissiveTexture"), m.get("normalTexture")) if v]
    tx = sorted({v["index"] for m in j["materials"] for v in T(m)}); im = sorted({j["textures"][t]["source"] for t in tx}); tn = {t: n for n, t in enumerate(tx)}; imn = {t: n for n, t in enumerate(im)}
    for m in j["materials"]:
        for v in {id(v): v for v in T(m)}.values(): v["index"] = tn[v["index"]]
    j["textures"] = [dict(j["textures"][t], source=imn[j["textures"][t]["source"]]) for t in tx]; j["images"] = [j["images"][t] for t in im]
prune()
for (nd, m), q in G.items(): k.add(m, np.concatenate([a for a, _ in q]), uv=np.concatenate([b for _, b in q]), node=nd)
OUT.mkdir(parents=True, exist_ok=True); k.save(str(OUT / "waca.glb")); tot = 0
for c, q in SEATS.items(): a = np.concatenate(q).astype("<f4"); tot += len(a); a.tofile(OUT / ("seats_%s.bin" % c)); print("%-18s %6d" % (c, len(a)))
b = R.p - FC; cv = np.cov(R.p[::10].T); print("seats", tot, "| fence x %.1f..%.1f y %.1f..%.1f" % (*np.sort(R.p[:, 0])[[0, -1]], *np.sort(R.p[:, 1])[[0, -1]]))
np.save(OUT / "fence.npy", R.p[::20])

# ------------------------------------------------------------------------------------------------ the land round the ground (polish.py ORIGINAL.glb OUTDIR PART1.glb PART2.glb backdrop_trees.bin)
# Everything below was read off the 1992 aerial p92.png laid flat on the land (pixel -> plan with the solved camera), its colours set against the white stand in the same photo.
EYE = [np.array([-237.417, 306.644, 64.804]), np.array([0.632696, -0.770467, -0.077955]), np.array([-0.772595, -0.634885, 0.004361]), np.array([0.052852, -0.057468, 0.996947]), 3130.143]; PP = [-100.4, -379.79]      # the 1992 aerial's camera: eye, ahead, right, up, focal length in px of p92.png; its middle
HQP, ANX = [], [(-120, -90), (-16.5, -127.5), (-17.5, -139), (-124.5, -102)]      # plan of the two buildings across the street, filled by hq
def hq(k):
    """the police headquarters behind the Lillee-Marsh Stand: eleven bays between concrete fins, gently curved, and its long glazed front building along the street (1987 and 1992 aerials together, today's aerial for the plan, December 2004 photos)"""
    from glbkit import beam
    for n, c in (("hq_conc", (184, 178, 165)), ("hq_glass", (44, 49, 52)), ("hq_roof", (150, 146, 136)), ("hq_pale", (214, 208, 198)), ("hq_dark", (30, 32, 33))): k.paint(n, c, rough=.35 if n == "hq_glass" else .85)
    print("old block out", [k.drop(n, "", lambda c: (c[:, 0] > -70) & (c[:, 0] < 25) & (c[:, 2] > 130) & (c[:, 2] < 172)) for n in ("bg_bld_tower_glass", "bg_bld_tower_slabs")])
    G_ = {}; W3 = lambda p, z: np.array([p[0], z, -p[1]]); put = lambda m, *t: G_.setdefault(m, []).extend(t)
    def wal(m, p, q, z0, z1): put(m, *quad(W3(p, z0), W3(q, z0), W3(q, z1), W3(p, z1)))
    def prism(m, P, z0, z1, top=None):
        for a, b in zip(P, P[1:] + P[:1]): wal(m, a, b, z0, z1)
        for z, mm in ((z0, m), (z1, top or m)): put(mm, *[[W3(P[0], z), W3(P[i], z), W3(P[i + 1], z)] for i in range(1, len(P) - 1)])
    cN, rN, cS, rS = np.array([-19.5, -245.7]), 99.1, np.array([-22.35, -233.9]), 70.2; an = lambda c, p: np.arctan2(p[1] - c[1], p[0] - c[0]); tN, tS = np.linspace(an(cN, (-71, -161)), an(cN, (9.5, -151)), 12), np.linspace(an(cS, (-61, -175)), an(cS, (2, -168)), 12)
    at = lambda c, r, t: c + r * np.array([np.cos(t), np.sin(t)]); Z0, Z1, FL = 4.7, 28.3, 2.95
    for c, r, T, sg in ((cN, rN, tN, 1), (cS, rS, tS, -1)):
        for t in T: h = .575 / r; prism("hq_conc", [at(c, r, t - h), at(c, r, t + h), at(c, r - sg * 1.1, t + h), at(c, r - sg * 1.1, t - h)], Z0, Z1)
        for t0, t1 in zip(T, T[1:]):
            g0, g1 = at(c, r - sg, t0), at(c, r - sg, t1); wal("hq_glass", g0, g1, Z0, Z1); o = (at(c, r, (t0 + t1) / 2) - at(c, r - sg, (t0 + t1) / 2)); slab = lambda z0, z1, w: prism("hq_conc", [tuple(g0), tuple(g1), tuple(g1 + o * w), tuple(g0 + o * w)], z0, z1)
            for i in range(9): slab(Z0 + FL * i - (.22 if i else 0), Z0 + FL * i + (0 if i else .3), .5 if i in (0, 8) else .16)
            for i in range(1, 8): prism("hq_dark", [tuple(g0), tuple(g1), tuple(g1 + o * .04), tuple(g0 + o * .04)], Z0 + FL * i + .0, Z0 + FL * i + .62)      # the dark sheet under each row of panes
            for u in np.linspace(0, 1, 8)[1:-1]: m = g0 + (g1 - g0) * u; e = (g1 - g0) / np.hypot(*(g1 - g0)) * .05; prism("hq_conc", [tuple(m - e), tuple(m + e), tuple(m + e + o * .12), tuple(m - e + o * .12)], Z0 + .3, Z1 - .7)
    N_, S_ = [at(cN, rN - .55, t) for t in np.interp(np.linspace(0, 11, 23), range(12), tN)], [at(cS, rS + .55, t) for t in np.interp(np.linspace(0, 11, 23), range(12), tS)]
    for i in range(22):
        for z, m in ((Z1, "hq_pale" if i > 15 or i < 7 else "hq_roof"), (Z0, "hq_conc")): put(m, *quad(W3(N_[i], z), W3(N_[i + 1], z), W3(S_[i + 1], z), W3(S_[i], z)))
        q = lambda p, s, f: p + (s - p) * f; wal("hq_conc", q(N_[i], S_[i], .1), q(N_[i + 1], S_[i + 1], .1), .3, Z0); wal("hq_conc", q(N_[i], S_[i], .9), q(N_[i + 1], S_[i + 1], .9), .3, Z0)
        for P in (N_, S_): wal("hq_pale", P[i], P[i + 1], Z1, Z1 + .3)
    for i in (0, 22): wal("hq_conc", N_[i], S_[i], Z0, Z1 + .3); wal("hq_conc", N_[i] + (S_[i] - N_[i]) * .1, N_[i] + (S_[i] - N_[i]) * .9, .3, Z0)
    prism("hq_dark", [(-41.5, -150.6), (-26.8, -149.2), (-17, -151.5), (-17.5, -160.2), (-27, -158.6), (-40.5, -159.6)], Z1, Z1 + 2.4, "hq_roof")
    st = []
    for j in range(3): a = j * 2.094 + .5; st.append(beam((-35.6 + 1.7 * np.cos(a), Z1, 153.6 + 1.7 * np.sin(a)), (-35.6, Z1 + 6.5, 153.6), .3, .3))
    st.append(beam((-35.6, Z1 + 6.3, 153.6), (-35.6, Z1 + 18.5, 153.6), .24, .24)); [st.append(beam((x, Z1, z), (x, Z1 + 4.2, z), .12, .12)) for x, z in ((-11.8, 160.8), (-8.4, 154.2), (-13, 155.3))]; G_.setdefault("hq_pale", []).extend(np.concatenate(st))
    print("house on the scoreboard's slab out", [k.drop(n, "", lambda c: (c[:, 0] > 124) & (c[:, 0] < 152) & (c[:, 2] > 8) & (c[:, 2] < 42)) for n in ("bg_bld_house_joined", "bg_bld_house_joined.001", "bg_roof_house_metal_joined", "bg_roof_house_tile_joined")])      # a bare slab in 1987
    print("later office out", [k.drop(n, "", lambda c: (c[:, 0] > -135) & (c[:, 0] < -105) & (c[:, 2] > 88) & (c[:, 2] < 140)) for n in ("bg_bld_block_joined", "bg_roof_block_flat_joined", "bg_roof_plant")])      # built since; the 1987 aerial has a low pale shed
    k.paint("hq_shed", (150, 162, 146), rough=.8); prism("hq_conc", [(-126.3, -127.6), (-133.7, -125.4), (-139, -141.7), (-131.5, -144)], 1.1, 4.1); prism("hq_shed", [(-125.8, -127.1), (-134.2, -124.7), (-139.5, -142.2), (-131, -144.6)], 4.1, 4.4)
    # the front building: two storeys of dark glass in white lines, white roof edge, two raised lengths of roof
    E, W, B0, B1 = (np.array(p, float) for p in (ANX[1], ANX[0], ANX[2], ANX[3])); T0 = 10.0; prism("hq_glass", [tuple(p) for p in (E, W, B1, B0)], 1.6, T0 - .5, "hq_roof"); e = (E - W) / np.hypot(*(E - W)); L = np.hypot(*(E - W)); n = np.array([-e[1], e[0]])
    prism("hq_conc", [tuple(p) for p in (E - n * .5 - e * .5, W - n * .5 + e * .5, B1 + n * .5 + e * .5, B0 + n * .5 - e * .5)], .3, 1.6); prism("hq_pale", [tuple(p) for p in (E + n * .25 + e * .25, W + n * .25 - e * .25, B1 - n * .25 - e * .25, B0 - n * .25 + e * .25)], T0 - .5, T0, "hq_roof")
    for p, q, k_ in ((W, E, 17), (B1, B0, 17), (E, B0, 1), (W, B1, 1)):
        d = (q - p) / np.hypot(*(q - p)); s = np.array([-d[1], d[0]]); s *= np.sign(s @ ((p + q) / 2 - (E + W + B0 + B1) / 4))
        for i in range(k_ + 1): m = p + (q - p) * i / k_; prism("hq_pale", [tuple(m - d * .09), tuple(m + d * .09), tuple(m + d * .09 + s * .14), tuple(m - d * .09 + s * .14)], 1.6, T0 - .5)
        for z in (1.6, 5.5): prism("hq_pale", [tuple(p), tuple(q), tuple(q + s * .1), tuple(p + s * .1)], z, z + .12)
        if k_ == 1: prism("hq_pale", [tuple(p), tuple(q), tuple(q + s * .06), tuple(p + s * .06)], 1.6, T0 - .5)      # its two end walls are plain
    F = lambda u, d: tuple(W + e * u - n * d); prism("hq_pale", [F(1.2, 1), F(17.5, 1), F(17.5, 9.5), F(1.2, 9.5)], T0, T0 + .06); prism("hq_conc", [F(18, 3), F(32, 3), F(32, 10.5), F(18, 10.5)], T0, T0 + 2.4, "hq_roof"); prism("hq_conc", [F(32, 3), F(68, 3), F(68, 10.5), F(32, 10.5)], T0, T0 + 1.3, "hq_roof")
    for m, t in G_.items(): k.add(m, np.array(t), node="bg_bld_police_hq")
    HQP[:] = [tuple(p) for p in N_ + S_[::-1]]; print("police headquarters", sum(map(len, G_.values())))
def land(p1, p2, trees):
    from glbkit import beam
    lin = lambda c: np.where(np.asarray(c, float) / 255 <= .04045, np.asarray(c, float) / 255 / 12.92, ((np.asarray(c, float) / 255 + .055) / 1.055) ** 2.4)
    k = Kit(p1); CP = k.find("bg_carparks_plain", "")[0]; NG = k.find("bg_near_ground", "")[0]
    def heights(V):      # the height of a set of triangles anywhere on the plan (nan off them), looked up on 10 m squares
        B = {}; lo = np.floor(V[:, :, [0, 2]].min(1) / 10).astype(int); hi = np.floor(V[:, :, [0, 2]].max(1) / 10).astype(int)
        for i, (a, b) in enumerate(zip(lo, hi)):
            for x in range(a[0], b[0] + 1):
                for z in range(a[1], b[1] + 1): B.setdefault((x, z), []).append(i)
        def h(x, z):
            t = V[B.get((int(np.floor(x / 10)), int(np.floor(z / 10))), [])]
            if not len(t): return np.nan
            a, b, c = t[:, 0], t[:, 1], t[:, 2]; d = (b[:, 2] - c[:, 2]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 2] - c[:, 2]); d = np.where(abs(d) < 1e-9, 1e-9, d)
            u = ((b[:, 2] - c[:, 2]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (z - c[:, 2])) / d; v = ((c[:, 2] - a[:, 2]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (z - c[:, 2])) / d; w = 1 - u - v; ok = (u >= -1e-4) & (v >= -1e-4) & (w >= -1e-4)
            return float((u * a[:, 1] + v * b[:, 1] + w * c[:, 1])[ok].max()) if ok.any() else np.nan
        return h
    # the land under the yard cut to one clean outline, the lawn beside it, the torn bits of street mended (region.py)
    YG = np.load(Path(__file__).resolve().parent / 'yard.npz'); key = lambda a: {tuple(v) for v in np.round(np.asarray(a, float) * 50).astype(int).tolist()}; UL = YG['U']
    def within(P, x, y):
        o = np.zeros(len(x), bool)
        for a, b in zip(P, np.roll(P, -1, 0)): o ^= ((a[1] > y) != (b[1] > y)) & (x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1] + 1e-12) + a[0])
        return o
    def gone(name):
        K = key(YG[name]); return lambda c: np.array([any((a + i, b + j) in K for i in (0, -1, 1) for j in (0, -1, 1)) for a, b in np.round(c[:, [0, 2]] * 50).astype(int)])
    M3 = lambda T: np.stack([T[..., 0], T[..., 2], -T[..., 1]], -1); LN = np.concatenate([M3(YG['Lnew']), M3(YG['B'])]).astype(float); dn = np.cross(LN[:, 1] - LN[:, 0], LN[:, 2] - LN[:, 0])[:, 1] < 0; LN[dn] = LN[dn][:, ::-1]; g_ = k.drop('bg_near_ground', '', gone('Lold')); r_ = k.drop('bg_roads', '', gone('Rold')); print('land cut', g_, 'of', len(YG['Lold']), '| street bits', r_, 'of', len(YG['Rold']))
    assert g_ == len(YG['Lold']) and r_ == len(YG['Rold'])
    hq(k)
    k.add('ground', LN, uv=LN[..., [0, 2]] / 3000 + .5, node='bg_near_ground'); RP = k.find('bg_roads', '')[0]; rc = np.median(k.acc(RP.src['attributes']['COLOR_0'])[RP.T][:, 0, :3], 0) / 65535; RN = M3(YG['Rnew']).astype(float); dn = np.cross(RN[:, 1] - RN[:, 0], RN[:, 2] - RN[:, 0])[:, 1] < 0; RN[dn] = RN[dn][:, ::-1]; k.add('road_asphalt', RN, uv=RN[..., [0, 2]] / 6, node='bg_roads', col=np.where(rc <= .0031308, rc * 12.92, 1.055 * rc ** (1 / 2.4) - .055) * 255)
    for n in ('bg_road_lines', 'bg_road_kerbs', 'bg_plaza'): k.drop(n, '', lambda c: within(UL, c[:, 0], -c[:, 2]))
    for n in ('bg_pool_coping', 'bg_pool_deck', 'bg_pool_floorlines', 'bg_pool_lanes', 'bg_pool_water'): k.drop(n, '', lambda c: (abs(c[:, 0]) < 110) & (abs(c[:, 2]) < 110))      # a pool the ground has only had since 2024
    near = lambda V, r=420: V[(np.abs(V.mean(1)[:, [0, 2]]) < r).all(1)]
    cph, gnd = heights(near(CP.V)), heights(near(NG.V)); H = lambda x, y: cph(x, -y); G2 = lambda x, y: gnd(x, -y)
    HP = CP.V[(np.abs(CP.V.mean(1)[:, 0] + 116) < 114) & (np.abs(CP.V.mean(1)[:, 2] + 200) < 62)]; hp = heights(HP)      # the land's own dark patches came up through the two parks: kept under them
    def under(V):
        n = 0
        for i in np.flatnonzero((np.abs(V[:, 0] + 116) < 114) & (np.abs(V[:, 2] + 200) < 62)):
            h = hp(V[i, 0], V[i, 2])
            if h == h and V[i, 1] > h - .25: V[i, 1] = h - .25; n += 1
        print('land kept under the parks', n); return V
    k.bend('bg_near_ground', '', under)
    # four small houses the 1992 aerial does not have: three on the footpath before the Prindiville Stand, one on the gardens' corner
    print("houses out", sum(k.drop(n, "", lambda c: ((c[:, 0] > -40) & (c[:, 0] < 4) & (c[:, 2] > -144) & (c[:, 2] < -125)) | ((c[:, 0] > -130) & (c[:, 0] < -118) & (c[:, 2] > -96) & (c[:, 2] < -80))) for n in ("bg_bld_house", "bg_roof_house")))
    # 1. the car parks: asphalt, not sand (dark blue-grey west of Plain Street, paler and warmer east of it; the others as the aerial shows them)
    C = k.acc(CP.src["attributes"]["COLOR_0"])[CP.T[:, 0]][:, :3] / 65535.; c = CP.V.mean(1); tan = C[:, 0] > 1.25 * C[:, 2]; W = (c[:, 0] < -108) & (c[:, 0] > -230) & (c[:, 2] < -130) & (c[:, 2] > -262); E_ = (c[:, 0] >= -108) & (c[:, 0] < 0) & (c[:, 2] < -130) & (c[:, 2] > -262)
    for nm, m, want in (("carparks_west", tan & W, (.066, .066, .072)), ("carparks_east", tan & E_, (.150, .134, .128)), ("carparks_tar", tan & ~W & ~E_, (.080, .080, .084))):
        f = np.array(want) / .40 / np.median(C[m], 0); k.clone("carparks_plain", nm, baseColorFactor=[*f.round(4).tolist(), 1]); print(nm, k.move("bg_carparks_plain", "carparks_plain", lambda q, m=m: m, nm))
    # 2. the painted bays: each double row a middle line, end lines and a tick for every bay (2.65 m), as the photo has them
    L = []
    def line(a, b, w=.11, up=.035):
        a, b = np.array(a, float), np.array(b, float); n = max(1, int(np.ceil(np.hypot(*(b - a)) / 2.7))); P = a + (b - a) * np.linspace(0, 1, n + 1)[:, None]; s = np.array([-(b - a)[1], (b - a)[0]]); s *= w / 2 / np.hypot(*s)
        q = [[(x, h + up, -y) if (h := H(x, y)) == h else None for x, y in (p - s, p + s)] for p in P]
        for u, v in zip(q[:-1], q[1:]):
            if None not in u + v: L.append(quad(u[0], v[0], v[1], u[1]))
    def bays(x0, y0, y1, half=5.1, lean=.10, left=1, right=1, ends=(1, 1), mid=1, pitch=2.65):
        """a row from (x0, y0) south to y1; x moves by lean for each metre south"""
        d = np.array([lean, -1.]) / np.hypot(lean, 1); s = np.array([-d[1], d[0]]); A = np.array([x0, y0]); n = int((y0 - y1) / pitch); B = A + d * n * pitch
        if mid: line(A, B)
        for q, on in ((A, ends[0]), (B, ends[1])):
            if on: line(q - s * half * left, q + s * half * right)
        for i in range(n + 1):
            p = A + d * i * pitch
            for sd, on in ((-1, left), (1, right)):
                if on: e = p + s * sd * half; line(e, e - s * sd * .95); line(e - d * .3, e + d * .3)
                if on and mid and left and right: m = p + s * sd * (half * .42); line(m - s * .3, m + s * .3)
    X = lambda px: -205 + px / 16; Y = lambda py: 240 - py / 16          # the west park's own flat picture
    for px, py0, py1 in ((-215, 1160, 1700), (30, 1130, 1700), (290, 1103, 1700), (542, 1077, 1700), (795, 1018, 1700), (1050, 970, 1700)): bays(X(px), Y(py0), Y(py1))
    bays(X(1237), Y(945), Y(1700), left=1, right=0, ends=(0, 0), mid=0, half=0)
    for px, py0, py1, e in ((-280, 60, 835, 1), (-20, 60, 835, 1), (500, 595, 832, 1), (755, 60, 527, 1), (780, 590, 842, 1), (1012, 60, 800, 1), (242, 60, 830, 1)): bays(X(px), Y(py0), Y(py1))
    bays(X(1222), Y(60), Y(780), left=1, right=0, ends=(0, 0), mid=0, half=0)
    X2 = lambda px: -110 + px / 15.2; Y2 = lambda py: 237.5 - py / 15.2      # the east park's
    for px, py0, py1, hf in ((338, 1122, 1400, 2.6), (520, 988, 1358, 5.4), (812, 905, 1308, 5.4), (1015, 910, 1290, 5.4), (1300, 900, 1230, 5.4)): bays(X2(px), Y2(py0), Y2(py1), half=hf, lean=.17)
    for px, py0, py1 in ((335, 60, 685), (628, 60, 650), (915, 60, 560), (1190, 160, 480)): bays(X2(px), Y2(py0), Y2(py1), half=5.6, lean=.09)
    k.add("road_line", np.concatenate(L), node="bg_road_lines_bays"); print("bay lines", sum(map(len, L)))
    # 3. the dry verges across the two parks, the earth bank beside Plain Street, and the low white rail round the west park
    k.paint("dry_verge", (120, 104, 66), rough=1.0); k.paint("earth_bank", (142, 116, 84), rough=1.0); D = {"dry_verge": [], "earth_bank": []}
    def strip(mat, P, w, up=.05):
        P = np.concatenate([a + (b - a) * np.linspace(0, 1, max(2, int(np.hypot(*(b - a)) / 2.5) + 1))[:-1, None] for a, b in zip(P[:-1], P[1:])] + [P[-1:]]); t = np.gradient(P, axis=0); t /= np.hypot(*t.T)[:, None]; s = np.stack([-t[:, 1], t[:, 0]], 1); w = np.interp(np.linspace(0, 1, len(P)), np.linspace(0, 1, len(w)), w)
        q = [[(x, h + up, -y) if (h := H(x, y)) == h else None for x, y in (p - v * r / 2, p + v * r / 2)] for p, v, r in zip(P, s, w)]
        for u, v in zip(q[:-1], q[1:]):
            if None not in u + v: D[mat].append(quad(u[0], v[0], v[1], u[1]))
    strip("dry_verge", np.array([(X(a), Y(b)) for a, b in ((-250, 1000), (330, 965), (540, 948), (720, 947), (900, 926), (1180, 911), (1390, 922))]), [1.6, 1.6, 1.4, 2.4, 2.4, 2., 1.6])
    strip("dry_verge", np.array([(X2(a), Y2(b)) for a, b in ((190, 850), (400, 805), (560, 752), (760, 722), (1060, 695), (1330, 650))]), [1.8, 2., 2.2, 2., 2., 2.])
    strip("earth_bank", np.array([(X(a), Y(b)) for a, b in ((1362, 945), (1385, 1100), (1405, 1240), (1420, 1370), (1430, 1500))]), [5., 6.2, 5.6, 4.2, 3.], .07)
    for m, q in D.items(): k.add(m, np.concatenate(q), node="bg_carparks_verge")
    R = []
    for P in (((-121.3, 214), (-114.7, 146), (-116.5, 142.6)), ((-116.5, 142.6), (-140, 144.2), (-219, 152))):
        P = np.array(P); P = np.concatenate([a + (b - a) * np.linspace(0, 1, max(2, int(np.hypot(*(b - a)) / 2.6) + 1))[:-1, None] for a, b in zip(P[:-1], P[1:])] + [P[-1:]]); q = [(x, h, -y) for x, y in P if (h := H(x, y)) == h or (h := G2(x, y)) == h]
        for a in q: R.append(beam((a[0], a[1] - .1, a[2]), (a[0], a[1] + .85, a[2]), .11, .11))
        for a, b in zip(q[:-1], q[1:]): R.append(beam((a[0], a[1] + .72, a[2]), (b[0], b[1] + .72, b[2]), .08, .12))
    k.add("oval_post", np.concatenate(R), node="bg_carparks_rail"); print("rail", sum(map(len, R)))
    # 4. the cars: the photo's own colours, and in the two parks the photo's own cars in their bays
    Q = k.find("bg_cars", "")[0]; V = Q.V.reshape(-1, 20, 3, 3); CC = k.acc(Q.src["attributes"]["COLOR_0"])[Q.T].reshape(-1, 20, 3, 4)[..., :3]; assert CC[:, 10:18].max() < 2000
    COL = dict(white=(222, 222, 218), cream=(206, 190, 158), blue=(38, 78, 146), navy=(24, 36, 78), red=(178, 28, 26), maroon=(82, 22, 26), yellow=(226, 172, 38), slate=(108, 120, 140), brown=(66, 44, 36), green=(28, 104, 74), lime=(150, 190, 40), turq=(44, 138, 156), orange=(214, 120, 34), tan=(168, 128, 84), black=(30, 32, 34), sky=(70, 140, 206))
    pal = ["white"] * 34 + ["cream"] * 5 + ["blue"] * 9 + ["navy"] * 6 + ["red"] * 9 + ["maroon"] * 6 + ["yellow"] * 9 + ["slate"] * 8 + ["brown"] * 5 + ["green"] * 2 + ["orange"] * 2 + ["tan"] * 3 + ["turq"]     # counted off the photo
    r = np.random.default_rng(92); mid = V.mean((1, 2)); stay = ~within(HQP, mid[:, 0], -mid[:, 2]) & ~within(ANX, mid[:, 0], -mid[:, 2]) & ~((mid[:, 0] > -228) & (mid[:, 0] < -4) & (mid[:, 2] < -138) & (mid[:, 2] > -262)); cars = [(v, pal[r.integers(len(pal))]) for v in V[stay]]
    v = V[np.argmin(np.hypot(mid[:, 0] + 160, mid[:, 2] + 200))]; o = v[:8].mean((0, 1)); o[1] = v[:8, :, 1].min(); ax = np.unique(v[8:10].reshape(-1, 3).round(3), axis=0); ax = ax - ax.mean(0); ax[:, 1] = 0; e = np.linalg.svd(ax, full_matrices=False)[2][0]; e /= np.linalg.norm(e); w = np.cross((0, 1, 0), e); loc = np.stack([(v - o) @ e, (v - o)[..., 1], (v - o) @ w], -1); print("a car is %.1f x %.1f x %.1f m" % tuple(np.ptp(loc.reshape(-1, 3), 0)))
    def car(x, y, dx, dy, col, flip=0, lift=0., high=1.):
        h = H(x, y); h = G2(x, y) if h != h else h; h = float(YZ[np.argmin(abs(YY - y)), np.argmin(abs(YX - x))]) if h != h else h      # (behind the wall: the yard's own height)
        d = np.array([dx, dy]) / np.hypot(dx, dy) * (-1 if flip else 1); ha, hb = (H(*(np.array([x, y]) + d * s)) for s in (1.5, -1.5)); sl = (ha - hb) / 3 if ha == ha and hb == hb else 0.
        e = np.array([d[0], sl, -d[1]]); e /= np.linalg.norm(e); s = np.cross((0, 1, 0), e); s /= np.linalg.norm(s); u = np.cross(e, s); b = np.array([x, h + .16 + lift, -y]); q = loc * (1, high, 1); cars.append((b + q[..., :1] * e + q[..., 1:2] * u + q[..., 2:] * s, col))
    row = lambda x, L: [(x, y, c) for y, c in L]
    yg = np.load(Path(__file__).resolve().parent / 'yard.npz'); YX, YY, YZ = yg['x'], yg['y'], yg['z']
    J = row(112, ((1330, "blue"), (1405, "navy"), (1470, "blue"), (1525, "white"), (1590, "white"))) + row(45, ((1500, "red"), (1560, "maroon"), (1605, "white")))
    J += row(268, ((1110, "red"), (1190, "cream"), (1235, "white"), (1275, "white"))) + row(292, ((1318, "blue"), (1360, "white"), (1415, "cream"), (1470, "red"), (1512, "white"), (1550, "yellow"), (1592, "yellow"))) + row(345, ((1145, "white"), (1228, "green"), (1270, "white"))) + row(370, ((1312, "white"), (1355, "white"), (1408, "navy"), (1455, "slate"), (1497, "white"), (1540, "yellow"), (1582, "blue")))
    J += row(540, ((1235, "slate"), (1290, "white"), (1402, "white"), (1455, "red"), (1537, "white"), (1590, "white"))) + row(618, ((1262, "yellow"),)) + row(645, ((1455, "turq"), (1510, "yellow"), (1595, "maroon")))
    J += row(808, ((1262, "white"), (1350, "slate"), (1400, "yellow"), (1450, "slate"), (1492, "white"), (1532, "lime"), (1574, "red"))) + row(872, ((1112, "brown"), (1200, "navy"), (1255, "white"), (1305, "red"), (1348, "cream"))) + row(908, ((1420, "cream"), (1465, "white"), (1525, "brown"), (1580, "white"), (1630, "white")))
    J += row(1090, ((1340, "yellow"), (1425, "slate"), (1565, "maroon"), (1608, "slate"), (1650, "white"))) + row(1158, ((1250, "white"),)) + row(1182, ((1445, "white"), (1508, "orange"), (1592, "red"), (1636, "maroon"))) + row(1370, ((1495, "maroon"), (1538, "red"), (1605, "red"), (1648, "sky"), (1690, "navy")))
    J += [(502, 730, "white"), (506, 790, "white"), (580, 910, "red"), (1022, 475, "blue"), (855, 665, "navy"), (825, 372, "white"), (1108, 330, "white")]
    n0 = len(cars)
    for i, (px, py, c) in enumerate(J): car(X(px), Y(py) - 1.0, 1, .10, c, i % 3 == 0)
    for px, py, c, f in ((430, 395, "slate", 0), (640, 790, "navy", 1), (700, 775, "blue", 0), (760, 770, "blue", 1), (822, 790, "slate", 0), (880, 800, "white", 0), (930, 770, "white", 1)): car(X2(px), Y2(py), .1 if f or px > 600 else -1, 1 if px > 600 else .3, c, f)
    def ray(u, v, up=0.):      # the photo's pixel (3000 x 1500) down to the land
        d = EYE[1] * EYE[4] + EYE[2] * (u - PP[0] - 1500) - EYE[3] * (v - PP[1] - 750); d = d / np.linalg.norm(d); t = 60.
        while t < 700:
            p = EYE[0] + d * t; h = G2(p[0], p[1]); h = 1.3 if h != h and p[1] < 130 else h      # (the yard round the stands is in the ground's own model)
            if h == h and p[2] < h + up: return p[0], p[1], h
            t += .5
        return None
    st = [(q[:2], c) for q, c in ((ray(u, v), c) for u, v, c in ((735, 829, "white"), (787, 835, "white"), (848, 842, "tan"), (917, 848, "yellow"), (1082, 865, "maroon"), (1139, 870, "sky"), (1195, 877, "white"), (1311, 892, "white"))) if q]
    for i, (q, c) in enumerate(st): a, b = st[max(0, i - 1)][0], st[min(len(st) - 1, i + 1)][0]; car(*q, b[0] - a[0], b[1] - a[1], c)
    for u, v, c in ((1550, 822, 'white'), (1616, 830, 'white'), (1640, 838, 'slate'), (1694, 834, 'white'), (1707, 822, 'navy'), (1722, 838, 'brown'), (1746, 836, 'black'), (1759, 823, 'white'), (1775, 836, 'red'), (1789, 823, 'slate'), (1797, 838, 'red')):      # the cars behind the wall
        q = ray(u, v)
        if q: car(q[0], q[1], -.61, .79, c)
    print("cars from the photo", len(cars) - n0, "| others", n0); k.drop("bg_cars", "")
    A = np.array([q for q, _ in cars]); K = np.array([COL[c] for _, c in cars], float); KK = np.repeat(np.repeat(K[:, None, None], 20, 1), 3, 2); KK[:, 10:18] = (30, 33, 36); KK[:, :8] *= .86
    k.add("car_paint", A.reshape(-1, 3, 3), node="bg_cars", col=KK.reshape(-1, 3, 3))
    nr = np.hypot(*A.mean((1, 2))[:, [0, 2]].T) < 330; wh = []      # wheels, on the near ones
    for q in A[nr]:
        b = np.unique(q[:8].reshape(-1, 3).round(3), axis=0); m = b.mean(0); a = b - m; a[:, 1] = 0; e = np.linalg.svd(a, full_matrices=False)[2][0]; s = np.cross((0, 1, 0), e); s /= np.linalg.norm(s); lo = b[:, 1].min(); hs, hl = np.abs((b - m) @ s).max(), np.abs((b - m) @ e).max()
        for i in (-.62, .62):
            for j in (-1, 1): o = m + e * hl * i + s * j * (hs + .015); o[1] = lo + .14; T = np.arange(6) * np.pi / 3; P = [o + e * np.cos(t) * .31 + np.array([0, np.sin(t) * .31, 0]) for t in T]; wh += [[P[0], P[z], P[z + 1]] for z in (1, 2, 3, 4)]
    k.add("car_paint", np.array(wh), node="bg_cars", col=(22, 22, 24)); print("wheels", len(wh))
    # 5. the painted map: lawns and verges had a blue-green cast; set to the photo's lawn (107, 144, 65) and dry grass (161, 156, 99) against its white stand
    im = next(m for m in k.j["images"] if m["name"] == "ground_baked"); a = np.array(Image.open(io.BytesIO(k.raw(im["bufferView"]))).convert("RGB")).astype(float); R_, G_, B_ = a[..., 0], a[..., 1], a[..., 2]; sm = lambda x, p, q: np.clip((x - p) / (q - p), 0, 1) ** 2 * (3 - 2 * np.clip((x - p) / (q - p), 0, 1))
    w = (sm(G_ - np.maximum(R_, B_), 2, 12))[..., None]; dry = (sm(R_ - B_, 14, 30) * sm(G_ - B_, 10, 24) * sm(R_, 90, 130))[..., None] * (1 - w); a = a * (1 - w - dry) + a * (.82, .87, .53) * w + a * (.76, .77, .64) * dry
    blue = (sm(B_ - R_, 14, 24) * sm(R_, 60, 72))[..., None] * (1 - w) * (1 - dry); g = a.mean(-1, keepdims=True); a = a * (1 - blue) + g * .9 * blue
    from PIL import ImageDraw      # between the brick wall and the street: paved, no lawn (1992 aerial)
    m = Image.new("L", a.shape[1::-1]); ImageDraw.Draw(m).polygon([((x / 3000 + .5) * a.shape[1], (-y / 3000 + .5) * a.shape[0]) for x, y in ((4, 124), (-36, 116), (-64, 109), (-91, 101), (-95, 80), (-99, 50), (-101, 8), (-112, 8), (-113, 100), (-102, 113), (-64, 127), (-36, 134), (4, 143))], fill=255)
    a = np.where((np.asarray(m) > 0)[..., None] & (a[..., 1:2] > a[..., 0:1] + 3), np.array([112., 109, 104]), a)
    f = io.BytesIO(); Image.fromarray(a.clip(0, 255).astype("u1")).save(f, "WEBP", quality=88, method=6); k.blobs["ground_baked"] = f.getvalue(); im["_blob"] = "ground_baked"; im.pop("bufferView"); print("map", len(f.getvalue()) >> 10, "KB")
    next(m for m in k.j["materials"] if m["name"] == "far_land.001")["pbrMetallicRoughness"]["baseColorFactor"] = [.66, .68, .46, 1]
    k.save(str(OUT / "waca_backdrop_part1.glb"))
    # 6. the trees: dark olive, not blue-green; along the street and the car parks the photo's own, each where its trunk stands and as high and wide as it is there
    k = Kit(p2); k.j["materials"][0]["pbrMetallicRoughness"]["baseColorFactor"] = [.72, .60, .30, 1]; k.save(str(OUT / "waca_backdrop_part2.glb"))
    t = np.fromfile(trees, "<f4").reshape(-1, 6); c = np.fromfile(trees.replace(".bin", "_col.bin"), "<f4").reshape(-1, 3); L_ = c[:, 1:2] / np.median(c[:, 1]); KIND = dict(dark=(.012, .024, .010), mid=(.022, .038, .011), olive=(.027, .033, .012), gum=(.022, .028, .012), gold=(.060, .058, .018)); base = np.array([KIND[q] for q in ("dark", "mid", "olive", "gum")])[np.random.default_rng(5).integers(0, 4, len(c))]; c = base * np.clip(L_, .6, 1.5) ** .6
    def inside(P, x, y):
        P = np.array(P, float); o = np.zeros(len(x), bool)
        for a, b in zip(P, np.roll(P, -1, 0)): o ^= ((a[1] > y) != (b[1] > y)) & (x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1] + 1e-12) + a[0])
        return o
    SEEN = [(-232, 262), (-232, 150), (-118, 133), (-105, 118), (-108, 60), (-60, 60), (-20, 104), (60, 106), (72, 130), (10, 170), (-4, 205), (-40, 262)]      # what the photo looks down on: streets, parks, the street front
    out = inside(SEEN, t[:, 0], -t[:, 2]) | inside(HQP, t[:, 0], -t[:, 2]) | inside(ANX, t[:, 0], -t[:, 2]) | inside([(120, -11), (131, -12), (129, -37), (118, -36)], t[:, 0], -t[:, 2]); new = []; nc = []
    for u, v, top, wide, kd in ((103, 944, 790, 118, "mid"), (232, 960, 803, 112, "mid"), (395, 990, 815, 126, "mid"), (415, 872, 785, 92, "olive"), (276, 830, 757, 118, "dark"), (608, 990, 795, 222, "dark"), (922, 1080, 975, 128, "dark"), (712, 1235, 1047, 124, "gum"), (905, 1190, 1112, 70, "gum"), (1180, 1128, 1007, 78, "gum"), (1318, 1092, 1007, 82, "olive"),
                               (605, 1345, 1220, 182, "mid"), (805, 1445, 1288, 178, "mid"), (985, 1490, 1322, 262, "mid"), (1430, 892, 672, 150, "gum"), (1370, 885, 760, 90, "gum"), (1865, 876, 762, 138, "dark"), (1962, 915, 845, 86, "gold"), (2352, 1156, 1040, 82, "gum"), (2562, 1186, 1045, 98, "gum"), (2955, 1285, 1180, 90, "gum"), (1650, 872, 775, 88, "olive")):
        q = ray(u, v)
        if not q: print("no land under", u, v); continue
        p = np.array(q); dist = (p - EYE[0]) @ EYE[1]; hgt = 0.
        while hgt < 32:      # raised until its top reaches the photo's
            d = p + [0, 0, hgt] - EYE[0]; z = d @ EYE[1]
            if 750 - EYE[4] * (d @ EYE[3]) / z + PP[1] <= top: break
            hgt += .1
        new.append((p[0], p[2] - .1, -p[1], hgt, wide / 2 * dist / EYE[4], (u * 7 % 63) / 10)); nc.append(KIND[kd])
    print("near trees", len(t), "out", int(out.sum()), "in from the photo", len(new), np.round(new, 1).tolist()); np.concatenate([t[~out], np.array(new, "<f4")]).astype("<f4").tofile(OUT / "backdrop_trees.bin"); np.concatenate([c[~out], np.array(nc)]).astype("<f4").tofile(OUT / "backdrop_trees_col.bin")
if len(sys.argv) > 5: land(*sys.argv[3:6])
