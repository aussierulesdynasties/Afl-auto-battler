"""Engie Stadium as it stands in 2026: base glbs in, finished glbs and seat files out (glbkit, no Blender).

    python polish.py BASE_DIR OUT_DIR          # BASE_DIR: the ground's folder before this pass

What it does: the bowl, its aisles, tunnels, suites, roofs and light towers are taken out and built again on one plan: a place is
(s, n): s metres round the front of the seats, n metres straight out from it. The sizes were read off photos whose cameras were
solved (2013, March 2018, March 2024, R2 and R18 2026) and today's top-down aerial. The field lies 5 m under the street: the back
of the lower rows is level with the street all the way round, so the walls, the scoreboard's building and the town stand there.
Heights in this file count from a level G = 0.86 m under the grass (the cameras' own zero); everything is written out with G taken off.
"""
import io, json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(HERE))
from glbkit import Kit, quad, box, beam, tube, pipe

BASE, OUT = sys.argv[1], sys.argv[2]
D = json.load(open(os.path.join(HERE, "model", "engie.json")))
rng = np.random.RandomState(26)
G, FC, STREET = .86, 5.85, 5.75          # the grass, the concourse floor, the street outside

# ------------------------------------------------------------------------------------------------ the plan
def _per(t):
    t = np.array(sorted([[r[0] % 360, r[1]] for r in t]), float)
    return lambda q: np.interp(np.mod(q, 360), np.r_[t[:, 0] - 360, t[:, 0], t[:, 0] + 360], np.tile(t[:, 1], 3))
_sf = _per(D["stand_front"])
# the open end's first row, from today's aerial (bearing, metres from the middle); round the rest the measured stand front
_OPEN = np.array([(1, float(_sf(1))), (8, 87.8), (13, 89.8), (19, 91.7), (22.4, 93.0), (28.1, 94.3), (37.1, 95.0), (44.4, 94.1), (50.8, 93.0), (56.7, 90.8), (60.6, 89.2), (65.4, 86.4), (70.5, 83.8), (75, float(_sf(75)) - .4), (82, float(_sf(82)))])
def _front(b):
    b = np.mod(b, 360); x, y = _OPEN.T; q = np.linspace(1, 82, 1621); k = np.hanning(121); k /= k.sum(); w = np.interp(q, x, y); w = np.convolve(np.r_[2 * w[0] - w[60:0:-1], w, 2 * w[-1] - w[-2:-62:-1]], k, "valid")
    return np.where((b > 1) & (b < 82), np.interp(b, q, w), _sf(b))
_b = np.arange(6, 366.001, .05); _r = _front(_b); _k = np.hanning(61); _k /= _k.sum(); _r = np.convolve(np.r_[_r[-31:-1], _r, _r[1:31]], _k, "valid")
_xz = np.stack([_r * np.sin(np.radians(_b)), -_r * np.cos(np.radians(_b))], 1)
_s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(_xz, axis=0), axis=1))]; ROUND = _s[-1]
_t = np.gradient(_xz, _s, axis=0); _t /= np.linalg.norm(_t, axis=1)[:, None]; _n = np.stack([-_t[:, 1], _t[:, 0]], 1); _n *= np.sign((_n * _xz).sum(1).mean())
_n = np.stack([np.convolve(np.r_[_n[-61:-1, i], _n[:, i], _n[1:61, i]], np.ones(121) / 121, "valid") for i in (0, 1)], 1); _n /= np.linalg.norm(_n, axis=1)[:, None]


def sb(b):
    """Metres round for a bearing (degrees clockwise from north)."""
    return float(np.interp((b - 6) % 360 + 6, _b, _s))


def P(s, n, y):
    """Model metres (x east, y up, z south) of a place on the plan."""
    s, n, y = np.broadcast_arrays(np.asarray(s, float), np.asarray(n, float), np.asarray(y, float))
    x, z, nx, nz = (np.interp(s, _s, a) for a in (_xz[:, 0], _xz[:, 1], _n[:, 0], _n[:, 1])); return np.stack([x + nx * n, y, z + nz * n], -1)


def out(s): return np.array([np.interp(s, _s, _n[:, 0]), 0, np.interp(s, _s, _n[:, 1])])
def along(s): o = out(s); return np.array([-o[2], 0, o[0]]) * np.sign(np.dot([-o[2], o[0]], [np.interp(s, _s, _t[:, 0]), np.interp(s, _s, _t[:, 1])]))
def sn(x, z):
    """The place (s, n) of a point: the nearest foot on the front curve."""
    q = np.array([x, z]); i = np.linalg.norm(_xz + _n * 12 - q, axis=1).argmin() if np.hypot(x, z) > 60 else 0
    for _ in range(6):
        d = q - _xz[i]; i = int(np.clip(i + round((d @ _t[i]) / (_s[1] - _s[0]) / (1 + (d @ _n[i]) / 90)), 0, len(_s) - 1))
    return float(_s[i]), float((q - _xz[i]) @ _n[i])


# ------------------------------------------------------------------------------------------------ the kit
K = Kit(os.path.join(BASE, "engie_part1.glb"))
TILE = dict(conc_light=(2, 2), conc_back=(3, 3), deck=(2, 2), parapet=(2, 1.1), race_floor=(2, 2), riser=(2, .4), soffit=(2, 2), tread=(2, .8), vom_dark=(2, 2), vom_conc=(2, 2), glass_dark=(2, 2), glass_shop=(2, 2),
            roof_top=(2, 2), roof_under=(2, 2), fascia=(3, 1.2), fascia_back=(3, 1.2), deck_pale=(3, 3), precast=(4, 3), clad_charcoal=(2, 3), clad_blue=(4, 2.4), clad_grey=(2, 3), paving=(4, 4), balustrade_glass=(2, 1), step_edge=(1.2, .4))
NODE = "bowl"


def auto_uv(V, m):
    tu, tv = TILE.get(m, (1, 1)); V = np.asarray(V, float).reshape(-1, 3, 3); n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); L = np.linalg.norm(n, axis=1, keepdims=True); n = n / np.where(L < 1e-12, 1, L)
    h = np.hypot(n[:, 0], n[:, 2]); t = np.where((h > 1e-6)[:, None], np.stack([-n[:, 2], n[:, 0]], 1) / np.where(h < 1e-6, 1, h)[:, None], [[1., 0]]); flat = np.abs(n[:, 1]) > .7
    u = np.where(flat[:, None], V[:, :, 0], V[:, :, 0] * t[:, :1] + V[:, :, 2] * t[:, 1:]) / tu; v = np.where(flat[:, None], V[:, :, 2], -V[:, :, 1]) / tv; return np.stack([u, v], -1)


def add(m, V, uv=None, node=None):
    if len(V): V = np.asarray(V, float).reshape(-1, 3, 3) - [0, G, 0]; K.add(m, V, uv=auto_uv(V, m) if uv is None else uv, node=node or NODE)


def ribbon(m, s0, s1, sec, step=2.4, node=None, uvs=None, tile=None):
    """A strip swept round from s0 to s1; sec = [(n, y), ...] or a function s -> that. uvs: (u at s0, u at s1) and v 0..1 top to bottom, for a picture."""
    if s1 - s0 < .02: return
    S = np.linspace(s0, s1, max(2, int(np.ceil((s1 - s0) / step)) + 1)); f = sec if callable(sec) else (lambda s: sec); Q = np.array([[(n, y) for n, y in f(s)] for s in S], float)
    A = P(S[:, None], Q[:, :, 0], Q[:, :, 1]); tu, tv = tile or TILE.get(m, (1, 1))
    L = np.r_[0, np.cumsum(np.hypot(*np.diff(Q[0], axis=0).T))]; U = np.broadcast_to((S / tu)[:, None], Q.shape[:2]); Vv = np.broadcast_to((-L / tv)[None], Q.shape[:2])
    if uvs is not None: U = np.broadcast_to(np.linspace(uvs[0], uvs[1], len(S))[:, None], Q.shape[:2]); Vv = np.broadcast_to((1 - L / L[-1])[None], Q.shape[:2])
    B = np.stack([U, Vv], -1); a, b, c, d = A[:-1, :-1], A[1:, :-1], A[1:, 1:], A[:-1, 1:]; e, g, h, i = B[:-1, :-1], B[1:, :-1], B[1:, 1:], B[:-1, 1:]
    add(m, np.concatenate([np.stack([a, b, c], 2), np.stack([a, c, d], 2)]).reshape(-1, 3, 3), np.concatenate([np.stack([e, g, h], 2), np.stack([e, h, i], 2)]).reshape(-1, 3, 2), node)


def slab(m, s0, s1, n0, n1, y0, y1, under=None, node=None, step=2.4):
    """A flat slab: top y1, underside y0, its four edges."""
    ribbon(m, s0, s1, [(n0, y0), (n0, y1), (n1, y1), (n1, y0)], step, node); ribbon(under or m, s0, s1, [(n0, y0), (n1, y0)], step, node)
    for s in (s0, s1): plate(m, s, [(n0, y0), (n1, y0), (n1, y1), (n0, y1)], node)


def ears(q):
    """Triangles of a simple outline (ear clipping)."""
    I = list(range(len(q))); x = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]); T = []
    if sum(q[i - 1][0] * q[i][1] - q[i][0] * q[i - 1][1] for i in I) < 0: I.reverse()
    while len(I) > 2:
        for k in range(len(I)):
            a, b, c = I[k - 1], I[k], I[(k + 1) % len(I)]
            if x(q[a], q[b], q[c]) > 1e-9 and not any(x(q[a], q[b], q[p]) >= -1e-9 and x(q[b], q[c], q[p]) >= -1e-9 and x(q[c], q[a], q[p]) >= -1e-9 for p in I if p not in (a, b, c)): T.append((a, b, c)); I.pop(k); break
        else: I.pop(min(range(len(I)), key=lambda k: abs(x(q[I[k - 1]], q[I[k]], q[I[(k + 1) % len(I)]]))))
    return np.array(T)


def plate(m, s, poly, node=None, th=0.):
    """An upright sheet across the stand at s, poly [(n, y), ...]; th gives it thickness (both ways)."""
    q = np.array(poly, float); I = ears(q)
    for ds in ((-th / 2, th / 2) if th else (0.,)):
        A = P(np.full(len(q), s), q[:, 0], q[:, 1]) + along(s) * ds; add(m, A[I], node=node)
    if th:
        a = P(np.full(len(q), s), q[:, 0], q[:, 1]) - along(s) * th / 2; b = a + along(s) * th
        add(m, np.concatenate([quad(a[i], a[(i + 1) % len(q)], b[(i + 1) % len(q)], b[i]) for i in range(len(q))]), node=node)


def bx(m, s, n, y0, y1, ws, wn, node=None):
    """An upright box on the plan: ws along, wn across."""
    c = P(s, n, (y0 + y1) / 2); add(m, box(c, along(s) * ws / 2, [0, (y1 - y0) / 2, 0], out(s) * wn / 2), node=node)


def rail(pts, h=1.0, posts=1.6, mid=1, m="steel_galv", node="rails", r=.045, glass=False):
    """A rail over a run of floor points: top rail, mid rails and posts, or a glass sheet under the top rail."""
    p = np.asarray(pts, float); up = np.array([0, 1., 0])
    for a, b in zip(p, p[1:]):
        L = np.linalg.norm(b - a)
        if L < .05: continue
        add(m, beam(a + up * h, b + up * h, r, r), node=node)
        if glass: add("balustrade_glass", quad(a + up * .08, b + up * .08, b + up * (h - .06), a + up * (h - .06)), node=node)
        else:
            for k in range(mid): add(m, beam(a + up * h * (k + 1) / (mid + 1), b + up * h * (k + 1) / (mid + 1), r * .7, r * .7), node=node)
        for t in np.linspace(0, 1, max(2, int(round(L / posts)) + 1)): q = a + (b - a) * t; add(m, beam(q, q + up * h, r, r), node=node)


def line(s0, s1, n, y, step=2.4): S = np.linspace(s0, s1, max(2, int(np.ceil((s1 - s0) / step)) + 1)); return P(S, n, y)
def minus(a, b, cut):
    """The stretches of [a, b] left when the (c, d) in cut are taken out."""
    o = [(a, b)]
    for c, d in cut: o = [q for x, y in o for q in ((x, min(y, c)), (max(x, d), y)) if q[1] - q[0] > .05]
    return o


FONT = "C:/Windows/Fonts/arialbd.ttf"
def picture(name, w, h, bg, texts, rough=.6, em=None):
    im = Image.new("RGB", (w, h), bg); d = ImageDraw.Draw(im)
    for x, txt, size, col in texts: d.text((x, h / 2), txt, font=ImageFont.truetype(FONT, size), fill=col, anchor="mm")
    b = io.BytesIO(); im.save(b, "PNG"); K.paint(name, rough=rough, tex=b.getvalue(), em=em)


def letter_g(w=512, h=320, bg=(198, 82, 34)):
    """The orange tunnel roof with the club's white G, its outline read off R18 2026 with the roof laid flat."""
    q = [(750, 84), (640, 130), (585, 175), (380, 182), (310, 242), (400, 248), (425, 222), (535, 218), (512, 268), (480, 335), (456, 415), (440, 492), (385, 486), (320, 452), (255, 400), (205, 330), (184, 265), (200, 205), (255, 148), (330, 101), (410, 77), (520, 75)]
    im = Image.new("RGB", (w * 4, h * 4), bg); ImageDraw.Draw(im).polygon([(x * w / 256, y * h / 160) for x, y in q], fill=(236, 234, 230)); b = io.BytesIO(); im.resize((w, h), Image.LANCZOS).save(b, "PNG"); return b.getvalue()


