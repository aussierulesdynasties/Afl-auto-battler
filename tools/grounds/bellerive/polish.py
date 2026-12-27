"""Bellerive Oval, the look pass of 26 Dec 2026: from the untouched model and seats to the finished ones, always from the base.

    python tools/grounds/bellerive/polish.py BASE_DIR OUT_DIR

Measured off the state aerial (2023) and three solved match photos (Clarence v Lauderdale May 2024, two; 24 April 2022),
the September 2022 walk-round set and Google Earth's oblique view. Heights are above the fence's foot. Model metres: x east, y up, z south.
"""
import io, json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
from glbkit import Kit, quad, box, beam, tube, pipe

BASE, OUT = sys.argv[1], sys.argv[2]
ASSETS = os.path.join(HERE, "..", "..", "..", "assets", "grounds", "bellerive")
TERRAIN, TREES, CLASSES = os.path.join(ASSETS, "terrain.bin"), os.path.join(BASE, "trees.bin"), os.path.join(HERE, "land_classes.png")      # the real land; the measured crowns; what the ground is made of (classes.py's ten flat classes)
k = Kit(os.path.join(BASE, "bellerive.glb"))
R = np.random.default_rng(7)

# ------------------------------------------------------------------ the frame: t degrees round the fence's ellipse, d metres outside it
FC, FAX, FA, FB = np.array([.31, -.64]), np.radians(68.7), 86.9, 66.77
FU = np.array([np.cos(FAX), np.sin(FAX)]); FW = np.array([-FU[1], FU[0]])


def fp(t, d=0.):
    """(x, z) of a point d outside the fence at t."""
    t = np.radians(np.asarray(t, float)); d = np.asarray(d, float); c, s = np.cos(t), np.sin(t); n = np.stack([FB * c, FA * s], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    p = np.stack([FA * c, FB * s], -1) + n * d[..., None]; return FC + p[..., :1] * FU + p[..., 1:] * FW


def P(t, d, y):
    q = fp(t, d); y = np.broadcast_to(np.asarray(y, float), q.shape[:-1]); return np.stack([q[..., 0], y, q[..., 1]], -1)


def dsdt(t, d): return float(np.linalg.norm(fp(t + .05, d) - fp(t - .05, d)) / .1)        # metres a degree


def to(t, d, s): return t + s / dsdt(t, d)                                               # s metres along from t


def inv(p):
    T = np.linspace(-180, 180, 14401); f = fp(T); p = np.asarray(p, float); i = int(np.argmin(np.hypot(*(f - p).T))); return T[i], float(np.hypot(*(f[i] - p)) * np.sign(np.dot(p - f[i], f[i] - FC)))


def air(q, h): q = np.asarray(q, float); return np.stack([q[..., 0] - .06 * h + .1, q[..., 1] + .10 * h - 1.2], -1)      # a point of the aerial at height h
def A3(q, h): a = air(q, h); return np.stack([a[..., 0], np.broadcast_to(np.asarray(h, float), a.shape[:-1]), a[..., 1]], -1)
def xyz(p, y): p = np.asarray(p, float); return np.stack([p[..., 0], np.broadcast_to(np.asarray(y, float), p.shape[:-1]), p[..., 1]], -1)


SC = dict(mesh=(1, 1), steel_galv=(1, 1), conc_grey=(.333, .165), grass_hill=(.045, .045), terrace=(1.065, .199), fence=(.833, .203), pavers=(.417, .417), render_white=(.167, .125), roof_white=(.125, .125),
          steel_white=(1, 1), vom_dark=(.556, .436), win_dark=(.435, .333), lamp_face=(1.389, .927), tower=(.333, .167), backwall=(.25, .166), boon_band=(.278, .152), boon_glass=(.674, .179), riser=(1, .248),
          roof_fascia=(1, .166), roof_soffit=(.251, .125), sof_green=(.251, .125), tier_wall=(.333, .164), tread=(1.009, .248), plant=(.4, .333), roof_flat=(.136, .117), skylight=(.25, .181), scoreboard_back=(.294, .125),
          vom_conc=(.359, .333), nstand_wall=(.25, .167), precast=(1 / 7.2, 1 / 6.), apron=(.167, .142), wedge=(.25, .25), skin_pale=(.252, .234), skin_silver=(.249, .242), skin_navy=(.25, .24))


def add(mat, V, node, uv=None):
    """Triangles into a paint; without uv, the paint's own scale laid flat on each face (u level, v down)."""
    V = np.asarray(V, float).reshape(-1, 3, 3)
    if not len(V): return
    if uv is None:
        n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]; su, sv = SC.get(mat, (.25, .25)); flat = np.abs(n[:, 1]) > .8
        h = np.stack([-n[:, 2], 0 * n[:, 0], n[:, 0]], 1); L = np.linalg.norm(h, axis=1); h = np.where(L[:, None] > 1e-6, h / np.maximum(L, 1e-9)[:, None], [[1., 0, 0]]); h[h[:, 0] < 0] *= -1
        u = np.where(flat[:, None], V[..., 0], np.einsum("nij,nj->ni", V, h)); v = np.where(flat[:, None], V[..., 2], -V[..., 1]); uv = np.stack([u * su, v * sv], -1)
    k.add(mat, V, uv, node=node)


def ts(t0, t1, step=2.6): n = max(1, int(np.ceil(abs(t1 - t0) / step))); return np.linspace(t0, t1, n + 1)


def ruled(A, B):
    """The surface between two lines of the same count of points."""
    A, B = np.asarray(A, float), np.asarray(B, float); return np.concatenate([quad(A[i], A[i + 1], B[i + 1], B[i]) for i in range(len(A) - 1)])


def strip(t0, t1, a, b, step=2.6):
    """The surface between the lines (d, y) a and b round the fence."""
    T = ts(t0, t1, step); return ruled(P(T, a[0], a[1]), P(T, b[0], b[1]))


def slab(t0, t1, d0, d1, y0, y1, step=2.6, ends=True):
    """A closed block between d0..d1 and y0..y1 round the fence."""
    o = [strip(t0, t1, (d0, y1), (d1, y1), step), strip(t0, t1, (d0, y0), (d1, y0), step), strip(t0, t1, (d0, y0), (d0, y1), step), strip(t0, t1, (d1, y0), (d1, y1), step)]
    if ends: o += [quad(P(t, d0, y0), P(t, d1, y0), P(t, d1, y1), P(t, d0, y1)) for t in (t0, t1)]
    return np.concatenate(o)


def bar(t, d, y0, y1, r=.09, n=7): return tube(P(t, d, y0), P(t, d, y1), r, r, n)


def rail(pts, h=1.0, r=.024, posts=1.6, mid=1):
    """A steel hand rail through floor points: posts, a top rail and mid rails."""
    pts = np.asarray(pts, float); o = []
    for j in range(mid + 1): o.append(pipe(pts + [0, h * (1 - j * .5 / max(mid, 1)), 0], r, 4))
    for a, b in zip(pts[:-1], pts[1:]):
        n = max(1, int(round(np.linalg.norm(b - a) / posts)))
        o += [tube(a + (b - a) * i / n, a + (b - a) * i / n + [0, h, 0], r, r, 4) for i in range(n)]
    o.append(tube(pts[-1], pts[-1] + [0, h, 0], r, r, 4)); return np.concatenate(o)


def wall(a, b, y0, y1, holes=(), reveal=.2, out=None):
    """An upright wall from a to b (x, z) with real openings (s0, s1, y0, y1): the wall round them, and their reveals. out: which way the wall looks (x, z)."""
    a, b = np.asarray(a, float), np.asarray(b, float); L = np.linalg.norm(b - a); e = (b - a) / L; f = lambda s, y, r=0.: np.array([a[0] + e[0] * s, y, a[1] + e[1] * s]) - r * np.array([N[0], 0, N[1]])
    N = np.array([-e[1], e[0]]); N = N if out is None or N @ np.asarray(out) > 0 else -N; xs = sorted({0., L, *[h[0] for h in holes], *[h[1] for h in holes]}); o, rv, gl = [], [], []
    for x0, x1 in zip(xs[:-1], xs[1:]):
        c = sorted([h for h in holes if h[0] < (x0 + x1) / 2 < h[1]], key=lambda h: h[2]); y = y0
        for h in c:
            if h[2] > y: o.append(quad(f(x0, y), f(x1, y), f(x1, h[2]), f(x0, h[2])))
            y = h[3]
        if y1 > y: o.append(quad(f(x0, y), f(x1, y), f(x1, y1), f(x0, y1)))
    for s0, s1, h0, h1 in holes:
        q = [(s0, h0), (s1, h0), (s1, h1), (s0, h1)]; rv += [quad(f(*q[i]), f(*q[(i + 1) % 4]), f(*q[(i + 1) % 4], reveal), f(*q[i], reveal)) for i in range(4)]; gl.append(quad(f(s0, h0, reveal), f(s1, h0, reveal), f(s1, h1, reveal), f(s0, h1, reveal)))
    return np.concatenate(o), np.concatenate(rv) if rv else np.zeros((0, 3, 3)), np.concatenate(gl) if gl else np.zeros((0, 3, 3))


def poly(pts):
    """A flat face through the points of any plain outline (ears cut one by one)."""
    p = np.asarray(pts, float); n = sum(np.cross(p[i] - p[0], p[(i + 1) % len(p)] - p[0]) for i in range(len(p))); a = np.argsort(np.abs(n))[:2]; q = p[:, np.sort(a)]; cr = lambda o, u, v: (u[0] - o[0]) * (v[1] - o[1]) - (u[1] - o[1]) * (v[0] - o[0]); I = list(range(len(p))); o = []
    if sum(q[i][0] * q[(i + 1) % len(q)][1] - q[(i + 1) % len(q)][0] * q[i][1] for i in range(len(q))) < 0: I.reverse()
    while len(I) > 3:
        for j in range(len(I)):
            x, y, z = I[j - 1], I[j], I[(j + 1) % len(I)]
            if cr(q[x], q[y], q[z]) <= 1e-9 or any(min(cr(q[x], q[y], q[m]), cr(q[y], q[z], q[m]), cr(q[z], q[x], q[m])) > 1e-9 for m in I if m not in (x, y, z)): continue
            o.append([p[x], p[y], p[z]]); I.pop(j); break
        else: I.pop(min(range(len(I)), key=lambda j: abs(cr(q[I[j - 1]], q[I[j]], q[I[(j + 1) % len(I)]]))))
    return np.array(o + [[p[i] for i in I]])


def steps(a, b, w, n, thick=.0):
    """A straight stair from floor point a up or down to b, w wide, n risers: treads, risers, and its underside."""
    a, b = np.asarray(a, float), np.asarray(b, float); h = b - a; f = np.array([h[0], 0, h[2]]) / n; s = np.cross([0, 1., 0], f); s = s / np.linalg.norm(s) * w / 2; dy = h[1] / n; o = []
    for i in range(n):
        p = a + f * i + [0, dy * i, 0]; q = p + [0, dy, 0] if dy > 0 else p; lo, hi = (p, p + [0, dy, 0]); o += [quad(p - s, p + s, p + s + [0, dy, 0], p - s + [0, dy, 0]), quad(hi - s, hi + s, hi + f + s, hi + f - s)]
        for sg in (-1, 1): o.append(quad(p + sg * s, p + f + sg * s, p + f + sg * s + [0, dy, 0], p + sg * s + [0, dy, 0]))
    return np.concatenate(o)


# ------------------------------------------------------------------ paints
def png(im): b = io.BytesIO(); im.save(b, "PNG", optimize=True); return b.getvalue()


def noise(w, h, amp, blur): a = R.normal(0, 1, (h * 3, w * 3)); g = np.asarray(Image.fromarray(np.uint8(np.clip(a * 40 + 128, 0, 255))).filter(ImageFilter.GaussianBlur(blur)).crop((w, h, 2 * w, 2 * h)), float); g = (g - g.mean()) / (g.std() + 1e-6); return g * amp


def panel_tex():
    """Precast concrete, 7.2 x 6 m: two panels wide, two high, their joints and a little weather."""
    w = h = 512; a = np.full((h, w, 3), (212, 207, 192), float) + (noise(w, h, 2.2, 26) + noise(w, h, 1.6, 3))[..., None]; im = Image.fromarray(np.uint8(a.clip(0, 255))); d = ImageDraw.Draw(im)
    for x in (0, 256): d.line([(x, 0), (x, h)], fill=(150, 146, 134), width=2)
    for y in (0, 256): d.line([(0, y), (w, y)], fill=(150, 146, 134), width=2)
    return png(im)


def letters(txt, W, H, bg, fg, fill=.62):
    im = Image.new("RGB", (W, H), bg); d = ImageDraw.Draw(im); s = int(H * fill * 1.36); f = ImageFont.truetype("C:/Windows/Fonts/bahnschrift.ttf", s); f.set_variation_by_name("Bold SemiCondensed"); b = d.textbbox((0, 0), txt, font=f); g = Image.new("RGB", (b[2] - b[0] + 4, b[3] - b[1] + 4), bg)
    ImageDraw.Draw(g).text((2 - b[0], 2 - b[1]), txt, font=f, fill=fg); w = min(int(W * .88), g.width * int(H * fill) // g.height); g = g.resize((w, int(H * fill)), 3); im.paste(g, ((W - w) // 2, (H - g.height) // 2)); return png(im)


k.clone("roof_soffit", "sof_green", baseColorFactor=[.50, .55, .47, 1.0])
k.paint("precast", (255, 255, 255), rough=.9, tex=panel_tex())
k.paint("cream", (212, 207, 192), rough=.9)
k.paint("steel_sage", (150, 155, 146), rough=.6)
k.paint("board_white", (222, 223, 219), rough=.7)
k.paint("board_dark", (30, 32, 36), rough=.6)
k.paint("slate", (58, 66, 72), rough=.75)
k.paint("navy", (27, 37, 74), rough=.7)
k.paint("teal_wall", (34, 66, 74), rough=.8)
k.paint("glass_dk", (24, 30, 34), rough=.12, alpha=.72)
k.paint("glass_clear", (150, 176, 168), rough=.08, alpha=.24)
k.paint("glass_green", (62, 128, 112), rough=.12, alpha=.62)
k.paint("wedge", (218, 226, 224), rough=.6, alpha=.62)
k.paint("skin_navy", (38, 58, 112), rough=.45)
k.paint("room", (74, 70, 64), rough=.95)
k.paint("downlight", (255, 236, 205), rough=.5, em=1.0)
k.paint("yellow_strip", (206, 176, 58), rough=.8)
SEATS = {}


def seat(colour, p, look, wd=1., ht=1.):
    """A seat at p (the middle of its back's foot) looking along look (x, z), wd and ht of the standard chair's width and height."""
    f = np.asarray(look, float) / np.linalg.norm(look); SEATS.setdefault(colour, []).append([f[1] * wd, 0, f[0], p[0], 0, ht, 0, p[1], -f[0] * wd, 0, f[1], p[2]])


# ------------------------------------------------------------------ a tier of rows
def tier(node, t0, t1, d0, y0, dep, rise, rows, cut=lambda i: [], step=2.6, tread="tread", riser="riser", first=None):
    """Steps round the fence: row i's tread at y0 + rise i from d0 + dep i. cut(i) gives the t ranges row i leaves out."""
    for i in rows:
        gaps = sorted([(max(a, t0), min(b, t1)) for a, b in cut(i) if b > t0 and a < t1]); c = t0; runs = []
        for a, b in gaps:
            if a > c: runs.append((c, a))
            c = max(c, b)
        if c < t1: runs.append((c, t1))
        d, y = d0 + dep * i, y0 + rise * i; lo = y - rise if first is None or i != rows[0] else first
        for a, b in runs:
            if b - a < .02: continue
            add(tread, strip(a, b, (d, y), (d + dep + .04, y), step), node); add(riser, strip(a, b, (d, lo), (d, y), step), node)


def halfsteps(node, t, w, d0, y0, dep, rise, rows):
    """The aisle's half steps, straight up the rake: w metres wide round t."""
    V = []
    for i in rows:
        d = d0 + dep * (i + 1) - dep / 2; y = y0 + rise * i; a, b = to(t, d, -w / 2), to(t, d, w / 2); V.append(np.concatenate([strip(a, b, (d, y + rise / 2), (d + dep / 2, y + rise / 2), 9), strip(a, b, (d, y), (d, y + rise / 2), 9)] + [quad(P(q, d, y), P(q, d + dep / 2, y), P(q, d + dep / 2, y + rise / 2), P(q, d, y + rise / 2)) for q in (a, b)]))
    add("tread", np.concatenate(V), node)


def rowseats(t0, t1, d, y, gaps, colour, pitch=.5, back=.12):
    """Seats along a row whose tread ends at d (its back), leaving gaps (t ranges); colour a name or a function of t."""
    dd = d - back; runs = []; c = t0
    for a, b in sorted(gaps) + [(t1, t1)]:
        a2 = min(max(a, t0), t1)
        if a2 > c: runs.append((c, a2))
        c = max(c, min(b, t1))
    for a, b in runs:
        m = dsdt((a + b) / 2, dd); L = (b - a) * m - .1; n = int((L + .04) / pitch)
        if n < 1: continue
        for j in range(n):
            t = (a + b) / 2 + (j - (n - 1) / 2) * pitch / m; q = fp(t, dd); f = fp(t, dd - 1) - q; seat(colour(t) if callable(colour) else colour, (q[0], y, q[1]), f)


def disc(c, n, r, m=28):
    """A round flat face at c looking along n."""
    c, n = np.asarray(c, float), np.asarray(n, float); u = np.cross(n, [0, 1., 0]) if abs(n[1]) < .9 else np.array([1., 0, 0]); u /= np.linalg.norm(u); v = np.cross(n, u); a = np.linspace(0, 2 * np.pi, m + 1); p = c + r * (np.cos(a)[:, None] * u + np.sin(a)[:, None] * v); return np.stack([np.repeat(c[None], m, 0), p[:-1], p[1:]], 1)


def side(t, s, pts, th=.16):
    """An upright side wall: its outline (d, y) at s metres along from t, th thick towards +s."""
    a = [P(to(t, d, s), d, y) for d, y in pts]; b = [P(to(t, d, s + th), d, y) for d, y in pts]; n = len(pts)
    return np.concatenate([poly(a), poly(b)] + [quad(a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]) for i in range(n)])


def vom(node, t, d0, d1, d2, fl, lid, hw, down, door=2.1, top0=1.0, wallmat="vom_conc", run=.26, front=True):
    """A doorway into the seats: a landing from d0 back to the doorway at d1 under a lid that ends at d2, side walls falling with the rake, and
    inside the doorway a real stair down to the level `down`, open at its foot."""
    m = lambda s, d, y: P(to(t, d, s), d, y); F = lambda da, db, y, w=hw: np.concatenate([quad(m(-w, da, y), m(0, da, y), m(0, db, y), m(-w, db, y)), quad(m(0, da, y), m(w, da, y), m(w, db, y), m(0, db, y))])
    add("tread", F(d0, d1 + .5, fl), node); add("riser", quad(m(-hw, d0, fl - .6), m(hw, d0, fl - .6), m(hw, d0, fl), m(-hw, d0, fl)), node); add(wallmat, F(d1 - .02, d2, lid, hw + .16), node)
    add(wallmat, slab(to(t, d1, -hw), to(t, d1, hw), d1, d1 + .16, fl + door, lid, 9), node)
    for s in (-hw - .16, hw): add(wallmat, side(t, s, [(d0, fl - .7), (d2, fl - .7), (d2, lid), (d1, lid), (d0, fl + top0)]), node)
    n = max(2, int(round((fl - down) / .175))); e = d1 + .5 + n * run
    if fl - down > .1:
        add("tread", steps(m(0, d1 + .5, fl), m(0, e, down), hw * 2 - .02, n), node)
        for s in (-hw - .1, hw): add("room", side(t, s, [(d1, down - .05), (e, down - .05), (e, down + 2.3), (d1 + .5 + (door + .1) * 0, fl + door), (d1, fl + door)], .1), node)
        add("room", ruled([m(-hw, d1, fl + door), m(hw, d1, fl + door)], [m(-hw, d1 + .5, fl + door), m(hw, d1 + .5, fl + door)]), node); add("room", ruled([m(-hw, d1 + .5, fl + door), m(hw, d1 + .5, fl + door)], [m(-hw, e, down + 2.3), m(hw, e, down + 2.3)]), node)
        for s in (-hw + .07, hw - .07): add("steel_galv", pipe([m(s, d1 + .5, fl + .95), m(s, e, down + .95)], .022, 4), node)
    for s in (-hw - .08, hw + .08): add("steel_galv", rail([m(s, d0 + .1, fl + top0), m(s, d1, lid)], .32, .022, 1.4, 0), node)
    if front:
        for a, b in ((-hw, -.62), (.62, hw)): add("steel_galv", rail([m(a, d0 + .06, fl), m(b, d0 + .06, fl)], 1.0, .022, 1.2, 1), node)


# ================================================================== the Ricky Ponting Stand (west)
for n_ in ("ponting_skylights", "vomitories", "members", "scoreboard"): k.drop(n_, "")
for m_ in {p.mat for p in k.find("main_stand")}: k.drop("main_stand", m_)
PV = [63.8, 72.75, 81.55, 90.15, 98.8, 107.5, 116.4, 125.3]          # its doorways (24 April 2022 photo, both tiers on the same lines)
PS, PN, PNL = 59.1, 130.3, 133.0                                      # its south end, its upper tier's north end, the lower tier's (against the Members' wall)
L0 = (3.02, .20, .80, .315); U0 = (14.4, 7.5, .82, .53)               # first row's front edge and height, row depth, rise: lower (15 rows, 13 where the boxes' fronts stand further forward), upper (14)
lt = lambda i: L0[1] + L0[3] * i; ut = lambda i: U0[1] + U0[3] * i; ld = lambda i: L0[0] + L0[2] * i; ud = lambda i: U0[0] + U0[2] * i
DECK = 4.61
GATES = [(76.35, 1.25), (122.05, 1.25)]                               # doorways at field level through the lower tier (aerial and photo)
BACK = [(66.3, 92.05), (107.72, 111.85)]                              # where the seats run two rows further back under the upper tier
WK = lt(3); WA, WN, WS, D5 = 80.3, 97.9, 99.3, 12.62                   # the walkway's level; it runs from WA to the fifth doorway, behind the boxes as far as WN, then a stair to WS; the doorways' faces
DW = (0, 1, 2, 5, 6, 7); T2, T5 = to(PV[2], 7, 1.08), to(PV[5], 7, -1.08)
N = "ponting_stand"
rng = lambda t, d, w: (to(t, d, -w), to(t, d, w))
inv_ = lambda R, a, b: [(x, y) for x, y in zip([a] + [r[1] for r in R], [r[0] for r in R] + [b]) if y > x]
FRONT = inv_(BACK, PS, PNL); topr = lambda t: 14 if any(a < t < b for a, b in BACK) else 12


def lcut(i):
    d = ld(i) + .4; o = [rng(PV[j], d, 1.27) for j in DW if 4 <= i <= 11] + [rng(t, d, w + .16) for t, w in GATES if i <= 8]
    if i < 2: o.append((WA, WS))
    elif i < 4: o.append((WA, T5))
    elif i < 7: o.append((T2, T5))
    return o + (FRONT if i > 12 else [])


def tend(t, i0, i1, bot=0.):
    """The bare end of rows i0..i1, down to the ground."""
    add("riser", np.concatenate([quad(P(t, ld(i), bot), P(t, ld(i + 1), bot), P(t, ld(i + 1), lt(i)), P(t, ld(i), lt(i))) for i in range(i0, i1 + 1)]), N)


tier(N, PS, PNL, *L0, range(15), lcut, first=.05)
for a, b in FRONT: add("riser", strip(a, b, (ld(13), lt(12)), (ld(13), DECK)), N)
for a, b in BACK: add("riser", np.concatenate([quad(P(t, ld(13), lt(12)), P(t, ld(14), lt(12)), P(t, ld(14), DECK), P(t, ld(13), DECK)) for t in (a, b)]), N)
tend(WS, 0, 1)
add("conc_grey", np.concatenate([strip(PS, PNL, (0.25, .05), (L0[0], .05)), strip(WA, WS, (L0[0], .05), (4.62, .05)),
    strip(WA, 83.5, (4.02, WK), (4.47, WK)), strip(WA, WN, (4.47, WK), (ld(4), WK)), strip(WN, T5, (4.62, WK), (ld(4), WK)), strip(T2, T5, (ld(4), WK), (8.3, WK)),
    strip(WA, 83.5, (4.02, .05), (4.02, WK)), strip(83.5, WN, (4.47, .05), (4.47, WK)), strip(WN, WS, (4.62, .05), (4.62, WK)), strip(WS, T5, (4.62, .05), (4.62, WK)), strip(83.3, T5, (8.3, lt(7)), (ld(7), lt(7))), strip(T2, 83.3, (8.3, lt(7)), (ld(7), lt(7))),
    quad(P(WA, 4.02, .05), P(WA, 6.22, .05), P(WA, 6.22, WK), P(WA, 4.02, WK)), quad(P(T5, 4.62, .05), P(T5, 6.22, .05), P(T5, 6.22, WK), P(T5, 4.62, WK)), quad(P(83.5, 4.02, .05), P(83.5, 4.47, .05), P(83.5, 4.47, WK), P(83.5, 4.02, WK))]), N)


def lowdoor(t, sides):
    """A doorway in the lower tier: a floor level with the fourth row runs back between walls to the opening, under a head as high as the thirteenth row; behind
    it a stair down. sides: the sides (-1, 1) where the seats' ends stand beside the walls' feet."""
    m = lambda s, d, y: P(to(t, d, s), d, y); hw, d0, d1 = 1.1, ld(4), D5; F = lambda da, db, y, w=hw: np.concatenate([quad(m(-w, da, y), m(0, da, y), m(0, db, y), m(-w, db, y)), quad(m(0, da, y), m(w, da, y), m(w, db, y), m(0, db, y))])
    add("tread", F(d0, d1 + .5, WK), N); add("vom_conc", slab(to(t, d1, -hw), to(t, d1, hw), d1 - .16, d1, 3.66, 4.86, 9), N); L = [(6.66, 2.8), (8.1, 2.8), (8.6, 3.12), (10.45, 4.0), (d1, 4.86)]
    for s in (-hw - .16, hw):
        add("vom_conc", side(t, s, [(6.66, WK - .9), (d1 + .5, WK - .9), (d1 + .5, 3.7), (d1, 3.7)] + L[::-1]), N); add("steel_galv", rail([m(s + .08, d, y) for d, y in L], .29, .022, 1.5, 1), N)
        if (1 if s > 0 else -1) in sides: add("vom_conc", side(t, s, [(d0, WK - .9), (6.66, WK - .9), (6.66, lt(4)), (d0, lt(4))]), N)
    n = 6; e = d1 + .5 + n * .26; dn = .05; add("tread", steps(m(0, d1 + .5, WK), m(0, e, dn), hw * 2 - .02, n), N)
    for s in (-hw - .1, hw): add("room", side(t, s, [(d1, dn - .05), (e, dn - .05), (e, 2.75), (d1 + .5, 3.66), (d1, 3.66)], .1), N)
    add("room", np.concatenate([ruled([m(-hw, d1, 3.66), m(hw, d1, 3.66)], [m(-hw, d1 + .5, 3.66), m(hw, d1 + .5, 3.66)]), ruled([m(-hw, d1 + .5, 3.66), m(hw, d1 + .5, 3.66)], [m(-hw, e, 2.75), m(hw, e, 2.75)])]), N)
    for s in (-hw + .07, hw - .07): add("steel_galv", pipe([m(s, d1 + .5, WK + .95), m(s, e, dn + .95)], .022, 4), N)


for j in DW:
    t = PV[j]; lowdoor(t, (-1, 1) if j not in (2, 5) else (-1,) if j == 2 else (1,))
    for s in (-1.77, 1.77): u = to(t, 8, s); halfsteps(N, u, .95, *L0, range(7 if (j, s > 0) in ((2, True), (5, False)) else 3, topr(u)))
    if j == 2: halfsteps(N, 79.25, 1.6, *L0, range(0, 3))
    else:
        halfsteps(N, t, 1.2, *L0, range(0, 3))
        for a, b in ((-1.1, -.62), (.62, 1.1)): add("steel_galv", rail([P(to(t, ld(3), a), ld(3) + .05, WK), P(to(t, ld(3), b), ld(3) + .05, WK)], 1.0, .022, 1.2, 1), N)
for t in PV[3:5]: halfsteps(N, t if t < 95 else 98.85, 1.1, *L0, range(7, topr(t)))
# the wall the seats start from over the walkway, and the four stairs up through it (May 2024 photo, camera solved)
for a, b in ((83.3, 89.65), (90.55, 98.44), (99.25, 105.75)): add("tier_wall", slab(a, b, 8.14, 8.3, WK - .1, 2.78), N); add("steel_galv", rail(P(ts(a, b, 2.6), 8.22, 2.78), .32, .022, 2.2, 1), N)
LA = 2.15


def meshq(a, b, c, d, f=2.):
    """A panel of welded mesh, finer than the tall nets."""
    w, h = np.linalg.norm(b - a) * f, np.linalg.norm(d - a) * f; add("mesh", quad(a, b, c, d), N, uv=[[(0, 0), (w, 0), (w, h)], [(0, 0), (w, h), (0, h)]])



def flight(tl, tf, da, db, rails):
    """A stair along the wall from a landing's edge tl down to the walkway at tf, between da and db; rails: the d of its rails."""
    dm = (da + db) / 2; add("tread", steps(P(tl, dm, LA), P(tf, dm, WK), db - da, 6), N)
    add("tier_wall", np.concatenate([poly([P(tl, d, WK), P(tf, d, WK), P(tf, d, WK + .1), P(tl, d, LA - .06)]) for d in (da + .01, db - .01)]), N)
    for d in rails: add("steel_galv", rail([P(tl, d, LA), P(tf, d, WK)], .93, .022, 1.1, 1), N)


for a, b, f in ((to(PV[2], 8, 1.27), 83.3, 84.4), (to(PV[5], 8, -1.27), 105.75, 104.85)):
    x, y = min(a, b), max(a, b); add("tread", slab(x, y, 6.62, 8.3, WK, LA), N); flight(b, f, 6.62, 8.1, (6.66,)); add("steel_galv", rail(P(np.array([a, b]), 6.66, LA), .93, .022, 1.2, 1), N); add("tier_wall", slab(x, y, 8.3, 8.34, WK, lt(7) - .01), N)
add("tread", slab(89.55, 90.55, 7.0, 8.3, WK, LA), N); flight(89.55, 88.5, 7.0, 8.1, (7.04, 8.06)); add("yellow_strip", strip(89.57, 89.9, (7.1, LA + .012), (8.1, LA + .012)), N)
for q in ([P(90.52, 8.1, LA), P(90.52, 7.04, LA)], [P(90.52, 7.04, LA), P(89.55, 7.04, LA)]): meshq(q[0] + [0, .05, 0], q[1] + [0, .05, 0], q[1] + [0, .93, 0], q[0] + [0, .93, 0]); add("steel_galv", rail(q, .95, .022, 1.2, 1), N)
add("tier_wall", np.concatenate([slab(98.44, 99.25, 8.14, 8.32, WK, lt(7) - .005), slab(89.55, 90.55, 8.3, 8.34, WK, lt(7) - .005)]), N); a, b = P(98.85, 8.16, lt(7)), P(98.85, 6.62, WK); v = (b - a) / 7; s_ = np.cross([0, 1., 0], [v[0], 0, v[2]]); s_ *= .55 / np.linalg.norm(s_)
for i in range(1, 7): c = a + v * i; h_ = np.array([v[0], 0, v[2]]) * .62; add("tread", np.concatenate([quad(c - h_ - s_ - [0, z, 0], c - h_ + s_ - [0, z, 0], c + h_ + s_ - [0, z, 0], c + h_ - s_ - [0, z, 0]) for z in (0, .05)] + [quad(c + g_ * h_ - s_, c + g_ * h_ + s_, c + g_ * h_ + s_ - [0, .05, 0], c + g_ * h_ - s_ - [0, .05, 0]) for g_ in (-1, 1)]), N)
for g_ in (-1, 1):
    p, q = a + g_ * s_, b + g_ * s_; add("steel_galv", np.concatenate([beam(p - [0, .1, 0], q - [0, -.06, 0], .05, .2), rail([p, q], .95, .022, 1.0, 0)]), N); meshq(p + [0, .12, 0], q + [0, .12, 0], q + [0, .9, 0], p + [0, .9, 0])
add("tier_wall", np.concatenate([slab(97.68, 98.05, 7.38, 8.14, WK, WK + .52), slab(103.7, 104.35, 7.25, 8.14, WK, WK + .45)]), N)
add("yellow_strip", np.concatenate([strip(98.1, 98.38, (x, WK + .012), (y, WK + .012)) for x, y in ((5.93, 6.58), (4.54, 5.09))]), N)
add("tread", steps(P(98.6, 2.62, .05), P(98.6, 4.62, WK), 1.9, 6), N)
for a, b in ((85.95, 86.5), (87.6, 88.2), (89.55, 90.15), (91.95, 94.0), (94.6, 97.0), (98.7, 101.4)): rowseats(a - .07, b + .07, 5.37, WK, [], "seat_bel_blue")
# the walkway's south end: a wall with a mesh fence, a lower wall with three rails before it
add("tier_wall", np.concatenate([side(WA, -.16, [(3.68, .0), (5.55, .0), (5.55, 1.2), (3.68, 1.2)]), side(WA, -.16, [(1.75, .0), (3.68, .0), (3.68, .45), (1.75, .45)])]), N)
add("steel_galv", np.concatenate([rail([P(WA, 1.8, .45), P(WA, 3.62, .45)], .65, .022, 1.0, 2), rail([P(WA, 3.78, 1.2), P(WA, 5.6, 1.2)], 1.08, .024, .92, 0), rail([P(WA, 5.6, WK), P(81.15, 5.62, WK)], 1.13, .024, 1.2, 1)]), N)
for q in ([P(WA, 3.8, 1.25), P(WA, 5.58, 1.25)], [P(WA, 5.6, 1.25), P(81.12, 5.62, 1.25)]): meshq(q[0], q[1], q[1] + [0, .75, 0], q[0] + [0, .75, 0])
# the two field-level doorways: a trough between walls that rise with the seats, the doorway's header a storey over it
for t, w in GATES:
    d1 = ld(9)
    for s in (-w - .16, w): add("tier_wall", side(t, s, [(.6, .0), (d1 + 5, .0), (d1 + 5, 2.54), (d1, 2.54), (d1, 3.8), (3.85, 1.24), (L0[0], .95), (.6, .95)]), N); add("steel_galv", rail([P(to(t, d, s + .08), d, y) for d, y in ((3.85, 1.24), (d1 - .1, 3.76))], .4, .022, 1.5, 1), N)
    add("tier_wall", slab(to(t, d1, -w), to(t, d1, w), d1 - .16, d1, 2.54, 3.8), N); add("room", strip(to(t, d1, -w), to(t, d1, w), (d1, 2.54), (d1 + 5, 2.54), 9), N); add("conc_grey", strip(to(t, 5, -w), to(t, 5, w), (.25, .06), (d1 + 5, .06), 9), N)
    add("steel_galv", rail([P(to(t, d1, -w), d1 - .08, 3.8), P(to(t, d1, w), d1 - .08, 3.8)], .3, .022, 1.3, 0), N)

