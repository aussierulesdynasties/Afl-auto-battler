"""The building behind the Maurice Rioli Stand (September 2025 photos 04 and 14, both cameras solved): terrace and west steps, the long upper floor under its one-way roof,
the blue and orange walkway with its two round ends on orange stair drums, the white columns, the stair up to the concourse, the plant towers beside the stand, the planters."""
from parts import *
from stand import rail, tio, ad, fin, less
ZC = .95; TER = .9; G = -.35; ROOF = lambda x, z=0: 12.55 + (np.asarray(x) + 113.2) * 1.35 / 21.2
Zs = lambda s, d: ZC + s * d
def col(k, m, x, z, r, y0, y1, n=16, node="frames"): k.add(m, tube((x, y0, z), (x, y1, z), r, n=n), node=node)
def ring(c, r, a, b, n): return [(c[0] + r * np.cos(t), c[1] + r * np.sin(t)) for t in np.radians(np.linspace(a, b, n))]
def band(k, m, Q, y0, y1, w=.14, node="stand"):
    """A parapet along the plan points Q: its outer face, top and inner face."""
    Q = np.asarray(Q, float); d = np.gradient(Q, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); n = np.stack([-d[:, 1], d[:, 0]], 1)
    k.sweep(m, lambda s, o: Q[s] + n[s] * o, range(len(Q)), [(0, y0), (0, y1), (w, y1), (w, y0 + .1)], node)
def welcome(px=96):
    im = Image.new("RGB", (px * 9, px), (26, 62, 134)); f = ImageFont.truetype(FONT + "arial.ttf", int(px * .5)); d = ImageDraw.Draw(im); b = tio(int(px * .62), stadium=None).convert("RGBA"); w1, w2 = f.getlength("Welcome to "), f.getlength(" Stadium"); x = (im.width - w1 - w2 - b.width) / 2
    d.text((x, px * .5), "Welcome to ", font=f, fill=(240, 242, 246), anchor="lm"); im.paste(b, (int(x + w1), int(px * .19)), b); d.text((x + w1 + b.width, px * .5), " Stadium", font=f, fill=(240, 242, 246), anchor="lm"); return im
