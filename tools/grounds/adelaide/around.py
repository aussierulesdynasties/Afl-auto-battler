"""around.py BASE OUT: the painted land round Adelaide Oval (surrounds.webp, 1 m a pixel; surrounds_near.webp, 25 cm), 26 Dec 2026.

The first maps came from OpenStreetMap's outlines in flat guide colours: every forecourt one grey with a 3 m tile grid, the blue courts in four odd blues,
pale cream paths, acid green parkland. Here each kind of land gets the colour it has in the photos once the game's sun is on it, and the parts the
visitor stands on are drawn again from places measured on the satellite picture (Esri, looked at and measured only; no pixel of it is used):
the asphalt forecourt and car park behind the brick stand, the tan aggregate plazas at the South and East Gates, the tennis courts and the pool.
Places are model metres: x east, z south. FILM is how much brighter a sunlit flat face films than its paint, a channel (26 Dec film)."""
import sys, os, math, numpy as np
from PIL import Image, ImageDraw, ImageFilter
IN, OUT = sys.argv[1:3]
FILM = np.array([2.5, 2.3, 1.9])
lin = lambda c: np.where(np.asarray(c, float) <= 10.3, np.asarray(c, float) / 3294.6, ((np.asarray(c, float) / 255 + .055) / 1.055) ** 2.4)
def paint(*film):   # the paint that films as this colour
    v = lin(film) / FILM; return tuple(int(round(x)) for x in np.where(v <= .0031308, v * 3294.6, (1.055 * v ** (1 / 2.4) - .055) * 255))
ASPHALT, TAN, TANJ, CONC = paint(134, 130, 126), paint(204, 186, 156), paint(170, 154, 130), paint(178, 170, 156)
BLUE, COURT, GREEN, GCOURT, WHITE = paint(68, 138, 212), paint(66, 122, 190), paint(78, 122, 100), paint(66, 108, 88), paint(225, 228, 232)
LAWN, POOL, EARTH, YELLOW = paint(118, 150, 78), paint(70, 150, 196), paint(128, 104, 82), paint(212, 176, 84)
# the first maps' own colours, and what each becomes
KIND = [((99, 140, 72), paint(118, 149, 80)), ((92, 140, 66), paint(118, 150, 80)), ((90, 127, 63), paint(110, 137, 74)), ((79, 113, 54), paint(94, 117, 64)), ((112, 128, 76), paint(140, 146, 96)),
        ((150, 150, 146), CONC), ((174, 172, 162), paint(182, 172, 156)), ((188, 186, 168), paint(172, 160, 144)), ((92, 92, 94), paint(128, 126, 126)), ((114, 113, 114), ASPHALT),
        ((54, 74, 70), (54, 74, 70)), ((66, 80, 80), (62, 76, 76)), ((142, 160, 118), paint(150, 160, 98)), ((158, 158, 122), paint(168, 150, 104)), ((82, 122, 110), paint(74, 104, 78)), ((104, 162, 222), BLUE), ((84, 130, 190), BLUE), ((104, 160, 180), BLUE), ((238, 246, 250), CONC),
        ((112, 100, 90), (100, 90, 82)), ((192, 110, 118), paint(176, 92, 84)), ((116, 172, 130), paint(96, 140, 98))]
def recolour(im):
    a = im.astype(np.float32); K = np.array([k for k, _ in KIND], np.float32); T = np.array([t for _, t in KIND], np.float32); out = np.empty_like(a)
    for i in range(0, len(a), 128):
        p = a[i:i + 128, :, None]; w = np.exp(-((p - K) ** 2).sum(-1) / (2 * 9. ** 2)) + 1e-12; w /= w.sum(-1, keepdims=True)
        out[i:i + 128] = (w[..., None] * (T * np.clip(p.mean(-1, keepdims=True) / K.mean(-1)[:, None], .7, 1.35))).sum(-2)
    return out