K.paint("cover_giants", rough=.75, tex=letter_g()); K.paint("cover_orange", (198, 82, 34), rough=.75); K.paint("lit_white", (238, 236, 226), rough=.7, em=.45); K.paint("brick_brown", (112, 72, 54)); K.paint("shop_orange", (214, 118, 44), rough=.7); K.paint("bench_orange", (226, 98, 38), rough=.6); K.paint("sign_yellow", (228, 170, 32), rough=.6)
K.paint("tower_plate", (150, 34, 28), rough=.6); K.paint("cream_panel", (205, 199, 184)); K.paint("pit_white", (226, 228, 226), rough=.6)
picture("board_blue", 1024, 88, (30, 86, 160), [(256, "ENGIE", 52, (232, 240, 248)), (768, "ENGIE", 52, (232, 240, 248))]); picture("band_blue", 1024, 80, (34, 92, 168), [(170, "ENGIE", 48, (226, 236, 246)), (682, "ENGIE", 48, (226, 236, 246))], em=.12)
picture("vom_sign", 256, 150, (38, 120, 190), [(128, "ENGIE", 60, (232, 242, 250))]); STANDS = {}
for key, txt in dict(MA="MARTIN AND ANGUS STAND", SI="SINCLAIR STAND", VF="VINCENT FAIRFAX STAND", SU="SUTTOR STAND", ME="MEMBERS STAND").items(): picture("name_" + key, 1024, 52, (206, 201, 188), [(512, "  ".join(" ".join(w) for w in txt.split()), 34, (30, 30, 32))])
picture("name_SR", 512, 60, (212, 212, 206), [(256, "SYDNEY ROYAL STAND", 40, (34, 34, 38))]); [picture("num_%s" % c, 64, 80, (34, 38, 44), [(32, c, 60, (240, 240, 236))]) for c in "123"]

# ------------------------------------------------------------------------------------------------ what goes
for nd in ("aisles", "bowl", "roofs", "suites", "vomitories", "light_towers"): print("out:", nd, K.drop(nd, ""))

# the old stands' ends on the front curve (the roofs' corners in today's aerial): gap k between stand k and stand k + 1
C = dict(E=((81.5, -26.0), (52.8, 49.3)), MA=((45.8, 54.5), (6.2, 72.7)), SI=((-2.3, 76.3), (-46, 76.7)), VF=((-55, 75), (-82, 47.3)), SU=((-83.9, 39.2), (-83.5, -4.3)), ME=((-81.6, -12.8), (-63.2, -51.8)), N=((-57.5, -59), (2.5, -89)))
S = {k: (sn(*a)[0], sn(*b)[0]) for k, (a, b) in C.items()}; OLD = ("MA", "SI", "VF", "SU", "ME"); ORDER = ("E",) + OLD + ("N",)
GAPS = [(S[a][1], S[b][0]) for a, b in zip(ORDER, ORDER[1:])]
print("stands", {k: (round(a, 1), round(b, 1)) for k, (a, b) in S.items()}, "gaps", [round(b - a, 1) for a, b in GAPS], "round", round(ROUND, 1))

# ------------------------------------------------------------------------------------------------ seats
SEATS = {}
def seat_row(s0, s1, n, y, paint, pitch=.52):
    """One run of seats, both ends .12 m clear of the aisle or wall; paint: a name or a function s -> name."""
    k = 1 + (n + .09) / 92; L = (s1 - s0) * k - .24; m = int(L / pitch)
    if m < 2: return
    q = (s0 + s1) / 2 + (np.arange(m) - (m - 1) / 2) * min(L / m, .56) / k; p = P(q, n + .09, y)
    for a, b in zip(q, p):
        o = out(a); nm = paint(a) if callable(paint) else paint; SEATS.setdefault(nm, []).append([-o[2], 0, -o[0], b[0], 0, 1, 0, b[1] - G, o[0], 0, -o[2], b[2]])


# ------------------------------------------------------------------------------------------------ rows of steps
def rows(s0, s1, n0, f0, rise, N, holes=(), run=.8, first=None):
    """N rows: middle n0 + run i, floor f0 + rise i. holes: (a, b, rows) stretches with no floor. Returns nothing; seats and aisles come after."""
    for i in range(N):
        n, f = n0 + run * i, f0 + rise * i; cut = [(a, b) for a, b, r in holes if i in r]; cur = [(a, b) for a, b, r in holes if i in r and i - 1 in r or i in r and i == 0]
        for a, b in minus(s0, s1, cut): ribbon("tread", a, b, [(n - run / 2, f), (n + run / 2, f)])
        if i:
            for a, b in minus(s0, s1, [(a, b) for a, b, r in holes if i in r or i - 1 in r]): ribbon("riser", a, b, [(n - run / 2, f - rise), (n - run / 2, f)])


def steps(s, w, n0, f0, rise, i0, i1, sub, run=.8, top=None):
    """An aisle w wide at s up rows i0..i1: sub risers a row; top: the level it climbs to behind row i1."""
    for i in range(i0, i1 + (top is not None)):
        n, f = n0 + run * i, f0 + rise * i; h, k = (rise, sub) if i < i1 else (top - f, max(2, int(round((top - f) / .185))))
        for j in range(1, k):
            a = n + run / 2 - (k - j) * (run / k); bx("step_edge", s, (a + n + run / 2) / 2, f, f + h * j / k, w, n + run / 2 - a, "steps")


def aisle_rail(s, n0, f0, rise, i0, i1, run=.8, dn=0.):
    a, b = P(s, n0 + run * i0 - .2, f0 + rise * i0), P(s, n0 + run * i1, f0 + rise * i1); up = np.array([0, .92, 0]); add("steel_galv", beam(a + up, b + up, .05, .05), node="rails")
    for i in range(i0, i1 + 1, 2): q = P(s, n0 + run * i, f0 + rise * i); add("steel_galv", beam(q, q + up, .045, .045), node="rails")


# ---------------------------------------------------------------- the lower tier, all the way round
# a lower tier is a list of rows (middle n, floor y). On match days five rows on a steel frame stand in front of the concrete ones.
FRAME = [(-3.4 + .82 * k, G + .27 + .2 * k) for k in range(5)]; MAIN = [(1.1 + .8 * i, G + 1.45 + .3 * i) for i in range(12)]
WEST = [(1.1 + .81 * i, G + 1.23 + .25 * i) for i in range(7)]; BACK = [(8.0 + .8 * j, G + 3.16 + .33 * j) for j in range(4)]           # Suttor and Members: seven rows, a cross walk, four more
BN, BW = 10.3, 10.82; FR = -4.5; WALL = .3                                           # where the concourse starts, the front boards, the face of the concrete
G3, G4, G5 = GAPS[2], GAPS[3], GAPS[4]
R1 = (sb(212.7), sb(215.2)); R2 = (sb(239.9) + .1, sb(243.8)); R3 = (sb(272.5), sb(279.0)); RN1 = (sb(335.2), sb(339.5)); RN2 = (sb(1.4), ROUND); RN2b = (0., sb(12.6)); DUG = (sb(313.6), sb(328.7))
START, END = RN2b[1], RN2[0]; W0, W1 = R2[1] + .15, S["ME"][1] + .3; FEND = sb(299.6); OPEN = sb(74); NE = (sb(37.3), sb(43.9))


def terrace(s0, s1, R, holes=(), lead=None):
    """Treads and risers of a list of rows; lead (n, y): where the floor in front of the first row starts."""
    seg = lambda i: minus(s0, s1, [(a, b) for a, b, c in holes if c is None or i in c])
    for i, (n, f) in enumerate(R):
        n0 = n - .4 if i == 0 or n - R[i - 1][0] < 1 else R[i - 1][0] + .4; n1 = n + .4 if i == len(R) - 1 or R[i + 1][0] - n < 1 else R[i + 1][0] - .4
        n0 = n - .4 if i else n0
        for a, b in seg(i):
            ribbon("tread", a, b, [(n0, f), (n1, f)])
            if i: ribbon("riser", a, b, [(n0, R[i - 1][1]), (n0, f)])
            elif lead: ribbon("riser", a, b, [(lead[0], lead[1]), (lead[0], f)]); ribbon("tread", a, b, [(lead[0], f), (n0, f)])


def climb(s, w, R, top=None, i0=0):
    """The aisle's half steps up a list of rows, then up to the concourse."""
    for i in range(i0, len(R)):
        n, f = R[i]; m, g = R[i + 1] if i + 1 < len(R) else (n + .8, top)
        if g is None: continue
        k = max(1, int(round((g - f) / .18)))
        for j in range(1, k): a = m - .4 - (k - j) * .33; bx("step_edge", s, (a + m - .4) / 2, f, f + (g - f) * j / k, w, m - .4 - a, "steps")


def bays(k, n=5): a, b = S[k]; return [a + (b - a) * j / n for j in range(n + 1)]
ES = sn(58.4, 46.9)[0]; EV = [S["E"][0] + (ES - S["E"][0]) * f for f in (.092, .259, .425, .592, .759, .927)]          # the east stand stops short of the tower
AIS = [sb(b) for b in (21.7, 28.5, 34.5, 46.9, 53.9, 60.3, 67.6)] + EV; AW = 1.3
for k in OLD: q = bays(k); AIS += [q[0] + .7] + q[1:-1] + [q[-1] - .7]
AIS += [sb(b) for b in (316.6, 323.6, 330.9, 345.4, 352.6, 359.6)]; AIS = sorted(a for a in AIS if not any(c - .8 < a < d + .8 for c, d in (R1, R2, R3, RN1)))
MOUTH = [R1, R2, R3]; AC = [(c - AW / 2, c + AW / 2) for c in AIS]; WALLS = [(NE[0] - .28, NE[0] + .02), (NE[1] - .02, NE[1] + .28)]; m2 = sum(R2) / 2; mN = sum(NE) / 2


def paint_low(s, i):
    b = np.interp(s, _s, _b) % 360; u = rng.rand()
    if i < 0: return ("seat_engie_orange" if u < .75 else "seat_engie_red") if 12 < b < 70 else "seat_engie_pale"
    if 12 < b < 74: return "seat_engie_orange" if u < (.8 if b < 44 else .6 - .3 * (b - 44) / 30) else "seat_engie_red"
    if 279 < b < 284: return "seat_engie_orange"
    return "seat_engie_faded" if 136 < b < 308 else "seat_engie_red"


def fill(R, a, b, idx, cuts=(), paint=None):
    for i in idx:
        for c, d in minus(a, b, AC + list(cuts)): seat_row(c + .02, d - .02, *R[i], paint or (lambda s: paint_low(s, i if R is not FRAME else -1)))


out_ = [(a - .3, b + .3) for a, b in MOUTH]
# the steel frame's five rows, round to the Members' far end
terrace(START + .2, FEND, FRAME, [(a, b, None) for a, b in out_], (FR + .1, G)); fill(FRAME, START + .3, FEND - 1.4, range(5), [(a - .1, b + .1) for a, b in out_])
for s in AIS:
    if START < s < FEND: climb(s, AW, FRAME, G + 1.45 if not W0 < s < W1 else G + 1.23)
# the concrete rows: twelve; in front of Suttor and Members seven, the walk and four
H1 = [(R1[0], R1[1], None), (R2[0], R2[1], set(range(6)))] + [(a, b, None) for a, b in WALLS]; lead = (.29, G + 1.07)
terrace(START, W0, MAIN, H1, lead); terrace(W0, W1, WEST + BACK, [(*R3, None)], lead); terrace(W1, END, MAIN, [(*RN1, None)], (WALL, G))
oc = [(a - .1, b + .1) for a, b in WALLS + [(R1[0] - .2, R1[1] + .2)]]; low = lambda s: s
fill(MAIN, START + .3, OPEN, [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 11], oc); fill(MAIN, OPEN + .1, W0 - .3, range(6), oc + [(R2[0] - .35, R2[1] + .3)]); fill(MAIN, OPEN + .1, R2[0] - .3, range(6, 12), oc)
for i in range(6, 12): [seat_row(a, b, *MAIN[i], "seat_engie_faded") for a, b in ((R2[0] + .2, m2 - .75), (m2 + .75, R2[1] - .2))]
fill(WEST, W0 + .25, W1 - .25, range(7), [(R3[0] - .35, R3[1] + .35)]); fill(BACK, W0 + .25, W1 - .25, range(4), [(R3[0] - .35, R3[1] + .35)], "seat_engie_slate"); fill(MAIN, W1 + .25, END - .3, range(12), [(RN1[0] - .35, RN1[1] + .35)])
climb(m2, 1.4, MAIN, FC, 6)
for s in AIS:
    if W0 < s < W1: climb(s, AW, WEST + BACK, FC)
    else: climb(s, AW, MAIN, FC)
for s, A_, B_ in ((W0, WEST + BACK, MAIN), (W1, WEST + BACK, MAIN)): plate("conc_light", s, [(WALL, G + .6), (BN, FC - 1.8), (BN, FC + .1), (9.9, G + 4.75), (1.1, G + 1.85), (WALL, G + 1.85)], th=.2)
for s, sg in ((NE[0] - .13, -1), (NE[1] + .13, 1)):                      # the two raked walls of the open end's race; on match days its rows are carried across it
    top = lambda n: G + 1.45 + .375 * (n - .7) + .75; plate("conc_light", s, [(WALL, G), (BN, G), (BN, FC + .3), (BN - .5, FC + .3), (WALL, top(WALL))], th=.26); rail([P(s, WALL + .1, top(WALL)), P(s, BN - .5, FC + .3)], .5, 1.6, 0)

