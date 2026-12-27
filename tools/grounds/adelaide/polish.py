"""Adelaide Oval, polish pass of 26 Dec 2026: from the first model (Q/base/adelaide) to the finished files, always from the start.

    python polish.py BASE_DIR OUT_DIR

The inside of the three stands and their roofs are built again from measures taken off ten photos of 2023 to 2026 (cameras solved together, see
README.md): levels, bands, doorways, aisles, end walls, names, the white cloth shells on their nets of tubes, the two corner screens, the ring of
boards. Kept from the first model: the hill, the old scoreboard, the north seats, the brick outside of the west stand, the hotel, the light towers.
Model metres: x east, y up, z south."""
import json, math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from shapes import *  # noqa: E402,F403
from shapes import wall as band
import scoreboard as SB
import hotel as HO

BASE, OUT = sys.argv[1:3]
BEIGE, CREAM, TREAD, RISER, STEP = (206, 199, 184), (222, 212, 188), (172, 168, 159), (150, 146, 138), (198, 193, 183)
WHITE, TUBE, GREY, DARK, RAIL = (238, 238, 234), (214, 207, 192), (150, 149, 144), (62, 60, 58), (46, 48, 52)
RIB = (176, 168, 150)
EDGE = (180, 180, 177)          # the round white tubes along the roofs' front: under the sun they burnt out at 238
CEIL = (190, 170, 152)
LED, NAVY, BRICK, OCHRE, GLASS, COL = (26, 44, 132), (30, 38, 62), (172, 78, 52), (204, 158, 92), (34, 40, 38), (208, 203, 190)
TEAL, PALE, MAROON, RED = "sage", "slate", "orange", "red"

PIT = np.array(json.load(open(os.path.join(HERE, "pitch.json"))), float)          # the edge of the grass, x, z, clockwise from the north
RING = Line(np.r_[PIT, PIT], step=2.5); LAP = float(np.hypot(*(np.roll(PIT, -1, 0) - PIT).T).sum())


def out_of(p):
    """metres outside the edge of the grass"""
    A, B = PIT, np.roll(PIT, -1, 0); D = B - A; o = np.empty(len(p))
    for i in range(0, len(p), 20000):
        q = p[i:i + 20000, None]; t = np.clip(((q - A) * D).sum(2) / (D * D).sum(1), 0, 1); o[i:i + 20000] = np.linalg.norm(A + t[..., None] * D - q, axis=2).min(1)
    return o


def sector(c):
    a = np.degrees(np.arctan2(c[:, 0], -c[:, 2])) % 360; return np.select([(a > 25) & (a < 130), (a >= 130) & (a < 203), (a >= 203) & (a < 325)], ["E", "S", "W"], "N")


def clear_out(G):
    k = G.k
    for n in ("ao_roof_east", "ao_roof_west", "ao_roof_river", "ao_stands_back"): k.drop(n, "")
    for i in range(8): k.drop("ao_seats_%d" % i, "")

    def go(c):
        d, s, y = out_of(c[:, [0, 2]]), sector(c), c[:, 1]
        return ((s == "E") & ~((d > 47) & (y < 20.8))) | (s == "S") | ((s == "W") & ((d < 28.5) | ((y > 13.95) & (d < 50)))) | ((s == "N") & (d < 3))
    for p in k.find("ao_stands"):
        if p.node == "ao_stands": p.keep &= ~go(p.V.mean(1))
    for n in ("ao_block_river_e_tower", "ao_block_river_w_box", "ao_block_river_w_lift"): k.drop(n, "")


# ------------------------------------------------------------------------------------------------ roofs
LEAN, RISE = 2.7, 2.9          # how far a shell's side arch stands into its bay and over its bottom tube


def bays(G, F, B, rf, rb, crown, bulge, cells, twin, canopies, rail=False, first=None):
    """A row of white shells: F, B the steel nodes at the front and the back; rf, rb how high the front and back edges arch over them; crown how far the
    cloth swells between; canopies: the two half shells past the end nodes ((v, out, up) of the outer edge, how much of it the arch tube has)"""
    F, B = np.asarray(F, float), np.asarray(B, float); n = len(F) - 1

    def lunette(X0, X1, A, side):
        """bottom tube, arch, webs one way and the other, the cloth behind them"""
        v = np.linspace(0, 1, len(A)); C = X0 + (X1 - X0) * v[:, None]; G.add("ao_steel", [pipe(A - UP * .1, .14, 8), pipe(C[[0, -1]], .19, 8)], TUBE); m = len(A)
        G.add("ao_steel", [tube(C[i], A[i + 1] - UP * .1, .075, n=6) for i in range(0, m - 1, 2)] + [tube(A[i + 1] - UP * .1, C[i + 2], .075, n=6) for i in range(0, m - 2, 2)], TUBE)
        lo = C + UP * .3 - side * .1; hi = A + UP * .1; mid = (lo + hi) / 2 + UP * .12; G.add("ao_membrane", grid(np.stack([lo, mid, hi])), (232, 229, 220), plain=True)
    for k in range(n):
        T = F[k + 1] - F[k]; T = T * [1, 0, 1]; T /= np.linalg.norm(T); o = B[k] + B[k + 1] - F[k] - F[k + 1]; o = o * [1, 0, 1]; o /= np.linalg.norm(o)
        g = .5; F0, F1, B0, B1 = F[k] + T * g, F[k + 1] - T * g, B[k] + T * g, B[k + 1] - T * g

        def f(u, v, F0=F0, F1=F1, B0=B0, B1=B1, k=k, T=T, o=o):
            u, v = np.broadcast_arrays(np.asarray(u, float), np.asarray(v, float)); u, v = u[..., None], v[..., None]; au, av = arc(u), arc(v)
            return (1 - v) * ((1 - u) * F0 + u * F1) + v * ((1 - u) * B0 + u * B1) + UP * ((1 - v) * rf[k] * au + v * rb[k] * au + RISE * av + crown[k] * au * av) + o * bulge[k] * au * v + T * LEAN * av * (1 - 2 * u)
        S = Shell(G, f, steel=TUBE, under=(236, 233, 224)); nu, nv = cells[k]; S.fabric(nu * 3, nv * 2 + 2, puff=.1, ribs=nu) if twin else S.sheet(nu * 3, nv * 2 + 2); S.net(nu, nv, r=.155, col=RIB)
        t = np.linspace(0, 1, 25); P = f(t, 0 * t); front = -o
        if twin:
            a, b = P - UP * .28 + front * .1, P - UP * .5 + front * 1.0; G.add("ao_steel", [pipe(a, .17, 8), pipe(b, .17, 8)], TUBE); q = np.linspace(0, 1, int(np.linalg.norm(F1 - F0) / 1.15)); a, b = f(q, 0 * q) - UP * .28 + front * .1, f(q, 0 * q) - UP * .5 + front * 1.0
            G.add("ao_steel", [beam(x, y, .07) for x, y in zip(a, b)], TUBE)
        else: G.add("ao_steel", pipe(P - UP * .3 + front * .35, .27, 10), EDGE)
        e = 1.1 if twin else .7; lo, hi = P + front * e + UP * (-.12 if twin else .02), P + front * (e - .1) + UP * .6
        G.add("ao_membrane", [grid(np.stack([lo, hi])), grid(np.stack([hi, P + UP * .2])), grid(np.stack([lo, P - UP * .12]))], CLOTH, plain=True)
        G.add("ao_steel", pipe(f(t, 0 * t + 1) - UP * .3, .17, 8), TUBE)
        # the row of lamps under the front edge
        for q in np.linspace(.12, .88, 12):
            c = f(q, .035) - UP * 1.0; G.add("ao_steel", [box(c, T * .36, UP * .5, o * .08), beam(c + UP * .45, f(q, .035) - UP * .3, .07)], (120, 128, 130)); r = np.cross(UP, front) * .33
            G.add("ao_lamp", [quad(c + front * .1 + UP * h - r, c + front * .1 + UP * h + r, c + front * .12 + UP * (h + .27) + r, c + front * .12 + UP * (h + .27) - r) for h in (-.47, -.14, .19)], (232, 236, 236), plain=True)
        v = np.linspace(0, 1, 19); lunette(F0, B0, f(0 * v, v), -T); lunette(F1, B1, f(0 * v + 1, v), T)
        if rail:       # the hand rail over the crown of the cloth
            u = np.linspace(.085, .955, 27); q = f(u, 0 * u + .36); G.add("ao_steel", [pipe(q + UP * 1.15, .035, 5), pipe(q + UP * .7, .03, 5)] + [beam(p - UP * .05, p + UP * 1.15, .05) for p in q[::2]], (196, 198, 198))
            i, j = q + front * .1, q - front * .65; G.add("ao_steel", [grid(np.stack([i - UP * .12, i + UP * .2])), grid(np.stack([i + UP * .2, j + UP * .2])), grid(np.stack([j + UP * .2, j - UP * .12]))], (224, 226, 224))
            # the short stair from the gutter up to it at the shell's south end
            a = F[k] + (B[k] - F[k]) * .36 + UP * .45 + T * .35; b = q[0] + UP * .2; w = front * .7; m = 9
            G.add("ao_steel", [beam(a - w * z, b - w * z, .05, .2) for z in (0, 1)] + [box(a + (b - a) * (x + .5) / m - w * .5, w * .5, UP * .02, T * .12) for x in range(m)] + [tube(a - w * z + UP * h, b - w * z + UP * h, .03, n=5) for z in (0, 1) for h in (.45, .8, 1.15)] + [beam(a + (b - a) * x - w * z, a + (b - a) * x - w * z + UP * 1.15, .045) for z in (0, 1) for x in (0, .5, 1)], (206, 208, 206))
    for k, side in ((0, -1), (n, 1)):
        T = F[1] - F[0] if k == 0 else F[n] - F[n - 1]; T = T * [1, 0, 1]; T = T / np.linalg.norm(T) * side; X0, X1 = F[k] + T * .5, B[k] + T * .5; tab, part = first if first and k == 0 else canopies
        v = np.linspace(0, 1, 19); C = X0 + (X1 - X0) * v[:, None]; q = lambda c: np.interp(v, tab[0], tab[c])[:, None]; out, up = q(1), q(2); sm = lambda a: np.concatenate([a[:1], (a[:-2] + 2 * a[1:-1] + a[2:]) / 4, a[-1:]]); out, up = sm(out), sm(up)
        O = C + T * out + UP * up; A = C + T * out * part + UP * up * (.94 if part < 1 else 1); lunette(X0, X1, A, T); G.add("ao_steel", pipe(O, .2, 8), EDGE if not twin else TUBE)
        if part < 1:
            m = (A + O) / 2 + UP * .15; q = grid(np.stack([A, m, O])); G.skin(q, q - UP, (232, 229, 220)); q = grid(np.stack([A + UP * .14, m + UP * .16, O + UP * .14])); G.skin(q, q + UP, CLOTH); G.add("ao_steel", [tube(A[i] - UP * .12, O[i] - UP * .12, .06, n=5) for i in range(2, 19, 2)] + [tube(A[-1], O[-1], .12, n=6)], TUBE)
    for k in range(n + 1):
        T = F[min(k + 1, n)] - F[max(k - 1, 0)]; T = T * [1, 0, 1]; T /= np.linalg.norm(T); a, b = F[k] + UP * .35, B[k] + UP * .35; w = T * .46
        G.add("ao_paint", [quad(a - w, a + w, b + w, b - w), quad(a - w - UP * .3, a + w - UP * .3, b + w - UP * .3, b - w - UP * .3), quad(a - w - UP * .3, a - w, a + w, a + w - UP * .3)], (196, 194, 186), plain=True)
        G.add("ao_steel", [beam(a + (b - a) * q - w - UP * .32, a + (b - a) * q + w - UP * .32, .16, .12) for q in np.linspace(.03, .97, 13)], TUBE)


def tree(G, cap, F, B, T, foot, vs=.63, ve=.955, sides=(-1, 1), canopy=None, dark=(96, 92, 86), pipe_=True, nv=.985, low=.15):
    """a dark column with its white branches: two thick ones out to the side arches, two up to the back of the bottom tubes, the drain between"""
    cap, T, F, B = (np.asarray(x, float) for x in (cap, T, F, B)); o = np.cross(T, UP); G.add("ao_paint", plate([(-.55, -.55), (.55, -.55), (.55, .55), (-.55, .55)], [cap[0], foot, cap[2]], T, o, UP * (cap[1] - foot)), dark, plain=True)
    G.add("ao_paint", box(cap + UP * .2, T * .72, UP * .24, o * .72), (212, 210, 202), plain=True); top = cap + UP * .4
    for s in (-1, 1):
        if s in sides: p = F + (B - F) * vs + T * s * (.5 + LEAN * arc(vs)) + UP * (RISE * arc(vs) - .25)
        else: p = canopy
        G.add("ao_steel", tube(top + T * s * .32, p, .24, .19, 10), (222, 218, 206)); p = F + (B - F) * ve + T * s * .5 - UP * low; G.add("ao_steel", tube(top + T * s * .2, p, .17, .15, 8), (222, 218, 206))
    p = F + (B - F) * nv; h = max(.5, (RISE * arc(nv) + .75) / 2); G.add("ao_paint", box(p + UP * (h - .65 if nv < .97 else -.1), T * .4, UP * h, (B - F) / np.linalg.norm(B - F) * .3), TUBE, plain=True)
    if pipe_: G.add("ao_steel", tube(top, p - UP * .4, .1, n=6), (92, 74, 62))


# ------------------------------------------------------------------------------------------------ west
WF = [(-39.9, 25.1, 88.8), (-61.1, 24.9, 65.9), (-75.5, 25.1, 37.9), (-84.6, 25, -4.2), (-81.7, 24.7, -35.4), (-71.8, 24.7, -65.0)]
WB = [(-58.5, 23.8, 110.3), (-83.8, 23.6, 82.5), (-101, 23.7, 48.4), (-112.8, 23.9, -3), (-110.2, 23.5, -41.2), (-97.6, 23.4, -78.4)]
FC0 = Line([(-43.734, 89.899), (-76.158, 40.124)]); FS0 = Line([(-86.596, -5.908), (-73.796, -64.044)])          # corner to corner
FC = Bow(*FC0.P, lambda t: -.35 + .1 * t + 13.8 * t * (1 - t)); FS = Bow(*FS0.P, lambda t: -.6 + .75 * t + 12.4 * t * (1 - t)); FB = Line([(-76.158, 40.124), (-86.596, -5.908)])


def mouth(G, L, t, s, w=3.05, wf=4.66, r=3, r1=5, db=8.35):
    """a doorway of the upper tier: its floor level with the walk, side walls that open out to the front, the panel with the sign between two white channels"""
    yf, y1, y2 = t.y(r), 13.3, 14.36; df = t.d(r1) - .05; gc = (158, 158, 154)
    for k in (-1, 1):
        a, b = L.at(s + k * w / 2, db, 0), L.at(s + k * wf / 2, df, 0); U = b - a; W = np.cross(U, UP); W /= np.linalg.norm(W); W = W * .2 * (1 if W @ L.tan(s) * k > 0 else -1); yt = 12.8
        G.add("ao_paint", plate([(0, yf), (1, yf), (1, yt), (0, y2 + .12)], a, U, UP, W), gc, plain=True); G.add("ao_paint", box(b + W * .5 + U / np.linalg.norm(U) * .02 + UP * (yf + yt) / 2, W * .52, UP * (yt - yf) / 2, U / np.linalg.norm(U) * .02), (206, 202, 190), plain=True)
        p, q = a + W * .5 + UP * (y2 + .2), b + W * .5 + UP * (yt + .08); G.add("ao_steel", [beam(p + UP * .1, q + UP * .1, .09, .06)] + [beam(p + (q - p) * f - UP * .1, p + (q - p) * f + UP * .1, .07) for f in (.08, .36, .64, .94)], RAIL)
        u = U / np.linalg.norm(U); m = b - u * .7 - W * .12 + UP * 12.42; G.add("ao_paint", box(m, u * .3, UP * .27, W * .12), (26, 26, 30), plain=True); G.add("ao_paint", box(m + UP * .1 - W * .13, u * .13, UP * .06, W * .02), (214, 214, 210), plain=True)       # the black board of its aisle
        a = L.at(s + k * w / 2, db, 0); U = L.at(s + k * w / 2, db + 1, 0) - a; G.add("ao_paint", quad(a + UP * yf, a + U * 4 + UP * yf, a + U * 4 + UP * y1, a + UP * y1), (74, 71, 68), plain=True)
    a, b = L.at(s - w / 2, db, 0), L.at(s + w / 2, db, 0); U = b - a; N = L.nrm(s); G.add("ao_paint", plate([(0, y1), (1, y1), (1, y2 + .12), (0, y2 + .12)], a, U, UP, N * .2), gc, plain=True)
    c = (a + b) / 2; T = U / np.linalg.norm(U); G.add("ao_paint", [box(c - N * .1 + UP * h, T * w / 2, UP * .06, N * .1) for h in (y1 + .06, y2 - .06)], (226, 226, 222), plain=True)
    # the insurer's sign as it hangs there: white on blue
    G.add("ao_paint", plate([(-1.37, y1 + .14), (1.37, y1 + .14), (1.37, y2 - .14), (-1.37, y2 - .14)], c - N * .04, T, UP, N * .03), (32, 62, 150), plain=True)
    for tx, x0, x1, y, h in (("NRMA", -.8, -.05, y1 + .42, .19), ("INSURANCE", -.66, -.18, y1 + .24, .07), ("A Help", .1, .62, y1 + .5, .15), ("Company", .1, .82, y1 + .28, .15)): letters(G, L, tx, s + x0, s + x1, y, h, db - .045, col=(240, 242, 244), th=.015)
    G.add("ao_paint", box(c - N * .05 + UP * (y1 + .47), T * .008, UP * .24, N * .008), (240, 242, 244), plain=True)
    G.add("ao_paint", L.strip((s - wf / 2, s - w / 2), (s + wf / 2, s + w / 2), df, yf, db, yf), (150, 146, 138)); G.add("ao_paint", L.strip(s - w / 2, s + w / 2, db, yf, db + 4, yf), (150, 146, 138)); G.add("ao_paint", L.strip(s - w / 2, s + w / 2, db + .15, y1, db + 4, y1), (74, 71, 68))
    G.add("ao_steel", [beam(p + UP * h, q + UP * h, .05) for p, q in ((L.at(s - w / 2, db, y2 + .12), L.at(s + w / 2, db, y2 + .12)),) for h in (.12, .24)] + [beam(L.at(x, db, y2 + .1), L.at(x, db, y2 + .4), .05) for x in np.linspace(s - w / 2 + .1, s + w / 2 - .1, 5)], RAIL)


def ribbed(G, a, b, ya, yb, out, col=(158, 160, 158), back=(204, 208, 212), rib=(222, 222, 216), every=.8, rail=True):
    """a screen of upright panels from a to b (plan places with y 0): ya, yb the (foot, top) at each end; its ribs on the side away from out"""
    a, b, out = (np.asarray(v, float) for v in (a, b, out)); U = b - a; n = max(2, int(round(np.linalg.norm(U) / every))); f = lambda t, k: ya[k] + (yb[k] - ya[k]) * t; o = out / np.linalg.norm(out)
    G.add("ao_paint", quad(a + UP * ya[0], b + UP * yb[0], b + UP * yb[1], a + UP * ya[1]), col, plain=True); G.add("ao_paint", quad(*(p + o * .06 for p in (a + UP * ya[0], b + UP * yb[0], b + UP * yb[1], a + UP * ya[1]))), back, plain=True)
    G.add("ao_steel", [beam(a + U * t + UP * f(t, 0) - o * .06, a + U * t + UP * f(t, 1) - o * .06, .1, .1) for t in np.linspace(0, 1, n + 1)] + [beam(a + UP * (ya[1] + .03), b + UP * (yb[1] + .03), .14, .08)] + ([beam(a + UP * (ya[1] - .5) - o * .06, b + UP * (yb[1] - .5) - o * .06, .05)] if rail else []), rib, plain=True)


def sleeves(G, t, col=(44, 46, 50), blue=(66, 146, 212)):
    """the hand rails beside the aisles, a hoop at every row; on the half of the stand nearer the pavilion the posts of the lower rows wear blue sleeves"""
    B, K = [], []
    for a in t.aisles:
        f = lambda i, k: a["s0"] + (a["s1"] - a["s0"]) * i / (t.n - 1) + k * (a["w"] / 2 + .02); r0, r1 = a["a"] + (a["a"] > 0), min(a.get("b", t.n), t.n) - 1
        for k in a["side"]:
            for i in range(r0, r1):
                if any(c[0] < f(i, 0) < c[1] for c in t.clear(i) if len(c) < 3): continue
                p, q = t.L.at(f(i, k), t.d(i) + .1, t.y(i)), t.L.at(f(i, k), t.d(i) + .1 + t.tr * .5, t.y(i)); K += [beam(p, p + UP * .95, .04), beam(p + UP * .95, q + UP * .95, .04), beam(q, q + UP * .95, .04)]
                if k in a["blue"] and i < 19: B.append(beam(p + UP * .02, p + UP * .66, .075))
    if K: G.add("ao_steel", np.concatenate(K), col)
    if B: G.add("ao_steel", np.concatenate(B), blue, plain=True)


def west_upper(G, L, name, aisles, doors, steps, ends, mid, lett, joint, cols):
    n, tr, ri, P, W3 = 31, .825, .418, 21, (3, 5); D0, D1 = .35, .35 + n * tr          # P: the row of the landing before the pit; W3: the rows the walk before the doorways takes
    DW = D0 + (P + 1) * tr; out = [lambda d, e=(e[0], float(np.interp(DW, (D0, 17.7, 26.2), e)), e[2]): float(np.interp(d, (D0, DW, 26.2), e)) for e in ends]; lo, hi = (lambda d: out[0](d) + .4), (lambda d: out[1](d) - .4)
    pit = lambda i: 1.4 + max(0, i - P) * .147; pv = 1 if joint == 1 else -1; C3 = 3; side, dm = [q for q in doors if abs(q[0] - mid) > 5], [q for q in doors if abs(q[0] - mid) < 5][0]
    at = lambda q, i: q[0] + (q[1] - q[0]) * i / (n - 1); near = lambda s: sorted(aisles, key=lambda q: abs(q[0] - s))[:2]; half = lambda i, r1: 1.725 + max(0, 8.35 - t.d(i)) / (8.4 - t.d(r1)) * .8       # the cheek's outer face from the doorway's middle
    def notch(i):
        o = [(mid - pit(i), mid + pit(i))] if i >= P else []
        for s, _, _ in side:
            A_, B_ = sorted(near(s))
            if i == C3: o.append((s - 3.7, s + 3.7, 1))
            if i in (4, 5): o.append((at(A_, 5) - .92, at(B_, 5) + .92))
            if 6 <= i < 10: o.append((s - half(i, 6), s + half(i, 6)))
        s, a, b = dm
        if i == C3: o.append((s - 1.1, s + 1.7, 1))
        if i == 4: o.append((a, b))
        if 5 <= i < 10: o.append((s - half(i, 5), s + half(i, 5)))
        if i in (10, 11): o.append((s - 2.75, s + 2.75, 1))
        return o
    up = lambda q: (q[0] - mid) * pv > 0         # the half of the stand nearer the pavilion has blue sleeves on its hand rails
    A = [dict(s0=a, s1=b, w=1.25, a=5, side=(-1, 1), blue=(-1, 1) if up((a,)) else ()) for a, b in aisles] + [dict(s0=s, s1=s, w=1.1, a=0, b=4, side=(-1, 1), blue=(-1, 1) if up((s,)) and abs(s - mid) > 2 else (pv,) if abs(s - mid) < 2 else ()) for s in steps] + [dict(s0=mid + (.93 if joint == 1 else 0), s1=mid - (.4 if joint == 1 else 0), w=1.25, a=11, b=P + 1, side=(-1, 1), blue=(pv,))]
    for k in (-1, 1): A.append(dict(s0=mid + k * (2.02 - P * .147), s1=mid + k * (2.02 + (n - 1 - P) * .147), w=1.15, a=P, side=(k,), blue=())); A.append(dict(s0=dm[0] + k * 4.32, s1=dm[0] - k * 2.28, w=1.05, a=5, b=12, side=(k,), blue=(k,) if k == pv else ()))
    t = Tier(G, L, D0, 9.5, n, tr, ri, lo, hi, TEAL, A, [], clear=notch, tread=TREAD, rise=RISER, step=STEP, pitch=.5); t.floors().sit(); sleeves(G, t)
    # the doorways' landings (chappell_2026, edwinsmith_2026): beside the two outer ones an aisle ends on a platform behind bars, and steps go down from it along the wall to the way in;
    # beside the middle one a platform runs out to both sides under the short stairs that pass its walls
    yw, yp, d4, T_ = t.y(3), t.y(5), t.d(4), (lambda x, y: (min(x, y), max(x, y))); paint = lambda V, c: G.add("ao_paint", V, c); face = lambda x, y, d, u, v: L.strip(*T_(x, y), d, u, d, v); flat_ = lambda x, y, d, e, h: L.strip(*T_(x, y), d, h, e, h); cut = lambda s, d, e, u, v: quad(*(L.at(s, q, h) for q, h in ((d, u), (e, u), (e, v), (d, v))))
    def bars(x, y, d, h0, h1, H, posts=(), end=True):         # upright bars under a rail that may fall from x to y
        m = max(2, int(abs(y - x) / .13)); S = np.linspace(x, y, m + 1); B = h0 + (h1 - h0) * np.linspace(0, 1, m + 1); P_ = L.at(S, d, 0)
        G.add("ao_steel", [beam(P_[i] + UP * (B[i] + .1), P_[i] + UP * (B[i] + H), .022) for i in range(1, m)] + [beam(P_[0] + UP * (h0 + v), P_[-1] + UP * (h1 + v), w_) for v, w_ in ((H, .05), (.1, .03))] + [beam(L.at(q, d, h0 + (h1 - h0) * (q - x) / (y - x) - .02), L.at(q, d, h0 + (h1 - h0) * (q - x) / (y - x) + H), .055) for q in ([x, y] if end else []) + list(posts)], RAIL)
    def flight(g, f, k, m, d5):       # steps along the rows from g down to f, m of them, d4 to d5 deep, the last riser at f
        h = (yp - yw) / m; w_ = abs(g - f) / (m - 1)
        for j in range(m):
            x = g - k * j * w_; paint([cut(x, d4, d5, yp - h * (j + 1), yp - h * j)], RISER)
            if j < m - 1: paint([flat_(x, x - k * w_, d4, d5, yp - h * (j + 1))], STEP); paint([face(x, x - k * w_, d4, yw - .02, yp - h * (j + 1))], RISER)
    for s, _, _ in side:
        d6, y6 = t.d(6), t.y(6); foot = {}
        for k, q in zip((-1, 1), sorted(near(s))):
            c = at(q, 5); g, o = c - k * .64, c + k * .92; f = foot[k] = s + k * 3.2; e = s + k * 2.5
            paint([flat_(g, o, d4, d6, yp)], TREAD); paint([face(g, o, d4, yw - .02, yp), cut(o, d4, t.d(5), t.y(4), yp), face(e, g, d6, yw, y6), face(g, o, d6, yp, y6)], RISER)
            paint([flat_(c - .625, c + .625, t.d(5) + tr / 2, d6, yp + ri / 2)], STEP); paint([face(c - .625, c + .625, t.d(5) + tr / 2, yp, yp + ri / 2)] + [cut(c + v * .625, t.d(5) + tr / 2, d6, yp, yp + ri / 2) for v in (-1, 1)], RISER)
            flight(g, f, k, 5, d6); bars(g, o, d4 + .05, yp, yp, 1.02, (c,)); bars(g, f, d4 + .05, yp, yw, .95, ((g + f) / 2,)); G.add("ao_steel", box(L.at(g, d4 + .2, yp + .68), L.tan(g) * .035, UP * .68, L.nrm(g) * .2), RAIL)
            pp = np.arange(abs(g - e) - .08, .1, -.64); bars(e + k * .1, g, d6 + .05, y6, y6, 1.05, [e + k * v for v in pp], False); G.add("ao_steel", [box(L.at(e + k * v, d6 - .03, y6 - .12), L.tan(g) * .11, UP * .11, L.nrm(g) * .04) for v in pp], RAIL)
        paint([flat_(foot[-1], foot[1], d4, d6, yw)], TREAD); mouth(G, L, t, s, r1=6)
    s, a, b = dm; d5 = t.d(5)
    for k, e in ((-1, a), (1, b)):
        one = joint == 1 and k < 0; g = s + k * (2.42 if one else 1.15); paint([flat_(g, e, d4, d5, yp)], TREAD); paint([face(g, e, d4, yw - .02, yp), cut(e, d4, d5, t.y(4), yp)], RISER); handrail(G, L.at(np.linspace(g, e, 12), d4 + .05, yp), .95, RAIL, 1.2)
        if one: paint([cut(g, d4, d5, yw - .02, yp)], RISER); paint([flat_(g, s - .56, d4, d5, yw)], TREAD); handrail(G, [L.at(g, d, yp) for d in (d4 + .05, d5)], .95, RAIL, .8)       # the Chappell Stand's southern side has no steps down: over the doorway to the others
        else: flight(g, s + k * .56, k, 4, d5); G.add("ao_steel", [beam(L.at(g, d4 + .05, yp + .95), L.at(s + k * .56, d4 + .05, yw + .95), .05), beam(L.at(s + k * .56, d4 + .05, yw), L.at(s + k * .56, d4 + .05, yw + .95), .05)], RAIL)
        bars(mid + k * .78, s + k * 2.95, t.d(12) + .04, t.y(12), t.y(12), .95)
    paint([flat_(s - .56, s + .56, d4, d5, yw)], TREAD); mouth(G, L, t, s, r1=5)
    for k in (-1, 1): t.cheek(k, 0, P + 1, up=.95, down=1.0, th=.35, col=BEIGE, foot=9.25); t.cheek(k, P + 1, n, up=.1, down=1.0, th=.35, col=BEIGE)
    # the pit of the tree column: a low screen before it, ribbed screens up both sides beside the last flights, the hand rails of the landing
    yp, dp, dn, yb = t.y(P), t.d(P) + 1.0, t.d(n), t.y(n - 1); T0 = L.tan(mid); G.add("ao_paint", L.strip(mid - 2.4, mid + 2.4, t.d(P) + tr - .02, yp, dp, yp), TREAD)
    ribbed(G, L.at(mid - 1.4, dp, 0), L.at(mid + 1.4, dp, 0), (yp - .05, yp + 1.4), (yp - .05, yp + 1.4), L.nrm(mid), every=.75); G.add("ao_paint", L.strip(mid - 1.4, mid + 1.4, dp + .06, yp - 1.6, dp + .06, yp + .1), RISER)
    G.add("ao_paint", box(L.at(mid, dp - .05, yp + 1.12), T0 * .2, UP * .24, L.nrm(mid) * .03), (70, 74, 72), plain=True)
    for k in (-1, 1):
        a, b = L.at(mid + k * 1.4, dp, 0), L.at(mid + k * pit(n), dn, 0); ribbed(G, a, b, (yp - .4, yp + 1.4), (yb - .4, 23.55), -T0 * k); G.add("ao_paint", quad(a + UP * (yp - 1.6), b + UP * (yb - 1.6), b + UP * (yb + .1), a + UP * (yp + .1)), RISER, plain=True)
        x, y = mid + k * 1.3, mid + k * 2.45; q = t.d(P) + .1; G.add("ao_steel", [beam(L.at(x, q, yp + 1.05), L.at(y, q, yp + 1.05), .06)] + [beam(L.at(v, q, yp), L.at(v, q, yp + 1.05), .06) for v in (x, y)] + [beam(L.at(x, q, yp + 1.05), L.at(mid + k * .8, q - .9, yp + .62), .05)], RAIL)
    # ribbed screens over the end walls beside the last rows
    for k, f in ((-1, lo), (1, hi)):
        i = P + 1; O = lambda i: L.at(f(t.d(i)) + k * .4, t.d(i), 0); ribbed(G, O(i), O(n), (t.y(i) - .1, t.y(i) + 1.15), (yb + .1, 24.15), -L.tan(f(dn)) * k * (1 if (L.at(1, 0) - L.at(0, 0)) @ L.tan(1.) > 0 else -1), rail=False)
    # the band: lit boards at both ends, the name between
    band(G, L, 0, L.L, 0, 9.25, 10.5, .35, BEIGE); a0, a1, b0, b1 = lett["led"]
    for a, b in ((a0, a1), (b0, b1)): band(G, L, a, b, -.12, 9.4, 10.45, .12, LED, "ao_led")
    letters(G, L, name, lett["s"][0], lett["s"][1], 9.5, .8, 0)
    # ceiling, lamps, back wall inside and the white screen of panels outside
    G.add("ao_paint", L.strip(-.5 if joint == 1 else 0, L.L, .35, 9.25, 9.8, 9.25), (196, 192, 182))
    for s in ((1.5, 4.53, 7.62, 10.73, 16.93, 20.07, 23.2, 29.44, 32.59, 35.74, 42.02, 45.15, 48.31, 52.99) if joint == 1 else (6.24, 10.91, 14.03, 17.2, 23.41, 26.56, 29.7, 35.95, 39.13, 42.28, 48.41, 51.56, 54.72, 57.78)): G.add("ao_steel", tube(L.at(s, .9, 9.25), L.at(s, .9, 8.93), .09, .19, 8), (232, 232, 228))
    d = dn + .05
    for a, b in ((lo(d), mid - pit(n) - .05), (mid + pit(n) + .05, hi(d))):
        S = np.linspace(a, b, 13); m = (S - a) / (b - a); top = 24.05 + .2 * arc(m)
        for i in range(12):
            O = L.at(S[i], d, 0); U = L.at(S[i + 1], d, 0) - O; G.add("ao_paint", plate([(0, yb - 1.6), (.985, yb - 1.6), (.985, top[i + 1]), (0, top[i])], O, U, UP, L.nrm(S[i]) * .25), (180, 181, 172), plain=True)
        q = np.linspace(a, b, int((b - a) / 1.2) + 1); tq = 24.2 + .2 * arc((q - a) / (b - a)); yo = yb - .75; O = L.at(q, d + .36, 0); W = L.nrm(q)
        for i in range(len(q) - 1):
            U = O[i + 1] - O[i]; G.add("ao_paint", plate([(0, yo), (1, yo), (1, tq[i + 1]), (0, tq[i])], O[i], U, UP, W[i] * .06), (236, 238, 238), plain=True); G.add("ao_paint", box(O[i] + UP * (yo + tq[i]) / 2 + W[i] * .09, U * .035, UP * (tq[i] - yo) / 2, W[i] * .05), (246, 247, 247), plain=True)
        G.add("ao_paint", [box(o - w * .12 + UP * (yo - .42), np.cross(w, UP) * .05, UP * .42, w * .17) for o, w in zip(O, W)], (206, 208, 206), plain=True); G.add("ao_steel", pipe(O + UP * (yo - .86), .13, 8), (222, 222, 216)); G.add("ao_paint", L.strip(a, b, d + .02, yb - 1.7, d + .02, yo + .1), (52, 54, 56), plain=True)
        for s0, s1 in aisles:
            s = s1 + (s1 - s0) * .04
            if a < s < b:
                O = L.at(s, d - .06, 23.35); U = L.at(s + 1, d - .06, 23.35) - O          # two boards, one over the other
                for e in (-.27, .27): G.add("ao_paint", box(O + UP * e, U * .5, UP * .245, L.nrm(s) * .05), (70, 74, 72), plain=True)
    # beams under the rows, props from the brick wall's top, the way behind the doorways
    V_ = []
    for s in np.linspace(1.5, L.L - 1.5, 9):
        if abs(s - mid) < 2.2: continue
        a, b = L.at(s, 3.2, t.y(3) - 1.15), L.at(s, d, yb - .9); G.add("ao_paint", beam(a, b, .5, .95), (216, 212, 202), plain=True)
        G.add("ao_steel", tube(L.at(s, 15.5, 11.0), a + (b - a) * .86 - UP * .4, .16, n=8), WHITE); V_.append((s, a + (b - a) * .74 - UP * .55, a + (b - a) * .3 - UP * .5))
    for (s, p, q), (z, u, v) in zip(V_[:-1], V_[1:]):
        if s < mid < z: continue
        G.add("ao_steel", [tube(p, u, .11, n=7)], (214, 214, 208)); G.add("ao_steel", [beam(p, v, .035)], (120, 120, 116))
    G.add("ao_paint", [L.strip(-1.0, L.L + 1.0, 7.5, yw - .32, 7.5, yw)], (150, 146, 138))
    # two thin stays from the corner columns to the end walls
    for f, k, c in ((lo, -1, cols[0]), (hi, 1, cols[1])):
        if (joint, k) in ((1, 1), (4, -1)): continue          # those beside the pavilion are in gaps()
        for d, y, h in ((18.8, 19.0, 18.55), (15.6, 16.78, 17.95)):
            p = L.at(f(d) + k * .75, d, y); q = np.array([c[0], h, c[1]]); q = q + (p - q) * [1, 0, 1] / np.linalg.norm((p - q)[[0, 2]]) * .5; G.add("ao_steel", tube(p, q, .12, .09, 7), (222, 218, 206))
    F, B = np.array(WF[joint]), np.array(WB[joint]); T = T0 * (1 if T0 @ (L.at(1, 0) - L.at(0, 0)) > 0 else -1); cap = L.at(mid, 19.3, 19.4); tree(G, cap, F, B, T, yw - .4, ve=.87, nv=.89, low=.45)
    for k in (-1, 1): e = B + T * k * .7 - UP * .2; G.add("ao_steel", tube(e, L.at(mid + k * 2.35, 22.8, 21.8), .13, n=7), (222, 218, 206))
    return t


