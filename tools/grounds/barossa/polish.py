"""Barossa Park: the ground round the oval laid as built in 2025 (plan2025.py): roads that meet in real junctions with rounded kerbs, car parks with their
bays, the crossing, paths that lead somewhere, beds, lawns and the bowling greens, each a shape with a hard edge cut into the site's own surface so that
nothing lies over anything else; the wall and path of the south-west, the white fence and farm gates along Barossa Valley Way, the railway on its own
bed, the trees where they stand, the light towers' heads and the clubrooms' roof and name. python polish.py BASE_DIR OUT_DIR
"""
import io, os, shutil, sys
import numpy as np, shapely
from PIL import Image, ImageDraw, ImageFont
from shapely.geometry import LineString, Point, Polygon, box as rect
from shapely.ops import unary_union
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.dirname(HERE), os.path.join(os.path.dirname(HERE), "terrain")]
from glbkit import Kit, quad, box, beam, tube, pipe
import plan2025 as p
import south as so
from plan2025 import E
from plan import RING, interp, offsets, club, polar
from precinct import upper_level, box as cbox, TENNIS_SURFACE, NETBALL_NORTH, NETBALL_SOUTH
import terrain
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.interpolate import LinearNDInterpolator
BASE, OUT = sys.argv[1:3]; os.makedirs(OUT, exist_ok=True)
k = Kit(BASE + "/barossa.glb"); l = Kit(BASE + "/barossa_land.glb"); Y = np.array([0, 1., 0])
def polys_(w): return [w] if w.geom_type == "LineString" else list(w.geoms)
def polys(w): return [] if w.is_empty else [w] if w.geom_type == "Polygon" else [r for x in getattr(w, "geoms", []) for r in polys(x)]

# ---------------------------------------------------------------- the north-west lifted to the land's real height (5 m LiDAR, tools/grounds/terrain): the courts, their pavilion, the second oval and the paddocks behind stood up to 5 m too low
LID = terrain.load("barossa"); s_ = k.find("site")[0].V.reshape(-1, 3); s_ = s_[(s_[:, 0] % 4 == 0) & (s_[:, 2] % 4 == 0)]; q_ = l.find("land")[0].V.reshape(-1, 3); q_ = q_[((np.abs(q_[:, 0]) > 180) | (np.abs(q_[:, 2]) > 180)) & (q_[:, 0] > -640) & (q_[:, 0] < 140) & (q_[:, 2] > -680) & (q_[:, 2] < 60)]
b_ = np.unique(np.r_[s_, q_].round(2), axis=0); GX, GZ = np.arange(-600, 101, 6.0), np.arange(-640, 1, 6.0); MX, MZ = np.meshgrid(GX, GZ); LIFT = LID.height(MX, -MZ) - LinearNDInterpolator(b_[:, [0, 2]], b_[:, 1])(MX, MZ)
ss = lambda t: np.clip(t, 0, 1) ** 2 * (3 - 2 * np.clip(t, 0, 1)); LIFT = gaussian_filter(np.maximum(np.nan_to_num(LIFT), 0), 2.0) * ss((-MZ - 80) / 24) * ss((22 - MX) / 34) * ss((440 - np.hypot(MX + 110, MZ + 130)) / 210)
lift_ = lambda x, z: map_coordinates(LIFT, [(np.asarray(z) + 640) / 6, (np.asarray(x) + 600) / 6], order=1, cval=0.0)
def up_(V): V[:, 1] += lift_(V[:, 0], V[:, 2]); return V
k.bend("", "", up_); l.bend("", "", up_); print("north-west lifted by up to", LIFT.max().round(1))

