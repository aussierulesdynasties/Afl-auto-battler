"""Bruce Stadium, Canberra, as it stood in 1990, built from numbers: python tools/grounds/bruce/polish.py [OUTDIR]
Everything is measured, nothing traced from a picture's pixels: plan from the survey vertical of 10 May 1990 (Geoscience Australia AUS/C236 frame 280),
heights from two National Archives air photos of April 1990 (K18/4/90/46 and 50, cameras solved on the fence, the light towers and the goal posts), the
make of the roofed stand from ground photos of the same stand, which still stands. Metres; x east, y up, z south. The grass is at y 0.4.
Round the ground a place is (t, d): t the angle seen from the middle in degrees (0 east, 90 south, 180 west, 270 north), d metres outside the fence, square
to it. K(phi, ro, y) turns a place read on the vertical (ro metres outside the fence along the ray, height y) into (t, d), the camera's lean taken out."""
import io, os, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from glbkit import Kit, quad, box, beam, tube
HERE = os.path.dirname(os.path.abspath(__file__)); GR = os.path.join(HERE, "../../../assets/grounds/")
OUT = sys.argv[1] if len(sys.argv) > 1 else GR + "bruce"
CEN = np.array([20.972, -39.995]); G0 = .4
rng = np.random.default_rng(7); PARTS = {}; SEATS = []

# ------------------------------------------------------------------------------------------------ places
def har(c, a):       # a closed curve's radius from its harmonics
    a = np.radians(np.asarray(a, float)); r = np.full(a.shape, c[0]); 
    for i in range(1, (len(c) + 1) // 2): r = r + c[2 * i - 1] * np.cos(i * a) + c[2 * i] * np.sin(i * a)
    return r
READ = [81.138, 0.242, -0.018, -7.641, -17.246, 0.785, 0.353, -0.074, 0.396, -0.275, 0.174, -0.992, -0.307, 0.093, -0.155, -0.05, -0.227, -0.044, 0.014]      # the fence as read
FENCE = [81.138, 0.244, -0.015, -7.643, -17.242, 0.776, 0.356, -0.068, 0.373, -0.274, 0.156, -0.9, -0.293, 0.114, -0.136, -0.022, -0.038, -0.089, 0.054, -0.193, 0.116, 0.019, -0.029,
         0.059, 0.031, -0.002, 0.025, -0.009, 0.023, 0.0, -0.011, 0.015, -0.003, 0.003, 0.007]      # the same with an even, never hollow bend (0.2 m off on average, 0.5 at most)
class Frame:         # a line the rows run along: its points, outward normals and speed by the degree
    def __init__(s, t, p, closed, cen):
        s.t, s.p, s.closed, s.cen = t, p, closed, np.array(cen, float); g = lambda v: np.gradient(np.concatenate([v[-3:], v, v[:3]]) if closed else v, t[1] - t[0], axis=0)[slice(3, -3) if closed else slice(None)]
        v = g(p); s.v = np.hypot(v[:, 0], v[:, 1]); s.n = np.stack([v[:, 1], -v[:, 0]], 1) / s.v[:, None]; s.n *= np.sign((s.n * (p - s.cen)).sum(1).mean()); w = g(s.n); s.k = (w * v).sum(1) / s.v
    def at(s, a, t):
        t = np.asarray(t, float); f = lambda c: np.interp(t % 360, np.r_[s.t, 360], np.r_[c, c[0]]) if s.closed else np.interp(t, s.t, c, left=None, right=None)
        return f(a) if a.ndim == 1 else np.stack([f(a[:, 0]), f(a[:, 1])], -1)
_t = np.arange(0, 360, .05); _r = har(FENCE, _t); RING = Frame(_t, CEN + np.stack([_r * np.cos(np.radians(_t)), _r * np.sin(np.radians(_t))], 1), True, CEN); FR = RING
def use(f): global FR; FR = f
def ell(t): return FR.at(FR.p, t), FR.at(FR.n, t) / np.linalg.norm(FR.at(FR.n, t), axis=-1, keepdims=True)
def P(t, d, y=0.0):
    p, n = ell(t); d = np.asarray(d, float)[..., None] if np.ndim(d) else d; q = p + n * d; return np.stack([q[..., 0], np.broadcast_to(y, q[..., 0].shape), q[..., 1]], -1)
def speed(t, d): return FR.at(FR.v, t) + np.asarray(d, float) * FR.at(FR.k, t)      # metres a degree at offset d
def td(p):           # (x, z) -> t, d
    p = np.atleast_2d(np.array(p, float)); T, D = [], []
    for q in p:
        i = int(((FR.p - q) ** 2).sum(1).argmin()); u = np.array([-FR.n[i, 1], FR.n[i, 0]]); v = np.gradient(FR.p[[max(i - 1, 0), min(i + 1, len(FR.p) - 1)]], axis=0)[0]; u *= np.sign(u @ v); w = q - FR.p[i]; d = w @ FR.n[i]; T.append(FR.t[i] + (w @ u) / (FR.v[i] + d * FR.k[i])); D.append(d)
    return np.array(T), np.array(D)
# the survey camera: a turn and shift between the map and the photo, and its lean (2,000 m up, looking down on (-440, 240) north)
_FIT = [-56.488560482758935, 132.598953472487, 1.505898093999361, 1075.8266735858847, 849.6165023352361]; _CL, _HC = np.array([-440.0, 240.0]), 2000.0
def model(phi, ro, y):      # a place on the unrolled vertical, really at height y -> x, y, z
    phi, ro, y = np.broadcast_arrays(*[np.atleast_1d(np.asarray(v, float)) for v in (phi, ro, y)]); r = har(READ, phi) + ro; q = np.stack([CEN[0] + r * np.cos(np.radians(phi)), -(CEN[1] + r * np.sin(np.radians(phi)))], 1)
    m = _CL + (q - _CL) * (_HC - y[:, None]) / _HC; return np.stack([m[:, 0], y, -m[:, 1]], 1)
def K(phi, ro, y): t, d = td(model(phi, ro, y)[:, [0, 2]]); return t, d
def Kt(*pts): return float(np.mean([K(*p)[0][0] for p in pts]))      # the t of a line square to the fence through places read on it
def pc(ts, vs):      # a smooth line through knots, flat outside
    from scipy.interpolate import PchipInterpolator
    ts, vs = np.array(ts, float), np.array(vs, float); f = PchipInterpolator(ts, vs); return lambda t: f(np.clip(np.asarray(t, float), ts[0], ts[-1]))
def even(t0, t1, d, step, n=None):   # t values an equal length apart at offset d
    g = np.linspace(t0, t1, 800); s = np.r_[0, np.cumsum((speed(g[1:], d) + speed(g[:-1], d)) / 2 * np.diff(g))]; n = n or max(1, int(np.ceil(s[-1] / step - .02))); return np.interp(np.linspace(0, s[-1], n + 1), s, g)
def len_(t0, t1, d): g = np.linspace(t0, t1, 60); return float(np.trapezoid(speed(g, d), g))

# ------------------------------------------------------------------------------------------------ surfaces
def face(V, D):       # corners turned so that the normal runs with D
    V = np.asarray(V, float).reshape(-1, 3, 3).copy(); n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); b = (n * D).sum(1) < 0; V[b] = V[b][:, [0, 2, 1]]; return V
def put(mat, V, uv=None): PARTS.setdefault(mat, []).append((np.asarray(V, float).reshape(-1, 3, 3), uv))
UP, DN = np.array([0, 1., 0]), np.array([0, -1., 0])
def out(V, sgn=1):    # outward (or inward) direction of each triangle, level
    m = V.mean(1); D = np.zeros_like(m); D[:, 0], D[:, 2] = m[:, 0] - FR.cen[0], m[:, 2] - FR.cen[1]; return D * sgn
def strip(mat, ts, d0, y0, d1, y1, up=None, sgn=None, along=False):
    """A ribbon round the ground between (d0, y0) and (d1, y1); up=1 or -1 faces it up or down, sgn=1 out, -1 in."""
    ts = np.asarray(ts, float); f = lambda v: v(ts) if callable(v) else np.broadcast_to(v, ts.shape); a, b = P(ts, f(d0), f(y0)), P(ts, f(d1), f(y1))
    V = np.concatenate([np.stack([a[:-1], a[1:], b[1:]], 1), np.stack([a[:-1], b[1:], b[:-1]], 1)]); D = np.array([0, 1. * up, 0]) if up else out(V, sgn); uv = None
    if along:
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(b, axis=0), axis=1))]; w = np.linalg.norm(b - a, axis=1); ua = np.stack([s, 0 * s], -1); ub = np.stack([s, w], -1)
        uv = np.concatenate([np.stack([ua[:-1], ua[1:], ub[1:]], 1), np.stack([ua[:-1], ub[1:], ub[:-1]], 1)]); n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); k = (n * D).sum(1) < 0; uv[k] = uv[k][:, [0, 2, 1]]
    put(mat, face(V, D), uv)
def slab(mat, ts, d0, d1, y0, y1, th, under=None, ends=True):
    """A deck between offsets d0 and d1, top at y0 (front) and y1 (back), th thick."""
    f = lambda v: v(ts) if callable(v) else np.broadcast_to(v, np.shape(ts)).astype(float); D0, D1, Y0, Y1 = map(f, (d0, d1, y0, y1))
    strip(mat, ts, D0, Y0, D1, Y1, up=1); strip(under or mat, ts, D0, Y0 - th, D1, Y1 - th, up=-1); strip(mat, ts, D0, Y0 - th, D0, Y0, sgn=-1); strip(mat, ts, D1, Y1 - th, D1, Y1, sgn=1)
    if ends:
        for k in (0, -1): put(mat, quad(P(ts[k], D0[k], Y0[k] - th), P(ts[k], D1[k], Y1[k] - th), P(ts[k], D1[k], Y1[k]), P(ts[k], D0[k], Y0[k])))
def curb(mat, ts, d0, d1, y0, y1, bottom=True):
    """A wall d0 to d1 thick from y0 up to y1, all its faces."""
    strip(mat, ts, d0, y0, d0, y1, sgn=-1); strip(mat, ts, d1, y0, d1, y1, sgn=1); strip(mat, ts, d0, y1, d1, y1, up=1)
    if bottom: strip(mat, ts, d0, y0, d1, y0, up=-1)
    for k in (0, -1):
        g = lambda v: float((v(np.array([ts[k]])) if callable(v) else np.array([v]))[0]); put(mat, quad(P(ts[k], g(d0), g(y0)), P(ts[k], g(d1), g(y0)), P(ts[k], g(d1), g(y1)), P(ts[k], g(d0), g(y1))))
def bar(mat, a, b, w, h=None): put(mat, beam(a, b, w, h))
def fin(mat, t, pts, w):
    """A flat plate standing on the radial line t: outline pts [(d, y)...] (convex), w thick."""
    p, n = ell(t); s = np.array([-n[1], 0, n[0]]) * w / 2; Q = np.array([P(t, d, y) for d, y in pts]); m = len(Q); V = []
    for q, sg in ((Q + s, 1), (Q - s, -1)): V.append(face(np.stack([np.repeat(q[:1], m - 2, 0), q[1:-1], q[2:]], 1), s * sg))
    c = Q.mean(0)
    for i in range(m):
        a, b = Q[i], Q[(i + 1) % m]; f = quad(a - s, b - s, b + s, a + s); V.append(face(f, (a + b) / 2 - c))
    put(mat, np.concatenate(V))
def cut(t0, t1, holes):   # [t0, t1] less the holes
    o = []; a = t0
    for h0, h1 in sorted(holes):
        if h1 <= a or h0 >= t1: continue
        if h0 > a + .02: o.append((a, h0))
        a = max(a, h1)
    if a < t1 - .02: o.append((a, t1))
    return o
def merge(h):
    o = []
    for a, b in sorted(h):
        if o and a <= o[-1][1] + .002: o[-1] = (o[-1][0], max(b, o[-1][1]))
        else: o.append((a, b))
    return o
def rail(ts, d, y, h=1.05, posts=2.0, mat="steel", mid=True):
    """A handrail round the ground: top bar, mid bar, posts."""
    f = lambda v: v(ts) if callable(v) else np.broadcast_to(v, np.shape(ts)).astype(float); D, Y = f(d), f(y); q = P(ts, D, Y)
    for k in range(len(ts) - 1):
        for hh in ((h, h * .5) if mid else (h,)): bar(mat, q[k] + UP * hh, q[k + 1] + UP * hh, .05)
        L = np.linalg.norm(q[k + 1] - q[k]); m = max(1, int(round(L / posts)))
        for i in range(m): c = q[k] + (q[k + 1] - q[k]) * i / m; bar(mat, c, c + UP * h, .05)

# ------------------------------------------------------------------------------------------------ rows of seats
def tier(t0, t1, n, d0, dep, y0, rise, aisles=(), voms=(), races=(), clip=None, sclip=None, mat="tread", riser="riser", seats=True, aw=1.2, base=None, side=True, gaps=()):
    voms = [(tuple(v) + ((-1, 1), 1.0)[len(v) - 3:]) if len(v) < 5 else tuple(v) for v in voms]
    """n rows from offset d0, dep deep, first floor y0, rise a row. aisles: t of the straight stairs. voms: (t, r0, r1) doorways
    2 m wide through rows r0 to r1 with stairs up both sides; races: (t, half width) cut right through. clip(t, d): False where no row is built."""
    for i in range(n):
        d, y = d0 + i * dep, y0 + i * rise; g = lambda t: speed(t, d + dep / 2); holes = [(t - w / g(t), t + w / g(t)) for t, w in races] + [(t - w / g(t), t + w / g(t)) for t, a, b, sd, w in voms if a <= i <= b] + [(t - w / g(t), t + w / g(t)) for t, w, k in gaps if i < k]
        if clip:
            tt = np.linspace(t0, t1, 1200); ok = clip(tt, d + dep); e = np.flatnonzero(np.diff(ok.astype(int))); ed = [t0] + [float(tt[j]) for j in e] + [t1]; runs = [(ed[j], ed[j + 1]) for j in range(len(ed) - 1) if clip(np.array([(ed[j] + ed[j + 1]) / 2]), d + dep)[0]]
        else: runs = [(t0, t1)]
        for a, b in runs:
            for u, v in cut(a, b, holes):
                ts = even(u, v, d + dep, 2.9); strip(mat, ts, d, y, d + dep, y, up=1); strip(riser, ts, d, y - (rise if i else (y - base if base is not None else .3)), d, y, sgn=-1)
            sp = [(t, aw / 2) for t in aisles] + [(t + s * (w + .65) / g(t), .55) for t, r0, r1, sd, w in voms for s in sd]
            sp = [(t, w) for t, w in sp if not any(h0 < t < h1 for h0, h1 in holes)]
            for t, w in sp:       # the steps between the rows, up the aisle: risers of 0.19 m at most
                if i and a < t < b:
                    nn = ell(t)[1]; m = int(np.ceil(rise / .19))
                    for j in range(1, m):
                        e = dep * (m - j) / m; h = rise * j / m; p = P(t, d - e / 2, y - rise + h / 2); put(mat, box(p, np.array([-nn[1], 0, nn[0]]) * w, UP * h / 2, np.array([nn[0], 0, nn[1]]) * e / 2))
            if seats:
                if sclip: tt = np.linspace(a, b, 900); ok = sclip(tt, d + dep); hs0 = [(float(tt[j]) - .001, float(tt[j]) + (b - a) / 899) for j in np.flatnonzero(~ok)]; hs0 = merge(hs0)
                else: hs0 = []
                hs = hs0 + holes + [(t - (w + .06) / g(t), t + (w + .06) / g(t)) for t, w in sp] + [(t - (w + .16) / g(t), t + (w + .16) / g(t)) for t, w in races] + [(t - (w + .2) / g(t), t + (w + .2) / g(t)) for t, r0, r1, sd, w in voms if r0 <= i <= r1] + [(min([x for x in aisles if x < t] or [t - w / g(t)], key=lambda x: t - x), t + (w + .2) / g(t)) for t, r0, r1, sd, w in voms if not sd and i == r0 - 1]
                for u, v in cut(a, b, hs):
                    L = len_(u, v, d + dep * .6); m = int((L - .12) / .5)
                    if m < 2: continue
                    tm = even(u, v, d + dep * .6, 1, n=400); f = (np.arange(m) + .5) * .5 + (L - m * .5) / 2; t = np.interp(f / L, np.linspace(0, 1, 401), tm); p = P(t, d + dep - .07, y); nn = ell(t)[1]
                    for q, w in zip(p, nn): SEATS.append([-w[1], 0, -w[0], q[0], 0, 1, 0, q[1], w[0], 0, -w[1], q[2]])
    for t, r0, r1, sd, w in voms:        # the doorway: cheek walls, lintel, passage, floor, steps down where the rows are too flat to walk under
        g = speed(t, d0 + r0 * dep); da, db = d0 + r0 * dep - .02, d0 + (r1 + 1) * dep; fl = y0 + (r0 - 1) * rise if r0 else y0; top = y0 + r1 * rise; roof_ = y0 + min(r1 + 1, n - 1) * rise - .18; k = max(0, int(np.ceil((fl + 2.08 - roof_) / .17))); f1 = fl - k * .17; ce = max(f1 + 2.08, roof_ if k else f1 + 2.1)
        for s in (-1, 1):
            tt = t + s * (w + .06) / speed(t, (da + db) / 2); fin("conc", tt, [(da - .1, f1 - .1), (db + 3.0, f1 - .1), (db + 3.0, ce), (db, top + .95), (db - .4, top + .95), (da - .1, y0 + r0 * rise + .85)], .14)
        q = lambda d: np.array([t - w / speed(t, d), t + w / speed(t, d)]); ts = q(db); e = da + .25
        strip("tread", ts, da - .02, fl, e, fl, up=1)
        for i in range(k): strip("riser", ts, e + i * .29, fl - (i + 1) * .17, e + i * .29, fl - i * .17, sgn=1); strip("tread", ts, e + i * .29, fl - (i + 1) * .17, e + (i + 1) * .29, fl - (i + 1) * .17, up=1)
        strip("tread", ts, e + k * .29, f1, db + 3.0, f1, up=1); strip("conc", ts, db - .12, ce, db - .12, top + .95, sgn=-1); strip("conc", ts, db - .12, top + .95, db + .1, top + .95, up=1)
        strip("conc", ts, db + .1, top - .05, db + .1, top + .95, sgn=1); strip("dark", ts, db - .12, ce, db + 3.0, ce, up=-1); strip("dark", ts, db + 3.0, f1, db + 3.0, ce, sgn=-1)
    for t, w in races:            # the player race: walls either side stepping up with the rows
        for s in (-1, 1):
            tt = t + s * (w + .08) / speed(t, d0 + n * dep / 2); fin("conc", tt, [(d0 - .1, -.1), (d0 + n * dep, -.1), (d0 + n * dep, y0 + (n - 1) * rise + 1.0), (d0 - .1, y0 + 1.0)], .16)

def pwall(mat, t0, t1, d, y0, y1, doors=(), w=1.1, h=2.15, sgn=-1, deep=3.0, inside="dark", step=2.9, sill=0.0):
    """A wall round the ground with real openings: doors at t, half width w, from sill up to h, each a recess deep metres deep."""
    D = d if callable(d) else (lambda x: np.broadcast_to(float(d), np.shape(x))); g = lambda t: speed(t, float(np.ravel(D(np.array([t])))[0])); H = [(t - w / g(t), t + w / g(t)) for t in doors]
    if sill > 0 and H: strip(mat, even(t0, t1, 15, step), D, y0, D, y0 + sill, sgn=sgn)
    for u, v in cut(t0, t1, H): strip(mat, even(u, v, 15, step), D, y0 + (sill if H else 0), D, y1, sgn=sgn)
    for u, v in H:
        ts = np.array([u, v]); a, b = D(ts), D(ts) - sgn * deep * 1.0
        strip(mat, ts, a, y0 + h, a, y1, sgn=sgn); strip(inside, ts, b, y0 + sill, b, y0 + h, sgn=sgn); strip(inside, ts, a, y0 + h, b, y0 + h, up=-1); strip("tread", ts, a, y0 + sill, b, y0 + sill, up=1)
        for k in (0, 1): put(mat, quad(P(ts[k], a[k], y0 + sill), P(ts[k], b[k], y0 + sill), P(ts[k], b[k], y0 + h), P(ts[k], a[k], y0 + h)))

def ports(mat, t0, t1, d, y0, y1, cen, yc, r=.53, th=.25):
    """A wall th thick with round holes through it at the t in cen: both faces and the hole's rim, the sky seen through."""
    D = d if callable(d) else (lambda x: np.broadcast_to(float(d), np.shape(x))); m = 16; a = (np.arange(m + 1) + .5) * 2 * np.pi / m
    hw = .8; H = [(t - hw / speed(t, 32), t + hw / speed(t, 32)) for t in cen]
    for u, v in cut(t0, t1, H):
        ts = even(u, v, 32, 2.9); strip(mat, ts, D, y0, D, y1, sgn=-1); strip(mat, ts, lambda x: D(x) + th, y0, lambda x: D(x) + th, y1, sgn=1)
    top = y1
    for t, (u, v) in zip(cen, H):
        y1 = float(np.ravel(top(np.array([t])))[0]) if callable(top) else top; q = speed(t, 32); circ = [(t + r * np.cos(k) / q, yc + r * np.sin(k)) for k in a]; sq = []
        for k in a:
            c, s = np.cos(k), np.sin(k); e = min(hw / max(abs(c), 1e-9), ((y1 - yc) if s > 0 else (yc - y0)) / max(abs(s), 1e-9)); sq.append((t + c * e / q, yc + s * e))
        cor = [(u, y0), (v, y0), (v, y1), (u, y1)]
        for off, sg in ((0, -1), (th, 1)):
            d0 = float(np.ravel(D(np.array([t])))[0]) + off; pt = lambda w: P(w[0], float(np.ravel(D(np.array([w[0]])))[0]) + off, w[1]); V = []
            for k in range(m): V += [[pt(circ[k]), pt(sq[k]), pt(sq[k + 1])], [pt(circ[k]), pt(sq[k + 1]), pt(circ[k + 1])]]
            for cx in cor:        # the corner triangles
                k = min(range(m), key=lambda k: abs((sq[k][0] + sq[k + 1][0]) / 2 - cx[0]) * q + abs((sq[k][1] + sq[k + 1][1]) / 2 - cx[1])); V.append([pt(sq[k]), pt(cx), pt(sq[k + 1])])
            V = np.array(V); put(mat, face(V, out(V, sg)))
        V = []
        for k in range(m):
            f = quad(*[P(w[0], float(np.ravel(D(np.array([w[0]])))[0]) + o, w[1]) for w, o in ((circ[k], 0), (circ[k], th), (circ[k + 1], th), (circ[k + 1], 0))]); V.append(face(f, P(t, float(np.ravel(D(np.array([t])))[0]), yc) - f.mean((0, 1))))
        put(mat, np.concatenate(V))

# ------------------------------------------------------------------------------------------------ straight work
from shapely.geometry import Polygon, Point
from shapely.ops import triangulate
def V3(x, y, z): return np.array([x, y, z], float)
def fl(mat, x0, x1, z0, y0, z1, y1, D):
    n = max(1, int(abs(x1 - x0) / 12)); X = np.linspace(x0, x1, n + 1); put(mat, face(np.concatenate([quad((a, y0, z0), (b, y0, z0), (b, y1, z1), (a, y1, z1)) for a, b in zip(X[:-1], X[1:])]), np.array(D, float)))
def bx(mat, x0, x1, y0, y1, z0, z1): put(mat, box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (abs(x1 - x0) / 2, 0, 0), (0, abs(y1 - y0) / 2, 0), (0, 0, abs(z1 - z0) / 2)))
def poly(mat, pts, y, up=1, cut_=None):
    g = Polygon(pts); d = g.boundary; q = [d.interpolate(s) for s in np.arange(0, d.length, 1.5)] + [Point(p) for p in pts]; from shapely.geometry import MultiPoint
    Y = y if callable(y) else (lambda x, z: y); V = [[(x, Y(x, z), z) for x, z in list(t.exterior.coords)[:3]] for t in triangulate(MultiPoint(q)) if g.contains(t.representative_point())]; put(mat, face(np.array(V, float), np.array([0, 1. * up, 0])))
def facade(a, b, y0, y1, mat, holes=(), D=None, th=.3):
    """A straight wall from a to b (x, z) with real holes: (s0, s1, ya, yb, deep, back paint, jamb paint); D points out."""
    a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b - a); u = (b - a) / L; D = np.array([u[1], -u[0]]) if D is None else np.array(D, float); D = D - u * (D @ u); D /= np.linalg.norm(D); O = V3(D[0], 0, D[1]); p = lambda s, y, dp=0.: V3(a[0] + u[0] * s - D[0] * dp, y, a[1] + u[1] * s - D[1] * dp)
    S = sorted({0., L} | {float(np.clip(v, 0, L)) for h in holes for v in h[:2]}); H = sorted({y0, y1} | {float(np.clip(v, y0, y1)) for h in holes for v in h[2:4]})
    for i in range(len(S) - 1):
        for j in range(len(H) - 1):
            s, y = (S[i] + S[i + 1]) / 2, (H[j] + H[j + 1]) / 2
            if not any(h[0] < s < h[1] and h[2] < y < h[3] for h in holes): put(mat, face(quad(p(S[i], H[j]), p(S[i + 1], H[j]), p(S[i + 1], H[j + 1]), p(S[i], H[j + 1])), O))
    for s0, s1, ya, yb, dp, back, jamb in holes:
        U = V3(u[0], 0, u[1]); put(back, face(quad(p(s0, ya, dp), p(s1, ya, dp), p(s1, yb, dp), p(s0, yb, dp)), O)); put(jamb, face(quad(p(s0, ya), p(s0, ya, dp), p(s0, yb, dp), p(s0, yb)), U)); put(jamb, face(quad(p(s1, ya), p(s1, ya, dp), p(s1, yb, dp), p(s1, yb)), -U))
        put(jamb, face(quad(p(s0, yb), p(s1, yb), p(s1, yb, dp), p(s0, yb, dp)), DN)); put(jamb, face(quad(p(s0, ya), p(s1, ya), p(s1, ya, dp), p(s0, ya, dp)), UP))
    return p