# ---------------------------------------------------------------- the front: boards, the picket fence over them, gates across the races
def boards(a, b, m="board_blue"):
    k = max(1, int(round((b - a) / 12.)))
    for c, d in zip(np.linspace(a, b, k + 1), np.linspace(a, b, k + 1)[1:]): ribbon(m, c, d, [(FR, G + .06), (FR, G + 1.2)], uvs=(0, 1))
    ribbon("steel_dark", a, b, [(FR, G), (FR, G + .06)]); ribbon("steel_dark", a, b, [(FR, G + 1.2), (FR + .1, G + 1.2), (FR + .1, G)])


def pickets(a, b, y0=G + 1.0, y1=G + 1.68, n=FR + .16, foot=G):
    q = np.arange(a + .07, b, .14); o = np.array([out(s) for s in q]) * .016; t = np.array([along(s) for s in q]) * .016; lo, hi = P(q, n, y0), P(q, n, y1)
    for d in (o, t): A = np.stack([lo - d, lo + d, hi + d, hi - d], 1); add("steel_galv", np.concatenate([A[:, [0, 1, 2]], A[:, [0, 2, 3]]]), node="fence")
    for y, h in ((y0 + .06, .05), (y1, .05), (G + .35, .1)):
        if y >= y0: L = line(a, b, n, y); [add("steel_galv", beam(p, q, .05, h), node="fence") for p, q in zip(L, L[1:])]
    for s in np.linspace(a, b, max(2, int((b - a) / 2.4) + 1)): p = P(s, n, foot); add("steel_galv", beam(p, p + [0, y1 - foot + .04, 0], .06, .06), node="fence")


NODE = "fence"
for a, b in minus(START, FEND, out_): boards(a, b); pickets(a, b)
for a, b in out_: pickets(a, b, G + .12, G + 1.55, FR + .05)             # gates over the races' mouths
pickets(START - .6, START + .25, G + .12, G + 1.68)
for s in [q for a, b in out_ for q in (a, b)] + [FEND]:                  # the frame's ends: a raked rail with pickets down to the boards
    L = np.linspace(FR + .1, .2, 34); hh = np.interp(L, [FR, .2], [G + 1.45, G + 2.35]); [add("steel_galv", beam(P(s, n, G + .15), P(s, n, h), .03, .03), node="fence") for n, h in zip(L, hh)]; add("steel_galv", beam(P(s, L[0], hh[0]), P(s, L[-1], hh[-1]), .06, .06), node="fence"); plate("steel_grey", s, [(FR + .1, G), (.28, G), (.28, G + 1.05), (FR + .8, G + .27)])
NODE = "bowl"
for a, b in minus(START, FEND, AC + out_ + WALLS): rail(line(a + .05, b - .05, WALL + .12, G + (1.23 if W0 < a < W1 else 1.45)), 1.05, 2.2, glass=True)           # behind the frame, open at the aisles
for a, b in minus(W0 + .3, W1 - .3, AC + [(R3[0] - .3, R3[1] + .3)]): rail(line(a + .05, b - .05, 7.5, G + 3.16 - .43), 1.35, 2.0, 2)                                    # over the cross walk
for a, b in minus(START + .3, OPEN, AC + WALLS): rail(line(a + .05, b - .05, 9.45, G + 4.75), 1.0, 2.0, 1)                                                                # before the open end's last row
for a, b in minus(FEND, END, [RN1]): add_ = ribbon("conc_light", a, b, [(WALL - .02, G), (WALL - .02, G + 1.7), (WALL + .22, G + 1.7), (WALL + .22, G + 1.4)]); pickets(a, b, G + 1.7, G + 2.75, WALL + .1, G + 1.5)   # no frame before the north stand: the concrete wall and its fence
for a, b in minus(START, W0, WALLS + [R1]) + minus(W0, W1, [R3]) + minus(W1, END, [RN1]):
    BE_ = BW if W0 <= a < W1 else BN
    for c, d in minus(a, b, AC + [(m2 - .7, m2 + .7)]): rail(line(c + .04, d - .04, BE_ + .12, FC), 1.0, 2.0, 2)
    ribbon("riser", a, b, [(BE_, G + 4.0), (BE_, FC)])


# ---------------------------------------------------------------- the races under the lower tier
def race(s0, s1, num=None, clear=4.9, back=22.):
    """A cutting from the grass under the concourse: floor, side walls with their tops down the rake, the head beam, the dark way in."""
    top = lambda n: G + 1.9 + .355 * n; e = 9.4; ribbon("race_floor", s0, s1, [(FR, G + .03), (back, G + .03)])
    for s, sg in ((s0, -1), (s1, 1)):
        plate("conc_light", s + sg * .13, [(WALL, G), (BN + .3, G), (BN + .3, FC), (8.7, FC), (WALL, top(WALL))], th=.26); rail([P(s + sg * .13, n, y) for n, y in ((WALL + .1, top(WALL)), (8.7, FC))], 1.0, 1.9, 1)
    slab("conc_light", s0 - .2, s1 + .2, e, e + .5, clear, FC + .1); rail(line(s0, s1, e + .12, FC + .1), 1.05, 1.5, 3); ribbon("vom_conc", s0, s1, [(e + .5, clear), (back, clear)]); slab("deck", s0, s1, e + .5, BN + .4, FC - .2, FC)
    for s in (s0, s1): plate("vom_conc", s, [(BN, G), (back, G), (back, clear), (BN, clear)])
    ribbon("vom_dark", s0, s1, [(back, G), (back, clear)])
    if num: m = sum((s0, s1)) / 2; ribbon("num_" + num, m - .3, m + .3, [(e - .02, clear + .15), (e - .02, clear + .85)], uvs=(0, 1))


NODE = "races"
race(*R1, num="1"); race(*R3, num="3"); race(*RN1, clear=4.3); m = sum(R3) / 2; ribbon("sign_yellow", m - 1.6, m + 1.6, [(9.37, 4.72), (9.37, 4.95)])
ribbon("cover_giants", *R3, [(3.6, G + 3.55), (9.35, FC + .12)], uvs=(0, 1)); ribbon("cover_orange", *R3, [(3.6, G + 3.55), (3.62, G + 3.35)]); plate("cover_orange", R3[0] + .03, [(.4, G), (9.3, G), (9.3, FC), (8.7, FC), (.4, G + 2.0)])     # the club's orange cover over the players' race
a = R3[0] + (R3[1] - R3[0]) * .52; ribbon("board_blue", a, R3[1], [(.75, G), (.75, G + 1.3)], uvs=(0, .3)); slab("conc_light", a, R3[1], .76, .95, G, G + 1.32); rail(line(a, R3[1], .85, G + 1.32), .65, 1.5, 3)
# race 2 is a low portal with six rows carried over it
ribbon("race_floor", *R2, [(FR, G + .03), (22, G + .03)]); n = MAIN[6][0] - .4; slab("conc_light", *R2, n - .55, n, G + 2.2, G + 3.25); ribbon("vom_conc", *R2, [(n, G + 2.2), (22, G + 2.2)]); ribbon("vom_dark", *R2, [(22, G), (22, G + 2.2)]); rail(line(R2[0] + .1, R2[1] - .1, n - .45, G + 3.25), 1.05, 1.4, 6)
for s, sg in ((R2[0], -1), (R2[1], 1)): plate("conc_light", s + sg * .1, [(WALL, G), (BN, G), (BN, FC), (8.7, FC), (WALL, G + 2.0)], th=.2); rail([P(s + sg * .1, WALL + .1, G + 2.0), P(s + sg * .1, 8.7, FC)], .9, 1.9, 1)
# the wide way in between the north stand and the open end, the street carried over it
for a, b in ((RN2[0], ROUND), (0., RN2b[1] - 6.2)): ribbon("race_floor", a, b, [(FR, G + .03), (24, G + .03)]); slab("conc_light", a, b, 6.5, 24, FC - .7, FC); ribbon("vom_dark", a, b, [(23.8, G), (23.8, FC - .7)]); rail(line(a, b, 6.6, FC), 1.05, 1.5, 3)
for s in (RN2[0], RN2b[1] - 6.2): plate("vom_conc", s, [(6.5, G), (23.9, G), (23.9, FC - .1), (6.5, FC - .1)])                    # its side walls, to the back
a, b = RN2b[1] - 6.2, RN2b[1]; slab("conc_light", a, b, 2.4, 12, G, FC); rail([P(a + .1, 6.6, FC), P(a + .1, 2.5, FC), P(b - .1, 2.5, FC), P(b - .1, BN, FC)], 1.05, 1.5, 3); ribbon("race_floor", a, b, [(FR, G + .02), (2.4, G + .02)])
pickets(RN2[0], ROUND, G + .1, G + 1.7, WALL); pickets(0., a, G + .1, G + 1.7, WALL); pickets(a, b, G + .1, G + 1.7, WALL); pickets(RN1[0], RN1[1], G + .1, G + 1.7, WALL)
for s in (RN2[0], RN2b[1]): plate("conc_light", s, [(WALL, G), (BN + .3, G), (BN + .3, FC), (8.7, FC), (WALL, G + 2.0)], th=.3)
plate("steel_grey", START + .2, [(FR + .1, G), (.28, G), (.28, G + 1.05), (FR + .8, G + .27)])

# ---------------------------------------------------------------- the interchange benches before the north stand's wall
NODE = "benches"; a, b = DUG; FIT = (-2.14, -6.41, np.radians(-44.8), 85.1 + 7.6, 68.3 + 7.6)          # GroundModels.FIT's fence and the grass the game lays past it (Oval3D.SKIRT_OUT): paving only from there, or under the benches
def paved(s):
    for n in np.arange(FR + .6, WALL - .3, .1):
        x, _, z = P(s, n, 0) - [FIT[0], 0, FIT[1]]; u, v = x * np.cos(FIT[2]) + z * np.sin(FIT[2]), -x * np.sin(FIT[2]) + z * np.cos(FIT[2])
        if (u / FIT[3]) ** 2 + (v / FIT[4]) ** 2 > 1 or (a - .3 < s < b + .3 and n > -2.6): break
    return n
L = np.linspace(FEND + .1, END, 90)
for c, d in zip(L, L[1:]): ribbon("race_floor", c, d, [(paved((c + d) / 2), G + .02), (WALL, G + .02)])
ribbon("pit_white", a, b, [(.05, G), (.05, G + 2.3)]); slab("steel_white", a, b, -2.3, .1, G + 2.3, G + 2.42); Q = np.linspace(a, b, 7)
for s in Q: bx("steel_white", s, -2.15, G, G + 2.3, .1, .1); plate("pit_white", s, [(-1.9, G), (.05, G), (.05, G + 2.3), (-1.9, G + 2.3)])
for c, d in zip(Q, Q[1:]): slab("bench_orange", c + .5, d - .5, -.95, -.45, G + .38, G + .48); ribbon("bench_orange", c + .5, d - .5, [(-.37, G + .55), (-.3, G + 1.0)])

# ---------------------------------------------------------------- the concourse
NODE = "concourse"
ribbon("deck", START, S["E"][0], [(BN, FC), (13.5, FC)], 3.0); [ribbon("deck", a, b, [(n, FC), (26., FC)], 3.0) for a, b, n in ((S["E"][0], W0, BN), (W0, W1, BW), (W1, END, BN))]


# ------------------------------------------------------------------------------------------------ roofs
RF, RB, RT = 1.6, 27.4, .3
HV, HB = 20.87, 18.9                                                      # the valley's front edge and back edge
def sheet(s0, s1, hf, hb, step=1.6):
    """A roof: sheet, soffit, front gutter and back edge; hf(s), hb(s) the heights of its front and back."""
    f = lambda d: (lambda s: [(n, hf(s) + (hb(s) - hf(s)) * (n - RF) / (RB - RF) - d) for n in np.linspace(RF, RB, 5)])
    ribbon("roof_top", s0, s1, f(0), step, "roofs"); ribbon("roof_under", s0, s1, f(RT), step, "roofs")
    ribbon("fascia", s0, s1, lambda s: [(RF, hf(s) - RT - .12), (RF - .05, hf(s) + .06), (RF + .25, hf(s) + .06), (RF + .25, hf(s))], step, "roofs"); ribbon("fascia_back", s0, s1, lambda s: [(RB, hb(s)), (RB, hb(s) - RT - .15)], step, "roofs")
    for s in (s0, s1): plate("fascia", s, [(RF, hf(s) - RT), (RB, hb(s) - RT), (RB, hb(s)), (RF, hf(s))], "roofs")


def ribs(s0, s1, hf, hb, step, rafters):
    """The purlins along a roof's underside and the rafters across it (R18 2026: eleven lines between the front gutter and the back wall)."""
    for n in np.linspace(RF + 1.6, RB - 2.2, 11):
        f = lambda s, n=n: hf(s) + (hb(s) - hf(s)) * (n - RF) / (RB - RF) - RT; ribbon("purlin", s0, s1, lambda s: [(n - .07, f(s)), (n - .07, f(s) - .16), (n + .07, f(s) - .16), (n + .07, f(s))], step, "roofs")
    for s in rafters: L = [P(s, n, hf(s) + (hb(s) - hf(s)) * (n - RF) / (RB - RF) - RT - .08) for n in (RF + .4, RB - .6)]; add("purlin", beam(L[0], L[1], .14, .18), node="roofs")


