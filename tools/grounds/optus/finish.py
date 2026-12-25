"""Optus Stadium: the last step after build.py. Entrances, seats, suite walls, box seats and front railings, to real photos.

    python tools/grounds/optus/finish.py --glb <build.py's optus.glb> --seats <its optus_seats.npz> --up <folder with
        seats_seat_up_*.bin> --out assets/grounds/optus

25 Dec 2026, director: "audit the marvel stadium model now and fix ... and optus stadium". Looks only. From photo 2a
("Perth Stadium opening 210118 gnangarra-10", 7360 px wide, read seat by seat from its own solved spot) and "DDD Perth,
stadium 01" (3 October 2026, the empty ground), both Wikimedia Commons:
  - the middle and lower seats are build.py's own, each on its tread (the shipped files stood half a metre off the
    rebuilt middle tier, its front rows buried);
  - lower tier: grey seats, tan ones among them thickening to the back rows, none in the front five; middle tier: tan,
    with grey ones in its front rows only (shares measured per row in 2a);
  - an entrance under every aisle of the top tier and of the ends' middle tier: a slot cut into the rows between two
    sloping concrete walls, a dark doorway at its back, a landing over it, stairs up both sides (build.py stood the
    middle tier's midway between aisles, and the top tier had none);
  - the box seats in the middle tier: low white counters in front of every second row with one return each, between
    sloping white kerbs (they were solid white walls that hid the seats);
  - sloping grey walls between the suites' balcony seats; a railing along the top tier's front.
No photo pixels: plain paints.
"""
import argparse, glob, io, json, math, os, struct, sys
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bronze
import stack, gantry, front

SEAT = 0.5                       # seat pitch along a row (build.py)
NEW = {"suite_wall": (146, 145, 145), "front_rail": (149, 141, 121), "door_dark": (80, 74, 67), "door_sign": (22, 22, 24),
       "rail_pale": (113, 107, 99), "strut": (91, 92, 89), "strut_dark": (84, 93, 80), "tunnel_white": (165, 158, 158), "bench_grey": (150, 148, 150), "lounge_glass": (99, 97, 48), "counter": (91, 89, 95), "hoop": (104, 98, 85), "optus_led": (164, 252, 248), "sign_teal": (52, 132, 142), "gantry_lamp": (178, 180, 184)}


