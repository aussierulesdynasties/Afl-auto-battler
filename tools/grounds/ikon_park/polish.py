"""Ikon Park, the 1997-2005 bowl: python polish.py BASE OUT. Reads BASE/ikon_park.glb and plan.json; writes OUT/ikon_park.glb,
OUT/seats_*.bin and OUT/seat_tmpl*.bin. The plan (fence, roof edges, annexes) is the old model's; every height, row and seat is new.

Heights: Google Earth's own (tools/grounds/legacy/ikon_park/README.md) and the 1994 aerial, whose camera was solved again: with the
old model's 28 m Pratt roof the painted centre square came out 48.6 m and the fence 9 m out; with 13-20 m it is 46 m (45.7 was the size
then) and 4.75 m, as measured. Sections: Legends from Wikimedia "Princes Park 03 02 17" (horizon and scale off the players and
the fence), Pratt and the benches from the ground photo I2, Heroes and Gardiner from the 2025 photos.

After it, in tools/grounds: ikon_park/land_fill.py ikon_park OUT, far_land.py ikon_park -37.7839538 144.961459 DIR, ikon_park/paint_fit.py and ikon_park/land_colour.py ikon_park IN OUT (once each: its own glb; its backdrop_part1), face_right.py on the glbs, then seat_clear.py --write ikon_park."""
import sys, os, json, math
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from glbkit import Kit, beam, box, tube
BASE, OUT = sys.argv[1:3]; os.makedirs(OUT, exist_ok=True)
G = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "plan.json"))); C = np.array(G["centre"])
k = Kit(BASE + "/ikon_park.glb"); before = sum(len(p.T) for p in k.prims)
for m in ("seatrow", "seatrowlegends", "concrete", "roof", "white", "greyroof", "under", "red", "steel", "glassdark", "timber", "roofgrey", "steeldark", "cladding", "brick", "wood"): k.drop("", m)
for n, c, r in (("ip_wall", (66, 69, 74), .9), ("ip_board", (176, 180, 180), .85), ("ip_fence", (214, 216, 212), .8), ("ip_awning", (158, 138, 116), .8), ("ip_glass", (58, 72, 78), .25), ("ip_rail", (168, 172, 174), .6),
                ("ip_soffit", (118, 116, 112), .95), ("ip_iron", (205, 200, 184), .7), ("ip_slat", (128, 134, 126), .9), ("ip_step", (196, 192, 182), .95)): k.paint(n, c, r)
TILE = dict(brick=2, timber=2, wood=2, glassdark=3)
M = lambda P: np.stack([np.asarray(P)[..., 0], np.asarray(P)[..., 2], -np.asarray(P)[..., 1]], -1)      # x east, y north, z up -> the model's x, y up, z south
Q3 = {}


def face(mat, P, out=None, uv=None):
    """A flat piece with corners P (3 or 4) in x, y, z up; out: the way it should look."""
    P = np.asarray(P, float); n = np.cross(P[1] - P[0], P[2] - P[0])
    if np.linalg.norm(n) < 1e-9 and len(P) > 3: n = np.cross(P[2] - P[0], P[3] - P[0])
    if out is not None and n @ np.asarray(out, float) < 0: P = P[::-1]; n = -n; uv = None if uv is None else uv[::-1]
    if uv is None:
        s = TILE.get(mat, 4.0); a = np.abs(n) / (np.linalg.norm(n) + 1e-12); uv = P[:, :2] / s if a[2] > .7 else P[:, [1, 2]] / s if a[0] > a[1] else P[:, [0, 2]] / s
    uv = np.asarray(uv, float); W = M(P)
    for t in ([0, 1, 2], [0, 2, 3])[:len(P) - 2]: Q3.setdefault(mat, []).append((W[t], uv[t]))


def solid(mat, T): k.add(mat, T, node="ikonpark_new")
def bar(mat, a, b, w, h=None): solid(mat, beam(M(a), M(b), w, h))


# ------------------------------------------------------------------------------------------ the plan, by degrees round the centre
P = np.array(G["pitch"])[:, :2]; cp = P.mean(0); d = P - cp; F0 = P + d / np.linalg.norm(d, axis=1)[:, None] * G["grass_offset"] - C
_a = np.degrees(np.arctan2(F0[:, 1], F0[:, 0])); _o = np.argsort(_a)
ANG = np.arange(361) - 180.0; FEN = np.interp(ANG, _a[_o], np.hypot(*F0.T)[_o], period=360)
FEN = np.convolve(np.r_[FEN[-5:-1], FEN[:-1], FEN[:5]], np.ones(5) / 5, "same")[4:-4]; FEN[-1] = FEN[0]
def at(c, r, z=0.0): t = math.radians(c - 180.0); return np.array([C[0] + r * math.cos(t), C[1] + r * math.sin(t), z])
def fen(c): return FEN[int(c) % 360]
def along(name, side):
    q = np.array(G[name][side]); v = q[:, :2] - C; a = np.unwrap(np.arctan2(v[:, 1], v[:, 0])); return q, np.degrees(a), np.hypot(*v.T)


class Roof:
    """front and back edges by angle, the height of each, how deep; under(c, r): the first surface over a place."""
    def __init__(self, a0, a1, F, B, zf, zb, thick): self.a0, self.a1, self.F, self.B, self.zf, self.zb, self.th = a0, a1, F, B, zf, zb, thick
    def rf(self, c): return float(self.F(c - 180.0))
    def rb(self, c): return float(self.B(c - 180.0))
    def top(self, c, r):
        a = c - 180.0; f, b = self.rf(c), self.rb(c); w = min(1, max(0, (r - f) / (b - f))); return float(self.zf(a) + (self.zb(a) - self.zf(a)) * w)
    def under(self, c, r): return self.top(c, r) - self.th if self.rf(c) - .05 <= r else 99.0
def edge(name, side):
    q, a, r = along(name, side); o = np.argsort(a); return lambda x: np.interp(x - 360 * round((x - a.mean()) / 360), a[o], r[o])
