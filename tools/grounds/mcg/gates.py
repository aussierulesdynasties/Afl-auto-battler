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
        self.z0 = ground(q[0], q[1])                     # the plaza in front of the gate (the deck or real land)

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


DECK_B = (174.0, 257.5)   # (f30) the south-west run where the land falls into the rail cutting inside the site, Gate 7 in it
BANK_B = (258, 304)       # (f30b) past it, round Gate 1: the paved site's edge runs down the cutting's side as a bank
DECK = None


class Deck:
    """(f30, ORCH 05:15 "how would anyone enter this gate?") The level walkway along the stand where the real land falls
    into the rail cutting (archive refs/gate7/gate7_flickr_hibeach_2025-05-15_walkway.jpg: a flat concourse, a concrete
    parapet with a black steel fence on its outer edge, the drop beyond). Per degree: zd its level (the land 1 m out from
    the wall, readings under 0.9 m left out as the cutting reaching the wall, smoothed over 9 degrees), E its outer edge
    (0.4 m past the model's own flat floor, mcg.glb z 0, which otherwise hangs over the falling land), and whether a
    bearing has one (the land at E 0.3 m+ under zd)."""
    def __init__(self, walls):
        import trimesh
        sc = trimesh.load(MODEL, force="scene")
        mesh = sc.to_geometry() if hasattr(sc, "to_geometry") else sc.dump(concatenate=True)
        T = np.asarray(mesh.triangles, float); N = np.asarray(mesh.face_normals, float)
        V = T[(np.abs(T[:, :, 1]).max(1) < 0.05) & (np.abs(N[:, 1]) > 0.99)].reshape(-1, 3)
        bv = np.degrees(np.arctan2(V[:, 0], -V[:, 2])) % 360; rv = np.hypot(V[:, 0], V[:, 2])
        L = lambda b, r: land(r * math.sin(math.radians(b)), r * math.cos(math.radians(b)))
        bs = np.arange(360); zw = np.full(360, np.nan); E = np.zeros(360)
        win = lambda a, k: np.array([a[[(b + i) % 360 for i in range(-k, k + 1)]] for b in bs])
        for b in bs:
            w = walls(b)
            sel = (np.abs((bv - b + 180) % 360 - 180) < 0.5) & (rv > w - 3.0)
            E[b] = max((rv[sel].max() if sel.any() else w + 12.0) + 0.4, w + 4.0)
        E = win(win(E, 2).max(1), 2).mean(1)  # a step in the walls (b 249-250) eased over 4 degrees, never narrower
        # (f30b, ORCH 07:0x "if it is a stray slab, remove it") Past the deck the paving ran on down the cutting's side to the
        # site's edge, a 1 in 2 to 1 in 3 bank no one could walk; the Gate 1 photos show a level forecourt. The walkway carries
        # on to the bank's top: the first point 5 m+ out from the wall past which the land falls more than 1 in 6 and 0.8 m+
        # in all; in front of a gate (within 5.5 degrees) never nearer than 14 m out from the wall.
        gb = [math.degrees(math.atan2((lo - ORIGIN[1]) * M_LON, (la - ORIGIN[0]) * M_LAT)) % 360 for la, lo in GATE_LL.values()]
        top = {}
        for b in range(BANK_B[0] - 1, BANK_B[1] + 2):
            w = walls(b); rs = np.arange(w + 5.0, w + 45.0, 0.5); zl = np.array([L(b, r) for r in rs]); t_ = None
            for k in range(len(rs) - 4):
                if zl[k] - zl[k + 4] > 2.0 / 6.0 and zl[k] - zl[k:].min() >= 0.8:
                    t_ = float(rs[k]); break
            if t_ is not None:
                for g_ in gb:
                    if abs((b - g_ + 180) % 360 - 180) <= 5.5:
                        t_ = max(t_, walls(g_) + 14.0)
                top[b] = t_
        lo_ = {b: min(top[b + k] for k in (-1, 0, 1) if b + k in top) for b in top}
        self.bank_ = np.zeros(360, bool)
        for b in range(BANK_B[0], BANK_B[1] + 1):
            if b in top:   # kept on the top (least of 3 degrees), eased over 5
                E[b] = max(E[b], float(np.mean([lo_[b + k] for k in range(-2, 3) if b + k in lo_])))
                self.bank_[b] = True
        for b in bs:
            z = max(L(b, r) for r in np.arange(walls(b) + 0.3, E[b] + 0.01, 1.0))  # the land's top across the walk
            if z >= 0.9:
                zw[b] = z
        ok = ~np.isnan(zw)
        zw = np.interp(bs, np.r_[bs[ok] - 360, bs[ok], bs[ok] + 360], np.r_[zw[ok], zw[ok], zw[ok]])
        # level over the land everywhere on it (a bump of land through the walk showed as waves at the doors' foot)
        self.zd_ = np.maximum(win(win(zw, 3).max(1), 3).mean(1), zw)
        self.E_ = E
        self.on_ = np.array([(DECK_B[0] <= b <= DECK_B[1] and self.zd_[b] - L(b, E[b]) > 0.3) or self.bank_[b] for b in bs])

    def on(self, b):
        b = b % 360
        return bool(self.on_[int(math.floor(b)) % 360] and self.on_[int(math.ceil(b)) % 360])

    def zd(self, b):
        return float(np.interp(b % 360, np.arange(361), np.r_[self.zd_, self.zd_[0]]))

    def E(self, b):
        return float(np.interp(b % 360, np.arange(361), np.r_[self.E_, self.E_[0]]))


def ground(x, y):
    """The plaza's height at (x, y): the deck's level on the deck (where the land is under it), else the real land."""
    z = land(x, y)
    if DECK is None:
        return z
    b = math.degrees(math.atan2(x, y)) % 360
    if DECK.on(b) and math.hypot(x, y) <= DECK.E(b) + 1e-6:
        return max(z, DECK.zd(b))
    return z


def tube_w(g, m, A, B, r=0.03, n=6):
    """A steel tube between two world points."""
    A = np.array(A, float); B = np.array(B, float)
    d = B - A; Ln = np.linalg.norm(d); d /= Ln
    s = np.cross(d, [0, 0, 1.0]) if abs(d[2]) < 0.9 else np.cross(d, [1.0, 0, 0])
    s /= np.linalg.norm(s); t = np.cross(d, s)
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        o0 = (s * math.cos(a0) + t * math.sin(a0)) * r
        o1 = (s * math.cos(a1) + t * math.sin(a1)) * r
        g.quad(m, [A + o0, A + o1, B + o1, B + o0], [(0, 0), (0.1, 0), (0.1, Ln / 4), (0, Ln / 4)], out=o0 + o1)


def parapet(g, pts):
    """(f30) The deck's edge along pts [(x, y, deck z, land z, inward unit (x, y))...]: a concrete retaining wall from
    under the land up to a 0.3 m parapet 1.0 m over the deck, and on it a black steel fence, posts every point curving
    in over the walk to 2.7 m with a rail at their tops and one 0.8 m over the parapet (the walkway photo)."""
    up = np.array([0, 0, 1.0])
    for (x0, y0, z0, l0, n0), (x1, y1, z1, l1, n1) in zip(pts, pts[1:]):
        o = np.array([-(n0[0] + n1[0]), -(n0[1] + n1[1]), 0.0])
        a, b_ = np.array([x0, y0]), np.array([x1, y1])
        ia, ib = a + 0.3 * np.array(n0), b_ + 0.3 * np.array(n1)
        g.quad("concrete", [(*a, min(l0, z0) - 0.3), (*b_, min(l1, z1) - 0.3), (*b_, z1 + 1.0), (*a, z0 + 1.0)], out=o)
        g.quad("concrete", [(*ia, z0), (*ib, z1), (*ib, z1 + 1.0), (*ia, z0 + 1.0)], out=-o)
        g.quad("concrete", [(*a, z0 + 1.0), (*b_, z1 + 1.0), (*ib, z1 + 1.0), (*ia, z0 + 1.0)], out=up)
    def fence_pt(p, h):
        x, y, z, _l, n = p
        k = {1.0: 0.15, 1.8: 0.2, 2.35: 0.4, 2.7: 0.75}[h]
        return (x + n[0] * k, y + n[1] * k, z + h)
    for p in pts:
        for h0, h1 in ((1.0, 1.8), (1.8, 2.35), (2.35, 2.7)):
            tube_w(g, "black", fence_pt(p, h0), fence_pt(p, h1), r=0.035)
    for p, q in zip(pts, pts[1:]):
        for h in (1.8, 2.7):
            tube_w(g, "black", fence_pt(p, h), fence_pt(q, h), r=0.03)


