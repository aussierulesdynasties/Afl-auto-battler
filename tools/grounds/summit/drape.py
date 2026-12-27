"""Land laid afresh round a ground, with hard edges: a patch cut out of the backdrop's own land along its triangles (so the two meet without a gap), and flat
shapes (paths, car parks, roads, lines, kerbs) laid on it triangle by triangle.

    p = Patch(kit, lambda c: inside(c), fence)      # kit: the backdrop's glb; which of its land triangles go (by their middles x, z); fence: a shapely polygon left open
    p.height(fn, step)                              # fn(x, z) -> y inside; at the patch's own edge the old land's heights are kept
    V, C = p.mesh(colour)                           # the land's triangles and corner colours
    p.lay(polygon, lift)                            # triangles of a flat shape lying on it
    p.kerb(line, w, h)                              # a raised strip along a line
"""
import numpy as np, shapely
from scipy.spatial import Delaunay
from shapely.geometry import LineString, MultiPolygon, Point, Polygon
from shapely.ops import unary_union


def polys(g):
    if g.is_empty: return []
    if g.geom_type == "Polygon": return [g]
    return [q for x in getattr(g, "geoms", []) for q in polys(x)]


class Patch:
    def __init__(self, kit, fn, fence, node="bg_near_ground", fill=True):
        g = kit.find(node)[0]; self.g = g; c = g.V.mean(1); go = g.keep & fn(c[:, 0], c[:, 2]); T = g.V[go]
        u = unary_union([Polygon(t[:, [0, 2]]).buffer(.002) for t in T]).buffer(-.002)
        u = max(polys(u), key=lambda q: q.area); self.old = Polygon(u.exterior); g.keep &= ~go
        # triangles left as islands inside the hole go too
        c = g.V.mean(1); g.keep &= ~shapely.contains_xy(self.old.buffer(-.05), c[:, 0], c[:, 2]); self.area = self.old.difference(fence); self.fence = fence
        P = np.unique(g.V[g.keep].reshape(-1, 3).round(3), axis=0); from scipy.spatial import cKDTree
        self.edge = np.array(self.old.exterior.coords)[:-1]; d, i = cKDTree(P[:, [0, 2]]).query(self.edge); self.edge_y = P[i, 1]; self.off = d.max()

    def height(self, fn, step=3.0, fine=None, seed=1):
        """fn(x, z) -> y; points every step m, closer where fine = [(polygon, step)]."""
        E, Y = [], []; n = len(self.edge)
        for i in range(n):
            a, b = self.edge[i], self.edge[(i + 1) % n]; m = max(1, int(np.linalg.norm(b - a) / step)); t = np.arange(m) / m
            E.append(a + (b - a) * t[:, None]); Y.append(self.edge_y[i] + (self.edge_y[(i + 1) % n] - self.edge_y[i]) * t)
        E = np.concatenate(E); Y = np.concatenate(Y); F = []
        for ring in [self.fence.exterior]:
            L = ring.length; F.append(np.array([ring.interpolate(s).coords[0] for s in np.arange(0, L, 1.5)]))
        F = np.concatenate(F); x0, z0, x1, z1 = self.area.bounds; rng = np.random.default_rng(seed); G = []
        for st, reg in [(step, self.area)] + [(s, r.intersection(self.area)) for r, s in (fine or [])]:
            X, Z = np.meshgrid(np.arange(x0, x1, st), np.arange(z0, z1, st)); X = X + (np.arange(X.shape[0]) % 2)[:, None] * st / 2; q = np.c_[X.ravel(), Z.ravel()]
            q = q[shapely.contains_xy(reg, q[:, 0], q[:, 1])]; G.append(q)
        if fine:
            f = unary_union([r for r, _ in fine]); G[0] = G[0][~shapely.contains_xy(f, G[0][:, 0], G[0][:, 1])]
        G = np.concatenate(G); d = shapely.distance(shapely.points(G), self.old.exterior); G = G[d > step * .5]; d = shapely.distance(shapely.points(G), self.fence.exterior); G = G[d > .6]
        P = np.concatenate([E, F, G]); y = np.concatenate([Y, fn(F[:, 0], F[:, 1]), fn(G[:, 0], G[:, 1])]); T = Delaunay(P).simplices; c = P[T].mean(1)
        T = T[shapely.contains_xy(self.area.buffer(.01), c[:, 0], c[:, 1])]; a = P[T]; ar = (a[:, 1, 0] - a[:, 0, 0]) * (a[:, 2, 1] - a[:, 0, 1]) - (a[:, 1, 1] - a[:, 0, 1]) * (a[:, 2, 0] - a[:, 0, 0])
        T = T[abs(ar) > 1e-4]; ar = ar[abs(ar) > 1e-4]; T = np.where((ar > 0)[:, None], T[:, ::-1], T)      # face up: x, z clockwise seen from above
        self.P = P; self.y = y; self.T = T; self.tri = shapely.polygons(np.concatenate([P[T], P[T][:, :1]], 1)); self.tree = shapely.STRtree(self.tri)

    def at(self, x, z):
        """The land's own height at points (its triangles)."""
        x, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(z, float)); p = shapely.points(x.ravel(), z.ravel()); out = np.zeros(p.size); i, t = self.tree.query_nearest(p, all_matches=False)
        for a, b in zip(i, t): out[a] = self._on(b, p[a].x, p[a].y)
        return out.reshape(x.shape)

    def _pl(self, t):
        A = np.c_[self.P[self.T[t]], np.ones(3)]; return np.linalg.solve(A, self.y[self.T[t]])

    def _on(self, t, x, z): c = self._pl(t); return c[0] * x + c[1] * z + c[2]

    def mesh(self, colour):
        """colour(x, z) -> sRGB (n, 3)."""
        V = np.stack([self.P[self.T][:, :, 0], self.y[self.T], self.P[self.T][:, :, 1]], 2); return V, colour(V[:, :, 0].ravel(), V[:, :, 2].ravel()).reshape(-1, 3, 3)

    def lay(self, g, lift=.03):
        out = []
        for q in polys(g):
            for t in self.tree.query(q, predicate="intersects"):
                for w in polys(self.tri[t].intersection(q)):
                    if w.area < 1e-4: continue
                    c = self._pl(t); r = np.array(w.exterior.coords)[:-1]
                    if len(r) == 3: R = r[None]
                    elif not w.interiors and w.convex_hull.area - w.area < 1e-6: R = np.stack([np.repeat(r[:1], len(r) - 2, 0), r[1:-1], r[2:]], 1)
                    else: R = np.array([np.array(k.exterior.coords)[:3] for k in polys(shapely.constrained_delaunay_triangles(w))])
                    s = (R[:, 1, 0] - R[:, 0, 0]) * (R[:, 2, 1] - R[:, 0, 1]) - (R[:, 1, 1] - R[:, 0, 1]) * (R[:, 2, 0] - R[:, 0, 0]); R = np.where((s > 0)[:, None, None], R[:, ::-1], R)
                    out.append(np.stack([R[:, :, 0], R[:, :, 0] * c[0] + R[:, :, 1] * c[1] + c[2] + lift, R[:, :, 1]], 2))
        return np.concatenate(out) if out else np.zeros((0, 3, 3))

    def kerb(self, line, w=.15, h=.12, step=1.5):
        """A raised strip: its top and both sides."""
        L = line if hasattr(line, "coords") else LineString(line); n = max(2, int(L.length / step) + 1); P = np.array([L.interpolate(s).coords[0] for s in np.linspace(0, L.length, n)]); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True)
        N = np.c_[-d[:, 1], d[:, 0]] * w / 2; y = self.at(P[:, 0], P[:, 1]); v = lambda q, dy: np.c_[q[:, 0], y + dy, q[:, 1]]; A, B = v(P - N, h), v(P + N, h); a, b = v(P - N, -.05), v(P + N, -.05)
        s = lambda p, q: np.concatenate([np.stack([p[:-1], q[:-1], q[1:]], 1), np.stack([p[:-1], q[1:], p[1:]], 1)]); return np.concatenate([s(A, B), s(a, A), s(B, b)])
