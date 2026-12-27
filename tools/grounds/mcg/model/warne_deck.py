"""The Shane Warne Stand's three upper decks (L3, L2b, L2a) as they are since December 2025 (23 Dec 2026).

Every seat was replaced that month, so the shape comes from photos taken since: Ace Seating's straight-on view (December
2025), a long-lens view of 2026, Ace's closer view of the left half; and, for what stands where, Google Earth's straight-down
view of January 2026. The photos' cameras are solved together: the bottom tier's stairs and the light blue deck's stand
where the straight-down view shows them, the boundary boards and the decks' level boards give the heights.

  top deck   29 rows, 0.47 m each, about 0.71 m deep; two steps between each row and the next in the stairs, each with a
             yellow bar; at every stair a doorway in rows 8-13: a landing level with row 9, a flight each side of the mouth,
             a red panel standing on row 13's edge, a rail in front of row 14
  light blue six rows, 0.41 m each, 0.765 deep; its stairs have a half step in every row, a yellow bar on it, and climb to
             the last row; behind that a wall with a sponsor strip between pale posts and dark glass over it, broken at every
             third column or so by a doorway beside a brown column
  navy       eleven rows, 0.29 m each, 0.765 deep; plain grey stairs with half steps, up to the tenth row's floor, level with
             the walk behind the rows (the eleventh row stands a step over it, and stops eight metres short of the city
             end); behind the walk dark glass with seven wide openings, columns in them, and panels by the city end
  fronts     dark LED boards 0.93 m tall, level all the way, a black rail on the low wall behind each (two bars, one on the
             navy tier)

build.bowl_all calls rebuild(mb) once the bowl's rows are drawn: the older rows of all three come out and these go in.
The two lower decks run parallel to the fence, the top one nearly so (it leaves it by two to three metres towards the left
end), right to the city end, and stop there at one straight wall in line with the stair tower's corner, two seats past the
top deck's last stair; the light blue deck's last stair runs up beside the wall. build.slot_walls and slot_join draw that
wall from outline() and floors().

chairs() gives the same rows' chairs (tools/grounds/mcg/warne_chairs.py writes them and the rail under them). No ground-level
photo shows the stand left of bearing 97: its first five stairs are where Google Earth's slanting view has them, set square to
the rows, and the walls there are carried on plain.
"""
import functools
import json
import math
import os

import numpy as np

B0, B1 = 70.25, 235.37
N, T0, R = 29, 14.00, 0.472              # top deck: rows, front row's floor (0 = the bowl's datum), rise
TOP3, BOARD = 14.43, 0.93                # its board's top, every board's height
OUT, IN = 0.03, 0.15                     # a board stands this far out from the rail's line; the low wall's inside face
EDGE3 = 0.59                             # the top deck's first row's edge behind the rail
N2, F2, R2, G2, D2, TOP2 = 6, 8.26, 0.41, 0.765, 21.3, 8.81   # light blue: rows, front row's floor, rise, depth, first edge behind the fence, board's top
WALL2, SOFFIT = 26.4, TOP3 - BOARD       # the wall behind it (from the fence); the top deck's underside
STRIP, FRAME = (11.29, 12.09), 0.10      # sponsor strip: foot and top; the pale line over it
SW, SW2 = 0.93, 1.20                     # stairs' widths
# each stair's bearing 9.15 m behind the older front (old3) and its slant to the left as it climbs; None: square to the rows
STAIRS = ((76.85, None), (82.25, None), (87.55, None), (92.90, None), (98.20, None), (104.16, -.062), (109.40, -.055), (114.73, -.080), (120.23, -.082),
          (125.88, -.089), (131.56, -.086), (137.45, -.094), (143.38, -.072), (149.46, -.065), (155.53, -.042), (161.71, -.018), (167.93, -.008), (174.19, .008),
          (180.43, .042), (186.68, .061), (192.89, .084), (199.05, .100), (205.16, .110), (211.19, .124), (217.17, .133), (223.10, .126), (227.51, .105))
# the light blue deck's, 22.1 m behind the fence
STAIRS2 = ((76.15, None), (81.60, None), (86.85, None), (92.20, None), (97.50, None), (102.94, -.099), (108.29, -.083), (113.67, -.089), (119.14, -.101),
           (124.77, -.110), (130.52, -.107), (136.36, -.101), (142.36, -.086), (148.50, -.081), (154.73, -.061), (161.04, -.027), (167.41, -.017), (173.85, .041),
           (180.27, .042), (186.66, .085), (192.98, .071), (199.34, .111), (205.56, .117), (211.70, .121), (217.73, .117), (223.66, .140), (228.81, .103))
# the navy tier's, 21.1 m behind it, slanting as those
STAIRS1 = ((75.70, None), (81.15, None), (86.40, None), (91.75, None), (97.05, None), (102.53, -.099), (107.93, -.083), (113.35, -.089), (118.94, -.101),
           (124.61, -.110), (130.38, -.107), (136.26, -.101), (142.31, -.086), (148.48, -.081), (154.82, -.061), (161.04, -.027), (167.41, -.017), (173.85, .041),
           (180.50, .042), (186.63, .085), (193.02, .071), (199.41, .111), (205.59, .117), (211.73, .121), (217.80, .117), (223.71, .140), (229.48, .103))
END_I = 27                               # the stair beside the city end's wall
LEFT_I = -1                              # the one beside the left end's
LEFT_E, SCREEN = 16.10, 62.075          # the top deck's left end: a line square to the Punt Road end's screen, this far right of its middle, and the way that faces (photos 03 and 10 together:
                                         # one alone can't tell how far off it stands; about 3.5 m between it and the Olympic Stand's end)
SPLIT = (6, 20)                          # navy seats between these two stairs, grey outside them
# breaks in the strip behind the light blue deck, in the third or so column: from, to, where its brown right part starts (0: none)
BREAKS = ((96.87, 98.31, 0), (113.2, 114.6, 113.97), (136.2, 137.5, 136.92), (154.5, 155.7, 155.16), (179.93, 181.43, 180.66), (198.85, 200.30, 199.75))
DARK2 = (227.10, 228.46)                 # and at the city end: a grey panel, a dark room over it, a thin column
L_IN, L_OUT = 8, 14                      # a doorway takes rows 8 to 13
LAND, MOUTH, LID = 9, 9 + 1 / 3, 12.85   # the landing's row, where its flights and the steps down begin; the lid's front
# the navy tier: rows, front row's floor, rise, depth, first edge behind the fence; its board's top; stairs' width
N1, F1, R1, G1, D1, TOP1, SW1 = 11, 3.555, 0.2925, 0.765, 19.58, 4.06, 0.93
WALK = F1 + R1 * 9                       # the walk's floor, level with the tenth row's
ROW11, WALL1, LIP1 = 226.0, 29.5, 2.86   # where the back row stops; the glass behind the walk (from the fence); the front's foot
HEAD1 = TOP2 + 0.5                       # the ceiling over the walk
OPEN1 = ((112.3, 116.1), (124.0, 125.4), (135.35, 140.15), (153.2, 157.3), (166.3, 169.8), (178.55, 183.6), (197.45, 201.3))   # openings in that glass
COLS1 = ((112.5, 112.95), (113.2, 113.8), (136.1, 136.8), (137.3, 137.9), (154.2, 154.9), (155.4, 155.8), (167.65, 167.95), (179.35, 180.1), (180.55, 181.3),
         (198.25, 198.85), (199.1, 199.4))                                                                                      # the columns in them
# by the city end, bearings and paint, how far each stands out: brown panel, dark framed panel, grey pier, dark panel, white post, brown panel
PANELS1 = ((227.04, 227.50, 'g3_soffit', 0.04), (227.56, 228.25, 'vom_wing', 0.04), (228.31, 228.93, 'sw_conc', 0.12), (228.99, 229.44, 'mcc_slab_s', 0.04),
           (232.62, 232.86, 'conc_light', 0.30), (233.77, 235.30, 'mcc_slab_s', 0.04))
END = ((233.75, 120.9), (235.37, 100.0))  # the wall's line at the city end (build.SLOT's L): bearing and radius of two points on it
LAST = 1.63                              # the top deck's last stair, from that line to its middle (m)
END_H = 1.0                              # the wall over the rows (build.END_PARAPET)

