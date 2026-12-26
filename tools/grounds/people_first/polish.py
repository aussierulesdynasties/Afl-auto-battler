"""People First Stadium (Carrara): the polish of 26 Dec 2026, from the finished base files to the finished files, no Blender.

    <np venv python> polish.py BASE_DIR OUT_DIR        BASE_DIR holds people_first_part1.glb / _part2.glb as they were before

The bowl, the west stand, the roof, the outside steel, the north end and the west podium are built again from the numbers measured on the
photos (cameras of photos 00, 13, 14, 16, 18, 67 and the current aerial solved together; polish_geo.json holds the fence line, the 38 roof ribs
and how far the stands really lie from the fence line).
The base's grass apron is out: the game's own turf runs to the crowd fence. Kept from the base: the sheds round the ground, the light towers (moved to where the photos put them) and the south sign.
Places are az (degrees, anticlockwise from east), d (metres out from the fence line) and y (metres up): P(az, d, y). The stands are written in
an even frame (band at 6.5, back wall at 28); P moves each place to where the aerial and the photos have it. Inside `with plain():` it does not."""
import sys, os, io, json, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE), 'D:/Temp/claude/wt_two/tools/grounds']
from glbkit import Kit, quad, box, beam, tube, pipe
from PIL import Image, ImageDraw, ImageFont
from polish_trees import trees, T as LAND

BASE, OUT = sys.argv[1], sys.argv[2]
G = json.load(open(os.path.join(HERE, 'polish_geo.json'))); RG = np.array(G['RG']); RB = np.array(G['ribs'])
TW_OLD = [list(t) for t in G['towers']]; G['towers'] = G['towers2']      # the towers' feet: photos and current aerial together
NODE = 'PeopleFirstStadium'

# ------------------------------------------------------------------------------------------------ places
def rg(a):
    f = (np.asarray(a, float) % 360) * 4; i = f.astype(int) % 1440; t = f - np.floor(f); return RG[i] * (1 - t) + RG[(i + 1) % 1440] * t
ST = {k: np.array(v) for k, v in G['stand'].items()}; WE = G['west']; PLAIN = [0]
class plain:
    def __enter__(self): PLAIN[0] += 1
    def __exit__(self, *a): PLAIN[0] -= 1
class slid(plain):      # the bowl's west end draws back from the field, up to 5.4 m at its last bay (photos 16, 67, 00): inside this the stand slides out along its aisles
    def __enter__(self): SLID[0] += 1
    def __exit__(self, *a): SLID[0] -= 1
SLID = [0]; SQ = [0]
from scipy.interpolate import PchipInterpolator as _PI
_cb = _PI([205.4, 206.3, 212.7, 219.0, 225.3, 231.6, 238., 244.5, 251.], [5.35, 5.2, 4.2, 3.4, 2.6, 1.8, 1.1, .45, 0.]); CB = lambda a: np.where(np.asarray(a, float) < 251, _cb(np.clip(a, 205.4, 251.)), 0.)
def _wt(a):       # how much of the bowl's and of the west stand's shift holds at an azimuth
    b = np.mod(a, 360.); b = np.where(b < 60, b + 360, b); wb = np.interp(b, [201.4, 202.3, 398, 400], [0, 1, 1, 0]); return b, wb, np.interp(b, [121, 127, 201.4, 202.3], [0, 1, 1, 0])
def DW(a, d):     # the even frame's d -> metres out from the fence line
    a, d = np.broadcast_arrays(np.asarray(a, float), np.asarray(d, float)); b, wb, ww = _wt(a); F, B = np.interp(b, ST['az'], ST['front']), np.interp(b, ST['az'], ST['back'])
    D = np.where(d <= 1.4, d, np.where(d <= 6.5, 1.4 + (d - 1.4) * (F - 1.4) / 5.1, np.where(d <= 28.05, F + (d - 6.5) * (B - F) / 21.55, B + d - 28.05))); t = (b - 163.) / 35
    return d + wb * (D - d) + ww * np.interp(d, [6.5, 7.9], [0, 1]) * (WE[0] + WE[1] * t + WE[5] * (d - 12))
def warp(a, d, y):
    b, wb, ww = _wt(a); t = (b - 163.) / 35; k = np.clip((d - 5.) / 28., 0, 1.15); da = wb * (np.interp(b, ST['aS'], ST['dS']) * (1 - k) + np.interp(b, ST['aV'], ST['dV']) * k) + ww * np.interp(d, [6.5, 7.9], [0, 1]) * (WE[2] + WE[3] * t) / 90 * 57.3
    D = DW(a, d)
    if SLID[0]: c = CB(b); sl = c - np.clip(c / 1.1, 0, 1) * ((np.interp(b, ST['az'], ST['back']) - np.interp(b, ST['az'], ST['front'])) / 21.55 - 1) * (d - 6.5); D = D + sl; da = da + sl * np.interp(b, [205, 226, 245], [-.135, -.063, -.01])
    lift = np.interp(CB(b), [2.6, 5.35], [0, .35]) * (1 - .7 * np.clip((d - 6.5) / 22, 0, 1)) * np.interp(y, [2.03, 5.], [0, 1]) if SLID[0] else 0.
    return a + da, D, y + lift + wb * np.interp(y, [2.03, 5.36, 15.55, 18.3], [0, .23, .85, .87]) + ww * y * WE[4] * np.interp(y, [2.2, 4.], [0, 1])
def P(a, d, y):
    a, d, y = np.broadcast_arrays(np.asarray(a, float), np.asarray(d, float), np.asarray(y, float))
    if not PLAIN[0]: a, d, y = warp(a, d, y)
    if SQ[0]: a, d = square(a, d)
    r = rg(a) + d; t = np.radians(a); return np.stack([r * np.cos(t), y, -r * np.sin(t)], -1)
def R(a, d): p = P(a, d, 0.); return np.hypot(p[..., 0], p[..., 2])
def out_dir(a, d=8.):      # unit vector away from the field, square to the fence line, in plan
    f = d if callable(d) else (lambda x: d); t = P(a + .2, f(a + .2), 0) - P(a - .2, f(a - .2), 0); t /= np.linalg.norm(t, axis=-1, keepdims=True); n = np.stack([-t[..., 2], 0 * t[..., 0], t[..., 0]], -1); s = np.sign((n * P(a, f(a), 0)).sum(-1, keepdims=True)); return n * s
def step(a, d, m): return np.degrees(m / R(a, d))     # metres along the row -> degrees
def A(a0, a1, st=1.0, *extra):
    n = max(1, int(math.ceil((a1 - a0) / st))); v = np.r_[np.linspace(a0, a1, n + 1), [x for e in extra for x in np.ravel(e) if a0 < x < a1]]; return np.unique(np.round(v, 5))
lerp = lambda a, b, t: a + (b - a) * t
S = {i: RB[i, :3] for i in range(39)}; VL = {i: RB[i, 3:6] for i in range(39)}; HB = {i: RB[i, 6:9] for i in range(39)}
for i in range(39):
    if i > 10:           # the hubs: on the ribs' own lines, 4 to 6 m inside the roof's outer edge (photo 18 for ribs 15 to 22, photo 13 for 33 to 38)
        d_ = float(np.interp(i, [11, 14, 18, 22, 33, 34, 35, 36, 37, 38], [28.0, 30.2, 30.6, 29.0, 30.3, 31.2, 31.7, 32.8, 31.0, 28.5])); HB[i] = np.array([lerp(S[i][0], VL[i][0], (d_ - S[i][1]) / (VL[i][1] - S[i][1])) - .1, d_, np.interp(i, [11, 14, 18, 33, 38], [19.2, 18.95, 18.8, 18.6, 18.45])])
with plain(): _o = {i: (P(*S[i]), P(*VL[i]), P(*HB[i])) for i in S}
Sp = {i: np.array(G['ribS'][i]) for i in S}; Vp = {i: np.array(G['ribV'][i]) for i in S}; Hp = {}
for i, (s_, v_, h_) in _o.items():      # each hub keeps its place along and beside its rib
    e_ = (v_ - s_) * [1, 0, 1]; l_ = np.linalg.norm(e_); e_ /= l_; f_, g_ = (h_ - s_) @ e_ / l_, (h_ - s_) @ np.cross([0, 1, 0], e_); E_ = (Vp[i] - Sp[i]) * [1, 0, 1]; L_ = np.linalg.norm(E_); E_ /= L_; Hp[i] = Sp[i] * [1, 0, 1] + E_ * L_ * f_ + np.cross([0, 1, 0], E_) * g_ + [0, h_[1] + (.5 if i > 10 else .18), 0]
for i in range(11, 39):      # the hubs of ribs 11 to 38 stand a metre or so outside the back wall, on the ribs' own lines (photos 13 and 18, both solved)
    _w = P(lerp(S[i][0], VL[i][0], (28.05 - S[i][1]) / (VL[i][1] - S[i][1])), 28.05, 16.); _e = (Vp[i] - Sp[i]) * [1, 0, 1]; _e /= np.linalg.norm(_e)
    Hp[i] = Sp[i] * [1, 0, 1] + _e * (float((_w - Sp[i]) @ _e) + np.interp(i, [23, 33], [1.0, 1.6])) + [0, float(np.interp(i, [11, 20, 23, 33, 38], [20.1, 20.1, 19.85, 19.6, 19.65])), 0]
ribaz = lambda i, d: lerp(S[i][0], VL[i][0], (d - S[i][1]) / (VL[i][1] - S[i][1]))

# ------------------------------------------------------------------------------------------------ paints
PAL = dict(goldu=(136, 92, 32), corrs=(98, 97, 94), groof=(80, 93, 108), gold=(226, 158, 36), goldd=(178, 114, 32), conc=(178, 176, 170), concd=(118, 118, 116), tread=(150, 152, 154), riser=(128, 130, 132), nosing=(184, 154, 114), cheq=(204, 206, 206), white=(236, 236, 232),
    red=(178, 30, 34), redd=(112, 22, 26), blue=(38, 88, 166), taupe=(146, 136, 122), wsky=(74, 150, 206), navy=(28, 32, 70), black=(24, 24, 27), dark=(56, 59, 66), grey=(104, 101, 96), steel=(172, 176, 180), steeld=(92, 95, 98), bred=(198, 44, 54), bblue=(40, 48, 192),
    teal=(118, 214, 196), clubr=(164, 153, 140), bank=(104, 118, 66), slat=(120, 98, 76), cream=(226, 216, 186), lilac=(198, 206, 236), orange=(226, 92, 58), green=(24, 78, 52), sky=(58, 134, 196), pink=(226, 120, 170), roofp=(174, 171, 168), corr=(206, 202, 196), corrd=(176, 173, 168), asph=(99, 99, 96), ddeck=(78, 82, 92), finb=(38, 88, 146), finy=(243, 178, 92), finw=(226, 229, 232), finr=(206, 44, 40), gtop=(54, 60, 74), pave=(168, 168, 168),
    fred=(214, 42, 38), forg=(236, 92, 44), fyel=(242, 178, 66), fblu=(44, 112, 172), fpal=(200, 206, 210), fdrk=(112, 22, 32), fgry=(92, 112, 112), amber=(206, 150, 40), wood=(150, 118, 92), grass=(112, 134, 74), pole=(214, 216, 214), lawn=(140, 138, 86), kerb=(196, 190, 176), steelt=(204, 208, 210), panel=(224, 227, 228), mgreen=(38, 74, 58), ink=(38, 41, 48), fback=(196, 192, 188), ltree=(70, 84, 46), nblue=(66, 76, 116), slate=(82, 80, 88), nblue2=(36, 58, 132))
