"""The painted containers on Harbour Esplanade and the stone wall and grasses before them, after harbour.py (26 Dec 2026).

    python kiosk.py LANDMARKS_IN.glb LANDMARKS_OUT.glb GROUND_DIR      # needs numpy, pillow

The map's block there was drawn as a white office. The 2023 harbour photo (Wikimedia Commons "Docklands Stadium, Melbourne, southwest view 20230219 1")
shows two dark containers with solar panels, aqua and pink brush strokes, two shuttered windows, a round badge and a timber bay with a door, behind a two
course bluestone wall with grasses. Places off the Google aerial; heights and the mural's shapes off the photo through its own camera (the containers
came out 12.2 m long and 2.6 high, the real 40 foot size).
"""
import io, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from glbkit import Kit, box, quad, tube
SRC, OUT, D = sys.argv[1:4]; k = Kit(SRC); rng = np.random.default_rng(12)
# ---- the map's block out
f = os.path.join(D, "buildings.bin"); v = np.fromfile(f, "<f4"); i = 0; keep = []; gone = 0
while i + 1 < len(v):
    n = int(v[i]); h = 2 if n > 0 else 4; e = i + h + 2 * abs(n); c = v[i + h:e].reshape(-1, 2).mean(0)
    if np.hypot(c[0] + 154.6, c[1] - 117.5) < 3 and v[i + 1] < 5: gone += 1
    else: keep.append(v[i:e])
    i = e
np.concatenate(keep).tofile(f); print("map blocks out", gone)
# ---- the containers: P the north-west corner, d along (south), n across (east)
P, Q = np.array((-159.0, 109.7)), np.array((-155.6, 121.4)); d = (Q - P) / np.linalg.norm(Q - P); n = np.array((d[1], -d[0])); L, W, H, Y = 12.19, 2.44, 2.59, -.40
at = lambda a, b, y: np.array(((P + d * a + n * b)[0], y, (P + d * a + n * b)[1])); D3, N3, U = np.array((d[0], 0, d[1])), np.array((n[0], 0, n[1])), np.array((0, 1.0, 0))
S = (2048, 436); im = Image.new("RGB", S); a = np.zeros((S[1], S[0], 3)); x = np.arange(S[0]) / S[0] * L; rib = np.abs(((x / .28) % 1) - .5) * 2; base = 60 + 16 * np.clip((rib - .3) * 4, -1, 1); a[:] = (base[None, :, None] * np.array((1.0, 1.02, 1.06)))
im = Image.fromarray(np.clip(a, 0, 255).astype("u1")); q = lambda X, Y_: ((X - 165) / 900 * S[0], (Y_ - (117 - (X - 165) * .015)) / 214 * S[1])      # from the photo's pixels
ov = Image.new("RGBA", S, (0, 0, 0, 0)); g = ImageDraw.Draw(ov); AQ, PK, OL, GR = (134, 214, 214, 255), (226, 146, 196, 255), (104, 106, 82, 255), (112, 112, 114, 255)
for col, p in ((GR, [(180, 235), (205, 180), (212, 120), (228, 118), (212, 190), (200, 250)]), (GR, [(730, 330), (770, 262), (850, 175), (905, 160), (870, 215), (800, 290), (770, 330)]), (GR, [(530, 330), (560, 240), (590, 130), (612, 130), (600, 230), (570, 330)]), (GR, [(850, 330), (905, 262), (950, 210), (960, 235), (930, 330)]), (GR, [(700, 150), (780, 118), (830, 118), (760, 200), (720, 250), (700, 240)]),
          (PK, [(228, 118), (242, 118), (236, 160), (232, 195), (216, 236), (206, 232), (214, 180)]), (AQ, [(262, 118), (304, 118), (284, 172), (262, 232), (246, 264), (226, 264), (246, 208), (256, 158)]), (PK, [(296, 150), (314, 168), (302, 216), (286, 242), (281, 214), (290, 180)]), (AQ, [(333, 118), (358, 124), (346, 182), (331, 250), (347, 262), (332, 288), (316, 286), (309, 240), (324, 180)]), (AQ, [(376, 118), (413, 122), (396, 152), (378, 162), (372, 140)]),
          (PK, [(420, 128), (458, 128), (431, 192), (411, 226), (385, 258), (376, 250), (394, 200), (409, 164)]), (OL, [(440, 164), (505, 164), (522, 252), (472, 252)]), (AQ, [(626, 104), (667, 97), (661, 126), (645, 136), (651, 182), (636, 232), (633, 302), (617, 296), (625, 220), (617, 180), (630, 150)]), (AQ, [(590, 285), (602, 276), (596, 304), (584, 306)]), (AQ, [(983, 95), (1062, 88), (1052, 112), (1041, 142), (1050, 230), (1036, 292), (1025, 290), (1019, 222), (1014, 170), (998, 130)])):
    g.polygon([q(*s) for s in p], fill=col)
