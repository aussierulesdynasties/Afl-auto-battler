"""land_level.py REAL_terrain.bin gmhba.glb OUT_terrain.bin : GMHBA's real land fitted to the feet of the stands.

REAL_terrain.bin comes from tools/grounds/terrain (build + godot) about the real centre circle, 38.1581084 S 144.3545909 E (until 26 Dec 2026 the file was
made about a point 170 m further west, so the land lay 170 m out). The model stands on turf level; the real land outside is up to 1.4 m lower along the
south (and along Moorabool Street, where the walls go down to it and it stays as it is) and 1.3 m higher at the north-west entrance, where the entrance photo and the drone photo of March 2024 show paving level with the
doors. The land is laid level there and runs out to the real heights over the next 16 m. Under the stands, where the survey holds the old banks, it stays
below the floors. The lawn before the low building at gate 1 rises to that
building's door, 1.7 m up in the January 2025 photo (the survey is older than the building). The north side's outside walls stand in the real land as they are. Format: see GroundTerrain.gd."""
import os, sys
import cv2, numpy as np
from scipy import ndimage as nd
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from glbkit import Kit
C = np.array([-7.57, 12.33])             # the centre circle in the model (FIT in GroundModels.gd)
b = open(sys.argv[1], "rb").read(); h = np.frombuffer(b[:32], "<f4"); n = int(h[2]); F0 = np.frombuffer(b[32:32 + 2 * n * n], "<i2").reshape(n, n) / 100.; H = 260; B = np.zeros((2 * H, 2 * H), "u1")
for p in Kit(sys.argv[2]).prims:
    V = p.V[p.keep]; V = V[(V[..., 1].max(1) > .4) & (V[..., 1].min(1) < 16)]
    if p.mat != "pave":
        for t in ((V[:, :, [0, 2]] + H) * 8).astype("i4"): cv2.fillConvexPoly(B, t, 255, shift=3)
B = nd.binary_fill_holes(cv2.morphologyEx(B, cv2.MORPH_CLOSE, np.ones((9, 9), "u1")) > 0); d = nd.distance_transform_edt(~B) - nd.distance_transform_edt(B)
j, i = np.mgrid[0:n, 0:n]; x = i * h[1] - h[0] + C[0]; z = -(j * h[1] - h[0]) + C[1]; D = nd.map_coordinates(d, [z + H, x + H], order=1, mode="constant", cval=99)
s = lambda t: np.clip(t, 0, 1) ** 2 * (3 - 2 * np.clip(t, 0, 1)); low = 1 - s((D - 6) / 16); low = low * (1 - s(((x - 82) * .9483 + (z - 40) * .3173 + 17) / 3) * s((-(x - 82) * .3173 + (z - 40) * .9483 + 105) / 20)); q = np.hypot(np.maximum(np.abs(x + 122.5) - 27.5, 0), np.maximum(np.abs(z + 67) - 37, 0)); fore = 1 - s(q / 16); under = s((-D - 1) / 4)
out = np.where(F0 < 0, F0 * (1 - low), F0 * (1 - np.maximum(fore, under))); hill = np.zeros((2 * H, 2 * H), "u1"); cv2.fillPoly(hill, [np.array([(91, -127.5), (104, -170), (97, -143), (105, -135), (101, -122), (94, -119)], "i4") + H], 1); hd = nd.map_coordinates(nd.distance_transform_edt(1 - hill), [z + H, x + H], order=1, mode="constant", cval=99)
out = np.where(hd < 8, np.maximum(out, 1.6 * (1 - s(hd / 8))), out); open(sys.argv[3], "wb").write(h.tobytes() + np.round(out * 100).astype("<i2").tobytes() + b[32 + 2 * n * n:])
print("outside the walls: raised by up to %.1f m, lowered by up to %.1f m" % ((out - F0)[D > 0].max(), (F0 - out)[D > 0].max()))
