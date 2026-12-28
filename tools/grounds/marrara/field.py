"""Round the field (September 2025 photos 07 to 21; every board placed from two photos at once, plans off the satellite picture): the mesh fence with its gates, drain and banners,
the clear dugouts, the boards on posts, the scoreboard on its red legs, the big screen, the eastern building, the five white lattice towers, the nets, the sheds, the two street gates and the palisade."""
from parts import *
from stand import rail, tio, ad
from longcentre import shed, glaze
B, R_, I = "arialbd.ttf", "arial.ttf", "arialbi.ttf"; W = (240, 242, 244); NAVY = (30, 34, 108)
def V(p, y): return np.array([p[0], y, p[1]])

GATES = ((-128.0, -124.4), (124.4, 128.0), (-56.5, -53.5), (178.6, 180.6))      # by bearing: both ends of the stand, the north-east drive, the race
def fence(k):
    g = []; cuts = sorted((a % 360, b % 360) for a, b in GATES)
    for (_, a), (b, _) in zip(cuts, cuts[1:] + [(cuts[0][0] + 360, 0)]):      # the runs of fence between one gate and the next
        n = max(2, round((b - a) / 2.0)); T = np.linspace(a, b, n + 1); g += [tube(V(E(t, 0.0), -.7), V(E(t, 0.0), 1.08), .03, n=5) for t in T]; ring = [V(E(t, 0.0), 1.08) for t in np.linspace(a, b, 2 * n + 1)]
        k.add("mr_galv", pipe(ring, .03, n=6), node="rails"); k.add("mr_galv", pipe([p - UP * 1.0 for p in ring], .018, n=4), node="rails"); k.mesh(ring, -1.0, 0.0)
    k.add("mr_galv", np.concatenate(g), node="rails")
    def gate(a, b, w=1.0):      # a mesh gate: its own bent frame a hand's width outside the line of the fence
        p, q = E(a, 0.0), E(b, 0.0); m = (p + q) / 2
        for u, v in ((p, m - (q - p) * .01), (m + (q - p) * .01, q)):
            d = (v - u) * .06; k.add("mr_galv", pipe([V(u, .06), V(u, .98), V(u + d, 1.12), V(v - d, 1.12), V(v, .98), V(v, .06), V(u, .06)], .028, n=6), node="rails")
            L_ = np.hypot(*(v - u)); X = [0, .06 * L_, .94 * L_, L_]; Y = [.97, 1.11, 1.11, .97]; z = k.size["mr_mesh"]      # the mesh, cut to the frame's bent corners
            for i in range(3): s, e = X[i], X[i + 1]; g_ = lambda x, y: V(u + (v - u) * x / L_, y); k.add("mr_mesh", quad(g_(s, .08), g_(e, .08), g_(e, Y[i + 1]), g_(s, Y[i])), np.array([[[s, .08], [e, .08], [e, Y[i + 1]]], [[s, .08], [e, Y[i + 1]], [s, Y[i]]]]) / z, "mesh")
        for u in (p, q): k.add("mr_galv", tube(V(u, -.7), V(u, 1.22), .045, n=8), node="rails")
    for a, b in GATES: gate(a, b)
    S = np.arange(0, 361, 1.0); f = lambda s, d: E(s, d)
    k.sweep("mr_drain", f, S, [(-.55, .118), (-.17, .124)], "stand"); k.sweep("mr_kerb", f, S, [(-.17, -.02), (-.17, .145), (.30, .145), (.30, -.6)], "stand"); k.sweep("mr_kerb", f, S, [(-.62, -.02), (-.62, .128), (-.55, .128), (-.55, -.02)], "stand")      # over the match's own grass, which runs on to the fence at .1 (GroundModels.UNDER_TURF)
def banner(k, name, im, a, b, h=.92, y=.10):
    """A cloth on the fence, following its curve, its words read from the field."""
    t = np.linspace(a, b, max(2, int(abs(b - a) / 1.2) + 1)); P_ = np.array([E(x, -.05) for x in t]); L = np.r_[0, np.cumsum(np.hypot(*np.diff(P_, axis=0).T))]; L /= L[-1]
    if name not in k.size: k.size[name] = 1.0; k.paint(name, tex=png(im if im.width <= 1024 else im.resize((1024, im.height), Image.LANCZOS)), rough=.8)
    for p, q, u, v in zip(P_[:-1], P_[1:], L[:-1], L[1:]): k.add(name, quad(V(p, y), V(q, y), V(q, y + h), V(p, y + h)), np.array([[[u, 1], [v, 1], [v, 0]], [[u, 1], [v, 0], [u, 0]]]), "signs")
def tiles(n, px=60, bg=(44, 104, 176)):
    im = Image.new("RGB", (int(px * 1.8) * n, px), bg); b = tio(int(px * .72))
    for i in range(n): im.paste(b, (int(px * 1.8) * i + int(px * .44), int(px * .14)), b); ImageDraw.Draw(im).line([(int(px * 1.8) * i, 0), (int(px * 1.8) * i, px)], fill=(214, 220, 228), width=2)
    return im
