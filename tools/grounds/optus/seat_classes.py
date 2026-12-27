"""Optus seat classes, re-dealt over the shipped seat files (positions unchanged; GroundModels.gd paints each file).

  python tools/grounds/optus/seat_classes.py [assets/grounds/optus]

Upper tier (seats_seat_up_dark/pale.bin): the real stadium's seat motif, copied bay by bay. The upper-tier seats are
not a random mix: each bay between two aisles carries a pattern of dark seats in triangles and zig-zags, nearly all
pale in its top 6-9 rows and 40-80% dark near the front. BAYS below are three real bays read seat by seat from a
held-out photo of the empty far upper tier (2 Dec 2022, 11:03, sunny; three overcast photos of other bays confirm the
fade is seat colour, not shadow). Each row is the bay's seats left to right as seen from the oval, top row first;
'#' dark, '.' pale. Two more bays in that photo were not used (one is cut by a suite box, the other lost its top rows).
Source of the grids (only which seats are dark is kept here, not the photo): "Perth Stadium, First Test Australia versus
West Indies, 2 December 2022 02.jpg" by Calistemon, CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0),
https://commons.wikimedia.org/wiki/File:Perth_Stadium,_First_Test_Australia_versus_West_Indies,_2_December_2022_02.jpg
Dealing: the game's upper seats are grouped by their positions into block rows (seats under 0.65 m apart at one
height) and blocks (block rows stacked over each other). Each block takes one real bay, B1, B2, B4 in turn around the
ground. A seat's row is counted from the tier's local back row (0.76 m per row); its place in the row is its order
left to right, stretched to the real row's length. Game rows past the real bay's last row (the deeper west half of the
tier) repeat its front 5 rows: a deep stretch seen in another photo (21 Jan, near-right tier) stays 73-75% dark down
to its front rail, and the repeat gives about 70%.
Lower tier (seats_seat_lo_blue/tan.bin -> seats_seat_lo_grey.bin): written out here as one class. finish.py then deals
it into grey and tan row by row, the share of each counted in three blocks of photo 2a (the pale tan seats are real: they stay
tan in the shade and, in photo 04, under the lights).
"""
import os, sys, numpy as np
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

D = sys.argv[1] if len(sys.argv) > 1 else 'assets/grounds/optus'
BAYS = {
    'B1': """
...........................
.....###.........#........
....#.##..................
..................##......
.......####..............
.........................
#....#..............#....
...#....................
......#.......#........#
.#......#####...#....#.#
.#....##....#.#...#.####
####........#...##..###
##..#..#......####..###
###.......###.....#.###
###.#..##..#.##.##.###
##....##....#.#.######
##..#.########.....###
######.#..####.....###
###.##########...####""",
    'B2': """
....###...................
...#.##..................#
..........................
..........................
..........................
................#.........
........#.....##.#.#......
..#..##.#.......#...#.....
.#....#.#.#...#..#..#.#..#
.#.......##....##...#.#..#
.....#.####....##...#.#.#
.....#.##.#######...###.#
####.#...#..####.##..#...
####.##.#########.##..###
####.##..########.#.#####
###..##...##.############
####.##.##.#####.##.#.###
###...#....#..#.##....###
#####.#.##..#..####...###
########.####.###.#..###.""",
    'B4': """
..........................#
.........................##
#......#........##..#.....#
..#............#....#....##
.....##....#....#.#.#....##
............###.#.##..#..##
###.....#...###...#.#######
#.####.#....####..##.##.###
####.#.####...#.###.####.#
.###.##.....####..##..####
.####.###.#..####.....####
######..##....##.###..####
######...#..#.###.##.#####
##############..####.#####
#..##############.#####...
##.####.###..########..##.
.###.#..##################""",
}
ORDER = ['B1', 'B2', 'B4']
ROW_M = 0.76      # radial step between upper-tier rows (median over the shipped seats)


def load(name):
    p = os.path.join(D, 'seats_%s.bin' % name)
    return np.fromfile(p, '<f4').reshape(-1, 12) if os.path.exists(p) else np.zeros((0, 12), '<f4')


def save(name, rows):
    rows.astype('<f4').tofile(os.path.join(D, 'seats_%s.bin' % name))


def groups(n, pairs):
    if not len(pairs):
        return n, np.arange(n)
    return connected_components(coo_matrix((np.ones(len(pairs)), (pairs[:, 0], pairs[:, 1])), (n, n)), directed=False)


