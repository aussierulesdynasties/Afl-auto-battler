"""The Melbourne Star, the observation wheel at Waterfront City, 1 km north-west of Marvel Stadium (#2347).

    python3 tools/grounds/marvel/star.py          (writes assets/grounds/marvel/star.glb)

Why. The background scene had only the wheel's round base: no wheel. It stands right on the ring's 1,024 m circle, on
the skyline of the broadcast cameras that look north-west.

What it is, from the references (Wikipedia, Arup's project page, photos on Wikimedia Commons 2013-2026, Bing and Esri
aerials):
- 120 m tall; the wheel 110 m across the cabins; 21 cabins, each 5.7 m long (along the axle) and 3.7 m high, glass
  floor to ceiling with white ends.
- A box-truss rim: two rings in front, two behind, braced, the cabins outside it.
- Seven spokes in the seven-pointed Federation star: each point a lattice arm from both ends of the hub to the rim
  (Arup's "3-dimensional diamond spoke"), and the star's edges from each point in to a vertex between the arms.
- Six legs, three from each end of the axle, fanned along the wheel and splayed out from it (Bing, near straight down).
- Painted white steel.
Where: the wheel's plane runs on bearing 71 degrees, the hub over (-884, -506) in the model frame (Bing aerial).
"""
import json
import math
import os
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "backdrop"))
import reland  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "..", "assets", "grounds", "marvel", "star.glb")
CX, CZ = -884.0, -506.0     # the hub, in plan (model frame: x east, z south)
BEARING = 71.0              # the wheel's plane, degrees from north
HUB_Y = 63.0                # the hub over the ground: the top cabin's top at 120 m
R_IN, R_OUT = 48.0, 51.5    # the rim's inner and outer rings
RIM_V = 2.2                 # the rim's front and back rings, either side of the middle
R_CAB = 55.2                # the cabins' middles: 110 m across
N_CAB = 21
CAB_LEN, CAB_H, CAB_W = 5.7, 3.9, 4.0   # 5.7 by 3.7 (Wikipedia) plus the frame; round end-on (photos)
N_RIM = 84                  # rim panels: four per cabin
HUB_R, HUB_V = 3.2, 6.0     # the hub drum
AXLE_V = 7.5                # the legs meet the axle here
STAR_IN = 0.56              # the star's inner vertices, as a share of R_IN
FEET = [(41.0, 27.0), (0.0, 27.0), (-45.0, 27.0)]   # (along the wheel, out from it) m, each side
WHITE = (0.72, 0.71, 0.66)  # painted steel (linear)
GLASS = (0.55, 0.58, 0.5)   # tinted glass: reads light grey-green, silvery, against the sky in the photos (0.3 read dark on the PC, check 7)
LAND = reland.Land("marvel")


