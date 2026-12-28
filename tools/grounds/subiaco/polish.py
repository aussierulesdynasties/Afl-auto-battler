"""Subiaco Oval about 2000, built from numbers: python tools/grounds/subiaco/polish.py [OUTDIR]
Everything is measured, nothing traced from a picture's pixels: plan from the near-vertical aerial of December 2014 (the stands
of 2000 stood unchanged until 2019; every roof point corrected for the lean, 0.04 m east and 0.22 m south a metre of height), heights from
the level photo taken in the south seats (camera solved on goal posts, light tower and eight roof masts), look from the air photo of
about 2000. Metres; x east, y up, z south in the aerial frame, shifted by OFF into the backdrop's frame at the end.
Round the ground a place is (t, d): t the angle of the fence ellipse in degrees (0 east, 90 south, 180 west, 270 north), d metres outside the fence."""
import io, os, sys
import numpy as np, shapely
from shapely.geometry import Polygon, Point
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from glbkit import Kit, quad, box, beam, tube
HERE = os.path.dirname(os.path.abspath(__file__)); GR = os.path.join(HERE, "../../../assets/grounds/")
OUT = sys.argv[1] if len(sys.argv) > 1 else GR + "subiaco"
A, B, TH = 95.46, 65.58, np.radians(.49); C = np.array([2.8, -4.5]); OFF = np.array([-6.0, 0, -12.5])
rng = np.random.default_rng(7); PARTS = {}; SEATS = []

# ------------------------------------------------------------------------------------------------ places
def ell(t):
    t = np.radians(np.asarray(t, float)); x, z = A * np.cos(t), B * np.sin(t); nx, nz = np.cos(t) / A, np.sin(t) / B; L = np.hypot(nx, nz); nx, nz = nx / L, nz / L; c, s = np.cos(TH), np.sin(TH)
    return np.stack([C[0] + x * c - z * s, C[1] + x * s + z * c], -1), np.stack([nx * c - nz * s, nx * s + nz * c], -1)
def P(t, d, y=0.0):
    p, n = ell(t); d = np.asarray(d, float)[..., None] if np.ndim(d) else d; q = p + n * d; return np.stack([q[..., 0], np.broadcast_to(y, q[..., 0].shape), q[..., 1]], -1)
def speed(t, d):      # metres a degree at offset d
    r = np.radians(t); k = np.hypot(A * np.sin(r), B * np.cos(r)); return (k + d * A * B / k ** 2) * np.pi / 180
def td(p):
    q = np.atleast_2d(np.array(p, float)) - C; x = q[:, 0] * np.cos(TH) + q[:, 1] * np.sin(TH); z = -q[:, 0] * np.sin(TH) + q[:, 1] * np.cos(TH); t = np.arctan2(z / B, x / A)
    for _ in range(30):
        ex, ez = A * np.cos(t), B * np.sin(t); g = (x - ex) * (-A * np.sin(t)) + (z - ez) * (B * np.cos(t)); h = (A * np.sin(t)) ** 2 + (B * np.cos(t)) ** 2 + (x - ex) * A * np.cos(t) + (z - ez) * B * np.sin(t); t = t + g / h
    return np.degrees(t) % 360, np.hypot(x - A * np.cos(t), z - B * np.sin(t)) * np.sign((x / A) ** 2 + (z / B) ** 2 - 1)
def even(t0, t1, d, step, n=None):   # t values an equal length apart at offset d
    g = np.linspace(t0, t1, 800); s = np.r_[0, np.cumsum((speed(g[1:], d) + speed(g[:-1], d)) / 2 * np.diff(g))]; n = n or max(1, int(np.ceil(s[-1] / step - .02))); return np.interp(np.linspace(0, s[-1], n + 1), s, g)
def ln(t0, t1, d): return len_(t0, t1, d)
def len_(t0, t1, d): g = np.linspace(t0, t1, 60); return float(np.trapezoid(speed(g, d), g))
def curve(pts, h, wrap=0):           # a roof edge read off the aerial at height h -> smooth d(t)
    t, d = td(np.array(pts, float) + [.04 * h, .22 * h]); t = np.where(t < wrap, t + 360, t); o = np.argsort(t); c = np.polyfit((t[o] - t.mean()) / 60, d[o], 5 if len(t) > 12 else 3)
    lo, hi = t.min(), t.max(); return lambda x: np.polyval(c, (np.clip(np.asarray(x, float), lo, hi) - t.mean()) / 60)

# ------------------------------------------------------------------------------------------------ surfaces
def face(V, D):       # corners turned so that the normal runs with D
    V = np.asarray(V, float).reshape(-1, 3, 3).copy(); n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); b = (n * D).sum(1) < 0; V[b] = V[b][:, [0, 2, 1]]; return V
def put(mat, V, uv=None): PARTS.setdefault(mat, []).append((np.asarray(V, float).reshape(-1, 3, 3), uv))
UP, DN = np.array([0, 1., 0]), np.array([0, -1., 0])
def out(V, sgn=1):    # outward (or inward) direction of each triangle, level
    m = V.mean(1); D = np.zeros_like(m); D[:, 0], D[:, 2] = (m[:, 0] - C[0]) / A ** 2, (m[:, 2] - C[1]) / B ** 2; return D * sgn * 1000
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
            for t, w in sp:       # half steps up the aisle
                if i and a < t < b:
                    p = P(t, d - dep * .25, y - rise * .75); nn = ell(t)[1]; put(mat, box(p, np.array([-nn[1], 0, nn[0]]) * w, UP * rise * .25, np.array([nn[0], 0, nn[1]]) * dep * .25))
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
def flat(poly, at, n, w, mat):
    """A flat plate cut from a shapely polygon, holes and all: at(x, y) puts a point in space, n the plate's level normal, w its thickness."""
    s = np.asarray(n, float) * w / 2
    for g in getattr(poly, "geoms", [poly]):
        V = np.array([[at(*p) for p in list(q.exterior.coords)[:3]] for q in shapely.constrained_delaunay_triangles(g).geoms]); put(mat, face(V + s, s)); put(mat, face(V - s, -s))
        for r in (g.exterior, *g.interiors):
            q = np.array(r.coords); m = (q[1:] + q[:-1]) / 2; e = q[1:] - q[:-1]; o = np.stack([e[:, 1], -e[:, 0]], 1); f = [quad(at(*x) - s, at(*y) - s, at(*y) + s, at(*x) + s) for x, y in zip(q[:-1], q[1:])]
            for t_, k, h in zip(f, m, o): sg = 1 if not g.contains(Point(*(k + h * 1e-3 / max(np.linalg.norm(h), 1e-9)))) else -1; put(mat, face(t_, at(*(k + h * sg)) - at(*k)))
def plate(mat, t, pts, w, holes=()):       # the same standing on the radial line t: pts [(d, y)...], holes (d, y, radius)
    n = ell(t)[1]; g = Polygon(pts)
    for d, y, r in holes: g = g.difference(Polygon([(d + r * np.cos(k), y + r * np.sin(k)) for k in np.linspace(0, 2 * np.pi, 13)[:-1]]))
    flat(g, lambda d, y: P(t, d, y), (-n[1], 0, n[0]), w, mat)

# ------------------------------------------------------------------------------------------------ the roofs' edges, read off the aerial
FE = curve([(-4,-90.2),(0,-90.3),(10,-90),(20,-89.2),(30,-87.3),(40,-84),(50,-80.5),(60,-76.5),(70,-72.3),(80,-66.5),(90,-59.5),(100,-49.5),(107,-38),(112,-25),(114,-12),(114,0),(112.5,10),(109.3,20),(101.5,32),(90,43.5),(80,49.5),(70,56),(58,62.5)], 18.5, 200)
BE = curve([(-4,-106),(10,-105.8),(20,-104.8),(30,-103),(40,-101),(97,-77),(104,-69),(111.5,-61),(118.5,-51.5),(123.5,-41),(127,-30),(129.5,-18.5),(130,-6.5),(129.5,5),(126.5,16),(122.5,27),(117,37.5),(110,47),(102,55.5),(93.5,62),(83,70),(63.5,78)], 18.5, 200)
FN = curve([(-109.5,-24),(-108.5,-30),(-105,-42),(-100,-50.5),(-90,-61),(-80,-68),(-70,-73.5),(-60,-78),(-50,-82),(-40,-84.5),(-30,-87),(-20,-89),(-10,-90),(-4,-90.2)], 17.8)
BN = curve([(-125.5,-24),(-122.5,-32),(-117,-45),(-108,-60),(-100,-70),(-90,-78),(-76,-88),(-60,-95.5),(-32,-101),(-20,-104),(-4,-106)], 17.0)
FW = curve([(-96,29.5),(-102,18),(-106.5,8),(-109,0),(-109.5,-10),(-109.5,-24)], 25.0); BW = curve([(-107.5,37.5),(-113.5,28),(-119,16),(-123,3),(-125.3,-10),(-125.5,-24)], 24.0)
FS = curve([(-55,62),(-60,60),(-70,54.5),(-80,47.5),(-88,40),(-95,31)], 18.0); BS = curve([(-62.5,75),(-75,69),(-83,63),(-92,56),(-100,48),(-107,39)], 17.5)
T_SW0, T_SW1, T_W1, T_NW1, T_N1, T_E1 = 121.0, 152.6, 187.6, 266.3, 319.0, 418.2       # where one stand ends and the next begins
R0, RL = .35, .26                # the lowest row's floor and the rise of the lower rows
DW = 12.4                       # the wall at the top of the lower rows
FLOOR = lambda: None

def roof(mat, ts, f, b, yf, yb, lip="lip", th=.32, bays=None, seam=None, soffit="soffit"):
    """A roof deck from the front edge f(t) to the back b(t): top, underside, a deep front lip, seams or roof lights along the falls."""
    F, Bk = f(ts), b(ts); yf = np.broadcast_to(yf, ts.shape).astype(float); yb = np.broadcast_to(yb, ts.shape).astype(float)
    strip(mat, ts, F, yf, Bk, yb, up=1, along=True); strip(soffit, ts, F, yf - th, Bk, yb - th, up=-1); strip(lip, ts, F - .12, yf - .62, F - .12, yf + .06, sgn=-1); strip(lip, ts, F - .12, yf + .06, F + .1, yf + .06, up=1); strip(lip, ts, F - .12, yf - .62, F + .1, yf - .62, up=-1)
    strip(lip, ts, F + .1, yf - .62, F + .1, yf - th, sgn=1); strip(lip, ts, Bk + .05, yb - .5, Bk + .05, yb + .05, sgn=1); strip(lip, ts, Bk - .1, yb + .05, Bk + .05, yb + .05, up=1)
    for k in (0, -1): put(lip, quad(P(ts[k], F[k] - .12, yf[k] - .62), P(ts[k], Bk[k] + .05, yb[k] - .5), P(ts[k], Bk[k] + .05, yb[k] + .06), P(ts[k], F[k] - .12, yf[k] + .07)))
    yy = lambda t, u: np.interp(t, ts, yf) * (1 - u) + np.interp(t, ts, yb) * u; dd = lambda t, u: f(np.array([t]))[0] * (1 - u) + b(np.array([t]))[0] * u
    if seam:
        m, w, h = seam
        for t in bays: bar(m, P(t, dd(t, .01), yy(t, .01) + h / 2), P(t, dd(t, .99), yy(t, .99) + h / 2), w, h)
    return dd, yy
def truss(t, dd, yy, u0, u1, h0, h1, mat="green", n=6, th=.32):
    """A steel truss under the roof along the fall at t, from u0 (front) to u1 (back): bottom chord h0 to h1 under the deck, zigzag webs."""
    tp = lambda u: P(t, dd(t, u), yy(t, u) - th - .08); bt = lambda u: P(t, dd(t, u), yy(t, u) - th - (h0 + (h1 - h0) * (u - u0) / (u1 - u0))); bar(mat, tp(u0), tp(u1), .12, .16); bar(mat, bt(u0), bt(u1), .14, .14); U = np.linspace(u0, u1, n + 1)
    for i in range(n): bar(mat, bt(U[i]), tp((U[i] + U[i + 1]) / 2), .07); bar(mat, tp((U[i] + U[i + 1]) / 2), bt(U[i + 1]), .07)
def ring(bays, dd, yy, u, h, mat="green", th=.32, n=4):
    """A truss running round under the roof at u of its depth, h deep, the bays' trusses tied by it."""
    for a, b in zip(bays[:-1], bays[1:]):
        t = np.linspace(a, b, n + 1); top = [P(x, dd(x, u), yy(x, u) - th - .1) for x in t]; bot = [P(x, dd(x, u), yy(x, u) - th - h) for x in t]
        for i in range(n): m = (bot[i] + bot[i + 1]) / 2; bar(mat, bot[i], bot[i + 1], .13); bar(mat, top[i], top[i + 1], .1); q = (top[i] + top[i + 1]) / 2; bar(mat, bot[i], q, .06); bar(mat, q, bot[i + 1], .06)
def mast(t, d, y0, yr, up=4.35, reach=7.5):
    """A dark green steel fin standing off the wall face d: a long plate, a metre deep where it passes the roof's edge yr, tapering up to its tip and down to a point at its foot y0,
    round holes through it, its stay down to the roof (the street photos)."""
    o = lambda y: d + 1.35 - .35 * (y - y0) / (yr + up - y0); i_ = lambda y: np.interp(y, [y0, yr - .4, yr + up], [o(y0) - .25, d + .14, o(yr + up) - .34])
    plate("green", t, [(o(y0), y0), (o(yr + up), yr + up), (i_(yr + up), yr + up), (i_(yr - .4), yr - .4), (i_(y0), y0)], .16, [((o(y) + i_(y)) / 2, y, r) for y, r in ((yr + 2.75, .1), (yr + 1.9, .16), (yr + .95, .23), (yr - .15, .23), (yr - 1.1, .16))])
    bar("green", P(t, i_(yr + up - .5) + .1, yr + up - .5), P(t, d - reach, yr + .35), .15); bar("green", P(t, d - reach, yr + .5), P(t, d - reach, yr - .1), .16)

BOARD = ["b_white", "b_blue", "b_yellow", "b_red", "b_white", "b_black", "b_orange", "b_white", "b_navy"]
def boards(t0, t1, d, y0, y1, cols=BOARD, step=7.4, gap=.25, k=0, only=None):
    """Plain coloured hoardings fixed on a tier's front."""
    ts = even(t0, t1, max(float(np.ravel(d(np.array([t0])))[0]) if callable(d) else d, 0), step)
    for i, (a, b) in enumerate(zip(ts[:-1], ts[1:])):
        c = cols[(i + k) % len(cols)]
        if only and c not in only: continue
        g = gap / 2 / speed(a, 12); q = np.linspace(a + g, b - g, 4); f = d if callable(d) else (lambda x: np.full(np.shape(x), float(d))); curb(c, q, lambda x: f(x) - .1, lambda x: f(x) - .02, y0, y1)

def stand(t0, t1, bays, low=13, wall=(4.0, 5.15), mid=4, midy=4.5, front=13.4, band=(8.1, 9.35), up=20, upy=8.95, rise=.38, back=None, doors=(), races=(), vom=(3, 7), dep=.8, half=True, conc=6.0, lowvom=(), lowais=None, upv=None, seats=True):
    """The common section: lower rows, wall, covered middle rows, concourse, upper deck with doorways, all from the numbers given."""
    A_ = even(t0, t1, 24, 2.9); ends = [t0, t1]; ais = [b for b in bays if t0 + .4 < b < t1 - .4]; r0 = R0; rl = RL; la = [b for b in (bays if lowais is None else lowais) if t0 + .4 < b < t1 - .4 and not any(abs(b - x) < (w + .7) / speed(b, 7) for x, w in races)]
    if low:
        tier(t0, t1, low, 1.55, dep, r0, rl, aisles=la, races=races, base=-.1); yl = r0 + (low - 1) * rl; de = 1.55 + low * dep
        hol = [(t - w / speed(t, 12), t + w / speed(t, 12)) for t, w in races]
        for u, v in cut(t0, t1, hol):
            strip("tread", even(u, v, DW, 2.9), de, yl, DW + (0 if wall else 1.0), yl, up=1)
        if wall:
            low_ = midy + .2 < yl + 2.3 and mid; gates = [(x, 1.15) for x in doors if low_ and t0 + 1.5 < x < t1 - 1.5]; hog = [(x - w / speed(x, 12), x + w / speed(x, 12)) for x, w in gates]; ng = min(mid, sum(midy + i * .3 < yl + 2.3 for i in range(mid))) if mid else 0
            for x, w in gates:      # a way in cut down through the covered rows: cheek walls, floor, the dark passage under the concourse, a wall round the hole
                db = DW + .3 + ng * dep; top = midy + (ng - 1) * .3; q = lambda d: np.array([x - w / speed(x, d), x + w / speed(x, d)]); ts = q(DW + 1); ch = yl + 2.1
                for sg in (-1, 1): fin("conc", x + sg * (w + .07) / speed(x, DW + 1), [(DW - .02, yl - .1), (db + 2.4, yl - .1), (db + 2.4, ch), (db + .02, top + 1.0), (db - .4, top + 1.0), (DW - .02, midy + 1.0)], .15)
                strip("tread", ts, DW, yl, db + 2.4, yl, up=1); strip("dark", ts, db, ch, db + 2.4, ch, up=-1); strip("dark", ts, db + 2.4, yl, db + 2.4, ch, sgn=-1); curb("conc", ts, db - .12, db + .02, ch, top + 1.0)
            for u, v in cut(t0, t1, hol + hog): D_ = [x for x in doors if u + .5 < x < v - .5 and not low_]; pwall("conc", u, v, DW, yl, wall[1], doors=D_, w=1.2, h=min(2.2, wall[1] - yl - .15) if wall[1] - yl < 2.3 else 2.2, deep=2.2)
            for u, v in cut(t0, t1, hol + hog): strip("conc", even(u, v, DW, 2.9), DW, wall[1], DW + .2, wall[1], up=1); strip("conc", even(u, v, DW, 2.9), DW + .2, midy - .2, DW + .2, wall[1], sgn=1)
            for (h0, h1) in hol:      # over the race: a lintel and the dark way in
                ts = np.array([h0, h1]); strip("conc", ts, DW, 2.6, DW, wall[1], sgn=-1); strip("conc", ts, DW, wall[1], DW + .2, wall[1], up=1); strip("dark", ts, DW, 2.6, DW + 5, 2.6, up=-1); strip("dark", ts, DW + 5, -.1, DW + 5, 2.6, sgn=-1); strip("tread", ts, -.3, .02, DW + 5, .02, up=1)
                for k in (0, 1): put("conc", quad(P(ts[k], DW, 0), P(ts[k], DW + 5, 0), P(ts[k], DW + 5, 2.6), P(ts[k], DW, 2.6)))
    m0 = DW + .3 if wall else 1.55 + low * dep
    if mid: tier(t0, t1, mid, m0, dep, midy, .3, aisles=ais, races=() if wall else races, gaps=[(x, w + .15, ng) for x, w in gates] if wall else ())
    ce = m0 + mid * dep; yc = midy + (mid - 1) * .3 if mid else midy
    strip("tread", A_, ce, yc, 27.0, yc, up=1)                                      # concourse
    for b in bays:                                                                 # columns and raking beams under the upper deck
        e = .55 / speed(b, 18); bb = min(max(b, t0 + e), t1 - e); dl = min(front + .7 + max(up, 9) * dep, 28.0); yt = lambda d: upy + (d - front - .75) / dep * rise - .6
        fin("conc", bb, [(front + .15, band[0] - .05), (front + 3.5, yt(front + 3.5) - 1.1), (dl, yt(dl) - 1.1), (dl, yt(dl)), (front + 1.3, yt(front + 1.3)), (front + .15, band[0] + .1)], .45); cd = max(18.6, front + 4.2)
        for q in (cd, 26.6): bar("conc", P(bb, q, yc), P(bb, q, yt(min(q, dl)) - .9 if q < dl + .1 else upy + (vom[0] - 1) * rise - .3), .55)
    # the deck: front wall, soffit, rows
    curb("conc", A_, front - .16, front + .06, band[0], band[1]); sf = lambda d: upy + (d - front - .75) / dep * rise - .62; strip("under", A_, front, band[0] + .02, front + 1.3, sf(front + 1.3), up=-1); strip("under", A_, front + 1.3, sf(front + 1.3), front + .75 + up * dep, sf(front + .75 + up * dep), up=-1)
    rail(even(t0, t1, front, 3.0), front - .05, band[1], h=.55, posts=3.0, mid=False)
    if up:
        va, aa = [], []
        for b in bays: va.append((b - 1.95 / speed(b, front + 4), vom[0], vom[1], (1,), 1.0))      # a doorway and one flight of stairs at every column line
        if upv: va, aa = upv
        aa = [x for x in aa if t0 + .5 < x < t1 - .5]; va = [v for v in va if t0 + (v[4] + .4) / speed(v[0], 16) < v[0] < t1 - (v[4] + .4) / speed(v[0], 16)]
        tier(t0, t1, up, front + .75, dep, upy, rise, aisles=aa, voms=va); strip("tread", A_, front, upy, front + .75, upy, up=1)
        lv = upy + (vom[0] - 1) * rise; strip("tread", A_, front + .75 + (vom[1] + 1) * dep + 2.95, lv, 27.0, lv, up=1); strip("under", A_, front + .75 + (vom[1] + 1) * dep + 2.95, lv - .3, 27.0, lv - .3, up=-1)
        ue = front + .75 + up * dep; uy = upy + (up - 1) * rise
        for k in (0, -1):     # the deck's end: closed down to its soffit
            pts = [(front - .1, band[0]), (front + 1.3, sf(front + 1.3)), (ue, sf(ue)), (ue, uy + 1.0), (front + .75, upy + 1.0), (front - .1, band[1])]
            tt = ends[k] + (1 if k == 0 else -1) * .1 / speed(ends[k], 18); fin("conc", tt, pts, .2)
        return ue, uy
    return front, band[1]