def band(mat, a, b, y0, y1, D, out_=.06):
    a, b = np.array(a, float), np.array(b, float); D = np.array(D, float); u = (b - a) / np.linalg.norm(b - a); D = D - u * (D @ u); D /= np.linalg.norm(D); c = (a + b) / 2 + D * out_ / 2; put(mat, box((c[0], (y0 + y1) / 2, c[1]), V3(*((b - a) / 2)[[0]], 0, ((b - a) / 2)[1]) , UP * (y1 - y0) / 2, V3(D[0], 0, D[1]) * out_ / 2))


# ================================================================================================ the bowl
# heights of the ground round the outside (triangulated on cars, sheds and tower feet in both air photos): the bowl is dug into the slope in the south and
# east, where the concourse lies level with the rim; behind the roofed stand the forecourt lies 3 m over the arena (615 and 618 on the plans of 1977)
RT = pc([-125, -104, -70, -60, -45, -30, -19, -3, 8, 35, 49, 59, 75, 90, 108, 120, 135, 150, 158, 168, 255, 280, 290, 300, 315, 330], [3.4, 3.4, 3.3, 3.7, 4.5, 5.3, 6.2, 7.6, 8.0, 8.0, 7.2, 5.7, 4.8, 4.7, 4.3, 4.2, 4.2, 3.6, 3.4, 3.4, 3.4, 3.4, 3.3, 3.8, 4.5, 5.3])
def ring(t): return np.asarray(t, float)
SW0, SW1, RA0, RA1, PS0, PS1, PN0, PN1, N1 = 131.05, 147.95, 147.95, 152.05, 163.35, 166.2, 252.3, 255.9, 290.45      # ends of the side stands, the race, the two stair passages
YB, WALK = 6.35, 6.75                                  # the last low row's floor and the cross walk behind it
def bank(mat, ts, d0, y0, d1, y1, n=4, bow=.0):      # a grass bank, drawn in n bands so that it follows the bend; bow lifts its middle
    f = lambda v: v(ts) if callable(v) else np.broadcast_to(float(v), ts.shape); D0, D1, Y0, Y1 = map(f, (d0, d1, y0, y1))
    for i in range(n): a, b = i / n, (i + 1) / n; g = lambda k: Y0 + (Y1 - Y0) * k + bow * 4 * k * (1 - k); strip(mat, ts, D0 + (D1 - D0) * a, g(a), D0 + (D1 - D0) * b, g(b), up=1)
def stand(t0, t1, n, d0, dep, y0, rise, back=None, front=None, mat="tread", **kw):
    """Rows whose last ones run out against a slanting back line (and first ones against a slanting front): full rows by tier, the cut ones filled up to the line."""
    c = None
    if back or front: c = lambda t, d: (d <= (back(t) if back else 1e9)) & (d - dep >= (front(t) if front else -1e9) - .02)
    tier(t0, t1, n, d0, dep, y0, rise, clip=c, sclip=(lambda t, d: (d <= back(t) - .12)) if back else None, mat=mat, **kw)
    for i in range(n):
        d, y = d0 + i * dep, y0 + i * rise; tt = np.linspace(t0, t1, 1500)
        for f, kind in ((back, 1), (front, 0)):
            if f is None: continue
            v = f(tt); ok = (v > d + .01) & (v < d + dep) if kind else (v > d) & (v < d + dep - .01); e = np.flatnonzero(np.diff(np.r_[False, ok, False].astype(int)))
            for a, b in zip(e[::2], e[1::2]):
                a, b = max(a - 1, 0), min(b, len(tt) - 1)
                if (tt[b] - tt[a]) * speed(tt[a], d) < .15: continue
                ts = even(tt[a], tt[b], d, 2.0); V = np.clip(f(ts), d, d + dep)
                if kind: strip(mat, ts, d, y, V, y, up=1); strip("riser", ts, d, y - (rise if i else .3), d, y, sgn=-1)
                else: strip(mat, ts, V, y, d + dep, y, up=1); strip("riser", ts, V, y - rise, V, y, sgn=-1)
def wallline(t, pts, w=.22, mat="conc"): fin(mat, t, pts, w)

# ---- the side stands, south-west and north: low rows, a cross walk, a wedge of upper rows against the roofed stand, a stone-faced bank outside
dW = .4 / .8; RS = .385
rimS = pc([131, 139, 142.8, 148.2, 152.5, 156.6, 161.5, 163.35], [17.6, 17.9, 18.15, 19.0, 19.75, 20.45, 21.35, 21.75]); rimN = pc([255.5, 259.8, 264.7, 268.9, 273.3, 277.9, 284.6, 290.45], [20.6, 19.4, 17.8, 16.45, 15.3, 14.4, 13.95, 13.5])
def rimy(r, d0): return lambda t: np.maximum(WALK + .12, WALK + .48 + (r(np.asarray(t, float)) - d0) / .8 * .48 - .3)
# south-west, two blocks either side of the race
FS = pc([131, 139.6, 146.1, 148], [4.75, 4.1, 3.05, 2.75])
stand(SW0, RA0, 15, 2.35, .8, YB - 14 * RS, RS, front=FS, aisles=[134.35, 142.4], base=G0 - .1); yFS = lambda t: YB - 14 * RS + (FS(t) - 2.35) / .8 * RS + .35
stand(RA1, PS0, 15, 2.2, .8, YB - 14 * RS, RS, aisles=[158.43], base=G0 - .1)
ts = even(RA1, PS0, 14, 2.6); strip("tread", ts, 14.2, WALK, 15.4, WALK, up=1); strip("riser", ts, 14.2, YB, 14.2, WALK, sgn=-1)
ts = even(SW0, RA1, 14, 2.6); strip("tread", ts, 14.35, WALK, lambda t: np.where(t > 143, 15.4, rimS(t)), WALK, up=1); strip("riser", ts, 14.35, YB, 14.35, WALK, sgn=-1)
stand(142.6, PS0, 8, 15.4, .8, WALK + .48, .48, back=rimS, aisles=[152.0, 159.24])
# north: the same mirrored; the last block a row lower
stand(PN1, 278.3, 14, .8, .8, YB - 13 * RS, RS, aisles=[261.05, 269.6], base=G0 - .1); stand(278.3, N1, 13, .8, .8, YB - 13 * RS, RS, aisles=[278.95, 286.65], base=G0 - .1)
ts = even(PN1, 278.3, 12, 2.6); strip("tread", ts, 12.0, WALK, 13.2, WALK, up=1); strip("riser", ts, 12.0, YB, 12.0, WALK, sgn=-1)
ts = even(278.3, N1, 12, 2.6); strip("tread", ts, 11.2, WALK, rimN, WALK, up=1); strip("riser", ts, 11.2, YB - RS, 11.2, WALK, sgn=-1); ts = even(275.5, 278.3, 12, 2.6); strip("tread", ts, 13.2, WALK, rimN, WALK, up=1)
wallline(278.3, [(11.2, YB - RS), (12.0, YB - RS), (12.0, WALK), (11.2, WALK)], .05)
stand(PN1, 277.6, 10, 13.2, .8, WALK + .48, .48, back=rimN, aisles=[260.5, 268.6])
# coping along the rim with a rail on it, and the bank of random stone down to the path
def stonebank(t0, t1, rim, ytop, holes=()):
    ts = even(t0, t1, 20, 2.2); curb("coping", ts, rim, lambda t: rim(t) + .4, lambda t: ytop(t) - .75, ytop); rail(even(t0, t1, 20, 2.6), lambda t: rim(t) + .2, ytop, .95, 2.4)
    foot = lambda t: rim(t) + .4 + (ytop(t) - .5 - RT(t)) * .92
    for a, b in cut(t0, t1, holes):
        ts = even(a, b, 22, 2.2)
        for i in range(3): f = lambda k: (lambda t: rim(t) + .4 + (foot(t) + .5 - rim(t) - .4) * k); g = lambda k: (lambda t: ytop(t) - .35 + (RT(t) - .55 - ytop(t) + .35) * k); strip("stone", ts, f(i / 3), g(i / 3), f((i + 1) / 3), g((i + 1) / 3), up=1, along=True)
    return foot
ySW, yN = rimy(rimS, 15.4), rimy(rimN, 13.2)
def stairs_out(tc, w, rim, ytop, dstart=None):       # a flight down the stone bank with side walls and rails
    t0, t1 = tc - w / 2 / speed(tc, 20), tc + w / 2 / speed(tc, 20); y1 = float(RT(tc)); H = WALK - y1; n = int(np.ceil(H / .175)); r = H / n; d = float(rim(np.array([tc]))[0]) + .1; ts = np.array([t0, tc, t1])
    for i in range(n): strip("riser", ts, d + i * .29, WALK - (i + 1) * r, d + i * .29, WALK - i * r, sgn=1); strip("tread", ts, d + i * .29, WALK - (i + 1) * r, d + (i + 1) * .29, WALK - (i + 1) * r, up=1)
    e = d + n * .29
    for t in (t0, t1): fin("coping", t, [(d - .3, y1 - .6), (e + .2, y1 - .6), (e + .2, y1 + .35), (d, WALK + .35), (d - .3, WALK + .35)], .22)
    for t in np.linspace(t0, t1, 4): a, b = P(t, d, WALK + .95), P(t, e, y1 + .95); bar("steel", a, b, .06); [bar("steel", a + (b - a) * k - UP * .95, a + (b - a) * k, .05) for k in np.linspace(0, 1, 6)]
    return t0, t1
def gapped(t0, t1, rim, ytop, holes, extra=()):      # the stone bank with the flights cut out of coping and slope
    ed = [t0] + [v for h in holes for v in h] + [t1]
    for a, b in zip(ed[::2], ed[1::2]): stonebank(a, b, rim, ytop, extra)
hS = stairs_out(133.1, 3.0, rimS, ySW); hN = stairs_out(287.6, 3.4, rimN, yN)
PO0, PO1 = 150.1, 153.55                               # the vehicle gate through the south-west bank, straight behind the race
gapped(SW0 - .1, PS0, rimS, ySW, [hS], [(PO0, PO1)]); gapped(PN1, N1 + .1, rimN, yN, [hN])

# ---- the race and the gate behind it: open to the sky between the rows, then under the walk and out through the bank
fS = lambda t: rimS(t) + .4 + (ySW(t) - .5 - RT(t)) * .92
def race():
    q = np.array([RA0, (RA0 + RA1) / 2, RA1]); yo = float(RT(151.8)); L = lambda d: G0 + (yo - G0) * np.clip((d - 4) / 24, 0, 1)
    A_ = lambda k: (lambda d: RA0 + (PO0 - RA0) * np.clip((d - 13.5) / 8, 0, 1)) if k == 0 else (lambda d: RA1 + (PO1 - RA1) * np.clip((d - 13.5) / 8, 0, 1))
    D = np.r_[2.0, 6, 10, 13.5, 17.5, 21.5, 25.5, 29.6]; l, r = A_(0), A_(1); e = [float(l(d)) for d in D], [float(r(d)) for d in D]
    for i in range(len(D) - 1): a, b = D[i], D[i + 1]; put("path", face(quad(P(e[0][i], a, L(a)), P(e[1][i], a, L(a)), P(e[1][i + 1], b, L(b)), P(e[0][i + 1], b, L(b))), UP))
    top = lambda t, d: min(YB - 14 * RS + 1.0 + max(0, d - 2.3) / .8 * RS, YB + 1.0) if d < 14.2 else 6.0
    for s, E in ((1, e[0]), (-1, e[1])):
        for i in range(len(D) - 1):
            a, b = D[i], D[i + 1]; dn = ell(E[i])[1]; S_ = V3(-dn[1], 0, dn[0]) * s
            if a >= 21: ya, yb = [max(L(d) - .2, min(6.0, float(ySW(E[i]) - .35 - (d - rimS(E[i]) - .4) / .92)) + .25) for d in (a, b)]
            else: ya, yb = top(E[i], a), top(E[i + 1], b)
            put("conc", face(quad(P(E[i], a, L(a) - .3), P(E[i + 1], b, L(b) - .3), P(E[i + 1], b, yb), P(E[i], a, ya)), S_))
    ts = np.array([RA0, 150., RA1]); strip("conc", ts, 14.2, 5.7, 14.2, WALK + 1.0, sgn=-1); strip("conc", ts, 14.2, WALK + 1.0, 14.4, WALK + 1.0, up=1); strip("conc", ts, 14.4, WALK, 14.4, WALK + 1.0, sgn=1)
    U = np.array([P(e[0][3], 14.2, 5.7), P(e[1][3], 14.2, 5.7), P(e[1][5], 21.6, 5.7), P(e[0][5], 21.6, 5.7)]); put("under", face(quad(*U), DN))
    # the frame of the gate, standing out of the stone: a pale lintel and two legs
    n_ = ell(151.8)[1]; N_ = V3(n_[0], 0, n_[1]); S_ = V3(-n_[1], 0, n_[0]); m = (P(PO0, 22.0) + P(PO1, 22.0)) / 2; w = np.linalg.norm(P(PO1, 22.0) - P(PO0, 22.0)) / 2
    put("coping", box(m + UP * 6.1, S_ * (w + .5), UP * .42, N_ * .55))
    for s in (-1, 1):
        for d0, d1 in ((22.0, 29.4),): a, b = m + S_ * s * (w + .1) + UP * 5.7, P(PO1 if s > 0 else PO0, 29.4, float(RT(152)) + .15); beam_ = beam(a, b, .5, .5); put("coping", beam_)
race()
_k = lambda t: (ySW(t) - .35 - 6.45) / (ySW(t) + .2 - RT(t)); _f = lambda t: rimS(t) + .4 + (fS(t) + .5 - rimS(t) - .4) * _k(t)      # the stone goes on over the gate, down to its lintel, as in the air photo of the north-west
strip("stone", even(PO0 - .05, PO1 + .05, 22, 2.2), lambda t: rimS(t) + .4, lambda t: ySW(t) - .35, _f, 6.45, up=1, along=True)
for t, rm, yt in ((PS0, rimS, ySW), (PN1, rimN, yN)):      # the ends of the banks beside the two passages
    r_, y_, g_ = float(rm(np.array([t]))[0]) + .3, float(yt(np.array([t]))[0]), float(RT(t)); fin("conc", t, [(r_ - 5.2, G0), (r_ + .5 + (y_ - .5 - g_) * .92, g_ - .5), (r_, y_ - .1), (r_ - 5.2, YB - .5)], .2)
for t, d0 in ((RA0, 2.75), (RA1, 2.2)): wallline(t, [(d0 - .1, G0 - .1), (14.3, G0 - .1), (14.3, YB + 1.0), (d0 - .1, YB - 14 * RS + 1.0)], .2)
wallline(SW0, [(4.6, G0 - .1), (14.4, G0 - .1), (14.4, YB + .15), (4.6, YB - 12 * RS + .35)]); wallline(N1, [(.7, G0 - .1), (11.2, G0 - .1), (11.2, YB - RS + .15), (.7, YB - 13 * RS + .15)])
ts = even(SW0, RA0, 4, 2.4); curb("conc", ts, lambda t: FS(t) - .22, FS, G0 - .1, yFS); ts = even(RA1, PS0, 2, 2.4); curb("conc", ts, 1.95, 2.2, G0 - .1, YB - 14 * RS + .12); ts = even(PN1, N1, 1, 2.4); curb("conc", ts, .55, .8, G0 - .1, YB - 13 * RS + .12)

# ---- the grass banks: south from the track walk up to the rim walk, north-east and east from the boards
GA = .56                                                # paths at the grass: a hand over the turf
F = pc([-70, 28, 34, 41, 46, 52, 60, 72, 100, 120, 131], [.05, .05, .5, 2.0, 3.6, 4.8, 5.2, 5.3, 5.2, 4.9, 4.5])       # the line of the boards
FI = pc([46.8, 60, 90, 120, 130, 140, 146.2, 150, 152.4, 153.4], [.2, .2, .55, .85, .47, .2, -.86, -1.5, -1.75, -1.5])       # inner edge of the track walk
rimS2 = pc([75.7, 79.5, 83, 86.9, 90.6, 94.4, 98.5, 102.8, 111.8, 120.8, 127.2, 131.05], [26.7, 26.6, 26.0, 24.95, 23.9, 23.05, 22.5, 22.1, 21.0, 18.9, 17.7, 17.0]); yS = pc([72, 75.7, 79.4, 83, 86.9, 90.6, 94.4, 102.8, 111.8, 120.8, 127.2, 131.05], [11.2, 11.0, 9.6, 8.1, 6.8, 5.8, 5.4, 5.4, 5.6, 5.9, 6.4, WALK])
rimE = pc([-69.55, -65.2, -55.8, -46.4, -38, -32.3, -27, -21.8, -15.1, -12.5, -8.75], [10.0, 9.9, 11.3, 13.0, 14.0, 14.5, 14.7, 14.9, 17.2, 18.4, 19.6]); yE = pc([-69.55, -65, -55.8, -46.4, -32, -21.8, -15.1, -12.5, -8.75], [WALK, 5.8, 5.2, 4.9, 5.7, 6.6, 7.8, 8.6, 9.95])
# the open block in the east: rows along a flat arc of its own
ARC = (np.array([-133.77, -131.10]), 255.68); _a = np.arange(14, 50, .02); EB = Frame(_a, ARC[0] + ARC[1] * np.stack([np.cos(np.radians(_a)), np.sin(np.radians(_a))], 1), False, ARC[0])
E0, E1 = 18.81, 43.8; BE0, BE1 = -8.75, 75.7           # its two ends, in its own degrees and the ring's
def onring(d, a=np.linspace(17, 46, 60)):              # a line at offset d from the block's front as a line round the ground
    q = ARC[0] + (ARC[1] + (d(a) if callable(d) else d))[..., None] * np.stack([np.cos(np.radians(a)), np.sin(np.radians(a))], 1) if callable(d) else ARC[0] + (ARC[1] + d) * np.stack([np.cos(np.radians(a)), np.sin(np.radians(a))], 1)
    t, e = td(q); t = np.where(t > 180, t - 360, t); return pc(t, e)
W2 = onring(-2.0); YF = 4.55                           # outer face and level of the walk along the block's foot
RAMPS = [(14.6, 19.15), (46.95, 51.4)]
ts = even(BE1, SW0, 14, 2.6); bank("grass", ts, lambda t: F(t) + .5, GA, rimS2, yS, 5, .15)
strip("path", ts, rimS2, yS, lambda t: rimS2(t) + 3.0, yS, up=1); curb("conc", ts, lambda t: rimS2(t) - .15, lambda t: rimS2(t) + .1, lambda t: yS(t) - .4, lambda t: yS(t) + .06); strip("conc", ts, lambda t: rimS2(t) + 3.0, lambda t: yS(t) - .8, lambda t: rimS2(t) + 3.0, yS, sgn=1)
ts = even(-69.55, BE0, 10, 2.6); bank("grass", ts, .7, GA, rimE, yE, 4, .15); strip("path", ts, rimE, yE, lambda t: rimE(t) + 3.4, yE, up=1); curb("conc", ts, lambda t: rimE(t) - .15, lambda t: rimE(t) + .1, lambda t: yE(t) - .4, lambda t: yE(t) + .06); strip("conc", ts, lambda t: rimE(t) + 3.4, lambda t: yE(t) - .8, lambda t: rimE(t) + 3.4, yE, sgn=1)
for a, b in cut(BE0, BE1, RAMPS):
    ts = even(a, b, 8, 2.6); bank("grass", ts, lambda t: F(t) + .5, GA, W2, YF - .05, 3, .1)
ts = even(-69.55, 46.8, 1, 2.8); strip("path", ts, lambda t: F(t) - .05, GA, lambda t: F(t) + .52, GA, up=1); strip("path", ts, lambda t: F(t) - .05, .3, lambda t: F(t) - .05, GA, sgn=-1)
ts = even(46.8, 153.4, 3, 2.4); E_ = lambda t: np.where(t < 131, F(t) + .52, np.where(t < 148, FS(np.clip(t, 131, 148)) - .1, 2.35)); strip("path", ts, FI, GA, E_, GA, up=1); strip("path", ts, FI, .3, FI, GA, sgn=-1); fin("path", 46.8, [(.2, .3), (4.4, .3), (4.4, GA), (.2, GA)], .1)
ts = even(153.4, 360 - 69.55, 0, 2.6); strip("path", ts, -.05, GA, 2.3, GA, up=1); strip("path", ts, -.05, .3, -.05, GA, sgn=-1)      # the strip at the foot of the stands
# ---- the ramps from the grass through the bank, in under the block
def ramp(t0, t1):
    tm = (t0 + t1) / 2; f0 = float(F(np.array([tm]))[0]) + .1; w = float(W2(np.array([tm]))[0]); G = lambda d: GA + max(0, d - f0) * .152; D = [f0 - .1, f0 + 2, (f0 + w) / 2, w, w + 4, w + 8.0]
    for a, b in zip(D[:-1], D[1:]):
        put("ramp", face(quad(P(t0, a, G(a)), P(t1, a, G(a)), P(t1, b, G(b)), P(t0, b, G(b))), UP))
        if a < w:
            g = lambda d: GA + (YF - .05 - GA) * np.clip((d - f0 - .4) / (w - f0 - .4), 0, 1) + .55
            for t in (t0, t1): fin("coping", t, [(a, G(a) - .5), (b, G(b) - .5), (b, max(g(b), G(b) + .3)), (a, max(g(a), G(a) + .3))], .3)
        else:
            for t, s in ((t0, 1), (t1, -1)): n = ell(t)[1]; put("under", face(quad(P(t, a, G(a) - .3), P(t, b, G(b) - .3), P(t, b, YF), P(t, a, YF)), np.array([-n[1], 0, n[0]]) * s))
    q = np.array([t0, t1]); strip("under", q, w, YF - .3, w + 8.1, YF - .3, up=-1); pwall("under", t0, t1, w + 8.0, G(w + 8) - .2, YF - .2, doors=[tm], w=1.6, h=2.3, deep=1.2)
    strip("coping", q, w - .05, YF - .75, w - .05, YF + .5, sgn=-1); strip("coping", q, w - .05, YF - .75, w + .3, YF - .75, up=-1); strip("under", q, w + .3, YF - .75, w + .3, YF, sgn=1)
for a, b in RAMPS: ramp(a, b)
# ---- the block
sl = lambda t: rimE(t) + 3.4 + (yE(t) - .5 - RT(t)) * .92; ts = even(-69.55, -59.5, 14, 2.4); [strip("stone", ts, lambda t, k=i / 3: rimE(t) + 3.4 + (sl(t) + .5 - rimE(t) - 3.4) * k, lambda t, k=i / 3: yE(t) + (RT(t) - .55 - yE(t)) * k, lambda t, k=(i + 1) / 3: rimE(t) + 3.4 + (sl(t) + .5 - rimE(t) - 3.4) * k, lambda t, k=(i + 1) / 3: yE(t) + (RT(t) - .55 - yE(t)) * k, up=1, along=True) for i in range(3)]
use(EB); DB = .8; RB = .42; YE0 = 4.92
BL = pc([18.75, 20.25, 22.96, 26.16, 29.34, 32.89, 36.29, 39.6, 42.32, 43.93], [9.7, 11.2, 14.0, 15.75, 16.9, 17.4, 16.4, 14.9, 12.6, 11.7])
AI = [19.96, 23.04, 26.41, 29.48, 33.0, 36.31, 39.39, 42.46]
tier(E0, E1, 21, 0, DB, YE0, RB, aisles=AI, clip=lambda t, d: d <= BL(t) + .02, base=YF - .2)
tt = np.linspace(E0, E1, 4000); nr = np.floor((BL(tt) + .02) / DB).astype(int); e = np.r_[0, np.flatnonzero(np.diff(nr)) + 1, len(tt) - 1]
# the walk round the back of the block, read on the survey photo of May 1990 with its heights from the two air photos: it climbs with the ends of the rows to
# 14 m in the middle and falls to the banks either side. Under it slopes of grey stone, and in the middle a wall between two wing walls with a paved yard before it
use(RING); _a = np.linspace(18.85, 43.9, 40); _t = np.array([float(td(ARC[0] + (ARC[1] + float(BL(a))) * np.array([np.cos(np.radians(a)), np.sin(np.radians(a))]))[0][0]) for a in _a]); _t = np.where(_t > 180, _t - 360, _t); YB_ = lambda a: YE0 + RB * BL(a) / DB - .06; use(EB)
YW = pc(np.r_[-21.8, -15.1, -12.5, _t[::3], 79.4, 83, 86.9, 90.6], np.r_[6.6, 7.8, 8.6, YB_(_a)[::3], 9.6, 8.1, 6.8, 5.8])
runs = [(tt[a], tt[b], int(nr[a])) for a, b in zip(e[:-1], e[1:]) if tt[b] - tt[a] > .01]
for a, b, n in runs:          # the walk's edge along the stepped ends of the rows
    ts = even(a, b, 14, 2.9); strip("path", ts, n * DB, YB_, lambda a: BL(a) + .4, YB_, up=1); strip("riser", ts, n * DB, YE0 + (n - 1) * RB - .1, n * DB, YB_, sgn=-1)
