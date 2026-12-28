"""The main screen in the north-east, the deck and the Dally Messenger wall under it (photo w_03, 2025; the back of it from the 2015 aerial ar_063)."""
import numpy as np
from rake import *
from common import *
from north import NU, EL, E_, low_line
import plan
N = low_line()
FE = Line(plan.FE); A, B = np.array([81.1, -54.7]), np.array([91.2, -26.9]); L = float(np.hypot(*(B - A))); T = (B - A) / L; OUT = np.array([-T[1], T[0]]); OUT *= np.sign(OUT @ (A - plan.C0))
PIC, Y0, YS, YT = 22.65, 7.72, 9.55, 22.2                    # the picture's length, foot of the strip, foot of the picture, top


def f(u, d, y): return np.array([*(A + T * u + OUT * d), y])[[0, 2, 1]]
def bx(u0, u1, d0, d1, y0, y1): return box(f((u0 + u1) / 2, (d0 + d1) / 2, (y0 + y1) / 2), (f(1, 0, 0) - f(0, 0, 0)) * (u1 - u0) / 2, (f(0, 1, 0) - f(0, 0, 0)) * (d1 - d0) / 2, UP * (y1 - y0) / 2)


def letter_no(text, word, m):
    """Which letter of the word each triangle belongs to, the spaces not counted: the letters stand apart, so the gaps between them part the triangles."""
    a, b = m[..., 0].min(1), m[..., 0].max(1); o = np.argsort(a); K = np.zeros(len(m), int); end = b[o[0]]; k = 0
    for i in o:
        if a[i] > end + 1e-6: k += 1
        K[i] = k; end = max(end, b[i])
    assert k + 1 == len(word.replace(' ', '')), k + 1; return K