def signboard(G, L, s, d, y, kind, txt="", hw=.46, hh=.215):
    """a board on a wall: the dark one with its number (and its small lines), the light blue one, a plain dark one"""
    T = L.at(s + .5, d, 0) - L.at(s - .5, d, 0); T[1] = 0; T /= np.linalg.norm(T); N = -L.nrm(s); o = L.at(s, d, y); R = T if np.cross(T, UP) @ N > 0 else -T
    if kind == "blue": G.add("ao_paint", box(o - UP * .02 + N * .02, R * .23, UP * .2, N * .02), (212, 226, 232), plain=True); G.add("ao_paint", box(o - UP * .02 + N * .035, R * .2, UP * .165, N * .012), (52, 146, 196), plain=True); return
    G.add("ao_paint", box(o + N * .025, R * hw, UP * hh, N * .025), (30, 30, 34) if kind != "plain" else (48, 46, 46), plain=True)
    if kind == "plain": return
    g = word(txt); x0, y0_, x1, y1 = g.bounds; f = (.2 if kind == "aisle" else .12) * (hh / .215 if kind == "aisle" else 1) / (y1 - y0_); c = -hw * .54 if kind == "aisle" else 0
    if kind != "aisle": G.add("ao_paint", box(o + N * .052, R * .14, UP * hh, N * .004), (150, 104, 60), plain=True)
    else: G.add("ao_paint", [box(o + N * .052 + R * hw * x + UP * hh * z, R * hw * w, UP * .012, N * .003) for x, z, w in ((.42, .28, .3), (.36, .02, .24))] + [box(o + N * .052 + R * hw * .02 + UP * hh * .15, R * .025, UP * .012, N * .003)], (206, 206, 204), plain=True)
    G.add("ao_paint", plate(g, o + N * .056 + R * (c - (x0 + x1) / 2 * f) - UP * ((y0_ + y1) / 2 * f + (.05 if kind != "aisle" else 0)), R * f, UP * f, N * .006), (238, 238, 236), plain=True)


def west_lower(G, L, name, y0, ri, n, lo, hi, aisles, half, stairs, high, notch, cuts, desks, plat, cols, col0, joints, signs, back=9.4):
    """the rows over the brick wall and the club behind them, counted and placed in the two photos of the west side (chappell_2026, edwinsmith_2026). s along the bowed front.
    aisles: s at the first and last row; half: aisles from row 8 up; stairs: (landing's far end, head, foot); high: where a walk takes the first row's place and the wall is higher;
    notch: the last two rows open to the club's door; cuts: (row, sa, sb) without seats; desks: the members' rows; plat: the panelled platform; signs: (centre, kind, text)"""
    d0, tr = -4.35, .8; ends = lambda p: (lambda d: p[1] + (p[3] - p[1]) * (d - p[0]) / (p[2] - p[0])); lo, hi = ends(lo), ends(hi); HI, LO, inn = 3.93, 3.74, lambda s, V: any(a < s < b for a, b in V)
    A = [dict(s0=a, s1=b, w=1.4, sub=1, hoops=False) for a, b in aisles] + [dict(s0=a, s1=a, w=.74, sub=1, hoops=False, a=8) for a in half]
    def clr(i):
        c = [(a, b, 0) for a, b in high] if i == 0 else []
        if i >= n - 2: c.append(notch)
        if i >= 8: c.append(plat)
        if desks and i in (8, 10, 12): c += [(a, b, 0) for a, b in desks]
        if desks and i in (9, 11): c += [(s - .3, s + .3, 0) for a, b in desks for s in (a + .32, b - .32)]
        return c + [(a, b, 0) for r, a, b in cuts if i >= r]
    t = Tier(G, L, d0, y0, n, tr, ri, lo, hi, PALE, A, clear=clr, tread=TREAD, rise=RISER, step=STEP, pitch=.52); t.edge = (.25, .25); t.floors().sit(lambda i: i < 9); t.sit(lambda i: i >= 9, TEAL)
    yb, d1 = t.y(n - 1), t.d(n); a, b = lo(d0), hi(d0); land = [tuple(sorted((e, h))) for e, h, f in stairs]
    # the wall: higher where the walk runs behind it, open at the landings
    for x, y in sub([(a, b)], land): 
        cs = sorted({x, y, *[v for h in high for v in h if x < v < y]})
        for u, v in zip(cs[:-1], cs[1:]): band(G, L, u, v, d0 - .3, WALK - .1, HI if inn((u + v) / 2, high) else LO, .3, BRICK, "ao_brick")
        G.add("ao_steel", beam(L.at(x, d0 - .15, 4.09), L.at(y, d0 - .15, 4.09), .05), NAVY)
    for x, y in land: band(G, L, x, y, d0 - .3, WALK - .1, y0 - .02, .3, BRICK, "ao_brick")
    for e0, s0, s1 in stairs:      # a landing behind its brick front, the flight down to the walk along the wall
        k = 1 if s1 > s0 else -1; m = 9; h = (y0 - WALK) / m; r = abs(s1 - s0) / m; da, db = d0 - 1.6, d0 - .3; x0, x1 = sorted((e0, s0)); G.add("ao_paint", [L.strip(x0, x1, da, y0, d0, y0)], STEP); O, U = L.at(s0, da, 0), (L.at(s1, da, 0) - L.at(s0, da, 0)) / abs(s1 - s0); W = L.nrm(s0) * .2; V = []
        for i in range(m): p, q = s0 + k * r * i, s0 + k * r * (i + 1); u, v = sorted((p, q)); V += [L.strip(u, v, da, y0 - h * (i + 1), db, y0 - h * (i + 1)), quad(L.at(p, da, y0 - h * i), L.at(p, db, y0 - h * i), L.at(p, db, y0 - h * (i + 1)), L.at(p, da, y0 - h * (i + 1)))]
        G.add("ao_paint", V, STEP); z = abs(e0 - s0); G.add("ao_brick", [plate([(-z, WALK - .1), (r * m, WALK - .1), (r * m, WALK + .12), (.15, HI), (-z, HI)], O, U, UP, W), plate([(0, WALK - .1), (1.3, WALK - .1), (1.3, HI), (0, HI)], L.at(e0, da, 0), L.at(e0, da + 1, 0) - L.at(e0, da, 0), UP, L.at(e0 + k * .2, da, 0) - L.at(e0, da, 0))], BRICK)
        for dd in (da + .1, db - .06):
            H = [L.at(e0 - k * -.0, dd, 4.09), L.at(s0, dd, 4.09), L.at(s1 - k * .3, dd, WALK + .95), L.at(s1 + k * .25, dd, WALK + .95)]; H = H if dd < db - .1 else H[1:]; G.add("ao_steel", [beam(p, q, .055) for p, q in zip(H[:-1], H[1:])] + [beam(L.at(s0 + (s1 - s0) * f, dd, 4.09 + (WALK + .95 - 4.09) * f - .6), L.at(s0 + (s1 - s0) * f, dd, 4.09 + (WALK + .95 - 4.09) * f), .04) for f in (.04, .5, .92)], NAVY)
    blk = [(min(e0, s0, s1), max(e0, s0, s1), e0, s0) for e0, s0, s1 in stairs]
    for s in joints:            # the wall's pale upright joints
        on = [q for q in blk if q[0] < s < q[1]]; d = d0 - 1.6 if on else d0 - .3; top = HI if inn(s, high) else LO; G.add("ao_paint", quad(L.at(s, d - .012, WALK), L.at(s + .035, d - .012, WALK), L.at(s + .035, d - .012, top), L.at(s, d - .012, top)), (206, 164, 138), plain=True)
    for s, kind, txt in signs: signboard(G, L, s, d0 - .3, 3.5, kind, txt)
    # behind the rows: the walk, the club's glass; the door's lower floor in the notch; the panelled platform
    na, nb = notch; yn = t.y(n - 3); dn = t.d(n - 2); e0, e1 = (3.2, 60.2) if name == "smith" else (-.85, 56.6)
    for x, y in sub([(lo(d1), hi(d1))], [notch]): G.add("ao_paint", L.strip(x, y, d1, yb, back, yb), TREAD)
    G.add("ao_paint", L.strip(na, nb, dn, yn, back, yn), TREAD); pa, pb = plat; dp = t.d(8); G.add("ao_paint", L.strip(pa, pb, dp + .1, yb, d1, yb), TREAD)
    for s, k in ((na, 1), (nb, -1)):
        O = L.at(s, 0, 0); U = L.at(s, 1, 0) - O; W = L.at(s + k * .12, 0, 0) - O; G.add("ao_paint", plate([(dn, yn - .3), (back, yn - .3), (back, yb), (d1, yb), (d1 - tr, yb), (d1 - tr, yb - ri), (dn, yb - ri)], O, U, UP, W), BEIGE, plain=True); G.add("ao_steel", [beam(L.at(s, d, yb), L.at(s, d, yb + .95), .045) for d in (d1, (d1 + back) / 2, back - .3)] + [beam(L.at(s, d1, yb + .95), L.at(s, back - .3, yb + .95), .045)], (40, 42, 46))
    for x, y in sub([(e0, e1)], [notch]): band(G, L, x, y, back, yb, 9.25, .2, GLASS, "ao_glass")
    band(G, L, max(na, e0), min(nb, e1), back, yn, 9.25, .2, GLASS, "ao_glass"); G.add("ao_steel", [beam(L.at(s, back - .05, yb), L.at(s, back - .05, 9.25), .1) for s in np.arange(e0 + .6, e1, 3.1)], (52, 54, 54)); c = (na + nb) / 2
    G.add("ao_steel", [beam(L.at(c + x, back - .06, yn), L.at(c + x, back - .06, yn + 2.45), .09) for x in (-.95, 0, .95)] + [beam(L.at(c - .95, back - .06, yn + 2.45), L.at(c + .95, back - .06, yn + 2.45), .09)], (62, 66, 68)); G.add("ao_steel", [beam(L.at(c + x, back - .16, yn + .75), L.at(c + x, back - .16, yn + 1.75), .04) for x in (-.12, .12)], (196, 198, 198))
    band(G, L, pa, pb, dp, t.y(7), 6.51, .12, (150, 160, 170), "ao_paint"); G.add("ao_steel", [beam(L.at(x, dp - .015, t.y(7)), L.at(x, dp - .015, 6.5), .03) for x in np.linspace(pa, pb, 6)[1:-1]], (74, 80, 88))
    for s in plat: O = L.at(s, 0, 0); G.add("ao_paint", plate([(dp, t.y(7)), (d1, t.y(7)), (d1, yb + .02), (dp, yb + .02)], O, L.at(s, 1, 0) - O, UP, L.at(s + (.12 if s == pa else -.12), 0, 0) - O), (110, 112, 114), plain=True); G.add("ao_steel", [beam(L.at(s, dp + .1, yb + .95), L.at(s, d1, yb + .95), .045)] + [beam(L.at(s, d, yb), L.at(s, d, yb + .95), .045) for d in (dp + .1, (dp + d1) / 2, d1)], (40, 42, 46))
    for s in [L.un(v, 7.0) for v in cols]: G.add("ao_paint", tube(L.at(s, 7.0, yn if na < s < nb else yb), L.at(s, 6.35, 9.25), .27, n=12), (232, 232, 228), plain=True)
    G.add("ao_paint", tube(L.at(L.un(col0[0], 7.5), 7.5, col0[1]), L.at(L.un(col0[0], 6.5), 6.5, 9.25), .27, n=12), (232, 232, 228), plain=True)
    if desks:       # the members' three rows behind their desks, a navy chair at each end; the pale wall behind the walk
        for i in (9, 11, 13):
            for a, b in desks:
                G.add("ao_paint", L.strip(a + .55, b - .55, t.d(i) - .3, t.y(i) + .48, t.d(i) + .05, t.y(i) + .5), (206, 210, 206)); band(G, L, a + .1, b - .1, t.d(i) - .3, t.y(i - 1), t.y(i) + .47, .05, (40, 48, 62), "ao_paint")
                if i < 13:
                    for s in (a + .32, b - .32): N, T = L.nrm(s), L.at(s + .5, 0) - L.at(s - .5, 0); T = T / np.linalg.norm(T); p = L.at(s, t.d(i) - .02, t.y(i)); G.add("ao_paint", [box(p + UP * .55 + N * .02, T * .24, UP * .05, N * .24), box(p + UP * .82 + N * .26, T * .24, UP * .28, N * .04), box(p + UP * .25 + N * .02, T * .04, UP * .25, N * .04)], (44, 50, 70), plain=True)
        band(G, L, 14.3, 30.2, 8.5, yb, 6.53, .12, (216, 220, 220), "ao_paint"); band(G, L, 14.3, 30.2, 8.45, 6.53, 6.58, .2, (52, 56, 62), "ao_paint")
    for k, f in ((-1, lo), (1, hi)):          # a brick wing at each end, its top rising with the rows to the pale wall behind the last one, its end cut back
        out = k == (-1 if name == "chappell" else 1); de, ye = (7.7, 7.3) if out else (3.4, 7.0)
        O, E = L.at(f(d0 - .3), d0 - .3, 0), L.at(f(de), de, 0); G.add("ao_brick", plate([(0, WALK - .1), (1.05, WALK - .1), (1, ye), (0, HI + .02)], O, E - O, UP, L.at(f(d0) + k * .35, d0, 0) - L.at(f(d0), d0, 0)), BRICK)
        if name == "chappell" and k < 0:        # the stand's own board of its sections, and the rail on the wall by the steps
            a, b = np.array([-42.61, 0, 98.22]), np.array([-41.55, 0, 96.78]); T = b - a; w = np.linalg.norm(T); T /= w; N = np.cross(T, UP); N = N if N[0] > 0 else -N; c = (a + b) / 2 + UP * 5.32
            G.add("ao_paint", box(c + N * .025, T * w / 2, UP * .55, N * .025), (22, 24, 26), plain=True); G.add("ao_paint", [box(c + N * .053 + T * w * x + UP * y, T * w * u, UP * v, N * .003) for x, y, u, v in [(-.28, .45, .2, .045)] + [(-.45, y, .02, .05) for y in (.26, .1, -.06, -.22)] + [(.36, y, .06, .03) for y in (-.1, -.2, -.3, -.4)]], (222, 224, 222), plain=True); G.add("ao_paint", [box(c + N * .053 + T * w * -.25 + UP * y, T * w * .15, UP * .035, N * .003) for y in (.24, .08, -.08, -.24, -.38)], (104, 108, 110), plain=True)
            P = [np.array(v) + N * .09 for v in ((-38.3, 3.86, 92.46), (-36.62, 3.24, 90.08), (-36.52, 3.24, 89.95))]; G.add("ao_steel", [tube(m, n, .024, n=6) for m, n in zip(P[:-1], P[1:])], (214, 216, 214))
        p, q = O + UP * (HI + .14), E + UP * (ye + .12); G.add("ao_steel", [beam(p + (q - p) * a, p + (q - p) * b, .05) for a, b in ((.06, 1),)], NAVY)
        if out:
            a, b = sorted((f(7.0), f(7.0) - k * 6.4)); yt = 7.22; band(G, L, a, b, 6.55, t.y(n - 3) - .1, yt, .22, (120, 126, 126)); band(G, L, a, b, 6.5, yt, yt + .1, .34, (92, 58, 48)); G.add("ao_steel", [beam(L.at(a, 6.6, yt + .26), L.at(b, 6.6, yt + .26), .05)] + [beam(L.at(x, 6.6, yt), L.at(x, 6.6, yt + .26), .04) for x in np.linspace(a, b, 5)], (40, 42, 46))
    return t


def north_tower(G):
    """the north end of the Edwin Smith Stand: the grey end wall under the rake, the balcony, the old brick tower with its stone front"""
    L = FS0; s = 59.3; k = G.k; O = L.at(58.95, 0, 0); U = (L.at(61.45, 12.64, 0) - O) / 12.64
    G.add("ao_paint", plate([(6.6, 3.2), (6.6, 6.1), (4.7, 10.35), (5.4, 10.9), (12.3, 14.3), (12.56, 14.3), (12.56, 3.2)], O, U, UP, L.at(s - .35, 0, 0) - L.at(s, 0, 0)), (134, 134, 136), plain=True); W = L.at(s + .03, 0, 0) - L.at(s, 0, 0)
    G.add("ao_paint", [plate(p, O + W * .2, U, UP, W) for p in ([(5.6, 9.24), (12.5, 9.24), (12.5, 9.28), (5.6, 9.28)], [(10.15, 4.5), (10.19, 4.5), (10.19, 12.6), (10.15, 12.6)])], (108, 108, 110), plain=True); G.add("ao_paint", plate([(12.5, 3.2), (12.5, 9.1), (13.85, 9.1), (15.6, 3.2)], O - W * 14, U, UP, -W * 8), (150, 150, 150), plain=True)
    for p in k.find("ao_stands"):       # the first model's plain end wall comes out
        v = p.V; p.keep &= ~((v[..., 0].min(1) > -96.7) & (v[..., 0].max(1) < -82.6) & (v[..., 2].min(1) > -71.0) & (v[..., 2].max(1) < -64.5))
    for p in k.find("ao_hill"):         # no roof stands on the ramp there
        if p.mat in ("ao_steel", "ao_fins", "ao_paint"): c = p.V.mean(1); p.keep &= ~((c[:, 0] > -84) & (c[:, 0] < -58.5) & (c[:, 2] > -84) & (c[:, 2] < -71.5) & (p.V[..., 1].max(1) > 4.6))
    A, B, C, D = (np.array([x, 0., z]) for x, z in ((-86.51, -73.5), (-94.6, -77.1), (-96.5, -70.9), (-96.5, -66.8))); T = (B - A) / np.linalg.norm(B - A); N = np.array([.43, 0, -.90]); N /= np.linalg.norm(N); w = np.linalg.norm(B - A)
    E = np.array([-86.89, 0, -72.7]); Q = L.at(60.4, 14.34, 0); Z = L.at(60.4, 19.5, 0); BR = (164, 82, 58); cap = (52, 54, 58)
    from shapely.geometry import box as sbox, Polygon as SP
    # front: a portal of pale stone round a dark opening, a stone apron under it, a stone course each side
    c = 3.92; ST = (212, 192, 158); G.add("ao_brick", plate(sbox(-.36, 0, w + .02, 12.88).difference(sbox(c - 2.15, 7.5, c + 2.15, 9.5)), A, T, UP, -N * .4), BR); q = lambda x0, y0, x1, y1, d0, d1: G.add("ao_paint", box(A + T * (c + (x0 + x1) / 2) + UP * (y0 + y1) / 2 + N * (d0 + d1) / 2, T * (x1 - x0) / 2, UP * (y1 - y0) / 2, N * (d1 - d0) / 2), ST, plain=True)
    q(-1.93, 4.2, 1.93, 7.4, 0, .16); q(-2.1, 7.4, 2.1, 7.52, 0, .24); q(-4.3, 9.5, 4.2, 9.92, 0, .05); q(-3.15, 9.5, 3.15, 10.3, 0, .2); q(-3.2, 9.9, 3.2, 9.98, 0, .26); q(-3.35, 10.3, 3.35, 10.45, 0, .3); q(-3.55, 10.45, 3.55, 10.62, 0, .4)
    q(-.55, 3.85, .55, 4.2, 0, .12); q(-.3, 3.45, .3, 3.85, 0, .1)
    for x, z, r in ((-2.5, .22, .25), (2.35, .22, .25)): G.add("ao_paint", tube(A + T * (c + x) + UP * 7.7 + N * z, A + T * (c + x) + UP * 9.5 + N * z, r, n=12), ST, plain=True); q(x - .36, 7.3, x + .36, 7.7, 0, .5)
    q(2.75, 7.3, 3.15, 9.5, 0, .1); q(2.65, 7.15, 3.25, 7.45, 0, .16); q(-3.1, 7.15, -2.1, 7.35, 0, .3)
    v = np.linspace(0, 1, 7); r = [(1.72 + .75 * a ** 2 + .15 * a, 11.5 - .62 * a ** .6) for a in v]; r = r + [(2.95, 10.95), (3.05, 10.78), (2.95, 10.62)]; G.add("ao_paint", plate([(-x, y) for x, y in r[::-1]] + r, A + T * c, T, UP, N * .22), ST, plain=True); q(-1.85, 11.5, 1.85, 11.68, 0, .3); q(-2.02, 11.68, 2.02, 11.85, 0, .38)
    pt = lambda x, y, z: A + T * (c + x) + UP * y + N * z
    for x in (-2.52, 2.52): G.add("ao_paint", [tube(pt(x, 10.92, .2), pt(x, 10.92, .3), .3, n=14), tube(pt(x, 10.92, .28), pt(x, 10.92, .36), .13, n=10)], ST, plain=True)
    q(-1.12, 10.72, 1.12, 11.36, .2, .27); g = word("S.A.C.A."); x0, y0, x1, y1 = g.bounds; f = .36 / (y1 - y0); G.add("ao_paint", plate(g, pt(-(x0 + x1) / 2 * f, 10.86, .27), T * f, UP * f, N * .03), (112, 98, 78), plain=True)
    G.add("ao_paint", box(pt(0, 8.5, -1.6), T * 2.2, UP * 1.15, N * .1), (34, 32, 32), plain=True); G.add("ao_paint", [quad(*(pt(*r) for r in f)) for f in ([(-2.15, 7.5, 0), (2.15, 7.5, 0), (2.15, 7.5, -1.6), (-2.15, 7.5, -1.6)], [(-2.15, 9.5, 0), (2.15, 9.5, 0), (2.15, 9.5, -1.6), (-2.15, 9.5, -1.6)], [(-2.15, 7.5, 0), (-2.15, 9.5, 0), (-2.15, 9.5, -1.6), (-2.15, 7.5, -1.6)], [(2.15, 7.5, 0), (2.15, 9.5, 0), (2.15, 9.5, -1.6), (2.15, 7.5, -1.6)])], (60, 54, 50), plain=True)
    A2 = A - T * .36; G.add("ao_brick", [quad(A2, E, E + UP * 12.88, A2 + UP * 12.88)], BR); G.add("ao_paint", [box((A2 + E) / 2 + UP * 9.71 - n * .02, (E - A2) / 2, UP * .21, n * .03) for n in (np.cross((E - A2) / np.linalg.norm(E - A2), UP),)], ST, plain=True)
    # the black boards on top stand a little back from the brick, a thin lip along their top
    a, b = A - T * .12 - N * .22, A + T * (w - .2) - N * .22; G.add("ao_paint", [plate([(0, 12.86), (1, 12.86), (1, 14.42), (0, 14.42)], a, b - a, UP, -N * .25), box((a + b) / 2 + UP * 14.46 + N * .02, (b - a) / 2 + T * .1, UP * .05, N * .14)], cap, plain=True); G.add("ao_paint", quad(A2 + UP * 12.87, A + T * w + UP * 12.87, A + T * w - N * .5 + UP * 12.87, A2 - N * .5 + UP * 12.87), (150, 90, 70), plain=True)
    # roof over all, the balcony between the tower and the end wall, the dark behind it
    F0, R, R2, n = L.at(61.44, 12.58, 0), L.at(64.47, 13.74, 0), L.at(65.45, 15.3, 0), -L.nrm(0); DK = (92, 92, 94)
    for p, q in ((F0, R), (R, R2)): v = np.cross((q - p) / np.linalg.norm(q - p), UP); v = v if v @ n > 0 else -v; G.add("ao_paint", [plate([(0, 13.45), (1, 13.45), (1, 14.35), (0, 14.35)], p, q - p, UP, -v * .2), quad(p + UP * 13.45, q + UP * 13.45, q - v * .9 + UP * 13.05, p - v * .9 + UP * 13.05)], DK, plain=True); G.add("ao_steel", beam(p + UP * 14.37, q + UP * 14.37, .07), (60, 60, 62))
    B0, B1 = L.at(63.0, 20.4, 0), L.at(66.4, 18.6, 0); G.add("ao_paint", [quad(F0 + UP * y, R + UP * y, B1 + UP * y, B0 + UP * y) for y in (14.33, 13.2)] + [quad(R + UP * y, R2 + UP * y, B1 + UP * y, B1 + UP * y) for y in (14.33, 13.2)], (70, 70, 72), plain=True)
    P0, P1, P2 = L.at(61.42, 12.6, 0), np.array([-85.07, 0, -71.6]), np.array([-87.35, 0, -72.65]); u = n * .16; G.add("ao_paint", [plate([(0, 8.98), (1, 8.98), (1, 10.74), (0, 10.74)], p, q - p, UP, -v) for p, q, v in ((P0, P1, u), (P1, P2, np.cross((P2 - P1) / np.linalg.norm(P2 - P1), UP) * -.16))], (204, 194, 176), plain=True); G.add("ao_paint", [quad(p + (q - p) * f + n * .006 + UP * 8.98, p + (q - p) * f + (q - p) / np.linalg.norm(q - p) * .04 + n * .006 + UP * 8.98, p + (q - p) * f + (q - p) / np.linalg.norm(q - p) * .04 + n * .006 + UP * 10.74, p + (q - p) * f + n * .006 + UP * 10.74) for p, q, f in ((P0, P1, .32), (P0, P1, .66))], (150, 142, 128), plain=True)
    for p, q in ((P0, P1), (P1, P2)): m = int(np.linalg.norm(q - p) / .13); G.add("ao_steel", [beam(p + (q - p) * f - n * .1 + UP * 10.7, p + (q - p) * f - n * .1 + UP * 12.08, .035) for f in np.linspace(.02, .98, m)] + [beam(p - n * .1 + UP * h, q - n * .1 + UP * h, .05) for h in (10.85, 11.95)], (34, 36, 36))
    G.add("ao_paint", [quad(P0 + UP * y, P1 + UP * y, B1 + UP * y, B0 + UP * y) for y in (8.99, 9.2)] + [quad(P1 + UP * y, P2 + UP * y, B1 + UP * y, B1 + UP * y) for y in (8.99, 9.2)] + [quad(B0 + UP * 9.2, B1 + UP * 9.2, B1 + UP * 13.3, B0 + UP * 13.3)], (46, 44, 44), plain=True)
    a, b = L.at(62.2, 15.6, 0), E - n * .3; G.add("ao_paint", quad(a, b, b + UP * 9.0, a + UP * 9.0), (44, 42, 42), plain=True)
    for x0, x1 in ((62.0, 62.45), (64.3, 63.25)): G.add("ao_paint", tube(L.at(x1, 14.2, 9.2), L.at(x0, 14.2, 13.2), .16, n=9), (186, 184, 178), plain=True)
    for x in (.3, 8.1): p = A + T * x + N * .2 + UP * 4.55; G.add("ao_steel", [tube(p - UP * .42, p + UP * .42, .15, n=10), beam(p, p - N * .2, .08)], (72, 74, 78))


def trim(G, node, mat, sel, f):
    """the first model's triangles whose middle passes sel are cut along f = 0; the side with f >= 0 stays"""
    k = G.k; from_lin = lambda c: 255 * np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - .055)
    for p in k.find(node, mat):
        go = p.keep & sel(p.V.mean(1)); F = f(p.V); drop = go & (F < 0).all(1); mix = go & (F < 0).any(1) & ~drop; p.keep &= ~(drop | mix)
        if not mix.any(): continue
        a = p.src["attributes"]; uv = k.acc(a["TEXCOORD_0"]).astype(float)[p.T] if "TEXCOORD_0" in a else np.zeros((len(p.T), 3, 2)); c = k.acc(a["COLOR_0"]).astype(float)[p.T][..., :3] / 65535.; V, U, C = [], [], []
        for t in np.flatnonzero(mix):
            q = []
            for i in range(3):
                j = (i + 1) % 3; x, y = F[t, i], F[t, j]; P = lambda i: np.r_[p.V[t, i], uv[t, i], c[t, i]]
                if x >= 0: q.append(P(i))
                if (x >= 0) != (y >= 0): q.append(P(i) + (P(j) - P(i)) * x / (x - y))
            for i in range(1, len(q) - 1): z = np.stack([q[0], q[i], q[i + 1]]); V.append(z[:, :3]); U.append(z[:, 3:5]); C.append(z[:, 5:])
        k.add(p.mat, np.array(V), np.array(U), node=p.node, col=from_lin(np.array(C)))


def near(poly, r):
    """is a point's plan place within r of a line of corners"""
    P = np.asarray(poly, float)
    def f(c):
        q = c[:, None, [0, 2]]; A, D = P[:-1], P[1:] - P[:-1]; t = np.clip(((q - A) * D).sum(2) / (D * D).sum(1), 0, 1); return np.linalg.norm(A + t[..., None] * D - q, axis=2).min(1) < r
    return f


def west_face(G):
    """the brick front to the park: from the old tower along the Edwin Smith Stand as in the two photos from its own corner (back_west_2023, west_2019): tall brick, a dark
    louvred band, a strip of white glass, small windows on a pale sill, arches with the stairs behind; the same strip at the far end of the Chappell Stand; between them
    the wall ends at the walk's floor with a railing on it, and the doorways of the upper tier look out over it"""
    from shapely.geometry import box as sbox, Polygon as SP
    from shapely.ops import unary_union
    BR, CR, DK, IN = (164, 82, 58), (208, 184, 146), (48, 50, 54), (58, 54, 52); V3 = lambda p, y=0.: np.array([p[0], y, p[1]], float)
    N1 = [(-94.6, -77.1), (-101.3, -63.3), (-104.4, -43.2)]; N2 = [(-104.4, -43.2), (-105.2, -39.7), (-103.6, -14.7)]; S1 = [(-88.5, 64.0), (-85.0, 75.5), (-77.2, 89.5), (-65.2, 104.0), (-57.2, 110.3)]
    old = near([(-96.5, -71), (-96.5, -66.8), (-100.2, -59.5), (-104.6, -42)], 6.0); nn, ss = near(N2, 1.4), near(S1, 1.4)
    for n in ("ao_stands", "ao_ivy"):
        trim(G, n, "", lambda c: old(c) & (c[:, 1] < 15) & (c[:, 2] > -72) & (c[:, 2] < -38), lambda V: V[..., 2] + 43.2)
        trim(G, n, "", lambda c: (nn(c) | ss(c)) & (c[:, 1] < 15), lambda V: 10.6 - V[..., 1])
    arch = lambda x0, x1, top: SP([(x0, -.2), (x0, top - (x1 - x0) / 2)] + [((x0 + x1) / 2 - (x1 - x0) / 2 * np.cos(a), top - (x1 - x0) / 2 + (x1 - x0) / 2 * np.sin(a)) for a in np.linspace(0, np.pi, 17)[1:-1]] + [(x1, top - (x1 - x0) / 2), (x1, -.2)])

    def frame(p, q):
        p, q = V3(p), V3(q); w = float(np.linalg.norm(q - p)); T = (q - p) / w; n = np.cross(T, UP); n = n if n @ p > 0 else -n; return p, T, n, w
    bx = lambda p, T, n, s0, s1, y0, y1, d0, d1: box(p + T * (s0 + s1) / 2 + UP * (y0 + y1) / 2 + n * (d0 + d1) / 2, T * (s1 - s0) / 2, UP * (y1 - y0) / 2, n * (d1 - d0) / 2)

    def strip(p, T, n, a, b):
        """white glass between the sill and the louvred band, and the band"""
        m = max(1, int(round((b - a) / 1.3))); S = np.linspace(a, b, m + 1); G.add("ao_paint", [bx(p, T, n, a, b, 10.6, 10.74, -.25, .06)], DK, plain=True); G.add("ao_paint", [bx(p, T, n, x + .03, y - .03, 10.74, 12.72, -.12, -.06) for x, y in zip(S[:-1], S[1:])], (214, 220, 224), plain=True); G.add("ao_steel", [bx(p, T, n, x - .035, x + .035, 10.74, 12.72, -.16, -.03) for x in S], DK, plain=True)

    def louvre(p, T, n, a, b):
        G.add("ao_paint", [bx(p, T, n, a, b, 12.7, 14.42, -.25, .04)], (40, 42, 46), plain=True); G.add("ao_paint", [bx(p, T, n, a, b, y, y + .07, .04, .09) for y in np.arange(12.72, 14.3, .19)] + [bx(p, T, n, a, b, 14.38, 14.5, -.3, .14)], (62, 65, 70), plain=True)

    def windows(p, T, n, W):
        for x, y in W: G.add("ao_glass", bx(p, T, n, x + .1, y - .1, 9.98, 10.52, -.3, -.24), (40, 50, 54), plain=True); G.add("ao_paint", [bx(p, T, n, u, v, 9.92, 10.58, -.3, -.1) for u, v in ((x, x + .1), (y - .1, y), ((x + y) / 2 - .05, (x + y) / 2 + .05))], CR, plain=True)

    def stair(p, T, n, x0, x1, top=3.6):
        """the flight behind an arch, straight in from the footpath to the walk behind the lower seats"""
        m = 20
        for i in range(m): G.add("ao_paint", bx(p, T, n, x0 + .45, x1 - .45, 0, top * (i + 1) / m, -.9 - .28 * (i + 1), -.9 - .28 * i), (168, 166, 160), plain=True)
        for x in (x0 + .4, x1 - .4): o = p + T * x - n * .9; G.add("ao_paint", plate([(0, 0), (.4, 0), (5.7, top - .1), (5.7, top + .95), (0, 1.0)], o, -n, UP, T * .05), (66, 70, 74), plain=True)
        G.add("ao_paint", bx(p, T, n, x0 - .4, x1 + .4, top - .3, top, -9.5, -6.5), (150, 146, 138), plain=True)
    # tower side: tall brick, the first arch and the vent box, then the strip begins
    p, T, n, w = frame(N1[0], N1[1]); g0 = 8.95; hol = [arch(2.85, 8.25, 3.45), arch(9.6, 15.0, 6.65), sbox(9.8, 9.92, 11.3, 10.58), sbox(12.3, 9.92, 13.6, 10.58)]
    G.add("ao_brick", plate(sbox(0, 0, g0, 12.75).union(sbox(g0 - .01, 0, w, 10.6)).difference(unary_union(hol)), p, T, UP, -n * .55), BR); strip(p, T, n, g0, w); louvre(p, T, n, 0, w); windows(p, T, n, [(12.3, 13.6)])
    G.add("ao_paint", [bx(p, T, n, 9.8, 11.3, 9.92 + .11 * i, 9.98 + .11 * i, -.2, -.08) for i in range(6)] + [bx(p, T, n, g0, w, 9.72, 9.92, -.02, .07), bx(p, T, n, 9.6, 15.0, 3.35, 3.95, -.45, .02), bx(p, T, n, 5.3, 5.8, 3.55, 4.45, -.02, .16)], CR, plain=True); G.add("ao_paint", bx(p, T, n, 9.8, 11.3, 9.92, 10.58, -.4, -.3), DK, plain=True)
    c = 4.35; G.add("ao_paint", [bx(p, T, n, c - 2.05, c + 2.05, 9.5, 9.74, 0, .62), bx(p, T, n, c - 1.95, c + 1.95, 10.9, 11.02, 0, .62)] + [bx(p, T, n, c - 1.7, c + 1.7, 9.8 + .155 * i, 9.87 + .155 * i, .3, .5) for i in range(7)], CR, plain=True); G.add("ao_paint", bx(p, T, n, c - 1.75, c + 1.75, 9.74, 10.9, 0, .34), (120, 104, 84), plain=True); G.add("ao_paint", [bx(p, T, n, c + x - .05, c + x + .05, 9.74, 10.9, .3, .54) for x in (-1.72, -.58, .58, 1.72)], (112, 52, 50), plain=True)
    q = [p + T * (c + x) + UP * y + n * z for x, y, z in ((-2.1, 11.02, .7), (2.1, 11.02, .7), (2.1, 11.02, 0), (-2.1, 11.02, 0), (-1.2, 11.5, .02), (1.2, 11.5, .02))]; G.add("ao_paint", [quad(q[0], q[1], q[5], q[4]), quad(q[1], q[2], q[5], q[5]), quad(q[3], q[0], q[4], q[4])], (124, 50, 52), plain=True); G.add("ao_steel", [beam(p + T * (c + x) + n * .06 + UP * 9.5, p + T * (c + x) + n * .06 + UP * 6.7, .06) for x in (-.7, .75)], (104, 60, 50), plain=True)
    stair(p, T, n, 2.85, 8.25); stair(p, T, n, 9.6, 15.0)
    G.add("ao_steel", [tube(p + T * x + n * .16 + UP * 4.3, p + T * x + n * .16 + UP * 5.2, .15, n=8) for x in (.75, 2.0, 9.1)], (72, 74, 78))
    # round the bend: the strip runs on to the middle of the stand
    p, T, n, w = frame(N1[1], N1[2]); arcs = [(1.5, 6.0), (8.9, 13.3), (15.6, 19.7)]; W = [(2.05, 3.2), (4.65, 5.8), (9.4, 10.6), (12.2, 13.5), (16.6, 17.8), (18.6, 19.8)]
    G.add("ao_brick", plate(sbox(0, 0, w, 10.6).difference(unary_union([arch(a, b, 6.35) for a, b in arcs] + [sbox(a, 9.92, b, 10.58) for a, b in W])), p, T, UP, -n * .55), BR); strip(p, T, n, 0, w); louvre(p, T, n, 0, w); windows(p, T, n, W); G.add("ao_paint", [bx(p, T, n, 0, w, 9.72, 9.92, -.02, .07)] + [bx(p, T, n, a, b, 3.3, 3.85, -.45, .02) for a, b in arcs], CR, plain=True)
    G.add("ao_paint", bx(p, T, n, w - .25, w, 10.6, 14.42, -3.0, 0), DK, plain=True)
    # the far end of the Chappell Stand: the strip over the first model's arches, from the middle of the stand to the corner
    q = [np.array(v) for v in S1]; run = 27.0
    for i in range(3, -1, -1):
        L_ = float(np.linalg.norm(q[i + 1] - q[i])); a = max(0, L_ - run); p, T, n, w = frame(q[i], q[i + 1]); strip(p, T, n, a, w); louvre(p, T, n, a, w); G.add("ao_paint", bx(p, T, n, a, w, 9.72, 9.92, -.02, .07), CR, plain=True); run -= L_
        if run <= 0: SE = q[i] + (q[i + 1] - q[i]) * a / L_; G.add("ao_paint", bx(p, T, n, a, a + .25, 10.6, 14.42, -3.0, 0), DK, plain=True); SI = i; break
    for p in G.k.find("ao_stands"):       # the first model's plain end wall and its gables come out
        v = p.V; c = v.mean(1); e = np.array([-57.15, 110.5]); r = np.array([-47.8, 99.5]) - e; w = np.linalg.norm(r); r /= w; q = v[..., [0, 2]] - e; a_ = q @ r; b_ = np.abs(q @ np.array([-r[1], r[0]])); p.keep &= ~(((a_ > -.3) & (a_ < w + .3) & (b_ < .3)).all(1) | ((p.mat == "ao_steel") & (c[:, 0] > -64) & (c[:, 0] < -46.5) & (c[:, 2] > 98) & (c[:, 2] < 111) & (c[:, 1] > 13.3)))
    e = np.array([-57.2, 110.3]); ea, eb = np.array([.785, .62]), np.array([.62, -.785]); B_ = e + ea * 2.4; A_ = B_ + eb * 8.86
    p, T, n, w = frame(e, B_); G.add("ao_brick", plate(sbox(0, 0, w, 12.8), p, T, UP, -n * .4), BR); louvre(p, T, n, 0, w)
    p, T, n, w = frame(B_, A_); G.add("ao_brick", plate(sbox(0, 0, w, 12.8).difference(unary_union([sbox(1.35, 7.25, 1.75, 10.4), sbox(3.1, 7.25, 3.45, 10.4)])), p, T, UP, -n * .4), BR); louvre(p, T, n, 0, w)
    louvre(p - n * .42, T, -n, .1, w); G.add("ao_brick", bx(p, T, n, 3.6, w, 0, 12.8, -.62, -.4), BR); G.add("ao_paint", bx(p, T, n, 2.05, 3.3, 4.4, 5.75, -.5, -.4), (206, 184, 146), plain=True)
    # the railing on the wall's top where it stops at the floor
    for P in (N2, S1[:SI + 1] + [tuple(SE)]):
        for a, b in zip(P[:-1], P[1:]):
            p, T, n, w = frame(a, b)
            if w > .5: G.add("ao_steel", [bx(p, T, n, 0, w, 11.82, 11.88, -.3, -.24), bx(p, T, n, 0, w, 10.85, 10.9, -.3, -.24)] + [bx(p, T, n, x - .012, x + .012, 10.6, 11.85, -.29, -.25) for x in np.arange(.1, w, .24)], (40, 42, 46), plain=True); G.add("ao_paint", bx(p, T, n, 0, w, 10.55, 10.72, -.5, .05), (150, 146, 138), plain=True)
    # the walk's floor out to the wall, the roof over the glazed parts, dark rooms behind the arches
    flat = lambda pts, y, th, col: G.add("ao_paint", plate(SP([(x, z) for x, z in pts]).buffer(0), np.array([0, y, 0.]), np.array([1., 0, 0]), np.array([0, 0, 1.]), UP * -th), col)
    bow = lambda L, a, b, d: [tuple(L.at(x, d, 0)[[0, 2]]) for x in np.linspace(a, b, 12)]; inn = lambda P, r: [tuple(np.array(v) - np.array(v) / np.linalg.norm(v) * r) for v in P]
    flat(inn(N1 + N2[1:], .3) + bow(FS, -.9, 60.2, 7.5) + [tuple(FS0.at(61.5, 12.7)[[0, 2]])], 10.73, .3, (150, 146, 138)); ed = lambda d: tuple(FC0.at(-.1 - .2 * (d - 5.3), d, 0)[[0, 2]]); flat(inn(S1, .3) + [tuple(B_ - ea * .3), tuple(A_ - ea * .3), ed(15.6), ed(7.5)] + bow(FC, -.4, 60.0, 7.5), 10.73, .3, (150, 146, 138))
    s0 = FS.loc(np.array(N1[2]))[0]; roof = inn(N1, .05) + bow(FS, s0, 59.3, 10.6) + [tuple(FS0.at(*q)[[0, 2]]) for q in ((61.4, 12.7), (64.4, 13.9), (65.4, 15.4))] + [(-86.6, -73.3)]; flat(roof, 14.3, .12, (120, 118, 114)); flat(roof, 13.42, .05, (96, 94, 92))
    s1 = FC.loc(np.asarray(SE, float))[0]; roof = inn([tuple(SE)] + S1[SI + 1:], .05) + [tuple(B_), tuple(A_), ed(15.6), ed(10.6)] + bow(FC, -1.0, s1, 10.6); flat(roof, 14.3, .12, (120, 118, 114)); flat(roof, 13.42, .05, (96, 94, 92))
    for P in (N1,):
        for a, b in zip(P[:-1], P[1:]): p, T, n, w = frame(a, b); G.add("ao_paint", bx(p, T, n, 0, w, 0, 10.4, -9.6, -9.5), IN, plain=True)
    p, T, n, w = frame(N1[1], N1[2]); G.add("ao_paint", bx(p, T, n, w - .1, w, 0, 10.4, -9.5, -.5), IN, plain=True)


