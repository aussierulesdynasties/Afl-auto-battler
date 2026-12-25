"""polish.py: North Hobart Oval, the town round it as it stood in February 1992 (the ground's own aerial, trace1992.py).

    python polish.py [OUT]        base glbs in ../../../../s/.../base/north_hobart (BASE below) -> OUT (default Q/north_hobart/out)

Builds the land from the field's fence out to the aerial's edge on the real heights (tools/grounds/terrain), the streets
with their kerbs, the bowling greens, the drive and the yard, the old Institution on the hill, the works, some seventy
houses, sheds, fences, cars and poles; takes today's buildings, trees and streets out of the same patch, cuts the
backdrop's land along its edge and joins the two on shared corners. Trees go to backdrop_trees.bin."""
import sys, os, io, json, math, shutil, struct
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
import shapely
from shapely.geometry import Polygon, LineString, Point, MultiPolygon, box as sbox
from shapely.ops import unary_union, polygonize
HERE = os.path.dirname(os.path.abspath(__file__)).replace("\\", "/"); T = HERE.split("/tools/")[0] + "/"
Q = "D:/Temp/claude/s/650216572181/scratchpad/two/"; BASE = Q + "base/north_hobart/"; OUT = (sys.argv[1] if len(sys.argv) > 1 else Q + "north_hobart/out").rstrip("/") + "/"
sys.path[:0] = [HERE, T + "tools/grounds", T + "tools/grounds/terrain", Q]
from glbkit import Kit, quad, box, beam, tube, _lin
import trace1992 as R
import aer_nh as A
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(1992)
def x2(a, b): return a[..., 0] * b[..., 1] - a[..., 1] * b[..., 0]
W92 = json.load(open(HERE + "/world.json"))

# ================================================================ places: aerial pixels <-> model metres
def P2X(uv, h=0.0):
    """pixels (n, 2) seen at height h -> x, z (n, 2)"""
    uv = np.asarray(uv, float).reshape(-1, 2); h = np.broadcast_to(np.asarray(h, float), (len(uv),)); X = np.zeros((len(uv), 2))
    for _ in range(7):
        f = A.xz2px(X[:, 0], h, X[:, 1]); a = A.xz2px(X[:, 0] + 1, h, X[:, 1]) - f; b = A.xz2px(X[:, 0], h, X[:, 1] + 1) - f; e = uv - f
        det = a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]; X = X + np.c_[(e[:, 0] * b[:, 1] - e[:, 1] * b[:, 0]) / det, (a[:, 0] * e[:, 1] - a[:, 1] * e[:, 0]) / det]
    return X

# ================================================================ heights: today's ground without its buildings, smoothed inside each piece of land
import terrain
# The model of the ground is turned 8.5 degrees from true north; the land's heights, streets, houses and hills are north-up. Three streets of the aerial against the street map (8.3 to 8.9), the 2022 fence against
# 1992's (7.5), the 2022 goals against the 1990 broadcast's (8.3), Mount Wellington's skyline in the 2023 photo (8.4 to 8.6) and the shape audit of 22 November (7.7) all say so. M2T: model metres -> north-up; T2M: back.
TURN, SHIFT = math.radians(8.5), np.array([3.19, -.96]); _ct, _st9 = math.cos(TURN), math.sin(TURN); _RT = np.array([[_ct, _st9], [-_st9, _ct]])
def M2T(P): return np.asarray(P, float) @ _RT + SHIFT
def T2M(P): return (np.asarray(P, float) - SHIFT) @ _RT.T
class Land:
    """the measured land heights, asked for in model metres (x, -z)"""
    def __init__(s, g): s.g = g
    def height(s, x, y): x, y = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float)); W = M2T(np.stack([x.ravel(), -y.ravel()], -1)); return np.asarray(s.g.height(W[:, 0], -W[:, 1]), float).reshape(x.shape)
def turned(name, root=BASE):
    """a copy of a backdrop file with every node turned into the model's frame"""
    b = open(root + name, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); o = T2M([[0, 0]])[0]
    for i in j["scenes"][j.get("scene", 0)]["nodes"]: x = j["nodes"][i]; assert not {"matrix", "rotation", "translation", "scale"} & set(x); x["rotation"] = [0, math.sin(TURN / 2), 0, math.cos(TURN / 2)]; x["translation"] = [float(o[0]), 0, float(o[1])]
    t = json.dumps(j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4); r = b[20 + n:]; p = OUT + "turned_" + name; open(p, "wb").write(struct.pack("<III", 0x46546C67, 2, 20 + len(t) + len(r)) + struct.pack("<II", len(t), 0x4E4F534A) + t + r); q = Kit(p); os.remove(p); return q
G0 = Land(terrain.load("north_hobart")); STEP, HALF = .5, 260.0; N = int(2 * HALF / STEP) + 1
gx = np.linspace(-HALF, HALF, N); GX, GZ = np.meshgrid(gx, gx); DEM = np.asarray(G0.height(GX.ravel(), -GZ.ravel()), float).reshape(N, N)
def samp(F, x, z): return map_coordinates(F, [(np.asarray(z, float) + HALF) / STEP, (np.asarray(x, float) + HALF) / STEP], order=1, mode="nearest")
def inside(P, x=GX, z=GZ): return shapely.contains_xy(P, x, z)
def smooth(F, M, s): w = gaussian_filter(M.astype(float), s / STEP); return np.where(w > 1e-4, gaussian_filter(np.where(M, F, 0), s / STEP) / np.maximum(w, 1e-4), F)
FENCE = Polygon([(p[0], -p[1]) for p in W92["fences"][0]["xy"]])
def poly0(px, F=DEM):
    """a ground outline from pixels: the height under each corner found by going back and forth a few times"""
    h = np.zeros(len(px))
    for _ in range(5): X = P2X(px, h); h = samp(F, X[:, 0], X[:, 1])
    P = Polygon(X); return P if P.is_valid else P.buffer(0)
GND, BOWL = poly0(R.GROUND), poly0(R.BOWL); COURT = {k: poly0(v) for k, v in R.COURTS.items()}
REGION = Polygon(P2X([(-70, -70), (5070, -70), (5070, 4070), (-70, 4070)], samp(DEM, *P2X([(-70, -70), (5070, -70), (5070, 4070), (-70, 4070)]).T)))
BOWL = BOWL.difference(GND); mG, mB = inside(GND), inside(BOWL)
OUTH = smooth(DEM, ~(mG | mB), 2.2)
# inside the ground: level with the field at the fence (the match is played on a flat field), the real slope from 25 m out
_b = np.array(FENCE.exterior.coords)[:-1]; _t = np.linspace(0, FENCE.exterior.length, 400, endpoint=False); _fp = np.array([FENCE.exterior.interpolate(t).coords[0] for t in _t]); _fh = samp(gaussian_filter(DEM, 4), _fp[:, 0], _fp[:, 1])
from scipy.spatial import cKDTree
_d, _i = cKDTree(_fp).query(np.c_[GX.ravel(), GZ.ravel()]); DF = _d.reshape(N, N); near = gaussian_filter(_fh[_i].reshape(N, N), 5)
def ss(t): t = np.clip(t, 0, 1); return t * t * (3 - 2 * t)
GNDH = smooth(DEM, mG | inside(FENCE), 2.0) - near * (1 - ss((DF - 2) / 26)); GNDH = GNDH * ss((DF + .5) / 5)
BOWLH = smooth(DEM, mB, 1.6); CH = {k: float(np.median(DEM[inside(P.buffer(-2))])) for k, P in COURT.items()}
print("greens at", {k: round(v, 2) for k, v in CH.items()})

# the ground's stands and terraces: the land stops under them, and meets the terrace's back edge
k = Kit(BASE + "north_hobart.glb")
def foot(nodes, mats=("tread", "concrete", "cladding_grey", "render_cream", "brick")):
    q = [Polygon(t[:, [0, 2]]).buffer(.02) for n in nodes for m in mats for p in k.find(n, m) for t in p.V[p.keep] if abs(x2(t[1, [0, 2]] - t[0, [0, 2]], t[2, [0, 2]] - t[0, [0, 2]])) > 1e-3]
    U = unary_union(q).buffer(.15).buffer(-.15); return max(U.geoms, key=lambda g: g.area) if U.geom_type == "MultiPolygon" else U
STAND = {n: Polygon(foot([n]).exterior) for n in ("north_terrace", "east_bank", "letitia", "lewis", "ryde", "se", "gor_walls")}
WB_Y0, WB_R = 2.85, .345
def west():
    """the west terrace's outline: front edge, both ends, 0.45 m past the street wall's middle (the land stops 0.45 m inside)"""
    w = P2X(R.WB_WALL, 8.0); f = P2X(R.WB_FRONT, WB_Y0); d = np.gradient(w, axis=0); n = np.c_[-d[:, 1], d[:, 0]] / np.linalg.norm(d, axis=1, keepdims=True); n *= np.sign((n * (w - f[4])).sum(1))[:, None]; w = w + n * .45
    e = P2X([L[0] for L in R.WB_LINES[:8]], [WB_Y0 + WB_R * (i + 1) for i in range(8)]); top = np.array([*P2X([(4112, 2291)], WB_Y0), (-87.10, 45.62), (-100.05, 57.05)]); return Polygon([*f, *top, *w, *e[::-1]]).buffer(0)
STAND["east_bank"] = west().union(STAND["lewis"].buffer(.05)).buffer(.02); STAND["east_bank"] = max(shapely.get_parts(STAND["east_bank"]), key=lambda g: g.area); STAND["east_bank"] = Polygon(STAND["east_bank"].exterior)
print({a: round(b.area) for a, b in STAND.items()})
# the Ryde Street stand from the 1992 aerial and the 1990 broadcast's heights: front eave's south-west end, along it, back from it, length, depth; the steps down at its ends
_ry = P2X([(2967, 960), (2457, 957), (2462, 829), (2968, 833)], 4.8); RYA = _ry[0]; RYT = _ry[1] - _ry[0]; RYL = float(np.linalg.norm(RYT)); RYT /= RYL; RYN = np.array([-RYT[1], RYT[0]]); RYN = RYN if RYN @ (_ry[3] - _ry[0]) > 0 else -RYN; RYD = float(((_ry[2] - _ry[1]) @ RYN + (_ry[3] - _ry[0]) @ RYN) / 2)
def _st(uv, h): q = P2X([uv], h)[0] - RYA; return q @ RYT, q @ RYN
RSW = dict(s0=_st((2985, 926.7), 0)[1], s1=_st((2985, 865.6), -2.1)[1], w=.32 - .12 - _st((2999, 900), -1)[0], drop=2.1); RNE = dict(s0=_st((2445, 925.6), 0)[1], s1=_st((2448, 860), -1.65)[1], w=_st((2443, 915), -.3)[0] - RYL + .32 - .12, drop=1.65); print("ryde stand", round(RYL, 2), "x", round(RYD, 2), RSW, RNE)
STAND["ryde"] = Polygon([RYA + RYT * t + RYN * s for t, s in ((.2, .3), (RYL - .2, .3), (RYL - .2, RYD - .2), (.2, RYD - .2))])
def back(F, P, h, reach, far):
    """the land takes the height h along P's edge where it is more than `far` from the field's fence, and leaves it over `reach` m"""
    d = shapely.distance(shapely.points(GX, GZ), P); w = (1 - ss(d / reach)) * ss((DF - far) / 3); return F * (1 - w) + h * w
GNDH = back(GNDH, STAND["north_terrace"], 2.70, 7.0, 6.0)
for n in ("se", "gor_walls", "letitia"):
    d = shapely.distance(shapely.points(GX, GZ), STAND[n]); GNDH = np.where(d < 2.5, np.maximum(GNDH, -.02 * 0 + 0.0), GNDH)
# beside and behind the Ryde stand the land goes down with the steps to the gates
_q = np.stack([GX - RYA[0], GZ - RYA[1]], -1); _t, _s = _q @ RYT, _q @ RYN
for e_, R_, sg in ((_t < RYL / 2, RSW, -1), (_t >= RYL / 2, RNE, 1)):
    o_ = np.maximum(sg * (_t - (0 if sg < 0 else RYL)), 0); pr_ = -R_["drop"] * np.clip((_s - R_["s0"]) / (R_["s1"] - R_["s0"]), 0, 1) - .12 * ss((_s - R_["s0"] + .1) / .3); w_ = np.where(e_ & (_s > R_["s0"] - 1.5) & (_s < RYD + 2.2), 1 - ss((o_ - R_["w"] - .4) / 5.0), 0); GNDH = GNDH * (1 - w_) + pr_ * w_