GND = -3.4        # outside walls run down past the street (the land round the ground lies between -3.0 and +0.5)
def bays_of(t0, t1, d, step): return list(even(t0, t1, d, step))
def ext(t0, t1, d, y0, y1, mat="pale", **k): pwall(mat, t0, t1, d, y0, y1, sgn=1, step=3.2, **k)

# ---- the masts' bays: every mast where the aerial has it
MASTS = [(30, -100), (41, -97), (52, -93), (63, -88.5), (74, -83.5), (85, -78), (95, -72), (104.7, -64.8), (112.3, -56.6), (119.3, -47.1), (124.3, -36.6), (127.8, -25.6), (130.3, -14), (130.8, -2), (130.3, 9.5), (127.3, 20.5), (123.3, 31.5), (117.8, 42), (110.8, 51.5), (102.8, 60), (94.3, 66.5)]
MT = np.array([t if t > 180 else t + 360 for t in td(MASTS)[0]]); q = np.diff(MT); q = MT[2:-1] * 0 + .5 * MT[2:-1] + .25 * (MT[1:-2] + MT[3:]); MT[2:-1] = q
BAY = [MT[0] - 11.0, MT[0] - 5.5] + list(MT); T_N1 = BAY[9]; q = (T_E1 - MT[-1]) / 3; BAY += [MT[-1] + q, MT[-1] + 2 * q]
yrN = lambda t: np.interp(t, [T_NW1, T_NW1 + 25, 330, 360, 420], [19.4, 19.4, 19.3, 19.3, 19.2]); yoN = lambda t: yrN(t) + .4      # the roof's front and outer edges, off three photos solved together: nearly level
RACE_NE, RACE_SE, RACE_NW, RACE_NW2 = td([(85.5, -40.5)])[0][0], td([(91, 32.5)])[0][0] + 360, td([(-89.5, -40)])[0][0], td([(-62, -59.5)])[0][0]

# ---- N: the 1995 stand: lower rows, wall with its doors, covered rows, deck, open boxes, a band of glass under the roof
bn = [T_NW1] + [b for b in BAY if T_NW1 + 1.5 < b < T_N1] + [T_N1]; dn = [(a + b) / 2 for a, b in zip(bn[:-1], bn[1:])]
vn = [(b - .3 / speed(b, 17), 2, 5, (), .62) for b in bn[1:]]; an_ = [a + (b - a) * .62 for a, b in zip(bn[:-1], bn[1:])]
ue, uy = stand(T_NW1, T_N1, bn, low=13, wall=(4.0, 6.6), mid=4, midy=5.7, up=6, vom=(2, 5), doors=dn[1::2], upv=(vn, an_))
for a, b, c in zip(bn[:-1], an_, bn[1:]):       # the open boxes: a white wall in front, low white counters along the rows
    for u, v in ((a + 1.0 / speed(a, 17), b - .75 / speed(a, 17)), (b + .75 / speed(a, 17), c - 1.1 / speed(a, 17))):
        q = even(u, v, 16, 2.9)
        for i, h in ((2, 1.0), (3, .5), (4, .5)): d = 14.15 + i * .8; y = 8.95 + i * .38; curb("white", q, d + .02, d + .1, y - .38, y - .38 + h)
        for e in (u, v): fin("white", e, [(15.75, 9.3), (18.1, 10.4), (18.1, 11.0), (15.75, 10.35)], .07)
ts = even(T_NW1, T_N1, 24, 2.9); g0 = lambda t: np.maximum(yrN(t) - 3.5, 14.5); g1 = lambda t: yrN(t) - 1.2
strip("tread", ts, ue, uy, 24.0, uy, up=1); pwall("wallin", T_NW1, T_N1, 24.0, uy, 15.4, doors=[x for a, b in zip(bn[:-1], bn[1:]) for x in (a + (b - a) * .27, a + (b - a) * .73)], w=1.6, h=2.1, sgn=-1, deep=1.6)
slab("conc", ts, 20.7, 28.5, lambda t: g0(t), lambda t: g0(t), .72, under="under"); strip("conc", ts, 21.0, g1, 21.0, lambda t: yrN(t) - .4, sgn=-1); strip("under", ts, 21.0, g1, 26.0, g1, up=-1)
strip("glass", ts[:-2], 21.0, g0, 21.0, g1, sgn=-1); strip("dark", ts, 25.5, g0, 25.5, g1, sgn=-1); pwall("conc", ts[-3], T_N1, 21.0, 0, 0.01)
strip("conc", ts[-3:], 20.98, g0, 20.98, g1, sgn=-1)
for t in even(T_NW1, ts[-3], 21, 1.9): bar("frame", P(t, 20.95, float(g0(t))), P(t, 20.95, float(g1(t))), .07)
for hh in (0.03, .97): 
    y = lambda t: g0(t) + (g1(t) - g0(t)) * hh; q = P(ts[:-2], 20.95, y(ts[:-2])); [bar("frame", a, b, .07) for a, b in zip(q[:-1], q[1:])]
for a, b in zip(bn[:-1], bn[1:]):
    for x in (a + .02, (a + b) / 2): fin("conc", x + .25 / speed(x, 21), [(20.6, uy - .2), (24.0, uy - .2), (24.0, float(g0(x)) - .3), (20.6, float(g0(x)) - .3)], .4)

# ---- NW: the two-tier stands of 1980 and 1981, the galleries at their east end
T_G = td([(-38, -83)])[0][0]; bw = bays_of(T_W1, T_NW1, 12, 13.5); kg = int(np.argmin([abs(b - T_G) for b in bw])); T_G = bw[kg]
yrW = lambda t: np.interp(t, [T_W1, 225, T_NW1], [19.4, 19.4, 19.4]); dw = [(a + b) / 2 for a, b in zip(bw[:-1], bw[1:])]
stand(T_W1, T_G, bw[:kg + 1], low=13, wall=(3.6, 5.9), mid=4, midy=5.0, up=15, vom=(3, 7), doors=[x for x in dw[:kg] if min(abs(x - RACE_NW), abs(x - RACE_NW2)) > 3][::2], races=[(RACE_NW, 1.3), (RACE_NW2, 1.3)])
ue2, uy2 = stand(T_G, T_NW1, bw[kg:], low=13, wall=(4.0, 5.9), mid=4, midy=5.0, up=8, vom=(2, 6), doors=dw[kg::2])
tn = even(T_W1, T_G, 26, 2.9); ue1 = 13.4 + .75 + 15 * .8; uy1 = 8.95 + 14 * .38; strip("tread", tn, ue1, uy1, 28.6, uy1, up=1); pwall("wallin", T_W1, T_G, 28.6, uy1, 19.3, doors=bw[1:kg], w=1.2, h=2.1, deep=1.2)
tg = even(T_G, T_NW1, 24, 2.9); strip("tread", tg, ue2, uy2, 23.5, uy2, up=1)
for (ya, yb, d) in ((14.2, 16.1, 21.4), (17.2, 18.25, 22.6)):       # two glazed galleries, one set back over the other
    strip("glass", tg, d, ya, d, yb, sgn=-1); strip("dark", tg, d + 3.5, ya, d + 3.5, yb, sgn=-1)
    if ya > 16: [curb("conc", np.array([t - .65 / speed(t, d), t + .65 / speed(t, d)]), d - .06, d + .02, ya, yb) for t in even(T_G, T_NW1, d, 4.6)[1:-1]]
    slab("conc", tg, d - .5, 28.5, ya, ya, .8, under="under"); strip("conc", tg, d, yb, d, yb + (.3 if ya < 16 else .85), sgn=-1); strip("under", tg, d, yb, d + 3.5, yb, up=-1)
    for t in even(T_G, T_NW1, d, 2.3): bar("frame", P(t, d - .05, ya), P(t, d - .05, yb), .09)
strip("wallin", tg, 23.5, uy2, 23.5, 13.45, sgn=-1)
for t in bw[kg:]: e = np.clip(t, T_G + .2, T_NW1 - .2); fin("conc", e, [(20.6, uy2 - .2), (23.5, uy2 - .2), (23.5, 13.45), (20.6, 13.45)], .4)

# ---- W: the Three Tier Stand of 1969
b3 = bays_of(T_SW1, T_W1, 10, 13.0); stand(T_SW1, T_W1, b3, low=14, wall=None, mid=2, midy=4.03, front=7.9, up=17, rise=.33, vom=(3, 7), band=(8.1, 9.35))
a3 = even(T_SW1, T_W1, 20, 2.9); F3, Y3 = 15.3, 18.0; curb("conc", a3, F3 - .16, F3 + .06, 17.0, 18.55); rail(even(T_SW1, T_W1, F3, 3.0), F3 - .05, 18.55, h=.5, posts=3.0, mid=False)
v3 = [((a + b) / 2, 2, 5) for a, b in zip(b3[:-1], b3[1:])]; tier(T_SW1, T_W1, 12, F3 + .6, .8, Y3, .34, aisles=b3[1:-1], voms=v3); strip("tread", a3, F3, Y3, F3 + .6, Y3, up=1); u3 = F3 + .6 + 9.6; z3 = Y3 + 11 * .34
strip("under", a3, F3, 17.02, F3 + 1.4, 17.75, up=-1); strip("under", a3, F3 + 1.4, 17.75, u3, z3 - .6, up=-1); strip("tread", a3, u3, z3, 28.0, z3, up=1); strip("tread", a3, 22.0, 18.4, 28.0, 18.4, up=1)
strip("wallin", a3, 28.0, 14.2, 28.0, 23.55, sgn=-1); ue3 = 7.9 + .75 + 17 * .8; strip("tread", a3, ue3, 8.95 + 16 * .33, 28.0, 8.95 + 16 * .33, up=1)
for t in b3:
    e = np.clip(t, T_SW1 + .35, T_W1 - .35); fin("conc", e, [(F3 + .1, 16.9), (F3 + 3.5, 17.6), (u3, z3 - 1.6), (u3, z3 - .6), (F3 + 1.4, 17.8)], .45)
    for q in (22.4,): bar("conc", P(e, q, 14.2), P(e, q, 19.6), .5)
for tt, s in ((T_SW1, 1), (T_W1, -1)):    # its square ends stand clear of its neighbours
    fin("pale", tt + s * .12 / speed(tt, 20), [(F3 - .1, 17.0), (u3, z3 - .7), (30.0, z3 - .7), (30.0, 24.8), (16.6, 25.9), (F3 - .1, 18.55)][:0] or [(22.4, 14.2), (30.3, 14.2), (30.3, 23.4), (22.4, 24.0)], .3)
    fin("conc", tt + s * .12 / speed(tt, 20), [(F3 - .1, 17.0), (F3 + 1.4, 17.7), (u3, z3 - .7), (u3, z3 + 1.0), (F3 + .6, Y3 + 1.0), (F3 - .1, 18.55)], .24)

# ---- SW: two tiers, round windows along the back
b2 = [T_SW0, 128.3, 134.3, 140.5, 146.5, T_SW1]; l2 = bays_of(T_SW0, T_SW1, 8, 9.6); stand(T_SW0, T_SW1, b2, low=14, wall=None, mid=3, midy=4.03, front=12.7, up=17, vom=(3, 7))
a2 = even(T_SW0, T_SW1, 28, 2.9); u2 = 12.7 + .75 + 17 * .8; z2 = 8.95 + 16 * .38; WS = lambda t: BS(t) - .3; strip("tread", a2, u2, z2, WS, z2, up=1)

# ---- E: the City End of 1999-2000
be = [b for b in BAY if b >= T_N1 - .01] + [T_E1]; stand(T_N1, T_E1, be, low=13, wall=(4.0, 5.1), mid=5, midy=4.45, up=20, vom=(2, 7), doors=[(a + b) / 2 for a, b in zip(be[:-1], be[1:])][2::3], races=[(RACE_NE, 3.0), (RACE_SE, 1.25)], lowais=list(even(RACE_NE + 3.9 / speed(RACE_NE, 7), RACE_SE - 1.95 / speed(RACE_SE, 7), 7, 8.3)) + list(even(RACE_SE + 1.95 / speed(RACE_SE, 7), T_E1, 7, 8.3))[1:-1] + [RACE_NE - 3.75 / speed(RACE_NE, 7)])
def canopy(t, w, d0, d1, mat="cream"):      # the light roof over a race
    q = np.array([t - w / speed(t, 7), t + w / speed(t, 7)]); y = lambda d: R0 + (d - 1.55) / .8 * RL + 1.15; slab(mat, q, d0, d1, y(d0), y(d1), .12)
canopy(RACE_NE, 3.05, 3.2, 12.3); canopy(RACE_NW, 1.3, 6.5, 12.3, "conc"); canopy(RACE_NW2, 1.3, 6.5, 12.3, "conc")
ae = even(T_N1, T_E1, 30, 2.9); uE = 13.4 + .75 + 16; zE = 8.95 + 19 * .38; WE = lambda t: BE(t) - .3; strip("tread", ae, uE, zE, WE, zE, up=1)

# plain hoardings along the upper decks' fronts: the City End's yellow and red (air photo), the north side's as in the level photo
boards(T_N1 + .3, T_E1 - .3, 13.4 - .16, 8.3, 9.15, ["b_white", "b_white", "b_yellow", "b_white", "b_orange", "b_yellow", "b_white", "b_yellow", "b_red", "b_red", "b_yellow", "b_yellow"], step=9.0)
boards(T_NW1 + .3, T_N1 - .3, 13.4 - .16, 8.45, 9.2, ["b_navy", "b_sky", "b_red", "b_white", "b_orange", "b_white", "b_white", "b_black", "b_white"], step=8.0); boards(T_W1 + .3, T_NW1 - .3, 13.4 - .16, 8.45, 9.2, ["b_white", "b_navy", "b_white", "b_white", "b_black", "b_white"], step=9.0)
boards(T_SW0 + .3, T_SW1 - .3, 12.7 - .16, 8.45, 9.2, ["b_white", "b_yellow", "b_white", "b_sky"], step=9.0)

# ------------------------------------------------------------------------------------------------ roofs
r_N = even(T_NW1, T_E1, 24, 2.9); dd, yy = roof("roofblue", r_N, FE, BE, yrN(r_N), yoN(r_N), bays=[b for b in BAY if b < T_E1 - .5] + [(a + b) / 2 for a, b in zip(BAY[:-1], BAY[1:])], seam=("roofblue", .12, .07))
for b in BAY:
    if b < T_E1 - .3: truss(b, dd, yy, .03, .80 if b < T_N1 - .1 else .93, .25, 1.5)
