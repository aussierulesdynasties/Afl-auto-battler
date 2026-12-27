"""polish.py IN OUT : Hands Oval, 26 Dec 2026 pass over the finished hands.glb (no Blender). IN holds hands.glb as it was.

The grandstand was rebuilt in 2022-24; the model still had the old plain white one off an older aerial. Measured on the architects' own photos of the new stand (from the field, from the air
east, north and west, and its north end), their five cameras solved together: floodlight masts, fence and stand land within 0-6 px.
 * stand: one flat roof 75 x 29 m, level in front (14.7 m) and falling to the back, notched round a floodlight mast; beige ribbed upper floor over the seats, plum panels with the ground's name on the
   north end, tan panels at the back; five blocks of seven rows from 1.5 m up, stairs down along the front wall, the west-end block open underneath over the kiosk; seats in a mix of warm grey, grey and green
 * the reserve: concrete path round the fence, black car-park ring with its bays, south car park, forecourt and beds behind the stand, grass terraces with four pale kerbs, dry pale earth
 * the clubrooms: white roof, red-brick walls, the long white name sign, verandas; they were a plain white box 13 m too wide
"""
import sys, os, math, io, numpy as np, shapely
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from glbkit import Kit, quad, box, beam, tube, pipe
from PIL import Image, ImageDraw, ImageFont
from shapely.geometry import Polygon, LineString, Point, box as sbox
from shapely.ops import unary_union
IN, OUT = sys.argv[1:3]; k = Kit(IN + "/hands.glb"); BACK = IN + "/hands_backdrop_part1.glb"
up = np.array([0, 1.0, 0]); before = sum(int(p.keep.sum()) for p in k.prims)
O = np.array([-83.11, 0, -7.59]); th = math.radians(-56.6); e = np.array([math.cos(th), 0, math.sin(th)]); f = np.array([-e[2], 0, e[0]])      # the stand's own frame: u along the front to the north, v to the field
def W(u, v, y=0.0): return O + e * u + f * v + up * y
def noise(n, s, seed):
    F = np.fft.fft2(np.random.default_rng(seed).normal(size=(n, n))); q = np.hypot(*np.meshgrid(np.fft.fftfreq(n), np.fft.fftfreq(n))); a = np.real(np.fft.ifft2(F * np.exp(-(q * s) ** 2 * 6))); return (a - a.mean()) / a.std()
def png(a): b = io.BytesIO(); Image.fromarray(np.clip(a, 0, 255).astype("u1")).save(b, "PNG"); return b.getvalue()
def tile(soft, n=512):
    a = (.84 + .05 * noise(n, 1.5, 4) + .05 * noise(n, 9, 5) + .05 * noise(n, 60, 6)) if soft else (.90 + .03 * noise(n, 1.2, 1) + .025 * noise(n, 24, 2) + .02 * noise(n, 90, 3)); return png(np.repeat(np.clip(a, .3, 1)[..., None], 3, 2) * 255)
hard, soft = tile(False), tile(True)

# ---- out with the old stand, terraces and clubrooms
for n in ("roofs", "seat_posts"): k.drop(n, "")
for m in ("clad_hands", "conc_tread", "conc_wall"): k.drop("stands", m)
for m in ("clad_hands", "roof_grey", "roof_white"): k.drop("extras", m)
P = {}
def paint(n, c, r=.85, m=0.0, tex=None, **kw): P[n] = tex; k.paint(n, c, r, m, tex=tex, **kw)
paint("hd_conc", (190, 185, 176), .9, tex=hard); paint("hd_step", (172, 171, 168), .92, tex=hard); paint("hd_dark", (40, 41, 43), .85); paint("hd_beige", (188, 181, 160), .7); paint("hd_rib", (164, 157, 138), .7)
paint("hd_tan", (158, 127, 102), .85, tex=hard); paint("hd_plum", (104, 58, 62), .6); paint("hd_glass", (26, 33, 37), .12, .2); paint("hd_teal", (136, 182, 180), .4); paint("hd_frost", (150, 186, 184), .5)
paint("hd_roof", (184, 187, 190), .5, .1); paint("hd_soffit", (150, 148, 144), .8); paint("hd_steel", (48, 48, 50), .6, .2); paint("hd_galv", (150, 156, 160), .5, .4); paint("hd_timber", (170, 126, 82), .7)
paint("hd_white", (226, 226, 222), .7); paint("hd_brick", (126, 58, 48), .9, tex=hard); paint("hd_shell", (30, 31, 33), .45); paint("hd_door", (96, 97, 100), .6); paint("hd_leg", (88, 90, 92), .6, .3)
LAND = dict(path=((208, 206, 200), hard), asphalt=((84, 84, 86), hard), forecourt=((170, 167, 162), hard), lawn=((104, 122, 60), soft), earth=((178, 158, 126), soft), mulch=((74, 58, 48), soft), verge=((150, 146, 96), soft))
for n_, (c_, t_) in LAND.items(): k.paint("land_" + n_, c_, rough=.96, tex=t_)
k.paint("line_white", (228, 229, 226), .9); k.paint("line_yellow", (222, 168, 60), .9)
out = {}
def add(m, *T, node="polish"):
    for t in T: out.setdefault((node, m), []).append(np.asarray(t, float).reshape(-1, 3, 3))
