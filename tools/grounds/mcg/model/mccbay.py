# mccbay.py (roof 6be6c9b3, ORCH 18 Dec 13:24 + 13:5x): the MCC face rebuilt to the director's own words
# (D:/Temp/claude/mcg_cam/MCC_SPEC_his_words_18dec.md): (m5, the director OK'd the one bay m4g; ORCH: the other three
# the same way) his "4 bays of seats of equal width columns" and "each of the 5 aisles", the 4 bays whole and the near
# half of each neighbouring stand's bay, so every aisle has new rows each side. Four levels, aisles straight and in the
# same five columns on every level, level 4 stairs as his sketch A at every aisle.
# Old faces in that stretch are cut out of 'bowl' and 'h11_hoops' (fence, the sign plate, the L2/L3 front glass rails and
# the roof kept), then the new ones are drawn into 'bowl'. Depths d are metres behind the fence (the old model's own
# measure, so the rows at the cut meet the old ones); heights are glb (turf -4.2, build z = glb + 4.2).
import math, json, os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
D = json.load(open(os.path.join(HERE, 'mcg.json')))
# (m5) the approved bay's aisles 327.11 and 334.04, and the other three at the same width along the rows (11.516 m at
# d 20; his photos' own columns, solved 320.14, 341.04, 348.0, within 0.25 m); the stretch half a bay (5.76 m) further
B0, B1 = 317.14, 351.64          # the rebuilt stretch (m5b: from the stand's old end wall at 316.93-317.13, kept)
AIS = (320.28, 327.11, 334.04, 341.05, 348.10)   # the five aisles (his photos: every level's aisle in these columns)
MCC = (AIS[0], AIS[-1])         # the MCC's 4 bays (his darker, richer green); beyond them the neighbours' own green
AW = 1.2                        # aisle width, m
TW = 2.0                        # L1 tunnel width
RBACK = 127.6                   # part 2's back wall (radius)
ZG = 0.0   # build heights ARE glb heights (turf -4.2)
CHAIRS = []
LOG = {}

_t = np.array(sorted(D['fence']), float)
_tb = np.concatenate([_t[:, 0] - 360, _t[:, 0], _t[:, 0] + 360]); _tv = np.concatenate([_t[:, 1]] * 3)


def fb(b):
    return float(np.interp(b % 360, _tb, _tv))


def XY(b, r):
    a = math.radians(b); return (r * math.sin(a), r * math.cos(a))


def P(b, d, z):
    x, y = XY(b, fb(b) + d); return (x, y, z + ZG)


def PR(b, r, z):
    x, y = XY(b, r); return (x, y, z + ZG)


def fwd(b):  # toward the field
    a = math.radians(b); return np.array([-math.sin(a), -math.cos(a), 0.0])


def tang(b):  # toward increasing bearing (right, seen from the field)
    a = math.radians(b); return np.array([math.cos(a), -math.sin(a), 0.0])


UP = np.array([0, 0, 1.0]); DN = -UP


def emit(mb, pts, m, want, both=False):
    Q = np.array(pts, float); n = np.zeros(3)
    for i in range(len(Q)):
        n += np.cross(Q[i], Q[(i + 1) % len(Q)])
    if np.dot(n, want) < 0: pts = list(pts)[::-1]
    mb.face([tuple(map(float, p)) for p in pts], m)
    if both: mb.face([tuple(map(float, p)) for p in list(pts)[::-1]], m)
    LOG[m] = LOG.get(m, 0) + 1 + bool(both)


# Each aisle is a straight line SQUARE TO ITS LEVEL'S ROWS (the stair standard's rule 2): the rows follow the fence
# (r = fence + d), which is not a circle here, so a radial line meets them 3.6-4.9 deg off square. Each level's aisle
# line runs along the rows' normal at that level's middle depth, through the aisle's bearing there (or, where a level
# continues another, through that one's centre line at the joint).
AX = {}
_EBC = {}
_AXV = [0]


def row_t(a, dm):  # the rows' direction at bearing a, depth dm (unit, toward increasing bearing), in plan
    h = 1e-4; x1, y1 = XY(a + h, fb(a + h) + dm); x0, y0 = XY(a - h, fb(a - h) + dm)
    t = np.array([x1 - x0, y1 - y0]); return t / np.linalg.norm(t)


def line_pt(ax, a, d, off=0.0):  # bearing where the line off metres to the side of aisle a's centre line meets depth d
    o, t = ax[a]; b = a
    for _ in range(40):
        g = float(np.dot(np.array(XY(b, fb(b) + d)) - o, t)) - off
        if abs(g) < 1e-9: break
        hh = 1e-5; g2 = float(np.dot(np.array(XY(b + hh, fb(b + hh) + d)) - o, t)) - off
        b -= g * hh / (g2 - g)
    return b


def set_axis(dm, dan=None, prev=None, ais=None):
    new = {}
    for a in (ais or AIS):
        t = row_t(a, dm)
        if prev is None: o = np.array(XY(a, fb(a) + dm))
        else:
            bb = line_pt(prev, a, dan); o = np.array(XY(bb, fb(bb) + dan))
            for _ in range(6):  # (m3) square to the rows where the line itself crosses dm, not at the aisle's bearing
                t = row_t(line_pt({a: (o, t)}, a, dm), dm)
        new[a] = (o, t)
    AX.clear(); AX.update(new); _AXV[0] += 1; return dict(new)


def eb(a, d, s, w=AW):  # bearing of the line parallel to aisle a's centre line, s*w/2 to its side, at depth d
    k = (_AXV[0], a, d, s, w)
    if k not in _EBC: _EBC[k] = line_pt(AX, a, d, s * w / 2.0)
    return _EBC[k]


def F(v, d):
    return v(d) if callable(v) else v


def nseg(a0, a1, c0, c1):
    return max(1, int(math.ceil(max(abs(a1 - a0), abs(c1 - c0)) / 0.5)))


def lvl(mb, bl, br, d0, d1, z, m, want=UP):  # a level strip between bearings bl..br (numbers or functions of d)
    if d1 - d0 < 1e-4: return
    a0, a1, c0, c1 = F(bl, d0), F(br, d0), F(bl, d1), F(br, d1)
    if a1 - a0 < 1e-6 and c1 - c0 < 1e-6: return
    n = nseg(a0, a1, c0, c1)
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        emit(mb, [P(a0 + (a1 - a0) * t0, d0, z), P(a0 + (a1 - a0) * t1, d0, z), P(c0 + (c1 - c0) * t1, d1, z),
                  P(c0 + (c1 - c0) * t0, d1, z)], m, want)


