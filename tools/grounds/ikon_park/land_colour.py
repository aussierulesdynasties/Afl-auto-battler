"""land_colour.py SLUG IN.glb OUT.glb : the colours of the drawn land (bg_near_ground's one picture) fitted to the ground's own photo of its year. Last step for <slug>_backdrop_part1.glb,
after land_fill.py and far_land.py; run it once on their result, never twice on its own. A sunlit lawn films at about twice its linear paint, so each paint is the photo's sunlit value halved.
  ikon_park   1994 aerial: Princes Park's grass is a plain green (62,132,70), it was a blue-green; the streets' blocks lose the same blue
  moorabbin   1997 aerial: the reserve round the oval, the little park across the road, the nature strips and lawns are bright yellow-green; the bare red patches are gone
  windy_hill  1984 aerial (black and white): nature strips and lawns are as dark as the bowling greens beside them, so grass; Brewster Street ran on past the ground's east side
  whitten     1986 aerial: grey-brown land, no teal"""
import sys, os, numpy as np
from PIL import Image
from scipy import ndimage as nd
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb_edit import Ed, dec, enc
SET = {"ikon_park": dict(green=(.80, 1.30, .62), rest=(1.05, 1.0, .86)),
       "moorabbin": dict(grass=(97, 116, 43), near=265, strip=(92, 110, 46), lawn=(94, 104, 62), yards=.55),
       "windy_hill": dict(strip=(88, 101, 52), lawn=(90, 100, 58), yards=.45, brown=170, road=((128, 8), (111, 79), 15)),
       "whitten": dict(green=(.95, 1.12, .62), rest=(1.22, 1.0, .74))}
