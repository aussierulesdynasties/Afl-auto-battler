#!/usr/bin/env python3
"""Fewer draws for a ground model: one glb in, the same look in far fewer meshes out.

    python3 tools/grounds/atlas_glb.py IN.glb OUT.glb [--keep-node REGEX ...] [--merge-as NAME=REGEX ...]

A model built one mesh per material (tools/grounds/marvel/landmarks.py, gates.py, the mv2 bowl) costs
the renderer one draw for each: Marvel's four glbs came to about 300 (the outside audit of 2026-11-28,
"260 meshes", the person's call: under 80). This joins them, without changing a pixel it can help:

* Nodes are joined into buckets (their transforms applied). A node matching --keep-node stays its own
  bucket, under its own name, untouched (Marvel's roofshut/roofopen, which the roof switch and the
  lamp finder read by name; nocast_*, which casts no shadow). --merge-as NAME=REGEX joins the nodes
  matching REGEX into a bucket named NAME (Marvel's fixed roof parts, which share the roof's layer).
  Every other node joins the bucket "merged".
* Within a bucket, surfaces with the same material are joined.
* Surfaces the stand shader draws (opaque, not glowing, textured, no occlusion map, an image up to
  ATLAS_AREA) are packed onto shared sheets by their look (roughness, metal, specular, sided,
  and the name families the loader reads: lm_sign_*, *_leaf, pine_*). Each image keeps its own
  pixels on the sheet with a border of its own repeat (or its own edge, for an image that does not
  repeat); TEXCOORD_1 says which tile a corner reads (x: (tile + 0.5) / 256, y: 1 when it repeats).
  The material's glTF extras carry the tiles ("atlas": rects, mean colours, deepest mip) for
  oval3d_stand.gdshader (Oval3DTurf.light_stands), which wraps inside the tile and fades to the
  tile's mean colour where a mip would have reached into a neighbour.
* Materials whose names the game reads (screens, lamps, glowing signs, see KEEP_MATERIAL) keep their
  name and their own surface.
"""
import argparse
import io
import json
import math
import re
import struct
import sys

import numpy as np
from PIL import Image

ATLAS_AREA = 800 * 800   # px: a bigger image keeps its own material
SHEET_W = 2048           # px: a sheet's width; its height grows to SHEET_H_MAX, then a new sheet
SHEET_H_MAX = 4096
MAX_TILES = 128          # oval3d_stand.gdshader's arrays
# The game finds these by material name (Oval3DScreens.SCREEN_NAMES, Oval3DTowers.LAMP_NAME,
# Oval3DTurf membrane_lit*): they keep their own surface and name.
KEEP_MATERIAL = re.compile(r"^(screen|screen_off|screens|scorefront|scoreboard|scoreboard_n|north_scoreboard_mat|"
                           r"south_scoreboard_mat|board_front|sbface)([_.]?\d+)?$|^(t_)?(close_)?lamps?(_face|_lens)?$|"
                           r"^membrane_lit")

CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def read_glb(path):
    b = open(path, "rb").read()
    jl = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + jl])
    off = 20 + jl
    bl = struct.unpack("<I", b[off:off + 4])[0]
    return j, b[off + 8:off + 8 + bl]


def accessor(j, bn, i):
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    n = NC[a["type"]]
    dt = np.dtype(CT[a["componentType"]])
    o = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = bv.get("byteStride", 0)
    if stride and stride != dt.itemsize * n:
        raw = np.frombuffer(bn, dtype=np.uint8, count=stride * a["count"], offset=o).reshape(a["count"], stride)
        arr = raw[:, :dt.itemsize * n].copy().view(dt).reshape(a["count"], n)
    else:
        arr = np.frombuffer(bn, dtype=dt, count=a["count"] * n, offset=o).reshape(a["count"], n)
    if a.get("normalized"):
        arr = arr.astype(np.float32) / float(np.iinfo(dt).max)
    return arr.astype(np.float32) if a["componentType"] != 5125 and a["componentType"] != 5123 else arr


