"""Optus Stadium's podium wall in its real stone, and the Gate 1 vehicle doorway, on the finished glb (after far_land / east_stairs): python podium_stone.py IN.glb OUT.glb

From photo 4b (public photo of the south-east side, camera solved): cream precast panels between dark grooves .71 m apart, a fine upright joint every 3 m; a doorway 14.9 m wide
with a black Gate 1 board over its middle, one round column under the board. Photo 3c shows the same grooved stone lit on the river side. Ours was smooth grey concrete with no door."""
import io, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE)]
from glbkit import Kit, tube, quad

STONE, GROOVE = (205, 190, 172), (104, 90, 78); STEP, TILE = .71, 6.0
A, B = np.array([90.5, 87.7]), np.array([101.2, 77.4])      # the doorway's two sides on the wall, seen in photo 4b
TOP, DEEP = 4.0, 6.0; SIGN = (.384, .587, .72)              # the board's two ends across the doorway, and its height


def stone():
    """6 m of wall by three panels, in our own flat colours."""
    w, h = 1024, 384; r = np.random.default_rng(4); a = np.ones((h, w, 3)) * STONE; p = h // 3
    for i in range(3):
        for j in range(2): a[i * p:(i + 1) * p, j * w // 2:(j + 1) * w // 2] += r.uniform(-4, 4)
    a += r.normal(0, 2.2, (h, w, 1)); g = 17
    for i in range(3): a[i * p:i * p + g] = GROOVE; a[i * p + g:i * p + g + 3] = np.array(STONE) + 9
    for j in range(2): x = j * w // 2 + 40; a[:, x:x + 3] = a[:, x:x + 3] * .74
    o = io.BytesIO(); Image.fromarray(a.clip(0, 255).astype(np.uint8)).save(o, "PNG"); return o.getvalue()


def board():
    im = Image.new("RGB", (512, 122), (18, 18, 20)); d = ImageDraw.Draw(im); f = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 74); b = d.textbbox((0, 0), "Gate 1", font=f)
    d.text(((512 - b[2] - b[0]) / 2, (122 - b[3] - b[1]) / 2), "Gate 1", font=f, fill=(236, 236, 232)); o = io.BytesIO(); im.save(o, "PNG"); return o.getvalue()


def thin(k):
    """Between the corner and the second arch past Gate 1 the real arbour carries only its top two or three rows of leaves (photo 4b): none hang below 5 m there."""
    e, t = np.array([259.73, -1.71, 173.86]), np.array([95.005, 41.223, 68.865]); f = (t - e) / np.linalg.norm(t - e); r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r); F = 500 / np.tan(np.radians(43.31 / 2))
    for p in [p for p in k.prims if p.node == "portals" and p.mat in ("arbour_gold", "arbour_brown")]:
        n = len(p.V); _, ix = np.unique(p.V.reshape(-1, 3).round(3), axis=0, return_inverse=True); ix = ix.ravel().reshape(n, 3) + n; _, lab = connected_components(coo_matrix((np.ones(3 * n), (np.repeat(np.arange(n), 3), ix.ravel())), shape=(ix.max() + 1,) * 2), directed=False)
        lab = np.unique(lab[:n], return_inverse=True)[1]; w = np.bincount(lab); c = np.stack([np.bincount(lab, p.V.mean(1)[:, i]) / w for i in range(3)], -1)      # each leaf's middle
        q = c - e; x = 750 + q @ r / (q @ f) * F; m = ((x > 180) & (x < 750) & (c[:, 1] < 5.0) & (np.linalg.norm(q, axis=1) < 260))[lab] & p.keep; p.keep &= ~m; print("leaves off", p.mat, m.sum(), "of", n, "triangles,", len(w), "leaves")


