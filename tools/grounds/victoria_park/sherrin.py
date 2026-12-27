"""The Sherrin Stand: 13 frames 3.97 degrees apart round parts.SC, everything in it an arc (radius r) or a spoke (angle a) of that one point."""
from parts import *
A0, DA, NB = 170.98, 3.97, 12; A1 = A0 + DA * NB; FR = [A0 + DA * i for i in range(NB + 1)]
AISLE = [173.7, 179.7, 185.7, 191.7, 197.8, 203.7, 209.8, 215.7]; LV = [177.3, 189.3, 201.0, 212.8]; UV = [177.0, 189.0, 201.0, 212.9]
R0, PIT, Y0, RIS = 80.6, .8, 1.45, .2193      # lower tier: 15 treads up to the walkway at 4.74
RW, RU, YU = 92.6, 95.7, 5.69                   # walkway, the wall before the upper tier and its floor
RJ = lambda j: 96.65 + .68 * j                  # upper tier: riser j (0-8)
YJ = lambda j: YU + .26 * j                     # the floor before riser j; behind the last one 8.03
def roof(r): return 11.79 + (r - 80.9) * (11.18 - 11.79) / 23.0      # its top
def w2a(w, r): return np.degrees(w / r)
def P(a, r, y): p = S(a, r); return np.array([p[0], y, p[1]])
def spans(a0, a1, holes):
    """[a0, a1] less the holes (middle, half width)."""
    out, a = [], a0
    for c, h in sorted(holes):
        if c - h > a: out.append((a, c - h))
        a = max(a, c + h)
    if a < a1: out.append((a, a1))
    return out
def ang(a, b, step=2.0): return np.linspace(a, b, max(2, int(np.ceil((b - a) / step - 1e-6)) + 1))


