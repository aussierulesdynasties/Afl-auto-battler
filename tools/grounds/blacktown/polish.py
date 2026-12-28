"""polish.py IN OUT : Blacktown International Sportspark, 26 Dec 2026 pass over the finished blacktown.glb (no Blender). IN holds blacktown.glb as it was.

Measured on four photos solved together with the aerial (floodlight masts, thirteen roof masts, roof corners and fence land within 0-4 px): the stand from its north end (2009), the whole stand
from the east, and two aerials (from the south-east and from the north-east).
 * the grandstand: it was seats, a roof and posts with the sky showing through. Now the terrace at its real height (3.6 m, it stood 1.8 m too high), the upper storey with its two yellow bands and window
   strip, the charcoal south half with its glazed front, concrete end wall, raking white columns running up into the thirteen roof masts, three tunnels to the field, end stairs, deck, rear block
 * the banks: green grass all round (they were bare sand on the east and south sides)
 * the fence: steel railing with gates in front of the stand, the white palisade everywhere else, no gap all the way round
"""
import sys, os, math, io, numpy as np, shapely
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from glbkit import Kit, quad, box, beam, tube
from PIL import Image
IN, OUT = sys.argv[1:3]; k = Kit(IN + "/blacktown.glb"); before = sum(int(p.keep.sum()) for p in k.prims)
UP = np.array([0, 1.0, 0]); CX, CZ, S = 15.76, -6.19, 1.2        # the stand is an arc: R from this centre (S sets its front rail on the fence line), b degrees round from west to south
def P(R, b, y=0.0): t = math.radians(b); return np.array([CX - (R + S) * math.cos(t), y, CZ + (R + S) * math.sin(t)])
def deg(m, R=100): return math.degrees(m / (R + S))
F = [36.738 - 4.1882 * i for i in range(13)]                      # the thirteen frames, south to north
NW_, SW_, NE_, SE_ = -12.7, 36.2, -14.3, 37.15                     # north wall, south wall, deck's north end, terrace's south end

# ---- paints
def noise(n, s, seed):
    f = np.fft.fft2(np.random.default_rng(seed).normal(size=(n, n))); q = np.hypot(*np.meshgrid(np.fft.fftfreq(n), np.fft.fftfreq(n))); a = np.real(np.fft.ifft2(f * np.exp(-(q * s) ** 2 * 6))); return (a - a.mean()) / a.std()
def png(a): b = io.BytesIO(); Image.fromarray(np.clip(a, 0, 255).astype("u1")).save(b, "PNG"); return b.getvalue()
g3 = lambda a: np.repeat(np.clip(a, .2, 1)[..., None], 3, 2) * 255
conc = .92 + .025 * noise(256, 1.5, 1) + .03 * noise(256, 20, 2); joint = conc.copy(); joint[:2] *= .72; joint[:, :2] *= .72; joint[128:130] *= .86
rib = np.tile(np.array([.78, .9, .98, 1, 1, .98, .92, .84])[:, None], (8, 64)); seam = np.ones((8, 64)); seam[:, :2] = .80; seam[:, 2:4] = .93
soft = .84 + .05 * noise(512, 1.5, 4) + .05 * noise(512, 9, 5) + .05 * noise(512, 60, 6)
block = .90 + .03 * noise(256, 2, 7); block[::32] *= .72; block[1::32] *= .72
for r in range(8): block[r * 32:r * 32 + 32, (r % 2) * 32::64] *= .72
TILE = {}
def paint(n, c, r=.85, m=0.0, tex=None, tile=(1, 1), **kw): k.paint(n, c, r, m, tex=None if tex is None else png(g3(tex)), **kw); TILE[n] = tile
paint("bt_conc", (188, 184, 176), .9, tex=joint, tile=(2.4, 2.4)); paint("bt_tread", (150, 149, 146), .92, tex=conc, tile=(3, 3)); paint("bt_step", (206, 204, 198), .9, tex=conc, tile=(3, 3)); paint("bt_deck", (164, 162, 158), .92, tex=conc, tile=(4, 4))
paint("bt_char", (62, 66, 74), .6, .1, tex=rib, tile=(8, 1.6)); paint("bt_yellow", (248, 200, 26), .5); paint("bt_glass", (40, 52, 62), .1, .3); paint("bt_strip", (92, 124, 146), .12, .2); paint("bt_dark", (26, 27, 30), .85)
paint("bt_white", (236, 237, 236), .5); paint("bt_roof", (184, 186, 187), .5, .1, tex=seam, tile=(.75, 1)); paint("bt_soffit", (52, 53, 56), .8); paint("bt_raft", (166, 160, 144), .7); paint("bt_galv", (158, 163, 166), .45, .4); paint("bt_block", (104, 106, 110), .9, tex=block, tile=(3.2, 1.6))
paint("bt_bank", (104, 128, 56), .96, tex=soft, tile=(12, 12))
Y_ = {}
def add(m, V, uv=None, node="stand"):
    V = np.asarray(V, float).reshape(-1, 3, 3)
    if uv is None:      # flat on: along the arc or across it by which way the face looks
        n = np.abs(np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])); fl = n[:, 1] > np.hypot(n[:, 0], n[:, 2]); d = V[..., [0, 2]] - [CX, CZ]; R = np.hypot(d[..., 0], d[..., 1]); A = np.arctan2(d[..., 1], -d[..., 0]) * 105
        side = np.abs(R.max(1) - R.min(1)) > np.abs(A.max(1) - A.min(1)); u = np.where(side[:, None], R, A); uv = np.stack([np.where(fl[:, None], A, u), np.where(fl[:, None], R, -V[..., 1])], -1) / TILE.get(m, (1, 1))
        if m == "bt_bank": uv = V[..., [0, 2]] / 12.0
    k.add(m, V, uv=uv, node=node)
