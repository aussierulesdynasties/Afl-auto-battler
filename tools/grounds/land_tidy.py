"""land_tidy.py SLUG [--min-area 60] [--keep KEEP.json] [--draw DRAW.json] [--out FILE.webp] [--look SHEET.jpg --aerial AERIAL.jpg] : the traced land round a ground made clean.

near_land.py cuts the aerial into flat areas by colour, so parked cars, awnings, roofs seen past their walls and shade came out as red, pink, lavender and teal
blobs, white rags and camouflage. This reads assets/grounds/SLUG/near_land.webp and
 1 sorts its colours into what a ground is made of: bitumen, old bitumen or gravel, concrete, mown grass, dry grass, bare earth;
 2 takes out what is no ground: colours none has (red, pink, teal; lavender is bitumen in the sky's light), pale patches round our own buildings (their roofs and
   awnings) and small shade. Each goes to the area it shares the longest border with;
 3 joins every patch under --min-area (m2) to its surroundings the same way; a long thin one (a path, a kerb strip, a verge) stays;
 4 draws each area's outline with straight, sensible edges and paints it in the map's own tone for that material.
--keep: polygons left exactly as they are (a marked court, a running track, red paving): {"keep": [[[x, z], ...], ...]}.
--draw: outlines traced off the aerial by hand, laid over in order: {"draw": [["bitumen", [[x, z], ...]], ["grass", [[x, z], ...], width], ...]}; with a width it is a
line, with a width under 0 the polygon grown by that much (a verge, under its road); "@" before the name lays it only where the map has no grass. "tones": {"name": [r, g, b]} adds or replaces a material. x, z are model metres, z south.
The fade at the border (alpha) is not touched. Without --out it writes the ground's own file.

Made for Cazaly's (26 Dec 2026) and used there only. Look at the preview first (--look): it eats thin paths. Tried dry on six more grounds and left off: at Optus and
Macquarie Point it swallows paths, plaza and streets, at Blacktown the ring path, at Riverway the paths and car park. Where streets and car parks matter, trace
them (--draw), as cazalys/near_shapes.json does.
"""
import argparse, glob, heapq, json, os, sys
import cv2, numpy as np
from PIL import Image
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE]; ROOT = os.path.dirname(os.path.dirname(HERE)); HALF = 320.
NAMES = ["bitumen", "old", "concrete", "grass", "dry", "earth", "deep"]; NONE = 9
BASE = dict(bitumen=(80, 81, 84), old=(102, 102, 101), concrete=(136, 131, 122), grass=(76, 92, 48), dry=(96, 97, 62), earth=(108, 95, 78), deep=(66, 64, 48))      # York Park's and Gold Coast's, where a map has none of its own


def kinds(c):
    """What each colour (Lab, n x 3) is."""
    L, a, b = c.T; k = np.full(len(c), NONE); grey = (np.hypot(a, b) < 6.5) | ((b < 0) & (a > 0) & (np.hypot(a, b) < 9)); red = (a > 5) & (b < a * .95); teal = (a < -5) & (b < 6)
    k[grey & (L < 41)] = 0; k[grey & (L >= 41) & (L < 57)] = 1; k[(L >= 57) & (np.abs(a) < 8)] = 2; g = ~grey & ~red & ~teal & (L < 57); k[g & (a < -6.5)] = 3; k[g & (a >= -6.5) & (a < -.8)] = 4; k[g & (a >= -.8) & (b > 4)] = 5; k[(L < 29) & (k != 3)] = 6; k[(red | teal) & ~grey] = NONE
    return k