def palisade(G, L, a, b, d, y0, y1, every=.13, w=.02, col=(52, 60, 74), foot=.06):
    """upright bars between two rails"""
    n = max(2, int(round((b - a) / every)) + 1); S = np.linspace(a, b, n); P, Q = L.at(S, d, y0), L.at(S, d, y1); k = max(1, int(round(1.6 / every)))
    G.add("ao_steel", [beam(p, q, w * (2.2 if i % k == 0 else 1)) for i, (p, q) in enumerate(zip(P, Q))] + [beam(L.at(a, d, y1), L.at(b, d, y1), w * 2.5), beam(L.at(a, d, y0 + foot), L.at(b, d, y0 + foot), w * 1.75)], col)


def side(L, sa, da, sb, db):
    """the upright plane through two plan places of a line: where it starts and its way along (1 = the second place)"""
    O = L.at(sa, da, 0); return O, L.at(sb, db, 0) - O


def pavilion(G):
    """the Bradman pavilion, every height and place measured in the 2026 photo from straight across the ground (bradman_2026), depths from the two photos along the west side"""
    L = FB; T = np.array([L.e[0][0], 0, L.e[0][1]]); N = L.nrm(0); A0, A1 = .45, 46.85
    # ---- the red seats before the ochre wall: nine rows, five stairs, no rails between them
    t = Tier(G, L, -.6, 3.23, 9, .8, .32, lambda d: A0 + .05, lambda d: A1 - .05, RED, [dict(s0=a, s1=a, w=w, sub=2, hoops=False) for a, w in ((1.22, 1.2), (10.95, 1.25), (23.75, 1.3), (36.4, 1.25), (46.03, 1.2))],
             clear=lambda i: [(1.0, 2.35, 0), (21.3, 23.5, 0), (44.6, 46, 0)] if i == 8 else [], tread=TREAD, rise=RISER, step=STEP, pitch=.52); t.floors().sit()
    G.add("ao_paint", L.strip(A0, A1, 6.6, t.y(8), 6.82, t.y(8)), TREAD)
    B = [(.4, 9.48, (4.78,)), (13.27, 22.28, (17.73,)), (26.2, 35.11, (30.4,)), (38.97, 47.5, (43.24,))]; lite = (222, 178, 112)
    for a, b, mid in B:
        band(G, L, a, b, -.95, WALK - .1, 3.26, .3, OCHRE); band(G, L, a - .02, b + .02, -1.02, 3.22, 3.33, .42, lite); G.add("ao_paint", L.strip(a, b, -.66, 3.24, -.58, 3.24), TREAD)
        P = [a + .24, *mid, b - .3]
        for c, w in zip(P, (.24, .26, .3)): G.add("ao_paint", [box(L.at(c, -.8, (WALK + 3.36) / 2), T * w, UP * (3.36 - WALK) / 2, N * .27), box(L.at(c, -.8, 3.4), T * (w + .04), UP * .05, N * .31)], lite)
        for p, q in zip(P[:-1], P[1:]):
            x, y = p + .55, q - .55
            for (x0, y0, x1, y1) in ((x, 2.28, y, 2.34), (x, 2.93, y, 2.99), (x, 2.28, x + .06, 2.99), (y - .06, 2.28, y, 2.99)): band(G, L, x0, x1, -1.0, y0, y1, .06, (182, 136, 76), caps=False)
        palisade(G, L, a + .5, b - .55, -.7, 3.3, 4.1, every=.11, w=.012)
    for s0, kind, txt in ((8.32, "aisle", "208"), (14.43, "aisle", "208"), (21.2, "aisle", "207"), (27.35, "aisle", "207"), (34.06, "aisle", "206"), (40.14, "aisle", "206"), (9.28, "blue", ""), (13.65, "blue", ""), (22.23, "blue", ""), (35.12, "blue", ""), (39.46, "blue", "")): signboard(G, L, s0, -1.09 if kind == "blue" else -.97, 2.75 if kind == "blue" else 2.62, kind, txt, .415, .135)
    signboard(G, L, 17.85, -1.08, 2.68, "plain", "", .2, .27); signboard(G, L, 30.7, -.97, 2.65, "plain", "", .4, .19)
    for (a, b), m in zip(((9.48, 13.27), (22.28, 26.2), (35.11, 38.97)), (11.35, 24.3, 36.95)):      # the brown stairs down to the walk between solid navy balustrades
        n = 9; h = (3.23 - WALK) / n; G.add("ao_paint", [L.strip(a, b, -.6 - .28 * (i + 1), 3.23 - h * (i + 1), -.6 - .28 * i, 3.23 - h * (i + 1)) for i in range(n - 1)], (190, 162, 114)); G.add("ao_paint", [L.strip(a, b, -.6 - .28 * i, 3.23 - h * (i + 1), -.6 - .28 * i, 3.23 - h * i) for i in range(n)], (126, 102, 74))
        for c, k in ((a, 1), (b, -1)): O, U = side(L, c - k * .02, 0, c - k * .02, 1); G.add("ao_paint", plate([(-.55, WALK - .05), (-.55, 3.22)] + [v for i in range(n) for v in ((-.6 - .28 * i, 3.23 - h * i - .01), (-.6 - .28 * i, 3.23 - h * (i + 1) - .01))] + [(-.6 - .28 * (n - 1), WALK - .05)], O, U, UP, T * k * .05), (150, 124, 86), plain=True)
        G.add("ao_steel", [beam(L.at(a, -.62 - .28 * i, 3.235 - h * i), L.at(b, -.62 - .28 * i, 3.235 - h * i), .03) for i in range(n)], (226, 206, 160)); e = -.6 - .28 * (n - 1)
        for c in (a + .1, m, b - .1): O, U = side(L, c, 0, c, 1); G.add("ao_paint", plate([(-.46, 3.32), (-.6, 3.32), (e, WALK + .28), (e - .2, WALK + .28), (e - .2, WALK + 1.05), (e, WALK + 1.12), (-.6, 4.2), (-.46, 4.2)], O - T * .025, U, UP, T * .05), (48, 58, 84), plain=True); G.add("ao_steel", [beam(L.at(c, -.46, 4.24), L.at(c, -.6, 4.24), .05), beam(L.at(c, -.6, 4.24), L.at(c, e - .2, WALK + 1.1), .05), beam(L.at(c, e - .1, WALK), L.at(c, e - .1, WALK + 1.05), .05)], (44, 52, 72))
    for s0, k in ((A0, -1), (A1, 1)):       # the stepped ochre wall up each end with the same navy balustrade on it
        O, U = side(L, s0, 0, s0, 1); G.add("ao_paint", plate([(-.95, WALK - .1), (6.82, WALK - .1), (6.82, 5.85), (-.6, 3.3), (-.95, 3.3)], O, U, UP, T * k * .3), OCHRE); G.add("ao_paint", plate([(-.65, 3.36), (6.8, 5.92), (6.8, 6.94), (-.65, 4.24)], O + T * k * .02, U, UP, T * k * .05), (48, 58, 84), plain=True); G.add("ao_steel", [beam(L.at(s0 + k * .045, -.65, 4.27), L.at(s0 + k * .045, 6.8, 6.97), .055)] + [beam(L.at(s0 + k * .045, d, 3.36 + (d + .65) * .3436), L.at(s0 + k * .045, d, 4.24 + (d + .65) * .3624), .05) for d in np.linspace(-.6, 6.7, 6)], (40, 48, 68))
        for d, y in ((3.1, 4.97), (4.95, 5.55)): G.add("ao_paint", [box(L.at(s0 + k * .27, d, (WALK + y) / 2), T * .16, UP * (y - WALK) / 2, N * .22), box(L.at(s0 + k * .27, d, y + .03), T * .2, UP * .04, N * .26)], lite)
        G.add("ao_paint", plate([(0, WALK - .1), (1, WALK - .1), (1, 9.93), (0, 9.93)], *side(L, s0, 6.82, s0 - k * .28, 9.1), UP, -T * k * .25), (178, 134, 78))
    # ---- the ochre wall: windows and doors are openings, glass and timber set back in them
    y = t.y(8); W = [(2.66, 6.05), (6.26, 9.55), (9.78, 13.09), (13.31, 16.6), (17.8, 21.49), (25.78, 29.62), (30.88, 36.32), (38.89, 44.44)]; D = [(.92, 1.75, 7.88), (22.92, 24.36, 8.9), (37.23, 38.06, 7.92), (45.32, 46.15, 7.92)]
    from shapely.geometry import box as sbox
    from shapely.ops import unary_union
    w = sbox(A0 - .1, WALK, A1 + .1, 9.93).difference(unary_union([sbox(a, 6.84, b, 8.15) for a, b in W] + [sbox(a, y, b, h) for a, b, h in D])); O = L.at(0, 6.8, 0); brown = (128, 66, 40)
    G.add("ao_paint", plate(w, O, T, UP, N * .3), OCHRE)
    for i, (a, b) in enumerate(W):
        G.add("ao_glass", quad(*(L.at(s, 6.98, h) for s, h in ((a, 6.84), (b, 6.84), (b, 8.15), (a, 8.15)))), (124, 168, 168) if i < 4 else (40, 66, 62), plain=True)
        G.add("ao_paint", [box(L.at((a + b) / 2, 6.93, h), T * (b - a) / 2, UP * .035, N * .05) for h in (6.875, 8.115)] + [box(L.at(s, 6.93, 7.495), T * .035, UP * .65, N * .05) for s in (a + .035, b - .035)], brown, plain=True)
        if i < 4: G.add("ao_steel", beam(L.at((a + b) / 2, 6.95, 6.86), L.at((a + b) / 2, 6.95, 8.13), .035), (26, 30, 30))
    for a, b in ((2.35, 16.95), (17.5, 21.85), (25.45, 29.95), (30.55, 36.65), (38.55, 44.8)): G.add("ao_paint", [box(L.at((a + b) / 2, 6.74, 6.76), T * (b - a) / 2, UP * .06, N * .12), box(L.at((a + b) / 2, 6.72, 8.22), T * (b - a) / 2 * .985, UP * .05, N * .14)], (112, 62, 42), plain=True)
    for a, b in ((6.05, 6.26), (9.55, 9.78), (13.09, 13.31)): G.add("ao_paint", [box(L.at(s, 6.76, 7.49), T * .045, UP * .67, N * .06) for s in (a + .03, b - .03)], brown, plain=True)
    for a, b, h in D:
        m = (a + b) / 2; two = b - a > 1.2; top = 8.25 if two else h; G.add("ao_glass", quad(*(L.at(s, 7.0, v) for s, v in ((a, y), (b, y), (b, h), (a, h)))), (70, 92, 88), plain=True)
        G.add("ao_paint", [box(L.at(s, 6.95, (y + h) / 2), T * .06, UP * (h - y) / 2, N * .06) for s in ([a + .06, b - .06] + ([m - .07, m + .07] if two else []))] + [box(L.at(m, 6.95, v), T * (b - a) / 2, UP * g, N * .06) for v, g in ([(y + .14, .14), (h - .06, .06)] + ([(top, .07)] if two else []))], (142, 72, 34), plain=True)
        G.add("ao_paint", [box(L.at(m, 6.97, v), T * (b - a) / 2 - T * .1, UP * .018, N * .03) for v in np.linspace(y + .28, top, 7)[1:-1]], (112, 58, 30), plain=True)
        if two: G.add("ao_paint", [box(L.at(s, 6.72, (y + 9.15) / 2), T * .1, UP * (9.15 - y) / 2, N * .1) for s in (a - .12, b + .12)] + [box(L.at(m, 6.72, 9.05), T * (b - a) / 2 + T * .02, UP * .12, N * .1)], (212, 166, 102), plain=True)
    for m, S in ((1.33, (.6, .7, .8, 1.93, 2.03, 2.13)), (45.73, (44.93, 45.03, 46.4, 46.5, 46.6, 46.7))):   # the fluted strips and the plain panel round the two end doors
        G.add("ao_paint", [tube(L.at(s, 6.8, 7.2), L.at(s, 6.8, 8.62), .032, n=6) for s in S] + [box(L.at(m, 6.78, 8.42), T * .44, UP * .33, N * .04)] + [tube(L.at(m + v, 6.8, 7.95), L.at(m + v, 6.8, 8.07), .03, n=6) for v in np.linspace(-.34, .34, 7)], (206, 160, 96), plain=True)
    G.add("ao_paint", L.strip(A0 - .4, A1 + .4, 4.9, 9.93, 8.0, 9.93), (206, 196, 176)); band(G, L, A0, A1, 6.76, 9.28, 9.34, .08, (206, 160, 96))
    S = np.linspace(.35, 46.75, 5); G.add("ao_paint", [box(L.at((a + b) / 2, 4.72, 9.8), T * (b - a - .06) / 2, UP * .13, N * .18) for a, b in zip(S[:-1], S[1:])], (236, 238, 238), plain=True); G.add("ao_steel", [box(L.at(s, 4.76, 9.8), T * .05, UP * .16, N * .2) for s in S[1:-1]], (44, 46, 48), plain=True)
    # ---- the balcony: cream slab, solid ends with glass on them, the see-through balustrade, the clock
    band(G, L, 0, 47.2, 4.9, 9.93, 10.25, .5, CREAM); band(G, L, 0, 47.2, 4.86, 9.98, 10.05, .06, (238, 236, 228))
    for a, b in ((-.02, 4.7), (42.22, 47.22)):
        band(G, L, a, b, 4.88, 9.93, 11.24, 5.0, CREAM); band(G, L, a, b, 4.84, 10.78, 10.83, .06, (238, 236, 228)); S = np.linspace(a + .1, b - .1, 5)
        clear(G, L.strip(a + .05, b - .05, 5.05, 11.3, 5.05, 12.34)); G.add("ao_steel", [beam(L.at(s, 5.05, 11.24), L.at(s, 5.05, 12.36), .07) for s in S], (44, 54, 74)); G.add("ao_steel", beam(L.at(a + .05, 5.05, 12.37), L.at(b - .05, 5.05, 12.37), .05), (184, 190, 188))
        c = b if a < 1 else a; clear(G, [quad(L.at(c, 5.05, 11.3), L.at(c, 9.7, 11.3), L.at(c, 9.7, 12.5), L.at(c, 5.05, 12.5))]); G.add("ao_steel", [beam(L.at(c, d, 11.24), L.at(c, d, 12.5), .06) for d in (5.05, 7.3, 9.6)], (44, 54, 74))
    palisade(G, L, 4.72, 42.2, 5.0, 10.25, 11.04, every=.1, w=.034, col=(38, 48, 68)); band(G, L, 4.72, 42.2, 5.12, 10.27, 10.62, .05, (48, 44, 58)); band(G, L, 4.72, 42.2, 4.96, 10.78, 10.86, .08, (46, 58, 82))
    H = np.linspace(0, 2 * np.pi, 33)[:-1]; disc = lambda r: [(r * np.cos(x), r * np.sin(x)) for x in H]
    def crest(s, d, h):     # the association's crest: a pale torch on a dark round
        c = L.at(s, d, h); G.add("ao_paint", plate(disc(.36), c, T, UP, N * .03), (62, 74, 92), plain=True)
        G.add("ao_paint", [plate(q, c - N * .025, T, UP, N * .02) for q in ([(-.035, -.26), (.035, -.26), (.035, .02), (-.035, .02)], [(-.14, .0), (0, -.06), (.14, .0), (.18, .2), (.12, .2), (.08, .06), (.035, .05), (.035, .26), (-.035, .26), (-.035, .05), (-.08, .06), (-.12, .2), (-.18, .2)])], (222, 214, 190), plain=True)
    for s in (11.55, 19.9, 27.05, 35.4): crest(s, 4.93, 10.62)
    c = L.at(23.5, 4.8, 10.63); wing = (222, 220, 206)
    for a, b, h0, h1 in ((21.5, 25.4, 10.68, 10.9), (21.2, 25.7, 10.36, 10.6)):
        G.add("ao_paint", box(L.at((a + b) / 2, 4.9, (h0 + h1) / 2), T * (b - a) / 2, UP * (h1 - h0) / 2, N * .05), wing, plain=True); G.add("ao_paint", [box(L.at(x, 4.845, (h0 + h1) / 2), T * .55, UP * .016, N * .01) for x in (a + .75, b - .75)], (40, 40, 42), plain=True)
    G.add("ao_paint", plate(disc(.54), c, T, UP, N * .12), (50, 34, 32), plain=True); G.add("ao_paint", plate(disc(.46), c - N * .02, T, UP, N * .05), (244, 244, 240), plain=True)
    G.add("ao_paint", [beam(c - N * .03 + (T * np.cos(x) + UP * np.sin(x)) * .36, c - N * .03 + (T * np.cos(x) + UP * np.sin(x)) * .43, .022, .01) for x in np.linspace(0, 2 * np.pi, 13)[:-1]] + [beam(c - N * .035, c - N * .035 + (T * math.cos(a) + UP * math.sin(a)) * r, e, .015) for a, r, e in ((2.1, .36, .035), (5.8, .24, .05))], (30, 30, 32), plain=True)
    # its floor in three steps, eight bays of ten seats between black desks with their screens, the timber ledge behind them
    f0, f1, f2 = 10.5, 10.88, 11.28; G.add("ao_paint", [L.strip(4.7, 42.22, 5.0, f0, 6.55, f0), L.strip(4.7, 42.22, 6.55, f1, 7.4, f1), L.strip(4.7, 42.22, 7.4, f2, 10.1, f2)], (150, 148, 142)); G.add("ao_paint", [L.strip(4.7, 42.22, 6.55, f0, 6.55, f1), L.strip(4.7, 42.22, 7.4, f1, 7.4, f2)], (206, 206, 200))
    X = [(6.03, 9.27), (10.46, 13.6), (14.78, 17.93), (19.13, 22.3), (23.93, 27.62), (28.76, 31.95), (33.11, 36.25), (37.44, 40.7)]; Sr = np.linalg.det(np.stack([T, UP, N], 1)) < 0; seat = lambda s, d, h: G.seat(RED, L.at(s, d, h), np.tile(N, (len(s), 1)), np.tile(-T if Sr else T, (len(s), 1)))
    for a, b in X:
        seat(np.linspace(a + .3, b - .3, 6), 6.05, f0); seat(np.linspace(a + .93, b - .93, 4), 6.95, f1)
        G.add("ao_paint", [box(L.at(s, 7.05, f1 + .56), T * .27, UP * .56, N * .24) for s in (a + .28, b - .28)], (24, 26, 30), plain=True)
        for s in (a + .3, b - .3): G.add("ao_paint", box(L.at(s, 7.2, 12.36), T * .19, UP * .125, N * .03), (232, 236, 238), plain=True); G.add("ao_steel", beam(L.at(s, 7.24, 12.0), L.at(s, 7.24, 12.3), .04), (40, 42, 46))
        G.add("ao_timber", box(L.at((a + b) / 2, 7.42, 11.86), T * (b - a - .7) / 2, UP * .025, N * .16), (206, 138, 72)); clear(G, L.strip(a + .4, b - .4, 7.6, 11.9, 7.6, 12.12)); G.add("ao_steel", [beam(L.at(s, 7.5, f2), L.at(s, 7.5, 11.84), .04) for s in np.linspace(a + .9, b - .9, 3)], (190, 194, 192))
    for (_, a), (b, _) in zip(X[:-1], X[1:]):
        m = (a + b) / 2; G.add("ao_paint", [box(L.at(m, d, h), T * .42, UP * .095, N * .15) for d, h in ((6.4, f0 + .095), (7.25, f1 + .1))], (222, 222, 216), plain=True); P = [L.at(m + .45, 6.2, f0), L.at(m + .45, 7.6, f2)]; G.add("ao_steel", [beam(P[0], P[0] + UP * .85, .04), beam(P[1], P[1] + UP * .85, .04), beam(P[0] + UP * .85, P[1] + UP * .85, .045)], (48, 56, 66))
    yl, yt = f2, 13.95; M = [4.05, 5.76, 7.61, 9.43, 11.29, 13.27, 15.26, 17.26, 19.26, 21.26, 23.29, 25.3, 27.32, 29.35, 31.4, 33.43, 35.49, 37.42, 39.33, 41.25, 43.19]
    G.add("ao_glass", L.strip(M[0], M[-1], 10.1, yl, 10.1, yt), (118, 168, 166), plain=True); G.add("ao_steel", [beam(L.at(s, 10.06, yl), L.at(s, 10.06, yt), .05) for s in M] + [beam(L.at(M[0], 10.06, yl + .05), L.at(M[-1], 10.06, yl + .05), .09)], (30, 36, 36))
    for a, b in ((3.1, M[0]), (M[-1], 44.15)): band(G, L, a, b, 9.5, 11.24, 14.07, .9, (118, 62, 42))
    band(G, L, 3.1, 44.15, 9.4, yt, 14.07, .8, (92, 52, 42)); band(G, L, 2.9, 44.3, 9.15, 14.07, 14.37, .8, (52, 62, 84)); G.add("ao_paint", [tube(L.at(s, 8.0, 11.24), L.at(s, 8.0, 14.37), .15, n=10) for s in (2.84, 44.4)], (232, 234, 232), plain=True); G.add("ao_paint", L.strip(3.1, 44.15, 9.15, 14.07, 10.2, 14.07), (92, 52, 42))
    # ---- the upper red seats: the name on the sill, low bank, cross walk with its two ways in, high bank, the broadcast place in the middle
    band(G, L, 1.55, 45.3, 9.0, 14.37, 14.68, .6, CREAM); palisade(G, L, 3.35, 43.45, 9.05, 14.68, 15.36, every=.11, w=.024, col=(50, 58, 76))
    for a, b in ((1.55, 3.33), (43.47, 45.3)): band(G, L, a, b, 9.0, 14.37, 15.38, .5, CREAM)
    letters(G, L, "SIR DONALD BRADMAN PAVILION", 11.66, 34.94, 14.4, .8, 8.93, col=(82, 100, 114))
    for s in (6.08, 15.38, 23.17, 31.06, 40.63): crest(s, 8.99, 15.03)
    lo, hi = lambda d: float(np.interp(d, (9.5, 15.6, 21.5), (1.62, .45, .8))), lambda d: float(np.interp(d, (9.5, 15.6, 21.5), (45.15, 45.95, 45.75)))
    C1, C2 = (6.6, 20.55), (25.65, 40.2); P0, P1 = 20.55, 25.35
    def gone(i):
        return {6: [(7.75, 19.25, 0), (26.65, 38.35, 0)], 7: [C1, C2, (20.5, 21.25, 0), (24.75, 25.7, 0)], 8: [C1, C2, (20.5, 21.25, 0), (24.75, 25.7, 0)]}.get(i, [(P0, P1)] + ([(12.25, 16.75, 0), (29.15, 33.65, 0)] if i < 14 else []) if i >= 9 else [])
    up = [dict(s0=s0, s1=s1, w=w, a=0, b=7, sub=2, hoops=True, side=(-1, 1)) for s0, s1, w in ((9.2, 7.5, 1.3), (18.7, 18.35, 1.28), (27.32, 27.7, 1.4), (37.28, 38.35, 1.25))] + [dict(s0=s0, s1=s1, w=w, a=9, sub=2, hoops=True, side=(-1, 1)) for s0, s1, w in ((8.16, 6.76, 1.15), (19.98, 19.98, 1.1), (26.35, 26.35, 1.25), (38.75, 39.87, 1.35))]
    DD = [dict(s=14.5, w=3.7, r0=6, r1=14), dict(s=31.4, w=3.7, r0=6, r1=14)]
    q = Tier(G, L, 9.5, 14.9, 15, .8, .405, lo, hi, RED, up, DD, clear=gone, tread=TREAD, rise=RISER, step=STEP, pitch=.5); q.fwd = {6: .1, 14: .07}; q.floors().sit().hoops(col=(40, 46, 58)); G.add("ao_paint", L.strip(1.6, 45.2, 9.05, 14.9, 9.5, 14.9), TREAD)
    y6, yc, y9, d7, d9 = q.y(6), 18.2, q.y(9), q.d(7), q.d(9); wall_ = (208, 200, 180)
    for (c0, c1), dr, (l1, l0), (r0, r1) in ((C1, DD[0], (10.05, 11.15), (16.75, 17.85)), (C2, DD[1], (27.65, 28.75), (34.7, 35.8))):
        a, b = dr["s"] - dr["w"] / 2, dr["s"] + dr["w"] / 2
        for u, v in ((c0, l1), (r1, c1)):
            G.add("ao_paint", L.strip(u, v, d7, yc, d9, yc), TREAD); band(G, L, u, v, d7 - .12, y6 - .05, yc + .06, .12, wall_); palisade(G, L, u + .05, v - .05, d7 - .05, yc + .06, yc + .98, every=.14, w=.018)
        for u, v in ((l0, a), (b, r0)): G.add("ao_paint", L.strip(u, v, d7, y6, d9, y6), TREAD)
        for u, v in ((l1, l0), (r1, r0)):       # five steps along the wall from the way in up to the cross walk
            E = np.linspace(u, v, 6); h = (yc - y6) / 5
            for i in range(5): x0, x1 = sorted((E[i], E[i + 1])); G.add("ao_paint", box(L.at((x0 + x1) / 2, (d7 + d9) / 2, (y6 + yc - h * i) / 2), T * (x1 - x0) / 2, UP * (yc - h * i - y6) / 2, N * (d9 - d7) / 2), STEP)
            G.add("ao_steel", [beam(L.at(u, d7, yc), L.at(u, d7, yc + .95), .045), beam(L.at(v, d7, y6), L.at(v, d7, y6 + .95), .045), beam(L.at(u, d7, yc + .95), L.at(v, d7, y6 + .95), .045)], (52, 60, 74))
        for u, v in ((c0, a), (b, c1)): G.add("ao_paint", L.strip(u, v, d9, y6 - .05, d9, y9), wall_)
        # the way in: grey cheeks falling to pale posts, the insurer's sign between two white channels, the passage behind
        db, dt = q.d(10), q.d(14); y1, y2 = 19.42, 20.86; gc = (158, 158, 154); G.add("ao_paint", [L.strip(a, b, q.d(6), y6, dt + 3, y6)], (150, 146, 138)); m = (a + b) / 2
        for s, k in ((a, -1), (b, 1)):
            O, U = side(L, s, 0, s, 1); G.add("ao_paint", plate([(15.0, y6 - .1), (dt + .05, y6 - .1), (dt + .05, y2), (db + .3, y2), (15.0, 19.35)], O, U, UP, T * k * .22), gc, plain=True); G.add("ao_paint", box(L.at(s + k * .1, 14.95, (y6 + 19.4) / 2), T * .16, UP * (19.4 - y6) / 2, N * .06), (208, 202, 188), plain=True); G.add("ao_paint", quad(*(L.at(s, d, h) for d, h in ((dt, y6), (dt + 3, y6), (dt + 3, y1), (dt, y1)))), DARK)
            for z0, z1 in ((s, s - k * .4),): G.add("ao_paint", box(L.at((z0 + z1) / 2, db + .15, (y6 + y2) / 2), T * abs(z1 - z0) / 2, UP * (y2 - y6) / 2, N * .1), gc, plain=True)
        G.add("ao_paint", plate([(-b + m, y1), (b - m, y1), (b - m, y2), (-b + m, y2)], L.at(m, db + .05, 0), T, UP, N * .2), gc, plain=True); G.add("ao_paint", [L.strip(a, b, db, y2 - .05, dt + .1, y2 - .05), L.strip(a, b, db + .1, y1, dt + 3, y1)], (120, 120, 118)); G.add("ao_paint", L.strip(a, b, dt + 3, y6, dt + 3, y1), (26, 26, 28))
        c = L.at(m, db, 0); TT = T if T @ (L.at(m + 1, 0) - L.at(m, 0)) > 0 else -T; G.add("ao_paint", [box(c + UP * h, T * 1.46, UP * .055, N * .1) for h in (19.92, 20.78)], (228, 228, 224), plain=True); G.add("ao_paint", plate([(-1.42, 19.97), (1.42, 19.97), (1.42, 20.73), (-1.42, 20.73)], c - N * .03, T, UP, N * .03), (32, 62, 150), plain=True)
        for tx, x0, x1, h, z in (("NRMA", -.8, -.05, 20.32, .19), ("INSURANCE", -.66, -.18, 20.14, .07), ("A Help", .1, .62, 20.4, .15), ("Company", .1, .82, 20.18, .15)): letters(G, L, tx, m + x0, m + x1, h, z, db - .035, col=(240, 242, 244), th=.015)
    G.add("ao_paint", [L.strip(P0, P1, d9, 20.76, 21.55, 20.76), L.strip(P0, P1, d9, y9 - .4, d9, 19.45)], (92, 90, 88)); band(G, L, P0, P1, d9 - .04, 19.45, 20.76, .04, (40, 42, 46)); O = [side(L, s, 0, s, 1) for s in (P0, P1)]
    for (o, u), s in zip(O, (P0, P1)): G.add("ao_paint", plate([(d9, y9 - .4), (21.5, q.y(14) - .4), (21.5, 20.76), (d9, 20.76)], o, u, UP, T * (.03 if s == P0 else -.03)), (52, 54, 58), plain=True); G.add("ao_steel", [beam(L.at(s, d, 20.76), L.at(s, d, 21.66), .045) for d in (d9, 18.3, 19.9, 21.4)] + [beam(L.at(s, d9, 21.66), L.at(s, 21.4, 21.66), .045)], (40, 44, 50))
    palisade(G, L, P0, P1, d9, 20.76, 21.66, every=.16, w=.018, col=(40, 44, 50))
    # the sloping end walls: a cream raker beside the low rows, ribbed grey panels beside the high ones; the walls behind the last row
    pan, rib = (150, 156, 150), (214, 212, 196)
    for f, k in ((lo, -1), (hi, 1)):
        o, u = side(L, f(9.0), 9.0, f(15.6), 15.6); G.add("ao_paint", plate([(0, 14.37), (0, 15.4), (1.06, 19.85), (1.06, 17.7), (.12, 14.37)], o, u, UP, T * k * .35), BEIGE, plain=True); G.add("ao_steel", beam(o + UP * 15.5, o + u * 1.06 + UP * 19.95, .05), (56, 60, 66))
        o, u = side(L, f(15.6), 15.9, f(21.5), 21.5); z = lambda v: 19.85 + 4.0 * v; G.add("ao_paint", plate([(0, 17.7), (0, z(0)), (1, z(1)), (1, 19.6)], o, u, UP, T * k * .16), pan, plain=True)
        G.add("ao_steel", [beam(o + u * v + UP * (18.0 + 1.9 * v) - T * k * .03, o + u * v + UP * z(v) - T * k * .03, .07) for v in np.linspace(.04, .98, 8)] + [beam(o + UP * z(0) + T * k * .08, o + u + UP * z(1) + T * k * .08, .24, .09)], rib)
    yb = q.y(14); d = 21.5; band(G, L, 5.5, 41.2, d, yb - .3, 22.87, .3, (206, 206, 200)); G.add("ao_steel", [beam(L.at(5.5, d - .005, 22.2), L.at(41.2, d - .005, 22.2), .022)] + [beam(L.at(s, d - .005, yb), L.at(s, d - .005, 22.87), .022) for s in np.arange(6.6, 41, 2.7)], (96, 98, 98))
    for a, b, S in ((41.2, 45.8, (41.25, 42.4, 43.55, 44.7, 45.65)), (.75, 2.7, (.9, 1.75, 2.62))): band(G, L, a, b, d, yb - .3, 23.8, .2, pan); G.add("ao_steel", [beam(L.at(s, d - .03, yb), L.at(s, d - .03, 23.8), .07) for s in S] + [beam(L.at(a, d + .05, 23.84), L.at(b, d + .05, 23.84), .24, .09)], rib)
    n = 7; h = (22.2 - yb) / n; G.add("ao_paint", [v for i in range(n) for v in (L.strip(2.7, 5.5, d + .26 * i, yb + h * i, d + .26 * i, yb + h * (i + 1)), L.strip(2.7, 5.5, d + .26 * i, yb + h * (i + 1), d + .26 * (i + 1) + (3 if i == n - 1 else 0), yb + h * (i + 1)))], (178, 176, 168)); G.add("ao_glass", L.strip(2.7, 5.5, d + 3.4, 22.2, d + 3.4, 25.0), (30, 40, 42), plain=True)
    G.add("ao_steel", [beam(L.at(s, d + 3.36, 22.2), L.at(s, d + 3.36, 25.0), .08) for s in (2.75, 3.65, 4.5, 5.45)], (60, 64, 66)); G.add("ao_steel", [beam(L.at(s, x, h0), L.at(s, x, h0 + .95), .05) for s in (4.4,) for x, h0 in ((d, yb), (d + 1.8, 22.2))] + [beam(L.at(4.4, d, yb + .95), L.at(4.4, d + 1.8, 23.15), .05)], (52, 60, 74)); G.add("ao_paint", [quad(*(L.at(s, x, v) for x, v in ((d, yb), (d + 3.4, yb), (d + 3.4, 25.0), (d, 23.8 if s < 3 else 22.87)))) for s in (2.7, 5.5)], pan, plain=True)
    S = np.linspace(5.5, 41.45, 15); top = 25.2 + 2.0 * arc((S - 5.5) / 35.95); G.add("ao_paint", L.strip(5.5, 41.45, d, 22.87, 23.1, 22.87), (206, 206, 200))
    for i in range(14):
        O = L.at(S[i], 23.0, 0); U = L.at(S[i + 1], 23.0, 0) - O; G.add("ao_glass", plate([(0, 22.87), (1, 22.87), (1, top[i + 1]), (0, top[i])], O, U, UP, N * .12), (34, 62, 52)); G.add("ao_steel", [beam(L.at(S[i], 22.96, 22.87), L.at(S[i], 22.96, top[i]), .08), beam(L.at(S[i], 22.9, top[i] + .1), L.at(S[i + 1], 22.9, top[i + 1] + .1), .4, .3)], (120, 124, 122))
        G.add("ao_paint", quad(L.at(S[i], 23.0, top[i] + .2), L.at(S[i + 1], 23.0, top[i + 1] + .2), L.at(S[i + 1], 31, top[i + 1]), L.at(S[i], 31, top[i])), BEIGE, plain=True)
    G.add("ao_paint", [quad(L.at(s, 23, 22.85), L.at(s, 31, 22.85), L.at(s, 31, 25.1), L.at(s, 23, 25.2)) for s in (5.5, 41.45)], BEIGE, plain=True)
    band(G, L, 2.5, 44.6, 31, 9.5, 25.3, .3, (196, 188, 170)); G.add("ao_paint", [L.strip(-.4, 47.6, 9.8, 9.94, 31, 9.94)], DARK)
    # the two tree columns at the pavilion's corners and the flagpoles behind the front nodes
    for j, sc in ((2, -1.65), (3, 47.67)):
        F, B = np.array(WF[j], float), np.array(WB[j], float); c = L.at(sc, 15.7, 0); tree(G, [c[0], 19.1, c[2]], F, B, T, 2.1, ve=.87, nv=.89, low=.45)
        w = .68; G.add("ao_paint", [box(c + UP * 18.86, T * (w + .05), UP * .2, N * (w + .05))], (196, 194, 186), plain=True); G.add("ao_paint", [box(c + T * v + UP * 18.86 + N * u, T * .035, UP * .19, N * .1) for v in np.linspace(-w + .1, w - .1, 6) for u in (-w - .1, w + .1)], (226, 224, 214), plain=True)
        G.add("ao_steel", tube(c - T * (w + .12) + UP * 19.34, c + T * (w + .12) + UP * 19.34, .26, n=12), (222, 218, 206)); G.add("ao_paint", box(c + UP * 18.28 - N * .62, T * .34, UP * .06, N * .1), (222, 218, 206), plain=True)
        for (u, y), e in ((((.72, 19.0), (.42, 15.3, 19.95)), ((-.72, 19.0), (-2.75, 15.0, 19.15)), ((.3, 18.26), (.55, 14.0, 17.3)), ((-.3, 18.26), (-2.3, 14.0, 17.9))) if j == 2 else (((-.72, 19.0), (46.15, 15.0, 19.15)), ((.72, 19.05), (49.35, 15.2, 19.7)), ((-.3, 18.22), (46.2, 14.0, 17.55)), ((.3, 18.22), (49.2, 14.0, 17.3)))):
            a, b = c + T * u + UP * y - N * (.55 if y < 18.5 else 0), L.at(*e); G.add("ao_steel", [tube(a, a + (b - a) * .12, .07, .125, 8), tube(a + (b - a) * .12, a + (b - a) * .88, .125, n=8), tube(a + (b - a) * .88, b, .125, .07, 8)], (222, 218, 206))
    gaps(G, L, T, N)
    for x, z in ((-103.6, 45.8), (-115.7, 1.05)): G.add("ao_steel", tube([x, 23.8, z], [x, 35.2, z], .11, .11, 10), (150, 150, 150)); G.add("ao_steel", [tube([x, 35.2, z], [x, 45.1, z], .11, .075, 10), tube([x, 45.1, z], [x, 45.2, z], .13, n=8)], (232, 232, 230))
    flag(G, np.array([-103.6, 44.6, 45.8])); c = np.array([-115.7, 44.9, 1.05]); y = np.linspace(0, 1, 9); k = np.array([.12, .3, .42, .5, .46, .5, .42, .25, .06]); G.add("ao_paint", grid(np.stack([c + np.array([0, -4.1, .1]) * y[:, None], c + np.stack([.12 * np.sin(y * 9), -.1 - 3.9 * y, .1 + k * .5], 1), c + np.stack([-.1 * np.sin(y * 7), -.2 - 3.9 * y, .1 + k], 1)])), (226, 228, 234), plain=True)
    recess(G, L, T, N)


