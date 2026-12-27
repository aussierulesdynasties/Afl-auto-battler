"""python suburbs.py OUT [--cache DIR]: the suburbs on the plain, from the city's edge to the foot of the ranges (OUT/adelaide_backdrop_part1.glb, after far.py).

The plain was one sheet of grey with ten corners inside 6 km. Now, from the near ground's edge (1.5 km) to 8 km (every old piece with a corner inside 7):
- the land: cells of 60, 130 and 260 m at the real heights (norwood_backdrop.glb's land, 3 km away), each corner the satellite's mean tone round it;
- the houses: every roof here stands where the satellite has one (det(): pale and red sheets, their own size, turn and tone), thinned out with the
  distance, so near the parklands they stand almost as thick as the real ones and at the foot of the ranges a few in a hundred do;
- the trees: only where the satellite has crowns, the parklands east of the river thickest (sweetlime_2024: a forest there, not a lawn);
- the city's towers past the near ground (norwood/skyline.json: footprint and height).
The tones are the satellite's, scaled so the film gives the 2024 photo's (sweetlime_2024). Everything is in adl_ranges, one-sided, walls only where the
ground can see them. The ranges and the land past 8 km stay as far.py left them; the satellite is read for places and tones only, no picture is kept.
The near roads' painted lines (15 cm wide, a kilometre and more away: under a fifth of a pixel) go, to pay for it."""
import json, math, os, sys
import cv2
import numpy as np
import shapely
from scipy.interpolate import LinearNDInterpolator
from scipy.spatial import Delaunay, cKDTree

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE), HERE]
import near_land as N  # noqa: E402
from glbkit import Kit  # noqa: E402

LAT, LON = -34.915489777922076, 138.59627692467532; NOR = -34.919825, 138.630446        # this ground's middle; Norwood's
HALF, E, R1 = 7600, 1500., 7000.                        # the satellite's half width; the near ground's edge; every old piece of land with a corner nearer than this is made again
AIR = np.array([-454., 123.]); WEDGE = (-20, 58)        # where the aerial camera stands and what it sees (degrees from east towards south): twice as thick there
LAND, ROOF = .17, .40                                    # paint over the satellite's light, off the film
CROWN = np.array([.034, .032, .007])                    # the crowns' mean paint: the photo's olive (86, 84, 56)
TINT = np.array([1.10, 1.0, .86])                       # the film's haze puts the blue in
HOUSES, TREES = (2500, 6000, 8300), (4400, 8000)        # near (ten triangles), middle (six), far (four); near (six), far (four)
lin = lambda c: np.where(np.asarray(c, float) <= 10.31, np.asarray(c, float) / 255 / 12.92, ((np.asarray(c, float) / 255 + .055) / 1.055) ** 2.4)
srgb = lambda c: 255 * np.where(np.asarray(c) <= .0031308, np.asarray(c) * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - .055)


def det(A):
    """the roofs: middle (m), sides, turn, area, tone; and the crowns' mask"""
    L = cv2.cvtColor(A.astype("f4") / 255, cv2.COLOR_BGR2Lab); l, a, b = (L[..., i] for i in range(3)); out = []
    red = (a > 14) & (b > 8) & (l > 30); pale = (l > np.maximum(cv2.blur(l, (41, 41)) + 7, 52)) & (a > -9) & (b < 22) & ~((a < -4) & (b > 8)) & ~red
    g = ((l < 47) & (a < -1) & (b > .5)) | ((l < 27) & (a < -2) & (b > -2)); sd = np.sqrt(np.maximum(cv2.blur(l * l, (7, 7)) - cv2.blur(l, (7, 7)) ** 2, 0)); tr = g & (cv2.dilate((sd > 3).astype("u1"), np.ones((3, 3), "u1")) > 0)
    for m in (pale, red):
        n, lab, st, _ = cv2.connectedComponentsWithStats(m.astype("u1"), connectivity=4)
        for i in np.nonzero((st[:, 4] >= 14) & (st[:, 4] <= 2500))[0]:
            x, y, w, h, s = st[i]; q = lab[y:y + h, x:x + w] == i
            if i == 0: continue
            (cx, cy), (rw, rh), an = cv2.minAreaRect(np.argwhere(q)[:, ::-1].astype("f4")); rw += 1; rh += 1
            if s < .5 * rw * rh or min(rw, rh) < 2.6: continue
            k = math.sqrt(s / (rw * rh)); out.append((2 * (x + cx) - HALF, 2 * (y + cy) - HALF, 2 * rw * k, 2 * rh * k, math.radians(an), 4 * s, *A[y:y + h, x:x + w][q].mean(0)[::-1]))
    return np.array(out), tr


