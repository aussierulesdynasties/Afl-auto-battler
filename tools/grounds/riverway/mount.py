"""mount.py PART1.glb PART2.glb NEAR_LAND.webp OUTDIR : the woods on Mount Stuart and its spur, behind the south-east boundary in every photo of the ground.

Run after far_land.py (--space 22) and real_range.py (--wood 50,58,36 --blue 4500), on their files. The aerial was taken in the dry, so far_land.py's search for green finds
few trees up there; the photos show open eucalypt woodland all over the slopes. Every raised spot (30 m over the ground or more) out to 4.6 km gets a low crown of
four triangles, about 17 m apart, missing where the aerial is palest (the tracks, the quarry, the bare tops). Colours off the 2016 photo from the stand: the near spur and the
ridge behind it are sunlit olive with soft darker specks, the summit past 4.6 km stands dark blue. Far land and crowns take the paint adl_ranges (GroundModels.RANGES_SHADER), so they go dark after
sunset; the hill's foot inside the traced map does the same through GroundModels.DARK_HILLS."""
import json, os, shutil, struct, sys
import cv2, numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE)]
import near_land as N
from far_land import aerial, recolour
from glbkit import Kit
from scipy.interpolate import LinearNDInterpolator
P1, P2, NL, OUT = sys.argv[1:5]; LUM = np.array([.2126, .7152, .0722])
class A: lat, lon, cache = -19.317618, 146.731873, "D:/Temp/claude/gtiles20"
rng = np.random.default_rng(5); k = Kit(P1); L = {n: np.unique(np.concatenate([p.V.reshape(-1, 3) for p in k.prims if p.node.startswith(n)]).round(2), axis=0) for n in ("bg_near_ground", "bg_far_terrain")}
near, far = L["bg_near_ground"], L["bg_far_terrain"]; far = far[np.hypot(far[:, 0], far[:, 2]) < 6000]; E = np.abs(near[:, [0, 2]]).max(); I = [LinearNDInterpolator(x[:, [0, 2]], x[:, 1]) for x in (near, far)]
land = lambda x, z: np.where(np.maximum(abs(x), abs(z)) < E - 2, I[0](x, z), I[1](x, z))
R1, SP = 4600, 17; u = np.arange(-R1, R1, SP); X, Z = [c.ravel() + rng.uniform(-.45, .45, c.size) * SP for c in np.meshgrid(u, u)]; r = np.hypot(X, Z); i = (r > 640) & (r < R1); X, Z = X[i], Z[i]; Y = land(X, Z)
i = Y > 30; X, Z, Y = X[i], Z[i], Y[i]; im = aerial(A, R1 + 50, 2300, 16); g = cv2.GaussianBlur(N.lin(im[..., ::-1].astype("f4") / 255) @ LUM, (0, 0), 2.5); s = 2300 / 2 / (R1 + 50); q = g[((Z + R1 + 50) * s).astype(int), ((X + R1 + 50) * s).astype(int)]
# facing the ground only: what lies over the ridge is never seen
d = np.hypot(X, Z); seen = np.ones(len(X), bool)
for f in np.linspace(.25, .97, 25): h = land(X * f, Z * f); seen &= ~(np.nan_to_num(h, nan=0) > 12 + (Y + 14 - 12) * f)
lo, hi = np.percentile(q, [50, 97]); keep = seen & (rng.uniform(0, 1, len(q)) > np.clip((q - lo) / (hi - lo), .06, .97)); X, Z, Y, q, d = X[keep], Z[keep], Y[keep], q[keep], d[keep]; n = len(X); print("crowns", n)
w = rng.uniform(4, 8, n) * (1 + .25 * (d > 2500)); h = rng.uniform(4.5, 8.5, n); t = rng.uniform(0, 1.57, n); a = t[:, None] + np.arange(4) * np.pi / 2; j = rng.uniform(.8, 1.2, (n, 4))
ring = np.stack([X[:, None] + np.cos(a) * w[:, None] * j, (Y + h * .1)[:, None] + rng.uniform(-.6, .6, (n, 4)), Z[:, None] + np.sin(a) * w[:, None] * j], -1); top = np.stack([X, Y + h, Z], -1)[:, None]; bot = np.stack([X, Y - 1, Z], -1)[:, None]
T = np.stack([ring, np.broadcast_to(top, ring.shape), np.roll(ring, -1, 1)], 2); m = np.cross(T[..., 1, :] - T[..., 0, :], T[..., 2, :] - T[..., 0, :]); T[m[..., 1] < 0] = T[m[..., 1] < 0][:, [0, 2, 1]]
blue = np.clip((d - 4300) / 700, 0, 1)[:, None]; tone = (np.array([44, 45, 22]) * (1 - blue) + np.array([16, 28, 40]) * blue) * rng.uniform(.75, 1.2, n)[:, None]; C = np.repeat(np.repeat(tone[:, None], 4, 1)[:, :, None], 3, 2)
b = Kit(P2); b.paint("adl_ranges", rough=1.0); V = T.reshape(-1, 3, 3); b.add("adl_ranges", V, node="bg_trees_joined_s16", col=C.reshape(-1, 3, 3).clip(0, 255)); b.save(os.path.join(OUT, "part2.glb")); print("triangles", len(V))
# the far land: sunlit olive to 4.3 km, the summit's dark blue past 5 km
def fn(P):
    p = next(p for p in k.prims if p.node == "bg_far_terrain"); C = k.acc(p.src["attributes"]["COLOR_0"])[:, :3].astype(float); r = np.hypot(P[:, 0], P[:, 2]); up = np.clip((P[:, 1] - 20) / 40, 0, 1)[:, None] * (r < 9000)[:, None]; b = np.clip((r - 4300) / 700, 0, 1)[:, None]
    y = (C @ LUM)[:, None]; y = (y / np.median(y[(up[:, 0] > .9)])).clip(.6, 1.6); near = np.where((r < 3400)[:, None], [.043, .041, .010], [.055, .044, .009]); return C * (1 - up) + up * y ** .5 * (near * (1 - b) + np.array([.006, .014, .024]) * b)
