"""The chairs under the Punt Road end's screen (model/punt_end.py): its top deck, and the deck below, which ends on the same line.

Run it after a change to model/punt_end.py, once per set of files, then publish the files it changed:

    python tools/grounds/mcg/punt_chairs.py [--write]

The top deck's old chairs from the Olympic Stand's last stair to the Shane Warne Stand come out and the new rows' go in. The
deck below's come down by punt_end.STEP on to the Olympic Stand's line, those past the end wall come out, and each row runs on
to the wall. MCG_ASSETS: another folder, for a trial. Format as in warne_chairs.py.
"""
import math
import os
import sys

import numpy as np

import warne_chairs as wc
sys.path.insert(0, os.path.join(wc.HERE, "model"))
import punt_end as pe  # noqa: E402

PITCH, U = 0.492, 0.49      # between chairs; a chair's middle behind its row's front edge
SIDE = 0.33                 # the end chair's middle from a wall or a stair's edge
TOP_FILE, LOW_FILE = "seats_seat_mcg_po_l3.bin", "seats_seat_mcg_po_l2.bin"
OLY_LAST = 53.5             # the Olympic Stand's own chairs end here, at its last stair


def chair(name, j, e, d):
    dl = 0.02; a, b = (pe.P(x, pe.lap(x, d), 0) for x in (e - dl, e + dl)); t = b - a     # square to the row, which bends a little by the join
    p = pe.P(e, pe.lap(e, d), pe.z(j)); return float(p[0]), float(p[1]), float(p[2]), math.degrees(math.atan2(-t[1], t[0])) % 360, math.degrees(math.atan2(p[0], p[1])) % 360


def spans(j, last):
    """the clear widths of row j, between its stairs, entrances and walls; last: where the Olympic Stand's own chairs of that row end"""
    H = pe.halls(); h = pe.AW / 2; d = pe.back(j) + U; right = pe.END - pe.WALL - 1.10; e0 = pe.at_b(pe.JOIN, d) + 0.02
    if j >= pe.N: return [(e0, pe.SIDE - 0.14)]
    if j < pe.LAND: cut = [(c - h, c + h) for c in pe.AISLES]; a = last
    elif j == pe.LAND: cut = [(-99, H[0][3][1] + 0.05), (H[1][3][0] - 0.05, H[1][3][1] + 0.05)]; a = e0
    elif j < pe.LID: cut = [(-99, H[0][2][1] + 0.02), (H[1][2][0] - 0.02, H[1][2][1] + 0.02)]; a = e0
    else: cut = [(-99, H[0][1][0]), (H[0][1][1], H[0][2][1] + 0.02), (H[1][2][0] - 0.02, H[1][1][0]), (H[1][1][1], H[1][2][1] + 0.02)]; a = e0
    return pe.split(a, right, cut)


def top(old):
    """[(name, row, run)] of the top deck"""
    b = np.degrees(np.arctan2(old[:, 0, 3], -old[:, 2, 3])) % 360; y = old[:, 1, 3] - wc.SEAT; out = []
    for j in range(pe.TOP):
        own = b[(b > 50) & (b < OLY_LAST + 0.1) & (np.abs(y - pe.z(j)) < 0.05)]; d = pe.back(j) + U; last = pe.at_b(own.max(), d) + PITCH - SIDE if j < pe.LAND and len(own) else -99
        for k, (e0, e1) in enumerate(spans(j, last)):
            n = int((e1 - e0 - 2 * SIDE) / PITCH + 0.35)
            if n < 1: continue
            es = np.linspace(e0 + SIDE, e1 - SIDE, n + 1); out.append(("pon", j, [chair("pon", j, e, d) for e in es]))
    return out


def low(m):
    """the deck below: (chairs kept and moved down, runs added to the wall)"""
    x, n, y = m[:, 0, 3], -m[:, 2, 3], m[:, 1, 3]; b = np.degrees(np.arctan2(x, n)) % 360; r = np.hypot(x, n); e = x * pe._c - n * pe._s
    mine = (b > pe.JOIN) & (b < pe.WARNE) & (r > 98) & (r < 115) & (y > 4.3) & (y < 9.5); keep = ~mine | (e < pe.END - SIDE + 0.03); m = m.copy(); m[mine, 1, 3] -= pe.STEP; add = []
    for h in np.unique(m[mine & keep, 1, 3].round(2)):
        k = np.where(mine & keep & (np.abs(m[:, 1, 3] - h) < 0.012))[0]; k = k[np.argsort(e[k])]
        if len(k) < 3: continue
        p, q = m[k[-2], :, 3].astype(float), m[k[-1], :, 3].astype(float); t = (q - p) / np.linalg.norm(q - p) * PITCH; run = [k[-1]]; c = q
        hd = math.degrees(math.atan2(t[2], t[0])) % 360
        while (c + t)[0] * pe._c + (c + t)[2] * pe._s < pe.END - SIDE + 0.03: c = c + t; run.append(c)
        if len(run) > 1: add.append(("pon", 0, [(float(c[0]), float(-c[2]), float(c[1] - wc.SEAT), hd, math.degrees(math.atan2(c[0], -c[2])) % 360) for c in run[1:]]))
    return m[keep], add


def main():
    write = "--write" in sys.argv; path = lambda f: os.path.join(wc.ASSETS, f); load = lambda f: np.fromfile(path(f), "<f4").reshape(-1, 3, 4)
    m = load(TOP_FILE); b, r, y = np.degrees(np.arctan2(m[:, 0, 3], -m[:, 2, 3])) % 360, np.hypot(m[:, 0, 3], m[:, 2, 3]), m[:, 1, 3]
    out = (b > 54.26) & (b < pe.WARNE) & (r > 108) & (r < 126) & (y > 13.4) & (y < 30); keep = m[~out]; T = top(keep); new = np.concatenate([keep, wc.matrices([(n, *q) for n, _, run in T for q in run])])
    if write: new.astype("<f4").tofile(path(TOP_FILE))
    print("%s: %d chairs out, %d in, %d in all" % (TOP_FILE, out.sum(), len(new) - len(keep), len(new)))
    m = load(LOW_FILE); keep, add = low(m); new = np.concatenate([keep, wc.matrices([(n, *q) for n, _, run in add for q in run])])
    if write: new.astype("<f4").tofile(path(LOW_FILE))
    print("%s: %d chairs out, %d in, %d in all" % (LOW_FILE, len(m) - len(keep), len(new) - len(keep), len(new)))
    f = "seat_rails_1.bin"; a = np.fromfile(path(f), "<f4").reshape(-1, 27).copy(); p = a.reshape(-1, 3, 9); b, r, y = np.degrees(np.arctan2(p[..., 0], -p[..., 2])) % 360, np.hypot(p[..., 0], p[..., 2]), p[..., 1]
    gone = ((b > 53.7) & (b < pe.WARNE) & (r > 108) & (r < 126) & (y > 13.2) & (y < 30)).all(1); lowr = ((b > pe.JOIN) & (b < pe.WARNE) & (r > 98) & (r < 115) & (y > 4.1) & (y < 9)).all(1)
    p[lowr, :, 1] -= pe.STEP; e = p[..., 0] * pe._c + p[..., 2] * pe._s; gone |= lowr & (e > pe.END - 0.12).any(1); made = wc.rails(T + add); assert set(made) <= {1}, set(made)
    rows = np.concatenate([a[~gone], made[1]])
    if write: rows.astype("<f4").tofile(path(f))
    print("%s: %d triangles out, %d moved down, %d in" % (f, gone.sum(), lowr.sum(), len(made[1])))


if __name__ == "__main__":
    main()
