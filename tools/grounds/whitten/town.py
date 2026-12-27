"""The streets round an old ground, built from a list of what an old photo shows (used by polish.py at Whitten Oval, Windy Hill, Moorabbin).

    t = Town(kit, region, height)     kit: the open backdrop glb; region: shapely polygon (x, z); height(x, z) -> the new ground's y
    t.cut()                           today's land, roads, houses and cars inside the region go; the land is cut along its edge
    t.lay(polygon, "asphalt", ...)    a surface; later ones lie on earlier ones; t.pour() writes them
    t.house(...) t.shed(...) t.car(...) t.pole(...) t.palm(...) t.ribbon(...)   things, in model metres
"""
import numpy as np, shapely, cv2, io
from shapely.geometry import Polygon, LineString, Point, box as sbox
from shapely import affinity
from shapely.ops import unary_union
from PIL import Image
from scipy.interpolate import LinearNDInterpolator, NearestNDInterpolator
from glbkit import quad, box, beam, tube

LAND = ("ground", "road_asphalt", "road_kerb", "road_line", "bridge", "carparks", "carparks_plain", "plaza", "car_paint", "oval_line", "oval_post", "pool_")
BUILT = ("facade_", "roof_", "clad_block", "flash_block")


def noise(n, scale, seed):
    """n x n tiling noise, 0 mean, unit spread, features about `scale` pixels."""
    f = np.fft.fft2(np.random.default_rng(seed).normal(size=(n, n))); k = np.hypot(*np.meshgrid(np.fft.fftfreq(n), np.fft.fftfreq(n)))
    a = np.real(np.fft.ifft2(f * np.exp(-(k * scale) ** 2 * 6))); return (a - a.mean()) / a.std()


def tile(kind, n=512):
    """A pale tile the surfaces' colours multiply: hard (asphalt, concrete: 6 m) or soft (grass, dirt: 12 m)."""
    a = .86 + .035 * noise(n, 1.2, 1) + .03 * noise(n, 24, 2) + .03 * noise(n, 90, 3) if kind == "hard" else .80 + .06 * noise(n, 1.5, 4) + .07 * noise(n, 9, 5) + .07 * noise(n, 60, 6)
    a = np.clip(a, .3, 1) * 255; b = io.BytesIO(); Image.fromarray(np.repeat(a[..., None], 3, 2).astype("u1")).save(b, "PNG"); return b.getvalue()