al = np.array(ov.filter(ImageFilter.GaussianBlur(1.2))).astype(float); t = al[..., 3:] / 255; a = np.array(im).astype(float); a = a * (1 - t) + (al[..., :3] * (.86 + .14 * (base[None, :, None] - 44) / 32)) * t; im = Image.fromarray(np.clip(a, 0, 255).astype("u1")); g = ImageDraw.Draw(im)
c = q(658, 226); r = .40 / H * S[1]; g.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=(236, 236, 234)); g.ellipse([c[0] - r * .86, c[1] - r * .86, c[0] + r * .86, c[1] + r * .86], fill=(70, 72, 76)); g.ellipse([c[0] - r * .66, c[1] - r * .66, c[0] + r * .66, c[1] + r * .66], fill=(236, 236, 234))
for i in range(12): z = i / 12 * 6.283; g.line([c[0] + r * .68 * np.cos(z), c[1] + r * .68 * np.sin(z), c[0] + r * .84 * np.cos(z), c[1] + r * .84 * np.sin(z)], fill=(236, 236, 234), width=5)
F = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", int(r * .36)); [g.text((c[0], c[1] + o * r * .22), w, font=F, fill=(60, 62, 66), anchor="mm") for o, w in ((-1, "GOOD"), (1, "CYCLES"))]
png = lambda m: (lambda b: (m.save(b, "PNG"), b.getvalue())[1])(io.BytesIO()); k.paint("kiosk_mural", rough=.7, tex=png(im)); k.paint("kiosk_dark", (64, 66, 70), rough=.75); k.paint("kiosk_trim", (44, 46, 50), rough=.6); k.paint("kiosk_shut", (92, 94, 94), rough=.5); k.paint("kiosk_roof", (150, 154, 162), rough=.6); k.paint("kiosk_panel", (52, 78, 116), rough=.25); k.paint("kiosk_white", (228, 230, 230), rough=.5)
g3 = lambda m, V, uv=None: k.add(m, V, uv=uv, node="kiosk"); uv = np.array([[(0, 1), (1, 1), (1, 0)], [(0, 1), (1, 0), (0, 0)]], float); face = lambda a0, a1, b, y0, y1: quad(at(a0, b, y0), at(a1, b, y0), at(a1, b, y1), at(a0, b, y1))
g3("kiosk_dark", np.concatenate([box(at(L / 2, W / 2 + s, Y + H / 2), D3 * L / 2, U * H / 2, N3 * W / 2) for s in (0, W + .06)] + [box(at(L / 2 + 1.5, W + .03, Y - .4), D3 * (L / 2 + 1.5), U * .4, N3 * W)])); g3("kiosk_mural", face(0, L, -.012, Y, Y + H - .1), uv); g3("kiosk_mural", face(L + 4.0, L + 5.3, .7, Y, Y + H - .1), uv * np.array((.12, 1)) + np.array((.02, 0)))
g3("kiosk_roof", box(at(L / 2, W + .03, Y + H + .02), D3 * (L / 2 + .02), U * .02, N3 * (W + .06))); X = []
for y in (Y + .06, Y + H - .06): X.append(box(at(L / 2, 0, y), D3 * L / 2, U * .07, N3 * .035))
for e in (0.0, L): X.append(box(at(e, 0, Y + H / 2), D3 * .06, U * H / 2, N3 * .04))
for a0, a1 in ((2.85, 5.9), (7.25, 10.65)):      # shuttered windows, each two leaves
    y0, y1 = Y + .92, Y + 2.02; g3("kiosk_shut", np.concatenate([face(a0, a1, -.03, y0, y1)])); m = (a0 + a1) / 2
    X += [box(at(m, -.05, y), D3 * ((a1 - a0) / 2 + .06), U * .05, N3 * .04) for y in (y0, y1)] + [box(at(e, -.05, (y0 + y1) / 2), D3 * .05, U * (y1 - y0) / 2, N3 * .04) for e in (a0, m, a1)]
