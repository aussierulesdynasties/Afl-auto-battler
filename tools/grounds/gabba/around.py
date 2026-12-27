"""The streets round the Gabba put right from the 2025 straight-down photo and the photos from the air (26 Dec 2026).

    python tools/grounds/gabba/around.py IN_DIR OUT_DIR AERIAL.jpg AERIAL.json FOOT.npy LEVEL.npy

Reads IN_DIR's buildings.bin, buildings_col.bin, trees.bin and trees_col.bin (surrounds.py's, from OpenStreetMap) and
writes the four into OUT_DIR:
- towers whose height or outline was wrong are set from the photos, and the ones OpenStreetMap's file left out are added
  (the tower south of Stanley Street, East Brisbane State School, the shop on the corner of Wellington Road);
- each roof inside the photo gets its own mean colour, measured (numbers only: no photo is on the model);
- inside the photo every tree stands where a crown is, as wide as that crown; outside it the list stays as it was.
AERIAL.json is {"mpp", "x0", "z0"}: metres a pixel and the model x, z of the photo's top left. FOOT.npy is the stadium's
own footprint (half-metre cells from -300, -300), so no tree stands in a wall; LEVEL.npy (land.py's) is how high the paving stands in
the same cells: the trees on it are that much taller, the buildings' feet reach down through it. A thing h metres high shows 0.12 h north
of its foot in this photo.
"""
import sys, os, json, numpy as np, cv2, scipy.ndimage as nd
from PIL import Image
from near_trees import NEAR
IN, OUT, JPG, JS, FOOT, LEVEL = sys.argv[1:7]; J = json.load(open(JS)); m = J['mpp']
a = np.asarray(Image.open(JPG).convert('RGB')).astype(np.float32); H_, W_ = a.shape[:2]
foot = np.load(FOOT); LEAN = .12


def rd(f):
    B = np.fromfile(f, '<f4'); i = 0; o = []
    while i < len(B): n = int(B[i]); o.append([float(B[i + 1]), B[i + 2:i + 2 + 2 * n].reshape(-1, 2).copy()]); i += 2 + 2 * n
    return o


B = rd(os.path.join(IN, 'buildings.bin')); C = [tuple(c) for c in np.fromfile(os.path.join(IN, 'buildings_col.bin'), 'u1').reshape(-1, 6)]
N0 = len(B)


def near(x, z, d=12):   # the record whose middle is there: found by place, so a new map file cannot shift it
    k = [np.hypot(*(b[1].mean(0) - (x, z))) for b in B[:N0]]; i = int(np.argmin(k)); assert k[i] < d, (x, z, k[i]); return i


def add(h, wall, *p, roof=(214, 214, 212)): B.append([float(h), np.array(p, np.float32)]); C.append((*wall, *roof))


# --- heights and outlines (metres; from the two light towers' and the roof ring's known heights in the same photos)
i = near(-166, -197); B[i][0] = 112.; C[i] = (178, 180, 180, 178, 178, 176)          # the grey tower on Main Street
i = near(-52, -164); B[i][0] = 57.; C[i] = (92, 96, 104, 152, 154, 154)              # dark tower with white panels, Vulture Street
i = near(142, -135); B[i][0] = 14.; C[i] = (96, 100, 106, 205, 207, 208)             # the dark foot of the balconied flats (polish.py builds them on it)
for x, z in ((-274, 132), (-264, 191), (-253, 105)): C[near(x, z)] = (214, 212, 206, 178, 178, 176)
# the tower south of Stanley Street: concrete car-park levels, then the flats
S = [(42, 138.5), (67, 142), (60, 193), (34, 189.5)]; add(18, (188, 184, 176), *S)
add(72, (206, 208, 208), (43.5, 141), (65.4, 144.3), (59, 190), (36, 186.6))
i = near(91, 168, 14); B[i][0] = 12.; C[i] = (188, 184, 176, 200, 200, 198)          # its neighbour: a podium with gardens,
add(38, (208, 208, 204), (77, 142), (102, 145.5), (100.5, 154), (106, 155), (105, 162), (90, 160), (86, 182), (73, 180))   # flats in an L on it
G, BR, W = (150, 152, 158), (172, 128, 102), (206, 200, 188)
# East Brisbane State School, Wellington Road side
add(8, W, (135, -28), (146, -28), (141, 9.5), (126, 7.5), (131, -22)); add(5, W, (148, -28), (155, -27), (152, -14), (146, -15))
add(5, W, (158, -18), (189, -14), (188, -8), (157, -13)); add(4, W, (187.2, -7.8), (190, -7.8), (187.5, 7), (183.5, 6.5))
add(5, W, (145, -11), (150, -10), (148, 1), (142, 0)); add(6, W, (151, -12), (156.4, -11), (154.5, 1), (149.5, 0))
add(5, W, (157, -8.5), (170, -7), (169, 4), (156, 2), roof=(190, 205, 212))
add(6, W, (143, 3), (177, 7), (174, 19), (170, 41), (157, 40), (161, 20), (141, 16)); add(7, W, (143, 22), (156, 23), (155, 36), (140, 34))
add(8, BR, (142, 40), (171, 43), (169, 56), (153, 54), (141, 51), roof=G); add(8.5, BR, (131, 46), (145, 47), (139, 85), (126, 82), roof=G)
add(8, BR, (139.4, 85.2), (160, 85), (160, 98), (133, 94), roof=G)
add(5, W, (109, 87), (121, 89), (120, 95), (108, 94)); add(5, W, (104.5, 95), (131, 99), (129, 106), (103, 104))
add(6, W, (93.5, 85), (103.5, 86), (102, 103.5), (91.5, 102))
add(6.5, W, (169, -122), (203, -118.5), (196, -95), (166, -98.5))                     # the shop on Vulture Street's corner
add(6, (168, 150, 134), (-7, 161.5), (15, 163.5), (12.5, 187.5), (-9, 184.5)); add(4.5, W, (-16, 118.5), (-9, 119.5), (-10, 130.5), (-17, 129.5))
add(7, W, (-165, 206), (-153, 215), (-171, 241), (-185.5, 225)); add(7, W, (-149, 216), (-119, 222), (-120, 237), (-150, 233))