PAL['under'] = (42, 42, 39); PN = list(PAL); PS = 9      # PS x PS colours fit: more would show another's
def pal_png():
    im = Image.new('RGB', (PS * 16, PS * 16))
    for i, n in enumerate(PN): im.paste(PAL[n], (i % PS * 16, i // PS * 16, i % PS * 16 + 16, i // PS * 16 + 16))
    b = io.BytesIO(); im.save(b, 'PNG'); return b.getvalue()
UVC = {n: ((i % PS + .5) / PS, (i // PS + .5) / PS) for i, n in enumerate(PN)}
OBJ = {}        # paint -> [(V, N or None, UV)]
def put(mat, V, uv=None, N=None):
    V = np.asarray(V, float).reshape(-1, 3, 3); OBJ.setdefault(mat, []).append((V, None if N is None else np.asarray(N, float).reshape(-1, 3, 3), np.zeros((len(V), 3, 2)) if uv is None else np.asarray(uv, float).reshape(-1, 3, 2)))
def pc(col, *T):   # flat paint from the palette
    for V in T:
        V = np.asarray(V, float).reshape(-1, 3, 3); put('pf_paint', V, np.broadcast_to(UVC[col], (len(V), 3, 2)))
def grid(Q):       # (n, m, 3) points -> triangles (n-1, m-1, 2, 3, 3)
    a, b, c, d = Q[:-1, :-1], Q[1:, :-1], Q[1:, 1:], Q[:-1, 1:]; return np.stack([np.stack([a, b, c], 2), np.stack([a, c, d], 2)], 2)
def sweep(az, prof):   # prof: list of (d, y), numbers or one a place in az -> grid along az
    return grid(np.stack([P(az, np.broadcast_to(d, az.shape), np.broadcast_to(y, az.shape)) for d, y in prof], 1))
def sw(col, az, prof, cols=None):
    g = sweep(az, prof)
    if cols is None: pc(col, g.reshape(-1, 3, 3))
    else:
        for j, c in enumerate(cols):
            if c: pc(c, g[:, j].reshape(-1, 3, 3))
def ears(p):          # a simple polygon (n, 2), any winding -> index triples
    p = np.asarray(p, float); I = list(range(len(p))); ar = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]); sg = np.sign(sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p)))); T = []
    while len(I) > 3:
        for k in range(len(I)):
            a, b, c = I[k - 1], I[k], I[(k + 1) % len(I)]
            if ar(p[a], p[b], p[c]) * sg <= 1e-9: 
                if abs(ar(p[a], p[b], p[c])) <= 1e-9: I.pop(k); break
                continue
            if any(min(ar(p[a], p[b], p[j]) * sg, ar(p[b], p[c], p[j]) * sg, ar(p[c], p[a], p[j]) * sg) > 1e-9 for j in I if j not in (a, b, c)): continue
            T.append((a, b, c)); I.pop(k); break
        else: break
    return T + ([tuple(I)] if len(I) == 3 else [])
def poly(col, pts):    # flat fan
    p = np.asarray(pts, float); pc(col, np.stack([np.stack([p[0], p[i], p[i + 1]]) for i in range(1, len(p) - 1)]))
def endwall(col, az, dy, thick=.2):   # a wall standing across the rows at az: outline (d, y), both faces and the edge
    hw = step(az, 12, thick / 2); dy = np.array(dy, float); T = [dy[list(t)] for t in ears(dy)]
    for s in (-hw, hw): pc(col, np.stack([P(az + s, t[:, 0], t[:, 1]) for t in T]))
    q = np.array(dy); q = np.vstack([q, q[:1]]); pc(col, grid(np.stack([P(az - hw, q[:, 0], q[:, 1]), P(az + hw, q[:, 0], q[:, 1])], 1)).reshape(-1, 3, 3))
def prism(col, xn, y0, y1, top=None):  # plan (x, north)
    p = np.array(xn, float); q = np.vstack([p, p[:1]]); f = lambda y: np.stack([q[:, 0], np.full(len(q), y), -q[:, 1]], 1)
    if col: pc(col, grid(np.stack([f(y0), f(y1)], 1)).reshape(-1, 3, 3))
    T = [p[list(t)] for t in ears(p)] if top else []
    if top: pc(top, np.stack([np.stack([t[:, 0], np.full(3, y1), -t[:, 1]], 1) for t in T]))
gt = lambda a, b, r=.1, n=6, col='gold': pc(col, tube(a, b, r, None, n))
gb = lambda a, b, w, h=None, col='gold': pc(col, beam(a, b, w, h))

# ------------------------------------------------------------------------------------------------ seats
SEAT = {}; PITCH = .52; HOLD = []
def seat_row(a0, a1, d, y, gaps, colf):      # one row: seats between the gaps [(az, half width m)], colf(az array) -> colour names
    dg = lambda a: float(d(np.asarray(a, float))) if callable(d) else d
    g = sorted([(a - step(a, dg(a), w), a + step(a, dg(a), w)) for a, w in gaps if a0 - 3 < a < a1 + 3]); x = a0; blocks = []
    for l, h in g:
        if l > x: blocks.append((x, min(l, a1)))
        x = max(x, h)
    if x < a1: blocks.append((x, a1))
    for l, h in blocks:
        fd = d if callable(d) else (lambda s: d + 0 * s); fy = y if callable(y) else (lambda s: y + 0 * s); r_ = float(R((l + h) / 2, float(fd((l + h) / 2)))); L = math.radians(h - l) * r_; n = int((L - .04) / PITCH)
        if n < 2: continue
        s = np.degrees(((np.arange(n) - (n - 1) / 2) * PITCH) / r_) + (l + h) / 2
        o = P(s, fd(s), fy(s)); z = out_dir(s, fd); u = np.tile([0., 1., 0.], (n, 1)); xx = np.cross(u, z); M = np.concatenate([np.stack([xx[:, k], u[:, k], z[:, k], o[:, k]], 1) for k in range(3)], 1)
        c = np.asarray(colf(s)); 
        for k in np.unique(c): SEAT.setdefault(str(k), []).append(M[c == k])
RNG = np.random.RandomState(20)
SEATMIX = G['seatmix']      # the upper tier's rows, front to back, seat by seat from az 205 up: r red, g pale grey, s slate, read off photos 13 and 14 (az 299 to 396; the bays no photo sees take a read bay's pattern)
def mix(row):
    at = [0]; line = SEATMIX[row]
    def f(az): i = (at[0] + np.arange(len(az))) % len(line); at[0] += len(az); return np.array([{'r': 'pf_red', 'g': 'pf_grey', 's': 'pf_slate'}[line[k]] for k in i])
    return f
allred = lambda az: np.full(len(az), 'pf_red')

# ------------------------------------------------------------------------------------------------ the edge of the field and the lower tier (rows, aisles and openings counted on the current aerial, heights from photos 13, 14, 00)
LP, L0Y, FL = .835, .38, 2.03      # row pitch; the front tread; the concourse floor
OPEN = [(41.0, 45.3), (97.9, 102.9), (276.8, 281.0)]                                   # open roads through the lower rows, at the ground
RACE = [(152.5, 154.2), (181.9, 184.2), (194.1, 196.8)]                                # the players' races in the west, under the walk behind the rows (photos 00, 16)
DUG = [(155.0, 167.0), (185.4, 193.8)]                                                 # the two teams' benches, let into the first five rows (photos 00, 16)
SECT = [(45.3, 97.9, 10), (102.9, 128.3, 10), (128.3, 203.6, 9), (203.6, 276.8, 8), (281.0, 291.14, 8), (291.14, 397.2, 9)]      # from, to, steps
SHORT = [(291.6, 297.87, [292.7, 295.05, 297.4]), (326.34, 335.58, [331.1, 333.17, 335.05]), (335.58, 345.3, [338.1, 340.13, 342.19, 344.26]), (345.3, 354.89, [347.2, 349.2, 351.28]), (383.7, 390.2, [384.77, 386.73, 388.69]), (390.2, 397.2, [391.42, 393.31, 395.24])]      # the bays with seven rows of seats: on their last two steps only the raised pairs stand, where photos 13 and 14 show them (the photos also have a chair by itself at 329.3 and at 353.2: left out, the seat rule has no chair alone); every other bay from 291.6 to 383.7 has nine rows and none
AIS = [49.9, 56.3, 62.6, 68.9, 75.3, 81.6, 88.1, 94.3, 107.0, 113.45, 120.2, 128.95, 136.9, 145.5, 158.1, 165.3, 171.5, 178.2, 188.6, 198.5, 204.4, 210.7, 217.0, 223.3, 229.4, 235.75, 241.8, 248.0, 254.1, 260.3, 266.5, 272.7, 285.2, 291.6, 297.87, 304.56, 311.16, 318.2, 326.34, 335.58, 345.3, 354.89, 363.0, 370.1, 377.0, 383.7, 390.2]
GREY = [(226.2, 232.3), (269.6, 275.3)]                                                # the two sections of grey seats
FXT = np.array(G['fence']); FX = lambda a: (lambda f: FXT[f.astype(int) % 1440] * (1 - f + np.floor(f)) + FXT[(f.astype(int) + 1) % 1440] * (f - np.floor(f)))((np.asarray(a, float) % 360) * 4)      # the crowd fence, metres out from the even line: traced on the current aerial (kerb and dark line), under the west roof from photos 00, 14 and 16; data/ground_boundaries.json holds the same line
KF = lambda a: np.where((np.asarray(a) > 383.2) & (np.asarray(a) < 397.3), np.maximum(FX(a) + .45, 1.5), FX(a) + .45)      # the front row's kerb: the first seats stand 0.9 m behind the fence (aerial); beside the north-east road the rows start further back, behind a wide pale floor
_ta = np.radians(3.); _fr = lambda a: rg(a) + FX(a); _tq = np.arange(1440) / 4.; _tv = (_fr(_tq + 3.) * np.cos(_ta) - _fr(_tq - 3.) * np.cos(_ta)) / ((_fr(_tq + 3.) + _fr(_tq - 3.)) * np.sin(_ta)); _tv = np.convolve(np.r_[_tv[-8:], _tv, _tv[:8]], np.ones(17) / 17, 'valid'); SQT = _tv / np.hypot(1, _tv)
def square(a, d):      # a place counted at the fence foot's bearing, d out -> its true bearing and distance: straight back, square to the rows, as far as the last one
    a, d = np.broadcast_arrays(np.asarray(a, float), np.asarray(d, float)); g = d - FX(a); m = np.interp(np.mod(a, 360.), np.arange(1441) / 4., np.r_[SQT, SQT[0]]) * np.clip(g, 0, 9.5) * np.interp(g, [9.5, 14.], [1., 0.])
    b = a - np.degrees(m / (rg(a) + d)); return b, d + np.where(g > .44, (KF(b) - KF(a)) * np.interp(g, [9.5, 14.], [1., 0.]), np.where(g > 0, FX(b) - FX(a), 0.))

class squared(plain):      # inside this the lower tier's places are counted at the fence foot
    def __init__(self, on=1): self.on = on
    def __enter__(self): self.was = SQ[0]; SQ[0] = self.on; PLAIN[0] += 1
    def __exit__(self, *a): SQ[0] = self.was; PLAIN[0] -= 1
HF = lambda a: np.interp(np.where(np.asarray(a, float) < 30, np.asarray(a, float) + 360, a), [45.3, 97.9, 98, 121, 127.8, 195.5, 203.3, 400], [2.05, 2.05, 2.41, 2.41, 2.18, 2.18, FL, FL])      # the floor behind the last row
def spans(a0, a1, cuts=OPEN):
    o = []; x = a0
    for l, h in sorted((l + k, h + k) for l, h in cuts for k in (-360, 0, 360)):
        if h <= a0 or l >= a1: continue
        if l > x: o.append((x, l))
        x = h
    if x < a1: o.append((x, a1))
    return o
LOW = (203.6, 276.8, .08)      # that section: from, to, its front tread
def tread(l, n):      # a section's front tread, and how many risers from it to the floor behind
    return (LOW[2], n) if abs(l - LOW[0]) < 1e-6 else (L0Y, n - 1)