# the deck behind the lower tier, the fascia board and the boxes under the upper tier
add("conc_grey", np.concatenate([strip(a, b, (ld(13), DECK), (ld(15) + .06, DECK)) for a, b in FRONT] + [strip(PS, PNL, (ld(15), DECK), (31.5, DECK)), strip(PS, PNL, (ld(15), DECK - .3), (31.5, DECK - .3))]), N)
BOX, BD = 90.33, ld(15) + .06                                        # south of here the concourse is open under the upper tier, north of it glassed boxes
A_ = [to(t, 15, s) for t in PV[1:3] for s in (-2.33, -1.25, 1.25, 2.33)]
for a, b in ((BACK[0][0] + .1, A_[0]), (A_[1], A_[2]), (A_[3], A_[4]), (A_[5], A_[6]), (A_[7], to(PV[3], 15, -.7))): add("steel_galv", rail(P(ts(a, b), BD, DECK), .95, .024, 2.2, 1), N)
for a, b in ((PS + .1, 60.2), (130.35, PNL - .1)): add("steel_galv", rail(P(np.array([a, b]), 13.5, DECK), 1.0, .024, 1.2, 1), N)
MUL, WP, y1 = [], [], 6.95; mu = lambda t, d=13.5: slab(to(t, d, -.05), to(t, d, .05), d - .07, d + .1, DECK, y1, 9)


def front(a, b, d, sill=(DECK + .1, 5.42), glass="glass_dk"):
    """A box's front: a white board, glass over it."""
    if sill: add("board_white", slab(a, b, d - .05, d + .07, *sill), N)
    add(glass, strip(a, b, (d, sill[1] if sill else DECK), (d, y1)), N)


front(60.25, 66.05, 13.5, (DECK + .22, 5.76)); front(BOX, BACK[0][1], BD, None); WP += [mu(t) for t in (60.25, 66.05)]; MUL += [mu(t, BD) for t in (BOX, 91.8)] + [mu(63.95)]
J_ = [97.63, 100.2, 104.75]                                          # the narrow dark panels between white posts
for a, b in ((BACK[0][1], 93.45), (94.05, 97.44), (97.82, 99.9), (100.45, 104.48), (105.05, 107.43), (111.95, 114.13), (114.2, 116.35), (116.45, 118.6), (118.7, 120.9), (121.0, 123.2), (123.3, 125.5), (125.6, 127.8), (127.9, 130.2)):
    front(a, b, 13.5); (WP if a < 107 else MUL).extend([mu(a + .03), mu(b - .03)])
for a, b in ((93.45, 94.05), (97.44, 97.82), (99.9, 100.45), (104.48, 105.05), (107.43, 107.72)): front(a, b, 13.5, None)
a, b = BACK[1]; add("slate", strip(a, b, (BD, DECK), (BD, 5.4)), N); front(a, b, BD, (5.4, 5.6), "glass_dk")
for t in (*BACK[1], BACK[0][1]): add("board_white", quad(P(t, 13.45, DECK), P(t, BD, DECK), P(t, BD, 5.42), P(t, 13.45, 5.42)), N); add("glass_dk", quad(P(t, 13.45, 5.42), P(t, BD, 5.42), P(t, BD, y1), P(t, 13.45, y1)), N)
MUL += [slab(a, b, 13.4, 13.76, y1, 7.03) for a, b in ((60.25, 66.05), (BACK[0][1], BACK[1][0]), (BACK[1][1], 130.2))] + [slab(a, b, BD - .05, BD + .1, y1, 7.03) for a, b in ((BOX, BACK[0][1]), BACK[1])]
add("slate", np.concatenate(MUL), N); add("board_white", np.concatenate(WP), N)
add("room", np.concatenate([strip(BOX, PN, (20.2, DECK), (20.2, 7.0)), quad(P(BOX, BD, DECK), P(BOX, 20.2, DECK), P(BOX, 20.2, 7.0), P(BOX, BD, 7.0)), quad(P(PN, 13.5, DECK), P(PN, 27, DECK), P(PN, 27, 7.0), P(PN, 13.5, 7.0)), strip(60.25, 66.05, (20.2, DECK), (20.2, 7.0))] + [quad(P(t, 13.5, DECK), P(t, 20.2, DECK), P(t, 20.2, 7.0), P(t, 13.5, 7.0)) for t in (60.25, 66.05)]), N)
for t in np.arange(PS + 2.2, BOX - .5, 4.4): add("steel_sage", np.concatenate([bar(t, 15.5, DECK, 7.0, .13, 8)]), N)
for t in np.arange(PS + 2.2, PN, 4.4): add("precast", slab(to(t, 24, -.2), to(t, 24, .2), 23.8, 24.3, .0, 7.0, 9), N)
add("board_white", np.concatenate([slab(PS, PN, 13.6, 13.74, 7.0, 8.0)]), N); add("conc_grey", strip(PS, PN, (13.74, 7.48), (U0[0], 7.48)), N); add("steel_galv", rail(P(ts(PS, PN), 13.68, 8.0), .5, .022, 2.6, 0), N)

# the upper tier: doorways with their aisles either side, two bays opened out to a platform, the name over the fourth doorway
BAYS = [(PV[0], PV[1]), (PV[4], PV[5])]; PL = ut(4)


def ucut(j):
    d = ud(j) + .4; o = [rng(t, d, 1.27) for t in PV if 4 <= j <= 9]
    if 4 <= j <= 7: o += [(to(a, d, 2.35), to(b, d, -2.35)) for a, b in BAYS]
    if j >= 7: o.append(rng(PV[3], d, 4.6))
    return o


tier(N, PS, PN, *U0, range(14), ucut)
add("conc_grey", np.concatenate([strip(PS, PN, (13.74, 7.0), (17.2, 7.0)), strip(PS, PN, (17.2, 7.0), (18.2, 7.6))]), N)
c = PS                                                               # the rake's underside, open where the stairs come up through it
for t in PV + [None]:
    b = to(t, 20, -1.3) if t else PN; add("conc_grey", strip(c, b, (18.2, 7.6), (26, 13.7)), N)
    if t: add("conc_grey", strip(b, to(t, 20, 1.3), (21.6, 10.3), (26, 13.7), 9), N); c = to(t, 20, 1.3)
for j, t in enumerate(PV):
    nm = j == 3; vom(N, t, ud(4), 20.1, ud(10), PL, ut(10) if not nm else ut(10), 1.1, DECK, run=.25)
    halfsteps(N, t, 1.25, *U0, range(0, 4))
    if not nm:
        for s in (-1.77, 1.77): halfsteps(N, to(t, 21, s), .95, *U0, range(4, 10))
        halfsteps(N, t, 1.2, *U0, range(10, 14))
    else:
        for s in (-1, 1): halfsteps(N, to(t, 18, s * 1.77), .95, *U0, range(4, 6)); halfsteps(N, to(t, 24, s * 5.15), .95, *U0, range(6, 14))
t = PV[3]; w = 4.6; y1 = ut(10)
for a, b in ((-w, -1.26), (1.26, w)): add("tier_wall", slab(to(t, ud(7), a), to(t, ud(7), b), ud(7), ud(7) + .16, ut(6), y1 + 1.3, 9), N)
add("tier_wall", slab(to(t, ud(7), -1.26), to(t, ud(7), 1.26), ud(7), ud(7) + .16, y1 - .25, y1 + 1.3, 9), N)
add("tread", np.concatenate([strip(to(t, 23, a), to(t, 23, b), (ud(7), y1), (ud(14), y1), 9) for a, b in ((-w, -1.26), (1.26, w))] + [strip(to(t, 24, -1.26), to(t, 24, 1.26), (ud(10), y1), (ud(14), y1), 9)]), N)
for s in (-w, w - .12): add("tier_wall", side(t, s, [(ud(7), ut(6)), (ud(14), ut(6)), (ud(14), ut(13) + .02), (ud(13), ut(13) + .02), (ud(10), y1 + 1.0), (ud(7), y1 + 1.3)], .12), N)
k.paint("name_ponting", (255, 255, 255), rough=.7, tex=letters("RICKY PONTING STAND 2015", 1024, 128, (226, 226, 220), (34, 36, 38)))


def board(mat, t, d, s0, s1, y0, y1, node, th=.06):
    """A flat board facing the field with a picture over its whole face; its back and edges plain."""
    a, b = P(to(t, d, s0), d, 0), P(to(t, d, s1), d, 0); n = P(t, d - 1, 0) - P(t, d, 0); n /= np.linalg.norm(n); up = np.array([0, 1., 0]); r = np.cross(up, n); l, r_ = (a, b) if (b - a) @ r > 0 else (b, a)      # left and right as read from the field
    q = [l + up * y0, r_ + up * y0, r_ + up * y1, l + up * y1]; add(mat, quad(*q), node, uv=[[(0, 1), (1, 1), (1, 0)], [(0, 1), (1, 0), (0, 0)]]); g = [v - n * th for v in q]
    add("steel_galv", np.concatenate([quad(*g)] + [quad(q[i], q[(i + 1) % 4], g[(i + 1) % 4], g[i]) for i in range(4)]), node)


board("name_ponting", t, ud(7) - .04, -3.6, 3.6, y1 + .42, y1 + 1.32, N)
for a, b in BAYS:
    ta, tb = to(a, 19.5, 2.35), to(b, 19.5, -2.35); dw = ud(8); yw = ut(8) + .55
    add("conc_grey", strip(ta, tb, (ud(4), PL), (dw, PL)), N); add("tier_wall", slab(ta, tb, dw - .14, dw + .02, PL, yw), N); add("riser", strip(ta, tb, (ud(4), ut(3)), (ud(4), PL)), N)
    for q, sg in ((ta, 1), (tb, -1)):
        n = 12; p0, p1 = P(to(q, dw - .62, sg * .1), dw - .62, ut(8)), P(to(q, dw - .62, sg * 3.7), dw - .62, PL); st = steps(p1, p0, .95, n); add("tread", st, N)
        for off in (-.47,): add("steel_galv", rail([P(to(q, dw - 1.1, sg * 3.7), dw - 1.1, PL), P(to(q, dw - 1.1, sg * .1), dw - 1.1, ut(8))], .95, .024, 1.2, 1), N)
        add("tier_wall", side(q, 0 if sg > 0 else -.12, [(ud(4), ut(3)), (dw - 1.1, ut(3)), (dw - 1.1, ut(7) + .3), (ud(4), PL + .9)], .12), N)
    add("steel_galv", rail(P(ts(to(ta, 18, .2), to(tb, 18, -.2)), ud(4) + .06, PL), 1.05, .024, 1.8, 2), N)
    add("steel_galv", rail(P(ts(to(ta, 21, 1.1), to(tb, 21, -1.1)), dw - .06, yw), .45, .022, 2.2, 0), N)
# behind the last row: a parapet, a walkway deck out to the skin, the two white cabins
c = PS
add("tier_wall", slab(PS, PN, ud(14), ud(14) + .14, ut(13) - .6, ut(13) + 1.0), N)
add("roof_flat", strip(PS, PN, (ud(14), 13.3), (34.6, 13.3)), N)
for t, cs in ((PV[1], .75), (PV[6], -3.85)): add("render_white", slab(to(t, 25, cs), to(t, 25, cs + 3.1), ud(12) + .3, ud(14) - .02, ut(12) - .1, 17.0, 9), N); add("plant", slab(to(t, 25, cs + (.15 if cs > 0 else 2.0)), to(t, 25, cs + (1.05 if cs > 0 else 2.9)), ud(12) + .24, ud(12) + .32, ut(12) + .1, 16.5, 9), N)

# ---- its seats: grey-green with sky-blue wedges dealt from the doorways (September 2022), royal blue low down in the lower tier
UB = [(PS, 8.5), (PV[0], 5.5), (PV[0] + .01, 6), (68.2, 6), (PV[1], 9), (PV[1] + .01, 9), (77.4, 2.4), (PV[2], 9.4), (PV[2] + .01, 9.2), (PV[3], 1.6), (PV[3] + .01, 1.6), (PV[4], 10.2), (PV[4] + .01, 12), (103, 11.5), (PV[5], 11), (PV[5] + .01, 5.5), (111.5, 2.4), (PV[6], 2.2), (PV[6] + .01, 2.4), (PV[7], 9.6), (PV[7] + .01, 9.5), (PN, 6)]
ub = lambda t: np.interp(t, *zip(*UB))
for j in range(14):
    d, y = ud(j + 1), ut(j); m = ud(j) + .4; g = []
    for q, t in enumerate(PV):
        if j < 4: g.append(rng(t, m, .68 if j < 3 else 2.33))
        elif q == 3: g.append(rng(t, m, 2.4 if j < 6 else 5.75))
        elif j < 10: g.append(rng(t, m, 2.33))
        else: g.append(rng(t, m, .66))
    if 4 <= j <= 7: g += BAYS
    if j == 8: g += [(to(a, m, 2.3), to(a, m, 3.5)) for a, b in BAYS] + [(to(b, m, -3.5), to(b, m, -2.3)) for a, b in BAYS]
    if j >= 12: g += [(to(t, m, a_), to(t, m, b_)) for t, a_, b_ in ((PV[1], .5, 4.0), (PV[6], -4.0, -.5))]
    rowseats(PS + .25, PN - .25, d, y, g, lambda t, j=j: "seat_bel_blue" if j < np.floor(ub(t) + .5) else "seat_bel_green")
LB = [(PS, 9), (PV[0], 8), (68, 6.5), (PV[1], 7), (PV[2], 6), (PV[2] + .1, 7.6), (PV[3], 8.5), (PV[4], 9.5), (PV[5], 9), (PV[5] + .1, 6.6), (PV[6], 7.4), (120, 7.4), (PV[7], 6.4), (PV[7] + .1, 6.6), (129.6, 8), (132.3, 10.4), (PNL, 11)]
LBt = [q[0] for q in LB]; LBv = [1.075 * q[1] - .9 for q in LB]
for i in range(-1, 15):
    d, y = ld(i + 1), lt(i) if i >= 0 else .05; m = d - .4; g = list(FRONT) if i > 12 else []
    for q, t in enumerate(PV):
        if q in (3, 4): g.append(rng(t if q == 3 else 98.85, m, .66))
        elif q == 2 and i < 8: continue
        elif i < 3: g.append(rng(t, m, .66))
        elif i < 12: g.append(rng(t, m, 2.33))
        else: g += [(to(t, m, -2.33), to(t, m, -1.25)), (to(t, m, 1.25), to(t, m, 2.33))]
    if i <= 8: g += [rng(t, m, w + .3) for t, w in GATES]
    if i < 2: g.append((78.1, 101.0 if i >= 0 else PNL))
    elif i == 2: g.append((78.1, T5))
    elif i == 3: g.append((78.1, to(PV[5], m, 2.33)))
    elif i < 7: g.append((79.3, to(PV[5], m, 2.33)))
    elif i == 7: g.append((79.3, to(PV[2], m, 2.33)))
    rowseats(PS + .25, PNL - .3, d, y, g, lambda t, i=i: "seat_bel_royal" if i < np.floor(np.interp(t, LBt, LBv) + .5) else "seat_bel_blue")