def ris(mb, bl, br, d, z0, z1, m, toward=1):  # a vertical strip at depth d, facing the field (toward=1) or away
    if z1 - z0 < 1e-4: return
    a0, a1 = F(bl, d), F(br, d); n = nseg(a0, a1, a0, a1)
    for i in range(n):
        b0, b1 = a0 + (a1 - a0) * i / n, a0 + (a1 - a0) * (i + 1) / n
        emit(mb, [P(b0, d, z0), P(b1, d, z0), P(b1, d, z1), P(b0, d, z1)], m, toward * fwd((b0 + b1) / 2))


def side(mb, bf, d0, d1, z0, z1, m, s, both=False):  # a vertical wall along d on the line bf(d), z0/z1 numbers or fns
    if d1 - d0 < 1e-4: return
    n = max(1, int(math.ceil((d1 - d0) / 2.0)))
    for i in range(n):
        da, db = d0 + (d1 - d0) * i / n, d0 + (d1 - d0) * (i + 1) / n
        za0, zb0, za1, zb1 = F(z0, da), F(z0, db), F(z1, da), F(z1, db)
        if max(za1 - za0, zb1 - zb0) < 1e-4: continue
        emit(mb, [P(bf(da), da, za0), P(bf(db), db, zb0), P(bf(db), db, zb1), P(bf(da), da, za1)], m, s * tang(bf(da)), both)


def edge(a, s, w=AW):
    return lambda d: eb(a, d, s, w)


FULL = (B0, B1)


def blocks(ais=AIS, w=AW):
    out = []; lo = B0
    for a in ais:
        out.append((lo, edge(a, -1, w))); lo = edge(a, +1, w)
    out.append((lo, B1)); return out


def aspans(ais=AIS, w=AW):
    return [(edge(a, -1, w), edge(a, +1, w)) for a in ais]


def chairs(key, spans, dfront, depth, z):
    dc = dfront + min(0.41, 0.52 * depth)
    for bl, br in spans:
        a, c = F(bl, dc), F(br, dc); r = fb((a + c) / 2) + dc; L = math.radians(c - a) * r
        if L < 0.5: continue
        n = int((L - 0.5) / 0.5) + 1; off = (L - (n - 1) * 0.5) / 2
        for k in range(n):
            b = a + math.degrees((off + 0.5 * k) / r)
            CHAIRS.append([key + ('_mcc' if MCC[0] <= b <= MCC[1] else '_nb'), round(b, 5), round(dc, 4), round(z + 0.42, 4)])


def stepped(mb, fr, base, top, dbase0, dtop1, m_row, m_ris, m_floor, ais=AIS, nose=None):
    """One level of seat rows: the floor in front (base, from dbase0), rows fr = [(d_j, z_j)], the floor behind
    (top = (d_N, z_N), to dtop1). Seat blocks between the aisles; each aisle two equal steps a row, its lower step level
    with the row's floor (the stair standard's rule 2), the half step in the row's back half."""
    ds = [d for d, _ in fr] + [top[0]]; Ls = [z for _, z in fr] + [top[1]]; N = len(fr)
    p0 = (ds[1] - ds[0]) if N else 0.7
    lvl(mb, B0, B1, dbase0, ds[0] - p0 / 2, base, m_floor)
    for bl, br in blocks(ais): lvl(mb, bl, br, ds[0] - p0 / 2, ds[0], base, m_floor)
    for j in range(N):
        for bl, br in blocks(ais):
            lvl(mb, bl, br, ds[j], ds[j + 1], Ls[j], m_row)
            ris(mb, bl, br, ds[j], Ls[j - 1] if j else base, Ls[j], m_ris)
    for bl, br in blocks(ais): ris(mb, bl, br, ds[N], Ls[N - 1] if N else base, Ls[N], m_ris)
    lvl(mb, B0, B1, ds[N], dtop1, Ls[N], m_floor)
    # aisles
    for a in ais:
        bl, br = edge(a, -1), edge(a, +1)
        pcs = [(ds[0] - p0 / 2, ds[0], (base + Ls[0]) / 2 if N else (base + Ls[0]) / 2)]
        for j in range(N):
            p = ds[j + 1] - ds[j]
            pcs += [(ds[j], ds[j] + p / 2, Ls[j]), (ds[j] + p / 2, ds[j + 1], (Ls[j] + Ls[j + 1]) / 2)]
        zprev = base
        for k, (da, db, z) in enumerate(pcs):
            if nose: nose(mb, bl, br, da, db, z)
            else: lvl(mb, bl, br, da, db, z, 'mcc_tread')
            ris(mb, bl, br, da, zprev, z, 'mcc_tread_riser'); zprev = z
            # the step's sides where it stands over the rows' floor beside it
            beside = base if da < ds[0] - 1e-6 else Ls[max(j for j in range(N + 1) if ds[j] <= da + 1e-6)] if N else base
            if z > beside + 1e-4:
                side(mb, bl, da, db, beside, z, 'mcc_tread_riser', -1); side(mb, br, da, db, beside, z, 'mcc_tread_riser', +1)
        ris(mb, bl, br, ds[N], zprev, Ls[N], 'mcc_tread_riser')
    return ds, Ls


def nosed(grip):
    def f(mb, bl, br, da, db, z):  # (his hoops photo, measured) on the very front edge a pale green strip, a dark line,
        # then a white strip; the strips' outer ends line up with the stair's sides, the edge falls after the green one
        if grip:
            lvl(mb, bl, br, da, da + 0.05, z, 'mcc_grip_g'); lvl(mb, bl, br, da + 0.05, da + 0.08, z, 'mcc_grip')
            lvl(mb, bl, br, da + 0.08, da + 0.13, z, 'mcc_tread_nose'); lvl(mb, bl, br, da + 0.13, db, z, 'mcc_tread')
        else:
            lvl(mb, bl, br, da, da + 0.05, z, 'mcc_tread_nose'); lvl(mb, bl, br, da + 0.05, db, z, 'mcc_tread')
    return f


def rod(mb, p, q, w=0.04):
    mb.beam(p, q, w, w, 'mcc_rail_k')


def rail_arc(mb, bl, br, d, zf, top, mid=None):  # a black two-bar rail along the arc at depth d, posts at most 1.5 m
    a, c = F(bl, d), F(br, d); L = math.radians(c - a) * (fb((a + c) / 2) + d)
    if L < 0.3: return
    n = max(1, int(math.ceil(L / 1.5))); bs = [a + (c - a) * k / n for k in range(n + 1)]
    for b in bs: rod(mb, P(b, d, zf), P(b, d, top))
    for b0, b1 in zip(bs, bs[1:]):
        rod(mb, P(b0, d, top), P(b1, d, top))
        if mid: rod(mb, P(b0, d, mid), P(b1, d, mid))
    LOG['rail_runs'] = LOG.get('rail_runs', 0) + 1