# (f30/f34, builder 2, 16 Dec; the director's Google Earth view of the railway side and Earth's straight-down view at
# 0.245 m a pixel, tracks turned level) The plaza's railway edge is one straight line, not a curve round the stand: a
# walkway edge with its parapet and curved black fence (the Gate 7 walkway photo), a 5.6 m slot, then a tall grey
# concrete front wall straight down to the tracks with square piers along its top every 8.2 m, a prop from each pier
# back across the slot to the walkway's edge. Measured: the front wall's face is the line (-0.585, -0.811) . p = 141.5
# (through (-92.5, -107.8), running 125.8 / 305.8 degrees), straight from 87.6 m south-east of that point (its end at
# the Melbourne Park footbridge, bearing 186.6) to 70.4 m north-west (bearing 246, where Brunton Avenue comes in
# between the wall and the stand). The walkway's edge 5.6 m inside it; the tracks 2.9 m outside it, the land at
# their level (-5.4 here).
RAIL_N = (-0.585, -0.811)          # the line's normal, out from the ground
RAIL_D = 141.5                     # the front wall's outer face: RAIL_N . p
RAIL_W0 = (-92.5, -107.8)          # a point on it
RAIL_S = (-70.4, 87.6)             # its north-west and south-east ends, m along (125.8 degrees) from RAIL_W0
RAIL_SLOT = 5.6                    # walkway edge to the front wall's face
RAIL_B = (187, 246)                # the whole degrees whose deck edge is the walkway's edge on that line
RAIL_PIER = 8.2                    # piers and props
# Brunton Avenue (builder 4, 16 Dec): it goes in under the plaza at the deck edge's b246-247 segment (the portal) and on
# 16 m south-east under the slot, its rail-side wall 4.1 m (portal) to 2.4 m (its dark end) inside the front wall's face,
# its ceiling at deck - 1.2. There the slot's floor stops at that wall, and the deck edge's wall stops at the ceiling.
ROAD_RW = ((-145.0, -64.9), (-131.2, -76.9))   # the road's rail-side wall at the portal and at its end
ROAD_SW = ((-130.5, -54.5), (-119.8, -63.8))   # its stand-side wall, the same
ROAD_SLACK = 0.4


def rail_so(p):
    """(s along the front wall's line from RAIL_W0, south-east +; out from its face) of the plan point p."""
    n = np.array(RAIL_N); n /= np.linalg.norm(n); t = np.array([-n[1], n[0]])
    t = -t if t[0] < 0 else t
    q = np.array(p[:2], float) - np.array(RAIL_W0)
    return float(q @ t), float(q @ n)


ROAD_S1 = rail_so(ROAD_RW[1])[0]               # the tunnel's end along the line (about -50)


def road_o(s_):
    """The road's rail-side wall's offset from the front wall's face at s (straight; on north-west of the portal)."""
    (s0, o0), (s1, o1) = rail_so(ROAD_RW[0]), rail_so(ROAD_RW[1])
    return o0 + (o1 - o0) * (s_ - s0) / (s1 - s0)


def under_road(x, y):
    """Is (x, y) over the road's tunnel (its plan: portal line, walls, end; ROAD_SLACK m slack)?"""
    c0 = (np.array(ROAD_RW[0]) + np.array(ROAD_SW[0])) / 2; c1 = (np.array(ROAD_RW[1]) + np.array(ROAD_SW[1])) / 2
    d = c1 - c0; L_ = float(np.linalg.norm(d)); d /= L_; v = np.array([d[1], -d[0]])     # v: + to the rail side
    uv = lambda p: (float((np.array(p) - c0) @ d), float((np.array(p) - c0) @ v))
    (ur, vr), (us, vs) = uv(ROAD_RW[0]), uv(ROAD_SW[0])
    u, w = uv((x, y))
    if not (vs - ROAD_SLACK <= w <= vr + ROAD_SLACK):
        return False
    return float(np.interp(w, [vs, vr], [us, ur])) - ROAD_SLACK <= u <= L_ + ROAD_SLACK


# (builder 2, 16 Dec; Earth's straight-down view at 0.19 m a pixel and its view from the west) The footbridge to
# Melbourne Park leaves the plaza's south-east corner where the front wall ends: a level concrete deck 10.4 m wide, steel
# truss sides on edge girders, straight across the tracks (bearing 186.6) 115 m to a round landing 6.2 m across its
# radius, stairs down from its far side. Round piers on its centre line in the gaps between the tracks (rail.glb).
FB_A = np.array([-11.4, -148.2])      # its axis at the plaza's edge
FB_D = np.array([-0.1149, -0.9934])   # along it
FB_V = np.array([0.9934, -0.1149])    # across it, east +
FB_HW = 5.6                           # half its width over the truss sides (deck 10.4)
FB_PIERS = (10.0, 27.2, 46.5, 82.6)   # m along: the land's fall, then the gaps between the tracks
FB_DISC = (115.2, -1.9, 6.2)          # the landing's centre (m along, m across) and radius


def fb_uv(p):
    q = np.array(p[:2], float) - FB_A
    return float(q @ FB_D), float(q @ FB_V)


def edge_runs(g, pts):
    """The deck edge's points (as parapet's) split for the footbridge's mouth (a plain wall up to the deck under the
    bridge, no parapet or fence), and over the road's tunnel the wall stopping at its ceiling, deck - 1.2 (a lintel)."""
    up = np.array([0, 0, 1.0])

    def mix(p, q, t):
        n = np.array(p[4]) * (1 - t) + np.array(q[4]) * t
        n /= np.linalg.norm(n)
        return tuple(p[k] + (q[k] - p[k]) * t for k in range(4)) + ((float(n[0]), float(n[1])),)
    sp = [pts[0]]                                  # a point each side of the tunnel's edge, so the lintel ends square
    for p, q in zip(pts, pts[1:]):
        ia = under_road(*p[:2])
        if ia != under_road(*q[:2]):
            lo, hi = 0.0, 1.0
            for _k in range(24):
                m = (lo + hi) / 2
                lo, hi = (m, hi) if under_road(*mix(p, q, m)[:2]) == ia else (lo, m)
            sp += [mix(p, q, lo), mix(p, q, hi)]
        sp.append(q)
    pts = [(x, y, z, (z - 0.9) if under_road(x, y) else l, n) for x, y, z, l, n in sp]
    for p, q in zip(pts, pts[1:]):                 # the lintel's soffit and inner face over the road
        if under_road(*p[:2]) and under_road(*q[:2]):
            a, b_ = np.array(p[:2]), np.array(q[:2])
            ia, ib = a + 0.3 * np.array(p[4]), b_ + 0.3 * np.array(q[4])
            o = np.array([-(p[4][0] + q[4][0]), -(p[4][1] + q[4][1]), 0.0])
            g.quad("concrete", [(*a, p[2] - 1.2), (*b_, q[2] - 1.2), (*ib, q[2] - 1.2), (*ia, p[2] - 1.2)], out=-up)
            g.quad("concrete", [(*ia, p[2] - 1.2), (*ib, q[2] - 1.2), (*ib, q[2]), (*ia, p[2])], out=-o)
    runs, cur = [], [pts[0]]
    for p, q in zip(pts, pts[1:]):
        (_up, vp), (_uq, vq) = fb_uv(p), fb_uv(q)
        ts = sorted((c - vp) / (vq - vp) for c in (-FB_HW, FB_HW) if (vp - c) * (vq - c) < 0)
        seq = [p] + [mix(p, q, t) for t in ts] + [q]
        for a, b_ in zip(seq, seq[1:]):
            um, vm = fb_uv(mix(a, b_, 0.5))
            if abs(vm) < FB_HW and -8.0 < um < 8.0:   # under the bridge: the wall up to the deck only
                g.quad("concrete", [(a[0], a[1], min(a[2], a[3]) - 0.3), (b_[0], b_[1], min(b_[2], b_[3]) - 0.3),
                                    (b_[0], b_[1], b_[2]), (a[0], a[1], a[2])],
                       out=np.array([-(a[4][0] + b_[4][0]), -(a[4][1] + b_[4][1]), 0.0]))
                if len(cur) > 1:
                    runs.append(cur)
                cur = [b_]
            else:
                cur.append(b_)
    if len(cur) > 1:
        runs.append(cur)
    return runs


