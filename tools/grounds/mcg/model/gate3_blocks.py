"""The four blocks either side of the MCG's Gate 3: on each side a window block with an event poster's frame (b 19.5-26.8
and 39-46) and, beyond a pale recess, a metal box on legs (b 10.6-18.2 and 47.3-53.5). All four lean out as they go down.

Every corner is crossed from two to four Google Earth captures of January 2026 (most to 0.1 m); the colours, the windows'
vents and panes, the concrete soffits and the round-shouldered legs are the ground photos' (Gate 3, September 2026). The
posters change with every event, so their three sheets are left blank. Footprint, decks and the walls under and behind
are mcg.json's (osm, facade); the pictures are paint_south.py's (g3_*).
"""
import math

import numpy as np

# Window blocks, as seen from outside: top left, top right, foot left, foot right; the heights of foot, two ledges and top
# the side whose return is seen from the gate and the recess, 0.35 m walls
BLOCKS = [dict(top=((67.19, 133.15), (49.65, 139.91)), foot=((67.76, 135.59), (50.0, 142.94)), z=(4.2, 9.55, 14.6, 22.1), pic='g3_west'),
          dict(top=((110.15, 106.55), (95.67, 118.06)), foot=((111.32, 108.2), (96.75, 119.75)), z=(3.9, 9.4, 14.5, 22.1), pic='g3_east')]
# Boxes: the front's top and foot from the recess side to the far side, then the turn (top, foot), where the side wall ends and
# a narrow strip runs back to the upright back wall, its top folded in from the height 'fold'; that wall's two ends, and the
# back corner by the recess. The east box's fold can't be seen in any capture: the west box's height is used
BOXES = [dict(top=((46.26, 140.95), (36.67, 144.49)), foot=((46.82, 142.88), (38.16, 146.24)), turn=((33.10, 141.48), (33.12, 141.98)), fold=13.35, wall=((30.65, 141.25), (25.55, 136.93)),
              back=(42.72, 131.71), z=(5.9, 21.95), pic='g3_rib', legs=((45.55, 141.11), (38.10, 144.16), (30.6, 139.4)),
              win=(((44.88, 142.42, 15.6), (45.08, 142.73, 12.67), (37.49, 145.33, 12.54), (37.05, 144.70, 15.32)), 0.96, ((29.13, 140.06), (27.37, 138.68), 12.32, 15.49)), lines=(), solar=0),
         dict(top=((113.24, 104.35), (126.96, 93.47)), foot=((114.30, 106.06), (128.58, 95.67)), turn=((123.16, 91.19), (122.62, 92.09)), fold=13.35, wall=((120.26, 91.12), (115.74, 88.33)),
              back=(106.9, 97.2), z=(5.6, 22.1), pic='g3_panel', legs=((113.6, 104.7), (126.3, 96.9, 11.14), (119.5, 90.4)), win=None, lines=(12.35, 16.46), solar=3,
              bay=(0.365, 8.23, 11.14))]

# The other solar panels on the northern block roofs, as they stand on Google Earth (each row's low front edge, the deck's
# height): Gate 3's roof, the white block by Gate 2, the block beyond it
SOLAR = [(20.0, [((91.1, 106.0), (87.4, 108.1)), ((84.1, 110.1), (72.4, 116.2)), ((69.6, 118.0), (65.9, 119.9))]),
         (23.5, [((-23.5, 145.7), (-41.0, 142.7)), ((-23.0, 142.9), (-40.4, 139.5)), ((-22.5, 140.1), (-39.1, 136.9))]),
         (23.5, [((-82.9, 124.7), (-97.5, 112.7)), ((-80.7, 121.1), (-96.2, 109.9)), ((-78.5, 117.7), (-94.5, 107.1))])]