def upper(k):
    x0, x1, z0, z1, u = -110.9, -91.5, -24.45, 26.35, 8.1; L = z1 - z0; h = float(ROOF(x0)) - .05
    openwall(k, "mr_cream", (x0, z0), (x0, z1), [(0, u), (L, u), (L, h), (0, h)], [(.9, L - .9, 9.58, 11.38, "mr_glass", 38, 2)], (-1, 0), .12, "stand", "mr_white", .06); k.wall("mr_deckedge", (x0 - .02, z0 + .3), (x0 - .02, z1 - .3), 11.42, h, "stand")
    for z, s in ((z0, -1), (z1, 1)): k.wall("mr_block", (x0, z), (x1, z), u, h, "stand", y1b=float(ROOF(x1)) - .05); k.put("mr_black", fan([(-103.6 + .34 * np.cos(t), 10.6 + .34 * np.sin(t), z + s * .03) for t in np.linspace(0, 2 * np.pi, 17)[:-1]]), node="stand")
    k.floor("mr_slab", rect(x0, z0, x1, z1), u, "stand"); k.add("mr_cream", bx(x0 - .03, x0 + .3, u - .25, u, z0, z1), node="stand")
    P_ = Polygon([(-113.4, Zs(-1, 26.75)), (-93.0, Zs(-1, 24.35)), (-91.4, Zs(-1, 24.2)), (-91.4, Zs(1, 24.2)), (-93.0, Zs(1, 24.35)), (-113.4, Zs(1, 26.75))]); C = np.array(P_.exterior.coords)[:-1]
    k.floor("mr_roofg", P_, lambda x, z: ROOF(x) + .16, "roof"); k.floor("mr_cream", P_, lambda x, z: ROOF(x) - .06, "roof")
    for a, b in zip(C, np.roll(C, -1, 0)): k.wall("mr_flash", a, b, float(ROOF(a[0])) - .1, float(ROOF(a[0])) + .2, "roof", float(ROOF(b[0])) - .1, float(ROOF(b[0])) + .2)
    k.add("mr_gutter", tube((-113.45, 12.25, -25.8), (-113.45, 12.25, 27.75), .42, n=18), node="roof")
    zs = np.linspace(-25.2, 27.1, 24); g = []
    for z in zs:      # the tube's black brackets, each with its arm back to the wall
        t = np.radians([92, 100, 110, 122, 140, 165, 190, 215, 240, 258, 272, 286, 302, 318]); o = [(-113.45 + .44 * np.cos(u), 12.25 + .44 * np.sin(u)) for u in t]; e = [(-113.45 + r * np.cos(u), 12.25 + r * np.sin(u)) for u, r in zip(t, [.46, .60, .72, .58, .50, .475, .475, .475, .48, .53, .64, .74, .60, .46])]
        for a, b, c, d in zip(o[:-1], o[1:], e[1:], e[:-1]): g += [quad((*a, z - .03), (*b, z - .03), (*c, z - .03), (*d, z - .03)), quad((*a, z + .03), (*b, z + .03), (*c, z + .03), (*d, z + .03)), quad((*d, z - .03), (*c, z - .03), (*c, z + .03), (*d, z + .03))]
        g.append(beam((-113.1, 11.75, z), (x0, 11.75, z), .10, .16))
    k.add("mr_bracket", np.concatenate(g), node="frames_roof")
    # the five white columns, the steel posts on them and the crossed tubes in the two end bays
    X = -111.5; zz = [.91 + (i - 2) * 11.46 for i in range(5)]
    for z in zz: col(k, "mr_white", X, z, .285, G, 9.2, 18); k.add("mr_white", bx(X - .32, X + .7, 8.45, 9.22, z - .32, z + .32), node="frames"); col(k, "mr_steel", X, z, .12, 9.2, 11.7, 8, "frames_roof"); k.add("mr_steel", bx(X - .5, x0, 11.55, 11.95, z - .28, z + .28), node="frames_roof")
    for a, b in ((zz[0], zz[1]), (zz[3], zz[4])): k.add("mr_steel", np.concatenate([tube((X, 9.3, a), (X, 11.5, b), .085, n=8), tube((X - .05, 11.5, a), (X - .05, 9.3, b), .085, n=8)]), node="frames_roof")
