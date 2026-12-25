"""Marvel Stadium's outside, taken to real photos (26 Dec 2026, director: "Do another polish pass on both").

    <python with numpy, pillow> outside.py IN.glb OUT.glb          # IN: marvel.glb after inside.py (sha1 of the input in README)

Measured from Wikimedia Commons "Docklands Stadium, Melbourne, southwest view 20230219 1" (its camera solved on the arch truss, the
roof edge, the sign and the round office, 10-25 px out over 3000) and checked against two close photos of March 2025 and the
Google Earth views of January 2026. What they show and this builds:
  - under the parapet the pale stepped underside of the top tier, a mesh wall and the lounge's ledge, with raking green struts every
    13.5 m and a V of braces in every second bay (the model had one flat sheet of glass);
  - over the parapet an open dark gap up to the roof's underside, and the roof's own steel: rafters every 7.17 m from the edge,
    purlins, crossed braces (the model had a grey ribbed wall);
  - the roof's four corners stand on a green post and a lattice truss that tapers to the tip (the model had solid end walls);
  - the corner quarters in slate blue render with tall mesh windows and a mint drum over them (they were pale panel and blue glass);
  - thin mint trusses, the sign hung under the roof edge, white mullions in the long black window, shades and lights on the terrace.
No photo pixels: every texture is drawn here.
"""
import io, os, sys
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from glbkit import Kit, quad, box, beam, tube, pipe

rng = np.random.default_rng(26)
k = Kit(sys.argv[1]); OUT = "merged_out"; ROOF = "slab_out"      # node names: GroundModels reads them (SHELL, ROOFS "under")
A = lambda *v: np.array(v, float)


def png(im): b = io.BytesIO(); im.save(b, "PNG"); return b.getvalue()
def panel(col, w, h, vs, hs, joint, px=48, noise=2.0, light=None):
    """A wall tile w x h metres: joints at the metres vs along it and hs up it."""
    W, H = int(w * px), int(h * px); a = np.ones((H, W, 3)) * col + rng.normal(0, noise, (H, W, 1))
    a += (np.sin(np.arange(W) / W * 2 * np.pi * 3)[None, :, None] + np.sin(np.arange(H) / H * 2 * np.pi * 2)[:, None, None]) * noise * .5
    im = Image.fromarray(np.clip(a, 0, 255).astype("u1")); d = ImageDraw.Draw(im)
    for v in vs: d.line([(v * px, 0), (v * px, H)], fill=joint, width=2)
    for v in hs: d.line([(0, H - v * px), (W, H - v * px)], fill=joint, width=2)
    return png(im)


# ---- paints
k.paint("outer_slate", rough=.75, tex=panel((96, 101, 138), 4.8, 8.8, (0, 2.4), (0, 4.4), (66, 70, 102)))
k.paint("outer_mint", rough=.55, tex=panel((150, 198, 183), 2.4, 2.2, (0, 1.2), (0, 1.1), (112, 158, 142)))
k.paint("outer_pale", rough=.7, tex=panel((196, 197, 201), 7.2, 3.6, (0, 3.6), (0, .9, 1.8, 2.7), (160, 161, 166)))
k.paint("outer_conc", rough=.9, tex=panel((206, 201, 190), 7.2, 1.2, (0,), (), (170, 165, 154), noise=3.0))
k.paint("outer_mesh", rough=.9, tex=panel((178, 168, 150), 2.0, 1.0, (0, .5, 1.0, 1.5), (.02,), (214, 208, 196), px=64))
im = Image.new("RGB", (256, 256), (118, 110, 100)); d = ImageDraw.Draw(im)
for x in range(0, 256, 32): d.rectangle([x, 0, x + 9, 255], fill=(98, 91, 82))
k.paint("outer_under", rough=.95, tex=png(im))
k.paint("outer_steel", (186, 183, 176), rough=.6); k.paint("outer_green", (138, 186, 168), rough=.5)
k.paint("outer_ledge", (188, 187, 184), rough=.6); k.paint("outer_vent", (92, 90, 88), rough=.8)
k.paint("outer_frame", (226, 226, 224), rough=.6); k.paint("outer_void", (30, 29, 28), rough=.95)
k.paint("outer_tent", (232, 226, 210), rough=.8); k.paint("outer_dark", (40, 41, 44), rough=.5); k.paint("outer_rail", (150, 190, 186), rough=.15, alpha=.28)
k.paint("outer_black", (20, 22, 26), rough=.12); k.paint("in_dark_rim", (66, 61, 57), rough=.8)
k.paint("outer_bulb", (255, 226, 170), rough=.4)
# the mesh windows: dark ramps and tube lights behind a steel grid (5.2 m a bay, 3 panes; 5 m a storey)
W, H, px = 520, 500, 100; im = Image.new("RGB", (W, H), (34, 33, 33)); d = ImageDraw.Draw(im)
d.polygon([(0, 330), (W, 190), (W, 250), (0, 390)], fill=(74, 70, 64)); d.rectangle([0, 40, W, 70], fill=(88, 84, 78)); d.rectangle([0, 440, W, 500], fill=(56, 54, 51))
for x, y in ((60, 110), (250, 130), (400, 100), (150, 300), (350, 330)): d.line([(x, y), (x + 70, y - 14)], fill=(236, 236, 226), width=5)
a = np.asarray(im).astype(float); g = (np.arange(W)[None, :] % 10 < 2) | (np.arange(H)[:, None] % 10 < 2); a[g] = a[g] * .55 + np.array((92, 88, 80)) * .45
im = Image.fromarray(a.astype("u1")); d = ImageDraw.Draw(im)
for x in (0, 173, 346, 519): d.line([(x, 0), (x, H)], fill=(66, 68, 72), width=12 if x in (0, 519) else 6)
for y in (0, 125, 250, 375, 499): d.line([(0, y), (W, y)], fill=(66, 68, 72), width=12 if y in (0, 499) else 5)
k.paint("outer_grid", rough=.6, tex=png(im))