def pick(P, n, r0, r1, extra, rng, fade=1.6, more=2.4):
    """n of the places between r0 and r1, the nearer and those the aerial camera sees more often"""
    r = np.hypot(P[:, 0], P[:, 1]); a = np.degrees(np.arctan2(P[:, 1] - AIR[1], P[:, 0] - AIR[0])); i = np.nonzero((r >= r0) & (r < r1))[0]
    w = extra[i] * r[i] ** -fade * np.where((a[i] > WEDGE[0]) & (a[i] < WEDGE[1]), more, 1.); return i[np.argsort(rng.random(len(i)) ** (1 / w * w.mean()))[::-1][:n]]


def main(out, cache="D:/Temp/claude/gtiles20"):
    f = os.path.join(out, "adelaide_backdrop_part1.glb"); k = Kit(f); rng = np.random.default_rng(5); root = os.path.join(N.ROOT, "assets", "grounds")
    N.SRC["g"] = (16, N.SRC["g"][1]); A = N.aerial(LAT, LON, HALF, HALF, cache); al = lin(A[..., ::-1]).astype("f4")
    uq = lambda p: np.unique(p.V.reshape(-1, 3).round(2), axis=0); near, far = uq(k.find("bg_near_ground")[0]), uq(k.find("bg_far_terrain")[0])
    # heights: Norwood's land moved here, bent to meet the near ground's edge and the old land at the far end
    nw = uq(Kit(root + "/norwood/norwood_backdrop.glb").find("land")[0]); nw[:, 0] += (NOR[1] - LON) * 111320 * math.cos(math.radians(LAT)); nw[:, 2] -= (NOR[0] - LAT) * 110574
    HN = LinearNDInterpolator(nw[:, [0, 2]], nw[:, 1]); HF = LinearNDInterpolator(far[:, [0, 2]], far[:, 1]); HG = LinearNDInterpolator(near[:, [0, 2]], near[:, 1])
    ed = near[np.abs(near[:, [0, 2]]).max(1) > E - 3]; off = float(np.median(ed[:, 1] - HN(ed[:, [0, 2]]))); K = cKDTree(ed[:, [0, 2]]); de = ed[:, 1] - HN(ed[:, [0, 2]]) - off
    pf = k.find("bg_far_terrain")[0]; FV = pf.V; go = np.abs(FV[..., [0, 2]]).max(2).min(1) < R1; REG = shapely.union_all(shapely.polygons(FV[go][..., [0, 2]])); REG = shapely.make_valid(REG); hole = shapely.Polygon(REG.exterior if REG.geom_type == "Polygon" else max(REG.geoms, key=lambda g: g.area).exterior); shapely.prepare(hole)
    dist = lambda X: shapely.distance(hole.exterior, shapely.points(X))
    def height(X):
        d, i = K.query(X, k=6); c = (de[i] / (d + 1)).sum(1) / (1 / (d + 1)).sum(1) * np.exp(-d[:, 0] / 500); h = HN(X) + off + c; o = HF(X); t = np.maximum(np.clip(1 - dist(X) / 1200, 0, 1), np.clip((o - 45) / 30, 0, 1)); return np.where(np.abs(X).max(1) < 3500, h, h * (1 - t) + o * t)
    pts = []
    for c, a, b in ((60., E + 20, 3000.), (130., 3000., 5000.), (260., 5000., 12000.)):
        g = np.arange(-12000, 12000 + c, c); q = np.stack(np.meshgrid(g, g), -1).reshape(-1, 2); q = q + rng.uniform(-.3, .3, q.shape) * c; m = np.abs(q).max(1); q = q[(m >= a) & (m < b)]; pts.append(q[shapely.contains(hole, shapely.points(q)) & (dist(q) > c * .45)])
    u = np.arange(-E, E, 60.); ring = lambda e: np.concatenate([np.stack([u, 0 * u - 1], 1), np.stack([0 * u + 1, u / e * e], 1), np.stack([-u, 0 * u + 1], 1), np.stack([0 * u - 1, -u], 1)]) * 1.
    sq = np.concatenate([np.stack([u, 0 * u - E], 1), np.stack([0 * u + E, u], 1), np.stack([-u, 0 * u + E], 1), np.stack([0 * u - E, -u], 1)]); inn = sq * (E - 50) / E
    lp = np.array(hole.exterior.coords); far_y = {tuple(v[[0, 2]].round(2)): v[1] for v in FV[go].reshape(-1, 3)}; rim, ry = [], []
    for a, b in zip(lp[:-1], lp[1:]): n = max(1, int(np.hypot(*(b - a)) / 130)); w = np.arange(n)[:, None] / n; rim.append(a + (b - a) * w); ry.append(far_y[tuple(a.round(2))] * (1 - w[:, 0]) + far_y[tuple(b.round(2))] * w[:, 0])
    X = np.concatenate([inn, sq, *pts, *rim]); Y = height(X); Y[-len(np.concatenate(ry)):] = np.concatenate(ry); Y[:len(inn)] = height(sq) - 6; Y[len(inn):2 * len(inn)] -= .2; ok = np.isfinite(Y); X, Y = X[ok], Y[ok]
    D = Delaunay(X); T = D.simplices; cc = X[T].mean(1); T = T[(np.abs(cc).max(1) > E - 50) & shapely.contains(hole, shapely.points(cc))]; HL = LinearNDInterpolator(D, Y)
    O, tr = det(A)
    # its tones: the mean of the satellite over a cell, no roofs or crowns left out (from here they are what the land is), and the old tone at the far end
    M = {c: cv2.blur(al, (c // 2 + 1, c // 2 + 1)) for c in (60, 130, 260)}; ip = lambda X: (np.clip(((X[:, 1] + HALF) / 2).astype(int), 0, HALF - 1), np.clip(((X[:, 0] + HALF) / 2).astype(int), 0, HALF - 1)); m = np.abs(X).max(1)
    C = np.where((m < 3000)[:, None], M[60][ip(X)], np.where((m < 5000)[:, None], M[130][ip(X)], M[260][ip(X)])); C = C.mean() + (C - C.mean((0))) * 1.0 + (C.mean(0) - C.mean()); C = np.maximum(C, .02) * LAND * TINT; g = cv2.blur(tr.astype("f4"), (61, 61))[ip(X)][:, None]; g = np.clip(g * 2.2 + .25, 0, .75); C = C * (1 - g) + CROWN * 1.05 * g      # what shows between the roofs from here is gardens and street trees
    Cf = np.zeros((len(pf.V) * 3, 3)); Cf[:] = k.acc(pf.src["attributes"]["COLOR_0"])[pf.T.ravel()][:, :3] / 65535.; old = Cf[cKDTree(pf.V.reshape(-1, 3)[:, [0, 2]]).query(X)[1]]; t = np.maximum(np.clip(1.15 - dist(X) / 2200, 0, 1) * (m > 3500), np.clip((Y - 45) / 40, 0, 1) * (m > 3500))[:, None]; C = C * (1 - t) + old * t
    V = np.stack([X[:, 0], Y, X[:, 1]], 1)[T]; flip = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])[:, 1] < 0; T[flip] = T[flip][:, ::-1]
    parts = [(np.stack([X[:, 0], Y, X[:, 1]], 1)[T], C[T])]; print("land", len(T), "heights off", round(off, 1), "tone", srgb(C.mean(0)).round())
    print("old land out", k.drop("bg_far_terrain", "", lambda c: go), "road lines out", k.drop("bg_road_edge", "") + k.drop("bg_road_centre", ""))
    # the houses
    P = O[:, :2]; free = (np.abs(P).max(1) > E + 12) & (HL(P) < np.where(O[:, 5] < 350, 150, 80)); O, P = O[free], P[free]; r = np.hypot(*P.T); size = np.clip(O[:, 5], 60, 500) ** .5
    sel = [pick(P, n, a, b, size, rng, fd) for n, (a, b, fd) in zip(HOUSES, ((1500, 2300, 1.), (2000, 4000, 1.), (3600, 8000, 1.7)))]; done = np.zeros(len(P), bool)
    for lod, i in enumerate(sel):
        i = i[~done[i]]; done[i] = True; o = O[i]; n = len(o); y = HL(o[:, :2]) - .3; big = o[:, 5] > 420; L, W = o[:, 2] / 2, o[:, 3] / 2; a = o[:, 4]; ex = np.stack([np.cos(a), 0 * a, np.sin(a)], 1); ez = np.stack([-np.sin(a), 0 * a, np.cos(a)], 1)
        s = W > L; ex[s], ez[s] = ez[s].copy(), ex[s].copy(); L, W = np.maximum(L, W), np.minimum(L, W); c = np.stack([o[:, 0], y, o[:, 1]], 1); eave = np.where(big, 5.5, 2.5 + .7 * rng.random(n)); rise = np.where(big, 1.6, np.minimum(W * .5, 3.) * (1.25 if lod == 2 else 1)); up = np.array([0, 1., 0])
        tone = lin(o[:, 6:9]); tone = np.clip(tone * ROOF * (tone.mean(1, keepdims=True) / .3) ** .6 * rng.uniform(.6, 1.3, (n, 1)) * TINT * [1.06, 1, .96] * np.where(y > 60, .75, 1.)[:, None], .01, .29); wall = tone * .45 + np.array([[.060, .049, .033], [.048, .026, .016], [.040, .038, .034]])[rng.choice(3, n, p=(.5, .3, .2))];      # cream, brick, stone
        ez *= np.where((ez * c).sum(1) > 0, -1, 1)[:, None]; ex *= np.where((ex * c).sum(1) > 0, -1, 1)[:, None]      # ex, ez point at the ground
        at = lambda x, z, h: c + ex * np.broadcast_to(x, n)[:, None] + ez * np.broadcast_to(z, n)[:, None] + up * np.broadcast_to(h, n)[:, None]
        def put(q, col):
            q = np.stack(q, 1); q = q[:, [0, 1, 2, 0, 2, 3]].reshape(-1, 3, 3) if q.shape[1] == 4 else q; col = np.repeat(col, len(q) // n, 0); nn = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]); out_ = np.repeat(c + up * 1.5, len(q) // n, 0); bad = (nn * (q.mean(1) - out_)).sum(1) < 0; q[bad] = q[bad][:, ::-1]; parts.append((q, np.repeat(col[:, None], 3, 1)))
        rl = np.maximum(L - W, L * .15) if lod == 0 else L; f_, b_ = at(L, W, eave), at(-L, W, eave); g_, h_ = at(L, -W, eave), at(-L, -W, eave); r1_, r2_ = at(rl, 0, eave + rise), at(-rl, 0, eave + rise)
        if lod < 2: put([f_, b_, r2_, r1_], tone); put([g_, h_, r2_, r1_], tone)
        else: put([f_, b_, at(-L, -W, eave + rise), at(L, -W, eave + rise)], tone)
        if lod == 0: put([f_, g_, r1_], tone); put([b_, h_, r2_], tone); put([f_, g_, at(L, -W, -1), at(L, W, -1)], wall * .8)
        put([f_, b_, at(-L, W, -1), at(L, W, -1)], wall); print("houses", lod, n)
    # the towers past the near ground
    S = [x for x in json.load(open(os.path.join(os.path.dirname(HERE), "norwood", "skyline.json"))) if x["h"] >= 22 and not x.get("part")]; dx, dz = (NOR[1] - LON) * 111320 * math.cos(math.radians(LAT)), -(NOR[0] - LAT) * 110574; nt = 0
    for x in S:
        p = np.array(x["p"], float) + [dx, dz]; c = p.mean(0)
        if np.abs(c).max() < E + 20: continue
        (cx, cy), (w, h), an = cv2.minAreaRect(p.astype("f4")); q = cv2.boxPoints(((cx, cy), (w, h), an)).astype(float); y = float(HL(c[None])[0]) - 1; b = np.c_[q[:, 0], np.full(4, y), q[:, 1]]; t_ = b + [0, x["h"] + 1, 0]; F = [t_] + [np.stack([b[i], b[(i + 1) % 4], t_[(i + 1) % 4], t_[i]]) for i in range(4)]
        nf = max(4, round(x["h"] / 3.6)); mid = b.mean(0); G = [(F[0], np.full(3, .16))]                                  # floors: a pale slab edge and a band of dark glass, on the walls the ground sees
        for g in F[1:]:
            o_ = g[:2].mean(0) - mid
            if o_ @ mid > 0: continue
            for q_ in range(nf):
                for u0, u1, c_ in ((0, .45, [.17, .155, .13]), (.45, 1, [.035, .045, .06])): lo, hi = (q_ + u0) / nf, (q_ + u1) / nf; G.append((np.stack([g[0] + (g[3] - g[0]) * lo, g[1] + (g[2] - g[1]) * lo, g[1] + (g[2] - g[1]) * hi, g[0] + (g[3] - g[0]) * hi]), np.array(c_)))
        for i, (g, col) in enumerate(G):
            g = g[[0, 1, 2, 0, 2, 3]].reshape(2, 3, 3); nn = np.cross(g[:, 1] - g[:, 0], g[:, 2] - g[:, 0]); bad = (nn * (g.mean(1) - (b.mean(0) + [0, x["h"] / 2, 0]))).sum(1) < 0; g[bad] = g[bad][:, ::-1]; parts.append((g, np.broadcast_to(col, (2, 3, 3))))
        nt += 1
    # the trees: crowns over the satellite's, clear of the ones that stand there
    q = np.argwhere(tr[1:, 1:])[:, ::-1] * 2. - HALF + rng.uniform(0, 2, (int(tr[1:, 1:].sum()), 2)); have = cKDTree(np.concatenate([uq(p)[:, [0, 2]] for p in Kit(os.path.join(root, "adelaide", "adelaide_backdrop_part2.glb")).find("bg_trees")])); q = q[rng.permutation(len(q))]; rr = np.hypot(*q.T); q = q[(rr > 1060) & (rr < 7900)]; rr = np.hypot(*q.T)
    cell = np.where(rr < 2300, 9., 16.); _, u = np.unique(np.c_[(q / cell[:, None]).round(), cell], axis=0, return_index=True); q = q[u]; rr = np.hypot(*q.T); q = q[(rr > 2150) | (have.query(q)[0] > 6)]
    dens = cv2.blur(tr.astype("f4"), (31, 31))[ip(q)] + .05; gone = np.zeros(len(q), bool)
    for lod, (n, a, b, fd) in enumerate(((TREES[0], 1060, 2300, .5), (TREES[1], 1800, 7900, 1.5))):
        i = pick(q, n, a, b, dens ** 2 * ~gone + 1e-9, rng, fd, 5. if lod == 0 else 2.4); i = i[~gone[i]]; gone[i] = True; p = q[i]; n = len(p); y = np.where(np.abs(p).max(1) < E, HG(p), HL(p)); good = np.isfinite(y) & (y < 110); p, y = p[good], y[good]; n = len(p); R = rng.uniform(4.8, 8.2, n) * (1 if lod == 0 else 1.15); h = R * rng.uniform(1.5, 2.1, n)
        c = np.stack([p[:, 0], y, p[:, 1]], 1); lu = al[ip(p)].mean(1); lu = np.clip(lu / lu.mean(), .6, 1.7)[:, None]; col = CROWN * lu * rng.uniform(.8, 1.25, (n, 1)) * np.where(rng.random((n, 1)) < .1, [[1.5, 1.05, 1.6]], 1.); ang = np.arctan2(c[:, 2], c[:, 0]) + rng.uniform(-.25, .25, n)
        back = np.stack([np.cos(ang), 0 * ang, np.sin(ang)], 1); side = np.stack([-back[:, 2], 0 * ang, back[:, 0]], 1); up = np.array([0, 1., 0]); jit = lambda: rng.uniform(.85, 1.15, n)
        # its outline as the ground sees it, leaning back so that the air sees a round top too: feet, shoulders, crown
        ring6 = [c + side * (R * u * jit())[:, None] + up * (h * v * jit())[:, None] + back * (R * w)[:, None] for u, v, w in ((-.62, .04, -.35), (.62, .04, -.35), (1., .5, .1), (.5, .97, .75), (-.5, .97, .75), (-1., .5, .1))]; sh = [.55, .55, .9, 1.3, 1.3, .9]
        put_ = lambda q, m: parts.append((np.stack(q, 1), col[:, None] * np.array(m)[None, :, None]))
        if lod == 0:
            top = c + up * (h * .74)[:, None] - back * (R * .45)[:, None]
            for w in range(6): put_([top, ring6[(w + 1) % 6], ring6[w]], [1.15, sh[(w + 1) % 6], sh[w]])
        else:
            for w in range(1, 5): put_([ring6[0], ring6[w + 1], ring6[w]], [sh[0], sh[w + 1], sh[w]])
        print("trees", lod, n)
    for q in range(len(parts)):      # every face to the ground or the sky
        v, c = parts[q]; nn = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]); m = v.mean(1); bad = (nn * (np.array([-454., 350., 123.]) * .5 - m)).sum(1) < 0; v = v.copy(); c = np.array(c); v[bad] = v[bad][:, ::-1]; c[bad] = c[bad][:, ::-1]; parts[q] = (v, c)
    V = np.concatenate([p[0] for p in parts]); C = np.concatenate([p[1] for p in parts]); a = ((np.arctan2(V.mean(1)[:, 2], V.mean(1)[:, 0]) / (2 * np.pi) * 8).round().astype(int)) % 8
    for s in range(8):
        k.add("adl_ranges", V[a == s], node="bg_far_suburb_%d" % s, col=srgb(np.clip(C[a == s], 0, 1))); g = k.new[("bg_far_suburb_%d" % s, "adl_ranges", True)]; v, nn, uv, c = g[0]
        nn = nn + np.array([0, .9, 0]); g[0] = (v, nn / np.linalg.norm(nn, axis=2, keepdims=True), uv, c)      # lit from above as well, as crowns and walls among streets are: the engine has no light off the ground here
    print("towers", nt, "new triangles", len(V)); k.save(f)


if __name__ == "__main__":
    main(sys.argv[1], *(sys.argv[3:4] if "--cache" in sys.argv else []))
