"""near_doors.py buildings.bin terrain.bin near_edges.py OUT.npz : the street fronts of the first row round GMHBA Stadium (within 260 m).

A house's wall that looks at a street with nothing between gets its front door between two of its windows, under a small porch roof on two posts; a shop or
shed gets a glazed front with a door in it and a flat awning over the footpath. polish.py draws them as four materials. The streets are near_edges.py's."""
import re, sys
import numpy as np

b = np.fromfile(sys.argv[1], "<f4"); i = 0; B = []
while i + 1 < len(b):
    n = int(abs(b[i])); h = 4 if b[i] < 0 else 2; B.append((float(b[i + 1]), b[i + h:i + h + 2 * n].reshape(-1, 2).astype(float))); i += h + 2 * n
t = open(sys.argv[2], "rb").read(); hd = np.frombuffer(t[:32], "<f4"); N = int(hd[2]); F = np.frombuffer(t[32:32 + 2 * N * N], "<i2").reshape(N, N) / 100.
def land(x, z):
    i, j = (x + 7.57 + hd[0]) / hd[1], (hd[0] - (z - 12.33)) / hd[1]; a, c = int(i), int(j); u, v = i - a, j - c
    return F[c, a] * (1 - u) * (1 - v) + F[c, a + 1] * u * (1 - v) + F[c + 1, a] * (1 - u) * v + F[c + 1, a + 1] * u * v
src = open(sys.argv[3], encoding="utf8").read(); S = []
for s in re.findall(r"\b[A-Z]{1,2} = (\[\([^\]]*\)\])", src[src.index("# the streets"):src.index("ALL = [")]):
    s = np.array(eval(s), float); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(s, axis=0), axis=1))]; S.append(np.stack([np.interp(np.arange(0, u[-1], 1.), u, s[:, k]) for k in (0, 1)], 1))
S = np.concatenate(S); near = [(h, P) for h, P in B if np.hypot(*P.mean(0)) < 300 and abs(h) > .5]; E = np.concatenate([np.stack([P, np.roll(P, -1, 0)], 1) for _, P in near]); own = np.concatenate([[k] * len(P) for k, (_, P) in enumerate(near)])
def inside(p, k):
    """p stands in another building (a house's wing runs on into its main block)"""
    for j, (_, P) in enumerate(near):
        if j != k and np.abs(P.mean(0) - p).max() < 60:
            a, c = P, np.roll(P, -1, 0); w = (a[:, 1] > p[1]) != (c[:, 1] > p[1]); x = a[w, 0] + (p[1] - a[w, 1]) * (c[w, 0] - a[w, 0]) / (c[w, 1] - a[w, 1])
            if (x > p[0]).sum() % 2: return True
    return False
def blocked(p, q, k):
    """another building's wall between p and q"""
    a, c = E[:, 0], E[:, 1]; X = lambda o, u, v: (u[..., 0] - o[..., 0]) * (v[..., 1] - o[..., 1]) - (u[..., 1] - o[..., 1]) * (v[..., 0] - o[..., 0]); p, q = np.broadcast_to(p, a.shape), np.broadcast_to(q, a.shape)
    return bool(((X(p, q, a) * X(p, q, c) < 0) & (X(a, c, p) * X(a, c, q) < 0) & (own != k)).any())
out = dict(door=[], white=[], glass=[], awning=[]); houses = shops = 0; rng = np.random.default_rng(2)
for k, (h, P) in enumerate(near):
    if np.hypot(*P.mean(0)) > 260: continue
    ar = np.dot(P[:, 0], np.roll(P[:, 1], -1)) - np.dot(P[:, 1], np.roll(P[:, 0], -1)); best = None
    for a, c in zip(P, np.roll(P, -1, 0)):
        L = np.linalg.norm(c - a)
        if L < 5: continue
        d = (c - a) / L; o = np.array([d[1], -d[0]]) * np.sign(ar); m = (a + c) / 2 + o * .1; q = S - m; D = np.hypot(*q.T); see = q @ o / D; ok = (D < 40) & (see > .85)
        if not ok.any(): continue
        j = np.flatnonzero(ok)[np.argmin(D[ok])]
        if blocked(m, S[j], k): continue
        if any(inside(a + d * L * t + o * .4, k) for t in (.15, .35, .5, .65, .85)): continue
        if best is None or D[j] - L * .3 < best[0]: best = (D[j] - L * .3, a, d, o, L)
    if best is None: continue
    _, a, d, o, L = best; y = min(land(*p) for p in P) - .1; V = lambda u, e, z: np.array([*(a + d * u + o * e), 0])[[0, 2, 1]] + [0, y + z, 0]
    def face(m, u0, u1, z0, z1, e): p = [V(u0, e, z0), V(u1, e, z0), V(u1, e, z1), V(u0, e, z1)]; out[m] += [p[:3], [p[0], p[2], p[3]]]
    def slab(m, u0, u1, e0, e1, z0, z1):
        p = [V(u, e, z) for z in (z0, z1) for u, e in ((u0, e0), (u1, e0), (u1, e1), (u0, e1))]
        for f in ((0, 1, 2, 3), (4, 5, 6, 7), (3, 2, 6, 7), (0, 3, 7, 4), (1, 2, 6, 5)): out[m] += [[p[f[0]], p[f[1]], p[f[2]]], [p[f[0]], p[f[2]], p[f[3]]]]
    if h < 0:                                       # a house
        n = max(1, int(L / 3.4))
        if n < 2: continue
        u = L * (n // 2) / n; houses += 1; face("door", u - .45, u + .45, .12, 2.15, .05); [slab("white", s - .05, s + .05, 0, .09, .1, 2.24) for s in (u - .5, u + .5)]; slab("white", u - .55, u + .55, 0, .09, 2.15, 2.25)
        slab("awning", u - 1.2, u + 1.2, 0, 1.5, 2.45, 2.57); [slab("white", s - .06, s + .06, 1.3, 1.42, 0, 2.45) for s in (u - 1.05, u + 1.05)]; slab("white", u - 1.1, u + 1.1, 0, 1.4, -.1, .1)
    elif h >= 2.6:                                  # a shop or shed
        w = min(L - 1.2, 16.); u0 = (L - w) / 2; m = max(2, int(round(w / 2.4))); shops += 1; zt = min(2.7, h - .5); face("glass", u0, u0 + w, .4, zt, .05); s_ = np.linspace(u0, u0 + w, m + 1); [slab("white", s - .05, s + .05, 0, .11, .1, zt) for s in s_]; slab("white", u0, u0 + w, 0, .11, zt - .05, zt + .05); slab("white", u0, u0 + w, 0, .11, .3, .42)
        k_ = m // 2; face("door", s_[k_] + .5, s_[k_] + 1.6, .1, 2.2, .1)
        if h > 3.3 and np.hypot(*P.mean(0)) < 260: slab("awning", u0 - .3, u0 + w + .3, 0, 1.9, 2.95, 3.12)
np.savez(sys.argv[4], **{k: np.array(v, "f4") for k, v in out.items()}); print("street fronts: houses", houses, "shops", shops, {k: len(v) for k, v in out.items()})