for (a, b, n), (_, _, m) in zip(runs[:-1], runs[1:]):
    lo, hi = sorted((n, m)); s_ = 1 if n < m else -1; nn = ell(b)[1]; put("riser", face(quad(P(b, lo * DB, YE0 + (lo - 1) * RB - .1), P(b, hi * DB, YE0 + (lo - 1) * RB - .1), P(b, hi * DB, YB_(b)), P(b, lo * DB, YB_(b))), np.array([-nn[1], 0, nn[0]]) * s_))
for t, n in ((E0, runs[0][2]), (E1, runs[-1][2])): fin("conc", t, [(-.2, 2.6), (n * DB + .2, 2.6), (n * DB + .2, YE0 + (n - 1) * RB + 1.0), (-.2, YE0 + 1.0)], .22)
ts = even(E0, E1, 0, 2.7); strip("path", ts, -2.0, YF, .02, YF, up=1); strip("riser", ts, 0, YF - .1, 0, YE0, sgn=-1); curb("coping", ts, -2.0, -1.8, YF - .5, YF + .35); rail(even(E0, E1, 0, 2.7), -1.9, YF + .35, .7, 2.7, mid=False)
for t in (E0, E1): a, b = P(t, -1.9, YF), P(t, -.2, YF); bar("steel", a + UP * 1.05, b + UP * 1.05, .05); bar("steel", a + UP * .55, b + UP * .55, .05)
use(RING)
OL = pc([-21.8, -19, -15.5, -12.6, -10.1, -6.6, 0, 6.8, 13.1, 18.2, 25.2, 31.4, 38.1, 45.4, 54.3, 62.7, 69.4, 74.7, 77.6, 80.8, 84.1, 86.6, 90.6], [18.3, 20.4, 22.4, 23.1, 23.3, 23.9, 26.1, 28.1, 29.8, 30.9, 32.7, 33.6, 34.2, 34.4, 34.2, 33.4, 31.9, 30.4, 29.8, 29.0, 28.2, 27.6, 26.95]); BR = onring(lambda a: BL(a) + .35, np.linspace(18.75, 43.93, 60)); bb = lambda t: np.where(t < BE0, rimE(t) + 3.3, np.where(t > BE1 - .3, rimS2(np.maximum(t, 75.7)) + 2.9, BR(t)))
FE = pc([-21.8, -15.5, -10.5, -7.5, -3, 3.2, 9, 15.1, 18.5, 45, 51.1, 58.6, 66.9, 75.3, 80.3, 84.4, 90.6], [19.2, 23.8, 26.5, 28.6, 31.9, 34.5, 36.6, 37.8, 38.6, 41.4, 41.9, 41.5, 38.8, 34.7, 32.0, 29.8, 27.6]); WG = (18.5, 45.0)       # foot of the stone; the wing walls
for a, b in ((-21.8, BE0), (BE0, BE1), (BE1, 90.6)): ts = even(a, b, 30, 2.8); strip("path", ts, bb, YW, OL, YW, up=1)
for a, b in ((-21.8, WG[0]), (WG[1], 90.6)):
    ts = even(a, b, 36, 2.4); curb("coping", ts, lambda t: OL(t) - .02, lambda t: OL(t) + .22, lambda t: YW(t) - .4, lambda t: YW(t) + .15); rail(ts, lambda t: OL(t) + .1, lambda t: YW(t) + .15, .95, 2.4)
    for i in range(3): m = lambda k: ((lambda t: OL(t) + .2 + (FE(t) - OL(t) - .2) * k), (lambda t: YW(t) - .1 + (RT(t) - .3 - YW(t) + .1) * k)); strip("stoneg", ts, *m(i / 3), *m((i + 1) / 3), up=1, along=True)
ts = even(WG[0], WG[1], 33, 2.7); strip("conc", ts, OL, lambda t: RT(t) - .4, OL, lambda t: YW(t) - .35, sgn=1); curb("coping", ts, lambda t: OL(t) - .2, lambda t: OL(t) + .06, lambda t: YW(t) - .35, lambda t: YW(t) + .9); rail(ts, lambda t: OL(t) - .07, lambda t: YW(t) + .9, .22, 2.7, mid=False)
strip("path", ts, OL, lambda t: RT(t) + .03, 40.3, lambda t: RT(t) + .03, up=1)
for t in WG: o, y, f, g = float(OL(np.array([t]))[0]), float(YW(np.array([t]))[0]), float(FE(np.array([t]))[0]), float(RT(np.array([t]))[0]); fin("conc", t, [(o - .1, g - .4), (f + .3, g - .4), (f + .3, g + .45), (o + .3, y + .15), (o - .1, y + .15)], .3)
for t in (-2.0, 4.5, 11.0, 17.6, 24.5, 31.5, 39.3, 47.0, 54.8, 61.8, 68.9, 75.5): p = P(t, float(OL(np.array([t]))[0]) - .35, float(YW(np.array([t]))[0])); nn = ell(t)[1]; q = V3(nn[0], 0, nn[1]); bar("steel", p, p + UP * 5.2, .12); put("lampcase", box(p + UP * 5.25 - q * .3, V3(-nn[1], 0, nn[0]) * .16, UP * .09, q * .42))      # the lamp posts along its edge
# thin fences on the grass where the block's ends meet the banks
for t, d0, d1, ya, yb in ((BE0, .8, 7.9, GA, 4.0), (BE1, 6.0, 12.9, GA, 4.3)):
    for k in range(5): a, b = [P(t, d0 + (d1 - d0) * j / 5, ya + (yb - ya) * j / 5) for j in (k, k + 1)]; [bar("steel", a + UP * h, b + UP * h, .05) for h in (.5, 1.0)]; bar("steel", a, a + UP * 1.0, .06)
# ---- the boards at the grass and the low wall with a rail in front of the stands
def boards(t0, t1, line, seq, L=6.0):
    ts = even(t0, t1, 2, L); i = 0
    for a, b in zip(ts[:-1], ts[1:]):
        q = even(a, b - .12 / speed(a, 2), 2, 3.0); c = seq[i % len(seq)]; i += 1; curb(c, q, line, lambda t: line(t) + .07, GA + .06, GA + .98)
        for t in (a, (a + b) / 2): p = P(t, float(line(np.array([t]))[0]) + .13, GA); bar("steel", p, p + UP * .95, .07)
boards(-69.5, 14.5, F, ["b_white", "b_red", "b_white", "b_white", "b_red", "b_orange", "b_red", "b_red", "b_white", "b_green", "b_white"]); boards(19.2, 46.8, F, ["b_red", "b_orange", "b_red", "b_white", "b_white", "b_green"]); boards(51.5, 131.0, F, ["b_white", "b_white", "b_blue", "b_white", "b_red", "b_white", "b_yellow"])
def gate(t0, t1, line, y=GA, h=1.05):                  # a steel gate: frame, kick plate, bars
    ts = even(t0, t1, 0, 2.2); d = line if callable(line) else (lambda t: np.broadcast_to(float(line), np.shape(t))); curb("steel", ts, d, lambda t: d(t) + .04, y + .08, y + .5)
    q = P(ts, d(ts) + .02, y)
    for a, b in zip(q[:-1], q[1:]):
        bar("steel", a + UP * h, b + UP * h, .06); bar("steel", a, a + UP * h, .08); m = int(np.linalg.norm(b - a) / .16); [bar("steel", a + (b - a) * k / m + UP * .5, a + (b - a) * k / m + UP * h, .025) for k in range(1, m)]
    bar("steel", q[-1], q[-1] + UP * h, .08)
gate(14.7, 19.05, F); gate(47.0, 51.35, F); gate(RA0 + .15, RA1 - .15, 2.5)
ts = np.array([RA1, 153.4]); curb("conc", ts, lambda t: np.interp(t, [RA1, 153.4], [2.2, 0.0]), lambda t: np.interp(t, [RA1, 153.4], [2.4, .18]), .3, 1.15); rail(ts, lambda t: np.interp(t, [RA1, 153.4], [2.3, .09]), 1.15, .45, 2.0, mid=False)
FG = [(164.1, 165.9), (204.0, 206.5), (253.0, 255.2)]   # gates in the wall: the two stair passages and the players' race
for a, b in cut(153.4, 360 - 69.6, FG): ts = even(a, b, 0, 2.5); curb("conc", ts, 0.0, .18, .3, 1.15); rail(ts, .09, 1.15, .45, 2.5, mid=False)
for a, b in FG: gate(a, b, .07)
# the lawn inside
ts = np.linspace(0, 360, 361); w = ts - 360 * (ts > 290.4); L_ = np.where((w >= 46.8) & (w <= 153.4), FI(w) + .06, np.where(w < 46.8, F(w), 0.0)); q = P(ts, L_, G0); c = np.array([CEN[0], G0, CEN[1]]); put("turf", face(np.stack([np.broadcast_to(c, q[1:].shape), q[:-1], q[1:]], 1), UP))

# ================================================================================================ the lie of the land round the bowl
# heights solved on both air photos: (x, z, y); the far land keeps the map's own heights from 150 m out
LANDPT = [(-95, -60, 3.4), (-120, -60, 3.3), (-150, -40, 3.0), (-110, -100, 3.3), (-140, -120, 2.8), (-90, -130, 3.3), (-70, -165, 3.0), (-100, -20, 3.4), (75, -213, 1.6), (30, -200, 2.2), (-10, -185, 2.8), (60, -190, 2.2), (35, 104, 2.5), (51, 100, 4.0), (-29, 88, 3.0), (5, 100, 2.6), (141, 42, 4.6), (127, 54, 4.5),
          (194.7, -104.8, 4.4), (196.7, -89.5, 4.8), (242.5, -133, 2.5), (184, -154, 2.7), (-98, 32, 3.4), (-110, 10, 3.4)]
BKS = os.environ.get("BRUCE_SRC", GR + "bruce"); k1 = Kit(BKS + "/bruce_backdrop_part1.glb"); SITE = np.load(HERE + "/site_1990.npz"); _v = np.unique(np.concatenate([p.V[p.keep].reshape(-1, 3) for p in k1.find("bg_near_ground", "ground") if not p.node.endswith("_1990")]).round(3), axis=0)
RIN, ROUT = 60.0, 250.0                                # the land is laid new out to ROUT m from the middle
from scipy.interpolate import RBFInterpolator
_q = SITE["land"].astype(float); _tr = np.arange(0, 360, 6.0); _w = np.where(_tr > 290, _tr - 360, _tr); _p = P(_tr, 40.0)
_X = np.concatenate([_p[:, [0, 2]], np.array(LANDPT)[:, :2], _q[:, [0, 2]]]); _Y = np.concatenate([RT(_w), np.array(LANDPT)[:, 2], _q[:, 1]]); _s = np.r_[np.full(len(_p), .02), np.full(len(LANDPT), .2), np.full(len(_q), .02)]
FAR = RBFInterpolator(_X / 100, _Y, kernel="linear", smoothing=_s)
_ed = np.arange(-75, 291, 1.0); foS, foN = [np.array(f(_ed)) for f in (lambda t: rimS(t) + .4 + (ySW(t) - .5 - RT(t)) * .92, lambda t: rimN(t) + .4 + (yN(t) - .5 - RT(t)) * .92)]
_e = np.select([_ed < -60, _ed < -21.8, _ed < 90.6, _ed < SW0, _ed < PS0, _ed < PN1], [sl(_ed), rimE(_ed) + 3.4, OL(_ed) + .2, rimS2(_ed) + 3.0, foS, 20.0], foN); _h = np.select([_ed < -60, _ed < -21.8, _ed < 90.6, _ed < SW0, _ed < PS0, _ed < PN1], [RT(_ed), yE(_ed) - .12, RT(_ed), yS(_ed) - .12, RT(_ed), RT(_ed)], RT(_ed))
def tdf(X, Z):       # (t, d) of many places at once
    from scipy.spatial import cKDTree
    q = np.stack([np.ravel(X), np.ravel(Z)], 1); i = cKDTree(RING.p).query(q)[1]; w = q - RING.p[i]; d = (w * RING.n[i]).sum(1); t = RING.t[i]; return np.where(t > 290.4, t - 360, t), d
def GY(x, z):        # the ground's height anywhere round the bowl
    X, Z = np.broadcast_arrays(np.atleast_1d(np.asarray(x, float)), np.atleast_1d(np.asarray(z, float))); t, d = tdf(X, Z); e, h, r = np.interp(t, _ed, _e), np.interp(t, _ed, _h), RT(t); f = FAR(np.stack([X.ravel(), Z.ravel()], 1) / 100)
    n = np.where(d < e, h - 1.2 * (e - d), h + (r - h) * np.clip((d - e) / np.maximum(36 - e, 3), 0, 1)); k = np.clip((d - 36) / 14, 0, 1); k = k * k * (3 - 2 * k); return (n * (1 - k) + f * k).reshape(X.shape)
def gy1(x, z): return float(GY(x, z)[0])

# ================================================================================================ the roofed stand of 1977
# the roof's two edges, places from both air photos of 1990, heights solved on four ground photos and the masts' elbows, which stand at the back edge: (t, d, y); highest in the middle, falling to the field, ends cut square
RF_ = np.array([(167.49, 12.14, 15.37), (169.93, 11.00, 15.69), (175.93, 10.90, 16.42), (182.11, 10.95, 17.07), (188.36, 11.20, 17.63), (194.7, 11.69, 18.08), (201.22, 12.32, 18.41), (207.81, 12.85, 18.58), (214.27, 13.00, 18.59), (220.9, 12.66, 18.41), (227.42, 12.01, 18.01), (233.63, 11.46, 17.41), (239.94, 11.22, 16.54), (246.05, 11.08, 15.43), (250.49, 10.53, 14.43)])
RR_ = np.array([(167.5, 25.44, 18.56), (168.31, 25.72, 18.79), (173.73, 27.47, 20.10), (179.85, 29.22, 21.19), (186.64, 30.82, 22.03), (194, 32.11, 22.61), (201.62, 32.91, 22.93), (209.58, 33.16, 23.03), (217.5, 32.80, 22.90), (225.39, 31.87, 22.52), (232.66, 30.54, 21.86), (239.53, 28.92, 20.89), (246.11, 27.09, 19.54), (250.54, 25.73, 18.33)])
def fit(P_, c, deg=4): q = np.polyfit((P_[:, 0] - 209) / 42, P_[:, c], deg); return lambda t: np.polyval(q, (np.asarray(t, float) - 209) / 42)
rfd, rfy, rrd, rry = fit(RF_, 1), fit(RF_, 2), fit(RR_, 1), fit(RR_, 2); TR0, TR1 = 167.2, 250.6
RY = lambda t, d: rfy(t) + (rry(t) - rfy(t)) * (d - rfd(t)) / (rrd(t) - rfd(t))      # the roof's top at any place
RM = pc([PS0, 168, 174, 181, 189, 200, 209, 218, 228, 238, 246, 252, PN1], [21.7, 22.8, 25.2, 27.3, 29.1, 30.9, 31.3, 30.7, 28.9, 26.7, 24.4, 22.0, 20.7])      # the curved rim of the seats
# the section, triangulated on photos from three places in the ground: six front rows behind the fascia, a level front all the way along, two rows on top of it, a
# cross walk, then the long upper tier straight up to the rim. FG the forecourt behind (3 m over the arena, as on the plans of 1977), YU the level under the seats
FG, YU, M0, M1 = 3.4, 7.2, 169.2, 250.85
DK, RK, DM, YM, XW, DX = .8, .52, 18.1, 10.8, 10.0, 16.7; YD = lambda d: YM + RK * (d - DM) / DK          # upper tier: first row at DM; the cross walk at XW from DX
YDe = lambda d: 7.75 + .53 * (d - 13.9) / DK                                                            # the end blocks' upper rows; below them a cross walk at YU, then eight rows
END = lambda t: (np.asarray(t, float) < M0) | (np.asarray(t, float) > M1)
YRM = lambda t: np.where(END(t), YDe(RM(t)), YD(RM(t)))
WELL = [(169.75, M0, 171.7, 1, 1)] + [(t, t - 1.3, t + 2.0, 1, -1) for t in (179.4, 187.7, 200.3, 214.0, 228.1, 239.9)] + [(250.3, 248.35, M1, -1, -1)]      # stair, two sides, where the door lies from it, which side opens to the rows
SEG = list(zip([w[2] for w in WELL[:-1]], [w[1] for w in WELL[1:]])); ga = lambda m, d=14.: m / speed(209, d)
AF = [171.7 + ga(.75)] + [w[1] - ga(.75) for w in WELL[1:]]                                             # the short aisles of the front rows, one beside each opening
def edge_(ts, d0, y0, y1, h=.25): curb("coping", ts, d0 - .25, d0, y0, y1); rail(ts, d0 - .12, y1, h, 2.6, mid=h > .6)
RW = (XW - 5.9) / 7; row = lambda d: 5.9 + RW * np.floor((d - 11.1) / .8 + 1e-6); D3 = 11.1 + 3 * .8; sw = ga(.8, 15)       # seven rows between the front row and the cross walk; the doorways' landings lie level with the third
tier(M0, M1, 1, 10.3, .8, 5.4, .5, aisles=AF, base=4.9)
for (a, b), w0, w1 in zip(SEG, WELL[:-1], WELL[1:]):
    tier(a, b, 3, 11.1, .8, 5.9, RW, aisles=[x for x in AF if a < x < b], base=5.4)
    lo_, hi_ = (a if w0[3] > 0 or w0[2] - w0[0] > 1 else a), (w1[0] + sw if w1[3] > 0 else b); tier(lo_, hi_, 4, D3, .8, row(D3), RW, aisles=[w1[0]] if w1[3] > 0 else [], base=YU - .2)
for t, u, v in ((WELL[0][0], M0, WELL[0][0] + sw), (WELL[-1][0], WELL[-1][0] - sw, M1)): tier(u, v, 4, D3, .8, row(D3), RW, aisles=[t], base=YU - .2)
strip("tread", even(M0, M1, 17, 2.7), DX, XW, DM, XW, up=1); strip("riser", even(M0, M1, 17, 2.7), DX, XW - RW, DX, XW, sgn=-1); stand(M0, M1, 18, DM, DK, YM, RK, back=RM, aisles=[w[0] for w in WELL], base=XW)
def step3(t, d, y0, h, n): nn = ell(t)[1]; [put("tread", box(P(t, d - .22 * (n - j) / 2, y0 + h * j / n / 2), np.array([-nn[1], 0, nn[0]]) * .6, UP * h * j / n / 2, np.array([nn[0], 0, nn[1]]) * .22 * (n - j) / 2)) for j in range(1, n)]
for w in WELL: step3(w[0], DM, XW, YM - XW, 4); step3(w[0], DX, XW - RW, RW, 4); step3(w[0], D3, YU, row(D3) - YU, 3)       # the steps between the levels, up the line of the aisle
def hand(t, pts, h=1.0, mid=True):       # a handrail on posts along a sloping line at one t
    for (a, ya), (b, yb) in zip(pts[:-1], pts[1:]):
        p, q = P(t, a, ya), P(t, b, yb); m = max(1, int(np.ceil((b - a) / 1.5))); [bar("steel", p + UP * k, q + UP * k, .05) for k in ((h, h / 2) if mid else (h,))]; [bar("steel", p + (q - p) * j / m, p + (q - p) * j / m + UP * h, .05) for j in range(m + 1)]
def leaf(u, v, door, y1):        # the wall at the back of a pit, a door in it, a rail over it
    pwall("conc", u, v, DX, YU, y1, doors=[door], w=.82, h=2.08, deep=1.4, inside="dark"); rail(np.linspace(u, v, 3), DX + .08, y1, 1.0, 1.6)
    [bar("white", P(x, DX - .02, YU), P(x, DX - .02, YU + 2.08), .1) for x in (door - ga(.8, 16.7), door + ga(.8, 16.7))]; bar("white", P(door - ga(.8, 16.7), DX - .02, YU + 2.06), P(door + ga(.8, 16.7), DX - .02, YU + 2.06), .1)
SL = lambda d, o=0.: (d, row(D3) + RW * (d - D3) / .8 + o)
for t, w0, w1, sg, op in WELL:           # a doorway: a landing in the rows with a wall and a rail to the front, the stair up to the cross walk, and beside it the way in under the seats
    q = np.array([w0, (w0 + w1) / 2, w1]); strip("path", q, 11.4, YU, D3, YU, up=1); curb("conc", q, 11.25, 11.4, 5.0, YU + .06); rail(q, 11.33, YU + .06, 1.0, 1.4)
    for e in (w0, w1):
        if e in (M0, M1): continue
        o = (e == w1) == (op > 0); fin("conc", e, [(11.25, 5.0), (D3, 5.0), (D3, YU + (0 if o else .06)), (11.25, YU + (0 if o else .06))], .16); hand(e, [(11.33, YU), (12.65, YU)] if o else [(11.33, YU + .06), (D3, YU + .06)])
    st = t + sg * sw; far = w1 if sg > 0 else w0; u, v = sorted((st, far)); strip("path", np.array([u, v]), D3, YU, DX, YU, up=1)
    for e in (st, far): fin("conc", e, [(D3 - .1, YU - .1), (DX + .08, YU - .1), (DX + .08, XW + .3), SL(DX - .3, .42), SL(D3 - .1, .42)], .16); hand(e, [SL(D3, .42), SL(DX - .3, .42)], .55, False)
    leaf(u, v, (u + v) / 2, XW)
def slot(w0, w1, d0, door):       # the same way in, cut into an end block's upper rows
    q = np.array([w0, (w0 + w1) / 2, w1]); strip("path", q, d0, YU, DX, YU, up=1); y1 = YDe(DX) + .02
    for t in (w0, w1): fin("conc", t, [(d0 - .1, YU - .1), (DX + .1, YU - .1), (DX + .1, y1 + .4), (d0 + .1, YU + .45)], .16)
    leaf(w0, w1, door, y1)
# the end blocks over the stair passages
for t0, t1, al, ar, s0, s1, dr in ((PS0, M0, 163.98, 168.5, 167.5, M0, 168.4), (M1, PN1, 255.3, 251.55, M1, 252.55, 251.65)):
    tier(t0, t1, 8, 6.3, .8, 3.5, .46, aisles=[al, ar], base=3.0); ts = even(t0, t1, 13, 2.6); strip("tread", ts, 12.7, YU, 13.9, YU, up=1); strip("riser", ts, 12.7, 6.7, 12.7, YU, sgn=-1); edge_(even(t0, t1, 6, 2.5), 6.3, 2.95, 3.6, .75)
    A_, B_ = ((t0, s0) if t0 < 200 else (s1, t1)); n4 = 4; stand(A_, B_, n4, 13.9, DK, 7.75, .53, aisles=[al], base=YU); stand(t0, t1, 14, 13.9 + n4 * DK, DK, 7.75 + n4 * .53, .53, back=RM, aisles=[al], base=7.75 + (n4 - 1) * .53)
    slot(s0, s1, 13.9, dr); q = even(s0, s1, 17, 1.5); strip("tread", q, DX, YDe(DX) + .02, 13.9 + n4 * DK, YDe(DX) + .02, up=1)
edge_(even(M0, M1, 10, 2.7), 10.3, 4.8, 5.85)
for t in (M0, M1): fin("conc", t, [(6.05, 2.9), (10.3, 4.4), (12.7, 5.2), (13.9, 7.0), (13.9, 7.65), (12.7, 7.2), (6.05, 3.75)][:3] + [(12.7, 7.1), (6.05, 3.75)], .2); fin("conc", t, [(12.7, 5.2), (13.9, 5.2), (13.9, 7.5), (12.7, 7.1)], .2); [bar("steel", P(t, x, y + h_), P(t, x1, y1 + h_), .05) for (x, y), (x1, y1) in (((6.1, 3.75), (12.7, 7.1)), ((12.7, 7.1), (13.9, 7.5))) for h_ in (.5, .95)]; [bar("steel", P(t, x, y), P(t, x, y + .95), .05) for x, y in ((6.1, 3.75), (8.3, 4.87), (10.5, 5.98), (12.7, 7.1), (13.9, 7.5))]
DW_ = pc([PS0, 172, 180, 195, 209, 224, 240, 248, PN1], [18.6, 18.6, 19.2, 20.6, 21.6, 20.6, 18.9, 18.6, 18.6])        # the wall under the seats
UNDY = lambda t, d: np.where(END(t), np.where(d < 13.9, 3.5 + .575 * (d - 6.3), YDe(d)), np.where(d < DM - .01, XW + .3, YD(d))) - .62          # the soffit of the rows
def soffit(a, b, e0, n, W=None):       # the bare steps of the seating from below, out past the wall, as both photos from behind show it
    W = W or DW_; ts = even(a, b, 20, 2.8); at = lambda k: (lambda t: np.clip(e0 + k * DK, W(t), RM(t) + .1)); lo = lambda k: (lambda t: UNDY(t, e0 + k * DK + 1e-3))
    for i in range(n):
        if np.all(at(i)(ts) >= at(i + 1)(ts) - 1e-6): continue
        strip("step", ts, at(i), lo(i), at(i + 1), lo(i), up=-1); w = (at(i)(ts) > W(ts) + .01) & (at(i)(ts) < RM(ts) + .09); w = w[:-1] & w[1:]
        for q in np.flatnonzero(w): strip("step", ts[q:q + 2], at(i), lambda t: lo(i - 1)(t), at(i), lo(i), sgn=1)
soffit(M0, M1, DM - 5 * DK, 23)
for a, b in ((PS0, M0), (M1, PN1)):
    soffit(a, b, 13.9, 12, lambda t: np.full(np.shape(t), 18.3)); ts = even(a, b, 8, 2.8); strip("under", ts, 6.05, 2.9, 12.7, 6.1, up=-1); strip("under", ts, 12.7, 6.1, 13.9, 6.9, up=-1); strip("under", ts, 13.9, 6.9, 18.3, 6.9, up=-1); strip("under", ts, 18.3, 6.9, 18.3, lambda t: UNDY(t, 18.31), sgn=1)
