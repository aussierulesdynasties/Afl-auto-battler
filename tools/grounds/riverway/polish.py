"""polish.py IN OUT : Riverway Stadium, 26 Dec 2026 pass over the finished riverway.glb (no Blender). IN holds riverway.glb as it was.

Measured on: the council's photo of the stand from the field (its camera solved: riverway stands about it within 0-8 px), the 2024 aerial straight down
(raised parts lean 0.18 m a metre of height, taken out) and Google Earth's obliques.
 * the stand: five blocks of ten rows between z -16 and 28 (its north end cut parallel to the roof's) with the players' race under the middle block, on a raised deck with a concrete edge over an open
   dark undercroft, two steel-railed stairs down beside the race, the glazed box behind the south three blocks only and an open deck under the roof north of it;
   the roof steps back 5 m at z 28 over the low south wing, a grey shade sail in front of that. It was one closed wall with seats to z 50 and glass right along.
 * the bank and the ring outside it: plain grass like the park, not striped like the field; the clipped hedge round its outer edge, where the aerial shows it.
"""
import sys, os, math, io, numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from glbkit import Kit, quad, box, beam, tube, pipe
from PIL import Image
IN, OUT = sys.argv[1:3]; k = Kit(IN + "/riverway.glb"); rng = np.random.default_rng(5); up = np.array([0, 1.0, 0])
CX, CZ, R = 26.962, 1.115, 103.951            # the rows are arcs round one middle; off = metres behind the old first row
F0, PIT, RISE, DECK = 1.60, .83, .368, 2.45      # back of the first tread, row depth, row rise, the deck's height
def ang(z): return math.asin((z - CZ) / (R + 1.44))
def P(off, a, y=0.0): return np.array([CX - (R + off) * math.cos(a), y, CZ + (R + off) * math.sin(a)])
A1 = ang(28.3); NSEG = 50
def zn(x): return -16.7 + (x + 79) * .36          # the stand's north end, square to nothing: parallel to the roof's end
def an(o):      # its bearing on the arc 'o'
    lo, hi = ang(-40), ang(0)
    for _ in range(40):
        m = (lo + hi) / 2; p = P(o, m); lo, hi = (m, hi) if p[2] < zn(p[0]) else (lo, m)
    return lo
def seg(o, i, a1=None): a = an(o); return a + ((A1 if a1 is None else a1) - a) * i / NSEG

for n in ("roofs", "seat_posts"): k.drop(n, "")
for m in ("conc_tread", "conc_wall", "podium", "glass_corp"): k.drop("stands", m)
for m in ("podium", "race_gates", "sign_symonds", "sign_home", "sign_away"): k.drop("extras", m)
for m in ("grass_bank", "paving"): k.drop("concourse", m)
k.drop("extras", "roof_grey", lambda c: (c[:, 0] > -80) | (c[:, 2] < 20.5) | (c[:, 2] > 32.6))
for n, m in (("stands", "facade_back"), ("extras", "window_back"), ("extras", "door_back")): k.drop(n, m, lambda c: c[:, 2] < -16.7 + (c[:, 0] + 79) * .36 - .2)
# the back wall: under the open deck it stops at the deck's height; at the south end it stops inside the roof
def wall(V):
    n = V[:, 2] < -3.3; V[n, 1] = np.minimum(V[n, 1], 6.15); s = V[:, 2] > 40; V[s, 2] = 40 + (V[s, 2] - 40) * .80; V[s, 0] += (V[s, 2] - 40) * .02; return V
k.bend("stands", "facade_back", wall); k.bend("stands", "clad_dark", wall)
k.drop("extras", "window_back", lambda c: (c[:, 2] < -3.3) & (c[:, 1] > 5) | (c[:, 2] > 48)); k.drop("extras", "door_back", lambda c: c[:, 2] > 52)

k.paint("conc_tan", (178, 150, 122), .9); k.paint("conc_step", (150, 134, 116), .92); k.paint("under_dark", (58, 52, 48), .95); k.paint("box_wall", (164, 164, 140), .85)
k.paint("box_frame", (168, 172, 128), .6); k.paint("box_glass", (30, 38, 34), .12, .2); k.paint("steel_dk", (92, 96, 98), .5, .4); k.paint("slat_dark", (48, 50, 52), .7)
k.paint("roof_under", (62, 64, 66), .85); k.paint("shade_grey", (112, 130, 146), .8); k.paint("sign_pale", (206, 212, 204), .7); k.paint("panel_blk", (34, 38, 48), .25, .1)
out = {}
def add(m, *T):
    for t in T: out.setdefault(m, []).append(np.asarray(t, float).reshape(-1, 3, 3))
def grid(m, L): add(m, *[quad(L[i][j], L[i + 1][j], L[i + 1][j + 1], L[i][j + 1]) for i in range(len(L) - 1) for j in range(len(L[0]) - 1)])