def arc(m, b0, b1, R0, y0, R1, y1, st=1.5, node="stand"):        # a strip along the arc between two lines (R0, y0) and (R1, y1)
    n = max(1, math.ceil(abs(b1 - b0) / st - 1e-6)); B = np.linspace(b0, b1, n + 1); y = lambda v, b: v(b) if callable(v) else v
    add(m, np.concatenate([quad(P(R0, a, y(y0, a)), P(R0, c, y(y0, c)), P(R1, c, y(y1, c)), P(R1, a, y(y1, a))) for a, c in zip(B[:-1], B[1:])]), node=node)
def side(m, b, pts, node="stand"):                               # an upright face across the arc: outline in (R, y)
    g = shapely.Polygon(pts); add(m, np.concatenate([[[P(q[0], b, q[1]) for q in np.array(t.exterior.coords)[:3]]] for t in shapely.constrained_delaunay_triangles(g).geoms]), node=node)
def bar(m, a, c, w=.05, h=None, node="stand"): add(m, beam(a, c, w, h or w, UP if abs((c - a)[1]) < .9 * np.linalg.norm(c - a) else np.array([1.0, 0, 0])), node=node)
def slab(m, b0, b1, R0, R1, y0, y1, st=1.5, ends=True):          # a block of the ring
    arc(m, b0, b1, R0, y1, R1, y1, st); arc(m, b0, b1, R0, y0, R1, y0, st); arc(m, b0, b1, R0, y0, R0, y1, st); arc(m, b0, b1, R1, y0, R1, y1, st)
    if ends: [side(m, b, [(R0, y0), (R1, y0), (R1, y1), (R0, y1)]) for b in (b0, b1)]
def rail(pts, h=1.05, gap=1.5, bal=.14, mid=False, m="bt_galv"):  # posts, top and bottom rails, thin uprights: along points (R, b, y)
    Q = [P(*p) for p in pts]
    for a, c in zip(Q[:-1], Q[1:]):
        L = np.linalg.norm(c - a); n = max(1, round(L / gap)); d = (c - a) / L; hd = np.cross(d, UP); hd /= np.linalg.norm(hd)
        bar(m, a + UP * h, c + UP * h, .05); bar(m, a + UP * .1, c + UP * .1, .035); [bar(m, a + (c - a) * i / n, a + (c - a) * i / n + UP * h, .05) for i in range(n + 1)]
        if bal: nb = int(L / bal); w = d * .009; add(m, np.concatenate([quad(q + UP * .1 - w, q + UP * .1 + w, q + UP * h + w, q + UP * h - w) for q in (a + (c - a) * (i + .5) / nb for i in range(nb))]))
RFx = lambda R: 11.78 - (R - 95.0) * .0328                        # the roof's top; its underside .22 below

# ---- out with the old stand; the banks all grass
k.drop("roofs", ""); k.drop("stands", ""); k.drop("seat_posts", "")
pol = lambda c: (np.hypot(c[:, 0] - CX, c[:, 2] - CZ), np.degrees(np.arctan2(c[:, 2] - CZ, -(c[:, 0] - CX))))
for p in [p for p in k.prims if p.node == "detail" and p.mat in ("render_bt", "roof_bt", "roof_lamps", "steel_white")]: p.keep[:] = False
k.move("detail_outer_far", "roof_bt", None, "roof_white_bt")      # the hall behind the stand has a white roof (both aerials), it was sand
k.clone("ground_outside_bt", "bt_outer", baseColorFactor=[.52, .75, .58, 1]); k.move("outside_far", "ground_outside_bt", None, "bt_outer")      # the land outside the bank is dry olive grass
k.move("outside_far", "bt_outer", lambda c: (pol(c)[0] > 116) & (pol(c)[0] < 130) & (pol(c)[1] > -15) & (pol(c)[1] < 14.5), "asphalt_bt")      # the lane right behind the stand is asphalt up to its columns
k.drop("detail", "paving", lambda c: pol(c)[0] < 122.5); k.drop("detail", "steel_galv", lambda c: (pol(c)[0] < 122) & (pol(c)[1] > -20) & (pol(c)[1] < 45))
for m in ("bank_dry_bt", "grass_bank"):
    for p in k.find("concourse", m): add("bt_bank", p.V[p.keep], node="concourse")
    k.drop("concourse", m)
