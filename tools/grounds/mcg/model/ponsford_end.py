"""The Ponsford Stand's top deck where it meets the members' (bearing 317.1), after mccbay.py has drawn the members' face.

Photo 02 (the northern stands empty, 2016): the Ponsford's rows, its front and the strip of sky over its last row run level to
the join. Its front rows end at a pale concrete side wall that climbs with them; the rows above run on into the members' deck.
Here the members' deck climbs less steeply than the Ponsford's, so the back of the Ponsford's last rows stands over it: that
edge has the ground's own raked balustrade (build.balus_run).

What is taken out: the sliver of the members' older rows left between the join and mccbay's first bearing, and the rail that
stood on them. Radii r from the ground's centre, heights as the model's (turf -4.2), metres.
"""
import math

import numpy as np

SEAM, HALF = 317.1, 0.06            # the join, and half the wall's thickness
SLIVER = (317.09, 317.145)          # the members' older rows left there
RAIL = (316.95, 317.17)             # and the rail on them
NOSE = (106.60, 17.72, 0.8127)      # the Ponsford's nosing line at the join: height 17.72 at r 106.60, 0.8127 up a metre
BACK = 127.50                       # its last row's back
POST, SLAB, TOP = 106.20, 108.90, (21.33, 22.00)   # the pale post at the members' front rows; the members' deck front; their tops
OVER = 0.45                         # the side wall's top over the nosing line
GUARD = 114.6                       # from here back the members' deck is more than half a metre lower
# rails of older decks left hanging in the air, touching nothing (bearings, radii, heights over the turf's -4.2)
LOOSE = [((306.5, 308.1), (103.7, 104.1), (15.7, 17.5)), ((317.0, 317.2), (92.1, 92.4), (0.6, 0.8))]
OLD = ('mcc_tread', 'mcc_tread_riser', 'mcc_tread_nose', 'tier_rail_l4')


def pol(b, r): a = math.radians(b); return r * math.sin(a), r * math.cos(a)


def nose(r): return NOSE[1] + NOSE[2] * (r - NOSE[0])


def at(r, z, side=0.0): return (*pol(SEAM + math.degrees(side / r), r), z)


def clear(s):
    """the old sliver and its rail out of one mesh"""
    V = np.array(s.V, float).reshape(-1, 3); b = np.degrees(np.arctan2(V[:, 0], V[:, 1])) % 360; r = np.hypot(V[:, 0], V[:, 1]); keep = []
    for i, (f, m) in enumerate(zip(s.F, s.M)):
        q = np.array(f); lo, hi = b[q].min(), b[q].max(); r0, r1, z0 = r[q].min(), r[q].max(), V[q, 2].min()
        old = m in OLD and lo > SLIVER[0] and hi < SLIVER[1] and r0 > POST and r1 < 130.0 and z0 > 17.9
        rail = m in ('mcc_rail_k', 'mcc_bx_gl') and lo > RAIL[0] and hi < RAIL[1] and r0 > POST + 0.3 and r1 < 130.0 and z0 > 18.6
        if not (old or rail): keep.append(i)
    n = len(s.F) - len(keep); s.F, s.M, s.UV = [s.F[i] for i in keep], [s.M[i] for i in keep], [s.UV[i] for i in keep]
    return n


def loose(s):
    V = np.array(s.V, float).reshape(-1, 3)
    if not len(V): return 0
    b = np.degrees(np.arctan2(V[:, 0], V[:, 1])) % 360; r = np.hypot(V[:, 0], V[:, 1]); z = V[:, 2]; keep = []
    for i, (f, m) in enumerate(zip(s.F, s.M)):
        q = np.array(f)
        if m in ('mcc_rail_k', 'mcc_bx_gl') and any(b0 < b[q].min() and b[q].max() < b1 and r0 < r[q].min() and r[q].max() < r1 and z0 < z[q].min() and z[q].max() < z1
                                                    for (b0, b1), (r0, r1), (z0, z1) in LOOSE): continue
        keep.append(i)
    n = len(s.F) - len(keep)
    if n: s.F, s.M, s.UV = [s.F[i] for i in keep], [s.M[i] for i in keep], [s.UV[i] for i in keep]
    return n


def draw(s, balus_run):
    end = NOSE[0] + (TOP[1] - OVER - NOSE[1]) / NOSE[2]     # where the wall's sloping top comes up to the deck's parapet
    side = [(POST, nose(POST) - 0.5), (end, nose(end) - 0.5), (end, TOP[1]), (SLAB, TOP[1]), (SLAB, TOP[0]), (POST, TOP[0])]
    for sg in (-1, 1):
        p = [at(r, z, sg * HALF) for r, z in side]; s.face(p, 'mcc_white_f'); s.face(p[::-1], 'mcc_white_f')
    for (r0, z0), (r1, z1) in zip(side, side[1:] + side[:1]):
        p = [at(r0, z0, -HALF), at(r1, z1, -HALF), at(r1, z1, HALF), at(r0, z0, HALF)]; s.face(p, 'mcc_white_f'); s.face(p[::-1], 'mcc_white_f')
    # the rows behind it: a low kerb along the nosings on the edge, the balustrade on it
    n = max(1, round((BACK - end) / 0.63)); R = [end + (BACK - end) * i / n for i in range(n + 1)]
    kerb = [(end, nose(end) - 0.5), (BACK, nose(BACK) - 0.5), (BACK, nose(BACK) + 0.12), (end, nose(end) + 0.12)]
    for sg in (-1, 1):
        p = [at(r, z, sg * HALF) for r, z in kerb]; s.face(p, 'conc_grey'); s.face(p[::-1], 'conc_grey')
    p = [at(end, kerb[3][1], -HALF), at(BACK, kerb[2][1], -HALF), at(BACK, kerb[2][1], HALF), at(end, kerb[3][1], HALF)]; s.face(p, 'conc_grey'); s.face(p[::-1], 'conc_grey')
    balus_run(s, [at(r, nose(r) + 0.12) for r in R if r >= GUARD], 1.0)


def pre_build(s):
    k = loose(s)
    if k: print('PONSFORD_END: %s, %d faces of rails hanging in the air taken out' % (s.name, k))
    if s.name not in ('bowl', 'h11_hoops'): return
    n = clear(s)
    if s.name == 'bowl': draw(s, BALUS[0])
    print("PONSFORD_END: %s, %d old faces at the members' join taken away%s" % (s.name, n, '; the side wall and its rail drawn' if s.name == 'bowl' else ''))


BALUS = []


def register(balus_run):
    """after mccbay.register(): the members' face comes first"""
    import mb as _m
    BALUS[:] = [balus_run]
    if pre_build not in _m.PRE_BUILD: _m.PRE_BUILD.append(pre_build)