# ---------------------------------------------------------------- the site's surface: its own 2 m grid, two levels where the south-west wall stands
S = k.find("site")[0]; G = np.arange(-180, 181, 2.0); H = np.zeros((181, 181)); V = S.V.reshape(-1, 3); H[np.rint((V[:, 2] + 180) / 2).astype(int), np.rint((V[:, 0] + 180) / 2).astype(int)] = V[:, 1]
XX, ZZ = np.meshgrid(G, G); b, off = offsets(XX, -ZZ); up = np.array([upper_level(x) for x in np.arange(0, 360.5, .5)])[np.clip((b * 2).astype(int), 0, 720)]; ring = np.array([interp(RING, x) for x in np.arange(0, 360.5, .5)]); road1 = np.where((b > 225) & (b < 245), 19.5, ring[np.clip((b * 2).astype(int), 0, 720), 2])
sw = (b > 172) & (b < 239.5) & (off > 0); HI = np.where(sw & (off > 5) & (off < road1 + 10), np.maximum(up, .15), H); LO = np.where(sw & (off < road1 + 3), .15 + .06 * np.clip(off, 0, 12), H)
side = (off > 0) & (b >= 236) & (ZZ > 15); HI = np.where(side & (off > 4), np.maximum(HI, 3.0), HI); LO = np.where(side & (XX > -93), .15, LO)      # behind the pavilion and at its foot
# behind the terraces, the plant room, the garden and the shed the ground is the deck's own level, rising a little to the west (builder's photos 2, 6 and 8): the model had it one to four metres lower, its car park on a slope
deck = np.where(XX < -103, np.interp(ZZ, [-28, -24], [0, 1]), np.interp(ZZ, [-46, -28], [0, 1])) * (1 - ss(shapely.distance(so.FLAT, shapely.points(XX, ZZ)) / 14)) * (XX < -74); HI = HI * (1 - deck) + so.upper(XX, ZZ) * deck; LO = np.where((XX > -92) & (XX < -60) & (ZZ > -18) & (ZZ <= 15) & (off > 0), .15, LO); LO = LO + np.maximum(so.G - LO, 0) * ss((off - 1.0) / 4) * (off > 0) * (XX < -55) * ss((ZZ + 20) / 4) * ss((44 - ZZ) / 6)      # and the concourse under them
# each court one flat slab at its own level (built.com.au 0, aus_air: flush with the forecourt and the car park), the land graded to it: (its corners, level, flat strip and slope beyond it to the west, east, north, south)
COURTS = {"court_netball_s": (NETBALL_SOUTH, -.1, (5.5, .3), (6, .09), (0, .5), (1.5, .35)), "court_netball_n": (NETBALL_NORTH, -.6, (5.5, .3), (6, .09), (8, .3), (0, .5)), "court_tennis": (TENNIS_SURFACE, 1.8, (1.5, .4), (0, 9.), (2, .2), (1, .5))}
CPOLY = {n: Polygon([(x, -z) for x, z in cbox(*c[0])]) for n, c in COURTS.items()}; pv = np.concatenate([q.V.reshape(-1, 3) for q in k.find("others") if q.mat in ("white_render", "clad_dark", "roof_dark")]); pv = pv[(pv[:, 2] < -125) & (pv[:, 0] < -100)]; PAV = rect(pv[:, 0].min(), pv[:, 2].min(), pv[:, 0].max(), pv[:, 2].max())
H0 = H.copy(); PADS = [(CPOLY[n], *c[1:]) for n, c in COURTS.items()] + [(PAV, -.55, (2, .3), (0, .3), (3, .3), (3, .3))]
def graded(A):
    for w, lev, fw, fe, fn, fs in PADS:
        x0, z0, x1, z1 = w.bounds; dx, dz = np.maximum(np.maximum(x0 - XX, XX - x1), 0), np.maximum(np.maximum(z0 - ZZ, ZZ - z1), 0)
        g_ = np.maximum(x0 - XX - fw[0], 0) * fw[1] + np.maximum(XX - x1 - fe[0], 0) * fe[1] + np.maximum(z0 - ZZ - fn[0], 0) * fn[1] + np.maximum(ZZ - z1 - fs[0], 0) * fs[1]; m = (np.abs(XX) < 179) & (np.abs(ZZ) < 179); y = lev - .05; A = np.where(m, np.clip(A, y - g_, y + g_), A)
    for w, lev, *_ in PADS[:3]: m = shapely.contains_xy(w.buffer(.6), XX, ZZ); A = np.where(m, lev - .05, A)
    return A
# the forecourt rises from the fence to the clubrooms' bays and round their north end (builder's photo 7: its floor 3.85 m under the deck; the slope gentle, 1 in 16)
O_ = np.array(club(0, 0)); PB = np.dstack([XX, -ZZ]) - O_; UB, VB = PB @ (np.array(club(1, 0)) - O_), PB @ (np.array(club(0, 1)) - O_)
LO = LO + np.maximum(.55 - LO, 0) * ss((off - 1.2) / 6.5) * (off > 0) * ss((UB + 6.5) / 8) * ss((67 - UB) / 7) * ss((VB + 14) / 8) * ss((52 - VB) / 14) * np.maximum(ss((UB - 38) / 6), ss((VB - 14) / 3))
LO = np.where((XX < -112) & (ZZ > -60) & (ZZ < 70), HI, LO); w_ = ss((XX + 22) / 14) * ss((18 - XX) / 14) * ss((ZZ - 84) / 6) * (off > 0); print('step at the wall\'s south end', np.round((HI - LO)[(np.abs(XX + 4) < 1.1) & (ZZ > 88) & (ZZ < 126)], 2)); HI, LO = HI + (LO - HI) * w_ * ss((101 - ZZ) / 6), LO + (HI - LO) * w_ * ss((ZZ - 95) / 6); HI, LO = graded(HI), graded(LO)      # (west of the shed and the bed there is only the one level)
def on(A, x, z): return map_coordinates(A, [(np.asarray(z) + 180) / 2, (np.asarray(x) + 180) / 2], order=1, mode="nearest")
def courts_(V):
    """Fences, nets and posts of the courts: from the old land under them to the new; on a slab, to the slab."""
    y = on(np.where(shapely.contains_xy(UPPER, XX, ZZ), HI, LO), V[:, 0], V[:, 2])
    for w, lev, *_ in PADS[:3]: y = np.where(shapely.contains_xy(w.buffer(.7), V[:, 0], V[:, 2]), lev, y)
    V[:, 1] += y - on(H0, V[:, 0], V[:, 2]); return V