def cell(x, z): return (np.asarray(x) - J['x0']) / m, (np.asarray(z) - J['z0']) / m


solid = np.zeros((H_, W_), 'u1')
for k, (h, P) in enumerate(B):   # every roof inside the photo: its own mean colour, lifted no brighter than a sunlit white sheet
    x, y = cell(P[:, 0], P[:, 1]); y0 = y; y = y - LEAN * h / m
    if x.max() < 0 or x.min() > W_ or y.max() < 0 or y.min() > H_: continue
    cv2.fillPoly(solid, [np.stack([x, y0], -1).round().astype('i4')], 1); M = np.zeros((H_, W_), 'u1'); cv2.fillPoly(M, [np.stack([x, y], -1).round().astype('i4')], 1)
    M = cv2.erode(M, np.ones((3, 3), 'u1'))
    if M.sum() < 12: continue
    q = a[M > 0]; v = q.mean(1); q = q[v >= np.percentile(v, 40)]; c = np.clip(q.mean(0) * .93, 40, 216); C[k] = (*C[k][:3], *[int(u) for u in c])

# --- the trees: green, dark and rough is a crown; green and smooth is grass
V = a.mean(-1); g = lambda s, i_: cv2.GaussianBlur(i_, (0, 0), s); ex = g(1.6, 2 * a[..., 1] - a[..., 0] - a[..., 2]); vs = g(1.6, V)
sd = np.sqrt(np.maximum(g(3, (V - g(2.5, V)) ** 2), 0)); veg = ((ex > 11) & (vs < 112) & (sd > 7.5) | (ex > 20) & (vs < 62)).astype('u1')
veg = cv2.morphologyEx(cv2.morphologyEx(veg, cv2.MORPH_OPEN, np.ones((3, 3), 'u1')), cv2.MORPH_CLOSE, np.ones((3, 3), 'u1'))
yy, xx = np.mgrid[:H_, :W_]; X = J['x0'] + (xx + .5) * m; Z = J['z0'] + (yy + .5) * m
ell = np.hypot(X - 2.5, Z - 3.5) < 112; turf = (abs(X + 148) < 22) & (abs(Z + 50) < 28); veg[ell | turf] = 0
D = cv2.distanceTransform(veg, cv2.DIST_L2, 5) * m; D2 = g(1.2, D); cand = np.argwhere((nd.maximum_filter(D2, 5) == D2) & (D2 > 1.1))
wall = nd.binary_dilation(foot > 0, iterations=3); Ds = cv2.distanceTransform(1 - solid, cv2.DIST_L2, 5) * m
used = np.zeros((H_, W_), bool); T = []
for y, x in cand[np.argsort(-D2[tuple(cand.T)])]:
    if used[y, x]: continue
    R = min(D[y, x] * 1.18 + .5, 11.); q = int(R / m) + 1; s = np.s_[max(y - q, 0):y + q + 1, max(x - q, 0):x + q + 1]; r = np.hypot(xx[s] - x, yy[s] - y) * m
    used[s] |= r < R * .8; h = min(3.2 + 1.35 * R, 15.5); px, pz = X[y, x], Z[y, x] + LEAN * h * .5; far = np.hypot(px, pz)
    if R < (2.3 if far < 260 else 2.7 if far < 380 else 3.0): continue
    i, j = int((pz + 300) * 2), int((px + 300) * 2)
    if 0 <= i < 1200 and 0 <= j < 1200:
        t = wall[max(i - 40, 0):i + 41, max(j - 40, 0):j + 41]
        if t.any():
            k = np.argwhere(t) - (min(i, 40), min(j, 40)); near_ = np.hypot(*k.T).min() / 2
            if near_ < 1.6: continue
            R = min(R, near_ + 1.2)
    yy_, xx_ = min(int((pz - J['z0']) / m), H_ - 1), x
    if solid[yy_, xx_] or Ds[yy_, xx_] < .8: continue
    R = min(R, Ds[yy_, xx_] + 1.5)
    if R < 1.8: continue
    c = np.median(a[s][(r < R * .8) & (veg[s] > 0)], 0) / 255.; T.append((px, pz, min(3.2 + 1.35 * R, 15.5), R, *np.where(c < .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)))
