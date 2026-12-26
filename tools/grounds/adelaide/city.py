"""city.py BASE OUT TONES: Adelaide behind the ground. The buildings' tones as measured in the photo (sweetlime_2024, tones in city_tones.json),
heights the map had wrong put right from the same photo, and the tall blocks past FAR metres modelled: dark glass set back behind floor slabs and piers.
Every roof takes the colour the satellite has over its outline (roof_tones.json: one measured tone a building, no picture), its walls a step under it.
BASE holds the untouched buildings.bin, buildings_col.bin and landmarks.glb; OUT gets the three finished files."""
import json, sys, os, colorsys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from glbkit import Kit, quad, box, beam, tube, pipe

FAR, END, TALL = 700., 1750., 18.     # GroundModels' own facades (SURROUNDS "facades") do what is nearer than FAR
HEIGHTS = {9: 73.0, 1752: 57.5, 10: 48.5, 203: 3.0}     # the InterContinental, Eos, the Riverside building, the Festival Centre's deck: metres, off the photo
GONE = {96, 1517, 1642, 79, 1828}                          # St Peter's Cathedral as a 51 m block: landmarks.glb has the cathedral itself, and this stood round it; the tennis centre's (below)
FAC, FLOOR = .70, 3.3
# the game takes buildings_col.bin as linear light and multiplies it by SURROUNDS' building_tint; a sunlit flat roof then films at 2.1 times its paint (26 Dec film)
LIN = lambda c: np.where(np.asarray(c, float) <= 10.3, np.asarray(c, float) / 3294.6, ((np.asarray(c, float) / 255 + .055) / 1.055) ** 2.4)
SRGB = lambda v: np.where(np.asarray(v) <= .0031308, np.asarray(v) * 3294.6, (1.055 * np.maximum(v, 1e-9) ** (1 / 2.4) - .055) * 255)
TINT, FILM = float(LIN(.627 * 255)), 2.1


def ears(P):
    """a flat outline cut into triangles"""
    P = np.asarray(P, float); I = list(range(len(P))); cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    if sum(P[i - 1][0] * P[i][1] - P[i][0] * P[i - 1][1] for i in I) < 0: I = I[::-1]
    T = []; g = 0
    while len(I) > 3 and g < 4000:
        g += 1
        for k in range(len(I)):
            a, b, c = I[k - 1], I[k], I[(k + 1) % len(I)]
            if cr(P[a], P[b], P[c]) <= 1e-9: continue
            if any(cr(P[a], P[b], P[q]) > -1e-9 and cr(P[b], P[c], P[q]) > -1e-9 and cr(P[c], P[a], P[q]) > -1e-9 for q in I if q not in (a, b, c)): continue
            T.append((a, b, c)); I.pop(k); break
        else: break
    if len(I) >= 3: T += [(I[0], I[k], I[k + 1]) for k in range(1, len(I) - 1)]
    return np.array(T)


