"""Cazaly's Stadium, December 2026 polish: the Spotlight store and the medical centre over Tills Street, the club's pitch side as it stands today,
the open stand beside it, the seats in the photos' colours, two rows of chairs along the fence. python polish.py BASE_DIR OUT_DIR

Measured off: Wikimedia Commons photos of 21 December 2022 (Cazalys Stadium 2022 01-13; the camera of 04 solved on 12 plan points, 3 px), Google Street View
of July 2025 and October 2023 (Tills Street, Earl Street), the Esri aerial and the OpenStreetMap outlines. Model metres: x east, y up, z south.
"""
import io, math, os, sys
import numpy as np, shapely
from PIL import Image, ImageDraw, ImageFont
from shapely.geometry import Point, Polygon
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE)]
from glbkit import Kit, quad, box, beam, tube
BASE, OUT = sys.argv[1:3]; os.makedirs(OUT, exist_ok=True)
k = Kit(BASE + "/cazalys.glb"); rng = np.random.default_rng(13); Y = np.array([0, 1., 0])

# ---------------------------------------------------------------- helpers
class Wall:
    """A frame on a plan line a -> b (x, z): s along, y up, o out of the face; `out` a plan point on the outer side."""
    def __init__(w, a, b, out, y0=0.0):
        w.a = np.array([a[0], y0, a[1]], float); d = np.array([b[0] - a[0], 0, b[1] - a[1]]); w.L = float(np.linalg.norm(d)); w.u = d / w.L
        w.n = np.array([-w.u[2], 0, w.u[0]]); w.n *= np.sign(w.n @ (np.array([out[0], y0, out[1]]) - w.a)); w.f = 1 if np.cross(w.u, Y) @ w.n > 0 else -1
    def P(w, s, y, o=0.0): return w.a + w.u * s + Y * y + w.n * o
    def face(w, m, s0, s1, y0, y1, o=0.0, uv=None, node="town"):
        q = [w.P(s0, y0, o), w.P(s1, y0, o), w.P(s1, y1, o), w.P(s0, y1, o)]; t = uv or (0, 0, 1, 1); c = [(t[0], t[3]), (t[2], t[3]), (t[2], t[1]), (t[0], t[1])]
        if w.f < 0: q = [q[1], q[0], q[3], q[2]]          # reads left to right from outside either way
        k.add(m, quad(*q), [[c[0], c[1], c[2]], [c[0], c[2], c[3]]], node)
    def box(w, m, s0, s1, y0, y1, o0, o1, node="town"):
        k.add(m, box(w.P((s0 + s1) / 2, (y0 + y1) / 2, (o0 + o1) / 2), w.u * (s1 - s0) / 2, Y * (y1 - y0) / 2, w.n * (o1 - o0) / 2), node=node)

def flat(m, poly, y, node="town", up=True, uv=None):
    g = (poly if hasattr(poly, "geom_type") else Polygon(poly)).buffer(0)
    for p in getattr(g, "geoms", [g]):
        for t in shapely.constrained_delaunay_triangles(p).geoms:
            c = np.array(t.exterior.coords)[:3]; V = np.c_[c[:, 0], np.full(3, y), c[:, 1]]
            if (np.cross(V[1] - V[0], V[2] - V[0])[1] > 0) != up: V = V[::-1]
            k.add(m, V, None if uv is None else V[:, [0, 2]] @ np.asarray(uv), node)
def cap(m, line, y0, y1, w, node="town", inner=0):
    """A coping: a flat bar along a plan line."""
    for a, b in zip(line[:-1], line[1:]): k.add(m, beam((a[0], (y0 + y1) / 2, a[1]), (b[0], (y0 + y1) / 2, b[1]), w, y1 - y0, Y), node=node)

# ---------------------------------------------------------------- signs: letters set here from the photos' words, one picture
AT = Image.new("RGB", (1024, 1024), (38, 72, 165)); D = ImageDraw.Draw(AT); FN = "C:/Windows/Fonts/"
def fit(text, box_, font, fill, stroke=0, sf=None):
    x0, y0, x1, y1 = box_; big = 200; f = ImageFont.truetype(FN + font, big); st = int(big * stroke); b = f.getbbox(text, stroke_width=st); im = Image.new("L", (b[2] - b[0], b[3] - b[1])); m2 = im.copy()
    ImageDraw.Draw(im).text((-b[0], -b[1]), text, 255, f, stroke_width=st); ImageDraw.Draw(m2).text((-b[0], -b[1]), text, 255, f)
    s = (int(x1 - x0), int(y1 - y0))
    if stroke: AT.paste(Image.new("RGB", s, sf), (int(x0), int(y0)), im.resize(s, Image.LANCZOS))
    AT.paste(Image.new("RGB", s, fill), (int(x0), int(y0)), m2.resize(s, Image.LANCZOS))
RED, WHITE, NAVY, TEAL = (222, 48, 38), (240, 240, 240), (24, 36, 92), (62, 146, 164)
def cell(x0, y0, x1, y1, col): D.rectangle([x0, y0, x1 - 1, y1 - 1], fill=col); return (x0 / 1024 + .0006, y0 / 1024 + .0006, x1 / 1024 - .0006, y1 / 1024 - .0006)
S_SPOT = cell(0, 0, 1024, 180, (38, 72, 165)); fit("SPOTLIGHT", (14, 14, 1010, 166), "ariblk.ttf", RED, .055, WHITE); 
w_ = 996 / 9.0; D.ellipse([14 + 2 * w_ + 14, 18, 14 + 2 * w_ + 158, 162], fill=WHITE); D.ellipse([14 + 2 * w_ + 24, 28, 14 + 2 * w_ + 148, 152], fill=RED)
S_BARG = cell(0, 180, 200, 340, NAVY); fit("BARGAIN", (14, 200, 186, 232), "arialbd.ttf", WHITE); fit("GUARANTEE", (14, 238, 186, 264), "arialbd.ttf", WHITE); fit("10%", (92, 284, 186, 328), "ariblk.ttf", WHITE)
for y in (284, 298, 312): D.rectangle([16, y, 78, y + 6], fill=(190, 196, 220))
S_NAVY = cell(200, 180, 400, 340, NAVY); fit("SPOTLIGHT", (222, 194, 378, 220), "ariblk.ttf", RED); D.rectangle([214, 230, 386, 332], fill=(226, 228, 236))
for x in (232, 284, 336):
    for y in (244, 288): D.rectangle([x, y, x + 32, y + 30], fill=NAVY if (x + y) % 3 else RED)