def banners(k):
    banner(k, "mr_f_tio", tiles(10), -92.7, -81.2); banner(k, "mr_f_tio", None, 82.5, 93.6)
    banner(k, "mr_f_nt", ad(640, 64, (20, 20, 22), [("NT", .06, .5, .72, (214, 40, 44), B), ("NEWS", .20, .5, .66, W, B), ("We're for You", .64, .5, .5, W, I)]), -76.3, -70.2); banner(k, "mr_f_vtg", ad(640, 64, (92, 178, 66), [("VTG", .5, .5, .8, W, B), ("WASTE & RECYCLING", .19, .5, .30, W, B), ("WASTE & RECYCLING", .81, .5, .30, W, B)]), -67.8, -61.5)
    banner(k, "mr_f_or", ad(640, 64, (236, 112, 38), [("Hungry Jack's" if 0 else "\u25CF  \u25CF  \u25CF  \u25CF  \u25CF", .5, .5, .42, (250, 214, 150), B)]), -36.8, -29.9); banner(k, "mr_f_mix", ad(640, 64, (246, 226, 60), [("104.9", .42, .5, .74, (40, 44, 52), B), ("mix", .80, .5, .62, (38, 92, 168), B), ("mix", .15, .5, .62, (38, 92, 168), B)]), -23.7, -16.6)
    im = Image.new("RGB", (1900, 66), NAVY); d = ImageDraw.Draw(im); d.rectangle([0, 0, 640, 66], fill=(44, 38, 92)); d.rectangle([640, 0, 1210, 66], fill=(46, 98, 88)); d.ellipse([24, 10, 70, 56], fill=(232, 122, 60)); f = lambda s, n=B: ImageFont.truetype(FONT + n, s); d.text((370, 33), "northernterritory.com", font=f(36), fill=W, anchor="mm"); d.text((920, 33), "MINDIL BEACH CASINO RESORT", font=f(26, "times.ttf"), fill=(206, 216, 206), anchor="mm")
    for x in (1330, 1560, 1790): d.text((x, 33), "INPEX", font=f(46, I), fill=W, anchor="mm")
    banner(k, "mr_f_long", im, 2.2, 22.4)
    im = Image.new("RGB", (640, 64), (206, 36, 44)); d = ImageDraw.Draw(im)
    for i in range(6): x = 24 + i * 46; d.arc([x, 8, x + 23, 96], 180, 360, fill=(252, 196, 40), width=7); d.arc([x + 23, 8, x + 46, 96], 180, 360, fill=(252, 196, 40), width=7)
    d.text((470, 32), "McDonald's", font=f(40), fill=W, anchor="mm"); banner(k, "mr_f_mcd", im, 27.3, 34.3)
    im = Image.new("RGB", (640, 64), (246, 238, 226)); d = ImageDraw.Draw(im)
    for x, c in ((40, (214, 50, 40)), (110, (240, 142, 40)), (180, (214, 50, 40)), (460, (240, 142, 40)), (530, (214, 50, 40)), (600, (240, 142, 40))): d.ellipse([x - 32, 4, x + 32, 60], fill=c)
    d.rectangle([222, 0, 418, 64], fill=(236, 112, 36)); d.text((320, 32), "100.1", font=f(48), fill=W, anchor="mm"); banner(k, "mr_f_100", im, 40.4, 46.8)
    im = Image.new("RGB", (640, 64), (24, 22, 24)); ImageDraw.Draw(im).polygon([(470, 64), (520, 0), (640, 0), (640, 64)], fill=(236, 112, 38)); ImageDraw.Draw(im).text((240, 32), "Simplicity Funerals NT", font=f(38, R_), fill=W, anchor="mm"); banner(k, "mr_f_simp", im, 49.2, 55.3); banner(k, "mr_f_exp", ad(640, 64, (120, 28, 96), [("EXPRESSIGNS", .5, .5, .68, (244, 210, 60), B)]), 55.45, 61.2)
    im = Image.new("RGB", (1200, 62), (62, 132, 206)); d = ImageDraw.Draw(im)
    for i in range(6): d.text((100 + i * 200, 31), "CARLTON DRY", font=f(24, I), fill=W, anchor="mm"); d.line([(i * 200, 0), (i * 200, 62)], fill=(206, 222, 240), width=2)
    banner(k, "mr_f_dry", im, 65.2, 76.6); im = Image.new("RGB", (640, 96), (138, 26, 34)); d = ImageDraw.Draw(im); d.rectangle([0, 0, 128, 96], fill=(116, 34, 30)); d.line([(10, 14), (36, 74), (62, 16), (92, 16), (118, 88)], fill=(238, 132, 52), width=13, joint="curve"); w = np.random.default_rng(3)      # photos 20 and 21: the orange mark; its one line of small words cannot be read, so it stays strokes
    for x in np.arange(150, 610, 13): x += w.uniform(-2, 2); d.line([(x, 38 - w.integers(0, 8)), (x + w.uniform(-4, 4), 62)], fill=(236, 214, 214), width=6)
    banner(k, "mr_f_vo", im.resize((640, 96)), 110.1, 116.1)


def board(k, name, im, L, R, y0, y1, posts=4, base=-.8):
    """An advertising board on galvanised posts, facing the field: L its left end as read from the field."""
    L, R = np.array(L, float), np.array(R, float); d = (R - L) / np.hypot(*(R - L)); n = np.array([d[1], -d[0]]); n = n if n @ ([0, 1] - (L + R) / 2) > 0 else -n; m = (L + R) / 2; w = np.hypot(*(R - L)); h = y1 - y0
    k.sign(name, im, V(m + n * .06, (y0 + y1) / 2), (d[0], 0, d[1]), h, w, node="boards"); k.add("mr_galv", box(V(m, (y0 + y1) / 2), V(d, 0) * w / 2, UP * h / 2, V(n, 0) * .05), node="boards")
    for s in np.linspace(.04, .96, posts): p = L + (R - L) * s - n * .12; k.add("mr_galv", beam(V(p, base), V(p, y1 - .1), .12, .14), node="boards")
def pic(w, h, bg, items, extra=None): im = ad(w, h, bg, items); extra and extra(ImageDraw.Draw(im), im); return im
def openshed(k):
    """The big shed off the north-eastern bank (photos 08, 09, 18): white sheeting from 4.6 m up, open and dark under it on posts, a white awning along
    the front, its southern bay closed by a blue wall; the roof and plan off the satellite picture."""
    A, B, C, D = (np.array(p) for p in ((87.4, -68.8), (99.4, -38.6), (118.4, -46.0), (107.6, -76.8))); d = (B - A) / np.hypot(*(B - A)); n = np.array([-d[1], d[0]]); n = n if n @ A < 0 else -n; w = np.hypot(*(B - A)); S = A + d * w * .79
    shed(k, [A, D, C, B], 4.6, 8.3, "mr_white", "mr_roofw"); k.floor("mr_dark", Polygon([A, D, C, B]), lambda x, z: np.full(np.shape(x), 4.62), "roof")
    k.wall("mr_white", D, C, -.4, 4.6, "stand"); k.wall("mr_white", B, C, -.4, 4.6, "stand"); k.wall("mr_blue", S, B, -.4, 4.95, "stand"); k.put("mr_blue", quad(V(S + n * .04, -.4), V(B + n * .04, -.4), V(B + n * .04, 4.95), V(S + n * .04, 4.95)), node="stand")
    e = D + (C - D) * .79; k.wall("mr_dark", S, e, -.4, 4.6, "stand"); k.put("mr_dark", quad(V(D - n * -.0 + n * .3, -.4), V(C + n * .3, -.4), V(C + n * .3, 4.6), V(D + n * .3, 4.6)), node="stand")      # the shade inside
    for t in np.linspace(.004, .79, 7): p = A + d * w * t; k.add("mr_steel", beam(V(p, -.4), V(p, 4.6), .16, .16), node="stand")
    for t in np.linspace(0, 1, 5)[1:-1]: p = A + (D - A) * t; k.add("mr_steel", beam(V(p, -.4), V(p, 4.6), .16, .16), node="stand")
    a, b = A + d * w * .02, A + d * w * .50; k.put("mr_roofw", quad(V(a, 6.3), V(b, 6.3), V(b + n * 2.8, 4.75), V(a + n * 2.8, 4.75)), node="roof"); k.wall("mr_flash", a + n * 2.8, b + n * 2.8, 4.6, 4.78, "roof")
    for t in np.linspace(0, 1, 5): p = a + (b - a) * t; k.add("mr_steel", beam(V(p, 4.7), V(p + n * 2.75, 4.7), .07, .09), node="roof")
