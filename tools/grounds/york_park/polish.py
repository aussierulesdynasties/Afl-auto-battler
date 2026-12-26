"""polish.py: York Park's stands, roofs, masts, boundary and outsides built again from the ground's own aerials and photos.

    python polish.py [OUT]     untouched copies (BASE) -> OUT (york_park.glb, seats, legs), run again and again

x east, y up, z south, metres; the origin is the pitch's middle. Every rib, mast and roof edge stands where the state's 2025 aerial
(thelist.tas.gov.au) shows it, its height lean taken out (polish_plan.py); heights come from the September 2022 photos taken inside the
ground and the 2018 night photo from the hill, both with their cameras solved. The Western Stand's lower rows are the ones finished in
2026. Ours is the ground as it stood before the function centre came down: the new Centre West and Eastern stands are not built yet."""
import sys, os, math, shutil
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)).replace("\\", "/"); sys.path[:0] = [HERE, HERE + "/.."]
from glbkit import Kit, quad, tube
from polish_plan import ES, NO, NW, WS, cor, pol, br, fence_r
import polish_signs as SG; SG.sheet()
Q = "D:/Temp/claude/s/650216572181/scratchpad/two/"; BASE = Q + "base_look/york_park/"
OUT = (sys.argv[1] if len(sys.argv) > 1 else Q + "york_park/out").rstrip("/") + "/"; os.makedirs(OUT, exist_ok=True)

UP = np.array([0, 1.0, 0]); G = {}; SEATS = {}
def put(mat, tris, uv=None):
    tris = np.asarray(tris, float).reshape(-1, 3, 3)
    if uv is None:      # metres on the face's own plane: along the ground, and up (or away)
        n = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
        flat = np.abs(n[:, 1]) > .8; h = np.stack([-n[:, 2], np.zeros(len(n)), n[:, 0]], 1); h /= np.maximum(np.linalg.norm(h, axis=1, keepdims=True), 1e-9)
        u = np.where(flat[:, None], tris[..., 0], (tris * h[:, None]).sum(2)); v = np.where(flat[:, None], tris[..., 2], -tris[..., 1]); uv = np.stack([u, v], 2)
    G.setdefault(mat, []).append((tris, np.asarray(uv, float).reshape(-1, 3, 2)))
def v3(xz, y): xz = np.asarray(xz, float); return np.stack([xz[..., 0], np.broadcast_to(np.asarray(y, float), xz.shape[:-1]), xz[..., 1]], -1)
def strip(mat, A, B, mask=None):
    """a sheet between two lines of points (n, 3); u runs along, v across, in metres; mask picks the pieces"""
    A, B = np.asarray(A, float), np.asarray(B, float); a, b, c, d = A[:-1], A[1:], B[1:], B[:-1]
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(A, axis=0), axis=1))]; w = np.linalg.norm(B - A, axis=1); z = np.zeros(len(A))
    ua, ub = np.stack([s, z], 1), np.stack([s, w], 1); T = np.stack([np.stack([a, b, c], 1), np.stack([a, c, d], 1)], 1); U = np.stack([np.stack([ua[:-1], ua[1:], ub[1:]], 1), np.stack([ua[:-1], ub[1:], ub[:-1]], 1)], 1)
    if mask is not None: T, U = T[mask], U[mask]
    T, U = T.reshape(-1, 3, 3), U.reshape(-1, 3, 2); k = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) > 1e-6
    if k.any(): put(mat, T[k], U[k])
def wall(mat, xz, y0, y1, mask=None): strip(mat, v3(xz, y1), v3(xz, y0), mask)
def slab(mat, A, B, y0, y1, ends=True, under=None):
    """a slab between two plan lines"""
    strip(mat, v3(A, y1), v3(B, y1)); strip(under or mat, v3(A, y0), v3(B, y0)); wall(mat, A, y0, y1); wall(mat, B, y0, y1)
    if ends:
        for i in (0, -1): wall(mat, np.stack([A[i], B[i]]), y0, y1)
def bar(mat, a, b, w, h=None, up=UP):
    """a bar with no end caps, w across and h deep"""
    a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; L = np.linalg.norm(d)
    if L < 1e-3: return
    d /= L; s = np.cross(d, up if abs(d @ up) < .98 else (1.0, 0, 0)); s /= np.linalg.norm(s); u = np.cross(s, d); h = h or w
    c = [s * w / 2 + u * h / 2, -s * w / 2 + u * h / 2, -s * w / 2 - u * h / 2, s * w / 2 - u * h / 2]
    put(mat, np.concatenate([quad(a + c[i], b + c[i], b + c[i - 1], a + c[i - 1]) for i in range(4)]))
def bars(mat, P, w, h=None):
    for i in range(len(P) - 1): bar(mat, P[i], P[i + 1], w, h)
