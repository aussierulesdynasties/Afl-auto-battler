"""The Northern Stand's cable crown (MCG): grey masts leaning out over the back of the roof, and the net that hangs it.

Shape measured on photos whose cameras were solved: 02 (2016, the north roof from the south seats) with the Members'
photo of Boxing Day 2022 (each mast's tip and foot, within 4 px), 21 (2023, the masts from the ground outside) and the
night photo of the whole crown; every joint set on Google Earth's (22 Dec). At each mast line a node sits at the foot of
the glazed strip, under the roof's gutter (photos 21 and 25). From it:

  mast   a tapering tube up and OUT, its tip 6.8 m past the roof's edge (TOP)
  strut  a thin tube almost level, 12.5 m out
  leg    a tapering tube down and out to the deck behind the stand
  ties   the strut's end to the leg's foot, and a white rod from the mast's tip to the strut's end

The masts work in pairs (PAIRS): between a pair a bar joins the struts' ends and two tubes cross from each node to the
other's foot (one tube only in the two bays of ONE, photo 25); the bays between pairs are open, as are the two the light towers stand in. The roof hangs on the net: from
each tip a cable straight in to the roof, and cables across to the lines three masts along, clamped where they cross.

build.struct_all calls build(); mast_bearings() gives the bearings to the roof's gutter walkways.
"""
import math

import numpy as np

# Mast bearings, degrees from north (model frame), and the masts' top heights (m above the plaza): every mast's tip, joint
# and strut end picked in five Google Earth captures (January 2026) and fitted together, to about 0.3 m; the Members'
# terrace photo (Feb 2023) agrees to a few pixels. 249.4, the city end's last, stands behind the screen's housing:
# Earth's overhead of that corner and the 2019 aerial (photo 25) show it, photo 02 its three tubes running to it.
BS = [249.4, 256.34, 262.56, 268.96, 275.2, 282.01, 288.77, 294.88, 301.31, 307.73, 314.24, 320.44, 326.7, 333.65,
      340.18, 346.88, 353.54, 0.2, 6.81, 13.36, 20, 26.84, 33.31, 39.74, 46.03, 52.14]
TOP = [[249.4, 47.6], [256.34, 49.6], [262.56, 49.7], [268.96, 51.3], [275.2, 52.5], [282.01, 53.7], [288.77, 54.4], [294.88, 55.9],
       [301.31, 56.1], [307.73, 55.9], [314.24, 58.0], [320.44, 58.3], [326.7, 58.4], [333.65, 58.9], [340.18, 58.9], [346.88, 59.0],
       [353.54, 57.6], [0.2, 57.7], [6.81, 56.5], [13.36, 55.4], [20, 54.0], [26.84, 52.8], [33.31, 51.1], [39.74, 49.9],
       [46.03, 48.1], [52.14, 46.4]]
TOP_UP = 0.0        # photos 02, 10, 16 and 2022, each against the roof's own edge in the same picture
TIP_OUT = 6.8       # m past the roof's back edge (Google Earth, 26 masts)
NODE_Z = 33.6       # the joints and the ring tube, just over the wall's concrete beam (Earth 33.2-34.0; the 2023 photo 33.6)
STRUT = (12.5, 0.2)  # its end: m out, m over the joint (Earth, 24 masts)
# The leg's foot: m past the roof's edge (the 2023 photo at four masts, Earth's slope of the legs elsewhere), and the top
# of the model's own deck there (at 249.4 the model has no deck, the real one's grey block, so that leg stands on the plaza)
FOOT = [[249.4, 1.5, 0.0], [256.34, 2.4, 16.6], [262.56, 2.4, 22.3], [268.96, 2.4, 22.3], [275.2, 2.4, 21.1], [282.01, 2.4, 22.3], [288.77, 1.5, 22.3], [294.88, 1.5, 22.3],
        [301.31, 1.5, 22.0], [307.73, 1.5, 22.0], [314.24, 1.5, 23.5], [320.44, 1.1, 23.5], [326.7, 1.1, 23.4], [333.65, 1.1, 23.4], [340.18, 1.1, 23.4], [346.88, 1.1, 23.5],
        [353.54, 1.1, 16.5], [0.2, 2.4, 16.5], [6.81, 2.4, 16.5], [13.36, 2.4, 17.5], [20, 2.2, 22.5], [26.84, 2.2, 22.5], [33.31, 2.2, 20.0], [39.74, 2.2, 20.0],
        [46.03, 2.2, 23.0], [52.14, 2.2, 22.0]]
PAIRS = [(0, 1), (2, 3), (5, 6), (7, 8), (9, 10), (11, 12), (13, 14), (15, 16), (18, 19), (20, 21), (22, 23), (24, 25)]  # 0-8: photo 25; 7-10: 21
ONE = {(2, 3): (2, 3), (5, 6): (6, 5)}  # pairs braced one way only: (node, foot) (photo 25)
STAY_IN = 30.0      # the straight cable lands this far in from the roof's back edge (photo 10: 26-33)
CLAMP = (0.35, 0.7)  # its two clamps, share of the way in from the tip (photo 16: 0.35 at three masts; photo 10)
MAST = [(0.0, 0.6), (0.12, 0.78), (0.45, 0.86), (0.8, 0.68), (0.955, 0.55), (1.0, 0.12)]  # (up its length, diameter)
LEG = [(0.0, 0.5), (0.2, 0.76), (0.55, 0.8), (1.0, 0.5)]
STRUT_D, BAR_D, CROSS_D, TIE_D, ROD_D, STAY_D, CABLE_D, RING_D = 0.6, 0.34, 0.4, 0.14, 0.1, 0.11, 0.06, 0.5
TUBE = [(0.0, 0.32), (0.44, 0.32), (0.45, 0.5), (0.55, 0.5), (0.56, 0.32), (1.0, 0.32)]  # an end bay's tube, its sleeve (10, 02)
MAT, CABLE_MAT, ROD_MAT, DARK_MAT = 'mast_grey', 'mast_grey', 'steel_white', 'steel_dark'  # photos 02, 10, 21: mid grey tubes, one white rod


