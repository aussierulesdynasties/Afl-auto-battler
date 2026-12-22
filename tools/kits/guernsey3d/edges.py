"""edges.py [root]: the game's guernsey pictures, made from the drawn ones.

    tools/kits/pictures/kits_today.png, kits_clash.png   the drawn pictures (8192 x 5120, 4 clubs a row,
                                                         each 2048 x 1024: front then back)
    data/kits_today.csv, kits_clash.csv                  "colours": each club's cloth colours, up to four
    assets/oval3d/kits_today_edges.png, kits_clash_edges.png   what the game reads (4096 x 2560)

Director, 2026-12-01 (work list row 218): edges are kept as the distance to the nearest colour edge, not
as painted dots, so the game draws each edge sharp at any size. One channel a colour: 0.5 on that colour's
edge, more inside it, less outside, REACH dots either way (oval3d_player.gdshader, kit_image).

A club mark (a crest, a lion, a monogram) has lines about a dot wide, which a distance can't hold: inside
MARKS each channel is the colour's own share of the dot instead, 0.5 dots either side of the edge, and the
fourth channel says so. A club with four colours has no channel left for that: its marks keep distances.
"""
import csv
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image
from scipy import ndimage as nd

Image.MAX_IMAGE_PIXELS = None
OUT = 512           # dots a side in the game's picture; the shader's EDGE_REACH is REACH below
REACH = 20.0        # dots
MARK_REACH = 8.0    # a mark: the channel moves this many dots for a whole dot of colour (the shader divides it out)
# Clubs whose stripes or panels were traced with a wobble: how wide a wobble to take out (drawn dots, 0.6 mm each).
WOBBLE = {"kits_today": {"NTH": 4.0, "STK": 4.0}, "kits_clash": {}}
FLAT = ("NTH", "STK")  # on a flat pattern (unwrap.py): the two squares are one sheet
# Where each club's marks are, in drawn dots across and down its two squares (the back's start at 1024).
MARKS = {
    "kits_today": {
        "BRL": [(375, 370, 662, 562)], "CAR": [(385, 395, 630, 665)], "COL": [(560, 235, 628, 300)],
        "GEE": [(558, 400, 636, 472)], "GCS": [(335, 380, 690, 572), (0, 590, 1024, 830)],
        "HAW": [(548, 362, 642, 455)], "MEL": [(640, 760, 702, 815)], "NTH": [(108, 512, 208, 602)],
        "PAD": [(1504, 0, 1572, 90)], "STK": [(550, 280, 608, 408)], "CANB": [(160, 40, 870, 692)],
        "TAS": [(318, 408, 722, 602), (668, 780, 717, 847)], "WCE": [(391, 428, 639, 614)]},
    "kits_clash": {
        "BRL": [(290, 325, 628, 612)], "CAR": [(308, 388, 628, 652)], "COL": [(560, 235, 628, 300), (430, 125, 526, 166)],
        "FRE": [(270, 560, 372, 1024), (655, 545, 748, 1024), (1300, 480, 1385, 1024), (1688, 470, 1770, 1024), (1505, 232, 1565, 302)],
        "GEE": [(550, 425, 636, 506)], "GCS": [(0, 0, 2048, 1024)], "GWS": [(278, 350, 748, 748)],
        "HAW": [(268, 0, 772, 1024), (1300, 440, 1775, 900)], "MEL": [(675, 768, 717, 814)], "NTH": [(92, 528, 228, 612)],
        "STK": [(475, 290, 612, 456)], "WCE": [(338, 392, 628, 632)], "WBD": [(290, 395, 762, 1024)]}}


