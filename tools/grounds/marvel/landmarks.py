"""The landmark buildings round Marvel Stadium, modelled from Google Earth (Marvel rebuild, stage 6).

The plain extrusions of tools/grounds/marvel/surrounds.py stand in for the city further out; the
buildings next to the ground, which every fly-through and many match shots see, are built here one by
one from Google Earth's 3D views (.claude/review/marvel/landmarks/ge_*.png): their real shape, their
folds, fins, balconies and bands as geometry, and only fine detail (mullions, floor lines, panel
joints) in their textures. Footprints are OpenStreetMap's (surrounds.py's frame: x east, y north, the
model's 0, 0); heights are OpenStreetMap's where it has them (surveyed from nearmap), else read off
Google Earth against the stadium. Writes assets/grounds/marvel/landmarks.glb; surrounds.py leaves these
footprints (LANDMARK_WAYS) out of buildings.bin.

    python3 tools/grounds/marvel/landmarks.py        (pip bpy; reads the cached /tmp/marvel_surrounds_*.osm)

Map data (c) OpenStreetMap contributors, ODbL. Looks only.
"""
import glob
import json
import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import surrounds as S  # noqa: E402
import land  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "..", "assets", "grounds", "marvel", "landmarks.glb")
TEX = os.path.join(HERE, "landmark_tex")
RNG = np.random.default_rng(11)


# ---------------------------------------------------------------- textures (fine detail only)
def _save(name, img):
    os.makedirs(TEX, exist_ok=True)
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB").save(os.path.join(TEX, name + ".png"))


def curtain(name, glass, frame, bay=1.5, floor=3.6, px=24, slab=0.35, noise=8.0, nb=4, nf=2):
    """A glass curtain wall: panes `bay` wide and `floor` tall, thin mullions, a spandrel at each
    floor. One tile is `nb` bays by `nf` floors."""
    W, H = int(nb * bay * px), int(nf * floor * px)
    img = np.zeros((H, W, 3), float)
    img[:] = glass
    for j in range(nf):
        for i in range(nb):
            y0, x0 = int(j * floor * px), int(i * bay * px)
            img[y0:y0 + int(floor * px), x0:x0 + int(bay * px)] += RNG.normal(0, noise)
    x = (np.arange(W) + 0.5) / px
    y = (np.arange(H) + 0.5) / px
    img[:, (x % bay) < 0.08] = frame
    img[((y % floor) < slab), :] = np.array(frame) * 0.8 + np.array(glass) * 0.2
    _save(name, img)


def panels(name, colour, joint, w=1.5, h=1.2, px=24, noise=5.0, holes=None, hole_size=0.6, hole_p=0.5):
    """Flat cladding panels with dark joints. One tile is 4 by 4 panels."""
    W, H = int(4 * w * px), int(4 * h * px)
    img = np.zeros((H, W, 3), float)
    img[:] = colour
    for j in range(4):
        for i in range(4):
            img[int(j * h * px):int((j + 1) * h * px), int(i * w * px):int((i + 1) * w * px)] += RNG.normal(0, noise)
    x = (np.arange(W) + 0.5) / px
    y = (np.arange(H) + 0.5) / px
    img[:, (x % w) < 0.05] = joint
    img[(y % h) < 0.05, :] = joint
    if holes:
        # small dark triangular openings in about half the panels (NAB's silver sections, ge c_e)
        for j in range(4):
            for i in range(4):
                if RNG.random() < hole_p:
                    x0, y0 = int((i + 0.5 * (1 - hole_size)) * w * px), int((j + 0.5 * (1 - hole_size)) * h * px)
                    hh = int(hole_size * h * px)
                    for r in range(hh):
                        # point down in one panel, up in the next, as the real screen's folded triangles
                        k = r if (i + j) % 2 == 0 else hh - 1 - r
                        ww = int((hh - k) / hh * hole_size * w * px)
                        xs = x0 + (int(hole_size * w * px) - ww) // 2
                        img[y0 + r, xs:xs + ww] = holes
    _save(name, img)


def solar_roof(name, px=16):
    """A roof under solar arrays: dark grey-navy membrane, panel rows 1.0 m deep in runs, 0.6 m pale walkways every
    4 rows. 8 m by 8 m a tile."""
    W = H = 8 * px
    rng = np.random.default_rng(31)
    img = np.zeros((H, W, 3), float) + (88, 94, 104) + rng.normal(0, 3.0, (H, W, 3))
    y = (np.arange(H) + 0.5) / px
    x = (np.arange(W) + 0.5) / px
    for k in range(8):
        if k % 4 == 3:
            img[(y >= k) & (y < k + 0.6)] = (118, 122, 120)   # round 18c: Esri 2025 shows thin grey walkways, not white
            continue
        rows = (y >= k + 0.05) & (y < k + 0.95)
        img[np.ix_(rows, (x % 2.0) < 1.94)] = (40, 48, 64)
        img[np.ix_(rows, (x % 2.0) >= 1.94)] = (120, 124, 128)
    _save(name, img)
    TILE[name] = (8.0, 8.0)


def stripe_roof(name, px=16):
    """A white roof membrane with long runs of blue solar panels, 2.4 m of panels to 2.0 m of white, as Google Earth's
    c_nw foreground roof shows. 8.8 m by 8.8 m a tile."""
    W = H = int(8.8 * px)
    rng = np.random.default_rng(37)
    img = np.zeros((H, W, 3), float) + (214, 216, 214) + rng.normal(0, 3.0, (H, W, 3))
    y = (np.arange(H) + 0.5) / px
    x = (np.arange(W) + 0.5) / px
    rows = (y % 4.4) < 2.4
    img[np.ix_(rows, (x % 1.1) < 1.04)] = (58, 76, 112)
    img[np.ix_(rows, (x % 1.1) >= 1.04)] = (150, 160, 176)
    _save(name, img)
    TILE[name] = (8.8, 8.8)


def mural(name, px=24):
    """The block north of the Seven fin (Google Earth c_ne, c_nw, seven_nw) carries a red and white mural, 6 m wide by
    15 m tall. Round 18 (coordinator, from the person's "ai slop" ruling): the old texture drew random white shapes on
    red, an invented picture. The real mural is an artist's work, and a copy needs the artist's permission, so the
    panel is plain, in the mural's red ground as Google Earth shows it, with no pattern."""
    rng = np.random.default_rng(57)
    W, H = 6 * px, 15 * px
    img = np.zeros((H, W, 3)) + np.array((192, 44, 46), float) + rng.normal(0, 2.0, (H, W, 1))
    _save(name, img)
    TILE[name] = (6.0, 15.0)


def tri_wall(name, base, tri, px=24, wid=12.0, hgt=15.6, tw=2.4, th=3.6, step=6.0, stagger=2.2, floor=3.9, seed=1,
             joint=None):
    """A wall of `base` panels with triangles of `tri` pointing down, one every `step` m along each floor's row and
    each row stepped `stagger` m on, so they climb in diagonals (NAB's west face, Google Earth obl_w: pale grey with
    dark triangles). One tile `wid` by `hgt` m."""
    from PIL import ImageDraw
    W, H = int(wid * px), int(hgt * px)
    rng = np.random.default_rng(seed)
    img = np.zeros((H, W, 3), float) + base + rng.normal(0, 3.0, (H, W, 3))
    if joint is not None:
        x = (np.arange(W) + 0.5) / px
        y = (np.arange(H) + 0.5) / px
        img[:, (x % 1.5) < 0.06] = joint
        img[(y % floor) < 0.08, :] = joint
    im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")
    d = ImageDraw.Draw(im)
    nr = int(round(hgt / floor))
    for r in range(nr):
        y0 = (r * floor + 0.15) * px
        for k in range(-1, int(wid / step) + 2):
            x0 = ((k * step + r * stagger) % wid) * px
            for xo in (0, -W, W):
                d.polygon([(x0 + xo, y0), (x0 + xo + tw * px, y0), (x0 + xo + tw * px / 2, y0 + th * px)], fill=tri)
    _save(name, np.asarray(im, float))
    TILE[name] = (wid, hgt)


def lattice(name, glass, frame, px=24, bay=3.0, floor=3.2, w=0.55):
    """A heavy white lattice of diagonal members over dark glass, an X in every bay of every floor, with a floor
    beam (Google Earth ext_180: the tower north-east of the ground). One tile 4 bays by 2 floors."""
    from PIL import ImageDraw
    W, H = int(4 * bay * px), int(2 * floor * px)
    rng = np.random.default_rng(3)
    img = np.zeros((H, W, 3), float) + glass + rng.normal(0, 4.0, (H, W, 3))
    im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")
    d = ImageDraw.Draw(im)
    for j in range(2):
        for i in range(4):
            x0, y0, x1, y1 = i * bay * px, j * floor * px, (i + 1) * bay * px, (j + 1) * floor * px
            d.line([(x0, y0), (x1, y1)], fill=frame, width=int(w * px))
            d.line([(x1, y0), (x0, y1)], fill=frame, width=int(w * px))
            d.line([(x0, y0), (x1, y0)], fill=frame, width=int(w * 1.2 * px))
            d.line([(x0, y0), (x0, y1)], fill=frame, width=int(w * 0.8 * px))
    _save(name, np.asarray(im, float))
    TILE[name] = (4 * bay, 2 * floor)


def slot_wall(name, wall, slot, px=24, wid=12.0, floor=3.1, nf=8):
    """White wall with one meandering column of paired narrow dark slot windows a face, shifting a little floor to floor
    (Google Earth ext_180: Lacrosse's white faces are mostly blank, the slots in one wandering vertical run). One tile
    `wid` m wide and `nf` floors tall."""
    W, H = int(wid * px), int(nf * floor * px)
    rng = np.random.default_rng(4)
    img = np.zeros((H, W, 3), float) + wall + rng.normal(0, 3.0, (H, W, 3))
    for j in range(nf):
        off = 0.9 * math.sin(j * 0.9)
        for sx in (5.0, 6.1):
            x0 = int((sx + off) * px)
            y0 = int((j * floor + 0.5) * px)
            img[y0:y0 + int(2.1 * px), x0:x0 + int(0.45 * px)] = slot
    _save(name, img)
    TILE[name] = (wid, nf * floor)


def balcony_saw(name, px=24, bay=3.2, floor=3.1, nb=2, nf=4):
    """Round 18: the La Trobe Street tower with the sawtooth balconies (OpenStreetMap 221441428, its jagged outline
    is the balconies; Fairview's photo of 2016 after the recladding): a white frame a bay, glass behind, and each
    balcony's white slab tipped across the bay under a grey perforated screen, so the faces read as rows of white
    triangles. One tile is two bays by four floors."""
    rng = np.random.default_rng(221)
    W, H = int(nb * bay * px), int(nf * floor * px)
    y, x = np.mgrid[0:H, 0:W] / px
    img = np.zeros((H, W, 3)) + (58, 68, 78) + rng.normal(0, 2.5, (H, W, 1))
    xb, yf = x % bay, y % floor
    # the tipped slab: a white wedge from 0.15 m thick at one side of the bay to 0.9 m at the other
    wedge = yf > floor - (0.15 + 0.75 * xb / bay)
    img[wedge] = (228, 226, 220)
    screen = (yf > floor - 1.25 - 0.75 * xb / bay) & ~wedge & (yf > floor - 2.0)
    img[screen] = img[screen] * 0.4 + np.array((168, 170, 172)) * 0.6
    img[xb < 0.35] = (236, 234, 230)
    _save(name, img)
    TILE[name] = (nb * bay, nf * floor)


def solar_cells(name, px=24):
    """Solar panels in their frames: dark cells about 1 x 1.7 m, thin pale gaps, a wider white gap after every
    second panel (Google Earth c_sw, c_se: black panels in a white grid, in two-panel blocks). 4 m by 3.4 m a tile."""
    W, H = int(4.0 * px), int(3.4 * px)
    rng = np.random.default_rng(9)
    img = np.zeros((H, W, 3), float) + (34, 42, 58) + rng.normal(0, 3.0, (H, W, 3))
    x = (np.arange(W) + 0.5) / px
    y = (np.arange(H) + 0.5) / px
    img[:, (x % 1.0) < 0.06] = (186, 190, 192)
    img[:, (x % 2.0) < 0.2] = (214, 216, 214)
    img[(y % 1.7) < 0.06, :] = (186, 190, 192)
    _save(name, img)
    TILE[name] = (4.0, 3.4)


def ribbed(name, base, px=24):
    """Ribbed metal cladding: vertical ribs every 0.3 m, a light and a dark edge each, with a louvre band 1.2 m
    deep near the top (Google Earth ext_000: the plant room's light grey-blue ribbed walls). 6 m by 6 m a tile."""
    W = H = int(6 * px)
    rng = np.random.default_rng(12)
    img = np.zeros((H, W, 3), float) + base + rng.normal(0, 2.5, (H, W, 3))
    x = (np.arange(W) + 0.5) / px
    y = (np.arange(H) + 0.5) / px
    img[:, (x % 0.3) < 0.05] *= 1.12
    img[:, ((x % 0.3) > 0.05) & ((x % 0.3) < 0.09)] *= 0.8
    band = (y > 0.6) & (y < 1.8)
    img[np.ix_(band, np.ones(W, bool))] = np.array(base) * 0.55
    img[np.ix_(band & ((y % 0.15) < 0.07), np.ones(W, bool))] = np.array(base) * 0.95
    _save(name, img)
    TILE[name] = (6.0, 6.0)


def track(name, px=32):
    """One track bed across 3.6 m and 4.8 m along: grey-brown ballast, timber-dark sleepers every 0.65 m, two
    steel rails 1.6 m apart (Google Earth c_e, c_ne: the Southern Cross yard's tracks with their sleepers)."""
    W, H = int(3.6 * px), int(4.8 * px)
    rng = np.random.default_rng(21)
    # round 13 cloud pair (c_ne): the first try read one flat grey-brown; Google Earth's tracks are rust-brown beds with
    # pale concrete sleepers between grey ballast
    img = np.zeros((H, W, 3), float) + (112, 92, 80) + rng.normal(0, 9.0, (H, W, 3))
    x = (np.arange(W) + 0.5) / px
    y = (np.arange(H) + 0.5) / px
    sl = (y % 0.65) < 0.24
    img[np.ix_(sl, (x > 0.55) & (x < 3.05))] = (176, 172, 164)
    for rx in (1.0, 2.6):
        img[:, np.abs(x - rx) < 0.06] = (64, 58, 54)
        img[:, np.abs(x - rx - 0.06) < 0.02] = (70, 68, 66)
    edge = (x < 0.25) | (x > 3.35)
    img[:, edge] = img[:, edge] * 0.9
    _save(name, img)
    TILE[name] = (3.6, 4.8)


def train_side(name, body, stripe, px=24):
    """A suburban/regional train's side, 24 m a car and 3.6 m tall: body colour, dark windows, a stripe and a dark
    skirt (Google Earth obl_e: silver and purple trains stabled in the yard). One car a tile."""
    W, H = int(24 * px), int(3.6 * px)
    img = np.zeros((H, W, 3), float) + body
    x = (np.arange(W) + 0.5) / px
    y = (np.arange(H) + 0.5) / px  # from the top
    img[(y > 0.9) & (y < 1.8), :] = (40, 46, 56)
    img[np.ix_((y > 0.9) & (y < 1.8), (x % 2.4) < 0.25)] = body
    img[(y > 2.2) & (y < 2.6), :] = stripe
    img[y > 3.2, :] = (50, 50, 52)
    img[:, (x < 0.3) | (x > 23.7)] = (40, 40, 44)
    _save(name, img)
    TILE[name] = (24.0, 3.6)


def flat(name, colour, noise=4.0):
    img = np.zeros((32, 32, 3), float) + colour + RNG.normal(0, noise, (32, 32, 3))
    _save(name, img)


# tile size in metres of each texture (u along the wall, v up)
TILE = {}


def make_textures():
    # NAB, 700 Bourke Street (Google Earth ge_nab_a/b): dark blue reflective glass in 1.5 m panes with
    # thin dark mullions; the light sections silver-white panels with a few slot windows; roof plant grey.
    # Colour set like for like (PC check round 7): Google Earth's east faces are in sun (NAB's white fins read
    # (218, 225, 230)), the game's are in shade (the sun is in the south-west), so the shaded render cannot be
    # matched pixel for pixel. Rendered with the sun where Google Earth's was (preinspect PREINSPECT_SUN=60,45,1.45,
    # the fins then at 204), the glass between the fins must read Google Earth's (54, 79, 103): dark blue glass.
    # Round 8: the PC read it about 18 too red (the sun's warm sheen on it), so its red is taken out: a teal-navy.
    # Round 10 audit: Google Earth's east blocks each read their own tone (the glass of each block is set at its
    # own angle, and the panes vary pane to pane), and the pane grid shows: one glass a block, a lighter frame
    # and a larger tile (8 bays by 4 floors) so the per-pane tones do not repeat every 6 m.
    # Round 11 (PC check of round 10): blocks 1-2 read B-R +48 against Google Earth's +21, too blue: grey-navy
    # Round 12 (PC check of round 11): the east glass overshot to grey, (68, 88, 104) B-R 36 against Google Earth's
    # (56, 83, 109) B-R 52: about 10 less red and 6 more blue
    for nm, gl in (("nab_glass_a", (36, 58, 78)), ("nab_glass_b", (44, 66, 86)), ("nab_glass_c", (32, 52, 72)),
                   ("nab_glass_d", (52, 74, 94)), ("nab_glass_w", (40, 61, 81))):
        curtain(nm, gl, (74, 92, 110), bay=1.5, floor=3.9, noise=10.0, nb=8, nf=4)
        TILE[nm] = (12.0, 15.6)
    # the roof (Google Earth obl_e, nabroof1): dark grey membrane under a grid of solar panels and glazing
    # round 12 (Google Earth obl_e close up): dark grey-navy roof covered in rows of dark solar panels with pale
    # walkways between them
    solar_roof("nab_roof")
    flat("nab_rooflight", (44, 58, 62), noise=3.0)  # round 18c: dark teal glass strips (Esri 2025)  # teal glass pyramids (ge12b nab_top); round 12 self-check: greyer, it read a teal block
    flat("roof_garden", (92, 104, 70), noise=12.0)
    # PC check round 2: the north tip's panels rendered (88, 105, 136) against GE (60, 87, 113): greyer, darker
    # round 12 (PC check: dots, where Google Earth shows dark triangular openings): big triangles in most panels
    panels("nab_silver", (160, 174, 184), (128, 138, 148), w=1.5, h=1.3, holes=(46, 54, 64), hole_size=0.85, hole_p=0.85)
    TILE["nab_silver"] = (6.0, 5.2)
    flat("fin_white", (232, 234, 236))
    flat("corner_red", (176, 104, 88))
    flat("nab_terra", (140, 92, 78), noise=8.0)  # round 18c: Esri 25 Nov 2025 reads a dull pink-brown (187, 150, 136 in haze); 150,74,54 rendered orange  # the roof's folded plates: darker brick-red than the slots (PC round 11)  # copper red-brown: GE in sun (184, 113, 94); (206, 118, 90) rendered orange
    flat("roof_grey", (138, 138, 134), noise=6.0)
    flat("roof_dark", (78, 82, 88), noise=6.0)
    # Southern Cross's roof: pale weathered metal, the valleys' glazing grey-blue, the sides' louvres
    panels("sx_roof", (186, 178, 162), (168, 160, 146), w=3.0, h=1.0, noise=3.0)
    TILE["sx_roof"] = (12.0, 4.0)
    flat("sx_glass", (150, 166, 176))
    curtain("sx_louvre", (96, 108, 118), (150, 156, 160), bay=1.2, floor=0.6, slab=0.25, noise=4.0)
    TILE["sx_louvre"] = (4.8, 1.2)
    flat("podium_glass", (70, 92, 112))
    # Docklands' pale offices: grey-white panels, dark ribbon glazing (ge_seven_b, ge_aflhouse_b)
    panels("pale_panel", (204, 206, 206), (168, 170, 172), w=1.8, h=1.4)
    TILE["pale_panel"] = (7.2, 5.6)
    curtain("dark_glass", (58, 70, 84), (46, 52, 60), bay=1.8, floor=2.4, slab=0.0, noise=7.0)
    TILE["dark_glass"] = (7.2, 4.8)
    # the two sawtooth towers north-east of the ground (PC check round 7, like for like with the sun where Google Earth's
    # was): Google Earth reads their glass bands (88, 110, 124) and their pale bands (153, 167, 173), a blue-grey tower
    curtain("grey_glass", (46, 54, 62), (70, 76, 82), bay=1.8, floor=2.4, slab=0.0, noise=4.0)  # round 12: the balconies' dark recesses
    # round 12 (PC check of round 11): they read white-grey; Google Earth shows grey walls with dark balconies
    panels("band_panel", (166, 170, 172), (150, 154, 156), w=1.8, h=1.4)
    TILE["band_panel"] = (7.2, 5.6)
    TILE["grey_glass"] = (7.2, 4.8)
    # round 10: the round office reads dark glass in Google Earth (ext_090, c_w): dark panes, grey frames
    curtain("office_glass", (50, 64, 78), (110, 118, 124), bay=1.5, floor=2.7, slab=0.0, noise=8.0)
    TILE["office_glass"] = (6.0, 5.4)
    flat("white_band", (226, 228, 228))
    # round 12 (own audit of the round 11 PC renders): the round office read light blue-grey bands; Google Earth
    # (ext_045, c_sw) shows dark glass bands with thin pale rails
    flat("round_glass", (50, 76, 72), noise=3.0)   # round 15 (photos 2, Commons 2023): green-tinted glass
    flat("seven_glass", (66, 94, 124), noise=4.0)
    stripe_roof("stripe_roof")
    mural("mural")
    flat("navy_wall", (46, 56, 74), noise=4.0)  # 16888's dark navy cladding (Google Earth c_ne)
    curtain("louvre_grey", (120, 124, 128), (176, 178, 180), bay=0.9, floor=0.5, slab=0.12, noise=3.0)
    TILE["louvre_grey"] = (3.6, 1.0)
    flat("pool_blue", (96, 170, 206), noise=3.0)
    flat("solar", (38, 48, 66), noise=3.0)   # dark solar arrays on 9966/9967's white roofs (Google Earth c_sw)
    flat("roof_white", (214, 216, 212), noise=4.0)  # the former Seven building's blue curtain wall (seven_w, c_nw)
    # round 12 (PC check of round 11): Victoria Point's glass is blue under its white slab edges, not green-grey
    curtain("vp_glass", (60, 84, 110), (88, 104, 120), bay=1.5, floor=3.05, slab=0.0, noise=3.0)
    TILE["vp_glass"] = (6.0, 6.1)
    # round 12 (PC check of round 11): 720 Bourke still read blue mottling; Google Earth shows crisp white wavy
    # balcony bands over dark glass, and a glass atrium roof. One flat dark glass (no pane-to-pane tone to mottle)
    flat("bourke_glass", (52, 74, 100), noise=2.0)  # round 13: Google Earth obl_s/c_se mid blue glass
    panels("atrium_glass", (140, 150, 156), (176, 180, 182), w=3.0, h=1.5, noise=4.0)  # self-check: (118,138,150) read a blue lid
    TILE["atrium_glass"] = (6.0, 3.0)
    # round 10: HOME Docklands' two towers north-west of the ground (Google Earth obl_n, obl_nw, ext_135): dark
    # navy glass in a white frame grid, about 1.4 m windows every 1.6 m
    flat("home_frame", (214, 216, 214))
    # round 11 read lilac in sun at (76, 84, 90); round 12 (PC check of round 11): far too light, Google Earth is dark
    # navy glass in the white grid
    flat("home_glass", (112, 120, 128), noise=3.0)  # round 13b: (96, 112, 130) still read bluer than Google Earth obl_w
    flat("near_wall", (200, 202, 200))
    panels("plaza_red", (158, 126, 120), (142, 114, 108), w=1.2, h=0.6, noise=4.0)   # round 19 PC check: (186,128,112) rendered salmon (228,148,120, sat 47%) against Google Earth (179,128,118) and the AIA 2025 photo f3104 (157,139,139)
    TILE["plaza_red"] = (4.8, 2.4)
    # round 19 (review: close up the leaves read as rainbow speckle, and a little yellow): the grain is one value for all
    # three channels, so it reads as light and shade among the leaves, not as colour
    _save("tree_leaf", np.zeros((32, 32, 3)) + (64, 86, 50) + RNG.normal(0, 9.0, (32, 32, 1)))
    # 720 Bourke's slab edges (round 11, PC check: far too pale, mottled): off-white over a mid-grey balustrade, low
    # contrast, so the sub-pixel bands at range average to Google Earth's grey instead of a moire of white on dark
    # round 12 (PC check of round 11): white wavy bands, crisp (the grey of round 11 lost them)
    flat("bourke_edge", (226, 228, 228), noise=2.0)
    street_wall_tex("street_wall")
    TILE["street_wall"] = (48.0, 4.0)
    ivy("ivy")
    # round 17: the verge's grass in the 2024 photo (own random stream, so the textures after it keep theirs)
    _save("verge_grass", np.zeros((32, 32, 3)) + (92, 108, 60) + np.random.default_rng(17).normal(0, 6.0, (32, 32, 3)))
    TILE["verge_grass"] = (4.0, 4.0)
    banner_tex("street_banner")
    TILE["ivy"] = (6.0, 4.0)  # the low offices south of Bourke Street: white-grey walls (obl_s)
    # PC check round 2: Google Earth reads the two curved towers west of the ground as green-grey glass
    curtain("tower_glass", (84, 102, 98), (120, 132, 128), bay=1.5, floor=3.05, slab=0.0, noise=9.0)
    TILE["tower_glass"] = (6.0, 6.1)
    # round 12 self-check (obl_s): the bands must read about half the face: the balustrades are solid white upstands
    flat("balustrade", (70, 90, 114), noise=2.0)  # round 13: glass balustrades (obl_s pair: white ones read a white tower)
    flat("steel", (196, 198, 200))
    flat("steel_dark", (196, 200, 198))  # galvanised, light in Google Earth
    flat("rock_a", (150, 150, 146), noise=10.0)
    flat("rock_b", (122, 122, 120), noise=10.0)  # round 13: grey rock (Google Earth c_w), not brown
    flat("slab_grey", (150, 160, 156))  # slab edges: grey-green, not white (PC check round 2)
    flat("timber", (74, 64, 52))
    flat("concrete_deck", (170, 168, 160))
    # round 13 (PC check of round 12)
    tri_wall("nab_west", (184, 190, 196), (44, 56, 70), joint=(160, 166, 172))   # obl_w: pale grey with dark triangles
    lattice("lattice_white", (104, 120, 136), (226, 228, 228))  # round 13 cloud pair: (60, 74, 90) read navy                        # ext_180's lattice tower
    slot_wall("slot_white", (220, 222, 222), (30, 34, 40))                         # ext_180's white tower
    solar_cells("solar_cells")
    ribbed("ribbed", (150, 164, 178))                                              # ext_000's plant room
    track("track")
    train_side("train_silver", (176, 180, 184), (120, 60, 140))                    # V/Line and Metro: silver, purple
    train_side("train_white", (210, 212, 214), (60, 90, 170))
    flat("pavilion_glass", (128, 176, 204), noise=3.0)                             # 16888's glazed roof pavilion (c_ne)
    flat("gable_glass", (120, 148, 168), noise=3.0)  # round 13 cloud pair c_sw: (62, 82, 100) read near black                                  # 9966's glazed gable faces (c_sw)
    flat("rail_steel", (150, 152, 154))
    st = RNG.bit_generator.state      # round 14: the new textures leave the shared noise as it was for the rest
    south_textures()
    gate9_textures()
    gate4_textures()
    sw_steps_textures()
    gates68_textures()
    harbour_textures()
    RNG.bit_generator.state = st
    square_textures()
    balcony_saw("balcony_saw")
    RNG.bit_generator.state = st     # round 18: Stadium Square's textures leave the shared noise as it was too
    st = RNG.bit_generator.state     # 1 Dec: the navy block's face (navy_block_face) leaves the shared noise as it was
    flat("navy_base", (34, 42, 58), noise=3.0)        # the darker band along the foot of the navy block (2019 street view)
    flat("pipe_grey", (150, 154, 158), noise=2.0)     # its downpipe
    flat("wall_coil", (62, 128, 44), noise=3.0)       # the green wall coil: the Gate 7 pieces' paint (gates.py coil_paint)
    flat("steel_dark_tree", (98, 88, 78), noise=4.0)  # "Cow Up a Tree": the bare tree, grey-brown bronze (2014 street views)
    flat("cow_black", (24, 24, 26), noise=2.0)
    flat("cow_white", (214, 214, 208), noise=2.0)
    flat("quay_paving", (132, 135, 126), noise=4.0)
    flat("log_bench", (132, 124, 112), noise=2.5)     # the pink plaza's benches: grey weathered logs (2014 street views)   # quay_edge's strip: the promenade's grey as drawn round it (pc15)
    RNG.bit_generator.state = st
    for n in ("navy_base", "pipe_grey", "wall_coil", "steel_dark_tree", "cow_black", "cow_white", "quay_paving", "log_bench"):
        TILE[n] = (4.0, 4.0)
    for n in ("bourke_edge", "home_frame", "home_glass", "near_wall", "tree_leaf", "fin_white", "corner_red", "roof_grey", "roof_dark", "sx_glass", "podium_glass", "white_band", "steel", "rock_a", "rock_b",
              "timber", "concrete_deck", "balustrade", "slab_grey", "steel_dark", "round_glass", "bourke_glass", "seven_glass", "roof_white", "navy_wall", "pool_blue", "solar", "pavilion_glass", "gable_glass", "rail_steel"):
        TILE[n] = (4.0, 4.0)


# ---------------------------------------------------------------- mesh building
# leaf materials: matte, soft-shaded, and lit through from behind in the game (GroundModels.gd _matte_foliage)
FOLIAGE = ("pine_leaf", "tree_leaf", "sq_hedge_leaf")


class Geo:
    """Faces gathered per material: vertices (x east, y north, z up), quads/polys, UVs in metres."""

    def __init__(self):
        self.parts = {}
        self.soft = {}
        # Round 12 (real land): every z handed in is raised by `lift`, set per building to the land under its foot
        # (land.py). Heights read off Google Earth's 3D are already above sea level and keep lift 0.
        self.lift = 0.0

    def poly(self, mat, pts, uvs=None, soft=None, axis=None, soft_pts=None):
        """`soft` (a point): the face's normals point out from it, so a crown of leaves shades as one soft mass
        instead of face by face (round 16, the person: the trees' lighting). `axis` (a plan point): normals point
        straight out from a vertical axis there, so a column's flat sides shade as one round surface (round 18)."""
        pts = [(float(p[0]), float(p[1]), float(p[2]) + self.lift) for p in pts]
        if uvs is None:
            uvs = _auto_uv(pts)
        if soft is not None:
            self.soft.setdefault(mat, {})[len(self.parts.get(mat, []))] = (soft[0], soft[1], soft[2] + self.lift)
        if axis is not None:
            self.soft.setdefault(mat, {})[len(self.parts.get(mat, []))] = ("axis", float(axis[0]), float(axis[1]))
        if soft_pts is not None:   # a soft centre per corner (round 18h): neighbours sharing a corner share its normal
            self.soft.setdefault(mat, {})[len(self.parts.get(mat, []))] = ("pts", [(float(q[0]), float(q[1]), float(q[2]) + self.lift) for q in soft_pts])
        self.parts.setdefault(mat, []).append((pts, [tuple(map(float, u)) for u in uvs]))

    def wall(self, mat, a, b, z0, z1, u0=0.0, mirror=False):
        """A vertical quad from plan point a to b (outward face on the right of a->b when the
        footprint runs counter-clockwise), z0..z1. Returns the run length. `mirror` runs the texture
        the other way along the wall (lettering that would otherwise read backwards)."""
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        ua, ub = (u0 + L, u0) if mirror else (u0, u0 + L)
        self.poly(mat, [(a[0], a[1], z0), (b[0], b[1], z0), (b[0], b[1], z1), (a[0], a[1], z1)],
                  [(ua, z0), (ub, z0), (ub, z1), (ua, z1)])
        return L

    def cap(self, mat, ring, z, up=True):
        r = ring if up else ring[::-1]
        self.poly(mat, [(x, y, z) for x, y in r], [(x, y) for x, y in r])

    def prism(self, ring, z0, z1, wall, top="roof_grey", bottom=False):
        ring = ccw(ring)
        u = 0.0
        for i in range(len(ring)):
            u += self.wall(wall(i) if callable(wall) else wall, ring[i], ring[(i + 1) % len(ring)], z0, z1, u)
        if top:
            self.cap(top, ring, z1)
        if bottom:
            self.cap(bottom if isinstance(bottom, str) else top, ring, z0, up=False)


def _auto_uv(pts):
    p = np.array(pts)
    n = np.cross(p[1] - p[0], p[2] - p[0])
    if abs(n[2]) > 0.7 * np.linalg.norm(n):
        return [(x, y) for x, y, _ in pts]
    t = np.array([n[1], -n[0], 0.0])
    t /= np.linalg.norm(t) + 1e-9
    return [(float(np.dot(q, t)), float(q[2])) for q in p]


def ccw(ring):
    ring = [tuple(map(float, q)) for q in ring]
    if ring[0] == ring[-1]:
        ring = ring[:-1]
    a = sum(ring[i][0] * ring[(i + 1) % len(ring)][1] - ring[(i + 1) % len(ring)][0] * ring[i][1] for i in range(len(ring)))
    return ring if a > 0 else ring[::-1]


def outward(a, b):
    """Unit outward normal of a counter-clockwise footprint edge a->b."""
    d = np.array(b, float) - np.array(a, float)
    d /= np.linalg.norm(d)
    return np.array([d[1], -d[0]])


def inset(ring, d):
    """The counter-clockwise footprint `ring` moved `d` inward with mitred corners (vertex for vertex)."""
    ring = [np.array(q, float) for q in ccw(ring)]
    out = []
    for i in range(len(ring)):
        n0 = outward(ring[i - 1], ring[i])
        n1 = outward(ring[i], ring[(i + 1) % len(ring)])
        m = n0 + n1
        k = 1.0 + float(np.dot(n0, n1))
        out.append(tuple(ring[i] - m / max(k, 0.3) * d))
    return out


_FAC = {}


def facade_tex(wall, glass, floor, sill, head, phase, win=None):
    """A floor-high facade texture for banded(): the wall's band from the floor to `sill`, glass to `head` with a
    mullion every 1.5 m (or, with win=(width, spacing), punched windows `width` wide every `spacing` m), wall again
    to the next floor. Round 9 (PC check): modelled 0.3-1 m sills and reveals are under a pixel at broadcast range and
    shimmered as wavy stripes; as a texture the engine's mipmaps average them. Returns the texture's name."""
    key = (wall, glass, round(floor, 3), round(sill, 3), round(head, 3), round(phase % floor, 3), win)
    if key in _FAC:
        return _FAC[key]
    name = "fac%d" % len(_FAC)
    px = 24
    wc = np.asarray(Image.open(os.path.join(TEX, wall + ".png")).convert("RGB"), float).reshape(-1, 3).mean(0)
    gc = np.asarray(Image.open(os.path.join(TEX, glass + ".png")).convert("RGB"), float).reshape(-1, 3).mean(0)
    span = 6.0 if win is None else win[1] * max(1, round(6.0 / win[1]))
    W, H = int(round(span * px)), int(round(floor * px))
    x = (np.arange(W) + 0.5) / px
    y = ((np.arange(H)[::-1] + 0.5) / px + phase) % floor   # image rows run top-down, v (height) runs up
    img = np.zeros((H, W, 3), float) + wc + RNG.normal(0, 3.0, (H, W, 3))
    band = (y >= sill) & (y < head)
    if win is None:
        cols = (x % 1.5) >= 0.16  # round 11: 0.08 m mullions vanished in the mipmaps (Victoria Point read a plain slab)
    else:
        cols = (x % win[1]) < win[0]
    m = band[:, None] & cols[None, :]
    img[m] = gc + RNG.normal(0, 4.0, (int(m.sum()), 3))
    _save(name, img)
    TILE[name] = (span, floor)
    _FAC[key] = name
    return name


def banded(g, ring, z0, z1, floor, sill, head, recess, wall, glass, top="roof_grey", parapet=1.0, reveal=None, win=None):
    """Floors of ribbon windows: from each floor's level a solid band `sill` high on the face, then glass up to
    `head`, then solid to the next floor. Round 9: drawn as one flat face per edge carrying a floor-high texture
    (facade_tex), not modelled sills and reveals, which shimmered at range; `recess` and `reveal` are kept for the
    callers' record. win=(width, spacing) gives punched windows instead of ribbons."""
    out = ccw(ring)
    nf = max(1, int(round((z1 - z0) / floor)))
    fl = (z1 - z0) / nf
    tex = facade_tex(wall, glass, fl, sill * fl / floor, head * fl / floor, z0, win)
    u = 0.0
    for i in range(len(out)):
        u += g.wall(tex, out[i], out[(i + 1) % len(out)], z0, z1, u)
    if parapet:
        g.prism(out, z1, z1 + parapet, wall, top=None)
        g.prism(inset(out, 0.3), z1, z1 + parapet, wall, top=None)
        rim = inset(out, 0.3)
        for i in range(len(out)):
            j = (i + 1) % len(out)
            g.poly(wall, [(*out[i], z1 + parapet), (*out[j], z1 + parapet), (*rim[j], z1 + parapet), (*rim[i], z1 + parapet)])
    if top:
        g.cap(top, out, z1)


def cylinder_ring(c, r, n=24, a0=0.0, a1=2 * math.pi):
    return [(c[0] + r * math.cos(a0 + (a1 - a0) * k / n), c[1] + r * math.sin(a0 + (a1 - a0) * k / n)) for k in range(n)]


def lattice_mast(g, mat, c, z0, h, w0=3.0, w1=0.8, bay=3.0):
    """A square steel lattice mast: four legs tapering from w0 to w1 wide, braced every `bay`."""
    nb = max(1, int(h / bay))
    def corner(k, z):
        w = w0 + (w1 - w0) * (z - z0) / h
        sx, sy = ((1, 1), (-1, 1), (-1, -1), (1, -1))[k]
        return np.array([c[0] + sx * w / 2, c[1] + sy * w / 2, z])
    for k in range(4):
        strut(g, mat, corner(k, z0), corner(k, z0 + h), 0.22)
        for b in range(nb):
            za, zb = z0 + b * h / nb, z0 + (b + 1) * h / nb
            strut(g, mat, corner(k, za), corner((k + 1) % 4, zb), 0.1)
            strut(g, mat, corner(k, zb), corner((k + 1) % 4, zb), 0.1)
    # round 14 (scan: the spike stood on nothing, the mast's top being open): a cap plate across the legs' tops
    w = w1 + 0.25
    g.prism([(c[0] - w / 2, c[1] - w / 2), (c[0] + w / 2, c[1] - w / 2), (c[0] + w / 2, c[1] + w / 2), (c[0] - w / 2, c[1] + w / 2)],
            z0 + h - 0.12, z0 + h + 0.08, mat, top=mat, bottom=mat)
    strut(g, mat, np.r_[c, z0 + h], np.r_[c, z0 + h + 6.0], 0.18)


# ---------------------------------------------------------------- the buildings
def _inside(pt, poly):
    x, y = pt
    c = False
    for i in range(len(poly)):
        x0, y0 = poly[i]
        x1, y1 = poly[i - 1]
        if (y0 > y) != (y1 > y) and x < (x1 - x0) * (y - y0) / (y1 - y0) + x0:
            c = not c
    return c


def osm_ways():
    files = sorted(glob.glob("/tmp/marvel_surrounds_*.osm"))
    if not files:
        sys.exit("run tools/grounds/marvel/surrounds.py first (it caches the map tiles in /tmp)")
    _, ways = S.load(files[0], files[1:])
    return {t.get("_id"): (t, p) for t, p in ways if t.get("_id")}


def shade(g, mat, p, t, n, w, size, depth, z, back=0.0):
    """NAB's white sun-shade: a downward-pointing triangle `w` wide and `size` tall on the wall, its top
    edge standing `depth` off the wall at the middle and its point on the wall, so it reads as a white
    triangle with its two halves lit differently (Google Earth c_e, 2026-11-23). p is the top-left corner."""
    p = np.array(p, float)
    A = np.r_[p, z + size]
    B = np.r_[p + t * w, z + size]
    C = np.r_[p + t * w / 2, z]
    M = np.r_[p + t * w / 2 + n * depth, z + size]
    g.poly(mat, [A, C, M])
    g.poly(mat, [M, C, B])
    g.poly(mat, [A, M, B])
    if back > 0:
        # round 14 (scan: 212 shades touched nothing): the shade's back runs `back` metres in to the wall, so it is
        # fixed to the facade, not hanging in the air in front of it
        k_ = np.r_[-n * back, 0.0]
        for a_, b_ in ((A, B), (B, C), (C, A)):
            g.poly(mat, [a_, b_, b_ + k_, a_ + k_])


def polyline_points(pts, n):
    """n+1 points spaced evenly by length along the polyline pts."""
    pts = np.array(pts, float)
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]
    s = np.linspace(0, d[-1], n + 1)
    return np.stack([np.interp(s, d, pts[:, 0]), np.interp(s, d, pts[:, 1])], 1), d[-1]


def nab(g, ring, h=72.0):
    """National Australia Bank, 700 Bourke Street (2004): a triangle in plan between the rail yard,
    Wurundjeri Way and Bourke Street (Google Earth ge_nab_a, ge_nab_b, c_e).
    - Its faces are folded into tall facets about 14 m wide, each leaning out 2.2 m at alternate
      edges, so the light breaks across them as Google Earth shows.
    - The south and east faces are grey-blue glass with white triangular shades climbing in diagonal
      rows. The east face is four glass blocks and a silver-white north tip, split by three slanting
      slots clad orange-red; the south face has red-orange strips down two folds.
    - The west face, to the stadium, is glass under close-set white shades that leave diagonal dark bands.
    - It stands on a 7 m glazed ground storey set back behind white V struts (c_e's white zigzag)."""
    ring = ccw(ring)
    # Round 12 (Google Earth point picks in c_e and c_ne, 2026-11-23): OpenStreetMap's north tip (147.1, -11.0) stops
    # 15-18 m short. Google Earth puts the tip's foot at (157, -0.5) and its top at (153.3, 7.5): the tip leans out
    # over the rail yard. Walls here stand plumb, so the tip goes midway, (155.2, 3.5), and the OSM kink just south
    # of it on the west face (145.4, -16.7) is dropped.
    tip = min(range(len(ring)), key=lambda i: (ring[i][0] - 147.11) ** 2 + (ring[i][1] + 10.96) ** 2)
    assert abs(ring[tip][1] + 10.96) < 0.1, "the OSM north tip moved; re-pick it"
    ring = [(155.2, 3.5) if i == tip else q for i, q in enumerate(ring)
            if not (abs(q[0] - 145.40) < 0.1 and abs(q[1] + 16.71) < 0.1)]
    P = [np.array(q) for q in ring]
    faces = [("south", [P[0], P[1]]), ("east", [P[1], P[2]]), ("west", P[2:] + [P[0]])]
    # Round 12 (real land): the land falls from 4.4 m along the east face (Google Earth: 7 m above sea level at its foot)
    # to 1 m on the west, by the stadium. The 7 m glazed ground storey is read on the east face (c_e, c_ne), so it
    # stands on that face's land; the west's podium glass runs on down to its lower ground. The top (72.4 m, round 13b
    # picks along the whole roof) stays where it was measured.
    east_land = float(np.mean([land.z(*(np.array(P[1]) + (np.array(P[2]) - np.array(P[1])) * f)) for f in (0.1, 0.5, 0.9)]))
    base, top, fold = east_land + 7.0, h, 2.2
    # The east face (Google Earth c_e, PC check of 2026-11-23) is four glass blocks and a silver end, split
    # by three slots clad orange-red that run the full height on a slant: (centre along the face from its
    # south corner, width, how far the slot's top sits along from its foot), read off the 119 m face.
    # Round 8 (PC sun-on check): the red read as 10% of the face against Google Earth's 1.3%, and the face as one
    # flat wall where Google Earth shows four blocks with angled joins. Each slot is a V notch 6 m wide at the face:
    # its two sides angled glass, which catch the light differently from the blocks, and only a 1 m red strip at
    # the back, 4 m in.
    # Round 9 (PC: "the four blocks are coplanar, the same shading, no fold depth"): each east block is one flat
    # plane turned a few degrees from the next, its ends standing out from the face line by these (start, end)
    # metres, so one block's end stands proud of its neighbour and shows its red return wall, as Google Earth's
    # do; the notches between are 3.5 m wide at the face, all red inside.
    slots = {"east": ((0.27, 3.5, 3.0), (0.53, 3.5, -2.5), (0.69, 3.5, 3.0))}
    yaw = {"east": ((0.0, 6.0), (6.0, 0.5), (0.5, 6.0), (5.0, 0.0))}
    depth, back = 3.0, 1.0
    rng = np.random.default_rng(700)
    outline = []
    for name, pl in faces:
        L = polyline_length(pl)
        cuts = [(c * L - w / 2, c * L + w / 2, sh) for c, w, sh in slots.get(name, ())]
        edges = [0.0] + [x for c in cuts for x in c[:2]] + [L]
        shift = [0.0] + [c[2] for c in cuts for _ in (0, 1)] + [0.0]
        u = 0.0
        yw = yaw.get(name)
        nF = outward(pl[0], pl[-1])
        for bi in range(0, len(edges), 2):
            s0, s1 = edges[bi], edges[bi + 1]
            sub = _sub_polyline(pl, s0, s1)
            k = max(1, int(round((s1 - s0) / 14.0)))
            pts, _ = polyline_points(sub, k)
            if yw:
                y0_, y1_ = yw[bi // 2]
                pts = pts + nF[None, :] * np.linspace(y0_, y1_, k + 1)[:, None]
            for j in range(k):
                p0, p1 = pts[j], pts[j + 1]
                w = float(np.linalg.norm(p1 - p0))
                t = (p1 - p0) / w
                n = outward(p0, p1)
                f = ((s0 + (j + 0.5) * (s1 - s0) / k) / L)
                if name == "west":
                    # round 12 (Google Earth nab_nw, PC check obl_nw: ours read dark navy): the west face is tall bands
                    # of light grey panels with dark triangular openings alternating with dark glass under white shades
                    # round 13 (PC check of round 12, obl_w: still dark navy): one pale grey wall with dark triangles
                    mat = "nab_west"
                elif name == "east":
                    mat = "nab_silver" if f > 0.88 else ("nab_glass_a", "nab_glass_b", "nab_glass_c", "nab_glass_d")[bi // 2]
                else:
                    mat = ("nab_glass_b", "nab_glass_a", "nab_glass_c")[min(2, j * 3 // k)]
                # alternate edges lean out (a block's two ends stay plumb, so its slots' walls are flat)
                lean0 = n * fold * (j % 2 == 1) * (yw is None)
                lean1 = n * fold * ((j + 1) % 2 == 1 and j + 1 < k) * (yw is None)
                if j == 0:
                    lean0 = lean0 + t * shift[bi]
                if j == k - 1:
                    lean1 = lean1 + t * shift[bi + 1]
                g.poly(mat, [(*p0, base), (*p1, base), (*(p1 + lean1), top), (*(p0 + lean0), top)],
                       [(u, base), (u + w, base), (u + w, top), (u, top)])
                outline.append(p0 + lean0)
                outline.append(p1 + lean1)
                # the leaning edge leaves a triangular gap to its neighbour: a narrow fold wall closes it
                if j + 1 < k and yw is None:
                    nn = outward(pts[j + 1], pts[min(j + 2, k)])
                    q = pts[j + 1]
                    g.poly(mat, [(*q, base), (*(q + lean1), top), (*(q + nn * fold * ((j + 1) % 2 == 1)), top)])
                # the ground storey: glass set back 2 m, a white V strut pair per facet in front of it
                g.wall("podium_glass", p0 - n * 2.0, p1 - n * 2.0, 0.0, base)
                g.poly("fin_white", [(*(p0 - n * 2.0), base - 0.6), (*(p1 - n * 2.0), base - 0.6),
                                     (*p1, base), (*p0, base)])
                for a_, b_ in ((p0, p0 + t * w / 2), (p0 + t * w / 2, p1)):
                    strut(g, "fin_white", np.r_[a_, base], np.r_[(a_ + b_) / 2 - n * 0.6, 0.0], 0.45)
                    strut(g, "fin_white", np.r_[b_, base], np.r_[(a_ + b_) / 2 - n * 0.6, 0.0], 0.45)
                # red-orange strips down the south face's folds at its thirds
                if name == "south" and k > 2 and j in (k // 3, 2 * k // 3):
                    g.poly("corner_red", [(*p0, base), (*(p0 + t * 3.2), base), (*(p0 + t * 3.2 + lean0), top),
                                          (*(p0 + lean0), top)])
                if mat.startswith("nab_glass"):
                    # white shades, one row a floor (3.9 m), one every 6.5 m along a row, each row stepped
                    # 2.2 m on so they climb in diagonals: about five a row on a 30 m block and eleven rows,
                    # 3.4 m wide and 5.6 m tall, as counted on Google Earth's c_e (2026-11-23)
                    # The west face, to the stadium, carries them far closer (Google Earth from the west, PC check
                    # round 2): 4.2 m wide every 4.8 m, so the face reads pale with the dark glass left in
                    # diagonal bands between them.
                    # Round 8: the east face's shades read 28% of it on the PC against Google Earth's 10.6%: 2.4 m by 3.9 m.
                    # Round 9: Google Earth's east shades are slim (about 1.7 m by 3.5 m), every 4.5 m, and the rows are
                    # uneven, about a third of the places empty: PC measured ours 19.6% white against its 10.6%.
                    # Round 12 (PC check: the east shades sat on a regular grid; Google Earth's run in staggered
                    # diagonals rising to the right, about 60 degrees, some places empty): one every 9 m along a row,
                    # each floor's row stepped 2.2 m on, about one in six left out, a little jitter
                    # Round 12 (nab_nw): the west face's glass bands carry them as the east's do, a little larger
                    sw, sp, sh, st = (2.4, 6.0, 4.0, 2.2) if name == "west" else (1.7, 9.0, 3.5, 2.2)
                    for r, z in enumerate(np.arange(base + 1.0, top - sh - 0.9, 3.9)):
                        for s_ in np.arange((r * st - u) % sp, w - sw - 0.2, sp):
                            if rng.random() < 0.16:
                                continue
                            s_ = float(np.clip(s_ + rng.uniform(-0.3, 0.3), 0.0, w - sw - 0.2))
                            s_ = float(s_) + 0.2  # clear of the facet edge
                            lean = (lean0 + (lean1 - lean0) * (s_ / w)) * ((z - base) / (top - base))
                            shade(g, "fin_white", p0 + t * s_ + lean + n * 0.6, t, n, sw, sh, 0.35, z, back=0.75)  # 0.6 m clears the folded facet, which is not flat
                u += w
            if bi + 2 < len(edges):
                # the slot to the next block: a V notch, its sides angled glass and a red strip at its back, leaning
                # along the face as the blocks' edges do; glass ground storey carried across
                a0 = _at(pl, s1) + (nF * yw[bi // 2][1] if yw else 0.0)
                b0 = _at(pl, edges[bi + 2]) + (nF * yw[bi // 2 + 1][0] if yw else 0.0)
                t = (b0 - a0) / np.linalg.norm(b0 - a0)
                n = outward(a0, b0)
                sa, sb = t * shift[bi + 1], t * shift[bi + 2]
                mid = (_at(pl, s1) + _at(pl, edges[bi + 2])) / 2 - nF * depth
                ai, bi_ = mid - t * back / 2, mid + t * back / 2
                sm = (sa + sb) / 2
                g.poly("corner_red", [(*a0, base), (*ai, base), (*(ai + sm), top), (*(a0 + sa), top)])
                g.poly("corner_red", [(*ai, base), (*bi_, base), (*(bi_ + sm), top), (*(ai + sm), top)])
                g.poly("corner_red", [(*bi_, base), (*b0, base), (*(b0 + sb), top), (*(bi_ + sm), top)])
                g.wall("podium_glass", a0 - n * 2.0, b0 - n * 2.0, 0.0, base)
                g.poly("fin_white", [(*(a0 - n * 2.0), base - 0.6), (*(b0 - n * 2.0), base - 0.6),
                                     (*b0, base), (*a0, base)])
                g.poly("roof_grey", [(*(ai + sm), top), (*(bi_ + sm), top), (*(b0 + sb), top), (*(a0 + sa), top)])
                u += float(np.linalg.norm(b0 - a0))
    # parapet and roof over the facets' tops, plant set back on the roof
    rim = ccw([tuple(q) for q in outline])
    for i in range(len(rim)):
        g.wall("nab_silver", rim[i], rim[(i + 1) % len(rim)], top, top + 1.4)
    # the roof: folded dark glass planes rising from the parapet to a ridge point over the middle, as
    # Google Earth's obl_e and obl_sw show it (not flat)
    nab_roof(g, rim, P, top)
    # the ground storey's soffit
    g.cap("roof_grey", [tuple(q) for q in ring], base - 0.6, up=False)


def _clip_line(p, d, tri):
    """The segment of the line p + s d inside the convex counter-clockwise triangle tri, or None."""
    lo, hi = -1e9, 1e9
    for i in range(3):
        a, b = np.array(tri[i]), np.array(tri[(i + 1) % 3])
        n = -outward(a, b)  # inward
        den = float(np.dot(d, n)); num = float(np.dot(p - a, n))
        if abs(den) < 1e-9:
            if num < 0:
                return None
            continue
        s_ = -num / den
        if den > 0:
            lo = max(lo, s_)
        else:
            hi = min(hi, s_)
    return (p + d * lo, p + d * hi) if hi - lo > 1.0 else None


def nab_roof(g, rim, P, top):
    """NAB's roof as Google Earth's straight-down shot shows it (ge12b nab_top, 2026-11-23): a flat dark grey roof
    under solar arrays with walkways; a field of small teal pyramid rooflights over the middle; round cooling
    towers and a plant room towards the north; a garden strip with a kerb along the east parapet (0.27-0.62 of the
    east face); and two short runs of brick-red folded plates inside it. No sawtooth rows."""
    z = top + 0.3
    g.cap("nab_roof", rim, z)
    tri = [np.array(q) for q in ccw([tuple(q) for q in (P[0], P[1], P[2])])]
    A, B, C = np.array(P[0], float), np.array(P[1], float), np.array(P[2], float)
    # east face runs B (south) to C (north); in_e points into the roof from it
    te = (C - B) / np.linalg.norm(C - B)
    in_e = -outward(B, C)
    Le = float(np.linalg.norm(C - B))
    inner = [np.array(q) for q in inset([tuple(q) for q in tri], 6.0)]
    tw = (A - C) / np.linalg.norm(A - C)
    in_w = -outward(C, A)
    # Round 12 (Google Earth obl_e close up, ge12): no sawtooth rows (the roof is solar arrays edge to edge, in
    # nab_roof's texture); the garden sits right behind the east parapet over the second block, 0.29 to 0.48 of the
    # face, sunken 1 m; the folded brick-red plates are one patch: a band behind the garden and, over the third
    # block, right up to the parapet. Round 11's strip along the whole parapet and three stepped rows were too much.
    # Round 12 (Google Earth straight down on the roof, ge12b nab_top): the garden runs along the east parapet from
    # 0.27 to 0.62 of the east face, about 12 m deep; inside it a zigzag strip of brick-red folded plates from 0.33 to
    # 0.87, 12 to 26 m in; south-west of those a field of small glass pyramids (rooflights) in staggered rows; the rest
    # of the roof is solar arrays (nab_roof's texture). No sawtooth rows.
    # (the cap is one polygon, so the garden is laid on it inside a 0.6 m planter kerb, not sunk through it)
    g0, g1, d0, d1 = 0.27 * Le, 0.62 * Le, 0.8, 12.0
    q = [B + te * g0 + in_e * d0, B + te * g1 + in_e * d0, B + te * g1 + in_e * d1, B + te * g0 + in_e * d1]
    g.poly("roof_garden", [(*x, z + 0.05) for x in ccw([tuple(x) for x in q])])
    for i in range(4):
        a_, b_ = q[i], q[(i + 1) % 4]
        g.poly("roof_grey", [(*a_, z), (*b_, z), (*b_, z + 0.6), (*a_, z + 0.6)])
        g.poly("roof_grey", [(*b_, z), (*a_, z), (*a_, z + 0.6), (*b_, z + 0.6)])
    rng = np.random.default_rng(71)
    for k in range(16):  # shrubs and small trees along the garden
        c = B + te * (g0 + (g1 - g0) * (k + 0.5) / 16) + in_e * rng.uniform(d0 + 1.5, d1 - 1.5)
        if k % 4 == 1:
            tree(g, c, z, 4.5, 1.8)
        else:
            g.prism(cylinder_ring(c, 1.0, 6), z, z + 1.0, "roof_garden", top="roof_garden")

    def folded(p0, p1, w_dir, width, n, rise=2.4):
        """A zigzag of folded plates: n diamonds along p0-p1, each ridge rising `rise` at its middle."""
        L = float(np.linalg.norm(p1 - p0)); t = (p1 - p0) / L
        for i in range(n):
            a0 = p0 + t * L * i / n
            a1 = p0 + t * L * (i + 1) / n
            m = (a0 + a1) / 2 + w_dir * width / 2
            peak = np.r_[m, z + rise]
            for x0, x1 in ((a0, a1), (a1, a1 + w_dir * width), (a1 + w_dir * width, a0 + w_dir * width), (a0 + w_dir * width, a0)):
                g.poly("nab_terra", [(*x0, z), (*x1, z), tuple(peak)])
    # round 18 (orbit fault "red pyramids"): Esri's imagery of 25 Nov 2025 shows the red-brown band lying nearly flat,
    # folds shallow enough to read only as shading, so the ridges rise 0.6 m, not 2.4
    folded(B + te * (0.33 * Le) + in_e * 12.5, B + te * (0.87 * Le) + in_e * 12.5, in_e, 7.0, 9, rise=0.6)
    folded(B + te * (0.40 * Le) + in_e * 19.5, B + te * (0.80 * Le) + in_e * 19.5, in_e, 6.5, 6, rise=0.6)
    # round 18c: the rooflights. Esri's imagery of 25 Nov 2025 (0.3 m) shows no pyramids here: short dark glass strips,
    # about 7 m by 1.2 m, in staggered rows about 4 m apart, parallel to the roof's south edge (A-B). They stand as low
    # glazed ridges, 0.5 m high. Rounds 11-12 read Google Earth's mesh as 4.4 m pyramids 2 m tall; that was wrong.
    ts = (B - A) / np.linalg.norm(B - A)
    ns = np.array((-ts[1], ts[0]))
    if np.dot(ns, cen0 := (A + B + C) / 3.0 - A) < 0:
        ns = -ns
    for r in range(7):
        for c_ in range(5):
            f_ = 0.30 + 0.09 * c_ + 0.045 * (r % 2)
            ctr = A + (B - A) * f_ + ns * (16.0 + 4.0 * r)
            if not _inside(tuple(ctr), [tuple(x) for x in inner]):
                continue
            p0, p1 = ctr - ts * 3.5, ctr + ts * 3.5
            w0, w1 = p0 - ns * 0.6, p1 - ns * 0.6
            v0, v1 = p0 + ns * 0.6, p1 + ns * 0.6
            r0, r1 = np.r_[p0, z + 0.5], np.r_[p1, z + 0.5]
            g.poly("nab_rooflight", [(*w0, z), (*w1, z), tuple(r1), tuple(r0)])
            g.poly("nab_rooflight", [(*v1, z), (*v0, z), tuple(r0), tuple(r1)])
            g.poly("nab_rooflight", [(*w0, z), tuple(r0), (*v0, z)])
            g.poly("nab_rooflight", [(*v1, z), tuple(r1), (*w1, z)])

    # plant: six round cooling towers and a plant room, north of the middle (Google Earth's white drums)
    cen = (A + B + C) / 3.0
    pc = cen + (C - cen) * 0.25 + in_e * 0.0
    for i in range(6):
        c = pc + te * (3.6 * (i % 3)) + tw * (3.6 * (i // 3))
        g.prism(cylinder_ring(c, 1.5, 10), z, z + 2.4, "steel", top="roof_grey")
    pr = pc - te * 6.0 - tw * 2.0
    room = [pr, pr + te * 8.0, pr + te * 8.0 + in_w * 5.0, pr + in_w * 5.0]
    g.prism([tuple(x) for x in room], z, z + 3.2, "roof_grey", top="roof_grey")


def _at(pl, s):
    """The plan point s metres along the polyline pl."""
    pl = np.array(pl, float)
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pl, axis=0), axis=1))]
    return np.array([np.interp(s, d, pl[:, 0]), np.interp(s, d, pl[:, 1])])


def _sub_polyline(pl, s0, s1):
    """The part of polyline pl from s0 to s1 metres along it, its corners kept."""
    pl = np.array(pl, float)
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pl, axis=0), axis=1))]
    return [_at(pl, s0)] + [pl[i] for i in range(len(pl)) if s0 < d[i] < s1] + [_at(pl, s1)]


def polyline_length(pl):
    return float(sum(np.linalg.norm(np.array(pl[i + 1]) - np.array(pl[i])) for i in range(len(pl) - 1)))


def navy_block_face(g):
    """The navy face west of Gate 7 (Gate 8's block L, gates68 below: its face from (-88.48, 91.22) to (-99.1, 96.81),
    looking north-north-east over the forecourt deck at 8.6, 19 m to its roof), from the person's 2019 street view
    (marvel-complete/refs/gate7_navy/sv2019_navy_face.png, 1 Dec: "who cares, 2019 is recent enough"). No mural on it:
    a darker band along its foot with a dark glazed door at its east end, a tall slot window above the door, a downpipe,
    a wall lamp, and the green wall coil, six rings on a stem hooked over at the top. Positions along the face scaled
    off the photo at 23 px per metre across its 12 m from its east end (u), heights as shares of the 19 m face."""
    A, B = np.array([-88.48, 91.22]), np.array([-99.1, 96.81])
    L = float(np.linalg.norm(B - A))
    t = (B - A) / L
    n = np.array([t[1], -t[0]])                                         # outward, to the right of A->B
    D = 8.6
    def q(u, d=0.0):
        return A + t * u + n * d
    def face(mat, u0, u1, z0, z1, d):
        g.wall(mat, tuple(q(u0, d)), tuple(q(u1, d)), D + z0, D + z1)
    face("navy_base", 0.0, 0.95, 0.0, 2.9, 0.02)
    face("navy_base", 3.8, L, 0.0, 2.9, 0.02)
    face("dark_glass", 0.95, 3.8, 0.0, 2.7, 0.03)                      # the glazed door
    face("navy_base", 0.95, 3.8, 2.7, 2.9, 0.02)
    for k in (1, 2):                                                    # the door's two mullions
        p = q(0.95 + 2.85 * k / 3, 0.07)
        strut(g, "steel_dark", (p[0], p[1], D), (p[0], p[1], D + 2.7), 0.08)
    face("dark_glass", 3.2, 4.0, 3.2, 16.5, 0.03)                       # the slot window
    for k in range(9):
        z = D + 3.2 + 13.3 * k / 8
        a_, b_ = q(3.2, 0.06), q(4.0, 0.06)
        strut(g, "steel_dark", (a_[0], a_[1], z), (b_[0], b_[1], z), 0.07)
    p = q(5.4, 0.14)
    strut(g, "pipe_grey", (p[0], p[1], D), (p[0], p[1], D + 17.9), 0.16)                     # the downpipe
    g.prism([tuple(q(7.0)), tuple(q(8.1)), tuple(q(8.1, 0.45)), tuple(q(7.0, 0.45))], D + 16.0, D + 16.4, "navy_base",
            top="navy_base", bottom=True)                               # the wall lamp, dark as the photo's
    # the coil: six rings 2.0 m across, 0.8 m apart, round a stem 1.1 m off the wall (cloud side by side: 2.3 m rings
    # 0.95 apart of a 0.42 m tube read heavier than the photo's thin open coil); the stem rises from the top
    # ring, bends over toward the east and ends pointing down (the photo's hook)
    c = q(3.6, 1.1)
    pts = []
    for i in range(6 * 20 + 1):
        a_ = i / 20 * 2 * math.pi
        pts.append((c[0] + 1.0 * math.cos(a_), c[1] + 1.0 * math.sin(a_), D + 12.2 + 0.8 * i / 20))
    # pc15: its top stood over the roof edge seen from the deck; the photo keeps it just under
    for u, z in ((2.75, 17.2), (2.75, 17.5), (3.0, 17.8), (3.5, 17.9), (4.0, 17.7), (4.2, 17.3)):
        p = q(u, 1.1)
        pts.append((p[0], p[1], D + z))
    for a_, b_ in zip(pts[:-1], pts[1:]):
        strut(g, "wall_coil", a_, b_, 0.3)
    p0, p1 = q(3.6, 0.0), q(3.6, 1.1)
    strut(g, "steel_dark", (p0[0], p0[1], D + 14.0), (p1[0], p1[1], D + 14.0), 0.12)    # its bracket to the wall


def _obox(g, mat, c, axes, half):
    """A box at `c` (x, y, z) with its three unit `axes` and half sizes `half`, any way up."""
    c = np.array(c, float)
    A = [np.array(a, float) * h for a, h in zip(axes, half)]
    for i in range(3):
        j, k = (i + 1) % 3, (i + 2) % 3
        for s in (-1.0, 1.0):
            q = [c + s * A[i] + sj * A[j] + sk * A[k] for sj, sk in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            g.poly(mat, _out([tuple(p) for p in q], c))


def _limb(g, mat, a, b, ra, rb, n=7):
    """A round tapering limb from a (radius ra) to b (radius rb)."""
    a, b = np.array(a, float), np.array(b, float)
    d = (b - a) / np.linalg.norm(b - a)
    u = np.cross(d, [0.0, 0.0, 1.0])
    if np.linalg.norm(u) < 1e-6:
        u = np.array([1.0, 0.0, 0.0])
    u /= np.linalg.norm(u)
    v = np.cross(d, u)
    ring = lambda p, r: [p + (u * math.cos(2 * math.pi * k / n) + v * math.sin(2 * math.pi * k / n)) * r for k in range(n)]
    A_, B_ = ring(a, ra), ring(b, rb)
    mid = (a + b) / 2
    for k in range(n):
        q = [A_[k], A_[(k + 1) % n], B_[(k + 1) % n], B_[k]]
        g.poly(mat, _out([tuple(p) for p in q], mid), axis=None)
    g.poly(mat, _out([tuple(p) for p in B_], mid))


def cow_up_a_tree(g, c, z0):
    """John Kelly's "Cow Up a Tree" (2000, painted bronze, 8 m): a boxy white cow with black rectangular patches, upside
    down and tilted with its head end high, wedged between the two arms of a thick bare tree. Proportions measured off
    the City of Melbourne collection's photos (citycollection.melbourne.vic.gov.au/cow-up-a-tree, 116 px a metre against
    the 8 m height): trunk 1.2 m across at the ground, fork 2.75 m up, body 3.4 x 1.6 x 1.25 m centred 4.6 m up and
    tilted 24 degrees, arms to 8.0 and 6.6 m. The photos look west over the harbour and see it side-on, so its length
    runs north-south, head to the south."""
    U = np.array([math.sin(math.radians(195.0)), math.cos(math.radians(195.0)), 0.0])   # towards the head
    Wv = np.array([-U[1], U[0], 0.0])                                                    # towards the esplanade (east)
    Zh = np.array([0.0, 0.0, 1.0])
    O = np.array([c[0], c[1], z0])
    P = lambda u, w, z: tuple(O + U * u + Wv * w + Zh * z)
    T = "steel_dark_tree"
    _limb(g, T, P(0, 0, -0.1), P(0, 0, 1.2), 0.6, 0.38, 9)
    _limb(g, T, P(0, 0, 1.2), P(0.03, 0, 2.85), 0.38, 0.37, 9)
    for pts in (
        [(0.05, 0.0, 2.7, 0.30), (1.12, 0.55, 3.45, 0.24), (1.85, 0.82, 6.1, 0.13), (2.6, 0.72, 8.0, 0.03)],       # the tall south arm
        [(-0.05, 0.0, 2.7, 0.30), (-1.5, 0.6, 4.57, 0.22), (-1.9, 0.82, 5.7, 0.10), (-1.85, 0.8, 6.6, 0.03)],     # the north arm
        [(0.0, 0.0, 2.7, 0.28), (0.5, -0.82, 3.9, 0.20), (0.9, -0.86, 6.4, 0.08), (1.0, -0.7, 7.3, 0.02)],        # behind the cow
        [(0.0, 0.0, 2.7, 0.26), (-1.0, -0.82, 4.0, 0.16), (-1.5, -0.86, 5.0, 0.04)],
        [(1.66, 0.76, 5.4, 0.06), (1.2, 0.9, 6.05, 0.02)], [(-1.7, 0.7, 5.2, 0.05), (-1.2, 0.76, 6.3, 0.02)],     # twigs
    ):
        for (u0, w0, za, ra), (u1, w1, zb, rb) in zip(pts[:-1], pts[1:]):
            _limb(g, T, P(u0, w0, za), P(u1, w1, zb), ra, rb)
    t_ = math.radians(24.0)
    A = U * math.cos(t_) + Zh * math.sin(t_)       # along the body, to the head
    B = -U * math.sin(t_) + Zh * math.cos(t_)      # out of the belly: the legs' way, up
    C = np.array(P(-0.3, 0.0, 4.57))
    at = lambda s, t, w: C + A * s + B * t + Wv * w
    box = lambda mat, s0, s1, t0, t1, w0, w1: _obox(g, mat, at((s0 + s1) / 2, (t0 + t1) / 2, (w0 + w1) / 2), (A, B, Wv),
                                                   ((s1 - s0) / 2, (t1 - t0) / 2, (w1 - w0) / 2))
    box("cow_white", -1.7, 1.7, -0.8, 0.8, -0.62, 0.62)
    e = 0.02
    for s0, s1, t0, t1 in ((-0.94, 0.33, -0.8 - e, 0.8 + e), (-1.7 - e, -1.3, -0.8 - e, 0.3), (-1.25, -1.0, -0.1, 0.3),
                           (0.47, 1.23, 0.25, 0.8 + e), (1.09, 1.56, -0.5, -0.1), (0.52, 0.99, -0.75, -0.35)):
        box("cow_black", s0, s1, t0, t1, -0.62 - e, 0.62 + e)
    for s0, L in ((0.2, 0.75), (-1.62, 0.8)):      # a front and a hind leg each side, black with white hooves
        for w0 in (-0.5, 0.2):
            box("cow_black", s0, s0 + 0.3, 0.8, 0.8 + L - 0.18, w0, w0 + 0.3)
            box("cow_white", s0 - 0.01, s0 + 0.31, 0.8 + L - 0.18, 0.8 + L, w0 - 0.01, w0 + 0.31)
    box("cow_black", 1.7, 2.6, -0.45, 0.0, -0.2, 0.2)          # the neck
    box("cow_black", 2.6, 2.9, -0.5, 0.05, -0.22, 0.22)        # the head, its muzzle white
    box("cow_white", 2.9, 3.15, -0.45, -0.05, -0.18, 0.18)


def pink_plaza(g):
    """The two pink-paved wharf plazas on the water off Harbour Esplanade (OPEN_ITEMS B6), redrawn 8 Dec 2026 from the
    Esri satellite of 25 Nov 2025. The 1 Dec build stood the cow on the north plaza (opposite La Trobe Street, where a
    2018 plan meant to move it); the satellite shows it still on the south plaza's lawn by the ferry jetties, and the
    north plaza an open paved square. Here: the north plaza to its real skewed outline with its paving, and the cow on
    the south plaza's four-sided lawn (the south plaza's own paving and round beds are sunset_plaza). Left out, not
    verified from the ground: the lamp posts, the painted yellow 18 and 08, the event tents."""
    Z = -0.6
    g.prism(NORTH_PLAZA, WATER_Z - 0.5, Z, "concrete_deck", top="plaza_north")
    zl = south_deck_z(*COW_AT)
    # a sloped granite kerb 0.5 m wide and 0.3 m high, then grass rising gently to the trunk (collection photos)
    cc = np.mean(np.array(COW_LAWN), axis=0)
    inner = [tuple(cc + (np.array(q) - cc) * 0.84) for q in COW_LAWN]
    n = len(COW_LAWN)

    def up(mat, pts):
        a, b, c = (np.array(q, float) for q in pts[:3])
        g.poly(mat, pts if np.cross(b - a, c - a)[2] > 0 else pts[::-1])

    for i in range(n):
        j = (i + 1) % n
        up("concrete_deck", [(*COW_LAWN[i], zl), (*COW_LAWN[j], zl), (*inner[j], zl + 0.3), (*inner[i], zl + 0.3)])
        up("verge_grass", [(*inner[i], zl + 0.3), (*inner[j], zl + 0.3), (*COW_AT, zl + 0.55)])
    cow_up_a_tree(g, COW_AT, zl + 0.5)


def strut(g, mat, a, b, r):
    """A square-section strut from a to b, r wide."""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    d /= np.linalg.norm(d)
    u = np.cross(d, [0, 0, 1.0])
    if np.linalg.norm(u) < 1e-6:
        u = np.array([1.0, 0, 0])
    u /= np.linalg.norm(u)
    v = np.cross(d, u)
    c = [u * r / 2 + v * r / 2, -u * r / 2 + v * r / 2, -u * r / 2 - v * r / 2, u * r / 2 - v * r / 2]
    for i in range(4):
        g.poly(mat, [a + c[i], a + c[(i + 1) % 4], b + c[(i + 1) % 4], b + c[i]])


def seven(g, ring):
    """The former Seven Network headquarters, 150-170 Harbour Esplanade (Google Earth ge_seven_b,
    ge_ferry_b, c_w, c_nw): four storeys of pale grey panels with ribbon windows set back in each
    floor, a rooftop plant room and the station's steel lattice mast, and at its south corner on
    the promenade a round drum in tiers that steps in towards the top."""
    ring = ccw(ring)
    # OpenStreetMap draws the drum as the arc of the footprint's first points; the block takes the chord
    arc = [q for q in ring if math.hypot(q[0] + 147.5, q[1] - 40.5) < 11.0]
    block = [q for q in ring if q not in arc[1:-1]]
    # round 12 (PC check of round 11, c_nw; Google Earth seven_w, seven_nw close up): its walls are a blue glass
    # curtain wall with thin pale spandrels, not pale panels with ribbon windows
    banded(g, block, 0.0, 16.8, 4.2, 0.45, 4.0, 0.35, "pale_panel", "seven_glass")
    c = np.mean(np.array(block), 0)
    g.prism([tuple(c + (np.array(q) - c) * 0.4) for q in block], 16.8, 20.2, "pale_panel", top="roof_grey")
    # the mast is a slim lattice column standing against the west face, by Harbour Esplanade, from the ground to about
    # 34 m (triangulated from seven_w: 0.82 of the way along the west wall from its south end); round 11 had it on the
    # roof's east half, about 340 px left of Google Earth's in c_nw
    a_, b_ = np.array((-168.6, 54.3)), np.array((-180.0, 87.7))
    mp = a_ + (b_ - a_) * 0.82 - outward(tuple(a_), tuple(b_)) * 1.2  # the map draws this edge clockwise: minus is west
    assert mp[0] < -178.5
    lattice_mast(g, "steel", tuple(mp), 0.0, 28.0, w0=1.4, w1=0.9, bay=2.5)  # with its 6 m spike, 34 m
    d = (-147.5, 40.5)
    banded(g, cylinder_ring(d, 10.4, 28), 0.0, 12.6, 4.2, 1.0, 3.6, 0.3, "pale_panel", "dark_glass", parapet=0.6)
    banded(g, cylinder_ring(d, 8.2, 24), 12.6, 16.8, 4.2, 1.0, 3.6, 0.3, "pale_panel", "dark_glass", parapet=0.6)
    g.prism(cylinder_ring(d, 6.0, 20), 16.8, 18.8, "pale_panel", top="roof_grey")


def round_office(g, ring, h=29.0):
    """The curved glass office south-west of the stadium on Harbour Esplanade (Google Earth
    ge_aflhouse_b, c_sw): eight floors of glass, each floor's slab edge a white band standing out."""
    banded(g, ring, 0.0, h, h / 6, 0.3, 3.4, 0.3, "white_band", "round_glass", parapet=1.2)  # round 12: thin pale rails
    # round 15 (the person's photo 2 and Commons' 2023 south-west view): slim yellow vertical fins up the glass
    P = np.array(ccw(ring), float)
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.r_[P, P[:1]], axis=0), axis=1))]
    for s_ in np.arange(4.0, L[-1], 9.0):
        i = int(np.searchsorted(L, s_) - 1)
        a, b = P[i], P[(i + 1) % len(P)]
        t = (b - a) / max(1e-6, np.linalg.norm(b - a))
        n = np.array([t[1], -t[0]])
        c = a + t * (s_ - L[i]) + n * 0.35
        q = [tuple(c - t * 0.2), tuple(c + t * 0.2), tuple(c + t * 0.2 + n * 0.3), tuple(c - t * 0.2 + n * 0.3)]
        g.prism(q, 0.5, h + 0.6, "fin_yellow", top="fin_yellow")


def ferry(g, ring):
    """The ferry terminal shed on the harbour plaza: a low glazed box under a white gable roof with
    a glazed ridge (Google Earth ge_ferry_b)."""
    ring = ccw(ring)
    banded(g, ring, 0.0, 4.2, 4.2, 0.9, 3.7, 0.2, "white_band", "office_glass", top=None, parapet=0)
    P = np.array(ring)
    # roof: ridge along the long axis
    e = [np.linalg.norm(P[(i + 1) % len(P)] - P[i]) for i in range(len(P))]
    i = int(np.argmax(e))
    a, b = P[i], P[(i + 1) % len(P)]
    t = (b - a) / np.linalg.norm(b - a)
    n = np.array([-t[1], t[0]])
    c = P.mean(0)
    L = float(np.linalg.norm(b - a)) / 2 + 0.6
    proj = [float(np.dot(q - c, n)) for q in P]
    w0, w1 = min(proj) - 0.6, max(proj) + 0.6
    ra, rb = c - t * L, c + t * L
    for side, wv in ((w0, w0), (w1, w1)):
        pass
    r0 = np.r_[ra, 6.0]
    r1 = np.r_[rb, 6.0]
    e0 = [np.r_[ra + n * w0, 4.2], np.r_[rb + n * w0, 4.2]]
    e1 = [np.r_[ra + n * w1, 4.2], np.r_[rb + n * w1, 4.2]]
    g.poly("white_band", [e0[0], e0[1], r1, r0])
    g.poly("white_band", [e1[1], e1[0], r0, r1])
    g.poly("white_band", [e0[0], r0, e1[0]])
    g.poly("white_band", [e1[1], r1, e0[1]])
    # glazed ridge light
    # round 14 (scan: the glass floated 0.25 m over the ridge): a raised glazed box standing on the ridge
    g.prism([tuple(ra + n * 1.2), tuple(rb + n * 1.2), tuple(rb - n * 1.2), tuple(ra - n * 1.2)], 5.4, 6.25, "office_glass", top="office_glass")


def rocks(g, shore, water, width=6.5, seed=5):
    """Rock armour along a sea wall: boulders 0.7 to 1.6 m across in a band `width` wide on the water
    side of the polyline `shore` (Google Earth: Harbour Esplanade's grey-brown rip-rap)."""
    rng = np.random.default_rng(seed)
    P = np.array(shore, float)
    for i in range(len(P) - 1):
        a, b = P[i], P[i + 1]
        L = float(np.linalg.norm(b - a))
        if L < 0.5:
            continue
        t = (b - a) / L
        n = np.array([t[1], -t[0]])
        if not water(tuple((a + b) / 2 + n * 2.0)):
            n = -n
        for _ in range(int(L * width / 1.1)):
            p = a + t * rng.uniform(0, L) + n * rng.uniform(0.2, width)
            r = rng.uniform(0.5, 1.0)
            # round 13 (PC check of round 12, c_w: no rock showed; cloud check view chk_rocks): the land data runs on
            # flat over the harbour (about 0.8-1.2 m under the promenade, the water painted on it), so armour drawn up
            # from sea level stayed under it. Each boulder now stands on the land under it, 0.7-1.3 m proud at the wall
            # and lower outward
            hgt = rng.uniform(0.7, 1.3) * (1.0 - 0.6 * float(np.dot(p - a, n)) / width)
            k = rng.integers(5, 7)
            ang = rng.uniform(0, 2 * math.pi)
            base = [(p[0] + r * math.cos(ang + 2 * math.pi * m / k) * rng.uniform(0.75, 1.15),
                     p[1] + r * math.sin(ang + 2 * math.pi * m / k) * rng.uniform(0.75, 1.15)) for m in range(k)]
            # round 12 (real land): the water is at sea level (model -2.6) and the promenade 1.6-1.8 m above it, so the
            # armour stands from the water up the sea wall, its tips reaching to about 0.5 m under the promenade
            zl = float(land.z(*p)) - 0.25 - g.lift
            tip = (p[0] + rng.normal(0, 0.12), p[1] + rng.normal(0, 0.12), zl + hgt)
            mat = ("rock_a", "rock_b")[int(rng.integers(0, 2))]
            for m in range(k):
                g.poly(mat, [(*base[m], zl), (*base[(m + 1) % k], zl), tip])


def pile(g, c, k, h=1.1):
    """One old timber pile standing out of the water, k its number in its field (heights vary 1.1-1.9 m)."""
    c = np.array(c, float)
    # round 15: the land data runs on flat over the harbour with the water painted on it (about 1 m up, see
    # rocks()), which had buried every pile; they now stand from it, 1.1-1.9 m proud
    zw = float(land.z(*c)) - g.lift
    ph = h + 0.8 * ((k * 7) % 5) / 4.0
    g.prism(cylinder_ring(c, 0.28, 6), zw - 0.5, zw + ph, "timber", top="timber")
    # round 15 (the person's photos 1 and 2, Commons 2023): each pile wears a white conical cap
    zc = zw + ph
    cr = cylinder_ring(c, 0.34, 8)
    g.prism(cr, zc - 0.25, zc, "pile_cap", top=None)
    for m in range(8):
        g.poly("pile_cap", [(*cr[m], zc), (*cr[(m + 1) % 8], zc), (c[0], c[1], zc + 0.32)])


def gangway(g, ring, edge):
    """The hinged gangway from the plaza's edge down to a floating jetty: 2.2 m wide, with rails."""
    J = np.array(ring, float)
    E = np.array(edge, float)
    best = None
    for q in J:
        for i in range(len(E) - 1):
            a, b = E[i], E[i + 1]
            t = np.clip(np.dot(q - a, b - a) / np.dot(b - a, b - a), 0, 1)
            p = a + (b - a) * t
            d = float(np.linalg.norm(q - p))
            if best is None or d < best[0]:
                best = (d, p, q)
    d, p, q = best
    if d < 0.5:
        return
    t = (q - p) / d
    n = np.array([-t[1], t[0]]) * 1.1
    # round 12 (real land): from the promenade's edge down to the pontoon riding on the water (sea level, model -2.6)
    zp, zq = float(land.z(*p)) - 0.05 - g.lift, WATER_Z + 0.5 - g.lift
    g.poly("concrete_deck", [(*(p - n), zp), (*(p + n), zp), (*(q + n), zq), (*(q - n), zq)][::-1])
    for sgn in (-1, 1):
        strut(g, "steel", np.r_[p + n * sgn, zp + 1.0], np.r_[q + n * sgn, zq + 1.0], 0.06)


# the harbour's water: sea level in the model (land.py; the LiDAR reads 0 m above sea level over Victoria Harbour)
WATER_Z = -2.6


# the south wharf plaza's deck: level, at the height of Harbour Esplanade's edge beside it (the land there reads
# -1.0 to -1.1), and following the land where that stands higher (its south-east corner)
SOUTH_DECK_Z = -1.0


def south_deck_z(x, y):
    return max(float(land.z(x, y)) + 0.04, SOUTH_DECK_Z)


def ferry_jetty(g, pontoon, top, foot):
    """One of the two ferry jetties off the south wharf plaza. OpenStreetMap draws each as one outline: a floating
    pontoon 3.5 m wide and, at its plaza end, a walkway 2.3 m wide, which is the hinged gangway down from the deck.
    pontoon: the floating part; top: the gangway's two corners at the plaza; foot: its two corners on the pontoon."""
    jetty(g, pontoon)
    a, b = (np.array(q, float) for q in top)
    c, d = (np.array(q, float) for q in foot)
    run = (a + b) / 2 - (c + d) / 2
    run /= np.linalg.norm(run)
    a, b = a + run * 3.0, b + run * 3.0     # on under the deck's edge (the outline stops 2.5 m short of it)
    zp, zq = SOUTH_DECK_Z - 0.05 - g.lift, WATER_Z + 0.5 - g.lift
    quad = [(*a, zp), (*b, zp), (*c, zq), (*d, zq)]
    p0, p1, p2 = (np.array(q, float) for q in quad[:3])
    g.poly("concrete_deck", quad if np.cross(p1 - p0, p2 - p0)[2] > 0 else quad[::-1])
    for hi, lo in ((a, d), (b, c)):
        strut(g, "steel", np.r_[hi, zp + 1.0], np.r_[lo, zq + 1.0], 0.06)


def jetty(g, ring, z=0.5):
    """A floating jetty or pontoon from its OpenStreetMap outline: a concrete deck with its edge."""
    g.prism(ring, WATER_Z - 0.3 - g.lift, WATER_Z + z - g.lift, "concrete_deck", top="concrete_deck")


def quay_edge(g, ring, box, width=10.0, back=12.0, skip=()):
    """pc15 (1 Dec): along NewQuay the land met the water in 5 m stair-steps (the terrain grid, its cells lowered to the
    water by land.newquay_water) and stopped about 5.5 m short of the marina's walkway. A quay wall on OpenStreetMap's
    water line (way 23368547) from under the water to the land, and a paved strip `width` m inland at the land's height
    `back` m in (land.newquay_water lowers the 5 m band behind the line, so the strip hides the grid's slope)."""
    from shapely.geometry import Point as _Pt, Polygon as _P
    water = _P(ring).buffer(0)
    x0, x1, y0, y1 = box
    pts = [np.array(q, float) for q in ring]
    u = 0.0
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        if not all(x0 <= q[0] <= x1 and y0 <= q[1] <= y1 for q in (a, b)):
            continue
        t = b - a
        L = float(np.linalg.norm(t))
        if L < 0.05:
            continue
        t /= L
        n = np.array([-t[1], t[0]])
        m = (a + b) / 2
        if water.contains(_Pt(*(m + n * 0.5))):
            n = -n                                  # n points inland
        if any(k.contains(_Pt(*(m + n * d))) for k in skip for d in (1.0, 5.0, 9.0)):
            continue                                # a wharf plaza stands here: its own deck is the edge
        # the strip lies a little over the highest land under it (pc16 cloud check: level with the land 12 m in, most of
        # it was buried where the grid's cells by the line still stood high)
        za = max(float(land.z(*(a + n * d))) for d in (0.0, 2.5, 5.0, 7.5, 10.0, back)) + 0.06 - g.lift
        zb = max(float(land.z(*(b + n * d))) for d in (0.0, 2.5, 5.0, 7.5, 10.0, back)) + 0.06 - g.lift
        zw = WATER_Z - 0.5 - g.lift
        # the wall faces the water: a quad faces the right of its run, so wind it from b to a when inland is the right
        q0, q1 = (b, a) if (t[0] * n[1] - t[1] * n[0]) < 0 else (a, b)
        z0, z1 = (zb, za) if (t[0] * n[1] - t[1] * n[0]) < 0 else (za, zb)
        g.poly("concrete_deck", [(*q0, zw), (*q1, zw), (*q1, z1), (*q0, z0)])
        ai, bi = a + n * width, b + n * width
        # pc16 cloud check: wound by the side test alone, half the strip faced down and was culled; up by its normal
        quad = [(*a, za), (*b, zb), (*bi, zb), (*ai, za)]
        if (t[0] * n[1] - t[1] * n[0]) < 0:
            quad = quad[::-1]
        g.poly("quay_paving", quad)
        u += L


def pontoons(g, ring, z=0.5):
    """A marina's walkway with its finger pontoons, one OpenStreetMap outline: its deep notches between the fingers
    are cut into triangles that keep to the outline (one many-sided face folds across the water)."""
    from shapely import constrained_delaunay_triangles
    from shapely.geometry import Polygon as _P
    ring = [tuple(q) for q in ring]
    if ring[0] == ring[-1]:
        ring = ring[:-1]
    ring = ccw(ring)
    z0, z1 = WATER_Z - 0.3 - g.lift, WATER_Z + z - g.lift
    u = 0.0
    for i in range(len(ring)):
        u += g.wall("concrete_deck", ring[i], ring[(i + 1) % len(ring)], z0, z1, u)
    for tri in constrained_delaunay_triangles(_P(ring)).geoms:
        g.cap("concrete_deck", ccw(list(tri.exterior.coords)[:-1]), z1)


def balconies(g, ring, z0, z1, floor, depth, wave=0.0, seed=0, glass="tower_glass", roof="roof_grey"):
    """A residential tower of balconies: each floor a white slab edge on the footprint (pushed out by
    up to `wave` metres in a slow ripple that drifts floor to floor, as 720 Bourke's are), glass set
    back `depth` behind it, a glass balustrade at the slab edge."""
    out = ccw(ring)
    c = np.mean(np.array(out), 0)
    core = inset(out, depth)
    nf = max(1, int(round((z1 - z0) / floor)))
    fl = (z1 - z0) / nf
    u = 0.0
    for i in range(len(core)):
        j = (i + 1) % len(core)
        u += g.wall(glass, core[i], core[j], z0, z1, u)
    # round 13 (PC check of round 12, ext_315/c_se: ours read straight bands): the footprint cut every 2 m so the
    # ripple bends each slab edge, a wave about 18 m long along the face that drifts floor to floor
    dense, sarc = [], []
    acc = 0.0
    for i in range(len(out)):
        p0, p1 = np.array(out[i], float), np.array(out[(i + 1) % len(out)], float)
        L = float(np.linalg.norm(p1 - p0))
        k = max(1, int(math.ceil(L / 2.0)))
        for t in range(k):
            dense.append(tuple(p0 + (p1 - p0) * t / k))
            sarc.append(acc + L * t / k)
        acc += L
    sarc = np.array(sarc)
    coreD = inset(dense, depth)
    rng_p = np.random.default_rng(seed + 77)
    for f in range(nf + 1):
        z = z0 + f * fl
        if wave:
            push = wave * (0.5 + 0.5 * np.sin(2 * math.pi * sarc / 18.0 + f * 0.6 + seed))
            edge = [tuple(np.array(q) + (np.array(q) - c) / (np.linalg.norm(np.array(q) - c) + 1e-6) * pp)
                    for q, pp in zip(dense, push)]
            core = coreD
        else:
            edge = out
        th = 0.55  # round 12: crisp white bands that hold at range; round 13 (obl_s pair): 0.7 with white balustrades read
        # the whole tower near white (122, 133, 146) where Google Earth's is blue glass between white bands (45, 68, 91)
        # round 13 (c_se pair): Google Earth's bands also rise and fall along the face, up to about half a metre
        dz = 0.3 * np.sin(2 * math.pi * sarc / 24.0 + f * 0.6 + seed + 1.3) if wave else np.zeros(len(edge))  # second pass: 0.5 m every 18 m read too regular against ext_315
        for i in range(len(edge)):
            j = (i + 1) % len(edge)
            zi, zj = z + dz[i], z + dz[j]
            g.poly("bourke_edge", [(*edge[i], zi - th), (*edge[j], zj - th), (*edge[j], zj), (*edge[i], zi)])
            if f < nf:
                g.poly("balustrade", [(*edge[i], zi), (*edge[j], zj), (*edge[j], zj + 1.05), (*edge[i], zi + 1.05)])
            g.poly("slab_grey", [(*edge[i], zi), (*edge[j], zj), (*core[j], z), (*core[i], z)][::-1])
            g.poly("slab_grey", [(*edge[i], zi - th), (*edge[j], zj - th), (*core[j], z - th), (*core[i], z - th)])
            # planter boxes behind the balustrade on some balconies (Google Earth ext_315: greenery on the bands)
            if wave and 0 < f < nf and rng_p.random() < 0.18:
                e0, e1 = np.array(edge[i]), np.array(edge[j])
                inn = (np.array(core[i]) - e0) * 0.25
                g.prism([tuple(e0 + inn * 0.2), tuple(e1 + inn * 0.2), tuple(e1 + inn), tuple(e0 + inn)], z, z + 1.3,
                        "tree_leaf", top="tree_leaf")
    g.cap(roof, out, z1)


def gantries(g, W, step=55.0, reach=450.0):
    """Overhead wiring gantries over the Southern Cross rail yards east of the stadium (Google Earth
    c_e, c_ne): every `step` metres along the yard, a portal over each group of electrified tracks,
    two square masts 8 m tall and a braced girder across at 7.4 m; a lone track gets a cantilever."""
    segs = []
    for t, p in W.values():
        if t.get("railway") != "rail" or t.get("layer", "0").startswith("-") or t.get("electrified") == "no":
            continue
        if t.get("bridge") or t.get("tunnel"):
            continue
        a = np.array(p, float)
        for i in range(len(a) - 1):
            if a[i, 0] > 60 and abs(a[i, 1]) < reach and a[i, 0] < reach:
                segs.append((a[i], a[i + 1]))
    if not segs:
        return
    P = np.vstack([s_[0] for s_ in segs])
    c = P.mean(0)
    d = np.linalg.svd(P - c)[2][0]
    n = np.array([-d[1], d[0]])
    for s0 in np.arange(-reach, reach, step):
        o = c + d * s0
        hits = []
        for a, b in segs:
            # where the cross line o + n * k meets segment a-b
            M = np.array([n, a - b]).T
            if abs(np.linalg.det(M)) < 1e-9:
                continue
            k, t_ = np.linalg.solve(M, a - o)
            if 0.0 <= t_ <= 1.0:
                hits.append(k)
        if not hits:
            continue
        hits.sort()
        groups = [[hits[0]]]
        for k in hits[1:]:
            if k - groups[-1][-1] > 14.0:
                groups.append([k])
            else:
                groups[-1].append(k)
        for gr in groups:
            k0, k1 = gr[0] - 2.4, gr[-1] + 2.4
            p0, p1 = o + n * k0, o + n * k1
            if np.linalg.norm(p0) < 150 or np.linalg.norm(p1) < 150:
                continue
            g.lift = float(min(land.z(*p0), land.z(*p1)))   # masts on the yard's own land
            if len(gr) == 1:
                strut(g, "steel_dark", np.r_[p0, 0.0], np.r_[p0, 7.6], 0.3)
                strut(g, "steel_dark", np.r_[p0, 7.0], np.r_[o + n * (gr[0] + 1.0), 7.0], 0.12)
                continue
            for q in (p0, p1):
                strut(g, "steel_dark", np.r_[q, 0.0], np.r_[q, 8.0], 0.35)
            L = float(np.linalg.norm(p1 - p0))
            m = max(2, int(L / 2.5))
            for zc in (7.0, 7.8):
                strut(g, "steel_dark", np.r_[p0, zc], np.r_[p1, zc], 0.14)
            for i in range(m):
                q0 = p0 + (p1 - p0) * i / m
                q1 = p0 + (p1 - p0) * (i + 1) / m
                strut(g, "steel_dark", np.r_[q0, 7.0 if i % 2 else 7.8], np.r_[q1, 7.8 if i % 2 else 7.0], 0.07)


def southern_cross(g, ring):
    """Southern Cross Station's roof (2006): a field of soft domes over the platforms, six long dunes
    running with the tracks with glazed valleys between, each dune rising into domes about 42 m apart
    with a vent cowl on every crown; the edges about 14 m up, the crowns about 24 m. Under it the
    sides are louvred glass from 7 m, open below (Google Earth sx_top, sx_nw, sx_sw)."""
    from shapely.geometry import Point, Polygon
    P = Polygon(ring)
    A, B, C = np.array([562.5, -275.5]), np.array([358.1, -352.2]), np.array([284.3, -155.4])
    u = (A - B) / np.linalg.norm(A - B)          # across the dunes
    v = (C - B) / np.linalg.norm(C - B)          # along the tracks
    LU, LV = float(np.linalg.norm(A - B)), float(np.linalg.norm(C - B))
    ND, NDOME = 6, 5

    def z_at(a, b):
        fu = (a / LU * ND) % 1.0
        fv = (b / LV * NDOME) % 1.0
        edge = min(a, LU - a, b, LV - b)
        rise = min(1.0, max(0.0, edge / 12.0))
        return 14.0 + rise * 10.0 * math.sin(math.pi * fu) ** 0.8 * (0.45 + 0.55 * math.sin(math.pi * fv) ** 2)

    step = 3.0
    na, nb = int(LU / step), int(LV / step)
    inside = Polygon(ring).buffer(2.0)
    for i in range(na):
        for j in range(nb):
            a0, a1, b0, b1 = i * step, (i + 1) * step, j * step, (j + 1) * step
            cpt = B + u * (a0 + a1) / 2 + v * (b0 + b1) / 2
            if not inside.contains(Point(*cpt)):
                continue
            fu = (((a0 + a1) / 2) / LU * ND) % 1.0
            mat = "sx_glass" if (fu < 0.045 or fu > 0.955) else "sx_roof"
            q = [(a0, b0), (a1, b0), (a1, b1), (a0, b1)]
            g.poly(mat, [(*(B + u * a + v * b), z_at(a, b)) for a, b in q])
    # vent cowls on every dome's crown: a curved hood 4 m wide opening down the dune
    for d in range(ND):
        for k in range(NDOME):
            a = (d + 0.5) * LU / ND
            b = (k + 0.5) * LV / NDOME
            c = B + u * a + v * b
            if not P.contains(Point(*c)):
                continue
            z = z_at(a, b)
            for m in range(4):
                t0, t1 = math.pi * m / 4, math.pi * (m + 1) / 4
                p0 = c + u * 2.0 * math.cos(t0)
                p1 = c + u * 2.0 * math.cos(t1)
                g.poly("white_band", [(*p0, z), (*p1, z), (*(p1 - v * 2.5), z + 2.0 * math.sin(t1)),
                                      (*(p0 - v * 2.5), z + 2.0 * math.sin(t0))])
            # the hood's dark mouth
            g.poly("roof_dark", [(*(c - v * 2.5 + u * 2.0 * math.cos(math.pi * m / 8)), z + 2.0 * math.sin(math.pi * m / 8) * 0.95)
                                 for m in range(9)])
    # the sides under the roof's edge: louvred glass from 7 m up, the concourse open below it
    rr = ccw(ring)
    for i in range(len(rr)):
        a_, b_ = np.array(rr[i]), np.array(rr[(i + 1) % len(rr)])
        def loc(pt):
            w = pt - B
            return z_at(min(max(float(np.dot(w, u)), 0.0), LU), min(max(float(np.dot(w, v)), 0.0), LV))
        g.poly("sx_louvre", [(*a_, 7.0), (*b_, 7.0), (*b_, loc(b_) - 0.3), (*a_, loc(a_) - 0.3)])
        g.poly("roof_grey", [(*a_, 6.4), (*b_, 6.4), (*b_, 7.0), (*a_, 7.0)])


def sawtooth(g, ring, z, pitch=6.0, h=1.8, cover=(0.6, 0.7)):
    """Rows of sawtooth rooflights over a roof's middle: each a white slope rising `h` over `pitch` to a glazed upright
    face, the rows along the roof's longer side; solar panels on every other slope."""
    rr = np.array(ring, float)
    c0 = rr.mean(0)
    ev, evec = np.linalg.eigh(np.cov((rr - c0).T))
    ax = evec[:, 1]
    cr = np.array([-ax[1], ax[0]])
    pa, pc = (rr - c0) @ ax, (rr - c0) @ cr
    poly = [tuple(q) for q in ring]
    for k, s0 in enumerate(np.arange(pc.min() * cover[0], pc.max() * cover[0] - pitch, pitch)):
        a0, a1 = pa.min() * cover[1], pa.max() * cover[1]
        p00, p10 = c0 + ax * a0 + cr * s0, c0 + ax * a1 + cr * s0
        p01, p11 = c0 + ax * a0 + cr * (s0 + pitch), c0 + ax * a1 + cr * (s0 + pitch)
        if not all(_inside(tuple(q), poly) for q in (p00, p10, p01, p11)):
            continue
        slope = "nab_roof" if k % 2 else "roof_white"
        g.poly(slope, [(*p00, z), (*p10, z), (*p11, z + h), (*p01, z + h)])
        g.poly("sx_glass", [(*p11, z), (*p01, z), (*p01, z + h), (*p11, z + h)])
        g.poly("roof_white", [(*p00, z), (*p01, z + h), (*p01, z)])
        g.poly("roof_white", [(*p10, z), (*p11, z), (*p11, z + h)])


def sawtooth_rows(g, ring, z, pitch, h, flip=False):
    """Big sawtooth roof over a whole (possibly L- or U-shaped) footprint: rows `pitch` apart stepping along its longer
    side, each ridge across the building (Google Earth c_sw: five or six gables down the long side), a white slope rising
    `h` to a glazed upright face, cut to the footprint 1 m in from its edge (shapely)."""
    from shapely.geometry import LineString, Polygon
    rr = np.array(ring, float)
    c0 = rr.mean(0)
    ev, evec = np.linalg.eigh(np.cov((rr - c0).T))
    cr = -evec[:, 1] if flip else evec[:, 1]
    ax = np.array([-cr[1], cr[0]])
    pa, pc = (rr - c0) @ ax, (rr - c0) @ cr
    P = Polygon([tuple(q) for q in ring]).buffer(-1.0)
    n = 0
    for s0 in np.arange(pc.min(), pc.max() - pitch + 0.01, pitch):
        segs = []
        for s_ in (s0 + 0.5, s0 + pitch - 0.5):
            L = LineString([tuple(c0 + ax * (pa.min() - 5) + cr * s_), tuple(c0 + ax * (pa.max() + 5) + cr * s_)])
            cut = L.intersection(P)
            parts_ = [cut] if cut.geom_type == "LineString" else list(getattr(cut, "geoms", []))
            segs.append([q for q in parts_ if q.geom_type == "LineString" and not q.is_empty and len(q.coords) >= 2])
        # keep the stretch both edges of the row share
        for la in segs[0]:
            a0, a1 = sorted(float((np.array(q) - c0) @ ax) for q in la.coords)
            for lb in segs[1]:
                b0, b1 = sorted(float((np.array(q) - c0) @ ax) for q in lb.coords)
                u0, u1 = max(a0, b0), min(a1, b1)
                if u1 - u0 < 4.0:
                    continue
                p00, p10 = c0 + ax * u0 + cr * s0, c0 + ax * u1 + cr * s0
                p01, p11 = c0 + ax * u0 + cr * (s0 + pitch), c0 + ax * u1 + cr * (s0 + pitch)
                g.poly("roof_white", [(*p00, z), (*p10, z), (*p11, z + h), (*p01, z + h)])
                g.poly("gable_glass", [(*p11, z), (*p01, z), (*p01, z + h), (*p11, z + h)])  # round 13: glazed (c_sw)
                # round 13 (c_sw pair): the gables' end walls, white (they were open, reading as grey triangles)
                g.poly("roof_white", [(*p00, z), (*p01, z), (*p01, z + h)])
                g.poly("roof_white", [(*p10, z), (*p11, z + h), (*p11, z)])
                g.poly("roof_white", [(*p00, z), (*p01, z + h), (*p01, z)])
                g.poly("roof_white", [(*p10, z), (*p11, z), (*p11, z + h)])
                n += 1
    return n


# 11459 (c_se's foreground, the office tower south-east of the ground): its roof furniture traced from Google Earth's
# straight-down view (ge_detail/b11459_top.png, 250 m range, heading 0; the massing's outline projects onto it within a
# metre). Coordinates are metres in the frame of its 65.9-72.4 m top part: origin (x, y), u along (ux, uy) (its long
# north-west side, running south-east), v at right angles toward the north-east.
B11459_FRAME = (240.934, -234.231, 0.575, -0.818, -31.509, -32.944)
# the dark solar arrays, (u0, u1, v0, v1) in 1 m cells; the plant enclosure, the dish's base and the white boxes
B11459_SOLAR = [(5, 6, 18, 23), (6, 7, 18, 25), (9, 10, 10, 27), (10, 12, 7, 30), (12, 13, 23, 30), (12, 13, 7, 20),
                (13, 14, 24, 30), (13, 14, 7, 19), (14, 15, 13, 19), (14, 15, 26, 30), (15, 17, 14, 19), (15, 18, 27, 30),
                (17, 18, 15, 19), (18, 19, 27, 28), (18, 19, 15, 20), (19, 20, 16, 20), (19, 20, 26, 29), (19, 20, 30, 31),
                (20, 21, 26, 31), (20, 21, 17, 21), (21, 22, 26, 32), (21, 22, 19, 21), (14, 25, 7, 12), (24, 25, 25, 33),
                (25, 26, 27, 33), (24, 27, 34, 40), (25, 27, 7, 10), (26, 27, 25, 33), (28, 30, 7, 24), (30, 31, 10, 16),
                (30, 31, 18, 24), (27, 32, 30, 32), (32, 33, 26, 32), (31, 32, 9, 18), (32, 34, 9, 25), (33, 34, 26, 31),
                (34, 35, 27, 31), (35, 36, 29, 31), (35, 36, 27, 28), (36, 37, 27, 31), (34, 40, 8, 25), (37, 40, 29, 32),
                (40, 41, 29, 31), (40, 41, 9, 25), (41, 44, 29, 32), (43, 44, 22, 26), (43, 44, 17, 21), (44, 45, 12, 26)]
B11459_PLANT = [(-0.8, 36.4), (1.6, 50.6), (19.9, 49.9), (19.0, 34.8)]
B11459_DISH = (16.4, 22.1)
B11459_DISHBASE = [(17.0, 16.6), (19.0, 23.4), (25.8, 21.3), (23.8, 14.6)]
B11459_BOXES = [(1.6, 16.1), (1.3, 21.9), (2.0, 29.0), (5.2, 6.8), (29.5, 27.9), (39.2, 26.8), (50.0, 13.2), (48.5, 3.9),
                (49.1, 16.7), (22.5, 5.1), (13.5, 33.6), (23.5, 37.4)]
# in the notch at the tower's east corner (the 65.9 m roof): a glazed slope against the tower, high on its north-west
# edge, and a red-brown terrace beside it
B11459_GLASS = [(28.0, 34.2), (29.1, 46.9), (41.5, 44.3), (41.1, 32.5)]
B11459_TERRACE = [(29.1, 48.0), (32.4, 55.8), (43.1, 52.5), (40.7, 44.9)]


def b11459(g, base, top, ring, parts, wall, glass):
    """11459, c_se's foreground (Round 12 self-check: our roof was a plain grey slab; Google Earth's c_se and its
    close-ups show a white roof with blocks of solar arrays, a satellite dish on a pole, a screened plant enclosure,
    white boxes, and a glazed slope with a terrace in the notch at the east corner). Walls: dark glass behind white
    fins, the top storey a white band (b11459.png)."""
    x0, y0, ux, uy, U0, V0 = B11459_FRAME
    ax, cr = np.array([ux, uy]), np.array([-uy, ux])
    o = np.array([x0, y0]) + ax * U0 + cr * V0

    def P(u, v):
        return tuple(o + ax * u + cr * v)

    hi = max(t_ for _, t_, _ in parts)
    if top < hi - 0.01:
        if top - base >= 3.0:
            banded(g, ring, base, top, 3.6, 0.9, 2.9, 0.0, wall, glass, top="roof_white", parapet=0.0)
        else:
            g.prism(ring, base, top, wall, top="roof_white")
        if abs(top - 65.9) < 0.2 and base > 10:
            gl = [P(*q) for q in B11459_GLASS]
            zl, zh = top + 0.6, hi - 1.0
            g.poly("sx_glass", [(*gl[0], zh), (*gl[1], zh), (*gl[2], zl), (*gl[3], zl)])
            g.poly("sx_glass", [(*gl[0], top), (*gl[0], zh), (*gl[3], zl), (*gl[3], top)])
            g.poly("sx_glass", [(*gl[1], top), (*gl[2], top), (*gl[2], zl), (*gl[1], zh)])
            g.poly("sx_glass", [(*gl[2], top), (*gl[3], top), (*gl[3], zl), (*gl[2], zl)])
            g.poly("nab_terra", [(*P(*q), top + 0.06) for q in B11459_TERRACE])
        return
    # the top storey: a white plant band (b11459.png), its roof white with the furniture on it
    g.prism(ring, base, top, "white_band", top="roof_white")
    z = top + 0.12
    # each block laid as separate panels about 1 x 1.7 m with white roof showing between them, as Google Earth's c_se
    # shows them close up
    for u0, u1, v0, v1 in B11459_SOLAR:
        # round 13 (PC check of round 12, c_se: "scattered dashes"): one dense block of cells a rect, the panel grid in
        # its texture (1 x 1.7 m cells, a white gap every two panels), as Google Earth's two-panel blocks
        q = [P(u0, v0), P(u1, v0), P(u1, v1), P(u0, v1)]
        g.poly("solar_cells", [(*q[0], z + 0.3), (*q[1], z + 0.3), (*q[2], z + 0.3), (*q[3], z + 0.3)],
               [(u0, v0), (u1, v0), (u1, v1), (u0, v1)])
    # the plant enclosure: a low pale screen round dark plant and fans (b11459.png)
    g.prism([P(*q) for q in B11459_PLANT], top, top + 2.4, "steel", top="roof_grey")
    for du, dv in ((4.5, 4.0), (4.5, 9.0), (10.5, 4.0), (10.5, 9.0), (15.5, 6.5)):
        c = np.array(P(B11459_PLANT[0][0] + du + 1.0, B11459_PLANT[0][1] + dv + 1.0))
        g.prism(cylinder_ring(c, 1.4, 12), top + 2.4, top + 3.0, "steel", top="roof_dark")
    g.prism([P(*q) for q in B11459_DISHBASE], top, top + 1.4, "roof_white", top="roof_white")
    for u, v in B11459_BOXES:
        g.prism([P(u - 1.2, v - 0.9), P(u + 1.2, v - 0.9), P(u + 1.2, v + 0.9), P(u - 1.2, v + 0.9)], top, top + 1.3,
                "roof_white", top="roof_white")
    # the dish: about 9 m across (its outline in the straight-down view), on a pole about 5 m tall; Google Earth's c_se
    # sees it obliquely: it faces north-north-east, raised about 32 degrees (b11459.png)
    dc = np.array(P(*B11459_DISH))
    g.prism(cylinder_ring(dc, 0.4, 8), top, top + 5.6, "steel", top="steel")
    el, az = math.radians(32), math.radians(20)
    n = np.array([math.cos(el) * math.sin(az), math.cos(el) * math.cos(az), math.sin(el)])
    e1 = np.array([math.cos(az), -math.sin(az), 0.0]); e2 = np.cross(n, e1)
    ctr = np.array([dc[0], dc[1], top + 6.4])
    rim = [ctr + 4.5 * (math.cos(a) * e1 + math.sin(a) * e2) for a in np.linspace(0, 2 * math.pi, 25)[:-1]]
    back = ctr - n * 1.0
    for i in range(len(rim)):
        a_, b_ = rim[i], rim[(i + 1) % len(rim)]
        g.poly("roof_white", [tuple(ctr + n * 0.05), tuple(a_), tuple(b_)][::-1])
        g.poly("roof_white", [tuple(ctr + n * 0.05), tuple(a_), tuple(b_)])
        g.poly("steel", [tuple(back), tuple(b_), tuple(a_)])


def near_buildings(g, W):
    """The buildings within about 250 m that were plain boxes (round 10 audit), each with its own look from Google Earth.
    - HOME Docklands, 685 La Trobe Street (2024): two towers north-west of the ground, 101 m and 28 floors (CTBUH;
      OpenStreetMap gives none, the 2023 city massing predates them), dark glass in a white frame grid.
    - The City of Melbourne's 2023 massing for the offices south of Bourke Street (10757: white-grey walls, dark ribbon
      glazing, dark grey roofs with white parapets, obl_s), the podium under Lacrosse north of the ground (16888) and the
      low building north-west (3046), each part from its own base to its own top."""
    for wid in ("1507403839", "1507403840"):
        # round 10 check: 1.4 m windows left the frame too thin and the towers read navy against Google Earth's
        # grey-white grid; the frame is 0.5 m and the glass a lighter blue-grey
        # round 12 self-check (c_nw): still read white with dark windows; Google Earth's is dark glass in a thin white grid
        g.lift = land.base(W[wid][1])   # 101 m above its own ground (CTBUH)
        # round 13 (PC check of round 12, ext_135/c_nw): a white grid over blue glass: a heavier frame, lighter glass
        banded(g, W[wid][1], 0.0, 101.0, 3.6, 0.5, 3.1, 0.0, "home_frame", "home_glass", top="roof_grey",
               parapet=1.2, win=(1.0, 1.6))
    g.lift = 0.0
    # Round 12 (PC check of round 11): the city's massing for the two foreground roofs of c_nw and c_sw, which Google
    # Earth shows in detail: 6153 (north-west, c_nw) blue glass under a white roof striped with solar panels; 9966 and
    # 9967 (south-west, c_sw) white roofs with rows of sawtooth glazed rooflights and solar panels.
    looks = {10757: ("near_wall", "dark_glass", "roof_grey"), 16888: ("navy_wall", "louvre_grey", "roof_grey"),
             3046: ("pale_panel", "dark_glass", "roof_grey"), 6153: ("pale_panel", "seven_glass", "stripe_roof"),
             9966: ("near_wall", "dark_glass", "sawtooth"), 9967: ("near_wall", "dark_glass", "sawtooth"),
             15419: ("near_wall", "dark_glass", "roof_grey"), 11459: ("near_wall", "dark_glass", "roof_white")}
    skip = [p for t, p in W.values() if t.get("_id") in S.LANDMARK_WAYS and len(p) > 3]
    for sid, parts in S.com_parts(set(looks), skip).items():
        wall, glass, roof = looks[sid]
        for base, top, ring in parts:
            # Victoria Point's forecourt deck (10757's 0-9.5 m part): Google Earth (obl_s) shows its top as the
            # red-orange paved plaza between the tower and the stadium, (179, 128, 118), with planted beds and trees
            deck = sid == 10757 and base < 0.5
            highest = top >= max(t_ for _, t_, _ in parts) - 0.01
            r_ = "plaza_red" if deck else (roof if highest else "roof_grey")
            if sid in (9966, 9967):
                # (OpenStreetMap's 46 m outline of these had hidden them all: surrounds.com_massing)
                # Round 12 self-check, points picked in Google Earth's c_sw (2026-11-23): the flat roof at the frame's foot,
                # white with blocks of dark solar arrays, reads 39.4 m at (-206, -243) and (-195, -252): the top of the
                # massing's 32.4-39.4 m part. The glazed gables stand on it over the 39.4-43.4 m part (a glazed face picked
                # at 41.4 m at (-195, -244)), five or so across, their glass toward the west. 9967 under the camera is the
                # same white roof with solar arrays.
                hi = top >= max(t_ for _, t_, _ in parts) - 0.01
                if base < 0.5:
                    banded(g, ring, base, top, 3.6, 0.9, 2.9, 0.0, wall, glass, top="roof_white", parapet=0.0)
                elif sid == 9966 and hi:
                    rows = sawtooth_rows(g, ring, base, 5.6, top - base, flip=True)  # round 13b: 5 gables as Google Earth c_sw (pitch 9.0 gave 3); glass toward the west
                    assert rows >= 3, (sid, rows)
                else:
                    g.prism(ring, base, top, "near_wall", top="roof_white")
                    if not hi:
                        rr = np.array(ring); c0 = rr.mean(0)
                        for q in rr:
                            for f_ in (0.45, 0.75):
                                cc = c0 + (q - c0) * f_
                                if _inside(tuple(cc), [tuple(x) for x in ring]):
                                    g.poly("solar_cells", [(cc[0] - 4.0, cc[1] - 2.5, top + 0.08), (cc[0] + 4.0, cc[1] - 2.5, top + 0.08),
                                                     (cc[0] + 4.0, cc[1] + 2.5, top + 0.08), (cc[0] - 4.0, cc[1] + 2.5, top + 0.08)])
                continue
            if sid == 11459:
                b11459(g, base, top, ring, parts, wall, glass)
                continue
            if sid == 15419:
                # Round 12 self-check (ext_000: this office is the foreground right under the camera, not 10757): its
                # massing's upper parts are a big plant room and a lift overrun, plain pale cladding; white
                # air-handling boxes stand round them on the roof (Google Earth ext_000)
                if base > 0.5:
                    # round 13 (PC check of round 12, ext_000): ribbed light grey-blue metal with a louvre band, and
                    # rooftop units on its roof
                    g.prism(ring, base, top, "ribbed", top="roof_grey")
                    rr2 = np.array(ring); c2 = rr2.mean(0); e2 = rr2.max(0) - rr2.min(0)
                    for dx, dy in ((-0.25, -0.2), (0.22, 0.18), (0.0, -0.25), (-0.2, 0.22)):
                        cc = c2 + np.array([dx * e2[0], dy * e2[1]])
                        if _inside(tuple(cc), [tuple(x) for x in ring]) and min(e2) > 6.0:
                            g.prism([(cc[0] - 1.5, cc[1] - 1.1), (cc[0] + 1.5, cc[1] - 1.1), (cc[0] + 1.5, cc[1] + 1.1),
                                     (cc[0] - 1.5, cc[1] + 1.1)], top, top + 1.6, "steel", top="roof_grey")
                    continue
                banded(g, ring, base, top, 3.6, 0.9, 2.9, 0.0, wall, glass, top="roof_grey", parapet=0.0)
                plant = [r2 for b2, _, r2 in parts if b2 > 0.5]
                rr = np.array(ring); c0 = rr.mean(0)
                for f_ in (0.62, 0.78):
                    for q in rr[::max(1, len(rr) // 10)]:
                        cc = c0 + (q - c0) * f_
                        if _inside(tuple(cc), [tuple(x) for x in ring]) and not any(_inside(tuple(cc), [tuple(x) for x in r2]) for r2 in plant):
                            g.prism([(cc[0] - 2.2, cc[1] - 1.6), (cc[0] + 2.2, cc[1] - 1.6), (cc[0] + 2.2, cc[1] + 1.6),
                                     (cc[0] - 2.2, cc[1] + 1.6)], top, top + 2.4, "roof_white", top="roof_white")
                continue
            if r_ == "sawtooth":
                r_ = "roof_white"
                sawtooth(g, ring, top)
            if sid == 16888 and top - base >= 3.0:
                # round 12 (Google Earth c_ne, points picked at 50-63 E, 153 N): a dark navy clad box with a grey louvre
                # band under its parapet, not a pale office with ribbon windows; a light blue strip on its roof
                h_ = top - base
                banded(g, ring, base, top, h_, h_ - 2.6, h_ - 0.4, 0.0, wall, glass, top=r_, parapet=0.0)
                # round 13 (PC check of round 12: the strip and the glazed pavilion were missing): picked in Google
                # Earth's c_ne (2026-11-24): a pool along the box's north-east roof edge, its ends at (58.8, 152.1)
                # and (54.6, 156.1), 20.4 m (model); behind it to the south-west a dark glazed pavilion about 20 by
                # 7 m, 4 m tall, with a grey roof
                pc_ = np.array([56.5, 154.3])
                if _inside(tuple(pc_), [tuple(q) for q in ring]) and abs(top - 20.4) < 4.0:
                    ua = np.array([-0.72, 0.69]); ua /= np.linalg.norm(ua); ub = np.array([ua[1], -ua[0]])
                    if ub @ np.array([-1.0, -1.0]) < 0:
                        ub = -ub   # toward the south-west
                    def box(c, a, b):
                        return [tuple(c - ua * a - ub * b), tuple(c + ua * a - ub * b), tuple(c + ua * a + ub * b),
                                tuple(c - ua * a + ub * b)]
                    g.prism(box(pc_ + ub * 0.5, 8.5, 1.3), top, top + 0.5, "pool_blue", top="pool_blue")
                    g.prism(box(pc_ + ub * 6.5, 10.0, 3.5), top, top + 4.0, "podium_glass", top="roof_grey")
            elif top - base >= 3.0:
                banded(g, ring, base, top, 3.6, 0.9, 2.9, 0.0, wall, glass, top=r_, parapet=0.0)
            else:
                g.prism(ring, base, top, wall, top=r_)
            if deck:
                # round 19 (AIA 2025 photos pro/f3103 and f3104, Esri 2025): along Stadium Square's front the paving is
                # pale concrete for about 9 m out; the red starts beyond it. The red deck is capped pale there.
                from shapely.geometry import Polygon as _Pd, LineString as _Ld
                band = _Pd(ring).buffer(0).intersection(_Ld(POD_OUT).buffer(9.0))
                for gm in getattr(band, "geoms", [band]):
                    if gm.geom_type == "Polygon" and gm.area > 1.0:
                        g.cap("plaza_pave", ccw(list(gm.exterior.coords)[:-1]), top + 0.02)
            # roof plant on the offices (Google Earth ext_000: white plant boxes and ducts on light grey roofs)
            if not deck and top > 20.0 and len(ring) >= 4 and sid in (10757, 16888, 3046):
                rr = np.array(ring); c0 = rr.mean(0); ext = rr.max(0) - rr.min(0)
                if min(ext) > 10.0:
                    # round 12 (PC check of round 11, ext_000): Google Earth's roofs carry a big plant room and several
                    # white air-handling boxes; round 11's three small steel boxes read blue and too few
                    rr_ = [tuple(q) for q in ring]
                    pr = min(14.0, 0.3 * min(ext))
                    if _inside(tuple(c0), rr_):
                        g.prism([(c0[0] - pr, c0[1] - pr * 0.7), (c0[0] + pr, c0[1] - pr * 0.7), (c0[0] + pr, c0[1] + pr * 0.7),
                                 (c0[0] - pr, c0[1] + pr * 0.7)], top, top + 2.6, "roof_grey", top="roof_grey")  # round 13: low grey (L4)
                    for dx, dy, w_, d_ in ((-0.32, -0.25, 5.0, 3.5), (0.3, 0.22, 4.0, 4.0), (-0.05, 0.33, 6.0, 2.5),
                                           (0.3, -0.3, 3.5, 3.5), (-0.33, 0.2, 4.5, 3.0)):
                        cc = c0 + np.array([dx * ext[0], dy * ext[1]])
                        if _inside(tuple(cc), rr_):
                            g.prism([(cc[0] - w_ / 2, cc[1] - d_ / 2), (cc[0] + w_ / 2, cc[1] - d_ / 2),
                                     (cc[0] + w_ / 2, cc[1] + d_ / 2), (cc[0] - w_ / 2, cc[1] + d_ / 2)], top, top + 1.5,
                                    "roof_grey", top="roof_grey")
            if deck:
                # round 14 (the person: "not sure what this is, fix it"; Google Earth deck_top/deck_a, 27 Nov): the plaza
                # is red and grey paving round five low planted beds of shrubs; only the square bed by the stadium's
                # concourse (about 12, -170) holds a clump of trees. Rounds 11-12 had added a tree in a round planter
                # every 7.5 m across the whole plaza, which Google Earth does not show.
                rng_ = np.random.default_rng(31)
                for gid in ("1507400706", "1507400707", "1507400708", "1507400709", "1507400710", "1507400711"):
                    bed = [tuple(q) for q in W[gid][1]]
                    if bed[0] == bed[-1]:
                        bed = bed[:-1]
                    g.prism(bed, top, top + 0.45, "near_wall", top="roof_garden")
                    rb = np.array(bed); c = rb.mean(0)
                    trees_bed = np.hypot(c[0] - 12.0, c[1] + 170.0) < 12.0
                    step = 4.5 if trees_bed else 2.4
                    for x_ in np.arange(rb[:, 0].min() + 1.0, rb[:, 0].max(), step):
                        for y_ in np.arange(rb[:, 1].min() + 1.0, rb[:, 1].max(), step):
                            q = (x_ + rng_.uniform(-0.8, 0.8), y_ + rng_.uniform(-0.8, 0.8))
                            if not _inside(q, bed) or not _inside(q, [tuple(p_) for p_ in inset(bed, 0.8)]):
                                continue
                            if trees_bed:
                                tree(g, q, top + 0.45, rng_.uniform(7.0, 10.0), rng_.uniform(2.4, 3.4))
                            else:   # shrubs: low rounded clumps
                                _lobe(g, q, top + 0.45 + 0.5, rng_.uniform(0.9, 1.5), rng_.uniform(0.5, 0.9), n=6)


def _lobe(g, c, zc, r, rz, n=7, soft=None):
    """One rounded clump of leaves: a low-poly ellipsoid, `r` across and `rz` up from its middle, flattened below."""
    lats = (-0.75, -0.25, 0.3, 0.8)
    rings = [[(c[0] + r * math.cos(la) * math.cos(2 * math.pi * k / n + la), c[1] + r * math.cos(la) * math.sin(2 * math.pi * k / n + la),
               zc + rz * math.sin(la) * (0.7 if la < 0 else 1.0)) for k in range(n)] for la in lats]
    bot, top = (c[0], c[1], zc - rz * 0.62), (c[0], c[1], zc + rz)
    soft = soft or (c[0], c[1], zc)
    for k in range(n):
        k1 = (k + 1) % n
        g.poly("tree_leaf", [bot, rings[0][k1], rings[0][k]], soft=soft)
        for j in range(len(rings) - 1):
            g.poly("tree_leaf", [rings[j][k], rings[j][k1], rings[j + 1][k1], rings[j + 1][k]], soft=soft)
        g.poly("tree_leaf", [rings[-1][k], rings[-1][k1], top], soft=soft)


def tree(g, c, z, h, r):
    """A street or plaza tree: a dark trunk under a broad rounded crown of two or three leafy clumps (round 14, the
    person: the old eight-sided double cones read as "cone lollipops"; Google Earth's plane trees and gums are
    rounded and uneven)."""
    g.prism(cylinder_ring(c, 0.22, 6), z, z + h * 0.5, "timber", top=None)
    rng = np.random.default_rng(int(abs(c[0] * 7919 + c[1] * 104729)) % (2 ** 31))
    zc = z + h * 0.66
    mid = (c[0], c[1], zc)     # round 16: the clumps shade as one crown
    _lobe(g, c, zc, r, h * 0.3, soft=mid)
    for _ in range(2):
        a = rng.uniform(0, 2 * math.pi); d = r * rng.uniform(0.35, 0.6)
        _lobe(g, (c[0] + d * math.cos(a), c[1] + d * math.sin(a)), zc + h * rng.uniform(-0.06, 0.1), r * rng.uniform(0.55, 0.75), h * 0.22,
              soft=mid)


def street_wall_tex(name, px=24):
    """The concrete wall along Wurundjeri Way: pale grey precast panels 2.4 m wide under a coping, dirt at the foot.
    Round 16 (the person, 28 Nov: "remove the graffiti and random posters, its ai slop"): nothing painted on it.
    Round 17b (PC check: the material was still called "graffiti"): renamed street_wall."""
    W, H = 48 * px, 4 * px
    rng = np.random.default_rng(48)
    base = np.zeros((H, W, 3), float) + (196, 194, 186) + rng.normal(0, 3.5, (H, W, 3))
    x = (np.arange(W) + 0.5) / px
    base[:, (x % 2.4) < 0.03] *= 0.82                     # precast panel joints
    base[:, (x % 2.4) > 2.37] *= 0.94                     # a faint lip at each joint
    base[: int(0.25 * px)] *= 0.93                        # the coping's shadow line
    base[int(H * 0.9):] *= 0.9                            # dirt at the foot
    base += np.asarray(Image.fromarray((rng.random((8, 96)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC),
                       float)[..., None] / 255 * 10 - 5   # soft weathering
    _save(name, base)


def ivy(name, px=24):
    """Ivy over the wall's NAB end (Google Earth c_e): dark and mid greens in leaf clumps. 6 m by 4 m a tile."""
    from PIL import ImageFilter
    W, H = 6 * px, 4 * px
    rng = np.random.default_rng(6)
    img = np.zeros((H, W, 3), float) + (62, 84, 48)
    yy, xx = np.mgrid[0:H, 0:W]
    for _ in range(900):
        cx, cy, r = rng.uniform(0, W), rng.uniform(0, H), rng.uniform(0.05, 0.18) * px
        m = (xx - cx) ** 2 + (yy - cy) ** 2 < r * r
        img[m] = [(48, 70, 38), (78, 104, 56), (96, 120, 66), (40, 58, 34)][rng.integers(4)]
    _save(name, np.asarray(Image.fromarray(img.astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.5)), float))


def road(name, lanes, px=24, shoulder=0.8, lane=3.3, tile=12.0):
    """A carriageway's surface, across its width and 12 m along: dark asphalt with solid edge lines and dashed lane
    lines (3 m line, 9 m gap), as Google Earth shows Wurundjeri Way (round 11 PC: ours read pale grey)."""
    Wm = lanes * lane + 2 * shoulder
    W, H = int(Wm * px), int(tile * px)
    rng = np.random.default_rng(lanes)
    img = np.zeros((H, W, 3), float) + (70, 73, 75) + rng.normal(0, 4.0, (H, W, 3))
    x = (np.arange(W) + 0.5) / px
    y = (np.arange(H) + 0.5) / px
    line = (206, 206, 200)
    for e in (shoulder, Wm - shoulder):
        img[:, np.abs(x - e) < 0.08] = line
    for k in range(1, lanes):
        e = shoulder + k * lane
        m = np.abs(x - e) < 0.06
        img[np.ix_(y < 3.0, m)] = line
    # wheel tracks a shade darker down each lane
    for k in range(lanes):
        for f in (0.28, 0.72):
            img[:, np.abs(x - (shoulder + (k + f) * lane)) < 0.35] *= 0.94
    _save(name, img)
    TILE[name] = (Wm, tile)


def road_strips(g, W):
    """Wurundjeri Way's carriageways beside the stadium and the NAB as their own surface over the map (the map is
    1 m a pixel and cannot carry lane lines): each OpenStreetMap way, as wide as its lanes, 4 cm over the ground."""
    for wid in ("580628688", "580628689", "580628690", "580628691", "787871246", "790397545"):
        t, p = W[wid]
        lanes = int(t.get("lanes", "3"))
        mat = "road%d" % lanes
        if mat not in TILE:
            road(mat, lanes)
        Wm = TILE[mat][0]
        pts = np.array(p, float)
        # round 12 (real land): cut into pieces of 5 m at most, each corner 4 cm over the land (land.py)
        fine = [pts[0]]
        for a, b in zip(pts[:-1], pts[1:]):
            k = max(1, int(math.ceil(np.linalg.norm(b - a) / 5.0)))
            fine += [a + (b - a) * (i / k) for i in range(1, k + 1)]
        pts = np.array(fine)
        v = 0.0
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            L = float(np.linalg.norm(b - a))
            if L < 0.1:
                continue
            tdir = (b - a) / L
            n = np.array([-tdir[1], tdir[0]]) * Wm / 2
            za, zb = float(land.z(*a)) + 0.04, float(land.z(*b)) + 0.04
            g.poly(mat, [(*(a - n), za), (*(a + n), za), (*(b + n), zb), (*(b - n), zb)][::-1],
                   [(0.0, v), (Wm, v), (Wm, v + L), (0.0, v + L)][::-1])
            v += L


def esplanade_textures(px=24, tile=12.0):
    """Harbour Esplanade's surfaces (the Harbour Esplanade photos, Wikimedia Commons "Harbour Esplanade, Docklands.jpg",
    reference only): a carriageway of one lane with a parking lane at the kerb, bays ticked every 6 m (across, from
    the kerb: 0.4 m gutter, 2.3 m parking, solid line, 3.3 m lane, 0.6 m to the tram reserve); the tram reserve, a
    pair of grooved rails set in grey road (4.2 m across, one track); bluestone kerb; grey asphalt footpath."""
    rng = np.random.default_rng(71)
    Wm = 6.6
    W_, H = int(Wm * px), int(tile * px)
    img = np.zeros((H, W_, 3), float) + (70, 73, 75) + rng.normal(0, 4.0, (H, W_, 3))
    x = (np.arange(W_) + 0.5) / px
    y = (np.arange(H) + 0.5) / px
    line = (206, 206, 200)
    img[:, x < 0.4] = (92, 94, 95)                                   # the concrete gutter
    img[:, np.abs(x - 2.7) < 0.06] = line
    for y0 in (0.0, 6.0):                                            # bay ticks
        img[np.ix_(np.abs(y - y0 - 0.05) < 0.06, (x > 2.2) & (x < 2.75))] = line
    img[:, np.abs(x - 6.0) < 0.06] = line
    for f in (0.28, 0.72):
        img[:, np.abs(x - (2.7 + f * 3.3)) < 0.35] *= 0.94
    _save("esp_road", img)
    TILE["esp_road"] = (Wm, tile)
    Wt = 4.2
    W_ = int(Wt * px)
    x = (np.arange(W_) + 0.5) / px
    img = np.zeros((H, W_, 3), float) + (96, 97, 97) + rng.normal(0, 4.0, (H, W_, 3))
    for r in (Wt / 2 - 0.7175, Wt / 2 + 0.7175):
        img[:, np.abs(x - r) < 0.05] = (150, 148, 144)               # the railhead, worn bright
        img[:, np.abs(x - r - 0.06) < 0.025] = (40, 40, 40)          # its groove
    _save("tramway", img)
    TILE["tramway"] = (Wt, tile)
    flat("kerb_stone", (88, 88, 92), noise=6.0)                      # Melbourne bluestone
    TILE["kerb_stone"] = (4.0, 4.0)
    flat("footpath", (118, 118, 116), noise=5.0)
    TILE["footpath"] = (4.0, 4.0)
    flat("tram_pole", (44, 46, 50), noise=2.0)                       # the photos' poles: dark charcoal steel
    TILE["tram_pole"] = (4.0, 4.0)


def _strip(g, mat, pts, x0, x1, z, step=5.0):
    """A strip over the land along polyline `pts`, from `x0` to `x1` metres right of it (UV across 0 at x0), `z` over
    the land, cut every `step` m so it follows the land (land.py)."""
    pts = np.array(pts, float)
    fine = [pts[0]]
    for a, b in zip(pts[:-1], pts[1:]):
        k = max(1, int(math.ceil(np.linalg.norm(b - a) / step)))
        fine += [a + (b - a) * (i / k) for i in range(1, k + 1)]
    fine = np.array(fine)
    nrm = []
    for i in range(len(fine)):
        d = fine[min(i + 1, len(fine) - 1)] - fine[max(i - 1, 0)]
        d = d / max(np.linalg.norm(d), 1e-6)
        nrm.append(np.array([d[1], -d[0]]))                              # right of the way
    v = 0.0
    for i in range(len(fine) - 1):
        a, b = fine[i], fine[i + 1]
        L = float(np.linalg.norm(b - a))
        if L < 0.05:
            continue
        qa0, qa1, qb0, qb1 = a + nrm[i] * x0, a + nrm[i] * x1, b + nrm[i + 1] * x0, b + nrm[i + 1] * x1
        zs = [float(land.z(*q)) + z for q in (qa0, qa1, qb1, qb0)]
        q = [(*qa0, zs[0]), (*qa1, zs[1]), (*qb1, zs[2]), (*qb0, zs[3])]
        uv = [(0.0, v), (abs(x1 - x0), v), (abs(x1 - x0), v + L), (0.0, v + L)]
        nz = np.cross(np.subtract(q[1], q[0]), np.subtract(q[2], q[0]))[2]
        if nz < 0:
            q, uv = q[::-1], uv[::-1]
        g.poly(mat, q, uv)
        v += L


def _clip_y(pts, y0, y1):
    from shapely.geometry import LineString as _LS, box as _box
    c = _LS([tuple(q) for q in pts]).intersection(_box(-2000, y0, 2000, y1))
    if c.is_empty:
        return []
    return [list(c.coords)] if c.geom_type == "LineString" else [list(p.coords) for p in c.geoms]


def _chaikin(P, n=3):
    """Polyline `P` with its corners rounded off (Chaikin's cutting, `n` times; the ends kept)."""
    P = np.array(P, float)
    for _ in range(n):
        if len(P) < 3:
            return P
        Q = [P[0]]
        for a, b in zip(P[:-1], P[1:]):
            Q += [0.75 * a + 0.25 * b, 0.25 * a + 0.75 * b]
        Q.append(P[-1])
        P = np.array(Q)
    return P


def tram_overhead(g, trams, y0, y1, step=32.0):
    """Round 17c (PC check: no tram poles or wires): the tram reserve's overhead, from the Harbour Esplanade photos
    (Wikimedia Commons "Harbour Esplanade, Docklands.jpg" and "2061 at Central Pier, Harbour Esp.jpg", reference
    only): dark charcoal steel centre poles between the two tracks about every 32 m, each with a bracket arm out over each
    track holding its contact wire at 5.8 m, and at the top (about 10 m) a street-light arm out over each
    carriageway with a flat lamp head."""
    from shapely.geometry import LineString as _LS
    a_, b_ = _LS([tuple(q) for q in trams[0]]), _LS([tuple(q) for q in trams[1]])
    L = a_.length
    poles = []
    s = 4.0
    while s < L:
        p = np.array(a_.interpolate(s).coords[0])
        q = np.array(b_.interpolate(b_.project(a_.interpolate(s))).coords[0])
        if y0 <= p[1] <= y1 and np.linalg.norm(q - p) < 8.0:
            poles.append(((p + q) / 2, p, q))
        s += step
    g.lift = 0.0
    for c, p, q in poles:
        z = float(land.z(*c))
        g.prism(cylinder_ring(tuple(c), 0.13, 8), z - 0.3, z + 10.0, "tram_pole", top="tram_pole")
        across = (q - p) / np.linalg.norm(q - p)
        for side in (-1.0, 1.0):
            t = c + across * side * np.linalg.norm(q - p) / 2         # over the track
            strut(g, "tram_pole", (*c, z + 6.1), (*t, z + 6.1), 0.08)
            lamp = c + across * side * 5.5                            # over the carriageway
            strut(g, "tram_pole", (*c, z + 9.9), (*lamp, z + 9.6), 0.1)
            sd = np.array([-across[1], across[0]]) * 0.25
            head = [tuple(lamp - across * side * 0.7 - sd), tuple(lamp - across * side * 0.7 + sd),
                    tuple(lamp + sd), tuple(lamp - sd)]
            g.prism(ccw(head), z + 9.45, z + 9.6, "lamp_head", top="tram_pole", bottom="lamp_head")
    # the contact wire over each track, 5.8 m up, a 3 cm strip seen from below and the side
    for t in trams:
        for part in _clip_y(t, y0, y1):
            P = np.array(part, float)
            for a, b in zip(P[:-1], P[1:]):
                d = b - a
                Ld = float(np.linalg.norm(d))
                if Ld < 0.05:
                    continue
                n = np.array([-d[1], d[0]]) / Ld * 0.015
                za, zb = float(land.z(*a)) + 5.8, float(land.z(*b)) + 5.8
                g.poly("tram_pole", [(*(a - n), za), (*(b - n), zb), (*(b + n), zb), (*(a + n), za)])
                g.poly("tram_pole", [(*a, za - 0.015), (*b, zb - 0.015), (*b, zb + 0.015), (*a, za + 0.015)])


def wurundjeri_median(g, W, step=2.0):
    """Round 17d (PC check of 17c: a blurred olive smear between Wurundjeri Way's carriageways, the satellite map
    showing through): the median as the Esri aerial shows it, pale concrete from the northbound carriageway's right
    edge (580628691, 580628688, 790397545) to the southbound's (787871246, 580628689, 580628690), 0.12 m over the land,
    where the two run within 30 m of each other."""
    from shapely.geometry import LineString as _LS, Point as _Pt
    nb = [(np.array(W[w][1], float), int(W[w][0].get("lanes", "3"))) for w in ("580628691", "580628688", "790397545")]
    sb = [(_LS([tuple(q) for q in W[w][1]]), int(W[w][0].get("lanes", "3"))) for w in ("787871246", "580628689", "580628690")]
    g.lift = 0.0
    for P, lanes in nb:
        line = _LS([tuple(q) for q in P])
        L = line.length
        prev = None
        s_ = 0.0
        while s_ <= L:
            p = np.array(line.interpolate(s_).coords[0])
            p2 = np.array(line.interpolate(min(s_ + 0.5, L)).coords[0]) - np.array(line.interpolate(max(s_ - 0.5, 0.0)).coords[0])
            d = p2 / np.linalg.norm(p2)
            right = np.array([d[1], -d[0]])
            a = p + right * (lanes * 1.65 + 0.8)
            best = min(sb, key=lambda t: t[0].distance(_Pt(*p)))
            q = np.array(best[0].interpolate(best[0].project(_Pt(*p))).coords[0])
            D = float(np.linalg.norm(q - p))
            toward = (p - q) / max(D, 1e-6)
            b = q + toward * (best[1] * 1.65 + 0.8)
            ok = D < 30.0 and float(np.dot(b - a, right)) > 0.2
            cur = (a, b) if ok else None
            if cur is not None and prev is not None:
                (a0, b0), (a1, b1) = prev, cur
                q4 = [(*a0, float(land.z(*a0)) + 0.12), (*b0, float(land.z(*b0)) + 0.12),
                      (*b1, float(land.z(*b1)) + 0.12), (*a1, float(land.z(*a1)) + 0.12)]
                if np.cross(np.subtract(q4[1], q4[0]), np.subtract(q4[2], q4[0]))[2] < 0:
                    q4 = q4[::-1]
                g.poly("concrete_deck", q4)
            prev = cur
            s_ += step


def harbour_esplanade(g, W, y0=-300.0, y1=170.0):
    """Round 17c (PC check of 17b: the pines stood on plain beige, with no road, kerbs or tram tracks): Harbour
    Esplanade beside the stadium as the photos show it, laid on OpenStreetMap's ways. Two one-way carriageways
    (135951295 northbound on the stadium side, 569460355 southbound on the harbour side, one lane each with
    parking at the kerb) either side of the route 70/75 tram reserve (46228158 and 56723838, one track each), a
    bluestone kerb 0.15 m high on the outer edge of each, then a 4 m asphalt footpath where the Norfolk pines stand."""
    st = RNG.bit_generator.state      # the new textures leave the shared noise as it was for the rest
    esplanade_textures()
    RNG.bit_generator.state = st
    g.lift = 0.0
    # round 17c PC check: the edge lines kinked at OpenStreetMap's corners; each way is rounded first (Chaikin)
    trams = [_chaikin(np.array(W[w][1], float)) for w in ("46228158", "56723838")]
    from shapely.geometry import LineString as _LS, Point as _Pt
    tl = _LS([tuple(q) for q in trams[0]])
    for k, t in enumerate(trams):
        for part in _clip_y(t, y0 - 10, y1):
            _strip(g, "tramway", part, -2.1, 2.1, 0.06 + 0.005 * k)
    tram_overhead(g, trams, y0, y1)
    for wid in ("135951295", "569460355"):
        for part in _clip_y(_chaikin(np.array(W[wid][1], float)), y0, y1):
            P = np.array(part, float)
            if len(P) < 2:
                continue
            m = (P[0] + P[1]) / 2
            d = (P[1] - P[0]) / np.linalg.norm(P[1] - P[0])
            right = np.array([d[1], -d[0]])
            # the kerb is on the side away from the tracks
            s = 1.0 if tl.distance(_Pt(*(m + right * 3))) > tl.distance(_Pt(*(m - right * 3))) else -1.0
            # the texture runs from the kerb (u 0) to the reserve (u 6.6)
            # OpenStreetMap's line runs 1.1 m inside the carriageway's middle: from it the nearer track is 3.8 m
            # off (measured across at y -200 to 100), its reserve 2.1 m each side of the track
            o = 1.1
            _strip(g, "esp_road", part, (3.3 + o) * s, (-3.3 + o) * s, 0.04)
            _strip(g, "kerb_stone", part, (3.3 + o) * s, (3.6 + o) * s, 0.19)
            fine = np.array(part, float)
            _strip(g, "footpath", part, (3.6 + o) * s, (7.6 + o) * s, 0.19)
            # the kerb's face to the road, every segment
            for a, b in zip(fine[:-1], fine[1:]):
                L = float(np.linalg.norm(b - a))
                if L < 0.05:
                    continue
                n = np.array([(b - a)[1], -(b - a)[0]]) / L * (3.3 + o) * s
                qa, qb = a + n, b + n
                za, zb = float(land.z(*qa)), float(land.z(*qb))
                q = [(*qa, za - 0.05), (*qb, zb - 0.05), (*qb, zb + 0.19), (*qa, za + 0.19)]
                nn = np.cross(np.subtract(q[1], q[0]), np.subtract(q[2], q[0]))
                if float(np.dot(nn[:2], -n)) < 0:                     # facing the road
                    q = q[::-1]
                g.poly("kerb_stone", q)


def _yard_tracks(W, reach=450.0):
    """The Southern Cross yard's surface tracks east of the ground (OpenStreetMap railway=rail, not bridges or tunnels)."""
    out = []
    for t, p in W.values():
        if t.get("railway") != "rail" or t.get("layer", "0").startswith("-") or t.get("bridge") or t.get("tunnel"):
            continue
        a = np.array(p, float)
        if len(a) > 1 and (a[:, 0] > 60).any() and (np.abs(a[:, 1]) < reach).any() and (a[:, 0] < reach).any():
            out.append(a)
    return out


def track_strips(g, W):
    """Round 13 (PC check of round 12, obl_w/obl_s/c_ne/top: the yard read as blurry brown stripes): each track of the
    yard as its own 3.6 m strip of ballast, sleepers and rails over the map, cut every 5 m and 5 cm over the land."""
    for pts in _yard_tracks(W):
        # round 18c (review: bent, sawtoothed strips): round the map's kinks (two Chaikin passes, ends kept), cut every
        # 5 m, and join the quads on mitred corners so the strip runs on unbroken
        sm = np.array(pts, float)
        for _ in range(2):
            if len(sm) < 3:
                break
            q_ = [sm[0]]
            for a_, b_ in zip(sm[:-1], sm[1:]):
                q_ += [a_ * 0.75 + b_ * 0.25, a_ * 0.25 + b_ * 0.75]
            q_.append(sm[-1])
            sm = np.array(q_)
        fine = [sm[0]]
        for a, b in zip(sm[:-1], sm[1:]):
            k = max(1, int(math.ceil(np.linalg.norm(b - a) / 5.0)))
            fine += [a + (b - a) * (i / k) for i in range(1, k + 1)]
        fine = [f for i, f in enumerate(fine) if i == 0 or np.linalg.norm(f - fine[i - 1]) > 0.1]
        if len(fine) < 2:
            continue
        # the land's highest point near each cut (at it, half way to its neighbours, and 1.8 m to each side), so the
        # strip never dips under the ground model's bumps (they showed through as wavy edges)
        zs = []
        for i, f in enumerate(fine):
            nb = [f] + [(f + fine[j]) / 2 for j in (i - 1, i + 1) if 0 <= j < len(fine)]
            d_ = fine[min(i + 1, len(fine) - 1)] - fine[max(i - 1, 0)]
            side = np.array([-d_[1], d_[0]]) / (np.linalg.norm(d_) or 1.0) * 1.8
            nb += [f + side, f - side]
            zs.append(max(float(land.z(*q)) for q in nb) + 0.06)
        nrm = []
        for i in range(len(fine)):
            ds = []
            if i > 0:
                ds.append((fine[i] - fine[i - 1]) / np.linalg.norm(fine[i] - fine[i - 1]))
            if i < len(fine) - 1:
                ds.append((fine[i + 1] - fine[i]) / np.linalg.norm(fine[i + 1] - fine[i]))
            d_ = sum(ds); d_ = d_ / (np.linalg.norm(d_) or 1.0)
            nv = np.array([-d_[1], d_[0]])
            cosh = max(0.5, float(np.dot(nv, np.array([-ds[0][1], ds[0][0]]))))
            nrm.append(nv * 1.8 / cosh)
        v = 0.0
        for i in range(len(fine) - 1):
            a, b = fine[i], fine[i + 1]
            L = float(np.linalg.norm(b - a))
            na, nb = nrm[i], nrm[i + 1]
            za, zb = zs[i], zs[i + 1]
            g.poly("track", [(*(a - na), za), (*(a + na), za), (*(b + nb), zb), (*(b - nb), zb)][::-1],
                   [(0.0, v), (3.6, v), (3.6, v + L), (0.0, v + L)][::-1])
            v += L
        zmap = {id(f): z_ for f, z_ in zip(fine, zs)}
        # round 18 (orbit fault: "the rail yards as a flat painted plane"): the two rails stand up off the ballast,
        # 1.435 m apart, 0.16 m tall and 0.07 m wide, in 10 m lengths (a top and an outer side each)
        rail_pts = [fine[0]]
        acc = 0.0
        for a, b in zip(fine[:-1], fine[1:]):
            acc += float(np.linalg.norm(b - a))
            if acc >= 10.0:
                rail_pts.append(b); acc = 0.0
        if len(rail_pts) < 2 or np.linalg.norm(rail_pts[-1] - fine[-1]) > 0.1:
            rail_pts.append(fine[-1])
        for a, b in zip(rail_pts[:-1], rail_pts[1:]):
            L = float(np.linalg.norm(b - a))
            if L < 0.1:
                continue
            t_ = (b - a) / L
            n_ = np.array([-t_[1], t_[0]])
            za, zb = zmap.get(id(a), float(land.z(*a)) + 0.05), zmap.get(id(b), float(land.z(*b)) + 0.05)
            for side in (-1.0, 1.0):
                c0, c1 = n_ * side * 0.7175, n_ * side * 0.7875
                ia, ib, oa, ob = a + c0, b + c0, a + c1, b + c1
                g.poly("rail_steel", [(*ia, za + 0.16), (*ib, zb + 0.16), (*ob, zb + 0.16), (*oa, za + 0.16)])
                g.poly("rail_steel", [(*oa, za + 0.16), (*ob, zb + 0.16), (*ob, zb), (*oa, za)])


# Trains stabled in the yard, picked in Google Earth's straight-down view (900 m up over the ground's centre, heading
# north; /tmp/claude-0/r13/top_yard.png): each the two ends of a train in that frame's pixels, mapped to the model at
# 1.765 px a metre about (640, 360), then laid along the nearest track. Most read dark-roofed silver suburban sets.
YARD_TRAINS = [((957, 52), (995, 97), "train_silver"), ((1010, 75), (1040, 125), "train_silver"),
               ((1065, 132), (1117, 197), "train_silver"), ((1030, 325), (1060, 400), "train_silver"),
               ((1042, 425), (1057, 450), "train_white"), ((1125, 320), (1160, 390), "train_silver"),
               ((1055, 465), (1080, 500), "train_silver")]


def trains(g, W):
    S_ = 1588.0 / 900.0
    segs = [(a[i], a[i + 1]) for a in _yard_tracks(W) for i in range(len(a) - 1)]
    def near(q):
        best = None
        for a, b in segs:
            d = b - a; L2 = float(d @ d)
            if L2 < 1e-6:
                continue
            t = max(0.0, min(1.0, float((q - a) @ d) / L2))
            r = a + d * t
            dist = float(np.linalg.norm(q - r))
            if best is None or dist < best[0]:
                best = (dist, r, d / math.sqrt(L2))
        return best
    for (x0, y0), (x1, y1), mat in YARD_TRAINS:
        q0 = np.array([(x0 - 640) / S_, (360 - y0) / S_]); q1 = np.array([(x1 - 640) / S_, (360 - y1) / S_])
        d0, r0, tdir = near((q0 + q1) / 2)
        if d0 > 8.0:
            print("train off any track by %.1f m, skipped" % d0, q0, q1)
            continue
        L = float(np.linalg.norm(q1 - q0))
        ncar = max(1, int(round(L / 24.0)))
        # round 18c (review: a tilted, dipping train): one level for the whole train, the land's mean under it
        ends = [r0 + tdir * (k - ncar / 2) * 24.0 + tdir * (0.4 + 11.6 * h) for k in range(ncar) for h in (0, 1, 2)]
        ztrain = float(np.mean([land.z(*e) for e in ends])) + 0.05 + 0.16 + 0.6
        for k in range(ncar):
            ca = r0 + tdir * (k - ncar / 2) * 24.0 + tdir * 0.4
            cb = ca + tdir * 23.2
            nn = np.array([-tdir[1], tdir[0]]) * 1.5
            z0 = ztrain
            ring = [tuple(ca - nn), tuple(cb - nn), tuple(cb + nn), tuple(ca + nn)]
            g.lift = 0.0
            g.prism(ring, z0, z0 + 3.6, mat, top="rail_steel")  # round 13: Google Earth top_yard: pale roofs
            # round 14 (scan: the cars hung 0.55 m over the track): the dark underframe and bogies down to the rails
            nn2 = nn * 0.75
            g.prism([tuple(ca - nn2), tuple(cb - nn2), tuple(cb + nn2), tuple(ca + nn2)], z0 - 0.56, z0, "steel_dark", top=None)


def street_banners(g, line, h, step=10.0):
    """The MARVEL STADIUM pole banners over Wurundjeri Way (Flickr 53897019103, Jul 2024): dark lamp poles with a
    lantern on top, each with one dark charcoal banner hung from an arm, the venue's logo (red MARVEL box, white
    STADIUM) running up it. Spacing about 10 m (estimated from the photo's perspective, not measured). They stand on
    the plaza behind the wall's top in the photo: round 17b stands them on the wall's line at the plaza's height h
    (absolute), the wall now retaining the plaza."""
    pts = np.array(line, float)
    seg = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]
    for s_ in np.arange(4.0, seg[-1] - 2.0, step):
        i = max(0, min(int(np.searchsorted(seg, s_)) - 1, len(pts) - 2))
        t = (s_ - seg[i]) / max(seg[i + 1] - seg[i], 1e-6)
        c = pts[i] + (pts[i + 1] - pts[i]) * t
        tt = (pts[i + 1] - pts[i]) / np.linalg.norm(pts[i + 1] - pts[i])
        g.lift = 0.0
        z0, z1 = h, h + 8.0       # round 17b: h is the plaza's own height (absolute), not over the land
        # round 19 (Grimshaw 2024 and AIA 2025 photos of the east deck): the poles are dark charcoal, as the 2024 photo
        # above says; they had been drawn in the light galvanised steel_dark
        g.prism(cylinder_ring(tuple(c), 0.09, 10), z0, z1, "tram_pole", top=None)
        g.prism(cylinder_ring(tuple(c), 0.2, 10), z1, z1 + 0.5, "lamp_head", top="tram_pole", bottom="tram_pole")
        # the arm and the banner, hung along the road (its faces to the traffic both ways)
        b0, b1 = c + tt * 0.12, c + tt * 1.02
        g.poly("tram_pole", [(*b0, z1 - 0.9), (*b1, z1 - 0.9), (*b1, z1 - 0.84), (*b0, z1 - 0.84)])
        zt, zb_, zs = z1 - 0.95, z1 - 4.55, z1 - 4.25
        # round 17e (cloud render from the deck: STADIUM read backwards): the two faces had shared one plane, so the back
        # of one (mirrored) could win the depth test; each now stands 1 cm out on its own side
        r = np.array([tt[1], -tt[0]]) * 0.01
        g.poly("street_banner", [(*(b0 + r), zb_), (*(b1 + r), zs), (*(b1 + r), zt), (*(b0 + r), zt)],
               [(0.0, 0.0), (0.9, 0.3), (0.9, 3.6), (0.0, 3.6)])
        g.poly("street_banner", [(*(b1 - r), zs), (*(b0 - r), zb_), (*(b0 - r), zt), (*(b1 - r), zt)],
               [(0.0, 0.3), (0.9, 0.0), (0.9, 3.6), (0.0, 3.6)])


def banner_tex(name, ppm=120):
    """The pole banner (Flickr 53897019103): charcoal, the venue's logo (fonts/marvel_stadium_logo.png) in one line
    turned to read downwards: the red MARVEL box at the top, STADIUM in white below it, nearly the banner's width."""
    logo = np.asarray(Image.open(os.path.join(HERE, "fonts", "marvel_stadium_logo.png")).convert("RGBA"), float)
    rgb, al = logo[..., :3], logo[..., 3] / 255.0
    W_, H_ = int(0.9 * ppm), int(3.6 * ppm)
    img = np.zeros((H_, W_, 3)) + np.array((38, 38, 42), float)
    def put(mask_rgb, mask_a, y0, y1, x0, x1):
        # turned 90 degrees clockwise: the word's start at the top
        a_ = np.rot90(mask_a, -1); c_ = np.rot90(mask_rgb, -1)
        w, hh = int((x1 - x0) * ppm), int((y1 - y0) * ppm)
        a2 = np.asarray(Image.fromarray((a_ * 255).astype(np.uint8)).resize((w, hh), Image.LANCZOS), float)[..., None] / 255
        c2 = np.asarray(Image.fromarray(c_.astype(np.uint8)).resize((w, hh), Image.LANCZOS), float)
        Y0, X0 = int(y0 * ppm), int(x0 * ppm)
        img[Y0:Y0 + hh, X0:X0 + w] = img[Y0:Y0 + hh, X0:X0 + w] * (1 - a2) + c2 * a2
    # MARVEL box (logo rows 0-411) and STADIUM (rows 479-896, black letters drawn white)
    mv_a, mv_c = al[0:411, 452:1468], rgb[0:411, 452:1468]
    st_a = ((al > 0.5) & (rgb.max(2) < 80))[479:896, 0:1920].astype(float)
    st_c = np.zeros(st_a.shape + (3,)) + 246.0
    # image row 0 is the banner's top: MARVEL first, STADIUM under it (reading downwards)
    ym = 0.15 + 0.6 * 1016 / 411
    put(mv_c, mv_a, 0.15, ym, 0.15, 0.75)
    put(st_c, st_a, ym + 0.12, ym + 0.12 + 0.38 * 1920 / 417, 0.26, 0.64)
    img += np.random.default_rng(18).normal(0, 1.5, (H_, W_, 1))
    _save(name, img)
    TILE[name] = (0.9, 3.6)


def street_wall(g, W, h=3.4):
    """The painted wall along the stadium side of Wurundjeri Way: the west edge of the northbound carriageway
    (OpenStreetMap ways 580628691, four lanes, then 580628688, three lanes), from the NAB's corner to the stadium's
    north-east corner. Google Earth c_e: rail yards, both carriageways, then the wall under the stadium's east
    offices; the stretch beside the NAB is bare grey concrete, the rest painted (round 11 had it on the rail side)."""
    u = 0.0
    prev_end = None
    # round 13 (c_ne pair): Google Earth's painted wall runs on north past the stadium's offices to the podium at
    # 150 m north; ours stopped where OpenStreetMap's way ends (128.6, 73.1). It continues along the next northbound way
    for wid, lanes, mat in (("580628691", 4, "concrete_deck"), ("580628688", 3, "street_wall"), ("790397545", 3, "street_wall")):
        pts = np.array(W[wid][1], float)
        if wid == "790397545":
            from shapely.geometry import LineString as _LS
            cut = _LS([tuple(q) for q in pts]).intersection(_LS([(-500, 150.0), (500, 150.0)]))
            keep = [q for q in pts if q[1] <= 150.0]
            if not cut.is_empty and cut.geom_type == "Point":
                keep.append(np.array(cut.coords[0]))
            pts = np.array(keep, float)
        # round 17 (Flickr 53897019103, M. Wong, Jul 2024, from the La Trobe Street bridge looking south): along the
        # stadium a grass verge about 2.7 m wide (0.8 of a lane) runs between the kerb and the wall; the NAB stretch
        # (no photo) keeps its 1 m
        verge = 2.7 if mat == "street_wall" else 0.0
        kerb = lanes * 3.3 / 2 + 0.3
        off = kerb + verge if verge else lanes * 3.3 / 2 + 1.0
        line = []
        for i in range(len(pts)):
            d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
            d /= np.linalg.norm(d)
            line.append(pts[i] + np.array([-d[1], d[0]]) * off)    # left of a northbound way is west
        assert line[0][0] < pts[0][0], "the wall must sit west of the carriageway"
        # the stadium's two stretches meet end to end
        if prev_end is not None and wid == "790397545":
            line[0] = prev_end
        prev_end = line[-1]
        # round 17c (PC check, with the Esri aerial: the wall left the deck's east face at (147.9, 22) and ran on up to
        # 9 m east of it, across what the aerial shows as a grass verge and pale paving, so the gates' parapet on the
        # real deck edge stood over it like a block): south of y 22 the deck's face turns away south and the wall ends
        # there; the verge and kerb run on along the road
        WALL_FROM = 22.0
        if wid == "580628688":
            out = [line[0]]
            for a, b in zip(line[:-1], line[1:]):
                if (a[1] - WALL_FROM) * (b[1] - WALL_FROM) < 0:
                    out.append(a + (b - a) * (WALL_FROM - a[1]) / (b[1] - a[1]))
                out.append(b)
            line = out
        walled = []
        for a, b in zip(line[:-1], line[1:]):
            has_wall = wid != "580628688" or min(a[1], b[1]) >= WALL_FROM - 1e-6
            if has_wall:
                walled += [a, b] if not walled or np.linalg.norm(walled[-1] - a) > 1e-6 else [b]
            g.lift = float(min(land.z(*a), land.z(*b)))   # round 12: on the road's land
            # round 16 (fault scan street_248-292: "RMTO", "SD", "RDZA" backwards from the road): round 13b's mirror
            # had flipped the road face, which reads right when its texture runs a -> b (south to north, left to right
            # for a driver looking west); only the stadium-side face below runs b -> a
            # the two faces had shared one plane: drawn two-sided, the stadium face's back (mirror-image) won the
            # depth test from the road, so each face now stands on its own side of a 0.3 m wall with a coping
            tt = (b - a) / np.linalg.norm(b - a)
            rn = np.array([tt[1], -tt[0]]) * 0.15          # right of a -> b: the road
            # round 17b (PC check: plain panels, then the plaza's edge as a green slope over them; Flickr 53897019103:
            # one wall from the road up to the plaza, the banner poles on the plaza at its top): along the stadium
            # the wall retains the plaza (PLAZA_Z, the gates' deck), its coping 0.3 m over the deck
            # round 17c: the NAB stretch too, so the coping runs level at the joint (it was 0.7 m lower there)
            # round 17c PC check: the coping stood 0.3 m over the gates' deck; it is the deck's edge, flush with it
            hw = max(h, PLAZA_Z - 0.01 - g.lift) if verge else h
            if has_wall:
                g.wall(mat, a + rn, b + rn, -0.5, hw, u)
                u += g.wall(mat, b - rn, a - rn, -0.5, hw, u)
                g.poly("concrete_deck", [(*(a + rn), hw), (*(b + rn), hw), (*(b - rn), hw), (*(a - rn), hw)])
            if verge:
                # the verge: grass from the wall's foot to a low concrete kerb at the carriageway's edge
                ka, kb = a + rn * (verge / 0.15), b + rn * (verge / 0.15)
                ko = rn / 0.15 * 0.2
                lz = lambda q, dz: (float(q[0]), float(q[1]), float(land.z(*q)) - g.lift + dz)   # each corner on its land
                def up(q4):   # wound to face the sky (the landmarks' faces are one-sided)
                    v = np.cross(np.subtract(q4[1], q4[0]), np.subtract(q4[2], q4[0]))
                    return q4 if v[2] > 0 else q4[::-1]
                # 0.3 up: the game's coarse ground mesh rides up to 0.25 over the land samples here and buried it
                g.poly("verge_grass", up([lz(a + rn, 0.3), lz(ka, 0.3), lz(kb, 0.3), lz(b + rn, 0.3)]))
                g.poly("concrete_deck", up([lz(ka, 0.32), lz(ka + ko, 0.32), lz(kb + ko, 0.32), lz(kb, 0.32)]))
                # the kerb's face to the road (on the right of a -> b, like g.wall)
                g.poly("concrete_deck", [lz(ka + ko, -0.1), lz(kb + ko, -0.1), lz(kb + ko, 0.32), lz(ka + ko, 0.32)])
        if verge and len(walled) > 1:
            street_banners(g, walled, PLAZA_Z)
        # round 17c: the ivy round 13 put on this stretch's first 9 m stood on the wall that is no longer there (the
        # aerial shows verge and paving at that end); it is left out until a photo shows where it grows



# ---------------------------------------------------------------- round 14: the south side (the menu's walk-in spot)
# The person (27 Nov): "put another marvel sign here ... we will use this as the spot where supporters walk in for the
# menu scene", "just pimp out that side of the stadium", and "theres a structure here IRL, an elevated walkway that
# connects the stadium to the train station". Everything below was measured in Google Earth on 27 Nov 2026 (top-down
# pod_top at 0.198 m a pixel, pk_d at 0.284 m a pixel, obliques pod_a-d, br_a/b/top; heights from point picks, whole
# metres above sea level, model z = sea level - 2.6). The one thing not in Google Earth is the MARVEL STADIUM board on
# the podium's roof edge, which the person asked for.
PLAZA_Z = 8.6      # the stadium's south plaza: picks 10-13 m above sea level (model 7.4-10.4) where the LiDAR land
                   # under it reads 1-2: it is a deck over the Stadium Access Road (OpenStreetMap layer -1)
BRIDGE_Z = 12.4    # the footbridge's deck: picks of 15 m above sea level on the lens and the boardwalk
# the podium's outer edge, west to east (pod_top), and its inner edge 2 m inside the stadium's wall (east to west,
# traced on marvel.glb with rays at 16-23 m)
POD_OUT = [(-8.1, -146.4), (6.4, -146.6), (26.2, -145.4), (44.0, -144.6), (59.8, -142.4), (75.7, -137.9), (89.5, -131.9),
           (96.5, -127.4), (102.4, -122.0), (105.4, -116.7), (105.8, -111.1), (105.0, -101.2), (96.5, -94.3)]
POD_IN = [(92.0, -86.0), (80.8, -87.4), (73.4, -92.6), (66.0, -97.2), (58.2, -101.2), (50.0, -104.8), (41.6, -108.0),
          (33.0, -111.0), (24.0, -113.8), (15.0, -116.1), (6.0, -117.8), (-3.1, -118.8), (-9.1, -118.8)]
POD_Z = (15.0, 15.6, 23.0, 23.5)   # soffit, glass from, glass to (white band above), roof (picks 26-28 above sea level)


def sign_board(name, word, ground, w_m, h_m, letter_h, ppm=80, margin=1.2, frame=None, letters=True):
    """A lettered board in the stadium's own lettering: round 16 (the person: "no italics no slim letters", "lazy"),
    the letters are the venue's logo's (fonts/marvel_stadium_logo.png, as retint.sign_panels), white, upright, at the
    logo's own proportions, centred on red or black; read the right way round from in front (no mirroring: the
    landmarks' frame is not the stadium's mirrored one)."""
    logo = np.asarray(Image.open(os.path.join(HERE, "fonts", "marvel_stadium_logo.png")).convert("RGBA"), float)
    rgb, al = logo[..., :3], logo[..., 3] / 255.0
    if word == "MARVEL":
        mask = ((al > 0.5) & (rgb.min(2) > 200))[36:379, 484:1437]
    else:
        mask = ((al > 0.5) & (rgb.max(2) < 80))[479:896, 0:1920]
    W_, H_ = int(w_m * ppm), int(h_m * ppm)
    lw_m = letter_h * mask.shape[1] / mask.shape[0]
    if lw_m > w_m - margin:
        letter_h *= (w_m - margin) / lw_m
        lw_m = w_m - margin
    pw, ph = int(lw_m * ppm), int(letter_h * ppm)
    let = np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).resize((pw, ph), Image.LANCZOS), float) / 255.0
    m = np.zeros((H_, W_), float)
    x0, y0 = (W_ - pw) // 2, (H_ - ph) // 2
    if letters:   # (off where the letters are solid geometry in front of the board)
        m[y0:y0 + ph, x0:x0 + pw] = let
    img = np.zeros((H_, W_, 3)) + np.array(ground, float)
    img += np.random.default_rng(5).normal(0, 1.5, (H_, W_, 1))
    if word == "MARVEL" and frame is not None:
        # PC check 29 Nov against the 2024-25 day photo: the real box has a darker red frame round its edge and no
        # white line; its letters fill nearly its whole height
        fw = int(0.07 * H_)
        edge = np.ones((H_, W_), bool)
        edge[fw:H_ - fw, fw:W_ - fw] = False
        img[edge] = np.array(frame, float)
    elif word == "MARVEL":
        # the logo's thin white line just inside the red box's edge (SVB June 2024, Grimshaw 2024 photos)
        ins, lw = int(0.035 * H_), max(2, int(0.025 * H_))
        fr = np.zeros((H_, W_), float)
        fr[ins:H_ - ins, ins:W_ - ins] = 1.0
        fr[ins + lw:H_ - ins - lw, ins + lw:W_ - ins - lw] = 0.0
        m = np.maximum(m, fr)
    img = img * (1 - m[..., None]) + np.array((250, 250, 248)) * m[..., None]
    _save(name, img)
    TILE[name] = (w_m, h_m)


def lens_paving(name, px=24, tile=16.0):
    """The footbridge's paving (Google Earth br_top/br_b): pale grey with a net of red bands, about 0.6 m wide,
    crossing on the diagonals at about 8 m."""
    n = int(tile * px)
    y, x = np.mgrid[0:n, 0:n] / px
    img = np.zeros((n, n, 3)) + np.array((158, 154, 148), float)
    img += RNG.normal(0, 4.0, (n, n, 1))
    a, b = (x + y) % 8.0, (x - y) % 8.0
    band = (np.minimum(a, 8.0 - a) < 0.3) | (np.minimum(b, 8.0 - b) < 0.3)
    img[band] = (160, 62, 50)
    _save(name, img)
    TILE[name] = (tile, tile)


def podium_glass_tex(name, px=24):
    """The podium's glass (Google Earth pod_c, the person: "ugly"): dark tinted panes that carry the sky and the
    towers opposite, a soft lighter band of reflected sky high up, faint mullions and one transom a storey. One tile
    is 12 m by the glass's whole 7.4 m height, so the reflection reads the same all round."""
    W, H = int(12.0 * px), int(7.4 * px)
    y, x = np.mgrid[0:H, 0:W] / px
    t = y / 7.4                                     # 0 at the top of the glass
    sky = np.array((118, 140, 162), float); deep = np.array((34, 44, 58), float)
    k = np.clip(0.75 - 1.3 * t, 0, 1)[..., None] ** 1.5
    img = deep + (sky - deep) * k
    # reflected towers: soft vertical blocks of lighter and darker tone, a few metres wide
    for x0, w_, a in ((0.6, 2.4, 14), (4.2, 1.6, -10), (6.9, 3.1, 18), (10.4, 1.2, -8)):
        m = ((x - x0) % 12.0 < w_) & (t > 0.18)
        img[m] += a
    img += RNG.normal(0, 2.5, (H, W, 1))
    pane = np.floor(x / 1.5) + 7 * np.floor(y / 3.7)
    img += (np.sin(pane * 12.9898) * 43758.5453 % 1.0)[..., None] * 6.0 - 3.0
    img[(x % 1.5) < 0.05] = (70, 78, 86)
    img[np.abs(y - 3.7) < 0.04] = (70, 78, 86)
    _save(name, img)
    TILE[name] = (12.0, 7.4)


def pavers(name, px=24, tile=12.0):
    """The plaza (Google Earth pod_top, pk_d): grey-beige pavers about 1.2 by 0.6 m in a running bond, a darker
    band every 6 m, some weathering."""
    n = int(tile * px)
    y, x = np.mgrid[0:n, 0:n] / px
    row = np.floor(y / 0.6)
    xo = x + (row % 2) * 0.6
    cell = np.floor(xo / 1.2) + 37 * row
    img = np.zeros((n, n, 3)) + np.array((170, 166, 158), float)
    img += ((np.sin(cell * 12.9898) * 43758.5453 % 1.0)[..., None] - 0.5) * 14.0
    img[((xo % 1.2) < 0.03) | ((y % 0.6) < 0.03)] -= 22
    band = (y % 6.0) < 0.6
    img[band] -= 14
    img += RNG.normal(0, 3.0, (n, n, 1))
    blot = np.zeros((n, n))
    for _ in range(6):
        cx, cy, r = RNG.uniform(0, tile, 3)
        blot += np.exp(-(((x - cx) % tile) ** 2 + ((y - cy) % tile) ** 2) / (2 * (0.6 + r * 0.25) ** 2))
    img -= (np.clip(blot, 0, 1) * 10)[..., None]
    _save(name, img)
    TILE[name] = (tile, tile)


def membrane_roof(name, px=24, tile=16.0):
    """The podium's roof (Google Earth pod_top): off-white membrane in 2 m wide sheets with lapped seams, grey with
    weather in patches, not a bright flat white."""
    n = int(tile * px)
    y, x = np.mgrid[0:n, 0:n] / px
    img = np.zeros((n, n, 3)) + np.array((192, 193, 189), float)
    img[(x % 2.0) < 0.06] -= 18
    img[((x - 0.06) % 2.0) < 0.04] += 6
    blot = np.zeros((n, n))
    for _ in range(10):
        cx, cy, r = RNG.uniform(0, tile, 3)
        blot += np.exp(-(((x - cx) % tile) ** 2 + ((y - cy) % tile) ** 2) / (2 * (1.0 + r * 0.3) ** 2))
    img -= (np.clip(blot, 0, 1.2) * 16)[..., None]
    img += RNG.normal(0, 2.5, (n, n, 1))
    _save(name, img)
    TILE[name] = (tile, tile)


def louvre_box(name, px=32):
    """Rooftop plant enclosures (Google Earth pod_c): pale grey louvres, 0.15 m slats with dark gaps, a frame every 2 m."""
    W, H = int(4.0 * px), int(3.0 * px)
    y, x = np.mgrid[0:H, 0:W] / px
    img = np.zeros((H, W, 3)) + np.array((176, 180, 182), float)
    img[(y % 0.15) < 0.05] = (92, 98, 104)
    img[((y % 0.15) >= 0.05) & ((y % 0.15) < 0.07)] += 18
    img[(x % 2.0) < 0.08] = (150, 154, 158)
    img += RNG.normal(0, 2.0, (H, W, 1))
    _save(name, img)
    TILE[name] = (4.0, 3.0)


def fan_top(name, px=32):
    """A plant box's top: grey deck with two round fan grilles (Google Earth pod_c)."""
    n = int(6.3 * px)
    y, x = np.mgrid[0:n, 0:n] / px
    img = np.zeros((n, n, 3)) + np.array((150, 152, 150), float)
    for cx, cy in ((1.75, 3.15), (4.55, 3.15)):
        r = np.hypot(x - cx, y - cy)
        img[r < 1.2] = (64, 68, 72)
        img[(r < 1.2) & ((r % 0.2) < 0.06)] = (120, 124, 126)
        img[(r < 1.2) & (np.abs(x - cx) < 0.05)] = (120, 124, 126)
    img[(x < 0.1) | (x > 6.2) | (y < 0.1) | (y > 6.2)] = (176, 178, 178)
    img += RNG.normal(0, 2.0, (n, n, 1))
    _save(name, img)
    TILE[name] = (6.3, 6.3)


def south_textures():
    # Google Earth pod_c: dark reflective glass, thin dark-grey mullions every 1.5 m and one transom a storey
    podium_glass_tex("podium_curtain")
    flat("bridge_glass", (168, 182, 190), noise=2.0)   # the footbridge's balustrades read pale grey (br_b)
    TILE["bridge_glass"] = (4.0, 4.0)
    TILE["podium_curtain"] = (12.0, 7.4)
    pavers("plaza_pave")
    panels("boardwalk", (96, 98, 102), (76, 78, 82), w=3.0, h=1.0, noise=3.0)
    TILE["boardwalk"] = (12.0, 4.0)
    lens_paving("lens_pave")
    membrane_roof("podium_roof")
    louvre_box("plant_louvre")
    fan_top("fan_top")
    flat("soffit", (198, 200, 200), noise=2.0)
    flat("skylight", (206, 218, 228), noise=2.0)
    flat("mast_red", (186, 38, 34), noise=2.0)
    flat("column_white", (232, 232, 230), noise=1.0)
    for n in ("soffit", "skylight", "mast_red", "column_white"):
        TILE[n] = (4.0, 4.0)


def _rect(c, w, d, ang):
    ca, sa = math.cos(ang), math.sin(ang)
    return [(c[0] + ca * x - sa * y, c[1] + sa * x + ca * y) for x, y in ((-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2))]


def _offset_line(pts, d):
    """The polyline moved `d` to its left (mitred), vertex for vertex."""
    p = np.array(pts, float)
    out = []
    for i in range(len(p)):
        ns = []
        for a, b in ((i - 1, i), (i, i + 1)):
            if 0 <= a and b < len(p):
                t = p[b] - p[a]; t /= np.linalg.norm(t); ns.append(np.array([-t[1], t[0]]))
        n = sum(ns); n /= np.linalg.norm(n)
        out.append(p[i] + n * d / max(0.5, float(np.dot(n, ns[0]))))
    return out


def _resample(pts, step):
    p = np.array(pts, float)
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    s = np.linspace(0, L[-1], max(2, int(round(L[-1] / step)) + 1))
    return np.c_[np.interp(s, L, p[:, 0]), np.interp(s, L, p[:, 1])], s


def deck_strip(g, pts, half, zs, top, side="steel", thick=0.8, under="soffit"):
    """A walkway deck along a polyline: half-widths and deck heights per point; a top, two fascias and a soffit."""
    p = np.array(pts, float)
    L = _offset_line(p, 1.0)
    R = _offset_line(p, -1.0)
    nl = [np.array(L[i]) - p[i] for i in range(len(p))]
    th = np.broadcast_to(np.asarray(thick, float), (len(p),))
    for i in range(len(p) - 1):
        q = []
        for j in (i, i + 1):
            q.append((p[j] + nl[j] * half[j], p[j] - nl[j] * half[j], zs[j], zs[j] - th[j]))
        (l0, r0, z0, b0), (l1, r1, z1, b1) = q
        g.poly(top, [(*r0, z0), (*r1, z1), (*l1, z1), (*l0, z0)])
        g.poly(under, [(*r0, b0), (*l0, b0), (*l1, b1), (*r1, b1)])
        g.poly(side, [(*r0, b0), (*r1, b1), (*r1, z1), (*r0, z0)])
        g.poly(side, [(*l1, b1), (*l0, b0), (*l0, z0), (*l1, z1)])
    return [p[j] + nl[j] * half[j] for j in range(len(p))], [p[j] - nl[j] * half[j] for j in range(len(p))]


def balustrade_line(g, edge, zs, h=1.1, mat="bridge_glass"):
    """Glass balustrade panels along an edge, with a steel handrail on top."""
    for i in range(len(edge) - 1):
        a, b = edge[i], edge[i + 1]
        g.poly(mat, [(a[0], a[1], zs[i]), (b[0], b[1], zs[i + 1]), (b[0], b[1], zs[i + 1] + h), (a[0], a[1], zs[i] + h)])
        strut(g, "steel", (a[0], a[1], zs[i] + h), (b[0], b[1], zs[i + 1] + h), 0.08)


def column(g, c, z0, z1, r=0.4, mat="column_white", n=12):
    g.prism(cylinder_ring(c, r, n), z0, z1, mat, top=None)


def plaza_deck(g):
    """The raised plaza south of the stadium, under the podium and out to Victoria Point's deck, the courts' block
    and 720 Bourke, and the level-1 walk under NAB's south side to the footbridge (OpenStreetMap 236157831, 25 m wide,
    level 1), rising from the plaza's 8.6 to the bridge's 12.4 (the rise is inferred: that walk is roofed over in
    Google Earth's top-down view)."""
    from shapely.geometry import Polygon as _P, LineString as _L
    from shapely.ops import unary_union as _U
    # 29 Nov (the person: "whats this chasm here ... people would fall and die"): Esri 2025 from above shows the
    # square's paving running on south of the old edge (26-80, -158..-165) to the planter and the low block's
    # diagonal front; the model left a 7 m hole down to the land there. The edge now follows that front.
    plaza = [(-14.0, -132.0), (-14.0, -152.0), (24.0, -154.0), (26.0, -161.0), (30.0, -180.0), (45.0, -174.0),
             (58.0, -178.0), (80.0, -172.0), (80.0, -165.0), (86.0, -152.0), (100.0, -143.0), (112.0, -136.0), (110.0, -120.0), (114.9, -96.4), (96.1, -80.7), (92.0, -86.0), (100.0, -112.0)]
    P = _U([_P(plaza), _P(POD_OUT + POD_IN).buffer(0)])
    if P.geom_type == "MultiPolygon":
        P = max(P.geoms, key=lambda q: q.area)
    ring = ccw(list(P.exterior.coords))
    g.lift = 0.0
    for i in range(len(ring)):
        a, b = ring[i], ring[(i + 1) % len(ring)]
        g.wall("concrete_deck", a, b, -1.0, PLAZA_Z)
    g.cap("plaza_pave", ring, PLAZA_Z)
    # round 19 (AIA 2025 pro/f3104 at Gate 1, Esri 2025 from above): west of Gate 1 the deck carries on at plaza level
    # (the photo's paving runs flat from the ticket box past the vent drum), grey concrete, to a kerb line running
    # south-east; the model had the land 7 m below here. Its edge traced on Esri; three pale vent drums stand on it,
    # 2.8 m across (Esri) and 2.9 m tall (the photo, against the people beside the nearest)
    G1_DECK = [(-44.5, -144.7), (-13.3, -152.2), (-8.0, -152.0), (-8.6, -122.0), (-30.0, -122.0), (-47.0, -131.0)]
    gd = ccw(G1_DECK)
    for i in range(len(gd)):
        g.wall("concrete_deck", gd[i], gd[(i + 1) % len(gd)], -1.0, PLAZA_Z)
    g.cap("concrete_deck", gd, PLAZA_Z + 0.01)
    for c in ((-38.7, -141.7), (-32.3, -144.0), (-20.9, -147.3)):
        g.prism(cylinder_ring(c, 1.4, 28), PLAZA_Z, PLAZA_Z + 2.9, "g1_drum", top="g1_drum")
    # the walk to the footbridge: 14 m of the mapped 25 (the rest runs under the buildings either side)
    walk = [(81.0, -139.8), (120.0, -134.7), (177.2, -127.3), (202.6, -123.5), (206.6, -122.9), (213.8, -125.3)]
    p, s = _resample(walk, 6.0)
    zs = PLAZA_Z + (BRIDGE_Z - PLAZA_Z) * s / s[-1]
    deck_strip(g, p, np.full(len(p), 7.0), zs, "plaza_pave", side="concrete_deck", thick=zs + 1.0)


# ---------------------------------------------------------------- Stadium Square (round 18, Gates 2&3 and Gate 1)
# The 2023-24 rebuild of the podium's front, from the architects' and the press's photos (Grimshaw's night photo
# straight on, 2024; SVB's dusk photo from the south-east, June 2024; austadiums, March 2024). Esri's World Imagery
# of 25 Nov 2025 still shows the podium's white roof, skylights and plant (r 125-146, bearings 135-183), so the
# rebuild reclad the podium's front rather than removing it: the round-14 roof stays, and the front becomes, from
# the plaza up: a recessed ground floor of shopfronts behind round silver columns (the two either side of the
# entrance carry big white numerals "2" and "3"); a projecting slab clad in pale grey panels with a planter of
# greenery along its lip; a storey of glass set back behind it; a dark band; and two tiers of glass leaning out to
# the roof's dark fascia, its mullions edged in red. Over the entrance the slab and the lower storey are cut away in
# an oval to a two-level atrium: a balcony with a glass balustrade and planting, round columns, glazing behind,
# and a long LED ribbon screen hung between columns 2 and 3 (shown off: its content changes, and we do not invent
# one). The MARVEL STADIUM letters stand on the glass just east of column 3: MARVEL white on red, STADIUM white
# letters on the glass.
# Heights from the straight-on photo, scaled on a passer-by (about 37 px a metre at the column line): columns 4.3 m,
# slab 1.9 m, lower storey about 2.2 m, main glass about 7 m (twice the columns in austadiums' photo), its fascia
# at 25.0, inside Google Earth's roof picks (23.4-25.4); the podium's roof stays at 23.5, behind the glass's head. Columns 2 and 3 are 35 m apart. The
# entrance's centre (bearing 168) is ESTIMATED from the venue's 2025 gate map (Gates 2/3 at about 172, schematic)
# and the plaza's open front on the 2025 imagery (150-180): no photo fixes it to a degree.
SQ_C = 168.0                  # bearing of the entrance's centre (estimated, above)
SQ_HALF = 17.5                # half the 35 m between columns 2 and 3
SQ_Z = dict(soffit=12.9, slab=14.8, band=17.0, glass=17.4, roof=24.6, fascia=25.0)
SQ_SHOP_D = 7.0               # the shopfronts' setback behind the slab's lip
SQ_LO_D = 2.2                 # the lower storey's glass setback
SQ_LEAN = 1.8                 # the main glass leans out: its foot is 1.8 m behind its head (svb4)
# D6: the mullions' spacing, measured on the 2024-25 day photo with the 7.2 m MARVEL box as the scale: about six bays
# from the box's west end to STADIUM's east end (16.5 m), so 2.8 m (was svb4's 2.3, seven bays there)
SQ_BAY = 2.8


def square_textures():
    rng = np.random.default_rng(202)
    px = 24
    # main glass: clear glass over a pale lit ceiling (day: grey-blue with the sky in its top), panes 2.3 m, the
    # three rows of panes in the 7.2 m (svb4)
    W, H = int(4.6 * px), int(7.2 * px)
    y, x = np.mgrid[0:H, 0:W] / px
    t = y / 7.2
    img = np.array((92, 112, 134), float) + (np.array((176, 194, 210)) - np.array((92, 112, 134))) * (np.clip(0.6 - t, 0, 1)[..., None] / 0.6) ** 1.3   # round 18c: lighter, as the daytime photo's sky reflections
    # D6: the 2024-25 day photo shows full-height panes with no joints across them (were dark bars, then pale lines
    # in PC check 5)
    # (no straight lit-ceiling lines: PC check 6 found them crossing the glass where the photo shows none)
    img += rng.normal(0, 2.0, (H, W, 1))
    _save("sq_glass", img); TILE["sq_glass"] = (4.6, 7.2)
    # lower storey and atrium glazing: darker, a floor line, mullions every 2.3 m
    W, H = int(2 * SQ_BAY * px), int(3.0 * px)
    y, x = np.mgrid[0:H, 0:W] / px
    # round 18c (review: "office windows"): clear glass onto a lit concourse, as the 2024 photos at dusk
    img = np.zeros((H, W, 3)) + (70, 78, 86) + rng.normal(0, 2.0, (H, W, 1))       # dark by day (photo), reflecting
    img[(y > 0.25) & (y < 0.4)] = (170, 160, 136)          # the ceiling's lights seen through the glass
    img[y > 2.2] *= 0.7                                     # the floor and what stands on it
    img[(y % 3.0) < 0.12] = (150, 150, 146)
    img[(x % SQ_BAY) < 0.06] = (60, 64, 70)
    _save("sq_glass_lo", img); TILE["sq_glass_lo"] = (2 * SQ_BAY, 3.0)
    # shopfronts: 6 m bays of dark glazing with doors, between pale stone piers, a sign band at the top
    W, H = int(12.0 * px), int(4.3 * px)
    y, x = np.mgrid[0:H, 0:W] / px
    img = np.zeros((H, W, 3)) + (46, 50, 56) + rng.normal(0, 2.0, (H, W, 1))
    img[(x % 6.0) < 0.8] = (196, 192, 184)
    img[y < 0.7] = (112, 94, 74)                          # v runs from the top; the dark bronze sign band (daytime photo; pale grey read purple in shade)
    img[(y > 0.7)] = img[(y > 0.7)] * 0.3 + np.array((150, 138, 118)) * 0.7     # clear shop glass, warm lit inside
    img[(y > 0.7) & (y < 0.95)] = (236, 226, 200)          # the shops' own ceiling lights just inside the glass
    img[(y > 3.9)] *= 0.75                                  # floor and counters darker
    img[((x % 6.0) > 2.4) & ((x % 6.0) < 4.2) & (y > 1.6)] = (40, 42, 46)   # wide glazed doors
    img[(((x % 6.0) % 1.5) < 0.05) & (y > 0.7)] = (176, 178, 180)        # silver frames
    _save("sq_shop", img); TILE["sq_shop"] = (12.0, 4.3)   # round 18c: no flip (the flip put the sign band at the floor)
    # the slab's cladding: pale silver-grey panels 1.5 x 0.95 m with dark joints
    # round 18c: the daytime photo (bydesign.global, Stadium Square by day, 2024-25) shows champagne-silver metal for the
    # slab, the bands, the mullions and the columns; the red on the mullions in the night photos is their lighting
    # colours set so the game's daylight renders them as the photo's (its shaded planter face 124,113,97; columns
    # 151,146,131): the base colours are warmer than they look, as the sky light cools them
    panels("sq_slab", (212, 211, 204), (166, 163, 156), w=1.5, h=0.95, noise=2.0)   # PC check 28 Nov: (228,210,160) read saturated yellow in sun; round 18f/g: the sunlit return still read 26%, then 22% saturated (photo 7-20%)
    TILE["sq_slab"] = (6.0, 1.9)
    flat("sq_fascia", (58, 62, 68), noise=1.5)
    flat("sq_mullion", (218, 216, 204), noise=1.0)
    flat("sq_red", (204, 200, 188), noise=1.0)      # the mullions' face: champagne by day (red is the night lighting)
    flat("sq_band", (220, 218, 206), noise=1.2)
    flat("sq_screen", (22, 24, 28), noise=1.0)
    for n in ("sq_fascia", "sq_mullion", "sq_red", "sq_screen", "sq_band"):
        TILE[n] = (4.0, 4.0)
    # the canopy's underside over the entrance: warm champagne linear panels with a downlight line (daytime photo)
    W, H = int(4.0 * px), int(4.0 * px)
    y, x = np.mgrid[0:H, 0:W] / px
    img = np.zeros((H, W, 3)) + (150, 112, 82) + rng.normal(0, 1.5, (H, W, 1))   # PC check 28 Nov: the photo's canopy underside is warm timber brown (74,58,45 in shade); the pale panels read grey-beige
    img[(y % 0.5) < 0.04] = (108, 78, 56)
    img[((y % 2.0) > 0.95) & ((y % 2.0) < 1.05) & ((x % 1.0) < 0.12)] = (250, 246, 232)
    _save("sq_ceiling", img); TILE["sq_ceiling"] = (4.0, 4.0)
    # under the slab: the same panels in the slab's shadow (the photo by day: 39,39,38 deep under it, warm at its edge)
    _save("sq_soffit", img * 0.85); TILE["sq_soffit"] = (4.0, 4.0)   # warm (x0.62 grey read purple in shade)
    # silver columns with a joint band every 1.4 m
    W, H = 64, int(2.8 * px)
    y, x = np.mgrid[0:H, 0:W] / px
    img = np.zeros((H, W, 3)) + (224, 222, 206) + rng.normal(0, 2.0, (H, W, 1))   # round 19 PC check: (210,207,168) rendered olive (144,137,105, sat 27%) against the AIA 2025 photo f3104 (169,166,154, sat 9%); champagne-silver (daytime photo); PC check: (238,228,192) read mauve in shade; round 18f: (230,229,188) read too warm in sun (176,164,138 vs the photo 153,148,132) and blue in shade; 18f (220,218,178) still lit 170,158,133 and shade 134,126,122 (photo 136,130,112): one colour cannot meet both, this splits the difference
    img[(y % 1.4) < 0.03] = (196, 192, 176)
    _save("sq_column", img); TILE["sq_column"] = (2.0, 2.8)
    # the numerals on columns 2 and 3: white, heavy, about 1.1 m tall, on the column's silver
    from PIL import ImageDraw, ImageFont
    # round 18c (review: "small and grey"): the glyph fills about 1.0 m of the 1.1 m band, as in the 2024 photos
    fnt = ImageFont.truetype(os.path.join(HERE, "..", "..", "..", "assets", "fonts", "Barlow-SemiBold.ttf"), 250)
    for d in ("1", "2", "3"):
        im = Image.new("RGB", (240, 200), (238, 228, 192))
        ImageDraw.Draw(im).text((120, 100), d, font=fnt, fill=(250, 250, 248), anchor="mm")
        _save("lm_sign_sq_num" + d, np.asarray(im, float))      # lit, as the real ones (lm_sign: a little glow)
        TILE["lm_sign_sq_num" + d] = (1.32, 1.1)
    # round 19 (Gate 1, the AIA 2025 photo pro/f3104 by Peter Bennetts, look-only): the red LED "GATE 1" panel over the
    # doors, white condensed capitals (BarlowCondensed-Bold, the nearest open face to the photo's) left, two glowing
    # chevrons right; about 3.6 x 0.9 m against the 2.6 m doors under it
    fc = os.path.join(HERE, "..", "..", "..", "assets", "fonts", "BarlowCondensed-Bold.ttf")
    ppm = 100
    im = Image.new("RGB", (int(3.6 * ppm), int(0.9 * ppm)), (196, 26, 36))
    dr = ImageDraw.Draw(im)
    dr.text((0.22 * ppm, 0.45 * ppm), "GATE 1", font=ImageFont.truetype(fc, int(0.78 * ppm)), fill=(250, 250, 248), anchor="lm")
    for k, col in enumerate(((236, 96, 84), (250, 170, 150))):
        x0 = (2.55 + 0.32 * k) * ppm
        dr.polygon([(x0, 0.1 * ppm), (x0 + 0.16 * ppm, 0.1 * ppm), (x0 + 0.42 * ppm, 0.45 * ppm), (x0 + 0.16 * ppm, 0.8 * ppm),
                    (x0, 0.8 * ppm), (x0 + 0.26 * ppm, 0.45 * ppm)], fill=col)
    _save("lm_sign_sq_gate1", np.asarray(im, float)); TILE["lm_sign_sq_gate1"] = (3.6, 0.9)
    # the column signs west of Gate 1 (pro/f3104): white capitals running down the column's face, two words side by side
    for key, words in (("tb", ("TICKET", "BOX")), ("gs", ("GUEST", "SERVICES"))):
        im = Image.new("RGB", (int(2.0 * ppm), int(1.32 * ppm)), (238, 228, 192))
        dr = ImageDraw.Draw(im)
        for j, w_ in enumerate(words):
            dr.text((1.0 * ppm, (0.50 + 0.30 * j) * ppm), w_, font=ImageFont.truetype(fc, int(0.26 * ppm)), fill=(250, 250, 248), anchor="mm")
        im = im.rotate(-90, expand=True)      # read top to bottom, as on the columns
        _save("lm_sign_sq_" + key, np.asarray(im, float)); TILE["lm_sign_sq_" + key] = (1.32, 2.0)
    # the ticket box on the west end: "TICKET BOX" in white on the dark glazing, three screens over it (shown off: their
    # content changes)
    im = Image.new("RGB", (int(4.4 * ppm), int(0.5 * ppm)), (30, 32, 36))
    ImageDraw.Draw(im).text((2.2 * ppm, 0.25 * ppm), "TICKET BOX", font=ImageFont.truetype(fc, int(0.36 * ppm)), fill=(250, 250, 248), anchor="mm")
    _save("lm_sign_sq_tbtext", np.asarray(im, float)); TILE["lm_sign_sq_tbtext"] = (4.4, 0.5)
    flat("g1_tb_dark", (30, 32, 36), noise=1.0); TILE["g1_tb_dark"] = (4.0, 4.0)
    panels("g1_facet", (222, 222, 216), (176, 176, 172), w=2.4, h=2.6, noise=3.0); TILE["g1_facet"] = (4.8, 2.6)   # f3104: pale silver panels about 2.4 m wide
    flat("g1_drum", (226, 228, 216), noise=1.0); TILE["g1_drum"] = (4.0, 4.0)   # the vent drums by Gate 1 (f3104: 178,181,170 at dusk)
    flat("g1_screen", (16, 18, 22), noise=0.5); TILE["g1_screen"] = (4.0, 4.0)
    # the west end's cladding: tall pale champagne panels with fine joints (f3104), and the beige stone of its ground floor
    panels("g1_clad", (214, 212, 202), (176, 174, 166), w=1.5, h=3.3, noise=1.5)   # round 19 PC check: read warm (152,144,125, sat 17%) against f3104 (166,163,148, sat 11%); TILE["g1_clad"] = (6.0, 6.6)
    panels("g1_stone", (204, 188, 164), (182, 166, 142), w=1.2, h=0.6, noise=2.0); TILE["g1_stone"] = (4.8, 2.4)
    # MARVEL in its red box: the logo's own letters (sign_board), white on red
    # PC checks 29 Nov (archive round19/pc_final, pc_final2): the photo's red reads 0.67 of the white letters with green
    # and blue about 0.27, its frame 115,45,39; ours read 0.90/0.14 and then 0.71/0.16 (too pure), frame 98,13,17.
    # Letters fill the box's height as in the photo.
    sign_board("lm_sign_sq_marvel", "MARVEL", (166, 77, 72), 7.2, 2.6, 2.3, margin=0.45, frame=(140, 68, 62), letters=False)
    flat("lm_sign_sq_side", (128, 56, 52), noise=1.0); TILE["lm_sign_sq_side"] = (4.0, 4.0)       # the box's sides
    flat("lm_sign_sq_lside", (176, 172, 168), noise=1.0); TILE["lm_sign_sq_lside"] = (4.0, 4.0)   # letters' sides: the photo's returns read grey (PC check 5: near-white returns showed as pale slivers)
    # PC check 4: the photo's STADIUM letters are silver with deep, shaded returns
    flat("lm_sign_sq_sside", (128, 130, 130), noise=1.0); TILE["lm_sign_sq_sside"] = (4.0, 4.0)
    # round 18f (PC check: the planters read as smooth low mounds of flat pale green): the daytime photo's planters are
    # dense dark-green shrubs, leaf clumps with darker gaps, spilling over the lip
    W = H = int(2.0 * px)
    img = np.zeros((H, W, 3)) + (6, 8, 4)   # PC checks: 18f-18j read grey-teal (31-40, 42-51, 38-46) whatever the colour: the stand shader laid the sky's sheen over the leaves (now off, specular_v). Without it, cloud renders of two albedos fitted per channel give this texture (mean about 32,39,23) for the photo's (23,36,19)
    yy, xx = np.mgrid[0:H, 0:W]
    for _ in range(140):
        cx, cy, r = rng.uniform(0, W), rng.uniform(0, H), rng.uniform(2.0, 5.5)
        col = np.array((23, 31, 17)) + rng.uniform(0, 1) * np.array((25, 26, 17))
        dx = np.minimum(abs(xx - cx), W - abs(xx - cx)); dy = np.minimum(abs(yy - cy), H - abs(yy - cy))
        w_ = np.clip(1.0 - (dx * dx + dy * dy) / (r * r), 0, 1)[..., None]
        img = img * (1 - w_) + (col + np.array((10, 12, 6)) * w_ * (dy < r * 0.3)[..., None]) * w_
    _save("sq_hedge_leaf", img + rng.normal(0, 1.0, (H, W, 1))); TILE["sq_hedge_leaf"] = (2.0, 2.0)
    flat("lm_sign_sq_letters", (250, 250, 248), noise=0.5)
    TILE["lm_sign_sq_letters"] = (4.0, 4.0)


def _square_line():
    """The front's line: POD_OUT rounded off and sampled about every 0.6 m, with its arc length, its unit normal
    into the podium (left of the west-to-east run) and each sample's bearing."""
    P = _chaikin(POD_OUT, 4)
    P, s = _resample(P, 0.6)
    n = []
    for i in range(len(P)):
        a, b = P[max(0, i - 1)], P[min(len(P) - 1, i + 1)]
        t = (b - a) / np.linalg.norm(b - a)
        n.append(np.array((-t[1], t[0])))
    brg = np.degrees(np.arctan2(P[:, 0], P[:, 1])) % 360
    return P, s, np.array(n), brg


# a flat material's sides and lips sample one spot in its tile: without UVs their planar ones crossed the tile's
# repeat and picked up the sheet's neighbours (PC check 29 Nov: grey dashes along the MARVEL box's lip)
SOLID_UV = [(1.0, 1.0), (1.2, 1.0), (1.2, 1.2), (1.0, 1.2)]


def _letter_solid(g, mat, word, z0, h, w, pos, depth, side, back):
    """D6 (PC check 3, 29 Nov): solid letters from the logo's own outlines, traced and lightly simplified, so their sides
    are smooth slopes; the row-of-cells letters showed a grey staircase down every slanted side and specks at the
    joins. `pos(dist)` gives the face's point `dist` m along the word, `back(dist, d)` the point `d` m further back."""
    import cv2
    import shapely
    from shapely.geometry import Polygon, Point
    logo = np.asarray(Image.open(os.path.join(HERE, "fonts", "marvel_stadium_logo.png")).convert("RGBA"), float)
    rgb, al = logo[..., :3], logo[..., 3] / 255.0
    if word == "STADIUM":
        mask = ((al > 0.5) & (rgb.max(2) < 80))[479:896, 0:1920]
    else:
        mask = ((al > 0.5) & (rgb.min(2) > 200))[36:379, 484:1437]
    mh, mw_ = mask.shape
    sx, sy = w / mw_, h / mh
    # PC check 4: the raw mask's aliased steps left short pale side faces on slanted strokes; smooth it first
    sm = cv2.GaussianBlur((mask * 255).astype(np.uint8), (0, 0), 2.0) > 127
    cs, hier = cv2.findContours((sm * 255).astype(np.uint8), cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
    rings = [cv2.approxPolyDP(c, 1.5, True)[:, 0, :].astype(float) for c in cs]
    def uz(q):
        return (q[0] * sx, z0 + h - q[1] * sy)
    def p3(u, zz, d=0.0):
        q = pos(u) if d == 0.0 else back(u, d)
        return (q[0], q[1], zz)
    UV3 = SOLID_UV[:3]
    for i, c in enumerate(rings):
        if hier[0][i][3] != -1 or len(c) < 3:
            continue   # holes are taken with their outline
        holes = [[uz(q) for q in rings[j]] for j in range(len(rings)) if hier[0][j][3] == i and len(rings[j]) >= 3]
        poly = Polygon([uz(q) for q in c], holes).buffer(0)
        polys = list(poly.geoms) if poly.geom_type == "MultiPolygon" else [poly]
        for pg in polys:
            for tri in shapely.constrained_delaunay_triangles(pg).geoms:
                t3 = list(tri.exterior.coords)[:3]
                if (t3[1][0] - t3[0][0]) * (t3[2][1] - t3[0][1]) - (t3[1][1] - t3[0][1]) * (t3[2][0] - t3[0][0]) < 0:
                    t3 = t3[::-1]   # counter-clockwise in (along, up): faces out, as the board's quads
                g.poly(mat, [p3(u, zz) for u, zz in t3], UV3)
            for ring in [pg.exterior] + list(pg.interiors):
                pts = list(ring.coords)[:-1]
                for k in range(len(pts)):
                    (u0, zz0), (u1, zz1) = pts[k], pts[(k + 1) % len(pts)]
                    eu, ez = u1 - u0, zz1 - zz0
                    L = math.hypot(eu, ez)
                    if L < 1e-6:
                        continue
                    nu, nz = ez / L, -eu / L                 # right of the edge, in (along, up)
                    mu, mz = (u0 + u1) / 2, (zz0 + zz1) / 2
                    if pg.contains(Point(mu + nu * 0.002, mz + nz * 0.002)):
                        nu, nz = -nu, -nz
                    A, B = p3(u0, zz0), p3(u1, zz1)
                    Ab, Bb = p3(u0, zz0, depth), p3(u1, zz1, depth)
                    o = np.array(p3(mu + nu * 0.01, mz + nz * 0.01)) - np.array(p3(mu, mz))
                    nrm = np.cross(np.array(B) - np.array(A), np.array(Ab) - np.array(A))
                    quad = [A, B, Bb, Ab] if float(np.dot(nrm, o)) > 0 else [B, A, Ab, Bb]
                    g.poly(side, quad, SOLID_UV)


def _hedge(sv, base):
    """The planters' plant height at distance sv along the front: a smooth, uneven top."""
    # round 18d PC check: two sines read as a row of identical mounds from above; incommensurate waves plus a little
    # per-metre jitter give an uneven top
    jit = (math.sin(math.floor(sv * 1.7) * 12.9898) * 43758.5453) % 1.0
    return base + 0.22 * math.sin(sv * 0.71 + 1.3) + 0.16 * math.sin(sv * 1.93 + 0.4) + 0.1 * math.sin(sv * 4.37) + 0.12 * (jit - 0.5)


def _hang(sv):
    """How far the planters' plants spill down over the lip at distance sv along the front (round 18f)."""
    jit = (math.sin(math.floor(sv * 2.3) * 78.233) * 43758.5453) % 1.0
    return 0.18 + 0.14 * math.sin(sv * 1.37 + 0.6) + 0.08 * math.sin(sv * 3.11) + 0.16 * jit


def stadium_square(g):
    from shapely.geometry import Polygon as _P
    g.lift = 0.0
    Z = SQ_Z
    P, s, N, brg = _square_line()
    i_c = int(np.argmin(np.abs(brg - SQ_C)))
    sc = s[i_c]
    u = (s - sc) / SQ_HALF
    opening = np.abs(u) < 1.0
    recess = np.where(opening, SQ_SHOP_D + 5.0 * np.sqrt(np.clip(1 - u * u, 0, 1)), SQ_SHOP_D)
    # round 18b (independent review): the balcony stands well back, 4 m in at columns 2 and 3 (the slab's angled
    # ends) to 9 m at the middle, behind the atrium's columns, as in the straight-on photo
    lip = np.where(opening, recess - 3.0, 0.0)
    # round 19 (pro/f3104): west of column 1 the slab's lip carries no planter (a plain faceted band over Gate 1)
    S_PLANT = s[int(np.argmax(opening))] - 7.5

    def at(i, d):
        return P[i] + N[i] * d

    def quad(mat, i, d0, z0, d1, z1, uv0=0.0):
        """A face along the front between samples i and i+1, from (d0, z0) to (d1, z1) on each; faces outward
        (towards the plaza) when d0 >= d1 or z1 > z0 on a vertical run."""
        a0, b0, a1, b1 = at(i, d0), at(i + 1, d0), at(i, d1), at(i + 1, d1)
        L = float(np.linalg.norm(P[i + 1] - P[i]))
        g.poly(mat, [(a0[0], a0[1], z0), (b0[0], b0[1], z0), (b1[0], b1[1], z1), (a1[0], a1[1], z1)],
               [(s[i], z0), (s[i] + L, z0), (s[i] + L, z1), (s[i], z1)])

    def quad_r(mat, i, d, z0, z1):
        """A vertical face at setback d facing the plaza (the outward normal is -N)."""
        quad(mat, i, d, z0, d, z1)

    for i in range(len(P) - 1):
        op = opening[i] and opening[i + 1]
        # main glass, leaning out, and the roof's dark fascia over it
        quad("sq_glass", i, SQ_LEAN, Z["glass"], 0.0, Z["roof"])
        quad_r("sq_band", i, 0.0, Z["roof"], Z["fascia"])
        quad("sq_band", i, 0.0, Z["fascia"], 0.5, Z["fascia"])
        quad_r("sq_band", i, SQ_LEAN, Z["band"], Z["glass"])
        if op:
            # the atrium: the slab's lip curves back in an oval (8 m deep at the middle) as a balcony with its
            # planter and a glass balustrade; ceiling at the band; glazing on the back wall on both levels
            D0, D1 = recess[i], recess[i + 1]
            E0, E1 = lip[i], lip[i + 1]
            a0, b0 = at(i, SQ_LEAN), at(i + 1, SQ_LEAN)
            a1, b1 = at(i, D0), at(i + 1, D1)
            g.poly("sq_ceiling", [(a0[0], a0[1], Z["band"] - 1.5), (a1[0], a1[1], Z["band"] - 1.5), (b1[0], b1[1], Z["band"] - 1.5), (b0[0], b0[1], Z["band"] - 1.5)])
            # round 18c (daytime photo): over the entrance the canopy's edge is a deep champagne band, about 1.5 m, its
            # foot level with the planters' tops either side; its underside is the lit ceiling (above)
            quad_r("sq_band", i, SQ_LEAN, Z["band"] - 1.5, Z["band"])
            for z0_, z1_, m_ in ((PLAZA_Z, Z["soffit"], "sq_shop"), (Z["slab"], Z["band"], "sq_glass_lo")):
                g.poly(m_, [(a1[0], a1[1], z0_), (b1[0], b1[1], z0_), (b1[0], b1[1], z1_), (a1[0], a1[1], z1_)],
                       [(s[i], z0_), (s[i + 1], z0_), (s[i + 1], z1_), (s[i], z1_)])
            e0, e1 = at(i, E0), at(i + 1, E1)
            g.poly("sq_slab", [(e0[0], e0[1], Z["soffit"]), (e1[0], e1[1], Z["soffit"]), (e1[0], e1[1], Z["slab"] + 0.5), (e0[0], e0[1], Z["slab"] + 0.5)])
            g.poly("plaza_pave", [(e0[0], e0[1], Z["slab"]), (e1[0], e1[1], Z["slab"]), (b1[0], b1[1], Z["slab"]), (a1[0], a1[1], Z["slab"])])
            f0, f1 = at(i, E0 + 1.4), at(i + 1, E1 + 1.4)
            h0, h1 = at(i, E0 + 0.15), at(i + 1, E1 + 0.15)
            zt0, zt1 = Z["slab"] + 0.5 + _hedge(s[i], 0.75), Z["slab"] + 0.5 + _hedge(s[i + 1], 0.75)
            # round 18f: a rounded top (front and back edges lower than a crest along the middle), shaded as one mass (18h: each corner's soft centre is its own, so the pieces join without the streaks 18f's per-piece centres drew; 18g's flat faces turned the face away from the light, near black)
            m0, m1 = at(i, E0 + 0.75), at(i + 1, E1 + 0.75)
            S0, S1 = (m0[0], m0[1], Z["slab"] - 0.3), (m1[0], m1[1], Z["slab"] - 0.3)
            g.poly("sq_hedge_leaf", [(h0[0], h0[1], Z["slab"] + 0.5), (h1[0], h1[1], Z["slab"] + 0.5), (h1[0], h1[1], zt1 - 0.18), (h0[0], h0[1], zt0 - 0.18)],
                   [(s[i], Z["slab"] + 0.5), (s[i + 1], Z["slab"] + 0.5), (s[i + 1], zt1 - 0.18), (s[i], zt0 - 0.18)], soft_pts=[S0, S1, S1, S0])
            g.poly("sq_hedge_leaf", [(h0[0], h0[1], zt0 - 0.18), (h1[0], h1[1], zt1 - 0.18), (m1[0], m1[1], zt1), (m0[0], m0[1], zt0)],
                   [(s[i], 0.0), (s[i + 1], 0.0), (s[i + 1], 0.62), (s[i], 0.62)], soft_pts=[S0, S1, S1, S0])
            g.poly("sq_hedge_leaf", [(m0[0], m0[1], zt0), (m1[0], m1[1], zt1), (f1[0], f1[1], zt1 - 0.1), (f0[0], f0[1], zt0 - 0.1)],
                   [(s[i], 0.62), (s[i + 1], 0.62), (s[i + 1], 1.27), (s[i], 1.27)], soft_pts=[S0, S1, S1, S0])
            k0, k1 = at(i, E0 + 1.7), at(i + 1, E1 + 1.7)
            g.poly("bridge_glass", [(k0[0], k0[1], Z["slab"]), (k1[0], k1[1], Z["slab"]), (k1[0], k1[1], Z["slab"] + 1.1), (k0[0], k0[1], Z["slab"] + 1.1)])
            # the LED ribbon, hung 2 m behind the columns' line between columns 2 and 3 (shown off)
            # the LED ribbon (shown off): a thin band on the balcony's lip, its middle panel raised (round 18b)
            if abs(u[i]) < 0.93 and abs(u[i + 1]) < 0.93:
                # one joined strip (PC check 28 Nov: per-segment pieces left pale slivers and a ragged end)
                r0, r1 = at(i, E0 - 0.06), at(i + 1, E1 - 0.06)
                t0 = 13.6 if abs(u[i]) < 0.25 else Z["soffit"]
                t1 = 13.6 if abs(u[i + 1]) < 0.25 else Z["soffit"]
                g.poly("sq_screen", [(r0[0], r0[1], 11.4), (r1[0], r1[1], 11.4), (r1[0], r1[1], t1), (r0[0], r0[1], t0)])
        else:
            # lower storey set back, its ceiling and floor; the slab's lip, its planter and its soffit; shopfronts
            quad_r("sq_glass_lo", i, SQ_LO_D, Z["slab"], Z["band"])
            quad("sq_fascia", i, SQ_LEAN, Z["band"], SQ_LO_D, Z["band"])
            quad("plaza_pave", i, SQ_LO_D, Z["slab"], 0.0, Z["slab"])
            if s[i] < S_PLANT - 0.3:
                # round 19 (pro/f3104, review): over Gate 1 the slab's edge is a band of pale silver panels canted out
                # at the foot, catching the light from below, not a vertical slab face; both windings so it shows
                # whichever way the samples run
                for d0_, z0_, d1_, z1_ in ((1.0, Z["slab"] + 0.5, 0.0, Z["soffit"]), (0.0, Z["soffit"], 1.0, Z["slab"] + 0.5)):
                    a0_, b0_, a1_, b1_ = at(i, d0_), at(i + 1, d0_), at(i, d1_), at(i + 1, d1_)
                    g.poly("g1_facet", [(a0_[0], a0_[1], z0_), (b0_[0], b0_[1], z0_), (b1_[0], b1_[1], z1_), (a1_[0], a1_[1], z1_)],
                           [(s[i], 0.0), (s[i + 1], 0.0), (s[i + 1], 2.6), (s[i], 2.6)])
            else:
                quad_r("sq_slab", i, 0.0, Z["soffit"], Z["slab"])
                quad_r("sq_slab", i, 0.0, Z["slab"], Z["slab"] + 0.5)
            if s[i] >= S_PLANT - 0.3:
                # round 18c (daytime photo): the planters are thick with plants, about 1.2 m, spilling over the lip
                # PC check 28 Nov: a height per segment read as stepped boxes; the top now runs smoothly between samples
                p0, p1, q0, q1 = at(i, -0.35), at(i + 1, -0.35), at(i, 1.8), at(i + 1, 1.8)
                zt0, zt1 = Z["slab"] + 0.5 + _hedge(s[i], 1.15), Z["slab"] + 0.5 + _hedge(s[i + 1], 1.15)
                # round 18f (PC check: smooth low mounds): the plants spill unevenly down over the lip, and the top is rounded
                # (lower at its front and back than along a crest), shaded as one mass (18h: each corner's soft centre is its own, so the pieces join without the streaks 18f's per-piece centres drew; 18g's flat faces turned the face away from the light, near black)
                zb0, zb1 = Z["slab"] - 0.1 - _hang(s[i]), Z["slab"] - 0.1 - _hang(s[i + 1])
                c0, c1 = at(i, 0.6), at(i + 1, 0.6)
                S0, S1 = (c0[0], c0[1], Z["slab"] - 0.4), (c1[0], c1[1], Z["slab"] - 0.4)
                g.poly("sq_hedge_leaf", [(p0[0], p0[1], zb0), (p1[0], p1[1], zb1), (p1[0], p1[1], zt1 - 0.22), (p0[0], p0[1], zt0 - 0.22)],
                       [(s[i], zb0), (s[i + 1], zb1), (s[i + 1], zt1 - 0.22), (s[i], zt0 - 0.22)], soft_pts=[S0, S1, S1, S0])
                g.poly("sq_hedge_leaf", [(p0[0], p0[1], zt0 - 0.22), (p1[0], p1[1], zt1 - 0.22), (c1[0], c1[1], zt1), (c0[0], c0[1], zt0)],
                       [(s[i], 0.0), (s[i + 1], 0.0), (s[i + 1], 1.0), (s[i], 1.0)], soft_pts=[S0, S1, S1, S0])
                g.poly("sq_hedge_leaf", [(c0[0], c0[1], zt0), (c1[0], c1[1], zt1), (q1[0], q1[1], zt1 - 0.12), (q0[0], q0[1], zt0 - 0.12)],
                       [(s[i], 1.0), (s[i + 1], 1.0), (s[i + 1], 2.2), (s[i], 2.2)], soft_pts=[S0, S1, S1, S0])
                g.poly("sq_hedge_leaf", [(q0[0], q0[1], zt0 - 0.12), (q1[0], q1[1], zt1 - 0.12), (q1[0], q1[1], Z["slab"] + 0.2), (q0[0], q0[1], Z["slab"] + 0.2)],
                       [(s[i], zt0 - 0.12), (s[i + 1], zt1 - 0.12), (s[i + 1], Z["slab"] + 0.2), (s[i], Z["slab"] + 0.2)], soft_pts=[S0, S1, S1, S0])
            quad_r("sq_shop", i, SQ_SHOP_D, PLAZA_Z, Z["soffit"])
    # the atrium's ends: the lower storey's glass steps back to the atrium's back wall, and the slab's lip turns in
    # at an angle from the front to the balcony (round 18b)
    for k, kk in ((int(np.argmax(opening)), int(np.argmax(opening)) - 1),
                  (len(opening) - 1 - int(np.argmax(opening[::-1])), len(opening) - int(np.argmax(opening[::-1])))):
        a, b = at(k, SQ_LO_D), at(k, recess[k])
        g.poly("sq_glass_lo", [(a[0], a[1], Z["slab"]), (b[0], b[1], Z["slab"]), (b[0], b[1], Z["band"]), (a[0], a[1], Z["band"])])
        f_, l_ = at(kk, 0.0), at(k, lip[k])
        g.poly("sq_slab", [(f_[0], f_[1], Z["soffit"]), (l_[0], l_[1], Z["soffit"]), (l_[0], l_[1], Z["slab"] + 0.5), (f_[0], f_[1], Z["slab"] + 0.5)])
        tri_in = at(kk, SQ_LO_D)
        g.poly("plaza_pave", [(f_[0], f_[1], Z["slab"]), (l_[0], l_[1], Z["slab"]), (tri_in[0], tri_in[1], Z["slab"])])
    # mullions every SQ_BAY on the main glass, each with a strip on its face; D6: the photo's mullions are broad silver
    # frames, not thin poles (PC check 4: 0.2 m faces read 1.5x the photo's, so 0.13 m)
    for sm in np.arange(s[0] + SQ_BAY / 2, s[-1], SQ_BAY):
        i = min(int(np.searchsorted(s, sm)), len(P) - 2)
        f = (sm - s[i]) / max(1e-6, s[i + 1] - s[i])
        q = P[i] + (P[i + 1] - P[i]) * f
        nn = N[i]; t = np.array((nn[1], -nn[0]))
        for mat, w, dep, out in (("sq_mullion", 0.13, 0.30, 0.0), ("sq_red", 0.09, 0.02, 0.32)):
            for zz0, zz1, d0, d1 in ((Z["glass"], Z["roof"], SQ_LEAN, 0.0),) + (((Z["slab"], Z["band"], SQ_LO_D, SQ_LO_D),) if not opening[i] and mat == "sq_mullion" else ()):
                fa, fb = q + nn * d0 - nn * (out), q + nn * d1 - nn * (out)
                ring0 = [fa - t * w / 2, fa + t * w / 2, fa + t * w / 2 + nn * dep * (-1), fa - t * w / 2 + nn * dep * (-1)]
                ring1 = [fb - t * w / 2, fb + t * w / 2, fb + t * w / 2 + nn * dep * (-1), fb - t * w / 2 + nn * dep * (-1)]
                for j in range(4):
                    A0, B0, A1, B1 = ring0[j], ring0[(j + 1) % 4], ring1[j], ring1[(j + 1) % 4]
                    g.poly(mat, [(A0[0], A0[1], zz0), (B0[0], B0[1], zz0), (B1[0], B1[1], zz1), (A1[0], A1[1], zz1)])
    # the columns: round, silver, 1.5 m across, about every 13 m along the slab's lip (svb4); 2 and 3 flank the entrance
    i2 = int(np.argmax(opening)); i3 = len(opening) - 1 - int(np.argmax(opening[::-1]))
    cols = [(i2, "2"), (i3, "3")]
    # round 19 (Gate 1, pro/f3104): west of column 2 the photo shows column 1, a "GUEST SERVICES" column and a "TICKET BOX"
    # column before the west end, closer than svb4's 13 m further east: 7.5 m apart (an estimate: the photo is oblique
    # and the front only runs about 22 m west of column 2)
    G1_COLS = [(7.5, "1"), (15.0, "gs"), (21.0, "tb")]
    for dk, lab in G1_COLS:
        sm = max(s[i2] - dk, s[0] + 1.2)
        cols.append((int(np.searchsorted(s, sm)), lab))
    print("Gate 1 columns at", [round(float(s[i2] - dk), 1) for dk, _ in G1_COLS], "front from", round(float(s[0]), 1), "col 2", round(float(s[i2]), 1))
    for sm in list(np.arange(s[i3] + 13.0, s[-1] - 3.0, 13.0)):
        cols.append((int(np.searchsorted(s, sm)), None))
    for i, num in cols:
        c = at(i, 1.6)
        n_ = 16
        ringc = cylinder_ring(c, 0.75, n_)
        out = -N[i]
        for j in range(n_):
            A, B = ringc[j], ringc[(j + 1) % n_]
            mid = (np.array(A) + np.array(B)) / 2 - c
            front = float(np.dot(mid / np.linalg.norm(mid), out)) > 0.70
            if num and front:
                zl, zh = (11.0, 12.5) if num in ("1", "2", "3") else (10.6, 12.6)
                g.poly("sq_column", [(A[0], A[1], PLAZA_Z), (B[0], B[1], PLAZA_Z), (B[0], B[1], zl), (A[0], A[1], zl)], axis=c)
                g.poly("sq_column", [(A[0], A[1], zh), (B[0], B[1], zh), (B[0], B[1], Z["soffit"]), (A[0], A[1], Z["soffit"])], axis=c)
                # the numeral band: u across the front faces, so the numeral sits centred on the column's face
                ang_a = math.atan2(A[1] - c[1], A[0] - c[0]); ang_b = math.atan2(B[1] - c[1], B[0] - c[0])
                ao = math.atan2(out[1], out[0])
                ua = 0.66 + ((ang_a - ao + math.pi) % (2 * math.pi) - math.pi) * 0.75
                ub = 0.66 + ((ang_b - ao + math.pi) % (2 * math.pi) - math.pi) * 0.75
                if num in ("1", "2", "3"):
                    g.poly("lm_sign_sq_num" + num, [(A[0], A[1], 11.0), (B[0], B[1], 11.0), (B[0], B[1], 12.5), (A[0], A[1], 12.5)],
                           [(ua, 0.0), (ub, 0.0), (ub, 1.1), (ua, 1.1)], axis=c)
                else:
                    g.poly("lm_sign_sq_" + num, [(A[0], A[1], zl), (B[0], B[1], zl), (B[0], B[1], zh), (A[0], A[1], zh)],
                           [(ua, 0.0), (ub, 0.0), (ub, 2.0), (ua, 2.0)], axis=c)
            else:
                g.poly("sq_column", [(A[0], A[1], PLAZA_Z), (B[0], B[1], PLAZA_Z), (B[0], B[1], Z["soffit"]), (A[0], A[1], Z["soffit"])], axis=c)
    # the atrium's inner columns, ground to ceiling, 2 m in front of the balcony's lip
    for uu in (-0.66, -0.33, 0.0, 0.33, 0.66):
        i = int(np.argmin(np.abs(u - uu)))
        ci = at(i, lip[i] - 2.0)
        rc = cylinder_ring(ci, 0.65, 16)
        for j in range(16):
            A, B = rc[j], rc[(j + 1) % 16]
            g.poly("sq_column", [(A[0], A[1], PLAZA_Z), (B[0], B[1], PLAZA_Z), (B[0], B[1], Z["band"]), (A[0], A[1], Z["band"])], axis=ci)
    # the sign on the glass, from 1.5 m east of column 3: MARVEL's red box 7.2 x 2.6 m, then STADIUM 1.9 m letters
    i0 = int(np.searchsorted(s, s[i3] + 1.5))
    i1 = int(np.searchsorted(s, s[i3] + 1.5 + 7.2))
    a, b = at(i0, 0.05) - 0 * N[i0], at(i1, 0.05)
    t = (b - a) / np.linalg.norm(b - a)
    a = a - N[i0] * 0.85; b = a + t * 7.2   # PC checks 28 Nov: 0.25 and 0.65 left fins crossing (the front curves)
    g.poly("lm_sign_sq_marvel", [(a[0], a[1], 21.2), (b[0], b[1], 21.2), (b[0], b[1], 23.8), (a[0], a[1], 23.8)],
           [(0, 0), (7.2, 0), (7.2, 2.6), (0, 2.6)])
    nb_ = N[i0] * 0.08
    g.poly("steel_dark", [(b[0] + nb_[0], b[1] + nb_[1], 21.2), (a[0] + nb_[0], a[1] + nb_[1], 21.2),
                          (a[0] + nb_[0], a[1] + nb_[1], 23.8), (b[0] + nb_[0], b[1] + nb_[1], 23.8)])
    # PC check 29 Nov: the real box is a deep red box, not a panel; its sides run 0.15 m back
    bd = N[i0] * 0.15   # 0.3 m met the leaning mullions behind it (grey dashes along the lip)
    a2, b2 = a + bd, b + bd
    # D6: the faces run 1 cm past the front (an overlap, not a shared edge), and the box is closed behind, so a hair
    # crack never shows what is behind it
    ov = -N[i0] * 0.01
    af, bf = a + ov, b + ov
    for (p0, p1) in ((a2, af), (bf, b2)):
        g.poly("lm_sign_sq_side", [(p0[0], p0[1], 21.2), (p1[0], p1[1], 21.2), (p1[0], p1[1], 23.8), (p0[0], p0[1], 23.8)], SOLID_UV)
    g.poly("lm_sign_sq_side", [(af[0], af[1], 23.8), (bf[0], bf[1], 23.8), (b2[0], b2[1], 23.8), (a2[0], a2[1], 23.8)], SOLID_UV)
    g.poly("lm_sign_sq_side", [(a2[0], a2[1], 21.2), (b2[0], b2[1], 21.2), (bf[0], bf[1], 21.2), (af[0], af[1], 21.2)], SOLID_UV)
    g.poly("lm_sign_sq_side", [(a2[0], a2[1], 21.2), (b2[0], b2[1], 21.2), (b2[0], b2[1], 23.8), (a2[0], a2[1], 23.8)], SOLID_UV)   # seen from in front, inside the box
    # its white letters stand 0.1 m proud of the red face, over the same letters on the board
    mw = 2.3 * 953 / 343
    la = a + t * (7.2 - mw) / 2 - N[i0] * 0.1
    _letter_solid(g, "lm_sign_sq_letters", "MARVEL", 21.2 + (2.6 - 2.3) / 2, 2.3, mw,
                  lambda dist: la + t * dist, 0.1, "lm_sign_sq_lside", lambda dist, d: la + t * dist + N[i0] * d)
    # the letters follow the curved front 0.8 m out (round 18d PC check: on a straight chord the middle letters fell
    # behind the fins' tops, which stand 0.34 m out)
    def _front(sv, d):
        k = min(max(int(np.searchsorted(s, sv)) - 1, 0), len(P) - 2)
        f = (sv - s[k]) / max(1e-6, s[k + 1] - s[k])
        nn = N[k] + (N[k + 1] - N[k]) * f
        return P[k] + (P[k + 1] - P[k]) * f + nn / np.linalg.norm(nn) * d
    s_let = s[i3] + 1.5 + 7.2 + 0.6
    _letter_solid(g, "lm_sign_sq_letters", "STADIUM", 21.55, 1.9, 8.7,
                  lambda dist: _front(s_let + dist, -0.8), 0.25, "lm_sign_sq_sside", lambda dist, d: _front(s_let + dist, -0.8 + d))
    # D6: the letters stand on a silver rail along their foot (2024-25 day photo: a thin bar shows under and between them)
    for k_ in range(15):
        sa, sb = s_let - 0.1 + 8.9 * k_ / 15, s_let - 0.1 + 8.9 * (k_ + 1) / 15
        fa, fb, ka, kb = _front(sa, -0.55), _front(sb, -0.55), _front(sa, -0.43), _front(sb, -0.43)
        g.poly("sq_mullion", [(fa[0], fa[1], 21.43), (fb[0], fb[1], 21.43), (fb[0], fb[1], 21.58), (fa[0], fa[1], 21.58)])
        # its underside bevelled up to the back (PC check 5: a flat underside rendered near black, the photo's is grey)
        g.poly("sq_mullion", [(ka[0], ka[1], 21.55), (kb[0], kb[1], 21.55), (fb[0], fb[1], 21.43), (fa[0], fa[1], 21.43)])
        g.poly("sq_mullion", [(fa[0], fa[1], 21.58), (fb[0], fb[1], 21.58), (kb[0], kb[1], 21.58), (ka[0], ka[1], 21.58)])
    # No walk-in board here (person, 29 Nov: "remove the sign"; "i never asked for it to go where you put it"). The
    # 27 Nov ask was a board for a menu shot posed somewhere else; real photos show only the high sign. Do not restore.
    def at_s(sv, d):
        i = min(max(int(np.searchsorted(s, sv)) - 1, 0), len(P) - 2)
        f = (sv - s[i]) / max(1e-6, s[i + 1] - s[i])
        nn = N[i] + (N[i + 1] - N[i]) * f
        nn = nn / np.linalg.norm(nn)
        return P[i] + (P[i + 1] - P[i]) * f + nn * d

    # round 19: the "GATE 1" panel on the shopfront wall between the ticket-box and guest-services columns (pro/f3104),
    # over the doors, its top at the soffit's lit band
    sg1 = s[i2] - 17.0
    a0, b0 = at_s(sg1 - 1.8, SQ_SHOP_D - 0.12), at_s(sg1 + 1.8, SQ_SHOP_D - 0.12)
    g.poly("lm_sign_sq_gate1", [(a0[0], a0[1], PLAZA_Z + 2.75), (b0[0], b0[1], PLAZA_Z + 2.75), (b0[0], b0[1], PLAZA_Z + 3.65),
                                (a0[0], a0[1], PLAZA_Z + 3.65)], [(0.0, 0.0), (3.6, 0.0), (3.6, 0.9), (0.0, 0.9)])
    # the west end (round 19, pro/f3104): not glass but a solid end clad in tall pale champagne panels, leaning out to the
    # roof as the glass does, over a ground floor of beige stone set back under a lit soffit, with the ticket box's dark
    # glazing (TICKET BOX in white, three screens over it) at its south end. It replaces round 18's glass and shops here.
    w0, w1 = POD_IN[-1], POD_OUT[0]
    tw_ = np.array(w1) - np.array(w0); Lw = float(np.linalg.norm(tw_)); tw_ /= Lw
    nw_ = np.array((tw_[1], -tw_[0]))          # outward (west)
    W = lambda sv, d: np.array(w0) + tw_ * sv - nw_ * d   # d: inward from the end's line
    SET = 1.6
    g.wall("g1_stone", tuple(W(0.0, SET)), tuple(W(Lw, SET)), PLAZA_Z, Z["soffit"])
    a_, b_ = W(0.0, 0.0), W(Lw, 0.0); c_, d_ = W(Lw, SET), W(0.0, SET)
    g.poly("sq_soffit", [(a_[0], a_[1], Z["soffit"]), (d_[0], d_[1], Z["soffit"]), (c_[0], c_[1], Z["soffit"]), (b_[0], b_[1], Z["soffit"])])
    # the ticket box: 4.4 m of dark glazing from 1.8 m in from the south corner, 0.05 m proud of the stone
    t0, t1 = Lw - 6.2, Lw - 1.8
    pa, pb = W(t0, SET - 0.05), W(t1, SET - 0.05)
    g.poly("g1_tb_dark", [(pa[0], pa[1], PLAZA_Z), (pb[0], pb[1], PLAZA_Z), (pb[0], pb[1], PLAZA_Z + 3.9), (pa[0], pa[1], PLAZA_Z + 3.9)])
    pa, pb = W(t0, SET - 0.08), W(t1, SET - 0.08)
    g.poly("lm_sign_sq_tbtext", [(pa[0], pa[1], PLAZA_Z + 2.2), (pb[0], pb[1], PLAZA_Z + 2.2), (pb[0], pb[1], PLAZA_Z + 2.7), (pa[0], pa[1], PLAZA_Z + 2.7)],
           [(0.0, 0.0), (4.4, 0.0), (4.4, 0.5), (0.0, 0.5)])
    for k in range(3):
        q0, q1 = W(t0 + 0.35 + 1.3 * k, SET - 0.1), W(t0 + 0.35 + 1.3 * k + 1.15, SET - 0.1)
        g.poly("g1_screen", [(q0[0], q0[1], PLAZA_Z + 3.0), (q1[0], q1[1], PLAZA_Z + 3.0), (q1[0], q1[1], PLAZA_Z + 3.65), (q0[0], q0[1], PLAZA_Z + 3.65)])
    # the clad end, from the soffit up, leaning out SQ_LEAN to the fascia
    fa, fb = W(0.0, SQ_LEAN), W(Lw, SQ_LEAN)
    g.poly("g1_clad", [(fa[0], fa[1], Z["soffit"]), (fb[0], fb[1], Z["soffit"]), (b_[0], b_[1], Z["fascia"]), (a_[0], a_[1], Z["fascia"])],
           [(0.0, Z["soffit"]), (Lw, Z["soffit"]), (Lw, Z["fascia"]), (0.0, Z["fascia"])])
    print("Stadium Square: entrance centre", tuple(np.round(P[i_c], 1)), "columns 2/3 at bearings",
          round(float(brg[i2]), 1), round(float(brg[i3]), 1))
    return P


def south_podium(g):
    """The glass podium on columns round the stadium's south end (Google Earth pod_a-d, pod_top, pk_c): a storey of
    dark reflective glass between white bands, 15-23.5 m, standing out over the plaza on slim white columns; on its
    white roof four louvred plant boxes, a barrel-vaulted skylight of seven vaults, a louvred shed, two small
    skylights and a louvred plant yard; and, on the roof edge facing the plaza, the MARVEL STADIUM board the person
    asked for (not in Google Earth: the walk-in spot for the menu scene)."""
    from shapely.geometry import Polygon as _P, Point as _Pt
    from shapely.geometry import Polygon as _P2
    g.lift = 0.0
    zs, zg0, zg1, zr = POD_Z
    # round 18: the front is Stadium Square's (stadium_square, above); the roof follows its rounded line
    front = stadium_square(g)
    # PC check 5: on the front line the roof's edge stood 0.3 m out through the leaning glass at 23.5 m and showed as
    # a dark bar across it (the photo's glass runs clear to the fascia); the roof stops 0.5 m behind the front instead
    P_, s_, N_, b_ = _square_line()
    roof_front = [tuple(np.asarray(q) + N_[min(int(np.argmin(np.linalg.norm(P_ - np.asarray(q), axis=1))), len(N_) - 1)] * 0.5)
                  for q in front]   # 0.5 m: under the top band (0.5 m deep), behind the glass (0.28 m in at 23.5 m)
    ring = [tuple(q) for q in front] + POD_IN
    a_ = sum(ring[i][0] * ring[(i + 1) % len(ring)][1] - ring[(i + 1) % len(ring)][0] * ring[i][1] for i in range(len(ring)))
    assert a_ > 0, "podium ring must run counter-clockwise"
    g.cap("podium_roof", roof_front + POD_IN, zr)
    # the soffit under the slab, less the oval void in front of the atrium's balcony (its ceiling is at the band)
    P, s, N, brg = _square_line()
    u = (s - s[int(np.argmin(np.abs(brg - SQ_C)))]) / SQ_HALF
    op = np.where(np.abs(u) < 1.0)[0]
    back = [tuple(P[i] + N[i] * (SQ_SHOP_D - 3.0 + 5.0 * math.sqrt(max(0.0, 1 - u[i] ** 2)))) for i in op]
    hole = _P([tuple(P[i]) for i in op] + back[::-1]).buffer(0)
    sof = _P2(ring).buffer(0).difference(hole)
    if sof.geom_type == "MultiPolygon":
        sof = max(sof.geoms, key=lambda q: q.area)
    g.cap("sq_soffit", ccw(list(sof.exterior.coords)[:-1]), SQ_Z["soffit"], up=False)
    out_line = [ring[-1]] + [tuple(q) for q in front]
    P = _P(ring)
    # roof: four louvred plant boxes 6.3 m square to 26.4 (picks), along the inner edge
    for c in ((34.7, -122.0), (42.4, -120.0), (49.9, -117.5), (57.5, -113.7)):
        sq = _rect(c, 6.3, 6.3, math.radians(20.0))
        g.prism(sq, zr, 26.4, "plant_louvre", top=None)
        g.poly("fan_top", [(q[0], q[1], 26.4) for q in sq], [(0.0, 0.0), (6.3, 0.0), (6.3, 6.3), (0.0, 6.3)])
    # the barrel-vaulted skylight: 30 x 11 m, seven vaults rising 1.6 m, on a 0.4 m white upstand
    C, ang = np.array((50.5, -130.0)), math.radians(21.5)
    ax, bx = np.array((math.cos(ang), math.sin(ang))), np.array((-math.sin(ang), math.cos(ang)))
    g.prism(_rect(C, 30.6, 11.4, ang), zr, zr + 0.4, "white_band", top="white_band")
    z0 = zr + 0.4
    for k in range(7):
        ck = C + ax * (k - 3) * (30.0 / 7)
        r = 15.0 / 7
        arc = [(ck + ax * r * math.cos(t), z0 + 1.6 * math.sin(t)) for t in np.linspace(0, math.pi, 9)]
        for j in range(len(arc) - 1):
            (p0, h0), (p1, h1) = arc[j], arc[j + 1]
            A, B = p0 - bx * 5.5, p1 - bx * 5.5
            Cc, D = p1 + bx * 5.5, p0 + bx * 5.5
            g.poly("skylight", [(*A, h0), (*B, h1), (*Cc, h1), (*D, h0)])
        for sgn in (-1, 1):
            g.poly("skylight", [(*(p + bx * 5.5 * sgn), h) for p, h in (arc if sgn > 0 else arc[::-1])])
        strut(g, "white_band", (*(ck + ax * r - bx * 5.5), z0), (*(ck + ax * r + bx * 5.5), z0), 0.25)
    # the louvred shed (11 x 14 m, 2 m) and two small glazed lights
    g.prism(_rect((10.7, -135.9), 11.0, 14.0, math.radians(3.0)), zr, zr + 2.0, "plant_louvre", top="roof_grey")
    for c, w, d, a in (((21.2, -138.9), 4.0, 3.0, 3.0), ((76.7, -112.5), 5.0, 5.0, 30.0)):
        g.prism(_rect(c, w, d, math.radians(a)), zr, zr + 0.5, "steel", top="atrium_glass")
    # the louvred plant yard (about 20 m square, walls to 25.5) with its units inside
    yard = _rect((88.5, -106.7), 20.0, 20.0, math.radians(35.0))
    yin = [tuple(q) for q in inset(ccw(yard), 0.2)]
    for i in range(4):
        g.wall("plant_louvre", yard[i], yard[(i + 1) % 4], zr, 25.5)
        g.wall("plant_louvre", yin[(i + 1) % 4], yin[i], zr, 25.5)
    for dx, dy in ((-5, -4), (4, -5), (-4, 5), (5, 4)):
        c = (88.5 + dx, -106.7 + dy)
        g.prism(_rect(c, 4.0, 2.4, math.radians(35.0)), zr, zr + 1.6, "steel", top="roof_grey")
        g.prism(cylinder_ring(c, 0.8, 10), zr + 1.6, zr + 1.9, "steel_dark", top="roof_dark")
    # round 16b (coordinator, 28 Nov, under the realism rules): the round-14 MARVEL STADIUM board on the podium's
    # front is gone. No recent photo shows a lettered board on the south frontage (venue, ByDesign and Grimshaw
    # pages checked), and a detail we cannot verify is left out. sign_board() stays for a board a photo confirms.
    # plaza: banner poles and light poles along the podium's front (pod_c: tall thin poles, about 10 m)
    line = _offset_line(out_line, -6.0)
    pts, _ = _resample(line, 14.0)
    for k, q in enumerate(pts[1:-1]):
        # round 18: none in front of the entrance (Grimshaw's 2024 photo straight on shows the plaza clear for
        # about 25 m either side of its centre; austadiums' March 2024 photo shows poles further east)
        if abs(math.degrees(math.atan2(q[0], q[1])) % 360 - SQ_C) < 10.0:
            continue
        if q[0] < 8.0:
            continue   # round 19: pro/f3104 shows the forecourt west of column 1 (Gate 1) clear of poles
        column(g, q, PLAZA_Z, PLAZA_Z + 10.0, r=0.1, mat="steel", n=6)
        if k % 2:
            g.prism(_rect((q[0] + 0.5, q[1]), 0.9, 0.05, 0.0), PLAZA_Z + 6.0, PLAZA_Z + 9.6, "mast_red", top=None)
        else:
            g.prism(_rect((q[0], q[1]), 0.8, 0.5, 0.0), PLAZA_Z + 9.8, PLAZA_Z + 10.1, "steel_dark", top="steel_dark",
                    bottom="white_band")


def garden_block(g):
    """The low block between 720 Bourke and NAB at the footbridge's west end (OpenStreetMap 1499822179, Google Earth
    br_b, br_top): a raised garden, lawn and trees behind a parapet at about the footbridge's level, over a dark glazed
    ground floor. surrounds.py had it as a short glass box well under the bridge (the "stray sliver")."""
    ring = [(215.6, -132.0), (202.3, -133.5), (180.5, -136.6), (180.3, -141.7), (182.0, -142.0), (184.1, -143.2),
            (185.1, -144.9), (185.3, -147.8), (185.4, -159.2), (185.2, -162.0), (184.5, -164.1), (182.8, -166.4),
            (222.8, -151.3), (225.2, -146.4), (232.8, -145.7), (232.3, -144.4), (227.4, -141.0)]
    ring = ccw(ring)
    zb = land.base(ring)
    g.lift = 0.0
    g.prism(ring, zb, zb + 4.5, "podium_glass", top=None)
    g.prism(ring, zb + 4.5, 11.4, "near_wall", top="roof_garden")
    rin = [tuple(q) for q in inset(ring, 0.3)]
    for i in range(len(ring)):
        a, b = ring[i], ring[(i + 1) % len(ring)]
        g.wall("near_wall", a, b, 11.4, 12.5)
        g.wall("near_wall", rin[(i + 1) % len(ring)], rin[i], 11.4, 12.5)
    rng_ = np.random.default_rng(41)
    for q in ((190.0, -150.0), (192.0, -158.0), (198.0, -146.0), (206.0, -140.0), (214.0, -138.0), (220.0, -146.0),
              (212.0, -147.0), (200.0, -156.0)):
        tree(g, q, 11.4, rng_.uniform(6.0, 8.5), rng_.uniform(2.2, 3.0))


def bourke_footbridge(g):
    """The Bourke Street Footbridge (Google Earth br_a, br_b, br_top; OpenStreetMap 1507406217, 1487848650, 405653455):
    a lens-shaped deck about 25 m across at its middle over Wurundjeri Way, paved grey with a net of red bands, glass
    balustrades, held by a red mast (about 30 m over the deck) and cables and by piers; from its east tip a 18 m
    boardwalk runs along the station roof's north edge to Southern Cross's concourse, with red ribs on its north
    rail; and a ramp curls down south to Bourke Street."""
    g.lift = 0.0
    A, Cn = np.array((213.8, -125.3)), np.array((274.5, -145.7))
    t = (Cn - A) / np.linalg.norm(Cn - A); n = np.array((-t[1], t[0])); L = float(np.linalg.norm(Cn - A))
    s = np.linspace(0, L, 33)
    half = np.maximum(3.0, 12.5 * np.sin(np.pi * s / L) ** 0.75)
    cl = [A + t * si for si in s]
    zs = np.full(len(s), BRIDGE_Z)
    left, right = deck_strip(g, cl, half, zs, "lens_pave", side="white_band", thick=1.2)
    garden_block(g)
    balustrade_line(g, left, zs)
    balustrade_line(g, right[::-1], zs)
    # the mast: red, tapering, plumb, 30 m over the deck at (239.7, -134.1); cables to both edges
    M = np.array((239.7, -134.1))
    for k in range(10):
        z0_, z1_ = BRIDGE_Z + 3.0 * k, BRIDGE_Z + 3.0 * (k + 1)
        r0, r1 = 0.75 - 0.04 * k, 0.75 - 0.04 * (k + 1)
        ra, rb = cylinder_ring(M, r0, 10), cylinder_ring(M, r1, 10)
        for i in range(10):
            j = (i + 1) % 10
            g.poly("mast_red", [(*ra[i], z0_), (*ra[j], z0_), (*rb[j], z1_), (*rb[i], z1_)])
    g.prism(cylinder_ring(M, 0.75, 10), BRIDGE_Z - 1.2, BRIDGE_Z, "mast_red", top=None)
    top = (M[0], M[1], BRIDGE_Z + 30.0)
    for edge in (left, right):
        for i in (6, 10, 14, 18, 22, 26):
            strut(g, "steel", top, (edge[i][0], edge[i][1], BRIDGE_Z + 1.1), 0.06)
    # piers under the lens: two pairs of round concrete columns
    for sf in (0.33, 0.75):
        c = A + t * sf * L
        for k in (-1, 1):
            q = c + n * k * 4.0
            column(g, q, float(land.z(*q)) - 0.5, BRIDGE_Z - 1.2, r=0.7, mat="concrete_deck")
        g.prism(_rect(c, 3.0, 10.0, math.atan2(t[1], t[0])), BRIDGE_Z - 2.0, BRIDGE_Z - 1.2, "concrete_deck", top=None,
                bottom="concrete_deck")
    # the boardwalk to the station
    bw = [(274.5, -145.7), (302.9, -135.2), (333.1, -123.9), (365.0, -112.1), (379.8, -106.6), (386.9, -103.9),
          (396.7, -100.3), (440.4, -85.8)]
    p, _ = _resample(bw, 6.0)
    zs = np.full(len(p), BRIDGE_Z)
    hw = np.full(len(p), 9.0); hw[0] = 3.0; hw[1] = 6.0
    left, right = deck_strip(g, p, hw, zs, "boardwalk", side="white_band", thick=1.0)
    balustrade_line(g, left, zs)                   # north side: glass, with red ribs
    for i in range(1, len(p)):
        o = (np.array(left[i]) - p[i]) / max(1e-6, float(np.linalg.norm(np.array(left[i]) - p[i])))
        a = np.r_[left[i], BRIDGE_Z]
        mid, tip = a + np.r_[o * 0.6, 1.4], a + np.r_[o * 0.2, 2.6]
        strut(g, "mast_red", a, mid, 0.14)
        strut(g, "mast_red", mid, tip, 0.12)
    balustrade_line(g, right[::-1], zs[::-1])
    for i in range(2, len(p), 3):
        for k in (-1, 1):
            q = p[i] + (np.array(left[i]) - p[i]) * 0.6 * k
            column(g, q, float(land.z(*q)) - 0.5, BRIDGE_Z - 1.0, r=0.45, mat="concrete_deck")
    # the ramp down to Bourke Street
    rp = [(249.9, -189.7), (264.0, -178.0), (273.0, -164.9), (274.5, -148.0)]
    p, s2 = _resample(rp, 3.0)
    z_lo = float(land.z(*rp[0])) + 0.1
    zs = z_lo + (BRIDGE_Z - z_lo) * s2 / s2[-1]
    left, right = deck_strip(g, p, np.full(len(p), 2.5), zs, "plaza_pave", side="white_band", thick=0.6)
    balustrade_line(g, left, zs)
    balustrade_line(g, right[::-1], zs[::-1])
    for i in range(3, len(p) - 1, 3):
        column(g, p[i], float(land.z(*p[i])) - 0.5, zs[i] - 0.6, r=0.35, mat="concrete_deck")


# ---------------------------------------------------------------- Gate 4 (south-east, by NAB, round 19)
# Position: OpenStreetMap's Gate 4 node (112.3, -57.2) on the east concourse (deck 8.6) between the stadium's navy
# south-east block and NAB. The Walk of Legends photo of July 2026 (archive round19 gate_refs, ph/g4a; look-only) shows
# the navy cladding running down to the walk, and on it a dark slate wall sign: the small MARVEL STADIUM mark over
# "Gate" in white (the number is hidden behind people; the map and OSM give 4), in the house style of the Gate 7 sign
# (Barlow, mixed case). Its size is scaled on the people in front (about 1.3 x 0.9 m, 2.2-3.1 m up); the plaques of
# the Walk of Legends in the paving are left out (one is seen; how many and where is not known).
G4_P = np.array([108.65, -57.2])     # on the navy strip's outer face (parts2 fill1_e_0) at the OSM node's latitude
G4_N = np.array([0.866, -0.5])       # outward, square to that face
G4_T = np.array([0.5, 0.866])        # along the face, to the right seen from outside



# ---------------------------------------------------------------- the South-West Steps (round 19)
def _llxy(lat, lon):
    """Lat/lon to the landmark frame (x east, y north), as the gates' OSM nodes."""
    LA0, LO0 = -37.816495302702705, 144.9475565216216
    return ((lon - LO0) * 111320.0 * math.cos(math.radians(LA0)) - 2.32, (lat - LA0) * 110574.0 - 0.64)


def sw_steps_textures():
    flat("sws_tread", (150, 150, 146), noise=2.0); TILE["sws_tread"] = (4.0, 4.0)     # plain grey concrete treads
    flat("sws_wall", (214, 218, 226), noise=1.5); TILE["sws_wall"] = (4.0, 4.0)       # the side walls, painted white by Nov 2025
    flat("sws_rail", (40, 42, 46), noise=1.0); TILE["sws_rail"] = (4.0, 4.0)          # dark steel tube handrails


def sw_steps(g):
    """Marvel's South-West Steps from Harbour Esplanade up to the deck by Gate 9: a street flight rising SSE, one big
    landing, an upper flight rising NNW to the deck, white walls, grey concrete treads, dark tube rails. Corners read
    off Google Earth's Jan 2026 3D mesh, top-down (archive gate_refs/extra/swsteps_points.md, +-0.5 m); heights from its
    readout in whole metres above sea level (street 2, landing 6, deck 10), mapped onto the model's street and deck."""
    g.lift = 0.0
    P = lambda la, lo: np.array(_llxy(la, lo))
    foot = P(-37.817344, 144.946219)
    zs = float(land.z(*foot))
    Z = lambda asl: zs + (asl - 2.0) * (PLAZA_Z - zs) / 8.0

    def flight(a0, b0, a1, b1, z0, z1, rails=(True, True)):
        """Steps from edge a0-b0 (at z0) up to edge a1-b1 (at z1): treads, risers, and the solid mass under them."""
        n = max(1, int(round((z1 - z0) / 0.165)))
        for k in range(n):
            t0, t1 = k / n, (k + 1) / n
            p0, q0 = a0 + (a1 - a0) * t0, b0 + (b1 - b0) * t0
            p1, q1 = a0 + (a1 - a0) * t1, b0 + (b1 - b0) * t1
            zr = z0 + (z1 - z0) * (k + 1) / n
            zb = z0 + (z1 - z0) * k / n
            # both windings: which way a flight's corners run (left or right of its rise) differs between flights
            for m_, f_ in (("sws_tread", [(p0[0], p0[1], zb), (q0[0], q0[1], zb), (q0[0], q0[1], zr), (p0[0], p0[1], zr)]),
                           ("sws_tread", [(p0[0], p0[1], zr), (q0[0], q0[1], zr), (q1[0], q1[1], zr), (p1[0], p1[1], zr)])):
                g.poly(m_, f_); g.poly(m_, f_[::-1])
            # the flight's sides: white stringer walls down to the ground under each step
            for e0, e1 in ((p0, p1), (q1, q0)):
                f_ = [(e0[0], e0[1], zs - 0.5), (e1[0], e1[1], zs - 0.5), (e1[0], e1[1], zr), (e0[0], e0[1], zr)]
                g.poly("sws_wall", f_); g.poly("sws_wall", f_[::-1])
        for side, on in ((0, rails[0]), (1, rails[1])):
            if not on:
                continue
            e0, e1 = (a0, a1) if side == 0 else (b0, b1)
            d = (b0 - a0) / np.linalg.norm(b0 - a0) * (0.15 if side == 0 else -0.15)
            r0 = (e0[0] + d[0], e0[1] + d[1], z0 + 0.95)
            r1 = (e1[0] + d[0], e1[1] + d[1], z1 + 0.95)
            strut(g, "sws_rail", r0, r1, 0.05)

    # the street flight, rising SSE (6 m reading at its top: the landing)
    flight(foot, P(-37.817339, 144.946269), P(-37.817419, 144.946253), P(-37.817408, 144.946314), zs, Z(6.0))
    # the landing at 6 m
    L = [P(-37.817419, 144.946253), P(-37.817483, 144.946281), P(-37.817458, 144.946403), P(-37.817386, 144.946417),
         P(-37.817403, 144.946386)]
    Lr = ccw([tuple(q) for q in L])
    g.prism(Lr, zs - 0.5, Z(6.0), "sws_wall", top="sws_tread")
    # the raised box on its south edge, 1 m (planter or bench: the mesh cannot tell, so a plain white block)
    Bx = [P(-37.817469, 144.946306), P(-37.817447, 144.946386), P(-37.817478, 144.946389), P(-37.817489, 144.946308)]
    g.prism(ccw([tuple(q) for q in Bx]), Z(6.0), Z(6.0) + 1.0, "sws_wall", top="sws_wall")
    # the upper flight, rising NNW from the landing to the deck at 10 m
    flight(P(-37.817403, 144.946325), P(-37.817400, 144.946369), P(-37.817319, 144.946292), P(-37.817317, 144.946347),
           Z(6.0), Z(10.0))
    # the tall wall between the flights, to the deck
    T = [P(-37.817339, 144.946269), P(-37.817408, 144.946314), P(-37.817403, 144.946325), P(-37.817319, 144.946292)]
    g.prism(ccw([tuple(q) for q in T]), zs - 0.5, Z(10.5), "sws_wall", top="sws_wall")
    # the white outer wall along the street flight's west side and the landing's south edge, 0.25 thick, its top
    # rising with the flight to a 1 m parapet over the landing (7 m)
    Wl = [P(-37.817347, 144.946211), P(-37.817375, 144.946219), P(-37.817403, 144.946228), P(-37.817425, 144.946244),
          P(-37.817456, 144.946256), P(-37.817489, 144.946269), P(-37.817492, 144.946294), P(-37.817458, 144.946403)]
    tops = [Z(2.0) + 0.9, Z(3.5) + 0.9, Z(5.0) + 0.9, Z(6.0) + 1.0, Z(7.0), Z(7.0), Z(7.0), Z(7.0)]
    for i in range(len(Wl) - 1):
        a_, b_ = Wl[i], Wl[i + 1]
        g.poly("sws_wall", [(a_[0], a_[1], zs - 0.5), (b_[0], b_[1], zs - 0.5), (b_[0], b_[1], tops[i + 1]), (a_[0], a_[1], tops[i])])
        g.poly("sws_wall", [(b_[0], b_[1], zs - 0.5), (a_[0], a_[1], zs - 0.5), (a_[0], a_[1], tops[i]), (b_[0], b_[1], tops[i + 1])])
        n_ = np.array([b_[1] - a_[1], a_[0] - b_[0]]); n_ = n_ / np.linalg.norm(n_) * 0.25
        f_ = [(a_[0], a_[1], tops[i]), (b_[0], b_[1], tops[i + 1]), (b_[0] + n_[0], b_[1] + n_[1], tops[i + 1]), (a_[0] + n_[0], a_[1] + n_[1], tops[i])]
        g.poly("sws_wall", f_); g.poly("sws_wall", f_[::-1])
    print("SW Steps: street", round(zs, 2), "landing", round(Z(6.0), 2), "deck", round(Z(10.0), 2), "foot", tuple(np.round(foot, 1)))


# ---------------------------------------------------------------- Gates 6 and 8 (round 19)
# The person's pick (29 Nov): the 2019 structure, with today's plain number signs. Shape and heights from Google Earth's
# Jan 2026 3D mesh (archive round19/gate_refs/gate6/g6_points.md, gate8/g8_points.md: wall bases on the deck, roof
# tops, louvre corners, canopy, drums; +-1 m); the look from Google Street View of June 2019, the newest street views
# (gate6/g6_sv_2019-06_*, gate8/g8_sv_2019-06_*): navy panel cladding, big grey louvre screens, a steel canopy on tie
# rods over mesh grille gates, a pale vertical-fin screen above it, a timber-lined doorway, and at Gate 8 a small glass
# porch whose 2019 purple Medallion Club fascia is now a plain slate fascia carrying the Gate 4 style number panel.
# Google Earth reads the deck at 11 m above sea level at both gates; the model's deck there is 8.6, so z = ASL - 2.4.
# Left out (cannot be traced or checked as current): Block A's small louvre
# and door, the small print on the number panels, the extra low vents on the Gate 8 deck.
G68_DZ = 8.6


def _g68z(asl):
    return float(asl) - 2.4


def gates68_textures():
    from PIL import ImageDraw, ImageFont
    # navy panel cladding: 2019 street view, sunlit (61, 98, 149) and (68, 90, 122), shaded (40, 54, 84)
    panels("g68_navy", (78, 80, 110), (64, 66, 92), w=3.0, h=3.0, noise=2.0)   # PC check 3: (44, 58, 92) rendered (17, 39, 71), far deeper than the photos' shaded navy (40, 54, 84)
    TILE["g68_navy"] = (12.0, 12.0)
    flat("g68_seven_red", (178, 20, 25), noise=1.0); TILE["g68_seven_red"] = (4.0, 4.0)   # the 7's red, as before (seven_red)
    # the big louvre screens: grey horizontal blades in a dark frame grid about 2.5 m by 3 m (Google Earth 2026)
    px = 24
    W_, H_ = int(5.0 * px), int(6.0 * px)
    img = np.zeros((H_, W_, 3)) + (132, 134, 136)   # PC check 3: rendered (66, 76, 86) against 2019's grey (86, 86, 85)
    y = (np.arange(H_) + 0.5) / px
    x = (np.arange(W_) + 0.5) / px
    img[(y % 0.2) < 0.07, :] = (88, 90, 94)
    img[:, (x % 2.5) < 0.12] = (36, 42, 56)
    img[(y % 3.0) < 0.12, :] = (36, 42, 56)
    _save("g68_louvre", img); TILE["g68_louvre"] = (5.0, 6.0)
    # mesh grille gates in dark steel frames (2019 street view, Gates 6 and 8): grey mesh, frames 1.8 m apart, a rail at 1.2 m
    W_, H_ = int(3.6 * px), int(4.2 * px)
    img = np.zeros((H_, W_, 3)) + (70, 70, 66)
    x = (np.arange(W_) + 0.5) / px; y = (np.arange(H_) + 0.5) / px
    img[(np.add.outer((y * 9).astype(int), (x * 9).astype(int)) % 2) == 0] += 10
    img[:, (x % 1.8) < 0.1] = (30, 30, 30)
    img[((y % 4.2) < 0.1) | (np.abs(y - 3.0) < 0.06), :] = (30, 30, 30)
    _save("g68_grille", img); TILE["g68_grille"] = (3.6, 4.2)
    # the pale vertical-fin screen over the Gate 6 canopy (2019: fins read (112, 118, 127) in shade)
    W_ = int(1.2 * px)
    img = np.zeros((32, W_, 3)) + (176, 180, 186)
    img[:, ((np.arange(W_) + 0.5) / px % 0.3) < 0.1] = (128, 132, 140)
    _save("g68_fins", img); TILE["g68_fins"] = (1.2, 32 / px)
    # dark glazing in slim frames (upper door bay, the skylight block's openings, the porch)
    curtain("g68_dark_glass", (40, 46, 56), (70, 74, 80), bay=1.8, floor=3.0, noise=3.0)
    TILE["g68_dark_glass"] = (7.2, 6.0)
    # Gate 8's tall glazed block: glass in pale frames (2019 canopy view)
    curtain("g68_glass", (78, 90, 104), (196, 200, 204), bay=1.8, floor=3.0, noise=5.0)
    TILE["g68_glass"] = (7.2, 6.0)
    flat("g68_steel", (60, 64, 70), noise=1.5); TILE["g68_steel"] = (4.0, 4.0)       # canopy, rods, frames
    flat("g68_slate", (58, 62, 70), noise=1.0); TILE["g68_slate"] = (4.0, 4.0)       # porch fascia, as the Gate 4 panel
    flat("g68_recess", (34, 36, 40), noise=2.0); TILE["g68_recess"] = (4.0, 4.0)     # doorways in shadow
    n = 96
    img = np.zeros((n, n, 3)) + np.array((132, 88, 54), float)    # timber reveal / door: 2019 reads (118, 77, 46)
    img[:, (np.arange(n) % 12) < 1] = (96, 62, 36)
    _save("g68_timber", img); TILE["g68_timber"] = (1.0, 1.0)
    ppm = 120
    fb = os.path.join(HERE, "..", "..", "..", "assets", "fonts", "Barlow-SemiBold.ttf")
    fc = os.path.join(HERE, "..", "..", "..", "assets", "fonts", "BarlowCondensed-Bold.ttf")
    for num in ("6", "8"):
        im = Image.new("RGB", (int(1.3 * ppm), int(0.9 * ppm)), (58, 62, 70))
        dr = ImageDraw.Draw(im)
        cx = 0.65 * ppm
        dr.rectangle([cx - 0.17 * ppm, 0.08 * ppm, cx + 0.17 * ppm, 0.17 * ppm], fill=(200, 30, 38))
        dr.text((cx, 0.125 * ppm), "MARVEL", font=ImageFont.truetype(fc, int(0.08 * ppm)), fill=(250, 250, 248), anchor="mm")
        dr.text((cx, 0.215 * ppm), "STADIUM", font=ImageFont.truetype(fc, int(0.07 * ppm)), fill=(236, 236, 236), anchor="mm")
        dr.text((cx, 0.55 * ppm), "Gate " + num, font=ImageFont.truetype(fb, int(0.34 * ppm)), fill=(232, 234, 236), anchor="mm")
        _save("lm_sign_g" + num, np.asarray(im, float)); TILE["lm_sign_g" + num] = (1.3, 0.9)

    # round 19b (the person, 29 Nov: no photo newer than 2019 shows these doors, so "simply copy the others"): the door
    # openings copy Gate 7's Nov 2026 doors (gates.py, vid2026 frames): grilled leaves 0.7 m wide and 2.3 m tall in
    # charcoal frames with rails at 0.80 and 1.55 m, two tiers of black louvre panels above, and the dark grey sign band
    # (+2.30 to +3.00) with its red top stripe, "Gate N" in Barlow SemiBold between two down arrows and the club's
    # MARVEL STADIUM box at its end. Landmarks has no alpha clip, so the mesh is drawn over the dark interior.
    px = 200
    W_, H_ = int(1.4 * px), int(2.3 * px)
    im = Image.new("RGB", (W_, H_), (34, 35, 37))
    dr = ImageDraw.Draw(im)
    col = (18, 18, 20)
    for x in range(0, W_, int(0.05 * px)):
        dr.line([(x, 0), (x, H_)], fill=(52, 53, 56), width=2)
    for y in range(0, H_, int(0.05 * px)):
        dr.line([(0, y), (W_, y)], fill=(52, 53, 56), width=2)
    f = int(0.05 * px)
    for x0 in (0, W_ // 2):
        dr.rectangle([x0, 0, x0 + W_ // 2 - 1, H_ - 1], outline=col, width=f)
    for zr in (0.80, 1.55):
        ym = H_ - int(zr * px)
        dr.rectangle([0, ym - f // 2, W_, ym + f // 2], fill=col)
    _save("g68_door", np.asarray(im, float)); TILE["g68_door"] = (1.4, 2.3)
    px = 120
    im = Image.new("RGB", (int(1.4 * px), int(0.73 * px)), (30, 31, 33))
    dr = ImageDraw.Draw(im)
    for y in np.arange(0.06, 0.73 - 0.04, 0.05):
        dr.line([(0.04 * px, y * px), ((1.4 - 0.04) * px, y * px)], fill=(52, 54, 57), width=2)
    dr.rectangle([0, 0, 1.4 * px - 1, 0.73 * px - 1], outline=(16, 16, 17), width=int(0.04 * px))
    _save("g68_louvre_blk", np.asarray(im, float)); TILE["g68_louvre_blk"] = (1.4, 0.73)
    px = 200
    for num in ("6", "8"):
        L = 7.0
        im = Image.new("RGB", (int(L * px), int(0.70 * px)), (80, 82, 88))
        dr = ImageDraw.Draw(im)
        dr.rectangle([0, 0, L * px, int(0.08 * px)], fill=(204, 52, 58))
        dr.text((3.0 * px, 0.40 * px), "Gate " + num, font=ImageFont.truetype(fb, int(0.42 * px)), fill=(246, 246, 244), anchor="mm")
        for ax in (1.8, 4.2):
            x_ = ax * px; y0, y1, w_ = 0.22 * px, 0.60 * px, max(3, int(0.035 * px))
            dr.line([(x_, y0), (x_, y1 - w_)], fill=(246, 246, 244), width=w_)
            hw = (y1 - y0) * 0.32
            dr.line([(x_ - hw, y1 - hw), (x_, y1)], fill=(246, 246, 244), width=w_)
            dr.line([(x_ + hw, y1 - hw), (x_, y1)], fill=(246, 246, 244), width=w_)
        sw_ = int(1.00 * px); sx_ = int(L * px) - sw_ - int(0.08 * px)
        mw, mh = int(0.80 * px), int(0.30 * px); mx, my = sx_ - mw - int(0.06 * px), int(0.28 * px)
        dr.rectangle([mx, my, mx + mw, my + mh], fill=(196, 30, 38))
        dr.text((mx + mw / 2, my + mh / 2), "MARVEL", font=ImageFont.truetype(fc, int(0.27 * px)), fill=(246, 246, 244), anchor="mm")
        dr.text((sx_ + sw_ / 2, my + mh / 2), "STADIUM", font=ImageFont.truetype(fc, int(0.27 * px)), fill=(246, 246, 244), anchor="mm")
        _save("g68_band" + num, np.asarray(im, float)); TILE["g68_band" + num] = (L, 0.70)
    flat("g68_band_grey", (80, 82, 88), noise=1.0); TILE["g68_band_grey"] = (4.0, 4.0)


def _g68_doors(g, a, b, n, top, num=None):
    """Gate 7's doors across the opening a-b (on the wall plane, outward n): grilled leaves to 2.30, the sign band
    2.30-3.00 (lettered and centred when num is given, plain grey otherwise), black louvres from 3.00 to top."""
    DZ = G68_DZ
    _g68_face(g, "g68_door", a, b, n, DZ, DZ + 2.30)
    _g68_face(g, "g68_band_grey", a, b, n, DZ + 2.30, DZ + 3.00)
    if top > DZ + 3.0:
        _g68_face(g, "g68_louvre_blk", a, b, n, DZ + 3.00, top)
    if num:
        a_, b_ = np.array(a, float), np.array(b, float)
        L = float(np.linalg.norm(b_ - a_)); t = (b_ - a_) / L
        c = (a_ + b_) / 2
        w = min(7.0, L - 0.2)
        p, q = c - t * w / 2 + n * 0.03, c + t * w / 2 + n * 0.03
        if np.dot(np.array([(q - p)[1], -(q - p)[0]]), n) < 0:
            p, q = q, p
        g.poly("g68_band" + num, [(p[0], p[1], DZ + 2.30), (q[0], q[1], DZ + 2.30), (q[0], q[1], DZ + 3.00), (p[0], p[1], DZ + 3.00)],
               [((7.0 - w) / 2, 0.0), ((7.0 + w) / 2, 0.0), ((7.0 + w) / 2, 0.70), ((7.0 - w) / 2, 0.70)])


def _g68_frontage(g, W, roofs, depth=12.0):
    """Navy blocks standing on the deck along the frontage polyline W (plan points, wall bases), roofs[i] (model z)
    for the face W[i]-W[i+1]; each block runs `depth` back into the stadium, its back corners mitred so neighbouring
    blocks share them (no slivers between roofs). Returns the outward normals of the faces."""
    W = [np.array(p, float) for p in W]
    ns = []
    for a, b in zip(W[:-1], W[1:]):
        d = (b - a) / np.linalg.norm(b - a)
        n = np.array([d[1], -d[0]])
        if np.dot(n, (a + b) / 2) < 0:
            n = -n
        ns.append(n)
    vn = [ns[0]] + [(ns[i - 1] + ns[i]) / np.linalg.norm(ns[i - 1] + ns[i]) for i in range(1, len(ns))] + [ns[-1]]
    for i, z1 in enumerate(roofs):
        if z1 is None:
            continue
        ring = [tuple(W[i]), tuple(W[i + 1]), tuple(W[i + 1] - vn[i + 1] * depth), tuple(W[i] - vn[i] * depth)]
        g.prism(ring, G68_DZ - 0.5, z1, "g68_navy", top="roof_grey")
    return ns


def _g68_face(g, mat, a, b, n, z0, z1, off=0.04):
    """A face on the wall plane through a-b, `off` proud of it along the outward normal n, facing out."""
    a, b = np.array(a, float) + n * off, np.array(b, float) + n * off
    d = b - a
    if np.dot(np.array([d[1], -d[0]]), n) < 0:
        a, b = b, a
    g.wall(mat, tuple(a), tuple(b), z0, z1)


def _g68_slab(g, mat, a, b, n, z0, z1, out0, out1):
    """A box along a-b from out0 to out1 in front of the wall plane (out along n), z0..z1."""
    a, b = np.array(a, float), np.array(b, float)
    g.prism([tuple(a + n * out0), tuple(b + n * out0), tuple(b + n * out1), tuple(a + n * out1)], z0, z1, mat, top=mat, bottom=mat)


def _g68_sign(g, num, c, n, z0):
    """The Gate 4 style number panel, 1.3 by 0.9 m, its centre c on the wall plane, 0.12 m proud."""
    c = np.array(c, float)
    t = np.array([-n[1], n[0]])
    z1 = z0 + 0.9
    a, b = c - t * 0.65 + n * 0.12, c + t * 0.65 + n * 0.12
    if np.dot(np.array([(b - a)[1], -(b - a)[0]]), n) < 0:
        a, b = b, a
    g.poly("lm_sign_g" + num, [(a[0], a[1], z0), (b[0], b[1], z0), (b[0], b[1], z1), (a[0], a[1], z1)],
           [(0.0, 0.0), (1.3, 0.0), (1.3, 0.9), (0.0, 0.9)])
    a0, b0 = a - n * 0.12, b - n * 0.12
    for p, q in ((a0, a), (b, b0)):
        g.poly("g4_sign_edge", [(p[0], p[1], z0), (q[0], q[1], z0), (q[0], q[1], z1), (p[0], p[1], z1)])
    g.poly("g4_sign_edge", [(a0[0], a0[1], z1), (a[0], a[1], z1), (b[0], b[1], z1), (b0[0], b0[1], z1)])


def _lerp(a, b, t):
    return np.array(a, float) + (np.array(b, float) - np.array(a, float)) * t


def gate6(g):
    g.lift = 0.0
    P = lambda la, lo: np.array(_llxy(la, lo))
    W1, W2, W3, W4 = P(-37.815722, 144.948667), P(-37.815633, 144.948558), P(-37.815564, 144.948436), P(-37.815486, 144.948311)
    W5, W6, W7, W8 = P(-37.815467, 144.948275), P(-37.815439, 144.948208), P(-37.815375, 144.948061), P(-37.815339, 144.947958)
    DZ = G68_DZ
    # block A 29, louvre wall 26 (both halves), pillar 30, door bay (built below), light screen block 28, navy column 29
    ns = _g68_frontage(g, [W1, W2, W3, W4, W5, W6, W7, W8], [_g68z(29), _g68z(26), _g68z(26), _g68z(30), None, _g68z(28), _g68z(29)])
    # the louvre screens, 1 m off the deck: panel 1 (12.6 m) to 24 m, panel 2 (11.1 m) to 25.5 m
    # (the panel corners read up to 1 m inside the wall-base line, so their ends are projected onto the face)
    for (a_, b_), (w0, w1), n_, top in ((((-37.815631, 144.948553), (-37.815564, 144.948436)), (W2, W3), ns[1], 24),
                                        (((-37.815553, 144.948414), (-37.815494, 144.948311)), (W3, W4), ns[2], 25.5)):
        t_ = (w1 - w0) / np.linalg.norm(w1 - w0)
        pa, pb = w0 + t_ * np.dot(P(*a_) - w0, t_), w0 + t_ * np.dot(P(*b_) - w0, t_)
        _g68_face(g, "g68_louvre", pa, pb, n_, DZ + 1.0, _g68z(top))
    # the door bay W5-W6: its back 1.8 m in (the floor points D1, D2), grilles to 4.5 m and dark glazing to the head at
    # 19 m (8 m up), a navy lintel on the face line from the head to the pillar's roof, a narrow navy pier on its NW side
    n = ns[4]
    B5, B6 = W5 - n * 1.8, W6 - n * 1.8
    g.prism([tuple(B5), tuple(B6), tuple(B6 - n * 10.0), tuple(B5 - n * 10.0)], DZ - 0.5, _g68z(30), "g68_navy", top="roof_grey")
    _g68_doors(g, B5, B6, n, DZ + 4.5)
    _g68_face(g, "g68_dark_glass", B5, B6, n, DZ + 4.5, _g68z(19))
    for p, q in ((W5, B5), (B6, W6)):
        g.wall("g68_navy", tuple(p), tuple(q), DZ - 0.5, _g68z(30)); g.wall("g68_navy", tuple(q), tuple(p), DZ - 0.5, _g68z(30))
    _g68_slab(g, "g68_navy", W5, W6, n, _g68z(19), _g68z(30), -1.8, 0.0)
    # the light screen block W6-W7: mesh grille gates under a steel canopy 5 m up (C1-C2, 14 m), 2.4 m deep on three
    # tie rods from 4 m above it, a pale vertical-fin screen from the canopy to the roof
    n = ns[5]
    _g68_doors(g, W6, W7, n, _g68z(16), num="6")
    _g68_face(g, "g68_fins", W6, W7, n, _g68z(16) + 0.3, _g68z(28) - 0.6)
    C1, C2 = P(-37.815453, 144.948192), P(-37.815372, 144.948069)
    # the canopy's ends on the face line (C1, C2 project onto W6-W7)
    t = (W7 - W6) / np.linalg.norm(W7 - W6)
    c1, c2 = W6 + t * np.dot(C1 - W6, t), W6 + t * np.dot(C2 - W6, t)
    _g68_slab(g, "g68_steel", c1, c2, n, _g68z(16) - 0.25, _g68z(16), 0.0, 2.4)
    for k in (0.12, 0.5, 0.88):
        q = _lerp(c1, c2, k)
        strut(g, "g68_steel", (q[0] + n[0] * 2.3, q[1] + n[1] * 2.3, _g68z(16)), (q[0], q[1], _g68z(16) + 4.0), 0.06)
    # the navy column W7-W8: a timber-lined doorway (2019: about 2.6 m wide, 3.6 m tall) with the number panel beside it
    n = ns[6]
    t = (W8 - W7) / np.linalg.norm(W8 - W7)
    d0, d1 = W7 + t * 3.2, W7 + t * 5.8
    _g68_face(g, "g68_timber", d0 - t * 0.35, d1 + t * 0.35, n, DZ, DZ + 3.95, off=0.05)
    _g68_face(g, "g68_recess", d0, d1, n, DZ, DZ + 3.6, off=0.07)
    # the three vent drums on the deck, 2 m tall (13 m), white as Gate 1's
    for la, lo in ((-37.815394, 144.948431), (-37.815364, 144.948375), (-37.815333, 144.948319)):
        g.prism(cylinder_ring(tuple(P(la, lo)), 1.4, 28), DZ, _g68z(13), "g1_drum", top="g1_drum")
    print("Gate 6: frontage", round(float(np.linalg.norm(W8 - W1)), 1), "m, deck", DZ)


def gate8(g):
    g.lift = 0.0
    P = lambda la, lo: np.array(_llxy(la, lo))
    W1, W2, W3, W4 = P(-37.815614, 144.946456), P(-37.815753, 144.946364), P(-37.815794, 144.946331), P(-37.815850, 144.946328)
    G1, G2 = P(-37.815878, 144.946375), P(-37.815986, 144.946303)
    W5, W6, W7, W8 = P(-37.815997, 144.946275), P(-37.816092, 144.946250), P(-37.816331, 144.946175), P(-37.816442, 144.946164)
    DZ = G68_DZ
    # block L 30, door bay (below), Seven tower 36, glazed block G1-G2 (below), skylight block
    # 30, louvre block 25, block S 29
    ns = _g68_frontage(g, [W1, W2, W3, W4, W5, W6, W7, W8],
                       [_g68z(30), None, _g68z(36), None, _g68z(30), _g68z(25), _g68z(29)])
    # the red 7 high on the Seven tower's west face (Google Earth 2026 and the 2019 views; the old model had it on a fin
    # 5-8 m further back, parts2 SEVEN_OLD): a top bar and a slanting stem, 0.8 of the 6 m face wide, its top 1.5 m
    # under the roof, the proportions kept from rounds 11-12
    n = ns[2]
    tr = np.array([-n[1], n[0]])
    k7 = 0.8 * float(np.linalg.norm(W4 - W3)) / 9.0
    mid = (W3 + W4) / 2 + n * 0.06
    o = mid - tr * 4.5 * k7
    zt = _g68z(36) - 1.5
    z7 = zt - 12 * k7
    def _7(sx, z):
        q = o + tr * sx * k7
        return (q[0], q[1], z)
    g.poly("g68_seven_red", [_7(0, z7 + 12 * k7 - 2.4 * k7), _7(9, z7 + 12 * k7 - 2.4 * k7), _7(9, zt), _7(0, zt)])
    g.poly("g68_seven_red", [_7(2.6, z7), _7(5.2, z7), _7(9, z7 + 9.6 * k7), _7(6.4, z7 + 9.6 * k7)])
    # the door bay W2-W3 (5.2 m): back face 1.5 m in, a navy block over it to block L's roof; Gate 7 style doors in it
    n = ns[1]
    t = (W3 - W2) / np.linalg.norm(W3 - W2)
    B2, B3 = W2 - n * 1.5, W3 - n * 1.5
    g.prism([tuple(B2), tuple(B3), tuple(B3 - n * 10.0), tuple(B2 - n * 10.0)], DZ - 0.5, _g68z(30), "g68_navy", top="roof_grey")
    for p, q in ((W2, B2), (B3, W3)):
        g.wall("g68_navy", tuple(p), tuple(q), DZ - 0.5, _g68z(30)); g.wall("g68_navy", tuple(q), tuple(p), DZ - 0.5, _g68z(30))
    # round 19b: the 2019 porch is replaced by Gate 7's doors, the sign band carrying "Gate 8" (the person: copy the others)
    _g68_doors(g, B2, B3, n, DZ + 4.5, num="8")
    # the glazed block between the tower and the skylight block, set back 4 m: navy returns to it, mesh grilles under a
    # steel canopy 4 m up (15 m), glass in pale frames above to its roof at 33 m
    g.prism([tuple(W4), tuple(G1), tuple(G2), tuple(W5), tuple(W5 - ns[4] * 12.0), tuple(W4 - ns[2] * 12.0)],
            DZ - 0.5, _g68z(33), "g68_navy", top="roof_grey")
    n = np.array([(G2 - G1)[1], -(G2 - G1)[0]]); n /= np.linalg.norm(n)
    if np.dot(n, (G1 + G2) / 2) < 0:
        n = -n
    _g68_doors(g, G1, G2, n, _g68z(15))
    _g68_face(g, "g68_glass", G1, G2, n, _g68z(15) + 0.3, _g68z(33) - 0.8)
    _g68_slab(g, "g68_steel", G1, G2, n, _g68z(15) - 0.25, _g68z(15), 0.0, 2.4)
    for k in (0.12, 0.5, 0.88):
        q = _lerp(G1, G2, k)
        strut(g, "g68_steel", (q[0] + n[0] * 2.3, q[1] + n[1] * 2.3, _g68z(15)), (q[0], q[1], _g68z(15) + 4.0), 0.06)
    # the skylight block: (2019 canopy view) a big opening, grilles below a ledge and dark glazing above
    n = ns[4]
    a, b = _lerp(W5, W6, 0.12), _lerp(W5, W6, 0.88)
    _g68_doors(g, a, b, n, DZ + 4.2)
    _g68_face(g, "g68_dark_glass", a, b, n, DZ + 5.0, DZ + 10.0)
    # the louvre block: two panels side by side, 1 m off the deck to 24 m (L1 to L2, 24.2 m)
    n = ns[5]
    L1, L2 = P(-37.816072, 144.946247), P(-37.816286, 144.946194)
    t = (W7 - W6) / np.linalg.norm(W7 - W6)
    l1, l2 = W6 + t * np.dot(L1 - W6, t), W6 + t * np.dot(L2 - W6, t)
    m = _lerp(l1, l2, 0.5)
    _g68_face(g, "g68_louvre", l1, m - t * 0.3, n, DZ + 1.0, _g68z(24))
    _g68_face(g, "g68_louvre", m + t * 0.3, l2, n, DZ + 1.0, _g68z(24))
    for la, lo in ((-37.815653, 144.946286), (-37.815750, 144.946217)):
        g.prism(cylinder_ring(tuple(P(la, lo)), 1.4, 28), DZ, _g68z(13), "g1_drum", top="g1_drum")
    print("Gate 8: frontage", round(float(np.linalg.norm(W8 - W1)), 1), "m, deck", DZ)


def gate4_textures():
    from PIL import ImageDraw, ImageFont
    ppm = 120
    fb = os.path.join(HERE, "..", "..", "..", "assets", "fonts", "Barlow-SemiBold.ttf")
    fc = os.path.join(HERE, "..", "..", "..", "assets", "fonts", "BarlowCondensed-Bold.ttf")
    im = Image.new("RGB", (int(1.3 * ppm), int(0.9 * ppm)), (58, 62, 70))
    dr = ImageDraw.Draw(im)
    # the small mark: MARVEL white on a red box over STADIUM in white
    cx = 0.65 * ppm
    dr.rectangle([cx - 0.17 * ppm, 0.08 * ppm, cx + 0.17 * ppm, 0.17 * ppm], fill=(200, 30, 38))
    dr.text((cx, 0.125 * ppm), "MARVEL", font=ImageFont.truetype(fc, int(0.08 * ppm)), fill=(250, 250, 248), anchor="mm")
    dr.text((cx, 0.215 * ppm), "STADIUM", font=ImageFont.truetype(fc, int(0.07 * ppm)), fill=(236, 236, 236), anchor="mm")
    dr.text((cx, 0.55 * ppm), "Gate 4", font=ImageFont.truetype(fb, int(0.34 * ppm)), fill=(232, 234, 236), anchor="mm")
    _save("lm_sign_g4", np.asarray(im, float)); TILE["lm_sign_g4"] = (1.3, 0.9)
    flat("g4_sign_edge", (88, 92, 100), noise=1.0); TILE["g4_sign_edge"] = (4.0, 4.0)


def gate4(g):
    g.lift = 0.0
    z0, z1, w, dep = DECK_Z + 2.2, DECK_Z + 3.1, 1.3, 0.12
    a = G4_P - G4_T * w / 2 + G4_N * dep
    b = G4_P + G4_T * w / 2 + G4_N * dep
    g.poly("lm_sign_g4", [(a[0], a[1], z0), (b[0], b[1], z0), (b[0], b[1], z1), (a[0], a[1], z1)],
           [(0.0, 0.0), (w, 0.0), (w, 0.9), (0.0, 0.9)])
    a0, b0 = a - G4_N * dep, b - G4_N * dep
    for p, q in ((a0, a), (b, b0)):
        g.poly("g4_sign_edge", [(p[0], p[1], z0), (q[0], q[1], z0), (q[0], q[1], z1), (p[0], p[1], z1)])
    g.poly("g4_sign_edge", [(a0[0], a0[1], z1), (a[0], a[1], z1), (b[0], b[1], z1), (b0[0], b0[1], z1)])
    g.poly("g4_sign_edge", [(a[0], a[1], z0), (a0[0], a0[1], z0), (b0[0], b0[1], z0), (b[0], b[1], z0)])



# ---------------------------------------------------------------- Gate 9 (harbour side, south-west)
# Built from two Google Street View trekker photos of June 2019 (project files g9_trek2019_a/b; reference only, the
# signage is 2019's and not checked as current): a tall navy-clad stair tower with a big glazed panel showing the
# stairs zig-zagging up inside, a navy "Gate 9" box sign on a short arm, a purple "MEDALLION CLUB and CORPORATE
# ENTRY" fascia over a glazed vestibule with a triangle graphic, timber-boarded doors either side, a white picket
# fence on a navy floor patch, grey paving with a darker strip along the building, and a ticket booth with a white
# triangle pattern and queue posts with "MARVEL STADIUM" tape further south-east (photo b). Google Earth is not used
# for entrances (the person's rule). Position: OpenStreetMap's Gate 9 node (-59.2, -116.5); the facade faces bearing
# 207 (photo a is square-on at heading 27) and stands on the stadium's base edge, hit by a ray at bearing 207 at
# (-56.12, -110.14). Sizes come from the photo's proportions with a 2.6 m door and a 1.65 m walker as the scale: the
# vestibule about 7.5 m wide, the fascia at 2.55-3.1 m, the sign about 1.4 by 1.6 m at 3.4-5.0 m, the stair glazing
# about 6.3 m wide from 1.5 m up, the tower about 9.5 m wide; heights above the photo's top edge are estimates.
G9_B = np.array([-56.12, -110.14])
G9_N = np.array([-0.454, -0.891])   # outward, bearing 207
G9_T = np.array([0.891, -0.454])    # along the facade, to the right seen from outside


def _g9(s, d):
    q = G9_B + s * G9_T + d * G9_N
    return (float(q[0]), float(q[1]))


def _g9box(g, s0, s1, d0, d1, z0, z1, wall, top="roof_grey", bottom=False):
    g.prism([_g9(s0, d0), _g9(s1, d0), _g9(s1, d1), _g9(s0, d1)], z0, z1, wall, top=top, bottom=bottom)


def _g9face(g, mat, s0, s1, d, z0, z1, uv=None):
    """A face in the facade's plane at depth d, facing out (u along +s)."""
    a, b = _g9(s0, d), _g9(s1, d)
    g.poly(mat, [(a[0], a[1], z0), (b[0], b[1], z0), (b[0], b[1], z1), (a[0], a[1], z1)],
           uv or [(0.0, z0), (s1 - s0, z0), (s1 - s0, z1), (0.0, z1)])


def gate9_textures():
    # round 19: Google Street View of Nov 2025 from Harbour Esplanade (archive round19/gate_refs/gate9, g9_02 and g9_03)
    # shows this block reclad in light grey panels with its big glazed panel in a pale frame; the 2019 navy, the purple
    # fascia, the "Gate 9" box sign, the navy floor, the picket fence and the ticket booth are not there now and come out.
    # The name stays so the round-16 notes still point here.
    panels("g9_navy", (204, 206, 206), (176, 178, 180), w=3.0, h=2.4, noise=2.0)
    TILE["g9_navy"] = (12.0, 9.6)
    flat("g9_navy_floor", (40, 54, 110), noise=2.0)
    flat("g9_picket", (236, 236, 232), noise=1.0)
    flat("g9_mullion", (150, 154, 158), noise=1.0)
    flat("g9_cavity", (24, 28, 38), noise=2.0)
    flat("g9_stair", (150, 152, 154), noise=3.0)
    flat("g9_strip", (104, 106, 110), noise=3.0)
    flat("g9_tape", (52, 54, 120), noise=1.0)
    for n_ in ("g9_navy_floor", "g9_picket", "g9_mullion", "g9_cavity", "g9_stair", "g9_strip", "g9_tape"):
        TILE[n_] = (4.0, 4.0)
    # the forecourt: grey square pavers (photo a)
    panels("g9_pave", (158, 158, 156), (138, 138, 136), w=0.6, h=0.6, noise=4.0)
    TILE["g9_pave"] = (2.4, 2.4)
    # timber-boarded doors: vertical boards
    n = 96
    img = np.zeros((n, n, 3)) + np.array((150, 104, 62), float)
    x = np.arange(n)
    img[:, (x % 12) < 1] = (108, 72, 42)
    img += np.random.default_rng(4).normal(0, 6, (n, 1, 1)) * 0 + np.random.default_rng(4).normal(0, 5, (1, n, 1))
    _save("g9_timber", img)
    TILE["g9_timber"] = (1.0, 1.0)
    # round 16 (the person's rule, 28 Nov: no stock fonts, no made-up graphics; what can't be checked is left out): the
    # fascia's and the box sign's lettering and the glass's and booth's triangle graphics can't be traced from the
    # 2019 photos (too small) or checked as current, so they are plain: the fascia purple, the box navy, the glass dark
    flat("g9_fascia", (92, 52, 132), noise=1.5)
    flat("g9_sign", (40, 50, 104), noise=1.5)
    flat("g9_vest_glass", (34, 40, 58), noise=1.5)
    flat("g9_booth", (176, 180, 186), noise=2.0)
    for n_ in ("g9_fascia", "g9_sign", "g9_vest_glass", "g9_booth"):
        TILE[n_] = (4.0, 4.0)


def gate9(g):
    """Gate 9 on the harbour side (see the note above G9_B)."""
    corners = [_g9(s_, d_) for s_ in (-19.0, 10.0) for d_ in (-5.0, 18.0)]
    z0 = land.base(corners)
    g.lift = z0
    D0, DF, DT = -5.0, 5.5, 6.5       # back (inside the stadium's base), facade front, tower front
    # paving draped on the land: grey pavers from the base out 18 m, a darker strip running south-east (photo a)
    for s_ in np.arange(-20.0, 26.0, 2.0):
        for d_ in np.arange(0.0, 18.0, 2.0):
            q = [(s_, d_), (s_ + 2, d_), (s_ + 2, d_ + 2), (s_, d_ + 2)]
            P = [_g9(*c) for c in q]
            zz = [float(land.z(*p)) - z0 + 0.03 for p in P]
            g.poly("g9_pave", [(p[0], p[1], z_) for p, z_ in zip(P, zz)], [(p[0], p[1]) for p in P])
    for k in range(12):
        a0, a1 = k / 12, (k + 1) / 12
        sa, sb = 0.0 + 24 * a0, 0.0 + 24 * a1
        da, db = 7.0 + 5 * a0, 7.0 + 5 * a1
        P = [_g9(sa, da), _g9(sb, db), _g9(sb, db + 1.0), _g9(sa, da + 1.0)]
        g.poly("g9_strip", [(p[0], p[1], float(land.z(*p)) - z0 + 0.05) for p in P])

    # the navy block west of the tower: a lower level with the vestibule, louvres at 5.3-6.8 m (photo a)
    _g9box(g, -19.0, -14.0, D0, DF, -1.0, 14.0, "g9_navy")
    _g9box(g, -14.0, -3.5, D0, DF, 3.1, 14.0, "g9_navy", bottom="soffit")
    _g9box(g, -14.0, -12.6, D0, DF, -1.0, 3.1, "g9_navy")
    _g9box(g, -4.9, -3.5, D0, DF, -1.0, 3.1, "g9_navy")
    _g9box(g, -3.5, 0.5, D0, DF, -1.0, 14.0, "g9_navy")
    _g9face(g, "louvre_grey", -18.0, -6.0, DF + 0.02, 5.3, 6.8)
    # the vestibule: glass with the triangle graphic set 2 m back, a soffit over it, the fascia on the front
    _g9face(g, "g9_vest_glass", -12.6, -4.9, DF - 2.0, 0.0, 2.55, [(0, 0), (7.7, 0), (7.7, 2.55), (0, 2.55)])
    _g9box(g, -12.6, -4.9, D0, DF - 2.0, 2.55, 3.1, "g9_navy", top=None)
    _g9face(g, "g9_navy", -12.6, -4.9, DF + 0.03, 2.55, 3.1)
    P = [_g9(-12.6, DF - 2.0), _g9(-4.9, DF - 2.0), _g9(-4.9, DF), _g9(-12.6, DF)]
    g.poly("soffit", [(p[0], p[1], 2.55) for p in P[::-1]])

    # the stair tower: navy piers and head round a 6.3 m glazed panel; the stairs zig-zag up behind the glazing
    S0, S1, GS0, GS1 = 0.5, 10.0, 1.7, 8.0
    ZG0, ZG1, ZT = 1.5, 20.0, 24.0
    _g9box(g, S0, GS0, D0, DT, -1.0, ZT, "g9_navy")
    _g9box(g, GS1, S1, D0, DT, -1.0, ZT, "g9_navy")
    _g9box(g, GS0, GS1, D0, DT, -1.0, ZG0, "g9_navy")
    _g9box(g, GS0, GS1, D0, DT, ZG1, ZT, "g9_navy", bottom="g9_cavity")
    # the glazing's chamfered top corner (photo a): a navy wedge in the panel's top right
    for d_ in (DT - 0.6, DT):
        a, b, c = _g9(GS1 - 2.0, d_), _g9(GS1, d_), _g9(GS1, d_)
        g.poly("g9_navy", [(a[0], a[1], ZG1), (b[0], b[1], ZG1), (c[0], c[1], ZG1 - 2.0)])
    a, b = _g9(GS1 - 2.0, DT - 0.6), _g9(GS1 - 2.0, DT)
    c_, d2 = _g9(GS1, DT), _g9(GS1, DT - 0.6)
    g.poly("g9_navy", [(a[0], a[1], ZG1), (b[0], b[1], ZG1), (c_[0], c_[1], ZG1 - 2.0), (d2[0], d2[1], ZG1 - 2.0)])
    DC = DT - 3.8   # the cavity's back wall
    _g9face(g, "g9_cavity", GS0, GS1, DC, ZG0, ZG1)
    # mullions and transoms of the glazing, 0.15 m dark frame (no glass pane: the stairs behind read through it)
    DM = DT - 0.15
    for s_ in np.linspace(GS0, GS1, 7):
        top = ZG1 - 2.0 * max(0.0, (s_ - (GS1 - 2.0)) / 2.0)
        strut(g, "g9_mullion", (*_g9(s_, DM), ZG0), (*_g9(s_, DM), top), 0.15)
    for z_ in np.arange(ZG0, ZG1 + 0.01, 1.85):
        s_end = GS1 if z_ <= ZG1 - 2.0 else GS1 - 2.0 * (z_ - (ZG1 - 2.0)) / 2.0
        strut(g, "g9_mullion", (*_g9(GS0, DM), z_), (*_g9(s_end, DM), z_), 0.12)
    # scissor flights: alternate flights side by side in depth, landings across both at each end
    nfl, rise = 5, (ZG1 - 1.5 - ZG0) / 5
    LA, LB = GS0 + 1.2, GS1 - 1.0   # flight run between the landings
    for k in range(nfl + 1):
        zl = ZG0 + k * rise
        end = (GS0, LA) if k % 2 == 0 else (LB, GS1)
        _g9box(g, end[0], end[1], DC, DM - 0.1, zl - 0.25, zl, "g9_stair", top="g9_stair", bottom="g9_stair")
    for k in range(nfl):
        zl = ZG0 + k * rise
        dd = (DM - 1.45, DM - 0.15) if k % 2 == 0 else (DC, DC + 1.3)
        nst = 14
        for j in range(nst):
            f0 = j / nst
            s_a = LA + (LB - LA) * f0 if k % 2 == 0 else LB - (LB - LA) * f0
            s_b = LA + (LB - LA) * (j + 1) / nst if k % 2 == 0 else LB - (LB - LA) * (j + 1) / nst
            zt = zl + rise * (j + 1) / nst
            lo, hi = min(s_a, s_b), max(s_a, s_b)
            _g9box(g, lo, hi, dd[0], dd[1], zt - 0.3, zt, "g9_stair", top="g9_stair", bottom="g9_stair")
        # handrail on the flight's open side
        s_from, s_to = (LA, LB) if k % 2 == 0 else (LB, LA)
        strut(g, "g9_mullion", (*_g9(s_from, dd[1] - 0.05), zl + 1.0), (*_g9(s_to, dd[1] - 0.05), zl + rise + 1.0), 0.06)
    g.lift = 0.0


# ---------------------------------------------------------------- the harbour side, round 15
# Checked against the person's 8 photos of 27 Nov (the west face from the water and the pier, from Harbour Esplanade
# and from the air) and Wikimedia Commons' "Docklands Stadium, Melbourne, southwest view 20230219" 1 and 2 (DXR).
# West deck furniture, placed in the stadium's own frame (parts2.py's u, v: the balustrade at v 126.5, the tables
# between the face and it at v 118.5 and 122.5) and converted to the model frame here.
WEST_TABLES = [(-123.7, -6.0), (-127.5, -7.3), (-121.7, -11.6), (-125.5, -12.9), (-119.7, -17.3), (-123.4, -18.6),
               (-117.7, -22.9), (-121.4, -24.2), (-115.6, -28.6), (-119.4, -29.9), (-113.6, -34.2), (-117.4, -35.5),
               (-109.6, -45.5), (-113.4, -46.9), (-107.6, -51.2), (-111.3, -52.5), (-105.5, -56.8), (-109.3, -58.2),
               (-103.5, -62.5), (-107.3, -63.8), (-101.5, -68.1), (-105.3, -69.5), (-99.5, -73.8), (-103.3, -75.1)]
WEST_FLAGS = [(-121.5, -36.0), (-119.1, -42.5), (-116.8, -49.1)]
WEST_MASTS = [(-127.2, -19.9), (-111.1, -65.1)]
WEST_U = np.array([0.3, -0.9]) / np.hypot(0.3, 0.9)      # the deck's run (stadium u) in the model frame
DECK_Z = 8.6   # the concourse level all round (parts2 ZP, round 15)


def _flag_tex(name, kind, px=120):
    W_, H_ = 2 * px, px
    img = np.zeros((H_, W_, 3), float)
    y, x = np.mgrid[0:H_, 0:W_]
    if kind == "aboriginal":
        img[:H_ // 2] = (16, 16, 16); img[H_ // 2:] = (200, 30, 30)
        img[(x - W_ / 2) ** 2 + (y - H_ / 2) ** 2 < (H_ * 0.27) ** 2] = (250, 205, 20)
    else:   # the Australian flag: blue, the Union Jack in the canton, white stars
        img[:] = (20, 34, 110)
        cw, ch = W_ // 2, H_ // 2
        cy, cx = y[:ch, :cw], x[:ch, :cw]
        can = img[:ch, :cw]
        d1 = np.abs(cy * cw - cx * ch) < 0.12 * cw * ch / 2
        d2 = np.abs((ch - cy) * cw - cx * ch) < 0.12 * cw * ch / 2
        can[d1 | d2] = (240, 240, 240)
        can[(np.abs(cy - ch / 2) < ch * 0.17) | (np.abs(cx - cw / 2) < cw * 0.09)] = (240, 240, 240)
        can[(np.abs(cy - ch / 2) < ch * 0.09) | (np.abs(cx - cw / 2) < cw * 0.05)] = (200, 30, 40)
        for sx, sy, r in ((0.25, 0.75, 0.09), (0.75, 0.22, 0.05), (0.62, 0.48, 0.05), (0.88, 0.42, 0.05), (0.75, 0.82, 0.05)):
            img[(x - sx * W_) ** 2 + (y - sy * H_) ** 2 < (r * H_) ** 2] = (245, 245, 245)
    _save(name, img)
    TILE[name] = (1.8, 0.9)


def _world_tex(name, x0, y0, tu, tv, px, paint):
    """A paving sheet drawn in the model's own metres: `paint(d, P)` draws on a PIL image with `P(x, y)` turning a
    plan point into a pixel, over the window x0..x0+tu, y0..y0+tv. The surface's UVs are its plan x, y, so the sheet
    is rolled to where those UVs read it; one tile covers the whole plaza and nothing repeats on it."""
    from PIL import ImageDraw
    W, H = int(tu * px), int(tv * px)
    im = Image.new("RGB", (W, H), (0, 0, 0))
    d = ImageDraw.Draw(im)
    paint(d, lambda x, y: ((x - x0) * px, H - (y - y0) * px))
    a = np.asarray(im, float)
    a += np.random.default_rng(23).normal(0, 3.0, (H // 4 + 1, W // 4 + 1, 1)).repeat(4, 0).repeat(4, 1)[:H, :W]
    a = np.roll(a, int(round((x0 % tu) * px)), axis=1)
    a = np.roll(a, -int(round((y0 % tv) * px)), axis=0)
    _save(name, a)
    TILE[name] = (tu, tv)


# The two paved wharf plazas on Harbour Esplanade, traced on a 5 m grid from the Esri satellite of 25 Nov 2025 (zoom 20,
# 0.12 m a pixel): colours are the satellite's in sun times 0.88, the factor the Stadium Square paving was matched with
PLAZA_PINK = (182, 142, 131)
PLAZA_STRIP = (116, 98, 94)
PLAZA_BUFF = (172, 157, 128)
PLAZA_TAN = (140, 124, 100)
PLAZA_GREY = (116, 108, 100)
PLAZA_DISC = (108, 98, 91)
COW_LAWN = [(-207.0, -67.0), (-204.8, -74.0), (-198.8, -73.0), (-201.0, -65.0)]
COW_AT = (-203.4, -70.2)
SOUTH_DISCS = ((-201.0, -54.0), (-186.3, -81.5), (-198.3, -87.0))
NORTH_PLAZA = [(-292.5, 147.0), (-283.0, 120.2), (-257.0, 129.5), (-254.5, 131.5), (-254.5, 157.5), (-265.5, 158.5)]


def _pier_tex(name):
    """The south plaza (the cow's): pink paving crossed by dark strips, buff paving south of the fourth strip and tan
    south of the fifth."""
    def paint(d, P):
        far = 80.0
        d.rectangle([0, 0, 9999, 9999], fill=PLAZA_PINK)
        # south of strip 4 (through (-211.5, -83.5) and (-180, -77)): buff; south of strip 5: tan
        d.polygon([P(-211.5 - far, -83.5 - far * 0.206), P(-180.0 + far, -77.0 + far * 0.206), P(-180.0 + far, -200), P(-211.5 - far, -200)], fill=PLAZA_BUFF)
        d.polygon([P(-207.5 - far, -93.5 - far * 0.22), P(-183.0 + far, -88.0 + far * 0.22), P(-183.0 + far, -200), P(-207.5 - far, -200)], fill=PLAZA_TAN)
        w = 7
        for a, b in (((-220.0, -57.5), (-188.5, -52.5)), ((-219.0, -62.5), (-188.0, -57.5)), ((-214.5, -72.5), (-187.0, -68.3)),
                     ((-211.5, -83.5), (-180.0, -77.0)), ((-207.5, -93.5), (-183.0, -88.0)),
                     ((-199.0, -50.0), (-180.0, -76.5)), ((-215.0, -75.0), (-200.0, -97.0))):
            d.line([P(*a), P(*b)], fill=PLAZA_STRIP, width=w)
    _world_tex(name, -240.0, -112.0, 72.0, 80.0, 8, paint)


def _north_plaza_tex(name):
    """The north plaza (opposite La Trobe Street): pink panels between dark strips round a grey paved square, a buff
    band along its north edge and two dark round insets."""
    def paint(d, P):
        d.rectangle([0, 0, 9999, 9999], fill=PLAZA_PINK)
        d.polygon([P(-294.0, 145.0), P(-262.0, 152.5), P(-252.0, 153.5), P(-252.0, 162.0), P(-294.0, 162.0)], fill=PLAZA_BUFF)
        d.polygon([P(-277.3, 144.7), P(-275.2, 130.2), P(-258.2, 132.9), P(-259.0, 147.8)], fill=PLAZA_GREY)
        w = 6
        for a, b in (((-290.9, 145.0), (-277.3, 145.6)), ((-281.5, 146.0), (-258.0, 152.8)), ((-288.2, 136.1), (-276.7, 137.8)),
                     ((-285.3, 129.6), (-275.2, 131.1)), ((-284.7, 124.3), (-273.2, 125.0)), ((-287.6, 144.7), (-285.3, 129.6)),
                     ((-277.3, 144.7), (-275.2, 130.2)), ((-261.0, 155.5), (-257.0, 129.7)), ((-275.2, 130.2), (-258.2, 132.9))):
            d.line([P(*a), P(*b)], fill=PLAZA_STRIP, width=w)
        for c, r in (((-265.4, 152.3), 2.4), ((-276.6, 126.2), 2.3)):
            d.ellipse([P(c[0] - r, c[1] + r), P(c[0] + r, c[1] - r)], fill=PLAZA_DISC)
    _world_tex(name, -300.0, 104.0, 64.0, 64.0, 8, paint)


def harbour_textures():
    flat("pine_leaf", (50, 74, 42), noise=5.0)   # round 16: the photos' mid-dark green
    flat("pine_bark", (84, 76, 68), noise=4.0)
    flat("pile_cap", (240, 240, 236), noise=1.0)
    flat("table_red", (186, 96, 84), noise=3.0)
    flat("umbrella", (236, 232, 222), noise=2.0)
    flat("mast_white", (230, 232, 232), noise=1.0)
    flat("lamp_head", (60, 64, 70), noise=2.0)
    flat("fin_yellow", (214, 180, 60), noise=3.0)
    for n_ in ("pine_leaf", "pine_bark", "pile_cap", "table_red", "umbrella", "mast_white", "lamp_head", "fin_yellow"):
        TILE[n_] = (4.0, 4.0)
    _flag_tex("flag_aus", "aus")
    _flag_tex("flag_abor", "aboriginal")
    _pier_tex("pier_pave")
    _north_plaza_tex("plaza_north")


def _out(q, ctr):
    """Face `q` wound so its normal (p1 - p0) x (p2 - p0) points away from `ctr`."""
    n = np.cross(np.subtract(q[1], q[0]), np.subtract(q[2], q[0]))
    m = np.mean(np.array(q, float), axis=0) - np.array(ctr, float)
    return q if float(np.dot(n, m)) >= 0.0 else q[::-1]


def _pine_pad(g, base, d, sd, L, w, up_, dn, zt, soft, rise=0.1):
    """One pad of Norfolk pine foliage: a wedge from `base` out `L` along `d`, a ridge `up_` over the branch over two
    lower edges `w` either side and `dn` under it, its full section 0.4 along, a blunt end turning up at the tip."""
    p0, p1, p2 = base, base + d * L * 0.4, base + d * L
    zr1, zr2 = zt + up_, zt + rise * L + up_ * 0.4
    ze1, ze2 = zt - dn, zt + rise * L - dn * 0.5
    ridge = [(*p0, zt + 0.05), (*p1, zr1), (*p2, zr2)]
    left = [(*p0, zt - 0.05), (*(p1 - sd * w), ze1), (*(p2 - sd * w * 0.45), ze2)]
    right = [(*p0, zt - 0.05), (*(p1 + sd * w), ze1), (*(p2 + sd * w * 0.45), ze2)]
    ctr = (*(base + d * L * 0.5), zt - dn * 0.3)
    for e1, e2 in ((ridge, left), (right, ridge), (left, right)):
        g.poly("pine_leaf", _out([e1[0], e2[1], e1[1]], ctr), soft=soft)
        g.poly("pine_leaf", _out([e1[1], e2[1], e2[2], e1[2]], ctr), soft=soft)
    g.poly("pine_leaf", _out([ridge[2], left[2], right[2]], ctr), soft=soft)


def norfolk_pine(g, c, z, h, rng):
    """A Norfolk Island pine on Harbour Esplanade, from the Harbour Esplanade photos (Wikimedia Commons "Harbour
    Esplanade, Docklands.jpg" and "2061 at Central Pier, Harbour Esp.jpg", reference only). Round 17c (PC check of
    17b: "thin, separate cones with gaps", where the photos show full, broad, dense crowns that close up along the
    footpath): a straight trunk bare for its lowest fifth, then whorls of eight branches about 0.075 of the
    height apart. Each branch carries a thick pad of foliage (a solid wedge, hanging more below the branch than it
    stands above it, as the photos' layered pads do), so the tiers read as stacked dense layers with only slits of
    sky between them; the crown is about 0.55 of the height across at its foot and narrows to a short leader."""
    g.prism(cylinder_ring(c, 0.06 + 0.014 * h, 8), z - 0.5, z + h, "pine_bark", top=None)
    c = np.array(c, float)
    z0 = z + h * rng.uniform(0.17, 0.22)
    gap = h * rng.uniform(0.07, 0.08)
    nt = max(4, int((z + h - 1.0 - z0) / gap) + 1)
    R = h * rng.uniform(0.26, 0.3)
    a0 = rng.uniform(0, 2 * math.pi)
    for k in range(nt):
        zt = z0 + gap * k
        f = 1.0 - (zt - z0) / max(z + h - z0, 1e-3)
        rt = 0.45 + (R - 0.45) * f ** 0.7
        nb = 8
        a0 += math.pi / nb + rng.uniform(-0.2, 0.2)      # each tier turned from the one under it
        # round 17c PC check (pale sage upper tiers over dark lower ones): each tier shades from the trunk at its
        # own height, so every tier takes the light alike, as the photos' crowns do
        soft = (c[0], c[1], zt - 0.3)
        for j in range(nb):
            a = a0 + 2 * math.pi * j / nb + rng.uniform(-0.12, 0.12)
            d = np.array([math.cos(a), math.sin(a)])
            sd = np.array([-d[1], d[0]])
            L = rt * rng.uniform(0.88, 1.05)
            w = max(0.35, 0.3 * L)                   # the pad's half width
            up_, dn = max(0.1, 0.04 * L), max(0.25, 0.11 * L)   # its depth over and under the branch
            # the pad: a wedge, a ridge along the branch over two lower edges either side, from a point at the trunk
            # through its full section 0.4 along to a blunt end at the tip turning up a little
            # round 17d PC check (the lowest tiers read as wide flat plates): the bottom tiers hang, their tips
            # dipping instead of turning up, and carry deeper foliage, as old lower whorls do in the photos
            low = f > 0.8
            _pine_pad(g, c + d * 0.1, d, sd, L, w, up_, dn * (1.5 if low else 1.0), zt, soft, -0.12 if low else 0.1)
            # round 17c PC check ("each tier a flat cut-out pad"): the lower tiers carry a side spray
            # off each branch (the crown's lower half), turned 30 degrees out, so a tier's edge breaks up into tufts as in the photos
            if f > 0.6:
                for sgn in (-1.0, 1.0):
                    an = a + sgn * math.radians(30.0 + rng.uniform(-8, 8))
                    d2 = np.array([math.cos(an), math.sin(an)])
                    L2 = L * rng.uniform(0.38, 0.48)
                    _pine_pad(g, c + d * L * 0.45, d2, np.array([-d2[1], d2[0]]), L2, w * 0.55, up_ * 0.7, dn * 0.7,
                              zt + 0.04 * L - 0.1, soft)
    # the leader over the last tier
    zl = z0 + gap * (nt - 1)
    for dd in ((0.25, 0.0), (0.0, 0.25)):
        g.poly("pine_leaf", [(c[0] - dd[0], c[1] - dd[1], zl), (c[0] + dd[0], c[1] + dd[1], zl),
                             (c[0], c[1], z + h + 0.3)], soft=soft)


def norfolk_pines(g):
    """Round 16: the City of Melbourne tree register's conifers on Harbour Esplanade (surrounds.council_trees), each
    at its surveyed spot and sized from its trunk (surrounds.tree_size); the register's figs, planes and palms there
    are drawn with the other street trees (trees.bin)."""
    rng = np.random.default_rng(57)
    g.lift = 0.0
    n = 0
    for e, n_, name, dbh, age in sorted(S.council_trees(), key=lambda t: (t[0], t[1])):
        if not S.is_harbour_conifer(e, n_, name):
            continue
        h, _r = S.tree_size(name, dbh, age)
        # round 17c: the register's generic girth-to-height rule made them about 9 m; the photos show the pines
        # about twice the 7-8 m tram poles beside them. A Norfolk Island pine runs tall for its girth: 3 m plus
        # 0.45 m a centimetre (a 22 cm trunk, the register's median here, is 13 m)
        if name == "Norfolk Island Pine":
            h = float(np.clip(3.0 + 0.45 * (dbh if dbh and dbh > 0 else 20.0), 4.0, 30.0))
        norfolk_pine(g, (e, n_), float(land.z(e, n_)) - 0.05, h, rng)
        n += 1
    print("norfolk pines", n)


def west_deck_dressing(g):
    """On the west concourse deck (photos 1, 3, 4): rows of red picnic tables under white umbrellas, three flagpoles
    by the balustrade (Australian and Aboriginal flags) and two tall white lamp masts with floodlight heads."""
    g.lift = 0.0
    u = WEST_U
    v = np.array([-u[1], u[0]])
    for i, c in enumerate(WEST_TABLES):
        c = np.array(c)
        q = [tuple(c + u * a + v * b) for a, b in ((-0.9, -0.4), (0.9, -0.4), (0.9, 0.4), (-0.9, 0.4))]
        g.prism(q, DECK_Z + 0.70, DECK_Z + 0.76, "table_red", top="table_red", bottom="table_red")
        for sb in (-0.75, 0.75):
            qb = [tuple(c + u * a + v * b) for a, b in ((-0.9, sb - 0.14), (0.9, sb - 0.14), (0.9, sb + 0.14), (-0.9, sb + 0.14))]
            g.prism(qb, DECK_Z + 0.42, DECK_Z + 0.47, "table_red", top="table_red", bottom="table_red")
        for a in (-0.7, 0.7):
            p = c + u * a
            g.prism(cylinder_ring(tuple(p), 0.05, 4), DECK_Z, DECK_Z + 0.72, "steel_dark", top=None)
        if i % 2 == 0:
            g.prism(cylinder_ring(tuple(c), 0.04, 5), DECK_Z + 0.76, DECK_Z + 2.6, "steel_dark", top=None)
            r = 1.5
            corners = [c + (u * sa + v * sb) * r for sa, sb in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            top = (c[0], c[1], DECK_Z + 3.0)
            for k in range(4):
                a_, b_ = corners[k], corners[(k + 1) % 4]
                g.poly("umbrella", [(*a_, DECK_Z + 2.45), (*b_, DECK_Z + 2.45), top])
    for i, c in enumerate(WEST_FLAGS):
        g.prism(cylinder_ring(c, 0.07, 6), DECK_Z, DECK_Z + 11.0, "mast_white", top="mast_white")
        a, b = np.array(c), np.array(c) - v * 1.8
        mat = "flag_abor" if i == 1 else "flag_aus"
        g.poly(mat, [(*a, DECK_Z + 9.9), (*b, DECK_Z + 9.9), (*b, DECK_Z + 10.8), (*a, DECK_Z + 10.8)],
               [(0, 0), (1.8, 0), (1.8, 0.9), (0, 0.9)])
    for c in WEST_MASTS:
        g.prism(cylinder_ring(c, 0.32, 10), DECK_Z, DECK_Z + 18.0, "mast_white", top="mast_white")
        c = np.array(c)
        strut(g, "mast_white", (*(c - u * 1.4), DECK_Z + 18.0), (*(c + u * 1.4), DECK_Z + 18.0), 0.18)
        for a in (-1.2, -0.4, 0.4, 1.2):
            p = c + u * a - v * 0.25
            q = [tuple(p + u * sa + v * sb) for sa, sb in ((-0.3, -0.2), (0.3, -0.2), (0.3, 0.2), (-0.3, 0.2))]
            g.prism(q, DECK_Z + 18.1, DECK_Z + 18.6, "lamp_head", top="lamp_head", bottom="lamp_head")


def sunset_plaza(g):
    """The south wharf plaza on Harbour Esplanade (the cow's): its pink paving with dark strips, laid as a real surface
    on the land, and three round planted beds (_pier_tex; Esri satellite, 25 Nov 2025)."""
    ring = ccw([tuple(q) for q in S.SUNSET_PLAZA])
    g.lift = 0.0
    from shapely.geometry import Polygon as _P
    P = _P(ring)
    lo, hi = np.array(P.bounds[:2]), np.array(P.bounds[2:])
    for x0 in np.arange(lo[0], hi[0], 3.0):
        for y0 in np.arange(lo[1], hi[1], 3.0):
            cell = _P([(x0, y0), (x0 + 3, y0), (x0 + 3, y0 + 3), (x0, y0 + 3)]).intersection(P)
            if cell.is_empty or cell.geom_type != "Polygon" or cell.area < 0.01:
                continue
            pts = list(cell.exterior.coords)[:-1]
            pts = ccw(pts)
            g.poly("pier_pave", [(x, y, south_deck_z(x, y)) for x, y in pts], [(x, y) for x, y in pts])
    # the deck's edge wall down to the water (on the land side it stands inside the land)
    g.prism(ring, WATER_Z - 0.5, SOUTH_DECK_Z - 0.02, "concrete_deck", top=None)
    for c in SOUTH_DISCS:   # the three round planted beds, where the 2025 satellite shows them
        z0 = south_deck_z(*c) - 0.04
        g.prism(cylinder_ring(c, 2.4, 20), z0, z0 + 0.5, "concrete_deck", top=None)
        g.cap("roof_garden", cylinder_ring(c, 2.2, 20), z0 + 0.45)


def build():
    import bpy
    import bmesh  # noqa: F401
    make_textures()
    W = osm_ways()
    g = Geo()
    # Round 12 (real land, land.py): heights read off Google Earth's 3D (NAB's top, the mural, the city massing's tops)
    # are above sea level and keep lift 0, their feet running down into the land; heights given above the ground
    # (OpenStreetMap, CTBUH, floor counts) stand on the lowest land under their footprint.
    # round 13b: Google Earth point picks on NAB's roof (obl_ne, 2026-11-26) read 71.4-73.4 m from its south end
    # (y -105) to its north end (y -25), and c_se's south roof edge 71.4-72.4 m; OpenStreetMap says 72 m. The 60 m of
    # round 12 was 12 m low.
    nab(g, W["221441430"][1], h=72.4)
    near_buildings(g, W)
    plaza_deck(g)
    south_podium(g)
    bourke_footbridge(g)
    gate9(g)
    gate4(g)
    sw_steps(g)
    gate6(g)
    gate8(g)
    norfolk_pines(g)
    west_deck_dressing(g)
    sunset_plaza(g)
    # round 13b: the two round vent stacks on 9966's roof in c_sw's foreground, picked in Google Earth (2026-11-26):
    # flat ribbed caps at 45.4 m, about 4.6 m across, centred (-198.7, -219.8) and (-190.9, -215.8); the left stack's
    # foot picks 38.4 m. Steel shafts about 2.6 m across under the caps.
    g.lift = 0.0
    for c_ in ((-198.7, -219.8), (-190.9, -215.8)):
        # round 14 (scan): the shafts started at 38.0 over 9966's roof at 32.4, 5.6 m in the air: they run down to it
        g.prism(cylinder_ring(c_, 1.3, 16), 32.3, 44.8, "steel", top=None)
        g.prism(cylinder_ring(c_, 2.3, 24), 44.8, 45.4, "steel", top="roof_grey", bottom="steel_dark")
    street_wall(g, W)
    g.lift = 0.0
    road_strips(g, W)
    wurundjeri_median(g, W)
    harbour_esplanade(g, W)
    track_strips(g, W)
    trains(g, W)
    g.lift = land.base(W["33261092"][1])
    seven(g, W["33261092"][1])
    g.lift = 0.0
    # round 12 (PC check of round 11: "the red/white mural building next to the Seven block is missing"): a navy block
    # against the north end of the Seven fin with a pale box on top; its north wall carries a red and white mural.
    # The mural's position and heights were picked in Google Earth from two views (c_ne and c_nw agree): a north-facing
    # wall at 92.8 m north, from 94.5 to 90 m west of the centre, 10-25 m up.
    # 1 Dec: that block is Gate 8's block L (gates68, built from the 2019 street views); the Google Earth stand-in left
    # here stood 1.6 m proud of its face. Its face is dressed from the person's 2019 view instead (navy_block_face).
    navy_block_face(g)
    g.lift = land.base(W["44158938"][1])
    round_office(g, W["44158938"][1], h=21.6)  # six floors in Google Earth's ge_vicpoint_b
    g.lift = max(land.base(W["1246185747"][1]), SOUTH_DECK_Z)   # it stands on the south wharf plaza's deck
    ferry(g, W["1246185747"][1])
    # Victoria Point (128 m, 2006): a curved glass tower, recessed balconies behind white slab edges
    # Round 11 (PC check): it read a plain grey slab; Google Earth shows white slab edges and balustrades a floor
    # (about a third of each floor) over blue-grey glass, and a crown stepped back over planted terraces
    vp = W["296368687"][1]
    g.lift = land.base(vp)
    # Round 12 (PC check of round 11): crisper white edges over blue glass, and the crown stepped twice over planted
    # terraces
    banded(g, vp, 0.0, 110.0, 3.05, 0.4, 2.8, 0.45, "white_band", "vp_glass", parapet=1.2, top="roof_garden")
    banded(g, inset(vp, 3.5), 110.0, 119.0, 3.05, 0.4, 2.8, 0.45, "white_band", "vp_glass", parapet=1.2, top="roof_garden")
    banded(g, inset(vp, 7.0), 119.0, 128.0, 3.05, 0.4, 2.8, 0.45, "white_band", "vp_glass", parapet=1.5)
    for zt, ring_ in ((110.0, inset(vp, 1.7)), (119.0, inset(vp, 5.2))):  # round 14: on the terraces (were 1.2 m above them)
        for k, q in enumerate(ring_[::2]):
            tree(g, q, zt, 3.0, 1.2)
    # 720 Bourke (109 m, 2014): rippling white balcony slabs, planted (ge_nab_b)
    g.lift = land.base(W["332358301"][1])
    balconies(g, W["332358301"][1], 6.0, 109.0, 3.2, 1.6, wave=1.4, glass="bourke_glass", roof="atrium_glass")
    g.prism(W["332358301"][1], 0.0, 6.0, "podium_glass", top=None)
    # the two sawtooth towers north of the stadium (ge_north65_b): white frames, grey glass
    # Round 10: Google Earth close up (ext_135) shows white panel walls with dark punched windows, not ribbons
    g.lift = land.base(W["221441428"][1])
    # round 13 (PC check of round 12, ext_180): a heavy white lattice over dark glass; Lacrosse white with slot windows
    # round 18 (the person: "bizarre shit in the background", the orbit's jagged grey towers): the sawtooth one is
    # the balcony tower in Fairview's 2016 photo, not a lattice; both stand on two storeys of black glass
    # round 19 (Google Earth 3D, Jan 2026 mesh, elevation readout: street 10-11 m, podium roof 21-23, main roof 74-75, the
    # south end one floor lower at 71, the roof's plant screen to about 77; archive gate_refs/extra/latrobe_ge_*): a
    # podium of 11.5 m, the tower to 64 m above the street with its south end 3.5 m lower, and a louvred plant screen
    # set in on the roof
    from shapely.geometry import Polygon as _Plt, box as _blt
    from shapely import affinity as _aff
    ring_lt = W["221441428"][1]
    Plt = _Plt(ring_lt).buffer(0)
    mrr = list(Plt.minimum_rotated_rectangle.exterior.coords)[:4]
    e0 = np.subtract(mrr[1], mrr[0]); e1 = np.subtract(mrr[2], mrr[1])
    ax_ = e0 if np.linalg.norm(e0) > np.linalg.norm(e1) else e1
    ax_ = ax_ / np.linalg.norm(ax_)
    if ax_[1] > 0:
        ax_ = -ax_                       # pointing south
    proj = [float(np.dot(q, ax_)) for q in ring_lt]
    cut = max(proj) - 12.0               # the south 12 m of the tower is the lower part
    far = 500.0
    nrm = np.array([-ax_[1], ax_[0]])
    c0 = ax_ * cut
    south = _Plt([tuple(c0 + nrm * far), tuple(c0 - nrm * far), tuple(c0 - nrm * far + ax_ * far), tuple(c0 + nrm * far + ax_ * far)])
    g.prism(ring_lt, 0.0, 11.5, "podium_glass", top=None)
    for part, ztop in ((Plt.difference(south), 64.0), (Plt.intersection(south), 60.5)):
        geoms = getattr(part, "geoms", [part])
        for gm in geoms:
            if gm.geom_type == "Polygon" and gm.area > 4.0:
                g.prism(list(gm.exterior.coords)[:-1], 11.5, ztop, "balcony_saw", top="roof_grey")
    plant = Plt.difference(south).buffer(-6.0, join_style=2)
    for gm in getattr(plant, "geoms", [plant]):
        if gm.geom_type == "Polygon" and gm.area > 4.0:
            g.prism(list(gm.exterior.coords)[:-1], 64.0, 66.5, "louvre_grey", top=None)
    g.lift = land.base(W["992236548"][1])
    g.prism(W["992236548"][1], 0.0, 8.0, "podium_glass", top=None)
    g.prism(W["992236548"][1], 8.0, 70.0, "slot_white", top="roof_grey")
    g.lift = 0.0
    # the two ferry jetties (OpenStreetMap ways 711957749 and 711957750, split into pontoon and gangway)
    ferry_jetty(g, [(-261.1, -72.3), (-259.9, -75.6), (-245.0, -70.5), (-236.5, -67.6), (-236.8, -66.6),
                    (-237.7, -64.3), (-246.1, -67.2)],
                top=[(-220.2, -61.1), (-220.9, -58.8)], foot=[(-237.7, -64.3), (-236.8, -66.6)])
    ferry_jetty(g, [(-253.9, -107.7), (-216.1, -95.3), (-215.4, -97.4), (-215.0, -98.1), (-252.8, -111.2)],
                top=[(-209.1, -93.0), (-208.4, -95.2)], foot=[(-215.4, -97.4), (-216.1, -95.3)])
    # NewQuay Marina's walkway and finger pontoons, and the jetty off its south-west corner (OpenStreetMap, from
    # nearmap; they match the Esri z19 image to about a metre). Open water in round 19 (board 11). The boats moored
    # there change from day to day and are not placed.
    for wid in ("111589995", "111589993"):
        pontoons(g, W[wid][1])
    quay_edge(g, W["23368547"][1], (-560.0, -296.0, 60.0, 260.0))
    # 8 Dec (B6): the same wall and strip along Harbour Esplanade's own edge, by the two wharf plazas
    from shapely.geometry import Polygon as _Pq
    quay_edge(g, W["23368547"][1], (-296.0, -150.0, -160.0, 260.0),
              skip=[_Pq(NORTH_PLAZA).buffer(6.0), _Pq(S.SUNSET_PLAZA).buffer(6.0), _Pq(W["1246185747"][1]).buffer(6.0)])
    gantries(g, W)
    g.lift = land.base(W["33261083"][1])
    southern_cross(g, W["33261083"][1])
    g.lift = WATER_Z
    water_ring = [tuple(q) for q in W["23368547"][1]]
    def in_water(pt):
        return _inside(pt, water_ring)
    # round 17c: the band north of the plaza is gone too, for the same reason as the one south of it (below)
    # round 17c (PC check of 17b: by the red harbour plaza a field of grey pyramids that read as a broken mesh): the
    # band south of the plaza is gone. The land data runs on flat over the water there (rocks()), so armour stood
    # proud on a floor, where the harbour's edge is the promenade's timber deck over the water
    # the pile fields off Harbour Esplanade: either side of the ferry plaza, and either side of the pink-paved plaza up to the
    # north harbour plaza, each pile where the satellite shows its cap (fit/piles_from_sat.py, Esri z19; round 19 set
    # only the ferry plaza's two fields, by hand, the north one 25 m too far north)
    g.lift = 0.0
    pink_plaza(g)
    fields = json.load(open(os.path.join(HERE, "fit", "piles.json")))
    for f in sorted(fields):
        for k, c in enumerate(fields[f]):
            pile(g, c, k)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    # round 18: the round-15 Town Square cut is gone: gates.glb never built that frontage (the hole at Gates 2&3);
    # stadium_square() builds it here
    for mat, faces in g.parts.items():
        V, F, UV = [], [], []
        for pts, uvs in faces:
            o = len(V)
            V += pts
            F.append(list(range(o, o + len(pts))))
            UV.append(uvs)
        me = bpy.data.meshes.new(mat)
        me.from_pydata(V, [], F)
        me.update()
        if mat in g.soft:
            # round 16: leaves shade round their crown's middle, a little upward, like a real crown's soft light
            loops = []
            for fi, (pts, _uv) in enumerate(faces):
                c = g.soft[mat].get(fi)
                P = np.array(pts, float)
                if c is None:
                    fn = np.cross(P[1] - P[0], P[2] - P[0])
                    loops += [fn / (np.linalg.norm(fn) or 1.0)] * len(pts)
                    continue
                if c[0] == "pts":
                    for q, cc in zip(P, c[1]):
                        v = q - np.array(cc)
                        v[2] *= 1.6
                        v = v / (np.linalg.norm(v) or 1.0) + np.array([0.0, 0.0, 0.7])
                        loops.append(v / np.linalg.norm(v))
                    continue
                if c[0] == "axis":
                    for q in P:
                        v = np.array((q[0] - c[1], q[1] - c[2], 0.0))
                        loops.append(v / (np.linalg.norm(v) or 1.0))
                    continue
                for q in P:
                    v = q - np.array(c)
                    v[2] *= 1.6
                    v = v / (np.linalg.norm(v) or 1.0) + np.array([0.0, 0.0, 0.7])
                    loops.append(v / np.linalg.norm(v))
            me.normals_split_custom_set([tuple(map(float, v)) for v in loops])
        tu, tv = TILE.get(mat, (4.0, 4.0))
        ul = me.uv_layers.new(name="UVMap")
        for poly, uv in zip(me.polygons, UV):
            for k, li in enumerate(poly.loop_indices):
                ul.data[li].uv = (uv[k][0] / tu, uv[k][1] / tv)
        m = bpy.data.materials.new(mat)
        m.use_nodes = True
        # round 18c (fault scan: signs read mirror-image from behind): printed boards show their print from the front
        # only; a dark back plate (stadium_square) is what you see from behind
        m.use_backface_culling = mat.startswith("lm_sign_")
        nt = m.node_tree
        b = nt.nodes["Principled BSDF"]
        tx = nt.nodes.new("ShaderNodeTexImage")
        tx.image = bpy.data.images.load(os.path.join(TEX, mat + ".png"))
        nt.links.new(tx.outputs["Color"], b.inputs["Base Color"])
        # grey_glass: matt enough that the sky does not turn the towers blue (PC check round 3)
        b.inputs["Roughness"].default_value = 0.7 if mat == "grey_glass" else (0.35 if ("glass" in mat or mat == "podium_curtain") else 0.85)
        if mat in FOLIAGE:   # round 16 (the person: "the trees look too reflective"): leaves are matte
            b.inputs["Roughness"].default_value = 1.0
            b.inputs["Specular IOR Level"].default_value = 0.0
        if mat in ("sq_column", "sq_band", "sq_mullion", "sq_red", "g1_facet"):   # round 18c: champagne-silver metal (daytime photo)
            b.inputs["Metallic"].default_value = 0.45
            b.inputs["Roughness"].default_value = 0.4
        if mat == "podium_curtain":   # round 14b: reflective, as Google Earth's dark glass
            b.inputs["Metallic"].default_value = 0.55
            b.inputs["Roughness"].default_value = 0.18
        if mat == "sq_ceiling":   # round 18: Stadium Square's soffits are lit by downlights day and night (photos)
            nt.links.new(tx.outputs["Color"], b.inputs["Emission Color"])
            b.inputs["Emission Strength"].default_value = 0.25
        if mat.startswith("lm_sign_sq_num"):   # round 18c: no glow; the colour would light the column's face too
            pass
        elif mat.startswith("lm_sign"):   # round 14: the new board glows a little, like the stadium's own (build2.py, 0.25)
            nt.links.new(tx.outputs["Color"], b.inputs["Emission Color"])
            b.inputs["Emission Strength"].default_value = 0.12   # round 14b: 0.25 read too bright against the podium
        me.materials.append(m)
        ob = bpy.data.objects.new(mat, me)
        sc.collection.objects.link(ob)
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(OUT), export_format="GLB", export_apply=True)
    print("wrote", os.path.abspath(OUT), {k: len(v) for k, v in g.parts.items()})
    # one draw per look, not per material (tools/grounds/atlas_glb.py; the outside audit of 2026-11-28)
    import subprocess
    subprocess.run(["python3", os.path.join(HERE, "..", "atlas_glb.py"), os.path.abspath(OUT), os.path.abspath(OUT)],
                   check=True)


if __name__ == "__main__":
    build()
