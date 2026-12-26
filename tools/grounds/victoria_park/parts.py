"""Victoria Park, Abbotsford, as it stands in 2026: the shapes, paints and measured lines every part of the build uses.

Model metres: x east, y up, z south of 37.7981 S 144.9965 E; y 0 is the turf at the goals. Measured off the satellite pictures (0.075 m a pixel) and
thirteen of the 2026 photographs on Wikimedia Commons ("Victoria Park Abbotsford 2026 N"), their cameras solved together to 1 to 4 pixels.
"""
import io, os, struct, sys
import numpy as np, shapely
from PIL import Image, ImageDraw, ImageFont
from shapely.geometry import LineString, Point, Polygon, box as rect
from shapely.ops import unary_union
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE)]
from glbkit import Kit, quad, box, beam, tube, pipe
UP = np.array([0, 1., 0])


def empty(path):
    """A glb with nothing in it, for Kit to start from."""
    s = b'{"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":[]}],"nodes":[],"meshes":[],"materials":[],"accessors":[],"bufferViews":[],"buffers":[{"byteLength":4}]}'; s += b" " * (-len(s) % 4)
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 32 + len(s)) + struct.pack("<II", len(s), 0x4E4F534A) + s + struct.pack("<II", 4, 0x004E4942) + b"\0" * 4); return path


# ------------------------------------------------------------------------------------------------ paints
def png(a): f = io.BytesIO(); (a if isinstance(a, Image.Image) else Image.fromarray(np.clip(a, 0, 255).astype("u1"))).save(f, "PNG"); return f.getvalue()
def noise(n, m, seed):
    r = np.random.default_rng(seed).random((m, m)); s = np.arange(n) * m / n; i = s.astype(int); t = s - i; t = t * t * (3 - 2 * t); a = lambda p, q: r[np.ix_(p % m, q % m)]
    return (a(i, i) * (1 - t) + a(i, i + 1) * t) * (1 - t)[:, None] + (a(i + 1, i) * (1 - t) + a(i + 1, i + 1) * t) * t[:, None]
def grain(col, amp, sizes, n=256, seed=1, spread=(1, 1, 1)):
    a = sum((noise(n, m, seed + j) - .5) * w for j, (m, w) in enumerate(sizes)); return np.asarray(col, float) * (1 + amp * (a / a.std())[:, :, None] * np.asarray(spread))
def bricks(col, n=512, across=8, seed=3, amp=.06):
    """Bricks 230 x 86 mm with their joints: a tile of 1.84 m, 8 long and 21 deep."""
    r = np.random.default_rng(seed); a = np.zeros((n, n, 3)); rows = 20; w = n // across
    for i in range(rows):
        y0, y1 = i * n // rows, (i + 1) * n // rows
        for j in range(across):
            x = j * w + (i % 2) * w // 2; c = np.asarray(col, float) * (1 + amp * r.normal()) * (1 + .03 * r.normal(size=3)); xs = np.arange(x, x + w) % n; a[y0:y1, xs] = c; m = .45 * np.asarray(col) + .55 * np.array([188., 176, 160]); a[y0:y0 + 3, xs] = m; a[y0:y1, xs[:3]] = m      # pale mortar on all four sides (photo 39) * 1.2; a[y0:y1, xs[:3]] = m * joint[0] * 1.2
    return a * (1 + .05 * (noise(n, 128, seed) - .5)[:, :, None] * 2)
def ribs(col, n=256, across=8, dark=.80, light=1.06, amp=.03, seed=5):
    """Corrugated or ribbed sheet: the ribs run up the picture."""
    x = np.arange(n) * across / n; s = .5 + .5 * np.cos(2 * np.pi * x); return np.asarray(col, float) * (dark + (light - dark) * s)[None, :, None] * (1 + amp * (noise(n, 6, seed) - .5)[:, :, None] * 4)
def boards(col, n=256, across=8, seed=7, amp=.05, joint=.55, vert=True):
    r = np.random.default_rng(seed); a = np.zeros((n, n, 3)); w = n // across
    for j in range(across): a[:, j * w:(j + 1) * w] = np.asarray(col, float) * (1 + amp * r.normal())
    for j in range(across): a[:, j * w:j * w + 2] *= joint
    a = a * (1 + .05 * (noise(n, 24, seed) - .5)[:, :, None] * 2); return a if vert else a.transpose(1, 0, 2)