def nrow(a): a = a if a > 30 else a + 360; return next((n for l, h, n in SECT if l - 1e-6 <= a <= h + 1e-6), 7)
BK = lambda c, n: (lambda a: np.maximum(c, KF(a) + LP * n + .06))      # the floor behind the rows: to c, or just past the last row
RB_ = lambda a: float(KF(a)) + LP * nrow(a)       # the back edge of the last row

# the upper aisles run up to the hub posts, a little to one side of the ribs' lines; each doorway stands beside its aisle (photos 13 and 14 agree within half a metre)
HOFF = dict(zip(range(11, 39), [-1.44, -1.466, -1.487, -1.503, -1.516, -1.526, -1.53, -1.527, -1.525, -1.525, -1.524, -1.512, -1.49, -1.47, -1.453, -1.428, -1.391, -1.357, -1.377, -1.401, -1.917, -2.449, -2.446, -2.441, -1.989, -1.539, -0.344, 0.284]))      # the aisle beside each rib's line at the front row, m
HSL = lambda i: float(np.interp(i, [30, 32, 33, 34, 35, 36, 37], [1.3, 1.43, 1.41, 1.2, .95, .7, .5]))      # and how much nearer the line it is at the top row
for i, x in {11: 1.2, 12: 1.2, 13: 1.2, 14: 1.2, 15: 1.2, 16: .9, 17: .4}.items(): HOFF[i] -= x      # photos 16 and 67
UAIS = lambda i, d: ribaz(i, d) + step(ribaz(i, d), d, (HOFF[i] + HSL(i) * (np.asarray(d, float) - 8.) / 19.3))
VOM = {i: float(UAIS(i, 9.5) + step(UAIS(i, 9.5), 9.5, 1.65)) for i in range(11, 39)}
CON0, CON1 = 197.9, 397.2
CONE = lambda a: 31. + np.interp(a, [197.9, 199., 200.6, 202., 203., 204., 204.9], [-2.6, -2.9, -3.8, -2.5, -1.7, -1.4, 0.])      # the concourse floor's outer edge, 3 m past the back wall; at the west end it stops along the fins and at the steps (air photo)
CE = lambda a: DW(a, CONE(a))      # the same, metres out from the fence line itself
FOOT = lambda i: 29.
STAIRG = [(201.0, 204.45), (226.2, 231.4), (247.5, 251.0)]       # where the steps and the ramps come up (aerial)
_s = lambda a, d: float(square(a, d)[0]); SR0 = lambda d: np.interp(d, [1.2, 8, 9.6, 11, 33], [276.8, _s(276.8, 8.), _s(276.8, 9.6), 278.3, 279.4]); SR1 = lambda d: np.interp(d, [1.2, 8, 9.6, 33], [281.0, _s(281., 8.), _s(281., 9.6), 282.6])      # the south road runs out between two of the roof's columns (aerial), a little narrower behind the rows
greyred = lambda s: np.where(sum(((s % 360 > l) & (s % 360 < h)).astype(int) for l, h in GREY) > 0, 'pf_grey', 'pf_red')

GATE = 210.7      # the gate in the crowd fence that photos 13 and 14 look down on, at the foot of this aisle

def lower():
    with squared(): lower_()
