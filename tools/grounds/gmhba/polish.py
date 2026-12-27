"""GMHBA Stadium as it stands in 2026: base glb in, finished glb and seat files out (glbkit, no Blender).

    python polish.py BASE_DIR SEATS_DIR OUT_DIR       # BASE_DIR: the ground's folder before this pass; SEATS_DIR: its seat files

What it does: the roofs of the north, west and south stands are taken out and built again as they are, one folded ring round three
sides: every fold a ridge from its outer tip in to a level front edge, a white fabric tent between two ridges at the front, the
north stand's folds higher, with the solar panels on them. Plan positions were read off today's top-down aerial (0.31 m a pixel,
its lean taken out), heights solved from the 2024 drone photo (camera fitted to 2.2 pixels on 60 points) and the north face from
the January 2025 photo (camera fitted on the same roof tips). Metres, x east, y up, z south, 0, 0 the middle of the model.
"""
import io, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(HERE))
from glbkit import Kit, quad, box, beam, tube, pipe

BASE, SEATS, OUT = sys.argv[1:4]
A3 = lambda *a: np.array(a, float); UP = A3(0, 1, 0)
K = Kit(os.path.join(BASE, "gmhba.glb"))

# ------------------------------------------------------------------------------------------------ the kit
TILE = {}
def auto_uv(V, m):
    tu, tv = TILE.get(m, (1, 1)); V = np.asarray(V, float).reshape(-1, 3, 3); n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); L = np.linalg.norm(n, axis=1, keepdims=True); n = n / np.where(L < 1e-12, 1, L)
    h = np.hypot(n[:, 0], n[:, 2]); t = np.where((h > 1e-6)[:, None], np.stack([-n[:, 2], n[:, 0]], 1) / np.where(h < 1e-6, 1, h)[:, None], [[1., 0]]); flat = np.abs(n[:, 1]) > .7
    u = np.where(flat[:, None], V[:, :, 0], V[:, :, 0] * t[:, :1] + V[:, :, 2] * t[:, 1:]) / tu; v = np.where(flat[:, None], V[:, :, 2], -V[:, :, 1]) / tv; return np.stack([u, v], -1)


def add(m, V, uv=None, node="polish"):
    if len(V): V = np.asarray(V, float).reshape(-1, 3, 3); K.add(m, V, uv=auto_uv(V, m) if uv is None else uv, node=node)


def png(im): b = io.BytesIO(); im.save(b, "PNG"); return b.getvalue()
def ribs(w, h, base, line, every, wide=2, axis=0, noise=4):
    """A sheet with a line every so many pixels (axis 0: upright lines)."""
    a = np.ones((h, w, 3)) * base + np.random.RandomState(1).randn(h, w, 1) * noise
    for q in range(0, w if axis == 0 else h, every):
        if axis == 0: a[:, q:q + wide] = line
        else: a[q:q + wide] = line
    return png(Image.fromarray(np.clip(a, 0, 255).astype("u1")))
FONT = "C:/Windows/Fonts/arialbd.ttf"
def words(name, w, h, bg, texts, rough=.6, em=None, alpha=False):
    im = Image.new("RGBA" if alpha else "RGB", (w, h), bg); d = ImageDraw.Draw(im)
    for x, y, txt, size, col in texts: d.text((x, y), txt, font=ImageFont.truetype(FONT, size), fill=col, anchor="mm")
    K.paint(name, rough=rough, tex=png(im), em=em, cut=alpha)


K.paint("zinc", tex=ribs(128, 32, (118, 126, 133), (100, 107, 114), 16), rough=.8); TILE["zinc"] = (2, 2)
K.paint("zinc_under", tex=ribs(128, 32, (222, 221, 217), (184, 183, 181), 8, 3), rough=.85); TILE["zinc_under"] = (2, 2)
K.paint("membrane_lit_gm", (238, 240, 236), rough=.8); K.paint("rf_steel", (205, 208, 209), rough=.6); K.paint("edge_dark", (58, 62, 68), rough=.6); K.paint("eave_pale", (200, 203, 204), rough=.65)
K.paint("louvre", tex=ribs(32, 64, (214, 218, 220), (120, 126, 132), 16, 6, 1), rough=.7); TILE["louvre"] = (1, 1.6)
_p = np.ones((128, 128, 3)) * (30, 36, 50); _p[::32] = _p[1::32] = (118, 126, 138); _p[:, ::64] = _p[:, 1::64] = (118, 126, 138); K.paint("panels", tex=png(Image.fromarray(_p.astype("u1"))), rough=.85); TILE["panels"] = (3.4, 4.)
K.paint("lamp_face", (236, 238, 240), rough=.5); K.paint("roof_lamp", (236, 238, 240), rough=.5, em=5);      # the names Oval3DTowers.gd lights at night: the four towers' lamps, the lamps along the roofs
K.paint("gm_case", (70, 73, 78), rough=.7)

# ------------------------------------------------------------------------------------------------ where the roofs' folds are
lean = lambda p, h: A3(p[0] * (1 - h / 2100), h, p[1] * (1 - h / 2100))
# the north (Joel Selwood) stand: 17 tips west to east, the 18 low corners between them, the ridges' front ends, where the tents start
JT = [(-31.75, -123.4), (-21.9, -126.75), (-11.4, -128.9), (-1.1, -130.25), (9.1, -130.75), (19.65, -130.15), (30, -128.5), (40.15, -125.9), (50.15, -122.25), (59.6, -117.75), (68.6, -112.4), (77.25, -106.5), (84.9, -99.65), (92, -92.15), (98.6, -83.6), (104.35, -74.85), (108.75, -64.4)]
JN = [(-34.75, -117), (-25.1, -121), (-15.25, -123.75), (-5.5, -125.65), (4.25, -126.25), (14, -126.1), (24.25, -125), (34, -122.75), (43.75, -120.15), (53.1, -115.75), (62, -111.25), (70.25, -106), (77.9, -100.25), (85.35, -93), (92, -84.75), (97.75, -76.75), (103, -67.3), (106.6, -59)]
JI = [(-16.7, -83.73), (-10.7, -85.65), (-4.43, -87.1), (2.07, -87.96), (8.46, -88.07), (14.84, -87.73), (21.2, -86.78), (27.4, -85.14), (33.5, -83), (39.3, -80.28), (44.9, -77), (50.2, -73.2), (55.1, -69), (59.5, -64.2), (63.6, -59), (67.1, -53.6), (69.9, -48.1)]
JA = [(-25.2, -95.2), (-17.52, -95.8), (-10.23, -98.06), (-2.75, -99.43), (4.81, -100.2), (12.36, -100.15), (19.95, -99.3), (27.27, -97.83), (34.6, -95.66), (41.64, -92.76), (48.33, -89.03), (54.6, -84.82), (60.53, -80.05), (65.96, -74.74), (70.98, -69.02), (75.25, -62.75), (78.91, -56.12)]
hT = [26.4, 26.9, 27.7, 27.9, 28.2, 28.7, 28.9, 28.9, 28.9, 28.9, 29.1, 28.6, 28.2, 27.7, 27.0, 26.0, 25.4]; hI = [22.7, 23.8, 24.4, 24.8, 25.1, 25.4, 25.7, 25.9, 25.8, 25.7, 25.5, 25.2, 24.8, 24.3, 23.9, 23.2, 22.5]
hM = [24.2, 25.0, 25.8, 26.1, 26.6, 26.8, 26.9, 27.0, 27.0, 26.9, 27.0, 26.8, 26.2, 25.7, 25.0, 24.0, 23.3]; hA = [22.4, 23.3, 24.0, 24.2, 24.7, 24.9, 25.1, 25.2, 25.3, 25.2, 25.1, 24.9, 24.7, 24.2, 24.0, 23.3, 22.4]
hI = [h - .7 for h in hI]; hM = [h - .4 for h in hM]; hA = [h - .7 for h in hA]      # the front edge: 27 Dec, the June 2024 photo from the south end
hN = [21.4] + [(a + b) / 2 - (5.1 if i < 8 else 5.7) for i, (a, b) in enumerate(zip(hT, hT[1:]))] + [20.8]
# the ring round the west and south: fold -1 starts under the north stand's west end; tips, low corners, front ends, tents' starts
RT = [(-36.1, -106.3), (-45.2, -102.2), (-54.55, -95.3), (-62.5, -88.85), (-70.45, -81.05), (-77.65, -73.2), (-83.95, -64.5), (-89.5, -55.55), (-94.85, -46.1), (-99.3, -37.1), (-103.05, -28.05), (-106.3, -18.7), (-109.55, -8.6), (-111.6, 1.0), (-113.85, 12.2), (-114.8, 22.2), (-115.65, 32.9), (-115.1, 43.9), (-113.85, 53.9), (-112.45, 64.45), (-109.95, 75), (-106.05, 85.8), (-100.9, 95.5), (-94.6, 105), (-87.4, 113.7), (-79.2, 121.3), (-69.65, 127.5), (-59.85, 133.3), (-49.35, 137.5), (-38.4, 140.5), (-27.25, 142.4), (-16.1, 142.85), (-4.9, 142.15), (6.25, 139.9)]
RV = [(-39.5, -100), (-48.2, -95.45), (-56.4, -89.65), (-64.1, -82.5), (-71.35, -74.85), (-77.95, -66.8), (-84.08, -58.3), (-89.45, -49.45), (-94.3, -40.3), (-98.35, -31.5), (-101.95, -22.2), (-105, -12.9), (-107.7, -3.35), (-109.4, 6.4), (-111.05, 16.8), (-111.9, 27.5), (-111.8, 37.8), (-111.5, 47.9), (-109.95, 58.3), (-108, 68.6), (-104.95, 78.9), (-100.5, 88.95), (-94.9, 98.15), (-87.9, 106.95), (-80.5, 114.85), (-72.25, 121.6), (-62.9, 127.5), (-53.15, 132), (-43, 135.8), (-32.35, 138.15), (-21.55, 139.3), (-10.75, 139.15), (0, 137.65), (10.85, 135)]
RI = [(-25.5, -80.3), (-31.3, -77.2), (-37.4, -72.5), (-43.9, -68), (-49.6, -61.2), (-55.4, -55), (-60.7, -48), (-65.4, -40.8), (-69.6, -33.3), (-73.24, -25.7), (-76.7, -17.6), (-79.55, -9.5), (-82, -1.5), (-83.8, 6.8), (-85.4, 15.5), (-86.35, 24), (-86.8, 32.65), (-86.55, 41.25), (-85.7, 49.9), (-84.25, 58.4), (-82.2, 66.8), (-79.7, 73.7), (-76.05, 80.75), (-71.6, 87.3), (-66.46, 93.2), (-60.6, 98.5), (-54.2, 103.15), (-47.3, 107), (-40, 110), (-32.4, 112.1), (-24.6, 113.35), (-16.7, 113.7), (-8.8, 113.1), (-1.1, 111.6)]
RA = [(-35, -92.7), (-41.2, -85), (-48.37, -79.66), (-55.33, -73.44), (-62.02, -66.43), (-68.05, -59.02), (-73.65, -51.34), (-78.4, -43.19), (-82.74, -34.84), (-86.3, -25.6), (-89.76, -17.85), (-92.95, -9.14), (-95.3, -.4), (-97.65, 8.66), (-99.17, 18.16), (-100.03, 27.73), (-100.01, 37.26), (-99.36, 46.87), (-98.18, 56.39), (-96.25, 65.72), (-93.5, 74.7), (-89.54, 83.24), (-84.8, 91.4), (-78.91, 98.78), (-72.3, 105.44), (-65.07, 111.42), (-57.1, 116.37), (-48.59, 120.44), (-39.78, 123.56), (-30.55, 125.6), (-21.21, 126.55), (-11.77, 126.45), (-2.46, 125.09), (7, 122.9)]
n_ = len(RT); rT = [22.0 if i < 6 else 21.6 if 18 <= i <= 23 else 21.9 for i in range(n_)]; rV = [19.7] + [19.6] * (n_ - 2) + [20.1]; rI = [21.9] * n_; rA = [20.3] * n_

ROOF = []                                                                # every top face, for heights under the roof (cap)
TH = .34
def sheet(P, ridge, fall, m="zinc"):
    """One plane of a fold (corners in order), its underside TH lower; the ribs run down the fall."""
    P = np.asarray(P, float); T = np.array([P[[0, i, i + 1]] for i in range(1, len(P) - 1)]); r = ridge * [1, 0, 1]; r /= np.linalg.norm(r); f = np.cross(r, UP); uv = np.stack([T @ r, T @ f * 1.1], -1)
    add(m, T, uv / 2, "roofs"); add("zinc_under", T - [0, TH, 0], uv / 2, "roofs"); ROOF.append(T)


def strip(a, b, w0, w1, y0, y1, side):
    """A box along a to b, from w0 to w1 off the line toward side, y0 to y1 over it (both ends given as heights over the line)."""
    q = [a + side * w + UP * y for w, y in ((w0, y0), (w1, y0), (w1, y1), (w0, y1))]; r = [p + b - a for p in q]
    return np.concatenate([quad(q[i], q[(i + 1) % 4], r[(i + 1) % 4], r[i]) for i in range(4)] + [quad(*q), quad(*r)])


def fold(T, Mh, I, NL, AL, NR, AR, tent=None, solar=(0, 0), last=5.0, louvre=False, flat_l=None):
    """One fold: tip T, front end I, its two low sides (outer corner N, tent's start A). Mh: the ridge's height at the break 1.8 m outside the tents' line, or None for a straight ridge."""
    d = (I - T) * [1, 0, 1]; L = np.linalg.norm(d); d /= L; s = ((AL + AR) / 2 - T) @ d - 1.8; M = T + (I - T) * s / L
    if Mh is not None: M[1] = Mh
    side = np.cross(d, UP); side *= np.sign(side @ (AR - AL)) or 1                  # toward the right-hand low side
    for N, A, sg in ((NL, AL, -1), (NR, AR, 1)):
        sheet([T, N, A, M], d, side * sg); sheet([M, A, I], d, side * sg); e = N - T; o = -d
        add("eave_pale", strip(T + UP * .05, N + UP * .05, -.02, .22, -.72, 0, o), node="roofs")                            # the deep pale edge
        add("rf_steel", beam(A - UP * (TH + .16), I - UP * (TH + .16), .22, .34), node="roofs")
        if solar[0 if sg < 0 else 1]:
            w = solar[0 if sg < 0 else 1]; n = np.cross(T - M, A - M); n *= np.sign(n[1]); n /= np.linalg.norm(n); r = (T - M) / np.linalg.norm(T - M); f = np.cross(n, r); f *= np.sign(f @ (side * sg)); Lr = np.linalg.norm(T - M)
            for a, b, w1 in ((.7, Lr * .5, w), (Lr * .5, Lr - last, w if isinstance(w, int) or solar[0] and solar[1] else w * .62)):
                q = [M + r * u + f * v + n * .16 for u, v in ((a, .25), (b, .25), (b, w1), (a, w1))]; t = [M + r * u + f * v + n * .0 for u, v in ((a, .25), (b, .25), (b, w1), (a, w1))]
                uv = np.array([(a, .25), (b, .25), (b, w1), (a, w1)]) / [3.4, 4.0]; add("panels", quad(*q), uv[[0, 1, 2, 0, 2, 3]].reshape(2, 3, 2), "roofs"); [add("edge_dark", quad(q[i], q[(i + 1) % 4], t[(i + 1) % 4], t[i]), node="roofs") for i in range(4)]
    add("rf_steel", beam(M - UP * (TH + .2), I - UP * (TH + .2), .3, .42), node="roofs"); add("rf_steel", beam(T - UP * (TH + .2), M - UP * (TH + .2), .26, .36), node="roofs")
    return M


def tent(A, Il, Ir, louvre=False):
    """The white fabric between two ridges' front ends: a low peak on a hanging post in its middle, cables from the post's foot."""
    if louvre:
        T = np.array([[A, Il, Ir]]); add("membrane_lit_gm", T, node="roofs"); [add("rf_steel", beam(Il + (A - Il) * f - UP * .08, Ir + (A - Ir) * f - UP * .08, .14, .12), node="roofs") for f in (.16, .34, .52, .7)]; ROOF.append(T); return
    base = lambda a, b, c: A * a + Il * b + Ir * c; F = base(.3, .35, .35) + UP * 1.05; m = 5; R = []
    for p, q in ((A, Il), (Il, Ir), (Ir, A)):
        for i in range(m):
            for j in range(2):                                          # the cloth hangs between the peak and the edges
                h = lambda t, u: (lambda e: e + (F - e) * t - UP * (.32 * np.sin(np.pi * t) ** 1.0 * (1 if 0 < t < 1 else 0)))(p + (q - p) * u); t0, t1, u0, u1 = j / 2, (j + 1) / 2, i / m, (i + 1) / m
                R += [[h(t0, u0), h(t0, u1), h(t1, u1)], [h(t0, u0), h(t1, u1), h(t1, u0)]]
    R = np.array(R); add("membrane_lit_gm", R, node="roofs"); ROOF.append(np.array([[A, Il, Ir]])); g = F - UP * 1.9; add("rf_steel", tube(F, g, .07, .07, 6), node="roofs")
    for p in (A, Il, Ir): add("edge_dark", beam(g, p - UP * .35, .045, .045), node="roofs")


N0 = [lean(p, h) for p, h in zip(JT, hT)]; NN = [lean(p, h) for p, h in zip(JN, hN)]; NI = [lean(p, h) for p, h in zip(JI, hI)]; NA = [lean(p, h) for p, h in zip(JA, hA)] + [lean((82.5, -49.25), 21.5)]; JE = lean((-24.25, -80.75), 21.95)
walk = []
for i in range(17):
    both = 1 <= i <= 11; M = fold(N0[i], hM[i], NI[i], NN[i], NA[i], NN[i + 1], NA[i + 1], solar=(3.9 if i >= 1 else 0, 3.9 if i <= 12 else 0), last=5.2 if i else 6.5)
    v = lambda A, N: A + (N - A) / np.linalg.norm(N - A) * 1.8
    walk += [v(NA[i], NN[i]), M] + ([v(NA[17], NN[17])] if i == 16 else []); tent(NA[i], JE if i == 0 else NI[i - 1], NI[i])
for a, b in zip(walk, walk[1:]):                                         # the white service walk over the folds where the ridges break, its rail
    d = (b - a) / np.linalg.norm(b - a); o = np.cross(d, UP); o *= np.sign(o @ (a * [1, 0, 1])) or 1; o = o * [1, 0, 1] / np.linalg.norm(o * [1, 0, 1]); add("rf_steel", strip(a, b, -.45, .45, .1, .2, o), node="roofs")
    [add("rf_steel", beam(a + UP * (h + .2) - o * .42, b + UP * (h + .2) - o * .42, .06, .06), node="roofs") for h in (.5, 1.0)]; [add("rf_steel", beam(p + UP * .1 - o * .42, p + UP * 1.2 - o * .42, .06, .06), node="roofs") for p in (a, (a + b) / 2)]
W0 = [lean(p, h) for p, h in zip(RT, rT)]; WN = [lean((-30.5, -105), 20.0)] + [lean(p, h) for p, h in zip(RV, rV)]; WI = [lean(p, h) for p, h in zip(RI, rI)]; WA = [lean((-25.6, -95), 20.5)] + [lean(p, h) for p, h in zip(RA, rA)]
WA[-1][1] = 20.6
for i in range(n_):
    fold(W0[i], None, WI[i], WN[i], WA[i], WN[i + 1], WA[i + 1])
    if i: tent(WA[i], WI[i - 1], WI[i], louvre=i in (13, 21))
b_ = lambda t: NN[0] + (NA[0] - NN[0]) * t; z_ = (WN[0][2] - NN[0][2]) / (NA[0][2] - NN[0][2])      # the ring runs on into the north stand: the narrow sheet between their two edges (it stood open, sky showed beside the scoreboard)
for q in ([WN[0], b_(z_), NA[0], WA[0]], [WA[0], NA[0], JE, WI[0]]): V = quad(*q); add("zinc", V + UP * .01, node="roofs"); add("zinc_under", V - UP * TH, node="roofs")
FRONT = [[WI[0], JE] + NI, WI]
# where the real floodlights hang, metres along each edge (traced from the photos of June 2024 and December 2025): bunched beside the Reg Hickey, none behind the two goals, a long run down the west
LAMPS = [[L_ + 1.4 for L_ in (2.1, 3.7, 6.4, 7.9, 9.2, 10.5, 12.5, 14.1, 15.4, 16.7, 19.2, 20.5, 84.6, 86.0, 88.5, 89.8, 90.9, 92.2, 93.7, 96.0, 97.2, 98.5, 100.8, 102.0, 103.2, 104.4, 105.6, 106.9, 108.5)],
         [1.4, 9.0, 15.4, 17.6, 21.5, 24.2, 32.0, 35.0, 44.0, 50.2, 52.2, 58.5, 66.5, 68.5, 74.9, 77.2, 81.4, 90.3, 97.5, 100.8, 106.5, 111.9, 115.0, 120.7, 125.9, 128.6, 132.0, 134.6, 136.1, 138.7, 141.5, 144.4, 147.1, 150.0, 152.4,
          154.9, 158.0, 160.5, 163.2, 166.4, 169.0, 170.9, 172.7, 177.3, 178.6, 179.8, 181.1, 183.5, 186.1, 188.7, 191.7, 194.0, 196.3, 197.5, 255.8, 257.7, 258.9, 260.2, 262.8, 264.0, 265.2, 266.4]]
for F, AT in zip(FRONT, LAMPS):                                                          # the front edge: a dark round gutter, the floodlights hung under it
    add("edge_dark", pipe([p - UP * .1 for p in F], .17, 8), node="roofs")
    done = 0.
    for a, b in zip(F, F[1:]):
        t = (b - a) / np.linalg.norm(b - a); o = np.cross(t, UP); o *= np.sign(o @ (a * [1, 0, 1])); L = np.linalg.norm(b - a); done += L
        for u in [q - done + L for q in AT if done - L <= q < done]:
            c = a + t * u - UP * .62 + o * .5; f = -o * .75 - UP * .66; f /= np.linalg.norm(f); u_ = np.cross(f, t); add("gm_case", box(c, t * .34, u_ * .24, f * .13), node="roofs"); g = c + f * .135; add("roof_lamp", quad(g - t * .3 - u_ * .2, g + t * .3 - u_ * .2, g + t * .3 + u_ * .2, g - t * .3 + u_ * .2), node="roofs"); add("gm_case", beam(c, a + t * u - UP * .1 + o * .5, .06, .06), node="roofs")
RT_ = np.concatenate(ROOF)
def over(x, z, none=99.):
    """The new roofs' top sheet over a place (the lowest where two cross)."""
    a, b, c = (RT_[:, i][:, [0, 2]] for i in range(3)); d = (b[:, 1] - c[:, 1]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 1] - c[:, 1]); d = np.where(np.abs(d) < 1e-9, 1e-9, d)
    u = ((b[:, 1] - c[:, 1]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (z - c[:, 1])) / d; v = ((c[:, 1] - a[:, 1]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (z - c[:, 1])) / d; w = 1 - u - v; k = (u >= -1e-6) & (v >= -1e-6) & (w >= -1e-6)
    return float((u * RT_[:, 0, 1] + v * RT_[:, 1, 1] + w * RT_[:, 2, 1])[k].min()) if k.any() else none


# ------------------------------------------------------------------------------------------------ what goes
hick = lambda c: (c[:, 0] > 26) & (c[:, 2] > -17)                       # the Reg Hickey (east) stand keeps its own roof
print("old roofs out", K.drop("gmhba", "roof", lambda c: ~hick(c) & (c[:, 1] > 14.8)), K.drop("gmhba", "roofg", lambda c: (c[:, 0] < 0)), K.drop("gmhba", "roofd", lambda c: (c[:, 0] < -54) & (c[:, 2] < -43)), K.drop("gmhba", "solar"))
print("old edges out", K.drop("gmhba", "fascia", lambda c: ~hick(c) & (c[:, 1] > 17.3) & ~((c[:, 2] > 82) & (c[:, 1] < 18.6))), K.drop("gmhba", "fascia", lambda c: (c[:, 0] < -64) & (c[:, 2] < -47) & (c[:, 1] > 11)), "struts", K.drop("gmhba", "strut", lambda c: (c[:, 2] < -57) & (c[:, 1] > 15)))
print("corner roof out", [K.drop("jss_roof", m) for m in ("jss_top", "jss_soffit", "jss_fascia", "jss_steel", "jss_clad", "jss_hclad")])

# ------------------------------------------------------------------------------------------------ the plan of the bowl
# a place is (s, n): s metres round the front of the seats (clockwise from bearing 73 degrees), n metres straight out from it.
# FRONT: the line of the first row, metres from C by bearing, read off today's aerial unrolled round C
C0 = np.array([-9.4, 11.35]); B6 = np.arange(0, 360, 6.)
RM = np.array([87.17, 89.67, 92.03, 92.98, 93.44, 93.2, 92.46, 91.12, 88.74, 85.89, 83.15, 79.7, 76.0, 72.81, 70.02, 67.56, 65.91, 65.0, 64.27, 64.66, 65.18, 66.11, 67.14, 69.49, 72.21, 76.1, 80.02, 83.63, 86.72, 88.85, 91.1, 92.79, 93.78, 94.16, 93.58, 92.59, 90.67, 88.46, 85.7, 82.14, 78.52, 75.51, 72.77, 70.3, 68.44, 66.92, 65.76, 65.34, 65.14, 65.36, 65.62, 66.93, 68.42, 70.14, 72.08, 74.13, 76.54, 79.44, 82.13, 84.65])
OFF = np.array([(0, -3), (5, -2.9), (10, -2.6), (15, -2), (20, -1.7), (25, -1.6), (30, -1.4), (35, -1.2), (40, -.8), (45, -.5), (50, .1), (55, .7), (60, 1), (65, 1.1), (70, 1), (75, .8), (80, .9), (90, 1), (100, .9), (110, .7), (120, .5), (130, .9), (140, 1.1), (145, 1.1), (150, 1), (155, 1.2), (165, 1.2), (170, .8), (175, .4), (180, -.3), (183, -.8), (187, -1), (190, -1.4), (195, -1.9), (200, -2.2), (205, -2.6), (210, -2.9), (215, -3.1), (220, -3.3), (225, -3.8), (230, -4), (235, -4.3), (245, -4.2), (250, -4), (255, -3.9), (260, -3.8), (265, -3.7), (270, -3.6), (275, -3.5), (285, -3.8), (309, -4.3), (315, -4.4), (320, -4.5), (325, -4.6), (330, -4.4), (335, -4.1), (340, -3.6), (345, -3.1), (350, -2.9), (355, -2.6)])
per = lambda x, y: (lambda b: np.interp(np.mod(b, 360), np.r_[np.array(x) - 360, x, np.array(x) + 360], np.tile(y, 3)))
rm = per(B6, RM); off = per(OFF[:, 0], OFF[:, 1])
def smooth(a, k): w = np.hanning(k); w /= w.sum(); h = k // 2; return np.convolve(np.r_[2 * a[0] - a[h:0:-1], a, 2 * a[-1] - a[-2:-h - 2:-1]], w, "valid")
B0 = 73.; _b = np.arange(B0 - 40, B0 + 400.01, .05); _r = smooth(rm(_b) + off(_b), 121); _xz = C0 + np.stack([_r * np.sin(np.radians(_b)), -_r * np.cos(np.radians(_b))], 1)
_s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(_xz, axis=0), axis=1))]; _s -= np.interp(B0, _b, _s); _t = np.gradient(_xz, _s, axis=0); _n = np.stack([-_t[:, 1], _t[:, 0]], 1); _n *= np.sign((_n * (_xz - C0)).sum(1).mean())
_n = np.stack([smooth(_n[:, i], 301) for i in (0, 1)], 1); _n /= np.linalg.norm(_n, axis=1)[:, None]; ROUND = float(np.interp(B0 + 360, _b, _s))