def build(mb):
    n0 = len(mb.F)
    def face(p, m, out, uv=None):
        p = [tuple(float(v) for v in q) for q in p]
        k = sum((np.cross(np.subtract(p[i], p[0]), np.subtract(p[i + 1], p[0])) for i in range(1, len(p) - 1)), np.zeros(3))
        if k @ np.asarray(out, float) < 0: p = p[::-1]; uv = uv[::-1] if uv else None
        mb.face(p, m, uv=uv)
    V = lambda p, z: np.array([p[0], p[1], z], float)
    def wall(a, b, c, d, m, out, u0=0.0, z0=0.0, k=None):
        """a wall: foot a-b, top d-c; metres laid along it from u0 and by height from z0, k: tile"""
        L = np.linalg.norm(b - a); t = k or (5.4, 6.0); w = (d - a) @ (b - a) / L
        face((a, b, c, d), m, out, [(u0 / t[0], (a[2] - z0) / t[1]), ((u0 + L) / t[0], (b[2] - z0) / t[1]), ((u0 + w + np.linalg.norm(c - d)) / t[0], (c[2] - z0) / t[1]), ((u0 + w) / t[0], (d[2] - z0) / t[1])])
    def bar(a, b, h, o, d, m):
        """a square strip along a-b, its top on the line, h high, standing d out along o"""
        up = np.array([0, 0, 1.0]); o = np.append(np.asarray(o[:2], float) / np.hypot(*o[:2]), 0.0) * d; P = [a, b]
        face((a - up * h + o, b - up * h + o, b + o, a + o), m, o); face((a, b, b + o, a + o), m, up); face((a - up * h, b - up * h, b - up * h + o, a - up * h + o), m, -up)
        e = b - a
        for p, s in ((a, -1), (b, 1)): face((p, p - up * h, p - up * h + o, p + o), m, e * s)
    def panels(A, B, inward, z, rows, x0=1.2, x1=1.2, back=1.6):
        """solar panels: tilted rows along the front edge, three as on Google Earth"""
        A, B = np.asarray(A, float), np.asarray(B, float); e = (B - A) / np.linalg.norm(B - A); n = np.asarray(inward, float) - A; n = n - e * (n @ e); n /= np.linalg.norm(n); L = np.linalg.norm(B - A)
        for r in range(rows): row(A + e * x0 + n * (back + 2.9 * r), B - e * x1 + n * (back + 2.9 * r), n, z)
    def row(a, b, n, z):
        """one row, a-b its low front edge, n the way it rises"""
        a, b, n = (np.asarray(v, float) for v in (a, b, n)); e = (b - a) / np.linalg.norm(b - a); n = n - e * (n @ e); n /= np.linalg.norm(n)
        a2, b2 = a + n * 1.55, b + n * 1.55; l_ = np.linalg.norm(b - a); up = np.array([0, 0, 1.0]); o = np.append(-n, 0); h = z + .5
        face((V(a, z + .15), V(b, z + .15), V(b2, h), V(a2, h)), 'g3_solar', up, [(0, 0), (l_ / 5, 0), (l_ / 5, 1), (0, 1)])
        face((V(a2, z), V(b2, z), V(b2, h), V(a2, h)), 'steel_dark', -o); face((V(a, z), V(b, z), V(b, z + .15), V(a, z + .15)), 'steel_dark', o)
        for p, q, s in ((a, a2, -1), (b, b2, 1)): face((V(p, z), V(q, z), V(q, h), V(p, z + .15)), 'steel_dark', np.append(e, 0) * s)
    for k in BLOCKS:
        zf, l2, l1, zt = k['z']; A, B, a, b = (np.array(p, float) for p in (*k['top'], *k['foot'])); o = np.append((a + b - A - B) / 2, 0.0)
        at = lambda s, z: V((a + (b - a) * s) * (1 - (z - zf) / (zt - zf)) + (A + (B - A) * s) * (z - zf) / (zt - zf), z)
        face((at(0, zf), at(1, zf), at(1, zt), at(0, zt)), k['pic'], o, [(0, 0), (1, 0), (1, 1), (0, 1)])
        for z in (l2 + .15, l1 + .15): bar(at(0, z), at(1, z), 0.3, o, 0.3, 'sth_cap')
        bar(at(0, zf + .4), at(1, zf + .4), 0.4, o, 0.35, 'sth_cap')
        for s, sg in ((0, -1), (1, 1)):   # its two sides, back to the wall behind
            p = (A, B)[s]; face((V(p, zf), at(s, zf), at(s, zt)), 'g3_conc', np.append(B - A, 0) * sg)
        face((V(A, zf), V(B, zf), at(1, zf), at(0, zf)), 'g3_soffit', (0, 0, -1))
        r = (A + B) / 2 * 0.9; bar(V(A, zt + .3), V(B, zt + .3), 0.3, o, 0.12, 'sth_cap'); face((V(A, zt), V(B, zt), V(B, zt + .3), V(A, zt + .3)), 'sth_cap', -o)
        panels(A, B, r, zt, 3, 1.4, 1.4)
    for k in BOXES:
        zf, zt = k['z']; A, B, a, b = (np.array(p, float) for p in (*k['top'], *k['foot'])); T, F_, W0, W1, C = (np.array(p, float) for p in (*k['turn'], *k['wall'], k['back'])); m = k['pic']
        mid = (A + B + W1 + C) / 4; out = lambda p, q: np.append((np.asarray(p)[:2] + np.asarray(q)[:2]) / 2 - mid, 0.0)
        o = np.append((a + b - A - B) / 2, 0.0); at = lambda s, z: V((a + (b - a) * s) * (1 - (z - zf) / (zt - zf)) + (A + (B - A) * s) * (z - zf) / (zt - zf), z)
        w = W1 - W0; nw = np.array([w[1], -w[0]]); zk = k['fold']
        L = np.linalg.norm(b - a)
        if k.get('bay'):   # the open balcony at the front's far foot, 3 m deep, round the corner to the side wall
            S, z0, z1 = k['bay']; ins = lambda p: p - np.append(o[:2] / np.hypot(*o[:2]), 0) * 3.0
            def fr(sa, sb, za, zb): wall(at(sa, za), at(sb, za), at(sb, zb), at(sa, zb), m, o, sa * L, 0.0)
            fr(0, S, zf, zt); fr(S, 1, zf, z0); fr(S, 1, z1, zt); e = np.append(B - A, 0)
            face((at(S, z0), ins(at(S, z0)), ins(at(S, z1)), at(S, z1)), 'g3_dark', e); face((ins(at(S, z0)), ins(at(1, z0)), ins(at(1, z1)), ins(at(S, z1))), 'g3_dark', o)
            face((at(S, z1), at(1, z1), ins(at(1, z1)), ins(at(S, z1))), 'g3_soffit', (0, 0, -1)); face((at(S, z0 - .9), at(1, z0 - .9), ins(at(1, z0 - .9)), ins(at(S, z0 - .9))), 'g3_soffit', (0, 0, 1))
            bar(at(S, z0 + .1), at(1, z0 + .1), 0.18, o, 0.08, 'sth_cap')
        else: wall(V(a, zf), V(b, zf), V(B, zt), V(A, zt), m, o)
        oA = out(B, T); c_ = lambda z: V(b + (B - b) * (z - zf) / (zt - zf), z); g_ = lambda z: V(F_ + (T - F_) * (z - zf) / (zt - zf), z)
        if k.get('bay'):   # the balcony runs round this corner: only the wall's last piece stands beside it
            wall(c_(zf), g_(zf), g_(z0), c_(z0), m, oA); wall(c_(z1), g_(z1), V(T, zt), V(B, zt), m, oA)
            q0, q1 = (c_(z) + (g_(z) - c_(z)) * 0.7 for z in (z0, z1)); wall(q0, g_(z0), g_(z1), q1, m, oA)
        else: wall(c_(zf), g_(zf), V(T, zt), V(B, zt), m, oA)
        oS = out(T, W0); t_ = np.linalg.norm(W0 - T) / 5.4   # the strip, its folded top, and the back wall
        face((g_(zf), V(W0, zf), V(W0, zk), V(T, zt)), m, oS, [(0, zf / 6), (t_, zf / 6), (t_, zk / 6), (0, zt / 6)]); face((V(T, zt), V(W0, zk), V(W0, zt)), m, oS, [(0, zt / 6), (t_, zk / 6), (t_, zt / 6)])
        wall(V(W0, zf), V(W1, zf), V(W1, zt), V(W0, zt), m, out(W0, W1))
        wall(V(C, zf), V(a, zf), V(A, zt), V(C, zt), m, out(C, A))
        ring = [A, B, T, W0, W1, C]; zr = zt - 0.7
        face([V(p, zr) for p in ring], 'g3_roof', (0, 0, 1), [(p[0] / 4, p[1] / 4) for p in ring])
        for p, q in zip(ring, ring[1:] + ring[:1]):   # the parapet's inside and its coping
            v = (q - p) / np.linalg.norm(q - p); i = np.array([-v[1], v[0]]); i = i if i @ (mid - p) > 0 else -i; p1, q1 = p + i * .3 + v * .15, q + i * .3 - v * .15
            face((V(p1, zr), V(q1, zr), V(q1, zt), V(p1, zt)), 'sth_cap', np.append(i, 0)); face((V(p, zt), V(q, zt), V(q1, zt), V(p1, zt)), 'sth_cap', (0, 0, 1))
        foot = [a, b, F_, W0, W1, C]; face([V(p, zf) for p in foot], 'g3_soffit', (0, 0, -1))
        for z in k['lines']: bar(at(0, z), at(1, z), 0.3, o, 0.15, 'sth_cap')
        for p in k['legs']: mb.beam((*p[:2], 0.0), (*p[:2], p[2] if len(p) > 2 else zf), 0.75, 0.75, 'sth_conc')
        if k['win']:
            q, wr, sw = k['win']; u = o / np.linalg.norm(o) * 0.05
            def on(v): c, d = at(0, v[2]), at(1, v[2]); return c + (d - c) * (((np.array(v) - c) @ (d - c)) / ((d - c) @ (d - c)))   # the point laid on the leaning front
            q = [on(v) for v in q]; q[2], q[3] = at(1, q[2][2]), at(1, q[3][2])
            face([v + u for v in q], 'g3_strip', o, [(0, 1), (0, 0), (1, 0), (1, 1)]); bar(q[1] + u, q[2] + u, 0.28, o, 0.35, 'sth_cap')
            oa = np.append(np.array([b[1] - F_[1], F_[0] - b[0]]), 0.0); oa = oa if oa @ oA > 0 else -oa; oa /= np.linalg.norm(oa)   # round the corner
            e1 = [c_(z) + (g_(z) - c_(z)) * wr + oa * 0.05 for z in (15.35, 12.55)]
            face((c_(15.35) + oa * .05, c_(12.55) + oa * .05, e1[1], e1[0]), 'g3_strip', oa, [(0, 1), (0, 0), (0.4, 0), (0.4, 1)])
            p, r, z0, z1 = np.array(sw[0]), np.array(sw[1]), sw[2], sw[3]; ow = out(W0, W1); nn = np.append(nw / np.linalg.norm(nw), 0); nn = nn if nn @ ow > 0 else -nn
            pr = lambda v: W0 + w * ((v - W0) @ w) / (w @ w)   # on the wall's own line
            p, r = pr(p), pr(r); face((V(p, z0) + nn * .05, V(r, z0) + nn * .05, V(r, z1) + nn * .05, V(p, z1) + nn * .05), 'g3_strip', nn, [(0, 0), (0.5, 0), (0.5, 1), (0, 1)])
        if k['solar']: panels(A, B, C, zr, k['solar'], 1.6, 4.2, 1.8)
    for z, rs in SOLAR:
        for a, b in rs: row(a, b, (-(a[0] + b[0]), -(a[1] + b[1])), z)
    print('gate 3 blocks: %d faces' % (len(mb.F) - n0))