def wall_rail(mb, a, w, d0, d1, znose):  # a black handrail along each side wall of a flight w wide (aisle a's line),
    # 0.06 m off the wall, top 0.95 m over the step-edge line znose(d) from d0 to d1, held by short arms to the wall
    for s in (-1, 1):
        bf = edge(a, s, w - 0.12); bw = edge(a, s, w)
        n = max(1, int(math.ceil(abs(d1 - d0) / 1.2))); dd = [d0 + (d1 - d0) * k / n for k in range(n + 1)]
        for da, db in zip(dd, dd[1:]): rod(mb, P(bf(da), da, znose(da) + 0.93), P(bf(db), db, znose(db) + 0.93), 0.04)
        for d in dd: rod(mb, P(bf(d), d, znose(d) + 0.90), P(bw(d), d, znose(d) + 0.90), 0.02)


def rail_rad(mb, bf, d0, d1, zf0, zf1, h=1.0):  # a rail along a radial line bf(d), foot heights at its two ends
    n = max(1, int(math.ceil((d1 - d0) / 1.5))); dd = [d0 + (d1 - d0) * k / n for k in range(n + 1)]
    zf = lambda d: zf0 + (zf1 - zf0) * (d - d0) / (d1 - d0)
    for d in dd: rod(mb, P(bf(d), d, zf(d)), P(bf(d), d, zf(d) + h))
    for da, db in zip(dd, dd[1:]):
        rod(mb, P(bf(da), da, zf(da) + h), P(bf(db), db, zf(db) + h)); rod(mb, P(bf(da), da, zf(da) + h * 0.5), P(bf(db), db, zf(db) + h * 0.5))


# ---------------------------------------------------------------- the levels
def level1(mb):
    # front section: the old rows (fronts 1.49 + 0.79 k, 0.25 a row) from the fence to row 16 (-0.2, to the wall)
    fr = [(2.28 + 0.79 * i, -3.95 + 0.25 * i) for i in range(15)]
    axf = set_axis(8.0)
    stepped(mb, fr, -4.2, (14.13, -0.2), 0.0, 16.48, 'mcc_tread', 'mcc_tread_riser', 'mcc_tread')
    chairs('green_l1', blocks(), 1.49, 0.79, -4.2)
    for i, (d, z) in enumerate(fr): chairs('green_l1' if i < 14 else 'green_l1t', blocks(), d, 0.79, z)
    chairs('green_l1t', blocks(), 14.13, 0.79, -0.2)
    set_axis(18.43, 16.48, axf)  # the wall and tunnels: square to the rows at the tunnel flight's middle, on from the aisle
    # the concrete wall behind it (his words: "seperated by a concrete wall"), cut by each aisle's tunnel
    dw0, dw1, zt = 16.48, 16.78, 1.23
    spans = blocks(w=TW)
    zw = 1.1; dwk = 18.05
    for bl, br in spans:
        ris(mb, bl, br, dw0, -0.2, zt, 'mcc_l1wall'); lvl(mb, bl, br, dw0, dw1, zt, 'mcc_l1wall')
        ris(mb, bl, br, dw1, zw, zt, 'mcc_l1wall', -1)
    # behind the wall the second seating area: a walkway on the wall's level, then the old rows (0.79, 0.133 a row)
    for bl, br in spans: lvl(mb, bl, br, dw1, dwk, zw, 'conc_floor')
    rr_ = [(18.05 + 0.79 * j, 1.367 + 0.133 * j) for j in range(4)] + [(21.21, 1.9)]
    zprev = zw
    for j, (d, z) in enumerate(rr_):
        d1 = rr_[j + 1][0] if j + 1 < len(rr_) else 22.0
        lvl(mb, B0, B1, d, d1, z, 'mcc_tread')
        if j: ris(mb, B0, B1, d, zprev, z, 'mcc_tread_riser')
        else:
            for bl, br in spans: ris(mb, bl, br, d, zprev, z, 'mcc_tread_riser')
        zprev = z
        chairs('green_l1r', [FULL], d, 0.79, z)
    lvl(mb, B0, B1, 22.0, 30.0, 1.9, 'conc_floor')
    for bl, br in spans: rail_arc(mb, bl, br, 16.63, zt, 2.10, 1.62)
    # each aisle's tunnel: through the wall, a flight down away from the field (14 risers of 0.171, goings 0.30) to the
    # concourse floor at -2.6 under the second seating area; open over the walkway, rails round the opening
    h = 2.4 / 14
    for a in AIS:
        tl, tr = edge(a, -1, TW), edge(a, +1, TW); zp = -0.2
        for i in range(13):
            d0 = dw0 + 0.3 * i; z = -0.2 - h * (i + 1)
            ris(mb, tl, tr, d0, z, zp, 'mcc_tread_riser', -1); lvl(mb, tl, tr, d0, d0 + 0.3, z, 'mcc_tread'); zp = z
        dbt = dw0 + 0.3 * 13
        ris(mb, tl, tr, dbt, -2.6, zp, 'mcc_tread_riser', -1); lvl(mb, tl, tr, dbt, 26.0, -2.6, 'conc_floor')
        ztop = lambda d: zt if d < dw1 + 1e-6 else (zw if d < dwk + 1e-6 else 1.07)
        for d0, d1, zz in ((dw0, dw1, zt), (dw1, dwk, zw), (dwk, 26.0, 1.07)):
            side(mb, tl, d0, d1, -2.6, zz, 'conc_grey', +1); side(mb, tr, d0, d1, -2.6, zz, 'conc_grey', -1)
        lvl(mb, tl, tr, dwk, 26.0, 1.07, 'mcc_ceil', DN)
        ris(mb, tl, tr, dwk, 1.07, rr_[0][1], 'mcc_l1wall')         # the roof's edge over the opening
        ris(mb, tl, tr, 26.0, -2.6, 1.07, 'mcc_recess')               # the concourse, dark
        rail_rad(mb, edge(a, -1, TW + 0.1), dw1, dwk, zw, zw); rail_rad(mb, edge(a, +1, TW + 0.1), dw1, dwk, zw, zw)
        rail_arc(mb, tl, tr, dwk + 0.05, rr_[0][1], rr_[0][1] + 1.0, rr_[0][1] + 0.5)
        # a handrail on each tunnel wall, 0.95 m over the step edges, bottom riser to top riser
        wall_rail(mb, a, TW, dw0, dbt, lambda d: -0.2 - h * (d - dw0) / 0.3)
    # the back: L2's underside over it and the concourse wall with its shopfronts (as before)
    lvl(mb, B0, B1, 18.2, 30.0, 4.3, 'mcc_ceil', DN)
    ris(mb, B0, B1, 30.0, 1.9, 5.4, 'mcc_conc')
    LOG['L1'] = 'rows 17 + rear 5, tunnels %d' % len(AIS)


