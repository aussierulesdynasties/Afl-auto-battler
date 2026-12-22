# The MCG's six light towers (22 Dec 2026), to the 2023 close-ups of tower 2's front and tower 1's back (reference photos
# 15, 16, 17): an open white frame in four tiers leaning 15 degrees to the field, 86 separate LED lamps each on its own
# dark tray, grating decks, a pale six-sided collar on a round shaft, and the tower's number painted on the shaft, field
# side and back. It replaces a flat board with the lamps painted on it.
import math
import numpy as np
NUM = (6, 1, 2, 3, 4, 5)       # mcg.json's towers in order -> the real number (photos 02, 06, 07, 10: 5/6, 3/4, 4, 1/2)
BASE_Z, LEN, TILT = 62.0, 11.08, 14.2   # the frame's foot, its length up the lean, its lean toward the field (both photos
# solved together with the cameras: 2.8 px of 2400 on 36 corners; its floors are level, not square to the lean)
FRONT, DEEP = 1.1, 2.23        # the front face ahead of the shaft's middle; front face to back face
LEV = (0.0, 0.259, 0.503, 0.75, 1.0)     # the floors, share of LEN
HALF = (3.47, 4.7, 5.83, 6.8, 6.75)     # half the frame's width at each floor
COLS = (0.84, 1.67, 3.3, 4.2, 5.9)      # the lamps' columns either side of the middle
ROWS = (0.18, 0.48, 0.78)      # the lamps' rows within a tier, from its floor
FILL = ((0, 4, 6), (6, 8, 8), (8, 8, 8), (10, 10, 10))  # lamps by tier and row, from the bottom: 86
LW, LH, LDOWN = 0.68, 0.72, 30.0        # a lamp's face, its tilt down
COLLAR = ((-3.35, 0.0), (-3.1, -1.0), (-0.95, -1.75), (0.95, -1.75), (3.1, -1.0), (3.35, 0.0))  # below COL_TOP
COL_TOP, COL_HALF = 61.88, 1.21   # its top; half its depth
SHAFT = ((0.0, 4.2), (52.0, 2.0), (57.62, 2.0), (59.489, 2.0), (60.3, 2.0))  # height, diameter; the 3rd band = the number
SIDES = 24
STEEL, WHITE, DARK, GRATE, LAMP, DIGIT = 'tower_steel', 'paint_white', 'steel_dark', 'steel_galv', 'lamps', 'tower_num'
SUV = ((0.65, 0.35), (0.73, 0.35), (0.73, 0.43), (0.65, 0.43))  # an even patch of the paint (13 Dec, no rings)


