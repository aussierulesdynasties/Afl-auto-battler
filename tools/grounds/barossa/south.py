"""Barossa Park south of the clubrooms, in plan: the terraces' rows, the two stairs beside them, the open deck's corner, the pavilion, the garden and the
shed. Read off the builder's drone photos 2 and 8 (cameras solved on the clubrooms), so it stands in the clubrooms' own frame (u north along the
building, v east to the oval); the garden and the pavilion's length checked on the Esri aerial. Used by polish.py and south_end.py."""
import numpy as np, shapely
from shapely.geometry import LineString, Point, Polygon
from plan import club
O_ = np.array(club(0, 0)); U_ = np.array(club(1, 0)) - O_; W_ = np.array(club(0, 1)) - O_
xz = lambda q: (lambda w: (w[0], -w[1]))(club(*q)); uv = lambda q: (lambda d: np.array([d @ U_, d @ W_]))(np.array([q[0], -q[1]]) - O_)
# ---- the rows: curves at a distance d behind the front wall's face; heights
FC = np.polyfit(*np.array([(-34.55, 30.7), (-29.4, 29.05), (-23.1, 26.92), (-17.7, 24.85)]).T, 2); us = np.linspace(-47, -8, 79); fv = np.polyval(FC, us); fm = np.polyval(np.polyder(FC), us); FN = np.c_[fm, -np.ones_like(fm)] / np.sqrt(1 + fm ** 2)[:, None]
row = lambda d: LineString(np.c_[us, fv] + FN * d)
G, PL, W1, TOP = .25, .67, 1.17, 4.4      # concourse, the stairs' landings, the lowest terrace, the top
D0, TR, N = 2.65, 1.27, 6; RISE = (TOP - W1) / N; DI = [D0 + TR * i for i in range(N)]; DT = DI[-1] + .6      # six risers; the top's edge band
def line(a, c, lo=-.6, hi=1.6): a, c = np.array(a, float), np.array(c, float); return np.array([a + (c - a) * lo, a + (c - a) * hi])
SE_, NE_, DW = line((-34.1, 30.5), (-36.75, 21.82)), line((-17.55, 24.75), (-19.05, 16.05)), line((-14.55, 23.26), (-15.72, 10.66)); CH = SE_ + [-3.43, 1.08]      # the terraces' two ends, the deck's side wall, the south stair's outer wall
between = lambda a, b: Polygon([*a, *b[::-1]]).buffer(0)
TERR, NST, SST = between(SE_, NE_), between(NE_, DW), between(CH, SE_)
cut = lambda l, d: np.array(LineString(l).intersection(row(d)).coords[0])      # where a row meets an end line
CORNER, DWEND = np.array([-14.55, 23.26]), np.array([-15.72, 10.66])
# ---- the pavilion: a along its front from the south corner, o out to the oval (model's own x, z)
PA, PE, PO, PLEN, PDEP = np.array([-67.7, 35.5]), np.array([-.36, -.933]), np.array([.933, -.36]), 18.9, 9.5
pq = lambda a, o: PA + PE * a + PO * o
NBACK, SBACK, NFRONT = pq(PLEN, -PDEP), pq(0, -PDEP), pq(PLEN, 0)
def edge(wall):
    """The line between the upper level and the concourse, from the clubrooms to the south-west wall's path: along the deck, the stair's head, the terraces' top edge, the bed's top, the pavilion's back."""
    t = [q for q in np.array(row(DT).coords) if TERR.union(NST).union(SST).contains(Point(q))][::-1]; w = [q for q in wall if (q - PA) @ PE < -.05]; s = (np.array(w[0]) - PA) @ PO
    return np.array([xz((21, 6.2)), xz((-15.66, 6.2)), xz(DWEND), xz(cut(DW, DT)), *[xz(q) for q in t], xz(cut(CH, DT)), NBACK, SBACK, pq(-.05, (np.array(w[0]) - PA) @ PO)]), np.array(w)
