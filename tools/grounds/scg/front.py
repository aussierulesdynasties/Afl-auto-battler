"""The north stand's street front, measured off the photo of 2014 (an_3_5.jpeg) through its own camera: 50 points of the front (22 upright fins, the fins' and the awning's tips, the two floors' edges, the four
columns' feet) fit to .3 of a pixel with one lens and one scale, the deck's width off the satellite. Heights hang off the deck (YD): fins .81 over it, the slatted screen down to 3.9 under it, an open row of
sloped fins 2.04 m out, a terrace 9.7 under it, a slatted awning under that, the street 17.3 under it. All of it stood as one blank wall 20 m high."""
import numpy as np
from north import v3, quads, walls, flat, prism, post4, YD
from glbkit import box, beam, tube
F, XE, XW, N = -151., 22., -17.8, 21; G = 3.23; TER, BACK = YD - 9.54, -144.; X = np.linspace(XE, XW, N + 1); COL = (20.07, 8.27, -3.53, -15.3)
bx = lambda x0, x1, y0, y1, z0, z1: box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (abs(x1 - x0) / 2, 0, 0), (0, abs(y1 - y0) / 2, 0), (0, 0, abs(z1 - z0) / 2))


def rung(a, b, w, h): return beam(np.array(a, float), np.array(b, float), w, h).reshape(-1, 3, 3)


def build(O):
    a = lambda m, *t: O.add(m, np.concatenate([np.asarray(q, float).reshape(-1, 3, 3) for q in t])); s0, tip, aw = YD - 3.91, YD - 5.78, YD - 11.99
    # the deck's white edge, the slatted screen under it on its upright fins, the open row of sloped fins
    a('s_white', bx(XE, XW, YD - .35, YD + .03, F + .05, F + .3)); a('s_white', bx(XE, XW, s0 - .1, s0 + .1, F - .12, F + .12))
    a('s_slat', *[bx(XE, XW, y - .075, y + .075, F - .02, F + .04) for y in np.linspace(s0 + .27, YD - .52, 13)])
    a('s_slat', *[bx(x - .055, x + .055, s0, YD + .81, F - .22, F - .02) for x in X]); a('s_slat', *[rung((x, s0, F - .05), (x, tip, F - 2.04), .11, .2) for x in X]); a('s_slat', rung((XE, tip, F - 2.04), (XW, tip, F - 2.04), .12, .12))
    # the terrace, its glass rail, the glazing 7 m behind with its three doors
    a('s_deck', flat([(XE, F), (XE, BACK), (XW, BACK), (XW, F)], TER)); a('s_soffit', flat([(XE, F), (XE, BACK), (XW, BACK), (XW, F)], TER - .33)); a('s_white', bx(XE, XW, TER - .33, TER + .02, F, F + .15))
    for p, q in (((XE, F + .1), (XW, F + .1)), ((XE - .1, F), (XE - .1, BACK - .5)), ((XW + .1, F), (XW + .1, BACK - 2.5))):
        p, q = np.array(p), np.array(q); n = max(2, int(round(np.hypot(*(q - p)) / 1.9))); O.add('s_glass', quads(*[v3(np.array([w]), y) for w, y in ((p, TER + .1), (q, TER + .1), (q, TER + 1.05), (p, TER + 1.05))])); a('s_rail', rung(np.r_[p[0], TER + 1.1, p[1]], np.r_[q[0], TER + 1.1, q[1]], .06, .05), *[post4(np.r_[p[0], TER, p[1]] + np.r_[q[0] - p[0], 0, q[1] - p[1]] * f, 1.08, .025) for f in np.linspace(0, 1, n + 1)])
    O.add('s_glaz', walls(np.array([(XE, BACK), (XW, BACK)]), TER, YD - .4, False)); m = 2.083; D = (15.25, 2.72, -9.8); mu = np.arange(D[1] - m / 2 - 9 * m, XE - .3, m); mu = mu[mu > XW + 2.6]
    a('s_mull', *[bx(x - .04, x + .04, TER, YD - .4, BACK - .12, BACK) for x in mu]); a('s_mull', bx(XE, XW, TER + 2.86, TER + 2.94, BACK - .1, BACK))
    for d in D: a('s_white', bx(d - m / 2, d + m / 2, TER + 2.84, TER + 3.02, BACK - .22, BACK)); a('s_panel', *[bx(d + s * m / 2 - .05, d + s * m / 2 + .05, TER, TER + 2.9, BACK - .2, BACK) for s in (-1, 1)], bx(d - .05, d + .05, TER, TER + 2.84, BACK - .16, BACK))
    # four round columns from the street to the deck
    a('s_grey2', *[tube(np.array([x, 0., F + 2.8]), np.array([x, YD - .4, F + 2.8]), .33, n=12) for x in COL])
    # the slatted awning over the street, its ribs, the dark beam at its foot
    f0, f1 = np.array([TER - .33, F]), np.array([aw, F - 2.06]); t = np.linspace(.04, .96, 13); a('s_slat', *[rung((XE, *(f0 + (f1 - f0) * k)), (XW, *(f0 + (f1 - f0) * k)), .04, .125) for k in t]); a('s_slat', *[rung((x, TER - .36, F - .02), (x, aw, F - 2.06), .07, .12) for x in X]); a('s_slat', bx(XE, XW, aw - .12, aw + .06, F - 2.12, F - 2.))
    a('s_dgrey', bx(XE, XW, 7.35, 7.95, F + .1, F + .4)); O.add('s_soffit', flat([(XE, F + .1), (XE, BACK), (XW, BACK), (XW, F + .1)], 7.95))
    # the street floor: glass with its two pairs of orange piers between two stone walls (the slats on them in the photo are the awning's shadow); the west one is in north.outside
    g = [(16.75, BACK), (-14.3, BACK)]; O.add('s_glaz', walls(np.array(g), 0, 7.95, False)); O.add('s_dgrey', walls(np.array([(XE, BACK), (XW + .4, BACK)]), 7.95, TER, False)); a('s_mull', *[bx(x - .04, x + .04, G - .3, 7.95, BACK - .1, BACK) for x in np.arange(g[1][0] + .4, g[0][0], m)]); a('s_mull', bx(g[0][0], g[1][0], G + 2.7, G + 2.78, BACK - .1, BACK)); a('h_brick', *[bx(x - .25, x + .25, G - .3, 7.95, BACK - .5, BACK) for x in (10.65, 8.9, -9.24, -11.5)])
    O.add('s_stone', walls(np.array([(25.5, -144.6), (20.5, -146.63), (18.63, -146.33), (16.75, BACK)]), 0, 7.95, False))
