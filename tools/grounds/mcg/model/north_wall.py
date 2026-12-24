"""The MCG's outside wall behind the masts: the back of the Ponsford, Members' and Olympic stands (b 250-54.25).

The roof's edge was measured at 30 bearings on Google Earth captures (January 2026), the masts at all 26. The section
under it is the ground photo's (Members' terrace, Feb 2023, its camera solved on 17 points of the masts to a few
pixels): the roof's sheet running about a metre out past the wall, pale and ribbed underneath, an upright glazed
strip, a pale concrete beam at its foot, the top tier's underside stepping in and down in eight ribs, a dark
raking beam at every mast, then a louvre row, two rows of windows, and cladding down to the deck. The plant boxes and
the skylights on the decks are Google Earth's, every corner in two or more captures.

Only faces that look out are drawn: from the seats nothing changes. The colours are paint_south.py's (nth_*).
"""
import math

import numpy as np

import roof_truss

SPAN = (250.0, 54.25)
# The roof's back edge: (bearing, radius)
EDGE = [(0, 130.6), (6, 130.7), (12, 131.6), (18, 132.3), (24, 133.1), (30, 134.4), (36, 135.9), (44, 136.9), (48, 137.8), (52, 138.7),
        (54.25, 139.2), (249.0, 141.0), (256, 142.3), (270, 142.5), (282, 142.2), (290, 140.9), (296, 139.4), (302, 137.9), (308, 136.9),
        (312, 136.4), (318, 135.5), (324, 133.8), (330, 132.4), (336, 131.0), (342, 130.7), (348, 130.7), (354, 130.3), (360, 130.6)]
GLASS, BEAM = 1.0, 0.9           # the glazed strip and the beam, m in from the roof's edge
EAVE_RIB = (1.25, 0.12, 0.16)    # the eave's ribs: apart, wide, deep (photo 21: seven ribs, 1.22 to 1.29 m apart)
DEEP = {-1: 9.0, 1: 7.15}           # how far in its end plates run; by the screen only to the screen's own side, clear of the last aisle
# Our roof edge stands about 1.6 m over the photo's, so the beam, the ribs and the glass are each 1.2 times the photo's height
Z_BEAM = (32.9, 33.95)           # the beam, foot and top
RIBS, RIB_H, RIB_IN = 8, 0.6125, 0.65
WALL, Z_WALL = 6.4, 28.0          # the window wall and its top
PIC = 12.2                       # nth_wall's height, its top at Z_WALL
RAKER = ((0.7, 34.15), (0.7, 33.5), (5.8, 27.0), (6.4, 27.0), (6.4, 28.0), (1.0, 34.15))
WHITE = ((250.0, 332.0), (20.5, 54.25))   # white cladding straight under the windows (photo 21); elsewhere a grey band first
# Plant boxes: corners as seen from outside (front left, front right, back right, back left) and the top. The backs run in to the wall
BOXES = [((353.07, 130.56), (347.38, 130.67), (347.23, 126.30), (353.59, 125.08), 26.25), ((20.25, 131.6), (14.53, 131.22), (14.84, 126.32), (20.76, 126.76), 26.67),
         ((46.07, 137.40), (40.5, 136.0), (40.33, 130.31), (46.17, 131.71), 26.7), ((314.02, 135.30), (308.08, 136.30), (307.64, 130.39), (314.16, 130.14), 26.8)]
# Skylights: (bearing, radius) at the top's two ends, its height, the same at the foot
LIGHTS = [(((327.22, 141.69), (339.89, 140.51)), 25.36, ((327.33, 143.91), (340.08, 142.52)), 22.0),
          (((326.99, 132.31), (339.59, 131.36)), 25.36, ((327.0, 134.21), (339.6, 133.26)), 22.23),
          (((27.87, 132.18), (38.93, 134.28)), 25.0, ((27.87, 133.96), (38.79, 136.14)), 21.2)]
MOVES = ('roof_north', 'roof_fascia', 'roof_soffit_n', 'roof_walk', 'roof_rafter_n')


def pol(b, r): t = math.radians(b); return np.array([r * math.sin(t), r * math.cos(t)])
def edge(b): return float(np.interp(b % 360, *zip(*EDGE)))
def covers(b): return b % 360 >= SPAN[0] - 1e-6 or b % 360 < SPAN[1] - 1e-6
def bearing(v): return math.degrees(math.atan2(v[0], v[1])) % 360


def wall_r(b):
    """the window wall's radius: the block decks run in to it"""
    return edge(b) - WALL


