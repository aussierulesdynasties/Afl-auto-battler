"""polish_trees.py IN_trees.bin OUT_DIR : York Park's trees where they stand (26 Dec 2026): OUT_DIR/trees.bin and trees_col.bin, backdrop_trees.bin and backdrop_trees_col.bin.

IN (near_land.py's trees) broke each big crown into a heap of small ones and put trees on the north oval, along nets and fences and in the yards. Within the
streets round the ground every tree is now one crown, its place and width read off two aerials with the sun on opposite sides; past them IN's own trees stay,
those on a road or a court taken out. Each tree has its own colour, as leafy_trees.py's (its kinds, by eye from the September 2022 photos and the aerials), so the
game puts leaves on the near ones. What loses its leaves (elms, planes, the street trees, the poplars) stands bare in the winter match
from the air and the September 2022 photos: polish.py models those (WINTER, POPLAR, and the four of photos 02, 08 and 09, BARE), so they are not in the list.
"""
import sys, numpy as np
KIND = dict(e=(58, 70, 38), o=(66, 74, 40), d=(39, 51, 33), g=(63, 67, 48), p=(70, 82, 48), y=(112, 110, 42), s=(43, 58, 33), r=(64, 66, 51), l=(70, 92, 40), n=(40, 54, 36))   # elm, budding elm, dark oak or pine, gum, pepper tree, golden, street tree, river scrub, light green, conifer
BARE = [(-127.4, -37.2), (-146.5, -26), (-127, 43), (-97, 92), (-129.5, -10.5)]      # and the two pepper trees at (-135, -19.5) and (-119, 2)
T = [  # x, z, crown radius, kind[, height]
    # Invermay Road, north to south
    (-171, -156, 10, 'e'), (-171, -137, 12, 'e'), (-170, -117, 7.5, 'e'), (-163, -99, 12, 'e'), (-155.5, -95, 7.5, 'l'), (-161, -84, 6.5, 'o'), (-156, -62, 11.5, 'e'), (-153, -50, 7.5, 'e'), (-145, -13, 8, 'e'), (-138.5, 5.5, 8, 'e'), (-151, 8.5, 3.2, 's'), (-134, 22, 7.5, 'e'), (-119.5, 78, 7.5, 'e'), (-115.5, 93, 7, 'e'), (-123, 100, 3.2, 's'), (-119, 114.5, 3.4, 's'), (-109, 110, 5, 'e'), (-103, 133, 5, 'e'),
    (-97, 149, 8, 'e'), (-109, 150.5, 3.5, 's'), (-94, 161.5, 2.6, 's'), (-91, 173, 4, 'e'), (-88, 187, 8.5, 'e'), (-83, 218, 7, 'e'), (-73.5, 232.5, 4.5, 'd'), (-70, 251.5, 10.5, 'e'), (-206, -262, 9, 'e'), (-198.5, -224, 8.5, 'e'), (-203, -243, 4.5, 'e'),
    # the park north of Gate 1, and the pepper trees south of it
    (-137, -86.5, 7.5, 'y'), (-138.5, -115, 10, 'd', 17), (-119, -79, 10.5, 'd', 17), (-131, -68, 7, 'l'), (-143.5, -59, 8, 'n', 15), (-121.5, -52.5, 8.5, 'd', 15), (-165, -183, 6, 'g'), (-150, -175, 4.5, 'd'), (-146.5, -186, 6.5, 'g'), (-138, -192, 5, 'd'), (-148, -148, 3.5, 'd', 5),
    # by the North Launceston oval
    (-94, -226, 9.5, 'g'), (-90, -191, 9, 'g'), (-70, -245, 10.5, 'g'), (-51, -263, 9.5, 'e'), (-25, -270, 6, 'e'), (-12, -284, 11, 'e'), (-2, -282, 7, 'e'), (38, -307, 9.5, 'e'),
    # the houses over Forster Street
    (-88, -308, 8, 'd'), (-70, -306, 5, 'd'), (-50, -313, 5, 'e'), (-38, -312, 6.5, 'l'), (-81, -290, 8, 'd'), (-99, -289, 6, 'd'), (-103, -298, 3.6, 's'), (-36, -297, 4.5, 'o'), (-94, -275, 3.6, 'd', 6), (-83, -266, 4.5, 'd', 6), (-116, -297, 4, 'e'),
    # the yard and the grass south of the Southern Stand
    (-73, 133, 8.5, 'n', 15), (-54.5, 127, 8, 'e'), (-19, 183.5, 4.5, 'd', 5),
    # the avenue: young trees both sides, the big ones by the workshop
    *[(x, z, r, 's') for x, z, r in ((-45, 210, 2.4), (-36, 209, 2.4), (-28.5, 207.5, 2.2), (-19, 205, 2.4), (-9.5, 202.5, 2.4), (-1, 200, 2.8), (8.5, 197, 2.8), (17.5, 195, 2.8), (35, 191.5, 3.2), (43.5, 188.5, 3.6), (50, 186, 3.2), (58.5, 184, 3.4), (57, 196, 3.2))],
    (11.5, 208.5, 5.5, 'd'), (30.5, 205, 5.5, 'd'), (-24, 217, 5.5, 'd'), (-33, 216, 3, 'd'), (-52, 222, 6, 'n'), (-61, 220, 3, 'd'), (54, 213, 5.5, 'e'), (66, 191, 3.5, 's'), (-77, 210.5, 2.4, 'd', 3),
    # the crescent before the old railway shops
    (-19, 313, 9, 'e'), (-15, 301, 8.5, 'e'), (-9, 289, 8, 'e'), (0, 279, 8.5, 'e'), (9, 272, 9, 'e'), (20, 277, 7, 'e'), (26, 266, 8.5, 'e'), (36, 268, 8, 'e'), (45, 265, 7.5, 'e'), (54, 262, 4, 'e'), (18, 315, 6, 'e'), (30, 312, 7, 'e'), (56, 245, 4, 'e'),
    # the square on the old line
    (117, -79.5, 3.4, 's'), (126, -77, 4, 'l'), (134.5, -75, 3.2, 'l'), (134, -68, 3.4, 'l'), (134, -61, 3.6, 'l'), (124, -62.5, 3.4, 'd'), (98, -71.5, 4.5, 'd'), (103, -75.5, 2.6, 'd'), (99.5, -50, 3.8, 'g'), (107, -43.5, 7.5, 'd', 12), (120.5, -47.5, 3, 'l'), (125.5, -46.5, 3, 'l'), (131, -46, 3.6, 'l'), (131, -53, 3.8, 'l'), (137, -51, 5, 'd'), (119, -40.5, 3.6, 'd'), (135.5, -37.5, 5, 'g'), (117, -25.5, 3, 'd'), (125, 14.5, 2.2, 's'),
    # the plaza by the library and museum
    (93, 133, 5, 'e'), (88, 148, 8, 'e'), (68, 147, 2.8, 'd'), (68, 175, 1.8, 's'), (63.5, 272, 8, 'd'), (61, 252, 3.6, 'd'), (59.5, 315, 5, 'd'), (67, 110.5, 4, 'd', 6), (74, 104.5, 2.2, 'd', 4),
    # the river's edge: tea tree and willows
    *[(x, z, r, k, h) for x, z, r, k, h in ((187.5, -74, 4.8, 'g', 8), (183.5, -65, 4.6, 'd', 7), (191.5, -64, 4.6, 'r', 7), (180.5, -57, 5.4, 'r', 7), (190, -55, 6, 'r', 8), (185, -47.5, 6, 'r', 8), (193, -45, 4.4, 'r', 6), (175.5, -34, 5, 'd', 7), (184, -35, 5.4, 'r', 8), (170.5, -26, 5.4, 'd', 8), (179.5, -25.5, 5.2, 'r', 7), (187, -17, 5.4, 'l', 9), (172, -5, 7.4, 'd', 10), (182, -7, 5.4, 'l', 9), (192, -11, 4.8, 'r', 7), (184, 3, 5.2, 'l', 8), (190.5, 7, 5.4, 'l', 9), (181, 13, 4, 'r', 5), (184, 23, 6.2, 'r', 6), (194, 27, 5, 'l', 7), (201, 34, 4.6, 'd', 7), (189, 46, 4.6, 'd', 7), (196.5, 51, 4.8, 'l', 7), (200, 62, 4.2, 'r', 6))]]