# ---- the garden behind (photo 2, the ground there 4.8 to 5.3): lawn, bed and its low stone wall, the shed and its stone edge, the pavers
BEDWALL = [(-104.3, -6.3), (-104.8, -4.3), (-105.6, -1.4), (-105.2, 2.2), (-103.6, 6.3), (-100.3, 9.8), (-96.0, 12.2), (-92.2, 13.6)]
LAWN = Polygon([*BEDWALL, (-90.9, 13.2), (-90.6, 11.8), (-90.9, 6.5), (-91.2, 2.7), (-92.0, -1.0), (-94.2, -4.2), (-97.2, -5.9), (-100.6, -6.6)])
BED = Polygon([(-124.6, -8.4), (-121.0, -7.6), (-117.6, -7.0), (-111.5, -6.7), (-107.0, -6.6), *BEDWALL, (-88.6, 15.8), (-86.6, 18.0), (-88.0, 22.0), (-99, 17.2), (-109.5, 5.8), (-122.9, -6.0)]).buffer(0)
STONE = [(-112.1, -8.8), (-104.6, -8.3), (-105.1, -14.4), (-106.0, -22.6)]
LENS = Polygon([(-104.3, -8.9), (-102.4, -8.4), (-101.6, -9.7), (-101.7, -11.4), (-102.6, -13.0), (-103.8, -14.0), (-104.7, -14.4)])
SHED = (-123.0, -21.75, -108.75, -11.55); STRIP = shapely.box(SHED[0], SHED[1] - .2, SHED[2] + 1.25, SHED[3] + 1.35); MULCH = Polygon([(-122.5, -12), (-122.4, -9.9), (-112.1, -8.8), (-104.6, -8.3), (-105.1, -14.4), (-106.0, -22.6), (-109, -22.6), (-109, -12)])
PAVERS = Polygon([(-105.0, -15.2), (-97.2, -11.9), xz(DWEND), *[xz(q) for q in ((-15.66, 6.2), (.2, 6.2), (.2, 1.7), (30, 1.7), (30, -8))], (-104.4, -44)]).buffer(0)
YOUNG = [(-122.2, -6.6), (-114.6, -1.9), (-109.6, -1.2), (-109.7, -4.4), (-121.0, -1.7), (-109.4, 4.1), (-116.2, -5.2), (-103.0, 11.0), (-98.6, 14.4)]; LAWNTREES = [(-95.6, -1.2), (-101.8, -5.0)]
PLAZA = Polygon([(-126.4, -24), (-126.4, -8.8), (-122.9, -6.0), (-109.5, 5.8), (-99, 17.2), (-86, 22.8), (-82, 23), (-80, -20), (-84, -45), (-104.4, -44), (-106.2, -26), (-118, -24)]).buffer(0)
FLAT = Polygon([(-150, -22), (-128, -27), (-81, -47), (-81, 14), (-75.9, 39.1), (-79, 41), (-97, 35), (-115, 20), (-131, 5.6), (-146, -5.6)]).buffer(0)
BUILT = Polygon([xz(q) for q in ((21, 6.2), (-15.66, 6.2), DWEND, cut(DW, DT), cut(NE_, DT), cut(SE_, DT), cut(CH, DT), (-41, 40), (21, 40))]).buffer(0).union(Polygon([pq(-1.5, 0), pq(-1.5, -PDEP - .2), pq(PLEN, -PDEP - .2), pq(PLEN, 0)]))      # the deck, the terraces and the pavilion: level at their edge
def upper(X, Z):
    """The upper level's own height: 4.4 along the deck and the terraces, rising to the garden and the shed."""
    m = np.interp(Z, [-34, -24], [0, 1]); d = shapely.distance(BUILT, shapely.points(X, Z)); e = np.interp(d, [1.5, 5.5, 16, 34], [4.4, 4.8, 5.25, 5.3]); e = np.where(Z > 15, np.minimum(e, np.interp(X, [-105, -92, -88.5], [5.25, 4.8, 4.4])), e); return 4.4 + (np.maximum(e, np.where(X < -122, np.interp(X, [-150, -122], [6.0, 5.3]), 0)) - 4.4) * m
if __name__ == "__main__":
    print("front", FC, "ends", [cut(SE_, d).round(2).tolist() for d in (0, D0, DT)], [cut(NE_, d).round(2).tolist() for d in (0, D0, DT)]); print("cheek", [np.round(xz(cut(CH, d)), 2).tolist() for d in (1, DT)], "pavilion n", NBACK.round(2), NFRONT.round(2), uv(NFRONT).round(2), "s", SBACK.round(2)); print(edge(np.array([(-75.9, 37.4), (-74.3, 39.5), (-71.1, 43.7)]))[0].round(1).tolist())