def wall_uv(V, tw, th):
    """Texture places for walls: metres along the wall (along the ring where the wall follows it) and up it."""
    n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9; m = V.mean(1); r = np.hypot(m[:, 0], m[:, 2]); uv = np.zeros(V.shape[:2] + (2,))
    ring = (abs(n[:, 0] * m[:, 2] - n[:, 2] * m[:, 0]) / r < .35) & (abs(n[:, 1]) < .5); flat = abs(n[:, 1]) > .7
    for i in range(3):
        p = V[:, i]; t = np.stack([-n[:, 2], n[:, 0]], 1); u = p[:, 0] * t[:, 0] + p[:, 2] * t[:, 1]; a = np.arctan2(p[:, 2], p[:, 0]); a = a + np.where((np.arctan2(m[:, 2], m[:, 0]) > 2) & (a < 0), 2 * np.pi, 0)
        uv[:, i, 0] = np.where(flat, p[:, 0], np.where(ring, a * 119, u)) / tw; uv[:, i, 1] = 1 - np.where(flat, p[:, 2], p[:, 1]) / th
    return uv


def repaint(node, mat, fn, to, tw, th, out=OUT):
    """The triangles of a paint passing fn, taken out and laid again in the paint `to` with tiles of tw x th metres."""
    n = 0
    for p in k.find(node, mat):
        if p.mat != mat: continue
        go = p.keep & np.asarray(fn(p.V.mean(1)), bool)
        if go.any(): V = p.V[go].copy(); p.keep &= ~go; k.add(to, V, uv=wall_uv(V, tw, th), node=out); n += len(V)
    print("repaint", mat, "->", to, n)


az = lambda V: np.degrees(np.arctan2(V[..., 2], V[..., 0]))
rad = lambda V: np.hypot(V[..., 0], V[..., 2])
near = lambda v, y: abs(v - y) < .06

# ---- the ring: outer line of the bands at 27.7 m, and how high the parapet stands at each bearing (36.5 along the wings)
B = np.concatenate([p.V.reshape(-1, 3) for p in k.find("merged", "bowlband")]); o = B[abs(B[:, 1] - 27.7) < .2]; q = np.round(az(o), 1)
R = np.array([o[q == u][np.argmax(rad(o[q == u]))][[0, 2]] for u in np.unique(q)])
hi = B[B[:, 1] > 33]; ha = az(hi); Ra = np.degrees(np.arctan2(R[:, 1], R[:, 0]))
ds = [abs((ha - a + 180) % 360 - 180) for a in Ra]; top = np.array([hi[d < max(1.3, d.min() + .1)][:, 1].max() for d in ds])
C = np.vstack([R, R[:1]]); S = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; L = S[-1]; wing = top > 35
Tn = np.roll(R, -1, 0) - np.roll(R, 1, 0); Tn /= np.linalg.norm(Tn, axis=1)[:, None]; N = np.stack([-Tn[:, 1], Tn[:, 0]], 1); N *= np.sign((N * -R).sum(1))[:, None]   # N points in
FOOT = np.where(wing, 32.0, top - .15)