def B(m, u0, u1, v0, v1, y0, y1, skip=""):
    """A box in the stand's frame; skip: faces left out (b bottom, t top, f field side, r rear, s south, n north)."""
    c = lambda a, b, d: W((u0, u1)[a], (v0, v1)[b], (y0, y1)[d]); F = dict(b=((0, 0, 0), (1, 0, 0), (1, 1, 0), (0, 1, 0)), t=((0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)), s=((0, 0, 0), (0, 1, 0), (0, 1, 1), (0, 0, 1)), n=((1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)))
    lo, hi = ("f", "r") if v0 > v1 else ("r", "f"); F[lo] = ((0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)); F[hi] = ((0, 1, 0), (1, 1, 0), (1, 1, 1), (0, 1, 1))
    add(m, *[quad(*[c(*p) for p in q]) for n, q in F.items() if n not in skip])
def vq(m, u0, u1, v, y0, y1): add(m, quad(W(u0, v, y0), W(u1, v, y0), W(u1, v, y1), W(u0, v, y1)))          # a sheet facing the field or the back
def uq(m, u, v0, v1, y0, y1): add(m, quad(W(u, v0, y0), W(u, v1, y0), W(u, v1, y1), W(u, v0, y1)))
def hq(m, u0, u1, v0, v1, y): add(m, quad(W(u0, v0, y), W(u1, v0, y), W(u1, v1, y), W(u0, v1, y)))
def bars(pts, h=1.05, gap=.12, m="hd_galv", foot=.1):
    """The stand's own rail: a round top bar, a bottom bar, upright bars between, a post every 1.8 m."""
    pts = [np.asarray(p, float) for p in pts]
    for q, r in ((h, .025), (foot, .015)): add(m, pipe([p + up * q for p in pts], r, 6))
    for a, b in zip(pts[:-1], pts[1:]):
        L = np.linalg.norm(b - a); d = (b - a) / L; d = d * [1, 0, 1]; d /= max(np.linalg.norm(d), 1e-6); n = max(1, round(L / gap)); s = np.cross(up, d)
        for i in range(1, n): c = a + (b - a) * i / n; w = .008; add(m, quad(c + up * foot - d * w, c + up * foot + d * w, c + up * h + d * w, c + up * h - d * w), quad(c + up * foot - s * w, c + up * foot + s * w, c + up * h + s * w, c + up * h - s * w))
        q = max(1, round(L / 1.8))
        for i in range(q + 1): c = a + (b - a) * i / q; add(m, beam(c, c + up * h, .045, .045, up=tuple(d)))

# ================================================================================================ the bowl
GO, Y0, RI, V0 = .945, 1.5, .42, -3.75
Y = lambda i: Y0 + RI * i
V = lambda i: V0 - GO * i            # back of step i
YD, VD, VW = 4.75, V(7), -13.48                 # the concourse behind the rows, its front edge, the upper floor's face
UA, UB, US = 12.95, 71.05, 4.0
VOM = ((35.3, 38.7), (62.0, 64.2)); AIS = [(13.0, 14.9), (28.3, 30.1), (44.1, 45.8), (59.9, 61.7), (69.1, 71.05)]
def spans(u0, u1, i): 
    r = [(u0, u1)]
    if i <= 2:
        for a, b in VOM: r = [s for p, q in r for s in ((p, min(q, a)), (max(p, b), q)) if s[1] - s[0] > .01]
    return r
for i in range(8):
    u0 = UA if i < 4 else US
    for a, b in spans(u0, UB, i): hq("hd_step", a, b, V(i) + GO, V(i), Y(i))
    for a, b in spans(UA if i == 4 else u0, UB, i): vq("hd_conc", a, b, V(i) + GO, Y(i - 1), Y(i)) if i and (i != 4 or a > UA - .1 or b > UA + .1) else None if i else vq("hd_conc", a, b, V(0) + GO, 0, Y(0))