def curve(xs, ys):
    from scipy.interpolate import PchipInterpolator
    p = PchipInterpolator(xs, ys); return lambda x: float(p(min(xs[-1], max(xs[0], x - 360 * round((x - (xs[0] + xs[-1]) / 2) / 360)))))


R = dict(
    # Google Earth: 12 m at the low middle, 15-16 at the south-east crest, 13-17 at the north-east; the 2017 photo gives the crest 15 at the front, 12.2 under it at the seats' back wall
    legends=Roof(-78, 22, edge("legends", "front"), edge("legends", "back"), curve([-78, -62, -50, -40, -28, -14, 0, 10, 22], [11.2, 14.0, 15.2, 15.0, 13.6, 12.2, 12.0, 13.2, 14.6]), curve([-78, -30, 22], [9.9, 10.4, 11.0]), .8),
    heroes=Roof(40, 95, lambda a: min(edge("heroes", "front")(a), fen(a + 180) + 22.6), edge("heroes", "back"), curve([40, 95], [15.6, 15.6]), curve([40, 95], [15.6, 15.6]), .5),
    gardiner=Roof(99, 134, lambda a: fen(a + 180) + np.interp(a, [99, 105, 111, 134], [15.2, 15.9, 16.8, 17.5]), lambda a: fen(a + 180) + np.interp(a, [99, 105, 111, 134], [31.2, 31.8, 32.6, 33.2]), curve([99, 134], [10.0, 10.0]), curve([99, 134], [10.0, 10.0]), .35),
    pratt=Roof(-151, -90, edge("pratt", "front"), edge("pratt", "back"), curve([-151, -140, -131, -122, -112, -101, -90], [19.7, 20.2, 20.1, 17.9, 14.0, 12.6, 13.0]), curve([-151, -140, -131, -122, -112, -101, -90], [19.7, 20.2, 20.1, 17.9, 14.0, 12.6, 13.0]), .9),
    west=Roof(143, 201, lambda a: fen(a + 180) + np.interp(a % 360, [144, 150, 157, 167, 176, 185, 201], [16.5, 16.8, 17.2, 18.5, 20.5, 20, 20]), lambda a: fen(a + 180) + np.interp(a % 360, [144, 157, 167, 176, 188, 203], [34.9, 35.2, 37.1, 38, 36.6, 36.7]),
              curve([143, 201], [12.0, 12.0]), curve([143, 201], [12.0, 12.0]), .8))
CLEAR = 2.5      # floor to the first surface over it, the least anywhere
AISLE = 8        # an aisle every 8 degrees (11-15 m), as the 2025 Legends photo


# ------------------------------------------------------------------------------------------ the sections: treads as (offset, offset, height, seat, tier)
def owner(a):
    a = (a + 180) % 360 - 180
    for n, x0, x1 in (("legends", -78, 22), ("east", 22, 40), ("heroes", 40, 95), ("north", 95, 99), ("gardiner", 99, 134), ("north", 134, 143), ("west", 143, 180), ("west", -180, -159), ("box", -159, -151), ("pratt", -151, -90), ("south", -90, -78)):
        if x0 <= a < x1: return n
SH = {"g": lambda c: R["gardiner"].rf(c) - fen(c) + .2, "p": lambda c: float(np.interp(c - 180, [-150, -142, -134, -126, -118, -90], [18.6, 16.6, 14.8, 13.6, 13.2, 13.2])), "": lambda c: 0.0}


class T:                                                                                   # one tread
    def __init__(s, o0, o1, z, seat=None, tier="", front="concrete", par=None): s.o0, s.o1, s.z, s.seat, s.tier, s.front, s.par = o0, o1, z, seat, tier, front, par
    def r(s, c, e): return fen(c) + SH[s.tier](c) + (s.o0 if e == 0 else s.o1)


def block(i): return i // AISLE
TAN = "seat_ip_tan"
NAVY, PALE, RED, BLUE, YEL, GREY = "seat_ip_navy", "seat_ip_pale", "seat_ip_red", "seat_ip_blue", "seat_ip_yellow", "seat_ip_grey"
BRED, BGRN, BTIM, BMAR, BYEL = "seat_ip_bench_red", "seat_ip_bench_green", "seat_ip_bench_timber", "seat_ip_bench_maroon", "seat_ip_bench_yellow"
def pick(a, tab):
    for x, s in tab:
        if a < x: return s
    return tab[-1][1]
def lowseat(n, i):
    a = (block(i) * AISLE + AISLE / 2) - 180; a = a if a < 180 else a - 360; two = NAVY if block(i) % 2 else PALE
    if n in ("legends", "east", "south"): return two
    if n == "heroes": return pick(a, [(48, PALE), (56, RED), (64, PALE), (72, NAVY), (88, RED), (99, PALE)])
    if n == "gardiner": return pick(a, [(112, BGRN), (120, BRED), (128, BYEL), (140, BGRN)])
    if n == "pratt" or n == "box": return pick(a, [(-140, BLUE), (-132, RED), (-124, GREY), (-116, YEL), (-104, BLUE), (-80, RED)])
    return BLUE if n == "west" or a > 140 else BGRN if a > 110 else PALE


LEAD = .2       # the first row behind a parapet is this much deeper, or its seats stand against the wall
def rows(o, z, n, tread, rise, seat, tier="", front=None, par=None, cap=None):
    """n treads from offset o and height z up; cap(o_middle, o_back): the highest a tread there may be."""
    L = []
    for q in range(n):
        if cap and z > cap(o + tread * .5, o + tread): break
        w = tread + (LEAD if q == 0 and par else 0); L.append(T(o, o + w, z, seat, tier, front if q == 0 and front else "concrete", par if q == 0 else None)); o += w; z += rise
    return L, o, z - rise