# the older rows' lines, by which they are found and taken out, and the back wall, which stays: bearing, top deck's rail, back wall, light blue deck's rail (m)
LINES = """
70.25 113.87 131.60 110.53, 71 113.91 131.60 110.61, 72 113.98 131.67 110.69, 73 114.06 131.75 110.76, 74 114.14 131.82 110.83,
75 114.21 131.90 110.91, 76 114.28 131.97 110.98, 77 114.36 132.05 111.06, 78 114.44 132.14 111.14, 79 114.53 132.22 111.23,
80 114.61 132.31 111.31, 81 114.70 132.39 111.40, 82 114.78 132.46 111.48, 83 114.84 132.52 111.54, 84 114.89 132.57 111.59,
85 114.95 132.63 111.65, 86 115.01 132.69 111.71, 87 115.05 132.70 111.75, 88 115.05 132.70 111.75, 89 115.06 132.71 111.75,
90 115.06 132.71 111.76, 91 115.06 132.71 111.76, 92 115.03 132.71 111.73, 93 114.95 132.64 111.65, 94 114.88 132.56 111.58,
95 114.80 132.49 111.50, 96 114.72 132.41 111.42, 97 114.62 132.33 111.32, 98 114.48 132.20 111.18, 99 114.33 132.05 111.03,
100 114.19 131.91 110.89, 101 114.05 131.77 110.75, 102 113.91 131.62 110.61, 103 113.78 131.49 110.48, 104 113.64 131.36 110.34,
105 113.52 131.23 110.22, 106 113.38 131.10 110.08, 107 113.25 130.97 109.95, 108 113.05 130.80 109.75, 109 112.84 130.59 109.54,
110 112.63 130.38 109.33, 111 112.42 130.18 109.12, 112 112.21 129.97 108.91, 113 111.93 129.72 108.63, 114 111.65 129.44 108.35,
115 111.37 129.16 108.07, 116 111.09 128.88 107.79, 117 110.81 128.60 107.51, 118 110.60 128.35 107.30, 119 110.41 128.15 107.11,
120 110.21 127.96 106.91, 121 110.02 127.76 106.72, 122 109.82 127.57 106.52, 123 109.63 127.38 106.33, 124 109.40 127.16 106.10,
125 109.16 126.93 105.86, 126 108.93 126.70 105.63, 127 108.70 126.47 105.40, 128 108.47 126.23 105.17, 129 108.21 126.00 104.91,
130 107.92 125.72 104.62, 131 107.62 125.42 104.32, 132 107.32 125.12 104.02, 133 107.03 124.83 103.73, 134 106.73 124.53 103.43,
135 106.45 124.23 103.15, 136 106.19 123.97 102.89, 137 105.94 123.72 102.64, 138 105.68 123.46 102.38, 139 105.42 123.20 102.12,
140 105.17 122.94 101.87, 141 104.92 122.69 101.62, 142 104.74 122.48 101.44, 143 104.55 122.30 101.25, 144 104.37 122.11 101.07,
145 104.19 121.93 100.89, 146 104.01 121.75 100.71, 147 103.83 121.57 100.53, 148 103.66 121.39 100.36, 149 103.50 121.23 100.20,
150 103.34 121.07 100.04, 151 103.18 120.91 99.88, 152 103.02 120.75 99.72, 153 102.86 120.59 99.56, 154 102.70 120.43 99.40,
155 102.61 120.31 99.31, 156 102.51 120.21 99.21, 157 102.42 120.11 99.12, 158 102.32 120.02 99.02, 159 102.23 119.93 98.93,
160 102.13 119.83 98.83, 161 102.06 119.74 98.76, 162 102.01 119.68 98.71, 163 101.95 119.63 98.65, 164 101.90 119.58 98.60,
165 101.84 119.52 98.54, 166 101.79 119.47 98.49, 167 101.74 119.41 98.44, 168 101.72 119.37 98.42, 169 101.72 119.38 98.42,
170 101.73 119.38 98.43, 171 101.73 119.38 98.43, 172 101.73 119.39 98.43, 173 101.74 119.39 98.44, 174 101.74 119.39 98.44,
175 101.72 119.38 98.42, 176 101.69 119.36 98.39, 177 101.66 119.33 98.36, 178 101.64 119.20 98.34, 179 101.61 119.16 98.31,
180 101.58 119.22 98.28, 181 101.56 119.22 98.26, 182 101.59 119.25 98.29, 183 101.61 119.27 98.31, 184 101.63 119.29 98.33,
185 101.65 119.31 98.35, 186 101.68 119.34 98.38, 187 101.70 119.36 98.40, 188 101.72 119.39 98.42, 189 101.76 119.42 98.46,
190 101.79 119.45 98.49, 191 101.82 119.48 98.52, 192 101.85 119.52 98.55, 193 101.88 119.55 98.58, 194 101.87 119.58 98.57,
195 101.90 119.70 98.60, 196 101.98 119.83 98.68, 197 102.06 119.95 98.76, 198 102.15 120.08 98.85, 199 102.23 120.20 98.93,
200 102.32 120.27 99.02, 201 102.44 120.38 99.14, 202 102.59 120.53 99.29, 203 102.76 120.70 99.46, 204 102.93 120.87 99.63,
205 103.10 121.04 99.80, 206 103.27 121.21 99.97, 207 103.44 121.38 100.14, 208 103.62 121.55 100.32, 209 103.79 121.72 100.49,
210 103.96 121.89 100.66, 211 104.13 122.06 100.83, 212 104.30 122.24 101.00, 213 104.47 122.41 101.17, 214 104.64 122.58 101.34,
215 104.85 122.81 101.55, 216 105.08 123.04 101.78, 217 105.30 123.27 102.00, 218 105.53 123.50 102.23, 219 105.76 123.72 102.46,
220 105.98 123.95 102.68, 221 106.21 124.16 102.91, 222 106.42 124.38 103.12, 223 106.63 124.59 103.33, 224 106.84 124.75 103.54,
225 107.06 125.06 103.76, 226 107.28 125.28 103.98, 227 107.44 125.44 104.14, 228 107.57 125.57 104.27, 229 107.70 125.70 104.40,
230 107.83 125.83 104.53, 231 107.98 125.98 104.68, 232 108.30 126.30 105.00, 233 108.62 126.57 105.32, 234 108.94 126.88 105.64,
235 109.26 127.20 105.96, 235.37 109.36 127.32 106.06"""

_T = np.array([[float(v) for v in p.split()] for p in LINES.replace('\n', ' ').split(',')])
_B = _T[:, 0]


old3 = lambda b: np.interp(b, _B, _T[:, 1])
back3 = lambda b: np.interp(b, _B, _T[:, 2])
old2 = lambda b: np.interp(b, _B, _T[:, 3])
old1 = lambda b: old3(b) - np.interp(b, (193.0, 199.8), (7.95, 7.65))

_F = np.array(sorted(json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'mcg.json')))['fence']), float)
_G = np.arange(-20.0, 380.0, 0.5); _W = np.hanning(21); _W /= _W.sum()
_S = np.convolve(np.pad(np.interp(_G, np.r_[_F[:, 0] - 360, _F[:, 0], _F[:, 0] + 360], np.tile(_F[:, 1], 3)), 10, 'edge'), _W, 'valid')
fence = lambda b: np.interp(b, _G, _S)          # the boundary boards' front face, its corners smoothed (m from the middle)
lean = lambda b, d=0.0: float((fence(b + 0.5) - fence(b - 0.5)) / math.radians(1.0) / (fence(b) + d))   # tangent of its slant off the round, d metres behind it

# the new decks' lines. The top deck's front leaves the older one's by two to three metres; left of bearing 132 the closer photo of the left half
# has it further back again, by a metre for every ten degrees (three at 103, held from there on: no photo sees it)
rail3 = lambda b: old3(b) - 3.21 + 0.009 * (np.clip(b, 103.0, None) - 190.0) + np.maximum(0.0, 1.95 - 0.104 * (np.clip(b, 103.0, None) - 113.0))
edge3 = lambda b: rail3(b) + EDGE3
rail2 = lambda b: fence(b) + np.interp(b, (110.0, 190.0), (20.03, 20.15))
rail1 = lambda b: fence(b) + 19.13


def xyz(b, r, z): a = math.radians(b); return (r * math.sin(a), r * math.cos(a), z)


_E0, _E1 = (np.array(xyz(*e, 0)[:2]) for e in END); _ED = (_E0 - _E1) / np.linalg.norm(_E0 - _E1); _EN = np.array([-_ED[1], _ED[0]])
if _EN @ np.array([-math.cos(math.radians(END[0][0])), math.sin(math.radians(END[0][0]))]) < 0: _EN = -_EN   # into the stand


def end_b(r, off=0.0):
    """the bearing at radius r of the end wall's line, or of the line off metres into the stand from it"""
    p = _E0 + off * _EN; b = float(p @ _ED); q = p + (math.sqrt(b * b - float(p @ p) + r * r) - b) * _ED
    return math.degrees(math.atan2(q[0], q[1])) % 360