# ---- the bowl: deck edge, ten stepped rows, end walls
prof = [(.29, 2.10), (.29, 2.68), (.44, 2.68), (.44, DECK)]
for j in range(10): prof += [(F0 + PIT * j, DECK + RISE * j)] + ([(F0 + PIT * j, DECK + RISE * (j + 1))] if j < 9 else [])
TOP, YT = F0 + PIT * 9, DECK + RISE * 9; prof[-1] = (TOP, YT)
L = [[P(o, seg(o, i), y) for o, y in prof] for i in range(NSEG + 1)]; grid("conc_tan", [l[:3] for l in L]); grid("conc_step", [l[2:] for l in L])
grid("under_dark", [[P(.29, seg(.29, i), 2.10), P(1.62, seg(1.62, i), 2.10), P(1.62, seg(1.62, i), 0)] for i in range(NSEG + 1)])
a = A1; q = [(.29, 3.15)] + [(F0 - .2 + PIT * j, DECK + RISE * j + 1.05) for j in range(10)] + [(TOP + .2, YT + 1.05)]; t = P(5, a + .001) - P(5, a); t *= .11 / np.linalg.norm(t)      # the raking south end wall, 1.05 m over the steps
for d in (0, 2): add("conc_tan", *[quad(P(q[i][0], a) + t * d, P(q[i + 1][0], a) + t * d, P(q[i + 1][0], a, q[i + 1][1]) + t * d, P(q[i][0], a, q[i][1]) + t * d) for i in range(len(q) - 1)])
add("conc_tan", *[quad(P(q[i][0], a, q[i][1]), P(q[i + 1][0], a, q[i + 1][1]), P(q[i + 1][0], a, q[i + 1][1]) + 2 * t, P(q[i][0], a, q[i][1]) + 2 * t) for i in range(len(q) - 1)], *[quad(P(o, a), P(o, a) + 2 * t, P(o, a, h) + 2 * t, P(o, a, h)) for o, h in (q[0], q[-1])])
# the north end: the wall under the steps down to the ground, a barred steel rail along its top (the council's photo)
for (o0_, y0_), (o1_, y1_) in zip(prof[1:-1], prof[2:]):
    if o1_ > o0_: add("conc_tan", quad(P(o0_, an(o0_)), P(o1_, an(o1_)), P(o1_, an(o1_), y1_), P(o0_, an(o0_), y0_)))
def nrail(o): return P(o, an(o), max(DECK, DECK + RISE * (o - F0) / PIT) + .02) + np.array([0, 0, .06])
NR = [nrail(o) for o in np.linspace(.4, TOP, 9)]; 
for h in (.12, 1.05): add("steel_dk", pipe([p + up * h for p in NR], .025, 6))
for p, q_ in zip(NR[:-1], NR[1:]):
    add("steel_dk", tube(p, p + up * 1.05, .03, n=6))
    for u_ in np.arange(.1, .95, .12): c = p + (q_ - p) * u_; add("steel_dk", beam(c + up * .12, c + up * 1.05, .016, .016))
# aisles: a half step in every row
BL = [(-15.9, -13.45), (-11.75, -2.6), (-.95, 8.25), (9.9, 19.05), (20.75, 28.0)]; AI = [(BL[i][1] + BL[i + 1][0]) / 2 for i in range(4)]
for z in AI:
    a = ang(z); w = .62 / (R + 5)
    for j in range(9):
        o0, o1, y = F0 + PIT * j - .28, F0 + PIT * j, DECK + RISE * j + RISE / 2; c = [P(o0, a - w, y), P(o0, a + w, y), P(o1, a + w, y), P(o1, a - w, y)]; add("conc_tan", quad(*c), quad(c[0] - up * RISE / 2, c[1] - up * RISE / 2, c[1], c[0]))
    for j in (1, 4, 7): b = P(F0 + PIT * j - .1, a, DECK + RISE * j); add("steel_galv", pipe([b, b + up * .95, b + up * .95 - (P(1, a) - P(0, a)) * .5 - up * .2, b - (P(1, a) - P(0, a)) * .5 - up * (RISE if j else 0)], .022, 6))

# ---- the deck's rail, open at the two stairs; the stairs
RA = .37; ST = ((-3.2, -4.6, -8.7), (9.2, 10.6, 14.7))      # landing from, to, foot (z at the front)
def rail(pts, h=1.0, mids=(.36, .68), r=.024, every=1.5, m="steel_galv"):
    pts = [np.asarray(p, float) for p in pts]
    for q in (h,) + tuple(mids): add(m, pipe([p + up * q for p in pts], r if q == h else r * .7, 6))
    for a_, b_ in zip(pts[:-1], pts[1:]):
        n = max(1, round(np.linalg.norm(b_ - a_) / every))
        for i in range(n + (b_ is pts[-1])): c = a_ + (b_ - a_) * i / n; add(m, tube(c, c + up * h, r, n=6))
def arcpts(z0, z1, off, y, n=None): n = n or max(2, int(abs(z1 - z0) / 1.5) + 1); return [P(off, ang(z), y) for z in np.linspace(z0, z1, n)]
for z0, z1 in ((-15.95, -4.6), (-3.2, 9.2), (10.6, 28.1)): rail(arcpts(z0, z1, RA, 2.68), .85, (.3, .57))
for zl0, zl1, zf in ST:
    fr = -1.25; s = 1 if zf > 0 else -1
    q = [P(o, ang(z), DECK) for o, z in ((.3, zl0), (.3, zl1), (fr, zl1), (fr, zl0))]; add("conc_tan", quad(*q), quad(*[p - up * .3 for p in q]), quad(q[3] - up * .3, q[2] - up * .3, q[2], q[3]), quad(q[0] - up * .3, q[3] - up * .3, q[3], q[0]))
    n = 14; zz = np.linspace(zl1, zf, n + 1)
    for i in range(n):
        y = DECK * (1 - (i + 1) / n); a0, a1 = ang(zz[i]), ang(zz[i + 1])
        if i < n - 1: add("conc_step", quad(P(.2, a0, y), P(fr, a0, y), P(fr, a1, y), P(.2, a1, y)))
        add("conc_step", quad(P(.2, a0, y), P(fr, a0, y), P(fr, a0, y + DECK / n), P(.2, a0, y + DECK / n)))
    for o in (fr, .2):      # the solid concrete string under the flight, its soffit raking as in the photo
        a0, a1 = ang(zl1), ang(zf); b0 = P(o, a0, DECK - .95); b1 = P(o, ang(zf - s * .9), 0); t0, t1 = P(o, a0, DECK + .12), P(o, a1, .12)
        for d in (0, .14): e = (P(1, a0) - P(0, a0)) * (d if o < 0 else -d); add("conc_tan", quad(b0 + e, b1 + e, P(o, a1, 0) + e, t1 + e), quad(b0 + e, t1 + e, t0 + e, t0 + e))
        e = (P(1, a0) - P(0, a0)) * (.14 if o < 0 else -.14); add("conc_tan", quad(t0, t1, t1 + e, t0 + e))
    a0, a1 = ang(zl1), ang(zf); add("conc_tan", quad(P(fr, a0, DECK - .95), P(.2, a0, DECK - .95), P(.2, ang(zf - s * .9), 0), P(fr, ang(zf - s * .9), 0)))
    for o in (fr + .07, .13): rail([P(o, ang(zl1), DECK), P(o, ang(zf), 0)], .95, (.32, .63), every=1.3)
    rail([P(.3, ang(zl0), DECK), P(fr + .07, ang(zl0), DECK), P(fr + .07, ang(zl1), DECK)], 1.0, (.33, .67))
    add("steel_galv", tube(P(fr + .2, ang(zl0 + s * .3), 0), P(fr + .2, ang(zl0 + s * .3), DECK - .3), .08, n=8))

