"""The circle seen from above (issue #2347): where a ground's own surrounds map (surrounds.webp, GroundModels
SURROUNDS) meets its backdrop's near ground (bg_near_ground in <slug>_backdrop_part1.glb), two separately painted
maps met on a hard line at the surrounds' `outer` radius.

`apply` does three things, in order:
0. `unmapped`: past a map's street data (DATA_BOX: the MCG's and Geelong's stop short of the join) it takes the
   backdrop's bake, which is painted from the same data.
1. `water`: both maps are brought to Overture's open water (OpenStreetMap's) where they painted land on it: the
   surrounds map over its whole span, the backdrop's bake round the join. The MCG's map had no Yarra.
2. The band: the surrounds map's outer JOIN_BAND m blends, in linear light, into the backdrop's own bake at the same
   spot: untouched JOIN_BAND m inside the join, the backdrop's colour at the join itself (its `tint` taken out, so the
   drawn colours meet). Both meshes stay opaque and do not overlap (director review on #2347, 28 Nov: no alpha fade
   over a 2 km plane). The surface settings are matched in GroundModels (both matte, no tint).

    python3 join_band.py apply SLUG [SLUG...]   # rewrites surrounds.webp (and the part1 glb's ground image) once
    python3 join_band.py check SLUG [SLUG...]   # the step left at the join; exit 1 over JOIN_MAX_STEP

A surrounds map rebuilt by its ground's surrounds.py comes out without either: run `apply` after it. `apply`
records the map it wrote (surrounds_join.json beside it) and leaves a map it already wrote alone. `water` needs
numpy, scipy, shapely, rasterio and the Overture water (horizon.fetch_water, fetched on first use); `check` needs
numpy and Pillow only (it runs in the nightly ground-shots job).
"""
import hashlib
import io
import json
import math
import os
import re
import struct
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import reland  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
JOIN_BAND = 60.0       # m: the surrounds map's outer band painted toward the backdrop's bake
JOIN_EDGE = 1.5        # m: `check` samples each map this far its own side of the join
JOIN_WINDOW = 15.0     # m: half-length of arc each `check` sample averages
JOIN_MAX_STEP = 0.03   # `check`: the median summed linear step allowed at the join
JOIN_MAX_P90 = 0.12    # `check`: and its 90th percentile (independent review, 29 Nov: the median alone let bad spots by)
EDGE_MAX_UV = 0.5      # m: `check`: a join vertex's bake mapping off the ground's own fit at most
EDGE_MAX_DY = 0.05     # m: `check`: a join vertex off the ring's land at most
GROUND_CELL = 6.0      # m: `ground_field` averages the bake over cells this size first
# Where each ground's surrounds map has its 0, 0 (the model's), as its own surrounds.py lays it: lat, lon, and the
# model's 0, 0 east and north of that point in metres (KX = 111320 cos lat, KY = 110574, as they use). Checked by
# `water`: the map's painted water and Overture's agree to 0.2 % (Marvel, Geelong) and 1.7 % (Adelaide) of texels
# 300-950 m out, at no shift.
MAP_ORIGIN = {
    "marvel": (-37.816495302702705, 144.9475565216216, 0.0, 0.0),   # tools/grounds/marvel/surrounds.py LAT0, LON0
    "mcg": (-37.81977, 144.98316, 25.3, -23.5),                      # mcg/surrounds.py LAT0, LON0, PITCH_E, PITCH_N
    "adelaide": (-34.915489777922076, 138.59627692467532, 0.0, 0.0),  # adelaide/surrounds.py LAT0, LON0
    "gmhba": (-38.1579976, 144.3546774, 0.0, 0.0),                    # gmhba/surrounds.py S.LAT0, S.LON0
}
# Each map's street data (its surrounds.py BBOX or TILES, through its own model_xz): model x min, max, z min, max. Past
# it a map paints no streets, only its ground, so the band blended the backdrop's streets into bare ground (ghost
# roads, PC check pc1, 28 Nov). Marvel's and Adelaide's boxes reach past the join.
DATA_BOX = {
    "mcg": (-1007.0, 928.0, -883.0, 776.0),       # mcg/surrounds.py BBOX
    "gmhba": (-996.0, 1017.0, -995.0, 995.0),     # gmhba/surrounds.py TILES
}
DATA_FADE = 40.0       # m: inside a DATA_BOX edge the map hands over to the backdrop's bake over this
WATER_MIN = 3          # opening (m): water Overture has and a map lacks counts only past a 3 m sliver at a shore
WATER_TOL = 18         # 8-bit: a texel within this of a map's water colour is painted water
WATER_BAKE_OUT = 100.0  # m: the backdrop's bake is brought to Overture's water this far past the join
EDGE_M = 2.0           # m: `edge` takes the backdrop's ground vertices this close past the join
GROUND_SMOOTH = 30.0   # m: then takes the median over this, so a road or a roof drops out


def lin(c):
    c = np.asarray(c, np.float64) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def srgb8(x):
    x = np.clip(x, 0.0, 1.0)
    return np.round(255.0 * np.where(x <= 0.0031308, 12.92 * x, 1.055 * x ** (1 / 2.4) - 0.055)).astype(np.uint8)