WALL = p.smooth(E(p.WALLPATH_IN), 1); WALL = WALL[WALL[:, 0] < -3.0]; END = np.array(E([(-3.4, 91.0), (-4.2, 96.8)])); HEAD, WALL = so.edge(WALL); LINE = np.r_[WALL, END]      # the upper level's edge as far as the pavilion's back; then the wall itself
UPPER = Polygon(np.r_[HEAD, LINE, [[-4, 125], [-60, 125], [-130, 60], [-130, -46]]]).buffer(0)      # what lies at the wall's top
gx = np.arange(180); a_, c_ = np.meshgrid(gx, gx); a_, c_ = a_.ravel(), c_.ravel(); X0, Z0 = G[a_], G[c_]
CELL = shapely.box(X0, Z0, X0 + 2, Z0 + 2); first = {}      # which way each cell of the grid is halved, as the site has it
for t in S.V[:, :, [0, 2]]: first.setdefault((int(np.floor((t[:, 0].mean() + 180) / 2)), int(np.floor((t[:, 1].mean() + 180) / 2))), t)
DIAG = {k_: len({(round(x), round(z)) for x, z in t} & {(round(-180 + 2 * k_[0]), round(-180 + 2 * k_[1])), (round(-178 + 2 * k_[0]), round(-178 + 2 * k_[1]))}) == 2 for k_, t in first.items()}
TT = [];
for i, j in zip(a_, c_):
    x, z = G[i], G[j]; q = [(x, z), (x + 2, z), (x + 2, z + 2), (x, z + 2)]; TT += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]] if DIAG[(i, j)] else [[q[0], q[1], q[3]], [q[1], q[2], q[3]]]
TT = np.array(TT, float); TI = np.rint((TT + 180) / 2).astype(int)
# past the site the land's own 8 m triangles
q = l.find("land")[0]; LV = q.V.copy(); inner = (np.abs(LV[:, :, 0]) < 179) & (np.abs(LV[:, :, 2]) < 179); LV[:, :, 1] += np.where(inner, .6, 0); m_ = (np.abs(LV[:, :, [0, 2]]) < 320).all((1, 2)) & ~inner.all(1); LV = LV[m_]
BOX = rect(-180, -180, 180, 180)
class Cut:
    def __init__(self, T, y): self.T, self.y = T, y; self.g = shapely.polygons(T[:, [0, 1, 2, 0]]); self.tree = shapely.STRtree(self.g); self.pl = None
    def planes(self, y): return np.linalg.solve(np.dstack([self.T, np.ones(self.T.shape[:2])]), y[..., None])[..., 0]
    def lay(self, w, lift, y=None):
        c = self.planes(self.y if y is None else y); out = []
        for q in polys(w):
            q = shapely.make_valid(q); I = self.tree.query(q, predicate="intersects"); full = shapely.contains(shapely.buffer(q, 1e-7), self.g[I])
            F = I[full]; 
            if len(F): R = self.T[F]; out.append(np.dstack([R[:, :, 0], R[:, :, 0] * c[F, 0:1] + R[:, :, 1] * c[F, 1:2] + c[F, 2:3] + lift, R[:, :, 1]]))
            for t in I[~full]:
                for v in polys(self.g[t].intersection(q)):
                    if v.area < 1e-4: continue
                    r = np.array(v.exterior.coords)[:-1]
                    if not v.interiors and v.convex_hull.area - v.area < 1e-6: R = np.stack([np.repeat(r[:1], len(r) - 2, 0), r[1:-1], r[2:]], 1)
                    else: R = np.array([np.array(e.exterior.coords)[:3] for e in polys(shapely.constrained_delaunay_triangles(v))])
                    out.append(np.dstack([R[:, :, 0], R[:, :, 0] * c[t, 0] + R[:, :, 1] * c[t, 1] + c[t, 2] + lift, R[:, :, 1]]))
        R = np.concatenate(out) if out else np.zeros((0, 3, 3)); u, v = R[:, 1] - R[:, 0], R[:, 2] - R[:, 0]; o = u[:, 0] * v[:, 2] - u[:, 2] * v[:, 0]; return np.where((o > 0)[:, None, None], R[:, ::-1], R)
SITE = Cut(TT, HI[TI[:, :, 1], TI[:, :, 0]]); YLO = LO[TI[:, :, 1], TI[:, :, 0]]; FARL = Cut(LV[:, :, [0, 2]], LV[:, :, 1])
def lay(w, lift=0.0, far=True):
    o = [SITE.lay(w.intersection(BOX).difference(UPPER), lift, YLO), SITE.lay(w.intersection(BOX).intersection(UPPER), lift)]
    if far: o.append(FARL.lay(w.difference(BOX), lift + .07))
    return np.concatenate(o)
def at(P, hi=None):
    """The ground's height at plan points (n, 2); hi: on the wall's top or at its foot, for points on the line itself."""
    P = np.atleast_2d(np.asarray(P, float)); f = lambda A: (lambda i, j, u, v: A[j, i] * (1 - u) * (1 - v) + A[j, i + 1] * u * (1 - v) + A[j + 1, i] * (1 - u) * v + A[j + 1, i + 1] * u * v)(*(lambda x, z: (x.astype(int), z.astype(int), x - x.astype(int), z - z.astype(int)))(np.clip((P[:, 0] + 180) / 2, 0, 179.999), np.clip((P[:, 1] + 180) / 2, 0, 179.999)))
    h = np.where(shapely.contains_xy(UPPER, P[:, 0], P[:, 1]), f(HI), f(LO)) if hi is None else f(HI) if hi else f(LO); o = (np.abs(P) > 180).any(1)
    if o.any():
        i, t = FARL.tree.query_nearest(shapely.points(P[o]), all_matches=False); c = FARL.planes(FARL.y)[t]; h = h.copy(); h[np.flatnonzero(o)[i]] = (c[:, 0] * P[o][i, 0] + c[:, 1] * P[o][i, 1] + c[:, 2]) + .07
    return h