def node_matrix(n):
    if "matrix" in n:
        return np.array(n["matrix"], dtype=np.float64).reshape(4, 4).T
    t = np.array(n.get("translation", [0, 0, 0]), dtype=np.float64)
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    s = np.array(n.get("scale", [1, 1, 1]), dtype=np.float64)
    r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m = np.eye(4)
    m[:3, :3] = r * s
    m[:3, 3] = t
    return m


def image_of(j, bn, tex_index):
    src = j["textures"][tex_index]["source"]
    im = j["images"][src]
    bv = j["bufferViews"][im["bufferView"]]
    o = bv.get("byteOffset", 0)
    return src, Image.open(io.BytesIO(bn[o:o + bv["byteLength"]])).convert("RGBA")


def srgb_to_lin(c):
    c = c / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


class Shelf:
    """Shelf packer: rows of tiles, tallest first."""

    def __init__(self, w, hmax):
        self.w, self.hmax = w, hmax
        self.x = self.y = self.row = 0

    def place(self, w, h):
        if w > self.w:
            return None
        if self.x + w > self.w:
            self.y += self.row
            self.x = self.row = 0
        if self.y + h > self.hmax:
            return None
        at = (self.x, self.y)
        self.x += w
        self.row = max(self.row, h)
        return at

    def height(self):
        return self.y + self.row