K.paint("purlin", (122, 116, 114), rough=.75)
ROOF = {}
def height(k, s, n): hf, hb = ROOF[k]; return hf(s) + (hb(s) - hf(s)) * (n - RF) / (RB - RF)
for k in OLD:
    a, b = S[k]; q = np.linspace(a, b, 6); hf = lambda s, q=q: float(np.interp(s, q, [HV, HV + 2.7, HV + 3.75, HV + 3.75, HV + 2.7, HV])); hb = lambda s, q=q: float(np.interp(s, q, [HB, HB + .95, HB + 1.35, HB + 1.35, HB + .95, HB]))
    ROOF[k] = (hf, hb); [sheet(c, d, hf, hb, 3.2) for c, d in zip(q, q[1:])]; ribs(a, b, hf, hb, 4., np.linspace(a, b, 11)[1:-1])
    for j, (h1, h2) in enumerate(((4.4, 3.2), (2.3, 1.6), (2.3, 1.6), (4.4, 3.2))):   # the posts on the sheet that carry the cables
        for n, h in ((4., h1), (12.5, h2)): p = P(q[j + 1], n, height(k, q[j + 1], n)); add("steel_white", tube(p, p + [0, h, 0], .13, .11, 8), node="roofs"); add("steel_white", tube(p + [0, h, 0], p + [0, h + .12, 0], .2, .2, 8), node="roofs")
    for n, hh in ((4., (4.4, 2.3, 2.3, 4.4)), (12.5, (3.2, 1.6, 1.6, 3.2))):
        L = [P(q[j + 1], n, height(k, q[j + 1], n) + hh[j]) for j in range(4)]; [add("cable", beam(x, y, .04, .04), node="cables") for x, y in zip(L, L[1:])]
    for s in np.arange(a + 3, b - 2, 6.): c = P(s, RF + .8, hf(s) - RT - .25); add("steel_white", box(c, along(s) * .2, [0, .12, 0], out(s) * .15), node="roofs")
# the 2012 roofs: near flat along the front; booms from the masts out to the front edge
BE = lambda s: np.interp(s, _s, _b) % 360
hE = (lambda s: float(np.interp(BE(s), [72, 98, 108, 125, 134], [19.6, 20.1, 20.45, 20.75, HV])), lambda s: float(np.interp(BE(s), [72, 120, 134], [18.2, 18.35, HB])))
hN = (lambda s: float(np.interp((BE(s) - 300) % 360, [15, 31, 45, 55, 62], [HV, 20.95, 20.8, 20.4, 20.0])), lambda s: float(np.interp((BE(s) - 300) % 360, [15, 25, 62], [HB, 18.45, 18.2])))
ROOF["E"], ROOF["N"] = hE, hN; TRUSS = {}
for k in ("E", "N"):
    a, b = S[k]; sheet(a, b, *ROOF[k], 2.4); ribs(a, b, *ROOF[k], 4., np.linspace(a + 1.2, b - 1.2, int(round((b - a) / 7.6)) + 1)); N_ = int(round((b - a) / 7.6)); TRUSS[k] = np.linspace(a + 1.2, b - 1.2, N_ + 1)
    for s in TRUSS[k]:
        z = lambda n: P(s, n, height(k, s, n)); top = z(17.5) + [0, 3.6, 0]; add("steel_white", tube(z(17.5), top + [0, .5, 0], .22, .2, 8), node="roofs"); add("steel_white", beam(top - [0, .3, 0], z(2.4) + [0, .25, 0], .26, .4), node="roofs")
        for n, f in ((12.6, .33), (8.2, .62)): c = top - [0, .3, 0] + (z(2.4) + [0, .25, 0] - top + [0, .3, 0]) * f; [add("steel_white", beam(c, z(n + dn), .12, .12), node="roofs") for dn in (-1., 1.)]
        for ds in (-2.4, 2.4): e = P(s + ds, 25.6, height(k, s, 25.6)); add("steel_white", beam(top, e, .14, .14), node="roofs")
    for s, t in zip(TRUSS[k], TRUSS[k][1:]): add("steel_white", beam(P(s, 17.5, height(k, s, 17.5) + 3.7), P(t, 17.5, height(k, t, 17.5) + 3.7), .06, .06), node="roofs")
    for s in np.arange(a + 3, b - 2, 5.): c = P(s, RF + .8, ROOF[k][0](s) - RT - .25); add("steel_white", box(c, along(s) * .2, [0, .12, 0], out(s) * .15), node="roofs")
K.paint("roof_lamp", (236, 238, 240), rough=.5, em=5); K.paint("engie_down", (250, 236, 200), rough=.6); K.paint("speaker_box", (66, 66, 68), rough=.8)
def floods(k, u):
    """A bank of six floods in one row just inside a roof's front edge, from the share u of the roof's length on (traced from the photos of March 2018 and 2024)."""
    s0 = S[k][0] + (S[k][1] - S[k][0]) * u
    for i in range(6):
        s = s0 + .94 * i; o, t = out(s), along(s); c = P(s, RF + .5, height(k, s, RF + .5) - RT - .6); f = -o * .8 - np.array([0, .6, 0]); v = np.cross(f, t)
        add("lamp_body", box(c, t * .33, v * .3, f * .16), node="roofs"); g = c + f * .165; add("roof_lamp", quad(g - t * .3 - v * .27, g + t * .3 - v * .27, g + t * .3 + v * .27, g - t * .3 + v * .27), node="roofs"); add("steel_dark", beam(c, c + [0, .62, 0], .08, .08), node="roofs")
for k, u in (("MA", .875), ("SI", .872), ("SU", .06), ("ME", .03), ("E", .26), ("E", .705), ("N", .267), ("N", .825)): floods(k, u)      # none on the Vincent Fairfax: neither photo shows one there
for k, s in (("E", S["E"][1] - .15), ("N", S["N"][0] + .15)): add("steel_white", beam(P(s, RF, height(k, s, RF) - RT - .1), P(s, RB, height(k, s, RB) - RT - .1), .3, .42), node="roofs")      # the white edge down the end of each 2012 roof (R18 2026)
def under_roof(m, k, s, n, a, b, h, drop): p = P(s, n, height(k, s, n) - RT - drop); add(m, box(p, along(s) * a, [0, h, 0], out(s) * b), node="roofs")
for k, L in dict(MA=(.22, .78), SI=(.22, .78), VF=(.22, .78), SU=(.22, .78), ME=(.22, .77), E=(.615, .86), N=(.07, .54, .9)).items():        # the speakers, hung 5.5 m back from the edge
    for u in L: s = S[k][0] + (S[k][1] - S[k][0]) * u; under_roof("cream_panel" if k == "N" else "speaker_box", k, s, 5.5, .62, .4, .38, .8); add("steel_dark", beam(P(s, 5.5, height(k, s, 5.5) - RT), P(s, 5.5, height(k, s, 5.5) - RT - .45), .1, .1), node="roofs")
for k in OLD + ("E", "N"):                                                # the small lights in the ceiling over the back rows: fifteen a stand, on the 2012 stands one at each column
    a, b = S[k]
    for s in (np.linspace(a + .02 * (b - a), b - .02 * (b - a), 15) if k in OLD else TRUSS[k][1:-1] if k == "E" else TRUSS[k][4:-1]):
        n = 18.6 if k in OLD else 17.2; c = P(s, n, height(k, s, n) - RT - .03); t_, o_ = along(s) * .2, out(s) * .2; add("engie_down", quad(c - t_ - o_, c + t_ - o_, c + t_ + o_, c - t_ + o_), node="roofs")

# ------------------------------------------------------------------------------------------------ the 1998 stands
UN0, UF0, UR, UN = 13.3, 11.75, .54, 11; uf = lambda i: UF0 + UR * i; UB = UN0 + .8 * UN - .4


def glazed(m, a, b, n, y0, y1, every=1.6, frame="steel_dark"):
    ribbon(m, a, b, [(n, y0), (n, y1)]); q = np.arange(a, b + .01, (b - a) / max(1, round((b - a) / every)))
    for s in q: bx(frame, s, n - .03, y0, y1, .07, .1)
    for y in (y0, y1): L = line(a, b, n - .03, y); [add(frame, beam(x, z, .1, .08)) for x, z in zip(L, L[1:])]


def wide(s, w, n=15.5): return w / float(np.linalg.norm(P(s + .5, n, 0) - P(s - .5, n, 0)))      # w metres at n behind the front, as a stretch of the front's own curve
def vomitory(vs0, vs1, n0, f0, rise, i0, i1, back, down_to, wall=.3, sign=None, open_side=0, headh=2.25, start=None, far=1.6, lip=.92):
    """A mouth in an upper tier: rows i0..i1 taken out between vs0 and vs1, a landing at row i0's floor. down_to a number: a stair going DOWN under the stand to it, from
    `start` m behind the landing's front; None: a level way through to the gallery behind the stand. Side walls with their tops up the rake, a head beam under the row
    behind, rails; open_side: -1, 1 or 0 (both), where the aisle's landing walks in; on the other side the wall starts `far` m back."""
    F = f0 + rise * i0; na = n0 + .8 * i0 - .4; nb = n0 + .8 * (i1 + 1) - .4; tw = wide(vs0, wall); a, b = vs0 + tw, vs1 - tw; H = F + headh; rk = lambda n: f0 + rise * max(0, (n - n0 + .4) / .8) + lip
    if down_to is None: n1 = n2 = nb; ribbon("tread", vs0, vs1, [(na, F), (nb, F)]); foot = [(nb, F - .3)]
    else:
        R = int(np.ceil((F - down_to) / .172)); g = .28; h = (F - down_to) / R; n1 = na + start if start else nb + .4; ribbon("tread", vs0, vs1, [(na, F), (n1, F)])
        for j in range(R): ribbon("step_edge", a, b, [(n1 + g * j, F - h * j), (n1 + g * j, F - h * (j + 1)), (n1 + g * (j + 1), F - h * (j + 1))])
        n2 = n1 + g * R; ribbon("vom_conc", a, b, [(n1, F - .35), (n2, down_to - .3)]); ribbon("tread", a, b, [(n2, down_to), (min(back, n2 + 1.6), down_to)]); foot = [(n1, F - .3), (n2, down_to - .3), (n2, H)]
    for s, sg in ((vs0 + tw / 2, -1), (vs1 - tw / 2, 1)):
        n_ = na + (.95 if open_side in (0, sg) else far)
        plate("vom_conc", s, [(n_, F - .3)] + foot + [(nb, H), (nb, rk(nb)), (n_, rk(n_))], th=wall)
        if down_to is not None: add("steel_galv", beam(P(s - sg * (tw / 2 + .06), n1 - .3, F + .95), P(s - sg * (tw / 2 + .06), n2, down_to + .95), .05, .05), node="rails")
        L = [P(s, n_, rk(n_)), P(s, nb, rk(nb))]; e = np.array([0, .12 if lip > .5 else .95 - lip, 0]); add("steel_galv", beam(L[0] + e, L[1] + e, .05, .05), node="rails"); [add("steel_galv", beam(L[0] + (L[1] - L[0]) * f_, L[0] + (L[1] - L[0]) * f_ + e, .045, .045), node="rails") for f_ in ((0, .33, .67, 1) if lip < .5 else ())]
    ribbon("vom_conc", vs0, vs1, [(nb, H), (nb, rk(nb) - .1), (nb + .14, rk(nb) - .1), (nb + .14, f0 + rise * (i1 + 1))])
    if down_to is not None: ribbon("vom_conc", a, b, [(nb, H), (n2, H)])
    if lip < .5: L = [P(vs0, nb + .07, rk(nb) - .1), P(vs1, nb + .07, rk(nb) - .1)]; e = np.array([0, .8, 0]); add("steel_galv", beam(L[0] + e, L[1] + e, .05, .05), node="rails"); add("steel_galv", beam(L[0] + e / 2, L[1] + e / 2, .035, .035), node="rails"); [add("steel_galv", beam(L[0] + (L[1] - L[0]) * f_, L[0] + (L[1] - L[0]) * f_ + e, .045, .045), node="rails") for f_ in (0, .5, 1)]
    if sign: ribbon(sign, a + .05, b - .05, [(nb - .03, H + .04), (nb - .03, rk(nb) - .14)], uvs=(0, 1))
    return (vs0, vs1, set(range(i0, i1 + 1)))


def under(m, A, B, p, q, holes, F, headh):
    """The sloping underside of a tier from p to q (n, y); at a mouth it starts over the mouth's head, so the stair is open."""
    n = p[0] + (F + headh - p[1]) * (q[0] - p[0]) / (q[1] - p[1]); c = [(a, b) for a, b, _ in holes]
    for a, b in minus(A, B, c): ribbon(m, a, b, [p, q])
    for a, b in c: ribbon(m, a, b, [(n, F + headh), q])


