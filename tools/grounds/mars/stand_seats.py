"""stand_seats.py IN_DIR OUT_DIR PHOTO.jpg [LOOK.jpg] : the two 2026 stands' seats in their real two colours. They were royal blue with big plain white blocks; photo 05 (Commons, October 2026, the finished
stands) has dark navy everywhere and, in the upper tier, mid grey above two navy mountains (Mount Buninyong and Mount Warrenheip, the Premier's release), the edge between them broken into
short dashes. Which seat is which is read off the photo: each tier's four corners are matched to it and every seat takes the nearer of the two tones. Seats the roof hides in the photo go on
as the rows below them. The older stands keep their own scattered colours. Writes seats_seat_mars_navy.bin, puts the grey ones in seats_seat_slategrey.bin (all of that file was in these stands) and takes those seats out of the old files."""
import os, sys
import cv2, numpy as np
IN, OUT, PH = sys.argv[1:4]; OLD = ("navyblue", "slategrey", "white", "paleblue", "lightgrey")
D = {c: np.fromfile(f"{IN}/seats_seat_{c}.bin", "<f4").reshape(-1, 12) for c in OLD}; src = np.concatenate([np.full(len(D[c]), i) for i, c in enumerate(OLD)]); S = np.concatenate([D[c] for c in OLD])
P = S[:, [3, 7, 11]].astype(float); b = np.degrees(np.arctan2(P[:, 0], -P[:, 2])) % 360; up = (b > 95) & (b < 190) & (P[:, 1] > 4.9)
mix = b[(np.isin(src, (3, 4))) & (b < 180)].max(); low = (b > mix + .3) & (b < 212) & (P[:, 1] < 4.9) & (src == 0); print("old stands' last seat at bearing", mix.round(1), "; lower bank", low.sum(), "seats, bearings", b[low].min().round(1), b[low].max().round(1), "; upper tiers", up.sum())
row = np.round((P[:, 1] - P[up, 1].min()) / .3325).astype(int); s = np.sort(b[up]); g = np.diff(s); i = np.argsort(g)[::-1][:3]; print("gaps in bearing", [(s[q].round(1), s[q + 1].round(1)) for q in i]); mid = (s[i[0]] + s[i[0] + 1]) / 2
# the photo's corners, px of 1280 x 800: front left, front right, back right, back left, as seen from the north
CORNER = {"near": [(270, 363), (406, 319), (361, 294), (222, 333)], "far": [(447, 314), (628, 299), (617, 268), (418, 278)]}
STAIR = [((283, 332), (310, 347)), ((308, 312), (345, 340)), ((350, 303), (387, 331)), ((444, 288), (467, 316)), ((487, 275), (514, 308)), ((538, 270), (558, 306)), ((594, 272), (603, 304)), ((245, 343), (272, 366))]      # the photo's own stairs: a seat falling on one looks just beside it
im = cv2.imread(PH).astype("f4") / 255; H, W = im.shape[:2]; lab = cv2.cvtColor(cv2.GaussianBlur(im, (0, 0), .5), cv2.COLOR_BGR2Lab); lin = np.where(im <= .04045, im / 12.92, ((im + .055) / 1.055) ** 2.4)[..., ::-1]
grey = np.zeros(len(S), bool); seen = np.zeros(len(S), bool); at = np.zeros((len(S), 2)); parts = [np.flatnonzero(up & (b < mid)), np.flatnonzero(up & (b >= mid))]
for q in parts:
    c = b[q]; t = (c - c.min()) / (c.max() - c.min()); r = row[q] / row[q].max(); at[q] = np.c_[t, r]