def left_b(r, off=0.0):
    """the bearing at radius r of the top deck's left end, or of the line off metres into the stand from it"""
    return SCREEN + math.degrees(math.asin((LEFT_E + off) / r))


ROWS_END = [True]                        # a point on bearing B0 is a row's end: not while the stairs are drawn, they stand at the end wall already


def left(p):
    """a point of the top deck, drawn from bearing B0 on, on to its left end's own line"""
    if p[2] < 13.3 or p[0] < 0: return p
    b = math.degrees(math.atan2(p[0], p[1])) % 360; r = math.hypot(p[0], p[1])
    if b > 73 or r < 111 or (b > left_b(r) and not (ROWS_END[0] and abs(b - B0) <= 0.015)): return p
    return np.array(xyz(left_b(r), r, p[2]))


def end_r(f):
    """the radius at which the curve f(bearing) meets that line"""
    r = 110.0
    for _ in range(8): r = float(f(end_b(r)))
    return r


class Deck:
    """one deck: r(b, u) and z(b, u), u counted in rows from the front row's edge"""
    def __init__(s, r, z, n): s.r, s.z, s.n = r, z, n

    def slope(s, b, u):   # metres along the curve u for a degree of bearing
        r = s.r(b, u); d = (s.r(b + 0.25, u) - s.r(b - 0.25, u)) / 0.5; return math.hypot(math.radians(1.0) * r, d)

    def deep(s, b): return float(s.r(b, 1) - s.r(b, 0))   # a row's depth


TOP = Deck(lambda b, u: edge3(b) + u * (back3(b) - edge3(b)) / N, lambda b, u: T0 + R * u, N)
LOW = Deck(lambda b, u: fence(b) + D2 + G2 * u, lambda b, u: F2 + R2 * u, N2)
NAVY = Deck(lambda b, u: fence(b) + D1 + G1 * u, lambda b, u: F1 + R1 * u, N1)
WEND = (WALL2 - D2) / G2                 # the wall behind the light blue deck, in its rows


class Stair:
    """a stair's own frame on a deck: u rows back, v metres to the right as the field sees it"""
    def __init__(s, deck, b0, t, r0, i): s.d, s.b0, s.t, s.r0, s.i, s.m = deck, b0, lean(b0, 22.0) if t is None else t, float(r0), i, {}

    def bc(s, u):
        if u in s.m: return s.m[u]
        b = s.b0
        for _ in range(4): r = float(s.d.r(b, u)); b = s.b0 - math.degrees(s.t * (r - s.r0) / r)
        s.m[u] = b; return b

    def b(s, u, v): c = s.bc(u); return c + v / s.d.slope(c, u)

    def p(s, u, v, z): b = s.b(u, v); return xyz(b, float(s.d.r(b, u)), z)

    def n(s, back=1.0):   # level direction up the rows
        a, c = np.array(s.p(0, 0, 0)), np.array(s.p(4, 0, 0)); d = c - a; return d / np.linalg.norm(d) * back

    def side(s): d = s.n(); return np.array([d[1], -d[0], 0.0])


class EndStair(Stair):
    """a stair along the end wall, its middle off metres from it all the way up"""
    def __init__(s, deck, off): Stair.__init__(s, deck, 233.17, 0.0, 110.0, END_I); s.off = off

    def bc(s, u):
        if u not in s.m:
            b = s.b0
            for _ in range(6): b = end_b(float(s.d.r(b, u)), s.off)
            s.m[u] = b
        return s.m[u]


class LeftStair(Stair):
    """a stair along the left end's wall, by the Punt Road end's screen (photo 03): one chair between them on the top deck, none under it"""
    def __init__(s, deck, off): Stair.__init__(s, deck, B0, 0.0, 110.0, LEFT_I); s.off = off

    def bc(s, u): r = float(s.d.r(B0, u)); return left_b(r, s.off) if s.d is TOP else B0 + math.degrees(s.off / r)


def stairs():
    """every stair: the top deck's, the light blue deck's, the navy tier's; then the one by the city end's wall, and the one by the left end's"""
    return ([Stair(TOP, b, t, old3(b) + 9.15, i) for i, (b, t) in enumerate(STAIRS)] + [EndStair(TOP, LAST), LeftStair(TOP, 1.42)],
            [Stair(LOW, b, t, fence(b) + 22.1, i) for i, (b, t) in enumerate(STAIRS2)] + [EndStair(LOW, SW2 / 2), LeftStair(LOW, SW2 / 2 + 0.1)],
            [Stair(NAVY, b, t, fence(b) + 21.1, i) for i, (b, t) in enumerate(STAIRS1)] + [EndStair(NAVY, 0.50), LeftStair(NAVY, 0.60)])


def trim(P, uv):
    """a face less what lies past the end wall's line, and on the top deck's left end's"""
    P = [left(p) for p in P]
    d = [float((np.asarray(p[:2]) - _E0) @ _EN) for p in P]
    if min(d) > -1e-4: return P, uv
    Q, W = [], []
    for i in range(len(P)):
        k = (i + 1) % len(P)
        if d[i] >= 0: Q.append(P[i]); W.append(uv[i] if uv else None)
        if (d[i] < 0) != (d[k] < 0):
            t = d[i] / (d[i] - d[k]); Q.append(P[i] + (P[k] - P[i]) * t); W.append(tuple(np.add(uv[i], np.multiply(np.subtract(uv[k], uv[i]), t))) if uv else None)
    return (Q, W if uv else None) if len(Q) > 2 else (None, None)


class Pen:
    """draws on the bowl's mesh; every small face carries its own picture place in metres, so no step line is painted on it"""
    TILES = {'conc_grey': (6.0, 6.0), 'conc_floor': (6.0, 6.0), 'conc_light': (6.0, 6.0), 'sw_conc': (2.0, 2.0), 'sw_ribbon': (2.0, 1.0)}

    def __init__(s, mb, cut=trim): s.mb, s.cut = mb, cut; s.k = 0

    def q(s, P, m, n, uv=None, fit=False):
        P = [np.asarray(p, float) for p in P]; c = sum(P) / len(P); w = sum(np.cross(P[i] - c, P[(i + 1) % len(P)] - c) for i in range(len(P)))
        if np.linalg.norm(w) < 1e-6: return
        if uv is None and not fit:
            tu, tv = s.TILES.get(m, (2.0, 2.0)); e = P[1] - P[0]; e = e / max(np.linalg.norm(e), 1e-9); f = np.cross(w / np.linalg.norm(w), e)
            uv = [(float((p - P[0]) @ e) / tu, float((p - P[0]) @ f) / tv) for p in P]
        if w @ np.asarray(n, float) < 0: P, uv = P[::-1], (uv[::-1] if uv else None)
        P, uv = s.cut(P, uv)
        if P: s.mb.face([tuple(p) for p in P], m, uv=uv); s.k += 1

    def bar(s, a, b, w, m='mcc_rail_k'):   # a square bar, open ends
        a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; L = np.linalg.norm(d)
        if L < 1e-3: return
        d /= L; x = np.cross(d, (0, 0, 1.0)); x = x / np.linalg.norm(x) if np.linalg.norm(x) > 1e-6 else np.array([1.0, 0, 0]); y = np.cross(x, d); h = w / 2
        C = [(-h, -h), (h, -h), (h, h), (-h, h)]
        for i in range(4):
            (p, q), (r, t) = C[i], C[(i + 1) % 4]; o = x * (p + r) + y * (q + t)
            s.q([a + x * p + y * q, a + x * r + y * t, b + x * r + y * t, b + x * p + y * q], m, o)

    def rail(s, P, tops, w=0.04, posts=(), foot=None):   # bars at each height over the line P, posts from the line up
        for a, b in zip(P, P[1:]):
            for h in tops: s.bar(np.add(a, (0, 0, h)), np.add(b, (0, 0, h)), w)
        for p in posts: s.bar(np.add(p, (0, 0, -(foot or 0))), np.add(p, (0, 0, max(tops))), w)


def pieces(holes):
    """the curve from end to end less its holes [(b0, b1)]"""
    o, a = [], B0
    for h0, h1 in sorted(holes):
        if h0 > a: o.append((a, h0))
        a = max(a, h1)
    if a < B1: o.append((a, B1))
    return o


def band(pen, fa, fb, ha, hb, m, n, fit=True, every=1.0):
    """a strip between two curves, fa(b) and fb(b) -> point, less the holes on each; n(b) -> the way it faces"""
    A, C = pieces(ha), pieces(hb); assert len(A) == len(C), 'band: holes differ'
    for (a0, a1), (c0, c1) in zip(A, C):
        g = [x for x in np.arange(math.ceil(B0), B1, every) if max(a0, c0) + 0.12 < x < min(a1, c1) - 0.12]
        P, Q = [a0] + g + [a1], [c0] + g + [c1]
        for i in range(len(P) - 1): pen.q([fa(P[i]), fa(P[i + 1]), fb(Q[i + 1]), fb(Q[i])], m, n(0.5 * (P[i] + P[i + 1])), fit=fit)