S_ORNG = cell(400, 180, 540, 340, (232, 74, 36)); fit("Bargains", (412, 194, 528, 218), "arialbi.ttf", (250, 226, 90)); fit("Galore!", (412, 222, 528, 250), "arialbi.ttf", (250, 226, 90)); D.rectangle([426, 260, 514, 330], fill=(246, 214, 176))
S_QXR = cell(540, 180, 1024, 260, (232, 234, 236)); fit("Queensland", (640, 200, 850, 246), "arial.ttf", (40, 60, 90)); fit("XRay", (856, 200, 960, 246), "arialbd.ttf", (40, 120, 190)); D.ellipse([570, 194, 622, 246], outline=(40, 120, 190), width=10)
S_DOC = cell(540, 260, 1024, 340, TEAL); fit("DOCTORS", (580, 282, 740, 318), "arialbd.ttf", WHITE); fit("SPECIALISTS", (790, 282, 990, 318), "arialbd.ttf", WHITE)
S_THE = cell(0, 340, 300, 480, (22, 24, 28)); fit("THE DOCTORS", (24, 366, 276, 394), "arialbd.ttf", WHITE); fit("Mulgrave Road", (54, 406, 246, 432), "arial.ttf", WHITE); fit("MEDICAL CENTRE", (44, 442, 256, 464), "arial.ttf", WHITE)
S_DEN = cell(300, 340, 1024, 420, TEAL); fit("DENTISTS", (340, 362, 500, 398), "arialbd.ttf", WHITE); fit("CHEMIST", (820, 362, 970, 398), "arialbd.ttf", WHITE)
S_PHA = cell(300, 420, 1024, 500, (196, 30, 38)); fit("alive", (350, 434, 440, 486), "arialbd.ttf", WHITE); fit("PHARMACY WAREHOUSE", (560, 446, 960, 476), "arialbd.ttf", WHITE)
S_318 = cell(0, 500, 300, 640, (232, 236, 242)); fit("318", (60, 512, 240, 590), "arialbd.ttf", (206, 34, 40)); fit("MULGRAVE", (40, 600, 260, 628), "timesbd.ttf", (206, 34, 40))
S_PHW = cell(300, 500, 600, 640, (206, 34, 40)); fit("PHARMACY", (330, 520, 570, 564), "arialbd.ttf", WHITE); fit("WAREHOUSE", (330, 578, 570, 622), "arialbd.ttf", WHITE)
S_Q = cell(600, 500, 760, 708, (128, 130, 133)); D.polygon([(606, 506), (754, 506), (754, 640), (680, 676), (606, 640)], fill=(112, 20, 36)); fit("AFL", (650, 514, 710, 540), "arialbd.ttf", WHITE); fit("Q", (634, 548, 726, 640), "ariblk.ttf", WHITE); D.rectangle([606, 676, 754, 702], fill=WHITE); fit("QUEENSLAND", (614, 682, 746, 696), "arialbd.ttf", (112, 20, 36))
def png(im): b = io.BytesIO(); im.save(b, "PNG"); return b.getvalue()
k.paint("cz_signs", tex=png(AT), rough=.7)

for n, c, r in (("cz_panel", (186, 189, 192), .85), ("cz_joint", (92, 94, 98), .9), ("cz_blue", (38, 72, 165), .7), ("cz_white", (232, 233, 233), .7), ("cz_roof", (176, 172, 162), .85), ("cz_awn", (150, 153, 156), .6),
                ("cz_dark", (34, 36, 40), .8), ("cz_pane", (30, 40, 48), .15), ("cz_teal", TEAL, .7), ("cz_red", (196, 30, 38), .7), ("cz_solar", (24, 32, 62), .25), ("cz_plant", (196, 198, 198), .7),
                ("cz_club", (128, 130, 133), .85), ("cz_membrane", (236, 236, 232), .8), ("cz_post", (104, 107, 110), .6), ("cz_galv", (158, 161, 163), .5), ("cz_slab", (168, 160, 146), .95), ("cz_soffit", (96, 97, 98), .9),
                ("cz_step", (150, 151, 150), .8), ("cz_canopy", (150, 149, 146), .7), ("cz_under", (128, 126, 122), .85), ("cz_char", (58, 62, 68), .75), ("cz_kerb", (176, 172, 164), .95)): k.paint(n, c, r)

# ---------------------------------------------------------------- 1. Spotlight, Tills Street (OpenStreetMap way 311533051; corners from the aerial)
Wc, Nc, Ec, Sc = (145.3, -28.3), (200., -73.), (223.7, -47.), (167., 0.); mid = np.mean([Wc, Nc, Ec, Sc], 0); far = lambda p, q: tuple(np.array(p) + (np.array(p) + np.array(q)) / 2 - mid)
H, B0 = 9.0, 6.7
def store_face(a, b, drains=False):
    w = Wall(a, b, tuple((np.array(a) + b) / 2 * 2 - mid)); n = max(1, round(w.L / 5.1)); st = w.L / n
    w.face("cz_joint", 0, w.L, 0, B0, -.07)
    for i in range(n): w.box("cz_panel", i * st + .02, (i + 1) * st - .02, 0, B0 - .15, -.06, 0)
    w.box("cz_white", 0, w.L, B0 - .16, B0, -.06, .05); w.box("cz_blue", 0, w.L, B0, H, -.06, .03); w.box("cz_white", -.05, w.L + .05, H, H + .1, -.35, .08)
    w.face("cz_roof", 0, w.L, H - .7, H, -.3)
    if drains:
        for s in np.arange(5.9, w.L - 1, 6.05):
            for d in (-.25, .25): w.box("cz_awn", s + d - .05, s + d + .05, .15, B0 - .55, .01, .11)
            w.box("cz_awn", s - .4, s + .4, B0 - .6, B0 - .22, .01, .28)
    return w