# the fence: white palisade kept, but the stand's own railing in front of the stand
fb0, fb1 = -14.6, SE_ + .5; front = lambda c: (pol(c)[1] > fb0) & (pol(c)[1] < fb1) & (c[:, 0] < -40)
fp = k.find("fence", "pickets")[0].V.reshape(-1, 3); r_, b_ = pol(fp); o = (b_ > -22) & (b_ < 46) & (fp[:, 0] < -40); q = np.argsort(b_[o]); FR = lambda b: float(np.interp(b, b_[o][q], r_[o][q])) - S; k.drop("fence", "", front)

# ---- the terrace: ten rows of .33 m from .35 m up, .88 m deep; tunnels 1.5 m wide under rows eight to ten; stairs beside each tunnel, four more aisles, one at each end
N, R0, T, Y0, H = 10, 95.6, .88, .35, .33; RW, YW = R0 + N * T, 3.6; Rk = lambda i: R0 + T * i; Yk = lambda i: Y0 + H * i
SL = [7.5, 3.3, -5.3]; KS = 7; hw, sw = .45, .70                  # a tunnel's half width and its stairs' width, degrees
AI = [(11.9, .36), (20.0, .36), (28.4, .36), (SE_ - .62, .62)]; ST = [(c + sg * (hw + .06 + sw / 2), sw / 2) for c in SL for sg in (-1, 1)]; TN = -13.1
def runs(b0, b1, holes):
    out = []; b = b0
    for a, c in sorted(holes): 
        if a > b: out.append((b, a))
        b = max(b, c)
    return out + [(b, b1)] if b < b1 else out
sl = [(c - hw, c + hw) for c in SL]
for i in range(N):
    for a, c in (runs(TN, SE_, sl) if i < KS else [(TN, SE_)]): arc("bt_tread", a, c, Rk(i), Yk(i - 1) if i else .0, Rk(i), Yk(i)); arc("bt_tread", a, c, Rk(i), Yk(i), Rk(i + 1), Yk(i))
arc("bt_tread", TN, SE_, RW, Yk(N - 1), RW, YW)
for c in SL:
    for b in (c - hw, c + hw): side("bt_conc", b, [(Rk(0) - .02, .0)] + [q for i in range(KS) for q in ((Rk(i) - .02, Yk(i) + .12), (Rk(i + 1) - .02, Yk(i) + .12))] + [(Rk(KS), .0)])
    top = Yk(KS); arc("bt_conc", c - hw - .1, c + hw + .1, Rk(KS) - .02, 2.45, Rk(KS) - .02, top + .95); arc("bt_conc", c - hw - .1, c + hw + .1, Rk(KS) + .14, top, Rk(KS) + .14, top + .95); arc("bt_conc", c - hw - .1, c + hw + .1, Rk(KS) - .02, top + .95, Rk(KS) + .14, top + .95)
    [side("bt_conc", b, [(Rk(KS) - .02, 2.45), (Rk(KS) + .14, 2.45), (Rk(KS) + .14, top + .95), (Rk(KS) - .02, top + .95)]) for b in (c - hw - .1, c + hw + .1)]
    arc("bt_deck", c - hw, c + hw, FR(c) + .05, .06, RW, .06); arc("bt_dark", c - hw, c + hw, Rk(KS), 2.45, RW, 2.45); arc("bt_dark", c - hw, c + hw, RW, .0, RW, 2.5); [side("bt_dark", b, [(Rk(KS), 0), (RW, 0), (RW, 2.45), (Rk(KS), 2.45)]) for b in (c - hw, c + hw)]
    for sg in (-1, 1): b = c + sg * (hw + .05); rail([(Rk(0) - .1, b, Y0), (Rk(KS) - .02, b, Yk(KS - 1) + .12)], 1.0, 1.4, .16)
    rail([(Rk(KS) + .06, c - hw - .05, top + .95 - 1.0), (Rk(KS) + .06, c + hw + .05, top + .95 - 1.0)], 1.05, 1.6, None)