GAL, GAO = 18.5, 25.6; OPEN_ = ("VF", "SI")                                # the gallery behind the old stands' openings, at row two's floor; open to the street behind the two stands the main entrance's photo shows
for k in OLD:
    A, B = S[k]; NODE = "stand_" + k; q = bays(k); side = -1 if k in ("MA", "SI") else 1; name = dict(MA="MA", SI="SI", VF="VF", SU="SU", ME="ME")[k]; m_ = lambda w: wide((A + B) / 2, w)
    # one bay, counted in the photo of the Martin and Angus Stand (R18 2026): a 1.25 m aisle, a 2.4 m opening beside it with walls .3 m thick, thirteen seats, then the next aisle. Before the
    # opening a landing at row two's floor, three seats' width past it (the wheelchair places), and from its end the few steps to the front row, which runs on before it.
    holes, bay, aisles, low_, land = [], [], [A + m_(.75), B - m_(.75)], [], []
    for j, s in enumerate(q[1:-1]):
        sd = side if k != "VF" else (-1 if j < 2 else 1); t_ = lambda x: s + sd * -m_(x); span = lambda x, y: tuple(sorted((t_(x), t_(y))))       # t_: metres from the bay's line, away from the aisle
        aisles.append(t_(-.68)); v = span(0, 2.4); holes.append(vomitory(*v, UN0, UF0, UR, 1, 6, 25.5, None, open_side=sd, headh=2.6, lip=.2)); c = span(2.4, 3.95); bay.append((*c, {2})); low_.append(t_(4.55)); land.append((span(-1.35, 5.2), span(-1.35, 3.95), v))
        F = uf(1); ribbon("tread", *c, [(UN0 + 1.2, F), (UN0 + 2.0, F)]); ribbon("riser", *c, [(UN0 + 2.0, F), (UN0 + 2.0, uf(3))]); plate("riser", t_(3.95), [(UN0 + 1.2, F), (UN0 + 2.0, F), (UN0 + 2.0, uf(2)), (UN0 + 1.2, uf(2))])
        rail(line(*span(-1.35, 3.95), UN0 + .46, F), 1.05, 1.5, 4); rail([P(t_(3.95), UN0 + .46, F), P(t_(3.95), UN0 + 1.2, F)], 1.05, 1.0, 4)
    rows(A, B, UN0, UF0, UR, UN, holes + bay); ribbon("tread", A, B, [(12.4, UF0), (UN0 - .4, UF0)])
    for i_, s in enumerate(aisles): steps(s, 1.22, UN0, UF0, UR, 1 if i_ > 1 else 0, 10, 3); aisle_rail(s + m_(.45), UN0, UF0, UR, 2, 10)
    for s in low_: steps(s, 1.1, UN0, UF0, UR, 0, 1, 3); rail([P(s, UN0 + .1, UF0 + .02), P(s, UN0 + .75, uf(1))], .9, .9, 1)
    for i in range(UN):
        w_ = m_(.4) if i == 10 else m_(.64); cut = [(s - w_, s + w_) for s in (aisles if i else aisles[:2])] + [(a - .04, b + .04) for a, b, r in holes + bay if i in r] + ([l_[0] for l_ in land] if i == 1 else []) + ([(s - m_(.6), s + m_(.6)) for s in low_] if i == 0 else [])
        for a, b in minus(A + .15, B - .15, cut): seat_row(a + .02, b - .02, UN0 + .8 * i, uf(i), "seat_engie_red")
    # the gallery: its floor, the wall between it and the tier with a way through at each opening, lights, and at the two stands of the photo the back wide open
    F = uf(1); slab("conc_light", A, B, GAL, GAO + .3, F - .3, F, "soffit"); mth = [h_[:2] for h_ in holes]
    for a, b in minus(A + 1.2, B - 1.2, mth): ribbon("cream_panel", a, b, [(GAL + .1, F), (GAL + .1, 14.35)])
    for a, b in mth: ribbon("cream_panel", a, b, [(GAL + .1, F + 2.6), (GAL + .1, 14.9)]) if F + 2.6 < 14.9 else None
    for s in (A, B): rail([P(s, 20.3, F), P(s, GAO + .2, F)], 1.05, 1.5, 3)
    if k in OPEN_:
        eave = lambda s, k=k: height(k, s, RB - .3) - RT
        if k == "VF": ribbon("cream_panel", A, B, [(GAO + .3, F - .3), (GAO + .3, F + 1.1), (GAO + .15, F + 1.1), (GAO + .15, F)]); m = (A + B) / 2; w = m_(5.6); ribbon("name_VF", m - w, m + w, [(GAO + .33, F + .2), (GAO + .33, F + 1.0)], uvs=(1, 0)) 
        else: ribbon("conc_light", A, B, [(GAO + .3, F - .3), (GAO + .3, F + .25), (GAO + .15, F + .25), (GAO + .15, F)]); rail(line(A, B, GAO + .22, F + .25), .85, 1.8, 2)
        Q_ = np.linspace(A + .4, B - .4, 11); ch = lambda s: P(s, 24.6, eave(s) - 3.3)                                    # the raking truss under the roof's back edge: a lower chord, its zigzag, a leg to the gallery at each bay
        for c, d in zip(Q_, Q_[1:]): m = (c + d) / 2; add("steel_white", beam(ch(c), ch(d), .2, .2), node="roofs"); [add("steel_white", beam(ch(e), P(m, RB - .3, eave(m)), .16, .16), node="roofs") for e in (c, d)]
        for s in Q_[::2]: add("steel_white", tube(P(s, GAO, F), ch(s), .13, None, 8), node="roofs"); add("steel_white", beam(ch(s), P(s, 21.9, eave(s) - 1.2), .16, .16), node="roofs")
        for s in np.arange(A + 2.4, B - 1, wide((A + B) / 2, 5.4)): c = P(s, 23.2, height(k, s, 23.2) - RT - .03); add("engie_down", quad(c - along(s) * .3 - out(s) * .3, c + along(s) * .3 - out(s) * .3, c + along(s) * .3 + out(s) * .3, c - along(s) * .3 + out(s) * .3), node="roofs")
    # the front: its band with the stand's name, a low rail over it
    ribbon("cream_panel", A, B, [(12.35, 11.6), (12.35, 12.42), (12.5, 12.42), (12.5, UF0)]); m, w = (A + B) / 2, 7.9; ribbon("name_" + name, m - w, m + w, [(12.33, 11.62), (12.33, 12.4)], uvs=(0, 1)); L = line(A, B, 12.42, 12.42)
    [add("steel_galv", beam(x + [0, .45, 0], z + [0, .45, 0], .05, .05), node="rails") for x, z in zip(L, L[1:])]; [add("steel_galv", beam(x, x + [0, .45, 0], .05, .05), node="rails") for x in line(A, B, 12.42, 12.42, 1.8)]
    ribbon("soffit", A, B, [(12.35, 11.6), (14.6, 11.6)]); under("soffit", A, B, (14.6, 11.6), (UB + .3, uf(10) - .45), holes, uf(1), 2.6); ribbon("cream_panel", A + 1.3, B - 1.3, lambda s, k=k: [(UB + .1, uf(10)), (UB + .1, height(k, s, UB + .1) - RT)])
    for s in np.linspace(A + 1.3, B - 1.3, 11): bx("conc_light", s, UB, uf(10), height(k, s, UB) - RT, .25, .3)
    for s, sg in ((A, -1), (B, 1)):                                       # the raked end walls and their rails
        plate("conc_light", s + sg * .16, [(12.35, 11.3), (14.7, 11.3), (22.2, 16.5), (22.2, 18.05), (14.9, 13.55), (14.9, 12.29), (12.35, 12.29)], th=.32); L = [P(s + sg * .16, n, y) for n, y in ((14.95, 13.6), (22.1, 18.05))]; [add("steel_galv", beam(x + [0, .5, 0], z + [0, .5, 0], .05, .05), node="rails") for x, z in (L,)]
        [add("steel_galv", beam(L[0] + (L[1] - L[0]) * f, L[0] + (L[1] - L[0]) * f + [0, .5, 0], .045, .045), node="rails") for f in np.linspace(0, 1, 6)]
        p = P(s - sg * .7, 13.9, FC); add("conc_light", tube(p, p + [0, 11.6 - FC, 0], .34, None, 12)); plate("conc_light", s + sg * .16, [(20.6, FC), (22.2, FC), (22.2, 16.6), (20.6, 15.5)], th=.32); [plate("clad_charcoal", s - sg * 1.1, o_, th=.15) for o_ in ([(15.2, FC), (22.2, FC), (22.2, uf(1) - .3), (15.95, uf(1) - .3), (15.2, 11.7)], [(16.6, uf(1) - .2), (18.6, uf(1) - .2), (18.6, 13.85)], [(20.3, uf(1)), (22.2, uf(1)), (22.2, 16.5), (20.3, 15.15)])]
    # level 2: a balcony with two rows over the blue band, or the Members' glazed rooms
    gl = [] if k not in ("SU", "ME") else [(A, B)] if k == "ME" else [((A + B) / 2, B)]; ba = minus(A, B, gl)
    for a, b in ba:
        slab("conc_light", a, b, 12.5, 17.5, 8.4, 9.2, "soffit"); ribbon("band_blue", a, b, [(12.42, 8.35), (12.42, 9.3)], uvs=(0, round((b - a) / 12))); ribbon("steel_dark", a, b, [(12.42, 9.3), (12.56, 9.3), (12.56, 9.2)]); rail(line(a + .05, b - .05, 12.6, 9.25), .95, 1.8, 1)
        slab("tread", a, b, 13.75, 15.2, 9.2, 9.5); glazed("glass_dark", a, b, 15.2, 9.5, 11.6, 1.9)
        for c, d in minus(a + .3, b - .3, [(s - .6, s + .6) for s in q[1:-1]]): seat_row(c, d, 13.25, 9.2, "seat_engie_red"); seat_row(c, d, 14.1, 9.5, "seat_engie_red")
    for a, b in gl:
        if k == "SU": slab("conc_light", a, b, 12.4, 17.5, 8.6, 9.0, "soffit"); glazed("glass_shop", a, b, 12.75, 9.0, 11.6, 1.9); plate("glass_shop", b, [(12.75, 9.0), (15.2, 9.0), (15.2, 11.6), (12.75, 11.6)])
        else: glazed("glass_shop", a, b, 14.7, 8.95, 11.6, 1.9); glazed("glass_shop", a, b, 14.7, FC + 1.15, 8.6, 1.9); slab("conc_light", a, b, 14.5, 17.5, 8.6, 8.95); ribbon("steel_grey", a, b, [(14.66, FC), (14.66, FC + 1.15)])     # two storeys of glass in steel frames
    # the concourse under it: columns, glass or shops behind
    for s in q[1:-1]: p = P(s, 13.7 if k == "ME" else 14.6, FC); add("conc_light", tube(p, p + [0, (11.6 if k == "ME" else 8.6) - FC, 0], .32, None, 12))
    for a, b in zip(q, q[1:]):
        if k == "ME": continue
        if k == "SU": glazed("glass_shop", a, b, 16.4, FC + .1, 8.6, 1.9)
        else:
            c, d = a + 1.3, b - 1.3; ribbon("brick_brown", a, c, [(16.4, FC), (16.4, 8.4)]); ribbon("brick_brown", d, b, [(16.4, FC), (16.4, 8.4)]); ribbon("vom_dark", c, d, [(16.4, 8.0), (16.4, 8.4)]); ribbon("lit_white", c, d, [(18.4, FC + 1.2), (18.4, 8.0)]); ribbon("clad_charcoal", c, d, [(18.4, FC), (18.4, FC + 1.2)])
            slab("steel_grey", c + .2, d - .2, 16.45, 17.0, FC, FC + 1.05); [plate("brick_brown", s, [(16.4, FC), (18.4, FC), (18.4, 8.4), (16.4, 8.4)]) for s in (c, d)]; ribbon("soffit", c, d, [(16.4, 8.0), (18.4, 8.0)]); ribbon("shop_orange" if int(c) % 3 else "cream_panel", c + .2, d - .2, [(16.37, 7.55), (16.37, 7.98)])

# ------------------------------------------------------------------------------------------------ the towers' gaps: the flat roof, landings, stairs
FOOT = [(58, 62.5), (5.5, 89), (-52.7, 91), (-98, 47), (-97.5, -12), (-72.8, -64.5)]; HEAD = [(53.3, 56), (3.5, 80), (-51.4, 82.3), (-89.3, 45), (-88.7, -9.8), (-65.5, -59.2)]
def flight(s0, s1, n0, n1, y0, y1):
    """A concrete stair along the stand from (s0, y0) up to (s1, y1), its rails both sides."""
    R = int(np.ceil(abs(y1 - y0) / .172)); q = np.linspace(s0, s1, R + 1); h = (y1 - y0) / R
    for j in range(R): c, d = sorted((q[j], q[j + 1])); ribbon("step_edge", c, d, [(n0, y0 + h * (j + 1)), (n1, y0 + h * (j + 1))]); A = P([q[j]] * 2 + [q[j]] * 2, [n0, n1, n1, n0], [y0 + h * j] * 2 + [y0 + h * (j + 1)] * 2); add("riser", quad(*A))
    A = P([s0, s0, s1, s1], [n0, n1, n1, n0], [y0 - .3, y0 - .3, y1 - .3, y1 - .3]); add("vom_conc", quad(*A))
    for n in (n0, n1): a, b = P(s0, n, y0), P(s1, n, y1); add("vom_conc", quad(a - [0, .32, 0], b - [0, .32, 0], b + [0, .02, 0], a + [0, .02, 0])); rail([a + [0, .05, 0], b + [0, .05, 0]], .95, 1.2, 2)