def meshpic(n=128, across=8, w=1.6, col=(176, 180, 182)):
    """Chain mesh: diamonds, see-through between the wires."""
    S = 4; im = Image.new("RGBA", (n * S, n * S), col + (0,)); d = ImageDraw.Draw(im); p = n * S // across
    for i in range(-across, across * 2): d.line([(i * p, 0), (i * p + n * S, n * S)], fill=col + (255,), width=int(w * S)); d.line([(i * p, n * S), (i * p + n * S, 0)], fill=col + (255,), width=int(w * S))
    return im.resize((n, n), Image.LANCZOS)
def netpic(n=128, across=16, col=(96, 100, 104)):
    S = 4; im = Image.new("RGBA", (n * S, n * S), col + (0,)); d = ImageDraw.Draw(im); p = n * S // across
    for i in range(across + 1): d.line([(i * p, 0), (i * p, n * S)], fill=col + (255,), width=3); d.line([(0, i * p), (n * S, i * p)], fill=col + (255,), width=3)
    return im.resize((n, n), Image.LANCZOS)
FONT = "C:/Windows/Fonts/"
def stars(n=5):
    im = Image.new("RGB", (n * 200, 110), (236, 236, 232)); d = ImageDraw.Draw(im); f = ImageFont.truetype(FONT + "arialbd.ttf", 30)
    for i in range(n):
        c = i * 200 + 100; q = [(c + (26 if j % 2 == 0 else 11) * np.sin(np.pi * j / 5), 36 - (26 if j % 2 == 0 else 11) * np.cos(np.pi * j / 5)) for j in range(10)]; d.polygon(q, fill=(26, 28, 34)); d.text((c, 84), "BLUESTAR", font=f, fill=(26, 28, 34), anchor="mm")
    return im
def words(t, col, bg=None, font="arialbd.ttf", px=96, pad=.12, squash=1.0):
    f = ImageFont.truetype(FONT + font, px); b = f.getbbox(t); w, h = b[2] - b[0], b[3] - b[1]; p = int(h * pad)
    im = Image.new("RGBA", (w + 2 * p, h + 2 * p), tuple(bg or col) + ((255,) if bg else (0,))); ImageDraw.Draw(im).text((p - b[0], p - b[1]), t, font=f, fill=tuple(col) + (255,))
    return im.resize((max(8, int(im.width * squash)), im.height), Image.LANCZOS)