# the path between the two terraces falls toward the Gorringe stand, whose foot is 1.6 m above the field (2023 photo solved on the goal posts)
def path_y(z): return np.interp(z, [12, 20, 26, 31, 37, 42, 47, 53, 60], [2.70, 2.62, 2.40, 2.15, 1.80, 1.60, 1.50, 1.50, 1.55])
_pw = 1 - ss(np.maximum(shapely.distance(shapely.points(GX, GZ), LineString(P2X([(3617, 2800), (3760, 2650), (3860, 2530), (3950, 2420), (4010, 2320), (4050, 2230), (4085, 2120)], 1.5))) - 5.0, 0) / 2.5) * 1.0; _pw = _pw * ss((GZ - 8) / 8) * ss((DF - 1.5) / 3); GNDH = GNDH * (1 - _pw) + path_y(GZ) * _pw
# before the Gorringe stand the asphalt lies 1.6 m above the field: three concrete steps up from the fence, the ramps of the race at their ends, two steps down to the yard at the south-east.
# GL and GW: the stand's own frame, x along its front from the Ryde Street end, y back from the eave (gor.py)
GOR_Y = 1.6
def GL(X): X = np.asarray(X, float).reshape(-1, 2); a, b = X[:, 0] + 59.09, X[:, 1] - 75.66; return np.c_[-.6672 * a - .7448 * b, -.7448 * a + .6672 * b]
def GW(x, y): x, y = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float)); return np.stack([-59.09 - .6672 * x - .7448 * y, 75.66 - .7448 * x + .6672 * y], -1)
def _off(P):
    fb = FENCE.buffer(.30).exterior; return np.array([p if not Polygon(fb).contains(Point(p)) else np.array(fb.interpolate(fb.project(Point(p))).coords[0]) for p in P])
def _fine(P, m=5): t = np.linspace(0, len(P) - 1, (len(P) - 1) * m + 1); return np.c_[np.interp(t, np.arange(len(P)), P[:, 0]), np.interp(t, np.arange(len(P)), P[:, 1])]
STRIPS = [(_off(_fine(P2X(R.STRIP_IN, .4))), _fine(P2X(R.STRIP_OUT, 1.1)), 3), (_fine(P2X(R.STRIP2_IN, .7)), _fine(P2X(R.STRIP2_OUT, 1.2)), 2)]      # field side, stand side, steps
PLAT = Polygon(np.r_[GW([41.5, 43.4, 39.6, 37.5, 0], [.6, -1.5, -6.4, -12, -12]), STRIPS[1][1], GW([-9.6], [.6])])
_gl = GL(np.c_[GX.ravel(), GZ.ravel()]).reshape(N, N, 2); _gp = GL(np.concatenate([P2X(B, 2.62) for B in R.BOXES])); _side = lambda p, q: ((_gl[..., 0] - p[0]) * (q[1] - p[1]) - (_gl[..., 1] - p[1]) * (q[0] - p[0])) / np.hypot(*(q - p)); _s1 = _side(_gp[1], _gp[2]); _s2 = _side(_gp[4], _gp[7])
_sg = lambda p, q: np.sign((20 - p[0]) * (q[1] - p[1]) - (-5 - p[1]) * (q[0] - p[0])); _m1, _m2 = _s1 * _sg(_gp[1], _gp[2]), _s2 * _sg(_gp[4], _gp[7]); _gm = ss((np.minimum(_m1, _m2) - .15) / .9)
_run = np.maximum(-1.7 - _gl[..., 1], 0); _hs = np.where(DF < 2.35, 1.25 * DF / 2.35, 1.25 + (GOR_Y - 1.25) * np.clip((DF - 2.35) / np.maximum(DF - 2.35 + _run, 1e-3), 0, 1)); _hg = np.interp(DF, [0, 3.7, 8.9], [0, .56, GOR_Y]); _hp = np.where(_run <= 0, np.where(DF > 5, GOR_Y, _hg), _hg * (1 - _gm) + _hs * _gm)
_dp = shapely.distance(shapely.points(GX, GZ), PLAT); _fw = 1 - ss((_dp - 1.5) / 6.0); _fw = np.where(inside(STAND["north_terrace"].buffer(1.0)), 0, _fw); _dn = .52 * np.clip(_dp / 1.4, 0, 1) * ss(-_gl[..., 0] / 1.5) * ss((-.3 - _gl[..., 1]) / 1.2); GNDH = GNDH * (1 - _fw) + (_hp - _dn) * _fw
GNDH = np.where(inside(FENCE), 0, gaussian_filter(np.where(inside(FENCE), 0, GNDH), 1.2))

# the backdrop's land along the edge of the patch: its own heights there
B1 = turned("north_hobart_backdrop_part1.glb"); bg = B1.find("bg_near_ground", "ground")[0]; RV = np.array(REGION.exterior.coords)[:-1]
def cut_edge():
    """every place where a triangle side of the backdrop's land crosses the patch's edge, in order: x, z, y"""
    V = bg.V; near_ = (np.abs(V[:, :, [0, 2]]).max((1, 2)) < 330); V = V[near_]; E = np.concatenate([V[:, [0, 1]], V[:, [1, 2]], V[:, [2, 0]]]); a, b = E[:, 0], E[:, 1]; out = []
    for i in range(4):
        p, q = RV[i], RV[(i + 1) % 4]; r = q - p; s = (b - a)[:, [0, 2]]; den = r[0] * s[:, 1] - r[1] * s[:, 0]; ok = np.abs(den) > 1e-9; w = a[:, [0, 2]] - p
        t = np.where(ok, (w[:, 0] * s[:, 1] - w[:, 1] * s[:, 0]) / np.where(ok, den, 1), -1); u = np.where(ok, (w[:, 0] * r[1] - w[:, 1] * r[0]) / np.where(ok, den, 1), -1); g = ok & (t >= 0) & (t <= 1) & (u >= 0) & (u <= 1)
        y = a[g, 1] + u[g] * (b - a)[g, 1]; o = np.argsort(t[g]); tt, yy = t[g][o], y[o]; keep = np.r_[True, np.diff(tt) > 1e-5]; tt, yy = tt[keep], yy[keep]
        out.append((tt, p + tt[:, None] * r, yy))
    return out
EDGE = cut_edge(); EP = np.concatenate([e[1] for e in EDGE]); EY = np.concatenate([e[2] for e in EDGE]); print("edge", len(EP), "places, heights", EY.min().round(1), EY.max().round(1))
# corner heights: from the triangle holding the corner
def bg_h(x, z):
    V = bg.V; o = (V[:, :, 0].min(1) <= x) & (V[:, :, 0].max(1) >= x) & (V[:, :, 2].min(1) <= z) & (V[:, :, 2].max(1) >= z)
    for t in V[o]:
        a, b, c = t[:, [0, 2]]; m = np.array([b - a, c - a]).T
        if abs(np.linalg.det(m)) < 1e-9: continue
        u, v = np.linalg.solve(m, np.array([x, z]) - a)
        if u > -1e-6 and v > -1e-6 and u + v < 1 + 1e-6: return t[0, 1] + u * (t[1, 1] - t[0, 1]) + v * (t[2, 1] - t[0, 1])
CY = [bg_h(*p) for p in RV]; print("corners", np.round(CY, 2)); EP = np.r_[EP, RV]; EY = np.r_[EY, CY]
_s = np.array([REGION.exterior.project(Point(p)) for p in EP]); _o = np.argsort(_s); ES, EHY = _s[_o], EY[_o]; _o = np.r_[True, np.diff(ES) > 1e-6]; ES, EHY = ES[_o], EHY[_o]; EL = REGION.exterior.length
def edge_h(p): s = shapely.line_locate_point(REGION.exterior, shapely.points(p)); return np.interp(s, np.r_[ES[-1] - EL, ES, ES[0] + EL], np.r_[EHY[-1], EHY, EHY[0]])
_dE = shapely.distance(shapely.points(GX, GZ), REGION.exterior); _w = 1 - ss(_dE / 14); _eh = edge_h(np.c_[GX.ravel(), GZ.ravel()]).reshape(N, N); OUTH = OUTH * (1 - _w) + _eh * _w

ZN = ["out", "gnd", "bowl", "A", "B", "C"]
def Hz(zone, x, z):
    if zone in CH: return np.full(np.shape(x), CH[zone])
    return samp({"out": OUTH, "gnd": GNDH, "bowl": BOWLH}[zone], x, z)
def zone_at(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float); q = np.zeros(x.shape, int); q[shapely.contains_xy(GND, x, z)] = 1; q[shapely.contains_xy(BOWL, x, z)] = 2
    for i, c in enumerate("ABC"): q[shapely.contains_xy(COURT[c], x, z)] = 3 + i
    return q
def land_h(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float); q = zone_at(x, z); y = np.zeros(x.shape)
    for i, n in enumerate(ZN):
        if (q == i).any(): y[q == i] = Hz(n, x[q == i], z[q == i])
    return y
def onland(px, up=0.0):
    """pixels of things standing on the land (n, 2), `up` m above it -> x, y, z"""
    h = np.zeros(len(np.asarray(px).reshape(-1, 2)))
    for _ in range(6): X = P2X(px, h + up); h = land_h(X[:, 0], X[:, 1])
    return np.c_[X[:, 0], h, X[:, 1]]
def gpoly(px): P = Polygon(onland(px)[:, [0, 2]]); return P if P.is_valid else P.buffer(0)

# ================================================================ paints
def tiling(n, scales, seed):
    r = np.random.default_rng(seed); f = np.fft.fftfreq(n) * n; K = np.hypot(*np.meshgrid(f, f)); out = np.zeros((n, n))
    for wave, amp in scales: a = np.fft.ifft2(np.fft.fft2(r.standard_normal((n, n))) * np.exp(-((K - n / wave) / (n / wave * .45)) ** 2)).real; out += a / a.std() * amp
    return out
def png(g, tint=(1, 1, 1)):
    im = np.clip(g[..., None] * np.array(tint) * 255 if g.ndim == 2 else g * 255, 0, 255).astype("u1"); b = io.BytesIO(); Image.fromarray(im).save(b, "PNG", optimize=True); return b.getvalue(), float(((im / 255.) ** 2.2).mean())
MEAN = {}
def paint(name, g, rough, tint=(1, 1, 1)): b, m = png(g, tint); MEAN[name] = m; k.paint(name, (255, 255, 255), rough=rough, tex=b)
_aer9 = np.asarray(Image.open(os.path.join(os.path.dirname(OUT.rstrip("/")), "aer_cc.png")).convert("RGB"))
def AERC(x, z): q = np.round(np.asarray(A.xz2px(x, 3.0, z)).reshape(-1, 2)).astype(int); return _aer9[q[:, 1].clip(0, 3999), q[:, 0].clip(0, 4999)].astype(float)
hard = .86 + tiling(512, [(3, .035), (7, .02), (40, .012)], 1); hard += (np.random.default_rng(3).random((512, 512)) > .992) * .07; paint("nh_hard", np.clip(hard, 0, 1), .95)
soft = .82 + tiling(512, [(4, .05), (11, .05), (45, .03)], 2); paint("nh_soft", np.clip(soft, 0, 1), 1.0)
# sealed ground: dark binder with pale stones showing, four metres a sheet (the bank and the yard are one sheet of asphalt in the 1992 aerial, in the 2023 photo too)
_ra9 = np.random.default_rng(8); asph = .74 + tiling(1024, [(3, .055), (6, .05), (14, .03), (90, .022)], 8); asph += (tiling(1024, [(5, 1.0)], 9) > 2.05) * .16 - (tiling(1024, [(7, 1.0)], 10) > 2.2) * .2; paint("nh_asph", np.clip(asph, 0, 1), .96)
yy, xx = np.mgrid[0:256, 0:256]; b = np.full((256, 256), .93); q = (yy % 32); b -= .30 * np.exp(-((q - 31) / 1.6) ** 2) + .05 * (q / 32.); b += tiling(256, [(6, .008)], 4); paint("nh_board", np.clip(b, 0, 1), .85)       # laps, 8 to the tile of 1.2 m
row = yy // 16; bx = (xx + (row % 2) * 24) % 48; m = ((yy % 16) < 2) | (bx < 2); t = np.random.default_rng(5).normal(0, .05, (16, 12))[row % 16, ((xx + (row % 2) * 24) // 48) % 6]; g = np.where(m, .97, .80 + t); paint("nh_brick", np.clip(g + tiling(256, [(4, .015)], 6), 0, 1), .92)    # 16 courses to 1.376 m, 5.33 bricks
g = .84 + .10 * np.sin(xx / 256 * 2 * np.pi * 8) + tiling(256, [(50, .012)], 7); paint("nh_iron", np.clip(g, 0, 1), .9)                 # ribs, 8 to 0.61 m
g = .86 - .22 * np.exp(-(((yy % 32) - 30) / 2.0) ** 2) + .05 * np.sin(xx / 256 * 2 * np.pi * 8) + tiling(256, [(9, .02)], 8); paint("nh_tile", np.clip(g, 0, 1), .85)   # 8 courses to 2.6 m
k.paint("nh_plain", (255, 255, 255), rough=.85); MEAN["nh_plain"] = 1.0
k.paint("glass_nh", (58, 66, 74), rough=.15); MEAN["glass_nh"] = 1.0
w = np.zeros((64, 64, 4), "u1"); u, v = np.meshgrid(np.arange(64), np.arange(64)); wire = (np.abs((u + v) % 16 - 8) > 6.6) | (np.abs((u - v) % 16 - 8) > 6.6); w[..., :3] = 255; w[..., 3] = wire * 255; bb = io.BytesIO(); Image.fromarray(w, "RGBA").save(bb, "PNG"); k.paint("nh_wire", (255, 255, 255), rough=.7, tex=bb.getvalue(), cut=True); MEAN["nh_wire"] = 1.0
def tosrgb(l): l = np.clip(l, 0, 1); return 255 * np.where(l <= .0031308, l * 12.92, 1.055 * l ** (1 / 2.4) - .055)
def tolin(c): c = np.asarray(c, float) / 255; return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
COUNT = {}
def put(mat, tris, col, uv=None, node="nh_town"):
    tris = np.asarray(tris, float).reshape(-1, 3, 3)
    if not len(tris): return
    c = np.broadcast_to(np.asarray(col, float) if np.ndim(col) == 1 else np.asarray(col, float).reshape(-1, 3, 3), (len(tris), 3, 3)); c = tosrgb(tolin(c) / MEAN[mat]); k.add(mat, tris, uv, node, c); COUNT[node] = COUNT.get(node, 0) + len(tris)
