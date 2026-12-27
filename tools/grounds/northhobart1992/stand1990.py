# stand1990.py: run by polish.py. The Ryde Street stand, the fence and the scoreboard, from the June 1990 broadcast (heights solved from its camera) and the 1992 aerial (places).
n0 = sum(COUNT.values())
RED9, CRM, WHT = (120, 36, 40), (222, 212, 178), (232, 231, 224)
def N(mat, tris, col, node="ryde_stand", uv=None): put(mat, tris, col, uv, node)
# ---------------------------------------------------------------- the Ryde Street stand: eaves 4.8, ridge 7.35, eleven red posts, ends cut to the rake of the seats
for n in ("ryde", "ryde_bench", "ryde_roof", "ryde_nab"): k.drop(n, "")
P_ = lambda t, s, y: np.array([*(RYA + RYT * t + RYN * s), y])[[0, 2, 1]]       # t along the front from the south-west end, s back from the front eave
RD, RL_, E0, E1 = RYD, RYL, 4.80, 7.35; m_ = RD / 2; SL_ = (E1 - E0) / m_; T_, S_ = v3(RYT, 0), v3(RYN, 0); ca = 1 / math.hypot(1, SL_)
rA, rB = P_(m_, m_, E1), P_(RL_ - m_, m_, E1); cr = [P_(0, 0, E0), P_(RL_, 0, E0), P_(RL_, RD, E0), P_(0, RD, E0)]
pane("nh_iron", [cr[0], cr[1], rB, rA], (238, 240, 240), T_, S_ / ca, node="ryde_stand"); pane("nh_iron", [cr[1], cr[2], rB], (232, 234, 236), S_, T_ / ca, node="ryde_stand"); pane("nh_iron", [cr[3], cr[0], rA], (232, 234, 236), S_, T_ / ca, node="ryde_stand"); pane("nh_iron", [cr[2], cr[3], rA, rB], (150, 44, 58), T_, S_ / ca, node="ryde_stand")
dn = UP * .14; N("nh_plain", np.concatenate([quad(cr[0] - dn, cr[1] - dn, rB - dn, rA - dn), quad(cr[2] - dn, cr[3] - dn, rA - dn, rB - dn), np.array([[cr[1] - dn, cr[2] - dn, rB - dn], [cr[3] - dn, cr[0] - dn, rA - dn]])]), (150, 140, 120))
for a, b in ((rA, rB), (rA, cr[0]), (rA, cr[3]), (rB, cr[1]), (rB, cr[2])): N("nh_plain", beam(a + UP * .03, b + UP * .03, .22, .05), (236, 236, 232))
for a, b in zip(cr, cr[1:] + cr[:1]):
    o = np.cross(b - a, UP); o /= np.linalg.norm(o); o *= np.sign(o @ ((a + b) / 2 - np.mean(cr, 0))); N("nh_plain", beam(a + o * .02 - UP * .16, b + o * .02 - UP * .16, .05, .24), CRM); N("nh_plain", beam(a + o * .07 + UP * .0, b + o * .07 + UP * .0, .12, .09), RED9)     # cream board, red gutter
und = lambda s: E0 + SL_ * min(s, RD - s) - .14
F0, I0 = .30, .32          # the posts' line behind the eave; the ends' walls in from the roof's ends
for i in range(11):
    t = I0 + (RL_ - 2 * I0) * i / 10; c = P_(t, F0, 0); N("nh_plain", box(c + UP * und(F0) / 2, T_ * .09, UP * und(F0) / 2, S_ * .09), RED9)
    if 0 < i < 10: N("nh_plain", beam(P_(t, F0, 4.0), P_(t, F0 + .62, und(F0 + .62)), .07, .09), RED9)
    N("nh_plain", beam(P_(t, F0, E0 - .30), P_(t, RD - .25, E0 - .30), .08, .16), RED9)                                   # the tie under each frame
    hy = E0 + SL_ * min(m_, t, RL_ - t) - .14; _ = hy > E0 and N("nh_plain", beam(P_(t, m_, E0 - .30), P_(t, m_, hy), .08, .08), RED9)