def footbridge(g):
    """The footbridge (FB_A): deck, girders, truss sides, piers, the round landing and its stairs."""
    up = np.array([0, 0, 1.0])
    zd = DECK.zd(math.degrees(math.atan2(*FB_A)) % 360)
    zt = zd + 0.06
    W = lambda u, v, z: (*(FB_A + FB_D * u + FB_V * v), z)
    lw = lambda u, v: land(*(FB_A + FB_D * u + FB_V * v))

    def blk(u0, u1, v0, v1, z0, z1, m, nose=0.0):
        c = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
        cu, cv = (u0 + u1) / 2, (v0 + v1) / 2
        for k in range(4):
            (ua, va), (ub, vb) = c[k], c[(k + 1) % 4]
            mid = FB_D * ((ua + ub) / 2 - cu) + FB_V * ((va + vb) / 2 - cv)
            g.quad(m, [W(ua, va, z0), W(ub, vb, z0), W(ub, vb, z1), W(ua, va, z1)], out=np.r_[mid, 0.0])
        if nose:  # (FBN) the top cut into the rest and a pale strip `nose` m deep on its u1 edge (the front)
            g.quad(m, [W(u0, v0, z1), W(u1 - nose, v0, z1), W(u1 - nose, v1, z1), W(u0, v1, z1)], out=up)
            g.quad(m + "_nose", [W(u1 - nose, v0, z1), W(u1, v0, z1), W(u1, v1, z1), W(u1 - nose, v1, z1)], out=up)
        else:
            g.quad(m, [W(*c[k], z1) for k in range(4)], out=up)
        g.quad(m, [W(*c[k], z0) for k in (3, 2, 1, 0)], out=-up)

    def edge_u(v):   # where the side line v leaves the plaza's deck
        for u in np.arange(-6.0, 12.0, 0.1):
            x, y, _z = W(u, v, 0.0)
            if math.hypot(x, y) >= DECK.E(math.degrees(math.atan2(x, y)) % 360):
                return float(u)
        return 0.0
    u0 = min(edge_u(-FB_HW), edge_u(FB_HW), edge_u(0.0))
    uc, vc, rc = FB_DISC
    u1 = uc - rc * 0.6
    blk(u0 - 1.0, u1, -5.2, 5.2, zd - 0.45, zt, "deck_conc")                         # the deck
    for sg in (-1.0, 1.0):
        ue = edge_u(sg * 5.4)
        blk(ue, u1, *sorted((sg * 5.2, sg * FB_HW)), zd - 1.0, zt + 0.12, "steel")    # the edge girder
        n_bay = max(1, int(round((u1 - ue) / 3.0)))
        us = [ue + (u1 - ue) * k / n_bay for k in range(n_bay + 1)]
        v = sg * 5.4
        for k, u in enumerate(us):                                                   # posts
            tube_w(g, "steel", W(u, v, zt + 0.12), W(u, v, zt + 1.6), r=0.07)
            if k:                                                                    # a diagonal in every bay
                a, b_ = (us[k - 1], u) if k % 2 else (u, us[k - 1])
                tube_w(g, "steel", W(a, v, zt + 0.15), W(b_, v, zt + 1.55), r=0.04)
        tube_w(g, "steel", W(ue, v, zt + 1.6), W(u1, v, zt + 1.6), r=0.09, n=8)       # top chord
        tube_w(g, "steel", W(ue, v, zt + 1.0), W(u1, v, zt + 1.0), r=0.035)           # hand rail
    for u in FB_PIERS:                                                               # piers
        tube_w(g, "concrete", W(u, 0.0, lw(u, 0.0) - 0.3), W(u, 0.0, zd - 1.0), r=0.6, n=14)
        blk(u - 0.7, u + 0.7, -5.2, 5.2, zd - 1.0, zd - 0.45, "concrete")             # its cap under the deck
    # the landing: a round slab, a round core under it, a rail round it but at the deck and the stairs
    C = FB_A + FB_D * uc + FB_V * vc
    n = 36
    ring_ = [C + rc * np.array([math.sin(2 * math.pi * k / n), math.cos(2 * math.pi * k / n)]) for k in range(n + 1)]
    for p, q in zip(ring_, ring_[1:]):
        g.quad("deck_conc", [(*C, zt), (*p, zt), (*q, zt), (*C, zt)], out=up)
        g.quad("concrete", [(*C, zd - 0.45), (*q, zd - 0.45), (*p, zd - 0.45), (*C, zd - 0.45)], out=-up)
        mo = (p + q) / 2 - C
        g.quad("concrete", [(*p, zd - 0.45), (*q, zd - 0.45), (*q, zt), (*p, zt)], out=np.r_[mo, 0.0])
    tube_w(g, "concrete", (*C, land(*C) - 0.3), (*C, zd - 0.45), r=2.0, n=20)
    st_w = 2.0                                                                       # the stairs: 4 m wide, south
    u_st = uc + math.sqrt(rc * rc - st_w * st_w) - 0.3
    for k in range(n):
        p, q = ring_[k], ring_[k + 1]
        for a in (p,):
            ua, va = fb_uv(a)
            if (ua < uc and abs(va) < FB_HW + 0.3) or (ua > uc and abs(va - vc) < st_w + 0.2):
                continue
            tube_w(g, "steel", (*a, zt), (*a, zt + 1.1), r=0.04)
        (ua, va), (ub, vb) = fb_uv(p), fb_uv(q)
        if not ((ua < uc and (abs(va) < FB_HW + 0.3 or abs(vb) < FB_HW + 0.3)) or
                (ua > uc and (abs(va - vc) < st_w + 0.2 or abs(vb - vc) < st_w + 0.2))):
            tube_w(g, "steel", (*p, zt + 1.1), (*q, zt + 1.1), r=0.035)
    z, u = zt, u_st
    while z - 0.16 > lw(u, vc) + 0.02:
        z -= 0.16
        blk(u, u + 0.30, vc - st_w, vc + st_w, lw(u + 0.15, vc) - 0.3, z, "step", nose=0.05)  # (FBN)
        u += 0.30
    for sg in (-1.0, 1.0):
        tube_w(g, "steel", W(u_st, vc + sg * st_w, zt + 0.9), W(u, vc + sg * st_w, z + 0.9), r=0.035)