SHIFT = [None]                                                           # a stretch where rows swing out from the front line: n + SHIFT(s)
def sb(b): return float(np.interp(b, _b, _s))
def Pn(s, n, y):
    s, n, y = np.broadcast_arrays(np.asarray(s, float), np.asarray(n, float), np.asarray(y, float)); n = n + SHIFT[0](s) if SHIFT[0] else n; x, z, nx, nz = (np.interp(s, _s, a) for a in (_xz[:, 0], _xz[:, 1], _n[:, 0], _n[:, 1])); return np.stack([x + nx * n, y, z + nz * n], -1)


def out(s): return A3(np.interp(s, _s, _n[:, 0]), 0, np.interp(s, _s, _n[:, 1]))
def along(s): o = out(s); return A3(-o[2], 0, o[0])
def sn(x, z, b=None):
    """(s, n) of a plan point; b: about which bearing (73 to 433)."""
    q = np.array([x, z], float); b = b if b is not None else (np.degrees(np.arctan2(x - C0[0], C0[1] - z)) - B0) % 360 + B0; i = int(np.interp(b, _b, np.arange(len(_b))))
    for _ in range(12):
        d = q - _xz[i]; i = int(np.clip(i + round((d @ _t[i]) / (_s[i] - _s[i - 1]) / (1 + max(-.6, (d @ _n[i]) / 90))), 1, len(_s) - 2))
    return float(_s[i]), float((q - _xz[i]) @ _n[i])


def bm(b, m): r = float(rm(b)) + m; return sn(C0[0] + r * np.sin(np.radians(b)), C0[1] - r * np.cos(np.radians(b)), b)
def ln(b0, m0, b1, m1):
    """A line across the rows from a (bearing, metres) of the aerial to another: s as a function of n."""
    (s0, n0), (s1, n1) = bm(b0, m0), bm(b1, m1); return lambda n: s0 + (s1 - s0) * (np.asarray(n, float) - n0) / (n1 - n0)


def at(b): s = sb(b); return lambda n: s + 0 * np.asarray(n, float)
def sh(f, d): return lambda n: f(n) + d


# ------------------------------------------------------------------------------------------------ the bowl's kit
for nm, c, r in (("bowl_step", (146, 146, 142), .9), ("bowl_aisle", (184, 180, 168), .9), ("bowl_conc", (168, 167, 160), .85), ("bowl_navy", (36, 48, 74), .7), ("bowl_dark", (40, 42, 46), .9), ("bowl_glass", (58, 70, 80), .25), ("bowl_rail", (172, 175, 176), .55), ("bowl_floor", (150, 146, 136), .9), ("bowl_soffit", (120, 121, 120), .9), ("bowl_tan", (176, 156, 128), .85), ("bowl_blue", (52, 78, 122), .7), ("bowl_white", (226, 228, 226), .6), ("bowl_pale", (196, 196, 190), .85)): K.paint(nm, c, rough=r)
K.paint("bowl_clear", (190, 206, 204), rough=.2, alpha=.28); NODE = "bowl"
def addb(m, V, uv=None): add(m, V, uv, NODE)


def strip2(m, lo, hi, sec, step=2.6, uvs=None):
    """A strip swept from the line lo to the line hi; sec = [(n, y), ...]; its ends follow the lines."""
    nn = np.array([q[0] for q in sec], float); yy = np.array([q[1] for q in sec], float); a, b = lo(nn), hi(nn)
    if (b - a).max() < .03: return
    k = max(2, int(np.ceil((b - a).max() / step)) + 1); t = np.linspace(0, 1, k)[:, None]; S = a + np.maximum(b - a, 0) * t; A = Pn(S, nn[None], yy[None])
    p, q, r, s = A[:-1, :-1], A[1:, :-1], A[1:, 1:], A[:-1, 1:]; T = np.concatenate([np.stack([p, q, r], 2), np.stack([p, r, s], 2)]).reshape(-1, 3, 3)
    if uvs is None: addb(m, T); return
    L = np.r_[0, np.cumsum(np.hypot(np.diff(nn), np.diff(yy)))]; U = np.broadcast_to(uvs[0] + (uvs[1] - uvs[0]) * t, S.shape); W = np.broadcast_to(1 - L / L[-1], S.shape); B = np.stack([U, W], -1); p, q, r, s = B[:-1, :-1], B[1:, :-1], B[1:, 1:], B[:-1, 1:]; addb(m, T, np.concatenate([np.stack([p, q, r], 2), np.stack([p, r, s], 2)]).reshape(-1, 3, 2))


def ears(q):
    I = list(range(len(q))); x = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]); T = []
    if sum(q[i - 1][0] * q[i][1] - q[i][0] * q[i - 1][1] for i in I) < 0: I.reverse()
    while len(I) > 2:
        for k in range(len(I)):
            a, b, c = I[k - 1], I[k], I[(k + 1) % len(I)]
            if x(q[a], q[b], q[c]) > 1e-9 and not any(x(q[a], q[b], q[p]) > 1e-9 and x(q[b], q[c], q[p]) > 1e-9 and x(q[c], q[a], q[p]) >= -1e-9 for p in I if p not in (a, b, c)): T.append((a, b, c)); I.pop(k); break
        else: I.pop(min(range(len(I)), key=lambda k: abs(x(q[I[k - 1]], q[I[k]], q[I[(k + 1) % len(I)]]))))
    ar = lambda P: abs(sum(P[i - 1][0] * P[i][1] - P[i][0] * P[i - 1][1] for i in range(len(P)))) / 2; e = ar(q) - sum(ar([q[i] for i in t]) for t in T)
    if abs(e) > .02: print("a wall not whole", round(e, 2), len(q))
    return np.array(T)


def plate(m, L, poly, th=.2):
    """An upright wall across the rows on the line L; poly [(n, y), ...]."""
    q = np.array(poly, float); e = [q[i] + (q[(i + 1) % len(q)] - q[i]) * t for i in range(len(q)) for t in np.arange(0, 1, 1 / max(1, np.ceil(abs(q[(i + 1) % len(q)][0] - q[i][0]) / 2.6)))] if abs(float(L(q[:, 0].max())) - float(L(q[:, 0].min()))) > .8 else q
    q = np.array(e); I = ears(q); A = Pn(L(q[:, 0]), q[:, 0], q[:, 1]); d = A[np.argmax(q[:, 0])] - A[np.argmin(q[:, 0])]; w = np.cross(d * [1, 0, 1], UP); w = w / np.linalg.norm(w) * th / 2; a, b = A - w, A + w
    addb(m, np.concatenate([a[I][:, ::-1], b[I]] + [quad(a[i], a[(i + 1) % len(q)], b[(i + 1) % len(q)], b[i]) for i in range(len(q))]))


def slab(m, lo, hi, n0, n1, y0, y1, under=None, step=2.6):
    strip2(m, lo, hi, [(n0, y0), (n0, y1), (n1, y1), (n1, y0)], step); strip2(under or m, lo, hi, [(n0, y0), (n1, y0)], step)
    for L in (lo, hi): A = Pn(L(np.array([n0, n1, n1, n0])), [n0, n1, n1, n0], [y0, y0, y1, y1]); addb(m, quad(*A))


def bx(m, s, n, y0, y1, ws, wn): addb(m, box(Pn(s, n, (y0 + y1) / 2), along(s) * ws / 2, A3(0, (y1 - y0) / 2, 0), out(s) * wn / 2))
def rail(pts, h=1.0, posts=2.0, mid=1, r=.045, glass=False, m="bowl_rail"):
    p = np.asarray(pts, float)
    for a, b in zip(p, p[1:]):
        L = np.linalg.norm(b - a)
        if L < .05: continue
        addb(m, beam(a + UP * h, b + UP * h, r, r))
        if glass: addb("bowl_clear", quad(a + UP * .06, b + UP * .06, b + UP * (h - .05), a + UP * (h - .05)))
        else: [addb(m, beam(a + UP * h * (k + 1) / (mid + 1), b + UP * h * (k + 1) / (mid + 1), r * .7, r * .7)) for k in range(mid)]
        for t in np.linspace(0, 1, max(2, int(round(L / posts)) + 1)): q = a + (b - a) * t; addb(m, beam(q, q + UP * h, r, r))


def line(lo, hi, n, y, step=2.6): a, b = float(lo(n)), float(hi(n)); S = np.linspace(a, b, max(2, int(np.ceil((b - a) / step)) + 1)); return Pn(S, n, y)
def cutout(lo, hi, cuts, n):
    """What is left of [lo, hi] at n when the (line, line) in cuts are taken out: pairs of lines."""
    o = [(lo, hi)]
    for c, d in cuts:
        r = []
        for a, b in o:
            A, B, C_, D = (float(f(n)) for f in (a, b, c, d))
            if D <= A or C_ >= B: r.append((a, b)); continue
            if C_ > A + .04: r.append((a, c))
            if D < B - .04: r.append((d, b))
        o = r
    return o


SEATS_ = {}; rng = np.random.RandomState(26); PITCH = .52
def seat_row(a, b, n, y, paint=None):
    """Seats between s = a and s = b on the row whose middle is n and floor y, square to the row."""
    k = 1 + n / 95; L = (b - a) * k; m = int(L / PITCH)
    if m < 2: return
    q = (a + b) / 2 + (np.arange(m) - (m - 1) / 2) * min(L / m, .56) / k; p = Pn(q, n + .05, y); t = Pn(q + .3, n, y) - Pn(q - .3, n, y); t /= np.linalg.norm(t, axis=1)[:, None]; g = np.sign(np.dot(np.cross(t[0], UP), out(q[0])))
    kj = -11 < np.degrees(np.arctan2(p[:, 0].mean() + 7.57, 12.33 - p[:, 2].mean())) < 55; bl = rng.rand() < .5; dk = "seat_gmhba_kj" if kj else "seat_gmhba_blue"      # runs of 1.6 seats on the average in the stands of 2017 and before (107 seats counted in the February 2019 photo), 2.2 in the Joel Selwood stand and its brighter blue (January 2025)
    for u, v, w in zip(q, p, t): o = np.cross(w, UP) * g; bl ^= rng.rand() < (.45 if kj else .62); nm = paint(u, n) if paint else (dk if bl else "seat_gmhba_white"); SEATS_.setdefault(nm, []).append([o[2], 0, o[0], v[0], 0, 1, 0, v[1] + .42, -o[0], 0, o[2], v[2]])      # across the row, up, away from the field


def tier(lo, hi, R, aisles=(), doors=(), holes=(), lead=None, clear=.14, aw=1.25, seats=True, paint=None, sub=.19, rails=False, keep=()):
    """Rows R = [(n, floor), ...] from line lo to line hi. aisles: lines, or (line, first row, last row). doors: (line, width, first row, last row): rows taken out for a doorway, its two sides kept clear for steps.
    holes: (line, line, rows) with no floor. keep: (line, line, rows) with a floor and no seats."""
    A = [(a, 0, len(R)) if callable(a) else a for a in aisles]
    for i, (n, f) in enumerate(R):
        gone = [(sh(c, -w / 2), sh(c, w / 2)) for c, w, i0, i1 in doors if i0 <= i <= i1] + [(a, b) for a, b, r in holes if i in r]; was = [(sh(c, -w / 2), sh(c, w / 2)) for c, w, i0, i1 in doors if i0 < i <= i1 + 1] + [(a, b) for a, b, r in holes if i in r or i - 1 in r]
        ai = [(sh(a, -aw / 2 * g), sh(a, aw / 2 * g)) for a, i0, i1, *g_ in A if i0 <= i <= i1 for g in ((g_ or [1])[0],)]; side = [(sh(c, -w / 2 - 1.05), sh(c, w / 2 + 1.05)) for c, w, i0, i1 in doors if i0 <= i <= i1]
        for a, b in cutout(lo, hi, gone + ai + side, n): strip2("bowl_step", a, b, [(n - .415, f), (n + .425, f)])
        for c, d in ai + side:
            for a, b in cutout(lambda q, c=c: np.maximum(c(q), lo(q)), lambda q, d=d: np.minimum(d(q), hi(q)), gone, n): strip2("bowl_aisle", a, b, [(n - .415, f), (n + .425, f)])
        g = R[i - 1][1] if i else (lead if lead is not None else None)
        if g is not None:
            for a, b in cutout(lo, hi, was, n - .4): strip2("bowl_step", a, b, [(n - .4, g - .02), (n - .4, f)])
            if i and f - g > .24:                                         # half steps up the aisles
                k = max(2, int(round((f - g) / sub))); run = .27
                for c, d in ai + side:
                    for a, b in cutout(lambda q, c=c: np.maximum(c(q), lo(q)), lambda q, d=d: np.minimum(d(q), hi(q)), gone if i - 1 not in [r for dd in doors for r in range(dd[2], dd[3] + 1)] else was, n - .5):
                        for j in range(1, k): e = n - .4 - (k - j) * run; y = g + (f - g) * j / k; strip2("bowl_aisle", a, b, [(e, g if j == 1 else g + (f - g) * (j - 1) / k), (e, y), (e + run, y)])
        if seats:
            kp = [(a, b) for a, b, r in keep if i in r]
            for a, b in cutout(lo, hi, gone + ai + side + kp, n): seat_row(max(float(a(n - .3)), float(a(n + .4))) + clear, min(float(b(n - .3)), float(b(n + .4))) - clear, n, f, paint)
    if rails:
        for a, i0, i1, *_ in A:
            for i in range(max(i0, 1), min(i1, len(R)), 2): q = Pn(a(R[i][0]), *R[i]); t = along(float(a(R[i][0]))); addb("bowl_rail", np.concatenate([beam(q - t * .3 + UP * .9, q + t * .3 + UP * .9, .05, .05), beam(q - t * .3, q - t * .3 + UP * .9, .05, .05), beam(q + t * .3, q + t * .3 + UP * .9, .05, .05)]))