# ---- the race: gate frame at the fence, slatted roof back to the deck, barred sides, barred doors, the photo's three signs
XG, Z0, Z1, HF = -73.55, .66, 5.27, 2.42
for z in (Z0, Z1): add("steel_dk", box((XG, HF / 2, z), (.075, 0, 0), (0, HF / 2, 0), (0, 0, .075)))
add("steel_dk", box((XG, HF - .06, (Z0 + Z1) / 2), (.075, 0, 0), (0, .09, 0), (0, 0, (Z1 - Z0) / 2)))
for z in (Z0, (Z0 + Z1) / 2, Z1): add("steel_dk", beam((XG, HF - .02, z), (-77.3, HF - .3, z), .08, .12))
for x in np.arange(XG - .12, -77.3, -.16): add("slat_dark", box((x, HF + .05 - (XG - x) * .075, (Z0 + Z1) / 2), (.05, 0, 0), (0, .035, 0), (0, 0, (Z1 - Z0) / 2)))
for z in (Z0, Z1):
    for y in (.12, 2.05): add("steel_galv", beam((XG, y, z), (-77.2, y, z), .05, .05))
    for x in np.arange(XG - .15, -77.2, -.13): add("steel_galv", beam((x, .12, z), (x, 2.05, z), .025, .025))
DX = -78.5; add("under_dark", quad((-77.2, 0, Z0), (DX, 0, Z0), (DX, 2.1, Z0), (-77.2, 2.1, Z0)), quad((-77.2, 0, Z1), (DX, 0, Z1), (DX, 2.1, Z1), (-77.2, 2.1, Z1)))
for z0, z1 in ((.8, 2.78), (3.15, 5.12)):
    add("steel_dk", *[box((DX + .06, 1.03, z), (.03, 0, 0), (0, 1.03, 0), (0, 0, .03)) for z in (z0, (z0 + z1) / 2, z1)], *[box((DX + .06, y, (z0 + z1) / 2), (.03, 0, 0), (0, .03, 0), (0, 0, (z1 - z0) / 2)) for y in (.05, 1.0, 2.03)])
    add("steel_galv", *[beam((DX + .07, .05, z), (DX + .07, 2.03, z), .02, .02) for z in np.arange(z0 + .12, z1, .125)])
add("conc_tan", box((DX + .3, 1.05, 2.965), (.3, 0, 0), (0, 1.05, 0), (0, 0, .15)))
def sign(m, a, b, h): a, b = np.array(a, float), np.array(b, float); T = quad(a, b, b + up * h, a + up * h); k.add(m, T, uv=[[(0, 1), (1, 1), (1, 0)], [(0, 1), (1, 0), (0, 0)]], node="extras")
for a_, b_, h in (((XG + .1, 2.3, 4.72), (XG + .1, 2.3, 3.2), .28), ((XG + .1, 2.3, 2.5), (XG + .1, 2.3, .72), .28)): add("sign_pale", box((np.array(a_) + b_) / 2 + up * h / 2, (.012, 0, 0), up * h / 2, (0, 0, (a_[2] - b_[2]) / 2)))
sign("sign_home", (XG + .12, 2.3, 4.72), (XG + .12, 2.3, 3.2), .28); sign("sign_away", (XG + .12, 2.3, 2.5), (XG + .12, 2.3, .72), .28)
sign("sign_symonds", P(.2, ang(6.5), 2.98), P(.2, ang(-.2), 2.98), .5)

for m in ("shelter_roof", "shelter_wall", "steel_galv"): k.drop("extras", m, lambda c: (c[:, 0] < -70.3) & (c[:, 0] > -73.2) & (c[:, 2] > -3.6) & (c[:, 2] < 7.1) & (c[:, 1] < 2.6))
gap = k.find("mesh", "mesh")[0]; mz = gap.V; el = lambda z: float(np.interp(z, *(lambda q: (q[:, 1], q[:, 0]))(np.array(sorted({(round(p[2], 3), round(p[0], 3)) for p in mz.reshape(-1, 3) if p[0] < -60 and p[1] < .01}))[:, ::-1])))
def shift(V):      # the large ones stand on the grass along the fence, not across it
    for lo, hi, dz in ((-21, -10, .8), (15, 25, .8)): g = (V[:, 0] < -67) & (V[:, 0] > -72.2) & (V[:, 1] < 2.6) & (V[:, 2] > lo) & (V[:, 2] < hi); V[g, 2] += dz; V[g, 0] += np.array([el(z) for z in V[g, 2]]) + .2 + 71.9 if g.any() else 0
    return V