g3("kiosk_trim", np.concatenate(X)); PV = [box(at(.7 + 1.22 * i, 1.25, Y + H + .2), D3 * .57, U * .02 + N3 * 0, N3 * 1.0 + U * .09) for i in range(8)]; g3("kiosk_panel", np.concatenate(PV)); g3("kiosk_white", np.concatenate([box(at(.7 + 1.22 * 3.5, .24, Y + H + .1), D3 * 5.0, U * .035, N3 * .03)]))
# the timber bay with its door, and the end piece beyond it
bw = Image.new("RGB", (512, 256)); px = np.zeros((256, 512, 3)); bd = np.repeat(rng.uniform(.75, 1.2, 32), 16); px[:] = np.array((62, 58, 54)) * bd[None, :, None] * (1 + .25 * (np.array(Image.fromarray(rng.integers(0, 255, (12, 512)).astype("u1")).resize((512, 256), Image.BICUBIC))[..., None] / 255 - .5)); px[:, ::16] *= .45
k.paint("kiosk_timber", rough=.95, tex=png(Image.fromarray(np.clip(px, 0, 255).astype("u1")))); g3("kiosk_timber", np.concatenate([face(L, L + 2.2, .1, Y, Y + H - .06), quad(at(L + 2.2, .1, Y), at(L + 2.2, 1.3, Y), at(L + 2.2, 1.3, Y + H - .06), at(L + 2.2, .1, Y + H - .06)), face(L + 2.2, L + 4.0, 1.3, Y, Y + H - .06)]), np.concatenate([uv, uv * np.array((.55, 1)), uv * np.array((.8, 1))]))
g3("kiosk_dark", np.concatenate([box(at(L + 1.1, W * .5 + .12, Y + H / 2 - .03), D3 * 1.1, U * (H / 2 - .03), N3 * W * .5), box(at(L + 3.1, 1.40, Y + H / 2 - .03), D3 * .9, U * (H / 2 - .03), N3 * .08), box(at(L + 4.65, .80, Y + H / 2), D3 * .65, U * H / 2, N3 * .08)])); g3("kiosk_trim", np.concatenate([box(at(L + 3.15, 1.28, Y + 1.02), D3 * .45, U * 1.02, N3 * .03), box(at(L + 4.65, .67, Y + 1.5), D3 * .45, U * .5, N3 * .03)]))
# ---- the bluestone wall, two courses, from the path's corner south until the lawn reaches its top; and round the north end
T = np.array([(-158.9, 109.6), (-162.7, 111.2), (-151.6, 142.5), (-148.6, 151.5)]); foot, hw, th = -.74, [.66, .66, .66, .36], .36
im = np.zeros((256, 1024, 3)); 
for row in range(2):
    e = np.r_[0, np.sort(rng.choice(np.arange(60, 1000, 20), 11, replace=False)), 1024]
    for a_, b_ in zip(e, e[1:]): s = rng.uniform(.8, 1.15); im[row * 128:row * 128 + 128, a_:b_] = np.array(((150, 134, 116) if row else (104, 98, 92))) * s; im[row * 128:row * 128 + 128, a_:a_ + 5] *= .55
    im[row * 128:row * 128 + 6] *= .55