def door(c, w, R, i0, i1, wall="bowl_navy", par=.55, deep=5., head=2.3, end="bowl_dark", floor="bowl_floor", railed=True, up=.95):
    """The doorway in rows i0 to i1: a level landing at row i0's floor running in under the rows behind, its two walls up the rake, the beam and parapet over it."""
    F = R[i0][1]; n0 = R[i0][0] - .4; nb = R[i1][0] + .4; T = R[min(i1 + 1, len(R) - 1)][1]; a, b = sh(c, -w / 2), sh(c, w / 2); H = min(F + head, T - .12)
    strip2(floor, a, b, [(n0, F), (nb + deep, F)], 1.3)
    prof = [(n0 + .4, F - .3)] + [(nb + .1, F - .3), (nb + .1, T + par), (nb - .3, T + par)] + [(R[i][0] - .4, R[i][1] + up) for i in range(i1, i0, -1)] + [(n0 + .4, F + up)]
    for L in (a, b): plate(wall, L, prof, .14)
    slab(wall, a, b, nb - .02, nb + .14, H, T + par, step=1.3); strip2("bowl_soffit", a, b, [(nb + .1, H), (nb + deep, H)], 1.3); strip2(end, a, b, [(nb + deep, F), (nb + deep, H)], 1.3)
    for L in (a, b): A = Pn(L(np.array([nb, nb + deep] * 2)), [nb, nb + deep] * 2, [F, F, H, H]); addb("bowl_soffit", quad(A[0], A[1], A[3], A[2]))
    if railed: rail(line(a, b, nb + .06, T + par), .5, 1.2, 1)
    if up < .9: [rail([Pn(L(R[i][0]), R[i][0], R[i][1] + up) for i in (i0, (i0 + i1) // 2, i1)], .72, 1.7, 1) for L in (a, b)]


print("round", round(ROUND, 1))

# ------------------------------------------------------------------------------------------------ what goes: the old bowl
_LIM = per(np.array([0, 55, 57, 72, 73, 146.5, 147, 169, 170, 231, 233, 282, 284, 350, 351]), [44.5, 44.5, 26, 26, 18.7, 18.7, 30, 30, 25.9, 25.9, 28.9, 28.9, 34, 34, 44.5])
def inner(c): v = c[:, [0, 2]] - C0; b = np.degrees(np.arctan2(v[:, 0], -v[:, 1])) % 360; return np.hypot(v[:, 0], v[:, 1]) - rm(b) < _LIM(b)
OLDB = ("tread", "aisle", "glass", "teal", "under", "screen", "casing", "rhend", "lamphead", "lamp", "tower"); print("old bowl out", {m: K.drop("gmhba", m) for m in OLDB}, {m: K.drop("gmhba", m, inner) for m in ("wall", "fascia", "roof", "beam", "recess", "deckg", "navy", "soffit", "fac_north", "fac_east", "aglass", "beige", "slats", "jss_", "strut")})
K.drop("gmhba", "roof", lambda c: hick(c)); K.drop("gmhba", "fascia", lambda c: hick(c) & (c[:, 2] < 97) & (c[:, 1] > 13) & (c[:, 1] < 18.6))

# ------------------------------------------------------------------------------------------------ the lines across the rows
def pw(*L): return lambda n: np.piecewise(np.asarray(n, float), [(np.asarray(n, float) >= a) & (np.asarray(n, float) < b) for a, b, _ in L], [f for _, _, f in L])
def nrm(b, m=0): s = bm(b, m)[0]; return lambda n: s + 0 * np.asarray(n, float)
diag = ln(182.5, 0, 173.3, 10); rake_e = ln(169.8, 10.3, 167.6, 20); Se = pw((-99, 10.4, diag), (10.4, 99, rake_e))              # where the south stand meets the corner pocket: a wall across the rows, then its raked end wall
X = ln(194.6, 0, 194.8, 14); WA_, WB = ln(227.4, -4, 230, 9), ln(231.2, -4, 233.6, 9); XA, XB = ln(330, -4.3, 328.2, 5), ln(326.9, -4.3, 325.3, 5); XA, XB = XB, XA
NA_, NB_ = ln(356.1, -2, 354.7, 9.5), ln(358.7, -2, 357.6, 9.5); Y = ln(350.4, -2.5, 349.4, 9); Pa, Pb = ln(412.4, .5, 414.2, 13.5), ln(415.1, .5, 417.4, 14.5)          # the races in the west, north-west, north and north-east
Q1, Q2 = ln(430.6, 0, 434.6, 14), ln(432.4, 0, 435.6, 14); H0 = lambda n: Q2(n) - ROUND; H1 = nrm(146.8, 5); Ga, Gb = ln(147.6, 1, 146.9, 11), pw((-99, 10, ln(151, 1, 149, 10)), (10, 99, ln(149, 10.6, 152.4, 16)))
RW = [(.4 + .8 * i, .35 + .25 * i) for i in range(19)]; RE = RW[:11] + [(.4 + .8 * i, 2.85 + .5 * (i - 10)) for i in range(11, 23)]; WALK_W = 4.95; BWk = [(17.2 + .8 * j, 5.75 + .42 * j) for j in range(8)]; CON = 9.1
RN = [(.4 + .8 * i, .3 + .33 * i) for i in range(16)]; WALK_N = 5.5; dl = lambda s: 2.6 * np.clip((np.asarray(s, float) - sb(408)) / (sb(416.5) - sb(408)), 0, 1)
RP = [(.4 + .8 * i, .3 + .27 * i) for i in range(18)]; RS = [(.4 + .8 * i, .35 + .14 * i) for i in range(17)]; RH = [(.4 + .8 * i, .35 + .26 * i) for i in range(11)]
fW = lambda n: .35 + .25 * (np.asarray(n, float) - .4) / .8

NODE = "bowl"; K.paint("bowl_red", (176, 46, 44), rough=.6, em=.1)
# --- south and west: one lower deck from the corner pocket to the north stand
AW1 = [ln(187.4, 0, 186.8, 14), ln(202.2, -2, 202.9, 9), ln(208.2, -2, 208.8, 8), ln(216, -3, 217.2, 13), ln(223.1, -3.5, 224.3, 13)]; AW2 = [ln(239, -4, 241.7, 13), ln(248, -4, 250.6, 13), ln(257, -4, 259.6, 13), ln(266, -3.7, 269.2, 13), ln(278.3, -3.6, 279.3, 13), ln(291.4, 1, 290.8, 13), ln(302.5, 1, 301.6, 13), ln(314, -4.4, 311.3, 13), ln(317.6, -4.4, 314.6, 13) if 0 else ln(324.6, -4.5, 321, 13), ln(334.5, -4, 331.2, 13), ln(342.7, -3.4, 339.6, 13)]
E1a = ln(179.7, 0, 178.1, 12); DUG = (nrm(286.3, 0), nrm(308.4, 0)); RACE_W, RACE_NW = (WA_, WB, range(19)), (XA, XB, range(11))
wall_side = lambda a: sh(a, 0)
dE = [(E1a, 1.7, 10, 14), (AW1[0], 1.7, 10, 14)]
tier(Se, X, RE, [E1a, AW1[0]], dE, lead=0, keep=[(diag, sh(diag, 2.4), range(14))], sub=.17); [door(c, w, RE, i0, i1) for c, w, i0, i1 in dE]
tier(X, Y, RW, AW1[1:] + AW2 + [sh(Y, -.74)], holes=[RACE_W, RACE_NW, (*DUG, range(5))], lead=0)
strip2("bowl_floor", X, Y, [(15.2, WALK_W), (16.8, WALK_W)]); strip2("bowl_step", X, Y, [(15.2, RW[-1][1]), (15.2, WALK_W)])
dW = [(c, 2.6, 0, 4) for c in AW1[1:] + AW2]; BW2 = [(n, y) for n, y in BWk]
tier(X, Y, BWk, [(c, 5, 8) for c in AW1[1:] + AW2], dW, lead=WALK_W, sub=.21)
for c, w, i0, i1 in dW: door(c, w, [(BWk[0][0], WALK_W)] + BWk[1:], 0, 4, deep=6)
for a, b in cutout(sh(X, 1.4), Y, [(sh(c, -w / 2 - 1.05), sh(c, w / 2 + 1.05)) for c, w, *_ in dW], 16.8):           # the blue screens on the upstand behind the walk
    strip2("bowl_blue", a, b, [(16.78, 5.78), (16.78, 6.42)]); L = line(a, b, 16.78, 5.75, 1.6); [addb("bowl_rail", beam(p, p + UP * .72, .05, .05)) for p in L]; [addb("bowl_rail", beam(p + UP * .7, q + UP * .7, .05, .05)) for p, q in zip(L, L[1:])]
for a, b in cutout(sh(X, .3), Y, [(sh(c, -.65), sh(c, .65)) for c in AW1[1:] + AW2], 15.2): pass
plate("bowl_conc", X, [(8.4, 2.4), (18.4, 4.5), (18.4, 9.9), (17.6, 9.75), (8.8, 3.95), (8.4, 3.7)], .22)
plate("bowl_conc", Se, [(-.1, 0), (10.35, 0), (10.35, 3.97), (9.55, 3.97), (8.75, 3.47), (7.95, 2.97), (-.1, float(fW(-.1)) + .12)], .2); rail([Pn(diag(n), n, y) for n, y in ((0, .5), (4, 1.72), (7.95, 2.97), (10.3, 3.97))], 1.0, 1.8, 3)
A = [sn(*P2[[0, 2]], b)[0] for P2, b in ((Pn(rake_e(10.4), 10.4, 0), 170), (Pn(diag(10.3), 10.3, 0), 173))]; strip2("bowl_conc", at(170), at(170), [(0, 0), (1, 0)]) if 0 else None
La, Lb = (lambda n: A[0] + 0 * np.asarray(n, float)), (lambda n: A[1] + 0 * np.asarray(n, float)); strip2("bowl_conc", La, Lb, [(10.35, 0), (10.35, 3.97), (10.55, 3.97)]); rail(line(La, Lb, 10.45, 3.97), 1.0, 1.8, 3)
top_e = [(n, y + .95) for n, y in RE if n > 10.4]; plate("bowl_conc", rake_e, [(10.4, 0), (20.7, 0), (20.7, 10.05), (18.6, 10.05)] + top_e[::-1] + [(10.4, top_e[0][1] - .3)], .3)
# their concourse behind the last row, under the upper deck: floor, back wall with its lit bars, columns
Sf = nrm(174.2); strip2("bowl_floor", Se, Sf, [(18.4, CON), (20.6, CON)]); strip2("bowl_conc", Se, Sf, [(20.6, 0), (20.6, CON)]); rail(line(sh(Se, .3), sh(Sf, 0), 20.5, CON), 1.05, 1.6, 3); strip2("bowl_floor", Sf, X, [(18.4, CON), (28.4, CON)], 4); strip2("bowl_floor", X, Y, [(23.2, CON), (30., CON)], 4); strip2("bowl_step", Se, X, [(18.4, RE[-1][1]), (18.4, CON)]); strip2("bowl_step", X, Y, [(23.2, BWk[-1][1]), (23.2, CON)])
def back_wall(lo, hi, n, y0, y1, every=4.):
    a, b = float(lo(n)), float(hi(n)); q = np.linspace(a, b, max(2, int((b - a) / every)) + 1); f = lambda s: (lambda n_: s + 0 * np.asarray(n_, float))
    strip2("bowl_dark", lo, hi, [(n, y0), (n, y1)]); [bx("bowl_pale", s, n - .2, y0, y1, .5, .4) for s in q]; h = min(y1, y0 + 2.5)
    for i, (c, d) in enumerate(zip(q, q[1:])):                            # the bars and the doors in it
        if i % 3 < 2: strip2("bowl_tan", f(c + .9), f(d - .9), [(n - .04, y0 + 1.05), (n - .04, h)]); strip2("bowl_conc", f(c + .9), f(d - .9), [(n - .05, y0), (n - .05, y0 + 1.05)])
back_wall(Sf, X, 28.3, CON, 16); back_wall(X, Y, 29.8, CON, 16); rail(line(sh(Se, .4), sh(X, -.3), 18.55, CON), 1.05, 2.2, 1); rail(line(sh(X, .3), sh(Y, -.3), 23.35, CON), 1.05, 2.2, 1) if 0 else None

# --- the races
def race(lo, hi, n1, rake, clear, deck, wall="bowl_navy", far=9., sill=.06, up=.95):
    a = lambda n: np.asarray(n, float); strip2("bowl_floor", lo, hi, [(n, sill) for n in (-1., -.1, n1 + .2, n1 + far)], 1.6); ns = np.linspace(-.1, n1, 5)
    for L in (lo, hi): plate(wall, L, [(-.1, 0), (n1 + .2, 0), (n1 + .2, deck + up)] + [(n, float(rake(n)) + up) for n in ns[::-1]], .22); rail([Pn(L(n), n, float(rake(n)) + up) for n in (0, n1 / 2, n1)], .35, 2.4, 0); A = Pn(L(np.array([n1, n1 + far] * 2)), [n1, n1 + far] * 2, [0, 0, clear, clear]); addb("bowl_soffit", quad(A[0], A[1], A[3], A[2]))
    slab(wall, lo, hi, n1, n1 + .2, clear, deck + up, step=1.6); strip2("bowl_soffit", lo, hi, [(n1 + .2, clear), (n1 + far, clear)], 1.6); strip2("bowl_dark", lo, hi, [(n1 + far, 0), (n1 + far, clear)], 1.6)
race(WA_, WB, 15.0, fW, 4.2, WALK_W, far=12); race(XA, XB, 8.65, fW, 2.75, 3.1); fN = lambda n: .3 + .33 * (np.asarray(n, float) - .4) / .8; race(NA_, NB_, 12.6, fN, 4.6, WALK_N); fP = lambda n: .3 + .27 * (np.asarray(n, float) - .4) / .8
race(Pa, Pb, 12.8, fN, 4.2, 4.62, far=7, wall="bowl_navy"); race(Q1, lambda n: H0(n) + ROUND, 12.5, fP, 2.9, 4.4, far=5, wall="bowl_conc"); race(Ga, ln(151, 1, 149, 10), 10.2, lambda n: .4 + .16 * np.asarray(n, float), 2.6, 2.8, far=4, wall="bowl_conc")

# --- north: the lower deck, its walk, the rows behind it; past the race they swing out round the corner pocket
ANs = [(6.7, -2.6, 4.2, 14), (12.9, -2.5, 11.7, 14), (20, -1.8, 18.9, 14), (26.7, -1.5, 26.4, 14), (33.3, -1.3, 33.7, 14), (39.9, -.8, 41.2, 14), (46.7, 0, 48.6, 14)]; AN = [ln(a + 360, m, b + 360, k) for a, m, b, k in ANs]; AP = [ln(421.8, 1.2, 424.2, 17), ln(427.4, 1.2, 430.2, 17)]
tier(Y, Pa, RN, AN, holes=[(NA_, NB_, range(16))], lead=0, sub=.165)
sE = sb(434.); NEND = nrm(423.2, 20); WKP = 5.2; ys = lambda s: WALK_N - (WALK_N - WKP) * dl(s) / 2.6
S = np.arange(float(Y(13)), sE, 1.6); S[-1] = sE; A = np.stack([Pn(S, np.where(S < float(Pa(12.8)), 12.8, 14.4), ys(S)), Pn(S, 14.4 + dl(S), ys(S))], 1); addb("bowl_floor", np.concatenate([np.stack([A[:-1, 0], A[1:, 0], A[1:, 1]], 1), np.stack([A[:-1, 0], A[1:, 1], A[:-1, 1]], 1)]))
strip2("bowl_step", Y, Pa, [(12.8, RN[-1][1]), (12.8, WALK_N)]); strip2("bowl_step", Pa, Q1, [(14.4, RP[-1][1]), (14.4, WKP)])
BN_ = [(14.8 + .8 * j, 6.3 + .42 * j) for j in range(10)]; AD = AN + [ln(416.4, 13, 416.6, 20)]; dN = [(c, 2.6, 1, 6) for c in AD]
SHIFT[0] = dl; tier(Y, NEND, BN_, [(c, 7, 10) for c in AD] + [(c, 0, 0) for c in AD], dN, lead=5.2, sub=.21, keep=[(nrm(409.5), nrm(417.5), (9,))])
for c, w, i0, i1 in dN: door(c, w, BN_, i0, i1, deep=5)
strip2("bowl_conc", Y, NEND, [(22.4, BN_[-1][1]), (22.4, 12.0)], 1.6); plate("bowl_conc", NEND, [(14.4, 4.6), (22.5, 4.6), (22.5, 11.1)] + [(n, y + 1.0) for n, y in BN_[::-1]] + [(14.4, 7.3)], .25)
for a, b in cutout(Y, NEND, [(sh(c, -.65), sh(c, .65)) for c in AD], 14.4): rail(line(a, b, 14.42, 6.3), .8, 1.8, 1)      # along the front of the rows behind the walk
SHIFT[0] = None
# where the west's rows meet the north's steeper ones (an aisle on today's aerial): the aisle on the west side of the line, the end of the higher rows a concrete wall with a rail
ye = [(n, y + .95) for n, y in BN_]; plate("bowl_conc", Y, [(-.1, 0), (22.5, 0), (22.5, ye[-1][1])] + ye[::-1] + [(14.4, WALK_N + .95), (12.7, WALK_N + .95), (12.7, float(fN(12.7)) + .3), (-.1, .5)], .2); rail([Pn(Y(n), n, .5 + (float(fN(12.7)) - .2) * (n + .1) / 12.8) for n in (1.2, 5, 8.8, 12.6)], .85, 1.8, 2)
# the corner pocket by the Reg Hickey stand: one low deck up to the walk, a pale terrace behind
tier(Pa, Q1, RP, AP, holes=[(Pa, Pb, range(16))], lead=0, sub=.14); w_ = lambda n: float(NEND(20)) + .2 + 0 * np.asarray(n, float)

# --- the corner pocket by the south stand: seventeen low rows, the pale concourse, the screen on its legs
AS = [ln(156.3, 1.3, 152.8, 15), ln(162, 1.3, 159.5, 15), ln(170.5, 1, 169, 10.3)]; CS = 2.8
tier(sh(Gb, .1), Se, RS, AS, lead=0, clear=.34); CSe = nrm(147.3, 12); strip2("bowl_step", Gb, rake_e, [(13.52, RS[-1][1]), (13.52, CS)])
TE = at(158); strip2("bowl_floor", CSe, TE, [(13.52, CS), (19, CS)], 4); strip2("bowl_conc", CSe, TE, [(19, 0), (19, CS + 1.1)], 4); strip2("bowl_floor", TE, rake_e, [(13.52, CS), (30, CS)], 4); strip2("bowl_conc", TE, rake_e, [(30, 0), (30, CS + 1.1)], 4); plate("bowl_conc", TE, [(18.9, 0), (30.1, 0), (30.1, CS + 1.1), (18.9, CS + 1.1)], .2); plate("bowl_conc", CSe, [(13.52, 0), (19.1, 0), (19.1, CS + 1.1), (13.52, CS + 1.1)], .2); strip2("bowl_floor", CSe, sh(Gb, .1), [(10.3, CS), (14.05, CS)], 1.6); plate("bowl_conc", Gb, [(10.3, 0), (14.1, 0), (14.1, CS), (10.3, CS)], .2); strip2("bowl_conc", lambda n: float(ln(151, 1, 149, 10)(10.2)) + 0 * np.asarray(n, float), sh(Gb, .1), [(10.3, 0), (10.3, CS)], 1.6)      # the pale landing over the race, from the walk to the round tower (aerial)
strip2("bowl_conc", H1, Ga, [(-.1, 0), (-.1, 1.1), (10.2, 2.8), (10.2, 0)], 1)      # the kerb between the race and the Reg Hickey rows

# --- east: the Reg Hickey stand: the lower deck, the open middle level with its boxes, the upper deck with its stair slots
SL = [78.5, 87., 95.6, 104.8, 114., 123.2, 132.4, 141.4]; SLn = [nrm(b, 6) for b in SL]; tier(H0, H1, RH, SLn, lead=0, sub=.26)
strip2("bowl_floor", H0, H1, [(8.8, 3.3), (15.5, 3.3)]); strip2("bowl_step", H0, H1, [(8.8, RH[-1][1]), (8.8, 3.3)]); [rail(line(a, b, 8.95, 3.3), 1.05, 2.0, 2) for a, b in cutout(H0, H1, [(sh(c, -.7), sh(c, .7)) for c in SLn], 8.9)]
back_wall(H0, H1, 15.4, 3.3, 5.6, 5.)
MF = 5.75; slab("bowl_conc", H0, H1, 6.2, 15.5, 5.2, MF, "bowl_soffit"); strip2("bowl_conc", H0, H1, [(6.15, 5.15), (6.15, 6.1), (6.35, 6.1), (6.35, MF)]); rail(line(H0, H1, 6.25, 6.1), .95, 1.7, 0, glass=True)
[seat_row(float(a(8)) + .2, float(b(8)) - .2, n, MF + .25 * k, lambda s, n: "seat_gmhba_blue") for k, n in enumerate((7.1, 7.9)) for a, b in cutout(H0, H1, [(sh(c, -.8), sh(c, .8)) for c in SLn], 8)]; strip2("bowl_step", H0, H1, [(7.5, MF), (7.5, MF + .25), (8.3, MF + .25), (8.3, MF)]); back_wall(H0, H1, 11.8, MF, 8.5, 3.)
HU = ln(148.9, 4.5, 145.2, 18); UF = 9.05; BW = 16.05; RHU = [(5.0 + .71 * k, UF + .48 * k) for k in range(16)]; slot = [(c, 1.8, 1, 6) for c in SLn]
strip2("bowl_conc", H0, HU, [(4.1, 8.42), (4.1, 9.3), (4.35, 9.3), (4.35, UF), (4.6, UF)]); strip2("bowl_soffit", H0, HU, [(4.1, 8.42), (11, 8.42), (BW + .2, 15.4)]); rail(line(H0, HU, 4.22, 9.3), .8, 1.7, 0, glass=True)
tier(H0, HU, RHU, [(c, 7, 16) for c in SLn] + [(c, 0, 0) for c in SLn], slot, sub=.2, rails=True, keep=[(sh(HU, -1.2), HU, range(6, 9))])
for c, w, i0, i1 in slot: door(c, w, RHU, i0, i1, deep=3.2, head=2.4, par=.95, up=.25, wall="bowl_conc"); [rail([Pn(sh(c, d)(5.6), 5.6, RHU[1][1]), Pn(sh(c, d)(11.4), 11.4, RHU[1][1])], .95, 1.2, 2) for d in (-.45,)] if 0 else None
yb = RHU[-1][1]; YR = 18.54; strip2("bowl_conc", H0, HU, [(BW, yb), (BW, yb + .72)]); strip2("bowl_pale", H0, HU, [(BW + .02, yb + .72), (BW + .1, YR)]); L = line(H0, HU, BW - .04, yb + .72, 2.4)       # pale boards in dark frames up to the roof (photo of December 2025)
for q in L: addb("bowl_dark", beam(q, q + UP * (YR - yb - .72), .16, .1))
for h in (0, .85): [addb("bowl_dark", beam(p + UP * h, q + UP * h, .1, .1)) for p, q in zip(L, L[1:])]
for L_, Lo in ((sh(H0, .15), sh(H0, .15)), (sh(HU, -.15), sh(H1, -.15))):                    # its raked concrete ends
    plate("bowl_conc", L_, [(4.0, 8.42), (11, 8.42), (BW + .3, 14.6), (BW + .3, YR), (BW - .2, YR)] + [(n, y + 1.0) for n, y in RHU[::-1]] + [(4.0, 9.3)], .3); plate("bowl_conc", Lo, [(8.6, 0), (15.6, 0), (15.6, 8.42), (11.5, 8.42), (11.5, MF), (8.6, MF)], .3); plate("bowl_conc", Lo, [(-.1, 0), (8.7, 0), (8.7, 3.6)] + [(n, y + .5) for n, y in RH[::-1]] + [(-.1, .8)], .3)
slab("bowl_conc", H1, HU, 4.1, 11, 8.3, 8.6, "bowl_soffit")
strip2("bowl_white", nrm(142.3, 5), nrm(148.3, 5), [(3.1, 7.3), (4.05, 8.35)])      # the plain sloped board under the deck's south end
for bb in (129.0, 134.2, 136.9, 144.0, 146.4): s_ = sb(bb); bx("bowl_white", s_, 5.44, RHU[1][1], RHU[1][1] + .55, 3.4, .1)     # the white box fronts near the south end
# its roof: a thin front edge, falling to a tan gutter along the back wall (its width off the aerial, its fall off the drone and street photos of 2024)
Ra, Rb = nrm(71.6, 3), nrm(150.2, 1.7)
strip2("zinc", Ra, Rb, [(.9, 19.25), (6.0, 19.06), (11.0, 18.84), (15.5, 18.64)]); strip2("bowl_tan", Ra, Rb, [(15.5, 18.6), (16.7, 18.52)]); K.paint("hick_under", tex=ribs(64, 64, (108, 109, 104), (84, 85, 81), 8, 2), rough=.85); TILE["hick_under"] = (2, 2); strip2("hick_under", Ra, Rb, [(.9, 19.0), (9, 18.78), (16.7, 18.52)]); strip2("edge_dark", Ra, Rb, [(16.7, 18.6), (16.7, 18.5)])
for L_ in (Ra, Rb): A = Pn(L_(np.array([.9, 16.7, 16.7, .9])), [.9, 16.7, 16.7, .9], [19.0, 18.52, 18.66, 19.25]); addb("eave_pale", quad(*A))
G_ = line(Ra, Rb, .85, 19.1, 2.6); add("edge_dark", pipe(G_, .15, 8), node=NODE)
for s in np.array([4.4, 6.3, 12.3, 14.0, 18.5, 20.3, 22.5, 24.9, 27.1, 31.8, 34.4, 41.7, 46.2, 48.9, 51.9, 56.3, 62.2, 64.6, 69.4, 71.6, 74.3, 78.2, 82.0, 84.8, 87.1, 90.3, 91.9, 94.4, 97.5]) / 100.6 * float(Rb(1) - Ra(1)) + float(Ra(1)):      # its floodlights where they hang (the same two photos)
    lampbox = Pn(s, 1.6, 18.45); t, o = along(s), out(s); f = -o * .75 - UP * .66; u_ = np.cross(f, t); u_ /= np.linalg.norm(u_); f /= np.linalg.norm(f); addb("gm_case", box(lampbox, t * .36, u_ * .26, f * .14)); g = lampbox + f * .145; addb("roof_lamp", quad(g - t * .32 - u_ * .22, g + t * .32 - u_ * .22, g + t * .32 + u_ * .22, g - t * .32 + u_ * .22)); addb("gm_case", beam(lampbox, lampbox + UP * .55, .06, .06))

# --- the upper decks of the ring
def upper(lo, hi, nf, yf, rise, N, aisles, doors, dr=(2, 6), face="bowl_conc", top=.28, deepf=.56, back=2.4, end=(1, 1), soff=True):
    R = [(nf + .95 + .8 * k, yf + rise * k) for k in range(N)]; yt = yf + top; nb = R[-1][0] + .45; yl = R[-1][1]
    strip2(face, lo, hi, [(nf, yt - deepf), (nf, yt)]); strip2("bowl_conc", lo, hi, [(nf, yt), (nf + .28, yt), (nf + .28, yf), (nf + .55, yf)]); rail(line(sh(lo, .2), sh(hi, -.2), nf + .14, yt), .74, 1.8, 0, glass=True)
    if soff: strip2("bowl_soffit", lo, hi, [(nf, yt - deepf), (nf + 3, yt - deepf), (nb, yl - .75)])
    dd = [(c, 1.9, *dr) for c in doors]; tier(lo, hi, R, [(c, dr[1] + 1, N) for c in doors] + [(c, 0, dr[0] - 1) for c in doors] + list(aisles), dd, sub=.22)
    for c, w, i0, i1 in dd: door(c, w, R, i0, i1, deep=3, par=.6)
    if back: strip2("bowl_dark", lo, hi, [(nb, yl), (nb, yl + back)]); strip2("bowl_conc", lo, hi, [(nb, yl + back), (nb + .3, yl + back), (nb + .3, yl - 1.2)])
    for L_, on in zip((sh(lo, -.1), sh(hi, .1)), end):
        if on: plate("bowl_conc", L_, [(nf - .1, yt - deepf - .05), (nf + 3, yt - deepf - .05), (nb + .3, yl - .8), (nb + .3, yl + back)] + [(n - .4, y + 1.0) for n, y in R[::-1]] + [(nf - .1, yt + .75)], .32)
    return R, nb
SU = nrm(173.5, 15), nrm(229.6, 14); RS_, nbS = upper(*SU, 16.1, 11.5, .43, 14, [], [nrm(b, 18) for b in (175.2, 183, 190.7, 198.4, 206.2, 213.9, 221.7)] + [nrm(228.0, 18)])
WU = nrm(233.4, 14), nrm(278.4, 14); RW_, nbW = upper(*WU, 16.1, 10.95, .4, 6, [nrm(b, 14) for b in (235.6, 239.5, 243.6, 247.7, 251.8, 255.9, 260, 264.2, 268.4, 272.6, 276.4)], [], back=0, soff=True)
NU = nrm(316, 14), nrm(340.4, 14); RN_, nbN = upper(*NU, 16.1, 11.3, .43, 14, [], [nrm(b, 18) for b in (318.5, 326.3, 334.2)])
RI_ = [(yy, xx) for yy, xx in ()]
NUa, NUb = nrm(352.6, 21), nrm(415.9, 24); RJ, nbJ = upper(NUa, NUb, 22.9, 12.55, .43, 15, [], [nrm(b + 360, 25) for b in (.2, 7.6, 15.1, 22.6, 30.1, 37.7, 45.2, 52.8)] + [nrm(353.9, 25)] * 0, dr=(2, 6), face="bowl_navy", top=.55, deepf=1.35, back=2.2)
# the Premiership stand: white-edged blue screens between the groups of seats, the suites' tall glass
for i in range(1, 6):
    n, y = RW_[i]
    for a, b in cutout(*WU, [(nrm(bb, 14), nrm(bb, 14)) for bb in ()], n):
        q = np.arange(float(a(n)) + 1.2 + 2.2 * (i % 2), float(b(n)) - 3, 5.4)
        for s in q: p, r = Pn(s, n - .42, y - .4), Pn(s + 2.6, n - .42, y - .4); addb("bowl_blue", quad(p + UP * .42, r + UP * .42, r + UP * 1.02, p + UP * 1.02)); addb("bowl_white", np.concatenate([beam(p + UP * 1.04, r + UP * 1.04, .06, .06), beam(p + UP * .4, p + UP * 1.04, .05, .05), beam(r + UP * .4, r + UP * 1.04, .05, .05)]))
def glazed(lo, hi, n, y0, y1, every=2.4, frame="bowl_dark"):
    strip2("bowl_glass", lo, hi, [(n, y0), (n, y1)]); a, b = float(lo(n)), float(hi(n)); [bx(frame, s, n - .03, y0, y1, .09, .1) for s in np.linspace(a, b, max(2, int((b - a) / every)) + 1)]
    for y in (y0, y1): L = line(lo, hi, n - .03, y); [addb(frame, beam(p, q, .1, .1)) for p, q in zip(L, L[1:])]
y6 = RW_[-1][1]; strip2("bowl_floor", *WU, [(nbW - .05, y6), (22.6, y6)]); strip2("bowl_navy", *WU, [(22.6, y6), (22.6, y6 + 1.0)]); glazed(*WU, 22.62, y6 + 1.0, 17.7); slab("bowl_dark", *WU, 21.4, 33, 17.75, 18.05, "bowl_soffit")
for s in np.arange(float(WU[0](20)) + 8, float(WU[1](20)) - 4, 9.4): plate("bowl_pale", (lambda n, s=s: s + 0 * np.asarray(n, float)), [(22.3, y6), (22.9, y6), (22.9, 18), (21.6, 18)], .45)
for L_ in WU: plate("bowl_conc", L_, [(22.4, 9.1), (33, 9.1), (33, 18), (22.4, 18)], .3)
# the Brownlow stand's two levels of boxes behind their red ribbons
BU = nrm(280.2, 15), nrm(312.4, 14)
for y0, y1, nf, ng, gt in ((12.25, 13.15, 16.1, 19.4, 16.3), (16.35, 17.3, 16.5, 20.2, 19.4)):
    fl = y1 - .35; strip2("bowl_red", *BU, [(nf, y0), (nf, y1)]); strip2("bowl_conc", *BU, [(nf, y1), (nf + .25, y1), (nf + .25, fl), (nf + 1.6, fl), (nf + 1.6, fl + .3), (ng, fl + .3)]); strip2("bowl_soffit", *BU, [(nf, y0), (30, y0)]); rail(line(*BU, nf + .12, y1), .7, 1.8, 0, glass=True)
    q = np.linspace(float(BU[0](nf)), float(BU[1](nf)), 9); [seat_row(a + .3, b - .3, nf + dn, fl + dy) for a, b in zip(q, q[1:]) for dn, dy in ((1.0, 0), (1.95, .3))]; glazed(*BU, ng, fl + .3, gt); [bx("bowl_pale", s, (nf + ng) / 2 + .3, fl, fl + 1.1, .08, ng - nf - .7) for s in q[1:-1]]
slab("bowl_dark", *BU, 18.6, 31, 19.4, 19.7, "bowl_soffit")
for L_ in BU: plate("bowl_conc", L_, [(16, 12.2), (31, 12.2), (31, 19.7), (18.6, 19.7), (17.6, 17.6), (16, 14.2)], .35)

# ------------------------------------------------------------------------------------------------ the parts round the bowl
NODE = "works"
def bearing(x, z): return np.degrees(np.arctan2(x - C0[0], C0[1] - z)) % 360
def rad(b, r, y): return A3(C0[0] + r * np.sin(np.radians(b)), y, C0[1] - r * np.cos(np.radians(b)))
def wallp(m, pts, y0, y1, th=0, uv=None):
    """An upright wall along plan points [(x, z), ...]."""
    for (a, b), (c, d) in zip(pts, pts[1:]):
        T = quad(A3(a, y0, b), A3(c, y0, d), A3(c, y1, d), A3(a, y1, b)); addb(m, T, None if uv is None else np.array(uv)[[0, 1, 2, 0, 2, 3]].reshape(2, 3, 2))
        if th: o = np.cross(A3(c - a, 0, d - b), UP); o *= th / np.linalg.norm(o); q = [A3(a, 0, b), A3(c, 0, d), A3(c, 0, d) + o, A3(a, 0, b) + o]; addb(m, quad(*[p + UP * y1 for p in q])); addb(m, quad(*[p + o + UP * y for p, y in ((A3(a, 0, b), y0), (A3(c, 0, d), y0), (A3(c, 0, d), y1), (A3(a, 0, b), y1))])); addb(m, quad(A3(a, y0, b), A3(a, y1, b), A3(a, y1, b) + o, A3(a, y0, b) + o)); addb(m, quad(A3(c, y0, d), A3(c, y1, d), A3(c, y1, d) + o, A3(c, y0, d) + o))
def flat(m, pts, y, y2=None):
    q = np.array(pts, float); T = np.array([[A3(q[i][0], y, q[i][1]) for i in t] for t in ears(q)]); addb(m, T)
def prism(m, pts, y0, y1, top=None): wallp(m, list(pts) + [pts[0]], y0, y1); flat(top or m, pts, y1)


# --- the horns over the Reg Hickey stand: nine curved masts behind the back wall, each with a prop and stays to the roof
print("masts out", K.drop("gmhba", "fascia", lambda c: hick(c) & (c[:, 1] > 18.6) & (c[:, 2] < 97)), "low roofs out", K.drop("gmhba", "roofd", lambda c: (c[:, 0] > 60) & (c[:, 2] < -17) & (c[:, 1] < 16)), K.drop("gmhba", "roofg", lambda c: (c[:, 0] > 60) & (c[:, 2] < -17) & (c[:, 1] < 16)), K.drop("gmhba", "roofg", lambda c: (c[:, 0] > 30) & (c[:, 2] > 80)))
TIPS = [(75.4, -12.3), (72.3, .8), (68.9, 13.6), (65.6, 25.5), (61.5, 37.4), (56.4, 49.1), (50.7, 60.9), (44.5, 72.3), (37.0, 83.7)]
OU_ = np.array([(.2, 27.15), (1.4, 26.1), (2.8, 24.7), (4.1, 23.1), (5.6, 21.3), (7.3, 19), (8.7, 16), (9.5, 13.5), (10.1, 11), (10.3, 8), (10.2, 5), (9.9, 2.2), (9.4, 0), (9.7, -1.9)])      # a rib's outer and inner edge: metres out from its tip, height (the street photo of 2024: down to the footpath)
IN_ = np.array([(0, 26.95), (.9, 25.6), (1.8, 24.3), (2.9, 22.7), (4.3, 20.8), (6.6, 18.4), (7.6, 15.4), (8.2, 12.9), (8.6, 10.5), (8.7, 8), (8.6, 5), (8.4, 2.2), (8.0, 0), (8.0, -1.9)])
K.paint("horn", (198, 200, 198), rough=.7); HT = []; RIBS = []
for x, z in TIPS:
    s_, nt = sn(x, z); r = out(s_); w = np.cross(r, UP); b_ = A3(x, 0, z); RIBS.append(s_); HT.append(b_ + UP * 27 + r * .3); T = []; end = (x, z) in (TIPS[0], TIPS[-1])
    I_, O_ = IN_, OU_; at_ = lambda q, k: b_ + r * q[0] + UP * q[1] + w * k
    if end: I_, O_ = (np.vstack([a[a[:, 1] > 13.7][:7], [np.interp(-13.7, -a[:, 1], a[:, 0]), 13.7]]) for a in (I_, O_))                    # the first and the last stand on the end blocks' roofs
    for i in range(len(I_) - 1):
        h0, h1 = (.12, .2, .28, .38, .42)[min(i, 4)], (.12, .2, .28, .38, .42)[min(i + 1, 4)]; a, b, c, d = I_[i], O_[i], O_[i + 1], I_[i + 1]
        for k in (-1, 1): T.append(quad(at_(a, k * h0), at_(b, k * h0), at_(c, k * h1), at_(d, k * h1)))
        T += [quad(at_(a, -h0), at_(a, h0), at_(d, h1), at_(d, -h1)), quad(at_(b, -h0), at_(b, h0), at_(c, h1), at_(c, -h1))]
    addb("horn", np.concatenate(T)); addb("rf_steel", tube(at_((.95, 25.2), 0), at_((-4.3, 19.1), 0), .11, .11, 6)); addb("bowl_dark", beam(at_((.9, 26.0), 0), at_((6.4, 18.6), 0), .05, .05)); addb("bowl_dark", beam(at_((.9, 25.2), 0), at_((-.6, 18.95), 0), .04, .04))
for i in range(8):
    f = lambda k: A3(TIPS[k][0], 0, TIPS[k][1]); g = lambda k: out(sb(bearing(*TIPS[k]))); addb("bowl_dark", beam(HT[i] - UP * 1.2 + g(i) * .5, f(i + 1) + g(i + 1) * 1.0 + UP * 18.9, .04, .04)); addb("bowl_dark", beam(HT[i + 1] - UP * 1.2 + g(i + 1) * .5, f(i) + g(i) * 1.0 + UP * 18.9, .04, .04))

# --- the four light towers: a tapered round shaft that opens into two round legs leaning in over the ground, lamps between them
K.paint("tower_white", (190, 193, 192), rough=.55); K.paint("tower_grey", (150, 155, 158), rough=.7)
def tower(x, z, dx, dz):
    f = A3(dx, 0, dz); f /= np.linalg.norm(f); w = np.cross(UP, f); b = A3(x, 0, z); n = 14; cs = lambda q: [(np.cos(t), np.sin(t)) for t in np.linspace(0, 2 * np.pi, q, endpoint=False)]
    def loft(m, R):
        for A, B in zip(R, R[1:]): addb(m, np.concatenate([quad(A[i], A[(i + 1) % len(A)], B[(i + 1) % len(A)], B[i]) for i in range(len(A))]))
    ax = lambda h: f * (0 if h < 51.3 else (h - 51.3) / 20.7 * 6.5)                        # how far it leans in
    ring = lambda h, rw, rf, off=0: [b + ax(h) + UP * h + w * (off + rw * c) + f * rf * s_ for c, s_ in cs(n)]
    loft("tower_white", [ring(h, r, r) for h, r in ((-.3, 1.95), (3, 1.8), (14, 1.6), (28, 1.38), (42, 1.2))] + [ring(44.5, 1.5, 1.2), ring(48, 2.05, 1.15), ring(51.3, 2.55, 1.12)])
    for k in (-1, 1):                                                    # the two legs, their tops cut on a slant
        L = [ring(h, r, r * 1.15, k * o) for h, o, r in ((50.6, 1.62, .95), (56.5, 2.62, .88), (64, 3.95, .78), (70.3, 5.05, .7))]; top = [p + UP * (1.5 * ((p - b) @ w * k - 5.05 + .7) / 1.4 + .3) for p in L[-1]]; loft("tower_white", L + [top]); c = sum(top) / n; addb("tower_white", np.array([[top[i], top[(i + 1) % n], c] for i in range(n)]))
    P = lambda h, u, d: b + ax(h) + UP * h + w * u + f * d; hw = lambda h: 1.62 + (h - 50.6) / 19.7 * 3.43
    for d in (.55, -.5): addb("tower_white", quad(P(51.2, -1.9, d), P(51.2, 1.9, d), P(55.2, hw(55.2), d), P(55.2, -hw(55.2), d)))
    addb("tower_white", quad(P(55.2, -hw(55.2), .55), P(55.2, hw(55.2), .55), P(55.2, hw(55.2), -.5), P(55.2, -hw(55.2), -.5))); fn = (f * 6.5 / 20.7 * 0 + f - UP * .5); fn /= np.linalg.norm(fn); up_ = np.cross(fn, w); up_ *= np.sign(up_[1])
    for g in range(6):
        h = 56.6 + g * 2.32; W = hw(h) - .75; cnt = 5 + (g + 1) // 2 + (g > 3); addb("tower_grey", beam(P(h - .55, -hw(h), 0), P(h - .55, hw(h), 0), .28, .42)); addb("tower_white", quad(P(h - .9, -hw(h) + .3, -.62), P(h - .9, hw(h) - .3, -.62), P(h + .25, hw(h) - .2, -.3), P(h + .25, -hw(h) + .2, -.3)))
        for r in (0, 1):
            for u in np.linspace(-W, W, cnt): c = P(h + r * .82, u, .5); sz = min(.42, W / cnt * .82); addb("gm_case", box(c, w * sz, up_ * .33, fn * .2)); q = c + fn * .205; addb("lamp_face", quad(q - w * sz * .88 - up_ * .28, q + w * sz * .88 - up_ * .28, q + w * sz * .88 + up_ * .28, q - w * sz * .88 + up_ * .28))
    for h in (70.2, 70.9, 71.6): [addb("tower_white", beam(P(h, -hw(70), d), P(h, hw(70), d), .08, .08)) for d in (-.5, .5)]
    addb("tower_grey", quad(P(69.9, -hw(70), -.5), P(69.9, hw(70), -.5), P(69.9, hw(70), .5), P(69.9, -hw(70), .5))); [addb("tower_white", beam(P(69.9, u, d), P(71.6, u, d), .06, .06)) for d in (-.5, .5) for u in np.linspace(-4, 4, 6)]
for T_ in ((-123.3, 61.5, 6.3, -3.9), (-52.6, -106.3, 1.7, 8.6), (104.2, -68.2, -7.4, 4.8), (23.6, 116.6, -.6, -6.5)): tower(*T_)

# --- the two big screens
def screen(a, b, y0, y1, legs, back=1.3):
    a, b = A3(a[0], 0, a[1]), A3(b[0], 0, b[1]); t = b - a; L = np.linalg.norm(t); t /= L; o = np.cross(t, UP); o *= np.sign(o @ ((a + b) / 2 - A3(C0[0], 0, C0[1]))); f = .28
    T = quad(a + t * f + UP * (y0 + f), b - t * f + UP * (y0 + f), b - t * f + UP * (y1 - f), a + t * f + UP * (y1 - f)); uv = np.array([(0, 1), (1, 1), (1, 0), (0, 1), (1, 0), (0, 0)], float).reshape(2, 3, 2); addb("screen", T - o * .06, uv); addb("bowl_dark", box((a + b) / 2 + UP * (y0 + y1) / 2 + o * back / 2, t * L / 2, UP * (y1 - y0) / 2, o * back / 2))
    for u in np.linspace(.06, .94, legs): p = a + t * L * u + o * back / 2; addb("bowl_dark", box(p + UP * (y0 + 0) / 2, t * .22, UP * y0 / 2, o * .3))
    q = [a - o * .02 + UP * y0, b - o * .02 + UP * y0, b - o * .02 + UP * y1, a - o * .02 + UP * y1]; [addb("bowl_dark", beam(q[i], q[(i + 1) % 4], .3, .3)) for i in range(4)]
sA, sB = rad(155.0, float(rm(155.0)) + 17.6, 0), rad(166.0, float(rm(166.0)) + 17.6, 0); screen(sA[[0, 2]], sB[[0, 2]], 6.0, 13.6, 4, 1.0); screen((-41.2, -76.0), (-28.7, -84.5), 11.9, 18.7, 3)

# --- the glass pavilion between the Reg Hickey stand and the corner pocket
print("old pavilion wall out", K.drop("gmhba", "fac_east", lambda c: (c[:, 2] > 87.2) & (c[:, 0] > 34) & (c[:, 1] < 16) & (bearing(c[:, 0], c[:, 2]) < 153)), K.drop("gmhba", "wall", lambda c: (c[:, 0] > 26) & (c[:, 2] > 86) & (c[:, 1] > 7.6)))
DR = np.array([(38.6, 82.6), (37.75, 84.5), (37.55, 86.7), (38.0, 89.1), (39.1, 91.2), (40.9, 92.8)]); FL, TP = 3.0, 13.1; u_ = np.linspace(0, 5, 13); DR = np.stack([np.interp(u_, range(6), smooth(np.r_[DR[:, i]], 3) if 0 else DR[:, i]) for i in (0, 1)], 1)
wallp("bowl_glass", DR, 3.8, TP); wallp("bowl_pale", DR, 0, 3.8); wallp("bowl_navy", DR + (DR - DR.mean(0)) * -.02, 11.9, TP - .1)
for y0, y1 in ((9.1, 9.9), (5.95, 6.6)): wallp("bowl_dark", DR - (DR - [44, 90]) * -.012, y0, y1)
for p in DR: q = A3(p[0], 0, p[1]); addb("bowl_white", beam(q + UP * 3.7, q + UP * (TP + .1), .14, .2))
for y in (3.8, 5.95, 6.6, 9.1, 9.9, 11.9, TP): [addb("bowl_white", beam(A3(a[0], y, a[1]), A3(b[0], y, b[1]), .14, .12)) for a, b in zip(DR, DR[1:])]
flat("bowl_pale", [tuple(p) for p in DR] + [(43.2, 88.3)], TP + .05); wallp("bowl_pale", [(40.9, 92.8), (41.9, 92.6)], 0, TP)

# --- the north-east corner: the panelled block with the dark box on it
prism("bowl_pale", [(89.6, -54.6), (90.2, -46.4), (96.5, -44.6), (98.0, -54)], -.5, 13.7, "zinc"); wallp("bowl_dark", [(89.5, -53.6), (90.0, -47.3)], 9.5, 13.0); prism("eave_pale", [(89.3, -55), (89.9, -46), (96.9, -44.2), (98.4, -54.4)], 13.7, 14.05, "zinc"); prism("bowl_dark", [(90.6, -53), (91.2, -48.2), (98, -48.6), (98.6, -53.6)], 14.05, 18.6)

# the wedge between the corner pocket's last row and the landing over the race
_w = [(148.5, 86.9), (149, 87.12), (150, 87.72), (150.6, 88.2), (150.7, 88.8), (150, 88.45), (149, 88.0), (148.5, 87.6)]; _w = [(-9.4 + r * np.sin(np.radians(b)), 11.35 - r * np.cos(np.radians(b))) for b, r in _w]; flat("bowl_floor", _w, CS - .02); wallp("bowl_step", _w[:4], .3, CS - .02)

# --- names and lit bands
K.paint("gm_name", rough=.7); K.paint("bowl_led", (28, 58, 118), rough=.5)
def sign(txt, c, t, h, y, bg=(214, 214, 208), fg=(30, 36, 48), o=None, name=None, em=None, lift=.05):
    """A flat board of words centred on c (x, z), reading left to right along t."""
    nm = name or "gm_" + txt.lower().replace(" ", "_")[:14]; f = ImageFont.truetype(FONT, 96); wpx = int(f.getlength(txt)) + 60; im = Image.new("RGB", (wpx, 128), bg); ImageDraw.Draw(im).text((wpx // 2, 66), txt, font=f, fill=fg, anchor="mm"); im = im.resize((min(1024, wpx), 128)); K.paint(nm, rough=.6, tex=png(im), em=em)
    t = A3(t[0], 0, t[1]); t /= np.linalg.norm(t); W = h * wpx / 128; p = A3(c[0], y, c[1]); T = quad(p - t * W / 2 - UP * h / 2, p + t * W / 2 - UP * h / 2, p + t * W / 2 + UP * h / 2, p - t * W / 2 + UP * h / 2); addb(nm, T, np.array([(0, 1), (1, 1), (1, 0), (0, 1), (1, 0), (0, 0)], float).reshape(2, 3, 2))
def on(b, n, y): s = sb(b if b >= B0 else b + 360); p = Pn(s, n, y); t = along(s); r = p - A3(C0[0], 0, C0[1]); right = np.cross(r * [1, 0, 1], UP) ; return p[[0, 2]], (t * np.sign(t @ right))[[0, 2]]
p, t = on(111.3, BW - .12, 0); im = Image.new("RGB", (1024, 96), (206, 202, 178)); TXT_ = Image.new("L", (1024, 96)); ImageDraw.Draw(TXT_).text((512, 48), "REG HICKEY STAND", font=ImageFont.truetype("C:/Windows/Fonts/impact.ttf", 82), fill=255, anchor="mm"); im.paste((26, 28, 32), mask=TXT_.transform((1024, 96), Image.AFFINE, (1, .2, -9.6, 0, 1, 0), Image.BICUBIC)); K.paint("gm_reg_hickey_", rough=.7, tex=png(im)); t = A3(t[0], 0, t[1]); p = A3(p[0], 18.04, p[1]); addb("gm_reg_hickey_", quad(p - t * 5.1 - UP * .47, p + t * 5.1 - UP * .47, p + t * 5.1 + UP * .47, p - t * 5.1 + UP * .47), np.array([(0, 1), (1, 1), (1, 0), (0, 1), (1, 0), (0, 0)], float).reshape(2, 3, 2))      # black slanted capitals on a pale board (photo of December 2025)
FONT = "C:/Windows/Fonts/arialbd.ttf"; p, t = on(22, nbJ - .25, 0); sign("JOEL SELWOOD STAND", p, t, 1.0, RJ[-1][1] + 3.0, (30, 40, 62), (236, 238, 240)); p, t = on(252, 16.02, 0); sign("PREMIERSHIP STAND", p, t, .5, 10.95, (60, 66, 78), (240, 240, 240)); p, t = on(200.5, nbS - .2, 0); sign("PLAYERS STAND", p, t, .95, RS_[-1][1] + 1.7, (52, 56, 64), (232, 232, 230))
for x_, z_ in ((60.66, 23.65), (56.39, 35.32), (51.51, 47.07)): addb("horn", beam(A3(x_, 18.6, z_), A3(x_, 25.9, z_), .075, .075))      # three thin masts on the roof behind the sign (photos of 2024 and December 2025, the two agree to 0.2 m)
print("old roof sign out", K.drop("gmhba", "sign")); K.paint("gm_teal", (26, 160, 204), rough=.6); a, b = np.array([57.0, 24.8]), np.array([53.55, 33.9]); c, d = np.array([53.4, 34.4]), np.array([50.1, 42.0])
im = Image.new("RGB", (512, 128), (26, 160, 204)); D_ = ImageDraw.Draw(im); D_.rectangle((22, 36, 78, 92), outline="white", width=9); D_.rectangle((44, 48, 56, 80), fill="white"); D_.rectangle((34, 58, 66, 70), fill="white"); D_.text((292, 66), "GMHBA", font=ImageFont.truetype(FONT, 104), fill="white", anchor="mm"); K.paint("gm_roofsign", rough=.6, tex=png(im)); im = Image.new("RGBA", (512, 96), (255, 255, 255, 0)); ImageDraw.Draw(im).text((256, 50), "STADIUM", font=ImageFont.truetype(FONT, 104), fill=(246, 246, 244, 255), anchor="mm"); K.paint("gm_roofword", rough=.6, tex=png(im), cut=True)
for (p0, p1), y0, y1, m in (((a, b), 19.7, 21.85, "gm_roofsign"), ((c, d), 19.85, 21.3, "gm_roofword")):
    P0, P1 = A3(p0[0], 0, p0[1]), A3(p1[0], 0, p1[1]); o = np.cross(P1 - P0, UP); o *= .12 / np.linalg.norm(o); uv = np.array([(0, 1), (1, 1), (1, 0), (0, 1), (1, 0), (0, 0)], float).reshape(2, 3, 2); Tq = lambda k: quad(P0 + o * k + UP * y0, P1 + o * k + UP * y0, P1 + o * k + UP * y1, P0 + o * k + UP * y1); s_ = -np.sign(o @ (P0 - A3(C0[0], 0, C0[1]))); addb(m, Tq(s_), uv)
    if m == "gm_roofsign": addb("gm_teal", box((P0 + P1) / 2 + UP * (y0 + y1) / 2, (P1 - P0) / 2, UP * (y1 - y0) / 2, o * .9))
    for t in np.linspace(.08, .92, 5): q = P0 + (P1 - P0) * t; addb("bowl_dark", beam(q + UP * 19.2, q + UP * (y0 + .3), .07, .07)); addb("bowl_dark", beam(q + UP * (y0 + .9), q - o * s_ * 9 + UP * 18.95, .05, .05))
LED = Image.new("RGB", (1024, 64), (18, 44, 104)); d_ = ImageDraw.Draw(LED); [d_.text((x, 33), "GMHBA STADIUM", font=ImageFont.truetype(FONT, 38), fill=(238, 242, 248), anchor="mm") for x in (170, 512, 854)] ; K.paint("gm_led", rough=.5, tex=png(LED), em=.35)
def led(lo, hi, n, y0, y1, tile=13.5):
    a, b = float(lo(n)), float(hi(n)); k = max(1, int(round((b - a) / tile))); S = np.linspace(a, b, k * 6 + 1); s_ = np.sign(along((a + b) / 2) @ np.cross((Pn((a + b) / 2, n, 0) - A3(C0[0], 0, C0[1])), UP)); u = (S - a) / (b - a) * k * s_
    for i in range(len(S) - 1): q = [Pn(S[i], n, y0), Pn(S[i + 1], n, y0), Pn(S[i + 1], n, y1), Pn(S[i], n, y1)]; uv = np.array([(u[i], 1), (u[i + 1], 1), (u[i + 1], 0), (u[i], 0)])[[0, 1, 2, 0, 2, 3]].reshape(2, 3, 2); addb("gm_led", quad(*q), uv)
led(H0, nrm(141.7), 6.1, 5.2, 6.05); led(H0, nrm(135), 4.05, 8.47, 9.25); led(NUa, NUb, 22.84, 11.85, 13.0, 16); led(sh(BU[0], .3), sh(BU[1], -.3), 16.05, 12.3, 13.1); led(sh(BU[0], .3), sh(BU[1], -.3), 16.45, 16.4, 17.25)

# ------------------------------------------------------------------------------------------------ the fence between the ground and the seats
NODE = "fence"
ALL0, ALL1 = (lambda n: float(H0(0)) + 0 * np.asarray(n, float)), (lambda n: float(H0(0)) + ROUND + 0 * np.asarray(n, float)); GATES = [(WA_, WB), (XA, XB), (NA_, NB_), (Pa, Pb), (Q1, lambda n: H0(n) + ROUND), (Ga, Gb), (sh(DUG[0], 4), sh(DUG[0], 5.4)), (sh(DUG[1], -5.4), sh(DUG[1], -4))]
FT = 1.05
for a, b in cutout(ALL0, ALL1, GATES, -.12):
    strip2("bowl_navy", a, b, [(-.2, 0), (-.2, FT)], 2.2); strip2("bowl_conc", a, b, [(-.2, FT), (-.04, FT), (-.04, 0)], 2.2); rail(line(a, b, -.12, FT, 2.2), .32, 2.2, 0, r=.055)
for a, b in GATES:                                                       # gates: a steel frame and close bars, two leaves
    n = -.12; s0, s1 = float(a(n)), float(b(n)); k = max(1, int(round((s1 - s0) / 2.2))); q = np.linspace(s0, s1, k + 1)
    for c, d in zip(q, q[1:]):
        A, B = Pn(c + .03, n, .08), Pn(d - .03, n, .08); [addb("bowl_rail", beam(A + UP * h, B + UP * h, .06, .06)) for h in (0, .55, 1.22)]; [addb("bowl_rail", beam(p, p + UP * 1.22, .07, .07)) for p in (A, B)]; m = max(3, int(np.linalg.norm(B - A) / .3)); [addb("bowl_rail", beam(p, p + UP * 1.22, .045, .045)) for p in np.linspace(A, B, m + 1)[1:-1]]; addb("bowl_navy", quad(A + UP * .03, B + UP * .03, B + UP * .56, A + UP * .56))

# --- the interchange benches let into the front of the west rows
strip2("bowl_floor", *DUG, [(-.04, .06), (3.9, .06)]); strip2("bowl_navy", *DUG, [(3.95, 0), (3.95, 2.5)]); strip2("bowl_conc", *DUG, [(3.95, 2.5), (4.05, 2.5), (4.05, 1.6)]); fB = RW[5][1]
for L_ in DUG: plate("bowl_navy", L_, [(-.04, 0), (4.05, 0), (4.05, fB + .95)] + [(n, y + .95) for n, y in RW[4::-1]] + [(-.04, 1.25)], .16)
s0, s1 = (float(f(2)) for f in DUG); mid = (s0 + s1) / 2
for a, b in ((s0 + 2.2, mid - 2.6), (mid + 2.6, s1 - 2.2)):
    seat_row(a + .2, b - .2, 2.9, .06, lambda s, n: "seat_gmhba_blue"); la, lb = (lambda n, a=a: a + 0 * np.asarray(n, float)), (lambda n, b=b: b + 0 * np.asarray(n, float)); strip2("bowl_clear", la, lb, [(1.3, 2.35), (3.95, 2.48)]); pts = np.linspace(a, b, 6)
    for s in pts: addb("bowl_white", beam(Pn(s, 1.3, .06), Pn(s, 1.3, 2.35), .07, .07)); addb("bowl_white", beam(Pn(s, 1.3, 2.35), Pn(s, 3.95, 2.48), .07, .07))
    L = line(la, lb, 1.3, 2.36); [addb("bowl_white", beam(p, q, .12, .16)) for p, q in zip(L, L[1:])]
    for s in (a, b): addb("bowl_clear", quad(Pn(s, 1.3, .1), Pn(s, 3.9, .1), Pn(s, 3.9, 2.44), Pn(s, 1.3, 2.33)))

# ------------------------------------------------------------------------------------------------ the north face (January 2025 photo)
NODE = "outside"
NFACE = [(-35.41, -115.65), (-30.68, -117.62), (-25.83, -119.27), (-20.89, -120.75), (-15.86, -122.06), (-10.75, -123.18), (-5.58, -124.12), (-0.33, -124.88), (4.96, -125.32), (10.29, -125.56), (15.52, -124.88), (20.85, -124.55), (26.09, -123.60), (31.29, -122.48), (36.46, -121.16), (41.54, -119.53), (46.47, -117.47), (51.31, -115.25), (56.01, -112.73), (60.58, -110.00), (65.42, -107.77), (69.64, -104.50), (73.72, -101.07), (77.60, -97.45), (81.27, -93.62), (85.21, -90.21), (88.20, -85.74), (91.00, -81.21), (93.60, -76.61), (96.00, -71.97), (98.21, -67.27), (100.23, -62.55), (102.06, -57.80)]                                            # the outer wall's line, west to east
WN_ = np.array(NFACE, float); Sw = np.r_[0, np.cumsum(np.linalg.norm(np.diff(WN_, axis=0), axis=1))]; _d = np.gradient(WN_, Sw, axis=0); No = np.stack([_d[:, 1], -_d[:, 0]], 1); No /= np.linalg.norm(No, axis=1)[:, None]; No *= np.sign((No * (WN_ - C0)).sum(1).mean())
def fp(s, o=0., y=0.): s = np.asarray(s, float); g = lambda a: np.interp(s, Sw, a); return np.stack([g(WN_[:, 0]) + g(No[:, 0]) * o, np.broadcast_to(y, s.shape), g(WN_[:, 1]) + g(No[:, 1]) * o], -1)
def face(m, s0, s1, y0, y1, o=0., uv=None, step=2.4, cap=False):
    S = np.linspace(s0, s1, max(2, int(np.ceil((s1 - s0) / step)) + 1))
    for a, b in zip(S, S[1:]):
        A, B = fp(a, o), fp(b, o); ya, yb = (min(y1, over(p[0], p[2]) - TH - .15) if cap else y1 for p in (A, B)); T = quad(A + UP * y0, B + UP * y0, B + UP * yb, A + UP * ya)
        if uv: t = np.array([(a / uv[0], -y0 / uv[1]), (b / uv[0], -y0 / uv[1]), (b / uv[0], -yb / uv[1]), (a / uv[0], -ya / uv[1])])[[0, 1, 2, 0, 2, 3]].reshape(2, 3, 2)
        addb(m, T, t if uv else None)
def shelf(m, s0, s1, y, o0, o1, step=2.4): S = np.linspace(s0, s1, max(2, int(np.ceil((s1 - s0) / step)) + 1)); [addb(m, quad(fp(a, o0, y), fp(b, o0, y), fp(b, o1, y), fp(a, o1, y))) for a, b in zip(S, S[1:])]
print("old north face out", K.drop("gmhba", "fac_north", lambda c: (c[:, 2] < -57.2) & (c[:, 0] > -37)))
K.paint("gf_white", tex=ribs(128, 128, (190, 192, 190), (128, 132, 134), 32, 3, 0, 3), rough=.7); K.paint("gf_navy", tex=ribs(128, 64, (52, 62, 78), (34, 41, 54), 16, 3, 0, 2), rough=.75); K.paint("gf_glass", tex=ribs(128, 64, (96, 122, 128), (40, 48, 56), 64, 4, 0, 3), rough=.3); K.paint("gf_brick", (46, 48, 54), rough=.85)
_q = np.ones((64, 128, 3)) * (170, 175, 176); _q[:, ::4] = (142, 147, 150); _q[:, 0:4] = _q[:, 64:68] = (226, 228, 226); _q[:, 46:62] = (62, 68, 76); _q[:4] = (226, 228, 226); K.paint("gf_shutter", tex=png(Image.fromarray(_q.astype("u1"))), rough=.8)
LW = Sw[-1]; E0, E1 = 111.0, 131.5
for a, b in ((0, E0), (E1, LW)): face("gf_brick", a, b, 0, 3.0); face("gf_white", a, b, 3.0, 13.3, .35, (3.6, 4)); shelf("gf_white", a, b, 3.0, 0, .35)
face("gf_white", E0, E1, 12.0, 13.3, .35, (3.6, 4)); shelf("bowl_white", 0, LW, 13.3, -1.0, .35); face("gf_white", 0, LW, 13.0, 13.42, .37, (3.6, 4))
face("gf_navy", 0, 95.6, 13.3, 22.6, -.9, (3.2, 3.2), 1.2, True); face("gf_glass", 95.6, 152.5, 13.3, 15.7, -.88, (3.0, 2.4)); face("gf_navy", 152.5, LW, 13.3, 22.6, -.9, (3.2, 3.2), 1.2, True); face("gf_navy", 95.6, 117.6, 15.7, 22.6, -.88, (3.2, 3.2), 1.2, True); face("gf_navy", 117.6, 152.5, 15.7, 18.0, -.88, (3.2, 3.2)); shelf("bowl_dark", 117.6, 152.5, 15.75, -.8, -3.6); face("bowl_dark", 117.6, 152.5, 15.7, 22.8, -3.6, None, 1.2, True)
for a, b, y0, y1 in ((97.6, 109.6, 3.9, 8.2), (133.2, 138.3, 3.9, 8.2), (138.3, 149.2, 3.9, 8.2), (145.2, 149.8, 8.9, 12.3), (60, 95.6, 3.9, 8.2), (16, 58, 3.9, 8.2)): face("gf_shutter", a, b, y0, y1, .42, (3.4, y1 - y0))
# gate 1: the glazed box in its dark frame, the canopy, the doors set back under it
face("gf_glass", E0 + .6, E1 - .6, 5.3, 11.5, .1, (5.2, 6.2)); [face("bowl_dark", E0 + .6, E1 - .6, y - .06, y + .06, .14) for y in (8.4,)]
for a, b, y0, y1 in ((E0 - .2, E0 + .7, 4.6, 12.2), (E1 - .7, E1 + .2, 4.6, 12.2), (E0 - .2, E1 + .2, 11.5, 12.2), (E0 - .2, E1 + .2, 4.6, 5.3)): face("gf_navy", a, b, y0, y1, .75, (3.2, 3.2)); shelf("bowl_dark", a, b, y0, 0, .75); shelf("bowl_dark", a, b, y1, 0, .75)
for s in (E0 - .2, E0 + .7, E1 - .7, E1 + .2): addb("bowl_dark", quad(fp(s, 0, 4.6), fp(s, .75, 4.6), fp(s, .75, 12.2), fp(s, 0, 12.2)))
shelf("gf_navy", E0 - 1, E1 + 1, 4.95, 0, 3.2); shelf("bowl_soffit", E0 - 1, E1 + 1, 4.5, 0, 3.2); face("gf_navy", E0 - 1, E1 + 1, 4.5, 4.95, 3.2); face("bowl_dark", E0, E1, 0, 4.5, -2.6); face("gf_glass", E0 + 1.5, E1 - 1.5, .45, 3.1, -2.5, (2.4, 2.58)); shelf("bowl_soffit", E0, E1, 4.5, 0, -2.6); shelf("bowl_conc", E0, E1, .45, .4, -2.6); face("bowl_conc", E0, E1, -.3, .45, .4)   # the forecourt lies 0.4 m above the middle of the ground
for s in (E0, E1): addb("gf_brick", quad(fp(s, .35, 0), fp(s, -2.6, 0), fp(s, -2.6, 4.5), fp(s, .35, 4.5)))
def wsign(txt, s, y, h, **k): p, q = fp(s, .55), fp(s + .5, .55); sign(txt, p[[0, 2]], (p - q)[[0, 2]], h, y, **k)
wsign("GMHBA", 139.9, 11.55, 2.1, bg=(226, 228, 226), fg=(24, 146, 196)); wsign("STADIUM", 139.9, 9.95, 1.65, bg=(226, 228, 226), fg=(52, 58, 70)); wsign("JOEL SELWOOD STAND", 101.2, 11.5, 1.25, bg=(226, 228, 226), fg=(34, 42, 58)); wsign("GATE 1 POLLY FARMER", 120.8, 6.0, .95, bg=(74, 94, 100), fg=(232, 236, 238))
# the props: from one foot on the ledge a post up to the ridge and two legs out to the low corners, a tie across each fold
def foot(p):
    d = WN_ - np.asarray(p); i = int(np.argmin((d ** 2).sum(1))); return Sw[i]
for i in range(17):
    s = foot(JT[i]); f = fp(s, -.15, 13.4); r = NI[i] - N0[i]; Lr = np.linalg.norm(r * [1, 0, 1]); top = N0[i] + r * 2.1 / Lr; top[1] = N0[i][1] + (hM[i] - N0[i][1]) * 2.1 / np.linalg.norm((NA[i] - N0[i]) * [1, 0, 1]) - TH - .25; addb("rf_steel", tube(f, top, .24, .24, 8))
    for c in (NN[i], NN[i + 1]): c = c + (NI[i] - c) * .006 - UP * (TH + .2); addb("rf_steel", tube(f + UP * .1, c, .17, .17, 6)); t = f + (top - f) * .7; addb("rf_steel", tube(c, t, .15, .15, 6))

# ------------------------------------------------------------------------------------------------ the Reg Hickey stand from Moorabool Street (the street photo of 2024: camera fitted on the ribs' tips and the light tower, plan from the aerial)
NODE = "works"
east = lambda c, a=75.6, b=153.5: (bearing(c[:, 0], c[:, 2]) > a) & (bearing(c[:, 0], c[:, 2]) < b) & (np.hypot(c[:, 0] - C0[0], c[:, 2] - C0[1]) > 83.2) & (c[:, 0] > 26)
print("old street side out", {m: K.drop("gmhba", m, east) for m in ("fac_east", "strut", "beige", "slats", "recess", "beam")}, "ramp", K.drop("gmhba", "fac_east", lambda c: (c[:, 0] > 20) & (c[:, 2] > 78)), "north end", {m: K.drop("gmhba", m, lambda c: (c[:, 0] > 82) & (c[:, 2] > -64) & (c[:, 2] < 1)) for m in ("fac_north", "fac_east", "fascia", "wall")})
def clad(name, y0, y1, w, bands, wide=6., mull=1.5, base=(214, 216, 215), joint=1.15):
    """Pale panels with bands of grey louvres (L), glass (G) and dark glass (D) at their real heights; bands = [(kind, y low, y high)]."""
    h, q = 1024, 256; k = h / (y1 - y0); a = np.ones((h, q, 3)) * base + np.random.RandomState(5).randn(h, q, 1) * 2; Y = lambda y: int((y1 - y) * k); px = q / wide
    for y in np.arange(y0, y1, joint): a[Y(y):Y(y) + 2] = (168, 171, 172)
    for x in (0, q // 2): a[:, x:x + 2] = (176, 179, 180)
    for kind, lo, hi in bands:
        A, B = Y(hi), Y(lo)
        if kind == "L": a[A:B] = (150, 152, 152); a[A:B:5] = a[A + 1:B:5] = (104, 107, 109)
        else:
            a[A:B] = (58, 76, 92) if kind == "G" else (28, 32, 38); a[A:B, ::max(1, int(px * mull))] = a[A:B, 1::max(1, int(px * mull))] = (190, 194, 196); a[A:A + 3] = a[B - 3:B] = (196, 199, 200)
    K.paint(name, rough=.6, tex=png(Image.fromarray(np.clip(a, 0, 255).astype("u1"))))
WALL = [(16.75, 18.5), (17.15, 16.9), (17.7, 14.9), (18.15, 13), (18.55, 11), (18.9, 8.2), (18.95, 4.8), (18.7, 2.3), (18.3, 0), (18.3, -1.9)]                             # the wall between the ribs: metres out from the front row, height
clad("street_wall", -1.9, 18.5, 6., [("L", 15.9, 16.55), ("L", 12.3, 12.9), ("G", 11.2, 11.9), ("L", 8.75, 9.4), ("G", 7.9, 8.6), ("L", 5.2, 6.0), ("D", 4.2, 5.0), ("L", 2.1, 2.8)])
def sweep(m, S, sec, wide):
    n, y = np.array(sec, float).T; A = np.array([Pn(s, n, y) for s in S]); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(A[:, 6], axis=0), axis=1))] / wide; v = (y[0] - y) / (y[0] - y[-1]); T, U = [], []
    for i in range(len(S) - 1):
        for j in range(len(sec) - 1):
            c = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; T.append(quad(*[A[a] for a in c])); q = np.array([(L[a], v[b]) for a, b in c]); U.append(q[[0, 1, 2, 0, 2, 3]].reshape(2, 3, 2))
    addb(m, np.concatenate(T), np.concatenate(U))
s0, s1 = sn(83.8, .6)[0], sn(50.9, 79.3)[0]; SW = np.linspace(s0, s1, 56); sweep("street_wall", SW, WALL, 6.)
strip2("bowl_white", lambda n: s0 + 0 * n, lambda n: s1 + 0 * n, [(16.65, 18.5), (16.65, 18.66), (17.0, 18.66), (17.0, 18.42)], 2.2)           # its white coping, behind the roof's tan gutter
for s in (s0, s1): plate("bowl_pale", (lambda n, s=s: s + 0 * np.asarray(n, float)), [(15.6, -1.9)] + WALL[::-1] + [(15.6, 18.4)], .3)

# --- the white end block: solid behind, its south end open with the landings of the ramp in it; a plant screen on its roof
TB = 13.95; DEEP = 4.2; RL_, LAPS = 24.1, [(.25, 1.7, 3.2), (3.2, 5.0, 6.4), (6.4, 8.4, 9.4)]                              # deck heights: street run at the block, the curve, the other run back at the block
clad("block_wall", -1.9, TB, 6., [("G", 11.75, 12.45), ("G", 8.3, 9.0), ("G", 4.55, 5.25)], base=(218, 220, 220))
clad("block_plain", -1.9, TB, 6., [], base=(218, 220, 220)); K.paint("louvre_dark", tex=ribs(64, 64, (92, 88, 82), (58, 56, 54), 8, 3), rough=.9); TILE["louvre_dark"] = (2, 2)
K.paint("ramp_conc", (186, 180, 162), rough=.95); K.paint("ramp_steel", (84, 87, 92), rough=.7)
K.paint("mesh_dark", (44, 45, 47), rough=.95); _brick = np.ones((64, 128, 3)) * (170, 158, 132); _brick[::16] = _brick[1::16] = (138, 130, 110)
for y in range(4): _brick[y * 16:(y + 1) * 16, (y % 2) * 32 % 64::64] = (138, 130, 110)
K.paint("ramp_block", tex=png(Image.fromarray(_brick.astype("u1"))), rough=.95); TILE["ramp_block"] = (1.6, .8)
def end_block(BA, BB, CV, back, SCR, FLUE, AXD, RL, RW):
    q = np.array(CV); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; T, U = [], []
    for i in range(len(q) - 1):
        # the windows start 3 m in from the corner: a plain strip first
        for a, b, m in (((0, 3 / L[1], "block_plain"), (3 / L[1], 1, "block_wall")) if i == 0 else ((0, 1, "block_wall"),)):
            P0, P1 = q[i] + (q[i + 1] - q[i]) * a, q[i] + (q[i + 1] - q[i]) * b; la, lb = (L[i] + (L[i + 1] - L[i]) * v for v in (a, b)); addb(m, quad(A3(P0[0], TB, P0[1]), A3(P1[0], TB, P1[1]), A3(P1[0], -1.9, P1[1]), A3(P0[0], -1.9, P0[1])), np.array([(la / 6, 0), (lb / 6, 0), (lb / 6, 1), (la / 6, 1)])[[0, 1, 2, 0, 2, 3]].reshape(2, 3, 2))
    wn = (BB - BA) / np.linalg.norm(BB - BA); in_ = A3(-wn[2], 0, wn[0]); in_ *= np.sign(in_ @ (A3(q[-1][0], 0, q[-1][1]) - BA)); W_ = float(np.linalg.norm(BB - BA)); G = lambda u, d, y: BA + wn * u + in_ * d + UP * y
    wallp("bowl_pale", back, -.5, TB); flat("zinc", back[-1:] + CV + back[:-1], TB)
    def gbox(m, u0, u1, d0, d1, y0, y1): addb(m, box(G((u0 + u1) / 2, (d0 + d1) / 2, (y0 + y1) / 2), wn * (u1 - u0) / 2, UP * (y1 - y0) / 2, in_ * (d1 - d0) / 2))
    gbox("bowl_white", -.15, W_ + .05, -.12, .3, 12.4, TB + .12); gbox("bowl_pale", 0, .35, 0, 4.2, -1.9, 12.4)
    addb("bowl_conc", quad(G(0, DEEP, -1.9), G(W_, DEEP, -1.9), G(W_, DEEP, 12.4), G(0, DEEP, 12.4))); addb("bowl_soffit", quad(G(0, 0, 12.4), G(W_, 0, 12.4), G(W_, DEEP, 12.4), G(0, DEEP, 12.4))); gbox("bowl_dark", 1.6, 5.4, DEEP - .15, DEEP + .1, 10.9, 11.5)
    for y in (3.2, 6.4, 9.4): gbox("bowl_conc", .3, W_ - .05, 0.05, DEEP, y - .3, y)
    for y in (3.2, 6.4, 9.4): [gbox("bowl_dark", u - .55, u + .55, DEEP - .06, DEEP + .1, y, y + 2.15) for u in (2.1, 6.3)]                                             # the doors from the landings into the stand
    wallp("louvre_dark", SCR + SCR[:1], TB, TB + 2.0)
    addb("bowl_pale", box(A3(FLUE[0], TB + 1.6, FLUE[1]), A3(.45, 0, .2), UP * 1.6, A3(-.2, 0, .45)))

    # --- the ramp for the crowd: two runs side by side, up three laps round a curved south end, concrete parapets, steel columns on the street
    ax = A3(*AXD); ax /= np.linalg.norm(ax); ac = A3(-ax[2], 0, ax[0]); ac *= np.sign(ac[0]); R0 = BB; GAP = 1.25; WR = (RW - GAP) / 2          # u: metres in from the street face, d: metres south of the block
    Rp = lambda u, d, y: R0 - ac * u + ax * d + UP * y
    def band(P, y, h0=-.3, h1=1.05, th=.2, inw=None):
        """A parapet and slab edge along plan points P with deck heights y."""
        for (a, b), (ya, yb) in zip(zip(P, P[1:]), zip(y, y[1:])):
            d = b - a; o = np.cross(d, UP); o = o / np.linalg.norm(o) * th * (1 if inw is None else np.sign(np.cross(d, UP) @ (inw - a))); c = [a + UP * (ya + h0), b + UP * (yb + h0), b + UP * (yb + h1), a + UP * (ya + h1)]
            addb("ramp_conc", quad(*c)); addb("ramp_conc", quad(*[p + o for p in c])); addb("ramp_conc", quad(c[3], c[2], c[2] + o, c[3] + o)); addb("ramp_conc", quad(c[0], c[1], c[1] + o, c[0] + o))
    def deck(a, b, ya, yb, u0, u1):
        q = [Rp(u0, a, ya), Rp(u0, b, yb), Rp(u1, b, yb), Rp(u1, a, ya)]; addb("bowl_floor", quad(*q)); addb("bowl_soffit", quad(*[p - UP * .3 for p in q]))
    mid = Rp(RW / 2, RL / 2, 0); th_ = np.linspace(0, np.pi, 13); R_ = RW / 2; ARC = [Rp(RW / 2 - R_ * np.cos(t), RL + R_ * .92 * np.sin(t), 0) for t in th_]; r_ = GAP / 2; ARI = [Rp(RW / 2 - r_ * np.cos(t), RL + r_ * np.sin(t), 0) for t in th_[::3]]
    for k, (ya, yc, yb) in enumerate(LAPS):
        deck(0, RL, ya, yc, 0, WR); deck(0, RL, yb, yc, RW - WR, RW); band([Rp(0, 0, 0), Rp(0, RL, 0)], [ya, yc], inw=mid); band([Rp(RW, RL, 0), Rp(RW, 0, 0)], [yc, yb], inw=mid); band(ARC, [yc] * 13, inw=Rp(RW / 2, RL, 0))
        band([Rp(WR, 0, 0), Rp(WR, RL, 0)], [ya, yc], inw=Rp(0, RL / 2, 0)); band([Rp(RW - WR, RL, 0), Rp(RW - WR, 0, 0)], [yc, yb], inw=Rp(RW, RL / 2, 0)); band(ARI, [yc] * len(ARI), inw=Rp(RW / 2, RL + 3, 0))
        F = [(p[0], p[2]) for p in ARC] + [(p[0], p[2]) for p in ARI[::-1]]; flat("bowl_floor", F, yc); flat("bowl_soffit", F, yc - .3)
    def edge_y(d): return [y0 + (y1 - y0) * d / RL for y0, y1, _ in LAPS]
    for d, top in ((.35, 12.4), (RL * .337, 8.3), (RL * .663, 9.0), (RL - .1, 9.6)):
        for u, o in ((-.22, 1), (RW + .22, 0)):
            if u > 0: top = min(top + 1.6, 10.9) if d < RL - 1 else top
            addb("ramp_steel", box(Rp(u, d, (top - 1.9) / 2), ax * .42, UP * (top + 1.9) / 2, ac * .22))
    for a, b in ((.8, RL * .337 - .4), (RL * .337 + .45, RL * .663 - .4), (RL * .663 + .4, RL - .55)):                                          # wire mesh between the lowest bands, on white posts; blockwork with doors and louvres under them
        y1a, y1b, y0a, y0b = edge_y(a)[1] - .3, edge_y(b)[1] - .3, edge_y(a)[0] + 1.05, edge_y(b)[0] + 1.05; addb("mesh_dark", quad(Rp(.12, a, y0a), Rp(.12, b, y0b), Rp(.12, b, y1b), Rp(.12, a, y1a)))
        for t in np.linspace(0, 1, 4): addb("bowl_white", beam(Rp(.06, a + (b - a) * t, y0a + (y0b - y0a) * t), Rp(.06, a + (b - a) * t, y1a + (y1b - y1a) * t), .07, .07))
        addb("bowl_white", beam(Rp(.06, a, y0a + .02), Rp(.06, b, y0b + .02), .07, .07))
    addb("ramp_block", quad(Rp(.3, .3, -1.9), Rp(.3, RL, -1.9), Rp(.3, RL, .85), Rp(.3, .3, -.05)))
    for a, b, m, y in ((RL - 2.2, RL - .6, "bowl_white", 1.0), (RL - 4.7, RL - 3.7, "bowl_white", .95), (RL - 7.6, RL - 5.2, "bowl_white", .8), (9.0, RL - 8.8, "mesh_dark", .55), (4.9, 7.7, "mesh_dark", .1), (1.0, 3.0, "bowl_white", .1)):
        addb(m, quad(Rp(.22, a, -1.3), Rp(.22, b, -1.3), Rp(.22, b, y), Rp(.22, a, y)))
end_block(A3(38.0, 0, 99.8), A3(46.1, 0, 102.6), [(46.1, 102.6), (49.6, 93.3), (50.8, 90.5), (51.8, 87.8), (52.3, 85.1), (52.3, 82.5), (51.8, 80.5), (50.9, 79.3)], [(43.0, 87.9), (40.9, 92.8), (38.0, 99.8)], [(46.6, 90.2), (49.2, 91.2), (51.6, 84.6), (51.0, 82.4), (49.4, 82.9)], (48.0, 92.0), (-9.2, 0, 23.0), 24.1, 8.35)
# the north end has the same block and ramp on today's aerial (plan read there; its heights are the south end's: no photo shows this side from the street)
NA, NB = A3(84.4, 0, -23.5), A3(91.9, 0, -20.9); end_block(NA, NB, [(91.9, -20.9), (89.8, -14.2), (88.9, -11), (88.2, -8.2), (87.3, -5.4), (86.2, -2.8), (84.9, -.7), (83.8, .6)], [(80.7, -11.5), (81.3, -16), (82.3, -20), (84.4, -23.5)], [(82.4, -16.8), (85.6, -15.6), (87.6, -8.8), (86.6, -8.2), (83.6, -9.2)], (85.6, -18.2), (.32, 0, -.947), 20.5, 7.9)
xe = A3(.32, 0, -.947); EN = [NA + xe * .05, NA + xe * 20.4]; nn_ = 17.0; SQ = np.linspace(float(NEND(20)) + .2, float(nrm(434.6, 14)(nn_)), 12); PI_ = [tuple(p[[0, 2]]) for p in Pn(SQ, nn_, 0)]; PO_ = [tuple(p[[0, 2]]) for p in EN]; PG = PI_ + (PO_ if np.hypot(*(np.array(PI_[-1]) - PO_[0])) < np.hypot(*(np.array(PI_[-1]) - PO_[1])) else PO_[::-1])
flat("bowl_pale", PG, WKP + .02); flat("bowl_soffit", PG, 4.6)
for a, b in zip(PG[len(PI_) - 1:], PG[len(PI_):] + PG[:1]): wallp("bowl_conc", [a, b], -.5, WKP + 1.1)                    # the floor behind the pocket's rows runs out to the ramp, a wall along its edge

# ------------------------------------------------------------------------------------------------ the north-west entrance: its long folded roof
# (its own photo, camera fitted to 10 pixels on columns, peaks and the light tower; plan from today's aerial)
NODE = "entry"
gone = lambda c: (c[:, 0] < -57) & (c[:, 2] < 6)
print("old entrance out", K.drop("jss_roof", ""), {m: K.drop("gmhba", m, gone) for m in ("fins", "fin", "blueband")}, "glass", K.drop("gmhba", "aglass", lambda c: (c[:, 0] < -36) & (c[:, 2] < -20)), "walls", K.drop("gmhba", "wall", lambda c: (c[:, 0] < -36) & (c[:, 2] < 0) & (c[:, 1] > 11)), K.drop("gmhba", "fascia", lambda c: (c[:, 0] < -80) & (c[:, 2] < -60)), K.drop("gmhba", "fac_north", lambda c: (c[:, 0] < -36) & (c[:, 2] < -60)))
K.paint("nw_bronze", tex=ribs(128, 32, (96, 70, 48), (58, 42, 30), 16, 4), rough=.7); TILE["nw_bronze"] = (3.2, 3.2); K.paint("nw_slat", tex=ribs(128, 32, (98, 82, 66), (46, 41, 38), 8, 4), rough=.8); TILE["nw_slat"] = (2.4, 2.4)
K.paint("membrane_lit_nw", (200, 182, 148), rough=.8); K.paint("nw_trim", (178, 88, 44), rough=.6); K.paint("nw_edge", (46, 46, 49), rough=.6); K.paint("nw_conc", (182, 180, 174), rough=.85)
K.paint("nw_louvre", tex=ribs(64, 32, (42, 52, 76), (22, 28, 42), 16, 6), rough=.7); TILE["nw_louvre"] = (1.2, 1.2); K.paint("nw_white", tex=ribs(64, 32, (222, 223, 220), (170, 173, 174), 16, 4), rough=.7); TILE["nw_white"] = (1.6, 1.6)
_g = np.ones((128, 96, 3)) * (74, 92, 104) + np.linspace(14, -14, 128)[:, None, None]; _g[:4] = _g[:, :4] = (28, 30, 34); K.paint("nw_glass", tex=png(Image.fromarray(_g.astype("u1"))), rough=.2); K.paint("nw_glass_top", tex=png(Image.fromarray(_g.astype("u1"))), rough=.2); TILE["nw_glass"] = TILE["nw_glass_top"] = (1.17, 2.65)
def poly3(m, P, uv=None): P = np.asarray(P, float); addb(m, np.array([P[[0, i, i + 1]] for i in range(1, len(P) - 1)]), uv)
yE = lambda z: 15.6 - (z + 83.3) / 83.6; EO = lambda z, d=0.: A3(-122.0 - 1.3 * (z + 83.3) / 83.6, yE(z) + d, z); SE_ = lambda z, d=0.: A3(-120.4 - 1.3 * (z + 81.2) / 56.2, yE(z) + d, z)
TIPo = EO(-83.3); A0 = SE_(-81.2); KK = A3(-97.7, 11.5, -66.7); KKo = A3(-96.7, 11.4, -68.2)
Rr = [SE_(z) for z in (-66.6, -53.1, -40.9, -29.3)]; Mm = [A3(-115.3, 13.3, -71.0), A3(-115.3, 13.3, -57.0), A3(-116.0, 13.3, -44.6), A3(-116.2, 13.3, -33.0)]
low = [A3(RT[i][0], 16.9, RT[i][1]) for i in (7, 8, 9, 10)]; hi_ = [A3(RV[i][0], 18.95, RV[i][1]) for i in (7, 8, 9)] + [A3(-103.3, 18.4, -26.4)]; n0 = A3(RV[6][0], 19.0, RV[6][1])
TOPF = []
def sht(P, r):
    """A plane of this roof: ribs run across its fold's ridge r, as on the ring."""
    P = np.asarray(P, float); T = np.array([P[[0, i, i + 1]] for i in range(1, len(P) - 1)]); r = r * [1, 0, 1]; r = r / np.linalg.norm(r); f = np.cross(r, UP); add("zinc", T, np.stack([T @ r, T @ f], -1) / 2, NODE); TOPF.append(T)
sht([A0, Mm[0], Rr[0]], hi_[0] - Rr[0])
for i in range(3): sht([Rr[i], Mm[i + 1], Rr[i + 1]], hi_[0] - Rr[0])
for i in range(4): sht([Mm[i], low[i], hi_[i], Rr[i]], hi_[i] - Rr[i])
for i in range(3): sht([Rr[i], hi_[i], low[i + 1], Mm[i + 1]], hi_[i] - Rr[i])
fan = [A0, KK, A3(-95.2, 14.6, -69.8), A3(-91.5, 16.0, -67.2), A3(-86.0, 18.0, -63.8), n0, low[0]]; [sht([Mm[0], a, b], low[0] - Mm[0]) for a, b in zip(fan, fan[1:])]
PE = A3(-103.3, 16.6, -26.4); f0, f1 = SE_(-26.4), SE_(.3); sht([Rr[3], hi_[3], A3(-117.5, 15.9, -26.4), f0], A3(1, 0, 0)); sht([f0, A3(-117.5, 15.9, -26.4), A3(-117.5, 15.7, .3), f1], A3(1, 0, 0))   # flat beside and under the plant
inner_ = [A3(RT[i][0], 16.6, RT[i][1]) if k else A3(RV[i][0], 16.6, RV[i][1]) for i in range(10, 14) for k in (1, 0)][1:-1]; ring_ = [A3(-117.5, 15.9, -26.4), PE] + inner_ + [A3(-111.6, 16.6, .3), A3(-117.5, 15.7, .3)]; ii = ears(np.array([p[[0, 2]] for p in ring_])); addb("zinc", np.array([[ring_[i] for i in t] for t in ii])); wallp("bowl_dark", [(-103.3, -26.4), (-111.5, -26.4)], 15.9, 18.0)
# the dark band outside the sheet, its deep edge; the edge from the tip falls to the glass
dE_ = lambda p: float(np.interp(np.hypot(p[0] - TIPo[0], p[2] - TIPo[2]), [0, 9, 20], [.08, .38, .55]))
def band(a, b, c, d, wide=True):
    u, v = a - UP * dE_(a), b - UP * dE_(b); poly3("nw_edge", [a, b, c, d]); poly3("nw_edge", [a, b, v, u]); w = 1 if wide else .3; poly3("nw_edge", [u, v, v + (c - b) * w * [1, 0, 1], u + (d - a) * w * [1, 0, 1]])
zz = np.linspace(-83.3, .3, 13); [band(EO(a), EO(b), SE_(max(b, -81.2)), SE_(max(a, -81.2))) for a, b in zip(zz, zz[1:])]
for i in range(6): a, b, c, d = (p + (q - p) * k / 6 for p, q, k in ((TIPo, KKo, i), (TIPo, KKo, i + 1), (A0, KK, i + 1), (A0, KK, i))); band(a, b, c, d, False)
poly3("nw_edge", [KKo, KK, KK - UP * .5, KKo - UP * .6]); Kc = KKo - UP * .56 + A3(-.15, 0, .3); Tc = TIPo + A3(.75, -.3, 1.0)
# the dark wall that shuts the gap up to the ring's own edge
up_ = [A3(RV[6][0], rV[6], RV[6][1])]; dn_ = [n0]
for j, i in enumerate((7, 8, 9, 10)): up_ += [A3(RT[i][0], rT[i], RT[i][1]), A3(RV[i][0], rV[i], RV[i][1])]; dn_ += [low[j], hi_[j] if j < 3 else A3(RV[i][0], 16.6, RV[i][1])]
for i in (11, 12): up_ += [A3(RT[i][0], rT[i], RT[i][1]), A3(RV[i][0], rV[i], RV[i][1])]; dn_ += [A3(RT[i][0], 16.6, RT[i][1]), A3(RV[i][0], 16.6, RV[i][1])]
up_.append(A3(RT[13][0], rT[13], RT[13][1])); dn_.append(A3(RT[13][0], 16.6, RT[13][1])); C3 = A3(C0[0], 0, C0[1]); pull = lambda p: p + (C3 - p) * [1, 0, 1] * .004
[poly3("bowl_dark", [pull(dn_[i]), pull(dn_[i + 1]), pull(up_[i + 1]) - UP * .3, pull(up_[i]) - UP * .3]) for i in range(len(up_) - 1)]
# underneath: columns, the bronze faces from the eave to their tops, the dark ones between, the cream ones over the glass
cz = [(-115.3, -71.2), (-115.3, -56.8), (-116.0, -44.3), (-116.1, -32.6)]; ct = [A3(x, 12.75, z) for x, z in cz]; pk = [A3(-121.3, y, z) for y, z in ((14.75, -66.6), (14.6, -53.0), (14.4, -40.8), (14.25, -29.0))]; TU = A3(-121.35, 15.25, -82.4); GX = -112.0
gl = [A3(GX, 10.6, -70.2), A3(GX, 11.0, -57.0), A3(GX, 11.0, -44.2), A3(GX, 11.2, -32.3)]; gh = [A3(GX, 14.3, -63.7), A3(GX, 14.0, -50.5), A3(GX, 13.6, -38.0)]; Ku = KK - UP * .55
[addb("nw_edge", tube(A3(x, 0, z), A3(x, 12.8, z), .22, .22, 10)) for x, z in cz]
prev = TU
brz = lambda P: poly3("nw_bronze", P, np.array([[(P[k][2] / 3.2, P[k][0] / 3.2) for k in (0, i, i + 1)] for i in range(1, len(P) - 1)]))
for i in range(4): brz([prev, ct[i], pk[i]]); prev = pk[i]
ev = [TU] + pk; [brz([a, b, (lambda e: e - UP * dE_(e) * .9)(SE_(b[2])), (lambda e: e - UP * dE_(e) * .9)(SE_(max(a[2], -81.2)))]) for i, (a, b) in enumerate(zip(ev, ev[1:]))]; poly3("nw_slat", [TU, ct[0], gl[0]]); poly3("membrane_lit_nw", [Tc, TU, gl[0], Kc])
for i in range(3): poly3("nw_slat", [ct[i], pk[i], gl[i]]); poly3("nw_slat", [pk[i], ct[i + 1], gl[i + 1]]); poly3("membrane_lit_nw", [gl[i], pk[i], gh[i]]); poly3("membrane_lit_nw", [gh[i], pk[i], gl[i + 1]])
endc = A3(GX, 13.6, -27.0); poly3("nw_slat", [ct[3], pk[3], gl[3]]); poly3("membrane_lit_nw", [gl[3], pk[3], endc]); brz([pk[3], endc, A3(GX, 13.6, .2), SE_(.2, -.6), SE_(-29.0, -.55)])
for a, b in [(TU + (ct[0] - TU) * .32, ct[0])] + [(ct[i], pk[i]) for i in range(4)] + [(pk[i], ct[i + 1]) for i in range(3)]: addb("nw_trim", beam(a - UP * .06, b - UP * .06, .16, .2))
# the glass under it: the long wall with its zigzag head, the north side, the wall up to the concrete block, the terrace and the glass below it
zg = np.unique(np.r_[np.arange(-70.2, -27, 1.7), [p[2] for p in gl + gh], -27.0]); hd = np.interp(zg, *zip(*sorted([(p[2], p[1]) for p in gl + gh + [endc]])))
def pane(m, p, q, y0, yp, yq):      # one sheet of glass, no lines painted on it: its frames are real bars
    a, b = A3(p[0], y0, p[1]), A3(q[0], y0, q[1]); c, d = A3(q[0], yq, q[1]), A3(p[0], yp, p[1]); v = lambda P: .88 - .76 * P[1] / 15; T = quad(a, b, c, d); addb(m, T, np.stack([np.full(T.shape[:2], .5), v(np.moveaxis(T, -1, 0))], -1))
for (a, h), (b, k) in zip(zip(zg, hd), zip(zg[1:], hd[1:])): pane("nw_glass", (GX, a), (GX, b), 0, 10.3, 10.3); pane("nw_glass_top", (GX, a), (GX, b), 10.3, h + .05, k + .05)
# its dark steel frames, measured off the dusk photo: an upright every 1.17 m, bars at 2.1, 4.75 and 7.4 m, a deep one at 10.3 m where the lit ceiling starts
def frames(p, q, y0, head, bars, out, pitch=1.17, thick=0):      # p, q: the wall's two ends; head(share of the way) = its height there; every `thick`th upright is a post
    p, q = A3(p[0], 0, p[1]), A3(q[0], 0, q[1]); L = np.linalg.norm(q - p); t = (q - p) / L; o = np.cross(t, UP); o *= np.sign(o @ out)
    for i, s in enumerate(np.arange(.05, L + .02, pitch)): h = head(s / L) - y0; addb("nw_edge", box(p + t * s + o * .04 + UP * (y0 + h / 2), t * (.07 if thick and i % thick == 0 else .035), UP * h / 2, o * .06)[:12])
    for y, w in bars: u = [s for s in np.linspace(0, 1, 61) if head(s) >= y]; addb("nw_edge", beam(p + (q - p) * min(u) + o * .05 + UP * y, p + (q - p) * max(u) + o * .05 + UP * y, .11, w))
frames((GX, -70.2), (GX, -27.0), 0, lambda s: float(np.interp(-70.2 + 43.2 * s, zg, hd)), ((2.1, .09), (4.75, .09), (7.4, .09), (10.3, .3)), A3(-1, 0, 0))
# the glass room over the terrace (the same photo): it runs from the corner post out from under the roof's edge, its head rising from 9.9 to 13.6 m, a dark-edged pale roof on the part outside
PC, CC, BC = (GX, -70.2), (-105.6, -75.9), (-94.0, -73.6); at_ = lambda s, y: A3(PC[0] + (CC[0] - PC[0]) * s, y, PC[1] + (CC[1] - PC[1]) * s)
nC = np.cross(gl[0] - TU, Kc - TU); under = lambda s: float(TU[1] - ((at_(s, 0) - TU) * [1, 0, 1]) @ nC / nC[1]); SX = .62      # the lit ceiling's own height along the wall, up to where the roof's edge crosses it
hW = lambda s: max(9.85 + 3.73 * s, under(s) + .05 if s <= SX else 0); print("glass room head", [(round(s, 2), round(hW(s), 2), round(under(s), 2)) for s in np.linspace(0, 1, 9)])
for s0, s1 in zip(np.linspace(0, 1, 9), np.linspace(0, 1, 9)[1:]): a, b = at_(s0, 0)[[0, 2]], at_(s1, 0)[[0, 2]]; pane("nw_glass_top", a, b, 8.6, hW(s0), hW(s1))
frames(PC, CC, 8.6, hW, ((10.3, .1),), A3(-1, 0, -1), 1.19, 3); pane("nw_glass_top", CC, BC, 8.6, 13.58, 13.58); frames(CC, BC, 8.6, lambda s: 13.58, ((10.3, .1),), A3(0, 0, -1), 1.19)
rX, rC, rB, rK = at_(SX, 12.25), at_(1, 14.44), A3(BC[0], 14.44, BC[1]), A3(-96.7, 12.0, -68.2); up3 = UP * .02
addb("nw_edge", np.array([[rX, at_(1, 13.55), rC]])); addb("nw_edge", quad(at_(1, 13.55), rB - UP * .89, rB, rC)); poly3("bowl_pale", [rX + up3, rC + up3, rB + up3, rK + up3]); addb("nw_edge", beam(rX, rC, .2, .14)); addb("nw_edge", beam(rC, rB, .2, .14))
poly3("nw_glass", [A3(-97.7, 0, -68.0), A3(-94.0, 0, -73.8), A3(-94.0, 19.4, -73.8), A3(-97.7, 11.2, -68.0)])
A_, B_, C_, D_, E_ = A3(-97.7, 11.3, -68.0), A3(-94.0, 19.42, -73.8), A3(-89.4, 19.42, -69.6), A3(-91.4, 16.05, -67.1), A3(-95.2, 14.65, -69.7); [poly3("bowl_pale", T) for T in ((E_, KK, A_), (E_, A_, B_), (E_, B_, C_), (E_, C_, D_))]      # the pale roof between the folds and the block (the aerial): there was a hole
# and the glass under the terrace, from the same post out to the deck's far corner and back to the block
QC, QB = (-103.6, -78.5), (-94.6, -72.4)
for p, q, o in ((PC, QC, A3(-1, 0, -1)), (QC, QB, A3(.6, 0, -1))): pane("nw_glass", p, q, 0, 7.6, 7.6); frames(p, q, 0, lambda s: 7.6, ((2.1, .09), (5.0, .09)), o)
TR = [(-112.5, -69.7), (-104.6, -79.8), (-94.4, -72.9), (-97.7, -68.0)]; flat("bowl_pale", TR, 8.62); flat("nw_bronze", TR, 7.6); wallp("nw_edge", TR[:3], 7.6, 8.65); wallp("nw_edge", [(-111.9, -69.6), TR[0]], 7.6, 8.65)
for (a, b), (c, d) in zip(TR, TR[1:3]): p, q = A3(a, 8.65, b), A3(c, 8.65, d); addb("bowl_clear", quad(p, q, q + UP * 1.15, p + UP * 1.15)); addb("bowl_rail", beam(p + UP * 1.17, q + UP * 1.17, .06, .06)); [addb("bowl_rail", beam(p + (q - p) * t, p + (q - p) * t + UP * 1.15, .05, .05)) for t in np.linspace(0, 1, 11)]; addb("bowl_pale", box(p - UP * .1, A3(.1, 0, 0), UP * 1.3, A3(0, 0, .14)))      # a white post at each end
wallp("nw_white", [(-117.5, -28.0), (-117.5, .3)], 0, 10.2); wallp("nw_white", [(-117.5, -28.0), (-112, -28.0)], 0, 10.2); flat("nw_white", [(-117.5, -28), (-112, -28), (-112, .3), (-117.5, .3)], 10.2); wallp("nw_glass", [(-112, -27), (-112, .2)], 10.2, 13.6)
# the concrete block, its window and louvres; the wall from it to the light tower, at the aerial's own line; the flat roof behind with its plant
BK = [(-94.0, -73.6), (-85.4, -83.5), (-80.9, -79.6), (-89.5, -69.7)]; prism("nw_conc", BK, 0, 21.0); a, b = A3(-94.0, 0, -73.6), A3(-85.4, 0, -83.5); t = (b - a) / np.linalg.norm(b - a); o = np.cross(t, UP); o *= np.sign(o @ (a - C3))
fc = lambda u0, u1, y0, y1, m, d=.06: addb(m, quad(a + t * u0 + o * d + UP * y0, a + t * u1 + o * d + UP * y0, a + t * u1 + o * d + UP * y1, a + t * u0 + o * d + UP * y1))
fc(4.33, 7.74, 14.5, 18.05, "bowl_glass"); [addb("nw_edge", beam(a + t * u + o * .1 + UP * 14.5, a + t * u + o * .1 + UP * 18.05, .1, .1)) for u in (4.33, 6.03, 7.74)]; [addb("nw_edge", beam(a + t * 4.33 + o * .1 + UP * y, a + t * 7.74 + o * .1 + UP * y, .1, .1)) for y in (14.5, 18.05)]; fc(9.97, 13.1, 0, 21.0, "nw_louvre")      # places off the dusk photo
[addb("nw_edge", beam(a + t * u + UP * y0, a + t * u + UP * y1, .05, .05)) for u, y0, y1 in ((4.33, 0, 14.5), (4.33, 18.05, 21), (7.87, 0, 21))]      # the joints of its concrete sheets
for u, w in ((2.4, 1.2), (5.0, 1.3), (8.4, 1.2)): addb("bowl_pale", box(a + t * u - o * 3.0 + UP * 21.8, t * w, o * 1.3, UP * .8)); addb("bowl_dark", tube(a + t * u - o * 3.0 + UP * 22.6, a + t * u - o * 3.0 + UP * 22.75, .8, .8, 12))
WL = [(-80.9, -79.8), (-74.9, -85.7), (-57.3, -99.9), (-55.6, -97.8), (-50.2, -101.2), (-45.1, -103.3)]; wallp("nw_glass", WL, 0, 14.5); wallp("nw_conc", WL, 14.5, 18.9, th=-.3)
WR = WL[:5] + [(-45.1, -103.3)] + [RT[1], RV[1], RT[2], RV[2], RT[3], RV[3], RT[4], RV[4], RT[5]] + [(-78.6, -69.0), (-84.0, -64.6), (-86.0, -63.9), (-91.3, -67.3), (-89.5, -69.7)]; WR = [tuple(np.array(p) + (np.array(C0) - p) * (.012 if p in RT or p in RV else 0)) for p in WR]; flat("zinc", WR, 18.35)
for pl in ([(-74.4, -85.4), (-71.2, -82.4), (-55.9, -96.0), (-58.4, -99.0)],): wallp("bowl_pale", pl + [pl[0]], 18.35, 19.9); [addb("bowl_pale", box(A3(*(np.array(pl[0]) * (1 - u) + np.array(pl[3]) * u) * .5 + np.array([*(np.array(pl[1]) * (1 - u) + np.array(pl[2]) * u)]) * .5, 0)[[0, 2, 1]] * [1, 0, 1] + UP * 19.3, A3(.62, 0, .78) * 0 + A3(1.1, 0, -.9), A3(.7, 0, .85), UP * .9)) for u in (.2, .42, .6, .8)]
prism("bowl_dark", [(-90.3, -66.3), (-86.6, -64.5), (-78.4, -68.0), (-84.6, -73.6)], 18.35, 19.6, "bowl_conc"); [addb("bowl_pale", box(A3(x, 20.3, z), A3(1.0, 0, .55), A3(-.5, 0, .9), UP * .75)) for x, z in ((-87.0, -67.0), (-84.2, -68.6), (-82.0, -67.4), (-80.4, -68.6))]
# the block between this wall and the Joel Selwood stand
K.drop("gmhba", "wedge"); K.drop("gmhba", "wall", lambda c: (c[:, 0] > -38) & (c[:, 0] < -26) & (c[:, 2] > -117) & (c[:, 2] < -93) & (c[:, 1] > 16)); B3 = [(-47.4, -107.4), (-44.9, -101.6), (-34.6, -106.0), (-34.5, -116.3), (-39.0, -115.4)]; prism("nw_conc", B3, 0, 18.2, "zinc"); wallp("bowl_pale", [(-46.6, -107.2), (-44.6, -102.6), (-37.4, -106.0), (-39.6, -110.4), (-46.6, -107.2)], 18.2, 19.6); [addb("bowl_pale", box(A3(x, 19.1, z), A3(.9, 0, -.4), A3(.35, 0, .8), UP * .85)) for x, z in ((-44.0, -106.0), (-41.4, -106.6), (-39.4, -108.0))]
flat("zinc", [(-35.3, -115.6), (-26.6, -97.0), (-36.4, -94.2), (-38.9, -99.0), (-44.6, -101.0), (-45.1, -103.3), (-35.2, -106.0)], 18.25)
for a, b in zip(np.linspace(.07, 1, 9), np.linspace(.07, 1, 9)[1:]):          # the north stand's open west end, shut under its first fold
    P_ = [np.array([-35.0, -116.0]) + np.array([8.6, 19.2]) * u for u in (a, b)]; ha, hb = (min(over(*q), 21.0 if u_ < .13 else 99) - .5 for q, u_ in zip(P_, (a, b))); addb("gf_navy", quad(A3(P_[0][0], 12, P_[0][1]), A3(P_[1][0], 12, P_[1][1]), A3(P_[1][0], min(hb, 24), P_[1][1]), A3(P_[0][0], min(ha, 24), P_[0][1])))
# the south end: the edge folds down to the ground, the ground's name on it, the concrete end wall, the plant on the roof
wt0, wt1 = EO(-28.5), EO(.3); wb0, wb1 = A3(-122.7, 0, -17.5), A3(-123.1, 0, -2.2); K.paint("nw_wedge", tex=ribs(64, 32, (74, 78, 84), (60, 63, 69), 8, 2, 1), rough=.7); TILE["nw_wedge"] = (2.4, 2.4); poly3("nw_wedge", [wt0, wt1, A3(-123.3, 0, .3), wb1, wb0]); poly3("nw_edge", [wt0, SE_(-28.5), A3(-122.2, 0, -17.5), wb0]); wallp("nw_conc", [(-123.3, .3), (-111.6, .3)], 0, 16.4); poly3("nw_edge", [EO(.3, .05), SE_(.3, .05), SE_(.3, -.6), EO(.3, -.6)])
im = Image.new("RGBA", (512, 256), (46, 54, 74, 0)); D_ = ImageDraw.Draw(im); D_.text((256, 70), "GMHBA", font=ImageFont.truetype(FONT, 128), fill=(92, 168, 236, 255), anchor="mm"); D_.text((256, 190), "STADIUM", font=ImageFont.truetype(FONT, 104), fill=(244, 246, 248, 255), anchor="mm"); K.paint("gm_entry", rough=.6, tex=png(im), cut=True)
P0, P1 = A3(-123.32, 9.0, -15.6), A3(-123.42, 9.0, -8.0); T = quad(P0, P1, P1 + UP * 3.8, P0 + UP * 3.8); addb("gm_entry", T, np.array([(0, 1), (1, 1), (1, 0), (0, 1), (1, 0), (0, 0)], float).reshape(2, 3, 2))
for x0, x1, z0, z1, y0, y1, m in ((-117.5, -111.5, -26.5, -12.0, 15.0, 20.8, "gf_navy"), (-117.5, -108.5, -9.5, -2.5, 15.0, 17.9, "bowl_pale"), (-111.0, -106.4, -16.0, -10.5, 15.5, 18.0, "bowl_pale")): prism(m, [(x0, z0), (x1, z0), (x1, z1), (x0, z1)], y0, y1, "bowl_conc"); [addb("bowl_pale", box(A3((x0 + x1) / 2, y1 + .55, z), A3((x1 - x0) * .3, 0, 0), A3(0, 0, .8), UP * .55)) for z in np.arange(z0 + 2, z1 - 1, 3)]; [addb("bowl_rail", beam(A3(*p[:1], y1 + h, p[1]), A3(q[0], y1 + h, q[1]), .06, .06)) for h in (.55, 1.1) for p, q in (((x0, z0), (x1, z0)), ((x1, z0), (x1, z1)), ((x1, z1), (x0, z1)), ((x0, z1), (x0, z0)))]

# ------------------------------------------------------------------------------------------------ the west side: the Cats wall, the hanging striped front, the stair
print("old west side out", {m: K.drop("gmhba", m, lambda c: (c[:, 0] < -98) & (c[:, 2] > -2) & (c[:, 2] < 79.5)) for m in ("beige", "wall", "slats", "strut", "recess", "beam", "fascia")})
cr = Image.open(io.BytesIO(next(K.raw(s["bufferView"]) for s in [K.j["images"][(lambda t: t.get("source", t.get("extensions", {}).get("EXT_texture_webp", {}).get("source")))(K.j["textures"][next(m for m in K.j["materials"] if m["name"] == "beige")["pbrMetallicRoughness"]["baseColorTexture"]["index"]])]]))).convert("RGB")
w_, h_ = cr.size; cr = cr.crop((int(w_ * .222), int(h_ * .228), int(w_ * .4), int(h_ * .528))); q = np.asarray(cr).astype(int); mk = (q[..., 2] - q[..., 0] > 26) | (q.mean(2) > 205); mk = np.maximum.accumulate(mk, 1) & np.maximum.accumulate(mk[:, ::-1], 1)[:, ::-1]                     # the club's badge, off the model's own old wall
K.paint("cats_clad", tex=ribs(64, 32, (210, 204, 190), (186, 180, 167), 16, 2, noise=2), rough=.85); TILE["cats_clad"] = (1.2, 1.2); K.paint("cats_plain", (184, 178, 164), rough=.85); K.paint("cats_band", (52, 66, 98), rough=.7); K.paint("cats_door", (206, 205, 199), rough=.7)
im = Image.new("RGBA", (512, 476), (40, 50, 82, 0)); bd = cr.resize((482, 430), Image.LANCZOS); im.paste(bd, (15, 6), Image.fromarray((mk * 255).astype("u1")).resize(bd.size, Image.LANCZOS)); t_ = Image.new("RGBA", (400, 190), (0, 0, 0, 0)); ImageDraw.Draw(t_).text((200, 95), "CATS", font=ImageFont.truetype("C:/Windows/Fonts/ariblk.ttf", 150), fill=(38, 46, 74, 255), stroke_width=5, stroke_fill=(150, 156, 170, 255), anchor="mm"); t_ = t_.crop(t_.getbbox()).resize((304, 126), Image.LANCZOS); im.paste(t_, (104, 346), t_); K.paint("cats_badge", rough=.7, tex=png(im), cut=True)      # the badge 7.9 m wide, CATS across its foot
CW, CT_, CB = -119.3, 18.0, 4.0; addb("cats_clad", quad(A3(CW, CB, 5.3), A3(CW, CB, 50), A3(CW, CT_, 50), A3(CW, CT_, 5.3))); wallp("cats_clad", [(CW, 50), (-113.4, 50)], CB, CT_); wallp("cats_clad", [(CW, 5.3), (-111.6, 5.3)], CB, CT_); wallp("cats_plain", [(CW + .45, 50), (-113.4, 50)], 0, CB); wallp("cats_plain", [(CW + .45, 5.3), (-111.6, 5.3)], 0, CB); flat("cats_plain", [(CW, 5.3), (CW, 50), (CW + .5, 50), (CW + .5, 5.3)], CB)
zc = 5.3 + 44.7 * .318; addb("cats_badge", quad(A3(CW - .22, 5.9, zc - 4.2), A3(CW - .22, 5.9, zc + 4.2), A3(CW - .22, 13.7, zc + 4.2), A3(CW - .22, 13.7, zc - 4.2)), np.array([(0, 1), (1, 1), (1, 0), (0, 1), (1, 0), (0, 0)], float).reshape(2, 3, 2))
CX = CW + .45; wallp("cats_band", [(CX, 5.3), (CX, 33.0)], 2.95, CB); wallp("cats_band", [(CX, 49.4), (CX, 50)], 2.95, CB); im = Image.new("RGB", (1024, 64), (52, 66, 98)); t_ = Image.new("L", (1400, 120), 0); ImageDraw.Draw(t_).text((700, 60), "PREMIERSHIP  STAND", font=ImageFont.truetype(FONT, 96), fill=255, anchor="mm"); t_ = t_.crop(t_.getbbox()).resize((984, 44), Image.LANCZOS); im.paste((236, 238, 240), (20, 10), t_); K.paint("cats_name", rough=.6, tex=png(im)); addb("cats_name", quad(A3(CX, 2.95, 33.0), A3(CX, 2.95, 49.4), A3(CX, CB, 49.4), A3(CX, CB, 33.0)), np.array([(0, 1), (1, 1), (1, 0), (0, 1), (1, 0), (0, 0)], float).reshape(2, 3, 2))
addb("cats_plain", box(A3(CX - .12, 2.88, 27.65), A3(.2, 0, 0), A3(0, 0, 22.35), UP * .08))                                                      # the thin ledge under the band
wallp("cats_plain", [(CX, 5.3), (CX, 23.1)], -.3, 2.95); wallp("cats_plain", [(CX, 31.5), (CX, 50)], -.3, 2.95); wallp("cats_plain", [(CX, 23.1), (CX + 1.6, 23.1), (CX + 1.6, 31.5), (CX, 31.5)], -.3, 2.95); flat("bowl_soffit", [(CX, 23.1), (CX, 31.5), (CX + 1.6, 31.5), (CX + 1.6, 23.1)], 2.94)
dr = lambda m, z0, z1, h, x=CX, y0=.05: (addb(m, quad(A3(x - .03, y0, z0), A3(x - .03, y0, z1), A3(x - .03, h, z1), A3(x - .03, h, z0))), [addb("nw_edge", beam(p_, q_, .06, .06)) for p_, q_ in ((A3(x - .04, y0, z0), A3(x - .04, h, z0)), (A3(x - .04, h, z0), A3(x - .04, h, z1)), (A3(x - .04, h, z1), A3(x - .04, y0, z1)))])
for z0, z1 in ((5.6, 7.4), (8.6, 9.6), (12.5, 13.7), (13.7, 14.9), (15.9, 17.7), (17.8, 19.6), (19.8, 20.7)): dr("cats_door", z0, z1, 2.15)
dr("bowl_dark", 26.7, 29.8, 2.4, CX + 1.6); dr("nw_glass", 36.0, 38.8, 2.6); dr("nw_glass", 43.2, 44.8, 2.6)
for p, q in (((CW, 5.3), (CW, 50)), ((CW, 50), (-117, 50)), ((CW, 5.3), (-111.7, 5.3))):                    # its parapet, white on top
    p, q = A3(p[0], CT_, p[1]), A3(q[0], CT_, q[1]); d = (q - p) / np.linalg.norm(q - p); s = np.cross(d, UP); s *= np.sign(s @ (C3 + [0, 0, 16] - p)); addb("bowl_white", quad(p, q, q + s * .8, p + s * .8)); addb("cats_clad", quad(p + s * .8, q + s * .8, q + s * .8 - UP * 1.4, p + s * .8 - UP * 1.4))
ed = [RT[13]] + [p for i in range(13, 18) for p in (RV[i], RT[i + 1])]; ed = [tuple(np.array(p) + (C0 - p) * .02) for p in ed]; flat("zinc", [(-118.6, 5.4), (-118.6, 49.9)] + ed[::-1], 16.7)
for p, q in zip(ed, ed[1:]):                                              # the folds' open ends over this roof, shut
    for u, v in zip(np.linspace(0, 1, 5), np.linspace(0, 1, 5)[1:]): a_, b_ = np.array(p) + (np.array(q) - p) * u, np.array(p) + (np.array(q) - p) * v; ha, hb = (min(over(*k), 22) - .3 for k in (a_, b_)); addb("bowl_dark", quad(A3(a_[0], 16.7, a_[1]), A3(b_[0], 16.7, b_[1]), A3(b_[0], hb, b_[1]), A3(a_[0], ha, a_[1])))
for x, z, w, d in ((-114.7, 16.6, 1.1, 2.0), (-114.7, 26.8, 1.1, 2.0), (-114.6, 39.2, 1.2, 1.8)): addb("bowl_pale", box(A3(x, 17.6, z), A3(w, 0, 0), A3(0, 0, d), UP * .9))
flat("bowl_conc", [(-117.5, .4), (-117.5, 5.2), (-111.8, 5.2), (-111.8, .4)], 9.0); wallp("bowl_dark", [(-111.7, .3), (-111.4, 5.3)], 9.0, 20.8); wallp("nw_conc", [(-117.5, .3), (-117.5, 5.3)], 0, 9.0)
# the striped front: blue and white fins hung from the roof's edge, open under it
FL = [(-113.5, 50.2), (-113.3, 54.2), (-112.7, 64.4), (-110.4, 70.4), (-107.2, 75.4)]; yF, yT = 6.3, 19.2; wallp("nw_louvre", FL, yF, yT); flat("zinc", FL + [(-105.0, 78.9)] + [tuple(np.array(RV[i]) + (C0 - RV[i]) * .01) for i in (20, 19, 18, 17)], yT + .02); fq = np.array(FL); fs = np.r_[0, np.cumsum(np.linalg.norm(np.diff(fq, axis=0), axis=1))]; FC = dict(w=(214, 216, 216), g=(156, 164, 172), s=(88, 156, 200), b=(66, 100, 152), n=(36, 44, 68)); [K.paint("fin_" + k_, c_, rough=.6) for k_, c_ in FC.items()]; FIN = "wgnsbwsngwsswgwnsbswgnwsswsws"
for i, u in enumerate(np.arange(.2, fs[-1], .42)):
    p = np.array([np.interp(u, fs, fq[:, k]) for k in (0, 1)]); r = np.array([np.interp(u + .2, fs, fq[:, k]) for k in (0, 1)]) - np.array([np.interp(u - .2, fs, fq[:, k]) for k in (0, 1)]); r /= np.linalg.norm(r); o_ = np.array([-r[1], r[0]]); o_ *= np.sign(o_ @ (p - C0)); c = A3(p[0] + o_[0] * .2, (yF + yT) / 2, p[1] + o_[1] * .2); kf = FIN[i % len(FIN)]; lo_ = yF - (.12, 0, .2, .05, .16)[i % 5]; c[1] = (lo_ + yT) / 2; addb("fin_" + kf, box(c, A3(r[0], 0, r[1]) * (.1 if kf in "ws" else .07), A3(o_[0], 0, o_[1]) * (.24 if kf in "wn" else .16), UP * (yT - lo_) / 2)[:10])      # white, grey, light blue, blue and navy, no two groups alike (same photo)
for i, (z_, kf) in enumerate(zip(np.linspace(.62, 5.05, 12), "wswwngswgnww")): lo_ = (9.5, 8.5, 7.4, 6.8)[min(i, 3)]; addb("fin_" + kf, box(A3(-118.75, (lo_ + 15.2) / 2, z_), A3(0, 0, .09), A3(.2, 0, 0), UP * (15.2 - lo_) / 2))      # the same fins north of the wall, the first three shorter
for y_ in (12.1, 14.6): addb("rf_steel", beam(A3(-118.5, y_, .35), A3(-118.5, y_, 5.3), .08, .08))
inn = [(-110.0, 50.2), (-109.4, 64.0), (-105.6, 70.6), (-103.2, 74.6)]; flat("bowl_soffit", FL + inn[::-1], yF); wallp("bowl_dark", inn, 0, yF); wallp("nw_edge", FL, yF - .35, yF)
wallp("cats_plain", [FL[-1], (-105.0, 78.9), (-100.4, 76.2)], yF, yT); wallp("cats_plain", [(-103.2, 74.6), (-100.4, 76.2)], 0, yT); wallp("cats_plain", [(-100.4, 76.2), (-97.6, 80.6)], 10.0, yT - .3); wallp("bowl_dark", [(-100.4, 76.2), (-97.6, 80.6)], 0, 10.0)
for f_, tops in (((-109.6, 75.6), ((-111.6, 67.6), (-107.6, 74.8))), ((-113.0, 64.0), ((-113.1, 58.5), (-112.0, 66.4)))): [addb("nw_edge", beam(A3(f_[0], 0, f_[1]), A3(x, yF - .2, z), .45, .45)) for x, z in tops]
# the stair up to the landing by the Cats wall's end
x0, x1, zt, yL = -116.9, -113.5, 54.2, 6.0; flat("bowl_aisle", [(x0, 50), (x1, 50), (x1, zt), (x0, zt)], yL); n = 35; run = 11.0 / n; prof = [(zt, yL)]
for i in range(n): prof += [(zt + run * i, yL - yL / n * (i + 1)), (zt + run * (i + 1), yL - yL / n * (i + 1))]
addb("bowl_aisle", np.concatenate([quad(A3(x0, a[1], a[0]), A3(x1, a[1], a[0]), A3(x1, b[1], b[0]), A3(x0, b[1], b[0])) for a, b in zip(prof, prof[1:])]))
for x in (x0, x1):
    poly3("cats_plain", [A3(x, 0, 50), A3(x, 0, zt + 11.2), A3(x, .9, zt + 11.2), A3(x, yL + .3, zt), A3(x, yL + .3, 50)]); rail([A3(x, yL + .3, 50), A3(x, yL + .3, zt), A3(x, .9, zt + 11.2)], .8, 1.8, 1)
rail([A3((x0 + x1) / 2, yL, zt), A3((x0 + x1) / 2, 0, zt + 11.0)], .95, 2.2, 0); addb("bowl_dark", quad(A3(-116.2, yL, 50.06), A3(-114.4, yL, 50.06), A3(-114.4, yL + 2.3, 50.06), A3(-116.2, yL + 2.3, 50.06)))
# the south balcony's old columns go (polish_h builds them where the photo has them)
pf = K.find("gmhba", "fascia")[0]; Yq = pf.V[:, :, 1]; tall = pf.keep & (np.ptp(Yq, axis=1) > 8) & (pf.V[:, :, 2].mean(1) > 80); cc_ = pf.V[tall].mean(1)[:, [0, 2]]; pf.keep &= ~tall
# what is left of the old walls and beams ends under the new roof
def duck(V): V = V.copy(); h = np.array([over(x, z) for x, z in V[:, [0, 2]]]) - .55; V[:, 1] = np.where((V[:, 1] > h) & (V[:, 1] > 13.0), np.maximum(h, 13.0), V[:, 1]); return V
for m in ("beam", "recess", "strut", "fascia", "wall", "slats"): K.bend("gmhba", m, lambda V: np.where((V[:, 2:] > 70) & (V[:, :1] < 20), duck(V) if len(V) else V, V))
# the low building with the folded roof beside gate 1 (plan: aerial; heights: the January 2025 photo of gate 1): it lay flat on the traced ground
NODE = "outside"; K.paint("sc_roof", tex=ribs(64, 64, (178, 188, 196), (158, 168, 177), 8, 2), rough=.6); K.paint("sc_edge", (62, 72, 84), rough=.7); K.paint("sc_poly", tex=ribs(128, 64, (156, 168, 174), (138, 150, 157), 64, 2), rough=.5); K.paint("sc_white", (206, 210, 210), rough=.7)
def folded(P, S, y_):
    """A roof folded across: P = the four corners (front left, front right, back right, back left), S = [(share of the length, height)], walls under it."""
    P = np.array(P, float); L = lambda t, o=0.: (P[0] + (P[3] - P[0]) * t, P[1] + (P[2] - P[1]) * t); ln = np.linalg.norm(P[3] - P[0]); wd = np.linalg.norm(P[1] - P[0])
    for (t0, a), (t1, b) in zip(S, S[1:]):
        (p, q), (r, s) = L(t0), L(t1); Q = [A3(p[0], a, p[1]), A3(q[0], a, q[1]), A3(s[0], b, s[1]), A3(r[0], b, r[1])]; uv = np.array([(0, 0), (0, wd), (3.7, wd), (3.7, 0)]) / 3
        addb("sc_roof", quad(*Q), uv[[0, 1, 2, 0, 2, 3]].reshape(2, 3, 2)); addb("sc_edge", quad(*[v - UP * .3 for v in Q]))
        for u, v in ((Q[0], Q[3]), (Q[1], Q[2])): addb("sc_edge", quad(u - UP * .32, v - UP * .32, v + UP * .03, u + UP * .03))
        for k, (u, v) in enumerate(((Q[0], Q[3]), (Q[1], Q[2]))):                    # the side walls, .7 m in, up to the fold
            i_ = (Q[1] - Q[0]) / wd * (.7 if k == 0 else -.7) * [1, 0, 1]; u, v = u + i_, v + i_
            if t0 > .001: addb("sc_poly", quad(u * [1, 0, 1] + UP * 4.9, v * [1, 0, 1] + UP * 4.9, v - UP * .3, u - UP * .3), np.array([(0, 1), (2.8, 1), (2.8, 0), (0, 0)])[[0, 1, 2, 0, 2, 3]].reshape(2, 3, 2))
    for e_ in (0, -1): (p, q), y = L(S[e_][0]), S[e_][1]; addb("sc_edge", quad(A3(p[0], y - .32, p[1]), A3(q[0], y - .32, q[1]), A3(q[0], y + .03, q[1]), A3(p[0], y + .03, p[1])))
    t0 = S[1][0] * .62; c = [L(t0)[0] + (L(t0)[1] - L(t0)[0]) * .7 / wd, L(t0)[1] - (L(t0)[1] - L(t0)[0]) * .7 / wd, L(1 - .012)[1] - (P[2] - P[3]) * .7 / wd, L(1 - .012)[0] + (P[2] - P[3]) * .7 / wd]; c = [tuple(v) for v in c]
    wallp("gf_brick", c + [c[0]], -.4, 4.9); wallp("sc_poly", [c[0], c[1]], 4.9, y_, uv=[(0, 1), (8, 1), (8, 0), (0, 0)]); wallp("sc_poly", [c[2], c[3]], 4.9, y_, uv=[(0, 1), (8, 1), (8, 0), (0, 0)]); return c
S_ = [(0, 6.8)]; [S_.extend([((3.3 + 7.35 * k) / 46.5, 5.95), ((7.0 + 7.35 * k) / 46.5, 7.4)]) for k in range(6)]; S_ += [(1, 6.2)]
c = folded([(68.9, -132.6), (90.4, -125.4), (104.2, -170.3), (85.2, -181.2)], S_, 6.0); a, b = A3(c[1][0], 0, c[1][1]), A3(c[2][0], 0, c[2][1]); u = (b - a) / np.linalg.norm(b - a); o = np.cross(u, UP); o *= np.sign(o @ A3(1, 0, .2)); W_ = [a + u * s for s in (4.8, 38.0)]
addb("gf_glass", quad(W_[0] + o * .06 + UP * 2.4, W_[1] + o * .06 + UP * 2.4, W_[1] + o * .06 + UP * 5.1, W_[0] + o * .06 + UP * 5.1), np.array([(0, 1), (0, 1), (0, 0), (0, 0)])[[0, 1, 2, 0, 2, 3]].reshape(2, 3, 2) + .3)
wallp("sc_white", [tuple((v + o * .05)[[0, 2]]) for v in W_], -.4, 2.35)
for y, h in ((2.4, .08), (3.0, .05), (4.4, .16), (5.1, .08)): addb("sc_white", beam(W_[0] + o * .1 + UP * y, W_[1] + o * .1 + UP * y, .1, h * 2))
for s in np.arange(4.8, 38.1, 2.76): addb("sc_white", beam(a + u * s + o * .1 + UP * 2.4, a + u * s + o * .1 + UP * 5.1, .1, .12))
for s in (1.3, 4.7): addb("sc_white", beam(a + u * s + o * .1 + UP * 1.7, a + u * s + o * .1 + UP * 4.4, .14, .14))
addb("gf_glass", quad(*[a + u * s + o * .06 + UP * y for s, y in ((1.3, 1.7), (4.7, 1.7), (4.7, 4.4), (1.3, 4.4))]), np.array([(0, 1), (1, 1), (1, 0), (0, 0)])[[0, 1, 2, 0, 2, 3]].reshape(2, 3, 2))
w = [(97.3, -142.9), (101.2, -141.5), (117.6, -163.3), (109.2, -170), (105.4, -168.6)]; prism("gf_brick", w, -.4, 4.6, "sc_edge"); e2 = [(96.8, -142.7), (101.3, -140.9), (118.4, -163.4), (109.2, -170.8), (105, -169)]; r2 = [(101.0, -147.2), (108.8, -162.6)]; E2 = [A3(x, 4.7, z) for x, z in e2]; R2 = [A3(x, 6.6, z) for x, z in r2]
for q in ([E2[0], E2[1], R2[0]], [E2[1], E2[2], R2[1], R2[0]], [E2[2], E2[3], R2[1]], [E2[3], E2[4], R2[1]], [E2[4], E2[0], R2[0], R2[1]]): V = np.concatenate([quad(*q)]) if len(q) == 4 else np.array([q]); addb("sc_roof", V, np.stack([V @ A3(.86, 0, -.51), V @ A3(.51, 0, .86)], -1) / 3)
for p, q in zip(E2, E2[1:] + E2[:1]): addb("sc_edge", quad(p - UP * .3, q - UP * .3, q + UP * .02, p + UP * .02))

# ------------------------------------------------------------------------------------------------ the south stand's balcony (the drone photo of March 2024: every edge measured in it, a = degrees from south toward east round (-9, 11))
NODE = "works"; C3b = np.array([-9., 11.]); bp = lambda a, r, y: A3(C3b[0] + r * np.sin(np.radians(a)), y, C3b[1] + r * np.cos(np.radians(a)))
aof = lambda c: np.degrees(np.arctan2(c[:, 0] - C3b[0], c[:, 2] - C3b[1])); rof = lambda c: np.hypot(c[:, 0] - C3b[0], c[:, 2] - C3b[1])
old = lambda c: (aof(c) > -54.6) & (aof(c) < 11) & (rof(c) > 110.8)
print("old balcony out", {m: K.drop("gmhba", m, old) for m in ("fascia", "navy", "aglass", "deckg", "soffit", "recess", "beam", "roofd", "wall")}, K.drop("gmhba", "wall", lambda c: (aof(c) > 3) & (aof(c) < 22) & (rof(c) > 118)))
_f = np.array([(-54, 115.6), (-49.3, 118.1), (-45.5, 119.8), (-42, 121.2), (-38.5, 122.45), (-35.2, 123.5), (-31.8, 124.4), (-28.3, 125.2), (-24.7, 125.9), (-21.8, 126.5), (-18.7, 126.9), (-14.4, 127.2), (-11.7, 127.1), (-8.6, 126.9), (-5.2, 126.7), (-1.1, 126.5), (2.6, 126.1), (5.7, 125.8), (9.4, 124.8), (13.9, 124.0)])
_w = np.array([(-56, 112.8), (-52, 112.9), (-48, 113.8), (-44, 115.7), (-40, 117.3), (-36, 118.8), (-32, 120), (-28, 121), (-24, 121.8), (-20, 122.4), (-16, 122.6), (-12, 121.2), (-8, 121.1), (-4, 120.6), (0, 119.8), (4, 119.1), (8.3, 118)])
FR = lambda a: np.interp(a, *_f.T); WR_ = lambda a: np.interp(a, *_w.T); A0, A1, AW, AE = -53.9, -28., 8.3, 13.9; DK, TPF, LOW = 11.15, 11.45, 5.3
K.paint("bal_wall", tex=ribs(64, 64, (178, 160, 151), (158, 141, 133), 8, 1), rough=.85); TILE["bal_wall"] = (2, 2); K.paint("bal_deck", (46, 46, 51), rough=.95); K.paint("bal_post", (150, 132, 122), rough=.8)
# the front's panels, row by row from the top: where each tone starts, along the photo's own picture columns (P pale mushroom, M darker, G grey, K black, w a thin white line on black)
PX = np.array([(744, -53.8), (850, -49.3), (950, -45.5), (1050, -42), (1150, -38.5), (1250, -35.2), (1350, -31.8), (1450, -28.3), (1550, -24.7), (1630, -21.8), (1705, -18.7), (1800, -14.4), (1850, -11.7), (1900, -8.6), (1950, -5.2), (2000, -1.1), (2033, 2.6), (2053, 5.7), (2063, 9.4), (2075, 14)])
ROWS = ["744P 1265K 1550M 1595P 1640K 1650P 1705K", "744P 1090G 1190K 1340M 1412K 1460G 1545K 1580P 1640K 1660M 1685K 1730w 1770K", "744P 1215G 1300K 1390P 1460K 1645M 1690K 1700w 1742K 1830w 1857K", "744P 800K 862P 1050K 1122P 1190K 1650P 1700K",
        "744P", "744P 1240K 1315M 1412K 1460G 1510K 1555P 1720K", "744P 925G 1000P 1060G 1115P 1290K 1412G 1460K 1650P 1690K 1755w 1825K", "744P 1215M 1290K 1495G 1542K 1665P 1712K 1865w 1905K", "744P 870K 960P 1265K"]
YR = [11.45, 10.8, 10.15, 9.5, 8.9, 8.3, 7.55, 6.8, 6.05, 5.3]; TONE = {"P": (208, 192, 186), "M": (170, 151, 146), "G": (126, 119, 121), "K": (33, 33, 38)}
for nm, a0, a1 in (("bal_west", A0, A1), ("bal_east", A1, AE)):
    im = np.zeros((144, 1024, 3)); aa = np.linspace(a0, a1, 1024); px = np.interp(aa, PX[:, 1], PX[:, 0])
    for i, r in enumerate(ROWS):
        st = [(int(q[:-1]), q[-1]) for q in r.split()]; k = np.searchsorted([s for s, _ in st], px, side="right") - 1
        for j, (_, t) in enumerate(st):
            m = k == j; im[i * 16:(i + 1) * 16, m] = TONE["K" if t == "w" else t]
            if t == "w": im[i * 16 + 6:i * 16 + 9, m] = (222, 222, 224)
        im[i * 16] *= .82
    K.paint(nm, tex=png(Image.fromarray(np.clip(im + np.random.RandomState(8).randn(144, 1024, 1) * 1.5, 0, 255).astype("u1"))), rough=.6)
SEC = [(0, YR[0], 0), (0, YR[4], 4 / 9), (.6, YR[5], 5 / 9), (0, YR[9], 1)]                       # the front's section: out from its line, height, where in the picture; the pale ledge lies on the lower band
def ring(a0, a1): return np.linspace(a0, a1, int(np.ceil((a1 - a0) / 1.3)) + 1)
for nm, a0, a1 in (("bal_west", A0, A1), ("bal_east", A1, AE)):
    aa = ring(a0, a1); P = np.array([[bp(a, FR(a) + o, y) for o, y, _ in SEC] for a in aa]); T, U = [], []
    for i in range(len(aa) - 1):
        for j in range(3): c = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]; T.append(quad(*[P[q] for q in c])); g = np.array([((aa[k] - a0) / (a1 - a0) * .998 + .001, SEC[l][2]) for k, l in c]); U.append(g[[0, 1, 2, 0, 2, 3]].reshape(2, 3, 2))
    addb(nm, np.concatenate(T), np.concatenate(U))
aa = ring(A0, AE); inn = np.array([WR_(a) if a <= AW else min(FR(a) - 2.2, WR_(AW) + (a - AW) * 4) for a in aa]); arc = lambda R, y: [bp(a, r, y) for a, r in zip(aa, R)]
def web(m, P, Q): addb(m, np.concatenate([quad(P[i], P[i + 1], Q[i + 1], Q[i]) for i in range(len(P) - 1)]))
F_ = np.array([FR(a) for a in aa]); web("bal_deck", arc(F_ - .25, DK), arc(inn, DK)); web("bowl_soffit", arc(F_, LOW), arc(inn, LOW)); web("bowl_white", arc(F_, TPF), arc(F_ - .25, TPF)); web("bowl_dark", arc(F_ - .25, TPF), arc(F_ - .25, DK))
e_ = [i for i, a in enumerate(aa) if a > AW - .01]; web("bal_wall", [arc(inn, DK)[i] for i in e_], [arc(inn, LOW)[i] for i in e_])
for a, r in ((A0, WR_(A0)), (AE, inn[-1])): addb("bal_wall", quad(bp(a, r, DK), bp(a, FR(a), DK), bp(a, FR(a), LOW), bp(a, r, LOW)))
rail([bp(a, inn[i] + .15, DK) for i, a in enumerate(aa) if a > AW - .01] + [bp(AE, FR(AE) - .3, DK)], 1.05, 2.2, 1); rail([bp(a, FR(a) - .4, DK) for a in aa], 1.05, 3.4, 0, m="bowl_dark")
wa = ring(A0, AW); roofy = lambda p: min(over(p[0], p[2]), 21.6) - .08; tp = [bp(a, WR_(a), roofy(bp(a, WR_(a) + .1, 0))) for a in np.arange(A0, AW, .65)]; bt = [bp(a, WR_(a), DK) for a in np.arange(A0, AW, .65)]; web("bal_wall", tp, bt)
web("bowl_glass", [bp(a, WR_(a), LOW) for a in wa], [bp(a, WR_(a), .0) for a in wa]); [addb("bowl_pale", box(bp(a, WR_(a) + .06, LOW / 2), (bp(a + .5, WR_(a), 0) - bp(a, WR_(a), 0)) * .55, UP * LOW / 2, (bp(a, 1, 0) - bp(a, 0, 0)) * .12)) for a in np.arange(A0 + 1, AW, 2.6)]
for a, y0, y1 in ((AW, 0, LOW), (AW, DK, 19.6)): addb("bal_wall" if y0 else "bowl_pale", quad(bp(a, WR_(a), y0), bp(a, WR_(a) - 4, y0), bp(a, WR_(a) - 4, y1), bp(a, WR_(a), y1)))
for i in range(12):
    a = -47.3 + 5.12 * i; q = bp(a, FR(a) - 2.9, 0)
    if a < 5: addb("bal_post", tube(q + UP * DK, q + UP * (min(over(q[0], q[2]), 21.8) - .1), .3, .3, 10))
    q = bp(a, FR(a) - .75, 0); addb("bowl_dark", box(q + UP * LOW / 2, A3(.3, 0, 0), A3(0, 0, .3), UP * LOW / 2))
for a, r0, r1, k in ((-37.6, 119.3, 121.6, 5), (-36, 120.3, 121.6, 3), (-34.3, 120.6, 121.6, 2), (-32.4, 120.7, 122.9, 4), (-30.9, 121, 123.1, 4), (-29.2, 121.6, 123, 2), (-13.8, 123.3, 124.9, 3), (-12.2, 122.3, 125, 5), (-10.5, 124, 125, 2), (-8.6, 122.8, 124.9, 3), (-5.4, 121.9, 125.6, 6), (3.2, 120.9, 124.3, 5)):
    for r in np.linspace(r0, r1, k): u = bp(a, 1, 0) - bp(a, 0, 0); addb("nw_glass", box(bp(a, r, DK + .1), u * .22, UP * .1, np.cross(u, UP) * .32)[:10])       # rooflights, lit from below at night
pit = [(-21.2, WR_(-21.2) + .3), (-21.2, FR(-21.2) - 1.7), (-15.6, FR(-15.6) - 1.7), (-15.6, WR_(-15.6) + .3)]                                                               # the plant enclosure between two columns
for (a, r), (b, s) in zip(pit, pit[1:]):
    p, q = bp(a, r, DK), bp(b, s, DK); o = np.cross(q - p, UP); o *= .2 / np.linalg.norm(o); o *= np.sign(o @ (bp(-18.4, 124, DK) - p)); addb("bal_wall", quad(p, q, q + UP * 1.35, p + UP * 1.35)); addb("bal_wall", quad(p + o, q + o, q + o + UP * 1.35, p + o + UP * 1.35)); addb("bal_wall", quad(p + UP * 1.35, q + UP * 1.35, q + o + UP * 1.35, p + o + UP * 1.35))
for a, w, h in ((-19.9, .9, 1.5), (-18.1, 1.2, 1.7), (-16.7, .7, 1.1)): u = bp(a, 1, 0) - bp(a, 0, 0); addb("bowl_step", box(bp(a, (WR_(a) + FR(a)) / 2 - .7, DK + h / 2), u * .75, UP * h / 2, np.cross(u, UP) * w))

# --- the stair from the forecourt up to the first level at the balcony's east end, its landing, and the red gate at its foot
sf, st_, LY = A3(9.2, 0, 137.6), A3(17.8, 0, 134.7), 5.0; d_ = (st_ - sf) / np.linalg.norm(st_ - sf); v_ = np.cross(d_, UP); v_ *= np.sign(v_[2]); run = float(np.linalg.norm(st_ - sf)); hw = 2.0; n = 28; SP = lambda t, w, y: sf + d_ * t + v_ * w + UP * y; pr_ = [(0, 0.)]
for i in range(n): pr_ += [(run * i / n, LY * (i + 1) / n), (run * (i + 1) / n, LY * (i + 1) / n)]
addb("bowl_step", np.concatenate([quad(SP(a, -hw, y), SP(a, hw, y), SP(b, hw, z), SP(b, -hw, z)) for (a, y), (b, z) in zip(pr_, pr_[1:])])); addb("bowl_soffit", quad(SP(.6, -hw, 0), SP(.6, hw, 0), SP(run, hw, LY - .35), SP(run, -hw, LY - .35)))
for k in (-1, 1): addb("bowl_conc", quad(SP(0, k * hw, 0), SP(run, k * hw, LY), SP(run, k * hw, LY - .35), SP(.6, k * hw, 0))); rail([SP(0, k * (hw - .08), .05), SP(run, k * (hw - .08), LY + .05)], 1.05, 1.8, 1)
rail([SP(0, 0, .05), SP(run, 0, LY + .05)], .95, 1.8, 0)
addb("bowl_floor", quad(SP(run, -hw - .6, LY), SP(run, hw, LY), SP(run + 3.6, hw, LY), SP(run + 3.6, -hw - .6, LY))); addb("bowl_soffit", quad(SP(run, -hw - .6, LY - .35), SP(run, hw, LY - .35), SP(run + 3.6, hw, LY - .35), SP(run + 3.6, -hw - .6, LY - .35)))
for a, b in (((run, hw), (run + 3.6, hw)), ((run + 3.6, hw), (run + 3.6, -hw - .6)), ((run, -hw), (run, -hw - .6))): addb("bowl_conc", quad(SP(*a, LY), SP(*b, LY), SP(*b, LY - .35), SP(*a, LY - .35)))
rail([SP(run, hw - .1, LY), SP(run + 3.5, hw - .1, LY), SP(run + 3.5, -hw + .6, LY)], 1.05, 1.8, 1)
for w in (-1.5, 1.6): q = SP(run + 1.9, w, 0); addb("bowl_dark", box(q + UP * (LY - .35) / 2, A3(.22, 0, 0), A3(0, 0, .22), UP * (LY - .35) / 2))
K.paint("gate_red", (196, 44, 34), rough=.55)
for k in (-1, 1): addb("gate_red", box(SP(-2.6, k * (hw + .25), 1.5), d_ * 2.3, UP * 1.5, v_ * .14))
addb("gate_red", box(SP(-2.6, 0, 3.05), d_ * 2.4, UP * .16, v_ * (hw + .45))); addb("bowl_white", box(SP(-5.02, 0, 3.05), d_ * .03, UP * .06, v_ * (hw + .4))); [addb("bowl_white", box(SP(-4.93, k * (hw + .25), 1.5), d_ * .03, UP * 1.5, v_ * .05)) for k in (-1, 1)]

# ------------------------------------------------------------------------------------------------ Moorabool Street along the stand
# Kerbs, lanes and markings read off today's aerial along the street's own line (s metres south, n metres east of ST0), kerbs and pines as in the street photo of 2024.
# The road lies on the ground's real land (terrain.bin), which land_level.py leaves as it is on this side.
NODE = "street"; ST0, STA = np.array([82., 40.]), np.radians(18.5); STD, STE = np.array([-np.sin(STA), np.cos(STA)]), np.array([np.cos(STA), np.sin(STA)])
_b = open(os.path.join(HERE, "..", "..", "..", "assets", "grounds", "gmhba", "terrain.bin"), "rb").read(); _h = np.frombuffer(_b[:32], "<f4"); _n = int(_h[2]); _F = np.frombuffer(_b[32:32 + 2 * _n * _n], "<i2").reshape(_n, _n) / 100.
def land_at(x, z):
    i, j = (x + 7.57 + _h[0]) / _h[1], (_h[0] - (z - 12.33)) / _h[1]; a, b = int(i), int(j); u, v = i - a, j - b
    return float(_F[b, a] * (1 - u) * (1 - v) + _F[b, a + 1] * u * (1 - v) + _F[b + 1, a] * (1 - u) * v + _F[b + 1, a + 1] * u * v) - .03
def ST(s, n, y): p = ST0 + STD * s + STE * n; return A3(p[0], land_at(*p) + y, p[1])
pl = lambda *q: (lambda s: float(np.interp(s, [a for a, _ in q], [b for _, b in q])))
sD = pl((-150, -.8), (-70, -2.2), (50, -5.2), (85, -6.3), (120, -7.3), (150, -7.7), (190, -8.8), (220, -9.5), (250, -10.3)); sW = lambda s: sD(s) - 2.7
sE = pl((-150, 17.6), (-112, 17.3), (-80, 16.4), (-50, 16.3), (-20, 14.6), (10, 14.2), (45, 13.5), (75, 12.9), (100, 12.9), (120, 12.2), (135, 11.5), (160, 11), (200, 10.4), (240, 8.6), (250, 8.2))
sCL = pl((-38, 3.3), (0, 2.4), (35, 1.4), (80, .1), (100, -.1), (125, -.6), (160, -1.5), (200, -2.4), (250, -3.6)); sCR = pl((-86, 6.9), (-60, 6.5), (-20, 5.7), (10, 4.8), (35, 4.2), (80, 2.6), (100, 2.4), (125, 1.7), (160, 1.3), (180, .6), (200, .1), (240, -3.2), (250, -3.5))
sB = pl((-90, 13), (-60, 12.3), (0, 10.3), (80, 8.6), (120, 7.6), (160, 6.8), (200, 5.5), (250, 4.8)); GAPS = [(-110, -91), (13.5, 29.5), (137, 159)]; gap = lambda s: any(a <= s <= b for a, b in GAPS)
_r = np.random.RandomState(4); _a = np.ones((256, 256, 3)) * (92, 96, 102) + _r.randn(256, 256, 1) * 7 + np.repeat(np.repeat(_r.randn(16, 16, 1) * 3, 16, 0), 16, 1); K.paint("st_road", tex=png(Image.fromarray(np.clip(_a, 0, 255).astype("u1"))), rough=.95); TILE["st_road"] = (5, 5)
K.paint("st_path", tex=png(Image.fromarray(np.clip(_a + 34, 0, 255).astype("u1"))), rough=.95); TILE["st_path"] = (5, 5); K.paint("st_kerb", (186, 184, 176), rough=.9); K.paint("st_line", (232, 234, 234), rough=.8); K.paint("st_brick", (158, 84, 68), rough=.9)
grid = lambda m, s0, s1, f, k, ds=4.0: [addb(m, np.concatenate([quad(ST(a, *f(a)[i]), ST(b, *f(b)[i]), ST(b, *f(b)[i + 1]), ST(a, *f(a)[i + 1])) for i in range(k)])) for a, b in (lambda q: zip(q, q[1:]))(np.linspace(s0, s1, max(2, int(round((s1 - s0) / ds)) + 1)))]
RY = .07; cuts = [-150] + [v for g in GAPS for v in g] + [250]
for a, b in zip(cuts, cuts[1:]):
    j = gap((a + b) / 2); grid("st_road", a, b, lambda s: [(sW(s) + (sE(s) - sW(s)) * u, RY if u < 1 or not j else .05) for u in np.linspace(0, 1, 7)], 6)
    if not j:                                                            # the east kerb and footpath stop at the side streets
        grid("st_kerb", a, b, lambda s: [(sE(s), RY - .02), (sE(s), RY + .13), (sE(s) + .3, RY + .14)], 2); grid("st_path", a, b, lambda s: [(sE(s) + .3, RY + .13), (sE(s) + 2, RY + .1), (sE(s) + 3.8, .0)], 2)
grid("st_kerb", -150, 250, lambda s: [(sW(s), RY - .02), (sW(s), RY + .13), (sW(s) - .3, RY + .14)], 2)
sP = pl((-96, -7.5), (-60, -9.4), (-40, -12.6), (-15, -14.4), (104, -14.4)); grid("st_path", -96, 104, lambda s: [(sW(s) - .3 + (sP(s) - sW(s) + .3) * u, RY + .13 - .05 * u) for u in (0, .33, .66, 1)], 3)
for a, b in ((-150, -96), (104, 250)): grid("st_path", a, b, lambda s: [(sW(s) - .3, RY + .13), (sW(s) - 2, RY + .1), (sW(s) - 3.6, .0)], 2)
def mark(f, s0, s1, w=.13, on=None, off=0.0):
    """A painted line n = f(s), whole or in dashes (on, off)."""
    q = [(s0, s1)] if on is None else [(v, min(v + on, s1)) for v in np.arange(s0, s1 - on * .5, on + off)]
    for a, b in q: grid("st_line", a, b, lambda s: [(f(s) - w / 2, RY + .02), (f(s) + w / 2, RY + .02)], 1, 4.0)
mark(lambda s: (sD(s) + sCL(max(s, -38))) / 2 + .3, -84, 250, .13, 3, 9); mark(lambda s: (sCR(s) + sB(s)) / 2, -84, 250, .13, 3, 9)
for s in np.arange(-88, 249, 3.8):                                        # the row of low pale kerb blocks beside the bike lane
    c, u = ST(s + 1, sD(s + 1), RY + .06), ST(s + 1.9, sD(s + 1.9), RY) - ST(s + .1, sD(s + .1), RY); w = np.cross(UP, u); w *= .16 / np.linalg.norm(w); addb("st_kerb", box(c, u / 2, UP * .07, w)[:10])
for a, b in ((-86, 14.5), (28.7, 137), (159, 250)): mark(sB, max(a, -90), b); mark(sCR, a, b)
for a, b in ((-38, 14.5), (28.7, 141.5), (159, 250)): mark(sCL, a, b)
for s in list(np.arange(-34, 12, 5.8)) + list(np.arange(62, 136, 5.8)): addb("st_line", quad(ST(s, sCR(s), RY + .02), ST(s + 2.6, sCL(s + 2.6), RY + .02), ST(s + 2.9, sCL(s + 2.9), RY + .02), ST(s + .3, sCR(s + .3), RY + .02)))
for s, a, b in ((14.8, 5, 12.6), (28.7, 4.6, 13.4), (142, 1.8, 10.6), (156.2, 1.5, 10.2), (-87, .8, 6.7)): grid("st_line", s, s + .35, lambda v: [(n, RY + .02) for n in np.linspace(a, b, 4)], 3)
for w_, s, n0, n1, h_ in (("KEEP", 150.8, 3.0, 5.8, 2.2), ("CLEAR", 147.2, 2.8, 6.2, 2.2), ("KEEP", 23.6, 6.4, 9.0, 2.0), ("CLEAR", 20.0, 6.0, 9.4, 2.0)):   # read by the drivers going south
    im = Image.new("RGBA", (256, 128), (232, 234, 234, 0)); f_ = ImageFont.truetype(FONT, 78 if len(w_) == 5 else 92); ImageDraw.Draw(im).text((128, 64), w_, font=f_, fill=(232, 234, 234, 255), anchor="mm"); nm = "st_" + w_.lower()
    if nm not in TILE: K.paint(nm, tex=png(im), cut=True, rough=.8); TILE[nm] = (1, 1)
    addb(nm, quad(ST(s, n1, RY + .025), ST(s, n0, RY + .025), ST(s + h_, n0, RY + .025), ST(s + h_, n1, RY + .025)), np.array([(0, 1), (1, 1), (1, 0), (0, 1), (1, 0), (0, 0)], float).reshape(2, 3, 2))
for s0, s1, n0, n1 in ((191, 196.6, -2.0, .1), (197.6, 202.2, -2.4, -.1)):                                                              # the two small islands with red paving
    P_ = [ST(s0, (n0 + n1) / 2 + .7, 0), ST(s0 + 2, n1, 0), ST(s1, n1, 0), ST(s1, n0, 0), ST(s0 + 2, n0, 0), ST(s0, (n0 + n1) / 2 - .1, 0)] ; c_ = sum(P_) / 6
    for a, b in zip(P_, P_[1:] + P_[:1]): addb("st_kerb", quad(a + UP * (RY - .02), b + UP * (RY - .02), b + UP * (RY + .14), a + UP * (RY + .14))); addb("st_kerb", quad(a + UP * (RY + .14), b + UP * (RY + .14), b + (c_ - b) * .16 + UP * (RY + .14), a + (c_ - a) * .16 + UP * (RY + .14))); addb("st_brick", np.array([[a + (c_ - a) * .16 + UP * (RY + .14), b + (c_ - b) * .16 + UP * (RY + .14), c_ + UP * (RY + .15)]]))
K.paint("st_pine", (58, 78, 50), rough=.95); K.paint("st_trunk", (92, 80, 70), rough=.95)
def pine(x, z, h, seed):
    """A Norfolk Island pine: flat star-shaped tiers of upturned branches round a straight trunk, a narrow cone."""
    r = np.random.RandomState(seed); o = A3(x, land_at(x, z), z); addb("st_trunk", tube(o - UP * .2, o + UP * h * .97, .17, .03, 6)); y = .2 * h; T = []
    while y < h - .3:
        f = (h - y) / (h * .8); R_ = (.175 * h) * (f ** .65) * r.uniform(.86, 1.05) + .15; k = 7 if f > .3 else 6; a0 = r.uniform(0, 6.3)
        for i in range(k):
            a = a0 + 2 * np.pi * i / k + r.uniform(-.14, .14); d = A3(np.cos(a), 0, np.sin(a)); w = np.cross(d, UP) * (.1 + .13 * R_); q = o + UP * (y + r.uniform(-.12, .12)); L_ = R_ * r.uniform(.85, 1.08); m = q + d * L_ * .5 - UP * .02 * L_; e = q + d * L_ + UP * .16 * L_; g = .24 + .07 * R_
            for a_, b_ in ((q, m), (m, e)):
                wa, wb = (w * .5, w) if a_ is q else (w, w * .15); ga, gb = (g * .6, g) if a_ is q else (g, g * .2)
                for u, v in (((-wa, -wb), (UP * ga, UP * gb)), ((UP * ga, UP * gb), (wa, wb)), ((wa, wb), (-wa, -wb))): T += [quad(a_ + u[0], b_ + u[1], b_ + v[1], a_ + v[0])]
        y += .42 + .62 * f * h / 13
    addb("st_pine", np.concatenate(T))
for i, (x, z, h) in enumerate(((58.7, 80.8, 14.1), (63.7, 67.9, 10.8), (69.4, 50.8, 15.1), (76.6, 32, 13.9), (82.9, 16.4, 10.3), (86.6, 3.6, 15.2))): pine(x, z, h, 20 + i)      # where the aerial has them; heights off the photo

# ------------------------------------------------------------------------------------------------ the forecourt of gate 1 (Populous' photo from the street, camera fitted on the folds and the gate's frame, eye 4.6 m up; places off the aerial)
NODE = "outside"; K.paint("gate_rust", (124, 70, 46), rough=.9); K.paint("gate_wall", (176, 173, 166), rough=.9); K.paint("gate_soil", (104, 86, 66), rough=1.); K.paint("gate_tuft", (118, 130, 66), rough=.95); K.paint("gate_rock", (140, 116, 92), rough=.95); K.paint("palm_trunk", tex=ribs(32, 64, (124, 102, 78), (78, 62, 48), 16, 6, 1, 12), rough=.95); TILE["palm_trunk"] = (1.2, 1.1); K.paint("gate_table", (206, 170, 40), rough=.6)
gr = np.random.RandomState(8); im = Image.new("RGBA", (128, 256), (78, 98, 44, 0)); d_ = ImageDraw.Draw(im); d_.line([(64, 0), (64, 256)], fill=(120, 128, 66, 255), width=5)
for y_ in range(4, 256, 7):
    for e_ in (0, 128): g_ = int(gr.uniform(-14, 18)); L_ = 60 * min(1, (y_ + 24) / 90) * min(1, (276 - y_) / 60); d_.line([(64, min(y_ + 26, 255)), (64 + np.sign(e_ - 1) * L_, y_)], fill=(78 + g_, 100 + g_, 44 + g_ // 2, 255), width=5)
K.paint("palm_leaf", tex=png(im), cut=True, rough=.8)
def palm(x, z, h, seed):
    """A Canary Island date palm: a thick trunk, old leaf stubs under the crown, sixty arching fronds."""
    r = np.random.RandomState(seed); o = A3(x, land_at(x, z) - .1, z); top = o + UP * h; addb("palm_trunk", tube(o, top, .5, .42, 12)); addb("palm_trunk", tube(top - UP * .7, top + UP * .5, .46, .8, 12)); T, UV_ = [], []
    for i in range(64):
        a = i * 2.39996 + r.uniform(-.1, .1); e0 = np.radians(82 - 88 * (i / 64) ** .9 + r.uniform(-5, 5)); d = A3(np.cos(a), 0, np.sin(a)); w = np.cross(d, UP); p = top + UP * .45 + d * .3; L_ = r.uniform(3.9, 4.7); q, el = [p], e0
        for k in range(5): q.append(q[-1] + (d * np.cos(el) + UP * np.sin(el)) * L_ / 5); el -= r.uniform(.24, .36)
        W_ = [.35, .62, .66, .6, .42, .08]
        for k in range(5):
            for sg in (-1, 1): a_, b_ = q[k], q[k + 1]; T.append(quad(a_, b_, b_ + w * sg * W_[k + 1] - UP * W_[k + 1] * .32, a_ + w * sg * W_[k] - UP * W_[k] * .32)); v0, v1, u1 = 1 - k / 5, 1 - (k + 1) / 5, .5 + sg * .48; UV_.append([[(.5, v0), (.5, v1), (u1, v1)], [(.5, v0), (u1, v1), (u1, v0)]])
    addb("palm_leaf", np.concatenate(T), np.concatenate([np.array(v) for v in UV_]))
palm(126.8, -116.0, 5.0, 1); palm(131.8, -139.0, 5.4, 2); palm(115.6, -95.2, 4.8, 3)
pa, pb = np.array([119.4, -123.1]), np.array([126.0, -117.0]); pd = (pb - pa) / np.linalg.norm(pb - pa); gy = land_at(*((pa + pb) / 2)); pl = np.linalg.norm(pb - pa); X3 = lambda p, y: A3(p[0], y, p[1]); D3 = A3(pd[0], 0, pd[1]); O3 = np.cross(D3, UP)
for u in np.linspace(.1, pl - .1, 28): addb("gate_rust", box(X3(pa + pd * u, gy + 2.05), D3 * .045, O3 * .09, UP * 1.75))      # the screen: 28 rust-brown posts, .35 m apart, to 3.8 m
m_ = (pa + pb) / 2; addb("gate_wall", box(X3(m_, gy + .1), D3 * (pl / 2 + .15), O3 * .17, UP * .35))
def tuft(P, n, y, w=(.2, .42), h=(.3, .62)):
    P = np.array(P, float); lo, hi = P.min(0), P.max(0); T = []; e = np.roll(P, -1, 0) - P; sg = np.sign(np.sum(P[:, 0] * np.roll(P[:, 1], -1) - np.roll(P[:, 0], -1) * P[:, 1]))
    while len(T) < n * 9:
        c = gr.uniform(lo, hi); k_ = sg * (e[:, 0] * (c[1] - P[:, 1]) - e[:, 1] * (c[0] - P[:, 0])) / np.linalg.norm(e, axis=1)
        if k_.min() < .28: continue
        for i in range(9): a = gr.uniform(0, 6.283); r_ = gr.uniform(*w); d = A3(np.cos(a), 0, np.sin(a)); v = np.cross(d, UP) * .045; o = A3(c[0], y, c[1]) + d * .05; T.append(np.array([o - v, o + v, o + d * r_ + UP * gr.uniform(*h)]))
    addb("gate_tuft", np.array(T))
def bed(P, hw=.5, n=40, walls=None, soil=.12):
    """A planting bed: concrete walls hw high round it (or along the named sides), earth, grasses."""
    c = np.mean(P, 0); y = land_at(*c); flat("gate_soil", P, y + (hw - .1 if walls is None else soil))
    for i, (a, b) in enumerate(zip(P, P[1:] + P[:1])):
        if walls is not None and i not in walls: continue
        a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.linalg.norm(b - a); addb("gate_wall", box(X3((a + b) / 2, y + hw / 2 - .15), A3(d[0], 0, d[1]) * (np.linalg.norm(b - a) / 2 + .1), np.cross(A3(d[0], 0, d[1]), UP) * .1, UP * (hw / 2 + .15)))
    tuft(P, n, y + (hw - .12 if walls is None else soil - .02))
for a, b in (((96.6, -104.3), (105.6, -113.0)), ((108.4, -115.6), (118.3, -124.8))): a, b = np.array(a), np.array(b); d = (b - a) / np.linalg.norm(b - a); o_ = np.array([-d[1], d[0]]) * .95; bed([tuple(a + o_), tuple(b + o_), tuple(b - o_), tuple(a - o_)], .55, 44)
FB = [(120.0, -127.5), (128.3, -135.2), (131.6, -132.4), (131.0, -126.6), (126.9, -121.3)]; bed(FB, .55, 150, walls=(0, 4), soil=.1)      # the bed by the street, walls along the paths, rocks in it
for x, z, r_ in ((121.9, -126.9, .5), (123.0, -125.9, .62), (124.1, -124.9, .55), (125.2, -124.2, .45), (126.6, -123.4, .5), (129.4, -128.2, .5), (128.4, -132.4, .55), (124.8, -129.6, .4), (121.6, -114.6, .5), (120.7, -113.7, .42), (121.8, -112.7, .45), (120.2, -112.4, .35), (122.6, -114.0, .4)):
    th = np.linspace(0, 2 * np.pi, 8)[:-1]; c = A3(x, land_at(x, z) - .05, z); lo_, md, hi_ = ([c + A3(np.cos(t), 0, np.sin(t)) * r_ * f_ * gr.uniform(.8, 1.2) + UP * r_ * y_ * gr.uniform(.85, 1.15) for t in th] for f_, y_ in ((1.05, 0), (1., .62), (.5, 1.05)))
    for i in range(7): j_ = (i + 1) % 7; addb("gate_rock", np.concatenate([quad(lo_[i], lo_[j_], md[j_], md[i]), quad(md[i], md[j_], hi_[j_], hi_[i]), np.array([[hi_[i], hi_[j_], c + UP * r_ * 1.12]])]))
c = X3((113.4, -111.6), land_at(113.4, -111.6)); u_, v_ = A3(.8, 0, .6), A3(-.6, 0, .8); addb("gate_table", box(c + UP * .74, u_ * 1.2, v_ * .38, UP * .03)); [addb("gate_table", box(c + UP * .45 + v_ * .68 * k_, u_ * 1.2, v_ * .15, UP * .025)) for k_ in (-1, 1)]; [addb("gm_case", beam(c + u_ * a_ + v_ * b_, c + u_ * a_ * .8 + UP * .72 + v_ * b_ * .3, .05, .05)) for a_ in (-.9, .9) for b_ in (-.6, .6)]
for x, z in ((114.0, -125.4), (106.9, -119.0), (100.0, -112.6), (124.9, -115.6)): y_ = land_at(x, z); q_ = A3(-.68, 0, -.73) if z != -115.6 else A3(-.7, 0, .7); addb("gm_case", tube(A3(x, y_ - .1, z), A3(x, y_ + 6.6, z), .075, .055, 6)); addb("gm_case", box(A3(x, y_ + 6.6, z) + q_ * .5, q_ * .55, np.cross(q_, UP) * .09, UP * .04))      # the path's thin black lamps
# --- the street fronts of the first row round the ground (near_doors.py places them by the buildings, the land and the streets)
D_ = np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), "doors.npz")); NODE = "outside"; K.paint("street_door", (92, 74, 62), rough=.7); K.paint("street_white", (206, 205, 200), rough=.8); K.paint("street_glass", (54, 62, 68), rough=.3); K.paint("street_awning", (142, 146, 148), rough=.7)
for k_, m_ in (("door", "street_door"), ("white", "street_white"), ("glass", "street_glass"), ("awning", "street_awning")): addb(m_, D_[k_].astype(float))
K.save(os.path.join(OUT, "gmhba.glb"))
def clear(rows, prims):
    """Leaves out every seat with a wall or a rail through it (rays across, along and beside its own box) or no floor under it."""
    import trimesh; from trimesh.ray.ray_pyembree import RayMeshIntersector
    V = np.concatenate([p.V for p in prims if len(p.V)]); R = RayMeshIntersector(trimesh.Trimesh(V.reshape(-1, 3), np.arange(len(V) * 3).reshape(-1, 3), process=False)); out_ = 0
    for k in rows:
        s = np.array(rows[k], float); c, X, Z = s[:, [3, 7, 11]], s[:, [0, 4, 8]], s[:, [2, 6, 10]]; bad = np.zeros(len(s), bool)
        for h in (.02, .2, .36):
            for o, d, L in ((-X * .24, X, .48), (-X * .2 + Z * .2, X, .4)) + tuple((X * e - Z * (.26 if h < .2 else 0), Z, .41 if h < .2 else .19 if h < .3 else .21) for e in (0, .2, -.2)):      # the pan .26 in front, the back .15 behind at its foot, .22 at its top
                O = c + o + [0, h, 0]; _, i, q = R.intersects_id(O, d, return_locations=True, multiple_hits=False); bad[i[np.linalg.norm(q - O[i], axis=1) < L]] = True
        for o in (0 * X, X * .2, -X * .2, -Z * .15): O = c + o + [0, .1, 0]; _, i, q = R.intersects_id(O, np.tile([0, -1., 0], (len(O), 1)), return_locations=True, multiple_hits=False); ok = np.zeros(len(s), bool); ok[i[O[i][:, 1] - q[:, 1] < .9]] = True; bad |= ~ok      # a floor under it
        rows[k] = [r for r, b in zip(rows[k], bad) if not b]; out_ += int(bad.sum())
    print("seats taken out of walls", out_)
clear(SEATS_, Kit(os.path.join(OUT, "gmhba.glb")).prims)
t_ = np.fromfile(os.path.join(BASE, "seat_tmpl.bin"), "<f4").reshape(-1, 3); w_ = t_[np.abs(t_[:, 1]) < .03]; fr = w_[:, [0, 2]].mean(0) - t_[t_[:, 1] > .4][:, [0, 2]].mean(0); w_ = np.unique(w_.round(3), axis=0); fr = max((np.array([d[1], -d[0]]) / np.linalg.norm(d) * s_ for d in [(w_[i] - w_[j])[[0, 2]] for i in range(len(w_)) for j in range(i)] if .42 < np.linalg.norm(d) < .46 for s_ in (1, -1)), key=lambda q: q @ fr)      # the way the chair looks in its own axes: square to the pan's long edge, away from the backrest
Q_ = np.array([[-fr[1], 0, fr[0]], [0, 1, 0], [-fr[0], 0, -fr[1]]]); print("the chair looks", fr.round(3), "in its own axes")
for nm in SEATS_: L = np.array(SEATS_[nm], float).reshape(-1, 3, 4); L[:, :, :3] = L[:, :, :3] @ Q_; SEATS_[nm] = L.reshape(-1, 12)
for nm, L in SEATS_.items(): np.array(L, "<f4").tofile(os.path.join(OUT, "seats_%s.bin" % nm))
print("seats", {k: len(v) for k, v in SEATS_.items()}, sum(len(v) for v in SEATS_.values()))