UPW = lambda b: (0, 0, 1.0)
DNW = lambda b: (0, 0, -1.0)
FLD = lambda b: (-math.sin(math.radians(b)), -math.cos(math.radians(b)), 0.0)   # towards the field
AWY = lambda b: (math.sin(math.radians(b)), math.cos(math.radians(b)), 0.0)


def door(i):
    """a top deck doorway's widths at stair i: half the mouth, the walls beside it, each side's flight (metres, yellow bars or not), half the red panel"""
    if i == END_I: return dict(m=0.60, w=0.28, l=(1.20, False), r=(0.0, False), s=0.73)
    if i == END_I - 1: return dict(m=0.68, w=0.31, l=(0.80, True), r=(0.80, False), s=0.76)
    if i == LEFT_I: return dict(m=0.93, w=0.34, l=(0.0, False), r=(0.90, True), s=1.03)   # the end wall stands where its left flight would
    return dict(m=0.93, w=0.34, l=(0.90, True), r=(0.90, True), s=1.03)


def halves(i, j):
    """how far the doorway at stair i keeps row j clear, left and right of the stair: seats, and the row's own floor"""
    D = door(i); a = D['m'] + D['w']; L, Q = a + D['l'][0], a + D['r'][0]
    if not L_IN <= j < L_OUT: return (0.0, 0.0), (0.0, 0.0)
    return (L, Q), ((L, Q) if j < 10 else (a, a) if j < 13 else (0.0, 0.0))


NEW = -1                                 # how many faces were there before these: warne_lower takes none from here on


def rebuild(mb):
    global NEW
    n0 = len(mb.F); gone, outer = clear(mb); NEW = len(mb.F); pen = Pen(mb); k0 = pen.k
    st3, st2, st1 = stairs()
    top_rows(pen, st3)
    ROWS_END[0] = False
    for s in st3: top_stair(pen, s); doorway(pen, s)
    ROWS_END[0] = True
    front(pen, rail3, TOP3, T0, IN, (0.40, 0.23))
    k1 = pen.k; low_rows(pen, st2)
    for s in st2: low_stair(pen, s)
    front(pen, rail2, TOP2, F2, 0.42, (0.45, 0.23)); low_wall(pen, st2); under(pen); left_end(pen); right_end(pen); back_wall(pen, outer)
    k2 = pen.k; navy_rows(pen, st1); navy_front(pen); navy_wall(pen)
    print('WARNE_DECK: %d old faces out of %d taken away, %d drawn on the top deck, %d on the light blue deck, %d on the navy tier' % (gone, n0, k1 - k0, k2 - k1, pen.k - k2))
    return [(float(b), float(rail3(b)) - OUT, TOP3 - BOARD, TOP3) for b in _B]


# ---- what goes
TOP_M = {'tread_dark', 'tread_dark_riser', 'sw_tread', 'sw_tread_riser', 'tread_light', 'tread_light_riser', 'conc_grey', 'conc_floor', 'conc_light',
         'mcc_bx_gl', 'mcc_rail_k', 'tier_rail', 'walk_dark', 'sw_conc', 'aisle_light', 'aisle_dark', 'sw_recess_lo', 'sw_balus', 'pon_fascia',
         'vom_wing', 'vom_end', 'sw_fascia3'}
LOW_M = {'tread_dark', 'tread_dark_riser', 'sw_tread2', 'sw_tread2_riser', 'conc_grey', 'conc_floor', 'conc_light', 'mcc_bx_gl', 'mcc_rail_k', 'tier_rail',
         'sw_board', 'sw_box', 'aisle_dark', 'aisle_light', 'sw_conc'}
NAVY_M = {'sw_tread2', 'sw_tread2_riser', 'tread_dark', 'tread_dark_riser', 'aisle_dark', 'aisle_light', 'conc_grey', 'conc_floor', 'conc_light', 'tier_rail',
          'sw_fascia', 'sw_ribbon', 'sw_recess', 'sw_recess_glz', 'sw_recess_lo'}   # not the lower deck's own ceiling and back wall under it
BAY = 228.6    # from here to the end the older deck had a walk at its back and a lamp wall (photo R2's three white discs: windows, not lamps)


def clear(mb):
    gone, outer = set(), []
    for i, (f, m) in enumerate(zip(mb.F, mb.M)):
        P = np.array([mb.V[j] for j in f]); z0, z1 = P[:, 2].min(), P[:, 2].max()
        if z1 < 3.05 or z0 > 31.2: continue
        b = np.degrees(np.arctan2(P[:, 0], P[:, 1])) % 360
        if b.min() < B0 - 0.01 or b.max() > B1 + 0.01: continue
        e = (P[:, :2] - _E0) @ _EN
        if e.min() > -0.23 and e.max() < 0.004: continue   # the end wall: build.slot_join drew it from the new rows
        r = np.hypot(P[:, 0], P[:, 1]); a, c, d, n = r - old3(b) - IN, r - back3(b), r - old2(b), r - old1(b)
        # the navy tier, all up to the wall behind its walk and what stood over that; at the left end the wall between it and the older rows stays
        if m in NAVY_M and z0 > 3.05 and z1 < 13.9 and n.min() > -0.40 and n.max() < 11.6 and b.max() > B0 + 0.05: gone.add(i); continue
        if z1 < 8.0: continue
        if m == 'globe_lamp': gone.add(i); continue
        if m in TOP_M and z0 > 13.2 and z1 < 28.75 and a.min() > -0.40 and c.max() < 0.04:
            if m in ('conc_grey', 'conc_light', 'conc_floor') and c.max() > -0.5 and b.min() < BAY: continue   # the outside wall's bands
            gone.add(i); continue
        if m == 'tread_dark' and z0 > 27.3 and z1 < 27.7 and c.min() > -1.8 and c.max() < 0.45: gone.add(i); continue   # the older walk behind the top row: a piece by the race lay past the wall's line and through two chairs
        if np.abs(c).max() < 0.32 and z0 > 25.9 and m == 'sw_soffit': gone.add(i); continue   # the back wall's inside: back_wall() draws it
        if np.abs(c).max() < 0.60 and z1 > 28.3 and z1 - z0 > 1.0 and m == 'glass': outer += [(float(x), float(y)) for x, y in zip(b, r)]   # its outside
        if b.min() > BAY and np.abs(c).max() < 0.32 and z0 > 27.3 and m in ('conc_grey', 'tread_dark_riser'): gone.add(i); continue
        if m in LOW_M and z0 > 7.95 and z1 < 13.9 and d.min() > -0.20 and d.max() < 6.6: gone.add(i); continue
    keep = [i for i in range(len(mb.F)) if i not in gone]
    mb.F, mb.M, mb.UV = [mb.F[i] for i in keep], [mb.M[i] for i in keep], [mb.UV[i] for i in keep]
    return len(gone), sorted(outer)


# ---- the top deck
def top_rows(pen, sts):
    for j in range(N):
        z = T0 + R * j; H = [(s, halves(s.i, j)[1]) for s in sts]; H = [(s, h) for s, h in H if h[0] > 0]
        ha = [(s.b(j, -h[0]), s.b(j, h[1])) for s, h in H]; hb = [(s.b(j + 1, -h[0]), s.b(j + 1, h[1])) for s, h in H]
        band(pen, lambda b: xyz(b, float(TOP.r(b, j) if j else rail3(b) + IN), z), lambda b: xyz(b, float(TOP.r(b, j + 1)), z), ha, hb, 'tread_dark', UPW)
        if j == 13:   # its riser stops under each lid
            ha = [(s.b(13, -(door(s.i)['m'] + door(s.i)['w'])), s.b(13, door(s.i)['m'] + door(s.i)['w'])) for s in sts]
        if j: band(pen, lambda b: xyz(b, float(TOP.r(b, j)), z - R), lambda b: xyz(b, float(TOP.r(b, j)), z), ha, ha, 'tread_dark_riser', FLD)


