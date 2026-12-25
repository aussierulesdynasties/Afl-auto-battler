"""Optus Stadium from the street (26 Dec 2026, his "another polish pass"): the parts photos 4a, 4b and 4c (day) and 3c and 3d (night) show and the model lacked.
Runs on the finished model (finish.py, stack.py, front.py), without Blender:    np_venv python outside.py IN.glb OUT.glb
 1 The glass over the bronze is clear: the backs of the seats, the big screens' backs and the sky beside them show through it (4a).
 2 The roof trusses' street ends are white: two chords and a white panel between them, a bright triangle under each bay's end (4a, 4b).
 3 The roof's edge is a white pipe with brackets under it, not a flat slab (4c).
 4 The fabric's outer slope is its own paint, lit from the top walkway after dark (3c, 3d). These paints stand under the light the
   roof lets through (Oval3DTurf._membrane_sun), so they are darker than they read: 4a's 200, 200, 185 for the fabric, white for the steel.
 5 A hundred light strips along the planks: pale lines by day, amber after dark (3d; 4b shows them unlit).
"""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, "..")]
from glbkit import Kit, box, pipe, quad
import front as F, shape as SH

EDGE = SH.edge_z(F.TH); _o = np.argsort(F.TH % (2 * np.pi)); _th = (F.TH % (2 * np.pi))[_o]


def loc(P):
    """Station round the wall, and metres out from the roof's edge."""
    th = np.arctan2(-P[:, 2] - SH.OC[1], P[:, 0] - SH.OC[0]) % (2 * np.pi); i = _o[np.searchsorted(_th, th) % F.N]; return i, ((np.c_[P[:, 0], -P[:, 2]] - F.EP[i]) * F.EN[i]).sum(1)


def at(i, d, y): i = np.asarray(i) % F.N; return np.stack([F.EP[i][..., 0] + d * F.EN[i][..., 0], np.broadcast_to(y, i.shape), -(F.EP[i][..., 1] + d * F.EN[i][..., 1])], -1)


