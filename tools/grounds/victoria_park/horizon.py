"""Victoria Park's far land and city: Melbourne is already in the game round the MCG (2.7 km south-south-west) and Marvel (4.8 km west-south-west), so their
horizons are moved to where they stand from here, each filling the square the other leaves empty, and the land from 1 km to 6 km is laid new, on the
survey's heights, in the same satellite colours, with rows of houses from Overture's footprints where neither horizon has any.
    python horizon.py OUTDIR [MCG_HORIZON.glb MARVEL_HORIZON.glb [OVERTURE.json ...]]"""
import io, json, math, os, sys
import numpy as np
from PIL import Image
from scipy.interpolate import LinearNDInterpolator
HERE = os.path.dirname(os.path.abspath(__file__)); G = os.path.dirname(HERE); sys.path[:0] = [G, os.path.join(G, "backdrop"), os.path.join(G, "terrain")]
from glbkit import Kit
from glbkit import Prim
LAT, LON = -37.7981, 144.9965; p = math.radians(-37.81); MLA = 111132.92 - 559.82 * math.cos(2 * p) + 1.175 * math.cos(4 * p); MLO = 111412.84 * math.cos(p) - 93.5 * math.cos(3 * p)
R0, R1 = 1016.0, 6000.0


def survey():
    import struct
    b = open(os.path.join(G, "..", "..", "assets", "grounds", "victoria_park", "terrain.bin"), "rb").read(); h = struct.unpack("<8f", b[:32]); n, m = int(h[2]), int(h[5]); A = np.frombuffer(b, "<i2", n * n, 32).reshape(n, n) / 100.; B = np.frombuffer(b, "<i2", m * m, 32 + 2 * n * n).reshape(m, m) / 100.
    def at(x, z):
        def s(H, half, st): u, v = np.clip((x + half) / st, 0, len(H) - 1.001), np.clip((-z + half) / st, 0, len(H) - 1.001); i, j = u.astype(int), v.astype(int); a, c = u - i, v - j; return H[j, i] * (1 - a) * (1 - c) + H[j, i + 1] * a * (1 - c) + H[j + 1, i] * (1 - a) * c + H[j + 1, i + 1] * a * c
        x, z = np.asarray(x, float) - 18.4, np.asarray(z, float) - 17.4; f = np.maximum(abs(x), abs(z)); return np.where(f < h[0], s(A, h[0], h[1]), s(B, h[3], h[4]))
    return at, h[3]


def image(k, mat):
    m = next(m for m in k.j["materials"] if m["name"] == mat); t = k.j["textures"][m["pbrMetallicRoughness"]["baseColorTexture"]["index"]]; return np.asarray(Image.open(io.BytesIO(bytes(k.raw(k.j["images"][t["source"]]["bufferView"])))).convert("RGB")).astype("f4")


def uvfit(k, node):
    p = max(k.find(node), key=lambda p: len(p.V)); t = k.acc(p.src["attributes"]["TEXCOORD_0"])[p.T.ravel()].astype(float); V = p.V.reshape(-1, 3); return np.linalg.lstsq(np.c_[V[:, 0], V[:, 2], np.ones(len(V))], t, rcond=None)[0]


def take(k, o, p, keep, d, node):      # a primitive of another glb, moved
    a = {}
    for name, i in p.src["attributes"].items():
        q = o.acc(i); c = dict(o.j["accessors"][i])
        if name == "POSITION": q = (q.astype(float) @ p.M[:3, :3].T + p.M[:3, 3] + d).astype("<f4"); c = dict(componentType=5126, type="VEC3")
        b = np.ascontiguousarray(q).tobytes(); k.b = bytes(k.b) + b"\0" * (-len(k.b) % 4); k.j["bufferViews"].append(dict(buffer=0, byteOffset=len(k.b), byteLength=len(b))); k.b += b; c.pop("byteOffset", None); c.update(bufferView=len(k.j["bufferViews"]) - 1, count=len(q)); k.j["accessors"].append(c); a[name] = len(k.j["accessors"]) - 1
    k.j["meshes"].append(dict(name=node, primitives=[])); k.j["nodes"].append(dict(name=node, mesh=len(k.j["meshes"]) - 1)); k.j["scenes"][k.j.get("scene", 0)]["nodes"].append(len(k.j["nodes"]) - 1)
    r = Prim(); r.key = (len(k.j["meshes"]) - 1, 0); r.node, r.mat, r.M, r.T, r.V, r.keep = node, p.mat, np.eye(4), p.T, p.V + d, keep; r.src = dict(attributes=a, material=next(i for i, m in enumerate(k.j["materials"]) if m["name"] == p.mat), mode=4); k.prims.append(r)