ring([b for b in BAY if T_N1 - .1 <= b < T_E1 - .3], dd, yy, .42, 1.05)
r_W = even(T_W1, T_NW1, 24, 2.9); lw = bays_of(T_W1, T_NW1, 24, 7.6); dw_, yw_ = roof("roofgrey", r_W, FN, BN, yrW(r_W), yrW(r_W) + .5, bays=lw[1:-1], seam=("light", .28, .05))
for b in bw: truss(np.clip(b, T_W1 + .3, T_NW1 - .3), dw_, yw_, .03, .72, .25, 1.0, mat="steel")
r_3 = even(T_SW1, T_W1, 24, 2.9); d3_, y3_ = roof("roofdark", r_3, FW, BW, 24.8, 23.6, bays=bays_of(T_SW1, T_W1, 24, 6.7)[1:-1], seam=("roofdark", .14, .06))
for b in b3: truss(np.clip(b, T_SW1 + .4, T_W1 - .4), d3_, y3_, .03, .8, .3, 1.0, mat="steel")
r_2 = even(T_SW0, T_SW1, 24, 2.9); d2_, y2_ = roof("roofblue2", r_2, FS, BS, 18.9, 18.6, bays=b2[1:-1] + [(a + b) / 2 for a, b in zip(b2[:-1], b2[1:])], seam=("roofblue2", .12, .07))
for b in b2: truss(np.clip(b, T_SW0 + .3, T_SW1 - .3), d2_, y2_, .03, .9, .25, 1.4)
ring([np.clip(b, T_SW0 + .3, T_SW1 - .3) for b in b2], d2_, y2_, .42, 1.0)
for f, t0, t1, top in ((FN, 246.0, 263.5, lambda t: yrW(t)), (FE, 274.2, 278.8, yrN), (FE, 299.0, 303.0, yrN)):      # floodlight rails on the roof's front edge
    tt = even(t0, t1, 16, 1.0 if t1 - t0 < 6 else 1.6, n=None if t1 - t0 > 6 else 9); q = P(tt, f(tt) + .5, top(tt) + .05)
    for i, a in enumerate(q):
        bar("steel", a, a + UP * 1.7, .06); put("raillamp", box(a + UP * 1.75, (.22, 0, 0), (0, .16, 0), (0, 0, .22)))
        if i: bar("steel", q[i - 1] + UP * 1.6, a + UP * 1.6, .05); bar("steel", q[i - 1] + UP * .8, a + UP * .8, .05)

# ------------------------------------------------------------------------------------------------ backs and outsides
def openback(t0, t1, W, zt, yroof, bays, lv, yc, step=2.75, eye=1.7, bot={}):
    """The back of the City End and its twin in the south-west, off the street photos: a grey wall of round windows between two pale green bands, pale green sheet set back under it, at every mast
    a raking concrete bracket with the steel fin on its nose, columns below, two open concourses. bot: where a bay's sheet ends, if higher than the rest."""
    mid_ = [(a + b) / 2 for a, b in zip(bays[:-1], bays[1:])]; cen = [m + k * step / speed(m, 32) for m in mid_ for k in (-1, 0, 1)]; cen = [c for c in cen if t0 + .8 < c < t1 - .8]; O = lambda t: W(t) + .46; IN = lambda t: W(t) - .55; f1 = lambda f, t: float(np.ravel(f(np.array([t])))[0])
    ports("panel", t0, t1, W, zt - .1, yroof, cen, zt + eye); A_ = even(t0, t1, 31, 2.9)
    for y0, y1 in ((zt - .08, zt + .92), (zt + 2.85, yroof + .42)): curb("palegreen", A_, lambda t: W(t) + .26, O, y0, y1)
    strip("palegreen", A_, IN, zt - .08, lambda t: W(t) + .3, zt - .08, up=-1); cy = zt - 2.6
    for i, (a, b) in enumerate(zip(bays[:-1], bays[1:])): q = even(a, b, 31, 2.9); y = bot.get(i, cy); strip("palegreen", q, IN, y, IN, zt - .08, sgn=1); strip("conc", q, lambda t: IN(t) - .15, y, lambda t: IN(t) - .15, zt - .08, sgn=-1); strip("palegreen", q, lambda t: IN(t) - .15, y, IN, y, up=-1)
    strip("under", A_, 26.6, cy, lambda t: IN(t) - .15, zt - .7, up=-1)
    for y in (lv, yc): slab("conc", A_, 26.9, lambda t: W(t) - .75, y, y, .35, under="under"); rail(even(t0, t1, 30, 3.0), lambda t: W(t) - .85, y, posts=1.5)
    curb("panel", A_, lambda t: W(t) - .75, lambda t: W(t) - .6, lv - 1.5, lv + .08)       # the deep front of the upper concourse
    pwall("wallin", t0, t1, 27.2, lv, cy + .1, sgn=1, doors=mid_, w=1.4, h=2.2, deep=1.5); pwall("panel", t0, t1, 27.2, yc, lv - .35, sgn=1, doors=mid_, w=2.0, h=2.3, deep=2.0)
    ext(t0, t1, lambda t: W(t) - 1.0, GND, yc - .35, mat="conc", doors=mid_, w=2.4, h=5.6, deep=3.0)
    for b in bays:
        b = np.clip(b, t0 + .35, t1 - .35); w = f1(W, b); o = w + .46
        plate("conc", b, [(w + .28, zt + 2.6), (o + .1, zt + 2.6), (o + 1.35, zt - .7), (o + 1.35, zt - 1.65), (w - .6, zt - 2.95), (w - 1.5, zt - 2.95), (27.3, lv + 1.6), (27.3, lv + 2.7), (w - .6, zt - .1), (w + .28, zt - .1)], .52)
        bar("conc", P(b, w - 1.05, GND), P(b, w - 1.05, zt - 2.9), .7); mast(b, o, zt - .75, yroof)
LVU = 8.95 + 2 * .38
openback(T_N1, T_E1, WE, zE, 19.45, be, LVU, 5.65); openback(T_SW0, T_SW1, WS, z2, 18.35, b2, LVU, 4.95, eye=1.6, bot={4: z2 - 1.1, 3: z2 - 1.5})
for b in MT:
    if b < T_N1 - .1: mast(b, float(BE(np.array([b]))[0]) - .6, 14.4, float(yoN(b)) - .1)
# N back: the City End's round windows run on to the last mast, a white rolled eave and a pale green band beyond it; a blank wall to the street
tM = MT[0]; XN = lambda t: BE(t) - .3; XP = lambda t: BE(t) - 1.4; an = even(T_NW1, tM, 31, 2.9); am = even(tM, T_N1, 31, 2.9); al = even(T_NW1, T_N1, 31, 2.9); bm = [b for b in bn if b >= tM - .01]; mn = [(a + b) / 2 for a, b in zip(bn[:-1], bn[1:])]; mm_ = [(a + b) / 2 for a, b in zip(bm[:-1], bm[1:])]
ports("panel", tM, T_N1, XP, 15.2, lambda t: yoN(t) - .2, [m + k * 2.6 / speed(m, 32) for m in mm_ for k in (-1, 0, 1)], 17.87); curb("palegreen", am, XP, lambda t: XP(t) + .7, 14.6, 15.35); strip("tread", am, 26.6, 15.3, XP, 15.3, up=1); strip("under", am, 26.6, 14.6, XP, 14.6, up=-1)
pwall("panel", tM, T_N1, lambda t: XP(t) + .1, LVU + 1.6, 14.6, sgn=1, doors=mm_, w=1.9, h=2.5, sill=1.5, deep=.6)
# from the last mast to the north-west galleries' end (the air photo of 2000): a white rolled eave, a dark line, a pale green band with four small round holes, a glazed strip behind pale columns,
# an open ledge, a plain wall to the street with a glazed arcade along the footpath, one deep recess and a tall door
TNB = 252.2; WO = lambda t: (lambda k: BN(t) * (1 - k) + BE(t) * k)(np.clip((np.asarray(t, float) - 262) / 9, 0, 1)); XN = lambda t: WO(np.asarray(t, float)) - .3; an = even(TNB, tM, 31, 2.9); al = even(T_NW1, T_N1, 31, 2.9); yE = lambda t: np.where(np.asarray(t) < T_NW1, 19.85, yoN(t))
strip("white", an, 28.6, lambda t: yE(t) - .1, lambda t: XN(t) + .55, lambda t: yE(t) - .45, up=1); strip("white", an, lambda t: XN(t) + .55, lambda t: yE(t) - .45, lambda t: XN(t) + .85, lambda t: yE(t) - .95, up=1); strip("white", an, lambda t: XN(t) + .85, 18.0, lambda t: XN(t) + .85, lambda t: yE(t) - .95, sgn=1); strip("under", an, XN, 18.0, lambda t: XN(t) + .85, 18.0, up=-1)
strip("dark", an, lambda t: XN(t) + .05, 17.6, lambda t: XN(t) + .05, 18.0, sgn=1); strip("palegreen", an, lambda t: XN(t) + .05, 17.6, lambda t: XN(t) + .4, 17.6, up=1); ports("palegreen", TNB, tM, lambda t: XN(t) + .4 - .25, 14.6, 17.6, [266.9, 268.4, 269.8, 271.3], 15.6, r=.36); strip("under", an, 27.0, 14.6, lambda t: XN(t) + .4, 14.6, up=-1)
strip("glass", an, lambda t: XN(t) - 1.0, 12.9, lambda t: XN(t) - 1.0, 14.6, sgn=1); strip("panel", an, lambda t: XN(t) - 1.0, LVU, lambda t: XN(t) - 1.0, 12.9, sgn=1); strip("panel", even(T_NW1, T_N1, 31, 2.9), 27.3, LVU, 27.3, 16.4, sgn=1)
for a, b in ((268.6, 271.2), (263.8, 267.2)): strip("glass", np.linspace(a, b, 5), lambda t: XN(t) - .96, LVU + .9, lambda t: XN(t) - .96, 14.6, sgn=1)
for t in even(TNB, tM, 32, 1.45): w = float(XN(t)) - .95; bar("frame", P(t, w, 12.9), P(t, w, 14.6), .08)
slab("conc", np.r_[an[:-1], even(tM, T_N1, 31, 2.9)], 26.9, lambda t: XN(t) - .45, LVU, LVU, .35, under="under"); TA = 263.8; bA = [TA, 267.1, 270.1, 273.4, 276.7, 280.1, tM]; bA += list(even(tM, T_N1, 32, 5.9))[1:]
ext(TA, T_N1, lambda t: XN(t) - .2, GND, 5.4, mat="pale", doors=[(a + b) / 2 for a, b in zip(bA[:-1], bA[1:])], w=2.45, h=8.1, deep=1.5, sill=3.75, inside="glass"); ext(TA, T_N1, lambda t: XN(t) - .2, 5.4, LVU + 1.0, mat="pale", doors=[269.9], w=2.0, h=3.1, deep=2.2, sill=1.3); ext(TNB, TA, lambda t: XN(t) - .2, GND, LVU + 1.0, mat="pale", doors=[259.3], w=.5, h=6.7, deep=1.2, sill=3.15)
aa_ = np.r_[an[:-1], even(tM, T_N1, 31, 2.9)]; strip("pale", aa_, lambda t: XN(t) - .3, 5.0, lambda t: XN(t) - .3, 5.44, sgn=1); strip("conc", aa_, lambda t: XN(t) - .4, LVU + 1.0, lambda t: XN(t) - .2, LVU + 1.0, up=1); strip("conc", aa_, lambda t: XN(t) - .4, LVU, lambda t: XN(t) - .4, LVU + 1.0, sgn=-1)
for t in (253.4, 256.6, 260.0, 263.8, 267.1, 268.5, 271.3, 273.4, 276.7, 280.1): w = float(XN(t)); bar("pale", P(t, w - .1, LVU + .9), P(t, w - .1, 14.65), .5)
for t in bA[:-1]: t = max(t, TA + .2); w = float(XN(t)); bar("pale", P(t, w - .08, GND), P(t, w - .08, 5.5), .55)
w = float(XN(TNB)); fin("palegreen", TNB, [(26.9, GND), (w - .1, GND), (w + .45, 14.6), (w + .85, 18.0), (w + .85, 18.9), (w + .55, 19.4), (26.9, 19.5)], .35)
# NW back: a deep white fascia over open raking frames, a blank wall to the street
XW = lambda t: BN(t) - .1; aw_ = even(T_W1, TNB, 31, 2.9); hb = bays_of(T_W1, TNB, 31, 6.6); curb("white", aw_, XW, lambda t: XW(t) + .25, 16.1, 19.55); strip("under", aw_, 28.6, 16.1, XW, 16.1, up=-1); slab("conc", aw_, 26.9, XW, LVU, LVU, .35, under="under"); rail(aw_, lambda t: XW(t) - .1, LVU, posts=1.5)
strip("panel", aw_, 28.7, LVU, 28.7, 16.1, sgn=1); slab("conc", aw_, 26.9, XW, 5.1, 5.1, .35, under="under"); pwall("panel", T_W1, TNB, 27.4, 5.1, LVU - .35, sgn=1, doors=[b for b in bw[1:-1] if b < TNB - 2], w=1.6, h=2.3, deep=1.5); strip("under", aw_, 28.6, 16.1, 28.7, 16.1, up=-1)
ext(T_W1, TNB, lambda t: XW(t) + .1, GND, 6.3, mat="pale", doors=[b for b in bw[2:-1:2] if b < 245] + [249.2], w=2.2, h=5.6, deep=3.0)
for i, t in enumerate(hb):
    t = np.clip(t, T_W1 + .3, TNB - .3); w = float(XW(np.array([t]))[0]); bar("pale", P(t, w - .25, GND), P(t, w - .25, 16.2), .6); fin("conc", t, [(28.8, LVU), (w - .4, 16.1), (w - 1.3, 16.1), (28.8, LVU + 1.0)], .4)
# W back, off the same two street photos: a solid pale green parapet under a raised coping, pale green piers standing out of it and up over the roof, single and in pairs by turns (their places off the
# aerial), under the parapet an open deck in shade with a solid front, below it bands of grey wall and dark recessed glass
X3 = lambda t: BW(t) - .5; ew = even(T_SW1, T_W1, 31, 2.9); f1 = lambda f, t: float(np.ravel(f(np.array([t])))[0])
PIER = [152.95, (157.36, 158.24), 162.09, (165.93, 166.92), 170.6, (174.4, 175.35), 178.83, (182.51, 183.28), 187.2]; hr = [np.mean(q) for q in PIER]
curb("palegreen", ew, X3, lambda t: X3(t) + .3, 20.0, 23.5); curb("palegreen", ew, lambda t: X3(t) + .3, lambda t: X3(t) + .64, 23.25, 23.85)
strip("under", ew, 28.1, 20.9, X3, 20.0, up=-1); pwall("wallin", T_SW1, T_W1, 28.1, 13.95, 20.9, sgn=1, doors=[(a + b) / 2 for a, b in zip(hr[:-1], hr[1:])], w=1.8, h=2.3, deep=1.4); strip("palegreen", ew, X3, 20.0, X3, 23.5, sgn=-1); slab("conc", ew, 28.1, X3, 13.95, 13.95, .3, under="under"); strip("panel", ew, 28.1, 20.9, 28.1, 23.5, sgn=1)
for y0, y1 in ((13.9, 15.4), (11.2, 12.35), (5.6, 9.7)): curb("panel", ew, X3, lambda t: X3(t) + .25, y0, y1)
for y0, y1 in ((12.35, 13.9), (9.7, 11.2), (3.4, 5.6)):
    G3 = lambda t: X3(t) - .3; strip("glass", ew, G3, y0, G3, y1, sgn=1); strip("tread", ew, G3, y0, X3, y0, up=1); strip("under", ew, G3, y1, X3, y1, up=-1)
    for t in even(T_SW1, T_W1, 31, 1.45): bar("frame", P(t, f1(X3, t) - .26, y0), P(t, f1(X3, t) - .26, y1), .07)
ext(T_SW1, T_W1, X3, GND, 3.4, mat="panel", doors=[(a + b) / 2 for a, b in zip(hr[:-1], hr[1:])][::2], w=1.8, h=5.4, deep=2.5)
for q in PIER:
    for t in (q if isinstance(q, tuple) else (q,)):
        w = f1(X3, t); fin("palegreen", t, [(w - .2, GND), (w + .9, GND), (w + .9, 23.9), (w + .72, 25.95), (w + .2, 25.95), (w - .2, 23.6)], .46); bar("palegreen", P(t, w + .3, 25.5), P(t, w - 2.2, 23.95), .14)
        fin("conc", t, [(28.1, 18.9), (w, 19.5), (w, 20.3), (28.1, 20.9)], .4)
    if isinstance(q, tuple): curb("palegreen", np.array(q), lambda t: X3(t) + .02, lambda t: X3(t) + .7, GND, 24.75)
for t in (T_SW1 + .1, T_W1 - .1): w = f1(X3, t); fin("panel", t, [(28.0, GND), (w + .2, GND), (w + .2, 23.5), (28.0, 23.5)], .25)
q = np.linspace(153.5, 156.9, 6); G4, G5 = lambda t: X3(t) + .28, lambda t: X3(t) + .5       # the raised frame on the parapet's south bay, a row of small louvres in it
for y in (21.35, 22.85): curb("palegreen", q, G4, G5, y, y + .28)
for t in (153.45, 156.95): curb("palegreen", np.array([t - .07, t + .07]), G4, G5, 21.35, 23.13)
for t in np.linspace(154.05, 156.35, 6): t_ = np.array([t - .11, t + .11]); curb("panel", t_, G4, lambda t: X3(t) + .34, 22.05, 22.55); [curb("under", t_, G4, lambda t: X3(t) + .38, y, y + .06) for y in (22.12, 22.26, 22.4)]
# SW back: the bay next to the west block closed behind a free-standing pale green sheet, the next one open as a balcony, the third closed with grey wall (the street photos)
g = .75 / speed(149., 30); q = even(b2[4] + g, b2[5] - g, 30, 2.9); curb("palegreen", q, lambda t: WS(t) - .5, lambda t: WS(t) - .35, LVU - .05, z2 - 2.6); curb("panel", q, lambda t: WS(t) - .5, lambda t: WS(t) - .35, LVU - 2.8, LVU - .05); strip("panel", even(b2[4], b2[5], 30, 2.9), lambda t: WS(t) - 1.5, LVU, lambda t: WS(t) - 1.5, z2 - 1.0, sgn=1)
g = .4 / speed(137., 30); curb("panel", even(b2[2] + g, b2[3] - g, 30, 2.9), lambda t: WS(t) - .58, lambda t: WS(t) - .5, LVU, z2 - 2.6)
g = .5 / speed(143., 30); pwall("palegreen", b2[3] + g, b2[4] - g, lambda t: WS(t) - .8, 4.9, LVU - 1.5, sgn=1, doors=[(b2[3] + b2[4]) / 2 - .4], w=4.6, h=1.05, sill=1.75, deep=.3, inside="glass")

# ------------------------------------------------------------------------------------------------ straight work: S stand, podium, annexes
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