# ---------------------------------------------------------------- paints
def png(a): f = io.BytesIO(); (a if isinstance(a, Image.Image) else Image.fromarray(np.clip(a, 0, 255).astype("u1"))).save(f, "PNG"); return f.getvalue()
def noise(n, m, seed):
    r = np.random.default_rng(seed).random((m, m)); s = np.arange(n) * m / n; i = s.astype(int); t = s - i; t = t * t * (3 - 2 * t); a = lambda p, q: r[np.ix_(p % m, q % m)]
    return (a(i, i) * (1 - t) + a(i, i + 1) * t) * (1 - t)[:, None] + (a(i + 1, i) * (1 - t) + a(i + 1, i + 1) * t) * t[:, None]
def grain(col, amp, sizes, n=512, seed=1, spread=(1, 1, 1)):
    a = sum((noise(n, m, seed + j) - .5) * w for j, (m, w) in enumerate(sizes)); return np.asarray(col, float) * (1 + amp * (a / a.std())[:, :, None] * np.asarray(spread))
def dry(green, straw, share, n=1024, seed=1):
    """A lawn browning off in patches."""
    a = noise(n, 7, seed) * .6 + noise(n, 17, seed + 1) * .3 + noise(n, 60, seed + 2) * .14; t = np.clip((a - np.quantile(a, 1 - share)) / .16 + .5, 0, 1)[:, :, None]; f = 1 + .09 * (noise(n, 340, seed + 3) - .5)[:, :, None] * 2 + .07 * (noise(n, 90, seed + 4) - .5)[:, :, None] * 2
    return (np.asarray(green, float) * (1 - t) + np.asarray(straw, float) * t) * f
