"""TIO Traeger Park, Alice Springs: the Bowden McAdam Grandstand rebuilt to its photos:   python polish.py BASE_DIR OUT_DIR

BASE_DIR holds traeger.glb. Places (model metres: x east, y up, z south): one fit of four photos together, October 2025 from the south (06, 07), from the
goal square (w04) and 2012 square on, with the roof's length off Google Earth (32.6 m): 2-3 px a point. What they show and this builds:
- the roof is one flat wing, its front edge level from end to end and its south edge gently arched; five masts, beams and stays at 7.1 m
- the box, the seats and the front rail run the roof's whole length (29 m); raking grey walls close both ends, the arch in the south one
- the concourse behind the seats is open to the trees; the steel stair stands off the south wall, turned to it, round two white posts with a beam over them
- six rows of tip-up seats, the front three faded pale, the back three navy, three aisles and a stair at each end; steel rails with posts and balusters
- the two dead gums; the boundary fence's real posts and pipes, carried on in front of the stand and the clubrooms
"""
import io, math, os, sys
import numpy as np, shapely
from shapely.geometry import Polygon
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, "..")]
from glbkit import Kit, quad, box, beam, tube, pipe
BASE, OUT = sys.argv[1], sys.argv[2]; k = Kit(BASE + "/traeger.glb"); before = sum(int(p.keep.sum()) for p in k.prims); rng = np.random.default_rng(7)
SH = lambda V: np.stack([V[..., 0] + (V[..., 2] - 7.66) * .012, V[..., 1], V[..., 2]], -1)      # the stand stands 0.7 degrees off the model's north
def add(m, *V, s=3.0, sh=True, uv=None):
    V = np.concatenate([np.asarray(v, float).reshape(-1, 3, 3) for v in V]); k.add(m, SH(V) if sh else V, uv=np.stack([V[..., 0] + V[..., 2], -V[..., 1]], -1) / s if uv is None else uv)
def bx(x0, x1, y0, y1, z0, z1): return box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (abs(x1 - x0) / 2, 0, 0), (0, abs(y1 - y0) / 2, 0), (0, 0, abs(z1 - z0) / 2))
def tris(p):
    return np.array([np.array(t.exterior.coords)[:3] for g in shapely.get_parts(p) if g.area > 1e-4 for t in shapely.get_parts(shapely.constrained_delaunay_triangles(g))])
def plate(p, f, g):
    """A flat piece with thickness: polygon p (shapely) in its own plane, f and g its two faces' maps (n, 2) -> (n, 3)."""
    T = tris(p); V = [f(T.reshape(-1, 2)).reshape(-1, 3, 3), g(T.reshape(-1, 2)).reshape(-1, 3, 3)]
    for q in shapely.get_parts(p):
        for r in [q.exterior, *q.interiors]:
            c = np.array(r.coords); A, B = f(c), g(c); V += [quad(A[i], A[i + 1], B[i + 1], B[i]) for i in range(len(c) - 1)]
    return np.concatenate(V)
def across(p, z0, z1): return plate(p, *[lambda c, z=z: np.stack([c[:, 0], c[:, 1], np.full(len(c), z)], -1) for z in (z0, z1)])      # an (x, y) shape from z0 to z1
def flat(p, y0, y1): return plate(p, *[lambda c, y=y: np.stack([c[:, 0], np.full(len(c), y), c[:, 1]], -1) for y in (y0, y1)])           # an (x, z) shape from y0 to y1

for n_, c_, r_, m_ in (("tr_white", (234, 234, 228), .5, 0), ("tr_roof", (168, 168, 163), .6, 0), ("tr_clad", (222, 220, 208), .7, 0), ("tr_soffit", (206, 202, 186), .8, 0), ("tr_under", (92, 90, 86), .9, 0), ("tr_render", (128, 122, 114), .9, 0), ("tr_dark", (66, 68, 70), .85, 0),
                       ("tr_black", (26, 26, 28), .8, 0), ("tr_concrete", (178, 172, 158), .9, 0), ("tr_rail", (112, 113, 112), .5, .3), ("tr_glass", (24, 34, 38), .08, .0), ("tr_frame", (226, 226, 220), .5, 0), ("tr_bark", (112, 104, 96), .95, 0),
                       ("tr_pale", (158, 149, 134), .95, 0), ("tr_apron", (112, 106, 97), .95, 0), ("tr_pipe", (138, 137, 131), .5, .2), ("tr_tread", (196, 192, 180), .8, 0)):
    k.paint(n_, c_, rough=r_, metal=m_)