for c, w in AI + ST:
    for i in range(1, N): arc("bt_step", c - w, c + w, Rk(i) - .42, Yk(i - 1) + H / 2, Rk(i), Yk(i - 1) + H / 2); arc("bt_step", c - w, c + w, Rk(i) - .42, Yk(i - 1), Rk(i) - .42, Yk(i - 1) + H / 2); arc("bt_step", c - w, c + w, Rk(i), Yk(i) + .006, Rk(i) + .34, Yk(i) + .006)
    arc("bt_step", c - w, c + w, RW - .4, Yk(N - 1) + .14, RW, Yk(N - 1) + .14); arc("bt_step", c - w, c + w, RW - .4, Yk(N - 1), RW - .4, Yk(N - 1) + .14); arc("bt_step", c - w, c + w, Rk(0) - .32, .19, Rk(0), .19); arc("bt_step", c - w, c + w, Rk(0) - .32, .0, Rk(0) - .32, .19)
arc("bt_deck", fb0, fb1, 94.3, .03, R0, .03)
# south end: a wall beside the last stair, open deck and steel stairs down to the back
side("bt_conc", SE_, [(R0, 0)] + [q for i in range(N) for q in ((Rk(i), Yk(i) + .9), (Rk(i + 1), Yk(i) + .9))] + [(RW, YW), (107.6, YW), (107.6, 0)]); side("bt_conc", SE_ + .14, [(R0, 0)] + [q for i in range(N) for q in ((Rk(i), Yk(i) + .9), (Rk(i + 1), Yk(i) + .9))] + [(RW, YW), (107.6, YW), (107.6, 0)])
for i in range(N): arc("bt_conc", SE_, SE_ + .14, Rk(i), Yk(i) + .9, Rk(i + 1), Yk(i) + .9); arc("bt_conc", SE_, SE_ + .14, Rk(i), Yk(i - 1) + .9 if i else 0, Rk(i), Yk(i) + .9)
slab("bt_deck", SE_ + .14, 38.4, RW, 107.6, 3.3, YW); rail([(107.55, SE_ + .2, YW), (107.55, 37.5, YW)], 1.05, 1.4); rail([(RW + .05, SE_ + .2, YW), (RW + .05, 38.35, YW), (107.55, 38.35, YW)])
n = 21; a_, c_ = 37.55, 38.35
for i in range(n): y = YW - YW * (i + 1) / (n + 1); r = 107.6 + .28 * i; arc("bt_galv", a_, c_, r, y, r + .29, y); arc("bt_galv", a_, c_, r, y, r, y - .04)
for b in (a_, c_): bar("bt_galv", P(107.6, b, YW - .2), P(107.6 + .28 * n, b, .0), .06, .26); rail([(107.6, b, YW), (107.6 + .28 * n, b, .08)], 1.0, 1.4, .16)
[add("bt_conc", tube(P(107.3, b, 0), P(107.3, b, 3.3), .2, n=10)) for b in (37.6, 38.2)]

# ---- north end: the concrete stair with its two rails, the deck over a blockwork wall on round columns, the bank's edge brought up to it
n = 20; r0, r1 = 95.5, RW; ys = lambda i: .03 + (YW - .03) * i / n
for i in range(n): a, c = r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n; arc("bt_step", NE_, TN, a, ys(i), a, ys(i + 1)); arc("bt_step", NE_, TN, a, ys(i + 1), c, ys(i + 1))
sof = [(r0, 0), (r0 + .1, .25)] + [(r1, YW)] + [(r1, YW - .4), (r0 + 1.1, .0)]
for b in (NE_, NE_ + .12): side("bt_conc", b, [(r0, 0), (r0, .28), (r1 - .1, YW + .12), (r1, YW + .12), (r1, YW - .42), (r0 + 1.0, 0)])
arc("bt_conc", NE_, NE_ + .12, r0, .28, r1 - .1, YW + .12); arc("bt_conc", NE_, TN, r0 + 1.0, 0, r1, YW - .42)
for b in (NE_ + .06, TN): rail([(r0 + .1, b, .15), (r1, b, YW + .06)], 1.0, 1.4)
side("bt_block", TN + .02, [(r0 + 1.0, 0), (r1, 0), (r1, YW - .42)]); side("bt_block", TN + .3, [(r1 - .1, 0), (119.2, 0), (119.2, YW - .35), (r1 - .1, YW - .35)])
NX = -15.6; RN = 109.4                                            # the deck reaches the bank's crest behind this line
slab("bt_deck", NE_, SE_ + .14, RW, 119.3, YW - .35, YW); slab("bt_deck", NX, NE_, RN, 119.3, YW - .35, YW)
for R in (99.4, 105.2, 112.0, 118.6): add("bt_conc", tube(P(R, NE_ + .3, -.05), P(R, NE_ + .3, YW - .35 if R > RW else (YW - .42) * (R - r0 - 1) / (r1 - r0 - 1)), .27, n=12))
rail([(RW, NE_ + .06, YW), (RN, NE_ + .06, YW), (RN, NX, YW), (110.4, NX, YW)]); rail([(114.6, NX, YW), (119.2, NX, YW)]); W_ = [NX + (13.6 - NX) * i / 15 for i in range(16)]; rail([(119.2, b, YW) for b in W_])
prof = [(98.0, .02), (100, .35), (103.9, 1.35), (106.7, 2.4), (109.4, 3.3), (110.6, 3.56), (114.4, 3.56), (117.5, 2.5), (120.5, .8), (122.4, -.35)]; far = [(98.0, .0), (100, .25), (103.9, 1.12), (106.7, 2.12), (109.4, 2.75), (110.6, 2.96), (114.4, 3.03), (117.5, 2.36), (120.5, .5), (122.4, -.4)]
for (a, ya), (c, yc), (_, fa), (_, fc) in zip(prof[:-1], prof[1:], far[:-1], far[1:]):
    for t0, t1 in ((0, .5), (.5, 1)): L = lambda u, v, t: u + (v - u) * t; add("bt_bank", quad(P(a, L(NX, -18.4, t0), L(ya, fa + .04, t0)), P(a, L(NX, -18.4, t1), L(ya, fa + .04, t1)), P(c, L(NX, -18.4, t1), L(yc, fc + .04, t1)), P(c, L(NX, -18.4, t0), L(yc, fc + .04, t0))), node="concourse")
    if c <= 110.7 or a >= 114.3:
        for b in (NX, NX + .14): side("bt_conc", b, [(a, -.5), (c, -.5), (c, yc + .1), (a, ya + .1)])
        arc("bt_conc", NX, NX + .14, a, ya + .1, c, yc + .1)