# ---- its roof: six ridged glazed wedges between white metal panels, folded pale and navy panels down the back (aerial for the plan, oblique for the folds)
def lerp(a, b, f): return np.asarray(a, float) + (np.asarray(b, float) - np.asarray(a, float)) * f
def mid(poly_, f):
    """The point a fraction f along a line of points."""
    q = np.asarray(poly_, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; return np.array([np.interp(f * s[-1], s, q[:, i]) for i in range(q.shape[1])])


def zipped(A, B, key=2):
    """Triangles between two lines of points that both run up the axis `key`."""
    i = j = 0; o = []; A, B = np.asarray(A, float), np.asarray(B, float)
    while i < len(A) - 1 or j < len(B) - 1:
        if j == len(B) - 1 or (i < len(A) - 1 and A[i + 1][key] <= B[j + 1][key]): o.append([A[i], A[i + 1], B[j]]); i += 1
        else: o.append([A[i], B[j], B[j + 1]]); j += 1
    return np.array(o)


RF = [(-74.9, -37.3), (-75.1, -34), (-75.8, -28), (-76.2, -20), (-76.3, -13), (-76.0, -8), (-75.4, -3), (-74.7, 2), (-73.5, 8), (-72.0, 13.5), (-70, 20), (-68.0, 25.5), (-66, 30), (-63.5, 35.5), (-60.5, 41), (-57.5, 46), (-54, 51.3), (-50.5, 56), (-47, 60.3), (-44, 64), (-41.3, 67.3)]      # the roof's front edge
WD = [((-79.2, -37.5), (-80.5, -30.2), (-96.9, -36.3), (-98.3, -41), (-99.1, -31.9)), ((-80.9, -16.2), (-80.9, -8.3), (-97.9, -11.7), (-102, -15.6), (-101.6, -6.5)), ((-78.7, 5.8), (-77.2, 13.7), (-94.9, 13), (-99.8, 10), (-97.9, 18.7)),
      ((-73, 26.9), (-70.2, 34.5), (-87.5, 37), (-93, 34.5), (-89, 42.9)), ((-63.6, 46.5), (-59.4, 53.8), (-75.9, 59.2), (-82, 57.8), (-76.9, 65.2)), ((-50.9, 64.5), (-45.4, 70), (-60.5, 79.1), (-66.7, 78.3), (-59.2, 83.4))]
TIP = [(-103, -24), (-103, 1.8), (-97.3, 27), (-87.6, 51), (-74.3, 73.5)]
OUTL = [(-100.8, -41.5), (-101.5, -38), (-103, -24.2), (-104.6, -15), (-104.5, -10), (-103, 1.8), (-102.3, 6), (-101.2, 12), (-99.8, 20), (-97.6, 27), (-95.5, 33), (-93.4, 39), (-91, 44), (-87.6, 51), (-83, 58), (-78, 65), (-73.9, 73), (-69, 79), (-62.8, 87)]
RIB = Image.new("RGB", (256, 256), (255, 255, 255)); d_ = ImageDraw.Draw(RIB)
for x in range(0, 256, 32): d_.line([(x, 0), (x, 255)], fill=(222, 226, 226), width=2)
for y in (0, 128): d_.line([(0, y), (255, y)], fill=(206, 212, 212), width=3)
k.paint("poly_sheet", (206, 217, 218), rough=.55, tex=png(RIB), alpha=.66)
k.paint("skin_deep", (34, 62, 122), rough=.5, tex=png(RIB))
N = "ponting_roof"; HF, HA, HB, HT, HE = 18.6, 20.4, 17.37, 14.45, 13.75
W3 = [(A3(a, HF), A3(b, HF), A3(c_, HA), A3(e, HB), A3(f, HB)) for a, b, c_, e, f in WD]; T3 = [A3(q, HT) for q in TIP]; E3 = A3(OUTL, HE)
GN = [A3((-74.0, -40.4), 12.9), A3((-86, -43.4), 12.9), A3((-98.3, -41.6), 12.9)]; GS = [np.array([-38.2, 16.7, 69.7]), np.array([-50.9, 15.0, 84.4]), E3[-1]]
glz = []; wht = []; und = []; fr = []; big = []
for a, b, c_, e, f in W3: glz += [poly([a, b, c_]), poly([a, c_, e]), poly([b, c_, f]), poly([e, f, c_])]; fr += [tube(p, q, .13, .13, 6) for p, q in ((a, c_), (b, c_), (e, c_), (f, c_))]
lines = [(None, None)] * 0
pan = [([W3[i][1], W3[i + 1][0]], [W3[i][4], W3[i + 1][3]]) for i in range(5)]
for i, (f_, b_) in enumerate(pan):
    m_f, m_b = lerp(*f_, .5) + [0, .1, 0], lerp(*b_, .5) + [0, .1, 0]; wht += [quad(f_[0], m_f, m_b, b_[0]), quad(m_f, f_[1], b_[1], m_b), poly([b_[0], m_b, T3[i]]), poly([m_b, b_[1], T3[i]])]
    dn = np.array([0, -.34, 0]); und += [quad(f_[0] + dn, m_f + dn, m_b + dn, b_[0] + dn), quad(m_f + dn, f_[1] + dn, b_[1] + dn, m_b + dn), poly([b_[0] + dn, m_b + dn, T3[i] + dn]), poly([m_b + dn, b_[1] + dn, T3[i] + dn])]
    for q in np.linspace(.04, .97, 8): p0, p1, p2 = lerp(f_[0], b_[0], q), lerp(m_f, m_b, q), lerp(f_[1], b_[1], q); fr += [beam(p0 - [0, .48, 0], p1 - [0, .48, 0], .1, .24), beam(p1 - [0, .48, 0], p2 - [0, .48, 0], .1, .24)]
    big += [tube(m_f - [0, .75, 0], m_b - [0, .8, 0], .13, .13, 7), tube(m_b - [0, .8, 0], T3[i] - [0, .6, 0], .1, .1, 6)]
F3 = A3(RF, 18.8); fb = [F3[0]] + [q for w_ in W3 for q in (w_[0], w_[1])]; wht.append(zipped(F3, fb)); und.append(zipped(F3, fb) - [0, .34, 0])      # the white strip before the wedges
a, b, c_, e, f = W3[0]; glz += [poly([F3[0], GN[0], GN[1]]), poly([F3[0], GN[1], a]), poly([a, GN[1], e]), poly([e, GN[1], GN[2]])]; fr += [tube(p, q, .1, .1, 6) for p, q in ((F3[0], GN[1]), (a, GN[1]), (e, GN[1]), (F3[0], a), (a, e))]
a, b, c_, e, f = W3[5]; glz += [poly([F3[-1], GS[0], GS[1]]), poly([F3[-1], GS[1], b]), poly([b, GS[1], f]), poly([f, GS[1], GS[2]])]; fr += [tube(p, q, .1, .1, 6) for p, q in ((F3[-1], GS[1]), (b, GS[1]), (f, GS[1]), (F3[-1], b), (b, f))]
add("poly_sheet", np.concatenate(glz), N); add("roof_white", np.concatenate(wht), N); add("sof_green", np.concatenate(und), N)
front = [GN[0]] + list(F3) + [GS[0]]
add("roof_fascia", np.concatenate([beam(p - [0, .16, 0], q - [0, .16, 0], .16, .5) for p, q in zip(front[:-1], front[1:])]), N)
# the frames under each wedge's two sides: a heavy tube, a prop from the back of the seats, braces, glazing bars and a lattice between them
for a, b, c_, e, f in W3:
    pr = []
    for p, q in ((a, e), (b, f)):
        t_, d_0 = inv(lerp(p, q, .8)[[0, 2]]); d_0 = 26.35; ft = P(t_, d_0, 13.3); hd = lerp(p, q, (d_0 - inv(p[[0, 2]])[1]) / (inv(q[[0, 2]])[1] - inv(p[[0, 2]])[1])); pr.append((ft, hd))
        big += [tube(p - [0, .5, 0], q - [0, .5, 0], .17, .17, 8), tube(ft, hd - [0, .5, 0], .2, .2, 8), tube(ft + [0, 1.5, 0], lerp(p, q, .42) - [0, .5, 0], .11, .11, 7), tube(ft + [0, .2, 0], q - [0, .5, 0], .11, .11, 7)]
    for q in (.2, .4, .6, .8, 1.0): p0, p1 = lerp(a, e, q), lerp(b, f, q); fr.append(tube(p0 - [0, .5, 0], p1 - [0, .5, 0], .07, .07, 6))
    for q0, q1 in ((.2, .4), (.4, .6), (.6, .8), (.8, 1.0)): fr.append(tube(lerp(a, e, q0) - [0, .5, 0], lerp(b, f, q1) - [0, .5, 0], .05, .05, 5))
    for m_ in (.33, .67): fr.append(tube(lerp(a, b, m_) - [0, .1, 0], lerp(c_, lerp(a, b, m_), .3) - [0, .1, 0], .04, .04, 5))
    (f0, h0), (f1, h1) = pr; big += [tube(f0 + [0, .3, 0], h1 - [0, .6, 0], .08, .08, 6), tube(f1 + [0, .3, 0], h0 - [0, .6, 0], .08, .08, 6)]
add("steel_sage", np.concatenate(fr + big), N)
# lamps along the front edge, in pairs (oblique view and the April 2022 photo)
fl = []
for z_ in (-27.9, -22.0, -16.8, 50.5, 53.7, 60.1):
    q = np.array(front); i = int(np.clip(np.searchsorted(q[:, 2], z_) - 1, 0, len(q) - 2)); p = lerp(q[i], q[i + 1], (z_ - q[i][2]) / (q[i + 1][2] - q[i][2])); u_ = q[i + 1] - q[i]; u_ /= np.linalg.norm(u_); v_ = np.cross(u_, [0, 1, 0]); v_ = v_ if v_ @ (np.array([0, 0, 0]) - p) > 0 else -v_
    for s in ((-.6, .6) if z_ != 50.5 else (0,)): c = p + u_ * s + v_ * .1; fl += [tube(c, c + [0, .3, 0], .03, .03, 5), box(c + [0, .42, 0], u_ * .28, np.array([0, .1, 0]) + v_ * -.22, np.array([0, .07, 0]) + v_ * .03)]
add("steel_galv", np.concatenate(fl), N); sp = []
for z_ in (59.4, 49.8, 41.5, 40.5, 30.2, 20.5, 19.4, 8.4, -2.5, -14.2, -25.6):      # the loudspeakers hung under the same edge
    q = np.array(front); i = int(np.clip(np.searchsorted(q[:, 2], z_) - 1, 0, len(q) - 2)); p = lerp(q[i], q[i + 1], (z_ - q[i][2]) / (q[i + 1][2] - q[i][2])); u_ = q[i + 1] - q[i]; u_ /= np.linalg.norm(u_); v_ = np.cross(u_, [0, 1, 0]); v_ = v_ if v_ @ -p > 0 else -v_; c = p - v_ * 1.1
    sp += [box(c - [0, 1.25, 0], u_ * .32, np.array([0, .42, 0]), v_ * .3), tube(c - [0, .3, 0], c - [0, .85, 0], .04, .04, 5)]
add("board_dark", np.concatenate(sp), N)

# the skin: the upper sheets from the roof's back edge to the outer fold, then pale and navy panels, then the skirts
up = [W3[0][3]]
for i in range(6): up += ([W3[i][3]] if i else []) + [W3[i][4]] + ([T3[i]] if i < 5 else [])
add("poly_sheet", zipped(up, E3), N)
ez = E3[:, 2]; Ex = lambda z: np.interp(z, ez, E3[:, 0])
UZ = np.array([(14, -40.4), (70, -31.8), (125, -23.4), (180, -15), (240, -6.1), (295, 2.2), (345, 9.7), (403, 18.6), (460, 27.7), (513, 36.3), (560, 44.3), (603, 52), (685, 68.2), (713, 73.7), (746, 81.3), (771, 87.1)], float); uz = lambda u: np.interp(u, UZ[:, 0], UZ[:, 1])
FH = np.array([(-42, 8.8), (-39.7, 8.8), (-31.8, 8.5), (-15, 8.7), (-10, 8.6), (2, 9.7), (10.6, 9.3), (20, 8.1), (36, 7.9), (45, 8.4), (76, 7.5), (83, 7.7), (90, 7.7)]); Fy = lambda z: np.interp(z, FH[:, 0], FH[:, 1])
nz = lambda *q: np.array([(uz(u), f) for u, f in q])
NT = nz((14, 1), (20, 1), (180, 0), (345, 0), (345.1, 0), (413, 0), (563, 0), (603, 0), (603.1, 0), (780, 0)); NB = nz((14, 1), (212, 1), (240, .74), (295, .35), (345, 0), (413, 0), (514, 1), (563, 1), (603, 0), (665, 0), (713, 1), (780, 1))
SB = np.array([(-42, 8.6), (-39.7, 8.4), (-23.6, 5.6), (-14.8, 4.2), (-14.6, .3), (-12.3, .3), (-12.2, 6.3), (-10.8, 8.4), (-10.3, 8.4), (-9.1, 6.4), (-9.0, 5.4), (-8.8, 5.2), (-7.6, 8.2), (-6.6, 7.6), (-6.2, 5.1), (2.2, 7.1), (6.7, 8.4), (10.6, 9.0), (14.9, 8.7), (16.5, 7.4), (20.2, 2.5), (28.6, 1.9), (76.7, 4.4), (82.3, 2.6), (90, 2.6)])
zs = np.unique(np.r_[np.arange(E3[0][2], E3[-1][2], 2.), ez, UZ[:, 1], SB[:, 0], NT[:, 0], NB[:, 0]].round(3)); zs = zs[(zs >= E3[0][2]) & (zs <= E3[-1][2])]
def skn(z, y):
    """A point of the back wall under the fold, at height y: it leans in below the lower fold."""
    a = np.array([Ex(z), z]); q = np.array([Ex(z + .5) - Ex(z - .5), 1.0]); n = np.array([q[1], -q[0]]) / np.hypot(*q); F_ = Fy(z); r = .5 * min(1, (HE - y) / (HE - F_)) + max(0, F_ - y) * .3; g = a + n * r; return np.array([g[0], y, g[1]])
pale, navy, skirt, seam = [], [], [], []
for z0, z1 in zip(zs[:-1], zs[1:]):
    if z1 - z0 < 1e-3: continue
    e0, e1 = z0 + 1e-4, z1 - 1e-4; t0, t1 = np.interp([e0, e1], NT[:, 0], NT[:, 1]); b0, b1 = np.interp([e0, e1], NB[:, 0], NB[:, 1]); b0, b1 = max(b0, t0), max(b1, t1); y = lambda z, f: HE + (Fy(z) - HE) * f
    for lst, (u0, u1), (w0, w1) in ((pale, (0, 0), (t0, t1)), (navy, (t0, t1), (b0, b1)), (pale, (b0, b1), (1, 1))):
        if max(w0 - u0, w1 - u1) > 1e-3: lst.append(quad(skn(z0, y(z0, u0)), skn(z1, y(z1, u1)), skn(z1, y(z1, w1)), skn(z0, y(z0, w0))))
    s0, s1 = np.interp([e0, e1], SB[:, 0], SB[:, 1])
    if max(Fy(z0) - s0, Fy(z1) - s1) > .05: skirt.append(quad(skn(z0, Fy(z0)), skn(z1, Fy(z1)), skn(z1, min(s1, Fy(z1))), skn(z0, min(s0, Fy(z0)))))
for u in (70, 125, 180, 240, 295, 403, 460, 513, 560, 603, 685, 713, 746): z = uz(u); seam.append(tube(skn(z, HE) + [-.03, 0, 0], skn(z, Fy(z)) + [-.03, 0, 0], .06, .06, 5))
for (u0, v0), (u1, v1) in (((235, 0), (183, 1)), ((240, 0), (214, 1)), ((513, 0), (552, 1)), ((603, 0), (563, 1)), ((685, 0), (718, 1))): z0, z1 = uz(u0), uz(u1); seam.append(tube(skn(z0, HE) + [-.06, 0, 0], skn(z1, Fy(z1)) + [-.06, 0, 0], .1, .1, 6))
for a, b in zip(E3[:-1], E3[1:]): seam.append(tube(a, b, .07, .07, 5))
add("skin_silver", np.concatenate(pale), N); add("skin_deep", np.concatenate(navy), N); add("skin_silver2", np.concatenate(skirt), N); add("steel_white", np.concatenate(seam), N)
# its two ends under the roof, and the ground storey set back behind the skirts: columns, glass over a wall, roller shutters between
def curtain(top, y0, mat, node):
    """An upright wall under a line of points, down to y0."""
    q = np.asarray(top, float); b = q.copy(); b[:, 1] = y0; add(mat, ruled(q, b), node)


gy = lambda q, y: np.array([[p[0], y, p[2]] for p in q]); NE_ = [GN[0], GN[1], GN[2], E3[0] + [0, -.6, 0]]
curtain([q - [0, .3, 0] for q in NE_], 8.5, "poly_sheet", N); curtain(gy(NE_, 8.5), 6.6, "board_white", "ponting_stand"); curtain(gy(NE_[1:], DECK), 0, "precast", "ponting_stand")      # behind the big screen: sheeting over a pale panel, the concourse open under it (April 2022)
fr = []
for q in np.linspace(0, 1, 6): p = lerp(NE_[0], NE_[1], q); fr.append(tube([p[0], 8.5, p[2]], p - [0, .3, 0], .06, .06, 5))
fr += [tube([NE_[0][0], 8.5, NE_[0][2]], NE_[1] - [0, .3, 0], .06, .06, 5), tube([NE_[1][0], 8.5, NE_[1][2]], lerp(NE_[0], NE_[1], .5) - [0, .3, 0], .06, .06, 5), tube([NE_[0][0], 10.6, NE_[0][2]], [NE_[1][0], 10.6, NE_[1][2]], .05, .05, 5)]
add("steel_sage", np.concatenate(fr), N)
q0, q1, q2, q3 = GS[2], lerp(GS[2], GS[1], .6), [-58.5, 8.6, 86.2], [GS[2][0], 8.6, GS[2][2]]; add("skin_deep", quad(q0, q1, q2, q3), N); add("skin_silver", quad(q1, GS[1], [GS[1][0], 8.6, GS[1][2]], q2), N); add("steel_white", np.concatenate([tube(q1, q2, .1, .1, 6), tube(q0, GS[1], .08, .08, 5)]), N)      # the sheets that turn in to the next stand's roof
N = "ponting_stand"; gt = [q for q in np.arange(PS + 1.0, PNL - 1.0, 4.35)]
for a, b in zip(gt[:-1], gt[1:]):
    sh = int(round((a - PS) / 4.35)) % 3 == 1; add("render_white", slab(a, b, 31.4, 31.62, 0, .5 if sh else 1.5), N); add("steel_galv" if sh else "win_dark", strip(a, b, (31.5, .5 if sh else 1.5), (31.5, 3.2)), N); add("slate", strip(a, b, (31.5, 3.2), (31.5, DECK - .3)), N); add("precast", slab(to(a, 31, -.22), to(a, 31, .22), 31.2, 31.8, 0, DECK, 9), N)
    add("precast", slab(to(a, 31, -.2), to(a, 31, .2), 31.0, 31.5, DECK, 8.4, 9), N)
add("steel_galv", rail(P(ts(PS, PNL), 31.4, DECK), 1.1, .024, 2.4, 2), N)


def endwall(node, t, s, d0, y0, dep, rise, rows, bot, extra=(), mat="precast", th=.22, up=.5):
    """The wall closing a tier's end, its coping running up the rake; extra: more top points behind the last row."""
    a, b = rows[0], rows[-1] + 1; top = [(d0 + dep * a - .25, y0 + rise * a + up), (d0 + dep * b, y0 + rise * b + up)] + list(extra); add(mat, side(t, s, [(top[0][0], bot)] + top + [(top[-1][0], bot)], th), node)
    add("cream", np.concatenate([beam(P(to(t, d, s + th / 2), d, y + .03), P(to(t, e, s + th / 2), e, z + .03), th + .1, .08) for (d, y), (e, z) in zip(top[:-1], top[1:])]), node)


endwall(N, PS, -.22, *L0, range(13), 0, [(14.4, DECK + 1.0)]); endwall(N, PNL, 0, *L0, range(13), 0)
endwall(N, PS, -.22, *U0, range(14), 7.0, [(26.2, 15.3)]); endwall(N, PN, 0, *U0, range(14), 7.0, [(26.2, 15.3)])
add("precast", slab(130.05, 130.5, 13.7, 14.1, DECK, 7.0, 9), N)

# ---- between this stand and the David Boon Stand: a way through from the field, a balcony with glass, a plain dark board and three dark rows over it (April 2022)
J0, J1 = 55.95, to(PS, 10, -.25); N = "junction"
add("conc_grey", np.concatenate([strip(J0, J1, (.3, .03), (30, .03)), slab(J0, J1, 10.0, 24, 4.0, DECK), slab(J1, PS + .02, 14.45, 24.2, 4.0, DECK - .003), slab(J0, J1, 9.95, 14.2, 8.6, 8.9)]), N)
add("render_white", np.concatenate([slab(J0, J1, 9.9, 10.05, 3.85, DECK + .12), slab(J0, to(J1, 10, -1.3), 16, 16.2, 0, 2.0)]), N); add("glass_clear", strip(J0, J1, (9.98, DECK + .12), (9.98, 5.45)), N)
add("steel_white", np.concatenate([rail(P(ts(J0, J1, 1.1), 9.98, DECK), 1.2, .03, 9, 0)]), N); add("steel_galv", np.concatenate([rail(P(ts(J0, J1, 1.1), 10.0, 9.2), .7, .024, 1.6, 1)] + [rail([P(t_, 10.05, 8.9), P(t_, 10.6, 8.9), P(t_, 13.1, 9.54)], 1.0, .024, 1.3, 1) for t_ in (J0 + .05, J1 - .05)] + [rail([P(t_, 24.2, DECK), P(t_, 31.4, DECK)], 1.05, .024, 2.4, 2) for t_ in (J0 + .05, PS + .05)] + [rail([P(PNL - .05, 13.6, DECK), P(PNL - .05, 29.4, DECK)], 1.05, .024, 2.4, 2)]), N); add("board_dark", slab(J0, J1, 9.9, 10.1, 6.65, 9.2), N)
for i in range(3):
    d, y = 10.6 + .85 * i, 8.9 + .32 * i; add("tread", strip(J0, J1, (d, y), (d + .85, y)), N); add("riser", strip(J0, J1, (d, y - .32), (d, y)), N); rowseats(J0 + .2, J1 - .15, d + .85, y, [], "seat_bel_dark")
add("roof_flat", strip(J0, J1, (13.15, 8.6), (26, 8.6)), N); add("precast", np.concatenate([slab(J0, J1, 13.2, 13.36, 8.6, 10.9), slab(J0, to(J0, 10, .3), 9.7, 10.2, 0, 9.2, 9), slab(to(J1, 10, -.3), J1, 9.7, 10.2, 0, 9.2, 9), slab(J0, J1, 24, 24.2, DECK, 8.6)]), N)
add("steel_sage", np.concatenate([bar(57.9, 21, 8.6, 16.6, .28, 10), tube(P(57.9, 21, 11), P(56.2, 27, 15.0), .11, .11, 7), tube(P(57.9, 21, 11), P(59, 27, 15.4), .11, .11, 7)]), N)

# ---- the interchange boxes on the boundary: seventeen white shelters, each roof tipped up to its south edge, solid backs on the walkway, two rows of dark seats inside (May 2024)
N = "ponting_stand"; n = 17; B0, B1 = 80.42, WN; w = (B1 - B0) / n; wh, st = [], []
for i in range(n):
    a, b = B0 + w * i, B0 + w * (i + 1); e = 4.02 if i < 3 else 4.47; b_ = b - .03; lo, hi = 2.07, 2.13
    wh += [quad(P(a, 2.2, hi), P(a, e, hi), P(b_, e, lo), P(b_, 2.2, lo)), quad(P(a, 2.2, hi - .1), P(a, e, hi - .1), P(b, e, lo - .02), P(b, 2.2, lo - .02)), quad(P(a, 2.2, hi), P(a, e, hi), P(a, e, lo - .02), P(a, 2.2, lo - .02))]
    wh += [quad(P(a, d, hi), P(b_, d, lo), P(b_, d, lo - .1), P(a, d, hi - .1)) for d in (2.2, e)] + [slab(a + .02, b - .02, e - .06, e - .01, .05, lo, 9), slab(a, a + .035, e - .02, e + .05, WK, hi - .02, 9)]
    st += [bar(a + .03, 2.3, .05, lo, .035, 5)]
    for d in ((e - .1,) if i < 3 else (3.42, e - .1)): rowseats(a + .02, b - .02, d, .05, [], "seat_bel_dark")
wh += [quad(P(B0 + 3 * w, 3.95, .05), P(B0 + 3 * w, 4.47, .05), P(B0 + 3 * w, 4.47, 2.1), P(B0 + 3 * w, 3.95, 2.1)), slab(B0 - .04, B0, 2.2, 3.98, .05, 2.06, 9), slab(B1 - .04, B1, 2.4, 4.43, .05, 2.06, 9)]; add("board_white", np.concatenate(wh), N); add("steel_white", np.concatenate(st), N)

# ---- the big screen on its brackets before the stand's north end (April 2022, May 2024)
S4 = np.array([(-85.75, 14.97, -30.75), (-79.97, 14.83, -38.9), (-80.0, 8.8, -38.8), (-85.6, 8.95, -30.7)]); e = S4[1] - S4[0]; e[1] = 0; e /= np.linalg.norm(e); v_ = np.array([-e[2], 0, e[0]]); v_ = v_ if v_ @ (-S4[0]) > 0 else -v_; c_ = S4.mean(0); hw, hh = 4.98, 3.03
N = "video_board"; k.drop("video_board", "")
q = [c_ - e * hw - [0, hh, 0], c_ + e * hw - [0, hh, 0], c_ + e * hw + [0, hh, 0], c_ - e * hw + [0, hh, 0]]; r_ = np.cross([0, 1., 0], v_); q = q if (q[1] - q[0]) @ r_ > 0 else [q[1], q[0], q[3], q[2]]
add("screen", quad(*q), N, uv=[[(0, 1), (1, 1), (1, 0)], [(0, 1), (1, 0), (0, 0)]]); add("board_dark", box(c_ - v_ * .22, e * (hw + .12), np.array([0, hh + .12, 0]), v_ * .19), N); lat = []
for s in np.linspace(-hw + .2, hw - .2, 5): lat += [tube(c_ + e * s - v_ * 1.3 - [0, hh, 0], c_ + e * s - v_ * 1.3 + [0, hh - .3, 0], .07, .07, 5)] + [tube(c_ + e * s - v_ * .4 + [0, y, 0], c_ + e * s - v_ * 1.3 + [0, y, 0], .05, .05, 5) for y in (-hh, -hh / 3, hh / 3, hh - .3)]
for y in (-hh, -hh / 3, hh / 3, hh - .3): lat.append(tube(c_ - e * hw - v_ * 1.3 + [0, y, 0], c_ + e * hw - v_ * 1.3 + [0, y, 0], .06, .06, 5))
for s in (-3.2, 3.2): lat += [tube(c_ + e * s - v_ * 1.3 - [0, hh, 0], [*(c_ + e * s - v_ * 1.3)[:1], 7.0, (c_ + e * s - v_ * 1.3)[2]], .11, .11, 6)]
add("board_dark", np.concatenate(lat), N)


# ================================================================== the David Boon Stand (south): one deep tier under a beam roof
N = "boon_stand"; B0 = (2.9, .75, .8, .4325); bt = lambda i: B0[1] + B0[3] * i; bd = lambda i: B0[0] + B0[2] * i; BE, BW = -34.4, 55.7
AI = {11: 49.8, 12: 43.1, 13: 36.0, 14: 29.0, 15: 21.8, 16: 14.3, 17: 7.0, 18: -.5, 19: -8.0, 20: -14.7, 21: -22.0, 22: -29.3}      # its aisles, by the number plates on the back wall (the lower bay's number)
VB = {n: AI[n] - np.sign(AI[n]) * 1.68 / dsdt(AI[n], 9) for n in AI if n not in (17, 18)}; MB = (-5.7, 6.6); BG = [(16.35, 1.3, 2), (-17.3, 1.15, 3)]


def bcut(i):
    d = bd(i) + .4; o = [rng(t, d, 1.12) for t in VB.values() if 6 <= i <= 10] + [rng(t, d, w + .16) for t, w, n_ in BG if i < n_]
    if i >= 16: o.append(MB)
    return o


tier(N, BE, BW, *B0, range(21), bcut, first=.25); add("conc_grey", strip(BE, BW, (.25, .25), (B0[0], .25)), N); add("riser", strip(BE, BW, (.25, 0), (.25, .25)), N)
for n, t in AI.items(): halfsteps(N, t, 1.12, *B0, range(0, 16 if n in (18,) else 21))
for n, t in VB.items():
    vom(N, t, bd(6), 10.9, bd(11), bt(5), bt(11) - .02, .95, .05, wallmat="vom_conc", front=False); add("steel_galv", rail([P(to(t, bd(5), s), bd(5) + .05, bt(5)) for s in (-1.1, 0, 1.1)], 1.0, .022, 1.1, 1), N)
for t, w, n_ in BG:      # the two ways out to the field through the front rows
    d1 = bd(n_); add("render_white", np.concatenate([side(t, s, [(.5, 0), (d1, 0), (d1, bt(n_) + .75), (.5, 1.15)]) for s in (-w - .16, w)] + [slab(to(t, d1, -w), to(t, d1, w), d1 - .14, d1, 0, bt(n_) + .75, 9)]), N)
endwall(N, BW, 0, *B0, range(21), 0); endwall(N, BE, -.22, *B0, range(21), 0)
SKB = {22: [(13, 0), (4, 1)], 21: [(13, 0), (11, 1)], 20: [(11, 0), (14, .33), (15, .67), (14, 1)], 19: [(13, 0), (6, .5), (12, 1)], 18: [(14, 0), (3, 1)], 17: [(2, 0), (0, .5), (3, 1)], 16: [(3, 0), (11.5, 1)], 15: [(12, 0), (14.5, .5), (12, 1)], 14: [(13, 0), (3, 1)], 13: [(2, 0), (0, .5), (3, 1)], 12: [(3, 0), (11, 1)], 11: [(12, 0), (14, .5), (12, 1)], 10: [(12, 0), (3, 1)]}
FR = {22: 5, 21: 4, 20: 2, 19: 5}; ED = [(n, AI[n + 1] if n + 1 in AI else BE, AI[n] if n in AI else BW) for n in range(22, 9, -1)]


def bcol(t, i):
    for n, a, b in ED:
        if a <= t <= b:
            y, f = zip(*SKB[n]); q = np.floor(np.interp((t - a) / (b - a), f, y) + .5); return "seat_bel_warm" if i >= q else "seat_bel_royal" if i < FR.get(n, 4) else "seat_bel_blue"
    return "seat_bel_warm"


for i in range(21):
    d, y = bd(i + 1), bt(i); m = bd(i) + .4; g = [rng(t, m, .64) for t in AI.values()]
    for t in VB.values():
        if 5 <= i <= 10: g.append(rng(t, m, 1.16))
    g += [rng(t, m, w + .3) for t, w, n_ in BG if i < n_]
    if i >= 16: g.append((MB[0] - .15, MB[1] + .15))
    rowseats(BE + .25, BW - .3, d, y, g, lambda t, i=i: bcol(t, i))

# the back wall: grey panels, one plain board to a half bay, the bays' numbers either side of the columns, open lattice up to the roof
DW = 20.0; HL = sorted(list(AI.values()) + [(a + b) / 2 for _, a, b in ED[1:-1]] + [-32.9, 53.6]); BM = [q for q in HL]
c = [(BE, MB[0]), (MB[1], BW)]; add("conc_grey", np.concatenate([strip(a, b, (bd(21), bt(20)), (DW, bt(20))) for a, b in c]), N)
add("precast", np.concatenate([slab(a, b, DW, DW + .2, bt(20) - .5, 13.05) for a, b in c] + [slab(BE, BW, DW, DW + .2, 0, bt(20) - .5)]), N)
NT_ = Image.new("RGB", (1024, 128), (27, 37, 74)); d_ = ImageDraw.Draw(NT_); f_ = ImageFont.truetype("C:/Windows/Fonts/bahnschrift.ttf", 100); f_.set_variation_by_name("Bold SemiCondensed")
for i in range(14): q = str(10 + i); b = d_.textbbox((0, 0), q, font=f_); d_.text((73 * i + 36.5 - (b[0] + b[2]) / 2, 64 - (b[1] + b[3]) / 2), q, font=f_, fill=(228, 230, 232))
k.paint("bay_numbers", (255, 255, 255), rough=.7, tex=png(NT_))


def plate(n, t, s, y0, y1, d):
    a, b = P(to(t, d, s - .42), d, 0), P(to(t, d, s + .42), d, 0); r = np.cross([0, 1., 0], P(t, d - 1, 0) - P(t, d, 0)); l, q = (a, b) if (b - a) @ r > 0 else (b, a); u0, u1 = (n - 10) * 73 / 1024, ((n - 10) * 73 + 73) / 1024
    add("bay_numbers", quad(l + [0, y0, 0], q + [0, y0, 0], q + [0, y1, 0], l + [0, y1, 0]), N, uv=[[(u0, 1), (u1, 1), (u1, 0)], [(u0, 1), (u1, 0), (u0, 0)]])


bw = []
for a, b in zip(HL[:-1], HL[1:]):
    if b <= MB[0] or a >= MB[1] + 1.5: bw.append(slab(to(a, DW, 1.35 if a in AI.values() else .75), to(b, DW, -1.35 if b in AI.values() else -.75), DW - .07, DW - .02, 10.25, 12.6))
add("board_white", np.concatenate(bw), N)
for n, t in AI.items():
    if MB[0] - .5 < t < MB[1] + 1: continue
    plate(n - 1, t, .75, 10.25, 11.4, DW - .06); plate(n, t, -.75, 10.25, 11.4, DW - .06)
cols, lat, bm = [], [], []
OI = lambda t: float(np.interp(t, [q[0] for q in BIL], [q[1] for q in BIL])); OO = lambda t: float(np.interp(t, [q[0] for q in BOL], [q[1] for q in BOL]))
BIL = sorted(inv(q) for q in air([(-38.2, 70.8), (-31, 77), (-25, 80.6), (-16.5, 85), (-10, 87.7), (0, 89.9), (10, 90.6), (20, 90), (30, 87.9), (39, 84.4), (48, 79), (56.5, 71.5), (64, 63.5), (68.7, 56.5), (70.2, 54.0)], 16.55))
BOL = sorted(inv(q) for q in air([(-51, 85.4), (-39.5, 94.8), (-28.5, 101.3), (-16, 106.2), (-3, 109.4), (10, 110.4), (23.5, 109.4), (36.5, 106.4), (48.5, 101.5), (60, 94.8), (70.5, 86.3), (80, 75.8), (87.6, 63.8)], 15.0))
RE, RW = -35.9, 56.2; TR = ts(RE, RW, 3.0); RT = lambda d, t: 16.5 + (15.2 - 16.5) * (d - OI(t)) / (OO(t) - OI(t))      # the roof's top: 16.5 at the front falling to 15.2
fr_ = np.array([P(t, OI(t), 16.5) for t in TR]); bk_ = np.array([P(t, OO(t), 15.2) for t in TR]); dn = np.array([0, -.28, 0]); N = "boon_roof"
add("roof_white", ruled(fr_, bk_), N); add("sof_green", ruled(fr_ + dn, bk_ + dn), N); add("roof_fascia", np.concatenate([ruled(fr_ + [0, .06, 0], fr_ - [0, .4, 0]), ruled(bk_, bk_ + dn * 1.3)] + [quad(fr_[i] + [0, .06, 0], bk_[i], bk_[i] + dn * 1.3, fr_[i] - [0, .4, 0]) for i in (0, -1)]), N)
for f in np.linspace(.06, .97, 11): q = np.array([lerp(a, b, f) for a, b in zip(fr_, bk_)]) - [0, .38, 0]; lat.append(np.concatenate([beam(a, b, .08, .2) for a, b in zip(q[:-1], q[1:])]))


def taper(t, w, pts):
    """A beam across the stand at t, w wide: (d, top, bottom) along it."""
    return side(t, -w / 2, [(d, a) for d, a, b in pts] + [(d, b) for d, a, b in reversed(pts)], w)


for t in BM:
    f0, b0 = OI(t) + 1.25, OO(t) - .6; tp = lambda d: RT(d, t) - .3; bm.append(taper(t, .34, [(f0, tp(f0), tp(f0) - .28), (DW - .3, tp(DW - .3), tp(DW - .3) - 1.0), (b0, tp(b0), tp(b0) - .45)]))
    y0 = bt(20) if not MB[0] < t < MB[1] else 12.9; cols.append(bar(t, DW - .22, y0, RT(DW, t) - 1.2, .17, 10))
for a, b in zip(sorted(AI.values())[:-1], sorted(AI.values())[1:]):      # the slim front posts, at the middle of each bay, on the row they stand in
    t = (a + b) / 2; i = 15
    if not MB[0] - 1 < t < MB[1] + 1: cols.append(bar(t, bd(i) + .1, bt(i), RT(bd(i), t) - .9, .085, 9))
for a, b in zip(HL[:-1], HL[1:]):
    n = 6; T = np.linspace(a, b, n + 1); hi = [P(t, DW + .1, RT(DW, t) - .62) for t in T]; lo_ = [P(t, DW + .1, 13.1) for t in T]; lat += [beam(hi[i], hi[i + 1], .1, .16) for i in range(n)] + [beam(lo_[i], lo_[i + 1], .1, .16) for i in range(n)] + [tube(lo_[i], hi[i], .04, .04, 5) for i in range(1, n)] + [tube(lo_[i] if (i % 2) ^ (i >= n / 2) else hi[i], hi[i + 1] if (i % 2) ^ (i >= n / 2) else lo_[i + 1], .045, .045, 5) for i in range(n)]
add("steel_sage", np.concatenate(cols + lat + bm), N); fl, sp = [], []
for i, t in enumerate(BM):      # lamps in pairs under the front edge at every second beam, loudspeakers between
    if i % 2 == 0:
        for s in (.35, .95): c_ = P(to(t, 8, s), OI(t) + .55, 15.85); v_ = P(t, OI(t) - 1, 0) - P(t, OI(t), 0); u_ = np.cross([0, 1., 0], v_); fl.append(box(c_, u_ * .26, np.array([0, .12, 0]) - v_ * .22, np.array([0, .08, 0]) + v_ * .04))
    c_ = P(to(t, 8, 1.6), OI(t) + 3.4, 15.35); v_ = P(t, OI(t) - 1, 0) - P(t, OI(t), 0); sp.append(box(c_, np.cross([0, 1., 0], v_) * .3, np.array([0, .3, 0]), v_ * .28))
add("steel_galv", np.concatenate(fl), N); add("board_dark", np.concatenate(sp), N)
N = "boon_stand"

# the media box over the top five rows, the canopy over it and the storey set back above
d0 = bd(16); N = "boon_media"; a, b = MB
add("precast", np.concatenate([slab(a, b, d0 - .1, d0 + .15, bt(15) + .02, 7.98), strip(a, b, (d0, 8.0), (d0 + 1.0, 8.0)), slab(a, b, 24, 24.2, 7.9, 12.3)] + [side(t, s, [(d0 - .1, bt(15)), (DW + .2, bt(15)), (DW + .2, 12.3), (d0 + .5, 12.3), (d0 + .5, 9.4), (d0 - .1, 9.4)], .2) for t, s in ((a, 0), (b, -.2))]), N)
pn = np.linspace(a + .1, b - .1, 10); add("board_white", np.concatenate([slab(to(p, d0, .05), to(q, d0, -.05), d0 - .06, d0 + .02, 8.02, 9.34, 9) for p, q in zip(pn[:-1], pn[1:])]), N); add("slate", slab(a, b, d0 + .03, d0 + .12, 7.98, 9.42), N)
add("glass_dk", strip(a, b, (d0 + .55, 9.4), (d0 + .45, 12.3)), N); add("conc_grey", strip(a, b, (d0, 9.4), (d0 + .6, 9.4)), N); add("steel_sage", np.concatenate([bar(t, d0 + .5, 9.4, 12.3, .04, 6) for t in np.linspace(a, b, 8)]), N); add("room", np.concatenate([strip(a, b, (d0 + .6, 8.0), (24, 8.0)), strip(a, b, (23.9, 8.0), (23.9, 12.3))]), N)
add("precast", slab(a, 8.2, d0 - 1.3, 24.2, 12.3, 12.9), N); u0 = DW + .4; add("win_dark", strip(a, b, (u0, 12.9), (u0, 14.5)), N); add("precast", np.concatenate([slab(t, to(t, u0, w), u0 - .1, u0 + .05, 12.9, 14.9, 9) for t, w in ((a, .8), (0, 1.2), (5.2, 1.6))] + [slab(a, b, u0 - .06, u0 + .05, 12.9, 13.25)]), N)
add("steel_white", np.concatenate([slab(to(t, u0, -.04), to(t, u0, .04), u0 - .08, u0, 13.2, 14.6, 9) for t in np.linspace(a, b, 15)]), N); add("steel_galv", rail(P(ts(a, 8.2, 2.4), d0 - 1.2, 12.9), 1.05, .024, 1.8, 2), N)
k.paint("name_boon", (255, 255, 255), rough=.7, tex=letters("DAVID BOON STAND 2015", 1024, 150, (226, 226, 220), (34, 36, 38))); board("name_boon", 1.2, d0 - 1.28, -3.35, 3.35, 13.0, 13.98, N)

# the white sign frame on the roof: posts, rails, braces, and the ground's own name small across it
N = "boon_sign"; a, b = A3((26.5, 91.5), 16.2), A3((46.0, 83.5), 16.2); fr = []; h = 3.0
for f in np.linspace(0, 1, 21): p = lerp(a, b, f); fr.append(beam(p, p + [0, h, 0], .09, .09))
for y in (.15, h / 2, h): fr.append(beam(a + [0, y, 0], b + [0, y, 0], .09, .09))
v_ = np.cross((b - a) / np.linalg.norm(b - a), [0, 1, 0]); v_ = v_ if v_ @ a > 0 else -v_
for f in np.linspace(0, 1, 8): p = lerp(a, b, f); fr.append(beam(p + [0, h * .9, 0], p + v_ * 2.0 - [0, .25, 0], .07, .07))
add("steel_white", np.concatenate(fr), N); LT = Image.new("RGBA", (1024, 64), (70, 84, 110, 0)); d_ = ImageDraw.Draw(LT); f_ = ImageFont.truetype("C:/Windows/Fonts/bahnschrift.ttf", 58); f_.set_variation_by_name("Bold SemiCondensed")
for i, q in enumerate("BELLERIVE"): d_.text((30 + 115 * i, -2), q, font=f_, fill=(70, 84, 110, 255))
k.paint("name_bellerive", (255, 255, 255), rough=.7, tex=png(LT), cut=True); p, q = lerp(a, b, .18) - v_ * .06, lerp(a, b, .82) - v_ * .06; r = np.cross([0, 1., 0], -v_); p, q = (p, q) if (q - p) @ r > 0 else (q, p)
add("name_bellerive", quad(p + [0, .35, 0], q + [0, .35, 0], q + [0, 1.1, 0], p + [0, 1.1, 0]), N, uv=[[(0, 1), (1, 1), (1, 0)], [(0, 1), (1, 0), (0, 0)]])


# ================================================================== the members' side: the stand with the balcony, the clock pillar and lift, the media centre
N = "boon_stand"      # first the white heads over the David Boon Stand's doorways
for n, t in VB.items(): add("board_white", slab(to(t, 10.9, -.95), to(t, 10.9, .95), 10.86, 10.92, bt(11) - .85, bt(11) - .06, 9), N)
k.clone("precast", "precast_s"); SC["precast_s"] = (1 / 4.5, 1 / 4.8); k.paint("glass_memb", (74, 102, 110), rough=.1, alpha=.5); k.paint("glass_box", (20, 24, 28), rough=.1, alpha=.8)
LB = lambda pts: (lambda t: np.interp(t, [q[0] for q in pts], [q[1] for q in pts]))      # a line round the ground: metres outside the fence at t
bal = LB([(133.53, 3.7), (136.7, 3.84), (138.88, 3.98), (141.18, 3.91), (143.6, 3.86), (145.65, 3.67), (148.48, 3.57), (150.53, 3.28), (151.98, 3.29), (155.53, 3.09), (158.33, 2.86), (159.9, 2.82), (161.03, 2.6), (162.93, 2.5), (165.48, 2.4)])
rfe = LB([(133.05, 4.61), (138.12, 4.87), (143.35, 5.04), (148.45, 4.76), (150.62, 4.51), (154.4, 4.1), (157.38, 3.87), (159.3, 3.74), (161.05, 3.54), (165.65, 3.4)])
mbk = LB([(133.23, 18.73), (137.8, 18.72), (141.05, 18.7), (144.38, 18.72), (148.62, 18.44), (152.88, 17.95), (157.85, 17.53), (160.68, 17.55), (166.3, 17.31)])


def ln(T, f, y, o=0.): T = np.asarray(T, float); return P(T, f(T) + o, y)


def band(t0, t1, f, a, b, step=1.6):
    """The surface between (o, y) a and b, o metres outside the line f."""
    T = ts(t0, t1, step); return ruled(ln(T, f, a[1], a[0]), ln(T, f, b[1], b[0]))


def block(t0, t1, f, o0, o1, y0, y1, step=1.6):
    T = ts(t0, t1, step); o = [ruled(ln(T, f, y1, o0), ln(T, f, y1, o1)), ruled(ln(T, f, y0, o0), ln(T, f, y0, o1)), ruled(ln(T, f, y0, o0), ln(T, f, y1, o0)), ruled(ln(T, f, y0, o1), ln(T, f, y1, o1))]
    return np.concatenate(o + [quad(ln(t, f, y0, o0), ln(t, f, y0, o1), ln(t, f, y1, o1), ln(t, f, y1, o0)) for t in (t0, t1)])


def lineseats(t0, t1, f, o, y, gaps, colour, pitch=.55):
    c = t0; runs = []
    for a, b in sorted(gaps) + [(t1, t1)]:
        if min(a, t1) > c: runs.append((c, min(a, t1)))
        c = max(c, b)
    for a, b in runs:
        m = dsdt((a + b) / 2, float(f((a + b) / 2)) + o); n = int(((b - a) * m - .06) / pitch)
        for j in range(n): t = (a + b) / 2 + (j - (n - 1) / 2) * pitch / m; d = float(f(t)) + o; q = fp(t, d); v = fp(t, d - 1) - q; seat(colour, (q[0], y, q[1]), v)


def fside(t, s, f, pts, th): d = float(f(t)); return side(t, s, [(d + o, y) for o, y in pts], th)
def cuts(t0, t1, gaps):
    c = t0; r = []
    for a, b in sorted(gaps):
        if a > c: r.append((c, a))
        c = max(c, b)
    return r + ([(c, t1)] if t1 > c else [])


def facade(node, mat, a, b, y0, y1, holes, out, glass="win_dark", reveal=.16, fr=.05):
    w, r, g = wall(a, b, y0, y1, holes, reveal, out); add(mat, w, node); add(mat, r, node); add(glass, g, node)
    a, b = np.asarray(a, float), np.asarray(b, float); e = (b - a) / np.linalg.norm(b - a); n = np.array([-e[1], e[0]]); n = n if n @ np.asarray(out) > 0 else -n; V = []; f = lambda s, y: np.array([a[0] + e[0] * s, y, a[1] + e[1] * s]) - .5 * reveal * np.array([n[0], 0, n[1]])
    for s0, s1, h0, h1 in holes: V += [beam(f(s0, h0 + fr / 2), f(s1, h0 + fr / 2), fr, fr), beam(f(s0, h1 - fr / 2), f(s1, h1 - fr / 2), fr, fr), beam(f(s0 + fr / 2, h0), f(s0 + fr / 2, h1), fr, fr), beam(f(s1 - fr / 2, h0), f(s1 - fr / 2, h1), fr, fr)] + [beam(f(s0 + (s1 - s0) * i / m, h0), f(s0 + (s1 - s0) * i / m, h1), fr, fr) for m in [int(round((s1 - s0) / 1.6))] for i in range(1, m)]
    if V: add("steel_white", np.concatenate(V), node)


N = "members"; T0, T1 = 133.4, 165.6; AM = [135.9, 141.0, 146.4, 152.4, 157.9, 163.2]; GO = 4.25; ry = lambda i: 5.75 + .4 * i; ro = lambda i: .25 + .95 * i; g_ = lambda f, o, w: [(t - w / dsdt(t, float(f(t)) + o), t + w / dsdt(t, float(f(t)) + o)) for t in AM]
add("cream", np.concatenate([block(T0, T1, bal, 0, .22, 5.56, 6.55), block(T0, T1, bal, 0, .3, 2.48, 3.4)]), N)
add("steel_white", np.concatenate([block(T0, T1, bal, -.03, .1, 5.5, 5.57), block(T0, T1, bal, -.03, .32, 3.4, 3.46), block(T0, T1, bal, -.03, .1, 2.44, 2.5)]), N)
add("board_white", np.concatenate([block(a, b - .06, bal, -.05, -.005, 5.68, 6.45) for a, b in [(133.8, 134.5), (138.4, 138.95), (138.95, 141.4), (141.4, 143.9)] + [(145.5 + 2.2 * i, 147.7 + 2.2 * i) for i in range(9)]] + [block(a, b - .06, bal, -.05, -.005, 2.6, 3.34) for a, b in ((133.9, 139), (139, 144.1), (144.1, 149.2), (149.2, 154.2), (154.2, 159.5), (159.5, 165.2))]), N)
add("board_dark", block(134.5, 138.4, bal, -.06, -.005, 5.66, 6.47), N)
# the ground storey stands back under the boxes: a dark teal wall with its two ways in
add("precast", np.concatenate([band(T0, T1, bal, (0, 2.48), (2.6, 2.48)), band(T0, T1, bal, (0, 5.56), (5.0, 5.56))]), N)
for a, b in cuts(T0, T1, [(138.4, 139.6), (161.4, 162.6)]): add("teal_wall", band(a, b, bal, (2.6, 0), (2.6, 2.48)), N)
for a, b in ((138.4, 139.6), (161.4, 162.6)): add("teal_wall", np.concatenate([band(a, b, bal, (2.6, 2.1), (2.6, 2.48)), band(a, b, bal, (2.6, 2.1), (4.4, 2.1))] + [quad(ln(t, bal, 0, 2.6), ln(t, bal, 0, 4.4), ln(t, bal, 2.1, 4.4), ln(t, bal, 2.1, 2.6)) for t in (a, b)]), N); add("room", band(a, b, bal, (4.4, 0), (4.4, 2.1)), N)
# the boxes: frameless dark glass, chairs behind it
add("glass_box", band(T0, T1, bal, (.14, 3.44), (.14, 5.54)), N); add("tread", band(T0, T1, bal, (.3, 2.8), (5.0, 2.8)), N); add("room", np.concatenate([band(T0, T1, bal, (5.0, 2.8), (5.0, 5.56)), band(T0, T1, bal, (.3, 2.8), (.3, 3.4))]), N)
add("steel_galv", np.concatenate([bar(t, float(bal(t)) + .16, 3.44, 5.54, .02, 4) for t in np.arange(T0 + 1.9, T1, 1.9)]), N); add("cream", np.concatenate([bar(t, float(bal(t)) + 1.9, 2.8, 5.56, .19, 9) for t in (137.8, 143.1, 148.5, 153.9, 159.4)]), N); lineseats(T0 + .6, T1 - .3, bal, 1.35, 2.8, [], "seat_bel_dark", .8)
# the balcony: four rows, the glass wall behind them, the rows inside it
for i in range(4):
    add("tread", band(T0, T1, bal, (ro(i), ry(i)), (ro(i + 1), ry(i))), N)
    if i: add("riser", band(T0, T1, bal, (ro(i), ry(i - 1)), (ro(i), ry(i))), N)
    lineseats(T0 + .25, T1 - .4, bal, ro(i + 1) - .12, ry(i), g_(bal, ro(i) + .5, .62), "seat_bel_pale")
st = []
for t in AM:
    for i in range(3): d = float(bal(t)) + ro(i + 1); a, b = to(t, d, -.6), to(t, d, .6); st += [slab(a, b, d - .36, d, ry(i), ry(i) + .2, 9)]
    d = float(bal(t)) + GO; a, b = to(t, d, -.6), to(t, d, .6); st += [slab(a, b, d - .16, d + .16, ry(3), ry(3) + .175, 9)]
add("tread", np.concatenate(st), N); iy = lambda i: 7.3 + .35 * i; ino = lambda i: 4.41 + .95 * i
for a, b in cuts(T0, T1, g_(bal, GO, .62)): add("cream", block(a, b, bal, GO - .2, GO + .1, ry(3), 7.32), N)
gl = [band(a, b, bal, (GO, 7.32), (GO, 11.52)) for a, b in cuts(T0, T1, g_(bal, GO, .62))] + [band(a, b, bal, (GO, 9.35), (GO, 11.52)) for a, b in g_(bal, GO, .62)] + [quad(ln(T0, bal, 8.0, GO), ln(T0, bal, 8.7, 9.2), ln(T0, bal, 11.5, 9.2), ln(T0, bal, 11.52, GO))]
add("glass_memb", np.concatenate(gl), N); fr = [bar(t, float(bal(t)) + GO + .03, 7.32, 11.5, .018, 4) for t in np.arange(T0 + 1.8, T1, 1.8)]
for a, b in g_(bal, GO, .62): fr += [bar(t, float(bal(t)) + GO, 6.95, 9.35, .03, 4) for t in (a, b)] + [beam(ln(a, bal, 9.35, GO), ln(b, bal, 9.35, GO), .06, .06)]
for t in AM:
    for s in (-.58, .58): o_ = lambda i: float(bal(t)) + ro(i); fr.append(rail([P(to(t, o_(q), s), o_(q), 5.75 + .4 * max(0, q - .1)) for q in (1.1, 2.1, 3.1, 4.0)], .95, .02, 1.6, 0))
add("steel_galv", np.concatenate(fr), N); add("cream", np.concatenate([bar(t, float(bal(t)) + 8.0, 8.35, 11.5, .15, 9) for t in (139.9, 144.9, 150.0, 155.4, 160.9)]), N)
for i in range(3):
    add("tread", band(T0, T1, bal, (ino(i), iy(i)), (ino(i + 1), iy(i))), N); add("riser", band(T0, T1, bal, (ino(i + 1), iy(i)), (ino(i + 1), iy(i + 1))), N); lineseats(T0 + 1.0, T1 - .8, bal, ino(i + 1) - .12, iy(i), g_(bal, ino(i) + .5, .62), "seat_bel_pale")
st = []
for t in AM:
    for i in range(3): d = float(bal(t)) + ino(i + 1); st.append(slab(to(t, d, -.6), to(t, d, .6), d - .36, d, iy(i), iy(i) + .175, 9))
add("tread", np.concatenate(st), N); add("tread", band(T0, T1, bal, (ino(3), iy(3)), (12.9, iy(3))), N); add("cream", band(T0, T1, bal, (12.9, iy(3)), (12.9, 11.45)), N); add("vom_dark", np.concatenate([block(t, to(t, 16, 1.0), bal, 12.84, 12.9, iy(3), iy(3) + 2.1) for t in (137.2, 143.6, 150.2, 156.9, 162.2)]), N)
add("downlight", np.concatenate([quad(*[ln(to(t, 8, a), bal, 11.42, o + b) for a, b in ((-.1, -.1), (.1, -.1), (.1, .1), (-.1, .1))]) for o, q in ((5.6, 2.6), (8.4, 1.9), (11.2, 2.6)) for t in np.arange(T0 + 1.3, T1, q)]), N)
# its roof: the edge, the soffit falling back to the glass, the plant on top
T = ts(133.05, 165.7, 1.6); F = ln(T, rfe, 12.38); add("roof_fascia", ruled(F, F + [0, .42, 0]), N); add("roof_white", ruled(F + [0, .42, 0], ln(T, mbk, 12.3)), N); add("sof_green", np.concatenate([ruled(F, P(T, np.maximum(bal(T) + GO, 0), 11.52)), ruled(P(T, bal(T) + GO, 11.52), P(T, bal(T) + 12.9, 11.44))]), N)
add("cream", np.concatenate([poly([ln(t, rfe, 12.38), ln(t, rfe, 12.8), ln(t, mbk, 12.3), ln(t, mbk, 11.4), P(t, float(bal(t)) + GO, 11.52)]) for t in (133.05, 165.7)]), N)
add("board_dark", np.concatenate([slab(to(t, 6, s), to(t, 6, s + .3), float(rfe(t)) + 1.1, float(rfe(t)) + 1.4, 11.8, 12.08, 9) for t in (140.0, 145.1, 150.0, 155.1, 160.5) for s in (-.42, .12)]), N)
# end walls: cream precast; low in front, raking up with the rows
rk = lambda o: 6.55 + .4 / .95 * max(0, o)
for t, s, hi in ((T0, -.24, 0), (T1, 0, 1)):
    f_ = [(0, 2.48), (17.5 - (0 if hi else -1.2) - .4, 2.48), (17.5 - (0 if hi else -1.2) - .4, 11.5)] + ([(2.3, 11.95), (2.3, 7.95), (0, 6.55)] if hi else [(9.2, 11.5), (9.2, 8.7), (GO, 8.0 + .1), (0, 6.55)])
    if hi: add("precast", fside(t, s, bal, f_, .24), N); add("precast", fside(t, s, bal, [(2.6, 0), (16.9, 0), (16.9, 2.5), (2.6, 2.5)], .24), N)
    else:      # at the south end the boxes' glass turns the corner; under it the teal wall, behind it the solid pier
        add("precast", np.concatenate([fside(t, s, bal, q, .24) for q in ([(0, 2.48), (2.85, 2.48), (2.85, 3.4), (0, 3.4)], [(2.85, 0), (4.8, 0), (4.8, 5.56), (2.85, 5.56)], [(0, 5.56), (4.8, 5.56), (4.8, 8.3), (GO, 8.1), (0, 6.55)], [(4.8, 0), (18.3, 0), (18.3, 11.5), (9.2, 11.5), (9.2, 8.7), (4.8, 8.3)])]), N)
        add("glass_box", quad(P(to(t, 6, -.1), float(bal(t)) + .14, 3.44), P(to(t, 6, -.1), float(bal(t)) + 2.85, 3.44), P(to(t, 6, -.1), float(bal(t)) + 2.85, 5.54), P(to(t, 6, -.1), float(bal(t)) + .14, 5.54)), N); add("steel_white", np.concatenate([beam(P(to(t, 6, -.14), float(bal(t)) - .02, y), P(to(t, 6, -.14), float(bal(t)) + 2.85, y), .06, .09) for y in (3.43, 5.53)]), N)
    pts = [P(to(t, 6, s + .12), float(bal(t)) + o, (6.57 + .61 * o if hi else rk(o) + .02)) for o in (([0.05, 1.2, 2.3] if hi else [0.05, 1.4, 2.8, 4.2]))]; add("steel_galv", rail(pts, .5, .025, 1.4, 1), N)
add("steel_galv", rail(ln(ts(T0, T1, 1.55), bal, 6.55, .1), .5, .025, 9, 1), N)
# the back: precast, with the windows of the 2022 photo in the first two faces
Bq = [air(q, 6.) for q in np.array([(-55.3, -87.1), (-62, -81.3), (-68.1, -74.5), (-74.0, -67.0), (-78.2, -59.5), (-81.5, -51.6), (-84.1, -43.2)])]; WN = {0: [(1.7, 3.4, 9.3, 11.05), (6.0, 7.8, 9.25, 11.05), (2.5, 3.35, 4.65, 5.55), (5.6, 8.7, 3.35, 5.65)], 1: [(1.6, 3.4, 9.2, 11.0), (5.7, 8.0, 10.1, 11.0), (.25, 4.8, 3.35, 5.65)]}
for i, (a, b) in enumerate(zip(Bq[:-1], Bq[1:])):
    out = np.array([-(b - a)[1], (b - a)[0]]); out = out if out @ (a - FC) > 0 else -out; e = (b - a) / np.linalg.norm(b - a); o_ = out / np.linalg.norm(out)
    facade(N, "precast_s", a, b, 2.7, 12.4, WN.get(i, []), out); k_ = -o_ * 1.5; g0, g1 = {0: (5.6, 9.0), 1: (0, 4.8)}.get(i, (0, 0)); L = np.linalg.norm(b - a)
    for s0, s1 in [(s0, s1) for s0, s1 in ((0, g0), (g1, L)) if s1 - s0 > .1]: add("teal_wall", quad(xyz(a + e * s0 + k_, 0), xyz(a + e * s1 + k_, 0), xyz(a + e * s1 + k_, 2.7), xyz(a + e * s0 + k_, 2.7)), N)
    if g1: add("win_dark", quad(xyz(a + e * g0 - o_ * .3, 0), xyz(a + e * min(g1, L) - o_ * .3, 0), xyz(a + e * min(g1, L) - o_ * .3, 2.7), xyz(a + e * g0 - o_ * .3, 2.7)), N); add("steel_white", np.concatenate([beam(xyz(a + e * s - o_ * .27, 0), xyz(a + e * s - o_ * .27, 2.7), .06, .06) for s in np.linspace(g0 + .05, min(g1, L) - .05, 3)]), N)
    if g1: add("precast_s", np.concatenate([quad(xyz(a + e * s - o_ * .02, 0), xyz(a + e * s + k_, 0), xyz(a + e * s + k_, 2.7), xyz(a + e * s - o_ * .02, 2.7)) for s in ((g0,) if i == 0 else (g1,))]), N)
    add("precast", quad(xyz(a, 2.7), xyz(b, 2.7), xyz(b + k_, 2.7), xyz(a + k_, 2.7)), N); add("cream", tube(xyz(b - o_ * .3, 0), xyz(b - o_ * .3, 2.7), .22, .22, 9), N)
    add("precast_s", np.concatenate([quad(xyz(a, 12.4), xyz(b, 12.4), xyz(b - o_ * .2, 12.4), xyz(a - o_ * .2, 12.4)), quad(xyz(a - o_ * .2, 12.4), xyz(b - o_ * .2, 12.4), xyz(b - o_ * .2, 12.0), xyz(a - o_ * .2, 12.0))]), N)
k.paint("louvre", (40, 43, 47), rough=.6)


def louvres(node, q, y0, y1):
    """A dark louvred screen round roof plant: the four corners in plan."""
    V = []; q = [np.asarray(p, float) for p in q]
    for a, b in zip(q, q[1:] + q[:1]):
        V += [beam(xyz(p, y0), xyz(p, y1), .08, .08) for p in (a, (a + b) / 2)]
        for y in np.arange(y0 + .05, y1 - .1, .2): e = (b - a) / np.linalg.norm(b - a); n = np.array([-e[1], e[0]]) * .05; V += [quad(xyz(a + n, y), xyz(b + n, y), xyz(b - n, y + .21), xyz(a - n, y + .21)), quad(xyz(a - n, y), xyz(b - n, y), xyz(b + n, y + .21), xyz(a + n, y + .21))]
    add("louvre", np.concatenate(V), node)


def unit(node, c, ang, w, l, h, y): a = np.radians(ang); u, v = np.array([np.cos(a), 0, np.sin(a)]), np.array([-np.sin(a), 0, np.cos(a)]); c = xyz(c, y + h / 2); add("plant", box(c, u * w / 2, np.array([0, h / 2, 0]), v * l / 2), node); add("board_dark", np.concatenate([tube(c + v * s * l / 4 + [0, h / 2, 0], c + v * s * l / 4 + [0, h / 2 + .08, 0], w * .26, w * .26, 10, ) for s in (-1, 1)]), node)


pl = lambda q: air(np.array(q, float), 13.5); louvres(N, pl([(-60.3, -81), (-55.1, -85.6), (-51.8, -81.8), (-57.2, -78.7)]), 12.55, 13.55); louvres(N, pl([(-72.0, -67.7), (-66.9, -73.8), (-64.4, -71.6), (-68.7, -64.3)]), 12.55, 13.65); louvres(N, pl([(-60.3, -81), (-66.6, -73.6), (-66.45, -73.5), (-60.15, -80.9)]), 12.55, 13.5)
for c, a_, w, l in [((-58.6, -81.4), 40, 1.3, 1.8), ((-56.4, -80.2), 40, 1.2, 1.6), ((-55.6, -83.3), 40, 1.3, 1.8), ((-54.0, -81.8), 40, 1.2, 1.6), ((-68.9, -70.4), 40, 1.6, 2.2), ((-67.3, -69), 40, 1.6, 2.2), ((-70.4, -68.4), 40, 1.6, 2.0), ((-68.6, -67.1), 40, 1.4, 1.8), ((-62.9, -75.6), 40, 2.2, 2.8), ((-76.8, -54.6), 14, 2.2, 2.6)]: unit(N, pl(c), a_, w, l, 1.15, 12.3)
for a, b in (((-62.0, -74.6), (-60.2, -72.9)), ((-75.6, -54.2), (-73.2, -53.2))): a, b = xyz(pl(a), 13.05), xyz(pl(b), 13.05); e = (b - a) / np.linalg.norm(b - a); r = np.cross([0, 1., 0], e); w = np.linspace(0, np.pi, 9); q = np.array([a + e * 1.2 + (np.sin(w)[i] * .85) * np.array([0, 1., 0]) - e * np.cos(w)[i] * .85 for i in range(9)]); add("louvre", np.concatenate([ruled(q - r * .8, q + r * .8), poly(np.r_[q - r * .8, [q[-1] - r * .8 - [0, .95, 0], q[0] - r * .8 - [0, .95, 0]]]), poly(np.r_[q + r * .8, [q[-1] + r * .8 - [0, .95, 0], q[0] + r * .8 - [0, .95, 0]]]), quad(q[-1] - r * .8, q[-1] + r * .8, q[-1] + r * .8 - [0, .95, 0], q[-1] - r * .8 - [0, .95, 0]), quad(q[0] - r * .8, q[0] + r * .8, q[0] + r * .8 - [0, .95, 0], q[0] - r * .8 - [0, .95, 0])]), N)      # the round ducts
lp = [ln(t, rfe, 12.3, -.35) for t in np.linspace(161.2, 165.5, 9)]; add("steel_galv", np.concatenate([beam(lp[0] + [0, .35, 0], lp[-1] + [0, .35, 0], .08, .08)] + [np.concatenate([tube(p + [0, .35, 0], p, .025, .025, 4)]) for p in lp]), N); add("board_white", np.concatenate([box(p, *(lambda v: (np.cross([0, 1., 0], v) * .22, np.array([0, .13, 0]) + v * .07, v * .09 - np.array([0, .06, 0])))(-np.r_[(p - xyz(FC, p[1]))] / np.linalg.norm(p - xyz(FC, p[1])))) for p in lp]), N)      # the row of lamps at the north end

# ------------------------------------------------------------------ the clock pillar and the lift
N = "clock_block"; lb = [air(q, 12.9) for q in np.array([(-57.2, -90.5), (-50.3, -95.1), (-42.1, -81.0), (-47.76, -77.4)])]; SW_, NW_ = lb[0], lb[1]; NE_, SE_ = lb[2], lb[3]      # NW face: SW_ to NW_; field face: SE_ to NE_
fe = (NE_ - SE_) / np.linalg.norm(NE_ - SE_); fn = np.array([-fe[1], fe[0]]); fn = fn if fn @ (FC - SE_) > 0 else -fn; FL = np.linalg.norm(NE_ - SE_); q3 = lambda s, o, y: xyz(SE_ + fe * s + fn * o, y); H_ = 12.95
pil = [air(q, 13.2) for q in np.array([(-46.3, -79.9), (-44.9, -78.0), (-43.34, -79.13), (-44.9, -80.9)])]; pc = (pil[1] + pil[2]) / 2; pe = (pil[2] - pil[1]) / np.linalg.norm(pil[2] - pil[1]); pn = np.array([-pe[1], pe[0]]); pn = pn if pn @ (FC - pc) > 0 else -pn; PW = 1.08; ps = lambda s, o, y: xyz(pc + pe * s + pn * o, y)


def pbox(s0, s1, o0, o1, y0, y1): return box(ps((s0 + s1) / 2, (o0 + o1) / 2, (y0 + y1) / 2), xyz(pe, 0) * (s1 - s0) / 2, np.array([0, (y1 - y0) / 2, 0]), xyz(pn, 0) * (o1 - o0) / 2)


add("cream", np.concatenate([pbox(-PW, -.2, -.5, 0, 0, 11.05), pbox(.2, PW, -.5, 0, 0, 11.05), pbox(-PW, PW, -.5, 0, 11.05, 13.25), pbox(-PW, PW, -3.2, -.5, 0, 13.25)]), N); add("glass_dk", quad(ps(-.2, -.36, 0), ps(.2, -.36, 0), ps(.2, -.36, 11.05), ps(-.2, -.36, 11.05)), N)
k.paint("clock_face", (206, 212, 208), rough=.6); c = ps(0, 0, 11.95); add("steel_white", np.concatenate([tube(c + xyz(pn, 0) * .0, c + xyz(pn, 0) * .3, .76, .76, 28), disc(c + xyz(pn, 0) * .3, xyz(pn, 0), .76)]), N); add("clock_face", disc(c + xyz(pn, 0) * .312, xyz(pn, 0), .66), N)
hand = lambda c, r, n, L, a, w: beam(c - (r * np.sin(a) + np.array([0, 1., 0]) * np.cos(a)) * L * .2 + n * .02, c + (r * np.sin(a) + np.array([0, 1., 0]) * np.cos(a)) * L + n * .02, w, w * .5)
rr = np.cross([0, 1., 0], xyz(pn, 0)); add("board_dark", np.concatenate([hand(c + xyz(pn, 0) * .33, rr, xyz(pn, 0), .56, np.radians(-62), .05), hand(c + xyz(pn, 0) * .35, rr, xyz(pn, 0), .4, np.radians(-32), .07)]), N); add("steel_white", tube(ps(0, -.6, 13.25), ps(0, -.6, 20.3), .055, .035, 7), N)
# glass either side of the pillar from the ground to 12.3, floors behind it, cream above and at the ends
b0 = .55; add("glass_green", quad(q3(b0, 0, 0), q3(FL - b0, 0, 0), q3(FL - b0, 0, 12.3), q3(b0, 0, 12.3)), N); add("board_white", np.concatenate([box((q3(b0, -1.0, y) + q3(FL - b0, -1.0, y)) / 2, xyz(fe, 0) * (FL / 2 - b0), np.array([0, h, 0]), xyz(fn, 0) * .8) for y, h in ((2.75, .2), (5.6, .2), (8.45, .25), (11.95, .33))]), N)
add("cream", np.concatenate([box((q3(s0, -.25, 0) + q3(s1, -.25, 0)) / 2 + [0, H_ / 2, 0], xyz(fe, 0) * (s1 - s0) / 2, np.array([0, H_ / 2, 0]), xyz(fn, 0) * .3) for s0, s1 in ((-.02, b0), (FL - b0, FL + .02))] + [box((q3(0, -.2, 12.62) + q3(FL, -.2, 12.62)) / 2, xyz(fe, 0) * FL / 2, np.array([0, .33, 0]), xyz(fn, 0) * .22)]), N)
add("steel_galv", np.concatenate([tube(q3(s, .14, 0), q3(s, .14, 12.4), .065, .065, 7) for s in (.12, .32, FL - .32, FL - .12)]), N); add("room", quad(q3(b0, -2.4, 0), q3(FL - b0, -2.4, 0), q3(FL - b0, -2.4, 12.3), q3(b0, -2.4, 12.3)), N)
add("roof_white", poly([xyz(q, 12.95) for q in (SW_ + (SE_ - SW_) * .28, NW_ + (NE_ - NW_) * .28, NE_, SE_)]), N); add("cream", np.concatenate([quad(xyz(a, 0), xyz(b, 0), xyz(b, 12.95), xyz(a, 12.95)) for a, b in ((SE_, SE_ + (SW_ - SE_) * .72), (NE_, NE_ + (NW_ - NE_) * .72))]), N)
bl = [xyz(q, 12.95) for q in (SE_ + (SW_ - SE_) * .4, SE_ - fn * .2, NE_ - fn * .2, NE_ + (NW_ - NE_) * .4)]; add("glass_clear", np.concatenate([quad(a, b, b + [0, .95, 0], a + [0, .95, 0]) for a, b in zip(bl[:-1], bl[1:])]), N); add("steel_galv", rail(np.array(bl), .97, .022, 1.7, 0), N)
sk = lambda q: air(np.array(q, float), 13.2); q = [xyz(sk(p), 13.3) for p in ((-50.2, -84.2), (-48.0, -86.2), (-46.7, -84.4), (-48.8, -82.6))]; add("glass_dk", poly(q), N); add("cream", np.concatenate([quad(a - [0, .35, 0], b - [0, .35, 0], b, a) for a, b in zip(q, q[1:] + q[:1])]), N); unit(N, sk((-49.4, -88.6)), 50, 1.8, 2.2, 1.4, 12.95); unit(N, sk((-52.2, -90.0)), 50, 1.4, 1.8, 1.2, 12.95)
# the glass hall on the street side, floors and a cream wall seen through it
HT = 11.9; SW_ = SW_ + (NW_ - SW_) * .05; bk1, bk2 = SW_ + (SE_ - SW_) * .28, NW_ + (NE_ - NW_) * .28; add("glass_green", np.concatenate([quad(xyz(a, 0), xyz(b, 0), xyz(b, HT), xyz(a, HT)) for a, b in ((SW_, NW_), (SW_, bk1), (NW_, bk2))]), N); add("cream", quad(xyz(bk1, 0), xyz(bk2, 0), xyz(bk2, 12.95), xyz(bk1, 12.95)), N); add("roof_white", poly([xyz(q, HT) for q in (SW_, NW_, bk2, bk1)]), N)
nn = (NW_ - SW_) / np.linalg.norm(NW_ - SW_); no = np.array([-nn[1], nn[0]]); no = no if no @ (SW_ - SE_) > 0 else -no; add("board_white", np.concatenate([box(xyz((SW_ + NW_) / 2 - no * 1.6, y), xyz(nn, 0) * 3.6, np.array([0, .24, 0]), xyz(no, 0) * 1.1) for y in (4.1, 7.6)]), N); add("steel_galv", np.concatenate([tube(xyz(SW_ + (NW_ - SW_) * f - no * .15, 0), xyz(SW_ + (NW_ - SW_) * f - no * .15, HT), .035, .035, 5) for f in (.02, .34, .66, .98)] + [beam(xyz(SW_ - no * .1, y), xyz(NW_ - no * .1, y), .05, .05) for y in (3.2, 6.4, 9.6, HT - .05)]), N)
a, b = SW_ + (SW_ - NW_) / np.linalg.norm(SW_ - NW_) * .1, Bq[0]; add("precast_s", quad(xyz(a, 0), xyz(b, 0), xyz(b, 9.2), xyz(a, 9.2)), N)      # the cream blade wall beside it

# ------------------------------------------------------------------ the clock cage on the street: white square tube, five levels, the clock near the top, the ground's own name down two faces
N = "clock_cage"; cc, ca = np.array([-55.5, -94.5]), np.radians(-34.); cu, cv = np.array([np.cos(ca), np.sin(ca)]), np.array([-np.sin(ca), np.cos(ca)]); S = 1.97; cq = lambda a, b, y: xyz(cc + cu * a + cv * b, y - .65 * (y > 0)); LV = [4.1, 7.75, 11.4, 15.05, 18.7]; V = [beam(cq(a, b, 0), cq(a, b, 18.82), .24, .24) for a in (-S, S) for b in (-S, S)]
for y in LV: V += [beam(cq(-S, b, y), cq(S, b, y), .2, .2) for b in (-S, S)] + [beam(cq(a, -S, y), cq(a, S, y), .2, .2) for a in (-S, S)]
V += [beam(cq(-S, -S, 16.85), cq(S, -S, 16.85), .1, .1), beam(cq(0, -S, 15.05), cq(0, -S, 18.7), .1, .1)]; add("steel_white", np.concatenate(V), N)
n3 = xyz(-cv, 0.); c = cq(0, -S, 16.85); add("steel_white", np.concatenate([tube(c - n3 * .16, c + n3 * .14, 1.47, 1.47, 36), disc(c + n3 * .14, n3, 1.47, 36), disc(c - n3 * .16, n3, 1.47, 36)]), N); add("clock_face", disc(c + n3 * .155, n3, 1.3, 36), N); rr = np.cross([0, 1., 0], n3); add("steel_white", np.concatenate([beam(c - rr * 1.35 + n3 * .17, c + rr * 1.35 + n3 * .17, .1, .06), beam(c - [0, 1.35, 0] + n3 * .17, c + [0, 1.35, 0] + n3 * .17, .1, .06)]), N); add("board_dark", np.concatenate([hand(c + n3 * .2, rr, n3, 1.15, np.radians(-62), .07), hand(c + n3 * .22, rr, n3, .8, np.radians(-32), .1)]), N)
def banner(bg, fg, face, cap, x0, x1, W=1024, H=176):      # one half of the tall panel lying on its side: the name from x0 to x1 of its length, capitals cap of its width high
    f = ImageFont.truetype("C:/Windows/Fonts/bahnschrift.ttf", 200); f.set_variation_by_name(face); b = f.getbbox("NINJA STADIUM"); g = Image.new("L", (b[2] - b[0], b[3] - b[1])); ImageDraw.Draw(g).text((-b[0], -b[1]), "NINJA STADIUM", font=f, fill=255); g = g.resize((int(W * (x1 - x0)), int(H * cap)), 3); im = Image.new("RGB", (W, H), bg); im.paste(fg, (int(W * x0), (H - g.height) // 2), g); return png(im)
k.paint("name_ninja_w", (255, 255, 255), rough=.7, tex=banner((236, 238, 236), (24, 26, 30), "Regular", .34, .1, .87)); k.paint("name_ninja_d", (255, 255, 255), rough=.7, tex=banner((30, 36, 62), (240, 242, 244), "Bold", .5, .09, .89))
for m_, a, b in (("name_ninja_w", .01, S - .13), ("name_ninja_d", -S + .13, -.01)):      # the panel under the clock on the clock's own face, its left half white and its right half navy (Google Earth's 3D picture from the north-west), read from the foot up; its back plain
    n_ = -cv; r = np.cross([0, 1., 0], xyz(n_, 0.)); a, b = cq(a, -S - .17, 0), cq(b, -S - .17, 0); a, b = (a, b) if (b - a) @ r > 0 else (b, a); y0, y1 = 3.6, 14.3; add(m_, quad(a + [0, y0, 0], b + [0, y0, 0], b + [0, y1, 0], a + [0, y1, 0]), N, uv=[[(0, 0), (0, 1), (1, 1)], [(0, 0), (1, 1), (1, 0)]]); q_ = xyz(n_, 0) * .04; add("fence_wt", quad(a + [0, y0, 0] - q_, b + [0, y0, 0] - q_, b + [0, y1, 0] - q_, a + [0, y1, 0] - q_), N)
    add("steel_white", np.concatenate([beam(a + [0, y, 0] - xyz(n_, 0) * .06, b + [0, y, 0] - xyz(n_, 0) * .06, .08, .08) for y in (y0, y1)]), N)
wo = lambda b: 3.42 + .62 * (max(0, -b - S) / 3.0) ** .7 if b < -S else 3.42 + .3 * max(0, (b - S) / 1.4)      # the white wing over the door: flat on top, thinning to its street end
B_ = np.r_[np.linspace(-S - 3.0, -S, 7), np.linspace(-S + .6, S + 1.4, 7)]; tp = lambda s: np.array([cq(s, b, 4.12) for b in B_]); lo = lambda s: np.array([cq(s, b, wo(b)) for b in B_])
add("steel_white", np.concatenate([ruled(tp(-1.95), tp(1.95)), ruled(lo(-1.95), lo(1.95)), ruled(tp(-1.95), lo(-1.95)), ruled(tp(1.95), lo(1.95)), quad(tp(-1.95)[0], tp(1.95)[0], lo(1.95)[0], lo(-1.95)[0]), quad(tp(-1.95)[-1], tp(1.95)[-1], lo(1.95)[-1], lo(-1.95)[-1])]), N)
add("glass_green", np.concatenate([quad(cq(a, b, 0), cq(c_, d_, 0), cq(c_, d_, 3.42), cq(a, b, 3.42)) for a, b, c_, d_ in ((-1.95, -S + .1, 1.95, -S + .1), (-1.95, -S + .1, -1.95, S + 1.2), (1.95, -S + .1, 1.95, S + 1.2))]), N); add("steel_galv", np.concatenate([tube(cq(s, -S + .1, 0), cq(s, -S + .1, 3.42), .03, .03, 5) for s in (-1.9, -.65, .65, 1.9)] + [tube(cq(s, S, 11.0), cq(s, -S - 2.6, 4.1), .018, .018, 4) for s in (-1.9, 1.9)]), N)

# ------------------------------------------------------------------ the media centre and players' rooms: four storeys, each stepped
N = "media_centre"; cbl = LB([(171.7, 1.96), (175.3, 1.86), (178.7, 1.77), (184.35, 1.5), (190.88, 1.5), (192, 1.5)]); cfl = LB([(171.5, 4.35), (172.15, 4.32), (177.43, 3.73), (184.72, 3.73), (190.45, 3.59), (192, 3.6)]); C0, C1 = 171.8, 190.85
ckl = LB([(171.7, 16.9), (172.9, 16.75), (174.5, 16.37), (178.88, 16.48), (182.38, 16.7), (190.72, 16.35), (192, 16.35)]); CD = [172.5, 178.5, 183.3]; cg = lambda o, w: [(t - w / dsdt(t, 3 + o), t + w / dsdt(t, 3 + o)) for t in CD]
add("cream", np.concatenate([block(C0, C1, cbl, 0, .22, 5.58, 7.05), block(C0, C1, cbl, 0, .25, 2.8, 3.55)]), N); add("board_dark", np.concatenate([block(172.0, 190.65, cbl, -.05, -.005, 5.78, 6.88), block(172.0, 190.65, cbl, -.05, -.005, 2.88, 3.48)]), N)
add("glass_box", band(C0, C1, cbl, (.16, 3.55), (.16, 5.58)), N); add("precast", np.concatenate([band(C0, C1, cbl, (0, 2.8), (2.4, 2.8)), band(C0, C1, cbl, (0, 5.58), (4.5, 5.58))]), N); add("room", np.concatenate([band(C0, C1, cbl, (4.5, 3.0), (4.5, 5.58)), band(C0, C1, cbl, (.25, 3.0), (4.5, 3.0))]), N); add("steel_galv", np.concatenate([bar(t, float(cbl(t)) + .18, 3.55, 5.58, .02, 4) for t in np.arange(C0 + 1.7, C1, 1.75)]), N)
dw = [(174.0, 175.0), (180.6, 181.6), (187.0, 188.0)]
for a, b in cuts(C0, C1, dw): add("teal_wall", band(a, b, cbl, (2.4, 0), (2.4, 2.8)), N)
for a, b in dw: add("teal_wall", band(a, b, cbl, (2.4, 2.15), (2.4, 2.8)), N); add("room", np.concatenate([band(a, b, cbl, (3.9, 0), (3.9, 2.15)), band(a, b, cbl, (2.4, 2.15), (3.9, 2.15))] + [quad(ln(t, cbl, 0, 2.4), ln(t, cbl, 0, 3.9), ln(t, cbl, 2.15, 3.9), ln(t, cbl, 2.15, 2.4)) for t in (a, b)]), N)
add("cream", np.concatenate([bar(t, float(cbl(t)) + .9, 0, 2.8, .2, 10) for t in (173.2, 177.6, 182.0, 186.4, 190.2)]), N)
# the players' balcony: two rows of black chairs, a cream upstand, the storey of dark glass, doors with steps down
for i in range(2):
    add("tread", band(C0, C1, cbl, (.22 + 1.05 * i, 6.0 + .4 * i), (.22 + 1.05 * (i + 1) + (.9 if i else 0), 6.0 + .4 * i)), N); lineseats(C0 + .3, C1 - .4, cbl, .22 + 1.05 * (i + 1) - .15, 6.0 + .4 * i, [(172.2, 173.1)] + cg(1, .6)[1:], "seat_bel_dark", .66)
add("riser", band(C0, C1, cbl, (1.27, 6.0), (1.27, 6.4)), N); GC = 3.22
for a, b in cuts(C0, C1, cg(GC, .55)): add("cream", block(a, b, cbl, GC - .1, GC + .12, 6.4, 7.95), N)
add("glass_memb", np.concatenate([band(a, b, cbl, (GC, 7.95), (GC, 11.25)) for a, b in cuts(C0, C1, cg(GC, .55))] + [band(a, b, cbl, (GC, 8.75), (GC, 11.25)) for a, b in cg(GC, .55)]), N); add("tread", band(C0, C1, cbl, (GC, 6.6), (12.5, 6.6)), N); add("room", band(C0, C1, cbl, (12.5, 6.6), (12.5, 11.25)), N)
fr = [bar(t, float(cbl(t)) + GC + .03, 7.95, 11.25, .02, 4) for t in np.arange(C0 + 1.5, C1, 1.55)]
for t, (a, b) in zip(CD, cg(GC, .55)): fr += [bar(q, float(cbl(q)) + GC, 6.4, 8.75, .035, 4) for q in (a, b)] + [rail([P(to(t, 4, s), float(cbl(t)) + o, y) for o, y in ((1.2, 6.0), (1.4, 6.4), (3.1, 6.4))], .95, .02, 1.6, 0) for s in (-.6, .6)]
add("tread", np.concatenate([slab(to(t, 3, -.55), to(t, 3, .55), float(cbl(t)) + .92, float(cbl(t)) + 1.27, 6.0, 6.2, 9) for t in CD]), N); add("cream", np.concatenate([bar(t, float(cbl(t)) + GC + .5, 6.6, 11.25, .17, 9) for t in (175.2, 178.3 - .9, 184.6, 188.0)]), N)
add("steel_galv", np.concatenate(fr + [rail(ln(ts(C0, C1, 1.6), cbl, 7.05, .1), .5, .025, 9, 1)]), N)
# the deck over it: its thin blue edge, rails, the cream wall and the raked green glass leaning out over the deck
DO = 2.12; add("navy", block(C0 - .1, 191.3, cbl, DO - .04, DO + .1, 11.33, 11.7), N); add("conc_grey", band(C0 - .1, 191.3, cbl, (DO + .1, 11.68), (6.4, 11.68)), N); add("sof_green", band(C0 - .1, 191.3, cbl, (DO, 11.34), (12.5, 11.34)), N); add("steel_galv", np.concatenate([rail(ln(ts(C0, 191.2, 1.6), cbl, 11.7, DO + .12), 1.0, .022, 9, 2), rail([ln(191.2, cbl, 11.7, DO + .12), ln(191.2, cbl, 11.7, 4.3)], 1.0, .022, 1.6, 2), rail([ln(C0, cbl, 11.7, DO + .12), ln(C0, cbl, 11.7, 4.3)], 1.0, .022, 1.6, 2)]), N)
E0, E1 = 172.3, 190.3; add("cream", band(E0, E1, cfl, (2.12, 11.68), (2.12, 13.55)), N); add("glass_memb", band(E0, E1, cfl, (2.12, 13.55), (1.06, 16.5)), N); add("cream", band(E0, E1, cfl, (2.12, 13.55), (2.6, 13.55)), N)
add("steel_white", np.concatenate([beam(ln(t, cfl, 13.55, 2.10), ln(t, cfl, 16.5, 1.04), .07, .1) for t in (E0 + .05, 174.3, 176.2, 178.1, 179.5, 181.4, 183.2, 185.0, 186.6, 188.2, E1 - .05)]), N); add("navy", band(E0 + .1, E1 - .1, cfl, (1.31, 15.68), (1.01, 16.52)), N)
add("tread", band(E0, E1, cfl, (2.12, 12.6), (12, 12.6)), N); add("room", band(E0, E1, cfl, (6.0, 12.6), (6.0, 16.4)), N); add("steel_sage", block(E0 + .3, E1 - .3, cfl, 2.3, 3.0, 13.25, 13.33), N)      # the long desk behind the glass
for t, s in ((E0, -.12), (E1, 0)): add("glass_memb", poly([ln(t, cfl, 13.55, 2.12), ln(t, cfl, 16.5, 1.06), ln(t, cfl, 16.5, 2.12)]), N); add("cream", fside(t, s, cfl, [(2.12, 11.7), (12.2, 11.7), (12.2, 16.2), (2.12, 16.5)], .12), N)
RT_ = ts(171.75, 190.65, 1.8); f0, b0 = ln(RT_, cfl, 16.52), ln(RT_, ckl, 16.0); add("roof_white", ruled(f0 + [0, .3, 0], b0 + [0, .3, 0]), N); add("sof_green", ruled(f0, b0), N); add("roof_fascia", np.concatenate([ruled(f0, f0 + [0, .3, 0]), ruled(b0, b0 + [0, .3, 0])] + [quad(f0[i], b0[i], b0[i] + [0, .3, 0], f0[i] + [0, .3, 0]) for i in (0, -1)]), N)
# end walls and the street front
for t, s in ((C0, -.26), (C1, 0)):
    d_ = 14.9; add("precast", fside(t, s, cbl, [(0, 2.8), (2.6, 2.8), (2.6, 0), (5.2, 0), (5.2, 2.6), (7.2, 2.6), (7.2, 0), (9.6, 0), (9.6, 2.6), (12.4, 2.6), (12.4, 0), (d_, 0), (d_, 12.9), (DO + .2, 12.9), (DO + .2, 8.32), (0, 7.05)] if t == C1 else [(0, 2.8), (2.6, 2.8), (2.6, 0), (d_, 0), (d_, 12.9), (DO + .2, 12.9), (DO + .2, 8.32), (0, 7.05)], .26), N)
    add("steel_galv", rail([P(to(t, 3, s + .13), float(cbl(t)) + o, 7.05 + .547 * o) for o in (.05, 1.2, 2.3)], .5, .025, 1.5, 1), N)
add("room", np.concatenate([block(C1 - .9, C1 - .02, cbl, 5.0, 12.6, 0, 2.62)]), N); add("win_dark", block(to(C1, 5, .24), to(C1, 5, .3), cbl, 3.5, 4.4, 9.1, 11.2), N)
Cq = [air(q, 6.) for q in np.array([(-50.0, -94.6), (-44, -93.7 - .9), (-38, -96.9), (-33, -98.9), (-26.5, -100.6), (-20.2, -101.3)])]; Cq[0] = NW_ - no * .3; WC = {0: [(1.2, 2.0, 7.9, 8.8), (4.3, 5.1, 8.0, 8.9), (.8, 4.4, 3.4, 4.4)], 1: [(.7, 1.5, 7.9, 8.8), (2.6, 3.4, 7.9, 8.8), (5.2, 5.9, 3.4, 4.5), (2.4, 3.2, .9, 2.1), (.6, 1.4, .9, 2.1)]}
for i, (a, b) in enumerate(zip(Cq[:-1], Cq[1:])):
    out = np.array([-(b - a)[1], (b - a)[0]]); out = out if out @ (a - FC) > 0 else -out; o_ = out / np.linalg.norm(out); facade(N, "precast_s", a, b, 0, 12.9, WC.get(i, []), out); add("glass_clear", quad(xyz(a - o_ * .15, 12.9), xyz(b - o_ * .15, 12.9), xyz(b - o_ * .15, 13.8), xyz(a - o_ * .15, 13.8)), N); add("steel_galv", rail([xyz(a - o_ * .15, 12.9), xyz(b - o_ * .15, 12.9)], .92, .022, 1.7, 0), N)
    c_, d_ = a - o_ * 2.6, b - o_ * 2.6; d_ = fp(E1, float(cfl(E1)) + 12.3) if i == 4 else d_; facade(N, "cream", c_, d_, 12.7, 15.9, [(1.2, 3.0, 13.2, 15.3), (4.1, 5.6, 13.9, 14.9)] if i < 3 else [(1.6, 3.2, 13.9, 14.9)], out); add("conc_grey", quad(xyz(a, 12.88), xyz(b, 12.88), xyz(d_, 12.88), xyz(c_, 12.88)), N)
# flagpoles, the lamps on the roof's corner, the unit and its duct
pf = []      # they stand on the terrace at the back, just inside its rail
for x in (-44.5, -41.5, -38.6, -31.7, -28.5, -25.3): i = [j for j in range(5) if Cq[j][0] <= x <= Cq[j + 1][0]][0]; q = lerp(Cq[i], Cq[i + 1], (x - Cq[i][0]) / (Cq[i + 1][0] - Cq[i][0])); pf.append(q + (FC - q) / np.linalg.norm(FC - q) * .4)
add("steel_white", np.concatenate([tube(xyz(p, 12.88), xyz(p, 20.1), .055, .03, 6) for p in pf]), N)
lp = [ln(t, cfl, 16.75, -.3) for t in np.linspace(188.0, 190.2, 4)]; add("steel_galv", np.concatenate([beam(lp[0] + [0, .1, 0], lp[-1] + [0, .1, 0], .07, .07)] + [box(p - [0, .1, 0], *(lambda v: (np.cross([0, 1., 0], v) * .2, np.array([0, .14, 0]) + v * .06, v * .1 - np.array([0, .06, 0])))(-(p - xyz(FC, p[1])) / np.linalg.norm(p - xyz(FC, p[1])))) for p in lp]), N)
a, b = air(np.array([-34.4, -97.9]), 16.5), air(np.array([-32.4, -91.6]), 16.5); unit(N, a, 18, 1.6, 1.8, 1.0, 16.2); add("plant", box((xyz(a, 16.55) + xyz(b, 16.55)) / 2, xyz(b - a, 0) / 2, np.array([0, .25, 0]), xyz(np.array([-(b - a)[1], (b - a)[0]]) / np.linalg.norm(b - a), 0) * .45), N)


# ------------------------------------------------------------------ the heights of the members' side, from the two photos of May 2024 and the one of 2009 solved together with their level lines and the fence's top: all of it stands about .3 m lower than first measured
hy = lambda y: np.interp(y, [0, 2.0, 2.5, 7.05, 11.7, 16.82, 22], [0, 2.0, 2.2, 6.73, 11.24, 16.38, 21.56])
for (nd_, _, _), vs in k.new.items():
    if nd_ in ("members", "media_centre", "clock_block"):
        for v in vs: v[0][..., 1] = hy(v[0][..., 1])
for vs in SEATS.values():
    for v in vs:
        if inv((v[3], v[11]))[0] > 132.5 and v[7] > 2.3: v[7] = float(hy(v[7]))


# ================================================================== the north, the hill and what stands round it (state aerial 2023; Clarence v Lauderdale May 2024; 24 April 2022; "Bellerive Oval Hill" and "North East Stand", 2009)
for n_ in ("fence_348", "east_terrace", "northern_stand", "light_towers"): k.drop(n_, "")
unit3 = lambda v: np.asarray(v, float) / np.linalg.norm(v)


def fence_tex():
    """The field face: dark grey fine-holed sheets 2.4 m long, their joints."""
    a = np.full((64, 256, 3), (77, 77, 76), float) + noise(256, 64, 1.6, 1.2)[..., None]; im = Image.fromarray(np.uint8(a.clip(0, 255))); d = ImageDraw.Draw(im); d.line([(0, 0), (0, 64)], fill=(38, 40, 43), width=2); d.line([(2, 0), (2, 64)], fill=(92, 94, 96), width=1); return png(im)


k.paint("fence_dk", (255, 255, 255), rough=.75, tex=fence_tex()); SC["fence_dk"] = (1 / 2.4, 1.)
k.paint("fence_wt", (224, 227, 228), rough=.7); k.paint("green_sheet", (24, 84, 54), rough=.75); k.paint("banner", (34, 104, 146), rough=.8); k.paint("tan_sheet", (201, 176, 134), rough=.75); k.paint("dark_sheet", (62, 60, 56), rough=.85)
# ------------------------------------------------------------------ the fence between the ground and the people, all the way round: closed by a steel gate at the south-east ramp
N = "fence"; RA, RB = -40.2, -35.6; FT = ts(RB, RA + 360, 1.1)
s_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(fp(FT, 0.), axis=0), axis=1))]; lo, hi = P(FT, 0., -.06), P(FT, 0., .98); V, U = [], []
for i in range(len(FT) - 1): V.append(quad(lo[i], lo[i + 1], hi[i + 1], hi[i])); a, b = s_[i] / 2.4, s_[i + 1] / 2.4; U += [[[a, 1], [b, 1], [b, 0]], [[a, 1], [b, 0], [a, 0]]]
add("fence_dk", np.concatenate(V), N, np.array(U, float)); add("fence_wt", ruled(P(FT, .055, -.06), P(FT, .055, .98)), N)
add("steel_white", np.concatenate([ruled(P(FT, a, y), P(FT, b, z)) for a, y, b, z in ((-.02, 1.05, .1, 1.05), (-.02, .97, -.02, 1.05), (.1, .97, .1, 1.05), (-.02, .97, .1, .97))]), N)
TP = np.interp(np.arange(1.2, s_[-1], 2.4), s_, FT); add("steel_galv", np.concatenate([beam(P(t, .1, -.06), P(t, .1, .97), .06, .05) for t in TP]), N)
G = [P(t, .03, 0) for t in np.linspace(RA, RB, 41)]
add("steel_galv", np.concatenate([tube(p + [0, .08, 0], p + [0, 1.0, 0], .011, .011, 3) for p in G] + [pipe([p + [0, y, 0] for p in G[::5]], .024, 5) for y in (.08, 1.02)] + [tube(G[i] - [0, .05, 0], G[i] + [0, 1.12, 0], .045, .045, 6) for i in (0, 20, 40)]), N)