sw = store_face(Wc, Sc); se = store_face(Sc, Ec); store_face(Ec, Nc); store_face(Nc, Wc, True)
flat("cz_roof", [Wc, Nc, Ec, Sc], H - .65)
u, v = np.array([Nc[0] - Wc[0], Nc[1] - Wc[1]]) / 70.6, np.array([Sc[0] - Wc[0], Sc[1] - Wc[1]]) / 35.7
for s in np.arange(2.5, 70, 2.4):                                           # the roof's ribs run across, as in the aerial
    a = np.array(Wc) + u * s + v * .5; b = a + v * 34.7; k.add("cz_roof", beam((a[0], H - .62, a[1]), (b[0], H - .62, b[1]), .12, .1, Y), node="town")
for c, L in (((171., -30.), 7.), ((198., -45.), 6.)):                         # the two air units and their ducts
    c = np.array(c)
    for d, l, h in ((-2.2, 1.6, 1.5), (1.2, 1.2, 1.1), (3.6, 1.0, .8)): p = c + u * d; k.add("cz_plant", box((p[0], H - .6 + h / 2, p[1]), (u[0] * l, 0, u[1] * l), Y * h / 2, (v[0] * 1.1, 0, v[1] * 1.1)), node="town")
    p = c + v * 2.6; k.add("cz_plant", box((p[0], H - .2, p[1]), (u[0] * L / 2, 0, u[1] * L / 2), Y * .35, (v[0] * .35, 0, v[1] * .35)), node="town")
sw.face("cz_signs", 14.1, 25.0, B0 + .3, H - .25, .07, S_SPOT); se.face("cz_signs", 12.3, 21.5, B0 + .35, H - .3, .07, S_SPOT)
def awning(w, s0, s1, y=3.4):
    w.box("cz_awn", s0, s1, y, y + .16, 0, 1.5); w.box("cz_white", s0, s1, y + .16, y + .22, 1.4, 1.5)
    for s in np.arange(s0 + .6, s1, 5.1): k.add("cz_awn", beam(w.P(s, y + 1.75, 0), w.P(s, y + .16, 1.35), .05, .05), node="town")
awning(sw, 5.3, 37.2); awning(se, 0, 33.)
for f in (.20, .38, .55, .70, .84): s = f * 35.7; sw.box("cz_dark", s - .2, s + .2, 3.72, 4.05, 1.1, 1.4); k.add("cz_dark", beam(sw.P(s, 3.6, 1.2), sw.P(s, 3.75, 1.2), .06, .06), node="town")
sw.face("cz_signs", 6.1, 10.3, .25, 3.3, .05, S_NAVY); sw.face("cz_signs", 17.9, 21.8, .25, 3.2, .05, S_BARG); sw.face("cz_signs", 28.9, 31.4, .15, 3.2, .05, S_ORNG); sw.box("cz_white", 28.0, 28.85, 0, 2.1, .0, .06)
for s, m in ((1.6, S_NAVY), (5.0, S_ORNG), (18.8, S_ORNG)): se.face("cz_signs", s, s + 2.7, .6, 3.3, .05, m)
def shopfront(w, s0, s1, y0, y1, o=.04, bay=1.5, rail=None):
    """glass in a white frame"""
    w.face("cz_pane", s0, s1, y0, y1, o)
    n = max(1, round((s1 - s0) / bay))
    for i in range(n + 1): s = s0 + (s1 - s0) * i / n; w.box("cz_white", s - .04, s + .04, y0, y1, o, o + .06)
    for y in (y0, y1) + ((rail,) if rail else ()): w.box("cz_white", s0, s1, y - .04, y + .04, o, o + .06)
shopfront(se, 9., 17., .5, 3.2, rail=2.5); shopfront(se, 23., 32., .5, 3.2)
se.box("cz_slab", 0, 33., 0, .45, 0, 2.2)                                   # the ramped footway with its dark rail
for y in (.95, 1.45): se.box("cz_dark", 0, 33., y - .025, y + .025, 2.05, 2.1)
for s in np.arange(0, 33.1, 1.65): se.box("cz_dark", s - .025, s + .025, .45, 1.45, 2.05, 2.1)

# ---------------------------------------------------------------- the medical centre and pharmacy joined to it (block outline from the aerial)
A, Bc, Cc, Dc, Ee = (194.2, -20.), (238.3, 35.5), (274., 19.), (260., -3.5), (223.7, -47.); cen = np.mean([A, Bc, Cc, Dc, Ee], 0); h2 = 6.5
m = Wall(A, Bc, (190., 40.))
for a, b in ((Bc, Cc), (Cc, Dc), (Dc, Ee)):
    w = Wall(a, b, tuple((np.array(a) + b) / 2 * 2 - cen)); w.face("cz_panel", 0, w.L, 0, h2 - .3); w.box("cz_white", 0, w.L, h2 - .3, h2, -.25, .04)
