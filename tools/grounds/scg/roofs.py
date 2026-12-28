"""The four big stands' roof sheets: laid in the strips, tones, joints, ribs and cables read off the overhead picture (roof_sheets.json: roof_sheets.py makes it), not one flat white.
Places on a roof: s metres along its front edge from the first end, f = how far back (0 front edge, 1 back edge)."""
import json, os
import numpy as np
from rake import *
from glbkit import pipe
SHEETS = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'roof_sheets.json')))
TONE = ('s_roofd', 's_roof', 's_roofl')


def ends(R, s):
    """Front points, back points and depths of the front-to-back lines at s."""
    L = np.r_[0, np.cumsum(np.hypot(*np.diff(R.F, axis=0).T))]; s = np.clip(np.atleast_1d(np.asarray(s, float)), 0, L[-1]); F, B = [np.c_[np.interp(s, L, X[:, 0]), np.interp(s, L, X[:, 1])] for X in (R.F, R.B)]; return F, B, np.hypot(*(B - F).T)


def spot(R, s, f, up=0., prof=None):
    """Points on the top of the roof."""
    F, B, D = ends(R, s); f = np.broadcast_to(np.asarray(f, float), D.shape); y = np.array([np.interp(a * d, [t if t >= 0 else d + t for t, _ in (prof or R.top)], [h for _, h in (prof or R.top)]) for a, d in zip(f, D)]); return v3(F + (B - F) * f[:, None], y + up)


def cover(O, R, key, edge='s_panel', back=None):
    """The top in its sheets. back: (metres from the back edge, paint) of a last strip of another make."""
    K = SHEETS[key]; S = np.array(K['s']); z = K['z']; k = np.array(K['k']); F, B, D = ends(R, S); Dm = D.mean(); N = len(R.top)
    row = [(lambda d, t=t: np.full_like(d, t) if t >= 0 else d + t) for t, _ in R.top] + [(lambda d, q=q: q * d) for q in z[1:-1]]; order = np.argsort([float(r(np.array([Dm]))[0]) for r in row], kind='stable'); T = [row[i](D) for i in order]
    P = [spot(R, S, t / D) if i >= N else v3(F + (B - F) * (t / D)[:, None], R.top[i][1]) for i, t in zip(order, T)]
    for a, b, ta, tb in zip(P[:-1], P[1:], T[:-1], T[1:]):
        m = float((ta + tb).mean() / 2 / Dm)
        if (tb - ta).mean() < .35 and (b - a)[:, 1].mean() > .3: O.add(edge, quads(a[:-1], a[1:], b[1:], b[:-1])); continue
        if back and m * Dm > Dm - back[0]: O.add(back[1], quads(a[:-1], a[1:], b[1:], b[:-1])); continue
        j = min(int(np.searchsorted(z, m, 'right')) - 1, k.shape[1] - 1)
        for v, name in enumerate(TONE):
            g = k[:, j] == v
            if g.any(): O.add(name, quads(a[:-1][g], a[1:][g], b[1:][g], b[:-1][g]))


def across(O, R, S, m, w, h, f0=.02, f1=.99, sides=False):
    """Lines from the front to the back at the places S: joints (flat) or standing ribs."""
    for s in S:
        d = float(ends(R, s)[2][0]); t = sorted({f0, f1} | {q / d for q, _ in [(x if x >= 0 else d + x, 0) for x, _ in R.top] if f0 < q / d < f1}); A, B = [np.concatenate([spot(R, s + o, f, h) for f in t]) for o in (-w / 2, w / 2)]; O.add(m, quads(A[:-1], B[:-1], B[1:], A[1:]))
        if sides: O.add(m, np.concatenate([quads(X[:-1] - UP * (h + .02), X[1:] - UP * (h + .02), X[1:], X[:-1]) for X in (A, B)]))


def path(O, R, pts, m, w, h=.05, step=4.):
    """A cable or walkway along the roof through (s, f)."""
    pts = np.array(pts, float); Q = []
    for a, b in zip(pts[:-1], pts[1:]): n = max(1, int(np.ceil(np.hypot((b - a)[0], (b - a)[1] * 25) / step))); Q += [a + (b - a) * i / n for i in range(n)]
    Q = np.array(Q + [pts[-1]]); P = spot(R, Q[:, 0], Q[:, 1], h); d = np.gradient(P[:, [0, 2]], axis=0); d /= np.maximum(np.hypot(*d.T), 1e-6)[:, None]; n = np.c_[-d[:, 1], np.zeros(len(d)), d[:, 0]] * w / 2; A, B = P - n, P + n; O.add(m, quads(A[:-1], A[1:], B[1:], B[:-1]))
    if h > .06: O.add(m, np.concatenate([quads(X[:-1] - UP * h, X[1:] - UP * h, X[1:], X[:-1]) for X in (A, B)]))


def railing(O, R, pts, h=1.1, m='s_white', post=2.6):
    """Two rails on posts through (s, f)."""
    pts = np.array(pts, float); Q = []
    for a, b in zip(pts[:-1], pts[1:]): n = max(1, int(round(np.hypot((b - a)[0], (b - a)[1] * 25) / post))); Q += [a + (b - a) * i / n for i in range(n)]
    Q = np.array(Q + [pts[-1]]); P = spot(R, Q[:, 0], Q[:, 1], 0.)
    for k in (.5, 1.): O.add(m, pipe(P + UP * h * k, .025, 4))
    O.add(m, np.concatenate([post4(p, h, .025) for p in P]))