def lowroof(k, C, eave, ridge, dark, posts, g):
    """A building seen from the ground as a pale hipped roof over a dark open front (photos 19, 20, 21). C: its corners, the side towards the ground first; dark: which sides are open."""
    C = [np.array(p, float) for p in C]; m = sum(C) / 4; O = [m + (p - m) * (1 + .7 / np.hypot(*(p - m))) for p in C]; w = np.hypot(*(C[3] - C[0])) / 2; u = (C[1] - C[0]) / np.hypot(*(C[1] - C[0])); r0, r1 = (C[0] + C[3]) / 2 + u * w * .8, (C[1] + C[2]) / 2 - u * w * .8
    k.put("mr_roofg", quad(V(O[0], eave), V(O[1], eave), V(r1, ridge), V(r0, ridge)), node="roof"); k.put("mr_roofg", quad(V(O[2], eave), V(O[3], eave), V(r0, ridge), V(r1, ridge)), node="roof")
    k.put("mr_roofg", quad(V(O[1], eave), V(O[2], eave), V(r1, ridge), V(r1, ridge)), node="roof"); k.put("mr_roofg", quad(V(O[3], eave), V(O[0], eave), V(r0, ridge), V(r0, ridge)), node="roof")
    for i in range(4):
        a, b = C[i], C[(i + 1) % 4]; k.wall("mr_dark" if i in dark else "mr_sheetgrey", a, b, g, eave, "stand"); k.wall("mr_flash", O[i], O[(i + 1) % 4], eave - .16, eave + .02, "roof")
        if i in dark:
            for t in np.linspace(.01, .99, posts if i == 0 else 4): p = O[i] + (O[(i + 1) % 4] - O[i]) * t; k.add("mr_steel", beam(V(p, g), V(p, eave), .12, .12), node="stand")
def hoardings(k):
    b = lambda *a, **q: board(k, *a, **q)
    b("mr_a_inpex", ad(420, 220, NAVY, [("INPEX", .5, .5, .42, W, I)]), (18.7, -91.4), (24.6, -89.7), 2.4, 5.4, 2); b("mr_a_vocus", ad(660, 210, (36, 44, 92), [("VOCUS", .5, .5, .5, W, B)]), (26.3, -89.0), (34.7, -84.8), 2.5, 5.5)
    b("mr_a_hard", pic(700, 210, (92, 172, 218), [], lambda d, i: (d.rectangle([20, 24, 440, 186], fill=(238, 242, 244)), d.text((36, 70), "Making hard", font=ImageFont.truetype(FONT + B, 58), fill=(40, 98, 156), anchor="lm"), d.text((36, 138), "work pay off.", font=ImageFont.truetype(FONT + B, 58), fill=(40, 98, 156), anchor="lm"), d.rectangle([590, 150, 680, 190], fill=(238, 242, 244)))), (36.3, -83.8), (43.5, -76.7), 2.4, 5.4)
    b("mr_a_dcoh", pic(700, 210, (96, 110, 166), [], lambda d, i: (d.polygon([(0, 210), (0, 120), (420, 210)], fill=(196, 62, 78)), d.polygon([(420, 210), (0, 120), (700, 60), (700, 210)], fill=(52, 58, 118)), d.text((560, 100), "DCOH", font=ImageFont.truetype(FONT + R_, 96), fill=W, anchor="mm"))), (44.4, -75.9), (51.3, -68.5), 2.4, 5.5)
    b("mr_a_intract", pic(700, 210, (36, 34, 36), [("intract", .5, .42, .36, W, I)], lambda d, i: (d.arc([190, 14, 520, 150], 190, 330, fill=(206, 48, 52), width=14), d.text((350, 160), "Paving The Way", font=ImageFont.truetype(FONT + R_, 24), fill=(214, 214, 214), anchor="mm"))), (52.0, -67.9), (59.0, -60.4), 2.5, 5.6)
    b("mr_a_toyota", pic(660, 200, (62, 46, 52), [("BRIDGE TOYOTA", .55, .40, .26, W, B), ("Moving you when others can't", .55, .70, .12, W, R_)], lambda d, i: d.polygon([(0, 0), (110, 0), (60, 100), (110, 200), (0, 200)], fill=(34, 74, 44))), (80.3, -37.8), (81.9, -28.6), 3.9, 7.0)
    b("mr_a_psc", ad(660, 210, (226, 232, 230), [("PSC", .5, .42, .52, (52, 74, 88), "times.ttf"), ("INSURANCE BROKERS", .5, .78, .16, (52, 74, 88), "times.ttf")]), (83.1, -27.0), (84.9, -17.0), 3.9, 7.3)
    b("mr_a_bp", pic(560, 210, (240, 242, 240), [("Castrol", .82, .72, .16, (30, 120, 60), I)], lambda d, i: (d.polygon([(180, 20), (330, 90), (400, 210), (290, 210)], fill=(44, 160, 76)), d.ellipse([430, 36, 490, 96], outline=(44, 160, 76), width=8))), (84.1, -13.6), (84.1, -5.4), 3.9, 7.1)
    b("mr_a_nomore", pic(700, 220, (196, 52, 40), [], lambda d, i: (d.rectangle([300, 0, 700, 220], fill=(38, 32, 34)), d.ellipse([30, 20, 190, 180], outline=W, width=10), d.text((110, 78), "NO", font=ImageFont.truetype(FONT + B, 50), fill=W, anchor="mm"), d.text((110, 122), "MORE", font=ImageFont.truetype(FONT + B, 44), fill=W, anchor="mm"), [d.rounded_rectangle([320 + 74 * j, 44, 380 + 74 * j, 172], 18, fill=c) for j, c in enumerate(((150, 60, 50), (210, 208, 204), (120, 112, 110), (206, 204, 200), (150, 60, 50)))], d.text((500, 22), "NO MORE SILENCE", font=ImageFont.truetype(FONT + B, 30), fill=W, anchor="mm"), d.text((500, 196), "TACKLE FAMILY VIOLENCE", font=ImageFont.truetype(FONT + B, 28), fill=W, anchor="mm"))), (80.5, 40.9), (77.2, 50.3), 3.7, 6.9)
    b("mr_a_lower", pic(700, 220, (112, 176, 222), [("CARLTON", .40, .20, .20, W, B), ("DRY 3.5", .42, .50, .36, W, B), ("LOWER CARB", .42, .83, .24, (30, 72, 150), B)], lambda d, i: (d.rounded_rectangle([600, 20, 670, 200], 16, fill=(236, 196, 120)), d.rounded_rectangle([30, 30, 90, 190], 16, fill=(236, 170, 90)))), (74.2, 54.6), (69.5, 63.9), 3.6, 6.8)
    b("mr_a_mcm", ad(700, 200, (236, 240, 240), [("McMAHON", .5, .42, .44, (32, 84, 100), B), ("SERVICES", .5, .80, .20, (60, 150, 150), B)]), (67.7, 68.2), (60.7, 76.1), 3.5, 6.6)
    b("mr_a_drink", ad(640, 210, (70, 40, 40), [("Don't drink and drive.", .64, .34, .19, (226, 206, 200), R_), ("It's not worth the risk.", .64, .60, .19, (226, 206, 200), R_), ("ROAD", .14, .34, .22, (214, 90, 70), B), ("SAFETY", .14, .60, .16, (226, 206, 200), B)]), (52.5, 85.4), (45.9, 90.8), 3.8, 6.6)
    b("mr_a_elite", pic(700, 220, (34, 36, 38), [("ELITE", .36, .36, .46, W, B), ("PHYSIO", .36, .78, .26, W, B)], lambda d, i: d.line([(520, 180), (580, 100), (560, 60), (640, 40), (600, 110), (660, 170)], fill=(70, 190, 90), width=20)), (44.3, 91.7), (34.6, 95.9), 3.6, 6.8)
    b("mr_a_sitz", pic(700, 220, (240, 242, 242), [("SITZLER", .62, .5, .46, (34, 38, 44), B)], lambda d, i: d.ellipse([36, 50, 156, 170], outline=(34, 38, 44), width=20)), (32.9, 98.1), (22.5, 101.3), 3.5, 6.5); b("mr_a_black", ad(64, 24, (34, 33, 35), []), (19.1, 102.4), (9.4, 104.4), 3.5, 6.5)
    b("mr_a_inter", pic(700, 220, (222, 232, 236), [("INTERSPORT", .54, .36, .34, (36, 74, 140), B), ("LOCALLY OWNED AND OPERATED!", .52, .76, .15, (36, 74, 140), B)], lambda d, i: d.polygon([(30, 50), (54, 50), (60, 110), (44, 110)], fill=(206, 50, 54))), (6.0, 105.2), (-4.8, 105.0), 3.4, 6.7)
    b("mr_a_caz", ad(700, 230, (222, 234, 236), [("CAZALYS", .5, .34, .36, (40, 44, 48), "timesbd.ttf"), ("PALMERSTON CLUB", .5, .66, .18, (40, 44, 48), "times.ttf"), ("Making a Difference", .5, .87, .13, (40, 44, 48), "timesi.ttf")]), (-8.0, 107.3), (-18.6, 105.5), 3.2, 6.3); b("mr_a_black", None, (-21.8, 102.4), (-31.4, 98.8), 3.3, 6.4)


