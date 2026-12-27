"""The chairs of the Ponsford Stand's last top-deck bay, from the aisle at 307.8 to the members' join at 317.1, and their rail.

Run it after a change to model/ponsford_end.py or to the top deck there, then publish the files it changed:

    python tools/grounds/mcg/ponsford_chairs.py MODEL [--write]

    python tools/grounds/mcg/ponsford_chairs.py --end [--write]     (the middle deck's end by the city end's stair tower)

MODEL is mcg.glb (or a test build's .npz: T triangles x north up, N material, names). The rows are read from it: every chair
stands where the next bay's do, 0.30 m in front of its row's back, the aisle and the entrance keep the next bay's clear widths,
and each run is spaced evenly. MCG_ASSETS: another folder, for a trial. Format as in warne_chairs.py.
"""
import math
import os
import sys

import numpy as np

import warne_chairs as wc

OLD = (307.0, 311.45)        # the bay whose rows and gaps are copied: from the aisle at 307.8 on
JOIN = 317.1                 # the members' join
FROM_BACK = 0.30             # a chair's middle in front of its row's back
PITCH, END = 0.492, 0.38     # between chairs; the last chair's middle from the join
FILE = "seats_seat_mcg_green.bin"
END_FILE, GAP = "seats_seat_mcg_po_l2.bin", 1.45      # the middle deck by the stair tower (--end); from the first chair past its last stair to that stair's other edge


def polar(x, n): return np.degrees(np.arctan2(x, n)) % 360, np.hypot(x, n)


def model(path):
    if path.endswith(".npz"):
        z = np.load(path); return z["T"].astype(float).reshape(-1, 3, 3), np.array([str(n) for n in z["names"]])[z["N"]]
    import seats_on_treads
    t, p = seats_on_treads.triangles(path); return np.stack([t[..., 0], -t[..., 2], t[..., 1]], -1).astype(float), p


def runs(T, paint, m):
    """[(name, row, [(x, n, floor, back, bearing), ...])] and each row's first bearing, from the model's rows and the chairs m"""
    b, r = polar(T[..., 0], T[..., 1]); h = T[..., 2]; level = np.ptp(h, axis=1) < 0.004
    here = level & (b.min(1) > 306.5) & (b.max(1) < JOIN + 0.01) & (r.min(1) > 105) & (r.max(1) < 130.5)
    row_ = here & (paint == "tread_dark"); step = here & (paint == "aisle_light") & (b.min(1) > 313) & (np.ptp(b, axis=1) < 1.0)
    cb, cr = polar(m[:, 0, 3], -m[:, 2, 3]); floor = m[:, 1, 3] - wc.SEAT; old = (cb > 303) & (cb < OLD[1]) & (cr > 105) & (cr < 129.6) & (floor > 16.5)
    rows = sorted({round(float(q), 2) for q in floor[old]}); out = []; first = {}
    zs = [(float(h[i].mean()), 0.5 * (b[i].min() + b[i].max())) for i in np.where(step)[0]]; mid = np.polyfit(*zip(*zs), 1)   # the aisle's middle, by height
    for j, z in enumerate(rows):
        own = np.sort(cb[old & (np.abs(floor - z) < 0.012)]); gap = np.diff(own); k = int(np.argmax(np.where(own[:-1] > 304.5, gap, 0)))
        a, wide = own[k + 1], math.radians(gap[k]); first[z] = 0.5 * (own[k] + own[k + 1])
        t = row_ & (np.abs(h.mean(1) - z) < 0.02); vb, vr = b[t].ravel(), r[t].ravel(); at = np.unique(vb.round(2))
        back = np.array([vr[np.abs(vb - q) < 0.02].max() for q in at]); ok = np.r_[True, np.diff(at) > 0.05]; at, back = at[ok], back[ok]
        R = lambda q: np.interp(q, at, back) - FROM_BACK
        c = float(np.polyval(mid, z)); w = 0.5 * wide * float(R(first[z])) / float(R(c))      # half the gap, in radians at this row
        for lo, hi in ((a, c - math.degrees(w)), (c + math.degrees(w), JOIN - math.degrees(END / float(R(JOIN))))):
            fine = np.linspace(lo, hi, 400); X = np.stack([R(fine) * np.sin(np.radians(fine)), R(fine) * np.cos(np.radians(fine))], 1)
            s = np.r_[0, np.cumsum(np.hypot(*np.diff(X, axis=0).T))]; n = int(round(s[-1] / PITCH))
            if n < 1: continue
            q = np.linspace(0, s[-1], n + 1); x, y = np.interp(q, s, X[:, 0]), np.interp(q, s, X[:, 1]); B = np.interp(q, s, fine)
            dx, dy = np.gradient(X[:, 0], s), np.gradient(X[:, 1], s); hd = np.degrees(np.arctan2(-np.interp(q, s, dy), np.interp(q, s, dx))) % 360   # the way out, square to the row
            out.append(("pon", j, [(float(x[i]), float(y[i]), z, float(hd[i]), float(B[i])) for i in range(n + 1)]))
    return out, first


