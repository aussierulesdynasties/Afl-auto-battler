"""Parts for polish.py: one stand's plan (Line), seating tiers, doorways, plates cut from outlines, roof shells and raised letters.
Model metres, x east, y up, z south. Everything returns or adds triangles painted by corner colour (this model is painted that way)."""
import contextlib, json, os, sys
import numpy as np
import shapely, shapely.affinity
from shapely.geometry import Polygon
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(HERE))
from glbkit import Kit, quad, box, beam, tube, pipe  # noqa: E402

TILE = dict(ao_concrete=(16, 12), ao_glass=(6, 6.4), ao_steel=(9.6, 9.6), ao_brick=(2.4, 2.4), ao_paint=(9.6, 9.6), ao_membrane=(12.8, 16), ao_paving=(4.8, 4.8), ao_timber=(2.4, 2.4), ao_stone=(7.2, 7.2), ao_copper=(7.2, 7.2), ao_fins=(3.6, 3.6))
UP = np.array([0., 1, 0])


class Line:
    """A stand's front line in plan: (x, z) points from left to right as seen from the field; at(s, d) = s metres along, d behind."""
    def __init__(self, P, curved=False, step=2.5):
        P = np.asarray(P, float)
        if curved:
            from scipy.interpolate import CubicSpline
            t = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; c = CubicSpline(t, P); P = c(np.linspace(0, t[-1], max(2, int(t[-1] / step) + 1)))
        self.P = P; self.S = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; self.L = self.S[-1]; self.curved = len(P) > 2; self.step = step
        e = np.diff(P, axis=0) / np.diff(self.S)[:, None]; n = np.c_[-e[:, 1], e[:, 0]]; n = n if (n * P[:-1]).sum() > 0 else -n
        N = np.concatenate([n[:1], n[:-1] + n[1:], n[-1:]]); self.N = N / np.linalg.norm(N, axis=1, keepdims=True); self.e = e; self.n = n

    def at(self, s, d=0.0, y=0.0):
        s, d, y = np.broadcast_arrays(np.asarray(s, float), np.asarray(d, float), np.asarray(y, float)); i = np.clip(np.searchsorted(self.S, s, "right") - 1, 0, len(self.e) - 1)
        p = self.P[i] + self.e[i] * (s - self.S[i])[..., None]; f = np.clip((s - self.S[i]) / (self.S[i + 1] - self.S[i]), 0, 1)[..., None]
        n = self.N[i] * (1 - f) + self.N[i + 1] * f; n = n / np.linalg.norm(n, axis=-1, keepdims=True); p = p + n * d[..., None]
        return np.stack([p[..., 0], y, p[..., 1]], -1)

    def loc(self, p):
        """(s, d) of a place (x, z) or (x, y, z)"""
        p = np.asarray(p, float); p = p[[0, 2]] if len(p) == 3 else p
        from scipy.optimize import minimize_scalar
        S = np.linspace(-20, self.L + 20, 400); Q = self.at(S)[:, [0, 2]]; s0 = S[((Q - p) ** 2).sum(1).argmin()]
        s = minimize_scalar(lambda s: ((self.at(s)[[0, 2]] - p) ** 2).sum(), bounds=(s0 - 1.5, s0 + 1.5), method="bounded").x; return round(float(s), 2), round(float((p - self.at(s)[[0, 2]]) @ self.nrm(s)[[0, 2]]), 2)

    def nrm(self, s):
        a = self.at(s, 1) - self.at(s, 0); return a / np.linalg.norm(a, axis=-1, keepdims=True)

    def tan(self, s):
        n = self.nrm(s); t = np.stack([-n[..., 2], n[..., 1] * 0, n[..., 0]], -1); i = min(int(np.searchsorted(self.S, s, "right") - 1), len(self.e) - 1) if np.ndim(s) == 0 else 0
        return t if t[..., 0].ravel()[0] * self.e[max(i, 0)][0] + t[..., 2].ravel()[0] * self.e[max(i, 0)][1] > 0 else -t

    def cuts(self, a, b):
        """a..b in pieces: one for a straight stand, about step long on a curve"""
        n = max(1, int(np.ceil((b - a) / self.step - 1e-6))) if self.curved else 1; return np.linspace(a, b, n + 1)

    def strip(self, a, b, d0, y0, d1, y1):
        """a ribbon from s=a to b between (d0, y0) and (d1, y1); a, b one number or one for each edge"""
        a0, a1 = a if np.ndim(a) else (a, a); b0, b1 = b if np.ndim(b) else (b, b)
        n = len(self.cuts(min(a0, a1), max(b0, b1))); u = np.linspace(0, 1, n); P = self.at(a0 + (b0 - a0) * u, d0, y0); Q = self.at(a1 + (b1 - a1) * u, d1, y1)
        return np.concatenate([np.stack([P[:-1], P[1:], Q[1:]], 1), np.stack([P[:-1], Q[1:], Q[:-1]], 1)])