# ------------------------------------------------------------------ the hill's four rows of pale chairs on their concrete strip, its kerb and rail
N = "hill_rows"; EB = [(-102.3, -96.0), (-95.4, -87.5), (-86.8, -79.6), (-78.9, -70.7), (-69.8, -65.7), (-65.0, -57.5), (-56.6, -48.9), (-48.2, -42.1)]
ep = lambda t: np.interp(t, [-102, -86, -75], [.88, .9, .95]); ef = lambda t: np.interp(t, [-102, -86, -75, -67, -58, -49, -42], [.2, .22, .27, .4, .55, 1.32, 1.72]); eo = lambda t: np.interp(t, [-104, -102, -86, -69, -60, -57, -50, -41.5], [4.25, 4.35, 4.7, 4.9, 5.1, 5.4, 6.0, 6.4]); EY = lambda i: .05 + .08 * i; KY = .8
eb = lambda t0, t1, a, b, step=1.5: (lambda T: ruled(P(T, a[0](T), a[1]), P(T, b[0](T), b[1])))(ts(t0, t1, step)); ed = lambda i, o=0.: (lambda t: ef(t) + ep(t) * i + o)
add("conc_grey", eb(-104, -40.6, (lambda t: 0 * t + .06, EY(0)), (ed(0), EY(0))), N)
for i in range(4): add("tread", eb(-104, -40.6, (ed(i), EY(i)), (ed(i + 1), EY(i))), N); add("riser", eb(-104, -40.6, (ed(i), EY(i) - .08), (ed(i), EY(i))), N)
add("riser", eb(-104, -40.6, (ed(4), EY(3)), (ed(4), EY(4))), N); add("conc_grey", eb(-104, -40.6, (ed(4), EY(4)), (eo, EY(4))), N)
PAD = (-70.75, -69.65)
for a, b in ((-103.0, PAD[0]), (PAD[1], -41.3)): add("conc_grey", np.concatenate([eb(a, b, (eo, EY(4)), (eo, KY + .05)), eb(a, b, (eo, KY + .05), (lambda t: eo(t) + .16, KY + .05)), eb(a, b, (lambda t: eo(t) + .16, KY - .1), (lambda t: eo(t) + .16, KY + .05))] + [quad(P(t, eo(t), EY(4)), P(t, eo(t) + .16, EY(4)), P(t, eo(t) + .16, KY + .05), P(t, eo(t), KY + .05)) for t in (a, b)]), N)
for a, b in ((-103.0, PAD[0]), (PAD[1], -41.3)):
    T = ts(a, b, 1.7); q = P(T, eo(T) + .08, KY + .05); add("steel_galv", np.concatenate([pipe(q + [0, .09, 0], .022, 5), pipe(q + [0, .34, 0], .03, 5)] + [tube(x, x + [0, .34, 0], .026, .026, 5) for x in q[::2]] + [tube(q[-1], q[-1] + [0, .34, 0], .026, .026, 5)]), N)