def level2(mb):
    # the old rows (fronts 19.31 + 0.81 j, 0.367 a row), seats only on the stadium half; a 1.2 m walkway, then his
    # "tall ceiling height row of glass windows and large doorways" (glass reflective, no inside)
    set_axis(23.0)
    ris(mb, B0, B1, 18.2, 4.3, 4.77, 'mcc_white_f'); lvl(mb, B0, B1, 18.2, 18.5, 4.77, 'mcc_white_f')
    fr = [(19.31 + 0.81 * j, 4.77 + 0.367 * (j + 1)) for j in range(8)]
    stepped(mb, fr, 4.77, (25.79, 8.07), 18.5, 27.8, 'tread_dark', 'tread_dark_riser', 'conc_floor')
    chairs('green_l2', blocks(), 18.5, 0.81, 4.77)
    for d, z in fr: chairs('green_l2', blocks(), d, 0.81, z)
    chairs('green_l2', blocks(), 25.79, 0.81, 8.07)
    dg, zc = 27.8, 11.38
    lvl(mb, B0, B1, 24.45, dg, zc, 'mcc_soffit', DN)
    # glass between white mullions; a doorway 2.4 m wide, 2.9 m high at each aisle's head
    door = [(edge(a, -1, 2.4), edge(a, +1, 2.4)) for a in AIS]
    lo = B0; segs = []
    for dl, dr in door: segs.append((lo, F(dl, dg))); lo = F(dr, dg)
    segs.append((lo, B1))
    for a0, a1 in segs:
        ris(mb, a0, a1, dg, 8.07, zc, 'glass')
        L = math.radians(a1 - a0) * (fb((a0 + a1) / 2) + dg); n = max(1, int(round(L / 1.6)))
        for k in range(n + 1):
            b = a0 + (a1 - a0) * k / n; mb.box(XY(b, fb(b) + dg - 0.03), 0.08, 0.08, zc - 8.07, -b, 'mcc_white_f', z0=8.07 + ZG)
    # (m6, the director: "real-looking framed doorways in the glass wall, with no interior") each doorway: white jamb
    # posts, a pair of glass doors in dark frames set 0.15 m back, steel kick plates and push bars, a transom bar at
    # 2.45 m with a glass light above it to the ceiling; the same reflective glass as the wall, nothing behind it
    ZF, ZH = 8.07, 8.07 + 2.45
    for (dl, dr), a in zip(door, AIS):
        a0, a1 = F(dl, dg), F(dr, dg)
        rr = fb((a0 + a1) / 2) + dg; mg = lambda m, rr=rr: math.degrees(m / rr)   # metres along the wall -> degrees
        jw, fw_, ds = mg(0.15), mg(0.07), dg + 0.15
        i0, i1 = a0 + jw, a1 - jw                                                 # the clear opening, 2.1 m
        blk(mb, a0, i0, dg - 0.07, ds + 0.04, ZF, zc, 'mcc_white_f'); blk(mb, i1, a1, dg - 0.07, ds + 0.04, ZF, zc, 'mcc_white_f')
        blk(mb, i0, i1, dg - 0.04, ds + 0.04, ZH, ZH + 0.12, 'mcc_door_frame')     # the transom bar
        ris(mb, i0, i1, dg, ZH + 0.12, zc - 0.06, 'mcc_door_glass')                        # the light above the doors
        blk(mb, i0, i1, dg - 0.04, dg + 0.04, zc - 0.06, zc, 'mcc_door_frame')      # its head
        blk(mb, i0, i1, dg - 0.07, ds + 0.04, ZF, ZF + 0.02, 'mcc_door_bar')        # the threshold
        mid = (i0 + i1) / 2
        for l0, l1 in ((i0, mid), (mid, i1)):                                      # the two leaves
            blk(mb, l0, l0 + fw_, ds - 0.04, ds + 0.04, ZF + 0.02, ZH, 'mcc_door_frame')
            blk(mb, l1 - fw_, l1, ds - 0.04, ds + 0.04, ZF + 0.02, ZH, 'mcc_door_frame')
            blk(mb, l0 + fw_, l1 - fw_, ds - 0.04, ds + 0.04, ZH - 0.08, ZH, 'mcc_door_frame')
            blk(mb, l0 + fw_, l1 - fw_, ds - 0.04, ds + 0.04, ZF + 0.02, ZF + 0.27, 'mcc_door_bar')   # kick plate
            ris(mb, l0 + fw_, l1 - fw_, ds, ZF + 0.27, ZH - 0.08, 'mcc_door_glass')
            p0, p1 = l0 + mg(0.15), l1 - mg(0.15)
            blk(mb, p0, p1, ds - 0.12, ds - 0.08, ZF + 0.98, ZF + 1.02, 'mcc_door_bar')               # push bar
            for pb in (p0, p1 - mg(0.03)):
                blk(mb, pb, pb + mg(0.03), ds - 0.08, ds - 0.04, ZF + 0.985, ZF + 1.015, 'mcc_door_bar')
    LOG['L2'] = 'rows 10, glass at d %.1f, doors %d' % (dg, len(AIS))


def blk(mb, b0, b1, d0, d1, z0, z1, m):  # a closed block: bearings b0..b1, depths d0..d1, heights z0..z1
    ris(mb, b0, b1, d0, z0, z1, m); ris(mb, b0, b1, d1, z0, z1, m, -1)
    lvl(mb, b0, b1, d0, d1, z1, m); lvl(mb, b0, b1, d0, d1, z0, m, DN)
    side(mb, lambda d: b0, d0, d1, z0, z1, m, -1); side(mb, lambda d: b1, d0, d1, z0, z1, m, +1)