class Bow(Line):
    """a stand whose front bows away from the field between two corners a, b: s is measured along the straight line between them, D(t) how far
    the front lies behind it"""
    def __init__(self, a, b, D, step=3.5):
        a, b = np.asarray(a, float), np.asarray(b, float); L = float(np.hypot(*(b - a))); u = (b - a) / L; n = np.array([-u[1], u[0]]); n = n if n @ (a + b) > 0 else -n
        s = np.linspace(0, L, int(L / step) + 1); super().__init__(a + u * s[:, None] + n * D(s / L)[:, None]); self.S = s; self.L = L; self.e = np.diff(self.P, axis=0) / np.diff(s)[:, None]; self.curved = True; self.step = step; self.a, self.u = a, u

    def un(self, lat, d):
        """the s whose place d behind the front lies lat along the straight line (what a photo square on gives)"""
        from scipy.optimize import brentq
        return float(brentq(lambda s: (self.at(s, d)[[0, 2]] - self.a) @ self.u - lat, -60, self.L + 60))


def uvs(V, mat):
    """texture places in metres over the paint's tile: floors by x, z; walls by along, up"""
    tu, tv = TILE.get(mat, (4.8, 4.8)); n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); L = np.linalg.norm(n, axis=1, keepdims=True); n = n / np.maximum(L, 1e-9)
    t = np.stack([-n[:, 2], 0 * n[:, 0], n[:, 0]], 1); h = np.linalg.norm(t, axis=1, keepdims=True); flat = h[:, 0] < .5; t = t / np.maximum(h, 1e-9)
    w = np.stack([(V * t[:, None]).sum(2) / tu, -V[..., 1] / tv], 2); f = np.stack([V[..., 0] / tu, V[..., 2] / tv], 2); return np.where(flat[:, None, None], f, w)


class Ground:
    @contextlib.contextmanager
    def roof(self):
        """what is built inside goes in a mesh of its own, <stand>_roof: GroundModels keeps those at full detail from afar, where the engine's coarser copies of the
        steel under a shell stand up through it"""
        n = self.node; self.node = n + "_roof"
        try: yield
        finally: self.node = n

    def __init__(self, path):
        self.k = Kit(path); self.seats = {}; self.count = {}; self.node = "polish"

    def add(self, mat, V, col, node=None, plain=None):
        """plain: no panel lines on it (thin bars, tubes): one place of the tile for every corner"""
        V = np.concatenate([np.asarray(v, float).reshape(-1, 3, 3) for v in V]) if isinstance(V, list) else np.asarray(V, float).reshape(-1, 3, 3)
        if not len(V): return
        plain = mat == "ao_steel" if plain is None else plain
        node = node or self.node; self.k.add(mat, V, np.full((len(V), 3, 2), .06) if plain else uvs(V, mat), node, col); self.count[node] = self.count.get(node, 0) + len(V)

    def skin(self, V, to, col):
        """one side of a thin roof, drawn only from the side it faces: the two sides lie 12 cm apart, and in the engine's coarser far copies
        the pale underside came through the top in patches"""
        if not any(m["name"] == "ao_skin" for m in self.k.j["materials"]): self.k.clone("ao_membrane", "ao_skin", doubleSided=False)
        self.add("ao_skin", facing(V, to)[0], col, plain=True)

    def seat(self, col, P, back, right):
        """seats of a colour: the middle of each on the floor, the way their backs and right hands point.
        seat_tmpl.bin is drawn from the front of its row (pan .28-.7 m, back .8 m along its -z), so the frame looks at the field and starts half a metre before the middle"""
        M = np.zeros((len(P), 12)); M[:, [3, 7, 11]] = P - np.asarray(back) * .5; M[:, [0, 4, 8]] = -np.asarray(right); M[:, [1, 5, 9]] = UP; M[:, [2, 6, 10]] = -np.asarray(back); self.seats.setdefault(col, []).append(M)

    def save(self, out):
        self.k.save(os.path.join(out, "adelaide.glb")); n = 0
        for c, m in self.seats.items(): m = np.concatenate(m).astype("<f4"); m.tofile(os.path.join(out, "seats_seat_ao_%s.bin" % c)); n += len(m); print("seats", c, len(m))
        print("seats in all", n); print("new triangles", self.count, sum(self.count.values()))