def rod(mat, a, b, r, n=3, r2=None): put(mat, tube(a, b, r, r2, n=n))
def poly(mat, P): P = np.asarray(P, float); put(mat, [[P[0], P[i], P[i + 1]] for i in range(1, len(P) - 1)])
def rail(mat, P, h=1.0, lines=(1.0, .5), post=1.8, w=.045):
    """a rail along the points P (n, 3), given at its feet"""
    P = np.asarray(P, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    for f in lines: bars(mat, P + UP * h * f, w)
    for q in np.linspace(0, s[-1], max(1, int(round(s[-1] / post))) + 1): p = np.array([np.interp(q, s, P[:, j]) for j in range(3)]); bar(mat, p, p + UP * h, w)
def boxy(mat, c, a, b, y0, y1, top=None):
    """an upright box over the plan parallelogram c +- a +- b"""
    c, a, b = (np.asarray(q, float) for q in (c, a, b)); P = np.array([c - a - b, c + a - b, c + a + b, c - a + b, c - a - b]); wall(mat, P, y0, y1); put(top or mat, quad(*v3(P[:4], y1))); put(mat, quad(*v3(P[:4], y0)))
def face(mat, a, b, y0, y1, uv=((0, 0), (1, 1)), nudge=None):
    """an upright picture from plan point a (its left, seen from the front) to b"""
    a, b = np.asarray(a, float), np.asarray(b, float)
    if nudge is not None: a, b = a + nudge, b + nudge
    (u0, v0), (u1, v1) = uv; A, B, C, D = v3(a, y0), v3(b, y0), v3(b, y1), v3(a, y1); put(mat, quad(A, B, C, D), [[(u0, v1), (u1, v1), (u1, v0)], [(u0, v1), (u1, v0), (u0, v0)]])

# ================================================================ a stand: places by rib number t (0, 1, 2 ... along it) and metres d behind the rib tips
class St:
    def __init__(s, ribs, hc, ht, hb, hm):
        s.F = np.array([cor(*w[0], hc, ht) for w in ribs]); s.B = np.array([cor(*w[1], hc, hb) for w in ribs]); s.M = np.array([cor(*w[2], hc, hm) for w in ribs])
        s.n = len(ribs); s.L = np.linalg.norm(s.B - s.F, axis=1); s.D = (s.B - s.F) / s.L[:, None]
        t = np.linspace(-.8, s.n - .2, 6000); p = s.at(t, 0); s._t = t; s._b = np.degrees(np.unwrap(np.arctan2(p[:, 0], -p[:, 1]))); s._b += 360 * round((ribs[0][0][0] - s._b[0]) / 360)
    def dir(s, t):
        t = np.asarray(t, float); i = np.clip(np.floor(t).astype(int), 0, s.n - 2); f = (t - i)[..., None]; D = s.D[i] * (1 - f) + s.D[i + 1] * f; return D / np.linalg.norm(D, axis=-1, keepdims=True)
    def at(s, t, d):
        t, d = np.broadcast_arrays(np.asarray(t, float), np.asarray(d, float)); i = np.clip(np.floor(t).astype(int), 0, s.n - 2); f = (t - i)[..., None]
        return s.F[i] * (1 - f) + s.F[i + 1] * f + d[..., None] * s.dir(t)
    def T(s, b):
        """the rib number whose front lies at bearing b"""
        return np.interp(np.asarray(b, float), s._b, s._t)
    def bay(s, t, d): return np.linalg.norm(s.at(np.asarray(t, float) + .01, d) - s.at(np.asarray(t, float) - .01, d), axis=-1) / .02
    def P(s, t, d, y): return v3(s.at(t, d), y)

TE = St(ES, 9, 9.2, 8.0, 12.3); TN = St(NO, 9, 9.2, 8.0, 12.3); TW = St(NW, 9, 9.2, 8.0, 12.3); WE = St(WS, 16, 16.6, 15.6, 18.8)
# the Western Stand's gutter once more, clicked where the wall below it had been taken for it (2025 aerial, 16.1 m up)
from polish_plan import un
G_ = np.array([un(*q, 16.1) for q in ((-106.28, 38.85), (-104.84, 45.31), (-103.31, 51.18), (-101.03, 57.72), (-99.39, 62.06), (-97.86, 65.46), (-95.99, 69.54))])
for i in range(7, 10):
    s_ = np.linspace(20, 27, 1401); c = WE.F[i] + s_[:, None] * WE.D[i]; j = np.argmin(np.min(np.stack([np.linalg.norm(c - np.stack([np.interp(c[:, 1], G_[:, 1], G_[:, 0]), c[:, 1]], 1), axis=1)]), 0)); WE.L[i] = s_[j]; WE.B[i] = c[j]
class Lin:
    """a straight bank set under a curved roof: square to rib tc (or to ang degrees, x to z), its own zero sh metres behind the rib tips there; t counts in bays of b metres along it"""
    def __init__(s, st, tc, sh, b, ang=None):
        D = np.asarray(st.dir(tc), float).ravel(); s.M = np.asarray(st.at(tc, 0.), float).ravel() + D * sh; s.st, s.tc, s.b = st, tc, b
        if ang is not None: D = np.array([math.cos(math.radians(ang)), math.sin(math.radians(ang))])
        s.D_ = D; s.u = np.array([-D[1], D[0]])
        if (np.asarray(st.at(tc + .5, 0.)).ravel() - s.M) @ s.u < 0: s.u = -s.u
    def dir(s, t): return np.broadcast_to(s.D_, np.shape(t) + (2,)) if np.shape(t) else s.D_
    def at(s, t, d): t, d = np.broadcast_arrays(np.asarray(t, float), np.asarray(d, float)); return s.M + s.u * ((t - s.tc) * s.b)[..., None] + s.D_ * d[..., None]
    def P(s, t, d, y): return v3(s.at(t, d), y)
    def bay(s, t, d): return np.full(np.broadcast(np.asarray(t, float), np.asarray(d, float)).shape, s.b)
    def tz(s, p): e = np.asarray(p, float) - s.M; return s.tc + e @ s.u / s.b, e @ s.D_
def tdof(st, p):
    """rib number and depth of plan points on a curved stand"""
    p = np.asarray(p, float).reshape(-1, 2); T = np.linspace(-1.5, st.n + .5, 400); g = st.at(T, 9.); t = T[np.argmin(((p[:, None] - g[None]) ** 2).sum(2), 1)]; d = np.full(len(p), 9.)
    for _ in range(12):
        e = p - st.at(t, d); D = st.dir(t); d = d + (e * D).sum(1); e = p - st.at(t, d); U = st.at(t + .05, d) - st.at(t - .05, d); L = np.linalg.norm(U, axis=1); t = t + (e * U).sum(1) / L / (L / .1)
    return t, d
def grid(st, t0, t1, d, breaks, step=.5):
    """the rib numbers a row is drawn through: every half bay and both sides of each break (t, half width in metres)"""
    half = [(q[0], q[1] if len(q) > 2 else q[1] / float(st.bay(q[0], d))) for q in breaks]; g = [q for q in np.arange(math.ceil(t0 / step) * step, t1, step) if q > t0 + .02 and all(abs(q - t) > w + .02 for t, w in half)]
    e = [t + sg * w for t, w in half for sg in (-1, 1)]; return np.array(sorted([t0, t1] + g + [min(max(x, t0), t1) for x in e])), half

def bank(st, t0, t1, d0, y0, n, dep, rise, aisles, foot, colour="seat_plastic", aw=1.06, cuts=(), gaps=(), tread="yp_conc", face_mat="yp_conc", step="yp_step", pitch=.5, ends=(1, 1), side="yp_navy", at=None, seat_in=.0, dens=60, lim=None, across=False, short=()):
    """seating rows between ribs t0 and t1: row k stands on y0 + k rise from d0 + k dep; aisles at those t, straight up the rake;
    cuts (t, half width, first row, last row) are left open for a doorway, gaps (from rib, to rib, first row, last row) too; across: the last row runs on over the head of the aisles. foot: the height the front face goes down to."""
    at = at or st.at; S = SEATS.setdefault(colour, [])
    for k in range(n):
        if lim: t0, t1 = lim(k)
        ak = list(aisles) + [a for a, l in short if k <= l]; up = list(aisles) + [a for a, l in short if k < l]; br_ = [(a, aw / 2) for a in ak]
        d, y = d0 + k * dep, y0 + k * rise; cu = [c for c in cuts if c[2] <= k <= c[3]]; gp = [c for c in gaps if c[2] <= k <= c[3]]; nx = [c for c in gaps if c[2] <= k + 1 <= c[3]]; pv = [c for c in gaps if c[3] == k - 1]; B_ = br_ + [(c[0], c[1]) for c in cu] + [((c[0] + c[1]) / 2, (c[1] - c[0]) / 2, 1) for c in gp + pv]
        ta, half = grid(st, t0, t1, d, B_); tb, _ = grid(st, t0, t1, d + dep, B_)
        if len(ta) != len(tb): tb = ta
        mid = (ta[:-1] + ta[1:]) / 2; ai = np.zeros(len(mid), bool); op = np.zeros(len(mid), bool)
        for (a, h) in half[:len(br_)]: ai |= np.abs(mid - a) < h
        op = np.zeros(len(mid), bool); ov = op.copy()
        for j, (a, h) in enumerate(half[len(br_):]):
            if j < len(cu) + len(gp): op |= np.abs(mid - a) < h
            else: ov |= np.abs(mid - a) < h
        A, B = at(ta, d), at(tb, d + dep); yb = foot if k == 0 else y - rise
        strip(tread, v3(A, y), v3(B, y), ~ai & ~op); strip(tread if across and k == n - 1 else step, v3(A, y), v3(B, y), ai & ~op)
        fr = ~op & ~ov; wall(face_mat, A, yb, y, ~ai & fr); hd = across and k == n - 1; wall("yp_black" if hd else step, A, yb if k else max(foot, y - rise), y, ai & fr)
        if k == 0 and foot < y - rise: wall(face_mat, A, foot, y - rise, ai)
        # aisles: the half step on each tread, and the dark strip on every edge
        for (a, h) in half[:len(br_)]:
            if any(abs(a - c[0]) < .5 for c in cu) or any(c[0] < a < c[1] for c in gp): continue
            if k < n - 1 and a in up and not any(c[0] < a < c[1] for c in nx):
                q = np.array([a - h, a + h]); m = d + dep * .52; C, D = at(q, m), at(q, d + dep); ym = y + rise / 2; strip(step, v3(C, ym), v3(D, ym)); wall(step, C, y, ym)
                
            q = np.array([a - h, a + h]); wall("yp_black", at(q, d - .006), y - .03, y)
        # seats, their backs against the riser behind
        als = () if across and k == n - 1 else ak
        tt = np.linspace(t0, t1, max(8, int((t1 - t0) * dens))); db = d + dep - .03; p = at(tt, db); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
        blk = sorted([(np.interp(a, tt, s) - h, np.interp(a, tt, s) + h) for a, h in [(a, aw / 2) for a in als] + [(c[0], c[1] + .12) for c in cu]] + [(np.interp(c[0], tt, s) - .06, np.interp(c[1], tt, s) + .06) for c in gp]); eg = .36 if lim else .1; lo = eg; spans = []
        for a, b in blk: spans.append((lo, a)); lo = max(lo, b)
        spans.append((lo, s[-1] - eg))
        for a, b in spans:
            m = int((b - a) / (pitch * .95) + 1e-6)
            if m < 2: continue
            q = (a + b) / 2 + (np.arange(m) - (m - 1) / 2) * min(pitch, (b - a) / m); ts = np.interp(q, s, tt); p0 = at(ts, db - seat_in); D = p0 - at(ts, db - seat_in - .5); D /= np.linalg.norm(D, axis=1, keepdims=True); z = -D
            S.append(np.stack([z[:, 1], 0 * ts, z[:, 0], p0[:, 0], 0 * ts, 0 * ts + 1, 0 * ts, 0 * ts + y, -z[:, 0], 0 * ts, z[:, 1], p0[:, 1]], 1))
    for t, on in ((t0, ends[0]), (t1, ends[1])):        # the bank's closed sides
        if on:
            P0, P1 = [], []
            for k in range(n):
                for e in (0, 1): p = at(np.array([t]), d0 + (k + e) * dep)[0]; P1.append(v3(p, y0 + k * rise)); P0.append(v3(p, foot))
            strip(side, P1, P0)
    for c in cuts:                                       # a doorway's own sides
        for sg in (-1, 1):
            P0, P1 = [], []
            for k in range(c[2], c[3] + 1):
                for e in (0, 1): dd = d0 + (k + e) * dep; p = at(np.array([c[0] + sg * c[1] / float(st.bay(c[0], dd))]), dd)[0]; P1.append(v3(p, y0 + k * rise)); P0.append(v3(p, foot))
            strip(side, P1, P0)

# ================================================================ roofs
def roof(st, yf, yb, notch=None, thick=.16, top="roof_white", under="yp_soffit_dk", edge="yp_white", steel="yp_steel_dk", beam="yp_rib", purl=1.5, end=.12, skip=(), rib=(.3, .5), fin=.85, gut=.4, bg=(-.1, .28)):
    """sheets straight from rib to rib between the front edge (fin metres behind the rib tips) and the back; the ribs, purlins and gutters below"""
    e0_, e1_ = end if isinstance(end, tuple) else (end, end); beam = beam or steel; Y = lambda t, d: yf + (yb - yf) * (np.asarray(d, float) - fin) / 19.0
    ts = np.r_[-e0_, np.arange(0, st.n), st.n - 1 + e1_]; notch = notch or {}
    Ld = np.interp(ts, np.arange(st.n), st.L) - .3
    for i in range(len(ts) - 1):
        a, b = ts[i], ts[i + 1]; bay = i - 1; q = np.array([a, b]); e0 = np.array([fin, fin]); e1 = np.array([Ld[i], Ld[i + 1]])
        if bay in notch: e1 = np.minimum(e1, notch[bay])
        A, B = st.at(q, e0), st.at(q, e1); strip(top, v3(A, Y(q, e0)), v3(B, Y(q, e1))); strip(under, v3(A, Y(q, e0) - thick), v3(B, Y(q, e1) - thick)); bar(edge, v3(B[0], Y(a, e1[0]) + bg[0]), v3(B[1], Y(b, e1[1]) + bg[0]), .2, bg[1])
        bar(edge, v3(A[0], yf + .08 - gut / 2), v3(A[1], yf + .08 - gut / 2), .2, gut)
        if 0 <= bay < st.n - 1:
            for d in np.arange(fin + purl * .8, min(e1) - .3, purl): R = st.at(q, d); bar(steel, v3(R[0], Y(0, d) - thick - .06), v3(R[1], Y(0, d) - thick - .06), .07, .12)
    for t in (-e0_, st.n - 1 + e1_):
        L = float(np.interp(t, np.arange(st.n), st.L)) - .3; bar(edge, st.P(t, fin, yf - .06), st.P(t, L, Y(t, L) - .06), .12, .34)
    for i in range(st.n):
        L = st.L[i] - .3; mid = min(6.0, L / 2)
        if i in skip: continue
        bar(beam, st.P(i, fin, Y(i, fin) - thick - rib[0] / 2), st.P(i, mid, Y(i, mid) - thick - (rib[0] + rib[1]) / 4), .15, rib[0]); bar(beam, st.P(i, mid, Y(i, mid) - thick - (rib[0] + rib[1]) / 4), st.P(i, L, Y(i, L) - thick - rib[1] / 2), .17, rib[1])
        # the rib's white nose past the edge, a flat plate cut to a point
        s = np.array([-st.D[i][1], 0, st.D[i][0]]) * .06; p, q, r = st.P(i, -.05, Y(i, 0) + .1), st.P(i, fin + .25, Y(i, fin) + .12), st.P(i, fin + .1, Y(i, fin) - .5)
        put(edge, np.concatenate([quad(p - s, q - s, r - s, r - s), quad(p + s, q + s, r + s, r + s), quad(p - s, p + s, q + s, q - s), quad(p - s, p + s, r + s, r - s)])[[0, 2, 4, 5, 6, 7]])
        bar(edge, st.P(i, fin, Y(i, fin) + .1), st.P(i, L, Y(i, L) + .1), .14, .2)
    return Y
def tents(st, Y, apex, fwd=.28, back=5.0, spike=3.0, r=.11, rods=True, skip=(), top=False):
    """the frame over the roof: at each rib a post, a strut forward and one back, and thin rods to the feet of the next ribs' posts"""
    A = []; feet = []
    for i in range(st.n):
        dm = float((st.M[i] - st.F[i]) @ st.D[i]); m = st.at(float(i), dm); feet.append((dm, m)); a = v3(m, apex); A.append(a); L = st.L[i] - .35
        rod("yp_white", v3(m, float(Y(i, dm))), a, r * .9, 6); d1, d2 = fwd * L, min(dm + back, L)
        rod("yp_white", st.P(i, d1, float(Y(i, d1)) + .1), a, r, 6); rod("yp_white", st.P(i, d2, float(Y(i, d2)) + .1), a, r, 6)
        if spike: rod("yp_white", a - UP * .1, a + UP * spike, .05, 4, .03)
        bar("yp_white", a - UP * .22, a + UP * .12, .24, .24)
    for i in range(st.n - 1):
        dm0, m0 = feet[i]; dm1, m1 = feet[i + 1]
        if rods: rod("yp_white", A[i], v3(m1, float(Y(0, dm1)) + .12), .036); rod("yp_white", A[i + 1], v3(m0, float(Y(0, dm0)) + .12), .036)
        if top: rod("yp_white", A[i], A[i + 1], .045, 4)
        bar("yp_white", v3(m0, float(Y(0, dm0)) + .14), v3(m1, float(Y(0, dm1)) + .14), .1, .12)
    return A

# ================================================================ the three terraces: east and south, north, north-west
YT = {}
def skin(st, t0, t1, d=15.3, notch=(), xb=(), pipes=True, way=None):
    """the terraces' outside (2022_02, camera solved to 2 px from the frames' tops and the columns' feet): white columns a metre inside the roof's back
    edge, a white beam between them at 5.1-5.35 m, a second row of columns under the frames, crossed rods between the two rows at every rib,
    behind them the ribbed navy wall under a pale band, grey panels over it a step further in, and the dark under the roof"""
    q = st.line(t0, t1); Y = YT[id(st)]; L = st.at(q, d); U = st.at(q, d - .55); yu = float(Y(0, d - .55))
    wall("yp_navyrib", L if way is None else st.at(st.line(way, t1), d), 0, 4.72); slab("yp_white", st.at(q, d - .02), st.at(q, d + .1), 4.72, 5.08); strip("yp_conc", v3(U, 5.08), v3(L, 5.08)); wall("yp_panel", U, 5.08, yu - .85); wall("yp_band", U, yu - .85, yu - .15)
    I = [i for i in range(st.n) if t0 - (.05 if way is None else .5) <= i <= t1 + .05]; D = {i: st.L[i] - 1.0 for i in I}; DI = 15.55
    for i in I:
        o = D[i]; yo, yi = float(Y(i, o)) - .42, float(Y(i, DI)) - .42; boxy("yp_conc", st.at(i, o), (.26, 0), (0, .26), 0, .28)
        rod("yp_white", st.P(i, o, .2), st.P(i, o, yo), .17, 10); rod("yp_white", st.P(i, DI, 0), st.P(i, DI, yi), .14, 8); bar("yp_white", st.P(i, DI, 5.22), st.P(i, o, 5.22), .1, .2)
        for a, b in (((o - .1, yo - .1), (DI + .1, .25)), ((DI + .1, yi - .1), (o - .1, .4))): rod("yp_white", st.P(i, *a), st.P(i, *b), .04, 4)
        e = float(st.L[i]) - .32; bar("yp_steel", st.P(i, e - .1, float(Y(i, e)) - .35), st.P(i, e + .34, float(Y(i, e)) + .34), .05, .22)      # the rib's end plate past the gutter
        if pipes:
            f = lambda m, dd: i + m / float(st.bay(min(max(i, .1), st.n - 1.1), dd)); P = [st.P(f(.3, o), o + .75, yo + .2), st.P(f(.3, o), o + .16, yo - .15), st.P(f(.3, o), o + .16, 5.75), st.P(f(-.35, o), o + .26, 5.45)]
            for a, b in zip(P[:-1], P[1:]): rod("yp_white", a, b, .05, 5)
    for i, j in zip(I[:-1], I[1:]):
        bar("yp_white", st.P(i, D[i], 5.22), st.P(j, D[j], 5.22), .14, .25)
        if i in xb:
            for (p, y0), (r, y1) in ((((i, D[i]), .4), ((j, D[j]), 5.05)), (((i, D[i]), 5.05), ((j, D[j]), .4))): rod("yp_white", st.P(*p, y0), st.P(*r, y1), .045, 4)
        if i in notch: roofstair(st, i, D[i])
def roofstair(st, i, o):
    """the steel stair up through the roof where its back edge is cut away (2022_02; 2018 from the air)"""
    f = lambda m, dd: i + .5 + m / float(st.bay(i + .5, dd)); Yt = float(YT[id(st)](i, 15.4)) + .05; ym = 5.35 + (Yt - 5.35) * .5; S = "yp_steel"
    slab(S, np.stack([st.at(f(-2.7, 15.5), 15.5), st.at(f(2.7, 15.5), 15.5)]), np.stack([st.at(f(-2.7, o), o), st.at(f(2.7, o), o)]), 5.3, 5.36)
    for m0, m1, dd, y0, y1 in ((1.5, -1.2, 18.6, 5.36, ym), (-1.2, 1.5, 17.0, ym, Yt)): stair((st.at(f(m0, dd), dd), st.at(f(m1, dd), dd)), .95, y0, y1, 10, S, S, solid=False)
    slab(S, np.stack([st.at(f(-2.4, 16.4), 16.4), st.at(f(-1.2, 16.4), 16.4)]), np.stack([st.at(f(-2.4, 19.1), 19.1), st.at(f(-1.2, 19.1), 19.1)]), ym - .06, ym); slab(S, np.stack([st.at(f(1.5, 15.4), 15.4), st.at(f(2.6, 15.4), 15.4)]), np.stack([st.at(f(1.5, 17.5), 17.5), st.at(f(2.6, 17.5), 17.5)]), Yt - .06, Yt)
    rail(S, np.array([st.P(f(-1.2, 19.05), 19.05, ym), st.P(f(-2.35, 19.05), 19.05, ym), st.P(f(-2.35, 16.45), 16.45, ym), st.P(f(-1.2, 16.45), 16.45, ym)]), 1.0, (1.0, .5), 1.2, .04); rail(S, np.array([st.P(f(1.5, 17.45), 17.45, Yt), st.P(f(2.55, 17.45), 17.45, Yt), st.P(f(2.55, 15.5), 15.5, Yt)]), 1.0, (1.0, .5), 1.2, .04)
    rail(S, np.array([st.P(f(2.65, 15.7), 15.7, 5.36), st.P(f(2.65, o - .2), o - .2, 5.36), st.P(f(-2.65, o - .2), o - .2, 5.36), st.P(f(-2.65, 15.7), 15.7, 5.36)]), 1.0, (1.0, .5), 1.4, .04)
def line(st, t0, t1, step=.5): return np.unique(np.round(np.r_[t0, t1, np.arange(math.ceil((t0 + .02) / step) * step, t1, step)], 5))
St.line = line
def inner(st, t0, t1, d, y0, mat="yp_band", ends=(0, 0), deep=15.3):
    """the dark wall behind the last row, up to the roof"""
    Y = YT[id(st)]; q = st.line(t0, t1); wall(mat, st.at(q, d), y0, float(Y(0, d)) - .16)
    for t, on in ((t0, ends[0]), (t1, ends[1])):      # the closed end of what stands behind the seats
        if on: a, b = st.at(t, d), st.at(t, deep); strip("yp_navyrib", np.stack([v3(a, float(Y(0, d)) - .2), v3(b, float(Y(0, deep)) - .2)]), np.stack([v3(a, 0), v3(b, 0)]))

# ---- east and south
NTE = {8: 15.4, 21: 15.4, 35: 15.4}; YT[id(TE)] = roof(TE, 9.6, 8.8, notch=NTE, end=(.26, .29)); TOPS = tents(TE, YT[id(TE)], 12.75, back=4.4)
tE = lambda b: float(TE.T(b)); E0, E1 = tE(77.9), tE(152.6)
# the banks under the curved roofs are straight, with their aisles all one way (2018 drone photo, 2022_11, 2022_12, the 2012 panorama): two in the east, four in the south, three in the north
Lin.line = line
EN, ES = Lin(TE, 4.85, .95, 5.348), Lin(TE, 15.6, .95, 5.362); EN0, ES1 = .294, 20.4
AEN, AES = (1.254, 2.596, 3.92, 5.82, 7.14, 8.43), (12.66, 13.97, 15.86, 17.2, 18.51)
EYE = np.array([-66.766, 1.663, -53.322])       # where 2022_11 was taken from: what was read off it keeps its place in the picture when it moves back
def sight(p, a, b):
    """where the line from that eye through the plan point p meets the plan line a-b: (part of the way from a to b, how much farther off than p)"""
    o = EYE[[0, 2]]; r, e = np.asarray(p, float) - o, np.asarray(b, float) - a; M = np.array([[r[0], -e[0]], [r[1], -e[1]]]); k, f = np.linalg.solve(M, np.asarray(a, float) - o); return f, k
def rt(L, t, d, dn): a, b = L.at(0., dn), L.at(20., dn); return float(sight(TE.at(t, d), a, b)[0]) * 20
class Back:
    """a bent line of wall: at(t, d) takes the old place on the curve, d metres behind the rib tips, to its place on this line, keeping it as far in front of the wall as it was"""
    def __init__(s, P, d0): s.p, s.d0 = np.asarray(P, float), d0
    def at(s, t, d):
        t, d = np.broadcast_arrays(np.asarray(t, float), np.asarray(d, float)); out = []
        for x, y in zip(t.ravel(), d.ravel()):
            q = TE.at(x, y); c = [(i, *sight(q, s.p[i], s.p[i + 1])) for i in range(len(s.p) - 1)]; i, f, k = min(c, key=lambda z: max(0, -z[1], z[1] - 1)); e = s.p[i + 1] - s.p[i]; n = np.array([e[1], -e[0]]) / np.linalg.norm(e); n = n * np.sign(n @ (EYE[[0, 2]] - s.p[i])); out.append(s.p[i] + e * f + n * (s.d0 - y))
        return np.array(out).reshape(t.shape + (2,))
    def P(s, t, d, y): return v3(s.at(t, d), 1.663 + (np.asarray(y, float) - 1.663) * 1.015)
    def bay(s, t, d): return TE.bay(t, d)
    def dir(s, t): return TE.dir(t)
def dark(st, P, y0, mat="yp_band", drop=.16):
    """the dark wall behind the last row, up to the roof, along plan points"""
    P = np.asarray(P, float); Q = [P[0]]
    for a, b in zip(P[:-1], P[1:]): n = max(1, int(np.linalg.norm(b - a) / 2.7)); Q += [a + (b - a) * k / n for k in range(1, n + 1)]
    Q = np.array(Q); d = tdof(st, Q)[1]; yt = np.array([float(YT[id(st)](0, x)) for x in d]) - drop; strip(mat, v3(Q, yt), v3(Q, y0))
def closed(st, p, t, y0=0, deep=15.3):
    """the closed end of what stands behind the seats, from the plan point p to the outside wall at rib t"""
    p = np.asarray(p, float); q = np.asarray(st.at(t, deep), float); d = tdof(st, np.stack([p, q]))[1]; Y = [float(YT[id(st)](0, x)) - .2 for x in d]; strip("yp_navyrib", np.stack([v3(p, Y[0]), v3(q, Y[1])]), np.stack([v3(p, y0), v3(q, y0)]))
YW = 2.08
def stair(P, w, y0, y1, n, mat="yp_conc", rails="yp_white", sides=True, solid=True):
    """a flight from the plan point P[0] at y0 up to P[1] at y1, w wide"""
    a, b = np.asarray(P[0], float), np.asarray(P[1], float); d = (b - a) / n; s = np.array([-d[1], d[0]]) / np.linalg.norm(d) * w / 2; r = (y1 - y0) / n
    for k in range(n):
        p, q = a + d * k, a + d * (k + 1); y = y0 + r * (k + 1); T = np.stack([p - s, p + s]); U = np.stack([q - s, q + s]); strip(mat, v3(T, y), v3(U, y)); wall(mat, T, y - r, y); strip("yp_black", v3(T, y + .004), v3(T + d / np.linalg.norm(d) * .05, y + .004))
        if solid:
            for g in (-1, 1): wall(mat, np.stack([p + s * g, q + s * g]), y0 if solid is True else y - r - .25, y)
    if not solid or solid == "open": strip(mat, v3(np.stack([a - s, a + s]), y0 - .2), v3(np.stack([b - s, b + s]), y1 - .25))
    if rails:
        for g in (-1, 1): rail(rails, np.stack([v3(a + s * g * .95, y0 + r), v3(b + s * g * .95, y1)]), 1.0, (1.0, .5), 1.3)
STL, STR = tuple(rt(EN, x, .6, .6) for x in (8.6, 9.27)), tuple(rt(ES, x, .6, .6) for x in (11.86, 12.5))      # the landings in front of the walk, each with a flight falling toward the gate (2022_11)
gL = lambda k: np.interp(k, [0, 3, 6, 9], [9.814, 9.861, 9.912, 9.935]); gR = lambda k: 11.16
def east(L, AL, t0, t1, w0, w1, land, gate, lim, g):
    """rows between t0 and t1, the walk in front from w0 to w1; land: the landing in front of it; gate: the end by the gate; g: where row k stops there"""
    D0, Y0 = 2.3, YW; bank(L, t0, t1, D0, Y0, 10, .8, .31, AL, YW - .05, step="yp_conc_lt", ends=(0, 0), face_mat="yp_teal_dk", lim=lim, across=True)
    q = L.line(w0, w1); A, B = L.at(q, 1.15), L.at(q, D0); slab("yp_conc", A, B, YW - .23, YW, under="yp_black")      # the walk along the front
    wall("yp_black", L.at(L.line(t0, t1), 2.25), 0, YW - .23)                                                            # the dark under it
    for t in (t0, t1):
        f = g if t == gate else (lambda k, t=t: t); K = range(10); top, low = [L.P(t, 1.15, YW), L.P(f(0), D0, YW)], [L.P(t, 1.15, 0), L.P(f(0), D0, 0)]
        if t == gate: top, low = top[1:], low[1:]
        for k in K:
            y = YW + .31 * k; top += [L.P(f(k), D0 + k * .8, y), L.P(f(k), D0 + (k + 1) * .8, y)]; low += [L.P(f(k), D0 + k * .8, 0), L.P(f(k), D0 + (k + 1) * .8, 0)]
            if k < 9 and t == gate: top.append(L.P(f(k + 1), D0 + (k + 1) * .8, y)); low.append(L.P(f(k + 1), D0 + (k + 1) * .8, 0))
        strip("yp_navyrib", np.array(top), np.array(low)); R_ = [L.P(f(0), D0, YW), L.P(f(9), D0 + 8, YW + 2.79)] if t == gate else [L.P(t, 1.2, YW)] * (L is ES) + [L.P(t, D0, YW), L.P(t, D0 + 8, YW + 2.79)]
        rail("yp_white", np.array(R_), 1.05, (1.0, .5), 1.6)
    wg = w1 if gate == t1 else w0; rail("yp_white", np.array([L.P(wg, 1.22, YW), L.P(wg, D0 - .03, YW), L.P(gate, D0 - .03, YW)]), 1.05, (1.0, .66, .33), 1.2); strip("yp_conc", np.array([L.P(wg, 1.15, YW), L.P(wg, D0, YW)]), np.array([L.P(wg, 1.15, YW - .23), L.P(wg, D0, YW - .23)]))
    l0, l1 = land; sg = 1 if gate == t1 else -1; out = l0 if sg > 0 else l1; dn = l1 if sg > 0 else l0; op = sorted((out + sg * .02, out + sg * .27))      # the way from the walk on to the landing
    for u, w in ((w0, op[0]), (op[1], w1)): rail("yp_white", L.P(L.line(u, w), 1.22, YW), 1.03, (), 1.5, .06); bars("yp_white", L.P(L.line(u, w), 1.22, YW - .03), .06); [bars("yp_steel", L.P(L.line(u, w), 1.22, YW + y), .012) for y in (.25, .5, .75, 1.0)]      # posts and thin wires; the two solid rails are at the walk's own level and under it
    P = L.P(q, 1.22, YW); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    for f in np.linspace(0, s[-1], int(s[-1] / 1.5) + 1): p = np.array([np.interp(f, s, P[:, j]) for j in range(3)]); p[1] = 0; bar("yp_white", p, p + UP * 1.86, .07)
    bars("yp_white", L.P(q, 1.22, 1.44), .06); z = L.line(l0, l1); slab("yp_conc", L.at(z, .06), L.at(z, 1.15), YW - .2, YW, under="yp_black"); wall("yp_white", L.at(z, .05), YW - .24, YW + .02)
    rail("yp_white", np.array([L.P(out, 1.18, YW), L.P(out, .1, YW), *[L.P(x, .1, YW) for x in (z if sg > 0 else z[::-1])[1:]]]), 1.05, (1.0, .5), 1.4)
    for x in np.linspace(l0, l1, 4): p = L.at(x, .12); bar("yp_white", v3(p, 0), v3(p, YW - .2), .07)
    p = L.at(dn, .6); u = L.at(dn + sg * .1, .6) - p; u /= np.linalg.norm(u); n = L.dir(dn); stair((p + u * 3.42, p), 1.05, 0, YW, 12, mat="yp_conc_lt", solid=False)
    for o in (-.56, .56): a, b = v3(p + n * o, YW + .02), v3(p + u * 3.5 + n * o, .02); put("yp_white", quad(a, b, b - UP * 0 - np.r_[u[0], 0, u[1]] * .42, a - UP * .26))
GL0, GR0 = 9.814, 11.16
east(EN, AEN, EN0, GL0, EN0, rt(EN, 9.9, 1.15, 1.15), STL, GL0, lambda k: (EN0, float(gL(k))), gL); east(ES, AES, GR0, ES1, rt(ES, 11.03, 1.15, 1.15), ES1, STR, GR0, lambda k: (float(gR(k)), ES1), gR)
BK = Back([EN.at(EN0, 10.35), EN.at(9.95, 10.35), ES.at(11.155, 10.35), ES.at(ES1, 10.35)], 10.35); FR = Back([EN.at(EN0 - .5, 1.15), EN.at(10.4, 1.15), ES.at(10.7, 1.15), ES.at(ES1, 1.15)], 1.15)
dark(TE, BK.p, 4.6); closed(TE, BK.p[3], E1); skin(TE, E0, E1, notch=NTE, way=.55)
# the open bay at the stand's north end (2022_10, 2022_12): the back wall runs on to the first rib's columns over a blue band and a white beam, the way in is under it, and the walk ends in a landing over blue boards
def north_end():
    a, r, w = BK.p[0], TE.at(0, 15.4), TE.at(.55, 15.3); q = np.stack([a, r]); y_ = [float(YT[id(TE)](0, x)) - .16 for x in tdof(TE, q)[1]]; strip("yp_band", np.stack([v3(a, y_[0]), v3(r, y_[1])]), v3(q, 5.92)); wall("yp_navyrib", q, 4.84, 5.74); f = np.array([r[1] - a[1], a[0] - r[0]]); f *= -np.sign(f @ a) / np.linalg.norm(f)
    bar("yp_white", v3(a + f * .06, 5.83), v3(r + f * .06, 5.83), .1, .2); bar("yp_white", v3(a, 4.75), v3(r, 4.75), .2, .2); wall("yp_navyrib", np.stack([a, w]), 0, 4.74); poly("yp_under", v3(np.stack([a, w, TE.at(E0, 15.3), r]), 4.75))
    m, k0, k1 = TE.at(.5, float(TE.L[0]) - 1), TE.at(0, float(TE.L[0]) - 1), TE.at(1, float(TE.L[1]) - 1); [rod("yp_white", v3(p, .35), v3(m, 5.12), .06, 6) for p in (k0, k1)]
    L = EN; e = EN0 - 3.8 / L.b; s0 = EN0 - 1.3 / L.b; z = np.array([e, EN0]); slab("yp_conc", L.at(z, 1.15), L.at(z, 2.4), YW - .2, YW, under="yp_black"); wall("yp_navyrib", L.at(z, 1.19), 0, YW - .2); [strip("yp_navyrib", np.stack([L.P(t, 1.19, YW - .2), L.P(t, 2.36, YW - .2)]), np.stack([L.P(t, 1.19, 0), L.P(t, 2.36, 0)])) for t in (e, EN0)]; wall("yp_navyrib", L.at(np.array([e, s0]), 2.36), 0, YW - .2)
    rail("yp_white", np.array([L.P(EN0, 1.22, YW), L.P(e + .008, 1.22, YW), L.P(e + .008, 2.34, YW), L.P(s0, 2.34, YW)]), 1.05, (1.0, .66, .33), 1.25); t = EN0 - .66 / L.b; stair((L.at(t, 2.4 + 12 * .28), L.at(t, 2.4)), 1.2, 0, YW, 12)
north_end()
# the double gate between the two halves (2022_11): two dark leaves with white crossed braces between weathered posts, under one long pale beam
def gate_e():
    g = lambda t, o=0.0: BK.at(t, 10.2 - o); X = [9.52, 9.9, 10.4, 10.9, 11.33]; wall("yp_navy", np.stack([g(X[0]), g(X[1])]), 0, 4.75); wall("yp_band", np.stack([g(X[3]), g(X[4])]), 0, 4.75); wall("yp_band", np.stack([g(X[0], .02), g(X[4], .02)]), 4.8, 6.0)
    bar("yp_conc_lt", v3(g(9.56, .16), 4.75), v3(g(11.32, .16), 4.75), .22, .3)
    for x in (X[1], X[3]): bar("yp_conc_lt", v3(g(x, .16), 0), v3(g(x, .16), 4.62), .24)
    for a, b in ((9.945, 10.385), (10.415, 10.855)):
        wall("yp_band", np.stack([g(a), g(b)]), .05, 4.45)
        for x in (a, b): bar("yp_white", v3(g(x, .1), .05), v3(g(x, .1), 4.45), .1)
        for y in (.75, 2.6, 4.41): bar("yp_white", v3(g(a, .1), y), v3(g(b, .1), y), .09)
        o, i = (a, b) if a < 10.2 else (b, a); bar("yp_white", v3(g(o, .1), 4.4), v3(g(i, .1), 2.65), .06); bar("yp_white", v3(g(i, .1), 2.55), v3(g(o, .1), .8), .06)
gate_e()
S0, S1 = tE(156.4), tE(205.8)
SB = [(Lin(TE, 22.7, 0, 5.259, 50.5), 21.46, 23.9, (22.52,)), (Lin(TE, 26.7, 0, 4.957, 72.5), 24.0, 29.17, (25.16, 26.92, 28.02)), (Lin(TE, 31.85, 0, 5.004, 90.5), 29.35, 34.33, (30.37, 31.89, 33.28)), (Lin(TE, 36.6, 0, 5.006, 111.5), 34.58, 38.1, (35.84, 37.0))]      # each bank, its two ends, its aisles
def gate_s():
    """the gap to the south stand: the dark wall runs on through it up to the roof, a double gate with white braces under a long pale beam at its foot (2022_10)"""
    a, b = BK.p[3], SB[0][0].at(SB[0][1], 10.35); dark(TE, [a, b], 0); n = np.array([b[1] - a[1], a[0] - b[0]]); n *= -np.sign(n @ a) / np.linalg.norm(n); g = lambda f, o=0.0: a + (b - a) * f + n * o
    bar("yp_conc_lt", v3(g(.02, .16), 4.88), v3(g(.92, .16), 4.88), .22, .26)
    for f in (.045, .88): bar("yp_conc_lt", v3(g(f, .16), 0), v3(g(f, .16), 4.75), .24)
    for p, q in ((.064, .458), (.467, .861)):
        wall("yp_navy", np.stack([g(p, .06), g(q, .06)]), .05, 4.6)
        for x in (p, q): bar("yp_white", v3(g(x, .1), .05), v3(g(x, .1), 4.6), .1)
        for y in (.75, 2.68, 4.56): bar("yp_white", v3(g(p, .1), y), v3(g(q, .1), y), .09)
        o, i = (p, q) if p < .3 else (q, p); bar("yp_white", v3(g(o, .1), 4.5), v3(g(i, .1), 2.75), .06); bar("yp_white", v3(g(i, .1), 2.62), v3(g(o, .1), .8), .06)
gate_s()
def terrace(st, t0, t1, aisles, n=15, d0=-1.65, y0=.68, rise=.29, nose=None, doors=(), ends=(1, 1), side="yp_navyrib", rails=True, lim=None, short=(), wide=.95, dk=7):
    """rows from near the ground up to the wall: two or three steps up to the first at each aisle"""
    bank(st, t0, t1, d0, y0, n, .8, rise, aisles, 0, cuts=[(t, wide, 0, dk - 1) for t in doors], ends=ends, side=side, step="yp_conc_lt", across=st is not TW, lim=lim, short=short)
    if lim: t0, t1 = lim(0)
    for a in list(aisles) + [a for a, _ in short]:
        h = .6 / float(st.bay(a, d0))
        for k in range(3): q = np.array([a - h, a + h]); y = y0 * (3 - k) / 4; A, B = st.at(q, d0 - .3 * (k + 1)), st.at(q, d0 - .3 * k); slab("yp_conc_lt", A, B, 0, y); strip("yp_nose", v3(A, y + .004), v3(st.at(q, d0 - .3 * (k + 1) + .06), y + .004))
    q = [t0] + [x for a in sorted(aisles) for x in (a - .75 / float(st.bay(a, d0)), a + .75 / float(st.bay(a, d0)))] + [t1]
    for a, b in zip(q[::2], q[1::2]):
        if rails and b - a > .1: rail("yp_white", st.P(st.line(a, b), d0 + .04, y0), 1.0, (1.0, .5), 1.8, .04)
    for t, on in ((t0, ends[0]), (t1, ends[1])):
        if on and rails: rail("yp_white", np.array([st.P(t, d0 + .05, y0), st.P(t, d0 + n * .8, y0 + (n - 1) * rise)]), 1.05, (1.0, .66, .33), 1.6)
    for a in doors:                                  # a way through at ground level, under the upper rows: a pale beam over it between white posts, and one post in the middle (2012 panorama)
        h = wide / float(st.bay(a, 4)); q = np.array([a - h, a + h]); d1 = d0 + dk * .8; y1 = y0 + dk * rise; hd = 2.2; slab("yp_conc_lt", st.at(q, d1 - .06), st.at(q, d1 + .2), hd, y1 - .02); strip("yp_navy", v3(st.at(q, d1), hd), v3(st.at(q, 16.7), hd))
        for t in q: wall("yp_navy", np.stack([st.at(t, d1), st.at(t, 16.7)]), 0, hd)
        for t in (a - h * .96, a - h * .1, a + h * .96): bar("yp_white", st.P(t, d1 - .05, 0), st.P(t, d1 - .05, hd), .16)
        rail("yp_white", st.P(q, d1 + .02, y1), 1.0, (1.0, .66, .33), 1.0)
        for t in q: rail("yp_white", np.array([st.P(t, d0 + .05, y0), st.P(t, d1, y1 - rise)]), 1.0, (1.0, .5), 1.4)
def mitre(L, te, M, k, d0, gap=.5):
    """where row k of bank L stops beside bank M: at its own end te, or half a metre short of the line where the two banks' rows meet"""
    d = d0 + k * .8 + .4; f = lambda t: float(M.tz(L.at(t, d))[1]) - d; f0, f1 = f(te), f(te + 1); tb = te - f0 / (f1 - f0); sg = np.sign(M.tc - L.tc); return te if (tb - te) * sg > gap / L.b else tb - sg * gap / L.b
def gate_rail(mat, a, b, h=1.0, w=.045, sp=.13):
    """one flat panel of upright bars between two posts"""
    a, b = np.asarray(a, float), np.asarray(b, float); bar(mat, a, a + UP * h, .055); bar(mat, b, b + UP * h, .055); bar(mat, a + UP * h, b + UP * h, w); bar(mat, a + UP * .1, b + UP * .1, .035); n = int(np.linalg.norm(b - a) / sp)
    for k in range(1, n): p = a + (b - a) * k / n; rod(mat, p + UP * .1, p + UP * h, .009, 3)
def banks(st, B, outer, n=15, d0=-1.65, y0=.68, rise=.29):
    """straight banks side by side: the front rows close up to a stepped aisle where two banks meet, behind it the wedge between them is open, with railed sides and a deck at the back (2018 drone and match photos, the 2012 panorama)"""
    lims = []
    for i, (L, ta, tb, als) in enumerate(B):
        lo = (lambda k, L=L, ta=ta, M=B[i - 1][0]: float(mitre(L, ta, M, k, d0))) if i else (lambda k, ta=ta: ta); hi = (lambda k, L=L, tb=tb, M=B[i + 1][0]: float(mitre(L, tb, M, k, d0))) if i < len(B) - 1 else (lambda k, tb=tb: tb); lims.append((lo, hi))
        terrace(L, ta, tb, als, n=n, d0=d0, y0=y0, rise=rise, ends=(i == 0, i == len(B) - 1), lim=lambda k, lo=lo, hi=hi: (lo(k), hi(k)))
    for i in range(len(B) - 1):
        L, M, f, g = B[i][0], B[i + 1][0], lims[i][1], lims[i + 1][0]; D = lambda k: d0 + k * .8; Yk = lambda k: y0 + k * rise
        wd = [float(np.linalg.norm(L.at(f(k), D(k + 1)) - M.at(g(k), D(k + 1)))) for k in range(n)]; ka = next(k for k in range(n) if wd[k] > 1.55)
        two = lambda k, d, y: v3(np.stack([L.at(f(k), d), M.at(g(k), d)]), y)
        for k in range(ka):      # the aisle in the corner, climbing half a rise at a time
            strip("yp_conc_lt", two(k, D(k), Yk(k)), two(k, D(k + 1), Yk(k))); strip("yp_conc_lt", two(k, D(k), Yk(k)), two(k, D(k), 0 if k == 0 else Yk(k - 1)))
            if k < ka - 1: m = D(k) + .42; strip("yp_conc_lt", two(k, m, Yk(k) + rise / 2), two(k, D(k + 1), Yk(k) + rise / 2)); strip("yp_conc_lt", two(k, m, Yk(k) + rise / 2), two(k, m, Yk(k)))
        for j in range(3): y = y0 * (3 - j) / 4; A, B_ = two(0, d0 - .3 * (j + 1), 0)[:, [0, 2]], two(0, d0 - .3 * j, 0)[:, [0, 2]]; slab("yp_conc_lt", A, B_, 0, y)
        e = two(ka - 1, D(ka), Yk(ka - 1)); strip("yp_black", e, e * [1, 0, 1]); gate_rail("yp_galv", e[0] - np.r_[L.D_[0], 0, L.D_[1]] * .05, e[1] - np.r_[M.D_[0], 0, M.D_[1]] * .05)
        for Lx, h in ((L, f), (M, g)):      # the wedge's two sides: dark under the rows, a steel rake along their edge, a panel of bars to every row
            top, low = [], []
            for k in range(ka, n):
                for q in (0, 1): p = Lx.at(h(k), D(k + q)); top.append(v3(p, Yk(k))); low.append(v3(p, 0))
                o = (B[i][0] is Lx) * 2 - 1; ix = -Lx.u * o * .04 * np.sign(M.tc - L.tc); gate_rail("yp_galv", v3(Lx.at(h(k), D(k) + .04) + ix, Yk(k)), v3(Lx.at(h(k), D(k + 1) - .04) + ix, Yk(k)))
            strip("yp_band", np.array(top), np.array(low)); q = h(n - 1); bar("yp_steel_dk", v3(Lx.at(h(ka), D(ka) + .1), Yk(ka) - .2), v3(Lx.at(q, D(n)), Yk(n) - .2), .12, .26)
        A = np.stack([L.at(f(n - 1), 10.3), M.at(g(n - 1), 10.3)]); wall("yp_steel_dk", A, 4.4, 4.74)      # the foot of the dark wall, a grey beam across the gap
    P = [q for (L, ta, tb, _), (lo, hi) in zip(B, lims) for q in (L.at(lo(n - 1), 10.35), L.at(hi(n - 1), 10.35))]; dark(st, P, 4.6); closed(st, P[0], outer[0]); closed(st, P[-1], outer[1])
banks(TE, SB, (S0, S1)); skin(TE, S0, S1, notch=NTE, xb=(36,))
# ---- north
YT[id(TN)] = roof(TN, 9.6, 8.8, notch={6: 15.4}, end=(.3, .25)); tents(TN, YT[id(TN)], 12.75, back=4.4); N0, N1 = float(TN.T(357.6)), float(TN.T(402.0))
banks(TN, [(Lin(TN, 2.3, 0, 5.0), N0, 4.53, (2.1, 3.46)), (Lin(TN, 7.3, 0, 4.98), 4.9, 9.95, (6.05, 7.4, 8.8)), (Lin(TN, 12.6, 0, 4.98), 10.15, 15.33, (11.4, 12.73, 14.14))], (N0, N1)); skin(TN, N0, N1, notch=(6,), xb=(0, 3, 8, 14))
# ---- north-west
YT[id(TW)] = roof(TW, 9.6, 8.8, end=(.3, .25)); tents(TW, YT[id(TW)], 12.75); W0, W1 = float(TW.T(310.9)), float(TW.T(350.6))
# twenty rows on a curve, short aisles up the lowest nine between the long ones, two ways through at ground level, and a level walk behind the last row (2012 panorama, through its solved camera)
AW, SW, DWY, NWR = (.97, 2.84, 4.85, 6.87, 9.1, 11.09), ((1.83, 8), (5.78, 8), (10.05, 8)), (4.035, 8.53), 20
terrace(TW, W0, W1, AW, n=NWR, d0=-2.45, y0=.45, doors=DWY, rails=False, short=SW, wide=2.42, dk=9)

# ================================================================ the Western Stand (2005 photos from the hill, camera solved to a pixel; 2022 outsides; 2026 lower rows)
WY = YT[id(WE)] = roof(WE, 16.75, 16.0, end=(.12, 0.0), under="yp_soffit_dk", steel="yp_steel_dk", beam="yp_rib", purl=1.6, rib=(.26, .36), fin=.85, gut=.45, bg=(.02, .36))
tents(WE, WY, 19.45, fwd=.31, back=4.2, spike=0, r=.1, top=True)
def solar(st, t0, t1, d0, d1, Y): q = np.array([t0, t1]); A, B = st.at(q, d0), st.at(q, d1); strip("yp_solar", v3(A, float(Y(0, d0)) + .1), v3(B, float(Y(0, d1)) + .1))
for i in range(20):
    for d in ([1.6, 4.1, 6.6] if i > 4 else [2.6, 5.4]) + ([11.4] if 5 < i < 14 else []) + ([17.6, 20.0] if i in (7, 8, 9, 13, 14, 15, 18) else []): solar(WE, i + .1, i + .9, d, d + 1.55, WY)
def inset(st, t, d, y0, y1, w, mat="yp_glassdk", frame="yp_white", side=1, fr=.07, mull=0):
    """a window w wide on the wall at (t, d): glass a little proud of the wall with a frame round it; side 1 faces away from the field"""
    h = w / 2 / float(st.bay(t, d)); q = np.array([t - h, t + h]); a, b = st.at(q, d + .03 * side); n = st.dir(t) * side * .04
    wall(mat, np.stack([a, b]), y0, y1)
    for y in (y0, y1): bar(frame, v3(a + n, y), v3(b + n, y), .1, fr)
    for p in [a, b] + [a + (b - a) * (j + 1) / (mull + 1) for j in range(mull)]: bar(frame, v3(p + n, y0), v3(p + n, y1), .1, fr)
def raked(st, t, prof, mat, y0=None):
    """a wall across the stand at rib t: prof = [(d, bottom, top)]"""
    strip(mat, np.array([st.P(t, d, b) for d, a, b in prof]), np.array([st.P(t, d, a) for d, a, b in prof]))
def dwall(mat, xz, y0, y1, sg=1):
    """ribs running at 45 degrees"""
    n0 = len(G.get(mat, [])); wall(mat, xz, y0, y1)
    for i in range(n0, len(G[mat])): T, U = G[mat][i]; G[mat][i] = (T, np.stack([U[..., 0] + sg * U[..., 1], U[..., 1]], 2) / 1.4142)
A_UP = [.0, 2.05, 3.8, 5.97, 7.08, 9.0, 11.24, 13.12, 14.22, 16.24, 18.18]          # each clicked in the 2018 photo, at the foot and at the top
UPD, UPY, UPR = 3.6, 7.55, .41; TOPY = UPY + 7 * UPR; CONC = 9.13          # TOPY the middle's deck, CONC the walk behind the two ends, level with the doors at the head of the outside stairs
# ---- the upper tier (2018 photo): eleven rows at the south end, nine in front of the terrace, eleven, ten under the glass, eight at the north end; and seven doorways,
# each with a landing on the sixth row's level that opens on the aisle beside it, and the rows carrying on over its head
UROW = [(-.1, 4.05, 11), (4.05, 6.05, 9), (6.05, 7.15, 11), (7.15, 14.05, 10), (14.05, 20.1, 8)]
VOM = [(.1, .95, -1), (2.97, 3.7, 1), (7.18, 7.95, -1), (12.14, 13.02, 1), (15.68, 16.14, 1), (17.42, 18.08, 1), (19.35, 19.93, -1)]
GP = [(a, b, n, 10) for a, b, n in UROW if n < 11] + [(a, b, 5, 8 if b < 14 else 7) for a, b, s_ in VOM] + [(18.44, 19.2, 7, 7)]
bank(WE, -.1, 20.1, UPD, UPY, 11, .8, UPR, A_UP, 7.55, step="yp_step", gaps=GP, ends=(0, 0))
q = WE.line(18.28, 19.35, .25); strip("yp_conc", v3(WE.at(q, 9.2), TOPY), v3(WE.at(q, 10.25), TOPY)); q = WE.line(18.44, 19.2, .25); slab("yp_conc_lt", WE.at(q, 9.2), WE.at(q, 9.32), TOPY - .41, TOPY + .47)          # the level place between the two north doorways, a low wall in front of it
LAND = UPY + 5 * UPR; VF = 9.12; VC = 11.08
def vom(ta, tb, sd):
    """a way in through the rows: the landing with its rail, three steps down to the passage, its side walls, and the beam over it with the rows on top"""
    w = np.array([ta, tb]); no = ta > 14; bk = 10.25 if no else 12.45 if ta < 4 else 11.65; wall("yp_conc", WE.at(w, 7.6), LAND - UPR, LAND); strip("yp_conc", v3(WE.at(w, 7.6), LAND), v3(WE.at(w, 8.5), LAND))
    for j in range(3):
        y = LAND - .16 * (j + 1); d = 8.5 + .3 * j; wall("yp_conc_lt", WE.at(w, d), y, y + .16); strip("yp_black", v3(WE.at(w, d - .05), y + .164), v3(WE.at(w, d), y + .164)); strip("yp_conc", v3(WE.at(w, d), y), v3(WE.at(w, d + .3 if j < 2 else bk), y))
    for x, g in ((ta, -1), (tb, 1)):
        ex = g == sd
        for k in range(6 if ex else 5, 8 if no else 9): d = UPD + .8 * k; y = UPY + k * UPR; raked(WE, x, [(d, VF if d > 8.5 else LAND, y + .1), (d + .8, VF, y + .1)], "yp_conc_lt")
        if ex: raked(WE, x, [(8.4, VF, LAND + .02), (8.5, VF, LAND + .02)], "yp_conc_lt")
        raked(WE, x, [(10.0 if no else 10.8, VF, 11.25 if no else VC), (bk, VF, 11.25 if no else VC)], "yp_conc_lt")
        x_ = x - g * .012; rail("yp_white", np.array([WE.P(x_, 8.6 if ex else 7.8, LAND + (.5 if ex else .08)), WE.P(x_, 9.9 if no else 10.4, UPY + (6.9 if no else 7.6) * UPR + .1)]), 1.0, (1.0, .5), 1.2)
    rail("yp_white", v3(WE.at(w, 7.66), LAND), 1.0, (1.0, .5), 1.25)
    if not no:
        slab("yp_conc_lt", WE.at(w, 10.35), WE.at(w, 10.53), VC, 11.46, under="yp_conc_lt"); strip("yp_conc", v3(WE.at(w, 10.53), UPY + 9 * UPR), v3(WE.at(w, 10.8), UPY + 9 * UPR)); strip("yp_under", v3(WE.at(w, 10.53), VC), v3(WE.at(w, bk), VC)); rail("yp_white", v3(WE.at(w, 10.44), 11.46), .6, (1.0, .66, .33), .9)
    if 4 < ta < 14:       # the middle's two: eight steps up to the deck behind
        for j in range(8): slab("yp_conc", WE.at(w, 11.65 + .28 * j), WE.at(w, 11.93 + .28 * j if j < 7 else 13.9), VF, VF + (TOPY - VF) / 8 * (j + 1), ends=False)
        for x in w: raked(WE, x, [(11.65, VF, TOPY), (13.9, VF, TOPY)], "yp_conc_lt"); rail("yp_white", np.array([WE.P(x, 13.1, TOPY), WE.P(x, 13.9, TOPY)]), 1.05, (1.0, .5), 1.2)
for q in VOM: vom(*q)
q = WE.line(-.1, 20.1)
slab("yp_conc", WE.at(q, 2.95), WE.at(q, UPD), 7.17, UPY, under="yp_conc"); wall("yp_blueband", WE.at(q, 2.9), 7.15, 7.8); strip("yp_blueband", v3(WE.at(q, 2.9), 7.8), v3(WE.at(q, 3.06), 7.8)); wall("yp_conc", WE.at(q, 3.06), UPY, 7.8)
P = WE.P(q, 2.98, 7.8); bars("yp_white", P + UP * .5, .06); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
for f in np.linspace(0, s[-1], int(s[-1] / 1.55) + 1): p = np.array([np.interp(f, s, P[:, j]) for j in range(3)]); bar("yp_white", p, p + UP * .5, .05)
wall("yp_glass", WE.at(q, 2.98), 7.84, 8.27)
strip("yp_conc", v3(WE.at(q, 2.95), 7.15), v3(WE.at(q, 5.0), 7.15)); wall("yp_steel_dk", WE.at(q, 5.0), 7.15, 7.4); strip("yp_under", v3(WE.at(q, 5.0), 7.4), v3(WE.at(q, 16.35), 7.4))                       # the flat concrete over the lower rows
for i in range(21): bar("yp_under", WE.P(i, 5.0, 7.2), WE.P(i, 14.4, 7.2), .4, .42)
bar_lights = []
# ---- the deck behind it
def slot(a, b, d0, d1, y, mat, cut=()):
    """a floor between ribs a and b, left open at the stairs in cut"""
    e = [a] + [x for c in cut if a < c[0] < b for x in c[:2]] + [b]
    for u, w in zip(e[::2], e[1::2]): z = WE.line(u, w); strip(mat, v3(WE.at(z, d0), y), v3(WE.at(z, d1), y))
MV = [v for v in VOM if 4 < v[0] < 14]
for a, b, d0, d, y in ((-.1, 4.05, 12.45, 16.4, CONC), (4.05, 6.05, 10.8, 20.3, 11.65), (6.05, 6.81, 12.45, 20.3, TOPY), (6.81, 7.15, 12.45, 19.25, TOPY), (7.15, 8.26, 13.0, 19.25, TOPY), (8.26, 11.82, 13.0, 20.3, TOPY), (11.82, 13.05, 13.0, 19.25, TOPY), (13.05, 13.27, 12.45, 19.25, TOPY), (13.27, 14.05, 12.45, 20.3, TOPY), (14.05, 17.0, 10.25, 20.3, CONC), (17.0, 18.0, 10.25, 16.3, CONC), (18.0, 19.0, 10.25, 20.3, CONC), (19.0, 20.1, 10.25, 16.3, CONC)):          # the floors stop at the outside walls and at the stairs
    slot(a, b, d0, 13.9, y, "yp_conc", MV); slot(a, b, d0, 13.9, y - .25, "yp_soffit_dk", MV); q_ = WE.line(a, b); strip("yp_conc", v3(WE.at(q_, 13.9), y), v3(WE.at(q_, d), y)); strip("yp_soffit_dk", v3(WE.at(q_, 13.9), y - .25), v3(WE.at(q_, d), y - .25)); wall("yp_conc", WE.at(q_, d), y - .25, y)
    if d > 17: strip("yp_under", v3(WE.at(q_, 16.3), 7.4), v3(WE.at(q_, d), 7.4))
def upto(t, d): return float(WY(t, d)) - .16
def behind(mat, a, b, d, y0, y1, doors, top):
    """the wall behind the last row, open at the doorways up to top"""
    e = [a] + [x for c in doors if a < c[0] < b for x in c[:2]] + [b]
    for u, w in zip(e[::2], e[1::2]): wall(mat, WE.at(WE.line(u, w), d), y0, y1)
    for c in doors:
        if a < c[0] < b: wall(mat, WE.at(np.array(c[:2]), d), top, y1)
for t, y in ((1, CONC), (2, CONC), (3, CONC), (4, CONC), (5, 11.65), (6.05, 11.65), (7.1, TOPY), (13.2, TOPY)): rod("yp_white", WE.P(t, 13, y), WE.P(t, 13, upto(t, 13) - .2), .12, 8)          # one a rib, a beam along their heads
for a, b in ((-.1, 4.05), (6.05, 7.15)): bars("yp_white", WE.P(WE.line(a, b), 13, 15.38), .14)
# the south end: the last row's back, the walk behind it, the dark wall
behind("yp_teal_dk", -.1, 4.05, 12.45, CONC, 12.5, VOM, VC)
# the terrace over the middle's south end, its white balustrade standing right behind the ninth row
z = WE.line(4.05, 6.05); wall("yp_conc", WE.at(z, 10.8), 10.83, 11.78); wall("yp_conc", WE.at(z, 10.92), 11.65, 11.78); strip("yp_conc", v3(WE.at(z, 10.8), 11.78), v3(WE.at(z, 10.92), 11.78))
P = WE.P(z, 10.86, 11.78); bars("yp_white", P + UP * 1.13, .1); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
for f in np.linspace(.05, s[-1] - .05, 8): p = np.array([np.interp(f, s, P[:, j]) for j in range(3)]); bar("yp_white", p, p + UP * 1.13, .1)
wall("yp_glass", WE.at(z, 10.86), 11.84, 12.84); wall("yp_navy", WE.at(z, 13), 14.35, upto(0, 13)); rail("yp_white", WE.P(z, 20.2, 11.65), 1.1, (1.0, .5), 1.6)
for t, a in ((4.05, 3.95), (6.05, 6.07)): pass
raked(WE, 4.05, [(12.4, CONC, 11.65), (13.0, CONC, 11.65)], "yp_conc"); raked(WE, 6.05, [(10.8, 10.83, 11.65), (13.0, 10.42, 11.65)], "yp_conc")
rail("yp_white", np.array([WE.P(4.05, 12.45, 11.65), WE.P(4.05, 13.0, 11.65)]), 1.1, (1.0, .5), 1.2); rail("yp_white", np.array([WE.P(6.05, 12.45, 11.65), WE.P(6.05, 13.0, 11.65)]), 1.1, (1.0, .5), 1.2)
# two open places each side of the glass, dark at the back
for a, b, d in ((6.05, 7.15, 12.45), (13.05, 14.05, 12.45)): z = WE.line(a, b); wall("yp_teal_dk", WE.at(z, d), TOPY, 12.5); wall("yp_teal_dk", WE.at(z, 16.4), TOPY, upto(0, 16.4))
z = WE.line(13.05, 14.05); strip("yp_conc", v3(WE.at(z, 11.6), 11.65), v3(WE.at(z, 12.45), 11.65)); wall("yp_conc", WE.at(z, 11.6), 11.24, 11.65)          # a walk behind the tenth row
for t, g in ((7.15, 1), (13.05, -1)): raked(WE, t, [(13.0, TOPY, upto(0, 13)), (16.4, TOPY, upto(0, 16.4))], "yp_teal_dk"); raked(WE, t, [(11.6, 11.24, 12.6), (13.0, TOPY, 12.6)], "yp_grey")
# under the glass: a pale ledge behind the tenth row, the long windows of the rooms over it
z = WE.line(7.15, 13.05); wall("yp_grey", WE.at(z, 11.62), 11.24, 12.6); strip("yp_grey", v3(WE.at(z, 11.62), 12.6), v3(WE.at(z, 13.0), 12.6)); behind("yp_navy", 7.15, 13.05, 13.0, TOPY, 12.6, MV, 12.4)
z = WE.line(7.15, 13.05, .25); wall("yp_glassdk", WE.at(z, 13), 12.6, 14.4); wall("yp_navy", WE.at(z, 13), 14.4, upto(0, 13))
for t in z: bar("yp_steel_dk", WE.P(t, 12.95, 12.6), WE.P(t, 12.95, 14.4), .08)
for y in (12.72, 14.4): bars("yp_steel_dk", WE.P(z, 12.95, y), .1)
for a, b in ((7.35, 8.05), (8.25, 8.9), (9.15, 9.35), (11.8, 12.0)): zz = np.array([a, b]); wall("yp_glasslt", WE.at(zz, 12.9), 12.78, 14.3)      # the pale panes
behind("yp_navy", 7.15, 13.05, 16.4, TOPY, 14.6, [(8.3, 8.6), (11.5, 11.8)], 12.6)          # the rooms' back wall, its doors out of line with the ways in
# the north end: a grey wall behind the eighth row with the three doorways in it, a blue band, windows
z = WE.line(14.05, 20.1); behind("yp_grey", 14.05, 20.1, 10.25, CONC, 12.32, VOM, 11.25)
strip("yp_grey", v3(WE.at(z, 10.25), 12.32), v3(WE.at(z, 10.0), 12.32)); wall("yp_navy", WE.at(z, 10.0), 12.32, 13.05); wall("yp_navy", WE.at(z, 10.0), 14.4, upto(0, 10)); wall("yp_glassdk", WE.at(z, 10.06), 13.05, 14.4)
for a, b in ((14.19, 15.83), (16.01, 16.32), (16.53, 16.94), (17.0, 17.32), (17.53, 17.94), (18.04, 19.15)): zz = WE.line(a, b); wall("yp_glasslt", WE.at(zz, 10.03), 13.1, 14.35); [bar("yp_steel_dk", WE.P(t, 10.0, 13.05), WE.P(t, 10.0, 14.4), .06) for t in (a, b)]
zz = WE.line(19.2, 20.0); wall("yp_glasslt", WE.at(zz, 9.97), 12.1, 14.4); [bar("yp_steel_dk", WE.P(t, 9.95, 12.1), WE.P(t, 9.95, 14.4), .08) for t in (19.2, 19.6, 20.0)]
z = WE.line(14.05, 20.1); strip("yp_soffit_dk", v3(WE.at(z, 10.25), 12.32), v3(WE.at(z, 16.4), 12.32))          # the ceiling over the walk behind it
strip("yp_grey", np.stack([WE.P(14.05, 10.0, upto(0, 10)), WE.P(14.05, 16.4, upto(0, 16.4))]), np.stack([WE.P(14.05, 10.0, CONC), WE.P(14.05, 16.4, CONC)]))
for t in (4.05, 6.05): strip("yp_grey", np.stack([WE.P(t, 13, 15.8), WE.P(t, 21.4, 15.5)]), np.stack([WE.P(t, 13, 0), WE.P(t, 21.4, 0)]))
strip("yp_navy", np.stack([WE.P(20.1, 10, 12.3), WE.P(20.1, 10.02, 12.3)]), np.stack([WE.P(20.1, 10, 12), WE.P(20.1, 10.02, 12)]))
# ---- the closed ends
raked(WE, 20.1, [(2.9, 7.0, 7.75), (3.6, 7.15, 7.95), (4.5, 7.5, 8.15), (10.2, 7.5, 10.5)], "yp_sage"); raked(WE, 20.1, [(10.2, 4.5, 10.95), (12.6, 4.5, 12.62), (14.7, 4.5, 12.72)], "yp_sage")
strip("yp_sage", np.stack([WE.P(20.1, 10.2, 10.95), WE.P(19.93, 10.2, 10.95)]), np.stack([WE.P(20.1, 10.2, 4.5), WE.P(19.93, 10.2, 4.5)])); strip("yp_under", np.stack([WE.P(20.1, 10.2, 4.5), WE.P(20.1, 14.7, 4.5)]), np.stack([WE.P(19.0, 10.2, 4.5), WE.P(19.0, 14.7, 4.5)]))
raked(WE, 20.112, [(13.5, 6.65, 7.92), (14.3, 6.65, 7.92)], "yp_glassdk"); raked(WE, 20.09, [(10.2, 10.95, upto(0, 10.2)), (12.6, 12.62, upto(0, 12.6)), (14.7, 12.72, upto(0, 14.7))], "yp_glassdk"); bars("yp_sage", np.array([WE.P(20.1, 10.2, 10.97), WE.P(20.1, 12.6, 12.64), WE.P(20.1, 14.7, 12.74)]), .14)
for d in (10.25, 12.65): bar("yp_steel_dk", WE.P(20.1, d, 11.0 if d < 11 else 12.6), WE.P(20.1, d, upto(0, d)), .1)
NE_ = 20.02          # the north end behind the seats (2022_09, camera solved again with the columns where they stand)
raked(WE, NE_, [(15.55, 0, 12.7), (19.7, 0, 12.7)], "yp_maroon"); raked(WE, NE_, [(15.8, 12.7, upto(0, 15.8)), (16.75, 12.7, upto(0, 16.75))], "yp_maroon"); raked(WE, NE_, [(16.75, 12.3, upto(0, 16.75)), (21.9, 12.3, upto(0, 21.9))], "yp_panel"); bar("yp_white", WE.P(NE_ + .01, 18.8, 12.4), WE.P(NE_ + .01, 18.8, upto(0, 18.8)), .14)
raked(WE, NE_, [(14.7, 0, 12.7), (15.55, 0, 12.7)], "yp_sage"); raked(WE, NE_, [(14.7, 12.7, upto(0, 14.7)), (15.8, 12.7, upto(0, 15.8))], "yp_glassdk"); wall("yp_sage", WE.at(np.array([NE_, 20.1]), 14.7), 0, 12.7)
raked(WE, NE_, [(19.7, 5.78, 8.65), (21.7, 5.78, 8.65)], "yp_glassdk"); raked(WE, NE_, [(19.7, 9.2, 12.3), (21.7, 9.2, 12.3)], "yp_glassdk"); [bar("yp_steel_dk", WE.P(NE_ + .01, d, a), WE.P(NE_ + .01, d, b), .1) for d in (19.75, 20.7, 21.6) for a, b in ((5.78, 8.65), (9.2, 12.3))]; [bar("yp_steel_dk", WE.P(NE_ + .01, 19.7, y), WE.P(NE_ + .01, 21.7, y), .08) for y in (7.2, 10.7)]
for a, b in ((5.2, 5.78), (8.65, 9.2), (12.25, 12.92)): slab("yp_sage", WE.at(np.array([NE_ - .03, NE_ + .02]), 19.7), WE.at(np.array([NE_ - .03, NE_ + .02]), 21.9), a, b)
raked(WE, 20.1, [(1.0, 0, 4.0), (2.0, 0, 4.1), (6.8, 0, 5.7), (10.2, 0, 5.75)], "yp_sage"); strip("yp_sage", np.stack([WE.P(20.1, 10.2, 5.75), WE.P(19.93, 10.2, 5.75)]), np.stack([WE.P(20.1, 10.2, 0), WE.P(19.93, 10.2, 0)])); raked(WE, 19.93, [(10.2, 0, 4.5), (14.7, 0, 4.5)], "yp_navy")
raked(WE, -.1, [(2.9, 7.0, 8.3), (3.6, 7.0, 8.5), (10.0, 7.0, 12.0), (11.9, 7.0, 12.2)], "yp_grey"); raked(WE, -.1, [(11.9, 0, upto(0, 12)), (15.6, 0, upto(0, 15.6))], "yp_grey"); raked(WE, -.1, [(15.6, 5.5, upto(0, 15.6)), (18.4, 5.5, upto(0, 18.4))], "yp_silver"); raked(WE, -.1, [(15.6, 0, 5.5), (18.4, 0, 5.5)], "yp_maroon")
bar("yp_white", WE.P(-.1, 11.95, 7.2), WE.P(-.1, 11.95, upto(0, 12)), .28); rail("yp_white", np.array([WE.P(-.1, 2.95, 7.85), WE.P(-.1, 3.6, 8.1), WE.P(-.1, 10.0, 11.6), WE.P(-.1, 11.9, 11.75)]), .95, (1.0, .6), 1.5)
rail("yp_white", np.array([WE.P(20.1, 2.95, 7.75), WE.P(20.1, 3.6, 7.95), WE.P(20.1, 10.2, 10.5)]), .66, (1.0, .06), 1.5); rail("yp_white", np.array([WE.P(20.1, 10.2, 10.97), WE.P(20.1, 12.6, 12.64)]), .35, (1.0,), 1.5)
# ---- the level under it: the rows kept from the old lower tier, the open walk behind them, the dark glass at the back
AL = [2.05, 3.82, 6.1, 7.15, 9.0, 11.25, 13.04, 14.08, 16.3, 18.26]          # 2018 photo
OLD0 = 3.35
bank(WE, -.1, 20.1, 2.0, OLD0, 6, .8, .28, [.0] + AL, 2.5, face_mat="yp_conc", ends=(0, 0))
q = WE.line(-.1, 20.1); strip("yp_conc", v3(WE.at(q, 6.8), 4.75), v3(WE.at(q, 14.6), 4.75)); strip("yp_conc", v3(WE.at(q, 6.8), 4.5), v3(WE.at(q, 14.6), 4.5))
z = WE.line(4.05, 6.05); strip("yp_conc", v3(WE.at(z, 14.6), 4.75), v3(WE.at(z, 20.3), 4.75)); rail("yp_white", WE.P(z, 20.2, 4.75), 1.1, (1.0, .5), 1.6)
for a, b in ((-.1, 4.05), (6.05, 20.1)):
    z = WE.line(a, b); wall("yp_navy", WE.at(z, 14.5), 4.75, 7.15)
    for i in range(int(math.ceil(a)), int(b)):
        if a <= i and i + 1 <= b + .1: zz = np.array([i + .1, i + .9]); wall("yp_glassdk", WE.at(zz, 14.45), 5.6 if i > 13 else 4.9, 7.05); [bar("yp_steel_dk", WE.P(t, 14.42, 5.6 if i > 13 else 4.8), WE.P(t, 14.42, 7.05), .07) for t in np.linspace(i + .1, i + .9, 5)]
for i in range(21):
    for d in (7.6, 11.5): rod("yp_conc", WE.P(i, d, 4.75), WE.P(i, d, 7.05), .24, 8)
z = WE.line(4.05, 6.05); P = WE.P(z, 6.95, 4.75); bars("yp_white", P + UP * 1.13, .08); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; wall("yp_glass", WE.at(z, 6.95), 4.82, 5.84)      # a white balustrade behind the last of them where the walk is open at the back (2018, 2026)
for f in np.linspace(.05, s[-1] - .05, 8): p = np.array([np.interp(f, s, P[:, j]) for j in range(3)]); bar("yp_white", p, p + UP * 1.13, .08)
# the pale wall in front of the kept rows, its blue rail, steps up through it at each aisle
WD = 1.3; CY = 2.9; WT = 4.25
g, half = grid(WE, -.1, 20.1, WD, [(t, .62) for t in AL]); m = (g[:-1] + g[1:]) / 2; op = np.zeros(len(m), bool)
for t, h in half: op |= np.abs(m - t) < h
ga = WE.at(g, WD); gb = WE.at(g, WD + .2); strip("yp_wall", v3(ga, WT), v3(ga, CY), ~op); strip("yp_wall", v3(gb, WT), v3(gb, CY), ~op); strip("yp_wall", v3(ga, WT), v3(gb, WT), ~op); strip("yp_conc", v3(gb, OLD0), v3(WE.at(g, 2.0), OLD0))
for i in np.flatnonzero(~op):
    a, b = v3((ga[i] + gb[i]) / 2, WT), v3((ga[i + 1] + gb[i + 1]) / 2, WT); bar("yp_bluerail", a + UP * .16, b + UP * .16, .07)
    for f in (.15, .85): bar("yp_bluerail", a + (b - a) * f, a + (b - a) * f + UP * .16, .06)
for t, h in half:
    w = np.array([t - h, t + h])
    for k_ in range(3): slab("yp_conc", WE.at(w, WD + .02 + .22 * k_), WE.at(w, 2.0), CY + (OLD0 - CY) / 3 * k_, CY + (OLD0 - CY) / 3 * (k_ + 1), ends=False)
    for x in w: strip("yp_wall", np.stack([WE.P(x, WD, WT), WE.P(x, WD + .2, WT)]), np.stack([WE.P(x, WD, CY), WE.P(x, WD + .2, CY)]))
raked(WE, 20.1, [(WD, 0, WT), (2.0, 0, WT)], "yp_sage"); rail("yp_white", np.array([WE.P(20.1, 2.0, 3.55), WE.P(20.1, 6.8, 5.35), WE.P(20.1, 9.9, 5.4)]), .95, (1.0, .6), 1.5)
rail("yp_white", np.array([WE.P(20.05, 6.8, 4.75), WE.P(20.05, 14.4, 4.75)]), 1.05, (1.0, .5), 1.6)

# ---- 2026: eight new rows down to the fence, the walk behind them at 2.5 m, and the players' race through
_B = np.linspace(196, 300, 2081); _F = np.array([pol(b, fence_r(b)) for b in _B]); _T = np.gradient(_F, axis=0); _T /= np.linalg.norm(_T, axis=1, keepdims=True); _N = np.stack([_T[:, 1], -_T[:, 0]], 1); _N *= np.sign((_N * _F).sum(1))[:, None]
class Ring:
    """places by bearing and metres outside the fence line"""
    def at(s, b, o):
        b, o = np.broadcast_arrays(np.asarray(b, float), np.asarray(o, float)); p = np.stack([np.interp(b, _B, _F[:, j]) for j in (0, 1)], -1); n = np.stack([np.interp(b, _B, _N[:, j]) for j in (0, 1)], -1); return p + n * o[..., None]
    def bay(s, b, o): return np.linalg.norm(s.at(np.asarray(b, float) + .05, o) - s.at(np.asarray(b, float) - .05, o), axis=-1) / .1
    def P(s, b, o, y): return v3(s.at(b, o), y)
    line = lambda s, a, b, step=1.5: line(s, a, b, step)
RG = Ring(); IN0, IN1 = 208.6, 279.4; CY = 2.9
RN = lambda o: 241.2 + .378 * (np.asarray(o, float) - 1.2); RS = lambda o: 237.4 + .704 * (np.asarray(o, float) - 1.9)      # the race's two walls, running out aslant to the fence (2026 photo)
AI = [212.6, 218.2, 223.6, 229.0, 234.3, 248.7, 254.4, 259.8, 265.6, 272.2]; PL0, PL1 = 237.3, 259.8
def lower(a, b, ais, ends, lim):
    gg = grid; globals()["grid"] = lambda st, t0, t1, d, br_, step=1.5: gg(st, t0, t1, d, br_, 1.5)
    bank(RG, a, b, 2.6, .5, 8, .8, .28, ais, 0, ends=ends, side="yp_wall", step="yp_conc_lt", tread="yp_conc_lt", face_mat="yp_conc_lt", dens=6, lim=lim); globals()["grid"] = gg
lower(IN0, float(RS(2.6)), [x for x in AI if x < 238], (1, 0), lambda k: (IN0, float(RS(2.6 + .8 * k + .4)) - .1)); lower(float(RN(2.6)), IN1, [x for x in AI if x > 244], (0, 1), lambda k: (float(RN(2.6 + .8 * k + .4)) + .1, IN1))
# the walk behind them, right across over the race, out to the pale wall
z = RG.line(IN0, IN1, 1.0); A = RG.at(z, 9.0); B = []
for p, n_ in zip(RG.at(z, 0), RG.at(z, 1) - RG.at(z, 0)):      # out along the fence's normal to the stand's wall line
    tt = np.linspace(-.9, 20.6, 400); c = WE.at(tt, WD) - p; s = c[:, 0] * n_[1] - c[:, 1] * n_[0]; i = np.flatnonzero(np.diff(np.sign(s)) != 0); B.append(p + n_ * float(((WE.at(tt[i[0]], WD) - p) @ n_) if len(i) else 12.0))
B = np.array(B); slab("yp_conc_lt", A, B, CY - .44, CY, under="yp_conc")
# the balustrade of upright plates either side of the race, open at each aisle
ais = [x for x in AI if PL0 < x < PL1]; s = np.linspace(PL0, PL1, int((PL1 - PL0) * float(RG.bay(248.0, 9.2)) / .14))
for bb in s:
    if min(abs(bb - x) * float(RG.bay(x, 9.2)) for x in ais) < .66: continue
    p, r_ = RG.at(bb, 9.12), RG.at(bb, 9.24); h_ = .0045 / float(RG.bay(bb, 9.1)); wall('yp_white', RG.at(np.array([bb - h_, bb + h_]), 9.115), CY, CY + 1.44); strip("yp_plate", np.stack([v3(p, CY + 1.44), v3(r_, CY + 1.44)]), np.stack([v3(p, CY), v3(r_, CY)]))
e = [PL0] + [x for t in ais for x in (t - .66 / float(RG.bay(t, 9.2)), t + .66 / float(RG.bay(t, 9.2)))] + [PL1]
for u, w in zip(e[::2], e[1::2]): zz = RG.line(u, w, 1.5); slab("yp_plate", RG.at(zz, 9.1), RG.at(zz, 9.26), CY + 1.44, CY + 1.46); slab("yp_plate", RG.at(zz, 9.14), RG.at(zz, 9.22), CY + .06, CY + .1)
for x in AI: w = np.array([x - .6 / float(RG.bay(x, 9.2)), x + .6 / float(RG.bay(x, 9.2))]); slab("yp_conc_lt", RG.at(w, 8.72), RG.at(w, 9.0), 2.46, 2.46 + (CY - 2.46) / 2, ends=True)      # the step up to the walk
# the race itself: two pale walls falling from the walk to the fence, white rails along the tops, a dark way in under the walk
for f_, sg, o0 in ((RS, -1, 1.9), (RN, 1, 1.2)):
    pr = np.array([(o0, .95), (9.0, 3.22)]); A = np.array([RG.P(float(f_(o)), o, y) for o, y in pr]); B_ = A.copy(); B_[:, 1] = 0; n = RG.at(float(f_(5)) + .2 * sg, 5) - RG.at(float(f_(5)), 5); n = np.r_[n[0], 0, n[1]]; n = n / np.linalg.norm(n) * .2
    strip("yp_wall", A, B_); strip("yp_wall", A + n, B_ + n); strip("yp_wall", A, A + n); put("yp_wall", quad(A[0], A[0] + n, B_[0] + n, B_[0])); put("yp_wall", quad(A[1], A[1] + n, B_[1] + n, B_[1])); rail("yp_white", A + n / 2, .3, (1.0, .5), 1.9, .038)
    wall("yp_navy", np.stack([RG.at(float(f_(9.0)), 9.0), RG.at(float(f_(12.4)), 12.4)]), 0, CY - .4)
wall("yp_navy", np.stack([RG.at(float(RS(12.4)), 12.4), RG.at(float(RN(12.4)), 12.4)]), 0, CY - .4)
for b in (IN1,): strip("yp_sage", np.array([RG.P(b, 9.0, CY), RG.P(b, 11.9, CY)]), np.array([RG.P(b, 9.0, 0), RG.P(b, 11.9, 0)])); rail("yp_white", np.array([RG.P(b, 2.7, .55), RG.P(b, 8.4, 2.5), RG.P(b, 9.2, CY), RG.P(b, 11.8, CY)]), 1.05, (1.0, .5), 1.5)

# the board under the roof: "Western Stand"
m = 10.28; hw = 2.9 / float(WE.bay(m, 6.5)); a, b = WE.at(m - hw, 6.5), WE.at(m + hw, 6.5); wall("yp_navy", np.stack([a, b]), 14.0, 14.95); SG_WS = (a, b)

# ================================================================ the Western Stand's outside (2022_06, 2022_08 and 2022_09, cameras solved from its own columns)
def L_(t): return float(np.interp(t, np.arange(WE.n), WE.L))
def under(t, d): return float(WY(t, d)) - .5
def flight(st, tm, x0, x1, d0, y0, d1, y1, n=None, mat="yp_conc_lt", rl="yp_white"):
    """steps across the stand between x0 and x1 metres either side of rib place tm, from depth d0 at y0 to d1 at y1"""
    n = n or max(2, int(round(abs(y1 - y0) / .175))); f = lambda x, d: tm + x / float(st.bay(tm, d)); dd = (d1 - d0) / n; r = (y1 - y0) / n
    for k_ in range(n):
        p, q_ = d0 + dd * k_, d0 + dd * (k_ + 1); y = y0 + r * (k_ + 1); A = np.stack([st.at(f(x0, p), p), st.at(f(x1, p), p)]); B = np.stack([st.at(f(x0, q_), q_), st.at(f(x1, q_), q_)]); strip(mat, v3(A, y), v3(B, y)); wall(mat, A, y - r, y)
    e = lambda x, d, y: st.P(f(x, d), d, y)
    for x in (x0, x1): strip(mat, np.array([e(x, d0, y0 + .02), e(x, d1, y1 + .02)]), np.array([e(x, d0, y0 - .28), e(x, d1, y1 - .28)])); rail(rl, np.array([e(x, d0, y0 + r), e(x, d1, y1)]), .98, (1.0, .5), 1.2)
    strip(mat, np.array([e(x0, d0, y0 - .28), e(x1, d0, y0 - .28)]), np.array([e(x0, d1, y1 - .28), e(x1, d1, y1 - .28)]))
def pad(st, tm, x0, x1, d0, d1, y, th=.25, mat="yp_conc_lt"):
    f = lambda x, d: tm + x / float(st.bay(tm, d)); slab(mat, np.stack([st.at(f(x0, d0), d0), st.at(f(x1, d0), d0)]), np.stack([st.at(f(x0, d1), d1), st.at(f(x1, d1), d1)]), y - th, y)
def stairbay(tm, o=0.0, sd=None):
    """ground, balcony at 4.1, first floor at 4.75, balcony at 7.58, the deck at 10.42; every flight at 30 degrees, three rails on the wide ones (2022_02 and 2022_06); o = metres further out"""
    f = lambda x, d: tm + x / float(WE.bay(tm, d + o)); H = 2.78; W = 1.38; fl_ = lambda x0, x1, d0, y0, d1, y1, n=None: flight(WE, tm, x0, x1, d0 + o, y0, d1 + o, y1, n); pd = lambda x0, x1, d0, d1, y, th=.25: pad(WE, tm, x0, x1, d0 + o, d1 + o, y, th); q = lambda x, d, y: WE.P(f(x, d), d + o, y); mid = lambda d0, y0, d1, y1: rail("yp_white", np.array([q(0, d0, y0), q(0, d1, y1)]), .98, (1.0, .5), 1.2)
    fl_(-W, W, 20.9, 0, 17.4, 2.05); mid(20.9, .17, 17.4, 2.05); pd(-H, H, 15.9, 17.4, 2.05)
    for g in (-1, 1): fl_(*(sorted((g * 1.48, g * H))), 17.4, 2.05, 20.88, 4.1)
    pd(-H, H, 20.88, 22.65, 4.1); fl_(-W, W, 20.88, 4.1, 19.8, 4.75, 4); mid(20.8, 4.25, 19.8, 4.75); pd(-1.48, 1.48, 15.9, 19.8, 4.75, .2); pd(-H, H, 14.5 - o, 15.9, 4.75, .2)
    for g in (-1, 1): fl_(*(sorted((g * 1.48, g * H))), 15.9, 4.75, 20.88, 7.58)
    pd(-H, H, 20.88, 22.65, 7.58); fl_(-W, W, 20.88, 7.58, 18.6, 9.13, 9); mid(20.8, 7.75, 18.6, 9.13); pd(-H, H, 16.3 - o, 18.6, 9.13)      # to the roller door, and level from there through to the way in to the seats
    pd(-H, H, 14.6 - o, 15.9, 7.55, .15); wall("yp_shutter", WE.at(np.array([f(-H, 17.9), f(H - .4, 17.9)]), 17.9 + o), 9.13, 11.4); wall("yp_conc", WE.at(np.array([f(-H, 17.9), f(H, 17.9)]), 17.92 + o), 11.4, 11.85); boxy("yp_conc", WE.at(f(H - .2, 17.95), 17.95 + o), (.2, 0), (0, .2), 9.13, 11.6)
    wall("yp_shutter", WE.at(np.array([f(-H, 14.62), f(H, 14.62)]), 14.62), 4.75, 7.4)
    for g in (-1, 1): rail("yp_white", np.array([q(g * W, 18.55, 9.13), q(g * H, 18.55, 9.13)]), 1.05, (1.0, .12), 1.2); [bar("yp_white", q(g * x, 18.55, 9.2), q(g * x, 18.55, 10.15), .025) for x in np.arange(1.5, H, .18)]
    for y in (4.1, 7.58):
        rail("yp_white", np.array([q(-H, 20.88, y), q(-H, 22.6, y), q(H, 22.6, y), q(H, 20.88, y)]), 1.05, (1.0, .12), 1.3); bar("yp_white", q(-H - .1, 21.6, y - .42), q(H + .1, 21.6, y - .42), .1, .3)
        for x in np.linspace(-H, H, 29): bar("yp_white", q(x, 22.6, y + .1), q(x, 22.6, y + 1.05), .025)
    for x in (-H - .02, H + .02):
        if sd and x > 0 and tm > 19: continue
        a, b = (sd, sd) if sd else (15.7, 18.4); raked(WE, f(x, 17), [(14.5, 0, 9.0), (a, 0, 9.0)], "yp_sage"); raked(WE, f(x, 17), [(14.5, 9.0, under(tm, 14.5) + .3), (b, 9.0, 12.4 if sd else under(tm, 18.4) + .3)], "yp_sage")
    wall("yp_sage", WE.at(np.array([f(-H, 15.85), f(H, 15.85)]), 15.85 + o), 0, 4.55)
    for g in (-1, 1): wall("yp_sage", WE.at(np.array(sorted((f(g * W, 18.5), f(g * H, 18.5)))), 18.5 + o), 0, 2.45)
    inset(WE, f(-2.2, 18.5), 18.5 + o, 0, 2.05, .85, "yp_shutter", "yp_sage")
def openw(mat, z, d, y0, y1, gaps):
    """a wall along the stand with doorways (t0, t1, top)"""
    g = np.array(sorted(set(np.round(np.r_[z, [x for a in gaps for x in a[:2]]], 4)))); g = g[(g >= z[0]) & (g <= z[-1])]; m = (g[:-1] + g[1:]) / 2; o = np.zeros(len(m), bool)
    for a, b, h in gaps: o |= (m > a) & (m < b)
    wall(mat, WE.at(g, d), y0, y1, ~o)
    for a, b, h in gaps:
        if h < y1: wall(mat, WE.at(np.array([a, b]), d), h, y1)
SB_S, SB_N = (.5, 3.5), (17.5, 19.5)
for t in SB_S: stairbay(t)
for t in SB_N: stairbay(t, -.2, 21.85)
# columns: white to the roof at the south end, thin pipes elsewhere, a round sage one at the north corner
for t in range(0, 7):          # 2022_02 and 2022_06 together: 1.95 m in from the gutter, arms in under the roof both ways
    d = L_(t) - 1.95; rod("yp_white", WE.P(t, d, .3), WE.P(t, d, under(t, d)), .17, 10); boxy("yp_conc", WE.at(t, d), (.28, 0), (0, .28), 0, .32); bar("yp_white", WE.P(t, d + 1.75, under(t, d + 1.75) + .12), WE.P(t, d - 2.9, under(t, d - 2.9) + .12), .12, .2)
    if t in (0, 2, 4, 6): bars("yp_white", np.array([WE.P(t + .03, d + 1.9, 15.95), WE.P(t + .03, d + .32, 15.35), WE.P(t + .03, d + .32, .1)]), .13)
for t in (15, 17, 19): bars("yp_white", np.array([WE.P(t, L_(t) - .1, 15.75), WE.P(t, 22.1, 15.1), WE.P(t, 22.1, 0)]), .14)
for t, y in ((20, 12.95), (18, 5.2), (19, 5.2), (17, 5.2)): rod("yp_sage", WE.P(t, 21.75, 0), WE.P(t, 21.75, y), .24, 10)
# ---- south part: cladding between the maroon fins
DU, DL_ = 18.6, 16.5
for i in range(4):
    z = np.array([i + .03, i + .97])
    if i in (0, 3): dwall("yp_silver", WE.at(z, DU), 11.8, upto(0, DU), 1); slab("yp_conc", WE.at(z, DU - .1), WE.at(z, DU + .05), 11.55, 11.8)
    else:
        dwall("yp_silver", WE.at(z, DU), 9.0, upto(0, DU), (-1) ** i); slab("yp_conc", WE.at(z, DL_ - .1), WE.at(z, DU + .05), 8.75, 9.0); dwall("yp_silver", WE.at(z, DL_), 5.58, 8.8, (-1) ** i); slab("yp_conc", WE.at(z, 12.6), WE.at(z, DL_ + .1), 5.33, 5.58)
        for x in (.26, .75): inset(WE, i + x, DU, 10.05, 11.25, 1.1); inset(WE, i + x, DL_, 6.68, 7.83, 1.05)
        wall("yp_sagedk", WE.at(z, 12.6), 0, 5.33)
        if i == 2: inset(WE, i + .72, 12.6, 0, 2.5, 1.9, "yp_black", "yp_steel_dk")
for t in (0, 1, 2, 3, 4):
    w = .135 / float(WE.bay(t if t < 4 else 3.9, 17))
    for a, b, c, e in ((15.65 if t in (2,) else 14.6, 18.67, 0, 9.0), (18.3, 18.67, 9.0, under(t, 18.6) + .3)): slab("yp_maroon", WE.at(np.array([t - w, t + w]), a), WE.at(np.array([t - w, t + w]), b), c, e)
openw("yp_teal_dk", WE.line(-.1, 4.05), 16.42, CONC, upto(0, 16.4), [(t - .2, t + .2, 11.4) for t in SB_S])
rail("yp_white", WE.P(WE.line(4.1, 6.0), 20.3, 0), 1.6, (1.0, .5, .1), 2.0)
# ---- the middle (2022_08, its camera solved from the gate's poles and the stand's gutter): one tall silver wall right under the gutter, glass over it, blue at the foot between the two pipes, sage set back outside them, a stair tower either side
MW = [(6.05, 6.81), (8.26, 11.82), (13.27, 14.05)]; MR = [(6.81, 8.26), (11.82, 13.27)]; PL_, PR_ = 9.04, 11.05; LL = lambda t: np.interp(t, np.arange(WE.n), WE.L); ml = lambda a, b: np.unique(np.r_[WE.line(a, b, .25), [x for x in (PL_, PR_) if a < x < b]])
mw = lambda mat, z, o, y0, y1, on=None: wall(mat, WE.at(z, LL(z) + o), y0, y1, on); mp = lambda t, o, y: WE.P(t, L_(t) + o, y); mret = lambda mat, t, o0, o1, y0, y1: strip(mat, np.array([mp(t, o0, y1), mp(t, o1, y1)]), np.array([mp(t, o0, y0), mp(t, o1, y0)]))
WO = -.45; z = ml(6.05, 14.05); m = (z[:-1] + z[1:]) / 2; bnd = (m > PL_) & (m < PR_); mw("yp_glassmid", z, WO - .04, 14.95, 15.95, ~bnd); mw("yp_bandrib", z, WO + .02, 14.95, 15.95, bnd); [bar("yp_steel_dk", mp(t, WO + .02, 14.95), mp(t, WO + .02, 15.8), .06) for t in np.arange(6.1, 14, .25) if not PL_ < t < PR_]
bars("yp_steel_dk", np.array([mp(t, WO + .02, 14.95) for t in z]), .08)
for a, b in MW:
    z = ml(a, b); m = (z[:-1] + z[1:]) / 2; blue = (m > PL_) & (m < PR_); mw("yp_silver", z, WO, 5.95, 14.95); slab("yp_conc", WE.at(z, LL(z) - 1.85), WE.at(z, LL(z) + WO), 5.7, 5.95); mw("yp_sagedk", z, -1.85, 0, 5.7, ~blue); mw("yp_bluewall", z, WO, 0, 5.95, blue)
    for t in (a, b): mret("yp_silver", t, -1.85, WO, 5.95, 14.95)
for t in (PL_, PR_): mret("yp_bluewall", t, -1.85, WO, 0, 5.7); bars("yp_steel", np.array([mp(t, -.02, 15.9), mp(t, -.16, 15.3), mp(t, WO + .16, 14.8), mp(t, WO + .16, 0)]), .2)
CT = 10.01; SG_BACK = CT; hb = lambda w, o=WO: w / 2 / float(WE.bay(CT, L_(CT) + o))
for y0, y1 in ((12.93, 14.95), (5.98, 8.0)): inset(WE, CT, L_(CT) + WO, y0, y1, 4.2, mat="yp_glassmid" if y0 > 9 else "yp_glasslow", frame="yp_frame", mull=1, fr=.1); [bar("yp_frame", mp(CT - hb(4.2), WO + .07, y), mp(CT + hb(4.2), WO + .07, y), .06) for y in (y0 + (y1 - y0) / 3, y0 + (y1 - y0) * 2 / 3)]
for t in (11.31, 11.53): inset(WE, t, L_(t) + WO, 9.3, 11.7, .95, "yp_louvre_dk", "yp_silver", fr=.045); bar("yp_silver", mp(t - .07, WO + .06, 10.5), mp(t + .07, WO + .06, 10.5), .045)
inset(WE, 8.8, L_(8.8) + WO, 12.18, 12.67, .32, "yp_louvre_dk", "yp_white")
# its door: a blue surround standing out from the wall, glass inside; a planter either side
h = hb(4.0); inset(WE, CT, L_(CT) + WO + .02, .02, 3.35, 4.0, frame="yp_navy", mull=3); wall("yp_white", WE.at(np.array([CT - h, CT + h]), L_(CT) + WO + .08), 2.22, 2.92)
for y in (2.2, 2.95): bar("yp_navy", mp(CT - h, WO + .1, y), mp(CT + h, WO + .1, y), .08)
for g_ in (-1, 1):
    q = np.array(sorted((CT + g_ * hb(4.0), CT + g_ * hb(4.55)))); slab("yp_bluewall", WE.at(q, LL(q) + WO), WE.at(q, LL(q) + WO + .95), 0, 3.4); q = np.array(sorted((CT + g_ * hb(4.7), CT + g_ * hb(11.6)))); slab("yp_conc", WE.at(q, LL(q) + WO), WE.at(q, LL(q) + WO + .85), 0, .5)
q = np.array([CT - hb(4.55), CT + hb(4.55)]); slab("yp_bluewall", WE.at(q, LL(q) + WO), WE.at(q, LL(q) + WO + .95), 3.4, 3.62)
def tower(tm, ac=False):
    """two maroon walls and a flat roof; between them a wide flight up to 2.75, on to the first floor and to the floor at 9.13; outside them the flights that come out to the two decks (2022_08 and the 2025 aerial)"""
    H, W, D0 = 4.62, 2.14, L_(tm); f = lambda x, d: tm + x / float(WE.bay(tm, d)); at_ = lambda x, o: WE.at(f(x, D0 + o), D0 + o); q = lambda x, o, y: v3(at_(x, o), y); W1 = W + .14
    fl_ = lambda x0, x1, o0, y0, o1, y1, n=None: flight(WE, tm, x0, x1, D0 + o0, y0, D0 + o1, y1, n, "yp_conc", "yp_steel"); pd = lambda x0, x1, o0, o1, y, th=.25: pad(WE, tm, x0, x1, D0 + o0, D0 + o1, y, th, "yp_conc"); inn = 19.35 - D0
    fl_(-W + .14, W - .14, 4.3, 0, 0, 2.75); pd(-H, H, -1.4, 0, 2.75); rail("yp_steel", np.array([q(0, 4.3, .17), q(0, 0, 2.75)]), .98, (1.0,), 1.4)
    fl_(-W + .14, W - .14, 2.0, 4.1, .9, 4.75, 4); pd(-W + .14, W - .14, inn, .9, 4.75, .2); fl_(-W + .14, W - .14, 1.9, 7.58, WO, 9.13, 9)
    for g_ in (-1, 1):
        fl_(*sorted((g_ * W1, g_ * H)), 0, 2.75, 2.0, 4.1); pd(*sorted((g_ * (W - .14), g_ * H)), inn, -3.0, 4.75, .2); fl_(*sorted((g_ * W1, g_ * H)), -3.0, 4.75, 2.0, 7.58)
        slab("yp_maroon", np.stack([at_(g_ * (W - .13), -.6), at_(g_ * W1, -.6)]), np.stack([at_(g_ * (W - .13), 1.88), at_(g_ * W1, 1.88)]), 0, 11.4)
        P_ = np.array([q(g_ * W1, WO - .05, 9.13), q(g_ * H, WO - .05, 9.13)]); rail("yp_steel", P_, 1.05, (1.0, .1), 1.3); [bar("yp_steel", q(g_ * x, WO - .05, 9.2), q(g_ * x, WO - .05, 10.15), .022) for x in np.arange(W1 + .12, H, .13)]
        P_ = np.array([q(g_ * (W - .14), -3.0, 4.75), q(g_ * (W - .14), .8, 4.75)]); rail("yp_steel", P_, 1.05, (1.0, .5), 1.4)
        mret("yp_silver", f(g_ * H, 0) if False else (MR[0] if tm < 10 else MR[1])[0 if g_ < 0 else 1], 19.35 - L_(tm), WO, 9.13, 11.72)
    for y in (4.1, 7.58):
        pd(-H, H, 2.0, 4.1, y); P_ = np.array([q(-H + .05, 2.0, y), q(-H + .05, 4.02, y), q(H - .05, 4.02, y), q(H - .05, 2.0, y)]); rail("yp_steel", P_, 1.05, (1.0, .1), 1.3)
        for x in np.arange(-H + .1, H, .13): bar("yp_steel", q(x, 4.02, y + .1), q(x, 4.02, y + 1.05), .022)
        for g_ in (-1, 1): [bar("yp_steel", q(g_ * (H - .05), o, y + .1), q(g_ * (H - .05), o, y + 1.05), .022) for o in np.arange(2.1, 4.0, .13)]
    pd(-W1, W1, WO, 1.9, 11.7, .3)
    for x0, x1 in ((1.15, 2.05), (-.65, .35)) if ac else (): boxy("yp_white", at_((x0 + x1) / 2, .3), (at_(x1, .3) - at_(x0, .3)) / 2, (at_(0, .47) - at_(0, .13)) / 2, 11.75, 12.55); x = (x0 + x1) / 2 - .12; wall("yp_steel_dk", np.stack([at_(x - .28, .49), at_(x + .28, .49)]), 11.86, 12.44)
    a, b = MR[0] if tm < 10 else MR[1]; z = ml(a, b); wall("yp_sage", WE.at(z, 19.35), 4.75, 8.88); wall("yp_brick", WE.at(z, 19.35), 9.13, 11.75); mw("yp_sagedk", z, -1.85, 0, 4.55); mw("yp_silver", z, WO, 11.72, 14.95); slab("yp_conc", WE.at(z, 19.3), WE.at(z, LL(z) + WO), 11.6, 11.75); slab("yp_conc", WE.at(z, 19.3), WE.at(z, LL(z) + WO), 8.88, 9.13)
    for t in (a, b): mret("yp_sage", t, 19.35 - L_(t), WO, 0, 9.13)
    for x in (-3.3, 3.3):
        for y in (4.76, 9.14): inset(WE, f(x, 19.4), 19.35, y, y + 2.1, 1.5, "yp_black", "yp_steel_dk")
tower(7.535, True); tower(12.545)
# ---- the north part: a white top storey on sage walls, small windows, two stair bays
NW_ = 21.9
for i in range(14, 20):
    z = np.array([i, i + 1.0]); wall("yp_silver", WE.at(z, NW_), 12.92, upto(0, NW_)); slab("yp_sage", WE.at(z, NW_ - 4.1 if i + .5 in SB_N else NW_ - .3), WE.at(z, NW_ + .04), 12.25, 12.92)
    for x in (.25, .72): inset(WE, i + x, NW_, 14.0, 15.13, 1.05, frame="yp_steel_dk")
    if i + .5 not in SB_N:
        wall("yp_sage", WE.at(z, NW_), 5.17, 12.3); slab("yp_conc", WE.at(z, 19.3), WE.at(z, NW_), 4.95, 5.17); wall("yp_black", WE.at(z, 19.3), 0, 4.95)
        for x in (.25, .72):
            for y in (10.67, 6.92): inset(WE, i + x, NW_, y, y + 1.1, 1.05, frame="yp_steel_dk")
            inset(WE, i + x, NW_, 11.82, 12.18, 1.05, "yp_louvre", "yp_sage")
        for t in z: strip("yp_sage", np.stack([WE.P(t, 19.3, 5.0), WE.P(t, NW_, 5.0)]), np.stack([WE.P(t, 19.3, 0), WE.P(t, NW_, 0)]))
for a, b in ((14.05, 17.0), (18.0, 19.0)): pass
z = WE.line(14.05, 20.1); openw("yp_teal_dk", z, 16.42, CONC, upto(0, 16.4), [(t - .2, t + .2, 11.4) for t in SB_N])
strip("yp_sage", np.stack([WE.P(14.05, 16.4, 12.2), WE.P(14.05, NW_, 12.2)]), np.stack([WE.P(14.05, 16.4, 0), WE.P(14.05, NW_, 0)]))
# boxes on the roof
for (t, d, a, b, h) in ((15.5, 20.6, 3.2, 2.7, 1.5), (10.5, 21.8, 1.12, 1.2, 2.45)):
    c = WE.at(t, d); e = WE.dir(t); boxy("yp_silver", c, np.array([-e[1], e[0]]) * a, e * b, float(WY(t, d)) - .1, float(WY(t, d)) + h, "yp_white")


# ================================================================ the south-west corner: seats, the lit room over them, the screen, the block behind it
class Pol:
    """places by bearing and distance from the middle"""
    def at(s, b, r_): b, r_ = np.broadcast_arrays(np.radians(np.asarray(b, float)), np.asarray(r_, float)); return np.stack([r_ * np.sin(b), -r_ * np.cos(b)], -1)
    def bay(s, b, r_): return np.asarray(r_, float) * math.pi / 180 * np.ones_like(np.asarray(b, float))
    def P(s, b, r_, y): return v3(s.at(b, r_), y)
    line = lambda s, a, b, step=1.5: line(s, a, b, step)
PO = Pol(); B0, B1 = 208.45, br(WE.at(-.12, 8))[0] - .02; SR, SY, SN = 99.3, 3.6, 8
gg = grid; grid = lambda st, t0, t1, d, br_, step=1.5: gg(st, t0, t1, d, br_, 1.5)
bank(PO, B0, B1, SR, SY, SN, .8, .345, [210.95, 216.35], 2.5, ends=(0, 0), dens=10); grid = gg
TY = SY + (SN - 1) * .345; RB = SR + SN * .8; z = PO.line(B0, B1)
for (a, b) in ((B0, 210.35), (211.55, 215.75)):
    zz = PO.line(a, b); slab("yp_wall", PO.at(zz, 98.9), PO.at(zz, 99.1), CY, WT + .25); P = PO.P(zz, 99.0, WT + .25); bars("yp_bluerail", P + UP * .16, .07)
    strip("yp_conc", v3(PO.at(zz, 99.1), SY), v3(PO.at(zz, 99.32), SY))
for t in (210.95, 216.35):
    w = np.array([t - .35, t + .35])
    for k_ in range(3): slab("yp_conc", PO.at(w, 98.65 + .22 * k_), PO.at(w, 99.32), CY + (SY - CY) / 3 * k_, CY + (SY - CY) / 3 * (k_ + 1), ends=True)
strip("yp_conc_lt", v3(PO.at(z, 97.4), CY), v3(PO.at(z, 99.0), CY)); strip("yp_conc", v3(PO.at(z, 97.4), CY - .3), v3(PO.at(z, 99.0), CY - .3))
prof = [(97.2, 0, CY + 1.0), (98.9, 0, CY + 1.0), (99.3, 0, SY + .3), (105.7, 0, TY + .45), (106.4, 0, TY + .45)]; strip("yp_sage", np.array([PO.P(B0 - .03, d, c) for d, a, c in prof]), np.array([PO.P(B0 - .03, d, a) for d, a, c in prof])); rail("yp_bluerail", np.array([PO.P(B0 - .03, 99.3, SY + .3), PO.P(B0 - .03, 105.7, TY + .45)]), .75, (1.0, .5), 1.5)
# the room behind the last row
zz = PO.line(207.5, B1); strip("yp_conc", v3(PO.at(zz, RB), TY), v3(PO.at(zz, 112.45), TY)); strip("yp_conc", v3(PO.at(zz, 106.3), TY - .3), v3(PO.at(zz, 112.45), TY - .3))
zr = PO.line(208.5, B1, .75); wall("yp_glassdk", PO.at(zr, 107.2), TY, 8.35); [bar("yp_steel_dk", PO.P(b, 107.15, TY), PO.P(b, 107.15, 8.35), .07) for b in zr]; wall("yp_navy", PO.at(np.array([207.5, 208.5]), 107.2), 0, 8.4)
slab("yp_navy", PO.at(zz, 105.6), PO.at(zz, 107.3), 8.3, 9.35); slab("yp_white", PO.at(zz, 105.3), PO.at(zz, 112.45), 9.35, 9.5); [bar("yp_white", PO.P(b, 106.2, TY), PO.P(b, 106.2, 8.3), .12) for b in (211.4, 216.9)]
strip("yp_navy", np.array([PO.P(207.5, 107.2, 9.35), PO.P(207.5, 112.3, 9.35)]), np.array([PO.P(207.5, 107.2, 0), PO.P(207.5, 112.3, 0)]))
# the screen in its white frame (2026)
A_, B_ = np.array((-51.8, 98.6)), np.array((-65.4, 88.9)); e = (B_ - A_) / np.linalg.norm(B_ - A_); nf = np.array([e[1], -e[0]]); nf *= -np.sign(nf @ A_); LEN = float(np.linalg.norm(B_ - A_)); sc = lambda s_, o=0: A_ + e * s_ + nf * o
Y0, Y1 = 9.5, 16.15; S0_, S1_ = 2.45, 14.35
for a, b, y0, y1 in ((0, S0_, Y0 + .4, Y1), (S1_, LEN, Y0 + .4, Y1), (S0_, S1_, Y1 - .35, Y1), (S0_, S1_, Y0 + .4, Y0 + .85)): slab("yp_white", np.stack([sc(a), sc(b)]), np.stack([sc(a, -.95), sc(b, -.95)]), y0, y1)
face("screen_off", sc(S0_, -.12), sc(S1_, -.12), Y0 + .85, Y1 - .35); wall("yp_black", np.stack([sc(S0_, -.2), sc(S1_, -.2)]), Y0 + .8, Y1 - .3); wall("yp_steel_dk", np.stack([sc(0, -.95), sc(LEN, -.95)]), Y0, Y1); wall("yp_steel_dk", np.stack([sc(0, -.6), sc(LEN, -.6)]), Y0, Y0 + .4)
for s_ in np.arange(1, LEN, 2.4): bar("yp_steel", v3(sc(s_, .5), Y0), v3(sc(s_, .5), Y0 + .35), .1)
# the block behind (2022_06 and 2022_02 through their solved cameras meet the 2025 aerial to a quarter of a metre): one flat front, silver ribs on
# the slant, three maroon blades 2.3 m deep standing out of it, the sign across their outer edges, a balcony, and open ground under the first two bays
class Flat:
    """places along the front: metres from its north end, and metres out of it"""
    O, e, n_ = np.array((-66.47, 91.08)), np.array((.8575, .5145)), np.array((-.5145, .8575))
    def at(s, u, w): u, w = np.broadcast_arrays(np.asarray(u, float), np.asarray(w, float)); return s.O + s.e * u[..., None] + s.n_ * w[..., None]
    def bay(s, u, w): return np.ones_like(np.asarray(u, float))
    def P(s, u, w, y): return v3(s.at(u, w), y)
FB = Flat(); FW, UB, UT, UE = .8, 5.5, 15.88, 17.0
bk = lambda mat, a, b, y0, y1, sg=1, w=FW: dwall(mat, FB.at(np.array([a, b]), w), y0, y1, sg); ab = lambda a, b, w: FB.at(np.array([a, b], float), w)
bk("yp_silver", -.75, 4.45, UB, UT, 1); bk("yp_silver", 4.45, 10.6, UB, UT, -1); bk("yp_silver", 10.6, UE, 9.17, UT, 1); wall("yp_silver", ab(-.75, UE, FW - .25), 9.17, UT); strip("yp_steel_dk", v3(ab(-.75, UE, FW - .25), UT), v3(ab(-.75, UE, FW), UT))
for q_ in (-.75, UE): strip("yp_silver", np.stack([FB.P(q_, FW - .25, UT), FB.P(q_, FW, UT)]), np.stack([FB.P(q_, FW - .25, UB), FB.P(q_, FW, UB)]))
for u in (4.52, 10.62, 16.88):
    slab("yp_maroon", ab(u - .17, u + .17, -.4), ab(u - .17, u + .17, 3.05), 0, 15.97)
    if u < 11: slab("yp_maroon", ab(u - .17, u + .17, -5.9), ab(u - .17, u + .17, -.4), 0, UB - .25)
slab("yp_silver", ab(10.8, 16.7, FW), ab(10.8, 16.7, 2.98), 8.27, 9.17, under="yp_conc_lt")
# under it: the soffit, the wall far back, and the closed bay behind the stair
slab("yp_conc", ab(-.75, 10.6, -6), ab(-.75, 10.6, FW), UB - .25, UB); wall("yp_sagedk", ab(-.75, 10.6, -6), 0, UB); wall("yp_sage", ab(10.6, UE, .85), 0, UB)
for q_ in (-.75, UE): strip("yp_sage", np.stack([FB.P(q_, -6, UB), FB.P(q_, FW, UB)]), np.stack([FB.P(q_, -6, 0), FB.P(q_, FW, 0)]))
wall("yp_shutter", ab(10.75, 16.75, .3), 5.75, 8.4); slab("yp_conc", ab(10.75, 16.75, .2), ab(10.75, 16.75, 2.7), 5.47, 5.75); slab("yp_conc_lt", ab(10.75, 16.75, .3), ab(10.75, 16.75, FW), 8.27, 8.5)
def bwin(u, y0, y1, w, mat="yp_glassdk"):
    a, b = FB.at(u - w / 2, FW + .03), FB.at(u + w / 2, FW + .03); wall(mat, np.stack([a, b]), y0, y1); [bar("yp_white", v3(a, y), v3(b, y), .1, .07) for y in (y0, y1)]; [bar("yp_white", v3(p, y0), v3(p, y1), .1, .07) for p in (a, b)]
for u, y0, h, m in ((.06, 10.12, 1.26, "yp_louvre"), (3.04, 10.12, 1.26, "yp_louvre"), (6.03, 10.23, .47, "yp_louvre"), (9.13, 10.2, .47, "yp_louvre"), (.02, 6.78, 1.21, "yp_glassdk"), (3.08, 6.79, 1.21, "yp_glassdk"), (6.09, 6.79, 1.21, "yp_glassdk"), (9.12, 6.81, 1.21, "yp_glassdk")): bwin(u, y0, y0 + h, 1.15, m)
slab("yp_conc_lt", ab(4.7, 10.45, FW), ab(4.7, 10.45, 2.6), 10.58, 10.82); rail("yp_white", np.stack([FB.P(4.72, 2.55, 10.82), FB.P(10.43, 2.55, 10.82)]), 1.05, (1.0, .12), 1.4); [bar("yp_white", FB.P(u, 2.55, 10.9), FB.P(u, 2.55, 11.85), .025) for u in np.arange(4.85, 10.4, .2)]; bwin(9.15, 10.82, 12.5, 1.1, "yp_navy")
# the silver duct at its north end
q_ = FB.at(-.88, 1.2); rod("yp_steel", v3(q_, 4.75), v3(q_, 17.6), .2, 10); rod("yp_steel", v3(q_, 4.75), FB.P(-.88, .3, 4.5), .2, 10)
# its stair, the same pattern as the stand's bays (2022_06): up to a half landing by the wall, back out on both sides to the landing, in again to the roller door
class Turn(Flat): O = FB.at(13.14, 0); e = FB.e * math.cos(math.radians(9)) - FB.n_ * math.sin(math.radians(9)); n_ = FB.n_ * math.cos(math.radians(9)) + FB.e * math.sin(math.radians(9))
FS = Turn(); HO = 3.0
flight(FS, 0, -1.4, 1.4, 5.5, 0, 2.3, 2.2, 13); slab("yp_conc_lt", np.stack([FS.at(-HO + .4, 1.35), FS.at(HO - .4, 1.35)]), np.stack([FS.at(-HO, 2.3), FS.at(HO, 2.3)]), 1.95, 2.2)
for g in (-1, 1): flight(FS, 0, *(sorted((g * 1.5, g * HO))), 2.3, 2.2, 5.3, 4.1, 11)
pad(FS, 0, -HO, HO, 5.3, 6.75, 4.1); flight(FS, 0, -1.4, 1.4, 5.3, 4.1, 2.75, 5.75, 10)
rail("yp_white", np.array([FS.P(-HO, 5.35, 4.1), FS.P(-HO, 6.7, 4.1), FS.P(HO, 6.7, 4.1), FS.P(HO, 5.35, 4.1)]), 1.05, (1.0, .12), 1.3); rail("yp_white", np.array([FS.P(0, 5.45, .17), FS.P(0, 2.3, 2.2)]), .98, (1.0, .5), 1.2); rail("yp_white", np.array([FS.P(0, 5.25, 4.25), FS.P(0, 2.75, 5.75)]), .98, (1.0, .5), 1.2)
for x in np.linspace(-HO, HO, 31): bar("yp_white", FS.P(x, 6.7, 4.2), FS.P(x, 6.7, 5.15), .025)
for g, a in ((-1, 10.85), (1, 16.65)):
    a_, b_ = FS.at(g * 1.42, 2.66), FB.at(a, 2.66); rail("yp_white", np.array([v3(a_, 5.75), v3(b_, 5.75)]), 1.05, (1.0, .12), 1.2); [bar("yp_white", v3(a_ + (b_ - a_) * k_, 5.8), v3(a_ + (b_ - a_) * k_, 6.75), .025) for k_ in np.linspace(.1, .95, 8)]
    rod("yp_white", FS.P(g * 2.8, 6.1, .3), FS.P(g * 2.8, 6.1, 3.85), .19, 10); boxy("yp_conc", FS.at(g * 2.8, 6.1), (.32, 0), (0, .32), 0, .45)
bar("yp_white", FS.P(-2.8, 6.1, 3.7), FS.P(2.8, 6.1, 3.7), .15, .28)

# ================================================================ the function centre, the bridge to it and the old gate (2005, 2018 and 2022 photos; the places from the 2024 aerial)
def cr(a, b): return float(a[0] * b[1] - a[1] * b[0])
def sign(n, a, b, y0, y1, nudge=None): u0, v0, u1, v1 = SG.RECT[n]; face("yp_signs", a, b, y0, y1, ((u0, v0), (u1, v1)), nudge)
FS, FU = np.array((-82.0, -22.5)), np.array((10.4, -24.1)); FL = float(np.linalg.norm(FU)); FU = FU / FL; FO = np.array((FU[1], -FU[0]))
def fc(s_, v): return FS + np.multiply.outer(np.asarray(s_, float), FU) + np.multiply.outer(np.asarray(v, float), FO) if np.ndim(s_) == np.ndim(v) == 0 else FS + np.asarray(s_, float)[..., None] * FU + np.asarray(v, float)[..., None] * FO
def fl(pts): p = np.asarray(pts, float); return fc(p[:, 0], p[:, 1])
def fp(s_, v, y): return v3(fc(float(s_), float(v)), y)
def fbar(mat, a, b, w, h=None): bar(mat, fp(*a), fp(*b), w, h)
def fwin(s0, s1, y0, y1, v, mat="yp_glassdk", fr="yp_navy", mull=0, side=-1, w=.09):
    wall(mat, fl([(s0, v + .02 * side), (s1, v + .02 * side)]), y0, y1); u_ = v + .05 * side
    for y in (y0, y1): fbar(fr, (s0, u_, y), (s1, u_, y), .1, w)
    for x in np.linspace(s0, s1, mull + 2): fbar(fr, (x, u_, y0), (x, u_, y1), w, .1)
VB = 15.0; Yr = lambda v: 12.5 - .055 * (np.asarray(v, float) + 1.2)          # the roof falls away from the field
R_ = [(-1.5, -1.3), (FL + 1.0, -1.3), (FL + 1.3, VB + .4), (-2.4, VB + .9)]; q = fl(R_ + R_[:1]); yy = Yr([v for s_, v in R_ + R_[:1]])
strip("roof_white", np.stack([v3(q[0], yy[0]), v3(q[1], yy[1])]), np.stack([v3(q[3], yy[3]), v3(q[2], yy[2])])); strip("yp_soffit", np.stack([v3(q[0], yy[0] - .14), v3(q[1], yy[1] - .14)]), np.stack([v3(q[3], yy[3] - .14), v3(q[2], yy[2] - .14)]))
for i in range(4): bar("yp_white", v3(q[i], yy[i] - .06), v3(q[i + 1], yy[i + 1] - .06), .14, .3)
for s_ in np.arange(.4, FL, 4.25): put("yp_white", [[fp(s_, -1.15, 12.3), fp(s_, 0, 12.25), fp(s_, 0, 11.75)]])
# front: silver to the glass line, the long window round both corners, the ledge under it, piers and five windows, sage at the foot
GX = FL + .95; wall("yp_fcgrey", fl([(0, 0), (FL, 0)]), 10.35, 12.4); wall("yp_glassdk", fl([(-.02, 1.8), (-.02, -.02), (GX, -.02), (GX, 2.6), (FL, 2.6)]), 7.8, 10.35)
for y in (7.8, 10.35): bars("yp_steel_dk", v3(fl([(-.05, 1.8), (-.05, -.05), (GX, -.05), (GX, 2.6)]), y), .1)
strip("yp_fcgrey", v3(fl([(FL, 0), (GX, 0)]), 10.36), v3(fl([(FL, 2.6), (GX, 2.6)]), 10.36)); strip("yp_steel_dk", v3(fl([(FL, 0), (GX, 0)]), 7.75), v3(fl([(FL, 2.6), (GX, 2.6)]), 7.75))
for x in np.linspace(0, GX, 14): fbar("yp_steel_dk", (x, -.04, 7.8), (x, -.04, 10.35), .06)
strip("yp_fcgrey", np.stack([fp(-.1, -.05, 7.7), fp(FL + .1, -.05, 7.7)]), np.stack([fp(-.1, -.5, 6.72), fp(FL + .1, -.5, 6.72)])); strip("yp_steel_dk", np.stack([fp(-.1, -.5, 6.72), fp(FL + .1, -.5, 6.72)]), np.stack([fp(-.1, .9, 6.68), fp(FL + .1, .9, 6.68)]))
fbar("yp_white", (-.1, -.5, 6.7), (FL + .1, -.5, 6.7), .08, .12)
PI = [.2, 5.0, 9.6, 14.9, 20.3, 25.6]; wall("yp_sage", fl([(0, .8), (FL, .8)]), 0, 6.7)
for x in PI: boxy("yp_sage", fc(x, .35), FU * .2, FO * .45, 0, 6.7)
for a, b in zip(PI[:-1], PI[1:]): fwin(a + .42, b - .42, 4.47, 6.33, .78, "yp_glassdk", "yp_steel_dk", 1); wall("yp_glasslt", fl([(a + .44, .74), (b - .44, .74)]), 6.14, 6.31)
sign("fcl", fc(7.75, -.12), fc(17.3, -.12), 10.68, 12.1)
# the two ends and the back
for s_, o in ((0, -1), (FL, 1)):
    P = fl([(s_, 0), (s_, VB)]); strip("yp_fcgrey", v3(P, Yr([0, VB]) - .1), v3(P, 6.45)); wall("yp_sage", P, 0, 6.45); fbar("yp_white", (s_ + .05 * o, 0, 6.45), (s_ + .05 * o, VB, 6.45), .1, .12)
    fbar("yp_silver", (s_ + .05 * o, 0, 12.0), (s_ + .05 * o, VB, 11.4), .06, .1)
boxy("yp_steel", fc(FL + .2, 4.05), FU * .3, FO * .75, 3.35, 12.0); fbar("yp_white", (FL + .55, .8, 3.38), (FL + .55, 6.0, 3.38), .5, .12)
for v in (12.6, 14.0): rod("yp_white", fp(FL + .6, v, 0), fp(FL + .6, v, 13.4), .24, 10)
for v in (5.5, 9.5): p0, p1 = fc(FL + .04, v), fc(FL + .04, v + 1.6); wall("yp_louvre", np.stack([p0, p1]), 5.0, 5.7)
dwall("yp_silver", fl([(0, VB), (FL, VB)]), 3.7, float(Yr(VB)) - .1, 1); wall("yp_sage", fl([(0, VB), (FL, VB)]), 0, 3.7)
for a, b, y in ((17.5, 20.3, 6.0), (17.5, 20.3, 2.5), (21.6, 24.4, 2.5), (22.0, 24.6, 8.6)): fwin(a, b, y, y + .8, VB, "yp_glassdk", "yp_steel_dk", side=1)
fwin(2.3, 5.2, 5.2, 5.95, VB, "yp_glassdk", "yp_white", side=1); fwin(1.0, 3.2, 2.3, 3.2, VB, "yp_louvre", "yp_white", side=1)
# the stair and lift block at the back: sage foot, slanted ribs, the glass corner, the black sign over the doors
# the lift block's corners from the 2024 and 2025 aerials together
K = np.array([(-94.7, -35.8), (-97.2, -42.2), (-91.5, -44.3), (-90.2, -41.7)]); k01 = (K[1] - K[0]) / np.linalg.norm(K[1] - K[0]); nK = np.array([k01[1], -k01[0]]); nK *= np.sign(nK @ (K[0] - np.array((-85, -38)))); kw = float(np.linalg.norm(K[1] - K[0])); kp = lambda s_, o=.0: K[0] + k01 * s_ + nK * o
LK = np.concatenate([[fc(7.2, VB)], K, [fc(14.3, VB)]]); S0 = -float((K[0] - FS) @ FO - VB) / float(k01 @ FO); KB = kp(S0); HK = 11.1; dwall("yp_silver", np.stack([kp(0), kp(kw)]), 3.7, HK, -1); dwall("yp_silver", np.stack([KB, kp(0)]), 3.7, 8.2, -1); dwall("yp_silver", LK[2:], 3.7, HK, 1); wall("yp_sage", LK[2:], 0, 3.7)
poly("roof_white", v3(LK, HK)); bars("yp_steel_dk", v3(LK[1:], HK), .16, .25)
D0, D1 = -.5, 3.3; [wall("yp_sage", np.stack([kp(a), kp(b)]), 0, 3.7) for a, b in ((S0, D0), (D1, kw))]; wall("yp_sage", np.stack([kp(D0), kp(D1)]), 3.1, 3.7); wall("yp_glassdk", np.stack([kp(D0, -1.4), kp(D1, -1.4)]), 0, 3.1); strip("yp_sage", v3(np.stack([kp(D0), kp(D1)]), 3.1), v3(np.stack([kp(D0, -1.4), kp(D1, -1.4)]), 3.1))
for x in (D0, D1): wall("yp_sage", np.stack([kp(x), kp(x, -1.4)]), 0, 3.1)
for x in np.linspace(D0, D1, 5): bar("yp_navy", v3(kp(x, -1.36), 0), v3(kp(x, -1.36), 3.1), .09)
bar("yp_navy", v3(kp(D0, -1.36), 2.3), v3(kp(D1, -1.36), 2.3), .12)
for x, y in ((-.95, 4.9), (1.75, 4.9), (1.75, 9.15)):
    a, b = kp(x, .03), kp(x + 1.4, .03); wall("yp_glassdk", np.stack([a, b]), y, y + 1.4); [bar("yp_navy", v3(a, h), v3(b, h), .1, .08) for h in (y, y + 1.4)]; [bar("yp_navy", v3(p, y), v3(p, y + 1.4), .1, .08) for p in (a, b)]
sign("fc", kp(5.25, .1), kp(.25, .1), 6.75, 8.25)
c = kp(kw - .45, .05); boxy("yp_glassdk", c, k01 * .75, nK * .75, 2.4, 10.75, "roof_white"); boxy("yp_sage", c, k01 * .78, nK * .78, 0, 2.4)
for y in (2.6, 4.0, 6.9, 8.9, 10.75):
    P = [c + k01 * a * .78 + nK * b * .78 for a, b in ((-1, -1), (-1, 1), (1, 1), (1, -1), (-1, -1))]; bars("yp_navy", v3(np.array(P), y), .1)
for a, b in ((-1, 1), (1, 1), (1, -1)): p = c + k01 * a * .78 + nK * b * .78; bar("yp_navy", v3(p, 2.4), v3(p, 10.75), .1)
rod("yp_white", v3(kp(5.45, .12), 0), v3(kp(5.45, .12), HK), .06, 6)
# on the roof: the plant room and three units
p = v3(fl([(14.0, 3.0), (18.3, 3.0), (18.3, 8.0), (14.0, 8.0)]), 0); boxy("yp_white", fc(11.9, 2.1), FU * 2.9, FO * 2.45, 12.35, 15.05, None); slab("roof_white", fl([(8.7, -.65), (15.1, -.65)]), fl([(8.7, 4.85), (15.1, 4.85)]), 15.05, 15.3); fwin(13.4, 14.4, 13.45, 14.55, 4.56, "yp_glassdk", "yp_white", side=1); fwin(9.3, 10.6, 12.35, 13.85, 4.56, "yp_louvre", "yp_steel_dk", side=1); fwin(11.2, 12.1, 11.9, 13.9, 4.56, "yp_white", "yp_steel", side=1)
rail("yp_white", v3(np.array([(-94.75, -26.57), (-92.9, -28.5)]), 11.95), 1.0, (1.0, .5), 1.3)
rail("yp_white", np.array([fp(8.6, 4.6, 12.1), fp(8.6, 7.2, 11.95), fp(1.2, 7.2, 11.95)]), 1.0, (1.0, .5), 1.6)
for s_, v in ((8.0, 10.5), (19.7, 10.8), (22.6, 10.6)): boxy("yp_steel", fc(s_, v), FU * .8, FO * 1.1, 11.6, 13.3)
# the bridge: a long box along the back wall and on to the Western Stand, slanted dark windows
K0_ = np.array((-94.7, -35.8)); PY = np.array((-99.2, -26.1)); BR = np.array([K0_, PY, WE.at(20.03, 18.3)]); BI = np.array([fc(7.2, VB), fc(-3.6, VB), WE.at(20.03, 15.6)]); BT, BB = np.array([11.45, 11.6, 11.85]), np.array([8.15, 8.15, 8.7])          # 2022_09: from the lift block over the drive to the stand, bent at the red frame, rising to the stand
strip("yp_silver", v3(BR, BT), v3(BR, BB)); strip("yp_silver", v3(BI[1:], BT[1:]), v3(BI[1:], BB[1:])); strip("yp_silver", v3(np.stack([fc(0, VB), BI[1]]), BT[1]), v3(np.stack([fc(0, VB), BI[1]]), BB[1]))
strip("yp_white", v3(BR, BT), v3(BI, BT)); strip("yp_steel_dk", v3(BR, BB), v3(BI, BB)); bars("yp_steel_dk", v3(BR, BT), .14, .2); bars("yp_white", v3(BR, BB), .12, .14); bars("yp_steel_dk", v3(BI[1:], BT[1:]), .14, .2)
for P, y0, y1, sd, a0, a1, n in ((BR[:2], 9.55, 9.55, 1, 3.0, 9.2, 4), (BR[1:], 9.55, 10.12, 1, .55, 7.4, 5), (BI[1:], 9.55, 10.12, -1, .55, 6.9, 5)):
    d = P[1] - P[0]; Lb = float(np.linalg.norm(d)); d /= Lb; nn = np.array([d[1], -d[0]]); nn *= np.sign(nn @ (BR[1] - BI[1])) * sd; x = np.linspace(a0, a1, n + 1); lo = lambda s_: y0 + (y1 - y0) * (s_ - a0) / (a1 - a0)
    C = [v3(P[0] + d * a0 + nn * .04, lo(a0)), v3(P[0] + d * a1 + nn * .04, lo(a1)), v3(P[0] + d * a1 + nn * .04, lo(a1) + 1.2), v3(P[0] + d * a0 + nn * .04, lo(a0) + 1.2)]; put("yp_glassdk", quad(*C)); [bar("yp_navy", C[i], C[(i + 1) % 4], .1, .08) for i in range(4)]
    for a in x[1:-1]: bar("yp_navy", v3(P[0] + d * (a - .06) + nn * .05, lo(a)), v3(P[0] + d * (a + .1) + nn * .05, lo(a) + 1.2), .06, .16)
pd_ = (BR[1] - BI[1]) / np.linalg.norm(BR[1] - BI[1]); po = np.array([pd_[1], -pd_[0]])
for c_ in (PY + pd_ * .22, BI[1] - pd_ * .22): boxy("yp_maroon", c_, pd_ * .18, po * .18, 0, 12.65)
bar("yp_maroon", v3(PY + pd_ * .22, 12.45), v3(BI[1] - pd_ * .22, 12.45), .34, .4)
# the white steel stair on the end wall
for i, (s0, s1, y0, y1) in enumerate(((9.0, 13.4, 0, 2.95), (13.4, 9.0, 2.95, 5.9), (9.0, 13.4, 5.9, 8.9))):
    v = -1.9 if i % 2 == 0 else -3.0; a, b = fc(v, s0), fc(v, s1); stair((a, b), 1.05, y0, y1, 16, "yp_steel", solid=False)
    slab("yp_steel", fl([(-3.55, s1), (-1.35, s1)]), fl([(-3.55, s1 + 1.15 * np.sign(s1 - s0)), (-1.35, s1 + 1.15 * np.sign(s1 - s0))]), y1 - .15, y1); o = s1 + 1.12 * np.sign(s1 - s0); rail("yp_white", np.array([fp(-1.4, o, y1), fp(-3.5, o, y1), fp(-3.5, s1, y1)]), 1.05, (1.0, .5), 1.2)
for x, v in ((-3.5, 14.5), (-3.5, 7.9)): bar("yp_white", fp(x, v, 0), fp(x, v, 8.9 if v > 9 else 5.9), .12)
# in front: stepped standing room in two blocks, rails along it, walls at the ends
for s0, s1, v_ in ((1.3, 18.2, .78), (19.9, 33.1, .78)):
    for i in range(7):
        v0, v1, y = v_ - .68 * i, v_ - .68 * (i + 1), 2.2 - .314 * i; q = np.array([s0, s1]); strip("yp_conc_lt", v3(fc(q, q * 0 + v0), y), v3(fc(q, q * 0 + v1), y)); wall("yp_conc", fc(q, q * 0 + v1), max(0, y - .314), y); strip("yp_black", v3(fc(q, q * 0 + v1), y + .004), v3(fc(q, q * 0 + v1 + .05), y + .004))
        if i in (1, 3, 5): rail("yp_steel", v3(fc(np.linspace(s0 + .5, s1 - .5, 5), np.full(5, v1 + .1)), y), 1.05, (1.0, .55), 1.9)
    for s_ in (s0, s1):
        for e in (-.09, .09): strip("yp_sage", np.array([fp(s_ + e, .78, 3.5), fp(s_ + e, -3.74, 1.56)]), np.array([fp(s_ + e, .78, 0), fp(s_ + e, -3.74, 0)]))          # a solid wall up beside the steps, a pipe over it (U2022_10)
        put("yp_sage", quad(fp(s_ - .09, .78, 3.5), fp(s_ + .09, .78, 3.5), fp(s_ + .09, -3.74, 1.56), fp(s_ - .09, -3.74, 1.56))); put("yp_sage", quad(fp(s_ - .09, -3.74, 1.56), fp(s_ + .09, -3.74, 1.56), fp(s_ + .09, -3.74, 0), fp(s_ - .09, -3.74, 0))); HR_ = [fp(s_, .7, 3.62), fp(s_, -3.68, 1.7)]; rod("yp_rail", HR_[0], HR_[1], .021, 10)
        for f in (0, .33, .67, 1): g = HR_[1] + (HR_[0] - HR_[1]) * f; rod("yp_rail", g - UP * .2, g, .02, 8)
# the interchange shelter on the fence: a navy roof over a clear back, white posts, blue seats
q = np.array([FL - .2, 33.1]); wall("yp_sage", fc(q, q * 0 + .8), 0, 3.3); wall("yp_sage", fc(q, q * 0 + .95), 0, 3.3); fbar("yp_steel", (q[0], .87, 3.33), (q[1], .87, 3.33), .2, .08)          # the back of the steps beside the building
IA, IB = np.array((-70.35, -19.3)), np.array((-63.25, -35.7)); d = (IB - IA) / np.linalg.norm(IB - IA); n = np.array([d[1], -d[0]]); n *= np.sign(n @ IA); LI_ = float(np.linalg.norm(IB - IA)); ip = lambda s_, o: IA + d * s_ + n * o
slab("yp_blueband", np.stack([ip(0, .0), ip(LI_, .0)]), np.stack([ip(0, 2.1), ip(LI_, 2.1)]), 2.14, 2.2); bars("yp_white", v3(np.stack([ip(0, 0), ip(LI_, 0), ip(LI_, 2.1), ip(0, 2.1), ip(0, 0)]), 2.17), .06, .1)
u0, v0, u1, v1 = SG.RECT["tasr"]; C_ = [v3(ip(a, b), 2.22) for a, b in ((11.75, .55), (5.7, .55), (5.7, 1.85), (11.75, 1.85))]; put("yp_signs", [[C_[0], C_[1], C_[2]], [C_[0], C_[2], C_[3]]], [[(u0, v0), (u1, v0), (u1, v1)], [(u0, v0), (u1, v1), (u0, v1)]])
wall("yp_glass", np.stack([ip(0, 2.1), ip(LI_, 2.1)]), .5, 2.1); wall("yp_white", np.stack([ip(0, 2.1), ip(LI_, 2.1)]), .1, .5)
for x in np.linspace(.1, LI_ - .1, 8): bar("yp_white", v3(ip(x, 2.1), 0), v3(ip(x, 2.1), 2.14), .08); bar("yp_white", v3(ip(x, 2.1), 2.1), v3(ip(x, .1), 2.1), .07)
for x in (.05, LI_ - .05): wall("yp_glass", np.stack([ip(x, 2.1), ip(x, .9)]), .3, 2.1)
for x in np.arange(.8, LI_ - .6, .56): boxy("yp_pad", ip(x, 1.6), d * .22, n * .2, .42, .47); boxy("yp_pad", ip(x, 1.82), d * .22, n * .03, .5, .92)
bar("yp_steel_dk", v3(ip(.5, 1.6), .38), v3(ip(LI_ - .4, 1.6), .38), .08)
# the old York Park gate, on its curve in front of the Western Stand (2022_08, its places from the 2024 aerial): s metres along its front from the north, o metres in from the poles
GF = np.array([(-119.96, 44.18), (-118.62, 46.85), (-117.46, 49.18), (-116.86, 51.85), (-116.62, 54.18), (-116.96, 57.18), (-119.29, 61.35)]); GS = np.r_[0, np.cumsum(np.linalg.norm(np.diff(GF, axis=0), axis=1))]
def ga(s_): s_ = np.asarray(s_, float); return np.stack([np.interp(s_, GS, GF[:, i]) + np.minimum(s_, 0) * (GF[1] - GF[0])[i] / GS[1] for i in (0, 1)], -1)
def gq(s_, o=0.0): s_ = np.asarray(s_, float); t = ga(s_ + .8) - ga(s_ - .8); t /= np.linalg.norm(t, axis=-1, keepdims=True); return ga(s_) + np.stack([t[..., 1], -t[..., 0]], -1) * o
gv = lambda s_, o, y: v3(gq(s_, o), y); gl = lambda a, b: np.linspace(a, b, max(2, int(round(abs(b - a) / .8)) + 1)); GP = 4.28 + 1.075 * np.arange(6)
for a in GP:
    p = gq(a); rod("yp_cream", v3(p, 0), v3(p, 7.6), .055, 8); rod("yp_brick", v3(p, 7.55), v3(p, 7.67), .11, 6, .05); rod("yp_brick", v3(p, 7.67), v3(p, 7.98), .05, 6, .0); rod("yp_brick", v3(p, 2.2), v3(p, 2.34), .02, 6, .07)
    bars("yp_cream", np.array([gv(a + .06, 0, .94), gv(a - .02, -.2, .8), gv(a - .02, -.2, .5), gv(a + .06, 0, .34)]), .05)
for a in (3.21, 10.74): rod("yp_sage", gv(a, .05, 0), gv(a, .05, 3.5), .055, 8)
def leaf(a, b, o, h, y0=.06):
    """an iron gate: upright bars, four rails, a boss where every third bar crosses them"""
    n = max(2, int(round(abs(b - a) / .15))); S_ = np.linspace(a, b, n + 1); [bar("yp_brick", gv(x, o, y0), gv(x, o, h), .02) for x in S_]; bars("yp_brick", gv(np.array([a, b]), o, h), .035); bars("yp_brick", gv(np.array([a, b]), o, y0 + .03), .035)
    for f in (.13, .38, .66, .88):
        bars("yp_brick", gv(np.array([a, b]), o, h * f), .02)
        for x in S_[1:-1:3]: bar("yp_brick", gv(x - .035, o, h * f), gv(x + .035, o, h * f), .06, .07)
for a, b in ((3.2, 4.9), (5.36, 5.87), (6.37, 6.96), (7.51, 8.06), (8.56, 9.1), (9.63, 10.74)): slab("yp_gatewall", gq(gl(a, b), .93), gq(gl(a, b), 1.07), 0, 2.1)
for a, b in ((4.9, 5.36), (5.87, 6.37), (6.96, 7.51), (8.06, 8.56), (9.1, 9.63)): leaf(a + .02, b - .02, 1.0, 2.04)
Q_ = gl(3.2, 10.74); bars("yp_cream", gv(Q_, 1.0, 2.17), .1); wall("yp_glassgate", gq(Q_, 1.0), 2.22, 3.42); [bar("yp_cream", gv(x, 1.0, 2.2), gv(x, 1.0, 3.42), .06) for x in (3.23, 4.28, 5.36, 6.43, 7.5, 8.58, 9.66, 10.71)]
# the slats between the poles, the red letters on them, the city's arms in the middle
bars("yp_cream", gv(gl(GP[0], GP[-1]), .06, 2.56), .06); [bar("yp_cream", gv(x, .06, 2.56), gv(x, .06, 3.62), .022) for x in np.arange(GP[0] + .14, GP[-1], .183) if not 6.5 < x < 7.5]
def letter(ch, a, b, y0, y1):
    """one letter of flat red bars, a to b along the gate"""
    w = .105; X = lambda f: a + (b - a) * f; Y = lambda f: y0 + (y1 - y0) * f; O_ = [(.5 + .42 * math.cos(q), .5 + .41 * math.sin(q)) for q in np.linspace(0, 2 * math.pi, 17)]; bowl = [(.12, .9), (.6, .9), (.8, .82), (.86, .7), (.8, .56), (.6, .47), (.12, .47)]
    for st_ in dict(Y=[[(.06, 1), (.5, .48), (.94, 1)], [(.5, .5), (.5, 0)]], O=[O_], R=[[(.12, 0), (.12, 1)], bowl, [(.5, .47), (.9, 0)]], K=[[(.12, 0), (.12, 1)], [(.9, 1), (.14, .42)], [(.38, .6), (.94, 0)]], P=[[(.12, 0), (.12, 1)], bowl], A=[[(.04, 0), (.5, .97), (.96, 0)], [(.22, .3), (.78, .3)]])[ch]:
        q = np.array([(X(x), Y(v)) for x, v in st_]); round_ = np.allclose(q[0], q[-1]); d = np.diff(q, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); n = np.stack([-d[:, 1], d[:, 0]], 1); A_ = np.r_[n[-1:] if round_ else n[:1], n]; B_ = np.r_[n, n[:1] if round_ else n[-1:]]; m = A_ + B_; m /= np.maximum((m * A_).sum(1, keepdims=True), .7)
        l, r = q + m * w / 2, q - m * w / 2; F_ = lambda p, o: gv(p[:, 0], o, p[:, 1]); strip("yp_brick", F_(l, -.05), F_(r, -.05)); [strip("yp_brick", F_(p, -.05), F_(p, .0)) for p in (l, r)]
        if not round_: [strip("yp_brick", np.stack([F_(l[k:k + 1], o)[0] for o in (-.05, 0.)]), np.stack([F_(r[k:k + 1], o)[0] for o in (-.05, 0.)])) for k in (0, len(q) - 1)]
for ch, a, b in (("Y", 4.38, 4.82), ("O", 4.84, 5.33), ("R", 5.42, 5.83), ("K", 5.9, 6.35), ("P", 7.66, 8.02), ("A", 8.05, 8.52), ("R", 8.66, 9.06), ("K", 9.13, 9.58)): letter(ch, a, b, 2.68, 3.22)
a, b = gq(6.56, -.03), gq(7.45, -.03); sign("arms", *((a, b) if cr(b - a, gq(7.0, 2) - gq(7.0)) > 0 else (b, a)), 2.7, 3.56)
for p, q in ((gv(6.56, -.05, 2.7), gv(7.45, -.05, 2.7)), (gv(6.56, -.05, 3.56), gv(7.45, -.05, 3.56)), (gv(6.56, -.05, 2.7), gv(6.56, -.05, 3.56)), (gv(7.45, -.05, 2.7), gv(7.45, -.05, 3.56))): bar("yp_sage", p, q, .1, .07)
# its roof, and the slatted ones over the wide gates either side
Q_ = gl(3.05, 10.9); slab("yp_brick", gq(Q_, 0), gq(Q_, 3.7), 3.62, 3.84, under="yp_brown"); strip("yp_rust", gv(Q_, .1, 3.85), gv(Q_, 3.6, 3.85))
for a, b in ((-.6, 3.05), (10.9, 13.9)):
    Q_ = gl(a, b); [bars("yp_brick", gv(Q_, o, 3.64), .1, .2) for o in (.08, 3.62)]; [bar("yp_brick", gv(x, .1, 3.6), gv(x, 3.6, 3.6), .07, .14) for x in np.linspace(a + .05, b - .05, 4)]; [bars("yp_brick", gv(Q_, o, 3.64), .035, .05) for o in np.arange(.5, 3.4, .42)]
for a in (3.0, 10.92): slab("yp_brickwall", gq(np.array([a - .14, a + .14]), .9), gq(np.array([a - .14, a + .14]), 3.6), 0, 2.12); [rod("yp_sage", gv(a, 3.5, 2.1), gv(a, 3.5, 3.6), .055, 6)]
for a in (-.6, 13.9): boxy("yp_brickwall", gq(a, 2.6), gq(a + .2, 2.6) - gq(a, 2.6), gq(a, 2.8) - gq(a, 2.6), 0, 2.12); [rod("yp_sage", gv(a, o, 0), gv(a, o, 3.55), .055, 6) for o in (.1, 3.6)]
for a, m, b in ((-.4, 1.2, 2.84), (11.08, 12.4, 13.7)): leaf(a, m - .03, 2.6, 2.0); leaf(m + .03, b, 2.6, 2.0)
Q_ = gl(13.95, 18.4); slab("yp_conc", gq(Q_, 0), gq(Q_, 3.7), 3.55, 3.8, under="yp_brown"); [rod("yp_sage", gv(a, o, 0), gv(a, o, 3.55), .055, 6) for a in (16.2, 18.2) for o in (.1, 3.6)]
# signs on the Western Stand: over the stairs at the back, under its gutter, its name on the band
a, b = FB.at(13.8, 3.3), FB.at(1.7, 3.3); sign("utas", b, a, 13.37, 15.44) if cr(a - b, -(a + b)) < 0 else sign("utas", a, b, 13.37, 15.44)
a, b = (WE.at(t, L_(t) + WO + .07) for t in (9.684, 10.36)); sign("utas", *((b, a) if cr(a - b, -(a + b)) < 0 else (a, b)), 14.98, 15.66)

# ================================================================ the six light masts (2022 photos: eight lamps across, in pairs of rows on a leaning frame with a thick middle post, a platform behind; the west mast has eleven rows, the south one six)
MASTS = [("ne", 87.6, -48.6, 8), ("e", 91.5, 30.5, 8), ("s", 38.5, 92.0, 6), ("sw", -88.3, 70.5, 8), ("w", -105.0, -26.0, 11), ("nw", -34.6, -94.0, 8)]; 
def mast(x, z, NR):
    TOP_ = 45.75 if NR > 9 else 46.5
    c = np.array((x, z), float); n = -c / np.linalg.norm(c); s_ = np.array((-n[1], n[0])); rs = [(0, .78), (12, .68), (24, .56), (36, .44), (TOP_ + .4, .32)]
    for (y0, r0), (y1, r1) in zip(rs[:-1], rs[1:]): put("yp_galv", tube(v3(c, y0), v3(c, y1), r0, r1, 8)); put("yp_galv", tube(v3(c, y1 - .25), v3(c, y1 + .05), r1 + .05, r1 + .05, 8)) if y1 < 40 else None
    boxy("yp_conc", c, s_ * 1.6, n * 1.6, -.1, .12); put("yp_steel_dk", tube(v3(c, .12), v3(c, .2), 1.15, 1.15, 8))
    q = lambda a, b, y: v3(c + s_ * a + n * b, y)
    P = np.array([q(-3.2, -1.7, TOP_), q(3.2, -1.7, TOP_), q(3.2, .6, TOP_), q(-3.2, .6, TOP_), q(-3.2, -1.7, TOP_)]); put("yp_steel_dk", quad(*P[:4])); bars("yp_galv", P, .14, .2); rail("yp_galv", P, 1.05, (1.0, .5), 1.5)
    for a in (-1.5, 1.5): bar("yp_galv", q(0, 0, TOP_ - 2.2), q(a * 1.6, 0, TOP_ - .1), .12)
    b0 = .35 if NR > 9 else .9; pt = .8 if NR > 9 else .74; lean = lambda k: (.55 + .19 * k, TOP_ + b0 + pt * k)          # row k: metres forward, height
    L_ = lambda a, k, o: q(a, lean(k)[0] - o, lean(k)[1]); put("yp_steel_dk", tube(L_(0, 0, .75), L_(0, NR - 1.2, .55), .24, .17, 6)); bar("yp_steel_dk", q(0, 0, TOP_), L_(0, .6, .7), .4, .4)
    for a in (-3.2, -1.1, 1.1, 3.2): bar("yp_galv", L_(a, -.3, .5), L_(a, NR - .6, .5), .07)
    for k_ in range(1, NR, 2): bar("yp_steel_dk", L_(-3.4, k_ - .5, .42), L_(3.4, k_ - .5, .42), .14)
    for k_ in range(NR):
        f, y = lean(k_)
        for j in range(8):
            a = (j - 3.5) * .9; d = np.array([n[0] * .88, -.48, n[1] * .88]); d /= np.linalg.norm(d); r = np.array([s_[0], 0, s_[1]]); u = np.cross(r, d); u *= np.sign(u[1]); m = q(a, f, y); h = .27; C = [m - r * h - u * h, m + r * h - u * h, m + r * h + u * h, m - r * h + u * h]
            if np.cross(C[1] - C[0], C[2] - C[0]) @ d < 0: C = C[::-1]
            put("lamp_face", quad(*C)); b = m - d * .34; K_ = [b + (p - m) * .45 for p in C]
            for i in range(4): put("yp_steel_dk", quad(C[i] - d * .012, C[(i + 1) % 4] - d * .012, K_[(i + 1) % 4], K_[i]))
            put("yp_steel_dk", quad(*K_)); bar("yp_steel_dk", b, b + UP * (.34 if k_ % 2 == 0 else -.34) - v3(n * .06, 0), .06)
for nm, x, z, NR in MASTS: mast(x, z, NR)
def phones(x, z, a0):
    """the telephone aerials round the south mast, 25 to 31 metres up: three tall panels, three short ones and their boxes on dark brackets (2022_10)"""
    c = np.array((x, z), float); a0 = math.atan2(-52.84 - z, -66.42 - x)
    for i in range(3):
        a = a0 + i * 2 * math.pi / 3; d = np.array([math.cos(a), math.sin(a)]); s_ = np.array([-d[1], d[0]]); boxy("yp_white", c + d * 1.05, s_ * .2, d * .08, 27.95, 30.6); boxy("yp_white", c + d * 1.02, s_ * .24, d * .09, 25.45, 26.4)
        for y in (30.0, 28.4, 26.1): bar("yp_steel_dk", v3(c + d * .5, y), v3(c + d * 1.0, y), .1)
        a += 1.05; d = np.array([math.cos(a), math.sin(a)]); s_ = np.array([-d[1], d[0]]); boxy("yp_steel_dk", c + d * .82, s_ * .2, d * .14, 29.0, 29.9); boxy("yp_plate", c + d * .86, s_ * .2, d * .14, 26.8, 27.6); boxy("yp_steel_dk", c + d * .84, s_ * .22, d * .14, 25.2, 26.0)
    for y in (27.55, 24.95): put("yp_steel_dk", tube(v3(c, y - .12), v3(c, y + .12), .92, .92, 8))
phones(38.5, 92.0, 0)

# ================================================================ the boundary, all the way round: grey boards with a black padded top, blue backs, black posts and mesh (2018, 2022); black cloth at the Western Stand (2026)
class Ring2(Ring):
    B = np.linspace(-5, 365, 7401); F = np.array([pol(b, fence_r(b % 360)) for b in B]); T = np.gradient(F, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); N = np.stack([T[:, 1], -T[:, 0]], 1); N *= np.sign((N * F).sum(1))[:, None]; S = np.r_[0, np.cumsum(np.linalg.norm(np.diff(F, axis=0), axis=1))]
    def at(s, b, o): b, o = np.broadcast_arrays(np.asarray(b, float), np.asarray(o, float)); return np.stack([np.interp(b, s.B, (s.F)[:, j]) for j in (0, 1)], -1) + np.stack([np.interp(b, s.B, s.N[:, j]) for j in (0, 1)], -1) * o[..., None]
SH_ = -1.0; RR = Ring2(); s0, s1 = np.interp([0, 360], RR.B, RR.S); NB = 4 * int(round((s1 - s0) / 3.9)); BB = np.interp(np.linspace(s0, s1, NB + 1) - (s1 - s0) / NB * SH_, RR.S, RR.B)      # one LED cabinet a step, a post every fourth
wall("yp_led", RR.at(BB[::2], .12), .04, 1.1); strip("yp_black", v3(RR.at(BB[::2], .05), 1.1), v3(RR.at(BB[::2], .05), 1.24)); strip("yp_black", v3(RR.at(BB[::2], .05), 1.24), v3(RR.at(BB[::2], .4), 1.24)); strip("yp_black", v3(RR.at(BB[::2], .4), 1.24), v3(RR.at(BB[::2], .4), 1.13)); wall("yp_steel_dk", RR.at(BB[::2], .2), .04, 1.1)
CL = np.array([208.0 < b < 287.5 for b in (BB[:-1] + BB[1:]) / 2]); wall("yp_black", RR.at(BB, .46), .03, 1.2, CL); wall("yp_mesh", RR.at(BB[::2], .42), .1, 1.12, ~CL[::2])
bars("yp_black", v3(RR.at(BB[::2], .42), .15), .07); bars("yp_black", v3(RR.at(BB[::2], .42), 1.12), .05)
for i in range(NB):
    a, b = BB[i], BB[i + 1]; at_ = lambda f, y, o=.27: v3(RR.at(a + (b - a) * f, o), y)
    if i % 2 == 0: p = RR.at(a, .42); w = .1 if i % 4 == 0 else .05; bar("yp_black", v3(p, .02), v3(p, 1.27 if i % 4 == 0 else 1.18), w)
    if CL[i]: continue
    for f0, f1 in ((.05, .475), (.51, .935)):
        q = lambda x, y, o=.27: at_(f0 + (f1 - f0) * x, y, o); poly("yp_pad", [q(.1, .28), q(.9, .28), q(1, .33), q(1, 1.04), q(.9, 1.09), q(.1, 1.09), q(0, 1.04), q(0, .33)]); put("yp_padlo", quad(q(.14, .93, .276), q(.86, .93, .276), q(.86, .95, .276), q(.14, .95, .276)))
# the kerb outside it, and the grass strip between the path and the eastern stand
q = np.linspace(0, 360, 181); strip("yp_conc_lt", v3(RR.at(q, .3), .09), v3(RR.at(q, .8), .09)); wall("yp_conc_lt", RR.at(q, .8), -.05, .09)
q = np.linspace(77.5, 108.6, 22); strip("yp_grass", v3(RR.at(q, 5.4), .06), v3(np.array([pol(b, max(float(np.hypot(*TE.at(TE.T(b), .2))), float(sum(abs(f) for f in [EN.M @ EN.D_ + 1.12]) / (np.array(pol(b, 1.0)) @ EN.D_)))) for b in q]), .06)); wall("yp_conc_lt", RR.at(q, 5.35), -.02, .1); strip("yp_conc_lt", v3(RR.at(q, 5.35), .1), v3(RR.at(q, 5.5), .1))

# ================================================================ Railway Workers Hill: the grass, the standing steps, the deck and its boards, the big screen (2018 and 2022 photos; 2024 aerial for the places)
def curve(P): P = np.array(P, float); b = np.array([br(p)[0] for p in P]); r_ = np.hypot(P[:, 0], P[:, 1]); return lambda x: pol2(x, np.interp(x, b, r_))
def pol2(b, r_): b = np.radians(np.asarray(b, float)); return np.stack([r_ * np.sin(b), -r_ * np.cos(b)], -1)
IN = curve([(65, -65), (70, -58), (72.7, -50), (77, -38.5), (78.5, -28), (79.4, -23.8)]); OU = curve([(72.3, -69.6), (78, -60), (81.6, -53.2), (84.4, -45.5), (86.4, -38.5), (88.2, -26), (88.3, -25)]); DO = curve([(76.2, -72.2), (86, -55), (88.9, -46), (90.3, -40), (91.8, -26), (91.9, -25.4)])
H0, H1 = 45.2, 73.4; hb = np.arange(H0, H1 + .01, (H1 - H0) / 20); GR = curve([(60.2, -62.0), (66.5, -52.5), (70.8, -42.0), (74.9, -24.5)]); g0 = np.linspace(44.3, 71.6, 15)
KB = curve([(59.5, -62.5), (65.5, -51.5), (69.0, -44.5), (73.0, -31.0), (74.8, -24.0)]); KI = lambda b: KB(b) * (1 + .36 / np.linalg.norm(KB(b), axis=-1, keepdims=True)); kb = np.linspace(43.7, 72.1, 21)      # the pale kerb the crowd sits on, in straight runs
strip("yp_grass", v3(KI(kb), .42), v3(IN(np.linspace(H0, H1, 21)), .92)); q = KB(kb); wall("yp_conc_lt", q, 0, .45); strip("yp_conc_lt", v3(q, .45), v3(KI(kb), .45))
for p, r_ in ((q[0], IN(H0)), (q[-1], IN(H1))): strip("yp_conc", np.array([v3(p, .45), v3(r_, .92)]), np.array([v3(p, 0), v3(r_, 0)]))
NR = 11; lerp = lambda f, b: IN(b) * (1 - f) + OU(b) * f; rise = .245; AH = [(46.0, 1.0), (55.6, 1.1), (64.6, 1.1), (72.6, 1.0)]
WELL = lambda b: (b > 56.4) & (b < 65.2)      # the screen stands in a gap of the upper rows
g = np.unique(np.round(np.r_[hb, [a + s_ * w / 1.6 for a, w in AH for s_ in (-1, 1)], 56.4, 65.2], 4)); g = g[(g >= H0) & (g <= H1)]; m = (g[:-1] + g[1:]) / 2; ai = np.zeros(len(m), bool)
for a, w in AH: ai |= np.abs(m - a) < w / 1.6
for k_ in range(NR):
    f0, f1 = k_ / NR, (k_ + 1) / NR; y = .92 + rise * k_; on = ~WELL(m) if k_ >= 8 else np.ones(len(m), bool); A, B_ = lerp(f0, g), lerp(f1, g)
    strip("yp_pave" if k_ < 8 else "yp_step", v3(A, y), v3(B_, y), ~ai & on); strip("yp_conc_lt", v3(A, y), v3(B_, y), ai & on); wall("yp_steel_dk", A, y - rise if k_ else .3, y, ~ai & on); wall("yp_nose", A, y - rise if k_ else .3, y, ai & on)
    wall("yp_steel_dk", lerp(f0, g) * .9985, y - .05, y + .005, ~ai & on)
    if k_ < NR - 1:
        for a, w in AH:
            if k_ >= 7 and 56 < a < 65.5: continue
            z = np.array([a - w / 1.6, a + w / 1.6]); M, D = lerp((k_ + .5) / NR, z), lerp(f1, z); strip("yp_nose" if k_ % 2 else "yp_conc_lt", v3(M, y + rise / 2), v3(D, y + rise / 2)); wall("yp_black", M, y, y + rise / 2)
YD = .92 + rise * (NR - 1) + .2
for a, b in ((H0, 56.4), (65.2, H1)):
    q = np.linspace(a, b, 9); strip("yp_deck", v3(OU(q), YD), v3(DO(q), YD)); wall("yp_deck", OU(q), YD - .2, YD); wall("yp_panel", DO(q), 0, YD); rail("yp_steel", v3(DO(q) * .997, YD), 1.1, (1.0, .5, .08), 1.8); [bar("yp_steel", v3(p, YD + .08), v3(p, YD + 1.1), .02) for p in DO(np.linspace(a, b, 70)) * .997]
    for e, on in ((a, True), (b, True)): wall("yp_conc", np.stack([lerp(0, e), OU(e), DO(e)]), 0, .9); strip("yp_conc", np.array([v3(lerp(k_ / NR, e), .92 + rise * k_) for k_ in range(NR)] + [v3(OU(e), YD), v3(DO(e), YD)]), np.array([v3(lerp(k_ / NR, e), 0) for k_ in range(NR)] + [v3(OU(e), 0), v3(DO(e), 0)]), None if e in (H0, H1) else np.arange(NR + 1) >= 7)
    if a == H0: wall("yp_maroon", np.stack([OU(H0 - .05), DO(H0 - .05) * 1.016]), 0, YD + .05)      # its end toward the north stand is red (2023 drone photo)
    # the slatted skirt behind
    q2 = q; strip("yp_louvre", v3(DO(q2), 2.6), v3(DO(q2) * 1.016, 1.9)); wall("yp_panel", DO(q2) * 1.016, 0, 1.9)
for e in (H0, H1): rail("yp_steel", np.array([v3(lerp(0, e), .92), v3(OU(e), YD), v3(DO(e), YD)]), 1.1, (1.0, .66, .33), 1.5)
q = np.linspace(56.4, 65.2, 7); wall("yp_navy", lerp(8 / NR, q), .92 + rise * 7, .92 + rise * 8 + .0); rail("yp_steel", v3(lerp(8 / NR, q), .92 + rise * 7), 1.35, (1.0, .6), 1.6); strip("yp_blueband", v3(lerp(8 / NR, q), .9), v3(DO(q), .9))
# black boards on white posts over the deck: a wide pair with a shorter one on top
def boards(b0, b1):
    q0, q1 = DO(b0) * .982, DO(b1) * .982; d = q1 - q0; Lb = float(np.linalg.norm(d)); d /= Lb; n = np.array([d[1], -d[0]]); n *= -np.sign(n @ q0); w = 12.6; o = (Lb - w) / 2; at_ = lambda s_, k_=0.0: q0 + d * (o + s_) + n * k_
    for s0_, s1_, y0, y1 in ((0, 6.25, 5.35, 7.1), (6.35, 12.6, 5.35, 7.1), (2.9, 9.7, 7.25, 9.15)):
        boxy("yp_black", (at_(s0_) + at_(s1_)) / 2, d * (s1_ - s0_) / 2, n * .07, y0, y1); C = [v3(at_(s0_, .09), y0), v3(at_(s1_, .09), y0), v3(at_(s1_, .09), y1), v3(at_(s0_, .09), y1)]; [bar("yp_steel", C[i], C[(i + 1) % 4], .06) for i in range(4)]
    for s_ in (.7, 3.4, 6.3, 9.2, 11.9): rod("yp_white", v3(at_(s_, -.14), YD), v3(at_(s_, -.14), 9.1 if 2.8 < s_ < 9.8 else 7.0), .1, 6); bar("yp_white", v3(at_(s_, -.14), 6.6), v3(at_(s_, -1.3), YD), .07)
boards(46.2, 56.0); boards(65.4, 73.0)
q = [70.3, 68.3, 66.3]; p0, p1, p2_ = (lerp(.995, b) for b in q)
for a, b, nm in ((p1, p0, "laun_m"), (p2_, p1, "laun_g")): a_, b_ = (a, b) if cr(b - a, -(a + b)) > 0 else (b, a); sign(nm, a_, b_, YD - .28, YD + .52); wall("yp_black", np.stack([a, b]) * 1.0012, YD - .28, YD + .52)
# the big screen: blue frame, dark face, white posts and braces, the round white wall behind
A_, B_ = np.array((81.9, -54.6)), np.array((87.1, -43.4)); e = (B_ - A_) / np.linalg.norm(B_ - A_); nf = np.array([e[1], -e[0]]); nf *= -np.sign(nf @ A_); LN = 12.0; m0 = (A_ + B_) / 2 - e * LN / 2; sc = lambda s_, o=0.0: m0 + e * s_ + nf * o; F0, F1 = 5.2, 13.1
L_first = cr(e, -m0) > 0; ends_ = lambda s_, t_, o: (sc(s_, o), sc(t_, o)) if L_first else (sc(t_, o), sc(s_, o))
face("screen_off", *ends_(.95, LN - .95, .06), F0 + .1, F1 - 1.05); sign("tm", *ends_(0, LN, .08), F1 - 1.0, F1)
for a, b in ((0, .92), (LN - .92, LN)): wall("yp_tmblue", np.stack([sc(a, .08), sc(b, .08)]), F0, F1 - 1.0)
boxy("yp_steel", (sc(0, -.45) + sc(LN, -.45)) / 2, e * LN / 2, nf * .5, F0, F1); 
for s_ in (.6, 4.2, LN - 4.2, LN - .6): bar("yp_white", v3(sc(s_, -.5), 0), v3(sc(s_, -.5), F0), .3); bar("yp_white", v3(sc(s_, -.5), F0 - .1), v3(sc(s_, -3.2), .2), .16)
for a, b in ((.6, 4.2), (LN - 4.2, LN - .6)): bar("yp_white", v3(sc(a, -.5), .6), v3(sc(b, -.5), F0 - .3), .1); bar("yp_white", v3(sc(b, -.5), .6), v3(sc(a, -.5), F0 - .3), .1)
c = np.array((86.6, -48.2)); th = np.radians(np.linspace(-62, 118, 25)); ring = lambda r_: np.stack([c[0] + r_ * np.cos(th), c[1] + r_ * np.sin(th)], 1) if False else np.stack([c[0] + r_ * np.cos(th - math.radians(25)), c[1] + r_ * np.sin(th - math.radians(25))], 1); slab("yp_white", ring(5.0), ring(5.25), 0, 2.9)
for p in ring(5.27)[::1]: bar("yp_steel", v3(p, 0), v3(p, 2.9), .08)
for x, z, a_ in ((86.9, -50.6, .5), (88.9, -47.8, 1.0)): boxy("yp_grey", (x, z), np.array([math.cos(a_), math.sin(a_)]) * 1.0, np.array([-math.sin(a_), math.cos(a_)]) * .5, 0, 1.7)
# the way up from the path: three pads with ribbed orange strips and bent tube handrails (2018)
for b, w in ((44.6, 2.3), (58.8, 2.3), (72.3, 2.0)):
    p = KB(np.array([b]))[0]; n = p / np.linalg.norm(p); g_ = KB(np.array([b - .3, b + .3])); g_ = (g_[1] - g_[0]) / np.linalg.norm(g_[1] - g_[0]); n = np.array([g_[1], -g_[0]]); n *= np.sign(n @ p); t_ = np.array([-n[1], n[0]]); y = [.15, .3, .45]
    for k_ in range(3): slab("yp_conc_lt", np.stack([p + n * (.32 * k_ - .9) - t_ * w, p + n * (.32 * k_ - .9) + t_ * w]), np.stack([p + n * 2.0 - t_ * w, p + n * 2.0 + t_ * w]), (0 if k_ == 0 else y[k_ - 1]), y[k_] + (.02 if k_ == 2 else 0))
    slab("yp_tactile", np.stack([p + n * .1 - t_ * w, p + n * .1 + t_ * w]), np.stack([p + n * .75 - t_ * w, p + n * .75 + t_ * w]), .46, .5)
    for s_ in (-w + .1, 0, w - .1):
        q = [(-1.15, 0), (-1.15, .78), (-1.0, .92), (.1, 1.42), (.4, 1.36), (.45, 1.2), (.45, .47)]; Pp = np.array([v3(p + n * a + t_ * s_, h) for a, h in q]); [rod("yp_galv", Pp[i], Pp[i + 1], .024, 6) for i in range(len(Pp) - 1)]
# the round planter and the white shed beyond
th = np.linspace(0, 2 * math.pi, 25); c = np.array((88.5, -66.6)); slab("yp_conc_lt", c + np.stack([np.cos(th), np.sin(th)], 1) * 3.1, c + np.stack([np.cos(th), np.sin(th)], 1) * 3.3, 0, .5, ends=False); boxy("yp_sage", c + (0, .6), (1.6, .2), (-.12, .8), 0, 1.6)
boxy("yp_silver", (97.4, -57.8), (2.2, .1), (-.1, 3.9), 0, 3.0, "roof_white")
# ================================================================ the north-west stand's outside (Carlton Draught Stand; 2018 drone photo, 2022 close-ups, 2024 aerial for the places)
DW = 23.1; YR = lambda d: float(YT[id(TW)](0, d)) - .2; WS_, WN = W0 - .03, W1 + .03
def nwp(mat, t0, t1, y0, y1, d=DW): wall(mat, TW.at(np.array([t0, t1]), d), y0, y1)
def nwwin(t, y0, y1, w, d=DW, mat="yp_glassdk"):
    h = w / 2 / float(TW.bay(t, d)); a, b = TW.at(np.array([t - h, t + h]), d + .03); wall(mat, np.stack([a, b]), y0, y1)
    for p in (a, b): bar("yp_glassfr", v3(p, y0), v3(p, y1), .1)
    for y in (y0, y1): bar("yp_glassfr", v3(a, y), v3(b, y), .1)
def blade(t, d0, d1, y1=None, w=.24, mat="yp_maroon"):
    h = w / 2 / float(TW.bay(t, d1)); A = [TW.at(t - h, d0), TW.at(t - h, d1), TW.at(t + h, d1), TW.at(t + h, d0)]
    for i in range(3): p, q = A[i], A[i + 1]; put(mat, [[v3(p, YR(d0) if i == 0 else y1 or YR(d1)), v3(q, y1 or YR(d1)), v3(q, 0)], [v3(p, YR(d0) if i == 0 else y1 or YR(d1)), v3(q, 0), v3(p, 0)]] if i < 2 else [[v3(p, YR(d1)), v3(q, YR(d0)), v3(q, 0)], [v3(p, YR(d1)), v3(q, 0), v3(p, 0)]])
def nwbay(t0, t1, low=None, wins=2):
    """silver sheeting with small windows under the roof, a pale band, a grey blue band, a pale band, and what is under it"""
    nwp("yp_silver", t0, t1, 6.35, YR(DW)); nwp("yp_sage", t0, t1, 5.75, 6.35, DW + .06); nwp("yp_navyrib", t0, t1, 3.5, 5.75, DW - .08); nwp("yp_sage", t0, t1, 2.8, 3.5, DW + .06)
    for y in (5.75, 6.35, 3.5, 2.8): strip("yp_sage", v3(TW.at(np.array([t0, t1]), DW + .06), y), v3(TW.at(np.array([t0, t1]), DW - .08), y))
    for i in range(wins): nwwin(t0 + (t1 - t0) * (i + .5 + (.08 if i else -.08)) / wins, 6.95, 7.97, 1.0)
    if low == "open": strip("yp_conc", v3(TW.at(np.array([t0, t1]), 16.7), 2.8), v3(TW.at(np.array([t0, t1]), DW), 2.8))
    elif low: nwp(low, t0, t1, 0, 2.8, DW - .06)
FL = 6.25                                       # the level walk behind the last row, on the upper floor
HD = [2.42 / float(TW.bay(t, 16.7)) for t in DWY]; w16 = lambda a, b, y0, y1: wall("yp_navyrib", TW.at(TW.line(a, b), 16.7), y0, y1)       # what is seen at the back of the open bays, with the two ways through to the seats
for a, b in ((WS_, DWY[0] - HD[0]), (DWY[0] + HD[0], DWY[1] - HD[1]), (DWY[1] + HD[1], WN)): w16(a, b, 0, FL - .2)
for t, h in zip(DWY, HD): w16(t - h, t + h, 2.2, FL - .2)
for a, b, m in ((4.0, 5.5, 4.36), (10.0, 11.0, 10.4)): h = .75 / float(TW.bay(m, 16.7)); w16(a, m - h, FL - .2, YR(16.7)); w16(m + h, b, FL - .2, YR(16.7)); w16(m - h, m + h, FL + 2.05, YR(16.7))      # and from the walk to the outside stairs
wall("yp_navyrib", TW.at(5.5, np.array([16.7, DW])), 0, YR(16.7))
d1 = -2.45 + NWR * .8; wall("yp_conc", TW.at(TW.line(W0, W1), d1), FL - .29, FL)
for a, b, d2 in ((WS_, 4.0, 22.35), (4.0, 5.5, 16.7), (5.5, 10.0, 22.9), (10.0, 11.0, 16.7), (11.0, WN, 19.9)):
    q = TW.line(a, b); slab("yp_conc", TW.at(q, d1), TW.at(q, d2), FL - .2, FL, ends=False, under="yp_black")
    if d2 > 17: wall("yp_black", TW.at(q, d2 - .03), FL, YR(d2))
for t0, t1 in ((2, 3), (3, 4), (6, 7), (7, 8), (8, 9), (9, 10), (5.5, 6)):       # daylight in the small windows, seen from the seats
    n_ = 1 if t0 == 5.5 else 2
    for i in range(n_): t = t0 + (t1 - t0) * (i + .5 + (.08 if i else -.08)) / n_; h = .5 / float(TW.bay(t, 22)); wall("yp_panel", TW.at(np.array([t - h, t + h]), (22.35 if t < 4 else 22.9) - .07), 6.95, 7.97)
wall("yp_teal_dk", TW.at(TW.line(WS_, .95), 14.1), FL, YR(14.1)); wall("yp_teal_dk", TW.at(.95, np.array([14.1, 22.3])), FL, YR(14.1)); wall("yp_panel", TW.at(np.array([.36, .66]), 14.05), 7.1, 8.0)
z = [W0 + .05] + [x for a in AW for x in (a - .13, a + .13)] + [W1 - .05]
for a, b in zip(z[::2], z[1::2]):
    if b - a > .1: rail("yp_galv", TW.P(TW.line(a, b), d1 + .05, FL), 1.0, (1.0, .5), 1.6)
for t in (1.78, 3.1, 4.95, 6.95, 9.95, 11.0, 11.8): rod("yp_white", TW.P(t, 14.6, FL), TW.P(t, 14.6, YR(14.6)), .09, 8)
for i in range(2, 12):                          # the fins: from the upper floor's wall outwards above, from farther in below it
    blade(float(i), 16.7 if i in (4, 5, 10, 11) else 22.4, DW + .16)
    if i not in (4, 5, 10, 11):
        h = .12 / float(TW.bay(i, 21)); wall("yp_maroon", TW.at(np.array([i - h, i - h, i + h, i + h]), np.array([22.4, 19.5, 19.5, 22.4])), 0, FL - .2)
for t, d2 in ((3.975, 22.35), (9.975, 22.9), (11.03, 19.9)): wall("yp_black", TW.at(t, np.array([16.7, d2])), FL, YR(16.7))
nwbay(6, 7, "yp_shutter"); nwbay(7, 8, "open"); nwbay(8, 9, "open"); nwbay(9, 10, "open"); nwbay(5.5, 6, "open", 1); nwbay(3, 4, "yp_sage"); nwbay(2, 3, "yp_sage"); nwbay(1.7, 2, "yp_sage", 0)
nwp("yp_navy", 11, WN, 0, YR(20.0), 20.0); strip("yp_conc", v3(TW.at(np.array([11.0, WN]), 20.0), .12), v3(TW.at(np.array([11.0, WN]), DW), .12)); nwp("yp_conc", 11, WN, -.05, .12)          # the open end bay, dark blue inside
nwp("yp_blueband", 11.12, WN - .06, .4, 3.4, 20.06)
def tower(ta, tb, up):
    """an outside stair: a wide flight from the upper floor down to a landing on two round posts, back along one side to the middle floor, and a flight under it to the ground"""
    U, M = 6.25, 4.1; q = np.array([ta, tb]); qi = np.array([math.ceil(ta) + .03, tb]); g = .17; r0, r1 = (ta + g, tb - .3 * (up > 0) - .02) if up > 0 else (ta + .3, tb - g); w = (r1 - r0) * float(TW.bay((ta + tb) / 2, 25)); m = (r0 + r1) / 2; P = lambda t, d: TW.at(np.array(t), d)
    slab("yp_conc", P(qi, 16.7), P(qi, 22.6), U - .12, U, under="yp_under"); slab("yp_conc", P(qi, 16.7), P(qi, 21.8), M - .15, M, under="yp_under")
    slab("yp_steel", P(q, 25.1), P(q, 26.4), M - .22, M, under="yp_under"); s_ = np.array([r1 + .02, tb]) if up > 0 else np.array([ta, r0 - .02]); slab("yp_steel", P(s_, 21.8), P(s_, 25.1), M - .18, M, under="yp_under")
    stair((TW.at(m, 25.1), TW.at(m, 22.6)), w, M, U, 12, mat="yp_steel", solid=False); stair((TW.at(m, 27.9), TW.at(m, 21.8)), w, 0, M, 20, mat="yp_steel", solid=False)
    for (d0, y0), (d1, y1) in (((25.1, M), (22.6, U)), ((27.9, 0), (21.8, M))):
        rail("yp_white", np.stack([TW.P(m, d0, y0 + .1), TW.P(m, d1, y1)]), 1.0, (1.0, .5), 1.5)
        for t in (r0, r1): a, b = TW.P(t, d0, y0), TW.P(t, d1, y1); put("yp_white", quad(a + UP * .06, b + UP * .06, b - UP * .22, a - UP * .22))
    o = ta if up > 0 else tb; i_ = tb if up > 0 else ta
    rail("yp_white", np.array([TW.P(o, 25.05, M), TW.P(o, 26.35, M), TW.P(i_, 26.35, M), TW.P(i_, 21.9, M)]), 1.05, (1.0, .75, .5, .25), 1.3); e = r1 if up > 0 else r0; ln = r0 if up > 0 else r1
    rail("yp_white", np.array([TW.P(e, 25.0, M), TW.P(e, 21.9, M)]), 1.05, (1.0, .5), 1.4); rail("yp_white", np.array([TW.P(o, 25.08, M), TW.P(ln, 25.08, M)]), 1.05, (1.0, .5), 1.0)
    for a, b in ((o, ln), (e, i_)): rail("yp_white", np.array([TW.P(a, 22.56, U), TW.P(b, 22.56, U)]), 1.05, (1.0, .5), 1.0)
    for t in (ta - .03, tb + .03): rod("yp_white", TW.P(t, 26.3, 0), TW.P(t, 26.3, M + .1), .2, 10)
    bar("yp_white", TW.P(ta - .03, 26.3, M - .2), TW.P(tb + .03, 26.3, M - .2), .16, .34)
tower(9.91, 10.86, 1); tower(3.87, 4.82, 1)
# the two end walls: sage up the rake with a glass rail, red at the outer corner
def nwend(t, s, south):
    X = lambda d, y: TW.P(t, d, y); D = np.arange(NWR + 1) * .8 - 2.45; k0 = 6
    hl = lambda d: 1.25 + .3625 * (min(d, D[NWR]) + 2.45)                   # the handrail's line, over a wall that goes up a step a row (U2022_10, U2022_12) and runs on level for the last half metre to the room at the back
    for k in range(NWR + 1):
        a, b, y = (D[k], D[k + 1], .38 + .29 * k) if k < NWR else (D[NWR], 14.1, .38 + .29 * NWR); strip("yp_navyrib" if k < k0 else "yp_sage", np.array([X(a, y), X(b, y)]), np.array([X(a, 0), X(b, 0)])); ex = TW.at(t, a) - TW.at(t - s * .1 / 5.5, a); ex = np.r_[ex[0], 0, ex[1]]; strip("yp_steel_dk", np.array([X(a, y), X(b, y)]), np.array([X(a, y), X(b, y)]) - ex)
        c, e = a + .03, b - .05; g0 = y + .1; put("yp_glass", quad(X(c, hl(c)), X(e, hl(e)), X(e, g0), X(c, g0)))
        for u in (c, e): bar("yp_galv", X(u, y), X(u, hl(u)), .045)
        bar("yp_galv", X(c, g0), X(e, g0), .05)
    h_ = [X(d, hl(d) + .03) for d in (D[0], D[NWR], 14.1)]; [bar("yp_galv", a, b, .06, .05) for a, b in zip(h_[:-1], h_[1:])]
    d2 = 20.0; Q = np.array([14.1, 16.0, 18.0, d2]); lo = np.array([X(d, 0) for d in Q]); hi = np.array([X(d, YR(d)) for d in Q])
    if south: mid = np.array([X(d, 6.35) for d in Q]); strip("yp_sage", mid, lo); strip("yp_silver", hi, mid)
    else: strip("yp_sage", hi, lo)
    strip("yp_maroon", np.array([X(d2, YR(d2)), X(DW + .1, YR(DW))]), np.array([X(d2, 0), X(DW + .1, 0)])); n = TW.at(t + s * .1, 12.0) - TW.at(t, 12.0); n = n / np.linalg.norm(n); n3 = np.r_[n[0], 0, n[1]]
    def pan(mat, a, b, y0, y1, o=.03): put(mat, quad(X(a, y1) + n3 * o, X(b, y1) + n3 * o, X(b, y0) + n3 * o, X(a, y0) + n3 * o))
    def framed(mat, a, b, y0, y1, fr="yp_glassfr"):
        pan(mat, a, b, y0, y1)
        for p, q in (((a, y0), (a, y1)), ((b, y0), (b, y1)), ((a, y1), (b, y1))): bar(fr, X(*p) + n3 * .03, X(*q) + n3 * .03, .09)
    if south:
        framed("yp_blueband", 12.8, 13.8, 0, 2.1, "yp_sage"); pan("yp_louvre", 12.8, 13.8, 2.2, 2.55); framed("yp_louvre", 18.15, 19.75, 4.4, 5.05, "yp_white"); [bar("yp_white", X(18.15, y) + n3 * .05, X(19.75, y) + n3 * .05, .03, .05) for y in np.linspace(4.47, 4.98, 7)]
        for d in (14.3, 18.25): framed("yp_glassdk", d, d + 1.5, 6.95, 8.0)
    else:
        for d in NDOORS: framed("yp_blueband", d - .5, d + .5, 0, 2.1, "yp_sage")
    rod("yp_white", X(DW + .22, 0) - n3 * .15, X(DW + .22, YR(DW)) - n3 * .15, .08, 8); return X
NDOORS = (9.9, 11.9, 14.0, 19.3)
nwend(WN, 1, False); nwend(WS_, -1, True)
# the entrance at the south end: dark glass in blue grey frames, the name over it, and the stair block with its glass corner beside it
E0_, E1_ = WS_ + .012, .74; nwp("yp_silver", WS_, E1_, 6.35, YR(DW)); nwp("yp_sage", WS_, E1_, 5.75, 6.35, DW + .06); nwwin(.17, 6.95, 7.97, 1.05); nwwin(.52, 6.95, 7.97, 1.05)
a, b = TW.at(E1_, DW + .07), TW.at(E0_, DW + .07); sg_ = cr(b - a, TW.dir(.3)) ; sign("hawks", *((a, b) if sg_ > 0 else (b, a)), 4.2, 5.75); nwp("yp_hawk", E0_, E1_, 4.2, 5.75, DW + .05); nwp("yp_glassdk", E0_, E1_, .1, 4.2, DW - .25); strip("yp_sage", v3(TW.at(np.array([E0_, E1_]), DW + .06), 5.75), v3(TW.at(np.array([E0_, E1_]), DW - .25), 5.75)); strip("yp_glassfr", v3(TW.at(np.array([E0_, E1_]), DW + .05), 4.2), v3(TW.at(np.array([E0_, E1_]), DW - .25), 4.2))
for f in (0, .19, .355, .655, .83, 1, .505): t = E0_ + (E1_ - E0_) * f; bar("yp_glassfr", TW.P(t, DW - .2, 0), TW.P(t, DW - .2, 4.2 if f != .505 else 2.4), .1)
for y, h in ((.08, .16), (2.47, .27), (4.14, .12)): bar("yp_glassfr", TW.P(E0_, DW - .2, y), TW.P(E1_, DW - .2, y), .1, h)
AH_ = 11.8; t0, t1 = .74, 1.71; DP, DG = 26.5, 27.9; q = np.array([t0, t1])
for t, s in ((t0, -1), (t1, 1)):                       # the block's two sides
    X = lambda d, y, o=0.0: TW.P(t + s * o / float(TW.bay(t, d)), d, y); W2 = lambda mat, d0, d1, y0, y1, o=0.0: put(mat, quad(X(d0, y1, o), X(d1, y1, o), X(d1, y0, o), X(d0, y0, o)))
    W2("yp_navyrib", 22.5, DP, 6.3, AH_); W2("yp_sage", 22.5, DP, 5.3, 6.3, .05); W2("yp_sage", 22.5, DP, 0, 5.3, -.02); W2("yp_sage", DP - .5, DP, 0, AH_, .06); W2("yp_sage", DP - .5, DP - .5, 0, AH_, .06)
    if s < 0: W2("yp_blueband", 23.5, DP - .6, 2.75, 5.2, .02); W2("yp_blueband", 23.6, DP - .7, 0, 2.3, .02); put("yp_sage", quad(X(22.5, 5.3, .05), X(DP, 5.3, .05), X(DP, 5.3, -.02), X(22.5, 5.3, -.02))); bar("yp_black", X(24.7, 0, .03), X(24.7, 2.3, .03), .03)
    W2("yp_sage", DP, DG, 0, 2.7); W2("yp_glassdk", DP, DG, 2.7, AH_)
    for y in (2.7, 5.7, 8.7, AH_ - .1): bar("yp_glassfr", X(DP, y, .03), X(DG, y, .03), .1, .28)
    bar("yp_glassfr", X(DG, 2.7), X(DG, AH_), .16); rod("yp_white", X(DP - .56, 0, .14), X(DP - .56, AH_, .14), .07, 8)
F_ = lambda f, o=0.0: TW.at(t0 + (t1 - t0) * f, DG + o); wall("yp_sage", np.stack([F_(0), F_(1)]), 0, 2.7); wall("yp_glassdk", np.stack([F_(0), F_(1)]), 2.7, AH_); wall("yp_navyrib", np.stack([F_(.32, .1), F_(.68, .1)]), 0, AH_)
for f in (.32, .68): strip("yp_navyrib", np.array([v3(F_(f, .1), AH_), v3(F_(f), AH_)]), np.array([v3(F_(f, .1), 0), v3(F_(f), 0)]))
for y in (2.7, 5.7, 8.7, AH_ - .1):
    for f0, f1 in ((0, .32), (.68, 1)): bar("yp_glassfr", v3(F_(f0, .03), y), v3(F_(f1, .03), y), .1, .28)
qr = np.array([t0 - .08, t1 + .08]); A, B = TW.at(qr, 22.4), TW.at(qr, DG + .55); strip("roof_white", v3(A, AH_ + .42), v3(B, AH_ + .22)); strip("yp_soffit_dk", v3(A, AH_ + .14), v3(B, AH_ + .0)); wall("yp_glassfr", B, AH_, AH_ + .24)
for e in (0, 1): put("yp_glassfr", quad(v3(A[e], AH_ + .42), v3(B[e], AH_ + .22), v3(B[e], AH_), v3(A[e], AH_ + .14)))
wall("yp_navyrib", A, YR(DW), AH_ + .42)
for t in (.62, .47, .3, .13, -.03): p = TW.at(t, 25.6); rod("yp_bollard", v3(p, 0), v3(p, 1.05), .07, 8)
# two thin white lines that run round this roof in front of its masts (2018 drone photo)
qt = np.linspace(.9, 10.2, 38); dl = np.interp(qt, [.9, 3, 6, 10.2], [8.9, 8.2, 6.2, 5.4])
for o in (0, .9): bars("yp_white", v3(TW.at(qt, dl + o), np.array([float(YT[id(TW)](0, d + o)) for d in dl]) + .12), .07)
# the roof over Gate 1: white sheets, humped along the building and rising a little to the street, on three long steel I-beams that fan out and stick out past the street edge; posts in pairs, the slatted brown ticket box between two of them (2022_09 through its camera; the plan from the 2024 and 2025 aerials)
g1 = lambda *p: np.array(p, float); GE0, GE1, GW0, GW1 = g1(-113.35, -31.3), g1(-110.45, -42.5), g1(-127.7, -33.4), g1(-126.4, -47.6)
gvs = np.linspace(0, 1, 25); gE = np.interp(gvs, [0, .3, .55, .66, .76, .87, .93, 1], [3.55, 3.68, 3.72, 3.63, 3.48, 3.32, 3.23, 3.12]); gW = np.interp(gvs, [0, .06, .145, .21, .28, .35, .41, .5, .57, .65, .75, .87, 1], [3.48, 3.6, 3.95, 4.2, 4.35, 4.47, 4.58, 4.7, 4.7, 4.62, 4.42, 4.05, 3.55]); k5 = np.ones(5) / 5; gE, gW = [np.convolve(np.pad(q_, 2, mode="edge"), k5, "valid") for q_ in (gE, gW)]
A, B = v3(GE0 + (GE1 - GE0) * gvs[:, None], gE), v3(GW0 + (GW1 - GW0) * gvs[:, None], gW); strip("roof_white", A + UP * .1, B + UP * .1); strip("yp_soffit", A, B)
for P in (A, B): strip("yp_white", P + UP * .13, P - UP * .05); strip("yp_white", P - UP * .05, P + UP * .13)
for P in (np.stack([A[0], B[0]]), np.stack([A[-1], B[-1]])): bar("yp_white", P[0], P[1], .08, .2)
for k_ in range(1, 15):          # the ribs under the sheets run along the building
    P = A + (B - A) * (k_ / 15); bars("yp_steel", P[::2] - UP * .05, .05, .09)
G_ARMS = (("s", g1(-112.65, -32.04), g1(-132.35, -34.98), 18.5, 3.33, .017), ("m", g1(-111.43, -36.62), g1(-132.32, -41.61), 19.1, 3.68, .069), ("n", g1(-110.45, -41.35), g1(-130.2, -48.3), 18.6, 3.2, .035))
for nm, a_, b_, Ls, y_, sl in G_ARMS:
    e_ = (b_ - a_) / np.linalg.norm(b_ - a_); n_ = g1(e_[1], -e_[0]); Y_ = lambda s_: y_ + sl * s_; P0, P1 = v3(a_, Y_(0)), v3(a_ + e_ * Ls, Y_(Ls)); D_ = lambda h: UP * h
    bar("yp_steel", P0 - D_(.27), P1 - D_(.27), .05, .5); bar("yp_steel", P0 - D_(.02), P1 - D_(.02), .27, .05); bar("yp_steel", P0 - D_(.52), P1 - D_(.52), .27, .05)
    c1 = a_ + e_ * Ls; put("yp_steel", quad(v3(c1 - n_ * .13, Y_(Ls) - .55), v3(c1 + n_ * .13, Y_(Ls) - .55), v3(c1 + n_ * .13 + e_ * .75, Y_(Ls) + .12), v3(c1 - n_ * .13 + e_ * .75, Y_(Ls) + .12))); put("yp_steel", quad(v3(c1 - n_ * .13 + e_ * .75, Y_(Ls) + .12), v3(c1 + n_ * .13 + e_ * .75, Y_(Ls) + .12), v3(c1 + n_ * .13, Y_(Ls) - .55), v3(c1 - n_ * .13, Y_(Ls) - .55)))          # the end cut on a slant, the top flange longer
    for sg in (-1, 1): q_ = [v3(c1 + n_ * .026 * sg, Y_(Ls) - .52), v3(c1 + n_ * .026 * sg + e_ * .75, Y_(Ls) + .1), v3(c1 + n_ * .026 * sg, Y_(Ls))]; put("yp_steel", [q_]); put("yp_steel", [q_[::-1]])
    bar("yp_steel", v3(c1, Y_(Ls) - .02), v3(c1 + e_ * .75, Y_(Ls) + .1), .27, .05)
    sd = {"s": 1, "m": 0, "n": -1}[nm] * (1 if g1(*(GE1 - GE0)) @ n_ > 0 else -1)          # the outer pairs lean in at the foot
    rod("yp_steel", v3(a_ + e_ * 5.2 + n_ * sd * .8, 0), v3(a_ + e_ * 5.0, Y_(5) - .55), .12, 10, .14); rod("yp_steel", v3(a_ + e_ * 6.4 + n_ * sd * .8, 0), v3(a_ + e_ * 12.3, Y_(12.3) - .55), .12, 10, .18)
    for s_ in (5.0, 12.3): bar("yp_steel", v3(a_ + e_ * (s_ - .2), Y_(s_) - .57), v3(a_ + e_ * (s_ + .2), Y_(s_) - .57), .34, .05)
# the ticket box: brown slats up to the roof, its south side leaning with the posts beside it
sa, ma = [(a_, (b_ - a_) / np.linalg.norm(b_ - a_)) for _, a_, b_, *_r in G_ARMS[:2]]; bx = lambda e_, s_: v3(e_[0] + e_[1] * s_, 0)
F0, F1, R0, R1 = bx(ma, 5.35)[[0, 2]], bx(sa, 5.6)[[0, 2]], bx(ma, 1.6)[[0, 2]], bx(sa, 1.9)[[0, 2]]; al = (F1 - F0) / np.linalg.norm(F1 - F0); F0, R0 = F0 + al * .3, R0 + al * .3; TF, BF, TR, BR_ = F1 - al * .35, F1 - al * 1.2, R1 - al * .35, R1 - al * 1.2
Hb = (3.98, 3.42); Hr = (3.7, 3.5)
for (p0, q0, h0), (p1, q1, h1) in (((F0, F0, Hb[0]), (BF, TF, Hb[1])), ((BF, TF, Hb[1]), (BR_, TR, Hr[1])), ((BR_, TR, Hr[1]), (R0, R0, Hr[0])), ((R0, R0, Hr[0]), (F0, F0, Hb[0]))):
    q_ = [v3(p0, 0), v3(p1, 0), v3(q1, h1), v3(q0, h0)]; put("yp_brown", quad(*q_)); put("yp_brown", quad(*q_[::-1])); mid_ = (F0 + F1 + R0 + R1) / 4; o_ = np.array(p0) + np.array(p1) - mid_ * 2; o_ = v3(o_ / np.linalg.norm(o_) * .02, 0)
    for k_ in np.arange(.06, 1, .055): bar("yp_brown_dk", q_[0] + (q_[3] - q_[0]) * k_ + o_, q_[1] + (q_[2] - q_[1]) * k_ + o_, .05, .03)
fo = (F0 - R0) / np.linalg.norm(F0 - R0) * .05; fl_ = lambda x: F0 + al * x + fo
for x0, x1, y0, y1 in ((.5, 1.45, 2.55, 3.3), (3.3, 4.2, 2.45, 3.2)): put("yp_glassdk", quad(v3(fl_(x0), y0), v3(fl_(x1), y0), v3(fl_(x1), y1), v3(fl_(x0), y1))); put("yp_glassdk", quad(v3(fl_(x0), y1), v3(fl_(x1), y1), v3(fl_(x1), y0), v3(fl_(x0), y0)))
for x0, x1 in ((1.3, 2.3), (2.7, 3.7)): put("yp_glassdk", quad(v3(fl_(x0), 1.05), v3(fl_(x1), 1.05), v3(fl_(x1), 2.0), v3(fl_(x0), 2.0))); put("yp_glassdk", quad(v3(fl_(x0), 2.0), v3(fl_(x1), 2.0), v3(fl_(x1), 1.05), v3(fl_(x0), 1.05))); bar("yp_steel", v3(fl_(x0) + fo * 2, 1.0), v3(fl_(x1) + fo * 2, 1.0), .3, .05)

# ================================================================ what hangs on the terraces (September 2022, places read through the solved camera)
def lamp(st, t, y):      # a white flood box on a hooked arm under the roof's front edge
    p = st.at(t, .72); n = -st.dir(t); s_ = np.array([-n[1], n[0]]); rod("yp_white", v3(p, y - .12), v3(p, y - .78), .032, 5); bar("yp_white", v3(p, y - .78), v3(p + n * .3, y - .82), .06); boxy("yp_white", p + n * .3, s_ * .2, n * .12, y - 1.02, y - .76)
for t in (2.3, 5.11, 7.9, 8.88, 12.44, 15.31, 18.25, 21.1, 24.0, 26.9, 29.8, 32.7, 35.6): lamp(TE, t, 9.5)
for st in (TN, TW):
    for t in np.arange(1.45, st.n - 1, 2.9): lamp(st, float(t), 9.5)
LT = lambda st, d, a, b, y0, y1, nm, dn=0.0, out=False: sign(nm, *((st.at(b, d), st.at(a, d)) if out else (st.at(a, d), st.at(b, d))), y0, y1)
for a, b in ((2.61, 4.04), (4.9, 6.28), (13.23, 14.63), (15.7, 17.13), (18.5, 19.9)):
    m = [a, (a + b) / 2, b]; wall("yp_black", FR.at(np.array([a, b]), 1.13), 1.12, 2.02); LT(FR, 1.09, a, b, 1.12, 2.02, "front")
for t in (3.09, 4.99, 6.59, 7.91, 9.46, 11.68, 13.12, 16.46, 17.87): h = .3 / float(TE.bay(t, 1.1)); wall("yp_white", FR.at(np.array([t - h, t + h]), 1.12), 2.12, 2.5)
for t in (9.75, 11.12): h = .4 / float(TE.bay(t, .4)); wall("yp_white", FR.at(np.array([t - h, t + h]), .0), 1.42, 1.86)
def onwall(P):
    """where P sits along the back wall of the east stand (metres along it, corner by corner), and back again"""
    W = np.asarray(BK.p, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(W, axis=0), axis=1))]; best = None
    for k in range(len(W) - 1):
        u = (W[k + 1] - W[k]) / (L[k + 1] - L[k]); m = float(np.clip((P - W[k]) @ u, 0, L[k + 1] - L[k])); q = np.linalg.norm(W[k] + u * m - P); best = (q, L[k] + m) if best is None or q < best[0] else best
    return best[1], W, L