def surrounds(slug):
    """span, outer and tint of the ground's SURROUNDS entry in GroundModels.gd."""
    gm = open(os.path.join(ROOT, "scripts", "ui", "match", "GroundModels.gd")).read()
    block = gm[gm.index("const SURROUNDS := {"):gm.index("const SURROUNDS_SHADER")]
    m = re.search(r'^\t"%s": \{(.*?)(?=^\t"[a-z_]+": \{|^\})' % re.escape(slug), block, re.S | re.M)
    if not m:
        raise RuntimeError("%s: no SURROUNDS entry" % slug)
    e = m.group(1)
    num = lambda k, d: float(re.search(r'"%s": ([\d.]+)' % k, e).group(1)) if ('"%s"' % k) in e else d  # noqa: E731
    t = re.search(r'"tint": Color\(([\d., ]+)\)', e)
    tint = np.array([float(v) for v in t.group(1).split(",")][:3]) if t else np.ones(3)
    if '"outer"' not in e:
        raise RuntimeError("%s: SURROUNDS has no `outer`, so no join with a backdrop" % slug)
    return num("span", 2048.0), num("outer", 2500.0), tint


def near_bake(slug, path=None):
    """The backdrop's near-ground bake (linear, times its base colour factor) with its mesh's positions and UVs (for
    plan_fit), from `path` or the ground's own <slug>_backdrop_part1.glb."""
    path = path or os.path.join(ROOT, "assets", "grounds", slug, slug + "_backdrop_part1.glb")
    raw = open(path, "rb").read()
    jl = struct.unpack("<I", raw[12:16])[0]
    J = json.loads(raw[20:20 + jl])
    bl = struct.unpack("<I", raw[20 + jl:24 + jl])[0]
    BIN = raw[28 + jl:28 + jl + bl]

    def acc(i):
        a = J["accessors"][i]
        v = J["bufferViews"][a["bufferView"]]
        dt = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}[a["componentType"]]
        nc = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        if v.get("byteStride", np.dtype(dt).itemsize * nc) != np.dtype(dt).itemsize * nc:
            raise RuntimeError("%s: accessor %d is interleaved" % (path, i))
        arr = np.frombuffer(BIN, dt, a["count"] * nc, v.get("byteOffset", 0) + a.get("byteOffset", 0))
        return arr.reshape(a["count"], nc) if nc > 1 else arr

    nodes = [n for n in J["nodes"] if "mesh" in n and J["meshes"][n["mesh"]].get("name", "").startswith("bg_near_ground")]
    if len(nodes) != 1:
        raise RuntimeError("%s: %d bg_near_ground meshes (need one)" % (path, len(nodes)))
    if any(k in nodes[0] for k in ("matrix", "translation", "rotation", "scale")):
        raise RuntimeError("%s: bg_near_ground has a node transform" % path)
    pr = J["meshes"][nodes[0]["mesh"]]["primitives"]
    if len(pr) != 1:
        raise RuntimeError("%s: bg_near_ground in %d primitives (need one)" % (path, len(pr)))
    pr = pr[0]
    if "COLOR_0" in pr["attributes"]:
        raise RuntimeError("%s: bg_near_ground carries vertex colours; the bake alone is not its colour" % path)
    P = acc(pr["attributes"]["POSITION"]).astype(np.float64)
    UV = acc(pr["attributes"]["TEXCOORD_0"]).astype(np.float64)
    pbr = J["materials"][pr["material"]].get("pbrMetallicRoughness", {})
    tx = J["textures"][pbr["baseColorTexture"]["index"]]
    im = J["images"][tx["source"] if "source" in tx else next(iter(tx["extensions"].values()))["source"]]
    bv = J["bufferViews"][im["bufferView"]]
    img = Image.open(io.BytesIO(BIN[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]])).convert("RGB")
    B = lin(np.asarray(img)) * np.array(pbr.get("baseColorFactor", [1, 1, 1, 1])[:3])
    return P, UV, B


def plan_fit(P, UV, r0, r1):
    sel = (np.hypot(P[:, 0], P[:, 2]) > r0) & (np.hypot(P[:, 0], P[:, 2]) < r1)
    if sel.sum() < 50:
        raise RuntimeError("only %d near-ground vertices between %.0f and %.0f m" % (sel.sum(), r0, r1))
    X = np.c_[P[sel][:, 0], P[sel][:, 2], np.ones(sel.sum())]
    cu = np.linalg.lstsq(X, UV[sel][:, 0], rcond=None)[0]
    cv = np.linalg.lstsq(X, UV[sel][:, 1], rcond=None)[0]
    err = np.hypot(X @ cu - UV[sel][:, 0], X @ cv - UV[sel][:, 1])
    return cu, cv, float(np.median(err)), float(np.percentile(err, 99))