def plate(poly, O, U, V, W):
    """an outline (2D points or a shapely shape) at O + x U + y V, as thick as the vector W, edges closed"""
    g = poly if hasattr(poly, "geom_type") else Polygon(poly).buffer(0); O, U, V, W = (np.asarray(v, float) for v in (O, U, V, W)); out = []
    for p in (g.geoms if hasattr(g, "geoms") else [g]):
        if p.is_empty or p.area < 1e-6: continue
        T = np.array([np.array(t.exterior.coords)[:3] for t in shapely.constrained_delaunay_triangles(p).geoms]); F = O + T[..., :1] * U + T[..., 1:] * V; out += [F, F[:, ::-1] + W]
        for r in [p.exterior, *p.interiors]:
            c = np.array(r.coords)[:, :2]; A = O + c[:, :1] * U + c[:, 1:] * V; a, b = A[:-1], A[1:]; out += [np.stack([a, b, b + W], 1), np.stack([a, b + W, a + W], 1)]
    return np.concatenate(out)


def sheet(poly, O, U, V):
    """the same outline as one sheet"""
    g = poly if hasattr(poly, "geom_type") else Polygon(poly).buffer(0); O, U, V = (np.asarray(v, float) for v in (O, U, V)); out = []
    for p in (g.geoms if hasattr(g, "geoms") else [g]):
        if p.is_empty or p.area < 1e-6: continue
        T = np.array([np.array(t.exterior.coords)[:3] for t in shapely.constrained_delaunay_triangles(p).geoms]); out.append(O + T[..., :1] * U + T[..., 1:] * V)
    return np.concatenate(out)


def word(text, face="C:/Windows/Fonts/bahnschrift.ttf", weight=None):
    """a word's outline as a shapely shape, 1 high from the baseline to the top of its capitals"""
    from matplotlib.textpath import TextPath
    from matplotlib.font_manager import FontProperties
    f = FontProperties(fname=face) if os.path.exists(face) else FontProperties(family="DejaVu Sans", weight="bold")
    tp = TextPath((0, 0), text, size=100, prop=f); R = [np.array(r) for r in tp.to_polygons() if len(r) >= 3]; P = sorted([Polygon(r).buffer(0) for r in R], key=lambda q: -q.area); out = None
    for i, p in enumerate(P):
        dep = sum(1 for j, q in enumerate(P) if j != i and q.area > p.area and q.contains(p.representative_point())); out = p if out is None else out.difference(p) if dep % 2 else out.union(p)
    x0, y0, x1, y1 = out.bounds; H = Polygon(TextPath((0, 0), "H", size=100, prop=f).to_polygons()[0]).bounds; s = 1 / (H[3] - H[1])
    return shapely.affinity.scale(shapely.affinity.translate(out, -x0, 0), s, s, origin=(0, 0)).simplify(.006)


def sub(iv, cut):
    """intervals iv less the intervals cut"""
    out = [tuple(i) for i in iv]
    for a, b in cut:
        nx = []
        for x, y in out:
            if b <= x or a >= y: nx.append((x, y)); continue
            if a > x: nx.append((x, a))
            if b < y: nx.append((b, y))
        out = nx
    return [(a, b) for a, b in out if b - a > .04]