def section(i):
    """lower: the treads from the fence out; upper: a deck of its own over them, with its underside; wall: the seats' back wall."""
    a = i - 180 + .5; n = owner(a); s = lowseat(n, i); roof = R.get(n); S = dict(n=n, low=[], up=[], wall=None, soff=None)
    B = range(block(i) * AISLE, block(i) * AISLE + AISLE + 1); inn = [c for c in B if roof and owner(c - 180 + (.5 if c < B[-1] else -.5)) == n]
    def cap(tier): return lambda om, ob: min(min(roof.under(c, fen(c) + SH[tier](c) + ob) for c in inn) - CLEAR, 99)
    def fit(tier): return min(roof.rb(c) - fen(c) - SH[tier](c) for c in inn) - .9
    S["low"].append(T(.12, 1.8, .12))
    L, o, z = rows(1.8, .45, 8, .8, .17, s); S["low"] += L
    if n == "legends":
        S["low"].append(T(o, o + 1.8 - LEAD, z + .05)); o += 1.8 - LEAD; m = min(18, int((fit("") - o - LEAD) / .8))
        L, o, z = rows(o, 2.2, m, .8, .34, NAVY if block(i) % 2 else PALE, front="ip_board", par=.75, cap=cap("")); S["low"] += L; S["wall"] = (o, z, "", "ip_wall")
    elif n == "heroes":
        S["low"].append(T(o, o + 2.0, z + .05)); o += 2.0; S["low"].append(T(o, 17.2 - LEAD, 7.4, front=None)); L, o, z = rows(17.2 - LEAD, 9.0, 10, .85, .38, RED, front="ip_board", par=.95, cap=cap("")); S["low"] += L; S["wall"] = (o, z, "", "concrete")
    elif n == "gardiner":
        g = SH["g"]; S["low"].append(T(o, 99, z + .05)); L, o, z = rows(0, 4.3, 14, .8, .25, pick(a, [(104, BTIM), (112, BMAR), (120, BTIM), (128, BGRN), (140, BTIM)]), "g", front="ip_fence", par=.85, cap=cap("g")); S["low"] += L; S["wall"] = (o, z, "g", "ip_slat")
    elif n == "west":
        L, o, z = rows(o, z + .17, 12, .8, .17, s); S["low"] += L; S["low"].append(T(o, o + 1.8 - LEAD, z + .05)); o += 1.8 - LEAD; m = int((fit("") - o - LEAD) / .8)
        L, o, z = rows(o, z + .55, m, .8, .25, BLUE, front="concrete", par=.8, cap=cap("")); S["low"] += L; S["wall"] = (o, z, "", "ip_wall")
    elif n == "pratt":
        S["low"].append(T(o, o + 1.6 - LEAD, z + .05)); o += 1.6 - LEAD; m = int((min(SH["p"](c) for c in inn) + 3.2 - o - LEAD) / .8) - (2 if a < -146 else 0); L, o, z = rows(o, z + .5, m, .8, .3, s, front="ip_board", par=.8); S["low"] += L; S["lwall"] = (o, z)
        top = pick(a, [(-140, NAVY), (-127, RED), (-60, NAVY)]); mid = pick(a, [(-124, GREY), (-116, TAN), (-60, NAVY)])
        if a < -112:
            L, o, z = rows(0.0, 8.1, 14, .8, .33, mid, "p", front="ip_board", par=.8, cap=cap("p")); S["up"] += L
            if len(L) == 14 and z + .4 < cap("p")(o + 1.6, o + 1.6):
                S["up"].append(T(o, o + 1.6 - LEAD, z + .05, tier="p")); o += 1.6 - LEAD; m = int((fit("p") - o - LEAD) / .8); L, o, z = rows(o, z + .65, m, .8, .36, top, "p", par=.8, cap=cap("p")); S["up"] += L
            S["wall"] = (o, z, "p", "ip_wall")
        else: S["up"].append(T(0.0, 4.0, 8.1, tier="p", front="ip_board", par=.8)); S["wall"] = (4.0, 8.1, "p", "ip_wall"); S["office"] = True
    else:
        e = dict(east=20.0, north=26.0, box=27.0, south=15.0)[n]; S["low"].append(T(o, e, z + .05)); S["end"] = (e, z + .05)
        if n == "box": S["low"] = [t for t in S["low"] if t.o1 <= 8.3 or t.o1 == e]
    if n == "gardiner": S["low"] = [t if t.o1 != 99 else T(t.o0, None, t.z) for t in S["low"]]
    if i % AISLE == 0:
        for t in S["low"] + S["up"]: t.seat = None
    return S


SEC = [section(i) for i in range(360)]
for i, S in enumerate(SEC):                                                                # the path in front of the Gardiner Stand runs to its front wall
    for t in S["low"]:
        if t.o1 is None: t.o1 = 0.0; t.r = (lambda t: lambda c, e: fen(c) + (t.o0 if e == 0 else SH["g"](c)))(t)


# ------------------------------------------------------------------------------------------ the bowl
def ring(mat, c, r0, z0, r1, z1, out, uv=None): face(mat, [at(c, r0[0], z0), at(c + 1, r0[1], z0), at(c + 1, r1[1], z1), at(c, r1[0], z1)], out, uv)
def inward(c): return at(c + .5, 0) - at(c + .5, 1)
UP = np.array([0, 0, 1.0]); SEATS = {}; POSTS = []
def solidtop(S, c):
    """The outline at corner c as pieces (r0, z0, r1, z1): treads, then the closed rooms behind the seats' back wall."""
    L = [(t.r(c, 0), t.z, t.r(c, 1), t.z) for t in S["low"]]; n = S["n"]
    if S["wall"] and not S["up"]:
        o, z, tier, _ = S["wall"]; r = fen(c) + SH[tier](c) + o; rb = R[n].rb(c); L.append((r, R[n].top(c, r) - R[n].th, rb, R[n].top(c, rb) - R[n].th))
    if S["up"]: r = S["low"][-1].r(c, 1); L.append((r, soffit(S, c, r), R[n].rb(c), 8.0))
    return L
