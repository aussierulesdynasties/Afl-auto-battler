"""Optus Stadium: the one tree by the bridge that stood 10.7 m tall among 4 to 7 m neighbours, down to the tallest of them (6.8 m). Its shadow on the aerial runs
into the bridge's, so its measured height was wrong; photo 4a shows only young trees there. Run after near_land.py: python tools/grounds/optus/plaza_tree.py"""
import numpy as np
P = "assets/grounds/optus/backdrop_trees.bin"; b = np.fromfile(P, "<f4").reshape(-1, 6); i = np.argmin(np.hypot(b[:, 0] - 234.1, b[:, 2] + 14.0))
assert np.hypot(b[i, 0] - 234.1, b[i, 2] + 14.0) < 1.5, "no tree there: near_land.py's list has changed"
print("tree", i, "height", b[i, 3], "->", min(b[i, 3], 6.8)); b[i, 3] = min(b[i, 3], 6.8); b.tofile(P)
# the row between the bridge and the arched walk: young gums of about 4 m in photo 4a, under the arches' tops; the later aerial's wider crowns hid the whole walk
for x, z, h, r in ((236.6, -18.4, 4.4, 1.9), (234.1, -14.0, 4.2, 1.8), (233.4, -18.4, 3.6, 1.5), (236.6, -11.1, 3.6, 1.7), (235.0, -7.2, 3.6, 1.8), (207.8, 1.9, 4.6, 2.4)):
    i = np.argmin(np.hypot(b[:, 0] - x, b[:, 2] - z)); assert np.hypot(b[i, 0] - x, b[i, 2] - z) < 1.0, (x, z); b[i, 3], b[i, 4] = min(b[i, 3], h), min(b[i, 4], r)
b.tofile(P)