N("nh_plain", beam(P_(I0, F0, E0 - .33), P_(RL_ - I0, F0, E0 - .33), .10, .18), RED9)
# seats: nine rows of 0.8 m rising 0.25 m, a plank on each, a way up at both ends
Y0, RI, TR, S0 = .35, .25, .80, .45; NR = 9; BK = S0 + NR * TR
conc = (164, 154, 136)
for i in range(NR):
    s0, s1, y = S0 + TR * i, S0 + TR * (i + 1), Y0 + RI * i; a, b = I0 + .05, RL_ - I0 - .05
    pane("nh_hard", [P_(a, s0, y), P_(b, s0, y), P_(b, s1, y), P_(a, s1, y)], conc, T_, S_, node="ryde"); pane("nh_hard", [P_(a, s0, y - (RI if i else Y0 + .1)), P_(b, s0, y - (RI if i else Y0 + .1)), P_(b, s0, y), P_(a, s0, y)], np.array(conc) * .93, T_, UP, node="ryde")
    if i == NR - 1: continue
    L_ = b - a - 2.2; q = P_((a + b) / 2, s0 + .55, y); k.add("bench", box(q + UP * .40, T_ * L_ / 2, UP * .025, S_ * .15), None, "ryde_bench"); COUNT["ryde_bench"] = COUNT.get("ryde_bench", 0) + 12
    for j in range(13): N("nh_plain", box(P_(a + 1.3 + (L_ - .4) * j / 12, s0 + .55, y + .19), T_ * .03, UP * .19, S_ * .10), (88, 80, 72), "ryde")
# the ends: boarded, from 1.55 m over the front row up to the eave at the back; the back wall with a pale band under the eave
low = lambda t, s: float(land_h(*(RYA + RYT * t + RYN * s)))
RED8 = (112, 34, 38)
for t in (I0, RL_ - I0):
    out = -1 if t < 1 else 1; BKW = RD - .28; ss_ = np.linspace(F0, BKW, 6); top = 1.95 + (E0 - .16 - 1.95) * (ss_ - F0) / (BKW - F0)
    for o_ in (0, .10):
        for i in range(5):
            f = [min(-.05, low(t + out * .8, s) - .4) for s in ss_[i:i + 2]]; q = t + out * o_; pane("nh_board", [P_(q, ss_[i], f[0]), P_(q, ss_[i + 1], f[1]), P_(q, ss_[i + 1], top[i + 1]), P_(q, ss_[i], top[i])], RED8, S_, UP, node="ryde")
    N("nh_plain", beam(P_(t + out * .05, F0, 1.98), P_(t + out * .05, BKW, E0 - .13), .16, .07), RED9, "ryde"); N("nh_plain", quad(P_(t, F0, -.3), P_(t + out * .1, F0, -.3), P_(t + out * .1, F0, 1.95), P_(t, F0, 1.95)), RED9, "ryde")
BKW = RD - .28; tt = np.linspace(I0 - .10, RL_ - I0 + .10, 11)
for i in range(10):
    f = min(-.05, min(low(tt[i], RD + .9), low(tt[i + 1], RD + .9)) - .4)
    for s_, y0_, y1_, c in ((BKW, 0.0, 3.70, RED8), (BKW, 3.70, E0 - .10, (214, 202, 168)), (BKW + .10, f, E0 - .10, RED8)): pane("nh_board", [P_(tt[i], s_, y0_), P_(tt[i + 1], s_, y0_), P_(tt[i + 1], s_, y1_), P_(tt[i], s_, y1_)], c, T_, UP, node="ryde")
    N("nh_plain", box(P_(tt[i], BKW - .05, (Y0 + 2 + E0) / 2), T_ * .06, UP * (E0 - Y0 - 2) / 2, S_ * .05), RED9, "ryde")