def rail_r(b, off=0.0):
    """Where the bearing b meets the line RAIL_N . p = RAIL_D + off (m from the centre)."""
    t = math.radians(b)
    return (RAIL_D + off) / (RAIL_N[0] * math.sin(t) + RAIL_N[1] * math.cos(t))


def rail_line(D):
    """The deck's outer edge on the straight line along RAIL_B (the walkway's edge, RAIL_SLOT inside the wall)."""
    for b in range(RAIL_B[0], RAIL_B[1] + 1):
        D.E_[b] = rail_r(b, -RAIL_SLOT)


def rail_wall(g):
    """The front wall, its piers and props, the slot's floor and ends (see RAIL_N)."""
    g.mat("slot_dark", tex_flat((95, 89, 88), 9.0), rough=0.95)  # (l7 F30) the track bed's stones (rail.py tex_ballast), not a black pit
    n = np.array(RAIL_N); n /= np.linalg.norm(n); t = np.array([-n[1], n[0]])     # along: south-east is +
    if t[0] < 0:
        t = -t
    w0 = np.array(RAIL_W0)
    up = np.array([0, 0, 1.0]); N3 = np.array([n[0], n[1], 0.0]); T3 = np.array([t[0], t[1], 0.0])
    P = lambda s_, o: w0 + t * s_ + n * o          # o: m out from the wall's face (- is in, towards the stand)
    zd = lambda q: DECK.zd(math.degrees(math.atan2(q[0], q[1])) % 360)
    lz = lambda q: land(q[0], q[1])
    top = lambda q: zd(q) + 1.0                     # the wall's top, at the walkway parapet's height
    S = sorted(set(list(np.arange(RAIL_S[0], RAIL_S[1], 2.0)) + [RAIL_S[1], ROAD_S1]))
    o_in = lambda s_: road_o(s_) if s_ <= ROAD_S1 + 1e-6 else -RAIL_SLOT    # the slot's inner side (the road's wall)
    for s0, s1 in zip(S, S[1:]):
        a0, a1 = P(s0, 0.0), P(s1, 0.0); i0, i1 = P(s0, -0.5), P(s1, -0.5)
        e0, e1 = P(s0, o_in(s0) if s1 <= ROAD_S1 + 1e-6 else -RAIL_SLOT), P(s1, o_in(s1))
        g.quad("concrete", [(*a0, lz(a0) - 0.3), (*a1, lz(a1) - 0.3), (*a1, top(a1)), (*a0, top(a0))], out=N3)
        g.quad("concrete", [(*i1, lz(i1) - 0.3), (*i0, lz(i0) - 0.3), (*i0, top(i0)), (*i1, top(i1))], out=-N3)
        g.quad("concrete", [(*a0, top(a0)), (*a1, top(a1)), (*i1, top(i1)), (*i0, top(i0))], out=up)
        # the slot's floor over the railway's stones (rail.glb, land + 0.10, clamped under the wall by 7c4ea100)
        g.quad("slot_dark", [(*i0, lz(i0) + 0.2), (*i1, lz(i1) + 0.2), (*e1, lz(e1) + 0.2), (*e0, lz(e0) + 0.2)],
               out=up)
    # where the road's tunnel ends under the slot: a concrete face across the slot, the slot's floor up to the tunnel's
    # ceiling (deck - 1.2), on the slot's side of the tunnel's dark end wall
    a, e = P(ROAD_S1 + 0.5, -0.5), P(ROAD_S1 + 0.5, -RAIL_SLOT - 0.3)
    g.quad("concrete", [(*a, lz(a) - 0.3), (*e, lz(e) - 0.3), (*e, zd(e) - 1.1), (*a, zd(a) - 1.1)], out=T3)
    for s_, sg in ((RAIL_S[0], 1.0), (RAIL_S[1], -1.0)):  # the slot's ends: walls across it, the walkway's height
        a, e = P(s_, 0.0), P(s_, o_in(s_))
        g.quad("concrete", [(*a, lz(a) - 0.3), (*e, lz(e) - 0.3), (*e, zd(e) + 0.02), (*a, top(a))], out=T3 * sg)
        g.quad("concrete", [(*e, lz(e) - 0.3), (*a, lz(a) - 0.3), (*a, top(a)), (*e, zd(e) + 0.02)], out=-T3 * sg)

    def blk(s_a, s_b, o_a, o_b, z0, z1):
        c = [P(s_a, o_a), P(s_b, o_a), P(s_b, o_b), P(s_a, o_b)]
        for k in range(4):
            A, B = c[k], c[(k + 1) % 4]
            mid = (A + B) / 2 - (c[0] + c[2]) / 2
            g.quad("concrete", [(*A, z0), (*B, z0), (*B, z1), (*A, z1)], out=np.array([mid[0], mid[1], 0.0]))
        g.quad("concrete", [(*c[0], z1), (*c[1], z1), (*c[2], z1), (*c[3], z1)], out=up)
        g.quad("concrete", [(*c[3], z0), (*c[2], z0), (*c[1], z0), (*c[0], z0)], out=-up)
    k = RAIL_S[0] + (RAIL_S[1] - RAIL_S[0] - RAIL_PIER * math.floor((RAIL_S[1] - RAIL_S[0]) / RAIL_PIER)) / 2
    while k <= RAIL_S[1] + 1e-6:
        q = P(k, 0.0); zt = top(q)
        blk(k - 0.5, k + 0.5, -0.75, 0.25, zt - 0.8, zt + 0.5)                  # the pier on the wall's top
        blk(k - 0.3, k + 0.3, -RAIL_SLOT + 0.3, -0.75, zt - 0.75, zt - 0.15)     # its prop back to the walkway's edge
        k += RAIL_PIER


