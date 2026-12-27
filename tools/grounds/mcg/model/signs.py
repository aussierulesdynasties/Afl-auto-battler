# The ground's own name signs, drawn by hand in code (no photo pixels, no sponsors). Runs after paint4.py.
# Lettering: DejaVu Serif / DejaVu Sans (Bitstream Vera licence: free to use, embed and sell; ships with matplotlib).
# References (looked at, never sampled):
#  sign_mcc   - commons File:MCC 050425.jpg (CC0): white fascia band, navy serif capitals MELBOURNE CRICKET CLUB,
#               an MCC monogram at each end; front of the members' upper tier (length ~22 m from the seat count).
#  sign_warne - its own traced letters, see sign_warne(); front of the southern top tier.
import os, json, math, numpy as np
import matplotlib
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, 'tex') + '/'
TILE = json.load(open(OUT + 'tiles.json'))
FD = os.path.join(os.path.dirname(matplotlib.__file__), 'mpl-data', 'fonts', 'ttf')
PPM = 120  # pixels per metre


def fit(d, text, font_path, h_px, w_px):
    s = h_px
    while s > 4:
        f = ImageFont.truetype(font_path, s); b = d.textbbox((0, 0), text, font=f)
        if b[2] - b[0] <= w_px: return f, b
        s -= 2
    return f, b


def spaced(d, text, font, cx, cy, width, fill):
    """letters spread evenly across `width` (the reference sign's letters are widely tracked)"""
    ws = [d.textbbox((0, 0), c, font=font)[2] for c in text]; gap = (width - sum(ws)) / max(1, len(text) - 1)
    x = cx - width / 2
    for c, w in zip(text, ws):
        d.text((x, cy), c, font=font, fill=fill, anchor='lm'); x += w + gap