class Town:
    def __init__(s, kit, region, height, hole=None):
        s.k, s.region, s.h = kit, region, height; s.layers = []; s.hole = hole; s.trees = []; s.n = {}
        kit.paint("street_hard", (255, 255, 255), rough=.95, tex=tile("hard")); kit.paint("street_soft", (255, 255, 255), rough=1.0, tex=tile("soft")); kit.paint("street_things", (255, 255, 255), rough=.8)

    # ------------------------------------------------------------------ what goes
    def cut(s, region=None, land=True):
        R = region or s.region; shapely.prepare(R); k = s.k; gone = 0
        P = [p for p in k.prims if p.mat.startswith(BUILT)]
        # whole buildings go or stay: a 1 m raster of all of them, each blob judged by where most of it lies
        x0, z0, x1, z1 = [int(v) for v in (R.bounds[0] - 80, R.bounds[1] - 80, R.bounds[2] + 80, R.bounds[3] + 80)]; m = np.zeros((z1 - z0, x1 - x0), "u1")
        for p in P:
            c = p.V.mean(1); g = p.keep & (c[:, 0] > x0) & (c[:, 0] < x1) & (c[:, 2] > z0) & (c[:, 2] < z1)
            for v in p.V[g][:, :, [0, 2]]: cv2.fillConvexPoly(m, np.round(v - [x0, z0]).astype(int), 1)
        n, lab = cv2.connectedComponents(m); yy, xx = np.nonzero(lab); ins = shapely.contains_xy(R, xx + x0 + .5, yy + z0 + .5); l = lab[yy, xx]
        go = np.bincount(l, ins, n) > .5 * np.bincount(l, minlength=n)
        for p in P:
            c = p.V.mean(1); a, b = np.round(c[:, 0] - x0).astype(int), np.round(c[:, 2] - z0).astype(int); g = (a >= 0) & (b >= 0) & (a < x1 - x0) & (b < z1 - z0)
            d = np.zeros(len(c), bool); d[g] = go[lab[b[g], a[g]]] & (lab[b[g], a[g]] > 0); d |= shapely.contains_xy(R, c[:, 0], c[:, 2]) & g & ~(lab[np.clip(b, 0, z1 - z0 - 1), np.clip(a, 0, x1 - x0 - 1)] > 0); p.keep &= ~d; gone += int(d.sum())
        for p in k.prims:
            if not p.mat.startswith(LAND): continue
            c = p.V[:, :, [0, 2]]; inn = shapely.contains_xy(R, c[..., 0], c[..., 1]); mid = shapely.contains_xy(R, c[..., 0].mean(1), c[..., 1].mean(1))
            if p.mat not in ("ground", "road_asphalt"): g = p.keep & mid; p.keep &= ~g; gone += int(g.sum()); continue
            if p.mat == "ground" and not land: continue
            tri = shapely.polygons(c); hit = p.keep & shapely.intersects(tri, R); whole = hit & inn.all(1); p.keep &= ~whole; gone += int(whole.sum()); edge = np.flatnonzero(hit & ~whole)
            if not len(edge): continue
            UV = k.acc(p.src["attributes"]["TEXCOORD_0"])[p.T].astype(float); V2 = []; U2 = []
            for i in edge:
                d = tri[i].difference(R)
                if d.is_empty: continue
                M = np.linalg.pinv(np.vstack([c[i].T, np.ones(3)]))
                for q in shapely.constrained_delaunay_triangles(d).geoms:
                    if q.area < 1e-4: continue
                    e = np.array(q.exterior.coords)[:3]; w = np.c_[e, np.ones(3)] @ M.T; v = w @ p.V[i]
                    if np.cross(v[1] - v[0], v[2] - v[0])[1] < 0: v, w = v[::-1], w[::-1]
                    V2.append(v); U2.append(w @ UV[i])
            p.keep[edge] = False
            if V2: k.add(p.mat, np.array(V2), uv=np.array(U2), node="cut_" + p.mat, col=(255, 255, 255) if "COLOR_0" in p.src["attributes"] else None)
        print("cut", gone)

    # ------------------------------------------------------------------ surfaces
    def lay(s, poly, col, soft=False, lift=0.0):
        s.layers.append([poly.buffer(0), col, soft, lift])

    def pour(s, cell=8.0):
        top = None; out = []
        for poly, col, soft, lift in s.layers[::-1]:
            q = poly.intersection(s.region)
            if s.hole is not None: q = q.difference(s.hole)
            if top is not None: q = q.difference(top)
            top = poly if top is None else top.union(poly); out.append((q, col, soft, lift))
        for q, col, soft, lift in out:
            if q.is_empty: continue
            x0, z0, x1, z1 = q.bounds; X, Z = np.meshgrid(np.arange(np.floor(x0 / cell), np.ceil(x1 / cell)) * cell, np.arange(np.floor(z0 / cell), np.ceil(z1 / cell)) * cell)
            B = shapely.box(X.ravel(), Z.ravel(), X.ravel() + cell, Z.ravel() + cell); shapely.prepare(q); B = B[shapely.intersects(q, B)]; I = shapely.intersection(q, B); T = []
            for g in I:
                if g.is_empty or g.area < 1e-4: continue
                for t in shapely.get_parts(shapely.constrained_delaunay_triangles(g)):
                    if t.area > 1e-4: T.append(np.array(t.exterior.coords)[:3])
            if not T: continue
            T = np.array(T); V = np.stack([T[..., 0], s.h(T[..., 0], T[..., 1]) + lift, T[..., 1]], -1); f = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])[:, 1] < 0; V[f] = V[f][:, ::-1]
            s.k.add("street_soft" if soft else "street_hard", V, uv=V[..., [0, 2]] / (12.0 if soft else 6.0), node="street", col=col)

    def put(s, V, col, mat="street_things", uv=None, node="street"):
        V = np.asarray(V, float).reshape(-1, 3, 3); s.k.add(mat, V, uv=uv, node=node, col=col); s.n[mat] = s.n.get(mat, 0) + len(V)

    # ------------------------------------------------------------------ things
    def rect(s, q):
        """The rectangle nearest a picked corner list: middle, half length along u, half width along v, u, v."""
        r = cv2.minAreaRect(np.asarray(q, "f4")); c, (a, b), t = r; t = np.radians(t); u = np.array([np.cos(t), np.sin(t)]); v = np.array([-u[1], u[0]])
        return (np.array(c), a / 2, b / 2, u, v) if a >= b else (np.array(c), b / 2, a / 2, v, -u)

    def walls(s, C, y0, y1, col, windows=True, mat="facade_house_v0", storey=3.2):
        """Walls round the corners C (n, 2); with windows they wear the surroundings' own window picture (3.6 m a window, `storey` a floor)."""
        n = len(C); C = np.asarray(C); C = C[::-1] if sum(C[i - 1][0] * C[i][1] - C[i][0] * C[i - 1][1] for i in range(n)) > 0 else C     # faces outward
        for i in range(n):
            p, q = C[i], C[(i + 1) % n]; L = np.linalg.norm(q - p); V = quad((p[0], y0 - 1, p[1]), (q[0], y0 - 1, q[1]), (q[0], y1, q[1]), (p[0], y1, p[1]))
            if windows:
                k = max(1, round(L / 3.6)); uv = np.array([[[0, 1 + 1 / storey], [k, 1 + 1 / storey], [k, 1 - (y1 - y0) / storey]], [[0, 1 + 1 / storey], [k, 1 - (y1 - y0) / storey], [0, 1 - (y1 - y0) / storey]]]); s.put(V, col, mat, uv)
            else: s.put(V, col)

    def house(s, q, roof=(150, 60, 48), wall=(196, 184, 164), kind="hip", h=3.1, rise=None, tile=True, over=.45, y=None, windows=True, chimney=True):
        """q: picked eave corners (x, z). kind hip | gable | flat | skillion."""
        c, a, b, u, v = s.rect(q); y0 = float(np.min(s.h(*(np.array([c + i * a * u + j * b * v for i in (-1, 1) for j in (-1, 1)]).T)))) if y is None else y
        top = y0 + h; rise = min(2.4, b * .55) if rise is None else rise; w = [c + i * (a - over) * u + j * (b - over) * v for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; s.walls(w, y0, top, wall, windows, storey=3.1)
        P = lambda i, j, yy: np.array([*(c + i * u + j * v)[[0]], yy, (c + i * u + j * v)[1]]); m = "roof_house_tile" if tile else "roof_house_metal"

        def face(pts):
            pts = np.array(pts); e = pts[1] - pts[0]; e /= np.linalg.norm(e); n = np.cross(e, pts[2] - pts[0]); n /= np.linalg.norm(n); g = np.cross(n, e); uv = np.stack([(pts - pts[0]) @ e, -(pts - pts[0]) @ g], 1) / 3
            if not tile: uv = uv[:, ::-1]
            if n[1] < 0: pts, uv = pts[::-1], uv[::-1]
            T = [(0, i, i + 1) for i in range(1, len(pts) - 1)]; s.put(np.array([pts[list(t)] for t in T]), roof, m, np.array([uv[list(t)] for t in T]))
        A, B, C, D = P(-a, -b, top), P(a, -b, top), P(a, b, top), P(-a, b, top)
        if kind == "hip": r = max(a - b, 0); R0, R1 = P(-r, 0, top + rise), P(r, 0, top + rise); face([A, B, R1, R0]); face([C, D, R0, R1]); face([B, C, R1]); face([D, A, R0])
        elif kind == "gable":
            R0, R1 = P(-a, 0, top + rise), P(a, 0, top + rise); face([A, B, R1, R0]); face([C, D, R0, R1])
            for i in (-1, 1): s.put([[P(i * (a - over), -b + over, top - .1), P(i * (a - over), b - over, top - .1), P(i * (a - over), 0, top + rise - .1)]], wall)
        elif kind == "skillion": face([A, B, C + [0, rise, 0], D + [0, rise, 0]]); s.put(np.concatenate([quad(w3(w[i], top), w3(w[(i + 1) % 4], top), w3(w[(i + 1) % 4], top + (rise * .9 if i in (1, 2) else 0)), w3(w[i], top + (rise * .9 if i in (2, 3) else 0))) for i in (1, 2, 3)]), wall)
        else:
            face([A, B, C, D]); s.put(np.concatenate([quad(p - [0, .25, 0], r - [0, .25, 0], r, p) for p, r in ((A, B), (B, C), (C, D), (D, A))]), roof)
        if chimney and kind in ("hip", "gable") and a > 4: s.put(box(P(a * .25, b * .35, top + rise * .75), (.35, 0, 0), (0, .9, 0), (0, 0, .35)), (140, 84, 66))

    def shed(s, q, h=5.0, roof=(205, 206, 202), wall=(190, 184, 172), bays=1, rise=1.3, windows=False, y=None):
        """A factory or shed: the picked rectangle split across its width into `bays` gables."""
        c, a, b, u, v = s.rect(q); w = 2 * b / bays
        for i in range(bays):
            m = c + (-b + (i + .5) * w) * v; s.house([m + p * a * u + r * w / 2 * v for p, r in ((-1, -1), (1, -1), (1, 1), (-1, 1))], roof, wall, "gable", h, rise, False, .05, y, windows, False)

    def car(s, x, z, ang, col, y=None):
        y = float(s.h(x, z)) if y is None else y; u = np.array([np.cos(ang), 0, np.sin(ang)]); v = np.array([-u[2], 0, u[0]]); c = np.array([x, y, z])
        s.put(box(c + [0, .58, 0], u * 2.15, (0, .33, 0), v * .85), col); lo = [c + [0, .91, 0] + i * u + j * v for i, j in ((-1.25, -.8), (.95, -.8), (.95, .8), (-1.25, .8))]; hi = [c + [0, 1.42, 0] + i * u + j * v for i, j in ((-.85, -.66), (.35, -.66), (.35, .66), (-.85, .66))]
        s.put(quad(*hi), col); s.put(np.concatenate([quad(lo[i], lo[(i + 1) % 4], hi[(i + 1) % 4], hi[i]) for i in range(4)]), (38, 44, 50))
        s.put(np.concatenate([box(c + [0, .3, 0] + i * u + j * v, u * .32, (0, .3, 0), v * .1) for i in (-1.35, 1.35) for j in (-.8, .8)]), (26, 26, 27))

    def pole(s, x, z, h, r=.11, arm=None, col=(168, 170, 168), y=None):
        """A pole; arm (dx, dz): a street light's bent arm that way."""
        y = float(s.h(x, z)) if y is None else y; s.put(tube((x, y, z), (x, y + h, z), r, r * .6, 6), col)
        for d in ([] if arm is None else arm if hasattr(arm[0], "__len__") else [arm]): e = np.array([x + d[0], y + h + .45, z + d[1]]); s.put(beam((x, y + h, z), e, .09), col); s.put(box(e, (.35, 0, 0), (0, .07, 0), (0, 0, .2)), (205, 205, 200))

    def wires(s, pts, h=9.5):
        for x, z in pts:
            y = float(s.h(x, z)); s.put(tube((x, y, z), (x, y + h, z), .15, .1, 6), (112, 98, 84)); s.put(box((x, y + h - .5, z), (1.1, 0, 0), (0, .06, 0), (0, 0, .06)), (112, 98, 84)); s.put(box((x, y + h - 1.3, z), (.9, 0, 0), (0, .06, 0), (0, 0, .06)), (112, 98, 84))

    def palm(s, x, z, h=6.0, seed=0):
        """A Canary Island date palm: thick trunk, a round head of arching fronds."""
        g = np.random.default_rng(seed); y = float(s.h(x, z)); s.put(tube((x, y - .3, z), (x, y + h, z), .48, .4, 8), (112, 94, 76)); o = np.array([x, y + h, z]); T = []; C = []
        for i in range(46):
            t = i * 2.39996; e = np.radians(78 - 105 * i / 45 + g.uniform(-6, 6)); L = g.uniform(3.4, 4.2); d = np.array([np.cos(t), 0, np.sin(t)]); w = np.array([-d[2], 0, d[0]]); p = o.copy(); q = []
            for k in range(6): q.append((p.copy(), .42 * np.sin(np.pi * (.12 + .84 * k / 5)))); p = p + (d * np.cos(e) + np.array([0, np.sin(e), 0])) * L / 5; e -= .27
            for (a, wa), (b, wb) in zip(q, q[1:]): dr = np.array([0, -.35, 0]); T += [quad(a, b, b + w * wb + dr * wb, a + w * wa + dr * wa), quad(a, a - w * wa + dr * wa, b - w * wb + dr * wb, b)]
        s.put(np.concatenate(T), (74, 86, 48))

    def fence(s, P, h, col, solid=True, step=3.0, y=None):
        P = resample(P, step); Y = s.h(P[:, 0], P[:, 1]) if y is None else np.full(len(P), y)
        for i in range(len(P) - 1):
            a, b = w3(P[i], Y[i]), w3(P[i + 1], Y[i + 1])
            if solid: s.put(quad(a, b, b + [0, h, 0], a + [0, h, 0]), col)
        for p, y_ in zip(P, Y): s.put(beam((p[0], y_, p[1]), (p[0], y_ + h + .05, p[1]), .07), (118, 122, 118))

    def tree(s, x, z, h, r, y=None): s.trees.append((x, float(s.h(x, z)) if y is None else y, z, h, r, .3))

    def ribbon(s, C, w, deck=None, col=(112, 111, 113), parapet=.9, skirt=None, side=(176, 172, 162), thick=1.3, median=False, lanes=(), dash=(3, 9), piers=()):
        """A road on its own deck: C (n, 3) middle line x, y, z; w its width (a number or one a point); skirt(i) True: solid walls down to the ground there."""
        C = np.asarray(C, float); w = np.broadcast_to(np.asarray(w, float), (len(C),)); d = np.gradient(C[:, [0, 2]], axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; n = np.stack([-d[:, 1], d[:, 0]], 1); at = lambda i, off, up=0.0: np.array([C[i, 0] + n[i, 0] * off, C[i, 1] + up, C[i, 2] + n[i, 1] * off]); S = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C[:, [0, 2]], axis=0), axis=1))]
        for i in range(len(C) - 1):
            a, b = w[i] / 2, w[i + 1] / 2; q = quad(at(i, -a), at(i + 1, -b), at(i + 1, b), at(i, a)); s.put(q if np.cross(q[0][1] - q[0][0], q[0][2] - q[0][0])[1] > 0 else q[:, ::-1], col, "street_hard", q[..., [0, 2]] / 6.0)
            for g in (-1, 1):
                lo = [min(C[j, 1] - thick, float(s.h(*at(j, g * w[j] / 2)[[0, 2]])) - .3) if skirt and skirt(j) else C[j, 1] - thick for j in (i, i + 1)]; e = [at(i, g * (a + .3)), at(i + 1, g * (b + .3))]
                s.put(quad([e[0][0], lo[0], e[0][2]], [e[1][0], lo[1], e[1][2]], e[1] + [0, parapet, 0], e[0] + [0, parapet, 0]), side)
                if parapet: s.put(np.concatenate([quad(e[0] + [0, parapet, 0], e[1] + [0, parapet, 0], at(i + 1, g * b, parapet), at(i, g * a, parapet)), quad(at(i, g * a), at(i + 1, g * b), at(i + 1, g * b, parapet), at(i, g * a, parapet))]), side)
            if not (skirt and skirt(i)): s.put(quad(at(i, a, -thick), at(i + 1, b, -thick), at(i + 1, -b, -thick), at(i, -a, -thick)), (120, 118, 112))
            if median: s.put(np.concatenate([quad(at(i, -.3), at(i + 1, -.3), at(i + 1, -.12, .8), at(i, -.12, .8)), quad(at(i, -.12, .8), at(i + 1, -.12, .8), at(i + 1, .12, .8), at(i, .12, .8)), quad(at(i, .12, .8), at(i + 1, .12, .8), at(i + 1, .3), at(i, .3))]), (188, 184, 176))
        f = lambda t, off, up: np.array([np.interp(t, S, C[:, 0]) + np.interp(t, S, n[:, 0]) * off, np.interp(t, S, C[:, 1]) + up, np.interp(t, S, C[:, 2]) + np.interp(t, S, n[:, 1]) * off])
        for off, solid in lanes:
            step = 6.0 if solid else dash[0] + dash[1]; L = step if solid else dash[0]
            for t in np.arange(0, S[-1] - L, step):
                q = quad(f(t, off - .07, .03), f(t + L, off - .07, .03), f(t + L, off + .07, .03), f(t, off + .07, .03)); s.put(q if np.cross(q[0][1] - q[0][0], q[0][2] - q[0][0])[1] > 0 else q[:, ::-1], (214, 212, 204))
        for t in piers:
            for off in np.linspace(-w.min() / 2 + 2, w.min() / 2 - 2, 4): p = f(t, off, 0); s.put(box((p[0], (p[1] - thick + s.h(p[0], p[2]) - .5) / 2, p[2]), (.5, 0, 0), (0, (p[1] - thick - s.h(p[0], p[2]) + .5) / 2, 0), (0, 0, .5)), (170, 166, 156))
        return f, S[-1]

    def line(s, P, w=.12, dash=None, col=(214, 212, 204), up=.03):
        P = resample(P, 4.0 if dash is None else dash[0] + dash[1]); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1)[:, None] + 1e-9; n = np.stack([-d[:, 1], d[:, 0]], 1) * w / 2
        for i in range(len(P) - 1):
            a, b = P[i], P[i + 1]
            if dash: b = a + d[i] * dash[0]
            c = [a - n[i], b - n[i], b + n[i], a + n[i]]; V = quad(*[(p[0], float(s.h(*p)) + up, p[1]) for p in c]); s.put(V if np.cross(V[0][1] - V[0][0], V[0][2] - V[0][0])[1] > 0 else V[:, ::-1], col)