def plaza(g, walls):
    """The paved ground round the stands, laid on the real land: the model's own plaza is flat at its floor, 1.2 to
    2 m under the real concourse all round and 5 m over the land south-west (the sky showed under the Shane Warne
    Stand). Out to the paved site's edge: OpenStreetMap's site outline joined with the hard ground traced off Esri
    (model/mcg.json plaza_poly). Where the land is steeper than 1 in 6 it is the grassed banks the photos show
    (Gate 6, 2025-07-23), not paving. From 3 m inside the walls, so no gap shows at their foot."""
    import json
    from shapely.geometry import LineString, Polygon
    from shapely.ops import unary_union
    # (j40 F31) the site outline less its wedge east of the stands (b 99.1-100.3 past r 160): lawn, not paving
    so_ = json.load(open(os.path.join(HERE, "osm_site.json")))["outline"]
    wq_ = [p for p in so_ if 99.0 <= math.degrees(math.atan2(p[0], p[1])) % 360 <= 100.3 and math.hypot(*p) > 160.0]
    site = Polygon([p for p in so_ if p not in wq_])
    print("j40 plaza: site wedge east, %d points dropped" % len(wq_))
    hard = Polygon(json.load(open(os.path.join(HERE, "model", "mcg.json")))["plaza_poly"])
    poly = unary_union([site.buffer(0), hard.buffer(0)])
    def r_out(b):
        t = math.radians(b)
        x = LineString([(0, 0), (500 * math.sin(t), 500 * math.cos(t))]).intersection(poly.exterior)
        pts = [x] if x.geom_type == "Point" else list(getattr(x, "geoms", []))
        return max(math.hypot(p.x, p.y) for p in pts)
    g.mat("paving", tex_paving(), rough=0.95)
    g.mat("deck_conc", tex_concrete(base=(170, 169, 165), panel=(3.0, 3.0)), rough=0.95)  # (f30) grey concrete
    g.mat("grass_bank", tex_flat((92, 112, 58), 4.0), rough=1.0)
    step_b, step_r = 1.0, 2.0
    bs = np.arange(0.0, 360.0, step_b)
    D = DECK
    pol_ = lambda r, t: (r * math.sin(t), r * math.cos(t))
    on_deck = lambda r, t: ground(*pol_(r, t))

    def on_land(r, t):
        """(f30) the land, lifted where it dips: the game lays the land round the ground (GroundModels _ring_mesh) in
        straight 5 m steps out along each degree, which in a dip stand over the land between their ends and came up
        through the paving here as ragged grey shards (fly-around f30, f34). Lifted by the most a 5 m step about the
        point stands over it, and 4 cm more (specks of it still showed through)."""
        h = land(*pol_(r, t))
        return h + 0.04 + max(0.0, 0.5 * (land(*pol_(r - 2.5, t)) + land(*pol_(r + 2.5, t))) - h)

    def ring(r0, r1):
        n = max(2, int(math.ceil((r1 - r0) / step_r)))
        return [r0 + (r1 - r0) * i / n for i in range(n + 1)]

    def lay(ra, rb, ta, tb, b, zf):
        n = max(len(ra), len(rb))
        res = lambda rr: [rr[0] + (rr[-1] - rr[0]) * k / (n - 1) for k in range(n)]
        ra, rb = res(ra), res(rb)
        P = lambda r, t: (*pol_(r, t), zf(r, t) + 0.02)
        for k in range(n - 1):
            q = [P(ra[k], ta), P(ra[k + 1], ta), P(rb[k + 1], tb), P(rb[k], tb)]
            Q = np.array(q)
            slope = abs(Q[1, 2] - Q[0, 2]) / max(1e-6, np.hypot(*(Q[1, :2] - Q[0, :2])))
            # grass only on the south-east terraces (the Gate 6 photo's banks either side of the steps); elsewhere a
            # fall in the land is paved ramps and steps (Gates 1 and 7 photos)
            m = "grass_bank" if slope > 1 / 6 and 110.0 <= b <= 200.0 else "paving"
            m = "deck_conc" if zf is on_deck and m == "paving" else m
            uv = [(x / 12.0, y / 12.0) for x, y, _z in q] if m == "paving" else \
                [(x / 6.0, y / 6.0) for x, y, _z in q] if m == "deck_conc" else [(x / 4.0, y / 4.0) for x, y, _z in q]
            g.quad(m, q, uv, out=np.array([0, 0, 1.0]))

    edge, ends, B6N_ = [], [], []
    for i, b in enumerate(bs):
        j = (i + 1) % len(bs)
        bj = bs[j] if j else 360.0
        ta, tb = math.radians(b), math.radians(bj)
        r0a, r0b = walls(b) - 3.0, walls(bj) - 3.0
        wmin_ = min(walls(x_) for x_ in (b - 1.0, b, bj, bj + 1.0))  # (17 Dec B6) a wall step inside this degree: the paving
        # (17 Dec B6b) or next to it: the rays (once a degree) miss a corner between them (85.2: both met the 147 m block)
        if max(walls(b), walls(bj)) - wmin_ > 1.0:  # from 3 m inside the nearer wall both sides, not a diagonal (a ditch)
            r0a = r0b = wmin_ - 3.0; B6N_.append(b)
        if D is not None and D.on(b) and D.on(bj):
            r0a = r0b = min(r0a, r0b)  # (17 Dec C2, builder 2) in under the nearer wall: no hole at a jog in the wall
            Ea, Eb = D.E(b), D.E(bj)
            lay(ring(r0a, Ea), ring(r0b, Eb), ta, tb, b, on_deck)  # (beyond its wall the cutting: the land's own ground)
            if not edge or edge[-1][-1][0] != b:
                edge.append([])
            for bb in ((b, bj) if not edge[-1] else (bj,)):
                tt = math.radians(bb); E = D.E(bb)
                edge[-1].append((bb, (*pol_(E, tt), D.zd(bb), on_land(E, tt), (-math.sin(tt), -math.cos(tt)))))
            if not D.on(b - 1.0):
                ends.append((b, 1.0))
            if not D.on(bj + 1.0):
                ends.append((bj, -1.0))
        else:
            lay(ring(r0a, max(r_out(b), r0a + 8.0)), ring(r0b, max(r_out(bj), r0b + 8.0)), ta, tb, b, on_land)
    print('B6 paving squared at %d wall steps: %s' % (len(B6N_), ' '.join('%g' % x_ for x_ in B6N_)))
    for run in edge:  # the deck's outer edge: retaining wall, parapet, fence
        for sub in edge_runs(g, [p for _b, p in run]):  # (builder 2) the footbridge's mouth, the road's lintel
            parapet(g, sub)
    for b, side in ends:  # the deck's ends: the wall and parapet turn in along the bearing to where the drop runs out
        t = math.radians(b); E = D.E(b); r0 = walls(b) - 3.0
        tan_in = (math.cos(t) * side, -math.sin(t) * side)   # along +bearing at the run's first end, -bearing at its last
        pts, rest = [], []
        for r in list(np.arange(E, r0, -1.0)) + [r0]:
            zd, zl = D.zd(b), on_land(r, t)
            if zd - zl >= 0.5 and not rest:
                pts.append((*pol_(r, t), max(zd, zl), zl, tan_in))
            else:
                rest.append((r, zd, zl))
        if len(pts) > 1:
            parapet(g, pts)
        if pts and rest:
            rest.insert(0, (math.hypot(pts[-1][0], pts[-1][1]), D.zd(b), pts[-1][3]))
        for (ra_, za_, la_), (rb_, zb_, lb_) in zip(rest, rest[1:]):  # under 0.5 m: a kerb face where the deck is higher
            if za_ > la_ or zb_ > lb_:
                g.quad("concrete", [(*pol_(ra_, t), min(la_, za_) - 0.3), (*pol_(rb_, t), min(lb_, zb_) - 0.3),
                                    (*pol_(rb_, t), max(zb_, lb_)), (*pol_(ra_, t), max(za_, la_))],
                       out=np.array([-tan_in[0], -tan_in[1], 0.0]))