for m in ("shelter_roof", "shelter_wall", "steel_galv"): k.bend("extras", m, shift)
k.paint("lime", (176, 192, 98), .8); k.paint("roof_cream", (222, 218, 178), .7)
for z0, z1 in ((-1.95, .55), (5.4, 7.9)):
    c = [np.array(p, float) for p in ((-71.9, 2.62, z0), (-71.9, 2.62, z1), (-74.5, 2.34, z1), (-74.5, 2.34, z0))]; add("roof_cream", quad(*[p + up * .1 for p in c])); add("lime", quad(*c), *[quad(c[i], c[(i + 1) % 4], c[(i + 1) % 4] + up * .1, c[i] + up * .1) for i in range(4)])
    for z in (z0 + .2, z1 - .2): add("steel_dk", box((-73.42, 1.25, z), (.05, 0, 0), (0, 1.25, 0), (0, 0, .05)), box((-74.35, 1.17, z), (.05, 0, 0), (0, 1.17, 0), (0, 0, .05)), beam((-71.95, 2.55, z), (-74.45, 2.28, z), .07, .1))
    add("lime", box((-74.3, 1.08, (z0 + z1) / 2), (.03, 0, 0), (0, .93, 0), (0, 0, (z1 - z0) / 2 - .1))); add("steel_dk", box((-73.9, .43, (z0 + z1) / 2), (.22, 0, 0), (0, .03, 0), (0, 0, (z1 - z0) / 2 - .3)))
    for z in (z0 + .5, z1 - .5): add("steel_dk", box((-73.9, .2, z), (.2, 0, 0), (0, .2, 0), (0, 0, .03)))

# ---- the box behind the south three blocks, windows in frames; the open deck north of it
ZB = -3.75; a0, a1 = ang(ZB), A1; yd = YT + RISE; o0 = TOP + .25
def ys(o): return 10.05 + (o - (-1.9)) * .045      # the roof's underside
nw = 25; W = np.linspace(a0, a1, nw + 1)
grid("box_wall", [[P(o0, a, YT), P(o0, a, 7.35)] for a in W]); grid("box_wall", [[P(o0, a, 8.85), P(o0 - .0, a, ys(o0) + .1)] for a in W]); grid("box_glass", [[P(o0 + .12, a, 7.35), P(o0 + .12, a, 8.85)] for a in W])
for i, a in enumerate(W):
    w = .16 if i % 6 == 0 else .05; add("box_wall" if i % 6 == 0 else "box_frame", beam(P(o0 + .05, a, 7.35), P(o0 + .05, a, 8.85), w * 2, .16, up=P(1, a) - P(0, a)))
    if i < nw and i % 3: m = (a + W[i + 1]) / 2; add("box_frame", beam(P(o0 + .06, m, 7.35), P(o0 + .06, m, 8.85), .035, .1, up=P(1, a) - P(0, a)))
    if i < nw: [add("box_frame", beam(P(o0 + .04, a, y), P(o0 + .04, W[i + 1], y), .07, .16)) for y in (7.38, 8.82)]
back = 17.6; add("box_wall", quad(P(o0, a0, YT), P(back, a0, YT), P(back, a0, ys(back)), P(o0, a0, ys(o0))))
OF = [TOP, TOP + .02, TOP + 3, TOP + 6, back]; dk = [[P(o, an(o) + (a0 - an(o)) * i / 12, YT if o == TOP else yd) for o in OF] for i in range(13)]; grid("conc_step", dk)
rail([l[-1] + np.array([.1, 0, 0]) for l in dk[::2]], 1.05, (.26, .52, .78))
NW = [P(o, an(o)) for o in (TOP, TOP + 3, TOP + 6, back)]      # the deck's north end: the wall from the ground to a solid 1.1 m parapet, white doors in it (Google Earth)
for d in (0, .16): add("conc_tan", *[quad(a_ + [0, 0, d], b_ + [0, 0, d], b_ + up * (yd + 1.12) + [0, 0, d], a_ + up * (yd + 1.12) + [0, 0, d]) for a_, b_ in zip(NW[:-1], NW[1:])])
add("conc_tan", *[quad(a_ + up * (yd + 1.12), b_ + up * (yd + 1.12), b_ + up * (yd + 1.12) + [0, 0, .16], a_ + up * (yd + 1.12) + [0, 0, .16]) for a_, b_ in zip(NW[:-1], NW[1:])], quad(NW[0], NW[0] + [0, 0, .16], NW[0] + [0, yd + 1.12, .16], NW[0] + up * (yd + 1.12)))
for o in (10.8, 12.8, 14.8): t = NW[-1] - NW[0]; t /= np.linalg.norm(t); add("sign_pale", box(P(o, an(o), 1.05) - np.array([0, 0, .03]), t * .5, up * 1.05, np.array([0, 0, .03])))
grid("under_dark", [[P(TOP, seg(TOP, i), 0), P(TOP, seg(TOP, i), YT)] for i in range(NSEG + 1)])

# ---- the roof: bays with ribs, 1.1 m fall to the front, the step back at z 28 over the south wing
def fr(z):      # the front edge's x (aerial, lean out)
    return float(np.interp(z, [-22.5, -12, 0, 12, 20, 28.2], [-75.4, -77.6, -78.7, -78.2, -77.2, -75.4])) if z <= 28.2 else float(np.interp(z, [28.2, 47.5], [-81.6, -75.6]))