def build(k):
    # 0 the roof's edge runs level with the pipe (it hung 0.4 to 2.4 m under it from bay to bay: sky showed between them)
    P = np.concatenate([p.V.reshape(-1, 3) for p in k.find("optus", "roof")]); i, d = loc(P); q = d > -.6; R = np.full(F.N, -9.); np.maximum.at(R, i[q], P[q, 1] - EDGE[i[q]]); g = np.flatnonzero(R > -5)
    R = np.interp(np.arange(F.N), g, R[g], period=F.N); w = np.exp(-.5 * (np.arange(-6, 7) / 3.) ** 2); R = np.convolve(np.r_[R[-6:], R, R[:6]], w / w.sum(), "valid"); print("the roof's edge was", R.min().round(2), "to", R.max().round(2))

    def lift(V): i, d = loc(V); V[:, 1] += (-.3 - R[i]) * np.clip(1 + d / 9.0, 0, 1); return V
    for m in ("roof", "membrane_lit_under"): k.bend("optus", m, lift)
    # 1 the clear glass
    k.clone("glass", "glass_top", baseColorFactor=[.38, .48, .54, .68], roughnessFactor=.12, alphaMode="BLEND", doubleSided=False)
    print("clear glass", k.move("optus", "glass", lambda c: (lambda i, d: c[:, 1] > F.HB[i] - .6)(*loc(c)), "glass_top"))
    # 2 the trusses' street ends
    for m, c in (("membrane_lit_box", (152, 162, 167)), ("membrane_lit_panel", (160, 170, 176)), ("membrane_lit_lattice", (146, 155, 160))):
        k.paint(m + "_street", c, .6); print(m, k.move("portals", m, lambda c: loc(c)[1] > -13.0, m + "_street"))
    p = k.find("portals", "strut")[0]; i, d = loc(p.V.reshape(-1, 3)); r = (p.V.reshape(-1, 3)[:, 1] - EDGE[i]).reshape(-1, 3); d = d.reshape(-1, 3); go = ((d > -4.2) & (r > -3.4)).any(1) & (d.min(1) > -14) & p.keep; p.keep &= ~go; print("posts across the triangles out", go.sum())
    n = np.array([F.EN[:, 0], 0 * F.TH, -F.EN[:, 1]]).T; T = []
    for i in range(0, F.N, 16):      # the white columns behind the glass, the trusses' legs standing on them (4a, 4c)
        T.append(pipe(np.stack([at(i, -11.7, 33.6), at(i, -11.7, F.HB[i] - 2.0)]), .3, 10))
    k.paint("truss_post", (222, 225, 222), .55); k.add("truss_post", np.concatenate(T))
    # 3 the edge
    k.drop("optus", "fascia"); k.paint("edge_pipe", (232, 233, 230), .45); k.paint("edge_back", (150, 152, 150), .7); S = np.arange(0, F.N, 2)
    k.add("edge_pipe", pipe(at(S, -.22, EDGE[S] + .02), .27, 8, True)); k.add("edge_pipe", pipe(at(S, -.2, EDGE[S] - .84), .13, 6, True))
    a, b = at(S, -.36, EDGE[S] + .1), at(S, -.36, EDGE[S] - 1.05); A, B = np.roll(a, -1, 0), np.roll(b, -1, 0); k.add("edge_back", np.concatenate([np.stack([a, b, B], 1), np.stack([a, B, A], 1)])); T = []
    for i in range(0, F.N, 2):      # a bracket every 2.1 m
        n = np.array([F.EN[i][0], 0, -F.EN[i][1]]); t = np.array([-F.EN[i][1], 0, -F.EN[i][0]]); T.append(box(at(i, -.2, EDGE[i] - .42), n * .13, [0, .36, 0], t * .035))
    k.add("edge_pipe", np.concatenate(T))
    head = EDGE - 4.4; T = [pipe(np.stack([F.FP(i, head[i], -.12), at(i, -.35, EDGE[i] - .75)]), [.36, .22], 10) for i in range(0, F.N, 16)]; k.add("facade_column", np.concatenate(T))      # the posts over the glass, wider at the foot
    T = []
    for i in range(0, F.N, 16):      # the truss's flat end plate behind the pipe: sky showed in the fabric's corner beside it
        t = np.array([-F.EN[i][1], 0, -F.EN[i][0]]); a, b = at(i, -.3, EDGE[i] - .62), at(i, -4.2, EDGE[i] - 1.35); T += [quad(a - t * 1.5, a + t * 1.5, b + t * 1.9, b - t * 1.9)]
    k.add("membrane_lit_panel_street", np.concatenate(T))
    # 4 the outer slope
    k.paint("membrane_lit_rim", (139, 148, 151), .9); print("outer slope", k.move("optus", "membrane_lit_under", lambda c: loc(c)[1] > -9.0, "membrane_lit_rim"))
    # 5 the light strips
    rng = np.random.default_rng(3); P = np.concatenate([p.V[p.keep].mean(1) for p in k.find("optus", "sign_a")]); si, _ = loc(P); taken = np.zeros((F.N, 80), bool)
    taken[si, np.clip((P[:, 1] * 2).astype(int), 0, 79)] = True; done = []; V = []
    for _ in range(6000):
        i = int(rng.integers(F.N)); y = .5 * int(rng.integers(2 * 8, 2 * 33)) + .25; w = int(rng.integers(5, 9)); j = (i + np.arange(-1, w + 2)) % F.N; h = int(y * 2)
        if y > F.HB[j].min() - 1.0 or y < F.FOOT[j].max() + 1.5 or abs(((F.ANG[i] + 180) % 360) - 180) > 150: continue
        if (F.EAST[j] > 0).any() and y < 21: continue
        if taken[j][:, max(0, h - 2):h + 3].any() or any(min(abs(i - a), F.N - abs(i - a)) < 13 and abs(y - b) < 2.6 for a, b in done): continue
        done.append((i, y)); q = (i + np.arange(w)) % F.N; lo, hi = F.FP(q, y - .07, .3), F.FP(q, y + .07, .3); bk, bh = F.FP(q, y - .07, .05), F.FP(q, y + .07, .05)
        for a, b in ((lo, hi), (hi, bh), (bk, lo)): V += [[a[n], a[n + 1], b[n + 1]] for n in range(w - 1)] + [[a[n], b[n + 1], b[n]] for n in range(w - 1)]
        if len(done) == 104: break
    k.paint("optus_strip", (196, 194, 188), .6); k.add("optus_strip", np.array(V)); print("light strips", len(done))


if __name__ == "__main__":
    k = Kit(sys.argv[1]); build(k); k.save(sys.argv[2])