flat("cz_roof", [A, Bc, Cc, Dc, Ee], h2 - .35)
m.box("cz_white", 0, 24.6, 3.2, h2, -.3, .05); m.face("cz_signs", 7.5, 21.5, 4.1, 6.3, .09, S_QXR); shopfront(m, .3, 24.3, .1, 3.2, -.1); m.face("cz_joint", 0, m.L, 0, h2, -.35)
for s0, s1, t in ((24.6, 42., S_DOC), (49.5, 70.9, S_DEN)): m.box("cz_teal", s0, s1, 4.0, h2, -.3, .05); m.face("cz_signs", s0 + .3, s1 - .3, 4.2, h2 - .15, .09, t); m.box("cz_dark", s0, s1, 3.55, 4.0, -.3, 1.6)
shopfront(m, 24.8, 41.8, .1, 3.5, -.1); m.face("cz_signs", 49.7, 70.6, .1, 3.5, -.05, S_PHA)
for s in (56., 62.): shopfront(m, s, s + 2.6, .1, 2.5, .0)
m.box("cz_panel", 42., 43.1, 0, 7.0, -.6, .7); m.box("cz_panel", 48.4, 49.5, 0, 7.0, -.6, .7)   # the grey portal with its curved head
ar = [(42. + 7.5 * i / 12, 7.0 + .95 * math.sin(math.pi * i / 12)) for i in range(13)]
for (s0, y0), (s1, y1) in zip(ar[:-1], ar[1:]):
    for o, g in ((.7, 1), (-.6, -1)): k.add("cz_panel", quad(m.P(s0, 4.0, o), m.P(s1, 4.0, o), m.P(s1, y1, o), m.P(s0, y0, o)), node="town")
    k.add("cz_white", quad(m.P(s0, y0, .75), m.P(s1, y1, .75), m.P(s1, y1, -.65), m.P(s0, y0, -.65)), node="town")
m.face("cz_signs", 43.0, 48.5, 4.3, 7.1, .76, S_THE); shopfront(m, 43.1, 48.4, .1, 3.9, -.1)
g_u, g_v = np.array([.6225, .7826]), np.array([.7826, -.6225])
for s0, n in ((6., 5), (30., 5)):                                            # solar panels, the north-east half of the roof
    for i in range(n):
        for j in range(3): p = np.array(A) + g_u * (s0 + i * 4.3) + g_v * (19. + j * 4.6); k.add("cz_solar", box((p[0], h2 - .1, p[1]), (g_u[0] * 1.95, 0, g_u[1] * 1.95), Y * .04, (g_v[0] * 2.05, 0, g_v[1] * 2.05)), node="town")
for q, l in (((210., -19.), 2.2), ((216., -14.), 1.8), ((243., 4.), 2.6), ((247., 9.), 2.0)): k.add("cz_plant", box((q[0], h2 + .4, q[1]), (g_u[0] * l, 0, g_u[1] * l), Y * .75, (g_v[0] * 1.2, 0, g_v[1] * 1.2)), node="town")
py = Wall((211., 52.4), (213.4, 51.4), (206., 44.))                         # the 318 Mulgrave pylon
py.box("cz_panel", 0, .45, 0, 9.2, -.3, .3); py.box("cz_panel", 2.15, 2.6, 0, 9.2, -.3, .3); py.box("cz_blue", -.35, 2.95, 8.6, 10.5, -.35, .35)
for f in (1, -1):
    w = py if f > 0 else Wall((213.4, 51.4), (211., 52.4), (218., 60.))
    w.face("cz_signs", -.2, 2.8, 8.75, 10.35, .37, S_318)
    for i, t in enumerate((S_SPOT, S_THE, S_QXR, S_PHW)): y = 7.3 - i * 1.25; w.box("cz_dark", .45, 2.15, y - .02, y + 1.1, -.12, .12); w.face("cz_signs", .47, 2.13, y, y + 1.08, .14, t)

# ---------------------------------------------------------------- the plain blocks that stood in for them
b = np.fromfile(BASE + "/buildings.bin", "<f4"); i = 0; keep = []; gone = 0; gone_poly = shapely.union_all([Polygon([Wc, Nc, Ec, Sc]), Polygon([A, Bc, Cc, Dc, Ee])])
while i < len(b):
    n = int(b[i]); e = b[i:i + 2 + 2 * n]; p = Polygon(e[2:].reshape(-1, 2)).buffer(0); i += 2 + 2 * n
    if p.intersection(gone_poly).area > .5 * p.area: gone += 1; print("block out", round(p.area), np.round(p.centroid.coords[0]))
    else: keep.append(e)
np.concatenate(keep).astype("<f4").tofile(OUT + "/buildings.bin")

# ---------------------------------------------------------------- the fence line: its radius by bearing, places and headings along it
C = np.array([-1.21, 3.69]); FV = np.concatenate([p.V.reshape(-1, 3) for p in k.find("fence", "mesh")])[:, [0, 2]] - C; fa = np.arctan2(FV[:, 1], FV[:, 0]); fr = np.hypot(*FV.T)
G = np.radians(np.arange(-180, 180, 1.)); R0 = np.array([np.median(fr[np.abs((fa - g + np.pi) % (2 * np.pi) - np.pi) < .03]) for g in G])
R = lambda a: np.interp((np.asarray(a) + np.pi) % (2 * np.pi) - np.pi, np.r_[G, np.pi], np.r_[R0, R0[0]])
def off(p): q = np.asarray(p, float) - C; return np.hypot(q[..., 0], q[..., 1]) - R(np.arctan2(q[..., 1], q[..., 0]))
ang = lambda x, z: math.atan2(z - C[1], x - C[0]); at = lambda a, o: C + np.stack([np.cos(a), np.sin(a)], -1) * (R(a) + o)[..., None]

