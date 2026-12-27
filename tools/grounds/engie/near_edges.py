"""near_edges.py CLEAN.webp OUT.webp : the land within 260 m of Engie Stadium by its real edges.

Every surface is one even tone with a hard edge: concourse paving, the main entrance's banded plaza, car parks with their bay lines, streets with kerbs, lawns,
beds, the two dirt yards. The outlines were read off today's top-down aerial, in model metres (x east, z south, the middle of the ground at 0, 0); no pixel of
it is used. Past 260 m the traced land (near_clean.py) is kept, in the same tones.
"""
import sys
import cv2, numpy as np
from PIL import Image

im = np.array(Image.open(sys.argv[1]).convert("RGBA")); n = len(im); H = 320.; k = n / 2 / H; Q = 2; C = np.zeros((n * Q, n * Q), "u1"); LINES = []
TONE = dict(asphalt=(104, 105, 109), road=(91, 92, 96), paving=(158, 146, 133), band=(124, 116, 109), concrete=(150, 149, 145), lawn=(98, 111, 62), dry=(134, 122, 80), dirt=(180, 149, 116), brick=(130, 103, 92), bed=(84, 86, 54), wood=(66, 80, 48), kerb=(172, 169, 161), bay=(200, 200, 195), clay=(190, 138, 110), court=(138, 148, 130), seam=(140, 130, 120))
NAMES = list(TONE); px = lambda q: ((np.asarray(q, float) + H) * k * Q * 16).round().astype("i4")


def area(t, *pts): cv2.fillPoly(C, [px(pts)], NAMES.index(t), cv2.LINE_8, 4)
def path(t, pts, w): p = px(pts); [cv2.line(C, tuple(int(v) for v in a), tuple(int(v) for v in b), NAMES.index(t), max(1, int(round(w * k * Q))), cv2.LINE_8, 4) for a, b in zip(p, p[1:])]
def off(pts, d):
    """The line d metres to the right of a line of points."""
    p = np.asarray(pts, float); t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; return p + np.stack([-t[:, 1], t[:, 0]], 1) * d