FINE = [(5, .5), (30, .6), (256, .9)]; SIZE = {}
def surf(name, tex, size, rough=1.): k.paint(name, tex=png(tex), rough=rough); SIZE[name] = size
surf("bz_road", grain((74, 75, 78), .05, FINE, seed=21), 4.0); surf("bz_way", grain((92, 91, 90), .05, FINE, seed=23), 4.0); surf("bz_conc", grain((198, 180, 162), .035, [(6, 1), (40, .5), (220, .6)], seed=47), 4.0)
surf("bz_sand", grain((196, 172, 140), .06, [(6, .7), (40, .6), (220, 1.)], seed=11, spread=(1, 1.03, 1.1)), 4.0); surf("bz_bed", grain((110, 84, 68), .13, [(20, .5), (60, .8), (220, 1.)], seed=43), 3.0); surf("bz_bark", grain((150, 124, 98), .10, [(9, .8), (40, .6), (200, 1.)], seed=45), 4.0)
surf("bz_lawn", dry((92, 120, 58), (150, 140, 92), .12, seed=31), 26.0); surf("bz_lawn_dry", dry((98, 122, 62), (176, 152, 106), .42, seed=52), 46.0); surf("bz_green", grain((126, 142, 88), .05, [(4, 1.), (12, .8), (200, .5)], seed=61), 36.0)
def pavers(n=1024, size=9.6):
    """Terrazzo slabs, .8 by .4 m, light ones and grey ones in no order (photo 6)."""
    r_ = np.random.default_rng(66); m = round(size / .4); a = np.zeros((n, n, 3)); e = np.linspace(0, n, m + 1).astype(int); LG = r_.random((m // 3, m // 3)) < .42
    for j in range(m):
        for i in range(m // 2):
            x0, x1 = e[(2 * i + j % 2) % m], e[(2 * i + j % 2) % m] + n * 2 // m + 1; c = np.array((174, 158, 152.) if LG[j // 3, ((2 * i + j % 2) % m) // 3] else (155, 141, 136)) * r_.uniform(.97, 1.03); I = np.arange(x0, x1) % n; a[e[j]:e[j + 1], I] = c; a[e[j]:e[j + 1], I[:1]] = c * .92; a[e[j]:e[j] + 1, I] = c * .92
    return a * (1 + .05 * (noise(n, 340, 67) - .5)[:, :, None] * 2)
surf("bz_pave", pavers(), 9.6); surf("bz_ballast", grain((138, 120, 102), .12, [(12, .5), (90, .8), (256, 1.2)], seed=71), 3.0); surf("bz_pink", grain((192, 160, 136), .07, [(6, .7), (40, .6), (220, 1.)], seed=73), 4.0); k.paint("bz_line", (214, 214, 208), .95); k.paint("bz_kerb", (176, 170, 158), 1.)
k.paint("bz_white", (232, 230, 222), .7); k.paint("bz_wall", tex=png(grain((190, 184, 172), .035, [(6, 1), (30, .8), (200, .5)], seed=49)), rough=.95); k.paint("bz_black", (30, 31, 33), .5, .3)

# ---------------------------------------------------------------- the open ground's picture: the old roads, slabs and stains taken out of it, its own earth carried across them
im = np.array(Image.open(io.BytesIO(k.raw(k.j["images"][k.j["textures"][next(m for m in k.j["materials"] if m["name"] == "site")["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]["bufferView"]))).convert("RGB")).astype(np.float32)
import cv2
n = im.shape[0]; mpp = 360 / n; mask = np.zeros((n, n), np.uint8); f_ = lambda w: [((np.array(r.coords) + 180) / mpp).astype(np.int32) for q in polys(w) for r in [q.exterior]]
mx, mn = im.max(2), im.min(2); grey = (mx - mn < 24) & (mx < 118); pale = mn > 150; blue = im[:, :, 2] > im[:, :, 0] + 20; brown = (mx < 122) & (im[:, :, 0] > im[:, :, 2] + 18) & (im[:, :, 0] >= im[:, :, 1]); green = im[:, :, 1] > im[:, :, 0] + 6
town = np.zeros((n, n), np.uint8); cv2.fillPoly(town, f_(Polygon([(-181, 0), (-181, 181), (52, 181), (-20, 130), (-110, 50)])), 1)      # below the railway: the town's streets stay
oval2 = np.zeros((n, n), np.uint8); cv2.fillPoly(oval2, f_(Polygon([(-181, -181), (-118, -181), (-113, -98), (-181, -72)])), 1)
north = np.zeros((n, n), np.uint8); cv2.fillPoly(north, f_(Polygon([(-76 + 18, -206 - 18), (0 + 18, -129.7 - 18), (100 + 18, -30.3 - 18), (200, 52), (200, -230)])), 1)      # over the road: the vineyard and paddock stay as they are
bad = (grey | pale | blue | brown | green) & (north == 0) & (town == 0) & ~((oval2 > 0) & green); bad |= (green | brown) & (town > 0) & False; cv2.fillPoly(mask, f_(p.FIELD.buffer(12)), 1); bad = cv2.dilate((bad | (mask > 0)).astype(np.uint8), np.ones((9, 9), np.uint8)) > 0
w_ = (~bad).astype(np.float32); acc = np.zeros_like(im); wt = np.zeros((n, n), np.float32)
for s_ in (12, 40, 120): g_ = lambda a: cv2.GaussianBlur(a, (0, 0), s_ / mpp / 4); W = g_(w_); acc += g_(im * w_[:, :, None]) * (.02 ** (s_ > 12) * .02 ** (s_ > 40)); wt += W * (.02 ** (s_ > 12) * .02 ** (s_ > 40))
fill = acc / np.maximum(wt, 1e-9)[:, :, None]; a = (noise(n, 40, 5) - .5) * .5 + (noise(n, 130, 6) - .5) * .5 + (noise(n, 1024, 7) - .5) * .5; fill *= 1 + .16 * a[:, :, None]; e_ = cv2.GaussianBlur(bad.astype(np.float32), (0, 0), 2)[:, :, None]; e_ = np.where(bad[:, :, None], 1, e_); clean = im * (1 - e_) + fill * e_
clean = np.where((mask > 0)[:, :, None] & shapely.contains_xy(p.FIELD, *(np.meshgrid((np.arange(n) + .5) * mpp - 180, (np.arange(n) + .5) * mpp - 180))).reshape(n, n)[:, :, None], im, clean); k.paint("bz_earth", tex=png(clean), rough=.95)

# ---------------------------------------------------------------- 1. every surface a shape with its own edge; a later one cuts the ones before it
CLUB = unary_union([Polygon([(x, -z) for x, z in (club(u, v) for u, v in ((-9, 0), (-9, 22.6), (0, 22.6), (47.1, 22.6), (47.1, 2), (0, 2)))])]).buffer(0)
VERGE = unary_union([p.FIELD.buffer(0), p.out(2.3)])
PLAN = [("bz_bark", p.SANDPLAY.convex_hull.union(p.P([(-172, -80), (-157, -101), (-140, -103), (-112, -104), (-108, -84)]))), ("bz_bed", p.BEDS), ("bz_green", p.HALFCOURT), ("bz_lawn", p.LAWNS.difference(p.LAWN_E)), ("bz_lawn_dry", p.LAWN_E), ("bz_ballast", p.BALLAST), ("bz_sand", unary_union([p.CYCLE, p.SANDY, p.SANDPLAY])), ("bz_pink", unary_union([p.PINK, p.GREENWALK])), ("bz_green", p.GREENS),
        ("bz_way", p.WAY.intersection(rect(-180, -180, 180, 180).buffer(2))), ("bz_road", p.ASPHALT.union(p.APRON).difference(p.WAY)), ("bz_conc", unary_union([p.WESTFRONT, p.WALLPATH, p.CROSSPATH, p.TOWERPAD])), ("bz_sand", p.LOOP.difference(unary_union([p.CROSSPATH, p.RING])))]
# the beds by the clubrooms and the car park's edge (builder's photos 0 and 7), in the building's frame and in the ground's
CU = lambda pts: Polygon([(x, -z) for x, z in (club(u, v) for u, v in pts)]).buffer(0); ROUND = p.smooth([(43.8, 28.15), (44.6, 28.6), (45.4, 28.6), (46.15, 28.1), (46.45, 27.4), (46.25, 26.4), (45.3, 24.9), (43.6, 23.8), (41.7, 23.5), (40.95, 24.2), (41.0, 25.5), (42.2, 27.1)], 2, True); PIERBEDS = (1.3, 10.68, 18.94, 26.92, 34.96); NBEDS = (8.92, 4.4, .4, -4.2)
LONGBED = [(50.2, 23.2), (49.55, 24.6), (49.6, 26.2), (50.6, 27.7), (51.6, 28.6), (52.5, 28.98), (53.2, 29.34), (53.92, 29.4), (54.55, 29.2), (55.1, 28.86), (55.6, 28.5), (56.3, 28.1), (51.0, 23.2)]; TOWERBED = [(53.2, 20.6), (58.45, 25.7), (58.85, 24.9), (59.0, 23.9), (57.5, 17.5), (56.7, 16.4), (55.4, 15.9), (53.8, 16.05), (53.6, 17.2)]
NW_ = lambda v, o: (53.52 + (v - 15.26) * .2394 + o * .9725, v - o * .2328); NB = [CU([NW_(v - .58, 0), NW_(v + .58, 0), NW_(v + .58, 1.85), NW_(v - .58, 1.85)]) for v in NBEDS]
FORE = Polygon([(-62, -80), (-59.0, -86.3), (-52.8, -86.4), (-50.2, -86.3), (-47.9, -85.3), (-45.9, -83.8), (-44.4, -82.5), (-39.7, -78.3), (-37.5, -76.5), (-30, -70), (-45, -60), (-62, -60)]); DISAB = Polygon([(-39.7, -78.3), (-44.4, -82.5), (-39.2, -88.0), (-34.1, -83.6)]); CPBED = Polygon([(-42.7, -75.0), (-47.6, -78.2), (-44.4, -82.5), (-39.7, -78.1), (-41.3, -77.1), (-42.2, -76.3)]); CPGOLD = Polygon([(-42.7, -75.0), (-43.8, -74.6), (-45.6, -75.0), (-47.0, -75.9), (-47.7, -77.0), (-47.6, -78.2)]); CPNE = Polygon([(-52.9, -86.4), (-52.9, -85.0), (-53.4, -83.8), (-54.5, -83.1), (-56, -83), (-57.2, -83.5), (-57.6, -86.4)])
PLAN += [("bz_conc", FORE), ("bz_road", DISAB), ("bz_bark", CPGOLD), ("bz_bed", unary_union([CPBED, CPNE, CU(LONGBED), CU(TOWERBED), CU(ROUND), Point(*[c * s for c, s in zip(club(49.17, 38.47), (1, -1))]).buffer(.75), *NB, *[CU([(u - .6, 23.2), (u + .6, 23.2), (u + .6, 25.12), (u - .6, 25.12)]) for u in PIERBEDS]]))]
Q_ = lambda pts: Polygon([so.xz(q) for q in pts]).buffer(0); FRONTS = Polygon([(-78, 14), (-66, 10), (-55, 30), (-60.5, 41.8), (-65.4, 36.6), so.pq(0, .3), so.pq(so.PLEN, -.5)]).buffer(0)
PLAN += [("bz_conc", so.PLAZA), ("bz_conc", FRONTS), ("bz_pave", so.PAVERS), ("bz_bed", so.BED), ("bz_lawn", so.LAWN.union(so.LENS)), ("bz_bed", so.MULCH), ("bz_conc", so.STRIP), ("bz_bed", unary_union([Point(*q).buffer(.62) for q in so.LAWNTREES]))]      # the garden, the shed's edge and the pavers (photos 2, 8 and 6)
ISL = unary_union([p.BEDS.intersection(p.NORTHLOT), p.BEDS.intersection(p.COURTWALK)]); PLAN.append(("bz_bed", ISL))
courts = unary_union([rect(-106.8, -157, -61.8, -120), Polygon([(x, z) for x, z in ((-107.8, -119.6), (-62.6, -122), (-60.8, -84), (-105.6, -84))])])
PLAN = [(m, w.difference(p.FIELD)) for m, w in PLAN]; CUTC = unary_union([w.buffer(-.02) for w in CPOLY.values()]); done = CUTC; laid = []
for m, w in reversed(PLAN): w = w.difference(done).buffer(-.005).buffer(.005); done = done.union(w); laid.append((m, w))
cnt = 0
def put(m, V, node="site"):
    global cnt; cnt += len(V); k.add(m, V, V[:, :, [0, 2]] / SIZE.get(m, 1.0), node)
for m, w in laid: put(m, lay(w))
C = S.V.mean(1); S.keep[:] = shapely.contains(p.FIELD.buffer(-.01), shapely.polygons(S.V[:, [0, 1, 2, 0]][:, :, [0, 2]]))      # inside the fence the grass stays as it is
kept = unary_union(list(shapely.polygons(S.V[S.keep][:, [0, 1, 2, 0]][:, :, [0, 2]]))).buffer(1e-4); V = lay(BOX.difference(done.buffer(-1e-4)).difference(kept), far=False); cnt += len(V); k.add("bz_earth", V, (V[:, :, [0, 2]] + 180) / 360, "site"); print("site", cnt, "triangles, grass kept", int(S.keep.sum()))
put("bz_line", lay(p.MARKS.intersection(done).difference(ISL).difference(CUTC), .012), "site_lines")
for m in ("mesh_fence", "net", "steel_white"): k.bend("others", m, courts_)
for n, w in CPOLY.items():
    lev = COURTS[n][1]; k.bend("others", n, lambda V: np.c_[V[:, 0], np.full(len(V), lev), V[:, 2]]); P_ = np.array(w.exterior.segmentize(2.0).coords); bt = np.minimum(on(LO, P_[:, 0], P_[:, 1]), np.minimum(on(HI, P_[:, 0], P_[:, 1]), lev)) - .4
    for i in range(len(P_) - 1): k.add("bz_conc", quad((P_[i, 0], bt[i], P_[i, 1]), (P_[i + 1, 0], bt[i + 1], P_[i + 1, 1]), (P_[i + 1, 0], lev, P_[i + 1, 1]), (P_[i, 0], lev, P_[i, 1])), quad((0, 1), (1, 1), (1, 0), (0, 0))[:, :, :2] if False else np.zeros((2, 3, 2)), "others")
inpav = lambda V: shapely.contains_xy(PAV.buffer(1.0), V[:, 0], V[:, 2]) & (V[:, 2] < -125); pt = pv[:, 1].max(); wt_ = max(q.V[q.V[:, :, 2].mean(1) < -125][:, :, 1].max() for q in k.find("others", "white_render")); dy = -.55 + 3.6 - wt_; print("courts' pavilion up by", round(dy, 2), "its box", np.round(PAV.bounds, 1))
for m in ("white_render", "clad_dark", "roof_dark", "soffit"): k.bend("others", m, lambda V: V + np.where(inpav(V)[:, None], [0, dy, 0], 0))
l.bend("land", "land", lambda V: V - np.where(((np.abs(V[:, 0]) < 168) & (np.abs(V[:, 2]) < 168))[:, None], [0, 4., 0], 0))      # the coarse land under the site well below it

# kerbs: round every made road where it does not run on into another surface at the same level
road = unary_union([p.RING, p.MOUTH.difference(p.WAY), p.DRIVE, p.BOWLS, p.EASTLOT, p.WESTLOT, p.NORTHLOT]).difference(p.WAY).buffer(.01); flush = unary_union([p.WAY.buffer(.6), p.COURTWALK.buffer(.2), p.CROSSPATH.buffer(.4), p.WESTFRONT.buffer(.2), p.SANDY.buffer(.2)])
KERBS = []
for q in polys(road.difference(ISL)): KERBS += [LineString(r.coords) for r in [q.exterior, *q.interiors]]
KERBS = unary_union(KERBS).difference(flush).difference(p.FIELD.buffer(2.2)); KERBS = shapely.line_merge(KERBS) if KERBS.geom_type != "LineString" else KERBS
def kerb(line, w=.15, h=.12):
    for r in ([line] if line.geom_type == "LineString" else list(line.geoms)):
        if r.length < .5: continue
        P = np.array(r.simplify(.02).segmentize(2.0).coords); y = at(P)
        for a, c, ya, yc in zip(P[:-1], P[1:], y[:-1], y[1:]): k.add("bz_kerb", beam((a[0], ya + h / 2 - .06, a[1]), (c[0], yc + h / 2 - .06, c[1]), w, h + .12), node="kerbs")
print("old kerbs out", k.drop("kerbs", "kerb"), k.drop("kerbs", "concrete"), k.drop("kerbs", "frame_dark")); kerb(KERBS)

# the south-west wall: its face from the grass up to the path, a return at its end, a black fence between the path and the road
def wall(P, t=.3, over=.12):
    P = np.asarray(P, float); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); N = np.c_[-d[:, 1], d[:, 0]]; hi = at(P, True); lo = at(P, False); s = 0
    for i in range(len(P) - 1):
        if max(hi[i] - lo[i], hi[i + 1] - lo[i + 1]) < .08: continue
        A, B, A2, B2 = P[i] - N[i] * t / 2, P[i + 1] - N[i + 1] * t / 2, P[i] + N[i] * t / 2, P[i + 1] + N[i + 1] * t / 2; L_ = np.hypot(*(P[i + 1] - P[i])); u0, u1 = s / 3, (s + L_) / 3; s += L_
        for (a, c) in ((A, B), (B2, A2)): k.add("bz_wall", quad((a[0], lo[i] - .5, a[1]), (c[0], lo[i + 1] - .5, c[1]), (c[0], hi[i + 1] + over, c[1]), (a[0], hi[i] + over, a[1])), quad((u0, .8), (u1, .8), (u1, 0), (u0, 0)), "kerbs")
        k.add("bz_wall", quad((A[0], hi[i] + over, A[1]), (B[0], hi[i + 1] + over, B[1]), (B2[0], hi[i + 1] + over, B2[1]), (A2[0], hi[i] + over, A2[1])), quad((u0, 0), (u1, 0), (u1, .1), (u0, .1)), "kerbs")
wall(np.array(LineString(np.r_[HEAD[-1:], LINE]).segmentize(2.0).coords))
def rails(line, h=1.1, m="bz_black", gap=.13):
    P = np.array(LineString(line).segmentize(2.4).coords); y = at(P, True)
    for i in range(len(P)): k.add(m, beam((P[i, 0], y[i] - .1, P[i, 1]), (P[i, 0], y[i] + h, P[i, 1]), .06), node="kerbs")
    for a, c, ya, yc in zip(P[:-1], P[1:], y[:-1], y[1:]):
        for f in (h, .12): k.add(m, beam((a[0], ya + f, a[1]), (c[0], yc + f, c[1]), .045), node="kerbs")
        n_ = int(np.hypot(*(c - a)) / gap)
        for j in range(1, n_): g = a + (c - a) * j / n_; yg = ya + (yc - ya) * j / n_; k.add(m, tube((g[0], yg + .12, g[1]), (g[0], yg + h, g[1]), .011, n=3), node="kerbs")
ri = E(p.RING_IN); i0 = p.RING_IN.index((-4.4, 97)); rails([(x - .0, z - .0) for x, z in LineString(p.smooth(ri[i0:], 1)).offset_curve(.35).coords]); print("wall and fence done")

# ---------------------------------------------------------------- the white fence and farm gates along Barossa Valley Way
def pickets(line, h=1.15, pitch=.14, w=.075):
    ls = LineString(line); n_ = int(ls.length / 2.4); P = np.array([ls.interpolate(v).coords[0] for v in np.linspace(0, ls.length, n_ + 1)]); y = at(P)
    for i in range(n_ + 1): k.add("bz_white", beam((P[i, 0], y[i] - .2, P[i, 1]), (P[i, 0], y[i] + h + .06, P[i, 1]), .1), node="road_fence")
    for a, c, ya, yc in zip(P[:-1], P[1:], y[:-1], y[1:]):
        d = (c - a) / np.hypot(*(c - a)); N = np.array([-d[1], d[0]]) * .05
        for f in (.3, .85): k.add("bz_white", beam((a[0], ya + f, a[1]), (c[0], yc + f, c[1]), .04, .07), node="road_fence")
        m = int(np.hypot(*(c - a)) / pitch); s_ = (np.arange(m) + .5) / m; B = a + (c - a) * s_[:, None] + N; yb = ya + (yc - ya) * s_ ; e = d * w / 2
        L0 = np.c_[B[:, 0] - e[0], yb + .06, B[:, 1] - e[1]]; R0 = np.c_[B[:, 0] + e[0], yb + .06, B[:, 1] + e[1]]; T = np.array([0, h - .12, 0]); L1, R1 = L0 + T, R0 + T; M = (L1 + R1) / 2 + [0, .06, 0]; k.add("bz_white", np.concatenate([np.stack([L0, R0, R1], 1), np.stack([L0, R1, L1], 1), np.stack([L1, R1, M], 1)]), node="road_fence")
def gate(a, c, h=1.25):
    """A white farm gate standing open: frame, mid rail and a brace, on a square post."""
    a, c = np.asarray(a, float), np.asarray(c, float); ya, yc = at([a])[0], at([c])[0]; y0 = max(ya, yc) + .18; q = lambda P, f: (P[0], y0 + f, P[1]); B = lambda u, v, t: k.add("bz_white", beam(u, v, t), node="road_fence")
    for f in (0, h * .5, h): B(q(a, f), q(c, f), .08)
    B(q(a, 0), q(a, h), .08); B(q(c, 0), q(c, h), .08); B(q(a, h), q(c, 0), .06); B((a[0], ya - .3, a[1]), (a[0], y0 + h + .25, a[1]), .16)
FN = E([(-4.4, -121.6), (24, -94.6), (38.4, -81.2), (76.6, -43.6)]); FS = E([(86.4, -31.0), (125, 6.0), (140, 21.0), (150, 30.6)]); STAND = Polygon([(53.8, -53.9), (63.3, -36.4), (73.2, -41.8), (63.7, -59.3)]).buffer(.5)      # Gather Round's hired stand has its back over the fence's line
for q in polys_(LineString(FN).difference(STAND)): pickets(q.coords)
pickets(FS)
gate(E([(76.6, -43.6)])[0], E([(72.0, -39.0)])[0]); gate(E([(86.4, -31.0)])[0], E([(81.6, -30.6)])[0]); gate(E([(-4.4, -121.6)])[0], E([(-8.8, -118.6)])[0])

# ---------------------------------------------------------------- the disused railway on its own bed
print("rail out", k.drop("rail", "")); R = LineString(p.smooth(E(p.RAIL), 1)); R = LineString([c for c in R.segmentize(1.0).coords if abs(c[0]) < 179 and abs(c[1]) < 179]); P = np.array([R.interpolate(v).coords[0] for v in np.arange(0, R.length, 3.0)]); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); N = np.c_[-d[:, 1], d[:, 0]]; y = at(P)
for s_ in (-.8, .8):
    q = P + N * s_
    for i in range(len(P) - 1): k.add("rail_steel", beam((q[i, 0], y[i] + .2, q[i, 1]), (q[i + 1, 0], y[i + 1] + .2, q[i + 1, 1]), .07, .14), node="rail")
for v in np.arange(.4, R.length, .7):
    c = np.array(R.interpolate(v).coords[0]); e = np.array(R.interpolate(min(v + .5, R.length)).coords[0]) - np.array(R.interpolate(max(v - .5, 0)).coords[0]); e /= np.hypot(*e); n_ = np.array([-e[1], e[0]]) * 1.25; h_ = at([c])[0] + .06; k.add("sleeper", box((c[0], h_, c[1]), (n_[0], 0, n_[1]), (0, .07, 0), (e[0] * .12, 0, e[1] * .12))[[0, 1, 2, 3, 4, 5, 6, 7, 8, 9]], node="rail")

exec(open(HERE + "/polish_parts.py", encoding="utf8").read())
k.save(OUT + "/barossa.glb"); l.save(OUT + "/barossa_land.glb")