def walkway(k):
    dc = [(-107.2, -26.4), (-107.2, 28.3)]; R = 3.1; F = -111.7; s = 5.2
    deck = unary_union([rect(F, -25.0, -95.5, 26.9), Point(dc[0]).buffer(R, 32), Point(dc[1]).buffer(R, 32)]).difference(rect(-105.2, -6.9, -96.4, 8.9)); back_ = Polygon([*[P(t, 139.4) for t in np.linspace(-20, 20, 17)], (-80, 40), (-80, -40)]); deck = deck.difference(back_)
    k.floor("mr_walk", deck, s, "stand"); k.floor("mr_slab", deck.union(rect(-105.2, -6.9, -105.0, 8.9)), 4.95, "stand")
    k.floor("mr_walk", Polygon([(-97, -13), (-92.8, -13), (-93.4, -3), (-93.4, 5), (-92.8, 15), (-97, 15)]).difference(rect(-105.2, -6.9, -96.4, 8.9)).difference(back_), s, "stand")
    for sd, c in ((-1, dc[0]), (1, dc[1])):      # the orange ends, round their discs, from the end column to the wing of the stand
        q = [(F, Zs(sd, 22.95 - .7)), (F, c[1] + sd * -1.6), *ring(c, R, 180 - sd * 12, 180 + sd * -165, 26)] if sd < 0 else [(F, Zs(sd, 22.95 - .7)), (F, c[1] - 1.6), *ring(c, R, 180 - 12, 180 - 165, 26)]
        if sd < 0: q = [(F, Zs(-1, 22.25)), (F, c[1] + 1.6), *ring(c, R, 192, 345, 26)]
        Q = np.array(q)[:: 1 if sd < 0 else 1]; band(k, "mr_orange", Q, 4.9, 5.83, .14 * (1 if sd > 0 else -1) * -1); W = [(x, 5.83, z) for x, z in Q]; g = .07 * np.array([1, 0]); rail(k, [np.array(p) for p in W], .42, None, 1.3, mids=(.14, .28), r=.022)
        col(k, "mr_drum", -105.6, Zs(sd, 27.45), 1.67, G - .3, 4.95, 32, "stand"); k.add("mr_drum", pipe([(*p[:1], 4.72, p[1]) for p in ring((-105.6, Zs(sd, 27.45)), 1.70, 0, 360, 33)], .05, 5), node="stand")
    A, B = Zs(-1, 22.25), Zs(1, 22.25); band(k, "mr_blue", [(F, A), (F, B)], 4.95, 5.83, -.14); rail(k, [(F, 5.83, A), (F, 5.83, B)], .42, None, 1.6, mids=(.14, .28), r=.022)
    for n, (a, b) in enumerate(((-8.2, .3), (1.5, 10.0))): k.sign("mr_r_welcome", welcome(), (F - .03, 5.41, (a + b) / 2), (0, 0, 1), .94, 8.5)
    # the brown sail over the south end, on its four raked posts
    c = dc[1]; pts = [(-109.9, 7.75, 27.0), (-108.6, 7.35, 31.6), (-104.4, 7.9, 31.4), (-103.9, 7.55, 26.8)]; m = np.mean(pts, 0) - [0, .25, 0]
    k.put("mr_sail", np.array([[pts[i], pts[(i + 1) % 4], m] for i in range(4)]), node="stand")
    for p in pts: q = np.array([c[0] + (p[0] - c[0]) * .72, 5.2, c[1] + (p[2] - c[1]) * .60]); k.add("mr_planter", tube(q, p, .07, n=8), node="frames")
    # the columns under it, and the disc-topped ones at the corners with their arm to the walkway
    for i in range(5): col(k, "mr_col", -104.45, .9 + (i - 2) * 10.8, .33, TER, 4.95)
    for sd in (-1, 1):
        x, z = -113.0, Zs(sd, 27.5); col(k, "mr_white", x, z, .19, G - .2, 11.25, 18); r = [(.19, 11.2), (.45, 11.3), (.9, 11.55), (1.12, 11.86), (1.12, 11.92), (0, 11.95)]; t = np.radians(np.linspace(0, 360, 25))
        k.sweep("mr_white", lambda a, d, x=x, z=z: (x + d * np.cos(a), z + d * np.sin(a)), t, r, "frames"); d = np.array([-107.2 - x, c[1] * 0 + dc[0 if sd < 0 else 1][1] - z]); d /= np.hypot(*d); e = np.array([x, z]) + d * 3.2; k.add("mr_white", beam((x, 5.5, z), (e[0], 5.5, e[1]), .16, .32), node="frames"); col(k, "mr_white", x, z, .26, 5.25, 5.75, 18)