arc("bt_conc", NX, NX + .14, 98.0, -.1, 98.0, .12)

# ---- under the deck: plain concrete walls, columns along the back (no photo shows the back of the north half, so no doors are guessed there)
for b0, b1 in ((NE_ + .4, SW_),):
    arc("bt_conc", b0, b1, 116.5, -.4, 116.5, YW - .3); [side("bt_conc", b, [(107.6, 0), (116.5, -.4), (116.5, YW - .3), (107.6, YW - .3)]) for b in (b0, b1)]
arc("bt_deck", NE_ + .4, 14.0, 107.6, .035, 116.5, .035); arc("bt_deck", 14.0, 40.5, 107.6, .035, 122.6, .035); arc("bt_deck", 14.0, 40.5, 122.6, .035, 131.0, .035)      # the yard under and behind it is concrete
for f_ in F[4:]: add("bt_conc", tube(P(118.6, f_, -.4), P(118.6, f_, YW - .3), .25, n=10))

# the long ramp behind the stand ended at a blank wall: its landing now runs through to the deck, as on the aerial
for p in [p for p in k.prims if p.node == "detail" and p.mat == "conc_wall"]: c = p.V.mean(1); R, b = pol(c); p.keep &= ~((c[:, 0] < -80) & (np.abs(np.degrees(np.arctan2(p.V[..., 2] - CZ, -(p.V[..., 0] - CX))) - 15.38).max(1) < .12) & (R > 128))
slab("bt_deck", 13.6, 16.5, 119.3, 129.3, YW - .35, YW, 3); slab("bt_deck", 13.6, 15.45, 129.3, 133.75, YW - .35, YW, 3); side("bt_conc", 15.42, [(129.3, 0), (133.75, 0), (133.75, YW - .3), (129.3, YW - .3)])
def wall(R0_, b0, R1_, b1, w=.2):
    a, c = P(R0_, b0), P(R1_, b1); d = (c - a) / np.linalg.norm(c - a); m = (a + c) / 2 + UP * (YW + .37); add("bt_conc", box(m, (c - a) / 2, UP * .73, np.cross(d, UP) * w / 2))
wall(119.3, 13.66, 133.75, 13.66); wall(133.65, 13.6, 133.65, 15.4)
for R in (124.0, 129.6, 133.0): add("bt_conc", tube(P(R, 14.2, -.05), P(R, 14.2, YW - .3), .25, n=10))