PITCH = .5          # seats at least this far apart along their row, measured in the row itself; .505-.52 on average in the photos


class Tier:
    """Rows of seats on a Line. Row i: floor at y0 + i*ri from d0 + i*tr back.
    lo, hi: the ends' s at a depth d. aisles: dict(s0, s1 (its s at the first and last row), w, a, b rows, hoops).
    doors: dict(s, w, r0 (landing row), r1 (first row behind the opening), cross ((sa, sb) cleared at the landing row), ...).
    notch: list of (row, sa, sb) cleared."""
    def __init__(self, G, L, d0, y0, n, tr, ri, lo, hi, seat, aisles=(), doors=(), clear=None, tread=(196, 190, 178), rise=(176, 170, 158), step=(206, 198, 184), pitch=.52, first=0, spans=None, jump=None):
        self.__dict__.update(G=G, L=L, d0=d0, y0=y0, n=n, tr=tr, ri=ri, lo=lo, hi=hi, seatc=seat, aisles=list(aisles), doors=list(doors), clear=clear or (lambda i: []), ct=tread, cr=rise, cs=step, pitch=pitch, first=first, spans_=spans, jump=jump or (10 ** 6, 0)); self.fwd, self.edge, self.gap = {}, (.12, .12), .03          # rows set forward of a wall behind them; how far the seats keep from the ends and the aisles

    def d(self, i): return self.d0 + i * self.tr
    def y(self, i): return self.y0 + i * self.ri + (self.jump[1] if i >= self.jump[0] else 0)

    def span(self, i):
        d = self.d(i) + self.tr / 2; return self.lo(d), self.hi(d)

    def spans(self, i):
        """the row's pieces from end to end (a back edge that is not straight cuts the top rows)"""
        return self.spans_(i) if self.spans_ else [self.span(i)]

    def holes(self, i):
        return [(q["s"] - q["w"] / 2, q["s"] + q["w"] / 2) for q in self.doors if q["r0"] <= i < q["r1"]] + [c[:2] for c in self.clear(i) if len(c) < 3]

    def way(self, i):
        """aisles crossing row i: (sa, sb, dict)"""
        out = []
        for a in self.aisles:
            if a.get("a", 0) <= i < a.get("b", self.n):
                f = i / max(self.n - 1, 1); s = a["s0"] + (a["s1"] - a["s0"]) * f
                if any(c[0] < s < c[1] for c in self.clear(i) if len(c) < 3): continue
                out.append((s - a["w"] / 2, s + a["w"] / 2, a))
        return out

    def floors(self):
        L, G = self.L, self.G; T, R, S = [], [], []
        for i in range(self.first, self.n):
            iv = sub(self.spans(i), self.holes(i)); d, y = self.d(i), self.y(i)
            for a, b in iv: T.append(L.strip(a, b, d, y, d + self.tr, y))
            if i > self.first:
                lv = sub(self.spans(i), self.holes(i)); up = sub(lv, [h for h in self.holes(i - 1) if h not in self.holes(i)] if i in [q["r1"] for q in self.doors] else [])
                for a, b in up: R.append(L.strip(a, b, d, self.y(i - 1), d, y))
            if i < self.n - 1:
                for a, b, q in self.way(i):
                    if i + 1 >= q.get("b", self.n): continue
                    up_ = self.y(i + 1) - y; k = q.get("sub", 2) + (up_ > self.ri + .1) * 2
                    for m in range(1, k):
                        dd = d + self.tr * m / k; yy = y + up_ * m / k
                        S += [L.strip(a, b, dd, yy - up_ / k, dd, yy), L.strip(a, b, dd, yy, d + self.tr, yy)]
        for m, V in ((self.ct, T), (self.cr, R), (self.cs, S)):
            if V: G.add("ao_paint", np.concatenate(V), m)
        return self

    def sit(self, rows=None, col=None, keep=None):
        """seats in every row between the aisles and doors"""
        P, B, X = [], [], []
        for i in range(self.first, self.n):
            if rows and not rows(i): continue
            hol = [(a - .12, b + .12) for a, b in self.holes(i)] + [(a - self.gap, b + self.gap) for a, b, _ in self.way(i)] + [q["cross"] for q in self.doors if q["r0"] == i and "cross" in q] + [c[:2] for c in self.clear(i) if len(c) > 2]
            d = self.d(i) + self.tr - .36 - self.fwd.get(i, .05 if i + 1 == self.jump[0] else 0)
            for a, b in sub([(a0 + self.edge[0], b0 - self.edge[1]) for a0, b0 in (self.spans_(i, .97) if self.spans_ else self.spans(i))], hol):
                u = np.linspace(a, b, max(2, int((b - a) / .25) + 1)); q = self.L.at(u, d)[:, [0, 2]]; c = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]; m = int(c[-1] / PITCH + .02)
                if m < 2: continue
                s = np.interp((np.arange(m) + .5) * c[-1] / m if c[-1] / m < PITCH * 1.12 else c[-1] / 2 + (np.arange(m) - (m - 1) / 2) * PITCH, c, u)
                p = self.L.at(s, d, self.y(i)); n = self.L.nrm(s); t = np.stack([-n[:, 2], 0 * n[:, 0], n[:, 0]], 1); P.append(p); B.append(n); X.append(-t if np.linalg.det(np.stack([t[0], UP, n[0]], 1)) < 0 else t)
        P, B, X = np.concatenate(P), np.concatenate(B), np.concatenate(X); k = np.ones(len(P), bool) if keep is None else keep(P); self.G.seat(col or self.seatc, P[k], B[k], X[k]); return self

    def rail(self, s, r0, r1, col=(48, 50, 54), h=.95):
        """a dark hoop at each row beside an aisle"""
        L = self.L; V = []
        for i in range(r0, r1):
            ss = s(i); d, y = self.d(i) + .08, self.y(i); a, b = L.at(ss, d, y), L.at(ss, d + self.tr * .8, y + self.ri * .4); top = UP * h
            V += [beam(a, a + top, .045), beam(a + top, b + top, .045)]
        self.G.add("ao_steel", np.concatenate(V), col)

    def hoops(self, every=1, col=(44, 46, 50), run=.55):
        for a in self.aisles:
            if not a.get("hoops", True): continue
            f = lambda i, k, a=a: a["s0"] + (a["s1"] - a["s0"]) * i / max(self.n - 1, 1) + k * a["w"] / 2
            r0, r1 = a.get("a", 0) + 1, min(a.get("b", self.n), self.n) - 1
            for k in a.get("side", (-1,)):
                V = []
                for i in range(r0, r1, every):
                    if any(c[0] < f(i, 0) < c[1] for e in (i, i + int(run)) for c in self.clear(e) if len(c) < 3): continue
                    p = self.L.at(f(i, k), self.d(i) + .1, self.y(i)); q = self.L.at(f(i, k), self.d(i) + .1 + self.tr * run, self.y(i + int(run))); t = p[1] + .92; o = q * [1, 0, 1] + UP * (q[1] + .92); V += [beam(p, p + UP * .92, .045), beam(p + UP * .92, o, .045), beam(q, o, .045)]
                if not V: continue
                self.G.add("ao_steel", np.concatenate(V), col)
        return self

    def door(self, q, wall=(206, 197, 176), screen=(24, 42, 128), frame=(226, 218, 200), deep=4.0, dark=(74, 71, 68), cap=True):
        """a doorway cut in the rake: a landing, thick cheek walls falling from over the opening to the front, the opening with its board over it, the way in behind.
        q: s, w, r0 landing row, r1 first row over the opening, drop (landing below row r0's floor), head (clear height), board (its height)"""
        L, G = self.L, self.G; a, b = q["s"] - q["w"] / 2, q["s"] + q["w"] / 2; r0, r1 = q["r0"], q["r1"]; df, db = self.d(r0), self.d(r1); yf, yt = self.y(r0) - q.get("drop", 0), self.y(r1); head = q.get("head", 2.05); hs = q.get("board", 1.1)
        G.add("ao_paint", L.strip(a, b, df, yf, db + deep, yf), (150, 146, 138)); ytop = max(yt + .15, yf + head + hs); th = q.get("th", .28); yh = yf + head + .1; yc = min(yh, self.y(r1 + 1) - .08); dc = self.d(r1 + 1) - .02
        if q.get("drop"): G.add("ao_paint", L.strip(a, b, df, yf - .3, df, yf), wall)
        for s, k in ((a, -1), (b, 1)):
            O = L.at(s, 0, 0); U = L.at(s, 1, 0) - O; W = L.at(s + k * th, 0, 0) - O; y0 = min(yf, self.y(r0)); lo = yf + q.get("cheek", .95)
            G.add("ao_paint", plate([(df, y0 - .1), (db + .1, y0 - .1), (db + .1, ytop), (db - .25, ytop), (df, lo)], O, U, UP, W), wall)
            G.add("ao_paint", plate([(db + .1, yf), (db + deep, yf), (db + deep, yc), (dc, yc), (dc, yh), (db + .1, yh)], O, U, UP, W), dark)
        O = L.at(a, db, 0); U = L.at(b, db, 0) - O; w = np.linalg.norm(U); U = U / w; N = L.nrm(q["s"])
        G.add("ao_paint", plate([(0, yf + head), (w, yf + head), (w, ytop), (0, ytop)], O - N * .1, U, UP, N * .2), frame)
        G.add("ao_paint", [L.strip(a, b, db + .1, yf + head, dc, yf + head), L.strip(a, b, dc, yc - .1, dc, yf + head), L.strip(a, b, dc, yc - .1, db + deep, yc - .1)] if yc < yh else L.strip(a, b, db + .1, yf + head, db + deep, yf + head), dark)
        if cap: G.add("ao_paint", plate([(-th, 0), (w + th, 0), (w + th, .1), (w / 2, .22), (-th, .1)], O - N * .35 + UP * ytop, U, UP, N * .55), frame)
        G.add("ao_led", plate([(.1, yf + head + .06), (w - .1, yf + head + .06), (w - .1, yf + head + hs - .08), (.1, yf + head + hs - .08)], O - N * .2, U, UP, N * .1), screen)
        return self

    def build(self):
        self.floors().sit()
        for q in self.doors: self.door(q, **q.get("look", {}))
        return self.hoops()

    def cheek(self, side, r0=0, r1=None, up=1.05, down=.75, th=.3, col=(206, 197, 176), rail=True, mat=None, foot=None):
        """the sloping wall at an end of the tier (side -1 the left end, 1 the right)"""
        r1 = self.n if r1 is None else r1; f = self.lo if side < 0 else self.hi; d0, d1 = self.d(r0), self.d(r1); y0, y1 = self.y(r0), self.y(r1 - 1) + self.ri
        O = self.L.at(f(d0), d0, 0); E = self.L.at(f(d1), d1, 0); U = E - O; W = self.L.at(f(d0) + side * th, d0, 0) - O
        low = [(0, y0 - down)] if foot is None else [(0, foot), ((foot - y0 + down) / (y1 - y0), foot)]
        self.G.add("ao_paint", plate(low + [(1, y1 - down), (1, y1 + up), (0, y0 + up)], O, U, UP, W), col, plain=True if mat is None else None) if mat is None else self.G.add(mat, plate([(0, y0 - down), (1, y1 - down), (1, y1 + up), (0, y0 + up)], O, U, UP, W), col); return self

    def frontrail(self, a, b, h=1.0, glass=True, d=.06, every=1.5):
        """the balustrade before the first row"""
        L, G = self.L, self.G; y = self.y(self.first); dd = self.d(self.first) + d; n = max(2, int((b - a) / every) + 1); S = np.linspace(a, b, n); P = L.at(S, dd, y)
        if glass: clear(G, L.strip(a, b, dd, y, dd, y + h - .08))
        G.add("ao_steel", [beam(p, q, .05) for p, q in zip(P[:-1] + UP * h, P[1:] + UP * h)] + [beam(p, p + UP * h, .035 if glass else .045) for p in P], (150, 154, 156)); return self


