"""town_tone.py PART1.glb AERIAL.png HALF OUT.glb : the houses' roofs and the sea in the backdrop brought to their real tones (photo 370: most roofs white or pale grey, some red;
ours were all brown and dark grey). Run after far_land.py. The model's houses stand on their real plots, so each roof takes the middle tone of the real roof under it (the aerial is
measured, one tone a roof, never copied), held under what the sun would burn out. The corner colours are linear and multiply the roof's own picture."""
import io, json, os, struct, sys
import cv2, numpy as np
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
sys.path[:0] = [os.path.dirname(os.path.dirname(os.path.abspath(__file__)))]
from glbkit import Kit
lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
IN, AER, HALF, OUT = sys.argv[1], sys.argv[2], float(sys.argv[3]), sys.argv[4]
im = lin(cv2.imread(AER)[..., ::-1].astype("f4") / 255); s = im.shape[0] / 2 / HALF
TEX = {"roof_house_metal": .62, "roof_house_tile": .51, "roof_block_flat": .90, "roof_block_metal": .62}      # each picture's own mean, linear
b = bytearray(open(IN, "rb").read()); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); o = 28 + n; k = Kit(IN)


def colours(p):
    a = j["accessors"][p.src["attributes"]["COLOR_0"]]; v = j["bufferViews"][a["bufferView"]]; t, m = {5121: ("u1", 255), 5123: ("<u2", 65535), 5126: ("<f4", 1)}[a["componentType"]]; w = {"VEC3": 3, "VEC4": 4}[a["type"]]; z = np.dtype(t).itemsize
    return np.ndarray((a["count"], w), t, b, o + v.get("byteOffset", 0) + a.get("byteOffset", 0), (v.get("byteStride") or w * z, z)), m


for p in k.prims:
    if p.node == "bg_far_water": C, m = colours(p); print("sea was", (np.array(C[:, :3]) / m).mean(0).round(3)); C[:, :3] = (np.array([.055, .105, .155]) * m).astype(C.dtype); del C; continue
    if p.mat not in TEX: continue
    C, m = colours(p); nv = len(C); P = np.zeros((nv, 3)); P[p.T.ravel()] = p.V.reshape(-1, 3); _, w = np.unique(P.round(2), axis=0, return_inverse=True); w = w.ravel(); T = w[p.T]
    e = np.concatenate([T[:, [0, 1]], T[:, [1, 2]]]); lab = connected_components(coo_matrix((np.ones(len(e)), e.T), shape=(w.max() + 1,) * 2), directed=False)[1][T[:, 0]]
    q = np.stack([(p.V * g[:, None]).sum(1) for g in np.array([(1, 1, 1), (4, 1, 1), (1, 4, 1), (1, 1, 4)], float) / np.array([3, 6, 6, 6])[:, None]], 1)[..., [0, 2]]; x = ((q + HALF) * s).astype(int).clip(0, im.shape[0] - 1); S = im[x[..., 1], x[..., 0]]
    order = np.argsort(lab, kind="stable"); cut = np.flatnonzero(np.diff(lab[order])) + 1; mid = np.zeros((lab.max() + 1, 3)); L = S @ [.2126, .7152, .0722]
    for g in np.split(order, cut):
        c, l = S[g].reshape(-1, 3), L[g].ravel(); lo, hi = np.percentile(l, [35, 85]); mid[lab[g[0]]] = np.median(c[(l >= lo) & (l <= hi)], 0)      # the upper middle: clear of the trees over the eaves and their shade
    ml = mid @ [.2126, .7152, .0722]; red = mid[:, 0] > 1.45 * mid[:, 1]; to = np.where(red, ml * .30, np.minimum(ml * .95, .50)); mid *= (to / np.maximum(ml, 1e-4))[:, None]; mid *= np.where(red[:, None], (1.0, .97, 1.25), (.96, 1.0, 1.10))      # against photo 370 in the game's warm sun: the red tiles far deeper, the pale roofs lighter and cooler
    out = np.zeros((nv, 3)); out[p.T.ravel()] = np.repeat(mid[lab], 3, 0); C[:, :3] = (np.clip(out / TEX[p.mat], 0, 1) * m).astype(C.dtype); del C
    print(p.node, lab.max() + 1, "roofs; lightness", np.percentile(to, [10, 50, 90]).round(3), "red", red.mean().round(2))
# the metal roofs' own picture was a mid grey (.37), so no corner colour could make a pale roof: its mean goes up to .62, its ribs as they were
B = bytes(b[o:]); raw = [B[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in j["bufferViews"]]; im_ = next(i for i in j["images"] if i.get("name") == "roof_metal"); g = lin(np.asarray(Image.open(io.BytesIO(raw[im_["bufferView"]])).convert("RGB")).astype("f4") / 255); print("metal picture's mean", g.mean().round(3)); g = np.clip(g * .62 / g.mean(), 0, 1); g = np.where(g <= .0031308, g * 12.92, 1.055 * np.maximum(g, 1e-9) ** (1 / 2.4) - .055)
t = io.BytesIO(); Image.fromarray((g * 255 + .5).astype("u1")).save(t, "WEBP", quality=90, method=6); raw[im_["bufferView"]] = t.getvalue(); bin_ = bytearray()
for v, r in zip(j["bufferViews"], raw): bin_ += b"\0" * (-len(bin_) % 16); v["byteOffset"] = len(bin_); v["byteLength"] = len(r); bin_ += r
bin_ += b"\0" * (-len(bin_) % 4); j["buffers"][0]["byteLength"] = len(bin_); J = json.dumps(j, separators=(",", ":")).encode(); J += b" " * (-len(J) % 4)
open(OUT, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(J) + len(bin_)) + struct.pack("<I4s", len(J), b"JSON") + J + struct.pack("<I4s", len(bin_), b"BIN\0") + bin_)
