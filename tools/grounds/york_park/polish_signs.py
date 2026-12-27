"""the paints of polish.py: flat colours, small ribbed sheets, and the signs drawn again from the photos' own shapes"""
import io, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageChops
import polish_lion as LI
def png(a): b = io.BytesIO(); Image.fromarray(a).save(b, "PNG", optimize=True); return b.getvalue()
def ribs(w=256, h=64, n=8, lo=.72):
    """a ribbed sheet, n ribs to the picture's width, a little weather on it"""
    x = np.arange(w) / w * n; s = .5 + .5 * np.cos(2 * math.pi * x); v = lo + (1 - lo) * np.clip(s * 1.5, 0, 1); rng = np.random.default_rng(3); v = v[None] * (1 - .05 * rng.random((h, 1))) ; return (np.repeat(v[..., None], 3, 2) * 255).clip(0, 255).astype("u1")
def speck(n=512, amp=.2, seed=5, dots=0):
    """fine grain with no big soft blotches: worn asphalt with pale stones, or short grass"""
    k = np.fft.fftfreq(n)
    def gaussian_filter(a, s_, mode=None): return np.real(np.fft.ifft2(np.fft.fft2(a) * np.exp(-2 * (np.pi * s_) ** 2 * (k[:, None] ** 2 + k[None] ** 2))))
    rng = np.random.default_rng(seed); f = rng.random((n, n)) - .5; f = .55 * f + 1.6 * gaussian_filter(rng.random((n, n)) - .5, 1.2, mode="wrap") + 1.3 * gaussian_filter(rng.random((n, n)) - .5, 5, mode="wrap") * 3
    v = 1 - amp + amp * f / .5
    if dots: g = gaussian_filter((rng.random((n, n)) > 1 - dots).astype(float), .8, mode="wrap"); v = np.maximum(v, np.clip(g * 7, 0, 1.0) * (g > .06))
    return (np.repeat(v.clip(0, 1)[..., None], 3, 2) * 255).astype("u1")
def grain(n=256, amp=.10, seed=1, spots=0):
    rng = np.random.default_rng(seed); f = np.zeros((n, n))
    for o, a in ((8, .5), (16, .3), (64, .15), (n, .35)):
        g = rng.random((o, o)); im = Image.fromarray((np.tile(g, (3, 3)) * 255).astype("u1")).resize((3 * n, 3 * n), Image.BICUBIC); f += a * (np.asarray(im)[n:2 * n, n:2 * n] / 255. - .5)
    v = 1 - amp + amp * f / .5; return (np.repeat(v.clip(0, 1)[..., None], 3, 2) * 255).astype("u1")