def rows(files, h, there, k):
    """The houses between 1 and 2.6 km that neither horizon carries: every row one block, its height the middle of its houses' (the shader gives each house its own roof)."""
    import shapely; from shapely import wkt
    G, H, seen = [], [], set()
    for f in files:
        for o in json.load(open(f)):
            if o["id"] in seen: continue
            seen.add(o["id"]); g = shapely.transform(wkt.loads(o["wkt"]), lambda c: np.c_[(c[:, 0] - LON) * MLO, -(c[:, 1] - LAT) * MLA]).buffer(0); c = g.centroid
            if g.area < 40 or not 1022 < math.hypot(c.x, c.y) < 2600 or there(c.x, c.y): continue
            G.append(g); H.append(o["height"] or (o["num_floors"] * 3.3 + 1 if o["num_floors"] else 5.2 if g.area < 700 else 7.5))
    G, H = np.array(G, object), np.array(H); tall = H > 14; low = shapely.get_parts(shapely.union_all(shapely.buffer(G[~tall], 1.6, join_style="mitre")).buffer(-1.6, join_style="mitre").simplify(1.6)); low = low[shapely.area(low) > 60]
    T = shapely.STRtree(G); hh = np.array([np.median(H[T.query(q, "intersects")]) for q in low]); n = 0
    for polys, hs, mat in ((low, hh, .125), (np.concatenate([shapely.get_parts(g) for g in G[tall]] or [[]]), np.concatenate([[v] * len(shapely.get_parts(g)) for g, v in zip(G[tall], H[tall])] or [[]]), .5)):
        V, U, C = [], [], []
        for q, y in zip(polys, hs):
            P = np.array(q.exterior.coords)[:-1]; P = P if q.exterior.is_ccw else P[::-1]; Z = h(P[:, 0], P[:, 1]).min() - .3; y = Z + y + .3; L = 0; tone = .72 + .16 * (hash((round(P[0, 0]), round(P[0, 1]))) % 97) / 97 if mat < .2 else .55 + .15 * (len(V) % 7) / 7
            for a, b in zip(P, np.roll(P, -1, 0)):
                w = float(np.hypot(*(b - a))); A, B, D, E = [a[0], Z, a[1]], [b[0], Z, b[1]], [b[0], y, b[1]], [a[0], y, a[1]]; V += [[A, D, B], [A, E, D]]; U += [[[L, 0], [L + w, y - Z], [L + w, 0]], [[L, 0], [L, y - Z], [L + w, y - Z]]]; C += [tone * .92] * 2; L += w
            for t in shapely.get_parts(shapely.constrained_delaunay_triangles(q)):
                c = np.array(t.exterior.coords)[:3]; c = c if t.exterior.is_ccw else c[::-1]; V.append([[p[0], y, p[1]] for p in c[::-1]]); U.append([[0, -1]] * 3); C.append(tone)
        if not V: continue
        V, U = np.array(V), np.array(U); N = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9); m = len(V) * 3; C = np.c_[np.repeat(np.array(C)[:, None], 3, 1), np.full(len(C), mat)].repeat(3, 0).astype("<f4"); n += len(V)
        raw_add(k, "city_far_low_v" if mat < .2 else "city_far_v", "city_towers", V.reshape(-1, 3), N.repeat(3, 0), U.reshape(-1, 2), C)
    print("houses laid new", len(low), "rows,", int(tall.sum()), "taller,", n, "triangles")