def flight(pen, s, zf, js, v0, v1, n, yellow):
    """a stair on the rows: n risers to a row, the last on the row's own edge, plain; the steps before it with a yellow bar"""
    nb, sd, P = s.n(-1.0), s.side(), s.p
    for j in js:
        a = zf(j - 1); r = (zf(j) - a) / n
        for i in range(1, n):
            u, w, lo, hi = j - 1 + i / n, j - 1 + (i + 1) / n, a + (i - 1) * r, a + i * r
            pen.q([P(u, v0, lo), P(u, v1, lo), P(u, v1, hi), P(u, v0, hi)], 'sw_aisle_nose' if yellow else 'conc_grey', nb, uv=[(0, 0), (1, 0), (1, 1), (0, 1)] if yellow else None)
            pen.q([P(u, v0, hi), P(u, v1, hi), P(w, v1, hi), P(w, v0, hi)], 'conc_floor', (0, 0, 1.0))
            for v, g in ((v0, -1), (v1, 1)): pen.q([P(u, v, lo), P(j, v, lo), P(j, v, hi), P(u, v, hi)], 'conc_grey', sd * g)
        e = nudge(s, j); pen.q([P(e, v0, zf(j) - r), P(e, v1, zf(j) - r), P(e, v1, zf(j)), P(e, v0, zf(j))], 'conc_grey', nb)   # a hair in front of the row's own face


def nudge(s, u): return u - 0.012 / s.d.deep(s.b0)


def top_stair(pen, s):
    z = lambda u: T0 + R * u; h = SW / 2; nb, sd, up, P, yl = s.n(-1.0), s.side(), (0, 0, 1.0), s.p, s.i != END_I
    flight(pen, s, z, list(range(1, 8)) + list(range(14, N)), -h, h, 3, yl)
    K = [7 + k / 3 for k in range(1, 7)]   # rows 8 and 9 of the climb lie in the landing's cut
    for k, u in enumerate(K):
        lo, hi, w = z(u - 1 / 3), z(u), u + 1 / 3; y = yl and (k + 1) % 3
        pen.q([P(u, -h, lo), P(u, h, lo), P(u, h, hi), P(u, -h, hi)], 'sw_aisle_nose' if y else 'conc_grey', nb, uv=[(0, 0), (1, 0), (1, 1), (0, 1)] if y else None)
        pen.q([P(u, -h, hi), P(u, h, hi), P(w, h, hi), P(w, -h, hi)], 'conc_floor', up)
        for g in (-1, 1):
            if u < 7.99: pen.q([P(u, g * h, lo), P(8, g * h, lo), P(8, g * h, hi), P(u, g * h, hi)], 'conc_grey', sd * g)
            elif u < 8.99: pen.q([P(u, g * h, hi), P(w, g * h, hi), P(w, g * h, z(LAND)), P(u, g * h, z(LAND))], 'conc_grey', sd * -g)
    # a black hoop beside each row's step, on the right
    v = h + 0.05
    for j in list(range(1, 8)) + list(range(15, N)):
        a, b = P(j - 0.30, v, z(j - 1)), P(j + 0.35, v, z(j)); t = z(j) + 0.80
        pen.bar(a, (a[0], a[1], t), 0.035); pen.bar(b, (b[0], b[1], t), 0.035); pen.bar((a[0], a[1], t), (b[0], b[1], t), 0.035)


def doorway(pen, s):
    z = lambda u: T0 + R * u; D = door(s.i); P = s.p; nb, sd, up = s.n(-1.0), s.side(), (0, 0, 1.0); nf = -nb; g3 = s.d.deep(s.b0)
    h = SW / 2; m, w = D['m'], D['w']; a = m + w; KB, KT = 0.10, 0.11 / g3; (L, Q), _ = halves(s.i, 8); zl = z(LAND)
    for g, X in ((-1, L), (1, Q)):   # the landing either side of the stair's cut
        i, o = g * h, g * X
        if X <= h + 0.05: continue
        pen.q([P(8, i, z(7)), P(8, o, z(7)), P(8, o, zl + KB), P(8, i, zl + KB)], 'conc_light', nb)          # its front, over row 7's seats
        pen.q([P(8, i, zl + KB), P(8, o, zl + KB), P(8 + KT, o, zl + KB), P(8 + KT, i, zl + KB)], 'conc_light', up)
        pen.q([P(8 + KT, i, zl), P(8 + KT, o, zl), P(8 + KT, o, zl + KB), P(8 + KT, i, zl + KB)], 'conc_light', nf)
        pen.q([P(8 + KT, i, zl), P(8 + KT, o, zl), P(MOUTH, o, zl), P(MOUTH, i, zl)], 'conc_floor', up)
        pen.q([P(8, o, z(8)), P(9, o, z(8)), P(9, o, zl), P(8, o, zl)], 'conc_grey', sd * g)
        for v, f in ((i, -g), (o, g)): pen.q([P(8, v, zl), P(8 + KT, v, zl), P(8 + KT, v, zl + KB), P(8, v, zl + KB)], 'conc_light', sd * f)
        k = max(1, round((X - h) / 0.9)); vs = [g * (h + 0.05 + (X - h - 0.08) * e / k) for e in range(k + 1)]; line = [P(8 + KT / 2, v, zl + KB) for v in vs]
        pen.rail([line[0], line[-1]], (0.97, 0.72, 0.48, 0.24), posts=line)
    ht = lambda u: min(z(u + 1.47), z(13)); us = (MOUTH, 10, 11, 11.53, LID, 13)
    for g, (fw, yl) in ((-1, D['l']), (1, D['r'])):   # a flight each side, up to row 13
        if fw > 0: v0, v1 = sorted((g * a, g * (a + fw))); flight(pen, s, z, (10, 11, 12, 13), v0, v1, 3, yl)
        # the wall between it and the mouth: 0.69 m at the landing, rising with the steps, level under the panel
        o, i = g * a, g * m
        pen.q([P(MOUTH, o, zl), P(MOUTH, i, zl), P(MOUTH, i, ht(MOUTH)), P(MOUTH, o, ht(MOUTH))], 'conc_grey', nb)
        for u0, u1 in zip(us, us[1:]):
            pen.q([P(u0, o, zl - 0.3), P(u1, o, zl - 0.3), P(u1, o, ht(u1)), P(u0, o, ht(u0))], 'conc_grey', sd * g)
            pen.q([P(u0, i, z(6.0)), P(u1, i, z(6.0)), P(u1, i, ht(u1)), P(u0, i, ht(u0))], 'conc_grey', sd * -g)
            if u1 <= LID: pen.q([P(u0, o, ht(u0)), P(u0, i, ht(u0)), P(u1, i, ht(u1)), P(u1, o, ht(u1))], 'conc_floor', up)
        c = g * (m + w / 2); B = [P(u, c, ht(u) + 0.02) for u in (MOUTH + 0.1, 11.53, LID - 0.1)]; pen.rail(B, (0.42,), posts=B)
    # the mouth: steps down, side walls on under the rows, dark beyond
    for k in range(5):
        u, q = MOUTH + 0.38 * k, zl - 0.18 * k
        pen.q([P(u, -m, q - 0.18), P(u, m, q - 0.18), P(u, m, q), P(u, -m, q)], 'conc_grey', nf)
        pen.q([P(u, -m, q - 0.18), P(u, m, q - 0.18), P(u + 0.38, m, q - 0.18), P(u + 0.38, -m, q - 0.18)], 'conc_floor', up)
    fl, ce, u, E = zl - 0.90, z(13) - 0.30, MOUTH + 1.9, 15.6
    pen.q([P(u, -m, fl), P(u, m, fl), P(E, m, fl), P(E, -m, fl)], 'sw_fascia3', up)
    pen.q([P(LID, -m, ce), P(LID, m, ce), P(E, m, ce), P(E, -m, ce)], 'vom_wing', (0, 0, -1.0))
    pen.q([P(E, -m, fl), P(E, m, fl), P(E, m, ce), P(E, -m, ce)], 'sw_fascia3', nb)
    for g in (-1, 1): pen.q([P(13, g * m, fl), P(E, g * m, fl), P(E, g * m, ce), P(13, g * m, ce)], 'vom_wing', sd * -g)
    # the lid, and the red panel standing on row 13's edge
    pen.q([P(LID, -a, z(13)), P(LID, a, z(13)), P(13, a, z(13)), P(13, -a, z(13))], 'conc_floor', up)
    pen.q([P(LID, -m, ce), P(LID, m, ce), P(LID, m, z(13)), P(LID, -m, z(13))], 'conc_grey', nb)
    S, c, f = D['s'], 0.15, LID - 0.06 / g3; z0, z1 = z(13) - 0.20, z(13) + 0.38; ring = []
    for cx, cz, t0 in ((S - c, z0 + c, -90), (S - c, z1 - c, 0), (-S + c, z1 - c, 90), (-S + c, z0 + c, 180)):
        ring += [(cx + c * math.cos(math.radians(t0 + t)), cz + c * math.sin(math.radians(t0 + t))) for t in (0, 30, 60, 90)]
    uv = [((x + S) / (2 * S), (y - z0) / (z1 - z0)) for x, y in ring]; pen.q([P(f, x, y) for x, y in ring], 'sw_exit_sign', nb, uv=uv)
    pen.q([P(f + 0.06, x, y) for x, y in ring], 'conc_grey', nf); pen.q([P(f - 0.01, -S, z0 - 0.09), P(f - 0.01, S, z0 - 0.09), P(f - 0.01, S, z0), P(f - 0.01, -S, z0)], 'mcc_rail_k', nb)
    line = [P(LID + 0.12, v, z(13)) for v in np.linspace(-a, a, 4)]; pen.rail([line[0], line[-1]], (1.10, 0.75, 0.42), posts=line)
    for g, X in ((-1, L), (1, Q)):   # the rail in front of row 14, and its pale beam
        if X <= h + 0.3: continue
        if s.i == LEFT_I and g < 0: X = 1.05   # up to the end wall
        line = [P(13.94, g * v, z(14)) for v in np.linspace(h + 0.06, X + 0.25, 3)]; pen.rail([line[0], line[-1]], (1.15, 0.80, 0.46), posts=line, foot=R)
        e = [g * (h + 0.06), g * (X + 0.25)]; pen.q([P(13.90, e[0], z(14) + 0.32), P(13.90, e[1], z(14) + 0.32), P(13.90, e[1], z(14) + 0.41), P(13.90, e[0], z(14) + 0.41)], 'conc_light', nb)