# rim beam, the glazed gap over it, end walls of the deck
RUP = pc([PS0, 168, 177, 184, 191, 200, 225, 232, 241, 250, PN1], [.6, 1.2, 1.2, .9, .5, 0, 0, .5, .8, .8, .5])
RIM = lambda t: YRM(t) + np.where(END(t), .85, .5) + RUP(t)      # in the middle the glass starts right behind the backs of the last row; to both ends the wall under it stands higher, as in the photos from the field and from behind
ts = np.array(sorted(set(np.r_[even(PS0, PN1, 25, 2.2), M0 - .02, M0 + .02, M1 - .02, M1 + .02]))); curb("cream", ts, lambda t: RM(t) + .03, lambda t: RM(t) + .4, lambda t: YRM(t) - 1.1, lambda t: RIM(t))
strip("roofdark", ts, RM, lambda t: YRM(t) - 1.1, RM, lambda t: RIM(t), sgn=-1); strip("roofdark", ts, RM, lambda t: RIM(t), lambda t: RM(t) + .03, lambda t: RIM(t), up=1)      # its side to the seats is dark, as in the photos from the field: nothing pale shows between the last row and the roof
g0, g1 = TR0 + .1, TR1 - .1; ts = even(g0, g1, 25, 1.35); gd = lambda t: RM(t) + .2; gt = lambda t: RY(t, gd(t)) - .3
for s in (-1, 1): strip("glass", ts, lambda t: gd(t) + .02 * s, lambda t: RIM(t), lambda t: gd(t) + .02 * s, gt, sgn=s)
q0, q1 = P(ts, gd(ts), RIM(ts)), P(ts, gd(ts), gt(ts))
for a, b in zip(q0, q1): bar("steel", a, b, .09)
for a, b in ((PS0, g0), (g1, PN1)): rail(even(a, b, 22, 2.0), lambda t: RM(t) + .2, lambda t: RIM(t), .3, 2.0, mid=False)
def endwall(t):          # between the side stand and the end block: the passage's wall below, a parapet with a rail above
    e = float(RM(np.array([t]))[0]) + .4; D = [6.05, 9.4, 12.7, 13.9, 17.0, e]; Y = lambda d: 3.95 + .575 * (d - 6.3) if d < 12.8 else YDe(d) + .45
    fin("conc", t, [(1.0, .3), (6.05, .3), (6.05, 3.85), (1.0, 1.4)], .24)
    for a, b in zip(D[:-1], D[1:]): fin("conc", t, [(a, .3), (b, .3), (b, Y(b)), (a, Y(a))], .24); p, q = P(t, a, Y(a)), P(t, b, Y(b)); [bar("steel", p + UP * h_, q + UP * h_, .05) for h_ in (.35, .7)]; bar("steel", p, p + UP * .7, .05)
endwall(PS0); endwall(PN1)
# ---- the two stair passages under the end blocks: from the grass up two flights to the forecourt, which lies three metres higher
def passage(t0, t1, wall):
    q = np.array([t0, t1]); strip("path", q, .1, GA, 5.8, GA, up=1); d, y = 5.8, GA; r = (FG - GA) / 16
    for f in range(2):
        for i in range(8): strip("riser", q, d, y, d, y + r, sgn=-1); y += r; strip("tread", q, d, y, d + .29, y, up=1); d += .29
        if not f: strip("tread", q, d, y, d + 1.2, y, up=1); d += 1.2
    e = float(RM(np.array([(t0 + t1) / 2]))[0]) + .8; strip("path", q, d, FG, e + 1.5, FG, up=1); D = [6.05, 9.4, 12.7, 13.9, 18.3, 18.32, e]
    fin("conc", wall, [(.2, .3), (6.05, .3), (6.05, 2.95), (4.9, 2.95), (.2, 1.7)], .24); U = lambda d: 2.9 + .4812 * (d - 6.05) if d < 12.8 else (6.9 if d < 18.31 else YDe(d) - .62)
    for a, b in zip(D[:-1], D[1:]): fin("conc", wall, [(a, .3), (b, .3), (b, U(b)), (a, U(a))], .24)
    for k in (.33, .67):       # two handrails up the flights
        t = t0 + (t1 - t0) * k; pts = [(5.7, GA), (5.8 + 8 * .29, GA + 8 * r), (7.0 + 8 * .29, GA + 8 * r), (7.0 + 16 * .29, FG)]
        for (a, ya), (b, yb) in zip(pts[:-1], pts[1:]): p, q_ = P(t, a, ya), P(t, b, yb); bar("steel", p + UP * .95, q_ + UP * .95, .05); m = max(1, int((b - a) / 1.3)); [bar("steel", p + (q_ - p) * j / m, p + (q_ - p) * j / m + UP * .95, .05) for j in range(m + 1)]
    strip("cream", q, e, FG + 3.0, e, YDe(e) - .3, sgn=1); strip("cream", q, e - .2, FG + 3.0, e - .2, YDe(e) - .6, sgn=-1); strip("cream", q, e - .2, FG + 3.0, e, FG + 3.0, up=-1)
passage(PS0, PS1, PS1); passage(PN0, PN1, PN0)
# ---- the low rows at the grass, the concourse behind them, its back wall under the deck's front; the players' stair between the two dugouts
LW, YC = .8, 2.55; Q0, Q1 = 168.6, 249.6; RACE = (204.75, 1.9 / 1.73); DU = [(194.7, 201.9), (207.9, 215.4)]
for a, b in cut(Q0, Q1, DU + [(RACE[0] - RACE[1], RACE[0] + RACE[1])]):
    tier(a, b, 5, 1.2, .8, .8, .35, aisles=[x for x in (178.5, 189.4, 230.2, 241.4) if a < x < b], base=.3)
    for t in (a, b): fin("conc", t, [(1.1, .3), (5.2, .3), (5.2, YC), (1.1, 1.15)], .16)
ts = even(Q0, Q1, 5, 2.7); L0 = [(RACE[0] - RACE[1], RACE[0] + RACE[1])]
for a, b in cut(Q0, Q1, L0): u = even(a, b, 5, 2.7); strip("path", u, 5.2, YC, 10.95, YC, up=1); strip("riser", u, 5.2, 2.2, 5.2, YC, sgn=-1)
u = np.array(L0[0]); strip("path", u, 5.2, YC, 10.95, YC, up=1)
for i in range(12): r = (YC - GA) / 12; strip("riser", u, 1.6 + i * .3, GA + i * r, 1.6 + i * .3, GA + (i + 1) * r, sgn=-1); strip("tread", u, 1.6 + i * .3, GA + (i + 1) * r, 1.9 + i * .3, GA + (i + 1) * r, up=1)
for t in u: fin("conc", t, [(.2, .3), (5.2, .3), (5.2, YC + .9), (1.2, 1.7), (.2, 1.3)], .2)
for a, b in DU:                # a dugout: floor at the grass, bench, flat roof on posts; two rows behind it
    u = even(a, b, 2, 2.6); strip("path", u, .2, GA, 3.2, GA, up=1); curb("conc", u, 3.2, 3.4, .3, 2.75); slab("flatroof", u, .7, 3.5, 2.75, 2.85, .16); curb("white", u, .62, .7, 2.55, 2.9); curb("bench", u, 2.6, 3.0, GA, GA + .45)
    for t in u[1:-1]: p = P(t, .8, GA); bar("steel", p, p + UP * 2.05, .09)
    for t in (a, b): fin("conc", t, [(.7, .3), (3.4, .3), (3.4, 2.7), (.7, 2.6)], .14)
    strip("tread", u, 3.4, 1.85, 4.4, 1.85, up=1); strip("riser", u, 4.4, 1.85, 4.4, 2.2, sgn=-1); strip("tread", u, 4.4, 2.2, 5.2, 2.2, up=1)
for w, s in ((PS1, 1), (PN0, -1)):    # short flights from the passages up onto the concourse, along the deck's front
    n = 12; r = (YC - GA) / n; g = .3 / speed(w, 5.5)
    for i in range(n): a, b = w + s * i * g, w + s * (i + 1) * g; q = np.array(sorted((a, b))); strip("tread", q, 4.7, GA + (i + 1) * r, 6.05, GA + (i + 1) * r, up=1); p0, p1 = P(a, 4.7, GA + i * r), P(a, 6.05, GA + i * r); nn = ell(a)[1]; put("riser", face(quad(p0, p1, p1 + UP * r, p0 + UP * r), np.array([nn[1], 0, -nn[0]]) * s * (1 if (P(a + .1, 5)[[0, 2]] - P(a, 5)[[0, 2]]) @ np.array([-nn[1], nn[0]]) > 0 else -1)))
    e = w + s * n * g; q = np.array(sorted((e, Q0 if s > 0 else Q1))); strip("path", q, 4.7, YC, 6.05, YC, up=1); q = even(min(w, Q0 if s > 0 else Q1), max(w, Q0 if s > 0 else Q1), 4.6, 2.0); lv = lambda t: GA + (YC - GA) * np.clip((t - w) * s / (n * g), 0, 1); curb("conc", q, 4.5, 4.7, .3, lambda t: lv(t) + 1.0); strip("path", q, .3, GA - .004, 4.6, GA - .004, up=1)
strip("cream", even(PS1, M0, 6, 2.6), 6.1, .5, 6.1, 2.9, sgn=-1); strip("cream", even(M1, PN0, 6, 2.6), 6.1, .5, 6.1, 2.9, sgn=-1)
for t, s in ((M0, 1), (M1, -1)): n_ = ell(t)[1]; u_ = P(t + .1 * s, 8) - P(t, 8); put("cream", face(quad(P(t, 6.1, YC), P(t, 10.95, YC), P(t, 10.95, 4.9), P(t, 6.1, 3.0)), u_))
DO = list(np.linspace(175.5, 200.5, 4)) + [RACE[0]] + list(np.linspace(211, 244, 5)); pwall("cream", M0, M1, 10.95, YC, 4.95, doors=DO, w=.95, h=2.1, deep=.5, inside="bluedoor")
SH = [(a + b) / 2 for a, b in zip(DO[:-1], DO[1:])]
for t in SH: w = 2.4 / speed(t, 11); q = np.array([t - w, t, t + w]); curb("counter", q, 10.6, 10.94, YC, YC + 1.0); strip("shutter", q, 10.92, YC + 1.0, 10.92, YC + 2.2, sgn=-1); curb("white", q, 10.5, 10.94, YC + 2.25, YC + 2.4)
for t in np.linspace(M0 + 1.2, M1 - 1.2, 25):
    if all(abs(t - x) > 1.2 for x in DO): p = P(t, 8.6, YC); bar("steel", p, p + UP * 2.2, .14)
strip("under", even(M0, M1, 10, 2.8), 10.05, 4.8, 10.95, 4.8, up=-1); curb("cream", even(M0, M1, 10, 2.7), 8.3, 10.06, 4.72, 4.86)

# ---- the roof: a thin sheet between its two edges, two low ribs along it, joints over the beams, lamps along the lip
BEAMS = [167.35, 171.0, 176.4, 181.8, 187.5, 193.5, 200.4, 207.2, 214.1, 221.8, 228.2, 234.3, 240.8, 246.3, 250.15]
ts = np.array(sorted(set(np.r_[even(TR0, TR1, 22, 2.2), BEAMS]))); fr = lambda k: (lambda t: rfd(t) + (rrd(t) - rfd(t)) * k); yr = lambda k, o=0.: (lambda t: rfy(t) + (rry(t) - rfy(t)) * k + o)
strip("roof", ts, fr(0), yr(0), fr(1), yr(1), up=1, along=True); strip("soffit", ts, fr(0), yr(0, -.22), fr(1), yr(1, -.22), up=-1, along=True)
strip("roofedge", ts, fr(0), yr(0, -.45), fr(0), yr(0, .06), sgn=-1); strip("roofedge", ts, fr(0), yr(0, -.45), lambda t: fr(0)(t) + .12, yr(0, -.45), up=-1); strip("roofedge", ts, lambda t: fr(0)(t) + .12, yr(0, -.45), lambda t: fr(0)(t) + .12, yr(0, -.2), sgn=1); strip("roofedge", ts, fr(1), yr(1, -.4), fr(1), yr(1, .06), sgn=1); strip("roofedge", ts, lambda t: fr(1)(t) - .12, yr(1, -.4), fr(1), yr(1, -.4), up=-1)
for t in (TR0, TR1): fin("roofedge", t, [(float(fr(0)(t)), float(yr(0, -.45)(t))), (float(fr(1)(t)), float(yr(1, -.45)(t))), (float(fr(1)(t)), float(yr(1, .08)(t))), (float(fr(0)(t)), float(yr(0, .08)(t)))], .16)
for k in (.26, .63): curb("roofrib", ts, lambda t: fr(k)(t) - .16, lambda t: fr(k)(t) + .16, yr(k, -.02), yr(k, .17), bottom=False)
for t in BEAMS:
    a, b = P(t, float(fr(.02)(t)), float(yr(.02)(t))), P(t, float(fr(.98)(t)), float(yr(.98)(t))); bar("roofseam", a + UP * .03, b + UP * .03, .16, .08)
    m_ = (a + b) / 2; bar("steeldark", a - UP * .42, m_ - UP * .55, .24, .42); bar("steeldark", m_ - UP * .55, P(t, float(RM(np.array([t]))[0]) + .2, float(RY(t, float(RM(np.array([t]))[0]) + .2))) - UP * .62, .26, .6); c = P(t, float(RM(np.array([t]))[0]) + .2); 
    if g0 <= t <= g1: y0_ = float(YRM(np.array([t]))[0]) + .5; bar("steeldark", c + UP * y0_, c + UP * (float(RY(t, float(RM(np.array([t]))[0]))) - .3), .3)
for k in (.12, .4, .52, .78): q = P(ts, fr(k)(ts), yr(k, -.34)(ts)); [bar("steeldark", a, b, .12, .2) for a, b in zip(q[:-1], q[1:])]
for t in even(TR0 + 1.2, TR1 - 1.2, 12, 1, n=31):         # the round floodlights along the lip, 32 of them
    n_ = ell(t)[1]; N_ = V3(n_[0], 0, n_[1]); p = P(t, float(fr(0)(t)) + .1, float(yr(0)(t))); bar("steel", p, p + UP * .5, .07); a = -N_ * .8 - UP * .6; c = p + UP * .6; put("lampcase", tube(c - a * .22, c + a * .1, .2, .3, 10)); v = np.linspace(0, 2 * np.pi, 11); e1 = np.cross(a, UP); e1 /= np.linalg.norm(e1); e2 = np.cross(a, e1); R = c + a * .101 + .27 * (np.cos(v)[:, None] * e1 + np.sin(v)[:, None] * e2); put("br_flood", face(np.stack([np.broadcast_to(c + a * .101, R[1:].shape), R[:-1], R[1:]], 1), a))