for g, (a, b) in enumerate(GAPS):
    NODE = "gap%d" % (g + 1); hv = lambda n: HV + (HB - HV) * (n - RF) / (RB - RF)
    for c, d, n0, n1 in ((a, b, RF, 2.3), (a, a + .7, 2.3, 5.6), (b - .7, b, 2.3, 5.6), (a, b, 5.6, RB)):
        ribbon("deck_pale", c, d, [(n0, hv(n0)), (n1, hv(n1))]); ribbon("deck_pale", c, d, [(n0, hv(n0) - .35), (n1, hv(n1) - .35)]); [ribbon("deck_pale", c, d, [(n, hv(n)), (n, hv(n) - .35)]) for n in (n0, n1)]
    for s in (a + .7, b - .7): plate("deck_pale", s, [(2.3, hv(2.3) - .35), (5.6, hv(5.6) - .35), (5.6, hv(5.6)), (2.3, hv(2.3))])
    ribbon("fascia", a, b, [(RF - .06, HV - .5), (RF - .06, HV + .06), (RF + .3, HV + .06), (RF + .3, HV)]); slab("deck_pale", a + 1, b - 1, 19.5, 20.2, hv(19.8), hv(19.8) + .55)
    # landings at the balcony's level and at the upper tier's second row, stairs between them
    y1, y2 = 9.2, uf(1); u0, u1 = a + 1.0, a + 6.6; X = b if u1 < b - 1.2 else b
    for c, d, n0, n1 in ((a, b, 13.0, 17.2), (u1, b, 17.2, 18.8), (a, u0, 17.2, 18.8), (a, b, 18.8, 20.4)) if g != 4 else (): slab("conc_light", c, d, n0, n1, y1 - .3, y1)
    for c, d, n0, n1 in ((a, b, 13.0, 15.2), (u1, b, 15.2, 16.8), (a, u0, 15.2, 16.8), (a, b, 16.8, 20.4)) if g != 4 else (): slab("conc_light", c, d, n0, n1, y2 - .3, y2)
    if g == 4:
        slab("conc_light", a, b, 13.0, 22.0, y2 - .4, y2); rail(line(a + .1, b - .1, 13.1, y2), 1.05, 1.5, 2)
        for j in range(6): slab("step_edge", a + .5, b - .5, 13.6 + .3 * j, 22, FC + .17 * j, FC + .17 * (j + 1))
        glazed("glass_shop", a, b, 16.2, FC + 1.02, 8.7, 1.5); glazed("glass_shop", a, b, 16.2, 8.95, y2 - .4, 1.5); slab("conc_light", a, b, 16.1, 16.5, 8.7, 8.95)
        ribbon("cream_panel", a, b, [(19.6, y2), (19.6, hv(19.6) - .35)]); m = (a + b) / 2; slab("steel_grey", m - 2.6, m + 2.6, 18.2, 19.5, y2 + 1.3, y2 + 2.7); slab("cream_panel", m - 2.6, m + 2.6, 18.2, 19.5, y2, y2 + 1.3)
        for ds in (-1.7, 0, 1.7):
            p = P(m + ds, 18.17, y2 + 2.0); o = out(m + ds); add("vom_dark", tube(p, p - o * .03, .52, None, 14)); L = [P(m + ds, n, y) for n, y in ((18.9, y2 + 2.7), (18.9, hv(19) - 1.1), (17.6, hv(17.6) - .5))]; [add("steel_grey", beam(x, z, .7, .55)) for x, z in zip(L, L[1:])]
        [bx("conc_light", s, 14.4, FC, y2 - .3, .55, .55) for s in (a + 1.2, b - 1.2)]; rail(line(a, b, 25.9, STREET), 2.1, 2.0, 9, "steel_dark"); continue
    flight(u0, u1, 17.3, 18.7, FC, y1); flight(u0, u1, 15.3, 16.7, y1, y2)
    for y, n0, n1 in ((y1, 17.2, 18.8), (y2, 15.2, 16.8)): rail(line(a + .1, b - .1, 13.1, y), 1.05, 1.5, 2); rail(line(a + .1, b - .1, 20.3, y), 1.05, 1.5, 2); rail(line(u0, u1, n0 - .05, y), 1.0, 1.4, 2); rail(line(u0, u1, n1 + .05, y), 1.0, 1.4, 2); rail([P(u0 - .05 if y == y1 else u0 - .05, n0, y), P(u0 - .05, n1, y)], 1.0, 1.4, 2) if y == y2 or y == y1 else None
    for s in (a + 1.2, b - 1.2):
        for n in (14.4, 19.8): bx("conc_light", s, n, FC, y2 - .3, .55, .55)
    rail(line(a, b, 25.9, STREET), 2.1, 2.0, 9, "steel_dark")             # the fence to the street


# ------------------------------------------------------------------------------------------------ the 2012 east stand
NODE = "stand_E"; A, B = S["E"][0] + .9, ES; EN0, EF0, ER, EN = 6.6, 8.8, .39, 17; ef = lambda i: EF0 + ER * i; EB = EN0 + .8 * EN - .4; holes = []; full = []; short = []
for s in EV: w_ = lambda x: wide(s, x, 11.); holes.append(vomitory(s, s + w_(2.6), EN0, EF0, ER, 3, 8, 25.5, FC, .3, "vom_sign", 0, .8, 1.5)); full.append(s - w_(.72)); short.append(s + w_(3.2))      # R18 2026: three rows before it, its head at the tenth
rows(A, B, EN0, EF0, ER, EN, holes); ribbon("tread", A, B, [(6.1, EF0), (EN0 - .4, EF0)])
for s in full: steps(s, 1.3, EN0, EF0, ER, 0, 16, 2); aisle_rail(s - .5, EN0, EF0, ER, 4, 16)
for s in short: steps(s, 1.1, EN0, EF0, ER, 0, 3, 2); rail([P(s - .5, EN0 + .8 * 4 - .4, ef(4)), P(s + .5, EN0 + .8 * 4 - .4, ef(4))], .95, 1.0, 2)
for i in range(EN):
    cut = [(s - .67, s + .67) for s in full] + ([(s - .57, s + .57) for s in short] if i < 4 else []) + [(a - .04, b + .04) for a, b, r in holes if i in r]
    for a, b in minus(A + .15, B - .15, cut): seat_row(a + .02, b - .02, EN0 + .8 * i, ef(i), lambda s: (lambda u: "seat_engie_orange" if u < .07 else "seat_engie_pale" if u < .11 else "seat_engie_red")(rng.rand() / max(.12, float(np.interp(s, [A, A + 40], [1.2, .12])))))      # sun-paled chairs through its northern half (R18 2026)
ribbon("band_blue", A, B, [(6.0, 7.95), (6.0, 8.92)], uvs=(0, round((B - A) / 12))); ribbon("steel_grey", A, B, [(6.0, 8.92), (6.14, 8.92), (6.14, EF0)]); rail(line(A, B, 6.12, 8.9), .5, 1.8, 0); ribbon("conc_back", A, B, [(6.0, 7.95), (7.2, 7.95)]); under("conc_back", A, B, (7.2, 7.95), (EB, ef(16) - .55), holes, ef(3), .8); ribbon("conc_back", A, B, [(EB, ef(16) - .55), (EB, ef(16) + 1.05), (EB + .15, ef(16) + 1.05), (EB + .15, ef(16) - .5)])
for s, sg in ((A, -1), (B, 1)):
    plate("conc_light", s + sg * .18, [(6.0, 7.95), (7.2, 7.95), (EB + .15, ef(16) - .6), (EB + .15, ef(16) + 1.15), (6.0, 8.95)], th=.36); L = [P(s + sg * .18, 6.1, 8.95), P(s + sg * .18, EB, ef(16) + 1.12)]; rail(L, .4, 1.8, 0)
for s in np.arange(A + .3, B, 1.27): p = P(s, EB + .08, ef(16) + 1.05); add("steel_dark", beam(p, P(s, EB + .08, height("E", s, EB) - RT), .07, .09))
for j, s in enumerate(TRUSS["E"][1:-1]):                                  # columns behind the top row, the raked frames and their legs under the tier
    p = P(s, EB + 1.6, FC); add("steel_white", tube(p, [p[0], height("E", s, EB + 1.6) - RT, p[2]], .36, None, 12)); L = [P(s, 7.0, 7.6), P(s, EB, ef(16) - .9)]; add("conc_back", beam(L[0], L[1], .5, .8)); add("conc_back", beam(P(s, 13.4, FC), P(s, 11.2, 9.6), .6, .8)); add("conc_back", beam(P(s, 17.6, FC), P(s, 17.6, 13.2), .6, .7))
for a, b in zip(EV, EV[1:]):                                              # the food stands under it, daylight beside the stairs
    c, d = a + 4.4, b - 2.2; ribbon("clad_charcoal", c, d, [(16.6, FC), (16.6, 8.7), (21, 8.7), (21, FC)]); [plate("clad_charcoal", s, [(16.6, FC), (21, FC), (21, 8.7), (16.6, 8.7)]) for s in (c, d)]; ribbon("lit_white", c + .8, d - .8, [(16.56, 7.75), (16.56, 7.95)]); ribbon("glass_shop", c + .8, d - .8, [(16.56, FC + 1.1), (16.56, 7.6)]); slab("steel_grey", c + .6, d - .6, 16.1, 16.6, FC + .95, FC + 1.08)

# ------------------------------------------------------------------------------------------------ the 2012 north stand
NODE = "stand_N"; A, B = S["N"]; A += .6; B -= 1.0; MID = sb(333.6); MB = sb(331.6); na = [A + 1.0] + [sb(b) for b in (323.6, 330.6, 337.0, 341.6, 346.2, 350.8, 355.4)] + [B - 1.0]
rows(A, B, EN0, EF0, ER, 4); ribbon("tread", A, B, [(6.1, EF0), (EN0 - .4, EF0)]); [steps(s, 1.3, EN0, EF0, ER, 0, 3, 2, top=10.35) for s in na]
for i in range(4):
    for a, b in minus(A + .15, B - .15, [(s - .67, s + .67) for s in na]): seat_row(a + .02, b - .02, EN0 + .8 * i, ef(i), "seat_engie_red")
ribbon("band_blue", A, B, [(6.0, 7.95), (6.0, 8.92)], uvs=(0, round((B - A) / 12))); ribbon("steel_grey", A, B, [(6.0, 8.92), (6.14, 8.92), (6.14, EF0)]); rail(line(A, B, 6.12, 8.9), .5, 1.8, 0); ribbon("conc_back", A, B, [(6.0, 7.95), (24.5, 7.95)])
ribbon("deck", A, B, [(9.4, 10.35), (24.5, 10.35)]); ribbon("riser", A, B, [(9.4, ef(3)), (9.4, 10.35)]); [plate("conc_light", s + sg * .18, [(6, 7.95), (10.2, 7.95), (10.2, 11.3), (6, 8.95)], th=.36) for s, sg in ((A, -1), (B, 1))]
for a, b in minus(MID, B - .3, [(s - .7, s + .7) for s in na]):           # the open boxes: their white fronts, tables behind
    m = (a + b) / 2; [(slab("pit_white", c + .25, d - .25, 9.5, 9.62, 10.35, 11.35), slab("steel_grey", c + .6, d - .6, 10.6, 11.3, 11.05, 11.12), bx("steel_dark", (c + d) / 2, 10.95, 10.35, 11.05, .3, .3)) for c, d in ((a, m), (m, b))]
for s in na[1:-1] + [MID + .4]: (bx("conc_light", s + 1.6, 12.6, FC, 12.2, .55, .55) if s > MID - 1 else None); bx("conc_light", s + 1.6, 12.6, FC, 7.95, .5, .5)
glazed("glass_dark", MID, B - .4, 16.4, 10.35, 12.2, 2.2); ribbon("conc_back", MB, B, [(11.9, 12.2), (24.5, 12.2)])
# the second band and its five rows, the dark bars behind, the round columns
a0 = MB + .1; ribbon("band_blue", a0, B, [(11.85, 12.2), (11.85, 13.15)], uvs=(0, round((B - a0) / 12))); ribbon("steel_grey", a0, B, [(11.85, 13.15), (12.0, 13.15), (12.0, 13.0)]); rail(line(a0, B, 11.95, 13.1), .5, 1.8, 0); TN0, TF0 = 12.6, 13.0; tf = lambda i: TF0 + ER * i
rows(MID, B, TN0, TF0, ER, 5); ribbon("tread", MID, B, [(12.0, TF0), (TN0 - .4, TF0)]); ta = [MID + .9] + [s for s in na if MID + 4 < s < B - 4] + [B - .9]; [steps(s, 1.2, TN0, TF0, ER, 0, 4, 2, top=tf(4) + .36) for s in ta]
for i in range(5):
    for a, b in minus(MID + .2, B - .2, [(s - .62, s + .62) for s in ta]): seat_row(a + .02, b - .02, TN0 + .8 * i, tf(i), "seat_engie_red")
yd = tf(4) + .36; ribbon("riser", MID, B, [(16.2, tf(4)), (16.2, yd)]); ribbon("deck", MID, B, [(16.2, yd), (24.5, yd)]); [plate("conc_light", s, [(11.85, 12.2), (16.2, 12.2), (16.2, yd + 1.0), (11.85, 13.2)], th=.3) for s in (B,)]
ribbon("clad_charcoal", MID, B - 6, [(21.5, yd), (21.5, yd + 2.5)]); ribbon("vom_dark", MID, B - 6, [(21.5, yd + 2.5), (24.5, yd + 2.5)])
for s in TRUSS["N"]:
    if MID + 1 < s < B - .5: p = P(s, 17.5, yd); add("cream_panel", tube(p, [p[0], height("N", s, 17.5) - RT, p[2]], .38, None, 14)); add("steel_grey", tube(p + [0, 2.35, 0], p + [0, 2.45, 0], .8, .8, 14))
    if s < B - .5: p = P(s, 17.5, FC); add("conc_light", tube(p, p + [0, 2.35, 0], .38, None, 12))
# the closed rooms: charcoal bands, the glass between them, the stand's name
ribbon("clad_charcoal", A, MID, [(9.7, 10.35), (9.7, 11.05)]); glazed("glass_shop", A, MID, 10.3, 11.05, 12.2, 2.4); ribbon("clad_charcoal", A, MID, [(10.3, 12.2), (9.55, 12.2), (9.55, 14.05), (9.9, 14.05)]); glazed("glass_shop", A, MID, 9.9, 14.05, 16.4, 2.6); ribbon("clad_charcoal", A, MID, [(9.9, 16.4), (9.4, 16.4), (9.4, 17.75), (22, 17.75)])
for s in (A, MID): plate("clad_charcoal", s, [(9.6, 12.2), (22, 12.2), (22, 17.75), (9.6, 17.75)])
ribbon("lit_white", A + 7, MID - 7, [(15.5, 14.2), (15.5, 16.3)]); ribbon("deck", A, MID, [(9.9, 14.05), (15.5, 14.05)]); m = A + (MID - A) * .56; ribbon("name_SR", m - 3, m + 3, [(9.5, 12.75), (9.5, 13.5)], uvs=(0, 1))
for s in TRUSS["N"]:
    if s < MID: add("steel_under", beam(P(s, 13.5, 17.75), P(s, 8.0, height("N", s, 8) - RT), .2, .25)); add("steel_under", beam(P(s, 13.5, 17.75), P(s, 13.5, height("N", s, 13.5) - RT), .2, .2)); add("steel_under", beam(P(s, 13.5, 17.75), P(s, 17., height("N", s, 17) - RT), .18, .2))