# ---- both decks' fronts
def front(pen, rail, top, floor, inner, bars):
    """the LED board, the low wall behind it and the black rail on the wall"""
    f = lambda d, z: (lambda b: xyz(b, float(rail(b)) + d, z)); t, lo = top, top - BOARD
    band(pen, f(-OUT, lo), f(-OUT, t), [], [], 'sw_ribbon', FLD, fit=False); band(pen, f(-OUT, lo), f(IN, lo), [], [], 'sw_ribbon', DNW, fit=False)
    band(pen, f(-OUT, t), f(0.09, t), [], [], 'sw_ribbon', UPW, fit=False); band(pen, f(0.09, t), f(inner, t), [], [], 'conc_floor', UPW, fit=False)
    band(pen, f(inner, floor), f(inner, t), [], [], 'conc_grey', AWY, fit=False)
    d = 0.5 * (0.09 + inner); K = [B0 + 0.03] + [float(x) for x in _B[1:-1]] + [B1 - 0.03]
    for a, b in zip(K, K[1:]):
        for h in bars: pen.bar(f(d, t + h)(a), f(d, t + h)(b), 0.04)
    s = np.cumsum([0] + [math.radians(b - a) * float(rail(a)) for a, b in zip(K, K[1:])])
    for x in np.linspace(0, s[-1], int(round(s[-1] / 1.25)) + 1):
        b = float(np.interp(x, s, K)); p = f(d, t)(b); pen.bar(p, (p[0], p[1], p[2] + bars[0]), 0.045)


# ---- the light blue deck
def low_rows(pen, sts):
    for j in range(N2):
        z = F2 + R2 * j; e = j + 1 if j < N2 - 1 else WEND
        band(pen, lambda b: xyz(b, float(LOW.r(b, j)) if j else float(rail2(b)) + 0.42, z), lambda b: xyz(b, float(LOW.r(b, e)), z), [], [], 'tread_dark', UPW)
        if j: band(pen, lambda b: xyz(b, float(LOW.r(b, j)), z - R2), lambda b: xyz(b, float(LOW.r(b, j)), z), [], [], 'tread_dark_riser', FLD)


def low_stair(pen, s): flight(pen, s, lambda u: F2 + R2 * u, range(1, N2), -SW2 / 2, SW2 / 2, 2, s.i != END_I)


def low_wall(pen, sts):
    """behind the back row: concrete, the sponsor strip between its posts, dark glass up to the top deck; its breaks with a doorway and a brown column"""
    w = lambda d, z: (lambda b: xyz(b, float(fence(b)) + WALL2 + d, z)); fl = F2 + R2 * (N2 - 1); z0, z1 = STRIP; zg = z1 + FRAME
    deg = lambda b, m: math.degrees(m / (float(fence(b)) + WALL2)); side = lambda b, g: (g * math.cos(math.radians(b)), -g * math.sin(math.radians(b)), 0.0)

    def sheet(b0, b1, lo, hi, m, d=0.0):   # a piece of the wall, d metres behind its face
        pen.q([w(d, lo)(b0), w(d, lo)(b1), w(d, hi)(b1), w(d, hi)(b0)], m, FLD(0.5 * (b0 + b1)))
    slot = [(b0 + deg(b0, 0.25), b0 + deg(b0, 1.25)) for b0, b1, k in BREAKS if k]; zd = z0 - 0.12; gap = [q[:2] for q in BREAKS] + [DARK2]
    brown = [(k, b1) for _, b1, k in BREAKS if k]
    band(pen, w(0, fl), w(0, zd), sorted(slot + brown), sorted(slot + brown), 'conc_grey', FLD); band(pen, w(0, zd), w(0, z0), brown, brown, 'conc_grey', FLD); band(pen, w(0, zg), w(0, SOFFIT), [], [], 'sw_recess_glz', FLD)
    for b0, b1, k in BREAKS:
        sheet(b0, k or b1, z0, zg, 'conc_grey')
        if not k: continue
        sheet(k, b1, fl, 12.0, 'g3_soffit'); sheet(k, b1, 12.0, zg, 'sw_recess_glz')
        c = k + deg(k, 0.55); sheet(k, c, fl, SOFFIT, 'g3_soffit', -0.08)   # the column from there up to the top deck
        for b, g in ((k, -1), (c, 1)): pen.q([w(-0.08, fl)(b), w(0, fl)(b), w(0, SOFFIT)(b), w(-0.08, SOFFIT)(b)], 'g3_soffit', side(b, g))
    for a, c in slot:   # the doorway: dark, 1.4 m deep, a brown jamb on its right
        D = 1.4; sheet(a, c, fl, zd, 'sw_fascia3', D); pen.q([w(0, fl)(a), w(0, fl)(c), w(D, fl)(c), w(D, fl)(a)], 'sw_fascia3', (0, 0, 1.0)); pen.q([w(0, zd)(a), w(0, zd)(c), w(D, zd)(c), w(D, zd)(a)], 'vom_wing', (0, 0, -1.0))
        for b, g in ((a, 1), (c, -1)): pen.q([w(0, fl)(b), w(D, fl)(b), w(D, zd)(b), w(0, zd)(b)], 'vom_wing', side(b, g))
        sheet(c, c + deg(c, 0.08), fl, zd, 'g3_soffit', -0.02)
    a, c = DARK2; sheet(a, c - deg(c, 0.42), z0, 12.22, 'sw_conc', -0.02); sheet(c - deg(c, 0.42), c, z0, zg, 'sw_fascia3'); sheet(c - deg(c, 0.42), c - deg(c, 0.05), fl, SOFFIT, 'vom_wing', -0.03)
    LU = 16.0 * (z1 - z0) / 0.80   # the strip's picture (paint5.py BRD) keeps its own shape at this height
    ED = [16.0 * k + e for k in range(4) for e in (0.0, 3.0, 5.4, 8.0, 11.0, 13.6)]   # where its boards meet: every strip starts and ends on one
    for a, c in pieces(gap):
        P0, P1 = (deg(a, 0.25) if a > B0 else 0.0), (deg(c, 0.25) if c < B1 else 0.0)
        for b, o in ((a, P0), (c, -P1)):   # a pale post at each end of a strip
            if o: sheet(*sorted((b, b + o)), z0 - 0.02, zg, 'conc_light', -0.06)
        for b, g in ((a, -1), (a + P0, 1), (c - P1, -1), (c, 1)): pen.q([w(-0.06, z0 - 0.02)(b), w(0, z0 - 0.02)(b), w(0, zg)(b), w(-0.06, zg)(b)], 'conc_light', side(b, g))
        a, c = a + P0, c - P1; g = [a] + [x for x in np.arange(math.ceil(B0), B1, 1.0) if a + 0.12 < x < c - 0.12] + [c]; s0 = 0.0
        whole = sum(math.dist(w(-0.03, z0)(p), w(-0.03, z0)(q)) for p, q in zip(g, g[1:])) * 16.0 / LU; e0, e1 = min(((x, y) for x in ED[:6] for y in ED if y > x), key=lambda t: abs(math.log((t[1] - t[0]) / whole))); per = (e1 - e0) / whole / LU
        for p, q in zip(g, g[1:]):
            L = math.dist(w(-0.03, z0)(p), w(-0.03, z0)(q)); u0, u1 = e0 / 16.0 + s0 * per, e0 / 16.0 + (s0 + L) * per; s0 += L
            pen.q([w(-0.03, z0)(p), w(-0.03, z0)(q), w(-0.03, z1)(q), w(-0.03, z1)(p)], 'sw_board', FLD(p), uv=[(u0, 0), (u1, 0), (u1, 1), (u0, 1)])
            pen.q([w(-0.04, z1)(p), w(-0.04, z1)(q), w(-0.04, zg)(q), w(-0.04, zg)(p)], 'conc_light', FLD(p))   # the frame's line over it
            for z, n in ((z0, (0, 0, -1.0)), (zg, (0, 0, 1.0))): pen.q([w(-0.04, z)(p), w(-0.04, z)(q), w(0, z)(q), w(0, z)(p)], 'conc_grey', n)
    for s in sts:   # a short handrail on the wall right of the stair, where there is a break
        if any(b0 - 0.3 < s.bc(WEND) < b1 + 0.3 for b0, b1, _ in BREAKS):
            b, r = s.b(WEND, SW2 / 2 + 0.10), s.b(WEND, SW2 / 2 + 0.75); pen.bar(w(-0.10, fl + 1.0)(b), w(-0.10, fl + 0.72)(r), 0.045)
            for x, z in ((b, fl + 1.0), (r, fl + 0.72)): pen.bar(w(-0.10, z)(x), w(0, z)(x), 0.03)