# the steps down to the Ryde Street gates at both ends (aerial: twelve at the south-west end, nine at the north-east)
def flight(t0, t1, s0, s1, n, drop, node="nh_ground"):
    for i in range(n):
        a, b = s0 + (s1 - s0) * i / n, s0 + (s1 - s0) * (i + 1) / n; y = -drop * (i + 1) / n; r = drop / n
        pane("nh_hard", [P_(t0, a, y), P_(t1, a, y), P_(t1, b, y), P_(t0, b, y)], (176, 166, 146), T_, S_, node=node); pane("nh_hard", [P_(t0, a, y - .05), P_(t1, a, y - .05), P_(t1, a, y + r), P_(t0, a, y + r)], (150, 141, 124), T_, UP, node=node)
        for t in (t0, t1): put("nh_hard", quad(P_(t, a, y - .5), P_(t, b, y - .5), P_(t, b, y), P_(t, a, y)), (150, 141, 124), node=node)
flight(I0 - .12 - RSW["w"], I0 - .12, RSW["s0"], RSW["s1"], 12, RSW["drop"]); flight(RL_ - I0 + .12, RL_ - I0 + .12 + RNE["w"], RNE["s0"], RNE["s1"], 9, RNE["drop"])
print("ryde stand", {a: COUNT.get(a) for a in ("ryde_stand", "ryde", "ryde_bench")})

# ---------------------------------------------------------------- the fence: white boards on posts; pipe and wire before the north terrace and at the gates, as in the aerial and the broadcast
k.drop("oval_fence", ""); RG_ = FENCE.exterior; FL = RG_.length; M_ = 150
WIRE = [(324.0, FL + 12.4), (22.3, 38.4), (134.9, 142.4), (232.0, 234.9), (257.4, 271.9), (303.2, 306.6)]
def cuts():
    s = set(np.round(np.arange(M_) * FL / M_, 3)); e = [round(v % FL, 3) for w in WIRE for v in w]
    for v in e: s = {q for q in s if min(abs(q - v), FL - abs(q - v)) > .9} | {v}
    return sorted(s)
CS = cuts(); wired = lambda m: any(a <= m <= b or a <= m + FL <= b for a, b in WIRE); pt = lambda s: np.array(RG_.interpolate(s % FL).coords[0][:2]); c0 = np.array(FENCE.centroid.coords[0]); GAL = (164, 168, 164); wl = 0; prev = None
for s0, s1 in zip(CS, CS[1:] + [CS[0] + FL]):
    a, b = pt(s0), pt(s1); L = np.linalg.norm(b - a); d = v3((b - a) / L, 0); n = np.array([d[2], 0, -d[0]]); n *= np.sign(n @ (v3((a + b) / 2, 0) - v3(c0, 0))); A3, B3 = v3(a, 0), v3(b, 0); w = wired((s0 + s1) / 2)        # n: away from the field
    if w:
        put("nh_wire", np.concatenate([quad(A3 + UP * .10, B3 + UP * .10, B3 + UP * .98, A3 + UP * .98)]), GAL, np.array([[[0, 0], [L / .6, 0], [L / .6, 1.45]], [[0, 0], [L / .6, 1.45], [0, 1.45]]]), "oval_fence")
        for y, r in ((1.0, .03), (.10, .014)): put("nh_plain", tube(A3 + UP * y, B3 + UP * y, r, r, 5), GAL, node="oval_fence")
        put("nh_plain", tube(A3 - UP * .1, A3 + UP * 1.02, .03, .03, 6), GAL, node="oval_fence"); put("nh_hard", box((A3 + B3) / 2 + UP * .03, d * L / 2, UP * .07, n * .08), (168, 158, 140), node="oval_fence"); wl += L
    else:
        put("fence_white" if "fence_white" in MEAN else "nh_plain", box((A3 + B3) / 2 + UP * .54, d * L / 2, UP * .46, n * .018), WHT, node="oval_fence"); put("nh_plain", box((A3 + B3) / 2 + UP * 1.015 + n * .02, d * L / 2, UP * .018, n * .06), WHT, node="oval_fence")
        put("nh_plain", box((A3 + B3) / 2 + UP * .30 + n * .04, d * L / 2, UP * .04, n * .02), (206, 202, 190), node="oval_fence"); put("nh_plain", box(A3 + UP * .47 + n * .065, d * .045, UP * .52, n * .045), (206, 202, 190), node="oval_fence")
