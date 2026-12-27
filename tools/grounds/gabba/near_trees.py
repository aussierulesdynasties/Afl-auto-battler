"""The trees that stand close enough to the Gabba to be seen leaf by leaf: the figs by gates 7 and 9, the street trees by the road.

The town's shared crown (GroundModels._crown_mesh) is made to be seen across a street or from the air; at 15 m it reads as
stone. These are cards of small leaves over a dark heart, on a trunk with limbs, in gabba_land.glb (its node is named land_*,
so it is lit as the open ground is; its paints end _leaf, so they take the game's leaf look). land.py builds them; around.py
leaves the same trees out of trees.bin. Places, heights and widths: the 2025 straight-down photo and the street photos.
"""
import io
import numpy as np
from PIL import Image, ImageDraw

# x, z, height, crown radius, how far up the crown starts (0-1), metres
NEAR = ((126.5, -73.5, 16.5, 7.6, .3), (131., -96.8, 11.3, 4.2, .25), (106.8, -103.7, 14.2, 7., .27), (152.8, -70.6, 14.4, 7.2, .27), (140.5, -94.9, 6.5, 2.2, .3), (148., -94.4, 7., 2.4, .3), (152.4, -92.8, 6., 2.1, .3),
        (104.6, 109.6, 13.5, 6.6, .27), (115.7, 111.4, 15.5, 7.6, .27), (125.6, 109.4, 12.5, 6.6, .27), (100.4, 77.8, 13.2, 7., .27), (88., 104.9, 9.3, 2.7, .25), (77.3, 133.6, 10., 2.5, .1), (83.6, 135., 6., 1.8, .06), (37.5, 128., 7.5, 3.8, .28))      # trunks behind the kerb; their crowns hang over the road, as in the photo from above