def at(s, d, y):
    """The point s metres round the ring, d in from its outer line."""
    s = np.mod(s, L); i = np.searchsorted(S, s, "right") - 1; i = np.clip(i, 0, len(R) - 1); t = (s - S[i]) / (S[i + 1] - S[i]); j = (i + 1) % len(R)
    n = N[i] * (1 - t) + N[j] * t; n /= np.linalg.norm(n); p = R[i] * (1 - t) + R[j] * t + n * d; return A(p[0], y, p[1])
foot = lambda s: np.interp(np.mod(s, L), S, np.r_[FOOT, FOOT[:1]])


def sweep(mat, d0, y0, d1, y1, tile=(7.2, 1.2), node=OUT):
    """A band right round the ring from (d0, y0) to (d1, y1); y a number or one per ring point."""
    a = np.c_[R + N * d0, np.broadcast_to(y0, len(R))][:, [0, 2, 1]]; b = np.c_[R + N * d1, np.broadcast_to(y1, len(R))][:, [0, 2, 1]]
    a2, b2 = np.roll(a, -1, 0), np.roll(b, -1, 0); V = np.concatenate([np.stack([a, b, a2], 1), np.stack([a2, b, b2], 1)]); w = np.hypot(d1 - d0, np.max(np.abs(np.subtract(y1, y0))))
    u0, u1 = S[:-1] / tile[0], S[1:] / tile[0]; z = np.zeros(len(R)); o = z + w / tile[1]
    k.add(mat, V, uv=np.concatenate([np.stack([np.stack([u0, z], 1), np.stack([u0, o], 1), np.stack([u1, z], 1)], 1), np.stack([np.stack([u1, z], 1), np.stack([u0, o], 1), np.stack([u1, o], 1)], 1)]), node=node)


# ---- 1. parapet down to the photo's height (34.4 over 32.0), glass and ribbed wall out, steps in
def lower(V):
    y = V[:, 1]; a = az(V); w = np.interp(a, np.degrees(np.arctan2(R[:, 1], R[:, 0]))[np.argsort(np.arctan2(R[:, 1], R[:, 0]))], top[np.argsort(np.arctan2(R[:, 1], R[:, 0]))], period=360) > 34.6
    g = w & (y > 33); V[g, 1] = 34.4 - (36.5 - y[g]) * 2.4 / 2.6; return V
k.bend("merged", "bowlband", lower)
for m in ("concrete", "soffit"):          # the parapet's own cap and foot
    k.bend("merged", m, lambda V: np.where(((V[:, 1] > 34.6) & (V[:, 1] < 36.6) & (rad(V) > 100))[:, None], V * [1, 0, 1] + np.c_[0 * V[:, 0], 34.4 - (36.5 - V[:, 1]) * 2.4 / 2.6, 0 * V[:, 0]], np.where((near(V[:, 1], 33.9) & (rad(V) > 100))[:, None], V * [1, 0, 1] + [0, 32.0, 0], V)))
print("glass", k.drop("merged", "bowlglass", lambda c: (c[:, 1] > 27.8) & (c[:, 1] < 34.5)), "ribbed wall", k.drop("merged", "upperwall"), "old struts", k.drop("merged", "teal", lambda c: (c[:, 1] > 27.6) & (c[:, 1] < 34.2) & (rad(c) > 104)))

def cut(V, y):
    """Triangles split by the level y: (below, above)."""
    lo, hi_ = [], []
    for t in V:
        d = t[:, 1] - y
        if (d <= 1e-6).all(): lo.append(t); continue
        if (d >= -1e-6).all(): hi_.append(t); continue
        for side, out in ((-1, lo), (1, hi_)):
            P = []
            for i in range(3):
                a, b = t[i], t[(i + 1) % 3]; da, db = d[i] * side, d[(i + 1) % 3] * side
                if da >= 0: P.append(a)
                if da * db < 0: P.append(a + (b - a) * da / (da - db))
            out += [np.array([P[0], P[i], P[i + 1]]) for i in range(1, len(P) - 1)]
    return np.array(lo).reshape(-1, 3, 3), np.array(hi_).reshape(-1, 3, 3)


# the dark wall behind the top rows: over the parapet it is drawn from the bowl only (Oval3DTurf ONE_SIDED), open from the street
for p in k.find("merged", "in_dark"):
    if p.mat != "in_dark": continue
    g = p.keep & (p.V[..., 1].max(1) > 34.5) & (rad(p.V).min(1) > 100) & (rad(p.V).max(1) - rad(p.V).min(1) < 8)
    lo, up_ = cut(p.V[g], 33.9); p.keep &= ~g; k.add("in_dark", lo, node="merged_in"); nn = np.cross(up_[:, 1] - up_[:, 0], up_[:, 2] - up_[:, 0]); m = up_.mean(1); f_ = (nn * m * [1, 0, 1]).sum(1) > 0; up_[f_] = up_[f_][:, ::-1]
    k.add("in_dark_rim", up_, node="merged_in"); print("dark wall", g.sum(), "->", len(lo), len(up_))
