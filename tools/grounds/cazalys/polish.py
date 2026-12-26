"""Cazaly's Stadium, December 2026 polish: the Spotlight store and the medical centre over Tills Street, the club's pitch side as it stands today,
the open stand beside it, the seats in the photos' colours, two rows of chairs along the fence. python polish.py BASE_DIR OUT_DIR

Measured off: Wikimedia Commons photos of 21 December 2022 (Cazalys Stadium 2022 01-13; the camera of 04 solved on 12 plan points, 3 px), Google Street View
of July 2025 and October 2023 (Tills Street, Earl Street), the Esri aerial and the OpenStreetMap outlines. Model metres: x east, y up, z south.
"""
import io, json, math, os, sys
import numpy as np, shapely
from PIL import Image, ImageDraw, ImageFont
from shapely.geometry import Point, Polygon
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE)]
from glbkit import Kit, quad, box, beam, tube, pipe
sys.path[:0] = [os.path.join(os.path.dirname(HERE), "terrain")]
import terrain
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
                ("cz_step", (150, 151, 150), .8), ("cz_canopy", (150, 149, 146), .7), ("cz_under", (128, 126, 122), .85), ("cz_char", (58, 62, 68), .75), ("cz_kerb", (176, 172, 164), .95), ("cz_lip", (204, 200, 190), .95)): k.paint(n, c, r)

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

# ---------------------------------------------------------------- the lawn's bank: the land's own shape (5 m LiDAR, tools/grounds/terrain), its edge at the height the photos show
LID = terrain.load("cazalys")
def by(a, tab): return np.interp(np.degrees((np.asarray(a, float) + np.pi) % (2 * np.pi) - np.pi), [t[0] for t in tab], [t[1] for t in tab])
ROW0, ROW1 = math.radians(-104.4), math.radians(61.9)                          # the two rows run from here to here (aerial)
STAIRS = [math.radians(v) for v in (-102., -92.3, -82.2, -72.2, -61.7, -51., -40.1, -29.2, -18.2, -7.2, 3.4, 13.7, 23.9, 33.7, 43.7, 53.3)]
lip = lambda a: by(a, ((-109.5, 0.), (-107., .45), (-104.4, 1.1), (-100., 1.16), (10., 1.16), (25., 1.05), (36., .97), (61.9, .92), (63.4, .1), (64., 0.)))
def lawn(p):
    """Height of the lawn at plan points (n, 2) outside the rows."""
    p = np.asarray(p, float).reshape(-1, 2); q = p - C; a = np.arctan2(q[:, 1], q[:, 0]); o = off(p); e = at(a, 3.0); g = lambda t: LID.height(t[:, 0], -t[:, 1])
    kk = by(a, ((-110., .3), (-100., 1.1), (10., 1.1), (36., .8), (43., .6), (47., 0.))); A_ = lip(a) + (g(p) - g(e)) * kk; far_ = np.where(np.degrees(a) > 20, 0., np.maximum(g(p) + .5, -.3))
    ws = by(a, ((21., 0.), (28., 1.), (45., 1.), (50., 0.))); ts = np.clip((o - 3) / 5, 0, 1); ts = ts * ts * (3 - 2 * ts); A_ = A_ * (1 - ws) + (lip(a) * (1 - ts) + (g(p) + .65) * ts) * ws        # photo 03: its camera and its hut stand on the land's own height, .65 over the oval's
    s0, s1 = by(a, ((-20., 14.), (12., 16.), (20., 13.), (22., 13.), (27., 18.), (45., 18.), (50., 13.))), by(a, ((-20., 22.), (12., 26.), (20., 17.5), (22., 17.5), (27., 22.), (45., 22.), (50., 17.5))); w = np.clip((o - s0) / (s1 - s0), 0, 1); w = w * w * (3 - 2 * w)
    h = A_ * (1 - w) + far_ * w; i = np.clip((o - .4) / 2.6, 0, 1); return np.where(o < 3, lip(a) * i * i * (3 - 2 * i), h)
half = lambda a: .75 / (R(a) + 2.)                                            # the landing cut into the lawn; the flight between the seats is a seat wide
flight = lambda a: .38 / (R(a) + 2.)
def bank():
    ga = np.unique(np.round(np.r_[np.radians(np.arange(-109.5, 64.01, .75)), ROW0, ROW1, [v + s * (half(v) + d) for v in STAIRS for s in (-1, 1) for d in (0., )]], 7)); ga = ga[np.r_[True, np.diff(ga) > 2e-4]]
    go = np.array([.4, 1., 1.7, 2.4, 3., 3.85, 5., 6.5, 8., 9.5, 11., 12.5, 14., 15.5, 17., 18.5, 20., 22., 24., 27., 30., 34., 38., 42.]); GA, GO = np.meshgrid(ga, go, indexing="ij"); X = at(GA.ravel(), GO.ravel()); H = lawn(X).reshape(GA.shape); X = X.reshape(GA.shape + (2,))
    P = np.stack([X[..., 0], H, X[..., 1]], -1); d = .4; hx = (lawn(X.reshape(-1, 2) + [d, 0]) - lawn(X.reshape(-1, 2) - [d, 0])) / (2 * d); hz = (lawn(X.reshape(-1, 2) + [0, d]) - lawn(X.reshape(-1, 2) - [0, d])) / (2 * d)
    N_ = np.stack([-hx, np.ones(len(hx)), -hz], -1); N_ /= np.linalg.norm(N_, axis=1, keepdims=True); N_ = N_.reshape(P.shape); T_ = []; NN = []
    for i in range(len(ga) - 1):
        m = (ga[i] + ga[i + 1]) / 2; inrow = ROW0 < m < ROW1; notch = any(abs(m - v) < half(v) for v in STAIRS)
        for j in range(len(go) - 1):
            if inrow and (go[j + 1] <= 3.01 or (notch and go[j + 1] <= 3.86)): continue
            c = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            if max(H[q] for q in c) < -.02: continue
            for t in ((0, 1, 2), (0, 2, 3)):
                V = np.array([P[c[q]] for q in t]); n = np.array([N_[c[q]] for q in t])
                if np.cross(V[1] - V[0], V[2] - V[0])[1] < 0: V, n = V[::-1], n[::-1]
                T_.append(V); NN.append(n)
    T_ = np.array(T_); k.new.setdefault(("ground", "grass", False), []).append((T_, np.array(NN), T_[:, :, [0, 2]] / 12., None)); print("bank", len(T_), "triangles, highest", H.max().round(2))
def strip(mt, tab, w):                                                        # a path along the top of the bank (aerial), laid on it
    aa_ = np.radians(np.arange(tab[0][0], tab[-1][0] + .01, .75)); oi = by(aa_, tab)
    for j in range(3):
        a0_, b0_ = at(aa_, oi + w * j / 3), at(aa_, oi + w * (j + 1) / 3); A3, B3 = (np.c_[q[:, 0], np.maximum(lawn(q), -.01) + .05, q[:, 1]] for q in (a0_, b0_))
        for i in range(len(aa_) - 1): q = quad(A3[i], A3[i + 1], B3[i + 1], B3[i]); q = q if np.cross(q[0][1] - q[0][0], q[0][2] - q[0][0])[1] > 0 else q[:, ::-1]; k.add(mt, q, q[:, :, [0, 2]] / 4., "ground")