def w3(p, y): return np.array([p[0], y, p[1]])


def resample(P, step):
    P = np.asarray(P, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; t = np.linspace(0, s[-1], max(2, int(round(s[-1] / step)) + 1)); return np.stack([np.interp(t, s, P[:, k]) for k in range(P.shape[1])], 1)


def smooth(P, step=4.0, k=3):
    """A curve through the picked points."""
    from scipy.interpolate import make_interp_spline
    P = np.asarray(P, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, :2], axis=0), axis=1))]; t = np.linspace(0, s[-1], max(2, int(s[-1] / step) + 1)); return make_interp_spline(s, P, k=min(k, len(P) - 1))(t)


def land(kit, mat="ground", mid=(0, 0), reach=900):
    """Today's land height as a function of x, z."""
    p = [p for p in kit.prims if p.mat == mat][0]; P = np.unique(p.V.reshape(-1, 3).round(3), axis=0); P = P[np.hypot(P[:, 0] - mid[0], P[:, 2] - mid[1]) < reach]; a = LinearNDInterpolator(P[:, [0, 2]], P[:, 1]); b = NearestNDInterpolator(P[:, [0, 2]], P[:, 1])
    def h(x, z): v = a(x, z); return np.where(np.isnan(v), b(x, z), v)
    return h