# ---- five leaning masts, nine cables each to the roof, a pair down to the rim, two heavy stays to the ground
def taper(mat, a, b, wa, wb):
    a, b = np.array(a, float), np.array(b, float); u = (b - a) / np.linalg.norm(b - a); s = np.cross(u, UP) if abs(u[1]) < .99 else V3(1, 0, 0); s = np.cross(u, V3(-u[2], 0, u[0]) + 1e-9) if 0 else np.cross(u, V3(u[2], 0, -u[0]) + V3(1e-6, 0, 0)); s /= np.linalg.norm(s); w = np.cross(u, s); A = [a + (s * i + w * j) * wa / 2 for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; B = [b + (s * i + w * j) * wb / 2 for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; c = (a + b) / 2
    for i in range(4): f = quad(A[i], A[(i + 1) % 4], B[(i + 1) % 4], B[i]); put(mat, face(f, f.mean((0, 1)) - c))
    put(mat, face(quad(*B), u)); put(mat, face(quad(*A), -u))
def cable(a, b, r=.035, mat="cable"): put(mat, tube(a, b, r, r, 4))
MAST = [((-83.2, FG, -39.6), (-81.89, 20.08, -39.05), (-91.78, 36.19, -42.18)), ((-77.2, FG, -64.5), (-74.95, 22.8, -63.03), (-84.02, 38.59, -67.34)), ((-65.7, FG, -87.3), (-64.14, 24.01, -85.71), (-71.97, 39.24, -90.25)), ((-51.1, FG, -108.0), (-48.89, 22.55, -106.12), (-56.82, 38.19, -111.24)), ((-32.0, FG, -125.6), (-30.32, 19.86, -123.64), (-38.05, 35.51, -129.44))]      # foot, elbow and tip, solved with the roof
for i, (b, e, t) in enumerate(MAST):
    b, e, t = [np.array(v, float) for v in (b, e, t)]; taper("mast", b + UP * .25, e, .45, .95); taper("mast", e, t, .95, .42); put("conc", box(b + UP * .1, V3(.9, 0, 0), UP * .2, V3(0, 0, .9))); tb, db = td(b[[0, 2]]); tb, db = float(tb[0]), float(db[0])
    put("mast", box(t, V3(.3, 0, 0), UP * .3, V3(0, 0, .3)))
    for bm in BEAMS[i * 3:i * 3 + 3]:
        for k in (.16, .47, .80): q = P(bm, float(fr(k)(bm)), float(yr(k, .05)(bm))); cable(t, q); put("steel", box(q + UP * .1, V3(.12, 0, 0), UP * .12, V3(0, 0, .12)))
    te = float(td(e[[0, 2]])[0][0])
    for s in (-1, 1): w = te + s * 3.2 / speed(te, 28); cable(t, P(w, float(RM(np.array([w]))[0]) + .45, float(YRM(np.array([w]))[0]) + .5), .05); g_ = P(tb + s * 5.0 / speed(tb, db + 11), db + 11.5, FG); cable(t, g_ + UP * .3, .07); put("conc", box(g_ + UP * .15, V3(.5, 0, 0), UP * .3, V3(0, 0, .5)))
# ---- the struts at both ends, spread from the roof's end down to a concrete buttress on the rim
for t0, bt, bd, by in ((TR0, 164.6, 22.4, 14.2), (TR1, 254.2, 21.4, 14.0)):
    F_ = P(bt, bd, by); y0_ = YDe(bd) - 1.0; n_ = ell(bt)[1]; N_ = V3(n_[0], 0, n_[1]); S_ = V3(-n_[1], 0, n_[0]); put("cream", box(V3(F_[0], (y0_ + by) / 2, F_[2]), S_ * .55, UP * (by - y0_ + .5) / 2, N_ * 1.3))
    for k, r in ((.02, .2), (.26, .17), (.63, .17), (.98, .2)): q = P(t0, float(fr(k)(t0)), float(yr(k, -.2)(t0))); put("mast", tube(F_ + N_ * (k - .5) * 1.2, q, r, r, 10))

# ================================================================================================ behind the roofed stand, and the small buildings round the ring
UO = YU - 4.3; YY = lambda t, d: YDe(d) if END(t) else YD(d)      # UO: what stood on the level under the seats, measured with that level at 4.3
WA, WB = 167.0, 251.2; ts = even(WA, WB, 20, 2.8); pwall("cream", WA, WB, DW_, YU, lambda t: UNDY(t, DW_(t)) + .1, doors=[178.9, 191, 204.5, 211.9, 225, 238.2, 246], w=1.5, h=2.4, sgn=1, deep=1.2)
def col(t):          # a blade under the rake: a tapering column and the raker that carries the rim
    r = float(RM(np.array([t]))[0]); w = float(DW_(np.array([t]))[0]); s = lambda d: float(YY(t, d)) - .72; c = w + 3.2
    fin("cream", t, [(w - .2, FG - .4), (w + 1.5, FG - .4), (c, s(c) - 1.6), (c, s(c)), (w - .2, s(w - .2))], .6); fin("cream", t, [(w, s(w)), (w, s(w) - 2.2), (c, s(c) - 1.9), (r + .3, s(r) - .5), (r + .3, s(r))], .6)
CO = sorted(set(BEAMS) - {250.15, 167.35} | {168.0, 249.8})          # one under each beam of the roof (their places in the photo from behind)
for t in CO: col(t)
SF = lambda t, d0, d1, y, mat="path": slab(mat, even(*t, 26, 2.8), d0, d1, y, y, .3, under="under")
for a, b in ((PS1, WA), (WB, PN0)): pwall("cream", a, b, DW_, FG - .3, lambda t: UNDY(t, DW_(t)) + .1, sgn=1)      # and on to the passages
SF((WA, WB), DW_, lambda t: np.minimum(RM(t) + 1.5, 31.0), YU)
def block(t0, t1, d1, top, y0, out_, base=True):       # a white upper box over a set-back ground floor of brick
    a, b = [P(t, d1)[[0, 2]] for t in (t0, t1)]; c, d = [P(t, max(float(DW_(np.array([t]))[0]) + 3.4, 18.1 + (top + 1.1 - YM) * DK / RK))[[0, 2]] for t in (t0, t1)]; u = b - a; L = np.linalg.norm(u); u /= L; n = np.array([u[1], -u[0]]); n *= np.sign(n @ (a - c)); return a, b, c, d, u, n, L
# ---- north and south end blocks: two plain white rooms each with a slot between them, dark flat roof with small white plant
for t0, t1, d1, top, slot in ((241.0, 250.7, 27.7, 8.8 + UO, 245.6), (167.2, 176.3, 28.7, 10.0 + UO, 172.2)):
    a, b, c, d, u, n, L = block(t0, t1, d1, top, YU, 0); y0 = YU if t0 > 200 else YU + .9; s = L * (slot - t0) / (t1 - t0)
    facade(a, a + u * (s - .35), y0, top, "white", (), n); facade(a + u * (s + .35), b, y0, top, "white", (), n); put("dark", box(V3(*(a + u * s - n * .5)[[0]], (y0 + top) / 2, (a + u * s - n * .5)[1]), V3(u[0], 0, u[1]) * .36, UP * (top - y0) / 2, V3(n[0], 0, n[1]) * .1))
    facade(a, c, y0, top, "white", (), -u); facade(b, d, y0, top, "white", (), u); P4 = [a, b, d, c]; poly("flatroof", [tuple(p) for p in P4], top - .35); poly("under", [tuple(p) for p in P4], y0, up=-1)
    for p, q, D_ in ((a, b, -n), (a, c, u), (b, d, -u)): facade(p, q, top - .35, top, "white", (), D_)
    g = a - n * 1.6; h = b - n * 1.6; facade(g, h, FG - .3, y0, "brickred", [(L * k - 1.1, L * k + 1.1, FG + .05, FG + 2.4, .5, "dark", "under") for k in (.2, .5, .8)], n); facade(g, c, FG - .3, y0, "brickred", (), -u); facade(h, d, FG - .3, y0, "brickred", (), u)
    for k in np.linspace(.08, .92, 4): p = a + u * L * k - n * .5; put("cream", box(V3(p[0], (FG - .3 + y0) / 2, p[1]), V3(u[0], 0, u[1]) * .2, UP * (y0 - FG + .3) / 2, V3(n[0], 0, n[1]) * .2))
    for t in (t0, t1): w_ = float(DW_(np.array([t]))[0]) - .3; e_ = max(w_ + 3.7, 18.1 + (top + 1.1 - YM) * DK / RK); fin("white", t, [(w_, y0), (e_, y0), (e_, top), (w_, float(YY(t, w_)) - .7)], .12)
    for k, m_ in ((.2, 1.6), (.42, 2.4), (.7, 1.4), (.86, 3.0)): p = a + u * L * k - n * m_; put("plant", box(V3(p[0], top - .05, p[1]), V3(u[0], 0, u[1]) * .5, UP * .4, V3(n[0], 0, n[1]) * .45))
# ---- the two long middle blocks: a grey roof falling outwards, a sloping band of blue panes in white frames, a white fascia, brick paving below
for t0, t1 in ((181.8, 201.2), (215.0, 235.6)):
    ts = even(t0, t1, 31, 2.4); dw = lambda t: DW_(t) + 3.3; strip("flatroof", ts, dw, 9.0 + UO, 31.2, 8.55 + UO, up=1); strip("white", ts, 31.2, 8.45 + UO, 31.2, 8.7 + UO, sgn=1); strip("white", ts, 31.05, 8.7 + UO, 31.2, 8.7 + UO, up=1); strip("white", ts, 31.05, 8.5 + UO, 31.05, 8.7 + UO, sgn=-1)
    strip("bluepane", ts, 31.2, 8.5 + UO, 33.0, 5.95 + UO, up=1); strip("white", ts, 33.0, 5.0 + UO, 33.0, 6.05 + UO, sgn=1); strip("white", ts, 32.85, 6.05 + UO, 33.0, 6.05 + UO, up=1); strip("under", ts, 30.2, 5.0 + UO, 33.0, 5.0 + UO, up=-1)
    for t in even(t0, t1, 32, 1.25): a, b = P(t, 31.2, 8.55 + UO), P(t, 32.98, 6.02 + UO); bar("white", a, b, .42, .1)
    m = len(DO); dn = list(np.linspace(t0 + 1.4, t1 - 1.4, 6)); pwall("cream", t0, t1, 30.2, FG - .02, 5.0 + UO, doors=dn, w=1.3, h=2.5, sgn=1, deep=.35, inside="pane")
    for t in (t0, t1): d_ = float(dw(np.array([t]))[0]); fin("cream", t, [(d_, FG - .3), (30.2, FG - .3), (30.2, 5.0 + UO), (33.0, 5.0 + UO), (33.0, 6.0 + UO), (31.2, 8.6 + UO), (d_, 9.0 + UO)], .2)
    for k, w_, dd in ((.08, 1.6, 3.2), (.2, 2.6, 2.2), (.34, 1.4, 3.4), (.46, 2.8, 2.4), (.6, 1.2, 3.6), (.7, 2.2, 2.0), (.88, 1.8, 3.0)):       # plant on the roof
        t = t0 + (t1 - t0) * k; d_ = float(dw(np.array([t]))[0]) + dd; p = P(t, d_, 9.35 + UO); nn = ell(t)[1]; put("plant", box(p, V3(-nn[1], 0, nn[0]) * w_ / 2, UP * .55, V3(nn[0], 0, nn[1]) * .7))
# ---- the wide stairs from the forecourt up to that level, a grey-roofed lobby over each head with a coloured sign strip
def bigstair(t0, t1, sign, d0=31.0):
    n = 22; r = (YU - FG) / n; q = np.array([t0, (t0 + t1) / 2, t1]); d, y = d0, YU
    strip("path", q, lambda t: np.minimum(RM(t) + 1.4, 30.9), YU, d0, YU, up=1)
    for i in range(n):
        strip("riser", q, d, y - r, d, y, sgn=1); y -= r; w = .29 if i != 12 else 1.4; strip("tread", q, d, max(y, FG), d + w, max(y, FG), up=1); d += w
    for t in (t0, t1): fin("coping", t, [(24.5, FG - .3), (d + .1, FG - .3), (d + .1, FG + .95), (d0 + 13 * .29 + 1.4, YU - 13 * r + 1.0), (d0 + 12 * .29, YU - 12 * r + 1.0), (d0, YU + 1.0), (24.5, YU + 1.0)], .24)
    t = (t0 + t1) / 2; pts = [(d0, YU), (d0 + 12 * .29, YU - 12 * r), (d0 + 12 * .29 + 1.4, YU - 13 * r), (d, FG)]
    for (a, ya), (b, yb) in zip(pts[:-1], pts[1:]): p, q_ = P(t, a, ya), P(t, b, yb); bar("steel", p + UP * .95, q_ + UP * .95, .06); [bar("steel", p + (q_ - p) * k / 3, p + (q_ - p) * k / 3 + UP * .95, .06) for k in range(4)]
    q = even(t0 - .6, t1 + .6, 28, 2.4); f = lambda t: DW_(t) + 3.2; slab("flatroof", q, f, 30.6, 8.0 + UO, 7.8 + UO, .35); curb("white", q, 30.55, 30.7, 7.2 + UO, 8.05 + UO)
    s = (t1 - t0) / 2; m_ = (t0 + t1) / 2
    for c, a, b in ((sign[0], t0 - .5, m_), (sign[1], m_, t1 + .5)): curb(c, np.linspace(a, b, 3), 30.7, 30.76, 7.25 + UO, 7.95 + UO)
    for t in (t0 - .3, t1 + .3): p = P(t, 30.2, YU); bar("cream", p, p + UP * 3.4, .35)
bigstair(177.2, 180.7, ("b_yellow", "b_orange")); bigstair(202.6, 206.5, ("b_green", "blueband")); bigstair(210.0, 213.7, ("b_orange", "b_yellow")); bigstair(236.6, 239.9, ("b_green", "blueband"))
# ---- the way down at the south end: a ramp of two long straight legs with pale parapets, from the level under the seats to the forecourt
q = np.array([176.35, 177.05]); strip("path", q, 27.0, YU, 35.4, YU, up=1); fin("coping", 176.35, [(28.7, YU - 1.1), (33.4, YU - 1.1), (33.4, YU + 1), (28.7, YU + 1)], .2)
def leg(a, b, ya, yb, n_, w=1.7):
    a, b = [np.array(v, float) for v in (a, b)]; u = (b - a) / np.linalg.norm(b - a); n_ = np.array([u[1], -u[0]]) * n_; m = 6; Q = [(a + (b - a) * k / m, ya + (yb - ya) * k / m) for k in range(m + 1)]; v = lambda p, y: V3(p[0], y, p[1])
    for (p, y), (q_, y1) in zip(Q[:-1], Q[1:]):
        put("path", face(quad(v(p, y), v(q_, y1), v(q_ + n_ * w, y1), v(p + n_ * w, y)), UP))
        for o in (-.2, w): r0, r1 = p + n_ * o, q_ + n_ * o; e = n_ * .2; V = [quad(v(r0, FG - .5), v(r1, FG - .5), v(r1, y1 + 1.0), v(r0, y + 1.0)), quad(v(r0 + e, FG - .5), v(r1 + e, FG - .5), v(r1 + e, y1 + 1.0), v(r0 + e, y + 1.0)), quad(v(r0, y + 1.0), v(r1, y1 + 1.0), v(r1 + e, y1 + 1.0), v(r0 + e, y + 1.0))]; put("coping", np.concatenate(V))
RA_, RB_ = np.array([-84.7, -46.6]), np.array([-87.2, -25.6]); u = (RB_ - RA_) / np.linalg.norm(RB_ - RA_); n_ = np.array([u[1], -u[0]]); n_ = n_ * np.sign(n_ @ np.array([-1.0, 0])); sg = np.sign(np.array([u[1], -u[0]]) @ n_)
YL = (YU + FG) / 2 + .1; leg(RA_, RB_, YU, YL, sg); leg(RB_ + n_ * 1.9, RA_ + n_ * 1.9, YL, FG + .06, -sg); e_ = RB_ + u * 1.6; c = [RB_ - n_ * .2, RB_ + n_ * 3.8, e_ + n_ * 3.8, e_ - n_ * .2]; put("path", face(quad(*[V3(p[0], YL, p[1]) for p in c]), UP))
for p, q_ in ((c[1], c[2]), (c[2], c[3]), (c[3], c[0])): put("coping", box(V3(*((p + q_) / 2)[[0]], (YL + FG + .5) / 2, ((p + q_) / 2)[1]), V3((q_ - p)[0], 0, (q_ - p)[1]) / 2, UP * (YL - FG + 1.5) / 2, V3(-(q_ - p)[1], 0, (q_ - p)[0]) / np.linalg.norm(q_ - p) * .1))
for t in (WA, WB): d_ = float(DW_(np.array([t]))[0]); w_ = min(float(RM(np.array([t]))[0]) + 1.5, 31.0); fin("coping", t, [(d_, FG - .3), (w_, FG - .3), (w_, YU + 1.0), (d_, YU + 1.0)], .2)
curb("coping", even(WA, 176.3, 24, 2.6), lambda t: np.minimum(RM(t) + 1.3, 30.8), lambda t: np.minimum(RM(t) + 1.5, 31.0), YU, YU + 1.0) if 0 else None

# ---- small buildings round the ring
def frame(x, z, ang): a = np.radians(ang); U = V3(np.cos(a), 0, np.sin(a)); return U, V3(-U[2], 0, U[0])
def hut(x, z, ang, L, W, h, wall, roof, fall=.4, doors=1, y=None):      # a plain shed: one-way roof, real door and hatch openings on its long side
    U, N = frame(x, z, ang); y = gy1(x, z) if y is None else y; c = V3(x, y, z); q = lambda s, w: (c + U * s + N * w)[[0, 2]]
    hol = [(L * (i + .5) / doors - .5, L * (i + .5) / doors + .5, y + .02, y + 2.05, .25, "dark", "steel") for i in range(doors)] if doors else []
    facade(q(-L / 2, -W / 2), q(L / 2, -W / 2), y - .4, y + h, wall, hol, -N[[0, 2]]); facade(q(-L / 2, W / 2), q(L / 2, W / 2), y - .4, y + h - fall, wall, (), N[[0, 2]])
    for s in (-1, 1): a, b = c + U * s * L / 2 - N * W / 2, c + U * s * L / 2 + N * W / 2; put(wall, face(quad(a - UP * .4, b - UP * .4, b + UP * (h - fall), a + UP * h), U * s))
    a = c + UP * (h + .06) - N * (W / 2 + .25); b = c + UP * (h - fall + .06) + N * (W / 2 + .25); put(roof, box((a + b) / 2, U * (L / 2 + .2), np.cross(U, (b - a) / np.linalg.norm(b - a)) * .06, (b - a) / 2))
def dome(x, z, ang, L=10.6, W=6.8, h=3.3, r=2.2):      # a white moulded kiosk: rounded plan, rounded shoulders, open hatches with counters on its long sides
    U, N = frame(x, z, ang); y = gy1(x, z); m = 7; a = np.linspace(0, np.pi / 2, m); pl = np.concatenate([np.stack([sx * (L / 2 - r) + r * np.cos(a + o), sz * (W / 2 - r) + r * np.sin(a + o)], 1) for sx, sz, o in ((1, 1, 0), (-1, 1, np.pi / 2), (-1, -1, np.pi), (1, -1, 1.5 * np.pi))]); pl = np.vstack([pl, pl[:1]])
    prof = [(0, -.4), (0, 1.0), (0, 2.5), (0, h - .55), (.12, h - .22), (.4, h - .05), (.9, h), (W / 2 - .05, h + .14)]; ring_ = []
    for e, yy in prof: s = np.array([max(1e-3, (L / 2 - e) / (L / 2)), max(1e-3, (W / 2 - e) / (W / 2))]); q = pl * s; ring_.append(V3(x, y + yy, z) + q[:, :1] * U + q[:, 1:] * N)
    hatch = [i for i in range(len(pl) - 1) if np.linalg.norm(pl[i + 1] - pl[i]) > 4]
    for j in range(len(ring_) - 1):
        for i in range(len(pl) - 1):
            f = quad(ring_[j][i], ring_[j][i + 1], ring_[j + 1][i + 1], ring_[j + 1][i]); o_ = f.mean((0, 1)) - V3(x, y + 1.5, z)
            if j == 1 and i in hatch and abs(pl[i][1] - pl[i + 1][1]) < .1:
                A_, B_, C_, D_ = ring_[j][i], ring_[j][i + 1], ring_[j + 1][i + 1], ring_[j + 1][i]; nn = np.sign(o_ @ N) * N; k = .16
                for p, q in ((0, k), (1 - k, 1)): put("dome", face(quad(A_ + (B_ - A_) * p, A_ + (B_ - A_) * q, D_ + (C_ - D_) * q, D_ + (C_ - D_) * p), o_))
                A2, B2, C2, D2 = A_ + (B_ - A_) * k, A_ + (B_ - A_) * (1 - k), D_ + (C_ - D_) * (1 - k), D_ + (C_ - D_) * k; put("dark", face(quad(A2 - nn * .6, B2 - nn * .6, C2 - nn * .6, D2 - nn * .6), nn))
                for p, q in ((A2, B2), (C2, D2), (B2, C2), (D2, A2)): g_ = quad(p, q, q - nn * .6, p - nn * .6); put("dome", face(g_, (A2 + C2) / 2 - nn * .3 - g_.mean((0, 1))))
                put("counter", box((A2 + B2) / 2 + nn * .12, (B2 - A2) / 2, UP * .04, nn * .25))
            else: put("dome", face(f, o_))
    put("steel", box(V3(x, y + h + .13, z), U * .05, UP * .03, N * (W / 2 - 1.2)))
dome(46.2, -163.4, 28); dome(128.6, -40.4, 97); dome(70.6, 57.7, 146); dome(-93.4, 22.0, 60)
# the long shelter along the top of the north-east bank: three straight lengths, back wall, open front, yellow ends, blue band under the roof edge
SHK = [-41.6, -34.9, -28.2, -21.5]; do = lambda t: float(np.interp(t, [SHK[0], SHK[-1]], [-3.2, -1.7]) + rimE(np.array([t]))[0])
for i, (a, b) in enumerate(zip(SHK[:-1], SHK[1:])):
    y = float(yE(np.array([(a + b) / 2]))[0]) + .05; A_, B_, C_, D_ = P(a, do(a)), P(b, do(b)), P(b, do(b) + 3.0), P(a, do(a) + 3.0); U = (B_ - A_) / np.linalg.norm(B_ - A_); N = np.cross(U, UP); N *= np.sign(N @ (D_ - A_)); L = np.linalg.norm(B_ - A_)
    put("path", box((A_ + C_) / 2 + UP * (y - .5), U * L / 2, UP * .5, N * 1.5)); put("cream", box((D_ + C_) / 2 + UP * (y + 1.2), U * L / 2, UP * 1.2, N * .08)); a_, b_ = (A_ + B_) / 2 - N * .5 + UP * (y + 2.95), (D_ + C_) / 2 + N * .25 + UP * (y + 2.45); put("white", box((a_ + b_) / 2, U * L / 2, np.cross(U, (b_ - a_) / np.linalg.norm(b_ - a_)) * .06, (b_ - a_) / 2)); put("blueband", box((A_ + B_) / 2 - N * .5 + UP * (y + 2.8), U * L / 2, UP * .22, N * .04))
    for k in np.linspace(.02, .98, 6): p = A_ + (B_ - A_) * k + N * .1; bar("steel", p + UP * y, p + UP * (y + 2.85), .1)
    for h_ in (.45,): put("bench", box((D_ + C_) / 2 - N * .45 + UP * (y + h_), U * (L / 2 - .4), UP * .04, N * .2)); [bar("steel", D_ + (C_ - D_) * k - N * .45 + UP * y, D_ + (C_ - D_) * k - N * .45 + UP * (y + h_), .06) for k in np.linspace(.05, .95, 8)]
    for e, w in ((A_, i == 0), (B_, i == 2)):
        if w: put("yellowp", box(e + N * 1.5 + UP * (y + 1.25), U * .07, UP * 1.25, N * 1.5))
# the scoreboard: a dark board nineteen metres long, 6 m deep, on two legs over the gravel
sa, sb = V3(79.1, 0, -146.7), V3(99.8, 0, -134.9); U = (sb - sa) / np.linalg.norm(sb - sa); N = np.cross(U, UP); N *= np.sign(N @ (V3(CEN[0], 0, CEN[1]) - sa)); L = np.linalg.norm(sb - sa); m_ = (sa + sb) / 2
put("sboard", box(m_ + UP * 9.45, U * L / 2, UP * 3.05, N * .55)); [put("dark", box(m_ + UP * (6.9 + 1.0 * i) + N * .57, U * (L / 2 - .5), UP * .34, N * .02)) for i in range(6)]
for k in (.17, .83): p = sa + U * L * k; y = gy1(p[0], p[2]); put("sboard", box(p + UP * (y + 6.4) / 2, U * .35, UP * (6.4 - y + .6) / 2, N * .35))
[bar("steel", sa + U * L * k - N * .7 + UP * 6.6, sa + U * L * k - N * .7 + UP * 12.3, .08) for k in np.linspace(.03, .97, 7)]; put("steel", box(m_ - N * .85 + UP * 6.4, U * L / 2, UP * .05, N * .35))
# sheds seen in the air photos: the two-part yellow one in the north, the row in the south-east, the yellow one in the west, the kiosks
_c, _d = P(31.4, 36.9), P(32.4, 36.9) - P(30.4, 36.9); hut(_c[0], _c[2], np.degrees(np.arctan2(_d[2], _d[0])) + 180, 3.8, 3.5, 2.7, "white", "flatroof", doors=1)      # the white shed in the yard behind the open stand
hut(61.2, -158.2, -80, 8.8, 4.4, 2.9, "yellowp", "blueroof", doors=2); hut(-84.6, 37.0, 62, 6.0, 4.6, 3.0, "yellowp", "cream", doors=2); hut(49.6, 69.8, 152, 6.4, 2.8, 2.7, "cream", "greenroof", doors=2)
hut(127.6, -84.6, 70, 5.4, 4.6, 2.9, "cream", "roofdark", doors=1); hut(-84.0, -134.0, 30, 3.6, 3.0, 2.8, "white", "white", doors=1)
# the turnstiles across the forecourt: a long flat canopy with white edges over a row of gates
a, b = V3(-86.6, 0, -125.8), V3(-103.8, 0, -95.4); U = (b - a) / np.linalg.norm(b - a); N = np.cross(U, UP); L = np.linalg.norm(b - a); m_ = (a + b) / 2; y = gy1(m_[0], m_[2]); put("flatroof", box(m_ + UP * (y + 3.0), U * L / 2, UP * .12, N * 2.5))
for s in (-1, 1): put("white", box(m_ + N * s * 2.55 + UP * (y + 2.95), U * (L / 2 + .1), UP * .3, N * .06)); put("white", box(m_ + U * s * L / 2 + UP * (y + 2.95), N * 2.6, UP * .3, U * .06))
for k in range(12):
    c = a + U * L * (k + .5) / 12
    if k % 4 == 1: put("cream", box(c + UP * (y + 1.4), U * 1.25, UP * 1.45, N * 1.3)); [put("pane", box(c + N * s * 1.31 + UP * (y + 1.6), U * .7, UP * .5, N * .02)) for s in (-1, 1)]
    else:
        for s in (-1.2, 0): bar("steel", c + U * s + UP * y, c + U * s + UP * (y + 1.05), .3); [bar("steel", c + U * s + UP * (y + h_), c + U * (s + .62) + UP * (y + h_), .05) for h_ in (.45, .75, 1.05)]
    for s in (-1, 1): bar("steel", c + U * L / 24 * s * .98 + UP * y, c + U * L / 24 * s * .98 + UP * (y + 2.95), .12)

# the white wall that holds the slope in the east, two white sheds and two shipping boxes in the south-east
a, b = V3(194.7, 0, -104.8), V3(196.7, 0, -89.5); y = min(gy1(a[0], a[2]), gy1(b[0], b[2])); put("white", box((a + b) / 2 + UP * (y + .9), (b - a) / 2, UP * 1.2, V3(.18, 0, 0))); hut(143.5, 40.5, 20, 5.2, 3.6, 2.7, "white", "white"); hut(128.0, 53.0, 100, 5.6, 3.2, 2.7, "white", "white")
for x, z, a, c in ((95.6, 77.5, 58, "b_red"), (93.2, 79.6, 58, "blueband")): U, N = frame(x, z, a); y = gy1(x, z); put(c, box(V3(x, y + 1.3, z), U * 3.0, UP * 1.3, N * 1.2)); [put(c, box(V3(x, y + 1.3, z) + U * s, U * .05, UP * 1.25, N * 1.24)) for s in np.arange(-2.7, 2.8, .6)]

# ---- the four light towers: a tapered tube, its foot pale, and a hooded head 14 m wide with rows of lamps, top at 60 m; (x, z, where the head looks, pale foot)
TW_ = ((130.2, -65.3, 151.6, 5.0), (44.5, 73.0, 257.0, 5.0), (-1.9, -154.8, 47.2, 16.0), (-102.2, 5.4, 5.2, 4.5))
for x, z, az, pale in TW_:
    y0 = gy1(x, z) - .3; c = V3(x, 0, z); F_ = V3(np.cos(np.radians(az)), 0, np.sin(np.radians(az))); S_ = np.cross(UP, F_); r = lambda y: 1.6 - .9 * (y - y0) / (52 - y0); ym = y0 + pale
    put("towerlow", tube(c + UP * y0, c + UP * ym, 1.72, r(ym) + .08, 16)); put("tower", tube(c + UP * ym, c + UP * 54, r(ym), r(54), 16)); put("tower", tube(c + UP * ym, c + UP * (ym + .02), r(ym) + .08, r(ym), 16))
    hw, y1, y2, dp = 7.0, 53.0, 60.0, 3.4; o = c + F_ * .9; pt = lambda s, d, y: o + S_ * s + F_ * d + UP * y; pl = [(-hw, 1.2), (hw, 1.2), (hw, -.9), (hw - 1.3, -2.2), (-hw + 1.3, -2.2), (-hw, -.9)]
    for y, m_ in ((y2, "towerhead"), (y2 - .25, "towerhead")): V = np.array([pt(s, d, y) for s, d in pl]); put(m_, face(np.stack([np.repeat(V[:1], 4, 0), V[1:-1], V[2:]], 1), UP if y == y2 else DN))
    for (s, d), (s1, d1_) in zip(pl[1:5], pl[2:6]): f = quad(pt(s, d, y2 - 2.0), pt(s1, d1_, y2 - 2.0), pt(s1, d1_, y2), pt(s, d, y2)); put("towerhead", face(f, f.mean((0, 1)) - pt(0, 0, y2 - 1)))
    f = quad(pt(-hw, 1.2, y2 - .3), pt(hw, 1.2, y2 - .3), pt(hw, 1.2, y2), pt(-hw, 1.2, y2)); put("towerhead", face(f, F_))
    for s in (-hw, hw): f = quad(pt(s, -.9, y1), pt(s, 1.0, y1), pt(s, 1.2, y2 - 1.9), pt(s, -.9, y2 - 1.9)); put("towerhead", face(f, S_ * np.sign(s)))
    for y in (y1, y1 + 2.4): put("steel", box(pt(0, -.55, y), S_ * hw, UP * .05, F_ * .55)); [bar("steel", pt(-hw, -1.1, y + h_), pt(hw, -1.1, y + h_), .06) for h_ in (.55, 1.05)]
    for s in np.linspace(-hw, hw, 6): bar("steel", pt(s, .1, y1), pt(s, .1, y2 - .2), .14); bar("steel", pt(s, -1.1, y1), pt(s, -1.1, y2 - 1.9), .08)
    for s in (-hw, -hw * .5, hw * .5, hw): bar("steel", pt(s, -.3, y1), c + UP * (y1 - 4.2) + S_ * np.sign(s) * .7, .16)
    for i in range(6):
        for j in range(12):
            if (i == 0 and not 2 < j < 9) or (i == 1 and not 0 < j < 11): continue
            q = pt(-hw + .7 + j * (2 * hw - 1.4) / 11, .95, y1 + .55 + i * 1.12); a = F_ * .86 - UP * .5; a /= np.linalg.norm(a); e = np.cross(S_, a); put("lampcase", box(q - a * .16, S_ * .36, e * .36, a * .16)); q = q + a * .02; put("lamps", face(quad(q - S_ * .33 - e * .33, q + S_ * .33 - e * .33, q + S_ * .33 + e * .33, q - S_ * .33 + e * .33), a))

# ------------------------------------------------------------------------------------------------ paints and files
from PIL import Image
def png(a): b = io.BytesIO(); Image.fromarray(np.clip(a, 0, 255).astype("u1")).save(b, "PNG"); return b.getvalue()
def noise(n=256, k=6, s=6.0):       # soft cloudy grain that tiles
    f = np.fft.fftfreq(n)[:, None] ** 2 + np.fft.fftfreq(n)[None] ** 2; q = np.real(np.fft.ifft2(np.fft.fft2(rng.normal(size=(n, n))) * np.exp(-f * n * k))); q2 = rng.normal(size=(n, n)); return q / q.std() * s * .7 + q2 * s * .3
def grain(rgb, s=5.0, k=6): return png(np.array(rgb, float)[None, None] * (1 + noise(s=s, k=k)[..., None] / 100))
def sheet(rgb, ribs=16, depth=.10):   # ribbed roof sheet: ribs run down the fall
    x = np.arange(256) / 256 * ribs * 2 * np.pi; r = 1 - depth * (np.cos(x) > .55); return png(np.array(rgb, float)[None, None] * (r[None, :, None] * (1 + noise(s=1.6)[..., None] / 100)))
def stones(rgb, joint, n=256, m=130):   # crazy stone: cells of many shades with pale joints, tiling
    p = rng.random((m, 2)) * n; g = np.stack(np.meshgrid(np.arange(n), np.arange(n)), -1).reshape(-1, 2)[:, None]; d = np.abs(g - p[None]); d = np.minimum(d, n - d); d = np.sqrt((d ** 2).sum(-1)); i = d.argmin(1); s = np.sort(d, 1); j = (s[:, 1] - s[:, 0] < 1.8)
    c = np.array(rgb, float) * rng.normal(1, .13, m)[:, None] * rng.normal(1, .035, (m, 3)); a = c[i]; a[j] = joint; return png(a.reshape(n, n, 3) * (1 + noise(s=4)[..., None] / 100))
def bricktex(rgb):
    a = np.zeros((256, 256, 3)) + np.array(rgb, float); r = rng.normal(1, .09, (32, 17))
    for i in range(32):
        for j in range(17): o = 8 if i % 2 else 0; a[i * 8:i * 8 + 8, max(0, j * 16 - o):j * 16 + 16 - o] *= r[i, j if j < 16 else 0]
        a[i * 8:i * 8 + 1] = a[i * 8:i * 8 + 1] * .5 + 80
    return png(a)
TEX = dict(conc=(grain((178, 174, 164)), 3.0), tread=(grain((172, 168, 158)), 3.0), riser=(grain((138, 134, 126)), 3.0), coping=(grain((206, 202, 190), 4), 3.0), path=(grain((196, 188, 170)), 4.0), ramp=(grain((160, 140, 120)), 4.0), backw=(grain((150, 146, 138)), 3.0),
           grass=(grain((76, 118, 50), 7.0, 14), 9.0), turf=(grain((69, 146, 41), 5.0, 14), 9.0), lawn=(grain((74, 100, 62), 6.0), 8.0), stone=(stones((172, 150, 128), (196, 188, 174)), 4.2), stoneg=(stones((142, 134, 118), (160, 154, 140)), 2.6), rimc=(grain((208, 200, 184), 4), 3.0), roof=(sheet((92, 84, 86), 12, .07), 4.8), soffit=(sheet((72, 71, 74), 12, .07), 4.8),
           cream=(grain((206, 196, 176), 4), 3.0), brickred=(bricktex((156, 98, 78)), 2.4))
FLAT = dict(steeldark=(52, 56, 62), pane=(40, 52, 60), bench=(150, 146, 138), counter=(206, 204, 196), shutter=(176, 178, 176), bluepane=(38, 48, 82), roofseam=(150, 141, 138), blueroof=(120, 132, 168), greenroof=(128, 146, 142), roofdark=(92, 88, 84), br_flood=(236, 238, 240), tower=(150, 160, 186), towerlow=(204, 204, 198), towerhead=(172, 178, 200), under=(112, 110, 104), step=(158, 150, 134), dark=(26, 27, 29), steel=(168, 170, 170), mast=(188, 198, 206), cable=(120, 124, 128), roofrib=(196, 188, 182), roofedge=(196, 200, 202), flatroof=(128, 128, 130), white=(224, 224, 220), plant=(214, 214, 210), bluedoor=(62, 92, 150), blueband=(70, 104, 160),
            b_white=(226, 226, 222), b_blue=(44, 92, 160), b_yellow=(232, 206, 70), b_red=(190, 54, 46), b_orange=(222, 110, 44), b_green=(60, 132, 84), sboard=(40, 44, 44), dome=(228, 230, 226), yellowp=(226, 200, 92), seatpost=(120, 120, 120), lampcase=(190, 192, 192))
SEATCOL = "seat_br_orange"
k = Kit(GR + "bruce/bruce.glb")          # only the file's frame is kept: every part and paint in it is dropped
k.drop("", ""); k.j["materials"] = []; k.j["images"] = []; k.j["textures"] = []; k.j["samplers"] = []
for m, (b, _) in TEX.items():
    if m in PARTS: k.paint(m, tex=b, rough=.98 if m == "roof" else .93)
for m, c in FLAT.items():
    if m in PARTS: k.paint(m, c, rough=.5 if m in ("steel", "mast", "white", "dome", "roofedge") else .85)
if "glass" in PARTS: k.paint("glass", (60, 74, 80), rough=.16, metal=.1, alpha=.22)
if "lamps" in PARTS: k.paint("lamps", (236, 238, 240), rough=.3)
def autouv(V, s):
    n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); L = np.linalg.norm(n, axis=1, keepdims=True); n = n / np.maximum(L, 1e-9); f = np.abs(n[:, 1]) > .7; h = np.stack([-n[:, 2], n[:, 0]], 1); h /= np.maximum(np.linalg.norm(h, axis=1, keepdims=True), 1e-6); u = (V[..., 0] * h[:, None, 0] + V[..., 2] * h[:, None, 1]); return np.where(f[:, None, None], V[..., [0, 2]], np.stack([u, -V[..., 1]], -1)) / s
tot = 0
for m, L in PARTS.items():
    assert m in TEX or m in FLAT or m in ("glass", "lamps"), m
    s = TEX[m][1] if m in TEX else 1.0
    for V, uv in L: tot += len(V); k.add(m, V, uv=(uv / s if uv is not None else autouv(V, s)) if m in TEX else None, node="bruce")
def headroom(S, V, h=2.2, f=0.):
    """Drops every seat with anything solid in the h metres over its floor (a cheek wall, a post, a canopy)."""
    lo, hi = V[..., [0, 2]].min(1), V[..., [0, 2]].max(1); q = S[:, [3, 11]] + S[:, [2, 10]] * f; y = S[:, 7]; bad = np.zeros(len(S), bool); cs = 2.0; cell = {}
    for i, c in enumerate(np.floor(q / cs).astype(int)): cell.setdefault(tuple(c), []).append(i)
    for c, ii in cell.items():
        ii = np.array(ii); b0 = np.array(c) * cs; m = (hi[:, 0] >= b0[0]) & (lo[:, 0] <= b0[0] + cs) & (hi[:, 1] >= b0[1]) & (lo[:, 1] <= b0[1] + cs) & (V[..., 1].max(1) > y[ii].min()); T = V[m]
        a, e1, e2 = T[:, 0], T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]; det = e1[:, 0] * e2[:, 2] - e1[:, 2] * e2[:, 0]; ok = abs(det) > 1e-9; a, e1, e2, det = a[ok], e1[ok], e2[ok], det[ok]
        dx = q[ii, 0][:, None] - a[:, 0]; dz = q[ii, 1][:, None] - a[:, 2]; u = (dx * e2[:, 2] - dz * e2[:, 0]) / det; v = (dz * e1[:, 0] - dx * e1[:, 2]) / det; yy = a[:, 1] + u * e1[:, 1] + v * e2[:, 1] - y[ii][:, None]
        bad[ii] = ((u >= -1e-3) & (v >= -1e-3) & (u + v <= 1.001) & (yy > .04) & (yy < h)).any(1)
    for x, y_, z in ((-14.0, 10.8, -129.0), (-14.6, 11.3, -129.6)): bad |= np.abs(S[:, [3, 7, 11]] - (x, y_, z)).max(1) < .35       # two under the slope of the stair's side wall (the game's own seat check)
    return S[~bad]
