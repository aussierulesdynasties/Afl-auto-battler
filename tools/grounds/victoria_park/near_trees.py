"""The trees that stand in and round Victoria Park, each traced by hand off the satellite picture (town.py's own search only finds the greener half of
them), their heights measured in three photos of 2026 (65, 70 and 80, cameras solved on the light towers and goal posts). They take the place of
town.py's trees inside the block.    python near_trees.py ASSETS_DIR   (trees.bin, gums.bin and their colours; the originals are kept in the work folder once)"""
import os, sys
import numpy as np
from shapely.geometry import Point, Polygon
from outside import D as TOP, E, PATH, tk
# x, z, crown radius, height, kind: g gum, G grey gum, y yellow-green, o olive, D dark (the great figs and pines of the east bank), d plane or elm, r red, s shrub
T = """-64.5 65.5 3 10 g;-63.5 71.5 1 3 s;-58 73.5 2.4 8 g;-92 75 2.5 8.5 d;-50 76 3.2 13 g;-48 81 4.4 16 g;-53 81 3 13 g;-46.5 87.5 2.3 8 y;-37.5 88 2.2 8 g;-30.5 91.5 4.9 15.5 g;-54.5 89 2.6 9 g
-59.5 94.5 3.2 11 g;-62 90.5 2 9 g;-67 96.5 4 13 g;-69 103 3 11 g;-76 98.5 3.2 11 g;-76 104 2.5 9 g;-85.5 98 4.2 13 y;-91.5 98.5 3.6 12 y;-94 104 2.8 10 g;-87 104 3.2 11 g;-54.5 97 2.3 8 g;-49 104 4.2 13.5 g
-44 96 4.4 14 g;-42 104.5 4.2 13 g;-33 98.5 3 11 g;-34 104.5 3 10 g;-60 103.5 1.7 6 g;-16 95.5 2.7 10 g;-24 98.7 1.4 4 g;-9 96 3.2 12.2 g;-20 104 2.9 10 g;-16 110 2.6 9 g;-10 108 2.2 8 g;-5 111 2.6 9 g
-3 104 2.3 8 g;5.5 95.5 4.2 13 y;4 102 3.6 12 g;7.5 102.5 3 11 g;13 100.5 1.4 4 g;28.5 98 2.6 9 g;34.5 98.5 2.9 11.5 g;42.5 100 3 11 g;41.5 105 2.6 9 g;48 95.5 3 11 g;49 107 2.9 10 g;25.5 110.5 2.4 8.5 g
14.5 110 1 3.5 s;37.5 109.5 2.4 8 g;44 113 2.8 8 g;50 112.5 1.8 5 g;55 94 1.6 5 g;64 96.5 2.1 7 g;58 102.5 3 9 g;62.5 103 3 9.5 g;71 98.5 2.2 7.5 g;77 96 4.6 10 r;74 85 3.2 13 g;79.5 76.5 3.6 13.5 g
84 83.5 3.9 15 g;79 84 2.6 12 g;75 88.5 2.4 11 g;86 88.5 2.4 10 g;5 113.2 1.4 1.8 s;8.5 113.6 1.4 1.8 s;12 114.4 1.4 1.8 s;16 114.8 1.5 1.8 s;20 115.4 1.4 1.7 s;-33 109 1.4 1.8 s;-30 109.2 1.4 1.8 s;-27 109.4 1.4 1.8 s
-104.5 106.5 3.6 9 d;-106 114 3.2 8 d;-63.5 111 3.2 8.5 d;-21 115 3.2 8.5 d;23.5 122 3 8 d;70.5 127.5 2.8 7 d
113.5 40 4.2 10.5 G;118 38 2.5 9 G;109.5 49.5 1.8 6.5 G;114.5 51 3.5 10.5 G;116.5 47 2.5 9 G;106.5 57 2.9 11 g;105 60.5 2.2 10 g;104.5 66.5 4.8 18.5 D;109.5 66 4.8 19.5 D;105.5 71.5 4.4 18 D;110 70.5 4.5 18 D;113 67 2.5 15 D
95 75.3 1.9 6 g;92 78 .9 3 s;100 81 3.9 10 G;110 83 1.5 5 g;108.5 91 5.8 15 d;103.5 94.5 2.5 10 d;98 98.5 2.3 7 g;105 104 1.4 5 g;92 107 1.7 5 g;93 113.5 1.8 4.5 g;99 117 3.2 6 G;101.5 111.5 2.4 5.5 g;105.5 116 1.8 5 g
97 121.5 2.4 5 g;103 121 2.4 5.5 g;100.5 114.5 2.6 7 g;107 -36.5 1.3 1.9 s;109 -33 1.4 1.9 s;112 -27 1.3 1.9 s;118.5 -19 4 13 o;124 -17 4 12 o;120.5 -12.5 3.5 12 o;116 -10 2.6 10 d;116.5 -14.5 2 8 d;122 -3.5 4 14 o
127 -1.5 3 12 o;118.5 -1 3.5 13 o;119 6.5 4.5 16 D;125 6.5 4.6 16 D;116.5 8 3 14 D;132.5 5.5 2.8 9 d;119.5 14 5 17.5 D;125.5 13.5 4.5 17 D;129 19 3 14 D;118 20.5 3.2 15 D;123 22 4.2 16 D;126 27 2.5 12 D;136 18.5 5.6 13 d
126.8 34.2 8 15.5 d;-102 47 2.6 10 g;-103.5 52 2.6 10 g;-102.5 57 2.6 10 g;-103.5 63 2.8 10 g;-103.5 68.5 2.2 9 g;-106 73.5 1.6 6 y;-105.5 76.5 1.3 4 s"""
TINT = dict(g=(1.05, 1, 1.15), G=(1.35, 1.22, 1.8), y=(1.7, 1.45, 1.05), o=(1.35, 1.1, .95), D=(.78, .74, .72), d=(.85, 1, .72), r=(2., 1.12, 1.25), s=(.95, 1.05, 1.))
# town.py's trees come out here: the block south of the stands, and the east bank with its wood
OUT = [Polygon([(-109.3, 36), (-70, 36), (-60, 60), (-20, 80), (40, 86), (80, 66), (100, 36), (112, 36), (120, 36), (120, 129), (-109.3, 119)]), Polygon([(106, -40), (112, -30), (116, -22), (126, -21), (131, -6), (142, 12), (142, 26), (134, 27), (134, 41), (106, 41)])]
def stand(x, z, h):
    """Where the trunk stands: the picture leans (each light tower's head, 30.6 m up, is 5.1 m north and 0.4 m east of its foot), so a crown sits north of its trunk; and never on the terrace or the path behind it."""
    x, z = x - .013 * .62 * h, z + .167 * .62 * h; t, k = tk(x, z)
    if 43.5 <= t <= 169.5 and k < TOP(t) + PATH + .7: x, z = E(t, TOP(t) + PATH + .7)
    return float(x), float(z)