def footprint(kit, skip=()):
    """Everything the ground's own model stands on, holes filled."""
    T = np.concatenate([p.V[p.keep][:, :, [0, 2]] for p in kit.prims if not p.mat.startswith(skip or ("\0",))]); q = shapely.polygons(T); q = q[shapely.area(q) > 1e-3]; u = shapely.union_all(shapely.buffer(q, .02)); g = [Polygon(x.exterior) for x in shapely.get_parts(u)]; return shapely.union_all(g)


def brick(n=512, col=(168, 104, 84), mortar=(176, 160, 146)):
    """A brick wall tile, 2.4 m by 2.4 m: 10 bricks long, 28 courses."""
    im = np.empty((n, n, 3)); im[:] = mortar; g = np.random.default_rng(7); ch, cw = n / 28, n / 10
    for r in range(28):
        for c in range(-1, 11): x0, x1 = (c + .5 * (r % 2)) * cw + 1, (c + 1 + .5 * (r % 2)) * cw - 1; im[int(r * ch) + 1:int((r + 1) * ch) - 1, max(0, int(x0)):max(0, int(x1))] = np.array(col) * g.uniform(.82, 1.12)
    b = io.BytesIO(); Image.fromarray(np.clip(im, 0, 255).astype("u1")).save(b, "PNG"); return b.getvalue()