def build(O, text):
    q = lambda m, *p: O.add(m, quads(*[np.array([x]) for x in p])); g = lambda s, e, y: at(FE, s, e, y)
    # ---- the faces and what holds them
    q('sbface', f(.15, 0, YS + .1), f(PIC - .1, 0, YS + .1), f(PIC - .1, 0, YT - .15), f(.15, 0, YT - .15)); q('s_led', f(PIC + .05, 0, YS + .1), f(L - .1, 0, YS + .1), f(L - .1, 0, YT - .15), f(PIC + .05, 0, YT - .15)); q('s_led', f(.1, 0, Y0 + .05), f(L - .1, 0, Y0 + .05), f(L - .1, 0, YS - .05), f(.1, 0, YS - .05))
    O.add('s_black', bx(0, L, .03, .3, Y0, YT)); O.add('s_clad', bx(3.6, L, 1.3, 1.5, 0., YT)); O.add('s_clad', bx(L - .02, L + .12, .0, 3.5, 4.2, YT)); O.add('s_clad', bx(L - 1.6, L, 3.3, 3.5, 4.2, YT)); O.add('s_clad', bx(L - 1.6, L - 1.45, 1.5, 3.5, 4.2, YT)); O.add('s_clad', bx(L - 1.6, L, 1.5, 3.5, YT - .12, YT)); O.add('s_clad', bx(3.5, 3.6, .3, 1.5, 0, YT)); O.add('s_clad', bx(0, L, .3, 1.5, YT - .12, YT)); O.add('s_dark', bx(3.6, L, .3, 1.3, Y0 - .1, Y0))
    for u in (.12, 3.4): O.add('s_post', bx(u - .12, u + .12, 1.25, 1.5, 0, YT)); O.add('s_post', bx(u - .1, u + .1, .3, .5, 0, YT))
    for y0, y1 in ((4.4, 8.8), (8.8, 13.2), (13.2, 17.6), (17.6, 22.)): O.add('s_post', beam(f(.12, 1.4, y0), f(3.4, 1.4, y1), .1, .1)); O.add('s_post', beam(f(.12, 1.4, y1), f(3.4, 1.4, y1), .12, .12))
    for u in np.arange(2., L, 5.1): O.add('s_post', bx(u - .15, u + .15, .4, .8, 0, Y0))
    # the name on top, letter by letter red and white and lit, on short legs from one bar (w_03, 2025)
    O.add('s_post', beam(f(3.9, .26, YT + .06), f(28.2, .26, YT + .06), .12, .12))
    m = text('SYDNEY CRICKET GROUND', 'Arial Narrow', 'bold'); u0, u1 = 4.0, 27.8; X = u0 + (u1 - u0) * m[..., 0] / m[..., 0].max(); Y = YT + .3 + 1.62 * m[..., 1]
    F = lambda d: np.stack([A[0] + T[0] * X + OUT[0] * d, Y, A[1] + T[1] * X + OUT[1] * d], -1); K = letter_no(text, 'SYDNEY CRICKET GROUND', m)
    for k, mt in ((0, 's_sgnr'), (1, 's_sgnw')): O.add(mt, F(.1)[K % 2 == k]); O.add(mt, F(.25)[K % 2 == k][:, ::-1])
    for u in np.arange(4.4, 27.8, .68): O.add('s_post', bx(u - .03, u + .03, .2, .3, YT, YT + .5))
    # ---- the wall with the stand's name behind the last rows, the deck behind it with its red parapet (w_03, 2025; the aerials of 2023)
    yd = 4.3; W1 = N.P(np.array([126.3, 128.6, 131., 133.3, 135.9, 138.5, 141., 144.2, 147.4]), np.array([21.7, 19.8, 17.8, 15.9, 15.9, 15.9, 15.9, 15.9, 15.9])); Y1 = .72 + .149 * 15
    O.add('s_wall', walls(W1, 2.4, yd - .02, False)); O.add('s_orange', prism(thick(W1, .12), yd, 5.27))
    letters(O, text, N, 'DALLY MESSENGER STAND', 134.4, 140.2, 15.87, 3.82, .41, font='Arial Narrow')
    back = [A + OUT * 1.35, B + OUT * 1.35]; end = [NU.P(62.5, EL)[0], NU.P(E_ + .2, EL)[0], NU.P(E_ + .2, 6.)[0]]
    deck = np.array(list(N.P(np.array([116.6, 119., 121.3, 123.6]), 21.7)) + list(W1) + [FE.P(2.9, 18.)[0], FE.P(3.7, 24.)[0], back[1], back[0]] + end); O.add('s_deck', flat(deck, yd)); O.add('s_riser', walls(np.array(end[1:] + [deck[0]]), 3.8, yd, False)); O.add('s_riser', walls(deck[:4], 4.1, yd, False))
    O.add('s_dark', walls(np.array([back[1], FE.P(3.7, 25.5)[0]]), 0, 7.7, False)); O.add('s_dark', walls(np.array([W1[-1], FE.P(2.9, 18.)[0], FE.P(3.7, 24.)[0], FE.P(3.7, 25.5)[0]]), yd - .3, 7.3, False)); O.add('s_clad', walls(np.array([back[0], end[0]]), 0, 7.2, False))
    # the way down to the fence between the last rows and the O'Reilly Stand: a slope, a few steps, a slope (its two handrails in w_03)
    S = np.linspace(139.5, 147.3, 4); e_ = lambda s: s; st = [(7.5 + .28 * k, .92 + .206 * j) for k in range(6) for j in (k, k + 1)]; O.add('s_deck', sweep(N, S, [(1.1, .1), (7.5, .92)] + st + [(9.2, 2.156), (14.05, 2.62), (15.9, 2.8)]))
    for r0, r1, y0, y1 in ((2.6, 7.4, .3, .9), (9.3, 15.3, 2.17, 2.74)):
        for h in (1.0, .55): O.add('s_post', pipe([v3(N.P(143., r0), y0 + h)[0], v3(N.P(143., r1), y1 + h)[0]], .03, 4))
        for u in np.linspace(0, 1, 5): O.add('s_post', post4(v3(N.P(143., r0 + (r1 - r0) * u), y0 + (y1 - y0) * u - .05)[0], 1.05, .025))
    # ---- the kiosk under its striped awning, umbrellas
    a, b, e0, e1 = 133.4, 144.4, 17.5, 22.; g = lambda s, e, y: at(N, s, e, y); O.add('s_awning', sweep(N, grid(N, a - .1, b + .1, 2.4), [(e0 - .2, 6.87), (e1, 7.25)])); O.add('s_dark', sweep(N, grid(N, a, b, 2.4), [(e0, 6.81), (e1, 7.18)]))
    for i, s in enumerate(np.arange(a - .1, b, .36)): O.add('s_awning' if i % 2 else 's_white', quads(*[np.array([x]) for x in (g(s, e0 - .2, 6.62), g(s + .36, e0 - .2, 6.62), g(s + .36, e0 - .2, 6.88), g(s, e0 - .2, 6.88))]))
    for s in (135., 138.2, 139.5, 141.4, 142.2, 144.2): O.add('s_white', post4(g(s, e0, yd), 2.55, .07))
    for s0, s1, m in ((133.1, 134.5, 's_kblue'), (134.5, 135.3, 's_white'), (135.3, 136.8, 's_dark'), (136.8, 137.5, 's_white'), (137.5, 141.6, 's_dark'), (141.6, 144.4, 's_awning')):
        O.add(m, band(N, s0, s1, 20. + (.6 if m == 's_dark' else 0), 20.8, yd, 7.05))
        if m == 's_dark': O.add('s_white', band(N, s0, s1, 19.9, 20.5, yd + .95, yd + 1.05)); O.add('s_awning' if s0 > 137 else 's_white', band(N, s0, s1, 20., 20.1, yd, yd + .95))
    for s, e in ((133., 18.9), (131.6, 19.), (129.4, 20.6)):
        c = g(s, e, 0); O.add('s_post', post4(c + UP * yd, 2.5, .03)); k = np.arange(9) * np.pi / 4; R = np.c_[np.cos(k), 0 * k, np.sin(k)] * 1.35 + c + UP * 6.45; O.add('s_awning', np.stack([R[:-1], R[1:], np.repeat((c + UP * 7.)[None], 8, 0)], 1))
    return deck