F = "C:/Windows/Fonts/"
RECT = {}      # name: (u0, v0, u1, v1) on the sign sheet
def lion(im, L, x, y, h, crop=None, white=(236, 236, 236), red=(218, 58, 52), back=(44, 47, 50)):
    """a traced lion, h tall, its corner at (x, y); drawn four times up and brought down"""
    w, hh, pa, pr = L; k = h * 4 / hh; t = Image.new("RGBA", (int(w * k) + 1, int(h * 4))); d = ImageDraw.Draw(t)
    for hole, p in pa: d.polygon([(a * k, b * k) for a, b in p], fill=back + (255,) if hole else white + (255,))
    for hole, p in pr: d.polygon([(a * k, b * k) for a, b in p], fill=(white if hole else red) + (255,))
    t = t.resize((t.width // 4, t.height // 4), Image.LANCZOS); t = t.crop(crop) if crop else t; im.paste(t, (int(x), int(y)), t)
def text(im, s, f, x, y, w, h, col, track=0.0, slant=0.0):
    """words set to fill the box (x, y, w, h), letters spaced by track of their height"""
    ft = ImageFont.truetype(F + f, 200); gap = track * 200; W = sum(ft.getlength(c) for c in s) + gap * (len(s) - 1); t = Image.new("L", (int(W) + 40, 300)); d = ImageDraw.Draw(t); q = 10
    for c in s: d.text((q, 20), c, 255, ft); q += ft.getlength(c) + gap
    if slant: t = t.transform((t.width + 60, t.height), Image.AFFINE, (1, slant, -slant * 230, 0, 1, 0), Image.BICUBIC)
    t = t.crop(t.getbbox()).resize((max(1, int(w)), max(1, int(h))), Image.LANCZOS); im.paste(Image.new("RGB", t.size, col), (int(x), int(y)), t)
def sheet():
    S = 1024; im = Image.new("RGB", (S, S), (44, 47, 50)); d = ImageDraw.Draw(im); W_, RED = (236, 236, 236), (218, 58, 52)
    def put(n, x0, y0, x1, y1): RECT[n] = ((x0 + 1.5) / S, (y0 + 1.5) / S, (x1 - 1.5) / S, (y1 - 1.5) / S)
    def words(y, h, k, ink, second=None):
        """lion, name, slash and Stadium: the places are fractions of the sign's height, from the 2022 photo"""
        lion(im, LI.SMALL, .26 * k, y + (.25 if not second else .27) * h, (.68 if not second else .54) * h, white=W_ if ink == W_ else (52, 30, 34), back=(44, 47, 50) if ink == W_ else (222, 226, 222), red=RED if ink == W_ else (120, 34, 38))
        text(im, "UNIVERSITY", "times.ttf", .97 * k, y + .315 * h, 1.33 * k, .15 * h, ink); text(im, "of", "timesbi.ttf", 2.31 * k, y + .31 * h, .17 * k, .17 * h, ink); text(im, "TASMANIA", "times.ttf", .97 * k, y + .53 * h, 1.5 * k, .15 * h, ink, .17)
        d.polygon([(2.56 * k, y + .9 * h), (2.63 * k, y + .9 * h), (2.80 * k, y + .08 * h), (2.73 * k, y + .08 * h)], fill=RED if ink == W_ else (120, 34, 38))
        if second: text(im, "Stadium", "trebucbi.ttf", 2.92 * k, y + .33 * h, .98 * k, .24 * h, ink); text(im, second, "trebucbi.ttf", 2.92 * k, y + .63 * h, 1.28 * k, .15 * h, ink)
        else: text(im, "Stadium", "trebucbi.ttf", 2.86 * k, y + .33 * h, 1.4 * k, .3 * h, ink)
    # over the roofs and on the back walls, 6 to 1
    words(0, 170, 170, W_); lion(im, LI.BIG, 792, 2, 168); put("utas", 0, 0, 1024, 170)
    d.rectangle((0, 170, 1023, 339), fill=(222, 226, 222)); words(170, 170, 170, (38, 40, 46)); lion(im, LI.BIG, 792, 172, 168, white=(110, 32, 36), red=(120, 34, 38), back=(222, 226, 222)); put("utasw", 0, 170, 1024, 340)
    # along the front of the eastern stand, 8.4 to 1
    words(340, 122, 150, W_); lion(im, LI.SMALL, 716, 346, 330, (0, 0, 306, 116)); put("front", 0, 340, 1024, 462)
    d.rectangle((0, 462, 1023, 1023), fill=(24, 27, 36)); words(470, 170, 136, W_, "Function Centre"); put("fc", 0, 464, 592, 640)
    d.rectangle((600, 464, 1023, 572), fill=(36, 42, 50)); text(im, "TASMANIAN", "seguisb.ttf", 622, 500, 380, 38, (190, 194, 196), .1); put("tas", 600, 464, 1024, 572)
    d.rectangle((600, 590, 1023, 653), fill=(38, 56, 96)); text(im, "Western Stand", "trebucbi.ttf", 640, 602, 340, 40, W_); put("west", 600, 590, 1024, 654)
    # the city's arms on the old gate, traced from the 2022 photo (places in its 760 by 740 panel)
    d.rectangle((0, 660, 1023, 780), fill=(206, 208, 192)); G4 = im.crop((0, 0, 1, 1)).resize((480, 480)); G4.paste((206, 208, 192), (0, 0, 480, 480)); e = ImageDraw.Draw(G4); T = lambda P: [((x - 125) / 740 * 480, (y - 140) / 715 * 480) for x, y in P]; M = lambda P: [(1000 - x, y) for x, y in P]
    GO, SL, DK, BR = (164, 132, 62), (122, 120, 130), (52, 70, 78), (108, 52, 50)
    e.polygon(T([(205, 780), (280, 740), (420, 715), (580, 715), (720, 740), (795, 780), (720, 815), (500, 825), (280, 815)]), fill=(172, 160, 112))
    for f in (lambda P: P, M):
        e.polygon(T(f([(232, 380), (250, 405), (302, 405), (300, 432), (275, 440), (290, 470), (345, 500), (360, 460), (410, 455), (405, 468), (372, 472), (362, 535), (345, 565), (392, 600), (398, 640), (384, 640), (376, 612), (335, 585), (305, 620), (328, 660), (330, 735), (350, 758), (320, 752), (300, 690), (280, 682), (250, 705), (232, 760), (240, 780), (212, 772), (232, 690), (205, 705), (140, 728), (135, 718), (195, 695), (262, 590), (272, 520), (250, 470), (232, 420)])), fill=BR)
        e.polygon(T(f([(285, 320), (330, 325), (345, 300), (345, 235), (372, 270), (375, 310), (410, 270), (412, 320), (395, 345), (410, 360), (365, 358), (335, 365), (325, 345), (290, 335)])), fill=GO); e.polygon(T(f([(262, 220), (300, 222), (292, 190), (330, 205), (355, 238), (320, 242), (305, 258), (270, 240)])), fill=SL)
        e.polygon(T(f([(435, 360), (390, 370), (338, 405), (350, 420), (380, 415), (378, 438), (410, 425), (435, 400)])), fill=SL)
    e.polygon(T([(436, 350), (560, 350), (560, 440), (530, 470), (470, 470), (436, 440)]), fill=SL); e.polygon(T([(440, 330), (560, 320), (560, 360), (440, 360)]), fill=GO); e.polygon(T([(415, 235), (450, 212), (480, 215), (550, 280), (580, 350), (560, 345), (530, 315), (490, 318), (462, 280), (450, 240)]), fill=SL)
    e.polygon(T([(382, 470), (615, 470), (615, 600), (590, 680), (500, 755), (410, 680), (382, 600)]), fill=GO); e.polygon(T([(382, 470), (615, 470), (615, 552), (382, 552)]), fill=DK); e.line(T([(420, 690), (560, 552)]), fill=SL, width=30); e.line(T([(580, 690), (440, 552)]), fill=SL, width=30)
    for x, y, r in ((428, 505, 24), (498, 505, 24), (568, 505, 24), (498, 616, 21)): (x0, y0), (x1, y1) = T([(x - r, y - r), (x + r, y + r)]); e.ellipse((x0, y0, x1, y1), fill=(214, 214, 206))
    im.paste(G4.resize((120, 120), 1), (0, 660)); put("arms", 0, 660, 120, 780)
    for n, x, c in (("laun_g", 0, (36, 78, 66)), ("laun_m", 440, (112, 30, 54))): d.rectangle((x, 790, x + 431, 869), fill=c); text(im, "LAUNCESTON", "segoeuib.ttf", x + 22, 806, 388, 48, W_); put(n, x, 790, x + 432, 870)
    d.rectangle((0, 880, 1023, 953), fill=(46, 142, 214)); text(im, "ticketmaster", "trebucbi.ttf", 330, 890, 360, 50, W_); put("tm", 0, 880, 1024, 954)
    d.rectangle((0, 960, 300, 1023), fill=(74, 48, 40)); text(im, "HAWKS", "seguibli.ttf", 12, 968, 276, 46, (244, 204, 60)); put("hawks", 0, 960, 300, 1024)
    d.rectangle((304, 960, 596, 1023), fill=(64, 78, 124)); d.rectangle((306, 962, 593, 1020), outline=(214, 226, 236), width=5); text(im, "TASMANIA", "arialbd.ttf", 322, 974, 256, 34, W_); put("tasr", 304, 960, 596, 1024)
    d.rectangle((600, 958, 1023, 1023), fill=(24, 27, 36)); lion(im, LI.SMALL, 640, 962, 58, back=(24, 27, 36)); text(im, "UNIVERSITY", "times.ttf", 688, 976, 96, 14, W_); text(im, "of", "timesbi.ttf", 787, 976, 12, 14, W_); text(im, "TASMANIA", "times.ttf", 688, 996, 110, 14, W_, .1)
    d.polygon([(806, 1018), (811, 1018), (824, 964), (819, 964)], fill=RED); text(im, "Stadium", "trebucbi.ttf", 834, 972, 96, 22, W_); text(im, "Function Centre", "trebucbi.ttf", 834, 998, 124, 13, W_); put("fcl", 600, 960, 1024, 1023)
    return png(np.asarray(im))
SCALE = {}
def paints(k):
    rb = png(ribs()); gr = png(grain()); gs = png(grain(amp=.035, seed=7)); asp = png(speck(512, .22, 5, .0012))
    def flat(n, c, **a): k.paint(n, c, **a)
    def tex(n, c, t, s, **a): k.paint(n, c, tex=t, **a); SCALE[n] = s
    flat("yp_white", (226, 229, 228), rough=.5); flat("yp_steel", (176, 181, 182), rough=.6); tex("yp_soffit", (150, 156, 158), rb, 1 / 1.6)
    tex("yp_conc", (158, 157, 152), gr, .25, rough=.9); tex("yp_conc_lt", (196, 194, 186), gr, .25, rough=.9); tex("yp_step", (184, 167, 138), gr, .25, rough=.9)
    flat("yp_black", (26, 27, 29)); flat("yp_nose", (178, 142, 58)); tex("yp_navyrib", (45, 58, 84), rb, 1 / 1.6, rough=.6); flat("yp_navy", (38, 46, 60)); flat("yp_band", (46, 54, 64)); flat("yp_teal_dk", (70, 84, 84))
    tex("yp_panel", (138, 142, 146), rb, 1 / 1.6, rough=.6)
    tex("yp_bandrib", (116, 118, 113), rb, 1 / 1.6, rough=.6); flat("yp_rust", (118, 90, 72), rough=.8); tex("yp_bluewall", (104, 122, 134), gs, .25)
    flat("yp_soffit_dk", (84, 87, 86)); tex("yp_pave", (98, 86, 81), gs, .25, rough=.95); tex("yp_deck", (128, 134, 128), gs, .25, rough=.9); flat("yp_rib", (116, 120, 120), rough=.6); flat("yp_rail", (110, 116, 120), rough=.45); flat("yp_glassmid", (98, 110, 108), rough=.2); flat("yp_glasslow", (38, 43, 44), rough=.42); flat("yp_frame", (56, 64, 76), rough=.5); tex("yp_louvre_dk", (62, 64, 62), png(np.transpose(ribs(256, 64, 8, .45), (1, 0, 2))), 1.6); flat("yp_under", (62, 66, 66)); flat("yp_steel_dk", (60, 64, 66)); flat("yp_blueband", (38, 56, 96), rough=.5); flat("yp_glass", (190, 208, 216), rough=.15, alpha=.26); flat("yp_glassdk", (40, 45, 50), rough=.42); flat("yp_glasslt", (128, 144, 158), rough=.2)
    tex("yp_grey", (152, 156, 158), gs, .25); tex("yp_sage", (150, 161, 147), gs, .25); tex("yp_wall", (206, 202, 192), gr, .25, rough=.9); flat("yp_plate", (150, 160, 168), rough=.5); flat("yp_bluerail", (70, 104, 190)); flat("yp_solar", (54, 60, 74), rough=.3)
    tex("yp_silver", (188, 193, 195), png(ribs(lo=.86)), 1 / 1.2, rough=.5); tex("yp_maroon", (114, 52, 52), gs, .25)
    tex("yp_shutter", (54, 70, 92), png(np.transpose(ribs(256, 64, 8, .8), (1, 0, 2))), 1.0, rough=.6); flat("yp_louvre", (120, 124, 124)); tex("yp_brick", (112, 52, 43), gr, .25); tex("yp_brickwall", (255, 255, 255), png(bricks()), 1 / .96, rough=.95); tex("yp_gatewall", (156, 164, 134), gs, .25, rough=.95); tex("yp_sagedk", (102, 110, 101), gs, .25); flat("yp_glassgate", (128, 140, 146), rough=.2, alpha=.5)
    k.paint("yp_signs", (255, 255, 255), rough=.6, tex=sheet())
    tex("yp_asphalt", (112, 112, 110), asp, .2, rough=.95); flat("yp_led", (72, 73, 72), rough=.5); flat("yp_pad", (98, 166, 212), rough=.6); flat("yp_padlo", (64, 128, 182), rough=.6); tex("yp_tactile", (206, 118, 62), rb, 1 / .5); flat("yp_galv", (150, 156, 158), rough=.45); tex("yp_cream", (206, 199, 162), rb, 1 / 1.6, rough=.7)
    tex("yp_shed", (160, 164, 166), rb, 1 / 1.6, rough=.6); flat("lamp_face", (246, 247, 244), rough=.3, em=1.0)
    tex("yp_grass", (86, 112, 54), png(speck(256, .32, 9)), .4, rough=1.0); flat("yp_tmblue", (46, 142, 214), rough=.6); flat("yp_hawk", (74, 48, 40), rough=.6); flat("yp_brown", (52, 24, 20), rough=.7); flat("yp_brown_dk", (30, 14, 13), rough=.8); flat("yp_fcgrey", (184, 191, 187), rough=.6); flat("yp_glassfr", (78, 92, 110), rough=.5); flat("yp_bollard", (226, 178, 70), rough=.6); 
    a = np.zeros((64, 64, 4), "u1"); a[..., :3] = 46; a[:7, :, 3] = 255; a[:, :7, 3] = 255; k.paint("yp_mesh", (120, 124, 128), tex=png(a), alpha=1.0); SCALE["yp_mesh"] = 1 / .056

RECT2 = {}; HATCH = {}
def bricks(n=512, seed=2):
    """red pressed bricks in stretcher bond, 240 by 86 mm with their pale joints, four to a course and eleven courses"""
    rng = np.random.default_rng(seed); im = Image.new("RGB", (n, n), (150, 136, 122)); d = ImageDraw.Draw(im); w, h = n / 4, n / 11
    for r in range(11):
        for c in range(-1, 5):
            x = (c + .5 * (r % 2)) * w; v = np.random.default_rng(100 * r + c % 4).uniform(.74, 1.14); q = np.array((124, 62, 46)) * v; d.rectangle((x + 2.5, r * h + 2.5, x + w - 2.5, (r + 1) * h - 2.5), fill=tuple(int(k) for k in q))
    a = np.asarray(im).astype(float); a *= 1 + rng.normal(0, .06, (n, n, 1)); return a.clip(0, 255).astype("u1")
def bark(n=256, seed=5):
    """elm bark: long furrows up the trunk"""
    rng = np.random.default_rng(seed); f = np.zeros((n, n))
    for ox, oy, a in ((20, 5, .5), (44, 9, .5), (90, 24, .35)): g = np.tile(rng.random((oy, ox)), (3, 3)); f += a * (np.asarray(Image.fromarray((g * 255).astype("u1")).resize((3 * n, 3 * n), Image.BICUBIC))[n:2 * n, n:2 * n] / 255. - .5)
    v = (.86 + .62 * f).clip(.35, 1); return (np.stack([v, v * .985, v * .96], 2) * 255).astype("u1")
def hatch(P):
    """what is painted on the drive before Gate 1 (2022_09): the outline, its slanting lines, the words; P their places in metres from the picture's corner"""
    HATCH.update(P)
def hatch_png():
    S = 100; W, H = 960, 840; im = Image.new("L", (W * 2, H * 2), 0); d = ImageDraw.Draw(im); q = {n: (p[0] * 2 * S, (8.4 - p[1]) * 2 * S) for n, p in HATCH.items()}; w = 15
    d.line([q[n] for n in ("h1", "h7", "h2")], 255, w); d.line([q[n] for n in ("h3", "h4", "h5", "h6")], 255, w, joint="curve"); d.line([q["h6"], q["h1"]], 255, w); at = lambda a, b, f: tuple(np.array(q[a]) + (np.array(q[b]) - np.array(q[a])) * f)
    for a, b in ((at("h1", "h7", .45), at("h5", "h6", .55)), (at("h1", "h7", .95), at("h4", "h5", .75)), (at("h7", "h2", .4), at("h4", "h5", .3)), (at("h7", "h2", .8), at("h3", "h4", .75))): d.line([a, b], 255, w - 4)
    im = im.resize((W, H), Image.LANCZOS)
    for a, b, s, h in (("n0", "n1", "NO PARKING", .46), ("k0", "k1", "KEEP CLEAR", .5)):
        p, r = np.array(q[a]) / 2, np.array(q[b]) / 2; L = np.hypot(*(r - p)); ft = ImageFont.truetype(F + "arialbd.ttf", 90); c = Image.new("L", (900, 130), 0); ImageDraw.Draw(c).text((10, 10), s, 255, ft); c = c.crop(c.getbbox()).resize((int(L), int(h * S)), Image.LANCZOS)
        g = Image.new("L", (W, H), 0); g.paste(c, (int(p[0]), int(p[1] - h * S / 2))); g = g.rotate(-math.degrees(math.atan2(r[1] - p[1], r[0] - p[0])), Image.BICUBIC, center=(float(p[0]), float(p[1]))); im = ImageChops.lighter(im, g)
    a = (np.asarray(im).astype(float) * .62).astype("u1"); return png(np.dstack([np.full(a.shape + (3,), 255, "u1"), a]))
def front_sheet():
    """Gate 1's board (2022_09) and the banners on the old gate's poles (2022_08), drawn from the photos"""
    im = Image.new("RGB", (1024, 1024), (26, 32, 112)); d = ImageDraw.Draw(im); W_, RED, BK = (236, 236, 236), (218, 58, 52), (40, 42, 46)
    def put(n, x0, y0, x1, y1): RECT2[n] = ((x0 + 1.5) / 1024, (y0 + 1.5) / 1024, (x1 - 1.5) / 1024, (y1 - 1.5) / 1024)
    d.rectangle((22, 22, 457, 126), fill=BK); lion(im, LI.SMALL, 34, 50, 48, back=BK); text(im, "UNIVERSITY", "times.ttf", 104, 52, 118, 18, W_); text(im, "of", "timesbi.ttf", 226, 51, 16, 20, W_); text(im, "TASMANIA", "times.ttf", 104, 78, 138, 18, W_, .17); d.polygon([(254, 100), (260, 100), (274, 46), (268, 46)], fill=RED); text(im, "Stadium", "trebucbi.ttf", 284, 56, 152, 34, W_)
    d.rectangle((22, 144, 457, 589), fill=(206, 210, 214)); G_ = (44, 38, 37); text(im, "GATE", "ariblk.ttf", 62, 196, 356, 92, G_); d.polygon([(214, 330), (268, 330), (268, 556), (208, 556), (208, 394), (152, 422), (152, 372), (190, 352)], fill=G_); put("gate1", 0, 0, 480, 612)
    for n, y, bg, ink, red, back in (("banb", 624, (34, 36, 42), W_, RED, (34, 36, 42)), ("banw", 828, (214, 218, 226), (36, 38, 46), (178, 40, 40), (214, 218, 226))):
        d.rectangle((0, y, 1023, y + 195), fill=bg); lion(im, LI.SMALL, 30, y + 74, 62, white=W_ if n == "banb" else red, red=red, back=back); text(im, "UNIVERSITY", "times.ttf", 122, y + 62, 270, 36, ink); text(im, "of", "timesbi.ttf", 398, y + 60, 30, 42, ink); text(im, "TASMANIA", "times.ttf", 122, y + 118, 306, 36, ink, .17)
        d.polygon([(440, y + 176), (449, y + 176), (482, y + 30), (473, y + 30)], fill=red); text(im, "Stadium", "trebucbi.ttf", 500, y + 64, 250, 66, ink); lion(im, LI.BIG, 800, y + 4, 190, white=W_ if n == "banb" else (150, 60, 62), red=red, back=back); put(n, 0, y, 1024, y + 196)
    return png(np.asarray(im))
def sprays(kind, S=1024, seed=3):
    """four sprays of bare twigs on a clear sheet, each growing from the left middle of its quarter: "fine" a metre or so of twig end with its buds (two elm, two plane with their seed balls), "bough" four metres of bough"""
    q = 2; n = S // 2 * q; rng = np.random.default_rng(seed); A = Image.new("L", (S * q, S * q), 0); C = Image.new("RGB", (S * q, S * q), (68, 57, 49)); da, dc = ImageDraw.Draw(A), ImageDraw.Draw(C)
    for c in range(4):
        ox, oy = (c % 2) * n, (c // 2) * n; pl = kind == "fine" and c > 1; W0, LV = ((7.6, 4.6, 3.4), 2) if kind == "fine" else ((14.0, 8.6, 5.6, 4.2), 3); inn = lambda x, y: 6 < x < n - 6 and 6 < y < n - 6
        def ball(x, y, r, col):
            if not (r + 4 < x < n - r - 4 and r + 4 < y < n - r - 4): return
            x += ox; y += oy; dc.ellipse((x - r - 4, y - r - 4, x + r + 4, y + r + 4), fill=col); da.ellipse((x - r, y - r, x + r, y + r), fill=255)
        buds = []
        def grow(x, y, a, L, w, lev):
            m = 9 if lev < 2 else 5; P = [(x, y)]; an = [a]; t0 = a
            for i in range(m): a += rng.normal(0, .15) + (t0 - a) * .15; x += math.cos(a) * L / m; y += math.sin(a) * L / m; P.append((x, y)); an.append(a)
            for i in range(m):
                if inn(*P[i]) and inn(*P[i + 1]): u = w * (1 - .75 * i / m); da.line([(P[i][0] + ox, P[i][1] + oy), (P[i + 1][0] + ox, P[i + 1][1] + oy)], 255 if u > 1.6 else int(255 * u / 1.6), max(1, int(round(u))))
            if lev == LV:
                buds.append((x, y));
                if rng.random() < .6: buds.append(P[m // 2])
                return
            k_ = [(7, 6), (9, 6, 5)][kind != "fine"][lev]; sd = 1 if rng.random() < .5 else -1
            for j in range(k_):
                t = (j + rng.uniform(.4, 1.1)) / k_ * .95 + .04; i = min(int(t * m), m - 1); f = t * m - i; px, py = P[i][0] + (P[i + 1][0] - P[i][0]) * min(f, 1), P[i][1] + (P[i + 1][1] - P[i][1]) * min(f, 1); sd = -sd
                grow(px, py, an[i] + sd * rng.uniform(.5, .95), L * rng.uniform(.38, .62) * (1.05 - .55 * t), W0[lev + 1], lev + 1)
            grow(x, y, a, L * .22, W0[lev + 1], lev + 1)
        grow(2, n / 2, rng.uniform(-.06, .06), n * .80, W0[0], 0)
        for x, y in buds:
            if kind == "fine":
                if rng.random() < .55: ball(x, y, rng.uniform(4.5, 8.0) * (.8 if pl else 1), [(150, 150, 78), (128, 118, 60)][pl] if rng.random() < .8 else (126, 96, 60))
                if pl and rng.random() < .10: ball(x, y + 16, 11, (86, 66, 46))
            elif rng.random() < .35: ball(x, y, 3.2, (132, 128, 74))
    A = np.asarray(A.resize((S, S), Image.LANCZOS)); C = np.asarray(C.resize((S, S), Image.BOX)); return png(np.dstack([C, A]))
def pepper(S=1024, seed=8):
    """hanging strands of a pepper tree's fine leaves (2022_09), four sheets of them"""
    q = 2; n = S // 2 * q; rng = np.random.default_rng(seed); A = Image.new("L", (S * q, S * q), 0); C = Image.new("RGB", (S * q, S * q), (92, 108, 58)); da, dc = ImageDraw.Draw(A), ImageDraw.Draw(C)
    for c in range(4):
        ox, oy = (c % 2) * n, (c // 2) * n
        for s_ in range(44):
            x = n / 2 + rng.normal(0, .2) * n; y = rng.uniform(.02, .5) * n; L = rng.uniform(.3, .55) * n; a = math.pi / 2 + (n / 2 - x) / n * -1.1 + rng.normal(0, .2); v = rng.uniform(.5, 1.12); col = tuple(int(k * v) for k in ((92, 106, 58) if rng.random() < .75 else (120, 126, 74))); m = 26
            for i in range(m):
                a += (math.pi / 2 - a) * .09 + rng.normal(0, .05); x1, y1 = x + math.cos(a) * L / m, y + math.sin(a) * L / m
                if not (10 < x1 < n - 10 and 10 < y1 < n - 10): break
                da.line([(x + ox, y + oy), (x1 + ox, y1 + oy)], 255, 3)
                for sd in (-1, 1):      # leaflets, long and thin, hanging from the strand
                    b = a + sd * rng.uniform(.45, .9); l = rng.uniform(18, 40) * (1 - .5 * i / m); e = (x1 + math.cos(b) * l, y1 + math.sin(b) * l)
                    if 6 < e[0] < n - 6 and 6 < e[1] < n - 6: dc.line([(x1 + ox, y1 + oy), (e[0] + ox, e[1] + oy)], col, 13); da.line([(x1 + ox, y1 + oy), (e[0] + ox, e[1] + oy)], 255, 5)
                x, y = x1, y1
    return png(np.dstack([np.asarray(C.resize((S, S), Image.BOX)), np.asarray(A.resize((S, S), Image.LANCZOS))]).transpose(1, 0, 2).copy())      # turned: a card's foot is the left side of its quarter
def front_paints(k):
    """the paints of what stands in front of the ground"""
    k.paint("yp_bark", (110, 105, 98), rough=1.0, tex=png(bark())); k.paint("yp_twig", (74, 65, 56), rough=1.0); k.paint("yp_spray", (255, 255, 255), rough=1.0, tex=sprays("fine"), alpha=1.0); k.paint("yp_bough", (255, 255, 255), rough=1.0, tex=sprays("bough", seed=12), alpha=1.0); k.paint("yp_pepper", (255, 255, 255), rough=1.0, tex=pepper(), alpha=1.0); k.paint("yp_barkdk", (92, 78, 66), rough=1.0, tex=png(bark(seed=6))); k.paint("yp_mulch", (112, 84, 64), rough=1.0, tex=png(speck(256, .4, 4))); SCALE["yp_mulch"] = .5; k.paint("yp_tuft", (68, 88, 46), rough=1.0)
    k.paint("yp_front", (255, 255, 255), rough=.6, tex=front_sheet()); k.paint("yp_gateblue", (26, 32, 112), rough=.6); k.paint("yp_yellow", (206, 172, 70), rough=.9, tex=hatch_png(), alpha=1.0)
    n = 64; y, x = np.mgrid[0:n, 0:n]; w = np.minimum(np.abs((x + y) % n - n / 2), np.abs((x - y) % n - n / 2)); a = np.zeros((n, n, 4), "u1"); a[..., :3] = 255; a[..., 3] = (np.clip(4.6 - w, 0, 1) * 175).astype("u1"); k.paint("yp_link", (34, 36, 38), rough=.7, tex=png(a), alpha=1.0); SCALE["yp_link"] = 1 / .075
front_sheet()

def nb_paints(k):
    """the paints of the two buildings behind the eastern stand"""
    for n, c, r in (("nb_saw_roof", (176, 180, 181), .75), ("nb_saw_wall", (196, 197, 192), .9), ("nb_saw_seam", (150, 150, 147), .9), ("nb_glass_blue", (70, 88, 98), .3), ("nb_panels", (34, 40, 52), .4), ("nb_alu", (226, 221, 203), .75), ("nb_alu_edge", (206, 206, 200), .75), ("nb_boxgrey", (92, 100, 108), .75), ("nb_white_roof", (222, 224, 224), .9)): k.paint(n, c, rough=r)