def flag(G, c, w=3.15, h=1.75):
    """the national flag on the southern pole, hanging away from it on a light wind"""
    P = lambda a, b, o=0.: c + np.stack([.14 * np.sin(np.asarray(a) * 7 + .6) + o, -1.95 * np.asarray(a) ** 1.25 - np.asarray(b) * h * (1 - .4 * np.asarray(a)), .1 + w * np.asarray(a) * (.86 + .1 * np.asarray(b))], -1)
    q = np.linspace(0, 1, 13); G.add("ao_paint", grid(np.stack([P(q, 0 * q + b) for b in (0, .5, 1)])), (22, 30, 88), plain=True)

    def bar(a0, b0, a1, b1, t, col, k):
        u = np.linspace(0, 1, 5); d = np.array([(b1 - b0) * h, -(a1 - a0) * w]); d = d / np.linalg.norm(d) * t / 2; A, B = a0 + (a1 - a0) * u, b0 + (b1 - b0) * u; f = lambda z: (np.clip(A + d[0] / w * z, 0, .5), np.clip(B + d[1] / h * z, 0, .5))
        for o in (-k, k): G.add("ao_paint", grid(np.stack([P(*f(-1), o), P(*f(1), o)])), col, plain=True)
    W, R = (236, 236, 238), (190, 22, 44)
    for z in ((0, 0, .5, .5), (0, .5, .5, 0)): bar(*z, .17, W, .012); bar(*z, .06, R, .016)
    for z in ((.25, 0, .25, .5), (0, .25, .5, .25)): bar(*z, .29, W, .02); bar(*z, .17, R, .024)
    for a, b, r in ((.25, .76, .26), (.75, .17, .125), (.75, .83, .125), (.625, .44, .125), (.86, .37, .125), (.8, .54, .075)):
        t = np.linspace(0, 2 * math.pi, 15); e = np.where(np.arange(15) % 2 == 0, r, r * .45); C = np.stack([a + e * np.sin(t) / w, b - e * np.cos(t) / h], 1)
        for o in (-.014, .014): V = P(C[:, 0], C[:, 1], o); m = P(a, b, o); G.add("ao_paint", np.stack([np.stack([m, V[i], V[i + 1]]) for i in range(14)]), W, plain=True)


def gaps(G, L, T, N):
    """what closes the two slots behind the columns beside the pavilion: a dark wall, three courses of pale panels, the dark way with its stair and doors under them"""
    d = 18.5; dw, pan = (84, 82, 78), (206, 200, 182); dk = (40, 40, 42); wl = (92, 86, 78)
    for a, b, e, f in ((-5.2, 4.0, -3.1, .55), (45.4, 53.2, 46.05, 50.7)):
        for y0, y1 in ((15.65, 16.2), (16.23, 16.78), (16.81, 17.35)): band(G, L, a, b, d, y0, y1, .18, pan)
        band(G, L, a, b, d + .05, 15.6, 17.35, .16, (120, 116, 106)); G.add("ao_steel", [beam(L.at(s, d - .005, 15.65), L.at(s, d - .005, 17.35), .02) for s in np.arange(a + 1.4, b, 3.4)], (120, 116, 106))
        G.add("ao_steel", [beam(L.at(e, d + .3, 20.75 + h), L.at(f, d + .3, 20.75 + h), .04) for h in (.5, .95)] + [beam(L.at(s, d + .3, 20.7), L.at(s, d + .3, 21.7), .045) for s in np.arange(e + .1, f, 1.1)], (150, 152, 150))
    band(G, L, -3.1, .55, d + .04, 17.35, 20.75, .3, dw); band(G, L, -5.2, 4.0, d + 1.5, 9.94, 15.65, .2, dk); G.add("ao_paint", L.strip(-5.2, 4.0, d, 15.63, d + 1.6, 15.63), dk)
    band(G, L, 46.05, 50.7, d + .04, 19.1, 20.75, .3, dw); band(G, L, 46.05, 49.85, d + .6, 17.35, 19.1, .2, dw); band(G, L, 50.5, 50.7, d + .6, 17.35, 19.1, .2, dw); palisade(G, L, 45.4, 53.2, d + .1, 17.4, 18.5, every=.15, w=.022, col=(44, 48, 56))
    # the north way: a grey wall with a frosted pane, a stair climbing away to the light, grey doors
    y0 = 9.94; band(G, L, 45.4, 48.2, d - .4, y0, 15.63, .2, (96, 96, 92)); G.add("ao_glass", box(L.at(47.2, d - .45, 12.85), T * .75, UP * .72, N * .03), (134, 140, 138), plain=True); band(G, L, 48.2, 49.7, d + 1.6, y0, 15.63, .2, dk)
    n = 14; y1 = 13.9; h = (y1 - 11.6) / n; G.add("ao_paint", [L.strip(49.7, 51.0, d - .4 + .28 * i, 11.6 + h * (i + 1), d - .12 + .28 * i, 11.6 + h * (i + 1)) for i in range(n)], (150, 146, 138)); G.add("ao_paint", [L.strip(49.7, 51.0, d - .4 + .28 * i, 11.6 + h * i, d - .4 + .28 * i, 11.6 + h * (i + 1)) for i in range(n)], (52, 50, 48))
    G.add("ao_paint", [quad(*(L.at(s, q, v) for q, v in ((d - .4, y0), (d + 5, y0), (d + 5, 15.7), (d - .4, 15.7)))) for s in (49.7, 51.0)], wl); G.add("ao_paint", [L.strip(49.7, 51.0, d + 3.5, y1, d + 5, y1), L.strip(49.7, 51.0, d + 5, y1, d + 5, 15.7)], (150, 144, 130)); G.add("ao_lamp", box(L.at(50.35, d + 3.2, 15.3), T * .12, UP * .3, N * .12), (255, 246, 214), plain=True); G.add("ao_paint", L.strip(49.7, 51.0, d - .4, y0, d - .4, 11.6), dk)
    G.add("ao_steel", [beam(L.at(50.9, d - .4, 12.6), L.at(50.9, d + 3.5, 14.9), .05), beam(L.at(49.8, d - .4, 12.6), L.at(49.8, d + 3.5, 14.9), .05)], (120, 122, 122)); band(G, L, 51.0, 53.2, d - .4, y0, 15.63, .2, dk); G.add("ao_paint", [box(L.at(51.65, d - .47, 11.75), T * .62, UP * 1.75, N * .05)], (88, 96, 108), plain=True); G.add("ao_steel", [beam(L.at(s, d - .54, y0), L.at(s, d - .54, 13.5), .05) for s in (51.03, 51.65, 52.27)] + [beam(L.at(51.03, d - .54, 13.5), L.at(52.27, d - .54, 13.5), .05), beam(L.at(51.55, d - .56, 11.6), L.at(51.55, d - .56, 12.4), .04)], (54, 60, 70))
    G.add("ao_steel", [tube(L.at(1.7, 8.0, 11.24), L.at(1.7, 8.0, 11.5), .2, .17, 10), tube(L.at(1.7, 8.0, 11.35), L.at(1.15, 8.2, 14.4), .13, .24, 10), tube(L.at(1.72, 8.1, 11.35), L.at(1.95, 9.0, 14.4), .12, .19, 10), tube(L.at(1.75, 8.1, 11.35), L.at(2.7, 9.2, 14.4), .11, .16, 10)], (222, 218, 206))      # the branching prop under the pavilion's south end


def recess(G, L, T, N):
    """the two bays between the pavilion and the stands beside it: a floor level with the walk, the long picture behind glass over a cream beam, the doors and the stair behind"""
    from shapely.geometry import Polygon
    S = np.arange(300.0, 392.0, 1.0); W = Polygon([tuple(p[[0, 2]]) for p in RING.at(S, 17.5)] + [tuple(p[[0, 2]]) for p in RING.at(S[::-1], 4)]); pt = lambda s, d: tuple(L.at(s, d)[[0, 2]])
    for a, b, back in ((-7.0, .75, 9.1), (46.5, 55.5, 9.1), (51.0, 54.4, 13.2)):
        f = Polygon([pt(a, -5), pt(b, -5), pt(b, back), pt(a, back)]).difference(W); G.add("ao_paint", plate(f, np.array([0, WALK - .03, 0.]), np.array([1., 0, 0]), np.array([0, 0, 1.]), UP * .03), (184, 172, 158))
    band(G, L, .1, .55, 8.0, WALK - .1, 9.95, .3, (62, 58, 54))
    for a, b, fr, sky in ((-6.6, .2, (-5.45, -3.3, -1.0, .15), .72), (47.05, 54.1, (47.15, 48.5, 51.9, 53.3), .86)):
        y0, y1 = 6.15, 8.85; m0, m1 = fr[0], fr[-1]; yy = [y0, y0 + (y1 - y0) * (sky - .2), y0 + (y1 - y0) * (sky - .06), y0 + (y1 - y0) * sky, y1]
        for p, q, c in zip(yy[:-1], yy[1:], ((122, 126, 124), (92, 96, 94), (64, 68, 66), (188, 194, 194))): G.add("ao_glass", L.strip(m0, m1, 8.0, p, 8.0, q), c, plain=True)      # the crowd picture's own tones, no picture
        G.add("ao_steel", [beam(L.at(s, 7.96, y0), L.at(s, 7.96, y1), .1) for s in fr] + [beam(L.at(m0, 7.96, v), L.at(m1, 7.96, v), .08) for v in (y0, y1)], (28, 30, 32)); band(G, L, a, b, 7.95, y1, 9.95 if a < 0 else 11.7, .3, (212, 212, 206) if a < 0 else (222, 212, 192)); band(G, L, a, m0, 7.95, y0, y1, .3, (60, 64, 64))
        band(G, L, a, b, 7.9, 4.9, y0, .5, (210, 200, 180)); band(G, L, a, b, 8.0, 4.5, 4.9, .5, (98, 76, 58)); G.add("ao_paint", L.strip(a, b, 8.0, 4.5, 13.2, 4.5), DARK)
    dk = (52, 48, 46); steel = (150, 156, 162)
    for a, b in ((-7.0, -2.75), (-1.68, -1.6), (.2, .9)): band(G, L, a, b, 9.0, WALK, 4.5, .15, dk)
    G.add("ao_paint", [quad(*(L.at(s, d, h) for d, h in ((9.0, WALK), (12, WALK), (12, 4.5), (9.0, 4.5)))) for s in (-2.75, -1.68)] + [L.strip(-2.75, -1.68, 12, WALK, 12, 4.5)], (34, 32, 32)); G.add("ao_paint", L.strip(-2.75, -1.68, 9, WALK, 12, WALK), (120, 114, 108))
    a, b = -1.6, .2; G.add("ao_steel", [box(L.at(s, 9.0, (WALK + 4.5) / 2), T * .08, UP * (4.5 - WALK) / 2, N * .08) for s in (a + .08, b - .16)] + [box(L.at((a + b) / 2, 9.0, 4.42), T * (b - a) / 2, UP * .08, N * .08), box(L.at((a + b) / 2, 9.0, 3.98), T * (b - a) / 2, UP * .05, N * .08)], steel); G.add("ao_paint", box(L.at((a + b) / 2, 9.03, (WALK + 3.95) / 2), T * ((b - a) / 2 - .15), UP * (3.95 - WALK) / 2, N * .04), (122, 116, 108), plain=True); G.add("ao_paint", box(L.at((a + b) / 2, 9.05, 4.18), T * ((b - a) / 2 - .15), UP * .16, N * .04), (56, 62, 72), plain=True); G.add("ao_steel", box(L.at(a + .3, 8.96, 2.75), T * .05, UP * .09, N * .04), (30, 32, 36))
    band(G, L, 46.9, 50.8, 9.0, WALK, 4.5, .15, dk); band(G, L, 50.8, 52.62, 8.9, WALK, 3.92, .15, (104, 50, 30), "ao_paint"); band(G, L, 50.8, 54.4, 8.95, 3.92, 4.5, .15, dk); G.add("ao_steel", [beam(L.at(s, 8.88, WALK), L.at(s, 8.88, 3.9), .04) for s in (50.85, 51.7, 52.58)], (70, 34, 22))
    O, U = side(L, 52.62, 8.8, 52.62, 13.0); G.add("ao_paint", plate([(0, WALK), (1, WALK), (1, 4.5), (.45, 4.5), (0, 3.42)], O, U, UP, T * .24), (222, 200, 158), plain=True)
    n = 15; h = (4.5 - WALK) / n; G.add("ao_paint", [L.strip(52.86, 54.0, 9.0 + .27 * i, WALK + h * i, 9.0 + .27 * i, WALK + h * (i + 1)) for i in range(n)], (60, 58, 56)); G.add("ao_paint", [L.strip(52.86, 54.0, 9.0 + .27 * i, WALK + h * (i + 1), 9.27 + .27 * i, WALK + h * (i + 1)) for i in range(n)], (150, 148, 142)); band(G, L, 54.0, 55.4, 8.9, WALK, 4.5, .2, dk); G.add("ao_paint", [quad(*(L.at(54.0, d, v) for d, v in ((9.0, WALK), (13.2, WALK), (13.2, 4.6), (9.0, 4.6))))], dk)


W_EDGE = ((0, .1, .25, .4, .55, .7, .85, .95, 1), (0, .25, 1.3, 2.35, 2.3, 1.7, .7, .1, -.3), (0, .55, 1.7, 2.35, 2.2, 1.75, .85, .25, 0))
TIP = ((0, .1, .25, .4, .55, .7, .85, .95, 1), (0, -.3, .72, 2.6, 3.05, 2.85, 2.15, 1.25, .15), (0, .4, 1.7, 2.45, 2.57, 1.9, .75, .25, 0))
E_EDGE = ((0, .1, .25, .35, .5, .6, .75, .9, 1), (0, .15, .5, .85, 1.5, 2.05, 3.3, 4.4, 4.9), (0, .85, 2.0, 2.65, 3.5, 3.8, 3.6, 2.3, 1.1))


def west(G):
    with G.roof(): bays(G, WF, WB, (2.2, 2.14, 3.0, 2.4, 2.5), (2.4, 2.5, 2.9, 2.4, 2.4), (1.6, 1.8, 2.6, 1.7, 1.7), (3, 3, 3.5, 3, 3), ((9, 6), (9, 6), (12, 6), (9, 6), (9, 6)), False, (W_EDGE, 1.0), rail=True, first=(TIP, 1.0))
    for j in (0, 5):
        F, B = np.array(WF[j], float), np.array(WB[j], float); t = (F - np.array(WF[1 if j == 0 else 4])) * [1, 0, 1]; t /= np.linalg.norm(t); c = F + (B - F) * .62; X = F + (B - F) * .52 + t * (.5 + (2.95 if j == 0 else 2.3)) + UP * (2.4 if j == 0 else 2.15); tree(G, [-54.8, 18.9, 107.6] if j == 0 else [-91.3, 18.8, -74.35], F, B, t, 9.0 if j == 0 else 14.3, sides=(-1,), canopy=X, ve=.87, nv=.89, low=.45)
    cj = [np.array(WF[j]) + (np.array(WB[j]) - np.array(WF[j])) * .62 for j in (0, 2, 3)]; cj = [(-54.8, 107.6)] + [(c[0], c[2]) for c in cj[1:]] + [(-91.3, -74.35)]
    west_upper(G, FC, "CHAPPELL STAND", [(5.25, 4.7), (15.95, 15.35), (42.9, 42.25), (53.8, 53.35)], [(10.59, 3.6, 17.1), (29.1, 23.8, 34.4), (48.15, 41.5, 54.5)], (7.5, 13.65, 29.1, 45.0, 51.25), ((0, -1.6, .35), (59.2, 59.6, 57.6)), 28.95, dict(led=(0, 15.1, 44.0, 59.4), s=(23.4, 35.75)), 1, cj[:2])
    west_upper(G, FS, "SIR EDWIN SMITH STAND", [(5.55, 4.85), (16.2, 16.1), (43.23, 43.34), (53.95, 54.48)], [(10.65, 4.3, 16.9), (29.69, 24.4, 34.85), (48.74, 41.7, 55.55)], (7.75, 13.9, 29.69, 45.55, 51.7), ((0, -1.1, .55), (59.5, 60.4, 59.25)), 29.6, dict(led=(0, 15.25, 44.25, 59.5), s=(21.0, 38.5)), 4, cj[2:])
    west_lower(G, FS, "smith", 2.97, .21, 14, (-4.35, 4.5, 2.05, 4.22), (-4.35, 64.38, 7.0, 65.09), [(13.1, 13.55), (20.08, 20.35), (32.66, 32.95), (45.31, 45.53), (57.91, 58.15)], (26.66, 39.29),
               [(7.02, 8.51, 11.51), (21.21, 19.24, 16.48), (31.87, 33.76, 36.46), (46.24, 44.29, 41.52), (56.94, 58.64, 61.33)], [(7.02, 21.21), (31.87, 46.24), (56.94, 70)], (56.35, 59.85), [(12, 42.45, 44.8), (12, 46.25, 47.1)],
               [(14.24, 19.6), (21.08, 26.25), (27.05, 32.2), (33.7, 38.88), (39.7, 42.35)], (4.22, 11.93), [13.1 + .0, 19.7, 26.3, 32.9, 39.6, 46.2, 52.8], (-.3, 2.04), (7.95, 14.02, 20.43, 26.6, 32.85, 39.07, 45.38, 51.6, 57.82),
               [(11.88, "blue", ""), (12.7, "row", "204"), (15.4, "aisle", "203"), (16.2, "blue", ""), (36.92, "blue", ""), (37.72, "aisle", "202"), (40.44, "aisle", "201"), (41.25, "blue", ""), (62.3, "blue", ""), (63.15, "aisle", "200")])
    west_lower(G, FC, "chappell", 3.11, .22, 13, (-4.35, -4.72, 7.0, -6.26), (-4.35, 55.2, 2.05, 54.47), [(.62, 1.34), (13.19, 13.81), (25.64, 26.32), (38.5, 38.87), (45.26, 46.31)], (),
               [(2.5, .51, -1.74), (13.14, 14.82, 17.44), (27.26, 25.43, 22.72), (37.93, 39.84, 42.51), (52.49, 50.55, 47.53)], [(-20, 2.7), (13.14, 27.26), (37.93, 52.49)], (-1.0, 2.6), [(12, 35.06, 38.17)],
               (), (47.04, 54.6), [6.1, 12.7, 19.3, 25.9, 32.5, 39.1, 45.8], (59.0, 2.04), (1.95, 7.88, 14.23, 20.1, 26.8, 32.88, 39.29, 45.19, 51.88),
               [(-3.28, "row", "214"), (-2.55, "blue", ""), (18.02, "blue", ""), (18.76, "aisle", "213"), (21.48, "aisle", "212"), (22.22, "blue", ""), (43.1, "blue", ""), (43.85, "aisle", "211"), (46.56, "aisle", "210"), (47.3, "blue", "")])
    pavilion(G); north_tower(G); west_face(G)


# ------------------------------------------------------------------------------------------------ east
EF = [(42.83, 32.53, -78.91), (58.31, 33.44, -61.96), (73.17, 33.67, -35.06), (82.92, 33.74, 3.44), (81.31, 33.41, 34.76), (76.33, 32.63, 56.37)]
EB = [(64.7, 32.1, -100.9), (83.2, 32.4, -80.3), (101.9, 33.1, -46.5), (112.5, 32.7, 2.2), (109.5, 32.2, 40.2), (97.7, 30.8, 65.8)]
EL = Line([(47.71, -87.25), (60.17, -74.27), (71.24, -60.09), (79.96, -44.36), (86.66, -27.67), (91.05, -10.23), (92.99, 7.65), (92.28, 25.62), (89.17, 41.3), (85.82, 52.82), (82.2, 62.18)], curved=True)          # solved from seven photos together
EL_S, EL_D = (0, 18, 36, 54, 72, 90, 108, 126, 142, 154, 164), (-2.16, -1.19, -.63, -.27, .37, .74, .59, .26, .18, .86, 1.72)          # how far that lies behind the line the back wall was first measured from
NAMES = ["GAVIN WANGANEEN STAND", "JACK OATEY STAND", "MAX BASHEER STAND", "FOS WILLIAMS STAND", "MARK RICCIUTO STAND"]


def east_back(G, L, back, rake, j, EO):
    """the back of the top tier from outside: a band of pale panels, a white beam under it, the rows' own stepped underside on raking beams, white columns and braces"""
    S = np.unique(np.r_[np.linspace(3.2, L.L - 3.2, 230), [q[0] for q in EAST_BACK[1:-1]]]); d = back(S); P = L.at(S, d + .32, rake(d)); N = L.nrm(S); u = lambda o, y: P + N * o + UP * y
    G.add("ao_paint", [grid(np.stack([u(.12, -1.05), u(.12, .88)])), grid(np.stack([u(.12, .88), u(-.1, .88)])), grid(np.stack([u(.12, -1.05), u(-.3, -1.05)]))], (208, 203, 190), plain=True); G.add("ao_paint", [grid(np.stack([u(.3, -1.72), u(.3, -1.05)])), grid(np.stack([u(.3, -1.05), u(-.25, -1.05)])), grid(np.stack([u(.3, -1.72), u(-.25, -1.72)])), grid(np.stack([u(-.25, -1.72), u(-.25, -1.05)]))], (236, 236, 230), plain=True)
    Z = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; s = np.interp(np.arange(.8, Z[-1], 1.47), Z, S); d = back(s); a = L.at(s, d + .46, rake(d) - 1.03); G.add("ao_paint", [beam(p, p + UP * 1.9, .03) for p in a], (146, 142, 132), plain=True)
    rb = ((8.2, 19.2), (34.9, 43.9, 52.8), (67.5, 76.9, 86.1, 95.6), (111.9, 120.5, 129.0), (144.6, 153.4)); w = (236, 236, 230)
    for q in rb:
        for x in q:
            e = float(back(x)); O = L.at(x, 0, 0) - L.tan(x) * .22; A = L.at(x, 1, 0) - L.at(x, 0, 0); y = lambda c: float(rake(c)); G.add("ao_paint", plate([(9.9, y(9.9) - .5), (e - .1, y(e) - .75), (e - .1, y(e) - 1.65), (e - 1.2, y(e - 1.2) - 1.75), (9.9, y(9.9) - 1.5)], O, A, UP, L.tan(x) * .44), (198, 191, 176), plain=True)
            c = min(21.9, e - 1.6); f = L.at(x + .1, c, 20.3); t = L.at(x + .1, c, y(c) - 1.3); G.add("ao_steel", [tube(f, f + (t - f) * .72, .26, .27, 12), tube(f + (t - f) * .72, t, .27, .09, 12)], w)
        for x, k in ((q[0], 1), (q[-1], -1)):
            c = min(22.2, float(back(x)) - 1.2); G.add("ao_steel", tube(L.at(x + k * .5, c, float(rake(c)) - 1.5), L.at(x + k * 9.2, c - .4, 20.4), .13, n=8), (186, 178, 160))
    for i in range(6):          # a white tube from each valley's node down to the panels on both sides
        for k in (-1, 1):
            x = j[i] + k * 5.3
            if 4 < x < L.L - 4: e = float(back(x)); f = np.array(EO[i], float); G.add("ao_steel", tube(L.at(x, e + .5, float(rake(e)) - .7), f + L.tan(x) * k * .5 - UP * .2, .16, n=9), w)
    for x in (7.9, 67.8, 95.7, 155.5): e = float(back(x)); G.add("ao_paint", box(L.at(x, e + .1, float(rake(e)) + 1.95), L.tan(x) * .26, UP * 1.05, L.nrm(x) * .26), (34, 34, 38), plain=True)      # the black shafts up to the roof
    for x, h in ((14.8, 1.8), (6.2, 1.7), (37.7, 2.0), (48.9, 2.0), (75.6, 2.2), (88.6, 2.2), (114.7, 2.0), (125.9, 2.0), (149.2, 1.8), (157.0, 1.7)):      # television sets before the glass
        e = float(back(x)); c = L.at(x, e - .12, float(rake(e)) + h); G.add("ao_paint", box(c, L.tan(x) * .46, UP * .42, L.nrm(x) * .06), (30, 31, 34), plain=True)


def top_curve(G, L, back, y0, d0, sl, S, high, col=BEIGE, low=None, out=True, every=2.2, under=None):
    """the low wall along the top of the last row, the wind screens on their posts over it, the white band outside"""
    d = back(S); y = y0 + (d - d0) * sl; P = L.at(S, d, y); N = L.nrm(S); c = np.full(len(S), 1.15) if low is None else np.array([low(s) for s in S]); a, b = P - UP * .3, P + UP * c[:, None]
    G.add("ao_paint", [grid(np.stack([a, b])), grid(np.stack([b, b + N * .3])), grid(np.stack([a + N * .3, b + N * .3]))], col, plain=True)
    o = P + N * .45; c = UP * (c + (.35 if out else .05))[:, None]
    if out: G.add("ao_paint", [grid(np.stack([o - UP * 2.0, o + c])), grid(np.stack([o + c, o + c - N * .2]))], (232, 232, 228), plain=True)
    h = np.array([high(s) for s in S])
    if under: j, Y, R = under; k = np.clip(np.searchsorted(j, S) - 1, 0, len(j) - 2); u = np.clip((S - np.array(j)[k]) / (np.array(j)[k + 1] - np.array(j)[k]), 0, 1); h = np.minimum(h, np.maximum(np.array(Y)[k] * (1 - u) + np.array(Y)[k + 1] * u + np.array(R)[k] * arc(u) - .15 - y - 1.1, .1))
    lo, hi = P + N * .15 + c - UP * .28, P + N * .15 + UP * (1.1 + h)[:, None]; k = np.array([low is not None and low(s) < .5 for s in S])
    for i in range(len(S) - 1): (clear(G, quad(lo[i], lo[i + 1], hi[i + 1], hi[i])) if under or k[i] or k[i + 1] else G.add("ao_membrane", quad(lo[i], lo[i + 1], hi[i + 1], hi[i]), (226, 234, 234), plain=True))
    L2 = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; m = np.arange(.8, L2[-1], every); f = lambda A, x: np.stack([np.interp(x, L2, A[:, i]) for i in range(3)], 1); p, q, n = f(P, m), f(hi, m), f(N, m)
    G.add("ao_steel", [beam(x - z * .02 + UP * .9, w - z * .02 + UP * .06, .075) for x, w, z in zip(p, q, n)], (104, 108, 106)); G.add("ao_steel", [box(w - z * .3 + UP * .1, np.cross(z, UP) * .1, UP * .05, z * .25) for w, z in zip(q[::2], n[::2])], (60, 62, 62))


def louvres(G, P, N, H, n, lean=.30):
    """broad grey louvres under the last row, each standing out over the one below; H their whole height at each place"""
    for i in range(n):
        k = i / n; a = P - UP * (.5 + k * H)[:, None] - N * (lean * k * H)[:, None]; b = a - UP * (H / n * .92)[:, None] - N * .55; G.add("ao_paint", [grid(np.stack([a, b])), grid(np.stack([a, a - N * .6]))], (198, 196, 188), plain=True)
    G.add("ao_paint", grid(np.stack([P - N * .7 - UP * .2, P - UP * (H + .6)[:, None] - N * (lean * H + .8)[:, None]])), (104, 102, 98), plain=True)


def platforms(G, L, t, wide, r0, r1):
    """the flat places for wheelchairs between two doorways: four pairs of fixed seats before a wall, a glass screen on it, a rail in front"""
    for a, b in wide:
        y, d0, d1 = t.y(r0), t.d(r0), t.d(r1); top = max(t.y(r1) + .12, y + 1.4); G.add("ao_paint", L.strip(a, b, d0, y, d1, y), TREAD); band(G, L, a, b, d1 - .25, y, top, .25, CREAM); band(G, L, a, b, d0 - .1, y - .5, y + .12, .15, CREAM)
        handrail(G, L.at(np.linspace(a, b, 12), d1 - .12, top), .95, (206, 210, 208), 1.5, glass=True); handrail(G, L.at(np.linspace(a, b, 12), d0, y + .1), .95, (176, 180, 178), 1.1)
        s = np.concatenate([(m - .27, m + .27) for m in a + (b - a) * np.array([.09, .36, .61, .9])]); N = L.nrm(s); T = np.stack([-N[:, 2], 0 * N[:, 0], N[:, 0]], 1); T = -T if np.linalg.det(np.stack([T[0], UP, N[0]], 1)) < 0 else T; G.seat(t.seatc, L.at(s, d1 - .75, y), N, T)


def galleries(G, L, a, b, ytier, soff, d_up, lower, uppr, dc, pc=8.0, z=0.0, slab=(204, 197, 183), under=False, S0=None, up_col=(172, 164, 150), up_r=.33, d2=None, rails=None):
    """between the red tier and the upper fascia: the lounges' glass, the slab with its ring of lit boards, the open terrace with its glass, round columns.
    lower, uppr: the glass fronts of the two floors, (s0, s1, d); z: how much lower or higher the slab stands than 14.1"""
    y0, y1 = 14.1 + z, 15.0 + z; lift = .38 if under else 0; D0, D1 = (lambda q: q[2][0] if np.ndim(q[2]) else q[2]), (lambda q: q[2][1] if np.ndim(q[2]) else q[2]); dk = max(D0(q) for q in [*lower, *uppr]) + 5
    for q, h0, h1 in ((lower, ytier, y0 + lift), (uppr, y1, soff + lift)):
        for s0, s1, d, *f in q:
            hf = f[0] if f else h0; d, e = d if np.ndim(d) else (d, d); v = lambda s: d + (e - d) * (s - s0) / (s1 - s0); S = L.cuts(s0, s1); G.add("ao_glass", grid(np.stack([L.at(S, v(S), hf), L.at(S, v(S), h1)])), GLASS); G.add("ao_steel", [beam(L.at(s, v(s) - .06, hf), L.at(s, v(s) - .06, h1), .09) for s in np.arange(s0 + .1, s1, 3.0)], (58, 60, 60))
        for p, r in zip(q[:-1], q[1:]):      # where one front stands before the next: the glass turns the corner
            if abs(D1(p) - D0(r)) > .3: G.add("ao_glass", quad(L.at(p[1], D1(p), h0), L.at(p[1], D0(r), h0), L.at(p[1], D0(r), h1), L.at(p[1], D1(p), h1)), GLASS, plain=True)
    G.add("ao_paint", ([] if under else [L.strip(a, b, d_up + .3, y0, dk, y0)]) + [L.strip(a, b, d_up + .3, y1, dk, y1)], (112, 108, 102))
    band(G, L, a, b, d_up + .12, y0 - .02, y1 + .1, .3, slab); band(G, L, a + .3, b - .3, d_up, y0 + .06, y1 + .06, .12, LED, "ao_led")
    S = np.arange(a + .2, b, 1.2 if under else 1.9); S = np.r_[S, b - .1]; P = L.at(S, d_up + .25, y1 + .1)
    if rails: rails()
    elif under: G.add("ao_paint", [beam(p - UP * .05, p + UP * .4, .09) for p in P], (190, 184, 168), plain=True)
    else: G.add("ao_steel", [beam(p, p + UP * .95, .045) for p in P] + [beam(p + UP * .95, q + UP * .95, .05) for p, q in zip(P[:-1], P[1:])], (120, 124, 126)); clear(G, L.strip(a + .2, b - .1, d_up + .25, y1 + .15, d_up + .25, y1 + .98))
    if not under: G.add("ao_paint", L.strip(a, b, .3, soff, dk, soff), (176, 171, 160))
    at = lambda q, s: next((D0(x) for x in q if x[0] <= s <= x[1]), 0)
    for s in np.arange(a + 4 if S0 is None else S0, b - 2, pc):
        if at(uppr, s) > (d2 or dc) - .5 and not (rails and 50 < s < 69.3): G.add("ao_paint", tube(L.at(s, d2 or dc, y1), L.at(s, d2 or dc, soff + lift), up_r, n=12), up_col, plain=True)
        if at(lower, s) > dc + .6 and not (rails and s > 80): G.add("ao_paint", tube(L.at(s, dc, ytier), L.at(s, dc, y0 + lift), .4 if under else .33, n=12), (184, 172, 152) if under else (172, 164, 150), plain=True)
    if under:       # seen from the red seats: the dark back of the boards, the concrete beam, the slot, then the pale ceiling; the beam under the top tier's front
        e = d_up - .03; dg = max(D0(q) for q in lower)     # widths from photos O and R, whose eyes stand right under it
        G.add("ao_paint", L.strip(a, b, e, 14.06, e + .27, 14.06), (58, 50, 46), plain=True); G.add("ao_paint", L.strip(a, b, e + .27, 14.05, e + .3, 14.05), (214, 206, 192), plain=True); G.add("ao_paint", L.strip(a, b, e + .3, 14.06, e + .47, 14.06), (150, 134, 112), plain=True); G.add("ao_paint", L.strip(a, b, e + .47, 14.07, e + .6, 14.07), (52, 46, 38), plain=True); G.add("ao_paint", [L.strip(a, b, e + .6, 14.07, e + .6, 14.48), L.strip(a, b, e + .6, 14.48, dg, 14.48)], CEIL, plain=True)
        G.add("ao_paint", [L.strip(a, b, -.17, 17.33, .95, 17.33), L.strip(a, b, .95, 17.33, .95, soff + lift)], CEIL, plain=True); G.add("ao_paint", L.strip(a, b, .97, soff + lift, dg, soff + lift), (196, 178, 160), plain=True)
        for x in np.arange(a + 3, b - 2, 5.0): G.add("ao_paint", [quad(L.at(x + v, d_up + p, 14.46), L.at(x + v + .9, d_up + p, 14.46), L.at(x + v + .9, d_up + p + .22, 14.46), L.at(x + v, d_up + p + .22, 14.46)) for v, p in ((0, 2.0), (2.5, 3.8))], (52, 48, 42), plain=True)


def props(G, L, S, d, y0, y1, half, foot):
    """the V columns under the red tier, upright behind the last low row, spreading from one foot (solved in riverbank_2026 and west_stands_2023); foot: where the two meet"""
    for s, d, y1, half in zip(S, *(np.broadcast_to(v, len(S)) for v in (d, y1, half))):
        for k in (-1, 1): G.add("ao_paint", tube(L.at(s + k * .13, d, foot), L.at(s + k * half, d, y1), .15, n=8), COL, plain=True)
        if foot > y0 + .1: G.add("ao_paint", tube(L.at(s, d, y0), L.at(s, d, foot + .1), .18, n=8), COL, plain=True)


def hung(G, L, s, d, y, w=2.3):
    """the underside of a doorway's stair, hanging below the red tier, on two square posts (photo W)"""
    O = L.at(s - w / 2, 0, 0); U = L.at(s - w / 2, 1, 0) - O; G.add("ao_paint", plate([(d - 4.2, y), (d, y - .92), (d, y)], O, U, UP, L.tan(s) * w), (170, 163, 148), plain=True)
    for k in (-1, 1): G.add("ao_paint", beam(L.at(s + k * (w / 2 - .15), d, 3.4), L.at(s + k * (w / 2 - .15), d, y), .28), (212, 206, 192), plain=True)


def upper(G, L, y0, tr, ri, n, back, doors, valleys, lo, hi, front=True):
    """the raked upper tier with a back edge that is a curve; doors: (s, kind), kind 1 beside a platform, 0 plain, -1 the small one at a valley"""
    S = np.linspace(-14, L.L + 14, 700)

    def spans(i, k=.5):          # k: how much of the row's depth must lie before the back wall: half for a floor, all for a seat
        d = .35 + i * tr; ok = back(S) >= d + tr * k; m = d + tr / 2; ok &= (S >= lo(m)) & (S <= hi(m)); e = np.flatnonzero(np.diff(np.r_[0, ok.astype(int), 0])); return [(max(S[a], lo(m)), min(S[b - 1], hi(m))) for a, b in zip(e[::2], e[1::2]) if S[b - 1] - S[a] > .8]
    return spans