T = np.array(T, np.float32); old = np.fromfile(os.path.join(IN, 'trees.bin'), '<f4').reshape(-1, 5); oc = np.fromfile(os.path.join(IN, 'trees_col.bin'), '<f4').reshape(-1, 3)
x, y = cell(old[:, 0], old[:, 1]); keep = ~((x > 0) & (x < W_) & (y > 0) & (y < H_)); mean = np.median(T[:, 4:], 0); col = np.clip(T[:, 4:] * .7 + mean * .3, mean * .5, mean * 1.9)
rng = np.random.default_rng(7); new = np.concatenate([T[:, :4], rng.random((len(T), 1), np.float32)], 1)
# the figs and street trees that stand near are modelled leaf by leaf (near_trees.py, in gabba_land.glb), so they leave this list
for x, z, h, r, _ in NEAR: k = np.hypot(new[:, 0] - x, new[:, 1] - z) > max(2.6, r * .95); new, col = new[k], col[k]
lv = np.load(LEVEL); i, j = ((new[:, 1] + 300) * 2).astype(int), ((new[:, 0] + 300) * 2).astype(int); k = (i >= 0) & (i < 1200) & (j >= 0) & (j < 1200); new[k, 2] += lv[i[k], j[k]]
os.makedirs(OUT, exist_ok=True); np.concatenate([new, old[keep]]).astype('<f4').tofile(os.path.join(OUT, 'trees.bin')); np.concatenate([col, oc[keep]]).astype('<f4').tofile(os.path.join(OUT, 'trees_col.bin'))
np.concatenate([np.concatenate([[len(P), h], P.ravel()]) for h, P in B]).astype('<f4').tofile(os.path.join(OUT, 'buildings.bin')); 
# --- the paint as the game reads it. It takes these bytes as linear light, not sRGB (GroundModels._add_geo), so an sRGB 180 roof drew as 220 before the
# sun was on it and the town burnt out to white. And a sunlit flat face films at 2.1 times its paint (measured on the 26 Dec film: the map's 99, 125 and
# 170 came out 146, 178 and 229). TINT is SURROUNDS' building_tint for this ground: with it a roof films at the colour the straight-down photo has.
LIN = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4); TINT, FILM = LIN(.627), 2.1; C = LIN(np.array(C, float) / 255); w, r = C[:, :3], C[:, 3:]; Y = lambda c: c @ (.2126, .7152, .0722)
w = w * np.minimum(1, .72 * Y(r) / np.maximum(Y(w), 1e-4)).clip(.35)[:, None]      # walls a step under their roof
np.clip(np.concatenate([w, r], 1) / (TINT * FILM) * 255, 3, 255).round().astype('u1').tofile(os.path.join(OUT, 'buildings_col.bin'))
# --- the pale land (paths, yards, concrete aprons) in the two maps brought down to what the photo has once the sun is on it; roads and grass stay
for n in ('surrounds.webp', 'surrounds_near.webp'):
    im = np.asarray(Image.open(os.path.join(IN, n)).convert('RGB')).astype(np.float32); v = im.mean(-1, keepdims=True); Image.fromarray(np.clip(im * np.where(v > 105, 105 + (v - 105) * .45, v) / np.maximum(v, 1), 0, 255).round().astype('u1')).save(os.path.join(OUT, n), quality=94, method=6)
print('buildings', N0, '->', len(B), 'trees', len(old), '->', len(new) + keep.sum(), 'in the photo', len(new), 'within 260 m', (np.hypot(*new[:, :2].T) < 260).sum(), 'on the raised paving', int((lv[i[k], j[k]] > .2).sum()))