def steps(g, width=4.0, rise=0.16):
    """OpenStreetMap's flights of steps up the south-east terraces (osm_site.json 'steps'): concrete treads and risers
    on the land, cheek walls down each side (Gate 6 photo 2025-07-23: steps up the grassed banks to the stand)."""
    import json
    g.mat("step", tex_concrete(base=(184, 181, 174), panel=(4.0, 0.32), tile=4.0), rough=0.95)
    g.mat("step_nose", tex_flat((236, 238, 234)), rough=0.95)  # (GS6) the pale front line, the stands' tone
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
            tn_ = min(0.05, 0.5 * (t1 - t0))  # (GS6) the tread cut into its 0.05 m front strip and the rest
            g.quad("step_nose", [P(t0, -1, z), P(t0, 1, z), P(t0 + tn_, 1, z), P(t0 + tn_, -1, z)], out=up)
            tw_, th_ = g.mats["step"][1]  # (GS6) the rest keeps the whole tread's UVs: the panel joint at its front
            # (v 0) stays under the strip, not 5 cm behind it as a dark line
            g.quad("step", [P(t0 + tn_, -1, z), P(t0 + tn_, 1, z), P(t1, 1, z), P(t1, -1, z)], out=up,  # tread
                   uv=[(0, tn_ / th_), (width / tw_, tn_ / th_), (width / tw_, (t1 - t0) / th_), (0, (t1 - t0) / th_)])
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
    global DECK
    walls = wall_radius()
    DECK = Deck(walls)                 # (f30) the level walkway first: the gates stand on it
    rail_line(DECK)                    # (f30/f34) its railway edge on the straight line Earth shows
    brunton_deck(DECK)                 # (16 Dec, ORCH F34) its edge on the wall along Brunton Avenue
    F = wall_frames()
    # (17 Dec B5, director "odd geometry here, strange architecture" over Gate 4; B3 "text cut off" at Gate 5) Gate 4's
    # node lies on a stair tower's corner where the podium starts: its rays met both faces, its frame turned 9.5 deg and the
    # canopy ran half into the tower and up through the podium's roof. It stands square on the tower's front now (the
    # photo's stair-tower front), the canopy that front's width, the doors on the podium beside it. Gate 5's canopy ran
    # into light tower T4's foot, cutting the sign's first letter: it stands mid-way along the podium's free front now
    import json
    MJ_ = json.load(open(os.path.join(HERE, "model", "mcg.json")))
    blk_ = lambda b0: next(x for x in MJ_["blocks"] if abs(x[0] - b0) < 0.05)

    def on_wall_(b, r):  # a frame on a wall arc at bearing b, radius r, facing straight out
        t = math.radians(b)
        w_ = np.array([math.sin(t), math.cos(t)])
        return Frame(w_ * r, w_)
    tA_, pd_ = blk_(76.3), blk_(79.2)                 # Gate 4: the stair tower 76.3-79.2, the podium 79.2-83.3
    F[4] = on_wall_((tA_[0] + tA_[1]) / 2, tA_[3])
    G4H_ = tA_[3] * math.radians(tA_[1] - tA_[0]) / 2 - 0.02
    d0_ = pd_[0] + math.degrees(0.1 / pd_[3]); d1_ = pd_[1] - math.degrees(0.1 / pd_[3])  # (18 Dec B5) full width
    G4D_ = pd_[3] * math.radians(d1_ - d0_) / 2
    FD4_ = on_wall_((d0_ + d1_) / 2, pd_[3])         # its doors 0.4 m past the tower's corner
    c4_ = np.array(next(t for t in MJ_["towers"] if t["name"] == "T4")["xy"], float)
    bc_, rc_ = math.degrees(math.atan2(c4_[0], c4_[1])) % 360, float(np.hypot(*c4_))
    hi5_ = bc_ - math.degrees((MJ_["tower_shaft"][0][1] / 2 + 0.5) / rc_)   # 0.5 m clear of the foot
    tB_, pd5_ = blk_(114.3), blk_(117.0)              # Gate 5: the stair tower 114.3-116.8, the podium 117.0-122.6
    c5_ = (tB_[1] + hi5_) / 2
    F[5] = on_wall_(c5_, pd5_[3])
    print('B5 Gate 4 square on the tower front at b %.2f (canopy %.2f m), doors on the podium b %.2f-%.2f; B3 Gate 5 at b %.2f '
          '(free front %.2f-%.2f, %.2f m for a 7.5 m canopy)' % ((tA_[0] + tA_[1]) / 2, 2 * G4H_, d0_, d1_, c5_, tB_[1], hi5_,
                                                        pd5_[3] * math.radians(hi5_ - tB_[1])))
    plaza(g, walls)
    rail_wall(g)
    steps(g)
    footbridge(g)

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
    # (17 Dec D2, fec7e660) the shelves stop where the glass front does (mcg.glb fac_nwglass ends at a = 18.40; past
    # it the dark clad block steps back and the shelves stood out in the air in front of it, his D2 blades)
    G2_END = 18.4
    for z in np.arange(5.8, 23.0, 2.8):       # the louvre shelves, perforated steel on steel edge beams
        box(g, f, "louvre", -22.0, G2_END, 0.2, 2.2, z, z + 0.12, faces="ftdl", mside="steel")
        box(g, f, "steel", -22.0, G2_END, 2.2, 2.32, z - 0.2, z + 0.14, faces="ftl")
    for a in np.linspace(-22.0, G2_END, 14):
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
    _pv = {}

    def pave_z(x, y):  # (17 Dec B5b) the laid paving's own height at (x, y): its triangles, as plaza() laid them
        if not _pv:
            T_ = [np.array(g.parts[m_][0], float)[np.array(g.parts[m_][2], int)]
                  for m_ in ("paving", "grass_bank", "deck_conc") if m_ in g.parts]
            _pv["t"] = np.concatenate(T_)
        T_ = _pv["t"]
        A_, B_, C_ = T_[:, 0], T_[:, 1], T_[:, 2]
        d_ = (B_[:, 1] - C_[:, 1]) * (A_[:, 0] - C_[:, 0]) + (C_[:, 0] - B_[:, 0]) * (A_[:, 1] - C_[:, 1])
        ok_ = np.abs(d_) > 1e-12
        d_ = np.where(ok_, d_, 1.0)
        l1 = ((B_[:, 1] - C_[:, 1]) * (x - C_[:, 0]) + (C_[:, 0] - B_[:, 0]) * (y - C_[:, 1])) / d_
        l2 = ((C_[:, 1] - A_[:, 1]) * (x - C_[:, 0]) + (A_[:, 0] - C_[:, 0]) * (y - C_[:, 1])) / d_
        l3 = 1.0 - l1 - l2
        inside = ok_ & (l1 >= -1e-9) & (l2 >= -1e-9) & (l3 >= -1e-9)
        if not inside.any():
            return None
        return float((l1 * A_[:, 2] + l2 * B_[:, 2] + l3 * C_[:, 2])[inside].max())

    def booth_flush(f, m, a0, a1, h, n=11):
        """(17 Dec B5b) a booth face flush on its wall's arc (2 cm proud), its foot on the paving strip by strip."""
        r_ = float(np.linalg.norm(f.o))
        As = np.linspace(a0, a1, n + 1)
        lo_ = []
        for a in As:
            bb = 0.02 - (math.hypot(r_, a) - r_)
            zp = pave_z(*f.P(a, bb, 0.0)[:2])
            lo_.append((bb, (f.z0 if zp is None else zp) - f.z0 - 0.03))
        for i in range(n):
            (b0_, z0_), (b1_, z1_) = lo_[i], lo_[i + 1]
            u0, u1 = (As[i] - a0) / (a1 - a0), (As[i + 1] - a0) / (a1 - a0)
            g.quad(m, [f.P(As[i], b0_, z0_), f.P(As[i + 1], b1_, z1_), f.P(As[i + 1], b1_, h), f.P(As[i], b0_, h)],
                   [(u0, max(0.0, z0_) / h), (u1, max(0.0, z1_) / h), (u1, 1.0), (u0, 1.0)], out=f.D(0, 1, 0))
        return [z_ + 0.03 for _b, z_ in lo_]

    def booth_gate(k, name, colour, side=1.0, half=None, fd=None, dspan=None, doors_on=True, flush=False):
        f = F[k]
        bw = 5.5
        a0 = -bw / 2
        ex = 1.0 if half is None else half - bw / 2   # (17 Dec B5) the canopy's reach past the booth each side
        g.mat("booth_%d" % k, tex_ticket_booth(bw), rough=0.5)
        if flush:  # (17 Dec B5b) flush in the wall, its sill on the paving
            zs_ = booth_flush(f, "booth_%d" % k, a0, a0 + bw, 3.3)
            print('B5b Gate %d booth flush on the wall: paving at its foot %+.3f to %+.3f m over the frame level' % (
                k, min(zs_), max(zs_)))
        else:
            box(g, f, "black", a0, a0 + bw, 0.0, 0.55, 0.0, 3.3, faces="lrt")
            panel(g, f, "booth_%d" % k, a0, a0 + bw, 0.55, 0.0, 3.3)
        bk_ = -0.08 if flush else 0.0  # (18 Dec B5, B18b) Gate 4: its back into the tower front, its ends closed from the soffit up
        box(g, f, "soffit", a0 - ex, a0 + bw + ex, bk_, 1.7, 3.35, 3.5, faces="dl" if flush else "d", mside="concrete_pale")
        box(g, f, "concrete_pale", a0 - ex, a0 + bw + ex, bk_, 1.7, 3.5, 4.4, faces="lt")
        if name:
            band(f, "g%d_name" % k, a0 - ex, a0 + bw + ex, 1.7, 3.35, 4.4, [(name, (bw + 2 * ex) / 2)],
                 (200, 202, 202), (110, 120, 132), "Montserrat.ttf", 0.34, wght=600, track=0.05)
        else:
            panel(g, f, "concrete_pale", a0 - ex, a0 + bw + ex, 1.7, 3.35, 4.4)
        if not doors_on:
            return
        # the glass doors beside it, the gate roundel on the band over them (17 Dec B5: on their own wall's frame if given)
        if fd is None:
            fd = f
            da = -side * (bw / 2 + 0.6)
            lo, hi = sorted((da, da - side * 7.0))
        else:
            lo, hi = dspan
        doors(fd, lo, hi, 0.02)
        band(fd, "g%d_band" % k, lo, hi, 0.03, 3.0, 3.6 if flush else 3.9, "", (200, 202, 202) if flush else (28, 40, 44), (240, 240, 240), "Montserrat.ttf", 0.3)
        if colour:
            roundel(fd, k, (lo + hi) / 2 + side * 2.5, 0.06, 3.45, colour, d=0.75)

    booth_gate(4, "BILL WOODFULL GATE", None, half=G4H_, fd=FD4_, dspan=(-G4D_, G4D_), flush=True)   # (17 Dec B5, B5b; 18 Dec B5 full width)
    zd_ = [pave_z(*FD4_.P(a_, 0.02, 0.0)[:2]) for a_ in (-G4D_, 0.0, G4D_)]
    print('B5b Gate 4 doors: paving at their foot %s m over their level' % ' '.join(
        'n/a' if z_ is None else '%+.3f' % (z_ - FD4_.z0) for z_ in zd_))
    booth_gate(5, "DON BRADMAN GATE", (0, 92, 170), doors_on=False)                   # (17 Dec B3)
    booth_gate(7, "COVENTRY GATE", (246, 196, 0))
    booth_gate(6, "", None)
    brunton(g)                         # (16 Dec, ORCH F34) Brunton Avenue
    return g