def end_bay(write):
    """the middle deck's end by the stair tower: two chairs beside its last stair in every row, front to back (the 2026 photo from the boundary); three rows had them"""
    path = os.path.join(wc.ASSETS, END_FILE); m = np.fromfile(path, "<f4").reshape(-1, 3, 4); b, r = polar(m[:, 0, 3], -m[:, 2, 3]); y = m[:, 1, 3] - wc.SEAT
    here = (b > 235.2) & (b < 243) & (r > 99) & (r < 111) & (y > 4) & (y < 9); old = here & (b < 237.6); rows = np.unique(y[here & ~old].round(2)); R = []
    for j, z in enumerate(rows):
        k = np.where(here & ~old & (np.abs(y - z) < 0.012))[0]; k = k[np.argsort(b[k])][:2]; p, q = (np.array((m[i, 0, 3], -m[i, 2, 3]), float) for i in k); t = (p - q) / np.linalg.norm(p - q)
        side = 0.38 + 0.14 * j / (len(rows) - 1)      # the bay widens to the back: the pair stays in its middle
        run = [p + t * (GAP + side + PITCH * i) for i in (1, 0)]; hd = math.degrees(math.atan2(t[1], -t[0])) % 360
        R.append(("pon", j, [(float(c[0]), float(c[1]), float(y[k[0]]), hd, float(polar(*c)[0])) for c in run]))
    new = np.concatenate([m[~old], wc.matrices([(n, *q) for n, _, run in R for q in run])])
    if write: new.astype("<f4").tofile(path)
    print("%s: %d chairs out, %d in, %d in all%s" % (END_FILE, old.sum(), len(new) - (~old).sum(), len(new), " written" if write else "")); made = wc.rails(R)
    for k in range(8):
        path = os.path.join(wc.ASSETS, "seat_rails_%d.bin" % k); a = np.fromfile(path, "<f4").reshape(-1, 27); p = a.reshape(-1, 3, 9); pb, pr = polar(p[..., 0], -p[..., 2]); py = p[..., 1]
        gone = ((pb > 235.2) & (pb < 238.0) & (pr > 99) & (pr < 111) & (py > 4) & (py < 9.6)).all(1); n = made.get(k, np.zeros((0, 27), "<f4"))
        if not gone.any() and not len(n): continue
        if write: np.concatenate([a[~gone], n]).astype("<f4").tofile(path)
        print("rail %d: %d triangles out, %d in" % (k, gone.sum(), len(n)))


def main():
    if "--end" in sys.argv: return end_bay("--write" in sys.argv)
    write = "--write" in sys.argv; path = os.path.join(wc.ASSETS, FILE); m = np.fromfile(path, "<f4").reshape(-1, 3, 4); R, first = runs(*model(sys.argv[1]), m)
    z = np.array(sorted(first)); line = np.polyfit(z, [first[q] for q in z], 1); left = lambda b, y: b > np.polyval(line, y)
    b, r = polar(m[:, 0, 3], -m[:, 2, 3]); y = m[:, 1, 3] - wc.SEAT
    out = left(b, y) & (b < JOIN + 0.03) & (r > 105) & (r < 130) & (y > 16.5)
    new = np.concatenate([m[~out], wc.matrices([(n, *q) for n, _, run in R for q in run])])
    if write:
        new.astype("<f4").tofile(path)
        new.astype("<f4").tofile(os.path.join(wc.ASSETS, FILE.replace("seats_seat_mcg_", "legs_seat_mcg_pan_")))    # each chair's pan stands where the chair does
    print("%s: %d chairs out, %d in, %d in all%s" % (FILE, out.sum(), len(new) - (~out).sum(), len(new), " written" if write else ""))
    made = wc.rails(R)
    for k in (6, 7):
        path = os.path.join(wc.ASSETS, "seat_rails_%d.bin" % k); old = np.fromfile(path, "<f4").reshape(-1, 27); p = old.reshape(-1, 3, 9)
        pb, pr = polar(p[..., 0], -p[..., 2]); py = p[..., 1]
        gone = (left(pb, py - 0.2) & (pb < JOIN + 0.03) & (pr > 105) & (pr < 130) & (py > 16.6)).all(1)
        rows = np.concatenate([old[~gone], made.get(k, np.zeros((0, 27), "<f4"))])
        if write: rows.astype("<f4").tofile(path)
        print("rail %d: %d triangles out, %d in%s" % (k, gone.sum(), len(rows) - (~gone).sum(), " written" if write else ""))


if __name__ == "__main__":
    main()