def soffit(S, c, r):
    """The underside of the Pratt Stand's upper deck: level under its front, then up with the rows."""
    r0 = S["up"][0].r(c, 0); return 7.5 + max(0.0, r - r0 - 3.0) * .38
def cut(LA, LB, base, mat, c, out):
    """Close the side where two outlines differ at corner c."""
    rs = sorted({round(v, 4) for L in (LA, LB) for p in L for v in (p[0], p[2])})
    def h(L, r):
        for r0, z0, r1, z1 in L:
            if r0 - 1e-6 <= r <= r1 + 1e-6: return z0 + (z1 - z0) * (r - r0) / max(1e-9, r1 - r0)
        return None
    for a, b in zip(rs[:-1], rs[1:]):
        if b - a < 1e-3: continue
        m0, m1 = a + 1e-3 * (b - a), b - 1e-3 * (b - a); A = [h(LA, m0), h(LA, m1)]; B = [h(LB, m0), h(LB, m1)]; A = base(a, b) if A[0] is None or A[1] is None else A; B = base(a, b) if B[0] is None or B[1] is None else B
        if max(abs(A[0] - B[0]), abs(A[1] - B[1])) < .02: continue
        face(mat, [at(c, a, A[0]), at(c, b, A[1]), at(c, b, B[1]), at(c, a, B[0])], out if A[0] + A[1] < B[0] + B[1] else -out)