slug, src, dst = sys.argv[1:4]; S = SET[slug]; e = Ed(src); I = e.tex("ground").convert("RGB"); T = np.asarray(I).astype("f4"); H, W = T.shape[:2]
px = W / 3000.; yy, xx = np.mgrid[0:H, 0:W].astype("f4"); X, Z = (xx + .5 - W / 2) / px, (yy + .5 - H / 2) / px; far = np.hypot(X, Z)
st = lambda v, a, b: np.clip((v - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((v - a) / (b - a), 0, 1)); mix = lambda A, B, w: A + (B - A) * w[..., None]
lum = T.mean(-1); sat = T.max(-1) - T.min(-1); grn = T[..., 1] - (T[..., 0] + T[..., 2]) / 2; g = nd.gaussian_filter(st(grn, 15, 23), .7); fade = 1 - st(far, 900, 1450)
shade = np.clip(lum / np.maximum(nd.gaussian_filter(lum, 14), 1), .8, 1.25)[..., None]
if "green" in S:
    L = dec(T); cold = nd.gaussian_filter(st(T[..., 1] - T[..., 0], 2, 8), .7)          # only the blue-green blocks: streets, tracks and roofs keep their greys and browns
    T = np.clip(enc(mix(mix(L, L * np.array(S["rest"]), cold), L * np.array(S["green"]), g)), 0, 255)
else:
    road = nd.binary_opening((lum > 52) & (lum < 90) & (sat < 11), iterations=2); lab, n = nd.label(road); big = np.bincount(lab.ravel()); big[0] = 0; road = (big > 900)[lab]
    if "road" in S:      # the street of the photo's year, in the tone of the streets it joins
        (x0, z0), (x1, z1), w = S["road"]; d = np.array([x1 - x0, z1 - z0]); q = np.clip(((X - x0) * d[0] + (Z - z0) * d[1]) / (d @ d), 0, 1); hit = np.hypot(X - x0 - q * d[0], Z - z0 - q * d[1]) < w / 2; tone = np.median(T[road & (far < 260)], 0); T[hit] = tone; road |= hit; lum = T.mean(-1)
    D = nd.distance_transform_edt(~road); pale = st(lum, 150, 175) * (sat < 40); hard = ((sat < 13) & (lum > 95) & (grn < 3.5)) | (T[..., 0] - T[..., 1] > 4)          # roofs, yards of concrete, car parks
    hard = nd.gaussian_filter(nd.binary_opening(hard, iterations=6).astype("f4"), 1.5)
    if "brown" in S: b = nd.gaussian_filter(((T[..., 0] - T[..., 1] > 8) & (far < S["brown"])).astype("f4"), 2); T = mix(T, np.array([106., 104., 90.]) * shade, b)
    v = (lum - nd.gaussian_filter(lum, 10)) / (np.sqrt(nd.gaussian_filter((lum - nd.gaussian_filter(lum, 10)) ** 2, 20)) + 1.5); y = S["yards"] * (1 - .75 * st(v, .2, 1.4)) * (1 - g) * (1 - hard) * (1 - pale) * fade * (~road)
    if "brown" in S: T = mix(T, np.array(S["lawn"], float) * shade, S["yards"] * b * (np.hypot(X - 143, Z - 45) > 18))      # beside that street: houses, trees and lawns on the aerial, but for one pale yard
    T = mix(T, np.array(S["lawn"], float) * shade, y)
    if "grass" in S:
        red = nd.gaussian_filter(((T[..., 0] - T[..., 1] > 7) & (lum < 125) & (far < S["near"])).astype("f4"), 1.2) * (~road); k = np.clip(g * fade + red, 0, 1) * (~road) * (1 - pale); T = mix(T, np.array(S["grass"], float) * shade, k)
    s = ((D > .4) & (D < 3.6)).astype("f4") * fade * (1 - .9 * pale) * (1 - hard); T = mix(T, np.array(S["strip"], float) * shade, .85 * nd.gaussian_filter(s, .5))
if slug == "whitten":     # the yards and verges close round the ground (street_soft): green where the 1986 aerial shows lawn or bush there, grey concrete where it does not, no tan
    PH = np.asarray(Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "whitten", "e86_l.jpg")).convert("RGB")).astype("f4"); h, w = PH.shape[:2]; cam = np.array([501.16, 357.55, -610.87]); f = np.array([453.68, 308.80, -537.60]) - cam; f /= np.linalg.norm(f)
    R0 = np.cross(f, [0, 1, 0]); R0 /= np.linalg.norm(R0); U0 = np.cross(R0, f); r = -np.radians(-6.451); R, U = R0 * np.cos(r) - U0 * np.sin(r), R0 * np.sin(r) + U0 * np.cos(r); F = h / 2 / np.tan(np.radians(15.85 / 2))
    b = nd.uniform_filter(PH, (3, 3, 1)); veg = st(b[..., 1] - b[..., 0], -12, -2) * st(b[..., 1] - b[..., 2], 8, 18); roof = ((b[..., 0] - b[..., 1] > 26) | (b.mean(-1) > 205)).astype("f4")
    veg, sure = nd.gaussian_filter(veg * (1 - roof), 1.6), nd.gaussian_filter(1 - roof, 1.6); veg = st(veg / np.maximum(sure, .05), .10, .42)
    j = e.j; k = e.names().index("street_soft"); p = next(p for m in j["meshes"] for p in m["primitives"] if p.get("material") == k); A = p["attributes"]; ix = e.acc(p["indices"]).ravel().astype(int); Q = {n: e.acc(A[n]).astype("f4")[ix].reshape(len(ix) // 3, 3, -1) for n in ("POSITION", "NORMAL", "TEXCOORD_0", "COLOR_0") if n in A}
    for _ in range(9):
        P = Q["POSITION"]; ed = np.linalg.norm(np.roll(P, -1, 1) - P, axis=2); big = ed.max(1) > 3.2
        if not big.any(): break
        i = ed[big].argmax(1); z = np.arange(big.sum())
        for n in Q: a = Q[n][big]; a, b_, c = a[z, i], a[z, (i + 1) % 3], a[z, (i + 2) % 3]; m = (a + b_) / 2; Q[n] = np.concatenate([Q[n][~big], np.stack([a, m, c], 1), np.stack([m, b_, c], 1)])
    P = Q["POSITION"].reshape(-1, 3); q = P - cam; d = q @ f; u, v = w / 2 + F * (q @ R) / d, h / 2 - F * (q @ U) / d; seen = (u > 3) & (v > 3) & (u < w - 4) & (v < h - 6); y = np.full(len(P), .45, "f4")
    y[seen] = nd.map_coordinates(veg, [v[seen], u[seen]], order=1); rnd = nd.gaussian_filter(np.random.RandomState(5).rand(400, 400), 2.2); rnd = st((rnd - rnd.mean()) / rnd.std(), -.4, .7); y[~seen] = nd.map_coordinates(rnd, [(P[~seen, 2] / 3) % 398, (P[~seen, 0] / 3) % 398], order=1)
    C = Q["COLOR_0"].reshape(len(P), -1); old = enc(C[:, :3]); tan = (old[:, 0] > old[:, 1] + 4)[:, None]; C[:, :3] = np.where(tan, dec(np.array([139., 135., 131.])) * (1 - y[:, None]) + dec(np.array([92., 108., 66.])) * y[:, None], C[:, :3]); Q["COLOR_0"] = C
    for n, x in Q.items():
        x = x.reshape(len(P), -1).astype("<f4"); e.v.append(bytearray(x.tobytes())); j["bufferViews"].append({"buffer": 0, "byteLength": x.nbytes, "target": 34962}); a = {"bufferView": len(e.v) - 1, "componentType": 5126, "count": len(x), "type": {2: "VEC2", 3: "VEC3", 4: "VEC4"}[x.shape[1]]}
        if n == "POSITION": a["min"], a["max"] = x.min(0).tolist(), x.max(0).tolist()
        j["accessors"].append(a); A[n] = len(j["accessors"]) - 1
    e.v.append(bytearray(np.arange(len(P), dtype="<u4").tobytes())); j["bufferViews"].append({"buffer": 0, "byteLength": len(P) * 4, "target": 34963}); j["accessors"].append({"bufferView": len(e.v) - 1, "componentType": 5125, "count": len(P), "type": "SCALAR"}); p["indices"] = len(j["accessors"]) - 1; print("yards:", len(P) // 3, "triangles,", round(float(seen.mean()), 2), "on the photo, green", round(float(y.mean()), 2))
e.settex("ground", Image.fromarray(np.clip(T, 0, 255).round().astype("u1")), 92); e.save(dst); print(slug, "land coloured", I.size, os.path.getsize(dst) // 1000, "kB")