def screens(k):
    # the scoreboard: a steel frame on rust-red X-braced legs, the blue screen, the black strip, the blue name on top
    x0, x1, z0, z1 = 79.3, 82.2, 9.3, 18.1; k.add("mr_galv", bx(x0, x1, 3.6, 10.2, z0, z1), node="boards"); f = x0 - .05
    k.sign("mr_c_top", ad(900, 120, (38, 106, 178), [("TiO", .30, .5, .72, W, B), ("Stadium", .60, .5, .72, W, R_)]), (f, 10.75, (z0 + z1) / 2), (0, 0, 1), 1.15, 8.5, node="boards"); k.add("mr_galv", bx(x0, x0 + .3, 10.15, 11.32, z0 + .2, z1 - .2), node="boards"); k.sign("mr_c_strip", ad(900, 84, (24, 26, 30), [("Larrakia Country - Darwin", .5, .5, .62, W, B)]), (f, 9.72, (z0 + z1) / 2), (0, 0, 1), .85, 8.7, node="boards")
    im = Image.new("RGB", (900, 560), (24, 28, 34)); d = ImageDraw.Draw(im); d.rectangle([30, 24, 870, 536], fill=(38, 122, 196)); b_ = tio(330); im.paste(b_, (450 - b_.width // 2, 115), b_); k.sign("mr_c_tio", im, (f, 6.45, (z0 + z1) / 2), (0, 0, 1), 5.65, 8.7, node="boards", em=.35)
    for z in (z0 + .15, (z0 + z1) / 2, z1 - .15):
        for x in (x0 + .15, x1 - .15): k.add("mr_rust", beam((x, -.6, z), (x, 3.65, z), .24, .24), node="boards")
    for a, b_ in ((z0 + .15, (z0 + z1) / 2), ((z0 + z1) / 2, z1 - .15)): k.add("mr_rust", np.concatenate([beam((x0 + .15, .7, a), (x0 + .15, 3.5, b_), .12, .12), beam((x0 + .15, 3.5, a), (x0 + .15, .7, b_), .12, .12)]), node="boards")
    # the big screen on its frame, dark while no game is on
    L, R = np.array([73.6, -53.6]), np.array([78.6, -42.9]); d = (R - L) / np.hypot(*(R - L)); n = np.array([-d[1], d[0]]); n = n if n @ L < 0 else -n; m = (L + R) / 2; w = np.hypot(*(R - L)); k.add("mr_galv", box(V(m - n * .75, 8.5), V(d, 0) * w / 2, UP * 3.45, V(n, 0) * .7), node="boards")
    k.put("mr_screen2", quad(V(L + n * .02, 5.25), V(R + n * .02, 5.25), V(R + n * .02, 11.85), V(L + n * .02, 11.85)), node="boards"); k.add("mr_roofw", box(V(m - n * .9, 4.75), V(d, 0) * (w / 2 + 1.7), UP * .14, V(n, 0) * 2.6), node="boards")
    for s in (.06, .35, .65, .94):
        for o in (-.1, -1.3): p = L + (R - L) * s + n * o; k.add("mr_steel", beam(V(p, -.3), V(p, 5.1), .28, .28), node="boards")
    for s in np.linspace(-.12, 1.12, 5):
        for o in (1.5, -3.3): p = L + (R - L) * s + n * o; k.add("mr_black", tube(V(p, -.3), V(p, 4.65), .06, n=6), node="boards")
    k.wall("mr_screenmesh", L - d * 1.5 - n * 3.3, R + d * 1.5 - n * 3.3, -.3, 2.2, "boards")
    # the aluminium benches under the insurance board
    for i in range(4): p, q = np.array([82.6 + .7 * i, -26.4]), np.array([84.2 + .7 * i, -17.6]); k.add("mr_galv", beam(V(p, .75 + .4 * i), V(q, .75 + .4 * i), .30, .05), node="boards"); k.add("mr_galv", np.concatenate([beam(V(p + (q - p) * t, -.4), V(p + (q - p) * t, .75 + .4 * i), .06) for t in (.03, .35, .65, .97)]), node="boards")
    # the eastern building: a long low cream block, its servery open to the field, two boards along its roof
    F = [(82.6, -4.2), (82.3, 9.0), (80.2, 31.4)]; Bk = [(89.4, -4.2), (88.6, 20.6), (86.8, 32.8)]; P_ = Polygon([*F, *Bk[::-1]]); y0, y1 = -.4, 4.0; C = np.array(P_.exterior.coords)[:-1]
    for a, b_ in zip(C, np.roll(C, -1, 0)):
        if np.allclose(a, F[1]) or np.allclose(b_, F[1]) and np.allclose(a, F[2]): continue
        front = {tuple(a), tuple(b_)} == {F[0], F[1]}; 
        if front: continue
        k.wall("mr_cream", a, b_, y0, y1, "stand")
    a, b_ = np.array(F[0]), np.array(F[1]); L_ = np.hypot(*(b_ - a)); openwall(k, "mr_cream", a, b_, [(0, y0), (L_, y0), (L_, y1), (0, y1)], [(9.0, 9.9, y0, 1.9, "mr_black", 1, 1)], (-1, 0), .3, "stand", None)
    k.wall("mr_facebrick", (82.2, 5.0), (82.1, 9.0), y0, 3.2, "stand"); k.wall("mr_facebrick", (82.1, 9.0), (81.35, 17.4), y0, 3.2, "stand")
    a, b_ = np.array(F[1]), np.array(F[2]); L_ = np.hypot(*(b_ - a)); openwall(k, "mr_cream", a, b_, [(0, y0), (L_, y0), (L_, y1), (0, y1)], [(9.6, 20.6, 1.5, 3.35, "mr_glassdark", 6, 1)], (-1, 0), .35, "stand", "mr_grey", .06)
    # the four thin poles on its roof behind the Mindil Beach board, white below and a thin rod above (photos 07 and 08, placed and scaled by the board)
    for x, z, h in ((82.2, 21.8, 12.4), (81.9, 25.2, 10.35), (81.6, 28.6, 10.2), (81.0, 31.1, 10.25)): k.add("mr_white", tube((x, y1 + .1, z), (x, 7.0, z), .06, n=6), node="boards"); k.add("mr_grey", tube((x, 7.0, z), (x, h, z), .045, .03, 5), node="boards")
    r = P_.buffer(.55, join_style="mitre"); k.floor("mr_roofw", r, y1 + .22, "roof"); k.floor("mr_terr", r, y1, "roof"); q = np.array(r.exterior.coords); [k.wall("mr_white", u, v, y1 - .05, y1 + .24, "roof") for u, v in zip(q[:-1], q[1:])]
    k.sign("mr_c_golf", ad(900, 160, (224, 206, 176), [("PALMERSTON", .54, .30, .26, (120, 84, 56), B), ("GOLF & COUNTRY CLUB", .54, .66, .26, (120, 84, 56), B)]), (82.2, 2.5, .3), (.02, 0, 1), 1.5, 8.2, node="boards")
    board(k, "mr_a_play", pic(760, 220, (70, 108, 92), [("PLAY ON!", .66, .5, .34, (228, 234, 226), B)], lambda d, i: d.ellipse([60, 40, 200, 180], outline=(228, 234, 226), width=8)), (82.5, -2.6), (82.2, 8.0), 4.35, 7.45, 4, 3.9)
    board(k, "mr_a_mindil", pic(760, 220, (70, 108, 92), [("Escape the everyday,", .30, .36, .16, (228, 234, 226), "timesi.ttf"), ("any day.", .30, .62, .16, (228, 234, 226), "timesi.ttf")], lambda d, i: (d.polygon([(560, 220), (640, 0), (760, 0), (760, 220)], fill=(222, 226, 214)), d.text((690, 150), "MINDIL BEACH", font=ImageFont.truetype(FONT + "times.ttf", 20), fill=(110, 124, 112), anchor="mm"), d.polygon([(690, 40), (712, 110), (668, 110)], fill=(110, 140, 120)))), (81.3, 18.6), (80.25, 30.0), 4.35, 7.45, 4, 3.9)


# name, foot, turn of the square, platform, top of the rack, way the lamps face, rack width, way the blue sheet faces, foot of the INPEX sheet
TOWER = [("NW", -53.7, -78.9, 0, 37.8, 44.4, (.64, .77), 8.4, (1, 1), None), ("NE", 54.0, -75.3, 0, 38.0, 44.0, (-.7, .7), 7.4, (-1, 1), 6.9), ("SE", 54.5, 78.0, 0, 38.1, 43.7, (-.78, -.63), 7.0, (-1, -1), 3.9), ("E", 103.5, -.2, 45, 39.0, 45.5, (-1, 0), 9.0, (-1, 0), None), ("SW", -53.4, 79.05, 0, 37.7, 44.6, (.64, -.77), 8.4, (1, -1), None)]
def tower(k, nm, x, z, ph, yp, yt, face, w, sf, inp):
    """A white square lattice tower: four legs, cross-braced, cables and ladder up its middle, a railed platform, seven rows of lamps in a frame leaning over the field."""
    c = np.array([x, z]); a = np.radians(ph + 90 * np.arange(4)); u = np.stack([np.cos(a), np.sin(a)], 1); r = lambda y: 4.5 - (4.5 - 2.1) * np.clip((y - .3) / (yp - .3), 0, 1); Y_ = np.array([.3, 7.0, 13.2, 19.0, 24.4, 29.4, 33.9, yp]); g = []; q = lambda i, y: V(c + u[i % 4] * r(y), y)
    for i in range(4):
        g.append(tube(q(i, .3) - UP * 1.2, q(i, yp), .13, n=6))
        for a_, b in zip(Y_[:-1], Y_[1:]): g += [beam(q(i, a_), q(i + 1, b), .11), beam(q(i + 1, a_), q(i, b), .11), beam(q(i, b), q(i + 1, b), .12)]
    k.add("mr_white", np.concatenate(g), node="towers"); k.add("mr_grey", np.concatenate([tube(V(c + [.5, .2], .3), V(c + [.5, .2], yp), .16, n=6), beam(V(c - [.5, .3], .3), V(c - [.5, .3], yp), .5, .06), tube(V(c + [-.2, .6], .3), V(c + [-.2, .6], yp), .10, n=5)]), node="towers")
    f = np.array(face, float); f /= np.hypot(*f); s = np.array([-f[1], f[0]]); o = c + f * .8; n = 11; h = yt - yp; tilt = .28; rails = (.93, .69, .45) if nm == "E" else (.94, .70, .46, .22)
    k.add("mr_white", box(V(o, yp + .1), V(s, 0) * (w / 2 + .6), UP * .08, V(f, 0) * 1.3), node="towers"); e = [o + s * sg * (w / 2 + .5) + f * ff * 1.2 for sg, ff in ((-1, -1), (-1, 1), (1, 1), (1, -1), (-1, -1))]; k.add("mr_white", np.concatenate([pipe([V(p, yp + 1.15) for p in e], .03, 4), pipe([V(p, yp + .65) for p in e], .02, 4), *[tube(V(p, yp + .1), V(p, yp + 1.15), .025, n=4) for p in e[:4]]]), node="towers")
    at = lambda i, y: V(o + s * w * ((i + .5) / n - .5) + f * ((y - yp) * tilt - .5), y); g = []; bk = []; L_ = []
    for i in range(0, n + 1): p = o + s * w * (i / n - .5); g.append(beam(V(p - f * .72, yp + .1), V(p + f * (h * tilt - .72), yt - .2), .07 if i not in (3, 8) else .17))
    for q_ in (*rails, .2): y = yp + h * q_; d = f * (h * q_ * tilt - .6); g.append(beam(V(o - s * w / 2 + d, y), V(o + s * w / 2 + d, y), .11))
    k.add("mr_white", np.concatenate(g), node="towers"); v = V(f, -.45); v /= np.linalg.norm(v); rt = V(s, 0); up = np.cross(rt, v); up = up if up[1] > 0 else -up; ring = [(np.cos(t), np.sin(t)) for t in np.radians(np.arange(6) * 60)]
    for i in range(n):
        for q_ in rails:
            for o_ in (.36, -.36):
                p = at(i, yp + h * q_ + o_); F_ = [p + v * .16 + (rt * a_ + up * b) * .25 for a_, b in ring]; K = p - v * .2; L_ += [[F_[0], F_[t], F_[t + 1]] for t in range(1, 5)]; bk += [[F_[t], F_[(t + 1) % 6], K] for t in range(6)]
    k.add("mr_lamp", np.array(L_), node="lamps"); k.add("mr_grey", np.array(bk), node="towers")
    for sg in (-.3, .35): p = o + s * w * sg; k.add("mr_white", tube(V(p, yt - .2), V(p, yt + 2.0), .03, n=4), node="towers")
    # the blue TiO sheet on the face that looks at the field; INPEX under it on the two eastern corners
    sf = np.array(sf, float); i = int(np.argmax([(u[j] + u[(j + 1) % 4]) @ sf for j in range(4)]))
    def sheet(name, im, y0, y1):
        a_, b = u[i], u[(i + 1) % 4]; nn = (a_ + b) / np.hypot(*(a_ + b)); q_ = lambda e_, y: V(c + e_ * r(y) + nn * .16, y); rr = np.cross(-V(nn, 0), UP)[[0, 2]]; lo, hi = (a_, b) if (b - a_) @ rr > 0 else (b, a_)
        if name not in k.size: k.size[name] = 1.0; k.paint(name, tex=png(im), rough=.7)
        k.add(name, quad(q_(lo, y0), q_(hi, y0), q_(hi, y1), q_(lo, y1)), np.array([[[0, 1], [1, 1], [1, 0]], [[0, 1], [1, 0], [0, 0]]], float), "signs"); g = V(nn * .05, 0); k.add("mr_sheetback", quad(q_(hi, y0) - g, q_(lo, y0) - g, q_(lo, y1) - g, q_(hi, y1) - g), node="signs")      # its plain back
    im = Image.new("RGB", (420, 500), (30, 72, 150)); d = ImageDraw.Draw(im); d.rectangle([0, 120, 420, 230], fill=(46, 128, 202)); b = tio(186); im.paste(b, (210 - b.width // 2, 84), b); d.text((210, 372), "Stadium", font=ImageFont.truetype(FONT + B, 96), fill=W, anchor="mm"); sheet("mr_t_tio", im, 13.2, 18.8)
    if inp: sheet("mr_t_inpex", ad(460, 280, NAVY, [("INPEX", .5, .5, .40, W, I)]), inp, inp + 3.0)
    d = f * 1.2; k.add("mr_cream", box(V(c - d * .2, 1.25), V(s, 0) * 1.9, UP * 1.55, V(f, 0) * 1.4), node="towers"); k.add("mr_roofw", box(V(c - d * .2, 2.86), V(s, 0) * 2.05, UP * .06, V(f, 0) * 1.55), node="towers")


def bits(k):
    # the two clear dugouts, their arched covers on white frames, a bench inside each
    for z0, z1 in ((-11.9, -4.9), (9.2, 15.4)):
        x0 = -71.0; o = lambda s, d: (x0 - d, s); pr = [(1.55, .02), (1.62, 1.25), (1.35, 1.85), (.85, 2.12), (.25, 2.2), (-.25, 2.12)]; n = 5; S = np.linspace(z0, z1, n + 1); k.sweep("mr_glassclear", o, S, pr, "glass")
        for s in S: k.add("mr_white", pipe([(x0 - d, y, s) for d, y in pr], .03, 5), node="frames"); k.add("mr_white", tube((x0 + .15, .0, s), (x0 + .15, 2.14, s), .025, n=5), node="frames") if s in (z0, z1) else None
        for s in (z0, z1): q = [(x0 - d, y, s) for d, y in pr] + [(x0 + .25, .02, s)]; k.put("mr_glassclear", fan(q), node="glass")
        for d, y in ((1.55, .05), (1.62, 1.25), (-.25, 2.12)): k.add("mr_white", tube((x0 - d, y, z0), (x0 - d, y, z1), .025, n=5), node="frames")
        k.add("mr_white", bx(x0 - 1.4, x0 - .95, .40, .46, z0 + .1, z1 - .1), node="frames"); k.add("mr_grey", np.concatenate([bx(x0 - 1.25, x0 - 1.1, 0, .4, s - .03, s + .03) for s in np.linspace(z0 + .3, z1 - .3, 4)]), node="frames")
    # the nets on black poles behind each goal
    for x, z, h in ((-11.0, -89.4, 10.7), (1.2, -90.0, 10.5), (13.5, -89.2, 10.3), (.2, 93.8, 10.0), (-11.9, 93.2, 10.5)): k.add("mr_black", tube((x, -.6, z), (x, h, z), .06, n=6), node="frames")
    N_ = [np.array(p) for p in ((-11.0, -89.4), (1.2, -90.0), (13.5, -89.2))]      # the ball net slung between them
    for (a, b), (h0, h1, sag) in zip(zip(N_[:-1], N_[1:]), ((9.3, 7.9, 2.6), (7.8, 7.4, 2.4))):
        t = np.linspace(.03, .98, 13); q = [a + (b - a) * x for x in t]; h = h0 + (h1 - h0) * t - 4 * sag * t * (1 - t); k.add("mr_net", np.concatenate([quad(V(u, .3), V(v, .3), V(v, j), V(u, i)) for u, v, i, j in zip(q[:-1], q[1:], h[:-1], h[1:])]), node="glass"); k.add("mr_black", pipe([V(u, i) for u, i in zip(q, h)], .012, 3), node="frames")
    # the big shade roof by the south-west tower: a white sheet on grey posts over a slab
    q = np.array([(-51.2, 90.9), (-47.4, 85.0), (-36.2, 91.2), (-42.8, 96.3)]); k.floor("mr_roofw", Polygon(q), 4.55, "roof"); k.floor("mr_dark", Polygon(q), 3.75, "roof"); [k.wall("mr_dark", a, b, 3.72, 4.60, "roof") for a, b in zip(q, np.roll(q, -1, 0))]; m = q.mean(0)
    # its front, from photos 20 and 21: a dark edge with pale blue waves standing along the top of it, white sheets hanging under it at the tower's end
    a, b = q[1], q[2]; d = (b - a) / np.hypot(*(b - a)); n = np.array([d[1], -d[0]]); im = Image.new("RGB", (1024, 64), (24, 30, 38)); dr = ImageDraw.Draw(im)
    for i in range(6): x = 20 + i * 172; dr.line([(x + 9 * j, 34 + 17 * np.sin(j * .75) * (1 - j / 18)) for j in range(15)], fill=(120, 176, 194), width=9)
    k.sign("mr_s_wave", im, V((a + b) / 2 + n * .05, 4.78), (d[0], 0, d[1]) if d[0] * (0 - a[1]) - d[1] * (0 - a[0]) < 0 else (-d[0], 0, -d[1]), .62, np.hypot(*(b - a)), node="signs"); k.wall("mr_dark", a, b, 4.5, 5.08, "roof")
    for s0, s1 in ((.75, 4.2), (4.6, 4.95), (5.2, 5.5)): k.wall("mr_white", a + d * s0 - n * .25, a + d * s1 - n * .25, .85, 3.75, "stand")
    for p in q: p = m + (p - m) * .92; k.add("mr_grey", tube(V(p, -.4), V(p, 3.75), .07, n=6), node="frames")
    # the sheds off the north-eastern corner, roofs from the satellite picture
    shed(k, [(39.2, -87.8), (45.8, -93.2), (52.0, -83.0), (44.5, -78.0)], -.4, 4.4, "mr_sheetgrey", "mr_roofw"); shed(k, [(56.2, -68.6), (63.0, -74.4), (65.8, -70.1), (59.6, -64.4)], -.4, 3.4, "mr_cream", "mr_roofg")
    lowroof(k, [(64.2, 93.8), (92.1, 62.6), (111.9, 80.0), (84.0, 111.3)], 2.75, 4.3, (0, 3), 11, -.3); lowroof(k, [(-3.5, 122.3), (-28.6, 125.0), (-27.4, 135.4), (-2.4, 132.6)], 2.3, 3.6, (0, 1), 7, -1.7); lowroof(k, [(55.0, 106.4), (61.4, 98.9), (67.1, 103.6), (60.7, 111.2)], 2.5, 3.5, (0, 3), 4, -.3)
    w = [(85.4, 58.0), (83.3, 65.8), (78.3, 77.5), (65.0, 93.3), (45.0, 104.2)]      # the black shade cloth along the club's yard (the satellite picture; the dark strip under the boards in photos 19 to 21)
    for a, b in zip(w[:-1], w[1:]): k.wall("mr_dark", a, b, -.4, 2.1, "stand")
    openshed(k); shed(k, [(101.0, .3), (97.2, .3), (97.2, 3.6), (101.0, 3.6)], -.4, 3.0, "mr_cream", "mr_roofw")
    shed(k, [(3.0, 121.2), (17.4, 122.4), (16.8, 128.6), (2.4, 127.4)], -.2, 3.0, "mr_sheetgrey", "mr_roofw")
    # the screened wire fence along the back of the eastern bank
    q = [(77.2, -70.6), (86.0, -55.0), (92.0, -36.0), (95.0, -24.0), (96.6, -6.2)]
    for a, b in zip(q[:-1], q[1:]): k.wall("mr_screenmesh", a, b, -.4, 2.0, "stand")
    k.add("mr_steel", np.concatenate([tube(V(LineString(q).interpolate(s).coords[0], -.6), V(LineString(q).interpolate(s).coords[0], 2.05), .035, n=5) for s in np.arange(0, LineString(q).length, 3.2)]), node="rails")


def gatehouse(k, a, b, dpt, title, holes, dark, bullet):
    """A street gate: a block front with its two ways in and the ticket windows set back, the blue band along the top. a, b: its front as read from outside, left to right."""
    a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.hypot(*(b - a)); n = np.array([-d[1], d[0]]); L = np.hypot(*(b - a)); g, h = -.9, 3.2; m = (a + b) / 2; out = n * (1 if bullet else -1)
    c0, c1 = holes[1][0], holes[1][1]; openwall(k, "mr_blockdark", a, b, [(0, g), (L, g), (L, h), (0, h)], [(*holes[0], g, 2.0, None), (c0, c1, g, 2.05, None), (*holes[2], g, 2.0, None)], out, .3, "stand"); q = lambda s, o: a + d * s - out * o
    openwall(k, "mr_blockdark", q(c0, 1.1), q(c1, 1.1), [(0, g), (c1 - c0, g), (c1 - c0, 2.05), (0, 2.05)], [((c1 - c0) * f - .42, (c1 - c0) * f + .42, .35, 1.4, "mr_glassdark", 1, 1) for f in (.22, .5, .78)], out, .08, "stand", "mr_white", .07); [k.wall("mr_blockdark", q(s, 0), q(s, 1.1), g, 2.05, "stand") for s in (c0, c1)]; k.put("mr_terr", quad(V(q(c0, 0), 2.05), V(q(c1, 0), 2.05), V(q(c1, 1.1), 2.05), V(q(c0, 1.1), 2.05)), node="stand")
    for s in (0, L): k.wall("mr_blockdark", q(s, 0), q(s, dpt), g, h, "stand")
    s0, s1 = holes[0][1] + .3, holes[2][0] - .3; openwall(k, "mr_blockdark", q(0, dpt), q(L, dpt), [(0, g), (L, g), (L, h), (0, h)], [(*holes[0], g, 2.4, None), (*holes[2], g, 2.4, None)], -out, .2, "stand"); [k.wall("mr_blockdark", q(s, .3), q(s, dpt), g, h, "stand") for s in (s0 - .28, s1 + .28)]
    k.floor("mr_roofw", Polygon([q(-.1, -.05), q(L + .1, -.05), q(L + .1, dpt + .1), q(-.1, dpt + .1)]), h + .1, "roof")
    for w in (holes[0], holes[2]):      # the shut palisade gate in each way in
        for s in np.arange(w[0] + .08, w[1], .13): k.add("mr_black", beam(V(q(s, .5), g + .05), V(q(s, .5), 1.95), .03), node="rails")
        k.add("mr_black", np.concatenate([beam(V(q(w[0], .5), y), V(q(w[1], .5), y), .05) for y in (g + .15, 1.8)]), node="rails")
    im = Image.new("RGB", (1500, 210), (30, 74, 158)); e = ImageDraw.Draw(im); e.rectangle([0, 60, 1500, 150], fill=(48, 132, 206)); bb = tio(130); f = ImageFont.truetype(FONT + R_, 96); x = 750 - (f.getlength("Welcome to ") + bb.width + f.getlength(" Stadium")) / 2; e.text((x, 105), "Welcome to ", font=f, fill=W, anchor="lm"); x += f.getlength("Welcome to "); im.paste(bb, (int(x), 40), bb); e.text((x + bb.width, 105), " Stadium", font=f, fill=W, anchor="lm")
    r = d if np.cross(np.r_[d[0], 0, d[1]], UP)[[0, 2]] @ out > 0 else -d; mm = m + out * .14; k.sign("mr_g_welcome", im, V(mm, h + .55), V(r, 0), 1.5, L + .1, node="signs"); k.add("mr_navy", box(V(m, h + .55), V(d, 0) * (L / 2 + .05), UP * .76, V(out, 0) * .12), node="stand")
    k.sign("mr_g_" + title[4:7].strip().lower(), words(title, (216, 218, 216), None, B, 60, .1), V(m + out * .04, 2.6), V(r, 0), .52, None, node="signs")
def palisade(k, pts, h=2.1, g=-.9):
    L = LineString(pts); pr = [np.array(L.interpolate(s).coords[0]) for s in np.arange(0, L.length, .145)]; T = []
    for i, p in enumerate(pr): q = pr[min(i + 1, len(pr) - 1)] - pr[max(i - 1, 0)]; q = q / np.hypot(*q) * .014; T += [quad(V(p - q, g), V(p + q, g), V(p + q, h + g + .9), V(p - q, h + g + .9))]
    k.add("mr_black", np.concatenate(T), node="palisade"); C = [np.array(c) for c in L.coords]
    for y in (g + .2, h + g + .6):
        for a, b in zip(C[:-1], C[1:]): k.add("mr_black", beam(V(a, y), V(b, y), .05), node="palisade")
    k.add("mr_black", np.concatenate([beam(V(L.interpolate(s).coords[0], g - .3), V(L.interpolate(s).coords[0], h + g + .9), .07) for s in np.arange(0, L.length + .1, 2.6)]), node="palisade")
def gates(k):
    gatehouse(k, (-103.0, -63.2), (-117.2, -61.4), 7.6, "THE AH MAT GATES", ((2.4, 3.5), (4.2, 9.3), (10.0, 11.2)), True, False); gatehouse(k, (-138.6, 49.2), (-128.8, 59.4), 8.4, "THE BONSON GATES", ((2.4, 3.6), (4.2, 9.7), (10.4, 11.6)), True, True)
    palisade(k, [(-117.4, -57.0), (-127.0, -57.0), (-146.0, -57.5), (-146.8, -36.0), (-149.5, -26.0), (-152.5, -12.0), (-160.0, 2.0), (-171.0, 12.5), (-182.0, 22.0)]); palisade(k, [(-138.8, 48.9), (-142.3, 43.2), (-158.0, 44.5), (-160.5, 47.0), (-182.0, 47.6)]); palisade(k, [(-128.4, 59.6), (-122.5, 63.6)]); palisade(k, [(-103.0, -62.0), (-100.5, -58.8)])
def build(k, S):
    k.node = "stand"; k.P("mr_sheetback", (92, 104, 126), .9); k.P("mr_facebrick", tex=bricks((184, 128, 84), 256, 8, 61), size=1.92, rough=.9); k.P("mr_screen2", tex=np.tile(np.array([[[84, 80, 72], [76, 72, 66]], [[78, 74, 68], [88, 84, 76]]], float), (16, 16, 1)), size=2.0, rough=.5); k.P("mr_screenmesh", tex=boards((40, 42, 42), 128, 8, 91, .05, .8), size=2.5, rough=.95)
    fence(k); banners(k); hoardings(k); screens(k); [tower(k, *t) for t in TOWER]; bits(k); gates(k)