for a, b in ((8.18, 9.56), (9.59, 10.95), (10.98, 12.32)):      # flat on the back wall, round its corner where it has one, so nothing hangs over the last row's heads
    (s0, W, L), s1 = onwall(BK.at(a, 10.35)), onwall(BK.at(b, 10.35))[0]; c = np.array([s0, *[x for x in L if s0 + .05 < x < s1 - .05], s1]); u0, v0, u1, v1 = SG.RECT["tas"]
    Q = np.stack([np.interp(c, L, W[:, i]) for i in (0, 1)], 1); f = (c - s0) / (s1 - s0)
    for k in range(len(c) - 1):
        e = Q[k + 1] - Q[k]; n = np.array([-e[1], e[0]]) / np.linalg.norm(e); n = n if n @ -np.array(TE.dir((a + b) / 2)) > 0 else -n; A, B = Q[k] + n * .03, Q[k + 1] + n * .03
        face("yp_signs", A, B, 6.09, 7.99, ((u0 + (u1 - u0) * f[k], v0), (u0 + (u1 - u0) * f[k + 1], v1)), None); [bar("yp_steel_dk", v3(A, y), v3(B, y), .05) for y in (6.09, 7.99)]
        if k == 0: bar("yp_steel_dk", v3(A, 6.09), v3(A, 7.99), .05)
        if k == len(c) - 2: bar("yp_steel_dk", v3(B, 6.09), v3(B, 7.99), .05)