# ---- the upper storey. North half: lower and upper yellow band, the window strip between them, dark glass over and under, columns showing behind the glass line
B0, B1 = NW_, 17.0; RF_, RG = 107.0, 108.1
def band(y0, y1): arc("bt_yellow", B0, B1, RF_, y0, RF_, y1); arc("bt_dark", B0, B1, RF_, y0, RG + .9, y0); arc("bt_yellow", B0, B1, RF_, y1, RG + .9, y1); [side("bt_yellow", b, [(RF_, y0), (RG + .1, y0), (RG + .1, y1), (RF_, y1)]) for b in (B0, B1)]
band(5.17, 6.15); band(7.73, 8.72)
arc("bt_glass", B0, B1, RG + .1, YW, RG + .1, 5.17); arc("bt_strip", B0, B1, RF_ + .15, 6.15, RF_ + .15, 7.73); [side("bt_strip", b, [(RF_ + .15, 6.15), (RG + .1, 6.15), (RG + .1, 7.73), (RF_ + .15, 7.73)]) for b in (B0, B1)]
arc("bt_glass", B0, B1, RG + .9, 8.72, RG + .9, RFx(109) - .2); side("bt_glass", B0, [(RF_ + .4, 8.72), (RG + .9, 8.72), (RG + .9, 10.4), (RF_ + .4, 10.4)]); side("bt_char", B1, [(RF_ + .15, YW), (112.5, YW), (112.5, RFx(112.5) - .2), (RG + .9, RFx(109) - .2), (RG + .9, 8.72), (RF_, 8.72), (RF_, 5.17), (RF_ + .15, 5.17)])
for b in np.linspace(B0, B1, 27): bar("bt_galv", P(RF_ + .13, b, 6.15), P(RF_ + .13, b, 7.73), .05); bar("bt_galv", P(RG + .88, b, 8.72), P(RG + .88, b, RFx(109) - .2), .05); bar("bt_dark", P(RG + .08, b, YW), P(RG + .08, b, 5.17), .05)
B_ = np.linspace(B0, B1, 21); [bar("bt_white", P(RF_ + .05, a, 7.66), P(RF_ + .05, c, 7.66), .06, .1) for a, c in zip(B_[:-1], B_[1:])]; B_ = np.linspace(NW_ - .8, SW_ + .5, 34); [bar("bt_raft", P(107.3, a, 10.32), P(107.3, c, 10.32), .2, .24) for a, c in zip(B_[:-1], B_[1:])]
side("bt_conc", NW_ - .06, [(RG, YW), (112.6, YW), (112.6, RFx(112.6) - .2), (RG, RFx(RG) - .2)]); side("bt_conc", NW_ + .1, [(RG, YW), (112.6, YW), (112.6, RFx(112.6) - .2), (RG, RFx(RG) - .2)]); arc("bt_conc", NW_ - .06, NW_ + .1, RG, YW, RG, RFx(RG) - .2)
arc("bt_char", NW_ - .06, 24.7, 112.6, YW, 112.6, RFx(112.6) - .2); arc("bt_char", -15.35, NW_, 112.75, 7.1, 112.75, RFx(112.7) - .2); arc("bt_char", -15.35, NW_, 112.85, 7.1, 112.85, RFx(112.7) - .2)
# the middle: a bay set back, windows under charcoal, a charcoal box whose north side is yellow
arc("bt_char", 17.0, 24.7, 112.5, 7.2, 112.5, RFx(112.5) - .2); arc("bt_strip", 17.0, 21.3, 112.45, 4.5, 112.45, 7.2); arc("bt_dark", 17.0, 24.7, 112.5, YW, 112.5, 7.2)
arc("bt_char", 21.3, 24.2, 108.7, 7.2, 108.7, RFx(108.7) - .2); arc("bt_glass", 21.3, 24.2, 108.7, YW, 108.7, 7.2); side("bt_yellow", 21.3, [(108.7, YW), (112.5, YW), (112.5, RFx(112.5) - .2), (108.7, RFx(108.7) - .2)]); side("bt_char", 24.2, [(108.7, YW), (112.5, YW), (112.5, RFx(112.5) - .2), (108.7, RFx(108.7) - .2)])
for b in (17.1, 19.2, 21.2, 22.8, 24.1): r = 112.42 if b < 21.25 else 108.66; bar("bt_white", P(r, b, 4.5), P(r, b, 7.2), .07)
# south half: charcoal over a tall glazed front in white frames
RS = 107.4; arc("bt_char", 24.7, SW_, RS, 7.7, RS, RFx(RS) - .2); arc("bt_glass", 24.7, SW_, RS + .12, YW, RS + .12, 7.7); G_ = np.linspace(25.0, 35.7, 11); [bar("bt_white", P(RS + .05, b, YW), P(RS + .05, b, 7.7), .14 if i in (0, 10) else .1) for i, b in enumerate(G_)]; [bar("bt_white", P(RS + .05, a, y), P(RS + .05, c, y), .1, h) for a, c in zip(G_[:-1], G_[1:]) for y, h in ((7.66, .16), (5.1, .05))]
for a, c in ((24.7, 25.0), (35.7, SW_)): arc("bt_conc", a, c, RS + .04, YW, RS + .04, 7.7)
side("bt_char", 24.7, [(RS, YW), (118.7, YW), (118.7, RFx(118.7) - .2), (RS, RFx(RS) - .2)]); arc("bt_char", 24.7, SW_, 118.7, YW, 118.7, RFx(118.7) - .2)
zy = lambda R: RFx(R) - .2                                       # its south end: concrete and windows, the yellow panel, glazed door, white fin
side("bt_conc", SW_, [(RS, YW), (112.65, YW), (112.65, 5.3), (RS, 5.3)]); side("bt_glass", SW_, [(RS, 5.3), (112.65, 5.3), (112.65, 7.0), (RS, 7.0)]); side("bt_char", SW_, [(RS, 7.0), (112.65, 7.0), (112.65, zy(112.65)), (RS, zy(RS))])
side("bt_yellow", SW_ + .08, [(112.65, YW), (116.5, YW), (116.5, zy(116.5)), (112.65, zy(112.65))]); [arc("bt_yellow", SW_, SW_ + .08, r, YW, r, zy(r)) for r in (112.65, 116.5)]; side("bt_glass", SW_, [(116.5, YW + .3), (118.7, YW + .3), (118.7, 7.4), (116.5, 7.4)]); side("bt_conc", SW_, [(116.5, YW), (118.7, YW), (118.7, YW + .3), (116.5, YW + .3)]); side("bt_char", SW_, [(116.5, 7.4), (118.7, 7.4), (118.7, zy(118.7)), (116.5, zy(116.5))])
[bar("bt_white", P(r, SW_ + .03, 5.3), P(r, SW_ + .03, 7.0), .08) for r in (RS + .1, 109.0, 110.6, 112.5)]; [bar("bt_white", P(a, SW_ + .03, y), P(c, SW_ + .03, y), .08) for a, c, y in ((RS, 112.6, 7.0), (116.6, 118.7, 7.4), (116.6, 118.7, YW + .3))]; bar("bt_white", P(117.6, SW_ + .03, YW + .3), P(117.6, SW_ + .03, 7.4), .07)
[bar("bt_raft", P(112.65 + 3.85 * i / 6, SW_ + .1, YW), P(112.65 + 3.85 * i / 6, SW_ + .1, zy(113 + .6 * i)), .015) for i in range(1, 6)]
def fin(b): add("bt_white", np.concatenate([beam(P(120.4, b, -.4), P(119.75, b, 3.3), .5, .7, np.array([0, 0, 1.0])), beam(P(119.6, b, 3.2), P(119.25, b, RFx(119.3) - .05), .42, .62, np.array([0, 0, 1.0]))]))
fin(SW_ + .2); fin(-15.0)
# the rear block over the south half, charcoal on raking concrete columns, its own lower white roof
Q0, Q1, RB0, RB1, YB = 16.5, 37.2, 119.75, 127.2, 3.1; zr = lambda R: 8.35 - (R - 119.6) * .095
arc("bt_char", Q0, Q1, RB1, YB, RB1, zr(RB1)); arc("bt_char", Q0, 24.7, RB0, YB, RB0, zr(RB0)); [side("bt_char", b, [(RB0, YB), (RB1, YB), (RB1, zr(RB1)), (RB0, zr(RB0))]) for b in (Q0, Q1)]; arc("bt_conc", Q0, Q1, RB0 - .4, YB, RB1, YB)
arc("bt_roof", Q0 - .3, Q1 + .4, 119.6, zr(119.6) + .25, 127.9, zr(127.9) + .25); arc("bt_soffit", Q0 - .3, Q1 + .4, 119.6, zr(119.6) + .02, 127.9, zr(127.9) + .02); arc("bt_white", Q0 - .3, Q1 + .4, 127.9, zr(127.9), 127.9, zr(127.9) + .27); [side("bt_white", b, [(119.6, zr(119.6)), (127.9, zr(127.9)), (127.9, zr(127.9) + .27), (119.6, zr(119.6) + .27)]) for b in (Q0 - .3, Q1 + .4)]
arc("bt_dark", 32.3, 33.7, 122.6, zr(122.6) + .27, 126.4, zr(126.4) + .27); add("bt_galv", box(P(124.4, 33.0, zr(124) + .75), (P(125.6, 33, 0) - P(124.4, 33, 0)), UP * .5, (P(124.4, 33.4, 0) - P(124.4, 33, 0))))
for b in [f_ for f_ in F if Q0 < f_ < Q1 - .5] + [Q1 - .3]: add("bt_conc", np.concatenate([beam(P(121.6, b, -.4), P(120.4, b, YB), .45, .7, np.array([0, 0, 1.0])), beam(P(126.9, b, -.4), P(125.8, b, YB), .45, .7, np.array([0, 0, 1.0]))]))