def ground(k):
    Xf, Xt = -112.75, -110.89; T = Polygon([(-109, -24.4), (-109, -22.2), (Xt, -22.2), (Xt, 24.1), (-109, 24.1), (-109, 26.3), (-104, 26.2), (-94.5, 26.2), *[P(t, 139.5) for t in np.linspace(10, -10, 9)], (-94.5, -24.3), (-104, -24.3)]); k.floor("mr_pave", T, TER, "stand")
    zz = [.91 + (i - 2) * 11.46 for i in range(5)]
    r_, h_ = (Xt - Xf) / 6, (TER - G) / 7
    for a, b in zip(zz[:-1], zz[1:]):      # seven risers in four bays, the columns' cheek blocks between them: foot and top triangulated from photos 04 and 14
        a, b = a + .39, b - .39; pr = [(Xf, G - .1)]
        for i in range(7): y = G + h_ * (i + 1); x = Xf + i * r_; pr += [(x, y), (x + (r_ if i < 6 else .05), y)]
        for i in range(0, 14, 2): k.sweep("mr_step_w", lambda z, d: (d, z), [a, b], pr[i:i + 2] if i else [pr[0], pr[1]], "stand"); k.sweep("mr_tread", lambda z, d: (d, z), [a, b], pr[i + 1:i + 3], "stand")
    for i, z in enumerate(zz):      # each block's front lies just behind the lowest step; a red plate over it, two rails up from the plate to a post on the terrace
        k.add("mr_cheek", bx(Xf + .06, Xt + .1, G - .3, TER + .015, z - .39, z + .39), node="stand"); k.add("mr_step_w", bx(Xf + .05, Xf + .16, G - .3, TER + .02, z - .392, z + .392), node="stand"); k.add("mr_rail", bx(Xf + .0, Xf + .30, TER + .02, TER + .06, z - .43, z + .43), node="stand"); g = []
        for s in (-.32, .32): g += [tube((Xf + .15, TER + .05, z + s), (Xt + .15, 1.86, z + s), .024, n=6), tube((Xt + .15, 1.86, z + s), (Xt + .42, 1.86, z + s), .024, n=6), tube((Xt + .42, 1.86, z + s), (Xt + .42, TER, z + s), .024, n=6)]
        k.add("mr_rail", np.concatenate(g), node="stand")
    for z0, z1 in ((-24.5, zz[0] - .39), (zz[4] + .39, 26.4)): k.wall("mr_planter", (-112.5, z0), (-112.5, z1), G - .1, TER, "stand")
    k.add("mr_grey", bx(Xf - .10, Xf + .06, G - .05, G + .32, zz[2] + .02, zz[2] + .30), node="stand")      # the small grey box at the foot of the middle block
    # the bins on the terrace (photo 04; the one by the stair in 14 too), the hooded litter bin before the south drum
    for x, z in ((-104.6, -9.25), (-109.4, -9.4), (-105.7, 1.0), (-104.0, 10.95), (-105.55, 17.1), (-105.5, 21.6), (-106.35, 21.15), (-108.5, -14.0)): wbin(k, np.array([x, z]), TER, (-1, 0), "stand")
    x, z = -110.4, 20.4; k.add("mr_bin", bx(x - .29, x + .29, TER, TER + .82, z - .29, z + .29), node="stand"); k.add("mr_binlid", np.concatenate([bx(x - .29, x + .29, TER + 1.12, TER + 1.40, z - .29, z + .29), *[bx(x + a - .03, x + a + .03, TER + .82, TER + 1.12, z + b - .03, z + b + .03) for a in (-.26, .26) for b in (-.26, .26)]]), node="stand")
    # the red hydrant posts at the outer corners of the two garden walls, their side outlet to the steps (04, 14), and the rock by the flagpole
    for sd in (-1, 1):
        x, z = -118.62, Zs(sd, 25.18); g_ = G - .5; k.add("mr_hydrant", np.concatenate([tube((x, g_, z), (x, .32, z), .052, n=10), tube((x, .32, z), (x, .325, z), .052, .001, 10), tube((x, .12, z), (x, .12, z - sd * .24), .045, n=8), tube((x, .12, z - sd * .22), (x, .12, z - sd * .30), .11, n=12), tube((x, .12, z - sd * .30), (x, .12, z - sd * .305), .11, .001, 12), tube((x, .12, z - sd * .22), (x, .12, z - sd * .215), .11, .001, 12)]), node="stand")
    rock(k, (-114.75, .75))
    # the rooms under the walkway: dark block to the north, the league's glazed office to the south
    def room(a, m, holes=()): x0, x1, z0, z1 = a; openwall(k, m, (x0, z0), (x0, z1), [(0, TER), (z1 - z0, TER), (z1 - z0, 4.95), (0, 4.95)], holes, (-1, 0), .1, "stand", "mr_white", .06); [k.wall(m, (x0, z), (x1, z), TER, 4.95, "stand") for z in (z0, z1)]; k.wall(m, (x1, z0), (x1, z1), TER, 4.95, "stand")
    room((-103.0, -95.2, -24.2, -7.35), "mr_blockdark", [(13.3, 14.9, TER + .01, 3.1, "mr_door", 1, 1), (10.6, 12.2, 1.9, 3.1, "mr_white", 1, 1)]); room((-105.0, -95.2, 14.0, 24.7), "mr_cream", [(.25, 5.3, TER + .05, 4.1, "mr_glassdark", 4, 2), (5.5, 7.0, TER + .02, 4.1, "mr_glass", 1, 2), (7.2, 10.45, TER + .05, 4.1, "mr_glassdark", 3, 2)]); room((-103.0, -95.2, 9.35, 13.9), "mr_blockdark")
    im = Image.new("RGB", (120, 150), (36, 82, 156)); d = ImageDraw.Draw(im); d.ellipse([22, 26, 98, 102], outline=(240, 242, 246), width=6); d.text((60, 64), "AFL", font=ImageFont.truetype(FONT + "arialbd.ttf", 30), fill=(240, 242, 246), anchor="mm"); d.text((60, 124), "NORTHERN TERRITORY", font=ImageFont.truetype(FONT + "arialbd.ttf", 9), fill=(240, 242, 246), anchor="mm"); k.sign("mr_r_afl", im, (-105.03, 2.1, 18.2), (0, 0, 1), 1.25)
    # the stair up to the concourse between dark walls, its risers blue and orange, the bays' board over it
    a, b, n = -6.9, 8.9, 26; g = (-96.4 + 105.2) / (n - 1); h = (5.2 - TER) / n
    for i in range(n):
        x, y = -105.2 + g * i, TER + h * i; k.wall("mr_blue" if i % 4 in (0, 1) else "mr_orange" if i % 4 == 2 else "mr_cream", (x, a), (x, b), y, y + h, "stand"); 
        if i < n - 1: k.put("mr_step", quad((x, y + h, a), (x, y + h, b), (x + g, y + h, b), (x + g, y + h, a)), node="stand"); k.put("mr_flash", quad((x, y + h + .004, a), (x, y + h + .004, b), (x + .05, y + h + .004, b), (x + .05, y + h + .004, a)), node="lines")
    for z, o in ((a, -1), (b, 1)): k.wall("mr_blockdark", (-105.2, z), (-96.4, z), TER, 4.95, "stand"); k.wall("mr_blockdark", (-105.2, z + o * .2), (-96.4, z + o * .2), TER, 4.95, "stand"); k.wall("mr_blockdark", (-105.2, z), (-105.2, z + o * .45), TER, 4.95, "stand"); k.wall("mr_deckedge", (-105.2, z), (-96.4, z), 4.95, 5.2, "stand"); rail(k, [(-105.1, 5.2, z + o * .06), (-96.5, 5.2, z + o * .06)], 1.05, .13, 1.9)
    rail(k, [(-105.26, 5.2, a), (-105.26, 5.2, b)], 1.05, .13, 1.9); k.wall("mr_deckedge", (-105.2, a), (-105.2, b), 4.95, 5.2, "stand")
    for z in (a + .12, a + (b - a) / 3, a + (b - a) * 2 / 3, b - .12): rail(k, [(-105.35, TER, z), (-105.2, TER + h, z), (-96.5, 5.2, z)], .95, None, 2.2, mids=())
    # the sign over the opening (photo 04): dark words and bent arrows on a pale board
    im = Image.new("RGB", (1024, 64), (196, 190, 178)); d_ = ImageDraw.Draw(im); f_ = ImageFont.truetype(FONT + "arialbd.ttf", 23); K_ = (44, 40, 38)
    for s, x, ax, (ux, uy) in (("BAYS 9 - 11", .122, .024, (-1, 0)), ("BAYS 7 - 8", .345, .258, (-.7, -.7)), ("BAY 6", .512, .456, (0, -1)), ("BAY 6", .612, .664, (0, -1)), ("BAYS 5 - 4", .748, .824, (.7, -.7)), ("BAYS 3 - 1", .904, .980, (1, 0))):
        d_.text((x * 1024, 32), s, font=f_, fill=K_, anchor="mm"); c_ = np.array([ax * 1024, 32.]); u_ = np.array([ux, uy]) / np.hypot(ux, uy); v_ = np.array([-u_[1], u_[0]]); d_.line([tuple(c_ - u_ * 12), tuple(c_ + u_ * 4)], fill=K_, width=5); d_.polygon([tuple(c_ + u_ * 14), tuple(c_ + v_ * 9), tuple(c_ - v_ * 9)], fill=K_)
    k.sign("mr_r_bays", im, (-105.3, 4.62, (a + b) / 2), (0, 0, 1), .62, b - a); k.wall("mr_black", (-105.27, a), (-105.27, b), 4.31, 4.93, "stand")