# ---------------------------------------------------------------- 2. the club's pitch side: grey panel walls, the open bar under two pairs of white tents
in_club = lambda c: (c[:, 0] > -38.5) & (c[:, 0] < 42.5) & (c[:, 2] > 88) & (c[:, 2] < 125)
print("sails", k.drop("extras", "tent", lambda c: in_club(c)), "their posts", k.drop("extras", "steel_white", lambda c: in_club(c) & (c[:, 2] < 98.6)), "terrace", k.drop("extras", "conc_tread", lambda c: in_club(c) & (c[:, 2] < 97.6)))
k.drop("extras", "clad_teal"); k.drop("extras", "roof_club", lambda c: in_club(c) & (c[:, 1] > 9)); k.drop("extras", "roof_soffit", lambda c: in_club(c) & (c[:, 1] > 5.9))
for mt in ("fascia", "paint_white"): k.drop("extras", mt, lambda c: in_club(c) & (c[:, 1] > 8.9)); k.drop("extras", mt, lambda c: (c[:, 0] > -31) & (c[:, 0] < 42) & (c[:, 2] > 94) & (c[:, 2] < 104.45) & (c[:, 1] > 5.9) & (c[:, 1] < 6.6))
k.drop("extras", "club", lambda c: (c[:, 0] > -31) & (c[:, 0] < 42) & (c[:, 2] > 94) & (c[:, 2] < 104.45))
def lower(V):                                                                # its roof stands 6.7 m, not 9.3 (photo 04: nothing shows over the wall)
    s = (V[:, 0] > -39) & (V[:, 0] < 42) & (V[:, 2] > 92) & (V[:, 2] < 132); V[s & (V[:, 1] > 8.6), 1] -= 2.55; V[s & (V[:, 0] > 18) & (V[:, 1] > 7.75) & (V[:, 1] < 8.5), 1] -= .9; return V
for mt in ("roof_white", "roof_club", "roof_grey", "clad_grey", "fascia", "paint_white", "paint_grey", "steel_galv"):
    for p in k.find("extras", mt):
        if p.mat == mt and not mt.startswith("steel"): k.bend("extras", mt, lower); break
k.bend("extras", "steel_galv", lambda V: np.where(((V[:, 0] > -12) & (V[:, 0] < 3) & (V[:, 2] > 100) & (V[:, 2] < 120) & (V[:, 1] > 8.6))[:, None], V - [0, 2.55, 0], V))
CL = [(39.8, 90.7), (31.5, 92.75), (20.7, 95.4), (13.6, 96.6), (-3.9, 95.9), (-10.3, 94.3), (-27.9, 87.7), (-54.8, 97.5)]; TOP = 6.7
back = [(-54.8, 97.5), (-57.6, 101.8), (-54., 100.6), (-49.8, 97.9), (-46.8, 98.), (-46.8, 95.3), (-36.9, 93.8), (-30., 119.2), (-26.4, 124.), (-2.8, 116.6), (20., 112.4), (33.2, 107.6), (35.6, 104.6), (41., 95.8)]
flat("roof_club", CL + back[1:], TOP - .3, "club", uv=[[.1574, .0548], [-.0548, .1574]])
rg = [(-29.8, 112.7), (-1.7, 102.5), (6.1, 105.4), (40., 91.9)]; cap("cz_white", rg, TOP - .3, TOP - .18, .5, "club")   # its pale ridge line (aerial)
inside = (0., 110.)
def wallrun(a, b, y0, y1, mt="cz_club", t=.25):
    w = Wall(a, b, tuple(2 * (np.array(a) + b) / 2 - inside)); w.box(mt, 0, w.L, y0, y1, -t, 0, "club"); return w
q_ = wallrun(CL[0], CL[1], 0, TOP); q_.face("cz_signs", 3.4, 5.4, 3.0, 5.8, .05, S_Q, "club"); wallrun((41., 95.8), CL[0], 0, TOP); wallrun((35.6, 104.6), (41., 95.8), 0, TOP); wallrun((-57.6, 101.8), CL[7], 0, 6.4)
ww = wallrun(CL[6], CL[7], 0, 7.0)
for s in (1.8, 5.6, 9.9): ww.box("cz_post", s - .07, s + .07, .1, 5.6, 0, .13, "club"); ww.box("cz_post", s - .28, s + .28, 5.6, 6.15, 0, .3, "club")
for s in (14.6, 19.0, 23.5): ww.box("cz_joint", s - .025, s + .025, 0, 7.0, .0, .012, "club")
cap("cz_post", CL, TOP + .0, TOP + .08, .34, "club"); cap("cz_post", CL[6:], 7.0, 7.08, .34, "club")
FLOOR = .3
for a, b in zip(CL[1:6], CL[2:7]):                                           # the bar front: a deep grey band over a dark, glazed recess
    w = wallrun(a, b, 4.5, TOP); w.box("cz_soffit", 0, w.L, 4.42, 4.5, -3.4, 0, "club"); w.face("cz_soffit", -.4, w.L + .4, FLOOR, 4.42, -3.45, node="club")
    n = max(1, round(w.L / 2.2))
    for i in range(n): s = w.L * i / n; w.face("cz_pane", s + .08, s + w.L / n - .08, FLOOR + .1, 3.6, -3.35, node="club"); w.box("cz_post", s - .06, s + .06, FLOOR, 4.42, -3.4, -3.25, "club")
    n = max(1, round(w.L / 6.))
    for i in range(n + (b == CL[6])):
        s = min(w.L * i / n, w.L - .3); w.box("cz_club", s, s + .4, FLOOR, 4.5, -.4, 0, "club")
        for d in (-.16, .16): w.box("cz_post", s + .2 + d - .04, s + .2 + d + .04, 4.5, 5.7, 0, .08, "club")
        w.box("cz_post", s - .1, s + .5, 5.7, 6.05, 0, .2, "club")
for p, q in ((CL[1], CL[0]), (CL[6], CL[7])):                                # the recess's two ends
    d = np.array(q) - p; d /= np.linalg.norm(d); nn = np.array([-d[1], d[0]]); nn *= np.sign(nn @ (np.array(inside) - p)); wallrun(tuple(np.array(p) + nn * .1), tuple(np.array(p) + nn * 3.5), 0, 4.6)