# ---- the roof: one thin white sheet 24.4 m deep, dark underneath, steel ribs at each frame, purlins, the masts and their arms
r0, r1, e0, e1 = 95.0, 119.4, -15.1, 37.45
arc("bt_roof", e0, e1, r0, RFx(r0), r1, RFx(r1)); arc("bt_soffit", e0, e1, r0, RFx(r0) - .24, r1, RFx(r1) - .24); [arc("bt_white", e0, e1, r, RFx(r) - .28, r, RFx(r) + .02) for r in (r0, r1)]; [side("bt_white", b, [(r0, RFx(r0) - .28), (r1, RFx(r1) - .28), (r1, RFx(r1) + .02), (r0, RFx(r0) + .02)]) for b in (e0, e1)]
for i, b in enumerate(F):
    y = lambda R: RFx(R) - .24; w = deg(.11, 107)
    [side("bt_raft", q, [(r0 + .2, y(r0) - .02), (r0 + .75, y(r0) - .34), (r1 - .3, y(r1) - .5), (r1 - .3, y(r1)), (r0 + .2, y(r0))]) for q in (b - w, b + w)]; arc("bt_raft", b - w, b + w, r0 + .75, y(r0) - .34, r1 - .3, y(r1) - .5); arc("bt_white", b - w, b + w, r0 + .2, y(r0) - .02, r0 + .75, y(r0) - .34)
    foot = P(107.3, b, YW); knee = P(108.74, b, 11.5); tip = P(109.43, b, 16.58); j = P(109.32, b, 15.8); add("bt_white", np.concatenate([tube(foot, knee, .16, n=8), tube(knee, tip, .17, n=8), tube(P(102.5, b, RFx(102.5) - .1), j, .13, n=6), tube(P(115.67, b, RFx(115.7) - .1), j, .13, n=6)]))
    for sg in (-1, 1):
        if 0 <= i + sg <= 12: add("bt_white", tube(j, P(106.6, b - sg * 2.09, RFx(106.6)), .03, n=4))
    if i: add("bt_white", tube(P(109.36, b, 16.0), P(109.36, F[i - 1], 16.0), .05, n=5))
    if i % 2: [add("bt_white", box(P(95.5, b + o_, y(r0) - .30), (P(95.62, b, 0) - P(95.5, b, 0)), UP * .16, (P(95.5, b + deg(.17), 0) - P(95.5, b, 0)))) for o_ in (-1.0, -.55, .55, 1.0)]