def clear(G, V):
    """see-through glass (balustrades): a paint of its own, throwing no shadow"""
    G.add("ao_clear", V, (214, 226, 226), node="nocast_clear", plain=True)


def wall(G, L, a, b, d, y0, y1, th=.3, col=(206, 198, 182), mat="ao_paint", caps=True):
    """a wall or band along the line: its face at d, th thick behind"""
    V = [L.strip(a, b, d, y0, d, y1), L.strip(a, b, d, y1, d + th, y1), L.strip(a, b, d + th, y1, d + th, y0), L.strip(a, b, d + th, y0, d, y0)]
    if caps: V += [quad(L.at(s, d, y0), L.at(s, d + th, y0), L.at(s, d + th, y1), L.at(s, d, y1)) for s in (a, b)]
    G.add(mat, V, col, plain=mat == "ao_paint" or None)


def letters(G, L, text, s0, s1, y0, h, d, col=(52, 54, 54), th=.07, face="C:/Windows/Fonts/segoeuib.ttf"):
    """raised letters on a band, from s0 to s1 along the line, h high, each letter flat on the curve"""
    g = word(text, face); x0, _, x1, _ = g.bounds; f = (s1 - s0) / (x1 - x0)
    for p in (g.geoms if hasattr(g, "geoms") else [g]):
        a, _, b, _ = p.bounds; m = (a + b) / 2; s = s0 + (m - x0) * f; O = L.at(s, d, y0); N = L.nrm(s); U = L.at(s + .5, d) - L.at(s - .5, d); U = U / np.linalg.norm(U)
        G.add("ao_paint", plate(shapely.affinity.translate(p, -m, 0), O - U * 0, U * f, UP * h, -N * th), col, plain=True)