def level3(mb):
    # the old rows (fronts 24.6 + 0.73 j, 0.438 a row), a 1.2 m walkway, then his back wall: "mostly concrete with
    # windows on either side and toward the middle left and middle right", doorways at the aisles' heads
    set_axis(26.8)
    ris(mb, B0, B1, 24.45, 11.38, 11.98, 'mcc_white_f'); lvl(mb, B0, B1, 24.45, 24.6, 11.98, 'mcc_white_f')
    ris(mb, B0, B1, 24.6, 11.56, 11.98, 'mcc_white_f', -1)
    # (18 Dec m3) his stairs photo: the rows climb right up under part 1's front (no back wall shows there): 7 rows;
    # (m4, ORCH) at the photo's own 0.438 a row, not flattened to the standard
    RK = 0.438; NR = 7; Z3 = 11.56 + RK * (NR - 1); dtop = 24.6 + 0.73 * (NR - 1)
    fr = [(25.33 + 0.73 * j, 11.56 + RK * (j + 1)) for j in range(NR - 2)]
    dw = dtop + 1.95; ztop = 17.0
    stepped(mb, fr, 11.56, (dtop, Z3), 24.6, dw, 'tread_dark', 'tread_dark_riser', 'conc_floor')
    chairs('green_l3', blocks(), 24.6, 0.73, 11.56)
    for d, z in fr: chairs('green_l3', blocks(), d, 0.73, z)
    chairs('green_l3', blocks(), dtop, 0.73, Z3)
    # the ceiling: part 1's underside
    lvl(mb, B0, B1, 27.9, dw, ztop, 'mcc_soffit', DN)
    n = 8
    for k in range(n):  # sloped under part 1's rows
        da, db = 24.45 + (27.9 - 24.45) * k / n, 24.45 + (27.9 - 24.45) * (k + 1) / n
        za, zb = 15.45 + (ztop - 15.45) * k / n, 15.45 + (ztop - 15.45) * (k + 1) / n
        m_ = max(1, int(math.ceil((B1 - B0) / 0.5)))
        for i in range(m_):
            b0, b1 = B0 + (B1 - B0) * i / m_, B0 + (B1 - B0) * (i + 1) / m_
            emit(mb, [P(b0, da, za), P(b1, da, za), P(b1, db, zb), P(b0, db, zb)], 'mcc_soffit', DN)
    ris(mb, B0, B1, dw, Z3, ztop, 'mcc_recess')   # (m4d) his words: mostly concrete, in deep shade (photo A: one dark
    # band 24, 24, 24 under the sign, the windows not showing apart)
    ow = lambda b0, b1, z0, z1, m: ris(mb, b0, b1, dw - 0.03, z0, z1, m)
    def at(b, wm):  # bearings either side of b, wm metres apart, on the wall
        dd = math.degrees(wm / 2 / (fb(b) + dw)); return b - dd, b + dd
    for a in AIS:
        ac = eb(a, dw, 0)                                                # the aisle's centre at the wall
        b0, b1 = at(ac, 1.8); ow(b0, b1, Z3, 16.05, 'mcc_recess')        # the doorway, dark as the windows in the shade
        for s in (-1, 1):
            c = ac + s * math.degrees(2.0 / (fb(ac) + dw)); w0, w1 = at(c, 1.4); ow(w0, w1, 14.65, 16.05, 'mcc_recess')
    # middle left and middle right of each bay (a third and two thirds across), and in the neighbours' halves as m4g
    cs = [a + (b - a) * f for a, b in zip(AIS, AIS[1:]) for f in (1 / 3, 2 / 3)]
    cs += [AIS[0] - (AIS[1] - AIS[0]) / 3, AIS[-1] + (AIS[-1] - AIS[-2]) / 3]
    for c in cs:
        w0, w1 = at(c, 1.4); ow(w0, w1, 14.65, 16.05, 'mcc_recess')
    LOG['L3'] = 'rows %d at %.3f, top %.3f, back wall at d %.2f' % (NR, RK, Z3, dw)


def rail_q(mb, Q, path, foot, H=0.95, bal=True, surf=None):
    # a black rail along a path in a flight's (u, v) frame: path = [(u, v)], foot(s) = the step line's height at arc
    # length s; top H over it; posts at the corners and at most 1.3 m apart; bars every 0.13 m; post and bar feet on the
    # tread under them, surf(s)
    surf = surf or foot
    seg = [(path[i], path[i + 1]) for i in range(len(path) - 1)]
    L = [math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in seg]; tot = sum(L)
    def at(s):
        for (a, b), l in zip(seg, L):
            if s <= l + 1e-9 or l is L[-1]:
                k = min(1.0, s / l) if l > 0 else 0.0; return a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k
            s -= l
        return path[-1]
    cs = [0.0]
    for l in L: cs.append(cs[-1] + l)
    ps = set(round(c, 4) for c in cs)
    for c0, c1 in zip(cs, cs[1:]):
        n = max(1, int(math.ceil((c1 - c0) / 1.3)))
        for k in range(1, n): ps.add(round(c0 + (c1 - c0) * k / n, 4))
    for s in sorted(ps):
        uu, vv = at(s); rod(mb, Q(uu, vv, surf(s)), Q(uu, vv, foot(s) + H), 0.05)
    n = max(1, int(math.ceil(tot / 0.25)))
    for k in range(n):
        s0, s1 = tot * k / n, tot * (k + 1) / n; a, b = at(s0), at(s1)
        rod(mb, Q(a[0], a[1], foot(s0) + H), Q(b[0], b[1], foot(s1) + H), 0.05)
    if bal:
        s = 0.13
        while s < tot - 0.05:
            uu, vv = at(s); rod(mb, Q(uu, vv, surf(s)), Q(uu, vv, foot(s) + H), 0.02); s += 0.13