FRZ = [-22.5, -15.6, -7.4, 1.4, 11.0, 19.4, 28.2]; BKZ = [(-95.0, -29.5), (-97.3, -19.8), (-98.9, -9.5), (-99.5, .6), (-101.9, 10.2), (-101.4, 20.6), (-98.6, 31.8)]
S2F = [28.2, 36.5, 42.0, 47.5]; S2B = [(-98.6, 31.8), (-94.8, 43.0), (-92.0, 51.0), (-88.4, 59.5)]
def yr(x, z): return 10.4 + (math.hypot(x - CX, z - CZ) - R + 1.9) * .045
def bay(f0, f1, b0, b1, n=5):
    G = []
    for i in range(n + 1):
        t = i / n; zf = f0 + (f1 - f0) * t; F = np.array([fr(min(zf, 28.2) if f1 <= 28.2 else max(zf, 28.2001)), 0, zf]); B = np.array([b0[0] + (b1[0] - b0[0]) * t, 0, b0[1] + (b1[1] - b0[1]) * t]); G.append((F, B))
    for i in range(n):
        for u0, u1 in zip(np.linspace(0, 1, 5)[:-1], np.linspace(0, 1, 5)[1:]):
            c = [G[i][0] + (G[i][1] - G[i][0]) * u0, G[i + 1][0] + (G[i + 1][1] - G[i + 1][0]) * u0, G[i + 1][0] + (G[i + 1][1] - G[i + 1][0]) * u1, G[i][0] + (G[i][1] - G[i][0]) * u1]
            for p in c: p[1] = yr(p[0], p[2])
            T = quad(*c); w = np.linalg.norm(G[0][0] - G[-1][0]) / 6; q = np.array([[(i / n * w, u0 * 4), ((i + 1) / n * w, u0 * 4), ((i + 1) / n * w, u1 * 4)], [(i / n * w, u0 * 4), ((i + 1) / n * w, u1 * 4), (i / n * w, u1 * 4)]]); k.add("roof_grey", T, uv=q, node="roofs"); add("roof_under", T - up * .32)
        for e, h in ((0, .55), (1, .4)):
            a, b = G[i][e].copy(), G[i + 1][e].copy(); a[1], b[1] = yr(a[0], a[2]) + .03, yr(b[0], b[2]) + .03; add("fascia_grey", quad(a - up * h, b - up * h, b, a))
    return G
k.paint("fascia_grey", (168, 176, 184), .55, .2)
LINES = []
def edge(g): a, b = g[0].copy(), g[1].copy(); a[1], b[1] = yr(a[0], a[2]) + .03, yr(b[0], b[2]) + .03; add("fascia_grey", quad(a - up * .5, b - up * .4, b, a))
def cap(g): a, b = g[0].copy(), g[1].copy(); a[1], b[1] = yr(a[0], a[2]) + .05, yr(b[0], b[2]) + .05; add("fascia_grey", beam(a, b, .22, .08))
for i in range(6):
    G = bay(FRZ[i], FRZ[i + 1], BKZ[i], BKZ[i + 1]); LINES.append(G[0]); (edge if i == 0 else cap)(G[0])
G6 = G[-1]; LINES.append(G6); cap(G6)
for i in range(3):
    G = bay(S2F[i] + (1e-3 if i == 0 else 0), S2F[i + 1], S2B[i], S2B[i + 1]); LINES.append(G[0]); cap(G[0]) if i else None
edge(G[-1]); a = np.array([fr(28.2), 0, 28.2]); b = np.array([fr(28.21), 0, 28.2]); edge((a, b)); SE = G[-1]
# solar panels: two arrays a bay, three columns of modules each, as the aerial shows them
def pan(g0, g1, u0, u1, rows):
    for q0, q1 in ((.08, .45), (.55, .92)):
        for r in range(rows):
            v0, v1 = u0 + (u1 - u0) * r / rows, u0 + (u1 - u0) * (r + .92) / rows
            for c in range(3):
                s0, s1 = q0 + (q1 - q0) * c / 3, q0 + (q1 - q0) * (c + .94) / 3; pt = lambda s, v: (lambda p: np.array([p[0], yr(p[0], p[2]) + .16, p[2]]))((g0[0] + (g0[1] - g0[0]) * v) * (1 - s) + (g1[0] + (g1[1] - g1[0]) * v) * s)
                add("panel_blk", quad(pt(s0, v0), pt(s1, v0), pt(s1, v1), pt(s0, v1)))
ends = LINES[:7]
for i in range(6): pan(ends[i], ends[i + 1], *((.27, .78) if i > 2 else (.37, .8)), 9 if i > 2 else 7)
SS = LINES[7:] + [SE]
for i in range(3): pan(SS[i], SS[i + 1], .22, .8, 8)
# roof steel: a raking girder and a pair of columns on every bay line, in sight on the open deck
for i, g in enumerate(ends + SS[1:]):
    F, B = g; d = (B - F) / np.linalg.norm(B - F); a, b = F + d * .4, B - d * .4; a[1], b[1] = yr(a[0], a[2]) - .55, yr(b[0], b[2]) - .5; add("steel_dk", beam(a, b, .2, .42))
    if i in (1, 2):
        at = lambda o, y: (F + d * (o + 1.9)) * [1, 0, 1] + up * y; under = lambda o: at(o, 0) + up * (yr(*at(o, 0)[[0, 2]]) - .7)
        add("steel_dk", beam(at(TOP + .9, yd), under(TOP + .3), .26, .3), beam(at(TOP + 5.5, yd), under(TOP + 5.5), .22, .22), beam(at(TOP + 5.5, yd + .2), under(TOP + 2.2), .13, .13))
for o in (TOP + .6, TOP + 6):      # the overhang past the north end: a leaning column off the end wall and its brace
    b_ = P(o, an(o), yd) + np.array([0, 0, .4]); h_ = b_ + np.array([.6, 0, -2.6]); h_[1] = yr(h_[0], h_[2]) - .45; c_ = b_ + np.array([0, 0, 3.2]); add("steel_dk", beam(b_, h_, .26, .28), beam(c_, b_ * .25 + h_ * .75, .14, .14))