def lift(x0, x1, z0, z1):                                                     # what stands on the bank goes up with it, its feet to the grass under each
    hc = float(lawn([((x0 + x1) / 2, (z0 + z1) / 2)])[0])
    def f(V):
        s = (V[:, 0] > x0) & (V[:, 0] < x1) & (V[:, 2] > z0) & (V[:, 2] < z1)
        if s.any(): ft = s & (V[:, 1] < .08); V[s & ~ft, 1] += hc; V[ft, 1] = lawn(V[ft][:, [0, 2]]) - .06
        return V
    for nd in ("extras", "towers"): k.bend(nd, "", f)
    print("lifted", round(hc, 2), "at", round((x0 + x1) / 2), round((z0 + z1) / 2))
bank(); strip("paving", ((-61., 17.8), (-50., 16.4), (-40., 15.7), (-30., 16.5), (-24.5, 18.4)), 2.2); strip("paving", ((-81., 17.9), (-75., 18.4), (-70., 19.2), (-66., 20.8)), 3.6)
for q_ in ((-3.5, 18.5, -109.5, -92.5), (19.5, 33., -91., -82.), (42.5, 49., -77., -70.), (78.5, 85., -28., -21.), (89.5, 108.5, -12.5, 7.5), (85.5, 92., 32., 39.), (67.4, 72.6, 63., 68.6)): lift(*q_)

# ---------------------------------------------------------------- the ground's fence: chain wire the grass shows through, a round top rail, thin posts (photos 03, 04, 06)
for mt in ("mesh", "steel_galv"): print("old fence", mt, k.drop("fence", mt))
yy, xx = np.mgrid[0:256, 0:256] + .5; dg = np.minimum(np.abs((xx + yy + 32) % 64 - 32), np.abs((xx - yy + 32) % 64 - 32)) / math.sqrt(2); W4 = np.zeros((256, 256, 4), np.uint8); W4[..., :3] = (40, 50, 46); W4[..., 3] = np.clip((3.4 - dg) * 255, 0, 255)
_b = io.BytesIO(); Image.fromarray(W4).save(_b, "PNG"); k.paint("cz_wire", tex=_b.getvalue(), rough=.8); k.j["materials"][-1]["alphaMode"] = "BLEND"
k.paint("cz_rail", (188, 191, 189), .5); k.paint("cz_fpost", (92, 97, 95), .6)
fa_ = np.radians(np.arange(-180, 180, 1.)); fp = at(fa_, 0.); n_ = len(fp); Lf = np.r_[0, np.cumsum(np.hypot(*(np.roll(fp, -1, 0) - fp).T))]; Lf *= round(Lf[-1] / .26) * .26 / Lf[-1]
for i in range(n_):
    p, q = fp[i], fp[(i + 1) % n_]; k.add("cz_wire", quad((p[0], .04, p[1]), (q[0], .04, q[1]), (q[0], 1.1, q[1]), (p[0], 1.1, p[1])), [[(Lf[i] / .26, 1.1 / .26), (Lf[i + 1] / .26, 1.1 / .26), (Lf[i + 1] / .26, .04 / .26)], [(Lf[i] / .26, 1.1 / .26), (Lf[i + 1] / .26, .04 / .26), (Lf[i] / .26, .04 / .26)]], "fence")
k.add("cz_rail", pipe(np.c_[fp[:, 0], np.full(n_, 1.125), fp[:, 1]], .024, 8, True), node="fence")
fl = np.r_[fp, fp[:1]]
for s in np.arange(0, Lf[-1] - 1., Lf[-1] / round(Lf[-1] / 2.14)): x_, z_ = (float(np.interp(s, Lf, fl[:, c])) for c in (0, 1)); k.add("cz_fpost", tube((x_, -.02, z_), (x_, 1.18, z_), .032, .032, 7), node="fence"); k.add("cz_fpost", box((x_, 1.18, z_), (.03, 0, 0), (0, .006, 0), (0, 0, .03)), node="fence")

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
st = Wall((61.0, 71.9), (41.9, 83.7), (45., 70.), .94); N, RUN, RISE, Y0 = 10, .75, .30, .42; AIS = [(.23, 1.2), (.80, 1.2)]; seats = {}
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
arc = [(a, min(b, math.radians(-131.))) for a, b in runs if a < math.radians(-131.)]   # on the paving in the north-west; the lawn's own rows are below
print("runs", [(round(math.degrees(a)), round(math.degrees(b))) for a, b in arc])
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
# the lawn's two rows: steps going down from the lawn's edge to a walk along the fence, little stairs of five steps between them (photos 03, 04, 06; aerial)
tt = lambda a: np.clip((np.degrees(a) - 15.) / 21., 0, 1); back_ = lambda a: lip(a) - .56 - .1 * tt(a); front_ = lambda a: np.maximum(.05, back_(a) - .36); low = []
def ringbox(m_, a0, a1, o0, o1, top, bot=-.03):
    """A solid along the fence between two bearings and two distances from it; top a height or a height by bearing."""
    aa_ = np.linspace(a0, a1, max(2, int(math.ceil(abs(a1 - a0) * 57.3 / 1.5)) + 1)); t_ = np.broadcast_to(top(aa_) if callable(top) else top, aa_.shape); I_, O_ = at(aa_, o0), at(aa_, o1); v = lambda q, y: np.array([q[0], y, q[1]])
    for i in range(len(aa_) - 1):
        a_, b_, c_, d_ = I_[i], I_[i + 1], O_[i + 1], O_[i]; k.add(m_, quad(v(a_, t_[i]), v(d_, t_[i]), v(c_, t_[i + 1]), v(b_, t_[i + 1])), node="club"); k.add(m_, quad(v(a_, bot), v(a_, t_[i]), v(b_, t_[i + 1]), v(b_, bot)), node="club"); k.add(m_, quad(v(d_, bot), v(c_, bot), v(c_, t_[i + 1]), v(d_, t_[i])), node="club")
    for i in (0, -1): k.add(m_, quad(v(I_[i], bot), v(O_[i], bot), v(O_[i], t_[i]), v(I_[i], t_[i])), node="club")