c = float(eo(-70.2)); add("conc_grey", steps(P(-70.2, c - .02, EY(4)), P(-70.2, c + .6, KY), 1.25, 3), N); add("conc_grey", np.concatenate([slab(to(-70.2, c, -.62), to(-70.2, c, .62), c + .58, c + 1.5, KY - .25, KY, 9)]), N)
for a, b in EB:
    for i in range(4):
        d = lambda t: ef(t) + ep(t) * (i + 1) - .16; m = dsdt((a + b) / 2, float(d((a + b) / 2))); n = int(((b - a) * m - .06) / .46)
        for j in range(n):
            t = (a + b) / 2 + (j - (n - 1) / 2) * .46 / m; q = fp(t, d(t)); f = fp(t, d(t) - 1) - q; f = f / np.linalg.norm(f); SEATS.setdefault("seat_bel_white", []).append([f[1] * .93, 0, f[0], q[0], 0, 1, 0, EY(i), -f[0] * .93, 0, f[1], q[1]])

# ------------------------------------------------------------------ the North East Stand: seven rows under a tan roof
N = "north_east_stand"; NO_ = air((16.8, -89.5), 6.95); ne_, nn_ = np.array([.885, .4655]), np.array([-.4655, .885]); nq = lambda s, u, y: xyz(NO_ + ne_ * s + nn_ * u, y); NL = 30.5; AS = [(5.4, 6.6), (14.6, 15.9), (23.2, 24.6)]; UD, YD, UR = 7.3, 1.53, 5.7
nr = lambda s0, s1, a, b: quad(nq(s0, *a), nq(s1, *a), nq(s1, *b), nq(s0, *b))
def nbox(s0, s1, u0, u1, y0, y1): c_ = (nq(s0, u0, y0) + nq(s1, u1, y1)) / 2; return box(c_, xyz(ne_, 0) * (s1 - s0) / 2, np.array([0, (y1 - y0) / 2, 0]), xyz(nn_, 0) * (u1 - u0) / 2)
add("tread", nr(0, NL, (UD, YD), (UR, YD)), N)
for i in range(7):
    u, y = UR - .77 * i, YD + .5 * i; add("tread", nr(0, NL, (u, y), (u - .77, y)), N)
    if i: add("riser", nr(0, NL, (u, y - .5), (u, y)), N)
    for a, b in ((0, 5.4), (6.6, 14.6), (15.9, 23.2), (24.6, NL)):
        n = int((b - a - .3) / .5)
        for j in range(n): q = nq((a + b) / 2 + (j - (n - 1) / 2) * .5, u - .77 + .13, y); seat(R.choice(["seat_bel_cream", "seat_bel_green", "seat_bel_teal"], p=([.80, .15, .05] if i < 3 else [.62, .28, .10])), q, nn_, .92, .85)
    if i:
        for a, b in AS: add("tread", nbox(a + .06, b - .06, u, u + .36, y - .5, y - .25), N)
add("dark_sheet", np.concatenate([nr(0, NL, (.3, -1.6), (.3, 6.9)), nr(0, NL, (.22, -1.6), (.22, 6.9))]), N)
louv = [(10.0, 11.35), (19.5, 20.6)]; a_, b_ = nq(0, UD, 0)[[0, 2]], nq(NL, UD, 0)[[0, 2]]; w, r, g = wall(a_, b_, -.3, YD, [(s0, s1, 1.18, 1.39) for s0, s1 in louv], .1, nn_); add("teal_wall", np.concatenate([w, r]), N); add("board_dark", g, N); add("steel_galv", np.concatenate([nbox(s0, s1, UD - .06, UD - .02, y, y + .02) for s0, s1 in louv for y in (1.23, 1.28, 1.33)]), N); add("conc_grey", nbox(0, NL, UD - .02, UD + .06, YD - .12, YD + .01), N)
for s in (-.12, NL): add("board_white", np.concatenate([poly([nq(s + o, u, y) for u, y in ((.2, 5.85), (6.8, 2.6), (6.8, 1.55), (.2, 1.55))]) for o in (0, .12)] + [quad(nq(s, a[0], a[1]), nq(s, b[0], b[1]), nq(s + .12, b[0], b[1]), nq(s + .12, a[0], a[1])) for a, b in (((.2, 5.85), (6.8, 2.6)), ((6.8, 2.6), (6.8, 1.55)))]), N); add("teal_wall", nbox(s, s + .12, .2, UD, -1.6, 1.6), N)
# the balustrade: upright bars, its posts running down over the wall to round plates; three stairs outside the deck
ST = [(5.4, 6.8, [(5.4, 3.1)]), (14.5, 16.0, [(14.5, 12.4), (16.0, 18.1)]), (23.6, 25.0, [(25.0, 27.2)])]; gaps = [(s0, s1) for s0, s1, _ in ST]; V = []
for a, b in zip([0] + [g_[1] for g_ in gaps], [g_[0] for g_ in gaps] + [NL]):
    V += [pipe([nq(a, UD + .05, YD + h), nq(b, UD + .05, YD + h)], .02, 4) for h in (.1, 1.0)] + [tube(nq(s, UD + .05, YD + .1), nq(s, UD + .05, YD + 1.0), .009, .009, 3) for s in np.arange(a + .12, b - .05, .125)]
    for s in np.linspace(a + .02, b - .02, max(2, int(round((b - a) / 1.63)) + 1)): V += [tube(nq(s, UD + .07, YD - .18), nq(s, UD + .05, YD + 1.02), .024, .024, 5), tube(nq(s, UD + .02, YD - .16), nq(s, UD + .09, YD - .16), .07, .07, 8), disc(nq(s, UD + .09, YD - .16), xyz(nn_, 0), .07, 8)]
for s0, s1, runs in ST:
    add("tread", nbox(s0, s1, UD, UD + 1.3, YD - .12, YD), N); V.append(rail([nq(s0, UD + 1.27, YD), nq(s1, UD + 1.27, YD)], 1.0, .022, .75, 1)); add("steel_galv", np.concatenate([tube(nq(s, UD + 1.2, 0), nq(s, UD + 1.2, YD - .1), .04, .04, 6) for s in (s0 + .06, s1 - .06)]), N)
    ends = [s for s, _ in runs]
    for s in (s0, s1):
        if s not in ends: V.append(rail([nq(s, UD + .05, YD), nq(s, UD + 1.27, YD)], 1.0, .022, 1.3, 1))
    for a, b in runs:
        add("tread", steps(nq(a, UD + .68, YD), nq(b, UD + .68, 0), 1.16, 10), N)
        for o in (.09, 1.27): V += [rail([nq(a, UD + o, YD), nq(b, UD + o, 0)], .95, .022, 1.1, 1)]
add("steel_galv", np.concatenate(V), N)
# the roof
rt = lambda u: 6.78 + .72 * u / 7.0
add("tan_sheet", quad(nq(-.2, 0, rt(0)), nq(NL + .2, 0, rt(0)), nq(NL + .2, 7.0, rt(7)), nq(-.2, 7.0, rt(7))), "north_east_roof"); add("sof_green", quad(nq(-.2, 0, rt(0) - .12), nq(NL + .2, 0, rt(0) - .12), nq(NL + .2, 7.0, rt(7) - .12), nq(-.2, 7.0, rt(7) - .12)), "north_east_roof")
add("cream", np.concatenate([nbox(-.24, NL + .24, 6.96, 7.04, rt(7) - .16, rt(7) + .03), nbox(-.24, NL + .24, 6.9, 6.99, rt(7) - .28, rt(7) - .16)] + [beam(nq(s, 0, rt(0) - .12), nq(s, 7.0, rt(7) - .12), .06, .3) for s in (-.2, NL + .2)] + [nbox(-.2, NL + .2, -.03, .03, rt(0) - .2, rt(0) + .02)]), "north_east_roof")
V = []
for s in (.3, 7.6, 15.1, 22.5, 30.2): V += [beam(nq(s, .45, YD), nq(s, .45, rt(.45) - .14), .12, .16), beam(nq(s, .3, rt(.3) - .3), nq(s, 6.7, rt(6.7) - .22), .1, .3), beam(nq(s, .5, 5.3), nq(s, 2.3, rt(2.3) - .4), .07, .07)]
V += [nbox(.25, 7.8, 6.33, 6.45, rt(6.4) - .4, rt(6.4) - .24), nbox(22.6, 30.2, 6.33, 6.45, rt(6.4) - .4, rt(6.4) - .24)]; add("steel_sage", np.concatenate(V), "north_east_roof"); add("board_dark", nbox(.45, 1.6, 5.2, 5.8, rt(5.5) - 1.0, rt(5.5) - .32), "north_east_roof")
k.paint("name_ne", (255, 255, 255), rough=.7, tex=letters("NORTH EAST STAND", 512, 56, (226, 228, 224), (40, 44, 48), .5)); q = [nq(21.4, 7.06, rt(7) - .2), nq(23.9, 7.06, rt(7) - .2), nq(23.9, 7.06, rt(7) + .1), nq(21.4, 7.06, rt(7) + .1)]; add("name_ne", quad(*q), "north_east_roof", np.array([[[0, 1], [1, 1], [1, 0]], [[0, 1], [1, 0], [0, 0]]], float))

# ------------------------------------------------------------------ the solid green fence along Derwent Street, its row of bent steel spikes
N = "street_fence"; GF = [air(p, 2.) for p in ((-19.4, -101.2), (0, -92.9), (12.2, -87.9), (15.6, -86.4))]; V = [quad(xyz(a, -.3), xyz(b, -.3), xyz(b, 2.65), xyz(a, 2.65)) for a, b in zip(GF[:-1], GF[1:])]; add("green_sheet", np.concatenate(V), N); V = []
for a, b in zip(GF[:-1], GF[1:]):
    L = np.linalg.norm(b - a); e = (b - a) / L; o = np.array([e[1], -e[0]]); V += [pipe([xyz(a, y), xyz(b, y)], .02, 4) for y in (2.65, 2.82)]
    for s in np.arange(.1, L, .2): p = a + e * s; V.append(pipe([xyz(p, 2.5), xyz(p, 2.92), xyz(p + o * .05, 3.03), xyz(p + o * .15, 3.08)], .011, 3))
    for s in np.arange(0, L, 2.4): V.append(tube(xyz(a + e * s + o * .05, -.3), xyz(a + e * s + o * .05, 2.8), .04, .04, 5))
g0, g1 = air((11.0, -85.0), 1.), air((12.3, -87.8), 1.); add("green_sheet", quad(xyz(g0, .05), xyz(g1, .05), xyz(g1, 2.35), xyz(g0, 2.35)), N); V += [tube(xyz(g0, 0), xyz(g0, 2.55), .05, .05, 6), pipe([xyz(g0, 2.35), xyz(g1, 2.35)], .025, 4)]; r0, r1 = air((11.3, -80.2), 1.), air((10.5, -83.0), 1.); V.append(rail([xyz(r0, 0), xyz(r1, 0)], 1.0, .025, 1.4, 1)); add("steel_galv", np.concatenate(V), N)


# ------------------------------------------------------------------ the big screen on the hill and its side frames
def frame(node, a, b, y0, y1, dp, back):
    """An open steel frame dp deep behind the line a..b (x, z), back the way it goes back: legs, rungs, a brace a bay."""
    a, b, back = np.asarray(a, float), np.asarray(b, float), unit3(back); V = []; q = [a, b, b + back * dp, a + back * dp]; n = max(2, int(round((y1 - y0) / 1.8))); Y = np.linspace(y0, y1, n + 1)
    for p in q: V.append(tube(xyz(p, y0), xyz(p, y1), .05, .05, 6))
    for i, y in enumerate(Y):
        V += [tube(xyz(q[j], y), xyz(q[(j + 1) % 4], y), .03, .03, 4) for j in range(4)]
        if i < n: V += [tube(xyz(q[1], y), xyz(q[2], Y[i + 1]), .024, .024, 4), tube(xyz(q[3], y), xyz(q[0], Y[i + 1]), .024, .024, 4)]
    add("steel_white", np.concatenate(V), node)


N = "ne_board"; S0, S1, S2, S3 = [air(p, 9.5) for p in ((81.6, -42.1), (83.6, -38.9), (89.6, -29.2), (91.4, -25.9))]; bk = unit3(np.array([(S2 - S1)[1], -(S2 - S1)[0]])); Y0, Y1 = 6.47, 13.68
def pbox(a, b, o0, o1, y0, y1, bk): a, b = np.asarray(a, float), np.asarray(b, float); h = (b - a) / 2; return box(xyz((a + b) / 2 + bk * (o0 + o1) / 2, (y0 + y1) / 2), xyz(h, 0), np.array([0, (y1 - y0) / 2, 0]), xyz(bk * (o1 - o0) / 2, 0))
e = unit3(S2 - S1); a, b = S1 + e * .16, S2 - e * .16; V, r, g = wall(S1, S2, Y0, Y1, [(.2, np.linalg.norm(S2 - S1) - .2, Y0 + .75, Y1 - .42)], .08, -bk); add("navy", np.concatenate([V, r]), N); sg = g if np.dot(np.cross(g[0, 1] - g[0, 0], g[0, 2] - g[0, 0]), xyz(-bk, 0)) > 0 else g[:, ::-1]
SR = xyz(np.array([-bk[1], bk[0]]), 0)      # to the right for someone facing the board
def face_uv(V, right):
    s = V @ right; y = V[..., 1]; u = (s - s.min()) / np.ptp(s); return np.stack([u, 1 - (y - y.min()) / np.ptp(y)], -1)
add("screen", sg, N, face_uv(sg, SR)); add("navy", np.concatenate([quad(xyz(S1, y), xyz(S2, y), xyz(S2 + bk * .9, y), xyz(S1 + bk * .9, y)) for y in (Y0, Y1)] + [quad(xyz(p, Y0), xyz(p + bk * .9, Y0), xyz(p + bk * .9, Y1), xyz(p, Y1)) for p in (S1, S2)]), N)
k.paint("ribbed", (196, 198, 194), rough=.6, tex=png(RIB)); SC["ribbed"] = (1., 1.); bx = [S1 + bk * .9, S2 + bk * .9, S2 + bk * 3.0, S1 + bk * 3.0]; R0, R1 = 4.8, 12.3; add("ribbed", np.concatenate([quad(xyz(p, R0), xyz(q, R0), xyz(q, R1), xyz(p, R1)) for p, q in ((bx[0], bx[1]), (bx[1], bx[2]), (bx[2], bx[3]), (bx[3], bx[0]))]), N); add("steel_white", np.concatenate([quad(*[xyz(p, R1) for p in bx]), quad(*[xyz(p, R0) for p in bx])] + [pipe([xyz(p, R1 + .03) for p in bx] + [xyz(bx[0], R1 + .03)], .05, 4)]), N)
for s_ in (2.22, 5.32): p = bx[2] - e * s_; add("steel_white", pbox(p - e * .38, p + e * .38, -.02, .05, 11.12, 11.82, bk), N)
p = bx[2] - e * 2.7; add("steel_galv", pbox(p - e * 1.35, p + e * 1.35, 0, .75, 5.4, 7.3, bk), N)
for a, b in ((S0, S1 - e * .12), (S2 + e * .12, S3)):
    d_ = unit3(b - a); bb = unit3(np.array([d_[1], -d_[0]])); frame(N, a, b, Y0 + .05, Y1 + .1, .95, bb); add("banner", pbox(a + d_ * .12, b - d_ * .12, -.06, -.02, Y0 + .15, Y1 - .05, bb), N); add("fence_wt", pbox(a + d_ * .06, b - d_ * .06, .02, .06, Y0 + .1, Y1, bb), N)
d_ = unit3(S3 - S2); bb = unit3(np.array([d_[1], -d_[0]])); c0, c1 = S2 + d_ * .15 + bb * .95, S3 + bb * .95      # the working platforms behind the south frame: a timber rail round the top one
D1, D0 = 11.05, 6.55
for y in (D1, D0): add("steel_galv", pbox(c0, c1, 0, 2.2, y - .08, y, bb), N)
add("steel_white", rail([xyz(p, D0) for p in (c0 + bb * 2.15, c1 + bb * 2.15, c1)], 1.35, .03, 1.1, 2), N); k.paint("timber", (132, 112, 88), rough=.9); add("timber", np.concatenate([beam(xyz(p, D1 + h), xyz(q, D1 + h), .03, .14) for p, q in ((c0 + bb * 2.15, c1 + bb * 2.15), (c1 + bb * 2.15, c1)) for h in (.2, .42, .64, .86, 1.06)]), N); add("steel_white", np.concatenate([tube(xyz(p, 1.2), xyz(p, D1 + 1.4), .05, .05, 6) for p in (c0 + bb * 2.15, c1 + bb * 2.15)] + [tube(xyz(c0 + bb * 2.15, D0), xyz(c1 + bb * 2.15, D1 - .05), .03, .03, 4), tube(xyz(c1, D0), xyz(c1 + bb * 2.15, D1 - .05), .03, .03, 4), tube(xyz(c1, 4.4), xyz(c1 + bb * 2.15, D0 - .1), .03, .03, 4)]), N); add("steel_white", pipe([xyz(p, 8.5) for p in (c0 + bb * 2.15, c1 + bb * 2.15, c1)], .045, 5), N)
d_ = unit3(S1 - S0); bb = unit3(np.array([d_[1], -d_[0]])); ngq = [S0 + bb * 1.0, air((84.25, -43.9), 11.2), air((86.25, -41.0), 11.2), S1 + bb * 1.0]; add("steel_white", np.concatenate([poly([xyz(p, y) for p in ngq]) for y in (11.12, 11.2)] + [quad(xyz(a, 11.12), xyz(b, 11.12), xyz(b, 11.2), xyz(a, 11.2)) for a, b in zip(ngq, ngq[1:] + ngq[:1])] + [rail([xyz(p, 11.2) for p in (ngq[0], ngq[1], ngq[2])], 1.1, .03, 1.2, 2)] + [tube(xyz(p, 1.2), xyz(p, 11.2), .05, .05, 6) for p in (ngq[1], ngq[2])] + [tube(xyz(ngq[1], 6.6), xyz(ngq[2], 11.1), .03, .03, 4)]), N)      # the platform behind the north frame
o_ = [S3 + bb * .1, S3 + d_ * 1.35 + bb * .1, S3 + d_ * 1.35 + bb * .8, S3 + bb * .8]; add("steel_white", np.concatenate([pipe([xyz(p, y) for p in o_], .028, 4, True) for y in (Y1 - 1.0, Y1 + .1)] + [tube(xyz(p, Y1 - 1.0), xyz(p, Y1 + .1), .028, .028, 4) for p in o_] + [tube(xyz(o_[0], Y1 - 1.0), xyz(o_[1], Y1 + .1), .02, .02, 4), tube(xyz(o_[3], Y1 - 1.0), xyz(o_[2], Y1 + .1), .02, .02, 4)]), N)
for s in (.55, 1.55, np.linalg.norm(S2 - S1) - 1.55, np.linalg.norm(S2 - S1) - .55): p = S1 + e * s + bk * .55; add("steel_white", box(xyz(p, 3.0), xyz(e, 0) * .19, np.array([0, 3.6, 0]), xyz(bk, 0) * .19), N)
for s in (1.2, np.linalg.norm(S2 - S1) - 1.2): p = S1 + e * s + bk * 2.7; add("steel_white", box(xyz(p, 2.2), xyz(e, 0) * .15, np.array([0, 2.7, 0]), xyz(bk, 0) * .15), N)

# ------------------------------------------------------------------ the scoreboard at the hill's south end
k.paint("yellow_edge", (200, 190, 70), rough=.6); N = "se_board"; M0, M1, M2, M3 = [air(p, 11.45) for p in ((93.8, 14.2), (95.8, 14.2), (94.3, 29.6), (92.3, 29.5))]; F0, F1, F2, F3 = [air(p, 11.2) for p in ((92.7, 16.7), (93.6, 16.7), (92.5, 26.7), (91.7, 26.7))]; ub = unit3(M1 - M0); B0, B1 = 4.7, 11.45
e = unit3(F3 - F0); V, r, g = wall(F0, F3, B0, 11.2, [(.14, np.linalg.norm(F3 - F0) - .14, B0 + .14, 11.06)], .06, -ub); add("board_dark", np.concatenate([V, r]), N); SR = xyz(np.array([-ub[1], ub[0]]), 0); g = g if np.dot(np.cross(g[0, 1] - g[0, 0], g[0, 2] - g[0, 0]), xyz(-ub, 0)) > 0 else g[:, ::-1]; add("screen", g, N, face_uv(g, SR))
sbx = lambda q, y0, y1, m, top="roof_white": (add(m, np.concatenate([quad(xyz(a, y0), xyz(b, y0), xyz(b, y1), xyz(a, y1)) for a, b in zip(q, q[1:] + q[:1])]), N), add(top, np.concatenate([poly([xyz(p, y) for p in q]) for y in (y0, y1)]), N))
fq = [F0 + ub * .08, F1, F2, F3 + ub * .08]; sbx(fq, B0, 11.2, "board_dark"); k.paint("ribbed_blue", (206, 210, 212), rough=.6, tex=png(RIB)); SC["ribbed_blue"] = (1., 1.); mq = [M0, M1, M2, M3]; sbx(mq, B0 + .02, B1, "ribbed_blue"); add("steel_white", np.concatenate([pipe([xyz(p, B1) for p in mq], .07, 5, True)] + [beam(xyz(M1 + (M2 - M1) * (f + g) + ub * .07, B0 + (0 if s_ else B1 - B0 - .2)), xyz(M1 + (M2 - M1) * (f + g + .235) + ub * .07, B0 + (B1 - B0 - .2 if s_ else 0)), .02, .02) for g in (.0,) for f in (.01, .255, .5, .745) for s_ in (0, 1)]), N)
add("slate", np.concatenate([quad(xyz(a, .0), xyz(b, .0), xyz(b, B0 + .02), xyz(a, B0 + .02)) for a, b in zip(*(lambda q: (q, q[1:] + q[:1]))([M0 + ub * .5 + e * .6, M1 - ub * .15 + e * .6, M2 - ub * .15 - e * .6, M3 + ub * .5 - e * .6]))]), N)
a, b = F0 - e * 2.3 + ub * .05, F0 - e * .12 + ub * .05; frame(N, a, b, B0, 11.35, .8, ub); add("banner", pbox(a + e * .1, b - e * .1, -.06, -.02, B0 + .1, 11.05, ub), N); add("fence_wt", pbox(a + e * .05, b - e * .05, .02, .05, B0 + .1, 11.05, ub), N); add("steel_white", np.concatenate([tube(xyz(p, 0), xyz(p, B0), .07, .07, 6) for p in (a + ub * .4, F0 + ub * .4, F3 + ub * .4)]), N)
h = [air(p, 9.) for p in ((92.4, 30.0), (94.4, 30.0), (94.7, 32.0), (92.5, 32.0))]; add("slate", np.concatenate([poly([xyz(p, y) for p in h]) for y in (B0, B0 + .12)]), N); add("steel_galv", np.concatenate([rail([xyz(p, B0 + .12) for p in (h[0], h[3], h[2], h[1])], 1.05, .025, 1.2, 1)] + [tube(xyz(p, 0), xyz(p, B0), .06, .06, 6) for p in (h[2], h[3])]), N)
for f in (.01, .245, .49, .735, .985): p = M1 + (M2 - M1) * f + ub * .1; add("board_dark", box(xyz(p, (B0 + B1) / 2 - .1), xyz(e, 0) * .09, np.array([0, (B1 - B0) / 2, 0]), xyz(ub, 0) * .1), N); add("yellow_edge", box(xyz(p + e * .115, (B0 + B1) / 2 - .1), xyz(e, 0) * .025, np.array([0, (B1 - B0) / 2, 0]), xyz(ub, 0) * .1), N)

