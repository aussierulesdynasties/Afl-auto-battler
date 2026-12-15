"""The MCG's seven public gates, built to recent photos (2022-2026) and placed on the model's own walls.

Every gate front is drawn here: canopies and their name bands, pillars with the gate roundels, the glazed doors and
the WOMINJEKA bands over them, the ticket booths, Gate 1's sunshade frame (W H Ponsford Stand), Gate 2's louvre
screen (the Members' Pavilion, The Cordner Entrance) and Gate 3's steel galleries (Olympic Stand). The photos are
listed with their dates and sources in afl-review-archive `.claude/review/mcg/round1/refs/notes.tsv`; they are
reference only, and every texture is drawn here. Gate positions: OpenStreetMap (c) OpenStreetMap contributors, ODbL.
Lettering: Montserrat and Cinzel (SIL Open Font Licence), the closest open faces to the signs' lettering.

    python3 tools/grounds/mcg/gates.py        writes assets/grounds/mcg/gates.glb

Frame: the model's (x east, y north, z up from the plaza, origin as tools/grounds/ge/grounds.json "mcg"). Each gate
is laid out in its own frame: `a` along the wall (to the right, facing the gate from outside), `b` out from the wall,
`z` up. Each gate's wall point and facing are measured off assets/grounds/mcg/mcg.glb by rays, so the fronts sit
on the model's walls. Not built yet (named in the fault list rather than faked): the Ponsford statue at Gate 1, the
Anthony Pryor sculpture at Gate 6, the MCC crests on the name bands.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
MODEL = os.path.join(ROOT, "assets", "grounds", "mcg", "mcg.glb")
OUT = os.path.join(ROOT, "assets", "grounds", "mcg", "gates.glb")
FONT_DIR = os.environ.get("MCG_FONTS", os.path.join(HERE, "fonts"))
ORIGIN = (-37.8199846, 144.9834924)
M_LAT = 110574.0
M_LON = 111320.0 * math.cos(math.radians(ORIGIN[0]))
# OpenStreetMap's gate nodes (entrance=main, ref 1-7), read 2026-11-30
GATE_LL = {1: (-37.8198285, 144.9816520), 2: (-37.8187723, 144.9827290), 3: (-37.8188263, 144.9843814),
           4: (-37.8197522, 144.9850319), 5: (-37.8205828, 144.9848106), 6: (-37.8210808, 144.9839170),
           7: (-37.8208316, 144.9825545)}
rng = np.random.default_rng(11)


# ------------------------------------------------------------------ textures (all drawn here)
def font(name, px, wght=None):
    f = ImageFont.truetype(os.path.join(FONT_DIR, name), px)
    if wght is not None:
        try:
            f.set_variation_by_axes([wght])
        except Exception:
            pass
    return f


def noisy(w, h, base, n=3.0):
    return np.clip(np.zeros((h, w, 3)) + np.array(base, float) + rng.normal(0, n, (h, w, 1)), 0, 255)


def img(a):
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB")


def tex_concrete(base=(176, 172, 164), panel=(3.0, 1.5), px=40, tile=6.0):
    """Precast concrete in panels (Gate 5, 7 photos: raw grey precast with fine joints and streaks)."""
    n = int(tile * px)
    y, x = np.mgrid[0:n, 0:n] / px
    a = noisy(n, n, base, 3.0)
    cell = np.floor(x / panel[0]) + 31 * np.floor(y / panel[1])
    a += ((np.sin(cell * 12.9898) * 43758.5453 % 1.0)[..., None] - 0.5) * 7.0
    a[((x % panel[0]) < 0.02) | ((y % panel[1]) < 0.02)] -= 30
    a -= (np.clip(np.sin(x * 9.1) * 0.5 + rng.normal(0, 0.3, (n, n)), 0, 1) * 4)[..., None]
    return img(a), (tile, tile)


def tex_paving(px=24, tile=12.0, step=0.6):
    """The plazas (Gates 1, 2, 3, 5, 7 photos): pale grey concrete pavers, faint joints, a little staining."""
    n = int(tile * px)
    y, x = np.mgrid[0:n, 0:n] / px
    a = noisy(n, n, (212, 203, 194), 3.0)     # PC check 2: (186,183,176) read dark and green-teal under the open sky light
    cell = np.floor(x / step) + 53 * np.floor(y / (step * 2))
    a += ((np.sin(cell * 78.233) * 43758.5453 % 1.0)[..., None] - 0.5) * 6.0
    a[((x % step) < 0.02) | ((y % (step * 2)) < 0.02)] -= 18
    return img(a), (tile, tile)


def tex_glass(mull=1.5, transom=None, frame=(70, 74, 78), pane=(38, 46, 54), px=40, w=None, h=3.0):
    """Dark glazing with mullions every `mull` m (and a transom at `transom` m) over one bay."""
    w = w or mull
    W, H = int(w * px), int(h * px)
    a = noisy(W, H, pane, 2.0)
    yy = np.arange(H)[:, None] / px
    a += (yy / h * 14.0)[..., None]                  # the sky's reflection, brighter up the pane
    xs = np.arange(W) / px
    a[:, (xs % mull) < 0.07] = frame
    if transom:
        a[np.abs((h - yy[:, 0]) - transom) < 0.04] = frame
    a[:3] = frame
    a[-3:] = frame
    return img(a), (w, h)


def tex_doors(w=1.6, h=3.0, frame=(60, 62, 66), px=60):
    """Glass doors under the canopies: a pair of leaves per bay, push bars, a head transom."""
    W, H = int(w * px), int(h * px)
    a = noisy(W, H, (30, 36, 42), 2.0)
    yy = np.arange(H)[:, None] / px
    a += ((h - yy) / h * 10.0)[..., None]
    xs = np.arange(W) / px
    a[:, (xs < 0.06) | (xs > w - 0.06) | (np.abs(xs - w / 2) < 0.03)] = frame
    a[np.abs((h - yy[:, 0]) - 2.4) < 0.05] = frame
    a[np.abs((h - yy[:, 0]) - 1.05) < 0.025] = (150, 152, 154)
    return img(a), (w, h)


def tex_flat(c, n=2.0):
    return img(noisy(16, 16, c, n)), (4.0, 4.0)


def tex_text_band(w, h, text, bg, fg, face, size_m, px=100, align="center", pad_m=0.4, wght=None,
                  extra=None, track=0.0):
    """A name band `w` x `h` metres: `text` in `face` with cap height about `size_m` m (photo-measured)."""
    W, H = int(w * px), int(h * px)
    im = Image.new("RGB", (W, H), bg)
    d = ImageDraw.Draw(im)
    f = font(face, int(size_m * px * 1.38), wght)
    def draw(t, cx=None):
        if track:
            widths = [d.textlength(ch, font=f) for ch in t]
            tot = sum(widths) + track * px * (len(t) - 1)
        else:
            tot = d.textlength(t, font=f)
        bb = d.textbbox((0, 0), "H", font=f)
        y = (H - (bb[3] - bb[1])) / 2 - bb[1]
        if cx is None:
            x = (W - tot) / 2 if align == "center" else pad_m * px
        else:
            x = cx * px - tot / 2
        if track:
            for ch, cw in zip(t, widths):
                d.text((x, y), ch, font=f, fill=fg)
                x += cw + track * px
        else:
            d.text((x, y), t, font=f, fill=fg)
    if isinstance(text, (list, tuple)):
        for t, cx in text:
            draw(t, cx)
    else:
        draw(text)
    if extra:
        extra(d, px)
    a = np.asarray(im, float) + rng.normal(0, 1.5, (H, W, 1))
    return img(a), (w, h)


def tex_roundel(num, ring, fg=(20, 20, 20), px=200, d_m=0.8, word="GATE"):
    """The gate roundels (Gate 1, 3, 5, 7 photos): a coloured disc, the number big, GATE small under it."""
    n = int(d_m * px)
    im = Image.new("RGB", (n, n), (120, 122, 124))
    d = ImageDraw.Draw(im)
    d.ellipse([1, 1, n - 2, n - 2], fill=ring)
    f = font("Montserrat.ttf", int(n * 0.55), 700)
    t = str(num)
    bb = d.textbbox((0, 0), t, font=f)
    d.text(((n - (bb[2] - bb[0])) / 2 - bb[0], n * 0.12 - bb[1]), t, font=f, fill=fg)
    f2 = font("Montserrat.ttf", int(n * 0.14), 700)
    bb = d.textbbox((0, 0), word, font=f2)
    d.text(((n - (bb[2] - bb[0])) / 2 - bb[0], n * 0.7 - bb[1]), word, font=f2, fill=fg)
    return im, (d_m, d_m)


def tex_pillar_gate(num, base=(168, 166, 160), px=100, circ=2.83, h=4.6):
    """Gate 1's pillars: grey concrete, white GATE and the number at the top, facing out (Gate 1 photo)."""
    W, H = int(circ * px), int(h * px)
    a = noisy(W, H, base, 3.0)
    im = img(a)
    d = ImageDraw.Draw(im)
    f = font("Montserrat.ttf", 18, 600)
    f2 = font("Montserrat.ttf", 70, 500)
    cx = W * 0.5
    for t, ff, y in (("GATE", f, 0.12), (str(num), f2, 0.17)):
        bb = d.textbbox((0, 0), t, font=ff)
        d.text((cx - (bb[2] - bb[0]) / 2 - bb[0], y * px - bb[1]), t, font=ff, fill=(236, 236, 232))
    return im, (circ, h)