def pad_of(w, h):
    # the border: an eighth of the tile's short side, 4 to 16 px
    return int(max(4, min(16, min(w, h) // 8)))


def bordered(img, pad, repeat):
    a = np.asarray(img)
    if repeat:
        return np.pad(a, ((pad, pad), (pad, pad), (0, 0)), mode="wrap")
    return np.pad(a, ((pad, pad), (pad, pad), (0, 0)), mode="edge")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("inp")
    ap.add_argument("out")
    ap.add_argument("--keep-node", action="append", default=[])
    ap.add_argument("--sheet", default="atlas", help="what new sheets are called (a model that already has atlas1.. needs another word)")
    ap.add_argument("--merge-as", action="append", default=[])
    ap.add_argument("--no-atlas", action="store_true")
    o = ap.parse_args()
    keep = [re.compile(k) for k in o.keep_node]
    merge_as = [(s.split("=", 1)[0], re.compile(s.split("=", 1)[1])) for s in o.merge_as]

    j, bn = read_glb(o.inp)
    mats = j.get("materials", [])

    # parent links, for world transforms
    parent = {}
    for i, n in enumerate(j["nodes"]):
        for c in n.get("children", []):
            parent[c] = i

    def world(i):
        m = node_matrix(j["nodes"][i])
        while i in parent:
            i = parent[i]
            m = node_matrix(j["nodes"][i]) @ m
        return m

    # bucket -> material index -> list of (pos, nrm, uv, idx)
    buckets = {}
    order = []
    for i, n in enumerate(j["nodes"]):
        if "mesh" not in n:
            continue
        name = n.get("name", "node%d" % i)
        b = None
        if any(k.search(name) for k in keep):
            b = name
        else:
            for bname, rx in merge_as:
                if rx.search(name):
                    b = bname
                    break
        if b is None:
            b = "merged"
        if b not in buckets:
            buckets[b] = {}
            order.append(b)
        w = world(i)
        nm = np.linalg.inv(w[:3, :3]).T
        for pr in j["meshes"][n["mesh"]]["primitives"]:
            if pr.get("mode", 4) != 4:
                sys.exit("only triangles: %s" % name)
            at = pr["attributes"]
            pos = accessor(j, bn, at["POSITION"]).astype(np.float64)
            pos = (pos @ w[:3, :3].T) + w[:3, 3]
            nrm = accessor(j, bn, at["NORMAL"]).astype(np.float64) if "NORMAL" in at else np.zeros_like(pos)
            nrm = nrm @ nm.T
            ln = np.linalg.norm(nrm, axis=1, keepdims=True)
            nrm = np.where(ln > 0, nrm / np.maximum(ln, 1e-12), nrm)
            uv = accessor(j, bn, at["TEXCOORD_0"]) if "TEXCOORD_0" in at else np.zeros((len(pos), 2), np.float32)
            idx = accessor(j, bn, pr["indices"]).reshape(-1).astype(np.int64) if "indices" in pr \
                else np.arange(len(pos), dtype=np.int64)
            if np.linalg.det(w[:3, :3]) < 0:
                idx = idx.reshape(-1, 3)[:, ::-1].reshape(-1)
            part = (pos.astype(np.float32), nrm.astype(np.float32), uv.astype(np.float32), idx)
            if "TEXCOORD_1" in at:   # a sheet's tile picks, from an earlier pass
                part = part + (accessor(j, bn, at["TEXCOORD_1"]).astype(np.float32),)
            buckets[b].setdefault(pr.get("material", -1), []).append(part)

    # ---- output assembly
    out = {"asset": {"version": "2.0", "generator": "tools/grounds/atlas_glb.py"}, "scene": 0,
           "scenes": [{"name": "Scene", "nodes": []}], "nodes": [], "meshes": [], "materials": [],
           "textures": [], "images": [], "samplers": [], "accessors": [], "bufferViews": [], "buffers": []}
    if j.get("extensionsUsed"):
        out["extensionsUsed"] = list(j["extensionsUsed"])
    blob = bytearray()

    def add_view(data, target=None):
        while len(blob) % 4:
            blob.append(0)
        v = {"buffer": 0, "byteOffset": len(blob), "byteLength": len(data)}
        if target:
            v["target"] = target
        blob.extend(data)
        out["bufferViews"].append(v)
        return len(out["bufferViews"]) - 1

    def add_acc(arr, kind, target):
        arr = np.ascontiguousarray(arr)
        if kind == "SCALAR":
            ct = 5125
            arr = arr.astype(np.uint32)
        else:
            ct = 5126
            arr = arr.astype(np.float32)
        a = {"bufferView": add_view(arr.tobytes(), target), "componentType": ct, "count": int(arr.shape[0]),
             "type": kind}
        if kind == "VEC3" and target == 34962:
            a["min"] = arr.min(0).tolist()
            a["max"] = arr.max(0).tolist()
        out["accessors"].append(a)
        return len(out["accessors"]) - 1

    # samplers: copy the source's, plus a repeat one for sheets
    out["samplers"] = list(j.get("samplers", [])) or [{"magFilter": 9729, "minFilter": 9987}]
    sheet_sampler = len(out["samplers"])
    out["samplers"].append({"magFilter": 9729, "minFilter": 9987})
    img_map = {}

    def copy_image(src):
        if src in img_map:
            return img_map[src]
        im = j["images"][src]
        bv = j["bufferViews"][im["bufferView"]]
        o_ = bv.get("byteOffset", 0)
        v = add_view(bn[o_:o_ + bv["byteLength"]])
        out["images"].append({"bufferView": v, "mimeType": im.get("mimeType", "image/png"),
                              "name": im.get("name", "img%d" % src)})
        img_map[src] = len(out["images"]) - 1
        return img_map[src]

    tex_map = {}

    def copy_texture(ti):
        if ti in tex_map:
            return tex_map[ti]
        t = j["textures"][ti]
        nt = {"source": copy_image(t["source"])}
        if "sampler" in t:
            nt["sampler"] = t["sampler"]
        out["textures"].append(nt)
        tex_map[ti] = len(out["textures"]) - 1
        return tex_map[ti]

    mat_map = {}

    def copy_material(mi):
        if mi in mat_map:
            return mat_map[mi]
        m = json.loads(json.dumps(mats[mi]))
        for key in ("baseColorTexture", "metallicRoughnessTexture"):
            t = m.get("pbrMetallicRoughness", {}).get(key)
            if t:
                t["index"] = copy_texture(t["index"])
        for key in ("normalTexture", "occlusionTexture", "emissiveTexture"):
            if key in m:
                m[key]["index"] = copy_texture(m[key]["index"])
        out["materials"].append(m)
        mat_map[mi] = len(out["materials"]) - 1
        return mat_map[mi]

    def is_flat(img):
        a = np.asarray(img).astype(np.float64)
        return a[..., :3].reshape(-1, 3).std(0).max() < 1.5 and a[..., 3].std() < 1.5

    def atlas_mode(mi, parts):
        """"shader": the stand shader wraps inside the tile; "baked": the UVs are moved onto the sheet
        (a glowing or cut-out material, which keeps the engine's own shader, and whose UVs stay inside
        its image or whose image is one flat colour); None: left as it is."""
        if mi < 0 or o.no_atlas:
            return None
        m = mats[mi]
        name = m.get("name", "")
        pbr = m.get("pbrMetallicRoughness", {})
        if KEEP_MATERIAL.search(name) or m.get("alphaMode", "OPAQUE") == "BLEND":
            return None
        if "atlas" in m.get("extras", {}) or "atlas_baked" in m.get("extras", {}):
            return None   # a sheet already (running the tool twice changes nothing)
        if "occlusionTexture" in m or "normalTexture" in m or "metallicRoughnessTexture" in pbr:
            return None
        if "baseColorTexture" not in pbr or pbr["baseColorTexture"].get("texCoord", 0) != 0:
            return None
        if "extensions" in pbr["baseColorTexture"]:
            return None
        if set(m.get("extensions", {})) - {"KHR_materials_specular", "KHR_materials_emissive_strength"}:
            return None
        _, img = image_of(j, bn, pbr["baseColorTexture"]["index"])
        w, h = img.size
        if w * h > ATLAS_AREA or w > SHEET_W - 40 or h > SHEET_H_MAX - 40:
            return None
        glow = any(m.get("emissiveFactor", [0, 0, 0])) or "emissiveTexture" in m
        if "emissiveTexture" in m and "baseColorFactor" in pbr:
            return None
        if "emissiveTexture" in m:
            es = j["textures"][m["emissiveTexture"]["index"]]["source"]
            if es != j["textures"][pbr["baseColorTexture"]["index"]]["source"]:
                return None
        if not glow and m.get("alphaMode", "OPAQUE") == "OPAQUE" and \
                "KHR_materials_emissive_strength" not in m.get("extensions", {}):
            return "shader"
        uvs = np.concatenate([p[2] for p in parts])
        if is_flat(img) or (uvs.min() >= -1e-4 and uvs.max() <= 1 + 1e-4):
            return "baked"
        return None

    def family(name):
        if name.startswith("lm_sign_"):
            return "lm_sign_"
        if name.endswith("_leaf"):
            return "_leaf"
        if name.startswith("pine_"):
            return "pine_"
        return ""

    def look_key(mi, mode):
        m = mats[mi]
        pbr = m.get("pbrMetallicRoughness", {})
        return (family(m.get("name", "")), bool(m.get("doubleSided", False)),
                round(pbr.get("roughnessFactor", 1.0), 3), round(pbr.get("metallicFactor", 1.0), 3),
                json.dumps(m.get("extensions", {}), sort_keys=True), mode, m.get("alphaMode", "OPAQUE"),
                round(m.get("alphaCutoff", 0.5), 3), json.dumps([round(c, 4) for c in m.get("emissiveFactor", [0, 0, 0])]),
                "emissiveTexture" in m)

    def emit(bucket_prims, verts):
        pos = np.concatenate([v[0] for v in verts])
        nrm = np.concatenate([v[1] for v in verts])
        uv = np.concatenate([v[2] for v in verts])
        idx = []
        base = 0
        for v in verts:
            idx.append(v[3] + base)
            base += len(v[0])
        idx = np.concatenate(idx)
        attrs = {"POSITION": add_acc(pos, "VEC3", 34962), "NORMAL": add_acc(nrm, "VEC3", 34962),
                 "TEXCOORD_0": add_acc(uv, "VEC2", 34962)}
        if any(len(v) > 4 for v in verts):
            if not all(len(v) > 4 for v in verts):
                sys.exit("a material with tile picks on only some of its surfaces")
            attrs["TEXCOORD_1"] = add_acc(np.concatenate([v[4] for v in verts]), "VEC2", 34962)
        return {"attributes": attrs, "indices": add_acc(idx, "SCALAR", 34963)}

    n_sheet = [0]
    report = []
    for b in order:
        mats_in = buckets[b]
        prims = []
        kept = [k.search(b) for k in keep]
        untouched = any(kept)
        groups = {}
        for mi, parts in mats_in.items():
            mode = None if untouched else atlas_mode(mi, parts)
            if mode:
                groups.setdefault(look_key(mi, mode), []).append(mi)
            else:
                p = emit(None, parts)
                if mi >= 0:
                    p["material"] = copy_material(mi)
                prims.append(p)
        for key, mis in groups.items():
            if len(mis) == 1:
                p = emit(None, mats_in[mis[0]])
                p["material"] = copy_material(mis[0])
                prims.append(p)
                continue
            # tiles, tallest first
            tiles = []
            for mi in mis:
                m = mats[mi]
                pbr = m["pbrMetallicRoughness"]
                ti = pbr["baseColorTexture"]["index"]
                _, img = image_of(j, bn, ti)
                fac = np.array(pbr.get("baseColorFactor", [1, 1, 1, 1]), dtype=np.float64)
                a = np.asarray(img).astype(np.float64)
                if np.any(fac != 1.0):
                    # the factor is linear: multiply in linear and back to sRGB
                    lin = srgb_to_lin(a[..., :3]) * fac[:3]
                    a[..., :3] = np.where(lin <= 0.0031308, lin * 12.92, 1.055 * lin ** (1 / 2.4) - 0.055) * 255.0
                    a[..., 3] *= fac[3]
                img = Image.fromarray(np.clip(np.round(a), 0, 255).astype(np.uint8), "RGBA")
                uvs = np.concatenate([p[2] for p in mats_in[mi]])
                samp = j["textures"][ti].get("sampler")
                clamp = samp is not None and j["samplers"][samp].get("wrapS") == 33071
                rep = (not clamp) and (uvs.min() < -1e-4 or uvs.max() > 1 + 1e-4)
                tiles.append({"mi": mi, "img": img, "rep": rep, "flat": is_flat(img)})
            tiles.sort(key=lambda t: -t["img"].size[1])
            # pack into sheets
            sheets = []
            cur = None
            for t in tiles:
                w, h = t["img"].size
                pad = pad_of(w, h)
                bw, bh = w + 2 * pad, h + 2 * pad
                bw += (-bw) % 4
                bh += (-bh) % 4
                at = cur["shelf"].place(bw, bh) if cur and len(cur["tiles"]) < MAX_TILES else None
                if at is None:
                    cur = {"shelf": Shelf(SHEET_W, SHEET_H_MAX), "tiles": []}
                    sheets.append(cur)
                    at = cur["shelf"].place(bw, bh)
                    if at is None:
                        sys.exit("tile too big for a sheet: %s" % mats[t["mi"]].get("name"))
                t["at"], t["pad"], t["bw"] = at, pad, bw
                cur["tiles"].append(t)
            for sh in sheets:
                if len(sh["tiles"]) == 1:
                    t = sh["tiles"][0]
                    p = emit(None, mats_in[t["mi"]])
                    p["material"] = copy_material(t["mi"])
                    prims.append(p)
                    continue
                H = sh["shelf"].height()
                H += (-H) % 4
                W = SHEET_W
                if max(t["at"][0] + t["bw"] for t in sh["tiles"]) <= W // 2:
                    W //= 2
                baked = key[5] == "baked"
                canvas = np.zeros((H, W, 4), np.uint8)
                rects, avgs = [], []
                verts = []
                for k, t in enumerate(sh["tiles"]):
                    w, h = t["img"].size
                    x, y = t["at"]
                    blk = bordered(t["img"], t["pad"], t["rep"] and not baked)
                    canvas[y:y + blk.shape[0], x:x + blk.shape[1]] = blk
                    ix, iy = x + t["pad"], y + t["pad"]
                    rects.append([ix / W, iy / H, w / W, h / H])
                    a = np.asarray(t["img"]).astype(np.float64)
                    lin = srgb_to_lin(a[..., :3]).reshape(-1, 3).mean(0)
                    avgs.append([float(lin[0]), float(lin[1]), float(lin[2]), float(math.log2(t["pad"]) - 0.5)])
                    for part in mats_in[t["mi"]]:
                        if baked:
                            uv = part[2].astype(np.float64)
                            if t["flat"]:
                                uv = np.full_like(uv, 0.5)
                            uv = np.array([ix / W, iy / H]) + uv * np.array([w / W, h / H])
                            verts.append((part[0], part[1], uv.astype(np.float32), part[3]))
                            continue
                        u2 = np.empty((len(part[0]), 2), np.float32)
                        u2[:, 0] = (k + 0.5) / 256.0
                        u2[:, 1] = 1.0 if t["rep"] else 0.0
                        verts.append(part + (u2,))
                buf = io.BytesIO()
                Image.fromarray(canvas, "RGBA").save(buf, "PNG", optimize=True)
                fam, ds, rough, metal, ext = key[:5]
                n_sheet[0] += 1
                base = "%s%d" % (o.sheet, n_sheet[0])
                name = {"lm_sign_": "lm_sign_" + base, "_leaf": base + "_leaf", "pine_": "pine_" + base}.get(fam, base)
                out["images"].append({"bufferView": add_view(buf.getvalue()), "mimeType": "image/png", "name": name})
                out["textures"].append({"source": len(out["images"]) - 1, "sampler": sheet_sampler})
                sheet_tex = len(out["textures"]) - 1
                if baked:
                    # the first material's own settings (they share them all), on the sheet
                    m = json.loads(json.dumps(mats[sh["tiles"][0]["mi"]]))
                    m["name"] = name
                    m["extras"] = {"atlas_baked": True}
                    m["pbrMetallicRoughness"]["baseColorTexture"] = {"index": sheet_tex}
                    m["pbrMetallicRoughness"].pop("baseColorFactor", None)
                    if "emissiveTexture" in m:
                        m["emissiveTexture"] = {"index": sheet_tex}
                else:
                    m = {"name": name, "doubleSided": ds,
                         "pbrMetallicRoughness": {"baseColorTexture": {"index": sheet_tex},
                                                  "metallicFactor": metal, "roughnessFactor": rough},
                         "extras": {"atlas": {"rects": rects, "avg": avgs}}}
                    if json.loads(ext):
                        m["extensions"] = json.loads(ext)
                out["materials"].append(m)
                p = emit(None, verts)
                p["material"] = len(out["materials"]) - 1
                prims.append(p)
                report.append("%s: %d materials on a %dx%d sheet%s" % (name, len(sh["tiles"]), W, H,
                                                                       " (UVs moved)" if baked else ""))
        out["meshes"].append({"name": b, "primitives": prims})
        out["nodes"].append({"name": b, "mesh": len(out["meshes"]) - 1})
        out["scenes"][0]["nodes"].append(len(out["nodes"]) - 1)

    while len(blob) % 4:
        blob.append(0)
    out["buffers"] = [{"byteLength": len(blob)}]
    if not out["samplers"]:
        del out["samplers"]
    js = json.dumps(out, separators=(",", ":")).encode()
    js += b" " * ((-len(js)) % 4)
    with open(o.out, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(blob)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A))
        f.write(js)
        f.write(struct.pack("<II", len(blob), 0x004E4942))
        f.write(bytes(blob))
    n_in = sum(len(m["primitives"]) for m in j["meshes"])
    n_out = sum(len(m["primitives"]) for m in out["meshes"])
    print("%s: %d surfaces in %d nodes -> %d surfaces in %d nodes" % (o.out, n_in, len(j["nodes"]), n_out,
                                                                    len(out["nodes"])))
    for r in report:
        print("  " + r)


if __name__ == "__main__":
    main()