def build(k, Z):
    k.P("vp_fcab", (176, 26, 30), .6); at = S; back = lambda q: (q - SC) / np.hypot(*(q - SC))
    lv = [(c, w2a(1.15, 82)) for c in LV]; uv = [(c, w2a(.95, 97)) for c in UV]; seatA = (A0 + 1.15, A1 - 1.05)
    # ------------------------------------------------ the lower tier
    JV = 5      # the first tread carried over an entrance
    for a, b in spans(A0, A1, lv):
        s = ang(a, b); k.sweep("vp_plinth", at, s, [(80.3, .85), (80.3, 1.45)], "tiers"); k.sweep("vp_tier", at, s, [(80.3, 1.45), (R0, 1.45)], "tiers")
        for j in range(JV): k.sweep("vp_tier", at, s, [(R0 + PIT * j, Y0 + RIS * j), (R0 + PIT * (j + 1), Y0 + RIS * j), (R0 + PIT * (j + 1), Y0 + RIS * (j + 1))], "tiers")
        k.rail([P(x, 80.42, 1.45) for x in s], .98, gap=1.75, foot=.12)
    s = ang(A0, A1)
    for j in range(JV, 15): k.sweep("vp_tier", at, s, [(R0 + PIT * j, Y0 + RIS * j), (R0 + PIT * (j + 1), Y0 + RIS * j), (R0 + PIT * (j + 1), Y0 + RIS * (j + 1))], "tiers")
    rows = []
    for j in range(15):
        r = R0 + PIT * (j + 1) - .19; y = Y0 + RIS * j; holes = [(c, w2a(.72, r)) for c in AISLE] + ([(c, w2a(1.42, r)) for c in LV] if r < 84.9 else []); boxes = 11 <= j <= 13
        for a, b in spans(*seatA, holes):
            if (b - a) * r * np.pi / 180 < .9: continue
            if boxes:      # the ply-fronted media boxes stand in the top rows
                if a > 187.5 and b < 204.2: continue
            old = j > 7 or (j > 4 and a > 195); col = "seat_vp_old" if old else "seat_vp_timber"; pts = np.array([S(x, r) for x in ang(a, b)]); Z.row(col, pts, y, back)
            q = np.array([S(x, r + .235) for x in ang(a, b)]); board(k, q, y + .70, y + .885, back, "vp_num_old" if old else "vp_num", "vp_backboard_old" if old else "vp_backboard", start=.5 * ((j * 3 + int(a)) % 8))
    # steps in the aisles: one between each pair of treads, the walkway's own feet
    for c in AISLE:
        for j in range(-1, 15):
            r = R0 + PIT * (j + 1); y = Y0 + RIS * j if j >= 0 else .9; h = RIS / 2 if j >= 0 else .275; w = .6; d = w2a(w, r); n = 1
            k.put("vp_step", block(c, d, r - .3, r, y, y + h), node="aisles")
        for sgn in (-1, 1): a = c + sgn * w2a(.68, 80.4); hoop(k, a, 79.75, 80.55, .9, 1.45)
    # the end stairs
    for c in (A0 + .55, A1 - .5):
        for j in range(15): r = R0 + PIT * (j + 1); k.put("vp_step", block(c, w2a(.55, r), r - .3, r, Y0 + RIS * j, Y0 + RIS * (j + 1) - RIS / 2), node="aisles")
    # the entrances under it
    for c, h in lv:
        e = [c - h, c + h]; k.sweep("vp_walk", at, ang(*e), [(80.0, .9), (92, .9)], "walkway")
        for a, sg in zip(e, (-1, 1)):
            t = w2a(.18, 82) * sg; prof = [(80.3, .9), (80.3, 1.62), (84.2, 3.28), (84.2, .9)]; side(k, "vp_blue", a, prof); side(k, "vp_plinth", a + t, prof); q = [P(a, r, y) for r, y in prof]; q2 = [P(a + t, r, y) for r, y in prof]
            for i in (0, 1): k.put("vp_white", quad(q[i], q2[i], q2[i + 1], q[i + 1]), node="vomitories")
            side(k, "vp_brick", a, [(84.2, .9), (84.2, 2.1), (92, 2.1), (92, .9)]); m = [P(a + t / 2, 80.5, 1.70), P(a + t / 2, 84.1, 3.24)]; k.rail([m[0], m[1]], .85, gap=1.9, mids=()); k.mesh(m, .02, .84)
        k.sweep("vp_white", at, ang(*e), [(84.0, 2.04), (84.0, 3.28), (84.2, 3.28)], "vomitories"); k.sweep("vp_dark", at, ang(*e), [(84.0, 2.04), (92, 2.1), (92, .9)], "vomitories")
    # ------------------------------------------------ the walkway between the tiers, and the wall and steps up to the upper one
    k.sweep("vp_tier", at, s, [(RW, 4.74), (RU, 4.74)], "tiers")
    for a, b in spans(A0, A1, uv): k.sweep("vp_blue", at, ang(a, b), [(RU, 4.74), (RU, YU)], "tiers"); k.sweep("vp_tier", at, ang(a, b), [(RU, YU), (RJ(0), YU)], "tiers")
    ua = [(c, w2a(.65, 96)) for c in AISLE]
    for a, b in spans(A0 + .3, A1 - .3, ua + [(c, h + .25) for c, h in uv]): k.rail([P(x, RU + .06, YU) for x in ang(a, b)], 1.0, gap=1.7)
    for c in AISLE:
        d = w2a(.62, 95.3)
        for i in range(4): k.put("vp_step", block(c, d, RU - 1.0 + .27 * i, RU + .02, 4.74, 4.74 + .19 * (i + 1)), node="aisles"); k.put("vp_yellow", block(c, d, RU - 1.0 + .27 * i - .004, RU - 1.0 + .27 * i + .05, 4.74 + .19 * (i + 1) - .05, 4.74 + .19 * (i + 1) + .004), node="lines")
        for sg in (-1, 1): a = c + sg * d; k.rail([P(a, RU - 1.0, 4.80), P(a, RU + .05, YU)], .95, gap=1.5)
        for j in range(9): r = RJ(j); k.put("vp_step", block(c, d, r - .27, r, YJ(j), YJ(j) + .13), node="aisles"); k.put("vp_yellow", block(c, d, r - .274, r - .20, YJ(j) + .09, YJ(j) + .134), node="lines"); k.put("vp_yellow", block(c, d, r - .004, r + .07, YJ(j) + .22, YJ(j) + .264), node="lines")
    # ------------------------------------------------ the upper tier
    JU = 3
    for j in range(9):
        for a, b in (spans(A0, A1, uv) if j < JU else [(A0, A1)]): k.sweep("vp_tier", at, ang(a, b), [(RJ(j - 1) if j else RU, YJ(j)), (RJ(j), YJ(j)), (RJ(j), YJ(j + 1))], "tiers")
    k.sweep("vp_tier", at, s, [(RJ(8), YJ(9)), (103.4, YJ(9))], "tiers"); posts = [(S(a, 96.5), .42) for a in FR]
    for j in range(9):
        r = RJ(j) - .19; y = YJ(j)
        for a, b in spans(A0 + 1.0, A1 - .9, [(c, w2a(.72, r)) for c in AISLE] + ([(c, w2a(1.2, r)) for c in UV] if j < JU + 1 else [])):
            if (b - a) * r * np.pi / 180 < .9: continue
            Z.row("seat_vp_old", np.array([S(x, r) for x in ang(a, b)]), y, back, gap=posts if j == 0 else ()); q = np.array([S(x, r + .235) for x in ang(a, b)]); board(k, q, y + .70, y + .885, back, "vp_num_old", "vp_backboard_old", start=.5 * ((j * 5 + int(a)) % 8))
    for c, h in uv:      # its entrances: stairs down to the street side, the hood over them, daylight behind
        for a, sg in ((c - h, -1), (c + h, 1)):
            t = w2a(.18, 97) * sg; prof = [(RU, 3.3), (RU, 5.95), (98.75, 7.2), (98.75, 3.3)]; side(k, "vp_blue", a, prof); side(k, "vp_blue", a + t, prof); q = [P(a, r, y) for r, y in prof]; q2 = [P(a + t, r, y) for r, y in prof]
            for i in (0, 1): k.put("vp_blue", quad(q[i], q2[i], q2[i + 1], q[i + 1]), node="vomitories")
            m = [P(a + t / 2, RU + .1, 6.0), P(a + t / 2, 98.7, 7.2)]; k.rail(m, .8, gap=1.6, mids=()); k.mesh(m, .02, .79); k.rail([P(a - t * .4, RU, 4.8), P(a - t * .4, 98.7, 3.2)], .9, gap=1.5, mids=())
        k.sweep("vp_blue", at, ang(c - h, c + h), [(98.55, 6.2), (98.55, 7.2), (98.75, 7.2), (98.75, 6.2), (98.55, 6.2)], "vomitories")
        for i in range(9): k.put("vp_step", block(c, h, RU + .30 * i, RU + .30 * (i + 1), 4.74 - .17 * (i + 1) - .25, 4.74 - .17 * (i + 1)), node="vomitories")
        k.sweep("vp_step", at, ang(c - h, c + h), [(98.4, 3.21), (100.5, 3.21)], "vomitories"); p, o = P(c + h + .9, 96.05, 6.0), P(c, 1, 0) - P(c, 0, 0); k.add("vp_fcab", box(p + UP * .35, np.cross(o, UP) * .34, UP * .62, o * .16), node="cabinets")
    # ------------------------------------------------ the media boxes: ply fronts and sides, a rail on top
    for j, (a, b) in enumerate(((188.3, 191.1), (192.3, 197.2), (198.4, 203.2))):
        for i in range(3):
            r = R0 + PIT * (11 + i) + .05; y = Y0 + RIS * (11 + i)
            for u, v in zip(ang(a, b, .85)[:-1], ang(a, b, .85)[1:]):
                f = lambda x, rr, yy: P(x, rr, yy); k.put("vp_ply", np.concatenate([quad(f(u, r, y), f(v, r, y), f(v, r, y + .92), f(u, r, y + .92)), quad(f(u, r + .05, y), f(v, r + .05, y), f(v, r + .05, y + .92), f(u, r + .05, y + .92)), quad(f(u, r, y + .92), f(v, r, y + .92), f(v, r + .34, y + .92), f(u, r + .34, y + .92))]), node="media_boxes"); side(k, "vp_ply", u, [(r, y), (r, y + .92), (r + .72, y + .92), (r + .72, y)], "media_boxes")
            side(k, "vp_ply", b, [(r, y), (r, y + .92), (r + .72, y + .92), (r + .72, y)], "media_boxes")
        k.rail([P(x, R0 + PIT * 14 + .1, Y0 + RIS * 14) for x in ang(a, b)], 1.0, gap=1.5)
    # ------------------------------------------------ the roof
    sr = ang(A0, A1, DA / 2); k.sweep("vp_roof", at, sr, [(80.9, roof(80.9)), (92, roof(92)), (103.9, roof(103.9))], "roof"); k.sweep("vp_lining", at, sr, [(81.0, roof(81) - .14), (92, roof(92) - .14), (103.4, roof(103.4) - .14)], "roof_under")
    k.sweep("vp_fascia", at, sr, [(80.98, roof(81) - .16), (80.85, roof(80.9) - .55), (80.78, roof(80.9) - .55), (80.78, roof(80.9) + .05), (80.98, roof(80.9) + .05)], "roof")
    under = lambda r: roof(r) - .30 - np.interp(r, [81, 96.5, 103.4], [.10, .75, .25])
    for a in FR:      # a tapered steel beam a frame, the column under it
        for r0, r1 in ((81.0, 96.5), (96.5, 103.4)):
            p, q, u, v = P(a, r0, roof(r0) - .15), P(a, r1, roof(r1) - .15), P(a, r0, under(r0)), P(a, r1, under(r1)); k.put("vp_rib", quad(u, v, q, p), node="roof_under"); k.add("vp_rib", np.concatenate([beam(u, v, .22, .03), beam(p, q, .22, .03)]), node="roof_under")
        b, t = P(a, 96.5, YU), P(a, 96.5, under(96.5)); o = P(a, 1, 0) - P(a, 0, 0); k.add("vp_steel", box((b + t) / 2, np.cross(o, UP) * .13, UP * (t[1] - b[1]) / 2, o * .17), node="columns"); k.add("vp_steel", beam(t - UP * .9 + o * .1, t + o * .9, .1, .12), node="columns")
    for a, b in zip(FR[:-1], FR[1:]):
        for r in np.arange(82.4, 103, 1.72): k.add("vp_rib", beam(P(a, r, roof(r) - .25), P(b, r, roof(r) - .25), .07, .2), node="roof_under")
        for r, dep in ((96.5, .92), (88.6, .55)):      # lattice between the frames
            y1 = roof(r) - .34; y0 = y1 - dep; p, q = P(a, r, y0), P(b, r, y0); up_ = UP * dep; k.add("vp_rib", np.concatenate([beam(p, q, .1, .09), beam(p + up_, q + up_, .1, .09)]), node="roof_under"); n = 8 if dep > .8 else 6
            for i in range(n): u, v = p + (q - p) * i / n, p + (q - p) * (i + 1) / n; k.add("vp_rib", beam(u if i % 2 else u + up_, v + up_ if i % 2 else v, .05, .05), node="roof_under")
    for i in range(0, NB, 2): k.add("vp_rib", np.concatenate([beam(P(FR[i], 88.6, roof(88.6) - .5), P(FR[i + 1], 96.4, roof(96.4) - .5), .07, .07), beam(P(FR[i + 1], 88.6, roof(88.6) - .5), P(FR[i], 96.4, roof(96.4) - .5), .07, .07)]), node="roof_under")
    # ------------------------------------------------ the back: ribbed sheet inside, black and white stripes to the street, the raking floor under it
    k.sweep("vp_backsheet", at, ang(A0, A1), [(103.38, YJ(9)), (103.38, roof(103.4) - .1)], "back")
    for a in ang(A0, A1, DA / 3): k.add("vp_rib", beam(P(a, 103.3, YJ(9)), P(a, 103.3, roof(103.3) - .15), .07, .09), node="back")
    for y in (9.0, 10.0): k.add("vp_rib", pipe([P(a, 103.3, y) for a in ang(A0, A1)], .035, n=4), node="back")
    n = 84; e = np.linspace(A0, A1, n + 1)
    for i in range(n): k.sweep("vp_stripe_b" if i % 2 else "vp_stripe_w", at, e[i:i + 2], [(103.62, 7.75), (103.62, roof(103.6) + .02)], "back")
    k.sweep("vp_steeldark", at, ang(A0, A1), [(103.4, roof(103.4) + .05), (103.95, roof(103.9) + .05), (103.95, roof(103.9) - .16), (103.62, roof(103.9) - .16)], "roof")
    rake = [(103.62, 7.75), (103.3, 7.4), (99.2, 5.55), (96.9, 4.75)]
    for a, b in spans(A0, A1, [(c, h) for c, h in uv]): k.sweep("vp_under", at, ang(a, b), rake, "back")
    for c, h in uv: k.sweep("vp_under", at, ang(c - h, c + h), rake[:2] + [(99.9, 5.95)], "back")
    for a in FR:
        for (r0, y0), (r1, y1) in zip(rake[:-1], rake[1:]): k.add("vp_steel", beam(P(a, r0, y0 - .16), P(a, r1, y1 - .22), .14, .34), node="back")
        k.add("vp_steel", beam(P(a, 96.9, -1.2), P(a, 96.9, 4.75), .3, .3), node="back")
    k.sweep("vp_brick", at, ang(A0, A1), [(101.5, -1.6), (101.5, 3.05)], "street_wall"); k.sweep("vp_brick", at, ang(A0, A1), [(101.2, -1.6), (101.2, 3.05)], "street_wall"); k.sweep("vp_oldwall", at, ang(A0, A1), [(101.14, 3.05), (101.14, 3.2), (101.56, 3.2), (101.56, 3.05)], "street_wall")
    for a in (A0, A1): k.put("vp_brick", quad(P(a, 101.2, -1.6), P(a, 101.5, -1.6), P(a, 101.5, 3.05), P(a, 101.2, 3.05)), node="street_wall"); k.put("vp_oldwall", quad(P(a, 101.14, 3.05), P(a, 101.56, 3.05), P(a, 101.56, 3.2), P(a, 101.14, 3.2)), node="street_wall")
    k.rail([P(A0 + .1, r, -.95) for r in (92.2, 96.8, 101.1)], 2.5, gap=2.3, mids=(.5,), m="vp_black", bars=.13)      # the black gate between the street wall and the brick (photos 5 and 99)
    # ------------------------------------------------ the ends
    ends(k)
    # ------------------------------------------------ panels on the roof, the name, floodlights and horns on the front edge
    for i in range(22):
        a = A0 + 1.25 + (DA * NB - 2.4) * i / 21; o = P(a, 1, 0) - P(a, 0, 0); t = np.cross(o, UP); t = t * np.sign(-t[2]) if abs(t[2]) > 1e-6 else t      # t points north
        for r0, r1 in ((82.6, 92.0), (93.4, 102.6)):      # tents of two sheets leaning on each other, the dark one facing north
            b0, b1 = P(a, r0, roof(r0) + .08), P(a, r1, roof(r1) + .08); n_, s_, pk = t * 1.38, -t * 1.38, UP * .56; k.put("vp_panel", quad(b0 + n_, b1 + n_, b1 + pk, b0 + pk), node="panels"); k.put("vp_roof", quad(b1 + s_, b0 + s_, b0 + pk, b1 + pk), node="panels")
            for q in (b0, b1): k.put("vp_steeldark", np.array([[q + n_, q + s_, q + pk]]), node="panels"); k.add("vp_white", np.concatenate([beam(q + n_, q + pk, .05, .05), beam(q + s_, q + pk, .05, .05)]), node="panels")
            for r in np.arange(r0 + 1.05, r1 - .3, 1.05): k.add("vp_white", beam(P(a, r, roof(r) + .10) + n_, P(a, r, roof(r) + .10) + pk, .035, .02), node="panels")
    a = 195.6; o = P(a, 1, 0) - P(a, 0, 0); k.sign("vp_name_sherrin", words("SHERRIN STAND", (238, 240, 242)), P(a, 80.72, roof(80.9) - .25), np.cross(o, UP), .40)
    for a in (178.5, 189.5, 200.5, 211.5):
        o = P(a, 1, 0) - P(a, 0, 0); r = np.cross(o, UP); p = P(a, 81.4, roof(81) - .62); k.add("vp_galv", beam(p, p + UP * .4, .05, .05), node="cabinets")
        for s_ in (-.28, .28): k.add("vp_steeldark", tube(p + r * s_ - o * .22 - UP * .05, p + r * s_ + o * .1 + UP * .02, .17, .06, n=8), node="cabinets")
    for a in (173.2, 180.9, 187.3, 193.2, 199.2, 205.0, 211.0, 216.6):      # blue tip-up pairs on the front walkway
        o = P(a, 1, 0) - P(a, 0, 0); r = np.cross(o, UP); p = P(a, 79.75, .9); k.add("vp_galv", np.concatenate([beam(p, p + UP * .38, .06, .06), beam(p - r * .3 + UP * .38, p + r * .3 + UP * .38, .05, .05)]), node="cabinets")
        for s_ in (-.25, .25): k.add("vp_blueseat", np.concatenate([box(p + r * s_ + UP * .62 + o * .13, r * .21, UP * .24 + o * .05, o * .03), box(p + r * s_ + UP * .55 - o * .02, r * .21, UP * .2 - o * .03, o * .03)]), node="cabinets")