hq("hd_step", US, UB, VD, VW, YD); vq("hd_conc", US, UB, VD, Y(7), YD); hq("hd_step", 2.95, US, -11.0, VW, YD)
# south-end block: open underneath, a slab edge and soffit over the kiosk
vf = V(4) + GO; B("hd_conc", US, UA, vf + .02, vf - .14, 3.05, Y(4) + .1, "r"); SF = [3.02 + i * .32 for i in range(5)]
for i in range(4, 8): add("hd_conc", quad(W(US, V(i) + GO, SF[i - 4]), W(US, V(i), SF[i - 3]), W(US, V(i), Y(i)), W(US, V(i) + GO, Y(i)))); add("hd_conc", quad(W(US, V(i) + GO, SF[i - 4]), W(UA, V(i) + GO, SF[i - 4]), W(UA, V(i), SF[i - 3]), W(US, V(i), SF[i - 3])))
hq("hd_conc", US, UA, VD, VW, SF[4]); uq("hd_conc", US, VD, VW, SF[4], YD); uq("hd_conc", UA, V(0) + GO, V(0), 0, Y(0))
for i in range(1, 8): uq("hd_conc", UA, V(i) + GO, V(i), 0, Y(i))
uq("hd_conc", UA, VD, VW, 0, YD)
# kiosk under it, its serving opening dark; two flat canopies stepping down in front (photo from the field, photo from the air)
VK = -9.5; B("hd_conc", 4.7, UA, VK, VW, 0, 3.9, "br"); B("hd_dark", 5.3, 9.05, VK + .02, VK - .06, .85, 2.33, "r"); B("hd_galv", 5.2, 9.15, VK + .25, VK - .02, .8, .86); B("hd_conc", 6.0, 6.55, -6.68, -7.2, 0, 3.1, "bt")
def canopy(L, y0, y1, posts):
    c0, c1 = [[W(u, v, y) for u, v in L] for y in (y0, y1)]; add("hd_dark", quad(*c0), quad(*c1)); [add("hd_dark", quad(c0[i], c0[(i + 1) % 4], c1[(i + 1) % 4], c1[i])) for i in range(4)]
    for u, v in posts: B("hd_steel", u - .09, u + .09, v + .09, v - .09, 0, y0, "bt")
canopy(((1.2, -6.1), (11.1, -5.9), (11.1, -6.5), (-.9, -10.8)), 2.45, 2.92, ()); canopy(((1.2, -6.1), (3.9, -6.05), (3.9, -10.8), (-.9, -10.8)), 2.45, 2.92, ((1.7, -6.5), (3.6, -6.5), (-.4, -10.4), (3.6, -10.4)))
canopy(((-1.2, -11.2), (3.6, -11.0), (3.0, -15.9), (-3.8, -16.0)), 3.38, 3.75, ((-.9, -11.6), (3.3, -11.4), (2.7, -15.5), (-3.3, -15.6)))
# the two ways in under the rows: side walls, a dark glazed door at the back, the row above starts behind
for a, b in VOM:
    vb = V(2); hq("hd_conc", a, b, V(0) + GO, vb, .04); vq("hd_conc", a, b, vb, 2.3, Y(3)); vq("hd_glass", a, b, vb + .02, .04, 2.3); B("hd_steel", (a + b) / 2 - .05, (a + b) / 2 + .05, vb + .06, vb, .04, 2.3, "br"); B("hd_steel", a, b, vb + .06, vb, 2.24, 2.34, "r")
    for i in range(3): [uq("hd_conc", u, V(i) + GO, V(i), 0, Y(i)) for u in (a, b)]
# the north end wall, stepped under the rows, and the ground floor behind it
for i in range(8): uq("hd_conc", UB, V(i) + GO, V(i), 0, Y(i))
VB = -24.1; uq("hd_conc", UB, VD, VW, 0, YD); uq("hd_conc", UB, VW, VB, 0, 4.31); uq("hd_conc", 5.03, VW, VB, 0, 4.31); vq("hd_conc", 5.03, 5.3, VW, 0, 4.31)
for v in (-7.5, -13.8): B("hd_leg", UB, UB + .012, v + .02, v - .02, 0, min(4.3, Y(4)), "sbt")
def nd(m, v0, v1, y0, y1, o=.03): B(m, UB, UB + o, v0, v1, y0, y1, "s")
nd("hd_white", -8.8, -10.4, .02, 1.75); nd("hd_door", -8.8, -10.4, 1.75, 2.4); nd("hd_leg", -9.58, -9.62, .02, 1.75, .045)
nd("hd_door", -15.9, -17.6, .02, 4.1); nd("hd_steel", -16.73, -16.77, .02, 2.3, .05); nd("hd_steel", -15.9, -17.6, 2.27, 2.33, .05)
nd("hd_dark", -21.2, -23.7, .02, 4.1); [nd("hd_steel", -21.2, -23.7, y, y + .05, .07) for y in np.arange(.15, 4.0, .19)]
# landings and stairs along the front wall
VL = -1.2; VF = V(0) + GO; LAND_ = [(12.0, 14.2, 1), (28.1, 30.1, -1), (43.9, 45.8, 1), (60.0, 61.95, -1), (69.0, 71.05, -1)]; NS, TR = 9, .31; RH = Y0 / NS
for a, b, s in LAND_:
    B("hd_conc", a, b, VL, VF, 0, Y0, "bt" if a > 13 else "b"); hq("hd_step", a, b, VL, VF, Y0); x = b if s > 0 else a
    for j in range(NS - 1): p, q = x + s * TR * j, x + s * TR * (j + 1); B("hd_conc", min(p, q), max(p, q), VL, VF, 0, Y0 - RH * (j + 1), "br")
    end = x + s * TR * (NS - 1); r = [W(x, VL - .05, Y0), W(end, VL - .05, RH), W(end + s * .3, VL - .05, .02)]; bars(r, .95)
    bars([W(b if s < 0 else a, VF if a > 13 else VF - .1, Y0), W(b if s < 0 else a, VL - .05, Y0), W(x, VL - .05, Y0)] if a > 13 else [W(a + .05, VF, Y0), W(a + .05, VL - .05, Y0), W(x, VL - .05, Y0)])
    add("hd_galv", pipe([W(x, VF + .06, Y0 + .9), W(end, VF + .06, RH + .9)], .02, 6))