def lower_():
    CUT = OPEN + RACE + DUG
    # LED boards a metre inside the crowd fence, where the ball stops, just behind the ring of club signs the game draws: red and blue in turn, black behind, black padded top (photos 13, 14: AFLW finals, Nov 2026)
    for l, h in spans(30, 390, RACE + DUG):
        n = max(1, int(round(math.radians(h - l) * 80 / 8.5))); e = np.linspace(l, h, n + 1)
        for k in range(n):
            az = A(e[k], e[k + 1], .8); f_ = FX(az); g = sweep(az, [(f_ - .94, .06), (f_ - .84, .88)]); put('pf_led', g.reshape(-1, 3, 3), np.broadcast_to(UVC['bred' if k % 2 else 'bblue'], (g.size // 9, 3, 2)))
        az = A(l, h, .8); f_ = FX(az); sw(None, az, [(f_ - .84, .88), (f_ - .82, 1.06), (f_ - .6, 1.06), (f_ - .6, .03)], ['black'] * 3)
    # the crowd fence behind the boards: concrete upstand, galvanised pipe posts and rails, grey chain-link, its rail 0.02 m under the boards' top; a gate at the foot of the aisle where the photos show one (13 and 14 at full size); the same mesh across the races
    def mesh(l, h, y0, y1, posts):
        az = A(l, h, 1.2); [pc('steel', pipe(P(az, FX(az), y), .026, 6)) for y in (y0, y1)]; pc('steel', *[pipe(np.stack([P(a, FX(a), y0 - .1), P(a, FX(a), y1)]), .028, 6) for a in posts])
        wire(l, h, y0, y1)
    def wire(l, h, y0, y1):
        az = A(l, h, 1.2); g = sweep(az, [(FX(az), y0), (FX(az), y1)]); s = np.radians(az - l) * 82 / .6; U = np.stack([np.stack([s, 0 * s], 1), np.stack([s, 0 * s + (y1 - y0) / .6], 1)], 1); a, b, c, d = U[:-1, :-1], U[1:, :-1], U[1:, 1:], U[:-1, 1:]
        put('pf_mesh', g.reshape(-1, 3, 3), np.stack([np.stack([a, b, c], 2), np.stack([a, c, d], 2)], 2).reshape(-1, 3, 2))
    TOP = 1.06 - .02 - .026; g_ = GATE + step(GATE, 0, 1.) * np.array([-.65, .65]); gi = GATE + step(GATE, 0, 1.) * np.array([-.58, .58])
    KB = lambda l, h: .20 if LOW[0] - .01 < (l + h) / 2 < LOW[1] + .01 else .40; brk = lambda S_: [p_ for l, h in S_ for p_ in (((l, LOW[0]), (LOW[0], h)) if l < LOW[0] - .01 and h > LOW[0] + .01 else ((l, h),))]
    for l, h in brk(spans(30, 390, CUT)): az = A(l, h, 1.2); f_ = FX(az); kb = KB(l, h); sw(None, az, [(f_ - .12, .03), (f_ - .12, kb - .04), (f_ - .06, kb), (f_ + .10, kb)] + [(f_ + .10, LOW[2] - .01)] * (kb < .3), ['conc'] * 3 + ['concd'] * (kb < .3))
    for l, h, e_ in [(l, h, -.11) for l, h in spans(30, 390, CUT)] + [(l, h, .03) for l, h in OPEN]: az = A(l, h, 1.2); f_ = FX(az); sw('under', az, [(f_ - .61, .13), (f_ + e_, .13), (f_ + e_, .02)])      # the game's turf lies at .10
    pc('steel', *[pipe(np.stack([P(a, FX(a), .17), P(a, FX(a), 1.06)]), .03, 8) for a in g_], *[pipe(np.stack([P(a, FX(a), y) for y in (1.03, 1.05, 1.06)]), np.array([.035, .035, .002]), 8) for a in g_])      # the gate's own two posts, a cap on each
    bend = [(step(GATE, 0, .08) * (1 - math.cos(t)), TOP - .12 + .08 * math.sin(t)) for t in np.radians([0, 30, 60, 90])]; q_ = [(gi[0], .24)] + [(gi[0] + x, y) for x, y in bend] + [(gi[1] - x, y) for x, y in bend[::-1]] + [(gi[1], .24), (gi[0], .24)]; pc('steel', *[pipe(np.stack([P(a, FX(a), x), P(b, FX(b), y)]), .021, 6) for (a, x), (b, y) in zip(q_, q_[1:])]); wire(*gi, .24, TOP - .04)
    az = np.linspace(*gi, 3); pc('amber', grid(np.stack([P(az, FX(az) + .102, .10), P(az, FX(az) + .102, .204), P(az, FX(az) + .03, .204)], 1)).reshape(-1, 3, 3))
    for l, h in brk(spans(30, 390, CUT + [tuple(g_)])):
        mesh(l, h, KB(l, h) + .07, TOP, np.linspace(l, h, int(math.radians(h - l) * 81 / 2.4) + 1))
    for l, h in OPEN + RACE: mesh(l, h, .17, TOP, np.linspace(l, h, max(3, int(round(math.radians(h - l) * 81 / 1.6)) + 1)))
    # the rows
    def rows(l, h, n, i0=0, back=None, cols_=('tread', 'riser'), ais=AIS, colf=greyred, ends=True):
        L0, nr = tread(l, n)
        az = A(l, h, 1.1, [120.99, 121., 127.8, 304.34, 304.36]); K = KF(az); r = (HF(az) - L0) / nr; prof = [(FX(az) + .10 if i0 == 0 else K + LP * i0, L0 + r * i0)]; cols = []
        for i in range(i0, n):
            y = L0 + r * i; prof += [(K + LP * (i + 1), y)]; cols += [cols_[0]]
            if i < nr: prof += [(K + LP * (i + 1), y + r)]; cols += [cols_[1]]
        if back is not None: prof += [(back(az), HF(az))]; cols += ['pave']
        sw(None, az, prof, cols); ra = lambda a: float(HF(a) - L0) / nr
        if colf:
            for i in range(i0, n): seat_row(l + .3, h - .3, lambda a, i=i: KF(a) + .47 + LP * i, lambda a, i=i: L0 + (HF(a) - L0) / nr * i, [(a, .62) for a in ais] + [((x + y) / 2, (y - x) / 2 / step((x + y) / 2, float(KF((x + y) / 2)) + .47 + LP * i, 1.)) for x, y, *_ in SHORT if i > 6 and l < x < h], colf)
        for a in ais:      # the aisle: a half step at each row, amber edge, a pale tread plate
            if not l < a < h: continue
            w = step(a, 4, .6); k = float(KF(a)); rise = ra(a)
            for i in range(i0 + 1, nr + 1):
                y = L0 + rise * i; f = k + LP * i; q = lambda da, d, yy: P(a + da, d + float(KF(a + da)) - k, yy)
                pc('tread', quad(q(-w, f - .34, y - rise / 2), q(w, f - .34, y - rise / 2), q(w, f, y - rise / 2), q(-w, f, y - rise / 2)), quad(q(-w, f - .34, y - rise), q(w, f - .34, y - rise), q(w, f - .34, y - rise / 2), q(-w, f - .34, y - rise / 2)))
                for e, yy in ((f, y), (f - .34, y - rise / 2)): pc('nosing', quad(q(-w, e - .004, yy + .006), q(w, e - .004, yy + .006), q(w, e + .036, yy + .006), q(-w, e + .036, yy + .006)))
                pc('cheq', quad(q(-w * .16, f - .002, y + .012), q(w * .16, f - .002, y + .012), q(w * .16, f + .48, y + .012), q(-w * .16, f + .48, y + .012)))
    def cheek(a, n, back=None, th=.16):      # the raking wall at a race
        k, y, f_ = float(KF(a)), float(HF(a)), float(FX(a)) - .1; b = k + LP * n if back is None else back; endwall('conc', a, [(f_, .03), (f_, .7), (k + LP * n, y + .98), (b, y + .98), (b, .03)] if b > k + LP * n + .05 else [(f_, .03), (f_, .7), (k + LP * n, y + .98), (k + LP * n, .03)], th)
    for l, h, n in SECT:
        west_ = l == 128.3; bk_ = (lambda a: np.where(np.asarray(a) > CON0, 12.6, DW(a, 13.0) + .05)) if west_ else BK(0, n) if l > 200 else (lambda a: KF(a) + LP * 10 + .1)
        if not west_: rows(l, h, n, 0, bk_)
        else:
            for x, y in spans(l, h, RACE + DUG): rows(x, y, n, 0, bk_)
            for x, y in DUG: rows(x, y, n, 5, bk_)
            for x, y in RACE: rows(x, y, n, n - 1, bk_, ais=(), colf=None)
    for (l0, h0, n0), (l1, h1, n1) in zip(SECT, SECT[1:]):      # where the number of rows changes: a low stepped kerb between the two
        if h0 != l1: continue
        a = h0; k, y = float(KF(a)), float(HF(a)); m = max(n0, n1); f_ = float(FX(a)) + .12; q = [(f_, .03), (f_, L0Y + .06)]
        for i in range(1, m): t = max((lambda q0, nr: q0 + (y - q0) * min(i, nn - 1) / nr)(*tread(l_, nn)) for l_, nn in ((l0, n0), (l1, n1))); q += [(k + LP * i - .02, q[-1][1]), (k + LP * i - .02, t + .06)]
        endwall('conc', a, q + [(k + LP * (m - 1) + .1, y + .06), (k + LP * (m - 1) + .1, .03)], .12)
    for a in (45.3, 97.9, 102.9): cheek(a, 10)
    for a, fn, parts in ((276.8, SR0, (8., 9.6, 11.)), (281.0, SR1, (8., 9.6))):      # each wall in flat pieces, one either side of every bend
        k = float(KF(a)) + LP * 8; e = float(CE(a)); f_ = float(FX(a)) - .1; top = lambda d: float(np.interp(d, [f_, k], [.7, FL + .98])); ds = [f_, *parts, e]
        for d0, d1 in zip(ds, ds[1:]):
          with squared(0): fwall('conc', lambda d, a0=float(fn(d0)), a1=float(fn(d1)), d0=d0, d1=d1: a0 + (np.asarray(d, float) - d0) / (d1 - d0) * (a1 - a0), [(d0, .03), (d0, top(d0))] + ([(k, top(k))] if d0 < k - .05 < d1 - .1 else []) + [(d1, top(d1)), (d1, .03)], .2)
    with squared(0): k = float(KF(280.9)) + 8 * LP; e = float(CE(280.9)); f = lambda d, y: P(float(SR1(d)) - .1, d, y); pc('dark', quad(f(k, .03), f(e, .03), f(e, FL + .9), f(k, FL + .9)))       # its east side is dark (aerial)
    # the players' races: side walls, a door under the walk, a rail over it
    for l, h in RACE:
        k = float(KF((l + h) / 2)) + LP * 8; m = (l + h) / 2; y = float(HF(m)); w = step(m, k, .95); a2 = np.array([l, h])
        for a in (l, h): endwall('conc', a, [(float(FX(a)) + .15, .03), (float(FX(a)) + .15, .75), (k + .1, y + 1.0), (k + .1, .03)], .18)
        for x0, x1 in ((l, m - w), (m + w, h)): sw('conc', np.array([x0, x1]), [(k, .03), (k, y)])
        a3 = np.array([m - w, m + w]); sw(None, a3, [(k + 1.6, .03), (k + 1.6, y - .12), (k, y - .12), (k, y)], ['navy', 'concd', 'conc']); [pc('grey', quad(P(a, k, .03), P(a, k + 1.6, .03), P(a, k + 1.6, y - .12), P(a, k, y - .12))) for a in a3]
        sw('conc', a2, [(FX(a2) - .1, .035), (k + 1.6, .035)]); rail(np.linspace(l, h, 3), k + .04, y, 1.05, mid=3, every=1.4)
    # the teams' benches: a dark roof on thin posts, side walls, a blue back with a white band, one row of seats
    for l, h in DUG:
        az = A(l, h, 1.1); K = KF(az); b = K + LP * 5 - .02; r = (HF(az) - L0Y) / 8
        f_ = FX(az); sw(None, az, [(f_ - .1, .035), (f_ + 2.6, .035), (f_ + 2.6, .16), (b, .16), (b, 1.5), (b, 2.1), (b, 2.28)], ['conc', 'conc', 'conc', 'fblu', 'white', 'fblu']); sw(None, az, [(b + .1, L0Y + r * 5), (b + .1, 2.6), (f_ + .05, 2.62), (f_ + .05, 2.24), (b, 2.28)], ['conc', 'slate', 'ink', 'dark'])
        for a in (l, h): k, q = float(KF(a)) + LP * 5, float(FX(a)); endwall('conc', a, [(q + .15, .03), (q + .15, 1.1), (q + 1.3, 2.6), (k + .08, 2.6), (k + .08, .03)], .16)
        for a in np.linspace(l, h, max(3, int(math.radians(h - l) * 85 / 3.6)) + 1)[1:-1]: pc('steeld', beam(P(a, FX(a) + .25, .03), P(a, FX(a) + .25, 2.26), .08))
        seat_row(l + .4, h - .4, lambda a: KF(a) + LP * 5 - .75, .16, [], lambda s: np.full(len(s), 'bench'))
    B = np.concatenate(SEAT.pop('bench')).reshape(-1, 3, 4); pc('red', (np.einsum('nij,tvj->ntvi', B[:, :, :3], seat_tmpl()) + B[:, None, None, :, 3]).reshape(-1, 3, 3))      # the team benches' own seats are part of the model: no crowd sits there
    # a blue parapet with a white rail behind the last row over the northern benches (photos 00, 16)
    for l, h in ((155.6, 158.1 - .5), (158.1 + .5, 165.3 - .5), (165.3 + .5, 170.9)):
        az = A(l, h, 1.1); d = KF(az) + LP * 9 + .3; y = HF(az); sw(None, az, [(d, y), (d, y + 1.0), (d + .1, y + 1.0), (d + .1, y)], ['blue', 'white', 'blue']); pc('white', pipe(P(az, d + .05, y + 1.12), .04, 5)); [endwall('blue', a, [(float(KF(a)) + LP * 9 + .3, float(HF(a))), (float(KF(a)) + LP * 9 + .3, float(HF(a)) + 1.), (float(KF(a)) + LP * 9 + .4, float(HF(a)) + 1.), (float(KF(a)) + LP * 9 + .4, float(HF(a)))], .04) for a in (l, h)]
    # pairs of red seats on the concourse behind the last row, four a bay, the bay's two ends clear (the oblique aerial); from 291.6 round to the north-east road the measured ones, on the last step in front of the rail
    with squared(0):
        e_ = sorted(_s(a, RB_(a) + .5) for a in AIS if a > 204); brc = [float(warp(v + t_ * step(v, 9.3, 1.24 if j == 11 and t_ < 0 else 1.7), 9.3, FL)[0]) for j, v in VOM.items() for t_ in (-1, 1)]; dw_ = [float(warp(v, 10.4, FL)[0]) for v in VOM.values()]
        for l, h in zip(e_, e_[1:]):
            if any(l < c0 < h or l < c1 < h for c0, c1 in OPEN) or h - l > 12 or l > 291.9: continue
            put_ = []
            for f_ in (.16, .42, .68, .92):
                a = lerp(l, h, f_); w_ = step(a, 9, .57)
                if a < 236 and 8.05 + float(CB(a)) < RB_(a) + 2.3 and min(abs(a - v) for v in VOM.values()) < step(a, 9, 3.2): continue      # clear of the doorway stairs and the rakers' braces, where the stand sits right over them
                q_ = next((v for v in sorted(np.arange(-1.6, 1.61, .1), key=abs) if min(abs(a + step(a, 9, v) - b_) for b_ in brc) > step(a, 9, 1.05) and (8.05 + float(CB(a)) > RB_(a) + 2.3 or min(abs(a + step(a, 9, v) - b_) for b_ in dw_) > step(a, 9, 1.8)) and l + step(a, 9, 1.35) < a + step(a, 9, v) < h - step(a, 9, 1.35) and all(abs(a + step(a, 9, v) - o_) > step(a, 9, 1.3) for o_ in put_)), None)      # each pair slides along to stand clear of the rakers' front braces and the doorway stairs
                if q_ is None: continue
                a += step(a, 9, q_); put_.append(a)
                seat_row(a - w_, a + w_, lambda s: 0 * s + RB_(a) + .77, FL, [], allred)
        for *_, two in SHORT:
            for a in two: w_ = step(a, 9, .57); seat_row(a - w_, a + w_, lambda s: KF(s) + .47 + LP * 8, FL, [], allred)
    # the rails behind the last rows, open at the aisles
    for l, h, n in SECT:
        if l == 45.3: continue
        if l == 291.14:      # photos 13 and 14: a plain low rail behind the raised pairs, a taller barrier between blue posts behind the nine rows
            e_ = [l + .1] + [a for a in AIS if l + 1 < a < h] + [h - .1]
            for x, y in zip(e_, e_[1:]):
                x, y = [v + s_ * step(v, 8, .7) if v in AIS else v for v, s_ in ((x, 1), (y, -1))]
                if y - x < 1: continue
                az = A(x, y, 1.4); d = lambda a: KF(a) + LP * n + .33
                if any(x < (p + q) / 2 < y for p, q, *_ in SHORT): rail(az, d, HF(az), .88, every=4.4, mid=0)
                else:
                    rail(az, d, HF(az), 1.33, every=1.05, mid=0); pc('blue', *[beam(P(a, float(d(a)), FL), P(a, float(d(a)), FL + 1.36), .11) for a in (x, y)])
            continue
        cut = [(155.4, 171.1)] if l == 128.3 else []
        for x, y in spans(l + .1, h - .1, cut):
            az = A(x, y, 1.4); rail(az, KF(az) + LP * n + .33, HF(az), .95, gaps=[(a, .7) for a in AIS])
    # behind the lower rows of the ordinary stands: one open floor at 2.03 m, no wall along it, right out to its edge (photos 90, 78; aerial)
    with squared(0):
        for l, h in spans(CON0, CON1, OPEN):
            ag = np.linspace(l - 3, h + 3, 500); sg = np.array([_s(a, 8.6) for a in ag]); iv = lambda a: np.interp(a, sg, ag); jn = [_s(v, 8.6) + o for v in ((291.34, 397.2) if l == 281.0 else (203.4,) if h == 276.8 else ()) for o in (-.01, .01)]
            az = A(l, h + .06 * (l == 281.), 1.1, *jn); e = CE(az); y = HF(az); ia = iv(az); rb = np.where((l == 281.) & (ia > 397.2), 7.9, KF(az) + LP * np.where((h == 276.8) & (ia > 203.4) | (l == 281.) & (ia < 291.34), 8, 9) + .06); pf = [(rb - .10, y - .012), (rb + .10, y), (np.maximum(rb + .12, 9.6), y), (np.maximum(rb + .14, 11.), y), (0 * e + 12.6, y), (e - .6, np.minimum(y, FL + .1)), (e, FL), (e, FL - .35), (e + .02, .9), (e + 2.4, .04)]
            ed = lambda d: az + (np.clip((az - h + 4) / 4, 0, 1) * (SR0(d) - 276.8) if h == 276.8 else 0) + (np.clip((l + 4 - az) / 4, 0, 1) * (SR1(d) - 281.) if l == 281. else 0)      # the floor stops at the road's walls
            g = grid(np.stack([P(ed(d), d, yy) for d, yy in pf], 1)); [pc(c, g[:, j].reshape(-1, 3, 3)) for j, c in enumerate(['pave', 'pave', 'pave', 'pave', 'pave', 'conc', 'concd', 'bank'])]
            for x, y in spans(l, h, STAIRG): rail(A(x, y, 1.6), lambda a: CE(a) - .15, FL, 1.05, mid=3)
    # the dark green steps between the north-east race and the east stand's last aisle: turf on every tread, no seats, a pale stair at their south end (photos 13, 14; aerial)
    rows(37.2, 41.0, 7, 0, lambda a: np.interp(a, [37.34, 40.41], [7.95, 7.95]), ('mgreen', 'mgreen'), (37.62,), None); cheek(41.0, 7, 7.95)
    f_, k, q = float(FX(37.2)) + .1, float(KF(37.2)), []      # their stepped edge beside the seats, which start further back
    for i in range(7): q += [((k + LP * i - .02) if i else f_, q[-1][1] if q else .03), ((k + LP * i - .02) if i else f_, L0Y + (FL - L0Y) / 6 * i + .06)]
    x_ = k + LP * 8 + .1; endwall('conc', 37.2, q + [(x_, FL + .06), (x_, .03)], .12); endwall('conc', 37.2, [(x_, FL - .012), (float(CE(37.2)) - .1, FL - .012), (float(CE(37.2)) - .1, .03), (x_, .03)], .1)      # and on under the floor's open end
    az = A(37.2, 38.0, .4)      # the pale stair's own treads
    for i in range(7): y = L0Y + (FL - L0Y) / 6 * i; k = KF(az) + LP * i; sw(None, az, [(k, y - .27 if i else .03), (k, y + .004), (k + LP, y + .004)], ['conc', 'conc'])

def rail(az, d, y, h=1.0, gaps=(), r=.024, every=2.2, col='steel', mid=2):
    dv = d(az) if callable(d) else np.full(len(az), d); yv = np.full(len(az), y) if np.isscalar(y) else np.asarray(y); gp = [(a - step(a, 8, w), a + step(a, 8, w)) for a, w in gaps]
    x = az[0]; o = []
    for l, hh in sorted(gp):
        if l <= x or hh >= az[-1]: continue
        o.append((x, l)); x = hh
    o.append((x, az[-1]))
    for l, hh in o:
        if hh - l < .3: continue
        q = np.unique(np.r_[l, az[(az > l) & (az < hh)], hh]); dq = np.interp(q, az, dv); yq = np.interp(q, az, yv)
        for k in range(mid + 1): pc(col, pipe(P(q, dq, yq + h * (1 - k / (mid + 1.))), r, 4))
        n = max(1, int(math.radians(hh - l) * 95 / every)); e = np.linspace(l, hh, n + 1); pc(col, *[beam(P(a, np.interp(a, az, dv), np.interp(a, az, yv)), P(a, np.interp(a, az, dv), np.interp(a, az, yv) + h), .04) for a in e])

# ------------------------------------------------------------------------------------------------ the ordinary upper tier, 28 bays, ribs 11 to 38
UN, UP, UR, UD, UY = 26, .772, .43, 8.0, 5.0      # 26 rows counted on photo 13; the back wall 28 m out: photo 18 from outside and 13 from inside meet there
UF = lambda i: UD - .45 + UP * i; UYr = lambda i: UY + UR * i
UA0, UA1 = 205.4, 396.5
end0 = lambda d: 205.32 - (np.asarray(d) - 8) * .071; end1 = lambda d: 396.65 - (np.asarray(d) - 6.5) * .07
BGAP = (VOM[12] - .64, VOM[12] + .64)      # no boards in front of the second last doorway: open, with a rail (photos 16, 67)
BANDC = [(205, BGAP[0], 'black', 0), (BGAP[1], 220.2, 'gc', 2), (220.2, 223.6, 'bred', 0), (223.6, 227., 'pink', 0), (227., 262, 'sky', 0), (262, 283, 'nblue', 0), (283, 298.4, 'sky', 0), (298.4, 307.5, 'green', 0), (307.5, 316.6, 'gc', 2), (316.6, 331.75, 'mac', 3), (331.75, 341.2, 'sixt', 1), (341.2, 343.1, 'dark', 0), (343.1, 368.6, 'host', 5), (368.6, 378.3, 'conc', 0), (378.3, 387.7, 'sixt', 1), (387.7, 398, 'gc', 2)]      # photos 13, 14
CELL = dict(host=(0, 600, 0, 72), gc=(612, 1024, 0, 72), sixt=(0, 1024, 80, 152), mac=(0, 432, 160, 232), hsign=(440, 1024, 160, 216), bank2=(0, 240, 240, 330), door=(256, 426, 240, 342), panel=(0, 460, 352, 608))      # the second sign sheet, px: x0, x1, y0, y1
def cell(n):
    x0, x1, y0, y1 = CELL[n]; return (x0 + 1.5) / 1024, (x1 - 1.5) / 1024, (y0 + 1.5) / 1024, (y1 - 1.5) / 1024
def ledsign(l, h, n, name, d, y0, y1, az_=lambda a, d: a, sub=5):       # n times the cell between l and h, read from the field (left is the higher azimuth)
    u0, u1, t0, t1 = cell(name); e = np.linspace(h, l, n + 1)
    for k in range(n):
        az = np.linspace(e[k], e[k + 1], sub + 1); u = np.linspace(u0, u1, sub + 1); a = az_(az, d); g = grid(np.stack([P(a, d, y0), P(a, d, y1)], 1)); U = np.stack([np.stack([u, 0 * u + t1], 1), np.stack([u, 0 * u + t0], 1)], 1); a_, b_, c_, d_ = U[:-1, :-1], U[1:, :-1], U[1:, 1:], U[:-1, 1:]
        put('pf_sign2', g.reshape(-1, 3, 3), np.stack([np.stack([a_, b_, c_], 2), np.stack([a_, c_, d_], 2)], 2).reshape(-1, 3, 2))
def signquad(name, a, b, c, d):       # corners: bottom left, bottom right, top right, top left as read
    u0, u1, t0, t1 = cell(name); put('pf_sign2', quad(a, b, c, d), np.array([[(u0, t1), (u1, t1), (u1, t0)], [(u0, t1), (u1, t0), (u0, t0)]]))

_J = {r: float(UAIS(r, 26.) - step(UAIS(r, 26.), 26., 1.0)) for r in (12, 13, 14, 15)}      # the step stands a metre north of the aisle (photo 67)
BACKS = [(UA0, _J[12], 5), (_J[12], _J[13], 3), (_J[13], _J[14], 2), (_J[14], _J[15], 1), (_J[15], UA1, 0)]      # from, to, rows fewer than 26
def FEW(a): return next(k for l, h, k in BACKS if a < h or h == UA1)
def ROW0(i): return next(l for l, h, k in BACKS if k <= UN - 1 - i)      # where row i starts
def UA11(i, d): a = UAIS(i, d); e = end0(d); return np.maximum(a, e + step(e, d, .78)) if i == 11 else a      # the last aisle runs up beside the end wall
def upper():
    with slid(): upper_()
def upper_():
    va = np.array(list(VOM.values()))
    def cut(d0, d1, az): return az
    base = A(UA0, UA1, 1.05)
    def bend(az, d):      # the two ends lean a little across the rows (photo 16, aerial)
        return az + np.clip(1 - (az - UA0) / 5, 0, 1) * (end0(d) - UA0) + np.clip(1 - (UA1 - az) / 5, 0, 1) * (end1(d) - UA1)
    def strip(prof, cols, az=None):
        az = base if az is None else az; Q = np.stack([P(bend(az, d), d, y) for d, y in prof], 1); g = grid(Q)
        for j, c in enumerate(cols):
            if c: pc(c, g[:, j].reshape(-1, 3, 3))
    # rows, cut away over each doorway (1.8 m wide, rows 1 to 4: photos 13, 14)
    HW, WT, SW = .9, .15, 1.2
    vl = {i: (a - step(a, 9.5, HW + .05), a + step(a, 9.5, HW + .05)) for i, a in VOM.items()}
    def seg(i0):
        # az pieces between the doorways, in the bent frame
        e = [UA0]; 
        for i in sorted(vl): e += list(vl[i])
        return [(e[k], e[k + 1]) for k in range(0, len(e) - 1, 2)] + [(e[-1], UA1)]
    def rowstrip(i, pieces):
        y = UYr(i); f0, f1 = UF(i), UF(i + 1)
        for l, h in pieces:
            az = A(l, h, 1.05); lo = l == UA0; hi = h == UA1
            def ed(d): z = az.copy(); z = np.where(lo & (z < l + 1.2), z + (end0(d) - UA0) * (1 - (z - l) / 1.2), z); return np.where(hi & (z > h - 1.2), z + (end1(d) - UA1) * (1 - (h - z) / 1.2), z)
            pts = [(f0, y - UR), (f0, y), (f1, y)] if i else [(6.62, y), (f1, y)]
            g = grid(np.stack([P(ed(d), d, yy) for d, yy in pts], 1)); cs = ['riser', 'tread'] if i else ['tread']
            for j, c in enumerate(cs): pc(c, g[:, j].reshape(-1, 3, 3))
    for i in range(UN): rowstrip(i, seg(0) if 1 <= i <= 4 else [(ROW0(i), UA1)])
    # floor behind the last row, its pale back wall, the dark ribbon board and the gold pipe on top (photos 14, 16)
    for l, h, k in BACKS:
        o, v = UP * k, UR * k; top = UYr(UN - 1 - k); e = UF(UN - k); az = A(l, h, 1.05); az2 = A(l, h, 1.6); fr = (h - l) / (UA1 - UA0); x0, x1 = l + (.3 if k == 5 else .1), h - (.7 if k == 0 else .1)
        strip([(e, top), (28.05 - o, top), (28.05 - o, top + .12), (28.15 - o, top + .12)], ['tread', 'conc', 'conc'], az); strip([(27.87 - o, 17.28 - v), (27.87 - o, 18.26 - v), (28.1 - o, 18.26 - v), (28.1 - o, 17.28 - v), (27.87 - o, 17.28 - v)], ['slate', 'steeld', 'steeld', 'steeld'], az)
        ledsign(x0, x1, int(round(141 * fr)), 'bank2', 27.84 - o, 17.3 - v, 18.24 - v, lambda a, d: bend(a, d), 3 if k == 5 else 1)
        pc('steel', *[beam(P(bend(a, 28. - o), 28. - o, top), P(bend(a, 28. - o), 28. - o, 17.3 - v), .035) for a in np.linspace(l + .1, h - .1, int(366 * fr) + 1)])
        pc('gold', pipe(P(bend(az2, 28.05 - o), 28.05 - o, 18.3 - v), .07, 6))
        # the outside of that wall: framed see-through panels above the gold ring beam (photos 18, 78)
        q = np.stack([P(bend(az2, 28.2 - o), 28.2 - o, y - v) for y in (15.95, 18.32)], 1); put('pf_screen', grid(q).reshape(-1, 3, 3))
        for y in (15.95, 17.29, 18.3): pc('steel', pipe(P(bend(az2, 28.22 - o), 28.22 - o, y - v), .03, 4))
        pc('steel', *[beam(P(bend(a, 28.22 - o), 28.22 - o, 15.9 - v), P(bend(a, 28.22 - o), 28.22 - o, 18.32 - v), .05, .07) for a in np.linspace(l, h, int(240 * fr) + 1)])
    for i in range(11, 39):
        a = ribaz(i, 27.9)
        for t in (.25, .75):
            if i < 38: b = lerp(a, ribaz(i + 1, 27.9), t); k = FEW(b); o, v = UP * k, UR * k; pc('steeld', beam(P(b, 28. - o, 17.9 - v), P(b, 28. - o, 20.4 - v), .06), box(P(b, 27.9 - o, 20.42 - v), [.24, 0, 0], [0, .06, 0], [0, 0, .24]))
    for (_, a, k0), (_, _, k1) in zip(BACKS, BACKS[1:]):      # each step: a dark raking panel closes the higher bay's side, a pale post at its foot and a pale rail down its top (photos 16, 67)
        d0, d1 = 27.85 - UP * k0, 28.1 - UP * k1; y0, y1 = 18.26 - UR * k0, 18.26 - UR * k1; e = UF(UN - k0) - .02; t0, t1 = UYr(UN - 1 - k0), UYr(UN - 1 - k1)
        endwall('slate', a, [(e, t0 - .3), (e, t0 + UR + .03), (d0, t0 + UR + .03), (d0, y0), (d1 - .5, y1), (d1, y1), (d1, t1 - .34), (e + .35, t0 - .3)], .1)
        pc('steel', beam(P(a, d0, t0), P(a, d0, y0 + .04), .09), pipe(P(np.full(3, a), np.array([d0, d1 - .5, d1]), np.array([y0, y1, y1]) + .04), .05, 6))
    # soffit: the planks' stepped underside, seen from the concourse (photo 90)
    az3 = A(UA0, UA1, 1.9); pf = [(6.62, 4.52), (UF(1) + .1, 4.52)]; cs = ['grey']
    for i in range(1, UN):
        pf += [(UF(i) + .1, UYr(i) - .30), (UF(i + 1) + .1, UYr(i) - .30)]; cs += ['dark', 'grey'] if i < 8 else ['conc', None]
    for l, h, k in BACKS:
        o = UP * k; top = UYr(UN - 1 - k); strip([(UF(UN - k) + .1, top - .30), (28.25 - o, top - .30), (28.25 - o, top + .22)], ['conc', 'concd'], A(l, h, 1.9))
    cutv = [x for i in vl for x in vl[i]]
    ii = 0
    for j, c in enumerate(cs):           # open over the doorways' three rows
        dm = (pf[j][0] + pf[j + 1][0]) / 2; cut_ = pf[j + 1][0] > UF(1) + .15 and pf[j][0] < UF(5) + .05 and dm > UF(1) and dm < UF(5) + .08
        for l, h in (seg(0) if cut_ else [(ROW0((j + 1) // 2), UA1)]):
            az = A(l, h, 1.9); bn = (lambda z, d: z + np.clip(1 - (z - UA0) / 1.2, 0, 1) * (end0(d) - UA0) + np.clip(1 - (UA1 - z) / 1.2, 0, 1) * (end1(d) - UA1)) if cut_ else bend; g = grid(np.stack([P(bn(az, d), d, y) for d, y in pf[j:j + 2]], 1)).reshape(-1, 3, 3); pc(c, g) if c else put('pf_soffit', g)      # the higher steps' undersides pale, lit from below (photo 18)
    # the front band: LED ribbon in the colours of photo 14 (2026) on a white concrete edge
    for l, h, c, n in BANDC:
        l, h = max(l, 205.42), min(h, 396.6); az = A(l, h, 1.3)
        if n: ledsign(l, h, n, c, 6.50, 4.62, 5.36, sub=max(3, int((h - l) / n / 1.3) + 1)); continue
        g = sweep(az, [(6.50, 4.62), (6.50, 5.36)])
        if c == 'conc': pc(c, g.reshape(-1, 3, 3))
        else: put('pf_led', g.reshape(-1, 3, 3), np.broadcast_to(UVC[c], (g.size // 9, 3, 2)))
    for l, h in ((205.42, BGAP[0]), (BGAP[1], 396.6)):
        az = A(l, h, 1.3); sw(None, az, [(6.50, 5.36), (6.50, 5.48), (6.66, 5.48), (6.66, 4.99)], ['white'] * 3); rail(az, 6.58, 5.48, .52, mid=0, every=2.0)
    for a in BGAP: endwall('white', a, [(6.50, 4.50), (6.50, 5.48), (6.66, 5.48), (6.66, 4.50)], .03)
    az = A(205.42, 396.6, 1.3); sw(None, az, [(6.66, 4.50), (6.50, 4.50), (6.50, 4.62), (6.66, 4.62)], ['white'] * 3); az = np.linspace(*BGAP, 3); sw(None, az, [(6.60, 4.6), (6.60, 5.0), (6.64, 5.0)], ['conc'] * 2); rail(az, 6.58, 5.0, 1.0, mid=2, every=.8)
    # end walls: the raking parapet at each end
    for a, fn in ((0, end0), (1, end1)):
        k = 0 if a else 5; un = UN - k; dd = np.array([6.5] + [UF(i) for i in range(un + 1)] + [28.1 - UP * k]); yt = np.array([5.48, 5.75] + [UYr(i) + .75 for i in range(1, un + 1)] + [18.26 - UR * k]); yt[-2] = 16.95 - UR * k; yb = np.r_[4.5, 4.52, [UYr(max(i - 1, 0)) - .34 for i in range(1, un + 1)], UYr(un - 1) - .9]; yb[1:] -= 0 if a else .75 * np.clip(np.arange(1, len(yb)) / 5., 0, 1)      # the west one is deep enough to hide the beam behind it (photo 67)
        for s in (-.09, .09):
            q = np.stack([P(fn(dd) + np.degrees(s / 95), dd, yb), P(fn(dd) + np.degrees(s / 95), dd, yt)], 1); pc('conc' if a else 'conc', grid(q).reshape(-1, 3, 3))
        q = np.stack([P(fn(dd) + np.degrees(s / 95), dd, yt) for s in (-.09, .09)], 1); pc('white', grid(q).reshape(-1, 3, 3)); q = np.stack([P(fn(dd) + np.degrees(s / 95), dd, yb) for s in (-.09, .09)], 1); pc('conc', grid(q).reshape(-1, 3, 3))
    # doorways, their stairs and the aisle beside each (photos 13, 14): blue walls, a navy sign over the way in, a red number board on it, pale stairs on both sides
    D0, D1, ND, DS, DE = UF(1), UF(5), 17, 9.65, 14.9      # a level way in, then 17 steps down to the concourse (photo 90)
    def half(ax_, x0, x1, i0, i1):
        for k in range(i0, i1):
            y, f = UYr(k), UF(k); r = lambda x, d, yy: P(ax_(d) + step(ax_(d), d, 1.) * x, d, yy)
            pc('tread', quad(r(x0, f - .38, y - UR / 2), r(x1, f - .38, y - UR / 2), r(x1, f, y - UR / 2), r(x0, f, y - UR / 2)), quad(r(x0, f - .38, y - UR), r(x1, f - .38, y - UR), r(x1, f - .38, y - UR / 2), r(x0, f - .38, y - UR / 2)))
            for e_, yy in ((f, y), (f - .38, y - UR / 2)): pc('nosing', quad(r(x0, e_ - .004, yy + .006), r(x1, e_ - .004, yy + .006), r(x1, e_ + .036, yy + .006), r(x0, e_ + .036, yy + .006)))
    for i, a in VOM.items():
        w = step(a, 9.5, 1.); q = lambda x, d, y: P(a + x * w, d, y); H = HW; o3 = P(a, 1, 0) - P(a, 0, 0); X3 = q(1., 9.5, 0) - q(0, 9.5, 0)
        for s in (-1, 1):
            endwall('conc', a + s * (H + WT / 2) * w, [(D0 - .1, 4.5), (D0 - .1, 5.98), (D1 + .02, 7.75), (D1 + .02, 6.6), (D0 + .1, 5.1), (D0 + .1, 4.5)], WT)
            rk = lambda d: FL + 1.0 + (5.0 - FL) / (DE - DS) * (DE - d); un = lambda d: 4.45 + (d - 8.6) * .557 + .1
            endwall('grey', a + s * (H + WT / 2) * w, [(8.05, FL), (8.05, un(8.05)), (12.1, un(12.1)), (12.4, rk(12.4)), (DE, rk(DE)), (DE + .3, rk(DE)), (DE + .3, FL)], WT)
            f = np.array([(8.42, 4.4), (8.42, un(8.42)), (12.1, un(12.1)), (12.4, rk(12.4)), (DE, rk(DE)), (DE, FL + .02)]); poly('blue', P(a + s * (H - .006) * w, f[:, 0], f[:, 1]))
            f = np.array([(D0 - .1, 4.9), (D0 - .1, 5.98), (D1 + .02, 7.75), (D1 + .02, 3.45)]); poly('blue', P(a + s * (H - .006) * w, f[:, 0], f[:, 1]))
            t = np.array([(D0 - .106, 5.0), (D0 - .106, 5.986), (D1 + .02, 7.756)]); pc('white', grid(np.stack([P(a + s * (H - .006) * w, t[:, 0], t[:, 1]), P(a + s * (H + WT + .006) * w, t[:, 0], t[:, 1])], 1)).reshape(-1, 3, 3))
        pc('dark', quad(q(H + WT, 8.04, FL), q(-H - WT, 8.04, FL), q(-H - WT, 8.04, 4.6), q(H + WT, 8.04, 4.6)))      # under the way in, closed towards the field: a dark panel below the band at every doorway (photo 13)
        pr = [(D0, 5.0), (DS, 5.0)]
        for k in range(ND): pr += [(lerp(DS, DE, k / ND), lerp(5.0, FL, (k + 1) / ND)), (lerp(DS, DE, (k + 1) / ND), lerp(5.0, FL, (k + 1) / ND))]
        l, h = a - H * w, a + H * w; sw(None, np.array([l, h]), pr, ['conc'] + ['nosing' if k % 2 == 0 else 'conc' for k in range(2 * ND)]); poly('concd', [q(-H, DS, 4.65), q(H, DS, 4.65), q(H, DE - .5, FL - .02), q(-H, DE - .5, FL - .02)]); poly('concd', [q(-H, D0, 4.65), q(H, D0, 4.65), q(H, DS, 4.65), q(-H, DS, 4.65)])
        pc('nblue2', box(q(0, D1 - .06, 7.225), X3 * H, [0, .525, 0], o3 * .06)); sb = lambda x, y: q(0, D1 - .06, 7.225) - o3 * .075 + X3 * H * x + [0, y, 0]; signquad('door', sb(1, -.505), sb(-1, -.505), sb(-1, .505), sb(1, .505)); pc('white', box(q(0, D1 - .06, 7.77), X3 * (H + WT), [0, .025, 0], o3 * .08))
        pc('conc', box(q(0, D1 + .01, 7.45), X3 * (H + WT), [0, .7, 0], o3 * .03))      # from behind it is one plain concrete wall (photo 17)
        pc('red', box(q(0, D1 - .05, 7.97), X3 * H, [0, .175, 0], o3 * .025)); pc('white', quad(q(.27, D1 - .08, 7.86), q(-.27, D1 - .08, 7.86), q(-.27, D1 - .08, 8.09), q(.27, D1 - .08, 8.09)))
        half(lambda d: a, H + WT, H + WT + SW, 1, 6); i > 11 and half(lambda d: a, -H - WT - SW, -H - WT, 1, 5); n_ = UN - FEW(float(UAIS(i, 26.))); half(lambda d: UA11(i, d), -.62, .62, 6 if i == 11 else 5, n_)      # beside the last doorway the end wall stands straight away (photos 00, 16, 67)
        for k0 in [k_ for k_ in (6, 10, 14, 18, 22) if k_ + 2.6 < n_]:       # the hand rail up the aisle's middle (photo 16)
            pts = np.stack([P(UA11(i, UF(k) + .1), UF(k) + .1, UYr(k) + .95) for k in (k0, k0 + 2.6)]); pc('steel', pipe(pts, .024, 5), *[beam(p - [0, 1.0, 0], p, .045) for p in pts])
    # seats
    for i in range(UN):
        d, y = UD + UP * i, UYr(i); gaps = []
        for r, a in VOM.items(): gaps.append((a, HW + WT + SW + .03) if i <= 4 else (float(UA11(r, d)), .66))
        if i == 5: gaps += [(a + step(a, d, HW + WT + SW / 2), SW / 2 + .03) for a in VOM.values()]
        seat_row(float(end0(d)) + .25 if i <= UN - 6 else ROW0(i) + .1, float(end1(d)) - .25, d, y, sorted(gaps), mix(i))

# ------------------------------------------------------------------------------------------------ outside of the ordinary stands: the gold steel (photos 18, 78, 90)
FEET = {i: P(ribaz(i, FOOT(i)), FOOT(i), FL) for i in range(11, 39)}      # the outer columns keep the roof's own line
def steel():
    with slid(): steel_()
def steel_():
    ribs = range(11, 39); BY = {(i, s_): FEW(float(UAIS(i, 26.)) - (1.5 if s_ < 0 else 0)) for i in ribs for s_ in (-1, 1)}      # how many rows fewer the bay on each side of a rib has
    for l, h, k in BACKS: az2 = A(204.3 if k == 5 else l, 395.2 if k == 0 else h, 2.0); pc('gold', pipe(P(az2, 28.45 - UP * k, 15.55 - UR * k), .22, 6))
    foot = FEET
    for i in ribs:
        cb = float(CB(ribaz(i, 20.))); O = lambda s_: UP * BY[i, s_]; V_ = lambda s_: UR * BY[i, s_]
        RK = lambda j, s_, d: (lambda c: c + step(c, d, (1.24 if j == 11 and s_ < 0 else 1.7) * s_))(lerp(VOM[j], ribaz(j, 28.4), (d - 9.5) / 18.9)); F = foot[i]
        def fd(s_):      # the front brace's foot: on the floor behind the last row, never in it
            q = P(RK(i, s_, 9.3), 9.3, FL); a_ = math.degrees(math.atan2(-q[2], q[0])) % 360; a_ += 360 * (a_ < 200); return 9.3 + max(0., .55 - (math.hypot(q[0], q[2]) - float(rg(a_)) - RB_(a_)))
        pc('white', box(F + [0, .3, 0], [.9, 0, 0], [0, .3, 0], [0, 0, .9])); up = lambda d: 4.45 + (d - 8.6) * .557
        for s in (-1, 1):
            p, q = P(RK(i, s, 8.4), 8.4, up(8.4)), P(RK(i, s, 28.4 - O(s)), 28.4 - O(s), up(28.4 - O(s))); u = np.array([0, 1., 0]); dr = (q - p) / np.linalg.norm(q - p); n = np.cross(dr, np.cross(u, dr)); n /= np.linalg.norm(n)
            gb(p, q, .10, .56); pc('gold', beam(p + n * .28, q + n * .28, .34, .05), beam(p - n * .28, q - n * .28, .34, .05))
            m = lambda d: P(RK(i, s, d), d, up(d) - .25)
            gt(m(20.2 - cb), F + [0, .7, 0], .19, 8); gt(m(11.1), P(RK(i, s, fd(s)), fd(s), FL), .15, 7, 'goldu'); gt(m(11.8), P(RK(i, s, 13.7), 13.7, FL), .15, 7, 'goldu'); gt(m(24.6 - O(s)), P(RK(i, s * .9, 28.45 - O(s)), 28.45 - O(s), 15.5 - V_(s)), .08, 5)
        [gt(P(RK(i, -1, d), d, up(d) - .25), P(RK(i, 1, d), d, up(d) - .25), .12, 6) for d in (12.8, 20.2 - cb)]; d = 28.0 - O(-1); gt(P(RK(i, -1, d), d, up(d) - .1), P(RK(i, 1, d), d, up(d) - .1), .14, 6)
        tq = np.cross([0, 1, 0], out_dir(ribaz(i, 28.4))); [gt(F + [0, .5, 0] + tq * .12 * x, Vp[i] - [0, .2, 0] + tq * .24 * x, .2, 9) for x in (-1, 1)]; gt(F + [0, .5, 0], Hp[i], .22, 9)
        for f_ in (.47, .77):      # the diamond of ties between the outer column and the two beams' ends (photos 18, 78)
            c = lerp(F + [0, .5, 0], Vp[i], f_); [gt(c, P(RK(i, s, 28.45 - O(s)), 28.45 - O(s), 15.55 - V_(s) + (.3 if f_ > .5 else -.3)), .1, 6) for s in (-1, 1)]
        if i + 1 in ribs:
            b = i + 1
            [gt(P(RK(i, 1, d), d, up(d) - .25), P(RK(b, -1, d), d, up(d) - .25), .12, 6) for d in (11.4, 20.2)]; gt(Hp[i], Hp[b], .16, 7)
            if i in (21, 33):      # the braced bays: a tall A up to the ring beam, a V from there to the hubs, a cross under the seats (photo 18; the V again in photo 13)
                mz = P((VL[i][0] + VL[b][0]) / 2, 28.45, 15.45)
                for k in (i, b): gt(mz, foot[k] + [0, .7, 0] + (mz - foot[k]) * [.06, 0, .06], .2, 8); gt(mz + [0, .2, 0], Hp[k], .1, 6)
                gt(P(RK(i, 1, 28.2), 28.2, up(28.2) - .1), P(RK(b, -1, 20.2), 20.2, up(20.2) - .25), .12, 6); gt(P(RK(b, -1, 28.2), 28.2, up(28.2) - .1), P(RK(i, 1, 20.2), 20.2, up(20.2) - .25), .12, 6)

# ------------------------------------------------------------------------------------------------ the roof: 37 petals and two half ones
TIPS = {}
def roof():
    crestN, tipN = np.array([-46.3, 25.8, -68.4]), np.array([-71.1, 28.6, -87.5]); crestE, tipE = np.array([72.6, 25.3, -54.8]), np.array([98.95, 29.1, -70.2])       # aerial with photos 67 and 13
    RIB = {i: (Sp[i], Vp[i]) for i in range(1, 39)}
    n1 = lambda s0, s1: (lambda e: np.array([e[2], 0, -e[0]]) / np.hypot(e[0], e[2]))((s1 - s0) * [1, 0, 1])
    # the ends stop on a crest, half a bay past the last rib: a mirrored rib makes the other half's shape
    m0 = 2 * crestN * [1, 0, 1] - Sp[1] * [1, 0, 1]; v0 = 2 * tipN * [1, 0, 1] - Vp[1] * [1, 0, 1]; RIB[0] = (m0 + [0, Sp[1][1], 0], v0 + [0, Vp[1][1], 0])
    m1 = 2 * crestE * [1, 0, 1] - Sp[38] * [1, 0, 1]; v1 = 2 * tipE * [1, 0, 1] - Vp[38] * [1, 0, 1]; RIB[39] = (m1 + [0, Sp[38][1], 0], v1 + [0, Vp[38][1], 0])
    for b, q in ((0, tipN), (39, tipE)):   # the tip is the crest's outer point, 3.9 m past the valley line
        i, j = (0, 1) if b == 0 else (38, 39); s0, s1 = RIB[i][1], RIB[j][1]; o = ((s0 + s1) / 2 - (RIB[i][0] + RIB[j][0]) / 2) * [1, 0, 1]; o /= np.linalg.norm(o); k = b; RIB[k] = (RIB[k][0], RIB[k][1] - 2 * o * 3.9 * [1, 0, 1])
    CE = {0: float(tipN[1] - Vp[1][1] - .42), 38: float(tipE[1] - Vp[38][1] - .42)}
    CR = {i: float(np.interp(i, [0, 13, 24, 30, 38], [3.15, 3.15, 3.1, 2.7, 2.7])) for i in range(40)}
    par = lambda p: 4 * p * (1 - p); bell = lambda p: np.clip(.5 - .5 * np.cos(2 * np.pi * p), 0, 1)
    BACK = 4.2; NS = 8; PH_ = np.array([0, .04, .08, .12, .16, .205, .26, .33, .41]); PH_ = np.r_[PH_, .5, 1 - PH_[::-1]]; NP = len(PH_) - 1
    from scipy.interpolate import PchipInterpolator as PI; ld_ = PI([0, .03, .06, .1, .15, .2, .25, .3, .4, .5], [0, .006, .03, .11, .30, .54, .72, .84, .965, 1.]); lobe = lambda p: ld_(np.minimum(p, 1 - p))      # traced on photo 18: round crests, round valleys
    for b in range(0, 39):
        (s0, v0), (s1, v1) = RIB[b], RIB[b + 1]; p0, p1 = (.5, 1.) if b == 0 else (0., .5) if b == 38 else (0., 1.); full = b not in (0, 38)
        e = (s1 - s0) * [1, 0, 1]; L = np.linalg.norm(e); n = n1(s0, s1); c = (s0 + s1) / 2
        if n @ (c * [1, 0, 1]) < 0: n = -n
        bow = .25; pp = np.linspace(p0, p1, 11 if full else 6)
        ch = lambda p: s0 + (s1 - s0) * p[:, None]
        G_ = ch(pp) + n * (-bow * par(pp))[:, None] + np.stack([0 * pp, .87 * par(pp), 0 * pp], 1); pc('gold', pipe(G_, .2, 7))
        # the glazed blue-black panels along the front: from 1 m ahead of the gold arch back to a thin brown arch 4.2 m behind it (photos 14, 16)
        rows = []
        for f in np.linspace(0, 1, 4):
            dd = lerp(-1.0, BACK, f); q = ch(pp) + n * (dd - bow * par(pp) * (1 - f))[:, None]; q[:, 1] += lerp(.48, .2, f) + lerp(.90, .78 + (0. if full else .5), f) * par(pp) + .15 * math.sin(math.pi * f) * par(pp); rows.append(q)
        Q = np.stack(rows, 1); Lm = np.linspace(p0 * L, p1 * L, len(pp)); UV = np.stack([np.stack([Lm / 1.72, np.full(len(pp), f * 6.)], 1) for f in np.linspace(0, 1, 4)], 1); a_, b_, c_, d_ = UV[:-1, :-1], UV[1:, :-1], UV[1:, 1:], UV[:-1, 1:]
        put('pf_band', grid(Q).reshape(-1, 3, 3), np.stack([np.stack([a_, b_, c_], 2), np.stack([a_, c_, d_], 2)], 2).reshape(-1, 3, 2))
        pc('dark', pipe(rows[0], .06, 5)); pc('goldd', pipe(rows[3], .19, 7))
        for f in ((.33, .67) if full else (.67,) if b == 0 else (.33,)):  # short props from the gold arch up to the panels, and purlins
            k = int(round((f - p0) / (p1 - p0) * (len(pp) - 1))); gb(G_[k], rows[0][k], .08, None, 'dark')
        # the white membrane: grid between the ribs' valley lines, crest rising to the outside, the outer edge swelling past the valleys
        ph = PH_[(PH_ >= p0 - 1e-9) & (PH_ <= p1 + 1e-9)]; u = np.linspace(0, 1, NS + 1); Lr = np.linalg.norm((v0 - s0 + v1 - s1) / 2 * [1, 0, 1]); sb = BACK / Lr
        U, PH = np.meshgrid(u, ph); se = 1 + 3.9 / Lr * lobe(PH); s = sb + U * (se - sb)
        r0 = s0 + (v0 - s0) * s[..., None]; r1 = s1 + (v1 - s1) * s[..., None]; X = r0 + (r1 - r0) * PH[..., None]
        so = np.clip(s, 0, 1); yv = lerp((s0[1] + s1[1]) / 2, (v0[1] + v1[1]) / 2, so) * 0 + (1 - PH) * lerp(s0[1], v0[1], so) + PH * lerp(s1[1], v1[1], so)
        w = np.clip((s - sb) / (1 - sb), 0, 1); w2 = w ** 1.4; prof = (1 - w2) * par(PH) + w2 * lobe(PH); X[..., 1] = yv + lerp(.2, .42, np.clip(w * 3, 0, 1)) + (lerp(.78, CR[min(max(b, 1), 38)], w) if full else lerp(1.28, CE[b], np.where(w > 0, (s - sb) / (se - sb), 0))) * prof      # the front edge's height: photos 13 and 18 together
        # smooth normals from the grid
        du = np.gradient(X, axis=0); dv = np.gradient(X, axis=1); N = np.cross(dv, du); N /= np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9; N = np.where(N[..., 1:2] < 0, -N, N)
        uv = np.stack([PH * L / 4, s * Lr / 4], -1); tri = lambda Z: np.stack([np.stack([Z[:-1, :-1], Z[1:, :-1], Z[1:, 1:]], 2), np.stack([Z[:-1, :-1], Z[1:, 1:], Z[:-1, 1:]], 2)], 2).reshape(-1, 3, Z.shape[-1])
        TIPS[b] = X[0 if b == 0 else -1, -1]; put('pf_membrane', tri(X)[:, ::-1], tri(uv)[:, ::-1], tri(N)[:, ::-1]); Y = X - [0, .14, 0]; put('pf_soffit', tri(Y), tri(uv), tri(-N))
        # white gutter between the panels, over the rib from the spring to the membrane
        # gold tube round the outer edge; the ridge beam and two cross arches under the membrane
        pc('gold', pipe(X[:, -1] - [0, .05, 0], .15, 7)); mid = {0: 0, 38: -1}.get(b, NP // 2)
        rid = Y[mid] - [0, .16, 0]; full or pc('gold', beam(G_[0 if b == 0 else -1], rid[0], .3, .34)); pc('gold' if not full else 'goldd', *[beam(rid[k], rid[k + 1], .16, .26) for k in range(0, NS, 1)])
        for Ya in ((Y[:, 2] + Y[:, 3]) / 2 if full else Y[:, 3], Y[:, 6]): pc('goldd', pipe(Ya - [0, .10, 0], .085, 5))
        if full:     # from each hub one strut to the outer arch a fifth of the way over; the inner arch on a straight tie with a short web at each end (photo 18, bays 1 and 2)
            ar = (Y[:, 2] + Y[:, 3]) / 2 - [0, .10, 0]; f0, f1 = [Sp[h] + (Vp[h] - Sp[h]) * float((s[0, 2] + s[0, 3]) / 2) + [0, .1, 0] for h in (b, b + 1)]; gt(f0, f1, .075, 5, 'goldd'); [gt(X[r_, -1] - [0, .05, 0], Y[mid, 6] - [0, .2, 0], .06, 5, 'goldd') for r_ in (4, NP - 4)]
            for h, r5, t_ in ((b, 5, .1), (b + 1, NP - 5, .9)): gt(Hp[h], Y[r5, 6] - [0, .12, 0], .085, 6); gt(lerp(f0, f1, t_), ar[r5], .06, 5, 'goldd')
        else:
            h = 1 if b == 0 else 38; gt(Hp[h], rid[3], .10, 6); gt(Vp[h] - [0, .4, 0], rid[-1], .16, 7); gt(Hp[h], rid[-1], .16, 7); gt(Vp[h] - [0, .4, 0], rid[5], .10, 6)
        # floodlights hung under the brown arch
        ks = (.38, .47, .56, .65) if full else (.75, .82) if b == 0 else (.18, .25)
        for f in ks:
            c0 = s0 + (s1 - s0) * f + n * (BACK - .5); c0[1] += .2 + .78 * float(par(np.array(f))) - .62; dn = -n * .8 - np.array([0, .6, 0]); dn /= np.linalg.norm(dn); t = e / L; uu = np.cross(t, dn)
            pc('steeld', box(c0, t * .36, uu * .27, dn * .16)); put('pf_lamp', quad(c0 + dn * .17 - t * .33 - uu * .24, c0 + dn * .17 + t * .33 - uu * .24, c0 + dn * .17 + t * .33 + uu * .24, c0 + dn * .17 - t * .33 + uu * .24)); pc('black', beam(c0, c0 + [0, .5, 0], .06))
    # the trusses at the ribs
    for i in range(1, 39):
        s_, v_, h_ = Sp[i], Vp[i], Hp[i]; dr = (v_ - s_) * [1, 0, 1]; Lr = np.linalg.norm(dr); dr /= Lr; tp = lambda t: s_ + (v_ - s_) * t + np.array([0, .12, 0]); hd = float((h_ - s_) @ dr) / Lr
        gb(s_, v_ + [0, .12, 0], .30, .34); g0 = s_ + (tp(1) - s_) * .05; low = lambda t: lerp(tp(.03) - [0, .25, 0], h_, (t - .03) / (hd - .03)); gt(low(.03), h_, .17, 8); gt(h_, tp(hd), .15, 7); gt(h_, v_ - [0, .3, 0], .15, 7)
        ts = np.linspace(.16, hd, 6)
        for k in range(5):
            gt(low(ts[k]), tp((ts[k] + ts[k + 1]) / 2), .075, 5); gt(tp((ts[k] + ts[k + 1]) / 2), low(ts[k + 1]), .075, 5)
        gut = [s_ - dr * .5 + [0, .46, 0], s_ + (v_ - s_) * (5.6 / Lr) + [0, .47, 0]]; pc('white', beam(gut[0], gut[1], .5, .08)); pc('goldd', box(s_ + [0, -.05, 0], [.16, 0, 0], [0, .26, 0], [0, 0, .16]))
        t = np.cross([0, 1, 0], dr); c = s_ + dr * 1.9 - [0, 1.05, 0]
        if i != 24: pc('steel', box(c, t * .42, [0, .24, 0], dr * .24)); pc('black', beam(c, c + [0, 1.0, 0], .06))      # none at the middle one (photo 16)
        if i > 10:       # two round fittings under the edge at each valley's end, on black arms off the column's head (photos 13, 18)
            for sg in (-1, 1): c2 = v_ + dr * .1 + t * .86 * sg - [0, .38, 0]; pc('steel', tube(c2 - [0, .12, 0], c2 + [0, .12, 0], .24, None, 8), quad(*[c2 + [0, .121, 0] + t * a_ + dr * b_ for a_, b_ in ((-.2, .14), (.2, .14), (.2, -.14), (-.2, -.14))])); pc('black', beam(c2 - [0, .1, 0], c2 - [0, 1.5, 0], .05), beam(c2 - [0, 1.5, 0], v_ + dr * .1 + t * .12 * sg - [0, 1.88, 0], .05))
        if i <= 7:       # a small floodlight at the foot of each western truss (photos 17, 19)
            c = h_ - dr * .42 - [0, .12, 0]; pc('steel', box(c, t * .30, [0, .13, 0], dr * .10)); put('pf_lamp', quad(c - dr * .11 - t * .27 - [0, .1, 0], c - dr * .11 + t * .27 - [0, .1, 0], c - dr * .11 + t * .27 + [0, .1, 0], c - dr * .11 - t * .27 + [0, .1, 0]))
        if i <= 10:      # the west: the hub's post goes down to the building's roof, the back column to the podium
            yb = 19.8 if i <= 7 else 15.4; gt([h_[0], yb, h_[2]], h_, .17, 8); f = v_ * [1, 0, 1] - dr * .5 + [0, 11.5, 0] if i > 1 else P(131.1, 28.7, 11.4); gt(f, v_ - [0, .2, 0], .24, 10); gt(v_ * [1, 0, 1] - dr * 3.2 + [0, yb - .1, 0], v_ - [0, .5, 0], .11, 7)
            if i < 10: gt(h_, Hp[i + 1], .12, 6)

exec(open(os.path.join(HERE, 'polish_west.py')).read())

# ------------------------------------------------------------------------------------------------ write
def seat_tmpl():         # the moulded tip-up shell: rounded back, pan, dark foot; back on +z (away from the field)
    w = .235; back = [(-w, .40, .16), (w, .40, .16), (w + .005, .66, .235), (w - .03, .80, .27), (w - .11, .86, .285), (-w + .11, .86, .285), (-w + .03, .80, .27), (-w - .005, .66, .235)]
    m = np.array(back); mid = m.mean(0) + [0, 0, .035]; T = [(m[k], m[(k + 1) % 8], mid) for k in range(8)]
    pan = np.array([(-w, .42, .16), (w, .42, .16), (w, .435, -.20), (-w, .435, -.20)]); T += [(pan[0], pan[1], pan[2]), (pan[0], pan[2], pan[3])]
    lip = np.array([(-w, .435, -.20), (w, .435, -.20), (w - .02, .36, -.21), (-w + .02, .36, -.21)]); T += [(lip[0], lip[1], lip[2]), (lip[0], lip[2], lip[3])]
    leg = np.array([(-.05, .0, .14), (.05, .0, .14), (.05, .41, .10), (-.05, .41, .10)]); T += [(leg[0], leg[1], leg[2]), (leg[0], leg[2], leg[3])]
    return np.array(T, '<f4')

def png(im): b = io.BytesIO(); im.save(b, 'PNG', optimize=True); return b.getvalue()
def band_tex():        # one pitch across, one row deep: narrow clear slots in dark cells, a heavier frame between the panels (photo 14)
    im = Image.new('RGBA', (256, 128), (24, 28, 40, 255)); d = ImageDraw.Draw(im)
    for k in range(8): d.rectangle((k * 32 + 9, 16, k * 32 + 24, 111), fill=(24, 28, 40, 0))
    return png(im)
def wire_tex():       # welded mesh: thin upright and cross wires, open between
    im = Image.new('RGBA', (128, 128), (170, 174, 178, 0)); d = ImageDraw.Draw(im)
    for k in range(0, 128, 16): d.line((k, 0, k, 128), fill=(170, 174, 178, 200), width=2)
    for k in range(0, 128, 32): d.line((0, k, 128, k), fill=(170, 174, 178, 200), width=2)
    return png(im)
def mesh_tex():
    im = Image.new('RGBA', (128, 128), (158, 162, 166, 0)); d = ImageDraw.Draw(im)
    for k in range(-128, 256, 16): d.line((k, 0, k + 128, 128), fill=(158, 162, 166, 235), width=2); d.line((k + 128, 0, k, 128), fill=(158, 162, 166, 235), width=2)
    return png(im)

if __name__ == '__main__':
    lower(); upper(); steel(); roof(); west(); north(); walk(); podium(); ground(); towers(); signlamps()
    os.makedirs(OUT, exist_ok=True); tot = 0
    K1, K2 = Kit(os.path.join(BASE, 'people_first_part1.glb')), Kit(os.path.join(BASE, 'people_first_part2.glb'))
    keep1 = ('render', 'roof_'); keep2 = ('roof_', 'pfsign')
    for k, kp in ((K1, keep1), (K2, keep2)):
        for p in k.prims:
            if not p.mat.startswith(kp): p.keep[:] = False
    base_edits(K1, K2); K3 = Kit(os.path.join(BASE, 'people_first_backdrop_part1.glb')); backdrop(K3); K3.save(os.path.join(OUT, 'people_first_backdrop_part1.glb'))
    trees(BASE, OUT)
    lay = {'pf_membrane': 1, 'pf_soffit': 1, 'pf_band': 1, 'lamps': 1}
    for k, side in ((K1, 0), (K2, 1)):
        for m in sorted(OBJ):
            if lay.get(m, 0) != side and m != 'pf_paint': continue
            if m == 'pf_paint' and side: continue
            PAINT[m](k)
            for V, N, UV in OBJ[m]:
                n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); l = np.linalg.norm(n, axis=1); ok = l > 1e-8
                k.new.setdefault((NODE, m, False), []).append((V[ok], np.repeat((n[ok] / l[ok][:, None])[:, None], 3, 1) if N is None else N[ok], UV[ok], None)); tot += int(ok.sum())
    K1.save(os.path.join(OUT, 'people_first_part1.glb')); K2.save(os.path.join(OUT, 'people_first_part2.glb'))
    sys.path.insert(0, os.path.join(LAND, '..', '..', '..', 'tools', 'grounds')); from face_right import fix
    for n in ('part1', 'part2', 'backdrop_part1'): fix(os.path.join(OUT, 'people_first_%s.glb' % n))      # no face drawn from its wrong side
    T = seat_tmpl(); T.tofile(os.path.join(OUT, 'seat_tmpl.bin')); ns = 0
    for c, v in SEAT.items(): v = np.concatenate(v).astype('<f4'); v.tofile(os.path.join(OUT, 'seats_seat_%s.bin' % c)); ns += len(v); print(c, len(v))
    print('new triangles', tot, {m: sum(len(v[0]) for v in OBJ[m]) for m in OBJ}); print('seats', ns, 'x', len(T), '=', ns * len(T))