# ------------------------------------------------------------------------------------------------ out: the stand as it was
near = lambda c: (c[:, 0] < -66) & (c[:, 0] > -97) & (c[:, 2] > -29) & (c[:, 2] < 16.5)
for n_ in ("arch_", "bal_bars", "bal_rail", "bal_roof", "bal_slab", "blue_fascia", "blue_soffit", "box_", "uv_win", "concourse", "north_under", "riser", "roof_top0", "seat0", "under_door", "wing_louvre", "bench11", "back_clad"): k.drop(n_, "", near)
ZS, ZN = 6.65, -22.95                                   # the two end walls' outer faces
k.bend("back_stone", "", lambda V: np.c_[V[:, 0], V[:, 1], np.interp(V[:, 2], (-23.2, -1.4), (ZN, 1.0))])
k.bend("canopy_", "", lambda V: np.c_[np.interp(V[:, 0], (-95.9, -80.95), (-95.3, -81.2)), 6.62 + (V[:, 1] - 6.7) * .80, np.interp(V[:, 2], (-24.84, 4.57), (-24.8, 7.3))])

# ------------------------------------------------------------------------------------------------ the roof
RX, RY = np.array([-87.6, -85.0, -82.3, -79.45, -75.63, -72.57, -69.87]), np.array([10.95, 11.33, 11.62, 11.92, 12.18, 12.25, 12.26]); roof = lambda x: np.interp(x, RX, RY)
R0, R1 = 7.64, -24.93; sec = [(x, y) for x, y in zip(RX, RY)] + [(x, y - .22) for x, y in zip(RX[::-1], RY[::-1])]
add("tr_roof", *[quad((a, roof(a), R0), (b, roof(b), R0), (b, roof(b), R1), (a, roof(a), R1)) for a, b in zip(RX[:-1], RX[1:])], across(Polygon(sec), R0, R0 - .02), across(Polygon(sec), R1, R1 + .02), quad((RX[-1], RY[-1], R0), (RX[-1], RY[-1] - .22, R0), (RX[-1], RY[-1] - .22, R1), (RX[-1], RY[-1], R1)),
    quad((RX[0], RY[0], R0), (RX[0], RY[0] - .22, R0), (RX[0], RY[0] - .22, R1), (RX[0], RY[0], R1)))
add("tr_soffit", *[quad((a, roof(a) - .22, R0), (b, roof(b) - .22, R0), (b, roof(b) - .22, R1), (a, roof(a) - .22, R1)) for a, b in zip(RX[:-1], RX[1:])])
BAY = [5.95 - 7.1 * i for i in range(5)]; MX = -85.95
for z in BAY:
    X = np.array([-87.2, -84, -80.5, -76.6, -72.5, -70.2, -68.98]); r = np.array([.13, .19, .22, .22, .19, .14, .07]); add("tr_white", pipe(np.c_[X, roof(X) - .22 - r - np.array([0, 0, 0, 0, 0, .02, .10]), np.full(7, z)], r, n=10))
    fin = Polygon([(-70.75, 12.22), (-69.32, 12.60), (-68.95, 11.96), (-69.70, 11.98)]); add("tr_white", across(fin, z - .14, z - .10), across(fin, z + .10, z + .14))
    add("tr_white", pipe([(MX, 3.98, z), (MX, 14.6, z), (MX + .05, 15.3, z), (MX + .16, 15.85, z)], [.2, .2, .17, .03], n=10))
    for x, y in ((-69.4, 12.6), (-77.0, roof(-77.0)), (-94.4, 7.1)): add("tr_rail", tube((MX, 14.5, z), (x, y, z), .016, n=4))
    add("tr_white", tube((-94.6, 6.35, z), (-93.1, 4.3, z), .1, n=8))

# ------------------------------------------------------------------------------------------------ the box over the seats
BX, BW, B0, B1 = -76.5, -82.7, 6.46, -22.79; Y = dict(bot=7.65, sill=8.44, head=10.17, ban=11.12)
top = lambda x: roof(x) - .2
end = Polygon([(BX, Y["bot"]), (BX, top(BX)), (-79.45, top(-79.45)), (-82.3, top(-82.3)), (BW, top(BW)), (BW, Y["bot"])]); win = Polygon([(BX - .1, Y["sill"]), (-79.15, Y["sill"]), (-79.15, Y["head"]), (BX - .1, Y["head"])])
for z, s in ((B0, -1), (B1, 1)):
    add("tr_clad", across(end.difference(win), z, z + s * .12)); add("tr_glass", quad((BX - .1, Y["sill"], z + s * .06), (-79.15, Y["sill"], z + s * .06), (-79.15, Y["head"], z + s * .06), (BX - .1, Y["head"], z + s * .06)))
    add("tr_frame", *[bx(x - w, x + w, Y["sill"], Y["head"], z - .015, z + s * .1) for x, w in ((-77.85, .035), (-79.12, .04), (BX - .06, .05))])