for u in (.25, .5, .75):
    for i in range(6): a, b = [g[0] + (g[1] - g[0]) * u for g in (ends[i], ends[i + 1])]; a[1], b[1] = yr(a[0], a[2]) - .5, yr(b[0], b[2]) - .5; add("steel_dk", beam(a, b, .12, .24))

# ---- the south wing: the deck runs on behind its own edge and rail, dark glass under the lower roof
E = [np.array(p, float) for p in ((-75.55, 0, 28.6), (-75.5, 0, 36), (-75.2, 0, 44.5), (-73.2, 0, 51), (-71.0, 0, 56.2))]
add("conc_tan", *[quad(E[i] + up * 2.1, E[i + 1] + up * 2.1, E[i + 1] + up * 2.68, E[i] + up * 2.68) for i in range(4)], *[quad(E[i] + up * 2.68, E[i + 1] + up * 2.68, E[i + 1] + up * 2.68 - np.array([.15, 0, 0]), E[i] + up * 2.68 - np.array([.15, 0, 0])) for i in range(4)])
WL = []
for g in SS: d = (g[1] - g[0]) / np.linalg.norm(g[1] - g[0]); WL.append(g[0] + d * 2.4)
WL[-1] = WL[-1] + (WL[-2] - WL[-1]) / np.linalg.norm(WL[-2] - WL[-1]) * 1.2
inn = [WL[0], WL[1], WL[2], WL[3], np.array([-76.9, 0, 55.6])]
for i in range(4):
    a, b, c, d = E[i], E[i + 1], inn[min(i + 1, 4)], inn[i]; add("conc_step", quad(a + up * DECK, b + up * DECK, c + up * DECK, d + up * DECK)); add("under_dark", quad(a + up * 2.1, b + up * 2.1, c + up * 2.1, d + up * 2.1)); s = np.array([-1.3, 0, 0]); add("under_dark", quad(a + s, b + s, b + s + up * 2.1, a + s + up * 2.1))
rail([p + up * 2.68 - np.array([.07, 0, 0]) for p in E], .85, (.3, .57)); add("conc_tan", quad(E[4], inn[4], inn[4] + up * 2.68, E[4] + up * 2.68)); rail([E[4] + up * 2.6 - np.array([.1, 0, .05]), inn[4] + up * 2.6 - np.array([0, 0, .05]), WL[3] + up * 2.6], .9, (.3, .6))
for i in range(3):
    a, b = WL[i], WL[i + 1]; n = 5; h = lambda p: up * (yr(p[0], p[2]) - .3)
    for j in range(n):
        p, q = a + (b - a) * j / n, a + (b - a) * (j + 1) / n; add("box_glass", quad(p + up * DECK, q + up * DECK, q + h(q), p + h(p))); add("steel_dk", beam(p + up * DECK, p + h(p), .1, .14)); add("steel_dk", beam(p + up * 5.0, q + up * 5.0, .1, .22))
bk = np.array([-88.0, 0, 57.4]); add("clad_plain", quad(WL[3], bk, bk + up * (yr(bk[0], bk[2]) - .3), WL[3] + up * (yr(WL[3][0], WL[3][2]) - .3))); k.paint("clad_plain", (46, 54, 68), .6, .2)
e = P(TOP + .25, A1); add("box_wall", quad(e + up * DECK, WL[0] + up * DECK, WL[0] + up * yr(WL[0][0], WL[0][2]), e + up * yr(e[0], e[2])))
# the grey sail on four masts in front of the wing
C = [np.array(p, float) for p in ((-71.7, 3.3, 31.6), (-67.0, 4.3, 43.5), (-75.6, 3.7, 46.6), (-79.4, 4.4, 35.2))]; C[3][0] = -76.4; n = 10
def sail(u, v): p = C[0] * (1 - u) * (1 - v) + C[1] * u * (1 - v) + C[2] * u * v + C[3] * (1 - u) * v; m = sum(C) / 4; b = 4 * (u * (1 - u) + v * (1 - v)) / 2; e = max(4 * u * (1 - u) * (1 - 4 * v * (1 - v)), 4 * v * (1 - v) * (1 - 4 * u * (1 - u))); return p + (m * [1, 0, 1] + p * [0, 1, 0] - p) * .09 * e
grid("shade_grey", [[sail(i / n, j / n) for j in range(n + 1)] for i in range(n + 1)])
for i, c in enumerate(C): f = c.copy(); f[1] = 2.45 if i == 3 else 0; add("steel_galv", tube(f, c + up * .15, .07, n=8))

# the two blue sails north of the stand, where the aerial has them (they were one square over both)
nb = lambda c: (c[:, 0] < -69) & (c[:, 2] < -30.5) & (c[:, 2] > -45); k.drop("extras", "sail_blue", nb); k.drop("extras", "steel_white", lambda c: nb(c) & (c[:, 1] < 5))
k.paint("sail_n", (44, 104, 196), .8)
def sail4(C, n=8, sag=.07):
    C = [np.array(p, float) for p in C]; me = sum(C) / 4
    def at(u, v): p = C[0] * (1 - u) * (1 - v) + C[1] * u * (1 - v) + C[2] * u * v + C[3] * (1 - u) * v; e = max(4 * u * (1 - u) * (1 - 4 * v * (1 - v)), 4 * v * (1 - v) * (1 - 4 * u * (1 - u))); return p + (me - p) * [1, 0, 1] * sag * e
    grid("sail_n", [[at(i / n, j / n) for j in range(n + 1)] for i in range(n + 1)])
    for c in C: add("steel_dk", box(c * [1, .5, 1] + [0, .05, 0], (.07, 0, 0), up * (c[1] / 2 + .05), (0, 0, .07)))