def ribs(n=256):
    """Roof sheeting, 3.04 m: ribs run up the tile, a lap every sheet."""
    x = np.arange(n) / n * 16; a = 232 + 16 * np.cos(2 * np.pi * x); a[:3] = 176; a = np.repeat(a[None], n, 0) + 5 * noise(n, 8, 3); b = io.BytesIO(); Image.fromarray(np.repeat(np.clip(a, 0, 255)[..., None], 3, 2).astype("u1")).save(b, "PNG"); return b.getvalue()


def heights(prims, x, z):
    """Every height at which the model has something at x, z, lowest first."""
    out = []
    for p in prims:
        A, B, C = p.V[p.keep][:, 0], p.V[p.keep][:, 1], p.V[p.keep][:, 2]; d = (B[:, 2] - C[:, 2]) * (A[:, 0] - C[:, 0]) + (C[:, 0] - B[:, 0]) * (A[:, 2] - C[:, 2])
        with np.errstate(all="ignore"):
            u = ((B[:, 2] - C[:, 2]) * (x - C[:, 0]) + (C[:, 0] - B[:, 0]) * (z - C[:, 2])) / d; v = ((C[:, 2] - A[:, 2]) * (x - C[:, 0]) + (A[:, 0] - C[:, 0]) * (z - C[:, 2])) / d
            g = (abs(d) > 1e-9) & (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6); out += (u * A[:, 1] + v * B[:, 1] + (1 - u - v) * C[:, 1])[g].tolist()
    return sorted(set(np.round(out, 2)))