def lab(rgb):
    x = np.asarray(rgb, float) / 255.0
    x = np.where(x > 0.04045, ((x + 0.055) / 1.055) ** 2.4, x / 12.92)
    m = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    y = x @ m.T / np.array([0.9505, 1.0, 1.089])
    f = np.where(y > 0.008856, np.cbrt(y), 7.787 * y + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def classes(sheet, cols):
    """Which of the club's colours each dot is. A dot between two colours takes its nearest sure neighbour's."""
    flat = sheet.reshape(-1, 3)
    seen, back = np.unique(flat, axis=0, return_inverse=True)
    d = np.linalg.norm(lab(seen)[:, None] - lab(cols)[None], axis=2)
    who = d.argmin(1)[back].reshape(sheet.shape[:2])
    sure = (d.min(1) < 6.0)[back].reshape(sheet.shape[:2])
    if not sure.all():
        near = nd.distance_transform_edt(~sure, return_distances=False, return_indices=True)
        # Half way between two colours, the nearer of the two; a wide blend (a faded copy) splits at its middle.
        who = np.where(sure | (nd.distance_transform_edt(~sure) > 3), who, who[near[0], near[1]])
    return who


def edges(sheet, cols, wobble, marks):
    """The sheet's four distance channels, at the game's size."""
    n, step = len(cols), sheet.shape[0] // OUT
    who = classes(sheet, cols)
    if wobble:
        even = np.stack([nd.gaussian_filter((who == k).astype(np.float32), wobble, mode="nearest") for k in range(n)]).argmax(0)
        who = np.where(marks, who, even)
    small = lambda a: a.reshape(a.shape[0] // step, step, a.shape[1] // step, step).mean((1, 3))
    marked = small(marks.astype(float)) > 0.5
    share = [0.0] * n
    if n < 4 and marked.any():
        # The dot's own mix of the club's colours, off the drawn picture (its soft edges are part of the shape).
        near = np.linalg.norm(lab(sheet)[..., None, :] - lab(cols)[None, None], axis=3)
        two = np.argsort(near, axis=2)[..., :2]
        c = np.asarray(cols, float)
        a, b = c[two[..., 0]], c[two[..., 1]]
        t = np.clip(((sheet - a) * (b - a)).sum(2) / np.maximum(((b - a) ** 2).sum(2), 1.0), 0, 1)
        share = [small(np.where(two[..., 0] == k, 1 - t, 0.0) + np.where(two[..., 1] == k, t, 0.0)) for k in range(n)]
    out = np.zeros((sheet.shape[0] // step, sheet.shape[1] // step, 4), np.uint8)
    for k in range(n):
        m = who == k
        if m.all() or not m.any():
            d = np.full(m.shape, 1e3 if m.any() else -1e3)
        else:
            d = np.where(m, nd.distance_transform_edt(m) - 0.5, 0.5 - nd.distance_transform_edt(~m))
        d = np.clip(d / step, -REACH, REACH)
        d = small(np.where(marks, d, nd.gaussian_filter(d, 1.0, mode="nearest")))
        if n < 4:
            d = np.where(marked, (share[k] - 0.5) * MARK_REACH, d)
        out[..., k] = np.clip(np.round(255 * (0.5 + d / (2 * REACH))), 0, 255)
    if n < 4:
        out[..., 3] = np.where(marked, 255, 0)
    return out


def club(job):
    name, both, row = job
    n = both.shape[0]
    cols = [[int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in row["colours"].split(";")]
    marks = np.zeros(both.shape[:2], bool)
    for x0, y0, x1, y1 in MARKS[name].get(row["code"], []):
        marks[y0:y1, x0:x1] = True
    cut = [slice(0, 2 * n)] if row["code"] in FLAT else [slice(0, n), slice(n, 2 * n)]
    return np.concatenate([edges(both[:, c], cols, WOBBLE[name].get(row["code"], 0.0), marks[:, c]) for c in cut], axis=1)


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")
    for name in ("kits_today", "kits_clash"):
        art = np.asarray(Image.open(os.path.join(root, "tools", "kits", "pictures", name + ".png")).convert("RGB"))
        n = art.shape[1] // 8
        game = np.zeros((art.shape[0] * OUT // n, 8 * OUT, 4), np.uint8)
        with open(os.path.join(root, "data", name + ".csv"), encoding="utf-8") as fh:
            rows = list(csv.DictReader(fh))
        at = [divmod(int(r["cell"]), 4) for r in rows]
        jobs = [(name, art[y * n:y * n + n, 2 * x * n:2 * x * n + 2 * n], r) for r, (y, x) in zip(rows, at)]
        with ProcessPoolExecutor(6) as ex:
            for (y, x), done in zip(at, ex.map(club, jobs)):
                game[y * OUT:y * OUT + OUT, 2 * x * OUT:2 * x * OUT + 2 * OUT] = done
        path = os.path.join(root, "assets", "oval3d", name + "_edges.png")
        Image.fromarray(game, "RGBA").save(path, compress_level=9)
        print("%s: %d clubs, %d KB" % (os.path.basename(path), len(rows), os.path.getsize(path) // 1024))


if __name__ == "__main__":
    main()
