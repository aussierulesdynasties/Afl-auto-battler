"""near_buildings.py IN_buildings.bin AERIAL.jpg OUT_buildings.bin OUT_buildings_col.bin : the houses and sheds round GMHBA Stadium.

The map's outlines stay. Within 330 m every house is cut into its main block and its wings (the largest upright rectangles in its own outline) and each gets
a hipped roof (a negative height: GroundModels stands the walls up to the eaves, puts the roof and the windows on); the big sheds and shops stay flat. Each
roof has one of seven real roof tones (zinc, white and cream metal, mid and dark grey, dull green, blue-grey, dull terracotta), chosen by looking at that
roof in the top-down aerial; past the aerial the same mix goes round by rule. Walls are a step darker, brick, cream, white or grey. A building the map holds
twice is drawn once.
"""
import sys
import cv2, numpy as np
from PIL import Image

NEAR, SHED = 330., 420.
ROOF = np.array([(172, 176, 180), (206, 205, 198), (190, 180, 158), (126, 130, 134), (84, 86, 92), (118, 134, 118), (134, 152, 168), (150, 92, 70)], float)      # zinc, white, cream, mid grey, dark grey, green, blue-grey, terracotta
WALL = np.array([(126, 84, 66), (176, 166, 144), (178, 178, 172), (134, 134, 132), (104, 76, 62), (150, 142, 122), (150, 158, 156)], float)
LIN = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
b = np.fromfile(sys.argv[1], "<f4"); i = 0; B = []
while i + 1 < len(b):
    n = int(abs(b[i])); h = 4 if b[i] < 0 else 2; B.append((float(b[i + 1]), b[i + h:i + h + 2 * n].reshape(-1, 2).astype(float), b[i:i + h])); i += h + 2 * n
a = cv2.cvtColor(np.asarray(Image.open(sys.argv[2]).convert("RGB")), cv2.COLOR_RGB2LAB).astype("f4"); N = len(a); k = N / 640.; PAL = cv2.cvtColor((ROOF[None] / 255).astype("f4"), cv2.COLOR_RGB2LAB)[0] * [255 / 100, 1, 1] + [0, 128, 128]
area = lambda P: abs(np.dot(P[:, 0], np.roll(P[:, 1], 1)) - np.dot(P[:, 1], np.roll(P[:, 0], 1))) / 2
rng = np.random.default_rng(11)


def tone(P):
    """which roof tone this one is, read off the aerial"""
    if np.abs(P).max() > 316: return int(rng.choice(8, p=[.36, .14, .08, .16, .1, .03, .06, .07]))
    M = np.zeros((N, N), "u1"); cv2.fillPoly(M, [((P + 320) * k).round().astype("i4")], 1); x0, z0 = np.maximum(((P.min(0) + 320) * k).astype(int), 0); x1, z1 = ((P.max(0) + 320) * k).astype(int) + 2
    q = a[z0:z1, x0:x1][M[z0:z1, x0:x1] > 0]
    if len(q) < 8: return 0
    q = q[(q[:, 0] >= np.percentile(q[:, 0], 40))]; m = np.median(q, 0); return int(np.argmin(np.linalg.norm((m - PAL) * [.55, 1.6, 1.4], axis=1)))


def largest(M):
    """the largest rectangle of ones"""
    H = np.zeros(M.shape[1], int); best = (0,)
    for r, row in enumerate(M):
        H = np.where(row, H + 1, 0); st = []
        for c in range(len(H) + 1):
            v = H[c] if c < len(H) else 0; s = c
            while st and st[-1][1] > v:
                s, w = st.pop(); A = w * (c - s)
                if A > best[0]: best = (A, r - w + 1, r + 1, s, c)
            if not st or st[-1][1] < v: st.append((s, v))
    return best


def blocks(P):
    """a house's outline as one to three rectangles, the wings run on into the main block"""
    (cx, cz), _, _ = cv2.minAreaRect(P.astype("f4")); e = np.roll(P, -1, 0) - P; L = np.linalg.norm(e, axis=1); t = np.arctan2(e[:, 1], e[:, 0]); r = np.angle((L * np.exp(4j * t)).sum()) / 4; c, s = np.cos(r), np.sin(r)
    R = np.array([[c, s], [-s, c]]); q = (P - (cx, cz)) @ R.T; lo = q.min(0); st = .4; M = np.zeros((int((q[:, 1].max() - lo[1]) / st) + 2, int((q[:, 0].max() - lo[0]) / st) + 2), "u1"); cv2.fillPoly(M, [((q - lo) / st).round().astype("i4")], 1); out = []; tot = M.sum()
    while len(out) < 3:
        A = largest(M)
        if not A[0] or A[0] * st * st < 12 or min(A[2] - A[1], A[4] - A[3]) * st < 2.6: break
        out.append([A[3] * st, A[1] * st, A[4] * st, A[2] * st]); M[A[1]:A[2], A[3]:A[4]] = 0
        if M.sum() < .1 * tot: break
    if not out: return [P]
    m = out[0]; hw = min(m[2] - m[0], m[3] - m[1]) / 2
    for w in out[1:]:
        if w[0] >= m[2] - .5: w[0] = m[2] - hw
        elif w[2] <= m[0] + .5: w[2] = m[0] + hw
        elif w[1] >= m[3] - .5: w[1] = m[3] - hw
        elif w[3] <= m[1] + .5: w[3] = m[1] + hw
    return [(np.array([(w[0], w[1]), (w[2], w[1]), (w[2], w[3]), (w[0], w[3])]) + lo) @ R + (cx, cz) for w in out]


O, C, seen, houses, sheds, twice = [], [], set(), 0, 0, 0
for h, P, head in B:
    c = P.mean(0); key = (round(float(c[0]), 1), round(float(c[1]), 1), len(P)); near = np.hypot(*c) < NEAR; A = area(P)
    if near and key in seen: twice += 1; continue
    seen.add(key); r = tone(P); roof = ROOF[r] * rng.uniform(.93, 1.05); w = WALL[int(rng.choice(7, p=[.2, .2, .18, .14, .1, .1, .08]))]
    if A > SHED: w = WALL[int(rng.choice([1, 3, 5, 6]))]; roof = ROOF[r] if r in (0, 3, 6) else np.array((184, 186, 186.)) * rng.uniform(.94, 1.03)
    if np.hypot(c[0] + 144, c[1] - 86) < 6 or np.hypot(c[0] + 120, c[1] - 97) < 6: w, roof = np.array((74, 108, 88.)), np.array((84, 122, 106.))      # the pool's green sheds
    if near and A <= SHED and h > .5 and len(head) == 2:
        houses += 1; H = abs(h)
        for j, q in enumerate(blocks(P)):
            e = float(np.clip(H - 1.2, 2.7, 3.3)) if H < 5.6 else float(min(H - 1.4, 6.2))
            O.append(np.r_[len(q), -(e - .25 * j), q.ravel()]); C.append((*w, *roof))
    else: sheds += near; O.append(np.r_[head[:1], h, head[2:], P.ravel()]); C.append((*w, *roof))
np.concatenate(O).astype("<f4").tofile(sys.argv[3]); np.clip(LIN(np.array(C) * [1, 1, 1, .96, 1, 1.05] / 255) / [1.45, 1.45, 1.45, 2.1, 2.1, 2.1] * 255, 3, 255).round().astype("u1").tofile(sys.argv[4])      # the game takes the bytes as linear light, and a sunlit face films at 2.1 times its paint (gabba/around.py); walls stand mostly in half light, and the low sun warms a roof
print("buildings", len(B), "->", len(O), "houses near", houses, "flat near", sheds, "held twice", twice)