def build(src, dst):
    k = Kit(src); k.paint("podstone", rough=.9, tex=stone()); k.paint("gate1_board", rough=.6, tex=board()); k.paint("gate1_in", (58, 56, 55), .9); k.paint("gate1_floor", (96, 93, 90), .9)
    d = B - A; L = np.linalg.norm(d); d /= L; n = np.array([-d[1], d[0]]); n *= np.sign(n @ (A - [0, 5])); side = lambda P: (P[..., [0, 2]] - A) @ d; off = lambda P: (P[..., [0, 2]] - A) @ n
    v = lambda y: -y / (3 * STEP); got = []
    for p in [p for p in k.prims if p.mat == "podwall" and p.keep.any()]:
        V = p.V[p.keep]; T = k.acc(p.src["attributes"]["TEXCOORD_0"])[p.T[p.keep]]
        N = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); flat = np.abs(N[:, 1]) > .7 * np.linalg.norm(N, axis=1); u = T[..., 0] * 4.8 / TILE
        uv = np.stack([u, v(V[..., 1])], -1); uv[flat, :, 1] = .5 / 3 + .03
        c = V.mean(1); hole = (V[..., 1].min(1) < .1) & (V[..., 1].max(1) < 7.2) & (V[..., 1].max(1) > 6) & (side(V).max(1) > .01) & (side(V).min(1) < L - .01) & (np.abs(off(c)) < 2.5)
        if hole.any(): got.append((V[hole], uv[hole]))
        k.add("podstone", V[~hole], node=p.node, uv=uv[~hole]); k.drop(p.node, "podwall", lambda m: np.ones(len(m), bool))
    V, uv = (np.concatenate(x) for x in zip(*got)); P = np.unique(V.reshape(-1, 3)[V.reshape(-1, 3)[:, 1] < .1].round(3), axis=0); P = P[np.argsort(side(P))]; s = side(P); print("wall pieces taken out", len(V), "along", s.round(1).tolist())
    U0, U1 = [np.interp(x, *zip(*sorted({(round(float(a), 3), float(b)) for a, b in zip(side(V).ravel(), uv[..., 0].ravel())}))) for x in (s[0], s[-1])]
    at = lambda x, y, dep=0.: np.array([np.interp(x, s, P[:, 0]) - n[0] * dep, y, np.interp(x, s, P[:, 2]) - n[1] * dep]); uu = lambda x: U0 + (x - s[0]) / (s[-1] - s[0]) * (U1 - U0); W, WU = [], []
    def face(a, b, y0, y1): q = quad(at(a, y0), at(b, y0), at(b, y1), at(a, y1)); W.append(q); WU.append(np.stack([np.where(np.abs(side(q) - side(at(a, 0))) < 1e-3, uu(a), uu(b)), v(q[..., 1])], -1))
    X = sorted({0., L, *[float(x) for x in s]}); y1 = 7.0
    for a, b in zip(X, X[1:]):
        if b - a > 1e-3: face(a, b, TOP if a >= -1e-6 and b <= L + 1e-6 else 0., y1)
    k.add("podstone", np.concatenate(W), node="optus_podium", uv=np.concatenate(WU)); q = lambda *c: quad(*c)
    J = [q(at(x, 0), at(x, 0, .5), at(x, TOP, .5), at(x, TOP)) for x in (0., L)]; J = np.concatenate(J); k.add("podstone", J, node="optus_podium", uv=np.stack([off(J) / TILE, v(J[..., 1])], -1))
    k.add("gate1_in", np.concatenate([q(at(0, 0, .5), at(0, 0, DEEP), at(0, TOP, DEEP), at(0, TOP, .5)), q(at(L, 0, .5), at(L, 0, DEEP), at(L, TOP, DEEP), at(L, TOP, .5)), q(at(0, 0, DEEP), at(L, 0, DEEP), at(L, TOP, DEEP), at(0, TOP, DEEP)),
        *[q(at(a, TOP, 0), at(b, TOP, 0), at(b, TOP, DEEP), at(a, TOP, DEEP)) for a, b in zip(np.linspace(0, L, 9), np.linspace(0, L, 9)[1:])]]), node="optus_podium")
    k.add("gate1_floor", np.concatenate([q(at(a, .06, -.4), at(b, .06, -.4), at(b, .06, DEEP), at(a, .06, DEEP)) for a, b in zip(np.linspace(0, L, 9), np.linspace(0, L, 9)[1:])]), node="optus_podium")
    c = .506 * L; k.add("podstone", (t := tube(at(c, 0, .6), at(c, TOP, .6), .19, .19, 12)), node="optus_podium", uv=np.zeros(t.shape[:2] + (2,)) + [.3, .5 / 3 + .03])
    a, b, y0, y1 = SIGN[0] * L, SIGN[1] * L, TOP - .05, TOP - .05 + SIGN[2]; f = [at(a, y0, -.12), at(b, y0, -.12), at(b, y1, -.12), at(a, y1, -.12)]; bk = [x + np.array([n[0], 0, n[1]]) * -.12 for x in f]
    ab = np.array([at(a, 0), at(b, 0)]); cam = np.array([259.73, 0, 173.86]); r = np.cross(ab[1] - ab[0], [0, 1, 0]) @ (cam - ab[0]) > 0      # the letters read left to right from outside
    fu = np.array([[0, 1], [1, 1], [1, 0], [0, 0]], float); fu = fu if r else fu * [-1, 1] + [1, 0]
    k.add("gate1_board", np.concatenate([np.array([[f[0], f[1], f[2]], [f[0], f[2], f[3]]]), *[q(f[i], bk[i], bk[(i + 1) % 4], f[(i + 1) % 4]) for i in range(4)]]), node="optus_podium", uv=np.concatenate([np.array([[fu[0], fu[1], fu[2]], [fu[0], fu[2], fu[3]]]), np.zeros((8, 3, 2)) + .02]))
    thin(k); k.save(dst); __import__("face_right").fix(dst)      # the bottom tier's steps were drawn from underneath


if __name__ == "__main__": build(*sys.argv[1:3])