# ---- S: the low stand: curved open rows running into a straight wall, a covered row of seats, a gallery, a flat roof with the scoreboard on it
Z0, Z1, SX0, SX1 = 71.5, 80.2, -46.5, 47.0; t0S, t1S = T_E1 - 360, T_SW0; XC0, XC1 = -50.8, 47.6; aS = bays_of(t0S, t1S, 4, 14.2)
RS0, RSL, NS = .2, .17, 21       # this bank is flatter than the ring's: the rows of seats in the foreground of the level photo, measured with its own camera (.17 a row), run on until they meet the straight wall (the air photo's stepped edge)
tier(t0S, t1S, NS, 1.55, .8, RS0, RSL, aisles=aS[1:-1], voms=[((a + b) / 2, 5, 8, (), 1.0) for a, b in zip(aS[1:-2], aS[2:-1])], clip=lambda t, d: P(t, d)[..., 2] < Z0 + .55, sclip=lambda t, d: P(t, d)[..., 2] < Z0 - .9, base=-.1)
for t, s_, up_ in ((t0S, -1, [(12.7, 4.45), (16.7, 5.65), (26.9, 5.65)]), (t1S, 1, [(12.75, 4.03), (15.15, 4.63), (26.9, 4.63)])):      # a wall where the flatter bank meets the ring's steeper rows, its top a guard along the higher side
    fin("conc", t - s_ * .12 / speed(t, 7), [(1.6, -.1), (26.9, -.1)] + [(d, y + .95) for d, y in up_[::-1]] + [(12.6, R0 + 12 * RL + .95), (1.6, R0 + .75)], .2)
tt = np.linspace(t0S, t1S, 160); zd = np.array([np.interp(Z0 + .1, P(np.full(200, t), np.linspace(0, 40, 200))[:, 2], np.linspace(0, 40, 200)) for t in tt]); de = 1.55 + NS * .8; k = zd > de; yl = RS0 + (NS - 1) * RSL; print('S bank: wall', zd.min().round(1), zd.max().round(1), 'rows end', de)
if k.any():
    g = np.flatnonzero(~k)
    for a, b in ((0, g[0]), (g[-1] + 1, len(tt))):
        if b - a > 1: strip("tread", tt[a:b], de, yl, zd[a:b], yl, up=1)
fl("conc", -63.5, 62.5, Z0, 2.0, Z0, 4.5, (0, 0, -1)); fl("conc", -63.5, 62.5, Z0, 4.5, Z0 + .25, 4.5, UP); fl("conc", -63.5, 62.5, Z0 + .25, 3.6, Z0 + .25, 4.5, (0, 0, 1))
def srows(n, z0, y0, rise, x0, x1, ais, dep=.8):
    for i in range(n):
        z, y = z0 + i * dep, y0 + i * rise; fl("tread", x0, x1, z, y, z + dep, y, UP); fl("riser", x0, x1, z, y - (rise if i else .3), z, y, (0, 0, -1)); X = [x0] + [v for a in ais for v in (a - .62, a + .62)] + [x1]
        for a in ais:
            if i: bx("tread", a - .6, a + .6, y - rise, y - rise / 2, z - .4, z)
        for a, b in zip(X[::2], X[1::2]):
            m = int((b - a - .1) / .5)
            for x in (a + b) / 2 + (np.arange(m) - (m - 1) / 2) * .5: SEATS.append([1, 0, 0, x, 0, 1, 0, y, 0, 0, 1 * -1, z + dep - .02] if False else [-1, 0, 0, x, 0, 1, 0, y, 0, 0, -1, z + dep - .02])
ax = [-32.0, -16.0, 0.0, 16.0, 32.0]; srows(4, Z0 + .3, 3.85, .28, SX0, SX1, ax); fl("tread", SX0, SX1, Z0 + 3.5, 4.69, Z1, 4.69, UP)
zg = Z0 + .6; bx("conc", SX0, SX1, 7.2, 7.75, zg - .1, zg + .1); fl("under", SX0, SX1, zg, 7.22, Z1, 7.22, DN); fl("tread", SX0, SX1, zg, 7.45, zg + .7, 7.45, UP); srows(6, zg + .7, 7.65, .33, SX0, SX1, ax); fl("tread", SX0, SX1, zg + 5.5, 9.3, Z1, 9.3, UP); fl("wallin", SX0, SX1, Z1 - .2, 4.69, Z1 - .2, 11.6, (0, 0, -1))
for x in np.linspace(SX0 + .25, SX1 - .25, 9): bx("conc", x - .2, x + .2, 4.69, 7.3, Z0 + 4.2, Z0 + 4.7); bx("conc", x - .2, x + .2, 8.9, 11.6, zg + 5.8, zg + 6.3)
for x in (SX0, SX1): bx("conc", x - .12, x + .12, 7.2, 10.1, zg - .1, Z1)
for x in np.linspace(SX0, SX1, 25)[1:-1]:      # low walls between the gallery's boxes, rising with the rows (the photo from the west end)
    if min(abs(x - a) for a in ax) > .8: V = np.array([(zg + .1, 7.4), (zg + 5.4, 9.2), (zg + 5.4, 10.1), (zg + .9, 8.55), (zg + .1, 7.8)]); q = [np.array([(x + s, V[i][1], V[i][0]) for i in (0, a, a + 1)]) for a in (1, 2, 3) for s in (-.06, .06)]; put("conc", face(np.array(q[::2]), V3(-1, 0, 0))); put("conc", face(np.array(q[1::2]), V3(1, 0, 0))); put("conc", face(np.concatenate([quad((x - .06, V[a][1], V[a][0]), (x + .06, V[a][1], V[a][0]), (x + .06, V[a + 1][1], V[a + 1][0]), (x - .06, V[a + 1][1], V[a + 1][0])) for a in (2, 3)]), UP))
bar("steel", V3(SX0, 8.25, zg - .05), V3(SX1, 8.25, zg - .05), .05); [bar("steel", V3(x, 7.75, zg - .05), V3(x, 8.25, zg - .05), .05) for x in np.arange(SX0, SX1, 3.0)]
RX = [(-46.7, 71.6), (47.0, 71.8), (51.0, 80.5), (-49.2, 80.5)]; ry = lambda x, z: 12.15 - (z - 71.7) * .02; zf = lambda x: 71.4 + .2 * (x + 46.7) / 93.7
poly("roofS", RX, ry); poly("soffit", RX, lambda x, z: ry(x, z) - .35, up=-1); a, b = np.array(RX[0]), np.array(RX[1])
for p, q, y0, y1, D in ((RX[0], RX[1], 10.65, 12.2, (0, -1)), (RX[1], RX[2], 11.4, 12.2, (1, 0)), (RX[2], RX[3], 11.3, 12.03, (0, 1)), (RX[3], RX[0], 11.4, 12.2, (-1, 0))): band("lipS", p, q, y0, y1, D, .2)
seq = [("b_navy", 4), ("b_blue", 5), ("b_orange", 14), ("b_blue", 5), ("b_white", 13), ("b_yellow", 11), ("b_sky", 11), ("b_white", 11), ("b_green", 11), ("b_red", 3), ("b_white", 2), ("b_red", 4)]; x = SX1 - .3        # the fascia's boards, east to west as in the air photo
for c, w in seq: band(c, (x, zf(x)), (x - w + .15, zf(x - w + .15)), 10.85, 12.0, (0, -1), .07); x -= w * .985
x = 22.5
for c, w in (("b_black", 4), ("b_white", 5.5), ("b_navy", 8), ("b_sky", 20.5), ("b_white", 9), ("b_green", 6)): band(c, (x, Z0), (x - w + .15, Z0), 3.5, 4.4, (0, -1), .08); x -= w
fl("pale", XC0, XC1, Z1, GND, Z1, 7.2, (0, 0, 1)); fl("pale", XC0, XC1, Z1, 7.2, Z1, 11.7, (0, 0, 1)); fl("pale", XC0, SX0, Z1 - .2, 4.69, Z1 - .2, 11.7, (0, 0, -1)); fl("pale", SX1, XC1, Z1 - .2, 4.69, Z1 - .2, 11.7, (0, 0, -1)); fl("pale", XC0, SX0, Z1 - .2, 11.7, Z1, 11.7, UP)
for x in np.arange(-45, 46, 7.5): bx("palegreen", x - .25, x + .25, GND, 7.2, Z1, Z1 + .35)
# the scoreboard on the roof (the photo from the west end, solved): a pale case on legs, the dark board, a teal panel at its west end, a navy sign with white letters' ground above
bx("palegreen", -12.0, 9.5, 13.1, 19.95, 76.2, 77.8); bx("board", 4.0, 9.35, 13.25, 19.8, 76.05, 76.2); bx("board", -6.3, 3.8, 13.25, 19.8, 76.05, 76.2); bx("green", -11.9, -6.5, 13.25, 19.8, 76.05, 76.2); bx("b_navy", -6.6, 3.1, 20.0, 21.0, 76.0, 77.2); bx("white", -6.1, 2.6, 20.25, 20.75, 75.95, 76.0)
for x in (-11, -4.3, 2, 8.5): [bx("steel", x - .15, x + .15, 11.9, 13.15, z - .15, z + .15) for z in (76.5, 77.5)]
def tower(cx, cz, w, top, sign, cap):       # the two stair towers with their signs, in the gaps at the stand's ends
    t, d = td([(cx, cz)]); n = ell(t[0])[1]; N = V3(n[0], 0, n[1]); S = V3(-n[1], 0, n[0]); c = V3(cx, 0, cz); put("pale", box(c + UP * (top + GND) / 2, S * w / 2, UP * (top - GND) / 2, N * 2.2)); put(sign, box(c + UP * (top + 5.3) / 2 - N * 2.27, S * (w / 2 - .1), UP * (top - 5.5) / 2, N * .08)); put(cap, box(c + UP * (top + .5), S * w / 2, UP * .5, N * 2.3)); put("b_white", box(c + UP * (top - .55) - N * 2.36, S * (w / 2 - .5), UP * .28, N * .02))
tower(53.8, 73.4, 4.4, 12.7, "b_orange", "b_orange"); tower(-51.6, 71.0, 4.2, 12.7, "b_blue", "b_navy")

# ---- the two corners where the low stand meets the taller ones (aerial; the sunlit corner in the match photos from the west and north ends): the floor behind the rows runs on to the
# taller stand's end wall, a stair house with a white flat roof stands behind it on the street line, a bridge with a white parapet ties the low stand's gallery to its landing over the sign tower's back
def slabp(mat, g, y0, y1, side=None):
    """A level slab cut from a shapely polygon (holes and all)."""
    for g_ in getattr(g, "geoms", [g]):
        V = np.array([[(x, y1, z) for x, z in list(q.exterior.coords)[:3]] for q in shapely.constrained_delaunay_triangles(g_).geoms]); put(mat, face(V, UP)); put("under", face(V - UP * (y1 - y0), DN))
        for r in (g_.exterior, *g_.interiors):
            q = np.array(r.coords)
            for a, b in zip(q[:-1], q[1:]):
                m = (a + b) / 2; e = b - a; o = np.array([e[1], -e[0]]) / max(np.linalg.norm(e), 1e-9); o = o if not g_.contains(Point(*(m + o * 1e-3))) else -o; put(side or mat, face(quad((a[0], y0, a[1]), (b[0], y0, b[1]), (b[0], y1, b[1]), (a[0], y1, a[1])), V3(o[0], 0, o[1])))
def flight(o, u, n, w, y0, y1, run):
    """A stair of real steps from o along u, w wide towards n, with a concrete soffit and a rail on its open side."""
    m = int(round((y1 - y0) / .17)); r, g = (y1 - y0) / m, run / m; U, N = V3(u[0], 0, u[1]), V3(n[0], 0, n[1]); O = V3(o[0], y0, o[1])
    for i in range(m): a = O + U * g * i + UP * r * i; put("riser", face(quad(a, a + N * w, a + N * w + UP * r, a + UP * r), -U)); b = a + UP * r; put("tread", face(quad(b, b + N * w, b + N * w + U * g, b + U * g), UP))
    a, b = O - UP * .22 + U * .3, O + U * run + UP * (y1 - y0 - .2); put("under", face(quad(a, a + N * w, b + N * w, b), DN))
    for q in (0, w): put("conc", face(np.array([(O + N * q, a + N * q, b + N * q), (O + N * q, b + N * q, O + N * q + U * run + UP * (y1 - y0))]), N * (1 if q else -1)))
    for h in (.95, .5): bar("steel", O + N * .06 + UP * (h + r), O + N * .06 + U * run + UP * (y1 - y0 + h), .05)
def both(a, b, y0, y1, mat, holes, D, th=.24):
    """A wall seen from both sides, its doorways open right through."""
    a, b, D = (np.array(v, float) for v in (a, b, D)); u = (b - a) / np.linalg.norm(b - a); L = np.linalg.norm(b - a); g = Polygon([(0, y0), (L, y0), (L, y1), (0, y1)])
    for s0, s1, ya, yb in holes: g = g.difference(shapely.box(s0, ya, s1, yb))
    flat(g, lambda s, y: V3(a[0] + u[0] * s - D[0] * th / 2, y, a[1] + u[1] * s - D[1] * th / 2), (D[0], 0, D[1]), th, mat)
def corner(sx, F0, L, D_, tS, XS, dS, gl):
    """sx: which way the corner runs from the low stand (-1 west, 1 east); F0 the stair house's near front corner, L long, D_ deep; tS the taller stand's end line, dS where the closing wall meets it, gl the street's level there."""
    F0 = np.array(F0); u = np.array([sx * .978, -.208]); n = np.array([sx * .208, .978]); at = lambda s, d: F0 + u * s + n * d; T = 12.7; sd = np.sign((t0S + t1S) / 2 - tS); e_ = lambda d: P(tS + sd * .1 / speed(tS, d), d, 0.)[[0, 2]]; E = P(tS - sd * .4 / speed(tS, dS), dS, 0.)[[0, 2]]
    fr = [(XS, Z1 - .1), (XC0 if sx < 0 else XC1, Z1 - .1), at(0, 0), at(L, 0), E]; dd = np.linspace(0, dS, 40); dd = [d for d in dd if e_(d)[1] > Z0 + .25]; edge = [e_(d) for d in dd[::-1]]
    floor = Polygon([(XS, Z0 + .25), *fr, *edge]).buffer(0); slabp("tread", floor.intersection(shapely.box(-90, Z0 + .25, 90, Z0 + 3.5)), 4.1, 4.4); slabp("tread", floor.intersection(shapely.box(-90, Z0 + 3.5, 90, 95)), 4.1, 4.69, side="riser")
    # the stair house: doors to the street, to the floor behind the rows and to the bridge, three flights inside
    lo, hi = L - 1.45, .25; s0, s1 = (L - 2.2 - .15, L - .9 - .15), (.45, 1.75)
    both(at(0, 0), at(L, 0), GND - .3, T, "pale", [(*s0, 4.69, 6.95), (*s1, 9.3, 11.5)], -n); both(at(0, D_), at(L, D_), GND - .3, T, "pale", [(L - 2.5, L - .8, gl, gl + 2.3)], n)
    for s, q in ((0, -u), (L, u)): both(at(s, 0), at(s, D_), GND - .3, T, "pale", [], q)
    roof_ = Polygon([at(-.15, -.15), at(L + .15, -.15), at(L + .15, D_ + .15), at(-.15, D_ + .15)]); slabp("white", roof_, T, T + .22)
    w = (D_ - .48) / 2; run = L - 3.0; A_, B_ = .24, .24 + w; y2 = (gl + 4.69) / 2
    slabp("tread", Polygon([at(.24, .24), at(L - .24, .24), at(L - .24, D_ - .24), at(.24, D_ - .24)]), gl - .1, gl + .02)
    flight(at(L - 1.5, B_ + w), -u, -n, w - .05, gl + .02, y2, run); slabp("tread", Polygon([at(.24, .24), at(1.5, .24), at(1.5, D_ - .24), at(.24, D_ - .24)]), y2 - .2, y2)
    flight(at(1.5, A_), u, n, w - .05, y2, 4.69, run); slabp("tread", Polygon([at(L - 1.5, .24), at(L - .24, .24), at(L - .24, D_ - .24), at(L - 1.5, D_ - .24)]), 4.49, 4.69)
    flight(at(L - 1.5, B_ + w), -u, -n, w - .05, 4.69, 9.3, run); slabp("tread", Polygon([at(.24, .24), at(1.5, .24), at(1.5, D_ - .24), at(.24, D_ - .24)]), 9.1, 9.3)
    for s in (.3, (L - 2.8) / 2, L - 2.9, L - .3): c = at(s, D_ + .14); bar("palegreen", V3(c[0], GND, c[1]), V3(c[0], T, c[1]), .3)
    # the wall between the house and the taller stand's end, a street gate in it where it is long enough; the return to the low stand's back wall
    a = at(L, .12); G_ = np.linalg.norm(E - a)
    if G_ > .3:
        q = (E - a) / G_; m_ = np.array([-q[1], q[0]]); m_ = m_ if m_[1] > 0 else -m_; gate_ = [(G_ / 2 - 1.5, G_ / 2 + 1.5, gl, gl + 2.8)] if G_ > 4 else []; both(a, E, GND - .3, T, "pale", gate_, m_)
        for g0, g1, ya, yb in gate_:
            for v in np.linspace(g0, g1, 13): c = a + q * v - m_ * .12; bar("steel", V3(c[0], ya, c[1]), V3(c[0], yb, c[1]), .05)
            for y in (ya + .15, (ya + yb) / 2, yb - .05): c, c1 = a + q * g0 - m_ * .12, a + q * g1 - m_ * .12; bar("steel", V3(c[0], y, c[1]), V3(c1[0], y, c1[1]), .06)
        slabp("white", Polygon([a - m_ * .3, E - m_ * .3, E + m_ * .1, a + m_ * .1]), T, T + .15)
    both((XC0 if sx < 0 else XC1, Z1 - .1), at(0, .12), GND - .3, 11.7, "pale", [], (-sx, 0))
    # the bridge: from the low stand's gallery over the floor to the taller stand's end wall, a white parapet along its front, two columns, the light tower's foot standing through it
    zb = 74.35; pole = Point(54.0 if sx > 0 else -51.5, 77.0).buffer(1.2, 6); k_ = Polygon([(XS, zb), (XS, Z1 - .1), (XC0 if sx < 0 else XC1, Z1 - .1), at(0, 0), at(L, 0), E, *[e_(d) for d in np.linspace(dS, 0, 60)[1:] if e_(d)[1] > zb]]).buffer(0).difference(pole); slabp("conc", k_, 9.05, 9.3); x1 = e_(float(np.interp(zb, [e_(d)[1] for d in np.linspace(5, dS, 60)], np.linspace(5, dS, 60))))[0]
    xa, xb = sorted((XS, x1)); bx("white", xa, xb, 9.0, 10.35, zb - .16, zb); bx("conc", xa, xb, 8.6, 9.05, zb + .1, zb + .45)
    for x in (XS + sx * 2.4, x1 - sx * 1.6): bx("conc", x - .2, x + .2, 4.4, 8.7, zb + .08, zb + .48)
    bar("steel", V3(xa, 10.45, zb - .08), V3(xb, 10.45, zb - .08), .05)