def field(m, seed): F = gaussian_filter(np.random.default_rng(seed).standard_normal((N, N)), m / STEP, mode="wrap"); return F / F.std()
N1, N2, N3 = field(7, 11), field(2.6, 12), field(18, 13)

# ================================================================ the land
CL = dict(lot=("nh_soft", (112, 100, 68), .16, 0), apron=("nh_asph", (87, 82, 74), .075, 0), paving=("nh_hard", (106, 104, 99), .08, 0), road=("nh_hard", (101, 100, 94), .045, -.12), foot=("nh_hard", (108, 105, 98), .06, 0),
          kerb=("nh_hard", (159, 162, 139), .05, .01), bank=("nh_soft", (110, 99, 81), .22, 0), concrete=("nh_hard", (141, 129, 119), .10, .02), pale=("nh_hard", (129, 122, 115), .09, 0), gravel=("nh_hard", (150, 134, 108), .12, 0),
          garden=("nh_soft", (88, 74, 56), .25, 0), lane=("nh_hard", (111, 110, 100), .10, 0), drive=("nh_hard", (115, 104, 100), .05, -.10), paving_red=("nh_hard", (153, 131, 122), .06, 0), lawn=("nh_soft", (84, 94, 62), .14, 0),
          lawn_dry=("nh_soft", (122, 110, 68), .18, 0), yard=("nh_hard", (107, 104, 96), .09, 0), verge=("nh_soft", (124, 92, 72), .2, 0), bare=("nh_soft", (124, 102, 88), .18, 0), court=("nh_soft", (112, 103, 88), .05, 0), ditch=("nh_hard", (92, 84, 62), .1, -.14), edge=("nh_soft", (111, 102, 85), .12, .03))
CN = list(CL); LAYER = []       # (class, polygon), later ones over earlier ones
far = 420
BL = [gpoly(p) for p in ([*R.ARG_R[:-1], *R.RYDE_F, (4830, -far), (447, -far)], [*R.RYDE_N, (4060, 4000 + far), (2400, 4000 + far), *R.ARG_R2[::-1]], [*R.ARG_L, (-far, 2198), (-far, -far), (212, -far)], [*R.ARG_L2, (-far, 3908), (-far, 2268)], [*R.LET_R, (4350, 4000 + far), (5000 + far, 4000 + far), (5000 + far, 748)], [(4965, -far), *R.LET_FAR, (5000 + far, 650), (5000 + far, -far)])]
LAYER.append(("lot", REGION)); LAYER.append(("road", REGION.difference(unary_union(BL))))
for b in BL: LAYER.append(("foot", b.difference(b.buffer(-3.3)).intersection(REGION)))
LAYER += [("apron", GND), ("paving", BOWL)]
for c, p in R.LAND: LAYER.append((c, gpoly(p)))
for b in BL: LAYER.append(("kerb", b.difference(b.buffer(-.42)).intersection(REGION)))
for c, P in COURT.items(): LAYER += [("concrete", P), ("ditch", P.buffer(-.55)), ("court", P.buffer(-.95))]
LAYER.append(("edge", FENCE.buffer(.05)))
GFRONT = LineString([(-59.9, 76.1), (-86.9, 45.9)]).buffer(3.0, cap_style="flat"); STEPS = [Polygon([RYA + RYT * t + RYN * s_ for t, s_ in ((t0, R_["s0"]), (t1, R_["s0"]), (t1, R_["s1"]), (t0, R_["s1"]))]) for t0, t1, R_ in ((.2 - RSW["w"], .2, RSW), (RYL - .2, RYL - .2 + RNE["w"], RNE))]; HOLE = [FENCE.buffer(-.55), *STEPS, *[Polygon(np.r_[I_, O_[::-1]]).buffer(0) for I_, O_, _ in STRIPS]] + [P.buffer(-.45).difference(GFRONT) if n == "gor_walls" else P.buffer(-.45) for n, P in STAND.items()]
TERR = unary_union(HOLE)
print("land outlines", len(LAYER))
ring = LineString(np.r_[[REGION.exterior.interpolate(s).coords[0] for s in ES], [REGION.exterior.interpolate(ES[0]).coords[0]]])
cell = 48; lines = [ring]
for u in np.arange(-72, 5080, cell): lines.append(LineString(P2X([(u, -90), (u, 4090)])).intersection(REGION))
for v in np.arange(-72, 4080, cell): lines.append(LineString(P2X([(-90, v), (5090, v)])).intersection(REGION))
for _, P in LAYER[1:]: lines.append(P.boundary.intersection(REGION))
for sg, R_ in ((-1, RSW), (1, RNE)):
    t0 = .2 if sg < 0 else RYL - .2; L_ = lambda t, s_: RYA + RYT * t + RYN * s_
    for f_ in np.linspace(0, 1, 5): v_ = R_["s0"] + (R_["s1"] - R_["s0"]) * f_; lines.append(LineString([L_(t0, v_), L_(t0 + sg * (R_["w"] + 6), v_)]))
    for w_ in (R_["w"] + 1.5, R_["w"] + 3, R_["w"] + 4.5): lines.append(LineString([L_(t0 + sg * w_, R_["s0"] - 1), L_(t0 + sg * w_, RYD + .5)]))
lines += [GND.boundary, BOWL.boundary, TERR.boundary] + [P.boundary for P in COURT.values()]
faces = np.array(list(polygonize(shapely.union_all([l.simplify(.02) if l is not ring else l for l in lines], grid_size=.001)))); rp = shapely.point_on_surface(faces); fx, fz = shapely.get_x(rp), shapely.get_y(rp)
ok = shapely.contains_xy(REGION, fx, fz) & ~shapely.contains_xy(TERR, fx, fz); faces, fx, fz = faces[ok], fx[ok], fz[ok]
fc = np.zeros(len(faces), int)
for c, P in LAYER:
    if not P.is_empty: shapely.prepare(P); fc[shapely.contains_xy(P, fx, fz)] = CN.index(c)
fzn = zone_at(fx, fz)
tr = shapely.constrained_delaunay_triangles(faces); tg, ti = shapely.get_parts(tr, return_index=True); TV = shapely.get_coordinates(shapely.get_exterior_ring(tg)).reshape(-1, 4, 2)[:, :3]
ar = x2(TV[:, 1] - TV[:, 0], TV[:, 2] - TV[:, 0]); TV = np.where((ar > 0)[:, None, None], TV[:, ::-1], TV)          # wound to face up (x, z with z to the south)
TZ, TC = fzn[ti], fc[ti]; dz = np.array([CL[c][3] for c in CN])
def lay(x, z, zone, cls):
    y = np.zeros(x.shape)
    for i, n in enumerate(ZN):
        g = zone == i
        if g.any(): y[g] = Hz(n, x[g], z[g])
    e = shapely.distance(shapely.points(x, z), REGION.exterior); onb = e < .004
    if onb.any(): y[onb] = edge_h(np.c_[x[onb], z[onb]])
    return y + dz[cls] * ss(e / 6)