def endwall(G, L, f, side, poly, th=.4, col=BEIGE, mat="ao_paint"):
    """a wall on a stand's end: its outline in (d, y), standing on the end line s = f(d), th thick outwards"""
    d0, d1 = min(q[0] for q in poly), max(q[0] for q in poly); O = L.at(f(d0), d0, 0); U = (L.at(f(d1), d1, 0) - O) / (d1 - d0); n = np.cross(UP, U); n /= np.linalg.norm(n); n = n if n @ (L.at(f(d0) + side, d0) - O) > 0 else -n
    G.add(mat, plate([(d - d0, y) for d, y in poly], O, U, UP, n * th), col, plain=True)


def handrail(G, P, h=.9, col=(186, 188, 186), every=1.6, glass=False):
    """a steel rail on posts along the places P, with glass under it or not"""
    P = np.asarray(P, float); L2 = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; x = np.linspace(0, L2[-1], max(2, int(L2[-1] / every) + 1)); Q = np.stack([np.interp(x, L2, P[:, i]) for i in range(3)], 1)
    G.add("ao_steel", [beam(p, p + UP * h, .045) for p in Q] + [beam(p + UP * q, r + UP * q, .05) for p, r in zip(Q[:-1], Q[1:]) for q in ((h,) if glass else (h, h * .55))], col)
    if glass: clear(G, [quad(p + UP * .08, r + UP * .08, r + UP * (h - .08), p + UP * (h - .08)) for p, r in zip(Q[:-1], Q[1:])])


def valley_steps(G, L, t, spans, feet, n=9):
    """the steps that climb both edges of a dip in the back wall: (row, sa, sb) kept free of seats, a half step in each row"""
    out = {}
    for s0 in feet:
        for i in range(t.n):
            e = [(b - 1.25, b) for a, b in spans(i) if abs(b - s0) < 12 and b < s0 + 1] + [(a, a + 1.25) for a, b in spans(i) if abs(a - s0) < 12 and a > s0 - 1]
            if len(e) == 2 and e[1][0] > e[0][1] - 1.0: out.setdefault(i, []).extend(e)
    for i, E_ in list(out.items()):
        d, y = t.d(i), t.y(i)
        for a, b in E_: G.add("ao_paint", [L.strip(a, b, d + .02, y + .012, d + t.tr * .5, y + .012), L.strip(a, b, d + t.tr * .5, y, d + t.tr * .5, y + t.ri / 2), L.strip(a, b, d + t.tr * .5, y + t.ri / 2, d + t.tr, y + t.ri / 2)], STEP, plain=True)
    return out


def boxes(G, L, M, a, b, r0, y1, n=3):
    """the open boxes behind the red rows: n broad terraces with a low grey wall and a rail before each, a row of seats, dark boards at the ends and the middle"""
    d0, d1 = M.d(r0), M.d(M.n); y0 = M.y(r0 - 1) + .12; D = np.linspace(d0, d1, n + 1); Y = np.linspace(y0 + .3, y1, n); g = (168, 166, 160)
    for k in range(n):
        d, e, y = D[k], D[k + 1], Y[k]; yb = y0 - .3 if k == 0 else Y[k - 1]; G.add("ao_paint", L.strip(a, b, d, y, e, y), TREAD); wall(G, L, a, b, d - .06, yb, y + .42, .1, g); handrail(G, L.at(np.linspace(a + .05, b - .05, 8), d, y + .42), .42, every=2.2)
        for s in (a, (a + b) / 2, b): O = L.at(s, 0, 0); U = L.at(s, 1, 0) - O; G.add("ao_paint", plate([(d + .85, y), (e - .25, y), (e - .25, y + .8), (d + .85, y + .8)], O - L.tan(s) * .05, U, UP, L.tan(s) * .1), (44, 44, 46), plain=True)
        for s0, s1 in ((a, (a + b) / 2), ((a + b) / 2, b)):
            m = max(3, int((s1 - s0 - .9) / .5)); s = (s0 + s1) / 2 + (np.arange(m) - (m - 1) / 2) * .5; p = L.at(s, d + 1.15, y); N = L.nrm(s); T = np.stack([-N[:, 2], 0 * N[:, 0], N[:, 0]], 1); T = -T if np.linalg.det(np.stack([T[0], UP, N[0]], 1)) < 0 else T; G.seat(M.seatc, p, N, T)


def chair():
    """the red tier's tip-up chair with nobody in it (riverbank_2026): a back with a round top and the pan folded up before it, shorter and narrower, gaps between the
    chairs; 48 triangles, where seat_tmpl.bin's moulded shell stands (that one still says where people sit)"""
    def slab(o, z0, z1, y0, y1, th, lean):
        n = len(o); u, v = np.array(o, float).T; f = np.stack([u, y0 + (y1 - y0) * v, z0 + (z1 - z0) * v ** lean], 1); b = f - [0, 0, th]; i = np.arange(1, n - 1); k = np.arange(n); q = (k + 1) % n
        T = np.concatenate([np.stack([f[0 * i], f[i], f[i + 1]], 1), np.stack([b[0 * i], b[i + 1], b[i]], 1), np.stack([f[k], b[k], b[q]], 1), np.stack([f[k], b[q], f[q]], 1)]); return T
    B = slab([(-.19, 0), (.19, 0), (.232, .5), (.212, .8), (.12, .98), (-.12, .98), (-.212, .8), (-.232, .5)], -.665, -.765, .335, .84, .035, 1.3)
    P = slab([(-.15, 0), (.15, 0), (.2, .45), (.14, 1), (-.14, 1), (-.2, .45)], -.60, -.615, .39, .77, -.075, 1)[:, ::-1]
    return np.concatenate([B, P]).astype("<f4")


M0, MR, MT = 6.2, .28, .98          # the red tier: its first floor, its rise, its tread
M_TOP = M0 + 15 * MR + .34


EAST_BACK = ((3.1, 17.94), (6.08, 19.86), (8, 21.1), (9.78, 22.69), (11.7, 23.12), (15, 23.7), (19.4, 23.36), (21.07, 22.16), (23, 20.34), (24.07, 19.09), (25.15, 17.55), (25.91, 15.73), (27.1, 14), (27.9, 16.7), (28.78, 18.59), (31.08, 20.84), (34.75, 23.9), (38.15, 25.16),
             (43.3, 25.7), (49.55, 25.43), (52.83, 23.9), (55.33, 22.46), (58.07, 19.31), (59.34, 17.24), (60.3, 14), (61.44, 16.34), (62.41, 18.32), (64.12, 19.49), (68.15, 24.35), (73.38, 25.79), (82.34, 26.51), (91.2, 25.79), (96.34, 24.35), (97.42, 22.64), (99.74, 19.4), (102.3, 16.97),
             (103.5, 14), (104.66, 17.33), (107.44, 19.67), (109.73, 22.82), (111.75, 23.81), (115.22, 24.71), (120.4, 24.8), (127.24, 24.08), (129.2, 22.82), (131.25, 21.11), (133.4, 18.86), (135.1, 16.34), (136.7, 13.73), (138.34, 17.65), (139.4, 18.7), (142.1, 20.69), (143.4, 21.68), (144.5, 22.26),
             (148.5, 22.54), (152.4, 21.87), (153.7, 21.49), (155.3, 20.14), (157.4, 18.42), (159.3, 16.78), (160.93, 15.73))          # how deep the top tier is along the stand: up steeply from each valley, a corner, then a flat arc


def east(G):
    L = EL; ends = [L.loc(p)[0] for p in EF]; j = [L.loc((f[0] * .45 + b[0] * .55, f[2] * .45 + b[2] * .55))[0] for f, b in zip(EF, EB)]; VF = (26.9, 60.3, 102.7, 136.4)
    EO = [tuple(np.array(b) + (np.array(b) - np.array(f)) / np.hypot(b[0] - f[0], b[2] - f[2]) * 5.2) for f, b in zip(EF, EB)]
    with G.roof(): bays(G, EF, EO, (2.0, 2.7, 3.8, 3.05, 2.0), (2.8, 3.9, 4.8, 3.7, 2.5), (.45, 1.0, 1.15, .7, .4), (3.2, 4.3, 5.6, 4.3, 3.2), ((8, 7), (9, 7), (11, 7), (9, 7), (8, 7)), True, (E_EDGE, .6))
    y0, tr, ri = 18.3, .8, .49; sl = ri / tr; bmax = (24.3, 26.2, 27.6, 26.0, 23.4); bj = (15.0, 13.4, 13.6, 13.6, 13.4, 15.0); moved = lambda s: np.interp(s, EL_S, EL_D); DE = 12.75

    bk = lambda s: np.interp(s, *np.array(EAST_BACK).T)

    def back(s):
        s = np.asarray(s, float); return np.where((s < 3.1) | (s > L.L - 3.1), DE, bk(np.clip(s, 3.1, L.L - 3.1)))
    lo, hi = lambda d: -.018 * d, lambda d: L.L - .045 * d
    spans = upper(G, L, y0, tr, ri, 34, back, None, None, lo, hi); big = (3, 4, 6, 7, 9, 10)
    ds = (4.54, 14.73, 25.16, 37.66, 48.84, 61.91, 75.35, 88.50, 101.83, 114.95, 126.05, 138.61, 149.12, 159.02); up_ = (6.15, 14.8, None, 37.85, 48.85, None, 75.6, 88.6, None, 114.6, 126.1, None, 148.1, 157.4); vs = {2: 1, 5: -1, 8: 1, 11: -1}
    D, A, X = [], [], {}
    for i, s in enumerate(ds):
        w, r0, r1 = (2.95, 5, 9) if i in big else (1.55, 6, 9); h = w / 2 + .28; D.append(dict(s=s, w=w, r0=r0, r1=r1, th=.28, head=2.6 if i in big else 1.95, board=1.15 if i in big else 1.0, cheek=1.0, cross=(s - h - 1.2, s + h + 1.2))); A.append(dict(s0=s, s1=s, w=1.25, a=0, b=r0 + 1, hoops=False))
        for k in (-1, 1):
            inner = i in big and k == (1 if big.index(i) % 2 == 0 else -1); go = 18 if vs.get(i) == k else r1 + 2; A.append(dict(s0=s + k * (h + .62), s1=s + k * (h + .62), w=1.15, a=8 if inner else r0, b=go, hoops=False))
        if up_[i]: A.append(dict(s0=up_[i], s1=up_[i], w=1.2, a=r1, hoops=False)); X.setdefault(r1, []).append((min(s - h - .2, up_[i] - .6), max(s + h + .2, up_[i] + .6), 1))
        else: X.setdefault(r1, []).append((s - h - .2, s + h + .2, 1))
    plat = [(ds[3], ds[4]), (ds[6], ds[7]), (ds[9], ds[10])]; wide = [(a + 1.76, b - 1.76) for a, b in plat]
    t = Tier(G, L, .35, y0, 34, tr, ri, lo, hi, TEAL, A, D, tread=TREAD, rise=RISER, step=STEP, pitch=.52, spans=spans); V = valley_steps(G, L, t, spans, VF)
    t.fwd = {4: .1}; t.clear = lambda i: (wide if i in (5, 6, 7) else []) + X.get(i, []) + [(a, b, 1) for a, b in V.get(i, [])]; t.build(); platforms(G, L, t, wide, 5, 8)
    S = np.unique(np.r_[np.linspace(lo(13), hi(13), 150), 3.09, 3.11, L.L - 3.11, L.L - 3.09]); kk = lambda x: int(np.clip(np.searchsorted(j, x) - 1, 0, 4)); top_curve(G, L, back, y0, .35, sl, S, lambda x: 1.2 + .75 * float(arc(np.clip((x - j[kk(x)]) / (j[kk(x) + 1] - j[kk(x)]), 0, 1))) ** .8, low=lambda x: .3 if x < 3.1 or x > L.L - 3.1 else .85, out=False, every=1.47, under=(j, [q[1] for q in EO], (2.8, 3.9, 4.8, 3.7, 2.5)))
    rake = lambda d: y0 + (d - .35) * sl
    for f, k in ((lo, -1), (hi, 1)):
        endwall(G, L, f, k, [(0, 17.36), (1.4, 17.36), (DE, rake(DE) - 1.3), (DE, rake(DE) + .95), (DE - .7, rake(DE) + .95 - .7 * sl), (0, 18.42)], .35); dd = np.linspace(.2, DE - .3, 9); handrail(G, [L.at(f(d) + k * .17, d, 18.42 + (rake(DE) + .5 - 18.42) * d / DE) for d in dd], .75, glass=True)
    clear(G, L.strip(.1, L.L - .1, .3, 18.35, .3, 19.3)); band(G, L, -.02, L.L + .02, 0, 17.36, 18.42, .35, BEIGE)
    for n_, (a, b) in zip(NAMES, ((7.35, 21.55), (37.85, 48.55), (74.7, 88.8), (114.5, 126.5), (142.25, 154.4))): letters(G, L, n_, a, b, 17.55, .74, 0)
    for k in range(6):
        F, B = np.array(EF[k], float), np.array(EB[k], float); T = np.array(EF[min(k + 1, 5)], float) - np.array(EF[max(k - 1, 0)], float); T = T * [1, 0, 1]; T /= np.linalg.norm(T); X_ = None; sides = (-1, 1)
        if k in (0, 5): o = -T if k == 0 else T; sides = (1,) if k == 0 else (-1,); X_ = F + (B - F) * .97 + o * (.5 + 2.8) + UP * 1.2
        v = np.linspace(.3, 1, 71); dd = np.array([L.loc(F + (B - F) * z)[1] for z in v]); d = 15.3 - float(moved(np.clip(j[k], 0, L.L))); c = F + (B - F) * float(np.interp(d, dd, v)); tree(G, [c[0], 27.6, c[2]], F, B, T, y0 + min(d - .35, 16.5) * sl - .4, vs=.6, sides=sides, canopy=X_, pipe_=X_ is None)
        if X_ is not None: s = lo(13) + .25 if k == 0 else hi(13) - .25; G.add("ao_steel", tube(L.at(s, DE + .3, rake(DE) + .7), X_ - UP * .1, .26, .22, n=10), (222, 218, 206))
    band(G, L, 1.5, L.L - 1.7, t.d(9) + 4.0, t.y(5) - .2, t.y(9) + 1.3, .2, (58, 56, 54))      # behind the doorways
    Z = L.L; galleries(G, L, 1.35, Z - 1.7, M_TOP, 17.35, 3.1, [(1.4, 4.7, (7.95, 6.95)), (4.7, 10.6, 9.2), (10.6, 47.5, 6.95), (47.5, 115.6, 9.4), (115.6, Z - 1.8, (6.05, 5.9))], [(1.5, Z - 1.8, 5.9)], 6.9, 8.6, under=True, S0=8.5, d2=5.55, up_col=(96, 90, 78), up_r=.16); black_rows(G, L, 2.0, Z - 2.2, 3.55, 15.02, 2, 5.9)
    east_red(G, L); east_ends(G, L, rake, DE)
    # beams and props outside, the slab the doorways open from
    ya = t.y(5); G.add("ao_paint", [L.strip(0, L.L - .6, 9.5, ya - .02, 25, ya - .02), L.strip(0, L.L - .6, 9.5, ya - .4, 25, ya - .4), L.strip(0, L.L - .6, 25, ya - .4, 25, ya)], (150, 146, 138))
    east_back(G, L, back, rake, j, EO)
    band(G, L, 1.45, L.L - 1.8, 9.8, 0, 17.35, .3, (74, 70, 66))


def partition(G, L, M, s):
    """the grey metal wall between the nine higher rows and the open boxes beside them (riverbank_2026): one panel a row, as high as the chairs, on pale posts, a rail over it"""
    O = L.at(s, 0, 0); U = L.at(s, 1, 0) - O; W = L.tan(s) * .05; d0, d1 = M.d(7) + .05, M.d(16) - .05; f = lambda d, h: M.y(7) + (d - M.d(7)) * M.ri / M.tr + h; P = lambda d, h: L.at(s, d, f(d, h)); D = np.linspace(d0, d1, 10)
    for a, b in zip(D, D[1:]): G.add("ao_paint", plate([(a + .03, f(a, -.42)), (b - .03, f(b, -.42)), (b - .03, f(b, .92)), (a + .03, f(a, .92))], O - W / 2, U, UP, W), (142, 138, 132), plain=True)
    G.add("ao_steel", [beam(P(d, -.45), P(d, 1.12), .07) for d in D] + [beam(P(d0, 1.12), P(d1, 1.12), .06)], (204, 203, 198))


def east_red(G, L):
    """the red tier: seven rows, a step and nine more behind them between the third door and the eighth; toward both ends ten rows with open boxes behind, and plain rows in the corners"""
    f0, f1 = lambda d: -.018 * d, lambda d: L.L - .045 * d; at = lambda s: (lambda d: s); doors = (6.54, 22.4, 38.9, 55.75, 73.0, 90.3, 107.55, 124.5, 141.1, 157.3); A_, B_ = 34.9, 128.4
    MS = [(f0, at(A_), 10, doors[:2]), (at(A_), at(B_), 7, doors[2:8]), (at(B_), f1, 10, doors[8:])]
    for lo, hi, jr, q in MS:
        M = Tier(G, L, -10.05, M0, 16, MT, MR, lo, hi, MAROON, (), (), tread=TREAD, rise=RISER, step=STEP, pitch=.52, jump=(jr, .34)); X = {}; bx = []
        for s in q: M.doors.append(dict(s=s, w=2.0, r0=0, r1=6, drop=.45, head=1.98, board=1.0, th=.28, cheek=1.0, cross=(s - 1.4, s + 1.4))); M.aisles += [dict(s0=s, s1=s, w=1.3, a=6, hoops=jr == 7, side=(-1 if s > L.L / 2 else 1,))] + [dict(s0=s + k * 1.95, s1=s + k * 1.95, w=1.2, a=1, b=8, hoops=False) for k in (-1, 1)]; X.setdefault(6, []).append((s - 1.6, s + 1.6, 1))
        if jr == 10:
            bx, more = (((10.3, 13.75), (15.05, 21.9), (23.05, 30.05), (31.3, 34.75)), (14.4, 30.65)) if lo is f0 else (((128.55, 131.8), (133.15, 139.7), (141.75, 148.0), (149.25, 156.2)), (132.5, 148.6)); M.aisles += [dict(s0=s, s1=s, w=1.2, a=8, hoops=False) for s in more]
            X.update({i: [(a, b) for a, b in bx] for i in range(10, 16)})
        if lo is f0: X.setdefault(15, []).append((-9., 2.0, 0))
        M.clear = lambda i, X=X: X.get(i, []); M.edge = (.35 if lo is f0 else .12, .35 if hi is f1 else .12); M.floors().sit().hoops(every=2, col=(196, 196, 192), run=1.05)
        for d in M.doors: M.door(d); G.add("ao_steel", [beam(L.at(d["s"] + k * .55, M.d(0) + .1, M.y(0) - .45), L.at(d["s"] + k * .55, M.d(0) + .1, M.y(0) + .6), .05) for k in (-1, 1)] + [beam(L.at(d["s"] - .55, M.d(0) + .1, M.y(0) + h), L.at(d["s"] + .55, M.d(0) + .1, M.y(0) + h), .05) for h in (.1, .6)], (170, 172, 170))
        for a, b in bx: boxes(G, L, M, a, b, 10, M_TOP - .1)
        a, b = M.lo(M.d(0)), M.hi(M.d(0)); M.frontrail(a + .1, b - .1, h=.95, d=.05)
        # the rail at the step half way up
        for p, r in sub([(M.lo(M.d(jr)), M.hi(M.d(jr)))], [(x - .05, y + .05) for x, y, _ in M.way(jr)] + list(bx)):
            if r - p > 1:
                handrail(G, L.at(np.linspace(p + .05, r - .05, 20), M.d(jr) - .02, M.y(jr) - .3), 1.15, (120, 118, 114), 1.8)
                if jr == 7: e = M.d(jr) - .05; h = M.y(jr) - .3; G.add("ao_paint", [L.strip(p + .05, r - .05, e, h, e, h + .82), L.strip(p + .05, r - .05, e + .05, h, e + .05, h + .82)], (136, 130, 122), plain=True); G.add("ao_paint", L.strip(p + .05, r - .05, e - .01, h + .82, e + .06, h + .82), (198, 194, 186), plain=True)
        if jr == 7:         # the side of the higher rows, seen past the boxes
            for s in (A_, B_): partition(G, L, M, s)
    band(G, L, .2, L.L + .4, -10.2, 5.6, 6.6, .3, BEIGE); band(G, L, .35, L.L + .25, -10.32, 5.67, 6.56, .12, LED, "ao_led")
    G.add("ao_paint", L.strip((.2, 0), (L.L + .4, L.L - .5), -9.95, 5.65, 9.8, 5.65), (112, 108, 102)); props(G, L, [(a + b) / 2 for a, b in zip(doors, doors[1:])], [-5.6] + [-6.2] * 8, 3.4, 5.66, 1.95, 3.4)
    for s in doors: hung(G, L, s, -5.0, 5.66)
    G.add("ao_paint", L.strip(0, L.L - .3, M.d(16), M.y(15), 9.8, M.y(15)), TREAD); top = lambda d: 6.62 + (d + 10.15) * .313
    for f, k in ((f0, -1), (f1, 1)): endwall(G, L, f, k, [(-10.2, 5.6), (-8.4, 5.6), (6.6, top(6.6) - 1.6), (6.6, top(6.6)), (-10.2, 6.62)], .35); handrail(G, [L.at(f(d) + k * .17, d, top(d)) for d in np.linspace(-10, 6.4, 12)], .7, (214, 214, 210), 1.4, glass=True)


def clad_tower(G, L, s0, s1, d0, d1, h, floors, open_):
    """a stair tower of dark ribbed cladding, its face to the ground open: glass set back in a steel frame, a landing with a glass front at each floor. open_: the piece of that face that is open"""
    c = [L.at(s, d, 0.) for s, d in ((s0, d0), (s1, d0), (s1, d1), (s0, d1))]; skin, fr = (66, 62, 56), (52, 50, 48)
    for i, (a, b) in enumerate(zip(c, c[1:] + c[:1])):
        if i == 0: u = b - a; w = np.linalg.norm(u); u /= w; q = [(x - s0) / (s1 - s0) * w for x in open_]; walls = [(0, q[0]), (q[1], w)]
        else: u = b - a; w = np.linalg.norm(u); u /= w; walls = [(0, w)]
        n = np.cross(UP, u); n = n if n @ (a - sum(c) / 4) > 0 else -n
        for p, r in walls:
            if r - p < .1: continue
            G.add("ao_paint", quad(a + u * p, a + u * r, a + u * r + UP * h, a + u * p + UP * h), skin, plain=True); G.add("ao_steel", [beam(a + u * x + n * .03, a + u * x + n * .03 + UP * h, .07) for x in np.arange(p + .3, r, .6)], (78, 74, 68))
        if i == 0:
            p, r = q; G.add("ao_glass", quad(a + u * p - n * 1.2, a + u * r - n * 1.2, a + u * r - n * 1.2 + UP * h, a + u * p - n * 1.2 + UP * h), (48, 56, 56), plain=True); G.add("ao_paint", [quad(a + u * x, a + u * x - n * 1.2, a + u * x - n * 1.2 + UP * h, a + u * x + UP * h) for x in (p, r)] + [quad(a + u * p + UP * h, a + u * r + UP * h, a + u * r - n * 1.2 + UP * h, a + u * p - n * 1.2 + UP * h)], skin, plain=True)
            G.add("ao_steel", [beam(a + u * x - n * .05, a + u * x - n * .05 + UP * h, .2) for x in np.linspace(p, r, 3)] + [beam(a + u * p + UP * y - n * .05, a + u * r + UP * y - n * .05, .22, .4) for y in (*floors, h - .2)], fr)
            for y in floors: m = a + u * (p + r) / 2 + UP * (y - .1) + n * -.1; G.add("ao_paint", box(m, u * ((r - p) / 2 + .1), UP * .12, n * 1.1), (190, 184, 170), plain=True); e = n * .95; handrail(G, [a + u * p + UP * y + e, a + u * r + UP * y + e], 1.05, (120, 124, 126), 1.5, glass=True)
    G.add("ao_paint", quad(*(q_ + UP * h for q_ in c)), (92, 88, 82), plain=True)


def east_ends(G, L, rake, DE):
    """both ends of the stand: the pale wall between the two tiers, the pale blocks with their open terraces, the dark stair towers behind"""
    Z = L.L
    for f, s1, k in ((lambda d: -.018 * d, 1.3, -1), (lambda d: Z - .045 * d, Z - 1.72, 1)):      # upright, set in under the top tier's end; its front falls away to the edge of the terrace
        u = lambda d: rake(d) - 1.3; e = 13.8 if k < 0 else DE; endwall(G, L, lambda d: s1 + 0 * d, k, [(3.1, 14.0), (e, 14.0), (e, u(e)), (5.5, u(5.5)), (5.5, 16.6), (4.7, 16.6), (3.1, 15.12)], .3, (214, 202, 176))
        d = np.linspace(1.4, DE, 7); a = [L.at(f(x), x, max(u(x), 17.37)) for x in d]; b = [L.at(s1, x, max(u(x), 17.37)) for x in d]; G.add("ao_paint", grid(np.stack([np.array(a), np.array(b)])), (196, 188, 172), plain=True); G.add("ao_paint", L.strip(*sorted((f(0), s1)), .3, 17.37, 1.45, 17.37), (196, 188, 172), plain=True)
    endwall(G, L, lambda d: Z - 1.75, -1, [(5.1, 12.3), (DE, 12.3), (DE, 14.05), (5.1, 14.05)], .3, (212, 200, 174)); endwall(G, L, lambda d: Z - 1.75, -1, [(5.1, M_TOP), (DE, M_TOP), (DE, 12.3), (5.1, 12.3)], .3, (158, 150, 136))
    endwall(G, L, lambda d: 1.4, -1, [(7.95, M_TOP), (9.3, M_TOP), (9.3, 14.05), (7.95, 14.05)], .12, GLASS, "ao_glass")
    O = L.at(Z - 2.08, 0, 0); U = L.at(Z - 2.08, 1, 0) - O; G.add("ao_led", plate([(5.8, 15.6), (9.2, 15.6), (9.2, 18.9), (5.8, 18.9)], O, U, UP, -L.tan(Z) * .1), LED)
    # the north block: two leaning faces, each edge solved from two photos, a way in under the stand at the right, people stand on top behind its parapet
    p = lambda s, d, y: L.at(s, d, y); stone = (216, 200, 164); yb, yt, yo = 2.4, 12.35, 6.3; F = lambda f, t, y: np.array(f) + (np.array(t) - np.array(f)) * (y - yb) / (yt - yb)
    A = lambda y: F((53.97, yb, -101.7), (54.39, yt, -99.28), y); B = lambda y: F((50.34, yb, -95.09), (50.72, yt, -93.16), y); u = np.array([.5, 0, .866]); C = lambda y: B(y) + u * 3.9; o = lambda y: B(y) + u * 1.05; n = np.cross(UP, u); n = n if n @ (A(yb) - B(yb)) > 0 else -n; D = p(1.3, 13.6, 0); w = lambda q, h: np.array([q[0], h, q[2]])
    G.add("ao_paint", [quad(A(yb), B(yb), B(yt), A(yt)), quad(B(yb), o(yb), o(yo), B(yo)), quad(B(yo), C(yo), C(yt), B(yt)), quad(A(yb), w(D, yb), w(D, yt), A(yt))], stone, plain=True)
    q = [o(yb), o(yo), C(yo)]; G.add("ao_paint", [quad(a, b, b + n * .5, a + n * .5) for a, b in zip(q[:-1], q[1:])], (150, 138, 112), plain=True); q = [o(yb) - u * .2, C(yb) + u * 1.5]; G.add("ao_paint", [quad(q[0] + n * 4.6, q[1] + n * 4.6, w(q[1], yo + .2) + n * 4.6, w(q[0], yo + .2) + n * 4.6), quad(w(q[0], yo + .2) + n * .3, w(q[1], yo + .2) + n * .3, w(q[1], yo + .2) + n * 4.6, w(q[0], yo + .2) + n * 4.6), quad(q[0] + n * .3, q[0] + n * 4.6, w(q[0], yo + .2) + n * 4.6, w(q[0], yo + .2) + n * .3)], (40, 38, 36), plain=True)
    G.add("ao_paint", quad(A(yt - 1.25), B(yt - 1.25), C(yt - 1.25), w(D, yt - 1.25)), TREAD); G.add("ao_paint", [quad(A(yt), B(yt), B(yt) + n * .3, A(yt) + u * .3), quad(B(yt), C(yt), C(yt) + n * .3, B(yt) + n * .3)], stone, plain=True)
    # the south block, its outer face, then turning back to the stand
    endwall(G, L, lambda d: Z + .3 + .02 * d, 1, [(-8.4, 3.4), (12.4, 3.4), (12.4, 11.95), (6.7, 11.95), (6.5, 11.6), (-8.4, 6.7)], .3, stone); q = [(Z + .55, 12.4), (161.4, 15.3), (161.4, 10.0)]
    G.add("ao_paint", [quad(p(*a, 3.4), p(*b, 3.4), p(*b, 11.95), p(*a, 11.95)) for a, b in zip(q[:-1], q[1:])], stone, plain=True); G.add("ao_paint", quad(p(Z + .5, 6.6, 10.7), p(Z + .5, 12.4, 10.7), p(161.4, 15.3, 10.7), p(161.4, 6.6, 10.7)), TREAD)
    clad_tower(G, L, -2.3, 7.0, 21.0, 29.0, 24.0, (15.25, 20.2), (-2.0, .6)); clad_tower(G, L, 153.8, 163.2, 23.2, 30.4, 24.0, (15.25, 20.2), (160.4, 162.9))