def deal(up):
    """Dark (True) or pale for each upper seat, from the real bays."""
    grids = {k: [[c == '#' for c in r] for r in v.strip().split()] for k, v in BAYS.items()}
    P = up[:, [3, 7, 11]].astype(float)                     # x east, y up, z south
    brg = np.degrees(np.arctan2(P[:, 0], -P[:, 2])) % 360   # clockwise from north: left to right seen from the oval
    rad = np.hypot(P[:, 0], P[:, 2])
    pr = np.array(sorted(cKDTree(P).query_pairs(0.65)))
    pr = pr[np.abs(P[pr[:, 0], 1] - P[pr[:, 1], 1]) < 0.15]
    nr, row = groups(len(P), pr)                            # block rows
    mid = np.zeros(nr); lo = np.zeros(nr); hi = np.zeros(nr); ry = np.zeros(nr); rr = np.zeros(nr)
    for c in range(nr):
        i = row == c
        mid[c] = np.degrees(np.angle(np.exp(1j * np.radians(brg[i])).mean())) % 360
        d = (brg[i] - mid[c] + 180) % 360 - 180
        lo[c], hi[c], ry[c], rr[c] = d.min(), d.max(), P[i, 1].mean(), rad[i].mean()
    e = []
    for a in range(nr):                                     # block rows stacked over each other -> one block
        for b in range(a + 1, nr):
            if abs(ry[a] - ry[b]) > 0.9 or abs(rr[a] - rr[b]) > 2.0:
                continue
            d = (mid[b] - mid[a] + 180) % 360 - 180
            ov = min(hi[a], d + hi[b]) - max(lo[a], d + lo[b])
            if ov >= 0.5 * min(hi[a] - lo[a], hi[b] - lo[b]):
                e.append((a, b))
    nb, blk = groups(nr, np.array(e))
    size = np.bincount(blk)
    bmid = np.array([np.degrees(np.angle(np.exp(1j * np.radians(mid[blk == b])).mean())) % 360 for b in range(nb)])
    big = np.where(size >= 8)[0]
    big = big[np.argsort(bmid[big])]
    bay = {b: ORDER[n % len(ORDER)] for n, b in enumerate(big)}
    for b in range(nb):                                     # a short block takes its column's bay
        if b not in bay:
            bay[b] = bay[big[np.argmin(np.abs((bmid[big] - bmid[b] + 180) % 360 - 180))]]
    rtop = np.zeros(nr, int)
    for c in range(nr):                                     # rows from the tier's local back row
        near = np.abs((mid - mid[c] + 180) % 360 - 180) < 6
        rtop[c] = int(round((rr[near].max() - rr[c]) / ROW_M))
    dark = np.zeros(len(P), bool)
    for c in range(nr):
        i = np.where(row == c)[0]
        d = (brg[i] - mid[c] + 180) % 360 - 180
        i = i[np.argsort(d)]
        g = grids[bay[blk[c]]]
        t = rtop[c] if rtop[c] < len(g) else len(g) - 5 + (rtop[c] - len(g)) % 5
        line = g[t]
        k = np.arange(len(i))
        col = np.round(k * (len(line) - 1) / max(len(i) - 1, 1)).astype(int)
        dark[i] = np.array(line)[col]
    return dark, rtop[row]


if __name__ == '__main__':
    up = np.r_[load('seat_up_dark'), load('seat_up_pale')]
    up = up[np.lexsort((up[:, 11], up[:, 7], up[:, 3]))]   # a fixed seat order (x, y, z), so the deal repeats exactly
    dark, rt = deal(up)
    save('seat_up_dark', up[dark]); save('seat_up_pale', up[~dark])
    lo = np.r_[load('seat_lo_blue'), load('seat_lo_tan')]
    if len(lo):
        save('seat_lo_grey', lo)
        for n in ('seat_lo_blue', 'seat_lo_tan'):
            p = os.path.join(D, 'seats_%s.bin' % n)
            if os.path.exists(p): os.remove(p)
    fade = ' '.join('%d' % round(100 * dark[rt == r].mean()) for r in range(0, rt.max() + 1, 3))
    print('upper %d seats, %d dark (%.1f%%); dark %% every 3rd row from the top: %s; lower %d seats, one class'
          % (len(up), dark.sum(), 100 * dark.mean(), fade, len(lo)))