xf = lambda y0, y1, x, m, z0=B0, z1=B1: add(m, quad((x, y0, z0), (x, y0, z1), (x, y1, z1), (x, y1, z0)))
xf(Y["ban"], top(BX), BX, "tr_clad"); xf(Y["sill"], Y["head"], BX - .1, "tr_glass"); xf(Y["bot"], top(BW), BW, "tr_clad")
def sign(name, w, h, bg, items):
    """Our own lettering of the stand's two signs, on a picture 1024 wide."""
    p = 1024 / w; im = Image.new("RGB", (1024, round(h * p)), bg); d = ImageDraw.Draw(im)
    for x0, x1, y0, y1, t, col, box_ in items:
        if box_: d.rounded_rectangle([x0 * p, (h - y1) * p, x1 * p, (h - y0) * p], .12 * p, fill=box_)
        f = ImageFont.truetype("C:/Windows/Fonts/bahnschrift.ttf", 200); f.set_variation_by_name("SemiBold Condensed"); b = d.textbbox((0, 0), t, font=f); q = Image.new("L", (b[2] - b[0], b[3] - b[1])); ImageDraw.Draw(q).text((-b[0], -b[1]), t, fill=255, font=f)
        m = .13 if box_ else 0; q = q.resize((round((x1 - x0 - 2 * m) * p), round((y1 - y0 - 2 * m) * p)), Image.LANCZOS); im.paste(Image.new("RGB", q.size, col), (round((x0 + m) * p), round((h - y1 + m) * p)), q)
    b = io.BytesIO(); im.save(b, "PNG"); k.paint(name, (255, 255, 255), rough=.6, tex=b.getvalue())
NAVY, CREAM = (36, 60, 112), (222, 220, 208); k.paint("tr_navy", NAVY, rough=.6)
Za, Zb = -2.5, -9.5; sign("tr_sign", 7.0, Y["ban"] - Y["head"], NAVY, [(.40, 1.70, .10, .86, "TiO", (40, 60, 110), (226, 226, 220)), (1.89, 6.64, .20, .76, "Traeger Park Oval", (236, 236, 230), None)]); sign("tr_name", 7.0, Y["sill"] - Y["bot"], CREAM, [(.2, 6.65, .20, .62, "Bowden McAdam Grandstand", (52, 56, 66), None)])
for y0, y1, m, plain in ((Y["head"], Y["ban"], "tr_sign", "tr_navy"), (Y["bot"], Y["sill"], "tr_name", "tr_clad")):
    xf(y0, y1, BX + .02, plain, B0, Za); xf(y0, y1, BX + .02, plain, Zb, B1); add(m, quad((BX + .02, y0, Za), (BX + .02, y0, Zb), (BX + .02, y1, Zb), (BX + .02, y1, Za)), uv=[[(0, 1), (1, 1), (1, 0)], [(0, 1), (1, 0), (0, 0)]])
add("tr_frame", bx(BX - .1, BX + .05, Y["head"] - .05, Y["head"] + .04, B0, B1), bx(BX - .1, BX + .05, Y["sill"] - .04, Y["sill"] + .03, B0, B1)); bay = (B0 - B1) / 8
for i, n in enumerate((3, 3, 3, 2, 2, 3, 3, 3)):
    z = B0 - i * bay; add("tr_frame", bx(BX - .1, BX + .05, Y["sill"], Y["head"], z - .07, z + .07), *[bx(BX - .1, BX + .02, Y["sill"], Y["head"], z - bay * j / n - .025, z - bay * j / n + .025) for j in range(1, n)])
add("tr_frame", bx(BX - .1, BX + .05, Y["sill"], Y["head"], B1 - .02, B1 + .08))
CX, CT = -77.72, 6.80; COL = [6.0, -.95, -8.15, -15.35, -22.3]
add("tr_under", quad((BX, Y["bot"], B0), (BX, Y["bot"], B1), (CX, 7.46, B1), (CX, 7.46, B0)), quad((CX - .1, CT, 6.1), (CX - .1, CT, -22.4), (-85.7, CT, -22.4), (-85.7, CT, 6.1)), quad((BW, Y["bot"], B0), (BW, Y["bot"], B1), (BX, Y["bot"], B1), (BX, Y["bot"], B0)))
add("tr_clad", bx(CX - .1, CX, CT, 7.55, 6.12, -22.42), bx(-85.7, CX, CT, 7.6, 6.02, 6.12), bx(-85.7, CX, CT, 7.6, -22.42, -22.32), bx(-85.8, -85.7, CT, 7.6, 6.12, -22.42))
for z in COL: add("tr_white", tube((CX - .05, 3.98, z), (CX - .05, CT, z), .10, n=10), bx(CX - .17, CX + .07, CT - .12, CT, z - .12, z + .12))
# the upper floor behind the box, out to the masts
add("tr_concrete", bx(-86.4, BW, 7.4, 7.6, B0, B1))