corner(-1, (-50.8, 80.5), 7.5, 2.75, T_SW0, SX0, 30.3, -1.15); corner(1, (47.6, 80.8), 10.2, 2.75, t0S, SX1, 30.4, -.12)

# ---- the brick podium on the street corner: arcade below, cream bands, a white flat roof with its plant
def bricks(a, b, D, holes, top=8.6, bands=((7.2, 7.4), (5.9, 6.1), (4.2, 4.5))):
    p = facade(a, b, GND, top, "brick", holes, D)
    for y0, y1 in ((top - .3, top + .05), *bands): band("cream", a, b, y0, y1, D)
pp = [(28.0, -99.9), (79.2, -96.4), (77.0, -88.4), (104.2, -88.4), (95.5, -73.4)]; ip = P(np.linspace(td([pp[-1]])[0][0], td([pp[0]])[0][0], 30), 0.); tt = np.linspace(td([pp[-1]])[0][0], td([pp[0]])[0][0], 30); inn = P(tt, BE(tt) + .1)
poly("white", [tuple(v) for v in pp] + [(v[0], v[2]) for v in inn[::-1]], 8.1)
n = 9; w = 51.32 / n; bricks(pp[0], pp[1], (0, -1), [(i * w + .5, (i + 1) * w - .5, GND + .1, 4.0, 3.2, "brick2" if i > 3 else "glass", "cream") for i in range(n)] + [(17.6, 20.2, 4.6, 6.9, .25, "glass", "cream"), (22.6, 25.2, 4.6, 6.9, .25, "glass", "cream"), (28.3, 31.0, 4.6, 6.9, .25, "glass", "cream")])
bricks(pp[1], pp[2], (1, 0), []); bricks(pp[2], pp[3], (0, -1), [(s, s + 3.0, y, y + 1.7, .25, "glass", "cream") for s in (2.2, 9.6, 17.4, 23.0) for y in (4.55, 1.6)]); bricks(pp[3], pp[4], (1, .4), [(3.0, 6.0, 4.55, 6.25, .25, "glass", "cream"), (9.0, 12.0, 4.55, 6.25, .25, "glass", "cream")])
for (x, z) in ((62, -94), (65, -92.5), (69, -93), (86, -86), (90, -84.5), (94, -82.5), (90, -80)): bx("palegreen", x - .9, x + .9, 8.1, 9.2, z - .6, z + .6)
for (x, z, w, d) in ((66.0, -83.6, 11.0, 3.6), (77.6, -79.0, 10.4, 3.6)):       # the two lift cores standing against the roof
    t = td([(x, z)])[0][0]; n_ = ell(t)[1]; N = V3(n_[0], 0, n_[1]); S = V3(-n_[1], 0, n_[0]); q = P(t, float(BE(np.array([t]))[0]) - .6, 0); put("panel2", box(q + UP * 12.6, S * w / 2, UP * 5.0, N * d / 2)); put("palegreen", box(q + UP * 17.3, S * (w / 2 + .05), UP * .9, N * (d / 2 + .05))); put("green", box(q + UP * 12.9 + S * (w / 2 + .3), S * .3, UP * 5.2, N * 1.4))

# ---- the south-west stand's brick block (street photos from the corner of Roberts Road; its flat roof and plant in the aerials)
sb = lambda x: float(P(t := td([(x, 70.0)])[0][0], float(WS(np.array([t]))[0]) - .9)[2])
for x0, x1, z, top, bs in ((-88.0, -78.0, 79.5, 5.6, ((1.4, 1.65), (4.2, 4.45))), (-78.0, -64.5, 80.0, 9.0, ((1.4, 1.65), (4.2, 4.45), (6.9, 7.1)))):
    w_ = [(s_, s_ + 2.6, y, y + 1.7, .25, "glass", "cream") for s_ in np.arange(1.4, x1 - x0 - 3, 4.1) for y in (-1.0, 2.0, 5.0) if y + 2.2 < top]; q0, q1 = (x0, z), (x1, z)
    zi = [P(t_ := td([(x, 68.0)])[0][0], float(WS(np.array([t_]))[0]) - .9)[2] for x in (x0, x1)]; zi = [min(v, z - 3) for v in zi]
    bricks(q0, q1, (0, 1), w_, top, bs); bricks((x0, zi[0]), q0, (-1, 0), [(2.0, 4.4, 2.0, 3.6, .25, "glass", "cream")] if z - zi[0] > 6 else [], top, bs); bricks(q1, (x1, zi[1]), (1, 0), [], top, bs); poly("path", [q0, q1, (x1, zi[1]), (x0, zi[0])], top - .4)
    for x in np.arange(x0 + 2, x1 - 1, 3.4): bx("palegreen", x - .8, x + .8, top - .4, top + .7, z - 4.2, z - 2.9)

# ---- the members' gate of 1935 on Haydn Bunton Drive: a brick arcade with the ground's name on its cream middle, a tiled roof behind it, a sandstone lodge at each end. Places off the aerial of
# December 2014, heights and parts off the two street photos solved together with it
from matplotlib.textpath import TextPath
from matplotlib.font_manager import FontProperties
AL, AR, gy = np.array([-137.25, 50.29]), np.array([-128.65, 68.49]), -2.73; GL = float(np.linalg.norm(AR - AL)); gu = (AR - AL) / GL; gn = np.array([-gu[1], gu[0]]); W3 = lambda v: V3(v[0], 0, v[1])
class Face_:
    """A street front: s metres along from o, y up from the paving, k metres out of it."""
    def __init__(f, o, u, n): f.o, f.u, f.n = np.array(o), np.array(u), np.array(n)
    def at(f, k): return lambda s, y: V3(f.o[0] + f.u[0] * s + f.n[0] * k, gy + y, f.o[1] + f.u[1] * s + f.n[1] * k)
    def cut(f, mat, g, k0, k1): flat(g, f.at((k0 + k1) / 2), W3(f.n), k1 - k0, mat)
    def box(f, mat, s0, s1, y0, y1, k0, k1): c = f.at((k0 + k1) / 2)((s0 + s1) / 2, (y0 + y1) / 2); put(mat, box(c, W3(f.u) * (s1 - s0) / 2, UP * (y1 - y0) / 2, W3(f.n) * (k1 - k0) / 2))
def arch(s0, s1, y0, y1): r = (s1 - s0) / 2; return Polygon([(s0, y0), (s1, y0)] + [((s0 + s1) / 2 + r * np.cos(a), y1 - r + r * np.sin(a)) for a in np.linspace(0, np.pi, 9)])
F_ = Face_(AL, gu, gn); w = GL / 7.46; PB = np.cumsum([0, .73 * w, w, w, w, w, w, w, .73 * w]); PB[-1] = GL; mid7 = PB[4]          # piers: a narrow way at each end, six wide ones between
for i, s in enumerate(PB):
    top = {0: 5.2, 1: 5.45, 2: 5.45, 3: 5.5, 4: 0, 5: 5.5, 6: 5.45, 7: 5.45, 8: 5.2}[i]; F_.box("brick", max(s - .24, 0), min(s + .24, GL), -.4, top or 3.15, -.5, .1)
    if top: F_.box("cream", max(s - .28, 0), min(s + .28, GL), top, top + .08, -.54, .14)
    if i in (1, 3, 5, 7): c = F_.at(-.2)(s, top); bar("dark", c, c + UP * .75, .07); put("b_white", tube(c + UP * .75, c + UP * .98, .17, .1, n=8)); put("dark", tube(c + UP * .98, c + UP * 1.04, .13, .02, n=8))
for a, b in zip(PB[:-1], PB[1:]):      # the walls over the ways: brick with a hollowed cream coping, a pale lintel under them
    F_.box("panel2", a + .24, b - .24, 3.15, 3.6, -.32, .02)
    if not PB[3] - .1 < a < PB[5] - .1: s_ = np.linspace(a + .24, b - .24, 15); q = (s_ - s_[0]) / (s_[-1] - s_[0]); h = 5.38 - .26 * np.clip(np.minimum(q, 1 - q) / .22, 0, 1) ** 2 * (3 - 2 * np.clip(np.minimum(q, 1 - q) / .22, 0, 1)); F_.cut("brick", Polygon([(s_[0], 3.6), (s_[-1], 3.6), *zip(s_[::-1], h[::-1])]), -.36, 0); F_.cut("cream", Polygon([*zip(s_, h), *zip(s_[::-1], h[::-1] + .09)]), -.4, .05)
s0, s1 = PB[3] + .24, PB[5] - .24; g = Polygon([(s0, 3.6), (s1, 3.6), (s1, 5.38), (mid7 + 1.78, 5.38), (mid7 + 1.7, 5.75), (mid7 - 1.7, 5.75), (mid7 - 1.78, 5.38), (s0, 5.38)]); holes = [shapely.box(mid7 - 1.42, 4.05, mid7 + 1.42, 5.3)] + [arch(mid7 + c - .11, mid7 + c + .11, 4.1, 5.02) for c in (-2.18, -1.76, 1.76, 2.18)]
F_.cut("cream", g, -.4, -.02); F_.cut("cream", g.difference(shapely.union_all(holes)), -.02, .05); F_.cut("cream", Polygon([(mid7 - 1.8, 5.75), (mid7 + 1.8, 5.75), (mid7 + 1.8, 5.84), (mid7 - 1.8, 5.84)]), -.44, .1)
for a, b in ((s0, mid7 - 1.74), (mid7 + 1.74, s1)): F_.box("cream", a, b, 5.38, 5.46, -.44, .1)
def letters(f, text, mid_, y, h, wide, k0, k1, mat="dark"):      # raised letters, cut from the font's own outlines
    p = TextPath((0, 0), text, size=100, prop=FontProperties(family="DejaVu Serif", weight="bold")); g = None
    for q in p.to_polygons(closed_only=True):
        if len(q) > 3: q = Polygon(q).buffer(0); g = q if g is None else g.symmetric_difference(q)
    x0, y0, x1, y1 = g.bounds; f.cut(mat, shapely.transform(g, lambda v: np.c_[(v[:, 0] - (x0 + x1) / 2) * wide / (x1 - x0) + mid_, (v[:, 1] - y0) * h / (y1 - y0) + y]).simplify(.004), k0, k1)
letters(F_, "SUBIACO", mid7, 4.72, .47, 2.5, -.02, .025); letters(F_, "OVAL", mid7, 4.14, .47, 1.42, -.02, .025)
for a, b in zip(PB[:-1], PB[1:]):      # iron gates between the piers
    m = int(round((b - a - .48) / .14)); [bar("dark", F_.at(-.2)(s, .06), F_.at(-.2)(s, 2.45), .03) for s in np.linspace(a + .3, b - .3, m)]
    for y in (.12, 1.25, 2.45): bar("dark", F_.at(-.2)(a + .24, y), F_.at(-.2)(b - .24, y), .05)
R0_, R1_ = F_.at(-.36), F_.at(-3.9); ry_ = lambda k: 4.95 + (k + .36) * .3        # the tiled roof falling away behind, on posts
put("tile", face(quad(R0_(0, 4.95), R0_(GL, 4.95), R1_(GL, 3.9), R1_(0, 3.9)), UP)); put("under", face(quad(R0_(0, 4.83), R0_(GL, 4.83), R1_(GL, 3.78), R1_(0, 3.78)), DN)); F_.box("cream", 0, GL, 3.62, 3.92, -3.98, -3.9)
for s in PB[1:-1]: F_.box("brick", s - .2, s + .2, -.4, 3.75, -3.85, -3.45)
def lodge(o, u, n, parts, D=4.6):
    """A sandstone lodge along u from o: a parapeted front part with three lancets and a flagpole, then a plain part with a pair of arched windows; a tiled hip roof behind the parapet."""
    f = Face_(o, u, n); s = 0; L = sum(p[1] for p in parts); glass = []
    for kind, l in parts:
        if kind == "front": g = Polygon([(s, -.4), (s + l, -.4), (s + l, 5.55), (s + l - .8, 5.55), (s + l - 1.0, 5.85), (s + 1.0, 5.85), (s + .8, 5.55), (s, 5.55)]); c = s + l * .48; H = [arch(c + k * .56 - .16, c + k * .56 + .16, 3.1, 4.2) for k in (-1, 0, 1)] + [shapely.box(c + k * .85 - .23, 1.25, c + k * .85 + .23, 1.8) for k in (-1, 1)]; sills = [(c - .82, c + .82, 2.98), (c - 1.2, c - .5, 1.15), (c + .5, c + 1.2, 1.15)]
        else: g = Polygon([(s, -.4), (s + l, -.4), (s + l, 5.5), (s, 5.5)]); c = s + l * .43 if l > 3 else s + l / 2; H = [arch(c + k * .57 - .38, c + k * .57 + .38, 1.35, 3.1) for k in (-1, 1)] if l > 3 else []; sills = [(c - 1.05, c + 1.05, 1.24)] if l > 3 else []
        k1 = .12 if kind == "front" else 0; f.cut("stone", g.difference(shapely.union_all(H)) if H else g, -.35, k1); f.box("stone", s, s + l, -.4, .6, k1 - .02, k1 + .07)
        for h in H: f.cut("glass", h.buffer(.02, join_style=2), -.2, -.17); f.cut("cream", h.buffer(.09, join_style=2).difference(h), k1 - .02, k1 + .035); x0, y0, x1, y1 = h.bounds; f.box("cream", x0, x1, (y0 + y1) / 2 - .025, (y0 + y1) / 2 + .025, -.17, -.12)
        for a, b, y in sills: f.box("cream", a, b, y, y + .11, k1 - .02, k1 + .13)
        if kind == "front": q = f.at(k1 + .12)(c, 4.45); bar("cream", q, q + UP * 5.0, .09); f.box("cream", c - .09, c + .09, 4.4, 4.65, k1, k1 + .16)
        s += l
    back = Face_(np.array(o) - np.array(n) * D + np.array(u) * L, -np.array(u), -np.array(n)); back.cut("stone", shapely.box(0, -.4, L, 5.2).difference(shapely.box(L / 2 - .5, 0, L / 2 + .5, 2.2)), -.3, 0); back.box("green", L / 2 - .5, L / 2 + .5, 0, 2.2, -.25, -.2)
    for o_, n_ in ((np.array(o), -np.array(u)), (np.array(o) + np.array(u) * L, np.array(u))): e = Face_(o_, -np.array(n), n_); e.cut("stone", shapely.box(0, -.4, D, 5.2), -.3, 0)
    q = lambda s_, k, y: f.at(k)(s_, y); e = [q(.1, -.3, 5.2), q(L - .1, -.3, 5.2), q(L + .3, -D - .35, 5.0), q(-.3, -D - .35, 5.0)]; r0, r1 = q(D / 2, -D / 2, 6.75), q(max(L - D / 2, D / 2 + .1), -D / 2, 6.75); put("tile", face(np.concatenate([quad(e[0], e[1], r1, r0), quad(e[2], e[3], r0, r1), [[e[1], e[2], r1]], [[e[3], e[0], r0]]]), UP)); put("under", face(quad(*e), DN)); bar("tile", r0, r1, .16)
    for a, b in ((e[0], r0), (e[3], r0), (e[1], r1), (e[2], r1)): bar("tile", a, b, .14)
an = np.radians(9.0); rot = lambda v, a: np.array([v[0] * np.cos(a) - v[1] * np.sin(a), v[0] * np.sin(a) + v[1] * np.cos(a)]); uS = min((rot(gu, an), rot(gu, -an)), key=lambda v: v @ gn); nS = np.array([-uS[1], uS[0]]); uN = min((rot(-gu, an), rot(-gu, -an)), key=lambda v: v @ gn); nN = np.array([uN[1], -uN[0]])
lodge(AR, uS, nS, [("front", 4.1), ("plain", 5.6)]); lodge(AL, uN, nN, [("front", 4.1), ("plain", 1.2)])
f = Face_(AL + uN * 5.3 - nN * .5, uN, nN)       # the iron fence on brick piers that runs on north
for i in range(5):
    s = i * 2.6; f.box("brick", s, s + .4, -.4, 2.1, -.4, 0); f.box("cream", s - .05, s + .45, 2.1, 2.2, -.45, .05)
    if i < 4: f.box("brick", s + .4, s + 2.6, -.4, .45, -.3, -.1); [bar("dark", f.at(-.2)(v, .45), f.at(-.2)(v, 1.85), .03) for v in np.arange(s + .55, s + 2.55, .16)]; bar("dark", f.at(-.2)(s + .4, 1.7), f.at(-.2)(s + 2.6, 1.7), .05)

# ---- the City End's terraces and blocks
def terrace(ta, tb):
    """Lounge with long windows, a balcony under it, a white canopy over the doors."""
    ts = even(ta, tb, 34, 2.9); X = lambda t: BE(t) + 1.6; m = bays_of(ta, tb, 34, 6.0); c = [(a + b) / 2 for a, b in zip(m[:-1], m[1:])]
    slab("roofblue", ts, lambda t: BE(t) - .8, lambda t: X(t) + .5, 12.6, 12.2, .3); pwall("panel", ta, tb, X, 9.2, 12.3, sgn=1, doors=c, w=2.3, h=2.2, sill=.9, deep=.4, inside="glass"); curb("palegreen", ts, lambda t: X(t) + 1.8, lambda t: X(t) + 2.0, 8.0, 9.6); slab("conc", ts, lambda t: BE(t) - 1.0, lambda t: X(t) + 1.8, 8.6, 8.6, .3, under="under")
    pwall("panel", ta, tb, lambda t: X(t) + .2, 5.0, 8.3, sgn=1, doors=c, w=2.4, h=2.5, sill=.4, deep=.4, inside="glass"); slab("white", ts, lambda t: X(t) + .1, lambda t: X(t) + 5.6, 5.0, 4.3, .22, under="under"); pwall("panel", ta, tb, lambda t: X(t) + .2, GND, 5.0, sgn=1, doors=c, w=1.6, h=6.0, sill=0, deep=1.0, inside="glass")
    for t in m: bar("steel", P(t, float(X(np.array([t]))[0]) + 5.1, GND), P(t, float(X(np.array([t]))[0]) + 5.1, 4.2), .3)
    for k in (0, -1): t = ts[k]; x = float(X(np.array([t]))[0]); put("panel", quad(P(t, x - 2.4, GND), P(t, x + .2, GND), P(t, x + .2, 12.2), P(t, x - 2.4, 12.5)))