def ward(K, a=(366.4, -366.0), b=(252.2, -396.2), h=48.0, y0=-.03, deep=17.0):
    """the hospital's long ward block behind the north-east light tower (afl04_2025: right end, height, bay 5.9 m and storey 4.35 m measured there): dark piers in
    front, pale panels and window strips between them, a brown strip and a white edge at the top"""
    A = np.array([a[0], y0, a[1]]); B = np.array([b[0], y0, b[1]]); L = np.linalg.norm(B - A); t = (B - A) / L; UP = np.array([0, 1., 0]); o = np.cross(UP, t); o = o if o[2] > 0 else -o; n = round(L / 5.9); w = L / n
    P = lambda s, y, d=0.: A + t * s + UP * y + o * d; R = lambda s0, s1, y0_, y1, d=0.: quad(P(s0, y0_, d), P(s1, y0_, d), P(s1, y1, d), P(s0, y1, d)); add = lambda V, c: K.add("town_paint", np.concatenate(V), node="town", col=c)
    for back in (0., -deep):
        k = 1 if back == 0. else -1; tops = [43.9 - 4.35 * i for i in range(10)]; pan = [R(0, L, 43.9, 44.9, back)] + [R(0, L, max(0, q - 6.3 + 1.95), q - 1.95, back) for q in tops]
        pan += [np.concatenate([quad(P(0, q - 1.95, back), P(L, q - 1.95, back), P(L, q - 1.95, back - .3 * k), P(0, q - 1.95, back - .3 * k))]) for q in tops]
        add(pan, (164, 159, 146)); add([R(0, L, q - 1.95, q, back - .3 * k) for q in tops], (74, 79, 80)); add([R(0, L, 44.9, 47.5, back - .1 * k)], (124, 82, 64))
        add([R(s - .04, s + .04, q - 1.95, q, back - .2 * k) for q in tops for i in range(n) for s in np.linspace(i * w, (i + 1) * w, 6)[1:-1]], (150, 146, 136)); add([box(P(i * w, 23.8, back + .2 * k), t * .5, UP * 23.8, o * .32) for i in range(n + 1)], (58, 52, 54))
    add([quad(P(s, 0, .5), P(s, 0, -deep - .5), P(s, 47.6, -deep - .5), P(s, 47.6, .5)) for s in (-.5, L + .5)], (56, 48, 60)); add([box(P(L / 2, 47.8, -deep / 2), t * (L / 2 + .7), UP * .2, o * (deep / 2 + .7))], (190, 188, 182))
    add([box(P(s, 49.0, -3.), t * .36, UP * 1.0, o * .5) for s in np.arange(13.5, 24.5, 1.15)], (132, 132, 128))


