"""What stands round the SCG. build(): the Driver Avenue street front (Gate A, the long brick wall, the sheds, the round ticket kiosk, the stairs and escalators up to the Churchill).
near(): the buildings of the Entertainment Quarter and Moore Park in facades.bin. The file before had lost the last corner of every one (measured.json's outlines were cut by a point that was
not a repeat), so the long halls stood as wedges; they are built again here on the mapped outlines, and the old Showground hall, the curved studio block with its clock tower and the
red-tiled house are modelled from the aerials of about 2012 and 2015 and the overhead."""
import sys, os, math, json, types, numpy as np; sys.path[:0] = [os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')]
from rake import *
from glbkit import box, beam, tube
import plan
from town import srgb, ROOF, WALL
HERE = os.path.dirname(os.path.abspath(__file__))


def ground(x, z):          # the land's drawn height
    ear_shim(); import facades as fc; return fc.relief.relief_at(float(x), float(z), fc.LAND)


def street(O, text):
    """The wall, gate and lodges along Driver Avenue. Placed from two 2017 street photos solved together with the overhead: the front runs 4.2 degrees off north, every size below is a measured one (the two photos agree to about 5 cm)."""
    from heritage import Fr, wall, slope, disc, ring
    t_ = np.array([.0728, .9973]); f = Fr((3.312, -8.331), np.array([3.312, -8.331]) + t_); f.w = np.array([-t_[1], t_[0]]); W = 113.15; B = lambda *a: f.box(*a); Q = lambda s0, s1, w, y0, y1: f.q((s0, w, y0), (s1, w, y0), (s1, w, y1), (s0, w, y1))        # f(metres along, metres out to the street, y)
    def word(t, a, b, y, h, w, mat, font='Arial', weight='bold'): m = text(t, font, weight); k = m[..., 0].max(); O.add(mat, f(a + (b - a) * m[..., 0] / k, w, y + h * m[..., 1]).reshape(-1, 3, 3))
    # the long brick wall: a course proud round four sunk panels, the roller door under its white box, the shuttered window of the service office
    wall(O, f, W - .09, -42.15, -21.2, 0., 3.42, [(-34.88, 2.66, .04, 2.1), (-23.04, 1.8, 1.07, 2.04)], d=-.2, glass=None, trim=False, bars=False); O.add('h_brick', B(-42.15, -21.2, W - .6, W - .4, 0., 3.42)); O.add('h_dgreen', np.concatenate([Q(-36.21, -33.55, W - .28, .04, 2.1), Q(-23.94, -22.14, W - .2, 1.07, 2.04), B(-24., -22.08, W - .02, W + .1, 1.0, 1.08)] + [B(-23.04 + q * .87 - .05, -23.04 + q * .87 + .05, W - .15, W - .05, 1.07, 2.04) for q in (-1, 0, 1)] + [B(-36.21, -33.55, W - .28, W - .26, y, y + .03) for y in np.arange(.16, 2.05, .14)]))
    V = [-42.15, -41.48, -39.57, -38.98, -37.08, -36.21, -33.55, -32.68, -30.8, -30.1, -28.14, -23.94]; O.add('h_brick', np.concatenate([B(a, b, W - .09, W, 0., 3.42) for a, b in ((V[0], V[1]), (V[2], V[3]), (V[4], V[5]), (V[6], V[7]), (V[8], V[9]), (V[10], V[11]), (-22.14, -21.2))] + [B(a, b, W - .09, W, y0, y1) for a, b in ((V[1], V[2]), (V[3], V[4]), (V[7], V[8]), (V[9], V[10])) for y0, y1 in ((0., .77), (2.9, 3.42))] + [B(-23.94, -22.14, W - .09, W, y0, y1) for y0, y1 in ((0., 1.07), (2.04, 3.42))]))
    O.add('s_white', B(-36.33, -33.42, W - .02, W + .12, 2.08, 2.96)); O.add('h_flagr', np.concatenate([B(-41.42, -40.4, W - .1, W + .05, .78, 1.56), B(-38.23, -37.15, W - .1, W + .05, .91, 1.72), B(-23.99, -22.1, W, W + .04, 2.06, 2.6)]))
    for a, y in ((-41.42, .78), (-38.23, .91)): [word(t, a + o, a + o + l, y + h, .085, W + .055, 's_white') for q in (0., .54) for t, o, l, h in (('FIRE', .11 + q, .24, .6), ('HYDRANT', .03 + q, .44, .43))]
    word('SYDNEY SWANS', -23.55, -22.55, 2.42, .09, W + .045, 'h_cream'); word('SERVICE OFFICE', -23.7, -22.4, 2.2, .14, W + .045, 'h_cream')
    # the flat awning over it
    A = lambda x: .0076 * (x + 42.15); a, b, w1 = -42.15, -20.6, W + 2.65; ya, yb = -A(a), -A(b); P = lambda x, w, y: (x, w, y - A(x))
    O.add('h_dgreen', np.concatenate([f.q(P(a, w1, 3.45), P(b, w1, 3.45), P(b, w1, 3.97), P(a, w1, 3.97)), f.q(P(a, W - .4, 3.45), P(a, w1, 3.45), P(a, w1, 3.97), P(a, W - .4, 3.97)), f.q(P(b, W - .4, 3.45), P(b, w1, 3.45), P(b, w1, 3.97), P(b, W - .4, 3.97))])); O.add('h_under', f.q(P(a, W - .4, 3.45), P(b, W - .4, 3.45), P(b, w1, 3.45), P(a, w1, 3.45))); O.add('h_roof', f.q(P(a, W - .4, 3.95), P(b, W - .4, 3.95), P(b, w1 - .08, 3.93), P(a, w1 - .08, 3.93))); O.add('s_roof', f.bar(P(a, w1 - .03, 3.98), P(b, w1 - .03, 3.98), .07, .05)); O.add('h_brick', Q(a, b, W - .4, 0., 3.9))
    # the grey clad wall on to the light tower, the big 5 on the tower behind its steel arm
    O.add('s_post', B(-21.1, -17.2, W - .35, W - .25, 0., 2.88)); O.add('s_white', B(-21.14, -21.06, W - .25, W - .17, 0., 2.88)); word('5', -19.7, -18.75, 3.03, 1.95, 112.98, 's_white'); O.add('w_steel', B(-20.6, -18., 113.05, 113.15, 3.46, 3.8))
    # the two little brick lodges
    LION = np.array([(0, 38), (7, 42), (13, 33), (22, 22), (31, 14), (24, 9), (14, 14), (15, 4), (24, -7), (22, -26), (10, -32), (2, -26), (12, -18), (8, -6), (0, 6), (5, 20)]) / 98. * .56; LT = earclip(LION)
    for c, dy in ((-43.44, 0.), (-52.57, .07)):
        a, b, w0, w1 = c - 1.32, c + 1.3, 110.85, W + .1; h = 4.4 + dy; O.add('h_brick', np.concatenate([Q(a, b, w0, 0., h)] + [f.q((z, w0, 0), (z, w1, 0), (z, w1, h), (z, w0, h)) for z in (a, b)])); wall(O, f, w1, a, b, 0., h, [(c, .81, .3 + dy, 2.16 + dy)], d=-.25, glass='h_dgreen', trim=False, bars=False)
        O.add('h_cream', np.concatenate([B(c + q * .51 - .11, c + q * .51 + .11, w1, w1 + .08, .0, 2.28 + dy) for q in (-1, 1)] + [B(c - .62, c + .62, w1, w1 + .08, 2.28 + dy, 2.62 + dy), B(c - .68, c + .68, w1, w1 + .22, 2.6 + dy, 2.7 + dy)] + [B(c + q * .6 - .07, c + q * .6 + .07, w1 + .05, w1 + .18, 2.24 + dy, 2.6 + dy) for q in (-1, 1)] + [B(x0, x1, w1, w1 + .07, 0., .4 + dy) for x0, x1 in ((a - .05, c - .62), (c + .62, b + .05))] + [f.box(z - .05, z + .05, w0, w1 + .07, 0., .4 + dy) for z in (a, b)] + [B(a - .06, b + .06, w0, w1 + .1, 3.96 + dy, 4.12 + dy), B(a - .1, b + .1, w0, w1 + .16, 4.12 + dy, h)])); O.add('h_red', B(c - .72, c + .72, w1, w1 + .26, 2.7 + dy, 2.76 + dy)); O.add('s_step', B(c - .5, c + .5, w1 - .25, w1 + .06, 0., .3 + dy))
        y = 3.385 + dy; O.add('h_dgreen', B(c - .43, c + .43, w1, w1 + .03, y - .24, y + .24)); O.add('h_cream', B(c - .39, c + .39, w1 + .03, w1 + .045, y - .205, y + .205)); O.add('s_dark', np.concatenate([ring(f, c, w1 + .055, y, .115, .175, n=16)] + [np.array([[f(c + q * (.38 - .0 - LION[v][0]), w1 + .055, y + LION[v][1] * .85) for v in t] for t in LT]) for q in (-1, 1)] + [B(c - .03, c + .03, w1 + .045, w1 + .055, y - .08, y + .08)]))
        P = [(c - 1.84, 110.0), (c + 1.84, 110.0), (c + 1.84, W + .82), (c - 1.84, W + .82)]; e = 4.52 + dy; [slope(O, f, (*P[i], e), (*P[(i + 1) % 4], e), (c, 111.98, 5.31 + dy)) for i in range(4)]; O.add('h_dgreen', np.concatenate([f.bar((*P[i], e - .06), (*P[(i + 1) % 4], e - .06), .1, .15) for i in range(4)])); O.add('h_under', f.q(*[(*p_, h) for p_ in P])); O.add('h_red', np.concatenate([B(c + x - .04, c + x + .04, w1 + .16, W + .76, h - .09, h) for x in np.linspace(-1.5, 1.5, 6)]))
    # the gate between them: two roller doors under their white box, the name board, Gate A and its door, the green roof on two posts
    a, b = -51.25, -44.76; D = [(-51.02, -48.91), (-48.75, -46.66)]; O.add('h_brick', np.concatenate([B(a, b, W - .3, W, 2.18, 3.6), B(-46.66, -45.87, W - .3, W, 0., 2.18), B(-45.13, b, W - .3, W, 0., 2.18), B(a, -51.02, W - .3, W, 0., 2.18)])); O.add('h_dgreen', np.concatenate([B(p_, q_, W - .22, W - .16, .36, 2.35) for p_, q_ in D] + [B(p_, q_, W - .16, W - .14, y, y + .03) for p_, q_ in D for y in np.arange(.44, 2.3, .1)] + [B(-48.91, -48.75, W - .2, W - .08, .36, 2.35), B(-45.87, -45.13, W - .2, W - .14, .38, 2.18)])); O.add('h_cream', np.concatenate([B(-51.2, -46.66, W - .2, W + .05, 0., .36), B(-46.66, -45.87, W, W + .06, 0., .55), B(-45.13, -44.78, W, W + .06, 0., .5)])); O.add('s_step', B(-45.87, -45.13, W - .2, W + .05, 0., .38)); O.add('s_white', B(-51.08, -46.58, W, W + .2, 2.31, 2.55))
    O.add('h_cream', B(-50.94, -45.16, W, W + .04, 2.54, 2.93)); word("SYDNEY CRICKET GROUND MEMBERS' ENTRANCE", -50.8, -45.29, 2.655, .17, W + .05, 'h_letter', 'Palatino Linotype', 'normal'); O.add('h_dgreen', B(-46.56, -45.93, W, W + .05, 1.535, 2.17)); word('A', -46.42, -46.09, 1.69, .37, W + .06, 's_white'); word('Gate', -46.5, -46.32, 2.03, .07, W + .06, 's_white')
    for z in (-51.23, -45.03): O.add('h_dgreen', B(z - .05, z + .05, W + .62, W + .72, 0., 3.32)); O.add('h_dgreen', f.bar((z, W + .67, 3.0), (z, W, 3.0), .08)); 
    n0, n1, ew, rw_, bw_ = -51.87, -44.1, W + .81, 111.85, 109.75; yn, ys = 3.42, 3.34; O.add('h_roof', np.concatenate([f.fan((n0, ew, yn), (n1, ew, ys), (b, W + .1, 3.64), (b, rw_, 4.26), (a, rw_, 4.33), (a, W + .1, 3.7)), f.q((a, bw_, yn), (b, bw_, ys), (b, rw_, 4.26), (a, rw_, 4.33)), f.tri((n0, ew, yn), (n0, W + .1, yn), (a, W + .1, 3.7)), f.tri((n1, ew, ys), (n1, W + .1, ys), (b, W + .1, 3.64))])); O.add('h_under', f.q((n0, W - .1, yn - .1), (n1, W - .1, ys - .1), (n1, ew, ys - .1), (n0, ew, yn - .1))); O.add('h_dgreen', np.concatenate([f.bar((n0, ew, yn - .08), (n1, ew, ys - .08), .1, .16), f.bar((n0, W + .1, yn - .08), (n0, ew, yn - .08), .08, .16), f.bar((n1, W + .1, ys - .08), (n1, ew, ys - .08), .08, .16), f.bar((a, rw_, 4.35), (b, rw_, 4.28), .16, .05)])); O.add('h_brick', Q(a, b, bw_ + .2, 0., 3.4)); O.add('h_red', np.concatenate([B(x - .04, x + .04, W, ew - .06, 3.12, 3.22) for x in np.linspace(-51., -44.95, 15)]))
    for z, q in ((a, -1), (b, 1)): O.add('h_corb', np.concatenate([B(z - .02 if q > 0 else z - .02, z + .02, w_ - .1, w_ + .1, 3.42 + (4.33 - 3.42) * (W + .81 - w_) / 2.1, 3.62 + (4.33 - 3.42) * (W + .81 - w_) / 2.1) for w_ in np.arange(W + .02, W - 1.2, -.2)]))
    # the parking sign and the ticket machine on the path
    O.add('w_steel', np.concatenate([B(-31.51, -31.45, 116.27, 116.33, -.1, 2.66), B(-30.35, -30.1, 115.78, 116., -.1, 1.25)])); O.add('h_yellow', B(-31.7, -31.27, 116.33, 116.35, 2.38, 2.66)); O.add('s_white', B(-31.6, -31.37, 116.33, 116.35, 1.98, 2.36))
    # north of the gate: the low booth, a flat white roof behind its wall, the iron gates, the long shed
    slope(O, f, (-59.4, 114.5, 2.6), (-54.7, 114.5, 2.6), (-55.1, 113.4, 3.2), (-59., 113.4, 3.2)); O.add('h_dgreen', np.concatenate([f.box(-59.2, -54.9, 113.2, 113.3, 1., 2.6), f.bar((-59.4, 114.5, 2.55), (-54.7, 114.5, 2.55), .08, .12)])); wall(O, f, W, -65.6, -53.87, 0., 3.4, [(-61.9, 1., 1.2, 2.1)], d=-.2, glass='h_dgreen', trim=False, bars=False); O.add('h_cream', f.box(-65.6, -53.9, 112.95, 113.25, 3.4, 3.52)); O.add('s_white', f.q((-64.9, 113., 3.75), (-54.95, 113., 3.75), (-54.95, 109.1, 3.95), (-64.9, 109.1, 3.95))); O.add('h_brick', np.concatenate([f.q((-64.9, 109.1, 0), (-54.95, 109.1, 0), (-54.95, 109.1, 3.95), (-64.9, 109.1, 3.95)), f.q((-64.9, 109.1, 0), (-64.9, 113.1, 0), (-64.9, 113.1, 3.8), (-64.9, 109.1, 3.95)), f.q((-54.95, 109.1, 0), (-54.95, 113.1, 0), (-54.95, 113.1, 3.8), (-54.95, 109.1, 3.95))]))
    a = np.linspace(-1, 1, 11); P = [(-49. + 6.6 * t, 3.35 + 1.05 * (1 - t * t)) for t in a]; O.add('s_white', np.concatenate([f.q((p[0], 106., p[1]), (q[0], 106., q[1]), (q[0], 109.4, q[1]), (p[0], 109.4, p[1])) for p, q in zip(P[:-1], P[1:])])); O.add('h_brick', np.concatenate([f.fan(*[(p[0], w, p[1] - .02) for p in P], (P[-1][0], w, 0.), (P[0][0], w, 0.)) for w in (106.05, 109.35)] + [f.q((z, 106.05, 0), (z, 109.35, 0), (z, 109.35, 3.35), (z, 106.05, 3.35)) for z in (-55.6, -42.4)]))
    f = Fr((0., 0.), (0., 1.)); f.w = np.array([-1., 0.])        # the iron gates and the long shed stand square to the map
    O.add('s_post', np.concatenate([f.box(z - .02, z + .02, 114.5, 114.54, .1, 2.7) for z in np.arange(-69.8, -66.2, .17)] + [f.box(-69.9, -66.2, 114.48, 114.56, y, y + .07) for y in (.2, 1.5, 2.6)])); O.add('h_brick', np.concatenate([f.box(z - .3, z + .3, 114.2, 114.8, 0., 3.2) for z in (-70.2,)]))
    z0, z1, w0, w1 = -101., -71., 105.4, 116.2; O.add('s_roof', np.concatenate([f.q((z0, w1 - .5, 4.3), (z1, w1 - .5, 4.3), (z1, w0, 5.0), (z0, w0, 5.0))])); O.add('w_slab', f.box(z0, z1, w1 - .6, w1 - .5, 4.1, 4.32)); O.add('h_brick', np.concatenate([f.box(z0, -70.4, w1, w1 + .3, 0., 3.6)] + [f.q((z, w0 + .3, 0), (z, w1, 0), (z, w1, 4.2), (z, w0 + .3, 4.9)) for z in (z0 + .3,)] + [f.box(z - .25, z + .25, w1 + .28, w1 + .42, 0., 3.5) for z in np.arange(z0 + .5, z1, 4.2)])); O.add('h_cream', f.box(z0, -70.4, w1 - .05, w1 + .36, 3.6, 3.72)); O.add('w_panel', f.q((z0, w0 + .3, 0), (z1 - 2., w0 + .3, 0), (z1 - 2., w0 + .3, 4.9), (z0, w0 + .3, 4.9))); O.add('s_dark', f.q((z1 - 2., w0 + .3, 0), (z1 - 2., w1, 0), (z1 - 2., w1, 4.2), (z1 - 2., w0 + .3, 4.9))); O.add('s_post', np.concatenate([f.box(z1 - .4, z1 - .2, w - .1, w + .1, 0., 4.3) for w in (w0 + .3, 110.5, w1 - .8)]))
    # stone bollards along the kerb (2017 street photo: 29 m from it, .86 high)
    for t in np.arange(-100., 60., 1.8): x = -129.2 + .085 * (t + 36.); g = ground(x, t); O.add('s_conc', np.concatenate([tube((x, g - .1, t), (x, g + .74, t), .2, .16, n=4), tube((x, g + .74, t), (x, g + .86, t), .16, .06, n=4)]))


def churchill_side(O):
    """South of the Brewongle's glazed corner: the round ticket kiosk at the tower's foot, the slatted shed, the stairs and escalators from the street up to the decks."""
    c = [(-101.4, 88.2), (-101.4, 95.)]; r = 2.9; a = np.linspace(math.pi, 2 * math.pi, 11); L = [(c[0][0] + r * math.cos(t), c[0][1] + r * math.sin(t)) for t in a] + [(c[1][0] + r * math.cos(t - math.pi), c[1][1] + r * math.sin(t - math.pi)) for t in a]; P = np.array(L); Q = np.roll(P, -1, 0); g = lambda y0, y1, k=1.: quads(*[v3(c0 + (p - c0) * k, y) for p, y in ((P, y0), (Q, y0), (Q, y1), (P, y1))]); c0 = np.array([-101.4, 91.6])
    O.add('s_white', g(0., 1.1)); O.add('w_glass', g(1.1, 2.7, .97)); O.add('w_slab', np.concatenate([g(2.7, 3.7, 1.03), [[(p[0], 3.7, p[1]), (q[0], 3.7, q[1]), (c0[0], 3.85, c0[1])] for p, q in zip(c0 + (P - c0) * 1.03, c0 + (Q - c0) * 1.03)]]))
    for x0, z0, x1, z1 in ((-98.3, 93.6, -94.7, 93.6), (-94.7, 93.6, -94.7, 97.6), (-94.7, 97.6, -98.6, 97.6), (-98.6, 97.6, -98.6, 95.)): O.add('w_plant', beam((x0, 1.5, z0), (x1, 1.5, z1), .14, 3.))
    x0, x1, z0, z1 = -100.4, -94.4, 100., 120.; O.add('s_roof', box(((x0 + x1) / 2, 4.45, (z0 + z1) / 2), ((x1 - x0) / 2, 0, 0), (0, .12, 0), (0, 0, (z1 - z0) / 2))); O.add('w_panel', np.concatenate([beam((x, 2.15, z0), (x, 2.15, z1), .12, 4.3) for x in (x0 + .2, x1 - .2)] + [beam((x0 + .2, 2.15, z), (x1 - .2, 2.15, z), .12, 4.3) for z in (z0 + .1, z1 - .1)])); O.add('w_slab', np.concatenate([beam((x0 - 2.2, 4.3, z), (x0, 4.3, z), .1, .28) for z in np.arange(z0, z1 + .1, .8)] + [beam((x1, 4.3, z), (x1 + 1.2, 4.3, z), .1, .28) for z in np.arange(z0, z1 + .1, .8)] + [beam((x0 - 2.2, 4.3, z0), (x0 - 2.2, 4.3, z1), .12, .3)] + [beam((x0 - 2.1, 0, z), (x0 - 2.1, 4.2, z), .14) for z in np.linspace(z0, z1, 5)])); m = np.array([-97.6, 6., 110.4]); K = [(-99.6, 4.6, 108.4), (-95.6, 4.6, 108.4), (-95.6, 4.6, 112.4), (-99.6, 4.6, 112.4)]; O.add('w_glass', np.array([[K[i], K[(i + 1) % 4], m] for i in range(4)])); O.add('w_slab', np.concatenate([beam(k, m, .09) for k in K]))
    O.add('s_brown', np.concatenate([beam((-101., 1.2, z), (-101., 1.2, z + 2.4), .1, 2.4) for z in np.arange(121., 133., 2.56)])); O.add('h_brick', np.concatenate([box((-100.6, 1.9, z), (.75, 0, 0), (0, 1.9, 0), (0, 0, .75)) for z in (141.1, 145.5)])); O.add('h_cream', np.concatenate([box((-100.6, 3.9, z), (.9, 0, 0), (0, .12, 0), (0, 0, .9)) for z in (141.1, 145.5)]))
    # decks at 5.0 and 9.25, stairs in two flights each, the escalators beside them
    C = Line(plan.RC['W_back']); A, B = 5., 9.25; sx = lambda x: float(np.interp(-x, -C.P(np.linspace(0, 95, 200), 1.2)[:, 0][::1], np.linspace(0, 95, 200))) if 0 else float(np.linspace(0, 95, 400)[np.argmin(np.abs(C.P(np.linspace(0, 95, 400), 1.2)[:, 0] - x))]); cur = lambda xa, xb: C.P(np.linspace(sx(xa), sx(xb), 14), 1.2)
    Z1 = 134.4; PA = np.concatenate([cur(-79., -67.), [(-67., 121.4), (-69.6, 121.4), (-69.6, Z1), (-76.3, Z1), (-76.3, 120.4)]]); PB = np.concatenate([cur(-63.4, -46.), [(-46., Z1), (-60.8, Z1), (-60.8, 128.), (-69.3, 128.), (-69.3, 121.3), (-63.4, 121.3)]])
    for P_, y in ((PA, A), (PB, B)):
        T = earclip(P_); [O.add(m_, np.array([[v3(P_[i], h)[0] for i in t] for t in T])) for m_, h in (('s_floor', y), ('w_soff', y - .5))]; q = np.roll(P_, -1, 0); O.add('s_wall', quads(v3(P_, y - .5), v3(q, y - .5), v3(q, y + .02), v3(P_, y + .02)))
    def rail(p, q, y0, y1):
        p, q = np.array(p, float), np.array(q, float); n = max(1, round(np.hypot(*(q - p)) / 1.8)); t = np.linspace(0, 1, n + 1); X = [np.array([*(p + (q - p) * k)])[[0, 0, 1]] * [1, 0, 1] + UP * (y0 + (y1 - y0) * k) for k in t]; O.add('w_steel', np.concatenate([post4(x, 1.08, .035) for x in X] + [beam(X[0] + UP * h, X[-1] + UP * h, .05) for h in (1.08, .75, .42)]))
    for p, q, y in (((-79., 109.5), (-76.3, 120.4), A), ((-76.3, 128.8), (-76.3, Z1), A), ((-76.3, Z1), (-69.6, Z1), A), ((-69.3, 128.), (-60.8, 128.), B), ((-69.3, 121.3), (-69.3, 128.), B), ((-63.4, 121.3), (-69.3, 121.3), B), ((-60.8, Z1), (-46., Z1), B)): rail(p, q, y, y)
    O.add('s_wall', np.concatenate([quads(*[np.array([v]) for v in ((x0, 0, Z1), (x1, 0, Z1), (x1, y - .4, Z1), (x0, y - .4, Z1))]) for x0, x1, y in ((-76.3, -69.6, A), (-69.6, -60.8, A), (-60.8, -46., B))])); O.add('s_conc', np.concatenate([tube((x, 0, z), (x, y, z), .3, n=8) for x, z, y in ((-75.8, 129.5, A - .5), (-75.8, 121., A - .5), (-69.8, 121.8, B - .5), (-69.8, 127.5, B - .5), (-61.3, 127.5, B - .5), (-55., 129., B - .5))]))
    for x0, x1, y0, y1, z0, z1 in ((-85.6, -76.3, 1.0, A, 120.6, 128.7), (-70.0, -60.8, A, B, 128.1, 134.2)):
        n = 28; l = 1.4; r_ = (x1 - x0 - l) / n; X = [x0 + r_ * i + (l if i > n // 2 else 0) for i in range(n + 1)]; h = (y1 - y0) / n; T = []
        for i in range(n): y = y0 + h * i; T += [quads(*[np.array([v]) for v in ((X[i], y, z0), (X[i], y, z1), (X[i], y + h, z1), (X[i], y + h, z0))]), quads(*[np.array([v]) for v in ((X[i], y + h, z0), (X[i], y + h, z1), (X[i + 1], y + h, z1), (X[i + 1], y + h, z0))])]
        O.add('s_step', np.concatenate(T)); m = n // 2; O.add('s_wall', np.concatenate([np.array([[(x0, y0, z), (x1, y1, z), (x1, y0, z)]]) for z in (z0, z1)]))
        for z in np.linspace(z0 + .1, z1 - .1, 6): O.add('w_steel', np.concatenate([np.concatenate([beam((X[a], y0 + h * a + .95, z), (X[b], y0 + h * b + .95, z), .055)] + [post4((X[i], y0 + h * i, z), .95, .04) for i in range(a, b + 1, 4)]) for a, b in ((0, m), (m + 1, n))]))
    for (xa, za), (xb, zb), y0, y1 in (((-85.2, 110.6), (-77.6, 115.2), .95, A), ((-73.2, 115.9), (-64.6, 119.6), A, B)):
        p, q = np.array([xa, y0, za]), np.array([xb, y1, zb]); t = (q - p) / np.linalg.norm(q - p); s = np.array([-(zb - za), 0, xb - xa]); s /= np.linalg.norm(s); e = np.array([t[0], 0, t[2]]) / np.hypot(t[0], t[2])
        for k in (-1.7, 0., 1.7):
            o = s * k; O.add('s_brown', beam(p + o - UP * .1, q + o - UP * .1, 1.0, .5)); O.add('w_steel', np.concatenate([beam(p + o + s * j + UP * .5, q + o + s * j + UP * .5, .12, .9) for j in (-.62, .62)])); O.add('w_plant', beam(p + o - e * .8 + UP * .0, p + o + UP * .0, 1.4, .16))


def under(O):
    """The ground under and between the stands: the land's own ring starts 100 m from the middle, so inside that the sky showed through behind the screen and under the street walls.
    Asphalt from under the front rows out to just past 100 m, where it dips below the land."""
    T = np.radians(np.arange(0, 360.1, 2.)); C = np.c_[np.cos(T), np.sin(T)]; F = plan.fence(2.4); P = np.degrees(np.arctan2(F[:, 1], F[:, 0])) % 360; o = P.argsort(); r = np.interp(np.degrees(T) % 360, P[o], np.hypot(*F[o].T), period=360)
    g = lambda q, d: np.c_[q[:, 0], [ground(*p) + d for p in q], q[:, 1]]; I = C * np.minimum(r, 99.)[:, None]; R = [np.c_[I[:, 0], np.full(len(I), -.03), I[:, 1]], g(C * 99.9, -.03), g(C * 101.6, -.3)]
    [O.add('s_land', quads(a[1:], a[:-1], b[:-1], b[1:])) for a, b in zip(R[:-1], R[1:])]


def build(O, text): street(O, text); churchill_side(O); under(O)


# ---------------------------------------------------------------------------- facades.bin
HAND = {541, 539, 557, 555}      # built here from the photos


def ear_shim():
    m = types.ModuleType('mapbox_earcut')
    def tri(P, ends):
        assert len(ends) == 1, 'no holes here'; return np.array(earclip(np.asarray(P, float)[:, :2])).ravel()
    m.triangulate_float64 = tri; sys.modules['mapbox_earcut'] = m


def near(out):
    ear_shim(); import facades as fc; H = lambda x, z: fc.relief.relief_at(float(x), float(z), fc.LAND)
    raw = np.fromfile(os.path.join(HERE, 'near_buildings.bin'), '<f4'); i = 0; meas = json.load(open(os.path.join(HERE, 'measured.json')))
    def setup(key, b):
        m = meas.get(key)
        if m and b in fc.SPEC:
            h, kind, rise, w, roof, solid = fc.SPEC[b]
            if m.get('eave') is not None: h = m['eave']; rise = max(m['ridge'] - m['eave'], 0.) if kind != 'flat' and m.get('ridge') is not None else rise
            if m.get('roof_colour'): roof = tuple(m['roof_colour'])
            fc.SPEC[b] = (h, kind, rise, w, roof, solid)
    F = []
    while i < len(raw):
        b, n = int(raw[i]), int(raw[i + 1]); r = raw[i + 1:i + 3 + 2 * n]; i += 3 + 2 * n; F.append(r[2:].reshape(-1, 2))
        if b in HAND or fc.inside(fc.ALLIANZ, r[2:].reshape(-1, 2)): continue
        setup(str(b), b); fc.building(r, b)
    for k, e in enumerate(json.load(open(os.path.join(HERE, 'unmapped.json')))):
        if e['ge_blob'] == 49: continue      # the long shed on Driver Avenue: street()
        b = 100000 + k; foot = np.array(e['footprint'], float); F.append(foot); fc.SPEC[b] = (float(e['eave']), e['roof'], float(e['rise']), getattr(fc, e['walls']), getattr(fc, e['roof_colour']), e['solid']); setup('u%d' % e['ge_blob'], b); fc.building(np.r_[len(foot), e['eave'], foot.ravel()].astype('<f4'), b)
    G = np.array(fc.tris, '<f4').reshape(-1, 3, 9); fc.tris.clear()
    K = Paint(H); hall(K); studio(K); tiled(K); saw(K); A = np.concatenate([calm(G, F), K.array(), courts(H)]); A.astype('<f4').tofile(out); print('facades.bin', len(G), 'mapped +', len(A) - len(G), 'modelled triangles'); return A


def calm(A, F):
    """The mapped buildings' paint: each roof the tone it has in the aerial (town.py), the walls neutral and dark enough for the sun. facades.py had warmed both against an older, bluer light and
    the whole town filmed as cream."""
    import town
    A = np.array(A, float); c = A[:, 0, 6:9]; L = (c @ [.3, .6, .1])[:, None]; red = (c[:, 0] > 1.75 * c[:, 1]) | ((c[:, 0] > 1.35 * c[:, 1]) & (c[:, 0] > 2.6 * c[:, 2]))
    w = np.where((c.max(1) < .24)[:, None], c, np.where(red[:, None], c * [.62, .5, .62], L * np.array([.86, .84, .8]) * .3 + c * np.array([.86, .84, .95]) * .7)); n, r = town.lay(w, np.abs(A[:, 0, 4]) > .3, A[:, :, [0, 2]].mean(1), F, town.tones(F))
    A[:, :, 6:9] = n[:, None]; return A


def courts(H):
    """The members' pool by the north-west building and the ball courts by the Showring, laid as they are painted: traced on the overhead of 2025, metres (x, z). Each lies on its own slab."""
    K = Paint(H); K.c = np.array([0., -999., 0.]); at = [None]
    def lie(x0, z0, x1, z1, level=False):      # the plane these lie in: the land's own slope, clear of its bumps
        X = np.array([(x, z, 1.) for x in np.linspace(x0, x1, 13) for z in np.linspace(z0, z1, 13)]); h = np.array([H(*p[:2]) for p in X]); c = np.linalg.lstsq(X, h, rcond=None)[0] if not level else np.array([0., 0., h.max()]); c[2] += max(0., (h - X @ c).max()); at[0] = c
    def slab(P, y, col, edge=None):
        P = np.array(P, float); h = [at[0] @ (*p, 1.) + y for p in P]; V = [(p[0], a, p[1]) for p, a in zip(P, h)]; K.add([[V[0], V[1], V[2]], [V[0], V[2], V[3]]], col, 'roof')
        if edge: [K.add(quads(*[np.array([v]) for v in (V[i], V[(i + 1) % 4], np.array(V[(i + 1) % 4]) - UP * edge, np.array(V[i]) - UP * edge)]), (150, 146, 138)) for i in range(4)]
    def line(p, q, w, y, col):
        p, q = np.array(p, float), np.array(q, float); u = (q - p) / np.hypot(*(q - p)); n = np.array([-u[1], u[0]]) * w / 2; slab([p - n, q - n, q + n, p + n], y, col)
    def frame(o, a, b, rects, lines, y, col=(226, 226, 230), w=.1):      # o: a corner, a, b: the court's two sides as vectors; the painted lines in shares of them
        X = lambda u, v: np.array(o) + np.array(a) * u + np.array(b) * v
        for u0, v0, u1, v1 in rects: [line(X(*p), X(*q), w, y, col) for p, q in (((u0, v0), (u1, v0)), ((u1, v0), (u1, v1)), ((u1, v1), (u0, v1)), ((u0, v1), (u0, v0)))]
        for u0, v0, u1, v1 in lines: line(X(u0, v0), X(u1, v1), w, y, col)
    # the pool: 50 m by 10, a pale deck round it, white coping, the lane ropes
    lie(-121., -181., -60., -159., True); deck = [(-120.6, -174.4), (-61.2, -180.2), (-60.6, -161.), (-120., -159.4)]; slab(deck, .05, (176, 160, 142), .7); A, B, C, D = (-118.2, -171.8), (-68.2, -176.8), (-68.2, -166.2), (-117.6, -162.2); slab([A, B, C, D], .1, (38, 112, 124))
    for p, q in ((A, B), (B, C), (C, D), (D, A)): line(p, q, .45, .13, (214, 208, 198))
    A, B, C, D = map(np.array, (A, B, C, D))
    for t in (.44, .66): line(A + (D - A) * t + (B - A) * .09, B + (C - B) * t - (B - A) * .09, .28, .12, (170, 206, 204))
    # the courts: lilac tennis north and south, blue with rose between
    LIL, BLU, ROSE = (112, 106, 146), (40, 70, 130), (206, 116, 136)
    lie(102., 164., 126., 178.); slab([(102.6, 166.6), (125.2, 164.8), (125., 176.4), (102.8, 177.6)], .08, LIL, .3); frame((104.4, 168.6), (19., -1.2), (.3, 7.6), [(0, 0, 1, 1)], [(.5, 0, .5, 1), (.23, .5, .77, .5), (.23, 0, .23, 1), (.77, 0, .77, 1)], .11)
    lie(103., 176., 125., 198.); slab([(104., 177.6), (124.8, 176.6), (124.2, 196.4), (104.6, 197.2)], .08, BLU, .3)
    for x, z in ((106.6, 180.), (115.6, 179.2)): slab([(x + .1, z + 4.7), (x + 6.4, z + 4.4), (x + 6.4, z + 9.), (x + .1, z + 9.3)], .1, ROSE); frame((x, z), (6.5, -.2), (.1, 13.4), [(0, 0, 1, 1)], [(.5, 0, .5, .34), (.5, .69, .5, 1), (0, .515, 1, .515)], .13)
    lie(102., 197., 126., 218.)
    for x0, x1 in ((102.8, 113.), (115.6, 125.)): slab([(x0, 197.8), (x1, 197.4), (x1 + .3, 217.2), (x0 + .3, 217.8)], .08, LIL, .3); frame((x0 + 1.1, 198.6), (x1 - x0 - 2.2, -.2), (.3, 17.8), [(0, 0, 1, 1)], [(.13, 0, .13, 1), (.87, 0, .87, 1), (.13, .27, .87, .27), (.13, .73, .87, .73), (.5, .27, .5, .73), (0, .5, 1, .5)], .11)
    lie(20., 209., 49., 234.); slab([(20.1, 210.6), (46.8, 210.), (48., 231.8), (21.3, 233.2)], .08, (44, 58, 112), .3); return K.array()


class Paint:
    """Triangles with a colour (as a photo has it, 0..255) and a normal turned away from a centre."""
    def __init__(s, H): s.T = []; s.H = H; s.c = np.zeros(3)
    def add(s, T, col, kind=None):
        T = np.asarray(T, float).reshape(-1, 3, 3); n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); l = np.linalg.norm(n, axis=1); T, n = T[l > 1e-7], n[l > 1e-7] / l[l > 1e-7][:, None]; out = ((T.mean(1) - s.c) * n).sum(1); up = np.abs(n[:, 1]) > .3; g = np.where(up, n[:, 1] if s.c[1] < 900 else out, out); n = n * np.where(g < 0, -1, 1)[:, None]
        s.T.append(np.concatenate([T, np.repeat(n[:, None], 3, 1), np.broadcast_to(srgb(col) / (ROOF if kind == 'roof' else WALL), T.shape)], 2))
    def array(s): return np.concatenate(s.T)
    def quad(s, a, b, c, d, col, kind=None): s.add(quads(*[np.array([p], float) for p in (a, b, c, d)]), col, kind)
    def box(s, p, q, t, h, col, kind=None): s.add(beam(p, q, t, h), col, kind)
    def wall(s, p, q, y0, y1, floors, bay, col, glass=(58, 70, 84), pier=.45, out=.5, sill=.28, head=.12, inset=.35, beam_=None):
        """A wall p to q (plan) with a window in every bay of every floor: piers and floor beams stand proud, the glass is set back."""
        p, q = np.array(p, float), np.array(q, float); L = np.hypot(*(q - p)); t = (q - p) / L; n = np.array([t[1], -t[0]]); n *= np.sign(n @ ((p + q) / 2 - s.c[[0, 2]])); N = max(1, round(L / bay)); X = lambda u, d, y: (*(p + t * u + n * d)[:1], y, (p + t * u + n * d)[1]); b = L / N; fh = (y1 - y0) / floors; bc = beam_ or col
        s.quad(X(0, -inset, y0), X(L, -inset, y0), X(L, -inset, y1), X(0, -inset, y1), glass)
        for i in range(N + 1): u = min(max(i * b, pier / 2), L - pier / 2); s.add(box(X(u, (out - inset) / 2, (y0 + y1) / 2), np.array([t[0], 0, t[1]]) * pier / 2, (0, (y1 - y0) / 2, 0), np.array([n[0], 0, n[1]]) * (out + inset) / 2), bc)
        for k in range(floors + 1):
            a = max(y0, y0 + fh * k - fh * head); e = min(y1, y0 + fh * k + fh * sill)
            if e - a > .02: s.quad(X(0, 0, a), X(L, 0, a), X(L, 0, e), X(0, 0, e), col); s.quad(X(0, 0, e), X(L, 0, e), X(L, -inset, e), X(0, -inset, e), col); s.quad(X(0, 0, a), X(L, 0, a), X(L, -inset, a), X(0, -inset, a), col)


BRICK, WHITE, GREYROOF, CREAM = (138, 78, 62), (236, 236, 230), (196, 202, 202), (226, 204, 164)


def hall(K):
    """The old Showground hall behind the Dally Messenger Stand: a long shallow curved roof, its south-west side stepped down in white-edged terraces of dark glass, blind brick ends."""
    W, S, N = np.array([118.7, -28.2]), np.array([184.1, 34.3]), np.array([149.8, -60.4]); a = (S - W) / np.hypot(*(S - W)); p = (N - W) / np.hypot(*(N - W)); L = 90.4; X = lambda s, t, y: (*(W + a * s + p * t)[:1], y, (W + a * s + p * t)[1]); m = W + a * L / 2 + p * 24; K.c = np.array([m[0], 10, m[1]]); g = 8.2
    R = [(12.3, 27.2), (15.5, 27.7), (19.5, 28.1), (24., 28.25), (30., 28.15), (36., 27.7), (41., 27.1), (45., 26.4)]
    for (t0, y0), (t1, y1) in zip(R[:-1], R[1:]): K.quad(X(.5, t0, y0), X(L - .5, t0, y0), X(L - .5, t1, y1), X(.5, t1, y1), GREYROOF, 'roof')
    ST = [(12.3, 27.2), (9.2, 25.3), (6.3, 23.1), (3.4, 20.5), (.8, 17.4), (.2, 13.6)]       # white edges: how far across, how high
    for i, (t, y) in enumerate(ST):
        K.box(X(0, t + .5, y - .12), X(L, t + .5, y - .12), 2.2 if i else 1., .26, WHITE, 'roof'); yb = ST[i + 1][1] if i + 1 < len(ST) else g - 2; tb = t + 1.7; K.quad(X(0, tb, yb - .1), X(L, tb, yb - .1), X(L, tb, y - .2), X(0, tb, y - .2), (52, 72, 104))
        for s_ in np.arange(1.5, L, 6.4): K.box(X(s_, tb - .12, yb), X(s_, tb - .12, y - .2), .5, .3, (206, 208, 206))
        for s_ in np.arange(4., L - 6, 25.6): K.quad(X(s_ + 6.4 * (i % 3), tb - .08, yb), X(s_ + 6.4 * (i % 3) + 5.9, tb - .08, yb), X(s_ + 6.4 * (i % 3) + 5.9, tb - .08, y - .3), X(s_ + 6.4 * (i % 3), tb - .08, y - .3), (186, 186, 184))
    end = [(1.9, g - 3), (1.9, 17.4), (4.6, 20.5), (7.6, 23.1), (10.6, 25.3), (12.0, 27.4)] + [(t, y + .5) for t, y in R] + [(45., g - 3)]
    for s_ in (0., L):
        P = np.array(end); K.add([[X(s_, *P[i]) for i in t] for t in earclip(P)], BRICK)
        for (t0, y0), (t1, y1) in zip(end[5:-2], end[6:-1]): K.box(X(s_, t0, y0), X(s_, t1, y1), .9, .3, WHITE, 'roof')
    K.quad(X(0, 45., g - 3), X(L, 45., g - 3), X(L, 45., 26.4), X(0, 45., 26.4), BRICK)
    c = W + a * 52. + p * 1.6; ang = np.linspace(0, math.pi, 13); rim = [X(52. - 9.5 * math.cos(t), 1.6 - 4.6 * math.sin(t), 12.2) for t in ang]; K.add([[(c[0], 12.4, c[1]), rim[i], rim[i + 1]] for i in range(12)], WHITE, 'roof'); K.add(np.concatenate([quads(*[np.array([v]) for v in (rim[i], rim[i + 1], np.array(rim[i + 1]) - UP * .5, np.array(rim[i]) - UP * .5)]) for i in range(12)]), WHITE, 'roof')


def studio(K):
    """The curved studio building east of the Trumper Stand: five floors of deep cream window frames, a blue-grey roof falling both ways, the clock tower on its front, a lower wing at its west end and one on the oval's side."""
    F = np.array([(131.2, 84.2), (139.6, 77.8), (147.8, 74.2), (155.2, 71.7), (162.8, 69.3), (172.8, 66.0), (182.8, 63.3), (192.8, 61.9), (202.8, 61.8), (212.6, 65.8), (221.0, 71.6)]); B = np.array([(145.2, 98.6), (154.6, 93.3), (171., 88.), (188.6, 81.6), (200.5, 80.8), (213., 88.)]); K.c = np.array([172., 12., 84.]); base = 2.; e, r = 26.4, 28.9; WALLC, FRAME, ROOF = (214, 178, 146), (232, 206, 170), (168, 184, 194)
    for p, q in zip(F[:-1], F[1:]): K.wall(p, q, base, e - .5, 5, 3.3, WALLC, out=.4, pier=.62, beam_=FRAME, inset=.5)
    for p, q in zip(B[:-1], B[1:]): K.wall(p, q, base, e - 1.6, 5, 4.4, WALLC, out=.3)
    K.wall(F[-1], B[-1], base, e - .5, 5, 3.6, WALLC, out=.3); K.wall(F[0], B[0], base, e - .3, 5, 3.4, (96, 104, 112), glass=(48, 58, 70), out=.2, pier=.2, sill=.08)
    n = np.gradient(F, axis=0); n = np.c_[n[:, 1], -n[:, 0]] / np.hypot(*n.T)[:, None]; n *= np.sign((n * (F - [172, 100])).sum(1))[:, None]; O_ = F + n * .9; I = F - n * 4.2; I[0] = (137.4, 85.); I[-1] = (215.6, 74.4); v = lambda P, y: np.c_[P[:, 0], np.full(len(P), y), P[:, 1]]
    K.add(quads(v(O_[:-1], e), v(O_[1:], e), v(I[1:], r), v(I[:-1], r)), (190, 202, 208), 'roof'); K.add(quads(v(O_[:-1], e), v(O_[1:], e), v(O_[1:], e - .5), v(O_[:-1], e - .5)), WHITE, 'roof')
    b = np.stack([np.interp(np.linspace(0, 1, len(I)), np.linspace(0, 1, len(B)), B[:, k]) for k in (0, 1)], 1); K.add(quads(v(I[:-1], r), v(I[1:], r), v(b[1:], e - 1.6), v(b[:-1], e - 1.6)), ROOF, 'roof'); K.add([[(*O_[0][:1], e, O_[0][1]), (I[0][0], r, I[0][1]), (b[0][0], e - 1.6, b[0][1])], [(O_[-1][0], e, O_[-1][1]), (I[-1][0], r, I[-1][1]), (b[-1][0], e - 1.6, b[-1][1])]], ROOF, 'roof')
    # the flat-roofed west wing, the low wing on the oval's side
    P = np.array([(132.2, 86.), (123.3, 105.9), (140.8, 113.4), (149.6, 93.8)]); K.c = np.array([135., 10., 103.]); [K.wall(p, q, base, 18.4, 4, 3.3, WALLC, out=.3, beam_=FRAME) for p, q in zip(P, np.roll(P, -1, 0))]; K.add([[(P[i][0], 18.5, P[i][1]) for i in t] for t in ((0, 1, 2), (0, 2, 3))], (206, 212, 214), 'roof'); [K.box((p[0], 18.6, p[1]), (q[0], 18.6, q[1]), .5, .7, WHITE, 'roof') for p, q in zip(P, np.roll(P, -1, 0))]
    P = np.array([(155.6, 97.9), (161.6, 114.6), (193.4, 105.2), (188.6, 86.)]); K.c = np.array([175., 8., 101.]); [K.wall(p, q, base, 15.8, 3, 5., (188, 186, 182), out=.25) for p, q in zip(P, np.roll(P, -1, 0))]; K.quad(*[(x, y, z) for (x, z), y in zip(P, (17.8, 16., 16., 17.8))], ROOF, 'roof'); [K.box((p[0], y0 - .1, p[1]), (q[0], y1 - .1, q[1]), .5, .5, WHITE, 'roof') for (p, y0), (q, y1) in zip(zip(P, (17.8, 16., 16., 17.8)), zip(np.roll(P, -1, 0), (16., 16., 17.8, 17.8)))]
    # the clock tower
    t = np.array([.954, -.3]); n = np.array([-.3, -.954]); o = np.array([167.0, 71.3]); K.c = np.array([o[0], 40., o[1]]); C = (236, 206, 158)
    def ring_(h0, h1, y0, y1, col, kind=None): A, B_ = [[(o + t * a * h + n * b * h) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for h in (h0, h1)]; [K.quad((A[i][0], y0, A[i][1]), (A[(i + 1) % 4][0], y0, A[(i + 1) % 4][1]), (B_[(i + 1) % 4][0], y1, B_[(i + 1) % 4][1]), (B_[i][0], y1, B_[i][1]), col, kind) for i in range(4)]
    for h0, h1, y0, y1 in ((2.9, 2.9, 25., 36.6), (3.0, 3.6, 36.6, 37.4), (3.6, 3.6, 37.4, 37.9), (3.6, 2.5, 37.9, 38.2), (2.4, 2.4, 38.2, 46.6), (2.5, 3.0, 46.6, 47.5), (3.0, 3.0, 47.5, 47.9), (3.0, 1.9, 47.9, 48.5), (1.9, 1.9, 48.5, 53.6), (2.1, 2.3, 53.6, 54.1), (2.3, 1.6, 54.1, 54.6), (1.5, 1.35, 54.6, 55.5), (1.2, .7, 55.5, 56.3), (.6, .5, 56.3, 57.2), (.75, .75, 57.2, 57.5), (.6, .6, 57.5, 59.3), (.8, .8, 59.3, 59.6), (.7, .05, 59.6, 61.)): ring_(h0, h1, y0, y1, C if y0 < 56.2 else (120, 150, 140))
    for d_, s_ in ((n, t), (-n, t), (t, n), (-t, n)):
        P = lambda u, d, y: (*(o + s_ * u + d_ * d)[:1], y, (o + s_ * u + d_ * d)[1]); an = np.linspace(0, 2 * math.pi, 21); K.add([[P(0, 2.46, 44.6), P(1.45 * math.cos(a0), 2.46, 44.6 + 1.45 * math.sin(a0)), P(1.45 * math.cos(a1), 2.46, 44.6 + 1.45 * math.sin(a1))] for a0, a1 in zip(an[:-1], an[1:])], (242, 240, 228)); K.box(P(0, 2.5, 44.6), P(0, 2.5, 45.8), .14, .06, (40, 40, 44)); K.box(P(0, 2.5, 44.6), P(.8, 2.5, 44.9), .14, .06, (40, 40, 44)); K.quad(P(-.5, 1.93, 49.2), P(.5, 1.93, 49.2), P(.5, 1.93, 52.6), P(-.5, 1.93, 52.6), (60, 52, 46)); K.quad(P(-2.4, 2.95, 30.2), P(2.4, 2.95, 30.2), P(2.4, 2.95, 35.6), P(-2.4, 2.95, 35.6), (70, 92, 140))


def saw(K):
    """The long grey shed over the road from the Trumper Stand: eight strips of roof, each with a low lip on its west edge, pale panels between dark slits on the stand's side, two lower rooms at the west end (aerial of about 2012, overhead)."""
    L = np.array([.7, 1.95]); X = [11.5, 17.3, 23., 28.6, 34.5, 39.8, 45.2, 50.8, 56.2]; A = np.array([(x, z) for x, z in zip(X, (151.9, 151.4, 151., 150.7, 150.6, 150.4, 150.1, 149.4, 150.6))]) - L; B = np.array([(x + 1., z) for x, z in zip(X, (167.4, 168.4, 168.9, 168.4, 167., 165.3, 163.4, 161.2, 158.4))]) - L
    K.c = np.array([33., 4., 157.]); V = lambda p, y: (p[0], y, p[1]); t, W_, D_ = 8.7, (214, 218, 216), (74, 82, 84)
    for i in range(8):
        K.quad(V(A[i], t + .55), V(A[i + 1], t), V(B[i + 1], t), V(B[i], t + .55), GREYROOF, 'roof'); K.quad(V(A[i], t - .1), V(B[i], t - .1), V(B[i], t + .45), V(A[i], t + .45), D_); K.box(V(A[i], t + .55), V(B[i], t + .55), .3, .16, WHITE, 'roof')
        for p, q in ((A[i], A[i + 1]), (B[i], B[i + 1])):
            u = (q - p) / np.hypot(*(q - p)); K.quad(V(p, 0.), V(q, 0.), V(q, t), V(p, t), W_); K.add([[V(p, t), V(q, t), V(p, t + .55)]], W_); K.box(V(p + u * .35, 0.), V(p + u * .35, t), .5, .3, D_)
    for a, b in ((A[0], B[0]), (A[8], B[8])): K.quad(V(a, 0.), V(b, 0.), V(b, t), V(a, t), W_)
    for x0, x1, z0, z1, y in ((3.2, 10.9, 152.6, 164.6, 7.6), (.9, 6.4, 156.4, 162.6, 5.9)):
        K.c = np.array([(x0 + x1) / 2, 3., (z0 + z1) / 2]); P = np.array([(x0, z0), (x1, z0), (x1, z1), (x0, z1)]) - L * .7; [K.quad(V(p, 0.), V(q, 0.), V(q, y), V(p, y), (218, 212, 198)) for p, q in zip(P, np.roll(P, -1, 0))]; K.quad(*[V(p, y) for p in P], GREYROOF, 'roof')


def tiled(K):
    """The red-brick house with orange tiles at the oval's corner, its thin clock turret with the pale dome."""
    K.c = np.array([121., 4., 139.]); T_, B_, G_ = (226, 116, 76), (140, 78, 62), (176, 190, 176); y = 2.1
    def block(P, e, col=B_): P = np.array(P, float); [K.wall(p, q, y - 1.5, e, 2 if e > 6 else 1, 3.6, col, out=.05, pier=1.5, sill=.3, head=.25) for p, q in zip(P, np.roll(P, -1, 0))]
    def gable(P, e, r, hip=0.):         # P: the eave's four corners, the ridge from the middle of P0P3 to the middle of P1P2
        P = np.array(P, float); a, b = (P[0] + P[3]) / 2, (P[1] + P[2]) / 2; u = (b - a) / np.hypot(*(b - a)); a_, b_ = a + u * (hip if hip > 0 else 0), b - u * abs(hip); V = lambda q, h: (q[0], h, q[1])
        K.quad(V(P[0], e), V(P[1], e), V(b_, r), V(a_, r), T_, 'roof'); K.quad(V(P[3], e), V(P[2], e), V(b_, r), V(a_, r), T_, 'roof'); K.add([[V(P[0], e), V(P[3], e), V(a_, r)]], T_ if hip > 0 else B_, 'roof' if hip > 0 else None); K.add([[V(P[1], e), V(P[2], e), V(b_, r)]], T_ if hip else B_, 'roof' if hip else None)
    # sat: main ridge (122.5,133.5)-(119.5,147); cross gables at both ends
    block([(114.6, 131.), (126., 131.6), (122.3, 145.6), (111.8, 142.)], 7.4); gable([(116.6, 129.5), (113.6, 142.), (124., 145.8), (127., 131.6)][::1], 7.6, 12.2)
    block([(116.2, 122.), (131., 122.), (128., 130.), (115.6, 127.6)], 7.4); gable([(116.4, 121.2), (133.6, 122.6), (128., 131.), (115.4, 128.2)], 7.6, 12.6, -4.)
    block([(110.4, 141.6), (119.2, 146.4), (116.4, 149.4), (109.2, 146.)], 7.4); gable([(110.6, 141.), (120.2, 145.4), (116.6, 150.), (108.6, 146.6)], 7.6, 11.6)
    block([(109.2, 148.6), (123.4, 152.), (123.4, 156.8), (108.8, 156.6)], 4.8); K.quad((108.6, 5., 148.), (123.8, 5., 151.6), (123., 6.6, 154.), (109.4, 6.6, 152.6), G_, 'roof'); K.quad((108.4, 5., 157.2), (124., 5., 157.4), (123., 6.6, 154.), (109.4, 6.6, 152.6), G_, 'roof'); K.add([[(108.6, 5., 148.), (108.4, 5., 157.2), (109.4, 6.6, 152.6)], [(123.8, 5., 151.6), (124., 5., 157.4), (123., 6.6, 154.)]], G_, 'roof')
    block([(126., 134.), (131., 136.), (126.4, 146.4), (122.6, 145.4)], 5.6); K.quad((126., 7., 133.), (122.8, 7., 145.8), (127., 5.6, 147.), (131.8, 5.6, 134.6), G_, 'roof')
    o = np.array([121.6, 149.]); K.c = np.array([o[0], 12., o[1]])
    for h, y0, y1, c in ((1.35, 0., 15.6, B_), (1.65, 15.6, 16.1, CREAM), (1.35, 16.1, 18.2, B_), (1.6, 18.2, 18.6, CREAM)): K.add(box((o[0], (y0 + y1) / 2, o[1]), (h, 0, 0), (0, (y1 - y0) / 2, 0), (0, 0, h)), c)
    an = np.linspace(0, 2 * math.pi, 13)
    for (r0, h0), (r1, h1) in zip(((1.2, 18.6), (1.25, 19.4), (.9, 20.3), (.3, 21.)), ((1.25, 19.4), (.9, 20.3), (.3, 21.), (.03, 22.2))): K.add(np.concatenate([quads(*[np.array([v]) for v in ((o[0] + r0 * math.cos(a), h0, o[1] + r0 * math.sin(a)), (o[0] + r0 * math.cos(b), h0, o[1] + r0 * math.sin(b)), (o[0] + r1 * math.cos(b), h1, o[1] + r1 * math.sin(b)), (o[0] + r1 * math.cos(a), h1, o[1] + r1 * math.sin(a)))]) for a, b in zip(an[:-1], an[1:])]), (222, 228, 226), 'roof')
    for dx, dz in ((-1, 0), (1, 0), (0, -1), (0, 1)): K.add([[(o[0] + dx * 1.38, 17.1, o[1] + dz * 1.38)] + [(o[0] + dx * 1.38 + (.85 * math.cos(a) if dz else 0), 17.1 + .85 * math.sin(a), o[1] + dz * 1.38 + (.85 * math.cos(a) if dx else 0)) for a in pr_] for pr_ in zip(an[:-1], an[1:])], (240, 238, 226))


if __name__ == '__main__': near(sys.argv[1])