# ------------------------------------------------------------------------------------------------ steps, seats, aisles
XF, YF, RISE, RUN, NR = -70.8, 2.34, .2733, .75, 6; X0 = -71.9; YC = YF + NR * RISE
AIS = [(6.45, 5.22), (-.17, -1.23), (-7.57, -8.83), (-14.15, -15.33), (-21.25, -22.75)]        # the stairs: at each end and three between
prof = [(XF, YF - .24), (XF, YF)]
for i in range(NR): prof += [(X0 - RUN * i, YF + RISE * i), (X0 - RUN * i, YF + RISE * (i + 1))]
prof += [(-93.0, YC), (-93.0, YC - .25), (X0 - RUN * 5 - .2, YC - .25), (X0 - .15, YF - .42)]
add("tr_concrete", across(Polygon(prof), ZS - .25, ZN + .25))
for a, b in AIS: add("tr_tread", *[bx(X0 - RUN * i, X0 - RUN * i + .36, YF + RISE * i, YF + RISE * (i + .5), a, b) for i in range(NR)])
seats = {"pale": [], "slate": [], "navy": []}; PITCH = .53
for i in range(NR):
    for (_, a), (b, _) in zip(AIS[:-1], AIS[1:]):
        n = int((a - b) / PITCH); z0 = (a + b) / 2 + (n - 1) * PITCH / 2
        for j in range(n):
            u = rng.random(); c = ("pale" if u < .72 else "slate" if u < .93 else "navy") if i < 3 else ("navy" if u < .8 else "slate" if u < .97 else "pale") if i == 3 else "navy"
            p = SH(np.array([[X0 - RUN * i + .10, YF + RISE * i, z0 - j * PITCH]]))[0]; seats[c].append([0, 0, 1, p[0], 0, 1, 0, p[1], -1, 0, 0, p[2]])
for c, S in seats.items(): np.array(S, "<f4").tofile(OUT + "/seats_seat_tr_%s.bin" % c)

# ------------------------------------------------------------------------------------------------ rails
def rail(P, face, h=1.05, post=1.85, down=.32, gap=.11):
    """A steel rail over the floor line P (n, 3): round top bar, bottom bar, upright bars 0.11 m apart, flat posts on the outer side (face, a unit vector) down past the floor's edge."""
    P = np.asarray(P, float); f = np.asarray(face, float); up = np.array([0, 1.0, 0]); V = []
    for a, b in zip(P[:-1], P[1:]):
        L = np.linalg.norm((b - a)[[0, 2]]); d = (b - a) / L; V += [tube(a + up * h, b + up * h, .024, n=6), beam(a + up * .13, b + up * .13, .03, .03)]
        n = max(1, round(L / gap)); m = max(1, round(L / post))
        for t in (np.arange(n) + .5) / n * L: q = a + d * t; V.append(tube(q + up * .13, q + up * h, .008, n=4))
        for t in np.linspace(.06, L - .06, m + 1): q = a + d * t + f * .035; V.append(beam(q - up * down, q + up * h, .02, .07, up=f))
    add("tr_rail", *V)
rail([(XF - .03, YF, ZS - .05), (XF - .03, YF, ZN + .05)], (1, 0, 0))
KN = [(XF - .05, YF), (-75.57, YC - .03), (CX, YC)]
for z, s in ((ZS - .04, 1), (ZN + .04, -1)): rail([(x, y, z) for x, y in KN], (0, 0, s))
rail([(-92.9, YC, ZS - .3), (-92.9, YC, ZN + .3)], (-1, 0, 0), down=0)

# ------------------------------------------------------------------------------------------------ the end walls and the wall under the seats
a_ = np.radians(np.linspace(90, 180, 12)); ARCH = Polygon([(-71.86, -1), (-71.86, 2.0)] + [(-72.55 + 1.6 * math.cos(t), .75 + 1.25 * math.sin(t)) for t in a_] + [(-74.15, -1)])
BODY = Polygon([(-71.86, -.1), (-71.86, 1.93), (XF - .06, YF - .24), (XF - .03, YF - .02), (-75.57, YC - .06), (CX - .05, YC), (CX - .05, 5.12), (-82.4, 6.80), (-83.0, 7.4), (-87.95, 7.4), (-86.45, -.1)])
HOLE = Polygon([(-85.55, YC + .02), (-83.36, YC + .02), (-83.36, 6.35), (-85.55, 6.35)]).union(Polygon([(-82.6, 4.98), (-82.6, 6.35), (-79.7, 4.98)]))
for z, s, arch in ((ZS, -1, True), (ZN, 1, False)):
    w = BODY.difference(HOLE); add("tr_render", across(w.difference(ARCH) if arch else w, z, z + s * .25)); add("tr_concrete", across(Polygon([(XF, YF - .24), (XF, YF), (-75.57, YC), (-75.57, YC - .24)]), z + s * -.03, z))
    add("louvre_black", bx(-92.6, -86.6, 0, YC - .3, z + s * .5, z + s * .6), s=1.2); add("tr_white", tube((-92.9, 0, z + s * .5), (-92.9, YC, z + s * .5), .1, n=8))
