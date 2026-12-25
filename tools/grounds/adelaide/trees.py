"""trees.py BASE OUT: the trees within the satellite picture's reach, crown by crown (26 Dec 2026).

The map's own tree points (OpenStreetMap) leave the fig rows behind the Hill out altogether, put 9 m round trees on the East Gate's bare plaza and
lawn, and give every tree a made-up size. North and east of the ground each crown is set here from the satellite picture (place, width) and the tops of
the figs from the 2026 photo from the Wanganeen Stand; everything else in trees.bin stays as it was. Writes trees.bin (x, z, height, crown radius, shade)
and trees_col.bin (linear RGB). The trees that stand close to a gate or fill the sky behind the Hill go to near_trees.json instead: city.py plants them leaf
by leaf (the Gabba's near_trees.py). Run around.py first: the trees stand on the land it writes."""
import json, os, sys
import numpy as np

BASE, OUT = sys.argv[1:3]
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from leafy_trees import KINDS, lin, noise

# x, z, crown radius, kind: f fig (dark), g green, o olive, b brown and thin, s a young street tree
FIGS = [(-89, -107, 9), (-88, -92, 7), (-78, -98, 8), (-80, -113, 8), (-70, -107, 8), (-68, -120, 8), (-60, -114, 7.5), (-52, -121, 7.5), (-49, -111, 6.5), (-41, -117, 8), (-41, -129, 7.5),
        (-31, -121, 8), (-31, -133, 6.5), (-22, -126, 8), (-20, -115, 6), (-12, -132, 7.5), (-13.5, -124.5, 6)]          # the last one stands clear behind the big screen, as in every photo of it
EAST_FIGS = [(27, -140, 7.5), (33, -132, 6), (38, -143, 8), (45, -153, 9), (48, -138, 9), (59, -129, 8.5), (60, -145, 9), (73, -128, 8), (73, -143, 8.5), (72, -154, 8), (85, -150, 8.5), (82, -137, 7)]
PLAZA_FIG = [(178, -52, 10), (190, -54, 11), (200, -46, 9), (186, -40, 10), (174, -42, 8), (197, -36, 8)]        # the great Moreton Bay fig north of the East Gate's plaza
REST = [(-39, -142, 7, "g"), (-46, -137, 5.5, "g"), (54, -162, 7, "g"), (31, -165, 7, "o"), (27, -155, 5, "g"), (96, -145, 7, "o"), (86, -172, 8, "o"), (88, -186, 7, "o"), (84, -160, 6, "g"), (52, -188, 6.5, "g"),
        (58, -176, 7.5, "g"), (69, -186, 7, "g"), (68, -168, 6, "g"), (10, -236, 9, "f"), (6, -222, 8.5, "f"), (20, -229, 9, "f"), (12, -210, 9, "f"), (24, -214, 9, "f"), (9, -197, 7.5, "f"), (20, -198, 9, "f"),
        (14, -185, 7.5, "f"), (27, -185, 7, "g"), (25, -174, 6, "g"), (34, -226, 9, "f"), (37, -212, 8.5, "f"), (37, -198, 8, "g"), (42, -234, 7, "g"), (31, -242, 8, "o"), (26, -254, 8, "b"), (17, -262, 7, "g"),
        (1, -251, 6.5, "g"), (7, -260, 6, "g"), (-3, -266, 6, "g"), (14, -248, 6, "b"), (22, -267, 7, "b"), (-31, -257, 10, "f"), (-22, -265, 8, "f"), (-38, -264, 8, "f"), (-54, -254, 9, "g"), (-61, -242, 7, "g"),
        (-57, -265, 8, "g"), (-68, -253, 5, "b"), (60, -229, 9.5, "f"), (72, -236, 9.5, "g"), (83, -240, 8, "g"), (73, -250, 8.5, "o"), (62, -216, 8, "f"), (74, -222, 8.5, "g"), (80, -214, 8.5, "o"), (90, -215, 8, "o"),
        (97, -207, 7.5, "g"), (62, -203, 8, "f"), (75, -203, 7, "g"), (61, -192, 6.5, "g"), (90, -196, 6, "g"), (97, -257, 8.5, "o"), (85, -257, 6.5, "o"), (108, -228, 7, "o"), (116, -236, 5.5, "g"),
        (112, -140, 7, "o"), (122, -130, 6, "g"), (101, -125, 4.5, "g"), (99, -110, 5, "g"), (110, -121, 4, "b"), (92, -128, 4, "g"), (138, -160, 8, "b"), (187, -180, 8, "b"), (200, -181, 6, "b"), (146, -130, 6, "b"),
        (147, -115, 4, "g"), (153, -91, 4.5, "g"), (118, -173, 3.5, "g"), (108, -166, 5, "g"), (111, -178, 5, "g"), (171, -193, 4, "g"), (177, -211, 4, "g"), (186, -208, 4, "g"), (124, -248, 6, "g"), (138, -246, 6, "g"),
        (151, -245, 6, "g"), (163, -242, 7, "g"), (171, -240, 5, "g"), (189, -232, 5, "o"), (206, -122, 9, "g"), (194, -113, 6.5, "f"), (197, -100, 7, "f"), (208, -98, 8, "f"), (191, -88, 8, "f"), (203, -86, 8, "f"),
        (187, -131, 6.5, "o"), (181, -117, 4, "g"), (165, -93, 6, "b"), (178, -74, 8, "o"), (202, -71, 8, "o"), (212, -76, 7, "o"), (166, -57, 8, "b"), (195, -17, 4.5, "b"), (207, -16, 5, "b"), (211, -6, 5, "b"),
        (207, 8, 4, "b"), (198, 21, 7.5, "g"), (190, 28, 5, "g"), (184, 36, 6, "g"), (172, 37, 7, "g"), (177, 45, 7, "g"), (164, 48, 6, "g"), (141, 30, 6, "b"), (139, 51, 9, "b"), (151, 50, 6.5, "b"), (213, 30, 6, "g"),
        (204, -218, 3.5, "s"), (205, -206, 3.5, "s"), (198, -193, 3.5, "s"), (199, -172, 3.5, "s"), (199, -158, 3.5, "s"), (199, -146, 3.5, "s"), (209, -150, 3.5, "s")]
