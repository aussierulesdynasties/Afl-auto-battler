# The town at the tones the broadcast shows. The game's sun lifts a mid grey of 120 to 180-215 on the film, so painted walls and iron at their paint-chip colours burn to white: every wall and
# roof keeps its colour and its place in the order of light and dark, with a soft top (roofs about 150, walls about 130). Reds a little greyer, as thirty-year-old tiles are.
def soften(eff, cap):          # eff sRGB 0-255 (n, 3)
    L = eff @ [.299, .587, .114]; n = np.where(L < 70, L, 70 + (cap - 70) * (1 - np.exp(-(np.maximum(L, 70) - 70) / (cap - 70)))); o = eff * (n / np.maximum(L, 1))[:, None]; s = (o.max(1) - o.min(1)) / np.maximum(o.max(1), 1); w = np.clip((s - .38) / .3, 0, 1)[:, None]; red = w * (o[:, :1] > o[:, 1:2] * 1.25); return o * (1 - red) + o * np.array([.80, .84, .76]) * red
ROOF9, WALL9, WHITE9 = 156., 120., 172.
PALE9 = unary_union([SCH.buffer(3), WBOX.buffer(1)])          # the old school and the long white building are the palest walls in frame 5920: they keep more of their white
pale9 = lambda V: shapely.contains_xy(PALE9, V[:, 0], V[:, 2])[:, None]
_done = set(); _tm = {}
def tmean(m):
    if m not in _tm: _tm[m] = tolin(b1_get(m).reshape(-1, 3)).mean(0) if "baseColorTexture" in next(x for x in B1.j["materials"] if x["name"] == m)["pbrMetallicRoughness"] else np.ones(3)
    return _tm[m]
for p in B1.prims:
    if not p.node.startswith(("bg_bld", "bg_roof")) or "COLOR_0" not in p.src["attributes"] or p.src["attributes"]["COLOR_0"] in _done: continue
    tmean(p.mat)
    i = p.src["attributes"]["COLOR_0"]; _done.add(i); f = np.array(next(m for m in B1.j["materials"] if m["name"] == p.mat)["pbrMetallicRoughness"].get("baseColorFactor", [1, 1, 1, 1])[:3]); a = B1.j["accessors"][i]; v = B1.j["bufferViews"][a["bufferView"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0); C = B1.acc(i).copy(); mx = 65535. if C.dtype == np.uint16 else 255. if C.dtype == np.uint8 else 1.
    assert v.get("byteStride", 0) in (0, C.nbytes // len(C)), "stride"
    c9 = tosrgb(C[:, :3] / mx * _tm[p.mat] * f); e = soften(c9, ROOF9 if "roof" in p.node else WALL9)
    if "bld" in p.node and len(p.V): _at = np.zeros(len(C), bool); _at[p.T.ravel()] = pale9(p.V.reshape(-1, 3))[:, 0]; e[_at] = soften(c9[_at], WHITE9); q = tolin(e) / np.maximum(_tm[p.mat] * f, 1e-3); C[:, :3] = np.clip(q * mx, 0, mx).round() if mx > 1 else np.clip(q, 0, 1); B1.b[o:o + C.nbytes] = C.tobytes()
def tone_new(K, nodes, mean):
    for (n_, m_, h_), L_ in K.new.items():
        if not h_ or not n_.startswith(nodes) or m_.startswith("glass"): continue
        mm = np.asarray(mean(m_))
        for a, (V, N, U, C) in enumerate(L_):
            flat = np.repeat(np.abs(N[:, :1, 1]) > .3, 3, 1).ravel(); c = tosrgb(C.reshape(-1, 3) * mm); e = np.where(flat[:, None], soften(c, ROOF9), np.where(pale9(V.reshape(-1, 3)), soften(c, WHITE9), soften(c, WALL9))); L_[a] = (V, N, U, np.clip(tolin(e) / mm, 0, 4).reshape(C.shape))
tone_new(B1, ("bg_far_houses", "bg_view"), tmean); tone_new(k, ("nh_town", "nh_hill", "ryde_stand", "nh_shelter", "oval_fence", "nh_fences"), lambda m: MEAN[m])