sp = np.array(Image.fromarray(rng.integers(0, 255, (64, 256)).astype("u1")).resize((1024, 256), Image.BICUBIC))[..., None] / 255; im *= .8 + .4 * sp; k.paint("bluestone_wall", rough=.95, tex=png(Image.fromarray(np.clip(im, 0, 255).astype("u1")))); k.paint("bluestone_cap", (112, 106, 100), rough=.95)
V, UV, C = [], [], []; v3 = lambda p, y: np.array((p[0], y, p[1]))
for (a_, b_), (h0, h1) in zip(zip(T, T[1:]), zip(hw, hw[1:])):
    l = np.linalg.norm(b_ - a_); u = (b_ - a_) / l; o = np.array((u[1], -u[0])); o = o if o @ np.array((1, -.3)) > 0 or abs(u[1]) < .6 else -o; m = max(1, int(l / 3))
    for i in range(m):
        s0, s1 = l * i / m, l * (i + 1) / m; q0, q1 = a_ + u * s0, a_ + u * s1; y0, y1 = foot + h0 + (h1 - h0) * i / m, foot + h0 + (h1 - h0) * (i + 1) / m
        for side in (0, th): V.append(quad(v3(q0 + o * side, foot - .3), v3(q1 + o * side, foot - .3), v3(q1 + o * side, y1), v3(q0 + o * side, y0))); UV.append(np.array([[(s0, 1.4), (s1, 1.4), (s1, 0)], [(s0, 1.4), (s1, 0), (s0, 0)]]) * np.array((1 / 5.6, 1)))
        C.append(quad(v3(q0, y0), v3(q1, y1), v3(q1 + o * th, y1), v3(q0 + o * th, y0)))
k.add("bluestone_wall", np.concatenate(V), uv=np.concatenate(UV), node="kiosk"); k.add("bluestone_cap", np.concatenate(C), node="kiosk")
# ---- the bed behind it: soil to the wall's shoulder, grasses and low grey shrubs where the photo has them
soil = -.13; B = [T[0], T[1] + (.3, .1), T[1] + (.3, .1) + (T[2] - T[1]) * .84, T[1] + (.3, .1) + (T[2] - T[1]) * .84 + (3.4, -1.0), Q + d * 5.5 + n * .8, P + n * .1]; k.paint("bed_soil", (112, 92, 72), rough=1.0); c = np.mean(B, 0); k.add("bed_soil", np.array([[v3(c, soil), v3(B[i], soil), v3(B[(i + 1) % len(B)], soil)] for i in range(len(B))]), node="kiosk")
w = (T[2] - T[1]) / np.linalg.norm(T[2] - T[1]); wn = np.array((w[1], -w[0])); G, K_ = {0: [], 1: [], 2: []}, []
for a_, big in [(2.6 + rng.uniform(-.2, .2) + 1.05 * i, 1.0) for i in range(4)] + [(12.6 + .9 * i, .8) for i in range(5)] + [(29.6 + 1.0 * i, 1.0) for i in range(5)] + [(30.2 + 1.1 * i, .9) for i in range(4)]:
    p = T[1] + w * (a_ - .6) + wn * rng.uniform(.9, 1.7); m = v3(p, soil); hh = big * rng.uniform(.95, 1.2)
    for j in range(64): z = rng.uniform(0, 6.283); lean = rng.uniform(.12, .75) * hh; s = np.array((np.cos(z), 0, np.sin(z))); e = np.cross(s, U) * .03; tip = m + s * lean + U * hh * rng.uniform(.6, 1.0) * (1 - .35 * lean); mid = m + s * lean * .42 + U * hh * .62; f0 = m + s * .07; G[j % 3] += [[f0 - e, f0 + e, mid + e], [f0 - e, mid + e, mid - e], [mid - e, mid + e, tip]]