def towers(k):
    """The two plant towers between the middle and the wings: grey block with a strip of glass blocks and a vent, slats above, open under."""
    for sd in (-1, 1):
        t0, t1 = sd * 8.2, sd * 12.4; A, B, C, D = P(t0, 145.5), P(t1, 145.5), P(t1, 139.6), P(t0, 139.6); L = np.hypot(*(B - A)); S = [(A, B), (B, C), (D, A)]
        for a, b in S:
            l = np.hypot(*(b - a)); H = [(l - 1.15, l - .35, 5.0, 8.4, "mr_glassblock", 3, 9), (1.0, 2.3, 7.2, 7.8, "mr_louvre", 1, 1)] if a is A and l > 3 else []; m = (A + B + C + D) / 4; o = (a + b) / 2 - m
            openwall(k, "mr_blockgrey", a, b, [(0, 4.6), (l, 4.6), (l, 9.0), (0, 9.0)], H, o, .06, "stand", "mr_flash", .03); k.wall("mr_louvre", a, b, 9.0, 11.6, "stand"); k.wall("mr_blockdark", a + (m - a) * .12, b + (m - b) * .12, G, 4.6, "stand")
        for f, y in (("mr_slab", 4.6), ("mr_roofg", 11.55), ("mr_conc", 9.0)): k.floor(f, Polygon([A, B, C, D]), y, "stand")
        for f in (.08, .92): p = A + (B - A) * f + (m - (A + B) / 2) * .06; col(k, "mr_white", p[0], p[1], .27, G - .2, 4.6)
        p = P(sd * 11.65, 145.85); k.add("mr_pole", np.concatenate([tube((p[0], G - .2, p[1]), (p[0], 11, p[1]), .07, n=8), tube((p[0], 11, p[1]), (p[0], 20.9, p[1]), .045, n=6)]), node="frames")