if True:      # the south landing reaches the first aisle past the side wall of the open block
    B("hd_conc", 12.0, UA, VF, VF - .02, 0, Y0, "t")
# front rail of the first row between the landings, round the ways in, in front of the south block, up both ends
ed = [14.2, 28.1, 30.1, 43.9, 45.8, 60.0, 61.95, 69.0]
for a, b in zip(ed[::2], ed[1::2]):
    for p, q in spans(a, b, 0): bars([W(p, VF - .06, Y0), W(q, VF - .06, Y0)])
for a, b in VOM: bars([W(a - .06, VF - .06, Y(0)), W(a - .06, V(0), Y(0)), W(a - .06, V(0) - .01, Y(1)), W(a - .06, V(2), Y(2))]); bars([W(b + .06, VF - .06, Y(0)), W(b + .06, V(0), Y(0)), W(b + .06, V(0) - .01, Y(1)), W(b + .06, V(2), Y(2))]); bars([W(a, V(2) - .06, Y(3)), W(b, V(2) - .06, Y(3))])
bars([W(US + .06, vf - .1, Y(4) + .1), W(UA - .02, vf - .1, Y(4) + .1)]); bars([W(UA - .05, VF, Y0), W(UA - .05, V(0) , Y(0)), W(UA - .05, vf, Y(4) + .05)])
bars([W(US + .06, vf - .1, Y(4)), W(US + .06, VD, YD), W(US + .06, -13.3, YD)]); bars([W(UB - .06, VF - .1, Y0), W(UB - .06, V(0), Y(0)), W(UB - .06, VD, YD), W(UB - .06, -13.4, YD)])
bars([W(-.9 + 3.95, -11.05, YD), W(US, -11.05, YD)]) 
# aisles: a half step in every row, hoops to hold, a concrete stub each side at the top
for n, (a, b) in enumerate([(US + .1, 5.8)] + AIS):
    for i in range(4 if n == 0 else 0, 8):
        g, h = V(i), min(RI, YD - Y(7) if i == 7 else RI) / 2; B("hd_conc", a, b, g + .47, g, Y(i), Y(i) + h, "brsn")
        if i in (1, 3, 5): c = W((a + b) / 2, V(i) + .3, Y(i)); d = W((a + b) / 2, V(i) - .5, Y(i + 1)); add("hd_galv", pipe([c, c + up * .9, d + up * .9, d], .02, 6))
    if 0 < n < 5:
        for u in (a - .32, b + .02): B("hd_conc", u, u + .3, VD + .9, VD - .05, Y(7), 5.78, "b")
# the bar along the concourse edge, between the aisles
ed = [5.9, 12.68, 15.22, 27.98, 30.42, 43.78, 46.12, 59.58, 62.02, 69.0]
for a, b in zip(ed[::2], ed[1::2]):
    B("hd_galv", a, b, VD + .12, VD - .16, 5.72, 5.77); n = round((b - a) / 1.4)
    for i in range(n + 1): u = a + .03 + (b - a - .06) * i / n; B("hd_galv", u - .025, u + .025, VD + .01, VD - .04, YD, 5.72, "bt")
    for y in (5.0, 5.24, 5.48): add("hd_galv", tube(W(a, VD - .02, y), W(b, VD - .02, y), .012, n=5))

# ================================================================================================ the upper floor
U0, U1, VR, YB, YT = 2.91, 72.57, -25.07, 4.31, 10.9
hq("hd_conc", U0, U1, VW, VR, YB); hq("hd_dark", U0, U1, VW, VR, YT); uq("hd_beige", U0, VW, VR, YB, YT)
def ribbed(u0, u1, y0, y1):
    vq("hd_beige", u0, u1, VW, y0, y1); n = max(1, round((u1 - u0) / .3))
    for i in range(n): u = u0 + (i + .5) * (u1 - u0) / n; B("hd_rib", u - .035, u + .035, VW + .035, VW, y0, y1, "brt")