for a, b in zip([A] + na[1:-1], na[1:-1] + [B]):                          # shops along its concourse
    c, d = a + 1, b - 1
    if d - c > 3: ribbon("brick_brown", a, b, [(20, FC), (20, 7.95)]); ribbon("lit_white", c + .5, d - .5, [(19.96, FC + 1.1), (19.96, 7.2)]); slab("steel_grey", c + .4, d - .4, 19.3, 19.9, FC + .95, FC + 1.08)
# its east end: the concrete stair, white sides
NODE = "stair_N"; q = 1.2 + sb(6.0); base = P(0.6, 19.5, STREET); t, o = along(.6), out(.6); st = lambda u, v, y: base + t * u + o * v + np.array([0, y, 0])
add("conc_light", box(st(-3.2, 0, 5.7), t * 1.3, [0, 5.7, 0], o * 2.6))
for y0, y1, v in ((0, 4.75, -1.4), (4.75, 7.4, 1.4), (7.4, 9.2, -1.4)):
    a, b = st(5.2 if v < 0 else -1.6, v, y0), st(-1.6 if v < 0 else 5.2, v, y1); R = int(np.ceil((y1 - y0) / .175))
    for j in range(R): c = a + (b - a) * (j + .5) / R; c[1] = a[1] + (y1 - y0) * (j + 1) / R - .1; add("step_edge", box(c, (b - a) * [1, 0, 1] / R / 2 * 1.02, [0, .1, 0], o * 1.2))
    for w in (-1.25, 1.25): add("pit_white", quad(a + o * w - [0, .3, 0], b + o * w - [0, .3, 0], b + o * w + [0, 1.05, 0], a + o * w + [0, 1.05, 0]))
    add("pit_white", quad(a - o * 1.25 - [0, .3, 0], a + o * 1.25 - [0, .3, 0], b + o * 1.25 - [0, .3, 0], b - o * 1.25 - [0, .3, 0]))
for y in (4.75, 7.4, 9.2):
    e = 5.2 if y == 7.4 else -1.6; sg = 1 if e > 0 else -1; c = st(e + sg * .8, 0, y - .1); add("conc_light", box(c, t * .85, [0, .12, 0], o * 2.65))
    for v in (-2.65, 2.65): add("pit_white", quad(st(e, v, y - .2), st(e + sg * 1.62, v, y - .2), st(e + sg * 1.62, v, y + 1.05), st(e, v, y + 1.05)))
    for u, v0, v1 in ((e + sg * 1.62, -2.65, 2.65),): add("pit_white", quad(st(u, v0, y - .2), st(u, v1, y - .2), st(u, v1, y + 1.05), st(u, v0, y + 1.05)))


# ------------------------------------------------------------------------------------------------ light towers: an upright mast, its head leaning in over the roof
def tower(foot, head, y0, wide, kink=36., bar=45., lamp=49.3, top=55., mast=None, depth=None):
    """foot, head: plan places of the mast and of the middle of the lamps' front; wide = [(y, width)]; mast = how far in the front legs stand at the kink."""
    f, h = np.array([foot[0], 0, foot[1]], float), np.array([head[0], 0, head[1]], float); L = np.linalg.norm(h - f); d = (h - f) / L; t = np.array([-d[2], 0, d[0]]); mast = mast or 1.7; W = lambda y: float(np.interp(y, *np.array(wide).T))
    fin = lambda y: float(np.interp(y, [y0, kink, bar, top], [.55 if depth is None else depth / 2, mast, mast + (L - mast) * .47, L])); fb = lambda y: float(np.interp(y, [y0, kink, bar, top], [-.6 if depth is None else -depth / 2, mast - 2.4, mast + (L - mast) * .47 - 2.1, L - 1.3]))
    F = lambda y, sg: f + d * fin(y) + t * sg * W(y) / 2 + [0, y, 0]; R = lambda y: f + d * fb(y) + [0, y, 0]; red = lambda a, b, r, n=6: add("tower_red", tube(a, b, r, None, n), node="light_towers"); lev = list(np.linspace(y0 + (.3 if depth else 4), kink, 9)) + list(np.linspace(kink, bar, 4)[1:]) + list(np.linspace(bar, top, 6)[1:])
    if depth is None:                                                    # the legs run together into one shoe
        for sg in (-1, 1): red(f + [0, y0, 0] + t * sg * .12, F(lev[0], sg), .26, 8)
        red(f + [0, y0, 0] - d * .1, R(lev[0]), .24, 8); add("tower_plate", box(f + [0, y0 + .1, 0], d * .6, [0, .12, 0], t * .6), node="light_towers")
    else: add("conc_light", box(f + [0, y0 + .15, 0], d * (depth / 2 + .7), [0, .3, 0], t * (W(y0) / 2 + .7)), node="light_towers"); [red(q, q2, .24, 8) for q, q2 in ((F(y0, 1), F(lev[0], 1)), (F(y0, -1), F(lev[0], -1)), (R(y0), R(lev[0])))]
    for i, (a, b) in enumerate(zip(lev, lev[1:])):
        for sg in (-1, 1): red(F(a, sg), F(b, sg), .21 if a < bar else .17, 8)
        red(R(a), R(b), .18, 8); red(F(a, -1), F(a, 1), .1); [red(F(a, sg), R(a), .08) for sg in (-1, 1)]
        if a < bar - .1: s = 1 if i % 2 else -1; red(F(a, s), F(b, -s), .075); [red(F(a, sg) if i % 2 else R(a), R(b) if i % 2 else F(b, sg), .07) for sg in (-1, 1)]
        if a >= bar - .1: red(R(a), (F(b, -1) + F(b, 1)) / 2, .07); red((F(a, -1) + F(a, 1)) / 2, (F(b, -1) + F(b, 1)) / 2, .1)
    add("tower_red", beam(F(bar, -1) - t * .7, F(bar, 1) + t * .7, .42, .42), node="light_towers"); red(F(top, -1), F(top, 1), .13); c = (F(kink, 1) + F(kink, -1)) / 2       # the crossbar the cables hang from; the lower landing
    add("steel_galv", quad(F(kink, -1) + d * .5, F(kink, 1) + d * .5, R(kink) + t * 1.2 - d * .3, R(kink) - t * 1.2 - d * .3), node="light_towers"); [red(c - [0, 0, 0], F(bar, sg), .11) for sg in (-1, 1)]
    for u in np.arange(-W(lamp) / 2 + .5, W(lamp) / 2 - .4, .42): a = max(bar + .4, float(np.interp(abs(u) * 2 + .4, [W(bar), W(lamp)], [bar, lamp]))); (add("tower_mesh", beam(f + d * (fin(a) + .05) + t * u + [0, a, 0], f + d * (fin(lamp) + .05) + t * u + [0, lamp, 0], .05, .16), node="light_towers") if a < lamp - .3 else None)
    fz = d * .87 - np.array([0, .5, 0]); uz = np.cross(t, fz); uz *= np.sign(uz[1])
    for j in range(4):
        y = lamp + (j + .5) * (top - lamp) / 4; w = W(y) - .7; red(F(y, -1) + d * .05, F(y, 1) + d * .05, .06)
        for i in range(11): c = f + d * (fin(y) + .3) + t * (-w / 2 + (i + .5) * w / 11) + [0, y, 0]; add("lamp_body", box(c, t * .3, uz * .33, fz * .15), node="light_towers"); g = c + fz * .16; add("lamp_face", quad(g - t * .27 - uz * .3, g + t * .27 - uz * .3, g + t * .27 + uz * .3, g - t * .27 + uz * .3), node="light_towers")
    a, b = R(lamp) , F(lamp, 1); add("steel_galv", quad(F(lamp, -1), F(lamp, 1), R(lamp) + t * W(lamp) * .4, R(lamp) - t * W(lamp) * .4), node="light_towers"); add("steel_galv", beam(R(lamp) - t * W(lamp) * .4 + [0, 1.1, 0], R(lamp) + t * W(lamp) * .4 + [0, 1.1, 0], .05, .05), node="light_towers")
    for sg in (-.2, .2): [add("tower_red", beam(R(p) + t * sg - d * .3, R(q) + t * sg - d * .3, .05, .05), node="light_towers") for p, q in zip(lev[:-5], lev[1:-4])]
    for y in np.arange(y0 + 4.5, bar, .6): add("tower_red", beam(R(y) - t * .2 - d * .3, R(y) + t * .2 - d * .3, .03, .03), node="light_towers")
    return F(bar, -1) - t * .7, F(bar, 1) + t * .7, t


ENDS = []
for (fx, hd), g in zip(zip(FOOT, HEAD), GAPS): ENDS.append(tower(fx, hd, FC, [(FC, .3), (10, .9), (21, 2.0), (36, 3.3), (45, 5.4), (49.3, 6.7), (55, 8.2)]))
OPENW = [(5.5, 3.7), (40, 3.5), (45, 4.6), (49.3, 6.2), (55, 8.0)]
TN = tower((23.5, -109), (22.6, -94.5), STREET, OPENW, 38., 45., mast=5.0, depth=3.2); TE = tower((98.5, -35.5), (85.2, -33.9), STREET, OPENW, 38., 45., mast=5.0, depth=3.2)
def hang(p, q, r=.05): add("cable", beam(p, q, r, r), node="cables")
for g, (e0, e1, t) in enumerate(ENDS):                                    # each fan of cables: to the roofs' posts and edges either side of the gap
    for k, sgn, end in ((ORDER[g], -1, S[ORDER[g]][1]), (ORDER[g + 1], 1, S[ORDER[g + 1]][0])):
        q = P(end + sgn * 9, 4, 20); e = min((e0, e1), key=lambda p: np.linalg.norm(p - q)); L = S[k][1] - S[k][0]
        if k in OLD:
            s = end + sgn * L / 5; [hang(e, P(s, n, height(k, s, n) + h)) for n, h in ((4., 4.4), (12.5, 3.2))]; [hang(e, P(end + sgn * 1.0, n, height(k, end + sgn * 1.0, n))) for n in (3., 13.)]
        else: [hang(e, P(s, n, height(k, s, n) + h)) for s, n, h in ((TRUSS[k][1 if sgn > 0 else -2], 17.5, 4.0), (TRUSS[k][2 if sgn > 0 else -3], 17.5, 4.0), (end + sgn * 1.5, 4., 0), (end + sgn * 6, 9., 0))]
for (e0, e1, t), k, i in ((TN, "N", -1), (TE, "E", 0)):
    q = P(TRUSS[k][i], 15, 20); e = min((e0, e1), key=lambda p: np.linalg.norm(p - q)); sg = -1 if i else 1; [hang(e, P(TRUSS[k][i + sg * j], 17.5, height(k, TRUSS[k][i + sg * j], 17.5) + 4.0)) for j in range(3)]


# ------------------------------------------------------------------------------------------------ the walls outside, the paving and the scoreboard stand on the street, 5.5 m over the field
def nofP(c): return np.array([sn(x, z) for x, z in c[:, [0, 2]]])
def in_gap(c):
    q = nofP(c); return np.array([any(a - .8 < s < b + .8 for a, b in GAPS) for s, _ in q])
print("gap blocks out", K.drop("facades", "", in_gap)); K.drop("facades", "deck_pale"); print("east shop glass out", K.drop("facades", "glass_shop", lambda c: np.array([S["E"][0] < s < S["E"][1] for s, _ in nofP(c)])))
print("open end's old walls", K.drop("facades", "", lambda c: np.array([s < S["E"][0] - 2 or s > S["N"][1] + 3 for s, _ in nofP(c)])))
old = lambda top, to: (lambda V: np.c_[V[:, 0], STREET - .1 + np.maximum(V[:, 1], 0) * (to - STREET + .1) / top, V[:, 2]])
K.bend("facades", "clad_charcoal", old(17.1, 14.9)); [K.bend("facades", p.mat, old(19.0, 18.25)) for p in K.find("facades") if not p.mat.startswith("clad_charcoal")]; K.bend("scoreboard", "", lambda V: V + [0, STREET, 0]); K.bend("apron", "", lambda V: V + [0, STREET, 0])
def behind(q): return np.array([any(S[k][0] - .2 < s < S[k][1] + .2 for k in OPEN_) for s, _ in q])
for m in ("clad_grey", "win_frame", "glass_dark"): print("open backs", m, K.drop("facades", m, lambda c, m=m: behind(nofP(c)) & ((c[:, 1] > 7.8) | (m == "clad_grey"))))
def lower(V): i = behind(nofP(V)); W = V.copy(); W[i, 1] = np.minimum(W[i, 1], 7.9); return W
K.bend("facades", "precast", lower)
for k in OPEN_: NODE = "facades"; ribbon("clad_grey", S[k][0], S[k][1], [(26.02, 12.0), (26.02, 7.85)]); ribbon("precast", S[k][0], S[k][1], [(26.02, 7.9), (24.0, 7.9)])
K.drop("apron", "", lambda c: np.array([n < (24.5 if S["E"][0] < s < S["N"][1] else 10.5) for s, n in nofP(c)]))
NODE = "street"                                                          # the paving carried in to the back of the seats at the open end, to the walls elsewhere
def edge(s): return 26.5 if S["E"][0] - .1 <= s <= S["N"][1] + .1 else 11.