# (16 Dec, ORCH F34) Brunton Avenue (OpenStreetMap way 8038216 "Barassi Way", old name Brunton Avenue: primary, 4 lanes,
# two-way, asphalt, no footpaths; covered under the plaza from about bearing 249, way 405463776), the road between the
# stand and the railway at bearings 240-275. Its centre line is OSM's (ODbL, credited). The cross-section is measured on
# the straight-down satellite view (Google, look and measure only), on a brightness profile across the road every 8 m
# (C:/Temp/j15w4/br/prof.py). Lane lines at -6.2, -3.0, 0, +3.0 and +6.0 m from OSM's line (4 lanes of 3.0 m). The rail
# side has a kerb at +7.2 and a 2 m planter to +9.3, then the tracks. On the stand side there is a pale kerb strip from
# -7.5 to -9.0, then the plaza's retaining wall at -9.3. Offsets o are + towards the railway (-0.585, -0.811).
# Its level is the LiDAR on the rail side (+7.2 m), which the plaza wall's 5 m smear does not reach. Across the road the
# LiDAR falls 2.1 % to the rail side (s 0-78). Under the plaza the level runs on unchanged.
# Lane lines are dashed 3 m on and 9 m off. The centre and edge lines are solid.
BRUNTON_C = [(-249.7, 24.0), (-235.9, 14.2), (-182.4, -24.9), (-145.5, -53.9), (-143.9, -55.2), (-109.5, -85.1)]
BRUNTON_FALL = -0.021          # m per m across, + towards the rail
BRUNTON_NE, BRUNTON_SW = -9.3, 9.3
# The road's centre level (m, model z) every 6 m along BRUNTON_C from its start (s 0), from the LiDAR at +7.2 m smoothed
# over +-6 m, plus the 2.1 % fall back to the centre (C:/Temp/j15w4/br/lev.py). Fixed numbers, not land(): the game's
# land under the road (tools/grounds/terrain, burned by br/burn.py) is laid 8 cm under them, so the two always agree.
BRUNTON_Z = [-5.78, -5.77, -5.75, -5.74, -5.74, -5.70, -5.66, -5.66, -5.66, -5.64, -5.60, -5.56, -5.54, -5.50, -5.46, -5.42, -5.40, -5.38, -5.36, -5.33, -5.32, -5.31, -5.29, -5.27, -5.26, -5.25, -5.25, -5.25, -5.24, -5.22]
# The deck's edge segment over the road (builder 2's rail line at b246 r157.2 -> roof's edge at b247 r145.0): the portal.
# The road runs on under the plaza 16 m from it, the walls and ceiling starting on that segment.
BRUNTON_PORTAL = ((-143.6, -63.9), (-133.5, -56.7))
BRUNTON_TUNNEL = 16.0
BRUNTON_WALL_S = 72.0    # the plaza's wall along the road from here on (s, m)


def brunton_line(step=2.0):
    """Stations along the centre line: (s, point, unit along, unit across towards the rail)."""
    C = [np.array(p, float) for p in BRUNTON_C]
    segs = [(a, b, float(np.linalg.norm(b - a))) for a, b in zip(C, C[1:])]
    total = sum(L for _a, _b, L in segs)
    out = []
    for s in np.arange(0.0, total + 1e-6, step):
        k = s
        for a, b, L in segs:
            if k <= L + 1e-9:
                break
            k -= L
        u = (b - a) / L
        n = np.array([-u[1], u[0]])
        if n @ np.array([-0.585, -0.811]) < 0:
            n = -n
        out.append((float(s), a + u * k, u, n))
    return out


def brunton_z(s, o=0.0):
    zs = BRUNTON_Z
    return float(np.interp(s, np.arange(len(zs)) * 6.0, zs)) + BRUNTON_FALL * o


def brunton_deck(D):
    """(16 Dec, ORCH F34) The plaza stands over Brunton Avenue to the wall along the road (the photo: one level plaza
    with one parapet, at the road). At b 248-266 the deck's outer edge is that wall's line, BRUNTON_NE from the road's
    centre: its parapet() is the road's wall, its foot at the flattened land (brunton_land.py)."""
    ST = brunton_line(0.5)
    W = [(math.degrees(math.atan2(*(c + n * BRUNTON_NE))) % 360, float(np.hypot(*(c + n * BRUNTON_NE))))
         for s, c, _u, n in ST if s >= BRUNTON_WALL_S]
    bw, rw = np.array([w[0] for w in W]), np.array([w[1] for w in W])
    k = np.argsort(bw); bw, rw = bw[k], rw[k]
    for b in range(248, 267):
        if bw[0] <= b <= bw[-1]:
            D.E_[b] = float(np.interp(b, bw, rw))
            D.on_[b] = True