def deck(K, y0):
    """the low hall on the arena's plaza side with the terrace on its roof (southgate_2026: 5 m of plain beige wall, a shopfront to the street, a railing round the top; its plan
    off the satellite, its near corner off outside_2026) and the dark steps that go up round its corner to the arena's door: seats of three steps' height by the wall, single
    steps where they turn (outside_2026, bottom left). The first map had all this as one hall 9 m high"""
    add = lambda V, c: K.add("town_paint", np.concatenate(V), node="town", col=c); UP = np.array([0, 1., 0]); T, G, N, R = 1.95, -1.6, 10, .182; P3 = lambda p, y: np.array([p[0], y, p[1]])
    hall = np.array([(12.4, 186.6), (16.8, 193.2), (19.4, 201.5), (20.9, 211), (20.9, 224), (8.8, 226.8), (-1.6, 189.7)]); H = 5.0; n = len(hall); WALL, DARK = (186, 164, 136), (30, 38, 42)
    add([np.array([P3(p, H - .12) for p in hall])[ears(hall)]], (176, 174, 168))
    for i in range(n):
        a, b = P3(hall[i], 0), P3(hall[(i + 1) % n], 0); t = (b - a) / np.linalg.norm(b - a); o = np.cross(UP, t); o = o if o @ (a - P3(hall.mean(0), 0)) > 0 else -o; w = lambda y1, y2, d=0.: quad(a + o * d + UP * y1, b + o * d + UP * y1, b + o * d + UP * y2, a + o * d + UP * y2)
        shop = i in (2, 3); add([w(1.75 if shop else G, H)], WALL); add([quad(a + UP * H, b + UP * H, b - o * .3 + UP * H, a - o * .3 + UP * H), w(H - .12, H, -.3)], (196, 176, 150))
        if shop:
            L = np.linalg.norm(b - a); m = round(L / 2.7); add([w(G, 1.75, -.3), quad(a + UP * 1.75, b + UP * 1.75, b - o * .3 + UP * 1.75, a - o * .3 + UP * 1.75)], DARK); add([box(a + t * L * k / m - o * .22 + UP * .1, t * .05, UP * 1.66, o * .08) for k in range(m + 1)] + [box((a + b) / 2 - o * .22 + UP * y, t * L / 2, UP * .05, o * .08) for y in (1.0, 1.7)], (52, 58, 62))
        if i < 5: a, b = a - o * .7, b - o * .7; add([tube(a + UP * (H + 1.05), b + UP * (H + 1.05), .03, n=6)] + [box(a + (b - a) * u + UP * (H + .5), t * .03, UP * .55, o * .06) for u in np.linspace(0, 1, max(2, int(np.linalg.norm(b - a) / 1.8)))], (62, 66, 70))
    rs = lambda C, m: (lambda C: np.stack([np.interp(np.linspace(0, 1, m), np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))] / np.linalg.norm(np.diff(C, axis=0), axis=1).sum(), C[:, j]) for j in (0, 1)], 1))(np.array(C, float))
    def soft(C): C = np.concatenate([[C[0]] * 2, C, [C[-1]] * 2]); return np.stack([np.convolve(C[:, j], np.ones(5) / 5, "valid") for j in (0, 1)], 1)
    S0, S1 = rs([(12.9, 186.4), (10.9, 183.3)], 4), rs([(9.4, 188.0), (7.5, 185.3)], 4); O = np.concatenate([S0, soft(rs([(10.9, 183.3), (10.2, 181.2), (8.4, 179.6), (5.6, 178.8), (1.5, 178.6), (-4.4, 178.6)], 26))[1:]]); I = np.concatenate([S1, soft(rs([(7.5, 185.3), (6.9, 184.2), (5.8, 183.4), (4.2, 182.9), (1.0, 182.7), (-3.4, 182.7)], 26))[1:]])
    ring = lambda k: O + (I - O) * k / N; STEP, FACE, NOSE = (132, 130, 124), (58, 58, 58), (168, 166, 158); y = lambda k: T - (N - k) * R
    def flight(j0, j1, ks):
        for q, k in enumerate(ks):
            k2 = ks[q + 1] if q + 1 < len(ks) else N; h, lo, a, b = y(k2) if q + 1 < len(ks) else T, y(k) if q else G, ring(k), ring(k2); V, W, S = [], [], []
            c = a + (b - a) * min(1., .06 / max(1e-6, np.linalg.norm(b[0] - a[0])))
            for i in range(j0, j1): V.append(quad(P3(a[i], lo), P3(a[i + 1], lo), P3(a[i + 1], h), P3(a[i], h))); S.append(quad(P3(a[i], h), P3(a[i + 1], h), P3(c[i + 1], h), P3(c[i], h))); W.append(quad(P3(c[i], h), P3(c[i + 1], h), P3(b[i + 1], h), P3(b[i], h)))
            add(V, FACE); add(S, NOSE); add(W, STEP); add([quad(P3(a[j], G), P3(b[j], G), P3(b[j], h), P3(a[j], h)) for j in (j0, j1)], FACE)
    flight(0, 3, [0, 3, 6]); flight(3, len(O) - 1, list(range(N)))
    top = np.concatenate([ring(N), [(-2.0, 188.6), (12.4, 186.6)][:1], [ring(N)[0] + (0, .6)]]); add([np.array([P3(p, T) for p in top])[ears(top)]], STEP)
    for j in (4, 9, 15): a, b = P3(ring(0)[j], y(1) + .95), P3(ring(N)[j], T + .95); add([tube(a, b, .025, n=6), tube(a - (b - a) * .08, a, .025, n=6)] + [tube(a + (b - a) * u - UP * .95, a + (b - a) * u, .022, n=5) for u in (.03, .5, .97)], (150, 152, 152))
    add([box(np.array([12.0, 1.4, 183.1]), np.array([.17, 0, .1]), UP * 1.45, np.array([-.06, 0, .1]))], (66, 68, 70))      # the light post by the lowest step


