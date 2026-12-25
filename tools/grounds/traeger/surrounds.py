"""surrounds.py INDIR LANDDIR AERIALDIR OUTDIR   Traeger Park's surroundings brought to the photos (26 Dec 2026). After polish.py and land_tone.py.

INDIR holds traeger_backdrop_part1.glb and _part2.glb, LANDDIR land_{i,m,o}.png of land_tone.py, AERIALDIR a18_m.png and a18_o.png (near_land.aerial, 650 and 1,300 m
half, measured only). Part 1: the three land pictures; each roof the middle tone of the real roof under it; walls and trim, leaves and bark darkened by the match film's own
brightening (land_tone.FILM) to what the photos show (gum crowns 66,64,52 to 110,108,80), each crown darker inside and below; the tall gums, bare poles with a tuft on top,
get a broad open crown of eight or nine clumps from half height (photo 00). Part 2: the Heavitree Range's north face as rock: a scree slope with shrubs, over it a bluff
of buttresses and dark gullies (photos 00, 09), on the crest line the heights already had; the far land's picture toned as the near land; past 7.5 km every second ring."""
import io, json, math, os, struct, sys
import cv2, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter1d as smooth, median_filter
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE)]
from glbkit import Kit
IN, LAND, AER, OUT = sys.argv[1:5]; O = np.array([-.171216, -9.537728]); al = json.load(open(HERE + "/align.json"))["s"]
src = open(HERE + "/land_tone.py", encoding="utf-8").read(); ns = {"np": np, "cv2": cv2}      # its colours, not its run
exec("from scipy.interpolate import RBFInterpolator\n" + src[src.index("ANCH = ["):src.index("def north(V)")], ns); FILM, paint_of = ns["FILM"], ns["paint_of"]
lin = lambda c: np.where(c <= .04045, c / 12.92, ((np.maximum(c, 0) + .055) / 1.055) ** 2.4); enc = lambda v: np.where(v <= .0031308, 12.92 * v, 1.055 * np.maximum(v, 1e-9) ** (1 / 2.4) - .055)


def film(rgb):
    """The linear paint that films as rgb (0..255)."""
    rgb = np.asarray(rgb, float); return lin(np.stack([np.interp(rgb[..., i], *FILM[c]) for i, c in enumerate("rgb")], -1) / 255)


def north(x, z):
    y = -z; c, s = math.cos(al[0]), math.sin(al[0]); return c * x - s * y + al[1], s * x + c * y + al[2]


def pieces(P, T):
    """The joined pieces of a mesh, one number a triangle."""
    w = np.unique(P.round(2), axis=0, return_inverse=True)[1].ravel()[T]; e = np.concatenate([w[:, [0, 1]], w[:, [1, 2]]]); return connected_components(coo_matrix((np.ones(len(e)), e.T), shape=(w.max() + 1,) * 2), directed=False)[1][w[:, 0]]


def verts(p):
    P = np.zeros((p.T.max() + 1, 3)); P[p.T.ravel()] = p.V.reshape(-1, 3); return P


# ---------------------------------------------------------------------------------------------- part 1, shapes: the tall gums
k = Kit(IN + "/traeger_backdrop_part1.glb"); rng = np.random.default_rng(11); far, leaf, bark = k.find("gum_far")[0], k.find("gum_leaf")[0], k.find("gum_bark")[0]
FP, LP, BP = verts(far), verts(leaf), verts(bark); fl = np.flatnonzero(np.ptp(far.V[..., 1], axis=1) < .02); cap = far.V[fl].reshape(-1, 2, 3, 3).reshape(-1, 6, 3); cm = (cap.min(1) + cap.max(1)) / 2; cr = np.linalg.norm(cap[:, 0] - cap[:, 1], axis=1) / 2 / 1.03
up = np.setdiff1d(np.arange(len(far.V)), fl); um = far.V[up].reshape(-1, 4 * 3, 3)[..., [0, 2]].mean(1); own = cKDTree(um).query(cm[:, [0, 2]])[0] > .3; cm, cr, ci = cm[own], cr[own], fl.reshape(-1, 2)[own]
BT = pieces(BP, bark.T); bc = np.stack([np.bincount(BT, bark.V.mean(1)[:, i]) for i in range(3)], 1) / np.bincount(BT)[:, None]; ax = cKDTree(cm[:, [0, 2]]); bo = ax.query(bc[:, [0, 2]])[1][BT]; base = np.full(len(cm), 1e9); np.minimum.at(base, bo, bark.V[..., 1].min(1)); base = np.where(base > 1e8, cm[:, 1] - 6, base) + .3
h = cm[:, 1] + .6 * cr - base; tall = np.flatnonzero((h / cr > 3.3) & (h > 9)); tall = tall[np.argsort(-h[tall])]; keep = []
for i in tall:
    if all(np.hypot(*(cm[i] - cm[j])[[0, 2]]) > 11 for j in keep): keep.append(i)