def sample(img, u, v):
    """Bilinear sample of an (h, w, 3) linear image at UVs (any shape), clamped at the edge."""
    h, w = img.shape[:2]
    x = np.clip(u * w - 0.5, 0, w - 1)
    y = np.clip(v * h - 0.5, 0, h - 1)
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    x1, y1 = np.minimum(x0 + 1, w - 1), np.minimum(y0 + 1, h - 1)
    fx, fy = (x - x0)[..., None], (y - y0)[..., None]
    return (img[y0, x0] * (1 - fx) * (1 - fy) + img[y0, x1] * fx * (1 - fy)
            + img[y1, x0] * (1 - fx) * fy + img[y1, x1] * fx * fy)


def sha(path):
    return hashlib.sha256(open(path, "rb").read()).hexdigest()


def overture_water(slug, half):
    """Overture's open water (OpenStreetMap's: the bay, the rivers, the harbour; the horizon's own source,
    horizon.fetch_water) on a 1 m grid of model x, z from -half to half, rows north to south as the maps."""
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "horizon"))
    import horizon
    from rasterio import features
    from rasterio.transform import from_origin
    from shapely import wkt
    from shapely.geometry import Polygon
    if not os.path.exists(horizon.work(slug, "overture_water.json")):
        horizon.fetch_water(slug)
    lat0, lon0, pe, pn = MAP_ORIGIN[slug]
    kx, ky = 111320.0 * math.cos(math.radians(lat0)), 110574.0

    def xz(c):
        c = np.asarray(c)
        return np.c_[(c[:, 0] - lon0) * kx - pe, -((c[:, 1] - lat0) * ky - pn)]

    shapes = []
    for r in json.load(open(horizon.work(slug, "overture_water.json"))):
        g = wkt.loads(r["wkt"])
        for gg in getattr(g, "geoms", [g]):
            if gg.geom_type == "Polygon" and not gg.is_empty:
                shapes.append(Polygon(xz(gg.exterior.coords), [xz(i.coords) for i in gg.interiors]))
    n = int(round(2 * half))
    return features.rasterize([(sh, 1) for sh in shapes], out_shape=(n, n), transform=from_origin(-half, -half, 1.0, -1.0),
                              dtype="uint8").astype(bool)


def _near(img, col, tol=WATER_TOL):
    return np.abs(np.asarray(img, float) - np.asarray(col, float)).max(-1) < tol


