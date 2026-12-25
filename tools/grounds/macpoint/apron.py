"""Macquarie Point: the paved apron round the stadium's foot (numpy, trimesh).

    python tools/grounds/macpoint/apron.py IN.glb OUT.glb       (from the repo's root; IN is the model before this step)

The land under the stadium was cut out in 7.5 m steps, in places wider than the outer wall, and the wall's foot hung up to 1.5 m over it: the
harbour's water showed through as teal triangles all round. The published pictures of the stadium show pale paving round it (Macquarie Point
Development Corporation, 2025). The apron leaves the wall level for 3 m, then falls or climbs to the land 14 m out, over any road on its way."""
import json, struct, sys
import numpy as np, trimesh
sys.path.insert(0, "tools/grounds")
from glbkit import Kit
IN, OUT = sys.argv[1:3]; b = Kit("assets/grounds/macpoint/macpoint_backdrop_part1.glb"); N = 240
FLAT = {"ground", "road_asphalt", "road_kerb", "road_line", "carparks", "carparks_plain", "plaza"}; S = []
for p in b.prims:
    if p.mat in FLAT: c = p.V.mean(1); S.append(p.V[np.hypot(c[:, 0], c[:, 2]) < 200])
S = np.concatenate(S); R = trimesh.Trimesh(S.reshape(-1, 3), np.arange(len(S) * 3).reshape(-1, 3), process=False).ray
t = np.arange(N) * 2 * np.pi / N; k = Kit(IN); W = np.concatenate([p.V for p in k.prims if p.mat == "clad_mp"]).reshape(-1, 3); a = np.arctan2(W[:, 2], W[:, 0]) % (2 * np.pi)
i = np.argsort(a); wall = np.interp(t, a[i], np.hypot(W[:, 0], W[:, 2])[i], period=2 * np.pi)   # the wall is an oval turned about 30 degrees
E = np.array([-1.5, 1., 3., 5., 7., 9., 11., 14.]); X = (wall + E[:, None]) * np.cos(t); Z = (wall + E[:, None]) * np.sin(t)
o = np.stack([X, np.full(X.shape, 60.), Z], 2).reshape(-1, 3); h, r, _ = R.intersects_location(o, np.tile([0, -1., 0], (len(o), 1))); top = np.full(len(o), np.nan)
for y, i in zip(h[:, 1], r): top[i] = y if np.isnan(top[i]) else max(top[i], y)
top = top.reshape(X.shape); land = top[-1].copy(); land[np.isnan(land)] = np.nanmedian(land)
Y = np.zeros(X.shape); w = np.clip((E - 3) / 11, 0, 1); w = w * w * (3 - 2 * w)
for k in range(len(E)): Y[k] = np.maximum(.03 * (1 - w[k]) + (land + .05) * w[k], np.where(np.isnan(top[k]), -9, top[k] + .05))
ring = lambda Y, r: np.stack([np.roll(Y, i, 1) for i in range(-r, r + 1)]); Y = np.maximum(ring(ring(Y, 1).max(0), 2).mean(0), Y); P = np.stack([X, Y, Z], 2); foot = P[-1] + [0, -.7, 0]; P = np.concatenate([P, foot[None]]); n = np.roll(np.arange(N), -1)
T = np.concatenate([np.concatenate([np.stack([P[k], P[k + 1][n], P[k + 1]], 1), np.stack([P[k], P[k][n], P[k + 1][n]], 1)]) for k in range(len(P) - 1)])
nr = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); T = T if np.median(nr[:, 1]) > 0 else T[:, ::-1]
d = open(IN, "rb").read(); q = struct.unpack("<I", d[12:16])[0]; j = json.loads(d[20:20 + q]); bb = 28 + q; UV = None
for m in j["meshes"]:
    for p in m["primitives"]:
        if j["materials"][p["material"]]["name"] == "paving":
            g = lambda i, c: np.frombuffer(d, "<f4", j["accessors"][i]["count"] * c, bb + j["bufferViews"][j["accessors"][i]["bufferView"]].get("byteOffset", 0) + j["accessors"][i].get("byteOffset", 0)).reshape(-1, c)
            a, u = g(p["attributes"]["POSITION"], 3), g(p["attributes"]["TEXCOORD_0"], 2); UV = np.linalg.lstsq(np.c_[a, np.ones(len(a))], u, rcond=None); print("paving map", UV[0].round(3).tolist(), "fit", UV[1])
M = UV[0]; uv = np.concatenate([T.reshape(-1, 3), np.ones((len(T) * 3, 1))], 1) @ M; k = Kit(IN); k.clone("paving", "apron_paving", doubleSided=False); k.add("apron_paving", T.astype("f4"), uv=uv.reshape(-1, 3, 2).astype("f4"), node="apron"); k.save(OUT)
print("apron", len(T), "triangles, height at the wall", Y[1].min().round(2), Y[1].max().round(2), "at its edge", Y[-1].min().round(2), Y[-1].max().round(2))
