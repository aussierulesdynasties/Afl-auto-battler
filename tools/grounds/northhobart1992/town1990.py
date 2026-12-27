# town1990.py: run by polish.py before the trees. The town and the hill beyond the aerial's edge, from the June 1990 broadcast: the Domain is bush, not bare earth; Hobart's walls are mostly
# pale boards and render, its roofs red, green and pale iron; across Argyle Street stand a long white building of three floors and the old brick and roughcast school beside it.
WOODP = Polygon([((u - 500) * 3, (v - 500) * 3) for u, v in [(462, 235), (505, 95), (620, 90), (700, 130), (780, 190), (835, 260), (852, 340), (835, 405), (870, 520), (960, 620), (985, 700), (962, 770), (890, 770), (840, 690), (780, 620), (735, 580), (690, 615), (650, 545), (600, 480), (540, 395), (490, 320), (462, 285)]]); KNOCK = Polygon([((u - 500) * 3, (v - 500) * 3) for u, v in [(-5, 840), (30, 880), (60, 930), (110, 990), (110, 1005), (-5, 1005)]])
WOODP, KNOCK = (Polygon(T2M(P.exterior.coords)) for P in (WOODP, KNOCK))      # both read off the land's own picture, which is north-up
# Knocklofty, the bush-covered hill in front of Mount Wellington in both 2023 photos: 1.5 to 3 km off, bearings 207 to 241 in the model's metres
HILL = Polygon([(d_ * math.sin(math.radians(a_)), -d_ * math.cos(math.radians(a_))) for d_, a_ in [*((1500, x_) for x_ in range(207, 242, 3)), *((3050, x_) for x_ in range(241, 206, -3))]]); shapely.prepare(HILL); KNOCK = unary_union([KNOCK, HILL])
WOODP = unary_union([WOODP, Polygon([(278, -175), (272, -95), (287, -45), (266, 6), (285, 62), (350, 70), (350, -175)])]); shapely.prepare(WOODP)
def b1_img(name):
    m = next(m for m in B1.j["materials"] if m["name"] == name); t = B1.j["textures"][m["pbrMetallicRoughness"]["baseColorTexture"]["index"]]; return B1.j["images"][t.get("source", t.get("extensions", {}).get("EXT_texture_webp", {}).get("source"))]