G0, G1, CB = 26.65, 30.1, (31.1, 36.1); yl = 7.9
ribbed(U0, G0, yl, YT); ribbed(G1, CB[0], yl, YT); ribbed(CB[1], U1, yl, YT); ribbed(*CB, 10.7, YT); ribbed(U0, 7.45, YB, yl); ribbed(66.1, 67.2, YB, yl); ribbed(69.1, U1, YB, yl); vq("hd_beige", 7.45, 66.1, VW, YB, YD)
vq("hd_beige", *CB, VW, yl, 8.15); vi = VW - .12      # glass set back 12 cm
def win(u0, u1, y0, y1, n, m="hd_glass"):
    vq(m, u0, u1, vi, y0, y1)
    for i in range(n + 1): u = u0 + (u1 - u0) * i / n; B("hd_steel", max(u0, u - .035), min(u1, u + .035), VW - .02, vi, y0, y1, "brt")
    for y in (y0, y1): B("hd_steel", u0, u1, VW - .02, vi, max(y0, y - .04), min(y1, y + .04), "br")
win(7.45, 10.5, YD, yl, 3); win(10.5, 11.6, YD, yl, 1, "hd_teal"); win(11.6, 13.5, YD, yl, 2); win(13.5, 17.9, YD, yl, 4); win(17.9, 18.2, YD, yl, 1, "hd_teal"); win(18.2, 21.4, YD, yl, 3); win(21.4, 21.7, YD, yl, 1, "hd_teal"); win(21.7, 24.8, YD, yl, 3); win(24.8, 26.0, YD, yl, 1, "hd_teal"); win(26.0, G0, YD, yl, 1, "hd_dark")
for u0, u1, n in ((30.8, 34.75, 3), (34.85, 37.6, 2), (38.45, 41.15, 2), (41.35, 45.3, 4), (45.55, 48.6, 3), (48.7, 51.75, 3)): win(u0, u1, 6.54, yl, n); win(u0, u1, 5.76, 6.54, n, "hd_frost"); vq("hd_dark", u0, u1, VW, YD, 5.76)
for u0, u1 in ((G1, 30.8), (34.75, 34.85), (37.6, 38.45), (41.15, 41.35), (45.3, 45.55), (48.6, 48.7), (53.6, 54.1), (57.3, 57.7), (60.9, 61.3), (64.4, 64.6)): vq("hd_dark", u0, u1, VW, YD, yl)
win(51.75, 53.6, YD, yl, 2); [win(a, b, YD, yl, 3) for a, b in ((54.1, 57.3), (57.7, 60.9), (61.3, 64.4))]; k.paint("hd_green", (38, 66, 60), .5); win(64.6, 66.1, YD, yl, 1, "hd_green"); win(67.2, 69.1, YD, yl, 1, "hd_dark")
# the way through beside the middle: timber sides, glass over it and at its back
vb = VW - 4.0; [uq("hd_timber", u, VW, vb, YD, YT) for u in (G0, G1)]; hq("hd_timber", G0, G1, VW, vb, YT - .3); hq("hd_step", G0, G1, VW, vb, YD); vq("hd_glass", G0, G1, vb, YD, YT); B("hd_steel", G0, G1, VW, VW - .25, 7.7, 7.95); vq("hd_glass", G0, G1, VW - .12, 7.95, YT)
for i in range(4): u = G0 + (G1 - G0) * i / 3; B("hd_steel", u - .04, u + .04, VW - .05, VW - .15, 7.95, YT, "bt")
# the coaches' box on the front: a dark tray, glass over it
a, b = CB; vc = VW + 1.3; B("hd_dark", a, b, vc, VW, 8.15, 9.0); vq("hd_glass", a, b, VW - .1, 9.0, 10.7); [uq("hd_beige", u, VW, VW - .1, 9.0, 10.7) for u in CB]; hq("hd_beige", a, b, VW, VW - .1, 10.7); vq("hd_glass", a, b, vc - .02, 9.0, 9.9); [uq("hd_glass", u, vc, VW, 9.0, 9.9) for u in CB]
for i in range(5): u = a + (b - a) * i / 4; B("hd_steel", max(a, u - .03), min(b, u + .03), vc, vc - .06, 9.0, 9.93, "bt")
B("hd_galv", a, b, vc + .02, vc - .06, 9.88, 9.94)
# north end: plum panels on a dark frame, pale posts at the corners, the ground's name
uq("hd_dark", U1, VW, VR, YB - .02, YT); cv = np.linspace(VW - .25, VR + .25, 14); cy = [YB + .02, 5.95, 8.25, 10.85]
for i in range(13):
    for j in range(3): uq("hd_plum", U1 + .05, cv[i] - .015, cv[i + 1] + .015, cy[j] + .015, cy[j + 1] - .015)