def _apart(a, b):
    """Two waters drawn apart: 40 levels off, or one blue and one brown (blue over red by 8 or more in one, red over blue in the
    other: Adelaide's map paints the Torrens 58, 74, 71 and its backdrop 70, 66, 50, only 21 levels apart)."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    ha, hb = a[..., 2] - a[..., 0], b[..., 2] - b[..., 0]
    return (np.abs(a - b).max(-1) >= 40) | ((ha * hb < 0) & (np.abs(ha) >= 8) & (np.abs(hb) >= 8))


def _unline(img, mask, col):
    """Thin lines inside open water `mask` that stand off its colour `col`: an old shore's edge texels, left inside
    the water when it widened to Overture's (dashed streaks on Marvel's river, pc1). They take the water's local
    median; a broad tone in the water (a harbour drawn in a second blue) stays. Returns how many changed."""
    from scipy.ndimage import binary_opening, median_filter
    odd = mask & (np.abs(np.asarray(img, float) - np.asarray(col, float)).max(-1) >= 6)
    thin = odd & ~binary_opening(odd, iterations=2)
    if thin.any():
        med = np.stack([median_filter(img[..., c], size=7) for c in range(3)], -1)
        img[thin] = med[thin]
    return int(thin.sum())


class _Glb:
    """Just enough of a glb to swap bg_near_ground's image and move its vertices (reland.Glb refuses a file with any
    transformed mesh node, as the MCG's has)."""

    def __init__(self, path):
        self.path = path
        raw = open(path, "rb").read()
        jl = struct.unpack("<I", raw[12:16])[0]
        self.J = json.loads(raw[20:20 + jl])
        bl = struct.unpack("<I", raw[20 + jl:24 + jl])[0]
        self.bin = bytearray(raw[28 + jl:28 + jl + bl])
        node = [n for n in self.J["nodes"] if "mesh" in n
                and self.J["meshes"][n["mesh"]].get("name", "").startswith("bg_near_ground")][0]
        self.pr = self.J["meshes"][node["mesh"]]["primitives"][0]
        pbr = self.J["materials"][self.pr["material"]]["pbrMetallicRoughness"]
        tx = self.J["textures"][pbr["baseColorTexture"]["index"]]
        self.ii = tx["source"] if "source" in tx else next(iter(tx["extensions"].values()))["source"]

    def _view(self, k):
        v = self.J["bufferViews"][k]
        return v.get("byteOffset", 0), v["byteLength"]

    def image(self):
        off, n = self._view(self.J["images"][self.ii]["bufferView"])
        return np.asarray(Image.open(io.BytesIO(bytes(self.bin[off:off + n]))).convert("RGB")).astype(int)

    def set_image(self, img):
        import zlib
        mime = self.J["images"][self.ii].get("mimeType", "image/webp")
        b = io.BytesIO()
        Image.fromarray(np.asarray(img, np.uint8)).save(b, "WEBP" if "webp" in mime else "PNG",
                                                        **({"lossless": True, "method": 4} if "webp" in mime else {}))
        k = self.J["images"][self.ii]["bufferView"]
        self.J["bufferViews"][k] = {"buffer": 0, "byteOffset": len(self.bin) + (-len(self.bin) % 4),
                                    "byteLength": len(b.getvalue())}
        self.bin += b"\0" * (-len(self.bin) % 4) + b.getvalue()
        # a new name: Godot keeps an image it once wrote out beside the model and drew that stale copy (reland)
        base = re.sub(r"(_toned)+(_[0-9a-f]{8})?$", "", self.J["images"][self.ii].get("name", "ground"))
        self.J["images"][self.ii]["name"] = "%s_toned_%08x" % (base, zlib.crc32(b.getvalue()))

    def attr(self, name):
        a = self.J["accessors"][self.pr["attributes"][name]]
        off, n = self._view(a["bufferView"])
        nc = {"VEC2": 2, "VEC3": 3}[a["type"]]
        return np.frombuffer(bytes(self.bin), np.float32, a["count"] * nc, off + a.get("byteOffset", 0)).reshape(-1, nc).copy()

    def set_attr(self, name, arr):
        a = self.J["accessors"][self.pr["attributes"][name]]
        off, _ = self._view(a["bufferView"])
        o = off + a.get("byteOffset", 0)
        data = np.asarray(arr, np.float32).tobytes()
        self.bin[o:o + len(data)] = data
        if name == "POSITION":
            a["min"], a["max"] = np.asarray(arr).min(0).tolist(), np.asarray(arr).max(0).tolist()

    def save(self):
        J = self.J
        # only the accessors a mesh uses (reduce.py leaves some pointing past the last buffer view), as reland.compact
        if J.get("skins") or J.get("animations"):
            raise RuntimeError("%s: _Glb.save knows meshes only" % self.path)
        refs = set()
        for m in J["meshes"]:
            for pr in m["primitives"]:
                refs |= set(pr["attributes"].values()) | ({pr["indices"]} if "indices" in pr else set())
                for tg in pr.get("targets", []):
                    refs |= set(tg.values())
        keep = sorted(refs)
        amap = {k: i for i, k in enumerate(keep)}
        J["accessors"] = [J["accessors"][k] for k in keep]
        for m in J["meshes"]:
            for pr in m["primitives"]:
                pr["attributes"] = {k: amap[v] for k, v in pr["attributes"].items()}
                if "indices" in pr:
                    pr["indices"] = amap[pr["indices"]]
                if "targets" in pr:
                    pr["targets"] = [{k: amap[v] for k, v in tg.items()} for tg in pr["targets"]]
        used = sorted({a["bufferView"] for a in self.J["accessors"] if "bufferView" in a}
                      | {im["bufferView"] for im in self.J.get("images", []) if "bufferView" in im})
        new, remap, views = bytearray(), {}, []
        for k in used:                                  # the old image's bytes leave the file
            off, n = self._view(k)
            new += b"\0" * (-len(new) % 4)
            v = dict(self.J["bufferViews"][k])
            v["byteOffset"] = len(new)
            new += self.bin[off:off + n]
            remap[k] = len(views)
            views.append(v)
        self.J["bufferViews"] = views
        for a in self.J["accessors"]:
            if "bufferView" in a:
                a["bufferView"] = remap[a["bufferView"]]
        for im in self.J.get("images", []):
            if "bufferView" in im:
                im["bufferView"] = remap[im["bufferView"]]
        self.J["buffers"][0]["byteLength"] = len(new)
        js = json.dumps(self.J, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        body = bytes(new) + b"\0" * (-len(new) % 4)
        open(self.path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(body))
                                    + struct.pack("<II", len(js), 0x4E4F534A) + js
                                    + struct.pack("<II", len(body), 0x004E4942) + body)


