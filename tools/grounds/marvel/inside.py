"""Marvel Stadium's inside, rebuilt to real photos (25 Dec 2026, director: "audit the marvel stadium model now and fix").

Takes the ground's model and seats as they were (--src: marvel.glb sha1 4b56bc39d47d and its seats_seat_marvel_*.bin, ground
pin before this change) and writes the new marvel.glb and seat files (--out). Looks only.

    python tools/grounds/marvel/inside.py --src <old folder> --out assets/grounds/marvel

Measured from two photos whose cameras were solved off the goal posts, goal square and centre square: Wikimedia Commons
"Marvel Stadium before Hawthorn Hawks vs Brisbane Lions - 26 May 2024" (from the south-east seats, 4 px out over 4128) and
"Marvel Stadium during curtain raiser" (1 July 2022, from the south end, 7 px over 3840); the roof open in "Docklands
Stadium inside during daytime" (2011). What they show and this builds:
  - the sliding roof: two shallow vaults meeting at a middle tube, rafters every 7.4 m, long girders at the quarters;
  - the big silver tube along each side of the opening, pale deck behind it, the green truss with its low curved chord
    over the top rows, green trusses across the ends, two rows of floodlights all round;
  - the city side's middle tier runs up under the top tier; the members' half has the glazed suites, the sponsors' ledge
    and the lounge behind; the thin sign strip along the top tier's front (it is not an LED ribbon);
  - a doorway on every aisle, two corner screens and two corner control boxes, seats in their real colours by side.

Frame: the match's own (metres; x along the ground, -x the north goal, +z the west wing, y up from the turf), turned into
the model's by m2w(). No photo pixels: every sign is drawn here, MARVEL STADIUM from the venue's own mark (fonts/).
"""
import argparse, io, json, math, os, struct
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
FR = json.load(open(os.path.join(ROOT, "data", "ground_boundaries.json")))["grounds"]["marvel"]["frame"]
CX, CZ, TURN, FLOOR = FR[0], FR[1], math.radians(FR[2]), 5.4 + 0.1
CO, SI = math.cos(TURN), math.sin(TURN)
MID = -1.7                       # the roof's middle line in z (its measured edges are at -52.7 and 49.3)
RAFTERS = [0.65 + 7.4 * n for n in range(-11, 12)]
XE = 83.6                        # the ends of the opening


def m2w(V):
    V = np.asarray(V, float); x, y, z = V[..., 0] - CX, V[..., 1] - FLOOR, V[..., 2] - CZ
    return np.stack([CO * x + SI * z, y, -SI * x + CO * z], -1)


def w2m(V):
    V = np.asarray(V, float); x, y, z = V[..., 0], V[..., 1], V[..., 2]
    return np.stack([CO * x - SI * z + CX, y + FLOOR, SI * x + CO * z + CZ], -1)


# ------------------------------------------------------------------------------------------------ glb in and out
class Glb:
    def __init__(self, path):
        b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]
        self.j = json.loads(b[20:20 + n]); self.b = b[28 + n:]
        self.img = [self._bytes(x["bufferView"]) for x in self.j["images"]]
        self.prims = []            # [node, material name, V world (n,3,3), N world, UV (n,3,2)]
        names = [m["name"] for m in self.j["materials"]]
        for nd in self.j["nodes"]:
            for p in self.j["meshes"][nd["mesh"]]["primitives"]:
                I = self._acc(p["indices"]).ravel(); a = p["attributes"]
                V, N, U = (self._acc(a[k])[I].reshape(-1, 3, c).astype(float) for k, c in
                           (("POSITION", 3), ("NORMAL", 3), ("TEXCOORD_0", 2)))
                if "TEXCOORD_1" in a: U = np.concatenate([U, self._acc(a["TEXCOORD_1"])[I].reshape(-1, 3, 2)], 2)      # which picture of the sheet (atlas1)
                r = np.stack([CO * N[..., 0] + SI * N[..., 2], N[..., 1], -SI * N[..., 0] + CO * N[..., 2]], -1)
                self.prims.append([nd["name"], names[p["material"]], m2w(V), r, U])

    def _bytes(self, i):
        v = self.j["bufferViews"][i]; o = v.get("byteOffset", 0); return self.b[o:o + v["byteLength"]]

    def _acc(self, i):
        a = self.j["accessors"][i]; c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        t = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]]
        return np.frombuffer(self._bytes(a["bufferView"]), t, a["count"] * c, a.get("byteOffset", 0)).reshape(-1, c)

    def keep(self, node, mat, fn):
        """Keeps the triangles of `mat` in `node` whose middles pass fn(x, y, z)."""
        for p in self.prims:
            if p[0] == node and p[1] == mat:
                m = p[2].mean(1); k = fn(m[:, 0], m[:, 1], m[:, 2]); p[2], p[3], p[4] = p[2][k], p[3][k], p[4][k]

    def add(self, node, mat, V, UV=None):
        V = np.asarray(V, float).reshape(-1, 3, 3)
        if not len(V):
            return
        n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); L = np.linalg.norm(n, axis=1, keepdims=True); k = L[:, 0] > 1e-9
        n = np.repeat((n / np.maximum(L, 1e-12))[:, None], 3, 1)
        UV = np.zeros((len(V), 3, 2)) if UV is None else np.asarray(UV, float).reshape(-1, 3, 2)
        for p in self.prims:
            if p[0] == node and p[1] == mat:
                p[2], p[3], p[4] = np.r_[p[2], V[k]], np.r_[p[3], n[k]], np.r_[p[4], UV[k]]; return
        self.prims.append([node, mat, V[k], n[k], UV[k]])

    def save(self, path, mats, imgs):
        """mats: new materials {name: dict(col=(r,g,b) 0-255, tex=image key, em=strength, rough=, metal=)}."""
        j = self.j; used = {p[1] for p in self.prims if len(p[2])}
        out = bytearray(); views = []; accs = []; images = []; texs = []; mjs = []; mid = {}; tid = {}
        def view(b, tgt=None):
            while len(out) % 4: out.append(0)
            views.append(dict(buffer=0, byteOffset=len(out), byteLength=len(b), **({"target": tgt} if tgt else {}))); out.extend(b); return len(views) - 1
        def tex(key, data):
            if key not in tid:
                images.append(dict(name=str(key), mimeType="image/png", bufferView=view(data))); texs.append(dict(sampler=0, source=len(images) - 1)); tid[key] = len(texs) - 1
            return tid[key]
        old = {m["name"]: m for m in j["materials"]}
        for name in sorted(used):
            if name in mats:
                m = mats[name]; lin = lambda c: [round(((v / 255 + .055) / 1.055) ** 2.4 if v > 10 else v / 255 / 12.92, 5) for v in c]
                d = dict(name=name, doubleSided=True, pbrMetallicRoughness=dict(baseColorFactor=lin(m.get("col", (255, 255, 255))) + [1.0],
                         roughnessFactor=m.get("rough", .8), metallicFactor=m.get("metal", 0.0)))
                if "tex" in m:
                    d["pbrMetallicRoughness"]["baseColorTexture"] = dict(index=tex(m["tex"], imgs[m["tex"]]))
                if "em" in m:
                    d["emissiveFactor"] = [min(1.0, m["em"])] * 3 if "tex" in m else [round(min(1.0, v * m["em"]), 5) for v in lin(m["col"])]
                    if "tex" in m: d["emissiveTexture"] = dict(index=tex(m["tex"], imgs[m["tex"]]))
                    if m["em"] > 1: d["extensions"] = dict(KHR_materials_emissive_strength=dict(emissiveStrength=m["em"]))
            else:
                d = json.loads(json.dumps(old[name]))
                for at in (d["pbrMetallicRoughness"].get("baseColorTexture"), d.get("emissiveTexture")):
                    if at: s = j["textures"][at["index"]]["source"]; at["index"] = tex("%s_%d" % (j["images"][s]["name"], s), self.img[s])
            mid[name] = len(mjs); mjs.append(d)
        nodes, meshes = [], []
        for nd in dict.fromkeys(p[0] for p in self.prims):
            pr = []
            for p in self.prims:
                if p[0] != nd or not len(p[2]): continue
                V = w2m(p[2]).reshape(-1, 3); N = p[3].reshape(-1, 3); N = np.stack([CO * N[:, 0] - SI * N[:, 2], N[:, 1], SI * N[:, 0] + CO * N[:, 2]], 1); U = p[4].reshape(-1, p[4].shape[2])
                K = np.c_[np.round(V, 4), np.round(N, 3), np.round(U, 5)]; _, a, inv = np.unique(K, axis=0, return_index=True, return_inverse=True); inv = inv.ravel()
                V, N, U = V[a].astype("<f4"), N[a].astype("<f4"), U[a].astype("<f4"); it = "<u2" if len(V) < 65535 else "<u4"
                def acc(A, typ, ct, tgt, mm=False):
                    accs.append(dict(bufferView=view(A.tobytes(), tgt), componentType=ct, count=len(A), type=typ, **(dict(min=A.min(0).tolist(), max=A.max(0).tolist()) if mm else {}))); return len(accs) - 1
                pr.append(dict(attributes=dict(POSITION=acc(V, "VEC3", 5126, 34962, True), NORMAL=acc(N, "VEC3", 5126, 34962), TEXCOORD_0=acc(U[:, :2], "VEC2", 5126, 34962), **({"TEXCOORD_1": acc(U[:, 2:], "VEC2", 5126, 34962)} if U.shape[1] > 2 else {})),
                               indices=acc(inv.astype(it), "SCALAR", 5123 if it == "<u2" else 5125, 34963), material=mid[p[1]]))
            meshes.append(dict(name=nd, primitives=pr)); nodes.append(dict(name=nd, mesh=len(meshes) - 1))
        while len(out) % 4: out.append(0)
        g = dict(asset=j["asset"], scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes, materials=mjs, textures=texs, images=images,
                 samplers=j["samplers"], accessors=accs, bufferViews=views, buffers=[dict(byteLength=len(out))], extensionsUsed=["KHR_materials_emissive_strength"])
        s = json.dumps(g, separators=(",", ":")).encode(); s += b" " * (-len(s) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(s) + len(out)) + struct.pack("<II", len(s), 0x4E4F534A) + s + struct.pack("<II", len(out), 0x004E4942) + out)


# ------------------------------------------------------------------------------------------------ shapes
def quad(a, b, c, d):
    return [[a, b, c], [a, c, d]]


def quv(u0, v0, u1, v1):
    """UVs of quad(bottom-left, bottom-right, top-right, top-left)."""
    a, b, c, d = (u0, v1), (u1, v1), (u1, v0), (u0, v0); return [[a, b, c], [a, c, d]]


