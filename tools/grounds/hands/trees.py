"""trees.py MASK.npy IN OUT : the trees round Hands Oval. MASK = the canopy seen from straight above (640 m square, north up); inside the reserve the trees standing
there today, measured off the 2024 photo from the south-east (base, height and crown of each; those along the east road, their feet hidden, placed by the aerial), everywhere else the aerial's own canopy (riverway/tree_places.py)."""
import os, subprocess, sys, numpy as np, shapely
from shapely.geometry import Polygon
HERE = os.path.dirname(os.path.abspath(__file__)); MASK, IN, OUT = sys.argv[1:4]
# x, z, height, crown radius, 2 = Norfolk pine
SEEN = np.array([(-141.0, -4.3, 29.7, 7.3, 0), (-135.6, -15.6, 23.0, 6.8, 0), (-132.2, -25.2, 22.2, 6.8, 0), (-136.1, -36.1, 18.8, 5.5, 0), (-167.6, -40.2, 24.5, 2.9, 2), (-154.0, -56.2, 26.6, 2.9, 2), (-107.4, -104.3, 30.6, 4.1, 2), (-90.5, -130.5, 22.3, 5.7, 2), (-136.9, -72.9, 14.1, 6.5, 0), (-123.7, -91.3, 10.0, 5.2, 0), (-109.4, -90.6, 5.8, 5.6, 0), (-66.2, -95.4, 13.2, 5.1, 0), (-62.9, -102.3, 8.1, 3.3, 0), (-45.2, -99.6, 10.6, 6.1, 0), (-3.0, -103.2, 13.6, 5.9, 0), (19.7, -98.1, 11.2, 4.6, 0), (24.6, -103.6, 8.1, 3.4, 0), (37.2, -104.2, 24.9, 6.9, 0), (54.1, -99.5, 9.3, 4.2, 0), (55.2, -106.4, 7.0, 3.1, 0), (62.7, -90.0, 6.3, 2.6, 0), (80.1, -91.2, 23.9, 9.8, 0), (87.4, -89.6, 14.9, 6.1, 0), (98.0, -84.0, 25.8, 5.7, 2), (95.4, -60.4, 11.1, 4.5, 0), (104.0, -73.0, 20.0, 7.5, 0), (106.0, -63.0, 17.0, 6.5, 0), (106.0, -55.0, 12.1, 5.0, 0), (101.3, -13.0, 16.0, 7.2, 0), (103.6, -25.5, 13.0, 5.6, 0), (-33.5, 123.5, 21.6, 8.7, 0), (6.0, 120.3, 17.3, 8.5, 0), (18.9, 115.2, 7.8, 4.2, 0), (32.7, 125.9, 17.3, 7.3, 0), (46.7, 98.8, 22.2, 11.5, 0), (-106.8, 131.2, 13.1, 5.0, 2), (-55.3, 134.2, 18.5, 7.2, 0), (-27.1, 137.4, 11.0, 6.3, 0), (-5.2, 138.4, 11.6, 4.6, 0), ])
RES = Polygon([(-153, -107), (-93, -112), (-20, -120), (5, -122), (30, -121), (59, -113), (84, -100), (103, -87), (112, -74), (111, -45), (102, -12), (88, 34), (56, 138), (50, 157), (-154, 157), (-145, 100), (-143.5, 55), (-149.5, 0), (-156, -50)])
CAM, AT = np.array([200.86, 131.24, 130.98]), np.array([121.20, 100.90, 78.69]); F = (AT - CAM) / np.linalg.norm(AT - CAM); R = np.cross(F, [0, 1, 0]); R /= np.linalg.norm(R); U = np.cross(R, F); L = 679 / np.tan(np.radians(46.09) / 2)
m = np.load(MASK).astype(bool); n = m.shape[0]; yy, xx = np.mgrid[:n, :n]; X, Z = (xx + .5) * 640 / n - 320, (yy + .5) * 640 / n - 320
D = np.stack([X, 0 * X, Z], -1) - CAM; d = D @ F; seen = (d > 0) & (np.abs(D @ R / d * L) < 940) & (np.abs(D @ U / d * L) < 660)      # the part of the reserve the photo shows
keep = shapely.from_wkb(open(OUT + "/keep.wkb", "rb").read()); shapely.prepare(keep); res = shapely.contains_xy(RES, X, Z); m &= ~(res & seen); m &= ~(res & shapely.contains_xy(keep, X, Z))
np.save(OUT + "/mask_used.npy", m)
subprocess.run([sys.executable, HERE + "/../riverway/tree_places.py", OUT + "/mask_used.npy", IN + "/backdrop_trees.bin", IN + "/backdrop_trees_col.bin", OUT], check=True)
T = np.fromfile(OUT + "/backdrop_trees.bin", "<f4").reshape(-1, 6); C = np.fromfile(OUT + "/backdrop_trees_col.bin", "<f4").reshape(-1, 3); O = np.fromfile(IN + "/backdrop_trees.bin", "<f4").reshape(-1, 6); OC = np.fromfile(IN + "/backdrop_trees_col.bin", "<f4").reshape(-1, 3); rng = np.random.default_rng(5)
bad = np.array([keep.distance(shapely.Point(t[0], t[2])) < min(t[4], 3) * .8 and RES.contains(shapely.Point(t[0], t[2])) for t in T]); T, C = T[~bad], C[~bad]
con = O[:, 5] >= 2; new = []; nc = []
for x, z, h, r, c in SEEN:
    q = np.hypot(O[:, 0] - x, O[:, 2] - z); I = np.argsort(q)[:6]; y = float(np.median(O[I, 1])); J = np.flatnonzero(con == (c == 2)); J = J[np.argsort(q[J])[:12]]; j = rng.choice(J); parts = [(x, z, h, r)]
    if c != 2 and r > 6.4:      # a wide gum is several crowns on one trunk
        a = rng.uniform(0, 6.28); parts = [(x, z, h, r * .72)] + [(x + np.cos(a + k * 2.09) * r * .5, z + np.sin(a + k * 2.09) * r * .5, h * rng.uniform(.76, .9), r * rng.uniform(.5, .6)) for k in range(3)]
    for p in parts: new.append((p[0], y, p[1], p[2], p[3], O[j, 5])); nc.append(OC[j])
new = [[-53.0, t[1], -101.5, t[3], 4.5, *t[5:]] if np.hypot(t[0] + 45.2, t[2] + 99.6) < 1 else t for t in new]      # the 2023 photo of the name wall shows this one beside its camera, not over it
np.concatenate([T, np.array(new)]).astype("<f4").tofile(OUT + "/backdrop_trees.bin"); np.concatenate([C, np.array(nc)]).astype("<f4").tofile(OUT + "/backdrop_trees_col.bin"); print("off the paving", int(bad.sum()), "measured", len(SEEN), "as", len(new), "crowns; all", len(T) + len(new), "were", len(O))
