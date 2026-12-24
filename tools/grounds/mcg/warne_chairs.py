"""The chairs of the Shane Warne Stand and the rail they stand on, for every row of model/warne_deck.py (its three upper decks)
and model/warne_lower.py (its lower tier).

Run it after changing either file, then publish the files it changed with tools/ground_assets.sh:

    python tools/grounds/mcg/warne_chairs.py [--write]

A chair is twelve little-endian float32: three rows of a 3 x 4 turn and place, in the model file's metres (x east, y up,
z south). Colours follow the photos of December 2025: navy between the stairs in warne_deck.SPLIT and grey outside them on
the top deck, light blue all along the deck under it, navy all along the next (those two in two files each, as the older
rows had them), and on the lower tier navy between two stairs and grey either side.

The rail is made as the rest of the ground's (seat_rails_0..7.bin, one to each 45 degrees; a triangle is three times
position, normal, colour): dark, along each row under the folded seats, on short square posts at every second joint, and
it ends on the post under each end chair. The older rows' rail in this stand is taken out.
"""
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "model"))
import warne_deck as deck  # noqa: E402
import warne_lower as lower  # noqa: E402

ASSETS = os.environ.get("MCG_ASSETS") or os.path.join(HERE, "..", "..", "..", "assets", "grounds", "mcg")   # another folder, for a trial
SEAT = 0.425        # a chair's own middle over the floor it stands on
TWIST = 15.0        # the chair model (seat_tmpl.bin) is drawn turned by this much; every chair in the ground is turned back by it
HALF = 194.15       # where the second file of the light blue and of the navy deck takes over
RAIL_Y, RAIL_D = (-0.300, -0.205), (0.058, 0.112)   # the rail from a chair's middle: heights, and how far behind it
POST, PLATE, PLATE_H, END = 0.050, 0.100, 0.006, 0.165   # a post's side, its foot plate's side and height, an end post from its chair's middle
RAIL_COL, POST_COL = (0.035, 0.035, 0.040), (0.030, 0.030, 0.034)
NAVY = (6, 20)      # the lower tier's navy bays: between these two of its stairs (warne_lower.STAIRS)
PAST = 240.2        # the lower tier's last run goes past the race to the next stand's first aisle: its older chairs and rail there come out
past = lambda b, y: (b >= deck.B1 - 0.2) & (b < PAST) & (y < 3.3)   # (that aisle: the chairs left of it end at 239.6 at the front, 237.8 at the back; right of it they start at 240.8 and 238.7)


def matrices(rows):
    out = np.zeros((len(rows), 3, 4), "<f4")
    for i, (_, x, y, z, back, _b) in enumerate(rows):
        a = math.radians(back - TWIST); s, c = math.sin(a), math.cos(a)
        out[i] = [[-c, 0, s, x], [0, 1, 0, z + SEAT], [-s, 0, -c, -y]]
    return out


