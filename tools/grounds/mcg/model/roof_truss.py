"""The Northern Stand's white roof frame (MCG): masts and the crossed lattice that hangs the roof.

Measured on the 2026 Google Earth 3D views (ponsford, wing_west, olympic; exact perspective solve of each mast's top
and foot on the roof's back edge, the two views agree within ~1 m). From the Ponsford-side screen through the MCC to
the Olympic-side screen, a mast stands at the roof's back edge about every 15 m and rises 10-20 m above the roof.
From each mast's top a tie runs down to the roof's back edge four masts along, both ways (photos 21 and 24: thin
cables crossing between tubular masts). Earth's olympic view, line-angle histogram over the frame: lines at
+-12-22 degrees and nothing steeper; four masts along matches it (+-12-22), three gives up to 27-32, two 27-37, the
next mast 42-57. The ties cross at several heights, which is the fine diamond mesh seen from the air. A chord runs
along the roof's back edge between the mast nodes, and an X fills each bay of the back wall below the roof.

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
NODE_IN = 0.0      # node row, as a fraction of the roof's depth in from its back edge (Earth: at the back edge)
SPAN = 4           # each tie runs from a mast's top to the node this many masts along
MAST = (0.6, 0.6)  # mast section, m: barely heavier than the ties (Earth; 1.0 m read as dark poles, r2)
DIAG = 0.45        # ties
CHORD = 0.30       # node-row chord and back-wall X
MAT = 'steel_white'  # white tubes (Earth, photos 21 and 24); galvanised grey read as dark scaffolding (r2)


def mast_bearings():
    return list(BS)


def build(MB, D, periodic, pol, zroof, col):
    ri = periodic(D['roof_inner']); ro = periodic(D['roof_outer']); rh = periodic(D['roof_h']); top = periodic(TOP)
    P3 = lambda b, r, z: (*pol(b, r), z)
    mm = MB('masts')
    tops, nodes, feet = [], [], []
    for b in BS:
        o = ro(b)[0]; rn = o - NODE_IN * (o - ri(b)[0])
        tops.append(P3(b, o, top(b)[0])); nodes.append(P3(b, rn, zroof(b, rn) + 0.2)); feet.append((b, o))
        mm.beam(P3(b, o, Z0), tops[-1], MAST[0], MAST[1], MAT)
    n = len(BS)
    for i in range(n - SPAN):  # the ties: each mast's top to the node SPAN masts along, both ways
        mm.beam(tops[i], nodes[i + SPAN], DIAG, DIAG, MAT); mm.beam(tops[i + SPAN], nodes[i], DIAG, DIAG, MAT)
    for i in range(n - 1):
        mm.beam(nodes[i], nodes[i + 1], CHORD, CHORD, MAT)  # chord along the roof's back edge
        (b1, o1), (b2, o2) = feet[i], feet[i + 1]
        zl = Z0 + 1.0; zu = min(rh(b1)[0], rh(b2)[0]) - 4.5
        mm.beam(P3(b1, o1, zl), P3(b2, o2, zu), CHORD, CHORD, MAT); mm.beam(P3(b1, o1, zu), P3(b2, o2, zl), CHORD, CHORD, MAT)
    mm.build(col)
    print('roof_truss: %d masts' % n)