aa = np.linspace(ang(39.2, 84.), ang(-28.2, 84.), 60); edge = at(aa, .3)      # the paved terrace between the fence and the bar
slab = Polygon(np.r_[edge, np.array(CL[6:0:-1]) + [0, 3.4], [CL[0]]]).buffer(0); flat("cz_slab", slab, FLOOR, "club")
for p, q in zip(edge[:-1], edge[1:]): k.add("cz_dark", quad((p[0], 0, p[1]), (q[0], 0, q[1]), (q[0], FLOOR, q[1]), (p[0], FLOOR, p[1])), node="club")
for e_, d_ in ((edge[0], CL[0]), (edge[-1], CL[6])): k.add("cz_dark", quad((e_[0], 0, e_[1]), (d_[0], 0, d_[1]), (d_[0], FLOOR, d_[1]), (e_[0], FLOOR, e_[1])), node="club")
rl = at(aa, .42)
for y, w in ((FLOOR + .1, .04), (FLOOR + 1.05, .06)):
    for p, q in zip(rl[:-1], rl[1:]): k.add("cz_galv", beam((p[0], y, p[1]), (q[0], y, q[1]), w, w, Y), node="club")
L_ = np.r_[0, np.cumsum(np.hypot(*np.diff(rl, axis=0).T))]
for j, s in enumerate(np.arange(0, L_[-1], .16)):
    p = np.array([np.interp(s, L_, rl[:, c]) for c in (0, 1)]); w = .06 if j % 12 == 0 else .018; k.add("cz_galv", beam((p[0], FLOOR, p[1]), (p[0], FLOOR + (1.1 if j % 12 == 0 else 1.03), p[1]), w, w, (1, 0, 0)), node="club")

def tents(x, z, L, Dp, eave=4.6, peak=7.0):
    """Three bays, a mast over each inner post line; its front edge square to the bearing of (x, z), .55 m behind the fence."""
    a = ang(x, z); o = np.array([math.cos(a), math.sin(a)]); t = np.array([-o[1], o[0]]); f0 = C + o * (R(a) + .55)
    P = lambda s, d, y: np.array([*(f0 + t * (s - L / 2) + o * d), y])[[0, 2, 1]]; X = [L / 3, 2 * L / 3]; r = Dp * .72
    def hgt(s, d):
        m_ = max(max(0., 1 - math.hypot((s - c) / 1.15, d - Dp / 2) / r) for c in X); bay = abs(math.sin(math.pi * s / (L / 3)))
        ed = min(d, Dp - d, s, L - s); return eave + (peak - eave) * m_ ** 1.7 + .22 * min(1., ed / 1.5) - .12 * bay * max(0., 1 - ed / 1.5)
    ns, nd = 48, 14; S = np.linspace(0, L, ns + 1); T = np.linspace(0, Dp, nd + 1); Z = np.array([[P(s, d, hgt(s, d)) for d in T] for s in S]); mt = "cz_membrane"
    for i_ in range(ns):
        for j_ in range(nd): k.add(mt, quad(Z[i_, j_], Z[i_ + 1, j_], Z[i_ + 1, j_ + 1], Z[i_, j_ + 1]), node="club")
    hem = lambda q: 3.0 + .38 * abs(math.sin(math.pi * q))
    for i_ in range(ns):
        q0, q1 = P(S[i_], 0, hem(S[i_] / (L / 3))), P(S[i_ + 1], 0, hem(S[i_ + 1] / (L / 3))); k.add(mt, quad(q0, q1, Z[i_ + 1, 0], Z[i_, 0]), node="club")
    for s_, r_ in ((0, 0), (L, ns)):
        for j_ in range(nd): q0, q1 = P(s_, T[j_], hem(T[j_] / Dp)), P(s_, T[j_ + 1], hem(T[j_ + 1] / Dp)); k.add(mt, quad(q0, q1, Z[r_, j_ + 1], Z[r_, j_]), node="club")
    for s in (0, L / 3, 2 * L / 3, L):
        k.add("cz_post", tube(P(s, .12, FLOOR), P(s, .05, eave - .05), .13, .09, 10), node="club"); k.add("cz_post", tube(P(s, Dp - .15, FLOOR), P(s, Dp - .15, eave), .09, .09, 8), node="club")
    for c in X: k.add("cz_membrane", tube(P(c, Dp / 2, peak - .25), P(c, Dp / 2, peak + .22), .16, .05, 8), node="club")
    return P
Pe = tents(5.6, 90., 18.4, 5.9); Pw = tents(-18.6, 86.5, 17.2, 4.1)
def sheet3(m_, a, b, c, d, th=.06):
    a, b, c, d = (np.array(q, float) for q in (a, b, c, d)); k.add(m_, quad(a, b, c, d), node="club"); k.add(m_, quad(a - Y * th, b - Y * th, c - Y * th, d - Y * th), node="club"); k.add(m_, quad(a, b, b - Y * .55, a - Y * .55), node="club")