print("fence", COUNT["oval_fence"], "triangles,", round(FL, 1), "m,", round(wl, 1), "m of it wire")

# ---------------------------------------------------------------- the scoreboard at the Argyle Street end: 11.8 m by the broadcast, its front as filmed there without the advertising
k.drop("ne_board", ""); k.drop("ne_board_face", ""); H9 = 11.8; c = P2X(R.SB_E, H9); g9 = float(np.min(land_h(*c.T))) - .4; i = int(np.argmin([np.linalg.norm((c[j] + c[(j + 1) % 4]) / 2 - c0) + (99 if np.linalg.norm(c[(j + 1) % 4] - c[j]) < 6 else 0) for j in range(4)])); a, b, d_, e_ = (c[(i + j) % 4] for j in range(4))
if a[1] > b[1]: a, b, d_, e_ = b, a, e_, d_                  # a = the left end seen from the field
W9 = np.linalg.norm(b - a); t = v3((b - a) / W9, 0); o = np.array([t[2], 0, -t[0]]); o = o if o @ (v3(c0 - a, 0)) > 0 else -o; A3 = v3(a, 0); f = lambda x, y, z=0.0: A3 + t * x * W9 + UP * y + o * z; SIDE = (178, 173, 158); K9 = "nh_ground"
def face(x0, x1, y0, y1, z, col, mat="nh_plain"): pane(mat, [f(x0, y0, z), f(x1, y0, z), f(x1, y1, z), f(x0, y1, z)], col, t, UP, node=K9)
def slab9(x0, x1, y0, y1, z0, z1, col): put("nh_plain", box(f((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), t * (x1 - x0) * W9 / 2, UP * (y1 - y0) / 2, o * (z1 - z0) / 2), col, node=K9)
for p, q in ((b, d_), (d_, e_), (e_, a)): sq("nh_board", p, q, g9, H9, SIDE, K9)
pane("nh_iron", [v3(q, H9 + .04) for q in (a, b, d_, e_)], (208, 212, 210), o, t, node=K9)
slab9(0, .15, g9, 9.2, -.25, .02, SIDE); slab9(.88, 1, g9, 9.2, -.25, .02, SIDE)                                    # the two piers
slab9(-.006, .745, 9.2, H9 + .06, -.05, .10, (166, 50, 40)); slab9(.745, 1.006, 9.2, H9 + .26, -.05, .10, (228, 226, 216))
cc = f(.875, 10.62, .10); ang = np.arange(24) * 2 * np.pi / 24; rim = lambda r, z: np.array([cc + (t * math.cos(q) + UP * math.sin(q)) * r + o * z for q in ang])
for r, z, col in ((1.02, .02, (70, 62, 58)), (.94, .035, (44, 38, 38))): q = rim(r, z); put("nh_plain", poly3(q), col, node=K9)
for q in range(12): v = t * math.sin(q * math.pi / 6) + UP * math.cos(q * math.pi / 6); put("nh_plain", beam(cc + v * .72 + o * .05, cc + v * .88 + o * .05, .05 if q % 3 else .09, .01), (232, 228, 214), node=K9)
for an, ln, wd in ((math.radians(305), .50, .09), (math.radians(60), .74, .06)): v = t * math.sin(an) + UP * math.cos(an); put("nh_plain", beam(cc - v * .12 + o * .07, cc + v * ln + o * .07, wd, .012), (236, 232, 220), node=K9)
face(.15, .88, 6.9, 9.2, -.16, (30, 40, 36))
for y0, y1 in ((8.12, 9.02), (7.06, 7.96)):                                                                          # number frames: goals, behinds, points
    for x0, x1 in ((.36, .435), (.455, .53), (.56, .635), (.70, .775), (.79, .865)): slab9(x0, x1, y0, y1, -.15, -.11, (52, 62, 56)); face(x0 + .006, x1 - .006, y0 + .06, y1 - .06, -.10, (20, 26, 24))
    face(.17, .33, y0 + .2, y1 - .2, -.13, (48, 58, 52))
slab9(.15, .88, 6.0, 6.86, -.16, -.02, (204, 168, 54)); face(.15, .88, 3.6, 6.0, -.16, (40, 74, 56), "nh_board"); slab9(.15, .88, 3.5, 3.62, -.25, .02, SIDE)
gr = float(land_h(*(a + b) / 2)); OPS = [(.40, .60), (.70, .92)]                                                     # below: two white-framed serving hatches
P9 = [f(0, 0, -.18)[[0, 2]], f(1, 0, -.18)[[0, 2]]]; wall(P9[0], P9[1], o[[0, 2]], g9, 3.6, "nh_board", (70, 84, 72), [(W9 * x0, W9 * x1, gr + 1.05, gr + 2.45, "roller") for x0, x1 in OPS], (236, 234, 226), (54, 58, 58), node=K9)
for x0, x1 in OPS:
    for q in ((x0 - .012, x1 + .012, gr + 2.45, gr + 2.75), (x0 - .012, x1 + .012, gr + .75, gr + 1.05), (x0 - .012, x0, gr + 1.05, gr + 2.45), (x1, x1 + .012, gr + 1.05, gr + 2.45)): slab9(*q, -.18, -.10, (232, 230, 222))
print("scoreboard", c.round(1).tolist(), "land", round(gr, 2), "| new triangles here", sum(COUNT.values()) - n0)

# ---------------------------------------------------------------- the three shelters at the foot of the north terrace: pale yellow roofs 2.3 m up in the aerial (their shadows), open to the field, a plank inside
for n in ("bench0", "bench1", "bench2"): k.drop(n, "")
YE9, HB = (236, 212, 128), 2.3
for c in (P2X([(2337.5, 2840.8), (2407, 2846.7), (2404, 2863), (2334, 2857.5)], HB), P2X([(2688.6, 2852.4), (2711, 2852.6), (2711, 2870.4), (2688.6, 2870.4)], HB), P2X([(2957.5, 2855.8), (3025, 2854.2), (3025, 2870.8), (2956.7, 2873.3)], HB)):
    m = c.mean(0); e = [np.linalg.norm(c[(i + 1) % 4] - c[i]) for i in range(4)]; i = 0; D9 = (c[(i + 1) % 4] - c[i]) / e[i]; O9 = np.array([D9[1], -D9[0]]); O9 = O9 if O9 @ (m - c0) > 0 else -O9; W9, P9 = e[0], max(.95, e[1])      # D9 along the fence, O9 away from the field
    for _ in range(60):
        g = Polygon([m + D9 * a + O9 * b for a, b in ((-W9 / 2, -P9 / 2), (W9 / 2, -P9 / 2), (W9 / 2, P9 / 2), (-W9 / 2, P9 / 2))])
        if g.distance(FENCE) > .10: break
        m = m + O9 * .03
    q = lambda a, b, y: v3(m + D9 * a + O9 * b, y); y0 = -.05; tw, W2, P2_ = .03, W9 / 2, P9 / 2
    put("nh_board", box(q(0, P2_ - tw, (y0 + HB - .06) / 2), v3(D9, 0) * W2, UP * (HB - .06 - y0) / 2, v3(O9, 0) * tw), (228, 222, 204), node="nh_shelter")
    for s in (-1, 1): put("nh_board", box(q(s * (W2 - tw), 0, (y0 + HB - .10) / 2), v3(D9, 0) * tw, UP * (HB - .10 - y0) / 2, v3(O9, 0) * P2_), (228, 222, 204), node="nh_shelter")
    put("nh_plain", box(q(0, -.04, HB), v3(D9, 0) * (W2 + .08), UP * .035, v3(O9, 0) * (P2_ + .10)), YE9, node="nh_shelter"); put("nh_plain", box(q(0, P2_ - .30, .62), v3(D9, 0) * (W2 - .08), UP * .02, v3(O9, 0) * .19), (206, 198, 176), node="nh_shelter")
    for a in np.linspace(-W2 + .5, W2 - .5, max(2, int(W9 / 1.4))): put("nh_plain", box(q(a, P2_ - .30, .30), v3(D9, 0) * .03, UP * .31, v3(O9, 0) * .15), (150, 144, 130), node="nh_shelter")
print("shelters", COUNT.get("nh_shelter"))
