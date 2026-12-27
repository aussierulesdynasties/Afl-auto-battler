"""Macquarie Point: no tree on the stadium's paved apron (numpy). Run after leafy_trees.py lift and near_land.py --trees.

    python tools/grounds/macpoint/near_trees.py        (from the repo's root)"""
import sys
import numpy as np
sys.path.insert(0, "tools/grounds")
from glbkit import Kit
D = "assets/grounds/macpoint/"; t = np.fromfile(D + "backdrop_trees.bin", "<f4").reshape(-1, 6); c = np.fromfile(D + "backdrop_trees_col.bin", "<f4").reshape(-1, 3)
W = np.concatenate([p.V for p in Kit(D + "macpoint.glb").prims if p.mat == "clad_mp"]).reshape(-1, 3); a = np.arctan2(W[:, 2], W[:, 0]); i = np.argsort(a)
wall = np.interp(np.arctan2(t[:, 2], t[:, 0]), a[i], np.hypot(W[:, 0], W[:, 2])[i], period=2 * np.pi); k = np.hypot(t[:, 0], t[:, 2]) - np.minimum(t[:, 4], 5) > wall + 8
t[k].tofile(D + "backdrop_trees.bin"); c[k].tofile(D + "backdrop_trees_col.bin"); print(len(t), "trees,", int((~k).sum()), "off the apron")