def b1_get(name): im = b1_img(name); return np.asarray(Image.open(io.BytesIO(B1.blobs[im["_blob"]] if "_blob" in im else B1.raw(im["bufferView"]))).convert("RGB")).astype(np.float32)
# the picture's alpha is kept: oval3d_backdrop.gdshader reads it as "this is glass", so a wall picture saved without it draws every house white
def b1_set(name, a, q=88): im = b1_img(name); b = io.BytesIO(); old = Image.open(io.BytesIO(B1.raw(im["bufferView"]))); n8 = np.clip(a, 0, 255).astype("u1"); n8 = np.dstack([n8, np.asarray(old)[..., 3]]) if old.mode == "RGBA" else n8; Image.fromarray(n8).save(b, "WEBP", quality=q, exact=True); im.pop("bufferView"); im["mimeType"] = "image/webp"; im["_blob"] = "b1_" + name; B1.blobs["b1_" + name] = b.getvalue(); print(name, a.shape, round(len(b.getvalue()) / 1e3), "kB")
# the hill's earth under the trees
G9 = b1_get("ground"); H_ = G9.shape[0]; from PIL import ImageDraw
mk = Image.new("L", (H_, H_), 0); [ImageDraw.Draw(mk).polygon([((x / 3000 + .5) * H_, (z / 3000 + .5) * H_) for x, z in M2T(P.exterior.coords)], fill=255) for P in (*shapely.get_parts(WOODP), *shapely.get_parts(KNOCK))]; mk = np.asarray(mk) > 0
r_, g_, b_ = G9[..., 0], G9[..., 1], G9[..., 2]; earth = np.clip((r_ - g_ - 3) / 9, 0, 1) * np.clip((g_ - b_ - 1) / 5, 0, 1) * np.clip((150 - r_) / 30, 0, 1) * mk; earth = gaussian_filter(earth.astype(np.float32), 1.2)
_n = np.random.default_rng(90); nz = np.asarray(Image.fromarray(_n.normal(0, 1, (H_ // 4, H_ // 4)).astype(np.float32)).resize((H_, H_), Image.BICUBIC)); nz2 = np.asarray(Image.fromarray(gaussian_filter(_n.normal(0, 1, (H_ // 16, H_ // 16)), 1.2).astype(np.float32) * 3).resize((H_, H_), Image.BICUBIC))
bush = np.stack([58 + 7 * nz + 9 * nz2, 64 + 7 * nz + 6 * nz2, 42 + 5 * nz + 4 * nz2], -1); G9 = G9 * (1 - earth[..., None]) + bush * earth[..., None]
# the streets in the picture take the tone of the aerial's asphalt; the school grounds behind Letitia Street were painted maroon
_rm = ((G9.mean(2) < 92) & (np.ptp(G9, axis=2) < 14) & (earth < .05)).astype(np.float32); _rm = np.clip(gaussian_filter(_rm, 1.0) * 1.5 - .25, 0, 1)[..., None]; G9 = G9 * (1 - _rm + _rm * np.array([1.42, 1.38, 1.31]))
_bx = [int((v + 1500) / 3000 * H_) for v in (-345, -95, 45, 300)]; _sub = G9[_bx[2]:_bx[3], _bx[0]:_bx[1]]; _ma = np.clip((_sub[..., 0] - _sub[..., 1] - 5) / 5, 0, 1); _ma = gaussian_filter(_ma, 1.5)[..., None]; _sub[:] = _sub * (1 - _ma) + _sub.mean(2, keepdims=True) * np.array([1.36, 1.38, 1.14]) * _ma
b1_set("ground", G9, 90); print("bush over", round(float(earth.mean()) * 9, 2), "km2")
_ra = b1_get("road_asphalt"); print("asphalt", _ra.mean((0, 1)).round()); _rl = _ra.mean((0, 1)); b1_set("road_asphalt", np.clip((_rl + (_ra - _rl) * .6) * np.array([106, 102, 95]) / _rl, 0, 255), 90)
# walls and roofs: the painted sheets carry too much grey, and most of the brick goes pale
for n, p in (("facade_block_v0", .34), ("facade_block_v1", .34), ("facade_house_v0", .32), ("facade_house_v1", .32), ("roof_house_metal", .36), ("roof_house_tile", .5)): a = b1_get(n); w = np.clip((a.mean(2) - 135) / 12, 0, 1)[..., None]; b1_set(n, a * (1 - w) + 255 * (np.clip(a, 1, 255) / 255) ** p * w, 92)
B1.b = bytearray(B1.b); PALE = np.array([(226, 220, 204), (232, 230, 222), (214, 204, 176), (222, 212, 188), (206, 212, 204), (228, 224, 210)], float); RF = np.array([(150, 52, 50), (168, 74, 56), (108, 140, 118), (196, 198, 192), (206, 208, 204), (170, 174, 172), (140, 62, 52), (178, 178, 170), (124, 150, 132)], float)
def repaint(p, fn):
    i = p.src["attributes"]["COLOR_0"]; a = B1.j["accessors"][i]; v = B1.j["bufferViews"][a["bufferView"]]; C = B1.acc(i).copy(); lab = comps(p); one = np.full(len(C), -1); one[p.T.ravel()] = np.repeat(lab, 3); s = tosrgb(C[:, :3] / 65535.0); u, first = np.unique(one, return_index=True); idx = np.searchsorted(u, one); h = np.array([hash((round(float(x), 0), 7)) % 1000 for x in B1_X(p)[first]]) / 1000.0; s2 = fn(s, idx, s[first], h); C[:, :3] = np.clip(tolin(s2) * 65535, 0, 65535).astype(C.dtype)
    o = v.get("byteOffset", 0) + a.get("byteOffset", 0); st = v.get("byteStride") or C.itemsize * C.shape[1]; assert st == C.itemsize * C.shape[1]; B1.b[o:o + C.nbytes] = C.tobytes()
def B1_X(p): V = np.zeros((p.T.max() + 1, 3)); V[p.T.ravel()] = p.V.reshape(-1, 3); return V[:, 0] * 3.7 + V[:, 2] * 1.3
def walls(s, idx, f, h): br = (f[:, 0] - f[:, 2] > 60) & (f[:, 0] < 165); ch = br & (h < .62); t = PALE[(h * 1000).astype(int) % len(PALE)]; k_ = np.where(ch[:, None], t / np.maximum(f, 1), np.where(br[:, None], 1.08, 1.03)); return s * k_[idx]
def roofs(s, idx, f, h): dark = (f.mean(1) < 118) | (f[:, 2] - f[:, 0] > 45); ch = dark & ((h < .80) | (f[:, 2] - f[:, 0] > 45)); t = RF[(h * 1000).astype(int) % len(RF)]; g = np.clip(s.mean(1) / np.maximum(f.mean(1), 1)[idx], .75, 1.2)[:, None]; return np.where(ch[idx][:, None], t[idx] * g, s)
for p in B1.prims:
    if p.node.startswith("bg_bld_house") or p.node.startswith("bg_bld_block"): repaint(p, walls)
    elif p.node.startswith("bg_roof_house"): repaint(p, roofs)
def wood(x, z): return shapely.contains_xy(WOODP, x, z)

# across Argyle Street: places, widths and heights from the broadcast's solved camera (frame 5920, eye 12.17 m)
EYE9, DIR9 = np.array([-58.634, -58.321]), math.atan2(1.451, 9.852)
def seen(x, d): a = DIR9 + math.atan((x - 595) / 2801); return EYE9 + d * np.array([math.cos(a), math.sin(a)])          # frame column x, d metres from the camera
def lie(q): y = float(G0.height(q[0], -q[1])); return y
def far_box(q, sx, sy, sz, y, U, col): put("nh_plain", box(v3(q, y + sy / 2), v3(U, 0) * sx, UP * sy, v3(np.array([-U[1], U[0]]), 0) * sz), col)
# the school of brick and roughcast
SCH_D = 13.0; SCH_Y = -4.6; _v = np.array([229.0, -30.0]) - EYE9; _v /= np.linalg.norm(_v); SV, SU = v3(_v, 0), v3(np.array([-_v[1], _v[0]]), 0); SCH_C = np.array([229.0, -30.0]) + SU[[0, 2]] * 2.6        # SU to the right as seen from the ground
SCH = Polygon([SCH_C + SU[[0, 2]] * a + _v * b for a, b in ((-19.5, -1), (19.5, -1), (19.5, SCH_D + 2), (-19.5, SCH_D + 2))]); n1 = 0
# the long white building stands where the broadcast shows it, not where the turn would carry it
WB = lambda V: (V[:, 0] > 226) & (V[:, 0] < 280) & (V[:, 2] > -12) & (V[:, 2] < 42)
WBOX = sbox(226, -12, 280, 42)
def home(V): W = V.copy(); W[:, [0, 2]] = M2T(V[:, [0, 2]]); g = WB(W); return np.where(g[:, None], W, V)
for nd in ALLB: B1.bend(nd, "", home)
for p in B1.prims:
    if not p.node.startswith(ALLB): continue
    mid = p.V[:, :, [0, 2]].mean(1); nr = np.abs(mid - SCH_C).max(1) < 90
    if not nr.any(): continue
    lab = comps(p)
    for c in np.unique(lab[nr]):
        i = lab == c; P9 = p.V[i]; hull = shapely.multipoints(P9[:, :, [0, 2]].reshape(-1, 2)).convex_hull; inw = P9[:, :, 0].min() > 226 and P9[:, :, 0].max() < 280 and P9[:, :, 2].min() > -12 and P9[:, :, 2].max() < 42
        if (hull.area < 1600 and hull.intersection(SCH.union(WBOX)).area > 1 and not inw) or (inw and p.node.startswith(("bg_roof_plant", "bg_clad"))): p.keep &= ~i; n1 += int(i.sum())
print("cleared for the school", n1)
def S9(x, y, z=0.0): return v3(SCH_C, y) + SU * x - SV * z          # z toward the ground
CR9, BR9, CR8 = (236, 224, 204), (150, 84, 70), (242, 234, 218)
def front(x0, x1, z, rows, top):
    """a wall facing the ground: bands of brick and roughcast with windows; its two short ends"""
    a, b = S9(x0, 0, z)[[0, 2]], S9(x1, 0, z)[[0, 2]]; nn = -SV[[0, 2]]; y = SCH_Y
    for y1, mat, col, wy, step, wd in rows:
        ops = []
        if wy: m = max(1, int((x1 - x0) / step)); ops = [((x1 - x0) * (i + .5) / m - wd / 2, (x1 - x0) * (i + .5) / m + wd / 2, wy[0], wy[1], "win") for i in range(m)]
        wall(a, b, nn, y, y1, mat, col, ops, CR8); y = y1
    for q in (x0, x1): put("nh_plain", quad(S9(q, SCH_Y, z), S9(q, SCH_Y, -SCH_D), S9(q, top, -SCH_D), S9(q, top, z)), CR9)
LOW = [(4.9, "nh_brick", BR9, (1.6, 4.1), 3.0, 1.5), (6.6, "nh_plain", CR9, None, 0, 0)]; TOPR = (12.4, "nh_plain", CR9, None, 0, 0)
front(-19, -3.6, 0, LOW + [(10.0, "nh_plain", CR9, (7.0, 9.6), 1.9, 1.2), TOPR], 12.4); front(-3.6, -1.0, 0, LOW + [(10.0, "nh_brick", BR9, None, 0, 0), TOPR], 12.4)
front(-1.0, 8.8, 1.2, LOW + [(10.0, "nh_brick", BR9, (7.4, 9.4), 2.3, 1.2), (14.2, "nh_plain", CR9, (11.6, 12.8), 2.4, .9)], 14.2); front(8.8, 19, 0, LOW + [(10.0, "nh_brick", BR9, (7.4, 9.4), 2.5, 1.2), TOPR], 12.4)
put("nh_plain", quad(S9(-19, SCH_Y, -SCH_D), S9(19, SCH_Y, -SCH_D), S9(19, 12.4, -SCH_D), S9(-19, 12.4, -SCH_D)), CR9)
TAN9 = (186, 132, 100); hz = SCH_D / 2; r0, r1 = S9(-13, 16.5, -hz), S9(13, 16.5, -hz); e = [S9(-19, 12.3, 0), S9(19, 12.3, 0), S9(19, 12.3, -SCH_D), S9(-19, 12.3, -SCH_D)]
for f in ([e[0], e[1], r1, r0], [e[2], e[3], r0, r1]): pane("nh_tile", f, TAN9, SU, UP * 1.2)
for f in ([e[1], e[2], r1], [e[3], e[0], r0]): pane("nh_tile", f, TAN9, SV, UP * 1.2)
def gable9(x, w, y0, h, z):
    """a cream gable standing in the parapet, a tiled roof running back from it"""
    P = [S9(x - w / 2, y0, z), S9(x + w / 2, y0, z), S9(x + w / 2, y0 + h * .28, z), S9(x + w * .30, y0 + h * .42, z), S9(x, y0 + h, z), S9(x - w * .30, y0 + h * .42, z), S9(x - w / 2, y0 + h * .28, z)]; Q9 = [p + SV * .35 for p in P]; put("nh_plain", poly3(P), CR9); put("nh_plain", poly3(Q9), CR9)
    for i in range(1, 6): put("nh_plain", quad(P[i + 1], P[i], Q9[i], Q9[i + 1]), CR8)
    bk = SV * (hz + z)
    for s in (-1, 1): pane("nh_tile", [S9(x + s * w * .42, y0 + h * .1, z), S9(x + s * w * .42, y0 + h * .1, z) + bk, S9(x, y0 + h * .82, z) + bk, S9(x, y0 + h * .82, z)], TAN9, SV, UP * 1.2)
for x, w, h in ((-15.1, 4.2, 2.3), (-10.5, 4.6, 2.5), (-5.1, 5.2, 3.9), (10.9, 2.4, 1.6)): gable9(x, w, 12.4, h, .05)
gable9(3.0, 7.4, 14.2, 2.0, 1.25)
for x, y, z in ((-18.6, 12.4, .1), (-12.8, 12.4, .1), (-7.9, 12.4, .1), (-1.0, 14.2, 1.3), (8.2, 14.2, 1.3), (15.0, 12.4, .1), (18.6, 12.4, .1)): put("nh_plain", box(S9(x, y + .6, z), SU * .9, UP * 1.3, SV * .9), CR9); put("nh_plain", box(S9(x, y + 1.31, z), SU * 1.2, UP * .14, SV * 1.2), CR8)
def cup(x, y, r, h, z=-4.0): c = S9(x, y, z); put("nh_plain", tube(c, c + UP * h, r, r, 10), CR9); put("nh_plain", tube(c + UP * h, c + UP * (h + r * .9), r * 1.15, r * .62, 10), CR8); put("nh_plain", tube(c + UP * (h + r * .9), c + UP * (h + r * 1.5), r * .62, .05, 10), CR8)
cup(-1.0, 14.6, 1.0, 3.6); cup(12.9, 13.4, .7, 1.6); put("nh_plain", tube(S9(3.5, 15.5, -3.5), S9(3.5, 22.3, -3.5), .07, .04, 6), (228, 228, 222)); print("the school's land", round(lie(SCH_C), 1))
# the white building: white, no boxes on its roof, its top at 12.2 m
_top = max(p.V[p.keep & WB(p.V.mean(1))][:, :, 1].max() for p in B1.prims if p.node.startswith("bg_bld_block") and (p.keep & WB(p.V.mean(1))).any()); _s = (12.2 + 4) / (_top + 4); print("white building top", round(float(_top), 1))
for nd in ("bg_bld_block", "bg_roof_block", "bg_flash_block"): B1.bend(nd, "", lambda V: np.c_[V[:, 0], np.where(WB(V), (V[:, 1] + 4) * _s - 4, V[:, 1]), V[:, 2]])
for p in B1.prims:
    if not p.node.startswith(("bg_bld_block", "bg_roof_block")): continue
    g = WB(p.V.mean(1)) & p.keep
    if not g.any(): continue
    vi = np.unique(p.T[g]); i = p.src["attributes"]["COLOR_0"]; a = B1.j["accessors"][i]; v = B1.j["bufferViews"][a["bufferView"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0); C = B1.acc(i).copy(); C[vi, :3] = (tolin(np.array((236, 230, 218) if "bld" in p.node else (200, 200, 194))) * 65535).astype(C.dtype); B1.b[o:o + C.nbytes] = C.tobytes(); print("white", p.node, len(vi))
# left of the school: a long building, grey glass over brick; a house with a tiled roof on the rise behind it, its pale fence; the frame over the highway
BU = np.array([-math.sin(DIR9 - .2), math.cos(DIR9 - .2)]); BN = np.array([BU[1], -BU[0]]); BN = BN if BN @ (EYE9 - seen(60, 285)) > 0 else -BN
def block(c, w, dp, y0, bands, roofc, over=.4):
    a, b = c - BU * w / 2, c + BU * w / 2; cs = [a, b, b - BN * dp, a - BN * dp]; ns = [BN, BU, -BN, -BU]
    for i in range(4):
        y = y0; p_, q_ = cs[i], cs[(i + 1) % 4]
        for y1, mat, col, ops in bands: wall(p_, q_, ns[i], y, y1, mat, col, ops(np.linalg.norm(q_ - p_)) if ops and i < 2 else [], (206, 212, 210)); y = y1
    m = c - BN * dp / 2; put("nh_plain", box(v3(m, y + .15), v3(BU, 0) * (w / 2 + over), UP * .15, v3(BN, 0) * (dp / 2 + over)), roofc)
row9 = lambda y0, y1, st, wd: (lambda L: [(L * (i + .5) / max(1, int(L / st)) - wd / 2, L * (i + .5) / max(1, int(L / st)) + wd / 2, y0, y1, "win") for i in range(max(1, int(L / st)))])
_c = seen(52, 285); block(_c, 19, 11, min(-2.4, lie(_c) - 1), [(1.9, "nh_brick", (150, 88, 72), None), (4.7, "nh_plain", (150, 166, 168), row9(2.2, 4.2, 2.1, 1.75))], (206, 214, 206)); OBST = [Polygon([_c + BU * a - BN * b for a, b in ((-11, -2), (11, -2), (11, 13), (-11, 13))])]
_c = seen(254, 331); hy = 2.9; HU = BU * 7.0; ye9 = 5.7; bl = [_c - HU, _c + HU, _c + HU - BN * 8, _c - HU - BN * 8]
for i, n9 in enumerate((BN, BU, -BN, -BU)): L9 = np.linalg.norm(bl[(i + 1) % 4] - bl[i]); wall(bl[i], bl[(i + 1) % 4], n9, min(hy, lie(_c)) - 1, ye9, "nh_plain", (232, 222, 198), [(.9, 2.9, 3.6, 5.2, "win"), (4.6, 5.6, 3.0, 5.2, "door")] if i == 0 else [], (226, 220, 206), (84, 70, 60))
ea = [v3(p, ye9) for p in (bl[0] - BU * .5 + BN * .5, bl[1] + BU * .5 + BN * .5, bl[2] + BU * .5 - BN * .5, bl[3] - BU * .5 - BN * .5)]; rg = [v3(_c - BU * 4.0 - BN * 4, 9.0), v3(_c + BU * 6.4 - BN * 4, 9.0)]; T9 = (196, 96, 70)
for f in ([ea[0], ea[1], rg[1], rg[0]], [ea[2], ea[3], rg[0], rg[1]]): pane("nh_tile", f, T9, v3(BU, 0), UP * 1.2)
for f in ([ea[1], ea[2], rg[1]], [ea[3], ea[0], rg[0]]): pane("nh_tile", f, T9, v3(BN, 0), UP * 1.2)
OBST.append(Polygon(bl).buffer(1.5))
# the pale fence on the rise (frame columns 108 to 193, rows 249 to 259) where the land comes up to its foot; behind it the arched frame over the highway: two legs at the left, one at the right,
# its beam bowed and turned down past the right leg; a street lamp beside it
TILT9 = math.atan2(.913, math.hypot(9.853, 1.451)); y9_ = lambda v, d: 12.172 - d * math.tan(TILT9 + math.atan((v - 446.5) / 2801)); g9 = (168, 174, 172)
_fe = [min((seen(u, d) for d in np.arange(334, 375, .5)), key=lambda q: abs(lie(q) - y9_(259.3, np.hypot(*(q - EYE9))))) for u in np.arange(108, 194, 8.5)]; print("pale fence at", [round(float(np.hypot(*(q - EYE9)))) for q in _fe])
for p, q in zip(_fe, _fe[1:]): put("nh_plain", beam(v3((p), lie(p) + .45), v3(q, lie(q) + .45), .12, 1.5), (214, 212, 198))
D90 = 366.0; _h = [(113.2, 181.8), (126.0, 179.0), (148.5, 177.4), (176.0, 179.6), (200.5, 185.4), (213.4, 205.6)]; _h = [v3(seen(u, D90), y9_(v, D90) - .4) for u, v in _h]
for p, q in zip(_h, _h[1:]): put("nh_plain", beam(p, q, .6, .8), g9)
for u, w, v in ((117.0, .5, 183.0), (128.5, .5, 180.5), (196.0, .8, 186.0)): q = seen(u, D90); a, b = lie(q) - .4, y9_(v, D90); put("nh_plain", box(v3(q, (a + b) / 2), v3(BU, 0) * w / 2, UP * (b - a) / 2, v3(BN, 0) * w / 2), g9)
_q, _r = seen(211.5, D90 + 4), seen(204.0, D90 + 4); _y = y9_(158, D90 + 4); put("nh_plain", tube(v3(_q, lie(_q) - .3), v3(_q, _y), .11, .07, 6), g9); put("nh_plain", beam(v3(_q, _y), v3(_r, _y + .1), .08, .08), g9); put("nh_plain", beam(v3(_r, _y + .08), v3(_r + (_r - _q) * .6, _y + .1), .3, .14), (200, 202, 196))
print("frame over the highway", [np.round(p, 1).tolist() for p in _h], "land", round(lie(_q), 1))
_nb = B1.drop("bg_bridges", "", lambda c: (np.abs(c[:, 0] - 280) < 22) & (np.abs(c[:, 2] + 52) < 24)); print("sloping bridge of today out", _nb)      # the 1990 frame shows no such ramp there
def tree9(TB, TK):
    """trees in front of that fence end under it, as in the frame; none in front of the arched frame"""
    q = TB[:, [0, 2]] - EYE9; a = np.arctan2(q[:, 1], q[:, 0]) - DIR9; d = np.hypot(*q.T); u = 595 + 2801 * np.tan(np.clip(a, -1.2, 1.2)); i = (np.abs(a) < 1) & (u > 85) & (u < 235); out = i & (d > 326) & (d < 376); low = i & (d > 250) & (d <= 326); TB = TB.copy(); top = np.array([y9_(263, x) for x in d[low]]) - TB[low, 1]
    TB[low, 3] = np.minimum(TB[low, 3], np.maximum(top, 2.5)); TB[low, 4] = np.minimum(TB[low, 4], TB[low, 3] * .5); print("trees before the frame out", int(out.sum()), "lowered", int(low.sum())); return TB[~out], TK[~out]
# cars in the yard over the road on a match day (the yard's own bays run on past the aerial's edge)
_r9 = np.random.default_rng(1990); PAINT = [(236, 238, 238), (214, 220, 226), (190, 198, 206), (228, 224, 208), (150, 170, 196), (196, 60, 52), (92, 116, 150), (206, 196, 164), (240, 240, 236)]; YC = 0; cx, cz = R.CARS and 0, 0
def far_car(q, U, col):
    y = lie(q); N = np.array([-U[1], U[0]]); A = lambda f, s, h: v3(q + U * f + N * s, y + h); global YC; YC += 1
    lo = [A(f, s, .22) for f, s in ((2.15, .82), (-2.15, .82), (-2.15, -.82), (2.15, -.82))]; hi = [A(f, s, .84) for f, s in ((2.1, .8), (-2.1, .8), (-2.1, -.8), (2.1, -.8))]; ca = [A(f, s, 1.36) for f, s in ((.45, .62), (-1.25, .62), (-1.25, -.62), (.45, -.62))]; cb = [A(f, s, .84) for f, s in ((1.0, .74), (-1.75, .74), (-1.75, -.74), (1.0, -.74))]
    V = [quad(lo[i], lo[(i + 1) % 4], hi[(i + 1) % 4], hi[i]) for i in range(4)] + [quad(*hi), quad(*ca)]; put("nh_plain", np.concatenate(V), col, node="nh_cars"); put("nh_plain", np.concatenate([quad(cb[i], cb[(i + 1) % 4], ca[(i + 1) % 4], ca[i]) for i in range(4)]), (52, 60, 68), node="nh_cars")
    put("nh_plain", np.concatenate([quad(A(f + .32, s, .02), A(f - .32, s, .02), A(f - .32, s, .6), A(f + .32, s, .6)) for f in (1.35, -1.35) for s in (.83, -.83)]), (34, 34, 36), node="nh_cars")
for d9 in (252, 264, 270, 246, 258):
    for x9 in np.arange(8, 262 - max(0, d9 - 250) * 1.0, 24.0):
        q = seen(x9 + _r9.uniform(-3, 3), d9)
        if REGION.buffer(4).contains(Point(q)) or any(o.buffer(1.5).contains(Point(q)) for o in OBST) or _r9.random() < .12: continue
        far_car(q, BN, PAINT[_r9.integers(len(PAINT))])
print("cars in the yard", YC)
# the big sheds and offices behind Ryde Street: today's dark window bands off, pale walls, pale green and cream roofs, as in frame 3186
def near_ryde(X): return (X[:, 0] > 90) & (X[:, 0] < 420) & (X[:, 2] > 60) & (X[:, 2] < 420)
for p in B1.prims:
    if not p.node.startswith(("bg_bld_block", "bg_roof_block_flat")): continue
    M9 = near_ryde(p.V.mean(1)) & p.keep
    if not M9.any(): continue
    lab = comps(p); i = p.src["attributes"]["COLOR_0"]; a = B1.j["accessors"][i]; v = B1.j["bufferViews"][a["bufferView"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0); C = B1.acc(i).copy(); it = p.src["attributes"]["TEXCOORD_0"]; at_ = B1.j["accessors"][it]; vt = B1.j["bufferViews"][at_["bufferView"]]; ot = vt.get("byteOffset", 0) + at_.get("byteOffset", 0); UVt = B1.acc(it).copy(); n9 = 0
    for c in np.unique(lab[M9]):
        g = lab == c; vi = np.unique(p.T[g]); h = (int(abs(p.V[g][0, 0, 0]) * 97 + abs(p.V[g][0, 0, 2]) * 31)) % 7; low = np.ptp(p.V[g][:, :, 1]) < 15
        if p.node.startswith("bg_roof"): C[vi, :3] = (tolin(np.array([(158, 184, 158), (206, 204, 178), (176, 196, 172), (214, 212, 196), (150, 176, 156), (196, 190, 166), (188, 200, 184)][h])) * 65535).astype(C.dtype)
        elif low:
            C[vi, :3] = (tolin(np.array([(226, 220, 200), (214, 216, 200), (232, 226, 210), (206, 210, 194), (222, 212, 186), (230, 228, 220), (212, 202, 178)][h])) * 65535).astype(C.dtype)
            if p.mat == "facade_block_v0": UVt[vi] = (.5, .06); n9 += 1
    B1.b[o:o + C.nbytes] = C.tobytes(); B1.b[ot:ot + UVt.nbytes] = UVt.tobytes(); print("pale", p.node, len(np.unique(lab[M9])), n9)
for p in B1.prims:
    if p.node.startswith("bg_roof_plant"): p.keep &= ~near_ryde(p.V.mean(1))
# trees between the road and the school, and the two tall dark cypresses beside it: (column, metres away, height, radius)
TOWN_TREES = [(337, 322, 8.4, 4.4), (172, 292, 5.6, 2.9), (205, 288, 6.2, 3.3), (236, 284, 5.0, 2.7), (318, 268, 6.4, 3.1), (346, 262, 6.8, 3.2), (372, 270, 6.0, 3.0), (398, 258, 6.2, 3.1), (424, 266, 6.6, 3.2), (452, 260, 6.0, 3.0), (478, 268, 6.6, 3.0), (505, 262, 5.4, 2.7), (535, 268, 5.8, 2.8), (566, 262, 5.0, 2.6), (598, 270, 5.2, 2.6), (678, 272, 17.4, 2.5), (755, 268, 16.8, 2.6), (690, 266, 5.0, 2.4)]
def town_trees():
    r = np.random.default_rng(5); T_, K_ = [], []
    for x, d, h, rr in TOWN_TREES: q = seen(x, d); T_.append((q[0], lie(q) - .2, q[1], h, rr, r.random() * .98)); K_.append(tolin(np.array((40, 52, 38) if h > 12 else [(58, 74, 44), (66, 84, 48), (52, 66, 42), (74, 80, 48)][len(T_) % 4])))
    return np.array(T_, "<f4"), np.array(K_, "<f4")
# more bush where the hill can be seen from the ground and the lifted trees stop
def more_bush(TB, TK):
    r = np.random.default_rng(77); g = np.arange(-1450, 1450, 12.5); X, Z = np.meshgrid(g, g); X = X.ravel() + r.uniform(-4.5, 4.5, X.size); Z = Z.ravel() + r.uniform(-4.5, 4.5, Z.size); d = np.hypot(X, Z); i = (d > 262) & (d < 1400) & wood(X, Z); X, Z, d = X[i], Z[i], d[i]
    _t = M2T(np.c_[X, Z]); px = np.clip(((_t[:, 0] / 3000 + .5) * H_).astype(int), 0, H_ - 1); pz = np.clip(((_t[:, 1] / 3000 + .5) * H_).astype(int), 0, H_ - 1); i = earth[pz, px] > .5; X, Z, d = X[i], Z[i], d[i]; Y = np.asarray(G0.height(X, -Z), float); i = np.isfinite(Y); X, Z, Y, d = X[i], Z[i], Y[i], d[i]
    see = np.zeros(len(X), bool)
    for ex, ey, ez in ((-60, 14, -60), (0, 9, 0), (-70, 9, 60), (40, 14, -80)):
        ok = np.ones(len(X), bool)
        for f in np.linspace(.12, .97, 40): h = np.asarray(G0.height(ex + (X - ex) * f, -(ez + (Z - ez) * f)), float); ok &= ~(h + 1 > ey + (Y + 11 - ey) * f)
        see |= ok
    X, Z, Y, d = X[see], Z[see], Y[see], d[see]; w = wood(TB[:, 0], TB[:, 2]); t = cKDTree(TB[w][:, [0, 2]]); q, _ = t.query(np.c_[X, Z]); i = q > 7.5; X, Z, Y, d = X[i], Z[i], Y[i], d[i]; n = len(X); h = r.uniform(8.5, 15, n); rad = np.minimum(r.uniform(4.6, 7.2, n) * np.where(d > 700, 1.15, 1), h * .5); pal = TK[w] if w.any() else TK
    return np.c_[X, Y - .3, Z, h, rad, r.random(n) * .98].astype("<f4"), (pal[r.integers(0, len(pal), n)] * r.uniform(.85, 1.15, (n, 1))).astype("<f4")
YARD9 = Polygon([seen(-30, 205), seen(285, 205), seen(262, 276), seen(-30, 280)])
# past 700 m the backdrop's trees were flat sheets with spikes standing over the skyline: they go, and trees stand where they lay; houses on the far slopes, as behind the stand in frame 4185
EYES9 = ((-60, 14, -60), (0, 9, 0), (-70, 9, 60), (40, 14, -80), (54, 24, 64), (-67, 24, -62))
def visible(X, Y, Z, HF, up=9.0):
    see = np.zeros(len(X), bool)
    for ex, ey, ez in EYES9:
        ok = np.ones(len(X), bool)
        for f in np.linspace(.1, .97, 45): h = HF(ex + (X - ex) * f, ez + (Z - ez) * f); ok &= ~(np.nan_to_num(h, nan=-99) > ey + (Y + up - ey) * f)
        see |= ok
    return see
P2 = turned("part2.glb", LIFT)
def suburb_trees(TB, TK, n=2400):
    C9, W9 = [], []
    for p in P2.prims:
        if p.node[-3:] in ("s08", "s09", "s10", "s11", "s12", "s13", "s14", "s15"): V = p.V; C9.append(V[:, :, [0, 2]]); W9.append(np.abs(x2(V[:, 1][:, [0, 2]] - V[:, 0][:, [0, 2]], V[:, 2][:, [0, 2]] - V[:, 0][:, [0, 2]])) / 2); P2.drop(p.node, "")
    C9, W9 = np.concatenate(C9), np.concatenate(W9); r = np.random.default_rng(41); i = r.choice(len(C9), 26000, p=W9 / W9.sum()); w = r.dirichlet((1, 1, 1), 26000); q = (C9[i] * w[..., None]).sum(1); Y = np.asarray(G0.height(q[:, 0], -q[:, 1]), float); ok = np.isfinite(Y) & (np.abs(q).max(1) < 1495); q, Y = q[ok], Y[ok]
    ok = visible(q[:, 0], Y, q[:, 1], lambda x, z: np.asarray(G0.height(x, -z), float)) & ~wood(q[:, 0], q[:, 1]); q, Y = q[ok], Y[ok]; _rf = np.concatenate([p.V[p.keep][:, :, [0, 2]] for p in B1.prims if p.node.startswith("bg_roof_")]); t = shapely.STRtree(shapely.polygons(_rf)); h_ = np.unique(t.query(shapely.points(q), predicate="intersects")[0]); ok = np.ones(len(q), bool); ok[h_] = False; q, Y = q[ok], Y[ok]
    tk, tz = cKDTree(q), np.ones(len(q), bool)
    for a in range(len(q)):
        if tz[a]:
            for b in tk.query_ball_point(q[a], 11.0):
                if b > a: tz[b] = False
    q, Y = q[tz], Y[tz]; q, Y = q[:n], Y[:n]; m = len(q); h = r.uniform(5, 11, m); rad = np.minimum(r.uniform(2.6, 5.0, m), h * .5); pal = TK[~wood(TB[:, 0], TB[:, 2])]; print("sheets of trees out, trees in their place", m)
    return np.c_[q[:, 0], Y - .3, q[:, 1], h, rad, r.random(m) * .98].astype("<f4"), (pal[r.integers(0, len(pal), m)] * r.uniform(.85, 1.15, (m, 1))).astype("<f4")
def far_houses(n=2300):
    from scipy.interpolate import LinearNDInterpolator
    F = next(p for p in B1.prims if p.node == "bg_far_terrain"); V = F.V.reshape(-1, 3); V = V[np.hypot(V[:, 0], V[:, 2]) < 7000]; V = np.unique(V.round(2), axis=0); L = LinearNDInterpolator(V[:, [0, 2]], V[:, 1]); HF = lambda x, z: np.where(np.abs(M2T(np.c_[x, z])).max(1) < 1480, np.asarray(G0.height(x, -z), float), L(x, z))
    r = np.random.default_rng(66); a9 = math.radians(-43.8); U = np.array([math.cos(a9), -math.sin(a9)]); W = np.array([-U[1], U[0]]); g1, g2 = np.meshgrid(np.arange(-5200, 5200, 21.0), np.arange(-5200, 5200, 44.0)); q = g1.ravel()[:, None] * U + g2.ravel()[:, None] * W + r.uniform(-7, 7, (g1.size, 2)); d = np.hypot(*q.T); b = np.degrees(np.arctan2(q[:, 0], -q[:, 1])) % 360
    ok = (np.abs(M2T(q)).max(1) > 1510) & ~shapely.contains_xy(HILL, q[:, 0], q[:, 1]) & (d < 5000) & (b > 150) & (b < 330); q, d = q[ok], d[ok]; Y = L(q[:, 0], q[:, 1]); s = np.hypot(L(q[:, 0] + 30, q[:, 1]) - Y, L(q[:, 0], q[:, 1] + 30) - Y) / 30; ok = np.isfinite(Y) & (Y > 8) & (Y < np.where((np.degrees(np.arctan2(q[:, 0], -q[:, 1])) % 360) < 196, 215, 175)) & (s < .34); q, d, Y = q[ok], d[ok], Y[ok]
    nz = gaussian_filter(r.normal(0, 1, (140, 140)), 2.2); nz /= nz.std(); w = nz[np.clip(((q[:, 0] + 5250) / 75).astype(int), 0, 139), np.clip(((q[:, 1] + 5250) / 75).astype(int), 0, 139)]; ok = r.random(len(q)) < np.clip(.62 + .3 * w, .08, .95) * np.where(_so := (np.degrees(np.arctan2(q[:, 0], -q[:, 1])) % 360 > 150) & (np.degrees(np.arctan2(q[:, 0], -q[:, 1])) % 360 < 196), np.clip(2.3 - Y / 140, .5, 1.7), np.clip(1.25 - Y / 175, .2, 1)); q, d, Y = q[ok], d[ok], Y[ok]; ok = visible(q[:, 0], Y, q[:, 1], HF, 5.0); q, d, Y = q[ok], d[ok], Y[ok]; print("far houses in sight", len(q)); i = r.permutation(len(q))[:n]
    global FARQ; FARQ = q[i]; O, K_ = [], []
    for (x, z), y in zip(q[i], Y[i]):
        w_, l_, h_ = r.uniform(4.6, 6.2), r.uniform(6.5, 9.5), r.uniform(3.4, 5.6); f = r.integers(2); u, v = (U, W) if f else (W, U); c = np.array([x, z]); A = lambda a, b_, h: v3(c + u * a * l_ + v * b_ * w_, y + h); wc, rc = PALE[r.integers(len(PALE))], RF[r.integers(len(RF))]
        e = [A(1, 1, h_), A(-1, 1, h_), A(-1, -1, h_), A(1, -1, h_)]; g = [A(1, 1, -2), A(-1, 1, -2), A(-1, -1, -2), A(1, -1, -2)]; r0, r1 = A(-.5, 0, h_ + 2.6), A(.5, 0, h_ + 2.6)
        wl = np.concatenate([quad(g[j], g[(j + 1) % 4], e[(j + 1) % 4], e[j]) for j in range(4)]); rf = np.concatenate([quad(e[0], e[1], r0, r1), quad(e[2], e[3], r1, r0), np.array([[e[1], e[2], r0], [e[3], e[0], r1]])]); wl = wl[((wl.mean(1)[:, [0, 2]] - c) @ c) < 0]; O += [wl, rf]; K_ += [np.repeat(wc[None], len(wl), 0), np.repeat(rc[None], len(rf), 0)]
    B1.add("bg_bld_tower_slabs", np.concatenate(O), node="bg_far_houses", col=np.repeat(np.concatenate(K_)[:, None], 3, 1)); print("far houses", len(i), "triangles", sum(map(len, O)))
exec(open(HERE + "/skyline1990.py").read())
far_houses()
slope_houses()