for t in (3.89, 6.91, 12.78, 15.82, 17.07, 18.33): h = .16 / float(TE.bay(t, 10)); wall("yp_white", BK.at(np.array([t - h, t + h]), 10.24), 5.55, 5.98)
z = np.array([7.93, 8.13]); wall("yp_steel_dk", BK.at(z, 10.31), 4.87, 7.0); [bar("yp_steel", BK.P(t, 10.29, 4.82), BK.P(t, 10.29, 6.95), .09) for t in z]; bar("yp_steel", BK.P(z[0], 10.29, 6.93), BK.P(z[1], 10.29, 6.93), .09)
for L_, t0, t1 in ((EN, EN0, 9.93), (ES, GR0, ES1)): rail("yp_galv", L_.P(np.array([t0 + .1, t1 - .1]), 10.325, 4.87), .72, (1.0,), 1.7, .03)
# the board on the roof's edge, its frame, and the guard rail beside it; the same board on the south stand's outside
A, B = TE.at(9.83, .62), TE.at(12.2, .62); n = TE.dir(11.0); sign("utas", A, B, 8.2, 10.64); wall("yp_black", np.stack([A, B]) + n * .05, 8.2, 10.64); boxy("yp_black", (A + B) / 2 + n * .1, (B - A) / 2, n * .06, 8.2, 10.64)
for f in (.12, .5, .88): p = A + (B - A) * f + n * .16; bar("yp_white", v3(p, 10.3), v3(p + n * 1.6, 9.6), .08); bar("yp_white", v3(p, 9.1), v3(p + n * .5, 9.45), .1)
rail("yp_white", TE.P(TE.line(8.3, 9.8), 1.3, 9.66), .75, (1.0, .5), 1.4, .05); rail("yp_white", TE.P(TE.line(12.2, 12.7), 1.3, 9.66), .75, (1.0, .5), 1.4, .05)
D_ = 20.35; A, B = TE.at(34.2, D_), TE.at(32.73, D_); sign("utas", A, B, 3.66, 5.18); wall("yp_black", np.stack([A, B]) - TE.dir(33.5) * .05, 3.66, 5.18)
a, b = SG_WS; n = WE.dir(10.28); sign("west", a - n * .03, b - n * .03, 14.0, 14.95)
# the two white boxes on the south-east wall's foot are building-site things: left out