def leaves(K, path):
    """the trees by the gates and the figs behind the Hill, leaf by leaf, on limbs (the Gabba's near_trees.py); a share under 1 keeps fewer, bigger sprays; bare: a plane tree in winter"""
    import importlib.util; from PIL import Image as Im; import io as io_
    sp = importlib.util.spec_from_file_location("gabba_near", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "gabba", "near_trees.py")); N = importlib.util.module_from_spec(sp); sp.loader.exec_module(N)
    tex = N.sheet(256); a = np.asarray(Im.open(io_.BytesIO(tex))).astype(float); a[..., :3] = np.clip(a[..., :3] * [1.75, 1.0, .75], 0, 255); f = io_.BytesIO(); Im.fromarray(a.astype("uint8")).save(f, "PNG")
    K.paint("fig_leaf", (255, 255, 255), 1., tex=tex, cut=True); K.paint("figheart_leaf", (24, 31, 16), 1.); K.paint("fig_trunk", (92, 84, 72), 1.); K.paint("bare_leaf", (255, 255, 255), 1., tex=f.getvalue(), cut=True); n = 0
    for m in K.j["materials"]:
        if m["name"].startswith(("fig", "bare")): m["doubleSided"] = False
    for i, (x, z, h, R, y0, lo, part, kind) in enumerate(json.load(open(path))):
        for m, (V, M, U) in N.tree(x, z, h, R, lo, y0, i + 3).items():
            if m == "figheart_leaf" and kind == "bare": continue
            if m == "fig_leaf" and part < 1:
                k = len(V) // 4; q = np.random.RandomState(i).permutation(k)[:max(40, int(k * part))]; V, M, U = (w.reshape(4, k, 3, -1)[:, q] for w in (V, M, U)); c = V.reshape(4, len(q), 3, 3).mean((0, 2))[None, :, None]; V = c + (V - c) * (part ** -.5 if kind != "bare" else 1.); V, M, U = V.reshape(-1, 3, 3), M.reshape(-1, 3, 3), U.reshape(-1, 3, 2)
            K.new.setdefault(("land_trees", "bare_leaf" if m == "fig_leaf" and kind == "bare" else m, False), []).append((V, M, U, None)); n += len(V)
    print("trees leaf by leaf", i + 1, "triangles", n)


