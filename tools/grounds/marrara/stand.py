"""The Maurice Rioli Stand, field side and the backs of its two wings (September 2025 photos 05, 06, 07, 10, 11, 15, 16, 19, 21 and the elevation photo): rows, aisles, race,
covered boxes, concourse, upper deck with its boxes, the glazed strips, the roofs with their frames, the steel stairs behind."""
from parts import *
ST = 4.125; HALF = .3; AI = [-32.38, -26.2, -20.1, -14.5, -8.75, -2.87, 2.87, 8.75, 14.5, 20.1, 26.2, 32.38]; ENDT = 32.8; HE = .42
R0, GO, N = 119.97, .76125, 16; RISE = np.r_[np.full(8, .266), np.full(8, .384)]; Y = np.r_[0, np.cumsum(RISE)]      # row i's floor: the front row stands on the path itself, the upper half is steeper (photos 10, 11, 21); Y[16] = 5.2, the concourse
CUT = [(16.6, 19.72, 8), (-19.72, -16.6, 8), (-1.2, .45, 8)]      # the two covered boxes and the race: rows they take
CON, UP_, RT = 5.2, 8.65, 139.5
def sw(k, m, a, b, prof, node=None, step=ST / 4): k.sweep(m, P, np.linspace(a, b, max(2, int(np.ceil(abs(b - a) / step - 1e-6)) + 1)), prof, node)
def rw(k, m, t, Ra, Rb, y0, y1, node=None, y0b=None, y1b=None): k.wall(m, P(t, Ra), P(t, Rb), y0, y1, node, y0b, y1b)
def sector(a, b, Ra, Rb, step=ST / 4): t = np.linspace(a, b, max(2, int(np.ceil(abs(b - a) / step)) + 1)); return Polygon([*[P(x, Ra) for x in t], *[P(x, Rb) for x in t[::-1]]])
def less(a, b, cuts):
    S = [(a, b)]
    for u, v in cuts: S = [s for x, y in S for s in ((x, min(y, u)), (max(x, v), y)) if s[1] - s[0] > .15]
    return S
def slab(k, a, b, Ra, Rb, y0, y1, top="mr_walk", bot="mr_slab", edge="mr_deckedge", node="stand", back=True, front=True, ends=True):
    sw(k, top, a, b, [(Ra, y1), (Rb, y1)], node); sw(k, bot, a, b, [(Ra, y0), (Rb, y0)], node)
    if front: sw(k, edge, a, b, [(Ra, y0), (Ra, y1)], node)
    if back: sw(k, edge, a, b, [(Rb, y0), (Rb, y1)], node)
    if ends: rw(k, edge, a, Ra, Rb, y0, y1, node); rw(k, edge, b, Ra, Rb, y0, y1, node)