for v in (VW, VR + .22): B("hd_beige", U1 - .05, U1 + .12, v, v - .22, YB - .3, YT + .1)
B("hd_beige", U1 - .1, U1 + .06, VW, VR, YB - .12, YB)
def letters(name, rows, w, h, c, bg=None, font="arial.ttf"):
    """A picture of the words, each row [text, left, right, top, bottom] in shares of the board, its letters stretched to that box."""
    im = Image.new("RGBA", (w, h), bg or (*c, 0)); 
    for t, x0, x1, y0, y1 in rows:
        F = ImageFont.truetype("C:/Windows/Fonts/" + font, 200); bb = F.getbbox(t); g = Image.new("L", (bb[2] - bb[0], bb[3] - bb[1]), 0); ImageDraw.Draw(g).text((-bb[0], -bb[1]), t, 255, font=F); g = g.resize((int((x1 - x0) * w), int((y1 - y0) * h)), Image.LANCZOS); im.paste(Image.new("RGBA", g.size, (*c, 255)), (int(x0 * w), int(y0 * h)), g)
    b = io.BytesIO(); im.save(b, "PNG"); return b.getvalue()
v0, v1, y0, y1 = -20.0, -24.15, 4.6, 7.5; fx = lambda v: (v - v0) / (v1 - v0); fy = lambda y: (y1 - y) / (y1 - y0)
k.paint("hd_name", (255, 255, 255), .6, tex=letters("n", [("HANDS", fx(-20.1), fx(-24.06), fy(7.43), fy(6.55)), ("MEMORIAL", fx(-20.05), fx(-24.1), fy(6.37), fy(5.7)), ("OVAL", fx(-20.8), fx(-23.9), fy(5.47), fy(4.67))], 768, 540, (242, 242, 240)), cut=True)
UVQ = [[(0, 1), (1, 1), (1, 0)], [(0, 1), (1, 0), (0, 0)]]
k.add("hd_name", quad(W(U1 + .13, v0, y0), W(U1 + .13, v1, y0), W(U1 + .13, v1, y1), W(U1 + .13, v0, y1)), uv=UVQ, node="polish")
# ---- the back: tan panels, slot windows, the recess round the mast, the entrance block, doors
N0, N1 = 37.9, 44.97; E0, E1, VE = 24.35, 37.9, -27.4
def back(m, u0, u1, v, y0, y1): vq(m, u0, u1, v, y0, y1)
for a, b in ((U0, E0), (N1, U1)):
    back("hd_tan", a, b, VR, YB - .2, YT + .15); hq("hd_tan", a, b, VR, VB, YB - .2); x0, x1 = max(a, 5.03), min(b, UB); back("hd_tan", x0, x1, VB, 0, YB)
    for u in np.arange(a + 2.35, b - .5, 2.35): B("hd_leg", u - .012, u + .012, VR, VR - .012, YB - .2, YT + .15, "fbt")
def slot(u, y0, y1, v, w=.55): B("hd_steel", u - w / 2 - .05, u + w / 2 + .05, v, v - .05, y0 - .05, y1 + .05, "f"); vq("hd_glass", u - w / 2, u + w / 2, v - .06, y0, y1)
for u in (63.2, 61.05, 58.3, 56.1, 52.85, 50.7, 48.55, 23.05, 21.0, 18.85, 15.4, 11.2, 8.4): slot(u, 5.75, 7.95, VR)
for u in (56.15, 54.95, 48.35, 47.15, 23.0, 22.0, 15.6, 14.7): slot(u, .25, 2.1, VB, .5)
for u0, u1 in ((62.9, 65.0), (10.7, 12.8)): B("hd_dark", u0, u1, VB, VB - .05, 0, 3.9, "fb"); B("hd_steel", u0 - .4, u1 + .4, VB, VB - 1.4, 2.62, 2.8); vq("hd_glass", u0 + .2, u1 - .2, VB - .06, .05, 2.4)
for u0, u1 in ((51.7, 53.6), (18.2, 20.1)): B("hd_steel", u0 - .06, u1 + .06, VB, VB - .05, 0, 3.96, "fb"); vq("hd_glass", u0, u1, VB - .06, .05, 3.9); B("hd_steel", (u0 + u1) / 2 - .03, (u0 + u1) / 2 + .03, VB - .05, VB - .09, .05, 3.9, "f")
vn = -21.3; k.paint("hd_umber", (92, 78, 68), .85); vq("hd_umber", N0, N1, vn, 0, YT + 2.2); [uq("hd_umber", u, vn, VR, 0, YT + .15) for u in (N0, N1)]
for y0, y1 in ((5.75, 7.95), (.6, 2.4)): [slot(u, y0, y1, vn, .5) for u in np.linspace(38.7, 44.2, 6)]
B("hd_tan", E0, E1, VR + 1, VE, 0, 9.5, "bf"); B("hd_white", E0 - .15, E1 + .15, VR + .1, VE - .25, 9.5, 9.66); vq("hd_tan", E0, E1, VR, 9.5, YT + .15)
for y0, y1 in ((3.55, 7.0), (.05, 2.7)):
    B("hd_steel", 25.4, 29.9, VE, VE - .06, y0 - .07, y1 + .07, "f"); vq("hd_glass", 25.5, 29.8, VE - .07, y0, y1); [B("hd_steel", u - .03, u + .03, VE - .06, VE - .1, y0, y1, "f") for u in (26.6, 27.65, 28.75)]
