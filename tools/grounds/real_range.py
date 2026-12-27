"""real_range.py SLUG LAT LON IN.glb OUT.glb [--tone .72] [--wood R,G,B] [--rise 60] [--blue M] : the far country's shape, where a real mountain stands behind the ground.

The cut-down backdrops carry bg_far_terrain at 1 km cells: Mount Stuart, 6 km from Riverway Stadium and in every photo of it, was four flat triangles. This lays the
real land instead: rings from the near land's edge out to 30 km, fine near (about 25 m at 1.5 km, 100 m at 7 km) and coarse far, heights from the same measured
bare earth as the near land (tools/grounds/terrain), smooth-shaded. Each corner takes the real land's tone (the aerial, looked at and averaged over its own cell,
never copied) times --tone; land that rises more than --rise m above the ground and is wooded goes to --wood's hue (sRGB, off the photos), because the aerial was
taken in the dry and the photos were not; past --blue m it takes the blue of distance. Inside the near land's square the rings run just under it. LAT LON is the model's own origin."""
import argparse, os, sys
import cv2, numpy as np
from scipy.interpolate import LinearNDInterpolator
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, "terrain")]
import near_land as N, terrain as T
from far_land import aerial, wet
from glbkit import Kit
LUM = np.array([.2126, .7152, .0722])

q = argparse.ArgumentParser(); q.add_argument("slug"); q.add_argument("lat", type=float); q.add_argument("lon", type=float); q.add_argument("src"); q.add_argument("out"); q.add_argument("--tone", type=float, default=.72)
q.add_argument("--wood"); q.add_argument("--rise", type=float, default=60); q.add_argument("--blue", type=float, default=1e9); q.add_argument("--cache", default="D:/Temp/claude/gtiles20")
a = q.parse_args(); k = Kit(a.src); g = dict(T.grounds()[a.slug]); g["lat"], g["lon"] = a.lat, a.lon
near = np.unique(np.concatenate([p.V.reshape(-1, 3) for p in k.prims if p.node.startswith("bg_near_ground")]).round(2), axis=0); E = np.abs(near[:, [0, 2]]).max(); NI = LinearNDInterpolator(near[:, [0, 2]], near[:, 1])
R = [E * .9]
while R[-1] < 30000: R.append(min(30000, R[-1] + max(26, R[-1] * .026) * (1 if R[-1] < 9000 else 2.6)))
R = np.array(R); nb = 420; t = np.arange(nb) * 2 * np.pi / nb; RR, TT = np.meshgrid(R, t, indexing="ij"); X, Z = RR * np.sin(TT), -RR * np.cos(TT)
la, lo = T.to_latlon(a.lat, a.lon, X, -Z); H = np.where(RR < 9500, T.sample_mapterhorn(la, lo, 13), T.sample_mapterhorn(la, lo, 12)); h0 = float(T.sample_mapterhorn(np.array([a.lat]), np.array([a.lon]), 14)[0]); H = np.nan_to_num(H, nan=h0) - h0 - RR ** 2 / (2 * 6371000.0)
i = np.maximum(abs(X), abs(Z)) < E - 2; H[i] = np.minimum(H[i], np.nan_to_num(NI(X[i], Z[i]), nan=-2)) - 1.5; print("highest", H.max().round(), "m; at 5-8 km", H[(RR > 5000) & (RR < 8000)].max().round(), "corners", H.size)
P = np.stack([X, H, Z], -1)
# smooth normals off the grid
dr = np.gradient(P, axis=0); dt = np.roll(P, -1, 1) - np.roll(P, 1, 1); n = np.cross(dt, dr); n /= np.linalg.norm(n, axis=-1, keepdims=True); n *= np.sign(n[..., 1:2])
# tones
def tones(half, px, z, blur):
    im = aerial(a, half, px, z); w = wet(im); c = N.lin(im[..., ::-1].astype("f4") / 255); m = (~w).astype("f4"); s = blur / (2 * half / px); G = lambda x: cv2.GaussianBlur(x, (0, 0), s); return half, px, G(c * m[..., None]) / np.maximum(G(m), .05)[..., None], w
C = np.zeros(P.shape)
for r0, r1, (half, px, c, w) in ((0, 9000, tones(9000, 3000, 14, 13)), (9000, 1e9, tones(31000, 2000, 11, 120))):
    i = (RR >= r0) & (RR < r1); u = ((Z[i] + half) / 2 / half * px).clip(0, px - 1).astype(int), ((X[i] + half) / 2 / half * px).clip(0, px - 1).astype(int); C[i] = c[u]
Y = C @ LUM; print("tone, whole", C.reshape(-1, 3).mean(0).round(3), "raised", C[H > a.rise].mean(0).round(3), "its lightness", np.percentile(Y[H > a.rise], [5, 50, 95]).round(3))
if a.wood:
    v = N.lin(np.array([float(x) for x in a.wood.split(",")]) / 255); y = (Y / np.median(Y[(H > a.rise) & (RR < 9000)])).clip(.45, 1.7); f = np.clip((H - a.rise * .4) / (a.rise * .6), 0, 1)[..., None]; C = C * a.tone * (1 - f) + v * y[..., None] * f * np.where((RR > a.blue)[..., None], [.8, 1, 1.35], 1)
else: C = C * a.tone
m = len(R); I, J = np.meshgrid(np.arange(m - 1), np.arange(nb), indexing="ij"); K = (J + 1) % nb; F = np.concatenate([np.stack([I * nb + J, (I + 1) * nb + J, I * nb + K], -1).reshape(-1, 3), np.stack([I * nb + K, (I + 1) * nb + J, (I + 1) * nb + K], -1).reshape(-1, 3)])
P, n, C = P.reshape(-1, 3), n.reshape(-1, 3), C.reshape(-1, 3).clip(0, 1); f = P[F]; up = np.cross(f[:, 1] - f[:, 0], f[:, 2] - f[:, 0])[:, 1] < 0; F[up] = F[up][:, [0, 2, 1]]
o = next(p for p in k.prims if p.node == "bg_far_terrain"); mat = o.mat; print("was", sum(len(p.V) for p in k.prims if p.node == "bg_far_terrain"), "triangles, now", len(F))
for p in k.prims:
    if p.node == "bg_far_terrain": p.keep[:] = False
k.new.setdefault(("bg_far_terrain", mat, True), []).append((P[F], n[F], np.zeros((len(F), 3, 2)), C[F])); k.save(a.out)
