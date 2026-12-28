"""Mars Stadium: the roofs of the two 2026 stands set to the shape the photos show. Run after polish.py, on its mars_part1.glb.

    python new_roofs.py IN.glb OUT.glb

Both cameras were solved again on the infield of the athletics track, the goals, the centre square and the light tower (Commons, "Eureka Stadium
September 2026" and "Mars Stadium October 2026"), and every edge was read in both photos: they agree within a metre. Each roof is an arch along the
stand (13 to 14.5 m at its ends, 18.5 to 19 m in the middle) and nearly level from front to back; the old one fell 6 m from front to back, so from
the field you saw its trusses and never its top. Its front edge also stood 2 to 4 m too far over the seats. Everything the roof carries (trusses,
timber ribs, soffit, fascia, back rail) goes with it; the raking struts keep their feet and their line on the plan (clear of the back wall and its seats) and grow to meet it. The top is made new: the pale sheet,
the dark front band, one width all along, the dark gutter line inside the back edge, and the white rail along the front edge.
"""
import sys, os
import numpy as np
from scipy.interpolate import griddata, LinearNDInterpolator
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from glbkit import Kit, quad, tube, pipe, box
SRC, OUT = sys.argv[1:3]; k = Kit(SRC)
# old plan corners (front N, front S, back S, back N) and the new edges (x, z, height of the top), N end first
OLD = {"S1": [(73.7, 13.5), (51.6, 58.5), (64.0, 69.5), (84.5, 15.0)], "S2": [(41.2, 68.8), (-10.3, 92.5), (-8.5, 107.4), (50.3, 78.7)]}
NEW = {"S1": ([(0, 14.7), (.15, 16.6), (.3, 18.5), (.44, 19.2), (.58, 19.0), (.75, 17.9), (.88, 16.2), (1, 14.8)], (77.2, 16.8), (50.2, 62.8),
              [(92, 17.5, 12.2), (93.4, 23.5, 14.5), (93.6, 31, 16.8), (92.6, 39, 18.3), (89.7, 48, 18.6), (84.5, 57, 18.1), (77.2, 65, 16.6), (68.2, 70.3, 15.7), (60.5, 72.5, 15.0)]),
       "S2": ([(0, 14.0), (.07, 15.2), (.3, 17.8), (.5, 18.9), (.7, 18.4), (.87, 16.8), (1, 14.8)], (43.5, 75.5), (-9.8, 94.3),
              [(54.5, 80.5, 13.2), (52.2, 87, 14.9), (47.6, 93.6, 16.7), (40.9, 100, 18.0), (32.7, 105.3, 18.0), (21.5, 109.3, 17.4), (9.5, 111.2, 16.3), (-2, 110.3, 15.0), (-9.5, 108.2, 14.2)])}
BAND, GUT = 3.0, 1.9      # width of the dark front band; the gutter line's distance inside the back edge