low = [i for i in tall if i not in keep]; print("near gums", len(cm), "tall with a tuft", len(tall), "given a crown", len(keep), "brought down beside them", len(low))
mids = lambda V, w: np.stack([np.bincount(w, V.mean(1)[:, i]) for i in range(3)], 1) / np.bincount(w)[:, None]
card = pieces(LP, leaf.T); cc = mids(leaf.V, card)      # a card: one spray of leaves
near = ax.query(cc[:, [0, 2]], k=6); s_ = np.abs(cm[near[1], 1] - cc[:, None, 1]) + 1.2 * near[0]; lo_ = near[1][np.arange(len(cc)), s_.argmin(1)]      # its tree: the nearest crown, in height too
vc = np.zeros(len(LP), int); vc[leaf.T.ravel()] = np.repeat(card, 3); Nk = lambda i: np.flatnonzero(lo_ == i); H = h.copy()
bv = np.zeros(len(BP), int); bv[bark.T.ravel()] = np.repeat(bo, 3); gone = np.zeros(len(bark.T), bool)
for i in low:      # the lesser tall ones in the same clump: down to their neighbours' height
    to = 7.6 + rng.uniform(-.6, 1.4); f = to / h[i]; H[i] = to
    for P, m in ((LP, np.isin(vc, Nk(i))), (BP, bv == i)): P[m, 1] = base[i] + (P[m, 1] - base[i]) * f
    d = cm[i, 1] * 0 + base[i] + to - .6 * cr[i] - cm[i, 1]; FP[far.T[ci[i]].ravel(), 1] = cm[i, 1] + d; cm[i, 1] += d


def limb(a, b, r0, r1, n):
    a, b = np.asarray(a, float), np.asarray(b, float); w = (b - a) / np.linalg.norm(b - a); u = np.cross(w, [0, 0, 1.0] if abs(w[2]) < .9 else [1.0, 0, 0]); u /= np.linalg.norm(u); v = np.cross(w, u); t = np.linspace(0, 2 * np.pi, n + 1); o = np.cos(t)[:, None] * u + np.sin(t)[:, None] * v; A, B = a + o * r0, b + o * r1
    return np.concatenate([np.stack([A[:-1], B[1:], A[1:]], 1), np.stack([A[:-1], B[:-1], B[1:]], 1)])