sheet3("cz_membrane", Pe(18.4, .3, 3.9), Pw(0, .3, 3.9), Pw(0, 3.9, 4.6), Pe(18.4, 5.6, 4.6)) if np.hypot(*(Pe(18.4, 0, 0) - Pw(0, 0, 0))[[0, 2]]) < np.hypot(*(Pe(0, 0, 0) - Pw(17.2, 0, 0))[[0, 2]]) else sheet3("cz_membrane", Pe(0, .3, 3.9), Pw(17.2, .3, 3.9), Pw(17.2, 3.9, 4.6), Pe(0, 5.6, 4.6))
e_ = max((Pe(0, 0, 0), Pe(18.4, 0, 0)), key=lambda p: p[0]); s_ = 0 if e_[0] == Pe(0, 0, 0)[0] else 18.4
a_, b_, t_ = Pe(s_, .3, 4.5), Pe(s_, 5.6, 4.6), np.array([21.2, 4.1, 93.2]); k.add("cz_membrane", np.array([[a_, t_, b_]]), node="club"); k.add("cz_post", tube((21.2, FLOOR, 93.2), (21.2, 4.2, 93.2), .08, .07, 8), node="club")
aw = Wall(CL[1], CL[2], (26., 80.)); aw.box("cz_post", 2.6, 10.6, 3.95, 4.12, 0, 3.0, "club")
for s in (2.8, 10.4): aw.box("cz_galv", s - .07, s + .07, FLOOR, 3.95, 2.75, 2.9, "club")

# ---------------------------------------------------------------- 3a. the open stand beside the club (the model had a white shed there): ten rows, three blocks
print("shed", k.drop("extras", "shed"), [k.drop("extras", mt, lambda c: (c[:, 0] > 41.2) & (c[:, 0] < 67) & (c[:, 2] > 70) & (c[:, 2] < 92.5) & (c[:, 1] > 3)) for mt in ("fascia", "paint_white", "roof_white", "roof_soffit")])
st = Wall((61.0, 71.9), (41.9, 83.7), (45., 70.)); N, RUN, RISE, Y0 = 10, .75, .30, .42; AIS = [(.23, 1.2), (.80, 1.2)]; seats = {}
def leg(p):                                                                   # two crossed plates, open at the ends
    for d in ((.035, 0, 0), (0, 0, .035)): d = np.array(d); k.add("cz_galv", quad(p - d, p + d, p + d + Y * .38, p - d + Y * .38), node="club")
def seat(name, p, f): seats.setdefault(name, []).append([f[2], 0, f[0], p[0], 0, 1, 0, p[1], -f[0], 0, f[2], p[2]])
for r in range(N):
    y, o = Y0 + r * RISE, -r * RUN; st.box("cz_step", 0, st.L, y - .1, y, o - RUN, o, "club"); st.box("cz_step", 0, st.L, y - RISE, y - .1, o - .04, o, "club")
    for i, s in enumerate(np.arange(.35, st.L - .3, .5)):
        if any(abs(s - f * st.L) < w / 2 + .22 for f, w in AIS): continue
        seat({0: "s_grey", 1: "s_teal", 2: "s_grey", 3: "s_gold", 4: "s_teal"}[(i + 2 * r) % 5], st.P(s, y, o - RUN), st.n); leg(st.P(s, y, o - .3))
    for f, w in AIS:
        if r: st.box("cz_step", f * st.L - w / 2, f * st.L + w / 2, y - RISE / 2 - .02, y - RISE / 2 + .0, o, o + .3, "club")
yt, ob = Y0 + (N - 1) * RISE, -N * RUN
for s in np.linspace(.1, st.L - .1, 9):
    k.add("cz_galv", beam(st.P(s, 0, ob + .08), st.P(s, yt + 1.05, ob + .08), .08, .08), node="club"); k.add("cz_galv", beam(st.P(s, .1, -.1), st.P(s, yt - .2, ob + .1), .08, .14), node="club"); k.add("cz_galv", beam(st.P(s, 0, ob / 2), st.P(s, Y0 + yt / 2 - .35, ob / 2), .08, .08), node="club")
for y in (.55, 1.05): st.box("cz_galv", 0, st.L, yt + y - .025, yt + y + .025, ob + .05, ob + .1, "club")
for s in (.03, st.L - .03):
    for h in (.55, 1.05): k.add("cz_galv", beam(st.P(s, Y0 + h, -.05), st.P(s, yt + h, ob + .1), .05, .05), node="club")
    for r in range(0, N, 3): k.add("cz_galv", beam(st.P(s, Y0 + r * RISE - .1, -r * RUN - .1), st.P(s, Y0 + r * RISE + 1.05, -r * RUN - .1), .05, .05), node="club")

# ---------------------------------------------------------------- 3b. chairs along the fence: two rows on a kerb, grass behind them (photos 03, 04, 06)
old = {n: np.fromfile(BASE + "/seats_s_%s.bin" % n, "<f4").reshape(-1, 12) for n in ("blue", "gold", "grey", "maroon", "orange", "teal")}
bd = np.concatenate([old["gold"], old["maroon"], old["teal"][np.abs(old["teal"][:, 7] - .15) < .01]]); bp = bd[:, [3, 11]] + bd[:, [2, 10]] * .45; ba = np.sort(np.arctan2(bp[:, 1] - C[1], bp[:, 0] - C[0]))
near = lambda c, d: np.array([np.hypot(*(bp - q).T).min() < d for q in c[:, [0, 2]]])
ro = lambda c: off(c[:, [0, 2]])
print("old chairs", len(bd), "their posts", k.drop("seat_posts", "", lambda c: (c[:, 1] < .75) & near(c, .33)), "kerbs", k.drop("extras", "conc_kerb", lambda c: (c[:, 1] < .22) & (ro(c) < 3) & (ro(c) > .2) & near(c, 1.5)))
club_arc = (ang(40.3, 82.), ang(-29.5, 82.))
for p in list(k.find("ground", "paving")):                                    # the photos have grass right up to the kerb, no path
    c = p.V.mean(1); a_ = np.arctan2(c[:, 2] - C[1], c[:, 0] - C[0]); go = p.keep & (ro(c) < 3.8) & near(c, 6.5) & ~((a_ > club_arc[0]) & (a_ < club_arc[1]))
    V = p.V[go].copy(); p.keep &= ~go; k.add("grass", V, V[:, :, [0, 2]] / 12., "ground"); print("path to grass", len(V))