def under(pen):
    """the top deck from below: level from behind its board to the light blue deck's wall"""
    band(pen, lambda b: xyz(b, float(rail3(b)) + IN, SOFFIT), lambda b: xyz(b, float(fence(b)) + WALL2 + 0.02, SOFFIT), [], [], 'sw_conc', DNW)


# ---- the navy tier
def navy_rows(pen, sts):
    """its rows, stairs and the walk behind them"""
    h = SW1 / 2; at = lambda u, z: (lambda b: xyz(b, float(NAVY.r(b, u)), z)); past = (ROW11, B1 + 1.0); z10, z11 = WALK, F1 + R1 * (N1 - 1)
    way = [s for s in sts if s.b(N1 - 1, h) < ROW11]   # the stairs that run on through the back row
    cut = lambda u: [(s.b(u, -h), s.b(u, h)) for s in way] + [past]
    for j in range(N1):
        z = F1 + R1 * j; back = j == N1 - 1; ha, hb = (cut(j), cut(j + 1)) if back else ([], [])
        band(pen, at(j, z) if j else (lambda b: xyz(b, float(rail1(b)) + 0.42, F1)), at(j + 1, z), ha, hb, 'tread_dark', UPW)
        if j: band(pen, at(j, z - R1), at(j, z), ha, ha, 'tread_dark_riser', FLD)
    band(pen, at(N1, z10), at(N1, z11), cut(N1), cut(N1), 'conc_grey', AWY)   # the back row from behind, and its ends at each way through
    for s in way:
        for g in (-1, 1): pen.q([s.p(N1 - 1, g * h, z10), s.p(N1, g * h, z10), s.p(N1, g * h, z11), s.p(N1 - 1, g * h, z11)], 'conc_grey', s.side() * -g)
        pen.q([s.p(N1 - 1, -h, z10), s.p(N1 - 1, h, z10), s.p(N1, h, z10), s.p(N1, -h, z10)], 'conc_floor', (0, 0, 1.0))
    a = math.radians(ROW11); pen.q([at(N1 - 1, z10)(ROW11), at(N1, z10)(ROW11), at(N1, z11)(ROW11), at(N1 - 1, z11)(ROW11)], 'conc_grey', (math.cos(a), -math.sin(a), 0.0))
    band(pen, at(N1 - 1, z10), at(N1, z10), [(B0 - 1.0, ROW11)], [(B0 - 1.0, ROW11)], 'conc_floor', UPW)
    band(pen, at(N1, z10), lambda b: xyz(b, float(fence(b)) + WALL1, z10), [], [], 'conc_floor', UPW)
    for s in sts: w = h if s.i not in (END_I, LEFT_I) else 0.50; flight(pen, s, lambda u: F1 + R1 * u, range(1, N1 - 1), -w, w, 2, False)


def navy_front(pen):
    front(pen, rail1, TOP1, F1, 0.42, (0.43,))
    band(pen, lambda b: xyz(b, float(rail1(b)) + IN, TOP1 - BOARD), lambda b: xyz(b, float(rail1(b)) + 0.40, LIP1), [], [], 'sw_fascia3', FLD)   # under the board, back to the lower deck's ceiling


def navy_wall(pen):
    """behind the walk: dark glass with its openings, the panels by the city end; over it the light blue deck's underside"""
    top = HEAD1; w = lambda d, z: (lambda b: xyz(b, float(fence(b)) + WALL1 + d, z))
    side = lambda b, g: (g * math.cos(math.radians(b)), -g * math.sin(math.radians(b)), 0.0)
    cuts = list(OPEN1) + [(PANELS1[0][0], PANELS1[3][1])]
    band(pen, w(0, WALK), w(0, top), cuts, cuts, 'sw_recess_glz', FLD)

    def block(b0, b1, m, out):   # a panel, pier or column: its front and two sides, out from the glass
        pen.q([w(-out, WALK)(b0), w(-out, WALK)(b1), w(-out, top)(b1), w(-out, top)(b0)], m, FLD(0.5 * (b0 + b1)))
        for b, g in ((b0, -1), (b1, 1)): pen.q([w(-out, WALK)(b), w(0, WALK)(b), w(0, top)(b), w(-out, top)(b)], m, side(b, g))
    for b0, b1 in cuts:   # 1.2 m deep, dark; behind the panels just the dark joints between them
        D = 1.2 if b0 < PANELS1[0][0] else 0.0; K = [b0] + [x for x in np.arange(math.ceil(b0), b1, 1.0) if b0 + 0.12 < x < b1 - 0.12] + [b1]
        for p, q in zip(K, K[1:]):
            pen.q([w(D, WALK)(p), w(D, WALK)(q), w(D, top)(q), w(D, top)(p)], 'sw_fascia3', FLD(p))
            if D: pen.q([w(0, WALK)(p), w(0, WALK)(q), w(D, WALK)(q), w(D, WALK)(p)], 'conc_floor', (0, 0, 1.0)); pen.q([w(0, top)(p), w(0, top)(q), w(D, top)(q), w(D, top)(p)], 'vom_wing', (0, 0, -1.0))
        if D:
            for b, g in ((b0, 1), (b1, -1)): pen.q([w(0, WALK)(b), w(D, WALK)(b), w(D, top)(b), w(0, top)(b)], 'vom_wing', side(b, g))
            for a, c in COLS1:
                if not b0 < a < b1: continue
                pen.q([w(-0.05, WALK)(a), w(-0.05, WALK)(c), w(-0.05, top)(c), w(-0.05, top)(a)], 'sw_conc', FLD(a))
                for b, g in ((a, -1), (c, 1)): pen.q([w(-0.05, WALK)(b), w(0.55, WALK)(b), w(0.55, top)(b), w(-0.05, top)(b)], 'sw_conc', side(b, g))
    for b0, b1, m, out in PANELS1: block(b0, b1, m, out)
    c = lambda d, z: (lambda b: xyz(b, float(rail2(b)) + d if d < 6 else float(fence(b)) + d, TOP2 + z)); K = ((IN, -BOARD), (1.4, -BOARD), (4.9, 0.5), (WALL1, 0.5))   # some 0.5 m under the light blue rows
    for p, q in zip(K, K[1:]): band(pen, c(*p), c(*q), [], [], 'sw_conc', DNW)


def left_end(pen):
    """the light blue deck closed at the left end, up to the older rows beside it, and the navy walk under it (the top deck's own end wall: punt_end.py)"""
    b = B0 + 0.01; nx = np.array([math.cos(math.radians(b)), -math.sin(math.radians(b)), 0.0])
    for j in range(N2):
        r0, r1, z = float(LOW.r(b, j)), float(LOW.r(b, j + 1)), F2 + R2 * j; pen.q([xyz(b, r0, z - 0.6), xyz(b, r1, z - 0.6), xyz(b, r1, z + 0.66), xyz(b, r0, z + 0.66)], 'conc_grey', nx)
    r1, z1 = float(fence(b)) + WALL1, HEAD1; pen.q([xyz(b, 113.5, 5.9), xyz(b, r1, 5.9), xyz(b, r1, z1), xyz(b, 113.5, z1)], 'conc_grey', nx)   # the navy walk's end, on from the wall that stands there


# ---- the end wall at the city end: build.slot_walls and slot_join lay it on END's line, r 98 to the tower's front (120.9)
def _on(d, n): return [end_r(lambda b, j=j: d.r(b, j)) for j in range(n + 1)]