n = 6; D0, D1, YB = .5, 5.0, 28.5
sweep("outer_conc", 0, FOOT, D0, FOOT)
for i in range(n):
    f0, f1 = i / n, (i + 1) / n; d0, d1 = D0 + (D1 - D0) * f0, D0 + (D1 - D0) * f1; y0, y1 = FOOT + (YB - FOOT) * f0, FOOT + (YB - FOOT) * f1
    sweep("outer_conc", d0, y0, d1, y0 - .06); sweep("outer_conc", d1, y0 - .06, d1, y1)
sweep("outer_mesh", D1, YB, D1, 27.6, (2.0, 1.0)); sweep("outer_ledge", D1, 27.95, .15, 27.74)
V = []; step = L / round(L / 13.48); s0 = 673.6; G = []
for i in range(round(L / 13.48)):
    s = s0 + i * step; f = foot(s); a, b = at(s, .75, f - .05), at(s, 4.3, 27.75); t = (at(s + .1, 0, 0) - at(s - .1, 0, 0)); t /= np.linalg.norm(t); ax = b - a; up = np.cross(ax, t); up /= np.linalg.norm(up); up *= np.sign(up[1])
    for z0, z1, w in ((-.24, -.18, None), (.18, .24, None), (-.05, .05, 1)):      # an I beam that tapers downward
        o0, o1 = (1.0, .55) if w is None else (1.0, .55); q0, q1, q2, q3 = a - up * o0, b - up * o1, b, a; l, h = t * z0, t * z1
        G += [quad(q0 + l, q1 + l, q2 + l, q3 + l), quad(q0 + h, q1 + h, q2 + h, q3 + h), quad(q0 + l, q1 + l, q1 + h, q0 + h)]
    G += [quad(a - up * 1.0 - t * .24, b - up * .55 - t * .24, b - up * .55 + t * .24, a - up * 1.0 + t * .24)]
    if i % 2 == 0:                          # a V of two braces in this bay (the photo's bay from 673.6 to 687.1)
        m = at(s + step / 2, 1.2, 27.85)
        for e in (s, s + step): G += [tube(at(e, .8, foot(e) - .5), m, .13, .13, 6)]
k.add("outer_green", np.concatenate(G), node=OUT)
V = []
for s in np.arange(0, L, L / round(L / 4.5)):          # the ledge's low round vents
    c = at(s, 1.3, 27.8); t = at(s + .1, 1.3, 0) - at(s - .1, 1.3, 0); t /= np.linalg.norm(t); r = np.linspace(0, np.pi, 6); P = [c + t * .75 * np.cos(x) + A(0, .42 * np.sin(x), 0) for x in r]; back = at(s, 2.2, 0) - at(s, 1.3, 0)
    V += [np.array([[c, P[i], P[i + 1]] for i in range(5)])] + [quad(P[i], P[i + 1], P[i + 1] + back, P[i] + back) for i in range(5)]
k.add("outer_vent", np.concatenate(V), node=OUT)
V = []
for s in np.arange(0, L, L / round(L / 1.55)):          # mullions over the long black window (24.9 to 26.3)
    t = at(s + .1, 0, 0) - at(s - .1, 0, 0); t /= np.linalg.norm(t); a, b = at(s, -.06, 24.9), at(s, -.06, 26.3); w = t * .055; V += [quad(a - w, b - w, b + w, a + w)]
k.add("outer_frame", np.concatenate(V), node=OUT)