def tex_ticket_booth(w, h=3.3, n=5, px=80):
    """The ticket booths (Gate 5, 7 photos): black panels, a row of windows with stainless sills, 'Ticketing'."""
    W, H = int(w * px), int(h * px)
    a = noisy(W, H, (30, 32, 36), 2.0)
    im = img(a)
    d = ImageDraw.Draw(im)
    pitch = w / n
    for i in range(n):
        x0 = (i * pitch + 0.18) * px
        x1 = ((i + 1) * pitch - 0.18) * px
        d.rectangle([x0, 0.95 * px, x1, 2.25 * px], fill=(58, 66, 74))          # the window
        d.rectangle([x0, 2.25 * px, x1, 2.45 * px], fill=(170, 172, 174))       # its stainless sill
        d.rectangle([x0 + 0.15 * px, 2.75 * px, x1 - 0.15 * px, 2.9 * px], fill=(90, 92, 96))  # speaker grille
    d.rectangle([0, 0, W, 0.75 * px], fill=(24, 34, 58))                         # the navy sign strip
    f = font("Montserrat.ttf", int(0.32 * px), 500)
    bb = d.textbbox((0, 0), "Ticketing", font=f)
    d.text(((W - (bb[2] - bb[0])) / 2 - bb[0], 0.38 * px - (bb[3] - bb[1]) / 2 - bb[1]), "Ticketing", font=f,
           fill=(240, 240, 240))
    return im, (w, h)