class Section(list):
    """a section's outline and the round holes through it, (r, z, radius)"""
    holes = ()


# the light blue deck's end at the city end, photo 06 (2022): a pale end wall, one straight slope on top with a black rail, stepped under the rows;
# under it a dark beam with four round holes, to BEAM_R; the space over the navy tier open behind it back to the glass, where that tier's wall ends in
# a rail across its walk
BEAM_R, HOLES = 113.1, ((106.95, 8.70, 0.31), (108.70, 8.80, 0.31), (110.40, 8.92, 0.31), (112.15, 9.05, 0.31))
SLAB = 0.31                              # the pale wall's stepped foot under each row's floor
beam_foot = lambda r: float(np.interp(r, (103.8, BEAM_R), (TOP2 - BOARD, 8.35)))


def beam_top(r):
    """where the pale wall ends and the beam under it starts, at radius r on the end's line"""
    return F2 + R2 * sum(r >= a for a in _low_end()[1:N2]) - SLAB


_low_end = functools.lru_cache(None)(lambda: _on(LOW, N2))


@functools.lru_cache(None)
def rakes():
    """the straight tops of the end wall beside the light blue and the navy rows: (r0, r1, its top at r)"""
    a, b, c, d = end_r(rail2), end_r(lambda b: fence(b) + WALL2), end_r(rail1), _on(NAVY, N1)[N1 - 1]
    return ((a - OUT, b, lambda r: float(np.interp(r, (a, b), (8.95, 11.25)))), (c - OUT, d, lambda r: float(np.interp(r, (c, d), (4.20, 7.00)))))


def outline(P):
    """build's section of the stand at that end, (r, z), with these three decks in it, open between the navy tier and the
    light blue deck's beam back to the glass behind that tier's walk"""
    r1, r2, r3 = end_r(rail1), end_r(rail2), end_r(rail3)
    A, B, C = _on(LOW, N2), _on(TOP, N), _on(NAVY, N1); A[N2] = end_r(lambda b: fence(b) + WALL2); zl = [F2 + R2 * j for j in range(N2)]; zt = [T0 + R * j for j in range(N)]
    A[0], B[0], C[0] = r2 + 0.42, r3 + IN, r1 + 0.42
    rows = lambda r, z: [q for j in range(len(z)) for q in ((r[j], z[j]), (r[j + 1], z[j]))]
    w = end_r(lambda b: fence(b) + WALL1)
    o = Section(list(P[:6]) + [(r1 + 0.40, LIP1), (r1 + IN, TOP1 - BOARD), (r1 - OUT, TOP1 - BOARD), (r1 - OUT, TOP1), (r1 + 0.42, TOP1)] + rows(C[:N1], [F1 + R1 * j for j in range(N1 - 1)])
            + [(w, WALK), (w, beam_foot(w)), (103.8, beam_foot(103.8)), (r2 - OUT, TOP2 - BOARD), (r2 - OUT, TOP2), (r2 + 0.42, TOP2)] + rows(A, zl)
            + [(A[N2], SOFFIT), (r3 - OUT, SOFFIT), (r3 - OUT, TOP3), (r3 + IN, TOP3)] + rows(B, zt) + [(B[N], P[-1][1])]); o.holes = HOLES; return o


def floors():
    """these rows' level floors on that line: (r0, r1, z)"""
    r1, r2, r3 = end_r(rail1), end_r(rail2), end_r(rail3); A, B, C = _on(LOW, N2), _on(TOP, N), _on(NAVY, N1)
    A[0], A[N2], B[0], C[0] = r2 + 0.42, end_r(lambda b: fence(b) + WALL2), r3 + IN, r1 + 0.42
    return ([(C[j], C[j + 1], F1 + R1 * j) for j in range(N1 - 1)] + [(A[j], A[j + 1], F2 + R2 * j) for j in range(N2)]
            + [(B[j], B[j + 1], T0 + R * j) for j in range(N)])


def rails():
    """where these decks' front rails end on that line, and their tops: the wall comes down to them there"""
    r1, r2, r3 = end_r(rail1), end_r(rail2), end_r(rail3)
    return ((r1, TOP1 + 0.43, None, None), (r2, TOP2 + 0.45, None, None), (r3, TOP3 + 0.40, None, None))


def right_end(pen):
    """the end wall on past the tower's front corner, beside the tower, to the back wall"""
    P = lambda r, z: xyz(end_b(r, 0.002), r, z); n = (*_EN, 0.0)
    for r0, r1, z in floors():
        if z < T0 - 0.01 or r1 <= END[0][1]: continue
        a = max(r0, END[0][1]); pen.q([P(a, z - R - 0.05), P(r1, z - R - 0.05), P(r1, z + END_H), P(a, z + END_H)], 'conc_light', n)


def back_wall(pen, outer):
    """the inside of the wall behind the top row, dark, always nearer the field than the wall's outside face: that one is pale
    and drawn from both sides, and stood 3 cm in front of this in most bays. portholes.cut opens the round windows in it"""
    low = {}   # that wall leans out as it goes up: its nearest point at each bearing
    for b, r in outer: low[round(b, 2)] = min(r, low.get(round(b, 2), 1e9))
    x, y = np.array(sorted(low.items())).T; near = lambda b: min(float(back3(b)) - 0.02, float(np.interp(b, x, y)) - 0.06 if x[0] - 1 < b < x[-1] + 1 else 1e9)
    K = [B0] + [float(b) for b in np.arange(70.5, 235.01, 0.5)] + [B1]; z0 = T0 + R * (N - 1) - 0.05
    for a, b in zip(K, K[1:]): pen.q([xyz(a, near(a), z0), xyz(b, near(b), z0), xyz(b, near(b), 30.2), xyz(a, near(a), 30.2)], 'sw_soffit', FLD(a), fit=True)


# ---- the seats
SEAT_U, PITCH = 0.36, 0.483     # a chair's centre behind its row's edge (m); most room a chair takes along the row


def line_up(d, j, a, c):
    """the chairs of row j of deck d from bearing a to bearing c, evenly: [(x, y, floor z, heading the back faces, bearing)]"""
    if c <= a: return []
    K = [a] + [x for x in np.arange(math.ceil(B0), max(B1, c), 1.0) if a < x < c] + [c]; P = [xyz(b, float(d.r(b, j)) + SEAT_U, 0) for b in K]
    S = np.cumsum([0] + [math.dist(p, q) for p, q in zip(P, P[1:])]); k = int(S[-1] / PITCH + 0.35); run = []
    if k < 1 or S[-1] / k < 0.445: k = int(S[-1] / 0.445)
    for i in range(k):
        x = S[-1] * (i + 0.5) / k; b = float(np.interp(x, S, K)); t = np.subtract(xyz(b + 0.3, float(d.r(b + 0.3, j)), 0), xyz(b - 0.3, float(d.r(b - 0.3, j)), 0))
        p = xyz(b, float(d.r(b, j)) + SEAT_U, 0); run.append((p[0], p[1], float(d.z(b, j)), math.degrees(math.atan2(-t[1], t[0])) % 360, b))
    return run


def runs():
    """every unbroken run of chairs on the three decks: [(deck, row, [(x, y, floor z, heading the back faces, bearing)])]"""
    out = []; st3, st2, st1 = stairs()
    for name, d, sts, n, w in (('top', TOP, st3, N, SW), ('low', LOW, st2, N2, SW2), ('navy', NAVY, st1, N1, SW1)):
        for j in range(n):
            H = []
            for s in sts:
                h, g = w / 2 + 0.03, SEAT_U / d.deep(s.b0); l, q = halves(s.i, j)[0] if d is TOP else (0, 0)
                if d is TOP: q = max(q, h + 0.09)   # clear of the hoops
                H.append((s.b(j + g, -max(h, l + (0.03 if l else 0))), s.b(j + g, max(h, q + (0.03 if q else 0)))))
            if d is NAVY and j == N1 - 1: H.append((ROW11 - 0.03, B1 + 1.0))
            for a, c in pieces(H):
                if c == B1:   # the run beside the end wall: two seats on the top deck, a stair's width taken on the two under it
                    if d is not TOP: continue
                    c = end_b(float(d.r(end_b(118.0), j)) + SEAT_U, 0.05)
                run = line_up(d, j, (left_b(float(TOP.r(B0, j)) + SEAT_U, 0.25) if d is TOP else a + 0.12) if a == B0 else a, c)
                if run: out.append((name, j, run))
    return out


def chairs():
    """every chair of the three decks: [(deck, x, y, floor z, heading the back faces, bearing)]"""
    return [(name, *q) for name, _, run in runs() for q in run]