# ------------------------------------------------------------------------------------------------ the riverbank
def curve(P):
    """a smooth curve through the points, u 0..1 by the way along it"""
    from scipy.interpolate import CubicSpline
    P = np.asarray(P, float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; return CubicSpline(t / t[-1], P)


RF = np.array(json.load(open(os.path.join(HERE, "river_roof.json")))["front"]); RB = np.array(json.load(open(os.path.join(HERE, "river_roof.json")))["back"])
_u = np.sin(np.pi * np.linspace(0, 1, len(RB))); _o = RB[:, [0, 2]] / np.linalg.norm(RB[:, [0, 2]], axis=1, keepdims=True); RB = RB + np.stack([_o[:, 0] * 1.5 * _u, -.75 * _u, _o[:, 1] * 1.5 * _u], 1)          # the back edge as it stands in the two photos of the South Gate
RL = Line([(74.97, 75.94), (66.59, 86.31), (56.51, 95.59), (45.09, 103.16), (32.54, 108.66), (19.21, 111.78), (5.53, 112.53), (-8.08, 111.06), (-21.25, 107.29), (-30.58, 103.07)], curved=True)          # from two photos, one from each side
RIVER_BACK = lambda u: np.interp(u, (0, .25, .5, .75, 1), (-.8, -.2, .7, 1.7, 2.4))


def river(G):
    L = RL; Z = L.L; y0, tr, ri = 18.3, .8, .56; sl = ri / tr; n = 36; rake = lambda d: y0 + (d - .35) * sl
    top = [(0, 17.0), (.08, 20.0), (.2, 24.5), (.35, 27.6), (.5, 28.2), (.65, 27.6), (.8, 24.5), (.92, 19.0), (1.0, 14.5)]; back = lambda s: np.interp(np.asarray(s, float) / Z, *np.array(top).T) + RIVER_BACK(np.asarray(s, float) / Z)
    lo, hi = lambda d: 0 * d, lambda d: Z + 0 * d
    spans = upper(G, L, y0, tr, ri, n, back, None, None, lo, hi)
    ds = RIVER_DOORS; D, A, X = [], [], {}
    for i, s in enumerate(ds):
        big = 2 <= i <= 7; w, r0, r1 = (2.6, 5, 10) if big else (1.55, 5, 9); h = w / 2 + .3; D.append(dict(s=s, w=w, r0=r0, r1=r1, th=.3, head=2.35 if big else 2.0, board=1.1 if big else .95, cheek=.95, cross=(s - h - 1.2, s + h + 1.2))); A += [dict(s0=s, s1=s, w=1.25, a=0, b=r0 + 1, hoops=False), dict(s0=s, s1=s, w=1.2, a=r1, hoops=False)]
        for k in (-1, 1): A.append(dict(s0=s + k * (h + .62), s1=s + k * (h + .62), w=1.15, a=8 if big and k == (1 if i % 2 == 0 else -1) else r0, b=r1 + 1, hoops=False))
        X.setdefault(r1, []).append((s - h - .2, s + h + .2, 1))
    wide = [(ds[a] + 1.62, ds[a + 1] - 1.62) for a in (2, 4, 6)]; t = Tier(G, L, .35, y0, n, tr, ri, lo, hi, TEAL, A, D, clear=lambda i: (wide if i in (5, 6, 7) else []) + X.get(i, []), tread=TREAD, rise=RISER, step=STEP, pitch=.52, spans=spans); t.fwd = {4: .1}; t.build(); platforms(G, L, t, wide, 5, 8)
    S = np.linspace(lo(16), hi(16), 90); top_curve(G, L, back, y0, .35, sl, S, lambda s: .9, out=False); t.frontrail(.1, Z - .1, h=1.0, d=.02); band(G, L, -.02, Z + .02, 0, 17.45, 18.35, .35, BEIGE); letters(G, L, "RIVERBANK STAND", 54.2, 66.2, 17.52, .74, 0)
    a, b = Z - 16.3, Z - .15; G.add("ao_paint", [L.strip(a, b, -.03, 17.52, -.03, 18.3)], (226, 226, 222), plain=True); G.add("ao_paint", L.strip(a + .08, b - .08, -.045, 17.58, -.045, 18.24), (24, 24, 26), plain=True); letters(G, L, "REPORT ANTI-SOCIAL BEHAVIOUR - TEXT 0400 TELL US", a + .7, b - .7, 17.72, .4, -.05, col=(240, 240, 238), th=.02, face="C:/Windows/Fonts/segoeuib.ttf")
    band(G, L, 1, Z - 1, t.d(10) + 4.0, t.y(5) - .2, t.y(10) + 1.4, .2, (58, 56, 54))
    PW, PE = 31.0, 87.4          # the lounges at both ends stand forward to these places
    galleries(G, L, .05, Z - .05, 10.4, 17.45, 1.7, [(.4, PW, 2.35, 11.0), (PW, PE, 7.0), (PE, Z - .4, 2.35, 11.0)], [(.4, 39.8, 6.6), (39.8, 50.0, 2.15), (50.0, 69.3, 6.6), (69.3, Z - .4, 2.15)], 4.1, 8.33, z=-.6, up_col=(104, 99, 90), up_r=.2, S0=1.8, rails=lambda: terraces(G, L))
    # the red tier: fifteen rows, eleven before the lounges at both ends with a wall behind them; the front stands higher and further back in the middle
    e1, e2 = 48.2, 71.0; lo2, hi2 = lambda d: -.75 - .07 * (d + 9.6), lambda d: Z + .8 + .07 * (d + 9.6); f = lambda s: s; AS = (14.1, 27.5, 41.7, 54.4, 72.4, 88.5, 103.5)
    M = Tier(G, L, -9.5, 6.15, 15, .78, .305, lo2, hi2, MAROON, [dict(s0=s, s1=s, w=1.2, hoops=True) for s in AS] + [dict(s0=.35, s1=-.1, w=1.1, hoops=True), dict(s0=114.9, s1=115.9, w=1.2, hoops=True)], (), tread=TREAD, rise=RISER, step=STEP, pitch=.52)
    M.gap = .09; M.clear = lambda i: ([(e1, e2), (e1 - .2, e2 + .2, 0)] if i < 3 else [(e1 - .2, e1 + .2, 0), (e2 - .2, e2 + .2, 0)] if i == 3 else []) + ([(-5, PW), (PE, Z + 5)] if i > 10 else []); M.floors().sit().hoops(2, (176, 178, 176), 1.1)
    for a, b in ((lo2(0), PW), (PE, hi2(0))):
        y, d = M.y(11), M.d(11); G.add("ao_paint", L.strip(a, b, d, y - M.ri, d, y), RISER); G.add("ao_paint", L.strip(a, b, d, y, 2.3, y), TREAD); wall(G, L, max(a, .4), min(b, Z - .4), 2.2, y, 11.0, .3, CREAM)
    for s, k in ((PW, 1), (PE, -1)):         # where the rows go on up beside the lounge: the low side wall of the last four rows, its rail
        O = L.at(s, 0, 0); U = L.at(s, 1, 0) - O; G.add("ao_paint", plate([(M.d(11), M.y(11) - .3), (2.3, M.y(11) - .3), (2.3, M.y(14) + .1), (M.d(14), M.y(14) + .1), (M.d(11), M.y(11) + .1)], O, U, UP, L.tan(s) * .12), CREAM, plain=True); handrail(G, [L.at(s, d, M.y(11) + .1 + (d - M.d(11)) / .78 * .305) for d in (M.d(11), M.d(14))], .95)
    for a, b, i, y in ((lo2(-9.6) - .1, e1, 0, 5.75), (e1, e2, 3, 6.6), (e2, hi2(-9.6) + .1, 0, 5.75)):
        d = M.d(i) - .12; band(G, L, a, b, d, y, y + .95, .3, BEIGE); band(G, L, a + (.12 if i or a > 1 else -.3), b + (.3 if not i and b > e2 + 1 else -.12), d - .12, y + .05, y + .9, .12, LED, "ao_led"); yy = M.y(i); M_ = max(yy, y + .9)
        handrail(G, L.at(np.linspace(a + .2, b - .2, 60), d + .2, y + .9), max(.98 + yy - y - .9, .4), (150, 154, 156), 1.6, glass=True)
    for s in (e1, e2): O = L.at(s, 0, 0); U = L.at(s, 1, 0) - O; G.add("ao_paint", plate([(M.d(0) - .1, 5.75), (M.d(3) + .2, 5.75), (M.d(3) + .2, M.y(3) + .5), (M.d(0) - .1, M.y(0) + .55)], O, U, UP, (L.at(s + .15, 0, 0) - O)), BEIGE, plain=True)
    G.add("ao_paint", [L.strip(PW, PE, M.d(15), M.y(14), 7.1, M.y(14)), L.strip(0, e1, -9.3, 5.78, 8, 5.78), L.strip(e1, e2, M.d(3) - .1, 6.55, 8, 6.55), L.strip(e2, Z, -9.3, 5.78, 8, 5.78)], TREAD); G.add("ao_paint", [quad(L.at(s, M.d(3) - .1, 5.78), L.at(s, 8, 5.78), L.at(s, 8, 6.55), L.at(s, M.d(3) - .1, 6.55)) for s in (e1, e2)], TREAD); handrail(G, L.at(np.linspace(PW + 12, PE - 2, 40), M.d(15) + .3, M.y(14)), .95, (206, 208, 206), 1.7); V_ = np.arange(62.95 - 7 * 7.9, Z - 5, 7.9); up_ = (V_ > e1) & (V_ < e2); props(G, L, V_, -3.6, 3.4, np.where(up_, 6.55, 5.78), np.where(up_, 1.32, .88), 4.45)
    river_ends(G, L, rake, back, lo2, hi2); band(G, L, 2, Z - 2, 7.4, 0, 17.4, .3, (66, 63, 60))
    with G.roof(): river_roof(G, L, back, y0, sl)
    south(G, L, back, y0, sl, t)


def black_rows(G, L, a, b, d0, y0, n=3, d9=6.6):
    """the black seats on the terrace behind the boards: three rows, each a step up"""
    for i in range(n):
        d, y = d0 + i * .95, y0 + i * .34; G.add("ao_paint", [L.strip(a, b, d, y, d + .95 if i < n - 1 else d9, y), L.strip(a, b, d, y - .34, d, y)], (128, 122, 112))
        s = np.arange(a + .4, b - .3, .56); s = s[np.abs((s - a) % 6.2 - 3.1) < 2.6]; p = L.at(s, d + .5, y); N = L.nrm(s); T = np.stack([-N[:, 2], 0 * N[:, 0], N[:, 0]], 1); q = lambda u, v, w: p + T * u + N * v + UP * w
        G.add("ao_paint", [quad(*k) for z in range(len(s)) for k in ((q(-.22, -.2, .44)[z], q(.22, -.2, .44)[z], q(.22, .2, .42)[z], q(-.22, .2, .42)[z]), (q(-.22, .2, .4)[z], q(.22, .2, .4)[z], q(.22, .3, .86)[z], q(-.22, .3, .86)[z]))], (34, 34, 36), plain=True)
    for s in np.arange(a + 6.2, b, 6.2): handrail(G, [L.at(s, d0, y0), L.at(s, d0 + .95 * (n - 1), y0 + .34 * (n - 1))], .95, (170, 172, 172), 1.0)


def terraces(G, L):
    """behind the Riverbank Stand's upper boards. The western terrace: three rows of black seats going up to the bar's floor, an aisle every 3.9 m with one hand rail up its middle, a
    row of low hoops along the front and a taller frame before every second aisle. The middle one: a level floor behind a kerb, a rail of dark posts, a pale ribbed wall. Between and
    beside them the glass comes to the front, and there is no rail before it"""
    for u, v in ((39.4, 43.4), (74.9, 78.5)): G.add("ao_paint", [L.strip(u, v, 6.8, 10.4, 6.8, 13.55)] + [quad(L.at(s, 6.8, 10.4), L.at(s, 7.0, 10.4), L.at(s, 7.0, 13.55), L.at(s, 6.8, 13.55)) for s in (u, v)], (150, 140, 118), plain=True)      # between the lounges' glass, behind the red rows
    y0, al = 14.42, [4.85, 8.5, 12.7, 16.35, 20.35, 24.1, 28.1, 32.1, 36.25]; a, b = .5, 39.5; ys = [y0, y0 + .36, y0 + .72, 15.45]; ds = [2.3, 3.12, 3.94, 4.78, 6.58]; WH, BK = (206, 208, 206), (34, 34, 36)
    G.add("ao_paint", [q for i in range(4) for q in (L.strip(a, b, ds[i], ys[i], ds[i + 1], ys[i]), L.strip(a, b, ds[i], (ys[i - 1] if i else y0 - .02) - .02, ds[i], ys[i]))], (150, 144, 132))
    G.add("ao_paint", [quad(L.at(s, ds[i], y0 - .02), L.at(s, ds[i + 1], y0 - .02), L.at(s, ds[i + 1], ys[i]), L.at(s, ds[i], ys[i])) for s in (a, b) for i in range(1, 4)], (128, 122, 112))
    for i in range(3):
        s = np.concatenate([np.arange(u + .27, v - .2, .54) for u, v in zip([a, *[x + .62 for x in al]], [*[x - .62 for x in al], b - 2.4]) if v - u > .5]); q0 = L.at(s, ds[i] + .48, ys[i]); N = L.nrm(s); T = np.stack([-N[:, 2], 0 * N[:, 0], N[:, 0]], 1); q = lambda u, v, w: q0 + T * u + N * v + UP * w
        G.add("ao_paint", [quad(*k) for z in range(len(s)) for k in ((q(-.22, -.2, .44)[z], q(.22, -.2, .44)[z], q(.22, .2, .42)[z], q(-.22, .2, .42)[z]), (q(-.22, .2, .4)[z], q(.22, .2, .4)[z], q(.22, .3, .84)[z], q(-.22, .3, .84)[z]))], BK, plain=True); G.add("ao_steel", [beam(q(0, .05, 0)[z], q(0, .05, .42)[z], .05) for z in range(len(s))], (120, 122, 122))
    B = []
    for x in al:          # half steps between the rows, the rail
        for i in range(3): G.add("ao_paint", [L.strip(x - .6, x + .6, ds[i + 1] - .4, (ys[i] + ys[i + 1]) / 2, ds[i + 1], (ys[i] + ys[i + 1]) / 2), L.strip(x - .6, x + .6, ds[i + 1] - .4, ys[i], ds[i + 1] - .4, (ys[i] + ys[i + 1]) / 2)], (206, 200, 186))
        P = [L.at(x, 2.35, 15.0), L.at(x, 4.82, 16.42)]; B += [beam(P[0], P[1], .05)] + [beam(L.at(x, d, y), L.at(x, d, 15.0 + (d - 2.35) * .575), .05) for d, y in ((2.42, ys[0]), (3.6, ys[1]), (4.75, ys[2]))]
    fr = [(x - .78, x + .78, .84) for x in al[::2]]; free = np.arange(a + .1, b - .8, 1.05); hp = [(s, s + .82, .5) for s in free if all(s + .82 < u - .08 or s > v + .08 for u, v, _ in fr)]
    for u, v, h in fr + hp: B += [beam(L.at(s, 1.95, y0), L.at(s, 1.95, y0 + h), .045) for s in ((u, (u + v) / 2, v) if h > .6 else (u, v))] + [beam(L.at(u, 1.95, y0 + h), L.at(v, 1.95, y0 + h), .045)] + ([beam(L.at(u, 1.95, y0 + h / 2), L.at(v, 1.95, y0 + h / 2), .035)] if h > .6 else [])
    G.add("ao_steel", B, WH)
    u, v = 50.25, 69.1; S = np.linspace(u + .1, v - .1, 15); G.add("ao_paint", [L.strip(u, v, 1.85, 14.4, 1.85, 14.6), L.strip(u, v, 1.85, 14.6, 2.15, 14.6), L.strip(u, v, 2.15, 14.4, 2.15, 14.6)], (206, 200, 186)); G.add("ao_steel", [beam(L.at(s, 2.0, 14.6), L.at(s, 2.0, 15.86), .06) for s in S], (52, 54, 56))
    G.add("ao_steel", [beam(L.at(s, 1.98, y), L.at(t, 1.98, y), .05) for s, t in zip(S[:-1], S[1:]) for y in (15.86, 15.3)], WH); d = 3.9
    G.add("ao_paint", [L.strip(u, v, d, 14.4, d, 16.45), L.strip(u, v, d, 16.45, d + .15, 16.45)], (178, 173, 158), plain=True); G.add("ao_paint", [quad(L.at(s, d - .01, 14.4), L.at(s + .05, d - .01, 14.4), L.at(s + .05, d - .01, 16.4), L.at(s, d - .01, 16.4)) for s in np.arange(u + .3, v, .42)], (120, 116, 106), plain=True)


def river_ends(G, L, rake, back, lo2, hi2):
    """the two ends: three pale walls one over the other, each flat for a step at the front and then climbing with its stair or rows; between them the dark glass turns the corner; the long white awnings under the boards"""
    Z = L.L; navy = (34, 42, 58)
    for s, k, f2 in ((0.0, -1, lo2), (Z, 1, hi2)):
        f = lambda d, s=s: s + 0 * d; i = lambda d, s=s: s - k * .4 + 0 * d; Du = float(back(s)) + .4
        endwall(G, L, f, k, [(0, 17.45), (1.5, 17.45), (Du, rake(Du) - 2.15), (Du, rake(Du) + .3), (0, 18.35)], .35); handrail(G, [L.at(s + k * .17, d, 18.35 + (rake(Du) + .3 - 18.35) * d / Du) for d in np.linspace(.2, Du - .2, 9)], .7, glass=True)
        endwall(G, L, f, k, [(1.6, 13.5), (2.9, 13.5), (5.3, 15.15), (6.3, 15.15), (6.3, 16.65), (4.8, 16.65), (1.6, 14.55)], .35)
        endwall(G, L, i, -k, [(2.0, 14.6), (4.8, 16.5), (6.2, 16.5), (6.2, rake(6.2) - 2.0), (2.0, 17.6)], .1, GLASS, "ao_glass"); endwall(G, L, i, k, [(2.0, 16.9), (6.2, 19.3), (6.2, rake(6.2) - 2.0), (1.4, 17.5)], .08, navy)
        endwall(G, L, i, -k, [(2.35, 11.0), (6.2, 11.0), (6.2, 15.3), (5.3, 15.3), (2.9, 13.6), (2.35, 13.6)], .1, GLASS, "ao_glass"); endwall(G, L, i, k, [(2.0, 13.3), (6.2, 13.3), (6.2, 15.3), (5.3, 15.3), (2.9, 13.6), (2.0, 13.6)], .08, navy)
        endwall(G, L, f, k, [(6.0, 8.6), (7.7, 8.6), (7.55, rake(7.55) - 1.9), (5.8, rake(5.8) - 1.9)], .5, (212, 200, 174)); endwall(G, L, i, k, [(7.5, 0), (Du, 0), (Du, rake(Du) - 2.0), (7.5, rake(7.5) - 2.0)], .2, (62, 60, 58))
        t2 = lambda d: 6.72 + (d + 9.6) * .383; endwall(G, L, f2, k, [(-9.72, 5.75), (-7.9, 5.75), (6.0, 9.35), (6.0, t2(6.0)), (-9.72, 6.7)], .4); w = lambda d, h, o=.5: L.at(float(f2(d)) + k * o, d, t2(d) + h); D = np.linspace(-9.6, 5.6, 9)
        clear(G, [quad(w(p, -.55), w(q, -.55), w(q, .36), w(p, .36)) for p, q in zip(D[:-1], D[1:])]); G.add("ao_steel", [beam(w(d, -.45, .46), w(d, .12, .46), .05) for d in np.linspace(-9.3, 5.4, 13)] + [beam(w(d, h, .36), w(d, h, .5), .05) for d in np.linspace(-9.3, 5.4, 13) for h in (-.4, .05)], (196, 198, 196))
        endwall(G, L, lambda d: s - k * 2.4 + 0 * d, k, [(-3.0, 0), (7.6, 0), (7.6, 9.0), (-3.0, 5.7)], .2, (58, 54, 50))
    for a, b, d0, d1, y0, y1 in ((1.3, 33.5, -1.65, -.75, 12.74, 13.04), (Z - 33.7, Z - .9, .15, -1.65, 13.2, 12.8)):
        u = np.linspace(0, 1, 15); B, F = L.at(a + (b - a) * u, 1.95, 13.5), L.at(a + (b - a) * u, d0 + (d1 - d0) * u, 0) + UP * (y0 + (y1 - y0) * u)[:, None]; w = (236, 232, 222)
        G.add("ao_paint", [grid(np.stack([B, F])), grid(np.stack([B - UP * .1, F - UP * .14])), grid(np.stack([F, F - UP * .14]))] + [quad(B[z], F[z], F[z] - UP * .14, B[z] - UP * .1) for z in (0, -1)], w, plain=True)


def river_roof(G, L, back, y0, sl):
    """the one great shell: a white band leaning back from the front lip, the swelling cloth behind it, thick ribs every 5.7 m with thinner tubes crossing between them"""
    from scipy.interpolate import PchipInterpolator as Pc
    F, K = curve(RF), curve(RB); inn = lambda u: (lambda d: d / np.maximum(np.linalg.norm(d, axis=-1, keepdims=True), 1e-6))((K(u) - F(u)) * [1, 0, 1])
    HB = Pc([0, .12, .3, .5, .7, .88, 1], [.9, 1.9, 3.3, 4.2, 3.8, 3.0, 1.2]); EB_ = lambda u: np.interp(u, [0, .15, .5, .85, 1], [.4, 1.2, 3.2, 2.0, .6]); AM = Pc([0, .1, .25, .4, .55, .7, .85, 1], [0, 4.2, 9.2, 12.8, 14.0, 10.0, 6.4, 0]); a = lambda u: np.clip(arc(np.asarray(u, float)), 0, 1)[..., None]
    edge = lambda u: F(u) + inn(u) * EB_(u)[..., None] + UP * HB(u)[..., None]

    def f(u, v):          # v 1 is over the back tube, the eave goes on past it
        u, v = np.broadcast_arrays(np.asarray(u, float), np.asarray(v, float)); A, B = edge(u), K(u) + UP * .7; w = v[..., None]; h = np.clip(np.sin(np.pi * np.clip(w, 0, 1) ** 1.18), 0, None) ** .7 - np.clip(w - 1, 0, None) * 1.2; return A * (1 - w) + B * w + UP * AM(u)[..., None] * h
    S = Shell(G, f, white=RIVER, steel=(178, 170, 152), under=(236, 233, 224)); S.fabric(66, 24, 0, 1.045, puff=.4, ribs=22, th=.15)
    N, R = 28, 20; col = (186, 178, 160)          # ribs, rows of crossings
    for i in range(1, N): S.line(np.full(23, i / N), np.linspace(.0, 1, 23), .2, .55, 7, col)
    for k in (-1, 1):
        for i in range(-R, N + R + 1, 2):
            t = np.arange(R + 1); u = (i + k * t) / N; m = (u > -1e-6) & (u < 1 + 1e-6)
            if m.sum() > 1: S.line(np.clip(u[m], 0, 1), t[m] / R, .135, .5, 6, col)
    u = np.linspace(0, 1, 81); lip, e = F(u), edge(u); q = inn(u)
    G.add("ao_membrane", [grid(np.stack([lip + UP * .55, e])), grid(np.stack([lip, lip + q * 2.0 + UP * .15]))], (198, 197, 190), plain=True); G.add("ao_membrane", grid(np.stack([lip - q * .06, lip + UP * .55 - q * .06])), (188, 183, 171), plain=True); G.add("ao_membrane", pipe(e + UP * .02, .05, 5), (150, 147, 139), plain=True)
    # the truss along the front: three tubes and the webs between
    w = np.linspace(.015, .985, 57); g = np.clip(a(w) * 4, 0, 1); C1, C2, C3 = F(w) + inn(w) * .5 - UP * .25, F(w) + inn(w) * 2.6 - UP * 1.35 * g, f(w, .045) - UP * .7; G.add("ao_steel", [pipe(C1, .16, 7), pipe(C2, .27, 9), pipe(C3, .16, 6)], TUBE)
    W = []
    for i in range(0, 56, 2): W += [tube(C2[i], C1[i + 1], .12, n=6), tube(C1[i + 1], C2[i + 2], .12, n=6), tube(C2[i], C3[i + 1], .1, n=5), tube(C3[i + 1], C2[i + 2], .1, n=5), tube(C1[i], C3[i], .08, n=5), tube(C1[i + 1], C2[i + 1], .1, n=5)]
    G.add("ao_steel", W, TUBE); m = lambda o, h: F(w[3:-3]) + inn(w[3:-3]) * o - UP * h * g[3:-3]; G.add("ao_steel", [grid(np.stack([m(1.0, .75), m(2.0, .75)])), pipe(m(1.0, -.2), .035, 4), pipe(m(1.95, -.2), .035, 4)], (170, 164, 150))
    for i in list(range(5, 14, 2)) + list(range(30, 51, 3)): o = inn(w[i:i + 1])[0]; d = (C1[i + 1] - C1[i]) / np.linalg.norm(C1[i + 1] - C1[i]); c = C1[i] - UP * .75 + o * .3; G.add("ao_steel", box(c, d * .36, UP * .26, o * .12), (150, 152, 150)); G.add("ao_lamp", box(c - o * .13, d * .31, UP * .21, o * .02), (232, 236, 236), plain=True)
    # the back: the tube, upright and fanned struts from every second rib down to the wall behind the last row
    G.add("ao_steel", pipe(K(np.linspace(0, 1, 61)), .27, 9), TUBE); V = []; uu = np.linspace(.04, .96, 200); ss = np.array([L.loc(c)[0] for c in K(uu)]); o_ = np.argsort(ss); at = lambda x: K(np.array([np.interp(x, ss[o_], uu[o_])]))[0]; ft = lambda x: (lambda b: L.at(x, b + .6, y0 + (b + .05) * sl + 1.27))(float(back(x)))
    for x in np.arange(14.0, 107, 8.8):
        V += [tube(ft(x) - L.tan(x) * z, at(x - z), .1, n=6) for z in (-.22, .22)] + [tube(ft(x), at(x + z), .12, n=6) for z in (-4.4, 4.4)] + [tube(ft(x + z), at(x + z), .09, n=6) for z in (-4.4,)] + [tube(ft(x), at(x + z), .075, n=5) for z in (-2.2, 2.2)]
    G.add("ao_steel", V, TUBE)
    # the hung loudspeakers by the front truss (one placed from two photos, 49.5 33.7 80.9)
    for x in (.28, .487, .70):
        o = inn(np.array([x]))[0]; c = F(np.array([x]))[0] + o * 3.4 - UP * 3.0; G.add("ao_steel", [box(c - UP * .24 * i + o * .035 * i * i, np.cross(UP, o) * .42, UP * .1, o * .2) for i in range(8)] + [beam(c + UP * .2, c + UP * 2.4, .05), beam(c - UP * 1.8, c + UP * 1.6 + o * 3.0, .05)], (222, 220, 212))


def south(G, L, back, y0, sl, t):
    """the back of the riverbank stand from the photos of the South Gate: grey louvres and white raking struts under the last rows, the long rounded bronze box with
    its glass and two screens, raking columns under it, the dark glass entrance, sandstone piers with a slot of glass at both sides"""
    n = 60; S = np.linspace(-2, L.L + 2, n); d = back(np.clip(S, 0, L.L)) + .4; y = y0 + (d - .35) * sl; P = L.at(S, d, y); N = L.nrm(S); H = np.maximum(y - 22.6, .5)
    # a white beam round the top edge; under it the rows' own stepped underside, a pale raking beam and a white post every eleven metres
    u = lambda o, h: P + N * o + UP * h; rk = lambda d: y0 + (d - .35) * sl; CON = (206, 200, 186)
    G.add("ao_paint", [grid(np.stack([u(.0, -1.15), u(.12, .5)])), grid(np.stack([u(.0, -1.15), u(-1.0, -1.15 - 1.0 * sl)]))], CON, plain=True); G.add("ao_paint", grid(np.stack([u(.12, .5), u(.3, 1.0)])), (120, 118, 112), plain=True); G.add("ao_steel", pipe(u(.2, 1.25), .26, 9), TUBE); q = L.L; m = np.arange(4, q - 4, 1.1)
    G.add("ao_steel", [beam(L.at(x, back(x) + .5, rk(back(x) + .4) + .55), L.at(x, back(x) + .85, rk(back(x) + .4) + .98), .05) for x in m], (222, 222, 216))
    for s in np.arange(14.0, 107, 8.8):
        b_ = float(back(s)); O = L.at(s, 0, 0) - L.tan(s) * .22; A = L.at(s, 1, 0) - L.at(s, 0, 0); G.add("ao_paint", plate([(14, rk(14) - .5), (b_, rk(b_) - .7), (b_, rk(b_) - 2.0), (b_ - 1.6, rk(b_ - 1.6) - 2.6), (14, rk(14) - 2.2)], O, A, UP, L.tan(s) * .44), CON, plain=True)
        y1 = rk(b_) + .3; a, b = L.at(s, b_ + .5, y1), L.at(s, b_ + .5 - .3 * (y1 - 22.4), 22.4); v = (a - b) / np.linalg.norm(a - b); G.add("ao_steel", [tube(b, a - v * 1.5, .19, .23, 10), beam(a - v * 1.6, a + UP * .7, .5, .42)], (236, 236, 230))
    q = np.linspace(8, L.L - 8, 60); d = np.minimum(21.7, back(q) - 2.5); G.add("ao_steel", pipe(L.at(q, d, rk(d) - 2.75), .17, 8), (232, 232, 226))
    # the box: its face leans out 11 degrees over the forecourt, the ends blunt; measured from two photos of 2026
    c, hw, BRONZE, LIP, SEAM = 62.65, 23.7, (90, 58, 58), (108, 58, 50), (60, 38, 38); D = 48.0; D0 = lambda y: 47.1 + (y - 10.2) * .2024
    s = np.unique(np.r_[np.linspace(c - hw + .7, c + hw - .7, 67), c - hw + .7 * np.linspace(0, 1, 6) ** 2, c + hw - .7 * np.linspace(0, 1, 6) ** 2, 42.6, 82.3, 49.8, 74.3]); dr = .7 - np.sqrt(np.maximum(.49 - np.maximum(np.abs(s - c) - hw + .7, 0) ** 2, 0)); X = lambda o, y: L.at(s, D0(y) - o - dr, y)
    low = [X(o, y) for o, y in ((14, 8.8), (2.8, 8.8), (1.5, 8.88), (.6, 9.25), (.12, 9.85), (0, 10.4))]; top = [X(o, y) for o, y in ((0, 18.8), (0, 21.1), (.2, 21.65), (.7, 22.0), (16, 22.05))]; m = (s > 42.59) & (s < 82.31); a, b = np.flatnonzero(m)[[0, -1]]
    G.add("ao_paint", grid(np.stack(low[1:])), LIP, plain=True); G.add("ao_paint", grid(np.stack(low[:2])), (44, 34, 34), plain=True); G.add("ao_paint", grid(np.stack(top)), BRONZE, plain=True); G.add("ao_steel", pipe(top[3] + UP * .03, .09, 6), (226, 226, 222))
    for q in (slice(0, a + 1), slice(b, None)): G.add("ao_paint", grid(np.stack([low[-1][q], top[0][q]])), BRONZE, plain=True)
    for i in (0, -1): V = [p[i] for p in low] + [p[i] for p in top]; m_ = sum(V) / len(V); G.add("ao_paint", np.array([[m_, x, y] for x, y in zip(V, V[1:] + V[:1])]), (58, 40, 40), plain=True)      # the blunt ends
    for y in np.arange(10.95, 18.5, .56):          # the lines between its sheets
        for q in (slice(0, a + 1), slice(b, None)): p = X(-.012, y)[q]; G.add("ao_paint", grid(np.stack([p, p + UP * .035])), SEAM, plain=True)
    for y in np.arange(19.2, 21.1, .56): p = X(-.012, y); G.add("ao_paint", grid(np.stack([p, p + UP * .035])), SEAM, plain=True)
    f = lambda s_, y, o=0.: L.at(s_, D0(y) - o, y); k_ = "C:/Windows/Fonts/segoeuib.ttf"; wt = (232, 232, 228); face = lambda s_: ((lambda r, v: (r, v, np.cross(r, v)))(-L.tan(s_), (f(s_, 16) - f(s_, 14)) / 2.0))
    def sign(t, s0, s1, y0, h, th): g = word(t, k_); r, v, n_ = face((s0 + s1) / 2); n_ = n_ if n_ @ L.nrm(c) > 0 else -n_; O = f((s0 + s1) / 2, y0, -th); w_ = np.linalg.norm(f(s1, y0) - f(s0, y0)); x0, _, x1, _ = g.bounds; G.add("ao_paint", plate(shapely.affinity.translate(g, -(x0 + x1) / 2, 0), O, r * w_ / (x1 - x0), v * h, -n_ * th), wt, plain=True)
    for m0 in (84.2, 41.1):          # the sponsor's name at both ends: ring and wing, three lines
        sign("NRMA", m0 + 1.86, m0 - 1.86, 15.18, 1.17, .16); sign("INSURANCE", m0 + 1.23, m0 - 1.23, 13.37, .53, .08); sign("PLAZA", m0 + 1.24, m0 - 1.24, 12.2, .71, .1); r, v, n_ = face(m0)
        for r0 in (1.06, 1.22, 1.38): G.add("ao_paint", [pipe(np.array([f(m0, 15.75, -.07) + r * r0 * .88 * np.cos(z) + v * r0 * np.sin(z) for z in t_]), .05, 4) for t_ in (np.linspace(.55, np.pi - .55, 14), np.linspace(np.pi + .45, 2 * np.pi - .45, 14))], wt, plain=True)
        for r0, h in ((.12, .5), (.34, .54), (.58, .52), (.84, .42)): G.add("ao_paint", [beam(f(m0, 17.08, -.08) + r * z * r0 * .7, f(m0, 17.08 + h, -.08) + r * z * r0, .14, .08) for z in (-1, 1)], wt, plain=True)
    # the opening: bronze reveals a metre deep, a dark panel with a screen at each end, the glass between them almost flush
    lo, hi, gl, gh = X(0, 10.4)[a:b + 1], X(0, 18.8)[a:b + 1], X(1.0, 10.4)[a:b + 1], X(1.0, 18.8)[a:b + 1]; G.add("ao_paint", [grid(np.stack([lo, gl])), grid(np.stack([hi, gh])), quad(lo[0], gl[0], gh[0], hi[0]), quad(lo[-1], gl[-1], gh[-1], hi[-1])], (66, 40, 38), plain=True); w_ = s[a:b + 1]
    for q in (w_ <= 49.81, w_ >= 74.29): G.add("ao_paint", grid(np.stack([gl[q], gh[q]])), (34, 34, 36), plain=True)
    q = (w_ >= 49.79) & (w_ <= 74.31); P0, P1 = X(.35, 10.4)[a:b + 1][q], X(.35, 18.8)[a:b + 1][q]; G.add("ao_glass", grid(np.stack([P0, P1])), (30, 36, 36), plain=True); G.add("ao_paint", [quad(P0[i_], gl[q][i_], gh[q][i_], P1[i_]) for i_ in (0, -1)], (34, 34, 36), plain=True)
    u = np.linspace(49.8, 74.3, 17); G.add("ao_steel", [beam(f(x, 10.4, .28), f(x, 18.8, .28), .09, .12) for x in u] + [pipe(np.array([f(x, y, .3) for x in u]), .045, 4) for y in (12.0, 14.6, 17.5)], (58, 62, 62))
    for s0, s1 in ((51.2, 45.2), (80.3, 74.6)):        # the two screens
        A, B, C = f(s0, 11.35, .7), f(s1, 11.35, .7), f(s0, 17.9, .7); r = B - A; v = C - A; n_ = np.cross(r, v); n_ = n_ / np.linalg.norm(n_) * np.sign(n_ @ L.nrm(c)); G.add("ao_steel", plate([(-.03, -.03), (1.03, -.03), (1.03, 1.03), (-.03, 1.03)], A, r, v, -n_ * .28), (24, 24, 26)); Q_ = lambda x, y, o=.03: A + r * x + v * y + n_ * o; pane = lambda x0, x1, y0_, y1_, o, col: G.add("ao_paint", quad(Q_(x0, y0_, o), Q_(x1, y0_, o), Q_(x1, y1_, o), Q_(x0, y1_, o)), col, plain=True)
        pane(0, 1, 0, 1, .03, (16, 17, 20)); pane(.03, .97, .1, .97, .04, (150, 150, 139)); R_, V_ = np.linalg.norm(r), np.linalg.norm(v)          # switched on, in the plain tone of its picture, with the only words that stay the same: the ground's name
        g = word("ADELAIDE OVAL", k_); x0, y0_, x1, y1_ = g.bounds; k0 = .42 * R_ / (x1 - x0); G.add("ao_paint", plate(shapely.affinity.translate(g, -(x0 + x1) / 2, -y0_), Q_(.5, .34, .07), r / R_ * k0, v / V_ * k0 * 1.35, -n_ * .03), wt, plain=True)
        for x in (.1, .86): G.add("ao_paint", box(Q_(x, 1.078, .2), r / R_ * .3, v / V_ * .24, n_ * .2), (22, 22, 24), plain=True)
    m = np.linspace(c - hw + 1.2, c + hw - 1.2, 30); q = L.at(m, 46.4, 22.05); G.add("ao_steel", [beam(p, p + UP * 1.1, .05) for p in q], (150, 158, 158)); clear(G, grid(np.stack([q, q + UP * 1.05]))); G.add("ao_steel", pipe(q + UP * 1.1, .035, 5), (196, 206, 206))
    for a_, b_ in ((86.0, 92.0), (33.0, 39.2)): band(G, L, a_, b_, 38.6, 0, 20.6, -.3, (50, 58, 70))
    # the forecourt: paving that climbs two metres to the gate, solved from the bollards of outside_2026
    u, v = np.linspace(4, 122, 60), np.r_[np.linspace(0, .94, 15), 1.]; P = np.stack([L.at(u, 28 + (PAVED(u) - 28) * x, 0) for x in v]); fade = np.interp(u, (6, 22, 90, 99), (0, 1, 1, 0)); P[..., 1] = np.minimum(PLAZA(P[..., 0], P[..., 2]), 2.12) * fade - .06 * (fade < 1) * (1 - fade); P[..., 1] = np.maximum(P[..., 1], -.05); P[-1, :, 1] -= .14; G.add("ao_paving", grid(P), (188, 174, 152))
    # raking columns
    for s, a, b in ((74.2, 74.7, 73.2), (66.8, 66.5, 67.4), (58.7, 57.4, 60.1), (50.5, 48.1, 53.0)):
        f = L.at(s, D - 5, 1.6); G.add("ao_paint", [beam(f, L.at(a, D - 3.6, 8.7), .95, 1.15), beam(f, L.at(b, D - 7.2, 8.7), .95, 1.15)], (206, 198, 182), plain=True)
    # the entrance and the kiosks beside it, all under the box
    E = np.linspace(c - hw - 1, c + hw + 1, 25); p = L.at(E, D - 12, 0); G.add("ao_glass", grid(np.stack([p, p + UP * 8.4])), (24, 28, 29), plain=True); G.add("ao_steel", [beam(x + O * .06, x + O * .06 + UP * 8.4, .12) for x, O in zip(p, L.nrm(E))] + [pipe(p + L.nrm(E) * .06 + UP * h, .07, 4) for h in (2.6, 4.2)], (58, 60, 60))
    band(G, L, 51, 73, D - 11.7, 4.7, 7.2, -.15, (44, 46, 48)); [letters(G, L, "Adelaide Oval", q0, q1, 6.15, .42, D - 11.55, col=(112, 138, 146), th=-.05, face="C:/Windows/Fonts/segoeui.ttf") for q0, q1 in ((71.95, 69.15), (54.6, 51.8))]; letters(G, L, "South Gate", 64.4, 60.2, 5.45, 1.2, D - 11.55, col=(226, 226, 224), th=-.08, face="C:/Windows/Fonts/segoeui.ttf")
    for a, b, tx in ((76.6, 88.0, "Ticket Office"), (35.0, 48.1, "Café")):
        x = np.r_[a - .4 + .9 * (1 - np.cos(np.linspace(0, np.pi / 2, 6))), np.linspace(a + 1.5, b - 1.5, 6), b + .4 - .9 * (1 - np.cos(np.linspace(np.pi / 2, 0, 6)))]; o = np.r_[.9 * (1 - np.sin(np.linspace(0, np.pi / 2, 6))), np.zeros(6), .9 * (1 - np.sin(np.linspace(np.pi / 2, 0, 6)))]
        ring_ = lambda e_, y: np.concatenate([L.at(x[:1], D - 11.0, y), L.at(x, D - 5.4 - o - e_, y), L.at(x[-1:], D - 11.0, y)]); G.add("ao_paint", grid(np.stack([ring_(0, 5.0), ring_(0, 7.3)])), (124, 124, 126), plain=True); G.add("ao_paint", [grid(np.stack([ring_(-.012, y), ring_(-.012, y + .03)])) for y in (5.75, 6.5)], (86, 86, 88), plain=True); G.add("ao_glass", grid(np.stack([ring_(.75, 3.15), ring_(.75, 5.0)])), (54, 50, 78), plain=True)
        G.add("ao_steel", [grid(np.stack([ring_(.35, 1.5), ring_(.35, 3.1)])), grid(np.stack([ring_(.25, 3.1), ring_(.8, 3.1)])), grid(np.stack([ring_(.25, 3.02), ring_(.25, 3.1)]))], (172, 172, 170)); G.add("ao_paint", grid(np.stack([ring_(0, 5.0), ring_(1.2, 5.0)])), (60, 60, 62), plain=True); G.add("ao_steel", [beam(L.at(u_, D - 6.1, 3.1), L.at(u_, D - 6.1, 5.0), .09) for u_ in np.arange(a + 1.2, b - .9, 1.5)], (70, 72, 74)); G.add("ao_paint", L.strip(a - .4, b + .4, D - 11, 7.3, D - 6.3, 7.3), (90, 90, 92), plain=True)
        if tx == "Café": O = L.at(37.5, D - 5.15, 7.2); t_ = np.linspace(0, 2 * np.pi, 29)[:-1]; G.add("ao_paint", plate([(1.1 * np.cos(q_), 1.1 * np.sin(q_)) for q_ in t_], O, -L.tan(37.5), UP, -L.nrm(37.5) * .12), (234, 234, 230), plain=True); letters(G, L, "CAFE", 38.3, 36.7, 7.0, .55, D - 5.1, col=(40, 40, 42), th=.03)
        elif tx: letters(G, L, tx, 84.1, 80.0, 5.75, .95, D - 5.35, col=(226, 226, 224), th=-.08, face="C:/Windows/Fonts/segoeui.ttf")
    G.add("ao_paint", L.strip(-1, L.L + 1, 7.4, 22.4, 33, 22.4), (120, 116, 108)); STONE = (212, 189, 158)
    # the piers either side and the plain walls out to the stand's ends
    def block(P0, P1, w, y, col, mat="ao_paint", foot=0, courses=True):
        P0, P1 = np.array([P0[0], 0, P0[1]], float), np.array([P1[0], 0, P1[1]], float); T = P1 - P0; T /= np.linalg.norm(T); o = np.cross(T, UP); o = o if o @ (P0 + P1) < 0 else -o; q = [P0, P1, P1 + o * w, P0 + o * w]
        ys = np.r_[np.arange(foot, y - .5, .92), y] if courses else np.array([foot, y])          # sandstone laid in broad courses, no two next to each other alike
        for k, (h0, h1) in enumerate(zip(ys[:-1], ys[1:])): v = (1.0, .955, 1.015, .975, .94, 1.0, .965)[(k * 3) % 7] if courses else 1.0; G.add(mat, [quad(a + UP * h0, b + UP * h0, b + UP * h1, a + UP * h1) for a, b in zip(q, q[1:] + q[:1])], tuple(min(255, c * v) for c in col), plain=True)
        G.add(mat, quad(*(v + UP * y for v in q)), col, plain=True)
    for A, B, m_ in (((-20.9, 151.4), (-10.4, 152.4), 0), ((75.2, 135.3), (83.2, 128.5), 1)):       # west pair, east pair: a wide pier next to the box, the glass, a narrow pier
        A, B = np.array(A), np.array(B); f = lambda u: A + (B - A) * (1 - u if m_ else u); T = (B - A) / np.linalg.norm(B - A); n_ = np.array([-T[1], T[0]]); n_ = n_ if n_ @ (A + B) > 0 else -n_; g = lambda u, d_: f(u) - n_ * d_
        lim = lambda u0, u1, *a_, d_=0.: block(*((g(u0, d_), g(u1, d_)) if not m_ else (g(u1, d_), g(u0, d_))), *a_)
        lim(0, .205, 9, 29.9, STONE); lim(.665, 1, 13, 29.9, STONE); lim(.205, .665, 9, 25.9, (52, 66, 72), "ao_glass", 0, False, d_=1.1); lim(.205, .665, 11, 31.0, (214, 218, 218), "ao_paint", 25.9, False)
        G.add("ao_paint", [beam(np.r_[g(.205, -.02), y][[0, 2, 1]], np.r_[g(.665, -.02), y][[0, 2, 1]], .03, .035) for y in np.arange(26.5, 30.9, .62)], (168, 174, 174), plain=True)          # the joints of the pale metal head
        G.add("ao_steel", [beam([g(.215, 1.0)[0], h, g(.215, 1.0)[1]], [g(.655, 1.0)[0], h, g(.655, 1.0)[1]], .12) for h in np.arange(3, 25.8, 2.4)] + [beam([g(u_, 1.0)[0], 0, g(u_, 1.0)[1]], [g(u_, 1.0)[0], 25.9, g(u_, 1.0)[1]], .1) for u_ in (.23, .435, .64)], (62, 68, 70))
    # the pylon on the plaza: a tapering stone slab, the blue box on it
    HO.pylon(G, PYLON[0], PYLON[1], 15.4, 1.28, 3.0, (9.5, 14.1), (3.9, 7.5), True)
    for x, z in BOLLARDS: p = np.array([x, PLAZA(x, z), z]); G.add("ao_steel", tube(p - UP * .35, p + UP * 1.02, .075, n=8), (196, 198, 196)); G.add("ao_steel", tube(p + UP * 1.02, p + UP * 1.04, .078, .01, 8), (206, 208, 206))
    # the dark steel stair behind the west pier
    q = [np.array(v, float) for v in ((-36.5, 0, 138.5), (-38.9, 0, 143.6), (-32.5, 0, 147.0), (-21.3, 0, 150.4), (-19.6, 0, 144.4))]; DK = (40, 40, 42); H = 24.4; cn = sum(q) / 5
    for h in np.arange(0.0, 22, 3.5): G.add("ao_paint", [np.array([[cn + UP * (h + z), a + UP * (h + z), b + UP * (h + z)] for a, b in zip(q, q[1:] + q[:1])]) for z in (.12, -.12)] + [grid(np.stack([np.array(q[:]) + UP * (h - .12), np.array(q[:]) + UP * (h + .12)]))], (54, 54, 56), plain=True)
    e_ = [(a + (b - a) * v, a, b) for a, b in zip(q, q[1:]) for v in np.arange(0, .999, .62 / np.linalg.norm(b - a))]; G.add("ao_steel", [beam(p, p + UP * H, .1, .16) for p, _, _ in e_] + [pipe(np.array(q) + UP * y, .035, 4) for h in np.arange(0.0, 24, 3.5) for y in (h + .55, h + 1.05)], DK)
    G.add("ao_paint", [grid(np.stack([np.array(q) + UP * (H + .12 * z), np.array(q) * (1.002, 1, 1.002) + UP * (H + .12 * z + .09)])) for z in range(9)], (34, 34, 36), plain=True); G.add("ao_paint", np.array([[cn + UP * (H + 1), a + UP * (H + 1), b + UP * (H + 1)] for a, b in zip(q, q[1:] + q[:1])]), (48, 48, 50), plain=True)
    G.add("ao_paint", [grid(np.stack([np.array([q[0], q[4]]) + UP * h, np.array([q[0], q[4]]) + UP * (h + 2.2)])) for h in np.arange(.1, 24, 3.5)], (48, 48, 50), plain=True)
    A, B = q[2] + (q[3] - q[2]) * .1, q[2] + (q[3] - q[2]) * .85; n_ = np.cross(UP, B - A); n_ /= np.linalg.norm(n_); n_ = n_ if n_ @ cn < 0 else -n_
    for h in np.arange(0.0, 20.5, 3.5):          # two flights to a floor, one behind the other
        for P0, P1, o, y in ((A, B, .9, h), (B, A, 2.4, h + 1.75)): G.add("ao_paint", [quad(P0 + n_ * (o + z) + UP * y, P1 + n_ * (o + z) + UP * (y + 1.75), P1 + n_ * (o + z) + UP * (y + 2.1), P0 + n_ * (o + z) + UP * (y + .35)) for z in (0, 1.2)] + [quad(P0 + n_ * o + UP * (y + .3), P1 + n_ * o + UP * (y + 2.05), P1 + n_ * (o + 1.2) + UP * (y + 2.05), P0 + n_ * (o + 1.2) + UP * (y + .3))], (62, 62, 64), plain=True)
    for a, b, dd in ((0, 35, 29.0), (86, L.L, 27.5)):
        band(G, L, a, b, dd, 0, 5.0, -.4, STONE); band(G, L, a, b, dd - .5, 5.0, 17.8, -.2, (62, 76, 80), "ao_glass"); band(G, L, a, b, dd, 17.8, 22.5, -.5, (196, 190, 176)); G.add("ao_steel", [beam(L.at(x, dd - .45, 5.0), L.at(x, dd - .45, 17.8), .12) for x in np.arange(a, b, 2.4)] + [beam(L.at(x, dd - .45, h), L.at(min(x + 5, b), dd - .45, h), .3, .3) for x in np.arange(a, b, 5) for h in (9.2, 13.4)], (92, 98, 98))


BOLLARDS = [(20.49 + 2.961 * i - .306 * j, 182.32 - .447 * i - 2.245 * j) for i in range(8) for j in range(6)]          # the steel posts before the gate, solved from the photo of 2026
SHEET = lambda u: np.interp(u, (4, 30, 46, 62, 122), (57, 57, 67, 78, 78))          # how far out from the river stand the land is its forecourt (the satellite's joint line)
PAVED = lambda u: np.interp(u, (4, 30, 38, 122), (57, 57, 50.5, 50.5))          # how far of that the model paves: to just past the stand's front; the painted land goes on from there
PLAZA = lambda x, z: .894 - .001 * (x - 40) - .059 * (z - 170)
PYLON = ([55.8, 0, 167.0], [.8, 0, .6])
WALK, FLOOR = 1.72, .07          # the walk behind the eight front rows of the west side; the way behind the fence
WEST_UP = lambda s: np.interp(s % LAP, (271, 277), (2.2, WALK))          # it climbs to the wide steps at the south end
RIVER_DOORS = [6.9, 17.8, 30.0, 41.75, 53.85, 66.0, 77.9, 89.7, 102.0, 113.3]


# ------------------------------------------------------------------------------------------------ low seats, boards, corners
def behind(a, b):
    """the way behind the fence: 7 cm over the turf at the boards, falling to the first row's floor"""
    return [RING.strip(a, b, .5, .17, 1.12, .15), RING.strip(a, b, 1.12, .15, 1.46, FLOOR + .002)]


def west_tones(G):
    """what is left of the first model's back wall: its brick takes the new front's red, its bright ivy the bare brown creeper of back_west_2023"""
    done = set(); d = np.dtype("<f4")
    for p in G.k.find("", "ao_brick") + G.k.find("", "ao_ivy"):
        i = p.src["attributes"].get("COLOR_0"); a = G.k.j["accessors"][i]; v = G.k.j["bufferViews"][a["bufferView"]]; w = {"VEC3": 3, "VEC4": 4}[a["type"]]
        assert a["componentType"] in (5126, 5123, 5121), a; dt = {5126: "<f4", 5123: "<u2", 5121: "u1"}[a["componentType"]]; one = {5126: 1., 5123: 65535, 5121: 255}[a["componentType"]]; it = np.dtype(dt).itemsize; o = v.get("byteOffset", 0) + a.get("byteOffset", 0); st = v.get("byteStride") or it * w
        go = p.V.mean(1)[:, 0] < -60; ids = np.unique(p.T[go]); b = bytearray(G.k.b) if not isinstance(G.k.b, bytearray) else G.k.b; G.k.b = b; c = np.array([.37, .082, .042]) if p.mat == "ao_brick" else np.array([.23, .15, .105])
        for q in ids: b[o + q * st:o + q * st + 3 * it] = (c * one).astype(dt).tobytes()
    G.k.b = bytes(G.k.b)


def lower(G):
    at = lambda *p: RING.loc(p)[0] % LAP
    # east and riverbank: 18 rows running back under the red tier, the race at the south-east corner between them
    r0, r1 = 169.9, 174.7; E0 = 34.3; W1 = 266.0; race = (r0 - .3, r1 + .3)
    ais = [45.7, 58.7, 73.0, 85.5, 99.8, 113.8, 127.8, 141.2, 154.8, 167.9, 179.7, 190.5, 199.5, 210.5, 231.9, 240.7, 252.1, 261.1]; A = [dict(s0=s, s1=s, w=1.0, sub=1, hoops=False) for s in ais if s < W1 - 1.5] + [dict(s0=221.6, s1=221.6, w=1.0, sub=1, a=14, hoops=False)]
    t = Tier(G, RING, 1.45, FLOOR, 18, .875, .205, lambda d: E0, lambda d: W1, PALE, A, clear=lambda i: ([race] if i < 14 else []) + ([(205.0, 207.7), (233.3, 236.0)] if i < 9 else []) + ([(221.0, 223.9)] if 7 <= i < 14 else []) + ([(220.6, 224.2, 0)] if 7 <= i < 18 else []) + ([(204.75, 207.95, 0), (233.05, 236.25, 0)] if i < 9 else []) + ([(race[0] - .15, race[1] + .15, 0)] if i < 14 else []), tread=TREAD, rise=RISER, step=STEP, pitch=.5); t.fwd = {6: .1}; t.floors().sit(); yl = t.y(17); de = t.d(18)
    G.add("ao_paint", [*behind(E0, W1), RING.strip(E0, W1, de, yl, 27, yl)], RISER)
    S = np.arange(E0 + 1, W1 - 1, 2.2); P = RING.at(S, de + .1, yl); G.add("ao_steel", [beam(p, p + UP * 1.05, .045) for p in P] + [beam(p + UP * 1.05, q + UP * 1.05, .05) for p, q in zip(P[:-1], P[1:])], (150, 152, 152))
    tunnel(G, r0, r1, t, 14, (52, 66, 88)); gate(G, r0, r1)
    for a, b, d in ((205.0, 207.7, 8), (233.3, 236.0, 8)): race_(G, t, a, b, d, a < 210)
    vomit(G, t, 221.0, 223.9)
    # the river end's side wall, glass and rail on it; the wide steps up from the walk, their pale side wall
    O = RING.at(W1, 0, 0); U = RING.at(W1, 1, 0) - O; G.add("ao_paint", plate([(1.45, 0), (de, 0), (de, yl + .42), (1.45, .5)], O, U, UP, RING.at(W1 + .25, 0, 0) - O), (176, 174, 168), plain=True)
    handrail(G, [RING.at(W1 + .12, d, .5 + (d - 1.45) / (de - 1.45) * (yl - .08)) for d in np.linspace(1.6, de, 8)], .62, (176, 180, 180), 1.5, glass=True)
    y0, y1, m, s9, f0 = 2.2, 3.2, 6, 271.45, 15.6; r = lambda i: f0 + .32 * i
    G.add("ao_paint", [q for i in range(m) for q in (RING.strip(W1 + .25, s9, r(i), y0 + (y1 - y0) * (i + 1) / m, r(i + 1), y0 + (y1 - y0) * (i + 1) / m), RING.strip(W1 + .25, s9, r(i), y0 + (y1 - y0) * i / m, r(i), y0 + (y1 - y0) * (i + 1) / m))], (186, 184, 180), plain=True)
    G.add("ao_paint", [RING.strip(W1, s9, r(m), y1, 31, y1), RING.strip(W1 - 9, W1 - .32, de, yl, 31, yl)] + [RING.strip(W1 - .32, W1, de, y1 + .175, 31, y1 + .175)], (150, 146, 142)); G.add("ao_paint", [quad(RING.at(s, de, a), RING.at(s, 31, a), RING.at(s, 31, b), RING.at(s, de, b)) for s, a, b in ((W1, y1, y1 + .175), (W1 - .32, y1 + .175, yl))], RISER); G.add("ao_paint", RING.strip(W1 - 9, W1 + .1, de + .02, 2.0, de + .02, yl), RISER)
    q = [(15.3, y0 - .1), (30.5, y0 - .1), (30.5, y1 + 1.36), (r(m) + .1, y1 + 1.34), (15.5, y0 + .8), (15.3, y0 + .7)]; O = RING.at(s9, 0, 0); U = RING.at(s9, 1, 0) - O; G.add("ao_paint", plate(q, O, U, UP, RING.at(s9 + .3, 0, 0) - O), (140, 142, 142), plain=True); G.add("ao_paint", RING.strip(s9 + .3, 276, 15.3, y0, 30, y0), (150, 146, 142))
    O = RING.at(s9, 0, 0); U = RING.at(s9, 1, 0) - O; N = -(RING.at(s9 + .3, 0, 0) - O) / .3; g = word("NO STANDING IN THIS AREA", "C:/Windows/Fonts/bahnschrift.ttf"); x0, _, x1, _ = g.bounds; f_ = 1.9 / (x1 - x0); G.add("ao_paint", box(O + U * 21.05 + UP * 4.17 + N * .02, U * 1.05, UP * .17, N * .02), (24, 24, 26), plain=True); G.add("ao_paint", plate(g, O + U * 22.0 + UP * 4.08 + N * .045, -U * f_, UP * .18, N * .006), (226, 226, 222), plain=True)
    for s in (W1 + .5, 268.1, 269.8, s9 - .25): a, b, c = RING.at(s, r(0) - .3, y0), RING.at(s, r(m) + .1, y1), RING.at(s, r(m) + .5, y1); G.add("ao_steel", [beam(a, a + UP * .92, .05), beam(b, b + UP * .92, .05), beam(a + UP * .92, b + UP * .92, .055), beam(b + UP * .92, c + UP * .92, .055), beam(c + UP * .92, c + UP * .7, .05)], (196, 198, 198))
    for d in (19.5, 22.5, 25.5): a, b = RING.at(W1 + .4, d, y1), RING.at(W1 - .7, d, yl); G.add("ao_steel", [beam(a, a + UP * .92, .05), beam(b, b + UP * .92, .05), beam(a + UP * .92, b + UP * .92, .055)], (196, 198, 198))
    # west: eight rows before the brick walls and the pavilion
    W2 = 425.4; g1, g2 = (324.62, 328.2), (369.83, 373.52)
    f = [280.6, 289.1, 300.0, 311.0, 323.8, 335.7, 349.16, 362.4, 374.2, 386.4, 397.1, 408.0, 422.5]; dug = (336.3, 361.8)
    B = Tier(G, RING, 1.45, .07, 9, .82, .1833, lambda d: W1 + .26, lambda d: W2, PALE, [dict(s0=s, s1=s, w=1.0, sub=1, hoops=False) for s in f] + [dict(s0=W1 + .93, s1=W1 + .93, w=1.35, sub=1, hoops=False)], clear=lambda i: [(g1[0] + .15, g1[1] - .2), (g2[0] + .15, g2[1] - .2), (g1[0] - .15, g1[1] + .15, 0), (g2[0] - .15, g2[1] + .15, 0)] + ([dug] if i < 5 else []), tread=TREAD, rise=RISER, step=STEP, pitch=.5); B.floors().sit()
    G.add("ao_paint", [*behind(W1, W2), RING.strip(W1, W2, 1.45, 0, 1.45, FLOOR)], RISER); walk(G, B, W1 + .26, W2, W1 + 1.6, (g1, g2)); bins(G)
    for g in (g1, g2): sunk(G, g[0], g[1], g is g1)
    open_floor(G)
    dugouts(G, dug, B)
    north(G, W2, E0)
    fence(G)


def north(G, W2, E0):
    """the north seats in eight blocks with straight aisles (satellite), the race beside the brick stand, the lit screen on the hill"""
    s0, s1, s2 = 430.4, LAP + 20.9, LAP + E0 - .02; k = G.k; k.drop("ao_seats_8", "")
    for p in k.find("ao_hill"):
        c = p.V.mean(1); m = (c[:, 1] < 7) & (c[:, 2] < -50) & (c[:, 0] < 36)
        if not m.any(): continue
        i = np.flatnonzero(m); d = out_of(c[i][:, [0, 2]]); hi = p.V[i][..., 1].max(1)
        if p.mat == "ao_concrete": p.keep[i[(d < 13.7) & (hi < 3.25)]] = False
        if p.mat == "ao_steel": p.keep[i[d < 17.2]] = False
    ais = [451.4, 462.9, 474.8, 486.0, 497.7, 509.5]; A = [dict(s0=s, s1=s, w=1.5, sub=1, hoops=False) for s in ais] + [dict(s0=s1 - .85, s1=s1 - .85, w=1.7, sub=1, hoops=False)]
    t = Tier(G, RING, 1.45, FLOOR, 14, .875, .21, lambda d: s0 - .075 * (d - 1.45), lambda d: s1, PALE, A, tread=TREAD, rise=RISER, step=STEP, pitch=.55); t.edge = (.4, .12); t.floors().sit()
    u = Tier(G, RING, 1.45, FLOOR, 18, .875, .205, lambda d: s1 + (.3 if d > 12.85 else 0), lambda d: s2 + .3, PALE, [dict(s0=LAP + 32.1, s1=LAP + 32.1, w=1.5, sub=1, hoops=False)], tread=TREAD, rise=RISER, step=STEP, pitch=.55); u.edge = (.12, .4); u.floors().sit()
    G.add("ao_paint", [*behind(s0, s2), RING.strip(s0 - .95, s1, t.d(14), t.y(13), t.d(14), 3.2), RING.strip(s0 - .95, s1, t.d(14), 3.2, t.d(14) + .5, 3.22), RING.strip(s1, s2, u.d(18), u.y(17), u.d(18) + 1.6, u.y(17) + .02)], RISER)
    for s, k_, q in ((s1, .3, [(t.d(13), 0), (u.d(18), 0), (u.d(18), u.y(17) + .12), (u.d(17), u.y(17) + .12), (t.d(13), t.y(13) + .12)]),):
        O = RING.at(s, 0, 0); G.add("ao_paint", plate(q, O, RING.at(s, 1, 0) - O, UP, RING.at(s + k_, 0, 0) - O), (182, 178, 168), plain=True)
    for S, d, y in ((np.arange(s0 + .2, s1, 2.0), t.d(14) + .25, 3.2), (np.arange(s1 + .4, s2, 2.0), u.d(18) + .2, u.y(17))):
        P = RING.at(S, d, y); G.add("ao_steel", [beam(p, p + UP * 1.05, .05) for p in P] + [beam(p + UP * h, q + UP * h, .045) for p, q in zip(P[:-1], P[1:]) for h in (.55, 1.05)], (150, 152, 152))
    # beside the brick stand's rows: the end wall, steel steps up to the walk; then the ramp up from the grass between palings, on past the old tower to the park
    a = W2; O = RING.at(a, 0, 0); U = RING.at(a, 1, 0) - O; G.add("ao_paint", plate([(1.45, 0), (8.65, 0), (8.65, WALK + .12), (1.45, .4)], O, U, UP, RING.at(a + .12, 0, 0) - O), (92, 94, 94), plain=True)
    a, b, e = W2 + .2, W2 + 2.05, 5.3; m = 9; ST = (150, 154, 158); G.add("ao_paint", RING.strip(W2, W2 + 2.3, .5, .05, e, .05), (150, 146, 138)); h = WALK / m
    G.add("ao_paint", [box(RING.at((a + b) / 2, e + .27 * i + .14, h * (i + 1) - .03), (RING.at(b, e, 0) - RING.at(a, e, 0)) / 2, UP * .03, RING.nrm(a) * .15) for i in range(m)] + [RING.strip(a, b, e + .27 * i + .02, h * i, e + .27 * i + .02, h * (i + 1) - .03) for i in range(m)] + [RING.strip(W2, W2 + 2.3, 8.66, 0, 8.66, WALK)] + [RING.strip(a, b, e + .27 * m, WALK, 9.6, WALK)], (134, 138, 142), plain=True)
    for s in (a, b):
        p, q, z = RING.at(s, e, .05), RING.at(s, e + .27 * m, WALK), RING.at(s, 9.4, WALK); G.add("ao_steel", [beam(p, q, .06, .2), beam(p + UP * .95, q + UP * .95, .055), beam(q + UP * .95, z + UP * .95, .055), beam(p, p + UP * .95, .055), beam(q, q + UP * .95, .055), beam(z, z + UP * .95, .055)] + [beam(p + (q - p) * v, p + (q - p) * v + UP * .95, .025) for v in np.linspace(.06, .94, 16)], ST)
    b = W2 + 2.3; E0_ = RING.at(s0, 1.45, 0); E1 = RING.at(s0 - .9, 13.4, 0); E2 = E1 + (E1 - E0_) / np.linalg.norm(E1 - E0_) * 4.8; X = np.array([-91.5, -80.0, E2[0], E0_[0]]); Z = np.array([-83.6, -78.8, E2[2], E0_[2]]); north_of = lambda V: np.interp(V[..., 0], X, Z) - V[..., 2]
    trim(G, "ao_hill", "", lambda c: (c[:, 0] < -50) & (c[:, 0] > -100) & (np.interp(c[:, 0], X, Z) - c[:, 2] < 6), north_of)
    G.add("ao_paint", plate([(0, 0), (1, 0), (1, 3.42), (.74, 3.3), (0, .48)], E0_, E2 - E0_, UP, np.array([.3, 0, -.4]) * .5), (176, 172, 162), plain=True)
    W = [E2, np.array([-80.0, 0, -78.8]), np.array([-88.0, 0, -82.1])]; top = (3.42, 4.1, .3); G.add("ao_paint", [quad(p, q, q + UP * v, p + UP * u) for p, q, u, v in zip(W[:-1], W[1:], top[:-1], top[1:])] + [box((p + q) / 2 + UP * (u + v) / 2, (q - p) / 2 + UP * (v - u) / 2, UP * .07, np.array([.06, 0, -.13])) for p, q, u, v in zip(W[:-1], W[1:], top[:-1], top[1:])], (150, 146, 138))
    n = 9; J = lambda u: E0_ + (E1 - E0_) * u; I = lambda u: RING.at(b, 1.45 + 11.95 * u, 0); up = lambda u: np.array([0, .04 + (WALK - .04) * u, 0]); RD = (134, 128, 122); G.add("ao_paint", [quad(I(u) + up(u), J(u) + up(u), J(v) + up(v), I(v) + up(v)) for u, v in zip(np.linspace(0, 1, n)[:-1], np.linspace(0, 1, n)[1:])] + [RING.strip(b, s0, .5, .04, 1.46, .04)], RD)
    I2 = lambda u: quad(I(u), I(u) + up(u), I(u) + up(1), I(u) + up(1)); G.add("ao_paint", [quad(I(u) + up(u), I(v) + up(v), I(v) + UP * WALK, I(u) + UP * WALK) for u, v in ((.32, .66), (.66, 1))], (150, 148, 144), plain=True)
    from shapely.geometry import Polygon as SP
    w = [RING.at(W2 - 4, 8.65, 0), RING.at(b, 8.65, 0), I(1), E1, E2, np.array([-80.0, 0, -78.8])]; w2 = [np.array([-80.0, 0, -71.5]), np.array([-67.6, 0, -65.5])]; G.add("ao_paint", plate(SP([(p[0], p[2]) for p in w + w2]).buffer(0), np.array([0, WALK - .004, 0.]), np.array([1., 0, 0]), np.array([0, 0, 1.]), UP * -.05), RD)
    r = [(np.array([-80.0, WALK, -78.8]), np.array([-80.0, WALK, -71.5])), (np.array([-87.5, .7, -81.9]), np.array([-87.5, .7, -73.0])), (np.array([-93.5, .03, -84.4]), np.array([-93.5, .03, -76.0]))]; G.add("ao_paint", [quad(p[0], p[1], q[1], q[0]) for p, q in zip(r[:-1], r[1:])], RD)
    for P, y0, y1 in ((lambda u: RING.at(b - .08, 1.45 + 7.2 * u, 0), .5, WALK), (lambda u: E0_ + (E2 - E0_) * u, .48, 3.42)):
        w = np.linalg.norm(P(1) - P(0)); u = np.linspace(.01, 1, int(w / .16)); Q = np.array([P(v) + UP * (y0 + (y1 - y0) * v) for v in u]); G.add("ao_steel", [beam(p, p + UP * 1.1, .028) for p in Q] + [beam(Q[i] + UP * h, Q[min(i + 12, len(Q) - 1)] + UP * h, .05) for i in range(0, len(Q) - 1, 12) for h in (.12, 1.05)], (44, 48, 48))
    p, q = np.array([-67.35, WALK, -66.75]), E1 + UP * WALK; u = np.linspace(0, 1, 30); Q = p + (q - p) * u[:, None]; G.add("ao_steel", [beam(v, v + UP * 2.1, .03) for v in Q] + [beam(p + UP * h, q + UP * h, .06) for h in (.2, 1.95)] + [beam(p + (q - p) * v, p + (q - p) * v + UP * 2.25, .1) for v in (0, .5, 1)], (40, 52, 46))
    for p in k.find("ao_hill", "ao_fins"): c = p.V.mean(1); p.keep &= ~((c[:, 0] < 12.5) & (c[:, 1] < 6.4))
    F = np.array([(-80.5, 4, -72.3), (-78, 4.2, -84.6), (-73.8, 4.2, -90.8), (-69.9, 4.2, -94.9), (-66, 4.2, -99), (-62, 4.1, -99), (-58, 3.9, -99), (-50, 3.6, -98.8), (-42, 3.5, -99.2), (-34.1, 3.5, -101.4), (-26, 3.5, -104.5), (-21.9, 3.8, -109.8), (-18, 4.2, -121.5), (-15.5, 4.2, -125.2), (12, 4.2, -125.2), (15, 4.2, -122.6)]); z = np.r_[0, np.cumsum(np.linalg.norm(np.diff(F, axis=0), axis=1))]; at = lambda q: np.stack([np.interp(q, z, F[:, i]) for i in range(3)], 1); P, Q = at(np.arange(0, z[-1], .24)), at(np.arange(0, z[-1], 2.4))
    G.add("ao_steel", [beam(p + UP * .1, p + UP * 1.35, .022) for p in P] + [beam(p, p + UP * 1.4, .06) for p in Q] + [beam(p + UP * h, q + UP * h, .04) for p, q in zip(Q[:-1], Q[1:]) for h in (.15, 1.3)], (74, 78, 76))
    for p in k.find("ao_stands"):          # what was left of the first model's rows
        c = p.V.mean(1); a = np.degrees(np.arctan2(c[:, 0], -c[:, 2])); m = p.keep & (a > 10) & (a < 26) & (c[:, 1] < 5)
        if m.any(): i = np.flatnonzero(m); p.keep[i[out_of(c[i][:, [0, 2]]) < 17.4]] = False
    from shapely import LineString, Point; from shapely.prepared import prep; pit = Polygon(PIT)      # what is paved, what is thin grass (satellite, photos O and G); the rest is earth under the trees
    paved = pit.buffer(18.6).union(LineString([(-60, -103), (-48, -90)]).buffer(1.1)).union(LineString([(12, -123), (3, -102)]).buffer(1.4)).union(pit.buffer(38).intersection(shapely.box(35.5, -112, 80, -40))).union(Polygon([(-84, -84), (-57, -84), (-50, -60), (-84, -60)])).union(shapely.box(-11, -127, 14, -118.4)).union(LineString([(10.5, -117.0), (31, -105.9), (46, -98)]).buffer(1.9))
    green = Polygon([(-75, -93), (-70, -97), (-58, -95), (-53, -89), (-58, -84), (-66, -81), (-74, -86)]).buffer(1.2).union(Polygon([(24, -110), (36, -104), (37, -97), (27, -97), (20, -101)]).buffer(1.5)).union(Polygon([(-18, -109), (6, -109), (7, -104), (-18, -106)]).buffer(.8)).difference(paved)
    front = pit.buffer(13.76).intersection(shapely.box(-68, -115, 27, -60))
    for p in k.find("ao_hill", "ao_paving") + k.find("ao_hill", "ao_turf"):
        i = np.flatnonzero(p.keep & (p.V[..., 1].mean(1) > 3.1) & (np.abs(np.cross(p.V[:, 1] - p.V[:, 0], p.V[:, 2] - p.V[:, 0]))[:, 1] > .0) & (p.V[..., 2].mean(1) < -60) & ((p.mat == "ao_paving") | (p.V[..., 1].std(1) < .35))); out = {0: [], 1: [], 2: []}
        for t in p.V[i]:
            g = Polygon(t[:, [0, 2]]).difference(front); M = np.linalg.pinv(np.c_[t[:, [0, 2]], [1, 1, 1]]) @ t[:, 1]
            for j_, h in enumerate((g.intersection(paved), g.intersection(green), g.difference(paved).difference(green))):
                for x in getattr(h, "geoms", [h]):
                    if x.geom_type == "Polygon" and x.area > 1e-4: q = np.array([np.array(y.exterior.coords)[:3, :2] for y in shapely.constrained_delaunay_triangles(x).geoms]); out[j_].append(np.stack([q[..., 0], q[..., 0] * M[0] + q[..., 1] * M[1] + M[2], q[..., 1]], -1))
        p.keep[i] = False
        for j_, (m, c) in enumerate((("ao_paving", (222, 214, 200)), ("ao_turf", (104, 110, 70)), ("ao_turf", (142, 118, 92)))):
            if out[j_]: G.add(m, np.concatenate(out[j_]), c)
    for n_, m_ in (("ao_low", "ao_paving"), ("ao_hill", "ao_paving"), ("ao_hill", "ao_concrete")): trim(G, n_, m_, lambda c: (c[:, 2] < -60) & (c[:, 1] > 2.85) & (c[:, 1] < 3.5) & (c[:, 0] < 27), lambda V: out_of(V.reshape(-1, 3)[:, [0, 2]]).reshape(V.shape[:-1]) - 13.76)
    a = np.linspace(LAP + 25, LAP + E0 + .5, 9); G.add("ao_paving", grid(np.stack([RING.at(a, d, 3.72) for d in (18.0, 23.0, 28.0)])), (222, 214, 200))
    # the open-fronted room on posts beside the scoreboard (photos G, T, O, satellite): a dark roof band, white frames, a plain dark wall below
    a, b = np.array([31.7, 0, -108.7]), np.array([41.7, 0, -102.05]); T = (b - a) / np.linalg.norm(b - a); w = np.linalg.norm(b - a); N = np.cross(T, UP); N = -N if N @ (a + b) < 0 else N; C = (a + b) / 2 + N * 1.9; bx = lambda s0, s1, y0, y1, d0, d1: box(a + T * (s0 + s1) / 2 + N * (d0 + d1) / 2 + UP * (y0 + y1) / 2, T * (s1 - s0) / 2, UP * (y1 - y0) / 2, N * (d1 - d0) / 2); W_ = (236, 236, 234)
    G.add("ao_paint", [bx(0, w, 9.6, 11.0, 0, 3.8), bx(-.1, w + .3, 3.4, 7.2, .1, 3.8)], (58, 60, 60), plain=True); G.add("ao_paint", [bx(-.05, w + .05, 11.0, 11.12, -.05, 3.85), bx(0, w, 9.35, 9.62, -.04, .16), bx(0, w, 7.2, 7.42, -.04, .16), bx(0, w, 8.75, 8.85, 0, .1)] + [bx(s, s + .2, 7.2, 9.6, -.04, .16) for s in (0, w / 2 - .1, w - .2)] + [bx(s, s + .2, 7.2, 9.6, 3.6, 3.8) for s in (0, w - .2)], W_, plain=True); G.add("ao_paint", [bx(.1, w - .1, 7.2, 9.6, 3.6, 3.7)], (66, 58, 52), plain=True)
    # from there to the pale block: a low wall with a dark fence on it
    f = np.linspace(0, 1, 9); a, b = np.array([42.5, 0, -101.6]), np.array([54.6, 0, -97.6]); G.add("ao_paint", box((a + b) / 2 + UP * 3.9, (b - a) / 2, UP * .75, N * .12), (190, 172, 142), plain=True); q = [a + (b - a) * v + UP * 4.6 for v in f]; G.add("ao_steel", [beam(x, x + UP * 1.7, .07) for x in q] + [beam(q[0] + UP * h, q[-1] + UP * h, .05) for h in (.1, .9, 1.7)] + [beam(a + (b - a) * v + UP * 4.6, a + (b - a) * v + UP * 6.3, .025) for v in np.linspace(0, 1, 70)], (44, 46, 46))
    # the first model's screen goes; the screen and the old scoreboard stand where photos O and W put them
    for p in k.find("ao_hill"):
        if p.mat in ("ao_paint", "ao_fins", "ao_steel"): c = p.V.mean(1); p.keep &= ~((c[:, 0] > -12.5) & (c[:, 0] < 10.5) & (c[:, 2] < -121.2) & (c[:, 1] > 6.3))
        if p.mat != "ao_paving": c = p.V.mean(1); p.keep &= ~((c[:, 0] > -12.5) & (c[:, 0] < 10.5) & (c[:, 2] < -120.5) & (c[:, 2] > -127) & (p.V[..., 1].max(1) > 4.32))
    SB.scoreboard(G); SB.screen(G)


def tunnel(G, a, b, t, rows, canopy, h=2.75, deep=6.0):
    """a race through the seats: level with the grass, walls falling to the field, dark under the rows behind"""
    d1 = t.d(rows); d2 = d1 + deep; yb = t.y(rows); up = h > t.y(t.n - 1); R = lambda d0, y0, d3, y3: RING.strip(a, b, d0, y0, d3, y3)
    for s, k in ((a, -1), (b, 1)):
        O = RING.at(s, 0, 0); U = RING.at(s, 1, 0) - O; q = [(.9, 0), (d2, 0), (d2, h + .1), (d1 - 1.4, h + .1), (d1 - 1.4, h + .55), (.9, 1.0)] if up else [(.9, 0), (d2, 0), (d2, h), (d1, h), (d1, max(yb, h) + 1.0), (.9, 1.0)]; G.add("ao_paint", plate(q, O, U, UP, RING.at(s + k * .3, 0, 0) - O), (170, 172, 172) if up else BEIGE, plain=True)
    G.add("ao_paint", [R(.6, .02, d2, .02), R(d2, 0, d2, h)], (70, 68, 66)); G.add("ao_paint", R(d1 - .5, h, d2, h), DARK)
    if up:       # the race's roof stands over the walk: a low slab with a rail behind it
        G.add("ao_paint", [R(d1 - 1.4, h + .1, d2, h + .1), R(d1 - 1.4, h - .1, d1 - 1.4, h + .1), R(d2 + .02, WALK - .1, d2 + .02, h + .1)], canopy)
    else:        # a deep sloping hood between the walls, a pale lintel and a rail along its back edge
        y = max(yb, h) + .8; G.add("ao_paint", [R(d1 - 2.7, 2.42, d1, y), R(d1 - 2.7, 2.28, d1 - 2.7, 2.42)], canopy); G.add("ao_paint", R(d1 - 2.7, 2.28, d1 - .5, h), DARK); band(G, RING, a, b, d1 - .02, y - .02, y + .13, .2, (198, 198, 194))
        P = [RING.at(s, d1 + .08, y + .13) for s in np.linspace(a, b, 5)]; G.add("ao_steel", [beam(p, p + UP * .42, .045) for p in P] + [beam(p + UP * v, q + UP * v, .045) for p, q in zip(P[:-1], P[1:]) for v in (.22, .42)], (150, 154, 156))


def gate(G, a, b):
    """the white picket gate across the south-east race, two leaves with a brace each, in line with the boards"""
    m = (a + b) / 2; wh = (232, 234, 234); L = RING
    for p, q in ((a + .05, m - .03), (m + .03, b - .05)):
        S = np.arange(p + .06, q, .115); G.add("ao_paint", [box(L.at(s, .4, .56), L.nrm(s) * .012, UP * .46, np.cross(UP, L.nrm(s)) * .03) for s in S], wh, plain=True)
        G.add("ao_steel", [beam(L.at(p, .44, y), L.at(q, .44, y), .06) for y in (.14, .56, .98)] + [beam(L.at(p, .47, .16), L.at(q, .47, .96), .05)] + [beam(L.at(s, .44, 0), L.at(s, .44, 1.06), .07) for s in (p, q)], wh)


HEAD = 10.9          # how far behind the boundary the west races go under the walk


def sunk(G, a, b, lamps):
    """a race of the west side (chappell_2026, edwinsmith_2026): it falls away under the walk between two grey walls that follow the rows, dark rails along them; a pale head wall over the way in, seats on the walk above it"""
    f = lambda d: float(np.interp(d, (1.0, HEAD, 20), (.02, -.8, -.8))); th = .3; p, q = a + th, b - th; grey = (188, 194, 200); D = [.6, 4.75, 7.0, HEAD, 16.0]
    G.add("ao_paint", [RING.strip(p, q, u, f(u), v, f(v)) for u, v in zip(D[:-1], D[1:])], (104, 104, 104)); y1, y2 = 1.32, 2.42
    for s, k in ((p, -1), (q, 1)):
        O, U = side(RING, s, 0, s, 1); W = RING.at(s + k * th, 0, 0) - O; G.add("ao_paint", plate([(1.3, -.1), (HEAD, -.85), (HEAD + .1, -.85), (HEAD + .1, 2.45), (1.3, .98)], O, U, UP, W), grey, plain=True); G.add("ao_paint", plate([(HEAD, -.85), (16, -.85), (16, y1), (HEAD, y1)], O, U, UP, W), (60, 60, 60), plain=True)
        o, u = O - W * .08, U; r = lambda d, h: o + u * d + UP * (.98 + (d - 1.3) * .1532 + h); G.add("ao_steel", [beam(r(1.5, .02), r(HEAD, .02), .05, .1), beam(r(1.5, .2), r(HEAD, .2), .05, .05)] + [beam(r(d, -.08), r(d, .22), .06, .05) for d in np.linspace(1.6, HEAD - .1, 8)], (44, 46, 52))
        G.add("ao_paint", box(RING.at(s + k * th / 2, 1.36, 1.0), RING.nrm(s) * .16, UP * .12, (RING.at(s + .5, 0) - RING.at(s - .5, 0)) * .18), (226, 228, 226), plain=True)
    O, U = side(RING, p, HEAD, q, HEAD); N = RING.nrm((a + b) / 2); T = U / np.linalg.norm(U); m = (p + q) / 2; G.add("ao_paint", plate([(0, y1), (1, y1), (1, y2), (0, y2)], O, U, UP, N * .22), (212, 220, 228), plain=True); G.add("ao_steel", [beam(O + UP * (y1 + .24) - N * .02, O + U + UP * (y1 + .24) - N * .02, .03), beam(O + UP * (y1 + .02), O + U + UP * (y1 + .02), .06)], (170, 178, 184))
    G.add("ao_paint", [RING.strip(p, q, HEAD + .2, y1, 16, y1), RING.strip(p, q, 16, -.85, 16, y1)], (34, 34, 36))
    for s in ((p + .5, q - .5) if lamps else (m + .3,)): G.add("ao_steel", [box(RING.at(s, HEAD - .16, 1.98 if lamps else y1 + .1), T * .17, UP * .1, N * .12), beam(RING.at(s, HEAD - .1, 1.98 if lamps else y1 + .1), RING.at(s, HEAD, 1.98 if lamps else y1 + .1), .05)], (30, 32, 36), plain=True)
    s = np.linspace(p + .1, q - .1, 6); P = RING.at(s, HEAD + .72, WALK); n = np.tile(N, (len(s), 1)); G.seat(PALE, P, n, np.tile(-T if np.linalg.det(np.stack([T, UP, N], 1)) < 0 else T, (len(s), 1)))
    HOLES.append([RING.at(x, d, 0)[[0, 2]] for x, d in ((a - .02, 4.7), (b + .02, 4.7), (b + .02, 16.1), (a - .02, 16.1))])


HOLES = []


def open_floor(G):
    """the ground sheet under the stadium cut open where the two races go below it"""
    from shapely.geometry import Polygon
    from shapely.ops import unary_union
    H = unary_union([Polygon(h) for h in HOLES])
    for p in G.k.find("ao_floor", "ao_grass"):
        uv = G.k.acc(p.src["attributes"]["TEXCOORD_0"]); out, UV = [], []; y = p.V[..., 1].mean()
        for i in np.where(p.keep)[0]:
            V = p.V[i][:, [0, 2]]; q = Polygon(V)
            if not q.intersects(H): continue
            p.keep[i] = False; K = np.linalg.solve(np.c_[V, np.ones(3)], uv[p.T[i]].astype(float))
            X = plate(q.difference(H), np.array([0, y, 0.]), np.array([1., 0, 0]), np.array([0, 0, 1.]), UP * -1e-4); X = X[(np.abs(X[..., 1] - y) < 5e-5).all(1)]; out.append(X); UV.append(np.concatenate([X[..., [0]], X[..., [2]], np.ones(X.shape[:2] + (1,))], 2) @ K)
        if out: G.k.add("ao_grass", np.concatenate(out), np.concatenate(UV), "ao_floor", (88, 104, 53))


TENTH = [(320.5, 322.46, 5), (328.6, 334.56, 13), (336.54, 339.72, 8), (341.82, 343.28, 4), (345.63, 346.12, 2), (352.03, 352.52, 2), (354.83, 356.28, 4), (358.45, 361.74, 8), (363.25, 369.6, 14), (375.14, 377.14, 5)]


def bins(G):
    """the sorted-waste stands along the brick walls (bradman_2026, chappell_2026): coloured fronts with their openings on a dark frame"""
    Y, GR, PU, RE = (224, 196, 40), (86, 186, 58), (74, 52, 168), (200, 40, 36); oval = lambda r, w: [(x * w + r * np.cos(t), r * np.sin(t)) for x, t in [(1 if np.cos(t) >= 0 else -1, t) for t in np.linspace(0, 2 * np.pi, 17)[:-1]]]
    for a, b, cs in (((-65.82, 48.06), (-66.97, 45.54), (Y, GR, PU, RE)), ((-79.49, -14.44), (-79.33, -17.19), (Y, GR, PU, RE)), ((-42.54, 83.63), (-43.5, 82.64), (Y, GR))):
        A, B = np.array([a[0], 0, a[1]]), np.array([b[0], 0, b[1]]); T = B - A; w = np.linalg.norm(T) / len(cs); T /= np.linalg.norm(T); N = np.cross(T, UP); N = N if N[0] > 0 else -N; dark = (46, 48, 50)
        for i, c in enumerate(cs):
            o = A + T * w * (i + .5) + UP * 3.13; G.add("ao_paint", box(o + N * .02, T * w * .495, UP * .215, N * .02), c, plain=True); G.add("ao_paint", plate(oval(.062, .085 if i % 2 else 0), o + N * .041 - UP * .035, T, UP, N * .004), (16, 16, 18), plain=True); n = (3, 7, 0, 4)[i]
            if n: G.add("ao_paint", [box(o + N * .043 + T * .075 * (j - (n - 1) / 2) + UP * .115, T * .026, UP * .03, N * .003) for j in range(n)], (238, 240, 238), plain=True)
            G.add("ao_paint", [box(o - UP * .235 + N * .0, T * w * .5, UP * .02, N * .03)], (150, 152, 152), plain=True)
        for i in range(len(cs) + 1): G.add("ao_steel", [beam(A + T * w * i + UP * WALK, A + T * w * i + UP * 3.34, .06), beam(A + T * w * i + UP * 2.86, A + T * w * i + UP * 2.86 - N * .28, .05)], dark)


def walk(G, B, a, b, c, races=()):
    """the walk behind the west's front rows as far as the straight walls of the stands; up to c steps lead to it, then a rail stands on its edge where it climbs"""
    S = np.unique(np.r_[np.arange(a, b, 2.0), c, 271, 277, b]); y = WEST_UP(S); d, yb = B.d(B.n), B.y(B.n - 1); at = lambda S, d, y: np.array([RING.at(s, d, v) for s, v in zip(S, y)])
    col = (196, 180, 166)
    for p, q in sub([(c, b)], list(races)): N = np.unique(np.r_[p, S[(S > p) & (S < q)], q]); n = WEST_UP(N); G.add("ao_paint", [grid(np.stack([at(N, d, n), at(N, 17.5, n)])), grid(np.stack([at(N, d, n * 0 + yb), at(N, d, n)]))], col)
    for p, q in races: N = np.linspace(p, q, 3); n = WEST_UP(N); G.add("ao_paint", grid(np.stack([at(N, HEAD, n), at(N, 17.5, n)])), col)
    M = np.linspace(a, c, 3); m = WEST_UP(M); G.add("ao_paint", grid(np.stack([at(M, d + 1.2, m), at(M, 17.5, m)])), col); r = lambda i: yb + (2.2 - yb) * i / 4; G.add("ao_paint", [q for i in range(4) for q in (RING.strip(a, c, d + .3 * i, r(i + 1), d + .3 * i + .3, r(i + 1)), RING.strip(a, c, d + .3 * i, r(i), d + .3 * i, r(i + 1)))], STEP)
    O, U = side(RING, c, 0, c, 1); G.add("ao_paint", plate([(d, yb - .1), (d + 1.25, yb - .1), (d + 1.25, 2.2), (d, 2.2)], O, U, UP, RING.at(c + .1, 0) - RING.at(c, 0)), col, plain=True)
    # a tenth row stands on the walk here and there (bradman_2026): the seats one by one
    s = np.concatenate([np.linspace(p, q, n) for p, q, n in TENTH]); n = RING.nrm(s); t = np.stack([-n[:, 2], 0 * n[:, 0], n[:, 0]], 1); G.seat(PALE, RING.at(s, d + .5, WALK), n, -t if np.linalg.det(np.stack([t[0], UP, n[0]], 1)) < 0 else t)
    for p, q in ((c + .1, 279.5), (280.85, 288.5)): T = np.linspace(p, q, int((q - p) / 1.05) + 1); P = at(T, d + .08, WEST_UP(T)); G.add("ao_steel", [beam(p, p + UP * 1.02, .055) for p in P] + [beam(p + UP * 1.0, q + UP * 1.0, .055) for p, q in zip(P[:-1], P[1:])], (52, 54, 58))


def race_(G, t, a, b, rows, dark):
    """a race through the river end's front rows: level with the grass, low side walls with rails on them, dark under the rows behind"""
    d1, h = t.d(rows + 1), t.y(rows + 1); f = lambda d: float(np.interp(d, (1.2, 5.5), (.05, -.24))); col = (62, 64, 68) if dark else (92, 92, 90)
    G.add("ao_paint", [RING.strip(a, b, p, f(p), q, f(q)) for p, q in ((.6, 1.2), (1.2, 5.5), (5.5, d1 + 2.4))], (84, 82, 80)); G.add("ao_paint", [RING.strip(a, b, d1 + 2.4, -.3, d1 + 2.4, h), RING.strip(a, b, d1, h - .12, d1 + 2.4, h - .12), RING.strip(a, b, d1, h - .12, d1, h + .02)], DARK)
    for s, k in ((a, -1), (b, 1)):
        O = RING.at(s, 0, 0); U = RING.at(s, 1, 0) - O; G.add("ao_paint", plate([(1.3, -.3), (d1 + 2.4, -.3), (d1 + 2.4, h - .1), (d1, h - .1), (d1, h + .3), (1.3, .62)], O, U, UP, RING.at(s + k * .14, 0, 0) - O), col, plain=True)
        if not dark and k > 0:
            for p, q, c in ((1.6, 2.6, (188, 44, 36)), (2.6, 5.2, (232, 112, 52)), (5.2, d1 - .4, (196, 48, 38))): G.add("ao_paint", plate([(p, -.1), (q, -.1), (q, .5 + (q - 1.3) * .2), (p, .5 + (p - 1.3) * .2)], RING.at(s - .03, 0, 0), U, UP, RING.at(s - .05, 0, 0) - RING.at(s - .03, 0, 0)), c, plain=True)
        P = [RING.at(s + k * .07, d, .62 + (d - 1.3) / (d1 - 1.3) * (h - .32)) for d in np.linspace(1.4, d1, 9)]; handrail(G, P, .42, (188, 192, 192), 1.2)
    P = [RING.at(s, d1 + .06, h) for s in np.linspace(a - .1, b + .1, 4)]; handrail(G, P, .95, (188, 192, 192), 1.0)


def vomit(G, t, a, b):
    """the way down through the river end's rows: a landing at the back, a stair falling toward the field between two walls, a dark door at its foot under the front rows"""
    r0, r1, n = 7, 14, 20; d0, d1, y0, h = t.d(r0), t.d(r1), t.y(r0), t.y(r1); yl = t.y(r1 - 1); dl = d0 + .08 + .25 * n; rise = .18; yb = yl - rise * n; hd = 1.2; warm = (158, 138, 106); S = lambda d, y, e, z: RING.strip(a, b, d, y, e, z)
    G.add("ao_paint", [q for i in range(n) for q in (S(dl - .25 * (i + 1), yl - rise * (i + 1), dl - .25 * i, yl - rise * (i + 1)), S(dl - .25 * i, yl - rise * (i + 1), dl - .25 * i, yl - rise * i))] + [S(dl, yl, d1, yl), S(d1, yl, d1, h)], STEP); G.add("ao_steel", [beam(RING.at(a, dl - .25 * i + .01, yl - rise * i + .004), RING.at(b, dl - .25 * i + .01, yl - rise * i + .004), .035) for i in range(n)], (226, 226, 220))
    G.add("ao_paint", [S(d0 - .85, yb, d0 + .08, yb), S(d0 - .85, yb, d0 - .85, hd), S(d0 - .85, hd, d0, hd)], DARK); band(G, RING, a, b, d0 - .12, hd, y0 + .42, .12, (196, 186, 166))
    for s, k in ((a, -1), (b, 1)):
        O = RING.at(s, 0, 0); U = RING.at(s, 1, 0) - O; W = RING.at(s + k * .16, 0, 0) - O; e = t.d(17) if k < 0 else d1; ye = t.y(17) + .42 if k < 0 else h + .42
        G.add("ao_paint", plate([(d0 - .85, yb), (d1, yb), (d1, h + .42), (d0 - .12, y0 + .42), (d0 - .12, hd), (d0 - .85, hd)], O, U, UP, W * .55), warm, plain=True); G.add("ao_paint", plate([(d0 - .12, y0 - .3), (d1, h - .3), (e, ye - .7), (e, ye), (d1, h + .42), (d0 - .12, y0 + .42)], O + W * .55, U, UP, W * .45), (104, 112, 106), plain=True)
        if k < 0: G.add("ao_paint", plate([(d1, h - .3), (e, ye - .7), (e, ye), (d1, h + .42)], O, U, UP, W * .55), (150, 150, 142), plain=True)
        handrail(G, [RING.at(s + k * .08, d0 + (e - d0) * u, y0 + .42 + (ye - y0 - .42) * u) for u in np.linspace(0, 1, 8)], .5, (206, 208, 206), 1.0); G.add("ao_steel", beam(RING.at(s - k * .07, dl, yl + .9), RING.at(s - k * .07, d0 + .1, yb + .95), .05), (222, 224, 220))
    handrail(G, [RING.at(s, d0 - .06, y0 + .42) for s in np.linspace(a - .08, b + .08, 3)], .52, (226, 228, 224), .75); handrail(G, [RING.at(s, d1 - .06, yl) for s in np.linspace(a + 1.15, b, 3)], .95, (226, 228, 224), .9)
    HOLES.append([RING.at(x, d, 0)[[0, 2]] for x, d in ((a, d0 - .8), (b, d0 - .8), (b, d1), (a, d1))])


def dugouts(G, dug, B):
    """the players' shelters before the pavilion (bradman_2026): ten bays, each under its own arched sheet of pale blue, on dark posts; clear glass over a pale wall behind, two lines of navy benches, a glass wing at each end; the front is open to the grass, so the wall, the glass and the wings are the fence here"""
    a, b = dug; L = RING; q = np.linspace(336.73, 361.55, 11); d0, d1 = 3.0, 5.42; dark = (26, 30, 38); wall = (180, 174, 164); top = lambda s, i: 1.87 + .2 * max(math.sin(math.pi * (s - q[i]) / (q[i + 1] - q[i])), 0) ** .85
    G.add("ao_paint", L.strip(a, b, .55, .05, 5.5, .05), (84, 84, 84)); band(G, L, a, b, 5.45, .05, .98, .1, wall)
    for s, k in ((a, 1), (b, -1)):       # the rows' cut ends
        O, U = side(L, s, 0, s, 1); W = L.at(s + k * .1, 0) - L.at(s, 0); G.add("ao_paint", plate([(1.45, 0)] + [v for i in range(5) for v in ((B.d(i), B.y(i)), (B.d(i + 1), B.y(i)))] + [(5.55, 0)], O, U, UP, W), wall, plain=True)
    for i in range(10):
        r = np.linspace(q[i], q[i + 1] - .02, 9); g = np.array([[L.at(s, d, top(s, i)) for d in (d0, (d0 + d1) / 2, d1 + .12)] for s in r]); G.add("ao_paint", grid(g), (176, 192, 220), plain=True); G.add("ao_paint", grid(g - UP * .035), (112, 128, 156), plain=True)
        G.add("ao_paint", [np.concatenate([quad(g[n, m] - UP * .06, g[n + 1, m] - UP * .06, g[n + 1, m], g[n, m]) for n in range(8)]) for m in (0, 2)], (70, 84, 112), plain=True)
        clear(G, [L.strip(q[i], q[i + 1], d1 + .04, .98, d1 + .04, 1.5), *(quad(L.at(u, d1 + .04, 1.5), L.at(v, d1 + .04, 1.5), g[n + 1, 2] - UP * .04, g[n, 2] - UP * .04) for n, (u, v) in enumerate(zip(r[:-1], r[1:])))])
        G.add("ao_paint", [box(L.at(s, d1 + .03, 1.27), np.cross(UP, L.nrm(s)) * .13, UP * .018, L.nrm(s) * .004) for s in np.arange(q[i] + .35, q[i + 1] - .2, .47)], (206, 216, 214), plain=True)
    P = lambda s, d, y: L.at(s, d, y)
    G.add("ao_steel", [beam(P(q[i], d1, y), P(q[i + 1], d1, y), w) for i in range(10) for y, w in ((1.52, .07), (1.0, .05))], dark)
    G.add("ao_steel", [box(P(s, d1 - .05, .95), np.cross(UP, L.nrm(s)) * .11, UP * .92, L.nrm(s) * .06) for s in q] + [box(P(s, d1 - .1, .92), np.cross(UP, L.nrm(s)) * .24, UP * .13, L.nrm(s) * .1) for s in q[1:-1]] + [beam(P(s, d0 + .1, 1.86), P(s, d1, 1.84), .06) for s in q], dark, plain=True)
    def bench(u, v, d, y, h):        # a padded seat and back on white legs
        S = np.linspace(u, v, max(2, int((v - u) / 1.2) + 1)); band(G, L, u, v, d, y, y + .09, .4, (36, 48, 76)); band(G, L, u, v, d + .38, y + .02, y + h, .07, (44, 58, 92))
        G.add("ao_steel", [beam(P(s, w, .05), P(s, w, y), .06) for s in S[[0, -1]] for w in (d + .05, d + .38)] + [beam(P(s, d + .4, .05), P(s, d + .4, y), .04) for s in S[1:-1]], (222, 224, 224))
    for u, v in ((337.66, 339.24), (339.84, 341.6), (342.31, 343.6), (344.21, 345.8), (347.17, 348.28), (349.09, 350.16), (351.39, 353.06), (353.63, 354.97), (355.59, 357.45), (358.1, 359.66)): bench(u, v, 1.5, .36, .36)
    bench(338.8, 348.6, 3.2, .44, .4); bench(349.1, 358.8, 3.2, .44, .4)
    for s in (338.19, 360.13): G.add("ao_paint", box(P(s, 5.36, .67), np.cross(UP, L.nrm(s)) * .19, UP * .21, L.nrm(s) * .08), (206, 214, 214), plain=True)
    for s, w in ((336.64, .11), (361.33, .12)):       # the end wings: glass from the sheet's back corner down to the boards
        O, U = side(L, s, 0, s, 1); G.add("ao_paint", box(P(s, .5, .53), np.cross(UP, L.nrm(s)) * w, UP * .53, L.nrm(s) * .22), dark, plain=True); v = [(.7, .05), (d1, .05), (d1, 1.84), (4.3, 1.8), (2.4, 1.5), (.7, 1.04)]; clear(G, [np.array([O + U * x + UP * y for x, y in (v[0], *e)]) for e in zip(v[1:-1], v[2:])]); w3 = [O + U * x + UP * y for x, y in v[2:]]; G.add("ao_steel", [beam(m, n, .045) for m, n in zip(w3[:-1], w3[1:])], dark)


def band_box(a, b, d, y0, y1):
    return np.concatenate([RING.strip(a, b, d, y0, d, y1), RING.strip(a, b, d, y1, d + .45, y1), RING.strip(a, b, d + .45, y1, d + .45, y0)])


def fence(G):
    """the ring round the grass: lit boards with a dark padded top on posts, all the way round but at the white gate of the south-east race and the players' shelters, which close it themselves"""
    for a, b in ((174.7, 336.53), (361.45, LAP + 169.9)):
        G.add("ao_led", RING.strip(a, b, .32, .1, .32, .92), LED); G.add("ao_paint", [RING.strip(a, b, .28, .92, .28, 1.02), RING.strip(a, b, .55, 1.02, .55, .05), RING.strip(a, b, .3, 0, .3, .1)], (30, 32, 38), plain=True); G.add("ao_paint", RING.strip(a, b, .28, 1.02, .55, 1.02), (44, 43, 45), plain=True)
        S = np.linspace(a + .1, b - .1, int((b - a) / 1.3)); G.add("ao_steel", [beam(p, q, .06) for p, q in zip(RING.at(S, .6, 0), RING.at(S, .6, 1.0))], (158, 162, 164)); G.add("ao_paint", [quad(RING.at(s, .28, 0), RING.at(s, .55, 0), RING.at(s, .55, 1.02), RING.at(s, .28, 1.02)) for s in (a, b)], (30, 32, 38), plain=True)


def screens(G):
    """the screens in the two southern corners on their dark steel frames"""
    for (x0, z0), (x1, z1), y0, y1 in (((87.65, 65.6), (81.9, 77.7), 15.0, 23.9), ((-37.55, 110.0), (-48.85, 101.75), 14.2, 23.45)):
        a, b = np.array([x0, 0, z0], float), np.array([x1, 0, z1], float); T = (b - a) / np.linalg.norm(b - a); w = np.linalg.norm(b - a); N = np.cross(T, UP); N = N if N @ (a + b) > 0 else -N
        G.add("ao_steel", box((a + b) / 2 + UP * (y0 + y1) / 2 + N * .42, T * w / 2, UP * (y1 - y0) / 2, N * .38), (38, 38, 40)); G.add("scoreboard", plate([(.2, y0 + .2), (w - .2, y0 + .2), (w - .2, y1 - .2), (.2, y1 - .2)], a - N * .02, T, UP, N * .06), (24, 30, 74))
        if x0 < 0: continue
        for f in (.2, .75):
            for d in (.6, 3.2): p = a + T * w * f + N * d; G.add("ao_steel", beam(p, p + UP * (y0 + (1 if d < 1 else 3)), .55), (62, 60, 57))
        for y in (9.95,): G.add("ao_steel", [beam(a + T * w * .2 + N * d + UP * y, a + T * w * .75 + N * d + UP * y, .4) for d in (.6, 3.2)], (62, 60, 57))
        p, q = a - T * 4 + N * 2, b + T * 4 + N * 2; G.add("ao_paint", box((p + q) / 2 + UP * 10.45, (q - p) / 2, UP * .15, N * 1.5), (110, 106, 100)); m = np.linspace(0, 1, 12); R = [p + (q - p) * v - N * 1.45 + UP * 10.6 for v in m]; G.add("ao_steel", [beam(r, r + UP * 1.05, .05) for r in R] + [beam(R[0] + UP * 1.05, R[-1] + UP * 1.05, .06)], (70, 70, 70)); clear(G, quad(R[0], R[-1], R[-1] + UP, R[0] + UP))


def old_end(G):
    """the first model's old front wall before the south end of the Chappell Stand, where the dark deck stands now, comes out"""
    for n in ("ao_stands", "ao_ivy"):
        for p in G.k.find(n, ""): c = p.V.mean(1); a, b = np.array([-43.2, 103.4]), np.array([-47.8, 99.4]); u = (b - a) / np.linalg.norm(b - a); q = c[:, [0, 2]] - a; l = q @ u; o = q @ np.array([-u[1], u[0]]); p.keep &= ~((l > -.8) & (l < 6.05) & (abs(o) < 2.4) & (c[:, 1] < 14))


def corner(G):
    """the south-west corner: the board under the screen, the dark steel deck from its posts to the end of the Chappell Stand, the bridge between the roofs"""
    T, N, u = np.array([-.8077, 0, -.5896]), np.array([-.5896, 0, .8077]), np.array([-.54, 0, -.8416]); A = np.array([-47.2, 0, 104.6]); C = A - T * 7.7; B, D = A + N * 3.85, C + N * 3.85; E = A + u * 8.15; ST, DK = (74, 76, 82), (52, 52, 56); v = np.array([-u[2], 0, u[0]]); v = v if v @ N > 0 else -v
    bar = lambda p, q, y0, y1, w=.3, col=ST: G.add("ao_steel", box((p + q) / 2 + UP * (y0 + y1) / 2, (q - p) / 2, UP * (y1 - y0) / 2, np.cross((q - p) / np.linalg.norm(q - p), UP) * w / 2), col)
    for p, w, r in ((A, .46, 0), (C, .46, 0), (B, .42, .3), (D, .42, .3)): G.add("ao_steel", box(p + T * r * .5 * 0 + UP * 7.0, T * w / 2, UP * 7.1, N * w / 2), ST)
    L0 = A - T * 11.0; bar(C, A, 13.86, 14.17); bar(D, B, 13.86, 14.17)
    for p, q in ((A, B), (C, D)):
        bar(p, q, 13.86, 14.17); bar(p, q, 6.25, 6.46, .2, (120, 122, 126)); bar(p, q, 9.55, 9.9); G.add("ao_steel", [beam(p + UP * 9.4, q + UP * 6.5, .3), beam(p + UP * 5.95, q + UP * 3.5, .3)], (40, 40, 44))
    # the deck: floor, edge beams, lower beams, glass with dark posts before it
    for p, q in ((L0, A), (L0 + N * 3.85, B)): bar(p, q, 10.28, 10.66, .28)
    bar(A, E, 10.28, 10.66, .28); bar(C, A, 9.5, 9.91); bar(D, B, 9.5, 9.91); BK = np.array([-50.6, 0, 106.3]); E2 = FC0.at(-2.1, 15.7, 0); E3 = A + u * 6.6 + v * .2
    from shapely.geometry import Polygon as SP
    flat = lambda pts, y, th, col: G.add("ao_paint", plate(SP([(p[0], p[2]) for p in pts]).buffer(0), np.array([0, y, 0.]), np.array([1., 0, 0]), np.array([0, 0, 1.]), UP * -th), col, plain=True)
    flat([L0, A, B, L0 + N * 3.85], 10.6, .16, (92, 92, 94)); flat([A, E, E2, BK, B], 10.6, .16, (70, 70, 72)); flat([A, E, E2, BK], 10.2, .1, (58, 56, 54)); flat([A + v * .2, E3, E2, BK], 14.3, .14, (60, 60, 64)); flat([A + v * .6, E + v * .6, E2, BK], 13.3, .06, (40, 40, 42))
    for p, q, k in ((L0, A, -N), (L0 + N * 3.85, B, N), (A, E, -v)):
        w = np.linalg.norm(q - p); m = max(2, int(round(w / 1.2))); d = (q - p) / w; clear(G, quad(p + UP * 10.72, q + UP * 10.72, q + UP * 12.15, p + UP * 12.15)); G.add("ao_steel", [box(p + d * w * i / m + UP * 11.12, d * .035, UP * .52, k * .08) for i in range(1, m)], (34, 36, 40)); G.add("ao_steel", beam(p + UP * 11.56 + k * .06, q + UP * 11.56 + k * .06, .05), (196, 200, 202))
    # the dark box of the roof beside the Chappell Stand, its two steps, the pale struts under it, the dark walls behind
    a, b = A + u * .25, E + v * 0; w = np.linalg.norm(b - a); G.add("ao_paint", plate([(0, 13.68), (w, 13.68), (w, 14.42), (0, 14.42)], a, u, UP, v * .2), (82, 82, 86), plain=True); G.add("ao_paint", plate([(0, 13.28), (w, 13.28), (w, 13.7), (0, 13.7)], a + v * .3, u, UP, v * .15), (54, 54, 58), plain=True); G.add("ao_paint", [quad(a + u * x - v * .012 + UP * 13.68, a + u * (x + .03) - v * .012 + UP * 13.68, a + u * (x + .03) - v * .012 + UP * 14.42, a + u * x - v * .012 + UP * 14.42) for x in np.arange(1.5, w, 1.9)], (44, 44, 48), plain=True)
    G.add("ao_paint", [box(a + u * .55 - v * .1 + UP * 13.9, u * .5, UP * .35, v * .22), box(a + u * .7 - v * .1 + UP * 13.42, u * .65, UP * .17, v * .3)], (146, 148, 150), plain=True)
    for x0, x1 in ((6.5, 7.2), (7.45, 7.3)): G.add("ao_paint", tube(A + u * x1 + v * 1.2 + UP * 10.6, A + u * x0 + v * 1.2 + UP * 13.3, .15, n=9), (170, 168, 162), plain=True)
    G.add("ao_paint", [quad(A + u * x + v * 1.0 + UP * 9.62, A + u * (x + 1.22) + v * 1.0 + UP * 9.62, A + u * (x + 1.22) + v * 1.0 + UP * 10.18, A + u * x + v * 1.0 + UP * 10.18) for x in np.arange(.5, 5.6, 1.26)], (128, 124, 112), plain=True)
    G.add("ao_paint", [quad(p, q, q + UP * 14.25, p + UP * 14.25) for p, q in ((BK, E2),)], (44, 42, 42), plain=True)
    # the grey end wall of the Chappell Stand under its rake, leaning at the front
    f = lambda d: L.at(-.1 - .2 * (d - 5.3), d, 0); L = FC0; O = f(0); U = (f(12.) - O) / 12.; W = L.at(1.0, 0, 0) - L.at(0, 0, 0); G.add("ao_paint", plate([(6.6, 3.2), (6.6, 6.1), (4.7, 10.35), (5.4, 10.9), (12.3, 14.3), (15.6, 15.9), (15.6, 3.2)], O, U, UP, W * .35), (64, 66, 70), plain=True)
    G.add("ao_paint", [plate(p, O - W * .006, U, UP, -W * .03) for p in ([(10.15, 4.5), (10.19, 4.5), (10.19, 12.6), (10.15, 12.6)],)], (108, 108, 110), plain=True)
    # the bridge the roof climbers cross
    p, q = np.array([-39.9, 32.1, 114.9]), np.array([-50.0, 26.55, 105.65]); D = q - p; w = np.linalg.norm(D); o = np.cross(D / w, UP); o /= np.linalg.norm(o); n = np.cross(o, D / w); n = n if n[1] > 0 else -n; wh = (224, 226, 224)
    G.add("ao_steel", [box((p + q) / 2 + o * z + n * .3, D / 2, n * .3, o * .05) for z in (-.5, .5)] + [box(p + D * v + n * .22, o * .46, UP * .02, D / w * .13) for v in np.linspace(.01, .99, int(w / .36))], wh)
    m = np.linspace(0, 1, 8); G.add("ao_steel", [beam(p + o * z + n * h, q + o * z + n * h, .055) for z in (-.5, .5) for h in (1.25, .92)] + [beam(p + D * v + o * z + n * .6, p + D * v + o * z + n * 1.25, .05) for v in m for z in (-.5, .5)], wh)
    F, B = np.array(WF[0], float), np.array(WB[0], float); t = (F - np.array(WF[1])) * [1, 0, 1]; t /= np.linalg.norm(t); X = lambda v, h: F + (B - F) * v + t * (.5 + np.interp(v, TIP[0], TIP[1])) + UP * (np.interp(v, TIP[0], TIP[2]) + h)
    P = [q + n * 1.25 - o * 0, X(.52, .25), X(.44, .5), X(.36, 1.15), X(.28, 1.2), X(.2, 1.2), F + (B - F) * .3 - t * .8 + UP * 1.75]
    G.add("ao_steel", [tube(a, b, .035, n=6) for a, b in zip(P[:-1], P[1:])] + [tube(a - UP * .4, b - UP * .4, .03, n=5) for a, b in zip(P[3:-1], P[4:])] + [beam(a - UP * h, a, .05) for a, h in zip(P[3:], (1.15, 1.2, 1.2, 1.3))], wh)


def stair_tower(G):
    """the first model's stair tower at the east stand's south end comes out (east_ends builds it again)"""
    for p in G.k.find("ao_stands", "ao_concrete"):
        c = p.V.mean(1); m = p.keep & (c[:, 0] > 98) & (c[:, 2] > 60) & (c[:, 2] < 77); p.keep &= ~m


def poles(G):
    """the four light towers: a round pole 1.9 m thick at the foot, a cut top, nine rows of nine lamps on their racks 57 to 65 m up, the spine behind"""
    G.k.drop("ao_towers", ""); G.node = "ao_towers"
    for x, z, R in ((-69.6, 118.4, 51.7), (-74.9, -84.3, 52.8), (64.3, -110.9, 53.9), (105.0, 75.5, 53.4)):
        c = np.array([x, 0., z]); f = (np.array([-1, 0, 1.]) if x > 0 > z else -c); f /= np.linalg.norm(f); r = np.cross(UP, f); r /= np.linalg.norm(r); P = lambda o, y, u=0.: c + f * o + UP * (R + y) + r * u; W_ = (222, 220, 212); e = np.array([-2.35, 4.35])
        G.add("ao_steel", [tube(c, P(0, 0), .98, .86, 20), tube(P(0, -.1), P(0, .1), 1.06, n=20), tube(P(0, 0), P(0, 2.5), .86, .84, 20), tube(P(.1, 2.2), P(*e), .84, .66, 16)], W_)
        m0, m1 = P(-2.75, 3.95), P(1.5, 12.2); w = (m1 - m0) / np.linalg.norm(m1 - m0); n_ = np.cross(r, w); v = lambda t, a, b: m0 + (m1 - m0) * t + r * a * (.52 - .32 * t) + n_ * b * (.4 - .24 * t); q = [[v(t, a, b) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for t in (0, 1)]; G.add("ao_steel", [quad(q[0][j], q[0][(j + 1) % 4], q[1][(j + 1) % 4], q[1][j]) for j in range(4)] + [quad(*q[0]), quad(*q[1])], W_)          # the tapering mast behind the lamps
        t = np.array([.47, .883]); lean = lambda u, y, o=0.: P(.35 + t[0] * y + o * t[1], 3.55 + t[1] * y - o * t[0] * .3, u); hw = lambda y: 3.65 + .05 * y; d = f * .88 - UP * .475; h = np.cross(r, d)
        ys = [y * .8 for y in (.65, 1.75, 2.75, 4.35, 5.35, 6.35, 7.95, 8.95, 9.95)]; G.add("ao_steel", [beam(lean(a * hw(0), 0, -.3), lean(a * hw(8.1), 8.1, -.3), .13) for a in (-.94, -.47, 0, .47, .94)] + [beam(lean(-hw(y), y, -.12), lean(hw(y), y, -.12), .09) for y in ys], (92, 92, 92))
        for y in (0., 2.95, 5.85):          # the walkways between mast and lamps, their rails
            a, b = lean(0, y, -.45), lean(0, y, -2.5); a[1] = b[1] = lean(0, y)[1] - .1; g = hw(y) + .1; G.add("ao_paint", quad(a - r * g, a + r * g, b + r * g, b - r * g), (72, 72, 74), plain=True); G.add("ao_steel", [pipe(np.array([a - r * g + UP * z, b - r * g + UP * z, b + r * g + UP * z, a + r * g + UP * z]), .035, 4) for z in (.02, .55, 1.05)] + [beam(p, p + UP * 1.05, .05) for p in (a - r * g, b - r * g, b, b + r * g, a + r * g)], (120, 122, 122))
        q = np.array([lean(u, -.25 + .3 * (u / 4.1) ** 2, .1) for u in np.linspace(-4.1, 4.1, 9)]); G.add("ao_steel", pipe(q, .1, 6), W_); B, L = [], []
        for y in ys:
            for u in np.linspace(-1, 1, 9): p = lean(u * (hw(y) - .25), y, .15); B += [box(p, r * .36, h * .30, d * .16), quad(*(p + d * a + h * .3 + r * b + UP * z for a, b, z in ((.1, -.36, 0), (.1, .36, 0), (.48, .33, .03), (.48, -.33, .03))))]; L.append(quad(*(p + d * .17 + r * a * .32 + h * b * .26 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)))))
        G.add("ao_steel", B, (150, 152, 146)); G.add("ao_lamp", L, (232, 236, 236), plain=True)