for R in np.arange(97, 119, 2.75): arc("bt_raft", e0, e1, R, RFx(R) - .33, R + .1, RFx(R) - .33, 3)
for b in (F[-1], F[0]): a = P(98.6, b, RFx(98.6) - .7); m_ = P(100.2, b + (4.19 if b < 0 else -4.19), RFx(100) - .8); c = P(105.5, b, RFx(105.5) - .7); bar("bt_raft", a, m_, .12); bar("bt_raft", m_, c, .12)

# ---- the stand's own railing where the white palisade stops; gates (their posts doubled) at the end stairs and tunnels
B_ = [fb0 + (fb1 - fb0) * i / 34 for i in range(35)]; rail([(FR(b), b, .05) for b in B_], 1.1, 1.7, .12); arc("bt_conc", fb0, fb1, 94.05, .0, 94.05, .09)
for c in SL + [TN - .6, SE_ - .62]: [bar("bt_white", P(FR(b), b, 0), P(FR(b), b, 1.15), .09) for b in (c - .5, c + .5)]

# ---- seats, .5 m apart, clear of every stair
st = []
f_n = lambda b: -np.array([-math.cos(math.radians(b)), 0, math.sin(math.radians(b))])
for i in range(N):
    holes = [(c - w - .05, c + w + .05) for c, w in AI + ST] + ([(c - hw - .2, c + hw + .2) for c in SL] if i < KS else [(c - hw - .05, c + hw + .05) for c in SL] if False else [])
    for a, c in runs(TN + .2, SE_ - .1, holes):
        L = math.radians(c - a) * (Rk(i) + S + .5); n = int(L / .5)
        if n < 2: continue
        for j in range(n):
            b = a + (c - a) * (.5 + (j + .5 - n / 2) * .5 / L); f = f_n(b); t = np.cross(UP, f); p = P(Rk(i + 1) - .03, b, Yk(i)); st.append([t[0], 0, f[0], p[0], 0, 1, 0, p[1], t[2], 0, f[2], p[2]])
np.array(st, "<f4").tofile(OUT + "/seats_seat_bt.bin"); print("seats", len(st))
k.save(OUT + "/blacktown.glb"); print("triangles", before, "->", sum(int(p.keep.sum()) for p in k.prims) + sum(len(v[0]) for L in k.new.values() for v in L))