# ------------------------------------------------------------------------------------------------ glb in and out
class Glb:
    """A glTF binary whose primitives can be read, dropped and added; everything untouched is copied as it is."""
    def __init__(self, path):
        b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]
        self.j = json.loads(b[20:20 + n]); self.b = b[28 + n:]; self.extra = []; self.name = [m["name"] for m in self.j["materials"]]

    def raw(self, i):
        v = self.j["bufferViews"][i]
        if "_b" in v: return v["_b"]
        o = v.get("byteOffset", 0); return self.b[o:o + v["byteLength"]]

    def acc(self, i):
        a = self.j["accessors"][i]; c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]; t = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]]
        return np.frombuffer(self.raw(a["bufferView"]), t, a["count"] * c, a.get("byteOffset", 0)).reshape(-1, c)

    def node(self, name): return next(n for n in self.j["nodes"] if n.get("name") == name)

    def prim(self, node, mat):
        m = self.j["meshes"][self.node(node)["mesh"]]["primitives"]; return m, next((k for k, p in enumerate(m) if self.name[p["material"]] == mat), None)

    def tris(self, node, mat):
        m, k = self.prim(node, mat); p = m[k]; i = self.acc(p["indices"]).ravel(); a = p["attributes"]
        return [self.acc(a[s])[i].reshape(-1, 3, w).astype(float) if s in a else None for s, w in (("POSITION", 3), ("NORMAL", 3), ("TEXCOORD_0", 2))]

    def _add(self, A, typ, ct, tgt, mm=False):
        self.j["bufferViews"].append(dict(buffer=0, byteLength=A.nbytes, target=tgt, _b=A.tobytes()))
        self.j["accessors"].append(dict(bufferView=len(self.j["bufferViews"]) - 1, componentType=ct, count=len(A), type=typ, **(dict(min=A.min(0).tolist(), max=A.max(0).tolist()) if mm else {})))
        return len(self.j["accessors"]) - 1

    def put(self, node, mat, V, N=None, UV=None):
        """The primitive `mat` of `node` becomes these triangles (none: it goes)."""
        m, k = self.prim(node, mat) if mat in self.name else (self.j["meshes"][self.node(node)["mesh"]]["primitives"], None)
        if k is not None: del m[k]
        V = np.asarray(V, float).reshape(-1, 3, 3)
        if not len(V): return
        if N is None:
            n = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); L = np.linalg.norm(n, axis=1); g = L > 1e-9; V = V[g]; N = np.repeat((n[g] / L[g][:, None])[:, None], 3, 1)
        if mat not in self.name:
            self.j["materials"].append(dict(name=mat, doubleSided=True, pbrMetallicRoughness=dict(baseColorFactor=[round((c / 255) ** 2.2, 5) for c in NEW[mat]] + [1.0], metallicFactor=0.0, roughnessFactor=0.85))); self.name.append(mat)
        K = np.c_[np.round(V.reshape(-1, 3), 4), np.round(N.reshape(-1, 3), 3)]; K = K if UV is None else np.c_[K, UV.reshape(-1, 2)]
        _, a, inv = np.unique(K, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); A = K[a].astype("<f4"); big = len(A) > 65534
        at = dict(POSITION=self._add(A[:, :3].copy(), "VEC3", 5126, 34962, True), NORMAL=self._add(A[:, 3:6].copy(), "VEC3", 5126, 34962))
        if UV is not None: at["TEXCOORD_0"] = self._add(A[:, 6:8].copy(), "VEC2", 5126, 34962)
        m.append(dict(attributes=at, indices=self._add(inv.astype("<u4" if big else "<u2"), "SCALAR", 5125 if big else 5123, 34963), material=self.name.index(mat)))

    def drop(self, node, mat, go):
        """Triangles out of a primitive, its points and all it carries (vertex colours too) left as they are."""
        m, k = self.prim(node, mat); i = self.acc(m[k]["indices"]).reshape(-1, 3)[~go]
        if len(i): m[k]["indices"] = self._add(i.ravel().copy(), "SCALAR", self.j["accessors"][m[k]["indices"]]["componentType"], 34963)
        else: del m[k]

    def like(self, new, old):
        """A material of its own name with another's look."""
        if new not in self.name: self.j["materials"].append(dict(self.j["materials"][self.name.index(old)], name=new)); self.name.append(new)

    def save(self, path):
        j = self.j; used = [p for me in j["meshes"] for p in me["primitives"]]; am = {}; vm = {}; accs, views, out = [], [], bytearray()
        def view(i):
            if i not in vm:
                b = self.raw(i); v = {k: x for k, x in j["bufferViews"][i].items() if k != "_b"}
                while len(out) % 4: out.append(0)
                v["byteOffset"] = len(out); out.extend(b); vm[i] = len(views); views.append(v)
            return vm[i]
        def acc(i):
            if i not in am: a = dict(j["accessors"][i]); a["bufferView"] = view(a["bufferView"]); am[i] = len(accs); accs.append(a)
            return am[i]
        for p in used: p["attributes"] = {k: acc(i) for k, i in p["attributes"].items()}; p["indices"] = acc(p["indices"])
        for im in j.get("images", []): im["bufferView"] = view(im["bufferView"])
        while len(out) % 4: out.append(0)
        g = dict(j, accessors=accs, bufferViews=views, buffers=[dict(byteLength=len(out))]); s = json.dumps(g, separators=(",", ":")).encode(); s += b" " * (-len(s) % 4)
        with open(path, "wb") as f: f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(s) + len(out)) + struct.pack("<II", len(s), 0x4E4F534A) + s + struct.pack("<II", len(out), 0x004E4942) + out)


# ------------------------------------------------------------------------------------------------ shapes
def quad(a, b, c, d): return [[a, b, c], [a, c, d]]


