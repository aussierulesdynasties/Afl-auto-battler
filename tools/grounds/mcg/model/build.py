# MCG exterior, built from measurements of the 2026 Google Earth views and the Esri satellite (model/mcg.json).
# Runs inside Blender: import build; build.build_all(). Local frame: x east, y north, metres, z up from the plaza.
import bpy, math, json, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from mb import MB, rect, ccw, TILE, mat
import roof_truss
D = json.load(open(os.path.join(HERE, 'mcg.json')))


def clear():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        bpy.data.meshes.remove(m)


def periodic(tab, step=1.0):
    """tab: [[bearing, v...], ...] -> function(bearing) with periodic linear interpolation per column"""
    t = np.array(sorted(tab), float); b = np.concatenate([t[:, 0] - 360, t[:, 0], t[:, 0] + 360])
    cols = [np.concatenate([t[:, k]] * 3) for k in range(1, t.shape[1])]
    return lambda q: [float(np.interp(q % 360, b, c)) for c in cols]


def pol(b, r):
    a = math.radians(b); return (r * math.sin(a), r * math.cos(a))


def tower(mb, T):
    x, y = T['xy']; zt = T['top']; hh = T['head_h']; zb = zt - hh; wt, wb = T['w_top'], T['w_bot']
    n = 16
    # the shaft's diameter by height (mcg.json tower_shaft [[z, diameter]]): 1.90 m across where photos R2 and the rail
    # photo see it (52-59.5 m: R2's edge read 1.90 m at 0.027 m/px, the rail's 1.81-2.01 m at 0.15 m/px; ruled 13 Dec over
    # the page's round "two metres"), 4.2 m at the foot ("The diameter reduces from 4.2 metres at the base to two metres
    # at the top.", mcg.org.au/about/stadium-operations/light-towers, read 13 Dec); a straight taper between
    prof = D.get('tower_shaft') or [[0.0, 2 * T['r_base']], [zb + 1.0, 2 * T['r_top']]]
    p = lambda a, r, z: (x + r * math.cos(a), y + r * math.sin(a), z)
    # one even patch of the paint_white tile on every face (tile px x 656-758, y 576-678: mean 235.9 = the whole tile's,
    # std 2.5): the tile's 2 m repeat, darker toward its foot (row means 244 -> 216), drew a ring at 54 m and a seam on
    # each face's edge (a "collar" at T6, R2 rows 70-100, 13 Dec); R2's shaft is smooth
    suv = [(0.65, 0.35), (0.73, 0.35), (0.73, 0.43), (0.65, 0.43)]
    for (za, da), (zc, dc) in zip(prof, prof[1:]):
        for k in range(n):  # tapered round mast, one ring per profile step
            a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
            mb.face([p(a0, da / 2, za), p(a1, da / 2, za), p(a1, dc / 2, zc), p(a0, dc / 2, zc)], 'paint_white', uv=suv)
    # head faces the field centre; tilt < 0 leans its top toward the field so the lamps point down (GE n_n: top 5 m in)
    dx, dy = -x, -y; L = math.hypot(dx, dy); f = np.array([dx / L, dy / L, 0.0]); s = np.array([-f[1], f[0], 0.0])
    tl = math.radians(T['tilt']); up = np.array([0, 0, 1.0]) * math.cos(tl) - f * math.sin(tl)
    nrm = f * math.cos(tl) + np.array([0, 0, 1.0]) * math.sin(tl)
    c0 = np.array([x, y, zb]) + f * 0.6
    def P(u, v, d=0.0):
        w = wb + (wt - wb) * v / hh; return c0 + s * (u * w / 2) + up * v + nrm * d
    q = [P(-1, 0), P(1, 0), P(1, hh), P(-1, hh)]
    qb = [P(-1, 0, -0.9), P(1, 0, -0.9), P(1, hh, -0.9), P(-1, hh, -0.9)]
    # the head tapers, so one UV quad bends the lamp grid along its diagonal: cut it into a fine grid instead
    NU, NV = 8, 16
    for i in range(NU):
        for j in range(NV):
            u0, u1, v0, v1 = i / NU, (i + 1) / NU, j / NV, (j + 1) / NV
            g = lambda u, v, d: P(2 * u - 1, v * hh, d)
            mb.face([g(u0, v0, 0), g(u1, v0, 0), g(u1, v1, 0), g(u0, v1, 0)], 'lamps',
                    uv=[(u0, v0), (u1, v0), (u1, v1), (u0, v1)])                  # field side: lamp grid
            mb.face([g(u0, v1, -0.9), g(u1, v1, -0.9), g(u1, v0, -0.9), g(u0, v0, -0.9)], 'lamps',
                    uv=[(1 - u0, v1), (1 - u1, v1), (1 - u1, v0), (1 - u0, v0)])  # back of the head: lamp frame
    for i in range(4):
        j = (i + 1) % 4; mb.face([q[j], q[i], qb[i], qb[j]], 'paint_white')


def build_all():
    clear(); col = bpy.context.scene.collection
    mb = MB('towers')
    for T in D['towers']:
        tower(mb, T)
    mb.build(col)
    bowl_all(col)


# ---------------- bowl, roof, facade (polar sections, 0.5 deg) ----------------
def step_pairs(secs, extra=()):
    """(A, B, cap) for each pair of neighbouring sections. Where a roof step (mcg.json roof_steps: a bearing
    between two sections whose roof heights differ, e.g. at a video screen's end) falls between them, the pair
    is split at the step bearing: A's profile up to it, a vertical end wall there (cap=True: both profiles at the
    one bearing), then B's profile on from it, instead of one leaning loft between the two."""
    steps = list(D.get('roof_steps', [])) + list(extra); n = len(secs)
    for i in range(n):
        A = secs[i]; B = secs[(i + 1) % n]; a, b = A['b'], B['b'] if B['b'] > A['b'] else B['b'] + 360
        s = next((t for t in steps if a < t < b or a < t + 360 < b), None)
        if s is None:
            yield A, B, False; continue
        As = dict(A, b=s); Bs_ = dict(B, b=s)
        if A.get('bankx') and A.get('bankx') == B.get('bankx'):
            # (j15 b2m, ORCH 19:45) a step inside a bank's blend (the roof's at 249.75): the bowl's points up to L3's back
            # row one section at the step's own bearing on both sides. Each side's own (249.5's, 250.0's) put the lip 0.22
            # m apart (the bank line's slant over 0.5 deg), and the end wall drew that difference up the rake as a pale
            # sliver over the seats (R2, either side of the stand's right box); the roof's real step (S[12] on) stays
            t = (s % 360 - a % 360) % 360 / (b - a)
            Sm = [((1 - t) * p[0] + t * q[0], (1 - t) * p[1] + t * q[1]) for p, q in zip(A['S'][:12], B['S'][:12])]
            As['S'] = [(*Sm[k], A['S'][k][2]) for k in range(12)] + list(A['S'][12:])
            Bs_['S'] = [(*Sm[k], B['S'][k][2]) for k in range(12)] + list(B['S'][12:])
        yield A, As, False
        yield As, Bs_, True
        yield Bs_, B, False


def _clip(P, a, b, left):
    """P (convex, list of (r, z)) clipped to the left (or right) of the line a->b"""
    def side(p): return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
    out = []
    for i in range(len(P)):
        p, q = P[i], P[(i + 1) % len(P)]; sp, sq = side(p), side(q)
        if not left: sp, sq = -sp, -sq
        if sp >= 0: out.append(p)
        if (sp >= 0) != (sq >= 0):
            t = sp / (sp - sq); out.append((p[0] + t * (q[0] - p[0]), p[1] + t * (q[1] - p[1])))
    return out


def _area(P):
    return 0.5 * sum(P[i][0] * P[(i + 1) % len(P)][1] - P[(i + 1) % len(P)][0] * P[i][1] for i in range(len(P)))


def _minus(P, Q):
    """convex P minus convex Q, as non-overlapping convex pieces"""
    if _area(Q) < 0: Q = Q[::-1]
    pieces = []; rem = P
    for i in range(len(Q)):
        a, b = Q[i], Q[(i + 1) % len(Q)]
        out = _clip(rem, a, b, False)
        if len(out) >= 3 and abs(_area(out)) > 1e-3: pieces.append(out)
        rem = _clip(rem, a, b, True)
        if len(rem) < 3 or abs(_area(rem)) < 1e-3: break
    return pieces


END_PARAPET, END_OVERLAP = 1.0, 0.6  # (j16 fly faults) a stand's end wall stands this far over its own rows' line (photo 03:
# each stand at the Olympic/Warne end finishes in its own raked concrete wall, a seat back's height over its end seats), and
# reaches this far down into the other side's rows, so the stepped rows' notches under or over the straight outline (f10: the
# sky seen at 70.25 r 115 z 20 between the bank's treads and the old wall's top) are closed on both sides


def _zint(P, r):
    """the z intervals of the simple polygon P ((r, z) list) on the vertical line at r (r on no vertex)"""
    zs = sorted(za + (zb - za) * (r - a) / (b - a) for (a, za), (b, zb) in zip(P, P[1:] + P[:1]) if (a < r) != (b < r))
    return [(zs[i], zs[i + 1]) for i in range(0, len(zs) - 1, 2)]


def _imerge(iv):
    out = []
    for a, b in sorted(iv):
        if out and a <= out[-1][1] + 1e-9: out[-1] = (out[-1][0], max(out[-1][1], b))
        else: out.append((a, b))
    return out


def _isub(A, B):
    out = []
    for a, b in A:
        cur = [(a, b)]
        for c, d in B: cur = [x for p, q in cur for x in ((p, min(q, c)), (max(p, d), q)) if x[1] - x[0] > 1e-6]
        out += cur
    return out


def _cols(rs, F, W):
    """convex (r, z) quads of the interval field W(r), column by column between the sorted radii rs and every crossing
    of the endpoint functions F(r) (z values in one order within a column), each column's intervals paired in order"""
    out = []
    for r0, r1 in zip(rs, rs[1:]):
        if r1 - r0 < 1e-5: continue
        e = 1e-6 * (r1 - r0) + 1e-7; e0, e1 = r0 + e, r1 - e; fa, fb = F(e0), F(e1); cuts = {r0, r1}
        if len(fa) == len(fb):
            for i in range(len(fa)):
                for j in range(i + 1, len(fa)):
                    d0, d1 = fa[i] - fa[j], fb[i] - fb[j]
                    if d0 * d1 < 0: cuts.add(e0 + (e1 - e0) * d0 / (d0 - d1))
        cs = sorted(cuts)
        todo = list(zip(cs, cs[1:]))
        while todo:
            u0, u1 = todo.pop()
            if u1 - u0 < 1e-5: continue
            g = 1e-6 * (u1 - u0) + 1e-8; g0, g1 = u0 + g, u1 - g; A, B = W(g0), W(g1)
            if len(A) != len(B):
                # (16 Dec j10, his f10 "clear air through seams") the field's pieces join or part inside the column (a crossing
                # F's unequal ends missed): skipped, the column was a slit through the wall into the hollow stand (17 cm
                # at 70.25, r 114.21-114.38, sky from his f10 camera). Halved until each half's ends agree (to 2 mm)
                if u1 - u0 > 2e-3: todo += [(u0, (u0 + u1) / 2), ((u0 + u1) / 2, u1)]
                continue
            ex = lambda v0, v1, u: v0 + (v1 - v0) * (u - g0) / (g1 - g0)
            for (a0, b0), (a1, b1) in zip(A, B):
                q = [(u0, ex(a0, a1, u0)), (u1, ex(a0, a1, u1)), (u1, ex(b0, b1, u1)), (u0, ex(b0, b1, u0))]
                if abs(_area(q)) > 1e-5: out.append(q)
    return out


def end_wall(P, Q, h=None, dn=None):
    """(j16 fly faults) a stand end's whole wall at a step between the outlines P and Q (simple (r, z) polygons, the two
    sides' stands at the step's bearing), as disjoint convex (r, z) quads to draw once: each side swept up by h (a
    parapet over its own rows' line, photo 03's raked end walls) less the other lowered by dn (reaching into its rows),
    the two unioned. The straight outlines' difference alone left the stepped rows' notches open into the hollow stands
    behind (f10)"""
    h = END_PARAPET if h is None else h; dn = END_OVERLAP if dn is None else dn
    rs = sorted({r for r, _ in P + Q})  # (lv cheek, f06) exact: rounded, a narrow column could be sampled past its vertex
    one = lambda X, Y, r: _isub(_imerge([(a, b + h) for a, b in _zint(X, r)]), [(a - dn, b - dn) for a, b in _zint(Y, r)])
    W = lambda r: _imerge(one(P, Q, r) + one(Q, P, r))
    F = lambda r: [z for X in (P, Q) for iv in _zint(X, r) for z in (iv[0], iv[1], iv[1] + h, iv[0] - dn, iv[1] - dn)]
    return _cols(rs, F, W)


def fill_wall(P, r0, r1, zb):
    """(j16 fly faults, f12) the outline P filled from zb up to its top at each r in (r0, r1): a cut stand's side wall
    with its walks and voids closed (the slot's walls left them open into the hollow stand: sky through them)"""
    rs = sorted({r0, r1} | {round(r, 6) for r, _ in P if r0 < r < r1})
    W = lambda r: [(zb, max(b for _, b in _zint(P, r)))] if _zint(P, r) and max(b for _, b in _zint(P, r)) > zb else []
    F = lambda r: [b for _, b in _zint(P, r)]
    return _cols(rs, F, W)


def step_sections(s):
    """the two solid cross-sections of a section's upper stand at its own bearing, in (r, z): the top tier and the
    wall behind it up to the roof soffit, and the roof itself (inner fascia, top, outer fascia, soffit)"""
    S = s['S']; z1 = s['h'] - s['ed'][1]; zt = stand_top(s['b'], s['h'])
    wa = backr(s['b'], max(min(s['rfp'], s['rout']) - 1.5, S[12][0]))
    bowl = [S[10][:2], S[11][:2], S[12][:2], (wa, zt), (wa, S[10][1])]
    FI = fi(s['b'])
    roof = [(s['rin'], s['h'] - FI), (s['rin'], s['h']), (s['rout'], s['h'] - s['ed'][0]), (s['rout'], z1)]
    # the north roof's end at its step: dark steel as its front edge (photo R2: no pale end on the roof right of the screen)
    return [(bowl, 'conc_grey'), (roof, 'roof_rafter_n' if north_roof(s['b']) else 'roof_fascia')]


def _l4_prof(s, eps):
    """the L4 tier's top at a step's section as seat_steps builds it (upstand, one flat tread a row, vertical risers,
    then the back floor and the wall to the stand top), as (r0, r1, z0, z1) pieces, its floor z and its back r;
    evaluated just to one side of the step's bearing (eps) so the zone's own rows are used"""
    S = s['S']; n = s['nrow'][11]; (ra, za), (rb, zb) = S[10][:2], S[11][:2]; dH = (rb - ra) / n
    Z, st = row_z(s['b'] + eps, 11, n, za, zb)
    wa = backr(s['b'], max(min(s['rfp'], s['rout']) - 1.5, S[12][0])); zt = stand_top(s['b'], s['h'])
    seg = [(ra, ra + st, za, za)] if st else []
    seg += [(ra + j * dH + (st if j == 0 else 0), ra + (j + 1) * dH, Z[j][1], Z[j][1]) for j in range(n)]
    seg += [(rb, S[12][0], Z[-1][1], S[12][1]), (S[12][0], wa, S[12][1], zt)]
    return [g for g in seg if g[1] > g[0] + 1e-6], S[10][1]


def l4_step_wall(mb, A, B):
    """(D, 13 Dec) the L4 end wall at the left end's step (320.45): each side's stepped tier top minus the other's,
    column by column between every riser of both sides. The bowls' straight outlines (step_end_walls) left slivers
    open between them and the real treads, and the match camera saw the back glass through them (rt2/jnE, ac/ray.py)."""
    PA, fa = _l4_prof(A, -1e-4); PB, fb = _l4_prof(B, 1e-4)
    def top(P, r):
        for r0, r1, z0, z1 in P:
            if r0 <= r < r1: return z0 + (z1 - z0) * (r - r0) / (r1 - r0)
        return None
    rs = sorted({round(x, 6) for P in (PA, PB) for g in P for x in g[:2]}); nq = 0
    for r0, r1 in zip(rs, rs[1:]):
        sl = [P for P in (PA, PB) if top(P, r0 + 1e-7) is not None and top(P, r1 - 1e-7) is not None
              and abs(top(P, r0 + 1e-7) - top(P, r1 - 1e-7)) > 1e-6]
        nsub = 8 if sl else 1  # sloped pieces (back floor, back wall) in eighths, so a crossing leaves no wedge
        for i in range(nsub):
            u0, u1 = r0 + (r1 - r0) * i / nsub, r0 + (r1 - r0) * (i + 1) / nsub; e = 1e-7 * (r1 - r0)
            ends = []
            for r in (u0 + e, u1 - e):
                ta, tb = top(PA, r), top(PB, r)
                ends.append((ta, tb))
            for (P1, f1, i1), (P2, f2, i2) in (((PA, fa, 0), (PB, fb, 1)), ((PB, fb, 1), (PA, fa, 0))):
                lo, hi = [], []
                for (ta, tb) in ends:
                    t1, t2 = (ta, tb) if i1 == 0 else (tb, ta)
                    if t1 is None: lo = None; break
                    l = f1 if t2 is None else max(f1, t2) if t2 < t1 else None
                    if l is None: lo = None; break
                    lo.append(l); hi.append(t1)
                if lo is None or min(h - l for h, l in zip(hi, lo)) < 1e-3: continue
                pts = [(*pol(A['b'], u0), lo[0]), (*pol(A['b'], u1), lo[1]), (*pol(A['b'], u1), hi[1]), (*pol(A['b'], u0), hi[0])]
                mb.face(pts, 'mcc_white'); nq += 1  # one face: mcc_white draws both sides (a reversed copy only doubled it)
    mid = 0.5 * (PA[0][0] + PA[-1][1])
    print('L4_STEP_WALL b %.2f quads %d  top at r %.1f: A %.2f B %.2f (turf = model + 4.2)' % (A['b'], nq, mid, top(PA, mid) + 4.2, top(PB, mid) + 4.2))
def screen_end(b):
    """at a screen's end bearing b: its stair tower's outline in that radial plane, (r, z), and which side of the
    step lies under the screen ('A' below b, 'B' above it, None if no screen ends here)"""
    for S in D.get('screens', []):
        for e, side, T in ((S['b0'], 'B', S['towers'][0]), (S['b1'], 'A', S['towers'][1])):
            if abs(e - b) < 1e-6:
                r0, r1 = tower_r(S, T); return [(r0, T[2]), (r1, T[2]), (r1, T[3]), (r0, T[3])], side
    return None, None


def step_end_walls(mb, A, B, bowl=True):
    """the vertical end wall at a roof step: what each side's upper stand and roof has that the other side's
    doesn't, as flat faces in the step's radial plane, seen from both sides (no overlapping faces). A video
    screen's stair tower that stands at the step has its own side face there, so that part is left to it; the
    screen's side has no roof, so the other side's roof is closed whole."""
    l4x = A.get('mcc') and B.get('mcc') and abs(A['b'] % 360 - MCC['left'][-1][0]) < 1e-3 and mcc_l4w(A['b'] + 1e-3) > 0
    if l4x: l4_step_wall(mb, A, B)
    SA, SB = step_sections(A), step_sections(B)
    tw, side = screen_end(A['b'])
    if side == 'A': SA = SA[:1]
    if side == 'B': SB = SB[:1]
    box = [tw] if tw else []
    for own, other, s in ((SA, SB, A), (SB, SA, B)):
        for P, m in own:
            if not bowl and P is own[0][0]: continue  # (j16 fly faults) the caller's whole end wall has the stand
            if len(own) > 1 and P is own[1][0] and not any(abs((s['b'] - t_ + 180) % 360 - 180) < 1e-6 for t_ in D.get('roof_steps', [])):
                continue  # (f33) a stand-only step: the roof runs on through it as one sheet (its loft splits at its own
                # steps only), so no roof end here; the neighbours' roof difference stood out of the sheet as a dark line
            pieces = [P]
            for Q in [q for q, _ in other] + box:
                pieces = [x for p in pieces for x in _minus(p, Q)]
            # (C, 43fdc94f 18:05 B) the north roof ends on R2's skewed line (the roof builder's end truss,
            # north_end_truss): the old radial roof end at this step (r 116-120, z 39.6-40, 576 black px in R2's
            # frame) goes, as in the roof's own build.py. The roof builder's mesh closes the roof's end now
            if len(own) > 1 and P is own[1][0] and abs(s['b'] % 360 - D['roof_steps'][1]) < 1e-6: pieces = []
            # the MCC's (its L4 steps down at the left end): white, as its band; in grey it lay on the cap's white front
            # in the same plane and flickered as a strip of thin lines (t50, zR x 580-610)
            if s.get('mcc') and m == 'conc_grey': m = 'mcc_white'
            if m == 'mcc_white' and P is own[0][0] and min(abs(s['b'] % 360 - e) for e, _ in MCC['left'][:-1]) < 1e-3:
                # (D, 13 Dec) the left end's inner zone steps (317.10, 318.78): treads flush both sides (rt2/ac/bound.py:
                # 0.00 m, d 29.6-51.2), so the bowl outlines' difference is a 143-165 m2 wall under the rake, never seen
                # (removed: no change in photo 01's frame or the broadcast band, rt2/nowallC). 320.45's real step stays.
                pieces = []
            if l4x and P is own[0][0]: pieces = []  # the stepped wall above replaces the bowls' straight difference
            if P is own[0][0] and A.get('bankx') and A.get('bankx') == B.get('bankx'):
                # (j15 b2m, ORCH 19:45) inside a bank's blend both sides share the bowl up to L3's back row (step_pairs),
                # so the only real step is behind it: the cut's leftovers along the straight rake stood up to a rise over
                # each tread (R2's pale slivers either side of the stand's right box); the wall kept behind the top row
                rc = min(A['S'][11][0], B['S'][11][0]) - 1e-3; ca, cb = (rc, -100.0), (rc, 100.0)
                pieces = [q for q in (_clip(p, ca, cb, False) for p in pieces) if len(q) >= 3 and abs(_area(q)) > 1e-4]
            # (13 Dec, rafter option a) the north roof ends on its skewed end line (north_end_truss), not at this step
            if len(own) > 1 and P is own[1][0] and abs(A['b'] - D['roof_steps'][1]) < 1e-6 and D.get('roof_end_line_north'): pieces = []
            for p in pieces:
                pts = [(*pol(s['b'], r), z) for r, z in p]
                mb.face(pts, m); mb.face(pts[::-1], m)


def _tris(P):
    """simple polygon P (list of (r, z)) as triangles, by ear clipping"""
    V = [p for i, p in enumerate(P) if math.dist(p, P[i - 1]) > 1e-4]
    if _area(V) < 0: V = V[::-1]
    def cr(a, b, c): return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    out = []
    while len(V) > 3:
        for i in range(len(V)):
            a, b, c = V[i - 1], V[i], V[(i + 1) % len(V)]; k = cr(a, b, c)
            if abs(k) < 1e-9: V.pop(i); break  # collinear (or a spike): drop the middle point
            if k < 0 or any(cr(a, b, p) > 0 and cr(b, c, p) > 0 and cr(c, a, p) > 0 for p in V if p not in (a, b, c)):
                continue
            out.append([a, b, c]); V.pop(i); break
        else:
            break
    if len(V) == 3 and abs(_area(V)) > 1e-6: out.append(V)
    return out


def section_outline(s):
    """a section's whole stand at its own bearing, in (r, z): the profile from the fence's foot to the soffit, the
    upper back wall, and down to the foot; at the Shane Warne Stand L2b between L2a and the wall behind it"""
    S = s['S']; z1 = s['h'] - s['ed'][1]; z0 = S[0][1]
    wa = backr(s['b'], max(min(s['rfp'], s['rout']) - 1.5, S[12][0]))
    P = [p[:2] for p in S[:13]]
    if s.get('bank') or s.get('bankx'): P = P[:9] + [(S[8][0], S[9][1])] + P[9:]  # (j15 bank) the box face up to the lip's underside
    if s['ww'] >= 1:
        Z = lambda h: h - 4.2; dw0, hw0, dl, hl, db, hb = WARNE['L2b']; rf = s['rf']
        P = P[:8] + [(rf + dw0, Z(WARNE['L2a'][3])), (rf + dw0, Z(hw0)), (rf + dl, Z(hl)), (rf + db, Z(hb)),
                     (rf + WARNE['wall3'][0], Z(hb))] + P[9:]
    return P + [(wa, z1), (wa, z0)]


def mcc_end_outline(s):
    """(w4 f26) the MCC's solid at its end at the Olympic, in (r, z), as mcc_span builds it there (not the bowl's recess
    outline): L2 to its back row, the sill, the glazed storey up to L3's slab, L3's front and rows (their nosing line),
    the lounge's floor, glass and soffit, the bank's band and rows, then the bowl from the recess wall's top (L4)"""
    M = MCC; b = s['b']; rf = s['rf']; Z = lambda h: h - 4.2; S = s['S']
    l2d, l2h = M['L2back']; sh = M['sill']; gd = M['glaze'][0]; d3, h3a, h3b = M['L3']; gs = h3a - 0.34
    l3d = M['L3back'][0]; l3h = mcc_l3h(b); ld, lh = M['lounge']; pd = M['plate_d']; p0 = M['plate_h'][0]
    pl0, pl1 = M['plate']; p1 = M['plate_h'][1] if mcc_rel(pl0) <= mcc_rel(b) < mcc_rel(pl1) else M['bank_f'][0]
    b0d, b1d, btop, nb = mcc_v(b, 'bank'); dH3 = (l3d - d3 - 0.1) / 6; dHb = (b1d - b0d) / nb
    dP = [(l2d, sh), (gd, sh), (gd, gs), (d3, gs), (d3, h3b), (d3 + 0.1, h3b), (d3 + 0.1, h3b - L3WELL),
          (d3 + 0.1 + 5 * dH3, l3h), (l3d, l3h), (ld, l3h), (ld, lh), (pd + 0.05, p0), (pd, p0), (pd, p1),
          (b0d + (nb - 1) * dHb, btop), (b1d, btop), (S[9][0] - rf, btop)]
    return [p[:2] for p in S[:8]] + [(rf + d, Z(h)) for d, h in dP] + section_outline(s)[9:]


def warne_cap(mb, A, B, roof=True, bowl=True, zmin=None):
    """the Shane Warne Stand's end wall at a stair tower (photo R2): what each side's whole stand has that the other's
    doesn't, flat in the step's radial plane and seen from both sides, less the tower; the screen's side has no roof,
    so the other side's roof is closed whole there. (k) Also a stand's end at a tower's notch (roof False: both sides
    under the screen). The roof's end in front of the tower dark, as R2's open truss end there: closed in its light
    grey it read as an angled slab jutting in front of the column (j3c)"""
    tw, side = screen_end(A['b'])
    if tw is None:  # (k) the notch's far end: the tower's side face is its own
        for S in D.get('screens', []):
            for T in S['towers']:
                if T[2] <= 0 and min(abs((A['b'] - e + 180) % 360 - 180) for e in T[:2]) < 1e-6:
                    r0, r1 = tower_r(S, T); tw = [(r0, T[2]), (r1, T[2]), (r1, T[3]), (r0, T[3])]
    cut = (_tris(tw) if tw else [])
    rf_ = step_sections(B if side == 'A' else A)[1][0]  # the roof of the side not under the screen
    rp = [rf_] if roof else []
    for Q in cut: rp = [x for p in rp for x in _minus(p, Q)]
    r0t = min(r for r, _ in tw) if tw else None
    rq = []
    for p in rp:  # split at the tower's front: in front of it dark
        if r0t is None: rq.append((p, 'roof_fascia')); continue
        a, b = (r0t, -100.0), (r0t, 100.0)
        rq += [(q, 'sw_soffit') for q in [_clip(p, a, b, True)] if len(q) >= 3 and abs(_area(q)) > 1e-3]  # r < r0t
        rq += [(q, 'roof_fascia') for q in [_clip(p, a, b, False)] if len(q) >= 3 and abs(_area(q)) > 1e-3]
    if not bowl:  # (k2) the roof's end alone (the bowl runs on past it to the slot)
        for p, m in rq:
            pts = [(*pol(A['b'], r), z) for r, z in p]; mb.face(pts, m); mb.face(pts[::-1], m)
        return
    so_ = lambda s: pon_outline(s) if s.get('l1t') else section_outline(s)  # (j15 trial) its deeper walk closed at the Warne's end
    for s, other in ((A, B),):  # (j16 fly faults) one whole end wall for both sides (end_wall), drawn once
        # (16 Dec j10, ORCH ruling B) the Olympic's rows run on to the Warne's step at 70.25 (lv4: OLY_L1T to 70.25): no
        # parapet over them there, only what one side has that the other doesn't (as f19's race end): end_wall's parapet
        # stood 0.7-0.9 m over the Olympic's rows, a pale sheet cutting across the seats from his f27 and f10 cameras
        oj_ = zmin is None and abs(A['b'] % 360 - WARNE_BOWL[0]) < 1e-6
        pieces = end_wall(so_(s), so_(other), h=0.0, dn=0.0) if oj_ else end_wall(so_(s), so_(other))
        for Q in cut + ([rf_] if roof else []):
            pieces = [x for p in pieces for x in _minus(p, Q)]
        if zmin is not None:  # (f19) a race end: under the pit's lip the race's wall and the rows beside it (race_wall)
            pieces = [q for q in (_clip(p, (-1e3, zmin), (1e3, zmin), True) for p in pieces) if len(q) >= 3 and abs(_area(q)) > 1e-4]
            # (16 Dec join) over the lip L1's rows run on past the race end on both sides (f19: the bank's first strip as the
            # Warne's), so in front of L1's back the wall is only what one side has that the other doesn't (b3d's form):
            # end_wall's parapet there stood as a 1.6 m concrete band across the rows (the joined f19)
            r1_ = s['S'][3][0]; ok_ = lambda q: len(q) >= 3 and abs(_area(q)) > 1e-4
            lo_ = [q for p in end_wall(so_(s), so_(other), h=0.0, dn=0.0) for q in [_clip(p, (-1e3, zmin), (1e3, zmin), True)] if ok_(q)]
            for Q in cut + ([rf_] if roof else []): lo_ = [x for p in lo_ for x in _minus(p, Q)]
            pieces = [q for p in pieces for q in [_clip(p, (r1_, -1e3), (r1_, 1e3), False)] if ok_(q)] +                      [q for p in lo_ for q in [_clip(p, (r1_, -1e3), (r1_, 1e3), True)] if ok_(q)]
        for p, m in [(p, 'conc_grey') for p in pieces] + (rq if s is A else []):
            pts = [(*pol(s['b'], r), z) for r, z in p]
            mb.face(pts, m); mb.face(pts[::-1], m)


def pon_outline(s):  # (j15 trial) section_outline with the box's lower recess open (box_path k 5: walk, back wall, deck)
    P = section_outline(s)
    if max(s.get('bx', 0), s.get('vx', 0)) > 0 and (s.get('l12', 0) > 0 or s.get('ol') or s.get('wl')): P = P[:4] + [p[:2] for p in box_path(s, 5)[1:3]] + P[5:]
    return P


def pon_l1t_cap(mb, A, B, zmin=None):
    """(j15 trial) the trial section's end (PON_L1T): what each side's stand has that the other's doesn't, flat in the
    step's radial plane, concrete, seen from both sides (the 32 rows' lower rake, the deeper walk and the higher back)"""
    for s, other in ((A, B), (B, A)):
        pieces = _tris(pon_outline(s))
        for Q in _tris(pon_outline(other)): pieces = [x for p in pieces for x in _minus(p, Q)]
        for p in pieces:
            if zmin is not None: p = _clip(p, (-1e3, zmin), (1e3, zmin), True)  # (f19) a race end, as warne_cap
            if len(p) < 3 or abs(_area(p)) < 1e-4: continue
            pts = [(*pol(s['b'], r), z) for r, z in p]; mb.face(pts, 'conc_grey'); mb.face(pts[::-1], 'conc_grey')


RACE_WALLS = {}  # (f19) each race end's wall line (bearing: (wall at radius r, the pit's back r)), for the back lip's rail


def race_end(mb, A, B):  # (f19) at a step between the race and its seat side: that side's wall (race_wall), and the pit's
    # lip height, under which the step's own end wall is left out; None at any other step
    q, s = (A, B) if A.get('s3x') else (B, A)
    if not q.get('s3x') or s.get('s3x'): return None
    race_wall(mb, s, q); return -4.2 + (WAR_L1T_N - WAR_RACE_ROWS) * PON_L1T_PROF[1]


def _s3r(s):  # (f19) a race section with its L1 back (S[3]) as the stand's, for a race end's end wall: the pit is race_wall's
    return dict(s, S=[*s['S'][:3], s['s3x'], *s['S'][4:]]) if s.get('s3x') else s


def _face_to(mb, f, m, n, uv=None):  # (f19) one face shown along n (its corners turned if need be); none without area
    P = np.array(f, float); c = P.mean(0); w = np.cross(P - c, np.roll(P, -1, 0) - c).sum(0)
    if np.linalg.norm(w) < 1e-6: return
    if w @ np.asarray(n, float) < 0: f, uv = f[::-1], (uv[::-1] if uv else None)
    mb.face(f, m, uv=uv)


def race_rail(mb, p, q):  # (f19) R2's thin dark line on the race's wall tops: tier_rail_po's bar (its face's top 0.06 m)
    return  # (16 Dec f19, ORCH) off: from his f19 camera this black band read as a see-through seam along the race's walls
    # 0.04-0.10 m over the nosing line p -> q, just over the step tips as R2 reads it
    L = math.dist(p, q); lo, hi = -0.20, 0.10
    mb.face([(p[0], p[1], p[2] + lo), (q[0], q[1], q[2] + lo), (q[0], q[1], q[2] + hi), (p[0], p[1], p[2] + hi)],
            'tier_rail_po', uv=[(0, 0), (L / 1.5, 0), (L / 1.5, 1), (0, 1)])


def race_wall(mb, s, q):
    """(f19, ORCH 01:47: copy R2's race) one side wall of the race at the Warne's SW end, at the step between its seat
    side s and the race q. R2 (2022; x 120-720 y 1990-2240): the two walls stand parallel, not on the bowl's radii (those
    drew a wedge 0.9 m wider at its back than its front, ORCH 00:56 f19); each wall's top steps with the rows beside it
    (their treads run on to it) and a thin dark rail runs along their nosings. Each wall runs from its seat side's front
    corner along the race's middle bearing; the seat side's rows run on over the sliver between their radial end and
    the wall (0.45 m at most at the back: no seats there)"""
    k, nc = 3, WAR_L1T_N - WAR_RACE_ROWS; be = s['b']; (ra, za), (rb, zb) = s['S'][2][:2], s['S'][3][:2]
    pf = row_prof(be, k, race=True); n, dH, lip0, lift = prof_fit(be, k, ra, za, rb, zb, pf); R = prof_R(be, k, pf, n)
    bm = 0.5 * (WAR_RACE[0] + WAR_RACE[1]); F = np.array(pol(be, ra)); u = np.array(pol(bm, 1.0)); fu = float(F @ u)
    W = lambda r: tuple(F + (math.sqrt(max(fu * fu - float(F @ F) + r * r, 0.0)) - fu) * u)  # the wall at radius r
    rl = q['S'][2][0] + nc * PON_L1T_PROF[0]  # the pit's back wall (the race block's ra_)
    re = max(ra + nc * dH, rl) + 0.02
    out = pol(be, 1.0); c = np.array(pol(bm, ra)) - F; nw = c - (c @ u) * u  # into the race
    for j in range(nc):
        zf, zt = prof_z(za, j, R, lip0, lift); r0, r1 = ra + j * dH, (re if j == nc - 1 else ra + (j + 1) * dH)
        a0, a1, w0, w1 = pol(be, r0), pol(be, r1), W(r0), W(r1)
        _face_to(mb, [(*a0, zt), (*w0, zt), (*w1, zt), (*a1, zt)], 'tread_dark', (0, 0, 1))  # the row on to the wall
        _face_to(mb, [(*a0, zf), (*w0, zf), (*w0, zt), (*a0, zt)], 'tread_dark_riser', (-out[0], -out[1], 0))
        _face_to(mb, [(*w0, -4.2), (*w1, -4.2), (*w1, zt), (*w0, zt)], 'conc_grey', (nw[0], nw[1], 0))  # the wall, its step
    z0 = prof_z(za, 0, R, lip0, lift)[1]
    race_rail(mb, (*W(ra), z0), (*W(re), z0 + (re - ra) / dH * R))
    RACE_WALLS[round(be, 4)] = (W, rl)
    L_, R2_ = RACE_WALLS.get(round(WAR_RACE[0], 4)), RACE_WALLS.get(round(WAR_RACE[1], 4))
    if abs(be - WAR_RACE[1]) < 1e-6 and L_ is not None:  # the pit's back lip, wall to wall, at its row's nosing
        zl = -4.2 + (nc + 1) * PON_L1T_PROF[1]
        race_rail(mb, (*L_[0](L_[1] - 0.03), zl), (*R2_[0](R2_[1] - 0.03), zl))


def polar_of_poly(P, bs):
    """outermost radius where each bearing's ray crosses polygon P (list of xy); nan if none"""
    P = np.array(P, float); out = np.full(len(bs), np.nan)
    A = P; Bq = np.roll(P, -1, 0)
    for i, b in enumerate(bs):
        d = np.array(pol(b, 1.0)); best = np.nan
        for a, c in zip(A, Bq):
            e = c - a; M = np.array([[d[0], -e[0]], [d[1], -e[1]]])
            if abs(np.linalg.det(M)) < 1e-9: continue
            t, s = np.linalg.solve(M, a)
            if t > 0 and 0 <= s <= 1: best = t if np.isnan(best) else max(best, t)
        out[i] = best
    return out


def facseg(b):
    b %= 360
    for s in D['facade']:
        if s[0] <= b < s[1]: return s
    return D['facade'][-1]


def sec_tab(name, default):
    return periodic(D[name]) if name in D else (lambda q: default)


SEATK = {3: 't1', 7: 't2', 11: 't3'}
ROW = 0.8  # row pitch up the rake (horizontal), as the painted rows had
# (s2) one row profile per tier per stand, (going, rise) in m, the same along the whole stand: rows climb from each
# section's front at these steps and end where the tier runs out (a flat landing to its back), so a row is the same
# height in every strip. Per-strip row counts (depth / ROW) gave neighbouring strips different rises: rows broke and
# overlapped at 22 of 63 strip joins on the Ponsford's L3 (the director's "seats in ponsford look crazy", step1/seams.py).
# Ponsford (photo R2, po_seats/pitch2.py, fitl3.py): L3 35 rows ribbon to parapet, rows 0.895 of the old 0.81/0.585 in
# every window (no curve), the top tread under the wall's top (stand_top, z 35.3) -> 0.65 / 0.514; L2 14 rows (0.81 of
# the old size) over its 4.0 m -> 0.60 / 0.2857; L1 unreadable in R2 (blur, dark under L2): its old even rows.
# Olympic, Warne: each tier's old bulk rows (no photo read here): named on the s2 board. The Warne's L2a: its 6 rows
# (photo 07 shows the 6th at b215-228) in its lowest height, 1.74 m at the SW end under e6's raised lip (1.85 elsewhere:
# a 0.11 m step at the back there); its rise from 1.85 lost the SW end's 6th row.
ROWPROF = {('P', 3): (18.5 / 23, 5.3 / 23), ('P', 7): (8.4 / 14, 4.0 / 14), ('P', 11): (0.65, 0.514),
           ('O', 3): (18.5 / 23, 5.3 / 23), ('O', 7): (8.4 / 11, 4.1 / 11), ('O', 11): (22.04 / 28, 19.2 / 28),
           ('W', 3): (18.5 / 23, 4.55 / 23), ('W', 7): (4.6 / 6, 1.735 / 6), ('W', 11): (17.5 / 22, 11.75 / 22),
           ('WR', 11): (0.795, 0.49)}
# (b3) the Warne's L3 from photo R2 (wfit.py, 43fdc94f's 09:57 ruling): 28 rows at a 0.49 m rise (R2's 27 row lines,
# rms 1.05 px), the first tread 0.21 m over the one-rise line (19.55 at the SW end: R2's pale balustrade top, display
# y 1350 at x 330), so the front riser is that 0.70 m balustrade. R2 can't fix the going (0.64-0.84 all fit within 1.3
# px): it shrinks from 0.795 to fit the rows from the rail to the back wall (r 102.56 to 124.2: 0.773 at b230), a choice.
# Only in the roof's lifted zone (43fdc94f 10:08/10:13: the roof builder's back soffit lift, b 223-238.6; the stand ends at
# the slot, 235.37): west of it the rows stay as they were, and at the seam (223.0) each side's rows are closed side-on
WARNE_R2B = (223.0, 236.0)
WARNE_L3LIFT = 0.21
WARNE_L3_TOPDZ = 1.0  # (C) the top tread at least this far under the back: two rows out. R2's seat tops meet the wall's
# foot line (display y 926.5 / 933.5 / 941 at x 320 / 440 / 560); one row out (i9a) left them 9.5 / 12.5 / 17 px high
# after the zero: a seat back 0.8 m in front of the wall shows ~15 px higher than the wall at the same z from R2's low
# spot, so the top seat back sits at z ~28.4 (r ~123.4), not the wall foot's 28.9
# (b3) L3's back (its top tread's height, m above the turf) per bearing: R2's 28th row at the SW end, under the roof
# builder's lifted back soffit (h ~35.1 at r 124.2, its end silhouette in R2); 07's 30.35 elsewhere
# (i12, 43fdc94f 20:48: seat tops judged per column, |photo - game| <= 3 px) R2's top seat edge falls 15.9 px over display
# x 300-560, i11's 7.9 (it stood -4.3..+3.8 px, a tilt). Per column (photo - game) / 41 px per m at the top row (b3
# seattop11b.py, the probe's top seat b 229.48-232.38, r 122.3) is a line in bearing: dz = -0.0710 (b - 231) - 0.0009 m,
# sd 0.008 m (0.3 px). The front row stays; the rise of the Warne's L3 rows (the 'WR' zone) carries dz / rows, so the top
# row moves dz and each row below its share. Held at the measured ends (229.48, 232.38): no photo column past them
WARNE_TOP_FALL = (-0.0710, 231.0, -0.0009, 229.48, 232.38)
WARNE_L3BH = [(223.3, 30.35), (226.0, 32.8)]  # 2.33 m under the roof's soffit at r 124.2 through its ramp (223-226)
WARNE_L3WT = [(222.99, 0.0), (223.0, 32.38), (226.0, 35.23)]  # (b3) its back wall's top there: 0.1 m into the roof's lifted soffit
PON_LIP0 = 2  # (b3) the Ponsford's L3 front row one rise under its lip, sunk behind the balustrade (photo R2)
PON_L3_ROWS = 35  # (s2) R2's rows from the ribbon to the parapet: the Ponsford's L3 back follows them (b250-298)
# (b3 seam) under the SW screen the rows keep the stand's own 0.65 going and run in under the housing's fascia: R2's row
# period there is the stand's (16-17 display px at x 1700-1900; the 0.44 going that met the housing at r 120.5 drew
# 18-19) and its seat tops meet the fascia's foot in one line (1078-1088 at x 1000-1850; the game's 1060-1066). The
# same rows at the 0.65 going (top tread 24.40) end at r ~123.1-123.4, their back here; the housing's underside over
# them (SW_SCR_UNDER), its frame under the fascia gone. Under the short tower (b 248.25-249.75) the stand's whole L3
# (R2: its rows to the tower's foot, 1017, and on up behind it), so no end wall at the screen's end (the pale sliver)
SW_UNDER_RB = 123.4
SW_SCR_UNDER = 26.5  # the seat check's headroom (2.0 m) over the top tread, 24.40
SW_SHORT = (248.25, 249.75)
# (j15 bank, 43fdc94f 15 Dec 08:30 / 08:52) under each end screen's housing (the roof's r3_numbers: span hb, facing bc)
# L3 is 16 rows at 0.80 m, measured along the facing (d), from the slab front d0 to d0 + 12.8, then a 2.25 m walk to the
# face; L1 / L2 as they were. The rows keep the Ponsford L3's sunk front row (PON_LIP0). (ORCH 09:58, ruling 3's band)
# their rise 0.475, not the Ponsford's 0.514: photos 07 and R2 put 2.0 m (R2 +0.72 m) of dark windows between the top
# row's seat tops and the screen's foot (26.30, held) where 0.514 left 1.45; R2 counts 16 rows, so the count stays and the
# rise gives. The 16th tread at 23.85, the walk behind it level to the face. The lip foot's 0.4 m lean as the tier's; the box
# storey's glass stays where it was, the lip's underside (recess_soffit) over it. The back wall (the roof's fascia tile,
# scr_fascia) from the walk up to the housing's fascia foot, BANK_WALL in front of the face. The stairs stay the stand's
# own (c1's 236.63 / 244.3 with their white boxes): R2 face-on and photo 07 show two inside the city-end bank (ORCH 09:30,
# over the three from straight above). BANK_R0: the rise the stairs' landings were fitted at (b1p, R2's boxes 2-3 rows
# under the top); in a bank the landing band keeps its rows (bank_g), from the lip at BANK_ZL
BANK_ON = True
BANK_N, BANK_G, BANK_R, BANK_WALL, BANK_SPAN = 16, 0.80, 0.475, 0.03, 15.05  # SPAN: d0 to the face (both ends)
BANK_R0, BANK_ZL = 0.514, 17.2
# (j15 b2m, ORCH 12:05 item 4, the one rise set) photo R2's band from the LED's foot to the top row's seat tops is 50-55 px
# (photo y 1031-1039 to 1081-1089, x 1100-1800); b2m's 68-70 (render 991-999 to 1060-1067): the top row ~0.36 m low (41.3
# px/m), and R2's two rows over the box top (42 px) were ~1.3 in b2m (27 px). 14 rises from the lip to the top tread:
# 0.475 + 0.36 / 14 = 0.50 (the top tread 23.85 -> 24.20; the boxes and landings stay on their rows, bank_g)
BANK_R = 0.50
# (D, ORCH 15 Dec 20:48) Punt Road: photos 03 (2017) and 10 (2023) show the stands' levels running on under the screen's
# Warne-side glazed column (its glass from the screen's top down to L3's back), L3's raked end beside the bank's rows,
# L2 and the box storey straight through: no notch cut to the ground there (the notch drew a bare 15 m grey end wall
# beside the scoreboard, survey g5). The column stays (screens_all), behind L3's back row (r 120.5 v its front 124.3)
NE_NOTCH = False
BANK = {'SW': dict(hb=(235.6, 248.25), bc=237.0, d0=107.95, face=123.0, foot=24.95, ),
        'NE': dict(hb=(55.75, 68.4), bc=62.075, d0=108.78, face=123.83, foot=24.7)}
ROWPROF[('PB', 11)] = (BANK_G, BANK_R)
# (j15 bank, ORCH 09:30 ruling 2) no step at the bank's end: photos 07 and R2 show its front running straight on past the
# short tower. The bank's front line (d0) meets the Ponsford L3's own front only at b ~255.5, past the tower, so across
# the tower the front and the rows' going blend evenly from the bank's to the stand's (each row at its own height, the
# rows the stand's from there up behind the tower). On the 0.5 deg section grid the step copies hold a section's own
# points at the span's ends (248.25 its first, the roof step 249.75 its last), so the blend runs over the sections
# 248.5 (the bank's line, t 0) to 249.5 (the stand's, t 1); no end wall at either end. 'blend': (end, t0 bearing, t1 bearing)
BANK['SW']['blend'] = (248.25, 248.5, 249.5)
# (j15 b2m, ORCH 12:05 item 1) the blend runs on to where the bank's line meets the stand's own lip, 256.5 (the lip there
# 114.49, the line 114.52; it rises 113.59-114.60 over 249.5-257.5, so not 113.8's 255.4): photo R2's sign band (66
# columns, b 237.8-254.6) is ONE straight line in plan, the bank's carried on (rms 2.1 px), where b2k's front stepped out
# to the stand's over 248.5-249.5 (6+ px off past b 250, the V). The front stays ON the bank's line (bank_front) the whole
# way; the going, rise and lift blend over it as before, so rows 0-15 meet the stand's own there; rows 16+ the stand's
BANK['SW']['blend'] = (248.25, 248.5, 256.5)
# (j15 bank, ORCH 09:30 ruling 1) Punt Road, in no photo: the city end's layout mirrored about the housing's centre line,
# its own numbers. Its front line meets the Olympic L3's own front only at b ~52.7, past its short tower (54.25-55.75),
# so the same even blend across the tower: 55.5 (t 0) to 54.5 (t 1). There the stand's own rows are steeper (the 'O'
# profile, 0.686 rise, front row one rise over the lip) than the bank's (0.514, front row one rise under it): the rise
# and the rows' height off the lip blend too (bank_rl), so each row climbs evenly from the bank's height to the stand's
BANK['NE']['blend'] = (55.75, 55.5, 54.5)
# (j16 f08/f09, ORCH 01:58) no blend at Punt Road: over 1 deg (55.5-54.5) the rise jumped from the bank's to the stand's,
# each section's rows at their own heights, so the rows' ends stood as a saw of bare grey blocks with seats no stair
# reached (director's f08/f09). The bank's own rows (same risers) run on to the short tower's edge (54.25, the housing
# frame's end) and end there in the bank's end wall (step_pairs' cap at its hb end); the L3 aisle at 54.7 is their stair
BANK['NE'].pop('blend', None)
ROWPROF[('PBT', 11)] = tuple([ROWPROF[('P', 11)][0], BANK_R])  # its own object: the profile is told apart by identity
BANKX = {}  # (j15 bank) section bearing -> (t, the bank's line, the stand's own lip), filled by the section loop


def bank_of(b):  # (j15 bank) the bank holding bearing b; half-open, so a step's far copy is its neighbour's
    if not BANK_ON: return None
    return next((k for k, v in BANK.items() if v['hb'][0] <= b % 360 < v['hb'][1] and v.get('on', True)), None)


def bank_blend(b):  # (j15 bank) (bank key, t) where a bank's front blends into the stand's beside its end, else None
    if not BANK_ON: return None
    for k, v in BANK.items():
        if not v.get('on', True) or 'blend' not in v: continue
        e, b0, b1 = v['blend']; lo, hi = min(e, b1), max(e, b1)
        if (lo < b % 360 <= hi) if e < b1 else (lo <= b % 360 < hi):
            return k, min(1.0, max(0.0, (b % 360 - b0) / (b1 - b0)))
    return None


def scr_fascia_uv(b, r, z):  # (j15 bank, roof 6be6c9b3 15 Dec, ORCH 09:30 ruling 3) the housing fascia tile at a point of
    # the bank's back wall: u = (e - lc + 14) / 28 across the housing (screens_all's frame, e the bearing-increasing axis,
    # lc the LED's centre: roof 10:05, the windows are symmetric about it, city end 10.51, Punt Road 0), v =
    # (z - (zf - 3.0)) / 3.0, so v 1 is the LED's foot (the tile's head line) and the tile runs 3 m down
    s_ = next(s for s in D['screens'] if s['b0'] <= b % 360 <= s['b1'])
    kb = math.radians(s_.get('bc', 0.5 * (s_['hb0'] + s_['hb1']))); x, y = pol(b, r); lc = (s_.get('setback') or {}).get('ec', 0.0)
    return (x * math.cos(kb) - y * math.sin(kb) - lc + 14) / 28, (z - (s_['zf'] - 3.0)) / 3.0


def bank_x(b):  # (j15 bank) BANKX at bearing b, between the two sections either side of it (an aisle's own bearing)
    STEP = D.get('step', 0.5)  # the bowl's section grid (bowl_all's)
    f = (b % 360) / STEP; a = BANKX.get(round(math.floor(f + 1e-9) * STEP, 4)); c = BANKX.get(round(math.ceil(f - 1e-9) * STEP, 4))
    if a is None or c is None: return None
    u = f - math.floor(f + 1e-9) if abs(f - round(f)) > 1e-9 else 0.0
    return tuple(p + u * (q - p) for p, q in zip(a, c))


def bank_rl(b):  # (j15 bank) a blend section's (rise, lift): the bank's rise to the stand's own, and the rows' height off the
    # lip from the bank's (row PON_LIP0's tread on it) to the stand's own (its lip0): prof_z's tread at za + lift + (j + 1 -
    # PON_LIP0) * R, so at t 1 each row j stands where the stand's own profile puts it
    x = bank_x(b); own = row_prof(b, 11, bank=False)
    if x is None or own is None: return (BANK_R if bank_of(b) is not None or own is None else own[1]), 0.0
    lp_own = PON_LIP0 if own is ROWPROF[('P', 11)] else 0
    R = BANK_R + x[0] * (own[1] - BANK_R)
    return R, x[0] * (PON_LIP0 - lp_own) * R


# (j15 b2j, ORCH 10:58 item 1) a blend blends ONLY the bank's 16 rows: above them the short tower keeps its own rows, as
# in c1 (R2's right end: seats rising past the bank's top beside the screen). b2i blended every row, so the blend's top
# row stood at 31.6 m at 248.5 (c1 35.1) and a seat floated at 249.50. Rows 0-15 at the blend's (going, rise); from row
# 16 the stand's own going (its fit from its own lip) and rise, on from row 15's back and tread. hi = (own going, own rise)
def pbt_hi(b, k, za, rb, zb):  # a blend section's upper rows (going, rise), else None
    x = bank_x(b); own = row_prof(b, 11, bank=False)
    if k != 11 or bank_of(b) is not None or x is None or own is None: return None
    return prof_fit(b, k, x[2], za, rb, zb, own)[1], own[1]


def pbt_r(x, a, d, hi, i=0):  # row x's front (i 0: a the tier's front, d the going) or its uniform height (i 1: a za, d
    # the rise) on a blend's two-part rows; x may be fractional. hi None: a + x * d, as every other tier
    return a + x * d if hi is None or x <= BANK_N else a + BANK_N * d + (x - BANK_N) * hi[i]


def pbt_z(za, j, R, lip0, lift, hi):  # prof_z on a blend's two-part rows: from row 16 the own rise, its lift set so row
    # 16's riser starts on row 15's tread
    if hi is None or j < BANK_N: return prof_z(za, j, R, lip0, lift)
    return prof_z(za, j, hi[1], lip0, lift + (BANK_N - lip0) * (R - hi[1]))

# (i12, 43fdc94f 20:49: glass column top +16 px) the short tower's glazed front (twr_front, r 120.93) ends on the right at
# b 249.53 in one vertical line; R2's glass is cut by a dark curved member that comes in from the right toward the top:
# its right edge at display y 460 / 480 / 540 / 600 / 700 / 780 is x 2023 / 2026 / 2035 / 2035 / 2037 / 2038 v the
# game's 2038-2039.5 (b3 q12 read: per-row falling edge, contrast > 150). As (z, bearing cut in from 249.53), 0.0116
# deg per px at r 120.9 (probe): held at the top (no readable row over 460)
# (C, 43fdc94f 13 Dec 21:50) the paint choices fitted on R2 (a night photo: its colours are not paint evidence) held at
# main's until a sunlit fit: the Ponsford/Olympic stairs' aisle_light, the stand-top cap's concrete
PAINT_R2 = False
# (j15 item 7, 43fdc94f 15 Dec 03:46) the Ponsford's and the Olympic's aisle stairs, every level, the existing pale
# aisle_light (176, 178, 174), 0.93 of their seats: Commons "MCG ground 04" and "MCG ground 03" (2015, overcast, CC BY-SA
# 4.0, SuperJew; Helper 46718735's ponsford_stairs read: the stairs 0.75-1.0 of the seats in linear light, neutral grey,
# never dark; the game's aisle_dark was ~0.19). R2 (night) is a check only. Not PAINT_R2's other choice (the cap)
STAIR_LIGHT_PO = True
# (j15 j11, 43fdc94f 06:58) the Ponsford's stairs painted PER TIER toward ground 04 (stair / seats in linear light ~0.8 on
# L1, ~0.9 on L2; its read 0.74-0.84 and 0.84-0.99, neutral): one aisle_light read 1.16-1.31 on L1 and 0.59-0.67 on L2
# in j10's overcast R2 frame (the tiers' seats differ in colour). aisle_po1 (149, 145, 139), aisle_po2 (201, 215, 211)
# = aisle_light x target / measured per channel, linear (paint.py). L3 and the Olympic keep aisle_light (not measured)
STAIR_PO_TIER = True
SW_GLASS_EDGE = 249.53
SW_GLASS_CUT = ((31.9, 0.0), (33.3, 0.010), (34.3, 0.026), (36.25, 0.040), (37.7, 0.055), (39.15, 0.154), (39.6, 0.191), (40.4, 0.191))
SW_FASCIA_FOOT = 24.95  # R2's band under the face 1036-1087 (51 px; the 1.6 m fascia drew 60)
# (b4 item 4) the Ponsford's L1 and L2 as photo R2 shows them (b 238-256 by rays at display x 1000-2600; R2's frame ends
# at 258). L2's front band sits on R2's pixels (photo 1845-1885 v 1842-1878), but its rows stood ~25 px high: back row
# top 1640 v R2's 1666, front row ~1801 v ~1826, 0.52-0.58 m at the game's radius. So the whole tier drops two rises
# (0.571; its front row one rise under the lip, seat tops just over the band, as R2) and so does its back floor (the box
# level's floor: R2's back wall 85 px tall v the game's 50), the box's wall and soffit staying where they were. Its front
# rail R2's thin bar on the band (~1828), not the 1 m rail. L1's top seat: R2 1952 at every column v the game's 2004:
# with L1's own rake kept, 4.55-4.70 m more L1 under L2's deck, 6 rows (top tread z 2.48), then a 2 m walk to R2's
# concourse wall (its rail at ~1940 = z 3.4 at r 109), its ceiling rising to 4.6 at the back (hidden behind the band from
# R2: the band's foot reads z 4.76 at r 111) for the seat check's 2.0 m over the top tread. R2 can't split depth from
# height: a steeper L1 with fewer rows draws the same pixels; the rake kept is a NAMED CHOICE. Rendered (i4a): 6 rows put
# the top seat at 1940/1948/1955 (x 1150/1650/2250) v R2's 1950/1960/~1970, one row (~10 px) high: 5
PON_L12_R2 = (236.5, 258.5)  # where R2 shows it (measured)
# (b4, 43fdc94f 15:16) "one stand, one section": R2's section carried over the whole Ponsford bowl, off the Warne (its
# tower at 235.6) to the MCC's join, fading with the box storeys over the join's ramp (298.5-304.5), so no seam. Beyond
# b 258 it is R2's section carried, NO PHOTO
PON_L12 = (230.0, 305.0)
# (i12, 43fdc94f 20:49: L1 top row +8 px) R2's L1 top seat edge v i11d per readable column (x 1000-1300, 1650-1850, 2000;
# up-step under the rail, b3 l1 read): the game 7.0-9.5 px high, median ~8; one row out (0.804 back, 0.230 down) moves it
# 8.8 px at every column (b 239-250): R2 has one row fewer under the deck. Carried to 305 with the section (no photo)
PON_L1_EXT = 4
PON_VOID_U_EXT = 5  # (i12c) the L1 row count the lower recess's back-wall pattern was placed with (box_faces)
PON_L2_SINK = 2
PON_VOID_CEIL = 4.6
PON_VOID_WALK = 2.0
# (b5) i5 moved L2's front 1 m nearer the pitch (down 0.065 along R2's rays); 43fdc94f 16:24: REVERTED, the light's
# rows-20/21 evidence for it went through a retired map (VOID); the reach is i4c's (the 13:04 ruling, deck stays)
PON_LIP_FWD, PON_LIP_DZ = 0.0, 0.0
# (b5 round 2) the L2 front block down to R2, measured against the fence-to-grass line in each image (no map; 43fdc94f
# 16:35): at photo x 1044/1364/1804 the band top stood 15.5/16/15.5 px high, the lip (the deck's lower front edge)
# 12.5/13/12.5, the rail 13 (x1364), at 0.0205 m/px; L2's rows stay (their back seat on the photo's by the same measure)
PON_TOP_DZ, PON_LIP2_DZ, PON_L2_RAIL_H = 0.325, 0.265, 0.385
# (C, 43fdc94f 18:09) the rail 0.36 -> 0.385: sub-pixel reads on i8 put it low at all 10 columns (median -1.60 px);
# it stood 15.0-16.0 px over the band top v R2's 15.8-17.3 (one shared bias, b3/rail_sub.py)
PON_BALUS_H = 1.28  # (B2) top raised 0.18 m to R2's rail (check A)
# was 1.1: # (b5) R2's black balustrade at the concourse edge behind L1's top row: its top at display y 1937-1942
#                    (x 1450) = y 3.37-3.40 over the walk at 2.25-2.3
def pon_lip_taper(b):
    """(B, 43fdc94f 17:38) R2's band runs shallower at the right end (39.2 px tall at x 2600 v the game's 42): the lip up
    0 at b 250, +0.05 m at b 253, +0.07 m at b 258, held at 0.07 past b 258 (no photo there; held, not sloped on)"""
    b %= 360
    if b <= 250.0 or b > 305.0: return 0.0
    if b <= 253.0: return 0.05 * (b - 250.0) / 3.0
    if b <= 258.0: return 0.05 + 0.02 * (b - 253.0) / 5.0
    return 0.07




def pon_l12_w(b):  # (b4) R2's L1/L2 section's weight at bearing b: 1 on the Ponsford bowl, 0 on the Warne and the MCC
    if not (PON_L12[0] <= b % 360 < PON_L12[1]) or warne_w(b) > 0 or in_mcc(b): return 0.0
    return 1.0 - mcc_join(b, 0.5)[0]  # the bowl's STEP (mcg.json has no 'step')


# (j15 TRIAL, 43fdc94f 07:38 + 07:35) R2's L1 as R2 has it: 32 rows from the fence walk, the same top (the concourse
# balustrade on its R2 line), so ~12 rows run on under L2's deck. R2 29.4-32.9 rows rail to fence v the game's 23-24
# (trial/rowcount.py); the rise that keeps the balustrade's R2 line at the 0.82 m going 0.2013 (trial/fitR.py,
# 0.2012-0.2015 over b 237.5-258). The walk behind, then the back wall 3.0 m to the deck's underside: R2's slot (pale
# walls, glass, dark doorways) cast on it (trial/backcast.py, paint void_back_t). One trial section: the Warne's end to
# 272.75, between the 269.9 and 275.9 stairs, where an end wall closes it (pon_l1t_cap)
PON_L1T_ON = True
PON_L1T = (235.37, 272.75)
# (j15 L1 span 1, ORCH 12:12 + 19:55) the trial's section round the Ponsford to the MCC join's start (298.5, where its
# L1/L2 section starts fading into the MCC's): photo 02 (2016, from the Warne's front rows) shows the same L1 over
# 272.75-298 as R2 over 236-258: its top row well under L2's deck, a tall dark walk and back wall over it with lit glass
# and doors, a dark doorway box at each stair's head. Rows, walk and wall copied from the trial (R2 measured; 02's rows
# too far to count, ~2 px each). The end wall at 298.25, between sections
PON_L1T = (235.37, 298.25)
PON_L1T_N, PON_L1T_PROF, PON_L1T_CEIL = 32, (0.82, 0.2013), 3.0
ROWPROF[('PT', 3)] = PON_L1T_PROF
# R2's doorway where each L1 stair ends (zoom x 1400-1640 y 1990-2110 cast on the 246.8 stair's rows, trial/vomz.py): the
# stair's last step row 18, a face at row 19's front: the doorway 1.15 m wide and 0.69 m high to the sign band (0.22 m),
# the white panel 1.74 m wide to 1.54 m over the landing, dark walls either side out to 2.1 m from the stair's line and
# 1.32 m high with the next rows' seats on them; the stair on from row 26 (R2: dark steps over the panel)
PON_VOM = dict(jv=19, rows=6, rows_c=7, w=1.15, h=0.69, sign=0.22, ht=1.54, pw=1.74, ww=0.87, hw=1.32, depth=1.2)
# (16 Dec, ORCH 02:32) ww 2.1 -> pw / 2: R2's photo has seats right up beside the box's white cheeks, no dark wings
# (16 Dec, ORCH 01:44, his f13/f14 "people meant to walk through here?") a walk-through vomitory behind R2's face: the
# stair runs straight up to the sill (R2's photo: the steps into a short doorway, no well; a well in front, lv4, showed
# from R2 as a doorway 2.5x taller, r2_well_evidence.jpg); behind the 0.3 m panel (VOM_PT) the steps drop inside to a
# floor 2.1 m under the lintel, a dark tunnel VOM_LEN back under the rows; the 7-row white lid out, the rows over the
# tunnel from the first whose tread clears its ceiling (VOM_TUN rows cut under a landing). The rows' cut VOM_CUT inside
# the tunnel's walls (a leaning aisle's cut, square to its row, stood off its walls: a green fleck through the slit, lv4)
VOM_WELL, VOM_TUN, VOM_HW, VOM_LEN, VOM_PT, VOM_CUT = 0, 3, 0.6, 5.0, 0.3, 0.06
VOM_LIT = 3.5  # (16 Dec) the tunnel's first 3.5 m pale (R2: the doorway's inside a lit tan wall), dark beyond
MCC_VOID_F = (316.9, 318.9)  # (16 Dec lv4c, ORCH 03:00) the MCC end's void wall seen through the gap at the head of
# its stair (f17: b 317.12-318.78, rays): no light reaches it (2, 5, 9 against photo 01's 61, 65, 72), so it is its own
# material, lifted in GroundModels' MATERIAL_FIX; the rest of the void keeps mcc_void
# (j15 L1 span 5) photo 05 (2024): a doorway box at the head of every Warne L1 stair it shows (187.3-220.1), a panel ~4
# seats wide over a dark doorway, dark walls either side, two rows of seats over it (p05_box1/2): PON_VOM's box, its block
# the rows under the top two. The Warne's L1 there: 23 even rows, top tread z 0.35 (rise 4.55 / 23). To the box storey
# (228.67): its 231.1 stair is out of 05's frame. The panel white as the trial's (05's is a red sponsor panel: colour)
WARNE_VOM = dict(b=(70.25, 228.67), top=2, n=23, rise=4.55 / 23)  # (spans 3-4, builder 2) from 70.25: its boxes on spans 3-4's stairs too (05: the same box over every Warne L1 stair)
# (j15 L1 span 1 b2p) photo 02 (j15w/l1 grid_b2o*): over 255-298 L1's seats end at its doorways' tops (render y 1051-1058
# v b2o's 32-row top seats at 1036-1040), and the walk's lit back-wall glass shows down to y 1042, which 32 rows' top seats
# would hide. So 26 rows (0-25: the doorway's last row the top one) from the old trial end (272.75, between the 269.9 and
# 275.9 stairs), its end wall now the row step. R2's 32 (236-258) kept short of it.
# (b2r, ORCH 20:35 #2) photo 02 shows ~26 rows over 255-272 too: the step moves to 255.4, mid-bay between the 253.2 and
# 257.6 stairs as 272.75 was (R2's 32 kept on 235.37-255.4)
PON_L1T_N2 = (255.4, 26)
# (b2r, ORCH 20:35 #1) the walk's back wall on every L1 span: walk_dark, dark as photo 02's shaded walk with a few small lit
# windows (j15w/l1/paint_walk.py: 0.28 of the seats' tone, 2.3 % lit panes), one tile 30 m along at r 100
TILE.setdefault('walk_dark', (30.0, 3.0))
# (j15 L1 span 2, ORCH 19:55) the Olympic: R1 (2022, its camera unsolved) shows the Ponsford's L1: rows on under a thin
# L2 lip into a dark walk with a glazed back wall, L1's stairs on L2's lines. No solved photo sees it: span 1's section
# copied (26 rows, the walk, the wall, the doorways), L2's front block a lip OLY_LIP deep (R1; it was a 4 m wall down to
# L1's floor at 22-54), from the MCC join's end (21.5) to the tower's notch (68.5); the L1 stairs on L2's aisles (mcg.json).
# (b2r) it ends on the NE bank's step (68.4): at 68.25 (no step) the strip to 68.4 lofted 26 rows into 23 (3 sunk seats)
OLY_L1T, OLY_LIP = (23.3, 70.25), 0.9  # (16 Dec) from the t1 aisle at 23.3 (it was 21.75: a step mid-bay); (16 Dec,
# f27/f05) on to the Warne's step at 70.25 (it was 68.4, the NE bank's old step: the strip 68.4-70.25 kept the old section,
# a sky slit and a column off the rows on L1, L2 1.4 m over the Olympic's rows with a stepped open end; photo 03: the
# Olympic's rows run on to the Warne's grey side)
# (j15 L1 spans 3-4, builder 2 49520328, ORCH 20:10 + 20:45) the Shane Warne Stand from the Olympic's end to span 5's
# start (photos 05, 10, 07): its L1 as the Ponsford's: rows on to a walk under L2a's lip, its back wall dark (05: small
# lights, columns) and a doorway box at each stair's head with two rows of seats over it (05, as span 5: WARNE_VOM).
# 23 rows at the trial's going and rise, their top the stand's own (rf + 20, 0.35), as span 5 (05 ~21-23, 10 ~22-23,
# 07 24: the middle). The trial's 2.0 m walk, the back wall to 3.0 m over it in walk_dark (ORCH 20:35), the ceiling to
# L2a's lip (its underside line unmoved). Stairs on L2a's stair lines (05: each L1 doorway under an L2a stair, ~6 deg
# apart, mcg.json t1). Span 4's: the median of 05's (render-scaled), 07's and the stand's bay grid (mcg.json trusses),
# 07 ~123.3 129.5 135.9 141.9 148.4, 05 ~124.5 130.5 136.5 142.3 148.5, grid 124.6 130.2 136.4 142.4 148.6 173.4 179.8:
# 141.3 and 147.8 moved up to 142.2 and 148.5 (both photos ~0.6-1 deg higher); 154.4-167.4 as they were (07 agrees). No centre rail (05: plain steps, doorway to fence; the 0.9 m bar floated over the seats where the
# near seat backs hid the stair, ORCH 20:45 g2_main_punt)
WAR_L1T, WAR_L1T_N = (70.25, 183.85), 23
# (j15 L1 span 5, builder 2, ORCH 21:12) on to the stand's end at the SW tower's slot (photos 07, R2): the same 23 rows
# (span 5 had them), the walk and its dark wall where the old grey recess stood (07: the walk's dark band and doorways
# carry on to the race), no centre rail. 07's sixth doorway one bay on from 220.1 (its signs ~6.0 deg apart: 226.1,
# mcg.json t1). From the 231.1 stair to the bank's side (235.37) R2 (2022) has the race: no seats, an open cut from the
# turf to the walk, pale side walls down the rake, a white lintel under the walk over a dark mouth (R2 x 175-620; at its
# front row the photo's stair and bank side meet the game's 231.1 and 235.37 within a few px)
WAR_L1T = (70.25, 235.37)
WAR_RACE, WAR_RACE_LINTEL = (231.65, 235.37), 1.0
# (j15 b2x, 7ae6a9b2's R2 evidence 21:53) R2's race is a pit in L1's FRONT rows only: its back WAR_RACE_ROWS rows run on
# over it to the back rail (R2 photo x 260-1060 y 1940-2025: 6 seat rows over the pit's lip, the stair beside it 17 steps
# to the lip), so 17 rows are cut. The pit's back wall: white over its top WAR_RACE_WHITE, the roller door below.
# (ORCH 22:12) only the top quarter white as R2 reads whole (the white to y 2135 is 0.43 of the wall, but the gantry
# across it, not modelled, puts its lower part in shade); the door race_door (w/paint_race_door.py): R2's shaded mid
# grey-tan, 0.6 of the white wall's tone, horizontal slats every ~0.06 m
WAR_RACE_ROWS, WAR_RACE_WHITE = 6, 0.25
TILE.setdefault('race_door', (3.0, 2.57))


def war_l1t(b):  # (j15 L1 spans 3-5) inside the Warne's copy of the section
    return PON_L1T_ON and WAR_L1T[0] <= b % 360 < WAR_L1T[1] and warne_w(b) >= 0.5


def war_race(b):  # (j15 L1 span 5) in R2's race at the Warne's SW end
    return war_l1t(b) and WAR_RACE[0] <= b % 360 < WAR_RACE[1]


# (b2t, ORCH 20:55 A + B) photo 10 (cam_p10f14; j15w/l1 s2_col_700, s2_col_1060, s2_punt_top): the Olympic's L2 (seats, front
# rail and block) sits 25 px (3.0 m at 8.1 px/m) under b2r's to 54.0 and 13 px (1.4 m) under it on the Punt Road end (54.5
# on, its own lower L2): L2 goes down as a block, its rake kept, and the storey of glass box fronts under L3's fascia opens
# over its back row (oly_suite, one face from L2's back floor to L3's lip, painted j15w/l1/paint_suite.py; on the NE bank
# it takes the box storey's place). The photo's red ribbon (L3's lip) runs on straight to the tower: the NE bank's L3
# (lip, its 16 rows, the walk) on the Olympic's lip line OLY_L3_LIP (it was 3.4 m higher, 25 px over the ribbon at 7.6 px/m)
OLY_L2_DZ, OLY_L3_LIP = ((54.0, 3.0), (54.5, 1.4)), 13.8
TILE.setdefault('oly_suite', (9.2, 1.0))


def oly_l2_dz(b):  # (b2t) the Olympic L2's drop at bearing b
    return float(np.interp(b % 360, [p[0] for p in OLY_L2_DZ], [p[1] for p in OLY_L2_DZ]))


def oly_l1t(b):  # (j15 L1 span 2) inside the Olympic's copy of the section
    return PON_L1T_ON and OLY_L1T[0] <= b % 360 < OLY_L1T[1] and warne_w(b) <= 0 and not in_mcc(b) and mcc_join(b, 0.5)[0] <= 0


def pon_l1t(b):  # (j15 trial) inside the trial section; (span 3) or the Warne's copy
    return PON_L1T_ON and ((PON_L1T[0] <= b % 360 < PON_L1T[1] and pon_l12_w(b) >= 0.5) or oly_l1t(b) or war_l1t(b))


def pon_l1t_n(b):  # (j15 L1 spans 1-2) the section's rows: R2's 32, photo 02's 26 from 272.75 and on the Olympic
    if war_l1t(b): return WAR_L1T_N  # (span 3) photo 05's 23
    return PON_L1T_N2[1] if PON_L1T_N2[0] <= b % 360 < 300 or oly_l1t(b) else PON_L1T_N


def row_prof(b, k, bank=True, race=False):  # (s2) a tier's (going, rise) at bearing b, None in the MCC (its own rows, row_z) and over its joins:
    # there the tier's front ramps 4.8 m down into the MCC's, so one profile's rows ended 2-4 m under the back (a wall)
    if k not in SEATK or in_mcc(b) or (warne_w(b) < 0.5 and mcc_join(b, 0.5)[0] > 0): return None
    s = 'W' if warne_w(b) >= 0.5 else 'P' if 180 <= b % 360 < 310 else 'O'
    if bank and k == 11 and s != 'W' and bank_of(b) is not None: return ROWPROF[('PB', 11)]  # (j15 bank)
    if bank and k == 11 and s != 'W' and bank_blend(b) is not None: return ROWPROF[('PBT', 11)]  # (j15 bank) its end's blend
    if s == 'W' and k == 11 and WARNE_R2B[0] - 1e-6 <= b % 360 < WARNE_R2B[1]: s = 'WR'  # (b3) R2's rows, the lift zone
    if s in ('P', 'O') and k == 3 and pon_l1t(b): s = 'PT'  # (j15 trial) R2's 32 L1 rows; (span 2) the Olympic's copy
    if s == 'W' and k == 3 and war_race(b) and not race: return None  # (j15 L1 span 5) R2's race: its floor flat on the
    # turf; (b2x) its back rows over the pit come from the race block's own seat_steps (race=True)
    if s == 'W' and k == 3 and war_l1t(b): s = 'PT'  # (j15 L1 span 3) the Warne's copy, at the trial's going and rise
    if s == 'W' and k == 3 and PON_L1T_ON and abs(b % 360 - WAR_L1T[1]) < 1e-6: s = 'PT'  # (f19) the bank's strip from
    # the Warne's end (warne_w 0.5 there): the bank's rows, as its next strip's (the Warne's old rows opened slits at 235.5)
    return ROWPROF[(s, k)]


def prof_rows(ra, za, rb, zb, G, R):  # (s2) whole rows of (G, R) that fit from a tier's front to its back
    return max(0, min(int((zb - za) / R + 1e-6), int((rb - ra) / G + 1e-6)))


def prof_fit(b, k, ra, za, rb, zb, pf):
    """(b2r2) a profiled tier at one section: (rows, going, lip0, lift); row j's tread at za + lift + (j + 1 - lip0) *
    rise (prof_z). The Ponsford's L3 (photo R2): round 2's front row on the lip, every row as it was, and (b3) one more
    row in front, a rise under the lip (lip0 2): R2's lowest seat band, its seat tops 12 px over the sign (display y
    1325-1337 at x 2400), where round 2 showed row 1's bare riser under the lip row's seat pans; the rows above move back
    one going (4.4 px lower each at R2's spot, the 4-5 px they stood high), the going shortened so the top row keeps
    its place. Under the SW screen (200-250) the housing holds the back and the rows climb to it at the same rise on a
    shorter going. (b3) the Warne's L3: its rows from the balustrade's top (lift) to the back, the going fitted"""
    G, R = pf
    if k == 11 and pf is ROWPROF[('WR', 11)]:
        h = max(0, int((zb - za - WARNE_L3LIFT) / R + 1e-6))
        # (C, 43fdc94f 17:53/18:09) R2's top seat backs meet the back wall's foot at z 28.86-29.0 (r 124.2, x 320-560);
        # i8's stood at 29.48-29.53, 1.6-2.2 rows (22-30 px) high. The going stays the one fitted to the whole run
        # (every lower row keeps its place: L3's pitch is R2's, 13.4-14.0 v 13-14 px); the rows past WARNE_L3_TOPDZ
        # under the back come out, and the back's step stays behind the new top row's seat backs
        g = min(G, (rb - ra) / max(h, 1))
        h2 = max(0, min(h, int((zb - WARNE_L3_TOPDZ - za - WARNE_L3LIFT) / R + 1e-6)))
        return h2, g, 0, WARNE_L3LIFT
    if k == 7 and pf is ROWPROF[('P', 7)] and pon_l12_w(b) >= 0.5:  # (b4) two rises under the lip
        lift = PON_TOP_DZ * pon_l12_w(b)  # (b5 round 2) the lip went down under the rows: they keep their heights
        n = prof_rows(ra, za + lift, rb, zb, G, R)
        return (n + PON_L2_SINK if n else 0), G, PON_L2_SINK, lift
    if k == 11 and (pf is ROWPROF[('PB', 11)] or pf is ROWPROF[('PBT', 11)]):  # (j15 bank) by the section's own bearing
        # (a strip's far end takes its near end's profile)
        if bank_of(b) is not None:  # its 16 rows at 0.80 m along the facing, the walk behind them
            return BANK_N, (rb - ra + BANK_WALL) * BANK_G / BANK_SPAN, PON_LIP0, 0.0
        x = bank_x(b); own = row_prof(b, 11, bank=False)  # the stand's own: the Ponsford's P, Punt Road's 'O'
        if x is not None and x[0] < 1 and own is not None:  # (ORCH 09:30 ruling 2) the going (and at Punt Road the rise,
            # bank_rl) blended from the bank's to the stand's own fit
            t, rB, rP = x; gB = BANK_G / math.cos(math.radians(b - BANK[bank_blend(b)[0]]['bc']))
            gO = prof_fit(b, k, rP, za, rb, zb, own)[1]; g = gB + t * (gO - gB); R, lift = bank_rl(b)
            n = min(int((zb - za - lift) / R + 1e-6) + PON_LIP0, int((rb - ra) / g + 1e-6))
            if n > BANK_N:  # (j15 b2j) above the bank's 16 rows the stand's own (pbt_hi): as many as fit to the back
                z15, r16 = za + lift + (BANK_N - PON_LIP0) * R, ra + BANK_N * g
                n = BANK_N + max(0, min(int((zb - z15) / own[1] + 1e-6), int((rb - r16) / gO + 1e-6)))
            return n, g, PON_LIP0, lift
        pf = own or ROWPROF[('P', 11)]; G, R = pf  # the stand's own: t 1, or a step's copy of it
    if not (k == 11 and pf is ROWPROF[('P', 11)]): return prof_rows(ra, za, rb, zb, G, R), G, 0, 0.0
    h = max(0, int((zb - za) / R + 1e-6) + 1)  # round 2's rows (its lip row on)
    n = max(0, min(h, int((rb - ra) / G + 1e-6)))  # (b3 seam) the stand's going under the screen too (SW_UNDER_RB)
    n += PON_LIP0 - 1 if n else 0
    return n, min(G, (rb - ra) / max(n, 1)), PON_LIP0, 0.0


def prof_R(b, k, pf, n):  # (i12) a profiled tier's rise at bearing b: the Warne L3's carries its top edge's fall over n rows
    if k == 11 and pf is ROWPROF[('PBT', 11)]: return bank_rl(b)[0]  # (j15 bank) a bank end's blend
    if k != 11 or pf is not ROWPROF[('WR', 11)] or n < 1: return pf[1]
    kf, b0, c0, lo, hi = WARNE_TOP_FALL
    return pf[1] + (kf * (min(max(b % 360, lo), hi) - b0) + c0) / n


def prof_z(za, j, R, lip0, lift):  # (b3) row j's (riser foot, tread) on a profiled tier: its tread at za + lift +
    # (j + 1 - lip0) * R; the first riser from the lip (za), none under a row sunk below it
    t = za + lift + (j + 1 - lip0) * R
    return (min(za, t) if j == 0 else za + lift + (j - lip0) * R), t


def balus_uv(ba, bb, r0, s0):  # (b3) the Warne's L3 balustrade (sw_balus): its posts along the arc, the panel's height.
    # u along one radius (BALUS_RU), not each strip's own: bearing x r0 with r0 growing 0.051 m a degree along the front
    # drew the posts 0.703 m apart, not the tile's (b3r2, rays at the game's posts: b 229.09-232.62 over 9 gaps)
    tu = TILE.get('sw_balus', (0.765, 0.70))[0]; ua, ub = (math.radians(e) * BALUS_RU / tu for e in (ba, bb))
    return [(ua, 0), (ub, 0), (ub, 1), (ua, 1)]


BALUS_RU = 102.6
# (b3) the Warne's L3 front row (R2's zone) sits below its balustrade's top: R2's front-row seats fill down to the top
# rail (display y 1330-1348 at x 300-400, one dark line at 1342 under the pans), where a row on the balustrade's top
# showed 0.30 m of the next row's dark riser under its pans (b3r2, x 263 y 1335-1347: tread_dark_riser r 103.38
# h 19.72-19.98, 13 display px at 43 px/m). Row 0's tread this far under the top; the balustrade's top 0.10 m deep.
# 0.20, not 0.30: a sunk row opens the same gap above its seat backs (0.43 m from a row's pans to the backs in front,
# split between the two), and 0.30 drew a 10 px navy band between rows 0 and 1 (b3r3, y 1318-1328) where R2 has two
# thin dark lines (1333, 1342); 0.20 halves it, both ~7 px (R2's folded pans hide the rest: the seat model's)
WARNE_SINK, WARNE_BALT = 0.20, 0.10


# The MCC's centre (step 1 of the MCC plan): its own stack, as (d metres behind the fence, h metres above the turf).
# Depths of the L2, L3 and sign fronts from Google Earth's 3D section at bearing 332 (step1/depth); heights from
# photo 01 with the refit camera (L2 band, L3 slab, plate; bank top and L4 front solved from the photo's edges at
# x 2800); L1, the concourse, the rakes and L4's back from the same Earth section. Range: the centre the photo
# shows (318-349 at the bank) plus a margin, out past the L2 front's right edge (354); the wings are a later step.
# L2's back-row seat backs sit just under the glazed storey's pale sill; right of 348.82 the L2 front is a solid
# slate balustrade, 8.5-9.55 m, with no white slab under it (photo 01, x 2496 on).
# Heights re-solved with the camera fitted to the fence line (step1/cam_fence): L1, the concourse, L2's band and back
# row, the sill and glazed storey, L3, the lounge, the plate and the L4 front. L3's back row is near level, 17.9-18.2 m
# (L3back: (bearing, h), the photo's back-row seat tops, 334-343 read at five columns, step1/l3slope.py; a climb to 18.91 m at
# 341.3 put it 40-80 px high on the right, t9). The concourse is deep (photo 01: a ceiling with downlights over a
# floor running back under L2 to shopfronts, 30 m behind the fence, step1/concdepth2.py; its back wall's top (bearing,
# h) up to the slab's band on the left, under a pale lit bulkhead on the right, step1/ctop.py; at 24.8 m it read as a flat wall right behind the pillars, t9). The range covers the photo's whole frame with room to spare (308.3 at its
# top-left corner, 14 at its bottom-right L1); past it the plain bowl's L1 rose 4 m above the MCC's and showed as stairs.
# At 310 and 6 the corners showed the plain bowl through (t36: a green wedge top left, navy seats and a white bar
# bottom right).
# bank_f: either side of the plate the bank's white band is thin, its top (the front row's floor) and the rail on it
# low (photo 01 at x 620, 2060 and 2762: slab top 20.06-20.08 m, rail top 20.61-20.64, step1/brg.py; the plate's top,
# 20.65, drew them 40-90 px high, t36)
MCC = dict(b0=305.0, b1=16.0, plate=(326.03, 339.95), bank_f=(20.07, 0.55),
           L1=(22.0, 6.1), conc=(30.0, 6.0, ((325.0, 9.6), (331.5, 9.6), (335.0, 9.3), (337.2, 9.12), (341.0, 9.0))), L2=(18.5, 8.5, 8.7, 8.97), L2back=(26.6, 12.27), sill=13.30,
           panel=(348.82, 8.5, 9.55),
           glaze=(26.8, 15.58), glaze_b=(335.8, 342.9), L3=(24.5, 15.92, 16.18), L3back=(29.0, ((322.4, 17.9), (332.1, 18.05), (338.7, 18.15), (342.6, 17.95))),
           lounge=(29.2, 20.98),
           plate_d=24.1, plate_h=(19.73, 20.65), bank=(24.4, 28.4, 22.3, 5), recess=31.3, L4=(29.4, 24.53, 25.13),
           L4top=40.4, L4rake=0.66, walk=None,
           # L4 (t61): the white band over the recess 0.6 m, its top 25.13. At (24.5, 25.3) it drew 54-60 px deep where
           # photo 01's is 42-45 (x 580 485-528, x 705 470-512, x 900 445-490; t60h 478-532, 463-517, 438-492, ~70 px a
           # metre there, rayhit 25.30 to 24.45 at x 600) and L4's front rail 8-15 px high (x 640 443/461 vs 454/465)
           # the recess's back wall lit pale grey from the core to 323.5, dark on to the right (photo 01 at x 570-800,
           # y 540-600: about (68, 72, 83) and (66, 66, 71) neutral, then (53, 53, 56); t54's one even grey read purple,
           # t55's lit part stopped at x 750 and its dark read blue)
           # (t62) the wall now 31.3 m back (it was 29.6): the same pixels 0.74 deg lower (step1/invpx.py)
           rlit=(319.26, 323.11),
           # the left end, to the stair core, comes down to the bank: (bearing it runs to, its values). L4's rows are
           # one grid the whole length (photo 01 at x 360-640, y 260-480: every row runs straight on; a lowered plane at
           # each end tore them, t45), so the end comes down by whole rows in front of the middle's (L4m, mcc_v), each
           # end's lip where the photo has it (step1/onplane.py on the rows' plane): left of the core at y 640 (x 180-300,
           # 5 rows), over the core's landing at y 590-600 (x 300-420, 4 rows). The white wall under the lip down to
           # L4wall (y 700 there), and the bank and the core in front of the lowered rows, moved along the camera's
           # line of sight from where t45 had them (step1/ray.py: same place in the photo, 3.1 m nearer)
           # Left of the core the bank is its front row only: the photo has L4's front rail at y 600-640, its white wall
           # to y 700 and the dark opening under it, the bank's front row and rail at y 740-780; a second row 1.4 m up
           # stood on bare stalks (t46). Under the core's walls the middle's whole bank: the photo's seats right of the
           # box (x 560-690, y 600-660) are its back rows behind the walls (step1/ray.py), where a 2-row bank left a
           # dark slot (t46)
           # (t55, photo 01 at x 0-460, y 540-830, step1/lend3_ph.png) Far left, to 317.1, the bank runs on back to L4's
           # front in 6 rows with no recess: its rows climb unbroken to L4's front rail at y 585 (step1/onplane.py on
           # the bank's plane: d 29.4-29.5 there), its end a stepped grey wall with two black rails (x 0-170, y 620-830).
           # Then to the bank's stair (318.78) a walkway, (front, floor, rail's top): a white fascia over a dark void
           # (y 640-700, the void to 830), L4 three rows lower behind it (its front row's seats at y 590, fpx.py), the
           # bank its front row only. The core and the whole bank right of the stair (the photo's landing at y 585-612
           # is on the bank's back, 28.4 m: zone 2's lowered L4 left a dark slit under the housing, t54)
           # (t56, step1/cheek_ph.png, onbrg.py) The far-left bank ends at 317.1 in a pale cheek: its top a straight line
           # 0.6 m over the front row's floor at the frame's edge (the bank's front, 24.4 m) up to 23.26 at 28.8 m, its
           # foot stepped with the rows, dark under it, so its rows climb to L4's front (a dark slot at 22.86-24.5, t55).
           # In front of the cheek nothing but the void (the photo has no front row left of the bank stair's rail, x 150;
           # t55's walkway from 317.1 hid the cheek): the white wall starts at the cheek's back end (x 178), 318.1 at
           # 26.1 m, its top level with L4's lowered front row (seats right behind its rail, y 600-640)
           # (t57, cl_ph: 0 540 460 800) The far-left rows step 23-24 px at x 100 (rowys.py): 8 rows of 0.625 m to
           # 23.3, nearly parallel to the cheek's top (t56's 7 steeper rows stood a white wedge of row ends over it).
           # To the bank stair the white wall (x 175-330, y 645-700) is the back row's front at 28.75 m, two black rails
           # on it, only that row's seats behind it; under it the void, dark to the band's floor (t56's fascia at 26.1
           # spanned x 162-224 and L4's lowered rows a sloped face that rendered green)
           open=False,
           # L4 there starts 0.6 m lower than the middle's, with no white upstand over the bank: its rows' lines at x 100
           # fit a front row on 24.4 at 29.4 m (photo y 582, 559, 536; rowys.py), the bank's top row's seats meeting
           # them (t57 drew a 1 m white band at y 540-600 there). Its front row on the lip, not dropped behind an
           # upstand (flat): t58's lip at 24.7 over a row dropped to 24.4 showed a white band at y 568-600, no seats
           # (t60) The far-left bank's top row on 23.6 (on 23.3 L4's front showed as a white strip, y 578-598, over its
           # seats). The walkway's row on 23.0, 0.3 m under the white wall's top so the wall hides its seats' legs (t59
           # stood them on the wall's top, on bare stalks), and L4 behind it from 23.6 (photo 01, step1/fc_stair.png:
           # the next row's seat tops at y 578, 22 px over the walkway row's). Both zones' L4 on the same heights: where
           # they differed (24.4 and 23.5) the rows met 55 px apart behind a white step wall, at the bank's end (t60) and
           # at the L4 aisle (t60b); the photo's rows run on unbroken (step1/fc_seam.png, pi1_60b.png)
           left=((317.10, dict(bank=(24.4, 29.4, 23.6, 8), recess=29.4, L4=(29.4, 23.6, 23.6), flat=True)),
                 (318.78, dict(bank=(28.75, 29.4, 23.0, 1), rwall=(28.75, 22.38, 23.3), recess=29.4, open=True,
                               L4=(29.4, 23.0, 23.6), flat=True)),
                 # (t62) L4's lowered rows on behind the landing's cage to inside the housing (photo 01, step1/zhs_ph.png:
                 # seat rows through the cage's glass down to y 590 at x 300-430; the middle's front at 25.13 cannot show a
                 # seat under y 512 there, fpx.py). t60-t61 filled it with four white dog-leg blocks (stacked cubes, t61e)
                 (320.45, dict(recess=29.4, L4=(29.4, 23.0, 23.6), flat=True))))


def mcc_l4grid():  # L4's middle rows: count, depth and rise per row (the front row flat, row_z)
    F, _, lip = MCC['L4']; rtb = F + (MCC['L4top'] - lip) / MCC['L4rake']; n = int(round((rtb - F) / ROW))
    return n, (rtb - F) / n, (MCC['L4top'] - lip) / (n - 1)


def mcc_m(b):  # the whole rows L4 comes down by in front of the middle's at bearing b
    for e, o in MCC['left']:
        if mcc_rel(b) < mcc_rel(e): return o.get('L4m', 0)
    return 0


def mcc_v(b, k):  # MCC[k] at bearing b: the first left-end zone it falls in, else the middle's
    v = _mcc_v(b, k); o = mcc_l4dz(b)
    if o and k == 'L4' and v is not None: return (v[0], v[1] + o, v[2] + o)
    if o and k in ('bank', 'rwall') and v is not None and mcc_rel(b) < mcc_rel(MCC['left'][-1][0]):
        # the left end's bank climbs to L4's front and its walkway wall sits under it (photo 01): they go with L4
        return (v[0], v[1], v[2] + o, v[3]) if k == 'bank' else (v[0], v[1] + o, v[2] + o)
    return v


def _mcc_v(b, k):
    for e, o in MCC['left']:
        if mcc_rel(b) < mcc_rel(e):
            if k == 'L4' and 'L4m' in o:  # m rows on the middle's grid: front and lip, the white wall under it
                _, dH, dV = mcc_l4grid(); F, _, lip = MCC['L4']; m = o['L4m']
                return (F - m * dH, o['L4wall'], lip - m * dV)
            return o.get(k, MCC.get(k))
    return MCC.get(k)
# L4top: photo 01 shows seats to the frame's top-left corner, where the back row (d ~50 behind the fence) must stand
# at 40.5 m or more (step1/l4top.py); 36.0 left a grey back wall there. 0.4 m under the roof's soffit (z 38.6 + 4.2 - 2.0).
# L4rake: rise per metre back. Photo 01's grab rails step 35 px right and 26 px up a row at x 1510, y 210: a 0.66 rake
# with 0.8 m rows (step1/rake2.py). The bowl's top-tier back (tb_ - 8, d 48-50) made it 0.78-0.81, every row too tall
# on screen (t39). So L4 runs back until the rake reaches L4top (d 52.3), still inside the roof (out d 56-58)
# features read from photo 01 at the fence camera, as bearings: the concourse's pillars (d 23.5, floor to ceiling),
# the glazed storey's pale piers (d 26.6, sill to soffit), the lounge's pale piers (d 28.8) each with a pair of dark
# raking struts down to L3's back, the round stair drums standing on the bank's back rows (white, glass-topped) and
# the square stair block at the bank's left end
# (t62j) L3's front row floor this far under the slab's coping (the rail's foot): photo 01 at x 600-700 has its front
# row's back top 24 px over the coping (y 998 against 1022) and its rows 21 px apart, where t62i's front row on the coping
# had it at 972 and 15 px apart, its back row at 896 as the photo's 893 (step1/prowcount_62i.png, scratchpad seatproj.py)
L3WELL = 0.42
# (the concourse's three piers in view: their lit fronts read off photo 01 at their own depth, step1/piers_bx.txt; t13's
# were 1.5-2.5 times as wide, the side face in shade beside each read as part of the front)
MCC_FEAT = dict(conc_pillars=((320.40, 320.90), (322.66, 323.17), (330.00, 330.58), (337.27, 337.72), (344.56, 345.16)),
                glaze_piers=((321.77, 322.43), (328.56, 329.00), (335.51, 336.14), (342.69, 343.19), (347.25, 347.61)),
                lounge_piers=((321.61, 0.80), (327.68, 1.17), (334.66, 1.12), (341.16, 0.71)),
                # the drums sized from photo 01's edges (step1/drumfit3.py: centre 29.58 m back, radius 1.53, top 23.77;
                # 1.85 and 24.0 drew them 1.35 times too wide and high, t22)
                drums=(327.11, 334.04, 341.04), drum=(29.58, 1.53, 23.77, 24.95),
                # the stair core at the bank's left end (photo 01 at x 290-560, y 480-640, step1/brg.py at 28.4 m, the
                # bank's back: its top row runs under the core in the photo; a plain 25 m block, then one 2 m deep from
                # 27.6 m, read as a blank beige box, t36, t40): a white landing (bearings, top), white steps up to
                # the right (to bearing, count), a lit white wall with a sloping top (to bearing, top at each end), a
                # grey wall set back (to bearing, top), the front's depth, and a level balustrade on the landing's
                # front (posts with round feet; top and bottom rails, the top at the steps' end)
                # (t46: all of it 3.1 m nearer, in front of L4's lowered rows, step1/ray.py from t45's 28.4 m)
                # (t55: back on the bank's back row, 28.4 m, the same pixels as t46-t54's along the camera's line of
                # sight: step1/ray.py, bearing -1.37, height +0.68; the landing's left end at the bank stair)
                # (t62d) five steps up to the housing, 0.16 m risers (three 0.27 m ones read as stacked cubes, Baggins)
                core=((318.78, 319.55, 23.65), (320.15, 5), (320.77, 24.47, 24.70), (321.42, 24.93), 28.4,
                      (318.85, 319.37, 319.55), (24.72, 23.85, 24.75)),
                # the bank's stair up to the landing (its left edge, width m; two black rails on its left side)
                bstair=(318.78, 1.2),
                # the aisle down the bank, each row's bearing front to back (step1/aisle.py on photo 01's line)
                baisle=(320.44, 320.24, 320.05, 319.86, 319.68),
                # L4's far-left aisle (mcg.json t3 315.9) leans too: rays through the middle of photo 01's steps (x 368 to
                # 150, y 280 to 440, step1/cph_far.png) onto t60e's aisle land at 314.32 + 0.216 deg per m out from 114.0 m
                # (a row's seats' radius), plus 0.18 deg: the seat backs hide the aisle's right side, so its visible middle
                # sits left of its true one (t60f at 314.32 ran 17-25 px left of the photo's at y 300-460, step1/cg_far_f.png,
                # 0.0096 deg per px). Under 113.0 m the stair beside the Coca-Cola wall, at 314.6 (x 125-135, y 480-520).
                # Radial at 315.9 it ran 75-120 px right of the photo's (t60d). The bank aisle leans the other way: both
                # run square to the stand's straight rows, not to the oval's centre
                # (t61) t60h's line was too shallow in the frame: its left edge 19 px right of the photo's at y 290, 16 px
                # left at y 390, 35-50 px left at y 480-520 (rays through both edges, step1/ascan.txt, ascan2.txt; photo
                # edge from step1/zg2_ph.png, 0.0095 deg per px). Now 314.65 + 0.106 deg per m from 114.0 m, and under
                # 113 m its first rows bend right beside the Coca-Cola wall (radius, bearing) as the photo's stair does
                l4aisle=(315.9, 114.0, 314.65, 0.106, ((111.0, 315.13), (111.8, 314.96), (112.6, 314.62), (113.0, 314.55))),
                # each drum is a stair up to L4 (photo 01 at full size, step1/zp_d2.png): an aisle up through the
                # bank's rows to the flight's foot (tangential metres from the drum's centre), the flight up the drum's
                # left side to its top (from, through, front and back depth: its rake post 1.0 m left of the centre at
                # 23.2-23.3 m, step1/drumt.py), and a slot through L4's front row behind the return wall right of the
                # drum (the bearings from the drum's centre a strip's middle must lie in, the rows cut: one strip, where
                # the photo's L4 aisle starts), which an inner flight climbs to from the drum's back, up to the right
                # behind the return wall (tangential span, its face's depth)
                # (step1/inv.py: the aisle's U rails stand at t -0.81 and +0.24 on the top row, 0.9 m over its tread.
                # The flight: a landing from t -1.6 at 23.2 m under the level rail, then risers at -0.92, -0.70, -0.47
                # and the knee at -0.23 on the drum's top, step1/inv.py t29; the flight's tuple is the landing's left
                # end, the knee, the going, front and back depth, the landing's top). The top row is empty from the
                # aisle to t 1.85, then a low rail with a plate before its first seats (t 1.95-3.1)
                # (t63) the slot from -0.15: three strips, open over the drum's back, where photo 01 shows the inner
                # flight's white treads through the cage (x 1131-1194, y 455-499); at 0.9 the L4 soffit sat 0.76 m over
                # the drum's top there and the cage read as a flat grey pane (rayhit.py at x 1160 y 470: mcc_l4sof).
                # The camera sees through the cage to lower bearings (327.75 at the glass, 327.26 behind), so the strip
                # over the drum's centre opens too (at 0.4, t63's first try, its soffit still filled the cage)
                # (t63d) from -0.65: photo 01's handrail climbs gently across the whole drum, x 1040-1193 rising 43 px;
                # from -0.15 the flight was 2.6 m and rose 60 px in 76 (t63c)
                aisle=(-0.8, 0.2), flight=(-1.6, -0.23, 0.23, 28.07, 29.6, 23.2), slot=(-0.65, 1.4, 1), wall=(2.92, 29.21),
                landing=(1.85, 1.95, 3.1, 27.3, 22.78),
                # at drums 1 and 3 (not 2) the aisle's right side opens down the bank: no seats in rows 1-3 over each
                # (row, t from, t to), a plate on the first seat past rows 1 and 2's gaps (photo 01 at x 1022-1088 and
                # 2330-2405, step1/seatpx.py t31). No guard there: the photo has only the two U grab rails and the
                # balustrade's strut (a two-rail guard and its return tangled with them, t36)
                sign=((0, 0.92, -0.06),),  # (drum, along the wall from its left end, bottom over the drum's top)
                foot=((0, 2), ((3, 0.2, 1.35), (2, 0.2, 1.35), (1, 0.8, 2.4))),
                # in the concourse (photo 01, step1/box2bh.py): the hanging TV and MCG screen (b0, b1, d, h0, h1, u0,
                # u1 on mcc_tv) and the round pier (bearing, d, radius)
                screens=((340.74, 342.09, 21.0, 7.80, 8.48, 0.0, 0.5), (342.35, 342.76, 23.0, 7.62, 8.58, 0.5, 1.0)),
                rpier=(337.94, 25.0, 0.34),
                # (t62e) L3's left end (photo 01 at x 0-620, y 780-1100, step1/l3end_ph.png; Sonnet's #5: the game had a
                # pale slab there). Bearings: the glazed box from l3end[0], its back wall tan from [1], its end at [2], the
                # rows again from [3]. The box (heights): its white slab's foot, its floor, its glass's top, its ceiling,
                # its back wall's depth. The stair up the rows' end: its left edge (rails) and the seats' left edge, each
                # (bearing at L3's front, degrees per metre back); the corridor floor it climbs to and that floor's back
                # wall's depth; the lounge's front past it (pier, door, wall: bearings)
                # (t62k) from photo 01's corners (step1/pbox_62j.png, invpx.py at d 24.5, invd.py on the end's plane):
                # the box's front corner x 90 = 318.15, the timber from x 123 (317.54 at the back wall); the slab
                # 16.90-17.64 (y 1020-967), the glass up to the fascia 19.27-19.53 (y 857-840), the back wall 27.0
                # (t62l) the timber from x 127 at the back wall (317.42); L3's rail a dark panel from the stair's foot to
                # 319.58 (photo 01 x 155-215, y 1010-1055: the badge panel, where t62k's pale glass read as fog)
                l3end=(316.0, 317.42, 318.15, 318.865), l3box=(16.90, 17.64, 19.27, 19.53, 27.0), l3pan=319.58,
                l3stair=((319.00, 0.1244), (319.51, 0.13), 18.5, 29.17), l3front=(319.41, 320.12, 321.15, 321.75))


def mcc_rel(b):  # bearing's distance past the MCC's start, wrap-safe (the range crosses north)
    return (b - MCC['b0']) % 360


def in_mcc(b):
    return mcc_rel(b) < (MCC['b1'] - MCC['b0']) % 360


MCC_PON_STEP = 304.99  # (ORCH 20:45 geo #2/#7) the Ponsford's end at the MCC: a step, not a 0.5 deg loft (bowl_all)
# (b2v, ORCH 21:27 ruling (a)) the one level north roof (roof patch C) leaves L4's top row (seats at 35.5) under 2.0 m
# over 341.7-3.1: its seats go (all 86) and that top tread is finished as the tier's plain back ledge, as the bowl's back
# finishes under the roof (S[11]-S[12] conc_grey), so it reads as the stand's back, not a row with its seats missing.
# Nothing else in the MCC moves
MCC_LEDGE = (341.5, 3.5)


def mcc_ledge(b):  # (b2v) inside MCC_LEDGE
    return in_mcc(b) and (b - MCC_LEDGE[0]) % 360 < (MCC_LEDGE[1] - MCC_LEDGE[0]) % 360
MCC_JOIN = 6.0  # the Ponsford and the Olympic ramp into the MCC's end sections over their last 6 degrees (Google
# Earth wing_west, wing_east: their tiers run on into the MCC's, with no vertical step at its ends)


def mcc_join(b, step):  # (weight, the MCC's end bearing) for a bowl strip next to the MCC; weight 1 at the last strip
    a = (MCC['b0'] - b) % 360 - step; c = (b - MCC['b1']) % 360
    if a < c: return float(np.clip(1 - a / MCC_JOIN, 0, 1)), MCC['b0']
    return float(np.clip(1 - c / MCC_JOIN, 0, 1)), MCC['b1'] - step


# The Shane Warne Stand's four seat bands (photo 07 from its own spot, lens-corrected camera cam07d; photo 04 for the
# order): L1, L2a over a dark recess, the short L2b band behind its own fascia, and the deep L3 under the roof. As (d
# metres behind the fence, h metres above the turf): the heights are photo 07's band edges at the stand's centre
# (bearing 180) cut at these radii (z moves under 0.6 m for 5 m of radius); the radii from the row counts (0.8 m rows).
# The bowl's one tier row stood L1 3.8 m too tall and L3 too short, with three bands where the stand has four.
# (s2) A band's top edge in the photo is its back row's seat backs, 0.85 m over the tread: s1 built the treads to those
# edges, and every back row stood a seat too high (L2a's seats filled the dark gap under L2b, L3's under the roof).
# (j1) its ends hard, at each screen's stair tower (photo R2: its tiers stop clean at a vertical wall and the glass
# tower); blended in over 4 degrees, they drew a jagged diagonal staircase and a slanted navy wedge
WARNE_ENDS = (70.25, 233.75)  # the roof's ends; (k2) the bowl's right end is the slot's left edge at L2's lip
WARNE_BOWL = (70.25, 235.37)
WARNE = dict(b=(70.24, 70.26, 235.36, 235.38),
             L1=(20.0, 4.55), floor1=21.5, recess=(19.8, 7.3), L2a=(19.4, 8.0, 24.0, 9.85),
             L2b=(24.6, 11.8, 24.2, 12.8, 27.2, 14.15),  # its wall foot (on L2a's back floor) to fascia, lip, back row
             wall3=(27.9, 17.6), L3=(27.5, 18.6), L3back=(45.0, 30.35),  # L3's beam top / bottom: warne_h3 per bearing
             lamps=2.0,  # the roof soffit's lamp row over L3's back row (photo 07, row 722): one every 2 m
             tan=194.0)  # the beige-tan block from this bearing on (photo 07 column ~1600; seat_warne4.py)
# (d1) L3's front measured, not fence + 27.5: the fence swells to the south-west (80.9 m at b231 against 74.4 at b168)
# and the stand does not, so L3 stood 5.6-7.0 m too deep there. Shift (m, + outward) of L3's fascia, L2b and the
# wall between them, per bearing. b140-193: the photo 05 + 06 pair (cameras refit on the fence and roof skyline only)
# agrees with fence + 27.5 within its own +-0.6-0.9 m, so the model stays. b228.67-235.68: the photo 07 + R2 pair
# (named beam corners), r 102.49-102.84. b193-228.67, not measured: L3's front r straight between the measured ends
# (the model's 4 m bulge there was the fence's, not the stand's); past 235.68 back to the model over 10 degrees.
# L2b moves with L3: the 07 + R2 pair puts L2b at r 97.9-101.0 at b231, the model had 105.1.
WARNE_L3R = [(193.0, None), (228.67, 102.49), (235.68, 102.84)]  # L3 front r (m from centre; None = the model's)
_FB = periodic(D['fence'])
# (e1) L3's beam heights per bearing, as its r: top / bottom 18.6 / 17.6 to b200 (photo 07's band edges at the stand's
# centre; the 05 + 06 pair's edge there is the red strip / banner top, not proven to be the beam's), 18.85 / 17.95 from
# b228.7 (the beam measured in 07 + R2 at the SW end), straight between, held to the stand's end
WARNE_H3 = [(200.0, 18.6, 17.6), (228.7, 18.85, 17.95)]
# (e1) the box storey under L3 at the SW end (R2 2022, 07 2013): from the stair corner (b228.67) to the stand's end
# (235.68), its face 0.4 m behind L3's fascia, from L2b's back floor (14.15) up to the beam's bottom. Storeys measured in
# R2 at b229.8 / 231.5 / 234 (heights off the measured beam bottom at 47.4 px/m): glass top 17.27-17.34, transom
# 16.32-16.50, sill 15.96-15.99, spandrel bottom 15.04-15.05 (L2b's back row's seat backs); mullions at R2's bearings
# (e4) its end at the SW tower's slot (WARNE_BOWL[1]), not the 07 + R2 pair's 235.68: the pair's corners against the
# slot's left edge (k2, photo R2 alone) at each corner's own r: L2a's lip 235.27 vs 235.29 (0.04 m), L2b's 235.35 vs
# 235.27 (0.14 m), L3's beam 235.68 vs 235.11 (1.0 m, out along R2's ray, inside that corner's 0.97-1.16 m miss)
WARNE_BOX = (228.67, 235.37)
# (e2) the box's wall stands 2.4 m further back than 0.4 m behind L3's fascia, under the slab: one setback fits the lines
# both photos show on it (transom, sill) as drops below the beam's bottom, rms 0.07 m, max 0.12 (box/setfit.py); R2's
# dark head band is that slab's underside and the wall's head in its shade
WARNE_HEAD = 2.4
# (e2) L2b's ledge face (bottom, top; m above the turf) at the SW end: the photo 07 and R2 edges (box/l2b/ledge_h.py, at
# b230-234.5, read at the model's lip) corrected by each camera's own beam-bottom residual there (07 reads 0.2 m low,
# R2 0.1 m high): 07 12.30-13.00, R2 12.70-13.56, built at their middle (the two disagree by 0.4 m there; the depth
# could not be pinned, so the lip r stays). 11.8 / 12.8 to b200 (07 at the stand's centre), straight between, as L3's beam
# (e3) both step up at b200 (photo 07: equal to the model at b199.5, higher from b201): the ledge's bottom read in 07 at
# b202 / 207 / 226 and R2 at b229 / 231, each camera's residual corrected (07 +0.2, R2 -0.1): 12.51, 12.23, 12.33, 12.56,
# 12.60, flat, built at 12.45 (top 0.8 above, as e2); L2a's back (its top row's seat tops, same photos, same
# corrections): +0.56 at b202-207, +0.74 at b226, +0.70 at b229-231 over the model's 9.85, its front unchanged (07 lip
# within 3 px); within each photo the ledge-to-seat-top gap (camera residual cancels) is 1.09-1.37 m (box/l2a/clear.py)
# (e4, 63cd0d37: neither the midpoint nor one photo's absolute height) the ledge set RELATIVE to L2a's top row: its
# seat tops (tread + 0.86, the seat's own height) plus the ledge-to-seat-top gap read within one photo, where the
# camera's own error cancels (box/l2a/clear.py): 07 at b200-227 (b202 1.37, b207 1.18, b226 1.09), R2 from b227.5
# (b229 1.24, b231 1.21); the seat rule then decides every seat
WARNE_L2BH = [(152.8, 11.8, 12.8)]  # 07 at the stand's centre (bottom, top); (f19f20, ORCH 01:47 f20) from there, not
# b199.5: photo 07 reads the ledge's bottom straight through the b200 stair (row ~910.5, cols 1275-1700), and the
# 1-degree blend to b200.5's height drew a diagonal jog in the ledge, its rail and L2a's lip (fly-around f20)
WARNE_L2GAP = [(200.5, 1.37), (202.0, 1.37), (207.0, 1.18), (226.0, 1.09), (229.0, 1.24), (231.0, 1.21)]
WARNE_L2FACE = 0.8  # the ledge face's height from b200.5 (e2: both photos)
WARNE_SEATTOP = 0.86  # the game seat's top over its tread (seat_tmpl.bin y 0.435 over its origin at tread + 0.425)
WARNE_L2AB = [(152.8, 0.0), (200.5, 0.55), (230.0, 0.72), (236.0, 0.72)]  # L2a's back floor raise (m) per bearing
# (e3) L2b's ledge face carries a plain dark ribbon board in R2 (2022; 52, 49, 51, no lettering), from R2's frame edge
# (b227.5, the strip edge) to the box's end; 07's pale cream is 2013's fittings
WARNE_RIBBON = (227.5, 235.37)
# (e5) L2a's front carries a plain dark band in R2 (2022, unlit; 47, 45, 51, no lettering; photo 07's 2013 board there is
# the same fitting lit green): 0.77-0.84 m tall within R2 (its edges at x 150-600, e5/lip.py), so 0.8 m down from L2a's
# lip along the fascia's lean, a fitting 3 cm proud of it, in sw_ribbon (the same board; R2 reads 47, 45, 51 here, 52, 49,
# 51 on the ledge: one paint, one draw call), from R2's frame edge (b228.2 at the lip) to the slot (235.37), started at the
# ledge ribbon's strip edge (no strip split of its own: a split cost 406 triangles)
WARNE_L2ARIB = (WARNE_RIBBON[0], 235.37)
WARNE_L2ARIB_H = 0.8
# (e6) L2a's lip at the SW end (63cd0d37: a gap within each photo to an unchanged surface; R2 wins): L2b's ledge face's
# bottom down to L2a's lip, R2 3.79 / 3.80 / 3.83 m at b231 / 232.5 / 234 (07 4.00 / 4.02 / 3.97), the model's 4.64
# (e5/gap2.py): the lip and the recess's foot 0.83 m up, L2a's back row unchanged. West of R2's frame only 07 reads it
# (e5/gap3.py): its own gap 3.6-4.1 m at b208-229.5 against the model's 4.48-4.66, so the lip stands 0.39-0.90 m (mean
# 0.62) too low there as well: the tier rose with its back floor (WARNE_L2AB, e3) and its lip was left; built as that
# raise, up to R2's 0.83 across R2's frame (a ramp from 228.67 drew a slope where R2's band runs straight). b200-207:
# 07's edges there could not be picked; the lip follows L2AB's measured step at b200
WARNE_L2ALIP = [(152.8, 0.0), (200.5, 0.55), (227.5, 0.72), (229.5, 0.83), (236.0, 0.83)]
# (e6) L2b under the box (63cd0d37: one measuring round; e5/l2b_rel3.py, eye check e5/l2b_crop.jpg), within each photo
# from the ledge face's top (R2 wins): 6 rows (07 6, or 7 with a 2 px sliver), the front row's seat tops 0.24 m over the
# ledge's top (07 0.18), 0.40 m rise per row (07 0.39-0.42; its rays near level, so its rise barely depends on depth).
# The 07 + R2 pair's rays run near-parallel there (crossings at r 96-98, in front of the ledge), so no depth from them:
# the stand's 0.8 m rows. The ledge stands 0.62 m over the front tread, a parapet whose back face sits 0.05 m behind the
# fascia's foot (the fascia leans 0.4 m out at its top, so a thinner parapet's tread would poke through it)
WARNE_L2BBOX = dict(n=6, rise=0.40, seat=0.24, back=0.05)


def warne_lip(b): return _pw(WARNE_L2ALIP, b, 1)  # (e6) L2a lip's raise (m) at bearing b


def in_box(b): return WARNE_BOX[0] < b % 360 < WARNE_BOX[1]


def warne_h3(b):  # L3's beam top and bottom (m above the turf) at bearing b
    (b0, t0, u0), (b1, t1, u1) = WARNE_H3; f = float(np.clip((b % 360 - b0) / (b1 - b0), 0, 1))
    return t0 + (t1 - t0) * f, u0 + (u1 - u0) * f


def _pw(tab, b, i):  # piecewise straight between a table's bearings, held past its ends
    return float(np.interp(b % 360, [t[0] for t in tab], [t[i] for t in tab]))


def warne_l2bh(b):  # L2b's ledge face bottom and top (m above the turf) at bearing b
    b = b % 360; b0, lo, hi = WARNE_L2BH[0]; b1 = WARNE_L2GAP[0][0]
    rel = warne_g2(max(b, b1)) + WARNE_SEATTOP + _pw(WARNE_L2GAP, max(b, b1), 1)
    f = float(np.clip((b - b0) / (b1 - b0), 0, 1)); bot = lo + (rel - lo) * f
    return bot, bot + (hi - lo) + (WARNE_L2FACE - (hi - lo)) * f


def warne_g2(b):  # (e3) L2a's back floor (m above the turf) at bearing b
    return WARNE['L2a'][3] + _pw(WARNE_L2AB, b, 1)


def warne_l3d(b):  # L3's shift at bearing b: measured / interpolated r minus the model's fence + 27.5; 0 elsewhere
    b = b % 360; mod = lambda q: _FB(q)[0] + WARNE['L3'][0]
    (b0, _), (b1, r1), (b2, r2) = WARNE_L3R; r0 = mod(b0)
    if b0 < b <= b1: return r0 + (r1 - r0) * (b - b0) / (b1 - b0) - mod(b)
    if b1 < b <= b2: return r1 + (r2 - r1) * (b - b1) / (b2 - b1) - mod(b)
    if b2 < b < b2 + 10.0: return (r2 - mod(b2)) * (1.0 - (b - b2) / 10.0)
    return 0.0


def warne_wall3(b, h=None):  # the wall behind L2b at bearing b: its top moved with L3 (0.4 m behind L3's fascia, as
    # today), its foot never in front of L2a's back row, so where L3 moves far it leans out between them; h: its r there
    # (e2) in the box, its top 2.4 m further back under L3's slab (WARNE_HEAD)
    top = WARNE['wall3'][0] + warne_l3d(b) + (WARNE_HEAD if in_box(b) else 0.0); foot = max(top, WARNE['L2a'][2] + 0.6)
    if h is None: return foot, top
    g2, hw = warne_g2(b), warne_h3(b)[1]; return foot + (top - foot) * (h - g2) / (hw - g2)


def warne_w(b):  # the four-band section's weight at bearing b: 1 on the stand, ramping to 0 at its ends
    b0, b1, b2, b3 = WARNE['b']; b = b % 360
    return float(np.clip((b - b0) / (b1 - b0), 0, 1) * np.clip((b3 - b) / (b3 - b2), 0, 1))


# (b1) photo R2 (2022, it wins over 07): the two Warne L3 stairs by the slot (227.5, 233.1) have their portal low on the
# bank, its mouth foot at h 22.8 / r 108.0 and lintel top ~24.8 (rays at R2 render x 128 and 405, y 567-607), 2.5 m
# under the cross landing photo 07 set for the rest of the stand (20.4-21.2): the landing, its portal and its seat gap
# move down together there
# (b3 i3r2) re-rayed on the solved camera (b3/portal_rays.py): both lids' centres meet their face plane 0.38 / 0.59 m
# under the game's (h 24.75 / 24.52 v 25.13 / 25.11), one of item 1's rows (rise 0.49): the landing one row lower
SW_GW_R2 = (226.0, 236.0, -2.99)


def gband(D, b):  # the t3 cross landing's tread band (z) at bearing b
    g0, g1 = D.get('gangway_t3', (20.4, 21.2))
    if warne_w(b) >= 0.5 and SW_GW_R2[0] <= b % 360 < SW_GW_R2[1]: return g0 + SW_GW_R2[2], g1 + SW_GW_R2[2]
    # (j16 f09, ORCH 02:25) the NE bank's first stair (54.7, beside its end wall at 54.25) has no white box: no landing
    # on it, its rows run whole to the end wall (the cross band put tread_light slabs and a seat gap on the bank's top
    # rows there, raw white blocks with seats perched beside them); the portal stairs from 57.2 keep theirs
    if BANK_ON and bank_of(b) == 'NE' and not pon_portal(b) and b % 360 < BANK['NE']['bc']: return 99.0, 99.0
    return bank_g(b, g0, g1)


def bank_g(b, g0, g1):  # (j15 bank) in a bank the landing band on the same rows as at BANK_R0 (its white boxes 2-3 rows
    # under the top, R2): each height scaled from the lip by the rise
    if bank_of(b) is None: return g0, g1
    return tuple(BANK_ZL + (g - BANK_ZL) * BANK_R / BANK_R0 for g in (g0, g1))


# (j15 b2j, ORCH 10:58 item 3) a bank's white boxes UP 0.75 m, so each box's top is level with the top row's seat tops
# (photo 07, board b2i panel 3b), the stair's landing and the doorway with them. The rows climb 0.475 m, so the box's
# foot (its ledge row, the landing tread, the doorway's foot, the seat gap's foot) goes up one row and its top 0.75 m:
# the box 0.275 m taller, the white panel the same 0.86 m and the doorway under it 1.465 m (07: the dark doorway ~60% of
# the box's face, the panel over it ~40%; 1.19 m left it 54%)
BANK_BOX_ROWS, BANK_BOX_DZ = 1, 0.75
# (j15 b2m, ORCH 12:05 item 2) the whole box one row DOWN again, its size kept (0.275 m taller than b2i's, doorway
# 1.465 m): photo R2 (2022, the newer photo) has TWO rows between the screen's fascia and the box top (photo y 1089-1110,
# 1110-1128, box top 1127), b2k one (1062-1078); the stairs, landing, doorway and seat gap follow its foot
BANK_BOX_ROWS, BANK_BOX_DZ = 0, 0.275
BANK_STAIR_W = 2.2  # (j15 b2j item 4) a bank stair's steps: the 1.2 m stair and one 0.5 m seat pitch each side


def bank_box(b):  # (rows the box's foot rises, the box's extra height) at a bank stair, else (0, 0.0)
    return (BANK_BOX_ROWS, BANK_BOX_DZ - BANK_BOX_ROWS * BANK_R) if bank_of(b) is not None else (0, 0.0)


def warne_tread(b):  # (r3) the blue block's treads over L1 dark navy: the grey ones held L3's red at 51 against
    # photo 07's 30, and L2a far lighter than its navy (each band renders its seats over what shows between them); its
    # tier lips stay grey concrete, as 07's (navy, the sunlit lips read as teal bands and L2b's hid its seats, p2f)
    return 'sw_tread' if warne_w(b) >= 0.5 and b % 360 < WARNE['tan'] else 'tread_dark'


def warne_rtb(rf, rout):  # L3's back row: 45 m back, under the roof's back edge (the bowl's tier_back stops at 39)
    return min(rf + WARNE['L3back'][0], rout - 1.0)


def warne_profile(b, rf, rtb, matat, fasc, fasc3):
    """the 14-point section's first 12 (same roles as the bowl's: k 3/7/11 seat tiers L1/L2a/L3, k 6/10 rail lips);
    L2b, between L2a and L3, is warne_extras' job"""
    Z = lambda h: h - 4.2; W = WARNE; d2, h2, e2, _ = W['L2a']; g2 = warne_g2(b); h3, hw = warne_h3(b); dw, dwt = warne_wall3(b)
    return [(rf, -5.3, None), (rf, -4.2, 'fence'), (rf + 1.5, -4.2, 'conc_grey'),
            (rf + W['L1'][0], Z(W['L1'][1]), matat('t1', b)),                    # L1
            (rf + W['floor1'], Z(W['L1'][1]), 'conc_grey'),                      # its back gangway
            (rf + W['recess'][0], Z(W['recess'][1] + warne_lip(b)), 'sw_recess_lo'),  # the dark recess under L2a, leaning out
            (rf + d2, Z(h2 + warne_lip(b)), fasc),                               # L2a's fascia
            (rf + e2, Z(g2), matat('t2', b)),                                    # L2a
            (rf + dw, Z(g2), 'conc_grey'),                                       # floor under L2b
            (rf + dwt, Z(hw), 'sw_recess'),                                      # wall behind L2b, up to L3's soffit
            (rf + W['L3'][0] + warne_l3d(b), Z(h3), fasc3),                      # L3's fascia (the stand's name sign)
            (rtb, Z(_pw(WARNE_L3BH, b, 1)), matat('t3', b))]                    # L3 (b3: R2's back at the SW end)


WARNE_BRD_H = 1.55  # the board row over L2b's back row, m (ORCH 21:32: photo 05's boards fill most of the recess; was 1.4)


def warne_extras(mb, A, Bs, seatq):
    """L2b for one strip: its wall from L2a's back floor, fascia, rail, stepped rows (seats queued for seats3d) and
    the floor behind its back row"""
    Z = lambda h: h - 4.2; dw0, _, dl, _, db, hb = WARNE['L2b']; d3 = WARNE['wall3'][0]; h0 = lambda e: warne_g2(e['b'])
    ba, bb = A['b'], A['b'] + ((Bs['b'] - A['b']) % 360)
    # (d1) each end's offsets: d0 fixed (the wall foot on L2a's back floor), s0 moved with L3, w0 the wall behind L2b
    # (e2) the wall read off the strip's own section (points 8, 9), so a strip split at the box's end (step_pairs) keeps
    # each side's wall; the ledge's heights per bearing (warne_l2bh)
    def wall(S, rf, h): (r8, z8), (r9, z9) = S[8][:2], S[9][:2]; return r8 + (r9 - r8) * (Z(h) - z8) / (z9 - z8) - rf
    E = dict(b=ba, rf=A['rf'], s=warne_l3d(ba), w=wall(A['S'], A['rf'], hb), wb=wall(A['S'], A['rf'], hb + WARNE_BRD_H))
    F = dict(b=bb, rf=Bs['rf'], s=warne_l3d(bb), w=wall(Bs['S'], Bs['rf'], hb), wb=wall(Bs['S'], Bs['rf'], hb + WARNE_BRD_H))
    for e in (E, F): e['hw'], e['hl'] = warne_l2bh(e['b'])
    hw0, hl = (lambda e: e['hw']), (lambda e: e['hl']); hl5 = lambda e: e["hl"] + 0.5
    P = lambda e, d, h: (*pol(e['b'], e['rf'] + d(e)), Z(h(e) if callable(h) else h))
    d0 = lambda v: (lambda e: v); s0 = lambda v: (lambda e: v + e['s']); w0 = lambda v: (lambda e: e['w'] + v)
    def quad(a, h0_, c, h1_, m): mb.face([P(E, a, h0_), P(F, a, h0_), P(F, c, h1_), P(E, c, h1_)], m)
    # (r2) L2b's fascia a plain light ledge (photo 07 rows 902-912); over its back row, on the wall up to L3's fascia,
    # (r4) the board row (07 rows 869-877, its mixed boards a dark blue-grey in the upper stand's shade), 1.4 m tall
    # so 07's dark recess runs down to row 868
    # (d1c) where L2b moves forward, under its ledge is a real recess back to the wall on L2a's back floor (photo 07 x
    # 2790-3000, y 1065-1110: under the light ledge, the dark wall with columns and glazing, L2a's seats below), its
    # ceiling the stand's recess paint; the ledge itself keeps today's 0.4 m x 1 m shape at the moved lip
    # (e3) that wall is R2's dark glazing (its own paint, 'sw_recess_glz'); the ledge face carries R2's dark ribbon
    # board over WARNE_RIBBON, a fitting 3 cm proud of it
    quad(d0(dw0), h0, d0(dw0), hw0, 'sw_recess_glz')
    if max(abs(E['s']), abs(F['s'])) > 0.01: quad(d0(dw0), hw0, s0(dw0), hw0, 'sw_recess_lo')  # (C) a ceiling: plain, not the glazing
    quad(s0(dw0), hw0, s0(dl), hl, 'sw_fascia')
    if WARNE_RIBBON[0] - 0.01 <= ba and bb <= WARNE_RIBBON[1] + 0.01:
        quad(s0(dw0 - 0.03), hw0, s0(dl - 0.03), hl, 'sw_ribbon')
    # (e5) L2a's front band: on the fascia's line (section points 5 to 6, recess foot to lip), from the lip down 0.8 m
    if WARNE_L2ARIB[0] - 0.01 <= ba and bb <= WARNE_L2ARIB[1] + 0.01:
        (dr, hr), (df, hf) = WARNE['recess'], WARNE['L2a'][:2]; hb2 = hf - WARNE_L2ARIB_H
        dlean = lambda h: df + (dr - df) * (hf - h) / (hf - hr) - 0.03
        lift = lambda v: (lambda e: v + warne_lip(e['b']))  # (e6) with the lip, the lean unchanged
        quad(d0(dlean(hb2)), lift(hb2), d0(dlean(hf)), lift(hf), 'sw_ribbon')
    # (d1c) the board row lies on the wall, leaning with it where L3 moved (upright, the leaning wall hid it from b217)
    wt = lambda v: (lambda e: e['wb'] + v)
    box = bool(A.get('box') and Bs.get('box')); X = WARNE_L2BBOX; dp, dbx = dw0 + X['back'], dw0 + X['back'] + X['n'] * ROW
    if box:  # (e6) the parapet's top and back face, the floor behind the back row at its own height, to the box's wall
        for e, S in ((E, A['S']), (F, Bs['S'])): e.update(warne_l2bx(e['hl'])); e['wk'] = wall(S, e['rf'], e['bt'])
        ft, bt = (lambda e: e['ft']), (lambda e: e['bt'])
        quad(s0(dl), hl, s0(dp), hl, 'conc_grey'); quad(s0(dp), hl, s0(dp), ft, 'conc_grey')
        quad(s0(dbx), bt, (lambda e: e['wk']), bt, 'conc_grey')
    else:
        quad(s0(db), hb, w0(0.0), hb, 'conc_grey')
        # (e1) in the box, the box's face covers it; (C) u by arc length so the boards run on along the stand, v 0-1 up the row
        tb_ = TILE.get('sw_board', (2.0, 1.4))[0]; rb_ = A['rf'] + dw0; u0 = ba * math.pi / 180 * rb_ / tb_
        u1 = u0 + (bb - ba) * math.pi / 180 * rb_ / tb_
        mb.face([P(E, w0(-0.03), hb), P(F, w0(-0.03), hb), P(F, wt(-0.03), hb + WARNE_BRD_H), P(E, wt(-0.03), hb + WARNE_BRD_H)], 'sw_board',
                uv=[(u0, 0), (u1, 0), (u1, 1), (u0, 1)])
    rm = A['rf'] + dl + E['s']; tw = TILE.get('tier_rail', (2.0, 1.0))[0]; ua = ba * math.pi / 180 * rm / tw
    ub = ua + (bb - ba) * math.pi / 180 * rm / tw
    # (r4) its front lip 0.5 m, as the bowl's other tier lips: 07 shows the seats down to the fascia (rows 878-899)
    mb.face([P(E, s0(dl - 0.15), hl), P(F, s0(dl - 0.15), hl), P(F, s0(dl - 0.15), hl5), P(E, s0(dl - 0.15), hl5)],
            'tier_rail', uv=[(ua, 0), (ub, 0), (ub, 1), (ua, 1)])
    def sec(s):
        s3 = warne_l3d(s['b']); h = warne_l2bh(s['b'])[1]
        if box:  # (e6) za one rise under the front tread (row_z lifts row 0 by one rise); its riser is the parapet's face
            x = warne_l2bx(h); return dict(b=s['b'], nrow={7: X['n']}, nofront=True,
                                           S={6: (s['rf'] + dp + s3, Z(x['ft'] - X['rise'])), 7: (s['rf'] + dbx + s3, Z(x['bt']))})
        return dict(b=s['b'], nrow={7: max(1, int(round((db - dl) / ROW)))},
                    S={6: (s['rf'] + dl + s3, Z(h)), 7: (s['rf'] + db + s3, Z(hb))})
    # (s2) only the box's strips take its two aisles (l2bx); elsewhere the Warne's L2b keeps the stand's aisles (07 shows
    # a stair at each bay; with them on every strip its rows ran unbroken from b70 to the box)
    seat_steps(mb, sec(A), sec(Bs), 7, 't2', A['seat_mid'], seatq, l2b=True, l2bx=box)
    # (e6) the box's two ends: each profile closed down to the ledge's bottom (the stair corner's side keeps the old rows;
    # the two overlap in the same concrete), so neither shows an open end. The stair corner's in its bearing's plane; the
    # slot's on the slot's edge line, as slot_walls lays the stand's end (a radial face there stood out into the slot)
    for e, S in ((E, A['S']), (F, Bs['S'])):
        if not box or not any(abs((e['b'] - bc + 180) % 360 - 180) < 1e-4 for bc in WARNE_BOX): continue
        at = (lambda r, z: (*pol(e['b'], r), Z(z))) if abs(e['b'] - WARNE_BOX[0]) < 1e-4 else (lambda r, z: (*_line_r(SLOT['L'], r), Z(z)))
        rf, s3, hw_, hl_ = e['rf'], e['s'], e['hw'], e['hl']
        old_n = max(1, int(round((db - dl) / ROW))); dV, dH = (hb - hl_) / old_n, (db - dl) / old_n
        old = [(rf + dw0 + s3, hw_), (rf + dl + s3, hl_)]
        for j in range(old_n): old += [(rf + dl + s3 + j * dH, hl_ + (j + 1) * dV), (rf + dl + s3 + (j + 1) * dH, hl_ + (j + 1) * dV)]
        wo = rf + wall(S, rf, hb); old += [(wo, hb), (wo, hw_)]
        x = warne_l2bx(hl_); new = [(rf + dw0 + s3, hw_), (rf + dl + s3, hl_), (rf + dp + s3, hl_)]
        for j in range(X['n']):
            r0, r1, t = rf + dp + s3 + j * ROW, rf + dp + s3 + (j + 1) * ROW, x['ft'] + j * X['rise']
            new += [(r0, t), (r1, t)]
        wn = rf + wall(S, rf, x['bt']); new += [(wn, x['bt']), (wn, hw_)]
        for poly in (old, new):
            for tri in _tris(poly):
                pts = [at(r, z) for r, z in tri]; mb.raw(pts, 'conc_grey'); mb.raw(pts[::-1], 'conc_grey')


def warne_l2bx(hl):  # (e6) L2b's rows in the box: its front and back treads (m above the turf) from the ledge's top hl
    X = WARNE_L2BBOX; ft = hl + X['seat'] - WARNE_SEATTOP; return dict(ft=ft, bt=ft + (X['n'] - 1) * X['rise'])


def warne_box(mb, A, Bs):
    """(e1) the box storey's face for one strip, clipped to WARNE_BOX: upright on the wall's top line (section point 9,
    0.4 m behind L3's fascia) from L2b's back floor up to L3's beam bottom, one picture across the whole box (u by
    bearing, v by height, paint5 'sw_box'); its two ends closed back to the leaning wall in concrete"""
    ba, bb = A['b'], A['b'] + ((Bs['b'] - A['b']) % 360); b0, b1 = WARNE_BOX; c0, c1 = max(ba, b0), min(bb, b1)
    if c1 - c0 < 1e-6: return
    zb = WARNE['L2b'][5] - 4.2; HB = TILE['sw_box'][1]
    def at(b, k):  # section point k at bearing b, straight between the strip's two ends
        f = (b - ba) / (bb - ba); return [A['S'][k][j] + f * (Bs['S'][k][j] - A['S'][k][j]) for j in (0, 1)]
    (ra, ta), (rb, tb) = at(c0, 9), at(c1, 9); u = lambda b: (b - b0) / (b1 - b0)
    mb.face([(*pol(c0, ra), zb), (*pol(c1, rb), zb), (*pol(c1, rb), tb), (*pol(c0, ra), ta)], 'sw_box',
            uv=[(u(c0), 0.0), (u(c1), 0.0), (u(c1), (tb - zb) / HB), (u(c0), (ta - zb) / HB)])
    for bc in (b0, b1):
        if c0 - 1e-6 <= bc <= c1 + 1e-6:
            (r8, z8), (r9, z9) = at(bc, 8), at(bc, 9); rw = r8 + (r9 - r8) * (zb - z8) / (z9 - z8)  # the wall at zb
            if rw - r9 > 0.02: mb.face([(*pol(bc, r9), zb), (*pol(bc, rw), zb), (*pol(bc, r9), z9)], 'conc_grey')
    # (e2) over the set-back wall: L3's beam face (0.4 m lean, as outside the box) and the slab's underside at the beam's
    # bottom back to the wall; the section's own sloped wall-to-fascia face (point 9 to 10) lies hidden above and behind
    (ra10, ta10), (rb10, tb10) = at(c0, 10), at(c1, 10)
    if A.get('box') or Bs.get('box'):
        tw3, tv3 = TILE.get('sw_fascia3', (2.0, 1.08)); u3 = lambda c, r: math.radians(c) * r / tw3  # (ORCH 21:32) the ribbon's
        # bands as the bowl's own L3 face carries them (v from the face's foot, slant length over the tile's height)
        mb.face([(*pol(c0, ra10 + 0.4), ta), (*pol(c1, rb10 + 0.4), tb), (*pol(c1, rb10), tb10), (*pol(c0, ra10), ta10)], 'sw_fascia3',
                uv=[(u3(c0, ra10), math.hypot(0.4, ta - ta10) / tv3), (u3(c1, rb10), math.hypot(0.4, tb - tb10) / tv3),
                    (u3(c1, rb10), 0.0), (u3(c0, ra10), 0.0)])
        mb.face([(*pol(c0, ra), ta), (*pol(c1, rb), tb), (*pol(c1, rb10 + 0.4), tb), (*pol(c0, ra10 + 0.4), ta)], 'sw_conc')


def mcc_l3h(b):  # L3's back-row height at bearing b (MCC['L3back'] table, held flat past its ends)
    t = MCC['L3back'][1]; u = MCC['b0'] + mcc_rel(b)
    return float(np.interp(u, [p[0] for p in t], [p[1] for p in t]))


def mcc_ctop(b):  # the concourse back wall's top at bearing b (MCC['conc'] table, held flat past its ends)
    t = MCC['conc'][2]; u = MCC['b0'] + mcc_rel(b)
    return float(np.interp(u, [p[0] for p in t], [p[1] for p in t]))


def mcc_rwall(b):  # the recess's back wall's material at bearing b (white where the bank runs back to it: L4's front)
    if mcc_v(b, 'recess') <= mcc_v(b, 'bank')[1] + 0.01: return 'mcc_white'
    # (t57) left of the lit wall, behind the core's stair, a mid grey: the photo has the pale stair there (x 360-430,
    # y 550-600), and the darker void colour made it a black hole
    r0, r1 = MCC['rlit']
    if mcc_rel(b) < mcc_rel(r0): return 'mcc_rback2'
    return 'mcc_rback' if mcc_rel(b) < mcc_rel(r1) else 'mcc_recess'


def mcc_profile(b, rf, rtb, matat):
    """the 14-point section (same roles as the bowl's: k 3/7/11 seat tiers L1/L2/L4, k 6/10 rail lips) for the
    MCC, up to L4's back row (the bowl's own back wall and soffit follow). What lies between L2 and L4 (glazed
    storey, L3, the plate and the bank) is mcc_extras' job."""
    Z = lambda h: h - 4.2; M = MCC
    return [(rf, -5.3, None), (rf, -4.2, 'fence'), (rf + 1.5, -4.2, 'conc_grey'),
            (rf + M['L1'][0], Z(M['L1'][1]), matat('t1', b)),                 # L1
            (rf + M['conc'][0], Z(M['conc'][1]), 'conc_grey'),              # concourse floor
            (rf + M['conc'][0], Z(mcc_ctop(b)), 'mcc_conc'),                # concourse back (shopfronts, lit)
            (rf + M['L2'][0], Z(M['L2'][3]), 'mcc_dark'),                   # L2 underside, out to its front lip
            (rf + M['L2back'][0], Z(M['L2back'][1]), matat('t2', b)),       # L2
            (rf + mcc_v(b, 'recess'), Z(M['L2back'][1]), 'conc_grey'),      # floor behind the glazed storey
            (rf + mcc_v(b, 'recess'), Z(mcc_v(b, 'L4')[1]), mcc_rwall(b)),  # back wall up to the L4 front (the recess)
            (rf + mcc_v(b, 'L4')[0], Z(mcc_v(b, 'L4')[2]), 'mcc_white'),    # L4 front
            (rtb, Z(mcc_l4back(b)), matat('t3', b))]                        # L4 (photo 01's rows, flat back: mcc_l4new)


def mcc_extras(mb, A, Bs, seatq):
    """the MCC's middle storeys between L2 and L4 for one strip, cut where the plate and the slate panel start and
    end so each piece is wholly one thing (a whole strip took one look from its start: the plate's monogram ran past
    its end and the rails overlapped it)"""
    ba, bb = A['b'], A['b'] + ((Bs['b'] - A['b']) % 360)
    cuts = sorted([ba] + [cc for cc in (ba + ((c - ba) % 360) for c in (*MCC['plate'], MCC['panel'][0], *MCC_FEAT['l3end'],
                                                                     MCC_FEAT['l3pan']))
                          if ba < cc < bb]) + [bb]
    end = lambda b: dict(b=b, rf=A['rf'] + (b - ba) / (bb - ba) * (Bs['rf'] - A['rf']))
    for s0, s1 in zip(cuts, cuts[1:]):
        mcc_span(mb, end(s0), end(s1), A['seat_mid'], seatq)


def mcc_span(mb, E, F, sm, seatq):
    """one piece of mcc_extras, as polylines in (d, h); the visible side of each segment is on its left going along
    it (as the bowl profile: up a front wall, out along a floor, forward under a soffit). A height may be a function
    of bearing (L3's back row)."""
    M = MCC; ba, bb = E['b'], F['b']; rel = lambda b: (b - M['b0']) % 360; bm = rel(0.5 * (ba + bb))
    opn = mcc_v(0.5 * (ba + bb), 'open')
    H = lambda h, e: h(e['b'] % 360) if callable(h) else h
    P = lambda e, d, h, dz=0.0: (*pol(e['b'], e['rf'] + d), H(h, e) + dz - 4.2)
    def run(pts, ms):
        for (d0, h0), (d1, h1), m in zip(pts, pts[1:], ms):
            uv = None
            if d0 == d1 and m.startswith('mcc_'):  # an MCC wall: u from one radius for the whole stand (each strip
                # started its own u before, so the glass's lit doorway showed as a pale bar on every strip), the glass
                # fitted to its storey's height
                tu, tv = TILE.get(m, (1.0, 1.0)); rm = M['R0'] + d0; kk = math.pi / 180
                ua, ub = ba * kk * rm / tu, bb * kk * rm / tu
                fit = m in ('mcc_glaze', 'mcc_glaze_b', 'mcc_lounge')
                vE, vF = ((1.0, 1.0) if fit else ((H(h1, E) - H(h0, E)) / tv, (H(h1, F) - H(h0, F)) / tv))
                uv = [(ua, 0), (ub, 0), (ub, vF), (ua, vE)]
            mb.face([P(E, d0, h0), P(F, d0, h0), P(F, d1, h1), P(E, d1, h1)], m, uv=uv)
    def rail(d, h, rh=1.0, m='tier_rail_mcc'):  # u from one radius for the whole stand, so the pattern runs on
        # unbroken from piece to piece
        rm = M['R0'] + d; tw = TILE.get(m, (4.0, 1.0))[0]
        ua = ba * math.pi / 180 * rm / tw; ub = bb * math.pi / 180 * rm / tw
        mb.face([P(E, d, h), P(F, d, h), P(F, d, h, rh), P(E, d, h, rh)], m,
                uv=[(ua, 0), (ub, 0), (ub, 1), (ua, 1)])
    def steps(d0, h0, d1, h1, n, tn, flat0=False):  # stepped rows (riser + tread), queued for seats3d like the
        # bowl's tiers. flat0: the front row on the slab itself (no riser in front of the rail), the rest rise to h1
        dH = (d1 - d0) / n
        for j in range(n):
            k = j - 1 if flat0 else j; r0, r1 = d0 + j * dH, d0 + (j + 1) * dH; z = {}
            for nm, e in (('E', E), ('F', F)):
                a, b_ = H(h0, e), H(h1, e); dV = (b_ - a) / (n - 1 if flat0 else n) if n > 1 or not flat0 else 0.0
                z[nm] = (a + max(k, 0) * dV, a + (k + 1) * dV)
            (ze0, ze1), (zf0, zf1) = z['E'], z['F']
            if ze1 > ze0: mb.face([P(E, r0, ze0), P(F, r0, zf0), P(F, r0, zf1), P(E, r0, ze1)],
                                  'mcc_riser_d' if tn == 'm3' else 'mcc_tread_riser')
            # pale, as L4's; L3's dark as the other tiers' (t62i): photo 01 is dark between its rows and under its
            # front row (step1/prow_ruler_photo2.png), where the pale tread showed as cream stubs between the seats'
            # stems (step1/ptick_62hi.png)
            mb.face([P(E, r0, ze1), P(F, r0, zf1), P(F, r1, zf1), P(E, r1, ze1)], 'tread_dark' if tn == 'm3' else 'mcc_tread')
            if not (opn and tn == 'mbk' and not mcc_v(0.5 * (ba + bb), 'rwall')):  # no seats on a bare open floor
                seatq.append((tn, j, ba, bb, E['rf'] + r0, F['rf'] + r0, ze1 - 4.2, zf1 - 4.2, dH, dH, sm))
    dL2, h2a, h2b, h2c = M['L2']; cd = M['conc'][0]
    run([(cd, mcc_ctop), (dL2 - 0.17, h2a)], ['mcc_ceil'])                     # concourse ceiling, up from the slab's foot
    if bm >= rel(M['panel'][0]):  # slate balustrade, no slab under it; its rail set back on the first row
        _, p0_, p1_ = M['panel']
        run([(dL2 - 0.17, p0_), (dL2 - 0.17, p1_), (dL2, p1_)], ['mcc_panel', 'mcc_panel']); rail(dL2 + 0.3, h2c)
    else:  # L2's slab edge: a grey strip under a white band, the rail on its coping
        run([(dL2 - 0.17, h2a), (dL2 - 0.17, h2b), (dL2 - 0.17, h2c), (dL2, h2c)], ['mcc_grey', 'mcc_white', 'conc_light'])
        rail(dL2 - 0.15, h2c)
    gd, _ = M['glaze']; l2d, l2h = M['L2back']; sh = M['sill']
    run([(l2d, l2h), (l2d, sh), (gd, sh)], ['conc_light', 'conc_light'])                           # the glass's sill
    d3, h3a, h3b = M['L3']
    # L3's slab edge as L2's: a grey strip 0.34 m under the white fascia, the soffit behind it back to the glass, which
    # runs up to it (photo 01 at x 1100: white 985-1005, grey (90, 92, 90) to 1030, the soffit's dark to 1052, then the
    # storey; a 0.21 m upright of soffit over the glass's head read as a maroon line, t2). The strip was 0.55 m of pale
    # concrete, which read cream.
    gs = h3a - 0.34
    # glazed storey. The bay between the piers at 336.1 and 342.7 its own material: photo 01 reads it as bright as the
    # rest (the stand across mirrored in it), where the game's light left it half as bright (t15: 42-50 against 66-102)
    gb = M['glaze_b']; run([(gd, sh), (gd, gs)], ['mcc_glaze_b' if rel(gb[0]) <= bm < rel(gb[1]) else 'mcc_glaze'])
    l3d = M['L3back'][0]; ld, lh = M['lounge']; pd = M['plate_d']; p0, p1 = M['plate_h']
    x0, xt, x1, x2 = MCC_FEAT['l3end']; zbox, zgap = rel(x0) <= bm < rel(x1), rel(x1) <= bm < rel(x2)
    if zbox or zgap:  # (t62e) L3's left end: its grey strip over a dark slot, then (the box) a white slab, a glass
        # balustrade, the box's floor, back wall and ceiling, a bulkhead up to the lounge's soffit (photo 01 at x 0-190: the
        # slab y 960-1030, people over the glass, a tan back wall at x 105-175, the ceiling y 850-860). Left of the
        # box's end (the gap) the slot alone, the box's end seen past it (mcc_features). No rows, rail or seats
        hb, hf, hg, hc, bw = MCC_FEAT['l3box']; sf = lambda d: p0 + (d - pd - 0.05) * (lh - p0) / (ld - pd - 0.05)
        run([(gd, gs), (d3, gs), (d3, h3a), (d3 + 0.6, h3a), (d3 + 0.6, hb), (d3, hb)],
            ['mcc_soffit', 'mcc_grey', 'mcc_slot', 'mcc_slot', 'mcc_soffit_b'])  # (t62i) its own paint: on mcc_void it read
            # navy (36, 53, 70) at x 20-160 y 1035-1075, photo 01's soffit with its lights (78, 83, 85)
            # (t62l) the slab's underside the soffit's dark: lit by the turf, mcc_slot read as a green stripe (rayhit.py
            # at x 60 y 1022: mcc_slot, facing down at 16.90)
        if zbox:  # (t62g) open up to the lounge's soffit, no ceiling or bulkhead: photo 01 at x 100-175 shows the tan back
            # wall from the glass up to the soffit's dark diagonal (y 825), where t62f's bulkhead read grey (133, 144, 152)
            # (t62m) left of the timber the wall grey over 19.6 m (photo 01 (99, 103, 113) at x 70-120 y 815-860, seen through
            # the end's glass: t62l's mcc_bx_in read olive (75, 77, 67) there, rayhit.py 317.14 at 20.1 m)
            # (w4 f17, ORCH 02:22) the back wall one grey, the corridor's own (mcc_cwall) from the floor to the soffit: from his
            # f17 camera its olive left and tan right (mcc_bx_in, mcc_bx_tan) read as a jumble of slabs behind the glass
            run([(d3, hb), (d3, hf), (bw, hf), (bw, sf(bw))], ['mcc_bx_w', 'conc_grey', 'mcc_cwall'])
            # (t62k) the glass full height to a grey fascia under the soffit (photo 01 at x 0-85: people behind clear glass
            # from the slab, y 967, to y 857; the fascia (126, 127, 112) to y 840), where t62j's stopped at 18.78 and
            # showed the back wall over it as a brown band
            run([(d3, hf), (d3 - 0.1, hg), (d3 - 0.1, hc)], ['mcc_bx_gl', 'mcc_swall'])
            # (w4 f17, ORCH 02:22) no counter along the glass's foot: from his f17 camera it stood as a loose grey bar
    else:
        run([(gd, gs), (d3, gs), (d3, h3a), (d3, h3b), (d3 + 0.1, h3b)], ['mcc_soffit', 'mcc_grey', 'mcc_white', 'conc_light'])
        rail(d3 + 0.15, h3b)                                                                      # L3 rail
        # (t62i) its glass: photo 01 dims the front row behind it, under the monograms (x 1300-1560, y 900-960)
        run([(d3 + 0.17, h3b), (d3 + 0.17, h3b + 0.95)],
            ['mcc_mesh_d' if rel(x2) <= bm < rel(MCC_FEAT['l3pan']) else 'mcc_rglass'])
        # (t62i) six rows: photo 01 at x 480-660 (step1/prows_62h.png) has six and a part row at the doors, t62h five
        run([(d3 + 0.1, h3b), (d3 + 0.1, h3b - L3WELL)], ['conc_light'])  # the coping's back, down to the front row
        steps(d3 + 0.1, h3b - L3WELL, l3d, mcc_l3h, 6, 'm3', flat0=True)                          # L3 seats
        for ab in L3_AISLES:  # (t64c) L3's stair: white steps up its rows, a black rail on its left (photo 01 at x 890-1075
            # y 870-995, bearing 326.4-326.8 by rayhit.py on its risers; t64b had none, Sonnet). Seats keep off it (seats3d)
            if (ab - ba) % 360 >= bb - ba: continue
            t_ = ((ab - ba) % 360) / (bb - ba); rf_ = E['rf'] + t_ * (F['rf'] - E['rf']); d0_, d1_ = d3 + 0.1, l3d
            dH_ = (d1_ - d0_) / 6; za_, zb_ = h3b - L3WELL, H(mcc_l3h, dict(b=ab, rf=rf_)); dV_ = (zb_ - za_) / 5
            sd = lambda d, side: dict(b=ab + side * math.degrees(0.6 / (M['R0'] + d)), rf=rf_)
            for j in range(6):
                r0_, r1_ = d0_ + j * dH_ - 0.03, d0_ + (j + 1) * dH_; z0_ = za_ + max(j - 1, 0) * dV_; z1_ = za_ + j * dV_ + 0.03
                L_, R_ = sd(r0_, -1), sd(r0_, 1); L1_, R1_ = sd(r1_, -1), sd(r1_, 1)
                if z1_ > z0_ + 0.04: mb.face([P(L_, r0_, z0_), P(R_, r0_, z0_), P(R_, r0_, z1_), P(L_, r0_, z1_)], 'mcc_step_m')
                mb.face([P(L_, r0_, z1_), P(R_, r0_, z1_), P(R1_, r1_, z1_), P(L1_, r1_, z1_)], 'mcc_white')
            # the rail: 0.9 m over the nosings on the stair's left edge, a post at each end
            a_, b_ = sd(d0_, -1), sd(d1_ - dH_ / 2, -1); za1, zb1 = za_ + 0.9, za_ + 5 * dV_ + 0.9
            mb.beam(P(a_, d0_, za1), P(b_, d1_ - dH_ / 2, zb1), 0.04, 0.04, 'mcc_rail_k')
            for e_, d_, z_ in ((a_, d0_, za_), (b_, d1_ - dH_ / 2, za_ + 5 * dV_)):
                mb.beam(P(e_, d_, z_), P(e_, d_, z_ + 0.9), 0.04, 0.04, 'mcc_rail_k')
    bmid = 0.5 * (ba + bb)
    b0d, b1d, btop, nb = mcc_v(bmid, 'bank')
    pl0, pl1 = M['plate']; on_plate = rel(pl0) <= bm < rel(pl1)
    # the lounge's soffit out to the plate: a soffit like L3's (the concourse ceiling's fit turned it maroon, t7)
    # (t62d) under the left zones' void the soffit its own lift: seen past the end it read pink (147, 140, 152) at x 10-60
    # y 815-828, photo (160, 167, 174)
    sof = 'mcc_soffit_e' if mcc_v(bmid, 'rwall') else 'mcc_soffit'
    if zbox or zgap:  # (t62f) the soffit seen past the box in shade, dark grey: photo 01 (77, 85, 98) at x 60-125 y 812-822,
        # mcc_soffit_e's lift read pink (142, 126, 132) there
        run([(ld, lh), (pd + 0.05, p0)], ['mcc_soffit_b'])
        # (w4 f23, ORCH 03:30) the slot's floor on it, facing up, pale tan: from the L4 rows above (his f23 camera) the
        # soffit's back showed as a near-black sloped slab (17, 21, 26) in the doorway, where R2's tunnel has a lit floor
        run([(pd + 0.05, p0 + 0.03), (ld, lh + 0.03)], ['conc_beige'])
    else:
        run([(l3d, mcc_l3h), (ld, mcc_l3h), (ld, lh), (pd + 0.05, p0)], ['conc_grey', 'mcc_lounge', sof])  # lounge
    if on_plate:  # the plate (sign_mcc), u across its own length
        ua, ub = (ba - pl0) % 360 / (pl1 - pl0), ((ba - pl0) % 360 + bb - ba) / (pl1 - pl0)
        mb.face([P(E, pd, p0), P(F, pd, p0), P(F, pd, p1), P(E, pd, p1)], 'sign_mcc', uv=[(ua, 0), (ub, 0), (ub, 1), (ua, 1)])
        run([(pd, p1), (b0d, p1)], ['conc_light'])
    else:  # either side of the plate: a thin white band from the plate's foot, the bank's low rail on it (wide
        # panels, photo 01: a post every 1.25 m, step1/brg.py at x 2470-2608)
        p1, bh = M['bank_f']; rw = mcc_v(bmid, 'rwall')
        if rw:  # the bank's back row alone, on a white wall over the dark void (its foot the band's floor)
            wd, wb, wt = rw
            # the void a cool dark grey: photo (61, 65, 72) at x 185-230, y 705-735 (mcc_recess rendered black, t57)
            # (t61) its slab 0.6 m under the bank's (photo 01 at x 40-70: the void dark from y 802 to 838, then the
            # slab's pale edge (142, 148, 142) to 864; fpx.py 19.48-19.18 m; t60h ran the bank's slab on at 19.73-20.07,
            # a white band at y 802-820 over the end wall's lowest steps), the void's ceiling under it smooth charcoal
            q0, q1 = p0 - 0.55, p1 - 0.59
            # (t62) the void and slab their own paints: on mcc_rback2 (lifted red for the deep recess) the void rendered
            # rose (107, 98, 107) at x 40-120 y 805-835, photo (80, 87, 101); on mcc_slab the slab white (199, 208, 216) at
            # x 20-80 y 840-860, photo (133, 134, 125)
            # (t62f) over L3's corridor its face starts at the lounge's soffit: from the slab it hung over the corridor's
            # back wall, navy at x 290-330 y 845-860 (rayhit.py: mcc_void at 318.56, 19.85) where photo 01 has the wall
            wq = p0 + (wd - pd - 0.05) * (M['lounge'][1] - p0) / (M['lounge'][0] - pd - 0.05) if bm >= rel(x1 - 0.3) else q1
            # (t62g) the slab stops at the box's end: past it photo 01 (x 75-160, y 840-865) has the soffit's dark and the
            # box's end, where t62f's slab ran on cream (rayhit.py: mcc_slab_l at 318.61)
            slab = bm < rel(x1)
            # (w4 f17, ORCH 02:22) over the box the slab's edge sits on the glass's head, its underside closed back to the
            # fascia: from 9 cm under the head, open below, his f17 camera saw it as a dark beam floating across the box.
            # In the fascia's own grey (mcc_swall, photo 01's grey fascia over the glass): in the slab's it read as a brown
            # beam beside the fascia's grey, one band in two tones
            if slab and zbox:
                run([(pd, MCC_FEAT['l3box'][2]), (pd, q1), (wd, q1)], ['mcc_swall', 'mcc_void'])
                run([(d3 - 0.1, MCC_FEAT['l3box'][2]), (pd, MCC_FEAT['l3box'][2])], ['mcc_swall'])
            elif slab: run([(pd, q0), (pd, q1), (wd, q1)], ['mcc_slab_l', 'mcc_void'])
            mv_ = 'mcc_void_f' if MCC_VOID_F[0] <= bmid % 360 < MCC_VOID_F[1] else 'mcc_void'  # (lv4c) f17's stretch
            run([(wd, wq), (wd, wb), (wd, wt)], [mv_, 'mcc_white'])
            # (t62c) both sides: seen from below its back side was culled and the lounge's red-lifted soffit behind it
            # showed through, pink (127, 101, 115) at x 40-80 y 810-820 where photo 01 has (77, 84, 95) (rayhit.py: void
            # first at 138.7 m, the soffit at 140.0)
            run([(wd, wb), (wd, wq)], [mv_])
            if slab:
                run([(wd, q1), (pd, q1)], ['mcc_void'])
                # its ceiling lit by the turf's green alone: teal (18, 46, 48) at x 100-140 y 855-868, photo (98, 85, 70)
                # (t62m) over the box the grey of its wall's top: seen through the end's glass it read as a green
                # diagonal at x 90-178 y 843-865 (rayhit.py at x 111 y 852: mcc_void_c at 318.12)
                run([(wd, q1 - 0.05), (pd, q1 - 0.05)], ['mcc_bx_up' if zbox else 'mcc_void_c'])
            rail(wd + 0.05, wt + 0.33, 0.04, 'steel_dark'); rail(wd + 0.05, wt + 0.56, 0.04, 'steel_dark')
            p1 = btop  # the row behind the wall, its floor under the wall's top
        else:
            # the slab's edge (0.34 m here, p1 the bank's floor): white over a dark grey band, half each (t61: photo 01 at
            # x 400-600, white y 768-781 then (87, 89, 84) to 797; t60h-t61 white 762-786, all of it; t61c white 761-775,
            # band (87, 92, 87) to 797, step1/colcol.py). Under it the rays reach the lounge's back wall (rayhit.py)
            run([(pd, p0), (pd, p1 - 0.17), (pd, p1), (b0d, p1)], ['mcc_slab_d', 'mcc_slab', 'conc_light'])
        if not opn:
            rail(pd + 0.15, p1, bh, 'tier_rail_mcc2')  # open, the front row seen through it (photo 01)
    steps(b0d, p1, b1d, btop, nb, 'mbk', flat0=True)  # the bank, its front row on the plate's top or the band's
    rec = mcc_v(bmid, 'recess')
    if rec > b1d + 0.01:
        run([(b1d, btop), (rec, btop)], ['mcc_dark'])                                              # recess floor
        # (t62) a pale rail along the bank's back (photo 01 at x 900: lit, y 574-583 over the back row's seats, about
        # 23.05 m up at 28.45 m, step1/invpx.py)
        rail(b1d + 0.05, btop + 0.72, 0.06, 'steel_galv')
    F4, w4, lip4 = mcc_v(bmid, 'L4')
    # (t63) the slot by the strip's middle, as the loft takes it: by its start, drum 1's strip at 328.5 lost its soffit and
    # fascia while the loft kept it whole, a hole to the far end's housing and glass (rayhit.py at x 1300 y 440: backglass
    # at r 132), the "slab jumble" beside the drum
    if rec > F4 + 0.05 and not mcc_m(bmid) and mcc_slot_of(bmid) is None:
        # (t62) the recess runs 1.9 m back under L4's front: its grey soffit, then the white fascia (photo 01 at x 700: the
        # fascia to y 514, the soffit (91, 94, 101) to 533, a dark edge at 535; with the wall at 29.6 the soffit did not
        # show and the wall read as a flat black band, t61e). Not in a drum's slot, where the stair goes up through it
        run([(rec, w4), (F4, w4), (F4, lip4)], ['mcc_l4sof', 'mcc_white'])
    if mcc_m(bmid):  # L4 lowered: its white front down to L4wall, a dark soffit under it back to the recess. The recess
        # wall stays at the middle's depth, behind the lounge (at the lowered front it hid the glass storey, L3 and the
        # lounge under a flat purple wall, t46)
        F4, w4, lip4 = mcc_v(bmid, 'L4'); wk = mcc_v(bmid, 'walk')
        if wk is None:
            run([(mcc_v(bmid, 'recess'), w4), (F4, w4), (F4, lip4)], ['mcc_recess', 'mcc_white'])
        else:  # a walkway in front of L4's lowered front: the void's soffit, a white fascia, its floor, its rail
            wd, wh, wr = wk
            run([(mcc_v(bmid, 'recess'), w4), (wd, w4), (wd, wh), (F4, wh), (F4, lip4)],
                ['mcc_recess', 'mcc_white', 'conc_light', 'mcc_white'])
            rail(wd + 0.1, wh, wr - wh, 'tier_rail_l4')


MCC_OUT = []  # (b0, b1, xy polygon): footprints no seat may stand in (the stair drums and block), from mcc_features
MCC_OUT3 = []  # the same for L4's seats: the drums' slots, from mcc_features
MCC_OUTL3 = []  # the same for L3's seats: its left end's stair and box, from mcc_features
SLOT = {}  # drum index -> its slot as the loft cut it (bearings, depth, heights), for mcc_features
L3_AISLES = [326.5]  # (t64c) L3's stair bearings (mcc_span)
DRUM_AISLES = []  # each drum aisle's bearing, an aisle of the bank's rows for respace (straight seat ends at its rails)


def mcc_slot_of(b):
    """the drum whose slot through L4's front rows takes the strip starting at bearing b, or None"""
    g0, g1, _ = MCC_FEAT['slot']
    for i, bc in enumerate(MCC_FEAT['drums']):
        if g0 <= (b - bc + 180) % 360 - 180 < g1: return i
    return None


def mcc_slot(mb, A, Bs, i, left, right):
    """one strip of a drum's slot through L4's front rows (photo 01 at full size: the stair goes on from the drum's
    top through a gap in the white fascia): a floor level with the drum's top, a white back wall up to the last row
    cut (the first row left standing rises from it), the recess's face under the floor, and at the slot's ends white
    cheek walls standing 0.9 m over the rows they cut (the photo's white pier right of the drum)"""
    m = MCC_FEAT['slot'][2]; ht = MCC_FEAT['drum'][2] - 4.2; bt = MCC['bank'][2] - 4.2
    n = A['nrow'][11]; G = {}
    for nm, e in (('A', A), ('B', Bs)):  # as seat_steps lays L4's rows: A's row count on both sides, the front row flat
        (ra, za), (rb, zb) = e['S'][10][:2], e['S'][11][:2]; dH, dV = (rb - ra) / n, (zb - za) / (n - 1)
        G[nm] = (e['b'], ra, za, ra + m * dH, za + (m - 1) * dV, e['rf'] + MCC['L4'][0] + 0.2, dV)  # (t62) not the deeper recess
    P = lambda s, r, z: (*pol(G[s][0], r), z)
    (_, raA, zaA, rdA, ztA, rcA, dvA), (_, raB, zaB, rdB, ztB, rcB, _) = G['A'], G['B']
    # the recess's face, dark (t63c: white it read as the pier 60 px wider than photo 01's, x 1278-1337 dark there)
    mb.face([P('A', rcA, bt), P('B', rcB, bt), P('B', rcB, ht), P('A', rcA, ht)], 'mcc_recess')
    mb.face([P('A', rcA, ht), P('B', rcB, ht), P('B', rdB, ht), P('A', rdA, ht)], 'conc_light')  # floor
    mb.face([P('A', rdA, ht), P('B', rdB, ht), P('B', rdB, ztB), P('A', rdA, ztA)], 'mcc_white')  # back wall
    # (t63d) the recess's back wall under the rows left standing (the loft drops k 9 in a slot): without it a ray in under
    # the next strip's soffit ran on under L4's rows to the far end's glass, a white patch right of drum 1's pier at x
    # 1256-1337 y 420-510 (rayhit.py at x 1300 y 470: backglass at r 132; photo 01 (69, 74, 85) there)
    W = {}
    for nm, e in (('A', A), ('B', Bs)):
        (ra, za), rb = e['S'][10][:2], e['S'][11][0]; rr = e['rf'] + mcc_v(e['b'], 'recess')
        W[nm] = (rr, za + math.floor((rr - ra) / ((rb - ra) / n)) * G[nm][6] - 0.02)  # under the row standing over it
    if W['A'][0] > rdA + 0.05 and W['B'][0] > rdB + 0.05:
        # (t63e) its own mid grey, lit from the stair well: mcc_recess rendered (31, 38, 38) there (t63d)
        mb.face([P('A', W['A'][0], ht), P('B', W['B'][0], ht), P('B', *W['B']), P('A', *W['A'])], 'mcc_well')
    # (t38 had no left cheek, its slot right of the drum over the return wall; t63's starts over the drum's centre, where
    # photo 01 has the stair well's white side wall with the handrail climbing it, x 1075-1137 y 405-445, and without
    # it the cut rows' ends showed as a yellow block, rayhit.py at x 1178 y 414: mcc_tread_riser)
    for s, on in (('A', left), ('B', right)):
        if not on: continue
        # (t63c) the left one only to the cut rows' tops: 0.9 m over them it stood as a white tooth over L4's front
        # at each drum (t63b, pdrums_63b.png), where the photo's seats run on to the handrail
        up = 0.05 if s == 'A' else 0.9
        _, ra, za, rd, zt, _, _ = G[s]; w = [P(s, ra, ht), P(s, rd, ht), P(s, rd, zt + up), P(s, ra, za + up)]
        # one face: the material draws both sides (a reversed copy z-fought it, as the coping's). (t63d) grey, the pier's
        # (photo 01 (174, 184, 192) at x 1200-1240 y 420-460; white it read as a post at the rail's end)
        mb.face(w, 'mcc_wall')
    sl = SLOT.setdefault(i, dict(b0=A['b'], b1=Bs['b'], ra=raA - A['rf'], rd=rdA - A['rf'], top=ztA + 4.2, dV=dvA))
    if left: sl['b0'] = A['b']
    if right: sl['b1'] = Bs['b']


def mcc_features(mb, fb):
    """the MCC's pillars, piers, struts, stair drums and stair block (MCC_FEAT), each at its own bearing"""
    M = MCC; F = MCC_FEAT; Z = lambda h: h - 4.2
    at = lambda b, d: pol(b, fb(b % 360)[0] + d)
    def block(b0, b1, d0, d1, h0, h1, m, top=None):
        mb.prism([at(b0, d0), at(b1, d0), at(b1, d1), at(b0, d1)], Z(h0), Z(h1), m, top=top or m)
    def rprism(pts, z0, m):  # a prism with a sloping top, pts (x, y, top z): walls face out (as mb.wall), the top up
        if sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(pts, pts[1:] + pts[:1])) < 0: pts = pts[::-1]
        for p, q in zip(pts, pts[1:] + pts[:1]):
            mb.face([(p[0], p[1], z0), (q[0], q[1], z0), (q[0], q[1], q[2]), (p[0], p[1], p[2])], m)
        mb.face([tuple(p) for p in pts], m)
    dL2, h2a = M['L2'][0] - 0.17, M['L2'][1]; cd, cf, _ = M['conc']
    ceil = lambda d, b: h2a + (d - dL2) / (cd - dL2) * (mcc_ctop(b) - h2a)  # the concourse ceiling d behind the fence
    for b0, b1 in F['conc_pillars']: block(b0, b1, 23.2, 23.8, cf, ceil(23.8, b0), 'mcc_pier')
    bc, d, r = F['rpier']; mb.cyl(at(bc, d), r, Z(cf), Z(ceil(d, bc)), 'mcc_rpier', n=16)  # warm-lit (photo 01)
    for b0, b1, d, h0, h1, u0, u1 in F['screens']:  # a dark box, its lit face to the field, hung from the ceiling
        block(b0, b1, d, d + 0.12, h0, h1, 'mcc_recess')  # black cases (steel_dark lit pale blue at their sides, t13)
        mb.face([(*at(b0, d - 0.01), Z(h0)), (*at(b1, d - 0.01), Z(h0)), (*at(b1, d - 0.01), Z(h1)), (*at(b0, d - 0.01), Z(h1))],
                'mcc_tv', uv=[(u0, 0), (u1, 0), (u1, 1), (u0, 1)])
        bm_ = 0.5 * (b0 + b1); mb.beam((*at(bm_, d + 0.06), Z(h1)), (*at(bm_, d + 0.06), Z(ceil(d, bm_))), 0.06, 0.06, 'mcc_recess')
    # the piers grey concrete in the shade (photo 01: 99-124 at x 1100, 1750, 2450), not the bowl's pale concrete, which
    # rendered them near white (t15: 200-216)
    for b0, b1 in F['glaze_piers']: block(b0, b1, 26.5, 26.8, M['sill'], M['glaze'][1], 'mcc_gpier')
    ld, lh = M['lounge']; dg = lambda b, m: math.degrees(m / (fb(b % 360)[0] + ld))
    for bc, w in F['lounge_piers']:
        if mcc_rel(bc) < mcc_rel(F['l3front'][3]): continue  # (t62e) inside L3's left end: its own pier (below)
        h0 = mcc_l3h(bc); hw = 0.5 * dg(bc, w)
        block(bc - hw, bc + hw, ld - 0.4, ld, h0, lh, 'mcc_gpier')
        foot = (*at(bc, ld - 0.5), Z(h0 + 0.2))  # a raking pair, spread 1.5 m either side at the soffit, met at the foot
        for s in (-1, 1):
            b = bc + s * dg(bc, 1.5); mb.beam((*at(b, ld - 0.6), Z(lh - 0.15)), foot, 0.12, 0.12, 'steel_dark')
    dc, rad, htop, hrim = F['drum']; btop = M['bank'][2]; tl, tk, g, f0, f1, hL = F['flight']
    for i, bc in enumerate(F['drums']):
        c = np.array(at(bc, dc))
        # the drum's own frame: et along the rows (bearing up, to the right on screen), er away from the field
        er = np.array(at(bc, dc + 1.0)) - c; er /= np.linalg.norm(er)
        et = np.array(at(bc + 0.01, dc)) - c; et -= er * et.dot(er); et /= np.linalg.norm(et)
        L = lambda t, d: tuple(c + t * et + (d - dc) * er)
        # the drum, open at its front left where the flight climbs into it: the steps' white side against the dark
        # inside above them (photo 01), so the cylinder stops at the knee (tk) and at the flight's back (f1)
        qa = math.asin(tk / rad); qb = 1.5 * math.pi - math.asin((f1 - dc) / rad)
        arc = [L(rad * math.sin(q), dc - rad * math.cos(q)) for q in np.linspace(qa, qb, 30)]
        mb.prism(arc + [L(tk, f1)], Z(btop - 1.5), Z(htop), 'mcc_drum', top='conc_light')
        mb.face([L(tl, f1 - 0.01) + (Z(btop),), L(tl, f1 - 0.01) + (Z(htop),), L(tk, f1 - 0.01) + (Z(htop),),
                 L(tk, f1 - 0.01) + (Z(btop),)], 'mcc_recess')
        pr = rad + 0.3; MCC_OUT.append((bc - 3.0, bc + 3.0, [(c[0] + pr * math.cos(2 * math.pi * k / 24), c[1] + pr * math.sin(2 * math.pi * k / 24)) for k in range(24)]))
        # the aisle up through the bank to the flight's foot (photo 01: light steps, two to each row, between the
        # rows' ends; a U-shaped grab rail at each row's end and a blue row plate on the end seats). The bank's rows
        # as mcc_span lays them: n rows 0.8 m deep from b0d, the front one on the plate's top
        a0, a1 = F['aisle']; b0d, b1d, _, nb = M['bank']; pl0, pl1 = M['plate']
        p1 = M['plate_h'][1] if mcc_rel(pl0) <= mcc_rel(bc) < mcc_rel(pl1) else M['bank_f'][0]; dV = (btop - p1) / (nb - 1)
        dH = (b1d - b0d) / nb; hr = lambda j: p1 + j * dV
        for j in range(nb):
            d0_ = b0d + j * dH
            if j:  # the half step in the row in front, then the row's own riser's top half
                mb.prism([L(a0, d0_ - 0.5 * dH), L(a1, d0_ - 0.5 * dH), L(a1, d0_), L(a0, d0_)], Z(hr(j - 1)),
                         Z(hr(j - 1) + 0.5 * dV), 'mcc_white', top='conc_light')
                mb.face([L(a0, d0_ - 0.005) + (Z(hr(j - 1) + 0.5 * dV),), L(a1, d0_ - 0.005) + (Z(hr(j - 1) + 0.5 * dV),),
                         L(a1, d0_ - 0.005) + (Z(hr(j)),), L(a0, d0_ - 0.005) + (Z(hr(j)),)], 'mcc_white')
            mb.face([L(a0, d0_) + (Z(hr(j) + 0.005),), L(a1, d0_) + (Z(hr(j) + 0.005),),
                     L(a1, d0_ + (0.5 if j < nb - 1 else 1.0) * dH) + (Z(hr(j) + 0.005),),
                     L(a0, d0_ + (0.5 if j < nb - 1 else 1.0) * dH) + (Z(hr(j) + 0.005),)], 'conc_light')
            # (t61) one slim hoop at each row's end on the seat side, its feet on the tread, and the blue plate only on
            # the front two rows (photo 01, zhoop2.png: t60h had a square frame each side and a plate on every row end)
            for t_, s_ in ((a1 + 0.04, 1),):
                hoop(mb, L(t_, d0_ + 0.25), L(t_, d0_ + 0.45), Z(hr(j)), 0.6)
                if j > 1 or j == nb - 1 or (i in F['foot'][0] and any(k == j and t0 < a1 + 0.6 for k, t0, _ in F['foot'][1])):
                    continue  # the top row has no seat there (the landing, below), nor rows the foot opens
                # the plate on the end seat's back top, its aisle end, leaning with the back on its front face (photo
                # 01: from 0.1 to 0.55 m off the rail; at 0.7 m back it stood inside the back, only its top showing)
                q0, q1 = L(t_ + s_ * 0.1, d0_ + 0.49), L(t_ + s_ * 0.55, d0_ + 0.49)
                r0, r1 = L(t_ + s_ * 0.1, d0_ + 0.54), L(t_ + s_ * 0.55, d0_ + 0.54)
                if s_ < 0: q0, q1, r0, r1 = q1, q0, r1, r0
                mb.face([(*q0, Z(hr(j) + 0.74)), (*q1, Z(hr(j) + 0.74)), (*r1, Z(hr(j) + 0.90)), (*r0, Z(hr(j) + 0.90))],
                        'mcc_plate', uv=[(0, 0), (1, 0), (1, 1), (0, 1)])
        MCC_OUT.append((bc - 4.0, bc + 4.0, [L(a0 - 0.25, b0d - 0.2), L(a1 + 0.25, b0d - 0.2), L(a1 + 0.25, b1d + 0.1), L(a0 - 0.25, b1d + 0.1)]))
        xa, ya = L(0.5 * (a0 + a1), 0.5 * (b0d + b1d)); DRUM_AISLES.append(math.degrees(math.atan2(xa, ya)) % 360)
        if i in F['foot'][0]:
            for j, t0, t1 in F['foot'][1]:
                d0_ = b0d + j * dH
                MCC_OUT.append((bc - 4.0, bc + 4.0, [L(t0, d0_ - 0.3), L(t1, d0_ - 0.3), L(t1, d0_ + 0.4), L(t0, d0_ + 0.4)]))
                # its step white, riser and tread (photo 01; the bank's own riser rendered a dark hole there, t32)
                mb.prism([L(t0, d0_), L(t1, d0_), L(t1, d0_ + dH), L(t0, d0_ + dH)], Z(hr(j - 1)), Z(hr(j) + 0.01),
                         'mcc_white', top='conc_light')
                if j < 3:  # the first seat past the gap (seatd.py: 0.26 m on)
                    q0, q1 = L(t1 + 0.05, d0_ + 0.49), L(t1 + 0.5, d0_ + 0.49); r0, r1 = L(t1 + 0.05, d0_ + 0.54), L(t1 + 0.5, d0_ + 0.54)
                    mb.face([(*q0, Z(hr(j) + 0.74)), (*q1, Z(hr(j) + 0.74)), (*r1, Z(hr(j) + 0.90)), (*r0, Z(hr(j) + 0.90))],
                            'mcc_plate', uv=[(0, 0), (1, 0), (1, 1), (0, 1)])
        # the top row's landing right of the aisle, no seats to t le, then a low rail (tr0-tr1, depth dr, top hl) before
        # its first seats with a row plate on it (photo 01 at drums 1 and 2)
        le, tr0, tr1, dr, hl = F['landing']; d4 = b0d + (nb - 1) * dH
        MCC_OUT.append((bc - 4.0, bc + 4.0, [L(a1, d4 - 0.35), L(le, d4 - 0.35), L(le, b1d + 0.1), L(a1, b1d + 0.1)]))
        for tt in (tr0, tr1):
            mb.beam((*L(tt, dr), Z(hr(nb - 2))), (*L(tt, dr), Z(hl)), 0.04, 0.04, 'steel_dark')
        for hh in (hl, hl - 0.3):
            mb.beam((*L(tr0, dr), Z(hh)), (*L(tr1, dr), Z(hh)), 0.04, 0.04, 'steel_dark')
        tm = 0.5 * (tr0 + tr1); q0, q1 = L(tm - 0.22, dr - 0.03), L(tm + 0.22, dr - 0.03)
        mb.face([(*q0, Z(hl + 0.01)), (*q1, Z(hl + 0.01)), (*q1, Z(hl + 0.17)), (*q0, Z(hl + 0.17))], 'mcc_plate',
                uv=[(0, 0), (1, 0), (1, 1), (0, 1)])
        # the flight up the drum's front, rising to the right: a landing under the level rail (tl to tj), then three
        # white steps to the drum's top at the knee (tk) (photo 01: the steps' stepped side white against the dark
        # recess, the aisle ending at the landing's foot behind the top row's seats, step1/inv.py t29)
        nr = 4; tj = tk - (nr - 1) * g; rise = (htop - hL) / nr
        fL = f0 + 0.15  # the landing's front behind the top row's seat backs (0.6 m behind its front, t30 showed it)
        mb.prism([L(tl, fL), L(tj, fL), L(tj, f1), L(tl, f1)], Z(btop - 0.05), Z(hL), 'mcc_white', top='conc_light')
        for k in range(nr - 1):
            s0 = tj + k * g
            mb.prism([L(s0, f0), L(s0 + g, f0), L(s0 + g, f1), L(s0, f1)], Z(btop - 0.05), Z(hL + (k + 1) * rise),
                     'mcc_white', top='conc_light')
        MCC_OUT.append((bc - 4.0, bc + 4.0, [L(tl - 0.1, f0 - 0.15), L(tk, f0 - 0.15), L(tk, f1), L(tl - 0.1, f1)]))
        # the balustrade on the flight's front edge and round the drum's front to the return wall on its right: a dark
        # steel frame (top rail 0.75 m up, bottom rail) with wide see-through panels between posts at its left end, the
        # rake post, the knee and the wall (photo 01: level over the landing, up the steps to the knee, round the drum;
        # the dark inside shows through its panels)
        fe = f0 + 0.05; rh = 0.75; nose = lambda t: hL + (t - tj) * (htop - hL) / (tk - tj)
        path = [(L(tl, fL + 0.05), hL), (L(tj, fL + 0.05), hL), (L(tk, fe), htop)]
        pa = math.atan2(tk, dc - fe); pb = math.acos((dc - F['wall'][1]) / (rad - 0.05))
        for k in range(1, 13):
            p = pa + (pb - pa) * k / 12; path.append((L((rad - 0.05) * math.sin(p), dc - (rad - 0.05) * math.cos(p)), htop))
        for k, ((p, h0), (q, h1)) in enumerate(zip(path, path[1:])):
            mb.beam((*p[:2], Z(h0 + rh)), (*q[:2], Z(h1 + rh)), 0.06, 0.06, 'steel_dark')
            mb.beam((*p[:2], Z(h0 + 0.1)), (*q[:2], Z(h1 + 0.1)), 0.05, 0.05, 'steel_dark')
            mb.face([(*p[:2], Z(h0 + 0.1)), (*q[:2], Z(h1 + 0.1)), (*q[:2], Z(h1 + rh)), (*p[:2], Z(h0 + rh))], 'mcc_mesh')
            # (t63) posts round the drum too, every fourth panel (photo 01: the cage's dark frame at x 978, 1040, 1100, 1190)
            if k < 3 or (k - 3) % 4 == 0: mb.beam((*p[:2], Z(h0)), (*p[:2], Z(h0 + rh)), 0.06, 0.06, 'steel_dark')
        p, h = path[-1]; mb.beam((*p[:2], Z(h)), (*p[:2], Z(h + rh)), 0.06, 0.06, 'steel_dark')
        # two struts from the rake's rails down to round feet on the steps' side, right of the rails' foot (photo 01,
        # step1/inv.py t29: from the top rail at t -0.65 to a foot at -0.08, 23.5 m; the bottom rail's at -0.87 to -0.55,
        # 23.15 m)
        face_d = lambda t: (dc - math.sqrt(rad * rad - t * t) if t > tk else f0) - 0.03
        for ta, ha, tb, hb_ in ((tj + 0.27, rh, tk + 0.15, htop - 0.28), (tj + 0.05, 0.1, tj + 0.37, hL - 0.05)):
            mb.beam((*L(ta, fe), Z(nose(ta) + ha)), (*L(tb, face_d(tb) - 0.01), Z(hb_)), 0.05, 0.05, 'steel_dark')
            mb.face([(*L(tb + 0.08 * math.cos(a), face_d(tb)), Z(hb_ + 0.08 * math.sin(a)))
                     for a in np.linspace(0, 2 * math.pi, 13)[:-1]], 'steel_dark')
        # the white return wall right of the drum: the side of L4's opening, from the recess floor to L4's floor, its
        # face level with the balustrade's end, in L4's shade; a small white sign on drum 1's only, unframed (photo 01:
        # x 1243-1272, none on drums 2 and 3's walls)
        # (t37 had it a full-height block to L4's floor: a tall slab with a slanted left edge where the photo has seats.)
        # The inner flight behind it climbs from the drum's top at its back, up to the right, to the first L4 row
        # standing in the slot: its steps show over the drum's balustrade left of the wall (photo 01 at full size: x
        # 1150-1195, y 465-500, 23.9-24.4 m), and the wall's top follows its rake (photo: 24.58 m at its left edge, x
        # 1195, to 25.1 at its right end, x 1262) with the dark handrail on it
        s = SLOT.get(i)
        if s is None: continue
        tw, dw = F['wall']; tw0 = (rad - 0.05) * math.sin(pb); fd, rd, top = M['L4'][0], s['rd'], s['top']
        tb_ = lambda b: float(np.dot(np.array(at(b, fd)) - c, et))  # a bearing's t in the drum's frame
        # (t63) the flight starts at the slot's left side, in the open (from -0.2 its first steps stood under L4's soffit)
        # (t63e) no clamp at -0.2: it held the flight's foot there after the slot widened (t63d rose 60 px in 76)
        b0, b1 = s['b0'], s['b0'] + (s['b1'] - s['b0']) % 360; ts, te = max(-rad, tb_(b0) + 0.05), tb_(b1) - 0.05
        n_ = max(1, round((top - htop) / 0.17)); go, ri = (te - ts) / n_, (top - htop) / n_
        nz = lambda t: htop + (t - ts) / (te - ts) * (top - htop)  # the flight's nosing line
        # (t63d) the steps' sides grey with a white nosing band on each: the camera is under them and sees only their
        # sides, which all white against the white back wall read as one flat pane through the cage (t63c (186, 193,
        # 203); photo 01 white treads with grey between, x 1157-1187 y 467-493)
        for k in range(n_):
            t0_, t1_, hk = ts + k * go, ts + (k + 1) * go, htop + (k + 1) * ri
            # (w4 f18) each step solid down to the slot's floor: from the drum's top its first steps hung in the air left of
            # the drum, slabs over the dark (director 16 Dec: "surrealist art?"); photo 01 shows the flight's side solid
            mb.prism([L(t0_, fd), L(t1_, fd), L(t1_, rd), L(t0_, rd)], Z(btop - 0.05), Z(hk), 'mcc_wall', top='conc_light')
            mb.face([L(t0_, fd - 0.005) + (Z(hk - 0.07),), L(t1_, fd - 0.005) + (Z(hk - 0.07),), L(t1_, fd - 0.005) + (Z(hk),),
                     L(t0_, fd - 0.005) + (Z(hk),)], 'mcc_white')
        rprism([(*L(tw0, dw), Z(nz(tw0))), (*L(tw, dw), Z(nz(min(tw, te)))), (*L(tw, fd - 0.02), Z(nz(min(tw, te)))),
                (*L(tw0, fd - 0.02), Z(nz(tw0)))], Z(btop - 0.05), 'mcc_wall')
        for k, so, sz in F['sign']:
            if k == i:
                mb.prism([L(tw0 + so, dw - 0.045), L(tw0 + so + 0.48, dw - 0.045), L(tw0 + so + 0.48, dw), L(tw0 + so, dw)],
                         Z(htop + sz), Z(htop + sz + 0.35), 'mcc_sign')
        # the handrail on the steps' front edge, just behind the wall's top; posts on round feet on the treads
        hb = lambda t, h: (*L(t, fd + 0.08), Z(h)); tread = lambda t: htop + min(n_, int((t - ts) / go) + 1) * ri
        mb.beam(hb(ts + 0.3, nz(ts + 0.3) + 0.9), hb(te, nz(te) + 0.9), 0.05, 0.05, 'steel_dark')
        # (t63d) and a wall rail on the flight's back side (photo 01: two rails climb it; t63c had the front one only)
        mb.beam((*L(ts + 0.3, rd - 0.08), Z(nz(ts + 0.3) + 0.9)), (*L(te, rd - 0.08), Z(nz(te) + 0.9)), 0.05, 0.05, 'steel_dark')
        for tt in (ts + 0.3, tw0 - 0.1, 0.5 * (tw0 + te)):
            mb.beam(hb(tt, tread(tt)), hb(tt, nz(tt) + 0.9), 0.04, 0.04, 'steel_dark')
            mb.cyl(L(tt, fd + 0.08), 0.06, Z(tread(tt)), Z(tread(tt) + 0.03), 'steel_dark', n=12)
        # no L4 seat inside the slot's cut rows, nor half over its cheek walls
        pad = math.degrees(0.3 / (fb(bc % 360)[0] + dc))
        MCC_OUT3.append((b0 - 1.0, b1 + 1.0, [at(b0 - pad, s['ra'] - 0.6), at(b1 + pad, s['ra'] - 0.6),
                                              at(b1 + pad, rd - 0.1), at(b0 - pad, rd - 0.1)]))
    (c0, c1, ch), (s1, ns), (w1, wa, wb), (g1, gh), cd_, posts, (rt, rb, rs) = F['core']; rc = M['recess']
    # the landing and its steps: on the bank's back, up to L4's lip, L4's rows behind them (photo 01: seats behind the guard)
    _, l0_, bt_, _ = mcc_v(0.5 * (c0 + s1), 'bank'); ld_ = mcc_v(0.5 * (c0 + s1), 'L4')[0]
    block(c0, c1, l0_, ld_, bt_ - 0.05, ch, 'mcc_white', top='conc_light')  # the landing
    # (t62) no dog-leg steps behind the landing (t60-t61: four white blocks up to L4's foot read as stacked cubes): L4's
    # lowered rows run on behind it to the housing (MCC['left'], 320.45), as photo 01's seats through the cage
    sh_ = lambda k: ch + (wa - ch) * k / (ns + 1)  # the k-th step's top, the wall's foot the (ns + 1)-th
    # (t62d) the bank aisle's step paint and its thin shadow under each nosing (photo 01 at x 330-445, y 550-660: pale
    # treads cut by dark lines going down-left; t62c's white ends, (220, 226, 235), read as stacked cubes)
    for k in range(ns):
        ka, kb = c1 + (s1 - c1) * k / ns, c1 + (s1 - c1) * (k + 1) / ns
        block(ka, kb, l0_, ld_, bt_ - 0.05, sh_(k + 1), 'mcc_step', top='mcc_step')
        block(ka, kb, l0_ - 0.012, l0_ - 0.006, sh_(k + 1) - 0.06, sh_(k + 1) - 0.02, 'mcc_step_r')
    MCC_OUT3.append((c0 - 1.0, s1 + 1.0, [at(c0 - 0.1, l0_ - 0.1), at(s1, l0_ - 0.1), at(s1, ld_ + 0.15), at(c0 - 0.1, ld_ + 0.15)]))
    Q = lambda b, d, h: (*at(b, d), Z(h))
    # the stair housing (photo 01, step1/box_ph.png): a front face from the steps' end to bc, its top level (y 540, x
    # 437-494), and a side face back to dB whose top climbs with the stair inside it (to y 490 at x 556), its foot on
    # the landing (y 612-607); neutral pale concrete (the photo's faces 0.69-0.8 of its white soffit's brightness, no
    # tint: mcc_wall's cool grey read blue-grey, t50); a dark sign plate on the side, and a black handrail level round
    # both faces then down to the landing (step1/fpx.py). Right of it the plain white band
    # over the dark doorway. (t50 had one 0.5 m deep face to g1, x 440-582: 30 px too wide.)
    # (t55: 3.1 m back along the camera's line, step1/ray.py; its back now past L4's front, whose seats it cuts)
    # (t56: its back 29.95 m deep stood 0.35 m inside the recess's back wall, 29.6, which hid its last 15 px; now its
    # back corners slid along the camera's rays to 29.5 m, step1/ray.py, so the same pixels: the side face skews a
    # little to higher bearings going back, unseen from here. Plate and rail slid onto it the same way, slide.py.)
    gd = cd_ + 0.1; bc = 320.73; dB = 29.5; wf, fB = 23.2, 23.42; hf, hB = 24.36, 25.2; bcB, s1B = 320.92, 320.34
    def oface(pts, m, o):  # one face, wound so its normal points along o (the backs read green from below, t49)
        p = np.array(pts, float); n = sum(np.cross(p[i], p[(i + 1) % len(p)]) for i in range(len(p)))
        mb.face(pts if np.dot(n, o) >= 0 else pts[::-1], m)
    rdir = lambda b: np.array([*(np.array(at(b, 1.0)) - np.array(at(b, 0.0))), 0.0])  # out along the radius
    tdir = lambda b: np.array([*(np.array(at(b + 0.01, gd)) - np.array(at(b, gd))), 0.0])  # towards higher bearings
    fr, bk = [(s1, gd, wf), (bc, gd, wf), (bc, gd, hf), (s1, gd, hf)], [(s1B, dB, fB), (bcB, dB, fB), (bcB, dB, hB), (s1B, dB, hB)]
    oface([Q(*p) for p in fr], 'mcc_box', -rdir(bc))
    oface([Q(*p) for p in bk], 'mcc_box', rdir(bc))
    # (t61c) each face its own shade, as the photo's: the side in shade, the top lit (photo 01: front x 455-490 y 540-600
    # (178, 194, 214), side x 495-512 y 555-600 (128, 134, 145), top x 480-525 y 512-525 (215, 219, 224); t61b's three
    # read (161, 178, 169), (160, 174, 167), (181, 194, 194), green and alike)
    for b, b_, o, m in ((bc, bcB, tdir(bc), 'mcc_box_s'), (s1, s1B, -tdir(s1), 'mcc_box')):  # the side face and the left end
        oface([Q(b, gd, wf), Q(b_, dB, fB), Q(b_, dB, hB), Q(b, gd, hf)], m, o)
    oface([Q(s1, gd, hf), Q(bc, gd, hf), Q(bcB, dB, hB), Q(s1B, dB, hB)], 'mcc_box_t', np.array([0, 0, 1.0]))
    # its underside in shadow (the camera is below it: a lit one read as a pale green band, t49)
    oface([Q(s1, gd, wf), Q(bc, gd, wf), Q(bcB, dB, fB), Q(s1B, dB, fB)], 'mcc_dark', np.array([0, 0, -1.0]))
    sn = np.cross(np.subtract(Q(bcB, dB, fB), Q(bc, gd, wf)), [0, 0, 1.0]); sn /= np.linalg.norm(sn)
    if np.dot(sn, tdir(bc)) < 0: sn = -sn  # the side face's outward normal
    S = lambda b, d, h, o: tuple(np.add(Q(b, d, h), o * sn))  # a point o m off the side face
    # the plate where photo 01 has it, x 517-545 y 568-591 (t51's, 0.5 m further back and lower, read as a tilted flag):
    # near-black with a pale frame and lettering (t54's steel_dark read blue)
    pq = [S(320.796, 28.848, 23.696, 0.03), S(320.882, 29.298, 23.653, 0.03), S(320.882, 29.298, 23.892, 0.03),
          S(320.796, 28.848, 23.936, 0.03)]
    uq = [(0, 0), (1, 0), (1, 1), (0, 1)]; pn = np.cross(np.subtract(pq[1], pq[0]), np.subtract(pq[3], pq[0]))
    if np.dot(pn, sn) < 0: pq, uq = pq[::-1], uq[::-1]
    mb.face(pq, 'mcc_hplate', uv=uq)
    rq = lambda b, d, h, o=0.0: (*at(b + o, d), Z(h))
    rail_pts = [rq(s1 + 0.05, gd - 0.09, 24.28), rq(bc, gd - 0.09, 24.28), S(bc, gd, 24.28, 0.09), S(320.882, 29.298, 24.201, 0.09),
                S(320.904, 29.416, 24.039, 0.09), S(320.908, 29.436, 23.45, 0.09)]
    for p, q in zip(rail_pts, rail_pts[1:]):
        mb.beam(p, q, 0.05, 0.05, 'steel_dark')
    # the balustrade: level over the landing, then over the steps to the wall; slim rails, panels between, round feet
    bf = cd_ + 0.05; top_ = lambda b: rt + (rs - rt) * max(0.0, b - c1) / (s1 - c1)
    foot_ = lambda b: ch if b <= c1 + 1e-6 else sh_(min(ns, 1 + int((b - c1) / (s1 - c1) * ns)))
    pts = [(c0, rt, rb), (c1, rt, rb), (s1, rs, rb + wa - ch)]
    for (pa, ta, ba_), (pb, tb, bb_) in zip(pts, pts[1:]):  # (t61) two level rails, the top and one halfway, glass under
        mb.beam(Q(pa, bf, ta), Q(pb, bf, tb), 0.035, 0.035, 'mcc_cage')
        mb.beam(Q(pa, bf, 0.5 * (ta + ba_)), Q(pb, bf, 0.5 * (tb + bb_)), 0.03, 0.03, 'mcc_cage')
        mb.face([Q(pa, bf, ba_), Q(pb, bf, bb_), Q(pb, bf, tb), Q(pa, bf, ta)], 'mcc_mesh')
        # (t62) blended glass never draws in the match view (mb.py), so the jury saw a bare frame: the panes' lit edges
        # (photo 01, x 303-400 y 523-595: a pale line under each rail) carry the glass, the seats show through between
        for ea, eb in ((ta - 0.06, tb - 0.06), (0.5 * (ta + ba_) - 0.05, 0.5 * (tb + bb_) - 0.05)):
            g4 = [Q(pa, bf - 0.01, ea), Q(pb, bf - 0.01, eb), Q(pb, bf - 0.01, eb + 0.04), Q(pa, bf - 0.01, ea + 0.04)]
            mb.face(g4, 'mcc_cagegl'); mb.face(g4[::-1], 'mcc_cagegl')
    for b in posts:
        mb.beam(Q(b, bf, foot_(b)), Q(b, bf, top_(b)), 0.035, 0.035, 'mcc_cage')
        mb.cyl(at(b, bf), 0.07, Z(foot_(b)), Z(foot_(b) + 0.03), 'mcc_cage', n=12)
    # (t61) the landing's cage boxed: its two ends run back 0.6 m beside the dog-leg, a post at each back corner, the same
    # two rails and glass (photo 01 at x 290-400, y 545-610, step1/zdog.png: a box of posts round the stair's head; t60h
    # had its front alone, which read as a flat fence)
    bk_ = bf + 0.6
    for b in (c0, c1):
        mb.beam(Q(b, bk_, ch), Q(b, bk_, rt), 0.035, 0.035, 'mcc_cage')
        mb.cyl(at(b, bk_), 0.07, Z(ch), Z(ch + 0.03), 'mcc_cage', n=12)
        for hh in (rt, 0.5 * (rt + rb)):
            mb.beam(Q(b, bf, hh), Q(b, bk_, hh), 0.03, 0.03, 'mcc_cage')
        q = [Q(b, bf, rb), Q(b, bk_, rb), Q(b, bk_, rt), Q(b, bf, rt)]
        # (t62) the left end's pane reads pale in photo 01 (x 303-320, y 540-590): opaque pale glass there
        gm = 'mcc_cagegl' if b == c0 else 'mcc_mesh'; mb.face(q, gm); mb.face(q[::-1], gm)
    MCC_OUT.append((s1 - 1.0, bc + 1.0, [at(s1, gd - 0.1), at(bc + 0.05, gd - 0.1), at(bcB + 0.05, dB - 0.2), at(s1B, dB - 0.2)],
                    Z(wf)))  # under the housing: only the rows its foot would cut (the row at d 27 runs on under its
    # back in the photo, step1/slit_ph.png; cut, it left a black hole with the row behind on bare stalks, t51)
    # the doorway's left wall behind the housing, in shadow (photo 01: dark from the housing's side at x 555 under the
    # white band; the end of the left zone's lowered L4 in that plane read as a white pier x 555-600, t51), 6 cm off
    # the step's plane so it does not fight the white end wall there. Its top slopes so it reads level with the band's
    # foot (y 540, step1/fpx.py: a level top at 24.5 rose to y 517 at the housing, t52); to the recess wall behind L4's
    # front (stopped at the front, a white seam showed between them at x 640, t52)
    F4, w4, _ = mcc_v(s1 + 0.2, 'L4'); so = math.degrees(0.06 / (fb(s1 % 360)[0] + dB)); dR = F4 + 0.25
    tA, tR = w4 - 0.56, w4 - 0.15 + 0.04 * (dR - F4)
    if F4 > dB:
        oface([Q(s1 + so, dB, fB), Q(s1 + so, dR, fB), Q(s1 + so, dR, tR), Q(s1 + so, dB, tA)], 'mcc_recess', tdir(s1))
    # the lit back wall's blue-grey part, left of the diagonal edge in it (photo 01 from (725, 535) to (665, 600),
    # fpx.py on the wall: 322.74 at 24.3 to 322.09 at 23.39), 3 cm in front of it. (t62) Wall at 31.3: the same pixels at
    # 321.99 at 24.64 to 321.36 at 23.74 (step1/invpx.py)
    r0_ = MCC['rlit'][0]; dg = lambda h: 321.363 + (h - 23.743) / 1.437
    oface([Q(r0_, rc - 0.03, 22.9), Q(dg(22.9), rc - 0.03, 22.9), Q(dg(24.5), rc - 0.03, 24.5), Q(r0_, rc - 0.03, 24.5)],
          'mcc_rback2', -rdir(bc))
    MCC_OUT.append((c0 - 1.0, s1 + 1.0, [at(c0 - 0.1, l0_ - 0.1), at(s1, l0_ - 0.1), at(s1, rc), at(c0 - 0.1, rc)]))  # the landing's
    # L4's front row behind the housing: its back stands on it (29.5 m, past L4's front at 29.4)
    MCC_OUT3.append((s1 - 1.0, bcB + 1.0, [at(s1 - 0.02, ld_ - 0.2), at(bcB + 0.05, ld_ - 0.2), at(bcB + 0.05, dB + 0.1),
                                           at(s1 - 0.02, dB + 0.1)]))
    # the bank's stair up to the landing (photo 01 at x 150-330, y 600-800): an aisle through the bank's rows, two white
    # steps to each row, three more up the back row to the landing, two black rails on its left edge (top and middle)
    ba0, aw = F['bstair']; b0d, b1d, btop_, nb = mcc_v(ba0 + 0.5, 'bank'); p1_ = M['bank_f'][0]
    dH, dV = (b1d - b0d) / nb, (btop_ - p1_) / (nb - 1); hr = lambda j: p1_ + j * dV
    # (t60) No stair under the two black rails: photo 01 (step1/fc_stair.png) has the bank's seats right up to them, the
    # void left of them; they run straight from the bank's front to the walkway's floor at 28.75 m (their top at
    # (330, 615), t59's climbed on to the landing, (320, 565), and forked there)
    r0_, r1_ = (b0d, hr(0)), (28.75, 22.6); br_ = ba0 + math.degrees(0.08 / (fb(ba0 % 360)[0] + b0d))
    # (t61) the two rails 9 px apart over the white wall (photo 01: y 692/699 at x 220, 663/673 at x 260, 633/643 at
    # x 300; fpx.py: 0.45 m is 30 px here). At 0.5 m the lower one ran 30 px down, behind the bank's seats, and the
    # wall showed one rail (t60h)
    for hh in (0.95, 0.81):
        mb.beam(Q(br_, r0_[0], r0_[1] + hh), Q(br_, r1_[0], r1_[1] + hh), 0.03, 0.03, 'steel_dark')
    for k in range(4):
        da, ha = r0_[0] + (r1_[0] - r0_[0]) * k / 3, r0_[1] + (r1_[1] - r0_[1]) * k / 3
        mb.beam(Q(br_, da, ha), Q(br_, da, ha + 0.95), 0.03, 0.03, 'steel_dark')
    # the aisle down the bank from the landing (photo 01 through its steps at (357, 715) and (425, 600), step1/
    # cph_aisle.png; t60's line from (395, 600) put it 25 px left): it does not run along a radius from here, so each
    # row's piece sits at the bearing that puts it on the photo's line (step1/aisle.py: 320.44 at the front row to
    # 319.68 at the back); pale blue-grey steps (the photo's (209, 223, 236) lit, (181, 199, 215) in shade; t60's white
    # read (225, 237, 242)), two to a row and three up the back row to the landing, a dark U grab rail at each row's
    # seat ends on both sides, no seats in it
    ab_ = F['baisle']; hw = 0.4
    ad = lambda b, d: math.degrees(hw / (fb(b % 360)[0] + d))
    for j in range(nb):
        d0_, b_ = b0d + j * dH, ab_[j]; e_ = ad(b_, d0_)
        MCC_OUT.append((b_ - 2.0, b_ + 2.0, [at(b_ - e_ - 0.05, d0_ - 0.05), at(b_ + e_ + 0.05, d0_ - 0.05),
                                             at(b_ + e_ + 0.05, d0_ + dH), at(b_ - e_ - 0.05, d0_ + dH)]))
        if j < nb - 1:
            block(b_ - e_, b_ + e_, d0_ + 0.5 * dH, d0_ + dH, hr(j) - 0.05, hr(j) + 0.5 * dV, 'mcc_step', top='mcc_step')
        for d_, h_ in ((d0_, hr(j)), (d0_ + 0.5 * dH, hr(j) + 0.5 * dV)):  # (t61) a thin shadow under each nosing: photo
            # 01's aisle is pale, riser and tread alike, cut by dark lines 2-3 px thick (step1/colcol.py at x 368-385,
            # y 640-705: (145, 181, 194) in (210, 233, 243)); t60h's even pale read as a ramp, t61's dark risers as a
            # grey slot (147, 162, 177)
            if d_ > d0_ or j:
                block(b_ - e_, b_ + e_, d_ - 0.012, d_ - 0.006, h_ - 0.06, h_ - 0.02, 'mcc_step_r')
        for s in (-1, 1):  # (t61) one slim hoop at each row end, its feet on the tread's front edge, 0.6 m tall (t60h:
            # square frames 0.85 m, their feet 0.2 m back, read as posts standing off the steps, sonnet 2 at x 295-420;
            # photo 01's hoops show 35-40 px over the steps at x 355-425, y 610-672, t61's 0.85 m ones 60-70, zh_p.png)
            bu = b_ + s * (e_ + ad(b_, d0_) * 0.1)
            hoop(mb, at(bu, d0_ + 0.06), at(bu, d0_ + 0.34), Z(hr(j)), 0.6)
    ns_ = 3; go_ = dH / ns_; ri_ = (ch - hr(nb - 1)) / ns_; b_ = ab_[-1]; e_ = ad(b_, b1d)
    for k in range(ns_):
        block(b_ - e_, b_ + e_, b1d - 0.75 * dH + k * 0.25 * dH, b1d + 0.05, hr(nb - 1) - 0.05, hr(nb - 1) + (k + 1) * ri_,
              'mcc_step', top='mcc_step')
    # the far-left bank's end (photo 01 at x 0-180, y 620-830, step1/cheek_ph.png, solved on its plane with onbrg.py):
    # a pale cheek wall, its top straight from 20.65 at the bank's front to 23.26 at 28.8 m, its foot stepped with the
    # bank's underside (risers at 25.69, 26.69, 27.57, 28.33), dark under it, its back end square; the rows that climb
    # over its top end in pale concrete; two black rails 0.36 and 0.6 m over its top on posts
    ea, (_, e1d, etop, en) = M['left'][0][0], M['left'][0][1]['bank']; edH, edV = (e1d - b0d) / en, (etop - p1_) / (en - 1)
    eo = lambda o: ea + math.degrees(o / (fb(ea % 360)[0] + b0d))  # a bearing o m past the end
    ct = lambda d: 20.65 + (d - 24.4) * 0.597; cb = 28.8
    # (t60) the wall is 0.33 m thick: each step's underside, each riser and the front end are a darker shade of it
    # (photo 01 pend, step1/fc_stair.png), and the dark space under the steps starts at the void floor, not below it
    stp = ((b0d, 25.69, 19.80), (25.69, 26.69, 20.46), (26.69, 27.57, 21.06), (27.57, 28.33, 21.58), (28.33, cb, 22.13))
    dn, e_in, e_out = np.array([0.0, 0.0, -1.0]), eo(-0.3), eo(0.03)
    # (w4 f17, ORCH 02:58) one straight sloped cheek with a cap, in the stand's pale concrete (mcc_tread_riser, as the
    # rows' ends right of the doorway): its foot stepped with the bank's underside read from his f17 camera as a jagged
    # pink-white sawtooth against the dark under it (x 1540-1600, y 510-875). Its foot now level at the first step's
    # underside to 25.69 m, then one straight line through the steps' lower corners (19.80 at 25.69 m to 21.58 at 28.33 m,
    # within 1.4 cm of the others), the wall down to it over the steps' notches; the dark under it up to that line
    fk = (stp[3][2] - stp[0][2]) / (stp[3][1] - stp[0][1])
    ft = lambda d: stp[0][2] + max(0.0, d - stp[0][1]) * fk
    fp = (b0d, stp[0][1], cb)
    for d0, d1 in zip(fp[:-1], fp[1:]):
        oface([Q(e_out, d0, ft(d0)), Q(e_out, d1, ft(d1)), Q(e_out, d1, ct(d1)), Q(e_out, d0, ct(d0))], 'mcc_tread_riser', tdir(ea))
        oface([Q(e_in, d0, ft(d0)), Q(e_out, d0, ft(d0)), Q(e_out, d1, ft(d1)), Q(e_in, d1, ft(d1))], 'mcc_cheek_d', dn)
        if max(ft(d0), ft(d1)) > p1_:  # (t57) the photo's dark under it is a cool grey (80,88,101), not mcc_dark's purple
            # (t62) mcc_void: mcc_rback2's red lift read maroon here in the sun (sonnet 2's item 20)
            # (t62d) its own lift: facing the sky it read navy (38, 56, 72) at x 100-126 y 782-832, photo (79, 87, 101)
            a0 = d0 if ft(d0) >= p1_ else d0 + (p1_ - ft(d0)) / fk
            oface([Q(eo(0.02), a0, p1_), Q(eo(0.02), d1, p1_), Q(eo(0.02), d1, ft(d1)), Q(eo(0.02), a0, ft(a0))], 'mcc_void_e', tdir(ea))
    oface([Q(e_in, b0d, stp[0][2]), Q(e_out, b0d, stp[0][2]), Q(e_out, b0d, ct(b0d)), Q(e_in, b0d, ct(b0d))], 'mcc_cheek_d', -rdir(ea))
    # its cap: a pale coping (conc_light, the stands' own) 10 cm deep along its top, 3 cm proud each side
    cw0, cw1 = eo(-0.33), eo(0.06); cz = lambda d, o: ct(d) + o
    oface([Q(cw0, b0d, cz(b0d, 0.07)), Q(cw1, b0d, cz(b0d, 0.07)), Q(cw1, cb, cz(cb, 0.07)), Q(cw0, cb, cz(cb, 0.07))], 'conc_light',
          np.array([0.0, 0.0, 1.0]))
    for w_, o_ in ((cw1, tdir(ea)), (cw0, -tdir(ea))):
        oface([Q(w_, b0d, cz(b0d, -0.03)), Q(w_, cb, cz(cb, -0.03)), Q(w_, cb, cz(cb, 0.07)), Q(w_, b0d, cz(b0d, 0.07))], 'conc_light', o_)
    for a_, b_ in ((e_out, cw1), (cw0, e_in)):
        oface([Q(a_, b0d, cz(b0d, -0.03)), Q(b_, b0d, cz(b0d, -0.03)), Q(b_, cb, cz(cb, -0.03)), Q(a_, cb, cz(cb, -0.03))], 'conc_light', dn)
    for d_, o_ in ((b0d, -rdir(ea)), (cb, rdir(ea))):
        oface([Q(cw0, d_, cz(d_, -0.03)), Q(cw1, d_, cz(d_, -0.03)), Q(cw1, d_, cz(d_, 0.07)), Q(cw0, d_, cz(d_, 0.07))], 'conc_light', o_)
    for j in range(en):
        d0, d1, tr = b0d + j * edH, b0d + (j + 1) * edH, p1_ + j * edV
        if d0 < cb and tr > min(ct(d0), ct(min(d1, cb))):
            e1 = min(d1, cb)
            oface([Q(eo(0.01), d0, min(ct(d0), tr)), Q(eo(0.01), e1, min(ct(e1), tr)), Q(eo(0.01), e1, tr), Q(eo(0.01), d0, tr)],
                  'mcc_tread_riser', tdir(ea))  # (w4 f17) the cheek's own pale
        if d1 > cb:
            e0 = max(d0, cb)
            oface([Q(eo(0.01), e0, 22.13), Q(eo(0.01), d1, 22.13), Q(eo(0.01), d1, tr), Q(eo(0.01), e0, tr)], 'mcc_tread_riser', tdir(ea))
    for hh in (0.36, 0.6):
        mb.beam(Q(eo(0.03), b0d, ct(b0d) + hh), Q(eo(0.03), cb, ct(cb) + hh), 0.04, 0.04, 'steel_dark')
    for k in range(4):
        d = b0d + 0.1 + k * (cb - 0.2 - b0d) / 3
        mb.beam(Q(eo(0.03), d, ct(d)), Q(eo(0.03), d, ct(d) + 0.6), 0.04, 0.04, 'steel_dark')
    # (t62e) L3's left end (photo 01 at x 150-620, y 800-1040, step1/l3end_ph.png; Sonnet's #5: t61-t62d's one pale wall
    # at 318.78 read as a slab): the glazed box's end (its slab, glass and bulkhead; mcc_span builds the box), a stair up
    # the rows' end with three black rails on its left, a grey wall beside it over a dark foot, a corridor at the stair's
    # head with its back wall, and the lounge's front from there: a white pier, a dark door, a brown wall
    x0, xt, x1, x2 = F['l3end']; hb, hf, hg, hc, bw = F['l3box']; (rl0, rlk), (se0, sek), hco, dco = F['l3stair']
    (ld4, lh4), pd4, p04 = M['lounge'], M['plate_d'], M['plate_h'][0]
    sf = lambda d: p04 + (d - pd4 - 0.05) * (lh4 - p04) / (ld4 - pd4 - 0.05)  # the lounge soffit's underside
    d3_, h3_ = M['L3'][0], M['L3'][2] - L3WELL; l3d_ = M['L3back'][0]; n3 = 6; dH3 = (l3d_ - d3_ - 0.1) / n3
    dV3 = (17.9 - h3_) / (n3 - 1); tr = lambda j: h3_ + j * dV3  # row j's tread (L3's back row 17.9 here)
    R = lambda d: rl0 + (d - d3_) * rlk; Es = lambda d: se0 + (d - d3_) * sek
    W = lambda d: R(d) - 0.06  # the wall and the corridor's edge just left of the rails (seen past them, not over them)
    # the box's end (t62k): its slab's lit end, a frosted pane, clear glass up to the soffit, out to 27.1 m. Photo 01 on the
    # end's plane (step1/invd.py 318.15, pbox_62j.png): the slab's end y 1017-967 at x 90 to 1027-947 at x 193, the frosted
    # pane's top y 918 at x 87 to 890 at x 180, the end's back edge from x 193 y 947 up to x 172 y 823 (it leans); t62j's
    # stopped at 26.6 with the slab's flat top and read as a short block, its brown back wall where the pane is teal-grey
    # (w4 f17, ORCH 02:22) the end one solid white wall, both sides, from the slab's foot to the soffit and back to the
    # box's back wall: from his f17 camera in front of the box its frosted pane and clear glass let the slot show through
    # the box as loose pieces (photo 01 x 340-560 at full size: a plain white wall beside the box's glass)
    ew = [Q(x1, d, h) for d, h in ((d3_, hb), (bw, 17.05), (bw, sf(bw)), (d3_, sf(d3_)))]
    oface(ew, 'mcc_bx_w', tdir(x1)); oface(ew, 'mcc_bx_w', -tdir(x1))
    # (t62l) the glass's frame: a corner post at its end (photo 01 x 95-105, y 860 down to the slab) and a mullion every
    # 0.44 deg (photo 01 x 0-100), a white rail inside at 18.5 m (y 910, invpx.py at 24.5: 317.11-318.13); over the box
    # a white column (photo 01 (169, 178, 188) at x 15-45, y 795-830: invpx.py 317.07-317.49 at 24.8 m, 19.8-20.3 m)
    # (t62m) the corner post alone, 6 cm: t62l's mullions read as a house window (Baggins: near frameless, one thin post
    # at the corner, pbox photo x 230-250)
    mb.beam(Q(x1, d3_ - 0.04, hf), Q(x1, d3_ - 0.14, hg), 0.06, 0.06, 'mcc_bx_e')
    # (t62m) the lounge floor's end over the box, a dark band 0.6 m deep on the soffit's slope (photo 01, step1/ptop_62l.png:
    # from the plank's end (72, 842) up to L4's deck (170, 820), about 40 px deep); open, t62l showed the cheek's lilac
    # planes past it (rayhit.py at x 90 y 805: mcc_cheek at 317.12)
    # (w4 f17, ORCH 02:22) neither the band nor the rail inside the glass: from his f17 camera the band stood edge-on in
    # the doorway as a thin post (x 1885-1915) and the rail hung loose behind the glass (y 1125)
    # (w4 f17) no column over the box: photo 01's pale patch there (x 15-45, y 795-830) is the slab's end over the box,
    # 70 px; built as a 1.5 m block it stood on the box's roof into the void like a chimney (director 16 Dec: "what is this?")
    # the steps: in each row a half step at its middle, the top row's up to the corridor's floor; the bank aisle's paint
    # and its thin shadow under each nosing (photo 01 at x 210-400, y 880-1010: pale treads cut by dark lines)
    # (t62f) the treads run on left under the rails and the hanging wall to the box's end (to the corridor past the box):
    # photo 01 at x 160-280, y 965-1020 shows them pale between the rails' foot and the wall's flat foot, t62f navy
    def sslab(d0, d1, h0, h1, m):
        lb = x1 if d0 < bw else x1 - 0.3
        mb.prism([at(lb, d0), at(Es(d0), d0), at(Es(d1), d1), at(lb, d1)], Z(h0), Z(h1), m, top=m)
    hp = None
    for j in range(n3):
        r0 = d3_ + 0.1 + j * dH3; rm = r0 + 0.5 * dH3; ht = tr(j) + (0.5 * dV3 if j < n3 - 1 else 0.5 * (hco - tr(j)))
        sslab(rm, r0 + dH3, tr(j) - 0.05, ht, 'mcc_step')
        sslab(rm - 0.012, rm - 0.006, ht - 0.06, ht - 0.02, 'mcc_step_r')
        # (w4 f17, ORCH 02:58) each row's own step pale too, riser and tread, 1 cm proud of the row's: its riser was the
        # row's dark mcc_riser_d (and over the slot, where no row is built, the bowl's maroon recess showed through), dark
        # bands between the pale steps from his f17 camera (x 2015-2315, y 1175-1400); its nosing the same thin shadow.
        # 5 cm proud: the step runs straight across the rows' kink at the slot's edge (318.87), where 1 cm let the row's
        # dark riser through as a tick
        sslab(r0 - 0.05, rm, (hp if hp is not None else tr(j)) - 0.05, tr(j) + 0.01, 'mcc_step')
        if hp is not None: sslab(r0 - 0.062, r0 - 0.056, tr(j) - 0.05, tr(j) - 0.01, 'mcc_step_r')
        hp = ht
    # the stair's head, level with the corridor, in the soffit's shade (t62h: photo 01 (83, 92, 95) at x 330-380 y 930-960,
    # mcc_step read (146, 161, 158))
    sslab(l3d_, dco, tr(n3 - 1) - 0.05, hco, 'mcc_hstep')
    # three black rails up its left side on four posts (photo 01: x 155-400, the top one y 1000 to 880)
    # (t62i) black and 5 cm: steel_dark's 3.5 cm read thin and blue-grey
    rt = lambda d: 17.17 + (d - d3_) * (19.31 - 17.17) / (l3d_ - d3_)
    for dh in (0.0, -0.25, -0.5):
        mb.beam(Q(R(d3_), d3_, rt(d3_) + dh), Q(R(l3d_), l3d_, rt(l3d_) + dh), 0.05, 0.05, 'mcc_rail_k')
    for k in range(4):
        d = d3_ + 0.15 + k * (l3d_ - d3_ - 0.3) / 3
        mb.beam(Q(R(d), d, rt(d) - 1.0), Q(R(d), d, rt(d)), 0.05, 0.05, 'mcc_rail_k')
    # the angled wall left of the stair (photo 01 at x 170-275, y 810-960: grey, in shade), its foot dark down to the
    # steps; behind it the corridor floor's dark edge along the rails to the stair's head
    # (t62f) it hangs over the treads, nothing under its foot (t62f's dark face from the steps up to it read as a navy
    # block where photo 01 has the treads); its foot 0.15 m over t62e's: t62e's sat 27 px under the photo's at x 180-275,
    # 0.4 m put it 43 px over
    # (t62k) its front a white blade that leans (photo 01: x 193 at y 960, x 172 at y 830, invd.py 318.94: 25.05 and 24.65
    # m back), the grey from 0.3 m behind it; t62j's front at the rows' front (24.5) sat 30 px left of the photo's (x 162)
    fw = lambda d: 17.22 + (d - d3_) * (17.60 - 17.22) / (bw - d3_)
    # (t62m) the blade 0.1 m: t62l's 0.3 m read about 90 px wide at its foot, photo 01's edge about 25 (sonnet 2)
    for (fa, fb_), m in (((25.05, 24.65), 'mcc_bx_w'), ((25.15, 24.75), 'mcc_swall')):
        ea, eb = (25.15, 24.75) if m == 'mcc_bx_w' else (bw, bw)
        wp = [Q(W(fa), fa, fw(fa)), Q(W(ea), ea, fw(ea)), Q(W(eb), eb, sf(eb)), Q(W(fb_), fb_, sf(fb_))]
        # (w4 f17) both sides: seen from the box's side (his f17) the wall was gone and its edge column stood loose
        oface(wp, m, tdir(x2)); oface(wp, m, -tdir(x2))
    oface([Q(W(25.05), 25.05, fw(25.05) - 0.06), Q(W(bw), bw, fw(bw) - 0.06), Q(W(bw), bw, fw(bw)), Q(W(25.05), 25.05, fw(25.05))],
          'mcc_void', tdir(x2))  # a thin shadow line at its foot (photo 01: a dark edge y 965-970)
    # (t62l) a pale column at its back edge, full height (photo 01 x 267-280: swallx.py puts it at 26.5-26.75 m)
    # (t62m) 10 cm and its own grey: t62l's white 16 cm read (187, 199, 209) at x 272-280 y 850-950, photo (128, 141, 158)
    cw = lambda d: math.degrees(0.025 / (fb(x2 % 360)[0] + d))  # 5 cm (Baggins: a thin grey edge line, not a column)
    mb.prism([at(W(26.5) - cw(26.5), 26.5), at(W(26.5) + cw(26.5), 26.5), at(W(26.75) + cw(26.75), 26.75),
              at(W(26.75) - cw(26.75), 26.75)], Z(fw(26.5)), Z(min(sf(26.5), sf(26.75))), 'mcc_swedge', top='mcc_swedge')
    mb.prism([at(x1 - 0.3, bw), at(W(bw), bw), at(W(dco), dco), at(x1 - 0.3, dco)], Z(hco - 0.3), Z(hco), 'mcc_hstep',
             top='mcc_hstep')
    # the corridor's back wall (photo 01 at x 275-395, y 805-990: pale grey, a tan stripe at y 850-858, dark over y 836)
    # and the lounge's front from the stair's head: a white pier, a dark door, a brown wall, then its glass
    # (t62f) the wall grey up to the soffit: t62e's dark band over 20.3 m read navy where photo 01 has pale grey to y 808
    pf, df, wf_, gf = F['l3front']; dl = ld4 - 0.03; ndir = -rdir(pf)
    # (t62g) its foot dark to 19.1 m: photo 01 (63, 67, 73) at x 330-380 y 905-925, t62g's grey (122, 133, 139)
    for b0, b1, h0, h1, m in ((x1 - 0.3, pf, hco, 19.1, 'mcc_cwall_d'), (x1 - 0.3, pf, 19.1, 19.86, 'mcc_cwall'),
                              (x1 - 0.3, pf, 19.86, 19.95, 'mcc_bx_tan'),
                              (x1 - 0.3, pf, 19.95, None, 'mcc_cwall'),
                              (pf, df, 17.9, None, 'mcc_lpier'), (df, wf_, 17.9, None, 'mcc_door'), (wf_, gf, 17.9, None, 'mcc_lwall')):
        oface([Q(b0, dl, h0), Q(b1, dl, h0), Q(b1, dl, h1 or sf(dl)), Q(b0, dl, h1 or sf(dl))], m, ndir)
    # no seats on the stair or in the box (the rows' seats start at its right edge, photo 01 x 250-420)
    pad = lambda d: math.degrees(0.1 / (fb(se0 % 360)[0] + d))
    MCC_OUTL3.append((x0 - 1.0, Es(29.3) + 1.0, [at(x0, 24.4), at(Es(24.4) + pad(24.4), 24.4), at(Es(29.3) + pad(29.3), 29.3),
                                                at(x0, 29.3)]))


def in_poly(p, poly):
    c = False; j = len(poly) - 1
    for i in range(len(poly)):
        (xi, yi), (xj, yj) = poly[i], poly[j]
        if (yi > p[1]) != (yj > p[1]) and p[0] < (xj - xi) * (p[1] - yi) / (yj - yi) + xi: c = not c
        j = i
    return c


def rows_of(ra, za, rb, zb):
    n = max(1, int(round((rb - ra) / ROW))); return n, (rb - ra) / n, (zb - za) / n


L4_DROP, L4_SET = 0.3, 0.1  # the MCC's L4 front row: 0.3 m under the slab edge, 0.1 m back from it
# (t65c) L1's cross walkway (photo 01, step1/onplane.py and invpx.py): the front block rises to 4.0 m at 15 m back, a
# walkway floor 15-16.4 m (people stand on it, x 300-2400 y 1790-1815), a pale wall up to 5.3 m (its top y 1782 at
# x 300), then about 7 rows to L1's back. From the MCC's left end it runs past the frame's left edge; at the right it
# ramps up and ends between 350.6 deg (x 2465) and 354.2 (x 2820), seats unbroken beyond
# (t66b) not lower: a floor at 3.5 m showed its top as a pale band twice the photo's wall (y 1780-1845 against
# 1759-1792); at 4.0 the front block's back hides it, as in the photo
MCC_WALK = (15.0, 16.4, 4.0, 5.3, (306.0, 308.0), (350.6, 354.2))
# its stairs up to the rear rows (photo 01 at y 1700-1830, step1/ph_sh1.png, ph_sh2.png; invpx.py at 16.5 m): each a
# flight along the wall, behind its line, rising with the bearing from the walkway to the first rear row, then a
# landing: (foot, landing, end) bearings, from frame x (0, 120, 240), (440, 600, 760), (1000, 1070, 1130),
# (1185, 1360, 1440), (1640, 1834, 1984). Grey treads between pale walls under a black rail (Baggins, both Sonnets, t66)
MCC_FLIGHTS = ((321.6, 323.06, 324.52), (326.9, 328.82, 330.75), (333.6, 334.43, 335.14), (335.79, 337.86, 338.8),
               (341.11, 343.34, 345.06))
# the front block's aisles meet the flights' feet (Baggins, t66: aisles lined up with the stair heads)
D['aisles']['t1'] = [{326.0: 326.9, 333.1: 333.6, 339.3: 341.11}.get(a, a) for a in D['aisles']['t1']]
# (C, 43fdc94f 19:07) the LEAN. R2's aisles run 6-13 deg off radial, the same sign on the Warne's L3 and the Ponsford's L2;
# ours ran radial, so every stair and seat column leaned in R2 (slope -0.13..-0.39 v R2's -0.22..+0.08). The rule asked
# for first, "square to the stand front", fails: the front's own normal is 0.5-1.6 deg off radial on the Warne (R2 8.4-12.8)
# and 3.0-9.2 on the Ponsford L2 (R2 6.4-11.4, every one 2.2-3.4 short); the fence's normal 3.4-9.0 (short by 0.6-4.3).
# So each measured aisle is R2's own line, a FIT: the photo's stair centre on 24-29 rows traced onto our surfaces (rays),
# b(r) = b0 + k (r - rm), residuals sd 0.035-0.064 deg (b3/lean_fit.py). The aisle is listed at b0 (its bearing at rm)
# and leans through aisle_at (AISLE_SQ, T = -k rm in radians). The Ponsford L2's 252.7 and 256.4 move to R2's (251.65 and
# 258.0 at r ~107; R2 has no stair at 256.4): they meet the L3 aisles' lines (251.04 / 257.45 at T 0.125 cross r 107 at
# 251.71 / 258.12)
AISLE_FIT = {('t3', 227.77): (227.227, -0.0803, 116.27), ('t3', 233.77): (233.131, -0.0797, 116.27),
             ('t2', 245.3): (244.755, -0.1050, 105.55), ('t2', 252.7): (251.649, -0.0670, 107.21),
             ('t2', 256.4): (258.005, -0.0447, 107.64)}
# (i13, 43fdc94f 22:07 #1) the Ponsford's L1 stairs, by the same fit (b3/l1_lean3.py): R2's stair = the darkest 41-px band
# between the white seats, rows y 2096-2212 (S2 to 2148: a man's head over its foot), 14-30 points, sd 0.028-0.042 deg.
# Ours ran radial (as main's): at R2 their tops sat 64-82 px right, the 257.6's foot 127 px left; on the fit every top and
# foot projects within 1-4 px. 246.8 / 253.2 / 257.6 move to R2's 246.04 / 252.71 / 258.84 (at r ~95); R2's stair at
# 239.84 (display x ~950-1000, pink seats left of it, white right) had none in the game: added, its seats removed
# (i13 gate) re-read by eye on R2 at 6x (b3/ruler.py, seat end to seat end, render i13r2np): S1 +3.5/+9, S2 +6/+6.5,
# S3 +2/-11 px off the photo at top/foot; corrected at 83-84 px/deg (S4 within 1 px, kept); S3's top then read -4.6 (i13r2c), +0.048 deg there
# (j15, 43fdc94f 15 Dec 05:06 ruling 1) REPLACED by a plan measure from straight above: R2's camera is not pinned (a
# sideways step that moves the L2 aisles ~1 m left the L1 lean unexplained), so the L1 stairs come from Google Earth's
# nadir view earth_13 (look and measure only, never shipped; 13.1 px/m). The stair = the smooth pale band between the
# textured seats, 20-23 points a stair, each cast to plan at its tread's height (the lean of a raised point out from the
# view's centre removed), Theil-Sen b(r), sd 0.018-0.037 deg (j15/camd/l1_over.py). Tie: the model's own fence on the
# view's field edge (residual 0.08 m). The Helper's v5 ground centre instead reads 0.19-0.29 deg lower at rm (0.3-0.5 m),
# leans 0.3 deg less. Against the R2 fit: 0.25-0.68 deg lower at the front row (0.4-1.0 m), leans 10.3 / 8.8 / 7.2 / 6.1
# deg off radial v 16.1 / 12.9 / 9.2 / 5.8
# (j15, 43fdc94f 15 Dec 06:11) RE-RUN through earth_13's corrected camera (the Helper: 13.72 px/m at the turf, not 13.14;
# camera 162 m over the turf; straight-down point (1000, 700)); same points, same tie (the model's fence on the field edge,
# residual 0.08 m), the view held north up as before (the scale-free fit's 0.09 deg). Moves v the 05:06 fit, at the fence /
# the L1 top row: S1 +0.43 / +0.44 m, S2 +0.01 / -0.01, S3 -0.39 / -0.43, S4 -0.77 / -0.82; lean +0.28 / +0.07 / -0.13 /
# -0.30 deg (j15/camd2/rerun13.py). Was (239.454, -0.1122, 92.45) (246.191, -0.0946, 93.80) (252.557, -0.0763, 95.10)
# (258.583, -0.0643, 94.91).
AISLE_FIT.update({('t1', 239.839): (239.756, -0.1153, 92.21), ('t1', 246.8): (246.220, -0.0954, 93.53),
                  ('t1', 253.2): (252.333, -0.0750, 94.76), ('t1', 257.6): (258.124, -0.0611, 94.52)})
# (j15, 43fdc94f 15 Dec 02:23, job 1) the Ponsford L2's slot-end stair: mcg.json's 238.2 had no photo (a CARRIED lean),
# and R2 has it 0.69 deg (~59 px) left, so 51 seats (b 236.8-237.9) stood where R2 shows the stair and the end block
# held 4-5 columns where R2 has 2. R2's two edges on every 4th row (the dark seat-side lines, y 1696-1828, two lines fitted
# to them at sd 3.5 / 0.8 px), their middle cast onto the treads (j15/fitline238.py): 22 points, sd 0.013 deg, the gap
# between the seats 1.05 m. Its own line, not lean_fit's brightest band (on the 244.8 stair that reads ~8 px right of
# its two edges' middle). That cast put it at 237.639: the middle of the gap is seen at the seats' height and its ray
# lands on the treads past them, so with the seats in, the game's gap (seat edge to seat edge, rays j15/overlay15.py)
# read +9 to +12 px right of R2's on every row, flush rows, median +10.7 at 85.4 px/deg: moved 0.125 deg left
AISLE_FIT.update({('t2', 238.2): (237.514, -0.1324, 105.17)})
# (j15, 43fdc94f 15 Dec 05:21 + 05:41 ruling 2) the L2 / L3 fits through R2's accepted camera r2gc2 (f 5700, principal
# point free; the old camera has no standing): the same photo pixels traced onto the same surfaces, only the rays change
# (j15/gc2/refit2.py), each line moved by fit(r2gc2) - fit(old) (238.2 keeps job 1's 0.125 deg, CARRIED: measured through
# the old camera). Every lean falls 2.3-3.3 deg; at the tier front L2 -0.07..+0.31 m, L3 -0.60 / -0.28 m; f 5555-5850
# moves them 0.07 m at most (the principal point's spread is not in that). Earth_13 does not see L2 at 252-259 (the
# roof's image covers its front rows), so these are not judged from above. FENCE_C re-means on them (-2.77 deg)
# (j15, 43fdc94f 15 Dec 06:58 ruling (a)) r2gc2 was solved on the overhead L1 points through earth_13's old camera; the
# roof builder re-solved R2's camera on the corrected points (r2gc3, j15/camd2/overhead_l1_points_cam2.json: eye 4.75 m
# forward, aisles 7.31 px rms). Same rule as r2gc2: each line = job's line + fit(r2gc3, f 5700) - fit(old camera), same
# photo pixels and surfaces (j15/gc3/refit3.py, table3.py). At the tier front v the line before: L2 238.2 +0.37 m,
# 245.3 +0.27, 252.7 -0.11, 256.4 -0.56; L3 227.77 +0.54, 233.77 +0.56; f 5555-5850 within 0.08 m. 238.2 takes the rule
# on job 1's line. FENCE_C re-means on them
R2GC3_L2L3 = True
if R2GC3_L2L3:
    AISLE_FIT.update({('t2', 238.2): (237.842, -0.1059, 105.17), ('t2', 245.3): (244.975, -0.0834, 105.55),
                      ('t2', 252.7): (251.684, -0.0390, 107.21), ('t2', 256.4): (257.771, -0.0217, 107.64),
                      ('t3', 227.77): (227.764, -0.0629, 116.27), ('t3', 233.77): (233.706, -0.0596, 116.27)})
PON_L2_END = round(AISLE_FIT[('t2', 238.2)][0], 3)
# (j15) R2 at that stair's head: the two columns left of it and the stair stop two rows under the right block's top
# (y 1688 v 1665, ~11 px a row), a landing at the foot of the back wall's doorway (x 855-922, y 1612-1690). No seats on
# the stand's top two rows from the slot to that stair; the steps stay (from R2's camera they hide behind the seat backs
# of the row in front, as R2's)
PON_L2_LAND_ROWS = 2
D['aisles']['t1'] = sorted(set(D['aisles']['t1']) | {239.839})
# (j15 bank, ORCH 09:30 ruling 1) Punt Road's bank, in no photo: the city end's two stairs (236.63 by its tall tower, 244.3
# by its short one, each with its white box) mirrored about the housing's centre line (233.75-249.75 onto 54.25-70.25,
# b' = 304.0 - b): 67.37 by the tall tower, 59.70 by the short one. c1's 61.3 goes; 54.7 (under the short tower) and 68.5
# (in the tall one), outside the bank, stay
NE_BANK_AISLES = []
if BANK_ON and BANK['NE'].get('on', True):
    _ne = BANK['NE']['hb']; NE_BANK_AISLES = [round(BANK['NE']['hb'][0] + BANK['SW']['hb'][1] - a, 2) for a in (236.63, 244.3)]
    D['aisles']['t3'] = sorted([a for a in D['aisles']['t3'] if not _ne[0] <= a < _ne[1]] + NE_BANK_AISLES)
# (D, ORCH 15 Dec 20:48) photo 03 (2017): the bank's rows run on under the Warne-side glazed column to the Warne L3's
# raked end (orig x 383-413, y 260-330), no notch (NE_NOTCH): the bank to the Warne's end, 70.25 (its walk's back, r 125.07
# there, 0.77 m inside the column's front). Set after the aisles, so 68.5's stair (photo 03's, by the raked end) stays
BANK['NE']['hb'] = (54.25, WARNE_BOWL[0]) if not NE_NOTCH else BANK['NE']['hb']  # (j16 f08/f09) from the tower's edge
for (_tn, _ab), (_b0, _k, _rm) in AISLE_FIT.items():
    D['aisles'][_tn] = [round(_b0, 3) if abs(_a - _ab) < 0.01 else _a for _a in D['aisles'][_tn]]
WARNE_END_AISLE = round(AISLE_FIT[('t3', 233.77)][0], 3)  # (i11 F) the Warne L3's right stair: its end bay three columns
WARNE_NORAIL = {round(v[0], 2) for (t_, _), v in AISLE_FIT.items() if t_ == 't3'}  # (i11 F) R2: no centre rail on either
# (i11 F) and narrower: the bright stair band at display y 980/1020/1060/1100, R2 v the game (1.2 m), right 34/34/33/36 v
# 45/44/44/47 px, left 38/37/38/35 v 45/45/45/47: 0.79 of ours = 0.95 m. Its 0.25 m left the end bay right of the right
# stair room for two seats on the rows above the landing, where R2 has three. The Ponsford's L2 stairs measure as ours
# (R2 x 1510/2110/2670: 33-44 v 35-48 px); the Warne's other stairs are in no R2 frame (not measured)
WARNE_L3_AW = 0.95


# the camera canopy in front of L1 (photo 01 at x 1295-2830 y 1925-1970, step1/ph_can_a.png, ph_can_b.png): a thin
# white-framed glass roof seen nearly edge on, on black posts, a camera hung under it. Its ends read square in the
# photo, so it is shallow; invpx.py at d -0.3: (bearing, top, underside) at its ends over the fence's top (the
# model's z -4.2; the posts down past the field at -5.3), its posts' bearings, the camera's
# (t66b rendered it 11 px low: up 0.08 m) Its glass rises 0.15 m to the back, left open between a white mullion each
# degree and a back rail: the seats show through it in the photo (t66c's solid top read as a white slab)
MCC_CANOPY = dict(d=(-0.3, 1.2), rise=0.15, ends=((355.86, 2.84, 2.63), (379.06, 2.61, 2.50)),
                  posts=(359.34, 361.17, 367.29, 372.67, 374.36), cam=373.57)


# (f35, 16 Dec: the director's fly-around "dont tell me this is meant to be the interchange bench", 43fdc94f 01:10 "the
# real interchange shelter (posts, roof, seat row), copied from a photo of the MCG benches; replace the empty mullion
# frame") the interchange bench in front of the MCC, on the ground's side of the fence. The roof as photo 01 (2025, the
# 6016 px original's x 2600-5600, y 3850-4000): glass in white frames, a white mullion each degree, black posts at its
# front, a camera hung under it, its ends' heights MCC_CANOPY's. What is under it as Commons "Carlton interchange bench"
# (MCG, 2011, StAnselm, CC BY-SA 3.0; D:/Temp/claude/mcg_refs_bench/27): two rows of dark seats facing the ground, the
# back row on a step, the fence its back wall with glass over it to the roof, the ends solid white to about 1.2 m. Its
# depth (2.5 m: the two rows and a walk in front) read off 27's seated players. Photo 26 (2018, CC BY-SA 4.0): the
# bench's people sit in front of the fence's boards. The bare frame it replaces hung over the front rows (d -0.3..1.2).
# Heights over the turf (model z -4.1).
MCC_BENCH = dict(front=-2.6, back=-0.1, turf=-4.1, step=(-1.1, 0.35), end_solid=1.2, glass_from=0.95,
                 rows=((-1.75, -1.3, 0.0, 0.45), (-0.95, -0.5, 0.35, 0.8)), seat_back=0.45)


def mcc_canopy(mb, fb):
    C, B = MCC_CANOPY, MCC_BENCH; (b0, t0, u0), (b1, t1, u1) = C['ends']; rs = C['rise']
    at = lambda b, d: pol(b % 360, fb(b % 360)[0] + d)
    zt = lambda b: float(np.interp(b, (b0, b1), (t0, t1))) - 4.2; zu = lambda b: float(np.interp(b, (b0, b1), (u0, u1))) - 4.2
    P = lambda b, d, z: (*at(b, d), z)
    out = lambda b: np.array([math.sin(math.radians(b)), math.cos(math.radians(b)), 0.0])
    up = np.array([0.0, 0.0, 1.0])

    def qf(ps, n, m):  # a quad facing n
        ps = [np.array(q, float) for q in ps]
        mb.face([tuple(q) for q in (ps if np.cross(ps[1] - ps[0], ps[2] - ps[1]) @ n > 0 else ps[::-1])], m)
    f, k, g = B['front'], B['back'], B['turf']; (s0, sh), hb = B['step'], B['seat_back']
    bs = np.linspace(b0, b1, int(b1 - b0) + 2)
    for a, b in zip(bs, bs[1:]):
        fld = -out((a + b) / 2)  # toward the ground
        qf([P(a, f, zt(a) - 0.03), P(b, f, zt(b) - 0.03), P(b, k, zt(b) + rs - 0.03), P(a, k, zt(a) + rs - 0.03)], up, 'mcc_bx_gl')
        mb.beam(P(a, f, (zt(a) + zu(a)) / 2), P(b, f, (zt(b) + zu(b)) / 2), 0.08, zt(a) - zu(a), 'mcc_white')
        mb.beam(P(a, k, zt(a) + rs - 0.06), P(b, k, zt(b) + rs - 0.06), 0.12, 0.12, 'mcc_white')
        qf([P(a, f, g + 0.03), P(b, f, g + 0.03), P(b, k, g + 0.03), P(a, k, g + 0.03)], up, 'conc_grey')
        qf([P(a, s0, g + sh), P(b, s0, g + sh), P(b, k, g + sh), P(a, k, g + sh)], up, 'conc_grey')
        qf([P(a, s0, g), P(b, s0, g), P(b, s0, g + sh), P(a, s0, g + sh)], fld, 'conc_grey')
        for d0, d1, z0, zs in B['rows']:
            # 27: pale seats (white backs) against a pale back wall, a dark sponsor band along its top under the glass;
            # all-black seats and the fence's dark face read as one black hole under the roof (fly16b, f35)
            qf([P(a, d0, g + zs), P(b, d0, g + zs), P(b, d1, g + zs), P(a, d1, g + zs)], up, 'conc_light')
            qf([P(a, d0, g + z0), P(b, d0, g + z0), P(b, d0, g + zs), P(a, d0, g + zs)], fld, 'conc_light')
            for n in (fld, -fld):
                qf([P(a, d1, g + zs), P(b, d1, g + zs), P(b, d1, g + zs + hb), P(a, d1, g + zs + hb)], n, 'mcc_white')
        gb = g + B['glass_from']
        qf([P(a, k, g), P(b, k, g), P(b, k, gb - 0.3), P(a, k, gb - 0.3)], fld, 'conc_light')
        qf([P(a, k, gb - 0.3), P(b, k, gb - 0.3), P(b, k, gb), P(a, k, gb)], fld, 'mcc_rail_k')
        qf([P(a, k, g + B['glass_from']), P(b, k, g + B['glass_from']), P(b, k, zt(b) + rs - 0.12),
            P(a, k, zt(a) + rs - 0.12)], fld, 'mcc_bx_gl')
    for e in bs:  # a white mullion each degree (photo 01)
        mb.beam(P(e, f, zt(e) - 0.02), P(e, k, zt(e) + rs - 0.02), 0.06, 0.1, 'mcc_white')
    for e, sg in ((b0, -1.0), (b1, 1.0)):  # the ends: solid white to end_solid, glass over it (27)
        tg = np.array([math.cos(math.radians(e)), -math.sin(math.radians(e)), 0.0]) * sg
        for n in (tg, -tg):
            qf([P(e, f, g), P(e, k, g), P(e, k, g + B['end_solid']), P(e, f, g + B['end_solid'])], n, 'mcc_white')
        qf([P(e, f, g + B['end_solid']), P(e, k, g + B['end_solid']), P(e, k, zt(e) + rs - 0.05), P(e, f, zu(e))], tg, 'mcc_bx_gl')
    for b in C['posts']: mb.beam(P(b, f + 0.15, g - 0.3), P(b, f + 0.15, zu(b)), 0.15, 0.15, 'mcc_rail_k')
    b = C['cam']; mb.beam(P(b, f + 0.3, zu(b)), P(b, f + 0.3, zu(b) - 0.25), 0.03, 0.03, 'mcc_rail_k')
    mb.beam(P(b, f + 0.3, zu(b) - 0.25), P(b, f + 0.3, zu(b) - 0.42), 0.14, 0.14, 'mcc_rail_k')


def mcc_flight(b):  # a walkway stair's height at bearing b, 0 at its foot to 1 on its landing; None off them
    u = MCC['b0'] + mcc_rel(b)
    for f, l, e in MCC_FLIGHTS:
        if f <= u < e: return min(1.0, (u - f) / (l - f))
    return None


def mcc_walk(b, k, n):
    """the walkway's first row on L1 at bearing b (its two rows j0, j0 + 1, the wall the riser of j0 + 2) and its
    weight 0..1 (ramping in and out at its ends); (None, 0) where it isn't"""
    if k != 3 or not in_mcc(b) or n < 12: return None, 0.0
    d0, _, _, _, (a0, a1), (c0, c1) = MCC_WALK
    w = float(np.interp(MCC['b0'] + mcc_rel(b), [a0, a1, c0, c1], [0.0, 1.0, 1.0, 0.0]))
    if w <= 0: return None, 0.0
    return int(round((d0 - 1.5) / ((MCC['L1'][0] - 1.5) / n))), w


def row_z(b, k, n, za, zb, skip=0):
    """each row's riser foot and tread height (j 0..n-1) on a seating tier, shared by the rows and the aisle stairs.
    The MCC's front row sits on the slab itself (photo 01: seats right down to the slab behind each rail); a riser
    in front of it showed as a slate band with the seat stems standing on it in a stepped line. The rest rise to the
    tier's back over n - 1 steps, as mcc_span's steps(flat0). On L4 (k 11) the front row sits L4_DROP below the slab
    edge, behind the white upstand that carries the low rail (photo 01: only the seat backs show over it)."""
    f0 = 1 if in_mcc(b) and n > 1 else 0
    w4 = mcc_l4w(b) if k == 11 and f0 else 0.0
    if w4 > 0: zb = MCC['L4top'] - 4.2  # the approved straight rake, blended with the measured rows below
    dV = (zb - za) / (n - f0); dr = L4_DROP if f0 and k == 11 and not skip and not mcc_v(b, 'flat') else 0
    out = []
    for j in range(n):
        i = j - f0; z0, z1 = za + max(i, 0) * dV, za + (i + 1) * dV
        if dr and j == 0: z0 = z1 = za - dr
        elif dr and j == 1: z0 = za - dr
        out.append((z0, z1))
    if w4 > 0:  # the measured L4 (mcc_l4new): each row 0.526 up from the last, flat from the last row to the glass
        tr = mcc_l4new(b, za + 4.2, not mcc_v(b, 'flat'))[0]
        new = [out[0] if dr else (za, za)] + [(tr[j - 1] - 4.2 if j > 1 or not dr else za - dr, tr[j] - 4.2) for j in range(1, n)]
        out = [(w4 * q0 + (1 - w4) * p0, w4 * q1 + (1 - w4) * p1) for (p0, p1), (q0, q1) in zip(out, new)]
    j0, w = mcc_walk(b, k, n)
    if j0 is not None:  # L1's walkway: the front block up to its floor, the floor, the wall, the rear block's rows
        zw, zr = za + MCC_WALK[2], za + MCC_WALK[3]; tw = []
        for j in range(n):
            if j == 0: tw.append((za, za))
            elif j < j0: tw.append((za + (j - 1) * (zw - za) / (j0 - 1), za + j * (zw - za) / (j0 - 1)))
            elif j < j0 + 2: tw.append((zw, zw))
            elif j == j0 + 2: tw.append((zw, zr))
            else: tw.append((zr + (j - j0 - 3) * (zb - zr) / (n - j0 - 3), zr + (j - j0 - 2) * (zb - zr) / (n - j0 - 3)))
        out = [(p0 + w * (q0 - p0), p1 + w * (q1 - p1)) for (p0, p1), (q0, q1) in zip(out, tw)]
    return out, (L4_SET if dr else 0)


L2B_KEY = 100  # (s2) L2b's seat rows keyed 100 + j (L2a's are j: one key merged the two tiers' rows and staggered both)
L2BX_KEY = 200  # (s2) L2b's rows in the box keyed 200 + j: L2B_AISLES and the slot-end stair
# (s2) L2b's two ends: the stair corner's wall (228.67, no aisle) and the slot-end stair, 234.9 to the slot's edge 235.37
# (R2: unbroken rows from the corner to a stair at the slot end; mcg.json's L2 aisle at 233.8 cut every box row, E6 fault 2)
L2B_STAIR = (234.9, 235.37)
L2B_AISLES = [228.67, 0.5 * (L2B_STAIR[0] + L2B_STAIR[1])]
PON_PITCH = 0.50  # (s2) the Ponsford's seat pitch along its L2 and L3 rows (photo R2)
# (i11, 43fdc94f 19:50 cond 2: within 3% of the photo) its L2 0.484: R2's autocorrelation on one-row strips, x 1250-1700
# 22.5 px and x 1950-2400 22.4 px at the probe's 0.0215 m/px (b3/spacing11.py); 0.50 was +3.9%. L3 keeps 0.50 (pinned)
PON_L2_PITCH = 0.484


def l2b_hw(r):  # (s2) L2B_AISLES' half widths (m) at radius r: none at the corner's wall, the stair's own
    return np.array([0.0, math.radians(0.5 * (L2B_STAIR[1] - L2B_STAIR[0])) * r])


def prof_close(mb, ba, bb, PA, PB, n, nA, nB, G, R, tm):
    """(s2) a profiled strip's back: from its last row a landing to the tier's back and a riser up to it; at an end that
    holds more rows than the strip (its neighbour draws them), each such row's side closed in the end's radial plane"""
    (ra, za, rb, zb), (qa, wa, qb, wb) = PA, PB; GA, GB = G  # (b2r2) each end's own going (G, G off the SW screen)
    RA, RB = R if isinstance(R, tuple) else (R, R)  # (j15 bank) a blend's ends each their own rise
    rn, sn, zn, yn = ra + n * GA, qa + n * GB, za + n * RA, wa + n * RB
    if rb - rn > 1e-3 or qb - sn > 1e-3:
        mb.face([(*pol(ba, rn), zn), (*pol(bb, sn), yn), (*pol(bb, qb), yn), (*pol(ba, rb), zn)], tm)
    if zb - zn > 1e-3 or wb - yn > 1e-3:
        mb.face([(*pol(ba, rb), zn), (*pol(bb, qb), yn), (*pol(bb, qb), wb), (*pol(ba, rb), zb)], tm + '_riser')
    for e, (r_, z_, rb_), ne, G_, R in ((ba, (ra, za, rb), nA, GA, RA), (bb, (qa, wa, qb), nB, GB, RB)):
        for j in range(n, ne):  # the band between row j's riser foot and its tread, from its riser back to the tier's back
            q = [(*pol(e, r_ + j * G_), z_ + j * R), (*pol(e, rb_), z_ + j * R), (*pol(e, rb_), z_ + (j + 1) * R),
                 (*pol(e, r_ + j * G_), z_ + (j + 1) * R)]
            mb.face(q, tm + '_riser'); mb.face(q[::-1], tm + '_riser')


def pon_row0(Z, lift):  # (b5 round 2) the Ponsford L2's front row goes down with its front block (lift): R2 shows its
    # seat backs through the rail, right over the band top (x 1364: pale 1831-1845 under the bar at 1830); kept at its old
    # height it stood over the rail and the rail framed the dark riser under it (i6: 44-50 v the photo's 110-150, 16 px)
    # (b5 B) and the rows between it and the back row evenly spaced: with row 0 alone down, row 1's riser stood 0.61 m and
    # drew dark over the front row's seat backs (i6: "Γ" brackets on a thick black bar, probe x 1804 tread_dark_riser
    # 1821-1833 over the rail); R2 shows even rows down to the rail. Each rise grows lift / (n - 1), the back row stays
    if len(Z) < 2: return
    t0, tn = Z[0][1] - lift, Z[-1][1]; n = len(Z); T = [t0 + j * (tn - t0) / (n - 1) for j in range(n)]
    Z[0] = (min(Z[0][0], t0), t0)
    for j in range(1, n): Z[j] = (T[j - 1], T[j])


def row_z_kept(b, k, n, za, zb, skip=0, bw=None):  # (b5 round 2) row_z where the Ponsford L2's front block went
    # down (PON_TOP_DZ, by its weight at bw, the section's own bearing): over the MCC join's fade (no profile) the even
    # rows ran from the lowered lip and sank up to 0.14 m; they keep their heights as on the profile, row 0's riser from
    # the lip
    L = PON_TOP_DZ * pon_l12_w(b if bw is None else bw) if k == 7 else 0.0
    out, st = row_z(b, k, n, za + L, zb, skip)
    if L and out: out[0] = (za, out[0][1]); pon_row0(out, L)  # row 0 down with the block, as on the profile
    return out, st




# (16 Dec, ORCH 00:56, the director's fly-around: "rows straight and level along each bay, the same height at both ends of
# a row; aisles are straight stairs; every block reached by a stair; no seat at an open edge without a rail") LEVEL BAYS:
# a bay (a tier between two of its aisles) whose rows changed height along it (the sections' blends: the MCC join's 6
# deg ramp, the Olympic L2's drop at 54.5) takes every row from its middle section, so each row is level end to end. The
# step between two bays falls on the aisle between them: two half-width flights there, each on its own bay's rows, a
# step down the middle (step_pairs, an end wall) and a rail along the higher flight's edge (the bowl's aisle loop)
LEVEL_ZONES = ((16.0, 70.25), (305.0, 16.0))  # (16 Dec) the Olympic + the MCC join; (ORCH 01:13) the MCC
LEVEL_TOL = 0.02
LV_SPLIT = {}  # (tn, round(ab, 2)) -> k: an aisle between two bays whose rows differ


def in_level_zone(b):
    return any((b - z0) % 360 < (z1 - z0) % 360 for z0, z1 in LEVEL_ZONES)


def strip_rows(A, k, b=None):  # (16 Dec) the rows' (riser foot, tread) heights seat_steps lays at section A's end
    b = A.get('hb', {}).get(k, A['b']) if b is None else b
    (ra, za), (rb, zb) = A['S'][k - 1][:2], A['S'][k][:2]
    pf = row_prof(b, k)
    if pf is not None:
        n, dH, lip0, lift = prof_fit(b, k, ra, za, rb, zb, pf); n = max(1, n)
        R = prof_R(b, k, pf, n); hi = pbt_hi(b, k, za, rb, zb) if pf is ROWPROF[('PBT', 11)] else None
        Z = [pbt_z(za, j, R, lip0, lift, hi) for j in range(n)]
        if lift > 0 and n > 1 and pf is ROWPROF[('P', 7)]: pon_row0(Z, lift)
        return Z
    return row_z_kept(b, k, A['nrow'][k], za, zb)[0]


def lv_kind(A, k):  # (16 Dec) sections of one kind level together; a bay's kinds meet at the steps they already had (L1's
    # trial sections, R2's 26/32 rows from the fence walk, are their own structure; on L2 and L3 only the MCC is)
    # (ORCH 01:13) the MCC's L4 zones (MCC['left']: the left end's own lips, each meeting the next at a stair core's wall)
    # level each on its own: the core keeps its step
    zn = next((i for i, (e, _) in enumerate(MCC['left']) if mcc_rel(A['b']) < mcc_rel(e)), -1) if A.get('mcc') and k == 11 else None
    return (bool(A.get('mcc')), A.get('l1t'), A.get('l1n'), bool(A.get('ol')), bool(A.get('wl'))) if k == 3 else (bool(A.get('mcc')), zn)


def lv_sig(A, k):  # (16 Dec) a section's tier: front and back (depth off the fence, height) and rows
    S = A['S']; return (round(S[k - 1][0] - A['rf'], 2), round(S[k - 1][1], 2), round(S[k][0] - A['rf'], 2), round(S[k][1], 2), A['nrow'][k])


def lv_skip(A, mcc=False):  # (16 Dec) not levelled (yet): the Warne's blends, the banks, the race, the notches, the MCC
    return A['ww'] > 0 or bool(A.get('bank')) or bool(A.get('bankx')) or bool(A.get('rc')) or A['notch'] is not None or (mcc and bool(A.get('mcc')))


def rows_differ(P, Q, tol=LEVEL_TOL):
    return len(P) != len(Q) or any(abs(p[1] - q[1]) > tol or abs(p[0] - q[0]) > tol for p, q in zip(P, Q))


def lv_cap_rails(mb, A, B):  # (16 Dec) at a split aisle's step, each other tier whose rows one side stand 0.3 m or more
    # over the other's: a dark rail 0.9 m over the higher side's row ends, a post on each row (no open edge without a rail)
    e = A['b']
    for k, tn in SEATK.items():
        if (tn, round(float(e + (1e-3 if abs(e * 2 - round(e * 2 + 0.002)) < 0.01 else 0)), 2)) in LV_SPLIT: continue
        if any(abs(lv_cap(ab_) - e) < 1e-6 and t_ == tn for (t_, ab_) in LV_SPLIT): continue
        ZA, ZB = strip_rows(A, k), strip_rows(B, k)
        for P_, Q_, S_, sg in ((ZA, ZB, A, -1), (ZB, ZA, B, 1)):
            (ra, _), (rb, _) = S_['S'][k - 1][:2], S_['S'][k][:2]; g = (rb - ra) / max(1, len(P_))
            for j in range(len(P_)):
                lo = Q_[j][1] if j < len(Q_) else (Q_[-1][1] if Q_ else -99)
                if P_[j][1] - lo < 0.3: continue
                r0, r1 = ra + j * g + 0.05, ra + (j + 1) * g - 0.05; z0 = P_[j][1]; z1 = P_[j + 1][1] if j + 1 < len(P_) else z0
                pa, pb = [pol(e + sg * math.degrees(0.05 / r_), r_) for r_ in (r0, r1)]
                mb.beam((*pa, z0 + 0.9), (*pb, z1 + 0.9), 0.04, 0.04, 'mcc_rail_k'); mb.beam((*pa, z0), (*pa, z0 + 0.9), 0.04, 0.04, 'mcc_rail_k')


def lv_cap(ab, step=0.5):  # (16 Dec) a split aisle's step bearing: its own, or just short of it on a section's bearing
    return ab - 1e-3 if abs(ab / step - round(ab / step)) < 1e-6 else ab


def level_bays(secs, step):
    n = len(secs); B = np.array([A['b'] % 360 for A in secs]); out = []
    for k, tn in SEATK.items():
        AIS = sorted(D['aisles'][tn])
        for a0, a1 in zip(AIS, AIS[1:] + [AIS[0] + 360]):
            idx = [i for i in range(n) if 0 <= (B[i] - a0) % 360 < (a1 - a0) and in_level_zone(B[i]) and not lv_skip(secs[i])]
            groups = {}
            for i in idx: groups.setdefault(lv_kind(secs[i], k), []).append(i)
            for g in groups.values():
                if len(g) < 2: continue
                R = [strip_rows(secs[i], k) for i in g]
                if not any(rows_differ(R[0], r) for r in R[1:]): continue
                # the bay's rows: its stand's own where 3 or more of its sections share them (the blend's end, as the
                # Olympic's from 22.0 in the MCC join's last bays), else its middle section's
                mid = a0 + 0.5 * (a1 - a0); sg = {}
                for i in g: sg.setdefault(lv_sig(secs[i], k), []).append(i)
                big = max(sg.values(), key=len); g_ = big if len(big) >= 3 else g
                M = secs[min(g_, key=lambda i: abs((B[i] - mid + 180) % 360 - 180))]
                MS, Mrf = list(M['S']), M['rf']
                for i in g:
                    X = secs[i]; S = list(X['S'])
                    for p in (k - 1, k):
                        S[p] = (X['rf'] + MS[p][0] - Mrf, MS[p][1], S[p][2])
                    if abs(X['S'][k + 1][1] - X['S'][k][1]) < 1e-6:  # a flat walk behind the tier stays flat
                        S[k + 1] = (S[k + 1][0], S[k][1], S[k + 1][2])
                    X['S'] = S; X['nrow'] = dict(X['nrow']); X['nrow'][k] = M['nrow'][k]
                    X['hb'] = dict(X.get('hb', {})); X['hb'][k] = M['b']
                v = max((max(abs(p[1] - q[1]) for p, q in zip(R[0], r)) if len(r) == len(R[0]) else 9.9) for r in R)
                out.append((tn, round(a0, 2), round(a1 % 360, 2), len(g), round(M['b'], 2), round(v, 2)))
    for k, tn in SEATK.items():
        for ab in D['aisles'][tn]:
            if not in_level_zone(ab) and not in_level_zone(ab + 0.6): continue
            f = (lv_cap(ab) % 360) / step; L, Rr = secs[int(f) % n], secs[(int(f) + 1) % n]
            if k not in L.get('hb', {}) and k not in Rr.get('hb', {}): continue
            if lv_skip(L, False) or lv_skip(Rr, False): continue  # (the MCC's side keeps its own rows: its flight on them)
            ZL, ZR = strip_rows(L, k), strip_rows(Rr, k); m_ = min(len(ZL), len(ZR))
            if rows_differ(ZL[:m_], ZR[:m_]):
                LV_SPLIT[(tn, round(float(ab), 2))] = k
                print('(16 Dec) split aisle %s %.2f rows %d/%d, step up to %.2f m' % (tn, ab, len(ZL), len(ZR), max(abs(p[1] - q[1]) for p, q in zip(ZL, ZR))))
    print('(16 Dec) level bays (tier, bay, sections, middle, was):', out)


def vom_line(ab, r):  # (16 Dec lv4d) a doorway stair's line at radius r as its stair and tunnel take it (aisle_at, once
    # AISLE_SQ holds the t1 fits). The rows are cut before that table is filled, so aisle_at gave the bare bearing there and
    # the cut sat 0.6-0.7 deg off the tunnel (rays at R2's doorway: row risers across the opening at r 103.0-104.6)
    sq = AISLE_SQ.get(('t1', round(float(ab), 2)))
    if sq is None:
        sq = next(((-math.radians(k) * rm, rm) for (t_, _), (b0, k, rm) in AISLE_FIT.items() if t_ == 't1' and abs(b0 - ab) < 0.01), None)
    return ab if sq is None else ab - math.degrees(sq[0] * (r - sq[1]) / r)


def vom_cut_rows(ba, bb, n, ra, dH, hiA):  # (16 Dec) a t1 strip's rows cut by a doorway stair's well and tunnel: row j ->
    # [(t0, t1, riser_only)] in the strip's fraction (0 at ba, 1 at bb)
    out = {}
    if not PON_L1T_ON: return out
    for ab in D['aisles']['t1']:
        o0 = (ab - ba + 180) % 360 - 180
        if o0 < -1.0 or o0 > (bb - ba) + 1.0: continue
        if warne_w(ab) < 0.5 and pon_l1t(ab): jv = PON_VOM['jv']
        elif warne_w(ab) >= 0.5 and WARNE_VOM['b'][0] <= ab % 360 < WARNE_VOM['b'][1]: jv = n - WARNE_VOM['top'] - PON_VOM['rows_c']
        else: continue
        if n <= jv + PON_VOM['rows_c']: continue
        for j in range(jv - VOM_WELL, jv + VOM_TUN + 1):
            rm = pbt_r(j + 0.5, ra, dH, hiA); e = vom_line(ab, rm); dw = math.degrees((VOM_HW - VOM_CUT) / rm)
            o = (e - ba + 180) % 360 - 180
            if o + dw < 0 or o - dw > bb - ba: continue
            out.setdefault(j, []).append(((o - dw) / (bb - ba), (o + dw) / (bb - ba), j == jv + VOM_TUN))
    return out


def cut_segs(cuts):  # the strip's fractions left standing between the cuts
    cs = sorted((max(0.0, a), min(1.0, b)) for a, b in cuts); out, t = [], 0.0
    for a, b in cs:
        if a > t + 1e-4: out.append((t, a))
        t = max(t, b)
    if t < 1 - 1e-4: out.append((t, 1.0))
    return out


def subq(Q, a, b):  # a quad [A0, B0, B1, A1] (A at the strip's ba end) cut to the strip fraction a..b
    L = lambda P, R_, t: tuple(P[i] + t * (R_[i] - P[i]) for i in range(3))
    return [L(Q[0], Q[1], a), L(Q[0], Q[1], b), L(Q[3], Q[2], b), L(Q[3], Q[2], a)]


MCC_OLY_WALL = 15.80  # (lv cheek 2) the MCC's end wall at the Olympic (the split cap, the fo end wall)


def mcc_land_riser(mb, ba, bb, r0, s0, z0, y0, z1, y1):
    """(lv cheek 2, ORCH 03:15) an MCC L3 aisle's cross landing clears the seats GW/2 either side of it (seats3d), and
    at the 15.4 stair that runs on past the MCC's end wall (MCC_OLY_WALL) over the next rows: their risers there stood
    bare and dark, black boxes beside the end wall (fly-around f06). A row's front riser there, where the row in front
    of it is in the landing's band, wears the landings' pale riser concrete, from the wall to the clearing's edge"""
    GW = D.get('gangway_w', 3.6); bm = 0.5 * (ba + bb); g0, g1 = gband(D, bm)
    if not (land_bot(bm, g0, g1) <= 0.5 * (z0 + y0) <= land_top(bm, g1)): return
    rm = 0.5 * (r0 + s0); L = (bb - ba) % 360
    for ab in D.get('aisles', {}).get('t3', []):
        if not in_mcc(ab): continue
        e = aisle_at(ab, 't3', rm); dg = math.degrees(GW / 2 / rm); w = (MCC_OLY_WALL - e + 180) % 360 - 180
        if not 0 < w < dg: continue  # the clearing reaches past the wall on this side only
        d0 = (ba - e + 180) % 360 - 180; lo, hi = max(d0, w), min(d0 + L, dg)
        if hi - lo < 1e-4: continue
        P_ = []
        for d_ in (lo, hi):
            t = (d_ - d0) / L; P_.append((e + d_, r0 + t * (s0 - r0) - 0.01, z0 + t * (y0 - z0), z1 + t * (y1 - z1)))
        (ea, ra, za, zta), (eb, rb, zb, ztb) = P_
        if max(zta - za, ztb - zb) < 0.01: continue
        _face_to(mb, [(*pol(ea, ra), za), (*pol(eb, rb), zb), (*pol(eb, rb), ztb), (*pol(ea, ra), zta)], 'tread_light_riser',
                 (*pol(e + 0.5 * (lo + hi), -1.0), 0))


def seat_steps(mb, A, Bs, k, tn, sm, seatq, skip=0, l2b=False, l2bx=False, race=False):
    """one strip of a seating tier as concrete steps (riser + tread per row), and its rows queued for seats3d.
    Rows are counted at A's profile and the same count used at Bs, so neighbouring strips meet edge to edge.
    skip: the front rows left out (a drum's slot, mcc_slot). l2b: the Shane Warne Stand's L2b (warne_extras), which
    shares k 7 with L2a; l2bx: an L2b strip in the box (its own two aisles, the slot-end stair)."""
    (ra, za), (rb, zb) = A['S'][k - 1][:2], A['S'][k][:2]; (qa, wa), (qb, wb) = Bs['S'][k - 1][:2], Bs['S'][k][:2]
    hA, hB = A.get('hb', {}).get(k, A['b']), Bs.get('hb', {}).get(k, Bs['b'])  # (16 Dec) a levelled bay's rows: its middle's
    pf = None if l2b else row_prof(hA, k, race=race); lip0, lift, bal = 0, 0.0, None
    hiA = hiB = None  # (j15 b2j) a blend's rows above the bank's 16 (pbt_hi)
    if pf is not None:  # (s2) the stand's one profile: rows the same height in every strip, the strip's rows where both
        # its ends hold them; each end's rows past that are closed side-on, a landing runs to the back (prof_close)
        G, R = pf; nA, nB = prof_rows(ra, za, rb, zb, G, R), prof_rows(qa, wa, qb, wb, G, R); n = min(nA, nB)
        dH = eH = G; st = 0
        # (b2r2) the Ponsford's L3, photo R2: its front row sits on the lip (seat tops ~20 px over the ribbon, behind the
        # rail's top bar; every row one riser higher drew a dark metre behind the rail, x 1000-2450 y 1296-1340), so row
        # 0's tread is the lip's level, one more row in the same height. Under the SW screen (b < 250) the housing holds the
        # back at r ~120.5 and the 0.65 m going ran out ~3 rows under the back (R2: rows to the fascia's foot, 05): there
        # the going shortens so the rows climb to the back at the same 0.514 m rise
        nA, dH, lip0, lift = prof_fit(hA, k, ra, za, rb, zb, pf); nB, eH, lip0B, liftB = prof_fit(hB, k, qa, wa, qb, wb, pf)
        if pf is not ROWPROF[('PBT', 11)]: lip0B, liftB = lip0, lift  # (j15 bank) a blend's ends each their own rows' heights
        n = min(nA, nB)
        RA_, RB_ = prof_R(hA, k, pf, n), prof_R(hB, k, pf, n)  # (i12) the Warne L3's top-edge fall
        if pf is ROWPROF[('PBT', 11)]: hiA, hiB = pbt_hi(hA, k, za, rb, zb), pbt_hi(hB, k, wa, qb, wb)  # (j15 b2j)
        ZA = [pbt_z(za, j, RA_, lip0, lift, hiA) for j in range(n)]
        ZB = [pbt_z(wa, j, RB_, lip0B, liftB, hiB) for j in range(n)]
        if lift > 0 and n > 1 and pf is ROWPROF[('WR', 11)]:  # (b3) the Warne's zone: row 0 sunk under its
            # balustrade's top (WARNE_SINK); (b5 round 2) only there: the Ponsford L2's lift kept its front row 0.20 low
            bal = (ZA[0][1], ZB[0][1])
            for Z_ in (ZA, ZB):
                Z_[0] = (Z_[0][0], Z_[0][1] - WARNE_SINK); Z_[1] = (Z_[0][1], Z_[1][1])
        elif lift > 0 and n > 1 and pf is ROWPROF[('P', 7)]: pon_row0(ZA, lift); pon_row0(ZB, lift)
    else:
        n = A['nrow'][k]
        dH, eH = (rb - ra) / n, (qb - qa) / n
        ZA, st = row_z_kept(hA, k, n, za, zb, skip); ZB, _ = row_z_kept(hA, k, n, wa, wb, skip, hB)
    # gaps between seats read dark in the photos, but not on the MCC's L4: pale concrete between its rows (photo 01,
    # z_seam_ph; dark treads made 40% of the tier navy, t45)
    # (t64b) nor on its sunlit L1: pale between the seats in photo 01 (x 2300-2700 y 1780-1960), where the dark tread
    # drew each aisle as a chain of dark notches (t63e, rayhit.py at x 690 y 1840: tread_dark_riser)
    tm = 'mcc_tread' if k in (3, 11) and in_mcc(A['b']) else warne_tread(A['b']) if k != 3 else 'tread_dark'
    # (r4) L2a's navy, far darker than L3's clear blue, and right across the stand (07 rows 925-940 past the tan line);
    # L2b's blue block the same navy (its grey treads read as a grey tier; L3's paint read teal in its sun, p2g)
    if k == 7 and warne_w(A['b']) >= 0.5 and (tm == 'sw_tread' or not l2b):
        tm = 'sw_tread2'
    ba, bb = A['b'], A['b'] + ((Bs['b'] - A['b']) % 360)
    if st:  # L4's upstand: its back face down to the dropped front row and its top, from the fascia's edge back
        dz = L4_DROP
        mb.face([(*pol(ba, ra + st), za - dz), (*pol(bb, qa + st), wa - dz), (*pol(bb, qa + st), wa), (*pol(ba, ra + st), za)], 'mcc_white')
        mb.face([(*pol(ba, ra), za), (*pol(ba, ra + st), za), (*pol(bb, qa + st), wa), (*pol(bb, qa), wa)], 'mcc_white')
    jw, ww = mcc_walk(A['b'], k, n)
    fl = jw is not None and ww > 0.5 and mcc_flight(0.5 * (ba + bb)) is not None
    if fl:  # a walkway stair in this strip: its two rows a sloped flight from the walkway to the first rear row
        ta, tb = (mcc_flight(ba) or 0.0, mcc_flight(bb - 1e-6) or 0.0)
        fa, fb = ZA[jw][1] + ta * (ZA[jw + 2][1] - ZA[jw][1]), ZB[jw][1] + tb * (ZB[jw + 2][1] - ZB[jw][1])
        r0, r1, s0, s1 = ra + (jw + 2) * dH, ra + (jw + 4) * dH, qa + (jw + 2) * eH, qa + (jw + 4) * eH
        mb.face([(*pol(ba, r0), ZA[jw][1]), (*pol(bb, s0), ZB[jw][1]), (*pol(bb, s0), fb), (*pol(ba, r0), fa)], 'mcc_l1wall')
        mb.face([(*pol(ba, r0), fa), (*pol(bb, s0), fb), (*pol(bb, s1), fb), (*pol(ba, r1), fa)], 'mcc_step_m')
        za4, zb4 = ZA[jw + 3][1], ZB[jw + 3][1]
        if za4 > fa or zb4 > fb:
            mb.face([(*pol(ba, r1), fa), (*pol(bb, s1), fb), (*pol(bb, s1), max(zb4, fb)), (*pol(ba, r1), max(za4, fa))], 'mcc_l1wall')
        for e, rr, f, z4 in ((ba, (r0, r1), fa, za4), (bb, (s0, s1), fb, zb4)):  # its ends, both ways (solid)
            q = [(*pol(e, rr[0]), ZA[jw][1]), (*pol(e, rr[1]), ZA[jw][1]), (*pol(e, rr[1]), max(z4, f)), (*pol(e, rr[0]), f)]
            mb.face(q, 'mcc_l1wall'); mb.face(q[::-1], 'mcc_l1wall')
        pa, pb = pol(ba, r0 + 0.1), pol(bb, s0 + 0.1)  # its rail, 0.9 m over the flight's front edge
        mb.beam((*pa, fa + 0.9), (*pb, fb + 0.9), 0.04, 0.04, 'mcc_rail_k')
        if math.floor(ba / 1.0) != math.floor(bb / 1.0): mb.beam((*pa, fa), (*pa, fa + 0.9), 0.04, 0.04, 'mcc_rail_k')
    lgz = max(max(z_[1] for z_ in ZA), max(z_[1] for z_ in ZB)) if k == 11 and mcc_ledge(0.5 * (ba + bb)) else None  # (b2v) the ledge's height
    vcut = vom_cut_rows(ba, bb, n, ra, dH, hiA) if k == 3 and tn == 't1' else {}  # (16 Dec) a doorway's well and tunnel
    for j in range(skip, n):
        if fl and jw + 2 <= j < jw + 4: continue
        lg = lgz is not None and max(ZA[j][1], ZB[j][1]) >= lgz - 0.01  # (b2v) L4's top tread under the level roof: the back ledge
        (z0, z1), (y0, y1) = ZA[j], ZB[j]
        r0, r1, s0, s1 = pbt_r(j, ra, dH, hiA), pbt_r(j + 1, ra, dH, hiA), pbt_r(j, qa, eH, hiB), pbt_r(j + 1, qa, eH, hiB)
        dj = dH if hiA is None or j < BANK_N else hiA[0]; ej = eH if hiB is None or j < BANK_N else hiB[0]  # the row's going
        if j == 0: r0, s0 = r0 + st, s0 + st
        wall = jw is not None and j == jw + 2  # (t65c) the walkway's back wall: pale, as photo 01's (183-198, 201-216,
        # 232-239 at x 300-2400 y 1782-1815)
        if (z1 > z0 or y1 > y0) and not (j == 0 and A.get('nofront')):  # (e6) nofront: L2b's parapet is that face; over a slot the first riser is the top of its white back wall (a grey one read as
            # a sign board hung in the gap, t20)
            # (b3) the Warne's L3 front riser is R2's pale balustrade (display y 1350-1380 at x 330: a pale panel, pale
            # posts and top rail), not a dark riser behind the black cage
            zt, yt = bal if j == 0 and bal is not None else (z1, y1)
            wbal = j == 0 and lift > 0 and pf is not ROWPROF[('PBT', 11)]  # (j15 bank) a blend's lift is no balustrade
            Q_ = [(*pol(ba, r0), z0), (*pol(bb, s0), y0), (*pol(bb, s0), yt), (*pol(ba, r0), zt)]
            m_ = ('conc_grey' if lg else 'mcc_l1wall' if wall else 'mcc_white' if skip and j == skip else 'sw_balus' if wbal
                  else tm + '_riser')
            if j in vcut:  # (16 Dec) the doorway's well / tunnel: none across it
                for a_, b_ in cut_segs([(a, b) for a, b, _ in vcut[j]]): mb.face(subq(Q_, a_, b_), m_)
            else: mb.face(Q_, m_, uv=None if not wbal else balus_uv(ba, bb, r0, s0))
            if tn == 't3' and j > 0: mcc_land_riser(mb, ba, bb, r0, s0, z0, y0, zt, yt)  # (lv cheek 2) past the MCC's end wall
        r0f, s0f = r0, s0
        if j == 0 and bal is not None:  # (b3) behind the Warne's balustrade: its back down to the sunk row, its top
            (zt, yt), r0f, s0f = bal, r0 + WARNE_BALT, s0 + WARNE_BALT
            mb.face([(*pol(ba, r0f), zt), (*pol(bb, s0f), yt), (*pol(bb, s0f), y1), (*pol(ba, r0f), z1)], tm + '_riser')
            cp = [(*pol(ba, r0), zt), (*pol(bb, s0), yt), (*pol(bb, s0f), yt), (*pol(ba, r0f), zt)]
            nz = (cp[1][0] - cp[0][0]) * (cp[3][1] - cp[0][1]) - (cp[1][1] - cp[0][1]) * (cp[3][0] - cp[0][0])
            cuv = [(0, 0.95), (1, 0.95), (1, 1), (0, 1)]  # the panel's pale top rail
            mb.face(cp if nz > 0 else cp[::-1], 'sw_balus', uv=cuv if nz > 0 else cuv[::-1])
        if j == 0 and pf is not None and lip0 > 1:  # (b3) the Ponsford's sunk front row: its back wall from the row's tread
            # up to the lip. The sign under the lip leans back (S[9] behind S[10]), so a wall at the lip's edge stood in
            # front of it from the tread up: b3r1 drew a navy band over the sign's top half (display y 1340-1358 at
            # x 2400; rays: tread_dark_riser at r 114.24). Wall and floor start 2 cm behind the sign's plane at the
            # tread's height; the lip's top (conc_light, as the coping) closes the gap to them
            def _lean(S_, z_t):
                (r9, z9), (r10, z10) = S_[k - 2][:2], S_[k - 1][:2]  # (b4) the tier's own band (L3 9/10, L2 5/6)
                return max(0.0, (r9 - r10) * (z10 - z_t) / max(z10 - z9, 1e-3)) + 0.02 if z10 > z9 else 0.02
            r0f, s0f = r0 + _lean(A['S'], z1), s0 + _lean(Bs['S'], y1)
            mb.face([(*pol(ba, r0f), za), (*pol(bb, s0f), wa), (*pol(bb, s0f), y1), (*pol(ba, r0f), z1)], tm + '_riser')
            mb.face([(*pol(ba, r0), za), (*pol(ba, r0f), za), (*pol(bb, s0f), wa), (*pol(bb, s0), wa)], 'conc_light')
        Q_ = [(*pol(ba, r0f), z1), (*pol(bb, s0f), y1), (*pol(bb, s1), y1), (*pol(ba, r1), z1)]
        if j in vcut and any(not ro for _, _, ro in vcut[j]):  # (16 Dec) the doorway's well / tunnel
            for a_, b_ in cut_segs([(a, b) for a, b, ro in vcut[j] if not ro]): mb.face(subq(Q_, a_, b_), 'conc_grey' if lg else tm)
        else: mb.face(Q_, 'conc_grey' if lg else tm)
        if jw is not None and jw <= j < jw + 2: continue  # the walkway's floor: no seats
        if lg: continue  # (b2v) the ledge: no seats
        # (s2) L2b's rows their own keys: sharing L2a's (k 7, rows 0-5) seats3d laid and respaced the two tiers as one row
        # (b3) the sunk row's seats as far back as their stems need to stand on its floor (stem front 0.26 of the depth)
        r0, s0 = r0 + max(0.0, r0f - r0 - 0.17), s0 + max(0.0, s0f - s0 - 0.17)
        seatq.append((tn, j + (L2BX_KEY if l2bx else L2B_KEY if l2b else 0), ba, bb, r0, s0, z1, y1, dj, ej, sm))
    if pf is not None:
        if pf is ROWPROF[('PBT', 11)] and hiA is not None and hiB is not None and n >= BANK_N:  # (j15 b2j) its top rows
            # the stand's own: the back closed on their (going, rise), as one profile from row 16's front and riser foot
            lA, lB = lift + (BANK_N - lip0) * (RA_ - hiA[1]), liftB + (BANK_N - lip0B) * (RB_ - hiB[1])
            prof_close(mb, ba, bb, (ra + BANK_N * (dH - hiA[0]), za - lip0 * hiA[1] + lA, rb, zb),
                       (qa + BANK_N * (eH - hiB[0]), wa - lip0B * hiB[1] + lB, qb, wb), n, nA, nB, (hiA[0], hiB[0]), (hiA[1], hiB[1]), tm)
        elif pf is ROWPROF[('PBT', 11)]:  # (j15 bank) a blend: each end its own rise and rows' height
            prof_close(mb, ba, bb, (ra, za - lip0 * RA_ + lift, rb, zb), (qa, wa - lip0B * RB_ + liftB, qb, wb), n, nA, nB, (dH, eH), (RA_, RB_), tm)
        else:
            prof_close(mb, ba, bb, (ra, za - lip0 * R + lift, rb, zb), (qa, wa - lip0 * R + lift, qb, wb), n, nA, nB, (dH, eH), R, tm)
        # (b3) at the seam where the Warne's L3 rows change profile (WARNE_R2B[0]) the two sides' rows stand at different
        # heights: each row's side closed in the seam's radial plane, from its riser foot to its tread, back to the tier's
        # back (both ways: the neighbour's rows hide what lies inside them)
        if k == 11 and warne_w(A['b']) >= 0.5:
            for e, (r_, z_, rb_), ZZ, G_ in ((ba, (ra, za, rb), ZA, dH), (bb, (qa, wa, qb), ZB, eH)):
                if abs((e - WARNE_R2B[0] + 180) % 360 - 180) > 1e-6: continue
                for j in range(n):
                    q = [(*pol(e, r_ + j * G_), ZZ[j][0]), (*pol(e, rb_), ZZ[j][0]), (*pol(e, rb_), ZZ[j][1]), (*pol(e, r_ + j * G_), ZZ[j][1])]
                    mb.face(q, tm + '_riser'); mb.face(q[::-1], tm + '_riser')
    # (16 Dec j10b, ORCH ruling B) at the Warne's step (70.25) the rows run on with no parapet over them (warne_cap): the
    # straight outlines' wall alone left each row's notch open under its tread (sky through them from his f10 camera, r
    # 114.6-117.7 at 16.0-17.6 m), so each row's end is closed in the step's plane as at WARNE_R2B's seam: from its riser
    # foot to its tread, back to the tier's back, both ways, the end wall's concrete (nothing stands over the rows)
    for e, r_, G_, h_, rb_, ZZ in ((ba, ra, dH, hiA, rb, ZA), (bb, qa, eH, hiB, qb, ZB)):
        if abs((e - WARNE_BOWL[0] + 180) % 360 - 180) > 1e-6: continue
        for j in range(skip, n):
            if (fl and jw + 2 <= j < jw + 4) or j in vcut or ZZ[j][1] - ZZ[j][0] < 1e-3: continue
            q = [(*pol(e, pbt_r(j, r_, G_, h_)), ZZ[j][0]), (*pol(e, rb_), ZZ[j][0]), (*pol(e, rb_), ZZ[j][1]), (*pol(e, pbt_r(j, r_, G_, h_)), ZZ[j][1])]
            mb.face(q, 'conc_grey'); mb.face(q[::-1], 'conc_grey')
    if l2bx and bb > L2B_STAIR[0] and ba < L2B_STAIR[1]:  # (s2) L2b's slot-end stair: two grey steps to each row, 3 cm
        # proud of the rows (as the stand's aisle stairs, aisle_dark: the Warne's are grey concrete, photo 04)
        e0, e1 = max(ba, L2B_STAIR[0]), min(bb, L2B_STAIR[1]); t0, t1 = (e0 - ba) / (bb - ba), (e1 - ba) / (bb - ba)
        TU = TILE.get('aisle_dark', (1.2, 3.2))[0]; uw = math.radians(e1 - e0) * (ra + qa) / 2 / TU
        lerp = lambda p, q, t: p + (q - p) * t
        for j in range(skip, n):
            (z0, z1), (y0, y1) = ZA[j], ZB[j]
            for s in (0, 1):
                f0, f1 = [lerp(ra + j * dH, qa + j * eH, t) + s * lerp(dH, eH, t) / 2 for t in (t0, t1)]
                g0_, g1_ = [lerp(ra + j * dH, qa + j * eH, t) + (s + 1) * lerp(dH, eH, t) / 2 for t in (t0, t1)]
                lo0, lo1 = [lerp(lerp(z0, z1, s / 2), lerp(y0, y1, s / 2), t) for t in (t0, t1)]
                hi0, hi1 = [lerp(lerp(z0, z1, (s + 1) / 2), lerp(y0, y1, (s + 1) / 2), t) + 0.03 for t in (t0, t1)]
                mb.face([(*pol(e0, f0 - 0.03), lo0), (*pol(e1, f1 - 0.03), lo1), (*pol(e1, f1 - 0.03), hi1), (*pol(e0, f0 - 0.03), hi0)],
                        'aisle_dark', uv=[(0, 0), (uw, 0), (uw, 0.1), (0, 0.1)])
                mb.face([(*pol(e0, f0 - 0.03), hi0), (*pol(e1, f1 - 0.03), hi1), (*pol(e1, g1_), hi1), (*pol(e0, g0_), hi0)],
                        'aisle_dark', uv=[(0, 0.1), (uw, 0.1), (uw, 0.225), (0, 0.225)])
    if jw is not None and ww > 0.5:  # its rails (photo 01): a black rail 0.9 m up along the front block's back (y
        # 1815-1820), a low one on the wall's top (y 1762-1770); a post every degree (about 1.7 m)
        for j, dz, o in ((jw, 0.9, 0.08),) + (() if fl else ((jw + 2, 0.25, 0.1),)):
            zj, yj = (ZA[j - 1][1], ZB[j - 1][1]) if j == jw else (ZA[j][1], ZB[j][1])
            pa, pb = pol(ba, ra + j * dH + o), pol(bb, qa + j * eH + o)
            mb.beam((*pa, zj + dz), (*pb, yj + dz), 0.04, 0.04, 'mcc_rail_k')
            if math.floor(ba / 1.0) != math.floor(bb / 1.0):
                mb.beam((*pa, zj), (*pa, zj + dz), 0.04, 0.04, 'mcc_rail_k')


# seat pitch along the row. (i11, 43fdc94f 19:50) 0.48: two photos of two stands agree, R2 (Warne L3, autocorrelation
# along x on one-row strips, 21.6-22.2 px at 0.0218 m/px = 0.47-0.48 m; Ponsford L2 0.484) and photo 01 (the MCC, 8-14%
# under t66d's 0.52); b3/spacing11.py. Was 0.52 from paint.py's seat tile (23 per 12 m), which no texture uses.
SEATW = 0.48
# one seat in row-local metres: (u across, w back from the row's front edge, h above the tread, lean of the top
# corners); moulded shell proportions from commons "MCC 050425.jpg": pan at knee height, a backrest, a stem to
# the tread, a hand's gap between seats.
SEATBOX = [(-0.22, 0.22, 0.12, 0.50, 0.40, 0.45, 0.0), (-0.22, 0.22, 0.47, 0.53, 0.44, 0.86, 0.07),
           (-0.04, 0.04, 0.26, 0.34, 0.0, 0.40, 0.0)]


def respace(P, AIS, AW, GW, gb, at=None, steps=None):
    """seats between two aisles fill the block evenly from edge to edge, so every aisle has a straight edge
    (a fixed pitch from one end leaves a ragged 0-0.5 m gap that changes row to row)"""
    out = []; runs = []; byrow = {}
    stops = {}  # (j15 bank) id(run) -> [left, right]: the blend seat (b, r) a run meets at that end, else None
    for p in P: byrow.setdefault((p[6], p[7]), []).append(p)  # each row in bearing order
    for row in byrow.values():
        cur = []; lastb = None
        for p in row:
            # a gap with no aisle seat in it also ends a run: the bank's rows 3-4 at the right end (8-15 deg) joined
            # the left end's and were laid flush from its aisle, two stray rows in front of L4 there (t47 stalks)
            if cur and ((p[0] - cur[-1][0]) % 360) * math.pi / 180 * p[1] > 3 * SEATW:
                runs.append(cur); cur = []
            if lastb is not None and ((p[0] - lastb[0]) % 360) * math.pi / 180 * p[1] > 3 * SEATW: lastb = None
            if p[5] and p[6] == 't3' and bank_blend(p[0]) is not None and bank_of(p[0]) is None:  # level 3 only (the bank's)
                # (j15 bank) a seat in a bank blend stays where seats3d laid it, 0.5 m on along its slanting row (seats3d):
                # re-spaced evenly in bearing with the bank's and the stand's, a row slanting 1.8 m in half a degree had
                # its seats ~1 m apart along it, the dark riser showing between them (b2c, 07: diagonal dark stripes).
                # The run it ends is laid evenly up to it (below), so the two pitches meet without a hole (b2e: one seat
                # missing a row at the join) or two seats in one place
                if cur:
                    runs.append(cur); stops.setdefault(id(cur), [None, None])[1] = p[:2]
                cur = []; out.append(p[:5] + (p[6],)); lastb = p[:2]; continue
            if not p[5]:
                if cur: runs.append(cur)
                cur = []; lastb = None
            else:
                if not cur and lastb is not None: stops.setdefault(id(cur), [None, None])[0] = lastb
                cur.append(p); lastb = None
        if cur: runs.append(cur)
    marks = []  # (j15 bank) where each run's seats start in out, for the blend pass below
    for run in runs:
        marks.append((len(out), run[0][6], run[0][7]))
        tn = run[0][6]; r = run[0][1]; z = run[0][2]; l2 = run[0][7] >= L2BX_KEY
        ab = np.array(L2B_AISLES) if l2 else aisles_at(AIS, tn, r)
        if tn == 't2' and not l2 and ab is not None and len(ab) and 235.37 <= run[0][0] % 360 \
                and run[-1][0] % 360 < aisle_at(PON_L2_END, 't2', run[-1][1]):
            # (j15) the Ponsford L2's end block, slot to its slot-end stair: R2 has two columns on every row, flush to
            # the stair (photo x 836-890, y 1700-1830), the slot's rail outside them. seats3d's own pitch left 1-3 a row
            # there (the slot's edge leans less than the stair, so the block is 1.65 m wide at the foot, 0.85 at the top)
            rr = run[-1][1]; eR = aisle_at(PON_L2_END, 't2', rr) - math.degrees(AW / 2 / rr); dg = math.degrees(PON_L2_PITCH / rr)
            out += [((eR - dg * (i + 0.5)) % 360, *run[-1][1:5], tn) for i in range(2)]
            continue
        if ab is None or not len(ab) or len(run) < 2:
            out += [q[:5] + (tn,) for q in run]; continue
        b0, b1 = run[0][0], run[-1][0]
        # (i13) an L1 run's right aisle at the run's own right end: a row's radius changes along it (the Ponsford L1's
        # front is no circle), so a LEANING aisle taken at the left end's radius stood k x dr off (R2's 246.04, k -0.139
        # deg/m: seats 0.31-0.51 m into the stair on alternate rows). L2/L3 as they were
        rR = run[-1][1] if tn == 't1' and not l2 else r
        if tn == 't2' and not l2 and abs(float(AIS['t2'][np.argmin((b0 - ab) % 360)]) - PON_L2_END) < 0.01:
            rR = run[-1][1]  # (j15) and the L2 block right of the slot-end stair: its far stair (244.8) leans too, taken at
            # the left end's radius it stood 0.96-0.98 m from 4 of the 14 rows' last seats, so they kept seats3d's own pitch
            # and their first seats stood 0.65 m off the stair (the photo's are flush on every row)
        abR = ab if rR == r else aisles_at(AIS, tn, rR)
        il, ih = np.argmin((b0 - ab) % 360), np.argmin((abR - b1) % 360); lo, hi = ab[il], abR[ih]
        if abs(hi - ab[ih]) < 1e-9: rR = r  # a radial aisle: as before, to the millimetre
        g0, g1 = gb(run[0][0]); gw = tn == 't3' and land_bot(run[0][0], g0, g1) <= z <= land_top(run[0][0], g1); hws = l2b_hw(r) if l2 else aisle_hw(AIS, tn, AW)
        hwl = hwr = (PON_PORTAL['gw'] if pon_portal(run[0][0]) else GW) / 2
        if not gw: hwl, hwr = hws[il], hws[ih]
        eL = lo + math.degrees(hwl / r); eR = hi - math.degrees(hwr / rR)
        span = (eR - eL) % 360; gl = ((b0 - eL + 180) % 360 - 180) * math.pi / 180 * r; gr = ((eR - b1 + 180) % 360 - 180) * math.pi / 180 * rR
        okl, okr = 0 <= gl < 0.9, 0 <= gr < 0.9
        st_ = stops.get(id(run))
        if st_:  # (j15 bank) a run that meets a blend's seats ends half a seat short of the blend's first (last) seat there
            if st_[0] is not None: eL = st_[0][0] + math.degrees(0.5 * SEATW / st_[0][1]); okl = True
            if st_[1] is not None: eR = st_[1][0] - math.degrees(0.5 * SEATW / st_[1][1]); okr = True
            span = (eR - eL) % 360
        if tn == 'mbk' and okl != okr:  # the MCC's bank: a run whose other end a landing or the block cuts keeps its
            dg = math.degrees(SEATW / r)  # pitch, flush to its one aisle (photo 01: every row's end there), as many
            # seats as reach back to its cut end: its own count, shifted flush, left a seat-wide gap at the core's steps
            # (no seats at 321.52-321.76, a dark slot under the housing in t50; the photo's rows run to the steps)
            # A cut end within a seat and a half of a left-end zone's end wall is laid flush from the wall instead (the
            # photo's rows run to the steps' end wall at 321.52; flush to the aisle they stopped a seat short of it, and
            # the camera saw through the gap into the dark under the left zone's lowered L4, t52-t53); the part seat
            # left over goes to the aisle
            wl = next((e for e, _ in MCC['left'] if okr and 0 < (b0 - e) % 360 < 1.5 * dg), None)
            wr = next((e for e, _ in MCC['left'] if okl and 0 < (e - b1) % 360 < 1.5 * dg), None)
            if wl is not None or wr is not None:
                m = int(((eR - wl) if wl is not None else (wr - eL)) % 360 / dg)
                out += [((wl + dg * (i + 0.5) if wl is not None else wr - dg * (i + 0.5)) % 360,
                         *run[min(i, len(run) - 1) if wl is not None else max(0, len(run) - 1 - i)][1:5], tn) for i in range(m)]
                continue
            m = int(((eR - b0) if okr else (b1 - eL)) % 360 / dg + 0.75)
            out += [((eL + dg * (i + 0.5) if okl else eR - dg * (m - i - 0.5)) % 360, *run[min(i, len(run) - 1)][1:5], tn)
                    for i in range(m)]
            continue
        # (s2) the Ponsford's seats at R2's pitch along the row (po_seats/colpitch.py: L3 0.52 front, 0.49 middle and
        # back; L2 0.50): each row's own count aisle to aisle, so the back rows hold more seats, as the photo's
        pp = (PON_L2_PITCH if tn == 't2' else PON_PITCH) if tn in ('t2', 't3') and not l2 and warne_w(run[0][0]) < 0.5 \
            and 180 <= run[0][0] % 360 < 310 and not in_mcc(run[0][0]) else None
        if not (okl and okr):
            if pp and tn == 't3' and okl != okr:  # (b3) a Ponsford L3 run with one aisle end (the other the screen
                # tower's): flush from its aisle at the pitch, as R2's rows by the 251.04 stair; laid from the far end it
                # left 0-0.5 m of bare riser at the stair, a navy tooth a row
                dg = math.degrees(pp / r); m = int(((eR - b0) if okr else (b1 - eL)) % 360 / dg + 0.5)
                out += [((eR - dg * (i + 0.5)) % 360 if okr else (eL + dg * (i + 0.5)) % 360,
                         *run[max(0, len(run) - 1 - i) if okr else min(i, len(run) - 1)][1:5], tn) for i in range(m)]
                continue
            if tn == 't3' and not l2 and okl and not okr and abs(float(AIS['t3'][il]) - WARNE_END_AISLE) < 0.01:
                # (i11, 43fdc94f 19:46 F) the Warne L3's end bay right of its right stair: R2 three even columns, stair to
                # glass, on every row (display x ~613-668, y 950-1230); the run's own seats left it ragged (2-4 a row)
                dg = math.degrees(SEATW / r)
                out += [((eL + dg * (i + 0.5)) % 360, *run[min(i, len(run) - 1)][1:5], tn) for i in range(3)]
                continue
            out += [q[:5] + (tn,) for q in run]; continue
        k = max(1, int(round(math.radians(span) * r / pp))) if pp else max(1, int(math.radians(span) * r / SEATW))
        # (j15 job 2) a run over a Warne bowl end where the row's tread steps (L1: the Olympic's rows 0.46-0.75 m over the
        # Warne's at 70.25, the Ponsford's 0.32-0.62 at 235.37) took one side's height for seats laid on the other: 33 at
        # b 68.8-70.2 0.03-0.23 m under the Olympic's treads (28 with no floor under their pans), 2 at 235.5 under the
        # Ponsford's. A seat whose q stands across that step (the strip edge where the row's floor steps, seats3d's
        # steps_at: 70.25 at the Olympic, 235.5 at the Ponsford, the bowl's section there and not WARNE_BOWL's 235.37)
        # takes its own floor's radius, height and going at its bearing (strip_at: the floor seats3d lays seats on and the
        # tread is drawn on; a strip with no seat laid in it, 70.25-70.5 on some rows, still has one). q can stand 1.5
        # deg on from its seat in a long run, so it is the step, not a window, that decides. Other seats keep q: the
        # same run's at b 18-22 stand 0.1-0.2 m off their floor (q from ~0.5 deg on, where the rows slope), not this job's
        st = [e for e in (steps(tn, run[0][7]) if steps is not None and at is not None else ())
              if 0 < (e - run[0][0]) % 360 <= (run[-1][0] - run[0][0]) % 360]  # in this run (none half the ground away)
        sd = lambda x, e: (x - e + 180) % 360 - 180 >= 0
        for i in range(k):
            b = (eL + span * (i + 0.5) / k) % 360; q = run[min(len(run) - 1, int(i * len(run) / k))]
            if any(sd(b, e) != sd(q[0], e) for e in st):
                f_ = at(tn, run[0][7], b)
                if f_ is not None: q = (b, f_[0], f_[1], f_[2], q[4])
            out.append((b, q[1], q[2], q[3], q[4], tn))
    # (j15 bank) a seat re-laid in a bank blend (the short tower's span, where a row's front moves 1.8 m in half a degree,
    # ~0.9 m a seat) takes its own floor at its bearing: every branch above copies a run seat's radius and height, and one
    # seat off stood it on the row in front or behind (b2: 19 seats 0.86-0.92 m over their floor, 4 under the lip, at
    # 248.6-249.5). Elsewhere a row's floor barely changes in a seat, so every other seat stands where it stood
    if at is not None and BANK_ON:
        for (i0, tn, j), (i1, _, _) in zip(marks, marks[1:] + [(len(out), None, None)]):
            for i in range(i0, i1):
                p = out[i]
                if tn == 't3' and bank_blend(p[0]) is not None and bank_of(p[0]) is None:
                    f_ = at(tn, j, p[0])
                    if f_ is not None: out[i] = (p[0], f_[0], f_[1], f_[2], p[4], p[5])
    return out


def hoop(mb, p, q, z0, h, w=0.022, m='steel_dark'):
    """(t61) an MCC grab hoop: one thin bent bar, its two feet at p and q (x, y) on the tread at z0, h tall, its top a
    half round (photo 01: single slim hoops at each row's end; t60h's were two square frames, 3.5 cm, one each side)"""
    p, q = np.array(p, float), np.array(q, float); c, r = 0.5 * (p + q), 0.5 * np.linalg.norm(q - p); zt = z0 + h - r
    mb.beam((*p, z0), (*p, zt), w, w, m); mb.beam((*q, z0), (*q, zt), w, w, m)
    arc = [(*(c + (p - c) * math.cos(a)), zt + r * math.sin(a)) for a in np.linspace(0, math.pi, 7)]
    for a_, b_ in zip(arc, arc[1:]):
        mb.beam(a_, b_, w, w, m)


def aisle_at(ab, tn, r):  # an aisle's bearing on the row at radius r: L4's far-left one leans (MCC_FEAT l4aisle)
    a0, r0, b0, k, low = MCC_FEAT['l4aisle']
    if tn == 't3' and abs(ab - a0) <= 0.01:
        # (w4 f23, ORCH 02:22) one straight line foot to head: its first rows' bend (low) jogged it sideways a stair's
        # width halfway up from his f23 camera; photo 01 (full size x 250-1330, y 0-1130) runs it straight to the wall
        return b0 + k * (r - r0)
    sq = AISLE_SQ.get((tn, round(float(ab), 2)))  # (b3) a Ponsford/Olympic L3 aisle square to its stand's front
    return ab if sq is None else ab - math.degrees(sq[0] * (r - sq[1]) / r)


# (b3) the Ponsford's and the Olympic's L3 aisles are not radial: they run square to the stand's front, so off radial by
# the front's own turn, T = (dr/db) / r (m sideways per m out, bearing falling outward where the front's radius grows
# with bearing). R2's two aisles measured by rays at the photo's stair edges and centre line, b3 (display x 2100-2147 and
# 2660-2700, y 830-1290): 250.7: b 250.86 -> 250.47 over r 116.9 -> 123.85 (0.118), edge 0.106, to r 128.85 0.126;
# 256.8: edge b 257.02 -> 256.60 over r 117.0 -> 124.0 (0.127), to r 131.5 0.111. The front's own turn there is only
# 0.072 / 0.095 (rays along the L3 rail, b 246.6-258.0: r 112.96 -> 114.68), so R2's aisles keep their measured 0.118;
# the others (no photo) the front's square
AISLE_SQ = {}; _SQM = {}
# the same rays place them: on T from the lip (r 113.77 / 114.52) R2's centre lines pass b 250.86 at r 116.9 and 257.31
# at r 117.0, so mcg.json's t3 aisles 250.7 and 256.8 moved to 251.04 and 257.45 (checked at r 123.9: 250.49 v the
# photo's 250.47, 256.94 v 256.88). T 0.125 (b3i3d): the photo's stair centre at 10 rows (display y 820-1090) cast on
# the stair-on-the-rows geometry fits T 0.1246 through 251.04, residuals <= 0.06 deg (b3/leanray.py); 0.118 drew the
# top 6-15 px right of the photo's
PON_AISLE_T, PON_AISLE_R2 = 0.125, (251.04, 257.45)
# (b3) the Ponsford's L3 mid portals (R2 zoom, display x 2030-2240, y 1080-1260, ~42 px/m): at each L3 aisle's cross
# landing a portal on the stair's line, its face a white panel 95 px across (2.26 m) and 36 px (0.86 m) high over a dark
# doorway 50 px (1.19 m), no seats beside it but pale steps to ~2 m either side of the stair, the plain stair over it
PON_PORTAL = dict(w=2.26, h=2.05, panel=0.86, rows=4, gw=5.0)  # gw: R2's pale steps either side, x 2030-2240 (5.0 m)


def pon_portal(b):  # (b3) an L3 aisle with a portal of the Ponsford's form: the Ponsford's and the Olympic's
    # (j15 bank) and Punt Road's bank stairs (mirrored from the city end's, white boxes too): from halfway to each
    # neighbouring stair (54.7 and 68.5 keep their plain landings)
    if NE_BANK_AISLES and (sum(sorted(NE_BANK_AISLES)[:1]) + 54.7) / 2 <= b % 360 < (max(NE_BANK_AISLES) + 68.5) / 2: return True
    return warne_w(b) < 0.5 and not in_mcc(b) and 235.37 <= b % 360 < 305


def land_top(b, g1):  # (b3) the top of an L3 landing's seat gap: over a Ponsford portal it takes the portal's rows too
    # (b3 i3r2) at a portal the box's own rows only (its top 2.05 over the ledge): the row over it kept its seats, b3i3f
    # cleared it too and its bare riser showed as a navy block over the lid (Haiku)
    if pon_portal(b):  # (j15 b2j) a bank box: its foot a row up, its top 0.75 m (bank_box)
        nb_, dh_ = bank_box(b); return g1 + 0.3 - 0.51 + nb_ * BANK_R + PON_PORTAL['h'] + dh_ + 0.15
    return g1 + 0.3


def land_bot(b, g0, g1):  # (b3) its foot: at a Ponsford portal the landing's top row only (the door's ledge). R2's
    # doorway foot is at display y 1210, its lid's top 1125: on the R2 camera's rays (it looks UP 10 deg at the portal)
    # that is the top landing row's tread (h 25.6 at r 120.15), three rows over b3i3c's (rays at render x 1163). Below
    # the ledge R2 has seats beside the stair (lamp dots on their backs at y 1213), so only that row is cleared
    return g1 + 0.3 - 0.51 + bank_box(b)[0] * BANK_R if pon_portal(b) else g0 - 0.3  # (j15 b2j) a bank box's foot a row up


# (t62c) L4's far-left aisle 0.85 m: photo 01 at y 330-380 has it 38 px across where a seat is 24 (1.6 seats); the
# stand's 1.2 m drew it 55 px (2.3 seats; sonnet 2's item 7, step1/prof.py)
L4AISLE_W = 0.85


def aisle_hw(AIS, tn, AW):  # each of a tier's aisles' half widths, in AIS's order
    a = AIS.get(tn); hw = np.full(len(a), AW / 2)
    if tn == 't3': hw[np.abs(a - MCC_FEAT['l4aisle'][0]) < 0.01] = L4AISLE_W / 2
    if tn == 't3': hw[np.isin(np.round(a, 2), list(WARNE_NORAIL))] = WARNE_L3_AW / 2
    return hw


def aisles_at(AIS, tn, r):  # a tier's aisle bearings on the row at radius r
    a = AIS.get(tn)
    if tn not in ('t1', 't2', 't3') or a is None: return a  # (C) L2's aisles on their lines too; (i13) and L1's
    key = (tn, a.tobytes(), len(AISLE_SQ))
    if key not in _SQM:
        _SQM[key] = ((np.abs(a - MCC_FEAT['l4aisle'][0]) < 0.01) & (tn == 't3')) | np.array([(tn, round(float(x), 2)) in AISLE_SQ for x in a], bool)
    i = _SQM[key]
    if not i.any(): return a
    a = a.copy(); a[i] = [aisle_at(x, tn, r) for x in a[i]]; return a


def mcc_out(b, r, tn, z=None):
    """is a seat at (b, r) inside one of the MCC's footprints for its tier (drums, block, L4's slots). A footprint
    with a fourth item is raised (the core's box): only a seat whose top (tread z + 0.9) reaches its foot is out"""
    if tn not in ('mbk', 't3', 'm3'): return False
    for o0, o1, poly, *foot in {'mbk': MCC_OUT, 't3': MCC_OUT3, 'm3': MCC_OUTL3}[tn]:
        if foot and z is not None and z + 0.9 <= foot[0]: continue
        if (b - o0) % 360 < (o1 - o0) and in_poly(pol(b, r), poly): return True
    return False


def pon_l1t_seat_out(b, r, z, tn, AIS):
    """(j15 trial) a seat (tread z) in the trial's end wall or a doorway's white panel / dark walls: respace fills each run
    to the aisle's edge (0.6 m), past seats3d's cuts (t1 sunk15: a seat 3 cm past the end wall, sunk 0.13 m; row 23's end
    seats 0.11 m under the panel's top). The ship dump takes respace's own list, so it applies this too"""
    if tn != 't1' or not PON_L1T_ON: return False
    if war_race(b) and int(round((z + 4.2) / PON_L1T_PROF[1])) - 1 < WAR_L1T_N - WAR_RACE_ROWS: return True  # (j15 L1
    # span 5) none in R2's race; (b2x) its back rows over the pit keep theirs
    j = int(round((z + 4.2) / PON_L1T_PROF[1])) - 1; V = PON_VOM; jv = V['jv']
    # the trial's ends (every row differs either side) and (b2p) its row step at 272.75 (rows 26+ end there)
    for e, j0 in ((PON_L1T[1], -1), (OLY_L1T[0], -1), (OLY_L1T[1], -1), (PON_L1T_N2[0], PON_L1T_N2[1])):
        if j >= j0 and abs((b - e + 180) % 360 - 180) * math.pi / 180 * r < SEATW / 2 + 0.05: return True
    if WARNE_VOM['b'][0] <= b % 360 < WARNE_VOM['b'][1] and warne_w(b) >= 0.5:  # (span 5) the Warne's doorway boxes
        j = int(round((z + 4.2) / WARNE_VOM['rise'])) - 1; jv = WARNE_VOM['n'] - WARNE_VOM['top'] - V['rows_c']
    elif not pon_l1t(b): return False
    if not (jv <= j <= jv + 1): return False  # (16 Dec) the white cheeks' rows only: the rows over the tunnel on the stair's own
    da = np.abs((aisles_at(AIS, tn, r) - b + 180) % 360 - 180) * math.pi / 180 * r
    return bool((da < V['pw'] / 2 + SEATW / 2 - 0.05).any())


SW_BOX = []  # (j16 f11) each Warne L3 portal box: (aisle bearing, floor z, lid z, width), from bowl_all's aisle loop


def seats3d(seatq, D, col, walled=None):
    """every seat a real mesh (pan, back, stem), in rows on each tier, skipping aisles and the t3 cross landings"""
    AW = D.get('aisle_w', 1.2); gb = lambda b: gband(D, b); GW = D.get('gangway_w', 3.6)
    AIS = {tn: np.array(v, float) for tn, v in D.get('aisles', {}).items()}
    if DRUM_AISLES: AIS['mbk'] = np.concatenate([AIS.get('mbk', np.zeros(0)), DRUM_AISLES])  # the bank's only aisles
    AIS['m3'] = np.array(L3_AISLES, float)
    acc = {}; P = []
    topj = {}  # (j15) each Ponsford/Olympic L2 strip's top row (seat_steps' strips start at ba)
    for e in seatq:
        if e[0] == 't2' and e[1] < L2B_KEY: topj[e[2]] = max(topj.get(e[2], -1), e[1])
    # (j15 bank) a level-3 row in a bank blend slants (its front 1.8 m back in half a degree, ~0.9 m a seat): its seats go
    # 0.5 m apart ALONG it, not round it (round it they stood ~1 m apart, the riser showing between: b2c, 07's diagonal
    # dark stripes). The row's extra length across its blend is rounded to whole seats, so its pitch there is 0.5 m +-5%
    # and every seat past the blend stands where it stood (a fractional extra shifted the row's seats all round the ground)
    bl_ = lambda tn, ba, bb: tn == 't3' and bank_blend(0.5 * (ba + bb)) is not None and bank_of(0.5 * (ba + bb)) is None
    blen = {}
    for tn, j, ba, bb, r0, s0, *_ in seatq:
        if bl_(tn, ba, bb):
            Lt = math.radians(bb - ba) * 0.5 * (r0 + s0); k_ = (tn, j, bank_blend(0.5 * (ba + bb))[0]); u_ = blen.get(k_, (0.0, 0.0))
            blen[k_] = (u_[0] + Lt, u_[1] + math.hypot(Lt, s0 - r0))
    bscale = {k_: (Lt + round((Lw - Lt) / SEATW) * SEATW) / Lw for k_, (Lt, Lw) in blen.items()}
    # a blend row's open ends (a row the strip before or after has not got: the short tower's rows climb higher than the
    # bank's): its seats stay half a seat inside them (b2g: row 32's first seat centred on its end at 249.0, half of it
    # over the row below, 0.92 m up). Kept as laid (respace leaves blend seats alone), nothing else trimmed them
    sends = {(e[0], e[1], round(e[2] % 360, 4)) for e in seatq}, {(e[0], e[1], round(e[3] % 360, 4)) for e in seatq}
    for tn, j, ba, bb, r0, s0, z1, y1, dH, eH, sm in seatq:
        rm = 0.5 * (r0 + s0); L = math.radians(bb - ba) * rm; a0 = acc.get((tn, j), 0.0); lo_, hi_ = 0.0, 0.0
        if bl_(tn, ba, bb):
            L = math.hypot(L, s0 - r0) * bscale[(tn, j, bank_blend(0.5 * (ba + bb))[0])]
            lo_ = 0.0 if (tn, j, round(ba % 360, 4)) in sends[1] else SEATW / 2
            hi_ = 0.0 if (tn, j, round(bb % 360, 4)) in sends[0] else SEATW / 2
        s = math.ceil(a0 / SEATW - 1e-9) * SEATW
        while s < a0 + L:
            if s - a0 < lo_ or a0 + L - s < hi_: s += SEATW; continue
            t = (s - a0) / L; b = ba + t * (bb - ba); r = r0 + t * (s0 - r0); z = z1 + t * (y1 - z1); h = dH + t * (eH - dH)
            ok = True
            if j >= L2BX_KEY:  # (s2) L2b's rows in the box: from the stair corner's wall to the slot-end stair, no stand aisle
                da = np.abs((np.array(L2B_AISLES) - b + 180) % 360 - 180) * math.pi / 180 * r
                if (da < l2b_hw(r) + SEATW / 2).any() or (b - L2B_STAIR[0]) % 360 < 180: ok = False
            elif tn in AIS and len(AIS[tn]):
                ais = aisles_at(AIS, tn, r) if tn in ('t1', 't2', 't3') else AIS[tn]  # (b3) every L3 aisle on its own line; (C) L2's; (i13) L1's
                da = np.abs((ais - b + 180) % 360 - 180) * math.pi / 180 * r; dm = da.min()
                if (da < aisle_hw(AIS, tn, AW) + SEATW / 2).any(): ok = False
                wv_ = tn == 't1' and WARNE_VOM['b'][0] <= b % 360 < WARNE_VOM['b'][1] and warne_w(b) >= 0.5  # (span 5)
                jv_ = WARNE_VOM['n'] - WARNE_VOM['top'] - PON_VOM['rows_c'] if wv_ else PON_VOM['jv']
                if tn == 't1' and PON_L1T_ON and jv_ <= j <= jv_ + 1 and (pon_l1t(b) or wv_):  # (16 Dec) the cheeks' rows
                    # (j15 trial) none in R2's doorway block (PON_VOM): the dark walls' row, then the white panel's rows
                    # (t1 frame check: R2's seats run on over its dark walls)
                    lim = PON_VOM['pw'] / 2  # (16 Dec) seats right up beside the white cheeks (R2), no wider
                    if (da < lim + SEATW / 2 - 0.05).any(): ok = False
                g0, g1 = gb(b)
                if tn == 't3' and land_bot(b, g0, g1) <= z <= land_top(b, g1) and dm < (PON_PORTAL['gw'] if pon_portal(b) else GW) / 2 + SEATW / 2: ok = False
                if tn == 't3' and ok:  # (j16 f11) none in a Warne L3 portal box's rows (under its lid now)
                    for ab_, zq0_, zq1_, pw_ in SW_BOX:
                        if zq0_ + 0.02 < z < zq1_ - 0.02 and abs((b - aisle_at(ab_, 't3', r) + 180) % 360 - 180) * math.pi / 180 * r < pw_ / 2 + SEATW / 2: ok = False; break
            if ok and tn == 't1' and war_race(b) and j < WAR_L1T_N - WAR_RACE_ROWS: ok = False  # (j15 L1 span 5) none in
                # R2's race; (b2x) its back rows over the pit keep theirs
            if ok and mcc_out(b, r, tn, z): ok = False  # none inside the MCC's stair drums and block, nor L4's slots
            if ok and tcol_out(b, r, z): ok = False  # (k) nor over L1 in a stair tower's notch
            if ok and tn == 't2' and j < L2B_KEY and j > topj.get(ba, j + 9) - PON_L2_LAND_ROWS \
                    and 235.37 <= b % 360 < aisle_at(PON_L2_END, 't2', r):
                ok = False  # (j15) the landing at the Ponsford L2 slot-end stair's head (R2)
            P.append((b % 360, r, z, h, sm, ok, tn, j))
            s += SEATW
        acc[(tn, j)] = a0 + L
    strips = {}  # (j15 job 2) each row's strips, for respace at the Warne bowl's joins
    for e in seatq: strips.setdefault((e[0], e[1]), []).append(e[2:10])
    def strip_at(tn, j, b):  # a row's floor at bearing b as seats3d lays it and the tread under it: (r, z, going)
        for ba, bb, r0, s0, z1, y1, dH, eH in strips.get((tn, j), ()):
            if 0 <= (b - ba) % 360 < (bb - ba) % 360:
                t = ((b - ba) % 360) / ((bb - ba) % 360); return r0 + t * (s0 - r0), z1 + t * (y1 - z1), dH + t * (eH - dH)
        return None
    def steps_at(tn, j):  # the row's strip edges within half a degree of a Warne bowl end where its floor steps > 0.1 m
        S_ = sorted(strips.get((tn, j), ()), key=lambda s_: s_[0] % 360)
        return [u[0] for s_, u in zip(S_, S_[1:]) if abs(s_[1] - u[0]) < 1e-6 and abs(s_[5] - u[4]) > 0.1
                and any(abs((u[0] - J + 180) % 360 - 180) < 0.5 for J in WARNE_BOWL)]
    # again after respacing: a run that ends at a slot within 0.9 m of the drum's aisle was stretched to that aisle,
    # and its last seat stood in the slot (t24)
    P = [p for p in respace(P, AIS, AW, GW, gb, at=strip_at, steps=steps_at) if not mcc_out(p[0], p[1], p[5], p[2]) and not tcol_out(p[0], p[1], p[2])]
    if PON_L1T_ON:  # (j15 trial) and none respace stretched into the trial's end wall or its doorways' white panels
        n_ = len(P); P = [p for p in P if not pon_l1t_seat_out(p[0], p[1], p[2], p[5], AIS)]; print('trial: respaced seats out', n_ - len(P))
    # (j15 job 2) and none the L2 wall cuts or stands in front of: the Olympic's L1 (b 21-54), where that wall drops to
    # L1's floor up to 2 m in front of L1's last rows, its last three rows stood behind it, under the slab over their
    # treads: 317 seats no sightline reached from the field (j15/job2/sight15.py), 108 of them 4 cm under the slab, and 5
    # more the wall cut through (b 22.3-23.5). Photos 10 and 11 show L1 running on under L2's lip; this section has no
    # lip to run under, so they go. After respacing, so every other seat stands where it stood (culled before it, the
    # rows' runs split there and two whole rows were laid afresh round to b 140). The seat's back (SEATBOX's deepest
    # point) is what's tested: its middle (0.38 m in) takes the same 322
    bk = max(w1 + ln for _, _, _, w1, _, _, ln in SEATBOX)
    if walled is not None:
        P = [p for p in P if not (p[5] == 't1' and walled(p[0], p[1] + bk * min(1.0, max(0.6, p[3] / ROW)), p[2]))]
    names = sorted(set(p[4] for p in P)); idx = {m: i for i, m in enumerate(names)}
    b = np.radians(np.array([p[0] for p in P])); r = np.array([p[1] for p in P]); z = np.array([p[2] for p in P])
    sc = np.clip(np.array([p[3] for p in P]) / ROW, 0.6, 1.0); mi = np.array([idx[p[4]] for p in P])
    er = np.stack([np.sin(b), np.cos(b)], 1); et = np.stack([np.cos(b), -np.sin(b)], 1)
    V = []; F = []; nv = 0
    CUBE = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    for u0, u1, w0, w1, h0, h1, lean in SEATBOX:
        for (u, w, h, ln) in [(u0, w0, h0, 0), (u1, w0, h0, 0), (u1, w1, h0, 0), (u0, w1, h0, 0),
                              (u0, w0, h1, lean), (u1, w0, h1, lean), (u1, w1, h1, lean), (u0, w1, h1, lean)]:
            xy = (r + (w + ln) * sc)[:, None] * er + u * et
            V.append(np.concatenate([xy, (z + h)[:, None]], 1))
        F += [[nv + c for c in f] for f in CUBE]; nv += 8
    N = len(P); V = np.stack(V, 1).reshape(-1, 3)  # seat-major: seat i owns vertices i*nv .. i*nv+nv-1
    F = np.array(F); FF = (F[None, :, :] + (np.arange(N) * nv)[:, None, None]).reshape(-1, 4)
    me = bpy.data.meshes.new('seats'); me.vertices.add(len(V)); me.vertices.foreach_set('co', V.ravel())
    me.loops.add(FF.size); me.loops.foreach_set('vertex_index', FF.ravel())
    me.polygons.add(len(FF)); me.polygons.foreach_set('loop_start', np.arange(0, FF.size, 4))
    for m in names: me.materials.append(mat(m))
    # backrest boxes wear <colour>_back (0.86 of the seat colour, as the painted seat tile had); every downward face
    # (pan and back undersides) wears <colour>_under, the shadow under a seat (photo s02: gaps 0.6 of the seat colour),
    # baked in so each seat and row reads apart from below whatever the light
    for m in names: me.materials.append(mat(m + '_back'))
    for m in names: me.materials.append(mat(m + '_under'))
    fi = np.tile(np.repeat(np.arange(len(SEATBOX)), 6), (N, 1)); fc = np.tile(np.arange(6), (N, len(SEATBOX)))
    mif = np.repeat(mi, len(F)).reshape(N, -1)
    mif = np.where(fc == 0, mif + 2 * len(names), np.where(fi == 1, mif + len(names), mif))
    me.polygons.foreach_set('material_index', mif.ravel())
    me.update(); me.validate()
    import bmesh
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new('seats', me); (col or bpy.context.scene.collection).objects.link(ob)
    print('seats3d', N, 'seats', len(FF), 'faces')


# (j3) Photo R2, the Ponsford's front close up at its own scale (43.5 px/m at L3): two box storeys, not one. Under L3's
# lip a dark band (where the red ribbon goes), the glazed boxes (a dark transom, dark glass framed about every 4.6 m, a
# pale balustrade), their pale floor slab, then an open recess under them: a dark soffit sloping up inwards, a back wall
# with lit windows about 6 m in, concrete columns. Under L2's dark front band a second, lower recess over L1's back rows:
# near black, lit doors at its back, dark columns. On the front plane, metres above L2's back (z2) at the full profile
# (7.0 m from z2 to the ribbon): the soffit's back 2.9, its front 3.76, the slab's top 4.56; D the recess's depth.
BOX = dict(D=6.0, wall=2.9, soffit=3.76, slab=4.56, H=7.0, D2=3.5)
BOX_COLS = (236.54, 243.65)  # R2's columns under the SW screen (x 1005, 1620); along the Ponsford they stand at L3's aisles
BOX_FIT = ('box_glass', 'box_slab', 'recess_wall', 'void_back', 'void_back_t', 'walk_dark', 'oly_suite')  # painted to fit their band exactly (v 0-1)
# (b2r2, 13 Dec) photo R2's box level as R2 shows it, not a repeat: the back wall's run (cream wall, doors, a lit glass
# run, dark glass boxes) and the slab's signs at R2's own places and widths (paint5.py). Those two long tiles take u from
# one radius (u = bearing in radians x R), so they run on unbroken across the 0.5 deg strips (each strip's own radius
# jumped their pattern up to ~0.4 m at every seam). Bearings from R2's display x by rays on the model (e5/raypt.py), +30 px:
# the model's box columns stand +28/+33 px right of R2's under the 196 mapping, and the wall goes with its columns.
BOX_U_R = {'recess_wall': 118.0, 'box_slab': 112.0, 'void_back_t': 100.0, 'walk_dark': 100.0}  # (j15 trial) void_back_t: one tile = the trial's span, u = b / 37.38
# the soffit's downlights (R2: warm round lamps lit in daylight, ~0.2 m across, about 0.8 m out from the back wall), at
# R2's own bearings (display x 910-2698), only those (b3); real lamps (box_lamp,
# emissive in GroundModels.gd), not paint
BOX_LAMPS = [237.18, 238.91, 240.69, 242.45, 244.12, 245.96, 247.74, 249.52, 251.14, 252.78, 254.4, 256.03, 257.54]
# (b3) R2's 13 only: no lit-lamp photo of b 259-303 (07, 2013, shows unlit fittings of another fit-out)


def box_lamps(mb, A, B):
    """(b2r2) the downlights in strip A-B's upper recess: an octagon 0.2 m across, 2 cm under the soffit, 0.8 m out from
    its back along the slope, both sides drawn"""
    sw = (B['b'] - A['b']) % 360
    for lb in BOX_LAMPS:
        da = (lb - A['b']) % 360
        if sw <= 0 or da >= sw: continue
        t = da / sw; PA, PB = box_path(A, 9), box_path(B, 9)
        bk = np.array(PA[2][:2]) * (1 - t) + np.array(PB[2][:2]) * t; fr = np.array(PA[3][:2]) * (1 - t) + np.array(PB[3][:2]) * t
        d = (fr - bk) / np.linalg.norm(fr - bk); c = bk + 0.8 * d  # (r, z) on the slope
        nrm = np.array([d[1], -d[0]])  # the slope's normal in (r, z), pointing down (soffit faces the floor)
        if nrm[1] > 0: nrm = -nrm
        c = c + 0.02 * nrm; ang = math.radians(lb); tg = np.array([math.cos(ang), -math.sin(ang), 0.0])
        rad = np.array([math.sin(ang), math.cos(ang), 0.0])  # pol(b, r) = (r sin b, r cos b)
        o = rad * c[0] + np.array([0, 0, c[1]]); sl = rad * d[0] + np.array([0, 0, d[1]])
        pts = [tuple(o + 0.1 * (math.cos(i * math.pi / 4) * tg + math.sin(i * math.pi / 4) * sl)) for i in range(8)]
        mb.face(pts, 'box_lamp'); mb.face(pts[::-1], 'box_lamp')


LAMP_WALL = (226.0, 235.37, 30.0)  # (C) the Warne lamp row's wall: b0, b1 (the stand's end at the slot), top z
LAMP_GLOBES = (228.86, 230.22, 231.58)  # (C) R2's three white lamps (photo x 252 / 376 / 499, y 911 / 918 / 924)
# each globe's own centre z: R2's lamp row falls 15 px over x 252-499 where a level row at z 29.10 (i9b) falls 4; i9b's
# centres after the zero were 7.5 px low / 0.5 low / 3.5 high (b3/globe_meas.py, ~42 px per m there)
LAMP_GLOBE_Z, LAMP_GLOBE_D = (29.28, 29.11, 29.02), 0.7
# (C, 43fdc94f 18:51) the wall's top is R2's MEASURED edge, not a level 30.0 (i9 stood +13 / +9 px high at x 440 / 560):
# R2's half-crossing at display x 150 / 200 / 320 / 440 / 560 / 600 is y 875.5 / 878.5 / 886 / 899 / 899.5 / 902.5; each
# cast (y + 3, the game's zero) onto the wall face (r 124.16) gives the bearings and heights below (b3/wallfit10.py). At
# x ~615-625 R2's wall steps down to a level edge at y 928 (x 630 and 700: z 29.15 / 29.20): the step at b 232.94
# (i12, 43fdc94f 20:48) refit from the soffit-to-wall half-crossing at every readable 5-px column x 225-480 (off the
# globes), R2 v the combined frame (b3/lampwall12.json): i11's knot at x 440 sat on R2's ~15 px dip (x 435-450) and held
# the wall 3-4 px low at x 395-430 / 455-475. Each column's height = i11's + (game - photo) / 40.4 px per m, a 3-column
# median; R2's spikes at x 305 / 310 / 445 (local features, -5..-8 px) left out. x 215-300 read the steel, not the wall.
# The i12 render showed the 3-column median still took R2's x 435-455 low read into knots b 230.82-231.05 (a 0.13 m notch
# in the wall top, b3/q12_wt450b.png); R2's own wall top runs smooth there at 1:4: those four knots are the line between
# their neighbours (b 230.767 29.832 to 231.102 29.812), and x 435-455 is named unreadable (R2's shade band, not its edge)
LAMP_WALL_B = (227.749, 228.292, 228.556, 228.61, 229.546, 229.602, 229.657, 229.712, 229.767, 229.823, 229.878, 229.933,
               229.989, 230.433, 230.489, 230.544, 230.6, 230.656, 230.711, 230.767, 230.823, 230.879, 230.934, 231.046,
               231.102, 231.158, 231.214, 231.27, 231.325, 231.381, 232.266, 232.714)
LAMP_WALL_Z = (29.977, 29.964, 29.941, 29.909, 29.909, 29.909, 29.897, 29.897, 29.898, 29.898, 29.87, 29.822, 29.822, 29.867,
               29.869, 29.867, 29.857, 29.832, 29.832, 29.832, 29.829, 29.825, 29.822, 29.815,
               29.812, 29.815, 29.817, 29.815, 29.811, 29.806, 29.808, 29.765)
LAMP_WALL_STEP, LAMP_WALL_LOW = 232.94, 29.18


def lamp_wall_top(b):
    return LAMP_WALL_LOW if b % 360 >= LAMP_WALL_STEP else float(np.interp(b % 360, LAMP_WALL_B, LAMP_WALL_Z))


def lamp_wall(mb, A, B):
    """(C, 43fdc94f 17:53) the Warne's back wall behind its top row, b 226-235.37: R2 shows a solid wall (luma 48-55,
    z 28.9-30.0 at r 124.2, x 200-560) where the game had the back wall's glass and the sw_soffit wall in one plane
    (they flickered). conc_grey from the top tread to z 30.0, 4 cm in front of both; the paint step comes after the
    light's 2x2 arm"""
    lo, hi, _ = LAMP_WALL
    if not (lo - 1e-6 <= A['b'] % 360 < hi - 1e-6): return
    ba, bb = A['b'] % 360, A['b'] % 360 + (B['b'] - A['b']) % 360
    ra, rb = A['S'][12][0] - 0.04, B['S'][12][0] - 0.04
    za, zb = A['S'][11][1], B['S'][11][1]
    cut = [ba] + [s for s in sorted((LAMP_WALL_STEP,) + LAMP_WALL_B) if ba + 1e-6 < s < bb - 1e-6] + [bb]  # (i12) a vertex at each knot
    at = lambda b: ((b - ba) / max(bb - ba, 1e-9))
    for b0, b1 in zip(cut, cut[1:]):
        t0, t1 = at(b0), at(b1); r0, r1 = ra + (rb - ra) * t0, ra + (rb - ra) * t1
        f0, f1 = za + (zb - za) * t0, za + (zb - za) * t1
        h0, h1 = lamp_wall_top(b0 + 1e-4), lamp_wall_top(b1 - 1e-4)
        if min(h0 - f0, h1 - f1) <= 0: continue
        q = [(*pol(b0, r0), f0), (*pol(b1, r1), f1), (*pol(b1, r1), h1), (*pol(b0, r0), h0)]
        # (i12) the texture runs on along the wall (u = metres round from LAMP_WALL's start): a narrow face left to mb's
        # default starts its own tile at its own edge, and the knots' 0.12 m faces striped the wall every ~5 px (i12 R2)
        tu, tv = TILE.get('conc_grey', (1, 1)); u0, u1 = [math.radians(b - lo) * 124.16 / tu for b in (b0, b1)]
        uv = [(u0, f0 / tv), (u1, f1 / tv), (u1, h1 / tv), (u0, h0 / tv)]
        mb.face(q, 'conc_grey', uv=uv); mb.face(q[::-1], 'conc_grey', uv=uv[::-1])


def lamp_globes(mb, secs):
    """(C) R2's three round white lamps on the lamp row's wall: 0.7 m globes (8 x 6 facets), emissive white (globe_lamp,
    GroundModels.gd), centre z 29.27, standing 0.05 m clear of the wall"""
    n = len(secs)
    for lb in LAMP_GLOBES:
        i = min(range(n), key=lambda j: (lb - secs[j]['b']) % 360); A = secs[i]; B = secs[(i + 1) % n]
        t = ((lb - A['b']) % 360) / max((B['b'] - A['b']) % 360, 1e-6)
        rw = A['S'][12][0] * (1 - t) + B['S'][12][0] * t - 0.04
        rc = rw - 0.05 - 0.5 * LAMP_GLOBE_D; R = 0.5 * LAMP_GLOBE_D
        c = np.array([*pol(lb, rc), LAMP_GLOBE_Z[LAMP_GLOBES.index(lb)]])
        V = [[c + R * np.array([math.sin(math.pi * i / 6) * math.cos(2 * math.pi * j / 8),
                                math.sin(math.pi * i / 6) * math.sin(2 * math.pi * j / 8), math.cos(math.pi * i / 6)])
              for j in range(8)] for i in range(7)]
        for i in range(6):
            for j in range(8):
                p = [tuple(V[i][j]), tuple(V[i + 1][j]), tuple(V[i + 1][(j + 1) % 8]), tuple(V[i][(j + 1) % 8])]
                if i == 0: p = [p[0], p[1], p[2]]
                elif i == 5: p = [p[0], p[1], p[3]]
                mb.face(p, 'globe_lamp'); mb.face(p[::-1], 'globe_lamp')


def box_path(X, k, lip=False):
    """(r, z, material) path that replaces strip k of section X with the box storeys' recesses (j3): k 9 the upper one
    (floor, back wall, soffit, slab, glass), k 5 the lower one (floor behind L1's back row, back wall, ceiling). Its
    depth scales with X['bx'], so it closes to a flat wall where the Ponsford ramps into the MCC. lip: the lip's
    underside point as a bank section's, for a plain section lofted against one (b2m: the blend's end at 256.5 has no
    end wall, so its neighbour 257.0 needs the same point count)"""
    S = X['S']; bx = X['bx']
    if k == 9 and X.get('ol'):  # (b2t B) the Olympic's (NE bank too): photo 10's one storey of glass box fronts, no recess
        P = [(S[8][0], S[8][1], None), (S[8][0], S[9][1], 'oly_suite')]
        if X.get('bank') or X.get('bankx') or lip: P.append((S[9][0], S[9][1], 'recess_soffit'))
        return P
    if k == 9:
        F, z2 = S[8][0], S[8][1]; zb_ = X.get('zbox', z2); s = (S[9][1] - zb_) / BOX['H']; dd = BOX['D'] * bx
        # (b4) where L2 sank (PON_L2_SINK) its floor goes down with it; the wall's top, soffit and slab stay put
        P = [(F, z2, None), (F + dd, z2, 'conc_grey'), (F + dd, zb_ + BOX['wall'] * s, 'recess_wall'),
             (F, zb_ + BOX['soffit'] * s, 'recess_soffit'), (F, zb_ + BOX['slab'] * s, 'box_slab'), (F, S[9][1], 'box_glass')]
        if X.get('bank') or X.get('bankx') or lip: P.append((S[9][0], S[9][1], 'recess_soffit'))  # (j15 bank) L3's lip out over the glass: its underside
        return P
    bx = max(bx, X.get('vx', 0.0))  # (j15 L1 span 2) the Olympic's walk where it has no box storey
    r4, z1, zc = S[4][0], S[4][1], S[5][1]; back = r4 + BOX['D2'] * bx; r3 = min(S[3][0], back)
    if X.get('wl'):  # (j15 L1 span 3) the Warne's: the trial's 2.0 m walk behind the top row, its back wall 3.0 m in
        # walk_dark (ORCH 20:35: every L1 span's; photo 05: dark, small lights), the ceiling down to L2a's lip
        back = S[3][0] + PON_VOID_WALK
        return [(S[3][0], z1, None), (back, z1, 'conc_grey'), (back, max(zc, z1 + PON_L1T_CEIL), 'walk_dark'), (r4, zc, 'void_ceil')]
    if (X.get('l12', 0) > 0 or X.get('ol')) and bx > 0:  # (b4) R2's L1 runs on under L2's deck, a walk behind it, the ceiling rising
        back = max(S[3][0] + PON_VOID_WALK * bx, back); r3 = min(S[3][0], back)  # (the join's ramp: never in front of the old back)
        if X.get('l1t'):  # (j15 trial) the back wall to 3.0 m over the walk, R2's slot back painted on it
            return [(r3, z1, None), (back, z1, 'conc_grey'), (back, max(zc, z1 + PON_L1T_CEIL), 'walk_dark'), (r4, zc, 'void_ceil')]
        return [(r3, z1, None), (back, z1, 'conc_grey'), (back, max(zc, PON_VOID_CEIL), 'void_back'), (r4, zc, 'void_ceil')]
    return [(r3, z1, None), (back, z1, 'conc_grey'), (back, zc, 'void_back'), (r4, zc, 'void_ceil')]


def box_faces(mb, A, B, k):
    """strip k between sections A and B as box_path's faces, u along the bowl and v up each band, as the tier faces"""
    lip = k == 9 and any(X.get('bank') or X.get('bankx') for X in (A, B))
    PA, PB = box_path(A, k, lip), box_path(B, k, lip); kk = math.pi / 180; sw = (B['b'] - A['b']) % 360
    for i in range(1, len(PA)):
        m = PA[i][2]; tu, tv = TILE.get(m, (1, 1)); rm = BOX_U_R.get(m, 0.5 * (PA[i - 1][0] + PA[i][0]))
        # (i12c, 43fdc94f 21:47 #1) u = bearing x the face's own radius, so one L1 row out (PON_L1_EXT 5 -> 4) pulled the
        # lower recess's back wall in 0.80 m and slid its doors and windows ~3.5 m along it (~90 px at R2, away from R2's
        # lit window at x 1120-1140): its u keeps the radius it had with 5 rows (i11d's places)
        if m == 'void_back': rm += (PON_VOID_U_EXT - PON_L1_EXT) * ROWPROF[('P', 3)][0] * A.get('l12', 0)
        ua = A['b'] * kk * rm / tu; ub = ua + sw * kk * rm / tu
        va = 1.0 if m in BOX_FIT else math.hypot(PA[i][0] - PA[i - 1][0], PA[i][1] - PA[i - 1][1]) / tv
        vb = 1.0 if m in BOX_FIT else math.hypot(PB[i][0] - PB[i - 1][0], PB[i][1] - PB[i - 1][1]) / tv
        p0 = (*pol(A['b'], PA[i - 1][0]), PA[i - 1][1]); p1 = (*pol(A['b'], PA[i][0]), PA[i][1])
        q0 = (*pol(B['b'], PB[i - 1][0]), PB[i - 1][1]); q1 = (*pol(B['b'], PB[i][0]), PB[i][1])
        mb.face([p0, q0, q1, p1], m, uv=[(ua, 0), (ub, 0), (ub, vb), (ua, va)])


def box_ends(mb, X):
    """the box storeys' recesses closed at a step where they end (a stair tower's bearing), seen from both sides"""
    for k in (5, 9):
        P = [p[:2] for p in box_path(X, k)][:6 if k == 9 else None]  # (j15 bank) the recess alone, not the lip's underside
        if len(P) < 3: continue  # (b2t) the Olympic's flat suite wall: nothing to close
        pts = [(*pol(X['b'], r), z) for r, z in P]; mb.face(pts, 'conc_grey'); mb.face(pts[::-1], 'conc_grey')


def box_cols(mb, A, B, cols):
    """(j3) R2's columns in both recesses at the given bearings: 0.75 m square concrete under the slab, near the front;
    dark ones at the lower recess's back"""
    sw = (B['b'] - A['b']) % 360
    for cb in cols:
        da = (cb - A['b']) % 360
        if sw <= 0 or da >= sw: continue
        t = da / sw; PA9, PB9, PA5, PB5 = box_path(A, 9), box_path(B, 9), box_path(A, 5), box_path(B, 5)
        L = lambda P, Q, i, c: P[i][c] * (1 - t) + Q[i][c] * t
        r = L(PA9, PB9, 0, 0) + 0.6; z0 = L(PA9, PB9, 0, 1); z1 = L(PA9, PB9, 3, 1) - 0.1
        mb.beam((*pol(cb, r), z0), (*pol(cb, r), z1), 0.75, 0.75, 'recess_col')
        r = L(PA5, PB5, 1, 0) - 0.5; z0 = L(PA5, PB5, 1, 1); z1 = L(PA5, PB5, 2, 1)
        mb.beam((*pol(cb, r), z0), (*pol(cb, r), z1), 0.6, 0.6, 'void_col')


TCOLS = []  # (k) each notch's (b0, b1, the height of L1's back): seats3d leaves none over L1 in it


def notches():
    """(k) R2: the left stair tower is one straight glazed column from L1's back to the roof, the stands either side
    stopping flat against it. So it stands on the housing's face plane the whole way up (screens_all draws it) and the
    tiers in front of it, L2 up, are cut away in its bearings: (b0, b1, the tower's front radius) per ground-reaching
    tower. Its edges cast back with the solved R2 camera (screens/k_edges.py, x 675 and 825 at four heights on the
    face plane) sit 0.3 deg right of the model's, the housing's left edge by the same amount: the camera's offset, so
    the model's bearings stand (its width 1.85 deg against the photo's 1.95)"""
    return [(T[0], T[1], tower_r(S, T)[0]) for S in D.get('screens', []) for T in S['towers']
            if T[2] <= 0 and abs(T[0] - SLOT['tower']) > 1e-6 and (NE_NOTCH or not 0 < T[0] < 180)]  # (k2) the SW tower's is the skewed slot (SLOT)


# (k2) Photo R2: the slot between the Shane Warne Stand and the Ponsford, in front of the SW stair tower, has straight
# edges in plan at every level (photo x 690 and 830; screens/k1_slot.py), not radial ones: the camera's 0.3 deg offset
# taken out, each edge from the tower's front corner (r 120.9) in to L2's lip. Everything of the bowl over L1's back
# (z > zc) between them is cut away (ClipMB); the stands' ends are their own cross-sections along each edge.
SLOT = dict(tower=233.75, L=((233.75, 120.9), (235.37, 100.0)), R=((235.6, 120.9), (236.98, 100.4)), rin=98.0,
            zc=1.4, floor_r=102.4, wsec=234.5, psec=236.3)
if PON_L1T_ON: SLOT['floor_r'] = 106.1  # (j15 trial) the slot's floor (z 1.4) from where L1's rows reach it: the trial's
# row 27 (rf 82.3-82.6 + 23.64), as j11's 102.4 was its rows'; at 102.4 it lay 0.14 m over five trial seats' pans


def _line_r(L, r):
    """the plan point on the straight line through L's two (bearing, radius) points at radius r"""
    p0, p1 = np.array(pol(*L[0])), np.array(pol(*L[1])); d = p1 - p0
    a, b, c = d @ d, 2 * p0 @ d, p0 @ p0 - r * r; t = (-b - math.sqrt(max(b * b - 4 * a * c, 0))) / (2 * a)
    if not (-0.5 < t < 2.0): t = (-b + math.sqrt(max(b * b - 4 * a * c, 0))) / (2 * a)
    return p0 + t * d


def slot_quad(rin=None, rout=None):
    """the slot's plan quad (xy, counter-clockwise): each edge line from rin to rout"""
    rin = SLOT['rin'] if rin is None else rin; rout = SLOT['L'][0][1] if rout is None else rout
    q = [_line_r(SLOT['L'], rin), _line_r(SLOT['R'], rin), _line_r(SLOT['R'], rout), _line_r(SLOT['L'], rout)]
    return [tuple(p) for p in q] if _area(q) > 0 else [tuple(p) for p in q[::-1]]


def slot_planes():
    """the slot prism as half-spaces (n, d), inside where n.p < d: the four plan edges (the tower's front pushed 0.2 m
    into the tower so nothing is left on its face) and z > zc"""
    q = slot_quad(rout=SLOT['L'][0][1] + 0.2); P = []
    for i in range(4):
        a, b = np.array(q[i]), np.array(q[(i + 1) % 4]); e = b - a; n = np.array([e[1], -e[0], 0.0]) / np.hypot(*e)
        P.append((n, float(n[:2] @ a)))  # counter-clockwise: outward normal on the right of a->b
    P.append((np.array([0, 0, -1.0]), -SLOT['zc']))
    return P


def in_slot(b, r, z, m=0.0):
    """is (b, r, z) inside the slot prism, grown by m metres in plan"""
    if z <= SLOT['zc']: return False
    p = np.array(pol(b, r)); q = slot_quad()
    for i in range(4):
        a, c = np.array(q[i]), np.array(q[(i + 1) % 4]); e = c - a
        if (e[0] * (p[1] - a[1]) - e[1] * (p[0] - a[0])) / np.hypot(*e) < -m: return False
    return True


class ClipMB(MB):
    """(k2) a mesh builder that cuts every face it is given out of a convex prism (half-spaces), keeping what lies
    outside; uv interpolated along the cut. raw() adds a face uncut (the slot's own walls and floor)"""
    def __init__(s, name, planes):
        MB.__init__(s, name); s.planes = planes; s.eps = 1e-4
        xy = np.array([np.array(pol(*SLOT['L'][0])), np.array(pol(*SLOT['R'][1])), *[np.array(p) for p in slot_quad()]])
        s.lo, s.hi = xy.min(0) - 1.0, xy.max(0) + 1.0

    def raw(s, pts, m, uv=None):
        MB.face(s, pts, m, uv)

    def face(s, pts, m, uv=None):
        P = np.array(pts, float)
        if P[:, 2].max() <= SLOT['zc'] or (P[:, :2].max(0) < s.lo).any() or (P[:, :2].min(0) > s.hi).any():
            return MB.face(s, pts, m, uv)
        U = np.array(uv, float) if uv is not None else None
        cur = (P, U)
        for n, d in s.planes:
            P_, U_ = cur; dist = P_ @ n - d
            if (dist >= -s.eps).all(): return MB.face(s, [tuple(p) for p in P_], m, None if U_ is None else [tuple(u) for u in U_])
            if (dist <= s.eps).all(): continue
            for keep_out in (True, False):
                out_p, out_u = [], []
                for i in range(len(P_)):
                    j = (i + 1) % len(P_); di, dj = dist[i], dist[j]
                    if (di >= 0) == keep_out or di == 0:
                        out_p.append(P_[i]); out_u.append(None if U_ is None else U_[i])
                    if (di > 0 and dj < 0) or (di < 0 and dj > 0):
                        t = di / (di - dj); out_p.append(P_[i] + t * (P_[j] - P_[i]))
                        out_u.append(None if U_ is None else U_[i] + t * (U_[j] - U_[i]))
                if keep_out:
                    if len(out_p) >= 3: MB.face(s, [tuple(p) for p in out_p], m, None if U_ is None else [tuple(u) for u in out_u])
                else:
                    cur = (np.array(out_p), None if U_ is None else np.array(out_u))
            if len(cur[0]) < 3: return
        # what is left lies inside the prism: cut away


def slot_walls(mb, secs):
    """(k2) the slot's own faces: each stand's end as its cross-section (the section at SLOT wsec / psec) laid along
    its edge line, from rin to the tower's front, over zc, seen from both sides; the slot's floor at zc from L1's back
    to the tower, and its riser down to L1's back"""
    rin, rout, zc = SLOT['rin'], SLOT['L'][0][1], SLOT['zc']
    for key, bs in (('L', SLOT['wsec']), ('R', SLOT['psec'])):
        s = min(secs, key=lambda A: abs((A['b'] - bs + 180) % 360 - 180))
        # (j16 fly faults, f12) each wall filled from zc to its stand's top: the outline laid as it is left the walks and
        # the void under L2 open, and the sky showed through them out of the hollow stand (r 106-111, z 8-16)
        for p in fill_wall(pon_outline(s) if s.get('l1t') else section_outline(s), rin, rout, zc):
            if abs(_area(p)) < 1e-3: continue
            pts = [(*_line_r(SLOT[key], r), z) for r, z in p]
            mb.raw(pts, 'conc_grey'); mb.raw(pts[::-1], 'conc_grey')
    q = slot_quad(rin=SLOT['floor_r'])
    mb.raw([(x, y, zc) for x, y in q], 'conc_grey')
    a, b = tuple(_line_r(SLOT['L'], SLOT['floor_r'])), tuple(_line_r(SLOT['R'], SLOT['floor_r'])); z1 = zc - 0.3
    mb.raw([(*a, z1), (*b, z1), (*b, zc), (*a, zc)], 'conc_grey'); mb.raw([(*a, zc), (*b, zc), (*b, z1), (*a, z1)], 'conc_grey')


def in_notch(b):
    """the tower's front radius if bearing b lies strictly inside a notch, else None"""
    for b0, b1, r0 in notches():
        if 1e-6 < (b - b0) % 360 < (b1 - b0) - 1e-6: return r0
    return None


def tower_columns(mb, secs):
    """(k) the seats left out of each notch: L2's and L3's, over L1's back (L2 overhangs L1's last rows)"""
    for b0, b1, _ in notches():
        ss = [A for A in secs if in_notch(A['b']) is not None]
        if ss: TCOLS.append((b0, b1, max(A['S'][3][1] for A in ss) + 1.0))


def tcol_out(b, r, z):
    """is a seat at (b, r, z) in a notch, over L1 (tower_columns), or (k2) in the SW tower's slot, half a seat in"""
    if in_slot(b, r, z, 0.3): return True
    for b0, b1, zl in TCOLS:
        if (b - b0) % 360 <= (b1 - b0) + 0.3 * 180 / math.pi / max(r, 1) and z > zl: return True
    return False


def bowl_all(col):
    STEP = D.get('step', 0.5); bs = np.arange(0, 360, STEP)
    # the top tier's back runs 8 m inside tier_back (the roof's outer line before the roof's back edge was measured
    # in from Google Earth, 7b343ff): the tiers were not remeasured, so moving the roof edge must not move them
    tb_ = periodic(D.get('tier_back', D['roof_outer']))
    fb = periodic(D['fence']); ri = periodic(D['roof_inner']); ro = periodic(D['roof_outer']); rh = periodic(D['roof_h'])
    MCC['R0'] = float(fb(333.0)[0])  # the MCC rails' one u radius (fence at the plate's centre)
    tiers = periodic(D['tiers']); mats = D['mats']; tw_ = periodic(D['roof_teal_w'])
    def matat(key, b):
        for b0, b1, m in mats[key]:
            if b0 <= b % 360 < b1: return m
        return mats[key][0][2]
    fp = np.full(len(bs), np.nan)
    for k in ('shane_warne', 'mcc', 'olympic', 'ponsford'):
        r = polar_of_poly(D['osm'][k], bs); fp = np.fmax(fp, r)
    secs = []
    for i, b in enumerate(bs):
        rf = fb(b)[0]; rin = ri(b)[0]; rout = ro(b)[0]; h = rh(b)[0] + lip(b); rtb = tb_(b)[0] - 8  # top tier's back row
        if in_mcc(b): rtb = max(rtb, rf + MCC['L4'][0] + mcc_l4grid()[0] * mcc_l4grid()[1])  # one back row (one grid)
        ww = warne_w(b)
        if ww > 0: rtb += ww * (warne_rtb(rf, rout) - rtb)
        d1, z1, d2, zb2, zt2, e2, z2, d3, zb3, zt3, zback, zfac = tiers(b)
        pcap = None
        l12 = pon_l12_w(b) if ww <= 0 else 0.0; zbox = z2  # (b4) item 4: R2's L1 and L2 (its weight)
        if l12 > 0:
            G1, R1 = ROWPROF[('P', 3)]; d1 += PON_L1_EXT * G1 * l12; z1 += PON_L1_EXT * R1 * l12
            z2 -= PON_L2_SINK * ROWPROF[('P', 7)][1] * l12
            # (b5) the overhang: L2's front (wall, lip, rows) PON_LIP_FWD toward the pitch along R2's own rays (down
            # PON_LIP_DZ, so R2's pixels hold): R2's L1 rows 20-21 under the lip read dark from the photo's diffuse sky
            # 1.1-1.3 rows (0.9-1.05 m) nearer the pitch than ours (fec7e660's probe on i4b, 15:31)
            d2 -= PON_LIP_FWD * l12; zb2 -= PON_LIP_DZ * l12; zt2 -= PON_LIP_DZ * l12
            zb2 -= (PON_LIP2_DZ - pon_lip_taper(b)) * l12; zt2 -= PON_TOP_DZ * l12  # (b5 round 2) the front block to R2; the rows keep (prof_fit lift)
            if pon_l1t(b):  # (j15 trial) R2's 32 rows from the fence walk (1e-4: prof_rows' whole rows); (b2p) 02's 26
                d1 = 1.5 + pon_l1t_n(b) * PON_L1T_PROF[0] + 1e-4; z1 = -4.2 + pon_l1t_n(b) * PON_L1T_PROF[1] + 1e-4
        ol = ww <= 0 and oly_l1t(b)
        if ol:  # (j15 L1 span 2) the Olympic's L1 as span 1's; L2's front block a lip OLY_LIP deep over the walk (R1)
            d1 = 1.5 + pon_l1t_n(b) * PON_L1T_PROF[0] + 1e-4; z1 = -4.2 + pon_l1t_n(b) * PON_L1T_PROF[1] + 1e-4
            zb2 = max(zb2, zt2 - OLY_LIP)
            dz_ = oly_l2_dz(b); z2 -= dz_; zt2 -= dz_; zb2 -= dz_  # (b2t A) L2 down as a block (zbox keeps the old)
        # (b2u) photo 10 (s2_pair_b2t_l): L2 and the glass storey run on level into the MCC; b2t dropped them only from the
        # Olympic's own sections (22.0), so the MCC join (16-21.5) ramped up to the old L2 and stepped 3 m down at 22. The
        # join's bowl side takes the same drop (its front wall's foot stays: a lip over L1 as before) and the suite; the
        # blend carries it into the MCC's end section
        oj = ww <= 0 and not ol and not in_mcc(b) and MCC['b1'] <= b % 360 < OLY_L1T[0] + 0.5
        if oj: dz_ = oly_l2_dz(b); zt2 -= dz_; z2 -= dz_; zb2 = min(zb2, zt2 - OLY_LIP)
        sw_short =ww <= 0 and SW_SHORT[0] < b % 360 <= SW_SHORT[1]  # (b3 seam) the stand's whole L3 under the short tower
        if sw_short: zback = 33.0
        if ww <= 0 and not in_mcc(b) and 245 <= b < 305 and abs(zback - 33.0) < 1e-6:
            # (s2) the Ponsford's L3 back up to R2's 35th row (it stopped ~5 rows short, 40-60 px under the parapet); over
            # the MCC's join the blend below carries it on to the MCC's (stopped at the join, it left a 1.9 m step at b299)
            G3, R3 = ROWPROF[('P', 11)]; rtb = rf + d3 - 0.4 + PON_L3_ROWS * G3; zback = pcap = zt3 + PON_L3_ROWS * R3
        fseg = facseg(b); zfac = fseg[2]
        fasc = matat('fascia', b) if 'fascia' in mats else 'tier_fascia'  # tier-front band per sector (white at the MCC)
        # the top tier's front its own: the MCC's white band ends at the aisle where that tier's green ends (mcg.json)
        fasc3 = matat('fascia3', b) if 'fascia3' in mats else fasc
        rfp = fp[i] if not np.isnan(fp[i]) else rout
        rfp = max(rfp, rf + d3 + 6)
        # (r, z, material-of-segment-from-previous-point)
        S = [(rf, -5.3, None), (rf, -4.2, 'fence'), (rf + 1.5, -4.2, 'conc_grey'), (rf + d1, z1, matat('t1', b)),
             (rf + d2, z1, 'conc_grey'), (rf + d2, zb2, 'tier_wall'), (rf + d2 - 0.4, zt2, fasc),
             (rf + e2, z2, matat('t2', b)), (rf + d3, z2, 'conc_grey'), (rf + d3, zb3, 'tier_wall'),
             (rf + d3 - 0.4, zt3, fasc3),(rtb, zback, matat('t3', b)), (rtb, max(zback, stand_top(b, h)), 'conc_grey'),
             (max(rtb, min(rfp, rout, screen_rb(b) - 0.3)), max(zback, stand_top(b, h)), cap_paint(b))]
        if oj: S[9] = (*S[9][:2], 'oly_suite')  # (b2u) the join's wall from L2's back floor up: the suite
        if in_mcc(b): S = mcc_profile(b, rf, rtb, matat) + S[12:]
        elif ww > 0:  # the Shane Warne Stand's four bands, blended point by point into the bowl's three at its ends
            # (r2) its fascias light-grey concrete (photo 07 rows 840-852 and 902-912), not the bowl's near-black band
            G = warne_profile(b, rf, rtb, matat, 'sw_fascia', 'sw_fascia3')
            S = [(p[0] + ww * (q[0] - p[0]), p[1] + ww * (q[1] - p[1]), q[2] if ww >= 0.5 else p[2])
                 for p, q in zip(S[:12], G)] + S[12:]
            # (p1) the wall over L3's back row up to the roof: the photo's dark gantry zone (07 rows 705-722), not the
            # bowl's pale concrete, which drew a white strip that hid the lamp row in front of it
            if ww >= 0.5: S[12] = (*S[12][:2], 'sw_soffit')
            # (b3) at the SW end the wall rises to the roof builder's lifted back soffit (R2: the dark wall 2.1-2.2 m
            # over the top row, its top the soffit/wall junction at display y 836), and the underside starts there
            wt3 = _pw(WARNE_L3WT, b, 1) - 4.2
            if ww >= 0.5 and wt3 > S[12][1]: S[12] = (S[12][0], wt3, S[12][2]); S[13] = (S[13][0], max(S[13][1], wt3), S[13][2])
            if war_l1t(b):  # (j15 L1 span 3) photo 05's 23 rows at the trial's going and rise, then (box_path k 5) the walk,
                # the back wall and the ceiling to L2a's lip, whose underside line (the recess point) stays where it was
                d1 = 1.5 + WAR_L1T_N * PON_L1T_PROF[0] + 1e-4; z1 = -4.2 + WAR_L1T_N * PON_L1T_PROF[1] + 1e-4
                S[3] = (rf + d1, z1, S[3][2]); S[4] = (S[5][0], z1, 'conc_grey')
                if war_race(b): S[3] = (rf + d1, -4.2 + 2e-3, S[3][2])  # (j15 L1 span 5) R2's race: the cut's floor
                # ((b2x) the seats' material kept: the race block lays the back rows over the pit with it)
        elif mcc_join(b, STEP)[0] > 0:  # the bowl's own materials; the MCC's are mapped along its rail
            mw, me = mcc_join(b, STEP); G = mcc_profile(me, rf, rtb, matat); Z = lambda h: h - 4.2
            # the recess band and the top tier's lip run on into the MCC's glazed storey and L3's lip (Earth: one
            # unbroken upper tier there), not up its recess wall to L4's front, which drew a dark wedge (s1a)
            G[8:11] = [(rf + MCC['glaze'][0], Z(MCC['L2back'][1]), 'conc_grey'),
                       (rf + MCC['glaze'][0], Z(MCC['glaze'][1]), 'tier_wall'), (rf + MCC['L3'][0], Z(MCC['L3'][2]), 'tier_fascia')]
            S = [(p[0] + mw * (q[0] - p[0]), p[1] + mw * (q[1] - p[1]), p[2]) for p, q in zip(S[:12], G)] + S[12:]
            if pcap is not None:  # (s2) L3's back no higher than the Ponsford's 35th row: ramped on to the MCC's 36.2 its
                # back rows' seats met the roof's rafters (b302, b304; a14aad1f's underside 40.74 at r134)
                S[11] = (S[11][0], min(S[11][1], pcap), S[11][2])
        # (j3) the box storeys where the tier rows raise L3's lip to R2's (mcg.json: 13.8 one storey, 17.2 two), fading
        # out over the MCC's join; their bands: L2's front and L3's ribbon both dark (R2: (47, 45, 50), (46, 45, 45))
        bx = 0.0 if in_mcc(b) or ww >= 0.5 else float(np.clip((zt3 - 13.8) / 3.4, 0, 1)) * (1 - mcc_join(b, STEP)[0])
        if bx >= 0.5: S[6] = (*S[6][:2], 'tier_band'); S[10] = (*S[10][:2], 'tier_ribbon')
        if ol:  # (b2t A + B) the glass box storey from L2's back floor up; the NE bank's L3 lip down onto the Olympic's line
            d3_ = max(0.0, zt3 - OLY_L3_LIP); S[9] = (S[9][0], S[9][1] - d3_, 'oly_suite'); S[10] = (S[10][0], S[10][1] - d3_, S[10][2])
        # (j3) under a screen the wall over L3's back row is the housing's dark frame (R2), not the bowl's pale concrete,
        # which drew a pale ledge under the face
        # (b1) and no higher than the face's foot (zf): at stand_top (z ~28.0) the wall stood 0.4 m in front of the face
        # and hid its lowest 1.7 m from R2's spot (rays: face from y 499 to 947, photo 494 to 1024; under the photo's face
        # a dark band ~50 px, then L3's back row at ~1075)
        if in_screen(b) and ww < 0.5 and not sw_short:
            # (b1d) and no higher than the fascia's foot (zf - 1.6): at r 120.5 it stood 0.13 m in front of the housing's
            # fascia (screens_all) and hid its vents
            zf_ = min(s_['zf'] for s_ in D['screens'] if s_['b0'] <= b % 360 <= s_['b1']) - 1.6
            # (b2) L3's back row under the screen no higher than 24.8: rays put the stand's top at z 25.0 (display y
            # 1072-1078 at b240-247, 1062-1066 at b238-240) v photo R2's seat top at 1077-1089 (~41 px/m there)
            # (b2r2) under the short tower (R2's right column, b 248.25+) the rows climb to its cream foot (display y 1016, its
            # front 2 m behind the stand's back on the measured facing): to 25.9, the sight line's height there
            # (b3 seam) the short tower's part is the stand's whole L3 now (sw_short); the rest at the 0.65 going, its back
            # in under the fascia (SW_UNDER_RB), the wall there up to the housing's raised underside
            if 200 < b % 360 < 300:
                S[11] = (max(S[11][0], SW_UNDER_RB), min(S[11][1], 24.8), S[11][2])  # the SW screen (R2's) only
                zf_ = SW_SCR_UNDER
            S[12] = (S[11][0], max(S[11][1], min(S[12][1], zf_)), 'scr_frame')
        bk = bank_of(b) if in_screen(b) and ww < 0.5 and not sw_short and bx > 0 else None
        if bk is not None:  # (j15 bank) L3's lip on the slab front, its 16 rows and the walk to the face (BANK)
            K = BANK[bk]; c_ = math.cos(math.radians(b - K['bc'])); r0_ = K['d0'] / c_; rw_ = K['face'] / c_ - BANK_WALL
            zt_ = S[10][1] + (BANK_N - PON_LIP0) * BANK_R
            S[9] = (r0_ + 0.4, S[9][1], S[9][2]); S[10] = (r0_, S[10][1], S[10][2])
            S[11] = (rw_, zt_, S[11][2]); S[12] = (rw_, max(zt_, K['foot']), 'scr_fascia')  # (ORCH 09:30 ruling 3) the
            # band of dark windows from the top row up to the screen's foot: the roof's fascia tile runs on down it (scr_fascia_uv)
        bkx = bank_blend(b) if bk is None and ww < 0.5 and bx > 0 else None
        if bkx is not None:  # (j15 bank, ORCH 09:30) beside the bank's end the stand's L3 front out to the bank's line,
            # blended to its own (BANK 'blend'); the lip's lean and the glass under it as the bank's; the rows prof_fit's
            # (j15 b2m, ORCH 12:05) the front on the bank's line until it reaches the stand's own lip (R2's one line), not
            # blended across: min, so at t 1 (the line past the lip) it is the stand's. Punt Road the same, mirrored
            K = BANK[bkx[0]]; rB_ = K['d0'] / math.cos(math.radians(b - K['bc'])); rP_ = S[10][0]; r10_ = min(rB_, rP_)
            S[9] = (r10_ + 0.4, S[9][1], S[9][2]); S[10] = (r10_, S[10][1], S[10][2])
            BANKX[round(b % 360, 4)] = (bkx[1], rB_, rP_)
        rn = in_notch(b)
        if rn is not None:  # (k) a tower's notch: L1, then its back floor on to the tower's front, nothing over it
            bx = 0.0; S = S[:4] + [(rn, S[3][1], 'conc_grey')] * (len(S) - 4)
        if os.environ.get('DBG_MCC') and in_mcc(b) and 303 < b % 360 < 333:
            print('DBG b %.2f rf %.2f rtb %.2f d %.2f zback %.2f stand_top %.2f L4 %.2f S11-14 %s' % (b, rf, rtb, rtb - rf, zback, stand_top(b, h), Z4 if (Z4 := mcc_l4top(b) - 4.2) else 0, [(round(p[0], 2), round(p[1], 2), p[2]) for p in S[11:15]]))
        ol = ol and rn is None  # (j15 L1 span 2) the Olympic's walk under L2 (box_path k 5 at weight vx without a box storey)
        wl = war_l1t(b) and rn is None  # (j15 L1 span 3) the Warne's walk under L2a's lip
        l1t_ = pon_l1t(b) and (bx > 0 or ol or wl)
        secs.append(dict(b=b, S=S, ww=ww, bx=bx, notch=rn, l12=l12, l1t=l1t_, l1n=pon_l1t_n(b) if l1t_ else 0, ol=ol, wl=wl, rc=wl and war_race(b), s3x=(rf + 1.5 + WAR_L1T_N * PON_L1T_PROF[0] + 1e-4, -4.2 + WAR_L1T_N * PON_L1T_PROF[1] + 1e-4, S[3][2]) if wl and war_race(b) else None,vx=1.0 if ol or wl else 0.0, zbox=zbox, bank=bk if rn is None else None, bankx=bkx[0] if bkx is not None and rn is None else None, ed=edge(b), dk=matat('deck', b) if 'deck' in mats else 'conc_light', rin=rin, rout=rout, h=h, rfp=rfp, zfac=zfac, tw=tw_(b)[0], fm=fseg[3], fs0=fseg[0], fend=fseg[4] if len(fseg) > 4 else fseg[3],
                         rf=rf, mcc=in_mcc(b), seat_mid=matat('t2', b), box=in_box(b) and ww > 0))
    mb = ClipMB('bowl', slot_planes())  # (k2) the SW tower's slot cut out of all of it
    n = len(secs); seatq = []
    for k in SEATK:  # rows per section from the tier depth averaged over +-5 deg, so the row count changes rarely
        # (k) a notch's collapsed tiers left out of the average
        dep = np.array([A['S'][k][0] - A['S'][k - 1][0] if A['notch'] is None else np.nan for A in secs]); w = int(round(5 / STEP))
        sm_ = np.array([np.nanmean(dep[[(i + d) % n for d in range(-w, w + 1)]]) for i in range(n)])
        for A, v in zip(secs, sm_): A.setdefault('nrow', {})[k] = max(1, int(round(v / ROW)))
    for A in secs:  # the MCC's L4 exactly its grid's rows (an average across the left end's step tore them, t45)
        if A['mcc']: A['nrow'][11] = mcc_l4grid()[0] + mcc_m(A['b'])
        for k in SEATK:  # (s2) a profiled tier: the rows its own profile fits (the aisle stairs climb the same rows)
            pf = row_prof(A['b'], k)
            if pf is not None: A['nrow'][k] = max(1, prof_fit(A['b'], k, *A['S'][k - 1][:2], *A['S'][k][:2], pf)[0])
    level_bays(secs, STEP)  # (16 Dec) each bay's rows level end to end
    if os.environ.get('MCG_SECS_DUMP'):  # measuring aid: every section's profile points, then stop
        import pickle
        with open(os.environ['MCG_SECS_DUMP'], 'wb') as fh:
            pickle.dump([dict(b=A['b'], S=[tuple(p[:2]) for p in A['S']], rf=A['rf'], ww=A['ww'], mcc=A['mcc'], notch=A['notch'],
                              box=A['box'], bx=A['bx'], l12=A['l12'], l1t=A['l1t'], nrow=dict(A['nrow'])) for A in secs], fh)
        raise SystemExit('secs dumped')
    ns = [A for A in secs if A['notch'] is None]  # (k) a notch's collapsed tiers would move every rail's pattern
    RL = {k: float(np.mean([A['S'][k][0] for A in ns])) for k in (6, 10)}  # each tier lip's mean radius (rail u)
    # the tier fronts (glass k 5, 9; band k 6, 10) take u from one radius per segment too: each strip's own radius made
    # the pale posts and band edges jump back and forth at every 0.5 deg strip
    RM = {k: float(np.mean([0.5 * (A['S'][k - 1][0] + A['S'][k][0]) for A in ns])) for k in (5, 6, 9, 10)}
    BCOLS = list(BOX_COLS) + [a for a in D['aisles']['t3'] if min(abs(a - c) for c in BOX_COLS) > 2]
    def ring(r, t):  # tile width nudged so a whole number of tiles goes round: no cut panel at 0/360 (inside the MCC)
        c = 2 * math.pi * r; return c / max(1, round(c / t))
    # the left end's steps in L4 split their strips as a roof step does: each side's own rows up to the bearing, an end
    # wall there (a strip lofted between 29 and 33 rows skewed every row, t45)
    NB = [e for b0, b1, _ in notches() for e in (b0, b1)]
    # (ORCH 20:45 geo #2 + #7, g3) the Ponsford meets the MCC at 305 as the Olympic does at 16 (its tiers 15.99 / 16.0): a
    # step, each its own shape up to it and an end wall there. Lofted from 304.5's Ponsford L3 (29 rows on one rake) into
    # 305.0's MCC (a short L3 under L4) the strip's rows skewed: a seatless wedge in the front rows, crumpled blocks
    NB += [MCC_PON_STEP]
    NB += [lv_cap(ab) for (_, ab) in LV_SPLIT]  # (16 Dec) the step down a split aisle's middle
    for A, Bs, cap in step_pairs(secs, [e for e, _ in MCC['left']] + list(WARNE_BOWL) + list(WARNE_BOX) + NB + ([PON_L1T[1], PON_L1T_N2[0], OLY_L1T[0], WAR_L1T[1], WAR_RACE[0]] if PON_L1T_ON else []) + [e for v in BANK.values() for e in v['hb'] if BANK_ON and v.get('on', True) and e != v.get('blend', (None,))[0]]):  # every zone's end (t55: the bank's at 317.1); (e2) the box's ends; (j15) the trial's; (j15 bank) the banks'
        if cap and (A['bx'] > 0) != (Bs['bx'] > 0): box_ends(mb, A if A['bx'] > 0 else Bs)
        if cap and A['ww'] != Bs['ww']:  # the Shane Warne Stand's end at a stair tower: one whole end wall, no rails
            rz_ = race_end(mb, A, Bs)  # (f19) the race's end at the bank: its wall, the end wall over the lip only
            warne_cap(mb, _s3r(A), _s3r(Bs), roof=abs(A['b'] - WARNE_BOWL[1]) > 1e-6, zmin=rz_); continue  # (k2) the slot's: no roof
        if cap and (A['notch'] is None) != (Bs['notch'] is None):  # (k) the stand's flat end at its tower's notch
            warne_cap(mb, A, Bs, roof=False); continue
        # (j16 f08/f09) the NE bank's start at the short tower (54.25): the Olympic's end over the bank's rows. pon_l1t_cap's
        # straight outlines left every Olympic row's notch open over the bank (sky between the row ends, p7_f09) and its
        # continue skipped the roof step's end walls; one whole end wall instead (fe below), less the tower's own side
        nb_ = cap and BANK_ON and abs(A['b'] % 360 - BANK['NE']['hb'][0]) < 1e-6 and A.get('bank') != Bs.get('bank')
        if cap and not nb_ and (A.get('l1t') != Bs.get('l1t') or A.get('l1n') != Bs.get('l1n')):  # (j15 trial) the trial section's end
            pon_l1t_cap(mb, A, Bs); continue  # wall; (b2p) and its row step at 272.75 (32 -> 26)
        if cap and not nb_ and A.get('bank') != Bs.get('bank'):  # (j15 bank) the bank's end wall, the same way
            pon_l1t_cap(mb, A, Bs); continue
        if cap and A.get('rc') != Bs.get('rc'):  # (j15 L1 span 5) R2's race's side; (f19) its wall race_wall's
            rz_ = race_end(mb, A, Bs); pon_l1t_cap(mb, _s3r(A), _s3r(Bs), zmin=rz_); continue
        if not cap and A.get('rc') and Bs.get('rc'):  # (j15 L1 span 5; b2x, 7ae6a9b2's R2 evidence) R2's race: a pit in
            # L1's front 17 rows, the back WAR_RACE_ROWS rows (and their seats) running on over it at their own heights
            nc_ = WAR_L1T_N - WAR_RACE_ROWS; G_, R_ = PON_L1T_PROF
            A2, B2 = dict(A, S=list(A['S'])), dict(Bs, S=list(Bs['S']))
            for Q_ in (A2, B2): Q_['S'][3] = (Q_['S'][3][0], Q_['S'][4][1], Q_['S'][3][2])  # L1's top, as the Warne's
            seat_steps(mb, A2, B2, 3, 't1', A['S'][3][2], seatq, skip=nc_, race=True)  # its first riser white (skip)
            ra_, rb_ = A['S'][2][0] + nc_ * G_, Bs['S'][2][0] + nc_ * G_  # the pit's back: row nc_'s riser line
            zl_ = -4.2 + nc_ * R_; zd_ = -4.2 + (1 - WAR_RACE_WHITE) * nc_ * R_
            fa_, fb_ = A['S'][2][0], Bs['S'][2][0]  # its floor, from the apron's back to the wall, on the turf
            mb.face([(*pol(A['b'], fa_), -4.2 + 2e-3), (*pol(Bs['b'], fb_), -4.2 + 2e-3), (*pol(Bs['b'], rb_), -4.2 + 2e-3),
                     (*pol(A['b'], ra_), -4.2 + 2e-3)], 'conc_grey')
            ua_ = A['b'] * math.pi / 180 * ra_ / 3.0; ub_ = Bs['b'] * math.pi / 180 * rb_ / 3.0
            for z0_, z1_, m_ in ((-4.2, zd_, 'race_door'), (zd_, zl_, 'paint_white')):  # R2: the shaded roller door, white over it
                f = [(*pol(A['b'], ra_ - 0.01), z0_), (*pol(Bs['b'], rb_ - 0.01), z0_), (*pol(Bs['b'], rb_ - 0.01), z1_), (*pol(A['b'], ra_ - 0.01), z1_)]
                uv_ = [(ua_, 0), (ub_, 0), (ub_, 1), (ua_, 1)]; mb.face(f, m_, uv=uv_); mb.face(f[::-1], m_, uv=uv_[::-1])
        nt = not cap and A['notch'] is not None and Bs['notch'] is not None
        # (j16 fly faults, f16) the Ponsford's end at the MCC (MCC_PON_STEP): one whole end wall (end_wall) for both
        # stands, less both roofs, instead of the tiers' differences, which left the stands' hollow insides open below L3
        # (the sky through the join at r 109.5 z 7.7)
        fe = cap and (abs(A['b'] % 360 - MCC_PON_STEP) < 1e-6 or nb_)
        if fe:
            so_, tw_ = (pon_outline, screen_end(A['b'])[0]) if nb_ else (section_outline, None)
            for p in end_wall(so_(A), so_(Bs)):
                pieces = [p]
                for Q in [step_sections(A)[1][0], step_sections(Bs)[1][0]] + (_tris(tw_) if tw_ else []): pieces = [x for q in pieces for x in _minus(q, Q)]
                for q in pieces:
                    pts = [(*pol(A['b'], r), z) for r, z in q]; mb.face(pts, 'conc_grey'); mb.face(pts[::-1], 'conc_grey')
        # (w4 f26) the MCC's end at the Olympic (the split cap, 15.80): one whole end wall for both stands from over the
        # L2 parapet up (end_wall; L2's split aisle below as it is), the MCC's side as mcc_extras builds it (L3, the lounge,
        # the bank), less both roofs. The tiers' cap faces between the two bowl outlines (the MCC's a recess wall at 105.6)
        # left L3's rows, the lounge and the bank ending raw against the Olympic's front (director 16 Dec: "?????")
        fo = cap and A['mcc'] and not Bs['mcc'] and not fe
        if fo:
            zc = A['S'][7][1] + END_PARAPET; nq_ = 0
            # dn 1e3: nothing of either side taken out (the union): the 0.6 m reach into the Olympic's front lip cut a slit
            # where the air under the lip met the MCC's L3 slab end (w4 f1: the slab's hollow seen through it); a wall
            # inside both stands is hidden and closes their hollow ends
            for p in end_wall(section_outline(Bs), mcc_end_outline(A), dn=1e3):
                pieces = [q for q in [_clip(p, (0.0, zc), (1.0, zc), True)] if len(q) >= 3 and abs(_area(q)) > 1e-4]
                for Q in (step_sections(A)[1][0], step_sections(Bs)[1][0]): pieces = [x for q in pieces for x in _minus(q, Q)]
                for q in pieces:  # mcc_white draws both sides: one face
                    mb.face([(*pol(A['b'], r), z) for r, z in q], 'mcc_white'); nq_ += 1
            # (lv cheek 2, ORCH 03:15) the MCC's upper tier overhanging the walkway behind its lower tier (its outline: up
            # the walkway's back wall, then back out to the tier's lip): an end plate from the walkway's floor to the
            # soffit and the lip. Open, the space under it read as a dark wedge at the stair's foot (fly-around f06)
            O_ = mcc_end_outline(A)
            for (r1_, z1_), (r2_, z2_), (r3_, z3_) in zip(O_, O_[1:], O_[2:]):
                if abs(r1_ - r2_) < 1e-6 and z2_ > z1_ + 0.5 and r3_ < r2_ - 0.5 and z3_ > z2_ and z1_ >= zc:
                    mb.face([(*pol(A['b'], r_), z_) for r_, z_ in ((r3_, z1_), (r2_, z1_), (r2_, z2_), (r3_, z3_))], 'mcc_white'); nq_ += 1
            print('MCC_OLY_END b %.2f quads %d  outline %s' % (A['b'], nq_, [(round(r, 2), round(z, 2)) for r, z in mcc_end_outline(A)]))
        # (j16 fly faults, f34) a top tier whose rows jump between two sections with no step between them (the SW bank's
        # 16 rows to the Ponsford L3's 36 at 248.5, beside the screen): the deeper side's whole end wall in its own plane
        # (end_wall). Its rows' ends were closed row by row only (prof_close), the hollow stand under them open to the sky
        if not cap and A['notch'] is None and Bs['notch'] is None and abs(A['nrow'].get(11, 0) - Bs['nrow'].get(11, 0)) >= 4                 and abs(A['S'][11][1] - Bs['S'][11][1]) > 2.0:  # (not a row count change under the same top: 298.5)
            D_, S_ = (A, Bs) if A['nrow'][11] > Bs['nrow'][11] else (Bs, A)
            rc_ = S_['S'][11][0]  # only behind the shallow side's top row: the rows in front run on across (the bank's 0-15)
            for q in end_wall(section_outline(D_), section_outline(S_)):
                q = _clip(q, (rc_, -100.0), (rc_, 100.0), False)
                if len(q) < 3 or abs(_area(q)) < 1e-4: continue
                pts = [(*pol(D_['b'], r), z) for r, z in q]; mb.face(pts, 'conc_grey'); mb.face(pts[::-1], 'conc_grey')
        # a strip in a drum's slot: no recess wall or fascia (k 9, 10), no L4 rail, L4's front rows cut (mcc_slot)
        sw = (Bs['b'] - A['b']) % 360
        slot = mcc_slot_of(A['b'] + 0.5 * sw) if A['mcc'] and Bs['mcc'] and not cap else None
        box = not cap and A['bx'] > 0 and Bs['bx'] > 0
        low = box or (not cap and A.get('ol') and Bs.get('ol'))  # (j15 L1 span 2) the Olympic's walk, box storey or not
        low = low or (not cap and A.get('wl') and Bs.get('wl'))  # (j15 L1 span 3) the Warne's
        if box and not (A.get('ol') or Bs.get('ol')): box_cols(mb, A, Bs, BCOLS); box_lamps(mb, A, Bs)  # (b2t) no recess on the Olympic
        for k in range(1, len(A['S'])):
            m = A['S'][k][2]
            if m == 'fascia_mcc' and abs(A['S'][k][0] - A['S'][k - 1][0]) > abs(A['S'][k][1] - A['S'][k - 1][1]):
                m = 'conc_grey'  # (16 Dec f16) the MCC end deck edge's sloping underside (b 300-310, faces down): the soffit's
                # concrete beside it, as his shot; the painted band read lime there under the stand lights
            if fe or (fo and k > 8): continue
            if nt and k > 4: continue  # (k) the notch's collapsed tiers
            if low and k == 4: continue  # (j3) L1's back rows run on under the lower recess, open to the field
            if k == 3 and not cap and A.get('rc') and Bs.get('rc'): continue  # (b2x) R2's race: its block above lays L1
            if (box and k == 9) or (low and k == 5):
                box_faces(mb, A, Bs, k); continue
            if cap and (k > 10 or (A['S'][k][:2] == Bs['S'][k][:2] and A['S'][k - 1][:2] == Bs['S'][k - 1][:2])):
                continue  # same either side of the step, or part of the upper stand (step_end_walls below)
            if slot is not None and k in (9, 10): continue
            if k in SEATK and not cap:  # stepped concrete rows; the seats themselves are real meshes (seats3d)
                seat_steps(mb, A, Bs, k, SEATK[k], m, seatq, skip=MCC_FEAT['slot'][2] if slot is not None and k == 11 else 0)
                continue
            p0 = (*pol(A['b'], A['S'][k - 1][0]), A['S'][k - 1][1]); p1 = (*pol(A['b'], A['S'][k][0]), A['S'][k][1])
            q0 = (*pol(Bs['b'], Bs['S'][k - 1][0]), Bs['S'][k - 1][1]); q1 = (*pol(Bs['b'], Bs['S'][k][0]), Bs['S'][k][1])
            # rake UVs: u = arc length along the tier (at the segment's mid radius), v = distance up the section,
            # so seat rows run along the bowl and climb the rake (planar xy UVs smeared them into a flat wall)
            tu, tv = TILE.get(m, (1, 1)); rm = 0.5 * (A['S'][k - 1][0] + A['S'][k][0]); kk = math.pi / 180
            L = math.hypot(A['S'][k][0] - A['S'][k - 1][0], A['S'][k][1] - A['S'][k - 1][1])
            if m.startswith('mcc_'): rm = MCC['R0'] + rm - A['rf']  # one radius along the MCC (as its rail): the
                # fence line's radius changes strip to strip, and u jumped at every seam (the concourse's shopfronts cut
                # up). Before the bowl's rings: the concourse's back is k 5, and the bowl's mean radius there put its
                # shopfronts 2-3 deg off their bearings (t11)
            elif k in RM: rm = RM[k]; tu = ring(rm, tu)
            ua = A['b'] * kk * rm / tu
            if cap:  # an end wall: both sides share a bearing, so run u along its own width (zero smeared one texel)
                ub = ua + 0.5 * (abs(Bs['S'][k - 1][0] - A['S'][k - 1][0]) + abs(Bs['S'][k][0] - A['S'][k][0])) / tu
            else:
                ub = ua + ((Bs['b'] - A['b']) % 360) * kk * rm / tu
            vt = 1.0 if m in ('fascia_mcc', 'tier_fascia', 'oly_suite') else L / tv  # tier front: the painted band fits it exactly
            # (its slant is 3.03 m on a 3 m tile: the overshoot wrapped the glass's dark foot onto the band's top)
            vq = vt if m in ('fascia_mcc', 'tier_fascia', 'oly_suite') else math.hypot(Bs['S'][k][0] - Bs['S'][k - 1][0],
                                                                         Bs['S'][k][1] - Bs['S'][k - 1][1]) / tv
            # (each side its own height: the concourse's back wall's top changes with bearing, mcc_ctop)
            if m == 'scr_fascia' and not cap:  # (j15 bank) the bank's back wall: the housing fascia's own windows
                mb.face([p0, q0, q1, p1], m, uv=[scr_fascia_uv(A['b'], A['S'][k - 1][0], p0[2]), scr_fascia_uv(Bs['b'], Bs['S'][k - 1][0], q0[2]),
                                                 scr_fascia_uv(Bs['b'], Bs['S'][k][0], q1[2]), scr_fascia_uv(A['b'], A['S'][k][0], p1[2])])
                continue
            mb.face([p0, q0, q1, p1], m, uv=[(ua, 0), (ub, 0), (ub, vq), (ua, vt)])
            if cap:  # the end wall is seen from both sides of the step
                mb.face([p1, q1, q0, p0], m, uv=[(ua, vt), (ub, vt), (ub, 0), (ua, 0)])
        # the black rail on each tier lip (both photos of the empty bowl), 1 m tall, 15 cm in front of the first row so
        # the aisle stairs (3 cm proud) stay behind it; also across a step where the stand's line jumps, or it has a
        # gap there. Without it the front row sits on a bare edge and reads as floating.
        # In both photos the front-row seat backs show just over its top. The MCC's own rail (panels, a badge each)
        # runs where its white band does; elsewhere an open post-and-rail (2015 photo).
        for k in (3, 6, 10):
            # (b5) k 3: R2's black balustrade at the concourse edge under L2's deck, 5 cm behind L1's back (walk side)
            if k == 3:
                if A.get('l12', 0) < 0.5 or Bs.get('l12', 0) < 0.5 or nt or cap: continue
                (la, za), (lb, zb) = A['S'][3][:2], Bs['S'][3][:2]; ra, rb = la + 0.05, lb + 0.05
                tw = ring(RL[6], TILE.get('tier_balus_po', (1.5, 1.28))[0]); ua = A['b'] * math.pi / 180 * RL[6] / tw
                ub = ua + ((Bs['b'] - A['b']) % 360) * math.pi / 180 * RL[6] / tw
                mb.face([(*pol(A['b'], ra), za), (*pol(Bs['b'], rb), zb), (*pol(Bs['b'], rb), zb + PON_BALUS_H),
                         (*pol(A['b'], ra), za + PON_BALUS_H)], 'tier_balus_po', uv=[(ua, 0), (ub, 0), (ub, 1), (ua, 1)])
                continue
            # L4's at the MCC stands on the white band's top edge (photo 01: rail straight onto the white): 15 cm out, the
            # coping under it showed from below as a green line along the band's top (t50, z_lend y 643)
            off = 0.04 if k == 10 and A['mcc'] else 0.15
            (la, za), (lb, zb) = A['S'][k][:2], Bs['S'][k][:2]; ra, rb = la - off, lb - off
            if cap and abs(ra - rb) < 0.01 and abs(za - zb) < 0.01: continue
            if nt: continue  # (k) no lip in a tower's notch
            if k == 6 and A['mcc']: continue  # the MCC's L2 rail is mcc_extras' (on the slab's coping, or the panel's)
            if k == 10 and slot is not None: continue
            # (t63e) nor on the strip right of a slot: the stair comes out there, over the pier, onto L4's aisle (photo 01
            # at x 1265-1300 y 375-395 the rail breaks; t63d ran it on across the stair's head, ptop_63d.png)
            if k == 10 and A['mcc'] and mcc_slot_of(A['b'] - 0.5 * sw) is not None: continue
            # (L4's front at the MCC: a low two-rail with posts 1.4 m apart, photo 01 over the drums; 0.57 m drew twice
            # its posts, t36, and the bank's 1 m panels stood twice its height, t38)
            rm_ = ('tier_rail_l4' if k == 10 and A['mcc'] else 'tier_rail_mcc') if A['S'][k][2] == 'fascia_mcc' or A['mcc'] else 'tier_rail'
            rh_ = TILE.get(rm_, (2.0, 1.0))[1] if rm_ == 'tier_rail_l4' else 1.0
            # (b3) photo R2: the Ponsford's L3 front one thin dark rail 0.27-0.31 m over the sign (display y 1324-1326 at
            # x 2300-2620), not the 1 m post-and-three-rail lattice; the Warne's L3 front its pale balustrade (the first
            # riser, sw_balus), no rail over it. The Olympic's: no photo, unchanged
            if k == 10 and rm_ == 'tier_rail' and row_prof(A['b'], 11, bank=False) is ROWPROF[('P', 11)]: rm_, rh_ = 'tier_rail_po', 0.30  # (j15 bank) the stand's own
            elif k == 10 and rm_ == 'tier_rail' and row_prof(A['b'], 11) is ROWPROF[('WR', 11)]: rm_ = None
            elif k == 6 and rm_ == 'tier_rail' and A.get('l12', 0) >= 0.5: rm_, rh_ = 'tier_rail_po', PON_L2_RAIL_H  # (b4) R2's thin L2 bar
            tw = ring(RL[k], TILE.get(rm_, (2.0, 1.0))[0])
            # u from one radius per lip (RL), not each strip's own: the strip-to-strip radius change made the pattern
            # jump at every strip (the MCC badges came in uneven pairs)
            ua = A['b'] * math.pi / 180 * RL[k] / tw
            # across a step the two ends share a bearing: run u along the step's own length, not zero (one smeared texel)
            ub = ua + (abs(rb - ra) if cap else ((Bs['b'] - A['b']) % 360) * math.pi / 180 * RL[k]) / tw
            # (w4 f23) L4's front rail breaks for the far-left stair (its aisle width and 5 cm each side), as it does at a
            # slot's stair: straightened, the stair runs to the lip, and from his f23 camera the rail lay across its foot
            # as a black bar
            cuts = None
            if rm_ == 'tier_rail_l4' and not cap:
                db = (Bs['b'] - A['b']) % 360; c_ = aisle_at(MCC_FEAT['l4aisle'][0], 't3', 0.5 * (ra + rb))
                h_ = math.degrees((L4AISLE_W / 2 + 0.05) / ra)
                f0, f1 = [(((c_ + sg_ * h_ - A['b'] + 180) % 360) - 180) / db for sg_ in (-1, 1)] if db > 0 else (2, 2)
                if f0 < 1 and f1 > 0: cuts = [(0.0, max(0.0, f0)), (min(1.0, f1), 1.0)]
            if rm_ is not None and cuts is None:
                mb.face([(*pol(A['b'], ra), za), (*pol(Bs['b'], rb), zb), (*pol(Bs['b'], rb), zb + rh_), (*pol(A['b'], ra), za + rh_)],
                        rm_, uv=[(ua, 0), (ub, 0), (ub, 1), (ua, 1)])
            elif rm_ is not None:
                for fa_, fb_ in cuts:
                    if fb_ - fa_ < 1e-3: continue
                    b0_, b1_ = A['b'] + fa_ * db, A['b'] + fb_ * db
                    r0_, r1_, z0_, z1_ = ra + fa_ * (rb - ra), ra + fb_ * (rb - ra), za + fa_ * (zb - za), za + fb_ * (zb - za)
                    u0_, u1_ = ua + fa_ * (ub - ua), ua + fb_ * (ub - ua)
                    mb.face([(*pol(b0_, r0_), z0_), (*pol(b1_, r1_), z1_), (*pol(b1_, r1_), z1_ + rh_), (*pol(b0_, r0_), z0_ + rh_)],
                            rm_, uv=[(u0_, 0), (u1_, 0), (u1_, 1), (u0_, 1)])
            # the coping the rail stands on: closes the 15 cm from the band's top edge out to the rail (else it hovered)
            # One face, wound to face up: conc_light draws both sides, so a second reversed copy z-fought it. None across
            # a step: there both ends share a bearing and the strip folds flat to nothing.
            if cap: continue
            cp = [(*pol(A['b'], ra), za), (*pol(Bs['b'], rb), zb), (*pol(Bs['b'], lb), zb), (*pol(A['b'], la), za)]
            ctu, ctv = TILE.get('conc_light', (6.0, 6.0)); cua = A['b'] * math.pi / 180 * RL[k] / ctu
            cub = cua + ((Bs['b'] - A['b']) % 360) * math.pi / 180 * RL[k] / ctu
            cuv = [(cua, 0), (cub, 0), (cub, 0.15 / ctv), (cua, 0.15 / ctv)]
            nz = (cp[1][0] - cp[0][0]) * (cp[3][1] - cp[0][1]) - (cp[1][1] - cp[0][1]) * (cp[3][0] - cp[0][0])
            # the MCC's white: conc_light read as green slivers at its lips' seat feet and a yellow-green edge on the
            # white wall's top (t45, t46)
            cm = 'mcc_white' if A['mcc'] else 'conc_light'
            if nz > 0: mb.face(cp, cm, uv=cuv)
            else: mb.face(cp[::-1], cm, uv=cuv[::-1])
        if cap:
            step_end_walls(mb, A, Bs, bowl=not (fe or fo))
            if not fo and any(abs(A['b'] - lv_cap(ab_)) < 1e-6 for (_, ab_) in LV_SPLIT): lv_cap_rails(mb, A, Bs)
            continue
        if A['mcc'] and Bs['mcc']: mcc_extras(mb, A, Bs, seatq)
        if A['ww'] >= 1 and Bs['ww'] >= 1: warne_extras(mb, A, Bs, seatq)
        if A['ww'] > 0: warne_box(mb, A, Bs)
        lamp_wall(mb, A, Bs)
        if slot is not None:
            mcc_slot(mb, A, Bs, slot, mcc_slot_of(A['b'] - 0.5 * sw) != slot, mcc_slot_of(Bs['b'] + 0.5 * sw) != slot)
        # upper back wall: deck up to the roof's outer fascia, set 1.5 m in from the roof edge
        # (C, 43fdc94f 19:20) where it falls back onto the stand's own back wall (S[12]) it stood COPLANAR with it
        # (bowl_slice11: glass and sw_soffit both hit at 148.24 m on one ray; Godot drew one, Cycles the other): 4 cm
        # behind it, as the lamp wall. The MCC keeps its place (t66d)
        sb = lambda X: X['S'][12][0] + (0.0 if in_mcc(X['b']) else 0.04)
        wa = max(min(A['rfp'], A['rout']) - 1.5, sb(A)); wb = max(min(Bs['rfp'], Bs['rout']) - 1.5, sb(Bs))
        wa = backr(A['b'], wa); wb = backr(Bs['b'], wb)  # set-back stand wall (north gate terrace)
        fz = A['zfac']
        for za, zb, m in back_bands(A['b'], fz, stand_top(A['b'], A['h'])):
            mb.face([(*pol(A['b'], wa), za), (*pol(A['b'], wa), zb), (*pol(Bs['b'], wb), zb), (*pol(Bs['b'], wb), za)], m)
        # (j16 fly faults, f34) top rows over the back wall's top (the SW bank's blend under the screen's housing: rows 16+
        # to z 35.2 over its 26.8): the wall on up to the top row's back, in its band's own glass. Open, the sky showed
        # through the stand's hollow inside behind the rows (f34: r 136.3-136.9 z 27-34 at 248.5-249.2)
        ta_ = stand_top(A['b'], A['h']); ya_, yb_ = A['S'][11][1], Bs['S'][11][1]
        if not cap and A.get('bankx') and Bs.get('bankx') and min(ya_, yb_) > ta_ + 0.05:  # (only the blend: the MCC and Warne have their own backs)
            bb_ = back_bands(A['b'], fz, ta_); bm_ = bb_[-1][2] if bb_ else 'backglass'
            q = [(*pol(A['b'], wa), ta_), (*pol(A['b'], wa), ya_), (*pol(Bs['b'], wb), yb_), (*pol(Bs['b'], wb), ta_)]
            mb.face(q, bm_); mb.face(q[::-1], bm_)
        if A['mcc'] and (MCC_ROOF_NORTH or (mcc_shaft(A['b']) and mcc_shaft(Bs['b']))):  # the clear strip from the wall's top to the underside (one roof: the MCC's whole length)
            zu = lambda s, r: s['h'] - s['ed'][1] + (r - s['rout']) * (s['ed'][1] - fi(s['b'])) / (s['rin'] - s['rout'])
            q = [(*pol(A['b'], wa), stand_top(A['b'], A['h'])), (*pol(A['b'], wa), zu(A, wa)),
                 (*pol(Bs['b'], wb), zu(Bs, wb)), (*pol(Bs['b'], wb), stand_top(Bs['b'], Bs['h']))]
            mb.face(q, 'backglass'); mb.face(q[::-1], 'backglass')
        # radial step between neighbouring footprint radii shows as a wall (handled by the quad above)
    tower_columns(mb, secs)
    lamp_globes(mb, secs)
    # (k2) the roof's end at the SW tower (the bowl no longer steps there), the slot's own walls and floor
    X = next(A for A in secs if 0 <= (WARNE_ENDS[1] - A['b']) % 360 < STEP)
    warne_cap(mb, dict(X, b=WARNE_ENDS[1]), dict(X, b=WARNE_ENDS[1]), bowl=False)
    slot_walls(mb, secs)
    facade_all(mb, secs, fb, ri, ro, rh, tiers, matat)
    mcc_features(mb, fb)
    mcc_canopy(mb, fb)
    # aisle stairs: a radial strip per aisle on each tier at the bearings read off the photos (mcg.json aisles),
    # lifted 3 cm off the seats; dark concrete through navy seats, pale through grey and MCC green (photos).
    # Top tier: each aisle has a short cross landing at z ~20.7 (the "+" in every far-side photo).
    AW = D.get('aisle_w', 1.2); TU, TV = TILE.get('aisle_dark', (1.2, 3.2))
    def lift(r, z, ra, za, rb, zb, h=0.03):
        L = math.hypot(rb - ra, zb - za); return r - h * (zb - za) / L, z + h * (rb - ra) / L
    g0, g1 = D.get('gangway_t3', (20.4, 21.2)); GW = D.get('gangway_w', 3.6)
    def rk(b, k=10, c=0):  # a section line's radius (c 1: height) at bearing b, between the two sections either side
        f = (b % 360) / STEP; A = secs[int(f) % n]; B_ = secs[(int(f) + 1) % n]; t = f - int(f)
        return A['S'][k][c] * (1 - t) + B_['S'][k][c] * t
    for ab in D.get('aisles', {}).get('t3', []):  # (b3) AISLE_SQ: each Ponsford/Olympic L3 aisle's line (R2's or square)
        if not pon_portal(ab) or in_notch(ab) is not None: continue
        rl = rk(ab); sq = any(abs(ab - x) < 0.05 for x in PON_AISLE_R2)
        # square only where the front is smooth: its turn over +-1 and +-3 deg within 0.05 and under 0.2 (11 deg). At the
        # stand's ends it bends (237.4 by the slot: 0.102 v 0.738; 301.0 at the Olympic/MCC join: -0.44), and those two,
        # in no photo, stay radial (a named choice)
        t1_, t3_ = [(rk(ab + d) - rk(ab - d)) / math.radians(2 * d) / rl for d in (1, 3)]
        if not sq and (abs(t1_ - t3_) > 0.05 or abs(t1_) > 0.2): continue
        AISLE_SQ[('t3', round(float(ab), 2))] = (PON_AISLE_T if sq else float(t1_), rl)
    print('(b3) L3 aisles square:', {k[1]: (round(v[0], 3), round(v[1], 2)) for k, v in AISLE_SQ.items()})
    # (C, 19:07) the LEAN: the fitted aisles on R2's lines; the rest CARRIED (no photo) with the nearest fitted aisle's
    # lean, each keeping its bearing at that aisle's rm: the Warne's L3 224.5, the Ponsford's L2 in 235.37-299. The
    # Ponsford's L3 keeps its b3 lines (R2's T 0.125 at 251.04 / 257.45, the front's square elsewhere)
    fit = {(tn, round(b0, 2)): (-math.radians(k) * rm, rm) for (tn, _), (b0, k, rm) in AISLE_FIT.items()}
    AISLE_SQ.update(fit)
    # (i11, 43fdc94f 19:46 B) a carried aisle takes a RULE + ONE constant, not a copied lean: the fence's normal off radial
    # (its slope over +-5 deg, ~2 of its 59 points) + C, C the mean (fit - fence normal) over the 5 fitted aisles (+1.30;
    # misses +0.25/-1.42/+0.28/+0.63/+0.25, leave-one-out under 1.8). Photo 07 sees only 224.5 and 238.2, where the rule
    # and the copied lean lie within 0.4 px of each other (b3/held07.py); 263-298.9 are in no photo. Past the fence's
    # widest bearing (~266) the rule turns the lean the other way (276: -3.4 deg; 298.9: -8.3)
    def fence_n(b, w=5.0):
        s = (float(_FB(b + w)[0]) - float(_FB(b - w)[0])) / math.radians(2 * w); return math.degrees(math.atan(s / float(_FB(b)[0])))
    FENCE_C = float(np.mean([math.degrees(math.atan(-math.radians(k) * rm)) - fence_n(b0) for (t_, a_), (b0, k, rm) in AISLE_FIT.items()
                             if t_ != 't1' and (t_, a_) != ('t2', 238.2)]))  # (i13) over the five L2/L3 fits it was set on: the L1 fits leave it as it was; (j15) and the slot-end stair's
    print('(i11) carried aisles: fence normal + C %.2f deg' % FENCE_C)
    for tn, lo, hi in (('t3', 222.0, 226.0), ('t2', 235.37, 299.0)):
        own = [(b_, v) for (t_, b_), v in fit.items() if t_ == tn]
        for ab in D['aisles'][tn]:
            if lo <= ab < hi and (tn, round(float(ab), 2)) not in AISLE_SQ:
                rl_ = min(own, key=lambda o: abs(o[0] - ab))[1][1]  # anchored at the nearest fitted aisle's rm, as before
                AISLE_SQ[(tn, round(float(ab), 2))] = (math.tan(math.radians(fence_n(ab) + FENCE_C)), rl_)
    print('(C) aisles on R2 lines (fit) and carried:', {k: (round(v[0], 3), round(v[1], 2)) for k, v in AISLE_SQ.items() if k[0] == 't2' or k[1] < 235.37})
    for tn, k1 in (('t1', 3), ('t2', 7), ('t3', 11)):
        for ab0, side in [(a_, s_) for a_ in D.get('aisles', {}).get(tn, []) for s_ in ((-1, 1) if (tn, round(float(a_), 2)) in LV_SPLIT else (0,))]:
            ab = ab0
            if k1 > 3 and in_notch(ab) is not None: continue  # (k) no L2 or L3 in a tower's notch
            # the stair's foot and head at its own bearing, between the two sections either side of it: taken from the
            # nearest section alone it sat a few cm off the lip's line and its foot poked through the tier rail
            f = (ab % 360) / STEP; A = secs[int(f) % n]; B_ = secs[(int(f) + 1) % n]; t = f - int(f)
            (ra, za), (rb, zb) = [tuple(A['S'][k][c] * (1 - t) + B_['S'][k][c] * t for c in (0, 1)) for k in (k1 - 1, k1)]
            A = A if t < 0.5 else B_
            OZ = None
            if side:  # (16 Dec) a split aisle (LV_SPLIT): this half-width flight on its own bay's rows (the section on its
                # side), its centre a quarter of the aisle off the line; OZ the other flight's rows
                fc = (lv_cap(ab0) % 360) / STEP; L_, R_ = secs[int(fc) % n], secs[(int(fc) + 1) % n]
                A, O_ = (L_, R_) if side < 0 else (R_, L_)
                rfa = secs[int(f) % n]['rf'] * (1 - t) + B_['rf'] * t
                (ra, za), (rb, zb) = [A['S'][k][:2] for k in (k1 - 1, k1)]  # (lv cheek, f07) its bay's rows as step_pairs
                # runs them on to the cap (its section's radius; the fence's at the aisle, rfa, put the 20.5 left flight
                # 7 cm behind its rows' dark risers)
                ab = ab0 + side * math.degrees(AW / 4 / ra); OZ = strip_rows(O_, k1)
            hb_ = A.get('hb', {}).get(k1, ab)  # (16 Dec) a levelled bay's rows: its middle's
            # the Shane Warne Stand's aisles are grey concrete steps (photo 04), not the bowl's white ones
            m = 'aisle_dark' if matat(tn, ab) in ('seat_navy', 'seat_slate') or warne_w(ab) >= 0.5 else 'aisle_light'
            # (s2) the Ponsford's and the Olympic's stairs pale concrete: their seats are R2's pink-grey now (the seat
            # files, E4), not the slate their material's name says; R2's L3 stair reads 1.24x its seats, aisle_dark 0.49x
            # (C, 43fdc94f 21:50 G2) held at main's choice (the stair by its seats' tier) until a sunlit fit: R2 is night
            if PAINT_R2 and warne_w(ab) < 0.5 and not in_mcc(ab) and (235.37 <= ab % 360 < 305 or 16 <= ab % 360 < 69): m = 'aisle_light'
            # (j15 item 7) STAIR_LIGHT_PO: the same stands' stairs pale on the daylight photos (ground 03/04)
            if STAIR_LIGHT_PO and warne_w(ab) < 0.5 and not in_mcc(ab) and (235.37 <= ab % 360 < 305 or 16 <= ab % 360 < 69): m = 'aisle_light'
            if STAIR_PO_TIER and m == 'aisle_light' and warne_w(ab) < 0.5 and not in_mcc(ab) and 235.37 <= ab % 360 < 305 and tn in ('t1', 't2'):
                m = {'t1': 'aisle_po1', 't2': 'aisle_po2'}[tn]
            # (j15 trial) the trial's L1 stairs: aisle_po1's tone with a dark line under every nosing (R2), to R2's doorway
            vom = tn == 't1' and warne_w(ab) < 0.5 and pon_l1t(ab)
            if vom: m = 'aisle_po1t'
            # (b1) the Warne's L3 stairs R2 shows (b227.5, 233.1) pale steps, as the Ponsford's (photo 04's grey ones
            # elsewhere untouched)
            if tn == 't3' and warne_w(ab) >= 0.5 and ab % 360 >= 226: m = 'aisle_light'
            pf = row_prof(hb_, k1)  # (s2) a profiled tier's stair climbs its rows' own steps
            lp0, lft = 0, 0.0
            if pf is not None: nr, dH, lp0, lft = prof_fit(hb_, k1, ra, za, rb, zb, pf); nr = max(1, nr); dV = prof_R(hb_, k1, pf, nr)
            else: nr = A['nrow'][k1]; dH, dV = (rb - ra) / nr, (zb - za) / nr
            # (j15 span 5) a Warne L1 stair in photo 05: PON_VOM's doorway box, its block the rows under the top two
            vw_ = tn == 't1' and warne_w(ab) >= 0.5 and WARNE_VOM['b'][0] <= ab % 360 < WARNE_VOM['b'][1]
            VV = dict(PON_VOM, jv=nr - WARNE_VOM['top'] - PON_VOM['rows_c']) if vw_ else PON_VOM; vom = vom or vw_
            # over a drum's slot its first rows are cut (mcc_slot): the stair starts on the first row left standing
            # (its steps over the cut rows floated over the drum as a beige box, t22)
            sk = MCC_FEAT['slot'][2] if tn == 't3' and mcc_slot_of(ab) is not None else 0
            # each step on its own row's tread (row_z): in the MCC the front row sits on the slab, a row lower than
            # the even rise put it, and on L4 lower still behind the upstand
            hi_ = pbt_hi(hb_, k1, za, rb, zb) if pf is ROWPROF[('PBT', 11)] else None  # (j15 b2j) a blend's own top rows
            RZ, st = ([pbt_z(za, j, dV, lp0, lft, hi_) for j in range(nr)], 0) if pf is not None else row_z_kept(hb_, k1, nr, za, zb, sk)
            if pf is ROWPROF[('P', 7)] and lft > 0: pon_row0(RZ, lft)  # (b5 round 2) the stair's first step with row 0
            lean = tn == 't3' and abs(ab - MCC_FEAT['l4aisle'][0]) < 0.01
            aw = L4AISLE_W if lean else WARNE_L3_AW if tn == 't3' and round(float(ab), 2) in WARNE_NORAIL else AW
            # (j15 b2j, ORCH 10:58 item 4) a bank stair's steps pale concrete in R2 and 07; ours already wore STAIR_LIGHT_PO's
            # aisle_light, but read as a dark strip: the bank's dark rows (tread_dark) showed under the first seat each side
            # of the stair (07: a dark notch at every row down its side). Its steps run on under those seats (the seats'
            # gap unchanged), so the concrete beside the stair is the stair's own pale steps, as the photos'
            if tn == 't3' and bank_of(ab) is not None: aw = BANK_STAIR_W
            if side: aw = AW / 2  # (16 Dec) a split aisle's flight
            sqa = (tn, round(float(ab), 2)) in AISLE_SQ
            def sh_(r):  # (b3) a square aisle's row front at its own bearing for radius r: the rows follow the front's
                # curve, so where the aisle reaches lower bearings they stand nearer (b 256.0: 0.14 m), and on the foot's
                # radius the stair's risers stood behind the stand's (rays at the 256.8 aisle, h 32.4: 129.03 v 128.97)
                if not sqa: return 0.0, 0.0
                a_ = aisle_at(ab, tn, r); return rk(a_, k1 - 1) - ra, rk(a_, k1 - 1, 1) - za
            # (t63) every MCC L4 aisle as the far-left one: one block a row read as tan zig-zag blocks (photo 01: white
            # stairs, nosing lines, x 1300-1575 y 180-386 at drum 1's head; game aisle_light (158, 184, 175) in shade)
            # (t64b) and on every MCC tier: photo 01's L3 stair is white steps beside a black rail (x 870-930 y 860-1000)
            three = lean or in_mcc(ab)
            jw_, _ = mcc_walk(ab, k1, nr)  # (t65c) L1's walkway rows: its floor, no stair or hoops on them
            if jw_ is not None and mcc_flight(ab) is not None: jw_ = (jw_, 4)  # nor on a walkway stair's rows
            elif jw_ is not None: jw_ = (jw_, 2)
            jc4 = (mcc_l4new(ab, mcc_v(ab, 'L4')[2], not mcc_v(ab, 'flat'))[1]
                   if tn == 't3' and in_mcc(ab) and mcc_l4w(ab) >= 1 else None)  # the measured L4's flat back: no steps
            for j in range(sk, nr):  # stepped stair over the stepped rows: riser + tread per row, 3 cm proud
                if jw_ is not None and jw_[0] <= j < jw_[0] + jw_[1]: continue
                if jc4 is not None and j > jc4: continue
                if vom and nr > VV['jv'] + VV['rows_c']:  # (16 Dec) a doorway stair: its well's and tunnel's rows
                    if VV['jv'] - VOM_WELL <= j < VV['jv'] + VOM_TUN: continue
                elif vom and VV['jv'] <= j < VV['jv'] + VV['rows_c']: continue  # (j15 trial) R2's doorway
                rj0 = pbt_r(j, ra, dH, hi_); dd = math.degrees(aw / 2 / rj0); r0 = rj0 - 0.03 + (st if j == 0 else 0); r1 = pbt_r(j + 1, ra, dH, hi_)
                z0, z1 = RZ[j][0], RZ[j][1] + 0.03; aj = aisle_at(ab, tn, pbt_r(j + 0.5, ra, dH, hi_))  # this row's bearing
                if sqa:  # (b3) on the rows' own front at this bearing
                    dr_, dz_ = sh_(pbt_r(j + 0.5, ra, dH, hi_)); r0, r1, z0, z1 = r0 + dr_, r1 + dr_, z0 + dz_, z1 + dz_
                    dd = math.degrees(aw / 2 / (r0 + 0.03))
                if three:  # (t61) L4's far-left aisle: three steps to each row, each sheared along the lean so the stair
                    # runs as one straight band: pale grey risers under a fine white nosing (photo 01 along the aisle at
                    # y 250-340: a nosing every 7.25 px against the seat rows' 21, so three a row, nosings (222, 232, 240)
                    # over risers (180, 194, 200); t60h's one block a row read as a sawtooth, t61's two a row as broad white
                    # bands 13.5 px apart, step1/lineprof.py). The first two stand on the row in front, the third's riser
                    # on the row's own front (behind the tier's riser they would hide)
                    g = (r1 - r0) / 3.0; hs = [z0 + (k + 1) * (z1 - z0) / 3.0 for k in range(3)]
                    # (t63) the stair's first row has no row in front to stand on: one riser from its foot (its first
                    # two steps hung past L4's front at the drums' heads, a grey stepped block, rayhit.py at x 1240 y 440)
                    for k in (range(3) if j > sk or lean else (2,)):
                        qa, qb, ha, hb = r0 - (2 - k) * g, r0 - (1 - k) * g, (hs[k - 1] if k and (j > sk or lean) else z0), hs[k]
                        ba_, bb_ = aisle_at(ab, tn, qa), aisle_at(ab, tn, qb)
                        da_, db_ = math.degrees(aw / 2 / qa), math.degrees(aw / 2 / qb)
                        mb.face([(*pol(ba_ - da_, qa), ha), (*pol(ba_ + da_, qa), ha), (*pol(ba_ + da_, qa), hb - 0.035),
                                 (*pol(ba_ - da_, qa), hb - 0.035)], 'mcc_step_m')
                        mb.face([(*pol(ba_ - da_, qa - 0.01), hb - 0.035), (*pol(ba_ + da_, qa - 0.01), hb - 0.035),
                                 (*pol(ba_ + da_, qa - 0.01), hb), (*pol(ba_ - da_, qa - 0.01), hb)], 'mcc_white')
                        mb.face([(*pol(ba_ - da_, qa), hb), (*pol(ba_ + da_, qa), hb), (*pol(bb_ + db_, qb), hb),
                                 (*pol(bb_ - db_, qb), hb)], 'mcc_step' if tn == 't3' else 'mcc_white')  # (t64c) L1's and
                        # L2's in deep shade: white, or the stair hardly showed between the hoops (Sonnet, t64b)
                        # (t62c) the photo's thin dark line down the stair's left edge, where the rows drop to it (photo 01
                        # at x 150-330, y 280-470; sonnet 2's item 8): the step's left 8 cm in shade
                        ea_, eb_ = math.degrees(0.08 / qa), math.degrees(0.08 / qb)
                        mb.face([(*pol(ba_ - da_, qa), hb + 0.003), (*pol(ba_ - da_ + ea_, qa), hb + 0.003),
                                 (*pol(bb_ - db_ + eb_, qb), hb + 0.003), (*pol(bb_ - db_, qb), hb + 0.003)], 'mcc_void')
                        for ea, eb in ((ba_ - da_, bb_ - db_), (ba_ + da_, bb_ + db_)):  # its sides, both ways (solid)
                            q = [(*pol(ea, qa), z0 - 0.3), (*pol(eb, qb), z0 - 0.3), (*pol(eb, qb), hb), (*pol(ea, qa), hb)]
                            mb.face(q, 'mcc_step_m'); mb.face(q[::-1], 'mcc_step_m')
                    if j == nr - 1:  # the top row's tread on to the back
                        ba_, bb_ = aisle_at(ab, tn, r0 + g), aisle_at(ab, tn, r1)
                        da_, db_ = math.degrees(aw / 2 / (r0 + g)), math.degrees(aw / 2 / r1)
                        mb.face([(*pol(ba_ - da_, r0 + g), z1), (*pol(ba_ + da_, r0 + g), z1), (*pol(bb_ + db_, r1), z1),
                                 (*pol(bb_ - db_, r1), z1)], 'mcc_step')
                    continue
                (v0r, v1r), (v0t, v1t) = ((0, 0.5), (0.5, 1.0)) if m == 'aisle_po1t' else ((0, 0.2), (0.2, 0.45))  # (j15 trial) riser / tread halves
                # (j15 b2k, ORCH 11:31) a bank stair's step fronts on the row's straight line (r = d / cos(b - bc)), not an
                # arc: at 244.3 (7.3 deg off the bank's bc) the row's dark riser stood up to 0.27 m proud of the stair's
                # on its left edge, 07's dark notch at every row (rays: tread_dark_riser at lateral -1.1 to -1.9 m)
                bkc_ = BANK[bank_of(ab)]['bc'] if tn == 't3' and bank_of(ab) is not None else None
                def er_(e, r):  # the step's front or back radius at its edge bearing e
                    return r if bkc_ is None else r * math.cos(math.radians(ab - bkc_)) / math.cos(math.radians(e - bkc_))
                eL, eR = aj - dd, aj + dd
                mb.face([(*pol(eL, er_(eL, r0)), z0), (*pol(eR, er_(eR, r0)), z0), (*pol(eR, er_(eR, r0)), z1), (*pol(eL, er_(eL, r0)), z1)], m,
                        uv=[(0, v0r), (AW / TU, v0r), (AW / TU, v1r), (0, v1r)])
                mb.face([(*pol(eL, er_(eL, r0)), z1), (*pol(eR, er_(eR, r0)), z1), (*pol(eR, er_(eR, r1)), z1), (*pol(eL, er_(eL, r1)), z1)], m,
                        uv=[(0, v0t), (AW / TU, v0t), (AW / TU, v1t), (0, v1t)])
                if aj != ab or side:  # a leaning aisle's step sits off the one below it: close its ends, as solid concrete steps
                    # (open, green slivers showed at each step's left end, t60e-f, step1/zg3.png); (16 Dec) a split aisle's
                    # flight: its sides down to the other flight's tread (the step down the aisle's middle)
                    zq_ = z0 if not side else min(z0, OZ[j][1] if j < len(OZ) else z0) - 0.03
                    for e, s in ((aj - dd, 1), (aj + dd, -1)):
                        q = [(*pol(e, er_(e, r0)), zq_), (*pol(e, er_(e, r1)), zq_), (*pol(e, er_(e, r1)), z1), (*pol(e, er_(e, r0)), z1)]
                        mb.face(q if s > 0 else q[::-1], m, uv=[(0, 0), (0.2, 0), (0.2, 0.2), (0, 0.2)])
                        mb.face(q[::-1] if s > 0 else q, m, uv=[(0, 0), (0.2, 0), (0.2, 0.2), (0, 0.2)])
            if side:  # (16 Dec) the split aisle's middle: a dark steel rail on the higher flight's inner edge, 0.9 m over its
                # nosings, on every row standing 0.15 m or more over the other flight's (no open edge without a rail)
                for j in range(sk, nr):
                    if j >= len(OZ) or RZ[j][1] - OZ[j][1] <= 0.15: continue
                    rA_, rB_ = pbt_r(j, ra, dH, hi_) + 0.05, pbt_r(j + 1, ra, dH, hi_) - 0.05
                    zA_ = RZ[j][1] + 0.03; zB_ = (RZ[j + 1][1] + 0.03) if j + 1 < nr else zA_
                    pA_, pB_ = [pol(ab - side * math.degrees((aw / 2 - 0.05) / r_), r_) for r_ in (rA_, rB_)]
                    mb.beam((*pA_, zA_ + 0.9), (*pB_, zB_ + 0.9), 0.04, 0.04, 'mcc_rail_k')
                    mb.beam((*pA_, zA_), (*pA_, zA_ + 0.9), 0.04, 0.04, 'mcc_rail_k')
            # (b2q) strictly more rows than the doorway's: at 26 rows (span 1, photo 02) the stair runs dark into the void
            # like the photo; b2q's >= put a white doorway panel there that the photo does not have
            if vom and nr > VV['jv'] + VV['rows_c']:  # (j15 trial) R2's doorway at the stair's end (PON_VOM)
                V = VV; jv = V['jv']; uv4 = [(0, 0), (1, 0), (1, 1), (0, 1)]
                def fr_(j):  # row j's front on the stair's line: radius, height offset, bearing
                    r = ra + j * dH; dr_, dz_ = sh_(r); return r + dr_, dz_, aisle_at(ab, tn, r)
                rh, dzh, ah = fr_(jv); rh -= 0.03; zl = RZ[jv - 1][1] + dzh  # the face; the landing (the last step's tread)
                rw, _, aw_ = fr_(jv + V['rows']); rc, _, ac_ = fr_(jv + V['rows_c']); rd = rh + V['depth']; ad_ = aisle_at(ab, tn, rd)
                def q4(s0, s1, r0, a0, r1, a1):  # plan quad s0..s1 m across the stair's line, radius r0 to r1
                    return [pol(a0 + math.degrees(s0 / r0), r0), pol(a0 + math.degrees(s1 / r0), r0),
                            pol(a1 + math.degrees(s1 / r1), r1), pol(a1 + math.degrees(s0 / r1), r1)]
                hw_, pw_, ww_ = V['w'] / 2, V['pw'] / 2, V['ww']
                # (16 Dec, ORCH 01:44 A) the sill under the opening at the landing's height, then the steps down inside the
                # tunnel (0.3 m going, its own rise) to F, 2.1 m under the lintel, and its floor on to the end; rows jv..jv+2
                # under a landing level with row jv+3's tread (the stair on from there over the tunnel)
                vh = VOM_HW; F = zl + V['h'] - 2.1; ns = max(1, int(round((zl - F) / 0.2))); rs_ = (zl - F) / ns
                rp = rh + VOM_PT; ap = aisle_at(ab, tn, rp); rt = rh + VOM_LEN; at_ = aisle_at(ab, tn, rt)
                def dbl(f, m_):
                    mb.face(f, m_); mb.face(f[::-1], m_)
                mb.face([(*p, zl + 0.03) for p in q4(-vh, vh, rh - 0.03, ah, rp, ap)], m)  # the sill, the stair's own
                for i in range(1, ns + 1):  # the steps down: riser (from the one above) and tread
                    r0_, r1_ = rp + (i - 1) * 0.3, rp + i * 0.3; a0_, a1_ = aisle_at(ab, tn, r0_), aisle_at(ab, tn, r1_)
                    zi = zl + 0.03 - i * rs_; e0 = q4(-vh, vh, r0_, a0_, r0_, a0_)
                    dbl([(*e0[0], zi), (*e0[1], zi), (*e0[1], zi + rs_), (*e0[0], zi + rs_)], 'tread_dark')
                    mb.face([(*p, zi) for p in q4(-vh, vh, r0_, a0_, r1_ if i < ns else rt, a1_ if i < ns else at_)], 'tread_dark')
                F = zl + 0.03 - ns * rs_
                # (16 Dec, ORCH 02:32) R2 looks in ~13 deg off the tunnel's line, so through the opening it meets the side
                # walls: walls and ceiling pale (vom_in) for VOM_LIT m (R2: a lit tan wall), the tunnel dark beyond
                rm = rh + VOM_LIT; am_ = aisle_at(ab, tn, rm)
                for (r0_, a0_, r1_, a1_, mt) in ((rh, ah, rm, am_, 'vom_in'), (rm, am_, rt, at_, 'vom_wing')):
                    for s_ in (-vh, vh):
                        p0, p1 = pol(a0_ + math.degrees(s_ / r0_), r0_), pol(a1_ + math.degrees(s_ / r1_), r1_)
                        dbl([(*p0, F - 0.05), (*p1, F - 0.05), (*p1, zl + V['h']), (*p0, zl + V['h'])], mt)
                    dbl([(*p, zl + V['h'] - 0.005) for p in q4(-vh, vh, r0_, a0_, r1_, a1_)], mt)  # its ceiling
                # (16 Dec lv4c, ORCH 03:00) its end: through the opening R2 and his cameras look along the tunnel to this wall
                # (lv4c calibration: lifts on the side walls showed only at the ceiling's edge), which no light reaches; R2 has a
                # lit tan wall there (117, 90, 66): its own material, vom_end, lit by GroundModels' MATERIAL_FIX
                pe = [pol(at_ + math.degrees(s_ / rt), rt) for s_ in (-vh, vh)]
                dbl([(*pe[0], F - 0.05), (*pe[1], F - 0.05), (*pe[1], zl + V['h']), (*pe[0], zl + V['h'])], 'vom_end')
                jl = jv + VOM_TUN; rl_, dzl, al_ = fr_(jl); zr = RZ[jl][1] + dzl  # row jv+3's tread
                dbl([(*p, zr) for p in q4(-vh, vh, rp, ap, rl_, al_)], m)  # the landing over the tunnel, the stair's own
                for j in range(jv, jl):  # its sides down to the rows either side
                    r0_, dz0, a0_ = fr_(j); r1_, _, a1_ = fr_(j + 1); r0_ = max(r0_, rp); a0_ = aisle_at(ab, tn, r0_)
                    for s_ in (-vh, vh):
                        p0, p1 = pol(a0_ + math.degrees(s_ / r0_), r0_), pol(a1_ + math.degrees(s_ / r1_), r1_)
                        dbl([(*p0, RZ[j][1] + dz0), (*p1, RZ[j][1] + dz0), (*p1, zr), (*p0, zr)], 'conc_light')
                # (ORCH 02:32) no dark walls either side (R2's photo: seats right up beside the box's white cheeks)
                rk_, _, ak_ = fr_(jv + 1)  # the box's white cheeks back to row jv+1's front, the lintel a VOM_PT slab
                for s0, s1 in ((-pw_, -hw_), (hw_, pw_)):
                    mb.prism(q4(s0, s1, rh, ah, rk_, ak_), zl - 0.05, zl + V['ht'], 'paint_white', top='tread_light')
                mb.prism(q4(-hw_, hw_, rh, ah, rp, ap), zl + V['h'], zl + V['ht'], 'paint_white', top='tread_light')  # and over it
                dh_ = math.degrees(hw_ / rh)  # the sign band over the doorway on the panel's face
                f = [(*pol(ah - dh_, rh - 0.01), zl + V['h']), (*pol(ah + dh_, rh - 0.01), zl + V['h']),
                     (*pol(ah + dh_, rh - 0.01), zl + V['h'] + V['sign']), (*pol(ah - dh_, rh - 0.01), zl + V['h'] + V['sign'])]
                mb.face(f, 'vom_sign', uv=uv4); mb.face(f[::-1], 'vom_sign', uv=uv4[::-1])
            # centre handrail: one straight steel bar 0.9 m over the stair nosings, broken at the t3 cross landing
            # (it was painted into the stair texture, where it wiggled from face to face)
            # (none in the MCC, photo 01: its lowered left end put rows in the band, and the walkway drew as lime sheets
            # over the seats, t44)
            g0, g1 = gband(D, ab)
            g0b, g1b = bank_g(ab, g0, g1)  # (j15 bank) a bank stair's landing on its rows
            g0b, g1b = g0b + bank_box(ab)[0] * BANK_R, g1b + bank_box(ab)[0] * BANK_R  # (j15 b2j) a row up with its box
            land = [j for j in range(nr) if tn == 't3' and not in_mcc(ab) and g0b - 0.3 <= RZ[j][1] <= g1b + 0.3]
            pp_ = tn == 't3' and pon_portal(ab) and bool(land)  # (b3) a Ponsford portal over this landing
            runs = [(sk, min(land) - 1), (max(land) + 2 + (PON_PORTAL['rows'] if pp_ else 0), nr)] if land else [(sk, nr)]
            if in_mcc(ab):  # none on the MCC's L1 and L2 (photo 01). On L4 a dark U grab rail on each row's seat end,
                # on the aisle's left side only, as the drum bank's (photo 01 at x 1270-1420: no centre rail). Over the
                # far-left bank none on the first 4 rows (t59: dark posts floating at x 95-140, y 485-560, where the photo
                # has the Coca-Cola wall, the stand end's job); above the wall's top (y 465) the photo's stair has them
                # at every row end, and without them the seat stalks by the aisle showed (t60c, step1/cg_hole.png)
                far = mcc_rel(ab) < mcc_rel(MCC['left'][0][0])
                # (t64b) on every tier now (Sonnet and sonnet 2, t63c: black hooped rails on every aisle; photo 01's L3
                # and L1 stairs have black rails, x 870-930 y 860-1000 and x 900-1050 y 1745-1790)
                for j in range(sk + (4 if far else 0), nr):
                    if jw_ is not None and jw_[0] <= j < jw_[0] + jw_[1]: continue
                    rr = ra + j * dH + (st if j == 0 else 0); z0 = RZ[j][1]
                    dl = math.degrees((aw / 2 + 0.04) / rr)  # (t61) one slim hoop, its feet on the row's tread edge
                    u0, u1 = [pol(aisle_at(ab, tn, rr + o) - dl, rr + o) for o in (0.08, 0.36)]
                    # 0.6 m: photo 01's L4 hoops ~18 px tall, t61's 0.85 m ~30 (pfar_61.png). (t62c) galvanised grey, as
                    # the photo's (step1/paisle_62b.png: thin grey hoops; steel_dark read as thick black ones); below L4
                    # black, as the photo's
                    # (t64c) L4's black and over the seat backs (photo 01 x 1250-1650 y 150-420: dark hoops standing
                    # clear of the seats; t64b's 0.6 m grey ones hid behind them). L1's and L2's slimmer and lower: the
                    # 0.6 m hoops read as black dotted chains down every aisle (Sonnet, t64b)
                    if tn == 't3': hoop(mb, u0, u1, z0, 0.9, w=0.018, m='mcc_rail_k')
                    else: hoop(mb, u0, u1, z0, 0.45, w=0.011, m='mcc_rail_k')
                runs = []
            if pp_: runs = []  # (b3) no centre rail on a Ponsford L3 stair (R2: plain steps, foot to top)
            if side: runs = []  # (16 Dec) a split aisle's flight: its rail on the step down its middle (above)
            # (i11, 43fdc94f 19:46 F) none on the Warne L3's two stairs in R2 either (display x ~50-110 and ~628-700, plain
            # nosed steps foot to top); the Warne's others keep theirs (no photo of them here)
            if tn == 't3' and round(float(ab), 2) in WARNE_NORAIL: runs = []
            # (j16 f11, ORCH 02:25) nor on the Warne's other L3 stairs: no photo shows one there (th_04's top tier: plain
            # grey stair lines) and the bar stood as a long thin dark diagonal across the rows from up the tier (f11)
            if tn == 't3' and warne_w(ab) >= 0.5: runs = []
            # (j16 f09) nor on the NE bank's first stair (54.7): the bank is the city end's copy, whose stairs are plain
            # steps foot to top (R2); unbroken by a landing now, its white bar ran as one long line across f09's rows
            if tn == 't3' and BANK_ON and bank_of(ab) == 'NE' and ab % 360 < BANK['NE']['bc']: runs = []
            # (i11 F) nor on the Ponsford's L2 stairs: the white line down each was this centre rail (steel_white, 5 cm at
            # 0.9 m); R2 (x 2110), 07 (x 2500-3008, y 850-980) and P02 (x 1000-1800, y 1975-2080) show plain steps
            # (i12c, 43fdc94f 21:47 #5) and the L1 stairs there by the same rule: R2's L1 stair (display x ~1570-1625) has
            # no white centre line; the game's drew one at x 1680-1720
            if tn in ('t1', 't2') and warne_w(ab) < 0.5 and 235.37 <= ab % 360 < 305: runs = []
            # (j15 L1 spans 3-4, ORCH 20:45) nor on the Warne's L1 stairs: photo 05 shows plain steps from each doorway to the
            # fence (x 1110-1420, y 1250-1350); the bar floated over the seats where the near seat backs hid the stair (g2_main_punt)
            if tn == 't1' and war_l1t(ab): runs = []
            # (j15 ORCH 21:45 1b) nor on the Warne's L2 stairs: photos 05 (x 1300-2700, y 1080-1130) and 07 show plain grey
            # steps; the 0.9 m bar stood up as a thin black diagonal over each aisle's top rows (span5_pair x 540-1320, y 490-520)
            if tn == 't2' and warne_w(ab) >= 0.5: runs = []
            for j0, j1 in runs:
                if j1 - j0 < 2: continue
                # (r2) the Shane Warne Stand's rails dark (photo 07: thin grey stair lines, no white bar)
                q0_, q1_ = pbt_r(j0, ra, dH, hi_), pbt_r(j1, ra, dH, hi_)  # (j15 b2j) on a blend's own top rows too
                (e0r, e0z), (e1r, e1z) = sh_(q0_), sh_(q1_)
                mb.beam((*pol(aisle_at(ab, tn, q0_), q0_ + e0r), pbt_r(j0, za, dV, hi_, 1) + 0.9 + e0z),
                        (*pol(aisle_at(ab, tn, q1_), q1_ + e1r), pbt_r(j1, za, dV, hi_, 1) + 0.9 + e1z), 0.05, 0.05,
                        'mcc_rail_k' if warne_w(ab) >= 0.5 else 'steel_white')
            if tn == 't3':  # cross landing: a flat walkway on the rows whose tread lies in the gangway band
                # plain concrete treads on the landing rows (the stair texture's nosings and rail showed as dark notches)
                dg = math.degrees(GW / 2 / ra); m = 'tread_dark' if m == 'aisle_dark' else 'tread_light'
                lsh_ = 0.0
                if side: dg = math.degrees(GW / 4 / ra); lsh_ = side * (dg - math.degrees(AW / 4 / ra))  # (16 Dec) its half
                sw = warne_w(ab) >= 0.5
                # (r2) dark landings: photo 07 has no pale cross at its L3 aisles; (b1d) but R2's two by the slot (moved
                # down with gband) are its pale stair's concrete: the dark tread drew a bar across the stair under each portal
                # (b2) and photo 06 (2022, newer than 07) shows the others pale too: every Warne L3 landing tread_light
                if sw: m = 'tread_light'
                for j in ([max(land)] if pp_ else land):  # (b3) at a Ponsford portal only its ledge (land_bot)
                    z1 = RZ[j][1]; r0 = pbt_r(j, ra, dH, hi_) - 0.02; r1 = pbt_r(j + 1, ra, dH, hi_); aj = aisle_at(ab, tn, 0.5 * (r0 + r1)) + lsh_
                    dr_, dz_ = sh_(0.5 * (r0 + r1)); r0, r1, z1 = r0 + dr_, r1 + dr_, z1 + dz_
                    if not side: mb.face([(*pol(aj - dg, r0), z1 + 0.04), (*pol(aj + dg, r0), z1 + 0.04), (*pol(aj + dg, r1), z1 + 0.04),
                             (*pol(aj - dg, r1), z1 + 0.04)], m)
                    else:  # (lv cheek, ORCH 02:48) a split aisle's landing half: its rows' risers across it the landing's pale
                        # concrete (its seats cleared, the dark risers read as black boxes down the aisle, f06/f07): this row's
                        # from its foot up to the landing and, over the top landing, the next row's up to its tread. Tread
                        # and risers on the rows' own front at each bearing (their bay's sections, not the aisle's fence
                        # radius: at 20.5 that stood 3 cm behind the rows' risers, which hid the pale ones)
                        cp_ = lv_cap(ab0)
                        def fr_(e):  # the tier's front (S[k1 - 1]) at bearing e on this half's own bay
                            e = min(e, cp_ - 1e-7) if side < 0 else max(e, cp_ + 1e-7)
                            f_ = (e % 360) / STEP; i_ = int(f_); t_ = f_ - i_; L2_, R2_ = secs[i_ % n], secs[(i_ + 1) % n]
                            if side < 0 and (R2_['b'] - cp_) % 360 < 180: t_ = 0.0  # its last strip runs on at its rows
                            if side > 0 and 0 < (cp_ - L2_['b']) % 360 < 180: t_ = 1.0
                            return L2_['S'][k1 - 1][0] * (1 - t_) + R2_['S'][k1 - 1][0] * t_
                        E_ = [aj - dg] + [x * STEP for x in range(int((aj - dg) / STEP) + 1, int((aj + dg) / STEP) + 1) if aj - dg < x * STEP < aj + dg] + [aj + dg]
                        oj_, oj1_ = pbt_r(j, ra, dH, hi_) - ra - 0.02, pbt_r(j + 1, ra, dH, hi_) - ra
                        for e0_, e1_ in zip(E_, E_[1:]):
                            f0_, f1_ = fr_(e0_), fr_(e1_)
                            mb.face([(*pol(e0_, f0_ + oj_), z1 + 0.04), (*pol(e1_, f1_ + oj_), z1 + 0.04), (*pol(e1_, f1_ + oj1_), z1 + 0.04),
                                     (*pol(e0_, f0_ + oj1_), z1 + 0.04)], m)
                            for jj, za_, zb_ in [(j, RZ[j][0] + dz_, z1 + 0.04)] + ([(j + 1, z1 + 0.04, RZ[j + 1][1] + dz_)] if j == max(land) and j + 1 < nr else []):
                                o_ = pbt_r(jj, ra, dH, hi_) - ra - 0.02
                                if zb_ - za_ > 0.01:
                                    _face_to(mb, [(*pol(e0_, f0_ + o_), za_), (*pol(e1_, f1_ + o_), za_), (*pol(e1_, f1_ + o_), zb_),
                                                  (*pol(e0_, f0_ + o_), zb_)], 'tread_light_riser', (*pol(0.5 * (e0_ + e1_), -1.0), 0))
                if pp_:  # (b3) the Ponsford's L3 mid portal (PON_PORTAL, R2's zoom): its seat gap's rows pale concrete
                    # steps, risers and treads (bare navy risers showed either side of the stair, Haiku's navy blocks)
                    PP = PON_PORTAL; jq = max(land); jt = min(nr, jq + 1 + PP['rows'])
                    # (b3 i3r2) the side steps are inside R2's side boxes now (below): not drawn
                    for j in []:  # side steps either side of the portal: R2's pale striped
                        # steps, so the stair's own concrete (aisle_light), each strip on the rows' front at its own
                        # bearing (one face across, the left side sat behind the stand's risers, its right 0.15 m proud)
                        rn0 = ra + j * dH; rn1 = ra + (j + 1) * dH; aj = aisle_at(ab, tn, rn0); a1 = aisle_at(ab, tn, rn1)
                        d0 = math.degrees(PP['gw'] / 2 / rn0); d1 = math.degrees(PP['gw'] / 2 / rn1); NSb = 10
                        for k_ in range(NSb):
                            fa, fb_ = k_ / NSb, (k_ + 1) / NSb; bm = aj - d0 + 2 * d0 * (fa + fb_) / 2
                            er = rk(bm, k1 - 1) - ra; ez = rk(bm, k1 - 1, 1) - za
                            r0, r1 = rn0 + er, rn1 + er; zr0, zr1 = RZ[j][0] + ez, RZ[j][1] + ez
                            ba0, bb0 = aj - d0 + 2 * d0 * fa, aj - d0 + 2 * d0 * fb_; ba1, bb1 = a1 - d1 + 2 * d1 * fa, a1 - d1 + 2 * d1 * fb_
                            mb.face([(*pol(ba0, r0 - 0.012), zr0), (*pol(bb0, r0 - 0.012), zr0), (*pol(bb0, r0 - 0.012), zr1 + 0.02),
                                     (*pol(ba0, r0 - 0.012), zr1 + 0.02)], 'aisle_light', uv=[(0, 0), (PP['gw'] / NSb / TU, 0), (PP['gw'] / NSb / TU, 0.2), (0, 0.2)])
                            if j != jq:
                                mb.face([(*pol(ba0, r0 - 0.012), zr1 + 0.02), (*pol(bb0, r0 - 0.012), zr1 + 0.02),
                                         (*pol(bb1, r1), zr1 + 0.02), (*pol(ba1, r1), zr1 + 0.02)], 'aisle_light',
                                        uv=[(0, 0.2), (PP['gw'] / NSb / TU, 0.2), (PP['gw'] / NSb / TU, 0.45), (0, 0.45)])
                    # the portal: a box on the stair's line from the ledge row's back, its floor the ledge's tread (R2's
                    # doorway foot, land_bot), its face a white panel over a dark doorway. No rail on it: the R2 camera
                    # looks up 10 deg, so b3i3c's "flat top" was its rail frame (posts + top bar 0.9 m over the lid)
                    # framing the stair behind; R2 has the plain stair straight over the lid
                    # (b3i3e: on the ledge's back the ledge's 0.65 m hid the doorway's lowest 20 px, rays at x 2130:
                    # door 1164-1190 v R2's 1161-1210; R2 has no ledge floor before the door) on the ledge row's front
                    rq0 = pbt_r(jq, ra, dH, hi_); rq1 = pbt_r(jt, ra, dH, hi_); zq0 = RZ[jq][1]
                    (dq0, dzq), (dq1, _) = sh_(rq0), sh_(rq1); rq0, rq1, zq0 = rq0 + dq0, rq1 + dq1, zq0 + dzq; zq1 = zq0 + PP['h'] + bank_box(ab)[1]
                    aq0, aq1 = aisle_at(ab, tn, rq0), aisle_at(ab, tn, rq1)
                    pq = [pol(a_ + s * math.degrees(PP['w'] / 2 / r_), r_) for a_, r_, s in ((aq0, rq0, -1), (aq0, rq0, 1), (aq1, rq1, 1), (aq1, rq1, -1))]
                    mb.prism(pq, zq0, zq1, 'sw_recess_lo', top='tread_light')
                    dl_ = math.degrees(PP['w'] / 2 / rq0)
                    f = [(*pol(aq0 - dl_, rq0 - 0.03), zq1 - PP['panel']), (*pol(aq0 + dl_, rq0 - 0.03), zq1 - PP['panel']),
                         (*pol(aq0 + dl_, rq0 - 0.03), zq1), (*pol(aq0 - dl_, rq0 - 0.03), zq1)]
                    # (j15 span 5, AGY via ORCH 19:58) a bank's box R2's way: a crisp white fascia (pon_fascia, 250) over
                    # the dark doorway, the wings seat-toned (pon_wing); paint_white rendered no paler than the wings
                    # (b2q r2g3: ~150 v ~165), the reverse of R2. Punt Road's copies the same (copied from the city end)
                    bk_ = bank_of(ab) is not None
                    if bk_: uvf = [(0, 0), (1, 0), (1, 1), (0, 1)]; mb.face(f, 'pon_fascia', uv=uvf); mb.face(f[::-1], 'pon_fascia', uv=uvf[::-1])
                    else: mb.face(f, 'paint_white'); mb.face(f[::-1], 'paint_white')
                    # (b3 i3r2) R2's doorway (photo zoom x 2087-2180, y 1161-1203): a dark-grey recess with a framed
                    # glass panel each side (paint5 pon_door), not the box's flat black
                    uv4 = [(0, 0), (1, 0), (1, 1), (0, 1)]
                    fd = [(*pol(aq0 - dl_, rq0 - 0.035), zq0), (*pol(aq0 + dl_, rq0 - 0.035), zq0),
                          (*pol(aq0 + dl_, rq0 - 0.035), zq1 - PP['panel']), (*pol(aq0 - dl_, rq0 - 0.035), zq1 - PP['panel'])]
                    mb.face(fd, 'pon_door', uv=uv4); mb.face(fd[::-1], 'pon_door', uv=uv4[::-1])
                    # R2's pale ribbed box either side (x 2035-2087 and 2181-2240: the lid's edge out to gw/2, the ledge
                    # to the lid's top), its round lamp near the outer top corner (paint5 pon_sidebox, outer edge u 0);
                    # it closes the seat gap's bare risers beside the lid (Haiku's navy notches)
                    di, do = math.degrees(PP['w'] / 2 / rq0), math.degrees(PP['gw'] / 2 / rq0)
                    for s in (-1, 1):
                        pb = [pol(a_ + s * math.degrees(o / r_), r_) for a_, r_, o in
                              ((aq0, rq0, PP['w'] / 2), (aq0, rq0, PP['gw'] / 2), (aq1, rq1, PP['gw'] / 2), (aq1, rq1, PP['w'] / 2))]
                        mb.prism(pb, zq0, zq1, 'pon_box', top='tread_light')
                        fo = [(*pol(aq0 + s * do, rq0 - 0.03), zq0), (*pol(aq0 + s * di, rq0 - 0.03), zq0),
                              (*pol(aq0 + s * di, rq0 - 0.03), zq1), (*pol(aq0 + s * do, rq0 - 0.03), zq1)]
                        sb_ = 'pon_wing' if bk_ else 'pon_sidebox'
                        mb.face(fo, sb_, uv=uv4); mb.face(fo[::-1], sb_, uv=uv4[::-1])
                    # R2's four lamp dots on the riser under the ledge (y 1212, ~0.21 m under the door's foot; x 2040,
                    # 2093, 2167, 2220: -2.2, -0.95, +0.8, +2.1 m off the doorway's centre), ~0.2 m across
                    for o in (-2.2, -0.95, 0.8, 2.1):
                        bc = aq0 + math.degrees(o / rq0); zc = zq0 - 0.21
                        ring = [(*pol(bc + math.degrees(0.1 * math.cos(t_) / rq0), rq0 - 0.035), zc + 0.1 * math.sin(t_))
                                for t_ in np.linspace(0, 2 * math.pi, 9)[:-1]]
                        mb.face(ring, 'pon_dot'); mb.face(ring[::-1], 'pon_dot')
                if sw and land:  # (r2) the portal at each L3 aisle, mid-height (photo 07): a dark box on the two rows
                    # behind the landing, its mouth facing the field, a light-grey lid and a lamp over the mouth
                    j = max(land) + 1; rq0 = ra + j * dH; rq1 = ra + (j + 2) * dH; zq0 = RZ[j][0] if j < nr else za + lft + (j - lp0) * dV; zq1 = zq0 + 2.4
                    # (j16 f11, ORCH 02:25) its back at the first row whose tread reaches the lid (th_04: each top-tier
                    # portal sunk in the rake, the rows behind it as high as its top and the stair on up from it). Two rows
                    # deep it stood 1.3 m proud of the rows behind: a white box in the seats seen from up the tier (f11)
                    kq_ = next((m for m in range(j, nr) if RZ[m][1] >= zq1 - 0.02), j + 2); rq1 = ra + kq_ * dH
                    SW_BOX.append((ab, zq0, zq1, 1.42 if SW_GW_R2[0] <= ab % 360 < SW_GW_R2[1] else 1.9))
                    # (b1) R2 (2022, it wins over 07): the portal ~1.9 m wide on the stair's line, a white lintel ~0.4 m
                    # over its mouth (x 25-95, 566-636), no lamp. (b1d) On every Warne L3 portal: 07 (2013) shows them all
                    # ~3.6 m, the slot's two too, so they changed by 2022; refs3/06 (2022) shows the others ~2.0 m (a white
                    # panel 40 px over the mouth, seats ~10 px each at 0.5 m), dark, black rails, no lamp
                    PW = 1.9
                    # (b3 i3r2) R2's two by the slot, measured on the current (solved) camera: lid 65-67 px across at
                    # ~46 px/m (x 568-633, 27-94) = 1.42 m, as b2's own read "~1.45 x 0.5 m (67 x 23 px)"; 1.9 drew it
                    # 87 px. Its doorway keeps PW - 0.44 (0.98 m, R2's 575-621)
                    if SW_GW_R2[0] <= ab % 360 < SW_GW_R2[1]: PW = 1.42
                    # (C) on the stair's own line where it stands (aisle_at: the lean moves a fitted aisle's foot ~0.25 deg)
                    ab0 = ab; ab = aisle_at(ab0, tn, rq0)
                    pq = [pol(aisle_at(ab0, tn, r_) + s * math.degrees(PW / 2 / r_), r_) for r_, s in ((rq0, -1), (rq0, 1), (rq1, 1), (rq1, -1))]
                    # (j16 fly faults, f21/f11) the doorway a real opening (photos 06/R2: a lit mouth into the stand): the
                    # box's front in three pieces round it, its sides, back and lid, and a short passage behind the mouth
                    # (dark sides and ceiling, a floor, the lit back). The flat white face up close read as a white block
                    # standing in the seats (f21 "what is it?")
                    DW_, zd_ = PW - 0.44, zq1 - 0.8; rp_ = ra + (j + 2) * dH - 0.15  # (j16 f11) the passage as before (its lit
                    # back 1.45 m in, f21): through the deeper box it showed the stair's own steps climbing to its ceiling
                    bq_ = lambda r_, o, z: (*pol(aisle_at(ab0, tn, r_) + math.degrees(o / r_), r_), z)
                    def dq_(q, m):
                        mb.face(q, m); mb.face(q[::-1], m)
                    for o0, o1, z0_, z1_ in ((-PW / 2, -DW_ / 2, zq0, zq1), (DW_ / 2, PW / 2, zq0, zq1), (-DW_ / 2, DW_ / 2, zd_, zq1)):
                        dq_([bq_(rq0, o0, z0_), bq_(rq0, o1, z0_), bq_(rq0, o1, z1_), bq_(rq0, o0, z1_)], 'sw_recess_lo')
                    for o in (-PW / 2, PW / 2):  # its sides
                        dq_([bq_(rq0, o, zq0), bq_(rq1, o, zq0), bq_(rq1, o, zq1), bq_(rq0, o, zq1)], 'sw_recess_lo')
                    dq_([bq_(rq1, -PW / 2, zq0), bq_(rq1, PW / 2, zq0), bq_(rq1, PW / 2, zq1), bq_(rq1, -PW / 2, zq1)], 'sw_recess_lo')
                    mb.cap(pq, zq1, 'sw_tread')  # (j16 f11) the rows' concrete: level with the row behind, the stair's landing
                    for o in (-DW_ / 2, DW_ / 2):  # the passage
                        dq_([bq_(rq0, o, zq0), bq_(rp_, o, zq0), bq_(rp_, o, zd_), bq_(rq0, o, zd_)], 'sw_recess_lo')
                    dq_([bq_(rq0, -DW_ / 2, zd_), bq_(rq0, DW_ / 2, zd_), bq_(rp_, DW_ / 2, zd_), bq_(rp_, -DW_ / 2, zd_)], 'sw_recess_lo')
                    dq_([bq_(rq0, -DW_ / 2, zq0 + 0.005), bq_(rq0, DW_ / 2, zq0 + 0.005), bq_(rp_, DW_ / 2, zq0 + 0.005), bq_(rp_, -DW_ / 2, zq0 + 0.005)], 'conc_grey')
                    dq_([bq_(rp_, -DW_ / 2, zq0), bq_(rp_, DW_ / 2, zq0), bq_(rp_, DW_ / 2, zd_), bq_(rp_, -DW_ / 2, zd_)], 'paint_white')
                    # (b2) its front from R2's zoom (display ~46 px/m across, ~42 up): a white panel ~1.45 x 0.5 m at the
                    # top (67 x 23 px), a dark strip ~0.27 m (12 px) under it, then the lit doorway ~1.2 m wide (55 px), as
                    # bright as the panel or brighter, crossed by the black rail of the cage across the mouth (photo 06)
                    def pface(w, za_, zb_, m, d=0.03):
                        dl_ = math.degrees(w / 2 / rq0)
                        f = [(*pol(ab - dl_, rq0 - d), za_), (*pol(ab + dl_, rq0 - d), za_), (*pol(ab + dl_, rq0 - d), zb_),
                             (*pol(ab - dl_, rq0 - d), zb_)]
                        mb.face(f, m); mb.face(f[::-1], m)
                    # (b2r2) R2's portal by the slot measured (display x 562-640, y 1150-1240, ~46 px/m across): the white
                    # panel spans the whole mouth (no black beside it, x 567-632), 22 px (0.52 m) high, a dark strip 13 px
                    # (0.3 m), then the doorway with ~10 px (0.22 m) of black each side of it (x 567-575, 621-632)
                    pface(PW, zq1 - 0.5, zq1, 'paint_white')  # (j16) the doorway is an opening now (above), not a white face
                    dr = math.degrees(min(0.75, PW / 2 - 0.1) / rq0)
                    for zr_ in (zq0 + 0.5, zq0 + 1.0):
                        mb.beam((*pol(ab - dr, rq0 - 0.25), zr_), (*pol(ab + dr, rq0 - 0.25), zr_), 0.04, 0.04, 'mcc_rail_k')
                    for s_ in (-1, 0, 1):
                        mb.beam((*pol(ab + s_ * dr, rq0 - 0.25), zq0), (*pol(ab + s_ * dr, rq0 - 0.25), zq0 + 1.0), 0.04, 0.04, 'mcc_rail_k')
                    ab = ab0  # the list bearing again for anything after the portal
    # the ground's own name signs (mcg.json signs: centre bearing, length m, texture), hand-drawn in signs.py, fixed
    # 5 cm proud of the top tier's front fascia and centred on it (MCC: members' upper tier, photo commons
    # MCC 050425.jpg; Shane Warne Stand: south top-tier front)
    for cb, SL, sm in D.get('signs', []):
        if sm == 'sign_mcc': continue  # the MCC's plate is its own face (mcc_extras)
        st, sh = TILE.get(sm, (SL, 1.2))
        def rz(b, z):  # the fascia's radius at this bearing and height (interpolated between sections), 5 cm proud
            f = (b % 360) / STEP; i0 = int(f) % n; t = f - int(f); out = []
            for A in (secs[i0], secs[(i0 + 1) % n]):
                (ra, za), (rb, zb) = A['S'][9][:2], A['S'][10][:2]; out.append((ra + (rb - ra) * (z - za) / (zb - za), za, zb))
            return out[0][0] * (1 - t) + out[1][0] * t - 0.05, out[0][1] * (1 - t) + out[1][1] * t, out[0][2] * (1 - t) + out[1][2] * t
        _, za, zb = rz(cb, 17); zc = 0.5 * (za + zb); sh = min(sh, zb - za); z0, z1 = zc - sh / 2, zc + sh / 2
        half = math.degrees(SL / 2 / rz(cb, zc)[0]); NS = max(2, int(SL / 0.5))
        for k in range(NS):
            ba = cb - half + 2 * half * k / NS; bb_ = cb - half + 2 * half * (k + 1) / NS  # bearing rises left to right seen from the field
            ua, ub = k / NS, (k + 1) / NS
            mb.face([(*pol(ba, rz(ba, z0)[0]), z0), (*pol(bb_, rz(bb_, z0)[0]), z0), (*pol(bb_, rz(bb_, z1)[0]), z1),
                     (*pol(ba, rz(ba, z1)[0]), z1)], sm, uv=[(ua, 0), (ub, 0), (ub, 1), (ua, 1)])
    mb.build(col)
    def l2_wall(A_):  # (j15 job 2) L2's wall standing on L1's floor (S[4] -> S[5]) as the mesh draws it: not the MCC's,
        # the Ponsford's lip (l12) nor a tower notch, nor where the box storeys' recess replaces it (bx, b 54-70)
        S_ = A_['S']
        return not A_['mcc'] and A_['l12'] <= 0 and not A_.get('ol') and A_['notch'] is None and A_['bx'] < 0.5 and S_[5][2] == 'tier_wall' \
            and abs(S_[5][0] - S_[4][0]) < 0.05 and S_[5][1] > S_[4][1] + 0.5
    def walled(b_, r_, z_):  # at or behind that wall's face and under its top
        f = (b_ % 360) / STEP; A_ = secs[int(f) % n]; B_ = secs[(int(f) + 1) % n]; t = f - int(f)
        if not (l2_wall(A_) or l2_wall(B_)): return False
        lerp = lambda i, c: A_['S'][i][c] + t * (B_['S'][i][c] - A_['S'][i][c])
        return r_ > lerp(4, 0) and z_ < lerp(5, 1)
    seats3d(seatq, D, col, walled=walled)
    # plaza: traced on Esri where the paving ends (mcg.json plaza_poly = hard ground to the lawn/fence/rail,
    # paving_poly = grey paving; tan gravel between them on the north). Sampled at every 0.5 deg plus every polygon
    # corner's bearing, so each edge is one straight line with no lumps.
    HP = D['plaza_poly']; PP = D['paving_poly']
    vb = [math.degrees(math.atan2(x, y)) % 360 for x, y in HP + PP]
    pb = np.array(sorted(set(np.round(np.concatenate([bs, vb]), 4))))
    rin_ = np.array([s['rfp'] - 3 for s in secs]); bb = np.concatenate([bs - 360, bs, bs + 360]); rr3 = np.concatenate([rin_] * 3)
    r0 = np.interp(pb, bb, rr3); rh_ = polar_of_poly(HP, pb); rp_ = np.fmin(polar_of_poly(PP, pb), rh_)
    mp = MB('plaza'); n2 = len(pb)
    for i in range(n2):
        j = (i + 1) % n2; ba, bq = pb[i], pb[j]
        for r0a, r0b, r1a, r1b, m in ((r0[i], r0[j], rp_[i], rp_[j], 'paving'), (rp_[i], rp_[j], rh_[i], rh_[j], 'gravel')):
            if r1a - r0a < 0.05 and r1b - r0b < 0.05: continue
            mp.face([(*pol(ba, r0a), 0.0), (*pol(bq, r0b), 0.0), (*pol(bq, max(r0b, r1b)), 0.0), (*pol(ba, max(r0a, r1a)), 0.0)], m)
    mp.build(col)
    # roof
    mr = MB('roof')
    for A, Bs, cap in step_pairs(secs):
        if cap or (roofless(A['b']) and roofless(Bs['b'])): continue  # a step's end wall: step_end_walls  # the screen box replaces the roof here
        # a roof_over_screen run ends at its own bearing, never on into the screen box past it
        if (roofless(A['b']) or roofless(Bs['b'])) and (roof_run(A['b']) or roof_run(Bs['b'])):
            E = sec_over(A if roof_run(A['b']) else Bs); FE = fi(E['b'])  # its end closed, both sides
            fs = front_sag(E['b'])
            q = [(*pol(E['b'], r), z) for r, z in ((E['rin'], E['h'] - FE - fs), (E['rin'], E['h'] - fs), (E['rout'], E['h'] - E['ed'][0]), (E['rout'], E['h'] - E['ed'][1]))]
            mr.face(q, 'roof_fascia'); mr.face(q[::-1], 'roof_fascia')
            continue
        A, Bs = sec_over(A), sec_over(Bs)
        def ring(s, r, z):  # the front edge (r = rin) sags where mcg.json roof_front_sag says (front_sag)
            return (*pol(s['b'], r), z - (front_sag(s['b']) if abs(r - s['rin']) < 1e-9 else 0.0))
        mclear = D.get('roof_clear_w', 0.0)
        nn = north_roof(A['b'])  # the Northern Stand outside the MCC (the MCC keeps its approved roof)
        FI = fi(A['b'])  # inner roof edge depth: a thin lip, not a 3 m band (fi)
        band = nn or in_mcc(A['b'])  # one mint band and sheet all the way round the north, the MCC's roof top too (r3)
        tw = lambda s: min(s['tw'], s['rout'] - s['rin'] - 1) if s['tw'] > 0.5 else 0.0
        zr = lambda s, r: s['h'] - s['ed'][0] * (r - s['rin']) / (s['rout'] - s['rin'])
        # the underside (photo R2, 2022): dark grey; on the north the band's clear sheets read pale from below
        zs = lambda s, r: s['h'] - s['ed'][1] + (r - s['rout']) * (s['ed'][1] - FI) / (s['rin'] - s['rout'])
        cut = band and (MCC_ROOF_NORTH or not in_mcc(A['b'])) and tw(A) > 0.5 and tw(Bs) > 0.5  # (t66d's flat MCC soffit: MCC_ROOF_NORTH off)
        # (12 Dec) seen from below the north's clear band ends at its lamp gantry, 14 m out (photo R2 on the flat
        # underside: 13.5-15.4 m; Google Earth's 17 m mint band is the top's), and the corner at the roof step, up to the
        # skewed end rafter, is dark steel (R2: no pale glass there)
        twu = lambda s: min(tw(s), D.get('roof_band_under_north', 99.0))
        cm = 'roof_rafter_n' if (A['b'] - D['roof_steps'][1]) % 360 <D.get('roof_corner_dark_deg', 0.0) else 'roof_soffit_c'
        under = [(lambda s: s['rout'], lambda s: s['h'] - s['ed'][1], lambda s: s['rin'] + twu(s), lambda s: zs(s, s['rin'] + twu(s)), und(A['b'])),
                 (lambda s: s['rin'] + twu(s), lambda s: zs(s, s['rin'] + twu(s)), lambda s: s['rin'], lambda s: s['h'] - FI, cm)] if cut else \
                south_under(zs) if south(A['b']) else \
                [(lambda s: s['rout'], lambda s: s['h'] - s['ed'][1], lambda s: s['rin'], lambda s: s['h'] - FI, und(A['b']))]
        # (13 Dec, rafter option a) the north roof's first piece past the step starts behind the end line's back end
        # (248.88 at r 138), so clip_end_north can cut it on the line where the line runs past the radial step
        Ar = dict(A, b=b_end_north(A['rout']) - 0.2) if nn and end_line_north() is not None and abs(A['b'] - D['roof_steps'][1]) < 1e-6 else A
        for (ra, za, rb, zb_, m) in [(lambda s: s['rin'], lambda s: s['h'] - FI, lambda s: s['rin'], lambda s: s['h'], 'roof_rafter_n' if nn else 'roof_fascia'),
                                     (lambda s: s['rin'], lambda s: s['h'], lambda s: s['rin'] + tw(s), lambda s: zr(s, s['rin'] + tw(s)), 'roof_mint' if band else 'roof_teal'),
                                     (lambda s: s['rin'] + tw(s), lambda s: zr(s, s['rin'] + tw(s)), lambda s: s['rout'], lambda s: s['h'] - s['ed'][0], matat('roof', A['b'])),
                                     (lambda s: s['rout'], lambda s: s['h'] - s['ed'][0], lambda s: s['rout'], lambda s: s['h'] - s['ed'][1], 'roof_fascia')] + under:
            mr.face([ring(Ar, ra(A), za(A)), ring(Ar, rb(A), zb_(A)), ring(Bs, rb(Bs), zb_(Bs)), ring(Bs, ra(Bs), za(Bs))][::-1], m)
        ka, kb = skirt(A['b']), skirt(Bs['b'])
        if ka and kb:  # lower outer band past the roof's back edge (GE 3D: 31-34 m out to ~128 m, 210-228 deg)
            ta, tb_ = ring(A, A['rout'], A['h'] - A['ed'][0]), ring(Bs, Bs['rout'], Bs['h'] - Bs['ed'][0])
            oa, ob = ring(A, ka[0], ka[1]), ring(Bs, kb[0], kb[1])
            ua, ub = ring(A, ka[0], ka[1] - SKIRT_T), ring(Bs, kb[0], kb[1] - SKIRT_T)
            ba, bb = ring(A, A['rout'], A['h'] - A['ed'][1]), ring(Bs, Bs['rout'], Bs['h'] - Bs['ed'][1])
            mr.face([ta, oa, ob, tb_][::-1], matat('roof', A['b']))
            mr.face([oa, ua, ub, ob][::-1], 'roof_fascia')
            mr.face([ua, ba, bb, ub][::-1], und(A['b']))
    # gutter walkway along each truss line, inner teal edge to the outer fascia (GE n_n: ~0.9 m wide): dark on the
    # south roofs; on the north a faint line in the sheet's own colour (Google Earth 2026; dark bars cut the band up, r2)
    STEP = D.get('step', 0.5); s0, s1 = D['roof_steps']
    masts = set(mast_bearings())
    for tb in list(D['trusses']['b']) + mast_bearings():
        if in_screen(tb) or (tb in masts and s0 < tb % 360 < s1): continue
        A = secs[int(round(tb / STEP)) % n]
        r0 = A['rin'] + (min(A['tw'], A['rout'] - A['rin'] - 1) if A['tw'] > 0.5 else 0.0); r1 = A['rout']
        zr = lambda r: A['h'] - A['ed'][0] * (r - A['rin']) / (A['rout'] - A['rin']) + 0.08
        da = math.degrees(0.45 / max(r0, 1)); db = math.degrees(0.45 / r1)
        mr.face([(*pol(tb - da, r0), zr(r0)), (*pol(tb + da, r0), zr(r0)), (*pol(tb + db, r1), zr(r1)), (*pol(tb - db, r1), zr(r1))][::-1], 'roof_walk' if tb in masts else 'steel_dark')
    # the mint band's ribs, the MCC's too: bars in the sheet's pale colour across the band about every 2.4 m (Google
    # Earth 2026, olympic and north views: faint light lines across the mint; white bars read as stripes, r2), none
    # past the roof's ends at the screens' outer towers (roof_steps)
    RP, RW = D.get('roof_rib_pitch', 2.4), D.get('roof_rib_w', 0.3)
    b = 246.0
    while b < 425.0:
        A = secs[int(round(b / STEP)) % n]
        if (north_roof(b) or in_mcc(b)) and not in_screen(b) and not s0 < b % 360 < s1 and A['tw'] > 0.5:
            r0 = A['rin']; r1 = r0 + min(A['tw'], A['rout'] - A['rin'] - 1)
            zr = lambda r: A['h'] - A['ed'][0] * (r - A['rin']) / (A['rout'] - A['rin']) + 0.06
            da = math.degrees(RW / 2 / r0); db = math.degrees(RW / 2 / r1)
            mr.face([(*pol(b - da, r0), zr(r0)), (*pol(b + da, r0), zr(r0)), (*pol(b + db, r1), zr(r1)), (*pol(b - db, r1), zr(r1))][::-1], 'roof_north')
        b += math.degrees(RP / max(A['rin'], 1))
    roof_under(mr, secs, n, STEP)
    clip_end_north(mr); north_end_truss(mr, secs, n, STEP)
    mr.build(col)
    struct_all(col)
    screens_all(col)
    def back_at(b_):  # (j15 job 2) the stand's back wall at bearing b_: each section's last point but its cap (S[-2])
        f = (b_ % 360) / STEP; A_ = secs[int(f) % n]; B_ = secs[(int(f) + 1) % n]; t = f - int(f)
        return A_['S'][-2][0] + t * (B_['S'][-2][0] - A_['S'][-2][0])
    canopy_all(col, back=back_at)


# ---------------- facade corners: each flat face lays out its own whole windows ----------------
_WP = os.path.join(HERE, 'tex', 'wallcols.json')
WALLC = json.load(open(_WP)) if os.path.exists(_WP) else {}
CORNER_C = D.get('corner_c', 0.6)  # plain wall each side of a sharp corner, metres (the texture's own window edges can widen it)


def wallu(m):
    """a plain-wall column of texture m, as a fraction of its tile"""
    W = WALLC.get(m)
    if not W: return 0.0
    n = W['n']; idx = [i for i, w in enumerate(W['wall']) if w]
    return ((W['best'] if W['wall'][W['best']] or not idx else idx[0]) + 0.5) / n


def wallok(m, u):
    W = WALLC.get(m)
    return True if not W else bool(W['wall'][int(math.floor(u * W['n'])) % W['n']])


def snap_in(m, u, step):
    """from tile coordinate u, walk by `step` (+1 / -1 columns) to the first plain-wall column; returns that u"""
    W = WALLC.get(m)
    if not W or not any(W['wall']): return u
    n = W['n']
    for k in range(4 * n):
        uu = u + step * k / n
        if W['wall'][int(math.floor(uu * n)) % n]: return uu
    return u


def face_u(m, s, sa, sb, cl, cr, whole):
    """tile u at distance s along a flat face [sa, sb] (metres along the wall), corner strips cl / cr wide.
    whole: the texture is one layout for the whole run (u = metres / tile); else repeating bays."""
    tw = TILE.get(m, (1, 1))[0]
    if whole:  # layout drawn from the photo for this whole run: only a window that crosses a corner inside it goes
        uL = snap_in(m, sa / tw, 1) if cl > 0 else sa / tw
        uR = snap_in(m, sb / tw, -1) if cr > 0 else sb / tw
        if uR < uL: return wallu(m)
        return min(max(s / tw, uL), uR)
    Lf = sb - sa; N = int(math.floor((Lf - cl - cr) / tw + 1e-6)); uw = wallu(m)
    if N < 1: return uw
    mL = cl + 0.5 * (Lf - cl - cr - N * tw)
    return uw + min(max((s - sa - mL) / tw, 0.0), N)


def env_corners():
    """bearings of the sharp corners (turn >= 15 deg) on the outer footprint (osm envelope)"""
    out = []
    for k in ('shane_warne', 'mcc', 'olympic', 'ponsford'):
        P = np.array(D['osm'][k], float); n = len(P)
        for i in range(n):
            a, b, c = P[i - 1], P[i], P[(i + 1) % n]
            br = math.degrees(math.atan2(b[0], b[1])) % 360; r = math.hypot(*b)
            env = np.nanmax([polar_of_poly(D['osm'][kk], [br])[0] for kk in ('shane_warne', 'mcc', 'olympic', 'ponsford')] + [0.0])
            if abs(env - r) > 0.3: continue
            d1 = b - a; d2 = c - b
            if abs(math.degrees(math.atan2(d1[0] * d2[1] - d1[1] * d2[0], d1 @ d2))) >= 15: out.append(round(br, 4))
    return sorted(set(out))


def facade_all(mb, secs, fb, ri, ro, rh, tiers, matat):
    """Facade walls, undercrofts, block decks and end walls at the footprint, on bearings refined so every footprint
    corner, facade segment edge and undercroft edge is an exact vertex. Each flat face between corners lays out its own
    whole windows with a plain strip at each sharp corner; no texture runs round an edge."""
    STEP = D.get('step', 0.5); C = CORNER_C
    corners = env_corners(); cs = set(corners)
    brk = set(np.round(np.arange(0, 360, STEP), 4)) | cs | {round(s_[0] % 360, 4) for s_ in D['facade']}
    for u in D.get('undercroft', []): brk |= {round(u[0], 4), round(u[1], 4)}
    brk |= set(GSS_APEX)  # the GSS block's folded point is a footprint corner too (a 14 deg turn, under the 15 deg sharp-corner test)
    fbs = np.array(sorted(brk))
    fp = np.full(len(fbs), np.nan)
    for k in ('shane_warne', 'mcc', 'olympic', 'ponsford'):
        fp = np.fmax(fp, polar_of_poly(D['osm'][k], fbs))
    F = []
    for i, b in enumerate(fbs):
        rf = fb(b)[0]; rout = ro(b)[0]; d3 = tiers(b)[7]
        rfp = fp[i] if not np.isnan(fp[i]) else rout; rfp = max(rfp, rf + d3 + 6)
        fs = facseg(b)
        F.append(dict(b=float(b), rfp=rfp, rout=rout, zfac=fs[2], fm=fs[3], fs0=fs[0], fend=fs[4] if len(fs) > 4 else fs[3],
                      dk=matat('deck', b) if 'deck' in D['mats'] else 'conc_light'))
    # block roofs and their end walls start 8 m inside the outer line, but never inside the stand's own upper back wall
    # (bowl_all's wa): the 27 m stair block at 152.5-156 reached 6 m in, its end walls poking up through the Warne top
    # rows as two pale wedges under the roof (photo 07 has none)
    wb_ = np.array([s['b'] for s in secs]); wr_ = np.array([backr(s['b'], max(min(s['rfp'], s['rout']) - 1.5, s['S'][12][0])) for s in secs])
    for A in F:
        A['rdk'] = min(max(A['rout'] - 8, float(np.interp(A['b'], wb_, wr_, period=360))), A['rfp'])
    n = len(F); P3 = lambda b, r, z: (*pol(b, r), z)
    for i in range(n):  # distance along the wall from each facade segment's start
        A = F[i]
        if i == 0 or F[i - 1]['fs0'] != A['fs0']: A['s'] = 0.0
        else:
            Pv = F[i - 1]; A['s'] = Pv['s'] + math.dist(pol(Pv['b'], Pv['rfp']), pol(A['b'], A['rfp']))
    # sharp corners also read off the built wall line itself (a turn >= 15 deg between built points), so a corner whose
    # footprint vertex sits behind another block's outline (the 351 deg step) still gets its corner treatment
    XY = [np.array(pol(A['b'], A['rfp'])) for A in F]
    for k in range(n):
        d1 = XY[k] - XY[k - 1]; d2 = XY[(k + 1) % n] - XY[k]
        if np.linalg.norm(d1) < 0.05 or np.linalg.norm(d2) < 0.05: continue
        if abs(math.degrees(math.atan2(d1[0] * d2[1] - d1[1] * d2[0], d1 @ d2))) >= 15: cs.add(round(F[k]['b'], 4))
    runs = []; i = 0
    while i < n:
        j = i
        while j + 1 < n and F[j + 1]['s'] > 0: j += 1
        runs.append((i, j + 1)); i = j + 1
    for i0, i1 in runs:  # sections i0 .. i1-1; F[i1 % n] (next run's start) closes the last quad
        A0 = F[i0]; m = A0['fm']; fz = A0['zfac']; tw, tv = TILE.get(m, (1, 1))
        E = F[i1 % n]; L_ = F[i1 - 1]; send = L_['s'] + math.dist(pol(L_['b'], L_['rfp']), pol(E['b'], E['rfp']))
        whole = True  # photo-aligned layout (u = metres / tile) for every run; windows move only at corners
        prv = F[(i0 - 1) % n]
        step0 = abs(prv['zfac'] - fz) > 0.01; step1 = abs(E['zfac'] - fz) > 0.01
        cuts = [i0] + [k for k in range(i0 + 1, i1) if round(F[k]['b'], 4) in cs] + [i1]
        faces = [dict(fa=fa, fb=fz_, sa=F[fa]['s'], sb=send if fz_ == i1 else F[fz_]['s'], d=0.0, uL=-1e9, uR=1e9) for fa, fz_ in zip(cuts, cuts[1:])]
        if whole:  # photo layout for the whole run: at each corner inside it, a window that crosses the corner moves whole
            cw = C / tw  # onto the face holding most of it, leaving a plain strip C wide at the corner
            for Lf, Rf in zip(faces, faces[1:]):
                uc = Lf['sb'] / tw - Lf['d']; Rf['d'] = Lf['d']
                if wallok(m, uc): Lf['uR'] = uc; Rf['uL'] = uc; continue
                ws = snap_in(m, uc, -1); we = snap_in(m, uc, 1)
                if we - uc >= uc - ws:  # mostly on the right face: left face ends on plain wall, right face shifts
                    Lf['uR'] = ws; Rf['d'] = Lf['sb'] / tw - (ws - cw); Rf['uL'] = ws
                else:  # mostly on the left face: it shifts so the window ends a strip short of the corner
                    Lf['d'] = Lf['sb'] / tw - (we + cw); Lf['uR'] = we; Rf['uL'] = we
        cw = C / tw
        if round(A0['b'], 4) in cs or step0:  # run starts on a sharp corner or a height step: no part-window at the edge
            u0 = faces[0]['sa'] / tw
            if not wallok(m, u0 + cw): faces[0]['d'] = 0.0; faces[0]['uL'] = snap_in(m, u0 + cw, 1)
            else: faces[0]['uL'] = u0 + cw
            faces[0]['uL'] = max(faces[0]['uL'], u0)
        if round(E['b'], 4) in cs or step1:
            fl = faces[-1]; u1 = send / tw - fl['d']
            fl['uR'] = min(fl['uR'], snap_in(m, u1 - cw, -1) if not wallok(m, u1 - cw) else u1 - cw)
        for fc in faces:
            fa, fz_, sa, sb = fc['fa'], fc['fb'], fc['sa'], fc['sb']
            cl = C if (fa > i0 or round(F[fa]['b'], 4) in cs or step0) else 0.0
            cr = C if (fz_ < i1 or round(E['b'], 4) in cs or step1) else 0.0
            if whole: fu = lambda s_, fc=fc: min(max(s_ / tw - fc['d'], fc['uL']), fc['uR'])
            else: fu = lambda s_, sa=sa, sb=sb, cl=cl, cr=cr: face_u(m, s_, sa, sb, cl, cr, False)
            for k in range(fa, fz_):
                A = F[k]; Bs = F[(k + 1) % n]; s0 = A['s']; s1 = sb if k + 1 == fz_ else Bs['s']
                ua = fu(s0); ub = fu(s1)
                a0 = P3(A['b'], A['rfp'], 0.0); b0 = P3(Bs['b'], Bs['rfp'], 0.0); a1 = P3(A['b'], A['rfp'], fz); b1 = P3(Bs['b'], Bs['rfp'], fz)
                uc = next((u for u in D.get('undercroft', []) if u[0] <= A['b'] < u[1]), None)
                if uc is None:
                    mb.face([a0, a1, b1, b0], m, uv=[(ua, 0), (ua, fz / tv), (ub, fz / tv), (ub, 0)])
                    continue
                # open ground floor (f045 NE blocks): wall from the slab up, dark back wall set in, soffit, shaded floor
                zu, sbk = uc[2], uc[3]; ra, rb_ = A['rfp'] - sbk, Bs['rfp'] - sbk; kq = math.pi / 180
                a2 = P3(A['b'], A['rfp'], zu); b2 = P3(Bs['b'], Bs['rfp'], zu)
                mb.face([a2, a1, b1, b2], m, uv=[(ua, zu / tv), (ua, fz / tv), (ub, fz / tv), (ub, zu / tv)])
                ka, kb = P3(A['b'], ra, 0.0), P3(Bs['b'], rb_, 0.0); ka2, kb2 = P3(A['b'], ra, zu), P3(Bs['b'], rb_, zu)
                ub2 = ((Bs['b'] - uc[0]) % 360) * kq * ra / 6.0; ua2 = (A['b'] - uc[0]) * kq * ra / 6.0
                mb.face([ka, ka2, kb2, kb], 'uc_back', uv=[(ua2, 0), (ua2, zu / 24.0), (ub2, zu / 24.0), (ub2, 0)])
                mb.face([ka2, a2, b2, kb2], 'uc_soffit')
                mb.face([P3(A['b'], ra, 0.02), P3(Bs['b'], rb_, 0.02), P3(Bs['b'], Bs['rfp'], 0.02), P3(A['b'], A['rfp'], 0.02)], 'uc_floor')
                for be in (uc[0], uc[1]):  # end walls where the open floor meets the closed one
                    if abs(A['b'] - be) < 1e-6 or abs(Bs['b'] - be) < 1e-6:
                        S_ = A if abs(A['b'] - be) < 1e-6 else Bs
                        q = [P3(be, S_['rfp'] - sbk, 0.0), P3(be, S_['rfp'] - sbk, zu), P3(be, S_['rfp'], zu), P3(be, S_['rfp'], 0.0)]
                        mb.face(q, 'uc_back'); mb.face(q[::-1], 'uc_back')
    # support columns under an open ground floor (undercroft entry's 5th value = spacing, metres): a column at each
    # end and evenly between, 0.5 m square, just inside the facade line, from the plaza up to the slab
    for uc in D.get('undercroft', []):
        if len(uc) < 5: continue
        pts = [np.array(pol(A['b'], A['rfp'] - 0.3)) for A in F if uc[0] - 1e-6 <= A['b'] <= uc[1] + 1e-6]
        if len(pts) < 2: continue
        seg = [np.linalg.norm(q - p) for p, q in zip(pts, pts[1:])]; Ltot = sum(seg)
        ncol = max(1, int(math.ceil((Ltot - 0.5) / uc[4])))
        for k in range(ncol + 1):
            t_ = 0.25 + (Ltot - 0.5) * k / ncol; acc = 0.0
            for p, q, L in zip(pts, pts[1:], seg):
                if acc + L >= t_ - 1e-9:
                    c = p + (q - p) * ((t_ - acc) / max(L, 1e-9)); break
                acc += L
            mb.beam((*c, 0.0), (*c, uc[2]), 0.5, 0.5, 'conc_light')
    # solid corner strips (director: "a solid strip at every corner"): at each sharp footprint corner, C/2 of plain
    # wall each side of the edge, 3 cm proud of the facade, full face height (from the slab up over an open floor)
    for k in range(n):
        if round(F[k]['b'], 4) not in cs: continue
        Pc = F[k]; Pv = F[(k - 1) % n]; Pn = F[(k + 1) % n]; kc = pol(Pc['b'], Pc['rfp'])
        out = np.array(pol(Pc['b'], 1.0)) - np.array(pol(Pc['b'], 0.0)); out = out / np.linalg.norm(out) * 0.03
        for Q, Sd in ((Pv, Pv), (Pn, Pc)):  # Sd: the section whose face this half sits on
            kq = np.array(pol(Q['b'], Q['rfp'])) - np.array(kc); Lq = np.linalg.norm(kq)
            if Lq < 1e-3: continue
            e = np.array(kc) + kq / Lq * min(C / 2, Lq) + out; c0 = np.array(kc) + out
            zt = Sd['zfac']; ucq = next((u for u in D.get('undercroft', []) if u[0] <= Sd['b'] < u[1]), None)
            zb = ucq[2] if ucq else 0.0; mm = 'cs_' + Sd['fm']; tvq = TILE.get(mm, (0.6, 1))[1]
            q = [(*c0, zb), (*c0, zt), (*e, zt), (*e, zb)]; uv = [(0, zb / tvq), (0, zt / tvq), (0.5, zt / tvq), (0.5, zb / tvq)]
            mb.face(q, mm, uv=uv); mb.face(q[::-1], mm, uv=uv[::-1])
    for k in range(n):  # block roofs (decks) and the end walls where the next block is lower or higher
        A = F[k]; Bs = F[(k + 1) % n]; fz = A['zfac']; gz = Bs['zfac']
        a1 = P3(A['b'], A['rfp'], fz); b1 = P3(Bs['b'], Bs['rfp'], fz)
        c0 = P3(A['b'], A['rdk'], fz); c1 = P3(Bs['b'], Bs['rdk'], fz)
        if A['dk'] in ('solar', 'terrace'):  # panels / paving only on the front 9 m of the block roof, plain roof behind
            ra, rb_ = max(A['rdk'], A['rfp'] - 9), max(Bs['rdk'], Bs['rfp'] - 9)
            m0 = P3(A['b'], ra, fz); m1 = P3(Bs['b'], rb_, fz)
            mb.face([m0, a1, b1, m1][::-1], A['dk']); mb.face([c0, m0, m1, c1][::-1], 'roof_grey')
        else:
            mb.face([c0, a1, b1, c1][::-1], A['dk'])
        if abs(fz - gz) > 0.01:  # end wall: its own whole windows, plain strip at both vertical edges
            lo, top = min(fz, gz), max(fz, gz); hm = A['fend'] if fz > gz else Bs['fend']
            L = Bs['rfp'] - Bs['rdk']; tv = TILE.get(hm, (1, 1))[1]
            u0 = face_u(hm, 0.0, 0.0, L, C, C, False); u1 = face_u(hm, L, 0.0, L, C, C, False)
            q = [P3(Bs['b'], Bs['rfp'], lo), P3(Bs['b'], Bs['rfp'], top), P3(Bs['b'], Bs['rdk'], top), P3(Bs['b'], Bs['rdk'], lo)]
            uv = [(u0, lo / tv), (u0, top / tv), (u1, top / tv), (u1, lo / tv)]
            mb.face(q, hm, uv=uv); mb.face(q[::-1], hm, uv=uv[::-1])


# ---------------- Great Southern Stand (Shane Warne Stand) central back block ----------------
# Its south face is two flat walls that meet in an outward point at the light tower (T5), each running back toward the
# field by `ang` degrees, so the block's ends sit ~3 m north of the point. The footprint traced it as a shallow inward V
# (east end, mid, west end below), so those three footprint corners are moved onto the two walls: the point touches the
# tower's mast on its field side, the ends keep their x. The raised top box (block `box`) keeps its mean set-back from
# the face and folds the same way; the stair tower at the east end (block `stair`) moves back with the end.
GSS = dict(east=(20.25, -130.99), mid=(-5.96, -127.7), west=(-29.34, -128.52), tower='T5', ang=7.0,
           box=(174.5, 191.0), stair=(171.0, 173.5))
BLOCK_FRONT = {}  # (b0, b1) of a block -> radius of its front face at bearing b (a folded front); else its r1
GSS_APEX = []     # bearings where a folded face turns, kept as exact vertices


def ray_line(b, p, q):
    """distance along bearing b's ray from the centre to the infinite line through p and q"""
    d = np.array(pol(b, 1.0)); p = np.array(p, float); e = np.array(q, float) - p
    return float(np.linalg.solve(np.array([[d[0], -e[0]], [d[1], -e[1]]]), p)[0])


def gss_fold():
    P = D['osm']['shane_warne']; T = next(t for t in D['towers'] if t['name'] == GSS['tower'])
    ix = {k: next(i for i, v in enumerate(P) if math.dist(v, GSS[k]) < 0.01) for k in ('east', 'mid', 'west')}
    old = [list(v) for v in P]; tn = math.tan(math.radians(GSS['ang']))
    A = (T['xy'][0], T['xy'][1] + T['r_base'])  # the point: on the mast's field side
    E = (GSS['east'][0], A[1] + abs(GSS['east'][0] - A[0]) * tn); W = (GSS['west'][0], A[1] + abs(GSS['west'][0] - A[0]) * tn)
    P[ix['east']], P[ix['mid']], P[ix['west']] = list(E), list(A), list(W)
    GSS_APEX.append(round(math.degrees(math.atan2(*A)) % 360, 4))
    for blk in D['blocks']:
        if tuple(blk[:2]) == GSS['stair']:  # the end stair tower keeps its depth in front of the face
            bm = 0.5 * (blk[0] + blk[1]); blk[3] += polar_of_poly(P, [bm])[0] - polar_of_poly(old, [bm])[0]
            print('gss stair tower front r1 -> %.2f' % blk[3])
        if tuple(blk[:2]) == GSS['box']:  # top box: the folded face, set in by the box's mean set-back
            bs = np.arange(blk[0], blk[1] + 1e-6, 0.5); d = float(np.mean(polar_of_poly(old, bs) - blk[3]))
            nE = np.array([E[1] - A[1], A[0] - E[0]]); nE /= np.linalg.norm(nE)  # each wall's normal toward the field
            nW = np.array([A[1] - W[1], W[0] - A[0]]); nW /= np.linalg.norm(nW)
            if nE[1] < 0: nE = -nE
            if nW[1] < 0: nW = -nW
            eL = (np.array(E) + d * nE, np.array(A) + d * nE); wL = (np.array(A) + d * nW, np.array(W) + d * nW)
            Ad = np.array(A) + np.array([0.0, d / math.cos(math.radians(GSS['ang']))])
            ab = math.degrees(math.atan2(*Ad)) % 360; GSS_APEX.append(round(ab, 4))
            BLOCK_FRONT[tuple(blk[:2])] = lambda b, eL=eL, wL=wL, ab=ab: ray_line(b, *(eL if b % 360 < ab else wL))
            print('gss top box set-back %.2f m, point at bearing %.3f' % (d, ab))
    print('gss fold: point', A, 'east end', E, 'west end', W)


def mast_bearings():
    """Bearings of the Northern Stand roof masts (measured on Google Earth: roof_truss.BS)."""
    return roof_truss.mast_bearings()


def lip(b):
    """How far the roof's front edge is raised at bearing b over roof_h, its back edge staying put (mcg.json roof_lip:
    runs of [b, dz], interpolated along each run, 0 outside). The Warne roof's run (b 200-249; its front ends at
    b 236.7, roof_over_screen) follows photos 05 (2024, night) and 07 (2013), with no step: 0.15 m from b 204. Photo 05's
    edge sits within 0.5 px of ours at b 176-204 and reads 0.13-0.18 m of lift over b 202-229; photo 07 sees the whole
    span b 204-236 with no jog. Photo R2 (2022), on which the run was fitted (1.4 m from b 222), reads the edge ~1.2 m
    higher at b 228-236, in its far-left corner, ~1900 px from the points its camera was fixed on (orchestrator 13 Dec
    23:3x: there two agreeing photos, one of them newer, outweigh it). A run must end before a roof step (roof_steps):
    past it, it would lift the next roof's end and bare the step's face."""
    for run in D.get('roof_lip', []):
        bb, dd = zip(*run)
        if bb[0] <= b % 360 <= bb[-1]: return float(np.interp(b % 360, bb, dd))
    return 0.0


def back_under(b):
    """The Warne roof's underside back edge lifted to photo R2 (13 Dec; mcg.json roof_back_under: [b in, b full, b full
    end, b out, z above the turf]): R2's ribbed sheet ends at the LED strip, the junction with the smooth back wall (rib
    test, x 160-400), at y 836 at x 300, where the old 4.9 m drop put the sheet's back edge at 957 (121 px low, below
    R2's top seat backs). With the wall at r 124.2 (the stands builder's 28 rows of 0.795 m), the edge sits at z ~35.1;
    the old drop would have forced the wall to r ~117 and 0.52 m rows. Returns (w, z in model metres) or None; w ramps
    0 -> 1 -> 0 over the run's in and out bearings. No table ships: the R2 fit at b 223-238.6 was reverted (Ground
    Orchestrator, 13 Dec 23:49): R2's camera reads ~1.2 m high in that corner and no other photo sees the underside."""
    for b0, b1, b2, b3, z in D.get('roof_back_under', []):
        bb = b % 360
        if b0 < bb < b3:
            w = min(1.0, (bb - b0) / (b1 - b0) if bb < b1 else 1.0, (b3 - bb) / (b3 - b2) if bb > b2 else 1.0)
            return w, z + TURF
    return None


def edge(b, lift=True, mcc_old=False):
    """(front-to-back drop of the roof's top, of its underside) at bearing b: a raised front edge (lip) adds to both.
    lift=False: without back_under, for what hangs where R2 matched it before the lift (the lamp gantry, the V trusses).
    mcc_old: the MCC's drops without MCC_ROOF_NORTH's ramps (its stand's top, stand_top)."""
    dt, db = edge0(b, mcc_old)
    g = back_under(b) if lift else None
    if g:
        w, z = g; h = periodic(D['roof_h'])(b)[0] + lip(b)
        db = w * (h - z) + (1 - w) * db
        dt = min(dt, db - 0.4)  # the roof's top stays at least 0.4 m (its front lip's depth) above the lifted underside
    return dt, db


def edge0(b, mcc_old=False):
    L = lip(b)
    for b0, b1, dt, db in D.get('roof_edge', []):
        if b0 <= b % 360 < b1: return dt + L, db + L
    # the north roof, the MCC's too: 0.8 m from front to back edge (Google Earth 2026 side views, ponsford and olympic:
    # 0.5-1.7 m; it was 2.0, which showed less of the roof's top from the stands' far side). The MCC keeps 2.0, as in its
    # approved frame t66d (director 11 Dec 2026).
    if in_mcc(b):
        g = mcc_shaft(b)
        S = D.get('mcc_shaft')
        if MCC_ROOF_NORTH and not mcc_old and S and mcc_rel(b) > (S['b1'] - MCC['b0']) % 360:
            # one roof line: past the shaft's end the measured back holds on to the Olympic's join (it fell 2.3 m onto
            # the wall's top over the taper and rose again at the join: the wavy edge, survey g6 x 550-1100)
            g = (1.0,) + mcc_shaft(S['b1'])[1:]
        if g:  # the measured back over the broadcast's sun shaft (mcc_shaft), joined to the approved drops beyond it
            w, ztop, zbot, rim, h = g
            e = (w * (h - rim) + (1 - w) * 2.0 + L, w * (h - ztop) + (1 - w) * 4.5 + L)
        else:
            e = (2.0 + L, 4.5 + L)
        if MCC_ROOF_NORTH and not mcc_old:  # one roof: from the north's drops at each end of the MCC to its own
            rel = mcc_rel(b); t = min(1.0, min(rel, (MCC['b1'] - MCC['b0']) % 360 - rel) / MCC_JOIN)
            nt, nb_ = 0.8 + L, D.get('roof_under_drop_north', 4.5) + L
            e = (nt + t * (e[0] - nt), nb_ + t * (e[1] - nb_))
        return e
    # (12 Dec) the north's underside is nearly flat: photo R2 (2022) puts the sheet's back edge right of the west screen
    # at z 37.0 on the R2 camera's rays (x 1100-1300 of 1368, y 360-365), where a 4.5 m drop drew it 67 px low and
    # the clear band 55 px too tall (roof_under_drop_north)
    if north_roof(b): return 0.8 + L, D.get('roof_under_drop_north', 4.5) + L
    return 0.8 + L, 4.5 + L


def stand_top(b, h):
    """The stand's top (its back wall and top tier's back) under the roof at bearing b, roof height h: the roof's back
    underside, except on the north, where photo R2 shows an open strip of sky between the wall's top (z ~35.2) and the
    now nearly flat roof (z ~37.0) (stand_top_drop_north; roof_under posts it)."""
    if north_roof(b) and not in_mcc(b) and 'stand_top_drop_north' in D: return h - lip(b) - D['stand_top_drop_north']  # h has the lip in it
    g = mcc_shaft(b) if in_mcc(b) else None
    if g:  # the MCC's back wall stops at the clear strip's foot; clear glass (mcc_strip_glass) fills it to the roof
        w, ztop, zbot, rim, hh = g
        return w * zbot + (1 - w) * (h - edge(b, mcc_old=True)[1])
    return h - edge(b, mcc_old=True)[1]


TURF = -4.2  # model height of the turf (GroundModels FIT): a height measured above the turf is that + TURF here


def mcc_shaft(b):
    """The MCC's back over the broadcast's sun shaft (mcg.json mcc_shaft; COL v MEL broadcast, sun 16.46 deg up from
    318 at clock 15:16, measured 12 Dec 2026, rt2/gsens.py, bdisc.py, prof5.py): a strip of clear glass at the roof's
    back end, centred 40.5 m above the turf, its clear height per bearing from the shaft's peak brightness on the turf
    (0.35-0.99 m); the underside's back edge at the strip's top; the roof's top at its back edge where Google Earth's
    outside views (Jan 2026, ge/s3/tri.py, triangulated on the roof's rim) put it. Returns (w, underside back edge z,
    strip foot z, rim z, roof h) in model metres, w the share of the measured back (1 inside b0-b1, falling to 0 over
    'taper' degrees past each end, where the approved back takes over), or None."""
    S = D.get('mcc_shaft')
    if not S: return None
    bb = b % 360; b0, b1, tp = S['b0'], S['b1'], S['taper']
    if not (b0 - tp < bb < b1 + tp): return None
    w = 1.0 if b0 <= bb <= b1 else (1.0 - (b0 - bb) / tp if bb < b0 else 1.0 - (bb - b1) / tp)
    rb, rv = zip(*S['rim'])
    h = float(np.interp(bb, *zip(*[(p[0], p[1]) for p in sorted(D['roof_h'])]))) + lip(b)
    if 'top' in S:  # photo 02 (cam02_s3c, p02/l4meas.py): the strip's top on the glass plane; its foot the top row's seat backs
        tb, tv = zip(*S['top'])
        return w, float(np.interp(bb, tb, tv)) + TURF, mcc_l4top(bb, measured=True) + 0.86 + TURF, float(np.interp(bb, rb, rv)) + TURF, h
    cb, cv = zip(*S['clear'])
    c = float(np.interp(bb, cb, cv)); zc = S['centre'] + TURF
    return w, zc + c / 2, zc - c / 2, float(np.interp(bb, rb, rv)) + TURF, h


def mcc_l4top(b, measured=False):
    """L4's back row floor above the turf at bearing b: photo 02's measurement (mcg.json mcc_shaft l4top: the sight line
    over the top row's seat backs at the back row, d 52.5, less the 0.86 m seat) over mcc_shaft's bearings, tapering to
    MCC['L4top'] (photo 01) past each end; measured=True gives the measured value unblended"""
    S = D.get('mcc_shaft')
    if not S or 'l4top' not in S: return MCC['L4top']
    bb = b % 360; lb, lv = zip(*S['l4top']); m = float(np.interp(bb, lb, lv))
    if measured: return m
    b0, b1, tp = S['b0'], S['b1'], S['taper']
    if not (b0 - tp < bb < b1 + tp): return MCC['L4top']
    w = 1.0 if b0 <= bb <= b1 else (1.0 - (b0 - bb) / tp if bb < b0 else 1.0 - (bb - b1) / tp)
    return w * m + (1 - w) * MCC['L4top']


L4_OFF, L4_RISE, L4_ROWS = 0.12, 0.507, 25
# (C, 13 Dec 2026, 63cd0d37) photo 01's ratios, photo 02's own heights, Earth's plan. Photo 01's absolute heights hang
# from an assumed turn and the broadcast camera's L2 fascia, so they do not set height. L4's front (the slab top, the lip)
# is photo 02's slab top at d 29.4 (p02/samept.py), the nearest reading past its ends (flagged: 02 sees it only at
# 328.3-333.8); its band and the left end's lips, bank top and walkway wall move with it (01's offsets to the middle).
# Rows 1+ from the lip + 0.12 (01's own offset, chain front 25.25 over band top 25.13). Rise 0.66 x 0.787 = 0.519 (01:
# R/D 0.65-0.67, D at d_low 29.4) put the top backs 0.29-0.44 over 02's strip-bottom line at 320-332, so it is lowered
# to 0.507, the most that keeps every middle bin within 0.16 (p02/p02C.py). Plan grid kept at 0.798 a row. Flat floor
# from the last row to Earth's glass line (d 56.1-57.7), a gap neither photo shows: unverified.
L4_02 = ((328.31, 24.61), (329.88, 24.55), (331.65, 24.23), (333.81, 23.96))


def mcc_l4dz(b):
    """L4's height shift at bearing b: photo 02's slab top less the approved lip (25.13), weighted by mcc_l4w"""
    w = mcc_l4w(b)
    if w <= 0: return 0.0
    bb = b % 360; ys = [p[1] for p in L4_02]
    # (D, 13 Dec 2026, 63cd0d37 rulings (d) and (d')) Left of 320.45 (the left end's zones, whose bank photo 01 sees run
    # on at its 0.50 rake; 02's strip line there passes them at today's lip) the offset is 0: bank untouched. The middle
    # takes 02's nearest slab reading from 320.45: a ramp from 0 put its top backs 0.21-0.52 over 02's strip line at
    # 320-329 (p02/p02D.py), so 02 measures the middle down by 320. The step at 320.45 (1.65 -> 2.17 m) keeps its wall.
    a0 = MCC['left'][-1][0]
    if mcc_rel(bb) < mcc_rel(a0): return 0.0
    return w * (float(np.mean(ys)) - MCC['L4'][2])  # (16 Dec, ruling A) one front height: 02's four readings' mean
# (i) L4 as photo 01 measures it over mcc_shaft's bearings (rt2/prof/chain.py, cnt_band.py, 12 Dec 2026): from the middle's
# front (25.25 above turf, the row over the white band) each row 0.526 m up, 25 rows to the last one before the glass
# (counted in two bands at x 700-1250, 6016 frame, 24 even steps; the left end's lowered front rows come down 5 more), then
# a flat floor from the last row's tread to the glass. The left end's zones (their own lip) take the same rise to the same
# last height. Past the ends the approved straight rake (L4top) takes over over mcc_shaft's taper.


def mcc_l4w(b):
    """the measured L4's share at bearing b: 1 over mcc_shaft's b0-b1, falling to 0 over its taper"""
    # (16 Dec, ORCH 01:13 ruling A) the measured L4 the whole MCC (305-16): one grid, every row level, one height round
    # the stand. Its taper (332-342) blended it into the straight rake (29 rows to 40.4): every row there twisted, the
    # front 1 m down, the back 3.5 m up over 10 deg (the director's f25 "concave floor"). Photo 08 (the bowl panorama)
    # shows the north upper tier one even band under a level roof edge: no high back at the east end
    if in_mcc(b): return 1.0
    S = D.get('mcc_shaft')
    if not S or 'l4top' not in S: return 0.0
    bb = b % 360; b0, b1, tp = S['b0'], S['b1'], S['taper']
    if not (b0 - tp < bb < b1 + tp): return 0.0
    return 1.0 if b0 <= bb <= b1 else (1.0 - (b0 - bb) / tp if bb < b0 else 1.0 - (bb - b1) / tp)


def mcc_l4new(b, lip, middle, n=40):
    """the measured L4's tread heights above turf, rows 0..n-1, and the last seated row jc: the middle from L4_FRONT,
    a left-end zone from its own lip; flat at the last row's tread from jc on"""
    front = MCC['L4'][2] + mcc_l4dz(b) + L4_OFF; top = front + (L4_ROWS - 1) * L4_RISE
    base = front if middle else lip; jc = L4_ROWS - 1 if middle else int(math.floor((top - lip) / L4_RISE + 0.05))
    return [lip] + [base + min(j, jc) * L4_RISE for j in range(1, n)], jc


def mcc_l4back(b):
    """L4's back floor above turf at bearing b (the tier's back corner): the measured flat back blended to L4top"""
    w = mcc_l4w(b)
    if w <= 0: return MCC['L4top']
    tr, jc = mcc_l4new(b, mcc_v(b, 'L4')[2], not mcc_v(b, 'flat'))
    return w * tr[jc] + (1 - w) * MCC['L4top']


def back_bands(b, z0, z1):
    """Upper back wall bands at bearing b from z0 to z1: dark glass unless a measured block says otherwise."""
    cuts = [(max(z0, a), min(z1, c), m) for b0, b1, a, c, m in D.get('backwall', []) if b0 <= b % 360 < b1 and min(z1, c) > max(z0, a)]
    cuts.sort(); out = []; z = z0
    for a, c, m in cuts:
        if a > z: out.append((z, a, 'glass'))
        out.append((max(a, z), c, m)); z = max(z, c)
    if z < z1: out.append((z, z1, 'glass'))
    return out


def backr(b, r):
    """Upper back wall radius: a measured set-back (mcg.json backr [b0, b1, r]) or the default r."""
    for b0, b1, rr in D.get('backr', []):
        if b0 <= b % 360 < b1: return rr
    return r


def screen_rb(b):
    """Back face radius of the screen box at bearing b (inf outside the screens): the bowl soffit stops behind it."""
    return min([S['rb'] for S in D.get('screens', []) if S['b0'] <= b % 360 <= S['b1']] or [1e9])


SKIRT_T = 0.6  # depth of the outer band's edge


def skirt(b):
    """(r, z) of the outer band's edge at bearing b, or None (mcg.json roof_skirt: runs of [b, r, z above the plaza],
    interpolated along each run)"""
    for run in D.get('roof_skirt', []):
        bb, rr, zz = zip(*run)
        if bb[0] <= b % 360 <= bb[-1]: return float(np.interp(b % 360, bb, rr)), float(np.interp(b % 360, bb, zz))
    return None


# (ORCH 15 Dec 20:48, the survey's g2/g3/g6 + AGY: the real north roof is ONE roof, Ponsford, MCC and Olympic; ours ran
# the Ponsford's rafters into the MCC's flat thick slab and stepped the Olympic's onto it) the MCC's roof is the north
# roof: the same rafters, band, gantry and soffit, its front fascia the north's, its back drops ramped in from the
# north's over MCC_JOIN at each end (edge0). The MCC's stand (its back wall's top, stand_top) does not move.
MCC_ROOF_NORTH = True


def north_roof(b):
    """The Northern Stand's roof: from the Ponsford-side screen round to the Olympic-side screen (the MCC's too when
    MCC_ROOF_NORTH)."""
    b %= 360
    return (246.0 <= b < 360.0 or b < 65.0) and (MCC_ROOF_NORTH or not in_mcc(b))


def und(b):
    """The roof's underside paint (photo R2, 2022): the north's sheet darker than the Warne side's. The MCC keeps its
    approved flat soffit (t66d, director 11 Dec 2026). The Warne side's sheet runs light at the front to dark at the back
    in four strips (soffit_s0 front .. s3 back, south_under); its back-edge pieces take the back strip's paint."""
    if in_mcc(b) and not MCC_ROOF_NORTH: return 'roof_soffit'
    return 'roof_soffit_n' if north_roof(b) else 'roof_soffit_s3'


def cap_paint(b):  # (b5 B, 43fdc94f 17:02) the bowl's stand-top cap behind the top row (section point S[13]) faces UP
    # but took the roof's underside paint (und): on the north it was roof_soffit_n, 60% of what that soffit sees below
    # (fec7e660's probe, b 261-263). There it is concrete, as the segment before it. The MCC's (roof_soffit) and the
    # Warne side's (roof_soffit_s3) are left as they were: the MCC must not change; the Warne's is named, not ruled
    # (C, 43fdc94f 21:50 G2) held at main's (the roof's underside paint) until the paint fit
    if in_mcc(b): return 'roof_soffit'  # the MCC's cap as it was (MCC_ROOF_NORTH moves only its roof)
    u = und(b)
    return 'conc_grey' if PAINT_R2 and u == 'roof_soffit_n' else u


def south_under(zs, n=4):
    """The Warne side's underside in n strips, back to front, for roof()'s face list: photo R2 (2022, overcast) reads the
    sheet's rows light at the front (76) to dark at the back (34), the light the field throws up fading under the roof.
    Each strip (r_a, z_a, r_b, z_b, paint) is a share of the sheet from the back edge (rout) to the front (rin)."""
    out = []
    for k in range(n):
        fa, fb = k / n, (k + 1) / n
        ra = lambda s, f=fa: s['rout'] + f * (s['rin'] - s['rout'])
        rb = lambda s, f=fb: s['rout'] + f * (s['rin'] - s['rout'])
        out.append((ra, lambda s, ra=ra: zs(s, ra(s)), rb, lambda s, rb=rb: zs(s, rb(s)), 'roof_soffit_s%d' % (n - 1 - k)))
    return out


def south(b):
    """The Warne side's roof: neither the Northern Stand's nor the MCC's."""
    return not north_roof(b) and not in_mcc(b)


def front_sag(b):
    """How far the roof's front edge (its inner fascia, top and bottom) sits below the section's height h at bearing b:
    mcg.json roof_front_sag [[bearing, drop m]], 0 outside the table. No table ships: the R2 fit (0-0.30 m down over
    b 228.8-236.7) was dropped (Ground Orchestrator, 13 Dec 23:38), since that span follows photos 05 + 07 (lip)."""
    T = D.get('roof_front_sag')
    if not T or not T[0][0] <= b % 360 <= T[-1][0]: return 0.0
    return float(np.interp(b % 360, [t[0] for t in T], [t[1] for t in T]))


def fi(b):
    """The roof's front edge depth (its inner fascia). Photo R2 (2022, the Warne roof beside the west screen): a thin pale
    lip, about 8 px of 2196 at 119 m, so 0.4 m, over the dark sheet; it was 1.0 m, a tall pale wall. (13 Dec) Measured
    again sky edge to sheet edge at R2 x 150, 300, 450, 600: 14 px each in the photo, 17-19 in the game at 0.4 m, so
    0.31 m (roof_fascia_in_south). The north's thin
    gutter is Google Earth's (2026); the MCC keeps its approved 1.0 m (t66d)."""
    if north_roof(b): return D.get('roof_fascia_in_north', 0.3)
    if in_mcc(b): return D.get('roof_fascia_in', 1.0)
    return D.get('roof_fascia_in_south', 0.4)


def end_line_north():
    """(13 Dec, ruled by the Ground Orchestrator, rafter option a) the north roof's end against the west screen runs on
    R2's own skewed beam, not the radial step: mcg.json roof_end_line_north [front b, front r, back b, back r], the line
    T/lt/raffit.py fitted to R2's dark beam (rms 3.7 px). Returns its two plan points, or None."""
    E = D.get('roof_end_line_north')
    if not E: return None
    return np.array(pol(E[0], E[1])), np.array(pol(E[2], E[3]))


def b_end_north(r):
    """The bearing where the north roof's end line crosses radius r"""
    Pf, Pb = end_line_north(); d = Pb - Pf; a = d @ d; bq = 2 * Pf @ d; c = Pf @ Pf - r * r
    t = (-bq + math.sqrt(bq * bq - 4 * a * c)) / (2 * a); P = Pf + t * d
    return math.degrees(math.atan2(P[0], P[1])) % 360


def clip_end_north(mr):
    """Cut the roof mesh on the north end line's vertical plane: every face near it (bearings 246-254, r 95-150) keeps only
    its part on the roof's side (higher bearings), 248.5-254 deg, r 95-150 m. The heads are left whole (mr.noclip)."""
    L = end_line_north()
    if L is None: return
    Pf, Pb = L; d = Pb - Pf
    side = lambda p: d[0] * (p[1] - Pf[1]) - d[1] * (p[0] - Pf[0])
    sg = 1.0 if side(np.array(pol(252.0, 120.0))) > 0 else -1.0
    keep = lambda p: sg * side(p) >= 0
    def near(p):
        b = math.degrees(math.atan2(p[0], p[1])) % 360; r = math.hypot(p[0], p[1])
        return 248.5 <= b <= 254.0 and 95.0 <= r <= 150.0
    skip = set(i for a, b in getattr(mr, 'noclip', []) for i in range(a, b))
    V, F, M, UV = [], [], [], []; nc = {}; warn = 0
    for fi_, (f, m, uv) in enumerate(zip(mr.F, mr.M, mr.UV)):
        P = [mr.V[i] for i in f]; ins = [near(p) for p in P]
        if fi_ in skip or not any(ins) or all(keep(p) for p in P):
            out, ouv = P, uv
        else:
            if not all(ins): warn += 1
            out, ouv = [], ([] if uv is not None else None)
            for i in range(len(P)):
                p, q = np.array(P[i]), np.array(P[(i + 1) % len(P)]); kp, kq = keep(p), keep(q)
                if kp:
                    out.append(tuple(p))
                    if uv is not None: ouv.append(tuple(uv[i]))
                if kp != kq:
                    sp, sq = side(p), side(q); t = sp / (sp - sq)
                    out.append(tuple(p + (q - p) * t))
                    if uv is not None:
                        u0, u1 = np.array(uv[i], float), np.array(uv[(i + 1) % len(P)], float); ouv.append(tuple(u0 + (u1 - u0) * t))
            nc[m] = nc.get(m, 0) + 1
            if len(out) < 3: continue
            A_ = np.array(out); ar = np.linalg.norm(sum(np.cross(A_[i] - A_[0], A_[i + 1] - A_[0]) for i in range(1, len(A_) - 1)))
            if ar < 2e-4: continue
        i0 = len(V); V += [tuple(map(float, p)) for p in out]; F.append(list(range(i0, i0 + len(out)))); M.append(m); UV.append(ouv)
    mr.V, mr.F, mr.M, mr.UV = V, F, M, UV
    print('END_NORTH clip: faces cut by material', dict(sorted(nc.items())), 'straddling the window', warn)


def north_end_truss(mr, secs, n, STEP):
    """The north roof's end truss on its end line (roof_end_line_north): a dark box 2 x roof_end_truss_half_w wide centred
    on the line, from the roof's top down to 1.42 m under its soffit (the depth of the separate end rafter it replaces,
    which R2's beam fitted at rms 3.7 px), front fascia to back edge. It closes the cut sheet (clip_end_north). SOLID,
    not a lattice (13 Dec, round 8, 43fdc94f 19:46: in R2's window the solid's dark-silhouette IoU equals the lattice's,
    0.7258 v 0.7253, and R2's share of diagonal edges, 0.229, is nearer the solid's 0.186 than the lattice's 0.300; R2
    shows one dark peak and no sky; the 2x crop shows a plain beam). Beside it, R2's hung box (roof_north_hung_box): the
    Warne end truss's section (0.8 m across x 0.6 m), its height and swing fitted on R2's own top, hinge and bottom edges."""
    L = end_line_north()
    if L is None: return
    s1 = D['roof_steps'][1]; A = secs[int(round((s1 + 0.25) / STEP)) % n]  # the first north section past the step
    FI = fi(A['b']); rin, rout, h, (e0, e1) = A['rin'], A['rout'], A['h'], A['ed']
    top = lambda r: h - e0 * (r - rin) / (rout - rin)
    zs = lambda r: h - e1 + (r - rout) * (e1 - FI) / (rin - rout)
    Pf, Pb = L; d = (Pb - Pf) / np.linalg.norm(Pb - Pf); nrm = np.array([-d[1], d[0]])
    if nrm @ (np.array(pol(252.0, 120.0)) - Pf) < 0: nrm = -nrm  # toward the roof
    q = lambda r, o: np.array(pol(b_end_north(r), r)) + nrm * o
    M = 'roof_rafter_n'; W = D.get('roof_end_truss_half_w', 0.3)
    def F3(p, z): return (float(p[0]), float(p[1]), float(z))
    def quad(pts):
        mr.face(pts, M); mr.face(pts[::-1], M)
    for o in (-W, W):  # its two sides
        a, b = q(rin, o), q(rout, o); ra, rb = np.hypot(*a), np.hypot(*b)
        quad([F3(a, zs(ra) - 1.42), F3(b, zs(rb) - 1.42), F3(b, top(rb)), F3(a, top(ra))])
    a0, b0, a1, b1 = q(rin, -W), q(rout, -W), q(rin, W), q(rout, W)
    r_ = lambda p: np.hypot(*p)
    quad([F3(a0, zs(r_(a0)) - 1.42), F3(a1, zs(r_(a1)) - 1.42), F3(b1, zs(r_(b1)) - 1.42), F3(b0, zs(r_(b0)) - 1.42)])  # bottom
    quad([F3(a0, top(r_(a0)) + 0.01), F3(q(rin, 0), top(rin) + 0.01), F3(q(rout, 0), top(rout) + 0.01), F3(b0, top(r_(b0)) + 0.01)])  # top, outside the sheet
    for r in (rin, rout):  # its ends
        a, b = q(r, -W), q(r, W)
        quad([F3(a, zs(r) - 1.42), F3(b, zs(r) - 1.42), F3(b, top(r)), F3(a, top(r))])
    print('END_NORTH truss: b %.3f at r %.1f -> b %.3f at r %.1f' % (b_end_north(rin), rin, b_end_north(rout), rout))
    hb = D.get('roof_north_hung_box')  # fitted on R2's own edges (13 Dec, 43fdc94f 20:04; T/lt/_boxfit3.py): 'top' =
    if hb:                             # [b, r, z] where R2's top-edge ray (x 2104 row 325) meets the rafter it hangs from;
        # 'h1' = the upper part, vertical, to R2's hinge row 372; 'h2' and 'swing' put the lower part's bottom on R2's
        # bottom-edge ray (x 2121.75 row 443); 'dir' = the swing's level direction (x, y), the best fit to R2's sloping
        # edges (rows 400-436, rms 2.9 px; one photo can't read the part of it along the line of sight).
        c0 = np.array(F3(pol(hb['top'][0], hb['top'][1]), hb['top'][2])); ua = np.array([nrm[0], nrm[1], 0.0])
        th = math.radians(hb['swing']); sd = np.array([hb['dir'][0], hb['dir'][1], 0.0])
        c1 = c0 + np.array([0, 0, -hb['h1']]); c2 = c1 + hb['h2'] * (np.array([0, 0, -math.cos(th)]) + sd * math.sin(th))
        obox(mr, c0, c1, ua, 0.8, 0.6, 'roof_pa'); obox(mr, c1, c2, ua, 0.8, 0.6, 'roof_pa')
        for g0, g1 in hb.get('guys', []):  # R2's guy strut, rafter to the box's side (T/lt/_guy.py: line rms 0.4 px)
            mr.beam(F3(pol(g0[0], g0[1]), g0[2]), F3(pol(g1[0], g1[1]), g1[2]), 0.05, 0.05, 'roof_pa')
        print('END_NORTH hung box: top b %.3f r %.2f z %.2f, upper %.2f m, lower %.2f m swung %.1f deg' % (*hb['top'], hb['h1'], hb['h2'], hb['swing']))


def roof_under(mr, secs, n, STEP):
    """The roof's underside seen from the field (photo R2, Ponsford side, 2022, overcast): steel rafters front to back,
    deep at each mast or truss and lighter between, purlins across them, and a row of floodlights. R2 (2736 px): on the
    Warne side the lamps run along the front edge, on the north where the clear band meets the dark sheet, about
    every 2 m (30 px between lamps against ~250 px between trusses) with gaps at the trusses."""
    s0, s1 = D['roof_steps']
    deep = set(round(x, 2) for x in mast_bearings() + list(D['trusses']['b']))
    def at(b, cut=True, held=False):  # cut=False: the run's capped planes without the screen's cut (the gantry's line runs on)
        A = secs[int(round(b / STEP)) % n]  # held=True: the underside before back_under, where the gantry and V hang
        A = sec_over(dict(A, ed=edge(A['b'], lift=False)) if held else A, cut)
        # (13 Dec, round 4) the south fascia thinned 0.31 -> 0.28 m (R2 depth); the members and heads under it keep hanging
        # from the 0.31 m plane (heads ruled unchanged, 17:05): the gap at the front edge is 0.03 m, ~1 px on R2
        f_ = D.get('roof_fascia_in_south_under', fi(b)) if south(b) else fi(b)
        tw = min(A['tw'], A['rout'] - A['rin'] - 1) if A['tw'] > 0.5 else 0.0
        zs = lambda r: A['h'] - A['ed'][1] + (r - A['rout']) * (A['ed'][1] - f_) / (A['rin'] - A['rout'])
        return A, tw, zs
    P3 = lambda b, r, z: (*pol(b, r), z)
    # rafters: one every ~5 m along the front edge, the deep ones on the truss and mast lines. The Warne side has none
    # between its trusses: R2 shows the bare ribbed sheet there (south_trusses).
    bs = sorted(deep | set(np.round(np.arange(0.0, 360.0, 2.3), 2)))
    keep = []
    for b in bs:
        if any(abs((b - d + 180) % 360 - 180) < 1.0 for d in deep) and round(b, 2) not in deep: continue
        if in_screen(b) or abs((b - s0 + 180) % 360 - 180) < 0.6 or abs((b - s1 + 180) % 360 - 180) < 0.6: continue
        if in_mcc(b) and not MCC_ROOF_NORTH: continue  # the MCC's flat soffit (t66d), unless it is the north roof
        keep.append(b)
    # R2: a truss also closes the roof's end against each screen
    ends = [e for e in roof_ends() if south(end_mid(e))]
    south_trusses(mr, at, P3, [b for b in keep if south(b) and round(b, 2) in deep] + ends)
    south_gantry(mr, at, P3, list(deep) + [end_mid(e) for e in roof_ends()])
    north_under(mr, at, P3, keep, deep)
    wall_lamps(mr, secs, n, STEP)
    roof_strip(mr, at)


def sheet_hanger(mr, gap=0.05):
    """(16 Dec, the director's fly-around f33: dark rods lying on the north roof's top) A beam maker that keeps a member
    under the roof sheet already in mr: both ends drop until the member's top is `gap` under the lowest roof face over
    its ends and middle. The members were hung from at()'s underside line, which runs above the built sheet near its
    front edge: 440 faces of rafters, purlins and glazing bars stood 0.05-0.9 m up into the 0.3 m clear band at r 88-105
    and showed through its top as rods."""
    tri = []
    for f, m in zip(mr.F, mr.M):
        if m == 'roof_fascia': continue
        P = [np.array(mr.V[i]) for i in f]
        for k in range(1, len(P) - 1):
            a, b, c = P[0], P[k], P[k + 1]; n = np.cross(b - a, c - a); ln = np.linalg.norm(n)
            if ln > 1e-9 and abs(n[2]) / ln > 0.3: tri.append((a, b, c))
    T = np.array(tri); C = T[:, :, :2].mean(1)
    def low(x, y):  # the lowest roof face over (x, y), or None
        near = np.nonzero(np.hypot(C[:, 0] - x, C[:, 1] - y) < 6.0)[0]; best = None
        for k in near:
            a, b, c = T[k]; d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
            if abs(d) < 1e-12: continue
            u = ((b[0] - x) * (c[1] - y) - (c[0] - x) * (b[1] - y)) / d; v = ((c[0] - x) * (a[1] - y) - (a[0] - x) * (c[1] - y)) / d
            if min(u, v, 1 - u - v) < -1e-6: continue
            z = u * a[2] + v * b[2] + (1 - u - v) * c[2]; best = z if best is None else min(best, z)
        return best
    def hang(p, q, w, h, m):
        p = np.array(p, float); q = np.array(q, float)
        def over(e):
            z = low(e[0], e[1]); return 0.0 if z is None else max(0.0, e[2] + h / 2 - (z - gap))
        dm = over((p + q) / 2)
        mr.beam(p - [0, 0, max(over(p), dm)], q - [0, 0, max(over(q), dm)], w, h, m)
    return hang


def north_under(mr, at, P3, keep, deep):
    """The Northern Stand's roof from below outside the MCC (photo R2, 2022, right of the west screen; measured on the
    R2 camera's rays, 12 Dec 2026): black steel and pale glass under a nearly flat sheet (edge). A deep box rafter on
    each mast line and one closing the roof's end at each screen, 4.8 deg off radial with its front end toward the
    stand's middle (mast 255.8 and the end rafter both measure it; the Olympic side mirrored, its twin); across the clear
    band three heavy dark purlins (R2: four rows of wide panels) and thin glazing bars every 1.2 m; the
    lamps in threes on a dark gantry where the band meets the sheet; thin posts in the open strip
    between the back wall's top and the roof (stand_top)."""
    s0, s1 = D['roof_steps']; M = 'roof_rafter_n'
    hang = sheet_hanger(mr)  # (16 Dec, f33) every member below the sheet built above it
    SK = math.tan(math.radians(D.get('rafter_skew_north', 0.0)))
    TWU = D.get('roof_band_under_north', 99.0)
    near_step = lambda b, d: abs((b - s0 + 180) % 360 - 180) < d or abs((b - s1 + 180) % 360 - 180) < d
    ok = lambda b: north_roof(b) and not in_screen(b)

    def front_b(b, r0, r1):  # the front end's bearing of a rafter whose back end is at bearing b
        sg = 1.0 if b % 360 > 180 else -1.0  # the Ponsford side's front ends lean to higher bearings, the Olympic's lower
        return b + sg * math.degrees((r1 - r0) * SK / r0)

    raf = []  # (back bearing, front bearing, r0, r1) of each deep rafter
    nends = [e for S in D.get('screens', []) for e in (S['b0'] - 0.3, S['b1'] + 0.3) if north_roof(e)]
    for b in [x for x in keep if round(x, 2) in deep and ok(x)] + nends:
        A, tw, zs = at(b); r0, r1 = A['rin'] + 0.4, A['rout'] - 0.3
        bf = front_b(b, r0, r1); bk = b
        # raf keeps the rule's line: the generated heads skip by it and a set head keeps the aim of the k-th one, so moving
        # it would hand the set heads their neighbours' aims (round 3 check: all 10 right heads' aims shifted)
        raf.append((bk, bf, r0, r1))
        # (13 Dec, rafter option a) the roof's end at the screen is its end truss on R2's skewed beam (north_end_truss);
        # the separate end rafter is gone
        if b in nends and end_line_north() is not None: continue
        F, twf, zsf = at(bf)
        hang(P3(bf, r0, zsf(r0) - 0.72), P3(bk, r1, zs(r1) - 0.72), 0.6, 1.4, M)

    def raf_gap(b, r):  # metres along the arc at radius r from bearing b to the nearest deep rafter
        g = 1e9
        for bb, bf, r0, r1 in raf:
            t = min(1.0, max(0.0, (r1 - r) / (r1 - r0))); br = bb + (bf - bb) * t
            g = min(g, abs((b - br + 180) % 360 - 180) * math.pi / 180 * r)
        return g
    # purlins between neighbouring rafter lines: three heavy ones across the clear band, one across the dark sheet behind
    # (R2: one dark line across the sheet; three read as pale stripes, v3)
    # (R2: a row of glass runs right up to the dark front fascia, no edge beam under it)
    for b0, b1 in zip(keep, keep[1:] + [keep[0] + 360]):
        if b1 - b0 > 4.0 or not ok(b0) or not ok(b1 % 360): continue
        A, tw, zs = at(b0); B, twb, zsb = at(b1)
        if tw < 0.5 or twb < 0.5: continue
        wa, wb = min(tw, TWU), min(twb, TWU)
        rows = [(A['rin'] + wa * j / 4, B['rin'] + wb * j / 4, 0.35, 0.6) for j in (1, 2, 3)]
        rows += [(A['rin'] + wa + (A['rout'] - A['rin'] - wa) * j / 4, B['rin'] + wb + (B['rout'] - B['rin'] - wb) * j / 4, 0.2, 0.3) for j in (2,)]
        for ra, rb, w, dz in rows:
            hang(P3(b0, ra, zs(ra) - dz / 2 - 0.02), P3(b1, rb, zsb(rb) - dz / 2 - 0.02), w, dz, M)
    # walk the north at fine steps: glazing bars, the gantry and its lamps, the open strip's posts
    b, gprev, nb, ng, npo = 246.0, None, 0.0, 0.0, 0.0
    nheads = []
    SF = D.get('roof_strip_frame'); sf_prev = None
    if SF:  # the mullions in phase with R2's (first at SF b0), stepped back to the walk's start at the b0 radius's spacing
        d0 = math.degrees(SF['gap'] / 137.67); sf_next = SF['b0'] - math.floor((SF['b0'] - b) / d0) * d0
    while b < 425.0:
        bb = b % 360; A, tw, zs = at(bb); rin = A['rin']; step = math.degrees(0.1 / rin)
        good = ok(bb) and tw > 0.5 and not near_step(bb, 0.6)
        if good and nb <= 0:  # a thin glazing bar across the clear band, skewed as the rafters
            r0, r1 = rin + 0.3, rin + min(tw, TWU); bf = front_b(bb, rin + 0.4, A['rout'] - 0.3)
            t = lambda r: bb + (bf - bb) * (A['rout'] - 0.3 - r) / (A['rout'] - 0.3 - rin - 0.4)
            hang(P3(t(r0), r0, zs(r0) - 0.1), P3(t(r1), r1, zs(r1) - 0.1), 0.08, 0.16, M)
            nb = 1.2
        rg = rin + min(tw, TWU); zg = zs(rg) - 0.3
        if good:
            if gprev is not None:
                hang(gprev, P3(bb, rg, zg), 0.5, 0.5, M)  # the gantry
            gprev = P3(bb, rg, zg)
        else:
            gprev = None
        if good and ng <= 0:  # a group of three lamps, 0.95 m apart, a group every 3.2 m (R2: 22 and 75 px of 1368)
            for k in range(3):
                bl = bb + math.degrees(k * 0.95 / rg)
                if not ok(bl % 360) or raf_gap(bl, rg) < 1.2: continue
                nheads.append((bl, rg - 0.71, zg - 0.6, bl))  # hung under the gantry, its face where v1's was
            ng = 3.2
        if SF and 'stand_top_drop_north' in D and b >= sf_next:
            # the open strip's glazed frame (13 Dec, round 8, 43fdc94f 19:46; R2 x 2195-2655: six mullions 92 px apart =
            # 2.472 m at r 137.7-138.3 through R2's camera onto the posts' plane, the first at bearing 250.4975; a transom
            # 2.32 m above the stand top, R2's line fitted at rms 0.31 px over 467 columns, z 35.92 +- 0.04 at all six)
            wa = backr(bb, max(min(A['rfp'], A['rout']) - 1.5, A['S'][12][0])); zt = stand_top(bb, A['h'])
            bm = sf_next % 360
            if good and not in_mcc(bm) and zs(wa) > zt + 0.2:  # (the MCC's strip is its own glass, mcc_strip_glass)
                mr.beam(P3(bm, wa, zt), P3(bm, wa, zs(wa)), SF['w'], SF['w'], M)
                zr = zt + SF['transom']; cur = P3(bm, wa, zr) if zr < zs(wa) - SF['w'] else None
                if cur is not None and sf_prev is not None:
                    mr.beam(sf_prev, cur, SF['w'], SF['w'], M)
                sf_prev = cur
            else:
                sf_prev = None
            dg = math.degrees(SF['gap'] / wa); sp = sf_next; sf_next += dg
            if sp < SF['b0'] and sf_next > SF['b0'] - 0.5 * dg:  # snap onto R2's first mullion (the steps before it run past
                sf_next = SF['b0']                                # the screen, where the strip's radius differs: 19 px late)
        nb -= 0.1; ng -= 0.1; npo -= 0.1
        b += step
    for p0, p1 in D.get('roof_strip_cables', []):  # R2's plain cables in the strip, on the glazing's plane (each fitted on
        mr.beam(P3(*p0), P3(*p1), 0.03, 0.03, M)  # R2 at rms <= 1.1 px; end points where R2 shows them)
    i0 = len(mr.F); place_heads(mr, P3, nheads)
    mr.noclip = getattr(mr, 'noclip', []) + [(i0, len(mr.F))]  # heads stay whole at the end line (clip_end_north)


def south_trusses(mr, at, P3, bs):
    """The Warne roof's trusses under its sheet (photo R2, 2022: deep black lattices front to back at each frame, about
    2.8 m deep at the front edge tapering to 1.6 m at the back, 1.4 m wide): four chords, a vertical and a diagonal on
    each side at every 2.5 m panel, cross ties under the bottom."""
    W, M = 1.4, 'roof_rafter'
    for e in bs:  # a bearing, or a skewed end truss (front bearing, back bearing, back radius: roof_ends)
        if isinstance(e, tuple):
            south_end_truss(mr, at, P3, e)
            continue
        else:
            bf = bk = e; A, tw, zs = at(e); r0 = A['rin'] + 0.15
            south_v_truss(mr, at, P3, e, r0, M)


def obox(mr, top, bot, u, wu, wv, M):
    """A box from its top face's centre to its bottom face's centre, wu wide along u (horizontal), wv deep across it"""
    top, bot, u = (np.array(x, float) for x in (top, bot, u)); d = bot - top; d /= np.linalg.norm(d)
    u = u - d * (u @ d); u /= np.linalg.norm(u); v = np.cross(d, u)
    cs = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    P = [top + u * x * wu / 2 + v * y * wv / 2 for x, y in cs]; Q = [bot + u * x * wu / 2 + v * y * wv / 2 for x, y in cs]
    for i in range(4):
        j = (i + 1) % 4; mr.face([tuple(P[i]), tuple(P[j]), tuple(Q[j]), tuple(Q[i])], M)
    mr.face([tuple(p) for p in P[::-1]], M); mr.face([tuple(q) for q in Q], M)


CAB_PAST, CAB_R, CAB_DZ = -0.54, -0.3, -0.15   # the cabinet: m past the walkway's end (- = short of it), m off the gantry
# line (- = toward the field), m from head height; e2 put it at R2 x 664 row 744 (inside the screen box) v R2's 637, 751


def south_end_truss(mr, at, P3, e):
    """The Warne roof's end truss where it runs on over the SW screen's tower, as photo R2 shows it from the field (13 Dec,
    1:1 at x4; R2 looks almost along it, so its width and its front face read straight off the photo, sized at the
    front's scale, ~48.6 px/m across and ~45 px/m down there, from our own truss's corners projected through R2's camera,
    we/endproj.py, and overlaid on R2 by its own z-buffer, we/idr.py): a blue-grey painted lattice (R2 51, 53, 61 in its
    shade: bluer than the black steel round it, under a light that reads green, so blue paint), 1.5 m between chord
    centres at the front (R2's front frame 655-740 = 85 px outside to outside), pulled in to 1.0 m 6% back (the front
    frame is a portal wider than the truss behind it: R2 62 px at row 650) and 0.73 m by 58% back (45 px at row 750), ~1.9 m deep at the front; its centre line 1.2 m inside the end line at the
    front, 1.5 m from 58% back (R2's column centre 10 px inside ours at row 650). Its top plane as the Warne frames': a
    centre spine and, from each front corner, a diagonal to it 1 m back (R2 rows 525-545); its bottom plane X-braced (R2
    below the box, rows 730-840). Hung in its front panel (R2 rows 552-725): two pale guy struts from the top chords'
    sides 0.75 m down, meeting on a black box 0.8 m wide, its top 1.75 m under the truss top, in two parts, 1.1 m then
    1.8 m tall, the lower swung a little toward the field (by its shape a loudspeaker line array). Near the
    walkway's end, at head height, a pale grey cabinet 0.21 x 0.58 m (R2 x 632-642, rows 738-765, beside the last head;
    by its place a floodlight control box)."""
    bf, bk, rk = e; A, tw, zs = at(bf, False); r0, r1 = A['rin'] + 0.15, rk
    M, MP, MC = 'roof_end', 'roof_pa', 'roof_cab'
    s_ = lambda r: (r - r0) / (r1 - r0)
    # past the old line's 0.9 m inside; + the end line's swing (run fascia bearing 236.6 -> 236.7 for R2's band, 13 Dec:
    # 0.174 m out at r0, 0.082 m at s 0.58, 0 at the back point) so the truss stays where it was fitted
    io = lambda r: float(np.interp(s_(r), [0.0, 0.58, 1.0], [0.474, 0.682, 0.603]))
    bt = lambda r: bf + (bk - bf) * s_(r) - math.degrees(io(r) / r)   # the centre line
    wd = lambda r: float(np.interp(s_(r), [0.0, 0.06, 0.58, 1.0], [1.5, 1.0, 0.73, 0.73]))   # e2: row 650 77 px v R2 62
    dep = lambda r: 1.9 + (1.6 - 1.9) * s_(r)
    k = max(2, int(round((r1 - r0) / 2.5)))
    rr = [r0 + (r1 - r0) * j / k for j in range(k + 1)]
    pt = lambda r, sd, lo, o=0.0: P3(bt(r) - sd * math.degrees((wd(r) / 2 + o) / r), r, zs(r) - 0.15 - (dep(r) if lo else 0.0))
    for sd in (-1, 1):   # sd +1: the inner side (lower bearing)
        top = [pt(r, sd, False) for r in rr]; bot = [pt(r, sd, True) for r in rr]
        for j in range(k):
            mr.beam(top[j], top[j + 1], 0.25, 0.25, M)
            mr.beam(bot[j], bot[j + 1], 0.25, 0.25, M)
            mr.beam(top[j] if j % 2 == 0 else bot[j], bot[j + 1] if j % 2 == 0 else top[j + 1], 0.14, 0.14, M)
        for j in range(k + 1):
            mr.beam(top[j], bot[j], 0.16, 0.16, M)
    for lo in (False, True):   # cross ties in both planes; an X in each bottom panel
        for j, r in enumerate(rr):
            mr.beam(pt(r, -1, lo), pt(r, 1, lo), 0.14, 0.14, M)
            if j < k and lo:
                mr.beam(pt(r, -1, lo), pt(rr[j + 1], 1, lo), 0.1, 0.1, M)
                mr.beam(pt(r, 1, lo), pt(rr[j + 1], -1, lo), 0.1, 0.1, M)
    # the top plane's spine, and a diagonal from each front corner to it 1 m back
    for j in range(k):
        mr.beam(pt(rr[j], 0, False), pt(rr[j + 1], 0, False), 0.14, 0.14, M)
    for sd in (-1, 1):
        mr.beam(pt(r0, sd, False), pt(r0 + 1.0, 0, False), 0.1, 0.1, M)
    # the hung box and its two guy struts
    # refit v R2 (box 673-715 x 598-728): e4 (top 1.75 m down, lower 1.8 m) gave 605-745, e5 (1.6, 1.6) 592-728; read off
    # those two (bottom 48.6 px per m of drop): 1.67 m down, lower cabinet 1.53 m
    rb = r0 + 0.6; c0 = np.array(P3(bt(rb), rb, zs(rb) - 0.15 - 1.67))
    ua = np.array(pt(rb, -1, False)) - np.array(pt(rb, 1, False))   # across the truss
    c1 = c0 + np.array([0, 0, -1.1]); out = np.array(P3(bt(rb), rb - 1.0, 0.0)) - np.array(P3(bt(rb), rb, 0.0))
    c2 = c1 + np.array([0, 0, -1.53]) + out * 1.53 * math.tan(math.radians(8))
    obox(mr, c0, c1, ua, 0.8, 0.6, MP); obox(mr, c1, c2, ua, 0.8, 0.6, MP)
    for sd in (-1, 1):  # from just outside the chords (R2 x 663 / 732 at row 552 v e4's 666 / 726)
        q = np.array(pt(rb, sd, False, 0.065)); q[2] -= 0.75
        mr.beam(tuple(q), tuple(c0 + np.array([0, 0, 0.05])), 0.06, 0.06, 'roof_strut')
    # the grey cabinet near the walkway's end (where spot() stops it, 1.7 m short of the end line), at head height,
    # on the gantry's held section as the heads are
    run = roof_run(bf); rg = gantry_r(at(bf, False, held=True)[0])
    for _ in range(3):
        bc = end_b(rg, run) - math.degrees((1.7 - CAB_PAST) / rg); Ag, _t, zg_ = at(bc, False, held=True); rg = gantry_r(Ag)
    q = np.array(P3(bc, rg + CAB_R, zg_(rg) - 1.7 + 0.65 + CAB_DZ))
    obox(mr, q + np.array([0, 0, 0.29]), q - np.array([0, 0, 0.29]), ua, 0.21, 0.15, MC)


def lamp_head(mr, P3, b, r, z, M='roof_rafter', ab=None):
    """One roof floodlight as photo R2 shows them at 1:1 (13 Dec): a lit face ~0.64 m wide and 0.70 m tall in three bright
    bands split by two slats, a dark yoke at one side, and each head aimed at its own spot on the field, so the
    faces lean at different angles down the row (R2's tilts vary lamp to lamp). The spot is fixed per lamp from its
    position (no randomness): 15-70 m in from the roof's edge, up to 20 m either side. Centre P3(b, r, z). ab: the
    bearing its aim is keyed on (a head moved onto R2's ray keeps the aim it had; default b)."""
    c = np.array(P3(b, r, z), float)
    ab = b if ab is None else ab
    k = int(round(ab * 1000)) * 2654435761 % 2 ** 32
    t1, t2 = (k % 1000) / 999.0, ((k // 1000) % 1000) / 999.0
    rt = max(5.0, r - 15.0 - 55.0 * t1); bt = ab + math.degrees((t2 * 2 - 1) * 20.0 / max(rt, 20.0))
    n = np.array(P3(bt, rt, -4.2), float) - c; n /= np.linalg.norm(n)
    # the heads R2 shows whole are aimed as R2 shows them (13 Dec, heads round 2): mcg.json roof_head_aims [[bearing,
    # nx, ny, nz]] (model axes), each fitted so the head's bands slope and its face leans on R2's camera as R2's do
    # (hd.py reads both off the photo; hfit.py projects them). No table ships: the south corner's aims were R2 corner
    # fits, reverted 13 Dec 23:49 (photo 07 reads those heads lower).
    for hb, ax_, ay_, az_ in D.get('roof_head_aims', []):
        if abs((ab - hb + 180.0) % 360.0 - 180.0) < 0.05:
            n = np.array([ax_, ay_, az_], float); n /= np.linalg.norm(n)
    u = np.cross([0.0, 0.0, 1.0], n); u /= np.linalg.norm(u); v = np.cross(n, u)
    W, H, SL, NB = 0.64, 0.70, 0.055, 3  # R2 1:1 (13 Dec, round 2, bands split at grey 235): three lit bands, two slats
    bh = (H - (NB - 1) * SL) / NB
    for i in range(NB):
        y0 = -H / 2 + i * (bh + SL); y1 = y0 + bh
        q = [c + n * 0.02 + u * x + v * y for x, y in ((-W / 2, y0), (W / 2, y0), (W / 2, y1), (-W / 2, y1))]
        nrm = np.cross(q[1] - q[0], q[2] - q[0])
        mr.face([tuple(p) for p in (q if nrm @ n > 0 else q[::-1])], 'roof_lamp')
        if i < NB - 1:   # the slat below this band: dim-lit (mb.py GLOW 0.1), fitted so slat min / lens level on R2's
            # camera is R2's median, 0.665 (heads round 2, 13 Dec: GLOW 2.0 / 0.5 / 0.1 -> 0.93 / 0.77 / 0.68)
            q = [c + n * 0.02 + u * x + v * y for x, y in ((-W / 2, y1), (W / 2, y1), (W / 2, y1 + SL), (-W / 2, y1 + SL))]
            mr.face([tuple(p) for p in (q if nrm @ n > 0 else q[::-1])], 'roof_lamp_slat')
    # the housing behind the face: its dark front shows round the face's edge
    mr.beam(tuple(c - n * 0.03), tuple(c - n * 0.35), W + 0.06, H + 0.06, M)
    s = 1 if t2 > 0.5 else -1
    yk = c + u * s * (W / 2 + 0.08)
    mr.beam(tuple(yk - v * 0.3 - n * 0.1), tuple(yk + v * 0.3 - n * 0.1), 0.08, 0.08, M)  # the yoke at one side


def gantry_r(A):
    """The lamp gantry's radius in a section (R2: the lamp row sits about 132 px under the front lip)."""
    return A['rin'] + 0.38 * (A['rout'] - A['rin'])


def south_v_truss(mr, at, P3, b, r0, M):
    """A Warne frame's truss under the sheet as photo R2 shows it from the field (1:1 crop, 13 Dec): seen from below it
    is a V running in from the front edge to the lamp gantry, and nothing of it below or behind the gantry (the old
    full-depth frame ran on to the back wall and crossed the top rows from the R2 seats). Verticals and a diagonal on
    each side every panel, cross ties under the bottom. Seen from below, a centre spine runs down the bottom from the
    front edge to the gantry, as thick as the chords, with an X of diagonals in each panel between it and each bottom
    chord; ~1.6 m panels; the top plane has the spine and X too.
    Its outline is copied from R2 (13 Dec, round 3): the edges read off the photo at 15 rows (y 490-724), fitted by
    projecting this truss through R2's camera (tools: vfit*.py, checked against the build's own z-buffer to 1-2 px):
    1.54 m wide at the front, still 1.38 m at 69% of the way in (the taper starts there, not at the front), then in to
    0.24 m at the gantry, where its end is a short box, not one point; its end 0.55 m above the gantry's girder level and
    0.3 m short of the gantry line. The front is 1.0 m deep, 0.43 m at the end: R2 can't tell 0.55 m from 1.0 m (4.25 v
    4.67 px rms), and rules out the 2.8 m drawn before (6.9 px; its front's bottom chords would show 140 px lower)."""
    A, tw, zs = at(b, False, held=True)  # held where R2 matched it (~5-7 px) before the back edge was lifted
    ra = gantry_r(A); za = zs(ra) - 1.7 + 0.55
    W0, WT, ST, WP, D0, DP = 1.54, 1.38, 0.69, 0.24, 1.0, 0.43
    z0 = zs(r0) - 0.15
    ap = np.array(pol(b, ra), float)
    # radial, or leaning as the end line does; R2 puts the leaning truss's front 0.12 deg further toward the end (its
    # front 1.1 deg from its gantry end, as measured on the photo before; the line alone gives 1.0)
    lean = end_lean(b)
    fp = np.array(pol(b + (ra - r0) * lean + (0.12 if lean else 0.0), r0), float)
    ap = ap - (ap - fp) / float(np.linalg.norm(ap - fp)) * 0.3
    ax = ap - fp; L = float(np.linalg.norm(ax)); nv = np.array([-ax[1], ax[0]]) / L
    k = max(2, int(round(L / 1.6)))
    ss = [j / k for j in range(k + 1)]

    def pt(s, sd, lo, off=0.0):  # a chord runs straight between the profile's knots: front (s 0), taper start, end (s 1)
        w = float(np.interp(s, [0.0, ST, 1.0], [W0, WT, WP]))
        z = za + (z0 - za) * (1.0 - s) - ((D0 + (DP - D0) * s) if lo else 0.0)
        q = fp + ax * s + nv * (sd * (w / 2 + off))
        return (float(q[0]), float(q[1]), z)
    # Round 2 (R2 1:1 at x6, 13 Dec). Each side's chord is two rails, as R2's border reads: an outer rail ~8 photo px
    # (0.13 m at the V's 0.0196-0.0202 m/px), a lighter gap ~4 px (0.065 m), an inner rail ~10 px (0.18 m); the outer
    # face stays where the outline fit put it (w/2 + 0.125), so the fitted outline does not move.
    OUT, INN = 0.06, -0.16    # the rails' centres from the old chord line (outer 0.13 wide, inner 0.18)
    for sd in (-1, 1):
        for lo in (False, True):
            for j in range(k):
                mr.beam(pt(ss[j], sd, lo, OUT), pt(ss[j + 1], sd, lo, OUT), 0.13, 0.25, M)
                mr.beam(pt(ss[j], sd, lo, INN), pt(ss[j + 1], sd, lo, INN), 0.18, 0.25, M)
        top = [pt(s, sd, False, OUT) for s in ss]
        bot = [pt(s, sd, True, OUT) for s in ss]
        for j in range(1, k - 1):   # the side faces' diagonals, behind the first panel's closed face
            mr.beam(top[j] if j % 2 == 0 else bot[j], bot[j + 1] if j % 2 == 0 else top[j + 1], 0.14, 0.14, M)
        for j in range(k + 1):   # the end at the gantry is a short box too
            mr.beam(top[j], bot[j], 0.16, 0.16, M)
        # the first panel's side face is closed (R2: the dark border runs unbroken down from the fascia; from the field
        # the top plane shows ~45 px above the bottom one at the front, and an open face left a pale gap between them)
        s1 = ss[1]; dm = 0.5 * ((D0) + (D0 + (DP - D0) * s1))
        m0, m1 = pt(0.0, sd, False, OUT), pt(s1, sd, False, OUT)
        mr.beam((m0[0], m0[1], m0[2] - D0 / 2), (m1[0], m1[1], m1[2] - (D0 + (DP - D0) * s1) / 2), 0.04, dm + 0.25, M)
    for s in ss:
        mr.beam(pt(s, -1, True, INN), pt(s, 1, True, INN), 0.14, 0.14, M)
        mr.beam(pt(s, -1, False, INN), pt(s, 1, False, INN), 0.14, 0.14, M)
    # the front's bottom tie is a deep header (R2: a dark band across the V at rows 525-535; a 0.14 m tie left the sheet
    # showing pale between it, row 525, and the top plane's first tie, row 520): 0.32 m deep, ~49 px/m there
    mr.beam(pt(0.0, -1, True, INN), pt(0.0, 1, True, INN), 0.14, 0.32, M)
    # plan bracing, R2's fishbone (no X's): the centre spine in both planes; in the bottom plane three diagonals a side,
    # each from a spine node up and out to the inner rail (spine nodes at s 0.246 / 0.585 / 0.87, from R2's photo rows
    # 582 / 657 / 720; rail ends screen-left s 0.02 / 0.32 / 0.48, screen-right 0.044 / 0.33 / 0.64, from rows 522 / 595 /
    # 630 and 540 / 605 / 672, read through R2's camera); in the top plane one diagonal in the first panel, screen-left
    # rail at s 0.163 (row 515) up to the spine's front (row 476)
    for lo in (True, False):
        for j in range(k):
            mr.beam(pt(ss[j], 0, lo), pt(ss[j + 1], 0, lo), 0.25, 0.25, M)
    for sn, cl, cr in ((0.246, 0.02, 0.044), (0.585, 0.32, 0.33), (0.87, 0.48, 0.64)):
        for sd, sc in ((1, cl), (-1, cr)):
            mr.beam(pt(sn, 0, True), pt(sc, sd, True, INN), 0.14, 0.14, M)
    mr.beam(pt(0.163, 1, False, INN), pt(0.0, 0, False), 0.14, 0.14, M)
    # the spine carries on down through the gantry (R2: from the truss's end, row ~744, through the walkway to row ~820,
    # then curving screen-left to ~x 110, row 845, under the walkway; ~46 px/m down and ~50 px/m across there): to the
    # gantry line at its floor, 1 m on under it, then the curve, 0.45 m out at 1.5 m under the floor
    zg = za - 0.55; g = ap + ax / L * 0.3
    sp = [pt(1.0, 0, True), (float(g[0]), float(g[1]), zg - 0.5)]
    for dz, o in ((-1.5, 0.0), (-1.75, 0.1), (-1.9, 0.25), (-2.0, 0.45)):
        q = g + nv * o; sp.append((float(q[0]), float(q[1]), zg + dz))
    for a_, b_ in zip(sp, sp[1:]):
        mr.beam(a_, b_, 0.25, 0.25, M)
    # the dark box the spine curls into, under the walkway (R2 x 72-140, rows 810-905, 13 Dec; ~46 px/m down, ~50 px/m
    # across there): a block 1.3 m wide (along the walkway) and 0.8 m tall, its top 1.85 m under the gantry line, centred
    # on the spine's end; a 0.8 m block above its screen-left half from 1.24 m down; a tapered bottom 0.65 m deep to a 0.3 m
    # neck. R2 shows one frame, so only the frames mcg.json roof_walk_boxes lists; 0.8 m deep (unseen). No list ships (14 Dec
    # 00:13 revert of corner-only R2 fits, kept 00:26): photo 07 shows one short pale box under the head row at frame 228.8
    # (x 1260-1270, y 357-361 of its 1600 frame), not R2's tall dark one; that pale box is not modelled yet.
    if any(abs((b - wb + 180.0) % 360.0 - 180.0) < 0.3 for wb in D.get('roof_walk_boxes', [])):
        n3 = (float(nv[0]), float(nv[1]), 0.0)
        at3 = lambda o, z: tuple(float(c) for c in (*(g + nv * o), z))
        obox(mr, at3(0.45, zg - 1.85), at3(0.45, zg - 2.65), n3, 1.3, 0.8, 'roof_pa')
        obox(mr, at3(0.77, zg - 1.24), at3(0.77, zg - 1.85), n3, 0.8, 0.8, 'roof_pa')  # top: R2 is dark from row ~783 up to the
        # walkway (grey 28-35 v box 23-25): the block's top is not separable from the walkway's shadow there, so left at e4's
        rd = np.array(n3); fw2 = np.array([-n3[1], n3[0], 0.0])
        ring = lambda c, w, d: [np.array(c) + rd * x * w / 2 + fw2 * y * d / 2 for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        P_, Q_ = ring(at3(0.77, zg - 2.65), 0.65, 0.8), ring(at3(0.53, zg - 3.3), 0.3, 0.3)
        for i in range(4):
            j = (i + 1) % 4; mr.face([tuple(P_[i]), tuple(P_[j]), tuple(Q_[j]), tuple(Q_[i])], 'roof_pa')
        mr.face([tuple(q) for q in Q_], 'roof_pa')


def end_lean(b):
    """How far a Warne frame's truss leans, in deg of bearing per metre from its point on the gantry out to its front:
    0 (radial), or, for the last frame before a roof_over_screen run's skewed end line (the run starts within 8 deg past
    b), the end line's own lean (236.6 at the front to 234.65 at r 120: 0.10 deg/m). Photo R2 1:1 (13 Dec): that
    truss's front sits 1.1 deg toward the end from its point at 228.8 (the model: 0.94); parallel to the end line in
    plan would be only 0.39, as the radial turns 7 deg between them. Ships only when mcg.json sets roof_end_lean: it is
    unset, since the lean was an R2 fit on the one corner frame that photos 05/07 do not back (Ground Orchestrator, 14 Dec
    00:13: a corner-only R2 fit not backed by 05/07 is reverted), so every Warne frame is radial."""
    if not D.get('roof_end_lean'):
        return 0.0
    for run in D.get('roof_over_screen', []):
        b0, b1, rmax, bk, rk = run
        if 0.0 < b0 - b < 8.0:
            return (b1 - bk) / (rk - periodic(D['roof_inner'])(b1)[0])
    return 0.0


def south_gantry(mr, at, P3, deep):
    """The Warne roof's lamp gantry (photo R2, 2022): a black lattice girder hung across the trusses at the roof's middle
    depth, level with their bottom chords, a walkway rail on it, and a bank of floodlights along it facing the field,
    about 0.65 m wide, 0.55 m tall and every 1.2 m (12 across the 13 m between two frames), none inside a truss, each
    bay's row centred between its frames."""
    s0, s1 = D['roof_steps']; M = 'roof_rafter'
    def spot(b):
        A, tw, zs = at(b, False, held=True)  # held: the row matched R2 (3-7 px) before the back edge was lifted
        rg = A['rin'] + 0.38 * (A['rout'] - A['rin'])  # R2: the lamp row sits about 132 px under the front lip
        run = roof_run(b)  # in a roof_over_screen run it stops 1.7 m short of the end line (inside the end truss)
        ok = south(b) and not roofless(b) and not (abs(b - s0) < 0.8 or abs(b - s1) < 0.8) and rg < A['rout'] - 0.5 \
            and (run is None or (end_b(rg, run) - b) * math.pi / 180 * rg > 1.7)
        return ok, rg, zs(rg) - 1.7

    # The walkway as R2 shows it at 1:1 (13 Dec, photo px at 0.0213 m/px from the 0.64 m heads): an open railing, the heads
    # on its top rail (0.33 m under a head's middle), a knee rail 0.78 m under, the floor 1.15 m under, a post at every
    # step (R2 ~1.3 m) and nothing below the floor. zg + 0.65 is a head's middle, so: top rail zg + 0.25, knee zg - 0.13,
    # floor zg - 0.5. The diagonals in the front railing are laid per run below (R2: each runs ~1.75 m).
    TOP, KNEE, FLOOR, FR, BK = 0.25, -0.13, -0.5, -0.45, 0.45
    # where heads sit on R2's own rays (mcg.json roof_head_set), the front top rail keeps R2's 0.33 m under their middles:
    # left heads 4-6 sank onto their rays (13 Dec) and the rail at zg + 0.25 crossed their bottom bands (ray test on the
    # round 2 frame: 43-63 dark px in each head's lit outline on this rail); R2 shows them whole
    hsets = [(b0, b1, sorted((hb, hz) for hb, hr, hz, k in put)) for b0, b1, put in D.get('roof_head_set', []) if south(b0)]
    def top_z(b, z):  # the front top rail's height at bearing b: zg + TOP, or 0.33 m under the set heads' middles there
        for b0, b1, hs in hsets:
            if b0 <= b <= b1:
                return min(z, float(np.interp(b, [h[0] for h in hs], [h[1] for h in hs])) - 0.33)
        return z
    def walk(p, q):  # one length of walkway between two points (b, rg, zg)
        (pb, pr, pz), (b, rg, zg) = p, q
        mr.beam(P3(pb, pr, pz + FLOOR), P3(b, rg, zg + FLOOR), 0.9, 0.06, M)          # the floor (grating)
        # the girder under the floor (R2 1:1 x6, 13 Dec: the band under the walkway runs ~19 photo px, rows 776-795 at x
        # 225, ours 11 px, 778-787): 0.3 m deep under the floor, at ~45 px/m there
        mr.beam(P3(pb, pr, pz + FLOOR - 0.15), P3(b, rg, zg + FLOOR - 0.15), 0.3, 0.3, M)
        for dr in (FR, BK):
            t0, t1 = (top_z(pb, pz + TOP), top_z(b, zg + TOP)) if dr == FR else (pz + TOP, zg + TOP)
            mr.beam(P3(pb, pr + dr, t0), P3(b, rg + dr, t1), 0.07, 0.07, M)    # top rail
            mr.beam(P3(pb, pr + dr, pz + KNEE), P3(b, rg + dr, zg + KNEE), 0.05, 0.05, M)  # knee rail
            mr.beam(P3(pb, pr + dr, pz + FLOOR), P3(b, rg + dr, zg + FLOOR), 0.05, 0.15, M)  # the floor's edge
            mr.beam(P3(b, rg + dr, zg + FLOOR), P3(b, rg + dr, t1), 0.06, 0.06, M)     # a post

    b, prev, pts = 0.0, None, []
    while b < 360.0:
        ok, rg, zg = spot(b)
        if ok and prev is not None:
            walk(prev, (b, rg, zg))
        if ok:
            pts.append((b, rg))
        prev = (b, rg, zg) if ok else None
        b += math.degrees(1.2 / rg)
    # the heads: centred in each bay between two frames, 1.2 m apart, none within 1.1 m of a frame. R2 1:1 (13 Dec): on a
    # 1.2 m grid counted from bearing 0 they ran 4-20 px off R2's; centred they sit within R2's own uneven gaps (1.0-1.4 m).
    # Where the photo shows a whole bay its head count is copied: mcg.json roof_heads [[the bay's first frame, heads]].
    runs = []
    for pb, pr in pts:
        if runs and pb - runs[-1][1] < math.degrees(1.3 / pr):
            runs[-1][1] = pb
        else:
            runs.append([pb, pb])

    def edge(a, b):  # spot a in the run, b past its end: the run's true end between them (to ~1 mm)
        for _ in range(24):
            m = 0.5 * (a + b)
            a, b = (m, b) if spot(m)[0] else (a, m)
        return a
    for ru in runs:  # the walkway runs on to its run's true ends, not just to the last 1.2 m step (R2: up to the end frame)
        for j, sg in ((0, -1), (1, 1)):
            b0 = ru[j]; b1 = edge(b0, b0 + sg * math.degrees(1.2 / spot(b0)[1]))
            if abs(b1 - b0) * math.pi / 180 * spot(b0)[1] > 0.05:
                p, q = (b0, *spot(b0)[1:]), (b1, *spot(b1)[1:])
                walk(*((q, p) if sg < 0 else (p, q)))
            ru[j] = b1
    for s, e in runs:  # the front railing's diagonals, floor to top rail and back, each ~1.75 m along (R2 1:1)
        rm = spot(0.5 * (s + e))[1]; n = max(1, round(math.radians(e - s) * rm / 1.75))
        for i in range(n):
            b0, b1 = s + (e - s) * i / n, s + (e - s) * (i + 1) / n
            (_, r0, z0), (_, r1, z1) = spot(b0), spot(b1)
            za, zb_ = (z0 + FLOOR, top_z(b1, z1 + TOP)) if i % 2 == 0 else (top_z(b0, z0 + TOP), z1 + FLOOR)
            mr.beam(P3(b0, r0 + FR, za), P3(b1, r1 + FR, zb_), 0.05, 0.05, M)
    # mcg.json roof_heads (a bay's head count) ships empty: R2's 8 at 228.8 was reverted (14 Dec 00:13; photo 07 reads ~10
    # smaller heads there), so every bay's count comes from its span
    count ={round(f, 1): n for f, n in D.get('roof_heads', [])}
    heads = []
    frames = sorted(d % 360 for d in deep)
    for s, e in runs:
        rr = at(0.5 * (s + e), False, held=True)[0]; rm = rr['rin'] + 0.38 * (rr['rout'] - rr['rin'])
        clr = math.degrees(1.1 / rm); sp = math.degrees(1.2 / rm)
        inside = [d for d in frames if s - clr < d < e + clr]
        for lo, hi in zip([None] + inside, inside + [None]):
            a = s if lo is None else max(s, lo + clr)
            z = e if hi is None else min(e, hi - clr)
            if z < a:
                continue
            n = count.get(round(lo, 1)) if lo is not None else None
            n = n or int(math.radians(z - a) * rm / 1.2 + 1e-6) + 1
            for i in range(n):
                bh = 0.5 * (a + z) + sp * (i - (n - 1) / 2)
                A, tw, zs = at(bh, False, held=True)
                rg = A['rin'] + 0.38 * (A['rout'] - A['rin'])
                # a head on the walkway's front edge, 0.2 m higher than v1 (R2 1:1: the row read 0-6 px low)
                heads.append((bh, rg - 0.47, zs(rg) - 1.7 + 0.65, bh))
    place_heads(mr, P3, heads, M)


def place_heads(mr, P3, heads, M='roof_rafter'):
    """Build the roof heads [(b, r, z, aim bearing)]. (13 Dec, ruled by the Ground Orchestrator) where photo R2 shows a
    run of heads whole, each sits on R2's own ray: mcg.json roof_head_set [[b0, b1, [[b, r, z, k], ...]]] drops the
    generated heads in b0..b1 and places the listed ones (model axes, face centre; lt/heads.py reads R2's blobs and
    back-projects them on the reference camera); k picks the dropped head (in bearing order) whose aim it keeps, -1 =
    its own. Only the north run ships; the south run b 231.3-234.6 was an R2 corner fit, reverted 13 Dec 23:49."""
    for b0, b1, put in D.get('roof_head_set', []):
        if not any(b0 <= h[0] % 360 <= b1 for h in heads): continue
        gone = sorted(h for h in heads if b0 <= h[0] % 360 <= b1)
        heads = [h for h in heads if not b0 <= h[0] % 360 <= b1]
        heads += [(b, r, z, gone[k][3] if 0 <= k < len(gone) else b) for b, r, z, k in put]
    for bh, r, z, ab in heads:
        lamp_head(mr, P3, bh, r, z, M, ab)


def in_screen(b):
    return any(S['b0'] <= b % 360 <= S['b1'] for S in D.get('screens', []))


def roof_run(b):
    """The run of mcg.json roof_over_screen [b0, b1, rmax, bk, rk] covering bearing b, or None. Photo R2 (2022): the
    Warne roof runs on in front of the SW screen's glass tower, its sheet, trusses and lamp gantry with it, and ends on a
    straight line in plan, not a radial one: from its fascia at b1 (236.6, R2 x 762 on the fascia's ray) back to (bk, rk)
    (234.65 at r 120, R2 x 715), so it leans back over the tower as in the photo (a radial end leans the other way).
    rmax holds its back edge where the bowl's (125 m) is, not the screen's deeper back."""
    for run in D.get('roof_over_screen', []):
        if run[0] <= b % 360 <= run[1]: return run
    return None


def end_line(run):
    """A roof_over_screen run's end line sampled from its fascia point to its back point: (bearings, radii), bearing
    rising"""
    a = pol(run[1], periodic(D['roof_inner'])(run[1])[0]); k = pol(run[3], run[4])
    p = [(a[0] + s * (k[0] - a[0]), a[1] + s * (k[1] - a[1])) for s in np.linspace(0, 1, 61)]
    bs = [math.degrees(math.atan2(x, y)) % 360 for x, y in p]; rs = [math.hypot(x, y) for x, y in p]
    return bs[::-1], rs[::-1]


def end_r(b, run):
    """The radius the roof stops at, at bearing b, on a run's end line (inf before the line, 0 past the fascia)"""
    bs, rs = end_line(run)
    if b % 360 <= bs[0]: return 1e9
    if b % 360 >= bs[-1]: return 0.0
    return float(np.interp(b % 360, bs, rs))


def end_b(r, run):
    """The end line's bearing at radius r"""
    bs, rs = end_line(run)
    return float(np.interp(r, rs[::-1], bs[::-1]))


def roofless(b):
    """A bearing the screen box replaces the roof at (in a screen, not in a roof_over_screen run)."""
    return in_screen(b) and roof_run(b) is None


def sec_over(A, cut=True):
    """Section A as the roof builds it: inside a roof_over_screen run its back edge capped at the run's rmax, the top and
    underside planes kept (so the sheet runs on flush with its neighbours); cut=True also stops it on the run's end line,
    the planes still kept.
    No cut at the screen's face (13 Dec): R2's roof runs on in front of the tower to its end line, and the strip between
    the end truss's outer chord and that line is R2's dark END BAND (17-22 px wide). Cut 0.3 m short of the screen face,
    the band was gone (roof edge 9-18 px inside R2's band / glass edge, rows 600-720) and a straddling strip left a sky
    slot; run to the end line it sits within 0-6 px (rows 600-720), and the part past the face lies inside the closed
    screen box (sheet 31-32.6 m, box 24-42 m) until that box is refitted to R2's tower."""
    run = roof_run(A['b'])
    if run is None: return A
    rin, rout = A['rin'], min(A['rout'], run[2])
    rc = end_r(A['b'], run)
    e0, e1 = A['ed']
    if A['rout'] > rout:  # cap: the same planes as a section whose back edge is rmax
        f = (rout - rin) / (A['rout'] - rin); FI = fi(A['b']); e0, e1 = e0 * f, FI + (e1 - FI) * f
    if cut and rc < rout:
        f = (rc - rin) / (rout - rin); FI = fi(A['b']); e0, e1, rout = e0 * f, FI + (e1 - FI) * f, rc
    return dict(A, rout=rout, ed=(e0, e1))


def roof_ends():
    """The roof's end trusses against each screen: a bearing 0.5 deg short of the screen, or, where a roof_over_screen
    run carries the roof on, a truss along its end line 0.9 m inside it (R2: the lattice runs down the roof's end, its
    dark box hung in it), as (front bearing, back bearing, back radius)."""
    out = []
    for S in D.get('screens', []):
        for e, sg in ((S['b0'], -1), (S['b1'], 1)):
            run = roof_run(e)
            if run and sg < 0:
                r0 = periodic(D['roof_inner'])(run[1])[0] + 0.15; r1 = run[4] - 0.3
                out.append((end_b(r0, run) - math.degrees(0.9 / r0), end_b(r1, run) - math.degrees(0.9 / r1), r1))
            else:
                out.append(e + sg * 0.5)
    return out


def end_mid(e):
    """An end truss's bearing (its middle bearing, for a skewed one)"""
    return e if not isinstance(e, tuple) else 0.5 * (e[0] + e[1])


def wall_lamps(mr, secs, n, STEP):
    """The round lamps on the Warne stand's back wall in the roof's end bay (photo R2, 2022: three white discs on the
    grey wall between the top row's seat backs and the roof's underside, 0.24, 0.47 and 0.70 of the way from the last
    truss line (wall_lamps b0) to the SW tower's near face (the screen's b0), each 28 px of that 535 px bay: 0.6 m).
    Lit by day (roof_lamp, as the gantry's). None where the top row's backs leave the wall under 0.7 m (no wall).
    No table ships (13 Dec 23:49 revert of R2's corner fits; it built nothing on the unthinned roof)."""
    W = D.get('wall_lamps')
    if not W: return
    b0 = W['b0']; e = min([S['b0'] for S in D.get('screens', []) if S['b0'] > b0] or [b0])
    rd = W.get('d', 0.6) / 2
    for f in W['f']:
        b = b0 + f * (e - b0); i = b / STEP; ia = int(math.floor(i)); t = i - ia
        A, B = secs[ia % n], secs[(ia + 1) % n]
        lerp = lambda k, j: A['S'][k][j] + t * (B['S'][k][j] - A['S'][k][j])
        rw, zb, zt = lerp(11, 0), lerp(11, 1), lerp(12, 1)
        lo = zb + W.get('back', 0.9)  # the top row's seat backs
        if zt - lo < 2 * rd + 0.1: continue
        zc = 0.5 * (lo + zt); rl = rw - 0.03; u = np.array(pol(b + 90, 1.0))  # along the wall
        c = np.array([*pol(b, rl), zc]); k = 16
        pts = [tuple(c + np.array([*(u * rd * math.cos(2 * math.pi * j / k)), rd * math.sin(2 * math.pi * j / k)])) for j in range(k)]
        nrm = np.cross(np.subtract(pts[1], pts[0]), np.subtract(pts[2], pts[0]))
        mr.face(pts if nrm[:2] @ (-np.array(pol(b, 1.0))) > 0 else pts[::-1], 'roof_lamp')


def roof_strip(mr, at):
    """The dotted line of small lights under the Warne roof's back edge (R2 photo, 2022: photo px (147,826) to (585,854),
    under the walkway). 13 Dec, 43fdc94f 16:02: R2's rays through each dot land on the roof's back underside
    (roof_soffit_s3) near its back edge, in front of the stand's wall, so the row hangs there. Copied from R2 dot by dot
    (we/u2: 67 dots on a 6.0 px pitch, 4 px wide at half max; each ray traced onto the underside): the bearings b, one lamp
    each, 0.10 m long (0.144 m apart where R2 has no gap; R2's dark lamp and its gaps are kept), on a straight line in plan
    (r = r1 * b + r0, rms 0.03 m); one larger lamp at the left end (8 px: 0.19 m). Each a small face looking down 3 cm
    under the sheet (y: the underside's height there, measured from the model; zs() runs 4-10 cm above it at the back).
    Its own material (roof_strip), so the night's lamp glows stay on the floodlights. (Was 0.1 m lamps every 0.3 m on the
    wall's top edge: none built, the wall too short.) No table ships: its height was tied to the R2-fitted underside,
    reverted 13 Dec 23:49 (photo 07 sees none of it; 05 does not frame it)."""
    U = D.get('roof_strip')
    if not U: return
    (r1, r0), sz, z = U['r'], U['size'], U['y'] - 0.03
    def lamp(b, along, across):
        r = r1 * b + r0
        c = np.array([*pol(b, r), z]); u = np.array([*pol(b + 90, 1.0), 0.0]) * along / 2
        v = np.array([*pol(b, 1.0), 0.0]) * across / 2
        pts = [c - u - v, c + u - v, c + u + v, c - u + v]
        nrm = np.cross(pts[1] - pts[0], pts[2] - pts[0])
        mr.face([tuple(p) for p in (pts if nrm[2] < 0 else pts[::-1])], 'roof_strip')  # facing down
    for b in U['b']:
        lamp(b, sz[0], sz[1])
    if U.get('end'):
        lamp(U['end'][0], U['end'][1], sz[1])


def tower_r(S, T):
    """a stair tower's front and back radius: its front on the housing's face plane, its back tower_d behind it. (j3) Not
    out at the top tier's lip (j2's T[4]): R2's towers stand flush with the screen's frame, the right one over the
    seats from the face's foot, the left one on down to the ground, and the lip-line front hung over the score"""
    # (b2r2) on the mid bearing still, not the face's measured facing (screens_all): R2's towers kept their fitted spots
    # (turned with the face, the short tower's glass foot fell 17 display px and its glass moved 10 px right of the photo's)
    bc = 0.5 * (S['hb0'] + S['hb1']); hb = S['hb0'] if T[0] < bc else S['hb1']
    # (sb r3b, 43fdc94f 07:35 #3) on the face line: the towers moved back with the face (2.5 m city end, 3.33 m Punt
    # Road), flanking the screen as before instead of standing in front of it (tower_rf, the old line, if given)
    r0 = S.get('tower_rf', S['rf']) / math.cos(math.radians(hb - bc)) - 0.3
    # (b2) the short tower on the seats its own depth where measured (R2's right column: its dark side ~24 display px,
    # ~3.5 m, v the game's 7.3 m at 50 px)
    d = S.get('short_d', S['tower_d']) if T[2] > 0 else S['tower_d']
    return (T[4] if len(T) > 4 else r0), r0 + d


# (C, 43fdc94f 18:05 A / 18:4x) the SW short tower's outer (north) end on R2's skewed line: the roof builder's new end
# truss, front b 251.29 at r 105 -> back b 248.88 at r 138.5 (b 250.13 at the tower's front r 120.9, 249.88 at its back
# r 124.4; it was radial at 249.92). Geometry only: its panels keep scr_frame until the paint step after the light
SW_END_LINE = ((105.0, 251.29), (138.5, 248.88))


def sw_end_b(r):
    (ra, ba), (rb, bb) = SW_END_LINE; return ba + (r - ra) * (bb - ba) / (rb - ra)


TWR_ATLAS = (3.9, 3.17)  # (b1) paint5 twr_front: the SW tower's front width, then the short tower's (m)
TWR_TOP = 41.42  # (b2) paint5 twr_front's top (z 6.3 at its foot): R2's glass to 41.0, dark to the louvre tile's first dark band
# (i13, 43fdc94f 22:07 #2) the SW tower's LEFT edge over its glass: R2's sky edge runs x 728 -> 691 down rows 152-440
# (display 364 -> 346, y 76-220), the game's stood upright at 677. Cast on the tower's front (r 120.89, b3/tower_fit.py):
# b 233.920 at z 40.41 rising 0.0696 deg/m to 234.32 at z 46.29, level above (49 rows, worst 0.05 deg). Its left side
# (front, side, back, top, corner column) is cut on that line from z 40.41 up; under it the tower as it was
SW_TWR_LEAN = (40.41, 233.920, 0.0696, 46.29)


def sw_twr_bl(z):  # the SW tower's left bearing at height z over SW_TWR_LEAN's foot
    zk, bk, k, zt = SW_TWR_LEAN; return bk + k * (min(z, zt) - zk)


def screen_setback(mb, F, front, S, ea, eb, rf, zr):
    """(sb r3, roof 6be6c9b3, 15 Dec; the orchestrator's round-3 list 06:58) The face set back under its own flat roof
    slab, in the housing's frame (screens_all's F). The slab: its front 24.2 m out from the turf's edge (front_d), its
    top over the whole housing at z (46 m over the turf), its front edge t deep; tapering symmetric about its own centre
    line (ec) from front_w at its front to pole_w at the pole line (pole_d), its sides straight; no roof in front of it.
    Its underside level (zU) out to the face, a header there from the frame's top rail up to it. Two beams under it from
    the LED's thirds straight out, flush at the front edge and beam_dz[1] deep at the face (R2 members' ends), running
    on down the header as strips; a light bar on the header's top (bar_d in front of the face, bar_dz under the
    underside), between the beams. Clear glass side walls from glass_back behind the slab's front corner to the face
    (they end at the face): the back post on the slab's edge, the front post at glass_front_e (R2's eye, r3b), in bays
    of about `bay` m (07), rails every rail_pitch, the foot cheek_z0 (one or per wall). SW: 07 x R2 x the overhead and
    pointer reads (board v2); NE: the same build on its own numbers (front 22.0, pole line 27.2), not measured."""
    SB_ = S['setback']; zT = SB_['z']; zU = zT - SB_['t']
    dS, dP, EC = SB_['front_d'], SB_['pole_d'], SB_['ec']
    hw = lambda d: 0.5 * (SB_['front_w'] + (SB_['pole_w'] - SB_['front_w']) * (d - dS) / (dP - dS))
    edges = (lambda d: EC - hw(d), lambda d: EC + hw(d))  # the slab's left and right side edges at depth d
    eL, eR = (E(dS) for E in edges); eLb, eRb = (E(rf) for E in edges)
    # the slab: its top (behind the face the housing's own, screens_all), the front edge, its sides, the underside
    mb.face([F(eL, dS, zT), F(eR, dS, zT), F(eRb, rf, zT), F(eLb, rf, zT)][::-1], 'scr_frame')
    front(eL, eR, zU, zT, 'scr_frame', d=dS)
    for ef, eb_ in ((eL, eLb), (eR, eRb)):
        q = [F(ef, dS, zU), F(eb_, rf, zU), F(eb_, rf, zT), F(ef, dS, zT)]; mb.face(q, 'scr_frame'); mb.face(q[::-1], 'scr_frame')
    # (sb r3b, fault 3) R2: the bays under the slab read lighter than the beams and the header under them (photo 49 v 31
    # over the face, the game's 25 v 42): the underside steel-dark, the header and beams the black of the openings
    mb.face([F(eL, dS, zU), F(eR, dS, zU), F(eRb, rf, zU), F(eLb, rf, zU)], 'scr_frame')  # the underside, facing down
    front(ea, eb, zr, zU, 'scr_dark')                             # the header over the frame's top rail, to the underside
    front(ea, eLb, zU, zT, 'scr_frame'); front(eRb, eb, zU, zT, 'scr_frame')  # the housing top's front past the slab's sides
    # (sb r3g, 43fdc94f 19:29 #1) the louvred band outboard of each side of the slab, its front to the face: R2's two
    # "bays" at the top corners are this band seen end-on (its slats stacked as bars), 07 shows its slats from below
    # running back over the left glass wall. R2 on the underside plane (zU), offset-corrected, both sides alike within
    # 0.1 m: 3.25 m wide out from the slab's side edge (a 0.4 m dark strip by the slab, slats 2.05 m, an outer frame
    # 0.8 m); slats ~0.7 m deep, a single then four pairs 3.52 m apart, over the 16.9 m from R2's front edge (d 106.1)
    # to the face. Painted on that span (paint5 scr_corner) and mapped front (dS) to face (rf), so a move of the slab's
    # front line (front_d; the stands read it ~1 m further out) stretches it to R2's. Its front and outer edges the
    # slab's thickness (zU to zT), its top the slab's
    BW_ = 3.25
    for s_, E in ((-1, edges[0]), (1, edges[1])):
        eO = lambda d, E=E, s_=s_: E(d) + s_ * BW_
        (a0, a1), (b0, b1) = sorted((E(dS), eO(dS))), sorted((E(rf), eO(rf)))
        uv = [(1, 1), (0, 1), (0, 0), (1, 0)] if s_ < 0 else [(0, 1), (1, 1), (1, 0), (0, 0)]  # u 0 by the slab, v 1 at the front
        mb.face([F(a0, dS, zU), F(a1, dS, zU), F(b1, rf, zU), F(b0, rf, zU)], 'scr_corner', uv=uv)  # its underside, facing down
        mb.face([F(a0, dS, zT), F(a1, dS, zT), F(b1, rf, zT), F(b0, rf, zT)][::-1], 'scr_frame')    # its top
        front(a0, a1, zU, zT, 'scr_frame', d=dS)                                                       # its front edge
        q = [F(eO(dS), dS, zU), F(eO(rf), rf, zU), F(eO(rf), rf, zT), F(eO(dS), dS, zT)]; mb.face(q, 'scr_frame'); mb.face(q[::-1], 'scr_frame')
    # the two beams from the LED's thirds straight out to the front edge, flush at the front, deeper at the face; R2's
    # dark columns run on down the header to the LED's top: a strip each, 0.25 m proud
    (dz0, dz1), bw = SB_['beam_dz'], SB_['beam_w']; lL, lR = EC - S['led_w'] / 2, EC + S['led_w'] / 2
    eBm = [lL + (lR - lL) * k / 3 for k in (1, 2)]
    # (sb r3c, 43fdc94f 08:05 #3) upright as R2: each beam runs out on R2's sight line through its face end (beam_eye, R2's
    # eye in this frame), so R2 sees it edge-on as an upright post (round 3b's beams straight out read slanted, ~35 px)
    ey, dy = SB_.get('beam_eye', (0.0, -1e9))
    eAt = lambda e, d: ey + (e - ey) * (d - dy) / (rf - dy)
    for e in eBm:
        eF_ = eAt(e, dS)
        for s_ in (-1, 1):
            q = [F(eF_ + s_ * bw / 2, dS, zU - dz0), F(e + s_ * bw / 2, rf, zU - dz1), F(e + s_ * bw / 2, rf, zU), F(eF_ + s_ * bw / 2, dS, zU)]
            mb.face(q, 'scr_dark'); mb.face(q[::-1], 'scr_dark')
        mb.face([F(eF_ - bw / 2, dS, zU - dz0), F(eF_ + bw / 2, dS, zU - dz0), F(e + bw / 2, rf, zU - dz1), F(e - bw / 2, rf, zU - dz1)], 'scr_dark')
        e0, e1, dp = e - bw / 2, e + bw / 2, rf - 0.25
        front(e0, e1, zr, zU - dz1, 'scr_dark', d=dp)
        for ea_, eb_ in ((e0, e0), (e1, e1)):
            q = [F(ea_, dp, zr), F(eb_, rf, zr), F(eb_, rf, zU - dz1), F(ea_, dp, zU - dz1)]; mb.face(q, 'scr_dark'); mb.face(q[::-1], 'scr_dark')
        mb.face([F(e0, rf, zr), F(e1, rf, zr), F(e1, dp, zr), F(e0, dp, zr)], 'scr_dark')
    # (sb r3b, fault 3) the light bar where the underside meets the face (R2: a pale band 12 px, 0.29 m, on the header's
    # top, 245 px under the front edge v the 4.1 m-out bar's 174), in three lengths between the beams' strips
    db_ = rf - SB_['bar_d']; zb_lo, zb_hi = zU - SB_['bar_dz'][0], zU - SB_['bar_dz'][1]
    cuts = [ea] + [v for e in eBm for v in (e - bw / 2, e + bw / 2)] + [eb]
    for e0, e1 in zip(cuts[::2], cuts[1::2]):
        front(e0, e1, zb_lo, zb_hi, 'steel_galv', d=db_)   # (sb r3b) R2 reads the bar ~60 v scr_frame's 42: galvanised
        mb.face([F(e0, db_, zb_lo), F(e1, db_, zb_lo), F(e1, rf, zb_lo), F(e0, rf, zb_lo)], 'scr_frame')
    # the glass side walls: CLEAR glass (07: the sky shows through its panes) in a dark frame from glass_back behind the
    # slab's front corner to the face (they end at the face); see-through so the score reads through it from the wings
    # (scr_cheek, blended). (sb r3b, 43fdc94f 07:35 #1) Off the slab's edge line: each back post stays on the slab's edge
    # at the face, each front post (glass_front_e) on the line from R2's eye (r2gc3) through it, so from R2 both walls
    # stand edge-on 23 px outside the LED's edges, equal each side, as the photo's dark strips; Punt Road from the same eye
    # placed on its own LED. Rails every rail_pitch; the SW left wall's foot down to the LED's foot (cheek_z0 per wall,
    # #4: 07 shows it run down to the lower roof, pale)
    dG = dS + SB_['glass_back']
    cz = SB_['cheek_z0'] if isinstance(SB_['cheek_z0'], list) else [SB_['cheek_z0']] * 2
    # (sb r3b, 43fdc94f 07:35 #1) a wall's front post may stand further back on the same plan line (R2's sight line, so
    # R2 is unchanged): glass_front_d per side, else the round-3 line dG (photo 1 sets the city end right wall's)
    fd = SB_.get('glass_front_d') or [dG, dG]
    for side_, E in enumerate(edges):
        eF, eB = SB_['glass_front_e'][side_], E(rf); cz0 = cz[side_]; d0 = max(dG, fd[side_])
        W_ = lambda d: eF + (eB - eF) * (d - dG) / (rf - dG)
        nr = max(1, round((zU - cz0) / SB_['rail_pitch'])); nc = max(1, round((rf - d0) / SB_['bay']))
        mb.face([F(W_(d0), d0, cz0), F(W_(rf), rf, cz0), F(W_(rf), rf, zU), F(W_(d0), d0, zU)], 'scr_cheek')
        for i in range(nc + 1):                         # the uprights (the front one the corner post)
            d = d0 + (rf - d0) * i / nc; w = 0.3 if i in (0, nc) else 0.12
            mb.beam(F(W_(d), d, cz0), F(W_(d), d, zU), w, w, 'scr_frame')
        for j in range(nr + 1):                         # the rails, level
            z = cz0 + (zU - cz0) * j / nr; w = 0.12 if 0 < j < nr else 0.3
            mb.beam(F(W_(d0), d0, z), F(W_(rf), rf, z), w, w, 'scr_frame')


def screens_all(col):
    """The two video screens, from photo R2's own spot (its LED face, 25.2 x 13.2 m, sets the scale): a flat housing
    built into the stand's top, about three seat bays wide. The face in a dark steel frame, open dark bays over it
    behind a ledge, mullions at thirds, up past the roof line; a stair tower each side, louvred at the top and glazed
    below; the clad back sloping down behind, and five posts (or the flagpoles) on top. In the housing's own frame:
    e across it (bearing increasing), d out from the centre along its middle bearing."""
    mb = MB('screens')
    for S in D['screens']:
        # (b2r2) the face plane's own facing where measured: R2's face top, face foot and housing top all fall to the right
        # (photo display +17, +10, +18 px per 800) where the mid bearing's plane rose (-7, -4, -9); facing 237.0 fits all three
        # at rms 0.6 px (8.0 before) with the same heights (z 26.27 / 39.14 / 47.63 at rf 120.5), either x mapping
        bc = S.get('bc', 0.5 * (S['hb0'] + S['hb1'])); kb = math.radians(bc)
        u = (math.sin(kb), math.cos(kb)); t = (math.cos(kb), -math.sin(kb))
        F = lambda e, d, z: (d * u[0] + e * t[0], d * u[1] + e * t[1], z)
        ta, tb = math.tan(math.radians(S['hb0'] - bc)), math.tan(math.radians(S['hb1'] - bc))
        rf, rtb, rb = S['rf'], S['rtb'], S['rb']; zs, zf, zc, zt, zbk = S['zskirt'], S['zf'], S['zface'], S['zt'], S['zbk']
        fw, bm = S['frame'], S.get('beam', 0.8); ea, eb = rf * ta, rf * tb  # the housing's ends on the face plane (the towers' radial planes)
        def front(e0, e1, z0, z1, m, d=rf):  # a face across the housing at depth d, facing the field
            mb.face([F(e0, d, z0), F(e1, d, z0), F(e1, d, z1), F(e0, d, z1)], m)
        def side(e0, d0, e1, d1, z0, z1, m):  # a face along d (a reveal), from (e0, d0) to (e1, d1)
            mb.face([F(e0, d0, z0), F(e1, d1, z0), F(e1, d1, z1), F(e0, d0, z1)], m)
        # (b3 seam) the SW's: no frame under the fascia, the rows run in under it to their back (SW_UNDER_RB) and its
        # underside clears their seats (SW_SCR_UNDER); from R2 the fascia's foot cuts the top row in one line
        if S.get('flagpoles'): zs = SW_SCR_UNDER
        else: front(ea, eb, zs, zf - 1.6, 'scr_frame')                       # the frame under the face, on the seats
        # (b3 seam) the SW's fascia 1.35 m: R2's band under the face 1036-1087 (51 px) v the game's 1.6 m at 1036-1096
        # the top row's seats (16th, tops ~24.85) just under its foot: R2's one straight dark base
        fh = zf - SW_FASCIA_FOOT if S.get('flagpoles') else 1.6
        SB = S.get('setback')
        # (sb r3) the LED its published 25.24 m (led_w) on the slab's centre line, the frame filling to the housing's ends
        lc = SB['ec'] if SB else 0.5 * (ea + eb); lL, lR = (lc - S['led_w'] / 2, lc + S['led_w'] / 2) if 'led_w' in S else (ea + fw, eb - fw)
        # (sb r3d, ruling 3) the fascia is photo 07's window band under the LED (paint5 scr_fascia, 28 x 3 m): u centred on
        # the LED, v in metres down from its foot, so the stands' wall under it (its own build, the same rule) carries on
        # the same windows
        bu, bv = (lambda e: (e - lc + 14) / 28), (lambda z: (z - (zf - 3.0)) / 3.0)
        mb.face([F(ea, rf, zf - fh), F(eb, rf, zf - fh), F(eb, rf, zf), F(ea, rf, zf)], 'scr_fascia',
                uv=[(bu(ea), bv(zf - fh)), (bu(eb), bv(zf - fh)), (bu(eb), bv(zf)), (bu(ea), bv(zf))])
        front(lL, lR, zf, zc, 'screen')                                      # the LED face (the live score's)
        front(ea, lL, zf, zc, 'scr_frame'); front(lR, eb, zf, zc, 'scr_frame')
        if S.get('flagpoles'):  # (i12) R2's dark curved member over the short tower's glass, right side (SW_GLASS_CUT)
            # (sb r3b) fitted at r 120.89 on the old face line (120.5): back with the tower by the face's move
            rg = 120.89 + (rf - 120.5) / math.cos(math.radians(SW_GLASS_EDGE - bc)); e1 = SW_GLASS_EDGE + 0.01
            for (z0, c0), (z1, c1) in zip(SW_GLASS_CUT, SW_GLASS_CUT[1:]):
                q = [(*pol(SW_GLASS_EDGE - c0, rg), z0), (*pol(e1, rg), z0), (*pol(e1, rg), z1), (*pol(SW_GLASS_EDGE - c1, rg), z1)]
                if c0 > 0 or c1 > 0: mb.face(q, 'scr_frame'); mb.face(q[::-1], 'scr_frame')
        zr, zl = zc + 0.6, zc + S['ledge']                                   # the frame's top rail; the ledge
        front(ea, eb, zc, zr, 'scr_frame')
        if SB:  # (sb, 15 Dec) the face set back under its own roof: photos 07 (2013) and 08 (2024), R2 (2022)
            zt = SB['z']; screen_setback(mb, F, front, S, ea, eb, rf, zr)
        else:
            dB = rf + S['bay_d']                                             # the open bays' back
            front(ea * dB / rf, eb * dB / rf, zr, zt - bm, 'scr_bay', d=dB)
            front(ea, eb, zt - bm, zt, 'scr_frame')                         # the housing's top beam
            W = eb - ea; posts = [ea, ea + W / 3, ea + 2 * W / 3, eb]        # end posts and the mullions at thirds
            for k, e in enumerate(posts):
                w = fw if k in (0, 3) else 0.6; e0 = e if k == 0 else (e - w if k == 3 else e - w / 2)
                front(e0, e0 + w, zr, zt - bm, 'scr_dark')
                side(e0, rf, e0, dB, zr, zt - bm, 'scr_dark'); side(e0 + w, dB, e0 + w, rf, zr, zt - bm, 'scr_dark')
            for e0, e1 in zip(posts, posts[1:]):                             # the ledge across each bay, 0.4 m proud
                front(e0, e1, zl, zl + 0.35, 'scr_dark', d=rf - 0.4)
                mb.face([F(e0, rf - 0.4, zl + 0.35), F(e1, rf - 0.4, zl + 0.35), F(e1, dB, zl + 0.35), F(e0, dB, zl + 0.35)], 'scr_dark')
                mb.face([F(e0, dB, zl), F(e1, dB, zl), F(e1, rf - 0.4, zl), F(e0, rf - 0.4, zl)], 'scr_dark')
            mb.face([F(ea, rf, zr), F(eb, rf, zr), F(eb * dB / rf, dB, zr), F(ea * dB / rf, dB, zr)], 'scr_dark')  # the bays' floor
            mb.face([F(ea * dB / rf, dB, zt - bm), F(eb * dB / rf, dB, zt - bm), F(eb, rf, zt - bm), F(ea, rf, zt - bm)], 'scr_dark')
        mb.face([F(ea, rf, zt), F(eb, rf, zt), F(eb * rtb / rf, rtb, zt), F(ea * rtb / rf, rtb, zt)][::-1], 'scr_frame')  # top
        mb.face([F(ea * rtb / rf, rtb, zt), F(eb * rtb / rf, rtb, zt), F(eb * rb / rf, rb, zbk), F(ea * rb / rf, rb, zbk)][::-1], 'fac_blue')
        zub = max(zbk, zs)  # (b3 seam) the SW's underside level over the rows
        mb.face([F(ea * rb / rf, rb, zub), F(eb * rb / rf, rb, zub), F(eb, rf, zs), F(ea, rf, zs)][::-1], 'scr_dark')  # underside
        # the ends: in each tower's radial plane, the part the tower doesn't cover
        for hb, T in ((S['hb0'], S['towers'][0]), (S['hb1'], S['towers'][1])):
            c = math.cos(math.radians(hb - bc))
            end = [(rf / c, zs), (rb / c, zbk), (rtb / c, zt), (rf / c, zt)]
            r0, r1 = tower_r(S, T); tz1 = min(T[3], SB['tower_cut']) if SB and SB.get('tower_cut') else T[3]
            for p in _minus(end, [(r0, T[2]), (r1, T[2]), (r1, tz1), (r0, tz1)]):
                pts = [(*pol(hb, r), z) for r, z in p]; mb.face(pts, 'scr_frame'); mb.face(pts[::-1], 'scr_frame')
        # the stair towers: polar boxes between their bearings, louvred over zl_t, glazed under it, a frame-dark top
        for T in S['towers']:
            b0, b1, z0, z1 = T[:4]; r0, r1 = tower_r(S, T); zl_ = S['louvre_z']
            if SB and SB.get('tower_cut'): z1 = min(z1, SB['tower_cut'])  # (sb) 07 and 08: sky over the roof there, no tower top
            # (k) the ground-reaching tower's glass dark below L2's back, a storey a band (R2: its foot between the
            # stands), pale over it
            zg = periodic(D['tiers'])(0.5 * (b0 + b1))[6] if z0 <= 0 else z0
            bands = ((z0, zg, 'box_glass'), (zg, min(zl_, z1), 'scr_glass'), (max(zl_, z0), z1, 'scr_louvre'))
            slot = abs(b0 - SLOT['tower']) < 1e-6
            if slot:  # (k2) R2's SW tower: a base wall, an open storey 3.3-6.3 (R2: trees and sky through it), then its
                # front's bands (paint5 twr_front, z 6.3-40.6), louvres over 40.6 (R2); its other faces glass
                bands = ((z0, 3.3, 'conc_grey'), (6.3, TWR_TOP, 'twr_front'), (TWR_TOP, z1, 'scr_louvre'))
                mb.face([(*pol(b0, r0), 3.3), (*pol(b1, r0), 3.3), (*pol(b1, r1), 3.3), (*pol(b0, r1), 3.3)][::-1], 'conc_grey')
                mb.face([(*pol(b0, r0), 6.3), (*pol(b1, r0), 6.3), (*pol(b1, r1), 6.3), (*pol(b0, r1), 6.3)], 'scr_dark')
            # (b3) the SW's only (R2): the NE screen's short tower stays as shipped, no photo of it measured
            short = z0 > 0 and bool(S.get('flagpoles'))  # (b1) the short tower on the seats (R2's right column): its front the twr_front atlas's
            # right part, its other faces dark (R2: dark beside the glass, not the pale glass the game showed)
            if short: bands = ((z0, min(zl_, z1), 'twr_front'), (max(zl_, z0), z1, 'scr_louvre'))
            uw = TWR_ATLAS[0] / sum(TWR_ATLAS)
            skew = short and abs(b0 - S['hb1']) < 1e-6  # (C) the north end on R2's line
            b1f, b1r = (sw_end_b(r0), sw_end_b(r1)) if skew else (b1, b1)
            Q4 = ([(b0, r0), (b1, r0)], [(b1r, r1), (b0, r1)], [(b0, r1), (b0, r0)], [(b1f, r0), (b1r, r1)])
            if slot:  # (i13) the bands cut at SW_TWR_LEAN's foot and knee: over the foot the left side leans
                cuts = (SW_TWR_LEAN[0], SW_TWR_LEAN[3])
                bands = [(max(za, lo), min(zb_, hi), m) for za, zb_, m in bands for lo, hi in zip((-99,) + cuts, cuts + (99,))]
            for za, zb_, m in bands:
                if zb_ <= za: continue
                lean_ = slot and za >= SW_TWR_LEAN[0] - 1e-6
                Lb = lambda p, z: sw_twr_bl(z) if lean_ and abs(p - b0) < 1e-9 else p
                if skew and b1f > b1:  # the front's strip past the atlas (its glass keeps R2's edge, x 2037): frame
                    mb.face([(*pol(b1, r0), za), (*pol(b1f, r0), za), (*pol(b1f, r0), zb_), (*pol(b1, r0), zb_)], 'scr_frame')
                for qi, q in enumerate(Q4):
                    (pa, ra), (pb, rb_) = q
                    pts = [(*pol(Lb(pa, za), ra), za), (*pol(Lb(pb, za), rb_), za), (*pol(Lb(pb, zb_), rb_), zb_), (*pol(Lb(pa, zb_), ra), zb_)]
                    if m == 'twr_front' and short:
                        v0, v1 = (za - 6.3) / (TWR_TOP - 6.3), (zb_ - 6.3) / (TWR_TOP - 6.3)
                        if qi == 0: mb.face(pts, m, uv=[(uw, v0), (1, v0), (1, v1), (uw, v1)])
                        else: mb.face(pts, 'scr_frame')
                    elif m == 'twr_front':  # (i13) v by height and u by bearing, so a cut piece keeps the tile in place
                        v0, v1 = (za - 6.3) / (TWR_TOP - 6.3), (zb_ - 6.3) / (TWR_TOP - 6.3)
                        ua, ub = [uw * (Lb(b0, z) - b0) / (b1 - b0) for z in (za, zb_)]
                        if qi == 0: mb.face(pts, m, uv=[(ua, v0), (uw, v0), (uw, v1), (ub, v1)])
                        else: mb.face(pts, 'scr_glass')
                    elif m == 'box_glass':
                        w = math.hypot(pts[1][0] - pts[0][0], pts[1][1] - pts[0][1]) / 4.6; v = (zb_ - za) / 3.3
                        mb.face(pts, m, uv=[(0, 0), (w, 0), (w, v), (0, v)])
                    else: mb.face(pts, m)
            bt_ = sw_twr_bl(z1) if slot else b0  # (i13) its top to the leaning edge's head
            mb.face([(*pol(bt_, r0), z1), (*pol(bt_, r1), z1), (*pol(b1r, r1), z1), (*pol(b1f, r0), z1)], 'scr_frame')
            # (b2r2) the short tower's foot: R2 shows its cream face standing on the seats (display y 984-1016), no underside
            # seen; so the box reaches 2.5 m down into the seat bank, its front the atlas's bottom (cream) row, under it hidden
            # (b3 seam) not now: the stand's whole L3 runs on under it, its rows seen to the cream face's foot (R2 1017)
            zfoot = z0
            if short and zfoot < z0:
                vc = (26.6 - 6.3) / (TWR_TOP - 6.3)  # the atlas's cream foot band (paint5 26.3-27.05)
                for qi, q in enumerate(([(b0, r0), (b1, r0)], [(b1, r1), (b0, r1)], [(b0, r1), (b0, r0)], [(b1, r0), (b1, r1)])):
                    (pa, ra), (pb, rb_) = q
                    pts = [(*pol(pa, ra), zfoot), (*pol(pb, rb_), zfoot), (*pol(pb, rb_), z0), (*pol(pa, ra), z0)]
                    if qi == 0: mb.face(pts, 'twr_front', uv=[(uw, vc), (1, vc), (1, vc), (uw, vc)])
                    else: mb.face(pts, 'scr_frame')
            mb.face([(*pol(b0, r0), zfoot), (*pol(b1f, r0), zfoot), (*pol(b1r, r1), zfoot), (*pol(b0, r1), zfoot)], 'conc_grey' if short else 'scr_dark')
            # (j2) its dark steel corner columns, about 0.8 m wide, framing the glass (R2: x 646-700 and 840-880)
            db = math.degrees((0.4 if slot else 0.8) / r0); rp = r0 - 0.05  # (k2) R2: ~0.4-0.55 m on the SW tower
            # (b1) the short tower: 0.15 m beside the housing, 0.5 m on its outer edge (R2 x 1929-1935, 2036-2058)
            # (b2) its outer frame 0.85 m (R2: ~35 display px of grey frame beside the glass, v the game's 18); the SW
            # short tower 0.35 m wider outward for it (mcg.json 249.75 -> 249.92), so its glass keeps R2's edge (x 2037)
            d0_, d1_ = (db, db) if not short else ((0.15, 0.85) if abs(b0 - S['hb1']) < 1e-6 else (0.85, 0.15))
            if short: d0_, d1_ = math.degrees(d0_ / r0), math.degrees(d1_ / r0)
            zfr = 27.3 if short else z0  # (b2r2) R2: the short tower's frames stop at its glass foot, the cream face runs under them
            for k_, (pa, pb) in enumerate(((b0, b0 + d0_), (b1 - d1_, b1f))):  # (C) the outer column to the skewed corner
                # (b3 tower) R2's SW tower: its glass runs to the front's left edge under the dark floor band (display x
                # 674-676 at y 880-1260 v the game's 692, rays on its front: the 0.4 m left column hid the tile's u 0-0.41),
                # so that column only from the band (z 31.9) up
                zfr_ = 31.9 if slot and k_ == 0 else zfr
                if slot and k_ == 0:  # (i13) the corner column on the leaning edge over its foot (SW_TWR_LEAN)
                    zk_, zn_ = SW_TWR_LEAN[0], SW_TWR_LEAN[3]
                    for za, zb_, ln in ((zfr_, zk_, False), (zk_, zn_, True), (zn_, z1, True)):
                        sa, sb = (sw_twr_bl(za) - b0, sw_twr_bl(zb_) - b0) if ln else (0.0, 0.0)
                        mb.face([(*pol(pa + sa, rp), za), (*pol(pb + sa, rp), za), (*pol(pb + sb, rp), zb_), (*pol(pa + sb, rp), zb_)], 'scr_frame')
                    continue
                mb.face([(*pol(pa, rp), zfr_), (*pol(pb, rp), zfr_), (*pol(pb, rp), z1), (*pol(pa, rp), z1)], 'scr_frame')
        if S.get('flagpoles'):  # the SW housing carries the five flagpoles at their surveyed spots
            pts = [(x, y) for x, y in D['flagpoles']]
        else:
            pts = [F(ea + (eb - ea) * (0.15 + 0.7 * k / (S['posts'] - 1)), rtb - 1.0, 0)[:2] for k in range(S['posts'])]
        for x, y in pts:
            d = x * u[0] + y * u[1]; z0 = zt - max(0.0, d - rtb) / max(rb - rtb, 1e-6) * (zt - zbk)
            mb.beam((x, y, z0), (x, y, S['post_top']), 0.25, 0.25, 'steel_galv')  # from the top, or the sloped back behind it  # poles: GE f045 (NE), f225 (SW)
    mb.build(col)


# (16 Dec, the director's fly-around f31 "strobing texture") the stair and plant blocks' flat roofs lay in the concourse
# deck's own plane (26.2 m at bearing 116), so the two strobed: the roof sits 0.1 m under it (hidden where the deck
# covers it), and the corner strips stand 6 cm off the faces they cap (3 cm flickered at range).
BLOCK_ROOF_DROP = 0.1
CORNER_OUT = 0.06


def canopy_all(col, back=None):
    """Northern entrance: white folded-plate canopy on the deck, glazed box beside it, on slim posts.
    back: the stand's back wall radius by bearing (bowl_all); a block's back starts no further in than it"""
    mb = MB('canopy'); P3 = lambda b, r, z: (*pol(b, r), z); C = D['canopy']
    bs = np.arange(C['b0'], C['b1'] + 1e-6, C['fold'])
    for k, (b0, b1) in enumerate(zip(bs, bs[1:])):
        z0, z1 = (C['zlo'], C['zhi']) if k % 2 == 0 else (C['zhi'], C['zlo'])
        q = [P3(b0, C['rf'], z0), P3(b1, C['rf'], z1), P3(b1, C['rb'], 0.5 * (z1 + C['zhi'])), P3(b0, C['rb'], 0.5 * (z0 + C['zhi']))]
        mb.face(q, 'paint_white'); mb.face(q[::-1], 'roof_soffit')
        if k % 2 == 0: mb.beam(P3(b0, C['rf'] - 2, C['zdeck']), P3(b0, C['rf'] - 2, z0), 0.3, 0.3, 'steel_white')
    for b0, b1, r, z0, z1 in D['glassbox']:
        for a0, a1 in zip(np.linspace(b0, b1, 5), np.linspace(b0, b1, 5)[1:]):
            q = [P3(a0, r, z0), P3(a1, r, z0), P3(a1, r, z1), P3(a0, r, z1)]; mb.face(q, 'backglass'); mb.face(q[::-1], 'backglass')
            mb.face([P3(a0, r, z1), P3(a1, r, z1), P3(a1, r - 8, z1), P3(a0, r - 8, z1)], 'roof_grey')
    for b0, b1, r0, r1, zt, fm, sm in D.get('blocks', []):  # stair towers and podiums standing out from the facade
        n = max(2, int(abs(b1 - b0) / 0.5) + 1); bb = np.linspace(b0, b1, n); kk = math.pi / 180
        rf = BLOCK_FRONT.get((b0, b1), lambda b, r1=r1: r1)  # front radius by bearing (an arc unless folded)
        # (j15 job 2) its back no further in than the stand's back wall: the Warne's plant block (131-149, r0 119) stood
        # 2.1-6.3 m inside it, its 25 m roof through L3's top rows (54 seats 3 cm under it, the seat check's) and its
        # sides through them as fins; the one at 91-109 (r0 128) 5 m in, its sides through six top rows
        rb = (lambda b, r0=r0, rf=rf: min(max(r0, back(b)), rf(b))) if back else (lambda b, r0=r0: r0)
        if (b0, b1) in BLOCK_FRONT:  # folded front: its turn is an exact vertex, distances measured along the face
            bb = np.array(sorted(set(bb) | {a for a in GSS_APEX if b0 < a < b1}))
            sd = np.concatenate([[0.0], np.cumsum([math.dist(pol(a, rf(a)), pol(c, rf(c))) for a, c in zip(bb, bb[1:])])])
        else:
            sd = (bb - b0) * kk * r1
        tv = TILE.get(fm, (1, 1))[1]; sv = TILE.get(sm, (1, 1))[1]; Lf = sd[-1]
        whole = TILE.get(fm, (1, 1))[0] >= 0.8 * Lf; Cc = CORNER_C
        for (a0, a1), s0, s1 in zip(zip(bb, bb[1:]), sd, sd[1:]):  # front: its own whole windows, plain strip at both corners
            u0 = face_u(fm, s0, 0.0, Lf, Cc, Cc, whole); u1 = face_u(fm, s1, 0.0, Lf, Cc, Cc, whole)
            mb.face([P3(a0, rf(a0), 0), P3(a1, rf(a1), 0), P3(a1, rf(a1), zt), P3(a0, rf(a0), zt)][::-1], fm,
                    uv=[(u0, 0), (u1, 0), (u1, zt / tv), (u0, zt / tv)][::-1])
            if rf(a0) - rb(a0) > 0.01 or rf(a1) - rb(a1) > 0.01:  # (16 Dec, f31) its roof BLOCK_ROOF_DROP under the deck
                zq = zt - BLOCK_ROOF_DROP                                # it meets: the two in one plane strobed
                mb.face([P3(a0, rb(a0), zq), P3(a1, rb(a1), zq), P3(a1, rf(a1), zq), P3(a0, rf(a0), zq)], 'roof_grey')
        for b, sg in ((b0, -1), (b1, 1)):  # sides: the same, so no window sits on either vertical edge
            r1 = rf(b); r0_ = rb(b); q = [P3(b, r0_, 0), P3(b, r1, 0), P3(b, r1, zt), P3(b, r0_, zt)]; L = r1 - r0_
            v0, v1 = face_u(sm, 0.0, 0.0, L, Cc, Cc, False), face_u(sm, L, 0.0, L, Cc, Cc, False)
            mb.face(q if sg > 0 else q[::-1], sm, uv=[(v0, 0), (v1, 0), (v1, zt / sv), (v0, zt / sv)] if sg > 0 else [(v0, zt / sv), (v1, zt / sv), (v1, 0), (v0, 0)])
            # solid strip on both faces at this front corner (director: "a solid strip at every corner")
            cp = np.array(pol(b, r1)); tg = np.array(pol(b + sg * 0.01, rf(b + sg * 0.01))) - cp; tg /= np.linalg.norm(tg)
            ro = np.array(pol(b, 1.0)) - np.array(pol(b, 0.0)); ro /= np.linalg.norm(ro); h = CORNER_C / 2
            for m_, dirv, nv in ((fm, -tg, ro), (sm, -ro, tg)):  # front face runs back along -tg, side face inward
                mm = 'cs_' + m_; tq = TILE.get(mm, (0.6, 1))[1]; o = nv * CORNER_OUT
                q = [(*(cp + o), 0), (*(cp + o), zt), (*(cp + dirv * h + o), zt), (*(cp + dirv * h + o), 0)]
                uv = [(0, 0), (0, zt / tq), (0.5, zt / tq), (0.5, 0)]; mb.face(q, mm, uv=uv); mb.face(q[::-1], mm, uv=uv[::-1])
    for b0, b1, rf, rb, zf, zb in D.get('lanterns', []):  # sloped glazed skylight on a block roof (NW glass block, f315)
        bb = np.linspace(b0, b1, max(2, int(abs(b1 - b0) / 0.5) + 1)); kk = math.pi / 180; L = math.hypot(rf - rb, zb - zf)
        for a0, a1 in zip(bb, bb[1:]):
            u0 = (a0 - b0) * kk * rf / 6.0; u1 = (a1 - b0) * kk * rf / 6.0
            mb.face([P3(a0, rf, zf), P3(a1, rf, zf), P3(a1, rb, zb), P3(a0, rb, zb)], 'skylight', uv=[(u0, 0), (u1, 0), (u1, L / 24.0), (u0, L / 24.0)])
            mb.face([P3(a0, rb, zf), P3(a0, rb, zb), P3(a1, rb, zb), P3(a1, rb, zf)], 'steel_dark')
        for b, sg in ((b0, 1), (b1, -1)):
            q = [P3(b, rf, zf), P3(b, rb, zb), P3(b, rb, zf)]; mb.face(q if sg > 0 else q[::-1], 'steel_dark')
    for b, r, z in D.get('legs', []):  # legs under the north-east metal box
        mb.beam(P3(b, r, 0.0), P3(b, r, z), 0.45, 0.45, 'paint_white')
    mb.build(col)


def struct_all(col):
    """Blue cantilever trusses (east and south roofs) and the Northern Stand's white masts with stays and bracing."""
    ri = periodic(D['roof_inner']); ro = periodic(D['roof_outer']); rh = periodic(D['roof_h'])
    def zroof(b, r):
        a, o, h = ri(b)[0], ro(b)[0], rh(b)[0] + lip(b); return h - edge(b)[0] * (r - a) / (o - a)
    P3 = lambda b, r, z: (*pol(b, r), z)
    T = D['trusses']; rs = periodic(T['r_start']); mb = MB('trusses')
    # T['top'] (3.1 m over roof_h): FIT on 07 (no other view measures it). Photo 07 (Shane Warne roof, 2013, from the
    # city end's seats) shows no lattice above the roof's front edge, only each frame's bracket (trusses.py PI_*): the
    # frame's head sits 0.3 m under that seat's sightline over the edge (3.84-3.98 m over roof_h at the 6 middle frames,
    # bearings 161-192), one value for all 28 (was 7.0, which stood the lattice 8-12 px above photo 07's brackets).
    feet = []
    for b in T['b']:
        if any(S['b0'] <= b <= S['b1'] for S in D.get('screens', [])): continue  # (j1) inside a screen's housing or tower
        o = ro(b)[0]; h = rh(b)[0]; r0 = rs(b)[0]; top = P3(b, o - 1.0, h + T['top'])
        mb.beam(P3(b, r0, zroof(b, r0) + 0.3), top, 0.9, 0.9, 'steel_blue')
        # the A-frame's feet stand on the roof: kept 0.45 m over its underside at the foot (photo R2, 2022: no blue steel
        # under the Warne roof; 5 m down put them, and their V ties, 1.5 m through it as teal flecks over the top row)
        FI = fi(b); a_ = ri(b)[0]; e1 = edge(b)[1]; hl = h + lip(b)
        zu = hl - e1 + (o - 1.0 - o) * (e1 - FI) / (a_ - o)
        sp = T['splay']; zf = max(h - T['foot'], zu + 0.45)
        for sg in (-1, 1):  # A-frame legs splayed along the roof edge
            db = sg * math.degrees(sp / o); mb.beam(P3(b + db, o - 1.0, zf), top, 0.7, 0.7, 'steel_blue')
        mb.beam(P3(b, r0 + 0.5 * (o - r0), zroof(b, r0 + 0.5 * (o - r0)) + 0.2), P3(b, o - 1.0, 0.5 * (zf + h + T['top'])), 0.5, 0.5, 'steel_blue')
        feet.append((b, o, zf, h))
    for (b1, o1, z1, h1), (b2, o2, z2, h2) in zip(feet, feet[1:]):  # V ties between neighbouring feet
        bm = 0.5 * (b1 + b2); om = 0.5 * (o1 + o2); zm = 0.5 * (h1 + h2) - T['tie']
        mb.beam(P3(b1 + math.degrees(T['splay'] / o1), o1 - 1.0, z1), P3(bm, om - 1.0, zm), 0.35, 0.35, 'steel_blue')
        mb.beam(P3(b2 - math.degrees(T['splay'] / o2), o2 - 1.0, z2), P3(bm, om - 1.0, zm), 0.35, 0.35, 'steel_blue')
    mb.build(col)
    roof_truss.build(MB, D, periodic, pol, zroof, col)  # the Northern Stand's white frame (roof_truss.py)


gss_fold()  # once, when the module loads, before any build reads the footprint or the blocks