def limit(b, z):
    """how far out anything of the stand's own may reach at height z, or None: just inside this wall"""
    if z >= Z_BEAM[0]: return edge(b) - GLASS - 0.12
    if z < 24.0: return None
    return edge(b) - (WALL if z < Z_WALL else BEAM + RIB_IN * (math.floor((Z_BEAM[0] - z) / RIB_H) + 1)) - 0.12


def trim(mb, name, lim):
    """pull the stand's own points that would poke through an outside wall in behind it. A tall end wall standing on one
    bearing keeps to the tightest place on its whole height: its straight back edge showed where the outside steps in"""
    by = {}
    for f, m in zip(mb.F, mb.M):
        q = [mb.V[i] for i in f]; zs = [p[2] for p in q]; bs = [bearing(p[:2]) for p in q]; T = None
        if max(zs) - min(zs) > 6 and max(bs) - min(bs) < 0.3:
            T = min((l_ for z in np.arange(min(zs), max(zs), 0.25) if (l_ := lim(bs[0], z)) is not None), default=None)
        for i in f:
            x, y, z = mb.V[i]; r = math.hypot(x, y); L = lim(bearing((x, y)), z)
            if T is not None: L = T if L is None else min(L, T)
            if L is not None and r > L + 1e-4:
                k = by.setdefault(m, [0, 0.0]); k[0] += 1; k[1] = max(k[1], r - L); mb.V[i] = (x * L / r, y * L / r, z)
    print('%s trim: ' % name + (', '.join('%s %d points (%.2f m at most)' % (m, *v) for m, v in sorted(by.items())) or 'nothing pokes through'))


def eaves(mr, ro):
    """the roof's back edge out to the measured line: its outer 3 m stretch"""
    n = 0; far = 0.0
    for f, m in zip(mr.F, mr.M):
        if m not in MOVES: continue
        for i in f:
            x, y, z = mr.V[i]; b = bearing((x, y))
            if not (b >= 249.7 or b <= 54.3): continue
            r = math.hypot(x, y); o = ro(b)[0]; t = min(1.0, (r - o + 3.0) / 3.0)
            if t > 0: d = t * (edge(b) - o); n += 1; far = max(far, abs(d)); mr.V[i] = (x * (r + d) / r, y * (r + d) / r, z)
    # the rafters' ends stop behind the glass
    for i in {i for f, k in zip(mr.F, mr.M) if k == 'roof_rafter_n' for i in f}:
        x, y, z = mr.V[i]; b = bearing((x, y)); r = math.hypot(x, y); L = edge(b) - GLASS - 0.12
        if covers(b) and r > L: mr.V[i] = (x * L / r, y * L / r, z)
    print('north wall: roof edge moved to the measured line, %d points, %.1f m at most' % (n, far))



def behind_screen(mb, S):
    """the roof's underside stays inside the north-east screen's housing: its corners came a few cm out through the sloping back"""
    zt = S['setback']['z'] if S.get('setback') else S['zt']; bc = S.get('bc', 0.5 * (S['hb0'] + S['hb1'])); n = 0
    for f, m in zip(mb.F, mb.M):
        if not m.startswith('roof_soffit'): continue
        for i in f:
            x, y, z = mb.V[i]; b = bearing((x, y)); r = math.hypot(x, y)
            if not (S['hb0'] - 1 < b < S['hb1'] + 1 and S['zbk'] < z < zt): continue
            L = (S['rb'] + (S['rtb'] - S['rb']) * (z - S['zbk']) / (zt - S['zbk'])) / math.cos(math.radians(b - bc)) - 0.25
            if r > L: n += 1; mb.V[i] = (x * L / r, y * L / r, z)
    print('north-east screen: %d corners of the roof underside pulled in behind its back' % n)