os.makedirs(OUT, exist_ok=True); k.save(OUT + "/bruce.glb"); S = np.array(SEATS, float); n0 = len(S); V_ = np.concatenate([v for q in PARTS.values() for v, _ in q]); S = headroom(headroom(S, V_), V_, f=.2); print(n0 - len(S), "seats left out under something"); S.astype("<f4").tofile(OUT + "/seats_%s.bin" % SEATCOL)
open(OUT + "/seat_tmpl.bin", "wb").write(open(GR + "york_park/seat_tmpl.bin", "rb").read()); print(tot, "triangles", len(S), "seats")

# ================================================================================================ the sports ground north-west of the stadium in 1990
# Read off the oblique of 18 April 1990 with its solved camera and, south of z -289, off the vertical of 10 May 1990 (the two agree within 2 m). Metres in the model.
NWZ = np.array([(28, -196), (28, -300), (52, -330), (66.5, -333), (118, -409.5), (91, -445), (88, -472), (125, -482), (142, -496), (166, -484), (240, -512), (330, -512), (330, -196)], float)      # what stood here in 1990 replaces what stands here today
def inpoly(P_, x, z):
    x, z = np.asarray(x, float), np.asarray(z, float); r = np.zeros(x.shape, bool)
    for (a, b), (c, d) in zip(P_, np.roll(P_, -1, 0)): r ^= ((b > z) != (d > z)) & (x < (c - a) * (z - b) / (d - b + 1e-12) + a)
    return r
_u = np.array([.9966, .0819]); _n0 = np.array([.0819, -.9966])      # along the row of courts, and up the courts
COURTS = [np.array(c) + _n0 * k for c in ((64.2, -288.6), (83.6, -286.8), (102.5, -285.1)) for k in (0, 39.6)]
CSUR = np.array([(52.6, -270.4), (109.8, -265.8), (116.6, -341.4), (58.6, -345.6)])      # the paved square they lie in, fenced all round
SHEL = [((57.6, -306.4), (72.4, -305.2)), ((75.2, -304.8), (91.7, -303.7)), ((94.6, -303.3), (109.7, -302.4)), ((112.5, -303.0), (125.9, -302.0))]      # the four white shelters between the rows
STRIP_ = [(148.3, -304.8), (220.2, -299.9), (219.3, -280.4), (148.4, -284.9)]; PADS = [[(177.5, -353.4), (196.7, -350.7), (196.1, -339.5), (176.1, -340.6)], [(126.6, -255.0), (127.6, -273.4), (135.6, -273.0), (134.4, -254.6)], [(149.2, -281), (152.4, -281), (152.4, -277.8), (149.2, -277.8)]]
RUNS = [[(227.1, -361.6), (230.2, -360.1), (216.6, -330.7), (212.5, -330.9)]]; PITS = [[(216.6, -330.7), (213.2, -324.8), (209.8, -325.4), (212.5, -330.9)]]
RUNL = [([(216.1, -352.8), (178.9, -355.5)], 1.4, "track"), ([(178.9, -355.5), (166.7, -356.6)], 1.4, "sand"), ([(166.7, -356.6), (149.4, -357.7)], 1.0, "track"), ([(161.7, -364.7), (169, -365.3), (178.2, -363.9), (184, -360.5), (188.8, -356.8)], 1.3, "track"), ([(140.6, -349.9), (139.5, -332.4), (137.5, -314.3)], 1.5, "track"), ([(137.6, -350.4), (133.7, -344.5), (130.8, -337.7), (130, -330.2), (131.5, -321.5), (136.8, -307.9)], 1.7, "track")]
FIELD = np.array([(124, -262), (117.2, -300), (120.5, -341), (118, -352), (140, -372), (163, -372), (190, -369), (212, -367.6), (234.5, -367.5), (229.5, -324), (226.5, -292), (225, -258), (225.6, -217), (150, -217)], float)
PITCH = np.array([(162, -400.5), (232, -400.5), (236, -482), (166, -482)], float)

# ================================================================================================ the land close round the ground as it lay in April-May 1990
# Traced by hand off the survey vertical of 10 May 1990 (corners below are pixels of that photo at a third of a metre) and painted in flat colours of our
# own: dry brown slopes, dark bush floor, pale slab paths with brick bands, red gravel, the sealed car park and the running track. No pixel of a photo is used.
from PIL import Image, ImageDraw
_th = np.radians(1.505898093999361); _Rm = np.array([[np.cos(_th), -np.sin(_th)], [np.sin(_th), np.cos(_th)]]); _cq = np.array([1075.8266735858847, 849.6165023352361]); _of = np.array([-56.488560482758935, 132.598953472487]); _lean = np.array([-440.0, 240.0])
def w2m(p, h=0.0):   # a pixel of the traced photo (500 m in 1500 px) -> model x, z; h: height of the thing traced
    q = np.atleast_2d(np.asarray(p, float)) * 4 / 3; q = (_Rm.T @ (q - _cq - _of).T).T + _cq; s = np.c_[-250 + (q[:, 0] + .5) * .25, 250 - (q[:, 1] + .5) * .25]; m = _lean + (s - _lean) * (2000.0 - h) / 2000.0; return np.c_[m[:, 0], -m[:, 1]]
def bend(p, n=8, closed=True):      # a smooth line through the corners
    p = np.asarray(p, float); q = np.vstack([p[-1:], p, p[:2]]) if closed else np.vstack([2 * p[:1] - p[1:2], p, 2 * p[-1:] - p[-2:-1]]); o = []; u = np.linspace(0, 1, n, endpoint=False)[:, None]
    for i in range(1, len(q) - 2): a, b, c, d = q[i - 1:i + 3]; o.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u ** 2 + (3 * b - a - 3 * c + d) * u ** 3))
    return np.vstack(o + ([] if closed else [p[-1:]]))
# 800 m wide, not the other grounds' 640 (GroundModels.NEAR_LAND says so): the sports ground in the north-west reaches 370 m out
NPX, SPAN = 2048, 800.0; SS = 2; NN = NPX * SS; PM = NN / SPAN
IMG = Image.new("RGB", (NN, NN), (132, 114, 84)); DR = ImageDraw.Draw(IMG)
xy = lambda m: [tuple(v) for v in (np.asarray(m, float) + SPAN / 2) * PM]
def area(col, p, smooth=True, m=False):
    q = np.asarray(p, float); q = bend(q) if smooth else q; DR.polygon(xy(q if m else w2m(q)), fill=col)
def way(col, p, w, m=False, smooth=True, seam=None, band=None, step=4.4):      # a path w metres wide; band: brick bands across it
    q = np.asarray(p, float) if m else w2m(p); q = bend(q, 10, False) if smooth else q; from shapely.geometry import LineString
    g = LineString(q).buffer(w / 2, cap_style=2); [DR.polygon(xy(np.array(h.exterior.coords)), fill=col) for h in (g.geoms if g.geom_type == "MultiPolygon" else [g])]
    if band:
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]
        for a in np.arange(step / 2, s[-1], step):
            c = np.array([np.interp(a, s, q[:, i]) for i in (0, 1)]); e = np.array([np.interp(a + .4, s, q[:, i]) for i in (0, 1)]) - c; e /= max(np.linalg.norm(e), 1e-6); n = np.array([-e[1], e[0]]) * w / 2; DR.polygon(xy([c - n - e * .3, c + n - e * .3, c + n + e * .3, c - n + e * .3]), fill=band)
C = dict(lawn=(74, 94, 56), lawn2=(98, 102, 64), mixed=(112, 106, 72), slab=(172, 164, 146), band=(142, 122, 104), court=(164, 154, 138), court2=(150, 142, 130), red=(152, 114, 90), tar=(102, 100, 99), tar2=(120, 114, 104), bush=(98, 84, 62), mulch=(118, 100, 80), track=(142, 78, 66), apron=(150, 130, 114), green=(92, 132, 114), dirt=(156, 132, 100), brick=(146, 100, 82), line=(206, 204, 196))
# slopes: patches where the dry grass is a little greener or barer
for p, c in (([(1130, 700), (1290, 700), (1310, 860), (1200, 900), (1130, 860)], (122, 112, 78)), ([(1100, 330), (1200, 400), (1240, 560), (1160, 640), (1140, 500), (1070, 400)], (138, 118, 84)), ([(500, 1110), (640, 1130), (560, 1170), (480, 1130)], (112, 110, 72)), ([(1400, 0), (1480, 0), (1440, 700), (1400, 960), (1380, 700)], (142, 120, 88)), ([(700, 1150), (860, 1140), (840, 1200), (690, 1200)], (124, 112, 78))): area(c, p)
# over the road in the east: the gravel car park, bare and brown, and the bush south of it
area((140, 116, 88), [(259, -153), (330, -146), (330, 36), (259, 30)], False, True); area(C["bush"], [(262, 44), (330, 48), (330, 330), (255, 330), (250, 60)], False, True)
# bush floor
area(C["bush"], [(-40, 1330), (100, 1300), (290, 1215), (330, 1150), (300, 1060), (285, 990), (268, 910), (330, 880), (385, 945), (440, 1015), (450, 1095), (530, 1170), (600, 1212), (700, 1228), (800, 1232), (890, 1205), (960, 1160), (1050, 1085), (1100, 1010), (1140, 965), (1220, 915), (1290, 900), (1340, 1010), (1400, 1052), (1540, 1040), (1540, 1540), (-40, 1540)])
area(C["mulch"], [(462, 272), (482, 228), (520, 162), (560, 104), (600, 72), (650, 48), (700, 46), (770, 58), (845, 116), (898, 172), (915, 200), (800, 203), (712, 208), (680, 232), (610, 262), (560, 330), (515, 388), (490, 340)])
area(C["mulch"], [(758, 238), (830, 242), (900, 252), (960, 277), (1000, 288), (1060, 310), (1045, 350), (1012, 392), (1060, 452), (1108, 540), (1136, 640), (1132, 780), (1106, 850), (1098, 835), (1118, 740), (1115, 640), (1090, 552), (1052, 472), (1000, 408), (940, 362), (880, 332), (810, 292)])
area(C["mulch"], [(1028, 962), (1058, 902), (1110, 890), (1140, 912), (1120, 960), (1080, 985), (1040, 1028), (980, 1060), (912, 1098), (895, 1090), (950, 1050), (1000, 1000)]); area(C["mulch"], [(1182, 362), (1215, 372), (1270, 440), (1310, 540), (1318, 600), (1310, 700), (1290, 735), (1278, 690), (1284, 600), (1262, 520), (1225, 430)])
area(C["dirt"], [(1240, 990), (1300, 930), (1340, 930), (1370, 985), (1420, 1000), (1400, 1045), (1300, 1052)]); area(C["dirt"], [(128, 768), (165, 762), (205, 805), (250, 802), (300, 878), (272, 905), (240, 850), (170, 800)])
# green: watered lawns, the playing field, the ground by the tennis courts
area(C["lawn"], [(470, -30), (745, -30), (775, 52), (720, 36), (660, 36), (600, 55), (552, 95), (507, 165), (470, 228), (455, 262), (424, 288), (352, 208), (400, 120)]); area(C["lawn"], [(431, 299), (454, 275), (484, 335), (516, 388), (546, 403), (510, 430), (474, 414), (480, 380), (464, 340)]); area(C["mixed"], [(517, 388), (612, 262), (668, 236), (667, 264), (652, 322), (638, 346), (598, 382), (562, 403)])
area(C["lawn"], [(110, 690), (180, 678), (250, 638), (310, 598), (352, 558), (376, 548), (402, 548), (408, 590), (398, 640), (378, 690), (332, 730), (280, 751), (150, 748), (100, 735)]); area(C["lawn"], [(-20, 160), (60, 80), (100, 60), (150, 35), (182, 50), (168, 75), (140, 112), (245, 152), (208, 200), (150, 190), (60, 172)]); area(C["lawn"], [(272, 312), (300, 218), (332, 237), (384, 286), (368, 300), (285, 315)])
area(C["mixed"], [(300, 760), (372, 742), (385, 800), (368, 838), (310, 820), (290, 790)])
area(C["lawn"], [(645, 352), (662, 326), (702, 313), (752, 315), (792, 342), (806, 372), (782, 377), (742, 366), (692, 371), (656, 369)]); area(C["lawn"], [(905, 402), (905, 376), (935, 375), (951, 396), (951, 410), (938, 417)]); area(C["mixed"], [(704, 262), (716, 246), (752, 243), (840, 246), (935, 246), (1010, 268), (1100, 320), (1000, 300), (900, 330), (800, 304), (740, 299), (712, 284)])
area(C["lawn2"], [(745, -30), (890, -30), (890, 46), (1056, 60), (1062, -30), (1098, -30), (1096, 130), (1080, 180), (990, 209), (938, 205), (900, 150), (840, 95), (790, 50)]); area(C["lawn"], [(1112, -30), (1402, -30), (1398, 190), (1392, 220), (1200, 202), (1112, 132), (1100, 122), (1102, 60)], False); area(C["lawn2"], [(960, 224), (1032, 206), (1092, 182), (1130, 155), (1200, 208), (1396, 226), (1410, 260), (1385, 316), (1300, 330), (1190, 290), (1080, 246)])
# red gravel and paving round the bowl, inside the outer path
OUTER = [(772, 311), (850, 335), (920, 370), (990, 412), (1040, 457), (1075, 512), (1095, 562), (1106, 622), (1111, 690), (1110, 760), (1095, 830), (1060, 890), (1010, 952), (955, 1010), (890, 1060), (825, 1093), (730, 1112), (640, 1102), (560, 1068), (500, 1028), (450, 983), (412, 938), (398, 900), (402, 858)]
FORE = [(474, 418), (500, 432), (530, 427), (560, 408), (612, 375), (640, 352), (655, 372), (700, 373), (742, 368), (782, 379), (830, 405), (900, 415), (760, 520), (560, 700), (560, 900), (450, 900), (402, 862), (372, 838), (386, 805), (378, 745), (395, 700), (412, 640), (408, 590), (404, 548), (425, 505)]
area(C["red"], np.vstack([bend(OUTER, 8, False), [(700, 600)]]), False); area(C["court"], FORE, False); area(C["court"], [(892, 372), (952, 414), (930, 445), (870, 420), (800, 398), (820, 372)], False); area(C["lawn"], [(905, 402), (905, 376), (935, 375), (951, 396), (951, 410), (938, 417)])
area(C["court"], [(1062, 700), (1108, 770), (1085, 840), (1040, 905), (985, 975), (930, 1020), (900, 1000), (1000, 800)], False); area(C["red"], [(1074, 790), (1096, 800), (1078, 868), (1040, 915), (1052, 870)]); area(C["red"], [(1012, 930), (1030, 925), (960, 1005), (905, 1040), (900, 1030), (960, 985)])
area(C["lawn"], [(455, 966), (476, 955), (502, 986), (576, 1040), (571, 1058), (555, 1063), (500, 1030), (452, 986)]); way(C["slab"], [(478, 1018), (500, 1000), (516, 985)], 1.6, smooth=False); area(C["slab"], [(396, 858), (420, 850), (452, 870), (480, 930), (520, 985), (575, 1040), (570, 1048), (508, 995), (468, 942), (440, 890)], False)
# the paths of pale slabs with brick bands
area(C["slab"], [(640, 352), (654, 320), (667, 262), (690, 230), (720, 215), (800, 210), (905, 212), (925, 196), (962, 213), (952, 234), (915, 240), (830, 237), (752, 239), (714, 242), (702, 262), (712, 286), (772, 304), (770, 318), (702, 310), (662, 322), (648, 345)])
for x in np.arange(720, 940, 13.0): way(C["band"], [(x, 210 + 0 * x), (x + 1, 240)], .6, smooth=False)
way(C["slab"], OUTER, 4.6, band=C["band"]); way(C["slab"], [(736, -8), (775, 50), (800, 68), (850, 108), (900, 160), (930, 200), (945, 216)], 3.8, band=C["band"]); way(C["slab"], [(778, 52), (720, 40), (680, 38), (630, 45), (590, 65), (550, 100), (515, 160), (480, 225), (455, 262), (425, 290)], 3.8, band=C["band"])
way(C["slab"], [(800, 1098), (825, 1096), (845, 1125), (880, 1130), (950, 1105), (1020, 1060), (1070, 1010), (1096, 988)], 5.0, band=C["band"]); way(C["slab"], [(945, 230), (1000, 232), (1060, 255), (1130, 292), (1180, 325), (1230, 370), (1270, 405), (1310, 440), (1370, 460), (1455, 471)], 3.2, band=C["band"]); way(C["slab"], [(952, 213), (1000, 210), (1050, 195), (1085, 175), (1100, 150), (1104, 128)], 3.4)
way(C["slab"], [(90, 735), (150, 750), (230, 758), (310, 746), (375, 698), (398, 650)], 3.4)
# the turning loop for buses, the sealed car park in rows with planted strips, the roads
area(C["court"], [(330, 532), (400, 450), (432, 405), (440, 375), (425, 345), (390, 322), (370, 316), (300, 334), (272, 326), (290, 314), (370, 301), (392, 285), (338, 222), (352, 206), (425, 288), (456, 330), (480, 375), (476, 414), (428, 505), (404, 550), (350, 548)], False)
area(C["tar"], [(232, 338), (300, 337), (366, 321), (412, 345), (438, 376), (433, 405), (400, 452), (366, 495), (345, 504), (318, 502), (280, 470), (264, 430), (254, 380)]); area(C["lawn"], [(286, 356), (365, 339), (386, 350), (410, 384), (405, 418), (362, 470), (312, 476), (284, 440), (275, 390)])
area(C["tar2"], [(-30, 175), (90, 232), (165, 268), (166, 300), (150, 335), (165, 400), (250, 450), (318, 515), (350, 560), (310, 598), (250, 638), (180, 676), (130, 688), (95, 660), (-30, 560)], False); area(C["dirt"], [(200, 326), (232, 345), (250, 400), (265, 470), (240, 452), (160, 398), (175, 370)]); area(C["lawn2"], [(202, 352), (222, 356), (236, 392), (238, 428), (180, 400), (178, 384)])
way(C["tar"], [(-30, 150), (60, 214), (140, 270), (210, 318), (250, 340)], 8.0); way(C["tar"], [(205, 322), (160, 375), (100, 440), (40, 500), (-30, 560)], 8.0); way(C["tar"], [(-30, 130), (0, 100), (55, 20), (85, -30)], 8.5)
STRIPS = [((10, 292), (108, 345)), ((-20, 345), (98, 418)), ((-20, 418), (56, 472)), ((132, 442), (330, 565)), ((92, 486), (268, 612)), ((40, 522), (180, 655)), ((-20, 545), (98, 648))]
for a, b in STRIPS: way((132, 112, 86), [a, b], 2.6, smooth=False)
for a, b in STRIPS:          # stall lines either side of each planted strip
    a_, b_ = w2m([a, b]); u = b_ - a_; L = np.linalg.norm(u); u /= L; n = np.array([-u[1], u[0]])
    for s in np.arange(1.0, L - 1, 2.6): [way((168, 164, 154), [a_ + u * s + n * k * 1.4, a_ + u * s + n * k * 6.2], .22, m=True, smooth=False) for k in (-1, 1)]
way((114, 108, 98), [(1240, 1012), (1300, 1022), (1400, 1036), (1445, 985)], 7.0)
# worn tracks over the slopes and through the bush
for p, w in (([(1070, 318), (1160, 368), (1205, 435), (1240, 525), (1250, 640), (1230, 780), (1185, 900), (1140, 962)], 1.6), ([(1105, 985), (1200, 930), (1290, 870), (1365, 815)], 3.4), ([(1290, 860), (1330, 930), (1365, 990)], 3.0), ([(-30, 1330), (60, 1326), (150, 1295), (240, 1250), (292, 1212)], 4.0), ([(-30, 1482), (400, 1478), (800, 1490), (1540, 1500)], 7.0), ([(1410, 60), (1400, 300), (1370, 560), (1375, 800)], 3.0), ([(1290, 1500), (1395, 1370), (1400, 1250)], 3.0)): way(C["dirt"] if w > 2 else (148, 128, 96), p, w)
# the running track and its field, the throwing slabs, the tennis courts
OV, IV = [(-30, 780), (30, 790), (62, 808), (230, 960), (285, 1010), (304, 1060), (310, 1110), (300, 1160), (275, 1200), (230, 1230), (180, 1246), (130, 1243), (95, 1226), (-30, 1112)], [(-30, 850), (25, 826), (45, 831), (200, 985), (250, 1030), (274, 1070), (280, 1118), (268, 1160), (235, 1195), (185, 1214), (140, 1211), (100, 1192), (-30, 1070)]
area(C["lawn"], [(60, 780), (240, 950), (330, 1000), (345, 1080), (330, 1160), (240, 1262), (130, 1272), (60, 1240), (-30, 1150), (-30, 760)]); area(C["track"], OV)
from shapely.geometry import Polygon as _Pg
_o, _i = _Pg(w2m(bend(OV))), _Pg(w2m(bend(IV)))
for j in range(1, 8): g = _i.buffer(j * 1.18); DR.line(xy(np.array(g.exterior.coords)), fill=(168, 112, 100), width=1)
area(C["lawn"], IV)
C.update(green=(94, 130, 104), sand=(178, 164, 132), strip=(166, 148, 118), csur=(158, 140, 116), cline=(182, 196, 180), olive=(116, 122, 72))
area(C["lawn"], [(40, -250), (44, -300), (62, -342), (112, -352), (117, -376), (180, -374), (262, -364), (250, -330), (246, -250)], False, True); area((122, 112, 78), [(231, -372), (264, -366), (250, -330), (246, -250), (228.5, -250), (229.5, -292), (233, -330)], False, True); area(C["lawn"], FIELD, False, True)
area(C["court2"], [(1200, 148), (1330, 162), (1325, 204), (1196, 190)], False); area(C["court2"], [(1108, 38), (1133, 40), (1130, 94), (1104, 92)], False); area(C["track"], [(1334, 116), (1343, 114), (1385, 205), (1378, 208)], False); area(C["dirt"], [(1180, -30), (1391, -30), (1386, 24), (1180, 0)], False)
area(C["apron"], [(890, -30), (890, 46), (1056, 60), (1062, -30)], False)
area(C["csur"], CSUR, False, True)
for c_ in COURTS:      # a doubles court: 23.8 by 11 m, green inside its own lines
    q = lambda a, b: c_ + _u * a + _n0 * b; area(C["green"], [q(-5.7, -12.1), q(5.7, -12.1), q(5.7, 12.1), q(-5.7, 12.1)], False, True); ln = lambda a, b: way(C["cline"], [a, b], .24, m=True, smooth=False)
    for a in (-5.4, 5.4, -4.1, 4.1): ln(q(a, -11.9), q(a, 11.9))
    for b in (-11.9, 11.9): ln(q(-5.5, b), q(5.5, b))
    for b in (-6.4, 6.4): ln(q(-4.1, b), q(4.1, b))
    ln(q(0, -6.4), q(0, 6.4))