# ================================================================ the neighbours behind the eastern stand (2022 photos through the solved camera; World Imagery for the plan; River's Edge as finished in 2023)
G_ALL, G = G, {}
def nbs():
    # The Workshop: eight saw teeth, each roof sheet rising south to a glazed upright
    A, B = np.array((100.2, 43.8)), np.array((86.2, 118.2)); L = float(np.linalg.norm(B - A)); u = (B - A) / L; e = np.array((32.0, 6.35)); e_ = e / np.linalg.norm(e); W = 32.4; cuts = [1.4, 12.1, 21.2, 30.1, 39.1, 48.6, 58.4, 68.3, L]; lo, hi = 12.7, 16.3
    P = lambda s_, w: A + u * s_ + e_ * w
    strip("nb_saw_roof", v3(np.stack([P(-.1, -.2), P(1.4, -.2)]), lo), v3(np.stack([P(-.1, W), P(1.4, W)]), lo))
    for i, (a, b) in enumerate(zip(cuts[:-1], cuts[1:])):
        o = .45; put("nb_saw_roof", quad(v3(P(a, -.5), lo + .1), v3(P(b + o, -.5), hi + .1 + o * (hi - lo) / (b - a)), v3(P(b + o, W + .3), hi + .1 + o * (hi - lo) / (b - a)), v3(P(a, W + .3), lo + .1)))
        bar("nb_paint_white", v3(P(a, -.5), lo), v3(P(b + o, -.5), hi + o * .35), .1, .2); bar("nb_paint_white", v3(P(b + o, -.5), hi + .13), v3(P(b + o, W + .3), hi + .13), .1, .2)
        for w in (0, W): put("nb_saw_wall", [[v3(P(a, w), lo), v3(P(b, w), hi), v3(P(b, w), lo)]]); m = (a + b) / 2; bar("nb_saw_seam", v3(P(m, w - .02 if not w else w + .02), lo), v3(P(m, w - .02 if not w else w + .02), (lo + hi) / 2), .04); bar("nb_saw_seam", v3(P(m, w - .02 if not w else w + .02), lo), v3(P(b, w - .02 if not w else w + .02), hi - .1), .04)
        wall("nb_glass_blue", np.stack([P(b, .4), P(b, W - .4)]), lo + .7, hi - .15); wall("nb_saw_wall", np.stack([P(b, 0), P(b, W)]), lo, lo + .7)
        for w in np.arange(.4, W, 1.6): bar("nb_paint_white", v3(P(b + .03, w), lo + .7), v3(P(b + .03, w), hi - .15), .07)
    a, b = cuts[1:3]; f = lambda s_: lo + .22 + (s_ - a) / (b - a) * (hi - lo); put("nb_panels", quad(v3(P(a + 3.2, 1.0), f(a + 3.2)), v3(P(a + 6.8, 1.0), f(a + 6.8)), v3(P(a + 6.8, W - 2), f(a + 6.8)), v3(P(a + 3.2, W - 2), f(a + 3.2))))
    # River's Edge: pale folded aluminium from a brick base to a level top that falls away at the south, a white roof with a glazed well
    R = np.array([(151.8, 57.8), (181.7, 96.9), (172.4, 100.2), (173.6, 103.1), (165.0, 106.0), (166.1, 108.4), (158.9, 110.7), (159.7, 113.4), (152.4, 115.4), (153.0, 118.2), (138.9, 122.7), (130.2, 129.1), (126.7, 118.4), (151.8, 57.8)])
    top = [22.5, 21.4, 20.6, 20.6, 20.4, 20.4, 20.2, 20.2, 20.0, 20.0, 19.8, 19.8, 20.3, 22.5]; base = 3.6
    for i in range(len(R) - 1):
        a, b = R[i], R[i + 1]; L = float(np.linalg.norm(b - a)); d = (b - a) / L; n = np.array([d[1], -d[0]]); n *= np.sign(n @ ((a + b) / 2 - np.array((153.0, 97.0)))); yt = (lambda s_: np.interp(s_, [0, L], [top[i], top[i + 1]])) if i != 12 else (lambda s_: np.interp(L - s_, [0, 48.5, L], [22.5, 22.5, 20.3]))
        k_ = max(1, int(round(L / .82))); q = []
        for j in range(k_):
            for f, o in ((0, 0), (.42, 0), (.55, -.2), (.87, -.2)): q.append(((j + f) * L / k_, o))
        q.append((L, 0)); S_ = np.array([x[0] for x in q]); X = a + d * S_[:, None] + n * np.array([x[1] for x in q])[:, None]; yy = np.array([float(yt(s_)) for s_ in S_]); lo_ = base
        if i == 11: lo_ = base; yy[:] = 8.6
        strip("nb_alu", v3(X, yy), v3(X, lo_)); wall("nb_brick_red", np.stack([a, b]) - n * .3, -.2, base); wall("nb_alu_edge", np.stack([a, b]) - n * .32, 8.6 if i == 11 else 17, 19.0)
        bars("nb_alu_edge", v3(a + d * S_[[0, -1]][:, None], yy[[0, -1]] + .06) if i not in (11, 12) else (v3(a + d * np.array([0, L - 48.5, L])[:, None], np.array([20.3, 22.5, 22.5]) + .06) if i == 12 else v3(np.stack([a, b]), 8.6)), .5, .2); strip("nb_alu_edge", v3(np.stack([a, b]), base), v3(np.stack([a, b]) - n * .35, base))
    a, b = R[11], R[12]; d = (b - a) / np.linalg.norm(b - a); n = np.array([d[1], -d[0]]); n *= np.sign(n @ (a - np.array((153.0, 97.0)))); L = float(np.linalg.norm(b - a)); C = [a - n * .2, a + n * 1.0, b + n * 1.0, b - n * .2]     # the window box at the south corner
    for i in range(3): wall("nb_boxgrey", np.stack([C[i], C[i + 1]]), 8.6, 19.9)
    strip("nb_boxgrey", v3(np.stack([C[0], C[3]]), 19.9), v3(np.stack([C[1], C[2]]), 19.9)); strip("nb_boxgrey", v3(np.stack([C[0], C[3]]), 8.6), v3(np.stack([C[1], C[2]]), 8.6))
    for s0_ in (.7, L / 2 + .2):
        for y0, y1 in ((9.3, 13.6), (14.6, 19.0)):
            p0, p1 = a + d * s0_ + n * 1.03, a + d * (s0_ + L / 2 - .9) + n * 1.03; wall("nb_glass_blue", np.stack([p0, p1]), y0, y1); [bar("nb_boxgrey", v3(p, y0), v3(p, y1), .1) for p in (p0, (p0 + p1) / 2, p1)]; bar("nb_boxgrey", v3(p0, (y0 + y1) / 2), v3(p1, (y0 + y1) / 2), .1)
    a, b = R[0], R[12]; d = (b - a) / np.linalg.norm(b - a); n = np.array([d[1], -d[0]]); n *= np.sign(n @ (a - np.array((153.0, 97.0)) + d * 30)); wall("nb_glass_blue", np.stack([a + d * 8.2 + n * .08, a + d * 12.8 + n * .08]), 13.2, 17.0); wall("nb_glass_blue", np.stack([a + d * 8.2 + n * .08, a + d * 12.8 + n * .08]), 9.0, 12.4)
    C = (153.2, 94.0); r_ = 19.3; put("nb_white_roof", [[v3(C, r_), v3(R[i], r_ - .1), v3(R[i + 1], r_ - .1)] for i in range(len(R) - 1)]); W3 = np.array([(153.3, 82.7), (162.8, 94.3), (143.6, 108.0)]); put("nb_panels", [[v3(p, r_ + .5) for p in W3]])
    for i in range(3): bar("nb_alu_edge", v3(W3[i], r_ + .45), v3(W3[(i + 1) % 3], r_ + .45), .3, .8)
    for f in np.linspace(.1, .9, 9): bar("nb_alu_edge", v3(W3[0] + (W3[1] - W3[0]) * f, r_ + .55), v3(W3[2] + (W3[1] - W3[2]) * f, r_ + .55), .08)
    boxy("nb_boxgrey", (152.0, 76.0), (2.9, 1.2), (-2.4, 5.6), r_, r_ + 1.2)