def build(mb, deck, zu):
    """deck(b): the block roof's height there; zu(b): the underside of the roof's edge. The strip stands upright between the
    beam and the eave; the game draws it from outside only (GroundModels.FRONT_ONLY), so from the seats the sky still
    shows there"""
    n0 = len(mb.F); masts = [b for b in roof_truss.BS if covers(b)]
    U = lambda b: (b - 360 if b > 180 else b)   # bearings in one run, -110 to 54.25
    a0, a1 = U(SPAN[0]), SPAN[1]; mk = sorted(U(b) for b in masts); bb = {a0, a1} | set(mk)
    for x, y in zip(mk, mk[1:]): bb.add((x + y) / 2)
    bb |= {U(x) for w in WHITE for x in w if a0 < U(x) < a1}
    d_ = np.arange(a0, a1, 0.5); zd = [deck(b % 360) for b in d_]
    bb |= {float(b) for b, p, q in zip(d_[1:], zd, zd[1:]) if abs(p - q) > 0.3}; bb = sorted(bb)
    bay = lambda b: float(np.interp(b, mk, range(len(mk)))) if mk[0] <= b <= mk[-1] else ((b - mk[0]) / 6.5 if b < mk[0] else len(mk) - 1 + (b - mk[-1]) / 6.5)
    P = lambda b, d, z: (*pol(b, edge(b) - d), z)
    def face(pts, m, out, uv=None):
        k = sum((np.cross(np.subtract(pts[i], pts[0]), np.subtract(pts[i + 1], pts[0])) for i in range(1, len(pts) - 1)), np.zeros(3))
        if k @ np.asarray(out, float) < 0: pts = pts[::-1]; uv = uv[::-1] if uv else None
        mb.face(pts, m, uv=uv)
    s = 0.0
    for a, b in zip(bb, bb[1:]):
        o = np.array([*pol((a + b) / 2, 1.0), 0.0]); L = math.dist(P(a, 0, 0), P(b, 0, 0)); s0, s = s, s + L; ua, ub = bay(a), bay(b)
        def up(d, z0, z1, m, v0, v1, k=None, ta=None, tb=None):   # an upright face; k: metres to a tile along, else by the bay
            u0, u1 = (ua, ub) if k is None else (s0 / k, s / k)
            face([P(a, d, z0), P(b, d, z0), P(b, d, tb or z1), P(a, d, ta or z1)], m, o, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)])
        gs = [a] + [g for g in np.arange(math.ceil(a * 2) / 2, b, 0.5) if g - a > 0.05 and b - g > 0.05] + [b]   # in the roof edge's own steps
        for g, h in zip(gs, gs[1:]):
            zg, zh = zu(g % 360) - 0.02, zu(h % 360) - 0.02
            face([P(g, GLASS, Z_BEAM[1]), P(h, GLASS, Z_BEAM[1]), P(h, GLASS, zh), P(g, GLASS, zg)], 'nth_glass', o, [(bay(g), 0), (bay(h), 0), (bay(h), 1), (bay(g), 1)])
            face([P(g, 0.03, zg), P(h, 0.03, zh), P(h, GLASS, zh), P(g, GLASS, zg)], 'nth_eave', (0, 0, -1))
            face([P(g, GLASS - 0.06, zg - 0.08), P(h, GLASS - 0.06, zh - 0.08), P(h, GLASS - 0.06, zh), P(g, GLASS - 0.06, zg)], 'nth_raker', o)   # the dark bar at the strip's head
        up(BEAM, *Z_BEAM, 'sth_conc', 0, 0.45, 2.0)
        face([P(a, BEAM, Z_BEAM[1]), P(b, BEAM, Z_BEAM[1]), P(b, GLASS, Z_BEAM[1]), P(a, GLASS, Z_BEAM[1])], 'sth_conc', (0, 0, 1))
        for k in range(RIBS + 1):
            z = Z_BEAM[0] - k * RIB_H; d = BEAM + k * RIB_IN; e = WALL if k == RIBS else d + RIB_IN
            face([P(a, d, z), P(b, d, z), P(b, e, z), P(a, e, z)], 'sth_shade', (0, 0, -1))
            if k < RIBS: up(e, z - RIB_H, z, 'sth_rake', 0, 1, 4.0)
        z0 = min(deck((a + 0.01) % 360), deck((b - 0.01) % 360)) - 0.3; mid = ((a + b) / 2) % 360
        up(WALL, z0, Z_WALL, 'nth_wallw' if any(p <= mid < q for p, q in WHITE) else 'nth_wall', (z0 - Z_WALL) / PIC + 1, 1)
    R_ = np.interp(d_, bb, [edge(b % 360) for b in bb]); run = np.r_[0, np.cumsum(np.hypot(np.diff(R_), R_[1:] * math.radians(0.5)))]; ng = int(run[-1] / EAVE_RIB[0])
    for b in np.interp(np.linspace(0.3, run[-1] - 0.3, ng), run, d_):   # the eave's ribs
        e = np.array([*pol(b + 90, EAVE_RIB[1] / 2), 0.0]); z = zu(b % 360) - 0.02; Q = [np.array(P(b, d, z - h)) for d, h in ((0.05, 0), (0.05, EAVE_RIB[2]), (GLASS, EAVE_RIB[2]), (GLASS, 0))]
        face([tuple(Q[1] - e), tuple(Q[1] + e), tuple(Q[2] + e), tuple(Q[2] - e)], 'nth_raker', (0, 0, -1)); face([tuple(Q[0] - e), tuple(Q[0] + e), tuple(Q[1] + e), tuple(Q[1] - e)], 'nth_raker', pol(b, 1.0).tolist() + [0.0])
        for g in (1, -1): face([tuple(q + e * g) for q in Q], 'nth_raker', e * g)
    for b in mk:   # the raking beams
        e = np.array([*pol(b + 90, 0.5), 0.0]); o = np.array([*pol(b, 1.0), 0.0]); Q = [np.array(P(b, d, z)) for d, z in RAKER]
        for g in (1, -1):
            R = [q + e * g for q in Q]
            for c in ((0, 1, 2, 5), (2, 3, 4, 5)): face([tuple(R[i]) for i in c], 'nth_raker', e * g)
        for i, j in ((0, 1), (1, 2), (2, 3)): face([tuple(Q[i] - e), tuple(Q[i] + e), tuple(Q[j] + e), tuple(Q[j] - e)], 'nth_raker', o if i == 0 else (0, 0, -1))
    for b, g in ((a0, -1), (a1, 1)):   # its two ends, both ways
        o = np.array([*pol(b + g * 90, 1.0), 0.0]); lv = [(GLASS, Z_BEAM[1], zu(b % 360)), (BEAM, *Z_BEAM)]
        lv += [(BEAM + (k + 1) * RIB_IN, Z_BEAM[0] - (k + 1) * RIB_H, Z_BEAM[0] - k * RIB_H) for k in range(RIBS)] + [(WALL, deck((b - g * 0.01) % 360) - 0.3, Z_WALL)]
        for d, z0, z1 in lv: q = [P(b, d, z0), P(b, d, z1), P(b, DEEP[g], z1), P(b, DEEP[g], z0)]; face(q, 'sth_conc', o)
    for *c, zt in BOXES:   # the plant boxes
        p = [pol(*x) for x in c]
        for i, j, inn in ((3, 0, 3), (1, 2, 2)):   # their sides run on in to the wall
            e = p[inn] - p[j if inn == i else i]; e /= np.linalg.norm(e); p[inn] = p[inn] + e * max(0.0, np.linalg.norm(p[inn]) - wall_r(bearing(p[inn])) + 0.2)
        C = sum(p) / 4; zb = min(deck(bearing(q)) for q in p) - 0.3
        for i, j in ((0, 1), (1, 2), (3, 0)):
            w = math.dist(p[i], p[j]); q = (p[i] + p[j]) / 2 - C; e = p[j] - p[i]; nn = np.array([e[1], -e[0], 0.0]); nn = nn if nn[:2] @ q > 0 else -nn
            face([(*p[i], zb), (*p[j], zb), (*p[j], zt), (*p[i], zt)], 'nth_box', nn, [(0, (zb - zt) / 5 + 1), (w / 9, (zb - zt) / 5 + 1), (w / 9, 1), (0, 1)])
        face([(*q, zt) for q in p], 'nth_boxr', (0, 0, 1), [(q[0] / 4, q[1] / 4) for q in p])
    for (ta, tb), zt, (fa, fb), zf in LIGHTS:   # the skylights: one straight sloping sheet, a dark back and ends
        A, B, a, b = pol(*ta), pol(*tb), pol(*fa), pol(*fb); L = math.dist(a, b); H = math.hypot(zt - zf, math.dist(A, a)); o = np.array([*(a + b), 0.0])
        face([(*a, zf), (*b, zf), (*B, zt), (*A, zt)], 'skylight', o, [(0, 0), (L / 6, 0), (L / 6, H / 24), (0, H / 24)])
        face([(*A, zf), (*B, zf), (*B, zt), (*A, zt)], 'steel_dark', -o); e = np.array([*(b - a), 0.0])
        for t, f, g in ((A, a, -1), (B, b, 1)): face([(*f, zf), (*t, zf), (*t, zt)], 'steel_dark', e * g)
    print('north wall: %d faces, b %.1f-%.2f, %d raking beams, %d plant boxes, %d skylights' % (len(mb.F) - n0, *SPAN, len(mk), len(BOXES), len(LIGHTS)))