area(C["strip"], STRIP_, False, True); [area(C["court2"], p, False, True) for p in PADS]; [area(C["track"], p, False, True) for p in RUNS]; [area(C["sand"], p, False, True) for p in PITS]
for p, w_, c_ in RUNL: way((168, 112, 100) if c_ == "track" else C[c_], p, w_, m=True); way(C[c_], p, w_ - .5, m=True)
way((150, 138, 108), [(159, -274), (158, -247)], .5, m=True, smooth=False); way((150, 138, 108), [(144, -279), (159, -278.4)], .5, m=True, smooth=False)
area(C["sand"], [(199.5, -254.2), (202.8, -255.9), (205.7, -250), (202.7, -248.2)], False, True)
# behind the roofed stand: brick paving at the foot of the wall and three small lawns; paving squares over the forecourt
for (a, b), d0, d1, c in (((181.8, 201), 30, 35.4, "brick"), ((215, 236), 30, 34.2, "brick"), ((241, 251), 25, 29, "brick"), ((206.5, 210), 26, 41, "brick"), ((184, 197.5), 35.6, 38.7, "lawn"), ((218.3, 235.4), 34.3, 39.2, "lawn"), ((243.7, 250.9), 29, 35, "lawn")): t = np.linspace(a, b, 24); area(C[c], np.vstack([P(t, d0)[:, [0, 2]], P(t[::-1], d1)[:, [0, 2]]]), False, True)
A_ = np.array(IMG).astype(float); _fc = np.array(C["court"], float); _m = np.abs(A_ - _fc).sum(-1) < 1
gx, gz = np.meshgrid((np.arange(NN) + .5) / PM - SPAN / 2, (np.arange(NN) + .5) / PM - SPAN / 2); ca, sa = np.cos(np.radians(-57)), np.sin(np.radians(-57)); uu, vv = gx * ca + gz * sa, -gx * sa + gz * ca; j_ = (np.abs(uu / 5.2 - np.round(uu / 5.2)) < .045) | (np.abs(vv / 5.2 - np.round(vv / 5.2)) < .045); _sq = rng.normal(1, .022, (200, 200))[(np.floor(uu / 5.2).astype(int) % 200), (np.floor(vv / 5.2).astype(int) % 200)]
A_[_m] *= _sq[_m][:, None]; A_[_m & j_] = (np.array(C["band"], float) + _fc) / 2
def cloud(n, k): f = np.fft.fftfreq(n)[:, None] ** 2 + np.fft.fftfreq(n)[None] ** 2; q = np.real(np.fft.ifft2(np.fft.fft2(rng.normal(size=(n, n))) * np.exp(-f * k * k * 20))); return q / q.std()
hard = np.zeros(A_.shape[:2], bool)
for c in ("slab", "band", "court2", "track", "tar", "green", "apron"): hard |= np.abs(A_ - np.array(C[c], float)).sum(-1) < 1
hard |= _m
# dry grass, dirt and gravel a good deal darker than the slab paths, as in the 1990 air photos (and dark enough that the game's close-up grain reads them as earth, not as pavers)
_l = np.where(A_ <= 10.31, A_ / 255 / 12.92, ((A_ / 255 + .055) / 1.055) ** 2.4) @ np.array([.2126, .7152, .0722]); _t = ~hard & (A_[..., 0] > A_[..., 1]) & (A_[..., 1] > A_[..., 2]) & (A_[..., 0] - A_[..., 2] > .2 * A_[..., 0])
A_[_t] *= np.interp(_l[_t], [.09, .13, .20], [1.0, .85, .70])[:, None] ** (1 / 2.2)
w = np.where(hard, .35, 1.0)[..., None]; big = cloud(1024, 22).repeat(4, 0).repeat(4, 1); mid = cloud(2048, 7).repeat(2, 0).repeat(2, 1); fine = cloud(NN, 2)
A_ *= 1 + w * (.045 * big + .035 * mid + .03 * fine)[..., None]; A_[..., 1] *= 1 + w[..., 0] * .013 * cloud(1024, 30).repeat(4, 0).repeat(4, 1)
# the map is ours inside the traced square and fades into the land map at its edge
q = np.stack([gx.ravel()[::1], gz.ravel()], 1)[::64]; c4 = w2m([(0, 0), (1500, 0), (1500, 1500), (0, 1500)]); e = [(c4[i], c4[(i + 1) % 4]) for i in (0, 2, 3)]; dm = 314 - gx
for a, b in e: u = (b - a) / np.linalg.norm(b - a); dm = np.minimum(dm, -(gx - a[0]) * u[1] + (gz - a[1]) * u[0])
# north-west of the traced square the oblique carries it on
from scipy.ndimage import distance_transform_edt as _edt; _nw = Image.new("L", (1024, 1024)); ImageDraw.Draw(_nw).polygon([tuple((np.array(q) / SPAN + .5) * 1024) for q in ((40, -250), (44, -300), (62, -342), (112, -352), (117, -376), (238, -385), (262, -372), (250, -330), (246, -250))], fill=255); _nw = np.clip(_edt(np.array(_nw) > 0) * SPAN / 1024 / 9, 0, 1).repeat(4, 0).repeat(4, 1)
al = np.maximum(np.clip((dm + 4) / 16, 0, 1), _nw) * 255; im = Image.fromarray(np.clip(np.dstack([A_, al]), 0, 255).astype("u1"), "RGBA").resize((NPX, NPX), Image.BOX); os.makedirs(OUT, exist_ok=True); im.save(OUT + "/near_land.webp", quality=92, method=6)

# ================================================================================================ the surrounds as they lay in 1990: land, vehicles, trees
# vehicles standing round the ground in the two air photos: kind, colour, x, z, the way it points
VEH = [('bus', 'blue', -10.6, -154.4, -153.0), ('car', 'red', -13.6, -150.1, -119.0), ('car', 'white', -16.4, -148.0, -141.0), ('car', 'white', -19.2, -146.0, -138.0), ('car', 'white', -21.5, -144.0, -125.0), ('truck', 'white', -23.8, -141.8, -128.0), ('van', 'white', -27.3, -140.2, -129.0), ('van', 'white', -30.9, -140.0, -127.0), ('truck', 'white', -32.8, -136.7, -128.0), ('truck', 'grey', -37.9, -133.1, -129.0), ('van', 'white', -40.3, -130.5, -126.0), ('car', 'red', -42.3, -128.4, -131.0), ('car', 'white', -43.9, -125.8, -147.0), ('van', 'white', -45.9, -124.2, -145.0), ('van', 'white', -45.5, -132.2, 134.0), ('car', 'white', -26.0, -159.7, -143.0), ('car', 'white', -28.4, -155.3, -139.0), ('car', 'grey', -52.6, -115.5, -139.0), ('car', 'dark', -54.6, -112.8, -140.0), ('car', 'red', -56.1, -110.3, -139.0), ('car', 'dark', -57.4, -107.3, -135.0), ('car', 'white', -59.0, -105.2, -139.0), ('van', 'white', -63.3, -101.6, 130.0), ('van', 'white', -65.7, -96.6, 169.0), ('car', 'navy', -64.2, -119.8, 135.0), ('car', 'navy', -66.1, -121.5, 132.0), ('car', 'navy', -68.2, -123.6, 133.0), ('car', 'yellow', -71.9, -80.1, -160.0), ('car', 'navy', -72.4, -77.2, -154.0), ('car', 'dark', -78.5, -73.7, 128.0), ('car', 'navy', -80.3, -68.1, -154.0), ('van', 'grey', -81.8, -65.7, -153.0), ('car', 'orange', -79.8, -59.6, -157.0), ('van', 'white', -82.0, -57.1, -155.0), ('van', 'white', -91.7, -48.5, 104.0), ('car', 'white', -107.0, -55.2, 107.0), ('car', 'yellow', -109.9, -47.8, 125.0), ('van', 'white', -113.6, -43.2, 117.0), ('car', 'white', -106.2, -26.3, 120.0), ('car', 'white', -108.2, -29.8, 126.0), ('car', 'white', -110.2, -33.0, 123.0), ('car', 'navy', -113.2, -34.9, 118.0), ('car', 'red', 105.6, -121.8, 132.0), ('car', 'white', 102.5, -125.8, 136.0), ('van', 'white', 93.6, -144.1, -146.0), ('van', 'white', 86.0, -157.9, 121.0), ('van', 'white', 35.5, 75.6, 179.0), ('car', 'yellow', 26.2, 78.3, -177.0), ('van', 'white', -16.2, 73.1, 177.0), ('van', 'white', -19.7, 73.8, 167.0), ('car', 'white', -29.2, 88.3, 117.0), ('truck', 'white', 35.1, 104.9, 157.0), ('car', 'yellow', 50.7, 101.1, 115.0), ('car', 'white', -18.3, -200.1, 99.0), ('car', 'white', -22.1, -195.0, 73.0), ('car', 'white', -28.6, -189.5, 69.0), ('bus', 'blue', -152.8, -142.8, 69.0), ('bus', 'white', -150.1, -135.2, 71.0), ('bus', 'blue', -147.0, -127.5, 62.0), ('bus', 'white', -142.4, -120.5, 51.0), ('bus', 'white', -136.6, -115.2, 34.0), ('bus', 'white', -129.6, -111.4, 25.0), ('bus', 'white', -120.4, -110.1, -15.0), ('bus', 'white', -111.5, -115.4, -46.0), ('bus', 'blue', -105.8, -123.1, -63.0), ('bus', 'white', -102.2, -130.5, -66.0), ('bus', 'green', -98.5, -153.7, 49.0), ('car', 'white', -89.5, -132.4, 28.0), ('car', 'white', -121.5, -95.6, 63.0), ('car', 'white', -118.3, -96.9, 63.0), ('car', 'white', -103.6, -56.6, 106.0)]
RGB = dict(white=(222, 222, 216), blue=(70, 112, 176), red=(168, 40, 36), grey=(150, 152, 152), navy=(38, 56, 104), dark=(44, 46, 50), yellow=(222, 172, 52), orange=(206, 92, 40), green=(132, 196, 60), silver=(176, 180, 182), brown=(120, 86, 56), cream=(214, 204, 172))
CV, CC = [], []
def cput(V, c): V = np.asarray(V, float); CV.append(V); CC.append(np.broadcast_to(np.array(c, float), V.shape))
def frus(o, u, n, x0, x1, w, y0, X0, X1, W, y1, side, top=None, ends=None):      # a box whose top may be smaller than its foot
    q = lambda x, z, y: o + u * x + n * z + UP * y; B = [q(x0, -w, y0), q(x1, -w, y0), q(x1, w, y0), q(x0, w, y0)]; Tt = [q(X0, -W, y1), q(X1, -W, y1), q(X1, W, y1), q(X0, W, y1)]; m = sum(B + Tt) / 8
    for i in range(4): j = (i + 1) % 4; f = quad(B[i], B[j], Tt[j], Tt[i]); cput(face(f, f.mean((0, 1)) - m), side if i in (0, 2) or ends is None else ends)
    cput(face(quad(*Tt), UP), side if top is None else top)
def wheels(o, u, n, xs, w, r=.32):
    for x in xs:
        for s in (-1, 1):
            c = o + u * x + n * s * w + UP * r; a = np.arange(8) * np.pi / 4; p = c + (np.cos(a)[:, None] * u + np.sin(a)[:, None] * UP) * r; cput(face(np.stack([np.repeat(p[:1], 6, 0), p[1:-1], p[2:]], 1), n * s), (26, 26, 28)); h = c + n * s * .015 + (np.cos(a)[:, None] * u + np.sin(a)[:, None] * UP) * r * .5; cput(face(np.stack([np.repeat(h[:1], 6, 0), h[1:-1], h[2:]], 1), n * s), (150, 150, 150))
GLS = (34, 42, 50)
def vehicle(kind, col, x, z, az, near=True, y=None):
    c = np.array(RGB[col] if isinstance(col, str) else col, float) * rng.uniform(.93, 1.04); o = V3(x, gy1(x, z) if y is None else y, z); u = V3(np.cos(np.radians(az)), 0, np.sin(np.radians(az))); n = V3(-u[2], 0, u[0])
    if kind == "car":
        L = rng.uniform(4.2, 4.7) / 2; est = rng.random() < .3; frus(o, u, n, -L, L, .84, .28, -L + .06, L - .1, .8, .84, c); b = -L + (.25 if est else .95); frus(o, u, n, b - .25, .95, .78, .84, b + .15, .3, .62, 1.38, GLS, c)
        if near:
            wheels(o, u, n, (-1.3, 1.35), .85)
            for s in (-1, 1): [cput(quad(o + u * p + n * s * .79 + UP * .84, o + u * (p + .1) + n * s * .79 + UP * .84, o + u * (p * .8 + .1) + n * s * .635 + UP * 1.38, o + u * p * .8 + n * s * .635 + UP * 1.38), c) for p in (-.35, .55)]; cput(face(quad(o + u * (L + .005) + n * s * .75 + UP * .55, o + u * (L + .005) + n * s * .42 + UP * .55, o + u * (L - .04) + n * s * .42 + UP * .7, o + u * (L - .04) + n * s * .75 + UP * .7), u), (236, 236, 226)); cput(face(quad(o - u * (L + .005) + n * s * .75 + UP * .55, o - u * (L + .005) + n * s * .45 + UP * .55, o - u * (L - .04) + n * s * .45 + UP * .7, o - u * (L - .04) + n * s * .75 + UP * .7), -u), (150, 26, 24))
        else: cput(face(quad(o + u * L * .9 + n * .7 + UP * .1, o - u * L * .9 + n * .7 + UP * .1, o - u * L * .9 - n * .7 + UP * .1, o + u * L * .9 - n * .7 + UP * .1), UP), (24, 24, 26))
    elif kind == "van":
        frus(o, u, n, -2.3, 2.3, .88, .3, -2.28, 2.1, .86, 1.05, c); frus(o, u, n, -2.28, 2.1, .86, 1.05, -2.22, 1.5, .8, 1.95, c, None, GLS); wheels(o, u, n, (-1.45, 1.5), .9)
        for s in (-1, 1): cput(quad(o + u * -1.9 + n * s * .872 + UP * 1.12, o + u * 1.75 + n * s * .872 + UP * 1.12, o + u * 1.35 + n * s * .825 + UP * 1.7, o + u * -1.9 + n * s * .825 + UP * 1.7), GLS)
    elif kind == "truck":
        frus(o, u, n, -4.8, 2.1, 1.22, .95, -4.8, 2.1, 1.22, 3.5, c); frus(o, u, n, 2.35, 4.5, 1.1, .5, 2.35, 4.4, 1.08, 1.5, (218, 218, 212)); frus(o, u, n, 2.35, 4.4, 1.08, 1.5, 2.4, 4.05, 1.0, 2.5, GLS, (218, 218, 212)); frus(o, u, n, -4.7, 4.3, .5, .55, -4.7, 4.3, .5, .95, (50, 50, 52)); wheels(o, u, n, (-3.6, -2.5, 3.4), 1.12, .48)
    elif kind == "bus":
        L = 5.6; lo = (208, 214, 220) if col == "white" else c; frus(o, u, n, -L, L, 1.24, .35, -L, L, 1.24, 1.35, lo); frus(o, u, n, -L, L, 1.24, 1.35, -L + .05, L - .15, 1.2, 2.45, GLS); frus(o, u, n, -L + .05, L - .15, 1.2, 2.45, -L + .2, L - .3, 1.1, 2.95, lo if col != "white" else (226, 228, 228)); wheels(o, u, n, (-3.2, 3.4), 1.25, .5)
        for s in (-1, 1): [cput(quad(o + u * p + n * s * 1.25 + UP * 1.35, o + u * (p + .14) + n * s * 1.25 + UP * 1.35, o + u * (p + .14) + n * s * 1.212 + UP * 2.45, o + u * p + n * s * 1.212 + UP * 2.45), lo) for p in np.arange(-L + .1, L - .3, 1.55)]
        for s in (-1, 1): cput(quad(o - u * L + n * s * 1.248 + UP * .95, o + u * L + n * s * 1.248 + UP * .95, o + u * L + n * s * 1.248 + UP * 1.2, o - u * L + n * s * 1.248 + UP * 1.2), (60, 104, 170) if col == "white" else (232, 232, 226))
for kd, c, x, z, a in VEH: vehicle(kd, c, x, z, a)
MIX = ["white"] * 9 + ["red"] * 4 + ["navy"] * 3 + ["blue"] * 3 + ["silver"] * 3 + ["yellow"] * 2 + ["cream"] * 2 + ["brown", "green", "grey", "dark", "dark", "orange"]
for a, b in STRIPS:          # the sealed car park: nose in to both sides of every planted strip
    a_, b_ = w2m([a, b]); u = b_ - a_; L = np.linalg.norm(u); u /= L; n = np.array([-u[1], u[0]])
    for k in (-1, 1):
        for s in np.arange(2.3, L - 2, 2.6):
            if rng.random() < .84: p = a_ + u * s + n * k * (3.9 + rng.uniform(-.25, .25)); vehicle("car", MIX[rng.integers(len(MIX))], p[0], p[1], np.degrees(np.arctan2(n[1] * k, n[0] * k)) + 180 * (rng.random() < .8) + rng.uniform(-2, 2), False)
# the gravel car park over the road in the east: nine long rows, most of them two deep, thinning out away from the road
from scipy.interpolate import LinearNDInterpolator
_o = _v[(np.hypot(_v[:, 0] - 330, _v[:, 2] + 50) < 260)]; OLDY = LinearNDInterpolator(_o[:, [0, 2]], _o[:, 1]); cars = []
for i in range(9):
    x0 = 270.5 + i * 15.3
    for z in np.arange(-141 + 1.2 * i, 28 + .8 * i, 2.65):
        g = np.sin(z * .06 + i * 2.1) + np.sin(z * .023 + i * 4.7)
        for k in ((-1, 1) if i else (1,)):
            if rng.random() < (.93 if i < 5 else .72) and g > (-1.55 if i < 4 else -.9) + (.5 if k < 0 and i < 2 else 0): cars.append((x0 + k * 2.45 + rng.uniform(-.3, .3), z + rng.uniform(-.2, .2), 180 * (rng.random() < .5) + rng.uniform(-3, 3)))
cy = OLDY(np.array(cars)[:, :2]); [vehicle("car", MIX[rng.integers(len(MIX))], x, z, a, False, y=float(h) + .02) for (x, z, a), h in zip(cars, cy) if np.isfinite(h)]

# ---- the land: laid new inside ROUT, three metres to a side, open under the bowl, joined to the old land outside
R_ = lambda x, z: np.hypot(x - CEN[0], z - CEN[1]); U_ = k1.find("bg_near_ground", "ground")[0]
_i = U_.src["attributes"]["TEXCOORD_0"]; _t = k1.acc(_i); _uv = _t[U_.T.ravel()].astype(float); _uv = _uv / np.iinfo(_t.dtype).max if k1.j["accessors"][_i].get("normalized") else _uv; _x = next(m for m in k1.j["materials"] if m["name"] == U_.mat)["pbrMetallicRoughness"]["baseColorTexture"].get("extensions", {}).get("KHR_texture_transform", {})
_uv = _uv * _x.get("scale", [1, 1]) + _x.get("offset", [0, 0]); _s = slice(None, None, 37); AF = np.linalg.lstsq(np.c_[U_.V.reshape(-1, 3)[_s][:, [0, 2]], np.ones(len(_uv[_s]))], _uv[_s], rcond=None)[0]; print("land map: one metre is", AF[0, 0] ** -1, "th, middle at", AF[2])      # how the land map lies on the land
ST = 3.0; g = np.arange(-ROUT - 69, ROUT + 69.1, ST); gx_, gz_ = np.meshgrid(g + CEN[0], g + CEN[1]); H = GY(gx_, gz_); T_, D_ = tdf(gx_, gz_); T_, D_ = T_.reshape(gx_.shape), D_.reshape(gx_.shape); E_g = np.interp(T_, _ed, _e)
_nr = (T_ > PS0 - 6) & (T_ < PN1 + 6); H = np.where(_nr & (D_ < np.maximum(E_g, 24)), RT(T_.ravel()).reshape(T_.shape) - .06, H); E_g = np.where(_nr, np.where((T_ < PS0 - .3) | (T_ > PN1 + .3), 14.0, 17.9), E_g)       # it runs on under the ends of the stone slopes, so no gap is left beside the roofed stand
rr = R_(gx_, gz_); _oh = LinearNDInterpolator(_v[:, [0, 2]], _v[:, 1])(gx_, gz_); _ow = np.clip((rr - ROUT + 6) / 12, 0, 1); H = np.where(np.isfinite(_oh), H * (1 - _ow) + np.nan_to_num(_oh) * _ow, H) - np.clip((rr - ROUT - 3) / 9, 0, 1) * .6      # it slides under the old land, whose triangles are up to 30 m long
q3 = np.stack([gx_, H, gz_], -1); a, b, c, d = q3[:-1, :-1], q3[:-1, 1:], q3[1:, 1:], q3[1:, :-1]; ok = lambda m: (m[:-1, :-1] & m[:-1, 1:] & m[1:, 1:] & m[1:, :-1]); 
HOLE = np.zeros((len(g) - 1, len(g) - 1), bool); cx_, cz_ = (gx_[:-1, :-1] + ST / 2), (gz_[:-1, :-1] + ST / 2)      # where one of the old land's long triangles goes, ours takes its whole place
for t in U_.V[(R_(U_.V.mean(1)[:, 0], U_.V.mean(1)[:, 2]) < ROUT) & (R_(U_.V[..., 0], U_.V[..., 2]).max(1) > ROUT + 4)]:
    lo_, hi_ = np.floor((t[:, [0, 2]].min(0) - [gx_[0, 0], gz_[0, 0]]) / ST).astype(int) - 1, np.ceil((t[:, [0, 2]].max(0) - [gx_[0, 0], gz_[0, 0]]) / ST).astype(int) + 1; lo_, hi_ = np.clip(lo_, 0, len(g) - 1), np.clip(hi_, 0, len(g) - 1); s_ = (slice(lo_[1], hi_[1]), slice(lo_[0], hi_[0])); X, Z = cx_[s_], cz_[s_]; m_ = np.ones(X.shape, bool); q = t[:, [0, 2]]; o_ = np.sign((q[1] - q[0])[0] * (q[2] - q[0])[1] - (q[1] - q[0])[1] * (q[2] - q[0])[0])
    for i in range(3): e_ = q[(i + 1) % 3] - q[i]; m_ &= o_ * (e_[0] * (Z - q[i, 1]) - e_[1] * (X - q[i, 0])) / max(np.linalg.norm(e_), 1e-6) > -ST
    HOLE[s_] |= m_
keep = (ok(rr < ROUT + 9) | HOLE) & (ok(D_ > np.maximum(E_g - 4.5, 3)))
LAND = np.concatenate([np.stack([a, c, b], 2)[keep], np.stack([a, d, c], 2)[keep]]); LAND = face(LAND, UP)

LY_ = LinearNDInterpolator(_v[:, [0, 2]], _v[:, 1])
def HY(q):           # the height of the land anywhere: ours inside ROUT, the old land's outside
    q = np.atleast_2d(q); y = GY(q[:, 0], q[:, 1]); o = LY_(q); return np.where((R_(q[:, 0], q[:, 1]) > ROUT) & np.isfinite(o), o, y)
RD, RL = [], []
def road(p, w=8.6, dash=True):
    q = bend(p, 12, False); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; g = np.linspace(0, s[-1], int(s[-1] / 4) + 1); q = np.stack([np.interp(g, s, q[:, i]) for i in (0, 1)], 1); u = np.gradient(q, axis=0); u /= np.linalg.norm(u, axis=1, keepdims=True); n = np.stack([-u[:, 1], u[:, 0]], 1); W = [-w / 2, 0, w / 2]; L = []
    for k_ in W: e = q + n * k_; y = HY(e); y = np.convolve(np.pad(y, 2, "edge"), np.ones(5) / 5, "valid"); L.append(np.stack([e[:, 0], np.maximum(y, HY(e)) + .1, e[:, 1]], 1))
    for i in (0, 1):
        for j in range(len(q) - 1): RD.append((quad(L[i][j], L[i + 1][j], L[i + 1][j + 1], L[i][j + 1]), np.array([[(i / 2, g[j] * .022), (i / 2 + .5, g[j] * .022), (i / 2 + .5, g[j + 1] * .022)], [(i / 2, g[j] * .022), (i / 2 + .5, g[j + 1] * .022), (i / 2, g[j + 1] * .022)]])))
    for j in range(1, len(q) - 1, 3):
        a, b = L[1][j] + UP * .03, L[1][j + 1] + UP * .03; m = V3(n[j, 0], 0, n[j, 1]) * .06; dash and RL.append(quad(a - m, a + m, b + m, b - m))