names = ("near", "far") if P[parts[0], 2].mean() < P[parts[1], 2].mean() else ("far", "near")      # the camera stands in the north (-z)
for n, q in zip(names, parts):
    t, r = at[q].T; x = P[q, 0]; flip = np.corrcoef(t, x)[0, 1] > 0; t = 1 - t if flip else t      # left to right in the photo: from the north looking south, +x is on the left
    M = cv2.getPerspectiveTransform(np.float32([(0, 0), (1, 0), (1, 1), (0, 1)]), np.float32(CORNER[n])); u = cv2.perspectiveTransform(np.float32(np.c_[t, r])[None], M)[0]
    for (ax, ay), (bx, by) in STAIR:
        f = (u[:, 1] - ay) / (by - ay); dx = u[:, 0] - (ax + f * (bx - ax)); w = (f > -.4) & (f < 1.05) & (np.abs(dx) < 4.5); u[w, 0] += (np.where(dx >= 0, 4.5, -4.5) - dx)[w]
    at[q] = u
    L = lab[u[:, 1].round().astype(int), u[:, 0].round().astype(int)]; seen[q] = (cv2.dilate(lab[..., 0], np.ones((3, 3)))[u[:, 1].round().astype(int), u[:, 0].round().astype(int)] < 46) & (L[:, 2] < 9) & (L[:, 1] < 8); print(n, len(q), "seats, seen", seen[q].mean().round(2), "bearings", b[q].min().round(), b[q].max().round())
q = np.flatnonzero(up & seen); L = lab[at[q, 1].round().astype(int), at[q, 0].round().astype(int)]; f = np.c_[L[:, 0], L[:, 2] * 1.3].astype("f4"); _, k, cen = cv2.kmeans(f, 2, None, (3, 60, .01), 8, cv2.KMEANS_PP_CENTERS); k = k.ravel(); g1 = int(cen[1, 1] > cen[0, 1]); grey[q] = k == g1; print("two tones, L and b x 1.3", cen.round(1).tolist(), "grey", (k == g1).mean().round(2))
C = lin[at[q, 1].round().astype(int), at[q, 0].round().astype(int)]; print("grey against navy, linear", (np.median(C[k == g1], 0) / np.median(C[k != g1], 0)).round(2))
for n, q in zip(names, parts):                                                # behind the roof or a wall in the photo: as the nearest seats seen
    for i in q[~seen[q]]:
        w = q[seen[q]]; w = w[np.argsort(np.hypot((b[w] - b[i]) * 3, row[w] - row[i]))[:7]]; grey[i] = grey[w].mean() > .5
new = up | low; os.makedirs(OUT, exist_ok=True)
for i, c in enumerate(OLD): S[(src == i) & ~new].astype("<f4").tofile(f"{OUT}/seats_seat_{c}.bin"); print(c, len(D[c]), "->", ((src == i) & ~new).sum())
S[new & ~grey].astype("<f4").tofile(f"{OUT}/seats_seat_mars_navy.bin"); S[new & grey].astype("<f4").tofile(f"{OUT}/seats_seat_slategrey.bin"); print("navy", (new & ~grey).sum(), "grey", (new & grey).sum(), "all seats", len(S))
bank = lin[329:336, 478:494].reshape(-1, 3); e = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - .055) * 255; print("sunlit lower bank in the photo", e(np.median(bank, 0)).round(), "turf", e(np.median(lin[345:365, 520:600].reshape(-1, 3), 0)).round())
if len(sys.argv) > 4:
    z = 5; x0, x1, y0, y1 = 205, 640, 255, 370; v = cv2.resize(im[y0:y1, x0:x1], None, fx=z, fy=z, interpolation=cv2.INTER_CUBIC).clip(0, 1) ** .55; w = v.copy()
    for i in np.flatnonzero(up): cv2.circle(w, (int((at[i, 0] - x0) * z), int((at[i, 1] - y0) * z)), 2, ((.75, .75, .75) if grey[i] else (.6, .15, .1)) if seen[i] else ((.3, .9, .9) if grey[i] else (.2, .5, .9)), -1)
    cv2.imwrite(sys.argv[4], np.vstack([v, w]) * 255)