# ------------------------------------------------------------------ the four light towers (September 2022 walk-round photo 09; 24 April 2022)
N = "light_towers"; k.paint("lamp_body", (52, 55, 57), rough=.6)
def tower(foot, az=0., mir=1):
    foot = np.asarray(foot, float); f2 = unit3(FC - foot); ca, sa = np.cos(np.radians(az)), np.sin(np.radians(az)); f2 = np.array([f2[0] * ca - f2[1] * sa, f2[0] * sa + f2[1] * ca]); f = xyz(f2, 0); r = np.array([-f[2], 0, f[0]]); up = np.array([0, 1., 0]); p = lambda y: xyz(foot, y); W, G_, D = [], [], []
    for (y0, r0), (y1, r1) in zip([(-1.2, .86), (.0, .86), (24., .64), (35., .5), (44.9, .43)], [(0., .86), (24., .64), (35., .5), (44.9, .43), (44.9, .43)]):
        if y1 > y0: W.append(tube(p(y0), p(y1), r0, r1, 18))
    W += [tube(p(44.9), p(45.2), .62, .62, 18), disc(p(45.2), up, .62, 18), disc(p(44.9), -up, .62, 18), tube(p(45.2), p(51.6), .37, .33, 14), tube(p(51.6), p(51.95), .33, .18, 14), disc(p(51.95), up, .18, 14), tube(p(23.9), p(24.05), .67, .67, 18)]
    b0, t0 = p(45.23) + f * 2.4, p(54.34) + f * 4.79; L = np.linalg.norm(t0 - b0); v = (t0 - b0) / L; n = np.cross(v, r); n = n if n @ f > 0 else -n; hw = lambda s: (6.98 + 1.26 * s / L) / 2; q = lambda a, s, o=0.: b0 + v * s + r * (a * hw(s)) + n * o
    for a in (-1, 1): W.append(beam(q(a, -.15), q(a, L + .05), .09, .16))
    W += [beam(q(-1, L), q(1, L), .1, .1), beam(q(-1, 0), q(1, 0), .1, .14)]
    for a in (-.03 * mir, .2 * mir): D.append(beam(q(a, 0, -.1), q(a, L, -.1), .07, .2))
    nr_ = 13; S_ = [.5 + (L - .85) / (nr_ - 1) * i for i in range(nr_)]; X = [-.88, -.62, -.38, -.12, .09, .35, .61, .86]
    for i, s in enumerate(S_):
        G_.append(beam(q(-1, s + .3, -.12), q(1, s + .3, -.12), .05, .07))
        for j, x in enumerate(X):
            x = x * mir
            if (i < 2 and x > .5) or (i == 0 and x < -.8): continue
            c_ = q(x, s, .02); w_ = unit3(n - up * .45); D += [tube(c_ - w_ * .34, c_ - w_ * .1, .17, .27, 8), tube(c_ - w_ * .1, c_ + w_ * .06, .27, .28, 8), disc(c_ - w_ * .34, -w_, .17, 8)]; LAMP.append(disc(c_ + w_ * .045, w_, .235, 8))
    for i, s in enumerate(np.linspace(0, L - 1.1, 7)):      # the walkways behind the lamps, level, their rails
        wd = 1.05 if i == 0 else .55; a, b = q(-1, s), q(1, s); bk_ = -f * wd; G_ += [box((a + b) / 2 + bk_ / 2, (b - a) / 2, up * .035, bk_ / 2)]
        for h in (.5, 1.0): G_.append(pipe([a, a + bk_, b + bk_, b] if h == 1.0 else [a + bk_, b + bk_], .02, 4) + up * h)
        G_ += [tube(a + (b - a) * z + bk_, a + (b - a) * z + bk_ + up * 1.0, .018, .018, 4) for z in np.linspace(0, 1, 6)]
    for x, s in ((.62, 6.7), (-.55, 5.1), (.5, 3.4)):      # hooped ladders between them
        c_ = q(x, s) - f * .62; G_ += [tube(c_ + r * o, c_ + r * o + up * 2.6, .02, .02, 4) for o in (-.2, .2)] + [tube(c_ - r * .2 + up * h, c_ + r * .2 + up * h, .012, .012, 3) for h in np.arange(.25, 2.6, .3)]
        for h in (1.5, 2.05, 2.6): A_ = np.linspace(0, np.pi, 7); G_.append(pipe([c_ + up * h + r * .33 * np.cos(z) - f * .6 * np.sin(z) for z in A_], .014, 3))
        G_ += [tube(c_ + up * 1.5 + r * .33 * np.cos(z) - f * .6 * np.sin(z), c_ + up * 2.6 + r * .33 * np.cos(z) - f * .6 * np.sin(z), .012, .012, 3) for z in (.5, 1.57, 2.64)]
    for y in (45.6, 48.6, 51.3): s = (y - 45.23) / v[1]; G_ += [beam(p(y) + r * o, q(0, s) + r * o * 2.2, .1, .14) for o in (-.25, .25)]
    G_.append(box(q(-.24, 3.6) - f * .75 + up * .55, r * .55, up * .5, f * .16)); add("tower", np.concatenate(W), N); add("steel_galv", np.concatenate(G_), N); add("lamp_body", np.concatenate(D), N)


LAMP = []
for q_ in ((-96.1, -45.1), (-57.6, 89.2), (43.4, -65.5), (89.4, 54.8)): tower(q_, {-96.1: -1.8, -57.6: 2.7}.get(q_[0], 0.), -1 if q_[0] < -90 else 1)
add("lamp_face", np.concatenate(LAMP), N)


# ================================================================== the land inside the boundary and what stands on it (state aerial 2023 for every line; the September 2022 walk-round 01, 04, 07, 08, 09; the land's own heights from terrain.bin)
import shapely, struct
from shapely.geometry import Polygon, LineString, Point, MultiLineString
from shapely.ops import unary_union, polygonize
for n_ in ("apron", "forecourt", "nets_ground", "practice_nets", "court_fence", "indoor_centre"): k.drop(n_, "")
_b = open(TERRAIN, "rb").read(); _h = np.frombuffer(_b[:32], "<f4"); _f, _c = int(_h[2]), int(_h[5]); _F = np.frombuffer(_b[32:32 + 2 * _f * _f], "<i2").reshape(_f, _f) / 100.; _C = np.frombuffer(_b[32 + 2 * _f * _f:], "<i2").reshape(_c, _c) / 100.


def land(x, z):
    """The real land's height at (x, z), the same reading as GroundTerrain's."""
    e = np.asarray(x, float) - .31; n = -(np.asarray(z, float) + .64)
    def s(g, half, st):
        m = len(g); px = np.clip((e + half) / st, 0, m - 1.001); py = np.clip((n + half) / st, 0, m - 1.001); i = px.astype(int); j = py.astype(int); a, b = px - i, py - j; return g[j, i] * (1 - a) * (1 - b) + g[j, i + 1] * a * (1 - b) + g[j + 1, i] * (1 - a) * b + g[j + 1, i + 1] * a * b
    return -.02 + np.where(np.maximum(abs(e), abs(n)) < _h[0] - _h[1], s(_F, _h[0], _h[1]), s(_C, _h[3], _h[4]))


GP = lambda pts, h=0.: Polygon(air(np.array(pts, float), h)).buffer(0)
def ringp(t0, t1, d0, d1): T = ts(t0, t1, 1.5); d0, d1 = (np.broadcast_to(np.asarray(d(T) if callable(d) else d, float), T.shape) for d in (d0, d1)); return Polygon(np.r_[fp(T, d0), fp(T, d1)[::-1]]).buffer(0)
sstep = lambda x: (lambda q: q * q * (3 - 2 * q))(np.clip(x, 0, 1))
# ---- the club building's own frame: u metres along its south face from the south-west corner, v across to the north (2022 walk-round photo 07, its camera solved on the glass box's corners; the ceiling lights fall on a true grid)
CO, CE, CN = np.array([-138.33, 37.68]), np.array([.91037, .4138]), np.array([.4138, -.91037]); cq = lambda u, v, y: xyz(CO + CE * u + CN * v, y); cp = lambda u, v: CO + CE * u + CN * v; CLUB = [(0, 0), (43.5, 0), (43.6, 14.1), (36.8, 17.9), (0, 17.1)]
FOOT = [(-2.0, 11.2), (-1.6, 7.0), (-1.2, 5.0), (-1.0, 2.6), (-.8, .5), (-.2, -1.4), (2.0, -3.2), (3.3, -3.9), (4.6, -4.6)]; EDGE = [(1.9, 9.6), (1.9, 7.4), (2.4, 5.1), (2.75, 3.3), (2.9, 1.3), (3.3, .2), (4.6, -1.5), (5.6, -2.3), (6.6, -3.0)]; HEAD = [(4.2, 9.0), (4.25, 7.2), (4.7, 5.0), (5.05, 3.2), (5.3, 1.5), (5.8, .4), (6.8, -.9), (7.5, -1.6), (8.2, -2.2)]
# ---- the boundary (aerial)
WALK = [(-94.7, 66.3), (-89.7, 72), (-81.1, 81.3), (-74, 86.3), (-66.5, 90.9)]; YARD = [(-65, 91.3), (-59.7, 94.5), (-54.7, 97.4), (-49, 99.1), (-39.7, 101.3), (-30, 104.1)]; BED = [(93.6, 43.9), (95.4, 47.9), (96, 53.6), (95, 57.9), (92.1, 61.1), (89.3, 62.1), (86.1, 61.4)]
clubp = Polygon([cp(*q) for q in CLUB]); stairp = Polygon([cp(*q) for q in FOOT] + [cp(*q) for q in HEAD[::-1]]).buffer(0)
flo = Polygon([cp(*q) for q in [*HEAD, (12, -2.2), (19.3, -.1), (43.5, 0), (43.6, 14.1), (36.8, 17.9), (3.4, 16.95), (3.4, 14.2), (4.2, 11)]]).buffer(0)
north = GP([(-107, -45.5), (-99.5, -43), (-92, -50), (-89, -62), (-92, -70), (-86, -77.9), (-92, -80), (-97, -83), (-89, -103), (-80.5, -115.2), (-73.3, -111.2), (-72.6, -109.5), (-62.4, -115.6), (-60, -115.6), (-50, -113.4), (-45, -112.8), (-36, -110.6), (-29.3, -105.2), (-19.4, -101.5), (0, -93.2), (15.6, -87), (0, 0), (-60, -20)])
nqb = Polygon([nq(s, u, 0)[[0, 2]] for s, u in ((-.3, -.1), (NL + .3, -.1), (NL + .3, 14), (-.3, 14))])
east = GP([(43, -76), (45, -76), (57, -69.5), (80, -60), (91, -54.8), (96, -52.5), (103, -49), (104, -40), (104.3, -30), (104.3, -20), (103, -10), (100.7, 0), (99.9, 9), (98.6, 22.9), (97.2, 33.6), (94.9, 40.7), *BED, (85.4, 61.2), (82, 64.5), (58, 56), (40, 40), (20, -40)])
swest = GP([*WALK, *YARD, (-20, 99.8), (0, 0), (-60, 0), (-88, 30), (-93.5, 43), (-95.6, 58.6)])
west = GP([(-107, -45.5), (-130.3, 8.5), (-134, 20), (-131.3, 24.4), (-104, 35), (-92, 41), (-60, 0), (-60, -30), (-99.5, -43)])
stands = unary_union([ringp(-34.4, 57, 0, 20.2), ringp(52, 133, 0, 31.8), ringp(126, 191, 0, 22.4)])
field = ringp(-180, 180, -60, .02); SITE = unary_union([north, nqb, east, swest, west, stands, flo, stairp.buffer(.02)]).difference(field).buffer(0)
if SITE.geom_type != "Polygon": SITE = max(SITE.geoms, key=lambda g: g.area)
SITE = Polygon(SITE.exterior, [h for h in SITE.interiors if Polygon(h).area > 500])
# ---- the level floor the stands, the forecourt and the walks stand on, and how the ground leaves it
fore = GP([(-104.5, -10), (-100, -2), (-90, 20), (-93.5, 43), (-98, 38.8), (-116, 30.4), (-119.5, 27.6), (-117.5, 20), (-115, 14.7)])
sw_walk = GP([*WALK, (-64.9, 90.2), (-60, 84), (-85, 40), (-92.6, 44), (-95.4, 58.4)]); yard = GP([(-64.9, 90.2), *YARD, (-20, 99.8), (-35, 80), (-60, 80)])
CORE = unary_union([stands, fore, sw_walk, yard, flo.buffer(.3), nqb, ringp(-191 + 22, -119, 0, 9.5), GP([(0, -84), (12, -80), (16, -87.5), (11, -86)])])
HT = np.linspace(-119, -35.6, 200); HO = np.array([-float(land(*fp(t, 0.))) for t in HT])      # how far the land beside the fence lies under the ground's own level, along the hill


def lev(x, z):
    """The finished ground outside the level floor: level with it at its edge, then down (or up) to the real land."""
    x, z = np.asarray(x, float), np.asarray(z, float); P_ = shapely.points(x, z); dc = shapely.distance(P_, CORE); L = land(x, z)
    c = shapely.get_coordinates(shapely.line_interpolate_point(CORE.exterior if CORE.geom_type == "Polygon" else CORE.boundary, shapely.line_locate_point(CORE.exterior if CORE.geom_type == "Polygon" else CORE.boundary, P_))).reshape(*x.shape, 2)
    a = np.where(dc < .01, 0., L - land(c[..., 0], c[..., 1]) * (1 - sstep(dc / 20.)))
    q = np.stack([x, z], -1) - FC; pu, pw = q @ FU, q @ FW; t = np.degrees(np.arctan2(pw / FB, pu / FA)); T0 = np.linspace(-180, 180, 2881); f = fp(T0); from_ = cKDTree(f).query(np.stack([x, z], -1))[1]; t = T0[from_]; d = np.hypot(*(np.moveaxis(np.stack([x, z], -1) - f[from_], -1, 0)))
    b = L + np.interp(t, HT, HO) * (1 - sstep((d - 18) / 14)); w = sstep((t + 122) / 10) * sstep((-35.0 - t) / 3); return a * (1 - w) + b * w


# the round bed at the south-east light tower and the walk up to it: held up by the block wall, not the smoothed land (September 2022 walk-round photo 09)
lev0 = lev; MND = GP([*BED[::-1], (95.6, 38.0), (92.4, 37.0), (90, 44), (86, 50), (84.5, 54), (83, 58), (85.4, 61)]); RIM = np.array([(85.6, 60.3, 2.15), (89.5, 61, 1.85), (92, 60.6, 1.7), (94.8, 57.7, 1.5), (96, 53, 1.35), (95.6, 48.1, 1.08), (94.2, 43.5, .95), (95, 39.4, .95), (83, 57, 2.0), (88, 48, 1.7)]); RIMK = np.linalg.lstsq(np.c_[RIM[:, :2], np.ones(len(RIM))], RIM[:, 2], rcond=None)[0]
def lev(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float); y = lev0(x, z); w = 1 - sstep(shapely.distance(shapely.points(x, z), MND) / 3.5); y = y + w * np.maximum(np.minimum(x * RIMK[0] + z * RIMK[1] + RIMK[2], 2.15) - y, 0)
    T0 = np.linspace(-46, -30, 641); f = fp(T0); q = np.stack([x, z], -1); i = cKDTree(f).query(q)[1]; t = T0[i]; d = np.hypot(*np.moveaxis(q - f[i], -1, 0)); on = (t > -45.9) & (t < -30.1); return y + on * (1 - sstep((-39.5 - t) / 3)) * np.maximum(2.05 * np.clip((d - 6.6) / 15, 0, 1) - y, 0)


from scipy.spatial import cKDTree
def hill(x, z):
    """The grass bank: the land itself, met by the kerb behind the four rows."""
    y = lev(x, z); q = np.stack([x, z], -1); T0 = np.linspace(-104.5, -40, 700); dd = cKDTree(fp(T0, eo(T0))).query(q)[0]; return np.maximum(y, KY - .02 - .25 * dd) * (dd < 3) + y * (dd >= 3)


GRASS = [(58.1, -43.5), (59.2, -45), (64, -47.1), (70, -43.2), (76.7, -39.6), (83.8, -36.3), (86, -34), (91.7, -26.3), (92.7, -23.3), (93.3, -20), (90.4, -11.7), (89.2, .8), (91.2, 10), (90.7, 20), (90, 28.6), (85.4, 45), (84.3, 52.9), (82.5, 54)]
strip_out = [tuple(p) for p in fp(ts(-41.2, -104, 1.5), eo(ts(-41.2, -104, 1.5)) + .15)]; hillp = Polygon(np.r_[air(np.array(GRASS), 1.5), np.array(strip_out)]).buffer(0)
flat = lambda y: (lambda x, z: np.full(np.shape(x), float(y))); real = lambda o=0.: (lambda x, z: land(x, z) + o)
CARP = Polygon([*air(np.array([(-134, 20)], float), -3.2), *air(np.array([(-130.3, 8.8), (-115, 14.7)], float), -1.3), *air(np.array([(-115, 14.7), (-117.5, 20), (-119.5, 27.6)], float), 0.), cp(9.2, 17.1), cp(-1.5, 17.1)]).buffer(0); PITCH = GP([(-107, -45.5), (-100.5, -41.3), (-101.5, -37), (-103.5, -22), (-104.5, -10), (-115, 14.7), (-130.3, 8.8), (-114.5, -26)], -1.3); TURF = GP([(-117.8, -14.5), (-108.4, -8.4), (-107.4, -5.2), (-115, 14.7), (-130.3, 8.8), (-120.5, -12.5)], -1.3)
def carh(x, z): f = np.clip((np.asarray(x) + 132) / 10, 0, 1); return land(x, z) * (1 - f) + -3.25 * f
PATHS = dict(asphalt=[GP([(-73.5, -111.2), (-62.4, -115.7), (-50, -113.5), (-45, -112.9), (-46, -106), (-52, -103), (-60, -112.5), (-71.2, -108.7), (-80.5, -115.2)]), ringp(-122, -103.6, 0, 4.6), GP([(44, -69), (46, -63), (47.5, -58.8), (55.8, -57), (58.3, -53.3), (64, -49.6), (68.3, -45.6), (74.6, -43), (81.9, -39.2), (84.4, -36), (76.7, -39.6), (70, -43.2), (64, -47.1), (59.2, -45), (57, -44), (42, -58), (36, -64)]), GP([(-104, -39), (-88, -45), (-80, -57), (-92, -70), (-86, -77.9), (-82, -73.5), (-80, -70), (-93, -47)]),
                      GP([(83, -41), (92.5, -26), (93.3, -20), (90.4, -11.7), (94.6, -9.2), (95.5, -23.6), (94.6, -30.5), (91.6, -33), (84.5, -43)]), GP([(89.2, .8), (91.2, 10), (90.7, 20), (90, 28.6), (85.4, 45), (84.3, 52.9), (82.5, 54), (86.8, 58.2), (89, 52), (91, 46), (93.6, 43.9), (94.3, 40.7), (96.8, 33.6), (98.2, 22.9), (99.3, 9.3), (100.5, 2), (94.5, .8)]), yard],
             conc_pale=[GP([(90.4, -11.7), (94.6, -9.2), (93.75, .8), (89.2, .8)]), GP([(51.8, -52.9), (55, -55), (60.2, -48.8), (57.1, -45.4)]), GP([(71, 47.9), (82.5, 54.3), (84.2, 52.9), (76.4, 49), (72.6, 46.4), (69.5, 44.8), (66, 48.5)]), GP([(76.4, 54.3), (86.8, 58.2), (85.7, 61.1), (76, 57)]), ringp(-40.6, -34.6, 0, 6.6)], beige=[fore, sw_walk],
             pave_brown=[GP([(-73.6, -90.7), (-85, -77.9), (-87.9, -72.1), (-80, -60), (-60, -76), (-50, -88), (-25, -98), (-29, -105), (-36, -107), (-52, -104), (-60, -112.5), (-71.2, -108.7)])])
BEDS = [GP([(-88.2, -90.7), (-78.6, -93.6), (-74.3, -89.3), (-81.4, -81.4), (-85.7, -81.4), (-92, -80), (-97, -83), (-93, -93)]), GP([(0, -92.5), (11.5, -87.7), (10.4, -83.5), (0, -86.6), (-17, -91), (-18, -99)])]
RED = GP([(91.25, 32.5), (94.6, 31.25), (88.75, 44.6), (87.1, 44.2)]); SCRUB = GP([(47.5, -58.8), (55.8, -57), (58.3, -53.3), (64, -49.6), (68.3, -45), (74.2, -43.3), (81.7, -39.6), (84, -42), (92, -33.5), (95.5, -31), (96.5, -23), (96, -10), (95, .5), (101, 1), (103, -10), (104.3, -20), (104.3, -30), (104, -40), (103, -49), (96, -52.5), (91, -54.8), (80, -60), (57, -69.5), (47, -75)])
k.paint("asphalt", (92, 93, 96), rough=.95, tex=png(Image.fromarray(np.uint8((np.full((256, 256, 3), 232.) + noise(256, 256, 9, 1.)[..., None] + noise(256, 256, 6, 18)[..., None]).clip(0, 255))))); SC["asphalt"] = (.25, .25)
def tinted(name, col, amp=7, scale=.25, blur=1.2): k.paint(name, (255, 255, 255), rough=.95, tex=png(Image.fromarray(np.uint8((np.array(col, float) + noise(256, 256, amp, blur)[..., None] + noise(256, 256, amp * .7, 22)[..., None]).clip(0, 255))))); SC[name] = (scale, scale)
tinted("beige", (186, 175, 156), 4); tinted("conc_pale", (190, 184, 172), 4); tinted("pave_brown", (138, 126, 118), 6); tinted("mulch", (94, 82, 66), 7, .13, 2.2); tinted("grass_bank", (50, 60, 18), 5, .19, 1.1); tinted("scrub", (74, 80, 48), 12, .2); tinted("turf_dark", (74, 72, 54), 7, .2)
REGS = [("land_paths", "asphalt", SITE, lev), ("land_beds", "scrub", north.difference(stands), lev), ("land_beds", "mulch", SCRUB, lev), ("land_paths", "pave_brown", PATHS["pave_brown"][0], lev), *[("land_beds", "grass_bank", b, lev) for b in BEDS], *[("land_paths", "asphalt", a, lev) for a in PATHS["asphalt"]], ("land_hill", "grass_bank", hillp, hill),
        *[("land_paths", "conc_pale", a, lev) for a in PATHS["conc_pale"]], ("land_beds", "scrub", GP([(86.25, 45), (88.75, 44.6), (89, 47.5), (85.8, 50.8)]), lev), ("land_beds", "mulch", RED, lev), ("land_beds", "grass_bank", GP([*BED, (85.5, 58.5), (88, 57), (90, 47)]), lev), *[("land_paths", "beige", a, lev) for a in PATHS["beige"]],
        ("apron", "apron", stands, flat(0)), ("apron", "asphalt", nqb.union(ringp(-191 + 22, -119, 0, 9.5)).difference(ringp(-191, -171, 0, 30)), flat(0)), ("land_pitch", "grass_bank", PITCH, real(.03)), ("land_pitch", "turf_dark", TURF, real(.03)), ("land_paths", "asphalt", CARP, carh), ("apron", "beige", flo, flat(0)), (None, None, stairp, None), (None, None, ringp(-103.9, -40.7, .02, lambda t: eo(t) + .1), None)]


def drape(regs, site, step=3.5):
    """The regions as one surface, later ones on top, every corner shared so nothing gaps."""
    left = None; pc = []
    for n_, m_, g, f in reversed(regs):
        g = g.intersection(site); p = g if left is None else g.difference(left); left = g if left is None else left.union(g)
        for q in shapely.get_parts(p):
            if q.geom_type == "Polygon" and q.area > .02: pc.append((n_, m_, q, f))
    x0, z0, x1, z1 = site.bounds; hz = unary_union([p[2] for p in pc if p[0] and p[3] is not None and p[3].__name__ != "<lambda>" or p[0] == "land_pitch"]); G_ = MultiLineString([[(x, z0), (x, z1)] for x in np.arange(x0 + .37, x1, step)] + [[(x0, z), (x1, z)] for z in np.arange(z0 + .41, z1, step)]).intersection(hz)
    lines = shapely.union_all([shapely.segmentize(p[2].boundary, 1.6) for p in pc] + [G_], grid_size=.01); cells = [c for c in polygonize(lines)]; tr = shapely.STRtree([p[2] for p in pc]); o = {}
    for c in cells:
        r = c.representative_point(); h = tr.query(r, predicate="within")
        if not len(h): continue
        n_, m_, _, f = pc[int(h[0])]
        if n_ is None: continue
        T = [np.array(q.exterior.coords)[:3] for q in shapely.get_parts(shapely.constrained_delaunay_triangles(c)) if q.area > 1e-5]
        if T: o.setdefault((n_, m_, id(f)), (f, []))[1].extend(T)
    for (n_, m_, _), (f, T) in o.items():
        T = np.array(T); e1, e2 = T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]; a = e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]; T[a > 0] = T[a > 0][:, ::-1]; x, z = T[..., 0], T[..., 1]; V = np.stack([x, f(x, z), z], -1); e_ = .8; nx, nz = (f(x + e_, z) - f(x - e_, z)) / (2 * e_), (f(x, z + e_) - f(x, z - e_)) / (2 * e_); g = np.hypot(nx, nz) > 1.2; nx[g] = 0; nz[g] = 0
        Nn = np.stack([-nx, np.ones_like(nx), -nz], -1); Nn /= np.linalg.norm(Nn, axis=-1, keepdims=True); s = SC.get(m_, (.25, .25)); k.new.setdefault((n_, m_, False), []).append((V, Nn, np.stack([x * s[0], z * s[1]], -1), None))
    return sum(len(v[1]) for v in o.values())


print("site", round(SITE.area), "m2", drape(REGS, SITE), "triangles")


# ------------------------------------------------------------------ walls where the level floor stands over lower land, and the barriers on them
k.paint("mark_cream", (214, 204, 176), rough=.95); rg_ = np.random.default_rng(5); SB = np.full((256, 512, 3), 27.)
for r_ in range(8):      # split-faced blocks, .4 by .2 m, every other one set forward
    for c_ in range(9):
        x0 = c_ * 64 - (32 if r_ % 2 else 0); v = rg_.uniform(50, 66) + (16 if (c_ + r_) % 2 else -6); g = np.linspace(1.14, .74, 26)[:, None, None] * (v + rg_.normal(0, 7, (26, 58, 1))) * np.array([1., 1., 1.04]); a_, b_ = max(x0 + 3, 0), min(x0 + 61, 512)
        if b_ > a_: SB[r_ * 32 + 3:r_ * 32 + 29, a_:b_] = g[:, a_ - x0 - 3:b_ - x0 - 3]
k.paint("split_black", (255, 255, 255), rough=.95, tex=png(Image.fromarray(np.uint8(SB.clip(0, 255))))); SC["split_black"] = (1 / 3.2, 1 / 1.6)
PD = np.full((256, 256, 3), 60.) * [.97, .99, 1.05] + noise(256, 256, 4, 1.)[..., None] + noise(256, 256, 4, 20)[..., None]; PD[:, :2] *= .6; PD[:, 2:4] *= 1.25; k.paint("panel_dk", (255, 255, 255), rough=.85, tex=png(Image.fromarray(np.uint8(PD.clip(0, 255))))); SC["panel_dk"] = (1 / 2.3, 1 / 3.); k.paint("bar_black", (30, 32, 34), rough=.6); k.paint("bar_teal", (74, 106, 108), rough=.6); k.paint("render_dk", (92, 90, 86), rough=.9); k.paint("fabric", (238, 233, 218), rough=.7); k.paint("cw_op", (118, 140, 134), rough=.45); k.paint("cw_blue", (70, 96, 116), rough=.06, alpha=.72); k.paint("cw_frame", (38, 44, 50), rough=.5); k.paint("grey_paint", (150, 152, 150), rough=.6)
SY = lambda p, f=None: float((f or lev)(np.array([p[0]]), np.array([p[1]]))[0])
def dens(P, st=1.8): return shapely.get_coordinates(shapely.segmentize(LineString(P), st))
def drop_(P, y1, mat, node="site_walls", foot=.4, st=1.8):
    """An upright wall under the line P (x, z), from y1 (a height, or a function of (x, z)) down into the land."""
    P = dens(P, st); y = np.array([y1(*p) if callable(y1) else y1 for p in P], float); b = np.minimum(land(P[:, 0], P[:, 1]), y) - foot; add(mat, ruled(np.stack([P[:, 0], b, P[:, 1]], 1), np.stack([P[:, 0], y, P[:, 1]], 1)), node); return P, y, b
def skirt():
    E_ = dens(SITE.exterior.coords, 1.6); own = lambda p: ("precast" if abs(inv(p)[1] - 20.2) < .06 and -34.7 < inv(p)[0] < 57 else "split_black" if (p[0] < -20 and p[1] > 56) or (p[0] > 85.2 and p[1] > 36) else "panel_dk" if p[0] > 81 and p[1] > 59 else "conc_grey")
    y = lev(E_[:, 0], E_[:, 1]); y = np.where(shapely.distance(shapely.points(E_), CORE) < .02, 0., y); b = np.minimum(land(E_[:, 0], E_[:, 1]), y) - .4; o = {}
    sk = stairp.buffer(.3).union(clubp.buffer(.2))
    for i in range(len(E_) - 1):
        if sk.contains(Point((E_[i] + E_[i + 1]) / 2)): continue
        o.setdefault(own((E_[i] + E_[i + 1]) / 2), []).append(quad(xyz(E_[i], b[i]), xyz(E_[i + 1], b[i + 1]), xyz(E_[i + 1], y[i + 1]), xyz(E_[i], y[i])))
    for m, v in o.items(): add(m, np.concatenate(v), "site_walls")
skirt()
AP = lambda pts, h=0.: [tuple(p) for p in air(np.array(pts, float), h)]
def picket(P, y0, node="site_walls", h=1.05, mat="cream"):
    """A cream picket rail along P: posts, two rails, flat pickets."""
    P = dens(P, 2.2); V = []; f = (lambda p: y0(*p)) if callable(y0) else (lambda p: y0)
    for a, b in zip(P[:-1], P[1:]):
        ya, yb = f(a), f(b); L = np.linalg.norm(b - a); e = (b - a) / L; V += [beam(xyz(a, ya + z), xyz(b, yb + z), .035, .07) for z in (.28, .82)] + [box(xyz(a, ya + h / 2), [.045, 0, 0], [0, h / 2 + .02, 0], [0, 0, .045])]; n = max(1, int(round(L / .16)))
        for i in range(n): s = (i + .5) / n * L; p = a + e * s; y = ya + (yb - ya) * s / L; V.append(quad(xyz(p - e * .035, y + .1), xyz(p + e * .035, y + .1), xyz(p + e * .035, y + h), xyz(p - e * .035, y + h)))
    add(mat, np.concatenate(V), node)
def bars(P, y0, h, mat, node, curl=0., pitch=.13, r=.012, st=2.4, sag=.1):
    """An upright-bar steel fence along P, its bars bent over toward the side curl points when curl is not 0."""
    P = dens(P, st); V = []; f = (lambda p: y0(*p)) if callable(y0) else (lambda p: y0)
    for a, b in zip(P[:-1], P[1:]):
        ya, yb = f(a), f(b); L = np.linalg.norm(b - a); e = (b - a) / L; o = np.array([-e[1], e[0]]) * np.sign(curl or 1); V += [beam(xyz(a, ya + z), xyz(b, yb + z), .03, .05) for z in (.18, h - .35)] + [tube(xyz(a, ya - .1), xyz(a, ya + h), .035, .035, 6)]; n = max(1, int(round(L / pitch)))
        for i in range(n):
            s = (i + .5) / n * L; p = a + e * s; y = ya + (yb - ya) * s / L; q = [xyz(p, y + sag), xyz(p, y + h - (.12 if curl else 0))] + ([xyz(p + o * abs(curl) * .5, y + h), xyz(p + o * abs(curl), y + h - .1)] if curl else []); V.append(pipe(q, r, 3))
    add(mat, np.concatenate(V), node)
def netting(P, y0, h, node, post="grey_paint", st=4.2, mat="mesh"):
    """A tall net between steel posts."""
    P = dens(P, st); f = (lambda p: y0(*p)) if callable(y0) else (lambda p: y0); add(mat, np.concatenate([quad(xyz(a, f(a) + .05), xyz(b, f(b) + .05), xyz(b, f(b) + h), xyz(a, f(a) + h)) for a, b in zip(P[:-1], P[1:])]), node); add(post, np.concatenate([tube(xyz(p, f(p) - .2), xyz(p, f(p) + h + .05), .045, .045, 6) for p in P] + [pipe([xyz(p, f(p) + z) for p in P], .025, 4) for z in (.05, h)]), node)
E1 = [(-104.5, -10), (-115, 14.7)]; E2_ = [(-115, 14.7), (-117.5, 20), (-119.5, 27.6)]
drop_(AP(E1), 0., "conc_grey"); drop_(AP(E2_), 0., "conc_grey"); drop_([cp(9.2, 17.06), cp(13.4, 17.12)], 0., "render_white"); LR = lambda x, z: float(land(x, z)) + .03
P_ = AP([(-130.3, 8.8), (-115, 14.7)], -1.3); add("conc_grey", quad(xyz(P_[0], -3.6), xyz(P_[1], -3.6), xyz(P_[1], LR(*P_[1])), xyz(P_[0], LR(*P_[0]))), "site_walls")
# the yard round the south-west light tower: the rail along its curved wall, the two fan units (aerial; photo 09)
Yd = AP(YARD); picket(Yd, 0.); W_ = AP(WALK + [YARD[0]]); add("steel_galv", rail([xyz(p, 0) for p in dens(W_, 3.)], 1.05, .024, 1.9, 3), "site_walls")
for c_, a_ in (((-50.9, 95.6), 17), ((-44.4, 96.6), 27)):
    c_ = air(c_, 1.5); e_ = np.array([np.cos(np.radians(a_ + 14)), np.sin(np.radians(a_ + 14))]); o_ = np.array([-e_[1], e_[0]]); add("fence_wt", box(xyz(c_, .95), xyz(e_, 0) * 1.8, np.array([0, .7, 0]), xyz(o_, 0) * 1.0), "site_walls"); add("board_dark", np.concatenate([disc(xyz(c_ + e_ * x + o_ * z, 1.66), np.array([0, 1., 0]), .4, 12) for x in (-1.15, 0, 1.15) for z in (-.48, .48)]), "site_walls"); add("steel_galv", np.concatenate([tube(xyz(c_ + e_ * x + o_ * z, 1.5), xyz(c_ + e_ * x + o_ * z, 1.7), .46, .46, 12) for x in (-1.15, 0, 1.15) for z in (-.48, .48)] + [tube(xyz(c_ + e_ * x + o_ * z, 0), xyz(c_ + e_ * x + o_ * z, .3), .05, .05, 5) for x in (-1.6, 1.6) for z in (-.85, .85)]), "site_walls")