terrace(td([(99.0, -75.5)])[0][0], td([(120.6, -49.0)])[0][0]); terrace(td([(131, -10.5)])[0][0] - 360, td([(131, 7)])[0][0]); terrace(td([(118.0, 43.5)])[0][0], td([(97.0, 65.5)])[0][0])
def block(p, top0, top1, glass, small):
    """An outer block: p four corners (inner a, outer a, outer b, inner b); the street side in big dark glazed bays."""
    p = [np.array(q, float) for q in p]; mid_ = sum(p) / 4; L = np.linalg.norm(p[2] - p[1])
    for i, (a, b) in enumerate(((0, 1), (1, 2), (2, 3))):
        D = (p[a] + p[b]) / 2 - mid_; l = np.linalg.norm(p[b] - p[a]); h = [(l * (k + .5) / glass - l / glass * .4, l * (k + .5) / glass + l / glass * .4, GND + .6, top0 - 2.4, .5, "glass", "panel") for k in range(glass)] if i == 1 else [(l * .55, l * .55 + 1.4, y, y + 1.2, .3, "glass", "panel") for y in (0.4, 4.2, 7.4)]
        facade(p[a], p[b], GND, top0, "panel", h, D)
        if i == 1:
            for k in range(glass):
                for f in (-.13, .13): q = p[a] + (p[b] - p[a]) * ((k + .5) / glass + f / glass * 2); bx("frame", q[0] - .1, q[0] + .1, GND + .6, top0 - 2.4, q[1] - .1, q[1] + .1)
    f = lambda x, z: top0 + (top1 - top0) * np.clip(1 - np.dot(np.array([x, z]) - p[0], (p[1] - p[0]) / np.linalg.norm(p[1] - p[0])) / np.linalg.norm(p[1] - p[0]), 0, 1); e = [q + (q - mid_) / np.linalg.norm(q - mid_) * .7 for q in p]
    poly("roofblue", [tuple(q) for q in e], lambda x, z: f(x, z) + .3); poly("under", [tuple(q) for q in e], lambda x, z: f(x, z) + .02, up=-1)
    for a, b in ((0, 1), (1, 2), (2, 3), (3, 0)): q, r = e[a], e[b]; put("lip", face(quad((q[0], f(*q), q[1]), (r[0], f(*r), r[1]), (r[0], f(*r) + .32, r[1]), (q[0], f(*q) + .32, q[1])), V3(*(((q + r) / 2 - mid_)[[0]]), 0, ((q + r) / 2 - mid_)[1]))); 
    for a, b in ((0, 1), (3, 2)): put("panel", face(np.array([[(p[a][0], top0, p[a][1]), (p[b][0], top0, p[b][1]), (p[a][0], f(*p[a]) + .1, p[a][1])]], float), V3(*(((p[a] + p[b]) / 2 - mid_)[[0]]), 0, ((p[a] + p[b]) / 2 - mid_)[1])))
block([(120.3, -48.2), (127.4, -47.0), (137.4, -18.8), (129.6, -16.4)], 10.4, 12.2, 2, 3); block([(130.8, 12.4), (137.0, 15.0), (127.2, 40.7), (119.8, 38.2)], 10.4, 12.2, 2, 3)

# ------------------------------------------------------------------------------------------------ fence, boards, light towers
ff = even(0, 360, 0, 2.6); strip("tread", ff, -.35, .02, 1.6, .02, up=1); curb("conc", ff, -.1, .1, 0, .22); FB = ["b_white", "b_red", "b_yellow", "b_white", "b_sky", "b_white", "b_orange", "b_white", "b_green", "b_white", "b_navy", "b_white"]; s = 0; i = 0
while i < len(ff) - 1:
    j = min(i + 3, len(ff) - 1); q = ff[i:j + 1]; curb(FB[(i // 3) % len(FB)], q, -.05, .03, .22, 1.0); i = j
for a, b in zip(ff[:-1], ff[1:]): bar("steel", P(a, .06, 0), P(a, .06, 1.18), .06); bar("steel", P(a, .06, 1.17), P(b, .06, 1.17), .06)
for x, z in ((-52.0, -97.5), (59.5, -93.0), (54.0, 77.0), (-51.5, 77.0)):
    t, d = td([(x, z)]); n = np.array([x - C[0], z - C[1]]); n = n / np.linalg.norm(n); N = V3(-n[0], 0, -n[1]); S = V3(-N[2], 0, N[0]); b = V3(x, 0, z); put("white", tube(b + UP * GND, b + UP * 26, 1.05, .82, n=16)); put("white", tube(b + UP * 26, b + UP * 55.5, .82, .55, n=16))
    lean = N * .30 + UP; lean /= np.linalg.norm(lean); o = b + UP * 54.6 + N * .75; H = 10.6; F = np.cross(S, lean); F = F if F @ N > 0 else -F; pt = lambda u, v, k=0.: o + lean * v * H + S * (u * (2.65 + 2.15 * v)) - F * k
    for v in np.linspace(0, 1, 5): bar("white", pt(-1, v), pt(1, v), .16); bar("white", pt(-.8, v, .9), pt(.8, v, .9), .12)
    for u in (-1, -.5, 0, .5, 1): bar("white", pt(u, 0), pt(u, 1), .13); [bar("white", pt(u, v), pt(u * .8, v, .9), .08) for v in (0, .5, 1)]
    for u in (-.8, 0, .8): bar("white", pt(u, 0, .9), pt(u, 1, .9), .11)
    for u in (-1, 0): bar("white", pt(u, 0), pt(u + 1, .5), .08); bar("white", pt(u + 1, .5), pt(u, 1), .08)
    for v in (.12, .37, .62, .87):
        for u in np.linspace(-.96, .96, 11):
            c = pt(u, v) + F * .28; a = F * .85 - UP * .5; a /= np.linalg.norm(a); e = np.cross(S, a); put("lampcase", box(c - a * .12, S * .3, e * .3, a * .14)); q = c + a * .03; put("lamps", face(quad(q - S * .27 - e * .27, q + S * .27 - e * .27, q + S * .27 + e * .27, q - S * .27 + e * .27), a))

# ------------------------------------------------------------------------------------------------ the ground round the stands: brick paving to the kerbs in the
# north and east (the air photo), a grey path and the street behind the south stand, laid on the backdrop's own land
from scipy.spatial import Delaunay
from scipy.interpolate import LinearNDInterpolator
from scipy.spatial import cKDTree
def calm(v, zone, off):
    """Single wrong heights of the old land (heaps up to nearly three metres in the streets) come down, or up, to the plane through their neighbours."""
    v = v.copy()
    for _ in range(3):
        tr_ = cKDTree(v[:, [0, 2]]); md = v[:, 1].copy()
        for i in np.flatnonzero(shapely.contains_xy(zone, v[:, 0], v[:, 2])):
            j = np.array([k_ for k_ in tr_.query_ball_point(v[i, [0, 2]], 17) if k_ != i])
            if len(j) < 4: continue
            A3 = np.c_[v[j][:, [0, 2]] - v[i, [0, 2]], np.ones(len(j))]; w3 = np.ones(len(j))
            for _k in range(8): c3 = np.linalg.lstsq(A3 * w3[:, None], v[j, 1] * w3, rcond=None)[0]; w3 = 1 / np.sqrt(np.maximum(np.abs(A3 @ c3 - v[j, 1]), .05))
            if abs(c3[2] - v[i, 1]) > off: md[i] = c3[2]
        print("land heights put right:", int((md != v[:, 1]).sum()), "most", round(float(np.abs(md - v[:, 1]).max()), 2)); v[:, 1] = md
    return v
import shapely
near = np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), "site_2000.npz"))["land"].astype(float); o_ = np.lexsort((-near[:, 1], near[:, 2].round(1), near[:, 0].round(1))); near = near[o_]; near = near[np.r_[True, (np.diff(near[:, [0, 2]].round(1), axis=0) != 0).any(1)]]; near = calm(near, shapely.union_all([Polygon([(-150, 68), (100, 68), (100, 112), (-150, 112)]), Polygon([(-150, -20), (-108, -20), (-108, 112), (-150, 112)])]), .5); LAND = LinearNDInterpolator(near[:, [0, 2]], near[:, 1])
def pave(mat, poly_, up, step=1.9, skirt=.6, lev=None):
    """Ground laid over poly_: up over the map's land, or at the level lev(x, z)."""
    for g_ in getattr(poly_, "geoms", [poly_]):
        if g_.geom_type != "Polygon" or g_.area < .05: continue
        e = shapely.segmentize(g_, 1.6); q = [np.array(e.exterior.coords)[:-1]] + [np.array(r.coords)[:-1] for r in e.interiors]; x0, z0, x1, z1 = e.bounds; g = np.stack(np.meshgrid(np.arange(x0, x1, step), np.arange(z0, z1, step)), -1).reshape(-1, 2)
        inn = e.buffer(-.7); g = g[shapely.contains_xy(inn, g[:, 0], g[:, 1])]; A_ = np.concatenate(q + [g]); Y = (lambda p: LAND(p) + up) if lev is None else (lambda p: lev(p[:, 0], p[:, 1]) + up); y = Y(A_); D = Delaunay(A_).simplices; m = A_[D].mean(1); D = D[shapely.contains_xy(e, m[:, 0], m[:, 1])]
        put(mat, face(np.stack([A_[D][..., 0], y[D], A_[D][..., 1]], -1), UP)); o = shapely.is_ccw(e.exterior)
        if skirt:
            for b, cc in zip(q, [o] + [not shapely.is_ccw(r) for r in e.interiors]):
                yb = Y(b)
                for i in range(len(b)): k = (i + 1) % len(b); d = b[k] - b[i]; put(mat, face(quad((b[i][0], yb[i] - skirt, b[i][1]), (b[k][0], yb[k] - skirt, b[k][1]), (b[k][0], yb[k], b[k][1]), (b[i][0], yb[i], b[i][1])), V3(d[1], 0, -d[0]) * (1 if cc else -1)))
bowl = Polygon(ell(np.linspace(0, 360, 200)[:-1])[0]).buffer(23.5); lot = Polygon([(-66, -104.5), (147, -103.2), (147, 60), (134, 84.6), (-123, 84.6), (-123, 60), (-131, 25), (-133, -10), (-129, -40), (-118, -66), (-98, -88)]).difference(bowl)
half = Polygon([(-30, -120), (160, -120), (160, 74), (66, 74), (60, 60), (0, 0)])

# ---- the City End's forecourt (the air photo of 2000, its plan from the straight-down air photos): a level red terrace held by a brick wall over the car park road,
# an open undercroft under its north end, the truck ramp down under the stand, the road with its two rows of parked cars, the park's fence
pt2 = lambda *a: np.array(a, float)
RW, RE, FW_, FE_ = pt2(115.5, -74.5), pt2(123.5, -67.0), pt2(140.8, -96.6), pt2(149.0, -88.8)          # the ramp: back corners, street corners
rs = (FW_ - RW) / np.linalg.norm(FW_ - RW); eW = lambda s: RW + rs * s; eE = lambda s: RE + rs * s; RL_ = float(np.linalg.norm(FW_ - RW)); SR = float((pt2(134.2, -76.3) - RE) @ rs)
ramp = Polygon([RW, FW_, FE_, RE]); sunk = Polygon([(142.3, -73.4), (148.9, -73.4), (148.9, -49.0), (142.3, -49.0)]); steps_ = Polygon([eE(SR), (142.3, -74.8), (142.3, -78.2), eE(SR + 4.4)])
TE = Polygon([RE, eE(SR), (142.3, -74.8), (142.3, -33.0), (145.1, -33.0), (145.1, 27.6), (141.2, 27.6), (141.2, 60.0), (104.0, 74.0), (95, 40), (100, -40), (112.0, -70.8), RW]).difference(bowl).difference(ramp)
LB = lambda x, z: LAND(np.stack([np.atleast_1d(np.asarray(x, float)), np.atleast_1d(np.asarray(z, float))], -1)).reshape(np.shape(x)) + .16
def TL(x, z):       # the terrace's level: flat, falling to the old ground at its south end and beside the ramp's back
    x, z = np.asarray(x, float), np.asarray(z, float); w = np.clip((z - 14) / 40, 0, 1); w = w * w * (3 - 2 * w); v = np.clip((-58 - z) / 12, 0, 1) * np.clip((122 - x) / 6, 0, 1); w = np.maximum(w, v); return (1 - w) * .95 + w * LB(x, z)
road_ = Polygon([(149.1, -101.5), (149.1, -49.0), (142.3, -49.0), (142.3, -33.0), (145.1, -33.0), (145.1, 27.6), (141.2, 27.6), (141.2, 62.0), (160.6, 62.0), (161.0, -40.0), (159.0, -60.0), (158.0, -101.5)]); red = lot.intersection(half).difference(shapely.union_all([TE, ramp, sunk, steps_, road_]).buffer(.01))
pave("paving", red, .16); pave("paving", TE.difference(steps_), 0, lev=TL, skirt=.01); pave("path", lot.difference(half), .16); pave("path", bowl.intersection(Polygon([(-60, 78), (70, 78), (70, 86), (-60, 86)])), .155); pave("road", road_, .08)
CUT = shapely.union_all([red, TE, ramp, sunk, steps_, road_]).buffer(-.25)
def swall(a, b, y0, ya, yb, D, th=.36, mat="brick", cope=True, inner=None):
    """A straight brick wall whose top runs from ya to yb: both faces (the inner one down to inner), a cream coping."""
    a, b = np.array(a, float), np.array(b, float); D = np.array(D, float); D /= np.linalg.norm(D); O = V3(D[0], 0, D[1]); p = lambda q, y, o=0.: V3(q[0] - D[0] * o, y, q[1] - D[1] * o); f0, f1 = y0 if np.ndim(y0) else (y0, y0); i0 = (ya - 1.3, yb - 1.3) if inner is None else inner
    put(mat, face(quad(p(a, f0), p(b, f1), p(b, yb), p(a, ya)), O)); put(mat, face(quad(p(a, i0[0], th), p(b, i0[1], th), p(b, yb, th), p(a, ya, th)), -O))
    for q, y, e, i, s in ((a, ya, f0, i0[0], -1), (b, yb, f1, i0[1], 1)): put(mat, face(quad(p(q, i), p(q, i, th), p(q, y, th), p(q, y)), V3(*((b - a) * s)[[0]], 0, ((b - a) * s)[1])))
    if cope:
        for (o0, o1, h0, h1) in ((-.06, th + .06, -.02, .16),):
            P8 = [[p(q, y + h, o) for o in (o0, o1) for h in (h0, h1)] for q, y in ((a, ya), (b, yb))]; A8, B8 = P8; put("cream", face(quad(A8[1], B8[1], B8[3], A8[3]), UP)); put("cream", face(quad(A8[0], B8[0], B8[1], A8[1]), O)); put("cream", face(quad(A8[2], B8[2], B8[3], A8[3]), -O))
            for Q8, s in ((A8, -1), (B8, 1)): put("cream", face(quad(Q8[0], Q8[2], Q8[3], Q8[1]), V3(*((b - a) * s)[[0]], 0, ((b - a) * s)[1])))
def along(P_, D, base, step=6.0):       # the terrace's wall along a line of points, its top a metre over the terrace
    for a, b in zip(P_[:-1], P_[1:]):
        a, b = pt2(*a), pt2(*b); n = max(1, int(round(np.linalg.norm(b - a) / step)))
        for i in range(n): p, q = a + (b - a) * i / n, a + (b - a) * (i + 1) / n; yp, yq = float(TL(*(p - pt2(*D) * .5))), float(TL(*(q - pt2(*D) * .5))); swall(p, q, base, yp + 1.0, yq + 1.0, D, inner=(yp - .3, yq - .3))
along([(142.3, -49.0), (142.3, -33.0)], (1, 0), GND - .6); along([(142.3, -33.0), (145.1, -33.0)], (0, -1), GND - .6); along([(145.1, -33.0), (145.1, 27.6)], (1, 0), GND - .6); along([(145.1, 27.6), (141.2, 27.6)], (0, 1), GND - .6); along([(141.2, 27.6), (141.2, 60.0)], (1, 0), GND - .6)
# the undercroft: brick piers, a beam, a deep dark bay behind, its sunk strip with steps down from the north
yS = -2.35; facade((142.3, -73.4), (142.3, -49.0), yS - .3, .95, "brick", [(.5 + i * 4.8, .5 + i * 4.8 + 4.2, yS, .35, 5.0, "dark", "brick2") for i in range(5)], (1, 0)); swall((142.3, -74.8), (142.3, -49.0), .9, 1.95, 1.95, (1, 0), inner=(.65, .65))
put("brick", face(quad((142.3, yS - .3, -74.8), (142.3, yS - .3, -73.4), (142.3, .95, -73.4), (142.3, .95, -74.8)), V3(1, 0, 0))); poly("under", [(137.4, -72.9), (142.2, -72.9), (142.2, -49.4), (137.4, -49.4)], yS + .012); poly("paving", [(142.3, -69.4), (148.6, -69.4), (148.6, -49.0), (142.3, -49.0)], yS)
yN = float(LB(145.6, -73.6)); ns = int(np.ceil((yN - yS) / .17)); rs_, tr_ = (yN - yS) / ns, 4.0 / ns
for i in range(ns): z = -73.4 + i * tr_; y = yN - (i + 1) * rs_; fl("cream", 142.3, 148.6, z, y, z, y + rs_, (0, 0, 1)); fl("cream" if i % 6 < 3 else "paving", 142.3, 148.6, z, y, z + tr_, y, UP)
st_ = lambda z: float(LAND([(150.2, z)])[0]) + .08
for i in range(6): z0, z1 = -73.4 + i * 24.4 / 6, -73.4 + (i + 1) * 24.4 / 6; swall((148.9, z0), (148.9, z1), st_(z0) - .5, st_(z0) + .75, st_(z1) + .75, (1, 0), inner=(yS - .2, yS - .2))
swall((142.3, -49.0), (148.9, -49.0), st_(-48) - .5, st_(-48) + .75, st_(-48) + .75, (0, 1), inner=(yS - .2, yS - .2))
# steps down from the terrace's north end
a, b = eE(SR), pt2(142.3, -74.8); yb_ = float(LB(141.0, -79.0)); ns = max(2, int(np.ceil((.95 - yb_) / .17))); g = (.95 - yb_) / ns
for i in range(ns):
    f0, f1 = i / ns, (i + 1) / ns; p = [a + rs * 4.4 * f0, b + pt2(0, -3.4) * f0, b + pt2(0, -3.4) * f1, a + rs * 4.4 * f1]; y = .95 - (i + 1) * g; q = lambda v, y: V3(v[0], y, v[1]); put("cream", face(quad(q(p[0], y - 1.5), q(p[1], y - 1.5), q(p[1], y + g), q(p[0], y + g)), V3(rs[0] * .2, 0, -1))); put("tread", face(quad(*[q(v, y) for v in p]), UP))