class Mesh:
    def __init__(self, rgb, rough, metal=0.0):
        self.rgb, self.rough, self.metal, self.P, self.N, self.I = rgb, rough, metal, [], [], []
        self.C = []   # optional per-vertex colours (linear); when given, every vertex has one
        self.UV = []  # optional texture coordinates, with `image` (PNG bytes, tiled)
        self.image = None

    def tri(self, a, b, c, n, col=None, uv=None):
        """A triangle facing n (written counter-clockwise seen from n's side), optionally in its own colour."""
        a, b, c = map(np.asarray, (a, b, c))
        if np.dot(np.cross(b - a, c - a), n) < 0:
            b, c = c, b
            if uv is not None:
                uv = [uv[0], uv[2], uv[1]]
        if uv is not None:
            self.UV += list(uv)
        k = len(self.P)
        self.P += [a, b, c]
        self.N += [n] * 3
        self.I += [k, k + 1, k + 2]
        if col is not None:
            self.C += [col] * 3

    def quad(self, a, b, c, d, out):
        """A flat quad a b c d (in order round it), facing away from the point `out` is measured from."""
        a, b, c, d = map(np.asarray, (a, b, c, d))
        n = np.cross(c - a, d - b)
        ln = np.linalg.norm(n)
        if ln < 1e-9:
            return
        n = n / ln
        if np.dot(n, (a + b + c + d) / 4 - out) < 0:
            n = -n
        self.tri(a, b, c, n)
        self.tri(a, c, d, n)

    def member(self, p, q, w, h=None):
        """A square steel member from p to q, w by h (h along the up of its cross-section), its ends left open."""
        p, q = np.asarray(p, float), np.asarray(q, float)
        ax = q - p
        L = np.linalg.norm(ax)
        if L < 1e-6:
            return
        ax /= L
        ref = np.array([0.0, 1.0, 0.0]) if abs(ax[1]) < 0.9 else np.array([1.0, 0.0, 0.0])
        s = np.cross(ax, ref)
        s /= np.linalg.norm(s)
        t = np.cross(s, ax)
        h = w if h is None else h
        cs = [s * w / 2 + t * h / 2, -s * w / 2 + t * h / 2, -s * w / 2 - t * h / 2, s * w / 2 - t * h / 2]
        mid = (p + q) / 2
        for i in range(4):
            j = (i + 1) % 4
            self.quad(p + cs[i], q + cs[i], q + cs[j], p + cs[j], mid)


def frame():
    b = math.radians(BEARING)
    u = np.array([math.sin(b), 0.0, -math.cos(b)])   # along the wheel
    v = np.array([math.cos(b), 0.0, math.sin(b)])    # along the axle
    g = float(LAND.height(np.array([CX]), np.array([CZ]))[0])
    return u, v, np.array([CX, g, CZ]), g