def brunton(g):
    """The road, its kerbs, planter and lines, the plaza's wall along its stand side, and its run under the plaza."""
    g.mat("grating", tex_flat((92, 96, 100), 3.0), rough=0.7)
    ST = brunton_line(2.0)
    e_ = np.array(BRUNTON_PORTAL[1]) - np.array(BRUNTON_PORTAL[0])
    side = lambda p: e_[0] * (p - BRUNTON_PORTAL[0])[1] - e_[1] * (p - BRUNTON_PORTAL[0])[0]   # < 0 past the portal
    s_portal = next(s for s, c, _u, _n in ST if side(c) < 0)
    ST = [t for t in ST if t[0] <= s_portal + BRUNTON_TUNNEL]
    up = np.array([0, 0, 1.0])
    P = lambda t, o, dz=0.0: (*(t[1] + t[3] * o), brunton_z(t[0], o) + dz)

    def strip(m, o0, o1, dz0=0.0, dz1=None):
        dz1 = dz0 if dz1 is None else dz1
        for a, b in zip(ST, ST[1:]):
            g.quad(m, [P(a, o0, dz0), P(b, o0, dz0), P(b, o1, dz1), P(a, o1, dz1)], out=up)

    def face(m, o, z0f, z1f, out_sign):
        """A vertical face along the road at offset o between heights z0f(t) and z1f(t), facing +-n."""
        for a, b in zip(ST, ST[1:]):
            pa, pb = a[1] + a[3] * o, b[1] + b[3] * o
            g.quad(m, [(*pa, z0f(a)), (*pb, z0f(b)), (*pb, z1f(b)), (*pa, z1f(a))],
                   out=np.r_[a[3] * out_sign, 0.0])

    strip("grating", -7.5, 7.2)                                     # the asphalt, kerb to kerb
    strip("concrete_pale", BRUNTON_NE - 0.05, -7.5, 0.15)           # the pale kerb strip against the plaza wall
    face("concrete_pale", -7.5, lambda t: brunton_z(t[0], -7.5), lambda t: brunton_z(t[0], -7.5) + 0.15, +1)
    strip("concrete_pale", 7.2, 7.5, 0.15)                          # the rail-side kerb
    face("concrete_pale", 7.2, lambda t: brunton_z(t[0], 7.2), lambda t: brunton_z(t[0], 7.2) + 0.15, -1)
    open_ = [t for t in ST if t[0] <= s_portal]
    keep, ST = ST, open_
    strip("grass_bank", 7.5, BRUNTON_SW, 0.15)                      # the planter (open air only)
    face("concrete_pale", BRUNTON_SW, lambda t: land(*(t[1] + t[3] * BRUNTON_SW)) - 0.1,
         lambda t: brunton_z(t[0], BRUNTON_SW) + 0.15, +1)
    ST = keep
    # the lines: 0.15 m solid centre and edge lines, 0.10 m lane lines dashed 3 m on, 9 m off; 1.5 cm over the asphalt
    for o, w_, dash in ((-6.2, 0.15, False), (-3.0, 0.10, True), (0.0, 0.15, False), (3.0, 0.10, True), (6.0, 0.15, False)):
        for a, b in zip(ST, ST[1:]):
            if dash and (a[0] % 12.0) >= 3.0 - 1e-6:
                continue
            g.quad("fin_white", [P(a, o - w_ / 2, 0.015), P(b, o - w_ / 2, 0.015), P(b, o + w_ / 2, 0.015),
                                 P(a, o + w_ / 2, 0.015)], out=up)
    # the stand side: NW of BRUNTON_WALL_S the land beside the road is at its level (Yarra Park), a kerb face down to it;
    # from there on the plaza's own edge (the deck, brunton_deck) is the wall along the road
    zd_ = lambda t: DECK.zd(math.degrees(math.atan2(*t[1])) % 360) if DECK is not None else 2.0
    lo_ = [t for t in ST if t[0] <= BRUNTON_WALL_S]
    keep, ST = ST, lo_
    face("concrete_pale", BRUNTON_NE - 0.05, lambda t: land(*(t[1] + t[3] * (BRUNTON_NE - 0.05))) - 0.1,
         lambda t: brunton_z(t[0], BRUNTON_NE) + 0.15, +1)
    ST = keep
    # under the plaza, from the portal segment (builder 2 opens the deck's wall over the road from deck - 1.2 down): a
    # wall each side (the stand side at the road's wall line, the rail side 0.8 m past the kerb), the ceiling 1.2 m under
    # the deck and a dark far end
    zc = lambda q: (DECK.zd(math.degrees(math.atan2(q[0], q[1])) % 360) if DECK is not None else 2.0) - 1.2
    fine = brunton_line(0.05)
    def cross(o):
        for (s0, c0, _u0, n0), (s1, c1, _u1, n1) in zip(fine, fine[1:]):
            if side(c0 + n0 * o) >= 0 > side(c1 + n1 * o):
                return s1, c1 + n1 * o
    RW = BRUNTON_SW - 1.3
    (sl, ql), (sr, qr) = cross(BRUNTON_NE), cross(RW)
    # the deck's wall (parapet) has its foot on the plaza's land lifted to the land 2.5 m behind it (on_land), up to
    # 1.6 m over the road near the portal: the same wall face from under the road, on its own points (one a degree, at
    # the deck's edge) 5 mm in front of it, up to 5 cm under its cap, so no gap shows under it and its panels line up
    if DECK is not None:
        WS = [(c + n * BRUNTON_NE, s_) for s_, c, _u, n in brunton_line(0.5) if s_ >= BRUNTON_WALL_S]
        zroad = lambda p: brunton_z(min(WS, key=lambda w: float(np.hypot(*(w[0] - p))))[1], BRUNTON_NE) - 0.1
        for b in range(247, 266):   # from the portal's stand-side end (b247) on
            if DECK.on(b) and DECK.on(b + 1):
                ta, tb = math.radians(b), math.radians(b + 1)
                pa = np.array([math.sin(ta), math.cos(ta)]) * (DECK.E(b) + 0.005)
                pb = np.array([math.sin(tb), math.cos(tb)]) * (DECK.E(b + 1) + 0.005)
                g.quad("concrete", [(*pa, zroad(pa)), (*pb, zroad(pb)), (*pb, DECK.zd(b + 1) + 0.95),
                                    (*pa, DECK.zd(b) + 0.95)], out=np.r_[pa + pb, 0.0])
    on_ = lambda t, o: t[1] + t[3] * o
    TS = [t for t in ST if t[0] > max(sl, sr) + 0.5]
    L = [(sl, ql)] + [(t[0], on_(t, BRUNTON_NE)) for t in TS]
    R = [(sr, qr)] + [(t[0], on_(t, RW)) for t in TS]
    zr = lambda s, o: brunton_z(s, o) - 0.1
    for (sa, qa), (sb, qb) in zip(L, L[1:]):
        g.quad("concrete", [(*qa, zr(sa, BRUNTON_NE)), (*qb, zr(sb, BRUNTON_NE)), (*qb, zc(qb)), (*qa, zc(qa))],
               out=np.r_[ST[0][3], 0.0])
    for (sa, qa), (sb, qb) in zip(R, R[1:]):   # both faces: builder 2's open slot runs past it on the rail side
        for sg in (-1, 1):
            g.quad("concrete", [(*qa, zr(sa, RW)), (*qb, zr(sb, RW)), (*qb, zc(qb)), (*qa, zc(qa))], out=np.r_[sg * ST[0][3], 0.0])
    for (la, ra), (lb, rb) in zip(zip(L, R), zip(L[1:], R[1:])):   # the ceiling, and its top under the slot
        q4 = [(*la[1], zc(la[1])), (*lb[1], zc(lb[1])), (*rb[1], zc(rb[1])), (*ra[1], zc(ra[1]))]
        g.quad("soffit", q4, out=-up)
        g.quad("concrete", q4, out=up)
    (se, qe), (_s, qf) = L[-1], R[-1]
    g.quad("black", [(*qe, zr(se, BRUNTON_NE)), (*qf, zr(se, RW)), (*qf, zc(qf)), (*qe, zc(qe))], out=np.r_[-ST[-1][2], 0.0])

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