# ---- 2. the roof: open corners on trusses, its underside and steel
k.drop("slab_roof", "soffit", lambda c: (c[:, 1] < 42.6) & (c[:, 1] > 34.2) & (c[:, 1] != 42.1))
W0, W1, E0, E1 = A(-124.1, 0, -45.2), A(-67.5, 0, 113.3), A(127.5, 0, 44.3), A(70.8, 0, -114.6)
G, ST = [], []
under = lambda c: (c[:, 1] > 42.6) & (rad(c) > 60)
repaint("slab_roof", "soffit", under, "outer_under", 2.4, 2.4, ROOF); print("old edge steel", k.drop("slab_roof", "white", lambda c: c[:, 1] > 42))
for P0, P1 in ((W0, W1), (E0, E1)):
    e = P1 - P0; Le = np.linalg.norm(e); e /= Le; n = A(-e[2], 0, e[0]); n *= np.sign((n * -(P0 + P1)).sum())
    T = np.r_[0.25, 4.2 + 7.17 * np.arange(0, 24)]; T = np.r_[T[T < Le - 1], Le - .25]; reach = []
    for t in T:
        r = 40.0; reach.append(r)
        a, b = P0 + e * t + n * .3 + A(0, 42.5, 0), P0 + e * t + n * r + A(0, 42.5, 0); ST += [beam(a, b, .34, .8), beam(a - A(0, .42, 0), b - A(0, .42, 0), .5, .07)]
    for j, d_ in enumerate((5.0, 10.0, 15.0, 20.0, 25.0, 30.0, 35.0, 40.0)):
        for i in range(len(T) - 1):
            if d_ < min(reach[i], reach[i + 1]) + .5: ST += [beam(P0 + e * T[i] + n * d_ + A(0, 42.3, 0), P0 + e * T[i + 1] + n * d_ + A(0, 42.3, 0), .2, .28)]
    for i in range(1, len(T) - 2, 3):       # crossed braces in every third bay
        for d_ in np.arange(0, min(reach[i], reach[i + 1]) - 6, 10.0):
            a, b = P0 + e * T[i], P0 + e * T[i + 1]; y = A(0, 42.2, 0); ST += [tube(a + n * d_ + y, b + n * (d_ + 10) + y, .1, .1, 5), tube(b + n * d_ + y, a + n * (d_ + 10) + y, .1, .1, 5)]
    # the corner trusses: along the end's edge from the tip, a post 10 m in, the foot of the lattice 37.2 m up
    for tip, side in ((P0, 1), (P1, -1)):
        u = n * (1 if True else 0); v = e * side; Lc = 38.0; pan = np.r_[0, 5, 10, np.arange(14, Lc + 1, 4)]
        ch = lambda s: 41.7 - (41.7 - 37.2) * min(s / 10, 1); lim = lambda s: 42.25 if s < 41 else 42.25 - (s - 41) / 11 * 1.7
        t1 = [tip + u * s + v * .4 + A(0, lim(s), 0) for s in pan]; t2 = [tip + u * s + v * 5.4 + A(0, lim(s), 0) for s in pan]; bo = [tip + u * s + v * 2.9 + A(0, ch(s), 0) for s in pan]
        for c, r in ((t1, .3), (t2, .3), (bo, .34)): G += [tube(c[i], c[i + 1], r, r, 8) for i in range(len(c) - 1)]
        for i in range(len(pan) - 1):
            x, y = (i, i + 1) if i % 2 else (i + 1, i); G += [tube(t1[x], bo[y], .16, .16, 6), tube(t2[x], bo[y], .16, .16, 6), tube(t1[i], t2[i], .13, .13, 6), tube(t1[i], t2[i + 1], .1, .1, 5)]
            if pan[i] >= 10: G += [tube(t1[i], bo[i], .13, .13, 6), tube(t2[i], bo[i], .13, .13, 6)]
        c = tip + u * 10 + v * 2.9; G += [tube(c + A(0, 8.6, 0), c + A(0, 37.3, 0), .5, .5, 12)]
        for w in (u * 4.5 + v * 1.0, -u * 3.0 + v * 4.0): G += [tube(c + A(0, 37.0, 0), c + w + A(0, 24.0, 0), .24, .24, 8)]
k.add("outer_green", np.concatenate(G), node=OUT); k.add("outer_steel", np.concatenate(ST), node=ROOF);


def thin(p, big, small):
    """The boxy truss members of a paint made thinner: every corner goes in along the faces that meet there."""
    V = p.V; q = np.round(V.reshape(-1, 3) * 500).astype(int); _, ix = np.unique(q, axis=0, return_inverse=True); ix = ix.reshape(-1, 3); par = np.arange(ix.max() + 1)
    def f(a):
        while par[a] != a: par[a] = par[par[a]]; a = par[a]
        return a
    for a, b, c in ix: par[f(a)] = f(b); par[f(b)] = f(c)
    comp = np.array([f(a) for a in ix[:, 0]]); nn = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); nn /= np.linalg.norm(nn, axis=1)[:, None] + 1e-9; out = V.copy(); done = 0
    for c in np.unique(comp):
        t = np.where(comp == c)[0]; v = V[t].reshape(-1, 3); m = v.mean(0)
        if len(t) == 12:                      # a straight box: shrink across its length
            w, e = np.linalg.eigh(np.cov((np.unique(v.round(4), axis=0) - m).T)); s = 2 * np.sqrt(max(w[0], 0)); a = e[:, 2]
            if s < big: continue
            l = ((v - m) @ a)[:, None] * a; out[t] = (m + l + (v - m - l) * small[0] / s).reshape(-1, 3, 3); done += 1
        elif len(t) > 12:                     # a bent chord: corners in along their faces
            I = ix[t]; cn = {}
            for j, tri in enumerate(I):
                for g in tri:
                    L_ = cn.setdefault(g, [])
                    if all(abs(nn[t[j]] @ x) < .9 for x in L_): L_.append(nn[t[j]])
            cen = {}
            for j, tri in enumerate(I):
                for g in tri: cen.setdefault(g, []).append(j)
            sign = np.sign((nn[t] * (V[t].mean(1) - m)).sum(1))
            for j, tri in enumerate(I):
                for h, g in enumerate(tri):
                    P = V[t[j], h]; local = v[np.linalg.norm(v - P, axis=1) < 2.0].mean(0); mv = np.zeros(3)
                    for x in cn[g]:
                        dd = (local - P) @ x
                        if abs(dd) > .15: mv += x * np.sign(dd) * small[1]
                    out[t[j], h] = P + mv
            done += 1
    print("thinner", p.node, done); return out