def street(pts, half, kerbs=True, dashes=True):
    path("road", pts, half * 2)
    if kerbs: [path("kerb", off(pts, s * half), .45) for s in (-1, 1)]
    if dashes:
        p = np.asarray(pts, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
        for a in np.arange(4, L[-1] - 4, 9.): path("bay", [[np.interp(u, L, p[:, i]) for i in (0, 1)] for u in (a, a + 3)], .16)
def bays(a, b, deep, wide=2.6, inside=None):
    """A row of parking bays: lines `deep` long to the right of the line a-b."""
    a, b = np.array(a, float), np.array(b, float); d = b - a; L = np.linalg.norm(d); d /= L; r = np.array([-d[1], d[0]])
    for s in np.arange(0, L + .1, wide):
        p = [a + d * s, a + d * s + r * deep]
        if inside is None or cv2.pointPolygonTest(np.float32(inside), tuple(map(float, (p[0] + p[1]) / 2)), False) > 0: path("bay", p, .16)


# ---- the ground cover, big things first
C[:] = NAMES.index("asphalt")
area("bed", (-262, -262), (-105, -262), (-122, -250), (-200, -222), (-262, -203)); area("wood", (140, -262), (262, -262), (262, 0), (246, -34), (222, -82), (200, -130), (178, -172), (158, -215))
area("dry", (140, -262), (158, -262), (163, -215), (183, -172), (205, -130), (228, -84), (221, -80), (199, -126), (177, -168), (156, -212)); area("bed", (103, -262), (118, -262), (120, -235), (130, -212), (152, -172), (172, -132), (192, -92), (207, -62), (228, -12), (216, -12), (194, -60), (178, -92), (158, -132), (138, -172), (116, -212), (106, -235))
# the concourse: paved to the west and south, concrete to the north and east
area("concrete", (-122, -78), (-108, -92), (-95, -103), (-80, -112), (-60, -120), (-40, -124), (-20, -128), (0, -130), (10, -133), (40, -125), (70, -112), (84, -103), (98, -85), (106, -70), (110, -50), (112, -30), (113, -10), (112, 15), (106, 38), (96, 58), (80, 75), (60, 87), (40, 97), (0, 0))
area("paving", (-122, -78), (-135, -62), (-143, -48), (-143, -40), (-138, -28), (-140, -20), (-141, 0), (-139, 12), (-134, 34), (-133, 60), (-131, 78), (-126, 92), (-118, 99), (-103, 118), (-95, 108), (-83, 113), (-70, 118), (-70, 126), (-46, 124), (-38, 111), (-20, 109), (0, 107), (20, 103), (40, 97), (0, 0))
for a in np.arange(96, 262, 9.2): c, s = np.cos(np.radians(a)), np.sin(np.radians(a)); path("seam", [(c * 96 - 2, s * 96 - 6), (c * 150 - 2, s * 150 - 6)] if False else [(c * 100 - 2, s * 100 - 6), (c * 124 - 2, s * 124 - 6)], .5)
area("paving", (-188, 58), (-176, 67), (-150, 68), (-136, 62), (-133, 40), (-140, 14), (-160, 14), (-186, 44))
# the main entrance's plaza: dark bands on the upper half (its steps), thin joints on the lower
area("paving", (-158, 121), (-150, 118), (-127, 100), (-103, 118), (-117, 137), (-113, 146), (-108, 158), (-128, 167), (-143, 172), (-147, 168), (-158, 132))
A, B, D, E = (np.array(v, float) for v in ((-129, 102.5), (-107.5, 119.5), (-142.5, 115.5), (-117, 137.)))
for u in np.linspace(.03, .97, 11): path("band", [A + (B - A) * u, D + (E - D) * u], 1.0)
for u in np.linspace(0, 1, 11): p = np.array([-157., 124.]) + (np.array([-119., 139.]) - [-157., 124.]) * u; path("seam", [p, p + np.array([.34, .94]) * (46 - 16 * u)], .22)
path("band", [(-118.6, 135), (-107.8, 120.5)], 1.6)
# lawns, beds, yards
area("lawn", (-157, 70), (-141, 65), (-131, 78), (-127, 88), (-127, 99.5), (-135, 103), (-150, 117), (-158, 121.5), (-164, 112), (-166, 100), (-165, 75)); area("bed", (-200, 68), (-168, 70), (-168, 100), (-160, 122), (-158, 131), (-172, 132), (-186, 100))
area("dry", (-230, -33), (-222, -32), (-180, -25), (-158, -19), (-157, -12), (-172, 0), (-195, 19), (-205, 20), (-212, 14), (-218, -2), (-226, -22)); area("lawn", (-226, -22), (-200, -14), (-165, -9), (-158, -12), (-172, 0), (-195, 19), (-205, 20), (-212, 14), (-218, -2))
area("dry", (-262, -38), (-253, -34), (-247, -20), (-229, 18), (-262, 31)); area("lawn", (-262, 14), (-232, 10), (-229, 18), (-262, 31)); path("concrete", [(-254, -36), (-229, 19)], 2.4)
area("bed", (-245, 62), (-222, 52), (-206, 50), (-203, 62), (-225, 68), (-240, 73)); area("dry", (-262, 68), (-246, 62), (-243, 70), (-262, 78))
area("lawn", (-104, 121), (-95, 108.5), (-83, 113), (-70, 118), (-70, 126), (-80, 132), (-100, 136), (-113, 140), (-116.5, 137)); area("bed", (-95, 109), (-83, 113.5), (-70.5, 118.5), (-70.5, 126), (-82, 130), (-92, 122)); area("bed", (-113, 140.5), (-100, 136.5), (-82, 132), (-74, 137), (-104, 152), (-110, 156))
area("dirt", (-126.5, -166.4), (-34.7, -202.8), (-17.3, -161.2), (-107.5, -128.3)); area("dirt", (100, -121), (146, -138), (151, -128), (150, -122), (110, -101), (103, -112)); area("paving", (-100, -178), (-92, -205), (-76, -205), (-70, -190))
area("bed", (3, -155), (38, -162), (46, -146), (62, -142), (90, -152), (97, -128), (88, -118), (60, -127), (30, -139), (8, -142)); area("lawn", (52, -141), (64, -141), (84, -150), (90, -132), (66, -129)); area("bed", (64, -196), (100, -214), (112, -204), (84, -178), (66, -176))
area("paving", (118, -22), (134, -22), (140, 2), (150, 32), (128, 42), (112, 38), (116, 14)); area("lawn", (118, -10), (127, -9), (129, 10), (131, 24), (124, 38), (112, 37), (117, 10)); area("bed", (138, -16), (162, -14), (166, 8), (160, 20), (146, 16))
area("dry", (180, 18), (205, -12), (212, -10), (222, 12), (198, 24)); area("bed", (166, 18), (180, 18), (186, 26), (174, 32)); area("lawn", (160, 70), (171, 64), (178, 98), (166, 100)); area("paving", (176, 78), (238, 50), (247, 78), (182, 106)); area("court", (177, 79), (200, 69), (205, 87), (182, 99)); area("lawn", (201, 65), (227, 53.5), (235, 75), (206, 86)); area("dirt", (199, 89), (221, 79), (226, 91), (204, 99)); area("brick", (228, 50), (240, 44), (254, 76), (241, 80))
area("brick", (66, 103), (88, 99), (95, 118), (82, 126)); area("bed", (72, 105), (86, 103), (90, 132), (76, 130)); area("bed", (146, 108), (160, 112), (162, 132), (176, 150), (158, 162), (144, 150)); area("paving", (102, 76), (140, 62), (152, 74), (140, 88))
area("brick", (-262, 176), (-225, 160), (-205, 184), (-172, 170), (-160, 174), (-262, 214)); area("lawn", (-262, 262), (-262, 238), (-235, 222), (-190, 215), (-158, 205), (-145, 195), (-131, 192), (-129, 205), (-121, 225), (-108, 262)); area("dry", (-160, 208), (-133, 198), (-124, 226), (-118, 246), (-150, 250)); path("brick", [(-262, 238), (-240, 243), (-216, 258)], 5); path("brick", [(-175, 262), (-172, 240), (-150, 206), (-143, 196)], 4)
area("concrete", (-114, 184), (-100, 178), (-84, 226), (-68, 262), (-84, 262), (-100, 222)); area("clay", (-97, 178), (-80, 170), (-78, 183), (-88, 195)); area("paving", (-112, 182), (-98, 166), (-82, 160), (-76, 168), (-98, 178), (-94, 188))
# streets and their kerbs; the paved edges with the street trees run beside them
S1 = [(-138, 178), (-100, 161.5), (-60, 143), (0, 117.5), (50, 92.5), (100, 68), (150, 45.5), (200, 27), (236, 14)]
path("paving", off(S1, 14), 8); path("paving", off(S1, -13), 6); AV = [(124, -262), (129, -235), (139, -212), (161, -172), (182, -131), (202, -88), (224, -42), (242, 4), (262, 48)]
street(AV, 10.5); street([(-262, 230), (-200, 204), (-138, 178)], 8.5); street([(-150, 118), (-151, 140), (-139, 176)] if False else [(-163, 134), (-150, 172), (-139, 178)], 5, dashes=False); street([(-132, 180), (-118, 214), (-99, 262)], 9.5); street(S1, 10); area("road", (-150, 172), (-138, 166), (-124, 170), (-122, 186), (-138, 190), (-148, 184))
for sd, hh in ((1, 10), (-1, 10)):
    q = off(S1, sd * (hh - 2.6)); [bays(q[i], q[i + 1], sd * 2.4, 5.6) for i in range(len(q) - 1)]
# the car park to the west: two long rows on its south side, double rows across it
PK = [(-222, -43), (-207, -62), (-160, -83), (-150, -74), (-146, -52), (-150, -38), (-180, -34), (-218, -41)]
bays((-229, -36.5), (-178, -26.5), 5.0); d = np.array([.905, -.425]); r = np.array([.425, .905])
for j in range(5):
    p = np.array([-226., -58.]) + r * (j * 8.6 - 6); path("bay", [p + d * u for u in (0, 90)], .16) if False else None; [bays(p, p + d * 92, s * 4.6, 2.6, PK) for s in (-1, 1)]
path("concrete", [(-222, -43.5), (-180, -35), (-150, -39)], .5)
# ---- write it
c = np.array([TONE[t] for t in NAMES], "f4")[C]; c = cv2.resize(c, (n, n), interpolation=cv2.INTER_AREA); rng = np.random.RandomState(5); g = cv2.GaussianBlur(rng.rand(n, n).astype("f4"), (0, 0), 5 * k); g = (g - g.mean()) / g.std(); c *= (1 + .012 * g + .012 * (rng.rand(n, n).astype("f4") - .5))[..., None]
o = im[..., :3].astype("f4"); lum = o.mean(-1); warm = o[..., 0] - o[..., 2]; green = o[..., 1] - o[..., [0, 2]].max(-1)
far = np.where((green > 2)[..., None], TONE["bed"], np.where((warm > 14)[..., None], TONE["dry"], np.where((lum > 125)[..., None], TONE["concrete"], TONE["asphalt"]))).astype("f4"); far = cv2.GaussianBlur(far, (0, 0), .8)
yy, xx = np.mgrid[:n, :n]; m = np.maximum(np.abs(xx + .5 - n / 2), np.abs(yy + .5 - n / 2)) / k; o = np.where((m < 261)[..., None], c, far)
Image.fromarray(np.dstack([np.clip(o, 0, 255).astype("u1"), im[..., 3]])).save(sys.argv[2], quality=92, method=6); print("near edges", {t: round(100 * float((C == i).mean()), 1) for i, t in enumerate(NAMES)})