# ------------------------------------------------------------------ the bank: the two steel rails up its middle, the paths' rails, the fences behind the board (aerial; "Bellerive Oval Hill")
N = "hill_rails"; HY = lambda x, z: float(hill(np.array([x]), np.array([z]))[0]); LY = lambda x, z: float(lev(np.array([x]), np.array([z]))[0])
for a, b in (((75.3, 3.5), (83.2, 3.4)), ((74.4, 5.4), (87.3, 5.5))): q = dens(AP([a, b], 2.), 1.6); add("steel_galv", rail([xyz(p, HY(*p)) for p in q], .95, .024, 1.7, 0), N)
q = dens(AP([(74.6, -43.6), (83.6, -38.6)], 2.), 2.4); add("timber", np.concatenate([beam(xyz(a, LY(*a) + z), xyz(b, LY(*b) + z), .04, .12) for a, b in zip(q[:-1], q[1:]) for z in (.55, 1.0)] + [box(xyz(p, LY(*p) + .5), [.06, 0, 0], [0, .62, 0], [0, 0, .06]) for p in q]), N)
picket(AP([(92.1, -33.2), (95, -31), (96, -23.6)], 2.), LY, N); Bd = AP([(97.2, 33.6), (94.9, 40.7), *BED]); picket(Bd, LY, N)
for P_ in ([(71, 47.6), (76.6, 50.7), (82.2, 54.0)], [(94.9, -9.2), (94.1, .6)], [(90.2, .4), (90.2, -11.2)]): add("steel_galv", rail([xyz(p, LY(*p)) for p in dens(AP(P_, 1.), 2.)], 1.05, .024, 1.9, 1), N)
q = AP([(51.8, -52.9), (55, -55), (60.2, -48.8), (57.1, -45.4)]); add("conc_grey", np.concatenate([beam(xyz(a, LY(*a) + .06), xyz(b, LY(*b) + .06), .18, .3) for a, b in zip(q, q[1:] + q[:1])]), N)
# ------------------------------------------------------------------ the practice pitches in the west: low fence on the street side, a tall net on the forecourt side, the rolled covers (aerial; photo 07)
N = "practice_west"; WF = AP([(-130.3, 8.6), (-107, -45.5)], -1.); bars(WF, LR, 1.8, "bar_black", N, 0., .15, .01, 3.); netting(AP([(-104.5, -9.6), (-115, 14.5)]), 0., 3.6, N); a, b = AP([(-129.6, 8.7), (-115.6, 14.1)], -1.); add("fence_wt", np.concatenate([tube(xyz(a, LR(*a) + .62), xyz(b, LR(*b) + .62), .55, .55, 14), disc(xyz(a, LR(*a) + .62), xyz(np.asarray(a) - b, 0) / 15, .55, 14), disc(xyz(b, LR(*b) + .62), xyz(np.asarray(b) - a, 0) / 15, .55, 14)]), N)
netting(AP([(-130.3, 9.5), (-115.2, 15.4)], -1.), lambda x, z: LR(x, z), 3.6, N); bars(AP([(-130.6, 10), (-134.2, 19.8)], -3.4), LR, 1.8, "bar_black", N, 0., .13, .01, 2.4); bars(AP([(-115.4, 15.4), (-117.7, 20.1), (-119.6, 25.6)]), 0., 1.8, "bar_black", N, 0., .13, .01, 2.4)
# ------------------------------------------------------------------ the club building on the street corner: a glass box over an open stair (September 2022 walk-round photo 07)
N = "club"; SOF, HB = 3.2, (3.71, 4.44, 6.24, 7.42, 8.03)


def curtain(a, b, out, bays, back=True):
    """One face of the glass box from a to b (x, z): white edge, four rows of panes between dark mullions, the clear row with a room behind it."""
    a, b = np.asarray(a, float), np.asarray(b, float); L = np.linalg.norm(b - a); e = (b - a) / L; o = np.array([-e[1], e[0]]); o = o if o @ np.asarray(out) > 0 else -o; f = lambda s, y, r=0.: xyz(a + e * s + o * r, y)
    add("render_white", quad(f(0, SOF), f(L, SOF), f(L, HB[0]), f(0, HB[0])), N)
    for y0, y1 in ((HB[0], HB[1]), (HB[2], HB[3]), (HB[3], HB[4])): add("cw_op", quad(f(0, y0, -.07), f(L, y0, -.07), f(L, y1, -.07), f(0, y1, -.07)), N)
    add("cw_blue", quad(f(0, HB[1], -.07), f(L, HB[1], -.07), f(L, HB[2], -.07), f(0, HB[2], -.07)), N); V = []
    for i in range(bays + 1): s = L * i / bays; w = .035 if 0 < i < bays else .0; V.append(box(f(min(max(s, .03), L - .03), (HB[0] + HB[4]) / 2, -.02), xyz(e, 0) * .021, np.array([0, (HB[4] - HB[0]) / 2, 0]), xyz(o, 0) * .06))
    for y in HB: V.append(box(f(L / 2, y, -.02), xyz(e, 0) * L / 2, np.array([0, .021 if y < HB[4] else .05, 0]), xyz(o, 0) * .06))
    add("cw_frame", np.concatenate(V), N)