for j, col in enumerate(((112, 128, 58), (86, 108, 48), (140, 144, 78))): k.paint("bed_grass%d" % j, col, rough=.9); k.add("bed_grass%d" % j, np.array(G[j]), node="kiosk")
for a_ in list(np.arange(6.8, 12.2, .8)) + list(np.arange(17.0, 29.0, .75)):      # low shrubs: small rounded clumps of leaves
    p = T[1] + w * (a_ - .6) + wn * rng.uniform(.7, 2.0); r = rng.uniform(.28, .5) * (1.5 if 23 < a_ < 28 else 1)
    for j in range(46): s = rng.normal(size=3); s[1] = abs(s[1]); s /= np.linalg.norm(s); m = v3(p, soil + .05) + s * r * rng.uniform(.6, 1.0) * np.array((1.2, 1.0, 1.2)); t1 = np.cross(s, rng.normal(size=3)); t1 /= np.linalg.norm(t1); K_.append([m - t1 * .09, m + t1 * .09, m + s * .13 + U * .08])
k.paint("bed_shrub", (98, 108, 84), rough=.95); k.add("bed_shrub", np.array(K_), node="kiosk"); print("kiosk, wall and bed in")

# ---- the water walk and its edge: the map's one metre cream slab out; dark asphalt, a grey timber kerb on packers, a tan stone band under it
from harbour_kit import pieces, away, WET, WATER, TURF, SHORE, land
g = land(D); a2 = next(p for p in k.prims if p.mat == "atlas2"); ix = np.flatnonzero(a2.keep); c = pieces(a2.V[ix]); nn = np.bincount(c); lo = np.full((len(nn), 3), 1e9); hi = -lo; np.minimum.at(lo, c, a2.V[ix].min(1)); np.maximum.at(hi, c, a2.V[ix].max(1)); m = (lo + hi) / 2; s_ = hi - lo
slab = (nn < 40) & (np.abs(m[:, 0] + 161.9) < 2) & (np.abs(m[:, 2] - 127.6) < 2) & (s_[:, 1] > 2); mast = (nn == 28) & (np.abs(s_[:, 1] - 18) < .3) & (m[:, 0] < -100) & (m[:, 2] < 80); a2.keep[ix[np.isin(c, np.flatnonzero(slab | mast))]] = False; print("slab out", int(slab.sum()), "deck masts neither photo nor aerial has", int(mast.sum()))
E_ = np.array([(-175.1, 92.0), (-172.4, 100), (-168.8, 110), (-164.4, 122), (-160.9, 132), (-157.2, 143), (-153.0, 155.5), (-151.2, 160.5)]); I_ = np.array([(-163.6, 92.0), (-161.6, 100), (-158.9, 109.6), (-162.7, 111.2), (-158.9, 122), (-155.3, 132), (-151.6, 142.5), (-148.6, 151.5), (-139.6, 160.5)]); P0 = -.73
q_ = np.r_[E_, I_[::-1]]; from shapely.geometry import Polygon, Point; from shapely.ops import triangulate; from shapely import constrained_delaunay_triangles
def flat(poly, y): return np.array([[(x, y, z) for x, z in list(t.exterior.coords)[:3]] for t in constrained_delaunay_triangles(Polygon(poly)).geoms], float)
def up(V): f = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])[:, 1] < 0; V[f] = V[f][:, ::-1]; return V
asp = np.clip(np.array(Image.fromarray(rng.integers(0, 255, (64, 64)).astype("u1")).resize((256, 256), Image.BICUBIC)).astype(float) * .10 + rng.normal(0, 6, (256, 256)) + 92, 0, 255)[..., None] * np.array((1.0, 1.0, 1.03)); k.paint("walk_asphalt", rough=.95, tex=png(Image.fromarray(np.clip(asp, 0, 255).astype("u1")))); V = up(flat(q_, P0)); k.add("walk_asphalt", V, uv=V[..., [0, 2]] / 4, node="kiosk")
k.paint("quay_timber", (128, 122, 114), rough=.95); k.paint("quay_dark", (44, 42, 42), rough=.9); k.paint("quay_stone", (158, 138, 112), rough=.95); TB, PK_, ST, DK = [], [], [], []
for a_, b_ in zip(E_, E_[1:]):
    l = np.linalg.norm(b_ - a_); u = (b_ - a_) / l; o = np.array((-u[1], u[0])); o = o if o[0] < 0 else -o; u3, o3 = np.array((u[0], 0, u[1])), np.array((o[0], 0, o[1])); r = 0.0
    while r < l:
        e = min(l, r + rng.uniform(2.6, 4.2)); c = v3(a_ + u * (r + e) / 2, P0 + .12) - o3 * .1; TB.append(box(c + U * rng.uniform(-.015, .015), u3 * ((e - r) / 2 - .012), U * .10, o3 * .14)); r = e
    for r in np.arange(.3, l, 1.15): PK_.append(box(v3(a_ + u * r, P0 - .02) - o3 * .08, u3 * .22, U * .045, o3 * .13))
    DK.append(quad(v3(a_ - o * .02, P0 - .1), v3(b_ - o * .02, P0 - .1), v3(b_ - o * .02, P0 + .06), v3(a_ - o * .02, P0 + .06))); ST.append(quad(v3(a_ + o * .03, P0 - 1.4), v3(b_ + o * .03, P0 - 1.4), v3(b_ + o * .03, P0 - .07), v3(a_ + o * .03, P0 - .07))); ST.append(quad(v3(a_ + o * .03, P0 - .07), v3(b_ + o * .03, P0 - .07), v3(b_ - o * .2, P0 - .07), v3(a_ - o * .2, P0 - .07)))