add("tr_dark", quad((-71.86, 0, ZS - .8), (-74.4, 0, ZS - .8), (-74.4, 2.1, ZS - .8), (-71.86, 2.1, ZS - .8)))
z_ = ZS - .25
for a, b in ((.60, 2.11), (-18.73, -17.19), (ZN + .25, None)):      # wall between the two door recesses
    c = b if b is not None else ZN + .25; add("tr_dark", bx(X0 - .15, X0, 0, 1.95, z_, c)); z_ = a
    if b is not None: add("tr_dark", bx(X0 - .95, X0 - .9, 0, 1.95, a, b), bx(X0 - .95, X0, 0, 1.95, a - .02, a), bx(X0 - .95, X0, 0, 1.95, b, b + .02)); add("tr_black", quad((X0 - .88, 0, a + .15), (X0 - .88, 0, b - .15), (X0 - .88, 1.9, b - .15), (X0 - .88, 1.9, a + .15)))
add("tr_apron", bx(-71.95, -70.3, -.06, .03, ZS + .3, ZN - .2))
for a, b in ((5.93, 2.49), (.45, -4.67), (-11.89, -16.85), (-18.95, -22.27)):
    add("bench_white", bx(X0 + .06, X0 + .44, .43, .48, a, b), s=1.0); add("tr_black", *[beam((X0, .40, z), (X0 + .42, .40, z), .04) for z in np.linspace(a - .2, b + .2, 5)], *[beam((X0, .05, z), (X0 + .36, .39, z), .035) for z in np.linspace(a - .2, b + .2, 5)])
# the dark rooms on the concourse: the bar by the south end, the lift and stair core in the middle (w04; the core also in 2012)
add("tr_black", bx(-85.4, -82.7, YC, CT, -.7, -9.6)); add("tr_dark", bx(-83.0, -80.0, YC, CT, -11.3, -13.9))

# ------------------------------------------------------------------------------------------------ the south stair
O, A, Q = np.array([-85.9, 9.6]), np.array([.545, -.838]), np.array([.838, .545]); W = lambda u, w, y: np.array([*(O + A * u + Q * w), y])[[0, 2, 1]]
L1, L2, L3, L4 = 2.02, YC, 5.80, 7.60
for u in (0, -2.1): add("tr_white", pipe([W(u, 0, 0), W(u, 0, 11.55), W(u, 0, 11.62)], [.21, .21, .16], n=14))
add("tr_white", *[beam(W(0, 0, y), W(-2.1, 0, y), .18, .3) for y in (11.4, L3 - .2, L2 - .2, L1 - .2)])
fl = lambda u0, u1, w0, w1: Polygon([tuple((O + A * u + Q * w)) for u, w in ((u0, w0), (u1, w0), (u1, w1), (u0, w1))])
DECK = Polygon([tuple(O + A * .6 + Q * -1.95), tuple(O + A * .6 + Q * 1.95), (-80.6, 8.2), (-80.6, ZS + .02), (-87.2, ZS + .02)])
UP_ = Polygon([tuple(O + A * .6 + Q * -1.95), tuple(O + A * .6 + Q * 1.95), (-81.8, 8.4), (-81.8, B0 + .02), (-82.72, B0 + .02), (-82.72, 3.6), (-86.4, 3.6), (-87.2, ZS)])
for p, y in ((DECK, L2), (UP_, L4), (fl(-2.2, -4.1, -1.95, 3.3), L1), (fl(-2.2, -4.1, -1.95, 1.95), L3)): add("tr_clad", flat(p, y - .26, y))
def flight(w, y0, y1, u0, u1, n):
    V = []; T = []
    for s in (-.75, .75): V.append(beam(W(u0, w + s, y0 - .05), W(u1, w + s, y1 - .05), .06, .28))
    for i in range(1, n): t = i / n; c = W(u0 + (u1 - u0) * t, w, y0 + (y1 - y0) * t); T.append(box(c, np.array([Q[0], 0, Q[1]]) * .72, (0, .025, 0), np.array([A[0], 0, A[1]]) * .15))
    add("tr_clad", *V); add("tr_tread", *T)
    for s in (-.78, .78): rail([W(u0, w + s, y0), W(u1, w + s, y1)], np.array([Q[0], 0, Q[1]]) * np.sign(s), down=.1)
