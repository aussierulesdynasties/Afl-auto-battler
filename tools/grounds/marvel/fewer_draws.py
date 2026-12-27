"""Marvel's models in fewer draws, the same look (tests/run_orbit_tests.gd: under 80 over the four files). Last step on each file, after outside.py and esplanade.py.

    python tools/grounds/marvel/fewer_draws.py IN_DIR OUT_DIR        marvel.glb, landmarks.glb, gates.glb, bridges.glb

1. Plain paints (no picture) of one node that glow become one paint: a small sheet of colour squares, each corner at the middle of its own square, for the paint and for the glow.
2. Plain paints that don't glow become little flat pictures, and seldom-seen 1024 px pictures are halved, so that ../atlas_glb.py can put them on shared sheets.
3. Nodes: what stands outside the bowl whatever way it faces (GroundModels.SHELL "walls") goes to merged_walls, whose sheets are named walls_*; the rest of "merged" stays. Names the game reads stay their own surface.
4. ../atlas_glb.py joins the rest.
"""
import io, json, os, re, struct, subprocess, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, "..")); import atlas_glb as A
WALLS = ["white", "base", "bluepanel", "podiumpanel", "slate", "curtain", "fcglass", "shopglass", "officeglass", "paleglass", "lobbydark", "tank", "gutter", "outer_slate", "outer_mint", "outer_conc", "outer_mesh",
         "outer_ledge", "outer_vent", "outer_frame", "outer_void", "outer_tent", "outer_dark", "outer_green"]
# read by name (SHELL both, the night's glow, ONE_SIDED, the roof test) or drawn by the engine's own shader: never on a sheet
OWN = {"bowlglass", "outer_pale", "outer_black", "outer_grid", "outer_bulb", "outer_rail", "in_dark_rim", "deck", "endroof", "fascia", "deck2", "lamp", "screen", "ribbon", "glass", "soffit"}
SIGNS = {"sign_marvel", "sign_marvel_e", "sign_stadium", "sign_stadium_e"}; ROOMS = {"in_room5g", "in_kiosk", "in_room", "in_mark", "in_clock", "in_ctrl", "in_window"}
HALVE = {"canvas", "white", "endroof", "gutter", "lobbydark", "officeglass", "paleglass", "shopglass", "signblack", "slate", "base", "fcglass", "tank", "soffit", "endrib", "paving", "concrete", "silver"}
srgb = lambda v: np.where(v <= .0031308, v * 12.92, 1.055 * np.maximum(v, 1e-9) ** (1 / 2.4) - .055)


def png(a):
    b = io.BytesIO(); Image.fromarray(a).save(b, "PNG", optimize=True); return b.getvalue()