def raw_add(k, node, mat, P, N, U, C):      # corners with colour and its fourth part (the kind of wall), which Kit.add has no room for
    def put(A, typ, mm=False):
        A = np.ascontiguousarray(A.astype("<f4")); k.b = bytes(k.b) + b"\0" * (-len(k.b) % 4); k.j["bufferViews"].append(dict(buffer=0, byteOffset=len(k.b), byteLength=A.nbytes)); k.b += A.tobytes(); k.j["accessors"].append(dict(bufferView=len(k.j["bufferViews"]) - 1, componentType=5126, count=len(A), type=typ)); return len(k.j["accessors"]) - 1
    _, a, inv = np.unique(np.round(np.c_[P, N, U, C], 3), axis=0, return_index=True, return_inverse=True); at = dict(POSITION=put(P[a], "VEC3"), NORMAL=put(N[a], "VEC3"), TEXCOORD_0=put(U[a], "VEC2"), COLOR_0=put(C[a], "VEC4")); k.j["meshes"].append(dict(name=node, primitives=[])); k.j["nodes"].append(dict(name=node, mesh=len(k.j["meshes"]) - 1)); k.j["scenes"][k.j.get("scene", 0)]["nodes"].append(len(k.j["nodes"]) - 1)
    r = Prim(); r.key = (len(k.j["meshes"]) - 1, 0); r.node, r.mat, r.M, r.T, r.V = node, mat, np.eye(4), inv.ravel().reshape(-1, 3), P.reshape(-1, 3, 3); r.keep = np.ones(len(r.T), bool); r.src = dict(attributes=at, material=next(i for i, m in enumerate(k.j["materials"]) if m["name"] == mat), mode=4); k.prims.append(r)