nbs(); G_NB, G = G, G_ALL

# ================================================================ in front of the ground: what stands before Gate 1 (2022_09) and the old York Park gate (2022_08), each camera solved
def shot(cam, H=1440, W=1920):
    p = [float(x) for x in cam.split(",")]; o = np.array(p[:3]); f = np.array(p[3:6]) - o; f /= np.linalg.norm(f); r = np.cross(f, UP); r /= np.linalg.norm(r); u = np.cross(r, f); a = math.radians(p[7]); r, u = r * math.cos(a) + u * math.sin(a), u * math.cos(a) - r * math.sin(a); F = H / 2 / math.tan(math.radians(p[6] / 2))
    return o, lambda x, y: f * F + r * (x - W / 2) - u * (y - H / 2), f
O9, D9, F9 = shot("-149.494,1.675,-41.724,-116.488,8.537,-20.195,52.2345,-0.8735"); LAND = -.04
def gnd(x, y): d = D9(x, y); return (O9 + d * ((LAND - O9[1]) / d[1]))[[0, 2]]
def limb(mat, P, R, n, uv=1.0, knots=0.0, rng=None):
    """a tapering limb along P (m, 3), R its radius at each point, n sides"""
    P = np.asarray(P, float); R = np.asarray(R, float); T_ = np.gradient(P, axis=0); T_ /= np.maximum(np.linalg.norm(T_, axis=1, keepdims=True), 1e-9); a = np.cross(T_, [.31, .11, .94]); a /= np.linalg.norm(a, axis=1, keepdims=True); b = np.cross(T_, a); q = np.linspace(0, 2 * np.pi, n + 1)
    w = np.ones((len(P), n + 1)) if not knots else 1 + knots * np.interp(q, np.linspace(0, 2 * np.pi, 9), np.r_[(w0 := rng.uniform(-1, 1, 8)), w0[0]]) * np.ones((len(P), 1)) + knots * .6 * np.c_[(w1 := rng.uniform(-1, 1, (len(P), n))), w1[:, :1]]
    ring = P[:, None] + (a[:, None] * np.cos(q)[None, :, None] + b[:, None] * np.sin(q)[None, :, None]) * (R[:, None] * w)[..., None]; s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; U_ = np.broadcast_to(q / (2 * np.pi) * max(1, round(2 * np.pi * R[0] / .8)), w.shape); V_ = np.broadcast_to(s[:, None] / .8, w.shape); g = np.stack([U_, V_], -1)
    A_, B_, C_, E_ = (lambda M: (M[:-1, :-1], M[:-1, 1:], M[1:, 1:], M[1:, :-1]))(ring); a_, b_, c_, e_ = (lambda M: (M[:-1, :-1], M[:-1, 1:], M[1:, 1:], M[1:, :-1]))(g)
    put(mat, np.concatenate([np.stack([A_, B_, C_], 2).reshape(-1, 3, 3), np.stack([A_, C_, E_], 2).reshape(-1, 3, 3)]), np.concatenate([np.stack([a_, b_, c_], 2).reshape(-1, 3, 2), np.stack([a_, c_, e_], 2).reshape(-1, 3, 2)]))