for p in k.find("slab_roof", "teal"):
    V = thin(p, 1.0, (.32, .27))[p.keep]; p.keep[:] = False; k.add("outer_green", V, node="slab_truss")
for p in k.find("nocast_web", "teal"):
    V = thin(p, .4, (.3, 0))[p.keep]; p.keep[:] = False; k.add("outer_green", V, node="nocast_truss")
for p in k.find("merged", "teal"):
    V = thin(p, .7, (.34, .12))[p.keep]; p.keep[:] = False; g = V.mean(1)[:, 1] >= 44; k.add("outer_green", V[g], node="slab_truss"); k.add("outer_green", V[~g], node=OUT)

# ---- 3. the corner quarters: slate render to 27.5 m, tall mesh windows, the mint drum over them
corner = lambda V: (rad(V) > 112)
for m in ("bluepanel", "podiumpanel", "concrete"):
    k.bend("merged", m, lambda V: V + np.where((corner(V) & near(V[:, 1], 22))[:, None], [0, 6.3, 0], 0) + np.where((corner(V) & near(V[:, 1], 16) & (m != "concrete"))[:, None], [0, 8.0, 0], 0))
k.bend("merged", "curtain", lambda V: V * [1, 0, 1] + np.c_[0 * V[:, 0], 28.2 + (V[:, 1] - 24) / 7 * 4.6, 0 * V[:, 0]])
k.bend("merged", "silver", lambda V: V + np.where((near(V[:, 1], 31) & corner(V))[:, None], [0, 1.8, 0], 0))
k.bend("merged", "atlas1", lambda V: V + np.where((near(V[:, 1], 16) & corner(V))[:, None], [0, 8.0, 0], 0))
sw = lambda c: (az(c) > 95) & (az(c) < 139)
# the two towers and the terrace at the photo's heights (terrace deck 16.2, tanks to 21, towers 28.4 and 29.6)
west = lambda V: (V[:, 0] < -86) & (V[:, 2] > -12) & (V[:, 2] < 88) & (rad(V) > 104)
for m in ("podiumpanel", "bluepanel", "concrete", "slate", "paving"):
    k.bend("merged", m, lambda V: V + np.where((near(V[:, 1], 27.4) & (V[:, 0] < -70) & (V[:, 2] > 75))[:, None], [0, 1.0, 0], 0) + np.where((near(V[:, 1], 27.4) & (V[:, 0] < -105) & (V[:, 2] < 15) & (V[:, 2] > -40))[:, None], [0, 2.2, 0], 0))
for m in ("canvas", "white", "glass", "paving", "podiumpanel", "shopglass", "tank", "concrete"):
    def lift(V, m=m):
        y = V[:, 1]; g = west(V) & (y > 12) & (y < 21) & ((m != "concrete") | (rad(V) > 112)); return V + np.where((g & near(y, 11.6))[:, None], [0, 1.6, 0], 0) + np.where(g[:, None], np.c_[0 * y, np.where(y < 18.5, 3.0, .7), 0 * y], 0)
    k.bend("merged", m, lift)