def level4(mb):
    # (m4, ORCH 18 Dec fix round, his photos with B the guide) part 1: seven rows behind the sign (0.70 deep, 0.35 a
    # row) running up to a walkway in front of the bar (his front photo shows the seven); the bar under part 2 dark;
    # the stairs (sketch A) in his white box: down the part-2 aisle through the beam between two white walls (the
    # left one a closed box), a landing in front of the box, the black-railed flight to the left tight in front of
    # it, a quarter landing, and the last steps facing away from the field into the bar
    NR1 = 7
    fr = [(25.1 + 0.7 * j, 15.87 + 0.35 * (j + 1)) for j in range(NR1 - 1)]
    DT1 = 24.4 + 0.7 * NR1; ZC = 15.87 + 0.35 * NR1          # 29.3, 18.32: part 1's top floor, the bar's floor
    ZT = 21.5; ZB = 20.9
    # (m4c) flight 1 4 risers so its top landing is 1.2 m before part 2's first step (the standard: 1.0 m), flight 2 11
    N1, N2 = 4, 11
    h = (ZT - ZC) / 18; D1 = DT1 + 1.2; D2 = D1 + 1.2; S1 = D2 + 0.3 * (N1 - 1)
    DL = D2; DB = DL + 4.0; DW = S1 + 0.3   # (m4b, his photo B: rows, a walkway, the stair, then the box and the bar under
    # the beam) the beam, the bar front and the box front in one plane right behind the flight; box back at DW
    ZL = ZT - N1 * h; ZQ = ZL - N2 * h
    ax1 = set_axis(26.2)
    stepped(mb, fr, 15.87, (DT1, ZC), 24.4, DL, 'mcc_tread', 'mcc_tread_riser', 'mcc_tread')
    chairs('green', blocks(), 24.4, 0.7, 15.87)
    for d, z in fr: chairs('green', blocks(), d, 0.7, z)
    set_axis(42.0, 28.5, ax1)   # the stairs and part 2: their rows' normal, on from part 1's aisle at the walkway
    LOG['stairs'] = ('risers %.4f, goings 0.30: flight 1 %d (box), landing %.3f, flight 2 %d (left), quarter landing %.3f, '
                     'flight 3 3 (away from the field) to %.2f' % (h, N1, ZL, N2, ZQ, ZQ - 3 * h))
    hous = [(edge(a, -1, AW + 2.4), edge(a, +1, AW + 0.5)) for a in AIS]
    lo = B0
    for hl, hr in hous:   # the bar between the boxes, in deep shade: floor, ceiling (the beam's underside), back wall
        lvl(mb, lo, hl, DL, DB, ZC, 'mcc_recess'); lvl(mb, lo, hl, DL, DB, ZB, 'mcc_recess', DN)
        lo = hr   # (m4d) the box closed back through the bar (his photo B: its white side wall in each bar opening)
    lvl(mb, lo, B1, DL, DB, ZC, 'mcc_recess'); lvl(mb, lo, B1, DL, DB, ZB, 'mcc_recess', DN)
    ris(mb, B0, B1, DB, ZC, ZB, 'mcc_recess')
    lo = B0
    for hl, hr in hous: ris(mb, lo, hl, DL, ZB, ZT, 'mcc_white_f'); lo = hr      # the beam (his front photo: 0.6 m)
    ris(mb, lo, B1, DL, ZB, ZT, 'mcc_white_f')
    nl1 = lambda d: ZT if d >= S1 else ZT - (S1 - d) / 0.3 * h                  # flight 1's step-edge line
    top = lambda d: ZT + 1.0                       # the box: (m4e) flush with the upstand on part 2's front
    for a in AIS:
        fl, fr_ = edge(a, -1), edge(a, +1)
        # flight 1, in the channel between the walls: 6 treads and the riser into the landing
        zp = ZT
        for i in range(1, N1):
            da, db = S1 - 0.3 * i, S1 - 0.3 * (i - 1); z = ZT - h * i
            ris(mb, fl, fr_, db, z, zp, 'mcc_tread_riser'); lvl(mb, fl, fr_, da, db, z, 'mcc_tread'); zp = z
        ris(mb, fl, fr_, D2, ZL, zp, 'mcc_tread_riser')
        ris(mb, fl, fr_, DW, ZC, ZT, 'mcc_white_f', -1)                           # under it, the box's back, toward the bar
        # the box: closed white walls from the walkway behind part 1 to 0.9 over part 2's walkway, the left one 1.2 m
        # wide (the flight runs along its front), the right one 0.25 m
        for w0, w1 in ((edge(a, -1), edge(a, -1, AW + 2.4)), (edge(a, +1), edge(a, +1, AW + 0.5))):
            lo_, hi_ = (w1, w0) if w1(D2) < w0(D2) else (w0, w1)
            side(mb, lo_, D2, DW, ZC, top, 'mcc_white_f', -1); side(mb, hi_, D2, DW, ZC, top, 'mcc_white_f', +1)
            ds_ = sorted(set([D2 + 0.3 * k for k in range(int(round((S1 - D2) / 0.3)) + 1)] + [DW]))
            for da, db in zip(ds_, ds_[1:]):
                emit(mb, [P(lo_(da), da, top(da)), P(hi_(da), da, top(da)), P(hi_(db), db, top(db)), P(lo_(db), db, top(db))],
                     'mcc_white_f', UP)
            ris(mb, lo_, hi_, D2, ZC, top(D2), 'mcc_white_f'); ris(mb, lo_, hi_, DW, ZC, top(DW), 'mcc_white_f', -1)
        # (m4d) the box on back under the overhang to the bar's back wall: its outer walls up to the bar's ceiling
        side(mb, edge(a, -1, AW + 2.4), DW, DB, ZC, ZB, 'mcc_white_f', -1)
        side(mb, edge(a, +1, AW + 0.5), DW, DB, ZC, ZB, 'mcc_white_f', +1)
        wall_rail(mb, a, AW, D2, S1, nl1)
        # the landing in front of the box's channel, white below; black rail on its front and right end
        wr1 = edge(a, +1, AW + 0.5)
        lvl(mb, fl, wr1, D1, D2, ZL, 'mcc_tread'); ris(mb, fl, wr1, D1, ZC, ZL, 'mcc_white_f')
        side(mb, wr1, D1, D2, ZC, ZL, 'mcc_white_f', +1)
        rail_arc(mb, edge(a, -1, AW - 0.1), wr1, D1 + 0.05, ZL, ZL + 1.0, ZL + 0.5)
        rail_rad(mb, edge(a, +1, AW + 0.4), D1 + 0.05, D2, ZL, ZL)
        # flight 2 to the left along the box's front (8 risers), a quarter landing, flight 3 away from the field (3)
        bs = eb(a, (D1 + D2) / 2, -1); o = np.array(XY(bs, fb(bs) + (D1 + D2) / 2))
        t_ = AX[a][1]; u = -t_; v = np.array([-t_[1], t_[0]]); hw = (D2 - D1) / 2
        Q = lambda uu, vv, z: (*(o + u * uu + v * vv), z + ZG)
        U = np.array([*u, 0.0]); V = np.array([*v, 0.0])
        quad = lambda a_, b_, c_, d_, m, n: emit(mb, [a_, b_, c_, d_], m, n)
        # (m4g, ORCH: his stairs photo) the flight solid white concrete down to the floor, both sides, like the box: no
        # hole under it
        zp = ZL
        for i in range(1, N2):
            u0, u1 = 0.3 * (i - 1), 0.3 * i; z = ZL - h * i
            quad(Q(u0, -hw, zp), Q(u0, hw, zp), Q(u0, hw, z), Q(u0, -hw, z), 'mcc_tread_riser', U)
            quad(Q(u0, -hw, z), Q(u1, -hw, z), Q(u1, hw, z), Q(u0, hw, z), 'mcc_tread', UP)
            for vv, s in ((-hw, -1), (hw, 1)):
                quad(Q(u0, vv, ZC), Q(u1, vv, ZC), Q(u1, vv, z), Q(u0, vv, z), 'mcc_white_f', s * V)
            zp = z
        UQ = 0.3 * (N2 - 1)
        side(mb, fl, D1, D2, ZC, ZL - h, 'mcc_white_f', -1)   # the landing's block, its end under the flight's top
        quad(Q(UQ, -hw, zp), Q(UQ, hw, zp), Q(UQ, hw, ZQ), Q(UQ, -hw, ZQ), 'mcc_tread_riser', U)
        quad(Q(UQ, -hw, ZQ), Q(UQ + 1.2, -hw, ZQ), Q(UQ + 1.2, hw, ZQ), Q(UQ, hw, ZQ), 'mcc_tread', UP)
        quad(Q(UQ, -hw, ZC), Q(UQ + 1.2, -hw, ZC), Q(UQ + 1.2, -hw, ZQ), Q(UQ, -hw, ZQ), 'mcc_white_f', -V)
        zp = ZQ
        for i in range(1, 4):
            v0, v1 = hw + 0.3 * (i - 1), hw + 0.3 * i; z = ZQ - h * i
            quad(Q(UQ, v0, zp), Q(UQ + 1.2, v0, zp), Q(UQ + 1.2, v0, z), Q(UQ, v0, z), 'mcc_tread_riser', V)
            if i < 3: quad(Q(UQ, v0, z), Q(UQ + 1.2, v0, z), Q(UQ + 1.2, v1, z), Q(UQ, v1, z), 'mcc_tread', UP)
            zp = z
        for uu, s in ((UQ, -1), (UQ + 1.2, 1)):   # the solid under the quarter landing and flight 3, both ends
            pz = [(-hw, ZQ), (hw, ZQ), (hw, ZQ - h), (hw + 0.3, ZQ - h), (hw + 0.3, ZQ - 2 * h), (hw + 0.6, ZQ - 2 * h)]
            for (va, za), (vb, zb) in zip(pz, pz[1:]):
                if vb > va: quad(Q(uu, va, ZC), Q(uu, vb, ZC), Q(uu, vb, za), Q(uu, va, za), 'mcc_white_f', s * U)
        # black rails: both sides of flight 2, round the quarter landing's front and far end and down flight 3's
        # right side; flight 3's left side from the corner
        nl2 = lambda s: ZL - h * min(N2 - 1, max(0.0, s / 0.3))
        sf2 = lambda s: ZL - h * min(N2 - 1, max(0, math.ceil(s / 0.3 - 1e-6)))
        nl3 = lambda s: ZQ - h * min(2.0, max(0.0, s / 0.3)); sf3 = lambda s: ZQ - h * min(2, max(0, math.ceil(s / 0.3 - 1e-6)))
        s3 = UQ + 1.17 + 2 * hw - 0.03
        rail_q(mb, Q, [(0.0, -hw + 0.03), (UQ, -hw + 0.03), (UQ + 1.17, -hw + 0.03), (UQ + 1.17, hw), (UQ + 1.17, hw + 0.6)],
               lambda s: nl2(s) if s <= UQ else (ZQ if s <= s3 else nl3(s - s3)),
               surf=lambda s: sf2(s) if s <= UQ else (ZQ if s <= s3 else sf3(s - s3)))
        rail_q(mb, Q, [(0.0, hw - 0.03), (UQ, hw - 0.03)], nl2, surf=sf2)
        rail_q(mb, Q, [(UQ + 0.03, hw), (UQ + 0.03, hw + 0.6)], nl3, surf=sf3)
    # part 2: a 1.2 m walkway on the beam (cut at each channel), a black rail on its front, then 24 rows (0.70 deep,
    # 0.35 a row) up to a top walkway and the back wall; aisles with his steps and a hoop each row, both sides
    ZW2 = ZT; D2F = 32.6 + 1.55   # part 2's rows stay where photo A put them
    lo = B0
    # (m4f) his two photos: part 2's front is one white band of about 0.7-1.1 m (the beam and a solid upstand 0.5 m
    # over the walkway, which hides part 2's first risers) with a thin black rail on it to 1.0 m, part 2's seats right
    # above it
    def upst(b0, b1):
        ris(mb, b0, b1, DL, ZT, ZT + 0.5, 'mcc_white_f'); lvl(mb, b0, b1, DL, DL + 0.2, ZT + 0.5, 'mcc_white_f')
        ris(mb, b0, b1, DL + 0.2, ZT, ZT + 0.5, 'mcc_white_f', -1); rail_arc(mb, b0, b1, DL + 0.1, ZT + 0.5, ZT + 1.0)
    for hl, hr in hous: upst(lo, hl); lo = hr
    upst(lo, B1)
    for bl, br in blocks(): lvl(mb, bl, br, DL, S1, ZW2, 'conc_floor')
    lvl(mb, B0, B1, S1, D2F - 0.35, ZW2, 'conc_floor')
    fr2 = [(D2F + 0.7 * j, ZT + 0.35 * (j + 1)) for j in range(24)]
    dN = D2F + 0.7 * 24; zN = ZT + 0.35 * 25
    ds, Ls = stepped(mb, fr2, ZW2, (dN, zN), D2F - 0.35, dN, 'mcc_tread', 'mcc_tread_riser', 'mcc_tread', nose=nosed(True))
    for d, z in fr2: chairs('green', blocks(), d, 0.7, z)
    for a in AIS:   # his hoops: a tall dark hoop at every row on both sides, round on top
        for d, z in fr2:
            for s in (-1, 1):
                bf = edge(a, s, AW - 0.1); p0 = P(bf(d + 0.06), d + 0.06, z); p1 = P(bf(d + 0.30), d + 0.30, z)
                c = [(p0[i] + p1[i]) / 2 for i in range(3)]; rr = 0.12; zs = z + ZG + 0.88
                rod(mb, p0, (p0[0], p0[1], zs), 0.03); rod(mb, p1, (p1[0], p1[1], zs), 0.03)
                pts = []
                for k in range(7):
                    th = math.pi * k / 6; f = (1 + math.cos(th)) / 2
                    pts.append((p1[0] + (p0[0] - p1[0]) * f, p1[1] + (p0[1] - p1[1]) * f, zs + rr * math.sin(th)))
                for qa, qb in zip(pts, pts[1:]): rod(mb, qa, qb, 0.03)
    # the top walkway to the back wall (the cut's own outer chords)
    for (b0, b1), rc in back_segs():
        n = max(1, int(math.ceil((b1 - b0) / 0.5)))
        for i in range(n):
            ba, bb = b0 + (b1 - b0) * i / n, b0 + (b1 - b0) * (i + 1) / n
            emit(mb, [P(ba, dN, zN), P(bb, dN, zN), PR(bb, rch(bb, b0, b1, rc), zN), PR(ba, rch(ba, b0, b1, rc), zN)], 'conc_floor', UP)
        emit(mb, [PR(b0, rch(b0, b0, b1, rc), zN), PR(b1, rch(b1, b0, b1, rc), zN), PR(b1, rch(b1, b0, b1, rc), 34.45),
                  PR(b0, rch(b0, b0, b1, rc), 34.45)], 'conc_grey', fwd((b0 + b1) / 2))
    LOG['L4'] = 'part 1 rows %d (top floor %.2f at d %.1f), part 2 rows 24 (top %.2f at d %.2f), beam %.1f-%.1f at d %.1f, box to d %.1f' % (
        NR1, ZC, DT1, zN, dN, ZB, ZT, DL, DW)