def rows(k, F, B, y0, y1, n, aisles, bench, tread, riser, step, mat="street_things", node="seats", base=0.0, flip=False):
    """Steps with bench seats between a front and a back line of the same corners (x, z); aisles: which gaps between corners are steps and no bench.
    Each row: riser, tread, a plank on legs. Two half steps a row in the aisles."""
    F, B = np.asarray(F, float), np.asarray(B, float); V = {}; put = lambda c, q: V.setdefault(tuple(c), []).append(q); m = len(F); h = (y1 - y0) / max(1, n - 1)
    for r in range(n):
        a, b = F + (B - F) * r / n, F + (B - F) * (r + 1) / n; y = y0 + h * r; lo = y - h if r else base
        for i in range(m - 1):
            ais = i in aisles; c = step if ais else tread; put(riser, quad(w3(a[i], lo), w3(a[i + 1], lo), w3(a[i + 1], y), w3(a[i], y))); put(c, quad(w3(a[i], y), w3(a[i + 1], y), w3(b[i + 1], y), w3(b[i], y)))
            if ais:
                if r < n - 1: p, q = a + (b - a) * .55, b; put(step, np.concatenate([quad(w3(p[i], y), w3(p[i + 1], y), w3(p[i + 1], y + h / 2), w3(p[i], y + h / 2)), quad(w3(p[i], y + h / 2), w3(p[i + 1], y + h / 2), w3(q[i + 1], y + h / 2), w3(q[i], y + h / 2))]))
                continue
            p, q = a + (b - a) * .42, a + (b - a) * .78; t = .05; s = y + .43
            put(bench, np.concatenate([quad(w3(p[i], s), w3(p[i + 1], s), w3(q[i + 1], s), w3(q[i], s)), quad(w3(p[i], s - t), w3(p[i + 1], s - t), w3(p[i + 1], s), w3(p[i], s)), quad(w3(p[i], s - t), w3(p[i + 1], s - t), w3(q[i + 1], s - t), w3(q[i], s - t))]))
            for e in (.12, .88): u, v = p[i] + (p[i + 1] - p[i]) * e, q[i] + (q[i + 1] - q[i]) * e; put(riser, quad(w3(u, y), w3(v, y), w3(v, s - t), w3(u, s - t)))
    for i, s in ((0, 1), (m - 1, -1)):      # closed ends, following the steps
        for r in range(n): a, b = F[i] + (B[i] - F[i]) * r / n, F[i] + (B[i] - F[i]) * (r + 1) / n; put(riser, quad(w3(a, base), w3(b, base), w3(b, y0 + h * r), w3(a, y0 + h * r)))
    for i in range(m - 1): put(riser, quad(w3(B[i], base), w3(B[i + 1], base), w3(B[i + 1], y1), w3(B[i], y1)))
    for c, q in V.items(): k.add(mat, np.concatenate(q), node=node, col=c)