WALK = .03; ringbox("cz_kerb", ROW0, ROW1, .1, .85, WALK); ends = [ROW0] + [v + s * flight(v) for v in STAIRS for s in (-1, 1)] + [ROW1]; nrow = 0
for a0, a1 in zip(ends[::2], ends[1::2]):
    ringbox("cz_kerb", a0, a1, .85, 1.85, front_); ringbox("cz_kerb", a0, a1, 1.85, 2.86, back_); m_ = (a0 + a1) / 2; ringbox("cz_lip", a0 + (half(a0) - flight(a0)) * (a0 > ROW0), a1 - (half(a1) - flight(a1)) * (a1 < ROW1), 2.86, 3.0, lambda a: lip(a) + .02)
    for o, y_ in ((1.66, front_), (2.68, back_)):
        n = int((a1 - a0) * (R((a0 + a1) / 2) + o) / .47); w = (a1 - a0) / n; s0 = (a0 + a1) / 2 - w * (n - 1) / 2
        for j in range(n):
            a = s0 + j * w; p = at(np.array(a), o); q0, q1 = at(np.array([a - .004, a + .004]), o); t = (q1 - q0) / np.linalg.norm(q1 - q0); f = np.array([-t[1], 0, t[0]]); f *= -np.sign(f[[0, 2]] @ (p - C)); y = float(y_(a)); nrow += 1
            seat("s_blue" if a > math.radians(33.9) else str(rng.choice(["s_teal", "s_gold", "s_maroon"], p=[.5, .25, .25])), (p[0], y, p[1]), f); q = p + f[[0, 2]] * .3; low.append((q[0], y, q[1]))
for v in STAIRS:
    a0, a1, L_1 = v - half(v), v + half(v), float(lip(v)); r_ = (L_1 - WALK) / 5
    g_ = flight(v)
    for i, (o0, o1) in enumerate(((2.86, 3.75), (2.2, 2.86), (1.52, 2.2), (.85, 1.52)), 1): ringbox("cz_lip", a0 if i == 1 else v - g_, a1 if i == 1 else v + g_, o0, o1, L_1 - i * r_)
    e_ = .1 / (R(v) + 3); ringbox("cz_lip", a0 - e_ * .0, a1, 3.75, 3.87, L_1 + .02)
    for s in (a0, a1 - e_): ringbox("cz_lip", s, s + e_, 2.86, 3.75, L_1 + .02)
for a_, s_ in ((ROW0, -1), (ROW1, 1)):                                          # the rows' two ends: a low wall going down with the steps
    d = .14 / (R(a_) + 2) * s_
    for o0, o1, y in ((.85, 1.85, float(front_(a_)) + .3), (1.85, 3.0, float(lip(a_)) + .05)): ringbox("cz_kerb", min(a_, a_ + d), max(a_, a_ + d), o0, o1, y)
print("lawn chairs", nrow)
for x, y, z in low: leg(np.array([x, y, z]))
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

# ---------------------------------------------------------------- the entrance: photo 05, its camera solved on the six light towers, the roof's corners and the aerial's paving (5 px); lengths a along the roof's front edge from its east corner, n in under the roof
from scipy.spatial import cKDTree
pv = lambda c: (c[:, 0] > -24.6) & (c[:, 0] < 5.) & (c[:, 2] < -118) & (c[:, 2] > -139)
print("old pavilion out", k.drop("extras", "", pv)); LB = k.find("ground", "grass")
A0 = np.array([4.3, 0, -134.0]); DA = np.array([-24.8, 0, -2.4]); DA /= np.linalg.norm(DA); NA = np.array([DA[2], 0, -DA[0]]); NA *= np.sign(NA[2]); LA, DN = 24.9, 10.9
pa = lambda a, n, y: A0 + DA * a + NA * n + Y * y
ce = lambda n: 4.32 - .118 * n                                                   # the lined ceiling falls to the back; the roof's front lip is .26 deep
def pbox(m, a0, a1, n0, n1, y0, y1): k.add(m, box(pa((a0 + a1) / 2, (n0 + n1) / 2, (y0 + y1) / 2), DA * (a1 - a0) / 2, Y * (y1 - y0) / 2, NA * (n1 - n0) / 2), node="club")
def slab(m, a0, a1, n0, n1, f, up): q = [pa(a0, n0, f(n0)), pa(a1, n0, f(n0)), pa(a1, n1, f(n1)), pa(a0, n1, f(n1))]; k.add(m, quad(*q) if (np.cross(q[1] - q[0], q[2] - q[0])[1] > 0) == up else quad(*q[::-1]), node="club")
for n_, c_, r_ in (("cz_edge", (105, 104, 104), .6), ("cz_wall5", (67, 66, 66), .8), ("cz_beam5", (24, 28, 35), .7), ("cz_black", (18, 20, 23), .6), ("cz_word", (168, 164, 150), .5), ("cz_lamp", (206, 206, 198), .5), ("cz_line", (70, 69, 67), .9), ("cz_seal", (150, 98, 74), .9),
                   ("cz_band", (138, 129, 117), .95), ("cz_asph", (74, 75, 77), .95), ("cz_pot", (36, 48, 108), .6), ("cz_soil", (74, 58, 46), .95)): k.paint(n_, c_, r_)
RT = lambda n: ce(n) + .26 - .012 * n; slab("cz_edge", 0, LA, 0, DN, RT, True); slab("cz_under", 0, LA, 0, DN, ce, False)
for q in ((pa(0, 0, ce(0)), pa(LA, 0, ce(0)), pa(LA, 0, RT(0)), pa(0, 0, RT(0))), (pa(LA, DN, ce(DN)), pa(0, DN, ce(DN)), pa(0, DN, RT(DN)), pa(LA, DN, RT(DN))), (pa(0, DN, ce(DN)), pa(0, 0, ce(0)), pa(0, 0, RT(0)), pa(0, DN, RT(DN))), (pa(LA, 0, ce(0)), pa(LA, DN, ce(DN)), pa(LA, DN, RT(DN)), pa(LA, 0, RT(0)))): k.add("cz_edge", quad(*q), node="club")
for a in np.arange(1.35, LA, 1.262): slab("cz_line", a - .012, a + .012, .05, DN - .05, lambda n: ce(n) - .014, False)          # its sheets' joints
for i, n in enumerate((2.0, 4.4, 6.8, 9.2)): slab("cz_line", .05, LA - .05, n - .01, n + .01, lambda n_: ce(n_) - .014, False)
for a in 12.65 + np.arange(-2, 3) * 1.58: slab("cz_lamp", a - .14, a + .14, 2.24, 2.36, lambda n: ce(n) - .025, False)
for a in (3.2, 6.4, 9.55, 15.85, 19.0, 22.2):
    for n in (.72, 4.9, 8.4):
        if 7. < a < 18.3 and n > 3: continue
        t = np.linspace(0, 2 * np.pi, 9)[:-1]; R_ = [pa(a + .09 * math.cos(v), n + .09 * math.sin(v), ce(n + .09 * math.sin(v)) - .025) for v in t]
        for i in range(1, 7): k.add("cz_lamp", np.array([[R_[0], R_[i], R_[i + 1]]]) if np.cross(R_[i] - R_[0], R_[i + 1] - R_[0])[1] < 0 else np.array([[R_[0], R_[i + 1], R_[i]]]), node="club")
