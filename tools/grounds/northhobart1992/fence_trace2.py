"""The fence line once more, read off the 1992 aerial unwrapped along the November trace: OFF is how far the real fence stands
inside (+) or outside (-) that trace at each distance along it, in metres. Writes world.json's fence (the old one is kept as
world_nov_fence.json). Run once: it stops if the new line is already in."""
import json, os
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter1d
from shapely.geometry import Polygon
H = os.path.dirname(os.path.abspath(__file__)); W = json.load(open(H + "/world.json")); old = W["fences"][0]["xy"]
if os.path.exists(H + "/world_nov_fence.json"): old = json.load(open(H + "/world_nov_fence.json"))
else: json.dump(old, open(H + "/world_nov_fence.json", "w"))
OFF = [(0, .4), (5, .75), (10, 1.45), (12.5, 1.65), (15, 1.6), (20, 1.7), (22, 1.9), (26, 1.9), (30, 1.4), (35, .95), (38, .55), (40, .1), (42, 0), (45, 0), (48, .1), (50, .15), (53, .4), (55, .3), (57, -.2), (60, -.5), (63, -.7), (66, -.5),
 (70, -.4), (75, -.25), (80, -.2), (85, -.1), (90, -.4), (95, -.45), (100, -.05), (101.5, .1), (105, -.25), (108, -.35), (112, -.15), (114, -.1), (118, -.2), (122, -.25), (126, -.1), (130, -.25), (135, -.45), (140, -.5), (145, -.5), (150, -.4),
 (156, -.25), (161, -.2), (166, -.1), (188, -.05), (191, -.05), (196, -.4), (200, -.6), (206, -.25), (211, .1), (215, .6), (217, .8), (220, .5), (223, .2), (226, -.3), (229, -.2), (231, .1), (233, .5), (235, .3), (238, .05), (241, -.1), (246, -.1),
 (251, -.05), (256, -.2), (259, 0), (264, -.1), (270, .1), (274, .05), (276, -.1), (281, -.25), (285, -.55), (290, -.9), (294, -.7), (297, .2), (299, .5), (303, .1), (307, -.35), (312, -.2), (315, -.05), (319, .1), (323, 0), (330, .15), (335, .15),
 (340, 0), (342, -.25), (347, -.2), (350, -.55), (353, -1.1), (356, -1.6), (359, -1.8), (362, -1.75), (365, -1.1), (370, -1.35), (375, -1.4), (378, -1.2), (382, -1.0), (387, -.8), (392, -.7), (402, -.65), (407, -.55), (412, -.5), (417, -.5),
 (422, -.45), (425, -.3), (430, -.05), (432, .1), (436, -.05), (440, .05), (444, .35), (447, .4)]
R = Polygon(old).exterior; L = R.length; s = np.array([p[0] for p in OFF], float); o = np.array([p[1] for p in OFF]); f = PchipInterpolator(np.r_[s - L, s, s + L], np.r_[o, o, o])
q = np.arange(0, L, .25); P = np.array([R.interpolate(v).coords[0] for v in q]); tg = np.array([R.interpolate((v + .9) % L).coords[0] for v in q]) - np.array([R.interpolate((v - .9) % L).coords[0] for v in q])
tg = gaussian_filter1d(tg, 3, axis=0, mode="wrap"); tg /= np.linalg.norm(tg, axis=1)[:, None]; n = np.c_[-tg[:, 1], tg[:, 0]]; c = P.mean(0); n *= np.sign(((c - P) * n).sum(1))[:, None]
X = P + f(q)[:, None] * n; X = gaussian_filter1d(X, 5, axis=0, mode="wrap"); new = Polygon(X).exterior; K = 150
out = [list(np.round(new.interpolate(i / K, normalized=True).coords[0][:2], 3)) for i in range(K)]
W["fences"][0]["xy"] = [[float(a), float(b)] for a, b in out]; json.dump(W, open(H + "/world.json", "w", newline=""), indent=0); print("length %.1f -> %.1f, %d posts, valid %s" % (L, Polygon(out).exterior.length, K, Polygon(out).is_valid))