def rail(k, pts, h=1.0, bars=.13, gap=1.9, m="mr_rail", mids=(), low=.12, node="rails", r=.026):
    """Posts, a top rail, and either thin upright bars or level rails between."""
    Q = np.asarray(pts, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; n = max(1, int(round(L[-1] / gap))); at = lambda s: np.array([np.interp(s, L, Q[:, i]) for i in range(3)])
    for s in np.linspace(0, L[-1], n + 1): k.add(m, tube(at(s), at(s) + UP * h, r, n=5), node=node)
    for f in [h, *([low] if bars else mids)]: k.add(m, pipe(Q + UP * f, r if f == h else r * .75, n=5), node=node)
    if bars:
        t = np.arange(bars / 2, L[-1], bars); A = np.array([at(s) for s in t]); B = A + UP * h; A = A + UP * low; w = .011
        for d in (np.array([w, 0, 0]), np.array([0, 0, w])): k.add(m, np.concatenate([np.stack([A - d, A + d, B + d], 1), np.stack([A - d, B + d, B - d], 1)]), node=node)
def ar(a, b, R, y, step=ST / 4): return [P3(t, R, y) for t in np.linspace(a, b, max(2, int(np.ceil(abs(b - a) / step)) + 1))]
def signed(k, name, im, t, R, y, h, w=None, node="signs", em=None, right=None):
    """A sign on the arc wall R, read from the field: its words run north to south's right hand (from the field, south is on the left)."""
    c = P3(t, R - .03 - (0 if right is not None else (w or h * im.width / im.height) ** 2 / (8 * R)), y); a = np.radians(t); k.sign(name, im, c, (-np.sin(a), 0, -np.cos(a)) if right is None else right, h, w, node=node, em=em)
def arcsign(k, name, im, t, R, y0, y1, node="signs", step=ST / 4):
    """An opaque board laid along the arc wall R from t[0] (its left end seen from the field, the south) to t[1], y0 to y1, bent as the wall is."""
    if name not in k.size: k.size[name] = 1.0; k.paint(name, tex=png(im), rough=.7)
    n = max(1, int(np.ceil(abs(t[1] - t[0]) / step))); q = np.linspace(t[0], t[1], n + 1); u = np.linspace(0, 1, n + 1); V, U = [], []
    for a, b, c, e in zip(q[:-1], q[1:], u[:-1], u[1:]): V.append(quad(P3(a, R, y0), P3(b, R, y0), P3(b, R, y1), P3(a, R, y1))); U.append(np.array([[[c, 1], [e, 1], [e, 0]], [[c, 1], [e, 0], [c, 0]]], float))
    k.add(name, np.concatenate(V), np.concatenate(U), node)
def back(t): a = np.radians(t); return np.array([-np.cos(a), np.sin(a)])


def tio(px=110, bg=(236, 236, 226), stadium=None, col=(244, 246, 246), wide=1.6):
    """The TiO badge traced from the gates' own (photo 03): a pale plate rounded at two corners, a blue T, a red i, the Territory in a blue O; `stadium` adds the word beside it."""
    S = px * 4; W = S * wide; im = Image.new("RGBA", (int(W), S), bg + (0,)); d = ImageDraw.Draw(im); X = lambda v: (v - 345) / 403 * W; Y = lambda v: (v - 408) / 227 * S; bl, rd = (26, 74, 150), (196, 40, 48); r = S * .24
    d.rounded_rectangle([0, 0, W - 1, S - 1], r, fill=bg + (255,)); d.rectangle([0, 0, r, r], fill=bg + (255,)); d.rectangle([W - r, S - r, W, S], fill=bg + (255,))
    for c, q in ((bl, (371, 436, 481, 488)), (bl, (401, 486, 451, 605)), (rd, (493, 435, 545, 485)), (rd, (493, 497, 545, 605))): d.rectangle([X(q[0]), Y(q[1]), X(q[2]), Y(q[3])], fill=c + (255,))
    d.ellipse([X(555), Y(433), X(716), Y(603)], fill=bl + (255,)); d.polygon([(X(a), Y(b)) for a, b in ((595, 575), (595, 487), (606, 456), (622, 446), (634, 456), (656, 448), (659, 474), (676, 490), (676, 575))], fill=bg + (255,)); im = im.resize((int(px * wide), px), Image.LANCZOS)
    if stadium is None: return im
    w = words(stadium, col, None, "seguisb.ttf", px, 0.0); w = w.resize((int(px * 3.35), int(px * .71)), Image.LANCZOS); out = Image.new("RGBA", (im.width + int(px * .24) + w.width, px), tuple(col) + (0,)); out.alpha_composite(im, (0, 0)); out.alpha_composite(w, (im.width + int(px * .24), int(px * .13))); return out
def ad(w, h, bg, items, border=None):
    """A flat board w by h pixels: items (words, x, y middle as a part of the board, size as a part of its height, colour, font)."""
    im = Image.new("RGB", (w, h), bg); d = ImageDraw.Draw(im)
    for t, x, y, s, c, f in items:
        fo = ImageFont.truetype(FONT + f, max(6, int(s * h))); b = fo.getbbox(t)
        if b[2] - b[0] > w * .94: fo = ImageFont.truetype(FONT + f, max(6, int(s * h * w * .94 / (b[2] - b[0]))))
        d.text((x * w, y * h), t, font=fo, fill=c, anchor="mm")
    if border: d.rectangle([0, 0, w - 1, h - 1], outline=border, width=max(2, h // 30))
    return im


# ---------------------------------------------------------------------------------------------------------- rows and aisles
def rows(k, S):
    bays = [(a + (HE if i == 0 else HALF), b - (HE if i == 10 else HALF)) for i, (a, b) in enumerate(zip(AI[:-1], AI[1:]))]
    for i in range(N):
        a, b, y0, y1 = R0 + GO * i, R0 + GO * (i + 1), 0 if i == 0 else Y[i - 1], Y[i]
        for u, v in bays:
            for s, e in less(u, v, [(c[0], c[1]) for c in CUT if i < c[2]]): sw(k, "mr_conc" if i else "mr_walk", s, e, [(a, y0), (a, y1), (b, y1)] if i else [(a - .1, .012), (b, .012)], "stand")
            for s, e in less(u, v, [(c[0] - .1, c[1] + .1) for c in CUT if i < c[2]]):
                r = a + .36; n = int((e - s) * np.pi / 180 * r / .5 - .3); da = np.degrees(.5 / r)
                for j in range(n): t = (s + e) / 2 + (j - (n - 1) / 2) * da; S.places.append((i, t, r, y1))
    sw(k, "mr_conc", -ENDT, ENDT, [(R0 + GO * N, Y[N - 1]), (R0 + GO * N, CON)], "stand")
    for j, c in enumerate(AI):
        h = HE if j in (0, 11) else HALF; ys = np.r_[np.stack([Y[:-1], Y[:-1] + RISE / 2], 1).ravel(), CON]; r = R0 + GO / 2 * np.arange(len(ys)); pr = [(r[1], 0)]
        for q in range(1, len(ys) - 1): pr += [(r[q], ys[q]), (r[q + 1], ys[q])]
        pr += [(r[-1], ys[-1])]; sw(k, "mr_step", c - h, c + h, pr, "stand", 1)
        for q in range(1, len(ys)): sw(k, "mr_nose", c - h, c + h, [(r[q] - .004, ys[q] - .03), (r[q] - .004, ys[q] + .004), (r[q] + .05, ys[q] + .004)], "lines", 1)
        for sd in (-1, 1):      # the cheeks where an aisle's half steps stand above the row beside them
            for q in range(1, len(ys) - 1, 2): rw(k, "mr_conc", c + sd * h, r[q], r[q + 1], ys[q - 1], ys[q], "stand")
    # the two ends: block wall, the black sawtooth band over it, the salmon rail
    for sd in (-1, 1):
        t = sd * ENDT; ys = np.r_[np.stack([Y[:-1], Y[:-1] + RISE / 2], 1).ravel()]; top = [(GO / 2, 0)]
        for q, y in list(enumerate(ys))[1:]: top += [(GO / 2 * q, y), (GO / 2 * (q + 1), y)]
        L = GO * N; out = -P(t, 1) + [46, 0]; out = np.array([np.sin(np.radians(t)), np.cos(np.radians(t))]) * sd
        openwall(k, "mr_deckedge", P(t, R0), P(t, R0 + L), [*top, (L, CON), (L, CON - .75), (GO * 8, 1.42), (1.25, 0)], (), None, node="stand"); openwall(k, "mr_blockgrey", P(t - sd * .02, R0), P(t - sd * .02, R0 + L), [(1.25, 0), (L, 0), (L, CON - .75), (GO * 8, 1.42)], (), None, node="stand")
        rw(k, "mr_blockgrey", t - sd * .02, R0 + L, 139.3, 0, CON - .75, "stand"); pts = [P3(t - sd * .06, R0 + GO / 2 * q + .1, ys[q]) for q in (1, 16, 31)]
        rail(k, pts, .98, .13, 1.75, low=.22); rail(k, [P3(t - sd * .06, R0 + GO * N, CON), P3(t - sd * .06, 139.35, CON)], 1.0)


# ---------------------------------------------------------------------------------------------------------- the race and the two covered boxes
def cuts(k):
    a, b = -.85, .10; e = R0 + 8 * GO; f = R0 + .45; g = R0 + 3.5      # the race: its walls rise with the rows, a slab over the back of it
    for t0, t1 in ((-1.2, -.85), (.10, .45)):
        sw(k, "mr_col", t0, t1, [(f, 0), (f, .95), (g, 2.50), (e, 2.50)], "stand", 1)
        for t in (t0, t1): openwall(k, "mr_col", P(t, f), P(t, e), [(0, -.6), (e - f, -.6), (e - f, 2.5), (g - f, 2.5), (0, .95)], (), None, node="stand")
    sw(k, "mr_grey", a, b, [(g, 2.2), (g, 2.5), (e, 2.5)], "stand", 1); sw(k, "mr_slab", a, b, [(g, 2.2), (e + 5, 2.0)], "stand", 1); sw(k, "mr_walk", a, b, [(R0, 0), (R0 + 1.2, 0), (e, -.35), (e + 5, -.35)], "stand", 1); sw(k, "mr_walk", -1.2, .45, [(R0, .01), (f, .01)], "stand", 1)
    for t in (a, b): rw(k, "mr_col", t, e, e + 5, -.4, 2.2, "stand")
    sw(k, "mr_black", a, b, [(e + 5, -.4), (e + 5, 2.2)], "stand", 1); sw(k, "mr_black", a - .02, b + .02, [(g - .02, 1.98), (g - .02, 2.52)], "stand", 1)
    for sd in (-1, 1):      # a covered box each side, let into the lowest rows
        u, v = sorted((sd * 16.6, sd * 19.72)); f, g = R0 + .6, R0 + 8 * GO + .02; h, H = 2.2, 2.7; sw(k, "mr_walk", u, v, [(R0, .01), (f + 2.6, .01)], "stand")
        for t in (u, v): rw(k, "mr_grey", t, f, g, 0, h, "stand", y1b=H); o = .012 * (1 if t == v else -1); k.add("mr_white", beam(P3(t, f, 0), P3(t, f, h), .1), node="frames"); k.add("mr_galv", beam(P3(t + o, f + .75, .3), P3(t + o, f + .75, h + .06), .035), node="frames"); k.add("mr_white", beam(P3(t, f, h + .02), P3(t, g, H + .02), .07), node="frames")
        sw(k, "mr_white", u - .03, v + .03, [(f - .05, h - .14), (f - .05, h + .04), (f + 1.9, h + .21)], "stand"); sw(k, "mr_white", u + .5, v - .5, [(f + 1.9, h + .21), (g, H + .06)], "stand"); sw(k, "mr_black", u, v, [(f, h - .05), (g, H - .05)], "stand"); sw(k, "mr_grey", u, v, [(f + 2.6, 0), (f + 2.6, h)], "stand")
        for x, y in ((u - .03, u + .5), (v - .5, v + .03)): sw(k, "mr_blue", x, y, [(f + 1.9, h + .21), (g, H + .06)], "stand", 1)
        for x in (f + 1.9, g - .5): sw(k, "mr_blue", u - .03, v + .03, [(z, h + .03 + (z - f) * (H - h) / (g - f) + .04) for z in (x, x + .35)], "stand")
        sw(k, "mr_timber", u + .2, v - .2, [(f + 1.6, .44), (f + 1.6, .5), (f + 2.1, .5), (f + 2.1, .44)], "stand")
        for t in np.linspace(u + .4, v - .4, 5): k.add("mr_black", beam(P3(t, f + 1.85, 0), P3(t, f + 1.85, .44), .06, .4), node="stand")
        sw(k, "mr_white", u + .15, v - .15, [(f - .05, h + .02), (f - 1.7, h - .3), (f - 1.7, h - .36), (f - .05, h - .04)], "stand")      # the awning on two thin posts
        for t in (u + .2, v - .2): k.add("mr_pole", tube(P3(t, f - 1.65, 0), P3(t, f - 1.65, h - .32), .025, n=6), node="frames")


# ---------------------------------------------------------------------------------------------------------- the concourse and the decks over it
def kiosk(k, u, v, f, b, y0, y1, wall, gl, sd):
    """A room on the edge of the concourse standing over the top rows; gl: (from, to) heights of its glass; the face to the field and the end that looks along the seats."""
    mid = (u + v) / 2; sw(k, wall, u, v, [(f, y0), (f, gl[0])], "stand", 1); sw(k, wall, u, v, [(f, gl[1]), (f, y1)], "stand", 1); sw(k, "mr_glassdark", u, v, [(f + .06, gl[0]), (f + .06, gl[1])], "glass", 1); sw(k, "mr_slab", u, v, [(f, y0), (b, y0)], "stand", 1); sw(k, wall, u, v, [(b, y0), (b, y1)], "stand", 1)
    for t in (u, v):
        outer = abs(t) == max(abs(u), abs(v))
        if outer: rw(k, wall, t, f, b, y0, gl[0], "stand"); rw(k, wall, t, f, b, gl[1], y1, "stand"); rw(k, wall, t, f + 1.5, b, gl[0], gl[1], "stand"); rw(k, "mr_glassdark", t, f, f + 1.5, gl[0], gl[1], "glass")
        else: rw(k, wall, t, f, b, y0, y1, "stand")
    fr = []
    for t in (u, mid, v): fr.append(beam(P3(t, f, gl[0]), P3(t, f, gl[1]), .07))
    for y in gl: fr.append(beam(P3(u, f, y), P3(v, f, y), .07)); o = u if abs(u) > abs(v) else v; fr.append(beam(P3(o, f, y), P3(o, f + 1.5, y), .07))
    fr.append(beam(P3(o, f + 1.5, gl[0]), P3(o, f + 1.5, gl[1]), .07)); k.add("mr_black", np.concatenate(fr), node="frames")
def hut(k, u, v, sd, f=132.9, b=135.7, y0=4.95, y1=7.62):
    """The grey weatherboard room: a pair of windows to the field, one round the corner."""
    o, i = (v, u) if sd > 0 else (u, v); L = np.hypot(*(P(v, f) - P(u, f))); out = -back((u + v) / 2); a, c = P(o, f), P(i, f); openwall(k, "mr_weather", a, c, [(0, y0), (L, y0), (L, y1), (0, y1)], [(.18, L - .2, 5.95, 6.95, "mr_glassdark", 2, 1)], out, .06, "stand", "mr_black", .06)
    s = np.array([np.sin(np.radians(o)), np.cos(np.radians(o))]) * sd; openwall(k, "mr_weather", a, P(o, b), [(0, y0), (b - f, y0), (b - f, y1), (0, y1)], [(.15, .85, 5.95, 6.95, "mr_glassdark", 1, 1)], s, .06, "stand", "mr_black", .06)
    rw(k, "mr_weather", i, f, b, y0, y1, "stand"); sw(k, "mr_weather", u, v, [(b, y0), (b, y1)], "stand", 1)
def decks(k):
    for sd in (-1, 1):
        s = lambda a, b: tuple(sorted((sd * a, sd * b))); u, v = s(12.3, ENDT); slab(k, u, v, R0 + GO * N, RT, 4.5, CON, front=False); slab(k, *s(12.3, ENDT - .05), 134.2, RT, 7.9, UP_); slab(k, *s(12.45, 20.85) if sd > 0 else s(8.15, 20.85), 132.6, 134.25, 7.9, UP_, back=False)
        rail(k, ar(sd * 20.95, sd * (ENDT - .1), 134.3, UP_)); rail(k, [P3(sd * (ENDT - .1), 134.3, UP_), P3(sd * (ENDT - .1), 139.4, UP_)]); rail(k, ar(sd * 20.85, sd * (12.5 if sd > 0 else 8.2), 132.68, UP_), .55, None, 1.4, mids=(.2, .38)); rail(k, [P3(sd * 20.8, 132.68, UP_), P3(sd * 20.8, 134.5, UP_)], 1.0)
        for c, gaps in ((16.9, 1), (27.9, 1)): pass
        g5 = [(14.05, 14.7), (16.6, 17.2), (17.33, 18.0), (25.05, 25.7), (27.6, 28.2), (28.33, 29.0)]; g8 = [(14.3, 14.95), (25.3, 25.95)]
        for y, g in ((CON, g5), (UP_, g8)):
            for a, b in less(12.6, ENDT - .1, g): rail(k, ar(sd * a, sd * b, 139.42, y))
        # the ground floor behind: block walls with glass-block windows, the hood over them
        ks = [12.4, *[ST * i for i in range(4, 8)], ENDT]
        for a, b in zip(ks[:-1], ks[1:]):
            pa, pb = P(sd * a, 138.9), P(sd * b, 138.9); L = np.hypot(*(pb - pa)); m = L / 2; w = 1.55; H = [(m - w - .06, m - .06, 1.5, 2.25, "mr_glassblock", 1, 1), (m + .06, m + w + .06, 1.5, 2.25, "mr_glassblock", 1, 1)] if L > 5 else [(m - .9, m + .9, 1.5, 2.25, "mr_glassblock", 1, 1)]
            if a == 12.4: H.append((.5, 1.5, .05, 2.15, "mr_door", 1, 1))
            openwall(k, "mr_block", pa, pb, [(0, -.4), (L, -.4), (L, 4.5), (0, 4.5)], H, back(sd * (a + b) / 2), .12, "stand", "mr_col", .06)
            q = P(sd * (a * .22 + b * .78), 139.12)
            for y in (2.2, 2.85): k.add("mr_white", box((q[0], y, q[1]), np.r_[back(0)[0], 0, 0] * .18, (0, .29, 0), (0, 0, .42)), node="stand"); k.add("mr_black", box((q[0] - .19, y, q[1]), (.005, 0, 0), (0, .22, 0), (0, 0, .24)), node="stand")
        sw(k, "mr_cream", *s(12.5, ENDT), [(139.55, 4.55), (140.45, 3.95), (140.42, 3.9), (139.5, 4.45)], "stand")
        # the boxes on the deck: a dark strip of glass, the long boards over it, open under the roof
        y2, top = (10.72, 12.35) if sd > 0 else (10.75, 12.0)
        for i, (a, b) in enumerate(((13.2, 17.05), (17.05, 20.9)) if sd > 0 else ((12.45, 16.6), (16.6, 20.75))):
            u, v = s(a, b); sw(k, "mr_fascia", u, v, [(134.6, UP_), (134.6, 8.85)], "stand"); sw(k, "mr_gfront", u, v, [(134.66, 8.85), (134.66, y2)], "glass"); sw(k, "mr_navy" if sd > 0 and i else "mr_fascia", u, v, [(134.6, y2), (134.6, top)], "stand"); sw(k, "mr_deckedge", u, v, [(134.6, top), (138.6, 12.0)], "stand"); fr = []
            for t in np.linspace(u, v, 6 if sd > 0 else 8): fr.append(beam(P3(t, 134.62, 8.85), P3(t, 134.62, y2), .05))
            for y in (8.85, y2): fr.append(pipe(ar(u, v, 134.62, y), .03, 4))
            k.add("mr_white", np.concatenate(fr), node="frames")
            if sd > 0 and i == 0: sw(k, "mr_navy", u, v, [(138.6, UP_), (138.6, 12.5)], "stand")
            elif sd > 0: sw(k, "mr_cream", u, v, [(138.6, UP_), (138.6, 10.5)], "stand"); sw(k, "mr_navy", u, v, [(138.6, 10.5), (138.6, 12.5)], "stand")
            else: sw(k, "mr_cream", u, v, [(138.6, UP_), (138.6, 12.5)], "stand")
        for t in (13.2, 20.9) if sd > 0 else (12.45, 20.75): openwall(k, "mr_deckedge", P(sd * t, 134.6), P(sd * t, 138.6), [(0, UP_), (4, UP_), (4, 12.0), (0, top)], (), None, node="stand")
        if sd > 0: sw(k, "mr_deckedge", 12.45, 13.2, [(136.0, UP_), (136.0, 12.3)], "stand"); sw(k, "mr_navy", 12.45, 13.2, [(138.6, UP_), (138.6, 12.5)], "stand")
        # the rooms at the edge of the concourse and behind it
        kiosk(k, *s(15.4, 16.95), 132.85, 135.3, 4.95, 7.9, "mr_col", (5.75, 7.05), sd); u, v = s(21.35, 22.5); hut(k, u, v, sd); sw(k, "mr_deckedge", u - .2, v + .2, [(132.4, 7.66), (132.4, 7.74), (135.5, 7.92), (135.5, 7.84), (132.4, 7.66)], "stand", 1)
        for a, b, Ra, Rb in ((14.95, 16.5, 136.0, 138.1), (19.9, 21.4, 135.75, 137.2)):      # the room behind the kiosk; the store behind the grey hut, which hides it from the seats (06, 16): daylight between and beyond them
            u, v = s(a, b); [sw(k, "mr_block", u, v, [(R, CON), (R, 7.9)], "stand") for R in (Ra, Rb)]; [rw(k, "mr_block", t, Ra, Rb, CON, 7.9, "stand") for t in (u, v)]
        o = np.radians(sd * 16.5); s_ = np.array([np.sin(o), 0, np.cos(o)]) * sd; r = np.array([-np.cos(o), 0, np.sin(o)]); c = P3(sd * 16.5, 137.0, 7.47) + s_ * .19      # on its end: the blue door, the air conditioner over it (10, 16)
        k.add("mr_white", box(c, r * .45, UP * .36, s_ * .17), node="stand"); k.add("mr_dark", tube(c - r * .12 + s_ * .165, c - r * .12 + s_ * .185, .27, .27, 14), node="stand"); rw(k, "mr_door", sd * 16.52, 136.6, 137.35, CON, 7.15, "stand")
    for i in range(-8, 9):      # the concrete columns, front and back
        t = min(max(ST * i, -32.35), 32.35)
        for R in (135.3, 138.2 if abs(i) == 3 else 138.75) if abs(i) > 2 else (135.3,): a = np.radians(t); c = P3(t, R, (CON + 7.9) / 2); k.add("mr_col", box(c, np.array([np.cos(a), 0, -np.sin(a)]) * .25, UP * (7.9 - CON) / 2, np.array([np.sin(a), 0, np.cos(a)]) * .22), node="stand")
        for sd, m in ((-1, POST_N.get(i)), (1, POST_S.get(i))):      # the notices hang on the columns' two sides, not on the face to the field (16, 17 and 21 from the north, 10 and 11 from the south)
            if m is None: continue
            for nm, im, y, h in (("mr_s_nosmoke", nosmoke, 7.33, .52), ("mr_s_" + m, *{"blue": (bluepost, 6.52, 1.10), "great": (great, 6.70, .68), "green": (greenpost, 6.64, .78)}[m])):
                a = np.radians(t); k.sign(nm, im(), P3(t, 135.3, y) + np.array([np.sin(a), 0, np.cos(a)]) * .24 * sd, np.array([np.cos(a), 0, -np.sin(a)]) * sd, h, .44, node="signs")
POST_N = {-6: "great", -4: "blue", -3: "great", -2: "blue", -1: "great", 0: "green", 1: "blue", 2: "great", 3: "blue"}; POST_S = {4: "blue", 3: "great", 2: "blue", -1: "blue"}
def card(w, h, bg, f):
    im = Image.new("RGB", (w * 2, h * 2), bg); d = ImageDraw.Draw(im); T = lambda t, x, y, z, c, b="arialbd.ttf": d.text((x * 2, y * 2), t, font=ImageFont.truetype(FONT + b, int(z * 2)), fill=c, anchor="mm"); f(d, T, lambda *q: [v * 2 for v in q]); return im.resize((w, h), Image.LANCZOS)
def nosmoke():      # photo 17: white, the barred cigarette in a black ring, small print over and under it
    def f(d, T, R): d.ellipse(R(40, 34, 92, 86), outline=(28, 30, 32), width=10); d.rectangle(R(48, 56, 84, 63), fill=(28, 30, 32)); d.line(R(48, 43, 84, 78), fill=(28, 30, 32), width=9); [d.rectangle(R(18, y, 114, y + 3), fill=(120, 122, 124)) for y in (12, 20, 102, 112, 122)]
    return card(132, 148, (232, 232, 228), f)
def great():        # photo 17: a buff card, the leaping fish, the two words
    def f(d, T, R): c = (44, 40, 30); d.polygon(R(30, 78, 46, 52, 76, 34, 92, 22, 88, 40, 104, 62, 96, 78, 84, 64, 60, 66, 44, 84), fill=c); T("GREAT", 67, 112, 31, c); T("NORTHERN", 67, 140, 20, c)
    return card(134, 200, (186, 164, 118), f)
def bluepost():     # photo 17: the blue beer notice, its words over and under a tilted can
    def f(d, T, R): w = (232, 240, 246); T("LOWER CARB", 66, 16, 19, w); T("LOWER CARB", 66, 306, 19, w); [d.line(R(8, y, 124, y), fill=(74, 134, 190), width=3) for y in range(34, 296, 14)]; d.polygon(R(34, 74, 88, 58, 108, 226, 54, 244), fill=(22, 62, 122)); d.polygon(R(35, 82, 89, 66, 91, 82, 37, 98), fill=(206, 214, 222)); T("DRY", 70, 128, 27, w); d.polygon(R(54, 172, 76, 150, 92, 168, 84, 206, 64, 212), fill=w)
    return card(132, 336, (52, 112, 170), f)
def greenpost():    # photo 17: green, a dark panel over two pale marks
    def f(d, T, R): d.rectangle(R(24, 20, 110, 92), fill=(18, 34, 34)); [d.rectangle(R(38, y, 96, y + 5), fill=(170, 186, 180)) for y in (38, 50)]; d.polygon(R(30, 160, 60, 148, 68, 206, 38, 216), fill=(226, 234, 224)); d.polygon(R(76, 150, 100, 158, 92, 212, 70, 204), fill=(196, 216, 190))
    return card(134, 244, (30, 128, 98), f)


# ---------------------------------------------------------------------------------------------------------- the glazed middle
FB, GB, GT, BT, RB = 7.95, 8.98, 11.05, 11.7, 136.2      # foot of the dark edge, foot and top of the glass, top of the dark band over it; the blue wall's own arc (solved from photos 16, 17 and 10)
def middle(k):
    f = 133.3; BY = ST / 6
    for a, b, bars in ((-8.1, 4.25, None), (4.75, 12.45, (11.35, 10.45, 9.7, 9.0, 8.5, 7.9, 7.0, 5.85, 5.1))):
        sw(k, "mr_fascia", a, b, [(f, FB), (f, GB)], "stand"); sw(k, "mr_gfront", a, b, [(f + .05, GB), (f + .05, GT)], "glass", BY); sw(k, "mr_fascia", a, b, [(f, GT), (f, BT)], "stand"); sw(k, "mr_edge", a, b, [(f - .03, BT - .02), (f - .03, BT + .03), (f + .15, BT + .03)], "stand")
        if bars is None: k.add("mr_joint", np.concatenate([beam(P3(t, f + .03, GB), P3(t, f + .03, GT), .028) for t in np.arange(-2 * ST + BY, b - .2, BY)]), node="frames")      # six panes to a bay, hair joints (17)
        else: k.add("mr_joint", np.concatenate([beam(P3(t, f + .02, GB), P3(t, f + .02, GT), .035) for t in bars]), node="frames")
        k.add("mr_white", np.concatenate([beam(P3(t, f + .01, GB), P3(t, f + .01, GT), .05) for t in (a + .03, b - .03)] + [pipe(ar(a, b, f + .01, y), .024, 4) for y in (GB, GT)]), node="frames"); rw(k, "mr_fascia", a, f, 134.7, FB, BT, "stand"); rw(k, "mr_fascia", b, f, 134.7, FB, BT, "stand")
    sw(k, "mr_black", 4.2, 4.8, [(134.6, FB), (134.6, BT)], "stand", 1)                                        # the dark slot and the small hanging balcony before it
    slab(k, 3.5, 5.65, 131.95, f, 7.5, 7.6, "mr_black", "mr_black", "mr_grey"); sw(k, "mr_dark", 3.5, 5.65, [(132.02, 7.6), (132.02, 8.35)], "stand", 1); [rw(k, "mr_dark", t, 132.02, f, 7.6, 8.35, "stand") for t in (3.52, 5.63)]; rail(k, [P3(3.5, f, 7.6), *ar(3.5, 5.65, 131.97, 7.6), P3(5.65, f, 7.6)], .98, None, 1.2, "mr_steel", mids=(.5,))
    # De Silva Hebron's box at the north end of the strip: its balcony runs on from the boxes
    sw(k, "mr_gfront", -12.45, -8.1, [(134.66, UP_), (134.66, 10.75)], "glass"); sw(k, "mr_fascia", -12.45, -8.1, [(134.6, 10.75), (134.6, BT)], "stand"); k.add("mr_white", np.concatenate([beam(P3(t, 134.6, UP_), P3(t, 134.6, 10.75), .05) for t in np.linspace(-12.4, -8.4, 8)] + [pipe(ar(-12.45, -8.4, 134.6, 10.75), .03, 4)]), node="frames")
    sw(k, "mr_ceil", -12.45, 12.45, [(f - .02, 7.92), (139.6, 7.92)], "stand"); sw(k, "mr_slab", -12.45, 12.45, [(f - .02, FB), (f + .3, FB)], "stand"); sw(k, "mr_black", -8.1, 12.45, [(f, BT), (139.6, BT)], "stand"); sw(k, "mr_black", -12.45, -8.1, [(134.6, BT), (139.6, BT)], "stand")
    # over it: the room with its window, the open terrace with its dark back wall, the blue wall with the ground's name between the roof beams
    roof = lambda R: CY(R) - .10; g = 133.6
    sw(k, "mr_fascia", 8.6, 12.4, [(g, BT), (g, 12.5)], "stand"); sw(k, "mr_fascia", 8.6, 12.4, [(g, 13.95), (g, roof(g))], "stand"); sw(k, "mr_gfront", 8.6, 12.4, [(g + .06, 12.5), (g + .06, 13.95)], "glass"); k.add("mr_white", np.concatenate([beam(P3(t, g, 12.5), P3(t, g, 13.95), .07) for t in (8.63, 11.2, 12.37)] + [pipe(ar(8.6, 12.4, g, y), .035, 4) for y in (12.5, 13.95)]), node="frames")
    for t in (8.6, 12.4): openwall(k, "mr_fascia", P(t, g), P(t, 139.6), [(0, BT), (6, BT), (6, roof(139.6)), (0, roof(g))], (), None, node="stand")
    rail(k, ar(4.3, 8.55, 133.5, BT), 1.0, None, 1.6, "mr_steel", mids=(.35, .68)); sw(k, "mr_deckedge", ST, 8.6, [(RB, BT), (RB, roof(RB))], "stand"); sm = 13.93
    for a, b in ((-8.05, -ST), (0, ST)): sw(k, "mr_navylo", a, b, [(RB, BT), (RB, sm)], "stand"); sw(k, "mr_navy", a, b, [(RB, sm), (RB, roof(RB))], "stand")
    for i in (-2, -1, 0, 1): t = ST * i + (.1 if i == -2 else 0); a = np.radians(t); k.add("mr_navy", box(P3(t, RB - .06, (BT + roof(RB)) / 2), np.array([np.cos(a), 0, -np.sin(a)]) * .12, UP * (roof(RB) - BT) / 2, np.array([np.sin(a), 0, np.cos(a)]) * .16), node="stand")
    im = Image.new("RGB", (1020, 288), (21, 46, 88)); h = 288 / (roof(RB) - BT); d = ImageDraw.Draw(im); d.rectangle([0, int((roof(RB) - sm) * h), 1020, 288], fill=(45, 74, 118)); b = tio(int(1.46 * h), stadium="Stadium"); b = b.resize((int(1020 * 3.33 / ST), int(1.46 * h)), Image.LANCZOS); im.paste(b, (int(1020 * .10 / ST), int((roof(RB) - 14.24) * h)), b); arcsign(k, "mr_s_tiostad", im, (0, -ST), RB, BT, roof(RB))
    k.add("mr_white", box(P3(-7.45, RB - .02, 13.85), np.array([1, 0, 0]) * .02, UP * .25, np.array([np.sin(np.radians(-7.45)), 0, np.cos(np.radians(-7.45))]) * .6), node="frames"); k.add("mr_glassdark", box(P3(-7.45, RB - .05, 13.85), np.array([1, 0, 0]) * .02, UP * .19, np.array([np.sin(np.radians(-7.45)), 0, np.cos(np.radians(-7.45))]) * .54), node="frames")      # its one small window (G, 16, 17)
    c = P3(-8.15, RB + .1, 0); k.add("mr_cream", tube(c + UP * BT, c + UP * roof(RB), .33, n=12), node="stand"); openwall(k, "mr_cream", P(-8.2, RB + .3), P(-8.2, 139.6), [(0, BT), (3.1, BT), (3.1, roof(139.6)), (0, roof(RB))], (), None, node="stand")
    concourse(k)
def concourse(k):
    """Behind the last row (photos 16 and 17): dark concrete ceiling on beams from column to column, pipes and tube lights under it; the block walls of the rooms each side with
    their doors and signs, the boarded wall with its double door before the stair between them."""
    y = 7.92; W = 138.2; hw = lambda t: (np.sin(np.radians(t)), 0, np.cos(np.radians(t)))
    for i in range(-3, 4):
        a, b = P3(ST * i, 134.6, y - .18), P3(ST * i, 141.0 if abs(i) < 2 else W, y - .18); k.add("mr_ceil", beam(a, b, .32, .36), node="stand")
    for R, r, m in ((134.35, .05, "mr_brown"), (136.3, .035, "mr_brown"), (137.3, .06, "mr_brown")): k.add(m, pipe(ar(-12.3, 12.3, R, y - .5 - r, ST / 2), r, 5), node="stand")
    for t, R in ((-3.0, 136.0), (-1.1, 137.2), (1.6, 136.0), (2.9, 137.2), (-6.3, 136.4), (6.4, 136.4)): k.add("mr_white", box(P3(t, R, y - .42), np.array(hw(t)) * .62, UP * .035, np.array([1, 0, 0]) * .07), node="stand")
    sw(k, "mr_ceil", -4.7, 5.6, [(139.6, 7.92), (141.05, 7.92)], "stand"); sw(k, "mr_dark", -4.7, 5.6, [(141.0, 7.6), (141.0, 7.92)], "stand")
    for a, b in ((-12.45, -4.7), (5.6, 12.45)): sw(k, "mr_cwall", a, b, [(W, CON), (W, y)], "stand"); sw(k, "mr_cwall", a, b, [(139.6, CON), (139.6, y)], "stand"); [rw(k, "mr_cwall", t, W, 141.0 if abs(t) < 6 else 139.6, CON, y, "stand") for t in (a, b)]
    def panel(m, a, b, y0, y1, R=W, o=.03): sw(k, m, a, b, [(R - o, y0), (R - o, y1)], "stand", max(.2, b - a))
    for m, a, b, R in (("mr_ply", -4.7, 1.02, 141.0), ("mr_ply", 2.75, 3.7, 141.0)): panel(m, a, b, CON, 7.6, R, 0)
    panel("mr_dark", 3.7, 5.6, CON, y, 141.0, 0); panel("mr_dark", 1.02, 2.75, CON, 7.5, 141.0, -.25); fr = [beam(P3(t, 140.98, CON), P3(t, 140.98, 7.5), .10) for t in (1.05, 1.9, 2.72)] + [beam(P3(1.02, 140.98, 7.5), P3(2.75, 140.98, 7.5), .10)]; k.add("mr_white", np.concatenate(fr), node="frames")
    k.add("mr_white", np.concatenate([beam(P3(t, 140.98, CON), P3(t, 140.98, 7.45), .09) for t in (-2.95, -1.95)] + [beam(P3(-2.95, 140.98, 7.45), P3(-1.95, 140.98, 7.45), .09)]), node="frames")
    panel("mr_dark", 4.75, 5.55, 6.55, 7.45); panel("mr_white", 4.6, 5.6, 6.2, 6.5, W, .25)      # the dark hatch and its white counter by the south wall's end
    for t, m in ((-8.75, "mr_dark"), (-11.6, "mr_dark"), (11.9, "mr_door"), (10.45, "mr_door"), (6.72, "mr_dark")): panel(m, t - .21, t + .21, CON, 7.25); k.add("mr_grey", np.concatenate([beam(P3(q, W - .03, CON), P3(q, W - .03, 7.28), .06) for q in (t - .22, t + .22)] + [beam(P3(t - .22, W - .03, 7.28), P3(t + .22, W - .03, 7.28), .06)]), node="frames")
    im = Image.new("RGB", (150, 64), (232, 234, 234)); d = ImageDraw.Draw(im); [(d.ellipse([x - 7, 8, x + 7, 22], fill=(24, 30, 40)), d.polygon([(x - 10, 26), (x + 10, 26), (x + 6, 56), (x - 6, 56)], fill=(24, 30, 40))) for x in (28, 74, 122)]
    for t in (-7.35, 11.1): signed(k, "mr_s_wc", im, t, W - .02, 7.05, .36)
    signed(k, "mr_s_entry", ad(150, 90, (236, 236, 230), [("ENTRY", .5, .56, .34, (168, 34, 34), "arialbd.ttf")]), -8.75, W - .02, 7.55, .42)
    signed(k, "mr_s_exit", ad(120, 60, (24, 132, 74), [("EXIT", .5, .5, .55, (240, 246, 242), "arialbd.ttf")]), -.55, 135.6, 7.3, .2)


def hebron(w, h, bg):
    """De Silva Hebron's board (photo 17): a gold D whose tail runs into an A, the two lines beside it."""
    S = 4; g = (228, 196, 84); im = Image.new("RGB", (w * S, h * S), bg); d = ImageDraw.Draw(im); H = h * S; X = lambda v: int(H * v); L = int(H * .055)
    d.arc([X(.02), X(.14), X(.66), X(.84)], 250, 82, fill=g, width=L); d.line([(X(.38), X(.20)), (X(.30), X(.86))], fill=g, width=L); d.line([(X(.46), X(.84)), (X(.80), X(.24)), (X(.86), X(.84))], fill=g, width=L, joint="curve"); d.line([(X(.60), X(.62)), (X(.90), X(.62))], fill=g, width=L // 2)
    f = lambda t, n, y, s, b: d.text((X(b), X(y)), t, font=ImageFont.truetype(FONT + n, int(H * s)), fill=(240, 226, 150), anchor="lm"); f("De Silva Hebron", "calibrib.ttf", .38, min(.58, .105 * w / h), .57 + .10 * w / h); f("Barristers & Solicitors", "calibri.ttf", .74, min(.33, .062 * w / h), .67 + .10 * w / h); return im.resize((w, h), Image.LANCZOS)
def spaced(t, col, edge, font, px):
    """The stand's name as photo 17 shows it: tall serif capitals set apart, each with a paler edge."""
    f = ImageFont.truetype(FONT + font, px); e = px // 40; gap = px * .11; x = [e]
    for c in t: x.append(x[-1] + f.getlength(c) * (1. if c != " " else .9) + gap)
    b = f.getbbox("MD"); im = Image.new("RGBA", (int(x[-1] - gap) + e, b[3] - b[1] + 2 * e), edge + (0,)); d = ImageDraw.Draw(im); [d.text((u, e - b[1]), c, font=f, fill=col + (255,), stroke_width=e, stroke_fill=edge + (255,)) for u, c in zip(x, t)]; return im
def signs(k):
    w = (244, 246, 248); nv = (18, 58, 120)
    a, b = .80, -4.24; h = 170; im = Image.new("RGB", (int(h * (a - b) * np.pi / 180 * 133.3 / (GB - FB - .06)), h), (78, 71, 66)); t = spaced("MAURICE RIOLI STAND", (236, 116, 92), (250, 172, 150), "timesbd.ttf", 300); g = (GB - FB - .06) / h; t = t.resize((int(4.80 * np.pi / 180 * 133.3 / g), int(.69 / g)), Image.LANCZOS); im.paste(t, ((im.width - t.width) // 2, int(.14 / g)), t); im = im.resize((2048, int(2048 * h / im.width)), Image.LANCZOS)
    arcsign(k, "mr_s_name", im, (a, b), 133.25, FB + .01, GB - .05)      # the name in salmon serifs on its own dark board, bent with the wall and 5 cm clear of it
    signed(k, "mr_s_tio", tio(150), 19.45, 134.6, 11.5, 1.36)
    signed(k, "mr_s_aflnt", ad(640, 110, (236, 238, 238), [("aflnt.com.au", .60, .55, .80, (40, 44, 52), "arial.ttf"), ("AFL", .11, .36, .40, (24, 44, 96), "arialbd.ttf"), ("NORTHERN TERRITORY", .11, .74, .15, (40, 44, 52), "arialbd.ttf")]), 15.12, 134.6, 11.54, 1.55, 8.9)
    # the balcony boards: south, a row of badges then the league's; north, the clubs' and sponsors' long boards
    im = Image.new("RGB", (900, 90), (40, 92, 168)); b = tio(56)
    for i in range(8): im.paste(b, (12 + i * 112, 17), b)
    Rb = 132.6
    def board(name, im, a, b, y=8.2, h=.62): signed(k, name, im, (a + b) / 2, Rb - .02, y, h, 2 * Rb * np.sin(np.radians(abs(b - a) / 2)))
    board("mr_b_tio", im.crop((0, 0, 450, 90)), 18.75, 20.8); board("mr_b_tio2", im.crop((450, 0, 900, 90)), 16.65, 18.7)
    board("mr_b_aflnt", ad(900, 90, (238, 240, 240), [("AFL", .07, .5, .5, (24, 44, 96), "arialbd.ttf"), ("aflnt.com.au", .42, .5, .62, (40, 44, 52), "arial.ttf"), ("f", .76, .5, .62, (40, 80, 160), "arialbd.ttf"), ("X", .85, .5, .55, (20, 20, 22), "arialbd.ttf"), ("O", .94, .5, .55, (200, 60, 110), "arialbd.ttf")]), 12.6, 16.6)
    board("mr_b_hebron", hebron(620, 84, (78, 128, 88)), -10.05, -8.12); board("mr_b_mindil", ad(420, 80, (78, 84, 70), [("Mindil Beach", .5, .5, .5, (196, 214, 70), "arialbd.ttf")]), -11.42, -10.08); board("mr_b_n2", ad(420, 90, (232, 234, 230), [("Clinic", .5, .5, .4, (60, 80, 110), "arial.ttf")]), -13.4, -11.45)
    board("mr_b_n3", ad(360, 90, (92, 158, 176), []), -15.0, -13.45); board("mr_b_caz", ad(640, 90, (230, 236, 238), [("CAZALYS", .30, .42, .46, (40, 58, 74), "timesbd.ttf"), ("PALMERSTON CLUB", .30, .80, .18, (40, 58, 74), "times.ttf"), ("Playing a difference", .74, .5, .26, (40, 58, 74), "ariali.ttf")]), -18.0, -15.05)
    board("mr_b_vsca", ad(560, 90, (206, 228, 234), [("VSCA", .28, .5, .52, (30, 60, 66), "arialbd.ttf"), ("VSCA", .74, .5, .52, (30, 60, 66), "arialbd.ttf")]), -20.8, -18.05)
    P2 = lambda name, im, a, b, y0=10.8, y1=11.97: signed(k, name, im, (a + b) / 2, 134.6, (y0 + y1) / 2, y1 - y0, 2 * 134.6 * np.sin(np.radians(abs(b - a) / 2)))
    P2("mr_p_heb", hebron(520, 122, (18, 84, 34)), -10.4, -8.42, 10.8, 11.9); P2("mr_p_n1", ad(300, 200, (236, 234, 232), [("Palms City", .62, .34, .13, (90, 66, 120), "timesbd.ttf"), ("Resort", .62, .56, .13, (90, 66, 120), "timesbd.ttf")]), -14.5, -12.5)
    P2("mr_p_mindil", ad(320, 200, (16, 66, 54), [("MINDIL BEACH", .5, .44, .22, (196, 206, 196), "times.ttf"), ("CASINO RESORT", .5, .70, .11, (196, 206, 196), "times.ttf")]), -16.55, -14.55); P2("mr_p_caz", ad(320, 200, (232, 234, 234), [("CAZALYS", .5, .42, .28, (30, 34, 40), "timesbd.ttf"), ("PALMERSTON CLUB", .5, .70, .12, (30, 34, 40), "times.ttf")]), -18.65, -16.65)
    P2("mr_p_vsca", ad(320, 200, (232, 236, 234), [("VSCA", .60, .5, .30, (28, 32, 38), "arialbd.ttf"), ("V", .30, .48, .36, (36, 130, 84), "arialbd.ttf")]), -20.7, -18.7)
    k.sign("mr_s_tioback", tio(150), P3(18.9, 138.66, 11.5), tuple(np.array([np.sin(np.radians(18.9)), 0, np.cos(np.radians(18.9))])), 1.25)


# ---------------------------------------------------------------------------------------------------------- the roofs
WY = lambda R: 14.8 - .165 * (R - 125.1); CY = lambda R: 16.9 - .186 * (R - 124.6)
def lamp(k, t, R, y, tilt=35, w=.5, h=.38, d=.24, face="mr_lamp", body="mr_grey", node="floods"):
    a, b = np.radians(t), np.radians(tilt); o = np.array([np.cos(a), 0, -np.sin(a)]); s = np.array([np.sin(a), 0, np.cos(a)]); n = o * np.cos(b) - UP * np.sin(b); u = np.cross(s, n); u = u if u[1] > 0 else -u; c = P3(t, R, y)
    k.add(body, box(c, s * w / 2, u * h / 2, n * d / 2), node=node); f = c + n * (d / 2 + .006); k.add(face, quad(f - s * w * .44 - u * h * .42, f + s * w * .44 - u * h * .42, f + s * w * .44 + u * h * .42, f - s * w * .44 + u * h * .42), node="lamps_roof")
def flood(k, t, R, y, tilt=70, w=.62, h=.46, d=.28):
    """One of the square lamps in threes along the roof's edge (photos 10, 11, 16, 21): flat glass, the housing tapering to its back."""
    a, b = np.radians(t), np.radians(tilt); o = np.array([np.cos(a), 0, -np.sin(a)]); n = o * np.cos(b) - UP * np.sin(b); s = np.array([np.sin(a), 0, np.cos(a)]); u = np.cross(n, s); u = u if u[1] > 0 else -u; c = P3(t, R, y)
    F, B = [[c + n * z + s * i * w * q / 2 + u * j * h * q / 2 for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for z, q in ((d / 2, 1.), (-d / 2, .42))]; g = [quad(B[i], B[(i + 1) % 4], F[(i + 1) % 4], F[i]) for i in range(4)] + [quad(*B[::-1]), quad(*F)]
    out = [T if np.cross(T[0][1] - T[0][0], T[0][2] - T[0][0]) @ (T.reshape(-1, 3).mean(0) - c) > 0 else T[:, ::-1] for T in g]; k.add("mr_bracket", np.concatenate(out), node="floods"); f = c + n * (d / 2 + .006); T = quad(*[f + s * i * w * .45 + u * j * h * .44 for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]); k.add("mr_lamp", T if np.cross(T[0][1] - T[0][0], T[0][2] - T[0][0]) @ n > 0 else T[:, ::-1], node="lamps_roof")
def spot(k, t, R, y, tilt=38, r=.29):
    """The three round lamps at the roof's south end (photo 11): a shallow bowl and its glass."""
    a, b = np.radians(t), np.radians(tilt); o = np.array([np.cos(a), 0, -np.sin(a)]); n = o * np.cos(b) - UP * np.sin(b); s = np.array([np.sin(a), 0, np.cos(a)]); u = np.cross(n, s); c = P3(t, R, y)
    k.add("mr_grey", np.concatenate([tube(c - n * .16, c + n * .08, .10, r, 10), tube(c + n * .08, c + n * .12, r, n=10)]), node="floods"); e = c + n * .125; q = [e + (s * np.cos(v) + u * np.sin(v)) * r * .92 for v in np.linspace(0, 2 * np.pi, 11)[:-1]]; T = fan(q); k.add("mr_lamp", T if np.cross(T[0][1] - T[0][0], T[0][2] - T[0][0]) @ n > 0 else T[:, ::-1], node="lamps_roof")
def hung(k, t, R, y, tilt=25, w=.5, h=.6, d=.92):
    """The black speaker under a roof beam's tip: long towards the field, that end lower, in a silver yoke (measured in photos 10, 11, 16 and 21)."""
    lamp(k, t, R, y, tilt, w, h, d, "mr_dark", "mr_black"); a, b = np.radians(t), np.radians(tilt); o = np.array([np.cos(a), 0, -np.sin(a)]); s = np.array([np.sin(a), 0, np.cos(a)]); n = o * np.cos(b) - UP * np.sin(b); u = np.cross(s, n); u = u if u[1] > 0 else -u; c = P3(t, R, y); top = c + UP * (h / 2 + .24); H = h / 2 + .01; D = d / 2; g = [box(top + UP * .04, s * .13, UP * .09, o * .13)]
    for e in (-1, 1): p = c + s * e * (w / 2 + .03); g += [beam(p + n * (D + .02) + u * H, p + n * (D + .02) - u * (H + .08), .055), beam(p + n * D - u * H, p - n * D - u * H, .03), beam(p - n * D - u * H, p - n * D + u * H, .03), beam(p + n * D + u * H, top + s * e * .1, .03), beam(p - n * D + u * H, top + s * e * .1, .03)]
    k.add("mr_galv", np.concatenate(g + [beam(c + n * (D + .02) - u * H - s * (w / 2 + .03), c + n * (D + .02) - u * H + s * (w / 2 + .03), .035)]), node="floods")
def roofs(k):
    def frame(t, Ra, Rb, f, foot=True):
        top = lambda R: f(R) - .32; a = np.radians(t); s = np.array([np.sin(a), 0, np.cos(a)]); up = np.cross(s, P3(t, Rb, top(Rb)) - P3(t, Ra, top(Ra)))
        e = Ra - .5 if Ra > 125 else Ra - .2; q = [P3(t, e, f(e) - .29), P3(t, e - .5, f(e - .5) - .70), P3(t, e - .5, f(e - .5) - .82), P3(t, e, f(e) - .82)]; w_ = s * .08      # the beam's end past the roof's edge: its foot runs straight on, its top slopes down to it (photos 10, 11, 16)
        k.add("mr_steel", np.concatenate([quad(*[v + w_ for v in q]), quad(*[v - w_ for v in q[::-1]]), *[quad(q[i] - w_, q[i] + w_, q[(i + 1) % 4] + w_, q[(i + 1) % 4] - w_) for i in range(3)]]), node="frames_roof")
        g = [beam(P3(t, Ra, top(Ra) - .22), P3(t, Rb, top(Rb) - .27), .16, .5, up), beam(P3(t, Ra, top(Ra) - .48), P3(t, Rb, top(Rb) - .54), .30, .05, up)]; k.add("mr_steel", np.concatenate(g), node="frames_roof")
    def sheet(a, b, Ra, Rb, f, m):
        sw(k, m, a, b, [(Ra, f(Ra)), (Rb, f(Rb))], "roof"); sw(k, "mr_under", a, b, [(Ra + .05, f(Ra) - .12), (Rb, f(Rb) - .12)], "roof"); sw(k, "mr_edge", a, b, [(Ra - .02, f(Ra) + .06), (Ra - .02, f(Ra) + .1), (Ra + .12, f(Ra) + .1), (Ra + .14, f(Ra))], "roof"); sw(k, "mr_edge", a, b, [(Ra - .03, f(Ra) - .52), (Ra - .03, f(Ra) - .47)], "roof"); sw(k, "mr_steel", a, b, [(Ra - .01, f(Ra) - .52), (Ra - .01, f(Ra) + .07)], "roof")      # a dark channel, a thin grey line along its top and its foot (10, 11, 16, 21)
        for t in (a, b): k.add("mr_steel", quad(P3(t, Ra, f(Ra) - .3), P3(t, Rb, f(Rb) - .3), P3(t, Rb, f(Rb) + .02), P3(t, Ra, f(Ra) + .02)), node="roof"); k.add("mr_edge", quad(P3(t, Ra, f(Ra) + .02), P3(t, Rb, f(Rb) + .02), P3(t, Rb, f(Rb) + .08), P3(t, Ra, f(Ra) + .08)), node="roof")
        for R in np.arange(Ra + .9, Rb - .3, 1.24):
            q = np.linspace(a, b, max(2, int(round((b - a) / (ST / 2))) + 1)); k.add("mr_steel", np.concatenate([beam(P3(t, R, f(R) - .24), P3(e, R, f(R) - .24), .07, .22) for t, e in zip(q[:-1], q[1:])]), node="frames_roof")
        q = np.linspace(a, b, int(round((b - a) / (ST / 4))) + 1); k.add("mr_steel", np.concatenate([beam(P3(t, Ra + .35, f(Ra) - 1.0), P3(e, Ra + .35, f(Ra) - 1.0), .06) for t, e in zip(q[:-1], q[1:])] + [beam(P3(t if i % 2 else e, Ra + .35, f(Ra) - 1.0), P3(e if i % 2 else t, Ra + .9, f(Ra) - .3), .045) for i, (t, e) in enumerate(zip(q[:-1], q[1:]))]), node="frames_roof")
    for sd in (-1, 1):
        a, b = sorted((sd * 12.27, sd * 32.95)); sheet(a, b, 125.1, 140.8, WY, "mr_roofw")
        for i in range(3, 9):
            t = sd * min(ST * i + (.12 if i == 3 else 0), 32.6); frame(t, 125.6, 140.6, WY); y = WY(138.5) - .85
            k.add("mr_steel", np.concatenate([tube(P3(t, 138.5, UP_), P3(t, 138.5, y), .11, n=8), tube(P3(t, 138.4, y - .1), P3(t, 134.35, UP_ + .1), .085, n=8), tube(P3(t, 134.35, UP_ + .1), P3(t, 130.6, WY(130.6) - .85), .11, n=8), beam(P3(t, 134.6, UP_ + .06), P3(t, 134.1, UP_ + .06), .3, .14)]), node="frames_roof")
            hung(k, t, 125.05, WY(125.05) - 1.5)
            if i in (5, 6): lamp(k, t + .3 * sd, 131.4, WY(131.4) - 1.0, 30, .42, .42, .34, "mr_brown", "mr_cream")      # the small cream speakers by the struts' tops
        for i in (4, 7):      # crossed tubes on the back line
            p, q = [min(ST * j, 32.6) * sd for j in (i, i + 1)]; y = WY(138.5) - .9; k.add("mr_steel", np.concatenate([tube(P3(p, 138.5, UP_ + .2), P3(q, 138.5, y), .06, n=6), tube(P3(q, 138.5, UP_ + .2), P3(p, 138.5, y), .06, n=6)]), node="frames_roof")
        for t in (31.0, 28.05, 25.2, 20.4, 16.3):
            for j in (-1, 0, 1): (spot if sd * t == 31.0 else flood)(k, sd * t + j * .42, 125.15, WY(125.1) + .62); k.add("mr_galv", beam(P3(sd * t + j * .42, 125.25, WY(125.1)), P3(sd * t + j * .42, 125.25, WY(125.1) + .55), .05), node="floods")
        q = ar(a, b, 141.15, WY(140.8) - .12); k.add("mr_gutter", pipe(q, .36, 12), node="roof"); fin(k, [(t, 140.62, 141.62, WY(140.8) - .12) for t in np.arange(a + .4, b, .86)])
        for t in (12.75, 32.35):      # the pale down pipes with their funnels and arms
            c = P3(sd * t, 141.3, 0); k.add("mr_white", np.concatenate([tube(c - UP * .6, c + UP * 11.2, .13, n=10), tube(c + UP * 11.2, c + UP * 11.75, .13, .3, 10), *[beam(P3(sd * t, 141.3, y), P3(sd * t, 139.5, y), .16, .2) for y in (4.95, 8.3)]]), node="roof")
    sheet(-12.3, 12.3, 124.6, 139.75, CY, "mr_roofg")
    for i in range(-3, 4):
        t = min(max(ST * i, -12.15), 12.15); frame(t, 124.8, 139.7, CY); k.add("mr_steel", np.concatenate([tube(P3(t, 133.2, 11.35), P3(t, 128.9, CY(128.9) - .85), .11, n=8)]), node="frames_roof")
        hung(k, t, 124.55, CY(124.55) - 1.5)
    for t in (1.5, 4.55, 7.55, 10.6):
        for sd in (-1, 1):
            for j in (-1, 0, 1): flood(k, sd * t + j * .42, 124.65, CY(124.6) + .62); k.add("mr_galv", beam(P3(sd * t + j * .42, 124.75, CY(124.6)), P3(sd * t + j * .42, 124.75, CY(124.6) + .55), .05), node="floods")
def fin(k, L):
    """The gutter's black brackets: a plate hung from the roof edge and wrapped under the tube."""
    g = []
    for t, a, b, y in L: g += [quad(P3(t, a, y - .1), P3(t, a, y - .62), P3(t, b, y - .05), P3(t, b, y + .22)), beam(P3(t, a - .1, y + .38), P3(t, b, y + .3), .05), beam(P3(t, b, y + .3), P3(t, b, y - .1), .05)]
    k.add("mr_bracket", np.concatenate(g), node="roof")


# ---------------------------------------------------------------------------------------------------------- the steel stairs behind each wing
def flight(k, L, a, b, w, y0, y1, rails=(1, 1), rise=.185):
    """Open steel treads between two dark stringers from plan point a (its foot) to b, both in the stair's own (out, along) metres."""
    a, b = np.asarray(a, float), np.asarray(b, float); n = int(round((y1 - y0) / rise)); d = (b - a) / np.hypot(*(b - a)); s = np.array([-d[1], d[0]]) * w / 2; V = lambda p, y: L(p[0], p[1], y); g = []; e = []
    for i in range(1, n): p, q, y = a + (b - a) * (i - 1) / (n - 1), a + (b - a) * i / (n - 1), y0 + (y1 - y0) * i / n; g.append(np.concatenate([quad(V(p - s, y), V(p + s, y), V(q + s, y), V(q - s, y)), quad(V(p - s, y - .05), V(p + s, y - .05), V(p + s, y), V(p - s, y)), quad(V(p - s, y - .05), V(p + s, y - .05), V(q + s, y - .05), V(q - s, y - .05))])); e.append(quad(V(p - s, y + .004), V(p + s, y + .004), V(p + s + d * .05, y + .004), V(p - s + d * .05, y + .004)))
    k.add("mr_galv", np.concatenate(g), node="stairs"); k.add("mr_flash", np.concatenate(e), node="lines"); c = d * .02
    for sg, r in zip((-1, 1), rails):
        k.add("mr_deckedge", beam(V(a + sg * s, y0 + .02), V(b + sg * s, y1 - .08), .05, .3), node="stairs")
        if r: rail(k, [V(a + sg * s, y0 + .1), V(b + sg * s, y1)], 1.0, .13, 1.6)
def plate(k, L, poly, y, t=.22, m="mr_deckedge", node="stairs"):
    q = np.array(poly, float); W = np.array([L(a, b, 0)[[0, 2]] for a, b in q]); k.floor("mr_galv", Polygon(W), y, node); k.floor(m, Polygon(W), y - t, node)
    for a, b in zip(W, np.roll(W, -1, 0)): k.wall(m, a, b, y - t, y, node)
def stairs(k):
    for sd in (-1, 1):
        for t0 in (16.9, 27.9):
            o = P(sd * t0, 139.5); a = np.radians(sd * t0); r = np.array([-np.cos(a), np.sin(a)]); s = np.array([np.sin(a), np.cos(a)]) * sd; L = lambda u, v, y: np.array([o[0] + r[0] * u + s[0] * v, y, o[1] + r[1] * u + s[1] * v]); M, U = 3.1, 7.0; g = -.35
            arcp = lambda c, R, f, e, n=9: [(c[0] + R * np.cos(x), c[1] + R * np.sin(x)) for x in np.linspace(np.radians(f), np.radians(e), n)]
            # the lower landing, its outer corner round; the wide stair up to it, one flight on to the concourse, one turned towards the middle of the stand
            pm = [(3.0, 2.65), (3.0, -2.6), (5.0, -2.6), *arcp((4.7, -.9), 1.9, -80, -10), (6.6, -.8), (6.6, 2.65)]; plate(k, L, pm, M); flight(k, L, (11.6, 1.0), (6.6, 1.0), 3.3, g, M, rise=.175); rail(k, [L(11.6, 1.0, g + .1), L(6.6, 1.0, M)], .98, None, 1.6, mids=(.5,))
            flight(k, L, (3.0, 1.9), (0.05, 1.9), 1.45, M, CON); flight(k, L, (4.25, -2.6), (4.25, -5.5), 1.4, M, CON); plate(k, L, [(0, -5.5), (0, -6.95), (4.95, -6.95), (4.95, -5.5)], CON)
            rail(k, [L(3.05, 1.1, M), L(3.05, -2.55, M), L(3.5, -2.55, M)]); rail(k, [L(5.0, -2.55, M), *[L(*q, M) for q in arcp((4.7, -.9), 1.88, -80, -10)], L(6.55, -.7, M)]); rail(k, [L(6.55, 2.6, M), L(3.0, 2.6, M)]); rail(k, [L(.0, -6.9, CON), L(4.9, -6.9, CON), L(4.9, -5.5, CON)]); rail(k, [L(0, -5.55, CON), L(3.55, -5.55, CON)])
            # the round upper landing: up to it from the concourse, on from it to the top deck
            flight(k, L, (.15, 0), (2.85, 0), 1.3, CON, U); pu = arcp((4.6, 0), 2.0, 0, 360, 25)[:-1]; plate(k, L, pu, U, .25); flight(k, L, (3.6, -1.75), (3.6, -4.75), 1.35, U, UP_); plate(k, L, [(0, -4.75), (0, -6.1), (4.3, -6.1), (4.3, -4.75)], UP_)
            rail(k, [L(*q, U) for q in arcp((4.6, 0), 1.96, -74, 158, 20)]); rail(k, [L(0, -6.05, UP_), L(4.25, -6.05, UP_), L(4.25, -4.75, UP_)]); rail(k, [L(0, -4.8, UP_), L(2.9, -4.8, UP_)])
            for u, v, y in ((4.6, -1.75, U - .2), (4.6, 1.75, U - .2), (6.2, 0.2, M - .2), (4.0, -6.2, UP_ - .2)): k.add("mr_steel", tube(L(u, v, -.6), L(u, v, y), .085, n=8), node="stairs")
            for y0, y1 in ((-.2, M - .3), (M + .2, U - .4)): k.add("mr_steel", np.concatenate([tube(L(4.6, -1.7, y0), L(4.6, 1.7, y1), .02, n=4), tube(L(4.6, 1.7, y0), L(4.6, -1.7, y1), .02, n=4)]), node="stairs")


def build(k, S):
    k.node = "stand"; S.places = []; rows(k, S); cuts(k); decks(k); middle(k); signs(k); roofs(k); stairs(k)
    f = os.path.join(HERE, "seat_colours.txt"); L = [l.strip() for l in open(f)] if os.path.exists(f) else None; n = {}; ix = {"B": "seat_mr_blue", "O": "seat_mr_orange", "P": "seat_mr_purple"}
    Q_ = sorted(S.places, key=lambda q: (q[0], q[1])); run = 0
    for m, (i, t, r, y) in enumerate(Q_):
        j = n.get(i, 0); n[i] = j + 1; c = ix[L[i][j]] if L else "seat_mr_blue"; q = P(t, r); S.one(S.s, c, q, y, back(t)); near = lambda a, b: 0 <= a and b < len(Q_) and Q_[a][0] == Q_[b][0] and (Q_[b][1] - Q_[a][1]) * np.pi / 180 * r < .6
        run = run + 1 if near(m - 1, m) else 0      # a leg stands under every second pair of neighbours; an odd chair at the end shares the pair before it
        if run % 2 == 0: e = Q_[m] if near(m, m + 1) or not near(m - 1, m) else Q_[m - 1]; S.one(S.l, "mr_strap", P(e[1], r), y, back(e[1]))