# the ticket office: dark wall, a deeper band over it up to the ceiling, one long pair of shutters with a sill, the name in cut letters, three raking struts
a0, a1, nf, nb = 7.76, 17.84, 3.85, 7.05; pbox("cz_wall5", a0, a1, nf + .12, nb, 0, 2.52); s0, s1, sy0, sy1 = 9.34, 16.25, 1.0, 2.11
for q in ((a0, s0, 0, 2.52), (s1, a1, 0, 2.52), (s0, s1, 0, sy0), (s0, s1, sy1, 2.52)): pbox("cz_wall5", q[0], q[1], nf, nf + .12, q[2], q[3])
sm = (s0 + s1) / 2; pbox("cz_black", sm - .04, sm + .04, nf + .02, nf + .12, sy0, sy1); pbox("cz_lamp", s0 - .04, s1 + .04, nf - .07, nf + .1, sy0 - .05, sy0)
for u0, u1 in ((s0, sm - .04), (sm + .04, s1)):
    for i in range(14): h = (sy1 - sy0) / 14; y = sy0 + i * h; q = [pa(u0, nf + .055, y), pa(u1, nf + .055, y), pa(u1, nf + .085, y + h), pa(u0, nf + .085, y + h)]; q = quad(*q); k.add("cz_plant", q if np.cross(q[0][1] - q[0][0], q[0][2] - q[0][0]) @ NA < 0 else q[:, ::-1], node="club"); pbox("cz_line", u0, u1, nf + .05, nf + .09, y - .006, y + .006)
b0, b1 = a0 - .2, a1 + .16; tb = [(nf - .05, 2.5), (nf - .05, ce(nf - .05)), (nb, ce(nb)), (nb, 2.5)]
for (n0, y0), (n1, y1) in zip(tb, tb[1:] + tb[:1]): q = quad(pa(b0, n0, y0), pa(b1, n0, y0), pa(b1, n1, y1), pa(b0, n1, y1)); c_ = np.cross(q[0][1] - q[0][0], q[0][2] - q[0][0]); o_ = pa((b0 + b1) / 2, (n0 + n1) / 2, (y0 + y1) / 2) - pa((b0 + b1) / 2, 5.4, 3.1); k.add("cz_beam5", q if c_ @ o_ > 0 else q[:, ::-1], node="club")
for b_ in (b0, b1): q = quad(*[pa(b_, n, y) for n, y in tb]); k.add("cz_beam5", q if (np.cross(q[0][1] - q[0][0], q[0][2] - q[0][0]) @ DA > 0) == (b_ == b1) else q[:, ::-1], node="club")
def words(m, letters, n0, n1):
    """Cut letters: each in the box the photo gives it (a from, to; y from, to), its outline Impact's."""
    f = ImageFont.truetype(FN + "impact.ttf", 600)
    for ch, (u0, u1, y0, y1) in letters:
        bb = f.getbbox(ch); im = Image.new("L", (bb[2] - bb[0] + 8, bb[3] - bb[1] + 8)); ImageDraw.Draw(im).text((4 - bb[0], 4 - bb[1]), ch, 255, f); M = np.array(im) > 127; h, w = M.shape
        import cv2
        cs, hr = cv2.findContours(cv2.resize(M.astype(np.uint8), None, fx=2, fy=2, interpolation=cv2.INTER_NEAREST), cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE); P_ = None
        for c, hh in zip(cs, hr[0]):
            g = Polygon(c[:, 0, :] / 2.0).buffer(0).simplify(1.6)
            if hh[3] < 0: P_ = g if P_ is None else P_.union(g)
        for c, hh in zip(cs, hr[0]):
            if hh[3] >= 0: P_ = P_.difference(Polygon(c[:, 0, :] / 2.0).buffer(0).simplify(1.6))
        X_ = lambda c: (u0 + (c[0] - 4) / (w - 8) * (u1 - u0), y1 - (c[1] - 4) / (h - 8) * (y1 - y0))
        for g in getattr(P_, "geoms", [P_]):
            for t in shapely.constrained_delaunay_triangles(g).geoms:
                V = np.array([pa(X_(c)[0], n0, X_(c)[1]) for c in list(t.exterior.coords)[:3]]); k.add(m, V if np.cross(V[1] - V[0], V[2] - V[0]) @ NA < 0 else V[::-1], node="club")
            for ring in [g.exterior, *g.interiors]:
                r_ = [X_(c) for c in ring.coords]
                for p_, q_ in zip(r_[:-1], r_[1:]): k.add(m, quad(pa(p_[0], n0, p_[1]), pa(q_[0], n0, q_[1]), pa(q_[0], n1, q_[1]), pa(p_[0], n1, p_[1])), node="club")
BX = [(8.5, 9.09), (9.14, 9.7), (9.72, 10.17), (10.23, 10.81), (10.83, 11.25), (11.16, 11.7), (11.74, 12.3), (13.18, 13.72), (13.75, 14.26), (14.22, 14.82), (14.9, 15.46), (15.52, 15.78), (15.82, 16.38), (16.4, 17.16)]
words("cz_word", [(c, (u + .01, v - .01, 2.75, 3.34)) for c, (u, v) in zip("CAZALYSSTADIUM", BX)], nf - .1, nf - .05)
for a in (a0 - .02, 12.7, a1 + .02): k.add("cz_black", beam(pa(a, nf - .05, 2.72), pa(a, 1.36, ce(1.36) - .02), .1, .15), node="club")
# the posts: a thick black sleeve to the gates' height, a thin steel over it, a bar under the ceiling along them; the west end as the east (the aerial's roof is the same both ways)
for a in (1.2, LA - 1.2 + .3):
    k.add("cz_black", beam(pa(a, .2, ce(.2) - .09), pa(a, DN - .15, ce(DN - .15) - .09), .16, .18), node="club")
    for n in (1.42, 5.65, 10.45): k.add("cz_black", tube(pa(a, n, 0), pa(a, n, 2.64), .195, n=16), node="club"); k.add("cz_black", tube(pa(a, n, 2.64), pa(a, n, 2.66), .195, .0, n=16), node="club"); k.add("cz_char", beam(pa(a, n, 2.6), pa(a, n, ce(n) - .1), .16, .16), node="club")
# the gates and fence panels, black mesh in black frames, from the posts to the office on both sides
W5 = np.zeros((128, 128, 4), np.uint8); W5[..., :3] = (20, 22, 24); g5 = np.arange(128) % 32; W5[(g5 < 4)[:, None] | (g5 < 4)[None]] = (20, 22, 24, 255); _b = io.BytesIO(); Image.fromarray(W5).save(_b, "PNG"); k.paint("cz_gatewire", tex=_b.getvalue(), rough=.8); k.j["materials"][-1]["alphaMode"] = "BLEND"
for A_, B_, cut in ((pa(1.36, 1.72, 0), pa(a0 - .03, 3.9, 0), (0, .25, .5, .755, .87, 1.)), (pa(LA - 1.06, 1.72, 0), pa(a1 + .03, 3.9, 0), (0, .25, .5, .755, .87, 1.))):
    v = B_ - A_; L_ = np.linalg.norm(v); u = v / L_; y_ = lambda s, y: A_ + u * s + Y * y
    for i, c in enumerate(cut): w = .1 if i in (0, 2, 3, 4) else .05; k.add("cz_black", beam(y_(c * L_, 0.0), y_(c * L_, 2.4 if w > .06 else 2.3), w, w), node="club")
    for y, w in ((2.32, .06), (2.2, .05), (1.02, .05), (.1, .06)): k.add("cz_black", beam(y_(0, y), y_(L_, y), w, w), node="club")
    q = quad(y_(0, .1), y_(L_, .1), y_(L_, 2.2), y_(0, 2.2)); m_ = lambda s, y: (s / .2, y / .2); k.add("cz_gatewire", q, [[m_(0, .1), m_(L_, .1), m_(L_, 2.2)], [m_(0, .1), m_(L_, 2.2), m_(0, 2.2)]], "club")