def water(slug):
    """Bring both maps to Overture's open water where they paint land on it (plan step 2c, #2347): the surrounds map
    over its whole span (MCG's had no Yarra: its river was painted as grass) and the backdrop's bake from the band's
    inner edge to WATER_BAKE_OUT past the join. The new water takes the colour the backdrop paints Overture's water
    past the join, so both sides meet in one colour; a map that already paints its water keeps its own. Only land
    painted on Overture's water, past a WATER_MIN m sliver, changes. The backdrop's ground under its new water is laid
    flat at the level of its other painted water."""
    from scipy.ndimage import binary_dilation, binary_erosion, binary_opening
    span, outer, tint = surrounds(slug)
    path = os.path.join(ROOT, "assets", "grounds", slug, "surrounds.webp")
    rec = os.path.join(ROOT, "assets", "grounds", slug, "surrounds_join.json")
    if os.path.exists(rec) and json.load(open(rec)).get("written") == sha(path):
        raise RuntimeError("%s: the band is already painted into this map; rebuild it before `water`" % slug)
    reach = outer + WATER_BAKE_OUT
    W = overture_water(slug, reach)
    n = W.shape[0]
    Wcore = binary_erosion(W, iterations=5)              # open water clear of its shores
    P, UV, B = near_bake(slug)
    cu, cv, _, _ = plan_fit(P, UV, outer - 50, outer + 300)
    x = np.arange(n) + 0.5 - n / 2
    X, Z = np.meshgrid(x, x)
    R = np.hypot(X, Z)
    far = Wcore & (R > outer + 20)
    if far.sum() < 200:
        print("%s: under 200 m2 of Overture's open water %d-%.0f m out; maps left as they are" % (slug, outer + 20, reach))
        return
    Bf = srgb8(sample(B, cu[0] * X[far] + cu[1] * Z[far] + cu[2], cv[0] * X[far] + cv[1] * Z[far] + cv[2])).astype(int)
    bcol = np.median(Bf, 0)
    bshare = float(_near(Bf, bcol).mean())
    # 1. the surrounds map
    S8 = np.array(Image.open(path).convert("RGB"))
    ms = S8.shape[0]
    o = (n - ms) // 2
    Wm, Wmc = W[o:o + ms, o:o + ms], Wcore[o:o + ms, o:o + ms]
    xm = np.arange(ms) + 0.5 - ms / 2
    Rm = np.hypot(*np.meshgrid(xm, xm))
    inner = Wmc & (Rm < outer - JOIN_BAND)
    to_map = srgb8(lin(bcol) / tint)
    mcol = to_map
    if inner.sum() > 200:
        own_col = np.median(S8[inner], 0)
        if _near(S8[inner], own_col).mean() > 0.7 and np.abs(own_col - to_map.astype(float)).max() < 40:
            mcol = own_col.round().astype(np.uint8)    # it paints its water already, in near the backdrop's colour
    own = _near(S8, mcol) | _near(S8, to_map)
    gap = binary_opening(Wm & ~own, iterations=WATER_MIN)
    # and the slivers the opening left along it (an old shore's edge texels drew dashed lines on the new water, pc1)
    gap = binary_dilation(gap, iterations=WATER_MIN + 1) & Wm & ~own
    if gap.any():
        S8[gap] = mcol
        lines = _unline(S8, Wmc, mcol)
        Image.fromarray(S8).save(path, lossless=True, method=4)
        print("%s: surrounds map: %d texels of old shore lines inside the water smoothed" % (slug, lines))
    print("%s: surrounds map: %d m2 of Overture's water painted as land now water %s (the backdrop paints it %s, "
          "%.0f%% of its open water within %d)" % (slug, int(gap.sum()), list(map(int, mcol)), list(map(int, bcol)),
                                                   100 * bshare, WATER_TOL))
    # 2. the backdrop's bake round the join
    glb = os.path.join(ROOT, "assets", "grounds", slug, slug + "_backdrop_part1.glb")
    g = _Glb(glb)
    img = g.image()
    h, w = img.shape[:2]
    Ai = np.linalg.inv(np.array([[cu[0], cu[1]], [cv[0], cv[1]]]))
    tu, tv = np.meshgrid((np.arange(w) + 0.5) / w, (np.arange(h) + 0.5) / h)
    bx = Ai[0, 0] * (tu - cu[2]) + Ai[0, 1] * (tv - cv[2])
    bz = Ai[1, 0] * (tu - cu[2]) + Ai[1, 1] * (tv - cv[2])
    ring = (np.hypot(bx, bz) > outer - JOIN_BAND - 10) & (np.hypot(bx, bz) < reach)
    gi = np.clip(np.floor(bz + n / 2).astype(int), 0, n - 1)
    gj = np.clip(np.floor(bx + n / 2).astype(int), 0, n - 1)
    bown = _near(img, bcol)
    mpp = 1.0 / (math.hypot(cu[0], cu[1]) * w)
    kb = max(1, int(round(WATER_MIN / mpp)))
    bgap = binary_opening(W[gi, gj] & ring & ~bown, iterations=kb)
    bgap = binary_dilation(bgap, iterations=kb + 1) & W[gi, gj] & ring & ~bown
    print("%s: backdrop bake %.0f-%.0f m: %d m2 of Overture's water painted as land now water %s" % (
        slug, outer - JOIN_BAND - 10, reach, int(bgap.sum() * mpp * mpp), list(map(int, bcol))))
    # one water colour across the join: the map's own where it paints water in a colour far from the bake's. Adelaide
    # paints the Torrens blue and its backdrop brown, under a water mesh that stops short of the join: the brown showed
    # as a blotch between the two (pc1). There the bake's own water takes the map's colour to WATER_BAKE_OUT - 40 m
    # past the join, fading back to its own over the last 40 m (under the water mesh it is not seen).
    far_col = bool(_apart(mcol, srgb8(lin(bcol) / tint)))
    wcol = srgb8(lin(mcol) * tint) if far_col else bcol
    recol = W[gi, gj] & ring & bown if far_col else np.zeros_like(bgap)
    if not bgap.any() and not recol.any():
        return
    if recol.any():
        f = np.clip((reach - np.hypot(bx, bz)) / 40.0, 0.0, 1.0)[recol][:, None]
        img[recol] = srgb8(lin(img[recol]) * (1 - f) + lin(wcol) * f)
        print("%s: backdrop bake: %d m2 of its own water near the join recoloured to the map's %s" % (
            slug, int(recol.sum() * mpp * mpp), list(map(int, wcol))))
    img[bgap] = wcol
    lines = _unline(img, binary_erosion(W[gi, gj], iterations=max(1, int(round(5 / mpp)))) & ring, wcol)
    print("%s: backdrop bake: %d texels of old shore lines inside the water smoothed" % (slug, lines))
    g.set_image(img)
    Pg = g.attr("POSITION")
    UVg = g.attr("TEXCOORD_0")
    c = np.clip((UVg[:, 0] * w).astype(int), 0, w - 1)
    r_ = np.clip((UVg[:, 1] * h).astype(int), 0, h - 1)
    # the level of the water it already paints: its painted-water vertices on Overture's water only. The MCG's bake
    # paints the Yarra narrower than Overture's, and its other dark texels near the water's colour (roads, shade) sit
    # far up the banks: their median (17 m) raised the new water into dark spikes over the river (pc2). Too few such
    # vertices and the ground keeps its terrain; the new water only ever lowers a vertex, never lifts it.
    vi = np.clip(np.floor(Pg[:, 2] + n / 2).astype(int), 0, n - 1)
    vj = np.clip(np.floor(Pg[:, 0] + n / 2).astype(int), 0, n - 1)
    was = bown[r_, c] & W[vi, vj] & (np.hypot(Pg[:, 0], Pg[:, 2]) > outer)
    now = bgap[r_, c] & (np.hypot(Pg[:, 0], Pg[:, 2]) > outer + 3 * EDGE_M)   # the join stays on the ring's land
    if was.sum() > 20 and now.any():
        level = float(np.median(Pg[was, 1]))
        now &= Pg[:, 1] > level
        Pg[now, 1] = level
        g.set_attr("POSITION", Pg)
        if "NORMAL" in g.pr["attributes"]:
            N = g.attr("NORMAL")
            N[now] = (0.0, 1.0, 0.0)
            g.set_attr("NORMAL", N)
        print("%s: %d ground vertices under the new water laid flat at its water's level %.2f m" % (
            slug, int(now.sum()), level))
    g.save()


