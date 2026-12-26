"""Marrara Oval (TIO Stadium), Darwin, as it stands in September 2025: the shapes, paints and measured lines every part of the build uses.

Model metres: x east, y up, z south of 12.3991417 S 130.8872844 E; y 0 is the turf at the goals. Measured off the satellite pictures (0.1 m a pixel) and
fourteen of the September 2025 photographs on Wikimedia Commons ("TIO Stadium Darwin September 2025 N"), their cameras solved to about 1 pixel.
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
def bricks(col, n=512, across=8, seed=3, joint=(.74, .72, .70), amp=.09, rows=20, hue=.03):
    """Bricks with their joints; painted concrete blocks are 4 long and 8 high in 1.6 m."""
    r = np.random.default_rng(seed); a = np.zeros((n, n, 3)); w = n // across
    for i in range(rows):
        y0, y1 = i * n // rows, (i + 1) * n // rows
        for j in range(across):
            x = j * w + (i % 2) * w // 2; c = np.asarray(col, float) * (1 + amp * r.normal()) * (1 + hue * r.normal(size=3)); xs = np.arange(x, x + w) % n; a[y0:y1, xs] = c; m = 60 + .55 * np.asarray(col); a[y0:y0 + 3, xs] = m * joint[0] * 1.2; a[y0:y1, xs[:3]] = m * joint[0] * 1.2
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
    def rail(self, pts, h=1.0, r=.024, gap=1.8, mids=(.5,), m="mr_galv", node="rails", foot=0.0, bars=None):
        """Posts and rails over the plan-and-floor points (x, y, z); bars: upright bars that far apart instead of the middle rails."""
        P = np.asarray(pts, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; n = max(1, int(round(L[-1] / gap))); t = np.linspace(0, L[-1], n + 1); Q = np.c_[[np.interp(t, L, P[:, i]) for i in range(3)]].T
        for q in Q: self.add(m, tube(q - UP * foot, q + UP * h, r, n=6), node=node)
        for f in [1.0, *([.12] if bars else mids)]: self.add(m, pipe(P + UP * h * f, r if f == 1 else r * .8, n=6), node=node)
        if bars:
            for a, b in zip(Q[:-1], Q[1:]):
                k = max(2, int(np.linalg.norm(b - a) / bars)); 
                for i in range(1, k): c = a + (b - a) * i / k; self.add(m, beam(c + UP * h * .12, c + UP * h, .016), node=node)
    def mesh(self, pts, y0, y1, m="mr_mesh", node="mesh"):
        """Chain mesh hung over the points (x, y, z) from y0 to y1 above them."""
        P = np.asarray(pts, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; z = self.size[m]
        for a, b, u, v in zip(P[:-1], P[1:], L[:-1], L[1:]): self.add(m, quad(a + UP * y0, b + UP * y0, b + UP * y1, a + UP * y1), np.array([[[u, y0], [v, y0], [v, y1]], [[u, y0], [v, y1], [u, y1]]]) / z, node)
    def sign(self, name, im, c, right, h, w=None, up=UP, node="signs", rough=.6, em=None):
        """A picture as a sheet centred on c, `right` the way its words run, h tall."""
        c, right, up = np.asarray(c, float), np.asarray(right, float), np.asarray(up, float); right = right / np.linalg.norm(right); w = w or h * im.width / im.height; a, b = right * w / 2, up * h / 2
        if name not in self.size: self.size[name] = 1.0; im = im if im.width <= 1024 else im.resize((1024, im.height), Image.LANCZOS); self.paint(name, tex=png(im), rough=rough, cut=im.mode == "RGBA" and im.getextrema()[3][0] < 255, em=em)
        self.add(name, quad(c - a - b, c + a - b, c + a + b, c - a + b), np.array([[[0, 1], [1, 1], [1, 0]], [[0, 1], [1, 0], [0, 0]]], float), node)


def polys(w): return [] if w.is_empty else [w] if w.geom_type == "Polygon" else [r for x in getattr(w, "geoms", []) for r in polys(x)]


def paints(k):
    ag = [(9, .5), (60, .8), (128, 1.2)]
    k.P("mr_conc", tex=grain((134, 128, 118), .06, ag, 256, 11, (1, 1.02, 1.05)), size=2.6, rough=.95); k.P("mr_step", tex=grain((150, 142, 126), .07, ag, 256, 13), size=2.0, rough=.95)      # the stand's rows, and its aisles worn paler
    k.P("mr_walk", tex=grain((136, 127, 118), .04, [(5, 1), (40, .7), (128, .7)], 256, 17), size=4.0, rough=.95); k.P("mr_kerb", tex=grain((140, 130, 118), .06, ag, 256, 19), size=2.4, rough=.95)
    k.P("mr_slab", tex=grain((128, 112, 92), .06, [(5, .8), (24, .8), (90, .8)], 256, 21), size=4.0, rough=.95)                                                                                # the decks' stained undersides
    k.P("mr_col", tex=grain((182, 176, 160), .05, [(6, 1), (50, .7)], 256, 23), size=2.6, rough=.9); k.P("mr_block", tex=bricks((176, 176, 164), 512, 4, 25, (.88, .88, .86), .012, 8, .003), size=1.6, rough=.9)
    k.P("mr_blockgrey", tex=bricks((132, 142, 140), 512, 4, 27, (.80, .80, .79), .010, 8, .002), size=1.6, rough=.9); k.P("mr_blockdark", tex=bricks((60, 52, 50), 512, 4, 29, (.6, .6, .6), .03, 8, .004), size=1.6, rough=.85)
    k.P("mr_cream", tex=grain((214, 208, 180), .02, [(5, 1), (40, .5)], 128, 31), size=3.0, rough=.9); k.P("mr_step_w", tex=grain((196, 174, 132), .05, [(6, 1), (60, .8)], 256, 33), size=2.4, rough=.95)   # the west steps
    k.P("mr_white", tex=grain((232, 232, 228), .02, [(4, 1), (30, .5)], 128, 35), size=3.0, rough=.85); k.P("mr_black", (32, 28, 25), .7); k.P("mr_deckedge", tex=boards((54, 49, 48), 256, 8, 37, .05, .8), size=2.0, rough=.75)
    k.P("mr_steel", (50, 44, 40), .6); k.P("mr_roofw", tex=ribs((184, 184, 181), across=8, dark=.88), size=1.52, rough=.55); k.P("mr_roofg", tex=ribs((152, 155, 155), across=8, dark=.88), size=1.52, rough=.55)
    k.P("mr_under", tex=ribs((112, 98, 86), across=8, dark=.62), size=1.52, rough=.9); k.P("mr_flash", (176, 177, 175), .6); k.P("mr_gutter", (176, 166, 148), .35, metal=.35); k.P("mr_bracket", (42, 37, 34), .7)
    k.P("mr_rail", (226, 104, 78), .6); k.P("mr_orange", (232, 128, 40), .8); k.P("mr_drum", tex=grain((226, 108, 22), .05, [(5, 1), (40, .5)], 128, 39), size=3.0, rough=.85); k.P("mr_blue", tex=grain((52, 126, 190), .03, [(5, 1), (40, .5)], 128, 41), size=3.0, rough=.8)
    k.P("mr_navy", tex=boards((21, 46, 88), 256, 2, 43, .04, .75), size=2.4, rough=.4); k.P("mr_glass", (96, 118, 132), .06, metal=.55); k.P("mr_glassdark", (34, 42, 48), .08, metal=.4); k.P("mr_gfront", tex=np.roll(boards((78, 86, 86), 384, 6, 61, .07, 1.), -14, 1), size=9.6, rough=.05, metal=.85); k.P("mr_joint", (112, 118, 122), .5); k.P("mr_fascia", tex=boards((78, 71, 66), 256, 2, 95, .02, .82), size=4.6, rough=.8)      # the stand's own glass, dark and mirroring, its joints, the dark metal over and under it (photos 16 and 17)
    k.P("mr_ceil", tex=grain((70, 55, 40), .10, [(5, 1), (24, .8), (90, .8)], 256, 97), size=4.0, rough=1.); k.P("mr_cwall", tex=bricks((122, 118, 100), 512, 4, 99, (.88, .88, .86), .014, 8, .003), size=1.6, rough=.95); k.P("mr_ply", tex=grain((150, 124, 84), .05, [(2, 1), (30, .6)], 256, 101), size=2.4, rough=.9)
    k.P("mr_navylo", tex=boards((45, 74, 118), 256, 2, 43, .03, .82), size=2.4, rough=.4); k.P("mr_glassclear", (170, 186, 190), .08, alpha=.25)
    k.P("mr_louvre", tex=boards((104, 108, 106), 256, 10, 45, .03, .28, False), size=1.5, rough=.7); k.P("mr_weather", tex=boards((134, 130, 118), 256, 16, 47, .012, .66, False), size=1.6, rough=.8)
    k.P("mr_grey", (150, 154, 158), .7); k.P("mr_planter", tex=grain((80, 75, 73), .05, [(5, 1), (40, .6)], 128, 49), size=3.0, rough=.85); k.P("mr_galv", (150, 150, 144), .5, metal=.3); k.P("mr_pole", (206, 208, 206), .55, metal=.1)
    k.P("mr_mesh", tex=np.asarray(meshpic(col=(128, 126, 116))), size=.48, rough=.7, alpha=1.0); k.P("mr_net", tex=np.asarray(netpic(col=(52, 56, 58))), size=1.6, rough=.9, alpha=.75); k.P("mr_bin", (24, 48, 39), .7); k.P("mr_binlid", (30, 38, 34), .6); k.P("mr_nose", (206, 178, 96), .85)
    k.P("mr_glassblock", tex=boards((150, 158, 156), 128, 4, 51, .08, .45), size=.8, rough=.3); k.P("mr_door", (52, 92, 124), .7); k.P("mr_red", (190, 34, 40), .6); k.P("mr_hydrant", (200, 70, 52), .6); k.P("mr_edge", (92, 94, 94), .9); k.P("mr_lid", (71, 70, 63), .95); k.P("mr_cheek", tex=grain((92, 82, 68), .12, [(5, 1.), (24, .8), (64, .6)], 256, 91), size=2.4, rough=1.); k.P("mr_tread", tex=grain((158, 140, 110), .06, [(6, 1), (60, .8)], 256, 93), size=2.4, rough=1.); k.P("mr_sail", (112, 92, 78), .95); k.P("mr_lamp", (236, 238, 232), .3); k.P("mr_tan", (196, 176, 134), .8)
    k.P("mr_drain", tex=boards((58, 58, 56), 128, 8, 53, .05, .35), size=.4, rough=.9); k.P("mr_pave", tex=grain((156, 136, 115), .05, [(6, .6), (60, .7), (128, 1.)], 256, 55), size=4.0, rough=.95); k.P("mr_path", tex=grain((133, 126, 115), .05, ag, 256, 57), size=4.0, rough=.95)
    # the square behind the stand (photo 04): pink exposed stone, the grey bands, the dark driveway before the steps
    k.P("mr_pink", tex=grain((109, 96, 84), .06, [(6, .6), (60, .8), (128, 1.2)], 256, 83), size=4.0, rough=1.); k.P("mr_band", tex=grain((91, 89, 80), .05, ag, 256, 85), size=4.0, rough=1.); k.P("mr_drive", tex=grain((73, 66, 56), .07, [(4, .9), (24, .8), (100, .8)], 256, 87), size=6.0, rough=1.)
    k.P("mr_lawn", tex=grain((88, 100, 56), .07, [(5, .6), (24, .7), (64, .9), (128, 1.1)], 256, 59, (1.15, .95, 1.1)), size=5.0, rough=1.); k.P("mr_asphalt", tex=grain((96, 94, 92), .05, [(5, .5), (30, .6), (128, .9)], 256, 61), size=4.0, rough=1.)
    k.P("mr_clad", tex=boards((66, 62, 60), 256, 16, 63, .015, .72, False), size=2.4, rough=.5); k.P("mr_timber", tex=boards((112, 66, 44), 256, 12, 65, .22, .3, False), size=1.6, rough=.8); k.P("mr_brown", (84, 66, 52), .7); k.P("mr_lcpane", (52, 53, 54), .22); k.P("mr_sheet", tex=ribs((180, 180, 176)), size=1.52, rough=.65)
    k.P("mr_cream2", tex=grain((206, 180, 152), .02, [(5, 1), (40, .5)], 128, 73), size=3.0, rough=.9); k.P("mr_sheetgrey", tex=ribs((136, 144, 146), across=8, dark=.86), size=1.4, rough=.6); k.P("mr_brownframe", tex=grain((152, 90, 48), .03, [(5, 1), (40, .5)], 128, 75), size=3.0, rough=.7); k.P("mr_terr2", tex=grain((160, 132, 113), .05, [(6, .6), (60, .7), (128, 1.)], 256, 77), size=4.0, rough=.95); k.P("mr_panel", tex=grain((196, 200, 192), .05, [(5, 1), (12, .6), (60, .6)], 256, 79), size=3.2, rough=.9); k.P("mr_solar", tex=boards((26, 34, 54), 128, 4, 81, .03, 2.2), size=4.0, rough=.2)
    k.P("mr_dark", (28, 26, 24), .95); k.P("mr_rust", (150, 62, 44), .75); k.P("mr_terr", tex=grain((214, 206, 196), .03, [(5, 1), (40, .5)], 128, 67), size=3.0, rough=.9); k.P("mr_screen", (30, 32, 36), .25)

def wbin(k, p, y, d, node="benches"):
    """A council wheelie bin, 58 cm wide, 107 high, 73 deep: tapered dark green body, lid with its lip, handle and two wheels at the back; d the way its front looks."""
    d = np.asarray(d, float) / np.hypot(*d); s = np.array([-d[1], d[0]]); q = lambda u, v, h: np.array([*(p + s * u + d * v), y + h])[[0, 2, 1]]; g = []
    lo, hi = [(-.22, -.22), (.22, -.22), (.22, .24), (-.22, .24)], [(-.27, -.30), (.27, -.30), (.27, .31), (-.27, .31)]
    for (a, b), (c, e) in zip(zip(lo, lo[1:] + lo[:1]), zip(hi, hi[1:] + hi[:1])): g.append(quad(q(*a, .06), q(*b, .06), q(*e, .97), q(*c, .97)))
    k.add("mr_bin", np.concatenate(g), node=node); o = np.array([d[0], 0, d[1]]); r = np.array([s[0], 0, s[1]])
    k.add("mr_binlid", np.concatenate([box(q(0, .01, 1.01), r * .295, UP * .035, o * .345), box(q(0, .0, 1.055), r * .20, UP * .015, o * .24), box(q(0, -.37, .985), r * .23, UP * .018, o * .022), *[tube(q(u, -.27, .10), q(u + w, -.27, .10), .10, e, 10) for u in (-.265, .265) for w, e in ((-.03, .10), (.03, .10), (-.035, .002), (.035, .002))]]), node=node)


# ------------------------------------------------------------------------------------------------ seats: one file a colour, a 3x4 transform a person (GroundModels._add_seats)
class Seats:
    def __init__(self): self.s, self.l, self.no = {}, {}, []
    def one(self, D, name, p, y, back): b = np.asarray(back, float); b = b / np.hypot(*b); D.setdefault(name, []).append([b[1], 0, b[0], p[0], 0, 1, 0, y, -b[0], 0, b[1], p[1]])
    def row(self, col, P, y, back, legs="mr_strap", every=2, gap=()):
        """People 0.5 m apart along the plan line P (n, 2); back(p) the way they lean; gap: (point, radius) to leave clear. Returns the places used."""
        P = np.asarray(P, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; n = int(L[-1] / .5 + 1e-6); t = (np.arange(n) + .5) * .5 + (L[-1] - n * .5) / 2; Q = np.c_[np.interp(t, L, P[:, 0]), np.interp(t, L, P[:, 1])]; out = []
        for i, q in enumerate(Q):
            if any(np.hypot(*(q - c)) < r for c, r in gap): continue
            self.one(self.s, col, q, y, back(q)); out.append(q)
            if legs and i % every == 0: self.one(self.l, legs, q, y, back(q))
        return out
    def save(self, d):
        for pre, D in (("seats_", self.s), ("legs_", self.l)):
            for n, v in D.items(): np.array(v, "<f4").tofile(d + "/%s%s.bin" % (pre, n))
        for n, v in templates().items(): np.asarray(v, "<f4").reshape(-1, 3, 3)[:, ::-1].tofile(d + "/" + n)      # turned: the game's front face is the clockwise one
        return {n: len(v) for n, v in self.s.items()}


def bx(x0, x1, y0, y1, z0, z1): return box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), ((x1 - x0) / 2, 0, 0), (0, (y1 - y0) / 2, 0), (0, 0, (z1 - z0) / 2))
def fan(P): return np.array([[P[0], P[i], P[i + 1]] for i in range(1, len(P) - 1)], float)
def skin(F, B, cols=(), rows=()):
    """A closed moulded shell from two point grids (rows from the top down, columns left to right): its front, its back, its top edge and its two sides; cols, rows: where the front has a hard fold."""
    F, B = np.asarray(F, float), np.asarray(B, float); T = []; o = [0.]      # each of its faces a tenth of a millimetre off the next, so the game rounds the light within a face and keeps the edges between them crisp
    def sheet(g, h, k, j, way):
        for q in ((g, h, k), (g, k, j)):
            q = np.array(q) + o[0]; n = np.cross(q[1] - q[0], q[2] - q[0])
            if np.linalg.norm(n) > 1e-7: T.append(q if n @ np.asarray(way, float) > 0 else q[::-1])
    for G, w in ((F, (0, 0, -1)), (B, (0, 0, 1))):
        o[0] += 1e-4
        for i in range(len(G) - 1):
            for j in range(len(G[0]) - 1):
                e = 1e-4 * (sum(j >= c for c in cols) + 3 * sum(i >= c for c in rows)) if G is F else 0; o[0] += e; sheet(G[i][j], G[i][j + 1], G[i + 1][j + 1], G[i + 1][j], w); o[0] -= e
    o[0] += 2e-3; at = lambda G, i, j: np.array([np.interp(i / (len(F) - 1), np.linspace(0, 1, len(G)), G[:, j, c]) for c in range(3)])
    for j in range(len(F[0]) - 1): m = B[0] if len(B[0]) == len(F[0]) else np.c_[F[0][:, :2], np.full(len(F[0]), B[0][0][2])]; sheet(F[0][j], F[0][j + 1], m[j + 1], m[j], (0, 1, 0))
    for j, w in ((0, -1), (-1, 1)):
        for i in range(len(F) - 1): sheet(F[i][j], at(B, i, j), at(B, i + 1, j), F[i + 1][j], (w, 0, 0))
    return np.array(T)
def templates():
    """The stand's tip-up seat, folded as it stands empty. Measured on photo 16 once its camera was solved with the seats' own edges: 0.47 m apart and as wide, the back 0.76 m high
    with a low arch, the pan's lip 0.61, its foot 0.24. A back 3.5 cm thick leaning away; before it the folded pan: the arched lip, a flat plate that narrows to a ridge, a wing
    each side falling away behind it. Low before each pan the grey end of its bracket, on the rail that carries the row. The three equal points at the end draw nothing: they tell
    the game where the floor and the open pan are, for its crowd."""
    f = [(.757, .090, .262), (.745, .160, .258), (.718, .215, .248), (.682, .238, .235), (.60, .242, .206), (.34, .206, .116)]
    back = skin([[(-w, y, z - .016), (0, y, z), (w, y, z - .016)] for y, w, z in f], [[(-w, y, z + .022), (w, y, z + .022)] for y, w, z in f])
    m = lambda *q: [(-x, y, z) for x, y, z in q[:0:-1]] + list(q)
    pan = [m((0, .628, -.058), (.178, .612, -.044), (.240, .592, .014)), m((0, .602, -.034), (.166, .588, -.024), (.234, .570, .028)), m((0, .47, -.052), (.106, .47, -.050), (.222, .46, .070)), m((0, .36, -.078), (.036, .36, -.078), (.206, .35, .090)),
           m((0, .236, .006), (.090, .234, .024), (.184, .262, .098))]
    rear = [m((0, .628, .004), (.240, .592, .026)), m((0, .236, .060), (.184, .262, .110))]
    marks = np.array([[p] * 3 for p in ((0, 0, -.10), (0, .41, -.29), (0, .41, .09))], float)
    leg = np.concatenate([beam((-.25, .165, .070), (.75, .165, .070), .045, .045), beam((.25, 0, .070), (.25, .145, .070), .045, .045), *[beam((x, .15, .040), (x, .305, .004), .030, .030) for x in (-.14, .36)]])
    return {"seat_tmpl.bin": np.concatenate([back, skin(pan, rear, (1, 3), (1, 3)), marks]), "leg_tmpl.bin": leg}


def arc(f, a, b, step): n = max(1, int(np.ceil(abs(b - a) / step))); return [f(x) for x in np.linspace(a, b, n + 1)]


def openwall(k, m, a, b, outline, holes=(), out=None, depth=.14, node=None, frame="mr_white", fw=.05, reveal=None):
    """An upright wall on the plan line a to b, its outline [(s, h)] with real openings cut in it. holes: (s0, s1, h0, h1, pane paint, panes across, panes up),
    the pane set back `depth` from the face; out: a plan vector the way the wall faces. pane None: an open hole."""
    a, b = np.asarray(a, float), np.asarray(b, float); d = (b - a) / np.hypot(*(b - a)); n = np.array([-d[1], d[0]]); n = n if out is None or n @ np.asarray(out, float) > 0 else -n; z = k.size.get(m, 1.0); node = node or k.node
    V = lambda s, h, o=0.0: np.array([a[0] + d[0] * s + n[0] * o, h, a[1] + d[1] * s + n[1] * o]); H = unary_union([rect(q[0], q[2], q[1], q[3]) for q in holes]) if len(holes) else Polygon()
    for q in polys(Polygon(outline).difference(H)):
        for t in polys(shapely.constrained_delaunay_triangles(q)): r = np.array(t.exterior.coords)[:3]; k.add(m, np.array([[V(*p) for p in r]]), np.array([r * [1, -1]]) / z, node)
    for q in holes:
        s0, s1, h0, h1 = q[:4]; pane = q[4] if len(q) > 4 else "mr_glass"; nx = q[5] if len(q) > 5 else 1; ny = q[6] if len(q) > 6 else 1; C = [(s0, h0), (s1, h0), (s1, h1), (s0, h1)]
        for p, r in zip(C, C[1:] + C[:1]): k.put(reveal or m, quad(V(*p), V(*r), V(*r, -depth), V(*p, -depth)), node=node)
        if pane is None: continue
        k.put(pane, quad(*[V(*p, -depth) for p in C]), node="glass"); w = np.r_[n[0], 0, n[1]]
        if frame:
            f = [(V(s0, h0, -depth), V(s1, h0, -depth)), (V(s0, h1, -depth), V(s1, h1, -depth)), *[(V(s0 + (s1 - s0) * i / nx, h0, -depth), V(s0 + (s1 - s0) * i / nx, h1, -depth)) for i in range(nx + 1)], *[(V(s0, h0 + (h1 - h0) * i / ny, -depth), V(s1, h0 + (h1 - h0) * i / ny, -depth)) for i in range(1, ny)]]
            k.add(frame, np.concatenate([beam(p, r, fw, .05, w) for p, r in f]), node="frames")
    return V

# ------------------------------------------------------------------------------------------------ the measured lines
FC = (-1.0, 1.5); FK = [80.811, .287, .018, -9.227, .401, .09, -.187, .454, .055, -.247, .053, .35, -.147, -.119, .057, -.202, .137]      # the fence: one smooth closed curve about FC
_T = np.radians(np.arange(1440) / 4); _R = FK[0] + sum(FK[2 * i - 1] * np.cos(i * _T) + FK[2 * i] * np.sin(i * _T) for i in range(1, 9))
def _arc():      # before the stand it is an arc 119.1 m from the stand's own centre (46, 1)
    d = np.array([FC[0] - 46, FC[1] - 1.0]); u = np.stack([np.cos(_T), np.sin(_T)], 1); b = u @ d; r = -b + np.sqrt(b * b - d @ d + 119.1 ** 2); p = np.array(FC) + u * r[:, None]; w = np.abs(np.degrees(np.arctan2(p[:, 1] - 1.0, 46 - p[:, 0]))); w = np.clip((37 - w) / 5, 0, 1); w = w * w * (3 - 2 * w); return _R * (1 - w) + r * w
# how far the real fence stands outside (+) that curve, read every few degrees off the unrolled satellite picture and off photos 07 and 18
_C = np.array([(0, .15), (10, -.2), (20, -.35), (35, -.2), (45, 0), (60, .1), (75, .1), (90, 0), (107, 0), (113, -.1), (118, .75), (124, 1.08), (126.5, .75), (129.5, -.45), (140, -.25), (150, 0), (180, .1), (200, -.1), (215, -.35), (225, -.75), (230, -.88), (235.5, -.75), (240, -.7), (255, -.2), (270, 0), (290, .1), (297, .5), (305, .85), (313, .4), (320, .1), (335, -.15), (345, 0)])
_R = _arc() + np.interp(np.arange(1440) / 4, _C[:, 0], _C[:, 1], period=360); _R = np.convolve(np.r_[_R[-16:], _R, _R[:16]], np.hanning(33) / np.hanning(33).sum(), "valid")
def E(t, k=0.0):
    """The plan point on the bearing t (degrees, 0 east, 90 south) from the fence's middle, k metres outside the fence."""
    t = np.asarray(t, float); f = lambda t: np.interp(np.mod(t, 360), np.arange(1441) / 4, np.r_[_R, _R[0]]); r = f(t); d = np.degrees(f(t + .3) - f(t - .3)) / .6; a = np.radians(t); c, s = np.cos(a), np.sin(a)
    n = np.stack([r * c + d * s, r * s - d * c], -1); return np.stack([FC[0] + r * c, FC[1] + r * s], -1) + n / np.linalg.norm(n, axis=-1, keepdims=True) * np.asarray(k, float)[..., None]
def P(t, R):
    """The Maurice Rioli Stand: every row, wall and frame of it is an arc or a spoke round one point 46 m east of the middle; t degrees from due west, + to the south."""
    a = np.radians(t); R = np.asarray(R, float); R = R + .88 / (1 + (np.asarray(t, float) / 20) ** 8) * np.interp(R, [119, 120, 132.15], [0, 1, 0])      # between the covered boxes the lowest rows stand up to .9 m further back from the fence (satellite, photos 10 and 21)
    return np.array([46 - R * np.cos(a), 1.0 + R * np.sin(a)])
def P3(t, R, y): p = P(t, R); return np.array([p[0], y, p[1]])