for i, S in enumerate(SEC):
    c = i; f = (fen(c), fen(c + 1)); IN = inward(c)
    # the fence: white boards 1.1 m, both sides and a top
    for e, o in ((0.0, IN), (.12, -IN)): ring("ip_fence", c, (f[0] + e, f[1] + e), 0 if not e else .12, (f[0] + e, f[1] + e), 1.1, o)
    ring("ip_fence", c, f, 1.1, (f[0] + .12, f[1] + .12), 1.1, UP)
    for lay in ("low", "up"):
        pz = 0.12 if lay == "low" else None
        for q, t in enumerate(S[lay]):
            r0, r1 = (t.r(c, 0), t.r(c + 1, 0)), (t.r(c, 1), t.r(c + 1, 1)); u = [math.radians(c) * r0[0] / 4, math.radians(c + 1) * r0[1] / 4]
            ring("concrete", c, r0, t.z, r1, t.z, UP, [(u[0], 0), (u[1], 0), (u[1], (r1[1] - r0[1]) / 4), (u[0], (r1[0] - r0[0]) / 4)])
            z0 = soffit(S, c, r0[0]) if pz is None else pz; gap = i % AISLE == 0 and t.par and (t.z - z0 < 1.3 or t.tier == "g")
            if t.front and t.z - z0 > .01: ring(t.front if not gap else "concrete", c, r0, z0, r0, t.z, IN, None if t.front != "concrete" else [(u[0], z0 / 4), (u[1], z0 / 4), (u[1], t.z / 4), (u[0], t.z / 4)])
            if t.par and not gap:                                                         # a wall at the front of a tier, .12 thick
                ring(t.front if t.front != "concrete" or S["n"] in ("pratt", "box") and lay == "low" else "concrete", c, r0, t.z, r0, t.z + t.par, IN); b = (r0[0] + .12, r0[1] + .12); ring("concrete", c, b, t.z, b, t.z + t.par, -IN); ring("concrete", c, r0, t.z + t.par, b, t.z + t.par, UP)
                for cc in (c, c + 1):
                    j = (i - 1 if cc == c else i + 1) % 360; g2 = j % AISLE == 0 and (t.z - z0 < 1.3 or t.tier == "g") or SEC[j]["n"] != S["n"]
                    if g2: face("concrete", [at(cc, t.r(cc, 0), t.z), at(cc, t.r(cc, 0) + .12, t.z), at(cc, t.r(cc, 0) + .12, t.z + t.par), at(cc, t.r(cc, 0), t.z + t.par)], at(cc + (.5 if cc > c else -.5), 100) - at(c + .5, 100))
            if i % AISLE == 0 and q and t.front is not None and .19 < t.z - z0 < 1.3 and (t.o1 or 0) - (t.o0 or 0) < 3:        # the aisle's half steps
                n = 1 if t.z - z0 < .45 else int((t.z - z0) / .2); h = (t.z - z0) / (n + 1)
                for w in range(n):
                    z1 = t.z - h * (w + 1); g = .3 * (w + 1); s = .12
                    A, B_ = [at(cc, t.r(cc, 0) - g) + (at(oc, t.r(oc, 0) - g) - at(cc, t.r(cc, 0) - g)) * s for cc, oc in ((c, c + 1), (c + 1, c))]; E, D = [at(cc, t.r(cc, 0)) + (at(oc, t.r(oc, 0)) - at(cc, t.r(cc, 0))) * s for cc, oc in ((c, c + 1), (c + 1, c))]
                    H = lambda p, z: np.array([p[0], p[1], z]); face("ip_step", [H(A, z1), H(B_, z1), H(D, z1), H(E, z1)], UP); face("ip_step", [H(A, z0), H(B_, z0), H(B_, z1), H(A, z1)], IN)
                    for p, p2, o in ((A, E, A - B_), (B_, D, B_ - A)): face("ip_step", [H(p, z0), H(p2, z0), H(p2, z1), H(p, z1)], o)
            if i % AISLE == 0 and t.tier == "g" and t.o0 == 0:                             # the flight up to the Gardiner Stand's rows, white handrails each side (photo: GardinerStand)
                n = 13; h = (t.z - z0) / n; A, B_ = (at(c, r0[0]) * .7 + at(c + 1, r0[1]) * .3), (at(c, r0[0]) * .1 + at(c + 1, r0[1]) * .9); H = lambda p, z, g: np.array([p[0], p[1], 0]) + IN * g + [0, 0, z]
                for w in range(n - 1):
                    z1 = t.z - h * (w + 1); g0, g1 = .28 * w, .28 * (w + 1); face("ip_step", [H(A, z1, g0), H(B_, z1, g0), H(B_, z1, g1), H(A, z1, g1)], UP); face("ip_step", [H(A, z1 - h, g1), H(B_, z1 - h, g1), H(B_, z1, g1), H(A, z1, g1)], IN)
                    for p, o in ((A, A - B_), (B_, B_ - A)): face("ip_step", [H(p, z0, g0), H(p, z0, g1), H(p, z1, g1), H(p, z1, g0)], o)
                for p in (A, B_):
                    solid("ip_fence", tube(M(H(p, t.z + .95, 0)), M(H(p, z0 + 1.0, .28 * n)), .03, n=6))
                    for w in (0, 4, 8, 12): solid("ip_fence", tube(M(H(p, t.z - h * w, .28 * w)), M(H(p, t.z - h * w + .95, .28 * w)), .025, n=6))
            pz = t.z
            if t.seat: SEATS.setdefault((block(i), lay, round(t.o0, 2), round(t.z, 3), t.seat, t.tier), []).append((i, t))
    # the seats' back wall up to the roof, and the rooms behind it closed by the roof
    if S["wall"]:
        o, z, tier, m = S["wall"]; r = [fen(x) + SH[tier](x) + o for x in (c, c + 1)]; t = [R[S["n"]].under(x, q) + .02 for x, q in zip((c, c + 1), r)]
        face(m, [at(c, r[0], z), at(c + 1, r[1], z), at(c + 1, r[1], t[1]), at(c, r[0], t[0])], IN)
        if i % 4 == 0 and not S.get("office"): p = at(c, r[0] + .08); bar("steeldark", [p[0], p[1], z], [p[0], p[1], t[0]], .24)      # half in the wall: the back row sits .1 m off it
    if S["up"]:                                                                            # under the Pratt Stand's deck: its underside, and the lower tier's back wall with the rooms' windows
        r0 = [S["up"][0].r(x, 0) for x in (c, c + 1)]; o, z = S["lwall"]; rw = [fen(x) + o for x in (c, c + 1)]; mid = [q + 3.0 for q in r0]; IND = -UP
        face("ip_soffit", [at(c, r0[0], 7.5), at(c + 1, r0[1], 7.5), at(c + 1, mid[1], 7.5), at(c, mid[0], 7.5)], IND)
        if min(w - m for w, m in zip(rw, mid)) > .01: face("ip_soffit", [at(c, mid[0], 7.5), at(c + 1, mid[1], 7.5), at(c + 1, rw[1], soffit(S, c + 1, rw[1])), at(c, rw[0], soffit(S, c, rw[0]))], IND)
        for z0, z1, m in ((z, z + .9, "ip_board"), (z + .9, z + 2.6, "ip_glass"), (z + 2.6, None, "ip_wall")):
            t = [soffit(S, x, q) + .02 if z1 is None else z1 for x, q in zip((c, c + 1), rw)]; face(m, [at(c, rw[0], z0), at(c + 1, rw[1], z0), at(c + 1, rw[1], t[1]), at(c, rw[0], t[0])], IN)
        if i % 4 == 0: p = at(c, rw[0] + .22); bar("concrete", [p[0], p[1], z], [p[0], p[1], soffit(S, c, rw[0])], .4)
    if S.get("end"):                                                                      # low parts between the stands: a paling fence behind the path
        o, z = S["end"]; r = (f[0] + o, f[1] + o); ring("wood", c, r, 0, r, z + 1.9, -IN); r2 = (r[0] - .1, r[1] - .1); ring("wood", c, r2, z, r2, z + 1.9, IN); ring("wood", c, r2, z + 1.9, r, z + 1.9, UP)
    # sides: where the outline changes between this sector and the one before it
    p = SEC[i - 1]; side = at(c - .5, 100) - at(c + .5, 100); cut(solidtop(p, c), solidtop(S, c), lambda a, b: [0.0, 0.0], "brick" if {p["n"], S["n"]} & {"heroes", "gardiner"} and p["n"] != S["n"] else "concrete", c, side)
    if p["up"] or S["up"]:
        def deck(Z):
            L = [(t.r(c, 0), t.z, t.r(c, 1), t.z) for t in Z["up"]]
            if Z["up"]: o, z, tier, _ = Z["wall"]; r = fen(c) + SH[tier](c) + o; L.append((r, R["pratt"].under(c, r), R["pratt"].rb(c), R["pratt"].under(c, R["pratt"].rb(c))))
            return L
        w = S if S["up"] else p; r1 = w["low"][-1].r(c, 1); cut(deck(p), deck(S), lambda a, b: [soffit(w, c, min(a, r1)), soffit(w, c, min(b, r1))], "concrete", c, side)