# ------------------------------------------------------------------ geometry
class Geo:
    def __init__(self):
        self.mats = {}        # name -> (image, tile (w, h) metres or None for 0..1 UVs, roughness, metallic)
        self.parts = {}       # name -> [verts, uvs, faces]

    def mat(self, name, image_tile, rough=0.9, metal=0.0):
        # Never under 0.85, as the model's own facades and glass (mcg.glb): on the stand shader (Oval3DTurf.light_stands)
        # a glossy face mirrors the sky's light with the grass's green taken out, and the doors, steel and bands read
        # purple on the PC's GPU (check 2026-11-30, archive pc_gates1). The glazing's look is in its texture.
        self.mats[name] = (image_tile[0], image_tile[1], max(rough, 0.85), metal)

    def quad(self, m, p, uv=None, out=None):
        """p: 4 world points (x east, y north, z up) in order round the quad; `out` is the way it faces (glTF
        faces are one-sided): the winding is set from it."""
        V, U, F = self.parts.setdefault(m, [[], [], []])
        p = [np.array(q, float) for q in p]
        if uv is None:  # world-metre UVs along the quad's own edges
            p0, p1, p3 = (np.array(p[i], float) for i in (0, 1, 3))
            ex, ey = p1 - p0, p3 - p0
            lx, ly = np.linalg.norm(ex), np.linalg.norm(ey)
            tw, th = self.mats[m][1]
            uv = [(0, 0), (lx / tw, 0), (lx / tw, ly / th), (0, ly / th)]
        if out is not None and float(np.dot(np.cross(p[1] - p[0], p[2] - p[0]), out)) < 0:
            p, uv = p[::-1], list(uv)[::-1]
        k = len(V)
        V.extend([tuple(map(float, q)) for q in p])
        U.extend(uv)
        F.extend([(k, k + 1, k + 2), (k, k + 2, k + 3)])


class Frame:
    """A gate's own frame: a along the wall, b out of it, z up, from the wall point o."""
    def __init__(self, o, out):
        self.o = np.array(o, float)
        self.w = np.array(out, float) / np.linalg.norm(out)
        self.u = np.array([-self.w[1], self.w[0]])      # to the right, facing the wall from outside
        q = self.o + self.w * 2.0
        self.z0 = land(q[0], q[1])                       # the plaza in front of the gate (real land)

    def P(self, a, b, z):
        q = self.o + self.u * a + self.w * b
        return (q[0], q[1], z + self.z0)

    def D(self, a, b, z):
        q = self.u * a + self.w * b
        return np.array([q[0], q[1], z])


def box(g, F, m, a0, a1, b0, b1, z0, z1, faces="all", mside=None, mtop=None):
    """An axis box in a gate frame. `faces` picks which to draw: f front (+b), k back, l/r the ends, t top, d under."""
    P, D = F.P, F.D
    ms, mt = mside or m, mtop or m
    want = set("fklrtd") if faces == "all" else set(faces)
    if "l" in want:
        want.add("r")
    if "f" in want:
        g.quad(m, [P(a0, b1, z0), P(a1, b1, z0), P(a1, b1, z1), P(a0, b1, z1)], out=D(0, 1, 0))
    if "k" in want:
        g.quad(ms, [P(a1, b0, z0), P(a0, b0, z0), P(a0, b0, z1), P(a1, b0, z1)], out=D(0, -1, 0))
    if "l" in want:
        g.quad(ms, [P(a0, b0, z0), P(a0, b1, z0), P(a0, b1, z1), P(a0, b0, z1)], out=D(-1, 0, 0))
    if "r" in want:
        g.quad(ms, [P(a1, b1, z0), P(a1, b0, z0), P(a1, b0, z1), P(a1, b1, z1)], out=D(1, 0, 0))
    if "t" in want:
        g.quad(mt, [P(a0, b0, z1), P(a0, b1, z1), P(a1, b1, z1), P(a1, b0, z1)], out=D(0, 0, 1))
    if "d" in want:
        g.quad(mt, [P(a0, b1, z0), P(a0, b0, z0), P(a1, b0, z0), P(a1, b1, z0)], out=D(0, 0, -1))


def panel(g, F, m, a0, a1, b, z0, z1, uv=None):
    """A flat face at depth b facing out (+b)."""
    P = F.P
    g.quad(m, [P(a0, b, z0), P(a1, b, z0), P(a1, b, z1), P(a0, b, z1)],
           uv or [(0, 0), (1, 0), (1, 1), (0, 1)], out=F.D(0, 1, 0))