# the truck ramp: brick walls with cream copings, a concrete floor falling to the dark way in under the stand
yf = float(LAND([tuple((FW_ + FE_) / 2)])[0]) + .16; yk = -3.45; sl = lambda s: yf + (yk - yf) * np.clip((RL_ - s) / (RL_ - 3.0), 0, 1); nW = -pt2(-rs[1], rs[0]) if (-pt2(-rs[1], rs[0])) @ (RW - RE) > 0 else pt2(-rs[1], rs[0]); S_ = np.linspace(0, RL_, 9)
for s0, s1 in zip(S_[:-1], S_[1:]):
    q = [eW(s0), eW(s1), eE(s1), eE(s0)]; y = [sl(s0), sl(s1), sl(s1), sl(s0)]; put("path", face(quad(*[V3(v[0], h, v[1]) for v, h in zip(q, y)]), UP))
    for f, n_, r in ((eW, nW, .16), (eE, -nW, .16)):
        a, b = f(s0), f(s1); lo = [float(LB(*(v + n_ * .8))) if f is eW or s_ > SR + 4 else float(TL(*(v + n_ * .8))) for v, s_ in ((a, s0), (b, s1))]; k = [1.05 if s_ < RL_ - 4 else .7 for s_ in (s0, s1)]
        swall(a, b, (sl(s0) - .3, sl(s1) - .3), lo[0] + k[0], lo[1] + k[1], -n_, inner=(lo[0] - .4, lo[1] - .4))
yt = float(TL(*(RW + RE) / 2)); L_ = float(np.linalg.norm(RE - RW)); facade(RW, RE, yk - .3, yt, "brick", [(1.0, L_ - 1.0, yk, -.25, 7.0, "dark", "conc")], rs); swall(RW, RE, yt - .1, yt + 1.05, yt + 1.05, rs, inner=(yt - .3, yt - .3)); q = [RW - rs * 7, RE - rs * 7, RE, RW]; put("path", face(quad(*[V3(v[0], yk + .01, v[1]) for v in q]), UP))
# cream bands laid in the paving; the row of ribs by the north street
def strap(p, q, w=.55, lev=None): put_ = shapely.LineString([p, q]).buffer(w / 2, cap_style="flat").intersection(TE if lev is not None else red); (not put_.is_empty) and pave("cream", put_, .025 if lev is not None else .185, skirt=0, lev=lev)
for p, q in (((121.5, -49.7), (142.3, -61.2)), ((132.5, -31.6), (143.6, -35.8)), ((131.5, -11.0), (145.1, -11.5)), ((131.0, 7.0), (145.1, 7.6)), ((130.5, 28.0), (141.2, 31.2)), ((121.0, 44.3), (141.2, 55.8)), ((111.0, -69.6), (115.4, -74.3))): strap(p, q, lev=TL)
strap((105.0, -91.4), (134.8, -91.4), .6)
for x in np.arange(107.5, 139, 5.2): strap((x, -91.4), (x + 2.6, -98.6), .5)
strap((104, -98.8), (140, -98.8), .5)
# white flag poles along the wall, small lamps on the terrace, the kiosk against the wall, the park's post and rail fence, bay lines on the road
for x, z, h in ((141.8, 14.3, 7.2), (141.9, 2.9, 7.2), (142.6, -12.2, 7.6), (142.8, -24.8, 7.6)): y = float(TL(x, z)); put("white", tube(V3(x, y, z), V3(x, y + h, z), .07, .04, n=6))
for x, z in ((141.0, -51.8), (141.2, -34.7), (140.6, -69.7), (126.9, -65.2)): y = float(TL(x, z)); bar("frame", V3(x, y, z), V3(x, y + 4.2, z), .1); bx("dark", x - .55, x + .55, y + 4.2, y + 4.32, z - .16, z + .16)
yk_ = float(LAND([(147, 16)])[0]); bx("brick", 145.4, 149.2, yk_ - .3, yk_ + 2.5, 10.6, 21.4); bx("palegreen", 145.2, 149.6, yk_ + 2.5, yk_ + 2.72, 10.3, 21.7); bx("dark", 149.2, 149.24, yk_ + .9, yk_ + 2.1, 12.2, 19.8)
fp = [(163.8, 62.0), (164.0, 4.0), (165.2, -12.0), (167.0, -33.0), (168.2, -50.0), (165.8, -55.0), (161.8, -56.0), (161.6, -72.0), (161.0, -98.0)]
for a, b in zip(fp[:-1], fp[1:]):
    a, b = pt2(*a), pt2(*b); n = max(1, int(round(np.linalg.norm(b - a) / 2.8))); q = [a + (b - a) * i / n for i in range(n + 1)]; h = [float(LAND([tuple(v)])[0]) for v in q]
    for i in range(n): bar("timber", V3(q[i][0], h[i] - .2, q[i][1]), V3(q[i][0], h[i] + 1.0, q[i][1]), .15); [bar("timber", V3(q[i][0], h[i] + u, q[i][1]), V3(q[i + 1][0], h[i + 1] + u, q[i + 1][1]), .08) for u in (.45, .85)]
for z in np.arange(-31.5, 9, 2.65): pave("white", shapely.LineString([(145.7, z), (149.9, z + 1.0)]).buffer(.05, cap_style="flat"), .095, skirt=0)
for z in np.arange(-46.5, 60, 2.65): pave("white", shapely.LineString([(156.0, z), (160.2, z)]).buffer(.05, cap_style="flat"), .095, skirt=0)

# ---- vehicles, where the air photo has them (their own part of the surrounds' file)
RGB = dict(white=(222, 222, 216), blue=(70, 112, 176), red=(168, 40, 36), grey=(150, 152, 152), navy=(38, 56, 104), dark=(44, 46, 50), yellow=(200, 160, 60), silver=(176, 180, 182))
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
    c = np.array(RGB[col] if isinstance(col, str) else col, float) * rng.uniform(.93, 1.04); o = V3(x, float(LAND([(x, z)])[0]) + .09 if y is None else y, z); u = V3(np.cos(np.radians(az)), 0, np.sin(np.radians(az))); n = V3(-u[2], 0, u[0])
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
vr = rng; pick = ["white"] * 9 + ["silver"] * 3 + ["red"] * 3 + ["navy"] * 2 + ["grey", "dark", "yellow", "blue"]
for z in np.arange(-45.2, 58, 2.65):
    if vr.random() < .9: vehicle("van" if vr.random() < .12 else "car", pick[vr.integers(len(pick))], 158.0 + vr.uniform(-.25, .25), z, 0 + 180 * (vr.random() < .15) + vr.uniform(-2, 2))
for c, x, z in (("red", 147.9, -2.0), ("white", 147.9, -18.3), ("silver", 147.9, -21.0), ("red", 147.9, -31.0), ("white", 146.4, -37.7), ("blue", 146.4, -40.4), ("white", 146.4, -45.6), ("white", 147.9, 5.0)): vehicle("car", c, x, z, 180 - 12 + vr.uniform(-2, 2))
for z in (-57.0, -63.6, -69.8, -76.0, -82.4): vehicle("car", ("dark", "dark", "navy", "dark", "grey")[int(-z) % 5], 156.4, z, 90 + vr.uniform(-2, 2))
for i, (c, z) in enumerate((("white", 33.0), ("silver", 38.4), ("white", 41.1), ("red", 49.0))): vehicle("car", c, 144.2, z, 180 + vr.uniform(-2, 2))
o_ = eW(6.5) - nW * 3.4; vehicle("van", "white", o_[0], o_[1], np.degrees(np.arctan2(rs[1], rs[0])), y=float(sl(6.5)) + .12)
for c, x, z in (("white", 7.0, -105.6), ("white", 36.0, -107.0)): vehicle("car", c, x, z, 3.0)

# ------------------------------------------------------------------------------------------------ paints and files
from PIL import Image
def png(a): b = io.BytesIO(); Image.fromarray(np.clip(a, 0, 255).astype("u1")).save(b, "PNG"); return b.getvalue()
def noise(n=256, k=6, s=6.0):       # soft cloudy grain that tiles
    f = np.fft.fftfreq(n)[:, None] ** 2 + np.fft.fftfreq(n)[None] ** 2; q = np.real(np.fft.ifft2(np.fft.fft2(rng.normal(size=(n, n))) * np.exp(-f * n * k))); q2 = rng.normal(size=(n, n)); return q / q.std() * s * .7 + q2 * s * .3
def grain(rgb, s=5.0): return png(np.array(rgb, float)[None, None] * (1 + noise(s=s)[..., None] / 100))
def sheet(rgb, ribs=16, depth=.10):   # ribbed roof sheet: ribs run down the fall
    x = np.arange(256) / 256 * ribs * 2 * np.pi; r = 1 - depth * (np.cos(x) > .55) ; return png(np.array(rgb, float)[None, None] * (r[None, :, None] * (1 + noise(s=1.6)[..., None] / 100)))
def bricktex(rgb):
    a = np.zeros((256, 256, 3)) + np.array(rgb, float); r = rng.normal(1, .09, (32, 17))
    for i in range(32):
        for j in range(17): o = 8 if i % 2 else 0; a[i * 8:i * 8 + 8, max(0, j * 16 - o):j * 16 + 16 - o] *= r[i, j if j < 16 else 0]
        a[i * 8:i * 8 + 1] = a[i * 8:i * 8 + 1] * .5 + 80
    return png(a)
TEX = dict(conc=(grain((186, 184, 176), 3.5), 3.0), tread=(grain((158, 157, 150)), 3.0), riser=(grain((126, 126, 121)), 3.0), pale=(grain((184, 194, 184), 1.8), 4.0), panel=(grain((174, 184, 178), 1.8), 4.0), brick=(bricktex((168, 92, 66)), 2.4), brick2=(bricktex((138, 74, 54)), 2.4),
           roofblue=(sheet((178, 188, 206)), 4.0), roofblue2=(sheet((160, 172, 188)), 4.0), roofgrey=(sheet((136, 131, 131)), 4.0), roofdark=(sheet((124, 119, 118)), 4.0), roofS=(sheet((130, 132, 138)), 4.0))
TEX["panel2"] = (sheet((158, 166, 156), 24, .06), 4.0); TEX["paving"] = (bricktex((137, 75, 68)), 2.4); TEX["path"] = (grain((150, 146, 140)), 3.0); TEX["road"] = (grain((74, 74, 75), 8.0), 3.0)
TEX["stone"] = (bricktex((200, 152, 126)), 4.5); TEX["tile"] = (sheet((198, 108, 66), 20, .14), 3.0)
FLAT = dict(void=(56, 60, 60), palegreen=(160, 184, 170), white=(222, 224, 222), cream=(222, 208, 184), lip=(84, 116, 120), lipS=(92, 112, 108), soffit=(84, 88, 88), under=(104, 106, 103), wallin=(118, 118, 113), dark=(26, 28, 30), green=(38, 78, 72), steel=(150, 154, 152), frame=(170, 176, 176), light=(206, 206, 200), timber=(112, 96, 78), board=(52, 48, 46), lampcase=(196, 198, 198),
            b_white=(226, 226, 222), b_blue=(40, 98, 168), b_yellow=(232, 212, 60), b_red=(196, 52, 44), b_black=(34, 34, 36), b_orange=(226, 92, 40), b_navy=(34, 44, 84), b_sky=(84, 150, 200), b_green=(46, 128, 84))
k = Kit(GR + "subiaco/subiaco.glb")          # only the file's frame is kept: every part and paint in it is dropped
k.drop("", ""); k.j["materials"] = []; k.j["images"] = []; k.j["textures"] = []; k.j["samplers"] = []
for m, (b, _) in TEX.items(): k.paint(m, tex=b, rough=.62 if "roof" in m else .92)
for m, c in FLAT.items(): k.paint(m, c, rough=.55 if m in ("green", "steel", "lip", "white") else .85)
k.paint("glass", (58, 72, 80), rough=.16, metal=.25); k.paint("lamps", (236, 238, 240), rough=.3); k.paint("raillamp", (228, 230, 232), rough=.3)
def autouv(V, s):
    n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); L = np.linalg.norm(n, axis=1, keepdims=True); n = n / np.maximum(L, 1e-9); f = np.abs(n[:, 1]) > .7; h = np.stack([-n[:, 2], n[:, 0]], 1); h /= np.maximum(np.linalg.norm(h, axis=1, keepdims=True), 1e-6); u = (V[..., 0] * h[:, None, 0] + V[..., 2] * h[:, None, 1]); return np.where(f[:, None, None], V[..., [0, 2]], np.stack([u, -V[..., 1]], -1)) / s
tot = 0
for m, L in PARTS.items():
    s = TEX[m][1] if m in TEX else 1.0
    for V, uv in L: tot += len(V); k.add(m, V + OFF, uv=(uv / s if uv is not None else autouv(V, s)) if m in TEX else None, node="subiaco")
def headroom(S, V, h=2.06, lo_=.04):
    """Drops every seat with anything solid in the h metres over its floor (a cheek wall, a post, a canopy)."""
    lo, hi = V[..., [0, 2]].min(1), V[..., [0, 2]].max(1); q = S[:, [3, 11]]; y = S[:, 7]; bad = np.zeros(len(S), bool); cs = 2.0; cell = {}
    for i, c in enumerate(np.floor(q / cs).astype(int)): cell.setdefault(tuple(c), []).append(i)
    for c, ii in cell.items():
        ii = np.array(ii); b0 = np.array(c) * cs; m = (hi[:, 0] >= b0[0]) & (lo[:, 0] <= b0[0] + cs) & (hi[:, 1] >= b0[1]) & (lo[:, 1] <= b0[1] + cs) & (V[..., 1].max(1) > y[ii].min()); T = V[m]
        a, e1, e2 = T[:, 0], T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]; det = e1[:, 0] * e2[:, 2] - e1[:, 2] * e2[:, 0]; ok = abs(det) > 1e-9; a, e1, e2, det = a[ok], e1[ok], e2[ok], det[ok]
        dx = q[ii, 0][:, None] - a[:, 0]; dz = q[ii, 1][:, None] - a[:, 2]; u = (dx * e2[:, 2] - dz * e2[:, 0]) / det; v = (dz * e1[:, 0] - dx * e1[:, 2]) / det; yy = a[:, 1] + u * e1[:, 1] + v * e2[:, 1] - y[ii][:, None]
        bad[ii] = ((u >= -1e-3) & (v >= -1e-3) & (u + v <= 1.001) & (yy > lo_) & (yy < h)).any(1)
    return S[~bad]
os.makedirs(OUT, exist_ok=True)
# the surrounds: the map's two houses beside the north-west light tower are not there in the air photo, and its long house on the corner is the gate built above
SRC = os.environ.get("SUBIACO_SRC", GR + "subiaco") + "/"          # the surrounds as they were before this script: build from those, not from its own output
b1 = Kit(SRC + "subiaco_backdrop_part1.glb"); gone = 0
for nd in ("bg_bld_house", "bg_roof_house"): gone += b1.drop(nd, "", lambda m: ((m[:, 0] > -82) & (m[:, 0] < -54) & (m[:, 2] > -113) & (m[:, 2] < -104)) | ((m[:, 0] > -146) & (m[:, 0] < -125) & (m[:, 2] > 36) & (m[:, 2] < 68)))
_z = shapely.union_all([lot, bowl])          # no lane mark or kerb of the old map across our paving
for nd in ("bg_road_lines", "bg_road_kerbs"): gone += b1.drop(nd, "", lambda m: shapely.contains_xy(_z, m[:, 0] - OFF[0], m[:, 2] - OFF[2]))
def cutland(G):
    """The old map's land and road under our paving comes out; what is left of a triangle on the paving's edge is laid again with its own picture."""
    shapely.prepare(G); n = 0
    for p in b1.find("bg_near_ground") + b1.find("bg_roads"):
        V = p.V - OFF; c = np.flatnonzero(p.keep & (V[..., 0].max(1) > -140) & (V[..., 0].min(1) < 175) & (V[..., 2].max(1) > -125) & (V[..., 2].min(1) < 100)); at = p.src["attributes"]; UV_ = b1.acc(at["TEXCOORD_0"]).astype(float)[p.T] if "TEXCOORD_0" in at else np.zeros((len(p.T), 3, 2)); assert not [k for k in at if k.startswith("COLOR")] or p.node == "bg_roads", at; nv, nu = [], []
        for i in c:
            t = Polygon(V[i][:, [0, 2]])
            if t.area < 1e-6 or not G.intersects(t) or G.intersection(t).area < .02: continue
            p.keep[i] = False; n += 1; r = t.difference(G)
            if r.area < .02 or p.node == "bg_roads": continue
            M = np.linalg.inv(np.c_[V[i][:, [0, 2]], np.ones(3)].T)
            for g in getattr(r, "geoms", [r]):
                if g.geom_type != "Polygon": continue
                for w in shapely.constrained_delaunay_triangles(g).geoms: q = np.array(w.exterior.coords)[:3]; b = (M @ np.c_[q, np.ones(3)].T).T; W_ = np.c_[q[:, 0], b @ V[i][:, 1], q[:, 1]]; k = [0, 1, 2] if np.cross(W_[1] - W_[0], W_[2] - W_[0])[1] > 0 else [0, 2, 1]; nv.append(W_[k]); nu.append((b @ UV_[i])[k])
        if nv: b1.add(p.mat, np.array(nv) + OFF, uv=np.array(nu), node=p.node)
    return n