# ------------------------------------------------------------------------------------------------ roof
def grid(P):
    """a net of points (m, n, 3) as triangles"""
    a, b, c, d = P[:-1, :-1], P[1:, :-1], P[1:, 1:], P[:-1, 1:]; return np.concatenate([np.stack([a, b, c], 2).reshape(-1, 3, 3), np.stack([a, c, d], 2).reshape(-1, 3, 3)])


def arc(t): return 4 * t * (1 - t)


# What the roofs are painted. A sunlit crest films at 2.3 times its paint (26 Dec film), so a paint of 240 burnt out to 255 with every rib gone; these film at the photos' sunlit
# tones: west (221, 220, 212), east (226, 222, 212), Riverbank (242, 238, 229) in sweetlime_2024, 191-226 under cloud in chappell_2026 and afl45_2025.
CLOTH, RIVER, SEAM = (177, 180, 185), (173, 176, 182), .32


def facing(V, to, *more):
    """triangles turned to face `to` (the same triangles moved the way they should look), and what goes with their corners"""
    bad = (np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]) * (to - V).mean(1)).sum(1) < 0; out = []
    for x in (V, *more): x = x.copy(); x[bad] = x[bad][:, ::-1]; out.append(x)
    return out


def seams(n=8, px=32):
    """a sheet roof's standing seams as a tile, n seams high, a pixel a centimetre: the soft shade beside the seam, faint as in the photo (a hard line crawls in rings from across the ground)"""
    import io; from PIL import Image
    p = np.ones(px); p[px // 2 - 4:px // 2 + 4] = (.97, .92, .87, .84, .84, .88, .93, .97); a = np.tile(p, n); a = np.where(a <= .0031308, a * 12.92, 1.055 * a ** (1 / 2.4) - .055) * 238; b = io.BytesIO(); Image.fromarray(np.repeat(np.repeat(a.round().astype("u1")[:, None], 8, 1)[..., None], 3, 2)).save(b, "PNG"); return b.getvalue()


class Shell:
    """A white shell over a net of steel tubes. f(u, v) gives its places, u along the front 0..1, v from the front back 0..1."""
    def __init__(self, G, f, white=CLOTH, under=(226, 222, 212), steel=(214, 207, 192)):
        self.G, self.f, self.white, self.under, self.steel = G, f, white, under, steel

    def nrm(self, u, v, e=1e-3):
        u, v = np.broadcast_arrays(np.asarray(u, float), np.asarray(v, float)); a = self.f(np.clip(u + e, 0, 1), v) - self.f(np.clip(u - e, 0, 1), v); b = self.f(u, v + e) - self.f(u, v - e); n = np.cross(a, b); n = n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)
        return np.where(n[..., 1:2] < 0, -n, n)

    def sheet(self, nu, nv, th=.12, lip=.95):
        """a steel sheet roof: smooth, its standing seams SEAM apart running the long way, the folded edge of the front lip without them"""
        v = np.linspace(0, 1, 400); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(self.f(0 * v + .5, v), axis=0), axis=1))]; V = np.r_[0, np.linspace(np.interp(lip, d, v), 1, nv)]
        u, w = np.meshgrid(np.linspace(0, 1, nu + 1), V, indexing="ij"); P = self.f(u, w); N = self.nrm(np.clip(u, 1e-3, 1 - 1e-3), w); t = np.interp(w, v, np.maximum(d - lip, 0)) / SEAM / 8; q = np.stack([u * 0, t, t * 0], -1)
        if not any(m["name"] == "ao_sheet" for m in self.G.k.j["materials"]): self.G.k.paint("ao_sheet", (255, 255, 255), rough=.9, tex=seams()); self.G.k.j["materials"][-1]["doubleSided"] = False
        V, t = facing(grid(P), grid(P + N), grid(q)); self.G.k.add("ao_sheet", V, t[..., :2], self.G.node, self.white); self.G.count[self.G.node] = self.G.count.get(self.G.node, 0) + 2 * nu * nv; self.hem(P, P - N * th, N)

    def fabric(self, nu, nv, v0=0., v1=1., th=.12, puff=0.0, ribs=1):
        """puff: how far the cloth stands up between its ribs"""
        u, v = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(v0, v1, nv + 1), indexing="ij"); P = self.f(u, v); N = self.nrm(np.clip(u, 1e-3, 1 - 1e-3), v); top = P + N * (puff * np.abs(np.sin(np.pi * u * ribs)) * np.clip(np.sin(np.pi * np.clip((v - v0) / (v1 - v0), 0, 1)) * 2, 0, 1))[..., None]
        self.G.skin(grid(top), grid(top + N), self.white); self.hem(top, P - N * th, N)

    def hem(self, top, low, N):
        """the underside and the edges"""
        self.G.skin(grid(low), grid(low - N), self.under)
        for q, w in ((top[0], low[0]), (top[-1], low[-1]), (top[:, 0], low[:, 0]), (top[:, -1], low[:, -1])): self.G.add("ao_membrane", grid(np.stack([q, w], 0)), self.white, plain=True)

    def line(self, U, V, r, off=.32, n=6, col=None):
        """a tube under the shell through the net places (U, V)"""
        U, V = np.asarray(U, float), np.asarray(V, float); P = self.f(U, V) - self.nrm(np.clip(U, 2e-3, 1 - 2e-3), V) * off; self.G.add("ao_steel", pipe(P, r, n), col or self.steel)

    def net(self, nu, nv, r=.1, rt=None, off=.32, v0=0., v1=1., seg=1.0, hoop=True, dens=None, col=None):
        """a net of triangles: two families of slanting lines (half a cell sideways a row) and one along the rows"""
        g = dens or (lambda u: u)
        for k in (-1, 1):
            for i in range(-nv, nu + nv + 1):
                t = np.linspace(0, nv, int(nv * 2 * seg) + 1); u = (i + k * t / 2) / nu; m = (u > -1e-6) & (u < 1 + 1e-6)
                if m.sum() < 2: continue
                self.line(np.clip(g(np.clip(u[m], 0, 1)), 0, 1), v0 + (v1 - v0) * t[m] / nv, r, off, col=col)
        if hoop:
            for j in range(1, nv):
                u = np.linspace(0, 1, 2 * nu + 1); self.line(g(u), np.full(len(u), v0 + (v1 - v0) * j / nv), rt or r * .75, off, col=col)