# the forecourt off the aerial: beige exposed stone, a smooth band sweeping round in front, thin red-brown joints; the asphalt behind
seed = np.random.default_rng(5); n5 = 5200; pt5 = seed.random((n5, 2)) * 512; d5, i5 = cKDTree(pt5, boxsize=512).query(np.stack(np.meshgrid(np.arange(512) + .5, np.arange(512) + .5), -1).reshape(-1, 2), k=2)
C5 = np.array([(196, 182, 156), (176, 160, 134), (150, 132, 108), (208, 198, 178), (128, 114, 98), (184, 166, 142)], float)[seed.choice(6, n5, p=[.28, .28, .16, .1, .08, .1])] * seed.normal(1, .05, (n5, 1)); e5 = np.clip((d5[:, 1] - d5[:, 0]) / 2.2, 0, 1)[:, None]
T5 = (C5[i5[:, 0]] * e5 + np.array([132, 118, 98]) * (1 - e5)).reshape(512, 512, 3) * np.array([.76, .82, .90]); k.paint("cz_pebble", tex=png(Image.fromarray(np.clip(T5, 0, 255).astype(np.uint8))), rough=.95); print("pebble mean", T5.mean((0, 1)).round())
TR = np.concatenate([p.V.reshape(-1, 3, 3) for p in LB] + [e[0] for (nd_, mt_, _), v_ in k.new.items() if mt_ == "grass" for e in v_]); TR = TR[(TR[..., 0].max(1) > -45) & (TR[..., 0].min(1) < 50) & (TR[..., 2].min(1) < -80)]
def under(P):
    """The lawn's height at plan points, 0 where there is none."""
    P = np.atleast_2d(P); h = np.full(len(P), 0.0)
    for t in TR:
        a, b, c = t[:, [0, 2]]; d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(d) < 1e-9: continue
        u = ((P[:, 0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (P[:, 1] - a[1])) / d; v = ((b[0] - a[0]) * (P[:, 1] - a[1]) - (P[:, 0] - a[0]) * (b[1] - a[1])) / d; m = (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6); h[m] = np.maximum(h[m], (t[0, 1] + u * (t[1, 1] - t[0, 1]) + v * (t[2, 1] - t[0, 1]))[m])
    return h
def drape(m, poly, lift, step, uv=None):
    x0, z0, x1, z1 = poly.bounds
    for x in np.arange(math.floor(x0), x1, step):
        for z in np.arange(math.floor(z0), z1, step):
            g = poly.intersection(shapely.box(x, z, x + step, z + step))
            for p in getattr(g, "geoms", [g]):
                if p.geom_type != "Polygon" or p.area < 1e-4: continue
                for t in shapely.constrained_delaunay_triangles(p).geoms: c = np.array(t.exterior.coords)[:3]; V = np.c_[c[:, 0], under(c) + lift, c[:, 1]]; k.add(m, V if np.cross(V[1] - V[0], V[2] - V[0])[1] > 0 else V[::-1], None if uv is None else (c if np.cross(V[1] - V[0], V[2] - V[0])[1] > 0 else c[::-1]) * uv, "club")
HEDGE = [(4.2, -131.8), (8.2, -127.3), (12., -123.), (17., -118.2)]
FC = Polygon([(-10.6, -146.3), (-6.3, -149.8), (-2., -144.6), (3., -138.4), (8., -132.2), (12.2, -126.9), (18.2, -119.6), (17., -118.2), (12., -123.), (9.6, -122.2), (6.5, -122.2), (3.4, -122.9), (-20.9, -125.0), (-23.2, -125.0), (-23.2, -130.4), (-21.2, -132.4), (-20.8, -137.2), (-15.5, -141.8)])
ARC = lambda o: [tuple(pa(a, n - o, 0)[[0, 2]]) for a, n in ((-3.5, .9), (0., -1.0), (2.8, -2.6), (5.6, -3.75), (8.5, -4.6), (11., -5.0), (13.2, -5.05), (15.5, -4.7), (17.6, -4.05), (20.5, -2.6), (24.5, .2))]
from shapely.geometry import LineString
band = Polygon(ARC(0.) + ARC(2.25)[::-1]).buffer(0).intersection(FC); UPZ = shapely.box(-60, -126.2, 60, -100); flat("cz_pebble", FC.difference(band).difference(shapely.box(-60, -125.9, 60, -100)), .012, "club", uv=[[1., 0], [0, 1.]]); drape("cz_pebble", FC.intersection(UPZ), .03, 1.0, uv=1.); flat("cz_band", band, .012, "club")
def joint(p_, q_, w=.022):
    g = LineString([p_, q_]).buffer(w / 2, cap_style="flat").intersection(FC)
    if not g.is_empty: flat("cz_seal", g, .018, "club")
for o in (0., 2.25):
    r_ = ARC(o)
    for p_, q_ in zip(r_[:-1], r_[1:]): joint(p_, q_)
j_ = lambda a, n: tuple(pa(a, n, 0)[[0, 2]])
for p_, q_ in (((9.6, -7.0), (17., -14.0)), ((15.4, -7.4), (9., -14.5)), ((13.2, -5.05), (13.25, -7.3)), ((8.5, -4.6), (7.7, -6.7)), ((17.6, -4.05), (18.6, -6.1)), ((2.8, -2.6), (1.6, -4.6)), ((13.2, -5.05), (13.4, 3.85)), ((8.5, -4.6), (7.0, 2.9)), ((17.6, -4.05), (18.6, 2.9)), ((2.8, -2.6), (4., 2.6))): joint(j_(*p_), j_(*q_))
BED = [(-20.1, -105.2), (-17.8, -108.8), (-15., -111.8), (-10., -114.6), (-8., -115.4), (-3., -115.4), (1.6, -115.), (5.3, -114.), (10., -111.7), (15.4, -109.4), (20.2, -105.6), (24.4, -101.8)]
AS = Polygon([(-27.4, -125.0), (-20.9, -125.25), (3.4, -123.15), (6.7, -122.5), (7.4, -119.), (9., -117.), (13., -114.3), (20., -109.9), (25., -104.6), (32.6, -96.7), (36., -96.), (41.5, -88.6), (35., -91.), (25., -94.), (19., -95.7), (20.5, -102.6), *BED[::-1], (-21.8, -106.8), (-22.2, -109.8), (-24.2, -113.), (-26.3, -114.), (-27.2, -114.2)]).buffer(0); drape("cz_asph", AS, .05, 1.0); drape("cz_soil", Polygon([(7.2, -119.), (9., -117.), (13., -114.3), (20., -109.9), (25., -104.6), (32.6, -96.7), (34., -98.), (26., -107.3), (22., -111.6), (16., -114.9), (12., -119.), (10.4, -122.1), (6.7, -122.2)]), .03, 1.0)
# clipped hedges with their red flowers, and the garden's two dark walls behind the asphalt
hx = seed.random((256, 256, 1)); hb = np.array([(52, 74, 34), (74, 98, 42), (38, 56, 28), (96, 112, 52)], float)[seed.integers(0, 4, (64, 64))].repeat(4, 0).repeat(4, 1); hr_ = (seed.random((64, 64)) < .1).repeat(4, 0).repeat(4, 1)[..., None]; hb = np.where(hr_, np.array([168, 72, 40]), hb) * (.75 + .5 * hx); k.paint("cz_hedge", tex=png(Image.fromarray(np.clip(hb, 0, 255).astype(np.uint8))), rough=.95)
def hedge(line, w, h, y0, seedn=1):
    r = np.random.default_rng(seedn); L = LineString(line).segmentize(.8); P = np.array(L.coords); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); nn = np.stack([-d[:, 1], d[:, 0]], -1); s = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; y0 = np.broadcast_to(y0(P) if callable(y0) else y0, len(P)); h = np.broadcast_to(h(P) - y0 if callable(h) else h, len(P))
    pr = [(-.5, 0), (-.52, .55), (-.42, .92), (0, 1.02), (.42, .92), (.52, .55), (.5, 0)]; G = np.array([[[*(P[i] + nn[i] * (o * w + r.normal(0, .035))), y0[i] + max(0, v * h[i] + (r.normal(0, .035) if v else -.05))] for o, v in pr] for i in range(len(P))])[..., [0, 2, 1]]; t = np.linspace(0, w + 2 * h.mean(), len(pr))
    for i in range(len(P) - 1):
        for j in range(len(pr) - 1): a, b, c, e = G[i, j], G[i + 1, j], G[i + 1, j + 1], G[i, j + 1]; q = quad(a, b, c, e); n_ = np.cross(b - a, e - a); o_ = (a + c) / 2 - np.array([P[i, 0], y0[i] + h[i] * .3, P[i, 1]]); T = [(s[i], t[j]), (s[i + 1], t[j]), (s[i + 1], t[j + 1]), (s[i], t[j + 1])]; uv = [[T[0], T[1], T[2]], [T[0], T[2], T[3]]]; f_ = n_ @ o_ > 0; k.add("cz_hedge", q if f_ else q[:, ::-1], np.array(uv) if f_ else np.array(uv)[:, ::-1], "club")
    for i, sg in ((0, -1), (-1, 1)):
        for j in range(1, len(pr) - 1): V = np.array([G[i, 0], G[i, j], G[i, j + 1]]); f_ = np.cross(V[1] - V[0], V[2] - V[0]) @ np.array([d[i, 0], 0, d[i, 1]]) * sg > 0; k.add("cz_hedge", V if f_ else V[::-1], [[(0, 0), (.3, .3), (.3, 0)]], "club")
hedge(HEDGE, 1.0, .55, 0.); hedge([(-20.3, -137.3), (-15.6, -141.5), (-11.2, -145.4)], 1.0, .7, 0., 2)
hedge([(8.6, -120.6), (13., -116.6), (20., -111.4), (26., -105.8), (32., -98.8)], 1.7, .8, lambda P: under(P) - .1, 5)          # the bed between the drive and the road (aerial)
BL = LineString(BED); BP = np.array(BL.segmentize(.5).coords); BH = under(BP); foot = lambda P: BH[cKDTree(BP).query(np.asarray(P))[1]]
def garden(off_, lo, hi, w=.22):
    P = np.array((BL if off_ == 0 else BL.offset_curve(off_)).segmentize(1.5).coords); H = foot(P); L0 = np.minimum(under(P), H) - .3
    for a, b, p0, p1, t0, t1 in zip(P[:-1], P[1:], L0[:-1], L0[1:], H[:-1] + hi, H[1:] + hi):
        d = np.array([b[0] - a[0], b[1] - a[1]]); n = np.array([-d[1], d[0]]) / np.linalg.norm(d) * w / 2; c = [(a + n, p0, t0), (b + n, p1, t1), (b - n, p1, t1), (a - n, p0, t0)]; lo_, hi_ = [np.array([q[0], y, q[1]]) for q, y, _ in c], [np.array([q[0], y, q[1]]) for q, _, y in c]; mid = np.mean(lo_ + hi_, 0)
        for q in (hi_, [lo_[0], lo_[1], hi_[1], hi_[0]], [lo_[2], lo_[3], hi_[3], hi_[2]], [lo_[1], lo_[2], hi_[2], hi_[1]], [lo_[3], lo_[0], hi_[0], hi_[3]]): q = quad(*q); k.add("cz_wall5", q if np.cross(q[0][1] - q[0][0], q[0][2] - q[0][0]) @ (q.reshape(-1, 3).mean(0) - mid) > 0 else q[:, ::-1], node="club")
sg_ = 1 if BL.offset_curve(1.5).distance(Point(-3, -112)) < BL.offset_curve(-1.5).distance(Point(-3, -112)) else -1; row = lambda o: np.array(BL.offset_curve(sg_ * o).coords)
garden(0, 0, .5); hedge(row(.95), 1.5, lambda P: foot(P) + 1.25, lambda P: foot(P) + .2, 3); garden(sg_ * 1.9, 0, 1.6); hedge(row(2.8), 1.5, lambda P: foot(P) + 2.5, lambda P: np.minimum(under(P), foot(P) + 1.) - .15, 4)
r3 = row(4.5); hedge(r3[(r3[:, 0] < 9) & (r3[:, 0] > -17)], 1.9, lambda P: foot(P) + 3.1 + .35 * np.sin(np.arange(len(P)) * 1.9) * np.sin(np.arange(len(P)) * .7), lambda P: np.minimum(under(P), foot(P) + 1.) - .15, 6)
# the blue wall sign beside it, back at its place along the road, and the blue pot at the forecourt's west
S0, SU = np.array([8.5, 0, -125.3]), np.array([-.7071, 0, -.7071]); SN = np.array([.7071, 0, -.7071]); q = [S0 + SN * .01, S0 + SU * 4.4 + SN * .01, S0 + SU * 4.4 + SN * .01 + Y * 2.12, S0 + SN * .01 + Y * 2.12]; hop = quad(*q); f_ = np.cross(hop[0][1] - hop[0][0], hop[0][2] - hop[0][0]) @ SN > 0
uv_ = np.array([[(0, 1), (1, 1), (1, 0)], [(0, 1), (1, 0), (0, 0)]], float); k.add("sign_hopgood", hop if f_ else hop[:, ::-1], uv_ if f_ else uv_[:, ::-1], "club"); k.add("cz_pot", box(S0 + SU * 2.2 - SN * .16 + Y * 1.05, SU * 2.2, Y * 1.05, SN * .16), node="club")
pc = np.array([-10.1, -146.05]); t = np.linspace(0, 2 * np.pi, 9) + .27; O8 = [np.array([pc[0] + .84 * math.cos(v), 0, pc[1] + .84 * math.sin(v)]) for v in t]
for a, b in zip(O8[:-1], O8[1:]): c0 = np.array([pc[0], 0, pc[1]]); i_ = lambda q: c0 + (q - c0) * .84; k.add("cz_pot", quad(b, a, a + Y * .62, b + Y * .62), node="club"); k.add("cz_pot", quad(b + Y * .62, a + Y * .62, i_(a) + Y * .62, i_(b) + Y * .62), node="club"); k.add("cz_pot", quad(i_(a) + Y * .5, i_(b) + Y * .5, i_(b) + Y * .62, i_(a) + Y * .62), node="club"); k.add("cz_soil", np.array([[i_(b) + Y * .52, i_(a) + Y * .52, c0 + Y * .54]]), node="club")

# ---------------------------------------------------------------- the six light towers at their poles' feet in the aerial, their heads at the heights photos 03 and 05 give
for (x, z), (nx, nz), c1, s in (((-47., 84.), (-46.1, 83.7), 37.4, 1.), ((-100., 52.5), (-102.3, 48.9), 38.7, 1.3), ((-82.2, -39.2), (-82.4, -41.2), 36.9, 1.), ((45., -73.), (45.1, -74.8), 36.4, 1.), ((81.3, -23.6), (82.8, -24.4), 39.5, 1.3), ((88.2, 35.8), (88.2, 34.6), None, 1.)):
    near_ = lambda V: np.hypot(V[:, 0] - x, V[:, 2] - z) < 9; c0 = min(V[near_(V), 1].min() for V in (p.V.reshape(-1, 3) for p in k.find("towers", "paint_black")) if near_(V).any())
    def mv(V):
        m = near_(V); y = V[m, 1]; up = np.maximum(y - c0, 0); t = 1 if c1 is None else c1 / c0; w = np.clip((y - c0 + 1.) / 1., 0, 1) * (s - 1) + 1
        V[m, 0] = nx + (V[m, 0] - x) * w; V[m, 2] = nz + (V[m, 2] - z) * w; V[m, 1] = np.minimum(y, c0) * t + up * s; return V
    k.bend("towers", "", mv); print("tower", (nx, nz), "head from", round(c0, 1), "to", c1)

# ---------------------------------------------------------------- the scoreboard: its two feet in the aerial, its parts' heights off photo 08 (solved on the feet 7.9 m apart), its three service decks and cage at the back's east end as photo 05 shows them
SC, SW = np.array([26.1, -86.5]), np.array([30.45 - 21.75, -84.05 + 88.35]); SW /= np.linalg.norm(SW); SV = np.array([SW[1], -SW[0]]); F0, F1 = np.array([25.3, -88.5]), np.array([32.6, -85.6]); SD = (F1 - F0) / np.linalg.norm(F1 - F0); SB_ = np.array([SD[1], -SD[0]]); s_sc = lambda c: ((c[..., [0, 2]] - SC) @ SW, (c[..., [0, 2]] - SC) @ SV)
in_s = lambda c: (np.abs(s_sc(c)[0]) < 6.6) & (np.abs(s_sc(c)[1]) < 1.4) & (c[..., 1] > 2.8); lad = lambda c: in_s(c) & (c[:, 1] > 3.3) & ((s_sc(c)[0] < -5.4) | ((s_sc(c)[0] < -4.7) & ((c[:, 1] > 14.4) | (np.abs(c[:, 1] - 9.64) < .06)))); print("old ladder out", k.drop("extras", "steel_galv", lad))
ks = np.linalg.norm(F1 - F0) / 2 / 5.1; pad = 3.2; g1 = float(lawn(np.array([F0, F1])).min()); print("scale", ks, "lawn at the feet", lawn(np.array([F0, F1])))
YA, YB = (-.4, 0, .95, 2.55, 2.85, 6.35, 6.65, 11.35, 11.45, 12.1, 12.15), (-.4, 0, .48, 1.55, 1.67, 3.89, 4.36, 8.25, 8.45, 9.1, 9.25)
def sb(V):
    m = in_s(V); a, c = s_sc(V[m]); q = (F0 + F1) / 2 + np.outer(a * ks, SD) + np.outer(c, SB_); y = V[m, 1] - pad; V[m, 0], V[m, 2] = q[:, 0], q[:, 1]; V[m, 1] = g1 + .06 + np.interp(y, YA, YB); return V
k.bend("extras", "", sb); WS = np.linalg.norm(F1 - F0) / 2; bp = lambda a, c, y: np.array([*((F0 + F1) / 2 + SD * a + SB_ * c), 0])[[0, 2, 1]] + Y * (g1 + .06 + y)
for y in (4.03, 6.47, 8.61):
    k.add("steel_galv", box((bp(-WS + .3, 1.0, y) + bp(WS + 1.0, 1.0, y)) / 2, (bp(WS + 1.0, 1., y) - bp(-WS + .3, 1., y)) / 2, Y * .05, (bp(0, 1.5, y) - bp(0, .5, y)) / 2), node="extras")
    for h in (.55, 1.05): k.add("steel_galv", beam(bp(-WS + .3, 1.47, y + h), bp(WS + 1., 1.47, y + h), .05, .05), node="extras"); k.add("steel_galv", beam(bp(WS + .97, .5, y + h), bp(WS + .97, 1.47, y + h), .05, .05), node="extras"); k.add("steel_galv", beam(bp(-WS + .33, .5, y + h), bp(-WS + .33, 1.47, y + h), .05, .05), node="extras")
    for a in np.linspace(-WS + .33, WS + .97, 6): k.add("steel_galv", beam(bp(a, 1.47, y), bp(a, 1.47, y + 1.05), .05, .05), node="extras")
    k.add("steel_galv", beam(bp(WS - .1, .5, y - .9), bp(WS + .9, .9, y), .08, .08), node="extras")
for a in (WS + .45, WS + .85): k.add("steel_galv", beam(bp(a, .62, 3.), bp(a, .62, 9.6), .05, .05), node="extras")
for y in np.arange(3.1, 9.6, .3): k.add("steel_galv", beam(bp(WS + .45, .62, y), bp(WS + .85, .62, y), .03, .03), node="extras")

# ---------------------------------------------------------------- the plant hut on the lawn as photo 03 has it (its camera solved on three towers and the hut's own corners, 3 px): four vents, a deep fascia, an iron roof
hut = lambda c: (c[:, 0] > 67.5) & (c[:, 0] < 72.5) & (c[:, 2] > 63) & (c[:, 2] < 68)
print("hut", k.drop("extras", "", hut)); H0, H1 = np.array([72.01, 0, 64.64]), np.array([73.16, 0, 62.83]); HU = (H1 - H0) / np.linalg.norm(H1 - H0); HI = np.array([HU[2], 0, -HU[0]]); HI *= -np.sign(HI[0]); HL = np.linalg.norm(H1 - H0); hb_ = float(min(lawn(np.array([(H0 + HI * i * 2.2 + HU * j * HL)[[0, 2]] for i in (0, 1) for j in (0, 1)])))); HY = .96; print("lawn at the hut", hb_)
hp = lambda s, n, y: H0 + HU * s + HI * n + Y * y
def hbox(m, s0, s1, n0, n1, y0, y1): k.add(m, box(hp((s0 + s1) / 2, (n0 + n1) / 2, (y0 + y1) / 2), HU * (s1 - s0) / 2, Y * (y1 - y0) / 2, HI * (n1 - n0) / 2), node="club")
k.paint("cz_hut", (54, 54, 51), .8); y0_, y1_ = min(hb_, HY) - .15, 2.98; v0, v1 = 2.385, 2.53; vs = [(.49, .737), (.812, 1.064), (1.146, 1.41), (1.486, 1.757)]
hbox("cz_hut", 0, HL, .1, 2.2, y0_, y1_); hbox("cz_hut", 0, HL, 0, .1, y0_, v0); hbox("cz_hut", 0, HL, 0, .1, v1, y1_); e_ = [0.] + [q for v in vs for q in v] + [HL]
for a, b in zip(e_[::2], e_[1::2]): hbox("cz_hut", a, b, 0, .1, v0, v1)
for a, b in vs: q = quad(hp(a, .0, v0), hp(b, .0, v0), hp(b, .1, v0 + .08), hp(a, .1, v0 + .08)); k.add("cz_black", q if np.cross(q[0][1] - q[0][0], q[0][2] - q[0][0])[1] > 0 else q[:, ::-1], node="club")
hbox("cz_hut", -.05, HL + .05, -.06, .0, 2.8, 2.99); hbox("cz_hut", -.05, .0, .0, 2.26, 2.8, 2.99); hbox("cz_hut", HL, HL + .05, .0, 2.26, 2.8, 2.99); hbox("cz_hut", -.05, HL + .05, 2.2, 2.26, 2.8, 2.99)
rs_ = np.arange(-.08, HL + .081, .02); ry = 3.01 + .012 * np.cos(rs_ / .076 * 2 * np.pi)
for a, b, ya, yb in zip(rs_[:-1], rs_[1:], ry[:-1], ry[1:]): q = quad(hp(a, -.1, ya), hp(b, -.1, yb), hp(b, 2.32, yb + .06), hp(a, 2.32, ya + .06)); k.add("cz_galv", q if np.cross(q[0][1] - q[0][0], q[0][2] - q[0][0])[1] > 0 else q[:, ::-1], node="club")
# ---------------------------------------------------------------- trees: the ones standing on open lawn, on the nets, the stand or the scoreboard in the aerial (and in none of photos 03 to 06) go; the big crown by the west gate the aerial and photo 03 show is put in, and the two small ones in the bed inside the east gate (photo 05); the two behind the club's yard get the height photo 03 gives them
TB, TK = np.fromfile(BASE + "/trees_c.bin", "f4").reshape(-1, 5), np.fromfile(BASE + "/trees_col.bin", "f4").reshape(-1, 3); assert len(TB) == len(TK) == 9953
GONE = [9288, 9356, 9353, 9368, 9385, 9360, 9359, 9682, 9859, 9802, 9511, 9522, 9553, 9199, 9008, 9071, 9068, 9123, 9062, 9801, 9704, 9460, 9800, 8964, 8955, 9067, 9630, 9321, 9601, 9437, 9772, 9694, 9330, 9234]
TB[[8911, 8920], 2] = (26.5, 25.); TB[[8911, 8920], 3] = (10.5, 9.); keep = np.ones(len(TB), bool); keep[GONE] = False
TB, TK = np.r_[TB[keep], np.array([[-107.5, -43., 16.5, 7.3, .4], [9.5, -120., 5.5, 1.5, .3], [8.7, -118.2, 4.6, 1.4, .5]], "f4")], np.r_[TK[keep], TK[[8920, 8911, 8911]]]; TB.astype("f4").tofile(OUT + "/trees.bin"); TK.astype("f4").tofile(OUT + "/trees_col.bin"); print("trees", len(TB))
k.save(OUT + "/cazalys.glb")

# ---------------------------------------------------------------- 4. the ranges behind the ground at their real heights, trees and all: the backdrop's land was cut from a coarser grid and stood up to 140 m low
kb = Kit(BASE + "/cazalys_backdrop.glb"); GR = terrain.grounds()["cazalys"]; D0 = float(terrain.sample_mapterhorn(np.array([GR["lat"]]), np.array([GR["lon"]]), 14)[0])
def real(E, N): la, lo = terrain.to_latlon(GR["lat"], GR["lon"], E, N); return terrain.sample_mapterhorn(la, lo, 12) - D0
def ranges(V):
    r = np.hypot(V[:, 0], V[:, 2]); s = np.flatnonzero((r > 1500) & (r < 13000)); b = np.arctan2(V[s, 0], -V[s, 2]); rs = r[s]; top = np.full(len(s), -99.)
    for dr in (-.5, -.25, 0, .25, .5):                                         # the highest land in each corner's own cell, so a crest between two rings is not lost
        for db in (-.2, 0, .2): q = rs + dr * (rs * .02 + 6); t = b + math.radians(db); top = np.fmax(top, real(q * np.sin(t), q * np.cos(t)))
    new = top + 24 * np.clip((top - 50) / 50, 0, 1) - rs ** 2 / (2 * 6371000.); w = np.clip((top - 30) / 40, 0, 1) * np.clip((rs - 1500) / 300, 0, 1) * np.clip((13000 - rs) / 3000, 0, 1); d = (new - V[s, 1]) * w
    print("ranges: corners moved", int((np.abs(d) > 1).sum()), "by", np.percentile(d[np.abs(d) > 1], (5, 50, 95)).round(1)); V[s, 1] += d
    bad = (top > -90) & (V[s, 1] > top - rs ** 2 / (2 * 6371000.) + 45); V[s[bad], 1] = (top - rs ** 2 / (2 * 6371000.))[bad]      # three corners of the old land were bad heights, 217, 102 and 60 m over the airport's flats and the mangroves (nothing stands there: green spikes on the skyline)
    print("ranges: bad corners taken down", sorted(set(map(tuple, V[s[bad]].round().astype(int).tolist())))); return V
kb.bend("", "", ranges); kb.j.setdefault("materials", []); kb.save(OUT + "/cazalys_backdrop.glb")