def footprints(slug, n):
    """Where our own buildings stand: buildings.bin, the backdrop's blocks and roofs, and the ground's own model over 2.5 m."""
    d = os.path.join(ROOT, "assets", "grounds", slug); M = np.zeros((n, n), "u1"); s = n / 2 / HALF; put = lambda T: [cv2.fillConvexPoly(M, t, 1) for t in ((T + HALF) * s).round().astype("i4")]
    f = os.path.join(d, "buildings.bin")
    if os.path.exists(f):
        B = np.fromfile(f, "<f4"); i = 0
        while i < len(B):
            m = abs(int(B[i])); h = 4 if B[i] < 0 else 2; P = B[i + h:i + h + 2 * m].reshape(-1, 2); i += h + 2 * m      # a count under 0: a stacked part, two numbers more
            if np.abs(P).min() < HALF + 40 and np.abs(P.mean(0)).max() < HALF + 60: cv2.fillPoly(M, [((P + HALF) * s).round().astype("i4")], 1)
    from glbkit import Kit
    for g in sorted(glob.glob(os.path.join(d, "*.glb"))):
        own = os.path.basename(g).startswith((slug + ".", slug + "_part", "landmarks", "gates"))
        for p in Kit(g).prims:
            w = (p.node + p.mat).lower()
            if any(x in w for x in ("tree", "leaf", "far_", "terrain", "water", "line", "kerb", "road", "bridge")) or not (own or "bld" in w or "roof" in w or "_block" in w): continue
            i = (np.abs(p.V.mean(1)[:, [0, 2]]).max(1) < HALF) & (p.V[..., 1].max(1) > (2.5 if own else -99)); put(p.V[i][:, :, [0, 2]])
    return nd.binary_closing(M, iterations=2)


def merge(lab, bad, least, thin):
    """Areas (lab: a material a pixel) joined: every one marked bad, or under `least` pixels and not thin, goes to the neighbour it shares the longest border with."""
    R = np.zeros(lab.shape, "i4"); n = 0; M = [-1]
    for k in np.unique(lab): q, m = nd.label(lab == k); R[q > 0] = q[q > 0] + n; n += m; M += [k] * m
    A = np.bincount(R.ravel(), minlength=n + 1).astype(float); out = np.array([M[i] == NONE for i in range(n + 1)]); out |= np.bincount(R[bad].ravel(), minlength=n + 1) > .35 * np.maximum(A, 1); keep = np.zeros(n + 1, bool) if thin is None else np.bincount(R[thin].ravel(), minlength=n + 1) > .5 * np.maximum(A, 1); N = [dict() for _ in range(n + 1)]
    for a, b in ((R[1:], R[:-1]), (R[:, 1:], R[:, :-1])):
        i = a != b; u, c = np.unique(np.stack([np.minimum(a[i], b[i]), np.maximum(a[i], b[i])]), axis=1, return_counts=True)
        for (x, y), q in zip(u.T, c): N[x][y] = N[x].get(y, 0) + int(q); N[y][x] = N[y].get(x, 0) + int(q)
    up = np.arange(n + 1); need = lambda r: out[r] or (A[r] < least and not keep[r]); H = [(A[r], r) for r in range(1, n + 1) if need(r)]; heapq.heapify(H); roofs = [1.1, .5, .7, 1.6, 1.4, .6, .3]; like = {(3, 4): 1.6, (4, 3): 1.6, (4, 5): 1.3, (5, 4): 1.3, (0, 1): 1.3, (1, 0): 1.3}
    while H:
        s, r = heapq.heappop(H)
        if up[r] != r or s != A[r] or not need(r) or not N[r]: continue
        w = roofs if out[r] else None; t = max(N[r], key=lambda q: N[r][q] * (w[M[q]] if w and M[q] < 7 else like.get((M[r], M[q]), 1.)) * (.05 if out[q] else 1.)); up[r] = t; A[t] += A[r]; N[t].pop(r, None)      # into t
        for q, c in N[r].items():
            if q != t: N[t][q] = N[t].get(q, 0) + c; N[q][t] = N[q].get(t, 0) + c
            N[q].pop(r, None)
        for q in [q for q in N[t] if M[q] == M[t] and not out[q] and not out[t]]:      # two of one kind that now touch are one
            up[q] = t; A[t] += A[q]; N[t].pop(q)
            for w, c in N[q].items():
                if w != t: N[t][w] = N[t].get(w, 0) + c; N[w][t] = N[w].get(t, 0) + c
                N[w].pop(q, None)
        if need(t): heapq.heappush(H, (A[t], t))
    while (up[up] != up).any(): up = up[up]
    return np.array(M)[up[R]]


def smooth(lab, s, weigh=None):
    best = np.full(lab.shape, -1., "f4"); res = lab.copy()
    for k in np.unique(lab): g = cv2.GaussianBlur((lab == k).astype("f4"), (0, 0), s); g = g if weigh is None else g * weigh.get(k, 1.); t = g > best; best[t] = g[t]; res[t] = k
    return res