def cylinder(g, F, m, a, b, r, z0, z1, n=20, wrap=None, face_out=0.0):
    """A round pillar; with `wrap`, its texture's centre column faces out of the wall (+b)."""
    for k in range(n):
        t0, t1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        p = lambda t, z: F.P(a + r * math.sin(t), b + r * math.cos(t), z)
        if wrap:
            u0, u1 = 0.5 + k / n, 0.5 + (k + 1) / n
            uv = [(u0, 0), (u1, 0), (u1, 1), (u0, 1)]
        else:
            c = 2 * math.pi * r
            th = g.mats[m][1][1]
            uv = [(k / n * c / g.mats[m][1][0], 0), ((k + 1) / n * c / g.mats[m][1][0], 0),
                  ((k + 1) / n * c / g.mats[m][1][0], (z1 - z0) / th), (k / n * c / g.mats[m][1][0], (z1 - z0) / th)]
        uv = [uv[1], uv[0], uv[3], uv[2]] if wrap else uv
        tm = (t0 + t1) / 2
        g.quad(m, [p(t1, z0), p(t0, z0), p(t0, z1), p(t1, z1)], uv, out=F.D(math.sin(tm), math.cos(tm), 0))


def disc(g, F, m, a, b, z, d, n=24):
    """A round sign facing out (+b), centred at (a, z)."""
    P = F.P
    r = d / 2
    for k in range(n):
        t0, t1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        pts = [P(a, b, z), P(a + r * math.cos(t0), b, z + r * math.sin(t0)), P(a + r * math.cos(t1), b, z + r * math.sin(t1))]
        uv = [(0.5, 0.5), (0.5 + 0.5 * math.cos(t0), 0.5 + 0.5 * math.sin(t0)), (0.5 + 0.5 * math.cos(t1), 0.5 + 0.5 * math.sin(t1))]
        V, U, Fc = g.parts.setdefault(m, [[], [], []])
        q = [np.array(x, float) for x in pts]
        if float(np.dot(np.cross(q[1] - q[0], q[2] - q[0]), F.D(0, 1, 0))) < 0:
            pts, uv = pts[::-1], uv[::-1]
        k0 = len(V)
        V.extend(pts)
        U.extend(uv)
        Fc.append((k0, k0 + 1, k0 + 2))


def tube(g, F, m, p0, p1, r=0.12, n=8):
    """A steel tube between two gate-frame points (a, b, z)."""
    A = np.array(F.P(*p0)); B = np.array(F.P(*p1))
    d = B - A
    L = np.linalg.norm(d)
    d /= L
    s = np.cross(d, [0, 0, 1.0]) if abs(d[2]) < 0.9 else np.cross(d, [1.0, 0, 0])
    s /= np.linalg.norm(s)
    t = np.cross(d, s)
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        o0 = (s * math.cos(a0) + t * math.sin(a0)) * r
        o1 = (s * math.cos(a1) + t * math.sin(a1)) * r
        g.quad(m, [A + o0, A + o1, B + o1, B + o0], [(0, 0), (0.1, 0), (0.1, L / 4), (0, L / 4)], out=o0 + o1)


# ------------------------------------------------------------------ the model's walls
def wall_frames():
    """Each gate's wall point and outward facing on mcg.glb: rays in toward the centre at door height."""
    import trimesh
    sc = trimesh.load(MODEL, force="scene")
    mesh = sc.to_geometry() if hasattr(sc, "to_geometry") else sc.dump(concatenate=True)
    ray = trimesh.ray.ray_triangle.RayMeshIntersector(mesh)
    frames = {}
    for k, (la, lo) in GATE_LL.items():
        e, n = (lo - ORIGIN[1]) * M_LON, (la - ORIGIN[0]) * M_LAT
        L = math.hypot(e, n)
        ue, un = e / L, n / L
        te, tn = un, -ue
        hits = []
        for s in (-3.0, 0.0, 3.0):
            o = np.array([ue * 400 + te * s, LEVEL[k], -(un * 400 + tn * s)])   # glTF frame: y up, z south
            d = np.array([-ue, 0.0, un])
            loc, _, _ = ray.intersects_location([o], [d], multiple_hits=False)
            hits.append((loc[0][0], -loc[0][2]) if len(loc) else None)
        mid = np.array(hits[1])
        if hits[0] is not None and hits[2] is not None:
            t = np.array(hits[2]) - np.array(hits[0])
            out = np.array([-t[1], t[0]])
            if out @ np.array([ue, un]) < 0:
                out = -out
        else:
            out = np.array([ue, un])
        # a ray pair that met two different faces (a tower's side and the glass behind it) gives a slanted wall:
        # face the gate straight out from the ground instead
        if out @ np.array([ue, un]) / np.linalg.norm(out) < math.cos(math.radians(15)):
            out = np.array([ue, un])
        frames[k] = Frame(mid, out)
    return frames