class Model(Kit):
    """A Kit whose paints carry the size of their picture in metres, with walls, floors and swept shapes on top."""
    def __init__(self, tmp): super().__init__(empty(tmp)); self.size = {}; self.node = "stand"
    def P(self, name, col=(255, 255, 255), rough=.85, tex=None, size=1.0, **kw): self.size[name] = size; self.paint(name, col, rough, tex=None if tex is None else png(tex), **kw)
    def put(self, m, V, uv=None, node=None):
        V = np.asarray(V, float).reshape(-1, 3, 3)
        if not len(V): return
        if uv is None:      # laid flat on the side it faces most
            n = np.abs(np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])); flat = (n[:, 1] > n[:, 0] + n[:, 2] - 1e-9) | (n[:, 1] > .8 * np.linalg.norm(n, axis=1))
            d = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])[:, [2, 0]] * [1, -1]; L = np.linalg.norm(d, axis=1, keepdims=True); d = np.where(L > 1e-9, d / np.maximum(L, 1e-9), [1, 0])
            wall = np.stack([V[:, :, 0] * d[:, None, 0] + V[:, :, 2] * d[:, None, 1], -V[:, :, 1]], 2); uv = np.where(flat[:, None, None], V[:, :, [0, 2]], wall)
        self.add(m, V, uv / self.size.get(m, 1.0), node or self.node)
    def wall(self, m, a, b, y0, y1, node=None, y0b=None, y1b=None):
        """An upright sheet from plan point a to b, from y0 to y1 (y0b, y1b at b)."""
        a, b = np.asarray(a, float), np.asarray(b, float); L = np.hypot(*(b - a)); y0b = y0 if y0b is None else y0b; y1b = y1 if y1b is None else y1b; z = self.size.get(m, 1.0)
        self.add(m, quad((a[0], y0, a[1]), (b[0], y0b, b[1]), (b[0], y1b, b[1]), (a[0], y1, a[1])), np.array([[[0, -y0], [L, -y0b], [L, -y1b]], [[0, -y0], [L, -y1b], [0, -y1]]]) / z, node or self.node)
    def block(self, m, a, b, w, y0, y1, node=None, y1b=None, top=None):
        """A wall w thick on the line a to b, with its top and both ends; top another paint for its top."""
        a, b = np.asarray(a, float), np.asarray(b, float); d = (b - a) / np.hypot(*(b - a)); n = np.array([-d[1], d[0]]) * w / 2; y1b = y1 if y1b is None else y1b
        for p, q, s, t in ((a + n, b + n, y1, y1b), (b - n, a - n, y1b, y1)): self.wall(m, p, q, y0, s, node, y1b=t)
        self.wall(m, a - n, a + n, y0, y1, node); self.wall(m, b + n, b - n, y0, y1b, node); f = lambda p, y: (p[0], y, p[1])
        self.put(top or m, quad(f(a - n, y1), f(a + n, y1), f(b + n, y1b), f(b - n, y1b)), node=node)
    def floor(self, m, poly, y, node=None):
        """A flat shape at height y (y a number or a function of x, z)."""
        for q in polys(poly):
            for t in polys(shapely.constrained_delaunay_triangles(q)):
                r = np.array(t.exterior.coords)[:3]; u, v = r[1] - r[0], r[2] - r[0]; r = r[::-1] if u[0] * v[1] - u[1] * v[0] > 0 else r
                h = y(r[:, 0], r[:, 1]) if callable(y) else np.full(3, y); self.put(m, np.c_[r[:, 0], h, r[:, 1]][None], node=node)
    def sweep(self, m, at, S, prof, node=None, close=False):
        """A profile [(d, y), ...] carried along at(s, d) -> plan point for every s in S; the picture runs along the sweep and round the profile."""
        prof = [(float(d), float(y)) for d, y in prof]; z = self.size.get(m, 1.0); g = np.array([[(*at(s, d), y) for d, y in prof] for s in S])[:, :, [0, 2, 1]]; mid = len(prof) // 2
        along = np.r_[0, np.cumsum(np.linalg.norm(np.diff(g[:, mid], axis=0), axis=1))]; roll = np.r_[0, np.cumsum(np.linalg.norm(np.diff(g[len(S) // 2], axis=0), axis=1))]
        A, B, C, D = g[:-1, :-1], g[1:, :-1], g[1:, 1:], g[:-1, 1:]; i, j = np.meshgrid(np.arange(len(S) - 1), np.arange(len(prof) - 1), indexing="ij"); u = lambda a, b: np.stack([along[a], roll[b]], -1)
        V = np.concatenate([np.stack([A, B, C], 2), np.stack([A, C, D], 2)]).reshape(-1, 3, 3); T = np.concatenate([np.stack([u(i, j), u(i + 1, j), u(i + 1, j + 1)], 2), np.stack([u(i, j), u(i + 1, j + 1), u(i, j + 1)], 2)]).reshape(-1, 3, 2)
        self.add(m, V, T / z, node or self.node)
    def rail(self, pts, h=1.0, r=.024, gap=1.8, mids=(.5,), m="vp_galv", node="rails", foot=0.0, bars=None):
        """Posts and rails over the plan-and-floor points (x, y, z); bars: upright bars that far apart instead of the middle rails."""
        P = np.asarray(pts, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; n = max(1, int(round(L[-1] / gap))); t = np.linspace(0, L[-1], n + 1); Q = np.c_[[np.interp(t, L, P[:, i]) for i in range(3)]].T
        for q in Q: self.add(m, tube(q - UP * foot, q + UP * h, r, n=6), node=node)
        for f in [1.0, *([.12] if bars else mids)]: self.add(m, pipe(P + UP * h * f, r if f == 1 else r * .8, n=6), node=node)
        if bars:
            for a, b in zip(Q[:-1], Q[1:]):
                k = max(2, int(np.linalg.norm(b - a) / bars)); 
                for i in range(1, k): c = a + (b - a) * i / k; self.add(m, beam(c + UP * h * .12, c + UP * h, .016), node=node)
    def mesh(self, pts, y0, y1, m="vp_mesh", node="mesh"):
        """Chain mesh hung over the points (x, y, z) from y0 to y1 above them."""
        P = np.asarray(pts, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; z = self.size[m]
        for a, b, u, v in zip(P[:-1], P[1:], L[:-1], L[1:]): self.add(m, quad(a + UP * y0, b + UP * y0, b + UP * y1, a + UP * y1), np.array([[[u, y0], [v, y0], [v, y1]], [[u, y0], [v, y1], [u, y1]]]) / z, node)
    def sign(self, name, im, c, right, h, w=None, up=UP, node="signs", rough=.6, em=None):
        """A picture as a sheet centred on c, `right` the way its words run, h tall."""
        c, right, up = np.asarray(c, float), np.asarray(right, float), np.asarray(up, float); right = right / np.linalg.norm(right); w = w or h * im.width / im.height; a, b = right * w / 2, up * h / 2
        if name not in self.size: self.size[name] = 1.0; self.paint(name, tex=png(im), rough=rough, cut=im.mode == "RGBA" and im.getextrema()[3][0] < 255, em=em)
        self.add(name, quad(c - a - b, c + a - b, c + a + b, c - a + b), np.array([[[0, 1], [1, 1], [1, 0]], [[0, 1], [1, 0], [0, 0]]], float), node)


def polys(w): return [] if w.is_empty else [w] if w.geom_type == "Polygon" else [r for x in getattr(w, "geoms", []) for r in polys(x)]


def paints(k):
    ag = [(9, .5), (60, .8), (128, 1.2)]
    k.P("vp_conc", tex=grain((106, 101, 94), .085, ag, 256, 11, (1, 1.02, 1.05)), size=2.4, rough=.95)                 # the terraces' old exposed-stone concrete
    k.P("vp_conc_old", tex=grain((88, 83, 75), .10, ag, 256, 13), size=2.4, rough=.95)                                # their risers, stained darker
    k.P("vp_path", tex=grain((138, 132, 122), .035, [(6, 1), (40, .6), (128, .7)], 256, 17), size=3.0, rough=.95); k.P("vp_step", tex=grain((122, 124, 126), .05, [(8, 1), (60, .7)], 256, 19), size=2.0, rough=.9)
    k.P("vp_walk", tex=grain((131, 134, 138), .03, [(5, 1), (50, .5)], 256, 21), size=3.0, rough=.85)                    # the grey painted walkway before the Sherrin Stand
    k.P("vp_yellow", (196, 174, 74), .9); k.P("vp_galv", (164, 168, 170), .5, metal=.25); k.P("vp_pole", (150, 154, 156), .55, metal=.2); k.P("vp_white", tex=grain((230, 230, 227), .02, [(4, 1), (30, .5)], 128, 23), size=3.0, rough=.9)
    k.P("vp_brick", tex=bricks((136, 78, 66)), size=1.84, rough=.92); k.P("vp_brick_dk", tex=bricks((112, 66, 58), seed=6), size=1.84, rough=.92); k.P("vp_brick_or", tex=bricks((158, 84, 66), seed=9), size=1.84, rough=.92); k.P("vp_black", (24, 25, 28), .6); k.P("vp_blackpanel", tex=boards((34, 36, 42), 256, 8, 9), size=1.6, rough=.7)
    k.P("vp_clad", tex=boards((38, 39, 42), 256, 4, 15, .04, .45), size=2.2, rough=.35, metal=.3); k.P("vp_beige", tex=ribs((198, 186, 158)), size=1.52, rough=.75); k.P("vp_sheet", tex=ribs((226, 229, 232)), size=1.52, rough=.6); k.P("vp_bluesheet", tex=ribs((186, 194, 206)), size=1.52, rough=.65)
    k.P("vp_roof", tex=ribs((172, 176, 178)), size=1.52, rough=.65); k.P("vp_lining", tex=ribs((86, 82, 76), dark=.66), size=1.52, rough=.95); k.P("vp_backsheet", tex=ribs((74, 72, 66), across=10, dark=.7), size=2.0, rough=.85)
    k.P("vp_fascia", (150, 160, 170), .6); k.P("vp_steel", (116, 126, 134), .6); k.P("vp_steeldark", (62, 66, 70), .7); k.P("vp_blue", tex=grain((108, 122, 142), .04, [(5, 1), (40, .5)], 128, 25), size=3.0, rough=.75)
    k.P("vp_plinth", tex=grain((166, 168, 168), .04, [(6, 1), (50, .7)], 256, 27), size=2.4, rough=.9); k.P("vp_render", tex=grain((206, 196, 172), .03, [(5, 1), (40, .5)], 128, 29), size=3.0, rough=.9); k.P("vp_cream", tex=boards((214, 208, 186), 256, 8, 31, .02, .8), size=1.6, rough=.85)
    k.P("vp_glass", (70, 88, 98), .08, metal=.35); k.P("vp_glass_clear", (150, 170, 178), .06, alpha=.28); k.P("vp_glass_end", (92, 108, 120), .06, alpha=.62);   # the Sherrin Stand's glass end reads as sky, not as a window
    k.P("vp_blind", (196, 200, 200), .7); k.P("vp_dark", (16, 16, 18), .95); k.P("vp_mullion", (38, 44, 54), .6)
    k.P("vp_stripe_b", tex=boards((40, 42, 46), 128, 6, 33), size=.8, rough=.8); k.P("vp_stripe_w", tex=boards((222, 220, 212), 128, 6, 35, .02, .75), size=.8, rough=.8); k.P("vp_timber_grey", tex=boards((158, 156, 150), 256, 6, 37, .07, .4, False), size=.9, rough=.9)
    k.P("vp_mesh", tex=np.asarray(meshpic()), size=.48, rough=.6, alpha=1.0); k.P("vp_net", tex=np.asarray(netpic()), size=1.6, rough=.9, alpha=.75); k.P("vp_red", (188, 34, 38), .6); k.P("vp_orange", (206, 112, 66), .7); k.P("vp_blueseat", (42, 92, 205), .6)
    k.P("vp_gravel", tex=grain((128, 86, 74), .07, [(6, .6), (60, .7), (128, 1.)], 256, 41), size=4.0, rough=1.); k.P("vp_lawn", tex=grain((92, 112, 54), .12, [(5, .6), (24, .7), (64, .9), (128, 1.1)], 256, 43, (1.15, .95, 1.1)), size=5.0, rough=1.)
    k.P("vp_asphalt", tex=grain((94, 93, 92), .05, [(5, .5), (30, .6), (128, .9)], 256, 45), size=4.0, rough=1.); k.P("vp_pave", tex=grain((124, 117, 114), .04, [(6, .6), (128, .8)], 256, 47), size=3.0, rough=.95); k.P("vp_mulch", tex=grain((134, 108, 84), .14, [(20, .5), (60, .8), (128, 1.)], 256, 49), size=3.0, rough=1.)
    k.P("vp_line", (214, 213, 206), .9); k.P("vp_road", tex=grain((92, 94, 98), .05, [(3, 1), (30, .5), (90, .5)], 256, 78), size=4.0, rough=.95); k.P("vp_kerb", (168, 166, 158), .9); k.P("vp_slat", (112, 80, 68), .8); k.P("vp_bench", (42, 72, 62), .6); k.P("vp_slab", tex=grain((150, 140, 130), .035, [(5, 1), (30, .6)], 128, 77), size=2.4, rough=.95); k.P("vp_panel", (22, 26, 44), .12, metal=.4); k.P("vp_oldwall", tex=grain((176, 168, 152), .07, [(6, .8), (40, .8)], 256, 51), size=2.4, rough=.95); k.P("vp_redroof", (172, 56, 52), .7); k.P("vp_weather", tex=boards((222, 216, 192), 256, 10, 53, .015, .7, False), size=1.5, rough=.8)
    k.P("vp_backboard", tex=boards((132, 104, 66), 128, 3, 63, .06, .7, False), size=.6, rough=.85); k.P("vp_backboard_old", tex=boards((84, 68, 52), 128, 3, 65, .08, .7, False), size=.6, rough=.9); k.P("vp_num_old", tex=numbers((84, 66, 50), 67), size=1.0, rough=.9)
    k.P("vp_tier", tex=grain((146, 141, 132), .055, ag, 256, 57), size=2.6, rough=.95); k.P("vp_num", tex=numbers((166, 132, 80)), size=1.0, rough=.85); k.P("vp_num_black", tex=numbers((44, 45, 48), 71), size=1.0, rough=.7); k.P("vp_turf", tex=grain((84, 112, 50), .08, [(5, .6), (30, .7), (128, 1.)], 256, 55), size=5.0, rough=1.)


def numbers(col=(122, 92, 62), seed=61):
    """The benches' back boards: 4 m long, a white seat number every half metre."""
    im = Image.fromarray(np.clip(np.repeat(np.repeat(grain(col, .06, [(12, 1), (64, .8)], 128, seed), 8, 1)[:96], 1, 0), 0, 255).astype("u1")); d = ImageDraw.Draw(im); f = ImageFont.truetype(FONT + "STENCIL.TTF" if os.path.exists(FONT + "STENCIL.TTF") else FONT + "arialbd.ttf", 56)
    for i in range(8): t = str(118 - i); b = f.getbbox(t); d.text((128 * i + 64 - (b[2] + b[0]) / 2, 48 - (b[3] + b[1]) / 2), t, font=f, fill=(236, 234, 226))
    return im


# ------------------------------------------------------------------------------------------------ the measured lines
EC, EA, EB, ET = (18.4, 17.4), 87.0, 70.5, np.radians(7.5)      # the ellipse the offsets were read against: its centre, halves, turn
KA = np.array([0, 30, 50, 60, 75, 90, 105, 125, 140, 150, 165, 180, 195, 212, 225, 250, 262, 270, 285, 300, 310, 330, 360.]); KK = np.array([-.3, -.3, -1.5, -1.5, 0, .7, 1.5, 3, 4.5, 4, 2, 1, 0, 0, 1.5, 2, 0, -1, -2, -2, -1, -.5, -.3])
_t = np.arange(720) / 2.; _k = np.interp(_t, KA, KK); _w = np.exp(-.5 * (np.minimum(_t, 360 - _t) / 4.) ** 2); _k = np.real(np.fft.ifft(np.fft.fft(_k) * np.fft.fft(_w / _w.sum())))      # the fence is one smooth curve
def _r(t):
    """How far the fence is from the ellipse's centre along the bearing t."""
    c, s = np.cos(np.radians(t) - ET), np.sin(np.radians(t) - ET); return 1 / np.sqrt((c / EA) ** 2 + (s / EB) ** 2) + np.interp(np.mod(t, 360), np.r_[_t, 360], np.r_[_k, _k[0]])
def E(t, k):
    """The plan point on the bearing t from the ellipse's centre (degrees, 0 east, 90 south), k metres outside the fence."""
    r = _r(t) + np.asarray(k, float); a = np.radians(t); return np.stack([EC[0] + r * np.cos(a), EC[1] + r * np.sin(a)], -1)
def tk(x, z): t = np.degrees(np.arctan2(z - EC[1], x - EC[0])) % 360; return np.array([t, np.hypot(x - EC[0], z - EC[1]) - _r(t)])
SC = np.array([2.34, 17.54])      # the Sherrin Stand's centre: every row, frame and wall of it is an arc or a spoke round this point
def S(a, r): a = np.radians(a); return SC + np.asarray(r, float) * np.array([np.cos(a), np.sin(a)])
BA = np.array([-61.55, -43.82]); BU = np.array([.778, -.628]); BW = np.array([-.628, -.778])      # the Bob Rose Stand: along its canopy's front edge, and back from it
def B(u, v): return BA + BU * u + BW * v
RK = np.array([[-24.18, -59.52, -29.45, -73.76], [-19.22, -60.9, -23.59, -75.4], [-14.27, -62.29, -17.73, -77.04], [-9.31, -63.67, -11.87, -78.68], [-3.83, -63.95, -5.44, -79.06], [1.65, -64.23, 0.98, -79.44],
               [7.13, -64.51, 7.41, -79.82], [12.66, -63.79, 13.73, -79.03], [18.19, -63.07, 20.05, -78.24], [23.72, -62.35, 26.37, -77.44], [29.27, -60.94, 32.49, -75.86], [34.83, -59.52, 38.6, -74.29],
               [40.38, -58.11, 44.72, -72.71], [45.6, -56.32, 50.3, -70.77], [50.83, -54.53, 55.87, -68.83], [56.06, -52.73, 61.45, -66.9]])      # the Ryder Stand's sixteen frames, one a post: the roof's front edge and a point 16 m behind it; five straight lengths of three bays, off the aerial with its lean taken out (photo 62 says the same)
def R(s, d):
    """Bay s (0 at the west end, 15 at the east; a post at every whole number, 5.82 m apart), d metres back from the roof's front edge; straight between the frames."""
    i = min(max(int(np.floor(s + 1e-9)), 0), 14); t = s - i; p = RK[i] + (RK[i + 1] - RK[i]) * t; return p[:2] + (p[2:] - p[:2]) * (d / 16)


# ------------------------------------------------------------------------------------------------ seats: one file a colour, a 3x4 transform a person (GroundModels._add_seats)
class Seats:
    def __init__(self): self.s, self.l, self.no = {}, {}, []
    def one(self, D, name, p, y, back): b = np.asarray(back, float); b = b / np.hypot(*b); D.setdefault(name, []).append([b[1], 0, b[0], p[0], 0, 1, 0, y, -b[0], 0, b[1], p[1]])
    def row(self, col, P, y, back, legs="vp_strap", every=2, gap=()):
        """People 0.5 m apart along the plan line P (n, 2); back(p) the way they lean; gap: (point, radius) to leave clear. Returns the places used."""
        P = np.asarray(P, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; n = int(L[-1] / .5 + 1e-6); t = (np.arange(n) + .5) * .5 + (L[-1] - n * .5) / 2; Q = np.c_[np.interp(t, L, P[:, 0]), np.interp(t, L, P[:, 1])]; out = []
        at = lambda u: np.c_[np.interp(u, L, P[:, 0]), np.interp(u, L, P[:, 1])]; T = at(np.minimum(t + .3, L[-1])) - at(np.maximum(t - .3, 0))      # the plank runs along the row: turned to back() alone, each half metre stood across it like a saw's teeth
        for i, q in enumerate(Q):
            if any(np.hypot(*(q - c)) < r for c, r in gap): continue
            b = np.array([-T[i][1], T[i][0]]); b = b if b @ np.asarray(back(q), float) > 0 else -b
            self.one(self.s, col, q, y, b); out.append(q)
            if legs and i % every == 0: self.one(self.l, legs, q, y, b)
        return out
    def save(self, d):
        for pre, D in (("seats_", self.s), ("legs_", self.l)):
            for n, v in D.items(): np.array(v, "<f4").tofile(d + "/%s%s.bin" % (pre, n))
        for n, v in templates().items(): np.asarray(v, "<f4").reshape(-1, 9).tofile(d + "/" + n)
        return {n: len(v) for n, v in self.s.items()}


def bx(x0, x1, y0, y1, z0, z1): return box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), ((x1 - x0) / 2, 0, 0), (0, (y1 - y0) / 2, 0), (0, 0, (z1 - z0) / 2))
def templates():
    """The benches, a person's half metre of each (x along it, z the way the back leans, y 0 the step under it)."""
    slats = lambda zs, w, y, t: np.concatenate([bx(-.25, .25, y - t, y, z - w / 2, z + w / 2) for z in zs])
    strap = np.concatenate([beam((0, .385, -.12), (0, .385, .19), .06, .014), beam((0, .385, .19), (0, .60, .27), .014, .06, (0, .3, -1)), beam((0, .60, .27), (0, .87, .30), .014, .06, (0, .1, -1)), bx(-.06, .06, .20, .40, .17, .19)])
    grey = np.concatenate([slats((-.15, -.03, .09), .10, .45, .04), bx(-.25, .25, .70, .86, .24, .275)])
    return {"seat_tmpl_seat_vp_timber.bin": slats((-.13, -.02, .09), .095, .435, .045), "seat_tmpl_seat_vp_old.bin": slats((-.13, -.02, .09), .095, .435, .045), "seat_tmpl_seat_vp_black.bin": slats((-.18, -.09, 0, .09, .18), .065, .45, .04), "seat_tmpl_seat_vp_terrace.bin": grey, "leg_tmpl.bin": strap}


def arc(f, a, b, step): n = max(1, int(np.ceil(abs(b - a) / step))); return [f(x) for x in np.linspace(a, b, n + 1)]
def board(k, P, y0, y1, back, m="vp_num", wood="vp_backboard", t=.035, node="benches", start=0.0):
    """A long board with the seat numbers on the face the field sees: P its front foot in plan, going to the reader's right; back: how it stands off, a plan vector a point."""
    P = np.asarray(P, float); L = start + np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; V = lambda p, y: np.array([p[0], y, p[1]])
    for a, b, u, v in zip(P[:-1], P[1:], L[:-1] / 4, L[1:] / 4):
        ba, bb = np.asarray(back(a)) * t, np.asarray(back(b)) * t
        k.add(m, quad(V(a, y0), V(b, y0), V(b, y1), V(a, y1)), np.array([[[u, 1], [v, 1], [v, 0]], [[u, 1], [v, 0], [u, 0]]], float), node)
        k.put(wood, np.concatenate([quad(V(a, y1), V(b, y1), V(b + bb, y1), V(a + ba, y1)), quad(V(b + bb, y0), V(a + ba, y0), V(a + ba, y1), V(b + bb, y1))]), node=node)


def openwall(k, m, a, b, outline, holes=(), out=None, depth=.14, node=None, frame="vp_white", fw=.05, reveal=None):
    """An upright wall on the plan line a to b, its outline [(s, h)] with real openings cut in it. holes: (s0, s1, h0, h1, pane paint, panes across, panes up),
    the pane set back `depth` from the face; out: a plan vector the way the wall faces. pane None: an open hole."""
    a, b = np.asarray(a, float), np.asarray(b, float); d = (b - a) / np.hypot(*(b - a)); n = np.array([-d[1], d[0]]); n = n if out is None or n @ np.asarray(out, float) > 0 else -n; z = k.size.get(m, 1.0); node = node or k.node
    V = lambda s, h, o=0.0: np.array([a[0] + d[0] * s + n[0] * o, h, a[1] + d[1] * s + n[1] * o]); H = unary_union([rect(q[0], q[2], q[1], q[3]) for q in holes]) if len(holes) else Polygon()
    for q in polys(Polygon(outline).difference(H)):
        for t in polys(shapely.constrained_delaunay_triangles(q)): r = np.array(t.exterior.coords)[:3]; k.add(m, np.array([[V(*p) for p in r]]), np.array([r * [1, -1]]) / z, node)
    for q in holes:
        s0, s1, h0, h1 = q[:4]; pane = q[4] if len(q) > 4 else "vp_glass"; nx = q[5] if len(q) > 5 else 1; ny = q[6] if len(q) > 6 else 1; C = [(s0, h0), (s1, h0), (s1, h1), (s0, h1)]
        for p, r in zip(C, C[1:] + C[:1]): k.put(reveal or m, quad(V(*p), V(*r), V(*r, -depth), V(*p, -depth)), node=node)
        if pane is None: continue
        k.put(pane, quad(*[V(*p, -depth) for p in C]), node="glass"); w = np.r_[n[0], 0, n[1]]
        if frame:
            f = [(V(s0, h0, -depth), V(s1, h0, -depth)), (V(s0, h1, -depth), V(s1, h1, -depth)), *[(V(s0 + (s1 - s0) * i / nx, h0, -depth), V(s0 + (s1 - s0) * i / nx, h1, -depth)) for i in range(nx + 1)], *[(V(s0, h0 + (h1 - h0) * i / ny, -depth), V(s1, h0 + (h1 - h0) * i / ny, -depth)) for i in range(1, ny)]]
            k.add(frame, np.concatenate([beam(p, r, fw, .05, w) for p, r in f]), node="frames")
    return V