# ------------------------------------------------------------------------------------------------ the main entrance, south-west: two tent sails on leaning poles, flagpoles, lamp posts, the blue signs, the lit board on the roof's edge
# places from today's aerial, heights from the entrance photo (its camera solved from five light towers and the two peaks)
NODE = "entrance"; K.paint("sail_cream", (226, 214, 190), rough=.8); K.paint("lamp_post", (92, 94, 98), rough=.5); K.paint("post_lamp", (250, 240, 214), rough=.5, em=.6)
picture("entry_sign", 128, 384, (30, 74, 150), [(64, "GIANTS", 26, (236, 242, 250))]); picture("roof_board", 1024, 198, (244, 243, 238), [(512, "ENGIE STADIUM", 92, (28, 70, 146))], em=.1)
PK_ = np.array([(-118.25, 105.5), (-111.45, 111.25)]); HEM = np.array([(-118.6, 99.1, 2.6), (-114.1, 100.1, 2.9), (-111.9, 104.6, 2.7), (-107, 106, 2.9), (-105.1, 110.25, 2.6), (-106.4, 115.25, 2.9), (-111, 117.5, 1.5), (-115.75, 116.25, 2.8), (-118, 111.9, 1.5), (-122.9, 110.4, 2.8), (-124.4, 105.9, 1.5), (-123.25, 101.1, 2.9)]); TOP = 7.15


def sail(rings=11, seg=6):
    """The fabric: pinned at the two peaks and round the hem, slack between them, solved as a net with even pull (a soap film's shape)."""
    J1, J2 = HEM[2], HEM[8]; mid = np.array([*(J1[:2] + J2[:2]) / 2, 4.1]); f = np.linspace(0, 1, seg + 1)[:, None]
    def hem(a, b, c): q = a + (b - a) * f; w = 4 * f * (1 - f); L = np.linalg.norm(b[:2] - a[:2]); d = c - (a[:2] + b[:2]) / 2; q[:, :2] += w * d / np.linalg.norm(d) * L * .13; q[:, 2:] += w * .55; return q[:-1]
    tents = [([8, 9, 10, 11, 0, 1, 2], PK_[0]), ([2, 3, 4, 5, 6, 7, 8], PK_[1])]; V, fix, T, key = [], [], [], {}
    def node(p, fixed):
        k = tuple(np.round(p[:2], 3))
        if k not in key: key[k] = len(V); V.append(p); fix.append(fixed)
        return key[k]
    for ids, c in tents:
        rim = np.concatenate([hem(HEM[i], HEM[j], c) for i, j in zip(ids, ids[1:])]); seam = np.concatenate([[HEM[ids[-1]]], [HEM[ids[-1]] + (HEM[ids[0]] - HEM[ids[-1]]) * u for u in np.linspace(0, 1, 2 * seg + 1)[1:-1]]]); R_ = [(p, True) for p in rim] + [(p, i == 0) for i, p in enumerate(seam)]
        R_[len(rim) + seg] = (mid, False); top = np.array([*c, TOP]); G_ = []
        for t in np.linspace(0, 1, rings) ** 1.25:
            G_.append([node(top * (1 - t) + p * t if t < 1 else p, fx if t == 1 else t == 0) for p, fx in R_])
        for a, b in zip(G_, G_[1:]):
            for i in range(len(a)): j = (i + 1) % len(a); T += [t for t in ((a[i], b[i], b[j]), (a[i], b[j], a[j])) if len(set(t)) == 3]
    V, fix, T = np.array(V, float), np.array(fix), np.array(T); n = len(V); A = np.zeros((n, n))
    for t in T:                                                          # pull across each edge (cotangents), stronger toward the peaks, as a tent is cut
        q = V[t, :2]; r_ = max(.3, min(np.linalg.norm(q.mean(0) - c) for c in PK_)) ** -.3
        for i in range(3): a, b, c = q[i], q[(i + 1) % 3], q[(i + 2) % 3]; u, v = b - a, c - a; w = max(.02, float(u @ v) / max(1e-6, abs(u[0] * v[1] - u[1] * v[0]))) * r_ / 2; j, k = t[(i + 1) % 3], t[(i + 2) % 3]; A[j, k] += w; A[k, j] += w
    Lp = np.diag(A.sum(1)) - A; fr = ~fix; V[fr, 2] = np.linalg.solve(Lp[np.ix_(fr, fr)], -Lp[np.ix_(fr, fix)] @ V[fix, 2]); W = np.c_[V[:, 0], STREET + V[:, 2], V[:, 1]]; print('saddle', V[key[tuple(np.round(mid[:2], 3))]].round(2)); return W, T


W_, T_ = sail(); add("sail_cream", W_[T_]); add("sail_cream", (W_ - [0, .03, 0])[T_][:, ::-1]); g3 = lambda q, h: np.array([q[0], STREET + h, q[1]])
for i, j, pk in ((10, None, 0), (8, None, 0), (8, None, 1), (6, None, 1)):   # the four leaning poles in front, over the fabric to its peaks
    d = HEM[i, :2] - PK_[pk]; foot = PK_[pk] + d * 1.27; b = g3(PK_[pk] - d * .03, TOP + .55); add("lamp_post", tube(g3(foot, 0), b, .085, None, 8)); add("conc_light", box(g3(foot, .08), [.3, 0, 0], [0, .08, 0], [0, 0, .3]))
for i in range(12):                                                       # a short post or a guy at each corner of the hem
    q = HEM[i]; c = PK_[np.linalg.norm(PK_ - q[:2], axis=1).argmin()]; d = (q[:2] - c) / np.linalg.norm(q[:2] - c)
    if i in (0, 1, 2, 3, 4): add("lamp_post", tube(g3(q[:2] + d * .25, 0), g3(q[:2] + d * .1, q[2] + .15), .06, None, 8))
    else: add("cable", beam(g3(q[:2], q[2]), g3(q[:2] + d * 1.0, 0), .03, .03), node="entrance")
for x, z, h in ((-136.3, 103.7, 16.2), (-104.6, 127.7, 17.8)): add("steel_white", tube(g3((x, z), 0), g3((x, z), h), .11, .06, 10)); add("conc_light", box(g3((x, z), .1), [.35, 0, 0], [0, .1, 0], [0, 0, .35]))
for x, z in ((-118.6, 125.7), (-132.3, 113.7), (-150, 131.9), (-133.7, 146.3)):
    add("lamp_post", tube(g3((x, z), 0), g3((x, z), 6.1), .09, .07, 8))
    for a in (0, 1, 2, 3): c, s = np.cos(a * np.pi / 2 + .35), np.sin(a * np.pi / 2 + .35); e = g3((x + c * .85, z + s * .85), 6.05); add("lamp_post", beam(g3((x, z), 5.95), e, .05, .05)); add("lamp_post", box(e + [0, .05, 0], np.array([c, 0, s]) * .24, [0, .05, 0], np.array([-s, 0, c]) * .13)); add("post_lamp", quad(*[e - [0, .015, 0] + np.array([c, 0, s]) * u * .2 + np.array([-s, 0, c]) * v * .11 for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]))
fw = np.array([-.72, 0, .69]); sw = np.array([.69, 0, .72])                # they face the plaza
for x, z in ((-118.0, 121.2), (-114.6, 124.0), (-112.8, 125.6)):
    c = g3((x, z), 0); add("vom_dark", box(c + [0, 2.05, 0], sw * .48, [0, 2.05, 0], fw * .1)); q = [c + fw * .115 + sw * u * .46 + [0, y, 0] for u, y in ((-1, 1.7), (1, 1.7), (1, 3.55), (-1, 3.55))]; add("entry_sign", quad(*q), np.array([[(0, 1), (1, 1), (1, 0)], [(0, 1), (1, 0), (0, 0)]], float))
BU_ = (.46, .70); a_, b_ = BD_ = [S["VF"][0] + (S["VF"][1] - S["VF"][0]) * u for u in BU_]; hb_ = lambda s: height("VF", s, RB)
ribbon("roof_board", a_, b_, lambda s: [(RB + .18, STREET + 12.0), (RB + .18, STREET + 14.65)], uvs=(1, 0)); ribbon("steel_grey", a_, b_, [(RB + .16, STREET + 12.0), (RB + .02, STREET + 12.0), (RB + .02, STREET + 14.65), (RB + .16, STREET + 14.65)])
print("sails", len(T_) * 2, "board", a_, b_, "roof edge", hb_(a_))
for nd in {p.node for p in K.prims}: K.bend(nd, "", lambda V: V - [0, G, 0])
K.save(os.path.join(OUT, "engie_part1.glb"))
J = Kit(os.path.join(BASE, "engie_part2.glb")); J.bend("", "", lambda V: V + [0, STREET - G, 0]); J.save(os.path.join(OUT, "engie_part2.glb"))

# ------------------------------------------------------------------------------------------------ seat files
def clear(rows, prims):
    """Leaves out every seat with a wall or a rail through it (rays across, along and beside its own box)."""
    import trimesh; from trimesh.ray.ray_pyembree import RayMeshIntersector
    V = np.concatenate([p.V for p in prims if len(p.V)]); R = RayMeshIntersector(trimesh.Trimesh(V.reshape(-1, 3), np.arange(len(V) * 3).reshape(-1, 3), process=False)); out_ = 0
    for k in rows:
        s = np.array(rows[k], float); c, X, Z = s[:, [3, 7, 11]], s[:, [0, 4, 8]], s[:, [2, 6, 10]]; bad = np.zeros(len(s), bool)
        for h in (.02, .2, .36):
            for o, d, L in ((-X * .24, X, .48), (-Z * .2, Z, .4), (X * .18 - Z * .2, Z, .4), (-X * .18 - Z * .2, Z, .4)):
                O = c + o + [0, h, 0]; _, i, q = R.intersects_id(O, d, return_locations=True, multiple_hits=False); bad[i[np.linalg.norm(q - O[i], axis=1) < L]] = True
        rows[k] = [r for r, b in zip(rows[k], bad) if not b]; out_ += int(bad.sum())
    C_ = np.array([[r[3], r[7], r[11]] for v in rows.values() for r in v]); lone = lambda r: (np.linalg.norm(C_ - [r[3], r[7], r[11]], axis=1) < .95).sum() < 2
    for k in rows: n = len(rows[k]); rows[k] = [r for r in rows[k] if not lone(r)]; out_ += n - len(rows[k])      # and one left alone by it
    print("seats taken out of walls", out_)
clear(SEATS, Kit(os.path.join(OUT, "engie_part1.glb")).prims)
for k, v in SEATS.items(): np.array(v, "<f4").tofile(os.path.join(OUT, "seats_%s.bin" % k))
def chair():
    """The real chair (photo 02 and the 2018 panorama): one moulded shell in its colour, back and pan, round at the top corners, on a dark bracket. Closed, wound for the game."""
    w = .215; F = [(-.075, .86, .15), (-.066, .80, w), (.03, .50, w), (.10, .445, w), (.40, .462, w), (.425, .405, .19)]; B = [(-.112, .852, .15), (-.103, .79, w), (-.006, .485, w), (.085, .405, w), (.385, .422, w), (.41, .40, .19)]
    r = [[(-c, y, z), (c, y, z), (d, v, u), (-d, v, u)] for (z, y, c), (u, v, d) in zip(F, B)]; T = [t_ for p, q in zip(r, r[1:]) for j in range(4) for t_ in ((p[j], p[(j + 1) % 4], q[(j + 1) % 4]), (p[j], q[(j + 1) % 4], q[j]))]
    T += [(r[0][0], r[0][2], r[0][1]), (r[0][0], r[0][3], r[0][2]), (r[-1][0], r[-1][1], r[-1][2]), (r[-1][0], r[-1][2], r[-1][3])]; return np.array(T, float)


def inward(T):
    """The game's front face winds clockwise."""
    m = T.reshape(-1, 3).mean(0); return T if np.einsum("ij,ij->i", T[:, 0] - m, np.cross(T[:, 1] - m, T[:, 2] - m)).sum() < 0 else T[:, [0, 2, 1]]
shell_ = np.concatenate([inward(chair()), np.zeros((1, 3, 3))])                  # the point at its foot tells the crowd where the floor is (GroundModels._seat_mesh leaves it out of the mesh)
grip = np.array([[(-.035, .800, -.058), (.035, .800, -.058), (.035, .825, -.064)], [(-.035, .800, -.058), (.035, .825, -.064), (-.035, .825, -.064)]]); grip = grip if np.cross(grip[0, 1] - grip[0, 0], grip[0, 2] - grip[0, 0])[2] < 0 else grip[:, [0, 2, 1]]
np.concatenate([inward(np.asarray(box(np.array([0, .205, .06]), [.045, 0, 0], [0, .205, 0], [0, 0, .05])).reshape(-1, 3, 3)), grip]).astype("<f4").tofile(os.path.join(OUT, "leg_tmpl.bin"))
np.array([r for v in SEATS.values() for r in v], "<f4").tofile(os.path.join(OUT, "legs_seat_engie_shell.bin"))
for k in SEATS: shell_.astype("<f4").tofile(os.path.join(OUT, "seat_tmpl_%s.bin" % k))
print("seats", {k: len(v) for k, v in SEATS.items()}, sum(map(len, SEATS.values())))
# where the land outside starts, a value every 3.75 degrees from +x toward +z (GroundModels SURROUNDS inner_by_angle)
R = []
for i in range(96):
    a = 2 * np.pi * i / 96; r = np.arange(70, 140, .25); m = np.array([(lambda q: q[1] - (24. if S["E"][0] - 2 < q[0] < S["N"][1] + 2 else 11.5))(sn(x * np.cos(a), x * np.sin(a))) for x in r]); R.append(round(float(r[np.argmax(m > 0)]), 1))
print("inner_by_angle", R)
# ------------------------------------------------------------------------------------------------ Sydney past the map
import subprocess
if len(sys.argv) > 3: subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), "backdrop.py"), sys.argv[3], OUT], check=True)      # ACCOR_FOLDER: assets/grounds/accor