# ------------------------------------------------------------------------------------------ roofs
def strips(R_, n=1): return [(c, c + 1) for c in range(int(R_.a0) + 180, int(R_.a1) + 180)]
def lid(n, mat, band, ends="white"):
    q = R[n]; th = q.th
    for c, e in strips(q):
        F, F2, B, B2 = at(c, q.rf(c), q.top(c, 0)), at(e, q.rf(e), q.top(e, 0)), at(c, q.rb(c), q.top(c, 999)), at(e, q.rb(e), q.top(e, 999)); D = np.array([0, 0, th]); IN = inward(c)
        u = [math.radians(c) * q.rf(c) / 4, math.radians(e) * q.rf(e) / 4]; dp = np.linalg.norm(F - B) / 4
        if n == "gardiner":                                                                # two slopes to a ridge, hipped at both ends (photo: Gardiner Stand 1)
            def rid(c_): w = min(c_ - 180 - q.a0, q.a1 - (c_ - 180)); return 2.2 * min(1.0, w / 4.0)
            m, m2 = (F + B) / 2 + UP * rid(c), (F2 + B2) / 2 + UP * rid(e); face(mat, [F, F2, m2, m], UP, [(u[0], 0), (u[1], 0), (u[1], dp / 2), (u[0], dp / 2)]); face(mat, [m, m2, B2, B], UP, [(u[0], dp / 2), (u[1], dp / 2), (u[1], dp), (u[0], dp)])
            face("under", [F - D, F2 - D, m2 - D, m - D], -UP); face("under", [m - D, m2 - D, B2 - D, B - D], -UP)
        else:
            if n != "west" or c - 180 >= 178: face(mat, [F, F2, B2, B], UP, [(u[0], 0), (u[1], 0), (u[1], dp), (u[0], dp)])
            face("under", [F - D, F2 - D, B2 - D, B - D], -UP)
            if c % 3 == 0: bar("steeldark", F - D * 1.0 + [0, 0, -.1] + (B - F) * .01, B - D * 1.0 + [0, 0, -.1], .16, .24)
        face(band, [F, F2, F2 - D, F - D], IN); face("white", [B, B2, B2 - D, B - D], -IN)
    for c, s in ((int(q.a0) + 180, -1), (int(q.a1) + 180, 1)):
        F, B = at(c, q.rf(c), q.top(c, 0)), at(c, q.rb(c), q.top(c, 999)); D = np.array([0, 0, th]); face(ends, [F, B, B - D, F - D], at(c + s, 100) - at(c, 100))


lid("legends", "roofgrey", "white"); lid("heroes", "roof", "steeldark"); lid("gardiner", "roof", "red"); lid("pratt", "roof", "white"); lid("west", "roof", "white")
q = R["west"]                                                                             # the seven ramped bays north of the Foster's roof (1994 aerial), dark where one steps down to the next
for b in range(7):
    a0, a1 = 143 + 35 * b / 7, 143 + 35 * (b + 1) / 7
    for w in range(5):
        x0, x1 = a0 + (a1 - a0) * w / 5, a0 + (a1 - a0) * (w + 1) / 5; h0, h1 = .96 - .9 * w / 5, .96 - .9 * (w + 1) / 5
        E = lambda x, s, h: at(x + 180, (np.interp(x + 180, [int(x + 180), int(x + 180) + 1], [q.rf(int(x + 180)), q.rf(int(x + 180) + 1)]) if s == 0 else np.interp(x + 180, [int(x + 180), int(x + 180) + 1], [q.rb(int(x + 180)), q.rb(int(x + 180) + 1)])), 12.0 + h)
        F, F2, B, B2 = E(x0, 0, h0), E(x1, 0, h1), E(x0, 1, h0), E(x1, 1, h1); u = [math.radians(x) * 105 / 4 for x in (x0, x1)]; face("roof", [F, F2, B2, B], UP, [(u[0], 0), (u[1], 0), (u[1], 4.5), (u[0], 4.5)])
        lo = lambda p: np.array([p[0], p[1], 11.9]); face("white", [F, F2, lo(F2), lo(F)], inward(int(x0 + 180))); face("white", [B, B2, lo(B2), lo(B)], -inward(int(x0 + 180)))
    face("steeldark", [E(a1, 0, 0), E(a1, 1, 0), E(a1, 1, .06), E(a1, 0, .06)], at(a1 + 181, 100) - at(a1 + 180, 100))
    face("steeldark", [E(a0, 0, 0), E(a0, 1, 0), E(a0, 1, .96), E(a0, 0, .96)], at(a0 + 179, 100) - at(a0 + 180, 100))


# back walls, columns, masts
def rear(n, parts):
    q = R[n]
    for c, e in strips(q):
        for z0, z1, m in parts:
            r = (q.rb(c), q.rb(e)); t = [q.under(x, y) if z1 is None else z1 + min(0, q.under(x, y) * (z1 < 0)) + (q.under(x, y) if z1 < 0 else 0) * 0 for x, y in zip((c, e), r)]; b = [q.under(x, y) + z0 if z0 < 0 else z0 for x, y in zip((c, e), r)]
            if z1 is not None and z1 < 0: t = [q.under(x, y) + z1 for x, y in zip((c, e), r)]
            face(m, [at(c, r[0], b[0]), at(e, r[1], b[1]), at(e, r[1], t[1]), at(c, r[0], t[0])], -inward(c))
