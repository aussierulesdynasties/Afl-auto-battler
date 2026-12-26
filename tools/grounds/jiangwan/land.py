"""the painted land round Jiangwan Stadium, 640 m across: the aerial's own shapes (planting, streets, paving, water) in flat even tones with clean edges, in place of the blotches

    python tools/grounds/jiangwan/land.py AERIAL.jpg ORIGINAL_near_land.webp OUT.webp [TREES_DIR]      (the aerial: 350 m square, north up, on the ground's middle; not kept in the repo)
"""
import sys, cv2, numpy as np
from PIL import Image
A = cv2.imread(sys.argv[1])[..., ::-1]; O = np.asarray(Image.open(sys.argv[2]).convert("RGBA")).copy(); N = len(O); M = 640 / N
TONE = [tuple(int(round(v * 255 / m)) for v, m in zip(c, (31, 63, 31))) for c in ((8, 18, 6), (11, 23, 11), (15, 31, 15), (4, 11, 5), (9, 23, 7))]; BED, ROAD, PAVE, WATER, GRASS = range(5)      # on the steps the game's packed picture can hold, so no tone turns lilac or green
def sort(I, px):
    """each spot's kind, from the colour of the few metres round it"""
    B = cv2.medianBlur(I.astype("u1"), int(2.4 / px) // 2 * 2 + 1).astype(int); r, g, b = B[..., 0], B[..., 1], B[..., 2]; L = (r + g + b) / 3; return B, r, g, b, L
B, r, g, b, L = sort(A, 350 / len(A)); C = np.full(L.shape, ROAD)
C[L > 128] = PAVE; C[(g - b > 3) & (g - r > -4) & (L < 110)] = BED; C[(g - r > 8) & (L < 92)] = BED; C[(L < 40)] = BED
K = np.full((N, N), ROAD); _, r, g, b, L = sort(O[..., :3], M); K[L > 118] = PAVE; K[(r - b > 12) & (abs(r - g) < 16)] = BED; K[(g - r > 6) & (g - b > 2)] = GRASS
n = int(round(350 / M)); s = (N - n) // 2; K[s:s + n, s:s + n] = cv2.resize(C.astype("u1"), (n, n), interpolation=cv2.INTER_NEAREST)
K[K == PAVE] = ROAD      # the pale spots of the aerial are roofs: the buildings stand on them
yy, xx = np.mgrid[:N, :N]; X, Y = (xx + .5) * M - 320, 320 - (yy + .5) * M; P = np.stack([X, Y], -1) - (2.218, 2.502); u, v = P @ (-.46639, .88458), P @ (-.88458, -.46639); d = np.hypot(np.maximum(abs(u) - 78.3, 0), v) - 70.75
def poly(k, pts): m = np.zeros((N, N), "u1"); cv2.fillPoly(m, [np.round([((x + 320) / M, (320 - y) / M) for x, y in pts]).astype(int)], 1); K[m > 0] = k
T = lambda q: [(x / 3.2 - 175, 175 - y / 3.2) for x, y in q]      # read off the aerial at 3.2 pixels to the metre
for w, q in ((6.5, [(150, 120), (110, 200), (92, 300), (102, 410), (130, 500), (168, 575), (215, 640)]), (7, [(690, 120), (725, 190), (775, 250), (840, 290), (905, 322), (948, 370), (962, 430), (950, 500), (985, 550), (1022, 640), (1040, 740), (1034, 830), (1000, 905), (930, 965), (860, 1040)]), (6, [(860, 1040), (800, 1075), (700, 1085), (600, 1060)]), (14, [(-40, 10), (700, 10), (1200, 60)]), (9, [(1120, 850), (1010, 950), (900, 1040), (840, 1120)])):      # the streets round it
    cv2.polylines(K_ := K.astype("u1").copy(), [np.round([((x + 320) / M, (320 - y) / M) for x, y in T(q)]).astype(int)], False, ROAD, int(round(w / M))); K = K_.astype(int)
poly(PAVE, T([(778, 306), (832, 300), (895, 326), (935, 372), (948, 428), (932, 480), (885, 508), (856, 470)]))      # the gravel before the east stand
poly(WATER, T([(958, 1030), (1120, 888), (1200, 818), (1200, 868), (1120, 938), (985, 1080)])); poly(WATER, T([(825, 80), (850, 60), (905, 65), (930, 110), (985, 155), (1105, 150), (1112, 200), (1080, 235), (1000, 250), (975, 270), (940, 220), (860, 215), (820, 170)]))      # the canal and the park's pond
Q = K.astype('u1').copy(); cv2.polylines(Q, [np.array([(792, 688), (890, 669), (960, 652), (1040, 630)]) * 2], False, WATER, int(13 / M)); K = Q.astype(int)      # the canal goes on east
K[d < 19.5] = ROAD; K[(abs(u) < 34) & (v > 90) & (v < 168)] = ROAD
W = np.stack([cv2.GaussianBlur((K == k).astype("f4"), (0, 0), 1.3 / M) for k in range(5)], -1); K = W.argmax(-1)
for k in range(5):      # nothing under 120 square metres stands alone
    c, l, st, _ = cv2.connectedComponentsWithStats((K == k).astype("u1"), connectivity=4); small = np.isin(l, 1 + np.flatnonzero(st[1:, 4] * M * M < 120)); W[..., k][small] = -1; K = W.argmax(-1)
W = np.stack([cv2.GaussianBlur((K == k).astype("f4"), (0, 0), .8 / M) for k in range(5)], -1); K = W.argmax(-1)
R = np.array(TONE, "u1")[K]; O[..., :3] = R; Image.fromarray(O).save(sys.argv[3], lossless=True); print({k: round(float((K == k).mean()), 3) for k in range(5)}, TONE)
if len(sys.argv) > 4:      # no tree stands in the water
    from pathlib import Path
    D = Path(sys.argv[4]); t = np.fromfile(D / "backdrop_trees.bin", "<f4").reshape(-1, 6); c = np.fromfile(D / "backdrop_trees_col.bin", "<f4").reshape(len(t), -1); i, j = ((t[:, 0] + 320) / M).astype(int), ((t[:, 2] + 320) / M).astype(int); on = (i >= 0) & (i < N) & (j >= 0) & (j < N); wet = np.zeros(len(t), bool); wet[on] = K[j[on], i[on]] == WATER
    t[~wet].tofile(D / "backdrop_trees.bin"); c[~wet].tofile(D / "backdrop_trees_col.bin"); print("trees in the water taken out:", wet.sum())