for u, y0 in ((35.0, 6.2), (33.4, 6.8), (31.8, 4.4), (35.0, 2.7), (33.4, 3.6), (31.8, .4)): slot(u, y0, y0 + .85, VE)

# ================================================================================================ the roof: one flat plate falling to the back, purlins under it, nine frames
R1, RV, RF, RB = 75.06, -29.28, 14.7, 13.09
yr = lambda v: RF + (RB - RF) * v / RV
def plate(u0, u1, v0, v1):
    c = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]; add("hd_roof", quad(*[W(u, v, yr(v)) for u, v in c])); add("hd_soffit", quad(*[W(u, v, yr(v) - .12) for u, v in c]))
NU, NV = (39.1, 43.6), -21.3; plate(0, R1, 0, NV); plate(0, NU[0], NV, RV); plate(NU[1], R1, NV, RV)
def fascia(u0, v0, u1, v1): add("hd_roof", quad(W(u0, v0, yr(v0) - .3), W(u1, v1, yr(v1) - .3), W(u1, v1, yr(v1) + .04), W(u0, v0, yr(v0) + .04)))
for q in ((0, 0, R1, 0), (0, 0, 0, RV), (R1, 0, R1, RV), (0, RV, NU[0], RV), (NU[1], RV, R1, RV), (NU[0], NV, NU[1], NV), (NU[0], NV, NU[0], RV), (NU[1], NV, NU[1], RV)): fascia(*q)
for v in np.linspace(-.35, RV + .35, 22):
    for a, b in (((.1, R1 - .1),) if v > NV else ((.1, NU[0] - .05), (NU[1] + .05, R1 - .1))): add("hd_steel", beam(W(a, v, yr(v) - .22), W(b, v, yr(v) - .22), .09, .2))
UF = (5.7, 14.5, 21.3, 29.5, 36.5, 46.2, 52.1, 60.7, 69.2)
for u in UF:
    add("hd_steel", beam(W(u, -1.4, yr(-1.4) - .47), W(u, RV + 1.8, yr(RV + 1.8) - .47), .2, .32))
    add("hd_steel", beam(W(u, -13.75, 11.0), W(u, -6.4, yr(-6.4) - .72), .16, .2), beam(W(u, -13.75, 11.0), W(u, -13.75, yr(-13.75) - .6), .16, .2), beam(W(u, -9.9, yr(-9.9) - .7), W(u, -13.75, yr(-13.75) - 1.5), .1, .12))
for a, b in zip(UF[:-1], UF[1:]):      # flat bracing between the frames
    m = (a + b) / 2; add("hd_steel", *[beam(W(p, -2.4, yr(-2.4) - .38), W(q, -6.4, yr(-6.4) - .38), .05, .05) for p, q in ((a, m), (b, m))])
for v in (-13.95, -24.7):
    for a, b in (((5.0, 70.2),) if v > NV else ((5.0, NU[0] - .3), (NU[1] + .3, 70.2))): add("hd_dark", quad(W(a, v, YT), W(b, v, YT), W(b, v, yr(v) - .12), W(a, v, yr(v) - .12)))
for u in (5.0, 70.2): add("hd_dark", quad(W(u, -13.95, YT), W(u, -24.7, YT), W(u, -24.7, yr(-24.7) - .12), W(u, -13.95, yr(-13.95) - .12)))
[add("hd_umber", quad(W(u, NV, YT), W(u, VR + .3, YT), W(u, VR + .3, yr(VR) - .12), W(u, NV, yr(NV) - .12))) for u in (NU[0] - .02, NU[1] + .02)]
for u, v in ((22.5, -3.2), (52.6, -3.2)):      # the two banks of lights under the front edge
    B("hd_galv", u - 1.4, u + 1.4, v + .05, v - .05, 13.62, 13.72); [B("hd_galv", u + d - .2, u + d + .2, v + .3, v - .1, 13.4, 13.6) for d in (-1.2, -.4, .4, 1.2)]; [B("hd_steel", u + d - .03, u + d + .03, v + .03, v - .03, 13.7, 14.3, "bt") for d in (-.5, .5)]
