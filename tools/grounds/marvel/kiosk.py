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
from glbkit import Kit, box, quad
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
P, Q = np.array((-159.0, 109.7)), np.array((-155.6, 121.4)); d = (Q - P) / np.linalg.norm(Q - P); n = np.array((d[1], -d[0])); L, W, H, Y = 12.19, 2.44, 2.59, -.92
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
g3("kiosk_dark", np.concatenate([box(at(L / 2, W / 2 + s, Y + H / 2), D3 * L / 2, U * H / 2, N3 * W / 2) for s in (0, W + .06)])); g3("kiosk_mural", face(0, L, -.012, Y, Y + H - .1), uv); g3("kiosk_mural", face(L + 4.0, L + 5.3, .7, Y, Y + H - .1), uv * np.array((.12, 1)) + np.array((.02, 0)))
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
g3("kiosk_dark", np.concatenate([box(at(L + 1.1, W + .6, Y + H / 2 - .03), D3 * 1.1, U * (H / 2 - .03), N3 * (W + .5)), box(at(L + 3.1, W + 1.2, Y + H / 2 - .03), D3 * .9, U * (H / 2 - .03), N3 * (W - .15)), box(at(L + 4.65, W + .4, Y + H / 2), D3 * .65, U * H / 2, N3 * (W - .72 + .4 - .02))])); g3("kiosk_trim", np.concatenate([box(at(L + 3.15, 1.28, Y + 1.02), D3 * .45, U * 1.02, N3 * .03), box(at(L + 4.65, .67, Y + 1.5), D3 * .45, U * .5, N3 * .03)]))
# ---- the bluestone wall, two courses, from the path's corner south until the lawn reaches its top; and round the north end
T = np.array([(-158.9, 109.6), (-162.7, 111.2), (-151.6, 142.5), (-148.6, 151.5)]); foot, hw, th = -1.32, [.72, .72, .72, .34], .36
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
soil = -.72; B = [T[0], T[1] + (.3, .1), T[1] + (.3, .1) + (T[2] - T[1]) * .84, T[1] + (.3, .1) + (T[2] - T[1]) * .84 + (3.4, -1.0), Q + d * 5.5 + n * .8, P + n * .1]; k.paint("bed_soil", (112, 92, 72), rough=1.0); c = np.mean(B, 0); k.add("bed_soil", np.array([[v3(c, soil), v3(B[i], soil), v3(B[(i + 1) % len(B)], soil)] for i in range(len(B))]), node="kiosk")
w = (T[2] - T[1]) / np.linalg.norm(T[2] - T[1]); wn = np.array((w[1], -w[0])); G, K_ = {0: [], 1: [], 2: []}, []
for a_, big in [(2.6 + rng.uniform(-.2, .2) + 1.05 * i, 1.0) for i in range(4)] + [(12.6 + .9 * i, .8) for i in range(5)] + [(29.6 + 1.0 * i, 1.0) for i in range(5)] + [(30.2 + 1.1 * i, .9) for i in range(4)]:
    p = T[1] + w * (a_ - .6) + wn * rng.uniform(.9, 1.7); m = v3(p, soil); hh = big * rng.uniform(.95, 1.2)
    for j in range(64): z = rng.uniform(0, 6.283); lean = rng.uniform(.12, .75) * hh; s = np.array((np.cos(z), 0, np.sin(z))); e = np.cross(s, U) * .03; tip = m + s * lean + U * hh * rng.uniform(.6, 1.0) * (1 - .35 * lean); mid = m + s * lean * .42 + U * hh * .62; f0 = m + s * .07; G[j % 3] += [[f0 - e, f0 + e, mid + e], [f0 - e, mid + e, mid - e], [mid - e, mid + e, tip]]
for j, col in enumerate(((112, 128, 58), (86, 108, 48), (140, 144, 78))): k.paint("bed_grass%d" % j, col, rough=.9); k.add("bed_grass%d" % j, np.array(G[j]), node="kiosk")
for a_ in list(np.arange(6.8, 12.2, .8)) + list(np.arange(17.0, 29.0, .75)):      # low shrubs: small rounded clumps of leaves
    p = T[1] + w * (a_ - .6) + wn * rng.uniform(.7, 2.0); r = rng.uniform(.28, .5) * (1.5 if 23 < a_ < 28 else 1)
    for j in range(46): s = rng.normal(size=3); s[1] = abs(s[1]); s /= np.linalg.norm(s); m = v3(p, soil + .05) + s * r * rng.uniform(.6, 1.0) * np.array((1.2, 1.0, 1.2)); t1 = np.cross(s, rng.normal(size=3)); t1 /= np.linalg.norm(t1); K_.append([m - t1 * .09, m + t1 * .09, m + s * .13 + U * .08])
k.paint("bed_shrub", (98, 108, 84), rough=.95); k.add("bed_shrub", np.array(K_), node="kiosk"); k.save(OUT); print("kiosk, wall and bed in")