def spline(P, n):
    P = np.asarray(P, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, :3], axis=0), axis=1))]; t = np.linspace(0, s[-1], n); M = np.gradient(P, s, axis=0); i = np.clip(np.searchsorted(s, t, "right") - 1, 0, len(s) - 2); h = (s[i + 1] - s[i])[:, None]; x = ((t - s[i]) / h[:, 0])[:, None]
    return (2 * x ** 3 - 3 * x ** 2 + 1) * P[i] + (x ** 3 - 2 * x ** 2 + x) * h * M[i] + (3 * x ** 2 - 2 * x ** 3) * P[i + 1] + (x ** 3 - x ** 2) * h * M[i + 1]
def cards(mat, C_, rng, wide=.95, cross=True):
    """cut-out sprays [(foot, way, length, which quarter of the sheet)], each a card or two crossed ones along its way"""
    p = np.array([c[0] for c in C_]); d = np.array([c[1] for c in C_]); d /= np.linalg.norm(d, axis=1, keepdims=True); L = np.array([c[2] for c in C_])[:, None]; q = np.array([c[3] for c in C_]); h = np.cross(d, rng.normal(size=d.shape)); h /= np.linalg.norm(h, axis=1, keepdims=True); g = np.cross(d, h); u0, v0 = (q % 2) * .5, (q // 2) * .5
    for w in (h, g) if cross else (h,):
        f = np.where(rng.random(len(q)) < .5, 1, -1)[:, None]; w = w * f * L * wide / 2; A_, B_, C2, D_ = p - w, p + d * L - w, p + d * L + w, p + w; t = [np.stack([u0 + a * .5, v0 + b_ * .5], 1) for a, b_ in ((.004, .996), (.996, .996), (.996, .004), (.004, .004))]
        put(mat, np.concatenate([np.stack([A_, B_, C2], 1), np.stack([A_, C2, D_], 1)]), np.concatenate([np.stack([t[0], t[1], t[2]], 1), np.stack([t[0], t[2], t[3]], 1)]))
def outline(cam, E):
    """True for a place the photo's camera sees above its line E of picture points (x, y): how low the twigs hang in it; places out of the picture count too"""
    o, d_, f = shot(cam); c = d_(960, 720); F = float(np.linalg.norm(c)); r = (d_(1960, 720) - c) / 1000; u = (c - d_(960, 1720)) / 1000; ex, ey = np.array(E, float).T
    def ok(p):
        q = np.asarray(p) - o; z = q @ f
        if z < .5: return True
        x, y = 960 + (q @ r) / z * F, 720 - (q @ u) / z * F; return bool(x < -40 or y < -40 or y < np.interp(x, ex, ey))
    return ok
def twigs(L_, rng, droop=.25, dens=1.0, cell=(0, 1), fill=0.0, keep=None):
    """boughs grown off the limbs L_ [(P, R)], one every half metre or so, and the sprays of fine twigs on them (SG.sprays)"""
    SP = []
    def bough(p, d, L, r):
        n = 6; Q_ = [p]; dd = d.copy()
        for i in range(n): dd = dd + rng.normal(size=3) * .24 + UP * (.20 if i < n / 2 else -droop); dd /= np.linalg.norm(dd); Q_.append(Q_[-1] + dd * L / n)
        Q_ = np.array(Q_)
        if keep and not (keep(Q_[-1]) and keep(Q_[3])): return
        limb("yp_bark" if r > .035 else "yp_twig", Q_, np.linspace(r, .006, n + 1), 4 if r > .028 else 3); s = np.linalg.norm(np.diff(Q_, axis=0), axis=1).sum(); x = .12 * s + rng.uniform(0, .2)
        while x < s:
            f = x / s * n; i = min(int(f), n - 1); pp = Q_[i] + (Q_[i + 1] - Q_[i]) * (f - i); t = Q_[i + 1] - Q_[i]; t /= np.linalg.norm(t); h = rng.normal(size=3); h -= t * (h @ t); h /= np.linalg.norm(h); a = rng.uniform(.5, 1.05); SP.append((pp, t * math.cos(a) + h * math.sin(a) - UP * droop * .3, (.6 + .85 * (1 - x / s)) * rng.uniform(.75, 1.25), rng.choice(cell))); x += .36 / dens * rng.uniform(.6, 1.4)
        SP.append((Q_[-1] - (Q_[-1] - Q_[-2]) * .2, Q_[-1] - Q_[-2], rng.uniform(.7, 1.1), rng.choice(cell)))
    for P, R in L_:
        P, R = np.asarray(P), np.asarray(R); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; x = .2 * s[-1] + rng.uniform(0, .68 / dens)
        while x < s[-1]:
            at = lambda q: np.array([np.interp(q, s, P[:, i]) for i in range(3)]); t = at(min(x + .15, s[-1])) - at(max(x - .15, 0)); t /= np.linalg.norm(t) + 1e-9; h = rng.normal(size=3); h -= t * (h @ t); h /= np.linalg.norm(h); a = rng.uniform(.6, 1.15); left = 1 - x / s[-1]; bough(at(x), t * math.cos(a) + h * math.sin(a), (1.2 + 2.6 * left) * rng.uniform(.65, 1.25), min(.5 * float(np.interp(x, s, R)), .06)); x += .68 / dens * rng.uniform(.6, 1.4)
        e = P[-1] - P[-3]; bough(P[-1], e / np.linalg.norm(e), 1.6, float(R[-1]))
    if keep: SP = [c for c in SP if keep(c[0] + np.asarray(c[1]) / np.linalg.norm(c[1]) * c[2] * .8)]
    cards("yp_spray", SP, rng); BO = []
    for P, R in L_ if fill else ():      # further boughs, drawn whole, so the crown is as thick with twigs as the photos have it
        P = np.asarray(P); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
        for q in np.arange(.22 * s[-1] + rng.uniform(0, .55 / fill), s[-1], .55 / fill): f = np.array([np.interp(q, s, P[:, i]) for i in range(3)]); t = np.array([np.interp(min(q + .3, s[-1]), s, P[:, i]) - np.interp(q - .3, s, P[:, i]) for i in range(3)]); t /= np.linalg.norm(t); h = rng.normal(size=3); h[1] -= droop; h -= t * (h @ t); h /= np.linalg.norm(h); w = rng.uniform(.5, 1.35); BO.append((f, t * math.cos(w) + h * math.sin(w), rng.uniform(2.2, 4.2) * (1.1 - .45 * q / s[-1]), int(rng.integers(4))))
    if keep: BO = [c for c in BO if keep(c[0] + np.asarray(c[1]) / np.linalg.norm(c[1]) * c[2]) and keep(c[0] + np.asarray(c[1]) / np.linalg.norm(c[1]) * c[2] * .5)]
    if BO: cards("yp_bough", BO, rng, .9, False)
def bare(x, z, H, R, rng, up=False):
    """a street tree in winter: its trunk, seven or eight limbs and boughs of twigs along them; up: a Lombardy poplar, every limb close to the trunk"""
    low = (.10 if up else .17) * H; r0 = .012 * H + .08; Y = np.array([LAND, .5, low, low + .22 * H]); tr = np.c_[x + rng.normal(0, .06, 4).cumsum() * .6, Y, z + rng.normal(0, .06, 4).cumsum() * .6]; tr[1, [0, 2]] = tr[0, [0, 2]]; limb("yp_bark", tr, r0 * np.array([1.35, 1.0, .92, .5]), 7, rng=rng); BO = []; n = 17 if up else max(6, min(9, int(R + 1.5)))
    for i in range(n):
        f = i / (n - 1); a = i * 2.39996 + rng.uniform(-.3, .3); h = np.array([math.cos(a), math.sin(a)]); out = R * ((.55 + .3 * (1 - f)) if up else (.80 - .62 * f)) * rng.uniform(.85, 1.1); y0 = low * (.8 + .5 * f) if up else low * (.85 + .55 * f); top = H * ((.55 + .38 * f) if up else (.50 + .36 * f)) * rng.uniform(.94, 1.04); q = np.linspace(0, 1, 6)
        b0 = [float(np.interp(y0, Y, tr[:, c])) for c in (0, 2)]; P = np.c_[b0[0] + h[0] * out * q ** (.7 if up else 1.2), y0 + (top - y0) * (1 - (1 - q) ** (1.1 if up else 1.7)), b0[1] + h[1] * out * q ** (.7 if up else 1.2)]; P[1:-1] += rng.normal(0, (.006 if up else .018) * H, (4, 3)); r_ = r0 * (.55 - .1 * f) * (1 - q) ** .8 + .02; limb("yp_bark", P, r_, 5, rng=rng); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; LB = (.17 if up else .27) * H
        for x_ in np.r_[np.arange(.24, .97, .045 if up else .055) * s[-1], s[-1] * .97]:
            at = lambda v: np.array([np.interp(v, s, P[:, k]) for k in range(3)]); t = at(min(x_ + .3, s[-1])) - at(max(x_ - .3, 0)); t /= np.linalg.norm(t); g = rng.normal(size=3) + np.r_[h[0], 0, h[1]] * .5; g -= t * (g @ t); g /= np.linalg.norm(g); w = rng.uniform(.25, .5) if up else rng.uniform(.45, 1.0) * (.35 if x_ > .95 * s[-1] else 1); BO.append((at(x_), t * math.cos(w) + g * math.sin(w), LB * (1.15 - .5 * x_ / s[-1]) * rng.uniform(.8, 1.2), int(rng.integers(4))))
    cards("yp_bough", BO, rng, .9, False)
def elm(x, z, H, R, seed, low=2.6, n=8, more=(), dens=1.0, mr=.17, md=None, tr0=None, **kw):
    """a bare street elm: a short trunk that breaks into long limbs, up and out"""
    rng = np.random.default_rng(seed); r0 = tr0 or .034 * H + .02; Y = np.array([LAND, .3, .9, 1.8, low, low + 1.4, low + 3]); tr = np.c_[x + rng.normal(0, .05, 7).cumsum() * .5, Y, z + rng.normal(0, .05, 7).cumsum() * .5]; tr[0, [0, 2]] = tr[1, [0, 2]] = x, z; Rr = r0 * np.array([1.45, 1.15, 1.0, .95, .96, .72, .45]); limb("yp_bark", tr, Rr, 14, knots=.04, rng=rng); L_ = []
    for i in range(n):
        a = i * 2.39996 + rng.uniform(-.25, .25); f = i / (n - 1); y0 = low - .3 + f * 2.6; e = [.55, 1.25][0] * (1 - f) + 1.3 * f; out = R * (.98 - .72 * f) * rng.uniform(.85, 1.05); top = low + 3.2 + (H - low - 3.2) * (.35 + .65 * f) * rng.uniform(.9, 1.05); q = np.linspace(0, 1, 7); h = np.array([math.cos(a), math.sin(a)]); p0 = [float(np.interp(y0, Y, tr[:, c])) for c in (0, 2)]
        P = np.c_[p0[0] + h[0] * out * q ** (1.15 if f < .5 else 1.4), y0 + (top - y0) * (1 - (1 - q) ** 1.7), p0[1] + h[1] * out * q ** (1.15 if f < .5 else 1.4)]; P[1:-1] += rng.normal(0, .22, (5, 3)); P = spline(P, 12); r_ = r0 * (.62 - .12 * f) * (1 - np.linspace(0, 1, 12)) ** .8 + .018; limb("yp_bark", P, r_, 8, knots=.03, rng=rng); L_.append((P, r_))
    N_ = []
    for M_ in more: P = spline(np.r_[[np.array([np.interp(M_[0][1], Y, tr[:, 0]), M_[0][1], np.interp(M_[0][1], Y, tr[:, 2])])], M_[1:]], 13); r_ = mr * (1 - np.linspace(0, 1, 13)) ** .8 + .01; limb("yp_bark", P, r_, 7, knots=.03, rng=rng); (N_ if md else L_).append((P, r_))
    twigs(L_, rng, dens=dens, **kw)
    if md: twigs(N_, rng, dens=md, **kw)
# the great elm by the ticket box: its limbs as the photo draws them (picture point, thickness there), each let run a little nearer or further than the trunk; more behind and in front
TG = gnd(372, 1112); TG = TG + (TG - O9[[0, 2]]) / np.linalg.norm(TG - O9[[0, 2]]) * .8; HF = F9[[0, 2]] / np.linalg.norm(F9[[0, 2]])
def traced(rows, dz=0.0, n=14):
    """picture points (x, y, thickness) to places: on the upright sheet through the trunk, dz metres further at the far end"""
    q = np.asarray(rows, float); L = np.r_[0, np.cumsum(np.hypot(*np.diff(q[:, :2], axis=0).T))]; L /= L[-1]; o = []
    for (x, y, w), l in zip(q, L): d = D9(x, y); kk = ((TG - O9[[0, 2]]) @ HF + dz * l ** 1.2) / (d[[0, 2]] @ HF); o.append(np.r_[O9 + d * kk, w / 2 * kk])
    o = spline(np.array(o), n); return o[:, :3], np.maximum(o[:, 3], .012)
rg = np.random.default_rng(9); GL = []
P, R = traced([(372, 1118, 150), (370, 1085, 137), (366, 1000, 124), (363, 900, 130), (368, 800, 140), (374, 735, 142), (376, 680, 120)], 0, 12); P[0, 1] = LAND - .05; limb("yp_bark", P, R, 20, knots=.035, rng=rg)
for rows, dz in (([(352, 760, 96), (344, 640, 78), (334, 520, 64), (334, 420, 58), (346, 300, 56), (357, 200, 58), (374, 100, 48), (379, 0, 42), (386, -120, 28), (380, -260, 12)], -.6), ([(398, 770, 100), (402, 660, 76), (424, 540, 62), (447, 430, 56), (482, 345, 50), (512, 318, 44), (532, 262, 38), (521, 180, 33), (538, 90, 28), (536, 30, 22), (556, -70, 16), (548, -190, 7)], 1.6),
        ([(424, 660, 60), (455, 560, 47), (520, 482, 43), (590, 412, 41), (650, 368, 38), (700, 308, 32), (760, 268, 28), (830, 216, 26), (900, 181, 24), (960, 156, 20), (1040, 130, 16), (1110, 92, 13), (1200, 72, 9), (1236, 8, 5)], -3.2), ([(905, 180, 18), (925, 130, 17), (940, 95, 15), (985, 58, 11), (1050, 4, 8), (1100, -70, 4)], .5), ([(938, 98, 13), (925, 58, 10), (910, -8, 7), (905, -80, 4)], .8),
        ([(528, 256, 28), (580, 190, 24), (615, 130, 22), (650, 90, 19), (700, 55, 16), (760, 25, 13), (830, 12, 10), (892, 32, 5)], 3.0), ([(618, 120, 9), (660, 109, 9), (720, 126, 8), (760, 162, 6), (802, 198, 4)], .8), ([(312, 285, 27), (285, 250, 27), (230, 205, 24), (170, 174, 22), (110, 140, 20), (60, 92, 17), (0, 60, 14), (-90, 26, 9), (-180, 10, 4)], 2.2),
        ([(306, 440, 26), (260, 370, 24), (210, 310, 20), (150, 265, 18), (115, 240, 17), (100, 215, 16), (60, 195, 14), (0, 165, 11), (-80, 148, 7), (-160, 150, 4)], -2.6), ([(312, 745, 28), (272, 690, 22), (240, 622, 20), (200, 577, 18), (150, 566, 17), (90, 580, 14), (40, 574, 12), (-20, 588, 9), (-100, 610, 4)], -1.4), ([(98, 588, 9), (50, 610, 8), (0, 632, 6), (-60, 655, 4)], -.5),
        ([(346, 125, 24), (330, 70, 23), (300, 30, 21), (250, 0, 18), (196, -50, 13), (120, -130, 5)], -2.4), ([(312, 172, 14), (268, 146, 13), (228, 140, 12), (150, 118, 9), (90, 60, 7), (40, 18, 4)], -1.4), ([(462, 318, 11), (416, 355, 10), (380, 402, 8), (369, 470, 6), (378, 484, 4)], -.9), ([(520, 350, 9), (532, 382, 8), (540, 432, 4)], .5), ([(470, 335, 22), (478, 280, 18)], -.2)):
    P, R = traced(rows, dz, 16 if len(rows) > 7 else 9 if len(rows) > 2 else 3); limb("yp_bark", P, R, 10 if rows[0][2] > 50 else 7, knots=.035, rng=rg); GL.append((P, R))
for y0, ou, up, a in ((4.6, 7.6, 5.5, .5), (5.6, 6.4, 7.6, -.35), (4.9, 7.2, 6.2, 3.35), (6.2, 5.6, 8.6, 2.75), (7.0, 3.6, 9.6, 1.9), (7.4, 3.2, 9.4, -1.2)):       # the limbs on the far and near side, their run by the crown's round plan in the aerials
    h = HF * math.cos(a) + np.array([-HF[1], HF[0]]) * math.sin(a); q = np.linspace(0, 1, 7); P = np.c_[TG[0] + h[0] * ou * q ** 1.2, y0 + up * (1 - (1 - q) ** 1.6), TG[1] + h[1] * ou * q ** 1.2]; P[1:-1] += rg.normal(0, .2, (5, 3)); P = spline(P, 12); R = .34 * (1 - np.linspace(0, 1, 12)) ** .8 + .018; limb("yp_bark", P, R, 8, knots=.03, rng=rg); GL.append((P, R))
twigs(GL, rg, droop=.22, dens=1.0, fill=.35)
O8, D8, F8 = shot("-127.501,1.615,54.019,-99.955,9.522,45.148,50.828,-0.760"); at_ = lambda s_, x, y, m: (lambda d: s_[0] + d / np.linalg.norm(d) * m)(s_[1](x, y))      # m metres out along the picture point's ray
S8, S9 = (O8, D8), (O9, D9)
elm(-146.5, -26.0, 17.0, 9.6, 31, low=4.4, dens=.8, md=1.25, fill=1.0, more=[[(0, 6.2, 0), at_(S9, 1980, 300, 13), at_(S9, 1700, 180, 13), at_(S9, 1450, 110, 13.5), at_(S9, 1230, 60, 14)], [(0, 5.2, 0), at_(S9, 2000, 560, 12), at_(S9, 1780, 470, 12), at_(S9, 1560, 420, 12.5), at_(S9, 1400, 330, 13)], [(0, 7.0, 0), at_(S9, 1960, 60, 12), at_(S9, 1700, -60, 12.5), at_(S9, 1400, -120, 13)]])
elm(-127.0, 43.0, 16.5, 9.6, 12, keep=outline("-127.501,1.615,54.019,-99.955,9.522,45.148,50.828,-0.760", [(0, 790), (60, 770), (150, 640), (200, 540), (260, 455), (310, 455), (400, 420), (500, 400), (560, 340), (590, 230), (640, 140), (690, 90), (700, -40)]), low=4.6, dens=.7, cell=(2, 3), mr=.055, md=1.5, fill=.7, more=[[(0, 6.9, 0), at_(S8, -450, 40, 7.2), at_(S8, -60, 60, 6.4), at_(S8, 210, 60, 6.6), at_(S8, 430, -40, 6.8)], [(0, 6.2, 0), at_(S8, -460, 330, 6.6), at_(S8, -120, 480, 6.0), at_(S8, 80, 560, 6.0)], [(0, 6.4, 0), at_(S8, -480, 120, 9), at_(S8, -100, 260, 8.6), at_(S8, 150, 300, 8.8), at_(S8, 330, 330, 9)], [(0, 6.6, 0), at_(S8, -500, -60, 8), at_(S8, -120, 150, 7), at_(S8, 130, 130, 7), at_(S8, 420, 90, 7.4)], [(0, 7.2, 0), at_(S8, -500, -250, 8.5), at_(S8, -60, -60, 8), at_(S8, 260, -40, 8), at_(S8, 520, 20, 8.4)], [(0, 5.6, 0), at_(S8, -480, 160, 7.5), at_(S8, -160, 330, 6.6), at_(S8, 60, 400, 6.6)]])
elm(-97.0, 92.0, 18.4, 8.4, 5, low=2.7, n=11, dens=.62, fill=2.6, droop=.34, tr0=.5, mr=.2, more=[[(0, 3.6 + .35 * i, 0)] + [np.array([-97 + math.cos(1.2566 * i + .5) * r_, 3.6 + .35 * i + h_ + .4 * (i % 2), 92 + math.sin(1.2566 * i + .5) * r_]) for r_, h_ in ((2.4, 1.7), (4.8, 3.0), (7.2, 3.2 + .7 * (i % 3)))] for i in range(5)])      # the bare tree in the yard past the south end (2022_02), its trunk where the 2025 aerial has it
elm(-129.5, -10.5, 20.0, 10.0, 44, low=5.2, n=9, dens=.34, cell=(2, 3), tr0=.78, fill=1.5)      # the old plane tree behind the pepper tree (2022_09)
def pepper(LM, blobs, rng):
    """a pepper tree: dark limbs LM [(P, R)], and its fine leaves hanging in strands about the places blobs [(centre, half width, half height, how many)]"""
    for P, R in LM: limb("yp_barkdk", P, R, 9 if R[0] > .3 else 6, knots=.06, rng=rng)
    A_ = np.concatenate([P[len(P) // 3:] for P, _ in LM]); C_ = []
    for c, w, h, n in blobs:
        for i in range(n):
            g = rng.normal(size=3); g *= rng.uniform(.25, 1) ** .5 / np.linalg.norm(g); f = np.asarray(c) + g * (w, h, w); L = rng.uniform(.75, 1.5); f[1] = max(f[1] + .5 * L, L + .5); d = np.array([rng.normal(0, .5), -1, rng.normal(0, .5)]); C_.append((f, d, L, int(rng.integers(4))))
            if i % 3 == 0: q = A_[np.argmin(np.linalg.norm(A_ - f - (0, -.6, 0), axis=1))]; m = (q + f) / 2 + (0, .12 * np.linalg.norm(f - q), 0); limb("yp_barkdk", [q, m, f], [.035, .022, .008], 3)
    cards("yp_pepper", C_, rng)
# the pepper tree left of Gate 1's board, its limbs as the photo draws them (picture point, thickness there, metres off)
rp = np.random.default_rng(21); PP = []
for rows in ([(1650, 1088, 104, 27.4), (1646, 1062, 74, 27.4), (1636, 1010, 60, 27.4), (1626, 960, 66, 27.4), (1622, 915, 58, 27.4), (1636, 850, 40, 27.6), (1640, 770, 34, 28.0), (1590, 690, 28, 28.4), (1505, 610, 20, 28.8), (1440, 520, 15, 29.2), (1402, 440, 12, 29.4), (1386, 350, 7, 29.6)],
             [(1634, 1010, 40, 27.4), (1575, 972, 38, 27.2), (1515, 922, 35, 27.0), (1440, 892, 33, 26.8), (1350, 884, 31, 26.6), (1292, 856, 29, 26.5), (1278, 800, 27, 26.5), (1282, 735, 25, 26.5), (1269, 685, 17, 26.4), (1277, 620, 15, 26.3), (1292, 555, 13, 26.2), (1289, 480, 11, 26.0), (1268, 400, 8, 25.8), (1236, 330, 4, 25.6)],
             [(1284, 718, 19, 26.5), (1318, 662, 17, 26.7), (1340, 600, 15, 26.9), (1352, 520, 13, 27.2), (1378, 430, 11, 27.5), (1400, 360, 8, 27.8), (1392, 285, 4, 28.0)], [(1300, 868, 25, 26.5), (1345, 818, 22, 26.2), (1388, 768, 17, 25.9), (1412, 700, 13, 25.6), (1420, 620, 9, 25.3), (1442, 540, 5, 25.0)],
             [(1430, 892, 24, 26.8), (1470, 830, 19, 27.4), (1520, 770, 15, 28.2), (1560, 700, 11, 29.0), (1575, 610, 6, 29.6)], [(1624, 940, 40, 27.4), (1705, 860, 32, 27.2), (1800, 745, 24, 27.0), (1900, 690, 18, 26.8), (2000, 630, 12, 26.6), (2080, 545, 5, 26.4)], [(1622, 930, 34, 27.4), (1600, 830, 28, 29.0), (1640, 730, 20, 31.0), (1660, 620, 13, 32.6), (1620, 520, 6, 33.6)], [(1289, 545, 9, 26.2), (1240, 500, 7, 26.0), (1190, 470, 6, 25.8), (1150, 440, 3, 25.6)], [(1280, 800, 11, 26.5), (1240, 780, 8, 26.2), (1200, 740, 6, 26.0), (1150, 690, 5, 25.8), (1105, 660, 3, 25.6)]):
    P = np.array([at_(S9, x, y, m) for x, y, _, m in rows]); R = np.array([w / 2 * m / 1469 for _, _, w, m in rows]); P = spline(np.c_[P, R], 2 * len(rows)); PP.append((P[:, :3], np.maximum(P[:, 3], .012)))
b_ = lambda x, y, m, w, h, n: (at_(S9, x, y, m), w * m / 1469, h * m / 1469, n)
pepper(PP, [b_(1200, 420, 26.0, 80, 100, 84), b_(1295, 335, 26.6, 80, 55, 42), b_(1290, 480, 26.4, 60, 80, 26), b_(1120, 745, 25.8, 55, 80, 40), b_(1210, 705, 26.2, 80, 95, 44), b_(1335, 640, 27.2, 60, 60, 16), b_(1440, 730, 26.4, 85, 90, 84), b_(1380, 400, 28.0, 85, 90, 36), b_(1560, 660, 30.0, 100, 110, 44), b_(1640, 500, 31.0, 130, 100, 26), b_(1880, 640, 27.0, 90, 60, 14)], rp)
x, z = -119.0, 2.0; PQ = [(np.array([(x, LAND, z), (x + .1, 1.0, z), (x + .15, 2.0, z + .1)]), np.array([.46, .34, .32]))]      # the smaller one past it, by the canopy's end (its place and width by the aerials)
for i in range(7): a = i * 2.4 + .3; q = np.linspace(0, 1, 8)[:, None]; o_ = 4.6 * (.65 + .35 * (i % 3) / 2); PQ.append((np.c_[x + .15 + math.cos(a) * o_ * q ** 1.3, 1.8 + (5.2 + 2.6 * (i % 2)) * (1 - (1 - q) ** 1.6), z + .1 + math.sin(a) * o_ * q ** 1.3], np.linspace(.2, .03, 8)))
pepper(PQ, [(P[-1] + (0, -.6, 0), 1.7, 1.5, 26) for P, _ in PQ[1:]] + [((x, 6.8, z), 2.4, 1.6, 40)], rp)
# every other tree near the ground that loses its leaves, bare as in the winter match from the air (drone5) and the September 2022 photos; the poplars by the old railway shops
from polish_trees import WINTER, POPLAR
rb_ = np.random.default_rng(77)
for x, z, r, h in WINTER: bare(x, z, h, r, rb_)
for x, z, r, h in POPLAR: bare(x, z, h, r, rb_, up=True)
# its bed: a pale kerb, bark, tufts of long grass; the kerbs of the lawns either side of the drive
def kerb(P, close=False, y=.09, w=.17): P = np.asarray(P, float); P = np.r_[P, P[:1]] if close else P; bars("yp_conc_lt", v3(P, y / 2 + LAND / 2), w, y - LAND + .02)
from polish_plan import BED, INLAWN, GATE1_KERB
kerb(np.mean(BED, 0) + (np.array(BED) - np.mean(BED, 0)) * .965, True, .1, .24); kerb(INLAWN, True); kerb([(-151, -34.3)] + GATE1_KERB[::-1] + [(-124, -20), (-118, -14)]); B_ = np.array(BED); c_ = B_.mean(0); put("yp_mulch", [[v3(c_, .11), v3(B_[i], .06), v3(B_[(i + 1) % len(B_)], .06)] for i in range(len(B_))])
for x, y in ((190, 1112), (225, 1120), (270, 1125), (345, 1128), (425, 1124), (488, 1112), (455, 1100), (160, 1100), (520, 1100)):
    p = gnd(x, y); m = 62; a = rg.uniform(0, 2 * np.pi, m); l = rg.uniform(.45, .95, m); o_ = rg.uniform(.02, .2, (m, 1)); d = np.stack([np.cos(a), np.sin(a)], 1); r_ = p + d * o_; s_ = np.stack([-d[:, 1], d[:, 0]], 1) * .015; lean = rg.uniform(.15, .6, (m, 1)); mid = r_ + d * lean * .35 * l[:, None]; tip = r_ + d * lean * l[:, None]
    A_, B2, M0, M1, T_ = v3(r_ - s_, .05), v3(r_ + s_, .05), v3(mid - s_, .05 + l * .62), v3(mid + s_, .05 + l * .62), v3(tip, .05 + l * .93); put("yp_tuft", np.concatenate([np.stack(q_, 1) for q_ in ((A_, B2, M1), (A_, M1, M0), (M0, M1, T_))]))
for x, y in ((143, 1135), (545, 1112), (645, 1113)): p = gnd(x, y); rod("yp_galv", v3(p, LAND), v3(p, .95), .055, 10)
# Gate 1's board on its four posts, drawn from the photo
sl, sr = np.array([-141.38, -29.82]), np.array([-142.65, -28.94]); e_ = (sr - sl) / np.linalg.norm(sr - sl); bk = np.array([1.29, 1.27]); fw = -np.array([-e_[1], e_[0]]); fw = fw if fw @ (O9[[0, 2]] - sl) > 0 else -fw
for p in (sl, sr, sl + bk, sr + bk): rod("yp_galv", v3(p, LAND), v3(p, 4.6), .055, 10)
for p in (sl, sr): [bar("yp_galv", v3(p, y), v3(p + bk, y), .05) for y in (2.6, 4.4)]
b0, b1 = sl - e_ * .33, sl + e_ * 1.89; y0, y1 = 2.06, 4.89; q_ = np.array([b0, b1, b1 - fw * .12, b0 - fw * .12]) + fw * .16; [strip("yp_gateblue", v3(np.array([q_[i], q_[(i + 1) % 4]]), y1), v3(np.array([q_[i], q_[(i + 1) % 4]]), y0)) for i in range(4)]; poly("yp_gateblue", v3(q_, y1)); poly("yp_gateblue", v3(q_[::-1], y0))
def card(name, a, b, c, d):
    u0, v0, u1, v1 = SG.RECT2[name]; put("yp_front", [[a, b, c], [a, c, d]], [[(u0, v1), (u1, v1), (u1, v0)], [(u0, v1), (u1, v0), (u0, v0)]])
f_ = fw * .175; l_, r_ = (b0, b1) if cr(b1 - b0, fw) > 0 else (b1, b0); card("gate1", v3(l_ + f_, y0), v3(r_ + f_, y0), v3(r_ + f_, y1), v3(l_ + f_, y1))
# the black chain-link fence and its gates across the drive
FP = [gnd(*p) for p in ((568, 1064), (715, 1101))]; G_A, G_B, G_C = gnd(787, 1106), gnd(808, 1106), gnd(1153, 1113); FE = [gnd(1153, 1113), gnd(1543, 1100), gnd(1920, 1130)]
def link(a, b, h, n, y0=.06, r=.024):
    a, b = np.asarray(a, float), np.asarray(b, float); wall("yp_link", np.stack([a, b]), y0, h); [bar("yp_black", v3(a, y), v3(b, y), r * 1.7) for y in (y0, h)]
    for t in np.linspace(0, 1, n + 1): p = a + (b - a) * t; bar("yp_black", v3(p, LAND), v3(p, h), r * 2.2)
link(FP[0], FP[1], 2.2, 4); link(FP[1], G_A, 2.2, 1); link(G_B, G_C, 2.2, 4); bar("yp_black", v3(G_B, 1.05), v3(G_C, 1.05), .04); [bar("yp_black", v3(p, LAND), v3(p, 2.5), .1) for p in (FP[1], G_A, G_B, G_C)]; link(FE[0], FE[1], 1.9, 3); link(FE[1], FE[2], 1.9, 2)
# KEEP CLEAR, NO PARKING: yellow lines and words on the bitumen before the gate
u_ = gnd(1155, 1212) - gnd(255, 1164); u_ /= np.linalg.norm(u_); w_ = np.array([-u_[1], u_[0]]); w_ = w_ if w_ @ HF > 0 else -w_; o_ = gnd(255, 1164) - u_ * .3 - w_ * .5; SG.hatch({n: (gnd(*p) - o_) @ np.stack([u_, w_]).T for n, p in dict(h1=(255, 1164), h7=(605, 1137), h2=(780, 1108), h3=(820, 1108), h4=(1135, 1128), h5=(1090, 1170), h6=(1155, 1212), n0=(778, 1130), n1=(1095, 1140), k0=(585, 1168), k1=(990, 1186)).items()})
q_ = [v3(o_ + u_ * a * 9.6 + w_ * b * 8.4, LAND + .02) for a, b in ((0, 0), (1, 0), (1, 1), (0, 1))]; put("yp_yellow", [[q_[0], q_[1], q_[2]], [q_[0], q_[2], q_[3]]], [[(0, 1), (1, 1), (1, 0)], [(0, 1), (1, 0), (0, 0)]])
# the banners on the old gate's poles: five of the six have one, hung out to the street between two short arms (2022_08)
OUT_ = np.array([-.972, .235]); 
for i, nm in ((0, "banb"), (1, "banw"), (2, "banb"), (4, "banb"), (5, "banw")):
    p = gq(GP[i]); [bar("yp_steel", v3(p, y), v3(p + OUT_ * .78, y + dy), .035) for y, dy in ((7.36, 0), (3.8, .0))]; ys = np.linspace(3.86, 7.32, 9); bow = np.sin(np.linspace(0, np.pi, 9)) * [.10, .14, .12, 0, .34, .40][i]; sd = np.array([-OUT_[1], OUT_[0]]); u0, v0, u1, v1 = SG.RECT2[nm]
    inn, ou = p + OUT_ * .06 + sd * bow[:, None] * .28, p + OUT_ * (.76 - .10 * np.sin(np.linspace(0, np.pi, 9)))[:, None] + sd * bow[:, None]; I_, O_ = v3(inn, ys), v3(ou, ys); f = np.linspace(0, 1, 9)
    for j in range(8):      # the words run up the banner, their tops towards the pole's side the photo shows: left edge of the sheet at the foot
        a, b, c, d = O_[j], I_[j], I_[j + 1], O_[j + 1]; ta, tb, tc, td = ((u0 + (u1 - u0) * f[j], v0), (u0 + (u1 - u0) * f[j], v1), (u0 + (u1 - u0) * f[j + 1], v1), (u0 + (u1 - u0) * f[j + 1], v0)); put("yp_front", [[a, b, c], [a, c, d]], [[ta, tb, tc], [ta, tc, td]]); t_ = v3(np.array([OUT_[1], -OUT_[0]]) * -.012, 0); g_ = lambda t: (t[0], v0 + v1 - t[1]); put("yp_front", [[a + t_, b + t_, c + t_], [a + t_, c + t_, d + t_]], [[g_(ta), g_(tb), g_(tc)], [g_(ta), g_(tc), g_(td)]])
# the concrete the gate stands on, from its poles in; the bitumen of the street comes right up to them
Q_ = gl(-3.2, 17.5); strip("yp_conc", gv(Q_, -.32, .0), gv(Q_, 3.4, .0)); wall("yp_conc", gq(Q_, -.32), LAND, .0)

# ================================================================ into the models
k = Kit(BASE + "york_park.glb"); SG.paints(k); SG.front_paints(k)
for nd in ("stands", "roofs", "seat_posts", "fence", "towers", "extras"): k.drop(nd, "")
k.move("concourse", "paving", None, "yp_asphalt")
def pour(k, G, node):
    for m, parts in G.items(): V = np.concatenate([p[0] for p in parts]); U = np.concatenate([p[1] for p in parts]) * SG.SCALE.get(m, 1.0); k.add(m, V, U, node=node)
pour(k, G, "yp"); k.save(OUT + "york_park.glb")
for c, rows in SEATS.items(): A = np.concatenate(rows).astype("<f4"); A.tofile(OUT + "seats_%s.bin" % c); print(c, len(A), "seats")
# a seat's bracket under its pan (w2026a): two crossed plates, the same places as the seats, in the dark grey the seat colours already hold
LG = [[(-.03, 0, .33), (.03, 0, .33), (.03, .41, .33)], [(-.03, 0, .33), (.03, .41, .33), (-.03, .41, .33)], [(0, 0, .27), (0, 0, .39), (0, .43, .45)], [(0, 0, .27), (0, .43, .45), (0, .43, .24)]]
np.array(LG, "<f4").tofile(OUT + "leg_tmpl.bin"); np.concatenate([np.concatenate(r) for r in SEATS.values()]).astype("<f4").tofile(OUT + "legs_seat_engie_shell.bin"); shutil.copyfile(BASE + "seat_tmpl.bin", OUT + "seat_tmpl.bin")
print({m: sum(len(p[0]) for p in q) for m, q in G.items()}); print(sum(len(p[0]) for q in G.values() for p in q), "new triangles,", len(G), "paints")
k = Kit(BASE + "york_park_backdrop_part2.glb"); SG.nb_paints(k); print("neighbours out:", k.drop("nb_rivers_edge", ""), k.drop("nb_the_workshop", "nb_roof_white"), k.drop("nb_the_workshop", "nb_frame_alu"), k.drop("nb_the_workshop", "nb_solar"), k.drop("nb_the_workshop", "nb_clad_grey", lambda c: c[:, 1] > 13.0))
k.bend("nb_the_workshop", "", lambda W: np.c_[W[:, 0], np.minimum(W[:, 1], 12.05), W[:, 2]]); pour(k, G_NB, "nb_east"); k.save(OUT + "york_park_backdrop_part2.glb")
# last: triangles that run against their own normal turned round (tools/grounds/face_right.py)
import sys as _s, os as _o; _s.path.insert(0, _o.path.dirname(_o.path.dirname(_o.path.abspath(__file__)))); from face_right import fix as _fix
for f in ("york_park.glb", "york_park_backdrop_part2.glb"): _fix(OUT + f)