def wall_radius():
    """The model's outer wall, ray-measured 1 m over its floor every degree: bearing -> metres from the centre.
    (16 Dec, the director's f04 "a gap in the floor") Each degree's ray has a ray 0.1 degree either side: at 17, 27 and
    47 degrees an undercroft's side wall lies exactly in the ray's plane, the ray slid along it into the stand (83-90 m
    out, 55 m short of the wall) and the plaza ran in under the bottom tier as long thin slivers whose tips stood up
    through its rows as flecks of pale paving between the seats. A ray reaching in past both its neighbours takes the
    nearer neighbour's wall."""
    import trimesh
    sc = trimesh.load(MODEL, force="scene")
    mesh = sc.to_geometry() if hasattr(sc, "to_geometry") else sc.dump(concatenate=True)
    ray = trimesh.ray.ray_triangle.RayMeshIntersector(mesh)

    def hit(b):
        t = math.radians(b)
        d = np.array([math.sin(t), 0.0, -math.cos(t)])
        loc, _, _ = ray.intersects_location([d * 400 + np.array([0, 1.0, 0])], [-d], multiple_hits=False)
        return float(np.hypot(loc[0][0], loc[0][2])) if len(loc) else 120.0
    out = []
    for b in range(360):
        out.append(max(hit(b), min(hit(b - 0.1), hit(b + 0.1))))
    out = np.array(out)
    return lambda b: float(np.interp(b % 360, np.arange(361), np.r_[out, out[0]]))


LEVEL = {1: 3.0, 2: 3.0, 3: 8.0, 4: 1.5, 5: 1.5, 6: 3.0, 7: 3.0}   # the ray's height (m over the plaza)


# ------------------------------------------------------------------ the plazas
TURF = -4.1        # the turf's height in the model's frame (GroundModels.FIT floor -4.2, turf 0.1 over it)
_TERRAIN = None


def land(x, y):
    """The real bare-earth land (tools/grounds/terrain, Geoscience Australia 5 m LiDAR) in the model's frame. At every
    gate it is the plaza Google Earth shows: 13-14 m above sea level, turf 8 m (status bar, 2026-11-30)."""
    global _TERRAIN
    if _TERRAIN is None:
        sys.path.insert(0, os.path.join(HERE, "..", "terrain"))
        import terrain
        _TERRAIN = terrain.load("mcg")
    return _TERRAIN.height(x, y) + TURF


def plaza(g, walls):
    """The paved ground round the stands, laid on the real land: the model's own plaza is flat at its floor, 1.2 to
    2 m under the real concourse all round and 5 m over the land south-west (the sky showed under the Shane Warne
    Stand). Out to the paved site's edge: OpenStreetMap's site outline joined with the hard ground traced off Esri
    (model/mcg.json plaza_poly). Where the land is steeper than 1 in 6 it is the grassed banks the photos show
    (Gate 6, 2025-07-23), not paving. From 3 m inside the walls, so no gap shows at their foot."""
    import json
    from shapely.geometry import LineString, Polygon
    from shapely.ops import unary_union
    site = Polygon(json.load(open(os.path.join(HERE, "osm_site.json")))["outline"])
    hard = Polygon(json.load(open(os.path.join(HERE, "model", "mcg.json")))["plaza_poly"])
    poly = unary_union([site.buffer(0), hard.buffer(0)])
    def r_out(b):
        t = math.radians(b)
        x = LineString([(0, 0), (500 * math.sin(t), 500 * math.cos(t))]).intersection(poly.exterior)
        pts = [x] if x.geom_type == "Point" else list(getattr(x, "geoms", []))
        return max(math.hypot(p.x, p.y) for p in pts)
    g.mat("paving", tex_paving(), rough=0.95)
    g.mat("grass_bank", tex_flat((92, 112, 58), 4.0), rough=1.0)
    step_b, step_r = 1.0, 2.0
    bs = np.arange(0.0, 360.0, step_b)
    rings = []
    for b in bs:
        r0 = walls(b) - 3.0
        r1 = max(r_out(b), r0 + 8.0)
        n = max(2, int(math.ceil((r1 - r0) / step_r)))
        rings.append([(r0 + (r1 - r0) * i / n) for i in range(n + 1)])
    for i, b in enumerate(bs):
        j = (i + 1) % len(bs)
        ra, rb = rings[i], rings[j]
        n = max(len(ra), len(rb))
        res = lambda rr: [rr[0] + (rr[-1] - rr[0]) * k / (n - 1) for k in range(n)]
        ra, rb = res(ra), res(rb)
        ta, tb = math.radians(b), math.radians(bs[j] if j else 360.0)
        P = lambda r, t: (r * math.sin(t), r * math.cos(t), land(r * math.sin(t), r * math.cos(t)) + 0.02)
        for k in range(n - 1):
            q = [P(ra[k], ta), P(ra[k + 1], ta), P(rb[k + 1], tb), P(rb[k], tb)]
            Q = np.array(q)
            slope = abs(Q[1, 2] - Q[0, 2]) / max(1e-6, np.hypot(*(Q[1, :2] - Q[0, :2])))
            # grass only on the south-east terraces (the Gate 6 photo's banks either side of the steps); elsewhere a
            # fall in the land is paved ramps and steps (Gates 1 and 7 photos)
            m = "grass_bank" if slope > 1 / 6 and 110.0 <= b <= 200.0 else "paving"
            uv = [(x / 12.0, y / 12.0) for x, y, _z in q] if m == "paving" else [(x / 4.0, y / 4.0) for x, y, _z in q]
            g.quad(m, q, uv, out=np.array([0, 0, 1.0]))