def main():
    out = sys.argv[1]; fm = sys.argv[2] if len(sys.argv) > 2 else os.path.join(G, "../../assets/grounds/mcg/mcg_horizon.glb"); fv = sys.argv[3] if len(sys.argv) > 3 else os.path.join(G, "../../assets/grounds/marvel/marvel_horizon.glb")
    t = json.load(open(os.path.join(G, "terrain", "grounds.json"))); off = lambda s: np.array([(t[s]["lon"] - LON) * MLO, 0, -(t[s]["lat"] - LAT) * MLA]); dm, dv = off("mcg"), off("marvel"); print("MCG", dm.round(), "Marvel", dv.round())
    h, reach = survey(); k, v = Kit(fm), Kit(fv)
    for q, d in ((k, dm), (v, dv)):      # each one's own zero: the difference of the two surveys where both reach
        P = np.concatenate([p.V.reshape(-1, 3) for p in q.find("terrain_land_a")]) + d; s = np.abs(P[:, [0, 2]]).max(1) < reach - 50; e = h(P[s, 0], P[s, 2]) - P[s, 1]; d[1] = np.median(e); print("floor", d.round(2), "spread", np.percentile(e, [10, 50, 90]).round(2), s.sum())
    A = image(k, "horizon_land_a"); B = image(k, "horizon_land_b"); Ma, Mb = uvfit(k, "terrain_land_a_4"), uvfit(k, "terrain_land_b_4"); low = lambda q: np.concatenate([p.V.reshape(-1, 3) for p in q.find("terrain_land_")])
    # heights past the survey: the two horizons' own land
    P = low(k) + dm; P = P[np.hypot(P[:, 0], P[:, 2]) < 12000]; far = LinearNDInterpolator(P[:, [0, 2]], P[:, 1])
    k.bend("", "", lambda V: V + dm); mid = lambda c: np.hypot(c[:, 0], c[:, 2]); hole = lambda c: (np.abs(c[:, 0] - dm[0]) < 1500) & (np.abs(c[:, 2] - dm[2]) < 1500)
    k.drop("terrain_land_a", ""); k.drop("terrain_land_b", "", lambda c: mid(c) < R1 - 500)
    k.bend("terrain_land_b", "", lambda V: V - np.c_[np.zeros(len(V)), 9.0 * (np.hypot(V[:, 0], V[:, 2]) < R1 + 500), np.zeros(len(V))])
    n = k.drop("city_far", "", lambda c: mid(c) < 1030), k.drop("trees_far", "", lambda c: (mid(c) < 1030) | (mid(c) > 4300)), k.drop("city_far_low", "", lambda c: mid(c) > 4600); print("dropped", n)
    m = 0
    for p in v.find("city_far") + v.find("trees_far"):
        c = p.V.mean(1) + dv; g = hole(c) & (mid(c) > 1030)
        if g.any(): take(k, v, p, g, dv, p.node + "_w"); m += int(g.sum())
    print("from Marvel's", m)
    if len(sys.argv) > 4:      # a 25 m grid of where a horizon already has houses
        O = np.zeros((240, 240), bool); c = np.concatenate([p.V.mean(1)[p.keep] for p in k.find("city_far")]); i = ((c[:, [0, 2]] + 3000) / 25).astype(int); i = i[((i >= 0) & (i < 240)).all(1)]; O[i[:, 1], i[:, 0]] = 1
        from scipy import ndimage; O = ndimage.binary_closing(ndimage.binary_dilation(O, iterations=2), iterations=3); rows(sys.argv[4:], h, lambda x, z: O[int((z + 3000) / 25), int((x + 3000) / 25)], k)
    # the new land: rings from the surroundings map's edge to 6 km
    r = [R0]
    while r[-1] < R1: r.append(min(R1, r[-1] * 1.022 + 6))
    a = np.arange(361) * 2 * np.pi / 360; Rr, Aa = np.meshgrid(r, a, indexing="ij"); X, Z = Rr * np.cos(Aa), Rr * np.sin(Aa); Y = h(X, Z); f = far(X, Z); w = np.clip((np.maximum(abs(X), abs(Z)) - (reach - 700)) / 600, 0, 1); Y = Y * (1 - w) + np.where(np.isnan(f), Y, f) * w - .03; Y[0] -= .6
    S = 2048; c = (np.arange(S) + .5) / S * 2 * R1 - R1; x, z = np.meshgrid(c, c); import cv2
    def pick(I, M): q = np.stack([x - dm[0], z - dm[2], np.ones_like(x)], -1) @ M; return cv2.remap(I, (q[..., 0] * I.shape[1] - .5).astype("f4"), (q[..., 1] * I.shape[0] - .5).astype("f4"), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE), q
    a_, q = pick(A, Ma); b_, _ = pick(B, Mb); e = np.minimum(np.minimum(q[..., 0], 1 - q[..., 0]), np.minimum(q[..., 1], 1 - q[..., 1])); w = np.clip(e / .04, 0, 1)[..., None]; T = a_ * w + b_ * (1 - w); T = T * (1 + .36 * np.clip((3200 - np.hypot(x, z)) / 2000, 0, 1) ** 1.5)[..., None]; T = Image.fromarray(np.clip(T, 0, 255).astype("u1")); T.save(os.path.join(out, "far_map.png")); f = io.BytesIO(); T.save(f, "PNG", optimize=True)
    k.paint("horizon_land_v", rough=1., tex=f.getvalue()); V = np.stack([X, Y, Z], -1); U = np.stack([X, Z], -1) / (2 * R1) + .5; q = lambda W: np.concatenate([np.stack([W[:-1, :-1], W[1:, :-1], W[1:, 1:]], 2), np.stack([W[:-1, :-1], W[1:, 1:], W[:-1, 1:]], 2)]).reshape(-1, 3, W.shape[-1])
    TV, TU = q(V), q(U); up = np.cross(TV[:, 1] - TV[:, 0], TV[:, 2] - TV[:, 0])[:, 1] < 0; TV[up] = TV[up][:, ::-1]; TU[up] = TU[up][:, ::-1]; k.add("horizon_land_v", TV, TU, "terrain_land_v")
    k.save(os.path.join(out, "victoria_park_horizon.glb"))


if __name__ == "__main__": main()