def build():
    u, v, base, g = frame()
    up = np.array([0.0, 1.0, 0.0])
    hub = base + up * HUB_Y

    def W(r, ang, a):   # a point of the wheel: radius r at angle ang (0 = top, clockwise seen from +v), a along the axle
        return hub + u * (r * math.sin(ang)) + up * (r * math.cos(ang)) + v * a

    steel = Mesh(WHITE, 0.55)
    glass = Mesh(GLASS, 0.2, 0.2)
    cabw = Mesh(WHITE, 0.45)
    # the rim: four rings and the bracing between them
    da = 2 * math.pi / N_RIM
    for i in range(N_RIM):
        a0, a1 = i * da, (i + 1) * da
        for r in (R_IN, R_OUT):
            for s in (-RIM_V, RIM_V):
                steel.member(W(r, a0, s), W(r, a1, s), 0.75)
        for s in (-RIM_V, RIM_V):   # the faces: posts and a zigzag
            steel.member(W(R_IN, a0, s), W(R_OUT, a0, s), 0.35)
            steel.member(W(R_IN, a0, s) if i % 2 else W(R_OUT, a0, s), W(R_OUT, a1, s) if i % 2 else W(R_IN, a1, s), 0.3)
        for r in (R_IN, R_OUT):     # across, front to back
            steel.member(W(r, a0, -RIM_V), W(r, a0, RIM_V), 0.3)
            steel.member(W(r, a0, -RIM_V), W(r, a1, RIM_V), 0.25)
    # the hub drum and axle
    n = 16
    for i in range(n):
        a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        steel.quad(W(HUB_R, a0, -HUB_V), W(HUB_R, a1, -HUB_V), W(HUB_R, a1, HUB_V), W(HUB_R, a0, HUB_V), hub)
        for s in (-HUB_V, HUB_V):
            steel.tri(W(0, 0, s), W(HUB_R, a0, s), W(HUB_R, a1, s), v * np.sign(s))
    steel.member(hub - v * AXLE_V, hub + v * AXLE_V, 1.6)
    # the seven arms: a lattice from both ends of the hub, two chords a side, closing to the point on the rim
    seg = 9
    for k in range(7):
        ang = 2 * math.pi * k / 7
        chords = []
        for side in (-1, 1):
            for s in (-1, 1):
                p0 = W(HUB_R, ang + side * 0.5, s * (HUB_V - 0.5))
                p1 = W(R_IN, ang, s * RIM_V)
                chords.append([p0 + (p1 - p0) * t for t in np.linspace(0, 1, seg + 1)])
        for c in chords:
            for i in range(seg):
                steel.member(c[i], c[i + 1], 0.7)
        pairs = ((0, 1), (2, 3), (0, 2), (1, 3))
        for a, b in pairs:   # the web between the chords
            for i in range(seg):
                steel.member(chords[a][i], chords[b][i + 1], 0.28)
                if i:
                    steel.member(chords[a][i], chords[b][i], 0.28)
    # the star: from each point in to the vertex between two arms and out to the next point, a two-chord lattice
    for k in range(7):
        a_pt, a_nx, a_in = 2 * math.pi * k / 7, 2 * math.pi * (k + 1) / 7, 2 * math.pi * (k + 0.5) / 7
        for a_end in (a_pt, a_nx):
            q = W(R_IN * STAR_IN, a_in, 0)
            fr = [W(R_IN, a_end, s * RIM_V * 0.8) for s in (-1, 1)]
            to = [q + v * s * 1.2 for s in (-1, 1)]
            m = 6
            pts = [[fr[j] + (to[j] - fr[j]) * t for t in np.linspace(0, 1, m + 1)] for j in (0, 1)]
            for j in (0, 1):
                for i in range(m):
                    steel.member(pts[j][i], pts[j][i + 1], 0.55)
            for i in range(m):
                steel.member(pts[0][i], pts[1][i + 1], 0.22)
                steel.member(pts[0][i + 1], pts[1][i + 1], 0.22)
        steel.member(W(HUB_R, a_in, 0), W(R_IN * STAR_IN, a_in, 0), 0.4)   # the vertex's tie to the hub
    # the cabins: glass capsules outside the rim, long along the axle, white ends; each hangs level
    nc = 14
    for c in range(N_CAB):
        ang = 2 * math.pi * (c + 0.5) / N_CAB
        mid = W(R_CAB, ang, 0)
        steel.member(W(R_OUT, ang, 0), W(R_CAB - 1.2, ang, 0), 0.5)   # its bracket
        # stations along the axle: a domed glass end, a white frame ring, the glass body, the frame, the dome
        ts = [-1.0, -0.9, -0.78, -0.7, 0.7, 0.78, 0.9, 1.0]
        scs = [0.62, 0.9, 1.0, 1.0, 1.0, 1.0, 0.9, 0.62]
        mats = [cabw, glass, cabw, glass, cabw, glass, cabw]   # the white frame round each end and at the doors
        ring = [[mid + v * (t * CAB_LEN / 2) + u * (sc * CAB_W / 2 * math.cos(2 * math.pi * i / nc))
                 + up * (sc * CAB_H / 2 * math.sin(2 * math.pi * i / nc)) for i in range(nc)] for t, sc in zip(ts, scs)]
        for j, m in enumerate(mats):
            for i in range(nc):
                i2 = (i + 1) % nc
                m.quad(ring[j][i], ring[j + 1][i], ring[j + 1][i2], ring[j][i2], mid)
        for j, sg in ((0, -1), (len(ts) - 1, 1)):
            for i in range(nc):
                glass.tri(mid + v * sg * CAB_LEN / 2 * 1.02, ring[j][i], ring[j][(i + 1) % nc], v * sg)
        floor = [mid + up * (-CAB_H / 2 * 0.98) + v * (t * CAB_LEN / 2 * 0.78) + u * (w * CAB_W * 0.3) for t, w in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        cabw.quad(*floor, mid)   # the white floor pan under the glass
    # six legs: three from each end of the axle to the ground, tapering
    for s in (-1, 1):
        top = hub + v * s * AXLE_V
        for fu, fv in FEET:
            fx = base + u * fu + v * s * fv
            fx[1] = float(LAND.height(np.array([fx[0]]), np.array([fx[2]]))[0])
            n = 8
            for i in range(n):
                p = top + (fx - top) * i / n
                q = top + (fx - top) * (i + 1) / n
                steel.member(p, q, 1.3 + 0.5 * (i + 0.5) / n)
    return {"star_steel": steel, "star_glass": glass, "star_cabin": cabw}, g


def write_glb(path, meshes, generator="tools/grounds/marvel/star.py"):
    J = {"asset": {"version": "2.0", "generator": generator}, "scenes": [{"nodes": []}],
         "nodes": [], "meshes": [], "materials": [], "accessors": [], "bufferViews": [], "buffers": []}
    body = bytearray()
    images = {}

    def view(b, target):
        while len(body) % 4:
            body.append(0)
        J["bufferViews"].append({"buffer": 0, "byteOffset": len(body), "byteLength": len(b)})
        if target:
            J["bufferViews"][-1]["target"] = target
        body.extend(b)
        return len(J["bufferViews"]) - 1

    for name, m in meshes.items():
        if not m.I:
            continue
        P = np.asarray(m.P, "<f4")
        N = np.asarray(m.N, "<f4")
        I = np.asarray(m.I, "<u4")
        acc = []
        arrs = [(P, "VEC3", 34962), (N, "VEC3", 34962), (I, "SCALAR", 34963)]
        if m.C:
            arrs.append((np.asarray(m.C, "<f4"), "VEC3", 34962))
        if m.UV:
            arrs.append((np.asarray(m.UV, "<f4"), "VEC2", 34962))
        for arr, kind_, tgt in arrs:
            a = {"bufferView": view(arr.tobytes(), tgt), "componentType": 5125 if arr.dtype == np.uint32 else 5126,
                 "count": int(len(arr)), "type": kind_}
            if kind_ == "VEC3" and arr is P:
                a["min"], a["max"] = P.min(0).tolist(), P.max(0).tolist()
            J["accessors"].append(a)
            acc.append(len(J["accessors"]) - 1)
        attrs = {"POSITION": acc[0], "NORMAL": acc[1]}
        if m.C:
            attrs["COLOR_0"] = acc[3]
        if m.UV:
            attrs["TEXCOORD_0"] = acc[-1]
        pbr = {"baseColorFactor": [*m.rgb, 1.0], "metallicFactor": m.metal, "roughnessFactor": m.rough}
        if m.image is not None:
            key = hash(m.image)
            if key not in images:
                J.setdefault("images", []).append({"bufferView": view(m.image, None), "mimeType": "image/png"})
                J.setdefault("samplers", [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}])
                J.setdefault("textures", []).append({"sampler": 0, "source": len(J["images"]) - 1})
                images[key] = len(J["textures"]) - 1
            pbr["baseColorTexture"] = {"index": images[key]}
        J["materials"].append({"name": name, "pbrMetallicRoughness": pbr})
        J["meshes"].append({"name": name, "primitives": [{"attributes": attrs,
                                                           "indices": acc[2], "material": len(J["materials"]) - 1}]})
        J["nodes"].append({"name": name, "mesh": len(J["meshes"]) - 1})
        J["scenes"][0]["nodes"].append(len(J["nodes"]) - 1)
    while len(body) % 4:
        body.append(0)
    J["buffers"] = [{"byteLength": len(body)}]
    js = json.dumps(J, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(body)) + struct.pack("<II", len(js), 0x4E4F534A)
                           + js + struct.pack("<II", len(body), 0x004E4942) + bytes(body))


def main():
    meshes, g = build()
    write_glb(OUT, meshes)
    tris = sum(len(m.I) // 3 for m in meshes.values())
    top = max(p[1] for m in meshes.values() for p in m.P)
    print("star.glb: %d triangles, ground %.1f m, top %.1f m over it" % (tris, g, top - g))


if __name__ == "__main__":
    main()