def steps(g, width=4.0, rise=0.16):
    """OpenStreetMap's flights of steps up the south-east terraces (osm_site.json 'steps'): concrete treads and risers
    on the land, cheek walls down each side (Gate 6 photo 2025-07-23: steps up the grassed banks to the stand)."""
    import json
    g.mat("step", tex_concrete(base=(184, 181, 174), panel=(4.0, 0.32), tile=4.0), rough=0.95)
    for st in json.load(open(os.path.join(HERE, "osm_site.json")))["steps"]:
        (x0, y0), (x1, y1) = st["line"][0], st["line"][-1]
        h0, h1 = land(x0, y0), land(x1, y1)
        if h1 < h0:
            x0, y0, x1, y1, h0, h1 = x1, y1, x0, y0, h1, h0
        d = np.array([x1 - x0, y1 - y0]); L = np.linalg.norm(d); d /= L
        s = np.array([-d[1], d[0]]) * width / 2
        n = max(1, int(round((h1 - h0) / rise)))
        rz = (h1 - h0) / n
        tread = L / n
        P = lambda t, side, z: (x0 + d[0] * t + s[0] * side, y0 + d[1] * t + s[1] * side, z)
        up = np.array([0, 0, 1.0])
        fwd = np.array([d[0], d[1], 0.0])
        for k in range(n):
            t0, t1 = k * tread, (k + 1) * tread
            z = h0 + (k + 1) * rz + 0.04
            g.quad("step", [P(t0, -1, z - rz), P(t0, 1, z - rz), P(t0, 1, z), P(t0, -1, z)], out=-fwd)   # riser
            g.quad("step", [P(t0, -1, z), P(t0, 1, z), P(t1, 1, z), P(t1, -1, z)], out=up)               # tread
            for side in (-1, 1):                                                                          # cheeks
                sv = np.array([s[0], s[1], 0.0]) * side
                g.quad("concrete", [P(t0, side, z - rz - 1.2), P(t1, side, z - rz - 1.2), P(t1, side, z + 0.5),
                                    P(t0, side, z + 0.5)], out=sv)
                g.quad("concrete", [P(t0, side * 1.08, z + 0.5), P(t1, side * 1.08, z + 0.5), P(t1, side, z + 0.5),
                                    P(t0, side, z + 0.5)], out=up)