def edge(slug):
    """Bring the backdrop's ground vertices on the join (within EDGE_M of `outer`) onto the ring's land and onto the
    bake's own mapping. The cut at the circle had moved them in without their UVs: they sampled the bake a median
    6-12 m (p90 18-34 m) further in than the vertices just outside, so roads and kerbs bent at the join (independent
    review, 29 Nov); and `water` had lowered some below the ring's land (Marvel 1.2 m, Adelaide 2.7 m steps). Both are
    set from what the rest of the ground agrees on, so running it again changes nothing."""
    span, outer, tint = surrounds(slug)
    P, UV, B = near_bake(slug)
    cu, cv, _, _ = plan_fit(P, UV, outer + EDGE_M, outer + 300)   # from the vertices off the join only
    g = _Glb(os.path.join(ROOT, "assets", "grounds", slug, slug + "_backdrop_part1.glb"))
    Pg, UVg = g.attr("POSITION"), g.attr("TEXCOORD_0")
    e = np.hypot(Pg[:, 0], Pg[:, 2]) < outer + EDGE_M
    UVg[e, 0] = cu[0] * Pg[e, 0] + cu[1] * Pg[e, 2] + cu[2]
    UVg[e, 1] = cv[0] * Pg[e, 0] + cv[1] * Pg[e, 2] + cv[2]
    land = reland.Land(slug).height(Pg[e, 0], Pg[e, 2])
    moved = np.abs(Pg[e, 1] - land) > 0.02
    Pg[np.flatnonzero(e)[moved], 1] = land[moved]
    g.set_attr("TEXCOORD_0", UVg)
    g.set_attr("POSITION", Pg)
    g.save()
    print("%s: %d join vertices mapped to the bake's fit, %d set onto the ring's land" % (slug, int(e.sum()), int(moved.sum())))


def unmapped(slug):
    """Past its street data (DATA_BOX) a map paints bare ground: there it takes the backdrop's bake, which is painted
    from the same map data and reaches past the join, handing over across the DATA_FADE m inside the box's edge (both
    paint the same streets there: no shift between them, pc1's measure). A ground with no DATA_BOX is left alone."""
    if slug not in DATA_BOX:
        return
    span, outer, tint = surrounds(slug)
    path = os.path.join(ROOT, "assets", "grounds", slug, "surrounds.webp")
    rec = os.path.join(ROOT, "assets", "grounds", slug, "surrounds_join.json")
    if os.path.exists(rec) and json.load(open(rec)).get("written") == sha(path):
        raise RuntimeError("%s: the band is already painted into this map; rebuild it before `unmapped`" % slug)
    x0, x1, z0, z1 = DATA_BOX[slug]
    P, UV, B = near_bake(slug)
    cu, cv, _, _ = plan_fit(P, UV, outer - 50, outer + 300)
    S8 = np.array(Image.open(path).convert("RGB"))
    h, w = S8.shape[:2]
    x = ((np.arange(w) + 0.5) / w - 0.5) * span
    z = ((np.arange(h) + 0.5) / h - 0.5) * span
    X, Z = np.meshgrid(x, z)
    inside = np.minimum.reduce([X - x0, x1 - X, Z - z0, z1 - Z])   # m inside the box (negative past it)
    t = np.clip(1.0 - inside / DATA_FADE, 0.0, 1.0)
    sel = (t > 0) & (np.hypot(X, Z) < outer + 2)
    wgt = (t[sel] * t[sel] * (3 - 2 * t[sel]))[:, None]
    target = sample(B, cu[0] * X[sel] + cu[1] * Z[sel] + cu[2], cv[0] * X[sel] + cv[1] * Z[sel] + cv[2]) / tint
    S8[sel] = srgb8(lin(S8[sel]) * (1 - wgt) + target * wgt)
    Image.fromarray(S8).save(path, lossless=True, method=4)
    print("%s: %d m2 past its street data (%s) taken from the backdrop's bake" % (
        slug, int(((t >= 1) & sel).sum() * (span / w) ** 2), DATA_BOX[slug]))