def sector(x, z): return int(math.degrees(math.atan2(x, -z)) % 360 // 45)


def strip(out, ring, col, close):
    """sides of a four-cornered bar through the corner sets in ring; close: its two ends too"""
    mid = [np.mean(r, 0) for r in ring]

    def quad(a, b, c, d, away):
        n = np.cross(b - a, c - a); n /= np.linalg.norm(n)
        if n @ (np.mean((a, b, c, d), 0) - away) < 0: n = -n
        out.extend(np.concatenate([p, n, col]) for p in (a, b, c, a, c, d))
    for (A, ma), (B, mb) in zip(zip(ring, mid), zip(ring[1:], mid[1:])):
        for k in range(4): quad(A[k], A[(k + 1) % 4], B[(k + 1) % 4], B[k], 0.5 * (ma + mb))
    if close: quad(*ring[0], mid[1]); quad(*ring[-1], mid[-2])


def bay(x, y, z):
    """which of these points lie in that bay: left of the middle of the aisle, which runs back from 240.2 to 238.2"""
    b = np.degrees(np.arctan2(x, -z)) % 360; d = np.hypot(x, z) - deck.fence(b); return past(b, y) & (b < 240.2 - 2.0 * (d - 1.8) / 25.5) & (d < 29.0)


def rails(runs=None):
    """{sector: triangles} of the rail and posts under every run of chairs (another stand's: runs)"""
    out = {}; up = np.array([0, 1.0, 0])
    for _, _, run in runs if runs is not None else deck.runs() + lower.runs():
        C = [np.array([x, z + SEAT, -y]) for x, y, z, _, _ in run]; h = [math.radians(q[3]) for q in run]
        back = [np.array([math.sin(a), 0, -math.cos(a)]) for a in h]; along = [np.array([math.cos(a), 0, math.sin(a)]) for a in h]
        L = out.setdefault(sector(C[0][0], C[0][2]), []); n = len(run); half = POST / 2
        at = [(0, -END - half)] + [(i, 0.0) for i in range(1, n - 1, 4)] + [(n - 1, END + half)]
        strip(L, [[C[i] + along[i] * a + up * y + back[i] * d for y, d in ((RAIL_Y[0], RAIL_D[0]), (RAIL_Y[1], RAIL_D[0]), (RAIL_Y[1], RAIL_D[1]), (RAIL_Y[0], RAIL_D[1]))]
                  for i, a in at], RAIL_COL, True)
        posts = [(0, -END), (n - 1, END)] + [(i, 0.5 * float((C[i + 1] - C[i]) @ along[i])) for i in range(1, n - 1, 2)]
        for i, a in posts:
            foot = C[i] + along[i] * a + back[i] * (sum(RAIL_D) / 2) - up * SEAT
            box = lambda s, y: [foot + along[i] * u * s / 2 + back[i] * v * s / 2 + up * y for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            strip(L, [box(POST, PLATE_H), box(POST, SEAT + RAIL_Y[0])], POST_COL, False)
            strip(L, [box(PLATE, 0.0), box(PLATE, PLATE_H)], POST_COL, False)
            t = box(PLATE, PLATE_H); L.extend(np.concatenate([p, up, POST_COL]) for p in (t[0], t[1], t[2], t[0], t[2], t[3]))
    return {k: np.array(v, "<f4").reshape(-1, 27) for k, v in out.items()}


def west(b, y): return b < deck.B0 - np.where(y > 13.6, 0.7, 0.0)     # left of this stand's end: its top deck reaches a little past the others


def without_this_stand(a):
    """a sector's triangles but the stand's own"""
    p = a.reshape(-1, 3, 9); b = np.degrees(np.arctan2(p[..., 0], -p[..., 2])) % 360
    return a[~((~west(b, p[..., 1]) & (b < deck.B1 + 0.03)) | bay(p[..., 0], p[..., 1], p[..., 2])).all(1)]   # corner by corner: a piece may lie across the stand's end


def main():
    write = "--write" in sys.argv; all_ = deck.chairs(); pick = lambda name, ok: [q for q in all_ if q[0] == name and ok(q[5])]
    files = {"sw_l3": [], "sw_l3r": []}; a, b = (deck.stairs()[0][i] for i in deck.SPLIT)
    for name, j, run in deck.runs():   # the colour changes at two stairs, which slant
        if name == "top": u = j + deck.SEAT_U / deck.TOP.deep(run[0][4]); files["sw_l3" if a.b(u, 0) < run[0][4] < b.b(u, 0) else "sw_l3r"] += [(name, *q) for q in run]
    for name, stem in (("low", "sw_l2b"), ("navy", "sw_l2a")): files[stem] = pick(name, lambda v: v < HALF); files[stem + "r"] = pick(name, lambda v: v >= HALF)
    assert sum(map(len, files.values())) == len(all_)
    s0, s1 = (lower.stairs()[1][i] for i in NAVY); files["sw_l1"], files["sw_l1r"] = [], []
    for name, k, run in lower.runs():
        u = k + deck.SEAT_U / lower.GL; navy = name == "bot" and s0.b(u, 0) < run[0][4] < s1.b(u, 0); files["sw_l1" if navy else "sw_l1r"] += [(name, *q) for q in run]
    was = {}
    for name in files:
        path = os.path.join(ASSETS, "seats_seat_mcg_%s.bin" % name); was[name] = np.fromfile(path, "<f4").reshape(-1, 3, 4) if os.path.exists(path) else np.zeros((0, 3, 4), "<f4")
    left = lambda m: np.degrees(np.arctan2(m[:, 0, 3], -m[:, 2, 3])) % 360 < deck.B0   # the next stand's few by the left end are grey: the navy file held them while both were one paint
    was["sw_l1r"] = np.concatenate([was["sw_l1r"], was["sw_l1"][left(was["sw_l1"])]]); was["sw_l1"] = was["sw_l1"][~left(was["sw_l1"])]
    path = os.path.join(ASSETS, "seats_seat_mcg_po_l1.bin"); m = np.fromfile(path, "<f4").reshape(-1, 3, 4); keep = m[~bay(m[:, 0, 3], m[:, 1, 3], m[:, 2, 3])]
    if write: keep.astype("<f4").tofile(path)
    print("%-8s %5d chairs (was %d)%s" % ("po_l1", len(keep), len(m), " written" if write else ""))
    for name, rows in files.items():
        path = os.path.join(ASSETS, "seats_seat_mcg_%s.bin" % name); m = was[name]; new = matrices(rows)
        b = np.degrees(np.arctan2(m[:, 0, 3], -m[:, 2, 3])) % 360; new = np.concatenate([m[west(b, m[:, 1, 3]) | ((b > deck.B1 + 0.03) & ~bay(m[:, 0, 3], m[:, 1, 3], m[:, 2, 3]))], new])   # the grey file holds a few of the next stand's
        if write: new.astype("<f4").tofile(path)
        print("%-8s %5d chairs (was %d)%s" % (name, len(new), len(m), " written" if write else ""))
    new = rails()
    for k in range(8):
        path = os.path.join(ASSETS, "seat_rails_%d.bin" % k); old = np.fromfile(path, "<f4").reshape(-1, 27); keep = without_this_stand(old)
        if len(keep) == len(old) and k not in new: continue
        rows = np.concatenate([keep, new.get(k, np.zeros((0, 27), "<f4"))])
        if write: rows.astype("<f4").tofile(path)
        print("rail %d: %6d triangles taken out, %6d put in, %6d in all%s" % (k, len(old) - len(keep), len(rows) - len(keep), len(rows), " written" if write else ""))


if __name__ == "__main__":
    main()