# ------------------------------------------------------------------ the gates
def build():
    g = Geo()
    g.mat("concrete", tex_concrete())
    g.mat("concrete_pale", tex_concrete(base=(196, 192, 184)))
    g.mat("soffit", tex_flat((205, 205, 200)))
    g.mat("steel", tex_flat((128, 134, 138)), rough=0.55)
    g.mat("steel_white", tex_flat((226, 228, 226)), rough=0.6)
    g.mat("fin_white", tex_flat((232, 233, 230), 1.5), rough=0.7)
    g.mat("black", tex_flat((30, 32, 36)), rough=0.6)
    g.mat("glass", tex_glass(mull=1.5, h=3.0), rough=0.25)
    g.mat("doors", tex_doors(), rough=0.3)
    g.mat("doors_timber", tex_doors(frame=(118, 78, 50)), rough=0.4)
    g.mat("louvre", tex_flat((150, 154, 158), 2.5), rough=0.6)
    g.mat("grating", tex_flat((92, 96, 100), 3.0), rough=0.7)
    F = wall_frames()
    plaza(g, wall_radius())
    steps(g)

    def doors(Fk, a0, a1, b, m="doors", h=3.0):
        panel(g, Fk, m, a0, a1, b, 0.0, h, uv=[(0, 0), ((a1 - a0) / 1.6, 0), ((a1 - a0) / 1.6, 1), (0, 1)])

    def band(Fk, name, a0, a1, b, z0, z1, text, bg, fg, face, cap, **kw):
        g.mat(name, tex_text_band(a1 - a0, z1 - z0, text, bg, fg, face, cap, **kw), rough=0.6)
        panel(g, Fk, name, a0, a1, b, z0, z1)

    def roundel(Fk, k, a, b, z, colour, d=0.8):
        name = "roundel_%d" % k
        if name not in g.mats:
            g.mat(name, tex_roundel(k, colour, d_m=d), rough=0.5)
        disc(g, Fk, name, a, b, z, d)

    WOM = [("WOMINJEKA", None)]
    DARK_GREEN = (24, 44, 40)

    # ---- Gate 1, W H Ponsford Stand (Flickr 2025-05-15; Alamy 2022-04-16)
    f = F[1]
    doors(f, -15.0, 15.0, 0.05)
    band(f, "g1_wom", -15.0, 15.0, 0.06, 3.0, 4.3, [("WOMINJEKA", 2.6), ("WOMINJEKA", 15.0), ("WOMINJEKA", 27.4)], DARK_GREEN,
         (240, 240, 236), "Montserrat.ttf", 0.62, wght=600)
    box(g, f, "concrete_pale", -15.0, 15.0, 0.0, 0.07, 4.3, 4.6, faces="f")            # head over the band
    box(g, f, "soffit", -16.5, 16.5, 0.0, 7.0, 4.6, 4.85, faces="d", mtop="soffit")     # canopy underside
    box(g, f, "concrete_pale", -16.5, 16.5, 0.0, 7.0, 4.85, 6.0, faces="lt")
    band(f, "g1_name", -16.5, 16.5, 7.0, 4.6, 6.0, [("W H PONSFORD STAND 2004", 15.0)], (226, 228, 230),
         (38, 44, 82), "Montserrat.ttf", 0.62, wght=500, track=0.06)
    g.mat("g1_pillar", tex_pillar_gate(1), rough=0.8)
    for a in (-6.5, 6.5):
        cylinder(g, f, "g1_pillar", a, 5.6, 0.45, 0.0, 4.6, wrap=True)
        roundel(f, 1, a, 6.06, 3.2, (246, 196, 0), d=0.7)
    # the sunshade frame over the canopy: steel tubes and tiers of white fins turned off the glass
    panel(g, f, "glass", -17.0, 17.0, 0.05, 6.0, 18.4, uv=[(0, 0), (34.0 / 1.5, 0), (34.0 / 1.5, 4.1), (0, 4.1)])
    tiers = [6.4, 9.4, 12.4, 15.4, 18.2]
    for z in tiers:
        tube(g, f, "steel", (-17.0, 1.9, z), (17.0, 1.9, z), r=0.14)
    for a in np.arange(-17.0, 17.01, 4.25):
        tube(g, f, "steel", (a, 1.9, 6.0), (a, 1.9, 18.4), r=0.12)
        for z in tiers:
            tube(g, f, "steel", (a, 0.05, z), (a, 1.9, z), r=0.08)
    for z0, z1 in zip(tiers[:-1], tiers[1:]):
        for a in np.arange(-16.0, 16.01, 2.125):
            c, s = math.cos(math.radians(40)), math.sin(math.radians(40))
            hw = 0.7
            p = lambda da, db, z: f.P(a + da, 1.1 + db, z)
            q = [p(-hw * c, -hw * s, z0 + 0.25), p(hw * c, hw * s, z0 + 0.25), p(hw * c, hw * s, z1 - 0.25),
                 p(-hw * c, -hw * s, z1 - 0.25)]
            nf = f.D(-s, c, 0)
            g.quad("fin_white", q, out=nf)
            g.quad("fin_white", q, out=-nf)

    # ---- Gate 2, The Cordner Entrance, Members' Pavilion (Commons 2023-02-23; Flickr 2023-09-30, 2023-11-15)
    f = F[2]
    doors(f, -20.0, 20.0, 0.05, m="doors_timber")
    box(g, f, "concrete_pale", -20.0, 20.0, 0.0, 0.07, 3.0, 4.4, faces="f")
    box(g, f, "soffit", -21.0, 21.0, 0.0, 4.5, 4.4, 4.6, faces="d")
    box(g, f, "concrete_pale", -21.0, 21.0, 0.0, 4.5, 4.6, 5.0, faces="flt")
    band(f, "g2_name", -6.8, 6.8, 4.53, 4.45, 5.45, [("THE CORDNER ENTRANCE", 6.8)], (222, 224, 226),
         (150, 118, 60), "Cinzel.ttf", 0.36, wght=600, track=0.05)
    g.mat("pillar_plain", tex_concrete(base=(206, 204, 198), panel=(9.0, 9.0)), rough=0.8)
    cylinder(g, f, "pillar_plain", 0.0, 3.1, 0.45, 0.0, 4.4)
    roundel(f, 2, 0.0, 3.56, 3.7, (244, 244, 242), d=0.72)
    for z in np.arange(5.8, 23.0, 2.8):       # the louvre shelves, perforated steel on steel edge beams
        box(g, f, "louvre", -22.0, 22.0, 0.2, 2.2, z, z + 0.12, faces="ftd", mside="steel")
        box(g, f, "steel", -22.0, 22.0, 2.2, 2.32, z - 0.2, z + 0.14, faces="ft")
    for a in np.arange(-22.0, 22.01, 3.15):
        tube(g, f, "steel", (a, 2.25, 5.6), (a, 2.25, 23.0), r=0.05)

    # ---- Gate 3, Olympic Stand 2006 (Alamy 2026-09-09; event wraps left off)
    f = F[3]
    rec = -7.0
    doors(f, -13.0, 13.0, rec)
    band(f, "g3_wom", -13.0, 13.0, rec + 0.05, 3.0, 4.2, [("WOMINJEKA", 6.5), ("WOMINJEKA", 19.5)], DARK_GREEN,
         (240, 240, 236), "Montserrat.ttf", 0.55, wght=600)
    box(g, f, "soffit", -13.5, 13.5, 0.0, 3.1, 5.0, 5.2, faces="d")                   # the canopy under the galleries
    box(g, f, "concrete_pale", -13.5, 13.5, 0.0, 3.1, 5.2, 6.4, faces="flt")
    band(f, "g3_name", -5.5, 5.5, 3.12, 5.1, 5.9, [("OLYMPIC STAND 2006", 5.5)], (228, 230, 230), (64, 68, 72),
         "Montserrat.ttf", 0.4, wght=500, track=0.04)
    for a in (-6.0, 0.0, 6.0):
        cylinder(g, f, "pillar_plain", a, -1.6, 0.45, 0.0, 6.0)
        roundel(f, 3, a, -1.14, 4.7, (0, 150, 90), d=0.7)
    decks = [6.6, 10.1, 13.6, 17.1]
    for z in decks:                            # the steel galleries in front of the recessed glazing
        box(g, f, "grating", -13.5, 13.5, 0.0, 3.0, z, z + 0.18, faces="ftd", mside="steel")
        tube(g, f, "steel", (-13.5, 3.0, z + 1.05), (13.5, 3.0, z + 1.05), r=0.05)
    for a in np.arange(-13.5, 13.51, 4.5):
        tube(g, f, "steel", (a, 3.0, 6.4), (a, 3.0, 20.2), r=0.16)
    for a0 in np.arange(-13.5, 13.4, 4.5):
        for z0, z1 in zip(decks[:-1], decks[1:]):
            tube(g, f, "steel", (a0, 3.05, z0), (a0 + 4.5, 3.05, z1), r=0.06)

    # ---- Gates 4, 5, 7: concrete stair-tower fronts with a name canopy over a ticket booth
    #      (Gate 4 Instagram 2026-09, Gate 5 and 7 Flickr 2025-05-15)
    def booth_gate(k, name, colour, side=1.0):
        f = F[k]
        bw = 5.5
        a0 = -bw / 2
        g.mat("booth_%d" % k, tex_ticket_booth(bw), rough=0.5)
        box(g, f, "black", a0, a0 + bw, 0.0, 0.55, 0.0, 3.3, faces="lrt")
        panel(g, f, "booth_%d" % k, a0, a0 + bw, 0.55, 0.0, 3.3)
        box(g, f, "soffit", a0 - 1.0, a0 + bw + 1.0, 0.0, 1.7, 3.35, 3.5, faces="d")
        box(g, f, "concrete_pale", a0 - 1.0, a0 + bw + 1.0, 0.0, 1.7, 3.5, 4.4, faces="lt")
        if name:
            band(f, "g%d_name" % k, a0 - 1.0, a0 + bw + 1.0, 1.7, 3.35, 4.4, [(name, (bw + 2.0) / 2)],
                 (200, 202, 202), (110, 120, 132), "Montserrat.ttf", 0.34, wght=600, track=0.05)
        else:
            panel(g, f, "concrete_pale", a0 - 1.0, a0 + bw + 1.0, 1.7, 3.35, 4.4)
        # the glass doors beside it, the gate roundel on the band over them
        da = -side * (bw / 2 + 0.6)
        lo, hi = sorted((da, da - side * 7.0))
        doors(f, lo, hi, 0.02)
        band(f, "g%d_band" % k, lo, hi, 0.03, 3.0, 3.9, "", (28, 40, 44), (240, 240, 240), "Montserrat.ttf", 0.3)
        if colour:
            roundel(f, k, (lo + hi) / 2 + side * 2.5, 0.06, 3.45, colour, d=0.75)

    booth_gate(4, "BILL WOODFULL GATE", None)
    booth_gate(5, "DON BRADMAN GATE", (0, 92, 170))
    booth_gate(7, "COVENTRY GATE", (246, 196, 0))
    booth_gate(6, "", None)
    return g