GONE = {'e', 'o', 's', 'y'}      # what loses its leaves for the football season
LIGHT = lambda t: t[3] in GONE or (t[3] == 'l' and t[0] < 60)
POPLAR = [(11.5, 208.5, 4.2, 20), (30.5, 205, 4.0, 19), (-24, 217, 4.0, 21), (-52, 222, 3.4, 14)]     # upright and brown in drone5, twice as tall as they are drawn in summer
WINTER = [(t[0], t[1], t[2], t[4] if len(t) > 4 else 2.4 + 2.3 * t[2] ** .88) for t in T if LIGHT(t)]
T = [t for t in T if not LIGHT(t) and (t[0], t[1]) not in {p[:2] for p in POPLAR}]


def lin(c): c = np.asarray(c, float) / 255; return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def main(src, out):
    from polish_land import NS_W, NS_E, FORSTER, HOLBROOK, SIDE, STAD, OVAL, CLUB, mask
    ZONE = NS_W + [(-60, 330), (70, 330), (80, 180), (150, 125), (150, 70), (204, 70), (204, -88), (178, -88), (150, -330)]     # every tree in here is the list's
    t = np.fromfile(src, '<f4').reshape(-1, 5); H = 2048; k = H / 640.; rng = np.random.default_rng(11); off = mask(ZONE, H, k)
    for p in SIDE + [HOLBROOK, NS_W + NS_E, FORSTER, STAD, OVAL, CLUB]: off |= mask(p, H, k)
    ix = np.floor((t[:, :2] + 320) * k).astype(int); inn = ((ix >= 0) & (ix < H)).all(1); bad = np.zeros(len(t), bool); bad[inn] = off[ix[inn, 1], ix[inn, 0]] > 127; keep = t[~bad & ~(inn & (t[:, 3] < 1.3))]
    new = np.array([(x, z, h[0] if h else 2 + 2 * r ** .86, r, s) for (x, z, r, _, *h), s in zip(T, rng.uniform(.1, .9, len(T)))], '<f4')
    # the rest keep near_land.py's own spread of kinds: gums and dark garden trees in the streets (leafy_trees.py's rule: neighbours alike)
    from os.path import dirname, abspath; sys.path.insert(0, dirname(dirname(abspath(__file__)))); from leafy_trees import noise
    f = noise(keep[:, 0], keep[:, 1], 45., 21) + rng.normal(0, .12, len(keep)); q = np.argsort(np.argsort(f)) / max(1, len(keep)); a = np.array([lin(KIND[c]) for c in 'egds'])[np.searchsorted([.4, .7, .88], q)]
    b = np.array([lin(KIND[r[3]]) for r in T]); c = np.r_[b * rng.uniform(.9, 1.12, (len(b), 1)), a * rng.uniform(.84, 1.18, (len(a), 1))]; c *= 1 + rng.normal(0, .03, c.shape)
    # the big evergreens near the ground: a stem with a small crown, and tiers of smaller crowns set round it out to the tree's own width and height, so it is a layered dark tree (drone5) and not a ball
    L_, K_ = [], []; r_ = np.random.default_rng(5)
    for j, (x, z, R, kd, *h) in enumerate(T):
        if R < 7.5 or kd not in 'dn' or abs(x) > 160 or not -130 < z < 150: continue
        h = h[0] if h else 2 + 2 * R ** .86; new[j, 2:4] = h * .8, R * .42
        for n, out_, y, r in ((6, .62, .34, .40), (5, .50, .52, .36), (4, .32, .70, .32), (1, .04, .86, .30)):
            for i in range(n):
                a = 2 * np.pi * (i + r_.uniform(-.2, .2)) / n + y * 9; q = R * r * r_.uniform(.88, 1.14); o = R * out_ * r_.uniform(.88, 1.1); L_.append((x + o * np.cos(a), h * y * r_.uniform(.94, 1.06) - .85 * q, z + o * np.sin(a), 1.7 * q, q, r_.uniform(.1, .9))); K_.append(b[j] * r_.uniform(.8, 1.12))
    np.array(L_, '<f4').tofile(out + '/backdrop_trees.bin'); np.array(K_, '<f4').tofile(out + '/backdrop_trees_col.bin'); print('tiers', len(L_))
    np.r_[new, keep].astype('<f4').tofile(out + '/trees.bin'); c.astype('<f4').tofile(out + '/trees_col.bin'); print('trees', len(t), '->', len(new) + len(keep), 'by hand', len(new))


if __name__ == '__main__': main(sys.argv[1], sys.argv[2].rstrip('/'))