def beam(a, b, w, h=None, sides=4):
    """A bar from a to b: a box w wide and h deep (4 sides) or a tube w across."""
    a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; L = np.linalg.norm(d)
    if L < 1e-6: return []
    d /= L; u = np.cross(d, [0, 1.0, 0])
    if np.linalg.norm(u) < 1e-3: u = np.array([1.0, 0, 0])
    u /= np.linalg.norm(u); v = np.cross(u, d); h = w if h is None else h
    if sides == 4: r = [u * sx * w / 2 + v * sy * h / 2 for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    else: r = [(u * math.cos(t) + v * math.sin(t)) * w / 2 for t in np.arange(sides) * 2 * math.pi / sides]
    T = []
    for i in range(sides): p, q = r[i], r[(i + 1) % sides]; T += quad(a + p, a + q, b + q, b + p)
    return T


def poly(P, w, h=None, sides=4):
    T = []
    for a, b in zip(P[:-1], P[1:]): T += beam(a, b, w, h, sides)
    return T


def box(c, ax, ay, az):
    """A box about c with half-axes ax, ay, az."""
    c, ax, ay, az = (np.asarray(v, float) for v in (c, ax, ay, az)); T = []
    for a, b, n in ((ax, ay, az), (ay, az, ax), (az, ax, ay)):
        for s in (1, -1): T += quad(c + s * n - a - b, c + s * n + a - b, c + s * n + a + b, c + s * n - a + b)
    return T


def ring_of(T, y0, y1, outer=False):
    """The plan line round the bowl that the model's triangles T draw between heights y0 and y1: bearing -> radius."""
    P = T.reshape(-1, 3); P = P[(P[:, 1] > y0) & (P[:, 1] < y1)]; th = np.arctan2(P[:, 2], P[:, 0]); r = np.hypot(P[:, 0], P[:, 2])
    b = np.round(np.degrees(th) * 2).astype(int); k = np.unique(b); a = np.array([th[b == i].mean() for i in k]); q = np.array([(r[b == i].max() if outer else r[b == i].min()) for i in k])
    o = np.argsort(a); a, q = a[o], q[o]; return lambda t: np.interp((np.asarray(t) + math.pi) % (2 * math.pi) - math.pi, a, q, period=2 * math.pi)


def at(R, t, y, off=0.0):
    """The point `off` m further out than line R at bearing t (square to the line), at height y."""
    t = np.asarray(t, float); r = R(t); e = 0.01; P = np.stack([r * np.cos(t), r * np.sin(t)], -1)
    d = np.stack([R(t + e) * np.cos(t + e) - R(t - e) * np.cos(t - e), R(t + e) * np.sin(t + e) - R(t - e) * np.sin(t - e)], -1); d /= np.linalg.norm(d, axis=-1, keepdims=True)
    n = np.stack([d[..., 1], -d[..., 0]], -1); Q = P + n * off; return np.stack([Q[..., 0], np.broadcast_to(y, Q[..., 0].shape), Q[..., 1]], -1)


def strip(A, B, U=None, v=(0.0, 1.0)):
    """Quads between line A (below) and line B (above); U: the texture's place along the line."""
    T, W = [], []
    for i in range(len(A) - 1):
        T += quad(A[i], A[i + 1], B[i + 1], B[i])
        if U is not None: W += quv(U[i], v[0], U[i + 1], v[1])
    return T, (W if U is not None else None)


def cut(V, UV, N, planes):
    """Triangles less the convex prism inside every plane (n, d: inside where p.n < d)."""
    s = np.stack([V @ n - d for n, d in planes]); touch = (s.min(2) < -1e-6).all(0)
    out = [(V[~touch], UV[~touch], N[~touch])]; oV, oU, oN = [], [], []
    for t in np.where(touch)[0]:
        P = [(V[t, i], UV[t, i]) for i in range(3)]
        for n, d in planes:
            ins, outs = [], []
            for a, b in zip(P, P[1:] + P[:1]):
                sa, sb = a[0] @ n - d, b[0] @ n - d
                (ins if sa < 0 else outs).append(a)
                if (sa < 0) != (sb < 0): f = sa / (sa - sb); m = (a[0] + f * (b[0] - a[0]), a[1] + f * (b[1] - a[1])); ins.append(m); outs.append(m)
            for i in range(1, len(outs) - 1): oV.append([outs[0][0], outs[i][0], outs[i + 1][0]]); oU.append([outs[0][1], outs[i][1], outs[i + 1][1]]); oN.append(N[t])
            P = ins
            if len(P) < 3: break
    if oV: out.append((np.array(oV), np.array(oU), np.array(oN)))
    return tuple(np.concatenate([o[i] for o in out]) for i in range(3))


# ------------------------------------------------------------------------------------------------ drawn textures
def png(im):
    b = io.BytesIO(); im.save(b, "PNG", optimize=True); return b.getvalue()


def font(px):
    for f in ("C:/Windows/Fonts/arialbd.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"):
        if os.path.exists(f): return ImageFont.truetype(f, px)
    return ImageFont.load_default()


def put(d, x0, x1, h, text, bg, fg, size=.62):
    if bg: d.rectangle([x0, 0, x1 - 1, h], fill=bg)
    f = font(int(h * size)); w = d.textlength(text, font=f)
    if w > (x1 - x0) * .94: f = font(max(6, int(h * size * (x1 - x0) * .94 / w))); w = d.textlength(text, font=f)
    d.text(((x0 + x1 - w) / 2, h / 2), text, font=f, fill=fg, anchor="lm")


def textures():
    rng = np.random.default_rng(7); T = {}
    # The strip along the top tier's front: small pale words on charcoal, 24 m a repeat (photo 2024)
    im = Image.new("RGB", (1536, 48), (66, 68, 70)); d = ImageDraw.Draw(im)
    for x0, x1, t, bg, fg in ((20, 210, "MARVEL STADIUM", (188, 188, 184), (66, 68, 70)), (270, 620, "EPIC  LIVES  HERE", None, (150, 152, 152)),
                              (690, 880, "MARVEL STADIUM", (188, 188, 184), (66, 68, 70)), (930, 1330, "Marvel Stadium FREE Wifi", None, (190, 190, 186))): put(d, x0, x1, 48, t, bg, fg, .6)
    T["strip"] = png(im)
    # The suites' glass: 18 m of it, eight rooms behind dark green panes, a lit side wall or a curtain at the edge of some (both photos)
    def smooth(a, k): a = np.apply_along_axis(np.convolve, 0, a, np.ones(k) / k, "same"); return np.apply_along_axis(np.convolve, 1, a, np.ones(k) / k, "same")
    a = np.zeros((96, 1152, 3), float); a[:] = (30, 38, 35)
    for i, (lit, u, w) in enumerate(((70, 8, 30), (0, 0, 0), (96, 12, 40), (52, 96, 26), (0, 0, 0), (84, 6, 22), (60, 92, 34), (0, 0, 0))):
        x0 = i * 144; a[:, x0:x0 + 144] *= (1.0, .8, 1.15, .9, .75, 1.1, .95, .85)[i]; a[10:18, x0 + 30:x0 + 120] = (58, 66, 60)      # the room's lit ceiling edge
        if w: a[20:80, x0 + u:x0 + u + w] = np.array((.86, 1.0, .88)) * lit
    a = smooth(a, 5)
    for i in range(16): a[:, i * 72:i * 72 + (4 if i % 2 == 0 else 2)] = (62, 68, 64)                                              # mullions
    for u in rng.integers(20, 1130, 26): a[72:92, u:u + 7] = (20, 22, 22)                                                          # people at the front of the rooms
    a[:5] = (30, 34, 34); a[-6:] = (96, 98, 94); T["suite"] = png(Image.fromarray(a.clip(0, 255).astype("uint8")))
    # The lounge behind the members' seats: 48 m, dark, one bar with its shelves, one lit doorway, one dim glass wall (2024 photo)
    a = np.zeros((96, 1536, 3), float); a[:] = (33, 34, 35)
    a[20:80, 300:640] = (58, 48, 36)
    for y in (30, 42, 54): a[y:y + 3, 310:630] = (150, 124, 84)
    for u in rng.integers(312, 625, 40): a[24:70, u:u + 3] = (40, 34, 28)
    a[28:44, 700:760] = (120, 64, 50); a[18:72, 860:1010] = (44, 52, 64); a[18:78, 1090:1170] = (150, 160, 178)
    for u in (1112, 1140): a[18:78, u:u + 5] = (50, 52, 58)
    a[24:66, 1400:1440] = (92, 84, 74); a = smooth(a, 3)
    for u in rng.integers(0, 1530, 90): a[70:80, u:u + 5] = rng.choice((96, 120, 70, 24))                                          # tables and heads
    for u in range(0, 1536, 192): a[:, u:u + 8] = (66, 66, 64)                                                                    # the columns, 6 m apart
    a[82:] = (28, 28, 29); T["lounge"] = png(Image.fromarray(a.clip(0, 255).astype("uint8")))
    # The back of an end screen: a bay of pale cabinets, four high, dark gaps between the rows, cable slots
    im = Image.new("RGB", (96, 288), (52, 48, 46)); d = ImageDraw.Draw(im)
    for r in range(4):
        for c in range(2):
            x, y = c * 48 + 2, r * 72 + 5; d.rectangle([x, y, x + 43, y + 62], fill=(142, 132, 126)); d.rectangle([x, y + 44, x + 43, y + 47], fill=(116, 107, 102))
            for u in (14, 28): d.rectangle([x + u, y + 14, x + u + 2, y + 22], fill=(40, 36, 36))
    T["back"] = png(im)
    # MARVEL STADIUM, lit, over the four corner boxes
    a = np.asarray(Image.open(os.path.join(HERE, "fonts", "marvel_stadium_logo.png")).convert("RGBA")); solid = a[..., 3] > 128; red = solid & (a[..., 0] > 200) & (a[..., 1] < 90); ys, xs = np.where(red)
    y1 = ys.max(); box = Image.fromarray(a[ys.min():y1 + 1, xs.min():xs.max() + 1]); low = solid.copy(); low[:y1 + 3] = False; ys, xs = np.where(low); word = Image.fromarray((low[ys.min():ys.max() + 1, xs.min():xs.max() + 1] * 255).astype("uint8"))
    im = Image.new("RGB", (1024, 142), (12, 13, 15)); im.paste(box.convert("RGB").resize((304, 118), Image.LANCZOS), (128, 12)); word = word.resize((440, 98), Image.LANCZOS); im.paste(Image.new("RGB", word.size, (244, 244, 240)), (452, 22), word); T["mark"] = png(im)
    im = Image.new("RGB", (256, 128), (150, 176, 214)); d = ImageDraw.Draw(im)
    for y in (0, 40, 82, 122): d.rectangle([0, y, 256, y + 6], fill=(28, 32, 38))
    for x in (0, 124, 250): d.rectangle([x, 0, x + 6, 128], fill=(28, 32, 38))
    for x, y, w in ((14, 92, 46), (150, 88, 60)): d.rectangle([x, y, x + w, 128], fill=(20, 24, 30))
    T["window"] = png(im)
    # The corner control box's front: 14 m x 6.5 m, dark glass over a lit room, the SMS line under it; and its green clock
    im = Image.new("RGB", (896, 416), (36, 50, 46)); d = ImageDraw.Draw(im); d.rectangle([0, 0, 896, 190], fill=(30, 42, 40))
    for x0, x1, c in ((60, 210, (96, 100, 84)), (230, 300, (130, 128, 108)), (330, 560, (88, 94, 82)), (600, 660, (150, 146, 122)), (690, 850, (90, 96, 84))): d.rectangle([x0, 214, x1, 330], fill=c); d.rectangle([x0 + 12, 280, x1 - 12, 330], fill=(40, 46, 44))
    for x in range(0, 896, 224): d.rectangle([x, 0, x + 4, 366], fill=(24, 30, 30))
    d.rectangle([0, 362, 896, 416], fill=(20, 24, 26)); d.text((448, 390), "SMS Anti-Social Behaviour to 0427 767 768", font=font(32), fill=(205, 208, 204), anchor="mm"); T["ctrl"] = png(im)
    im = Image.new("RGB", (256, 128), (6, 22, 10)); d = ImageDraw.Draw(im)
    seg = {"7": "abc", "3": "abgcd", "0": "abcdef"}
    def digit(x, ch, w=44, h=88, y=20):
        L = dict(a=((0, 0), (w, 0)), b=((w, 0), (w, h / 2)), c=((w, h / 2), (w, h)), d=((0, h), (w, h)), e=((0, h / 2), (0, h)), f=((0, 0), (0, h / 2)), g=((0, h / 2), (w, h / 2)))
        for s in seg[ch]: (ax, ay), (bx, by) = L[s]; d.line([x + ax, y + ay, x + bx, y + by], fill=(60, 255, 110), width=12)
    digit(34, "7"); digit(120, "3"); digit(188, "0")
    for y in (48, 80): d.rectangle([92, y, 101, y + 9], fill=(60, 255, 110))
    T["clock"] = png(im)
    for k, (t, bg, fg, s) in dict(fiveg=("5G      5G", (196, 52, 46), (250, 246, 240), (768, 128)), web=("marvelstadium.com.au", (92, 92, 90), (206, 206, 202), (1024, 192)),
                                  kiosk=("BOUNCE BEFORE THE BOUNCE", (40, 30, 24), (236, 150, 40), (1024, 96))).items():
        im = Image.new("RGB", s, bg); d = ImageDraw.Draw(im); put(d, 0, s[0], s[1], t, None, fg, .56 if k != "web" else .42); T[k] = png(im)
    # What stands in the kiosk (timber, shelves, menu boards) and in the 5G suite (dark, pale posts, a bench's chairs)
    im = Image.new("RGB", (768, 128), (58, 44, 32)); d = ImageDraw.Draw(im); d.rectangle([0, 0, 90, 128], fill=(176, 122, 62)); d.rectangle([690, 0, 768, 128], fill=(150, 104, 56))
    for x0, y0, x1, y1, c in ((110, 14, 160, 52, (206, 190, 160)), (172, 14, 222, 52, (214, 150, 52)), (234, 14, 284, 52, (200, 196, 184)), (110, 66, 290, 122, (112, 92, 66)), (300, 0, 312, 128, (30, 26, 24)), (330, 20, 500, 54, (92, 68, 46)), (330, 70, 500, 122, (44, 36, 30)), (520, 10, 676, 60, (76, 54, 38)), (540, 72, 660, 122, (120, 96, 66))): d.rectangle([x0, y0, x1, y1], fill=c)
    T["room"] = png(im); im = Image.new("RGB", (768, 160), (34, 34, 35)); d = ImageDraw.Draw(im); d.rectangle([60, 24, 330, 100], fill=(74, 70, 60)); d.rectangle([420, 20, 700, 104], fill=(86, 82, 70)); d.rectangle([0, 128, 768, 160], fill=(22, 22, 23))
    for x in (150, 392, 610): d.rectangle([x, 0, x + 12, 128], fill=(176, 174, 166))
    for x in range(40, 740, 46): d.rectangle([x, 100, x + 24, 146], fill=(18, 18, 19))
    T["room5g"] = png(im)
    # The advertising ribbon between the tiers: pale blue blocks and slashes on charcoal (2022 photo), 12 m a repeat
    im = Image.new("RGB", (1024, 145), (52, 56, 62)); d = ImageDraw.Draw(im); B = (104, 178, 232)
    for x0, x1 in ((16, 116), (226, 318), (586, 690), (806, 900)): d.rectangle([x0, 14, x1, 130], fill=B)
    d.pieslice([330, -110, 540, 130], 0, 90, fill=B); d.rectangle([330, 14, 436, 130], fill=B); d.polygon([(470, 14), (486, 14), (520, 130), (500, 130)], fill=B)
    for x, w in ((140, 5), (168, 3), (198, 5), (712, 4), (742, 8), (770, 3), (930, 6), (968, 4), (996, 8)): d.line([x, 14, x + 14, 130], fill=(150, 200, 236), width=w)
    T["ribbon"] = png(im)
    # The two wall colours each photo shows as flat are plain material colours; `dark` is one pixel
    return T


# The ledge under the suites, as the 2024 and 2022 photos read it: (from, to) in photo-bearing degrees, words, colours.
W_, K_, R_ = (222, 222, 218), (44, 46, 50), (196, 40, 44)


def ledge_signs(T, spans, m_per_px):
    """One long texture for the ledge, painted at each sign's measured place."""
    w = int(spans["len"] / m_per_px); im = Image.new("RGB", (w, 24), (138, 136, 130)); d = ImageDraw.Draw(im)
    for s0, s1, t, bg, fg in spans["signs"]:
        x0, x1 = int(s0 / m_per_px), int(s1 / m_per_px)
        if x1 - x0 > 4: put(d, x0, x1, 24, t, bg, fg, .74)
    # folded into rows so the picture stays a fair shape
    n = math.ceil(w / 2048); out = Image.new("RGB", (2048, 24 * n))
    for i in range(n): out.paste(im.crop((i * 2048, 0, (i + 1) * 2048, 24)), (0, 24 * i))
    T["ledge"] = png(out); return w, n


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--src", required=True); ap.add_argument("--out", required=True); a = ap.parse_args()
    G = Glb(os.path.join(a.src, "marvel.glb")); _north_deck(G); P = {(p[0], p[1]): p[2] for p in G.prims}
    R_mid = ring_of(P["merged", "concrete"], 9.3, 10.5); R_up = ring_of(P["merged", "ribbon"], 13.6, 15.5); R_b0 = ring_of(P["merged", "concrete"], 24.8, 26.0); R_top = ring_of(P["merged", "tread"], 25.3, 25.5)
    R_back = lambda t: np.minimum(R_b0(t), R_top(t) + .9)                                       # the porches on the city side reach 20 m further out
    TEX = textures(); I = "slab_roof"; NC = "nocast_web"
    ZS = lambda s, h: MID + s * h                      # z of the line h m out from the roof's middle, side s

    # ---- out with what no photo shows
    ins = lambda x, z: np.hypot(x, z) < 101
    for p in G.prims:                                   # the curtain down the closed roof's two long edges: only what shows from outside, over the side roofs
        if p[0] == "roofshut" and p[1] == "soffit": curt = p[2][(np.ptp(p[2][..., 0], 1) > 100) & (p[2][..., 1].min(1) < 36)].copy(); curt[..., 1] = np.maximum(curt[..., 1], 36.74)
        if p[0] == "roofshut" and p[1] == "soffit": ends = p[2][(np.ptp(p[2][..., 0], 1) < 1) & (np.ptp(p[2][..., 1], 1) > 8)].copy(); ends[..., 1] = np.maximum(ends[..., 1], 36.5)      # and across its two ends
    print("roof curtain", len(curt), curt.reshape(-1, 3).min(0).round(2), curt.reshape(-1, 3).max(0).round(2))
    G.keep("roofshut", "soffit", lambda x, y, z: np.zeros(len(x), bool)); G.add("roofshut", "soffit", np.r_[curt, ends])
    for e in (1, -1):                                   # a lid from the ends' curtains to the roof sheets
        for zo, yo in ((0, 38.8), (17, 39.15), (34, 39.5)):
            for s in (1, -1): G.add("roofshut", "deck2", quad((e * 82.9, yo, MID + s * zo), (e * 84.15, yo, MID + s * zo), (e * 84.15, yo, MID + s * (zo + 17)), (e * 82.9, yo, MID + s * (zo + 17))))
    G.keep("roofshut", "white", lambda x, y, z: np.zeros(len(x), bool))
    G.keep(I, "white", lambda x, y, z: ~((np.abs(x) < 85) & (y < 37.35) & (np.hypot(x, z) - R_back(np.arctan2(z, x)) < 1.0)))          # the grey web under the side roofs, inside the back wall (the street sees the rest)
    for m in ("silver", "signblack", "lamp"):          # the thin lamp gantry; the two end screens' and four corner cases stay
        G.keep("merged", m, lambda x, y, z, m=m: ~((y > 27) & (y < 36.6) & ins(x, z) & (np.hypot(x, z) < 99)) if m != "signblack"
               else ~((y > 27) & (y < 34) & ((np.abs(np.abs(z - MID) - 51) < 4) | (np.abs(x) > 80.4) & (np.abs(z) < 51) & ~((np.abs(z) < 14) & (y < 33.6)))))
    G.keep("merged", "deck", lambda x, y, z: np.zeros(len(x), bool)); G.keep("merged", "fascia", lambda x, y, z: np.zeros(len(x), bool))
    G.keep("merged", "concrete", lambda x, y, z: ~((y > 9.35) & (y < 13.9) & (np.hypot(x, z) < 100.5) & (np.hypot(x, z) < R_up(np.arctan2(z, x)) + 1)))
    G.keep("merged", "ribbon", lambda x, y, z: y < 12)
    # The band between the tiers is a board .95 m tall that hides the front row's feet (photos 2022 and 2024: .84 to 1.05 m); it was 1.7 m, all of it hanging below the floor
    R_rib = ring_of(P["merged", "ribbon"], 5.0, 7.0); tr = None
    for p in G.prims:
        if p[0] == "merged" and p[1] in ("ribbon", "soffit"):
            v = p[2]; near = np.abs(np.hypot(v[..., 0], v[..., 2]) - R_rib(np.arctan2(v[..., 2], v[..., 0]))) < .15; k = near & (np.abs(v[..., 1] - 5.2) < .03)
            if p[1] == "ribbon": tr = np.unique(np.round(np.arctan2(v[..., 2], v[..., 0]), 4)); v[..., 1] = np.where(k, 6.35, 7.3)
            else: v[..., 1][k] = 6.1
    tr = np.r_[tr, tr[0] + 2 * math.pi]
    G.add("merged", "in_dark_soffit", strip(at(R_rib, tr, 6.1), at(R_rib, tr, 6.35))[0]); G.add("merged", "in_conc", strip(at(R_rib, tr, 7.3), at(R_rib, tr, 7.3, .1))[0]); G.add("merged", "in_conc", strip(at(R_rib, tr, 7.3, .1), at(R_rib, tr, 6.88, .1))[0])
    G.keep("merged", "soffit", lambda x, y, z: ~((y > 29) & (y < 34) & (np.abs(x) > 78) & (np.abs(x) < 90) & (np.abs(z) < 60)))      # the old lamp gantry's underside
    dr = lambda R, x, z: np.hypot(x, z) - R(np.arctan2(z, x))
    G.keep("merged", "glass", lambda x, y, z: ~((y > 9.4) & (y < 14) & (np.abs(dr(R_up, x, z)) < 2)))      # a blank blue wall where the suites are
    for n in ("merged", I): G.keep(n, "gutter", lambda x, y, z: ~((y > 25) & (dr(R_back, x, z) < .2)))
    G.keep(I, "white", lambda x, y, z: ~((np.abs(x) > 84) & (dr(R_back, x, z) < 1.5) & (y < 32.6 - (np.abs(x) - 84) * .0897)))
    G.keep("merged", "teal", lambda x, y, z: ~((y > 2.9) & (y < 9.5) & (np.hypot(x, z) < 101)))
    # The two end screens: 26.8 m by 7.3 m, 27.0 m up, centred on the roof's middle line (2022: the near one's back corner solves to z 11.7, its foot to 27.0; Dec 2022: the far one's lit face is 3.7 times as
    # wide as high). They hung 0.9 m lower, 9 m high, centred on the pitch, 3 m
    # out in front of their own frame.
    end = lambda x, y, z: (np.abs(x) > 76) & (np.abs(x) < 84) & (np.abs(z - MID) < 16.5) & (y > 23.5) & (y < 36)
    for p in G.prims:
        if p[0] != "merged" or p[1] != "screen": continue
        m = p[2].mean(1)
        for sx in (-1, 1):                              # the picture itself, its own mapping kept
            k = end(*m.T) & (m[:, 0] * sx > 0); V = p[2][k]
            if len(V): V[..., 2] = MID + ((V[..., 2] - V[..., 2].min()) / np.ptp(V[..., 2]) * 2 - 1) * 13.15; V[..., 1] = 27.1 + (V[..., 1] - V[..., 1].min()) / np.ptp(V[..., 1]) * 7.1; V[..., 0] = sx * 82.16; p[2][k] = V
    G.keep("merged", "signblack", lambda x, y, z: ~end(x, y, z))
    # the side roofs' inner edges in the pale steel of the tube along them: their old picture showed as a dark red line from the middle
    lip = lambda x, y, z: (np.abs(x) < 60) & (np.abs(z - MID) < 53)
    for p in G.prims:
        if p[0] == I and p[1] == "fascia": edge = p[2][lip(*p[2].mean(1).T)].copy()
    G.keep(I, "fascia", lambda x, y, z: ~lip(x, y, z)); G.add(NC, "in_tube", edge)
    G.keep("roofshut", "fascia", lambda x, y, z: ~((np.abs(x) < 60) & (np.abs(np.abs(z - MID) - 17) < 2.5) & (y < 38.88)))      # the lowest sheets' outer edges, under the next sheet, came through the new ceiling
    for sx in (-1, 1): G.add("merged", "signblack", box((sx * 82.31, 30.65, MID), (.12, 0, 0), (0, 3.65, 0), (0, 0, 13.4)))
    for p in G.prims:
        if p[0] == "merged" and p[1] == "soffit":      # the top tier's front is the strip's height only: 14.7, not 13.7
            y = p[2][..., 1]; k = (y > 13.6) & (y < 13.8) & (dr(R_up, p[2][..., 0], p[2][..., 2]) < .6); y[k] = 14.7

    # ---- the sliding roof's underside: two shallow vaults meeting at the middle tube
    T_e, T_m = 36.6, 37.4
    def vault(h):  # panel height h m out from the middle
        t = 1 - h / 51.0; return T_e + (T_m - T_e) * t + 4 * 1.7 * t * (1 - t)
    HS = np.linspace(0, 51, 19)
    for s in (1, -1):
        for x0, x1 in zip(np.linspace(-XE, XE, 13)[:-1], np.linspace(-XE, XE, 13)[1:]):
            A = np.stack([np.full(19, x0), vault(HS), ZS(s, HS)], 1); B = A.copy(); B[:, 0] = x1; G.add("roofshut", "in_panel_soffit", strip(A, B)[0])
        for x in RAFTERS:
            C = np.stack([np.full(13, x), vault(np.linspace(0, 51, 13)) - .3, ZS(s, np.linspace(0, 51, 13))], 1); G.add("roofshut", "in_rafter", poly(C, .26, .44))
            for h0, h1 in ((5, 12.6), (16.5, 25.4), (30, 40.5), (44.4, 49.6)):      # the floodlights' shine along the beams' undersides (2022 and 2024)
                hh = np.linspace(h0, h1, 4); G.add("roofshut", "in_glint", strip(np.stack([np.full(4, x - .15), vault(hh) - .54, ZS(s, hh)], 1), np.stack([np.full(4, x + .02), vault(hh) - .54, ZS(s, hh)], 1))[0])
        for h, w in ((13.9, .12), (27.0, .12), (27.95, .12), (42.9, .12)):
            y = float(vault(h)) - .5; G.add("roofshut", "in_rafter", beam((-XE, y, ZS(s, h)), (XE, y, ZS(s, h)), w, .16))
            if 20 < h < 30: G.add("roofshut", "in_glint", [q for x in RAFTERS[:-1] for q in beam((x + .5, y - .07, ZS(s, h)), (x + 4.9, y - .07, ZS(s, h)), .07, .05)])      # the double one shines between the beams
        # wind braces: from every fourth beam at the middle tube, one bay along at each girder, to the outer edge four beams on; the two ways cross at the double girder (both photos, laid flat through their solved cameras)
        for n0 in range(-12, 13, 4):
            for g in (-1, 1):
                L = [(h, n0 + g * m) for h, m in ((1.0, 0), (13.9, 1), (27.5, 2), (42.9, 3), (50.4, 4)) if abs(n0 + g * m) <= 11]
                if len(L) > 1: G.add("roofshut", "in_rafter", poly([(RAFTERS[n + 11], float(vault(h)) - .8, ZS(s, h)) for h, n in L], .2))
    for z in (-.56, .56): G.add("roofshut", "in_midtube", beam((-XE, T_m - .85, MID + z), (XE, T_m - .85, MID + z), .42, .4))      # where the two halves meet: two pale beams, a dark slot between (2024)
    for e in (1, -1):                                   # its two ends come down onto the walkway beam
        for s in (1, -1): G.add("roofshut", "in_gantry", strip(np.stack([np.full(19, e * (XE + .1)), np.full(19, 36.5), ZS(s, HS)], 1), np.stack([np.full(19, e * (XE + .1)), vault(HS) + .1, ZS(s, HS)], 1))[0])
        # over the walkway: struts from the cross tubes down to it, its rail and two service boxes (2022)
        x = e * (XE - 2.1); V = []; W = []
        for s in (1, -1):
            for h0, h1 in ((11.3, 13.9), (11.3, 6.2), (44.7, 42.9), (44.7, 48.2)): V += beam((x, 36.8, ZS(s, h0)), (x, float(vault(h1)) - .7, ZS(s, h1)), .26)
            for h in np.arange(2, 50.1, 3.0): W += beam((x, 36.7, ZS(s, h)), (x, 37.8, ZS(s, h)), .06)
            for y in (37.25, 37.8): W += beam((x, y, ZS(s, 1.5)), (x, y, ZS(s, 50.5)), .06)
            G.add("roofshut", "in_box", box((x, 37.75, ZS(s, 23.4)), (.25, 0, 0), (0, .85, 0), (0, 0, 1.05)))
        G.add("roofshut", "in_rafter", V + W)
    # ---- each long side
    TY = 36.2
    for s in (1, -1):
        z0 = ZS(s, 51.0); zt = ZS(s, 66.0); zc = ZS(s, 79.0)
        G.add(NC, "in_tube", beam((-XE, TY, z0), (XE, TY, z0), 1.5, sides=10))
        xs = np.arange(-XE, XE - 1, 1.32); V = []
        for x in xs: V += quad((x, TY + .82, z0 - s * .42), (x + 1.0, TY + .82, z0 - s * .42), (x + 1.0, TY + 1.12, z0 - s * .30), (x, TY + 1.12, z0 - s * .30))
        G.add(NC, "in_pale", V)
        for x in RAFTERS: G.add(NC, "in_steel", box((x, TY - .55, z0 - s * .45), (.55, 0, 0), (0, .16, 0), (0, 0, .35)))
        G.add(I, "in_deck_soffit", quad((-XE, TY + .65, z0 + s * .4), (XE, TY + .65, z0 + s * .4), (XE, 36.75, zt), (-XE, 36.75, zt)))
        X = np.linspace(-XE, XE, 41); zb = np.array([s * abs(at(R_back, t, 0, -.1)[2]) for t in [_bearing(R_back, x, s) for x in X]])
        G.add(I, "in_dark_soffit", strip(np.stack([X, np.full(41, 36.7), np.full(41, zt)], 1), np.stack([X, np.full(41, 36.7), zb], 1))[0])
        # the truss: top line under the deck, lamp line, the low curved line, webs, hangers and knee braces
        top, low, dip = 36.3, 31.2, 24.0
        G.add(NC, "in_steel", beam((-XE, top, zt), (XE, top, zt), .36, sides=6) + beam((-XE, low, zt), (XE, low, zt), .42, sides=6))
        curve = lambda x: min(low, dip + 7.2 * ((x - .65) / 63.5) ** 2); cx = np.linspace(-62.85, 64.15, 41); G.add(NC, "in_steel", poly([(x, curve(x), zt) for x in cx], .42, sides=6))
        for i, x in enumerate(RAFTERS):
            V = []
            for q in (-3.7, 3.7):
                if abs(x + q) < XE: V += beam((x, low, zt), (x + q, top, zt), .2)
            V += beam((x, low, zt), (x, top, zt), .16)
            if abs(x - .65) < 60: V += beam((x - .55, low, zt), (x - .12, curve(x), zt), .2) + beam((x + .55, low, zt), (x + .12, curve(x), zt), .2)
            V += beam((x, low + .1, zt), (x, TY - .7, z0 + s * .5), .24)                       # knee brace up to the tube
            y0, y1 = TY - .2, 36.45; V += beam((x, y0, z0), (x, y1, zt), .22, .3)              # the deck's own ribs and their web
            for f0, f1 in ((.25, .5), (.75, .5)):
                kb = lambda f: (x, TY - .7 + (low + .8 - TY) * f, z0 + s * .5 + (zt - z0 - s * .5) * f); V += beam(kb(f0), (x, y0 + .1, z0 + (zt - z0) * f1), .12)
            V += beam((x, 36.45, zt), (x, 36.45, s * abs(np.interp(x, X, zb))), .22, .3) + beam((x, low, zt), (x, 29.6, zc), .2) + beam((x, 29.6, zc), (x, 36.4, zc + s * 3), .2) + beam((x, low + .3, zt), (x, 36.4, zc - s * 4), .16)
            G.add(NC, "in_steel", V)
            # floodlights: a bank on the truss, a looser row on the walkway behind
            if abs(x) < 78:
                for q, dy in ((1.1, 0), (2.05, 0), (3.0, 0), (3.95, 0), (4.9, .0), (5.85, 0), (5.85, 1.0))[: 7 if i % 2 else 5]: _lamp(G, (x + q, low + .75 + dy, zt - s * .35), (0, -.45, -s), .8, .62)
                for q, dy in ((.9, 0), (2.4, .9), (4.4, 0), (5.8, .9))[: 4 if i % 3 else 3]: _lamp(G, (x + q, 29.7 + dy, zc - s * .3), (0, -.45, -s), .62, .62)
        G.add(NC, "in_steel", beam((-XE, 29.3, zc), (XE, 29.3, zc), .3) + beam((-XE, 30.5, zc), (XE, 30.5, zc), .1)); G.add(NC, "in_catwalk", quad((-XE, 29.2, zc - .7), (XE, 29.2, zc - .7), (XE, 29.2, zc + .7), (-XE, 29.2, zc + .7)))
    # ---- each end: the green truss across the opening, its walkway, two rows of floodlights
    XG = XE - 2.3                                        # its front; the back line is the end roof's own edge, so nothing of it stands outside
    for s in (1, -1):
        for x, dz in ((s * XG, 0.0), (s * (XG + 2.0), 1.75)):
            zz = np.arange(MID - 66, MID + 66.1, 3.5); V = beam((x, 35.0, zz[0]), (x, 35.0, zz[-1]), .4); sc = (MID - 13.6, MID + 13.6) if dz == 0 else (0, 0)      # the truss's front stops at the screen, which hangs in it
            for q in ((zz[0], sc[0]), (sc[1], zz[-1])): V += beam((x, 30.4, q[0]), (x, 30.4, q[1]), .4)
            if dz == 0: V += beam((x, 30.4, sc[0]), (x, 35.0, sc[0]), .3) + beam((x, 30.4, sc[1]), (x, 35.0, sc[1]), .3)
            for z in zz[:-1]:
                for q in ((30.4, z, 35.0, z + 1.75), (35.0, z + 1.75, 30.4, z + 3.5)):
                    if not (q[1] < sc[1] - .1 and q[3] > sc[0] + .1): V += beam((x, q[0], q[1]), (x, q[2], q[3]), .24)
            G.add(NC, "in_steel", V)
        V = []
        for z in np.arange(MID - 66, MID + 66.1, 7.0): V += (beam((s * XG, 30.4, z), (s * (XG + 2.0), 30.4, z), .2) if abs(z - MID) > 13.6 else []) + beam((s * XG, 35.0, z), (s * (XG + 2.0), 35.0, z), .2)
        G.add(NC, "in_steel", V)
        # the dark walkway beam that closes the gap from the truss up to the sliding roof and the end roof behind
        x0, x1 = s * (XG - .3), s * (XE + .1); zA, zB = MID - 52, MID + 52
        G.add(I, "in_gantry", quad((x0, 35.3, zA), (x0, 35.3, zB), (x0, 36.7, zB), (x0, 36.7, zA)) + quad((x0, 35.3, zA), (x0, 35.3, zB), (x1, 35.3, zB), (x1, 35.3, zA)) + quad((x0, 36.7, zA), (x0, 36.7, zB), (x1, 36.7, zB), (x1, 36.7, zA)) + quad((x1, 31.9, zA), (x1, 31.9, zB), (x1, 36.7, zB), (x1, 36.7, zA)))
        x2 = s * (XE + .4); G.add(I, "soffit", quad((x2, 31.6, -60), (x2, 31.6, 60), (x2, 36.9, 60), (x2, 36.9, -60)))      # and its pale outside, as the model always had it
        for sz in (1, -1):                              # the step between the side roofs and the lower end roof
            t = _bearing(R_back, s * XE, sz); zw = at(R_back, t, 0, -.1)[2]; zi = ZS(sz, 51.0); G.add(I, "in_dark", quad((s * (XE + .12), 28.6, zi), (s * (XE + .12), 28.6, zw), (s * (XE + .12), 37.3, zw), (s * (XE + .12), 37.3, zi + sz * 5)) + [[(s * (XE + .12), 28.6, zi), (s * (XE + .12), 37.3, zi + sz * 5), (s * (XE + .12), 36.75, zi)]])
            G.add(I, "soffit", quad((x2, 31.6, sz * 53), (x2, 31.6, zw), (x2, 37.25, zw), (x2, 37.25, sz * 53)))
        for z in np.arange(MID - 60, MID + 60.1, 6.0):
            if abs(z) < 15.5: continue
            for q, dy in ((-1.1, 0), (-.2, 0), (.7, 0), (-.7, .95), (.3, .95)): _lamp(G, (s * (XG - .35), 31.3 + dy, z + q), (-s, -.45, 0), .78, .62)
            for q in (-2.2, 1.4): _lamp(G, (s * (XG - .2), 29.9, z + q), (-s, -.5, 0), .5, .5)
    # the end roofs' dark undersides
    for p in [q for q in G.prims if q[0] == I and q[1] == "endroof"]:
        V = p[2].copy(); m = V.mean(1); k = (np.hypot(m[:, 0], m[:, 2]) < R_back(np.arctan2(m[:, 2], m[:, 0])) + 5) & (np.abs(m[:, 0]) > XE); V = V[k]; V[..., 1] -= .3 + .65 * np.clip((np.abs(V[..., 0]) - 90) / 12, 0, 1); G.add(I, "in_dark_soffit", V)
        # its ribs (2022 photo, top right): girders running out from the opening, close purlins across them
        from scipy.interpolate import LinearNDInterpolator
        E_ = p[2].reshape(-1, 3); hy = LinearNDInterpolator(E_[:, [0, 2]], E_[:, 1] - .3 - .65 * np.clip((np.abs(E_[:, 0]) - 90) / 12, 0, 1)); V = []
        for sx in (-1, 1):
            for z in np.arange(-66, 66.1, 6.0):
                X = np.arange(XE + .5, 112, 2.0) * sx; Q = np.stack([X, hy(X, np.full(len(X), z)) - .28, np.full(len(X), z)], 1); Q = Q[np.isfinite(Q[:, 1]) & (np.hypot(X, z) < R_back(np.arctan2(z, X)) + 1)]
                if len(Q) > 1: V += poly(Q, .22, .5)
            for x in np.arange(XE + 1.5, 108, 1.5):
                Z = np.arange(-66, 66.1, 6.0); X = np.full(len(Z), x * sx); Q = np.stack([X, hy(X, Z) - .1, Z], 1); Q = Q[np.isfinite(Q[:, 1]) & (np.hypot(X, Z) < R_back(np.arctan2(Z, X)) + 1)]
                if len(Q) > 1: V += poly(Q, .1, .2)
        G.add(NC, "in_rib", V)

    # ---- behind the top row: the dark concourse, its rail and posts
    TH = np.radians(np.arange(-180, 180.01, 1.25)); BK = at(R_back, TH, 0, -.15); _backwall(G, R_back, R_top, I)
    lining = []                                         # where the street wall steps in over the top rows, its back is dark too
    for p in G.prims:
        if p[0] == "merged" and p[1] in ("upperwall", "bowlband", "bowlglass", "concrete", "teal", "sign_stadium_e", "soffit"):
            m = p[2].mean(1); k = (m[:, 1] > 25.9) & (dr(R_back, m[:, 0], m[:, 2]) < 1.6) & (np.abs(m[:, 0]) < 84) & (np.abs(m[:, 2]) > 68); V = p[2][k].copy(); V[..., 2] -= np.sign(V[..., 2]) * .15; V[..., 1] -= .08 * (p[1] == "soffit"); lining.append(V)
    G.add("merged", "in_dark", np.concatenate(lining))
    for y, w in ((27.0, .12), (28.3, .16)):
        Q = at(R_back, TH, y, -.35); G.add("merged", "in_rail", poly(Q, w))
    V = []
    for t in np.radians(np.arange(-180, 180, 2.5)): V += beam(at(R_back, t, 25.7, -.35), at(R_back, t, 28.3, -.35), .1)
    G.add("merged", "in_rail", V)
    # ---- the front of the top tier: the sign strip on the members' half and the ends, plain concrete on the city side
    TN, TS = math.radians(-173.4), math.radians(-12.5)
    def run(t0, t1, step=1.0): n = max(2, int(abs(math.degrees(t1 - t0)) / step) + 1); return np.linspace(t0, t1, n)
    west, east = run(TS, TN + 2 * math.pi), run(TN, TS)
    def arc(Q): return np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0)[:, [0, 2]], axis=1))]
    tw = run(math.radians(-41), math.radians(360 - 139)); A = at(R_up, tw, 14.72, -.05); B = at(R_up, tw, 15.42, -.05); G.add("merged", "in_strip", *strip(A, B, arc(A) / 24.0))
    te = run(math.radians(-139), math.radians(-41)); A = at(R_up, te, 14.35, -.05); B = at(R_up, te, 15.42, -.05); G.add("merged", "in_conc", strip(A, B)[0])
    for q in (te, tw): G.add("merged", "in_conc", strip(at(R_up, q, 15.42, -.05), at(R_up, q, 15.42, .25))[0])
    # ---- the members' half: suites' glass, the sponsors' ledge, the lounge behind the seats
    A, B = at(R_up, west, 13.05, .7), at(R_up, west, 15.1, .7); G.add("merged", "in_suite", *strip(A, B, arc(A) / 18.0))
    L0, L1 = at(R_up, west, 12.3, -.25), at(R_up, west, 13.05, -.25); s_ = arc(L0); fwd = s_      # the bearing grows left to right as seen from the field
    def along(px, src):
        """Where the photo's ray meets the ledge: metres along the texture."""
        e, r = src(px); f = lambda i: (L0[i][0] - e[0]) * r[2] - (L0[i][2] - e[2]) * r[0]; c = np.array([f(i) for i in range(len(L0))]); d = np.array([(L0[i] - e)[[0, 2]] @ r[[0, 2]] for i in range(len(L0))])
        k = [i for i in range(len(c) - 1) if c[i] * c[i + 1] <= 0 and d[i] > 0]; i = max(k, key=lambda i: d[i], default=0)
        if not k or d[i] < 60: return s_[-1]             # past the ledge's north end
        u = c[i] / (c[i] - c[i + 1]); return fwd[i] + u * (fwd[i + 1] - fwd[i])
    S = []
    for src, rows in ((_cam24, (((0, 1062, 224, 1062), "MEDALLION CLUB", (50, 52, 72), W_), ((388, 1062, 476, 1062), "3AW   3AW", K_, W_), ((571, 1062, 588, 1062), "", W_, K_), ((588, 1062, 638, 1062), "Coca-Cola", R_, W_), ((638, 1062, 672, 1062), "", W_, K_),
                                ((675, 1062, 922, 1062), "7NEWS   7NEWS   7NEWS   7NEWS", W_, K_), ((924, 1062, 1174, 1072), "T  T  T  T  T  T  T  T", R_, W_), ((1178, 1070, 1333, 1072), "SEN  SEN  SEN  SEN", W_, (20, 20, 22)),
                                ((1343, 1072, 1415, 1072), "CARLTON DRAUGHT", R_, W_), ((1417, 1072, 1489, 1072), "JURGENS", W_, K_), ((1492, 1072, 1565, 1072), "BENDIGO BANK", W_, (120, 30, 60)), ((1567, 1072, 1711, 1072), "ticketmaster", (58, 138, 176), W_),
                                ((1789, 1076, 1932, 1078), "ISUZU   DENTSU", W_, K_), ((1934, 1078, 2080, 1080), "SELECT   ZEN", W_, K_), ((2189, 1082, 2292, 1082), "MARVEL  MARVEL", R_, W_))),
                      (_cam22, (((0, 740, 85, 730), "SMART", W_, K_), ((192, 712, 285, 706), "BIG4", R_, W_), ((355, 700, 480, 690), "GOLDEN PLAINS", K_, W_), ((550, 684, 610, 680), "LTRL LTRL", (120, 120, 116), W_), ((612, 680, 674, 676), "EPSON", W_, K_), ((744, 670, 800, 667), "MARVEL STADIUM", K_, W_), ((872, 664, 996, 658), "MARVEL STADIUM", W_, K_),
                                ((1120, 652, 1242, 648), "GOLDEN TICKET   GOLDEN TICKET", K_, W_), ((1246, 646, 1302, 644), "Dreamstreet", R_, W_), ((1304, 644, 1364, 642), "", K_, W_), ((1367, 642, 1425, 640), "MARVEL STADIUM", W_, K_)))):
        for (xa, ya, xb, yb), t, bg, fg in rows:
            u0, u1 = along((xa, ya), src), along((xb, yb), src); assert 0 < u1 - u0 < 70, (t, u0, u1); S.append((u0, u1, t, bg, fg))
    # only signs a photo shows are lettered: what overlaps from the second photo is left out
    keep = []
    for q in S:
        if t_ok(q, keep): keep.append(q)
    print("ledge signs", len(keep), "of", len(S)); w, n = ledge_signs(TEX, dict(len=s_[-1], signs=keep), .055)
    for i in range(len(L0) - 1):                        # cut at the texture's folded rows
        ua, ub = fwd[i] / .055, fwd[i + 1] / .055; seq = sorted({ua, ub} | {k * 2048.0 for k in range(n + 1) if min(ua, ub) < k * 2048 < max(ua, ub)}, reverse=ua > ub)
        for u0, u1 in zip(seq[:-1], seq[1:]):
            f0, f1 = (u0 - ua) / (ub - ua), (u1 - ua) / (ub - ua); r = min(n - 1, int((u0 + u1) / 2 // 2048)); lp = lambda M, f: M[i] + (M[i + 1] - M[i]) * f; e = .5 / (24 * n)
            G.add("merged", "in_ledge", quad(lp(L0, f0), lp(L0, f1), lp(L1, f1), lp(L1, f0)), quv((u0 - r * 2048) / 2048, r / n + e, (u1 - r * 2048) / 2048, (r + 1) / n - e))
    G.add("merged", "in_conc", strip(L1, at(R_up, west, 13.05, .7))[0]); G.add("merged", "in_dark_soffit", strip(L0, at(R_up, west, 12.3, 8.0))[0])
    F0, F1 = at(R_mid, west, 10.36, .02), at(R_mid, west, 10.36, 8.6); G.add("merged", "in_dark", strip(F0, F1)[0]); G.add("merged", "in_conc", strip(at(R_mid, west, 9.6, .02), F0)[0])
    A, B = at(R_mid, west, 10.36, 8.5), at(R_mid, west, 12.4, 8.5); G.add("merged", "in_lounge", *strip(A, B, arc(A) / 48.0)); V = []
    for t in np.radians(np.arange(-8, 186, 5.6)): p = at(R_mid, t, 11.35, 2.2); V += box(p, (.32, 0, 0), (0, 1.0, 0), (0, 0, .32))
    G.add("merged", "in_conc", V)
    # end walls of the lounge and suites
    for t in (TS, TN + 2 * math.pi): G.add("merged", "in_conc", quad(at(R_mid, t, 9.9, .0), at(R_mid, t, 9.9, 9.0), at(R_mid, t, 15.4, 9.0), at(R_mid, t, 15.4, 1.9)))

    # ---- seats: the city side's middle tier runs on up; every aisle's doorway; colours by side
    M = {t: np.fromfile(os.path.join(a.src, "seats_seat_marvel_%s.bin" % t), "<f4").reshape(-1, 12).astype(float) for t in ("lo", "mid", "up", "mred", "mwhite")}
    _north_seats(M); pos = lambda S: m2w(S[:, [3, 7, 11]]); pl = pos(M["lo"]); fr_ = pl[np.abs(pl[:, 1] - .56) < .06]; R_lo = lambda t: float(np.hypot(*fr_[np.argmin(np.abs(np.angle(np.exp(1j * (np.arctan2(fr_[:, 2], fr_[:, 0]) - t)))))][[0, 2]])); bear = lambda S: np.arctan2(pos(S)[:, 2], pos(S)[:, 0])
    top = M["mid"][np.abs(pos(M["mid"])[:, 1] - 9.96) < .05]; tb = bear(top); top = top[(tb > TN + .012) & (tb < TS - .012)]; DR, DY, EX = .82, .4375, 7; new = []
    pm = pos(top); out_ = np.stack([top[:, 2], top[:, 10]], 1); out_ /= np.linalg.norm(out_, axis=1, keepdims=True)      # each seat's own back, in the model's frame
    for k in range(1, EX + 1):
        S = top.copy(); S[:, 3] += out_[:, 0] * DR * k; S[:, 11] += out_[:, 1] * DR * k; S[:, 7] += DY * k; new.append(S)
    M["mid"] = np.r_[(M["mid"], *new)]; e2 = run(TN, TS, .6); r0 = 9.96
    for k in range(1, EX + 1):
        y = r0 + DY * k; o = DR * (k - 1) + .02; G.add("merged", "riser", strip(at(R_mid, e2, y - DY, o), at(R_mid, e2, y, o))[0], None); G.add("merged", "tread", strip(at(R_mid, e2, y, o), at(R_mid, e2, y, o + DR))[0])
    yt = r0 + DY * EX; G.add("merged", "in_dark", strip(at(R_mid, e2, yt, DR * EX), at(R_mid, e2, 17.0, DR * EX))[0])
    # one set of aisles straight up all three tiers, with their steps
    LN = aisle_lines(R_up); print("aisles", len(LN), [round(l[0], 1) for l in LN]); lo_all = np.concatenate([M[k] for k in ("lo", "mred", "mwhite")]); st = {}
    M["up"], _, st["up"] = relay(M["up"], LN); M["mid"], _, st["mid"] = relay(M["mid"], LN); lo_all, bay, st["lo"] = relay(lo_all, LN)
    k = M["up"][:, 7] > 30.7; M["up"][k, 3] -= M["up"][k, 2] * .28; M["up"][k, 11] -= M["up"][k, 10] * .28       # the last row clear of the wall behind it, on its own step
    for k, dy in (("up", .5), ("mid", DY), ("lo", .335)): steps(G, st[k], dy); print(k, "aisle steps", len(st[k]))
    # MARVEL in white on red seats, a letter to a bay
    i0 = int(np.argmin([abs(l[0] - 242.4) for l in LN])); LT = letters(); y = pos(lo_all)[:, 1]; row = np.round((y - .24) / .335).astype(int); cell = np.zeros(len(lo_all), int)
    for i, a_ in LT.items():
        k = np.where((bay[:, 0] == i0 + i) & (y > .1))[0]; cell[k] = 1; h_, w_ = a_.shape; w20 = 20.0; u = np.floor((bay[k, 1] * w20) - (w20 - w_) / 2).astype(int); v = row[k] - 2; ok = (u >= 0) & (u < w_) & (v >= 0) & (v < h_); cell[k[ok]] += a_[v[ok], u[ok]]
    M["lo"], M["mred"], M["mwhite"] = (lo_all[cell == i] for i in range(3))
    brg = lambda L, R, o: math.atan2(*cross(L, R, o)[::-1]); up_a = [brg(l, R_up, 4.0) for l in LN]; mid_a = [t for l, t in ((l, brg(l, R_mid, 1.0)) for l in LN) if TN + .03 < t < TS - .03 and abs(l[0] - 220.2) > 1]; doors = [("up", t, 16.9, 19.4, .5, .806, 86.0) for t in up_a] + [("mid", t, 9.09 + DY * 1, 9.09 + DY * 5, DY, DR, 0) for t in mid_a]
    for tier, t, y0, y1, dy, dr, _ in doors: _doorway(G, M, pos, tier, t, y0, y1, dy, dr, R_up, R_mid)
    # the boards and boxes set into the seats (measured in the 2022 and 2024 photos)
    _panel(G, M, pos, "up", 0.0, -1, 9.3, 19.0, 21.2, "in_web")            # marvelstadium.com.au, city side
    _panel(G, M, pos, "up", 0.0, 1, 9.3, 17.5, 19.6, "in_board")            # the blank grey one, members' side
    _suite5g(G, M, pos)
    _dugouts(G, M, pos)
    _booth(G, M, pos, R_mid, math.radians(-140.0), 5.8, 9.5, 12.0, 13.1, "in_kiosk")       # the café box, north-east (2022 photo)
    for z in ((34.6, 40.6), (-41.6, -36.2)): _race(G, M, pos, *z)                             # the players' races, north-west and north-east
    # behind the rows at the north goals: the dark concourse, where the model was open to the street
    q = np.radians(np.linspace(170.5, 192, 44)); bk_, rk_ = np.arctan2(pl[:, 2], pl[:, 0]), np.hypot(pl[:, 0], pl[:, 2]); ro = lambda t: np.array([rk_[np.abs(np.angle(np.exp(1j * (bk_ - x)))) < .016].max() + .55 for x in np.atleast_1d(t)]); G.add("merged", "in_dark", strip(at(ro, q, 5.9), at(ro, q, 8.4))[0])
    # the backs of the two end screens (2022 photo, top right): pale cabinets behind a steel frame, lattice sides
    for sx, z0, z1 in ((-1, MID - 13.3, MID + 13.3), (1, MID - 13.3, MID + 13.3)):
        xb = sx * 82.46; y0, y1 = 27.05, 34.25; G.add("merged", "in_back", quad((xb, y0, z0), (xb, y0, z1), (xb, y1, z1), (xb, y1, z0)), quv(0, .216 - (y1 - y0) / 3.84, 20.5, .216)); xo = sx * 83.9; V = []
        for k in range(8):                                      # a heavy post every 4 m, five light ones between, as the photo spaces them
            for o, w in ((0, .3), (.57, .12), (1.46, .12), (1.9, .12), (2.86, .12), (3.25, .12)):
                z = 12.62 - 4.0 * k - o
                if z0 + .1 < z < z1 - .1: V += beam((sx * (82.5 + w / 2), y0, z), (sx * (82.5 + w / 2), y1, z), w)
        for r in range(8):                                      # a rail over and under every dark gap between two rows of cabinets
            for o in (-.24, .22):
                y = 27.88 + .96 * r + o
                if y < y1: V += beam((sx * 82.62, y, z0), (sx * 82.62, y, z1), .1)
        for y in (y0 + .13, y1 - .13): V += beam((sx * 82.65, y, z0), (sx * 82.65, y, z1), .28)
        for z in (z0 - .1, z1 + .1):
            V += beam((xo, y0, z), (xo, y1, z), .16) + beam((xb, y0, z), (xb, y1, z), .16); Y = np.linspace(y0, y1, 6)
            for i in range(6): V += beam((xb, Y[i], z), (xo, Y[i], z), .1) + (beam((xo, Y[i], z), (xb, Y[i + 1], z), .1) if i < 5 else [])
        G.add("merged", "in_frame", V)
    # corners: two screens (north-west, south-east), two control boxes (north-east, south-west)
    _corners(G, M, pos, R_up)
    # colours
    out = {"lo": M["lo"], "mred": M["mred"], "mwhite": M["mwhite"]}
    b, y = np.degrees(bear(M["mid"])), pos(M["mid"])[:, 1]; dark = (b > 1.7) & (b < 176.4); cream = (b > -139.2) & (b < -128) & (y > 9.0)
    out["mdk"], out["mid"] = M["mid"][dark], M["mid"][~dark & ~cream]; b2 = np.degrees(bear(M["up"])); y2 = pos(M["up"])[:, 1]
    wing = ((b2 > 41) & (b2 < 135)) | ((b2 > -139) & (b2 < -42)); out["upc"], out["up"] = np.r_[M["up"][wing], M["mid"][cream]], M["up"][~wing]
    os.makedirs(a.out, exist_ok=True)
    for k, S in out.items(): S.astype("<f4").tofile(os.path.join(a.out, "seats_seat_marvel_%s.bin" % k)); print("seats", k, len(S))

    MATS = {
        # em: the floodlights' own light, thrown back up at the roof (the game lights a roof from nowhere)
        "in_panel_soffit": dict(col=(85, 80, 65), em=.35), "in_rafter": dict(col=(142, 138, 127), rough=.7, em=.25), "in_glint": dict(col=(228, 228, 222), em=.35), "in_box": dict(col=(150, 147, 132), em=.3), "in_tube": dict(col=(188, 191, 193), rough=.55, em=.35), "in_midtube": dict(col=(158, 155, 144), rough=.7, em=.3), "in_pale": dict(col=(224, 224, 220), em=.45),
        "in_steel": dict(col=(118, 114, 105), rough=.7, em=.38), "in_deck_soffit": dict(col=(160, 148, 136), em=.2), "in_dark_soffit": dict(col=(112, 101, 92), em=.38), "in_dark": dict(col=(74, 68, 64), em=.55), "in_gantry": dict(col=(112, 110, 108), em=.35), "in_catwalk": dict(col=(74, 75, 71), em=.35),
        "in_lampcase": dict(col=(70, 74, 76)), "in_conc": dict(col=(92, 94, 93)), "in_strip": dict(tex="strip"), "in_suite": dict(tex="suite", em=3.6), "in_lounge": dict(tex="lounge", em=1.3), "in_ledge": dict(tex="ledge"), "in_mark": dict(tex="mark", em=1.0),
        "in_ctrl": dict(tex="ctrl", em=0.7), "in_clock": dict(tex="clock", em=1.6), "in_5g": dict(tex="fiveg"), "in_web": dict(tex="web"), "in_kiosk": dict(tex="kiosk", em=.5), "in_navy": dict(col=(100, 101, 103)), "in_window": dict(tex="window", em=.9), "in_red": dict(col=(168, 34, 40)), "in_board": dict(col=(120, 118, 112)), "in_door": dict(col=(70, 70, 69), em=.6),
        "in_exit": dict(col=(206, 198, 146), em=0.5), "in_doorwall": dict(col=(82, 79, 75)), "in_doorfloor": dict(col=(72, 70, 67)), "in_raceframe": dict(col=(134, 129, 121)), "in_room": dict(tex="room", em=.5), "in_room5g": dict(tex="room5g", em=.3), "in_step": dict(col=(140, 142, 134)), "ribbon": dict(tex="ribbon", em=1.2), "in_back": dict(tex="back", em=0.1), "in_frame": dict(col=(104, 98, 94), em=.25), "in_rib": dict(col=(150, 138, 128), em=.3), "in_rail": dict(col=(110, 112, 106), em=.12), "riser": dict(col=(104, 102, 98)), "tread": dict(col=(146, 145, 140)),
    }
    _behind_boards(G)
    G.save(os.path.join(a.out, "marvel.glb"), MATS, TEX)
    print("marvel.glb", os.path.getsize(os.path.join(a.out, "marvel.glb")), "triangles", sum(len(p[2]) for p in G.prims), {p[0] + "/" + p[1]: len(p[2]) for p in G.prims if p[1].startswith("in_")})


# The 48 aisles, one set for all three tiers: their bearings on the members' half at the north quarter, read off the 2024 photo
# (its heights come back within .1 m); the bowl mirrors about its two axes, and the 2022 photo counts the same bays on the city side.
AISLES = (94.3, 102.8, 111.2, 119.2, 127.0, 134.5, 141.6, 148.4, 155.5, 162.8, 170.1, 177.4)


def aisle_lines(R_up):
    """Each aisle as (bearing in degrees 0-360, a point on the top tier's front, the way up), square to the front, sorted by bearing."""
    def front(b):                                        # the front's own bearing for the aisle that passes 6.5 m back at b
        t = math.radians(b)
        for _ in range(8): q = at(R_up, t, 0, 6.5); t += math.radians(math.remainder(b - math.degrees(math.atan2(q[2], q[0])), 360))
        return t
    P = [at(R_up, front(b), 0, 6.5) for b in AISLES]; P += [np.array([-p[0], 0, p[2]]) for p in P]; P += [np.array([p[0], 0, 2 * MID - p[2]]) for p in P]; L = []
    for b in sorted(math.degrees(math.atan2(p[2], p[0])) % 360 for p in P):
        t = front(b); p0, p1 = at(R_up, t, 0, 0.0)[[0, 2]], at(R_up, t, 0, 1.0)[[0, 2]]; L.append((b, p0, p1 - p0))
    return L


def cross(L, R, off):
    """Where aisle line L meets the line `off` m out from R (x, z)."""
    lo, hi = -40.0, 30.0
    for _ in range(50):
        m = (lo + hi) / 2; q = L[1] + L[2] * m; lo, hi = (m, hi) if np.hypot(*q) < float(R(math.atan2(q[1], q[0]))) + off else (lo, m)
    return L[1] + L[2] * lo


def relay(S, LN, hw=.9, pitch=.5):
    """Lays one tier's chairs again: every row keeps its own line and height, the chairs run evenly from aisle to aisle.
    Back come the chairs, each one's (bay, place across the bay 0-1), and where each row crosses each aisle."""
    from scipy.spatial import cKDTree
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    P = m2w(S[:, [3, 7, 11]]); th = np.arctan2(S[:, 2], S[:, 0]); r = m2w(np.stack([np.cos(th), 0 * th, -np.sin(th)], 1)) - m2w(np.zeros(3))
    ij = cKDTree(P).query_pairs(2.35, output_type="ndarray"); d = P[ij[:, 1]] - P[ij[:, 0]]; l = np.linalg.norm(d, axis=1); al = np.abs((d * r[ij[:, 0]]).sum(1)); k = (l < .75) & (al > .85 * l) & (np.abs(d[:, 1]) > .03); hill = np.zeros(len(S), bool); hill[ij[k].ravel()] = True;      # rows that climb along their own length (beside the low block at the north goals) stay as they were
    rm = r[ij[:, 0]] + r[ij[:, 1]]; am = (d * rm).sum(1) / np.linalg.norm(rm, axis=1); ok = (np.abs(d[:, 1]) < .03) & (al > .9 * l) & (l * l - am * am < .30) & ~(hill[ij[:, 0]] | hill[ij[:, 1]])      # never across to the row behind
    _, lab = connected_components(coo_matrix((np.ones(ok.sum()), (ij[ok, 0], ij[ok, 1])), (len(S), len(S))), False); out, meta, stp = [], [], []
    for c in range(lab.max() + 1):
        k = np.where(lab == c)[0]
        if len(k) < 2: out.append(S[k]); meta.append(np.full((len(k), 2), -1.0)); continue
        k = k[np.argsort(np.arctan2(P[k, 2], P[k, 0]))]; g = np.linalg.norm(P[np.roll(k, -1)] - P[k], axis=1); j = int(np.argmax(g)); ring = g[j] < 2.4 and len(k) > 300; k = np.roll(k, -(j + 1)); Q, T = P[k], np.unwrap(th[k])
        if ring: Q = np.r_[Q, Q[:1]]; T = np.r_[T, T[-1:] + math.remainder(T[0] - T[-1], 2 * math.pi)]
        sg = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; at_ = lambda s: np.stack([np.interp(s, sg, Q[:, i]) for i in range(3)], 1); X = []
        for a, (_, p, dv) in enumerate(LN):
            u = (Q[:, [0, 2]] - p) @ np.array([-dv[1], dv[0]]); w = (Q[:, [0, 2]] - p) @ dv
            for i in np.where((u[:-1] * u[1:] <= 0) & (u[:-1] != u[1:]) & (np.abs(w[:-1]) < 32))[0]: X.append((sg[i] + (sg[i + 1] - sg[i]) * u[i] / (u[i] - u[i + 1]), a))
        X.sort(); X = [x for i, x in enumerate(X) if not i or x[0] - X[i - 1][0] > .05]; E = [(X[-1][0] - sg[-1], X[-1][1])] + X if ring else [(-9.0, (X[0][1] - 1) % len(LN) if X else -1)] + X + [(sg[-1] + 9, -1)]
        for (s0, a0), (s1, a1) in zip(E[:-1], E[1:]):
            b0, b1 = (s0 + hw, s1 - hw) if ring else (max(s0 + hw, 0), min(s1 - hw, sg[-1]))
            if b1 < b0: continue
            n = int((b1 - b0) / pitch + 1e-6) + 1; s = np.linspace(b0, b1, n) if n > 1 else np.array([(b0 + b1) / 2]); sm = s % sg[-1] if ring else s; q = at_(sm); t = np.interp(sm, sg, T); g_ = w2m(q)
            N = np.zeros((n, 12)); N[:, 0], N[:, 2], N[:, 5], N[:, 8], N[:, 10] = np.cos(t), np.sin(t), 1.0, -np.sin(t), np.cos(t); N[:, [3, 7, 11]] = g_; out.append(N); full = s1 - s0; meta.append(np.stack([np.full(n, a0), (s - s0 - hw + .25) / max(full - 2 * hw + .5, .1)], 1))
        for s, a in X:
            q = at_(np.array([s % sg[-1]]))[0]; near = np.abs(sg - s).min()
            if near < 1.3: stp.append((q, LN[a][2]))
    return np.concatenate(out), np.concatenate(meta), stp


def steps(G, stp, dy, front=-.03, back=.36, wide=1.3):
    """The half steps up an aisle: one on the back of every row's floor."""
    T, F = [], []
    for q, d in stp:
        n = np.array([-d[1], d[0]]); f = lambda u, v, y: (q[0] + n[0] * u + d[0] * v, q[1] + y, q[2] + n[1] * u + d[1] * v); w = wide / 2; h = dy / 2
        T += quad(f(-w, front, h), f(w, front, h), f(w, back, h), f(-w, back, h)); F += quad(f(-w, front, 0), f(w, front, 0), f(w, front, h), f(-w, front, h))
        for s in (-w, w): F += quad(f(s, front, 0), f(s, back, 0), f(s, back, h), f(s, front, h))
    G.add("merged", "in_step", T); G.add("merged", "riser", F)


def letters(b0=242.4, word="MARVEL", wide=(15, 14, 13, 14, 12, 12)):
    """The seat letters: one to a bay (chairs counted in the 2022 photo), over one red row and up to the last row seen under the band from across the ground."""
    M = {}
    for i, (c, w) in enumerate(zip(word, wide)):
        im = Image.new("L", (900, 900), 0); d = ImageDraw.Draw(im); d.text((450, 450), c, font=font(600), fill=255, anchor="mm", stroke_width=14); a = np.asarray(im.crop(im.getbbox()).resize((w, 11), Image.BOX)) > 118; M[i] = a[::-1]
    return M


def t_ok(q, keep): return all(q[1] < k[0] + .2 or q[0] > k[1] - .2 for k in keep)


def _cam(pos, yaw, pitch, roll, F, W, H):
    y, p, r = map(math.radians, (yaw, pitch, roll)); f = np.array([math.cos(p) * math.cos(y), math.sin(p), math.cos(p) * math.sin(y)]); rr = np.cross(f, [0, 1, 0]); rr /= np.linalg.norm(rr); u = np.cross(rr, f)
    R, U = rr * math.cos(r) + u * math.sin(r), -rr * math.sin(r) + u * math.cos(r); return lambda px: (np.array(pos), f + R * (px[0] - W / 2) / (F * W) - U * (px[1] - H / 2) / (F * W))


_cam24 = _cam((62.522, 17.284, -72.448), 134.13, -2.75, 1.183, .807, 4128, 2322)
_cam22 = _cam((106.92, 23.06, 28.75), 200.56, -11.6, -1.39, .7525, 3840, 2160)


def _bearing(R, x, s):
    """The bearing on side s (+z or -z) where line R passes x."""
    t = np.radians(np.linspace(20, 160, 561)) * s; return float(t[np.argmin(np.abs(R(t) * np.cos(t) - x))])


def _lamp(G, c, d, w, h):
    """One floodlight: its case and the lit face, looking along d."""
    c, d = np.asarray(c, float), np.asarray(d, float); d /= np.linalg.norm(d); r = np.cross(d, [0, 1.0, 0]); r /= np.linalg.norm(r); u = np.cross(r, d); q = lambda a, b, k: c + r * a * w / 2 + u * b * h / 2 + d * k
    f = [q(-1, -1, .0), q(1, -1, .0), q(1, 1, .0), q(-1, 1, .0)]; k = [q(-.6, -.6, -.4), q(.6, -.6, -.4), q(.6, .6, -.4), q(-.6, .6, -.4)]
    G.add("merged", "lamp", quad(*f)); V = quad(*k)
    for i in range(4): V += quad(f[i], f[(i + 1) % 4], k[(i + 1) % 4], k[i])
    G.add("nocast_web", "in_lampcase", V)


def _clear(G, M, pos, tiers, c, d, half, depth0, depth1, y0, y1, steps=True, over=None):
    """Takes the seats (and the steps) out of a block: middle c (x, z), outward d, half its width, depths along d."""
    c, d = np.asarray(c, float), np.asarray(d, float); n = np.array([-d[1], d[0]])
    for t in tiers:
        p = pos(M[t]); q = p[:, [0, 2]] - c; u, v = q @ n, q @ d; M[t] = M[t][~((np.abs(u) < half + .22) & (v > depth0 - .35) & (v < depth1 + .25) & (p[:, 1] > y0 - .3) & (p[:, 1] < y1 + .3))]
    if steps:
        N3, D3 = np.array([n[0], 0, n[1]]), np.array([d[0], 0, d[1]]); c3 = np.array([c[0], 0, c[1]]); Y = np.array([0, 1.0, 0])
        PL = [(N3, N3 @ c3 + half), (-N3, -(N3 @ c3) + half), (D3, D3 @ c3 + depth1), (-D3, -(D3 @ c3) - depth0), (Y, y1 + .05), (-Y, -y0 - .02)]
        for p in G.prims:
            if p[0] == "merged" and p[1] in ("riser", "tread", "soffit", "in_step") and len(p[2]):
                k = np.zeros(len(p[2]), bool) if over is None else (p[2][..., 1] > over(p[2][..., [0, 2]] @ d - c @ d)).all(1)      # the deck above the opening stays whole
                X = cut(p[2][~k], p[4][~k], p[3][~k], PL); p[2], p[4], p[3] = np.r_[X[0], p[2][k]], np.r_[X[1], p[4][k]], np.r_[X[2], p[3][k]]


def _doorway(G, M, pos, tier, t, y0, y1, dy, dr, R_up, R_mid):
    """The way in on an aisle: a slot cut back into the rows, concrete side walls, a dark door at its end, a lit sign over it."""
    if tier == "up": R, o0 = R_up, .1 + (y0 - 15.4) / .5 * dr
    else: R, o0 = R_mid, .02 + dr * (y0 - 10.3975) / dy
    P0 = at(R, t, 0, 0.0)[[0, 2]]; P1 = at(R, t, 0, 1.0)[[0, 2]]; d = P1 - P0; L = dr * (y1 - y0) / dy; half = 1.05
    _clear(G, M, pos, [tier], P0, d, half, o0 + dr * .5, o0 + L, y0, y1 + 1.6 if tier == "up" else y1 + 1.0); n = np.array([-d[1], d[0]]); f = lambda u, v, y: np.array([P0[0] + n[0] * u + d[0] * v, y, P0[1] + n[1] * u + d[1] * v])
    a, b, h = o0 + dr * .5, o0 + L, .55; V = []; H = y1 + h
    for s in (-1, 1):       # side walls: their tops follow the rows
        for u in (half, half + .16): V += quad(f(s * u, a, y0 - .3), f(s * u, b, y0 - .3), f(s * u, b, H), f(s * u, a, y0 + h))
        V += quad(f(s * half, a, y0 + h), f(s * (half + .16), a, y0 + h), f(s * (half + .16), b, H), f(s * half, b, H)) + quad(f(s * half, a, y0 - .3), f(s * (half + .16), a, y0 - .3), f(s * (half + .16), a, y0 + h), f(s * half, a, y0 + h))
    V += quad(f(-half - .16, b + .02, y0), f(half + .16, b + .02, y0), f(half + .16, b + .02, H), f(-half - .16, b + .02, H)) + quad(f(-half - .16, b, H), f(half + .16, b, H), f(half + .16, b + .2, H), f(-half - .16, b + .2, H)); G.add("merged", "in_doorwall", V)
    G.add("merged", "in_doorfloor", quad(f(-half, a, y0), f(half, a, y0), f(half, b, y0), f(-half, b, y0))); G.add("merged", "in_door", quad(f(-half * .8, b - .02, y0), f(half * .8, b - .02, y0), f(half * .8, b - .02, min(H - .35, y0 + 2.15)), f(-half * .8, b - .02, min(H - .35, y0 + 2.15))))
    G.add("merged", "in_exit", quad(f(-.3, b - .06, H + .06), f(.3, b - .06, H + .06), f(.3, b - .06, H + .36), f(-.3, b - .06, H + .36)))


def _panel(G, M, pos, tier, x, s, w, y0, y1, mat):
    """A board standing in the top tier's rows, square to the field."""
    p = pos(M[tier]); k = (np.abs(p[:, 0] - x) < w / 2) & (p[:, 2] * s > 0) & (np.abs(p[:, 1] - (y0 - .1)) < .3); v0 = np.abs(p[k][:, 2]).mean() if k.any() else 90.0; v1 = v0 + (y1 - y0) / .5 * .806
    _clear(G, M, pos, [tier], (x, 0), (0, s), w / 2, v0 + .2, v1, y0, y1, steps=False); z = s * (v0 + .45); a, b = (x + s * w / 2, x - s * w / 2)
    # as seen from the field: left to right runs +x on the west side's far view... the field looks along +s z, so its right is -s x
    G.add("merged", mat, quad((a, y0 - .3, z), (b, y0 - .3, z), (b, y1, z), (a, y1, z)), quv(0, 0, 1, 1)); zt = s * (v1 + .5); G.add("merged", "in_conc", quad((a, y1, z), (b, y1, z), (b, y1, zt), (a, y1, zt)) + quad((a, y0 - .3, z), (a, y0 - .3, zt), (a, y1, zt), (a, y1, z)) + quad((b, y0 - .3, z), (b, y0 - .3, zt), (b, y1, zt), (b, y1, z)))


def _backwall(G, R_back, R_top, I):
    """The dark wall behind the top row, right round, up to the roof."""
    from scipy.interpolate import LinearNDInterpolator
    TH = np.radians(np.arange(-180, 180.01, .625)); BK = at(R_back, TH, 0, -.15); WL = BK.copy()
    TWR = np.concatenate([p[2] for p in G.prims if p[0] == "merged" and p[1] in ("white", "paleglass")]); TWR = TWR[(TWR[..., 1].max(1) > 22) & (TWR[..., 1].min(1) < 29) & (np.abs(TWR[..., 0]).max(1) > 80)][:, :, [0, 2]]
    for i, t in enumerate(np.arctan2(WL[:, 2], WL[:, 0])):          # the corner towers' own walls cut in front of that line here and there: the dark wall keeps inside them
        u = np.array([math.cos(t), math.sin(t)]); a = TWR.reshape(-1, 2); b = TWR[:, [1, 2, 0]].reshape(-1, 2); e = b - a; det = u[0] * -e[:, 1] + u[1] * e[:, 0]; ok = np.abs(det) > 1e-6
        r = (a[:, 0] * -e[:, 1] + a[:, 1] * e[:, 0])[ok] / det[ok]; f = (u[0] * a[:, 1] - u[1] * a[:, 0])[ok] / det[ok]; r = r[(f >= 0) & (f <= 1) & (r > 90)]; r0 = math.hypot(WL[i, 0], WL[i, 2])
        if len(r) and r.min() - .15 < r0: WL[i, [0, 2]] = u * max(r.min() - .15, float(R_top(t)) - .5)
    r = np.hypot(WL[:, 0], WL[:, 2]); q = np.minimum(np.minimum(r, np.roll(r, 1)), np.roll(r, -1)); q = np.where(r - q > .3, q, r); WL[:, [0, 2]] *= (q / r)[:, None]      # and a step before a tower's end
    end_ = np.concatenate([p[2] for p in G.prims if p[0] == I and p[1] == "endroof"]).reshape(-1, 3); from_ = LinearNDInterpolator(end_[:, [0, 2]], end_[:, 1])(WL[:, 0], WL[:, 2]); low_ = np.minimum(np.where(np.isfinite(from_), from_ - .4, 28.4), 29.0)
    side = np.abs(WL[:, 0]) < XE + .4; V = []
    for i in range(len(WL) - 1): c0, c1 = (37.2, 37.2) if side[i] and side[i + 1] else (low_[i], low_[i + 1]); V += strip(WL[[i, i + 1]] * [1, 0, 1] + [0, 15.5, 0], np.array([[WL[i, 0], c0, WL[i, 2]], [WL[i + 1, 0], c1, WL[i + 1, 2]]]))[0]
    G.add("merged", "in_dark", V)


def _suite5g(G, M, pos):
    """The red-roofed suite in the city side's middle tier (2022 photo: the middle bay, from doorway to doorway)."""
    x0, x1, zf, zb = -4.55, 4.55, -84.2, -89.4; _clear(G, M, pos, ["mid"], ((x0 + x1) / 2, 0), (0, -1), (x1 - x0) / 2, -zf, -zb, 10.2, 14.2)
    y0, yh, yt = 10.4, 12.9, 14.0
    G.add("merged", "in_5g", quad((x0, yh, zf + .5), (x1, yh, zf + .5), (x1, yt, zf - 1.0), (x0, yt, zf - 1.0)), quv(0, 0, 1, 1)); G.add("merged", "in_room5g", quad((x0, y0 + .5, zf - 1.6), (x1, y0 + .5, zf - 1.6), (x1, yh, zf - 1.6), (x0, yh, zf - 1.6)), quv(0, 0, 1, 1))
    G.add("merged", "in_dark", quad((x0, y0, zf - 1.7), (x1, y0, zf - 1.7), (x1, yt, zf - 1.7), (x0, yt, zf - 1.7)) + quad((x0, y0, zf), (x1, y0, zf), (x1, y0, zf - 1.7), (x0, y0, zf - 1.7)) + quad((x0, y0 - .5, zf), (x1, y0 - .5, zf), (x1, y0 + .5, zf), (x0, y0 + .5, zf)))
    V = []
    for x in (x0, x1): V += quad((x, y0 - .5, zf), (x, y0 - .5, zb), (x, yt, zb), (x, yh, zf))
    G.add("merged", "in_conc", V + quad((x0, yt, zf - 1.0), (x1, yt, zf - 1.0), (x1, yt, zb), (x0, yt, zb)))


def _booth(G, M, pos, R, t, half, y0, yh, yt, mat):
    """A lit serving box standing in the middle tier's rows: a sign over its open front, counter, side walls, flat roof."""
    P0 = at(R, t, 0)[[0, 2]]; d = -np.array([math.cos(t), math.sin(t)]) * -1; n = np.array([-d[1], d[0]]); a = .02 + .82 * (y0 - 10.3975) / .4375 + .4; b = a + 5.6
    f = lambda u, v, y: np.array([P0[0] + n[0] * u + d[0] * v, y, P0[1] + n[1] * u + d[1] * v]); _clear(G, M, pos, ["mid"], P0, d, half, a, b, y0 - .2, yt + .8)
    G.add("merged", mat, quad(f(-half, a + .2, yh), f(half, a + .2, yh), f(half, a + .2, yt), f(-half, a + .2, yt)), quv(0, 0, 1, 1)); G.add("merged", "in_room", quad(f(-half, a + 2.2, y0 + 1.0), f(half, a + 2.2, y0 + 1.0), f(half, a + 2.2, yh), f(-half, a + 2.2, yh)), quv(0, 0, 1, 1))
    G.add("merged", "in_dark", quad(f(-half, a + .5, y0 - .4), f(half, a + .5, y0 - .4), f(half, a + .5, y0 + 1.0), f(-half, a + .5, y0 + 1.0)) + quad(f(-half, a + .5, y0 + 1.0), f(half, a + .5, y0 + 1.0), f(half, a + 2.2, y0 + 1.0), f(-half, a + 2.2, y0 + 1.0)) + quad(f(-half, a, y0 - .02), f(half, a, y0 - .02), f(half, a + .5, y0 - .02), f(-half, a + .5, y0 - .02)))
    V = quad(f(-half, a + .2, yt), f(half, a + .2, yt), f(half, b, yt), f(-half, b, yt))
    for s in (-half, half): V += quad(f(s, a, y0 - .4), f(s, b, y0 - .4), f(s, b, yt), f(s, a + .2, yt))
    G.add("merged", "in_doorwall", V)


def _race(G, M, pos, z0, z1):
    """The players' way out at the north end's corner: straight in along the ground's length, plain walls rising with the rows, a pale steel-framed
    doorway at its back under a dark beam, the roof over the tunnel flat behind the beam (both photos: walls at z 40.6 and 34.6, frame 3.4 high, beam 3.6 to 4.8)."""
    zc, half, xb, top, yr = (z0 + z1) / 2, (z1 - z0) / 2, -87.6, 3.5, 4.75; pl = pos(M["lo"]); fl = pl[(pl[:, 0] < 0) & (pl[:, 1] < .3)]
    xf = {z: float(fl[np.abs(fl[:, 2] - z) < 1.2][:, 0].max()) + .62 for z in (z0, z1)}; x0 = max(xf.values()); L = x0 - xb; back = 5.4
    _clear(G, M, pos, ["lo", "mred", "mwhite"], (x0, zc), (-1, 0), half + .1, -1.0, L + back, -.6, 4.45, steps=False); _clear(G, M, pos, [], (x0, zc), (-1, 0), half + .02, -1.0, L + back, -.6, yr, over=lambda v: yr + .02)
    V = []; h = lambda x, z: 1.25 + (4.25 - 1.25) * (xf[z] - x) / (xf[z] - xb)
    for z, o in ((z0, -.24), (z1, .24)):
        a, b = xf[z], xb; e = b - back
        for u in (z, z + o): V += quad((a, -.3, u), (b, -.3, u), (b, h(b, z), u), (a, h(a, z), u))
        V += quad((a, h(a, z), z), (a, h(a, z), z + o), (b, h(b, z), z + o), (b, h(b, z), z)) + quad((a, -.3, z), (a, -.3, z + o), (a, h(a, z), z + o), (a, h(a, z), z)) + quad((b, -.3, z + o), (e, -.3, z + o), (e, yr, z + o), (b, yr, z + o))
        G.add("merged", "in_doorwall", quad((b, -.3, z), (e, -.3, z), (e, top, z), (b, top, z)))
    a, b = z0 - .24, z1 + .24; e = xb - back; G.add("merged", "in_conc", V + quad((xb - .3, yr, a), (xb - .3, yr, b), (e, yr, b), (e, yr, a)))
    G.add("merged", "in_doorfloor", quad((x0, -.06, z0), (x0, -.06, z1), (e, -.06, z1), (e, -.06, z0)))
    G.add("merged", "in_dark", box((xb - .1, (top + .1 + yr) / 2, zc), (.25, 0, 0), (0, (yr - top - .1) / 2, 0), (0, 0, half + .3)) + quad((xb, top, z0), (xb, top, z1), (e, top, z1), (e, top, z0))); G.add("merged", "in_dark", quad((e, -.3, z0), (e, -.3, z1), (e, top, z1), (e, top, z0)))
    G.add("merged", "in_raceframe", beam((xb + .1, top, z0 + .05), (xb + .1, top, z1 - .05), .2) + beam((xb + .1, -.05, z0 + .12), (xb + .1, top, z0 + .12), .2) + beam((xb + .1, -.05, z1 - .12), (xb + .1, top, z1 - .12), .2))


# ------------------------------------------------------------------------------------------------ the rows behind the north goals
NW0, NW1 = 169.0, 193.0             # the bearings between which the model had them too low


def _half(a, sgn):
    """The half-space of bearings past a (sgn 1) or short of it (-1), for cut()."""
    t = math.radians(a); return (np.array([math.sin(t), 0, -math.cos(t)]) * sgn, 0.0)


def _north_deck(G):
    """The lower rows behind the north goals climbed at half their neighbours' slope and stopped 3 m short of the tier above; both photos show them
    running on level with either side. The two ends are the same shape, so the south end's rows are turned round for them."""
    for p in G.prims:
        if p[0] != "merged" or p[1] not in ("riser", "tread", "soffit", "concrete"): continue
        m = p[2].mean(1); r = np.hypot(m[:, 0], m[:, 2]); low = (r > 84) & (r < 104) & (p[2][..., 1].max(1) < 6.75); b = np.degrees(np.arctan2(m[:, 2], m[:, 0])) % 360
        k = low & (np.abs(b - 181) < 20); q = low & (np.abs((b + 1 + 180) % 360 - 180) < 20); V, U, N = p[2][q][:, ::-1] * [-1, 1, 1], p[4][q][:, ::-1], p[3][q][:, ::-1] * [-1, 1, 1]
        for pl in (_half(NW0, -1), _half(NW1, 1)): V, U, N = cut(V, U, N, [pl])
        A = cut(p[2][k], p[4][k], p[3][k], [_half(NW0, 1), _half(NW1, -1)]); print("north rows", p[1], k.sum(), "->", len(A[0]), "+", len(V))
        p[2], p[4], p[3] = np.r_[p[2][~k], A[0], V], np.r_[p[4][~k], A[1], U], np.r_[p[3][~k], A[2], N]


def _behind_boards(G, gap=.12):
    """The game stands its ring of advertising boards 1 m in from the fence (GroundModels.SIGNS_IN); the front row's concrete reached up to
    .8 m past it at both ends and cut the boards. All of it ends just behind them."""
    c = json.load(open(os.path.join(ROOT, "data", "ground_boundaries.json")))["grounds"]["marvel"]["fence"]; turn = math.radians(FR[2])
    ring = lambda t: c[0] + sum(c[2 * k - 1] * np.cos(k * t) + c[2 * k] * np.sin(k * t) for k in range(1, (len(c) - 1) // 2 + 1)) - 1.0 + gap
    ax, az = (m2w(np.array([[FR[0] + q[0], FLOOR, FR[1] + q[1]]]))[0] - m2w(np.array([[FR[0], FLOOR, FR[1]]]))[0] for q in ((math.cos(turn), math.sin(turn)), (-math.sin(turn), math.cos(turn)))); o = m2w(np.array([[FR[0], FLOOR, FR[1]]]))[0]
    for p in G.prims:
        if p[0] != "merged" or p[1] not in ("riser", "tread", "soffit", "concrete", "in_conc", "in_doorwall"): continue
        q = p[2] - o; x, z = q @ ax, q @ az; t = np.arctan2(z, x); k = ((ring(t) - np.hypot(x, z)).max(1) > 0) & (p[2][..., 1].min(1) < 1.6) & (p[2][..., 1].max(1) > .05)
        if not k.any(): continue
        V, U, N = [p[2][~k]], [p[4][~k]], [p[3][~k]]
        for i in np.where(k)[0]:
            m = math.atan2(z[i].mean(), x[i].mean()); e = 1e-3; pt = lambda s: (ax * math.cos(s) + az * math.sin(s)) * ring(s) + o; d = pt(m + e) - pt(m - e); n = np.cross(d, [0, 1.0, 0]); n /= np.linalg.norm(n); n *= np.sign(n @ (pt(m) - o))
            a_, b_, c_ = cut(p[2][i:i + 1], p[4][i:i + 1], p[3][i:i + 1], [(n, float(n @ pt(m)))]); V.append(a_); U.append(b_); N.append(c_)
        p[2], p[4], p[3] = np.concatenate(V), np.concatenate(U), np.concatenate(N); print("behind the boards", p[1], int(k.sum()), "->", len(p[2]) - int((~k).sum()))


def _north_seats(M):
    pos = lambda S: m2w(S[:, [3, 7, 11]]); C = np.array([[CO, 0, SI], [0, 1, 0], [-SI, 0, CO]]); F = np.diag([-1.0, 1, 1]); new = []
    for t in ("lo", "mred", "mwhite"):
        p = pos(M[t]); b = np.degrees(np.arctan2(p[:, 2], p[:, 0])); S = M[t][(p[:, 0] > 0) & (180 - b > NW0) & (180 - b < NW1)]; R = S.reshape(-1, 3, 4).copy()
        R[:, :, 3] = w2m(pos(S) * [-1, 1, 1]); R[:, :, :3] = C.T @ F @ C @ R[:, :, :3] @ F; new.append(R.reshape(-1, 12)); b %= 360; k = (p[:, 0] < 0) & (b > NW0) & (b < NW1); M[t] = M[t][~k]; print("north seats", t, k.sum(), "->", len(S))
    M["lo"] = np.concatenate([M["lo"], *new])


def _dugouts(G, M, pos):
    """The interchange benches on the members' wing: two long red benches under red-edged roofs, the race between them."""
    pl = pos(M["lo"]); w = (pl[:, 2] > 0) & (np.abs(pl[:, 0]) < 9); zf = pl[w][:, 2].min()
    _clear(G, M, pos, ["lo"], (0, 0), (0, 1), 6.7, zf - .6, zf + 3.0, -.2, 1.35)
    for x0, x1 in ((-6.6, -1.6), (1.6, 6.6)):
        z0 = zf - .15; zb = zf + 2.9; G.add("merged", "in_dark", quad((x0, -.3, zb), (x1, -.3, zb), (x1, 1.75, zb), (x0, 1.75, zb)) + quad((x0, -.12, z0), (x1, -.12, z0), (x1, -.12, zb), (x0, -.12, zb)))
        G.add("merged", "in_red", box(((x0 + x1) / 2, .35, zb - .5), ((x1 - x0) / 2 - .1, 0, 0), (0, .05, 0), (0, 0, .22)) + box(((x0 + x1) / 2, .68, zb - .25), ((x1 - x0) / 2 - .1, 0, 0), (0, .24, 0), (0, 0, .04)) + box(((x0 + x1) / 2, 1.86, z0 + 1.1), ((x1 - x0) / 2, 0, 0), (0, .12, 0), (0, 0, .06)))
        G.add("merged", "in_conc", box(((x0 + x1) / 2, 1.82, (z0 + 1.15 + zb) / 2), ((x1 - x0) / 2, 0, 0), (0, .06, 0), (0, 0, (zb - z0 - 1.15) / 2)) + box((x0, .75, (z0 + 1 + zb) / 2), (.08, 0, 0), (0, 1.05, 0), (0, 0, (zb - z0 - 1) / 2)) + box((x1, .75, (z0 + 1 + zb) / 2), (.08, 0, 0), (0, 1.05, 0), (0, 0, (zb - z0 - 1) / 2)))
    # the race: a way in under the rows behind, concrete walls either side
    half = 1.35; _clear(G, M, pos, ["lo"], (0, 0), (0, 1), half, zf - .6, zf + 8.2, -.2, 3.6); V = []; zb = zf + 8.0
    for s in (-1, 1):
        for u in (half, half + .2): V += quad((s * u, -.3, zf - .1), (s * u, -.3, zb), (s * u, 3.75, zb), (s * u, 1.0, zf - .1))
        V += quad((s * half, 1.0, zf - .1), (s * (half + .2), 1.0, zf - .1), (s * (half + .2), 3.75, zb), (s * half, 3.75, zb))
    G.add("merged", "in_conc", V + quad((-half, 2.4, zb), (half, 2.4, zb), (half, 3.75, zb), (-half, 3.75, zb))); G.add("merged", "in_door", quad((-half, -.3, zb), (half, -.3, zb), (half, 2.4, zb), (-half, 2.4, zb))); G.add("merged", "paving", quad((-half, -.1, zf - .1), (half, -.1, zf - .1), (half, -.1, zb), (-half, -.1, zb)))


def _corners(G, M, pos, R_up):
    """The four corner boxes. The model had a screen in each; the photos show screens north-west and south-east, glass control boxes
    north-east and south-west. All hang 1.1 m lower and 1.7 m further along than the model had them; the rows under them stop at a wall
    with the box's own windows and doors in it."""
    for p in G.prims:
        if p[0] != "merged" or p[1] not in ("screen", "signblack", "atlas1"): continue
        m = p[2].mean(1); c = (np.abs(m[:, 0]) > 70) & (np.abs(m[:, 0]) < 84) & (np.abs(m[:, 2]) > 56) & (np.abs(m[:, 2]) < 72) & (m[:, 1] > 20.5) & (m[:, 1] < 31)
        if p[1] == "atlas1": keep = ~c
        elif p[1] == "screen": keep = ~(c & (m[:, 0] * m[:, 2] > 0))
        else: keep = np.ones(len(m), bool)
        p[2][c] += np.stack([np.sign(m[c][:, 0]) * 1.2, np.full(c.sum(), -1.1), np.sign(m[c][:, 0]) * 1.2], 1)[:, None]
        p[2], p[3], p[4] = p[2][keep], p[3][keep], p[4][keep]
        if p[1] == "signblack": case = p[2]
    for sx in (-1, 1):
        for sz in (-1, 1):
            m = case.mean(1); V = case[(np.sign(m[:, 0]) == sx) & (np.sign(m[:, 2]) == sz) & (np.abs(m[:, 2]) > 56) & (np.abs(m[:, 0]) > 70) & (m[:, 1] > 19) & (m[:, 1] < 30)].reshape(-1, 3)
            q = V[:, [0, 2]]; c = (q.max(0) + q.min(0)) / 2; n = -c / np.linalg.norm(c); r = np.array([n[1], -n[0]])      # r: to the right as seen from the field
            u = (q - c) @ r; v = (q - c) @ n; h = u.max() - .02; f = lambda a, y, o=.1: np.array([c[0] + r[0] * a + n[0] * (v.max() + o), y, c[1] + r[1] * a + n[1] * (v.max() + o)])
            y1 = V[:, 1].max(); wm = h * (.74 if sx * sz > 0 else 1.0)
            G.add("merged", "in_mark", quad(f(-h, y1 - 1.75), f(-h + 2 * wm, y1 - 1.75), f(-h + 2 * wm, y1 + .05), f(-h, y1 + .05)), quv(0, .04, 1, .96))
            if sx * sz > 0:
                G.add("merged", "in_clock", quad(f(-h + 2 * wm, y1 - 1.75), f(h, y1 - 1.75), f(h, y1 + .05), f(-h + 2 * wm, y1 + .05)), quv(0, 0, 1, 1)); G.add("merged", "in_ctrl", quad(f(-h, y1 - 8.4), f(h, y1 - 8.4), f(h, y1 - 1.75), f(-h, y1 - 1.75)), quv(0, 0, 1, 1))
            # what carries it: the rows stop six up, at a dark wall 17.7 m high with the windows (screens) or doors (control boxes)
            yb = V[:, 1].min(); d = -n; t = math.atan2(c[1], c[0]); rw = R_up(t) + .1 + .806 * 4.6; P0 = d * rw; hw = h + 1.4; dep = 13.5; g = lambda a, o, y: np.array([P0[0] + r[0] * a + d[0] * o, y, P0[1] + r[1] * a + d[1] * o])
            _clear(G, M, pos, ["up"], P0, d, hw, 0.0, dep + 3, 17.3, 27.5); G.add("merged", "in_navy", quad(g(-hw, 0, 17.0), g(hw, 0, 17.0), g(hw, 0, yb + .3), g(-hw, 0, yb + .3)) + quad(g(-hw, 0, yb + .3), g(hw, 0, yb + .3), g(hw, dep, yb + .3), g(-hw, dep, yb + .3)))
            for a0, a1 in ((-.66, -.16), (.02, .4)): G.add("merged", "in_window" if sx * sz < 0 else "in_door", quad(g(a0 * h, -.05, 17.75), g(a1 * h, -.05, 17.75), g(a1 * h, -.05, 20.1), g(a0 * h, -.05, 20.1)), quv(0, 0, 1, 1))
            for e in (-hw, hw): G.add("merged", "in_navy", quad(g(e, 0, 17.0), g(e, dep, 17.0), g(e, dep, yb + .3), g(e, 0, yb + .3)))
            for e in (-hw + .04, hw - .04):              # the cut ends of the rows either side: a dark wall down from the steps
                o = np.arange(0, dep + .1, .806); ys = np.minimum(17.88 + .7235 * o, 25.4) - .2; G.add("merged", "in_dark", strip(np.array([g(e, x, 15.5) for x in o]), np.array([g(e, x, y) for x, y in zip(o, ys)]))[0])
            for e in (-h, h): G.add("merged", "in_navy", quad(g(e, 0, yb), g(e, dep, yb), g(e, dep, y1 - .3), g(e, 0, y1 - .3)))


if __name__ == "__main__":
    main()