flight(-1.12, 0.0, L1, .9, -2.2, 12); flight(1.12, L1, L2, -2.2, .6, 11); flight(-1.12, L2, L3, .6, -2.2, 11); flight(1.12, L3, L4, -2.2, .6, 11)
q3 = lambda *a: np.array([*a[:2], 0]) if False else np.array([a[0], a[2], a[1]], float)
nQ, nA = np.array([Q[0], 0, Q[1]]), np.array([A[0], 0, A[1]])
for y, w1 in ((L1, 3.3), (L3, 1.95)):
    rail([W(-4.07, -1.92, y), W(-4.07, w1 - .03, y)], -nA); rail([W(-2.2, -1.92, y), W(-4.07, -1.92, y)], -nQ); rail([W(-4.07, w1 - .03, y), W(-2.2, w1 - .03, y)], nQ)
rail([W(-2.23, 1.95, L1), W(-2.23, 3.27, L1)], nA)
for y, x1, z1 in ((L2, -80.6, 8.2), (L4, -81.8, 8.4)):
    a = W(.6, 1.95, y); e = np.array([x1, y, z1 - .02]); g = e - a; rail([a, e], np.array([-g[2], 0, g[0]]) / np.hypot(g[0], g[2]) * (1 if -g[2] * 0 + g[0] > 0 else -1)); rail([e, (x1 - .02, y, B0 + .3 if y == L4 else ZS + .05)], (1, 0, 0))
    b = W(.6, -1.95, y); rail([b, (-87.17, y, ZS + .05)] if y == L2 else [b, (-87.17, y, ZS), (-86.37, y, 3.62)], (-1, 0, 0))
rail([(-86.37, L4, 3.62), (-86.37, L4, B1 + .1)], (-1, 0, 0))
add("tr_white", *[beam(W(-3.9, w, L1 - .3), W(-2.1, 0, .1), .1) for w in (-1.6, 3.0)], *[beam((x, L2 - .25, 8.0), (x, 2.7, ZS), .09) for x in (-86.4, -83.4, -81.0)], *[beam((x, L4 - .25, 8.2), (x, 6.5, ZS), .09) for x in (-86.2, -82.2)])

# ------------------------------------------------------------------------------------------------ the lift tower between the stand and the clubrooms (2012, the aerial)
add("tr_render", bx(-82.6, -79.6, 0, 9.9, -24.0, -26.9)); add("tr_white", bx(-87.0, -79.2, 9.9, 10.1, -23.9, -29.4)); add("tr_clad", bx(-86.6, -82.6, 6.9, 7.3, -23.3, -29.0)); add("tr_white", *[tube((x, 0, z), (x, 9.9, z), .12, n=8) for x, z in ((-86.4, -24.3), (-86.4, -28.7), (-79.6, -28.7))]); add("ac_unit", bx(-82.4, -80.6, 10.1, 11.0, -24.6, -26.4), s=1.0)

# ------------------------------------------------------------------------------------------------ the two dead gums, drawn from photo 06 on a plane through each trunk square to that camera
C6 = np.array([-62.44, 1.34, 39.32]); T6 = np.array([-97.73, 14.89, -53.26]); F6 = 480 / math.tan(math.radians(42.46 / 2)); ro = math.radians(3.07)
f6 = (T6 - C6) / np.linalg.norm(T6 - C6); r6 = np.cross(f6, (0, 1, 0)); r6 /= np.linalg.norm(r6); u6 = np.cross(r6, f6); r_, u_ = r6 * math.cos(ro) + u6 * math.sin(ro), -r6 * math.sin(ro) + u6 * math.cos(ro)
def onto(u, v, foot, lean=0.0):
    n = np.array([C6[0] - foot[0], 0, C6[2] - foot[1]]); n /= np.linalg.norm(n); d = f6 + r_ * (u - 640) / F6 - u_ * (v - 480) / F6; return C6 + d * (((np.array([foot[0], 0, foot[1]]) - C6) @ n) / (d @ n)) + n * lean
TA = [([(455, 668), (456, 600), (455, 530), (455, 462)], .42, .36, 0), ([(455, 470), (432, 440), (410, 420), (400, 385), (404, 355), (418, 338)], .24, .12, .3), ([(418, 338), (410, 318), (385, 315), (352, 330), (338, 326)], .10, .04, .6), ([(400, 400), (372, 392)], .12, .05, -.3),
      ([(418, 338), (416, 300), (421, 262), (438, 230)], .10, .04, .2), ([(455, 465), (462, 430), (476, 395), (480, 360), (497, 335), (514, 318)], .24, .13, -.3), ([(480, 360), (462, 326), (440, 298), (420, 270), (410, 228)], .16, .06, -.6), ([(440, 298), (452, 262), (455, 204)], .10, .03, -.8), ([(514, 318), (505, 290), (496, 272)], .09, .04, -.5),
      ([(514, 318), (522, 300), (540, 280), (560, 250), (526, 240)], .11, .03, -.9), ([(476, 420), (456, 384), (440, 376)], .14, .09, .5)]