k.add("quay_timber", np.concatenate(TB + PK_), node="kiosk"); k.add("quay_dark", np.concatenate(DK), node="kiosk"); k.add("quay_stone", np.concatenate(ST), node="kiosk")
k.paint("bollard_steel", (176, 178, 182), rough=.3, metal=.4); k.paint("bollard_yellow", (236, 186, 40), rough=.6); [(k.add("bollard_steel", tube((x, P0, z), (x, P0 + 1.0, z), .075, n=12), node="kiosk"), k.add("bollard_yellow", np.concatenate([tube((x, P0 + y, z), (x, P0 + y + .11, z), .08, n=12) for y in (.62, .82)]), node="kiosk")) for x, z in ((-149.6, 153.2), (-149.0, 153.6))]
# the lawn behind the wall's low south part, level with its top, down to the paving on the east
k.paint("walk_lawn", (98, 122, 62), rough=1.0); wl = lambda t: T[1] + (T[2] - T[1]) * t; W1, W2, W3 = wl(.80) + (.36, .1), T[2] + (.36, .1), T[3] + (.36, .1); R1, R2, R3, R4 = np.array((-146.8, 128.5)), np.array((-142.2, 142.5)), np.array((-139.4, 152.0)), np.array((-139.2, 158.6)); hs = {0: -.12, 1: -.12, 2: -.42}
L_ = [[v3(wl(.80) + (3.4, -1.0), -.14), v3(W1, -.12), v3(R1, -.80)], [v3(W1, -.12), v3(W2, -.12), v3(R1, -.80)], [v3(W2, -.12), v3(R2, -.80), v3(R1, -.80)], [v3(W2, -.12), v3(W3, -.42), v3(R2, -.80)], [v3(W3, -.42), v3(R3, -.80), v3(R2, -.80)], [v3(W3, -.42), v3(R4, -.72), v3(R3, -.80)]]; k.add("walk_lawn", up(np.array(L_)), node="kiosk")