CREASE = 30.0   # degrees: faces meeting at a point closer than this share their normal there (normals below)


def normals(v, f):
    """Each vertex's normal: its own face's, averaged with the faces meeting it at the same point within CREASE.
    (f30, 16 Dec 2026: the file carried none, and the game drew every gate face lit as if it faced one way across the
    ground; the plazas took no sun and the grass's green from the horizon, a lime or dark green-grey floor. Flat per
    quad, the plaza's 2 m quads on the bumpy land shaded as a patchwork; a box's corners, at 90 degrees, stay sharp.)"""
    t = v[f]
    fn = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    n = np.zeros_like(v)
    for k in range(3):
        np.add.at(n, f[:, k], fn)
    ln = np.linalg.norm(n, axis=1, keepdims=True)
    n = np.where(ln > 1e-12, n / np.maximum(ln, 1e-12), [0.0, 1.0, 0.0])
    _, grp = np.unique(np.round(v / 0.005).astype(np.int64), axis=0, return_inverse=True)
    grp = grp.ravel()
    order = np.argsort(grp, kind="stable")
    s = n.copy()
    for ix in np.split(order, np.flatnonzero(np.diff(grp[order])) + 1):
        if len(ix) > 1:
            G = n[ix]
            s[ix] = ((G @ G.T) > math.cos(math.radians(CREASE))) @ G
    return s / np.linalg.norm(s, axis=1, keepdims=True)


def export(g, path):
    import trimesh
    scene = trimesh.Scene()
    for m, (V, U, Fc) in g.parts.items():
        im, _tile, rough, metal = g.mats[m]
        V = np.array(V, float)
        v = np.c_[V[:, 0], V[:, 2], -V[:, 1]]                 # (east, north, up) -> glTF (x, y up, z south)
        mesh = trimesh.Trimesh(vertices=v, faces=np.array(Fc), vertex_normals=normals(v, np.array(Fc)), process=False)
        mesh.visual = trimesh.visual.TextureVisuals(uv=np.array(U, float), material=trimesh.visual.material.PBRMaterial(
            name="gate_" + m, baseColorTexture=im, roughnessFactor=rough, metallicFactor=metal, doubleSided=False))
        scene.add_geometry(mesh, node_name="gate_" + m, geom_name="gate_" + m)
    scene.export(path, include_normals=True)
    print("wrote", path, sum(len(p[2]) for p in g.parts.values()), "triangles,", len(g.parts), "materials")


if __name__ == "__main__":
    export(build(), sys.argv[1] if len(sys.argv) > 1 else OUT)