TB = [([(571, 695), (568, 660), (570, 610), (576, 560), (578, 505)], .46, .36, 0), ([(578, 512), (560, 470), (545, 430), (528, 395), (520, 350), (514, 318)], .27, .12, .3), ([(578, 505), (588, 455), (592, 400), (600, 350), (618, 312)], .26, .17, -.2), ([(618, 312), (636, 272), (642, 238), (630, 190), (612, 150), (584, 118)], .16, .05, -.5),
      ([(618, 322), (640, 300), (652, 292)], .10, .05, .3), ([(582, 520), (604, 494), (626, 466)], .16, .10, .6)]
for foot, T in (((-78.37, 10.48), TA), ((-72.77, 15.52), TB)):
    b = onto(*T[0][0][0], foot); drop = b[1] + .15
    for P, r0, r1, lean in T:
        m = "tr_pale" if T is TB else "tr_bark"      # photo 07: the near one bleached all over, the other grey-brown
        c = np.array([onto(u, v, foot, lean * i / max(1, len(P) - 1)) for i, (u, v) in enumerate(P)])
        if P is T[0][0]: c[0, 1] = -.1      # the ground there is the model's flat lawn: the trunk runs down to it
        for _ in range(2): c = np.concatenate([c[:1], np.stack([c[:-1] * .75 + c[1:] * .25, c[:-1] * .25 + c[1:] * .75], 1).reshape(-1, 3), c[-1:]])      # round the corners
        c[1:-1] += rng.normal(0, .012, (len(c) - 2, 3))
        r = np.linspace(r0, r1, len(c)) * .62; r = r * (1 + .05 * rng.normal(size=len(r)))
        if P is T[0][0]: r[:4] *= (1.5, 1.35, 1.15, 1.05)
        add(m, pipe(c, np.abs(r), n=9), sh=False)

# ------------------------------------------------------------------------------------------------ the boundary fence: real pipes and posts on the picture fence, and on past the stand and the clubrooms
import json
turf = np.array(json.load(open(os.path.join(HERE, "measure", "outline_model.json")))["turf_edge"]); k.bend("fence_bow", "", lambda V: np.c_[np.minimum(V[:, 0], -67.0), V[:, 1:]]); k.drop("fence_pal", ""); k.drop("fence_hoard", "", lambda c: c[:, 0] < -66.7)
a_ = np.degrees(np.arctan2(turf[:, 1] + 8.65, turf[:, 0] - 4.17)) % 360; o = np.argsort(a_); turf, a_ = turf[o], a_[o]; mid = np.array([4.17, -8.65])
ring = mid + (turf - mid) * (1 + .22 / np.linalg.norm(turf - mid, axis=1, keepdims=True)); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.r_[ring, ring[:1]], axis=0), axis=1))]; ring = np.r_[ring, ring[:1]]; at = lambda t: np.stack([np.interp(t % s[-1], s, ring[:, i]) for i in (0, 1)], -1)
sa = lambda x, z: s[np.argmin(np.hypot(ring[:, 0] - x, ring[:, 1] - z))]; g0, g1 = sa(-66.35, 22.9), sa(-44.8, -83.9)      # the gap: from the lawn south of the stand to the clubrooms' far end
n = round((g1 - g0) / 1.45); G = at(np.linspace(g0, g1, n + 1)); u = np.linspace(g0, g1, n + 1) / 16.0
Vg = np.concatenate([quad((a[0], 0, a[1]), (b[0], 0, b[1]), (b[0], 1, b[1]), (a[0], 1, a[1])) for a, b in zip(G[:-1], G[1:])]); k.add("rail_open", Vg, uv=np.concatenate([[[(p, 1), (q, 1), (q, 0)], [(p, 1), (q, 0), (p, 0)]] for p, q in zip(u[:-1], u[1:])]), node="fence")
F = [G]
for n_ in ("fence_hoard", "fence_rail"):
    p = k.find(n_)[0]; V = p.V[p.keep]; T_ = k.acc(p.src["attributes"]["TEXCOORD_0"])[p.T.ravel()].reshape(-1, 3, 2)[p.keep]; i = (V[..., 1] < .01).sum(1) == 2; F.append([[(*t[o_][[0, 2]], w[o_][0]) for o_ in np.flatnonzero(t[:, 1] < .01)] for t, w in zip(V[i], T_[i])])