def beam(a, b, w, h):
    a, b = np.asarray(a, float), np.asarray(b, float); d = (b - a) / np.linalg.norm(b - a); u = np.cross(d, [0, 1.0, 0]); u = np.array([1.0, 0, 0]) if np.linalg.norm(u) < 1e-3 else u / np.linalg.norm(u); v = np.cross(u, d)
    r = [u * sx * w / 2 + v * sy * h / 2 for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; T = quad(*(a + p for p in r)) + quad(*(b + p for p in r))
    for i in range(4): T += quad(a + r[i], a + r[(i + 1) % 4], b + r[(i + 1) % 4], b + r[i])
    return T


def prism(P, side, w):
    """The upright plate of outline P (points), w thick, centred, `side` its unit normal."""
    A, B = [np.asarray(p, float) - side * w / 2 for p in P], [np.asarray(p, float) + side * w / 2 for p in P]; T = []
    for i in range(1, len(P) - 1): T += [[A[0], A[i], A[i + 1]], [B[0], B[i], B[i + 1]]]
    for i in range(len(P)): k = (i + 1) % len(P); T += quad(A[i], A[k], B[k], B[i])
    return T


def cut(V, UV, N, planes):
    """Triangles less the convex prism inside every plane (n, d: inside where p.n < d)."""
    s = np.stack([V @ n - d for n, d in planes]); touch = (s.min(2) < -1e-6).all(0); out = [(V[~touch], UV[~touch], N[~touch])]; oV, oU, oN = [], [], []
    for t in np.where(touch)[0]:
        P = [(V[t, i], UV[t, i]) for i in range(3)]
        for n, d in planes:
            ins, outs = [], []
            for a, b in zip(P, P[1:] + P[:1]):
                sa, sb = a[0] @ n - d, b[0] @ n - d; (ins if sa < 0 else outs).append(a)
                if (sa < 0) != (sb < 0): f = sa / (sa - sb); m = (a[0] + f * (b[0] - a[0]), a[1] + f * (b[1] - a[1])); ins.append(m); outs.append(m)
            for i in range(1, len(outs) - 1): oV.append([outs[0][0], outs[i][0], outs[i + 1][0]]); oU.append([outs[0][1], outs[i][1], outs[i + 1][1]]); oN.append(N[t])
            P = ins
            if len(P) < 3: break
    if oV: out.append((np.array(oV), np.array(oU), np.array(oN)))
    return tuple(np.concatenate([o[i] for o in out]) for i in range(3))


# ------------------------------------------------------------------------------------------------ what the build drew
def step_rows(V, c, per):
    """build.py's aisle steps: a list of rows {F front of the tread, K its back, d outward, z tread, h rise, i box}."""
    B = V.reshape(-1, per, 3, 3); R = []
    for i, b in enumerate(B[:, :12]):
        p = np.unique(np.round(b.reshape(-1, 3), 3), axis=0); z = p[:, 1].min(); q = np.unique(np.round(p[:, [0, 2]], 2), axis=0); q = np.array([p[(abs(p[:, 0] - x) < .02) & (abs(p[:, 2] - y) < .02)][0][[0, 2]] for x, y in q])
        if len(q) != 4: q = np.unique(p[:, [0, 2]], axis=0)[:4]
        o = q.mean(0) - c; o /= np.linalg.norm(o); s = np.argsort((q - c) @ o); m0, m1 = q[s[:2]].mean(0), q[s[2:]].mean(0); d = m1 - m0; L = np.linalg.norm(d); d /= L
        R.append(dict(F=m0 - d * L, K=m1, d=d, z=z, h=2 * (p[:, 1].max() - z), i=i))
    return R


def aisles(R):
    """The rows of each aisle, front to back."""
    R = sorted(R, key=lambda r: r["z"]); used = set(); A = []; F = np.array([r["F"] for r in R]); Z = np.array([r["z"] for r in R])
    for i, r in enumerate(R):
        if i in used: continue
        a = [r]; used.add(i)
        while True:
            q = a[-1]; k = np.where((np.hypot(*(F - q["K"]).T) < .35) & (abs(Z - q["z"] - q["h"]) < .12))[0]; k = [x for x in k if x not in used]
            if not k: break
            used.add(k[0]); a.append(R[k[0]])
        A.append(a)
    return A


class Work:
    def __init__(self): self.g = {}; self.boxes = []; self.cuts = []; self.mouths = []
    def add(self, mat, T): self.g.setdefault(mat, []).extend(T)
    def room(self, P0, d, half, v0, v1, z0, z1): self.boxes.append((P0, d, half, v0, v1, z0, z1))


def entrance(W, a, k, n, mat, drop):
    """An entrance under aisle a (rows front to back): its landing on row k, its roof level with row k+n."""
    top = mat == "aisle_step_up"; lo, hi, first = a[k], a[k + n], a[k + 1]; P0, d = first["F"], hi["F"] - first["F"]; L = np.linalg.norm(d); d = d / L; s = np.array([-d[1], d[0]]); zf, zr = lo["z"], hi["z"]
    p = lambda u, v, y: np.array([P0[0] + s[0] * u + d[0] * v, y, P0[1] + s[1] * u + d[1] * v]); half, t, stair = .98, .14, 1.15; back = L - .55; edge = half + t + stair; S3 = np.array([s[0], 0, s[1]]); D3 = np.array([d[0], 0, d[1]])
    tread = np.linalg.norm(lo["K"] - lo["F"])
    o = np.array([P0[0], 0, P0[1]]); Y = np.array([0, 1.0, 0]); W.cuts.append([(S3, S3 @ o + half), (-S3, -(S3 @ o) + half), (D3, D3 @ o + L), (-D3, -(D3 @ o) + .03), (Y, zr - .02), (-Y, -zf - .02)])
    W.add("suite_wall", quad(p(-half, -.42, zf + .01), p(half, -.42, zf + .01), p(half, back + .12, zf + .01), p(-half, back + .12, zf + .01)) + quad(p(-half, -.42, zf - .3), p(half, -.42, zf - .3), p(half, -.42, zf + .01), p(-half, -.42, zf + .01)))                                  # floor
    for q in (-1, 1):                       # the sloping walls
        u = q * (half + t / 2); W.add("portal_white", prism([p(u, -.35, zf), p(u, -.35, zf + .6), p(u, back, zr + .34), p(u, L, zr + .34), p(u, L, zr), p(u, L, zf)], S3, t))
        A, B, C = p(u, -.3, zf + 1.15), p(u, back, zr + 1.0), p(u, L, zr + 1.0); W.add("front_rail", stack.bar(A, B, .05) + stack.bar(B, C, .05) + stack.bar(p(u, -.3, zf + .5), A, .05) + stack.bar(p(u, back, zr + .3), B, .05))
        c = q * (half + t + stair / 2)      # stairs up beside it, a hoop at their foot
        for r in a[k + 1:k + n]:
            v0 = (r["F"] - P0) @ d; v1 = (r["K"] - P0) @ d; m = (v0 + v1) / 2; x = stair / 2; W.add(mat, box8(p, c - x, c + x, m, v1, r["z"], r["z"] + r["h"] / 2))
            if mat == "aisle_step_mid": W.add(mat, box8(p, c - x, c + x, v0, m, r["z"], r["z"] + .02))
        for c, x, v, z in ([(q * 1.5, .67, -tread + .1, zf), (q * 1.25, .62, -2 * tread + .1, a[k - 1]["z"])] if top else [(c, .5, -tread + .12, zf)]):
            h0, h1 = p(c - x, v, z), p(c + x, v, z); up = np.array([0, 1.05, 0]); W.add("hoop", stack.bar(h0, h0 + up, .05) + stack.bar(h1, h1 + up, .05) + stack.bar(h0 + up, h1 + up, .05))
    x = half - .01 if top else .68; top = zf + 1.95; w = half
    W.add("portal_white", quad(p(-w, back, top), p(w, back, top), p(w, back, zr + .34), p(-w, back, zr + .34)) + quad(p(-w, back, zr + .34), p(w, back, zr + .34), p(w, back + .14, zr + .34), p(-w, back + .14, zr + .34)) + quad(p(-w, back + .14, zr), p(w, back + .14, zr), p(w, back + .14, zr + .34), p(-w, back + .14, zr + .34))
          + quad(p(-w, back + .1, zr + .01), p(w, back + .1, zr + .01), p(w, L + .02, zr + .01), p(-w, L + .02, zr + .01)))
    W.add("door_dark", quad(p(-x, back + .12, zf), p(x, back + .12, zf), p(x, back + .12, top), p(-x, back + .12, top))); W.add("portal_white", sum([quad(p(q * x, back, zf), p(q * w, back, zf), p(q * w, back, top), p(q * x, back, top)) + quad(p(q * x, back, zf), p(q * x, back + .12, zf), p(q * x, back + .12, top), p(q * x, back, top)) for q in (-1, 1)], [])); W.add("door_sign", quad(p(-.32, back - .02, top + .12), p(.32, back - .02, top + .12), p(.32, back - .02, top + .42), p(-.32, back - .02, top + .42)))
    W.add("front_rail", stack.bar(p(-w, back, zr + 1.0), p(w, back, zr + 1.0), .05)); W.room(P0, d, edge + .04, -tread - .02, (hi["K"] - P0) @ d - .1, zf - .1, zr + .1)
    for r in a[k + 1:k + n]: drop.add(r["i"])


def box8(p, u0, u1, v0, v1, z0, z1):
    q = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]; T = quad(*(p(u, v, z1) for u, v in q))
    for i in range(4): a, b = q[i], q[(i + 1) % 4]; T += quad(p(*a, z0), p(*b, z0), p(*b, z1), p(*a, z1))
    return T