def back_segs():
    n = max(4, int(math.ceil((B1 - B0) / 3.5))); bs = [B0 + (B1 - B0) * k / n for k in range(n + 1)]
    return [((bs[k], bs[k + 1]), RBACK * math.cos(math.radians((bs[k + 1] - bs[k]) / 2))) for k in range(n)]


def rch(b, b0, b1, rc):  # radius of the chord (b0..b1, distance rc at its middle) at bearing b
    return rc / math.cos(math.radians(b - (b0 + b1) / 2))


# ---------------------------------------------------------------- the cut
KEEP_M = {'fence', 'fence_bd', 'fence_bs', 'fence_cap', 'fence_pk', 'fence_wh', 'sign_mcc', 'tier_rail_mcc2', 'tier_rail_mcc',
          'mcc_rglass', 'backglass', 'backclad', 'deck_roof', 'masts', 'steel_white'}


def regions():
    out = []
    for (b0, b1), rc in back_segs():
        mu = (b0 + b1) / 2; pl = []
        pl.append((np.array([math.cos(math.radians(b0)), -math.sin(math.radians(b0)), 0.0]), 0.0))
        pl.append((np.array([-math.cos(math.radians(b1)), math.sin(math.radians(b1)), 0.0]), 0.0))
        pl.append((np.array([-math.sin(math.radians(mu)), -math.cos(math.radians(mu)), 0.0]), -rc))
        p1 = np.array(XY(b0, fb(b0) - 0.3)); p2 = np.array(XY(b1, fb(b1) - 0.3)); t = p2 - p1
        n = np.array([t[1], -t[0], 0.0]); n /= np.linalg.norm(n)
        if np.dot(n[:2], XY(mu, 100.0)) < 0: n = -n
        pl.append((n, float(np.dot(n[:2], p1))))
        pl.append((np.array([0, 0, 1.0]), -4.25 + ZG)); pl.append((np.array([0, 0, -1.0]), -(34.0 + ZG)))
        out.append(pl)
    return out