Q_ = [cp(*q) for q in CLUB]; ctr = np.mean(Q_, 0)
for a, b, n in ((Q_[1], Q_[0], 30), (Q_[0], Q_[4], 12), (Q_[4], Q_[3], 25), (Q_[3], Q_[2], 5), (Q_[2], Q_[1], 10)): m_ = (np.asarray(a) + b) / 2; curtain(a, b, m_ - ctr if n != 5 else cp(40, 25) - ctr, n)
add("cw_frame", np.concatenate([box(cq(u, v, (HB[0] + HB[4]) / 2 + .02), xyz(CE, 0) * .13, np.array([0, (HB[4] - HB[0]) / 2 + .02, 0]), xyz(CN, 0) * .13) for u, v in ((.1, .1), (.1, 17.0))]), N)
add("roof_white", poly([xyz(p, HB[4] - .02) for p in Q_]), N); add("cw_frame", np.concatenate([beam(xyz(a, HB[4] + .05), xyz(b, HB[4] + .05), .16, .14) for a, b in zip(Q_, Q_[1:] + Q_[:1])]), N)
add("steel_galv", np.concatenate([box(cq(u, v, HB[4] + .5), xyz(CE, 0) * a, np.array([0, .5, 0]), xyz(CN, 0) * b) for u, v, a, b in ((24.5, 9.5, 1.4, .9), (35.0, 6.5, 1.1, .8))]), N)
# the soffit and its square ceiling lights on their true grid; the upper room's floor, back wall, ceiling and light strips behind the clear row
add("fabric", poly([xyz(p, SOF) for p in Q_]), N); add("grey_paint", np.concatenate([quad(*[cq(u + i * .17, v + j * .17, SOF - .012) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]) for u in (1.4, 3.9, 6.4, 9.1, 11.85) for v in (.9, 3.5, 6.1, 8.75, 11.4, 14.15, 16.4)]), N)
IN = [cp(*q) for q in ((4.5, 4.5), (39.0, 4.5), (39.0, 11.5), (4.5, 12.6))]; add("room", np.concatenate([poly([xyz(p + (ctr - p) * .012, y) for p in Q_]) for y in (HB[1] - .3, HB[2] + .25)] + [quad(xyz(a, HB[1] - .3), xyz(b, HB[1] - .3), xyz(b, HB[2] + .25), xyz(a, HB[2] + .25)) for a, b in zip(IN, IN[1:] + IN[:1])]), N)
add("downlight", np.concatenate([quad(*[cq(u + i * .6, v + j * .15, HB[2] + .23) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]) for u in np.arange(2.2, 42, 2.86) for v in (1.6, 3.4)] + [quad(*[cq(u + i * .15, v + j * .6, HB[2] + .23) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]) for v in np.arange(5.8, 16, 2.86) for u in (1.6, 3.4)]), N)
# the stair: a curved flight, a landing, six more risers to the concourse
RISE = .16; NL_, NU = 18, 6; ld = np.array(EDGE); hd_ = np.array(HEAD); ft = np.array(FOOT); y0 = -RISE * (NL_ + NU); rs = lambda P, m=17: (lambda q, s: np.stack([np.interp(np.linspace(0, s[-1], m), s, q[:, i]) for i in (0, 1)], 1))(np.asarray(P, float), np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
F_, E_, H_ = rs(ft), rs(ld), rs(hd_); LB_ = E_ + (H_ - E_) * .36; W3 = lambda P, y: np.stack([cq(u, v, y) for u, v in P]); lines_ = []; V, U_ = [], []
flights = [(F_, E_, y0, NL_), (LB_, H_, y0 + RISE * NL_, NU)]; SW_ = {0: [], -1: []}
for A, B, yb, n in flights:
    for i in range(n): p, q = A + (B - A) * i / (n - (1 if n == NU else 1)), A + (B - A) * min(i + 1, n - 1) / (n - 1); V.append(ruled(W3(p, yb + RISE * i - (.9 if A is F_ and i == 0 else 0)), W3(p, yb + RISE * (i + 1)))); lines_.append((p, yb + RISE * (i + 1))); U_ += [ruled(W3(p, yb + RISE * (i + 1)), W3(q, yb + RISE * (i + 1)))] if i < n - 1 else []
U_.append(ruled(W3(E_, -RISE * NU), W3(LB_, -RISE * NU))); add("conc_grey", np.concatenate(V), N); add("conc_pale", np.concatenate(U_), N)
for z_ in (0, -1):      # the stair's own side walls
    q = [(p[z_], y) for p, y in lines_]; o_ = []
    for (p, y), (p2, y2) in zip(q, q[1:] + [(H_[z_] + .02, 0.)]): o_.append(quad(cq(*p, -5.2), cq(*p2, -5.2), cq(*p2, y), cq(*p, y)))
    add("conc_grey", np.concatenate(o_), N)
YL = lambda P: np.array([np.interp(np.linalg.norm(np.asarray(P) - np.array(ft).mean(0)), [0, 1], [0, 1])])
def hrail(fr_, seg):
    """A handrail straight up the stair at the share fr_ of its width, bent level at both ends."""
    j = fr_ * 16; at = lambda P: np.array([np.interp(j, np.arange(17), P[:, i]) for i in (0, 1)]); A, B, yb, n = flights[seg]; a, b = at(A), at(B); d_ = unit3(b - a); pts = [(a - d_ * .3, yb + RISE), (a, yb + RISE), (b, yb + RISE * n), (b + d_ * .3, yb + RISE * n)]; top = [cq(*p, y + .95) for p, y in pts]
    return [pipe(top, .024, 6)] + [tube(cq(*(a + (b - a) * g), yb + RISE * (1 + (n - 1) * g)), cq(*(a + (b - a) * g), yb + RISE * (1 + (n - 1) * g) + .95), .022, .022, 5) for g in np.linspace(0, 1, 4 if seg == 0 else 2)]
add("steel_galv", np.concatenate(sum([hrail(g, s) for g in (.02, .27, .47, .69, .7, .84) for s in (0, 1)], [])), N)
# the glass balustrade down the south edge and along the concourse's south side
q = [(F_[-1], y0 + RISE), (E_[-1], -RISE * NU), (LB_[-1], -RISE * NU), (H_[-1], 0.), (np.array([13., -.25]), 0.), (np.array([18.8, -.12]), 0.)]; add("glass_clear", np.concatenate([quad(cq(*a, ya + .1), cq(*b, yb + .1), cq(*b, yb + 1.05), cq(*a, ya + 1.05)) for (a, ya), (b, yb) in zip(q[:-1], q[1:])]), N); add("steel_galv", np.concatenate([pipe([cq(*a, ya + 1.08) for a, ya in q], .025, 6)] + [tube(cq(*(a + (b - a) * g), ya + (yb - ya) * g), cq(*(a + (b - a) * g), ya + (yb - ya) * g + 1.08), .02, .02, 5) for (a, ya), (b, yb) in zip(q[:-1], q[1:]) for g in np.arange(0, 1, 1 / max(1, round(np.linalg.norm(b - a) / 1.4)))]), N)
drop_([cp(*H_[-1]), cp(13., -.25), cp(18.8, -.12)], 0., "render_white", N)
# columns on their 8 m grid, the ones at the stair standing on its landing
for u, v, b_ in ((3.2, 2.7, -.96), (3.2, 8.3, -.96), (11.1, 2.7, 0), (11.1, 8.4, 0), (11.1, 13.9, 0), (18.6, 8.3, 0)): add("conc_grey", box(cq(u, v, (b_ + SOF) / 2), xyz(CE, 0) * .16, np.array([0, (SOF - b_) / 2, 0]), xyz(CN, 0) * .16), N)
# the corner block: a dark concrete side wall and a glazed lobby three panes wide from the street up
LO = [(3.37, 14.18), (3.37, 16.95), (9.2, 17.05), (9.2, 14.18)]; add("render_dk", np.concatenate([quad(cq(*a, -4.6), cq(*b, -4.6), cq(*b, SOF), cq(*a, SOF)) for a, b in ((LO[0], LO[3]), (LO[3], LO[2]), (LO[2], LO[1]))]), N)
a, b = np.array(LO[0]), np.array(LO[1]); g = lambda s, y, r=0.: cq(3.37 - r, 14.18 + 2.77 * s, y); YV = (-3.75, -1.6, -.55, .45, 2.3, SOF); add("cw_blue", np.concatenate([quad(g(0, p, -.08), g(1, p, -.08), g(1, q, -.08), g(0, q, -.08)) for p, q in ((YV[0], YV[1]), (YV[1], YV[2]), (YV[3], YV[4]))]), N); add("cw_op", np.concatenate([quad(g(0, p, -.08), g(1, p, -.08), g(1, q, -.08), g(0, q, -.08)) for p, q in ((YV[2], YV[3]), (YV[4], YV[5]))]), N)
add("cw_frame", np.concatenate([box(g(s, (YV[0] + SOF) / 2, -.03), xyz(CN, 0) * (.09 if s in (0, 1) else .03), np.array([0, (SOF - YV[0]) / 2, 0]), xyz(CE, 0) * .06) for s in (0, 1 / 3, 2 / 3, 1)] + [box(g(.5, y, -.03), xyz(CN, 0) * 1.385, np.array([0, .03, 0]), xyz(CE, 0) * .06) for y in YV]), N); add("room", np.concatenate([quad(cq(6.5, 14.3, -3.8), cq(6.5, 16.9, -3.8), cq(6.5, 16.9, SOF), cq(6.5, 14.3, SOF)), quad(cq(3.5, 14.3, -3.72), cq(3.5, 16.9, -3.72), cq(6.5, 16.9, -3.72), cq(6.5, 14.3, -3.72))]), N)
# the rooms under the box east of the stair hall: their front to the hall, the south wall over the garden with its tall windows, the east end, the forecourt side
def wing(a, b, y0, y1, holes, out, mat="render_white", glass="win_dark", rev=.16):
    V, r, g = wall(cp(*a), cp(*b), y0, y1, holes, rev, out); add(mat, np.concatenate([V, r]) if len(r) else V, N)
    if len(g): add(glass, g, N)
    a, b = cp(*a), cp(*b); e = unit3(b - a); o = np.array([-e[1], e[0]]); o = o if o @ out > 0 else -o; F_ = []
    for s0, s1, h0, h1 in holes:
        for s in np.linspace(s0, s1, max(2, int(round((s1 - s0) / 1.25)) + 1)): F_.append(box(xyz(a + e * s - o * (rev - .04), (h0 + h1) / 2), xyz(e, 0) * .03, np.array([0, (h1 - h0) / 2, 0]), xyz(o, 0) * .04))
        for y in (h0, h1): F_.append(box(xyz(a + e * (s0 + s1) / 2 - o * (rev - .04), y), xyz(e, 0) * (s1 - s0) / 2, np.array([0, .03, 0]), xyz(o, 0) * .04))
    if F_: add("cw_frame", np.concatenate(F_), N)
wing((19.0, 0), (19.0, 17.1), 0, SOF, [(.5, 4.6, .02, 2.75), (6.0, 14.8, .85, 2.1)], -CE, "cream")
wing((18.75, 0), (43.5, 0), -5.7, SOF, [(2.85, 7.45, .5, 2.77), (18.3, 25.4 - .9, -1.2, 2.8), (2.3, 3.6, -2.9, -1.0), (4.6, 5.9, -2.9, -1.0), (12.2, 13.4, -2.7, -1.0), (14.4, 15.6, -2.7, -1.0)], -CN)
wing((43.5, 0), (43.6, 14.1), -2.6, SOF, [], CE); wing((43.6, 14.1), (36.8, 17.9), -.3, SOF, [], CN + CE); wing((36.8, 17.9), (19.0, 17.1), -.3, SOF, [(1.2, 16.6, .9, 2.4)], CN)
p = cq(29.7, -.12, 0); add("fence_wt", tube(p + [0, -5.0, 0], p + [0, 2.6, 0], .07, .07, 8), N)
# ------------------------------------------------------------------ the western entrance: a fold of white fabric on grey tube trusses over roller-shuttered walls and three barred gates (photo 08; aerial)
N = "west_canopy"; CO_ = [(-117, 19.3), (-115.5, 15.2), (-112, 15.2), (-107, 18.5), (-104.5, 22), (-103.7, 27), (-104.8, 31), (-105.5, 34)]; CI = [(-117, 19.3), (-115.6, 20.2), (-113.5, 21), (-110, 22.2), (-109.8, 24), (-108.3, 27.2), (-109.2, 29.6), (-110.2, 31.7)]
nf = 12; o_, i_ = (np.array([air(q, 4.2) for q in shapely.get_coordinates(shapely.line_interpolate_point(LineString(P), np.linspace(0, 1, nf + 1), normalized=True))]) for P in (CO_, CI)); yo = np.array([4.55 if j % 2 else 3.75 for j in range(nf + 1)]); yi = np.array([4.95 if j % 2 else 3.85 for j in range(nf + 1)]); O3, I3 = np.stack([o_[:, 0], yo, o_[:, 1]], 1), np.stack([i_[:, 0], yi, i_[:, 1]], 1)
add("fabric", np.concatenate([[[O3[j], O3[j + 1], I3[j + 1]], [O3[j], I3[j + 1], I3[j]]] for j in range(nf)]), N); V = [pipe(I3 - [0, .12, 0], .09, 8), pipe(O3 - [0, .12, 0], .075, 8)] + [tube(O3[j] - [0, .1, 0], I3[j] - [0, .1, 0], .05, .05, 6) for j in range(nf + 1)]; m3 = I3 * .72 + O3 * .28; m3[:, 1] = 3.35
V += [pipe(m3[1:], .075, 8)] + [tube(I3[j] - [0, .12, 0], m3[j], .05, .05, 6) for j in range(1, nf + 1)] + [tube(m3[j], I3[j + 1] - [0, .12, 0], .05, .05, 6) for j in range(1, nf)] + [tube(m3[j] - [0, .0, 0], m3[j] * [1, 0, 1] + [0, 2.9, 0], .05, .05, 6) for j in range(1, nf + 1, 2)]; add("grey_paint", np.concatenate(V), N)
GW = [air(q, 1.5) for q in ((-115.4, 16.6), (-111.6, 18.6), (-107.9, 22.4), (-106.6, 27.3), (-107.7, 33.4))]
def gwall(a, b, kind):
    a, b = np.asarray(a, float), np.asarray(b, float); L = np.linalg.norm(b - a); e = (b - a) / L; o = np.array([-e[1], e[0]]); o = o if o @ (np.array([-113., 27.]) - a) > 0 else -o; f = lambda s, y, r=0.: xyz(a + e * s + o * r, y); bx = lambda s0, s1, y0, y1, r0, r1, m: add(m, box(f((s0 + s1) / 2, (y0 + y1) / 2, (r0 + r1) / 2), xyz(e, 0) * (s1 - s0) / 2, np.array([0, (y1 - y0) / 2, 0]), xyz(o, 0) * (r1 - r0) / 2), N)
    bx(-.2, .35, 0, 3.1, -.35, .2, "cream"); bx(L - .35, L + .2, 0, 3.1, -.35, .2, "cream"); bx(.35, L - .35, 2.5, 3.0, -.2, .1, "cream")
    if kind == "roller": add("fence_wt", np.concatenate([box(f(L / 2, y, -.06), xyz(e, 0) * (L / 2 - .35), np.array([0, .045, 0]), xyz(o, 0) * .02) for y in np.arange(.06, 2.5, .1)]), N); add("grey_paint", quad(f(.35, 0, -.07), f(L - .35, 0, -.07), f(L - .35, 2.5, -.07), f(.35, 2.5, -.07)), N)
    else:
        W_ = L - .7; add("grey_paint", np.concatenate([tube(f(.35 + W_ * z, 0), f(.35 + W_ * z, 2.5), .07, .07, 8) for z in (0, 1 / 3, 2 / 3, 1)]), N); add("bar_black", np.concatenate([tube(f(s, .06), f(s, 2.35), .011, .011, 3) for s in np.arange(.45, L - .4, .115)] + [beam(f(.35, y), f(L - .35, y), .03, .05) for y in (.08, 1.05, 1.25, 2.36)]), N)
for a, b, kd in zip(GW[:-1], GW[1:], ("roller", "gate", "roller", "roller")): gwall(a, b, kd)
# ------------------------------------------------------------------ the two street gates (photos 04 and 01, cameras solved): cream rendered portals with roller grilles, the bent-over bar fences beside them, the crossing bars
N = "gates"
def grille():
    a = np.zeros((128, 128, 4), np.uint8); a[..., :3] = (34, 36, 42)
    for r_ in range(8): a[r_ * 16:r_ * 16 + 4, :, 3] = 255; [a.__setitem__((slice(r_ * 16, r_ * 16 + 16), slice((q * 32 + (16 if r_ % 2 else 0)) % 128, (q * 32 + (16 if r_ % 2 else 0)) % 128 + 4), 3), 255) for q in range(4)]
    return png(Image.fromarray(a))
k.paint("grille", (255, 255, 255), rough=.6, tex=grille(), cut=True); SC["grille"] = (1 / .72, 1 / .52)
def gate(a, b, back, y0, wd=1.05, nr=1.32, dp=2.3, H=3.43, ho=2.16, foot=1.4, sp=(2.72, 2.82, 2.6), wl="cream", wt="board_white"):
    """A street gate whose front runs from a (the broad pier) to b; back points into the ground."""
    a, b = np.asarray(a, float), np.asarray(b, float); L = np.linalg.norm(b - a); e = (b - a) / L; o = np.asarray(back, float); o = o - e * (o @ e); o /= np.linalg.norm(o); f = lambda s, r, y: xyz(a + e * s + o * r, y0 + y)
    bx = lambda s0, s1, r0, r1, y_0, y_1, m: add(m, box(f((s0 + s1) / 2, (r0 + r1) / 2, (y_0 + y_1) / 2), xyz(e, 0) * (s1 - s0) / 2, np.array([0, (y_1 - y_0) / 2, 0]), xyz(o, 0) * (r1 - r0) / 2), N)
    bx(0, wd, 0, dp, -foot, ho, wl); bx(L - nr, L, 0, dp, -foot, ho, wl); bx(0, L, 0, .28, ho, H - .06, wl); bx(0, L, dp - .28, dp, ho, H - .06, wl); [bx(s, s + .28, .28, dp - .28, ho, H - .06, wl) for s in (0, L - .28)]; bx(.28, L - .28, .28, dp - .28, ho + .12, ho + .26, wl)
    [bx(*q, H - .06, H, wt) for q in ((-.03, L + .03, -.03, .31), (-.03, L + .03, dp - .31, dp + .03), (-.03, .31, .31, dp - .31), (L - .31, L + .03, .31, dp - .31))]
    c = np.r_[wd, wd + np.cumsum(np.array(sp) / sum(sp) * (L - wd - nr))]; [bx(s - .05, s + .05, .3, .42, 0, ho, "bar_black") for s in (c[0] + .05, c[1], c[2], c[3] - .05)]
    for i in range(3): V = quad(f(c[i] + .05, .36, .06), f(c[i + 1] - .05, .36, .06), f(c[i + 1] - .05, .36, ho - .02), f(c[i] + .05, .36, ho - .02)); w_ = c[i + 1] - c[i] - .1; uv = np.array([[[0, 0], [w_, 0], [w_, ho]], [[0, 0], [w_, ho], [0, ho]]]) * SC["grille"]; add("grille", V, N, uv); bx(c[i] + .05, c[i + 1] - .05, .33, .39, .98, 1.08, "bar_black"); bx(c[i] + .05, c[i + 1] - .05, .33, .39, .02, .1, "bar_black")
    for i in (0, 2): bx(c[i] + .1, c[i + 1] - .1, .8, dp - .1, 0, 1.02, "bar_black"); bx(c[i] + .1, c[i + 1] - .1, .8, dp - .1, 1.45, ho + .1, "bar_black"); bx(c[i] + .1, c[i + 1] - .1, .7, dp - .1, 1.02, 1.07, "fence_wt")
    return f, L
from matplotlib.textpath import TextPath
from matplotlib.font_manager import FontProperties
def namebar(f, s0, s1, y_0, h, txt="BELLERIVE", dp=.05, wt="board_white"):      # the place's own name in small raised capitals spread along the band's foot
    w_ = 1. if s1 > s0 else -1.; fp_ = FontProperties(family="Arial", weight="bold"); cs = [TextPath((0, 0), c, size=100, prop=fp_) for c in txt]; H_ = cs[1].get_extents().height; V = []
    for i, tp in enumerate(cs):
        g = None
        for q in sorted((Polygon(q).buffer(0) for q in tp.to_polygons() if len(q) > 3), key=lambda q: -q.area): g = q if g is None else g.symmetric_difference(q)
        g = g.simplify(.8); ex = tp.get_extents(); c = s0 + (s1 - s0) * i / (len(cs) - 1); m = lambda p, r: f(c + w_ * (p[0] - (ex.x0 + ex.x1) / 2) * h / H_, r, y_0 + (p[1] - ex.y0) * h / H_)
        for t in shapely.get_parts(shapely.constrained_delaunay_triangles(g)): V.append([[m(p, -dp) for p in list(t.exterior.coords)[:3][::int(w_)]]])
        for ring in (r_ for q in shapely.get_parts(g) for r_ in (q.exterior, *q.interiors)): V += [quad(m(p, 0), m(q, 0), m(q, -dp), m(p, -dp)) for p, q in zip(ring.coords[::int(w_)][:-1], ring.coords[::int(w_)][1:])]
    add(wt, np.concatenate([np.array(v) for v in V]), N)
L3 = lambda x, z: float(land(x, z)) + .02
# the main gate on Derwent Street: broad pier to the north-east; the bar fence along the boundary both sides, three cream bars across the drive
GA, GB = air((-63.9, -116.4), 3.7), air((-72.5, -110.7), 3.7); GA, GB = GA + unit3(GB - GA) * .14, GB + unit3(GB - GA) * .06; k.clone("cream", "cream_g4"); k.clone("board_white", "board_white_g4"); f, L_ = gate(GA, GB, (1, 1), 1.64, wl="cream_g4", wt="board_white_g4"); namebar(f, 2.09, 9.35, 2.43, .15, wt="board_white_g4")
bars([f(-.05, 1.6, 0)[[0, 2]], *AP([(-60, -115.8), (-50, -113.6), (-45, -113.0), (-36, -110.8), (-29.5, -105.4)], 1.6)], L3, 2.4, "bar_teal", N, .34, .13, .013); bars([f(L_ + .05, 1.2, 0)[[0, 2]], *AP([(-80.4, -115.0)], 1.6)], L3, 2.4, "bar_teal", N, -.34, .13, .013)
for (x0_, z0_), (x1_, z1_) in (((-67.3, -116.24), (-70.65, -114.0)), ((-67.94, -117.5), (-70.8, -115.5)), ((-68.7, -118.7), (-71.5, -116.9))):
    a, b = np.array([x0_, z0_]), np.array([x1_, z1_]); e = unit3(b - a); o = np.array([-e[1], e[0]]) * .19; q = np.linspace(a, b, 4); add("mark_cream", ruled(np.array([xyz(p + o, float(land(*(p + o))) + .035) for p in q]), np.array([xyz(p - o, float(land(*(p - o))) + .035) for p in q])), "land_marks")
# the north-east gate on the access road: broad pier to the north, the bar fence up the bank beside it
k.clone("cream", "cream_ne"); k.clone("board_white", "board_white_ne"); GA, GB = np.array([114.67, -34.23]), np.array([112.92, -24.0]); f, L_ = gate(GA, GB, (-1, 0), -4.0, 1.08, .88, H=3.49, ho=2.2, foot=1.6, sp=(2.7, 2.82, 2.89), wl="cream_ne", wt="board_white_ne"); namebar(f, 8.57, .89, 2.5, .15, wt="board_white_ne")
bars([(114.5, -34.4), (111.1, -37.1), (107.2, -40.6), (103.6, -43.9)], L3, 2.4, "bar_teal", N, .34, .13, .013); bars([(112.85, -23.85), *AP([(113.2, -21.6)], 1.)], L3, 2.0, "bar_black", N, 0., .13, .012)
# ------------------------------------------------------------------ the eastern practice ground beside the access road: white rail round its two ends, the sheet rolls, the wire fence (aerial)
N = "practice_east"; RY = lambda x, z: float(land(x, z))
for P_, w_ in (([(113.0, -21.2), (110.2, -1.2)], 1), ([(108.6, 21.8), (104.9, 43.9)], 1), ([(105.0, 44.0), (122.9, 47.9)], 1), ([(141.6, -18.2), (138.4, 5.0)], 1), ([(135.0, 26.2), (132.2, 43.4)], 1), ([(113.0, -21.2), (141.6, -18.2)], 0), ([(110.2, -1.2), (108.6, 21.8)], 0), ([(138.4, 5.0), (135.0, 26.2)], 0), ([(122.9, 47.9), (132.2, 43.4)], 0)):
    q = AP(P_, -3.); bars(q, RY, 1.8, "bar_black", N, 0., .3, .012, 3.4)
    if w_: d_ = dens(q, 3.4); add("fence_wt", np.concatenate([quad(xyz(a, RY(*a) + .08), xyz(b, RY(*b) + .08), xyz(b, RY(*b) + 1.05), xyz(a, RY(*a) + 1.05)) for a, b in zip(d_[:-1], d_[1:])]), N)
a, b = AP([(112.6, -19.6), (134.6, -17.4)], -3.); add("fence_wt", np.concatenate([tube(xyz(a, RY(*a) + .5), xyz(b, RY(*b) + .5), .5, .5, 12), disc(xyz(a, RY(*a) + .5), xyz(np.asarray(a) - b, 0) / 20, .5, 12), disc(xyz(b, RY(*b) + .5), xyz(np.asarray(b) - a, 0) / 20, .5, 12)]), N)
# ================================================================== the David Boon Stand's street side, its east end, the block wall's fences, the vane and the lamp pole (September 2022 walk-round photo 09; "Bellerive Oval Hill"; aerial)
k.paint("clad_grey", (176, 181, 184), rough=.6); k.paint("post_yellow", (228, 178, 36), rough=.55); k.paint("rail_blue", (74, 116, 188), rough=.6); k.paint("board_blue", (62, 142, 214), rough=.6); k.paint("shade_green", (22, 112, 92), rough=.9); k.paint("vane_gold", (214, 160, 44), rough=.5); k.paint("vane_red", (176, 58, 50), rough=.6)
BB = (2.9, .75, .8, .4325); N = "boon_street"; DO_ = lambda t: 25.8 + max(0., (t - 20) / 35.7) * 1.0; TE = -34.35; BAY = 3.82; PT = [-34.25 + BAY * i for i in range(24) if -34.25 + BAY * i < BW - .4]; TB = sorted({round(float(q), 4) for q in [TE, BW, *ts(TE, BW, 1.27)]})
ln = lambda dd, y: np.array([P(t, DO_(t) + dd, y) for t in TB]); ft = np.array([P(t, DO_(t), min(float(land(*fp(t, DO_(t)))), 0.) - .4) for t in TB])
add("panel_dk", np.concatenate([ruled(ft, ln(0, 3.1)), ruled(ln(0, 3.1), ln(-.12, 3.1))]), N)                                        # dark panels to the first floor
add("clad_grey", np.concatenate([ruled(ln(0, 7.6), ln(0, 13.05)), ruled(ln(0, 7.6), ln(-.12, 7.6)), ruled(ln(0, 13.05), ln(-.2, 13.05)), ruled(ln(-.2, 13.05), ln(-.2, 12.8)), ruled(ln(-.02, 5.36), ln(-.02, 5.54)), ruled(ln(-.02, 5.54), ln(-.12, 5.54)), ruled(ln(-.02, 5.36), ln(-.12, 5.36))]), N)
add("glass_dk", np.concatenate([ruled(ln(-.12, 3.1), ln(-.12, 7.6))]), N); add("room", np.concatenate([ruled(ln(-1.6, 3.1), ln(-1.6, 7.6)), ruled(ln(-.12, 3.1), ln(-1.6, 3.1)), ruled(ln(-.12, 5.4), ln(-1.6, 5.4)), ruled(ln(-.12, 7.6), ln(-1.6, 7.6))]), N)
add("roof_flat", ruled(np.array([P(t, DW + .2, 12.8) for t in TB]), ln(-.2, 12.8)), N); mu = []
for i, t in enumerate(PT):
    c_ = P(t, DO_(t) + .28, 4.95); u_ = P(t, DO_(t) + 1, 0) - P(t, DO_(t), 0); r_ = np.cross([0, 1., 0], u_); add("post_yellow", box(c_, r_ * .2, np.array([0, 3.0, 0]), u_ * .2), N)
    for j in range(1, 6):
        q = t + BAY * j / 6
        if q < BW - .2: a = P(q, DO_(q) - .06, 5.35); mu.append(box(a, r_ * .035, np.array([0, 2.25, 0]), u_ * .06))
add("clad_grey", np.concatenate(mu), N)
for t in (-29.5, -27.5):      # the two louvres low in the dark wall
    c_ = P(t, 25.8 + .03, 1.05); u_ = P(t, 26, 0) - P(t, 25, 0); r_ = np.cross([0, 1., 0], u_); add("steel_galv", np.concatenate([box(c_ + [0, z, 0], r_ * .7, np.array([0, .03, 0]) - u_ * .02, u_ * .03) for z in np.linspace(-.36, .36, 9)] + [box(c_ + r_ * s, r_ * .03, np.array([0, .4, 0]), u_ * .03) for s in (-.7, .7)]), N)
# the west end: straight from the last row to the back
add("precast", np.concatenate([quad(P(BW, 19.7, 0), P(BW, DO_(BW), 0), P(BW, DO_(BW), 13.05), P(BW, DW, 12.8))]), N)
# the east end: the pale wall with its way in from the walk, the blue board over it, the clear screen on top
c0, c1 = fp(TE, 25.8), fp(BE - .12, DW - .2); eo_ = unit3(np.array([fp(-38, 22) - fp(BE, 22)])[0]); Le = float(np.linalg.norm(c1 - c0)); w_, rv_, gl_ = wall(c0, c1, 0., 11.35, [(.55, 4.4, 1.95, 4.4)], .9, eo_); add("render_white", np.concatenate([w_, rv_]), N)
ee = (c1 - c0) / Le; q3 = lambda s, y, r=0.: xyz(c0 + ee * s + eo_ * r, y)
add("glass_dk", np.concatenate([quad(q3(a, 1.95, -.85), q3(b, 1.95, -.85), q3(b, 4.4, -.85), q3(a, 4.4, -.85)) for a, b in ((.55, 4.4),)]), N); add("room", quad(q3(.55, 1.95, -2.4), q3(4.4, 1.95, -2.4), q3(4.4, 4.4, -2.4), q3(.55, 4.4, -2.4)), N); add("conc_pale", quad(q3(.3, 1.96, .1), q3(4.6, 1.96, .1), q3(4.6, 1.96, -2.4), q3(.3, 1.96, -2.4)), N)
add("steel_white", np.concatenate([box(q3(s, 3.17, -.82), xyz(ee, 0) * .04, np.array([0, 1.22, 0]), xyz(eo_, 0) * .05) for s in (.6, 1.55, 2.5, 3.4, 4.35)] + [box(q3(2.47, y, -.82), xyz(ee, 0) * 1.9, np.array([0, .04, 0]), xyz(eo_, 0) * .05) for y in (2.0, 4.05, 4.36)]), N); add("steel_galv", bar_ := tube(q3(2.5, 1.95, -.2), q3(2.5, 4.4, -.2), .14, .14, 10), N)
add("board_blue", box(q3(2.4, 4.95, .06), xyz(ee, 0) * 2.25, np.array([0, .46, 0]), xyz(eo_, 0) * .05), N)
nsc = 6; add("cw_op", np.concatenate([quad(q3(0, 11.35), q3(Le, 11.35), q3(Le, 12.75), q3(0, 12.75))]), N); add("steel_white", np.concatenate([box(q3(Le * i / nsc, 12.05), xyz(ee, 0) * .03, np.array([0, .72, 0]), xyz(eo_, 0) * .04) for i in range(nsc + 1)] + [box(q3(Le / 2, 12.77), xyz(ee, 0) * Le / 2, np.array([0, .03, 0]), xyz(eo_, 0) * .05)]), N)
a_, b_ = range(21)[0], 21; tp_ = [(BB[0] + BB[2] * a_ - .25, BB[1] + BB[3] * a_ + .5), (BB[0] + BB[2] * b_, BB[1] + BB[3] * b_ + .5)]      # the plain blue band along the end parapet's outer face
sb = lambda d, y: P(to(BE, d, -.245), d, y); add("rail_blue", np.concatenate([quad(sb(tp_[0][0], tp_[0][1] - .62), sb(tp_[1][0], tp_[1][1] - .62), sb(tp_[1][0], tp_[1][1] + .02), sb(tp_[0][0], tp_[0][1] + .02))]), N)
# the dark wall that carries the walk from the stand's corner to the block wall, the store under it behind the yard gate
W0, W1 = fp(TE, 25.8), np.asarray(AP([BED[-1]])[0]); wo = unit3(np.array([(W1 - W0)[1], -(W1 - W0)[0]])); wo = wo if wo @ (W0 - FC) > 0 else -wo; Lw = float(np.linalg.norm(W1 - W0)); gy = min(float(land(*W0)), float(land(*W1))) - .4
w_, rv_, gl_ = wall(W0, W1, gy, 3.07, [(1.55, 3.2, -1.35, 1.1)], .2, wo); add("panel_dk", np.concatenate([w_, rv_]), N); ew = (W1 - W0) / Lw; q4 = lambda s, y, r=0.: xyz(W0 + ew * s + wo * r, y)
add("panel_dk", np.concatenate([quad(q4(0, 3.07), q4(Lw, 3.07), q4(Lw, 3.07, -.2), q4(0, 3.07, -.2)), quad(q4(0, 3.07, -.2), q4(Lw, 3.07, -.2), q4(Lw, 1.5, -.2), q4(0, 1.5, -.2)), quad(q4(Lw, 3.07), q4(Lw, 3.07, -.2), q4(Lw, 1.5, -.2), q4(Lw, 1.5))]), N)
add("render_white", np.concatenate([quad(q4(1.0, -1.35, -3.2), q4(3.7, -1.35, -3.2), q4(3.7, 1.1, -3.2), q4(1.0, 1.1, -3.2)), quad(q4(1.0, 1.1, -.2), q4(3.7, 1.1, -.2), q4(3.7, 1.1, -3.2), q4(1.0, 1.1, -3.2))] + [quad(q4(s, -1.35, -.2), q4(s, -1.35, -3.2), q4(s, 1.1, -3.2), q4(s, 1.1, -.2)) for s in (1.0, 3.7)] + [quad(q4(1.0, -1.35, -.2), q4(1.55, -1.35, -.2), q4(1.55, 1.1, -.2), q4(1.0, 1.1, -.2)), quad(q4(3.2, -1.35, -.2), q4(3.7, -1.35, -.2), q4(3.7, 1.1, -.2), q4(3.2, 1.1, -.2))]), N); add("conc_grey", quad(q4(1.0, -1.35, .3), q4(3.7, -1.35, .3), q4(3.7, -1.35, -3.2), q4(1.0, -1.35, -3.2)), N)
YF = [tuple(fp(-31.3, 25.95)), (85.5, 71.0), (86.9, 68.0), (87.1, 63.9)]; bars(YF, LR, 2.75, "bar_teal", N, -.4, .13, .013); bars([(87.1, 63.9), (88.1, 61.9)], LR, 2.6, "bar_teal", N, 0., .12, .013, 2.3); bars([(88.1, 61.9), (90.0, 62.2), (92.4, 61.8), (94.6, 60.4), (96.1, 58.2), (97.0, 55.6), (97.5, 52.4), (97.4, 50.6), (96.5, 47.6), (95.9, 47.9)], LR, 2.2, "bar_teal", N, 0., .13, .012)
# the shade cloth on the practice ground's south fence
for q in (dens(AP([(105.0, 44.0), (122.9, 47.9)], -3.), 3.4), dens(AP([(122.9, 47.9), (132.2, 43.4)], -3.), 3.4)):
    o_ = unit3(np.array([-(q[-1] - q[0])[1], (q[-1] - q[0])[0]])) * .06; add("shade_green", np.concatenate([quad(xyz(a + o_, RY(*a) + .05), xyz(b + o_, RY(*b) + .05), xyz(b + o_, RY(*b) + 3.05), xyz(a + o_, RY(*a) + 3.05)) for a, b in zip(q[:-1], q[1:])]), "practice_east"); add("bar_black", np.concatenate([tube(xyz(p, RY(*p) - .1), xyz(p, RY(*p) + 3.1), .035, .035, 6) for p in q]), "practice_east")
# the lamp pole at the top of the bank with its basket, three lamps and two loudspeakers; the vane: the gold thylacine on its frame, red compass arms, a white pole
N = "bank_poles"; b_ = np.array([91.2, 1.4]); y0 = LY(*b_) - .3; X_, Z_, U_ = np.array([1., 0, 0]), np.array([0, 0, 1.]), np.array([0, 1., 0]); V = [tube(xyz(b_, y0), xyz(b_, 22.6), .24, .11, 10)] + [beam(xyz(b_, y) - X_ * .2, xyz(b_, y) + X_ * .2, .02, .02) for y in np.arange(4.5, 21.5, .8)]; bq = lambda x, z, y: xyz(b_, y) + X_ * x + Z_ * z
for y in (21.5, 22.0, 22.6): V += [beam(bq(*p, y), bq(*q, y), .04, .04) for p, q in (((0, -.6), (1.3, -.6)), ((1.3, -.6), (1.3, .6)), ((1.3, .6), (0, .6)), ((0, .6), (0, -.6)))]
V += [beam(bq(x, z, 21.45), bq(x, z, 22.6), .04, .04) for x in (0, 1.3) for z in (-.6, .6)] + [box(bq(.65, 0, 21.47), X_ * .65, U_ * .03, Z_ * .6), beam(bq(0, -.9, 22.75), bq(0, .9, 22.75), .07, .07)]
for z in (-.8, 0, .8): c_ = bq(-.1, z, 22.95); d_ = unit3(np.array([-1, -.35, .25 * z])); V += [tube(c_ - d_ * .2, c_ + d_ * .22, .12, .3, 12)]; add("fence_wt", disc(c_ + d_ * .2, d_, .28, 12), N)
add("steel_galv", np.concatenate(V), N); add("board_dark", np.concatenate([box(bq(-.35, s * .42, 6.9), X_ * .2, U_ * .42 - X_ * .08, Z_ * .28) for s in (-1, 1)]), N)
v_ = np.array([94.7, 5.25]); y0 = LY(*v_) - .3; vq = lambda x, y, z=0.: xyz(v_, y) + X_ * x + Z_ * z; add("fence_wt", tube(vq(0, y0), vq(0, 12.25), .1, .08, 10), N); add("vane_red", np.concatenate([tube(vq(0, 11.42), vq(0, 11.54), .13, .13, 10)] + [beam(vq(0, 11.48), vq(0, 11.48) + a * .95, .04, .04) for a in (X_, -X_, Z_, -Z_)] + [box(vq(0, 11.48) + a * .98, np.abs(a) * .02 + (Z_ if abs(a[0]) > .5 else X_) * .1, U_ * .12, a * .02) for a in (X_, -X_, Z_, -Z_)]), N)
add("board_dark", np.concatenate([beam(vq(-.8, y), vq(.8, y), .04, .04) for y in (12.25, 12.55)] + [beam(vq(x, 12.25), vq(x, 12.55), .04, .04) for x in (-.8, -.4, 0, .4, .8)] + [poly([vq(.8, 12.22), vq(1.02, 12.4), vq(.8, 12.58)])]), N)
TH = [(-.78, .52), (-.6, .56), (-.42, .62), (-.1, .6), (.16, .62), (.3, .72), (.38, .86), (.5, .88), (.66, .78), (.64, .72), (.48, .7), (.4, .58), (.34, .46), (.36, .22), (.42, 0), (.34, 0), (.26, .22), (.2, .36), (.18, .2), (.12, 0), (.04, 0), (.08, .22), (.06, .38), (-.2, .36), (-.3, .34), (-.34, .2), (-.28, 0), (-.36, 0), (-.44, .2), (-.44, .34), (-.52, .2), (-.52, 0), (-.6, 0), (-.6, .22), (-.54, .42), (-.6, .5), (-.76, .46)]
add("vane_gold", np.concatenate([poly([vq(x, y + 12.57, z) for x, y in TH]) for z in (-.025, .025)] + [quad(vq(a[0], a[1] + 12.57, -.025), vq(b[0], b[1] + 12.57, -.025), vq(b[0], b[1] + 12.57, .025), vq(a[0], a[1] + 12.57, .025)) for a, b in zip(TH, TH[1:] + TH[:1])]), N)
# ------------------------------------------------------------------ the land round the ground, painted: surfaces read off the aerial as flat classes (land_classes.png), then every kerb, court, lawn and car park beside the ground by its own outline
HERE_ = os.path.dirname(os.path.abspath(CLASSES)); K_ = np.asarray(Image.open(CLASSES)); MP = 2048 / 768.; SS_ = 2
PAL = np.array([(98, 98, 101), (116, 116, 117), (164, 160, 151), (90, 106, 58), (106, 111, 68), (144, 129, 98), (110, 94, 74), (84, 84, 60), (214, 196, 156), (178, 164, 138), (102, 102, 105), (60, 110, 124)], float)
FAR = np.asarray(Image.open(os.path.join(ASSETS, "surrounds.webp")).convert("RGB").crop((640, 640, 1408, 1408)).resize((2048, 2048), Image.BICUBIC)).astype(float)
lay = PAL[K_]
lay = np.asarray(Image.fromarray(np.uint8(lay)).filter(ImageFilter.GaussianBlur(.8))).astype(float)
sea_ = np.asarray(Image.fromarray(np.uint8((K_ == 11) | (K_ == 8)) * 255).filter(ImageFilter.GaussianBlur(3))) / 255.; lay = lay * (1 - sea_[..., None]) + FAR * sea_[..., None]
cv_ = Image.fromarray(np.uint8(lay.clip(0, 255))).resize((2048 * SS_, 2048 * SS_), Image.BICUBIC); dr = ImageDraw.Draw(cv_); MX = lambda p: [((q[0] + 384) * MP * SS_, (q[1] + 384) * MP * SS_) for q in p]
def pg(pts, col, h=-3.): dr.polygon(MX(air(np.array(pts, float), h)), fill=tuple(col))
def ln_(pts, w, col, h=-3.): q = MX(air(np.array(pts, float), h)); dr.line(q, fill=tuple(col), width=max(1, int(round(w * MP * SS_))), joint="curve"); [dr.ellipse([x - w * MP * SS_ / 2, y - w * MP * SS_ / 2, x + w * MP * SS_ / 2, y + w * MP * SS_ / 2], fill=tuple(col)) for x, y in q]
VERGE_ = (104, 124, 70)      # photo 09
ASPH, ROAD_, CONC, LAWN, DRY, MULCH, PATH_, TURF_, WHITE_, LEAF = (96, 96, 99), (102, 102, 105), (170, 165, 155), (90, 106, 58), (140, 128, 92), (104, 90, 70), (182, 170, 146), (92, 84, 64), (214, 214, 210), (84, 84, 60)
# the hill garden's street side, the access road and its path to the south car park, the gate's forecourt
pg([(104, -49), (112, -45.5), (113, -34), (107.5, -34.5), (104, -40)], LEAF); pg([(112, -46), (119, -43), (122.5, -36), (115, -34.2)], (112, 86, 70))
pg([(108.5, -47.5), (112.5, -46), (112.8, -36), (125, -33.2), (125.4, -28.6), (122.9, -21.4), (113.6, -22.5), (113, -20.5), (110, 0), (107.3, 9), (106.4, 26), (103.8, 39), (101.9, 50), (98.6, 62.6), (90, 66), (88, 60), (97, 52), (98.6, 40), (100.2, 26), (100.6, 9), (101.5, 0), (103.8, -10), (105, -20), (105, -30), (104.6, -40), (103.6, -48)], ASPH)
pg([(107.6, -34.5), (113.4, -34.6), (111, -37.2), (103.8, -44)], (100, 108, 66)); pg([(109.7, -20), (113.6, -21.8), (110.5, 0), (109, 5), (104.8, 5), (107.6, -8)], (96, 124, 50)); pg([(104.3, 5), (109, 5), (108.6, 10), (103.6, 13)], (118, 122, 108))
pg([(121, 48), (132.5, 44.6), (142, 46), (145.5, 81.5), (130, 85), (121, 87), (119.6, 79), (116.6, 72), (111, 67)], VERGE_)
ln_([(97.4, 61.5), (103.6, 64.3), (110.7, 69.3), (115.7, 73.6), (119.3, 83.6), (120, 89.3)], 2.2, (150, 140, 124))
# the practice ground: pitches cut north and south of a dry square, the concrete pad with its covers
pg([(113.2, -20.7), (141.8, -18.4), (138.4, 5), (132.4, 43.4), (122.9, 47.9), (104.4, 44.2), (108.2, 21), (110.3, -1.2)], (138, 140, 82))
def pitches(a, b, c, d, n, cols):      # stripes between the edges a..b and d..c
    a, b, c, d = (np.array(q, float) for q in (a, b, c, d))
    for i in range(n): u, v = i / n, (i + 1) / n; pg([a + (b - a) * u, a + (b - a) * v, d + (c - d) * v, d + (c - d) * u], cols[i % len(cols)])
pitches((112.9, -18.8), (135.2, -17.4), (131.8, 3.6), (110.8, .8), 9, [(126, 112, 82), (84, 96, 50), (130, 116, 88), (74, 84, 46)]); pitches((107.9, 22.2), (132.8, 26.4), (131.2, 42.8), (105.6, 43.0), 9, [(84, 96, 50), (112, 98, 74), (88, 100, 52), (120, 104, 80)]); pg([(135.4, -18.6), (141.4, -18), (138.4, 4.9), (132.0, 4.6)], CONC)
# the car park south of the oval and the one in the west, their bays marked
def bays(a, b, dp, n, side, col=WHITE_):
    a, b = np.array(a, float), np.array(b, float); e = unit3(b - a); o = np.array([-e[1], e[0]]) * side * dp
    for i in range(n + 1): p = a + (b - a) * i / n; ln_([p, p + o], .12, col)
pg([(66.5, 99), (130, 86), (147, 82.5), (149, 88.5), (133, 93.5), (134, 99), (77, 112)], ASPH, -5.); bays((70, 99.2), (128, 87.4), 5.2, 22, 1); bays((77, 110.6), (131, 98.6), 5.2, 20, -1); pg([(110, 101.5), (116.5, 100), (118, 106), (112, 107.5)], (178, 150, 122), -5.)
pg([(-150.5, 59), (-137.5, 62.2), (-155.5, 109), (-168, 104.5)], ASPH, -4.); bays((-149.6, 61), (-166.4, 103.6), 5., 17, -1); bays((-138.6, 63.8), (-155.8, 107.6), 5., 17, 1); ln_([(-135.6, 48), (-133.4, 60), (-136.6, 68), (-153, 110), (-157, 121)], 3., PATH_, -4.)
# the paved corner below the club building's stair, its yellow warning strip along the foot of the steps
pg([(-150, 16), (-138, 14), (-134.5, 20), (-141.5, 28.6), (-141.6, 40), (-134, 46), (-131, 50), (-133, 58), (-142, 56), (-147, 46), (-152.5, 34)], (158, 154, 146), -3.6)
tq = np.array([cp(u, v) for u, v in FOOT]); fo = np.array([[-1., 0]] * 5 + [[-.8, -.6], [-.5, -.86], [-.5, -.86], [-.5, -.86]]); fo = np.array([CE * a + CN * b for a, b in fo]); dr.polygon(MX(np.r_[tq + fo * .15, (tq + fo * .8)[::-1]]), fill=(206, 168, 84))
# the main gate's forecourt on Derwent Street; footpaths and nature strips of both streets
pg([(-73.5, -111), (-62.5, -116.4), (-52, -114.6), (-55, -121.5), (-66, -126), (-80, -127), (-84, -121), (-80.6, -115.6)], (110, 109, 110), 1.6); ln_([(-86.5, -118), (-98, -92), (-108, -68), (-116, -48), (-124.5, -28), (-133, -8), (-140, 9), (-147, 24)], 2., (158, 153, 143), 0.)
ln_([(-44, -121), (-20, -109.5), (0, -101), (22, -91.4), (46, -81), (66, -71.5), (90, -61.4), (112, -52), (133, -43.6)], 1.8, (150, 145, 136), 0.)
NR_ = np.asarray(cv_.resize((2048, 2048), Image.LANCZOS)).astype(float) * (1 + noise(2048, 2048, 1., 1.2)[..., None] / 34. + noise(2048, 2048, 1., 14)[..., None] / 22.)
xx = abs(np.arange(2048) + .5 - 1024) * .375; e_ = np.maximum(xx[None], xx[:, None]); w = sstep((e_ - 300) / 78)[..., None]; NR_ = NR_ * (1 - w) + FAR * w; Image.fromarray(np.uint8(NR_.clip(0, 255))).save(os.path.join(OUT, "surrounds_near.webp"), quality=88, method=6)
# where the painted land starts: just inside the ground's own edge, by angle
IA = []
for a_ in np.radians(np.arange(0, 360, 1.)):
    r_ = shapely.LineString([(0, 0), (400 * np.cos(a_), 400 * np.sin(a_))]).intersection(SITE.exterior); IA.append(min(np.hypot(*q) for q in shapely.get_coordinates(r_)))
print("inner_by_angle", ", ".join("%.1f" % v for v in IA)); json.dump([round(float(v), 1) for v in IA], open(os.path.join(OUT, "inner.json"), "w"))
# ------------------------------------------------------------------ the trees: the measured crowns, less any that stood on the new floors, more the big ones the photos and the aerial show; each its own green
TR = np.fromfile(TREES, "<f4").reshape(-1, 5); pt = shapely.points(TR[:, 0], TR[:, 1]); HARD = SITE.difference(unary_union([SCRUB, *BEDS, GP([(-107, -45.5), (-89, -62), (-92, -80), (-97, -83), (-89, -103), (-80.5, -115.2), (-76, -104), (-84, -88), (-86, -76), (-88, -62), (-98, -43)]), RED])).buffer(.6)
HARD = unary_union([HARD, clubp.buffer(1.2), stairp.buffer(2), GP([(113.2, -20.7), (138.4, -18.4), (136, 5), (132.4, 43.4), (122.9, 46.5), (106, 43), (109.2, 21), (110.8, -1.2)], -3.), GP([(108, -47), (112.8, -45), (114.8, -34), (114.8, -22), (110, 0), (106, 26), (101.9, 50), (98.6, 40), (100.6, 9), (105, -20)], -3.), LineString([(114.1, -34.6), (103.6, -43.9)]).buffer(1.)])
TR[np.hypot(TR[:, 0] - 98.5, TR[:, 1] + 27.5) < .3] = (98.3, -23.6, 7.4, 2.1, .7)      # photo 01: the slim gold crown stands left of the board, and only low green in front of it
m_ = np.hypot(TR[:, 0] - 102.5, TR[:, 1] + 29.5) < .3; TR[m_, 2] = 5.2; TR[m_, 3] = 2.; m_ = np.hypot(TR[:, 0] - 102.5, TR[:, 1] + 33.5) < .3; TR[m_, 2] = 5.; TR[m_, 3] = 2.; m_ = np.hypot(TR[:, 0] - 100.5, TR[:, 1] + 31.5) < .3; TR[m_, 2] = 4.2; TR[np.hypot(TR[:, 0] - 132.5, TR[:, 1] + 34.5) < .3, 3] = 5.; GATE_ = shapely.Point(126.4, -32).buffer(4.6)      # nothing grows where photo 01 was taken from, nor hangs over it
ROOF_ = (185., 197., .051)
def over_roof():      # behind the members' stand no crown shows over the roof (Blundstonearena240422.jpg): each no higher than the line from that seat over the roof's edge
    e = np.array([82.16, 3.44, -24.15]); d = np.hypot(TR[:, 0] - e[0], TR[:, 1] - e[2]); a = np.degrees(np.arctan2(TR[:, 1] - e[2], TR[:, 0] - e[0])) % 360; m = (a > ROOF_[0]) & (a < ROOF_[1]) & (d < 260) & (d > 150); top = e[1] + d * ROOF_[2] - land(TR[:, 0], TR[:, 1]); q = m & (TR[:, 2] > top); print("crowns lowered behind the members' roof", int(q.sum()), TR[q & (TR[:, 2] > top + 3)].round(1).tolist()); TR[q, 2] = np.maximum(top[q], 3.); TR[q, 3] = np.minimum(TR[q, 3], TR[q, 2] * .42)
over_roof()
HARD = unary_union([HARD, GATE_]); bad = shapely.contains(HARD, pt) & ((TR[:, 3] <= 3.5) | shapely.contains(unary_union([stands, clubp, flo]).buffer(1.), pt)); print("trees taken off the floors", int(bad.sum()), TR[bad & (TR[:, 3] > 3.5)].round(1).tolist()); TR = TR[~bad]
NEW = np.array([(-68.5, -107.5, 12.5, 3.6, .55), (97.6, -14.6, 9.6, 4.4, .2), (98.4, -6.4, 9.5, 3.8, .3), (97.2, 1.2, 7.5, 2.8, .6), (121.7, -39, 7., 3.4, .4), (115, -43.6, 6., 2.3, .4), (82.4, 84.4, 13., 4.6, .1), (55.5, -66.5, 7., 3.6, .5), (101.8, -9., 6.5, 2.6, .7)]); TR = np.r_[TR, NEW].astype("<f4"); TR.tofile(os.path.join(OUT, "trees.bin"))
rg = np.random.default_rng(5); lin_ = lambda c: np.where(np.asarray(c, float) / 255 <= .04045, np.asarray(c, float) / 255 / 12.92, ((np.asarray(c, float) / 255 + .055) / 1.055) ** 2.4); KI = np.array([(60, 65, 44), (51, 60, 38), (40, 50, 34)]); fz = rg.normal(0, 1, (len(TR),))
g_ = rg.random((96, 96)); at_ = lambda p, q: g_[p % 96, q % 96]; u_, v_ = TR[:, 0] / 45. + 48, TR[:, 1] / 45. + 48; ii, jj = np.floor(u_).astype(int), np.floor(v_).astype(int); u_, v_ = u_ - ii, v_ - jj; nn = (at_(ii, jj) * (1 - u_) + at_(ii + 1, jj) * u_) * (1 - v_) + (at_(ii, jj + 1) * (1 - u_) + at_(ii + 1, jj + 1) * u_) * v_ + .12 * fz
kd = np.searchsorted([.5, .8], np.argsort(np.argsort(nn)) / len(nn)); big = (TR[:, 2] > 15) & (np.hypot(TR[:, 0], TR[:, 1]) < 190); kd[big] = 2; cl = lin_(KI)[kd]
AUT = [((97.6, -14.6), 2.5), ((98.4, -6.4), 1.), ((71.5, -58), 9.), ((98.3, -23.6), .5)]      # the garden's russet crowns (photo 01, the aerial)
for c_, r_ in AUT: m_ = (np.hypot(TR[:, 0] - c_[0], TR[:, 1] - c_[1]) < r_); cl[m_] = lin_((106, 93, 68)) if r_ < 6 else cl[m_] * .6 + lin_((78, 76, 54)) * .4
for c_, r_, q in (((98.4, -6.4), 1., (92, 92, 56)), ((97.2, 1.2), 1., (74, 80, 50)), ((101.8, -9), 1., (84, 86, 52)), ((102.5, -29.5), 1., (66, 76, 46)), ((102.5, -26.5), 1., (72, 82, 50))): cl[np.hypot(TR[:, 0] - c_[0], TR[:, 1] - c_[1]) < r_] = lin_(q)      # and the greens and half-turned crowns among them
for c_, r_ in (((-50.7, -109.3), 7.5), ((-68.5, -107.5), 1.)): m_ = np.hypot(TR[:, 0] - c_[0], TR[:, 1] - c_[1]) < r_; cl[m_] = lin_((66, 70, 46))
for c_, r_ in (((-37.9, -109.3), 7.), ((-80.7, -107), 9.), ((-83, -97), 8.), ((-96, -64), 7.), ((134, -33), 10.), ((84, 80), 13.), ((104, 73), 8.)): m_ = np.hypot(TR[:, 0] - c_[0], TR[:, 1] - c_[1]) < r_; cl[m_] = lin_((38, 48, 32))
cl = cl * rg.uniform(.86, 1.16, (len(TR), 1)) * (1 + rg.normal(0, .03, (len(TR), 3))); cl.astype("<f4").tofile(os.path.join(OUT, "trees_col.bin")); print("trees", len(TR))


# ------------------------------------------------------------------ no chair where nobody could sit: 2 m clear above its tread, and a neighbour beside it
TV = np.concatenate([p.V[p.keep] for p in k.prims if p.keep.any()] + [np.asarray(v[0], float) for vs in k.new.values() for v in vs]).astype(float); TV = TV[np.abs(np.cross(TV[:, 1] - TV[:, 0], TV[:, 2] - TV[:, 0])[:, 1]) > 1e-4]
lo_, hi_ = TV[..., ::2].min(1), TV[..., ::2].max(1); G_ = {}
for i in range(len(TV)):
    a, b = np.floor(lo_[i]).astype(int), np.floor(hi_[i]).astype(int)
    if (b - a).max() < 80: [G_.setdefault((x, z), []).append(i) for x in range(a[0], b[0] + 1) for z in range(a[1], b[1] + 1)]
def overhead(p):
    c = G_.get((int(np.floor(p[0])), int(np.floor(p[2]))), []); T = TV[c]
    if not len(T): return 99.
    a, b, c_ = T[:, 0], T[:, 1], T[:, 2]; d = (b[:, 2] - c_[:, 2]) * (a[:, 0] - c_[:, 0]) + (c_[:, 0] - b[:, 0]) * (a[:, 2] - c_[:, 2]); u = ((b[:, 2] - c_[:, 2]) * (p[0] - c_[:, 0]) + (c_[:, 0] - b[:, 0]) * (p[2] - c_[:, 2])) / d; v = ((c_[:, 2] - a[:, 2]) * (p[0] - c_[:, 0]) + (a[:, 0] - c_[:, 0]) * (p[2] - c_[:, 2])) / d; m = (u >= 0) & (v >= 0) & (u + v <= 1); y = (u * a[:, 1] + v * b[:, 1] + (1 - u - v) * c_[:, 1])[m] - p[1]; y = y[y > .06]; return y.min() if len(y) else 99.
off = 0
for c_ in list(SEATS): q = [s for s in SEATS[c_] if overhead((s[3], s[7], s[11])) >= 2.06]; off += len(SEATS[c_]) - len(q); SEATS[c_] = q
POST = [(-83.99, -33.12), (-83.83, -34.1), (-83.57, -35.58), (-84.88, -32.76), (-85.6, -33.45), (-64.18, 37.76), (-64.64, 36.87), (16.68, -89.41), (42.87, -75.63), (-55.42, 79.63), (-55.78, 79.28), (-75.7, 53.79), (-82.87, 40.13), (-94.87, -6.38)]      # where a post or a wall end stands in the row
for c_ in list(SEATS): q = [s for s in SEATS[c_] if min(abs(s[3] - x) + abs(s[11] - z) for x, z in POST) > .08]; off += len(SEATS[c_]) - len(q); SEATS[c_] = q
al = np.array([(s[3], s[7], s[11]) for c_ in SEATS for s in SEATS[c_]]); tr_ = cKDTree(al)
for c_ in list(SEATS): q = [s for s in SEATS[c_] if len(tr_.query_ball_point((s[3], s[7], s[11]), .98)) > 1]; off += len(SEATS[c_]) - len(q); SEATS[c_] = q
print("chairs left out under something", off, {c_: len(v) for c_, v in SEATS.items()})


# ------------------------------------------------------------------ out
# fewer draw calls: the small nodes of one part of the ground go into one node (one mesh a material); the live screens stay on their own
GRP = {"boon_stand": ("boon_sign", "boon_media", "boon_roof", "boon_street", "junction"), "ponting_stand": ("ponting_roof",), "members": ("media_centre", "clock_cage", "clock_block"), "north_east_stand": ("north_east_roof", "ne_board"),
       "site_works": ("bank_poles", "practice_east", "practice_west", "gates", "west_canopy", "club", "hill_rails", "site_walls", "street_fence", "se_board"), "hill_rows": ("fence",)}
GT = {b: a for a, v in GRP.items() for b in v}; new_ = {}
for (n_, m_, h_), v in k.new.items(): new_.setdefault((GT.get(n_, n_) if m_ != "screen" else n_, m_, h_), []).extend(v)
k.new = new_
# the pale paints burnt out to plain white in the day's sun (sunlit concrete 255; photos 04 and 05: 208 207 207 and 213 207 190). By day they carry BEL_DAY of their paint,
# and their names' first part tells the game to give it back under the night lights (GroundModels.BEL_DAY, night_tint: the same numbers)
BEL_DAY = {"bel_": (.475, .525, .63), "belh_": (.69, .725, .79), "belw_": (.26, .295, .37)}      # belw_: the street walls that face the afternoon sun square on
PALE = {"belw_": "precast_s cream_g4 board_white_g4 name_ninja_w".split(), "bel_": "precast cream render_white roof_white roof_flat roof_fascia steel_white tower fence_wt board_white clock_face skin_silver skin_silver2 ribbed_blue".split(),
        "belh_": "tread riser conc_grey conc_pale beige clad_grey tan_sheet name_ponting name_boon poly_sheet vom_conc name_ninja_d mark_cream name_ne".split()}
k.save(os.path.join(OUT, "bellerive.glb"))
for c_ in sorted(SEATS):
    a = np.array(SEATS.get(c_, np.zeros((0, 12))), "<f4").reshape(-1, 12); f_ = os.path.join(OUT, "seats_%s.bin" % c_)
    if len(a): a.tofile(f_)
    print(c_, len(a))
print("seats", sum(len(v) for v in SEATS.values()), "triangles", sum(int(p.keep.sum()) for p in k.prims) + sum(len(v[0]) for vs in k.new.values() for v in vs))

def slim(path):
    """Leave out the paints and pictures no face uses any more."""
    b = open(path, "rb").read(); n = int.from_bytes(b[12:16], "little"); j = json.loads(b[20:20 + n]); bin_ = b[28 + n:]
    def slots(x): return [v for q, v in x.items() if q.endswith("Texture") and isinstance(v, dict)] + [w for v in x.values() if isinstance(v, dict) for w in slots(v)] if isinstance(x, dict) else []
    def keep(name, used): u = sorted(used); j[name] = [j[name][i] for i in u]; return {a: i for i, a in enumerate(u)}
    for m in j["materials"]:
        for a, names in PALE.items():
            if m["name"] in names: q = m.setdefault("pbrMetallicRoughness", {}); c = q.get("baseColorFactor", [1., 1., 1., 1.]); q["baseColorFactor"] = [c[i] * BEL_DAY[a][i] for i in range(3)] + [c[3]]; m["name"] = a + m["name"]; break
    pr = [p for m in j["meshes"] for p in m["primitives"]]; mm = keep("materials", {p["material"] for p in pr if "material" in p})
    for p in pr:
        if "material" in p: p["material"] = mm[p["material"]]
    sl = [s for m in j["materials"] for s in slots(m)]; tm = keep("textures", {s["index"] for s in sl})
    for s in {id(s): s for s in sl}.values(): s["index"] = tm[s["index"]]
    im = keep("images", {t["source"] for t in j["textures"]}); out = bytearray()
    for t in j["textures"]: t["source"] = im[t["source"]]
    refs = [a for a in j["accessors"] if "bufferView" in a] + j["images"]; vm = keep("bufferViews", {r["bufferView"] for r in refs})
    for r in refs: r["bufferView"] = vm[r["bufferView"]]
    for v in j["bufferViews"]:
        while len(out) % 4: out.append(0)
        o = v.get("byteOffset", 0); v["byteOffset"] = len(out); out += bin_[o:o + v["byteLength"]]
    while len(out) % 4: out.append(0)
    j["buffers"] = [dict(byteLength=len(out))]; s = json.dumps(j, separators=(",", ":")).encode(); s += b" " * (-len(s) % 4)
    with open(path, "wb") as f: f.write(b"glTF" + b"".join(int(x).to_bytes(4, "little") for x in (2, 28 + len(s) + len(out), len(s))) + b"JSON" + s + len(out).to_bytes(4, "little") + b"BIN\0" + bytes(out))
    print("file", len(b) >> 20, "->", os.path.getsize(path) >> 20, "MB;", len(j["materials"]), "paints,", len(j["images"]), "pictures")


slim(os.path.join(OUT, "bellerive.glb"))

# every face looks the way its own light says (tools/grounds/face_right.py)
import face_right
print("faces turned", face_right.fix(os.path.join(OUT, "bellerive.glb")))