def ground_field(slug, size, span, gain=1.0, smooth_m=GROUND_SMOOTH):
    """The backdrop's open-ground colour under a surrounds map `span` m a side at `size` px (rows north to south, as
    the map): its near-ground bake (painted from the same map data, scene/prep.py), with roads and roofs taken out by
    a median over `smooth_m` m, and the map's `tint` and the `gain` its surrounds.py puts on
    the whole map afterwards taken out, so it draws as the backdrop draws it. 8-bit sRGB, for a surrounds.py to paint
    its unmapped land with instead of a made-up mottle."""
    from scipy.ndimage import median_filter
    _, outer, tint = surrounds(slug)
    P, UV, B = near_bake(slug)
    cu, cv, _, _ = plan_fit(P, UV, outer - 50, outer + 300)
    h, w = B.shape[:2]
    mpp = 1.0 / (math.hypot(cu[0], cu[1]) * w)                # the bake's metres a pixel
    k = max(1, int(round(GROUND_CELL / mpp)))
    small = B[:h // k * k, :w // k * k].reshape(h // k, k, w // k, k, 3).mean((1, 3))
    small = median_filter(small, size=(max(3, int(round(smooth_m / (k * mpp))) | 1), ) * 2 + (1,))
    small = np.repeat(np.repeat(small, k, 0), k, 1)             # back to the bake's grid for `sample`
    x = ((np.arange(size) + 0.5) / size - 0.5) * span
    X, Z = np.meshgrid(x, x)
    return srgb8(sample(small, cu[0] * X + cu[1] * Z + cu[2], cv[0] * X + cv[1] * Z + cv[2]) / (tint * gain))


def apply(slug):
    span, outer, tint = surrounds(slug)
    if outer > span / 2:
        raise RuntimeError("%s: the join (%.0f m) lies past the map's own half-span (%.0f m); a band painted into "
                           "the map cannot reach it" % (slug, outer, span / 2))
    path = os.path.join(ROOT, "assets", "grounds", slug, "surrounds.webp")
    rec = os.path.join(ROOT, "assets", "grounds", slug, "surrounds_join.json")
    if os.path.exists(rec) and json.load(open(rec)).get("written") == sha(path):
        print("%s: band already painted into this map (surrounds_join.json); left alone" % slug)
        return
    P, UV, B = near_bake(slug)
    cu, cv, err, err99 = plan_fit(P, UV, outer - 50, outer + 300)
    S8 = np.asarray(Image.open(path).convert("RGB"))
    S = lin(S8)
    h, w = S.shape[:2]
    # each texel's centre in model metres (u = x / span + 0.5, as GroundModels._ring_mesh lays the map)
    x = ((np.arange(w) + 0.5) / w - 0.5) * span
    z = ((np.arange(h) + 0.5) / h - 0.5) * span
    X, Z = np.meshgrid(x, z)
    r = np.hypot(X, Z)
    band = r > outer - JOIN_BAND
    t = np.clip((r[band] - (outer - JOIN_BAND)) / JOIN_BAND, 0.0, 1.0)
    wgt = (t * t * (3 - 2 * t))[:, None]
    u = cu[0] * X[band] + cu[1] * Z[band] + cu[2]
    v = cv[0] * X[band] + cv[1] * Z[band] + cv[2]
    target = sample(B, u, v) / tint            # the backdrop's drawn colour, before this map's tint
    # open water the bake paints apart from the map's water (_apart) keeps the map's own to the join: there the backdrop's water
    # is a mesh over the bake (Adelaide's bake paints the Torrens brown under it; blended, a brown blotch, pc1)
    if span / w == 1.0:
        from scipy.ndimage import binary_dilation
        Wt = binary_dilation(overture_water(slug, span / 2), iterations=2)[band]
        far_col = _apart(S8[band], srgb8(target))
        wgt = np.where((Wt & far_col)[:, None], 0.0, wgt)
    out = S.copy()
    out[band] = S[band] * (1 - wgt) + target * wgt
    O8 = S8.copy()
    O8[band] = srgb8(out[band])
    src = sha(path)
    # lossless, so the map inside the band stays exactly as its surrounds.py wrote it (a second lossy pass moved
    # texels by up to 26 levels; Godot imports these maps lossless, so the file size is the private repo's only)
    Image.fromarray(O8).save(path, lossless=True, method=4)
    json.dump({"ground": slug, "band_m": JOIN_BAND, "outer_m": outer, "span_m": span, "tint": tint.tolist(),
               "bake_fit_median_uv": err, "bake_fit_p99_uv": err99, "source": src, "written": sha(path),
               "texels_painted": int(band.sum())}, open(rec, "w"), indent=1)
    print("%s: painted the outer %.0f m (%d texels) toward the backdrop's bake; bake mapping fit median %.2g, p99 %.2g "
          "(uv)" % (slug, JOIN_BAND, int(band.sum()), err, err99))


def check(slug, path=None):
    """The step a top view sees at the join: the surrounds map as drawn JOIN_EDGE m inside it against the
    backdrop's bake JOIN_EDGE m outside it, averaged along JOIN_WINDOW m of arc, 144 spots round it. Returns the
    median summed linear step. `path` checks another copy of the surrounds map (a before)."""
    span, outer, tint = surrounds(slug)
    P, UV, B = near_bake(slug)
    cu, cv, _, _ = plan_fit(P, UV, outer - 50, outer + 300)
    path = path or os.path.join(ROOT, "assets", "grounds", slug, "surrounds.webp")
    S = lin(np.asarray(Image.open(path).convert("RGB")))
    steps, ratios = [], []
    k = np.linspace(-JOIN_WINDOW, JOIN_WINDOW, 7)
    for a in np.arange(0.0, 360.0, 2.5):
        th = math.radians(a)
        dx, dz = math.sin(th), -math.cos(th)
        tx, tz = -dz * k, dx * k                       # along the arc
        ri, ro = outer - JOIN_EDGE, outer + JOIN_EDGE
        si = sample(S, (ri * dx + tx) / span + 0.5, (ri * dz + tz) / span + 0.5).mean(0) * tint
        X, Z = ro * dx + tx, ro * dz + tz
        bo = sample(B, cu[0] * X + cu[1] * Z + cu[2], cv[0] * X + cv[1] * Z + cv[2]).mean(0)
        steps.append(float(np.abs(si - bo).sum()))
        ratios.append(float(bo.mean() / max(si.mean(), 1e-4)))
    med = float(np.median(steps))
    p90 = float(np.percentile(steps, 90))
    # the backdrop's join vertices: on the ring's land, and sampling the bake where the rest of its ground does
    g = _Glb(os.path.join(ROOT, "assets", "grounds", slug, slug + "_backdrop_part1.glb"))
    Pg, UVg = g.attr("POSITION"), g.attr("TEXCOORD_0")
    e = np.hypot(Pg[:, 0], Pg[:, 2]) < outer + EDGE_M
    fu, fv, _, _ = plan_fit(P, UV, outer + EDGE_M, outer + 300)
    uv_off = np.hypot(UVg[e, 0] - (fu[0] * Pg[e, 0] + fu[1] * Pg[e, 2] + fu[2]),
                      UVg[e, 1] - (fv[0] * Pg[e, 0] + fv[1] * Pg[e, 2] + fv[2])) / math.hypot(fu[0], fu[1])
    dy = np.abs(Pg[e, 1] - reland.Land(slug).height(Pg[e, 0], Pg[e, 2]))
    print("%s: join vertices %d: bake mapping off by %.2f m at most, %.2f m at most off the ring's land" % (
        slug, int(e.sum()), float(uv_off.max(initial=0)), float(dy.max(initial=0))))
    if p90 > JOIN_MAX_P90 or uv_off.max(initial=0) > EDGE_MAX_UV or dy.max(initial=0) > EDGE_MAX_DY:
        med = max(med, JOIN_MAX_STEP + 1.0)   # fails the gate
    print("%s: step at the join %.3f median (p90 %.3f), outer/inner brightness %.3f median (p10 %.3f, p90 %.3f)" % (
        slug, med, np.percentile(steps, 90), np.median(ratios), np.percentile(ratios, 10), np.percentile(ratios, 90)))
    return med


if __name__ == "__main__":
    cmd, slugs = sys.argv[1], sys.argv[2:]
    if not slugs:   # a bare "check" used to pass having checked nothing
        raise SystemExit("name the grounds, e.g. check marvel mcg adelaide gmhba")
    if cmd == "apply":
        for s in slugs:
            rec = os.path.join(ROOT, "assets", "grounds", s, "surrounds_join.json")
            if not (os.path.exists(rec) and json.load(open(rec)).get("written") == sha(
                    os.path.join(ROOT, "assets", "grounds", s, "surrounds.webp"))):
                unmapped(s)
                water(s)
            apply(s)
            edge(s)
    elif cmd == "check":
        before = os.environ.get("JOIN_BEFORE")   # a folder holding <slug>/surrounds.webp as it was
        if before:
            for s in slugs:
                print("before:", end=" ")
                check(s, os.path.join(before, s, "surrounds.webp"))
        bad = [s for s in slugs if check(s) > JOIN_MAX_STEP]
        if bad:
            print("step over %.2f at: %s" % (JOIN_MAX_STEP, ", ".join(bad)))
            sys.exit(1)
    else:
        raise SystemExit(__doc__)