def tennis(K, F, y0=-.03):
    """the tennis centre beside the Riverbank Stand's west end (sweetlime_2024, its camera solved: slc.py): the arena's white vault on trusses, the white-roofed pavilion
    on its posts, the club house with the red roof and its solar panels"""
    UP = np.array([0, 1., 0]); add = lambda V, c: K.add("town_paint", np.concatenate(V), node="town", col=c); G3 = lambda p, y: np.array([p[0], y0 + y, p[1]])
    NW, NE, SE, SW = (np.array(v, float) for v in ((-71.3, 182.6), (-6.8, 168.5), (11, 244.5), (-54, 260))); h = lambda v: 11.8 + 4.2 * (1 - (2 * v - 1) ** 2) - 3.4 * np.clip(2 * v - 1, 0, 1) ** 2; n, m = 24, 12
    at = lambda u, v: (NW * (1 - v) + NE * v) * (1 - u) + (SW * (1 - v) + SE * v) * u; pt = lambda u, v, dy=0.: G3(at(u, v), h(v) + dy); q = lambda A, B, C_, D: np.stack([np.stack([A, B, C_], 1), np.stack([A, C_, D], 1)], 1).reshape(-1, 3, 3)
    M = np.array([[pt(u, v) for v in np.linspace(0, 1, n + 1)] for u in (0, 1)]); add([q(M[0, :-1], M[1, :-1], M[1, 1:], M[0, 1:])], (158, 159, 158))
    for e in (M[0], M[1], M[:, 0], M[:, -1]): add([q(e[:-1], e[1:], e[1:] - UP * .7, e[:-1] - UP * .7)], (190, 192, 192))
    low = lambda u, v, y: G3(at(u, v), y); V_ = np.linspace(0, 1, n + 1)
    for u, c in ((.004, (206, 206, 203)), (.996, (150, 152, 152))): add([q(np.array([low(u, a, 7.6) for a in V_[:-1]]), np.array([low(u, b, 7.6) for b in V_[1:]]), np.array([pt(u, b, -.3) for b in V_[1:]]), np.array([pt(u, a, -.3) for a in V_[:-1]]))], c)      # the panels under the arch at each end
    for v in (0., 1.):          # the trusses along the two straight sides, a post at each corner
        k = np.linspace(.01, .99, 15); T = [pt(u, v, -.6) for u in k]; B = [pt(u, v, -3.2) for u in k]
        add([tube(T[i], T[i + 1], .16, n=6) for i in range(14)] + [tube(B[i], B[i + 1], .16, n=6) for i in range(1, 13)] + [tube(T[0], B[1], .16, n=6), tube(B[13], T[14], .16, n=6)] + [tube(B[i], T[i + 1], .1, n=5) if i % 2 else tube(T[i], B[i + 1], .1, n=5) for i in range(14)] + [tube(p, p - UP * (p[1] - y0), .38, n=10) for p in (pt(.01, v, -.6), pt(.99, v, -.6))], (158, 159, 158))
    def block(P, y1, wall, top=None, y=0.):          # a plain-walled piece on a plan outline
        P = np.asarray(P, float); L_ = len(P); add([quad(G3(P[i], y), G3(P[(i + 1) % L_], y), G3(P[(i + 1) % L_], y1), G3(P[i], y1)) for i in range(L_)], wall); add([np.array([G3(p, y1) for p in P])[ears(P)]], top or wall)
    BR, DK, WH = (150, 78, 52), (44, 48, 52), (156, 156, 152); R4 = lambda u0, u1, v0, v1: [at(u0, v0), at(u1, v0), at(u1, v1), at(u0, v1)]
    block(R4(.03, .97, .2, .97), 11.0, DK); block(R4(.0, .16, .03, .2), 6.6, BR); block(R4(.80, .99, .05, .2), 6.6, BR); block(R4(.0, 1., .97, 1.0), 4.6, BR); block(R4(.98, 1.0, .2, 1.), 5.0, BR); block(R4(0, .02, .2, 1.), 7.4, DK)
    deck(K, y0); skirt = np.array([(-66., 174.5), (-62., 170.5), (-27., 163.5), (-19., 167.5), (-20., 171.), (-66., 181.)])
    c = skirt.mean(0); block(skirt, 8.0, WH, WH, 6.8); block(c + (skirt - c) * .93, 6.8, BR)
    # the pavilion: a white roof on posts, glass behind them, the plant on top
    P = F[1642]; T = ears(P); R = np.array([G3(p, 8.0) for p in P]); add([R[T]], (156, 156, 152)); add([quad(R[i], R[(i + 1) % 5], R[(i + 1) % 5] - UP * .8, R[i] - UP * .8) for i in range(5)], (196, 196, 192)); add([(R - UP * .8)[T]], (150, 150, 148)); c = P.mean(0); Q = c + (P - c) * .9
    add([quad(G3(Q[i], 0), G3(Q[(i + 1) % 5], 0), G3(Q[(i + 1) % 5], 7.3), G3(Q[i], 7.3)) for i in range(5)], (62, 70, 74))
    for i in range(5):
        e = np.linalg.norm(P[(i + 1) % 5] - P[i]); k = max(1, round(e / 7)); add([beam(G3(c + (P[i] * (1 - s) + P[(i + 1) % 5] * s - c) * .98, 0), G3(c + (P[i] * (1 - s) + P[(i + 1) % 5] * s - c) * .98, 7.3), .3) for s in np.arange(k) / k], (198, 198, 194))
    block([(-80.5, 132.7), (-75.5, 150.8), (-83.7, 152.6), (-88.3, 133.9)], 8.7, (120, 122, 120), (104, 108, 106), 7.9)
    # the club house: cream walls with a strip of glass, a red roof edge, the panels in rows
    P = F[79]; L = len(P); T = ears(P); R = np.array([G3(p, 7.4) for p in P]); c = P.mean(0); add([R[T], (R - UP * .5)[T]], (138, 62, 54)); add([quad(R[i] + UP * .12, R[(i + 1) % L] + UP * .12, R[(i + 1) % L] - UP * .6, R[i] - UP * .6) for i in range(L)], (156, 72, 60)); ar = sum(P[i - 1][0] * P[i][1] - P[i][0] * P[i - 1][1] for i in range(L))
    for i in range(L):
        a, b = P[i], P[(i + 1) % L]; e = np.linalg.norm(b - a); t = (b - a) / e; o = np.array([-t[1], t[0]]) * (1 if ar > 0 else -1); a, b = a + o * .8, b + o * .8      # the walls stand in under the roof
        if e < 9: add([quad(G3(a, 0), G3(b, 0), G3(b, 7), G3(a, 7))], (176, 162, 132)); continue
        add([quad(G3(a, 0), G3(b, 0), G3(b, 3.6), G3(a, 3.6)), quad(G3(a, 5.9), G3(b, 5.9), G3(b, 7), G3(a, 7))], (176, 162, 132)); add([quad(G3(a + o * .3, 3.6), G3(b + o * .3, 3.6), G3(b + o * .3, 5.9), G3(a + o * .3, 5.9))], (58, 92, 98))
        add([quad(G3(a + t * s, 3.6), G3(a + t * min(e, s + .9), 3.6), G3(a + t * min(e, s + .9), 5.9), G3(a + t * s, 5.9)) for s in np.arange(0, e - .5, 6.2)], (176, 162, 132))
    from shapely.geometry import Polygon, box as rect
    from shapely.affinity import rotate
    t = P[6] - P[5]; g = np.degrees(np.arctan2(t[1], t[0])) - 90; court = Polygon([(-112.3, 164.4), (-124.3, 167.9), (-115.1, 204.8), (-105.1, 201.6)]); poly = Polygon(P).buffer(-1.6).difference(court.buffer(1.2))
    for z in np.arange(-60, 60, 4.2):
        for x in np.arange(-80, 80, 20.8):
            for s in (0, 2.1):
                w = poly.intersection(rotate(rect(c[0] + x, c[1] + z + s, c[0] + x + 20., c[1] + z + s + 1.88), g, origin=tuple(c)))
                for w in getattr(w, "geoms", [w]):
                    if w.geom_type == "Polygon" and w.area > 3: Z = np.array(w.exterior.coords)[:-1]; add([np.array([G3(p, 7.58) for p in Z])[ears(Z)]], (44, 42, 54))
    Z = np.array(court.exterior.coords)[:-1]; add([np.array([G3(p, 7.5) for p in Z])[ears(Z)]], (170, 168, 160)); add([box(G3(Z.mean(0) + (Z[2] - Z[1]) / np.linalg.norm(Z[2] - Z[1]) * d, 8.1), G3((Z[2] - Z[1]) / np.linalg.norm(Z[2] - Z[1]), -y0) * 1.3, UP * .6, G3((Z[1] - Z[0]) / np.linalg.norm(Z[1] - Z[0]), -y0) * 2.6) for d in (-11, -7, -3.4, .4, 4, 7.8, 11.2)], (186, 186, 182))


