"""far_tone.py IN_DIR OUT_DIR AERIAL_DIR : the land past the town, brought to its real tones (photos 05 and 00: dark, blue-green, tree-covered).

Mars has two far lands on top of each other: `far_land` (mars_part2.glb, 33 x 95 m cells at the map's edge, coloured by a small picture) and the
backdrop's `bg_far_terrain` (1 km cells, coloured by corner). Both were pale: one buff, one cream. Each corner now takes the average tone of the real
land round it (aerials looked at and averaged over the cell, never copied: far15.png 10 km square, far13.png 32 km, far11.png 54 km), water left out,
seen as from a low height, where the trees hide the paddocks between them, with the blue of distance. The coarse one goes 40 m down inside 8 km, so the
fine one is what is seen beside the town."""
import io, json, os, struct, sys
import cv2, numpy as np
from PIL import Image
sys.path[:0] = [os.path.dirname(os.path.dirname(os.path.abspath(__file__)))]
lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4); enc = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - .055)
LUM = np.array([.2126, .7152, .0722]); I, O, D = sys.argv[1:4]
LO, HI = .006, .35                       # the aerial's darkest bush and palest paddock (linear lightness): the picture's two ends
BLUE = np.array([.034, .052, .074])      # what distance turns the ranges to (photo 00's skyline)


def field(name, half, smooth):
    im = cv2.imread(os.path.join(D, name)); l = cv2.cvtColor(im.astype("f4") / 255, cv2.COLOR_BGR2Lab); rough = np.sqrt(np.maximum(cv2.blur(l[..., 0] ** 2, (7, 7)) - cv2.blur(l[..., 0], (7, 7)) ** 2, 0))
    wet = cv2.morphologyEx(((l[..., 2] < 0) & (l[..., 0] < 34) & (rough < 2.5)).astype("u1"), cv2.MORPH_OPEN, np.ones((5, 5), "u1")) > 0
    k = (~wet).astype("f4"); c = lin(im[..., ::-1].astype("f4") / 255).astype("f4"); s = smooth / (2 * half / im.shape[0]); g = lambda x: cv2.GaussianBlur(x, (0, 0), s)
    return half, g(c * k[..., None]) / np.maximum(g(k), .02)[..., None], c[~wet]


F = [field("far15.png", 5000, 14), field("far13.png", 16000, 35), field("far11.png", 27000, 160)]


def real(P):
    r = np.abs(P[:, [0, 2]]).max(1); o = np.zeros((len(P), 3))
    for n, (half, c, _) in enumerate(F):
        lo = [0, 4900, 15800][n]; hi = [4900, 15800, 1e9][n]; i = (r >= lo) & (r < hi); q = ((P[i][:, [2, 0]] + half) / 2 / half * c.shape[0]).clip(0, c.shape[0] - 1).astype(int); o[i] = c[q[:, 0], q[:, 1]]
    return o


# the colour that goes with each lightness: averages of the whole district, sixteen steps, smoothed
A = np.concatenate([F[0][2][::7], F[1][2][::7]]); al = A @ LUM; E = np.geomspace(LO, HI, 17); step = np.array([A[(al >= E[i]) & (al < E[i + 1])].mean(0) for i in range(16)]); mid = np.sqrt(E[1:] * E[:-1]); hue = step / (step @ LUM)[:, None]
u_of = lambda L: np.log(np.clip(L, LO, HI) / LO) / np.log(HI / LO)


def shown(L):
    """lightness as seen from the stands: the dark bush lifted a little (sun on its crowns), the paddocks held down (trees stand in front of them)"""
    return .011 + .075 * u_of(L) ** 3


def tone(L, r):
    h = np.stack([np.interp(np.log(np.clip(L, LO, HI)), np.log(mid), hue[:, c]) for c in range(3)], -1); h = .6 * h + .4 * np.array([.82, 1.06, .92]); h /= (h @ LUM)[..., None]
    f = 1 - np.exp(-np.maximum(r - 1900, 0) / 9000); return (shown(L)[..., None] * h) * (1 - f)[..., None] + BLUE * f[..., None]


R0, R1 = 1900., 26000.; v_of = lambda r: np.log(np.clip(r, R0, R1) / R0) / np.log(R1 / R0)


def read(p): b = open(p, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; return json.loads(b[20:20 + n]), bytearray(b[28 + n:])


def write(p, j, b):
    b += b"\0" * (-len(b) % 4); j["buffers"][0]["byteLength"] = len(b); t = json.dumps(j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4)
    open(p, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(b)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(b), 0x004E4942) + bytes(b))


def view(j, b, a):
    a = j["accessors"][a]; v = j["bufferViews"][a["bufferView"]]; t = {5121: "u1", 5123: "<u2", 5126: "<f4"}[a["componentType"]]; w = {"VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]; assert not v.get("extensions")
    s = v.get("byteStride") or w * np.dtype(t).itemsize; return np.ndarray((a["count"], w), t, b, v.get("byteOffset", 0) + a.get("byteOffset", 0), (s, np.dtype(t).itemsize))


def main():
    os.makedirs(O, exist_ok=True); prim = lambda j, n: next(m for m in j["meshes"] if m["name"] == n)["primitives"][0]
    j, b = read(os.path.join(I, "mars_part2.glb")); p = prim(j, "far_land"); P = np.array(view(j, b, p["attributes"]["POSITION"]), float); L = real(P) @ LUM; r = np.hypot(P[:, 0], P[:, 2]); uv = view(j, b, p["attributes"]["TEXCOORD_0"]); uv[:, 0] = u_of(L).clip(.004, .996); uv[:, 1] = v_of(r).clip(.01, .99); del uv
    U, V = np.meshgrid((np.arange(256) + .5) / 256, (np.arange(64) + .5) / 64); C = tone(LO * (HI / LO) ** U, R0 * (R1 / R0) ** V); f = io.BytesIO(); Image.fromarray((enc(C) * 255).round().clip(0, 255).astype("u1")).save(f, "PNG"); d = f.getvalue(); Image.open(f).save(os.path.join(O, "far_land.png"))
    im = j["images"][j["textures"][j["materials"][p["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]; b += b"\0" * (-len(b) % 4); bv = j["bufferViews"][im["bufferView"]]; bv["byteOffset"] = len(b); bv["byteLength"] = len(d); b += d; write(os.path.join(O, "mars_part2.glb"), j, b)
    q = enc(tone(L, r)) * 255; print("far_land", len(P), "corners; colour near", q[r < 4000].mean(0).round(), "spread", np.percentile(q[r < 4000].mean(1), [5, 50, 95]).round(), "6-12 km", q[(r > 6000) & (r < 12000)].mean(0).round(), "far", q[r > 18000].mean(0).round())
    j, b = read(os.path.join(I, "mars_backdrop_part1.glb")); p = prim(j, "bg_far_terrain"); X = view(j, b, p["attributes"]["POSITION"]); P = np.array(X, float); r = np.hypot(P[:, 0], P[:, 2]); L = real(P) @ LUM; K = view(j, b, p["attributes"]["COLOR_0"]); m = {1: 255, 2: 65535, 4: 1}[K.itemsize]; K[:, :3] = tone(L, r) * m
    X[:, 1] = P[:, 1] - 40 * np.clip((11000 - r) / 3000, 0, 1); a = j["accessors"][p["attributes"]["POSITION"]]; a["min"], a["max"] = [np.array(X).min(0).tolist(), np.array(X).max(0).tolist()]; del X, K; write(os.path.join(O, "mars_backdrop_part1.glb"), j, b); print("bg_far_terrain", len(P), "corners")


main()