# (m6, the director: the whites a clean, believable white, the MCC face only) the old white parts kept on the face (the
# fascia under the sign's rail, the stand's end wall at 316.93-317.13) take the face's own white; the same materials
# round the rest of the ground keep theirs
FACE_W = {'mcc_white': 'mcc_white_f', 'mcc_slab': 'mcc_white_f', 'mcc_bx_w': 'mcc_white_f', 'conc_light': 'mcc_white_f'}
FACE_B0 = 316.90
FACE_ALIAS = {'mcc_white_f': 'mcc_white', 'mcc_door_frame': 'mcc_white', 'mcc_door_bar': 'mcc_white',
              'mcc_door_glass': 'mcc_rglass'}  # the doors' silver frames and steel, painted in the game; their glass plain (glass.png's
# pane lines fell across the leaves), as reflective as the wall's


def face_mat(pts, m):
    if m not in FACE_W: return m
    c = np.mean(np.array(pts, float), 0); b = math.degrees(math.atan2(c[0], c[1])) % 360
    return FACE_W[m] if FACE_B0 <= b <= B1 and math.hypot(c[0], c[1]) < RBACK else m  # (24 Dec) not the columns outside the back wall


def keep_face(pts, m):
    if m in KEEP_M or m.startswith(('roof', 'nth_', 'sth_')): return True  # (24 Dec) nth_, sth_: north_wall's outside wall, which runs on behind the bay
    for x, y, z in pts:  # the sign plate and its rail (bearings 326-340, d 23.9-24.5, 15.4-17.1 m)
        b = math.degrees(math.atan2(x, y)) % 360; d = math.hypot(x, y) - fb(b); zz = z - ZG
        if not (23.85 <= d <= 24.5 and 15.4 <= zz <= 17.1): return False
    return True


def cut(s):
    regs = regions(); V, Fs, M, UV = s.V, s.F, s.M, s.UV
    nV, nF, nM, nU = [], [], [], []; n_in = n_cut = n_keep = 0; eps = 1e-5
    def put(pts, m, uv):
        i0 = len(nV); nV.extend(tuple(map(float, p)) for p in pts); nF.append(list(range(i0, i0 + len(pts)))); nM.append(face_mat(pts, m))
        nU.append(None if uv is None else [tuple(map(float, u)) for u in uv])
    def outside(Pp, Uu, pl, hit):  # the pieces of a polygon outside one convex region (half-spaces n.p >= c inside)
        out = []; cur = (Pp, Uu)
        for n, c in pl:
            P_, U_ = cur; dist = P_ @ n - c
            if (dist <= eps).all(): out.append(cur); return out
            if (dist >= -eps).all(): continue
            hit[0] = True
            for keep_out in (True, False):
                op, ou = [], []
                for i in range(len(P_)):
                    j = (i + 1) % len(P_); di, dj = dist[i], dist[j]
                    if (di < 0) == keep_out or di == 0:
                        op.append(P_[i]); ou.append(None if U_ is None else U_[i])
                    if (di > 0 and dj < 0) or (di < 0 and dj > 0):
                        t = di / (di - dj); op.append(P_[i] + t * (P_[j] - P_[i]))
                        ou.append(None if U_ is None else U_[i] + t * (U_[j] - U_[i]))
                if keep_out:
                    if len(op) >= 3: out.append((np.array(op), None if U_ is None else np.array(ou)))
                else:
                    cur = (np.array(op), None if U_ is None else np.array(ou))
            if len(cur[0]) < 3: return out
        hit[0] = True
        return out  # what is left lies inside the region: cut away
    for f, m, uv in zip(Fs, M, UV):
        pts = [V[i] for i in f]
        if keep_face(pts, m):
            put(pts, m, uv); n_keep += 1; continue
        pieces = [(np.array(pts, float), None if uv is None else np.array(uv, float))]; hit = [False]
        for pl in regs:
            nxt = []
            for Pp, Uu in pieces: nxt += outside(Pp, Uu, pl, hit)
            pieces = nxt
        if not hit[0]:
            put(pts, m, uv); continue
        n_cut += 1
        for Pp, Uu in pieces: put(Pp, m, Uu)
    s.V, s.F, s.M, s.UV = nV, nF, nM, nU
    print('(MCCBAY) cut %s: %d faces touched the stretch %.1f-%.1f, %d kept whole by material/plate, faces now %d'
          % (s.name, n_cut, B0, B1, n_keep, len(nF)))


def pre_build(s):
    if s.name not in ('bowl', 'h11_hoops'): return
    cut(s)
    if s.name != 'bowl': return
    n0 = len(s.F)
    for fn in (level1, level2, level3, level4): fn(s)
    out = os.environ.get('MCCBAY_OUT', os.path.join(HERE, 'mccbay_chairs.json'))
    json.dump(dict(B0=B0, B1=B1, RBACK=RBACK, MCC=list(MCC), chairs=CHAIRS), open(out, 'w'))
    print('(MCCBAY) new faces %d; chairs %d -> %s; %s' % (len(s.F) - n0, len(CHAIRS), out, LOG))


def register():
    import mb as _m
    _m.SPECIAL.setdefault('mcc_door_glass', dict(_m.SPECIAL['glass']))
    for k, v in FACE_ALIAS.items():  # the face's own materials share these textures (the game paints them apart)
        _m.ALIAS.setdefault(k, v); _m.TILE.setdefault(k, _m.TILE[v])
    if pre_build not in _m.PRE_BUILD: _m.PRE_BUILD.append(pre_build)