# ------------------------------------------------------------------------------------------------ main
def main():
    ap = argparse.ArgumentParser(); [ap.add_argument("--" + k, required=True) for k in ("glb", "seats", "up", "out")]; o = ap.parse_args(); os.makedirs(o.out, exist_ok=True)
    G = Glb(o.glb); W = Work(); D = np.load(o.seats); s = D["seat"]; cls = D["cls"].astype(str); keep = ~np.char.startswith(cls, "seat_up"); c = np.array([s[:, 0].mean(), -s[:, 1].mean()])
    Q = np.stack([s[:, 0], s[:, 2], -s[:, 1], s[:, 3], -s[:, 4]], 1)[keep]; tier = np.where(cls[keep] == "seat_lo_grey", np.where(Q[:, 1] < 9.05, "lo", "suite"), "mid").astype("<U6")     # x, floor, z, facing x, facing z
    U = [np.fromfile(os.path.join(o.up, "seats_seat_up_%s.bin" % k), "<f4").reshape(-1, 12).astype(float) for k in ("pale", "dark")]; U = np.concatenate([np.c_[u[:, [3, 7, 11, 8]], -u[:, 10], np.full(len(u), k)] for k, u in enumerate(U)])      # the same, and 1 for a dark seat
    B = stack.Bowl(D, G)
    # the middle tier's old entrances, midway between aisles: seats again
    old = G.tris("portals", "portal_inside")[0]; fl = old[abs(np.cross(old[:, 1] - old[:, 0], old[:, 2] - old[:, 0])[:, 1]) > .05]; fl = fl.reshape(-1, 2, 3, 3); fill = []
    for f in fl:
        m = f.reshape(-1, 3).mean(0); d = m[[0, 2]] - c; d /= np.linalg.norm(d); t = np.array([-d[1], d[0]]); q = Q[(tier == "mid") & (abs(Q[:, 1] - f[..., 1].min()) < .06)]; r = q[:, [0, 2]] - m[[0, 2]]; u, v = r @ t, r @ d; k = (abs(v) < .8) & (abs(u) < 3.0)
        a, b = q[k & (u < 0)], q[k & (u > 0)]
        if not len(a) or not len(b): continue
        a, b = a[np.argmax(u[k & (u < 0)])], b[np.argmin(u[k & (u > 0)])]; g = np.linalg.norm(b[[0, 2]] - a[[0, 2]]); n = int(round(g / SEAT)) - 1; fill += [a + (b - a) * (i + 1) / (n + 1) for i in range(n)]
    Q = np.r_[Q, np.array(fill)]; tier = np.r_[tier, ["mid"] * len(fill)]
    for k in ("portal_white", "portal_inside", "loge_white"): G.put("portals", k, [])
    # the long sides' levels, the north-east corner, field level, the box seats
    Q, tier, U = stack.north(G, B, W, Q, tier, U); U, Au = stack.top(G, B, W, U); Q, tier = stack.middle(G, B, W, Q, tier); Q, tier, nl = stack.loge(W, B, Q, tier); U = stack.screens(G, B, W, U); stack.fold(G, B, W); stack.crown(G, B, W); gantry.build(W, B); print("seats back where the old entrances stood %d, box-seat block %d" % (len(fill), nl))
    # the entrances
    um = "aisle_step_up"; du = set(); n0 = len(W.cuts)
    for a in stack.TOP:
        q = [r for r in Au if r["a"] == a]
        if len(q) >= 15 and q[0]["door"]: entrance(W, q, 4, 5, um, du); q = [r for r in q if not 4 <= r["r"] <= 8]              # its floor on the fifth row, its landing on the tenth (1a, 1c)
        for r in q: m = (r["F"] + r["K"]) / 2; t = np.array([-r["d"][1], r["d"][0]]); L = np.linalg.norm(r["K"] - r["F"]); W.add(um, box8(lambda u, v, y: np.array([m[0] + t[0] * u + r["d"][0] * v, y, m[1] + t[1] * u + r["d"][1] * v]), -.62, .62, 0, L / 2, r["z"], r["z"] + r["h"] / 2))
    nu = len(W.cuts) - n0; G.j["materials"][G.name.index("aisle_step_mid")]["pbrMetallicRoughness"]["baseColorFactor"] = [.225, .212, .198, 1.0];
    for m_, c_ in (("optus_glassbox", [.075, .066, .052, 1.0]), ("optus_blocklamp", [.16, .13, .095, 1.0])): G.j["materials"][G.name.index(m_)]["pbrMetallicRoughness"] = dict(baseColorFactor=c_, metallicFactor=0.0, roughnessFactor=.6)      # the north-west corner's glass and doorways: dark by day
    mm = "aisle_step_mid"; Vm = G.tris("aisle_steps", mm)[0]; Am = aisles(step_rows(Vm, c, 24)); dm = set()
    for a in Am:
        if len(a) >= 14 and abs(a[0]["h"] - .5) < .02: entrance(W, a, 0, 5, mm, dm)
    G.put("aisle_steps", um, np.array(W.g.pop(um)).reshape(-1, 3, 3))
    G.put("aisle_steps", mm, np.r_[np.delete(Vm.reshape(-1, 24, 3, 3), sorted(dm), 0).reshape(-1, 3, 3), np.array(W.g.pop(mm)).reshape(-1, 3, 3)])
    for mat in ("seats", "optus_tread", "under"):
        V, N, X = G.tris("optus", mat)
        for P in W.cuts: V, X, N = cut(V, X, N, P)
        G.put("optus", mat, V, N, X)
    print("entrances: top tier %d of %d aisles, middle %d of %d" % (nu, len(stack.TOP), sum(1 for x in Am if len(x) >= 14 and abs(x[0]['h'] - .5) < .02), len(Am)))
    # right round: hoops, railings, suite walls
    ws = stack.fronts(W, B)
    for s_, z in ws: p = B.at(s_, -3.6 if z == 17.6 else B.ring(B.LE, s_), z); q = B.at(s_, 0, z); d = (q - p)[[0, 2]]; W.room(p[[0, 2]], d / np.linalg.norm(d), .1, -.3, 2.8, z - .1, z + 1.3)
    for k, T in W.g.items(): G.put("portals", k, T)
    # the seats: out of the entrances and walls, colours by row
    def clear(P, z):
        k = np.ones(len(P), bool)
        for P0, d, half, v0, v1, z0, z1 in W.boxes: q = P - P0; k &= ~((abs(q @ np.array([-d[1], d[0]])) < half + .2) & (q @ d > v0) & (q @ d < v1) & (z > z0) & (z < z1))
        return k
    k = clear(Q[:, [0, 2]], Q[:, 1]); print("seats taken out: lower/middle %d of %d" % ((~k).sum(), len(k))); Q, tier = Q[k], tier[k]; k = clear(U[:, [0, 2]], U[:, 1]); print("top tier %d of %d" % ((~k).sum(), len(k))); U = U[k]
    ang = lambda P: np.arctan2(P[:, 1] - c[1], P[:, 0] - c[0]); g = np.random.default_rng(2018); t = ang(Q[:, [0, 2]]); r = np.hypot(*(Q[:, [0, 2]] - c).T); names = np.full(len(Q), "seat_mid_tan", "<U14")
    speck = .55 * g.random(len(Q)) + .45 * g.random((400, 4096))[(Q[:, 1] * 7).astype(int) % 400, ((t + math.pi) * r / 1.0).astype(int) % 4096]; rank = lambda m: speck[m].argsort().argsort() / max(1, m.sum())
    lob = tier == "lob"; tier[lob] = "lo"; lo = tier == "lo"; b = np.round(np.degrees(t) / 2).astype(int); topz = {k: Q[lo & (b == k)][:, 1].max() for k in np.unique(b[lo])}; back = np.array([topz.get(k, 6.5) for k in b]); fr = np.clip((back - Q[:, 1]) / np.maximum(back - stack.FOOT, 1), 0, 1)
    SHARE = ([0, .1, .2, .3, .4, .5, .6, .7, .8, 1], [.62, .5, .46, .33, .26, .2, .12, .07, .02, .0])      # tan seats by place in the lower tier, back to front (three blocks of 2a)
    names[lo] = "seat_lo_grey"
    for z in np.unique(np.round(fr[lo], 2)): m = lo & (np.round(fr, 2) == z); names[np.where(m)[0][rank(m) < np.interp(z, *SHARE)]] = "seat_lo_tan"
    names[lob] = np.where(g.random(lob.sum()) < .55, "seat_lo_tan", "seat_lo_grey")      # the raised rows behind the benches (photo 04)
    mid = tier == "mid"; row = np.round((Q[:, 1] - 9.0) / .5).astype(int)
    for n, w in ((0, .16), (1, .13), (2, .11), (3, .08), (4, .06), (5, .04), (6, .02)): m = mid & (row == n); names[np.where(m)[0][rank(m) < w]] = "seat_mid_blue"
    i, f, _, ok = B.where(Q[:, [0, 2]]); m = tier == "club"; names[m & (i + f > 202.5) & (i + f < 244.5)] = "seat_mid_blue"; names[np.where(m)[0][rank(m) < .1]] = "seat_mid_blue"      # the club balcony: tan, its middle block grey (1a)
    m = tier == "suite"; names[m] = "seat_up_dark"; names[np.where(m)[0][rank(m) < .25]] = "seat_up_pale"      # the suites' own seats are the top tier's browns
    Q = np.r_[Q, U[:, :5]]; names = np.r_[names, np.where(U[:, 5] > 0, "seat_up_dark", "seat_up_pale")]
    for f in glob.glob(os.path.join(o.out, "seats_seat_*.bin")): os.remove(f)
    for n in np.unique(names):
        m = names == n; x, y, z, fx, fz = Q[m].T; n0, n1 = np.zeros(m.sum()), np.ones(m.sum()); np.round(np.stack([-fz, n0, -fx, x, n0, n1, n0, y, fx, n0, -fz, z], 1), 3).astype("<f4").tofile(os.path.join(o.out, "seats_%s.bin" % n)); print(n, m.sum())
    stack.slim(G); front.build(G, NEW)
    # the cladding in the real planks' colours (bronze.py repaint)
    pic = {im["name"]: im for im in G.j["images"]}; new = bronze.repaint(Image.open(io.BytesIO(G.raw(pic["sign_a"]["bufferView"]))))
    for k, im in new.items(): t = io.BytesIO(); im.save(t, "PNG", optimize=True); G.j["bufferViews"].append(dict(buffer=0, byteLength=t.tell(), _b=t.getvalue())); pic[k]["bufferView"] = len(G.j["bufferViews"]) - 1
    G.save(os.path.join(o.out, "optus.glb")); print("optus.glb", os.path.getsize(os.path.join(o.out, "optus.glb")), {k: len(v) for k, v in W.g.items()})


if __name__ == "__main__":
    main()
