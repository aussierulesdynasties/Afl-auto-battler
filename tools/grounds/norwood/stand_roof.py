"""Norwood's grandstand roof and the light tower beside it, put where the aerial and the photos have them.

    python tools/grounds/norwood/stand_roof.py IN.glb OUT.glb      (once, after unbuilt.py; then face_right.py)

The aerial and photos 01 and 03 agree: each cupola stands on a bend of the ridge (the valley line runs from its foot
straight down to the bend of the eave) and each front gable in the middle of its straight. The first build had spread
all five along the roof by guess, 6 to 9 m out. Photo January 17 then gave a wrong camera, and with it the south-west
light tower had been put 7 m along the apron; the aerial shows its foot in the notch between the community centre and
the grandstand. The cupolas are rebuilt to photos 01, 03 and January 17: a tall cream foot, a dark slatted box, a
sweeping lead roof and a long spire.
"""
import sys, os; sys.path[:0] = [os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")]
import numpy as np
from glbkit import Kit, tube, box

k = Kit(sys.argv[1]); RIDGE = 13.18; UNDER = 2.4      # the lining's texture: one repeat every 2.4 m
BENDS = [np.array(b) for b in ((-37.22, 95.22), (-14.14, 105.99))]                                    # of the ridge
EAVE = [np.array(e) for e in ((-49.44, 72.93), (-32.61, 88.32), (-12.22, 97.84), (12.70, 98.51))]     # front eave: its ends and bends

# ---- the three front gables slide along their own straights to the middle
def slide(C):
    """How far each corner moves; the corners of one gable all lie within 5 m of its peak, the two end gables further off."""
    D = np.zeros_like(C)
    for (peak, a, b) in (((-34.0, 88.6), 0, 1), ((-17.0, 97.2), 1, 2), ((2.9, 99.6), 2, 3)):
        near = np.hypot(C[:, 0] - peak[0], C[:, 2] - peak[1]) < 5.2; e = (EAVE[b] - EAVE[a]) / np.linalg.norm(EAVE[b] - EAVE[a])
        front = {0: (-33.21, 87.77), 1: (-16.31, 95.93), 2: (2.96, 98.25)}[a]; d = ((EAVE[a] + EAVE[b]) / 2 - np.array(front)) @ e
        D[near] += np.array([e[0] * d, 0, e[1] * d])
    return D
k.bend("ses_gables", "", lambda W: W + slide(W))

# ---- the cupolas
k.drop("ses_cupola", "", lambda C: np.ones(len(C), bool))
k.paint("cupola_slat", (52, 58, 63), rough=.8); k.paint("cupola_frame", (112, 121, 126), rough=.7)
def ring(c, u, r, y): v = np.array([-u[1], u[0]]); return [np.array([c[0] + (u[0] * s + v[0] * t) * r, y, c[1] + (u[1] * s + v[1] * t) * r]) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
def loft(c, u, prof, mat, cap=True):
    T = []; R = [ring(c, u, r, y) for r, y in prof]
    for a, b in zip(R, R[1:]):
        for i in range(4): j = (i + 1) % 4; T += [[a[i], b[i], b[j]], [a[i], b[j], a[j]]]
    if cap: T += [[R[-1][0], R[-1][2], R[-1][1]], [R[-1][0], R[-1][3], R[-1][2]], [R[0][0], R[0][1], R[0][2]], [R[0][0], R[0][2], R[0][3]]]
    k.add(mat, np.array(T, float), node="ses_cupola")
for i, c in enumerate(BENDS):
    a, b = EAVE[i + 1] - EAVE[i], EAVE[i + 2] - EAVE[i + 1]; u = a / np.linalg.norm(a) + b / np.linalg.norm(b); u /= np.linalg.norm(u); v = np.array([-u[1], u[0]]); y = RIDGE
    loft(c, u, [(1.12, y - 1.0), (.98, y - .1), (.86, y + .35), (.79, y + .75), (.76, y + 1.12)], "timber_cream")
    loft(c, u, [(.82, y + 1.12), (.82, y + 1.2)], "cupola_frame"); loft(c, u, [(.64, y + 1.2), (.64, y + 2.2)], "cupola_slat")
    for s in (-1, 1):
        for f, g in ((u, v), (v, u)):                                    # corner and middle posts, and slats between them, on all four sides
            for t in (-.66, 0, .66): q = c + f * s * .67 + g * t; k.add("cupola_frame", tube([q[0], y + 1.2, q[1]], [q[0], y + 2.2, q[1]], .05, .05, 4), node="ses_cupola")
            for h in range(7):
                q = c + f * s * .655; m = y + 1.3 + h * .13; A, B = q - g * .64, q + g * .64; o = f * s * .05
                k.add("cupola_frame", np.array([[[A[0], m + .05, A[1]], [B[0], m + .05, B[1]], [B[0] + o[0], m, B[1] + o[1]]], [[A[0], m + .05, A[1]], [B[0] + o[0], m, B[1] + o[1]], [A[0] + o[0], m, A[1] + o[1]]]]), node="ses_cupola")
    loft(c, u, [(.9, y + 2.2), (1.02, y + 2.3)], "timber_cream")
    loft(c, u, [(1.06, y + 2.28), (1.04, y + 2.36), (.82, y + 2.58), (.60, y + 2.92), (.42, y + 3.32), (.27, y + 3.8), (.15, y + 4.25), (.08, y + 4.55)], "lead_grey")
    for p0, p1, r0, r1 in ((4.5, 5.2, .07, .045), (5.2, 6.25, .035, .02)): k.add("lead_grey", tube([c[0], y + p0, c[1]], [c[0], y + p1, c[1]], r0, r1, 6), node="ses_cupola")
    for e in (u, v): k.add("lead_grey", tube([c[0] - e[0] * .22, y + 5.75, c[1] - e[1] * .22], [c[0] + e[0] * .22, y + 5.75, c[1] + e[1] * .22], .02, .02, 4), node="ses_cupola")

# ---- the lining under the roof followed the slopes straight out to the two ends and came up through the red there, where the real roof is hipped: cut to the roof's own faces
k.drop("ses_under", "underside", lambda C: np.ones(len(C), bool))
for V in k.find("ses_roof", "roof_red")[0].V:
    N = np.cross(V[1] - V[0], V[2] - V[0]); N /= np.linalg.norm(N); e = np.cross(N, (0, 1, 0)); e /= np.linalg.norm(e); W = V - [0, .06, 0]
    k.add("underside", W[None], uv=np.c_[W @ e, W @ np.cross(N, e)][None] / UNDER, node="ses_under")

# ---- and the timber back wall's two end panels cut down to the hip's slope, which they stood 1.3 m through
p = k.find("ses_body", "timber_dark")[0]; UV = k.acc(p.src["attributes"]["TEXCOORD_0"])[p.T]; HIP = [V for V in k.find("ses_roof", "roof_red")[0].V if np.hypot(*(V.mean(0)[[0, 2]] - (11.0, 107.9))) < 1 or np.hypot(*(V.mean(0)[[0, 2]] - (-53.0, 79.1))) < 1]
for t, V in enumerate(p.V):
    ends = [e for e in ((-58.53, 82.86), (12.33, 111.96)) if (np.hypot(V[:, 0] - e[0], V[:, 2] - e[1]) < .1).any()]
    if not ends: continue
    e = np.array(ends[0]); H = HIP[int(np.argmin([np.hypot(*(h.mean(0)[[0, 2]] - e)) for h in HIP]))]; N = np.cross(H[1] - H[0], H[2] - H[0]); hip = lambda q: H[0][1] - ((q[0] - H[0][0]) * N[0] + (q[1] - H[0][2]) * N[2]) / N[1] - .1
    if (np.hypot(V[:, 0] - e[0], V[:, 2] - e[1]) < .1).sum() == 2:       # the panel's half that holds both its end corners carries the whole new panel
        far = V[np.hypot(V[:, 0] - e[0], V[:, 2] - e[1]) > .1][0]; o = far[[0, 2]]; d = (o - e) / np.linalg.norm(o - e); lo, hi = V[:, 1].min(), V[:, 1].max(); s = np.interp(hi, [hip(e), hip(e + d * 6)], [0, 6]); P = [(e, lo), (o, lo), (o, hi), (e + d * s, hi), (e, hip(e))]
        A = np.linalg.solve(np.c_[(V[:, [0, 2]] - e) @ d, V[:, 1], np.ones(3)], UV[t]); W = np.array([[q[0], y, q[1]] for q, y in P]); u = np.c_[(W[:, [0, 2]] - e) @ d, W[:, 1], np.ones(5)] @ A; I = [[0, 1, 2], [0, 2, 3], [0, 3, 4]]; k.add("timber_dark", W[I], uv=u[I], node="ses_body"); print("back wall's end cut from %.2f to %.2f m over %.1f m" % (hi, hip(e), s))
    p.keep[t] = False

# ---- the south-west light tower, with its sponsor's strip, in the notch, facing the middle
OLD, NEW = np.array([-40.5, 75.3]), np.array([-46.7, 74.0]); th = np.arctan2(*NEW[::-1]) - np.arctan2(*OLD[::-1]); C, S = np.cos(th), np.sin(th)
def shift(W): x, z = W[:, 0] - OLD[0], W[:, 2] - OLD[1]; return np.c_[x * C - z * S + NEW[0], W[:, 1], x * S + z * C + NEW[1]]
k.bend("arena_tower_sw", "", shift)
k.bend("tower_strip", "", lambda W: np.where((np.hypot(W[:, 0] - OLD[0], W[:, 2] - OLD[1]) < 2)[:, None], shift(W), W))
k.save(sys.argv[2])