def block(c, h, r0, r1, y0, y1):
    """A solid between two radii, h degrees either side of c."""
    f = lambda a, r, y: P(a, r, y); a, b = c - h, c + h
    return np.concatenate([quad(f(a, r0, y0), f(b, r0, y0), f(b, r0, y1), f(a, r0, y1)), quad(f(a, r0, y1), f(b, r0, y1), f(b, r1, y1), f(a, r1, y1)), quad(f(a, r1, y0), f(a, r0, y0), f(a, r0, y1), f(a, r1, y1)), quad(f(b, r0, y0), f(b, r1, y0), f(b, r1, y1), f(b, r0, y1))])
def side(k, m, a, prof, node="vomitories"):
    """An upright sheet along the spoke a, its outline (r, y)."""
    for t in polys(shapely.constrained_delaunay_triangles(Polygon(prof))): k.put(m, np.array([P(a, r, y) for r, y in list(t.exterior.coords)[:3]])[None], node=node)
def hoop(k, a, r0, r1, y0, y1): k.add("vp_galv", pipe([P(a, r0, y0), P(a, r0, y0 + .95), P(a, r1, y1 + .98), P(a, r1, y1)], .024, n=6), node="rails")


def ends(k):
    for a, sg in ((A0, -1), (A1, 1)):
        th = w2a(.28, 92) * sg
        # the raking concrete side wall of the lower tier, brick stepping up under it
        top = [(80.6, 2.3), (91.5, 5.6), (95.9, 5.75)] if sg < 0 else [(80.2, 1.9), (93.0, 5.65), (95.9, 5.65)]; low = [(95.9, 4.4), (92.0, 4.3), (80.6, .95)]
        for t in (0, th): side(k, "vp_oldwall", a + t, top + low, "ends")
        q, q2 = [P(a, r, y) for r, y in top], [P(a + th, r, y) for r, y in top]
        for i in range(2): k.put("vp_oldwall", quad(q[i], q2[i], q2[i + 1], q[i + 1]), node="ends")
        k.put("vp_oldwall", quad(P(a, top[0][0], -.3), P(a + th, top[0][0], -.3), P(a + th, *top[0]), P(a, *top[0])), node="ends"); side(k, "vp_oldwall", a + th, [(80.6, 1.0), (82.4, 1.5), (82.4, -.4), (80.6, -.4)], "ends")
        st = [(82.4, -1.3)]; r = 82.4; rb = 91.35 if sg < 0 else 92.0
        while r < rb - .1: y = 1.66 + (r - 82.4) * .272; st += [(r, y), (min(r + .78, rb), y)]; r += .78
        side(k, "vp_brick", a + th * 1.08, st + [(rb, -1.3)], "ends"); k.put("vp_brick", quad(P(a, rb, -1.3), P(a + th, rb, -1.3), P(a + th, rb, 4.3), P(a, rb, 4.3)), node="ends"); k.rail([P(a + th / 2, *p) for p in top], .55, gap=2.2, mids=())
        # the upper tier's end: raking concrete with stepped upright panels over it, and the glass
        a2 = a + th * 1.05
        if sg < 0:
            # every height here is measured in photo 5 on the plane of the end: slabs a little under a metre wide with dark joints, the deep steel girder under them
            sill = lambda r: np.interp(r, [91.4, 94.4, 103.6], [5.52, 6.02, 9.92]); foot = lambda r: np.interp(r, [91.4, 96.0, 103.6], [4.42, 4.93, 8.36])
            for t in (0, th): side(k, "vp_dark", a + t, [(91.4, foot(91.4)), (91.4, sill(91.4) - .06), (94.4, sill(94.4) - .06), (103.6, sill(103.6) - .06), (103.6, foot(103.6)), (96.0, foot(96.0))], "ends")
            e = np.linspace(91.42, 103.6, 15)
            for u, v in zip(e[:-1], e[1:]):
                w = a + th + np.degrees(-.15 / 96); u, v = u + .075, v - .075; q = [(u, foot(u) - .05), (u, sill(u)), (v, sill(v)), (v, foot(v) - .05)]; side(k, "vp_slab", w, q, "ends")
                for i, ((r0, y0), (r1, y1)) in enumerate(zip(q, q[1:] + q[:1])): k.put("vp_slab" if i % 2 else "vp_dark", quad(P(w, r0, y0), P(w, r1, y1), P(a + th, r1, y1), P(a + th, r0, y0)), node="ends")
            g0, g1 = a + th * 1.15, a - th * .15; G = [(103.5, foot(103.5)), (103.5, 7.53), (98.88, 5.57), (96.62, 3.74), (95.68, 3.74), (93.5, 4.14), (91.4, 3.44), (91.4, foot(91.4)), (96.0, foot(96.0))]
            for t in (g0, g1): side(k, "vp_steel", t, G, "ends")
            for (r0, y0), (r1, y1) in zip(G[1:7], G[2:8]): k.put("vp_steel", quad(P(g0 - .05, r0, y0), P(g1 + .05, r0, y0), P(g1 + .05, r1, y1), P(g0 - .05, r1, y1)), node="ends")
            for p, q in (((98.88, 5.57), (98.6, foot(98.6))), ((96.62, 3.74), (97.3, foot(97.3))), ((95.68, 3.74), (95.68, foot(95.68))), ((93.5, 4.14), (93.7, foot(93.7))), ((96.62, 3.74), (95.68, 3.74))): k.add("vp_steel", beam(P(g0 - .02, *p), P(g0 - .02, *q), .05, .05), node="ends")
            for r0, r1, y1, m in ((95.7, 96.6, 3.76, "vp_steel"), (91.42, 91.75, 3.62, "vp_steeldark")):
                for t in (g0, g1): side(k, m, t, [(r0, -1.3), (r0, y1), (r1, y1), (r1, -1.3)], "ends")
                for r in (r0, r1): k.put(m, quad(P(g0, r, -1.3), P(g1, r, -1.3), P(g1, r, y1), P(g0, r, y1)), node="ends")
            glass(k, a + th * .5, 91.4, 103.6, sill)
        else:
            for t in (0, th): side(k, "vp_oldwall", a + t, [(95.9, 4.6), (95.9, 6.6), (103.6, 9.2), (103.6, 7.4), (99.2, 5.3)], "ends")
            glass(k, a + th * .5, 99.6, 103.6, lambda r: 6.6 + (r - 95.9) * .34)
        # the roof's end beam, steel blue under a pale edge strip (photo 5)
        for t0 in (-.8, .8): k.put("vp_endbeam", np.concatenate([quad(P(a + th * t0, r0, roof(r0) + .08), P(a + th * t0, r1, roof(r1) + .08), P(a + th * t0, r1, roof(r1) - .1), P(a + th * t0, r0, roof(r0) - .1)) for r0, r1 in ((80.75, 92.0), (92.0, 104.0))]), node="ends")
        for t0 in (-.35, .35):
            q = [P(a + th * t0 * 2, r, y) for r, y in ((80.8, roof(80.8) + .06), (103.95, roof(103.95) + .06), (103.95, roof(103.95) - .34), (96.4, roof(96.4) - .92), (80.8, roof(80.8) - .42))]; k.put("vp_steel", np.array([[q[0], q[1], q[2]], [q[0], q[2], q[3]], [q[0], q[3], q[4]]]), node="ends")


def glass(k, a, r0, r1, sill):
    """The end's glass wall: steel mullions a metre and a bit apart, up to the roof."""
    n = max(2, int(round((r1 - r0) / .62))); e = np.linspace(r0, r1, n + 1); top = lambda r: roof(r) - .45
    for u, v in zip(e[:-1], e[1:]): k.put("vp_glass_end", quad(P(a, u, sill(u)), P(a, v, sill(v)), P(a, v, top(v)), P(a, u, top(u))), node="glass")
    for r in e: k.add("vp_mullion", beam(P(a, r, sill(r)), P(a, r, top(r)), .06, .06), node="ends")
    for y in np.arange(sill(r0) + .1, top(r0), 1.25):
        q = [r for r in np.linspace(r0, r1, 40) if sill(r) <= y]
        if len(q) > 1: k.add("vp_mullion", beam(P(a, q[0], y), P(a, q[-1], y), .05, .05), node="ends")