repaint("merged", "bowlglass", lambda c: (c[:, 1] > 24.8) & (c[:, 1] < 26.4), "outer_black", 4, 4); repaint("merged", "bowlglass", lambda c: (c[:, 1] > 14.2) & (c[:, 1] < 21.5) & (az(c) > 128) & (az(c) < 178), "outer_pale", 7.2, 3.6)
repaint("merged", "bowlband", lambda c: c[:, 1] > 0, "outer_pale", 7.2, 3.6); repaint("merged", "shopglass", lambda c: west(c), "outer_black", 4, 4); repaint("merged", "glass", lambda c: west(c) & (c[:, 1] > 12), "outer_rail", 4, 4)
repaint("merged", "podiumpanel", lambda c: sw(c), "outer_slate", 4.8, 8.8); repaint("merged", "podiumpanel", lambda c: c[:, 1] > -9, "outer_pale", 7.2, 3.6); repaint("merged", "bluepanel", lambda c: c[:, 1] > -9, "outer_slate", 4.8, 8.8)
repaint("merged", "curtain", lambda c: c[:, 1] > 0, "outer_mint", 2.4, 2.2)
def tall(p): return near(p.V[..., 1].max(1), 24) & near(p.V[..., 1].min(1), 9)
for p in k.find("merged", "atlas1"):
    g = p.keep & near(p.V[..., 1].max(1), 24.0) & (p.V[..., 1].min(1) > 8.9)
    V = p.V[g].copy(); p.keep &= ~g; uv = wall_uv(V, 5.2, 5.0); k.add("outer_grid", V, uv=uv, node=OUT); print("mesh windows", len(V))

# slate piers between the mesh windows, three windows to a quarter (Google Earth, January 2026, gate 6 corner)
def slab(c, t, w, d, y0, y1): o = A(c[0], 0, c[2]) / np.hypot(c[0], c[2]); o = o - t * (o @ t); o /= np.linalg.norm(o); return box(A(c[0], (y0 + y1) / 2, c[2]) + o * (d / 2 - .1), t * w / 2, A(0, (y1 - y0) / 2, 0), o * d / 2)
Q = np.concatenate([v[0] for v in k.new[(OUT, "outer_grid", False)]]).reshape(-1, 3); Q = Q[near(Q[:, 1], 24)]; V = []
for lo_, hi__ in ((-172, -142), (108, 133), (-65, -47), (8, 38)):
    q = Q[(az(Q) > lo_) & (az(Q) < hi__)]; q = q[np.argsort(az(q))]; q = q[np.r_[True, np.linalg.norm(np.diff(q, axis=0), axis=1) > .05]]; s_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]
    for f_ in (1 / 3, 2 / 3):
        c = np.array([np.interp(s_[-1] * f_, s_, q[:, j]) for j in range(3)]); c1 = np.array([np.interp(s_[-1] * f_ + .5, s_, q[:, j]) for j in range(3)]); t = (c1 - c) * [1, 0, 1]; t /= np.linalg.norm(t); V.append(slab(c, t, 1.9, .5, 9.0, 24.1))
V = np.concatenate(V); k.add("outer_slate", V, uv=wall_uv(V, 4.8, 8.8), node=OUT)
# the big plain blocks have a column of windows up each outer face (same views)
for a, b_ in ((A(-51.7, 0, 116.7), A(-40.9, 0, 132.4)), (A(-40.9, 0, 132.4), A(-27.8, 0, 128.9)), (A(107.0, 0, 69.9), A(102.1, 0, 89.7)), (A(-125.9, 0, -19.0), A(-121.9, 0, -7.7))):
    t = (b_ - a) / np.linalg.norm(b_ - a); o = A(t[2], 0, -t[0]); o *= np.sign(o @ (a + b_)); L_ = np.linalg.norm(b_ - a)
    for f_ in (.3, .7):
        for y0 in np.arange(11.5, 26, 4.6):
            c = a + t * L_ * f_ + o * .04; q = quad(c - t * .8 + A(0, y0, 0), c + t * .8 + A(0, y0, 0), c + t * .8 + A(0, y0 + 3.0, 0), c - t * .8 + A(0, y0 + 3.0, 0)); k.add("outer_black", q, node=OUT)
            q = np.concatenate([box(c + A(0, y, 0), t * 1.0, A(0, .1, 0), o * .16) for y in (y0, y0 + 3.0)]); k.add("outer_slate", q, uv=wall_uv(q, 4.8, 8.8), node=OUT)

# ---- 4. the west sign on the lowered parapet, 5.5 m tall (photo: 34.9 to 40.4 m)
o0, o1 = A(-107.6, 0, 21.4), A(-96.4, 0, 52.9); u0 = (o1 - o0) / np.linalg.norm(o1 - o0); m0 = A(u0[2], 0, -u0[0])
def hang(V):
    d = V - o0; a, b = d @ u0, d @ m0; g = (a > -1.5) & (a < 35) & (abs(b) < 3.0) & (V[:, 1] > 36.2) & (V[:, 1] < 44.2)
    return np.c_[V[:, 0], np.where(g, 34.9 + (V[:, 1] - 36.5) * 5.5 / 7.1, V[:, 1]), V[:, 2]]
for m in ("sign_marvel", "sign_stadium", "signblack", "silver"): k.bend("merged", m, hang)