def posts(n, step, mat, w=.3, o=.15, z0=0.0):
    q = R[n]
    for c in range(int(q.a0) + 180 + step // 2, int(q.a1) + 181, step): p = at(c, q.rb(c) + o); bar(mat, [p[0], p[1], z0], [p[0], p[1], q.under(c, q.rb(c))], w)
rear("legends", ((0, 3.6, "glassdark"), (3.6, None, "concrete"))); rear("heroes", ((0, -2.6, "brick"), (-2.6, None, "glassdark"))); rear("gardiner", ((0, None, "timber"),)); rear("pratt", ((0, None, "cladding"),)); rear("west", ((0, None, "brick"),))
posts("legends", 8, "white", .5); posts("pratt", 5, "steel"); posts("gardiner", 4, "ip_iron"); q = R["heroes"]
for c in range(224, 275, 8): p = at(c, q.rb(c) + .1); bar("brick", [p[0], p[1], q.under(c, q.rb(c)) - 2.6], [p[0], p[1], q.under(c, q.rb(c))], .3)
Bp = np.array(G["pratt"]["back"])
for m in G["pratt"]["mastidx"]:
    v = Bp[m, :2] - C; c = math.degrees(math.atan2(v[1], v[0])) + 180
    if 33 <= c <= 90: p = at(c, np.hypot(*v)); z = R["pratt"].top(round(c), 999); bar("steel", [p[0], p[1], z - 1.5], [p[0], p[1], z + 3.2], .35); fr = at(c, np.hypot(*v) - 5.5, z + .1); bar("steel", [p[0], p[1], z + 2.9], fr, .1)
Lf, Lb = (np.array(G["legends"][s]) for s in ("front", "back")); L = R["legends"]; rad = lambda p: (math.degrees(math.atan2(p[1] - C[1], p[0] - C[0])) + 180, np.hypot(*(p[:2] - C)))
for c in range(int(L.a0) + 184, int(L.a1) + 180, 8):                                      # trusses on the roof, front to back
    F, B = at(c, L.rf(c), L.top(c, 0)), at(c, L.rb(c), L.top(c, 999)); F = F + (B - F) * .3; bar("steel", F + [0, 0, .75], B + [0, 0, .75], .22); [bar("steel", F + (B - F) * w + [0, 0, .05], F + (B - F) * w + [0, 0, .75], .15) for w in (.02, .25, .5, .75, .98)]
MAST = dict(zip(range(-84, 22, 7), (8, 10.5, 14, 16, 16, 15, 13, 11, 9.5, 9, 9, 9, 9, 10, 12.5, 15)))   # sixteen, evenly round the roof's back edge, tallest over the two crests (photo: Carlton Legends Stand 2025; seven of them from the aerial)
for m in [dict(a=a, h=h) for a, h in MAST.items()]:
    c, rb = m["a"] + 180, L.rb(m["a"] + 180); c = min(L.a1 + 179.9, max(L.a0 + 180.1, c)); b = at(c, rb, L.top(round(c), 999)); al = at(c + 1, 100) - at(c - 1, 100); al /= np.linalg.norm(al); ou = at(c, 101) - at(c, 100); ap = b + [0, 0, m["h"]]
    for s in (-1, 1): bar("steel", b + al * 2.5 * s, ap, .4); g = b + ou * 7 + al * 4 * s; bar("steel", ap, [g[0], g[1], 0], .12)
    fr = at(c, L.rf(round(c)), L.top(round(c), 0)); [bar("steel", ap, b + (fr - b) * w + [0, 0, .2], .12) for w in (.35, .7)]


# ------------------------------------------------------------------------------------------ the Heroes Stand's two box levels under their awning, the Gardiner Stand's columns, the Pratt Stand's offices, rails
for i, S in enumerate(SEC):
    c = i; f = (fen(c), fen(c + 1)); IN = inward(c)
    if S["n"] == "heroes":
        z = S["low"][9].z; w = 10.2
        for z0, z1, m, o in ((z, 3.3, "ip_board", 0), (3.3, 4.9, "ip_glass", .5), (4.9, 6.0, "ip_board", 0), (6.0, 7.2, "ip_glass", .5), (7.2, 7.75, "ip_board", 0)):
            r = (f[0] + w + o, f[1] + w + o); ring(m, c, r, z0, r, z1, IN)
            if o: ring("ip_board", c, (f[0] + w, f[1] + w), z0, r, z0, UP); ring("ip_board", c, (f[0] + w, f[1] + w), z1, r, z1, -UP)
        for z0, z1 in ((3.3, 4.9), (6.0, 7.2)): p = at(c, f[0] + w + .42); bar("ip_board", [p[0], p[1], z0], [p[0], p[1], z1], .12)
        a0, a1 = (f[0] + 8.7, f[1] + 8.7), (f[0] + 17.15 - LEAD, f[1] + 17.15 - LEAD); ring("ip_awning", c, a0, 7.5, a1, 9.1, UP); ring("ip_awning", c, a0, 7.4, a1, 8.95, -UP); ring("ip_awning", c, a0, 7.4, a0, 7.5, IN)
        if i % 8 == 4: p = at(c, f[0] + 8.95); bar("ip_iron", [p[0], p[1], S["low"][9].z], [p[0], p[1], 7.45], .14)
        if owner(i - 180 - .5) != "heroes" or owner(i - 180 + 1.5) != "heroes":
            cc = c if owner(i - 180 - .5) != "heroes" else c + 1; F = fen(cc); face("ip_awning", [at(cc, F + 8.7, 7.4), at(cc, F + 17.15 - LEAD, 8.95), at(cc, F + 17.15 - LEAD, 9.1), at(cc, F + 8.7, 7.5)], at(cc + (1 if cc > c else -1), 100) - at(cc, 100))
        o, zz = S["wall"][:2]; r = (f[0] + o - .04, f[1] + o - .04); ring("ip_glass", c, r, zz + 1.1, r, zz + 2.3, IN)
    if S["n"] == "gardiner" and i % 4 == 3 and R["gardiner"].a0 + 180 <= c <= R["gardiner"].a1 + 180:
        for o in (.35, 6.75):                                                             # cast-iron columns at the front and half-way back (photo: Gardiner Stand side)
            g = SH["g"](c); t = [x for x in S["low"] if x.tier == "g" and x.o0 <= o < x.o1]
            if t: r = fen(c) + g + (o if o < 1 else t[0].o1 - .12); p = at(c, r); POSTS.append(p[:2]); w = (r - R["gardiner"].rf(c)) / (R["gardiner"].rb(c) - R["gardiner"].rf(c)); top = R["gardiner"].under(c, r) + 2.2 * (1 - abs(1 - 2 * w)); solid("ip_iron", tube(M([p[0], p[1], t[0].z]), M([p[0], p[1], top]), .11, .09, 8)); bar("ip_iron", [p[0], p[1], top - .5], [p[0], p[1], top - .3], .3)
    if S.get("office"):                                                                   # the rooms at the Pratt Stand's low end, over the deck's front (photo I2)
        r = [t + .9 for t in (S["up"][0].r(c, 0), S["up"][0].r(c + 1, 0))]
        for z0, z1, m in ((8.1, 9.3, "ip_board"), (9.3, 11.0, "ip_glass"), (11.0, None, "ip_board")): t = [R["pratt"].under(x, y) + .02 if z1 is None else z1 for x, y in zip((c, c + 1), r)]; face(m, [at(c, r[0], z0), at(c + 1, r[1], z0), at(c + 1, r[1], t[1]), at(c, r[0], t[0])], IN)
        if i % 2 == 0: p = at(c, r[0] - .06); bar("ip_board", [p[0], p[1], 9.3], [p[0], p[1], 11.0], .14)
        if not SEC[i - 1].get("office") or not SEC[(i + 1) % 360].get("office"): cc = c if not SEC[i - 1].get("office") else c + 1; y = S["up"][0].r(cc, 0) + .9; face("ip_board", [at(cc, y, 8.1), at(cc, y + 3.1, 8.1), at(cc, y + 3.1, R["pratt"].under(cc, y)), at(cc, y, R["pratt"].under(cc, y))], at(cc + (1 if cc > c else -1), 100) - at(cc, 100))


# the glass-fronted room beside the Pratt Stand (white below, glass above, flat roof: 1994 aerial and photo I2), the brick stair tower at the north end of the west stand, the annexes behind the Heroes Stand
def house(P, z0, parts, roof):
    P = [np.array(p, float)[:2] for p in P]; m = np.mean(P, 0); z = z0
    for z1, mt in parts:
        for a, b in zip(P, P[1:] + P[:1]): o = (a + b) / 2 - m; face(mt, [[*a, z], [*b, z], [*b, z1], [*a, z1]], [*o, 0])
        z = z1
    face(roof, [[*p, z] for p in P], UP); return P, z
pb = lambda a, r: at(a + 180, r)[:2]; bz = SEC[25]["end"][1]
house([pb(-151, 114.4), pb(-156, 112.5), pb(-158, 99.7), pb(-153, 98.7)], bz, ((bz + 2.6, "ip_board"), (7.5, "ip_glass"), (8.0, "white")), "roof")
house([pb(142.6, 109.6), pb(142.6, 117.2), pb(137.5, 117.4), pb(137.5, 109.2)], 0, ((9.6, "brick"),), "greyroof")
for n, z in (("annexA", 14.2), ("annexB", 8.1), ("annexC", 9.8)):
    b = G["blocks"][n]; Pn, _ = house(b["poly"], 0, ((z, "brick"),), "greyroof"); w = b.get("windows"); m = np.mean(Pn, 0)
    if not w: continue
    for p, q in zip(Pn, Pn[1:] + Pn[:1]):
        e = q - p; ln = np.linalg.norm(e); e /= ln; o = np.array([e[1], -e[0]]); o *= np.sign(o @ ((p + q) / 2 - m))
        if o @ ((p + q) / 2 - C) <= 0: continue
        cnt = int((ln - 1) // w["spacing"]); off = (ln - (cnt - 1) * w["spacing"]) / 2
        for x in range(cnt):
            for zr in w["rows"]:
                if zr < .6: continue
                s = p + e * (off + x * w["spacing"]) + o * .04; h = e * w["w"] / 2; face("glassdark", [[*(s - h), zr], [*(s + h), zr], [*(s + h), zr + w["h"]], [*(s - h), zr + w["h"]]], [*o, 0], [(.06, .2), (.47, .2), (.47, .68), (.06, .68)])


# ------------------------------------------------------------------------------------------ the seats: real ones, 0.5 m apart along each row between two aisles
def tmpl(parts): return np.concatenate([box(np.array([(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2]), [(x1 - x0) / 2, 0, 0], [0, (y1 - y0) / 2, 0], [0, 0, (z1 - z0) / 2]) for x0, x1, y0, y1, z0, z1 in parts]).astype("<f4")
def cull(T, keep): return T[[bool(keep(t)) for t in T]]
bench = tmpl(((-.25, .25, .42, .46, .32, .64), (-.25, .25, .66, .84, .17, .20), (-.02, .02, 0, .84, .20, .24), (-.02, .02, 0, .42, .5, .54)))      # photo I2: a plank, a plank back on steel posts
nrm = np.cross(bench[:, 1] - bench[:, 0], bench[:, 2] - bench[:, 0]); mid_ = bench.mean(1); bench = bench[~((np.abs(nrm[:, 0]) > np.abs(nrm[:, 1:]).max(1)) & (np.abs(np.abs(mid_[:, 0]) - .25) < 1e-3))]
seat = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../assets/grounds/york_park/seat_tmpl.bin"), "rb").read(); open(OUT + "/seat_tmpl.bin", "wb").write(seat)
out = {}
for (b, lay, o0, z, col, tier), L in SEATS.items():
    L.sort(key=lambda t: t[0]); t = L[0][1]; cs = [L[0][0]] + [x[0] + 1 for x in L]; pts = np.array([at(x, t.r(x, 0) + (t.o1 - t.o0) - .02, z) for x in cs]); st = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]; n = int((st[-1] - .1) / .5)
    for x in (np.arange(n) - (n - 1) / 2) * .5 + st[-1] / 2:
        p = np.array([np.interp(x, st, pts[:, q]) for q in range(3)]); u = np.searchsorted(st, x) - 1; e = pts[u + 1] - pts[u]; e /= np.linalg.norm(e); fr = np.array([-e[1], e[0], 0]); fr *= np.sign(fr[:2] @ (C - p[:2]))
        if any(abs((p[:2] + fr[:2] * .3 - v)[0]) < .5 and abs((p[:2] + fr[:2] * .3 - v)[1]) < .5 for v in POSTS): continue
        zz = M(fr); yy = np.array([0, 1.0, 0]); xx = np.cross(yy, zz); out.setdefault(col, []).append(np.c_[xx, yy, zz, M(p)].ravel())
for f in os.listdir(OUT):
    if f.startswith("seats_") or f.startswith("seat_tmpl_"): os.remove(OUT + "/" + f)
for col, L in out.items():
    np.array(L, "<f4").tofile(OUT + "/seats_%s.bin" % col)
    if "bench" in col: bench.tofile(OUT + "/seat_tmpl_%s.bin" % col)
for m, L in Q3.items(): k.add(m, np.array([x[0] for x in L]), np.array([x[1] for x in L]), node="ikonpark_new")
print("seats", sum(map(len, out.values())), {c: len(v) for c, v in out.items()}, "triangles before", before); k.save(OUT + "/ikon_park.glb")