A_, B_, C_, D_ = [np.array(p, float) for p in ((-68.6, 2.9, -37.2), (-72.2, 2.9, -26.4), (-75.3, 3.0, -27.2), (-71.8, 3.0, -38.3))]; m0, m1 = (A_ + B_) / 2, (D_ + C_) / 2
sail4((A_, m0, m1, D_)); sail4((m0, B_, C_, m1)); add("steel_galv", beam(m0, m1, .1, .12), beam(B_, C_, .1, .12), beam(A_, D_, .1, .12)); sail4(((-73.3, 3.6, -42.3), (-76.9, 4.2, -32.0), (-85.3, 3.6, -34.9), (-81.8, 4.2, -45.3)))

# ---- the ground round the stand and the bank: paving where the aerial has it, plain grass elsewhere
X0, Y0, AX, AZ, ROT = -.41, 1.12, 86.05, 72.72, 0
def ring(r0, r1, b0, b1, m, uvm, y=-.02, st=1.0):
    n = max(1, int(round((b1 - b0) / st))); T, U = [], []
    pt = lambda b, r: np.array([r(b) * math.sin(math.radians(b)), y, -r(b) * math.cos(math.radians(b))])
    for i in range(n):
        b, c = b0 + (b1 - b0) * i / n, b0 + (b1 - b0) * (i + 1) / n; T.append(quad(pt(b, r1), pt(c, r1), pt(c, r0), pt(b, r0)))
    T = np.concatenate(T); k.add(m, T, uv=T[..., [0, 2]] / uvm, node="concourse")
src = k.find("concourse", "grass_bank")[0].V; e = np.concatenate([src[:, 0], src[:, 1], src[:, 2]]); br = np.degrees(np.arctan2(e[:, 0], -e[:, 2])) % 360; rr = np.hypot(e[:, 0], e[:, 2]); inner = rr < 95; o = np.argsort(br[inner]); IB, IR = br[inner][o], rr[inner][o]
fin = lambda b: float(np.interp(b % 360, IB, IR, period=360))
nz = rng.random((256, 256)); 
def blur(a, s):
    f = np.fft.fft2(a); u = np.fft.fftfreq(256)[:, None]; v = np.fft.fftfreq(256)[None]; g = np.real(np.fft.ifft2(f * np.exp(-2 * (math.pi * s) ** 2 * (u * u + v * v)))); return (g - g.mean()) / g.std()
t = blur(nz, .8) * .045 + blur(rng.random((256, 256)), 4) * .03 + blur(rng.random((256, 256)), 18) * .035; g = np.clip(np.array([70, 94, 54])[None, None] * (1 + t[..., None] * [1.25, 1, .9]), 0, 255).astype("u1"); bio = io.BytesIO(); Image.fromarray(g).save(bio, "PNG"); k.paint("grass_park", (255, 255, 255), .95, tex=bio.getvalue())
OUTER = 104.0
def rh(b):      # the hedge's middle, from the aerial by bearing
    return float(np.interp(b % 360, [0, 10, 20, 40, 60, 90, 107, 120, 130, 166, 171, 200, 228, 300, 342, 360], [99.2, 99.3, 100, 100.4, 100.6, 101, 102.2, 102.9, 103.4, 104.4, 104.7, 104.9, 104.6, 100, 98.9, 99.2]))
gr = lambda b: min(OUTER, rh(b) + 1.0)
STAND = (228.0, 294.0)
for b0, b1 in ((294, 370), (374, 526), (531, 588)): ring(fin, gr, b0, b1, "grass_park", 6.0)
for b0, b1 in ((294, 370), (374, 418), (533, 588)): ring(gr, lambda b: OUTER, b0, b1, "paving", 2.4) if True else None
ring(gr, lambda b: OUTER, 418, 526, "grass_park", 6.0)
for b0, b1 in ((370, 374), (526, 531), STAND): ring(fin, lambda b: OUTER, b0, b1, "paving", 2.4)
# the hedge, clipped square, 1.5 m high: leafy top and sides pushed about a little
def hedge(b0, b1, m, w=1.9, h=1.5):
    n = int((b1 - b0) * 1.75 / .5); S = []; prof = [(-w / 2, 0), (-w / 2 - .05, h * .5), (-w / 2 + .05, h * .93), (-w * .25, h), (0, h), (w * .25, h), (w / 2 - .05, h * .93), (w / 2 + .05, h * .5), (w / 2, 0)]
    for i in range(n + 1):
        b = math.radians(b0 + (b1 - b0) * i / n); r = rh(math.degrees(b)); d = np.array([math.sin(b), 0, -math.cos(b)]); S.append([d * (r + o + rng.normal(0, .06) * (y > 0)) + up * (y + rng.normal(0, .05) * (y > 0)) for o, y in prof])
    S = np.array(S); T, U = [], []
    for i in range(n):
        for j in range(8):
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            for tr in ((0, 1, 2), (0, 2, 3)): T.append([S[q[x]] for x in tr]); U.append([(q[x][0] * .5 / 2.4, q[x][1] * .55 / 2.4) for x in tr])
    for i in (0, n): T += [[S[i][4], S[i][j], S[i][j + 1]] for j in range(8)]; U += [[(0, 0), (.2, 0), (.2, .2)]] * 8
    k.add(m, T, uv=U, node="concourse")