gaps = [ba[i:i + 2] for i in range(len(ba) - 1) if ba[i + 1] - ba[i] > .05]; cuts = [ba[0]] + [g for q in gaps for g in q] + [ba[-1]]; runs = [(cuts[i], cuts[i + 1]) for i in range(0, len(cuts), 2)]
if ba[0] + 2 * np.pi - ba[-1] < .05: runs[0] = (runs.pop()[0] - 2 * np.pi, runs[0][1])
arc = [(a, b) for a, b in runs]; print("runs", [(round(math.degrees(a)), round(math.degrees(b))) for a, b in arc])
BL = [(ang(68.8, 50.9), ang(38.1, 81.8)), (ang(-81., -36.), ang(-60., -65.))]; post = []; ALU = shapely.MultiPoint(np.concatenate([p.V.reshape(-1, 3) for p in k.find('extras', 'alu')])[:, [0, 2]]).convex_hull
def isblue(a): a = (a + math.pi) % (2 * math.pi) - math.pi; return any(x <= a <= y for x, y in (sorted(q) for q in BL))
for a0, a1 in arc:
    g = np.linspace(a0, a1, max(8, int((a1 - a0) * 85 / .5))); inc = ~((g > club_arc[0]) & (g < club_arc[1])); segs = np.split(g[inc], np.flatnonzero(np.diff(g[inc]) > .02) + 1)
    for h in segs:
        if len(h) < 6: continue
        ln = at(h, 1.55); L = np.r_[0, np.cumsum(np.hypot(*np.diff(ln, axis=0).T))]; n = max(1, round((L[-1] + 1) / 12.)); rl_ = (L[-1] + 1) / n
        for i in range(n):
            s0, s1 = i * rl_, i * rl_ + rl_ - 1.; an = np.interp(np.linspace(s0, s1, 9), L, h); I, O_ = at(an, .62), at(an, 2.75); O_ = np.array([at(np.array(q), 1.95) if ALU.distance(Point(z)) < .6 else z for q, z in zip(an, O_)])
            for j in range(8):
                p = [np.array([q[0], y, q[1]]) for q in (I[j], I[j + 1], O_[j + 1], O_[j]) for y in (0., .15)]
                k.add("cz_kerb", quad(p[1], p[3], p[5], p[7]), node="club"); k.add("cz_kerb", quad(p[0], p[2], p[3], p[1]), node="club"); k.add("cz_kerb", quad(p[4], p[6], p[7], p[5]), node="club")
            for j in (0, 8): k.add("cz_kerb", quad((*I[j], 0), (*O_[j], 0), (*O_[j], .15), (*I[j], .15))[:, :, [0, 2, 1]], node="club")
            for o in (1.55, 2.43):
                m_ = int((s1 - s0 - .3) / .54)
                for j in range(m_):
                    a = float(np.interp(s0 + .42 + j * .54, L, h)); p = at(np.array(a), o)
                    if ALU.distance(Point(p)) < .55: continue
                    q0, q1 = at(np.array([a - .004, a + .004]), o); t = (q1 - q0) / np.linalg.norm(q1 - q0); f = np.array([-t[1], 0, t[0]]); f *= -np.sign(f[[0, 2]] @ (p - C))
                    seat("s_blue" if isblue(a) else str(rng.choice(["s_teal", "s_gold", "s_maroon"], p=[.5, .25, .25])), (p[0], .15, p[1]), f); q = p + f[[0, 2]] * .45; post.append((q[0], q[1], f))
for x, z, f in post:                                                          # one steel leg a chair, as the model's others
    leg(np.array([x, .15, z]))

# ---------------------------------------------------------------- 3c. the stands' seats: grey-green, gold and maroon (photos 03, 04), not blue and orange
sd = np.concatenate([old["blue"], old["orange"], old["grey"], old["teal"][np.abs(old["teal"][:, 7] - .15) >= .01]]); go = (sd[:, 3] > -31) & (sd[:, 3] < 38) & (sd[:, 11] > 90.5); print("seats under the old sails out", int(go.sum()))
pp = sd[go][:, [3, 11]] + sd[go][:, [2, 10]] * .45
if len(pp): print("their posts", k.drop("seat_posts", "", lambda c: (c[:, 2] > 90) & (c[:, 0] > -31) & np.array([np.hypot(*(pp - q).T).min() < .33 for q in c[:, [0, 2]]])))
sd = sd[~go]; pick = rng.choice(3, len(sd), p=[.55, .25, .20])
for i, n in enumerate(("s_teal", "s_gold", "s_maroon")): seats.setdefault(n, []).extend(sd[pick == i].tolist())
import glob
for n in ("blue", "gold", "grey", "maroon", "orange", "teal"): np.array(seats.get("s_" + n, np.zeros((0, 12))), "<f4").reshape(-1, 12).tofile(OUT + "/seats_s_%s.bin" % n)
if not seats.get("s_orange"):                                                 # its file stays in use: half the gold ones
    g_ = np.array(seats["s_gold"], "<f4"); g_[::2].tofile(OUT + "/seats_s_orange.bin"); g_[1::2].tofile(OUT + "/seats_s_gold.bin")
print({n: os.path.getsize(OUT + "/seats_s_%s.bin" % n) // 48 for n in ("blue", "gold", "grey", "maroon", "orange", "teal")})

# ---------------------------------------------------------------- the entrance pavilion: photo 05 has a pale grey roof edge, a grey lined ceiling, charcoal walls
pv = lambda c: (c[:, 0] > -24) & (c[:, 0] < 4.5) & (c[:, 2] < -118)
print("pavilion", k.move("extras", "paint_black", lambda c: pv(c) & (c[:, 1] > 5.2), "cz_canopy"), k.move("extras", "paint_black", lambda c: pv(c) & (c[:, 1] <= 5.2), "cz_char"), k.move("extras", "soffit_dark", pv, "cz_under"))
k.save(OUT + "/cazalys.glb")