p1 = os.path.join(OUT, "part1.glb"); shutil.copyfile(P1, p1); recolour(p1, "bg_far_terrain", fn); q = open(p1, "rb").read(); L = struct.unpack("<I", q[12:16])[0]; j = json.loads(q[20:20 + L]); [m.update(name="adl_ranges") for m in j["materials"] if m["name"].lower() == "far"]
js = json.dumps(j, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4); body = q[20 + L:]; open(p1, "wb").write(struct.pack("<III", 0x46546C67, 2, 20 + len(js) + len(body)) + struct.pack("<II", len(js), 0x4E4F534A) + js + body)
# the hill's ground in the traced land map
m = np.asarray(Image.open(NL)).astype("f4"); px = m.shape[0]; half = 1500; e = 200; gx, gz = np.meshgrid((np.arange(e) + .5) / e * 2 * half - half, (np.arange(e) + .5) / e * 2 * half - half); H = np.nan_to_num(land(gx, gz), nan=0).astype("f4"); f = cv2.resize(np.clip((H - 14) / 26, 0, 1), (px, px), interpolation=cv2.INTER_LINEAR)[..., None]
l = N.lin(m[..., :3] / 255); y = (l @ LUM)[..., None]; hill = N.lin(np.array([60, 58, 27.]) / 255) * (y / np.median(y[f > .9])) ** .35; m[..., :3] = N.enc(l * (1 - f) + hill * f).clip(0, 1) * 255; print("hill ground: was", (N.enc(np.median(l[f[..., 0] > .9], 0)) * 255).round(), "now", np.median(m[..., :3][f[..., 0] > .9], 0).round())
Image.fromarray(m.round().astype("u1"), Image.open(NL).mode).save(os.path.join(OUT, "near_land.webp"), quality=92, method=6)