class Pen:
    """Flat shapes in model metres on a map of `ppm` pixels a metre, drawn at twice the size."""
    def __init__(s, im, span): s.k = im.shape[0] / span * 2; s.h = span / 2; s.im = Image.fromarray(im.clip(0, 255).round().astype('u1')).resize((im.shape[1] * 2,) * 2, Image.NEAREST); s.d = ImageDraw.Draw(s.im)
    def q(s, P): return [((x + s.h) * s.k, (z + s.h) * s.k) for x, z in P]
    def poly(s, c, *P): s.d.polygon(s.q(P), fill=c)
    def line(s, c, w, *P):
        if w * s.k >= .9: s.d.line(s.q(P), fill=c, width=max(1, round(w * s.k)), joint='curve')
        elif w * s.k > .15:   # thinner than a pixel: as much of its colour as it covers
            m = Image.new('L', s.im.size); ImageDraw.Draw(m).line(s.q(P), fill=int(255 * w * s.k), width=1); s.im.paste(Image.new('RGB', s.im.size, c), mask=m); s.d = ImageDraw.Draw(s.im)
    def get(s): return np.asarray(s.im.resize((s.im.width // 2,) * 2, Image.BOX)).astype(np.float32)

def court(p, c, a, b, d, e):
    """A tennis court from its four outer corners (baseline a-b, far baseline e-d): surface, tramlines, service lines, centre line, net."""
    a, b, d, e = (np.array(v, float) for v in (a, b, d, e)); at = lambda u, v: tuple((a + (b - a) * u) * (1 - v) + (e + (d - e) * u) * v); W = .09
    p.poly(c, a, b, d, e); s = 1.37 / 10.97; t = 5.485 / 23.77
    for u0, v0, u1, v1 in ((0, 0, 1, 0), (0, 1, 1, 1), (0, 0, 0, 1), (1, 0, 1, 1), (s, 0, s, 1), (1 - s, 0, 1 - s, 1), (s, t, 1 - s, t), (s, 1 - t, 1 - s, 1 - t), (.5, t, .5, 1 - t)): p.line(WHITE, W, at(u0, v0), at(u1, v1))
    p.line(paint(60, 66, 72), .16, at(-.08, .5), at(1.08, .5))

def draw(p):
    move = lambda P, dx, dz: [(x + dx, z + dz) for x, z in P]
    # --- behind the brick stand: the road in from the north, the car park, the forecourt between the sheds, the brick arches and the figs
    p.poly(ASPHALT, (-92, -188), (-105, -188), (-117, -161), (-128, -153), (-140, -147), (-153, -147), (-166, -149), (-168, -112), (-163, -106), (-150, -110), (-138, -103), (-134, -97), (-117.5, -89), (-107, -84), (-104.5, -73), (-110.5, -55), (-108, -36), (-107, -12), (-100, -12), (-95, -50), (-92, -76), (-97, -80), (-102, -84), (-101, -97), (-108, -105), (-111, -112), (-104, -116), (-90, -120), (-80, -127), (-52, -131), (-46, -143), (-8, -139), (18, -138), (20, -147), (-14, -150), (-50, -162), (-97, -174))
    p.poly(CONC, (-149, -84), (-142, -90), (-137, -97), (-134, -96), (-122, -92), (-118, -88), (-124, -72), (-138, -40), (-146, -40), (-153, -50), (-158, -62))   # the sheds' own yard
    p.poly(EARTH, (-155, -130), (-154, -136), (-147, -139), (-139, -144), (-127, -146), (-125, -141), (-132, -136), (-139, -128), (-148, -125))
    for i in range(10):   # the painted no-parking square before the gates
        u = i / 9.; a, b = (-133.6 - 5.2 * u, -127 + 15.6 * u), (-127.6 - 6.6 * u, -127 + 16.6 * u); p.line(YELLOW, .55, a, b)
    p.line(YELLOW, .3, (-133.6, -127), (-138.8, -111.4), (-134.2, -110.4), (-127.6, -127), (-133.6, -127))
    p.line(WHITE, .14, (-94, -184), (-112, -153), (-124, -140)); p.line(CONC, .5, (-103.5, -188), (-116, -161.5), (-122, -157.5))
    for (x0, z0), (x1, z1) in (((-105, -152), (-52, -138)), ((-101, -167), (-46, -152))):   # two double rows of bays on the skew
        n = int(math.hypot(x1 - x0, z1 - z0) / 2.6); dx, dz = (x1 - x0) / n, (z1 - z0) / n; L = math.hypot(dx, dz); nx, nz = -dz / L * 5.2, dx / L * 5.2
        for i in range(n + 1): p.line(WHITE, .1, (x0 + dx * i - nx, z0 + dz * i - nz), (x0 + dx * i + nx, z0 + dz * i + nz))
    # --- behind the pavilion: asphalt down to the nets
    p.poly(ASPHALT, (-146, -17), (-104, -24), (-99, -14), (-108, 20), (-113, 66), (-124, 74), (-131, 40))
    # --- the tennis club: hard courts in two greens to the west, blue courts, the pool
    p.poly(GREEN, (-275, 79), (-243.5, 72), (-236, 136), (-268, 144)); p.line(CONC, 1.2, (-272, 106.5), (-239.6, 101))
    for C in ([(-268.5, 86), (-258, 84), (-253.5, 107), (-264, 109.5)], [(-254.5, 82.5), (-244.5, 80.5), (-241, 103.5), (-250.5, 105.5)]):
        court(p, GCOURT, *C); court(p, GCOURT, *move(C, 3.4, 31))
    B = [(-198, 134.2), (-160.6, 127), (-152.4, 163.4), (-190.3, 170)]; p.poly(CONC, (-275, 147), (-160.6, 124.5), (-150.5, 164), (-190, 171.5), (-262, 185))
    for i in range(3): p.poly(BLUE, *move(B, -37.6 * i, 6.9 * i))
    C = [(-193, 139.6), (-182.4, 137.5), (-177.6, 160.6), (-188, 163)]
    for i in range(3): court(p, COURT, *move(C, -37.6 * i, 6.9 * i)); court(p, COURT, *move(C, 20 - 37.6 * i, -4.1 + 6.9 * i))
    p.line(CONC, 2.6, (-199.4, 134), (-191.6, 170.5)); p.line(CONC, 2.6, (-237, 141), (-229.4, 177.4))
    p.poly(BLUE, (-210.6, 175.6), (-147.8, 162.6), (-141.4, 197), (-203, 209))
    for C in ([(-207.5, 180.2), (-197, 178.2), (-191.8, 201.4), (-202.4, 203.6)], [(-191, 177), (-180.6, 174.6), (-175.6, 198), (-186, 200.2)], [(-175, 173.6), (-164.6, 171.4), (-159.4, 194.6), (-170, 197)], [(-159, 170), (-148.6, 168), (-143.4, 191.2), (-154, 193.2)]): court(p, COURT, *C)
    p.poly(ASPHALT, (-232, 182), (-212, 177), (-205, 209), (-222, 213))
    p.poly(paint(186, 158, 122), (-147, 131), (-118, 125.5), (-112, 140), (-125, 148.5), (-143, 151), (-150, 145)); p.poly(POOL, (-142.6, 133), (-120.6, 128.2), (-117.6, 138), (-140, 143.6))
    for i in range(1, 8): u = i / 8; p.line(paint(120, 184, 214), .12, (-142.6 + 2.6 * u, 133 + 10.6 * u), (-120.6 + 3 * u, 128.2 + 9.8 * u))
    # --- the South Gate plaza: one field of tan aggregate from the stand's curve to the road
    p.poly(TAN, (-34, 126), (-40, 134), (-34, 160), (-8, 167), (-1, 182), (13, 181), (20, 200), (22, 226), (12, 240), (9, 248), (24, 248), (34, 234), (44, 224), (55, 201), (61, 184), (70, 168), (98, 139), (113, 124), (104, 108), (92, 118), (60, 140), (30, 146), (0, 146))
    p.poly(paint(116, 114, 112), (4.6, 175.2), (11.3, 183.2), (13.0, 185.6), (13.9, 187.4), (15.4, 188.5), (14.1, 186.4), (12.8, 184.6), (11.1, 182.1), (6.4, 176.8)); p.poly(paint(116, 114, 112), (15.4, 186.7), (16.2, 189.2), (17.5, 190.1))   # dark setts by the hall's steps
    for i in range(6): u = i / 5; p.line(WHITE, .6, (33 + 7 * u, 239 + 7 * u), (45 + 7 * u, 228 + 7 * u))   # the crossing to the footbridge
    for a, b in (((10, 178), (52, 170)), ((19, 200), (55, 194)), ((30, 160), (38, 222)), ((44, 158), (52, 205)), ((58, 150), (62, 182)), ((14, 166), (18, 190))): p.line(TANJ, .1, a, b)
    # --- the East Gate plaza: the same aggregate from the hotel to King William Road, the oval lawn, the grass banks with their white kerbs
    p.poly(TAN, (103, -90), (113, -86), (134.4, -51.4), (143.4, -54), (150, -50), (158, -39), (163.6, -29.4), (180, -27), (195.5, -29.6), (212, -32.4), (217, -30), (217, 6), (204.6, 17.6), (192, 5.4), (184, 12), (140, 34), (133, 34), (129, -20), (124, -48), (112, -68))
    p.poly(paint(196, 188, 176), (211.6, -32), (216.4, -31), (217.4, 5), (212.8, 9.4))
    p.poly(ASPHALT, (192, 5.4), (204.6, 17.6), (196, 25), (184, 37), (166, 54), (152, 72), (143, 84), (132, 90), (128, 66), (140, 62), (156, 54), (178, 34), (189, 20))
    p.poly(LAWN, (141, 2), (143, -4), (149, -9), (155, -10), (162, -9.8), (171, -7.6), (179, 1.5), (187, 13), (189, 19.6), (184, 28), (174, 37), (166, 48), (161, 53), (155, 53), (151, 43), (146, 46), (134, 50), (131, 34), (139.6, 28))
    p.poly(paint(196, 178, 148), (166, 73), (181, 55), (196, 40), (209, 27.6), (216, 30), (215, 41), (202, 46), (184, 60), (170, 73.5))
    for a, b in (((123.5, -80), (143.6, -54.2)), ((126.6, -80), (147, -57.4)), ((129, -81), (148.6, -59.6))): p.line(paint(214, 210, 200), .45, a, b)
    p.poly(ASPHALT, (143.4, -54), (150, -50), (154, -60), (171, -88), (166, -91), (150, -62))
    for x in (146, 158, 170, 182, 194, 206): p.line(TANJ, .1, (x, -52), (x + 3, 8))
    for z in (-36, -22, -14): p.line(TANJ, .1, (128, z), (214, z - 4))
    p.line(TANJ, .1, (118, -78), (134, -46), (139.6, -10), (140, 24))

R = np.random.default_rng(26)
def grain(n, a, b): return np.asarray(Image.fromarray(R.normal(128, 60, (n // b,) * 2).clip(0, 255).astype('u1')).resize((n, n), Image.BICUBIC)).astype(np.float32)[..., None] / 128 * a + 1 - a
for name, span in (('surrounds.webp', 2048.), ('surrounds_near.webp', 512.)):
    src = np.asarray(Image.open(os.path.join(IN, name)).convert('RGB')).astype(np.float32); n = len(src); p = Pen(recolour(src), span); draw(p); im = p.get()
    im *= grain(n, .035, 1) * (grain(n, .03, 24) if span < 600 else 1)
    if span > 600:   # back to the first map before its edge, where the far country's own ground takes over (surrounds_join.json)
        g = (np.arange(n) + .5) / n * span - span / 2; w = np.clip((np.hypot(g[:, None], g[None]) - 800) / 150, 0, 1)[..., None]; im = im * (1 - w) + src * w
    Image.fromarray(im.clip(0, 255).round().astype('u1')).save(os.path.join(OUT, name), quality=94, method=6); print(name, n, 'mean', src.mean((0, 1)).round(), '->', im.mean((0, 1)).round())

# --- the land itself (terrain.bin: 16 cm steps of the LiDAR on a 5 m grid). The LiDAR has the ground 1.1 m under the turf west of the stands and 1.2 m over it to the east;
# every building of ours, like the first model's, stands on the turf's level, so the brick stand hung in the air. Round the ground and its forecourts the land comes up (or
# down) to the floors that stand on it and runs out to the LiDAR over 28 m. The South Gate's plaza keeps its own fall: 5.9 in 100, solved from the bollards (polish.py, PLAZA).
import shapely; from shapely.geometry import Polygon, Point
b = open(os.path.join(IN, 'terrain.bin'), 'rb').read(); h = np.frombuffer(b[:32], '<f4'); half, step, nf = float(h[0]), float(h[1]), int(h[2]); F = np.frombuffer(b, '<i2', nf * nf, 32).reshape(nf, nf) / 100.
CX, CZ = -.4, 1.37; g = np.arange(nf) * step - half; X, Z = np.meshgrid(g + CX, CZ - g)          # rows south to north
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from polish import RL, PLAZA, SHEET
u_ = np.linspace(4, 122, 60); SOUTH = Polygon([tuple(RL.at(u, 26, 0)[[0, 2]]) for u in u_] + [tuple(RL.at(u, SHEET(u), 0)[[0, 2]]) for u in u_[::-1]]).buffer(0).union(Polygon([(-1, 160), (3, 190), (8, 228), (9, 248), (24, 248), (34, 234), (44, 224), (55, 201), (61, 184), (70, 168), (60, 150)]))
LEVEL = Point(CX, CZ).buffer(138).union(Polygon([(-92, -165), (-170, -152), (-170, -100), (-150, -60), (-150, -20), (-150, 50), (-285, 64), (-285, 215), (-160, 222), (-50, 262), (12, 252), (10, 130), (-40, 100), (-90, -60), (-20, -128), (-46, -143)])).union(Polygon([(80, -110), (120, -90), (152, -62), (170, -36), (214, -34), (216, 10), (190, 30), (150, 70), (110, 110), (80, 90)])).difference(SOUTH)
P = shapely.points(X, Z); smooth = lambda d, r: (lambda t: t * t * (3 - 2 * t))(np.clip(1 - d / r, 0, 1)); wl = smooth(shapely.distance(LEVEL, P), 28.); ws = smooth(shapely.distance(SOUTH, P), 12.)
k = (X > -70) & (X < 160) & (Z > 80) & (Z < 262); S_ = np.full(X.shape, 60.); S_[k] = [RL.loc(p)[0] for p in np.c_[X[k], Z[k]]]
plaza = np.clip(np.minimum(PLAZA(X, Z), 2.12) * np.interp(S_, (6, 22, 90, 99), (0, 1, 1, 0)), -.75, 2.12) - .07
T = F * (1 - wl) + .0 * wl; T = T * (1 - ws) + plaza * ws; T = np.where(np.hypot(X - CX, Z - CZ) > half - 40, F, T)
open(os.path.join(OUT, 'terrain.bin'), 'wb').write(b[:32] + (T * 100).round().astype('<i2').tobytes() + b[32 + 2 * nf * nf:]); print('land moved', int((np.abs(T - F) > .02).sum()), 'cells, up', round(float((T - F).max()), 2), 'down', round(float((T - F).min()), 2))