# ---- the tram stop's two platforms: five glass shelters off the aerial, their glass, posters and rails off the photo
dt = np.array((.3246, .9458)); nt = np.array((dt[1], -dt[0])); d3, n3 = np.array((dt[0], 0, dt[1])), np.array((nt[0], 0, nt[1])); G0, PT = -1.0, -.58; tb = dict(slab=[], strip=[], post=[], rail=[], roof=[], rib=[], glass=[], green=[], dark=[], poster=[]); pu = []
for (o, l, side), sh in ((((-138.3, 105.4), 46.2, -1), (7.4, 20.3)), (((-130.8, 103.0), 46.2, 1), (7.8, 20.4, 33.4))):
    o = np.array(o); f = lambda a_, b_, y: v3(o + dt * a_ + nt * b_ * side, y); bx = lambda a0, a1, b0, b1, y0, y1: box((f(a0, b0, y0) + f(a1, b1, y1)) / 2, d3 * (a1 - a0) / 2, U * (y1 - y0) / 2, n3 * (b1 - b0) / 2)
    tb["slab"].append(bx(0, l, 0, 2.9, G0, PT)); tb["strip"].append(bx(0, l, .02, .34, PT - .1, PT + .012))
    gaps = [(0.4, sh[0])] + [(a_ + 8.0, b_) for a_, b_ in zip(sh, sh[1:])] + [(sh[-1] + 8.0, l - .4)]
    for a0, a1 in gaps:      # the white rails along the back between the shelters
        for y in (.42, .74, 1.08): tb["rail"].append(tube(f(a0, 2.8, PT + y), f(a1, 2.8, PT + y), .026, n=6))
        for a_ in np.linspace(a0, a1, max(2, int((a1 - a0) / 2.0) + 1)): tb["rail"].append(bx(a_ - .03, a_ + .03, 2.77, 2.83, PT, PT + 1.12))
    for s0 in sh:
        s1 = s0 + 8.0; H_ = PT + 2.62; tb["roof"].append(bx(s0 - .2, s1 + .2, .62, 2.85, H_ + .02, H_ + .09)); tb["rib"] += [bx(a_ - .05, a_ + .05, .62, 2.85, H_ + .09, H_ + .16) for a_ in np.linspace(s0, s1, 17)]
        for a_ in np.linspace(s0, s1, 5): tb["post"].append(bx(a_ - .045, a_ + .045, 2.68, 2.77, PT, H_ + .02))
        for a_ in (s0 + 2.0, s1 - 2.0): tb["post"].append(bx(a_ - .045, a_ + .045, 1.02, 1.11, PT, H_ + .02))
        tb["glass"].append(quad(f(s0 + 1.5, 2.72, PT + .12), f(s1 - 1.5, 2.72, PT + .12), f(s1 - 1.5, 2.72, H_), f(s0 + 1.5, 2.72, H_))); tb["green"].append(bx(s0 + 1.5, s1 - 1.5, 2.71, 2.735, H_ - .33, H_ - .08))
        for y in (.42, 1.0): tb["rail"].append(tube(f(s0 + 1.5, 2.6, PT + y), f(s1 - 1.5, 2.6, PT + y), .024, n=6))
        tb["dark"].append(bx(s0 + 2.4, s1 - 2.4, 2.1, 2.5, PT + .42, PT + .47))      # the bench
        for j, (e0, e1) in enumerate(((s0 + .05, s0 + 1.4), (s1 - 1.4, s1 - .05))):
            tb["dark"].append(bx(e0, e1, 2.6, 2.8, PT, H_ - .05))
            for b_ in (2.59, 2.81): V = quad(f(e0 + .12, b_, PT + .38), f(e1 - .12, b_, PT + .38), f(e1 - .12, b_, H_ - .22), f(e0 + .12, b_, H_ - .22)); tb["poster"].append(V); w0 = ((len(pu) // 2) % 4) / 4; pu.append(uv * np.array((.25, 1)) + np.array((w0, 0)))
im = Image.new("RGB", (512, 256)); gg = ImageDraw.Draw(im)      # four plain poster grounds in the photo's tones, no words or marks
for i, (c0, c1) in enumerate((((214, 214, 208), (120, 112, 100)), ((58, 128, 62), (150, 196, 90)), ((206, 222, 214), (120, 178, 168)), ((226, 228, 226), (170, 174, 178)))):
    for y in range(256): t = y / 255; gg.line([(i * 128, y), (i * 128 + 127, y)], fill=tuple(int(a_ * (1 - t) + b_ * t) for a_, b_ in zip(c0, c1)))
k.paint("tram_poster", rough=.3, tex=png(im)); k.paint("tram_slab", (112, 112, 114), rough=.95); k.paint("tram_strip", (226, 178, 62), rough=.8); k.paint("tram_post", (150, 154, 158), rough=.45); k.paint("tram_rail", (208, 212, 214), rough=.4); k.paint("tram_roof", (84, 96, 106), rough=.35); k.paint("tram_rib", (150, 160, 168), rough=.45); k.paint("tram_green", (106, 186, 62), rough=.5); k.paint("tram_dark", (46, 48, 52), rough=.5); k.paint("tram_glass", (206, 222, 214), rough=.12, alpha=.42)
for n_, V in tb.items(): k.add("tram_" + n_, np.concatenate(V), uv=np.concatenate(pu) if n_ == "poster" else None, node="nocast_tram" if n_ == "glass" else "tram")
# ---- the walk's three dark lamp posts, two arms each
LP = []
for x, z in ((-162.0, 97.5), (-150.9, 123.6), (-143.5, 153.5)): LP += [tube((x, -.95, z), (x, 9.7, z), .11, .075, n=8)] + [tube((x, 9.45, z), v3((np.array((x, z)) + dt * s * 2.0), 9.62), .035, n=6) for s in (-1, 1)] + [box(v3(np.array((x, z)) + dt * s * 2.15, 9.62), d3 * .34, U * .045, n3 * .13) for s in (-1, 1)]
k.paint("lamp_dark", (52, 55, 60), rough=.6); k.add("lamp_dark", np.concatenate(LP), node="tram")
# ---- the crowns drawn on the bed's low shrubs and on the rocks out
f = os.path.join(D, "backdrop_trees.bin"); O = np.fromfile(f, "<f4").reshape(-1, 6); fc = f.replace(".bin", "_col.bin"); OC = np.fromfile(fc, "<f4").reshape(len(O), 3); wk = Polygon(np.r_[E_ + (-14, -4), I_[::-1] + (3.5, 0)]).buffer(1.5); bad = np.array([wk.contains(Point(x, z)) for x, z in O[:, [0, 2]]]); O[~bad].tofile(f); OC[~bad].tofile(fc); print("crowns on shrubs and rocks out", int(bad.sum()))
# the esplanade's footpaths and roads are sheets laid a hand above the land: a kerb face down from every open edge, or a low eye sees under them
from collections import Counter
KQ = []
for p in k.prims:
    if p.node == "merged" and p.mat == "atlas2":
        V = np.asarray(p.V); c = V.mean(1); n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); W = V[(np.abs(n[:, 1]) > .95 * np.linalg.norm(n, axis=1)) & (c[:, 1] < -.3) & (c[:, 1] > -1.3) & (c[:, 0] < -112) & (c[:, 0] > -245)]
        E = Counter(tuple(sorted((tuple(t[a]), tuple(t[b])))) for t in (W * 100).round().astype(int).tolist() for a, b in ((0, 1), (1, 2), (2, 0)))
        for (a, b), m in E.items():
            a, b = np.array(a) / 100., np.array(b) / 100.
            if m == 1 and np.hypot(*(a - b)[[0, 2]]) > .8: d = np.array([0, -.32, 0]); KQ += [[a, b, b + d], [a, b + d, a + d]]
k.paint("path_kerb", (150, 147, 141), rough=.95); k.add("path_kerb", np.array(KQ, "f4"), node="kiosk"); print("kerb faces", len(KQ))
k.save(OUT)