# ---- 5. the south-west tower's window, slot and dock door (photo: 24.0 to 20.9 m, 27 to 24 m, 20.3 to 14.2 m)
F0, F1 = A(-90.6, 0, 83.6), A(-86.5, 0, 94.9); f = lambda s, y, out=.0: F0 + (F1 - F0) * s + A(0, y, 0) + A(-.94, 0, .34) * out
def pane(mat, s0, s1, y0, y1, out, tile=None):
    q = quad(f(s0, y0, out), f(s1, y0, out), f(s1, y1, out), f(s0, y1, out)); k.add(mat, q, uv=wall_uv(q, *(tile or (5.2, 5.0))), node=OUT)
pane("outer_grid", .09, .5, 20.9, 24.0, .05); pane("outer_dark", .455, .5, 24.0, 27.0, .06); pane("outer_void", .09, .5, 14.2, 20.3, .05); pane("outer_grid", .15, .42, 14.6, 19.9, .08)
V = [box(f(s, (y0 + y1) / 2, .12), A(-.94, 0, .34) * .12, A(0, (y1 - y0) / 2, 0), (F1 - F0) / 12 * .09) for s, y0, y1 in ((.09, 14.2, 24.0), (.5, 14.2, 27.0))] + [box(f(.295, y, .14), A(-.94, 0, .34) * .14, A(0, .12, 0), (F1 - F0) * .205) for y in (20.3, 20.85, 24.0)]
q = np.concatenate(V); k.add("outer_slate", q, uv=wall_uv(q, 4.8, 8.8), node=OUT)

# the tower stands on a concrete base (photo: slate from 13.8 m up)
for key in [x for x in k.new if x[0] == OUT and x[1] == "outer_slate"]:
    L0 = k.new.pop(key)
    for v, n_, uv, col in L0:
        t = (az(v.mean(1)) > 129) & (az(v.mean(1)) < 138) & (v[..., 1].min(1) < 1) & (v[..., 1].max(1) > 28)
        if (~t).any(): k.new.setdefault(key, []).append((v[~t], n_[~t], uv[~t], None))
        if t.any(): lo, up_ = cut(v[t], 13.8); k.add("outer_conc", lo, uv=wall_uv(lo, 7.2, 2.4), node=OUT); k.add("outer_slate", up_, uv=wall_uv(up_, 4.8, 8.8), node=OUT)

# ---- 6. the terrace: four shades and one arched awning, clear rail, strings of lights (photo positions along the west front)
T0, T1 = A(-109.0, 0, 22.0), A(-100.0, 0, 56.0); tu = (T1 - T0) / np.linalg.norm(T1 - T0); tn = A(-.965, 0, .26)
def shade(c, w=2.1, h=1.2):
    c = np.array(c); r = [c + A(x * w, 0, z * w) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; ap = c + A(0, h, 0); V = []
    for i in range(4):
        a, b = r[i], r[(i + 1) % 4]; m1_, m2_ = a * .55 + ap * .45 - A(0, .18, 0), b * .55 + ap * .45 - A(0, .18, 0); V += [quad(a, b, m2_, m1_), np.array([[m1_, m2_, ap]])]
    return np.concatenate(V + [tube(c - A(0, 2.6, 0), ap, .05, .05, 6)])
V = [shade(T0 + tu * s + tn * 2.6 + A(0, 19.0, 0)) for s in (3.0, 7.6, 24.6, 29.4)]; k.add("outer_tent", np.concatenate(V), node=OUT)
V, BL = [], []
for s in np.arange(0, 35, 5.8):
    a = T0 + tu * s + tn * .4 + A(0, 20.6, 0); b = T0 + tu * (s + 2.9) + tn * 5.0 + A(0, 20.1, 0)
    for p, q in ((a, b), (b, T0 + tu * (s + 5.8) + tn * .4 + A(0, 20.6, 0))):
        t = np.linspace(0, 1, 9); c = p + (q - p) * t[:, None] - A(0, 1, 0) * (4 * t * (1 - t) * .5)[:, None]; V += [tube(c[i], c[i + 1], .015, .015, 3) for i in range(8)]; BL += [box(x, A(.06, 0, 0), A(0, .08, 0), A(0, 0, .06)) for x in c[1:-1]]
    V += [tube(b - A(0, 3.6, 0), b, .04, .04, 5)]
k.add("outer_dark", np.concatenate(V), node=OUT); k.add("outer_bulb", np.concatenate(BL), node=OUT)
k.save(sys.argv[2]); print(sum(int(p.keep.sum()) for p in k.prims), "kept,", sum(len(v[0]) for l in k.new.values() for v in l), "new")