def tower(mb, T, i):
    x, y = T['xy']; L = math.hypot(x, y); Z = np.array([0, 0, 1.0]); C = np.array([x, y, 0.0])
    f = np.array([-x / L, -y / L, 0.0]); s = np.array([-f[1], f[0], 0.0])   # to the field; a viewer's right from the field
    a = math.radians(TILT); up = Z * math.cos(a) + f * math.sin(a); nr = f * math.cos(a) - Z * math.sin(a)

    def quad(P, out, m, uv=None):
        P = [np.asarray(p, float) for p in P]
        if np.dot(np.cross(P[1] - P[0], P[2] - P[0]), out) < 0:
            P = P[::-1]; uv = uv[::-1] if uv else None
        mb.face(P, m, uv)

    def bar(p, q, w, h=None, m=STEEL, side=None):   # an open-ended square bar: its ends sit inside the joints
        p, q = np.asarray(p, float), np.asarray(q, float); d = (q - p) / np.linalg.norm(q - p); h = h or w
        u = np.cross(d, nr if side is None else side); u /= np.linalg.norm(u); v = np.cross(d, u)
        c = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        for k in range(4):
            (a0, b0), (a1, b1) = c[k], c[(k + 1) % 4]
            o = u * (a0 + a1) + v * (b0 + b1)
            quad([p + u * a0 * w / 2 + v * b0 * h / 2, p + u * a1 * w / 2 + v * b1 * h / 2,
                  q + u * a1 * w / 2 + v * b1 * h / 2, q + u * a0 * w / 2 + v * b0 * h / 2], o, m)

    def block(c, ax, m, skip=()):   # a box: its middle and its three half axes
        for k in range(3):
            for g in (1, -1):
                if (k, g) in skip: continue
                o = ax[k] * g; p, q = ax[(k + 1) % 3], ax[(k + 2) % 3]
                quad([c + o - p - q, c + o + p - q, c + o + p + q, c + o - p + q], o, m)

    # ---- shaft and number
    def ring(r, z):
        return [C + (f * math.cos(t) + s * math.sin(t)) * r + Z * z for t in (2 * math.pi * k / SIDES for k in range(SIDES + 1))]
    n = NUM[i] - 1; col, row = n % 3, n // 3
    for (za, da), (zb, db) in zip(SHAFT, SHAFT[1:]):
        A, B = ring(da / 2, za), ring(db / 2, zb); num = abs(za - 57.62) < 1e-6
        for k in range(SIDES):
            t0, t1 = 360.0 * k / SIDES, 360.0 * (k + 1) / SIDES; mid = (t0 + t1) / 2
            o = f * math.cos(math.radians(mid)) + s * math.sin(math.radians(mid)); m, uv = WHITE, list(SUV)
            back = 120 < mid < 240
            if num and (mid < 60 or mid > 300 or back):   # the field side, and the back (its reader's right is -s)
                g = [((da / 2) * math.sin(math.radians(t)) * (-1 if back else 1)) / 1.869 + 0.5 for t in (t0, t1)]
                U = [(col + e) / 3 for e in g]; V = (1 - (row + 1) / 2, 1 - row / 2)
                m, uv = DIGIT, [(U[0], V[0]), (U[1], V[0]), (U[1], V[1]), (U[0], V[1])]
            quad([A[k], A[k + 1], B[k + 1], B[k]], o, m, uv)
    # ---- collar: the six-sided box the frame stands on
    cm = C + Z * COL_TOP + f * (FRONT - DEEP / 2)
    e = [cm + s * u + Z * z for u, z in COLLAR]; h = f * COL_HALF
    for g in (1, -1):
        for tri in ((0, 1, 4, 5), (1, 2, 3, 4)):
            quad([e[k] + h * g for k in tri], f * g, WHITE, list(SUV))
    for k in range(5):
        d = e[k + 1] - e[k]; quad([e[k] - h, e[k + 1] - h, e[k + 1] + h, e[k] + h], np.cross(d, f) * (-1 if np.dot(np.cross(d, f), Z) > 0 else 1), WHITE, list(SUV))
    quad([e[0] - h, e[5] - h, e[5] + h, e[0] + h], Z, WHITE, list(SUV))
    block(cm + Z * 0.06, (s * 3.2, f * (DEEP / 2 - 0.12), Z * 0.06), DARK, skip=((2, 1), (2, -1)))   # the dark gap under the frame

    # ---- frame
    O = C + Z * BASE_Z + f * FRONT
    P = lambda u, t, d=0.0: O + s * u + up * (t * LEN) - f * d      # u across, t up the lean (0-1), d back from the front
    hw = lambda t: float(np.interp(t, LEV, HALF))
    for d in (0.0, DEEP):
        for t, w in zip(LEV, HALF):
            bar(P(-w - 0.08, t, d), P(w + 0.08, t, d), 0.2, 0.25 if 0 < t < 1 else 0.2)
        for g in (-1, 1):
            for (t0, w0), (t1, w1) in zip(zip(LEV, HALF), list(zip(LEV, HALF))[1:]):
                bar(P(g * w0, t0, d), P(g * w1, t1, d), 0.2)
            bar(P(g * 2.53, 0, d), P(g * 2.53, 1, d), 0.17)
            bar(P(g * 5.0, LEV[2] if d == 0 else LEV[3], d), P(g * 5.0, 1, d), 0.15)
        bar(P(0, 0, d), P(0, 1.02, d), 0.2)
    for g in (-1, 1):   # the two ends: floor beams and one diagonal a tier
        for t, w in zip(LEV, HALF): bar(P(g * w, t, 0), P(g * w, t, DEEP), 0.2, side=s)
        for k in range(4): bar(P(g * HALF[k], LEV[k], 0), P(g * HALF[k + 1], LEV[k + 1], DEEP), 0.11, side=s)
    for k in (1, 2, 3):   # the grating floors, seen from under
        w = HALF[k]; t = LEV[k]; block(P(0, t, DEEP / 2), (s * (w - 0.1), f * (DEEP / 2 - 0.1), Z * 0.05), GRATE, skip=((0, 1), (0, -1)))
    rail = 0.045   # the back: hand rails, thin crosses under the top tier, the top tier's rail and its six diagonals
    for k in range(4):
        w = hw(LEV[k] + 0.09); bar(P(-w, LEV[k] + 0.09, DEEP), P(w, LEV[k] + 0.09, DEEP), rail)
        for g in (-1, 1):
            if k < 3:
                for u0, u1 in ((0.0, 2.53), (2.53, hw(LEV[k]))):
                    if u1 - u0 < 1.2: continue
                    bar(P(g * u0, LEV[k], DEEP), P(g * u1, LEV[k + 1], DEEP), rail); bar(P(g * u1, LEV[k], DEEP), P(g * u0, LEV[k + 1], DEEP), rail)
    bar(P(-6.77, 0.862, DEEP), P(6.77, 0.862, DEEP), 0.15)
    for g in (-1, 1):
        for u0, u1 in ((0.0, 2.53), (2.53, 5.0), (5.0, 6.76)): bar(P(g * u0, 0.862, DEEP), P(g * u1, 1.0, DEEP), 0.11)
    for k in range(4):   # the cabinets up the back's middle, to its reader's right
        block(P(-0.29, LEV[k] + 0.105, DEEP - 0.2), (s * 0.13, nr * 0.15, up * 0.72), WHITE)
    for g in (-1, 1):    # the small dark floodlights at the frame's lower corners
        block(P(g * 3.78, 0.012, DEEP / 2), (s * 0.24, f * 0.3, Z * 0.17), DARK)

    # ---- lamps
    b = math.radians(LDOWN); ln = f * math.cos(b) - Z * math.sin(b); lu = Z * math.cos(b) + f * math.sin(b)
    for k in range(4):
        for r, n in zip(ROWS, FILL[k]):
            if not n: continue
            t = LEV[k] + (LEV[k + 1] - LEV[k]) * r
            w = min(hw(t) - 0.1, COLS[n // 2 - 1] + 0.7); bar(P(-w, t - 0.036, 0), P(w, t - 0.036, 0), 0.1)   # the rail they stand on
            for u in COLS[:n // 2]:
                for g in (-1, 1):
                    c = P(g * u, t, -0.35); q = [c + s * (LW / 2 * p) + lu * (LH / 2 * v) for p, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                    quad(q, ln, LAMP, [(0, 0), (1, 0), (1, 1), (0, 1)])
                    bk = [c - ln * 0.32 + s * (0.24 * p) + lu * (0.16 * v - 0.1) for p, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                    for j in range(4):
                        o = q[j] + q[(j + 1) % 4] - 2 * c; quad([q[j], q[(j + 1) % 4], bk[(j + 1) % 4], bk[j]], o, DARK)
                    quad(bk, -ln, DARK)
                    block(c - lu * (LH / 2 + 0.03) - ln * 0.12, (s * 0.43, ln * 0.28, lu * 0.03), DARK, skip=((1, -1),))
