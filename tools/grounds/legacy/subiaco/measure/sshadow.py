# sshadow.py : the south stand's roof back edge from its shadow on the street behind (Roberts Road), 18 May 2008
# (hist_14.png, run in the capture folder). Sun from the north (azimuth 7.0, elevation 38.1 deg) and the image lean
# come from the 65 m towers (see README): a point 1 m up casts its shadow 4.295 px south and 0.527 px west and is
# seen 0.044 px north, so roof edge to shadow edge is 4.339 px a metre straight down the image.
# Per column: the roof's back edge is the last bright (>150) row above y 1340; the shadow ends at the first row
# after it where a 3x3 block is lit (>60). Columns whose shadow is broken by a tree or kerb give outliers.
import cv2, numpy as np
g = cv2.imread('hist_14.png').astype(np.float32).mean(2); gb = cv2.GaussianBlur(g, (0, 0), 1)
res = []
for x in range(700, 1300, 10):
    col = gb[1200:1450, x]; ys = np.arange(1200, 1450)
    rb = max([y for y, v in zip(ys, col) if v > 150 and y < 1340], default=None)
    if rb is None: continue
    se = next((y for y in range(rb + 5, 1445) if (g[y:y + 3, x - 1:x + 2] > 60).all()), None)
    if se: res.append((x, rb, se, (se - rb) / 4.339))
h = np.array([r[3] for r in res]); k = (h > 8) & (h < 30); m = np.median(h[k])
ok = np.abs(h - m) < 2
print('%d of %d columns within 2 m of the median: roof back %.1f m above the street (%.1f-%.1f, 10-90%%)'
      % (ok.sum(), len(h), np.median(h[ok]), *np.percentile(h[ok], [10, 90])))