if __name__ == "__main__":
    A = sys.argv[1] + "/"; rng = np.random.default_rng(11); D = {}
    for n in ("trees", "gums"):
        for s in ("", "_col"):
            f = A + n + s + ".bin"; k = "D:/Temp/claude/vicpark/town_" + n + s + ".bin"
            if not os.path.exists(k): open(k, "wb").write(open(f, "rb").read())
        D[n] = [np.fromfile("D:/Temp/claude/vicpark/town_" + n + ".bin", "<f4").reshape(-1, 5), np.fromfile("D:/Temp/claude/vicpark/town_" + n + "_col.bin", "<f4").reshape(-1, 3)]
    base = np.median(D["gums"][1], 0); new = {"trees": [[], []], "gums": [[], []]}
    for q in T.replace("\n", ";").split(";"):
        x, z, r, h, c = q.split(); x, z, r, h = map(float, (x, z, r, h)); x, z = stand(x, z, h); n = "trees" if c == "d" else "gums"; s = float(rng.uniform(0, 1)); col = base * TINT[c] * rng.uniform(.88, 1.14) * (1 + .04 * rng.normal(size=3)); low = 1.2 if c in "Dd" else 1.7; y, i, end = h, 0, False
        while not end:      # a tall crown is two or three lumps, one over the other: the game's crown alone is as broad as it is high. Straight over each other, so their trunks are one
            f = (.8, 1., .92, .8)[min(i, 3)] if h > 2.6 * r else 1.
            under = lambda t: t - 1.67 * max(.7 * r * f, .5 * (t - min(max(.25 * t, 2), 4)))      # where the game's crown for a tree t high ends below (GroundModels._add_trees)
            end = under(y) <= low + .5 or i > 5
            if end and i:      # the last one hangs to where the photos have the leaves end
                y = min(np.linspace(1.2 * low, y + r, 90), key=lambda t: abs(under(t) - low)); f *= .85
            new[n][0].append([x, z, y, r * f, (s + .37 * i) % 1]); new[n][1].append(col * (1. - .05 * i)); y -= 1.08 * r; i += 1
    for n, (a, c) in D.items():
        keep = np.array([not any(p.contains(Point(q[0], q[1])) for p in OUT) for q in a]); b, d = np.array(new[n][0], "<f4"), np.array(new[n][1], "<f4"); print(n, len(a), "out", int((~keep).sum()), "in", len(b))
        np.concatenate([a[keep], b]).astype("<f4").tofile(A + n + ".bin"); np.concatenate([c[keep], d]).astype("<f4").tofile(A + n + "_col.bin")