def rock(k, c):
    """The brown standing stone by the flagpole: a flat slab on edge, higher to the south, broken faces (photos 04 and 14)."""
    k.P("mr_rock", tex=grain((104, 84, 66), .16, [(3, 1.), (9, 1.), (40, .8), (128, .6)], 256, 89), size=1.2, rough=1.); x, z = c
    lo = [(-.26, -.46), (.10, -.50), (.27, -.30), (.29, .36), (.05, .50), (-.24, .44), (-.30, .02)]; hi = [(-.17, -.40), (.07, -.42), (.18, -.26), (.19, .30), (.03, .40), (-.15, .36), (-.20, .0)]; yh = [.56, .60, .66, .80, .82, .76, .66]
    A = [np.array([x + a, G - .15, z + b]) for a, b in lo]; B = [np.array([x + a, h, z + b]) for (a, b), h in zip(hi, yh)]; m = np.mean(B, 0) + UP * .03
    k.add("mr_rock", np.concatenate([quad(A[i], A[(i + 1) % 7], B[(i + 1) % 7], B[i]) for i in range(7)] + [np.array([[B[i], B[(i + 1) % 7], m]]) for i in range(7)]), node="stand")
def planters(k):
    """The dark curved walls before each drum, the ramp between them with its orange rail, the shrubs."""
    for sd in (-1, 1):
        M = lambda q: [(x, ZC + sd * (ZC - z)) for x, z in q]; W = []
        out = LineString([(-108.8, -36.6), (-112.2, -35.4), (-115.2, -33.3), (-117.4, -30.6), (-118.4, -27.6), (-118.55, -24.6)]); inn = LineString([(-108.8, -34.0), (-111.6, -32.8), (-114.0, -31.0), (-115.6, -28.6), (-116.4, -26.0), (-116.5, -24.6)])
        for Lw, y1 in ((out, .95), (inn, .35)):
            q = np.array([Lw.interpolate(f, True).coords[0] for f in np.linspace(0, 1, 15)]); q = np.array(M(q))
            for a, b in zip(q[:-1], q[1:]): k.block("mr_planter", a, b, .2, -1.6, y1, "stand", top="mr_grey")
        q = np.array(M([(-118.55, -24.55), (-112.5, -24.55)])); k.block("mr_planter", q[0], q[1], .2, -1.6, .95, "stand", top="mr_grey"); k.block("mr_planter", *np.array(M([(-116.4, -26.2), (-112.6, -26.2)])), .2, -.6, TER, "stand", top="mr_grey")
        a, b = [np.array(M([l.interpolate(f, True).coords[0] for f in np.linspace(0, 1, 15)])) for l in (out, inn)]; y = np.linspace(-.75, .5, 15); k.put("mr_walk", np.concatenate([quad((*a[i][:1], y[i], a[i][1]), (*b[i][:1], y[i], b[i][1]), (*b[i + 1][:1], y[i + 1], b[i + 1][1]), (*a[i + 1][:1], y[i + 1], a[i + 1][1])) for i in range(14)]), node="stand")
        k.put("mr_walk", quad(*[(x, h, z) for (x, z), h in zip(M([(-118.5, -24.6), (-116.4, -24.6), (-116.4, -26.1), (-118.5, -26.1)]), (.5,) * 4)]), node="stand"); e = M([(-116.4, -24.6), (-112.5, -24.6), (-112.5, -26.2), (-116.4, -26.2)]); k.put("mr_walk", quad((e[0][0], .5, e[0][1]), (e[1][0], TER, e[1][1]), (e[2][0], TER, e[2][1]), (e[3][0], .5, e[3][1])), node="stand"); k.floor("mr_pave", Polygon(M([(-112.55, -22.2), (-112.55, -26.2), (-109, -26.2), (-109, -22.2)])), TER, "stand")
        # the outer rail goes down with the ramp and is lost behind the wall's top halfway round, as in photos 04 and 14
        c = np.array(M([(-118.5, -24.6), (-112.6, -24.6)])); lo = lambda f: float(np.interp(f, [.24, .84], [-.62, .50])); f = np.linspace(0, 1, 15)
        rail(k, [(a[i][0], lo(f[i]), a[i][1]) for i in range(5, 15)] + [(c[0][0], .5, c[0][1])], .92, .12, 1.7); rail(k, [(c[0][0], .5, c[0][1]), (c[0][0] + 2.0, .5, c[0][1]), (c[1][0], TER, c[1][1])], .92, .12, 1.7); rail(k, [(b[i][0], max(.35, lo(f[i])), b[i][1]) for i in range(8, 15)], .92, .12, 1.7)
        bed = Polygon(M([(-109, -33.9), (-111.6, -32.7), (-113.9, -30.9), (-115.5, -28.5), (-116.3, -26.3), (-109, -26.3), (-104, -29.8), (-104, -33.9)])); k.floor("mr_soil", bed, .25, "stand"); rg = np.random.default_rng(7 + sd); bd = bed.buffer(-.55).difference(Point(-105.6, Zs(sd, 27.45)).buffer(2.3)).difference(Point(-113, Zs(sd, 27.5)).buffer(.8))
        # the bushes the photos show: yellow crotons, a dark red one and pale strap leaves by the north drum (04), green, strap leaves and dark crotons with low lilies along the wall by the south one (14)
        for x, z, r, h, c in ([(-107.6, -32.5, 1.6, 2.0, "y"), (-109.3, -31.6, 1.3, 1.6, "y"), (-110.9, -30.3, .8, 1.1, "y"), (-111.6, -29.2, .9, 1.35, "y"), (-109.8, -27.2, 1.0, 1.8, "r"), (-111.6, -27.0, .8, 1.7, "g"), (-114.1, -27.4, .9, 1.75, "g")] if sd < 0 else
                [(-114.2, -27.2, .8, 1.2, "g"), (-111.8, -27.2, 1.0, 1.8, "g"), (-110.5, -28.6, 1.4, 1.75, "r"), (-108.4, -31.4, 1.2, 1.35, "r"), (-112.9, -30.3, .9, .65, "g"), (-111.7, -31.2, .9, .65, "g"), (-110.3, -32.0, .9, .6, "g"), (-108.9, -32.8, .9, .6, "g"), (-107.2, -33.0, .9, .6, "g")]):
            p = np.array(M([(x, z)])[0])
            for n in range(4): o = rg.uniform(-.38, .38, 2) * r; shrub(k, p + o, .25, r * rg.uniform(.6, .75), h * rg.uniform(.95, 1.25), "mr_leaf_" + c, rg)
        if sd > 0:      # the pale rendered wall behind the bed's far end, in white-edged panels (photo 14)
            x, z = -103.9, 31.95; k.add("mr_cream", bx(x, x + .14, .1, 1.84, z, 36.0), node="stand"); k.add("mr_white", np.concatenate([bx(x - .025, x + .165, 1.80, 1.86, z, 36.0)] + [bx(x - .025, x, .1, 1.82, u - .035, u + .035) for u in (z + .035, z + 1.0, z + 2.05, z + 3.05, 35.96)]), node="stand")
        # the lamp post with its glass cone
        x, z, h = -119.6, Zs(sd, 30.1), 4.0; col(k, "mr_grey", x, z, .06, G - .3, h - .25, 8); k.sweep("mr_grey", lambda a, d, x=x, z=z: (x + d * np.cos(a), z + d * np.sin(a)), np.radians(np.linspace(0, 360, 17)), [(.06, h - .3), (.30, h + .1), (.32, h + .14), (.10, h + .24), (0, h + .24)], "frames")
    col(k, "mr_grey", -116.0, 1.5, .055, G - .3, 6.3, 8)