seg = [((*a, p), (*b, q)) for a, b, p, q in zip(G[:-1], G[1:], u[:-1], u[1:])] + [(a, b) for q in F[1:] for a, b in q]; V = []; posts = []
for a, b in seg:       # a solid post stands only where the picture has one: at the panels' joints, 2.5 m apart (photo 08)
    P3 = lambda q, y: np.array([q[0], y, q[1]]); V += [tube(P3(a, .985), P3(b, .985), .03, n=6), tube(P3(a, .05), P3(b, .05), .018, n=4)]; (p, q), (a, b) = sorted((a[2] * 16, b[2] * 16)), sorted((a, b), key=lambda t: t[2])
    for h in np.arange(np.ceil((p - .025) / 2.5), np.floor((q - .025) / 2.5) + 1) * 2.5 + .025: posts.append(np.array(a[:2]) + (np.array(b[:2]) - a[:2]) * (h - p) / max(q - p, 1e-6))
for n_, c in enumerate(posts):
    if all(np.hypot(*(c - o_)) > .3 for o_ in posts[:n_]): V.append(tube(P3(c, 0), P3(c, 1.02), .035, n=6))
print("fence: solid posts", sum(all(np.hypot(*(c - o_)) > .3 for o_ in posts[:n_]) for n_, c in enumerate(posts)), "metres of picture per tile", np.percentile([np.hypot(b[0] - a[0], b[1] - a[1]) / max(abs(b[2] - a[2]), 1e-6) for a, b in seg], [5, 50, 95]).round(2))
k.add("tr_pipe", np.concatenate(V), node="fence")

# the black palisade: from the south wall past the stair, clear of its landing, round to the back (06, 07)
P = [(-83.0, ZS + .03), (-83.35, 10.3), (-84.5, 16.4), (-94.5, 17.0), (-94.5, 7.4)]; V = []
for a, b in zip(P[:-1], P[1:]):
    a, b = np.array([a[0], 0, a[1]]), np.array([b[0], 0, b[1]]); L = np.linalg.norm(b - a); V += [beam(a + (0, y, 0), b + (0, y, 0), .04, .04) for y in (.22, 1.62)] + [beam(a + (b - a) * t, a + (b - a) * t + (0, 1.8, 0), .025, .025, up=(b - a) / L) for t in (np.arange(int(L / .125)) + .5) / int(L / .125)]
    V += [beam(a + (b - a) * t, a + (b - a) * t + (0, 1.86, 0), .065, .065, up=(b - a) / L) for t in np.linspace(0, 1, max(2, round(L / 2.4) + 1))]
add("tr_black", *V, sh=False)

# from the lawn's end by the stand the fence is open wire, no white panels behind it (06, 07); the wire, the panels and the stand's roof no paler than the film can hold
print("fence panels opened", k.move("fence_rail", "rail", lambda c: np.degrees(np.arctan2(c[:, 0] - 4.17, -(c[:, 2] + 8.65))) % 360 > 230, "rail_open"))
for m in k.j["materials"]:
    if m["name"] in ("rail", "rail_open", "canopy"): m["pbrMetallicRoughness"]["baseColorFactor"] = [dict(rail=.5, rail_open=.32, canopy=.6)[m["name"]]] * 3 + [1]
k.save(OUT + "/traeger.glb"); print("before", before, "seats", {c: len(S) for c, S in seats.items()}, sum(map(len, seats.values())), "stand floor", round(YC, 2))

# four of the town's gums stood in the lift tower, the clubrooms' end and the stair: no photo has them (06, w04, 2012)
g = Kit(BASE + "/traeger_backdrop_part1.glb"); V = g.find("gum_bark")[0].V; c = V.mean(1); low = c[V[:, :, 1].min(1) < .6][:, [0, 2]]; gone = np.array([(-78.0, -28.1), (-83.2, -29.5), (-87.9, 15.3), (-85.0, 18.9)])
def cut(c):
    m = (np.abs(c[:, 0] + 83) < 14) & (np.abs(c[:, 2] + 7) < 36); q = c[m][:, [0, 2]]; other = low[np.hypot(*(low[:, None] - gone[None]).transpose(2, 0, 1)).min(1) > 2.0]; other = other[np.hypot(other[:, 0] + 83, other[:, 1] + 7) < 60]
    a = np.hypot(*(q[:, None] - gone[None]).transpose(2, 0, 1)).min(1); b = np.hypot(*(q[:, None] - other[None]).transpose(2, 0, 1)).min(1); m[m] = (a < b) & (a < 7); return m
for n_ in ("gum_leaf", "gum_bark", "gum_far"): g.drop(n_, "", cut)
g.save(OUT + "/traeger_backdrop_part1.glb")