def smooth(P, n=241):
    "a polyline as n points by share of its length, corners rounded"
    P = np.asarray(P, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, :2], axis=0), axis=1))]; s /= s[-1]; t = np.linspace(0, 1, n)
    q = np.stack([np.interp(t, s, P[:, i]) for i in range(P.shape[1])], 1); w = np.hanning(n // 8 * 2 + 1); w /= w.sum(); h = len(w) // 2
    e = np.concatenate([2 * q[0] - q[h:0:-1], q, 2 * q[-1] - q[-2:-h - 2:-1]]); return np.stack([np.convolve(e[:, i], w, "valid") for i in range(P.shape[1])], 1)


def surf(F, B, s, d):
    i = np.clip(s, 0, 1) * (len(F) - 1); a = np.stack([np.interp(i, np.arange(len(F)), F[:, j]) for j in range(3)], -1); b = np.stack([np.interp(i, np.arange(len(B)), B[:, j]) for j in range(3)], -1)
    return a + (b - a) * np.asarray(d)[..., None]


top = [p for p in k.prims if p.node == "roofs" and p.mat in ("roof_grey", "roof_band")]; TV = np.concatenate([p.V.reshape(-1, 3) for p in top])
def side(P):      # which stand: the gap between them is at 143.5 degrees from the middle
    b = np.degrees(np.arctan2(P[:, 0], -P[:, 2])) % 360; return np.where((b > 88) & (b < 143.5), 1, np.where((b >= 143.5) & (b < 190), 2, 0)) * (np.hypot(P[:, 0], P[:, 2]) > 55)


M = {}
for i, n in ((1, "S1"), (2, "S2")):
    v = np.unique(TV[side(TV) == i].round(2), axis=0); c = [np.array(q) for q in OLD[n]]; idx = [np.argmin(np.hypot(v[:, 0] - q[0], v[:, 2] - q[1])) for q in c]; C = v[idx]; print(n, "old corners", C.round(1).tolist())
    # the old edges: the outermost and innermost top points over the length of the chord
    e = (C[1] - C[0])[[0, 2]]; L = np.linalg.norm(e); e /= L; m = np.array([-e[1], e[0]]); m = m if m @ (C[3] - C[0])[[0, 2]] > 0 else -m; q = v[:, [0, 2]] - C[0][[0, 2]]; al, de = q @ e, q @ m
    fr = []
    for lo in np.linspace(0, L, 25):
        w = np.abs(al - lo) < 1.4
        if w.any(): g = np.where(w)[0][de[w].argmin()]; fr.append(v[g])
    fr = np.array([C[0]] + [f for f in fr[1:-1]] + [C[1]]); fr = fr[np.argsort((fr[:, [0, 2]] - C[0][[0, 2]]) @ e)]
    cen = np.array([(C[0][0] + C[1][0]) / 2, (C[0][2] + C[1][2]) / 2]); an = np.arctan2((v[:, [0, 2]] - cen) @ m, (v[:, [0, 2]] - cen) @ e); a0, a1 = (np.arctan2((C[j][[0, 2]] - cen) @ m, (C[j][[0, 2]] - cen) @ e) for j in (3, 2)); rr = np.hypot(*(v[:, [0, 2]] - cen).T); bk = [C[3]]
    for a in np.linspace(a0, a1, 24)[1:-1]:
        w = np.abs(an - a) < .07
        if w.any(): bk.append(v[np.where(w)[0][rr[w].argmax()]])
    bk.append(C[2]); o3 = lambda P: smooth(np.asarray(P)[:, [0, 2, 1]]); Fo, Bo = o3(fr), o3(bk)
    h, N, S, B = NEW[n]; t = np.linspace(0, 1, 41); hs = np.array(h); Fn = smooth(np.c_[N[0] + (S[0] - N[0]) * t, N[1] + (S[1] - N[1]) * t, np.interp(t, hs[:, 0], hs[:, 1])]); Bn = smooth(B)
    s, d = np.meshgrid(np.linspace(0, 1, 121), np.linspace(-.12, 1.12, 63)); g = surf(Fo, Bo, s.ravel(), d.ravel()); inv = LinearNDInterpolator(g[:, :2], np.c_[s.ravel(), d.ravel()]); ytop = LinearNDInterpolator(v[:, [0, 2]], v[:, 1]); near = v
    M[i] = (Fo, Bo, Fn, Bn, inv, ytop, near)


def params(i, P):
    Fo, Bo, Fn, Bn, inv, ytop, near = M[i]; q = inv(P[:, [0, 2]]); bad = np.isnan(q[:, 0])
    if bad.any(): q[bad] = griddata(inv.points, inv.values[:, :], P[bad][:, [0, 2]], "nearest")
    y = ytop(P[:, [0, 2]]); b = np.isnan(y)
    if b.any(): j = [np.argmin(np.hypot(near[:, 0] - x, near[:, 2] - z)) for x, z in P[b][:, [0, 2]]]; y[b] = near[j, 1]
    return q, y


rep = {}
for p in k.prims:
    if p.node != "roofs" or p.mat not in ("fascia_dark", "roof_under", "steel_galv", "timber"): continue
    c = p.V.mean(1); sd = side(c); W = p.V.copy()
    u, iv = np.unique(p.V.reshape(-1, 3).round(2), axis=0, return_inverse=True); iv = iv.reshape(-1, 3); n = len(u); _, lab = connected_components(coo_matrix((np.ones(2 * len(iv)), (np.r_[iv[:, 0], iv[:, 1]], np.r_[iv[:, 1], iv[:, 2]])), (n, n)), False); lt = lab[iv[:, 0]]
    for l in np.unique(lt[(sd > 0) & (p.V[..., 1].max(1) > 8.5)]):
        w = np.where(lt == l)[0]; i = np.bincount(sd[w], minlength=3)[1:].argmax() + 1; P = p.V[w].reshape(-1, 3); q, y = params(i, P); t = P[:, 1] - y
        if t.max() < -2.2: rep[p.mat, "left"] = rep.get((p.mat, "left"), 0) + 1; continue
        Fo, Bo, Fn, Bn = M[i][:4]; new = surf(Fn, Bn, q[:, 0], q[:, 1]); old = surf(Fo, Bo, q[:, 0], q[:, 1]); mv = np.c_[new[:, 0] - old[:, 0], new[:, 2] - y, new[:, 1] - old[:, 1]]
        if t.min() < -3.2: lo = P[:, 1].min(); f = np.clip((P[:, 1] - lo) / (P[:, 1].max() - lo), 0, 1); j = P[:, 1] > P[:, 1].max() - .9; mv = np.array([0, mv[j, 1].mean(), 0]) * f[:, None]; rep[p.mat, "stretched"] = rep.get((p.mat, "stretched"), 0) + 1
        else: rep[p.mat, "carried"] = rep.get((p.mat, "carried"), 0) + 1
        W[w] = (P + mv).reshape(-1, 3, 3)
    look = {a: b for a, b in zip(map(tuple, p.V.reshape(-1, 3).round(3)), W.reshape(-1, 3))}
    k.bend(p.node, p.mat, lambda V: np.array([look.get(tuple(x), y) for x, y in zip(np.asarray(V).round(3), np.asarray(V))]))
print(rep)

for p in top: p.keep &= side(p.V.mean(1)) == 0      # the top, made new
k.paint("roof_band_new", (28, 32, 46), rough=.5); k.paint("roof_gutter", (92, 97, 104), rough=.6); G, D, R, U = [], [], [], []
for i in (1, 2):
    Fn, Bn = M[i][2:4]; ss = np.linspace(0, 1, 49); f = surf(Fn, Bn, ss, np.zeros(49)); b = surf(Fn, Bn, ss, np.ones(49)); dep = np.linalg.norm((b - f)[:, :2], axis=1); at = lambda s, d, up=0: (lambda q: np.array([q[0], q[2] + up, q[1]]))(surf(Fn, Bn, np.array([s]), np.array([d]))[0])
    for j in range(48):
        a, c = ss[j], ss[j + 1]; da, dc = dep[j], dep[j + 1]; ba, bc = min(BAND / da, .45), min(BAND / dc, .45)
        D.append(quad(at(a, 0), at(c, 0), at(c, bc), at(a, ba))); r = np.linspace(0, 1, 6)
        for x, y in zip(r, r[1:]): G.append(quad(at(a, ba + (1 - ba) * x), at(c, bc + (1 - bc) * x), at(c, bc + (1 - bc) * y), at(a, ba + (1 - ba) * y)))
        if da > 6 and dc > 6: U.append(quad(at(a, 1 - (GUT + .3) / da, .05), at(c, 1 - (GUT + .3) / dc, .05), at(c, 1 - GUT / dc, .05), at(a, 1 - GUT / da, .05)))
    m = np.array([-(Fn[-1] - Fn[0])[1], (Fn[-1] - Fn[0])[0]]); m /= np.linalg.norm(m); m = m if m @ (Bn[120] - Fn[120])[:2] < 0 else -m; rail = np.array([at(s, 0, -.45) + [m[0] * .55, 0, m[1] * .55] for s in np.linspace(.01, .99, 33)]); R.append(pipe(rail, .14, 6))
    for s in np.linspace(.04, .96, 13): R.append(tube(at(s, 0, -.2), at(s, 0, -.45) + [m[0] * .55, 0, m[1] * .55], .07, n=4))
k.add("roof_grey", np.concatenate(G), node="roofs"); k.add("roof_band_new", np.concatenate(D), node="roofs"); k.add("roof_gutter", np.concatenate(U), node="roofs"); k.add("wall_white", np.concatenate(R), node="roofs")
# the brick lift tower at the north end stands at the deck's outer corner (both photos), not at its field side
at_ = lambda V: (np.abs(V[:, 0] - 85.3) < 1.9) & (np.abs(V[:, 2] - 7.0) < 1.9)
for m_ in ("brick_core", "conc_wall"): k.bend("polish", m_, lambda V: np.where((at_(V) & ((V[:, 1] > 8.5) if m_ == "conc_wall" else True))[:, None], V + [3.35, 0, 7.6], V))
w_ = box((85.3, 2.75, 8.7), (1.7, 0, 0), (0, 2.75, 0), (0, 0, .1)); k.add("conc_wall", w_, uv=w_[..., [0, 1]] / 3, node="polish")      # and the deck's wall runs on where it stood
k.save(OUT); print("triangles", sum(int(p.keep.sum()) for p in k.prims) + sum(len(np.concatenate(x)) for x in (G, D, U, R)))