def leaves(name, c):
    t = blur(rng.random((256, 256)), 1.3) * .16 + blur(rng.random((256, 256)), 5) * .1 + blur(rng.random((256, 256)), 26) * .08; g = np.clip(np.array(c, float)[None, None] * (1 + t[..., None]), 0, 255).astype("u1"); bio = io.BytesIO(); Image.fromarray(g).save(bio, "PNG"); k.paint(name, (255, 255, 255), .95, tex=bio.getvalue())
leaves("hedge_dark", (52, 74, 38)); leaves("hedge_lime", (92, 108, 46))
for b0, b1, m in ((342, 369.6, "hedge_dark"), (375.3, 418, "hedge_dark"), (467, 490, "hedge_dark"), (531.5, 588, "hedge_lime")): hedge(b0, b1, m)

# ---- the fence stands on the real fence line traced off the aerials (data/ground_boundaries.json), not on the first draft's ellipse, which ran up to 2 m inside it along the stand:
# the game's boards keep 1 m inside the real line, so there the mesh hung in front of them and greyed their names
import json
D_ = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "data", "ground_boundaries.json")))["grounds"]["riverway"]; FR_, FC_, TU_ = D_["frame"], D_["fence"], math.radians(D_["frame"][2])
def outby(p):      # how far (x, z) must go out from the middle to stand on the real line
    x, z = p[..., 0] - FR_[0], p[..., 2] - FR_[1]; t = np.arctan2(-x * math.sin(TU_) + z * math.cos(TU_), x * math.cos(TU_) + z * math.sin(TU_))
    return FC_[0] + sum(FC_[2 * i - 1] * np.cos(i * t) + FC_[2 * i] * np.sin(i * t) for i in range(1, (len(FC_) + 1) // 2)) - np.hypot(x, z)
def push(V, by): r = np.hypot(V[..., 0] - FR_[0], V[..., 2] - FR_[1]); V = V.copy(); V[..., 0] += (V[..., 0] - FR_[0]) / r * by; V[..., 2] += (V[..., 2] - FR_[1]) / r * by; return V
way = lambda V: np.arctan2(V[..., 2] - FR_[1], V[..., 0] - FR_[0])
g_ = mz.reshape(-1, 3); g_ = g_[g_[:, 1] < .01]; o_ = np.argsort(way(g_)); wa_, ou_ = way(g_)[o_], outby(g_)[o_]
in_ = ou_ > np.convolve(np.r_[ou_[-30:], ou_, ou_[:30]], np.ones(61) / 61, "valid") ; wa_, ou_ = wa_[in_], ou_[in_]      # the fence has two faces 12 cm apart: one push a bearing, the inner face's, so it keeps its width
for m in ("mesh", "conc_wall"): k.bend("mesh", m, lambda V: push(V, np.interp(way(V), wa_, ou_, period=2 * math.pi)))
print("fence moved out by", ou_.min().round(2), "to", ou_.max().round(2), "m")

# ---- the fence across the part the old gate left open (its own mesh and posts)

for z0, z1 in ((-2.75, Z0), (Z1, 5.75)):
    n = max(1, round((z1 - z0) / 1.4)); Q = [np.array([el(z), 0, z]) for z in np.linspace(z0, z1, n + 1)]; Q[-1 if z1 == Z0 else 0][0] = XG
    Q = [push(q, outby(q)) for q in Q]
    for a, b in zip(Q[:-1], Q[1:]): w = np.linalg.norm(b - a) / 1.38; k.add("mesh", quad(a, b, b + up * 1.1, a + up * 1.1), uv=[[(0, 1), (w, 1), (w, 0)], [(0, 1), (w, 0), (0, 0)]], node="mesh"); add("steel_galv", tube(a, a + up * 1.1, .03, n=6), tube(b, b + up * 1.1, .03, n=6), pipe([a + up * 1.1, b + up * 1.1], .025, 6))

for m, T in out.items():
    T = np.concatenate(T); T = T[np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) > 1e-7]; ax = np.abs(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])); k.add(m, T, node="stands")
k.save(OUT + "/riverway.glb")
import sign_backs; sign_backs.run(OUT + "/riverway.glb", ["sign_symonds", "sign_home", "sign_away"])      # their backs are plain: the match camera sees them from behind

# ---- the seats: ten rows a block, each row's colour read off the photo (blocks 0-2, north to south; the south two repeat the pattern), five royal blue ones over the race
import glob
for f in glob.glob(OUT + "/seats_*.bin"): os.remove(f)
PAT = [["paleblue", "paleblue", "greyblue", "teal", "teal", "green", "greyblue", "greyblue", "green", "green"], ["mint", "mint", "green", "greyblue", "greyblue", "greyblue", "green", "green", "greyblue", "greyblue"],
       ["paleblue", "paleblue", "greyblue", "teal", "teal", "green", "greyblue", "greyblue", "dkgreen", "dkgreen"]]; PAT += [PAT[1], PAT[0]]
SE_, TOT = {}, 0
for b, (z0, z1) in enumerate(BL):
    a1 = ang(z1); st = .455 / (R + 1.44)
    for j in range(10):
        o = F0 + PIT * j - .02; a = a1 - st / 2; e = an(o) + .45 / R if b == 0 else ang(z0); i = 0; n = int((a1 - ang(z0)) / st + .5)
        while a > e:
            p = P(o, a, DECK + RISE * j); f = P(0, a) - P(1, a); t = np.cross(up, f); c = "blue" if b == 2 and j == 6 and n * .46 <= i < n * .46 + 5 else PAT[b][j]; TOT += 1
            SE_.setdefault(c, []).append([t[0], 0, f[0], p[0], 0, 1, 0, p[1], t[2], 0, f[2], p[2]]); a -= st; i += 1
for c, s in SE_.items(): np.array(s, "<f4").tofile(OUT + "/seats_seat_%s.bin" % c)
print("seats", TOT, {c: len(s) for c, s in SE_.items()})
