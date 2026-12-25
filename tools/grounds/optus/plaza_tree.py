"""Optus Stadium: the one tree by the bridge that stood 10.7 m tall among 4 to 7 m neighbours, down to the tallest of them (6.8 m). Its shadow on the aerial runs
into the bridge's, so its measured height was wrong; photo 4a shows only young trees there. Run after near_land.py: python tools/grounds/optus/plaza_tree.py"""
import numpy as np
P = "assets/grounds/optus/backdrop_trees.bin"; b = np.fromfile(P, "<f4").reshape(-1, 6); i = np.argmin(np.hypot(b[:, 0] - 234.1, b[:, 2] + 14.0))
assert np.hypot(b[i, 0] - 234.1, b[i, 2] + 14.0) < 1.5, "no tree there: near_land.py's list has changed"
print("tree", i, "height", b[i, 3], "->", min(b[i, 3], 6.8)); b[i, 3] = min(b[i, 3], 6.8); b.tofile(P)