road([(302, -432), (288, -395), (272, -362), (262, -310), (257, -262), (254.7, -239), (253, -189), (249.4, -122), (246.2, -56), (244.2, -6), (243.4, 14), (247, 27), (258, 33), (280, 36), (314, 39.5), (391, 44.5), (425, 46)]); road([(255, -165), (290, -158), (357, -150), (425, -142)], 7.6)
arena = lambda c: (c[:, 0] > -178) & (c[:, 0] < -38) & (c[:, 2] < -205); inside = lambda c: (R_(c[:, 0], c[:, 2]) < ROUT) & ~arena(c); park = lambda c: (c[:, 0] > 258) & (c[:, 0] < 408) & (c[:, 2] > -158) & (c[:, 2] < 52)
east = lambda c: (c[:, 0] > 205) & (c[:, 0] < 312) & (c[:, 2] > -432) & (c[:, 2] < 75)          # today's road on the east side runs a few metres off the old one
bypass = lambda c: (c[:, 2] > 120) & (c[:, 2] < 420) & (np.abs(c[:, 0]) < 900) & (c[:, 2] > 150 - .12 * np.abs(c[:, 0]))     # the freeway in the south was cut through this bush fifteen years later
n0 = sum(int(p.keep.sum()) for p in k1.prims)
for p in k1.prims:
    c = p.V.mean(1); any_ = lambda f: f(p.V[:, 0]) | f(p.V[:, 1]) | f(p.V[:, 2]) | f(c)
    if p.node.endswith("_1990"): p.keep[:] = False
    elif p.node == "bg_near_ground": p.keep &= R_(c[:, 0], c[:, 2]) >= ROUT
    elif p.node.startswith("bg_road"): p.keep &= ~(inpoly(NWZ, c[:, 0], c[:, 2]) | ((c[:, 0] > 26) & (c[:, 0] < 62) & (c[:, 2] > -352) & (c[:, 2] < -296)) | any_(inside) | east(c) | bypass(c) | any_(park))
    elif p.node.startswith("bg_far"): pass
    elif inpoly(NWZ, c[:, 0], c[:, 2]).any() and p.node != "bg_near_ground": p.keep &= ~(inpoly(NWZ, c[:, 0], c[:, 2]) | any_(inside) | any_(park))
    else: p.keep &= ~(any_(inside) | any_(park))
    if p.node.startswith(("bg_bld", "bg_roof")): p.keep &= ~((c[:, 0] > -263) & (c[:, 0] < -227) & (c[:, 2] > -78) & (c[:, 2] < -36))      # a later house by the running track
uvl = LAND[..., [0, 2]] @ AF[:2] + AF[2]; k1.add("ground", LAND, uv=uvl, node="bg_near_ground_1990"); _n = np.stack([-np.gradient(H, ST, axis=1), np.ones_like(H), -np.gradient(H, ST, axis=0)], -1); _n /= np.linalg.norm(_n, axis=-1, keepdims=True); _K = ("bg_near_ground_1990", "ground", False); _V, _, _U, _c = k1.new[_K][0]; k1.new[_K][0] = (_V, _n[np.rint((_V[..., 2] - gz_[0, 0]) / ST).astype(int), np.rint((_V[..., 0] - gx_[0, 0]) / ST).astype(int)], _U, _c)      # the land is lit as one soft surface
k1.add("road_asphalt", np.concatenate([a for a, _ in RD]), uv=np.concatenate([b for _, b in RD]), col=np.array([255.0, 255, 255]), node="bg_roads_1990"); k1.add("road_line", np.concatenate(RL), node="bg_road_lines_1990"); k1.add("car_paint", np.concatenate(CV), col=np.concatenate(CC), node="bg_cars_1990")
# ---- the sports ground in the north-west: shelters, nets, the arched hall, lamps, the pitch beyond the side road (numbers in the part before)
k1.paint("nw_built", (255, 255, 255), rough=.92); k1.paint("nw_net", (176, 180, 172), rough=.95, alpha=.26); NV, NC, NT = [], [], []
def nput(V, c): V = np.asarray(V, float); NV.append(V); NC.append(np.broadcast_to(np.array(c, float), V.shape))
hy = lambda x, z: float(HY(np.array([[x, z]]))[0]); PW, PD = (222, 224, 220), (92, 98, 100)
def post(x, z, h, r=.05, c=PD, y=None): y = hy(x, z) if y is None else y; nput(box(V3(x, y + h / 2 - .2, z), V3(r, 0, 0), UP * (h / 2 + .2), V3(0, 0, r)), c); return V3(x, y + h, z)
def rail(a, b, r=.035, c=PD): u = (b - a) / np.linalg.norm(b - a); n = np.cross(u, UP); n /= np.linalg.norm(n); nput(box((a + b) / 2, (b - a) / 2, np.cross(n, u) * r, n * r), c)
def netting(a, b, h, step=5.0, cloth=None, c=PD, top=True):      # a line of posts with a net, or cloth, between them
    a, b = np.array(a, float), np.array(b, float); m = max(1, int(round(np.linalg.norm(b - a) / step))); T_ = [post(*(a + (b - a) * i / m), h, c=c) for i in range(m + 1)]
    for p, q in zip(T_, T_[1:]):
        if top: rail(p, q, c=c)
        g_ = quad(p - UP * h, q - UP * h, q, p); (nput(quad(p - UP * h, q - UP * h, q - UP * .3, p - UP * .3), cloth) if cloth else NT.append(g_))
for (a, b) in SHEL:
    a, b = np.array(a), np.array(b); L = np.linalg.norm(b - a); u = (b - a) / L; n = np.array([u[1], -u[0]]); y = max(hy(*a), hy(*b)); U3, N3 = V3(u[0], 0, u[1]), V3(n[0], 0, n[1]); m = V3(*((a + b) / 2)[[0]], 0, ((a + b) / 2)[1])
    nput(box(m + UP * (y + 2.75), U3 * L / 2, (UP + N3 * -.04) * .07, N3 * 2.35 + UP * .12), (232, 232, 226)); nput(box(m + UP * (y + .02), U3 * (L / 2 - .3), UP * .05, N3 * 1.9), (170, 160, 142))
    for k in np.linspace(-1, 1, 5):
        for s in (-1, 1): p = m + U3 * k * (L / 2 - .5) + N3 * s * 1.75; post(p[0], p[2], 2.72 + .09 * s, .06, PW, y)
    nput(box(m + UP * (y + .48), U3 * (L / 2 - 1), UP * .04, N3 * .22), (150, 120, 88)); [post(*(m + U3 * k * (L / 2 - 1.4))[[0, 2]], .46, .05, PD, y) for k in (-1, -.33, .33, 1)]
for c_ in COURTS: a, b = c_ - _u * 6.4, c_ + _u * 6.4; netting(a, b, 1.02, 12.8, c=PD, top=False); p, q = [V3(e[0], hy(*e) + 1.0, e[1]) for e in (a, b)]; rail(p, q, .04, (226, 226, 220))
for a, b in zip(CSUR, np.roll(CSUR, -1, 0)): netting(a, b, 3.0, 4.6, cloth=(52, 66, 70) if a[0] > 109 and a[0] < 112 else None)
for x in (158.4, 166.0, 176.2, 186.2, 196.2): z0 = -238.0 + (x - 158.4) * .08; netting((x, z0), (x + .3, z0 + 13.8), 3.6, 4.6, c=(196, 198, 192))
for x in (166.0, 186.2): z0 = -238.0 + (x - 158.4) * .08; netting((x, z0), (x + 10.1, z0 + .8), 3.6, 5.0, c=(196, 198, 192))
netting((195.4, -350.0), (195.1, -341.0), 4.6, 4.5, c=(196, 198, 192)); netting((195.4, -350.0), (190.4, -351.4), 4.6, 5, c=(196, 198, 192)); netting((195.1, -341.0), (190.2, -340.0), 4.6, 5, c=(196, 198, 192))
for (x, z), h in zip([(118.3, -345), (146.5, -295.7), (118.9, -307.8), (98.9, -346.6), (111.5, -264.6), (56.4, -308.7), (247.3, -397.6), (235.5, -382.9)], [10.2, 12.5, 8, 9.4, 11, 9, 22, 14]): p = post(x, z, h, .09 if h < 15 else .16, (190, 192, 190)); nput(box(p, V3(.55, 0, 0), UP * .16, V3(0, 0, .22)), (226, 226, 220))
# the hall: a half-round roof of white sheet 28 m wide on the ground, open-ended rim over a pale end wall in the west, rounded off in the east; two bands of clear sheet and a raised cowl along the top
HA, Hw, Hv = np.array([114.9, -355.8]), np.array([.98914, .14698]), np.array([.14698, -.98914]); HR_, HH_, HS, HE = 14.0, 13.5, 22.5, 11.0; hy0 = hy(*(HA + Hw * 12 + Hv * 7)) - .1
def hp(s, a, dh=0.0, f=0.0): c_, s_ = np.cos(f), np.sin(f); o = HR_ - (HR_ + dh) * c_ * np.cos(a); q = HA + Hw * (s + (HE + dh) * s_) + Hv * o; return V3(q[0], hy0 + (HH_ + dh) * c_ * np.sin(a), q[1])
hm = lambda s: V3(*(HA + Hw * s + Hv * HR_)[[0]], hy0, (HA + Hw * s + Hv * HR_)[1]); HC = (206, 211, 215); AN = np.radians(np.linspace(0, 180, 25))
def shell(s0, s1, a0, a1, c, dh=0.0):
    for a, b in zip(np.linspace(a0, a1, max(1, int(round((a1 - a0) / 7.5))) + 1)[:-1], np.linspace(a0, a1, max(1, int(round((a1 - a0) / 7.5))) + 1)[1:]): a, b = np.radians(a), np.radians(b); g_ = quad(hp(s0, a, dh), hp(s1, a, dh), hp(s1, b, dh), hp(s0, b, dh)); nput(face(g_, g_.mean((0, 1)) - hm((s0 + s1) / 2)), c)
shell(0, HS, 0, 30, HC); shell(0, 2.4, 30, 180, HC); shell(2.4, HS, 30, 36, (236, 238, 234)); shell(2.4, HS, 36, 42, HC); shell(2.4, HS, 42, 50, (236, 238, 234)); shell(2.4, HS, 50, 180, HC)
shell(2.0, HS + 1.0, 54, 84, (228, 230, 226), .9); shell(2.0, HS + .4, 84, 126, (66, 86, 116), .9)
for s_, e_ in ((2.0, -1), (HS + 1.0, 1)):
    for a, b in zip(np.radians(np.linspace(54, 126, 10))[:-1], np.radians(np.linspace(54, 126, 10))[1:]): nput(face(quad(hp(s_, a, -.5), hp(s_, b, -.5), hp(s_, b, .9), hp(s_, a, .9)), e_ * V3(Hw[0], 0, Hw[1])), (228, 230, 226))
for a in np.radians((54, 126)): g_ = quad(hp(2.0, a, -.2), hp(HS + 1, a, -.2), hp(HS + 1, a, .9), hp(2.0, a, .9)); nput(face(g_, V3(-Hv[0], .3, -Hv[1]) * (1 if a < 1.5 else -1)), (60, 66, 76))
FF = np.linspace(0, np.pi / 2, 7)
for i in range(6):
    for a, b in zip(AN[:-1], AN[1:]): g_ = quad(hp(HS, a, 0, FF[i]), hp(HS, a, 0, FF[i + 1]), hp(HS, b, 0, FF[i + 1]), hp(HS, b, 0, FF[i])); nput(face(g_, g_.mean((0, 1)) - hm(HS)), (232, 235, 233) if i in (2, 4) and .9 < (a + b) / 2 < 1.5 else HC)
for a, b in zip(AN[:-1], AN[1:]):      # the end wall set back under the rim, and the rim's underside
    nput(face(np.array([[hm(.8), hp(.8, a, -.25), hp(.8, b, -.25)]]), V3(-Hw[0], 0, -Hw[1])), (230, 228, 214)); g_ = quad(hp(0, a, -.25), hp(.8, a, -.25), hp(.8, b, -.25), hp(0, b, -.25)); nput(face(g_, hm(.4) - g_.mean((0, 1))), (96, 100, 108)); nput(face(quad(hp(0, a, -.25), hp(0, b, -.25), hp(0, b), hp(0, a)), V3(-Hw[0], 0, -Hw[1])), HC)
_b = [HA + Hw * s for s in np.linspace(0, HS, 6)] + [HA + Hw * (HS + HE * np.sin(q)) + Hv * HR_ * (1 - np.cos(q)) for q in np.linspace(0, np.pi, 13)[1:]] + [HA + Hw * s + Hv * 2 * HR_ for s in np.linspace(HS, 0, 6)[1:]]      # the kerb it stands on
for a, b in zip(_b, _b[1:] + _b[:1]): n = np.array([(b - a)[1], -(b - a)[0]]); m = (a + b) / 2; n = V3(n[0], 0, n[1]); n *= np.sign(n @ (V3(m[0], 0, m[1]) - hm(12) * [1, 0, 1])); nput(face(quad(V3(a[0], hy0 - 2.2, a[1]), V3(b[0], hy0 - 2.2, b[1]), V3(b[0], hy0 + .02, b[1]), V3(a[0], hy0 + .02, a[1])), n), (160, 156, 146))
# the yard of sheds and the long white roof beside the running track
for x, z, L, W, h, az, wl, rf in ((-220.6, -50.2, 11.0, 4.4, 3.0, 29, (150, 128, 104), (168, 164, 152)), (-222.0, -45.0, 6.4, 2.8, 2.6, 2, (134, 84, 66), (158, 118, 98)), (-215.0, -58.5, 7.4, 3.6, 2.8, 38, (140, 84, 64), (160, 154, 140)), (-223.7, -29.0, 4.4, 4.2, 2.7, 4, (150, 160, 170), (142, 156, 170)), (-231.0, -52.5, 2.8, 5.6, 2.7, 4, (170, 166, 154), (188, 188, 178)), (-171.3, 9.2, 22.0, 5.5, 3.2, 38, (176, 172, 160), (222, 226, 226))):
    u, y = V3(np.cos(np.radians(az)), 0, np.sin(np.radians(az))), hy(x, z); n = V3(-u[2], 0, u[0]); o = V3(x, y, z); nput(box(o + UP * (h - .5) / 2, u * L / 2, UP * (h + .5) / 2, n * W / 2), wl)
    for s in (-1, 1): r_ = quad(o - u * (L / 2 + .3) + n * s * (W / 2 + .3) + UP * (h - .1), o + u * (L / 2 + .3) + n * s * (W / 2 + .3) + UP * (h - .1), o + u * (L / 2 + .3) + UP * (h + .55), o - u * (L / 2 + .3) + UP * (h + .55)); nput(face(r_, UP), rf); nput(face(np.array([[o + u * s * L / 2 + n * W / 2 + UP * h, o + u * s * L / 2 - n * W / 2 + UP * h, o + u * s * L / 2 + UP * (h + .5)]]), u * s), wl)
    for k in np.linspace(-1, 1, max(1, int(L / 4)))[: 5]: nput(box(o + u * k * (L / 2 - 1.2) + n * W / 2 + UP * 1.05, u * .5, UP * 1.0, n * .03), (62, 64, 66))
# the pitch beyond the side road: a mown olive field with a pale run along its east side and a goal at its near end
def drape(P4, c, nx, nz, up): q = lambda i, j: (lambda w: V3(w[0], hy(*w) + up, w[1]))(P4[0] * (1 - i) * (1 - j) + P4[1] * i * (1 - j) + P4[2] * i * j + P4[3] * (1 - i) * j); [nput(face(quad(q(i / nx, j / nz), q((i + 1) / nx, j / nz), q((i + 1) / nx, (j + 1) / nz), q(i / nx, (j + 1) / nz)), UP), c) for i in range(nx) for j in range(nz)]
drape(np.array([(147, -399), (252, -399), (252, -488), (147, -488)], float), (66, 82, 50), 14, 12, .05); drape(PITCH, (104, 110, 66), 14, 16, .12); drape(PITCH[[1, 1, 2, 2]] + np.array([[1.5, 0], [6, 0], [6, 0], [1.5, 0]]), (186, 178, 152), 1, 16, .13)
for a, b in ((0, 1), (1, 2), (3, 0)): e = PITCH[a] + (PITCH.mean(0) - PITCH[a]) * .05, PITCH[b] + (PITCH.mean(0) - PITCH[b]) * .05; n = e[1] - e[0]; n = np.array([-n[1], n[0]]) / np.linalg.norm(n) * .09; drape(np.array([e[0] - n, e[0] + n, e[1] + n, e[1] - n]), (222, 224, 214), 1, 20, .16)
for z_ in (-402.6,): p, q = post(193.4, z_, 2.44, .06, PW), post(200.7, z_, 2.44, .06, PW); rail(p, q, .06, PW)
road([(268.5, -359), (260.1, -360.9), (251, -365.4), (237.7, -370.6), (224.3, -373.7), (207.7, -374.8), (192.1, -376.1), (178.3, -379.6), (166, -384), (150, -390), (134, -397)], 5.6, False)
k1.add("nw_built", np.concatenate(NV), col=np.concatenate(NC), node="bg_sport_1990"); k1.add("nw_net", np.concatenate(NT), node="bg_sport_nets_1990"); print("sports ground", sum(map(len, NV)), "nets", sum(map(len, NT)))
_trs = lambda L, r, h, k: [(x + rng.uniform(-.8, .8), z + rng.uniform(-.8, .8), r * rng.uniform(.8, 1.2), h * rng.uniform(.8, 1.2), k) for x, z in L]
NWT = _trs([(207.7, -371.6), (214.3, -371.2), (219.9, -370.6), (202.3, -371.6), (196.4, -371.6), (190.6, -372), (185.1, -373), (180.3, -374), (227.2, -369.6)], 1.5, 2.6, 2) + _trs([(173, -389), (178.6, -388.2), (183.9, -386.8), (190, -386), (196.8, -385.5), (203.5, -385.3), (211.7, -384.9), (217.3, -384.6), (222.3, -384), (228.1, -383), (235.9, -380.5), (241.7, -377), (247.6, -375), (253, -372.6), (172, -393), (164, -393), (158, -396), (150, -398)], 3.0, 6.4, 0) \
    + _trs([(108.1, -347.8), (104.2, -348), (112.6, -347.6), (95.5, -348.4), (90.2, -348.3), (86.1, -348.6), (78, -349), (70, -349), (62, -349)], 1.7, 3.0, 2) + _trs([(240.3, -362.1), (235.1, -350.9), (234, -339.2), (237, -338), (233.1, -329.3), (231.9, -322.8), (230.9, -316.9)], 1.3, 2.6, 1)

k1.save(OUT + "/bruce_backdrop_part1.glb"); print("surrounds:", n0, "->", sum(int(p.keep.sum()) for p in k1.prims) + len(LAND) + sum(map(len, CV)), "triangles; land", len(LAND), "vehicles", sum(map(len, CV)))
# ---- the trees: where they stood in May 1990
tr = np.frombuffer(open(BKS + "/backdrop_trees.bin", "rb").read(), "<f4").reshape(-1, 6); tc = np.frombuffer(open(BKS + "/backdrop_trees_col.bin", "rb").read(), "<f4").reshape(-1, 3); c = tr[:, :3]
SQ = lambda x, z: (x > -240) & (x < 272) & (z > -296) & (z < 214)
gone = SQ(c[:, 0], c[:, 2]) | inpoly(NWZ, c[:, 0], c[:, 2]) | park(c) | ((c[:, 2] >= 205) & (c[:, 2] < 330) & (c[:, 0] > -330) & (c[:, 0] < 430)); N = SITE["trees"].astype(float); m = SQ(N[:, 0], N[:, 1]); N = N[m]
# the trees of the forecourt and along the stone walls, each where and as wide as the two photos show it (x, z, radius, height, kind)
PT = np.array([(20.9, -152.8, 5.0, 8.8, 4), (6.5, -152.7, 3.2, 5.6, 4), (-6.6, -148.9, 4.2, 7.4, 4), (-10.7, -147.1, 3.6, 6.3, 4), (-13.9, -144.5, 3.8, 6.6, 4), (-18.0, -141.5, 4.4, 7.7, 4), (-13.7, -161.4, 3.4, 6.0, 4), (-8.5, -168.5, 2.6, 4.5, 4), (-26.5, -157.6, 3.0, 5.2, 4), (-25.1, -163.2, 3.2, 5.6, 4),
    (-79.5, -97.5, 4.6, 8.0, 3), (-94.5, -97.3, 4.6, 8.0, 3), (-96.5, -84.5, 4.0, 7.0, 3), (-100, -79.5, 3.6, 6.3, 3), (-101, -72, 3.0, 5.2, 3), (-106.5, -63.5, 3.2, 5.6, 3), (-91.2, -20.6, 4.0, 7.0, 4), (-90.4, -15.4, 4.0, 7.0, 4), (-89.4, -9.4, 4.0, 7.0, 4), (-88.8, -3.7, 4.0, 7.0, 4)]
    + [(x, z, 2.3, 3.8, 1) for x, z in ((25.7, -159.5), (23.9, -163.1), (18.4, -165.6), (18.4, -167.9), (17.1, -171.0), (12.9, -174.3), (8.4, -177.2), (5.5, -179.0), (2.3, -179.7), (-1.4, -180.2), (-4.2, -179.7), (21.3, -167.6), (26.1, -163.0), (11.3, -159.3), (12.3, -161.2), (19.7, -162.5), (21.0, -159.4), (14.0, -171.9))]
    + NWT)
dn = np.hypot(N[:, None, 0] - PT[None, :, 0], N[:, None, 1] - PT[None, :, 1]).min(1); N = N[(dn > 4.5) & ~((N[:, 4] == 3) & (N[:, 2] < 2.5) & (N[:, 0] > -108) & (N[:, 0] < -36) & (N[:, 1] > -150) & (N[:, 1] < -34))]; N = np.vstack([N, PT]); y = GY(N[:, 0], N[:, 1])
far_ = np.hypot(N[:, 0] - CEN[0], N[:, 1] - CEN[1]) > ROUT; yo = LinearNDInterpolator(_v[:, [0, 2]], _v[:, 1])(N[:, :2]); y = np.where(far_ & np.isfinite(yo), yo, y)
# the same bush carries on south and east of the traced square
P2 = []; ce = {}
for _ in range(26000):
    x, z = rng.uniform(-330, 430), rng.uniform(40, 330)
    if (z < 214 and x < 272) or (x > 235 and z < 53) or (np.sin(x * .021 + 1) + np.sin(z * .027 + x * .009) < -1.25): continue
    r = rng.uniform(2.9, 4.4); q = (int(x // 9), int(z // 9))
    if any((x - a) ** 2 + (z - b) ** 2 < (r + s) ** 2 * .8 for i in (-1, 0, 1) for j in (-1, 0, 1) for a, b, s in ce.get((q[0] + i, q[1] + j), ())): continue
    ce.setdefault(q, []).append((x, z, r)); P2.append((x, z, r, np.interp(r, [2.9, 4.4], [9, 16]) * rng.uniform(.88, 1.12), 0))
P2 = np.array(P2); y2 = LinearNDInterpolator(_v[:, [0, 2]], _v[:, 1])(P2[:, :2]); g_ = np.isfinite(y2); N = np.vstack([N, P2[g_]]); y = np.r_[y, y2[g_]]
HED = [(x, z) for z in np.arange(-140, 28, 3.3) for x in (264.2 + rng.uniform(-1, 1),) if rng.random() < .85]; yh = OLDY(np.array(HED)); N = np.vstack([N, np.array([(x, z, rng.uniform(1.1, 1.8), rng.uniform(2.0, 3.8), 2) for x, z in HED])]); y = np.r_[y, yh]
# the bush closes over: crowns of every size that touch, as in both photos of 1990; the planted shrubs vary too
k0 = N[:, 4] == 0; k1 = ((N[:, 4] == 1) | (N[:, 4] == 2)) & (N[:, 2] < 3.4); g0 = rng.beta(1.6, 2.4, len(N)); N[k0, 2] *= 1.1 + .75 * g0[k0]; N[k0, 3] *= .86 + .5 * g0[k0]; N[k1, 2] *= .85 + .6 * g0[k1]; N[k1, 3] *= .85 + .5 * g0[k1]
KC = np.array([[.044, .046, .030], [.029, .037, .022], [.041, .051, .033], [.088, .086, .026], [.066, .080, .026]]); sh = rng.normal(1, .13, (len(N), 1)); col = KC[N[:, 4].astype(int)] * sh * rng.normal(1, .05, (len(N), 3)); bl = (N[:, 4] == 2) & (rng.random(len(N)) < .16); col[bl] = np.array([.052, .066, .068]) * sh[bl]       # some wattles and blue gums
T2 = np.c_[N[:, 0], y - .1, N[:, 1], N[:, 3], N[:, 2], rng.random(len(N)) * 3.0]; T2 = np.vstack([tr[~gone], T2]).astype("<f4"); K2 = np.vstack([tc[~gone], col]).astype("<f4"); print("trees", len(tr), "->", len(T2), "range of the old paints", np.percentile(tc, [5, 50, 95], axis=0).round(3).tolist())
open(OUT + "/backdrop_trees.bin", "wb").write(T2.tobytes()); open(OUT + "/backdrop_trees_col.bin", "wb").write(K2.tobytes())
