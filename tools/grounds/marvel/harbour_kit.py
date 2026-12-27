"""What harbour.py and kiosk.py share: the harbour's shore lines, the land's height grid and two small helpers."""
import json, os, struct
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
WATER, TURF = -2.6, 5.4
# open water round the piles, model metres east and south, off the aerial: up to the foot of the rocks (near_land.py --wet takes the same)
WET = [[tuple(q) for q in p] for p in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "harbour_wet.json")))]


def pieces(V):
    _, ix = np.unique(np.round(V.reshape(-1, 3) * 100).astype(np.int64), axis=0, return_inverse=True); ix = ix.ravel().reshape(-1, 3); n = ix.max() + 1
    return connected_components(coo_matrix((np.ones(len(ix) * 2), (np.r_[ix[:, 0], ix[:, 1]], np.r_[ix[:, 1], ix[:, 2]])), shape=(n, n)), directed=False)[1][ix[:, 0]]


def inside(p, poly):
    p = np.atleast_2d(p); r = np.zeros(len(p), bool)
    for (x0, z0), (x1, z1) in zip(poly, poly[1:] + poly[:1]): h = (z0 > p[:, 1]) != (z1 > p[:, 1]); r ^= h & (p[:, 0] < (x1 - x0) * (p[:, 1] - z0) / (z1 - z0 + 1e-12) + x0)
    return r


def away(p, poly):
    p = np.atleast_2d(p); d = np.full(len(p), 1e9)
    for a, b in zip(np.array(poly), np.roll(np.array(poly), -1, 0)): t = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)[:, None]; d = np.minimum(d, np.linalg.norm(p - a - t * (b - a), axis=1))
    return np.where(inside(p, poly), 0, d)


# the foot of the basalt banks between the water and the quay (the photo's right hand side; the aerial shows them at all four)
SHORE = [[(-289, -226), (-280, -197), (-270, -163)], [(-254.5, -129.5), (-247.5, -98), (-243, -80)], [(-217.5, -16), (-210, 0), (-203.5, 20), (-199.5, 32)], [(-177.5, 95), (-171.5, 118), (-166.5, 140), (-164, 154), (-170, 160), (-181, 165)]]


def land(D):
    """The land's height (model metres) at plan points, off terrain.bin."""
    b = open(os.path.join(D, "terrain.bin"), "rb").read(); fh, fs, n = struct.unpack("<3f", b[:12]); n = int(n); h = np.frombuffer(b[32:32 + 2 * n * n], "<i2").reshape(n, n) / 100 + TURF
    def at(q):
        q = np.atleast_2d(q); i, j = np.clip((q[:, 0] + fh) / fs, 0, n - 1.001), np.clip((fh - q[:, 1]) / fs, 0, n - 1.001); a, c = i.astype(int), j.astype(int); u, v = i - a, j - c
        return h[c, a] * (1 - u) * (1 - v) + h[c, a + 1] * u * (1 - v) + h[c + 1, a] * (1 - u) * v + h[c + 1, a + 1] * u * v
    return at