def seat_rule(out):
    """the game's own rule (seat_rule.gd) on the finished files: a floor under every seat, two metres free above it, and never a seat all alone"""
    import glob; from glbkit import Kit
    V = np.concatenate([p.V for p in Kit(os.path.join(out, "adelaide.glb")).prims]); f = sorted(glob.glob(os.path.join(out, "seats_*.bin"))); S = [np.fromfile(x, "<f4").reshape(-1, 12) for x in f]; F = np.concatenate([np.full(len(s), i) for i, s in enumerate(S)]); S = np.concatenate(S); p = S[:, [3, 7, 11]].astype(float) - S[:, [2, 6, 10]] * .553      # the middle of the seat drawn (seat_tmpl.bin)
    lo, hi = V.min(1), V.max(1); T = shapely.STRtree(shapely.points(p[:, 0], p[:, 2])); I, J, H = [], [], []
    for k in range(0, len(V), 40000):
        t, s = T.query(shapely.box(lo[k:k + 40000, 0], lo[k:k + 40000, 2], hi[k:k + 40000, 0], hi[k:k + 40000, 2])); m = (lo[t + k, 1] < p[s, 1] + 8) & (hi[t + k, 1] > p[s, 1] - 7); t, s = t[m] + k, s[m]; a, b, c = (V[t, i].astype(float) for i in range(3)); q = p[s]
        e, g, r = (b - a)[:, [0, 2]], (c - a)[:, [0, 2]], (q - a)[:, [0, 2]]; D = e[:, 0] * g[:, 1] - e[:, 1] * g[:, 0]; ok = np.abs(D) > 1e-9; D = np.where(ok, D, 1); u = (r[:, 0] * g[:, 1] - r[:, 1] * g[:, 0]) / D; v = (e[:, 0] * r[:, 1] - e[:, 1] * r[:, 0]) / D; ok &= (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6); J.append(s[ok]); H.append((a[:, 1] + u * (b - a)[:, 1] + v * (c - a)[:, 1])[ok])
    J, H = np.concatenate(J), np.concatenate(H); fl = np.full(len(p), -np.inf); m = H <= p[J, 1] + .25; np.maximum.at(fl, J[m], H[m]); no = fl < p[:, 1] - 6; base = np.where(no, p[:, 1] - .3, fl); up = np.full(len(p), np.inf); m = H > base[J] + .05; np.minimum.at(up, J[m], H[m]); drop = p[:, 1] - fl; bad = no | (drop > np.median(drop[~no]) + .6) | (up - base < 2.02); o = S[:, [3, 7, 11]]; k = np.hypot(o[:, 0] + 82.35, o[:, 2] + 59.25) + abs(o[:, 1] - 5.7) < .12; S[k, 3] += S[k, 2] * .18; S[k, 11] += S[k, 10] * .18; bad |= (o[:, 0] < 27.3) & (o[:, 0] > 26.9) & (abs(o[:, 1] - 2.8) < .04) & (abs(o[:, 2] + 91.5) < .4); n0 = bad.sum()
    from scipy.spatial import cKDTree
    while True:
        k = np.flatnonzero(~bad); c = cKDTree(p[k]).query(p[k], k=2)[0][:, 1]
        if not (c > .99).any(): break
        bad[k[c > .99]] = True
    k = np.flatnonzero(~bad); q = p[k]; X = S[k][:, [0, 4, 8]].astype(float); I2 = cKDTree(q).query_pairs(1.55, output_type="ndarray"); d = q[I2[:, 1]] - q[I2[:, 0]]; dx = np.abs((d * X[I2[:, 0]]).sum(1)); dz = np.sqrt(np.maximum(d[:, 0] ** 2 + d[:, 2] ** 2 - dx ** 2, 0)); I2 = I2[(dx < .95) & (dz < 1.25) & (np.abs(d[:, 1]) < .5)]
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    _, lab = connected_components(coo_matrix((np.ones(len(I2)), (I2[:, 0], I2[:, 1])), shape=(len(k), len(k))), directed=False); few = (np.bincount(lab)[lab] <= 2) & (np.abs(q[:, 1] - 20.75) > .03) & (np.abs(q[:, 1] - 21.1) > .03); print("two by themselves", int(few.sum()), q[few].round(1).tolist()); bad[k[few]] = True
    Z = p[bad]; print([(round(float(y), 2), int((np.abs(Z[:, 1] - y) < .02).sum())) for y in np.unique(Z[:, 1].round(2))]); print("seat rule: out", int(n0), "alone", int(bad.sum() - n0), "left", int((~bad).sum()))
    for i, x in enumerate(f): S[(F == i) & ~bad].astype("<f4").tofile(x)