for u, v, w in ((9, -10, 1.4), (12, -19, 1.8), (24.6, -20, 1.2), (30.5, -20.2, 1.4), (53.5, -21.5, 1.3), (58.2, -20.8, 1.6), (60.2, -20.8, 1.6), (59.8, -22.6, 1.4), (62, -22.4, 1.4)):      # plant on the roof (photos from the north and west)
    B("hd_galv", u - w / 2, u + w / 2, v + w * .35, v - w * .35, yr(v) + .15, yr(v) + .95); B("hd_galv", u - w / 3, u + w / 3, v + w * .25, v - w * .25, yr(v) - .02, yr(v) + .15, "bt")
# the mast stands in the notch; the masts' true heights (all six stood 41.5 m)
MAST = [((-80.5, -52.4), 41.9, (-.43, -1.7)), ((-1.31, -90.5), 35.7, (0, 0)), ((84, -31.6), 35.9, (0, 0)), ((67.36, 43.68), 36.5, (0, 0)), ((2.8, 91), 36.7, (0, 0)), ((-106, 42.7), 40.7, (0, 0))]
def masts(Q):
    Q0 = Q.copy()
    for (x, z), h, (dx, dz) in MAST: s = np.hypot(Q0[:, 0] - x, Q0[:, 2] - z) < 6; Q[s] = Q[s] * [1, h / 41.5, 1] + [dx, 0, dz]
    return Q
k.bend("towers", "", masts)

# dugouts between the fence and the front wall: a curved black shell, open to the field, a bench in it
for a, b in ((15.5, 25.1), (30.7, 35.5), (48.8, 58.5)):
    q = [(-.45 + .30 * math.sin(t) * 0 + x, y) for t, x, y in ((0, 0, .05), (0, -.06, .7), (0, .02, 1.3), (0, .28, 1.75), (0, .7, 2.0), (0, 1.15, 2.08))]; ins = [(x + .05, y - .05 * (i > 2)) for i, (x, y) in enumerate(q)]
    for g in (q, ins): add("hd_shell", *[quad(W(a, *g[i]), W(b, *g[i]), W(b, *g[i + 1]), W(a, *g[i + 1])) for i in range(5)])
    for u in np.linspace(a, b, 3 if b - a > 6 else 2): add("hd_shell", *[[W(u, .3, .05), W(u, *g0), W(u, *g1)] for g0, g1 in zip(q[:-1], q[1:])], [W(u, .3, .05), W(u, *q[-1]), W(u, .62, .05)])
    B("hd_white", a + .1, b - .1, .22, -.2, .44, .5); B("hd_white", a + .1, b - .1, -.3, -.36, .75, .95); [B("hd_steel", u - .03, u + .03, .1, -.05, 0, .44, "bt") for u in np.arange(a + .6, b, 1.5)]
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "reserve.py"), encoding="utf-8").read())
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "seats.py"), encoding="utf-8").read())

for (node, m), T in out.items():
    T = np.concatenate(T); N = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); T = T[np.linalg.norm(N, axis=1) > 1e-7]; N = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); N /= np.linalg.norm(N, axis=1, keepdims=True); uv = None
    if P.get(m) is not None:      # the tile runs along a wall and up it; flat on a floor
        h = np.cross(up, N); L = np.linalg.norm(h, axis=1, keepdims=True); h = np.where(L > 1e-3, h / np.maximum(L, 1e-9), [[1.0, 0, 0]]); flat = np.abs(N[:, 1:2]) > .9
        uv = np.stack([np.where(flat, T[..., 0], np.einsum("nij,nj->ni", T, h)), np.where(flat, T[..., 2], -T[..., 1])], -1) / 3.0
    if m == "hd_white" and uv is None and ((np.abs(N[:, 1]) > .9) & (T[..., 1].min(1) > 5)).any(): i = (np.abs(N[:, 1]) > .9) & (T[..., 1].min(1) > 5); k.add("hd_roof", T[i], node=node); T = T[~i]      # the club's flat roof takes the stand roof's tone: pure white in the sun otherwise (photo 373)
    k.add(m, T, uv=uv, node=node)
b = Kit(BACK); hut = lambda c: (np.abs(c[:, 0] + 121) < 6) & (np.abs(c[:, 2] - 119) < 6)      # the hut south-west of the oval has gone (photo from the south-east, 2024)
for n in ("bg_bld_house_joined", "bg_roof_house_metal_joined"): b.drop(n, "", hut)
b.save(OUT + "/hands_backdrop_part1.glb")
k.save(OUT + "/hands.glb"); print("triangles", before, "->", sum(int(p.keep.sum()) for p in k.prims) + sum(len(x[0]) for v in k.new.values() for x in v))
