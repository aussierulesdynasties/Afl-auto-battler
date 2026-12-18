"""The Northern Stand's white roof frame (MCG): masts and the thin cables that hang the roof.

Measured on the 2026 Google Earth 3D views (ponsford, wing_west, olympic; exact perspective solve of each mast's top
and foot on the roof's back edge, the two views agree within ~1 m). From the Ponsford-side screen through the MCC to
the Olympic-side screen, a mast stands at the roof's back edge about every 15 m and rises 10-20 m above the roof.
Photo 02 (2016, the north roof from the south seats against the sky): each mast is a grey tube standing out of the
roof's back edge to a point; long thin cables run from each top down across about two bays to the roof, clamped where
they cross, with one cable along the tops. An X fills each bay of the back wall below the roof (seen from outside).

build.struct_all calls build(); mast_bearings() gives the bearings to the roof's gutter walkways.
"""
import math

# Mast bearings, degrees from north (model frame). 340.85-353.65 sit over the MCC, where Earth's mesh is soft:
# spaced evenly between the measured 334.45 and 0.0.
BS = [255.8, 262.3, 269.2, 275.7, 282.3, 288.8, 295.45, 301.95, 308.45, 314.9, 321.25, 327.65, 334.45,
      340.85, 347.25, 353.65, 0.0, 6.36, 12.82, 19.36, 26.13, 32.69, 39.31, 45.63, 52.09]
# Mast top heights (m above the plaza) by bearing, measured; interpolated between.
TOP = [[255.8, 49.0], [262.3, 50.0], [269.2, 51.6], [275.7, 52.8], [282.3, 54.1], [288.8, 54.4], [295.45, 55.6],
       [301.95, 56.1], [308.45, 55.9], [314.9, 57.6], [321.25, 58.0], [327.65, 58.4], [334.45, 58.3], [0.0, 58.0],
       [6.36, 57.4], [12.82, 56.7], [19.36, 56.3], [26.13, 54.5], [32.69, 52.7], [39.31, 51.9], [45.63, 50.0],
       [52.09, 48.6], [150, 48.0]]
Z0 = 20.0          # mast foot: the back wall's lower deck
MAST_LO, MAST_HI, MAST_TIP, TIP = 0.9, 0.65, 0.3, 1.6  # mast tube taper, m (photo 02: ~1 m tube to a point)
CABLE = 0.12       # the crossing cables (photo 02: hair-thin against the sky)
SPAN = 2           # photo 02: each long cable crosses about two bays, clamped where they cross
RISE_K = 0.65      # mast rise over the roof edge, of Earth's: photo 02 from the stands shows ~1/1.5 of ours (ORCH 21:00)
CHORD = 0.30       # back-wall X
MAT = 'steel_white'  # white tubes (Earth, photos 21 and 24); galvanised grey read as dark scaffolding (r2)


def mast_bearings():
    return list(BS)


def build(MB, D, periodic, pol, zroof, col):
    ri = periodic(D['roof_inner']); ro = periodic(D['roof_outer']); rh = periodic(D['roof_h']); top = periodic(TOP)
    P3 = lambda b, r, z: (*pol(b, r), z)
    # Photo 02 (2016, from the south seats, the north roof against the sky): each mast is a grey tube standing out of
    # the roof's back edge, tapering to a point; thin cables cross between neighbouring masts (long cables from each top
    # down across two bays to the roof) with one cable along the tops. No heavy ties: the 0.45 m four-mast ties read as a
    # floating diamond fence (survey g1/g3/g4, AGY 20:48).
    mm = MB('masts')
    # (f34, builder 2, 16 Dec) each foot on the block roof under it: mcg.json facade top there, never above Z0
    zf = lambda b: min([Z0] + [s[2] for s in D['facade'] if s[0] <= b % 360 < s[1]])
    tops, edges, feet = [], [], []
    for b in BS:
        o = ro(b)[0]; ze = zroof(b, o); zt = ze + RISE_K * (top(b)[0] - ze)
        tops.append(P3(b, o, zt)); edges.append(P3(b, o, ze + 0.3)); feet.append((b, o))
        mm.beam(P3(b, o, zf(b)), P3(b, o, ze), MAST_LO, MAST_LO, MAT)  # below the roof: the full tube
        z1 = ze + 0.55 * (zt - ze); z2 = zt - TIP
        mm.beam(P3(b, o, ze), P3(b, o, z1), MAST_LO, MAST_LO, MAT)  # out of the roof's back edge
        mm.beam(P3(b, o, z1), P3(b, o, z2), MAST_HI, MAST_HI, MAT)  # tapering
        mm.beam(P3(b, o, z2), tops[-1], MAST_TIP, MAST_TIP, MAT)  # the point
    n = len(BS)
    for i in range(n - SPAN):  # the long cables: each top down to the roof's back edge SPAN masts along, both ways
        mm.beam(tops[i], edges[i + SPAN], CABLE, CABLE, MAT); mm.beam(tops[i + SPAN], edges[i], CABLE, CABLE, MAT)
    for i in range(n - 1):
        mm.beam(tops[i], tops[i + 1], CABLE, CABLE, MAT)  # along the tops
        (b1, o1), (b2, o2) = feet[i], feet[i + 1]
        zl1, zl2 = zf(b1) + 1.0, zf(b2) + 1.0; zu = min(rh(b1)[0], rh(b2)[0]) - 4.5
        mm.beam(P3(b1, o1, zl1), P3(b2, o2, zu), CHORD, CHORD, MAT); mm.beam(P3(b1, o1, zu), P3(b2, o2, zl2), CHORD, CHORD, MAT)
    mm.build(col)
    print('roof_truss: %d masts' % n)