def monogram(d, cx, cy, hpx):
    """MCC crest as on the fascia (commons MCC 050425.jpg): interlaced serif M C C, navy with red, no disc"""
    fm = ImageFont.truetype(os.path.join(FD, 'DejaVuSerif-Bold.ttf'), int(hpx * 0.72))
    fc = ImageFont.truetype(os.path.join(FD, 'DejaVuSerif.ttf'), int(hpx * 0.95))
    d.text((cx - hpx * 0.26, cy), 'C', font=fc, fill=(176, 38, 46), anchor='mm')
    d.text((cx + hpx * 0.26, cy), 'C', font=fc, fill=(176, 38, 46), anchor='mm')
    d.text((cx, cy), 'M', font=fm, fill=(30, 40, 84), anchor='mm', stroke_width=max(1, hpx // 40), stroke_fill=(236, 238, 236))


def words(d, ws, font, cx, cy, width, fill, space):
    """letters tracked evenly, a space of `space` px between words (as on the reference band)"""
    cw = [[d.textbbox((0, 0), c, font=font)[2] for c in w] for w in ws]; nl = sum(len(w) - 1 for w in ws)
    g = (width - sum(map(sum, cw)) - space * (len(ws) - 1)) / nl; x = cx - width / 2
    for w, c in zip(ws, cw):
        for k, (ch, cwid) in enumerate(zip(w, c)):
            d.text((x, cy), ch, font=font, fill=fill, anchor='lm'); x += cwid + (g if k < len(w) - 1 else 0)
        x += space


def sign_mcc(L=23.96, H=0.92):
    """the plate in front of the MCC's bank (build.py MCC 'plate'), laid out as photo 01 shows it at 1:1: capitals 0.66
    of the plate's height, the words from 0.13 to 0.85 of its length, a crest 0.8 of its height centred at 0.090 and
    0.881, 0.45 m between words"""
    ppm = 200; W, Hp = int(L * ppm), int(H * ppm); im = Image.new('RGB', (W, Hp), (236, 238, 236)); d = ImageDraw.Draw(im)
    d.rectangle((0, Hp - int(0.04 * ppm), W, Hp), fill=(206, 210, 212)); d.rectangle((0, 0, W, int(0.03 * ppm)), fill=(214, 216, 218))
    for x in np.arange(0, L, 2.4):  # panel joints
        d.line((x * ppm, 0, x * ppm, Hp), fill=(220, 222, 222), width=2)
    for u in (0.090, 0.881): monogram(d, int(u * W), Hp // 2, int(0.8 * Hp))
    f = ImageFont.truetype(os.path.join(FD, 'DejaVuSerif-Bold.ttf'), int(0.9 * Hp))  # cap height 0.73 of the size
    words(d, ['MELBOURNE', 'CRICKET', 'CLUB'], f, 0.49 * W, Hp / 2 + 2, 0.72 * W, (32, 40, 78), 0.45 * ppm)
    im.save(OUT + 'sign_mcc.png'); TILE['sign_mcc'] = (L, H)


# The stand's sign as its own letters: every one drawn from the full-size photo of its unveiling (commons File:Shane Warne
# Stand unveiling.jpg, CC BY-SA 4.0; looked at, no pixels used), in that photo's px: the panel x 32-1587, y 9-102, the
# capitals 20-94 high, uprights 14.5 thick and bars 12.5. Each letter: its left and right edge.
WARNE_TXT = [('S', 184, 249), ('H', 262, 328), ('A', 341, 415), ('N', 422, 491), ('E', 508, 570), ('W', 613, 718), ('A', 720, 797),
             ('R', 807, 867), ('N', 880, 946), ('E', 962, 1020), ('S', 1065, 1131), ('T', 1137, 1202), ('A', 1198, 1271),
             ('N', 1281, 1351), ('D', 1366, 1430)]


def glyph(d, c, x0, x1, y0, y1, S, B, k, fill, bg):
    """one capital between x0-x1, y0-y1 (upright thickness S, bar thickness B; k px a unit)"""
    P = lambda *q: d.polygon([(x * k, y * k) for x, y in q], fill=fill)
    R = lambda a, b, e, f: d.rectangle((a * k, b * k, e * k, f * k), fill=fill)
    xm, ym = 0.5 * (x0 + x1), 0.5 * (y0 + y1); dg = S * 1.12  # a slanted leg's width along the line
    def ring(cx, cy, rx, ry, a0, a1):  # part of an oval band, S wide at its sides and B at its top and foot
        t = np.radians(np.linspace(a0, a1, 40)); o = [(cx + rx * np.cos(u), cy + ry * np.sin(u)) for u in t]
        P(*(o + [(cx + (rx - S) * np.cos(u), cy + (ry - B) * np.sin(u)) for u in t[::-1]]))
    if c == 'H': R(x0, y0, x0 + S, y1); R(x1 - S, y0, x1, y1); R(x0, ym - B / 2 - 1, x1, ym + B / 2 - 1)
    elif c == 'E': R(x0, y0, x0 + S, y1); R(x0, y0, x1 - 2, y0 + B); R(x0, ym - B / 2 - 1, x1 - 5, ym + B / 2 - 1); R(x0, y1 - B, x1, y1)
    elif c == 'T': R(x0, y0, x1, y0 + B); R(xm - S / 2, y0, xm + S / 2, y1)
    elif c == 'N': R(x0, y0, x0 + S, y1); R(x1 - S, y0, x1, y1); P((x0, y0), (x0 + S + 1, y0), (x1, y1), (x1 - S - 1, y1))
    elif c == 'A':
        dg = S * 1.02; P((xm - dg * 0.55, y0), (xm + dg * 0.45, y0), (x0 + dg, y1), (x0, y1)); P((xm - dg * 0.45, y0), (xm + dg * 0.55, y0), (x1, y1), (x1 - dg, y1))
        h = 0.70; w = (x1 - x0) / 2 * h; R(xm - w + 4, y0 + (y1 - y0) * h - B / 2, xm + w - 4, y0 + (y1 - y0) * h + B / 2)
    elif c == 'W':
        q = (x1 - x0) / 4; u = dg * 0.47
        for a, b in ((x0 + u, x0 + q + 1), (xm, x0 + q + 1), (xm, x1 - q - 1), (x1 - u, x1 - q - 1)): P((a - u, y0), (a + u, y0), (b + u, y1), (b - u, y1))
    elif c == 'D':
        r = (x1 - x0) * 0.56; ry = (y1 - y0) / 2; R(x0, y0, x0 + S, y1); R(x0, y0, x1 - r, y0 + B); R(x0, y1 - B, x1 - r, y1); ring(x1 - r, ym, r, ry, -90, 90)
    elif c == 'R':
        h = (y1 - y0) * 0.54; ry = h / 2; r = ry * 0.95; R(x0, y0, x0 + S, y1); R(x0, y0, x1 - r - 1, y0 + B); R(x0, y0 + h - B, x1 - r - 1, y0 + h)
        ring(x1 - r - 1, y0 + ry, r, ry, -90, 90); P((xm - 2, y0 + h - 3), (xm + S, y0 + h - 3), (x1, y1), (x1 - S * 1.15, y1))
    elif c == 'S':  # one even band along the letter's middle line (points across 0-1, down 0-1, read off the photo)
        q = np.array([(.89, .33), (.80, .165), (.52, .083), (.24, .145), (.125, .285), (.24, .405), (.51, .485), (.77, .575), (.885, .725), (.77, .865), (.50, .918), (.22, .85), (.095, .665)])
        q = q * (x1 - x0, y1 - y0) + (x0, y0); e = np.vstack([2 * q[0] - q[1], q, 2 * q[-1] - q[-2]]); c_ = []
        for a in range(1, len(e) - 2):
            t = np.linspace(0, 1, 12, endpoint=a == len(e) - 3)[:, None]; A, B_, C, D_ = e[a - 1], e[a], e[a + 1], e[a + 2]
            c_.append(0.5 * (2 * B_ + (C - A) * t + (2 * A - 5 * B_ + 4 * C - D_) * t ** 2 + (3 * B_ - A - 3 * C + D_) * t ** 3))
        c_ = np.vstack(c_); g = np.gradient(c_, axis=0); g /= np.linalg.norm(g, axis=1)[:, None]; n_ = np.c_[-g[:, 1], g[:, 0]] * 0.48 * (S + B) / 2
        P(*[tuple(v) for v in c_ + n_], *[tuple(v) for v in (c_ - n_)[::-1]])


def emblem(d, cx, cy, r, k, fill, bg):
    """the MCG's round badge as the photo shows it: a lobed white disc, a dark ring line, the letters' dark band across"""
    E = lambda x, y, rx, ry, f: d.ellipse(((x - rx) * k, (y - ry) * k, (x + rx) * k, (y + ry) * k), fill=f)
    for a in range(0, 360, 60): E(cx + r * 0.42 * math.cos(math.radians(a + 90)), cy + r * 0.36 * math.sin(math.radians(a + 90)), r * 0.6, r * 0.56, fill)
    E(cx, cy, r * 0.80, r * 0.74, bg); E(cx, cy, r * 0.73, r * 0.67, fill)
    d.rounded_rectangle(((cx - r * 0.52) * k, (cy - r * 0.17) * k, (cx + r * 0.52) * k, (cy + r * 0.17) * k), radius=r * 0.08 * k, fill=bg)


def sign_warne(L=17.2, H=1.03):
    """near-black green panel, white capitals, the badge at each end, as the day photos show it (06, Oct 2022; 05, May 2024;
    08, Dec 2024). Until 22 Dec 2026 it was slate blue: the unveiling photo is at night with a spotlight on it. Length: 05
    and 06, from the stair at 142.9 to 0.62 of the way past the next, 1.55 bays; its height by the photo's own 16.7 to 1"""
    k = 4; W, Hp = (1587 - 32) * k, (102 - 9) * k; bg, fg = (21, 38, 38), (238, 242, 240)
    im = Image.new('RGB', (W, Hp), bg); d = ImageDraw.Draw(im)
    for c, a, b in WARNE_TXT: glyph(d, c, a - 32, b - 32, 20 - 9, 94 - 9, 14.5, 12.5, k, fg, bg)
    for x in (79, 1533): emblem(d, x - 32, 56 - 9, 34, k, fg, bg)
    im = im.resize((2048, round(2048 * Hp / W)), Image.LANCZOS)
    im.save(OUT + 'sign_warne.png'); TILE['sign_warne'] = (L, H)


sign_mcc(); sign_warne()
json.dump(TILE, open(OUT + 'tiles.json', 'w'))
print('signs')