def festival(K, y0=-.03):
    """the Festival Centre's two white faceted shells over the river (sweetlime_2024, its camera solved: slc.py). The faces to the river are the photo's corners; the far sides,
    which no photo here shows, close down to the map's outline"""
    G3 = lambda p: np.array([p[0], y0 + p[2], p[1]]); add = lambda V, c: K.add("town_paint", np.concatenate(V), node="town", col=c); f = lambda *P: np.concatenate([np.stack([G3(P[0]), G3(P[i]), G3(P[i + 1])])[None] for i in range(1, len(P) - 1)]); W_, DK = (172, 172, 170), (50, 52, 56)
    # the playhouse, nearer the bridge
    tl, e1, e2, e3, tr = (93, 441, 4.5), (62.7, 444.7, 8), (48.9, 457.7, 8), (40.8, 480.5, 8), (45.7, 488.6, 4.5); a, b, c, d = (92.5, 466.4, 18), (78.6, 485.5, 18), (80.5, 453.4, 13.6), (62, 476.4, 13.6); k0, k1 = (120, 470, 2.8), (100, 504, 2.8)
    add([f(tl, a, c), f(tl, c, e1), f(e1, c, d, e2), f(e2, d, e3), f(c, a, b, d), f(d, b, tr), f(d, tr, e3), f(a, tl, k0), f(a, k0, k1, b), f(b, k1, tr)], W_); low = lambda q, s=.0: (q[0] + s, q[1] + s * .3, 2.5); add([f(low(p, 2), low(q, 2), (q[0] + 2, q[1] + .6, 7.6), (p[0] + 2, p[1] + .6, 7.6)) for p, q in ((e1, e2), (e2, e3))] + [f(tl, low(e1, 2), (e1[0] + 2, e1[1] + .6, 7.6)), f(tr, low(e3, 2), (e3[0] + 2, e3[1] + .6, 7.6))], DK)
    add([f(p, q, q[:2] + (2.5,), p[:2] + (2.5,)) for p, q in (((178, 426.3, 5), (165.5, 427.5, 5)), ((165.5, 427.5, 5), (140, 455, 5)), ((140, 455, 5), (136, 471.7, 5)), ((136, 471.7, 5), (158.4, 499.5, 5)))], (128, 78, 58))
    # the big theatre: its long face, the grey fold beside it, the second shell behind
    l, f1, f2, fr, h = (178, 426.3, 5), (165.5, 427.5, 5), (140, 455, 5), (136, 471.7, 5), (158.4, 499.5, 5); a, b, c, d, e, g = (175.5, 440.2, 22), (197, 457.7, 22), (160.1, 463.8, 22), (171, 472, 22), (178, 491, 22), (163.5, 486.5, 22); k0, k1, k2 = (231, 455, 2.8), (216, 492, 2.8), (197, 513, 2.8)
    add([f(l, a, f1), f(f1, a, c, f2), f(f2, c, fr), f(a, b, d, c), f(d, b, e, g), f(g, e, h), f(l, k0, b, a), f(k0, k1, e, b), f(k1, k2, e), f(k2, h, e)], W_); n, m = (168.2, 478.0, 21), (155.2, 482.0, 7); add([f(n, g, h, m)], W_); add([f(c, d, n, m, fr), f(m, h, fr), f(d, g, n)], (92, 98, 102))