gone += b1.drop("bg_cars_2000", ""); gone += cutland(CUT)
# ---- the streets round the ground: the old map's road sheet had whole stretches missing, so the flat ground picture showed through.
# Their lines are read off that same ground picture (its own pixels, 1011 across, .7324 m each); every street is laid again as one sheet with a kerb.
_px = lambda q: (np.asarray(q, float) + 1542.5) * 3000 / 4096 - 1500
HBD_ = Polygon(_px([(124, 389), (135, 420), (146, 442), (165, 465), (185, 482), (200, 492), (215, 503), (232, 517), (246, 532), (256, 550), (263, 570), (268, 590), (272, 602), (277, 622), (280, 660), (282, 739), (282, 867), (281.7, 1011), (299, 1011), (300, 867), (304, 739), (306, 660), (306.5, 602), (304, 590), (299, 570), (292, 548), (282, 525), (268, 503), (255, 488), (240, 478), (215, 460), (190, 440), (175, 418), (165, 397), (154, 376)]))
WEDGE = Polygon(_px([(56, 284), (180, 284), (186, 304), (141, 320), (138, 332), (110, 345), (98, 320), (62, 318)]))
NET = [(14.6, [(0, 268), (20, 278), (40, 287), (60, 293.5), (80, 296.5), (100, 298), (140, 297.5), (180, 294), (200, 290), (260, 271.5), (300, 260), (340, 250), (400, 233.5), (505, 210), (600, 192), (705, 175.5), (778, 163.5), (855, 157.5), (930, 155.5), (1011, 155)]),
       (13.4, [(0, 608.3), (1011, 617)]), (13.4, [(0, 860.5), (1011, 870.5)]), (6.6, [(196, 378), (230, 364), (262, 352), (300, 341), (335, 335), (375, 335), (400, 342), (420, 342), (1011, 346.5)]), (7.6, [(0, 739.6), (1011, 749)]), (7.6, [(0, 990.5), (1011, 1001)])] + [
       (w, [(x0, y0), (x1, y1)]) for w, x0, y0, x1, y1 in ((8.2, 180.4, 0, 182.6, 290), (5.2, 260, 0, 261.8, 270), (7.8, 331.5, 0, 332.4, 250), (5.2, 403.6, 0, 404.4, 230), (8, 477.4, 0, 477.8, 212), (5.2, 554, 0, 553.4, 200), (7.8, 628.6, 0, 630, 188), (5.2, 705.6, 0, 706.4, 172), (7.8, 780.6, 0, 782, 160), (5, 903.6, 30, 904.6, 155), (7.8, 108.8, 612, 108.8, 860), (8.2, 479, 614, 477, 864), (8.2, 685.6, 616, 683.4, 866), (8.2, 88.4, 862, 87.6, 1011), (7.8, 510, 866, 511, 1011), (4.6, 698.4, 252, 698.4, 344), (7.6, 781, 238, 780, 344), (7.6, 881, 232, 880, 344), (5, 975.6, 235, 975.4, 346), (4.4, 290, 793, 477, 795.5), (4.4, 578, 782.5, 634, 782.5), (4.4, 625, 745, 626, 782), (4.4, 634, 782, 634, 864), (4.4, 835, 782.5, 870, 782.5), (4.4, 652, 935, 652, 996), (4.8, 868, 937, 1011, 939), (4.4, 931.6, 938, 931.6, 980), (4.4, 780, 98.6, 836, 99.6), (4.4, 850, 91, 946, 91), (5, 780, 238.5, 820, 238))] + [
       (8, [(872.6, 344), (870.6, 610), (869.8, 862), (865.6, 1011)]), (4.4, [(868, 808.5), (920, 808.5), (922, 748)]), (4.4, [(602, 934.5), (700, 933.5), (710, 945), (711.6, 994)]), (4.4, [(829.4, 866), (829.4, 943.6), (866, 944.4)]), (5, [(55, 238), (56, 175), (65, 161), (90, 158.5), (181, 158.5)]), (5.6, [(0, 330), (25, 321), (48, 313), (54, 326), (57, 345), (53, 362), (30, 375), (0, 388)]), (5, [(48, 313), (62, 304)]),
       (5.4, [(704.6, 556), (706, 564), (714, 568.5), (755, 573), (767, 584), (768, 612)]), (4.4, [(660, 606), (672, 601), (832, 601), (846, 610)]), (4.6, [(284, 477), (300, 480), (308, 498), (309, 540), (318, 558), (330, 571), (352, 571)]), (4, [(806, 168), (812, 183), (940, 172), (952, 160)])]
HALF = 358.0; box_ = lambda h: Polygon([(-h, -h), (h, -h), (h, h + 9), (-h, h + 9)]); ST_ = [shapely.LineString(_px(p)).buffer(w / 2, cap_style="flat", join_style="round") for w, p in NET]
mine = shapely.affinity.translate(shapely.union_all([lot, bowl, CUT.buffer(.25), road_]), OFF[0], OFF[2]); front = shapely.affinity.translate(Polygon([(-122.9, 84.5), (71, 84.5), (71, 97), (-122.9, 97)]), OFF[0], OFF[2])
join_ = shapely.affinity.translate(Polygon([(148, -108), (158, -108), (158, -101.4), (149.1, -101.4)]), OFF[0], OFF[2])
U = shapely.union_all(ST_ + [HBD_, WEDGE, front, join_]).buffer(4).buffer(-4).intersection(box_(HALF)).difference(mine.buffer(.02)); U = shapely.union_all([g for g in getattr(U, "geoms", [U]) if g.area > 25]).simplify(.06)
gp = b1.find("bg_near_ground"); gv = np.concatenate([p.V[p.keep].reshape(-1, 3) for p in gp]); gv = gv[np.abs(gv[:, [0, 2]]).max(1) < 420]; _, i_ = np.unique(gv[:, [0, 2]].round(1), axis=0, return_index=True); gv = gv[i_]
# the old land has heaps two metres high standing in the streets (single wrong heights): every point of it beside a street that stands off its neighbours comes down to them
LO = LinearNDInterpolator(gv[:, [0, 2]], gv[:, 1]); gv = calm(gv, U.buffer(14), .3)
tr_ = cKDTree(gv[:, [0, 2]]); mv = 0
for p in gp:
    q = p.V.reshape(-1, 3); d_, i_ = tr_.query(q[:, [0, 2]], distance_upper_bound=.12); h_ = np.where(np.isfinite(d_), gv[np.minimum(i_, len(gv) - 1), 1], q[:, 1]).reshape(-1, 3); c = np.flatnonzero(p.keep & (np.abs(h_ - p.V[..., 1]).max(1) > .02)); 
    if len(c): W_ = p.V[c].copy(); W_[..., 1] = h_[c]; at = p.src["attributes"]; uv_ = b1.acc(at["TEXCOORD_0"]).astype(float)[p.T][c]; p.keep[c] = False; b1.add(p.mat, W_, uv=uv_, node=p.node); mv += len(c)
print(mv, "land triangles laid again"); LN = LinearNDInterpolator(gv[:, [0, 2]], gv[:, 1])
def RY(q): q = np.atleast_2d(np.asarray(q, float)); return LN(q)
edge = lambda q: np.maximum(np.abs(q).max(-1) * (q[..., 1] < 0) + np.maximum(np.abs(q[..., 0]), q[..., 1] - 9) * (q[..., 1] >= 0), 0); inbox = lambda m: edge(m[:, [0, 2]]) < HALF + 1.5
n_ = sum(b1.drop(nd, "", inbox) for nd in ("bg_roads", "bg_road_kerbs", "bg_road_lines")); RT_, RU_, KB, LN_ = [], [], [], []
_dir = [(lambda d: d / np.linalg.norm(d))(np.subtract(p[-1], p[0]).astype(float)) for _, p in NET]; big = [i for i, (w, p) in enumerate(NET) if w > 5]
def densify(c, s):
    c = np.asarray(c, float); o = []
    for a, b in zip(c[:-1], c[1:]): n = max(1, int(np.ceil(np.linalg.norm(b - a) / s))); o.append(a + (b - a) * np.linspace(0, 1, n, endpoint=False)[:, None])
    return np.concatenate(o)
rs_ = np.random.default_rng(5)
for e in getattr(U, "geoms", [U]):
    rings = [densify(r.coords, 4.5) for r in [e.exterior, *e.interiors]]; x0, z0, x1, z1 = e.bounds; gx, gz = np.meshgrid(np.arange(x0, x1, 4.5), np.arange(z0, z1, 4.5)); g = np.stack([gx.ravel(), gz.ravel()], 1) + rs_.uniform(-.4, .4, (gx.size, 2)); shapely.prepare(e); g = g[shapely.contains_xy(e.buffer(-1.6), g[:, 0], g[:, 1])]
    A_ = np.concatenate(rings + [g]); D = Delaunay(A_).simplices; m = A_[D].mean(1); D = D[shapely.contains_xy(e, m[:, 0], m[:, 1])]; y = RY(A_) + .2; t = np.stack([A_[D][..., 0], y[D], A_[D][..., 1]], -1); t = face(t, UP); m = t.mean(1)[:, [0, 2]]
    ang = np.zeros((len(m), 2)); ang[:] = (0, 1); done = np.zeros(len(m), bool)
    for i in big: h = shapely.contains_xy(ST_[i], m[:, 0], m[:, 1]) & ~done; ang[h] = _dir[i]; done |= h
    q = t[..., [0, 2]]; al = (q * ang[:, None]).sum(-1); ac = q[..., 0] * -ang[:, None, 1] + q[..., 1] * ang[:, None, 0]; RT_.append(t); RU_.append(np.stack([ac / 9.0, al / 38.0], -1))
    for r, ccw in zip(rings, [shapely.is_ccw(e.exterior)] + [not shapely.is_ccw(i) for i in e.interiors]):
        n2 = np.roll(r, -1, 0); d = n2 - r; L_ = np.linalg.norm(d, axis=1); d = d / np.maximum(L_, 1e-6)[:, None]; nn = np.stack([d[:, 1], -d[:, 0]], 1) * (1 if ccw else -1); vn = nn + np.roll(nn, 1, 0); vn /= np.maximum(np.linalg.norm(vn, axis=1), .3)[:, None]; mid = (r + n2) / 2 + nn * .6
        use = (edge(mid) < HALF - .5) & ~shapely.contains_xy(mine, mid[:, 0], mid[:, 1]) & (L_ > .05); y0 = RY(r); lay = [(0.0, .2), (0.0, .33), (.16, .33), (.75, -.05)]; Q_ = [np.stack([r[:, 0] + vn[:, 0] * o, y0 + h, r[:, 1] + vn[:, 1] * o], 1) for o, h in lay]
        for a, b in zip(Q_[:-1], Q_[1:]):
            a2, b2 = np.roll(a, -1, 0), np.roll(b, -1, 0); t = np.concatenate([np.stack([a, b, b2], 1)[use], np.stack([a, b2, a2], 1)[use]]); k_ = np.concatenate([nn[use]] * 2); D_ = np.stack([-k_[:, 0], np.full(len(k_), 1.0), -k_[:, 1]], 1) if a is Q_[0] or a is Q_[1] else np.stack([k_[:, 0], np.full(len(k_), 1.0), k_[:, 1]], 1); KB.append(face(t, D_))
def dash(c, w=.13, on=3.0, off=9.0, avoid=None):
    ln = shapely.LineString(c); s = 1.0
    while s < ln.length - on:
        for a_, b_ in [(s, s + on)] if on < 5 else [(v, min(v + 5, s + on)) for v in np.arange(s, s + on, 5)]:
            a, b = np.array(ln.interpolate(a_).coords[0]), np.array(ln.interpolate(b_).coords[0]); d = (b - a) / max(np.linalg.norm(b - a), 1e-6); n = np.array([-d[1], d[0]]) * w / 2; q = np.array([a - n, a + n, b + n, b - n])
            if edge(q).max() < HALF - 2 and (avoid is None or not avoid.intersects(shapely.LineString([a, b]))) and U.contains(shapely.LineString([a, b])): h = RY(q) + .235; h = np.maximum(h, RY((a + b) / 2)[0] + .235); LN_.append(face(quad(*[(q[i, 0], h[i], q[i, 1]) for i in range(4)]), UP))
        s += on + off
side = lambda me: shapely.union_all([ST_[i] for i in range(len(NET)) if i != me and NET[i][0] > 6] + ([HBD_] if me is not None else [])).buffer(2.5)
for i in (0, 1, 2): dash(_px(NET[i][1]), avoid=side(i))
Lh, Rh = np.array(HBD_.exterior.coords)[:18], np.array(HBD_.exterior.coords)[18:35][::-1]; f_ = lambda c: (lambda l: np.array([l.interpolate(v, normalized=True).coords[0] for v in np.linspace(0, 1, 120)]))(shapely.LineString(c)); Lh, Rh = f_(Lh), f_(Rh); av = side(None)
for w_ in (.25, .75): dash(Lh + (Rh - Lh) * w_, avoid=av)
for w_ in (.49, .51): dash(Lh + (Rh - Lh) * w_, .11, 10.0, .0, avoid=av)
RT_, RU_, KB, LN_ = map(np.concatenate, (RT_, RU_, KB, LN_)); print("streets:", n_, "old triangles out;", len(RT_), "road", len(KB), "kerb", len(LN_), "line triangles;", int(np.isnan(RT_).any((1, 2)).sum() + np.isnan(KB).any((1, 2)).sum()), "without land")
b1.add("road_asphalt", RT_, uv=RU_, col=np.array([236.0, 236, 236]), node="bg_roads"); b1.add("road_kerb", KB, node="bg_road_kerbs"); b1.add("road_line", LN_, node="bg_road_lines")
if not any(m["name"] == "car_paint" for m in b1.j["materials"]): b1.paint("car_paint", (255, 255, 255), rough=.35, metal=.1)
b1.add("car_paint", np.concatenate(CV) + OFF, col=np.concatenate(CC), node="bg_cars_2000"); b1.save(OUT + "/subiaco_backdrop_part1.glb"); print(gone, "backdrop triangles out;", sum(map(len, CV)), "in vehicles")
tr = np.fromfile(SRC + "backdrop_trees.bin", "<f4").reshape(-1, 6); tc = np.fromfile(SRC + "backdrop_trees_col.bin", "<f4").reshape(len(tr), -1); q = tr[:, [0, 2]] - OFF[[0, 2]]; go = shapely.contains_xy(shapely.union_all([TE, ramp, sunk, steps_, road_]).buffer(1.5), q[:, 0], q[:, 1]) | shapely.contains_xy(red.intersection(Polygon([(95, -91), (170, -91), (170, 80), (95, 80)])), q[:, 0], q[:, 1]) | ((q[:, 0] > 140) & (q[:, 0] < 166) & (q[:, 1] > -96) & (q[:, 1] < 62)); print(int(go.sum()), "trees out of", len(tr)); dy_ = np.nan_to_num(LN(tr[:, [0, 2]]) - LO(tr[:, [0, 2]])); tr[:, 1] += np.where(np.abs(dy_) > .1, dy_, 0).astype("f4"); print(int((np.abs(dy_) > .1).sum()), "trees moved with the land"); tr, tc = tr[~go], tc[~go]
for x_, z_, h_, r_ in ((-149.97, 47.18, 7.2, 2.95), (-148.45, 51.56, 7.25, 2.75)):       # the two street trees before the gate, sized on the street photo (the map's are today's, twice as tall)
    i_ = int(np.argmin(np.hypot(tr[:, 0] - x_, tr[:, 2] - z_))); assert np.hypot(tr[i_, 0] - x_, tr[i_, 2] - z_) < .5; tr[i_, 3:5] = h_, r_
NT = np.array([(-130.0, 46.0, 10.5, 4.3, .3), (-124.5, 43.5, 11.5, 4.6, 1.9), (-118.5, 47.0, 11.0, 4.4, 4.1), (-126.0, 52.5, 10.0, 3.9, 2.7), (-119.0, 55.0, 10.5, 4.2, 5.2), (-120.5, 73.5, 6.5, 2.9, .9)])        # the trees between the members' gate and the stand: both street photos and the aerial
tr = np.concatenate([tr, np.c_[NT[:, 0] + OFF[0], LAND(NT[:, :2]), NT[:, 1] + OFF[2], NT[:, 2:]].astype("f4")]); tc = np.concatenate([tc, tc[np.argsort(np.hypot(tr[:len(tc), 0] + 130, tr[:len(tc), 2] - 40))[:len(NT)]]]); tr.tofile(OUT + "/backdrop_trees.bin"); tc.tofile(OUT + "/backdrop_trees_col.bin")
k.save(OUT + "/subiaco.glb"); S = np.array(SEATS, float); n0 = len(S)
AV_ = np.concatenate([v for q in PARTS.values() for v, _ in q]); S = headroom(S, AV_)
c_ = np.array([C[0], C[1]]) - S[:, [3, 11]]; d_ = S[:, [2, 10]] * np.sign((S[:, [2, 10]] * c_).sum(1))[:, None]; d_ = d_ / np.linalg.norm(d_, axis=1)[:, None] * .28; T_ = S.copy(); T_[:, 3] += d_[:, 0]; T_[:, 11] += d_[:, 1]; T_[:, 0] = np.arange(len(S)); g_ = headroom(T_, AV_, 1.3, .5)[:, 0].astype(int); print("with a rail wall where the knees go:", len(S) - len(g_)); S = S[g_]

for s_ in (-.2, -.1, -.03, .03, .1, .2):       # nor with a wall between two bays through the seat's own body
    T_ = S.copy(); r_ = S[:, [0, 8]] / np.linalg.norm(S[:, [0, 8]], axis=1)[:, None] * s_; T_[:, 3] += r_[:, 0]; T_[:, 11] += r_[:, 1]; T_[:, 0] = np.arange(len(S)); g_ = headroom(T_, AV_, 1.5, .3)[:, 0].astype(int); print("with a wall through the seat:", len(S) - len(g_)); S = S[g_]
print(n0 - len(S), "seats left out under something"); S = S.astype("<f4"); S[:, [3, 7, 11]] += OFF.astype("<f4"); S = S[np.hypot(S[:, 3] + 17.5, S[:, 11] - 65.08) + abs(S[:, 7] - 9.3) > .2]; S.tofile(OUT + "/seats_seat_subi_green.bin"); open(OUT + "/seat_tmpl.bin", "wb").write(open(GR + "york_park/seat_tmpl.bin", "rb").read()); print(tot, "triangles", len(S), "seats; FIT", [round(float(C[0] + OFF[0]), 2), round(float(C[1] + OFF[2]), 2), 0.0, .49, A, B])