SRGB = dict(f=(44, 54, 36), g=(56, 68, 40), o=(68, 69, 48), b=(74, 66, 50), s=(58, 66, 42))

raw = open(next(p for p in (os.path.join(OUT, "terrain.bin"), os.path.join(BASE, "terrain.bin")) if os.path.exists(p)), "rb").read(); hd = np.frombuffer(raw[:32], "<f4"); nf = int(hd[2]); fine = np.frombuffer(raw[32:32 + 2 * nf * nf], "<i2").reshape(nf, nf)
def land(x, z):         # the land's y at a place (the fine grid, rows south to north)
    a, b = (x + hd[0]) / hd[1], (-z + hd[0]) / hd[1]; i, j = int(a), int(b); u, v = a - i, b - j
    return .01 * float((fine[j, i] * (1 - u) + fine[j, i + 1] * u) * (1 - v) + (fine[j + 1, i] * (1 - u) + fine[j + 1, i + 1] * u) * v)

new = []
for x, z, r in FIGS:        # tops at 23 to 27 m on the photo, the highest behind the screen, falling away to the west; the one by the brick stand low, its edge as in back_west_2023
    top = np.interp(x, [-90, -60, -36, -20, -10], [22.5, 23.8, 25.6, 26.6, 23.5]) + ((x * 7.3 + z * 3.1) % 1 - .6) * 2.2; top = 14.5 if (x, z) == (-88, -92) else top; new.append((x, z, top - land(x, z), r, "f"))
for x, z, r in EAST_FIGS: new.append((x, z, 17.3 + ((x * 7.3 + z * 3.1) % 1 - .5) * 2. - land(x, z), r, "f"))
for x, z, r in PLAZA_FIG: new.append((x, z, 19. + ((x * 7.3 + z * 3.1) % 1 - .5) * 2., r, "f"))
for x, z, r, k in REST: new.append((x, z, {"f": 6. + 1.35 * r, "g": 4. + 1.5 * r, "o": 5. + 1.6 * r, "b": 3. + 1.4 * r, "s": 7.5}[k], r, k))

t = np.fromfile(os.path.join(BASE, "trees.bin"), "<f4").reshape(-1, 5); x, z = t[:, 0], t[:, 1]
rng = np.random.default_rng(5); kinds = KINDS["adelaide"]; f = noise(x, z, 45., 21) + rng.normal(0, .12, len(t)); rank = np.argsort(np.argsort(f)) / len(t)      # the kept trees' own colours, as leafy_trees.py drew them
k = np.searchsorted(np.cumsum([w for _, w in kinds])[:-1], rank); c = np.array([lin(v) for v, _ in kinds])[k] * rng.uniform(.84, 1.18, (len(t), 1)) * (1 + rng.normal(0, .03, (len(t), 3)))
lot = (x > -100) & (x < 25) & (z > -183) & (z < -148) | (x < -60) & (z < -183)      # the car park's own rows and the avenue beside it match the picture
gone = ((x > -100) & (x < 100) & (z > -270) & (z < -85) & ~lot) | ((x >= 90) & (x < 216) & (z > -262) & (z < 58))
# close to a gate, or in the row behind the Hill: leaf by leaf (how much of the full leaf: all of it by the gates, half in the row)
Y, H = np.array([-102, -84]), np.array([200, -8]); near = []
for q in list(new):
    p = np.array(q[:2]); dy, dh = np.linalg.norm(p - Y), np.linalg.norm(p - H); hill = q[4] == "f" and q[0] < 0 and q[1] > -135
    if hill or dy < 40 or dh < 62: near.append([*map(float, q[:3]), q[3] * .88, float(land(*q[:2])), {"f": .2, "b": .3}.get(q[4], .26), (1. if min(dy, dh) < 45 else .3) * (.3 if q[4] == "b" else 1.), "bare" if q[4] == "b" else "fig"]); new.remove(q)
json.dump(near, open(os.path.join(OUT, "near_trees.json"), "w")); print("leaf by leaf", len(near))
lift = np.array([1.75, 1.95, 1.45]); c = c * lift; SRGB = {a: v for a, v in SRGB.items()}          # the parkland filmed near black beside sweetlime_2024: gums and planes in the sun
rg = np.random.default_rng(11); n = np.array([(a, b, h, r, rg.random() * .99) for a, b, h, r, _ in new]); nc = np.array([lin(SRGB[q[4]]) * (1.3 if q[4] == 'f' else lift) for q in new]) * rg.uniform(.86, 1.16, (len(new), 1)) * (1 + rg.normal(0, .03, (len(new), 3)))
np.r_[t[~gone], n].astype("<f4").tofile(os.path.join(OUT, "trees.bin")); np.r_[c[~gone], nc].astype("<f4").tofile(os.path.join(OUT, "trees_col.bin")); print("trees", len(t), "taken out", gone.sum(), "set", len(new))