for i in keep:
    x, z = cm[i, 0], cm[i, 2]; t_h = min(h[i], 17.0); R = float(np.clip(.36 * t_h, max(4.0, cr[i]), 6.8)); H[i] = t_h; y0 = base[i]; a0 = rng.uniform(0, 6.28); nt = 9 if len(Nk(i)) > 30 else 6; tips = []
    for q in range(nt):
        f = q / (nt - 1); hf = .5 + .42 * f + rng.uniform(-.03, .03); out = R * ((.86 - .5 * f ** 1.6) + rng.uniform(-.08, .08)); a = a0 + q * 2.4 + rng.uniform(-.25, .25); tips.append(np.array([x + math.cos(a) * out, y0 + hf * t_h, z + math.sin(a) * out]))
    fork = np.array([x + rng.normal(0, .35), y0 + .3 * t_h, z + rng.normal(0, .35)]); knee = fork + [rng.normal(0, .5), .22 * t_h, rng.normal(0, .5)]; tr = .028 * t_h; col = enc(k.acc(bark.src["attributes"]["COLOR_0"])[bark.T[bo == i].ravel()][:1, :3] / 65535.0)[0] * 255 if (bo == i).any() else np.array([128, 112, 98.])
    gone |= bo == i; L = [limb([x, y0 - .4, z], fork, tr * 1.25, tr * .9, 6), limb(fork, knee, tr * .8, tr * .5, 5)]
    for q, t in enumerate(tips): s0 = fork if q < nt * .55 else knee; m = s0 + (t - s0) * .5 + [0, .05 * t_h * (1 if q < nt * .55 else .4), 0]; L += [limb(s0, m, tr * .5, tr * .32, 4), limb(m, t, tr * .32, tr * .12, 3)]
    k.add("gum_bark", np.concatenate(L), node="gum_bark_tall", col=np.tile(col, (3 * sum(len(q) for q in L), 1)).reshape(-1, 3, 3)); c = Nk(i)
    for n_, kk in enumerate(c):      # each clump's cards go to a limb's end, bigger; the light still comes at them as before
        m = vc == kk; o = LP[m].mean(0); size = np.linalg.norm(LP[m] - o, axis=1).max(); w = tips[(n_ // 2) % nt]; s = R * rng.uniform(.36, .46) * 1.25 / size; to = w + np.array([rng.normal(0, .15 * R), rng.uniform(-.06, .12) * R, rng.normal(0, .15 * R)]); LP[m] = to + (LP[m] - o) * s
    v = np.unique(far.T[ci[i]]); FP[v, 0], FP[v, 2] = x + (FP[v, 0] - x) * R / cr[i], z + (FP[v, 2] - z) * R / cr[i]; FP[v, 1] = y0 + .72 * t_h; cm[i, 1] = y0 + t_h - .6 * R; cr[i] = R
bark.keep &= ~gone
for p, P in ((far, FP), (leaf, LP), (bark, BP)): inv = np.linalg.inv(p.M); k.bend(p.node, p.mat, lambda W, P=P: P)
TMP = OUT + "/_t1.glb"; k.save(TMP)

# ---------------------------------------------------------------------------------------------- part 1, colours and pictures
b = bytearray(open(TMP, "rb").read()); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); o = 28 + n; k = Kit(TMP)


def colours(p):
    a = j["accessors"][p.src["attributes"]["COLOR_0"]]; v = j["bufferViews"][a["bufferView"]]; t, m = {5121: ("u1", 255), 5123: ("<u2", 65535), 5126: ("<f4", 1)}[a["componentType"]]; w = {"VEC3": 3, "VEC4": 4}[a["type"]]; z = np.dtype(t).itemsize
    return np.ndarray((a["count"], w), t, b, o + v.get("byteOffset", 0) + a.get("byteOffset", 0), (v.get("byteStride") or w * z, z)), m


near_, outer = (cv2.cvtColor(cv2.imread(AER + "/a18_%s.png" % q).astype("f4") / 255, cv2.COLOR_BGR2Lab) for q in "mo")
tree = cKDTree(cm[:, [0, 2]]); hue = rng.choice(4, len(cm), p=[.52, .14, .18, .16]); HUE = np.array([(1, 1, 1), (1.16, .96, .84), (1.0, 1.0, 1.25), (.86, 1.02, .82)]); lum = rng.uniform(.82, 1.2, len(cm))
LEAF = lin(np.array([102, 118, 104]) / 255.); CARD = lin(np.array([74, 87, 71]) / 255.)
for p in k.prims:
    if "COLOR_0" not in p.src["attributes"] or p.mat.startswith("ground"): continue
    C, m = colours(p); P = verts(p); nv = len(C); P = np.r_[P, np.zeros((nv - len(P), 3))]
    if p.mat == "gum_leaf":
        w = pieces(P, p.T); cd = np.zeros(nv, int); cd[p.T.ravel()] = np.repeat(w, 3); c0 = mids(p.V, w); nr = tree.query(c0[:, [0, 2]], k=6); t = nr[1][np.arange(len(c0)), (np.abs(cm[nr[1], 1] - c0[:, None, 1]) + 1.2 * nr[0]).argmin(1)]
        up_ = np.clip((c0[:, 1] - (cm[t, 1] - .5 * cr[t])) / (1.1 * cr[t]), 0, 1); out = np.clip(np.hypot(*(c0 - cm[t])[:, [0, 2]].T) / cr[t], 0, 1); v = np.clip(.12 + .62 * up_ + .3 * out + .25 * (rng.random(len(t)) - .5), 0, 1)[:, None]
        want = film([64, 63, 46]) * (1 - v) + film([112, 113, 74]) * v; C[:, :3] = (np.clip(want / LEAF * HUE[hue[t]] * lum[t][:, None], 0, 1)[cd] * m).astype(C.dtype)
    elif p.mat == "gum_far":
        w = pieces(P, p.T); cw = np.zeros(nv, int); cw[p.T.ravel()] = np.repeat(w, 3); q = np.round(np.stack([np.bincount(w, p.V.mean(1)[:, i]) for i in (0, 2)], 1) / np.bincount(w)[:, None] / 1.5).astype(int); s = (q[:, 0] * 7349 + q[:, 1] * 9151) % 997; g = np.random.default_rng(3); hh, ll = g.choice(4, 997, p=[.52, .14, .18, .16])[s], g.uniform(.8, 1.2, 997)[s]
        C[:, :3] = (np.clip(film([94, 92, 66]) / CARD * HUE[hh] * ll[:, None], 0, 1)[cw] * m).astype(C.dtype)
    elif p.mat == "gum_bark": a = enc(np.array(C[:, :3], float) / m) * 255; C[:, :3] = (np.clip(film(a * np.where(a[:, :1] > 170, .8, .93)), 0, 1) * m).astype(C.dtype)
    elif p.mat in ("facade_brick", "facade_render", "trim"): a = enc(np.array(C[:, :3], float) / m) * 255; g = a.mean(1, keepdims=True); C[:, :3] = (np.clip(film((g + (a - g) * .8) * .9), 0, 1) * m).astype(C.dtype)
    elif p.mat == "roof_corr":
        w = pieces(P[:, :], p.T); q = np.stack([(p.V * g[:, None]).sum(1) for g in np.array([(1, 1, 1), (4, 1, 1), (1, 4, 1), (1, 1, 4)], float) / np.array([3, 6, 6, 6])[:, None]], 1); e, nn = north(q[..., 0], q[..., 2]); inn = np.maximum(np.abs(e), np.abs(nn)) < 645
        S = np.where(inn[..., None], near_[((650 - nn) / 1300 * 2048).astype(int).clip(0, 2047), ((e + 650) / 1300 * 2048).astype(int).clip(0, 2047)], outer[((1300 - nn) / 2600 * 2048).astype(int).clip(0, 2047), ((e + 1300) / 2600 * 2048).astype(int).clip(0, 2047)]); mid = np.zeros((w.max() + 1, 3))
        for g in np.split(np.argsort(w, kind="stable"), np.flatnonzero(np.diff(np.sort(w))) + 1): c = S[g].reshape(-1, 3); a, z = np.percentile(c[:, 0], [40, 88]); mid[w[g[0]]] = np.median(c[(c[:, 0] >= a) & (c[:, 0] <= z)], 0)
        L0 = mid[:, 0].copy(); mid[:, 0] = np.minimum(np.interp(L0, [20, 60, 80, 97], [24, 57, 73, 82]), 82); mid[:, 1] += 2.5; mid[:, 2] += 6; rgb = cv2.cvtColor(mid[None].astype("f4"), cv2.COLOR_Lab2RGB)[0] * 255; want = film(rgb) / lin(np.array([227 / 255.]))
        cw = np.zeros(nv, int); cw[p.T.ravel()] = np.repeat(w, 3); C[:, :3] = (np.clip(want, 0, 1)[cw] * m).astype(C.dtype); print("roofs", len(mid), "film as", np.percentile(rgb, [10, 50, 90], axis=0).round().astype(int).tolist())
    del C


def rewrite(b, j, o, pics, path):
    for m in j["materials"]: m["name"] = {"ground_inner": "ground"}.get(m["name"], m["name"])      # the near land takes the game's close-up grain (GroundModels.DETAILED_LAND): stones on asphalt, clumps in grass
    B = bytes(b[o:]); raw = [B[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in j["bufferViews"]]; out = bytearray()
    for i in j["images"]:
        if i.get("name") in pics: raw[i["bufferView"]] = pics[i["name"]]; i["mimeType"] = "image/jpeg"
    for v, r in zip(j["bufferViews"], raw): out += b"\0" * (-len(out) % 16); v["byteOffset"] = len(out); v["byteLength"] = len(r); out += r
    out += b"\0" * (-len(out) % 4); j["buffers"][0]["byteLength"] = len(out); J = json.dumps(j, separators=(",", ":")).encode(); J += b" " * (-len(J) % 4)
    open(path, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(J) + len(out)) + struct.pack("<I4s", len(J), b"JSON") + J + struct.pack("<I4s", len(out), b"BIN\0") + out); print(path, (len(J) + len(out)) >> 20, "MB")


jpg = lambda im, q=92: cv2.imencode(".jpg", im, [cv2.IMWRITE_JPEG_QUALITY, q])[1].tobytes()
rewrite(b, j, o, {"ground_" + w: jpg(cv2.imread(LAND + "/land_%s.png" % w[0])) for w in ("inner", "mid", "outer")}, OUT + "/traeger_backdrop_part1.glb"); os.remove(TMP)

# ---------------------------------------------------------------------------------------------- part 2: the range
g = Kit(IN + "/traeger_backdrop_part2.glb"); p = g.find("far_land")[0]; P = verts(p); d = P[:, [0, 2]] - O; r = np.hypot(*d.T); be = np.degrees(np.arctan2(d[:, 0], -d[:, 1])) % 360
s = np.sort(r); R = np.array([x.mean() for x in np.split(s, np.flatnonzero(np.diff(s) > 3) + 1)]); ri = np.abs(r[:, None] - R[None]).argmin(1); b0 = be[ri == 0].min(); bi = np.round((be - b0) / .5).astype(int) % 720; I = np.zeros((len(R), 720), int); I[ri, bi] = np.arange(len(P)); Y = P[I, 1]


def dem(x, z):
    q = np.stack([x, z], -1) - O; rr = np.interp(np.hypot(q[..., 0], q[..., 1]), R, np.arange(len(R))); t = ((np.degrees(np.arctan2(q[..., 0], -q[..., 1])) % 360) - b0) / .5; a, c = np.floor(rr).astype(int).clip(0, len(R) - 2), np.floor(t).astype(int); u, v = rr - a, t - c
    return (Y[a, c % 720] * (1 - u) + Y[a + 1, c % 720] * u) * (1 - v) + (Y[a, (c + 1) % 720] * (1 - u) + Y[a + 1, (c + 1) % 720] * u) * v


def wave(rng, s, step):
    n = int(s[-1] / step) + 4; return np.interp(s / step, np.arange(n), rng.standard_normal(n)) if step > 60 else smooth(np.interp(s / step, np.arange(n), rng.standard_normal(n)), 1.0)


def arm(start, stop, seed_b, seed_r, rng):
    """The ridge line from bearing start to stop, followed both ways from a place on it; then sections across it, every 9 m."""
    bs = np.arange(int((start - b0) * 2), int((stop - b0) * 2) + 1); ring = {}; c0 = int((seed_b - b0) * 2)
    for way in (range(c0, bs[-1] + 1), range(c0 - 1, bs[0] - 1, -1)):
        at = int(np.abs(R - seed_r).argmin()) if way.step == 1 else ring[c0]
        for q in way: a = max(at - 4, 0); at = a + int(np.argmax(Y[a:at + 5, q % 720])); ring[q] = at
    rr = smooth(median_filter(np.array([R[ring[q]] for q in bs]), 5), 1.5); an = np.radians(bs * .5 + b0); X = np.stack([O[0] + rr * np.sin(an), O[1] - rr * np.cos(an)], 1); L = np.r_[0, np.cumsum(np.hypot(*np.diff(X, axis=0).T))]; s = np.arange(0, L[-1], 9.0); X = np.stack([np.interp(s, L, X[:, i]) for i in (0, 1)], 1); X = np.stack([smooth(X[:, i], 5) for i in (0, 1)], 1)
    T = np.gradient(np.stack([smooth(X[:, i], 14) for i in (0, 1)], 1), axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; N = np.stack([T[:, 1], -T[:, 0]], 1); N *= np.sign((N * (O - X)).sum(1))[:, None]; t = np.arange(0, 1000, 20.0); prof = dem(X[:, 0, None] + N[:, 0, None] * t, X[:, 1, None] + N[:, 1, None] * t)
    yc = dem(X[:, 0], X[:, 1]); yl = np.minimum.accumulate(prof, 1)[:, 32]; tf = np.array([t[np.argmax(q < l + .1 * (c - l))] for q, l, c in zip(prof, yl, yc)]); tf = smooth(median_filter(np.clip(tf, 140, 640), 21), 8); yf = dem(X[:, 0] + N[:, 0] * tf, X[:, 1] + N[:, 1] * tf); w = np.clip(np.minimum(s, s[-1] - s) / 260, 0, 1) * np.clip((yc - yf - 25) / 45, 0, 1); w = smooth(w * w * (3 - 2 * w), 4)
    but = np.clip(wave(rng, s, 24) * .6 + wave(rng, s, 62) * .7, -1.6, 1.6); gul = np.zeros(len(s)); c = 60.0
    while c < s[-1] - 60: gul = np.maximum(gul, rng.uniform(.45, 1) * np.exp(-((s - c) / rng.uniform(7, 15)) ** 2)); c += rng.uniform(95, 300)
    top = yc + 3 + 1.7 * but + 2 * wave(rng, s, 130) - 7 * gul; Hh = top - yf; fr = np.clip(.31 + .09 * wave(rng, s, 420) + .07 * wave(rng, s, 85) + .03 * but, .13, .5); yb = top - fr * Hh; tb = 8 + .42 * fr * Hh; rows = []; uv = []; col = []; NU = 6
    rock, dark, pale, scree, dirt = film([180, 131, 110]), film([90, 68, 62]), film([216, 166, 140]), film([196, 160, 130]), film([176, 150, 112]); one = lambda c: np.repeat(np.asarray(c)[None], len(s), 0); mixc = lambda a, b, v: a * (1 - v[:, None]) + b * v[:, None]
    def row(tt, yy, v, c): y_d = dem(X[:, 0] + N[:, 0] * tt, X[:, 1] + N[:, 1] * tt) + .6; q = X + N * tt[:, None]; rows.append(np.stack([q[:, 0], y_d + (yy - y_d) * w, q[:, 1]], 1)); uv.append(np.stack([s / 700, np.full(len(s), v)], 1)); col.append(c)
    for q in range(NU + 1):      # the scree, hollow toward its foot, furrowed under the gullies
        f = q / NU; row(tf + (tb - tf) * f - 9 * gul * f, yf + (yb - yf) * f ** 1.22 + 3 * f * (1 - f) * 4 * wave(rng, s, 70) * .5, .98 - .46 * f, mixc(mixc(one(dirt), one(scree), np.full(len(s), min(1, f * 1.8))) * (1 + .09 * wave(rng, s, 45) + .07 * wave(rng, s, 200))[:, None], one(dark) * 1.5, .55 * gul * f))
    for q in range(6):      # the bluff: buttresses stand out and catch the sun, gullies run back and are dark
        f = q / 5; ch = np.clip(.5 + .33 * but + .16 * rng.standard_normal(len(s)) + (.12 if q % 2 else -.1), 0, 1); c = mixc(mixc(one(rock) * .62, one(rock), np.minimum(ch * 2, 1)), one(pale), np.clip(ch * 2 - 1, 0, 1) * .8)
        row(tb * (1 - f) + 3 * f + 7 * but * (1 - .35 * f) - 26 * gul + rng.normal(0, 1.6, len(s)), yb + (top - yb) * f + (rng.normal(0, 1.5, len(s)) if 0 < q < 5 else 0), .47 - .45 * f, mixc(c, one(dark), np.clip(gul * 1.25, 0, 1)))
    row(np.full(len(s), -14.0), top - 1.5, .02, one(film([150, 122, 92]))); row(np.full(len(s), -90.0), dem(X[:, 0] - N[:, 0] * 90, X[:, 1] - N[:, 1] * 90) - 3, .02, one(film([140, 122, 88])))
    A, U, C = np.array(rows), np.array(uv), np.clip(np.array(col), 0, 1); q = lambda M: np.concatenate([np.stack([M[:-1, :-1], M[:-1, 1:], M[1:, 1:]], 2).reshape(-1, 3, M.shape[-1]), np.stack([M[:-1, :-1], M[1:, 1:], M[1:, :-1]], 2).reshape(-1, 3, M.shape[-1])])
    V, UV, CC = q(A), q(U), q(C); n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); f = n[:, 1] < 0; V[f], UV[f], CC[f] = V[f][:, ::-1], UV[f][:, ::-1], CC[f][:, ::-1]
    line = X[::7][rng.random(len(X[::7])) < .55]; yl_ = np.interp(np.arange(len(X))[::7], np.arange(len(X)), rows[-3][:, 1])[:len(X[::7])]; bush = []      # shrubs and small trees along the top
    for i in np.flatnonzero(rng.random(len(s)) < .16):
        if w[i] < .5: continue
        a = rows[-3][i] + np.array([rng.normal(0, 3), -.5, rng.normal(0, 3)]); z = rng.uniform(1.6, 4.2); t_ = np.array([T[i, 0], 0, T[i, 1]]) * z * rng.uniform(.6, 1.0); bush += [[a - t_ * .7, a + t_ * .7, a + t_ + [0, z * .6, 0]], [a - t_ * .7, a + t_ + [0, z * .6, 0], a + [0, z, 0]], [a - t_ * .7, a + [0, z, 0], a - t_ + [0, z * .55, 0]]]
    ring_ = np.concatenate([(X - N * 85)[w > .02], (X + N * (tf - 6)[:, None])[w > .02][::-1]]); print("arm %d m, crest %.0f to %.0f m, face %.0f m high, foot %.0f m out" % (s[-1], yc.min(), yc.max(), np.median(Hh), np.median(tf)))
    def under(q):      # the face's height over places in the model
        i = cKDTree(X).query(q)[1]; d_ = ((q - X[i]) * N[i]).sum(1); t_ = ((A[..., [0, 2]] - X[None]) * N[None]).sum(-1); y_ = np.array([np.interp(v, np.sort(t_[:, k_]), A[np.argsort(t_[:, k_]), k_, 1]) for v, k_ in zip(d_, i)]); return np.where(d_ < tb[i] + 40, np.minimum(y_, yb[i] * w[i] + y_ * (1 - w[i]) - 6 * w[i]), y_)      # behind the bluff down to its foot, clear of the gullies
    return V, UV, CC, np.array(bush), (ring_, under)


def rockface(rng):
    """The face's own picture, 1024 square, it multiplies the corners' colour: above the bluff, below the scree with its shrubs; a white strip between for the shrubs of the crest."""
    n = 1024; T = np.ones((n, n, 3), "f4"); wrap = lambda a, sx, sy: cv2.GaussianBlur(np.concatenate([a, a, a], 1), (0, 0), sigmaX=sx, sigmaY=sy)[:, n:2 * n]
    z = lambda sx, sy: (lambda q: q / q.std())(wrap(rng.standard_normal((n, n)).astype("f4"), sx, sy)); crack = z(3, 34); joint = z(16, 2.2); fine = z(1.5, 2); big = z(22, 60); up_ = np.clip(.86 + .12 * crack + .08 * joint + .07 * fine + .06 * big, .3, 1.08); up_ = np.where(crack < -1.35, up_ * .55, up_); up_ = np.where(joint < -1.7, up_ * .72, up_)
    lo = np.clip(.9 + .05 * z(7, 30) + .05 * fine + .05 * z(40, 40), .4, 1.05); T[:480] = up_[:480, :, None]; T[528:] = lo[528:, :, None]
    for _ in range(1900):      # shrubs, thicker toward the foot; a pale shade to the right of each
        x, y = rng.integers(0, n), int(528 + 495 * rng.random() ** .8); q = rng.uniform(1.8, 5.2); c = np.array([.36, .43, .35]) * rng.uniform(.8, 1.35)
        for xx in (x, x - n, x + n): cv2.ellipse(T, (int(xx), y), (max(1, int(q)), max(1, int(q * .8))), 0, 0, 360, c.tolist(), -1, cv2.LINE_AA)
    for _ in range(320): x, y = rng.integers(0, n), rng.integers(6, 470); q = rng.uniform(1.5, 3.4); cv2.circle(T, (int(x), int(y)), int(q), (np.array([.42, .5, .42]) * rng.uniform(.8, 1.3)).tolist(), -1, cv2.LINE_AA)
    T[484:524] = 1; return (enc(np.clip(T, 0, 1)) * 255).astype("u1")


rg = np.random.default_rng(23); buf = io.BytesIO(); Image.fromarray(rockface(rg)).save(buf, "PNG"); g.paint("far_range", (255, 255, 255), rough=1.0, tex=buf.getvalue()); hole = []
for a in ((91, 178, 150, 1880), (186, 243, 205, 2280)):
    V, UV, CC, bush, ring_ = arm(*a, rg); g.add("far_range", V, UV, node="far_range", col=enc(CC) * 255); hole.append(ring_)
    g.add("far_range", bush, np.full((len(bush), 3, 2), .49), node="far_range", col=np.repeat((enc(film([92, 90, 62])) * 255 * rg.uniform(.8, 1.2, (len(bush), 1)))[:, None], 3, 1))
# the land itself: under the face it is let down out of sight, well inside it goes; past 7.5 km every second ring and bearing (it is three pixels there)
K = int(np.argmax(R > 7500)); K -= (len(R) - 1 - K) % 2; a, c = np.meshgrid(np.arange(K), np.arange(720), indexing="ij"); e = (c + 1) % 720; f = [np.stack([I[a, c], I[a, e], I[a + 1, e]], -1).reshape(-1, 3), np.stack([I[a, c], I[a + 1, e], I[a + 1, c]], -1).reshape(-1, 3)]
c = np.arange(0, 720, 2); f += [np.stack([I[K, c], I[K, c + 1], I[K + 2, c]], 1), np.stack([I[K, c + 1], I[K, (c + 2) % 720], I[K + 2, (c + 2) % 720]], 1), np.stack([I[K, c + 1], I[K + 2, (c + 2) % 720], I[K + 2, c]], 1)]
a, c = np.meshgrid(np.arange(K + 2, len(R) - 2, 2), np.arange(0, 720, 2), indexing="ij"); e = (c + 2) % 720; f += [np.stack([I[a, c], I[a, e], I[a + 2, e]], -1).reshape(-1, 3), np.stack([I[a, c], I[a + 2, e], I[a + 2, c]], -1).reshape(-1, 3)]; f = np.concatenate(f)
nn = np.cross(P[f[:, 1]] - P[f[:, 0]], P[f[:, 2]] - P[f[:, 0]])[:, 1]; f[nn < 0] = f[nn < 0][:, ::-1]; v0 = np.cross(p.V[:, 1] - p.V[:, 0], p.V[:, 2] - p.V[:, 0])[:, 1]; f = f[:, ::-1] if np.median(v0) < 0 else f; deep = np.full(len(P), -1.0)
for q, under in hole:
    q = q.astype("f4"); m = np.array([cv2.pointPolygonTest(q[:, None], (float(x), float(z)), True) for x, z in P[:, [0, 2]]]); m[r > 9000] = -1; i = np.flatnonzero(m > 0); P[i, 1] = np.minimum(P[i, 1], under(P[i][:, [0, 2]]) - np.clip(.12 * m[i], .8, 9)); deep = np.maximum(deep, m)
g.bend("far_land", "", lambda V: P); f = f[deep[f].min(1) < 60]; print("far land", len(p.T), "->", len(f)); p.T = f; p.V = P[f.ravel()].reshape(-1, 3, 3); p.keep = np.ones(len(f), bool); TMP = OUT + "/_t2.glb"; g.save(TMP)
b = bytearray(open(TMP, "rb").read()); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); o = 28 + n; im = next(i for i in j["images"] if i["name"] == "far_land"); v = j["bufferViews"][im["bufferView"]]; pic = cv2.imdecode(np.frombuffer(bytes(b[o + v["byteOffset"]:o + v["byteOffset"] + v["byteLength"]]), "u1"), 1)
q = np.stack(np.meshgrid(*[np.linspace(0, 1, 33)] * 3, indexing="ij"), -1).reshape(1, -1, 3).astype("f4"); lut = paint_of(cv2.cvtColor(q, cv2.COLOR_RGB2Lab)[0]).reshape(33, 33, 33, 3)
from scipy.ndimage import map_coordinates
x = pic[..., ::-1].astype("f4") / 255 * 32; new = np.stack([map_coordinates(lut[..., i], x.reshape(-1, 3).T, order=1).reshape(pic.shape[:2]) for i in range(3)], -1); cv2.imwrite(OUT + "/far_land.jpg", new[..., ::-1]); rewrite(b, j, o, {"far_land": jpg(new[..., ::-1].clip(0, 255).astype("u1"), 90)}, OUT + "/traeger_backdrop_part2.glb"); os.remove(TMP); print("far picture", pic.reshape(-1, 3).mean(0)[::-1].round(), "->", new.reshape(-1, 3).mean(0).round())