X, Z = TV[:, :, 0], TV[:, :, 1]; Y = lay(X.ravel(), Z.ravel(), np.repeat(TZ, 3), np.repeat(TC, 3)).reshape(-1, 3); V3 = np.stack([X, Y, Z], 2)
def slope(F): gy, gx_ = np.gradient(gaussian_filter(F, 2), STEP); return gx_, gy
SL = {"out": slope(OUTH), "gnd": slope(GNDH), "bowl": slope(BOWLH)}
NM = np.zeros((len(V3), 3, 3)); NM[..., 1] = 1
for i, n in enumerate(ZN[:3]): g = TZ == i; NM[g, :, 0] = -samp(SL[n][0], X[g], Z[g]); NM[g, :, 2] = -samp(SL[n][1], X[g], Z[g])
NM /= np.linalg.norm(NM, axis=2, keepdims=True)
base = np.array([CL[c][1] for c in CN], float)[TC][:, None]; am = np.array([CL[c][2] for c in CN])[TC][:, None]
sh = 1 + am * (.55 * samp(N1, X, Z) + .30 * samp(N2, X, Z) + .35 * samp(N3, X, Z)); col = base * sh[..., None]
# grass comes and goes in the lots; the yard's asphalt is patched, paler where the cars turn, gravel along the field's fence
g = TC == CN.index("lot"); t = np.clip(.5 + .5 * samp(N2, X, Z) + .4 * samp(N1, X, Z), 0, 1)[..., None]; col = np.where(g[:, None, None], (np.array((82, 90, 58)) * t + np.array((132, 116, 88)) * (1 - t)) * (1 + .06 * samp(N2, X, Z))[..., None], col)
_im = np.asarray(Image.open(io.BytesIO(B1.raw(B1.j["images"][(lambda t: t.get("source", t.get("extensions", {}).get("EXT_texture_webp", {}).get("source")))(B1.j["textures"][next(m for m in B1.j["materials"] if m["name"] == "ground")["pbrMetallicRoughness"]["baseColorTexture"]["index"]])]["bufferView"]))).convert("RGB")).astype(float); _uv = B1.acc(bg.src["attributes"]["TEXCOORD_0"])[bg.T].astype(float)
_nb = np.abs(bg.V[:, :, [0, 2]]).max((1, 2)) < 330; _bt = shapely.STRtree(shapely.points(bg.V[_nb].mean(1)[:, [0, 2]])); _uc = _uv[_nb].mean(1)
def bgcol(x, z): i = _bt.nearest(shapely.points(x, z)); u = _uc[i] % 1; return _im[np.clip((u[:, 1] * _im.shape[0]).astype(int), 0, _im.shape[0] - 1), np.clip((u[:, 0] * _im.shape[1]).astype(int), 0, _im.shape[1] - 1)]
_e = shapely.distance(shapely.points(X.ravel(), Z.ravel()), REGION.exterior).reshape(X.shape); _g = _e < 16; _bc = np.zeros(col.shape); _bc[_g] = bgcol(X[_g], Z[_g]); print("backdrop land beside the patch", _bc[_g].mean(0).round()); _t = ((1 - ss(_e / 16)) * ~np.isin(TC, [CN.index(c) for c in ("road", "foot", "kerb")])[:, None])[..., None]; col = col * (1 - _t) + _bc * _t
g = np.isin(TC, [CN.index("apron")]); dfe = samp(DF, X, Z); t = (1 - ss((dfe - .4) / 1.6))[..., None] * .55; col = np.where(g[:, None, None], col * (1 - t) + np.array((112, 102, 84)) * t, col)
print("apron in the aerial, by side", [(s_, np.median(np.array(A9)[g & (np.arctan2(Z.mean(1), X.mean(1)) // (math.pi / 4) == s_)], 0).round().tolist()) for s_ in range(-4, 4) if (g & (np.arctan2(Z.mean(1), X.mean(1)) // (math.pi / 4) == s_)).any()] if (A9 := AERC(X.mean(1), Z.mean(1))) is not None else 0)
for c_, q_ in dict(A=.96, B=1.02, C=1.13).items(): g = (TC == CN.index("court")) & (TZ == ZN.index(c_)); col[g] *= q_
col = np.clip(col, 8, 250); UV = np.stack([X, Z], 2) / 4.0
for m in ("nh_hard", "nh_soft", "nh_asph"):
    g = np.array([CL[c][0] == m for c in CN])[TC]; c = tosrgb(tolin(col[g]) / MEAN[m]); C = np.asarray(_lin(c.ravel())).reshape(-1, 3, 3); k.new.setdefault(("nh_land", m, True), []).append((V3[g], NM[g], UV[g], C)); COUNT["nh_land"] = COUNT.get("nh_land", 0) + int(g.sum())
# the steps between two pieces of land: kerbs, retaining walls, the greens' edges
E = np.concatenate([np.stack([V3[:, a], V3[:, b]], 1) for a, b in ((0, 1), (1, 2), (2, 0))]); ET = np.tile(np.arange(len(V3)), 3); q = np.round(E[:, :, [0, 2]] * 1000).astype(int); sw = (q[:, 0, 0] > q[:, 1, 0]) | ((q[:, 0, 0] == q[:, 1, 0]) & (q[:, 0, 1] > q[:, 1, 1])); E[sw] = E[sw][:, ::-1]; q[sw] = q[sw][:, ::-1]
o = np.lexsort(q.reshape(-1, 4).T); qs = q.reshape(-1, 4)[o]; same = (qs[1:] == qs[:-1]).all(1); i, j = o[:-1][same], o[1:][same]; dy = E[i][:, :, 1] - E[j][:, :, 1]; g = np.abs(dy).max(1) > .012; i, j, dy = i[g], j[g], dy[g]
wq = np.concatenate([np.stack([E[i][:, 0], E[i][:, 1], E[j][:, 1]], 1), np.stack([E[i][:, 0], E[j][:, 1], E[j][:, 0]], 1)]); big = np.tile(np.abs(dy).max(1) > .25, 2); L = np.linalg.norm(wq[:, 1] - wq[:, 0], axis=1) > 1e-3
put("nh_plain", wq[~big & L], (168, 156, 134), node="nh_land"); wb = wq[big & L]; put("nh_hard", wb, (150, 136, 116), uv=np.stack([(wb[..., 0] + wb[..., 2]) / 4, wb[..., 1] / 4], 2), node="nh_land")
# where the land stands above a terrace's end or back it is held by a concrete face
_one = np.ones(len(o), bool); _w = np.flatnonzero(same); _one[_w] = False; _one[_w + 1] = False; _oe = E[o[_one]]; _mp = shapely.points(_oe.mean(1)[:, [0, 2]]); _hb = unary_union([STAND[n].buffer(-.45) for n in ("east_bank", "lewis", "north_terrace", "letitia", "gor_walls")]).boundary; _g = (shapely.distance(_mp, _hb) < .03) & (_oe[..., 1].max(1) > .5); _oe = _oe[_g]
_dn = _oe.copy(); _dn[..., 1] = np.maximum(_oe[..., 1] - 3.2, -.3); _rq = np.concatenate([np.stack([_oe[:, 0], _oe[:, 1], _dn[:, 1]], 1), np.stack([_oe[:, 0], _dn[:, 1], _dn[:, 0]], 1)]); put("nh_hard", _rq, (150, 140, 120), uv=np.stack([(_rq[..., 0] + _rq[..., 2]) / 4, _rq[..., 1] / 4], 2), node="nh_land"); print("held edges", int(_g.sum()))
lone = len(qs) - 2 * same.sum(); print("land", COUNT, "steps", int(g.sum()), "tall", int(big.sum() // 2), "open edges", lone)
if "land" in sys.argv: k.drop("ground", ""); k.save(OUT + "north_hobart.glb"); sys.exit()

# ================================================================ buildings
UVS = {"nh_board": (1.2, 1.2), "nh_brick": (1.28, 1.376), "nh_iron": (.61, .61), "nh_tile": (2.4, 2.6), "nh_plain": (1, 1), "nh_hard": (4, 4), "nh_soft": (4, 4), "nh_asph": (4, 4)}
def v3(p, y): return np.array([p[0], y, p[1]], float)
def poly3(P): P = np.asarray(P, float); return np.array([[P[0], P[i], P[i + 1]] for i in range(1, len(P) - 1)])
def pane(mat, P, col, su, sv, o=None, node="nh_town"):
    """a flat face through P, its texture laid along su and sv (vectors)"""
    P = np.asarray(P, float); t = poly3(P); a, b = UVS.get(mat, (1, 1)); o = P[0] if o is None else o; put(mat, t, col, np.stack([(t - o) @ su / a, (t - o) @ sv / b], 2), node)
UP = np.array([0, 1., 0])
def sq(mat, a, b, y0, y1, col, node="nh_town"): d = (b - a) / max(np.linalg.norm(b - a), 1e-6); pane(mat, [v3(a, y0), v3(b, y0), v3(b, y1), v3(a, y1)], col, v3(d, 0), UP, node=node)
FR = (226, 222, 210)
def opening(a, d, n, s0, s1, h0, h1, kind, frame, door, node="nh_town"):
    """a window or a door: set back in the wall, with reveals, a frame, its bars and a sill"""
    dep = .10 if kind != "door" else .14; p = lambda s, h, q=0.0: v3(a + d * s - n * q, h)
    for x, y in (((s0, h0), (s0, h1)), ((s0, h1), (s1, h1)), ((s1, h1), (s1, h0)), ((s1, h0), (s0, h0))): put("nh_plain", quad(p(*x), p(*y), p(*y, dep), p(*x, dep)), np.array(frame) * .82, node=node)
    if kind == "door":
        ht = h1 - .38; put("nh_plain", quad(p(s0, h0, dep), p(s1, h0, dep), p(s1, ht, dep), p(s0, ht, dep)), door, node=node); put("glass_nh", quad(p(s0, ht + .06, dep), p(s1, ht + .06, dep), p(s1, h1, dep), p(s0, h1, dep)), (255, 255, 255), node=node)
        put("nh_plain", quad(p(s0, ht, dep - .03), p(s1, ht, dep - .03), p(s1, ht + .06, dep - .03), p(s0, ht + .06, dep - .03)), frame, node=node); return
    if kind == "roller": put("nh_plain", quad(p(s0, h0, dep), p(s1, h0, dep), p(s1, h1, dep), p(s0, h1, dep)), door, node=node); return
    put("glass_nh", quad(p(s0, h0, dep), p(s1, h0, dep), p(s1, h1, dep), p(s0, h1, dep)), (255, 255, 255), node=node); w = .06; q = dep - .03; F = []
    for x0, x1, y0, y1 in ((s0, s1, h0, h0 + w), (s0, s1, h1 - w, h1), (s0, s0 + w, h0 + w, h1 - w), (s1 - w, s1, h0 + w, h1 - w)): F.append(quad(p(x0, y0, q), p(x1, y0, q), p(x1, y1, q), p(x0, y1, q)))
    m = (h0 + h1) / 2; F.append(quad(p(s0 + w, m - .025, q), p(s1 - w, m - .025, q), p(s1 - w, m + .025, q), p(s0 + w, m + .025, q)))
    if s1 - s0 > 1.25: c = (s0 + s1) / 2; F.append(quad(p(c - .03, h0 + w, q), p(c + .03, h0 + w, q), p(c + .03, h1 - w, q), p(c - .03, h1 - w, q)))
    put("nh_plain", np.concatenate(F), frame, node=node); put("nh_plain", np.concatenate([quad(p(s0 - .06, h0 - .09, -.05), p(s1 + .06, h0 - .09, -.05), p(s1 + .06, h0, -.05), p(s0 - .06, h0, -.05)), quad(p(s0 - .06, h0, -.05), p(s1 + .06, h0, -.05), p(s1 + .06, h0, dep), p(s0 - .06, h0, dep))]), frame, node=node)
def wall(a, b, n, y0, y1, mat, col, ops=(), frame=FR, door=(92, 52, 42), node="nh_town"):
    a, b, n = (np.asarray(q, float) for q in (a, b, n)); L = np.linalg.norm(b - a); d = (b - a) / L; ys = sorted({y0, y1, *[o[2] for o in ops], *[o[3] for o in ops]})
    for ya, yb in zip(ys[:-1], ys[1:]):
        s = 0.0
        for o in sorted([o for o in ops if o[2] <= ya + 1e-6 and o[3] >= yb - 1e-6]) + [(L, L, 0, 0)]:
            if o[0] - s > 1e-3: P = [v3(a + d * s, ya), v3(a + d * o[0], ya), v3(a + d * o[0], yb), v3(a + d * s, yb)]; pane(mat, P, col, v3(d, 0), UP, o=v3(a, y0), node=node)
            s = o[1]
    for o in ops: opening(a, d, n, *o, frame, door, node)
def ring_edges(P):
    P = shapely.geometry.polygon.orient(P.simplify(.12), 1); C = np.array(P.exterior.coords)[:, :2]
    for a, b in zip(C[:-1], C[1:]):
        d = b - a; L = np.linalg.norm(d)
        if L > .05: yield a, b, np.array([d[1], -d[0]]) / L, L
class Wing:
    """a pitched roof over four eave corners (x, z): A end left and right, B end right and left; ends 'h' hipped, 'g' boarded gable, 'G' cream gable, 'P' parapet gable"""
    sh = (.42, .42)
    def __init__(s, c, ye, ea, eb, pitch): s.c = np.asarray(c, float); s.ye = ye; s.ea, s.eb = ea, eb; AL, AR, BR, BL = s.c; s.S = np.linalg.norm(AR - AL); s.ma, s.mb = (AL + AR) / 2, (BL + BR) / 2; s.L = np.linalg.norm(s.mb - s.ma); s.d = (s.mb - s.ma) / s.L; s.t = (AR - AL) / s.S; s.tan = math.tan(math.radians(pitch)); s.rise = s.S / 2 * s.tan; r = min(s.S / 2, s.L * .48); s.ra = s.ma + s.d * (r if ea == "h" else 0); s.rb = s.mb - s.d * (r if eb == "h" else 0)
    def y(s, x, z):
        q = np.stack([np.asarray(x, float), np.asarray(z, float)], -1) - s.c[0]; t, l = q @ s.t, q @ s.d; m = np.minimum(t, s.S - t); m = np.minimum(m, l if s.ea == "h" else 1e9); m = np.minimum(m, s.L - l if s.eb == "h" else 1e9); return s.ye + np.where(m >= -.01, m * s.tan, -99)
    def build(s, mat, col, wmat, wcol, trim, node="nh_town"):
        AL, AR, BR, BL = s.c; ye, yr = s.ye, s.ye + s.rise; D, Tt = v3(s.d, 0), v3(s.t, 0); ca = 1 / math.hypot(1, s.tan); j = lambda: np.clip(np.array(col) * rng.uniform(.95, 1.05), 0, 250)
        pane(mat, [v3(AL, ye), v3(BL, ye), v3(s.rb, yr), v3(s.ra, yr)], j(), D, Tt / ca, node=node); pane(mat, [v3(AR, ye), v3(BR, ye), v3(s.rb, yr), v3(s.ra, yr)], j(), D, -Tt / ca, node=node)
        put("nh_plain", quad(v3(AL, ye - .16), v3(AR, ye - .16), v3(BR, ye - .16), v3(BL, ye - .16)), np.array(trim) * .9, node=node)
        for a, b in ((AL, BL), (AR, BR)): sq("nh_plain", a, b, ye - .16, ye + .02, trim, node)
        for e, a, b, r, o in ((s.ea, AL, AR, s.ra, -s.d), (s.eb, BL, BR, s.rb, s.d)):
            if e == "h": pane(mat, [v3(a, ye), v3(b, ye), v3(r, yr)], j(), Tt, -v3(o, 0) / ca, node=node); sq("nh_plain", a, b, ye - .16, ye + .02, trim, node); continue
            i = .36; t = (b - a) / s.S; g = -o * (.30 if e != "P" else -.02); a1, b1 = a + t * i + g, b - t * i + g; m = r + g; h = i * s.tan - .04; wc = (214, 202, 172) if e in "GP" else wcol; wm = "nh_plain" if e in "GP" else wmat
            pane(wm, [v3(a1, ye - .16), v3(b1, ye - .16), v3(b1, ye + h), v3(m, yr - .04), v3(a1, ye + h)], wc, v3(t, 0), UP, node=node)
            if e == "P":        # the wall stands up past the roof, a coping along its top
                q = .42; A_, B_, M_ = a + t * .1 + g, b - t * .1 + g, m; bk = -o * .3; f = [v3(A_, ye - .3), v3(B_, ye - .3), v3(B_, ye + q + s.sh[1] * s.rise), v3(M_, yr + q), v3(A_, ye + q + s.sh[0] * s.rise)]; w = [x + v3(bk, 0) for x in f]
                pane("nh_plain", f, wc, v3(t, 0), UP, node=node); pane("nh_plain", w, wc, v3(t, 0), UP, node=node)
                for x, y_ in ((1, 2), (2, 3), (3, 4), (4, 0)): put("nh_plain", quad(f[x], f[y_], w[y_], w[x]), (226, 216, 190), node=node)
                for x, y_ in ((2, 3), (3, 4)): put("nh_plain", beam((f[x] + w[x]) / 2 + UP * .05, (f[y_] + w[y_]) / 2 + UP * .05, .42, .12), (226, 216, 190), node=node)
            else:
                for x, y_ in ((v3(a, ye), v3(r, yr)), (v3(b, ye), v3(r, yr))): put("nh_plain", quad(x + UP * .04, y_ + UP * .04, y_ - UP * .20, x - UP * .20), (222, 216, 202) if e == "G" else trim, node=node)
WALLC = [("nh_board", (196, 186, 160)), ("nh_board", (206, 200, 186)), ("nh_board", (174, 180, 160)), ("nh_board", (190, 172, 142)), ("nh_board", (186, 192, 196)), ("nh_board", (204, 190, 158))]
BRICKC = [(142, 84, 66), (150, 92, 72), (134, 76, 62), (158, 104, 82)]
MARK = {}
FOOT = []       # every building's outline, for the trees and cars to keep clear of
def rect(u0, v0, u1, v1, axis="u"): P = [(u0, v0), (u0, v1), (u1, v1), (u1, v0)] if axis == "u" else [(u1, v0), (u0, v0), (u0, v1), (u1, v1)]; return P
def slab(c4, yt, col, wmat, wcol, base, win=0, fall=.12, node="nh_town", frame=FR, mat="nh_iron", posts=False):
    """a low shed or lean-to: near-flat roof on four walls (or on posts)"""
    P = np.asarray(c4, float); d = (P[1] - P[0]) / np.linalg.norm(P[1] - P[0]); e = (P[3] - P[0]) / np.linalg.norm(P[3] - P[0]); Y = [yt, yt, yt - fall, yt - fall]; top = [v3(p, y) for p, y in zip(P, Y)]; pane(mat, top, np.clip(np.array(col) * rng.uniform(.96, 1.04), 0, 250), v3(d, 0), v3(e, 0), node=node); lo = [t - UP * .14 for t in top]
    put("nh_plain", quad(*lo), np.array(wcol) * .8, node=node)
    for i in range(4): put("nh_plain", quad(top[i], top[(i + 1) % 4], lo[(i + 1) % 4], lo[i]), np.clip(np.array(col) * .92, 0, 250), node=node)
    if posts:
        for i in range(4):
            a, b = P[i], P[(i + 1) % 4]; n_ = max(1, int(round(np.linalg.norm(b - a) / 2.6)))
            for t in range(n_): p = a + (b - a) * t / n_; p = p + (P.mean(0) - p) * .02; g = float(land_h(*p)); put("nh_plain", box((p[0], (g + min(Y)) / 2, p[1]), (.05, 0, 0), (0, (min(Y) - g) / 2, 0), (0, 0, .05))[2 * 0:8], (222, 216, 202), node=node)
        return
    Pw = Polygon(P).buffer(-.12, join_style=2)
    for a, b, n, L in ring_edges(Pw):
        lh = land_h([a[0], b[0], (a[0] + b[0]) / 2 + n[0]], [a[1], b[1], (a[1] + b[1]) / 2 + n[1]]); y0 = min(lh[:2]) - .3; f = lh.max() + .1; ops = []
        if win and L > 2.6 and yt - f > 2.2:
            m = max(1, int(L / 4.2)); ops = [(L * (i + .5) / m - .5, L * (i + .5) / m + .5, f + .95, min(f + 1.95, yt - fall - .3), "win") for i in range(m)]
            if win == 2 or L < 4: i = m // 2; c = L * (i + .5) / m; ops[i] = (c - .45, c + .45, f, f + 2.0 if yt - f < 2.45 else f + 2.1, "roller" if win == 2 else "door")
        wall(a, b, n, y0, yt - .06, wmat, wcol, ops, frame, node=node)
def chimney(px, ytop, ybot, col, foot=None, node="nh_town"):
    p = P2X([px], ytop)[0]
    if foot is not None: p = p - AZ * .30; ybot = foot      # a stack standing against the outside of the wall
    put("nh_brick" if col[0] < 180 else "nh_plain", box((p[0], (ytop + ybot) / 2, p[1]), v3(AX, 0) * (.55 if foot is not None else .42), UP * (ytop - ybot) / 2, v3(AZ, 0) * .34), col, node=node); put("nh_plain", box((p[0], ytop, p[1]), v3(AX, 0) * (.63 if foot is not None else .50), UP * .11, v3(AZ, 0) * .42), np.array(col) * 1.08, node=node)
    for s in (-.18, .18): q = np.array([p[0], ytop, p[1]]) + v3(AX, 0) * s; put("nh_plain", tube(q, q + UP * .38, .11, .09, 6), (150, 92, 70), node=node)
_x = P2X([(0, 0), (100, 0), (0, 100)]); AX = (_x[1] - _x[0]) / np.linalg.norm(_x[1] - _x[0]); AZ = (_x[2] - _x[0]) / np.linalg.norm(_x[2] - _x[0])
def house(b, i, hotel=False):
    h = b["h"]; W_ = [w for w in b.get("wings", [])]; face = b.get("face", "v-" if hotel else "v+"); F_ = b.get("flats", []); al = [c for w in W_ for c in rect(*w[:4])] + [tuple(c) for t in b.get("turned", []) for c in t[:4]] + ([c for f in F_ for c in rect(*f[:4])] if not W_ else [])
    if al:
        a = np.array(al, float); u0, v0, u1, v1 = *a.min(0), *a.max(0); fr = {"v+": ((u0 + u1) / 2, v1), "v-": ((u0 + u1) / 2, v0), "u": (min(u1, 5050), (v0 + v1) / 2), "u-": (max(u0, -40), (v0 + v1) / 2)}[face]; g = onland([fr], h)[0]; ye = g[1] + h; yf = g[1] + .30; nf = {"v+": AZ, "v-": -AZ, "u": AX, "u-": -AX}[face]
    wt = b.get("wall", "brick"); wm, wc = {"weather": WALLC[i % len(WALLC)], "brick": ("nh_brick", BRICKC[i % 4]), "render": ("nh_plain", (200, 190, 166)), "iron": ("nh_iron", (176, 172, 160))}[wt]
    if hotel: wm, wc = ("nh_plain", (204, 200, 188)) if b.get("iron") else ("nh_brick", (140, 72, 56))
    trim = (214, 206, 188) if i % 3 else (188, 180, 166); trim = (206, 190, 160) if hotel and not b.get("iron") else trim; rm = "nh_tile" if b.get("tile") else "nh_iron"; roof = b["roof"]; wg = []
    for w in W_: wg.append(Wing(P2X(rect(*w[:5]), ye), ye, w[5], w[6], w[7] if len(w) > 7 else 32))
    for *c, ea, eb, pt in b.get("turned", []): c = P2X(c, ye); wg.append(Wing([c[0], c[1], c[2], c[3]], ye, ea, eb, pt))
    for w in wg: w.build(rm, roof, wm, wc, trim)
    flatP = [Polygon(P2X(rect(*f[:4]), ye if W_ else 0 + (g[1] + f[4] if al else 0))) for f in F_] if al else []
    bays = []
    for q in b.get("par", []) + b.get("gab", []) + [(t[0], t[1], 1.7) for t in b.get("tgab", [])]:       # gables standing in the long wall
        pr = len(q) == 4; l, r, hh = (q[0], q[2], q[3]) if pr else q; vf = q[1][1] if pr else None
        if pr and abs(l[0] - r[0]) > abs(l[1] - r[1]): e = P2X([(l[0] + 4, vf), (r[0] + 4, vf)], ye)
        elif pr: e = P2X([(q[1][0], l[1] - 6), (q[1][0], r[1] - 6)], ye)
        else: e = P2X([l, r], ye)
        d = (e[1] - e[0]); S = np.linalg.norm(d); d /= S; n = np.array([d[1], -d[0]]); cen = np.mean([w.c.mean(0) for w in wg], 0); n = n if n @ (e.mean(0) - cen) > 0 else -n; e = e + n * (.12 if pr else .05); dp = 6.5
        if n @ (P2X([(2800, 3700)], ye)[0] * 0 + AX) > .7 and pr: dp = 4.5
        w = Wing([e[0], e[1], e[1] - n * dp, e[0] - n * dp], ye, "P" if pr else "G", "g", math.degrees(math.atan(hh / (S / 2)))); ps = b.get("par", []); w.sh = (.03 if any(o[2] == q[0] for o in ps) else .42, .03 if any(o[0] == q[2] for o in ps) else .42) if pr else w.sh; w.build(rm, roof, wm, wc, (222, 216, 202)); MARK.setdefault(b["n"], []).append(("gable", *np.r_[w.ra[0], w.ye + w.rise + (.42 if pr else 0), w.ra[1]].round(2))); bays.append((e, d, n, S, pr))
    if wg:
        U = unary_union([Polygon(w.c).buffer(-.38, join_style=2) for w in wg]).buffer(.02, join_style=2).buffer(-.02, join_style=2); U = [U] if U.geom_type == "Polygon" else list(U.geoms); FOOT.extend(U); near_flat = unary_union(flatP) if flatP else Polygon(); fl = b.get("storeys", 1); unit = b.get("unit")
        for P in U:
            for a, c, n, L in ring_edges(P):
                m = (a + c) / 2 + n * .7; lh = land_h([a[0], c[0], m[0]], [a[1], c[1], m[1]]); y0 = min(lh) - .4; front = n @ nf > .7; ops = []; cov = near_flat.contains(Point(m)); fr_ = (226, 216, 190) if hotel else FR
                if hotel and fl > 1:
                    sh_ = 3.55 if fl == 3 else 3.0; tops = [ye - .55 - s * sh_ for s in range(fl)]; nn = max(1, int(round((L - .6) / 2.05))); wd = .98 if L > 2 else .8
                    for s, t in enumerate(tops):
                        ht = 2.0 if s < 2 else 1.25; s0 = t - ht
                        if cov and s: continue
                        for q in range(nn):
                            if nn > 3 and q % 4 == 3: continue
                            c_ = L * (q + .5) / nn; pt = a + (c - a) * c_ / L + n * .5
                            if L > 1.6 and s0 > float(land_h(*pt)) + .25: ops.append((c_ - wd / 2, c_ + wd / 2, s0, t, "win"))
                    if front and fl == 2 and L > 5 and not cov: c_ = L * .5; ops = [o for o in ops if o[1] < c_ - .7 or o[0] > c_ + .7 or o[2] > tops[1]]; f0 = float(land_h(*(a + (c - a) * .5 + n * .3))) + .15; ops.append((c_ - .55, c_ + .55, f0, f0 + 2.35, "door"))
                    if unit:
                        ym = ye - .55 - 2.0 - .55; lo_ = [o for o in ops if o[3] <= ym + .01]; hi_ = [o for o in ops if o[2] >= ym - .01]; ops_ok = len(lo_) + len(hi_) == len(ops); wall(a, c, n, y0, ym, "nh_brick", (150, 84, 66), lo_ if ops_ok else [], fr_); wall(a, c, n, ym, ye - .1, "nh_plain", (214, 200, 166), hi_ if ops_ok else [], fr_); continue
                    wall(a, c, n, y0, ye - .1, wm, wc, ops, fr_, (84, 40, 36))
                    if L > 1.2 and not b.get("iron"):      # bands of cream roughcast under the top windows, and a string course
                        d = (c - a) / L; yb = tops[0] - 2.0
                        for ya, yb_ in ((yb - 1.15, yb - .12), (tops[1] + .06, tops[1] + .22)) if fl > 1 else (): p = [v3(a + n * .045, ya), v3(c + n * .045, ya), v3(c + n * .045, yb_), v3(a + n * .045, yb_)]; pane("nh_plain", p, (206, 194, 164), v3(d, 0), UP); put("nh_plain", quad(p[3], p[2], v3(c, yb_), v3(a, yb_)), (212, 200, 170))
                    continue
                if not cov and L > 1.7 and b.get("win", 1) and ye - yf > 2.3:
                    nn = max(1, int((L - .5) / 2.9)); wd = 1.0 + .25 * ((i + int(L)) % 3); f = max(yf, lh[2] + .15); hd = min(f + 2.15, ye - .35)
                    ops = [(L * (q + .5) / nn - wd / 2, L * (q + .5) / nn + wd / 2, f + .75, hd, "win") for q in range(nn)]
                    if front and L > 2.4: q = nn // 2; c_ = L * (q + .5) / nn if nn > 1 else L * .72; dr = (c_ - .45, c_ + .45, f, hd, "door"); ops = [o for o in ops if o[1] < dr[0] - .15 or o[0] > dr[1] + .15] + ([(L * .3 - .5, L * .3 + .5, f + .75, hd, "win")] if nn == 1 else []) + [dr]
                    if hd - f < 1.7: ops = []
                wall(a, c, n, y0, ye - .1, wm, wc, ops, fr_, [(92, 52, 42), (56, 72, 62), (120, 40, 38), (70, 66, 60)][i % 4])
        for e, d, n, S, pr in bays:       # the bay under a parapet gable stands out from the wall to the ground
            if not pr: continue
            a, c = e[0] + d * .1, e[1] - d * .1; L = S - .2; lh = land_h([a[0], c[0]], [a[1], c[1]]); y0 = min(lh) - .4; sh_ = 3.55 if fl == 3 else 3.0; ops = []; a, c = (a, c) if np.array([(c - a)[1], -(c - a)[0]]) @ n > 0 else (c, a)
            for s in range(fl):
                t = ye - .55 - s * sh_; s0 = t - (2.0 if s < 2 else 1.25)
                if s0 > max(lh) + .2: ops += [(L * (q + .5) / 3 - .49, L * (q + .5) / 3 + .49, s0, t, "win") for q in range(3)]
            wall(a, c, n, y0, ye - .3, "nh_brick", (140, 72, 56), ops, (226, 216, 190))
            for p in (a, c): wall(*((p, p - n * .7) if p is c else (p - n * .7, p)), d * (1 if p is c else -1), y0, ye - .1, "nh_brick", (140, 72, 56))
            for ya, yb_ in ((ye - 2.55 - 1.15, ye - 2.55 - .12), (ye - .50, ye - .02)): pane("nh_plain", [v3(a + n * .045, ya), v3(c + n * .045, ya), v3(c + n * .045, yb_), v3(a + n * .045, yb_)], (206, 194, 164), v3(d, 0), UP)
        rise = max(w.rise for w in wg)
        for c in b.get("ch", []): yt_ = ye + rise + (1.5 if hotel else .7); q_ = P2X([c], yt_)[0]; MARK.setdefault(b["n"], []).append(("ch", round(q_[0], 2), round(yt_, 2), round(q_[1], 2))); chimney(c, ye + rise + (1.5 if hotel else .7), ye - .3, (146, 70, 54) if hotel or (i + int(c[0])) % 3 else (204, 198, 186), float(land_h(*q_)) - .3 if b["n"] == "b5c" and c[1] < 3620 else None)
        for c in b.get("sky", []):
            p = P2X([c], ye + rise * .7)[0]; w = max(wg, key=lambda w: float(w.y(*p))); y = float(w.y(*p)); t = v3(w.t, 0) * (1 if (p - w.c[0]) @ w.t < w.S / 2 else -1) + UP * w.tan; t /= np.linalg.norm(t); nn_ = np.cross(v3(w.d, 0), t); nn_ *= np.sign(nn_[1]); q = v3(p, y) + nn_ * .08; put("nh_plain", box(q, v3(w.d, 0) * .6, t * .5, nn_ * .07), (214, 214, 206)); put("glass_nh", quad(*[q + nn_ * .08 + v3(w.d, 0) * s * .5 + t * r * .42 for s, r in ((-1, -1), (1, -1), (1, 1), (-1, 1))]), (255, 255, 255))
        for c in b.get("dorm", []):
            p = P2X([c], ye + 1.2)[0]; y = max(float(w.y(*(p + AZ * .4))) for w in wg); y = max(y, ye + .3); e = [p - AX * 1.35, p + AX * 1.35]; Wing([e[0], e[1], e[1] + AZ * 3.4, e[0] + AZ * 3.4], y, "g", "g", 46).build(rm, roof, "nh_plain", (60, 44, 42), trim)
        for v in b.get("ver", []):      # verandahs: a lean-to roof out from the wall on posts
            c4 = rect(*v[:4]); c = P2X(c4, ye - .5); cen = np.mean([w.c.mean(0) for w in wg], 0); la = (v[2] - v[0]) >= (v[3] - v[1]); E_ = [(c[0], c[3]), (c[1], c[2])] if la else [(c[0], c[1]), (c[3], c[2])]; E_.sort(key=lambda e: np.linalg.norm((e[0] + e[1]) / 2 - cen)); (a, d_), (p, q) = E_; yo = max(ye - .95 if h < 5 else ye - .55, float(land_h(*((p + q) / 2))) + 2.2); yi = ye - .12
            t = (d_ - a) / np.linalg.norm(d_ - a); o = ((p + q) - (a + d_)) / 2; o = v3(o, yo - yi); o /= np.linalg.norm(o); pane("nh_iron", [v3(a, yi), v3(d_, yi), v3(q, yo), v3(p, yo)], v[4], v3(t, 0), o); sq("nh_plain", p, q, yo - .16, yo + .02, (222, 216, 202))
            if h < 5:
                n_ = max(1, int(round(np.linalg.norm(q - p) / 2.4)))
                for s in range(n_ + 1): x = p + (q - p) * (s / n_ * .98 + .01) - (((p + q) - (a + d_)) / 2) * .03; gy = float(land_h(*x)); put("nh_plain", beam((x[0], gy - .1, x[1]), (x[0], yo - .02, x[1]), .1), (222, 216, 202))
    for f, P in zip(F_, flatP or [None] * len(F_)):
        c = rect(*f[:4]); y = onland([np.mean(c, 0)], f[4])[0][1] + f[4] if (h < 5 or not W_) else g[1] + f[4]; y = max(y, g[1] + f[4]) if (W_ and al) else y; c = P2X(c, y); FOOT.append(Polygon(c)); big_ = Polygon(c).area; wmf, wcf = (wm, wc) if W_ or wt != "iron" else (("nh_iron", np.array(f[5]) * .9) if i % 2 else ("nh_board", (176, 168, 150))); wn = b.get("win", 1); slab(c, y, f[5], wmf, wcf, 0, win=(1 if big_ > 22 and wn else 0) if wn != 2 else 2)
    for q in b.get("quad", []): y = onland([np.mean(q[:4], 0)], q[4])[0][1] + q[4]; c = P2X(q[:4], y); FOOT.append(Polygon(c)); slab(c, y, q[5], "nh_plain", (196, 190, 172), 0)
    for aw in b.get("awn", []):
        c = P2X(aw, ye - 1.0); y = ye - 1.0; P3 = [v3(p, y) for p in c]; S_ = shapely.get_parts(shapely.constrained_delaunay_triangles(Polygon(c))); tri = shapely.get_coordinates(shapely.get_exterior_ring(S_)).reshape(-1, 4, 2)[:, :3]
        for yy_, cc in ((y, (176, 152, 126)), (y - .22, (186, 176, 158))): put("nh_plain", np.stack([tri[..., 0], np.full(tri.shape[:2], yy_), tri[..., 1]], 2), cc)
        for a, d_ in zip(c, np.roll(c, -1, 0)): sq("nh_plain", a, d_, y - .24, y + .04, (196, 184, 162))
for i, b in enumerate(R.HOUSES):
    if b.get("wings") or "flats" not in b: house(b, i)
    else: [house(dict(b, roof=f[5], h=f[4], flats=[f]), i + j_) for j_, f in enumerate(b["flats"])]      # yard sheds: each on its own piece of land
print("houses", COUNT)
# the works in Argyle Street: four saw-tooth bays, iron falling north, upright glass under each
wk = P2X([(520, 3482), (832, 3482), (843, 3905), (577, 3903), (532, 3872)], land_h(*P2X([(700, 3700)], 8)[0]) + 7.4); gy = float(land_h(*wk.mean(0))); YL, YH = gy + 6.0, gy + 7.6; FOOT.append(Polygon(wk)); bay = [(3483, 3574), (3601, 3688), (3712, 3797), (3821, 3903)]; uL = lambda v: 520 + (v - 3482) * .031; uR = lambda v: 832 + (v - 3482) * .026
for j_, (v0, v1) in enumerate(bay):
    cut = (577 - uL(v1)) if j_ == 3 else 0; a, d_ = P2X([(uL(v0), v0), (uR(v0), v0)], YL + .3); p, q = P2X([(uL(v1), v1), (uR(v1), v1)], YH); lo_ = P2X([(uL(v1 + 6), v1 + 6), (uR(v1 + 6), v1 + 6)], YL + .1); t = (d_ - a) / np.linalg.norm(d_ - a); o = v3((p + q - a - d_) / 2, YH - YL); o /= np.linalg.norm(o)
    if j_ == 3: p1 = P2X([(577, 3903)], YH)[0]; p2 = P2X([(532, 3872)], YH - .55)[0]; pane("nh_iron", [v3(a, YL), v3(d_, YL), v3(q, YH), v3(p1, YH), v3(p2, YH - .55)], (206, 212, 212), v3(t, 0), o); p = p1; lo_[0] = p1
    else: pane("nh_iron", [v3(a, YL), v3(d_, YL), v3(q, YH), v3(p, YH)], (206, 212, 212), v3(t, 0), o)
    L = np.linalg.norm(q - p); d = (q - p) / L; n = -AZ if False else AZ; m_ = int(L / 1.25)
    if j_ < 3: put("glass_nh", quad(v3(p, YL + .25), v3(q, YL + .25), v3(q, YH - .12), v3(p, YH - .12)), (255, 255, 255)); [put("nh_plain", beam(v3(p + d * L * s / m_ + n * .02, YL + .2), v3(p + d * L * s / m_ + n * .02, YH - .1), .07, .05), (190, 186, 174)) for s in range(m_ + 1)]
    sq("nh_plain", p, q, YH - .14, YH + .04, (190, 186, 174)); sq("nh_plain", p, q, YL - .1, YL + .25, (190, 186, 174))
    for x0, x1 in ((a, p if j_ < 3 else p2), (d_, q)): put("nh_brick", [[v3(x0, YL - .1), v3(x1, YL - .1), v3(x1, (YH if (j_ < 3 or x1 is q) else YH - .55))]], (156, 120, 98))
cw = P2X([(520, 3482), (832, 3482), (843, 3905), (577, 3905), (532, 3872)], YL); Pw = Polygon(cw)
for a, c, n, L in ring_edges(Pw.buffer(-.05, join_style=2)):
    lh = land_h([a[0], c[0], (a[0] + c[0]) / 2 + n[0]], [a[1], c[1], (a[1] + c[1]) / 2 + n[1]]); f = lh.max() + .1; m_ = max(1, int(L / 3.6)); ops = [(L * (s + .5) / m_ - .9, L * (s + .5) / m_ + .9, f + 1.3, f + 3.0, "win") for s in range(m_)] if L > 4 and n @ AX < .5 else []
    if L > 15 and n @ AZ > .5: ops[1] = (ops[1][0] - .5, ops[1][1] + .5, f, f + 3.2, "roller")
    wall(a, c, n, lh.min() - .4, YL + .02, "nh_brick", (168, 132, 108), ops, (196, 190, 176), (120, 116, 106))
for i, b in enumerate(R.HOTEL): house(b, i, hotel=True)
print("with the Institution and the works", COUNT)
if "bld" in sys.argv: k.drop("ground", ""); k.save(OUT + "north_hobart.glb"); sys.exit()

# ================================================================ things standing on the land
TREE = shapely.STRtree(shapely.polygons(TV))
def ground_y(x, z):
    """the height of the built land (kerbs and sunk roads and all) under places x, z"""
    x, z = np.atleast_1d(np.asarray(x, float)), np.atleast_1d(np.asarray(z, float)); P = shapely.points(x, z); i, t = TREE.query(P, predicate="intersects"); y = np.full(len(x), np.nan)
    a, b, c = TV[t, 0], TV[t, 1], TV[t, 2]; p = np.c_[x[i], z[i]]; d = x2(b - a, c - a); u, v = x2(p - a, c - a) / d, x2(b - a, p - a) / d; y[i] = V3[t, 0, 1] + u * (V3[t, 1, 1] - V3[t, 0, 1]) + v * (V3[t, 2, 1] - V3[t, 0, 1]); g = np.isnan(y)
    if g.any(): y[g] = land_h(x[g], z[g])
    return y
def drawn(px, up=0.0):
    """pixels of things `up` m above the built land -> x, y (of the land), z"""
    X = onland(px, up); X[:, 1] = ground_y(X[:, 0], X[:, 2]); return X
def along(X, step):
    """a line of places (n, 2) cut into pieces no longer than step, its corners kept"""
    out = [X[0]]
    for a, b in zip(X[:-1], X[1:]): n = max(1, int(math.ceil(np.linalg.norm(b - a) / step))); out += [a + (b - a) * (i + 1) / n for i in range(n)]
    return np.array(out)
def prism(a, b, w, y0a, y0b, y1a, y1b, mat, col, node="nh_town", cap=True):
    """a stretch of wall w wide from a to b, foot and top heights at both ends"""
    d = (b - a) / np.linalg.norm(b - a); n = np.array([d[1], -d[0]]) * w / 2; L = np.linalg.norm(b - a)
    for s in (1, -1): pane(mat, [v3(a + n * s, y0a), v3(b + n * s, y0b), v3(b + n * s, y1b), v3(a + n * s, y1a)], col, v3(d, 0), UP, node=node)
    if cap: put("nh_plain", quad(v3(a + n, y1a), v3(b + n, y1b), v3(b - n, y1b), v3(a - n, y1a)), np.clip(np.array(col) * 1.04, 0, 250), node=node)
    for q, y0, y1 in ((a, y0a, y1a), (b, y0b, y1b)): put("nh_plain", quad(v3(q + n, y0), v3(q - n, y0), v3(q - n, y1), v3(q + n, y1)), np.array(col) * .9, node=node)
CARSH = unary_union(FOOT + [q.buffer(-.3) for q in STAND.values()]); shapely.prepare(CARSH)
def fence(kind, h, col, X, node="nh_fences"):
    X = along(X, 3.0 if kind in ("mesh", "iron") else 4.0); y = ground_y(X[:, 0], X[:, 1]); s = 0.0
    for (a, ya), (b, yb) in zip(zip(X[:-1], y[:-1]), zip(X[1:], y[1:])):
        L = np.linalg.norm(b - a)
        if L < .05 or shapely.contains_xy(CARSH, *((a + b) / 2)): s += L; continue
        d = v3((b - a) / L, 0); c = np.clip(np.array(col) * rng.uniform(.93, 1.06), 0, 250)
        if kind == "low": prism(a, b, .16, min(ya, yb) - .2, min(ya, yb) - .2, ya + h, yb + h, "nh_plain", c, node)
        elif kind == "pale": P = [v3(a, ya - .05), v3(b, yb - .05), v3(b, yb + h), v3(a, ya + h)]; put("nh_iron", poly3(P), c, np.array([[[s / .8, 0], [(s + L) / .8, 0], [(s + L) / .8, h / .8]], [[s / .8, 0], [(s + L) / .8, h / .8], [s / .8, h / .8]]]), node)
        elif kind == "iron": P = [v3(a, ya - .05), v3(b, yb - .05), v3(b, yb + h), v3(a, ya + h)]; put("nh_iron", poly3(P), c, np.array([[[s / .61, 0], [(s + L) / .61, 0], [(s + L) / .61, h / .61]], [[s / .61, 0], [(s + L) / .61, h / .61], [s / .61, h / .61]]]), node)
        else:
            P = [v3(a, ya), v3(b, yb), v3(b, yb + h), v3(a, ya + h)]; put("nh_wire", poly3(P), c, np.array([[[s / .6, 0], [(s + L) / .6, 0], [(s + L) / .6, h / .6]], [[s / .6, 0], [(s + L) / .6, h / .6], [s / .6, h / .6]]]), node)
            put("nh_plain", np.concatenate([quad(v3(a, ya + h - .03), v3(b, yb + h - .03), v3(b, yb + h + .03), v3(a, ya + h + .03)), tube(v3(a, ya - .1), v3(a, ya + h + .05), .035, .035, 4)]), c, node=node)
        s += L
    if kind == "mesh": put("nh_plain", tube(v3(X[-1], y[-1] - .1), v3(X[-1], y[-1] + h + .05), .035, .035, 4), col, node=node)
for kd, h, c, p in R.FENCES: fence(kd, h, c, drawn(p, h if kd != "low" else 0)[:, [0, 2]])
print("fences", COUNT)
def car(u, v, way, L, col, kind):
    q = drawn([(u, v)], .7)[0]; L = float(np.clip(L / 15.9, 3.7, 5.0)) if kind != "b" else 4.0; W = 1.68 if kind != "v" else 1.8
    f = AX if way == "u" else AZ if way == "v" else AX * math.cos(math.radians(way if abs(way) > 30 else 90 - way)) + AZ * math.sin(math.radians(way if abs(way) > 30 else 90 - way)); f = f / np.linalg.norm(f) * (1 if rng.random() < .5 else -1); s = np.array([-f[1], f[0]]); c = q[[0, 2]]
    P = [c + f * a * L * .31 + s * b * W * .43 for a, b in ((1, 1), (1, -1), (-1, 1), (-1, -1))]; y = ground_y([p[0] for p in P], [p[1] for p in P]); F = v3(f, (y[0] + y[1] - y[2] - y[3]) / (4 * L * .31)); F /= np.linalg.norm(F); S = v3(s, (y[0] + y[2] - y[1] - y[3]) / (4 * W * .43)); S /= np.linalg.norm(S); U_ = np.cross(S, F); U_ *= np.sign(U_[1]); O = np.array([c[0], y.mean(), c[1]])
    A_ = lambda a, b, h: O + F * a * L / 2 + S * b * W / 2 + U_ * h
    def hull(rows, mat, colr, top=True):       # rows: (front, back, half width, height), from the foot up
        for (f0, b0, w0, h0), (f1, b1, w1, h1) in zip(rows[:-1], rows[1:]):
            lo_ = [A_(f0, w0, h0), A_(f0, -w0, h0), A_(b0, -w0, h0), A_(b0, w0, h0)]; hi_ = [A_(f1, w1, h1), A_(f1, -w1, h1), A_(b1, -w1, h1), A_(b1, w1, h1)]
            put(mat, np.concatenate([quad(lo_[i], lo_[(i + 1) % 4], hi_[(i + 1) % 4], hi_[i]) for i in range(4)]), colr, node="nh_cars")
        f1, b1, w1, h1 = rows[-1]; put(mat if top is True else "nh_plain", quad(A_(f1, w1, h1), A_(f1, -w1, h1), A_(b1, -w1, h1), A_(b1, w1, h1)), colr if top is True else top, node="nh_cars")
    col = np.array(col, float)
    if kind == "b": hull([(.7, -.95, .5, .5), (.8, -1, .9, .95)], "nh_plain", col, (168, 160, 146)); hull([(.5, -.9, .35, .2), (.5, -.9, .35, .5)], "nh_plain", (70, 70, 70)); return
    hull([(.97, -.97, .94, .22), (1.0, -1.0, 1.0, .50), (.98, -.98, .96, .82)], "nh_plain", col); put("nh_plain", quad(A_(1.005, .9, .32), A_(1.005, -.9, .32), A_(1.005, -.9, .44), A_(1.005, .9, .44)), (70, 72, 74), node="nh_cars"); put("nh_plain", quad(A_(-1.005, .9, .32), A_(-1.005, -.9, .32), A_(-1.005, -.9, .44), A_(-1.005, .9, .44)), (70, 72, 74), node="nh_cars")
    g0, g1, r0, r1, ht = {"s": (.34, -.72, .16, -.48, 1.36), "w": (.34, -.96, .16, -.88, 1.38), "t": (.36, -.12, .18, -.06, 1.38), "v": (.78, -.97, .58, -.93, 1.82)}[kind]
    hull([(g0, g1, .92, .82), (r0, r1, .78, ht - .05)], "glass_nh", (255, 255, 255)); hull([(r0 + .02, r1 - .02, .80, ht - .06), (r0, r1, .76, ht)], "nh_plain", col)
    for a in ((.02,) if kind == "s" else (-.0, -.45) if kind != "t" else ()):
        for b in (1, -1): lx = lambda t: a + t; put("nh_plain", quad(A_(a + .03, .93 * b, .82), A_(a - .03, .93 * b, .82), A_(a - .03, .79 * b, ht - .05), A_(a + .03, .79 * b, ht - .05)), col, node="nh_cars")
    if kind == "t": put("nh_plain", quad(A_(-.16, .84, .835), A_(-.16, -.84, .835), A_(-.94, -.84, .835), A_(-.94, .84, .835)), (62, 60, 56), node="nh_cars")
    for a, b in ((.62, 1), (.62, -1), (-.60, 1), (-.60, -1)):
        C_ = A_(a, .98 * b, .30); t = np.linspace(0, 2 * np.pi, 9)[:-1]; ring_ = np.array([C_ + F * math.cos(q) * .30 + U_ * math.sin(q) * .30 + S * b * .02 for q in t]); put("nh_plain", poly3(ring_), (38, 38, 40), node="nh_cars"); put("nh_plain", poly3(np.array([C_ + F * math.cos(q) * .17 + U_ * math.sin(q) * .17 + S * b * .03 for q in t[::2]])), (156, 156, 152), node="nh_cars")
for c in R.CARS: car(*c)
for p in R.POLES:
    q = drawn([(p[1], p[2])])[0]; h = p[3]; put("nh_plain", tube(q - UP * .3, q + UP * h, .16 if p[0] == "power" else .09, .10 if p[0] == "power" else .06, 8), (122, 104, 84) if p[0] == "power" else (150, 152, 150), node="nh_poles")
    if p[0] == "power":
        a = v3(AZ if q[2] < 0 and abs(p[2] - 780) < 60 else AX, 0); a = v3(AZ, 0) if 700 < p[2] < 960 and 400 < p[1] < 4700 else v3(AX, 0); m = q + UP * (h - .5); put("nh_plain", beam(m - a * 1.1, m + a * 1.1, .10, .12), (112, 96, 78), node="nh_poles"); [put("nh_plain", tube(m + a * s + UP * .06, m + a * s + UP * .22, .04, .03, 5), (210, 206, 196), node="nh_poles") for s in (-1.0, -.4, .4, 1.0)]
    else: e = np.array(p[4], float); a = AX * e[0] + AZ * e[1]; a = v3(a / np.linalg.norm(a), 0); t = q + UP * h; r = t + a * 1.9 + UP * .35; put("nh_plain", beam(t - UP * .1, r, .06, .06), (150, 152, 150), node="nh_poles"); put("nh_plain", beam(r, r + a * .6 + UP * .03, .22, .12), (176, 176, 170), node="nh_poles")
for w, c, p in R.LINES:
    X = along(drawn(p)[:, [0, 2]], 1.6); d = np.gradient(X, axis=0); d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-6); n = np.c_[d[:, 1], -d[:, 0]] * w / 2; a, b = X + n, X - n; ya, yb = ground_y(*a.T) + .025, ground_y(*b.T) + .025; A3, B3 = np.c_[a[:, 0], ya, a[:, 1]], np.c_[b[:, 0], yb, b[:, 1]]; put("nh_plain", np.concatenate([quad(A3[i], A3[i + 1], B3[i + 1], B3[i]) for i in range(len(X) - 1)]), c, node="nh_lines")
# on the bank: the joints between the lanes the asphalt was laid in, along the terrace; ten patches; four concrete pads; a painted square
_ek = np.array([(1800, 2780), (1935, 2862), (2100, 2917), (2300, 2957), (2400, 2970), (2600, 2973), (3000, 2975)], float); _dk = np.gradient(_ek, axis=0); _dk /= np.linalg.norm(_dk, axis=1)[:, None]; _nk = np.c_[-_dk[:, 1], _dk[:, 0]]
def strip9(p, w, c, mat="nh_plain", up=.018):
    X = along(drawn([tuple(q) for q in p])[:, [0, 2]], 1.6); d = np.gradient(X, axis=0); d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-6); n = np.c_[d[:, 1], -d[:, 0]] * w / 2; a, b = X + n, X - n; A3, B3 = np.c_[a[:, 0], ground_y(*a.T) + up, a[:, 1]], np.c_[b[:, 0], ground_y(*b.T) + up, b[:, 1]]; put(mat, np.concatenate([quad(A3[i], A3[i + 1], B3[i + 1], B3[i]) for i in range(len(X) - 1)]), c, node="nh_lines")
for i_ in range(1, 5): strip9((_ek + _nk * 38 * i_)[1 if i_ > 1 else 0:], .035, (62, 59, 54))
def patch9(u, v, wu, wv, c, up=.02): X = drawn([(u - wu / 2, v - wv / 2), (u + wu / 2, v - wv / 2), (u + wu / 2, v + wv / 2), (u - wu / 2, v + wv / 2)])[:, [0, 2]]; put("nh_asph" if up < .03 else "nh_hard", quad(*[v3(q, float(ground_y(*q)[0]) + up) for q in X]), c, uv=np.stack([X[[0, 1, 2, 0, 2, 3], 0], X[[0, 1, 2, 0, 2, 3], 1]], -1).reshape(-1, 3, 2) / 4, node="nh_lines")
for u, v, a_, b_ in ((2344, 3138, 16, 14), (2338, 3171, 16, 14), (2432, 3145, 18, 11), (2430, 3182, 24, 13), (2533, 3157, 26, 15), (2586, 3164, 17, 13), (2526, 3191, 24, 14)): patch9(u, v, a_, b_, (68, 65, 60))
for u, v in ((2616, 3199), (2644, 3203), (2614, 3229), (2641, 3232)): patch9(u, v, 10, 9, (150, 142, 124), .05)
strip9([(1614, 2842), (1622, 2850), (1614, 2858), (1605, 2850), (1614, 2842)], .09, (176, 172, 158), up=.026)
put("nh_asph", quad((-63.6, -.06, 60.7), (-61.1, -.06, 60.7), (-61.1, -.06, 62.9), (-63.6, -.06, 62.9)), (87, 82, 74), node="nh_land")      # a sliver between the field and the path with nothing under it
print("cars, poles, lines", COUNT)
def flat_on(px, up, mat, col, node="nh_lines", rim=None):
    X = drawn(px); y = X[:, 1].max() + up; P = Polygon(X[:, [0, 2]]); t = shapely.get_coordinates(shapely.get_exterior_ring(shapely.get_parts(shapely.constrained_delaunay_triangles(P)))).reshape(-1, 4, 2)[:, :3]; put(mat, np.stack([t[..., 0], np.full(t.shape[:2], y), t[..., 1]], 2), col, node=node)
    if rim is not None:
        c = X[:, [0, 2]]
        for a, b in zip(c, np.roll(c, -1, 0)): prism(a, b, .3, y - .4, y - .4, y + .05, y + .05, "nh_plain", rim, node)
flat_on([(1252, 3305), (1370, 3305), (1372, 3275), (1396, 3268), (1420, 3275), (1425, 3305), (1435, 3310), (1435, 3405), (1252, 3405)], .03, "nh_plain", (92, 186, 176), rim=(206, 200, 188))      # the hotel's pool
flat_on([(148, 3795), (175, 3795), (175, 3840), (148, 3840)], .03, "nh_plain", (84, 150, 190), rim=(196, 190, 180))
print("all", COUNT, sum(COUNT.values()))
# the patch's edge goes down a little, so no gap shows where the two lands meet
_c = np.array([REGION.exterior.interpolate(s).coords[0] for s in ES]); _h = EHY; _n = np.roll(np.arange(len(_c)), -1); put("nh_soft", np.concatenate([quad(v3(_c[i], _h[i] + .01), v3(_c[j], _h[j] + .01), v3(_c[j], _h[j] - .6), v3(_c[i], _h[i] - .6)) for i, j in enumerate(_n)]), (120, 108, 84), node="nh_land")

# ================================================================ the backdrop: today's town out of the patch, its land cut along the edge
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
def comps(p):
    P = np.round(p.V.reshape(-1, 3), 3); _, inv = np.unique(P, axis=0, return_inverse=True); q = inv.ravel().reshape(-1, 3); g = coo_matrix((np.ones(2 * len(q)), (np.r_[q[:, 0], q[:, 1]], np.r_[q[:, 1], q[:, 2]])), shape=(inv.max() + 1,) * 2); return connected_components(g, directed=False)[1][q[:, 0]]
near_box = np.array(REGION.buffer(12).bounds); GONE = []
def out_of(K, names, buf, hulls=None):
    for p in K.prims:
        if not p.node.startswith(names): continue
        mid = p.V[:, :, [0, 2]]; close = (mid.max(1) > near_box[:2]).all(1) & (mid.min(1) < near_box[2:]).all(1)
        if not close.any(): continue
        lab = comps(p); R_ = REGION.buffer(buf); shapely.prepare(R_); H = unary_union(hulls) if hulls else None
        for c in np.unique(lab[close]):
            i = lab == c; pts = shapely.multipoints(p.V[i][:, :, [0, 2]].reshape(-1, 2)); hull = pts.convex_hull
            if hull.intersects(R_) or (H is not None and hull.area > 0 and H.contains(hull.centroid)): p.keep &= ~i; GONE.append(hull.buffer(.4)); n_gone[p.node] = n_gone.get(p.node, 0) + int(i.sum())
n_gone = {}; ALLB = ("bg_bld_", "bg_roof_", "bg_clad", "bg_flash", "bg_pool", "bg_plaza"); out_of(B1, ALLB, 1.5); big = [g for g in GONE if g.area > 12 and g.area < 4000]; out_of(B1, ALLB, 1.5, big); out_of(B1, ("bg_road_kerbs", "bg_road_lines", "bg_cars", "bg_carparks"), .5); print("today's town taken out", n_gone)
def cut(K, node, mat, new):
    """triangles over the edge are cut along it; those inside go"""
    n = 0
    for p in K.find(node, mat):
        XZ = p.V[:, :, [0, 2]]; near_ = np.flatnonzero((XZ.max(1) > near_box[:2]).all(1) & (XZ.min(1) < near_box[2:]).all(1)); T3 = shapely.polygons(XZ[near_]); good = shapely.area(T3) > 1e-7; near_, T3 = near_[good], T3[good]; ins = shapely.covers(REGION, T3); p.keep[near_[ins]] = False; cr = ~ins & shapely.intersects(REGION, T3) & (shapely.area(shapely.intersection(T3, REGION)) > 1e-7); at = {k_: K.acc(i) for k_, i in p.src["attributes"].items()}; O = [[], [], [], []]
        for i, t in zip(near_[cr], T3[cr]):
            p.keep[i] = False; d = t.difference(REGION)
            if d.is_empty: continue
            S = shapely.get_parts(shapely.constrained_delaunay_triangles(d)); S = S[shapely.area(S) > 1e-7]
            if not len(S): continue
            c = shapely.get_coordinates(shapely.get_exterior_ring(S)).reshape(-1, 4, 2)[:, :3]; a, b, e = XZ[i]; D = x2(b - a, e - a); u, v = x2(c - a, e - a) / D, x2(b - a, c - a) / D; w = np.stack([1 - u - v, u, v], -1); V = w @ p.V[i]; up = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])[:, 1] * np.sign(np.cross(p.V[i][1] - p.V[i][0], p.V[i][2] - p.V[i][0])[1]) < 0; f = lambda A: np.where(up[:, None, None], A[:, ::-1], A); O[0].append(f(V)); O[1].append(f(w @ at["NORMAL"][p.T[i]].astype(float))); O[2].append(f(w @ at["TEXCOORD_0"][p.T[i]].astype(float))); O[3].append(f(w @ (at["COLOR_0"][p.T[i]][:, :3] / 65535.0)) if "COLOR_0" in at else None); n += len(S)
        col_ = None if "COLOR_0" not in at else np.concatenate(O[3]); K.new.setdefault((new, p.mat, col_ is not None), []).append((np.concatenate(O[0]), np.concatenate(O[1]), np.concatenate(O[2]), col_))
    return n
print("cut along the edge:", cut(B1, "bg_near_ground", "ground", "bg_near_ground_cut"), "pieces of land,", cut(B1, "bg_roads", "road_asphalt", "bg_roads_cut"), "of road")

# ================================================================ trees: 1992's in the patch, the backdrop's own outside it (lifted.npz: leafy_trees.py lift, run once)
LIFT = Q + "north_hobart/lift/"; os.makedirs(LIFT, exist_ok=True)
if not os.path.exists(LIFT + "trees.bin"):
    import leafy_trees as LT
    LT.ROOT = LIFT; os.makedirs(LIFT + "north_hobart", exist_ok=True); LT.lift("north_hobart", BASE + "north_hobart_backdrop_part2.glb", LIFT + "part2.glb"); shutil.copy(LIFT + "north_hobart/backdrop_trees.bin", LIFT + "trees.bin"); shutil.copy(LIFT + "north_hobart/backdrop_trees_col.bin", LIFT + "cols.bin")
exec(open(HERE + "/roads.py").read())
exec(open(HERE + "/town1990.py").read())
exec(open(HERE + "/hill.py").read())
slope_land()
exec(open(HERE + "/view1990.py").read())
TB = np.fromfile(LIFT + "trees.bin", "<f4").reshape(-1, 6).copy(); TB[:, [0, 2]] = T2M(TB[:, [0, 2]]); TK = np.fromfile(LIFT + "cols.bin", "<f4").reshape(-1, 3); keep = ~shapely.contains_xy(REGION.buffer(1.5), TB[:, 0], TB[:, 2]); TB, TK = TB[keep], TK[keep]; dist = np.hypot(TB[:, 0], TB[:, 2]); cov = lambda a, b: round(float((np.pi * TB[(dist > a) & (dist < b), 4] ** 2).sum() / (np.pi * (b * b - a * a))), 3); print("crowns over land", [(a, b, cov(a, b)) for a, b in ((240, 400), (400, 600), (600, 700))]); print("lifted trees kept", len(TB), "of", len(keep))
# the lifted crowns cover half to three quarters of the land; in the aerial trees cover about a seventh, and the photos show the houses between them
_rf = [p.V[p.keep][:, :, [0, 2]] for p in B1.prims if p.node.startswith("bg_roof_")]; _rf = np.concatenate(_rf); _rf = _rf[np.abs(_rf).max((1, 2)) < 720]; _rt = shapely.STRtree(shapely.polygons(_rf)); _hit = np.unique(_rt.query(shapely.points(TB[:, 0], TB[:, 2]), predicate="intersects")[0]); on = np.zeros(len(TB), bool); on[_hit] = True
r19 = np.random.default_rng(19); _wd = wood(TB[:, 0], TB[:, 2]); keep = ~on & ((r19.random(len(TB)) < .50) | _wd); print("on a roof", int(on.sum())); TB, TK, dist = TB[keep], TK[keep], dist[keep]; q_ = np.where(_wd[keep], 1.0, r19.uniform(.62, .84, len(TB))); TB[:, 4] *= q_; TB[:, 3] *= .5 + .5 * q_
print("thinned to", len(TB), [(a, b, cov(a, b)) for a, b in ((240, 400), (400, 600), (600, 700))])
_wb = np.degrees(np.arctan2(TB[:, 0], -TB[:, 2])) % 360; _nw = (np.hypot(TB[:, 0], TB[:, 2]) < 330) & (_wb > 165) & (_wb < 335); TB[_nw, 3] *= .64; TB[_nw, 4] = np.minimum(TB[_nw, 4] * .88, TB[_nw, 3] * .5)      # beyond Letitia Street the photos show trees as high as the houses, a few higher
_b2, _c2 = suburb_trees(TB, TK); _b, _c = more_bush(TB, TK); print("bush added", len(_b)); _b, _c = np.r_[_b, _b2], np.r_[_c, _c2]; TB, TK = np.r_[TB, _b], np.r_[TK, _c]; _wb = np.degrees(np.arctan2(TB[:, 0], -TB[:, 2])) % 360; _nw = (np.hypot(TB[:, 0], TB[:, 2]) < 420) & (_wb > 225) & (_wb < 318) & (r19.random(len(TB)) < .38); print("hill trees out", int(_nw.sum())); TB, TK = TB[~_nw], TK[~_nw]; _sc = ~shapely.contains_xy(unary_union([SCH.buffer(3), YARD9, *OBST]), TB[:, 0], TB[:, 2]); TB, TK = TB[_sc], TK[_sc]; 
for _b, _c in (town_trees(), hill_trees(TB, TK), photo_trees()): TB, TK = np.r_[TB, _b], np.r_[TK, _c]
TB, TK = tree9(TB, TK); TB, TK = dark_trees(TB, TK)
row_, col3 = [], []
def tree(u, v, rpx, h, c, sh=None):
    r = rpx / 15.9; up = max(h - 1.1 * r, .5 * h); X = drawn([(u, v)], up)[0]; big_ = r > (h - .1) / 1.95; parts = [(0, 0, r)] if not big_ else [(r * .42 * math.cos(a), r * .42 * math.sin(a), r * .64) for a in rng.uniform(0, 6.28) + np.arange(3) * 2.094]
    for dx, dz_, q in parts:
        hh = h * rng.uniform(.88, 1.04) if big_ else h; q = min(q, (hh + .3) / 1.95); y = float(ground_y(X[0] + dx, X[2] + dz_)[0]); row_.append((X[0] + dx, y - .05, X[2] + dz_, hh, q, rng.random() * .98)); l = tolin(np.array(c) * rng.uniform(.92, 1.08) * (1 + rng.normal(0, .03, 3))); g = l @ [.2126, .7152, .0722]; col3.append(l * np.clip(g, .026, .10) / g)
for t in R.TREES + R.YARDTREES: tree(*t)
for u, v, r in R.SHRUBS: tree(u, v, r, 2.05 * r / 15.9 + .35, R.DK if r > 20 else R.GN)
tree(3090, 3565, 20, 2.6, R.GN)
_all = np.r_[TB, np.array(row_, "<f4")].astype("<f4"); _kc = np.r_[TK, np.array(col3, "<f4")].astype("<f4"); _all, _kp = trees3(_all); _all, _kc = _all[_kp], _kc[_kp]; _f3 = far_trees3(); _all, _kc = np.r_[_all, _f3[0]], np.r_[_kc, _f3[1]]; _sd = shapely.distance(unary_union([STAND[n].buffer(1.2) for n in ("lewis", "gor_walls", "se", "letitia", "ryde")]), shapely.points(_all[:, [0, 2]])); _r0 = _all[:, 4].copy(); _all[:, 4] = np.minimum(_all[:, 4], np.maximum(_sd / 1.12 - .3, .9)).astype("<f4"); print("crowns drawn in from the stands", int((_all[:, 4] < _r0 - .01).sum()))
print("trees of 1992", len(row_)); _all.tofile(OUT + "backdrop_trees.bin"); _kc.tofile(OUT + "backdrop_trees_col.bin")
exec(open(HERE + "/inside.py").read())
exec(open(HERE + "/stand1990.py").read())
k.drop("east_bank", ""); k.bend("north_terrace", "", lambda V: np.where(((V[:, 2] > 14) & (V[:, 0] < -60))[:, None] & (np.arange(3) == 1), np.minimum(V, (path_y(V[:, 2]) + .10)[:, None]), V)); own("tread", "tread_nt", np.array([.70, .69, .76]), ("north_terrace",)); own("roof_white", "roof_white_l", .72, ("letitia_roof",)); own("roof_white", "roof_white_se", np.array([.62, .635, .625]), ("se_roof",))      # sunlit steps and the two pale roofs at the aerial's own tones: the game's sun took them to white
def _behind(V):      # its lowest rows stood up to 1.4 m inside the fence and hid the foot of the boards: they end behind it
    q = V.reshape(-1, 3).copy(); P = shapely.points(q[:, 0], q[:, 2]); f = FENCE.buffer(.16); i = shapely.contains(f, P); r = np.array([f.exterior.interpolate(f.exterior.project(p)).coords[0] for p in P[i]]).reshape(-1, 2); q[i, 0], q[i, 2] = r[:, 0], r[:, 1]; print("terrace corners out from inside the fence", int(i.sum())); return q.reshape(V.shape)
k.bend("north_terrace", "", _behind)
exec(open(HERE + "/stairs1992.py").read())
exec(open(HERE + "/west1992.py").read())
exec(open(HERE + "/gorringe1990.py").read())
exec(open(HERE + "/tone1990.py").read())
B1.save(OUT + "north_hobart_backdrop_part1.glb"); P2.save(OUT + "north_hobart_backdrop_part2.glb"); k.save(OUT + "north_hobart.glb")