def sheet(n=512):
    """Four sprays of leaves, dark to light, cut out: the two dark ones hang low and inside the crown."""
    r = np.random.RandomState(4); im = Image.new("RGBA", (2 * n, 2 * n), (52, 64, 34, 0))
    for c, (base, s) in enumerate((((40, 52, 27), .8), ((54, 68, 34), 1.), ((68, 83, 41), 1.), ((84, 98, 50), .95))):
        t = Image.new("RGBA", (n * 2, n * 2), base + (0,)); d = ImageDraw.Draw(t); k = n * 2
        for j in range(26):      # twigs from the middle, leaves in pairs along each, the lit ones drawn last
            a = j * 2.39996 + r.rand() * .5; L = k * (.22 + .27 * r.rand()); p = np.array([k / 2, k / 2]) + r.rand(2) * k * .06 - k * .03; v = np.array([np.cos(a), np.sin(a)]); bend = r.rand() * .9 - .45
            for i in range(16):
                u = (i + 1) / 16; w = a + bend * u; q = p + np.array([np.cos(w), np.sin(w)]) * L * u
                for g in (-1, 1):
                    b = w + g * (.75 + r.rand() * .5); l = k * (.036 + .018 * r.rand()) * s; e = np.array([np.cos(b), np.sin(b)]); f = np.array([-e[1], e[0]]) * l * .36; f0 = np.clip(np.array(base) * (.62 + .62 * r.rand()) + r.randint(-5, 6, 3), 0, 255).astype(int)
                    d.polygon([tuple(q), tuple(q + e * l * .5 + f), tuple(q + e * l * 1.7), tuple(q + e * l * .5 - f)], fill=tuple(f0) + (255,)); d.polygon([tuple(q), tuple(q + e * l * .5 + f), tuple(q + e * l * 1.7)], fill=tuple(np.minimum(f0 * 1.16, 255).astype(int)) + (255,))
        im.paste(t.resize((n, n), Image.LANCZOS), ((c % 2) * n, (c // 2) * n))
    a = np.array(im); a[..., 3] = np.where(a[..., 3] > 90, 255, 0); f = io.BytesIO(); Image.fromarray(a).save(f, "PNG"); return f.getvalue()


def ico():
    t = (1 + 5 ** .5) / 2; v = np.array([(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)], float); v /= np.linalg.norm(v[0])
    f = np.array([0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]).reshape(-1, 3); return v, f


def unit(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def limb(a, b, r0, r1, n=7):
    a, b = np.asarray(a, float), np.asarray(b, float); d = unit(b - a); s = unit(np.cross(d, [1., 0, 0] if abs(d[0]) < .8 else [0, 0, 1.])); u = np.cross(d, s); t = np.linspace(0, 2 * np.pi, n + 1); K = np.cos(t)[:, None] * s + np.sin(t)[:, None] * u; V = []; M = []
    for i in range(n): p, q, x, y = a + K[i] * r0, a + K[i + 1] * r0, b + K[i + 1] * r1, b + K[i] * r1; V += [(p, q, x), (p, x, y)]; M += [(K[i], K[i + 1], K[i + 1]), (K[i], K[i + 1], K[i])]
    return np.array(V), np.array(M)


def tree(x, z, h, R, lo, y0, seed):
    """-> {paint: (corners, normals, uv)}"""
    r = np.random.RandomState(seed); hb = h * lo; ry = (h - hb) / 2; c = np.array([x, y0 + hb + ry, z]); S = np.array([R, ry, R]); nb = int(9 + R * 2); out = {"fig_leaf": [], "figheart_leaf": [], "fig_trunk": []}
    i = np.arange(nb); y = .92 - (1.62 if lo > .12 else 1.86) * (i + .5) / nb; a = i * 2.39996 + r.rand() * 6; o = np.sqrt(1 - y * y); B = np.stack([np.cos(a) * o, y, np.sin(a) * o], -1) * S * r.uniform(.55, .78, (nb, 1)) + c; bs = r.uniform(.36, .5, nb) * min(R, ry * 1.15); B = np.vstack([B, c[None]]); bs = np.r_[bs, min(R, ry) * .62]
    v, f = ico()
    for q, s in zip(B, bs):      # a small dark heart in each clump, behind the inner leaves
        V = q + v * s * (.42 if R > 5 else .3) * r.uniform(.85, 1.1, (12, 1)); T = V[f]; n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); flip = (n * (T.mean(1) - q)).sum(1) < 0; T[flip] = T[flip][:, ::-1]; out["figheart_leaf"].append((T, unit(T - q), np.zeros((20, 3, 2))))
    want = int(np.clip(20 * R * ry, 230, 860)); size = .95 + .13 * R; C = []
    while len(C) < want:
        k = r.randint(nb); d = unit(r.normal(size=3)); p = B[k] + d * bs[k] * r.uniform(.86, 1.16)
        if (np.linalg.norm(B - p, axis=1) < bs * .8).any() or p[1] < y0 + hb * .72: continue
        C.append((p, d))
    outer = len(C)
    while len(C) < int(want * 1.45):      # the inner leaves, half way in: what a gap between two clumps shows
        k = r.randint(nb + 1); d = unit(r.normal(size=3)); C.append((B[k] + d * bs[k] * r.uniform(.45, .68), d))
    P, D = (np.array(q) for q in zip(*C)); O = unit((P - c) / S); face = unit(D + r.normal(size=D.shape) * .45); s = unit(np.cross(face, r.normal(size=D.shape))); u = np.cross(face, s); w = size * r.uniform(.72, 1.15, (len(P), 1)) / 2; soft = unit(D * .55 + O * .6 + [0, .12, 0])
    g = (P[:, 1] - (y0 + hb)) / (2 * ry) + r.normal(size=len(P)) * .16 + (O * D).sum(1) * .16; cell = np.digitize(g, (.2, .5, .82)); cell[outer:] = np.minimum(cell[outer:], 1); q = [P - s * w - u * w, P + s * w - u * w, P + s * w + u * w, P - s * w + u * w]; uv0 = np.stack([(cell % 2) * .5, (cell // 2) * .5], -1); uv = [uv0 + np.array(e) * .494 + .003 for e in ((0, 0), (1, 0), (1, 1), (0, 1))]
    for side in (1, -1):      # both faces, each with a normal on its own side: the far side of a crown seen through a gap is dark
        n = soft - 2 * np.minimum((soft * face * side).sum(1), 0)[:, None] * face * side; n = unit(n + face * side * .05)
        for t in ((0, 1, 2), (0, 2, 3)):
            t = t if side > 0 else t[::-1]; out["fig_leaf"].append((np.stack([q[j] for j in t], 1), np.repeat(n[:, None], 3, 1), np.stack([uv[j] for j in t], 1)))
    tr = .011 * h + .045 * R; fork = np.array([x, y0 + hb * .8, z]); out["fig_trunk"] += [(*limb((x, y0 - .3, z), (x, y0 + hb * .16, z), tr * 1.55, tr, 9), None), (*limb((x, y0 + hb * .16, z), fork, tr, tr * .82, 9), None)]
    for k in np.argsort(B[:-1, 1])[:: max(1, nb // 6)][:6]: e = fork + (B[k] - fork) * .8; m = fork + (e - fork) * .5 + [0, -.05 * h, 0]; out["fig_trunk"] += [(*limb(fork, m, tr * .6, tr * .38, 6), None), (*limb(m, e, tr * .38, tr * .14, 6), None)]
    fin = {}
    for m, L in out.items():
        V, M = np.concatenate([q[0] for q in L]), np.concatenate([q[1] for q in L]); U = np.concatenate([np.zeros((len(q[0]), 3, 2)) if q[2] is None else q[2] for q in L]); n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); f_ = (n * M.sum(1)).sum(1) < 0; V[f_], M[f_], U[f_] = V[f_][:, ::-1], M[f_][:, ::-1], U[f_][:, ::-1]; fin[m] = (V, M, U)
    return fin


def plant(k, ground):
    """Every tree of NEAR into the kit k."""
    k.paint("fig_leaf", (255, 255, 255), 1., tex=sheet(), cut=True); k.paint("figheart_leaf", (24, 31, 16), 1.); k.paint("fig_trunk", (74, 66, 56), 1.); n = 0
    for m in k.j["materials"]:
        if m["name"].startswith("fig"): m["doubleSided"] = False      # each card has a face each way
    for i, (x, z, h, R, lo) in enumerate(NEAR):
        for m, (V, M, U) in tree(x, z, h, R, lo, max(float(ground(x, z)), 0.), i + 3).items(): k.new.setdefault(("land_trees", m, False), []).append((V, M, U, None)); n += len(V)
    print("trees near the ground", len(NEAR), "triangles", n)