def prep(src, dst):
    j, bn = A.read_glb(src); mats = j["materials"]; f = os.path.basename(src); blob = bytearray(bn)
    def view(x):
        while len(blob) % 4: blob.append(0)
        j["bufferViews"].append(dict(buffer=0, byteOffset=len(blob), byteLength=len(x))); blob.extend(x); return len(j["bufferViews"]) - 1
    def texture(name, data, near=False):
        j.setdefault("images", []).append(dict(name=name, mimeType="image/png", bufferView=view(data))); S = j.setdefault("samplers", []); S.append(dict(magFilter=9728 if near else 9729, minFilter=9728 if near else 9987))
        j.setdefault("textures", []).append(dict(source=len(j["images"]) - 1, sampler=len(S) - 1)); return len(j["textures"]) - 1
    def acc(a, typ):
        a = np.ascontiguousarray(a); d = dict(bufferView=view(a.tobytes()), componentType=5125 if typ == "SCALAR" else 5126, count=len(a), type=typ)
        if typ == "VEC3": d["min"], d["max"] = a.min(0).tolist(), a.max(0).tolist()
        j["accessors"].append(d); return len(j["accessors"]) - 1
    pbr = lambda m: m.setdefault("pbrMetallicRoughness", {})
    plain = lambda m: "baseColorTexture" not in pbr(m) and m.get("alphaMode", "OPAQUE") == "OPAQUE" and m["name"] not in OWN
    # 1. the plain glowing paints, node by node
    for n in j["nodes"]:
        if "mesh" not in n: continue
        me = j["meshes"][n["mesh"]]; G = {}
        for q in me["primitives"]:
            m = mats[q["material"]]
            if plain(m) and any(m.get("emissiveFactor", [0])) and "emissiveTexture" not in m: G.setdefault("soffit" in m["name"], []).append(q)
        for so, qs in G.items():
            if len(qs) < 2: continue
            K = len(qs); col = np.array([pbr(mats[q["material"]]).get("baseColorFactor", [1, 1, 1, 1])[:3] for q in qs], float); em = np.array([mats[q["material"]]["emissiveFactor"] for q in qs], float); top = float(em.max())
            pic = lambda c: png(np.repeat(np.repeat((srgb(c)[None] * 255).round().astype(np.uint8), 16, 0), 16, 1)); name = "glow_%s%s" % (n["name"], "_soffit" if so else "")
            P, N, U, I, w, r = [], [], [], [], 0, []
            for k, q in enumerate(qs):
                p = A.accessor(j, bn, q["attributes"]["POSITION"]); P.append(p); N.append(A.accessor(j, bn, q["attributes"]["NORMAL"])); U.append(np.tile([(k + .5) / K, .5], (len(p), 1))); I.append(A.accessor(j, bn, q["indices"]).ravel().astype(np.int64) + w); w += len(p)
                r += [(pbr(mats[q["material"]]).get("roughnessFactor", 1.), len(I[-1]))]
            t, e = texture(name, pic(col), True), texture(name + "_e", pic(em / top), True)
            mats.append(dict(name=name, doubleSided=True, pbrMetallicRoughness=dict(baseColorTexture=dict(index=t), metallicFactor=0., roughnessFactor=round(sum(a * b for a, b in r) / sum(b for _, b in r), 2)), emissiveFactor=[top] * 3, emissiveTexture=dict(index=e)))
            me["primitives"] = [q for q in me["primitives"] if not any(q is x for x in qs)] + [dict(attributes=dict(POSITION=acc(np.concatenate(P).astype("<f4"), "VEC3"), NORMAL=acc(np.concatenate(N).astype("<f4"), "VEC3"), TEXCOORD_0=acc(np.concatenate(U).astype("<f4"), "VEC2")), indices=acc(np.concatenate(I).astype("<u4"), "SCALAR"), material=len(mats) - 1, mode=4)]
    # 1b. glowing pictures that stay inside their own edges: the letters on one sheet (the night's glow reads sign_marvel), the rooms and boards on another, each with its own strength of glow
    for want, name in ((SIGNS, "sign_marvel"), (ROOMS, "glow_rooms")):
        for n in j["nodes"]:
            if "mesh" not in n: continue
            me = j["meshes"][n["mesh"]]; qs = [q for q in me["primitives"] if mats[q["material"]]["name"] in want]
            if len(qs) < 2: continue
            ims = [np.asarray(A.image_of(j, bn, mats[q["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"])[1].convert("RGB")) for q in qs]; o = sorted(range(len(qs)), key=lambda k: -ims[k].shape[0]); W = max(2048 if name[0] == "g" else 0, max(i.shape[1] for i in ims)); at = {}; x = y = h = 0
            for k in o:
                if x + ims[k].shape[1] > W: x = 0; y += h + 8; h = 0
                at[k] = (x, y); x += ims[k].shape[1] + 8; h = max(h, ims[k].shape[0])
            H = y + h; H += -H % 4; S = np.zeros((H, W, 3), np.uint8); E = np.zeros((H, W, 3)); P, N, U, I, w = [], [], [], [], 0
            f_ = [np.array(mats[q["material"]]["emissiveFactor"]) * mats[q["material"]].get("extensions", {}).get("KHR_materials_emissive_strength", {}).get("emissiveStrength", 1.) for q in qs]; top = float(np.max(f_))
            for k, q in enumerate(qs):
                (x, y), i = at[k], ims[k]; S[y:y + i.shape[0], x:x + i.shape[1]] = i; E[y:y + i.shape[0], x:x + i.shape[1]] = A.srgb_to_lin(i.astype(float)) * f_[k] / top
                p = A.accessor(j, bn, q["attributes"]["POSITION"]); u = A.accessor(j, bn, q["attributes"]["TEXCOORD_0"]).astype(float); assert u.min() > -1e-3 and u.max() < 1.001; e = np.array([.5 / i.shape[1], .5 / i.shape[0]]); u = np.clip(u, e, 1 - e)
                P.append(p); N.append(A.accessor(j, bn, q["attributes"]["NORMAL"])); U.append((np.array([x, y]) + u * [i.shape[1], i.shape[0]]) / [W, H]); I.append(A.accessor(j, bn, q["indices"]).ravel().astype(np.int64) + w); w += len(p)
            t = texture(name, png(S)); m = dict(name=name, doubleSided=True, pbrMetallicRoughness=dict(baseColorTexture=dict(index=t), metallicFactor=0., roughnessFactor=.8)); same = np.ptp(np.array(f_)) < 1e-6
            m.update(emissiveFactor=[min(top, 1.)] * 3, emissiveTexture=dict(index=t if same else texture(name + "_e", png((srgb(E) * 255).round().astype(np.uint8)))))
            if top > 1: m["extensions"] = dict(KHR_materials_emissive_strength=dict(emissiveStrength=top))
            mats.append(m); me["primitives"] = [q for q in me["primitives"] if not any(q is x for x in qs)] + [dict(attributes=dict(POSITION=acc(np.concatenate(P).astype("<f4"), "VEC3"), NORMAL=acc(np.concatenate(N).astype("<f4"), "VEC3"), TEXCOORD_0=acc(np.concatenate(U).astype("<f4"), "VEC2")), indices=acc(np.concatenate(I).astype("<u4"), "SCALAR"), material=len(mats) - 1, mode=4)]
    # 2. plain paints to little pictures (roughness in four steps, so they share a sheet), big seldom-seen pictures to half
    done = {}
    for m in mats:
        b = pbr(m); r, me = b.get("roughnessFactor", 1.), b.get("metallicFactor", 1.)
        if m["name"] in OWN or m["name"] in ("sign_marvel", "glow_rooms") or m.get("alphaMode", "OPAQUE") != "OPAQUE" or "atlas" in m.get("extras", {}): continue
        if not m.get("emissiveFactor") or not any(m["emissiveFactor"]):
            b["roughnessFactor"] = .85 if r >= .65 else .55 if r >= .42 else .25 if me < .2 else r
            if me < .2: b["metallicFactor"] = 0
        if plain(m) and not any(m.get("emissiveFactor", [0])):
            c = np.array(b.pop("baseColorFactor", [1, 1, 1, 1])[:3], float); a = np.empty((16, 16, 3), np.uint8); a[:] = (srgb(c) * 255).round(); b["baseColorTexture"] = dict(index=texture("flat_" + m["name"], png(a)))
        elif m["name"] in HALVE and "baseColorTexture" in b:
            t = b["baseColorTexture"]["index"]
            if t not in done:
                _, im = A.image_of(j, bn, t); done[t] = texture(m["name"], png(np.asarray(im.convert("RGB").resize((im.size[0] // 2, im.size[1] // 2), Image.BOX))))
            b["baseColorTexture"] = dict(index=done[t])
        m.pop("alphaMode", None)
    # 3. the nodes
    names = {}
    for n in list(j["nodes"]):
        if "mesh" not in n or f != "marvel.glb" or not n["name"].startswith("merged"): continue
        me = j["meshes"][n["mesh"]]; out = [q for q in me["primitives"] if mats[q["material"]]["name"] in WALLS]; me["primitives"] = [q for q in me["primitives"] if mats[q["material"]]["name"] not in WALLS]
        if out: j["meshes"].append(dict(name="merged_walls", primitives=out)); j["nodes"].append(dict({k: v for k, v in n.items() if k not in ("mesh", "name")}, name="merged_walls", mesh=len(j["meshes"]) - 1)); j["scenes"][0]["nodes"].append(len(j["nodes"]) - 1)
    for n in j["nodes"]:
        if "mesh" in n and not j["meshes"][n["mesh"]]["primitives"]: n.pop("mesh")
    # a material shared by an inside and an outside node is named by node later: nothing to do; image slots no longer used drop out in atlas_glb
    while len(blob) % 4: blob.append(0)
    j["buffers"] = [dict(byteLength=len(blob))]; s = json.dumps(j, separators=(",", ":")).encode(); s += b" " * (-len(s) % 4)
    open(dst, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(s) + len(blob)) + struct.pack("<II", len(s), 0x4E4F534A) + s + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))


def rename(path, node, was, to):
    b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); rest = b[20 + n:]
    for x in j["nodes"]:
        if x.get("name") == node:
            for q in j["meshes"][x["mesh"]]["primitives"]:
                m = j["materials"][q["material"]]
                if re.match(was, m["name"]): m["name"] = to + m["name"]
    s = json.dumps(j, separators=(",", ":")).encode(); s += b" " * (-len(s) % 4)
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 20 + len(s) + len(rest)) + struct.pack("<II", len(s), 0x4E4F534A) + s + rest)


def main(a, b):
    os.makedirs(b, exist_ok=True); tot = 0
    for f, args in (("marvel.glb", ["--keep-node", "^(roofshut|roofopen|merged_in$)", "--merge-as", "merged_walls=^merged_walls$", "--merge-as", "merged_out=^merged_out$", "--merge-as", "slab_roof=^slab_roof$", "--merge-as", "slab_out=^slab_(out|truss)$", "--merge-as", "nocast_web=^nocast_web$",
                                    "--merge-as", "nocast_truss=^nocast_truss$"]), ("landmarks.glb", ["--keep-node", "^nocast"]), ("gates.glb", []), ("bridges.glb", [])):
        t = os.path.join(b, "_" + f); prep(os.path.join(a, f), t); subprocess.run([sys.executable, os.path.join(HERE, "..", "atlas_glb.py"), t, os.path.join(b, f), "--sheet", "sheet", *args], check=True); os.remove(t)
        if f == "marvel.glb": rename(os.path.join(b, f), "merged_walls", r"sheet", "walls_"); rename(os.path.join(b, f), "merged_out", r"sheet", "walls_")
        j, _ = A.read_glb(os.path.join(b, f)); n = 0
        for x in j["nodes"]:
            if "mesh" in x: q = j["meshes"][x["mesh"]]["primitives"]; n += len(q); print("   ", x["name"], len(q), [j["materials"][y["material"]]["name"] for y in q])
        tot += n; print(f, n, "draws", os.path.getsize(os.path.join(b, f)) >> 20, "MB")
    print("in all", tot)


main(*sys.argv[1:3])