def ring_s(p):
    A, B = PIT, np.roll(PIT, -1, 0); D = B - A; Z = np.r_[0, np.cumsum(np.hypot(*D.T))]; o = np.empty(len(p))
    for i in range(0, len(p), 20000):
        q = p[i:i + 20000, None].astype(float); t = np.clip(((q - A) * D).sum(2) / (D * D).sum(1), 0, 1); m = np.linalg.norm(A + t[..., None] * D - q, axis=2).argmin(1); o[i:i + 20000] = Z[m] + t[np.arange(len(m)), m] * np.hypot(*D[m].T)
    return o


if __name__ == "__main__":
    G = Ground(os.path.join(BASE, "adelaide.glb")); G.k.paint("ao_led", (255, 255, 255), rough=.45); G.k.paint("scoreboard", (255, 255, 255), rough=.45); G.k.paint("ao_mirror", (255, 255, 255), rough=.12, metal=.45); G.k.paint("ao_glass_", (255, 255, 255), rough=.5) if 0 else None; next(m for m in G.k.j["materials"] if m["name"] == "ao_glass")["pbrMetallicRoughness"].update(metallicFactor=0., roughnessFactor=.42); west_tones(G); G.k.paint("ao_lamp", (255, 255, 255), rough=.45); G.k.paint("ao_clear", (255, 255, 255), rough=.12, alpha=.17); clear_out(G); poles(G); stair_tower(G)
    HO.build(G, EL)
    for n, f in (("ao_west", west), ("ao_east", east), ("ao_river", river), ("ao_low", lower), ("ao_corners", lambda G: (screens(G), old_end(G), corner(G)))): G.node = n; f(G); print(n, G.count.get(n))
    G.save(OUT); chair().tofile(os.path.join(OUT, "seat_tmpl_seat_ao_orange.bin")); seat_rule(OUT)