def slim(lab, r, wide=2.6, long=14.):
    """Long thin areas: narrower than `wide` m, longer than `long` m."""
    T = np.zeros(lab.shape, bool)
    for k in (1, 2, 3, 4, 5):
        m = lab == k; t = m & ~nd.binary_opening(m, nd.generate_binary_structure(2, 1), iterations=max(1, int(wide * r / 2))); q, n = nd.label(t, np.ones((3, 3)))
        if not n: continue
        for i, o in enumerate(nd.find_objects(q)):
            w = q[o] == i + 1; h = np.hypot(*w.shape) / r; T[o] |= w & (h > long and w.sum() / r / r / h < wide * 1.2)
    return T


def draw(lab, H, eps):
    """The areas drawn again H pixels wide, their outlines in straight pieces: the greatest first; a gap goes to its neighbour."""
    n = lab.shape[0]; f = H / n; out = np.full((H, H), -1, "i2"); P = []
    for k in np.unique(lab):
        big = cv2.copyMakeBorder((lab == k).astype("u1"), 1, 1, 1, 1, cv2.BORDER_CONSTANT); c, h = cv2.findContours(big, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
        for i in range(len(c)):
            if h[0][i][3] >= 0: continue
            g = [c[i]]; j = h[0][i][2]
            while j >= 0: g.append(c[j]); j = h[0][j][0]
            P.append((cv2.contourArea(c[i]), int(k), [(cv2.approxPolyDP(q, eps, True)[:, 0].astype(float) - 1 + .5) * f for q in g]))
    for _, k, g in sorted(P, key=lambda p: -p[0]): cv2.fillPoly(out, [(q * 16).round().astype("i4") for q in g], k, cv2.LINE_8, 4)
    i = nd.distance_transform_edt(out < 0, return_distances=False, return_indices=True); return out[tuple(i)]


def poly(p, H, w=0.):
    """A polygon, or a line w metres wide (w under 0: the polygon grown by -w metres), as a soft-edged mask."""
    a = np.zeros((H, H), "u1"); k = H / 2 / HALF; q = np.round(((np.asarray(p, float) + HALF) * k - .5) * 16).astype("i4")
    if w < 0:
        from shapely.geometry import Polygon
        g = Polygon(p).buffer(0).buffer(-w); g = g if g.geom_type == "Polygon" else max(g.geoms, key=lambda q: q.area); q = np.round(((np.array(g.exterior.coords) + HALF) * k - .5) * 16).astype("i4")
    if w > 0:
        p = np.asarray(p, float); b = np.zeros((H * 2, H * 2), "u1"); cv2.polylines(b, [np.round(((p + HALF) * k * 2 - .5) * 16).astype("i4")], False, 255, max(1, int(round(w * k * 2))), cv2.LINE_AA, 4); return cv2.resize(b, (H, H), interpolation=cv2.INTER_AREA)[..., None] / 255.
    cv2.fillPoly(a, [q], 255, cv2.LINE_AA, 4); return a[..., None] / 255.


def tidy(slug, src, least=60., keep=(), shapes=(), tones=None):
    a = np.asarray(Image.open(src)); c0 = a[..., :3]; H = len(c0); n = H // 2; r = n / 2 / HALF; im = cv2.resize(cv2.medianBlur(c0, 5), (n, n), interpolation=cv2.INTER_NEAREST)
    lab = cv2.cvtColor(im.astype("f4") / 255, cv2.COLOR_RGB2Lab); cv2.setRNGSeed(1); _, l, C = cv2.kmeans(lab.reshape(-1, 3)[::3], 36, None, (3, 60, .1), 3, cv2.KMEANS_PP_CENTERS)
    q = np.concatenate([np.argmin(((lab[i:i + 64, :, None] - C) ** 2).sum(-1), -1) for i in range(0, n, 64)]); K = kinds(C)[q]; K0 = K.copy()
    F = footprints(slug, n); near = nd.binary_dilation(F, iterations=int(3.5 * r)); pale = (K == 2) | (K == 1) | (K == NONE); g, m = nd.label(pale); A = np.bincount(g.ravel(), minlength=m + 1); roof = np.bincount(g[near].ravel(), minlength=m + 1) > .3 * np.maximum(A, 1); roof[0] = False
    bad = roof[g]; rim = nd.binary_dilation(bad | F, iterations=int(1.6 * r)); g, m = nd.label(rim & ~bad & np.isin(K, (0, 1, 2, 5, 6, NONE))); bad |= (g > 0) | (F & (K != 0))      # eaves and their shade: half roof, half yard
    T = slim(K, r) & ~bad; K = merge(K, bad, 6 * r * r, T); K = smooth(K, 1.0 * r); T = slim(K, r); K = merge(K, np.zeros_like(bad), least * r * r, T); K = smooth(K, 1.1 * r); K = merge(K, np.zeros_like(bad), least * r * r, slim(K, r)); D = draw(K, H, .75 * r)
    tone = {}; col = np.zeros((H, H, 3), "f4"); tones = tones or {}
    for k, w in enumerate(NAMES):
        m = (K0 == k) & (K == k); t = np.median(im[m], 0) if m.sum() > 400 * r * r else np.array(BASE[w], float); b = np.array(BASE[w], float); t = b * (t @ [.3, .59, .11]) / (b @ [.3, .59, .11]) * .5 + t * .5 if w != "concrete" else b * .6 + t * .4; tone[w] = np.array(tones.get(w, t), float); col[D == k] = tone[w]
    big = np.repeat(np.repeat(D, 1, 0), 1, 1); s = np.zeros_like(col); W = np.zeros((H, H, 1), "f4")      # soft edges, a pixel wide
    for k in np.unique(D): g = cv2.GaussianBlur((big == k).astype("f4"), (0, 0), .8)[..., None]; s += g * tone[NAMES[k]]; W += g
    col = s / W; green = cv2.GaussianBlur(np.isin(D, (3, 4)).astype("f4"), (0, 0), .8)[..., None]
    for sh in shapes:
        w = sh[0].lstrip("@"); x = poly(sh[1], H, sh[2] if len(sh) > 2 else 0.); x = x * (1 - green) if sh[0][0] == "@" else x; col = col * (1 - x) + x * np.array(tones.get(w, tone.get(w)), float)
    R = np.random.default_rng(3); noise = lambda m: (lambda g: cv2.resize(g / g.std(), (H, H), interpolation=cv2.INTER_CUBIC))(nd.gaussian_filter(R.standard_normal((H // 4, H // 4)), m * H / 2 / HALF / 4).astype("f4"))[..., None]; col = col * (1 + .02 * noise(7.) + .012 * noise(2.5))      # the wear of real ground, as York Park's
    for p in keep: x = poly(p, H); col = col * (1 - x) + x * c0
    share = {w: round(100 * float((D == k).mean()), 1) for k, w in enumerate(NAMES)}; print(slug, "of the map:", share); print("tones:", {w: tuple(int(v) for v in t.round()) for w, t in tone.items()})
    o = np.clip(col + .5, 0, 255).astype("u1"); return np.dstack([o, a[..., 3]]) if a.shape[2] == 4 else o


def main():
    p = argparse.ArgumentParser(); p.add_argument("slug"); p.add_argument("--min-area", type=float, default=60.); p.add_argument("--keep", default=""); p.add_argument("--draw", default=""); p.add_argument("--src", default=""); p.add_argument("--out", default=""); p.add_argument("--look", default=""); p.add_argument("--aerial", default=""); a = p.parse_args()
    f = os.path.join(ROOT, "assets", "grounds", a.slug, "near_land.webp"); src = a.src or f; J = json.load(open(a.draw)) if a.draw else {}; k = json.load(open(a.keep))["keep"] if a.keep else J.get("keep", []); o = tidy(a.slug, src, a.min_area, k, J.get("draw", []), J.get("tones"))
    if a.look:
        S = [Image.open(src).convert("RGB"), Image.fromarray(o[..., :3])] + ([Image.open(a.aerial).convert("RGB")] if a.aerial else []); w = Image.new("RGB", (1210 * len(S) - 10, 1200)); [w.paste(i.resize((1200, 1200), 3), (1210 * j, 0)) for j, i in enumerate(S)]; w.save(a.look, quality=88)
    if a.out or not a.look: Image.fromarray(o).save(a.out or f, "WEBP", quality=90, alpha_quality=90, method=6, exact=True); print(a.out or f, os.path.getsize(a.out or f) >> 10, "KB")


if __name__ == "__main__":
    main()