def mast_bearings():
    """The gutter walkways' lines: every mast but the city end's last, which stands off the roof's end."""
    return list(BS[1:])


def tube(mb, p, q, prof, m, sides=8):
    """A round member from p to q: prof is a list of (fraction along, diameter), or one diameter."""
    p, q = np.array(p, float), np.array(q, float); d = q - p; d /= np.linalg.norm(d)
    a = np.cross(d, [0, 0, 1.0] if abs(d[2]) < 0.95 else [1.0, 0, 0]); a /= np.linalg.norm(a); b = np.cross(d, a)
    prof = prof if isinstance(prof, list) else [(0.0, prof), (1.0, prof)]
    ang = [2 * math.pi * k / sides for k in range(sides)]
    rings = [[p + (q - p) * t + (a * math.cos(w) + b * math.sin(w)) * dia / 2 for w in ang] for t, dia in prof]
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(sides):
            j = (k + 1) % sides; mb.face([r0[k], r0[j], r1[j], r1[k]], m)
    mb.face(rings[0][::-1], m); mb.face(rings[-1], m)


def build(MB, D, periodic, pol, zroof, col):
    import north_wall
    ro = lambda b: (north_wall.edge(b),); top = periodic(sorted(TOP))   # the roof's measured back edge
    P3 = lambda b, r, z: np.array((*pol(b, r), z))
    mm = MB('masts'); T = lambda p, q, dia, m=MAT, n=8: tube(mm, p, q, dia, m, n)
    node, tip, strut, foot = [], [], [], []
    for b, (fb, fo, fz) in zip(BS, FOOT):
        assert abs(b - fb) < 1e-6
        o = ro(b)[0]; zn = NODE_Z
        node.append(P3(b, o, zn)); tip.append(P3(b, o + TIP_OUT, top(b)[0] + TOP_UP))
        strut.append(P3(b, o + STRUT[0], zn + STRUT[1])); foot.append(P3(b, o + fo, fz - 0.05))
        T(node[-1], tip[-1], MAST, MAT, 10); T(foot[-1], node[-1], LEG, MAT, 10); T(node[-1], strut[-1], STRUT_D)
        T(strut[-1], foot[-1], TIE_D, MAT, 5); T(tip[-1], strut[-1], ROD_D, ROD_MAT, 5)
    n = len(BS)
    for i in range(n - 1):  # the ring under the roof's edge, node to node
        T(node[i], node[i + 1], RING_D)
    for i, j in PAIRS:
        T(strut[i], strut[j], BAR_D, MAT, 6)
        for p, q in ((i, j), (j, i)):
            if ONE.get((i, j), (p, q)) == (p, q): T(node[p], foot[q], CROSS_D, MAT, 6)
        T(strut[i], node[j], CABLE_D, CABLE_MAT, 4); T(strut[j], node[i], CABLE_D, CABLE_MAT, 4)
    # the net (photos 10, 16): a straight stay from each tip to the roof with two clamps on it, and thin cables each way
    # along: a tip to the next stay's upper clamp, on to the lower clamp of the one after, then down to the roof
    land = [P3(b, ro(b)[0] - STAY_IN, zroof(b, ro(b)[0] - STAY_IN) + 0.15) for b in BS]
    cl = [[tip[i] + (land[i] - tip[i]) * t for t in CLAMP] for i in range(n)]
    for i in range(n):
        T(tip[i], land[i], STAY_D, ROD_MAT, 5)
        for g in (-1, 1):
            way = [tip[i]] + [c for k, c in ((i + g, 0), (i + 2 * g, 1)) if 0 <= k < n for c in (cl[k][c],)]
            if 0 <= i + 3 * g < n: way.append(land[i + 3 * g])
            for p, q in zip(way, way[1:]): T(p, q, CABLE_D, CABLE_MAT, 4)
        along = np.array((*pol(BS[i] + 90, 1.0), 0.0)); d = (land[i] - tip[i]) / np.linalg.norm(land[i] - tip[i])
        for c in cl[i]:   # a clamp: a dark cross where the cables meet
            for g in (-1, 1): mm.beam(c - along * 0.42 - d * 0.3 * g, c + along * 0.42 + d * 0.3 * g, 0.12, 0.12, DARK_MAT)
        for g in (-1, 1): mm.beam(tip[i] - [0, 0, 0.1], tip[i] + along * 0.6 * g - [0, 0, 0.45], 0.14, 0.14, MAT)   # the tip's two lugs
    for i, j in ((0, 1), (n - 2, n - 1)):   # the end bays: three tubes hold the last two masts and their stays apart
        for p, q in ((tip[i], tip[j]), (cl[i][0], cl[j][0]), (cl[i][1], cl[j][1])): T(p, q, TUBE, MAT, 8)
    mm.build(col)
    print('roof_truss: %d masts, %d pairs' % (n, len(PAIRS)))