def shrub(k, p, y, r, h, m, rg):
    g = []; uv = []
    for i in range(7):
        a = rg.uniform(0, 2 * np.pi); t = rg.uniform(-.35, .35); u = np.array([np.cos(a), 0, np.sin(a)]) * r; n = np.array([-np.sin(a), 0, np.cos(a)]); c = np.array([p[0], y - .05, p[1]]) + n * rg.uniform(-.3, .3) * r; v = UP * h + n * t * h; g.append(quad(c - u, c + u, c + u + v, c - u + v)); uv.append(np.array([[[0, 1], [1, 1], [1, 0]], [[0, 1], [1, 0], [0, 0]]], float))
    k.add(m, np.concatenate(g), np.concatenate(uv), "shrubs")
def leafpic(col, seed, n=128):
    rg = np.random.default_rng(seed); im = Image.new("RGBA", (n * 2, n * 2), tuple(col) + (0,)); d = ImageDraw.Draw(im)
    for i in range(420):
        r = np.sqrt(rg.uniform()) * .92; a = rg.uniform(0, 2 * np.pi); x, y = n + r * n * np.cos(a) * .95, n * 1.12 + r * n * np.sin(a) * .9; b = rg.uniform(.45, 1.25) * (1.2 - .5 * y / (2 * n)); l = rg.uniform(10, 22); t = rg.uniform(0, np.pi); q = [(x + l * np.cos(t), y + l * np.sin(t)), (x + l * .3 * np.cos(t + 1.57), y + l * .3 * np.sin(t + 1.57)), (x - l * np.cos(t), y - l * np.sin(t)), (x - l * .3 * np.cos(t + 1.57), y - l * .3 * np.sin(t + 1.57))]; d.polygon(q, fill=tuple(int(min(255, c * b)) for c in col) + (255,))
    return im.resize((n, n), Image.LANCZOS)
def build(k, S):
    k.node = "stand"; k.P("mr_soil", tex=grain((96, 82, 66), .1, [(20, 1), (90, 1)], 128, 71), size=2.0, rough=1.)
    for n, c, s in (("mr_leaf_y", (168, 164, 40), 1), ("mr_leaf_r", (92, 50, 44), 2), ("mr_leaf_g", (70, 104, 40), 3)): k.size[n] = 1.0; k.paint(n, tex=png(leafpic(c, s)), rough=.95, cut=True)
    upper(k); walkway(k); ground(k); towers(k); planters(k)