def main(base, out, tones):
    b = np.fromfile(base + "/buildings.bin", "<f4"); C = np.fromfile(base + "/buildings_col.bin", "u1").reshape(-1, 6).copy(); F, H = [], []; i = 0
    while i + 1 < len(b): n = int(b[i]); H.append(float(b[i + 1])); F.append(b[i + 2:i + 2 + 2 * n].reshape(-1, 2).astype(float)); i += 2 + 2 * n
    tone = {int(k): v for k, v in json.load(open(tones)).items()}
    # what the photo shows of each: its lit wall, or its dark glass; a green or grass-lit tone is a tree in front of it
    ok = {}
    for k, v in tone.items():
        r, g, bl, spread, px, med = v
        if g > r + 4 and g > bl + 12: continue
        dark = med < 104 and H[k] > 30; c = np.array([r, g, bl]) * (FAC if not dark else FAC * .62); ok[k] = (np.clip(c, 38, 190), dark)
    pool = sorted((H[k], k) for k in ok); ph = np.array([q[0] for q in pool]); rng = np.random.default_rng(5); W = np.zeros((len(F), 3)); D = np.zeros(len(F), bool)
    for k in range(len(F)):
        m = F[k].mean(0); j = rng.integers(0, 12)
        if k in ok: W[k], D[k] = ok[k]
        elif m[1] > 380 or H[k] > 14:          # the city: a tone of a building of its height
            q = np.clip(np.searchsorted(ph, H[k]) + j - 6, 0, len(pool) - 1); W[k] = ok[pool[q][1]][0]; D[k] = ok[pool[q][1]][1]
        else: W[k] = C[k, :3] * .74            # the houses of North Adelaide and the park's own buildings keep the map's tone
    roofs = {int(k): v for k, v in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "roof_tones.json"))).items()}; mid = np.median(np.array(list(roofs.values()), float), 0)
    R_ = np.array([roofs.get(k, C[k, 3:] * .5 + mid * .5) for k in range(len(F))], float); R_ = SRGB(LIN(np.minimum(R_, 232.)) / FILM)          # the paint, sRGB, that films as the roof does from above
    Y_ = lambda c: LIN(c) @ np.array([.2126, .7152, .0722])
    for k in range(len(F)):
        if k not in ok: W[k] = SRGB(LIN(W[k]) * np.clip(.72 * Y_(R_[k]) / max(Y_(W[k]), 1e-4), .35, 1.))          # a wall no photo measured: a step under its roof
    C[:, :3] = np.clip(LIN(W) / TINT * 255, 2, 255).round(); C[:, 3:] = np.clip(LIN(R_) / TINT * 255, 2, 255).round()
    for k, h in HEIGHTS.items(): H[k] = h
    K = Kit(base + "/landmarks.glb"); K.paint("town_paint", (255, 255, 255), .9); keep = []; UP = np.array([0, 1., 0]); N = 0; y0 = -.03
    for k, (f, h) in enumerate(zip(F, H)):
        d = np.hypot(*f.mean(0))
        if k in GONE: continue
        if not (FAR <= d < END and h >= TALL): keep.append(k); continue
        N += 1; n = len(f); ar = sum(f[i - 1][0] * f[i][1] - f[i][0] * f[i - 1][1] for i in range(n)); nf = max(2, round(h / FLOOR)); fh = h / nf; wall, dark = W[k], D[k]
        glass = np.array([44, 52, 60.]) if not dark else np.clip(wall * .62, 26, 70); hi = np.ptp(wall) > 26 or dark; band = .26 if dark else (1.35 if hi else 1.5)
        G_, S_ = [], []
        for i in range(n):
            a, c = f[i], f[(i + 1) % n]; e = np.linalg.norm(c - a)
            if e < .4: continue
            t = np.array([c[0] - a[0], 0, c[1] - a[1]]) / e; o = np.array([t[2], 0, -t[0]]) * (1 if ar > 0 else -1); A = np.array([a[0], y0, a[1]]); B = np.array([c[0], y0, c[1]]); s = lambda x, y, z=0.: A + t * x + UP * y + o * z
            q = lambda x0, x1, ya, yb, z=0.: quad(s(x0, ya, z), s(x1, ya, z), s(x1, yb, z), s(x0, yb, z))
            if e < 2.4: S_.append(q(0, e, 0, h)); continue
            G_.append(q(0, e, 0, h, -.4)); S_ += [q(0, e, j * fh, j * fh + band) for j in range(nf)] + [q(0, e, h - .9, h)]
            m = max(1, round(e / (4.8 if hi else 14.))); w = .22 if dark else .55
            for x in np.linspace(0, e, m + 1): x0, x1 = max(0, x - w), min(e, x + w); S_ += [q(x0, x1, 0, h, .03), quad(s(x0, 0), s(x0, h), s(x0, h, -.4), s(x0, 0, -.4)), quad(s(x1, 0), s(x1, h), s(x1, h, -.4), s(x1, 0, -.4))]
        K.add("town_paint", np.concatenate(G_ or [np.zeros((0, 3, 3))]), node="town", col=glass) if G_ else None; K.add("town_paint", np.concatenate(S_), node="town", col=wall if not dark else np.clip(wall * 1.25, 0, 255))
        T = ears(f); P = np.c_[f[:, 0], np.full(n, y0 + h - .5), f[:, 1]]; K.add("town_paint", P[T], node="town", col=R_[k])
    ward(K); tennis(K, F); festival(K); leaves(K, os.path.join(out, 'near_trees.json'))
    for m, c in (("tennis_roof", (.41, .425, .455)), ("bridge_white", (.40, .42, .435))):          # linear: at .85 and .89 they burnt out in the sun; the photo's dome films (225, 225, 226)
        next(x for x in K.j["materials"] if x["name"] == m)["pbrMetallicRoughness"]["baseColorFactor"][:3] = c
    # the cloth's ribs across the tennis dome, eight as in sweetlime_2024; its shape is landmarks.py's TENNIS, a rounded square
    cx, cy, a_, b_, edge, crown = -138., -103., 20., 20.5, 9., 1.2; cr, sr = np.cos(np.radians(-2.5)), np.sin(np.radians(-2.5))
    for q in (np.arange(8) - 3.5) / 4.35:
        w = np.linspace(-1, 1, 19) * (1 - q ** 4) ** .25 * .995; x, y = a_ * w, b_ * q + 0 * w; h = edge + crown * (1 - np.sqrt(q ** 4 + w ** 4)) + .07
        K.add("tennis_roof", pipe(np.stack([cx + x * cr - y * sr, h, -(cy + x * sr + y * cr)], 1), .13, 4), node="tennis_ribs")
    K.save(out + "/landmarks.glb"); print("tall blocks", N, "left on the map", len(keep), "measured tones", len(ok), "dark", int(D.sum()))
    np.concatenate([np.r_[[len(F[k]), H[k]], F[k].ravel()] for k in keep]).astype("<f4").tofile(out + "/buildings.bin"); C[keep].tofile(out + "/buildings_col.bin")


if __name__ == "__main__": main(*sys.argv[1:4])
