# inside.py: run by polish.py. What stands inside the ground, against the aerial and the photos.
k.drop("ground", ""); k.drop("ryde_wall", ""); k.drop("poles", ""); k.drop("scoreboard_n", "")
CREAM = (206, 194, 164)
def recolour(name, gain):
    m = next(m for m in k.j["materials"] if m["name"] == name); im = k.j["images"][(lambda t: t.get("source", t.get("extensions", {}).get("EXT_texture_webp", {}).get("source")))(k.j["textures"][m["pbrMetallicRoughness"]["baseColorTexture"]["index"]])]
    a = np.asarray(Image.open(io.BytesIO(k.raw(im["bufferView"]))).convert("RGB")).astype(float); print(name, a.shape, "mean", a.mean((0, 1)).round(), "->", np.clip(a * gain, 0, 255).mean((0, 1)).round()); b = io.BytesIO(); Image.fromarray(np.clip(a * gain, 0, 255).astype("u1")).save(b, "PNG"); im.pop("bufferView"); im["mimeType"] = "image/png"; im["_blob"] = "re_" + name; k.blobs["re_" + name] = b.getvalue()
# the Lewis stand's roof: the same red, its ridge 4.4 m in from each end as in the aerial
recolour("roof_iron", np.array([1.62, 1.30, 1.24]))
k.bend("lewis_roof", "", lambda V: np.where(((V[:, 1] > 15.2) & (np.abs(V[:, 0] + 107.3) < 1.0))[:, None] & (np.arange(3) == 2), V + np.where(V[:, 2:3] < 10, -1.9, np.where(V[:, 2:3] > 30, 1.8, 0)) * (np.arange(3) == 2), V))
recolour("tread", np.array([1.0, .955, .87])); recolour("concrete", np.array([1.0, .955, .87]))
def own(name, new, gain, nodes):
    """the same picture at another tone for some nodes only"""
    J = k.j; i = next(i for i, m in enumerate(J["materials"]) if m["name"] == name); m = json.loads(json.dumps(J["materials"][i])); m["name"] = new; t = json.loads(json.dumps(J["textures"][m["pbrMetallicRoughness"]["baseColorTexture"]["index"]])); s = t.get("source", t.get("extensions", {}).get("EXT_texture_webp", {}).get("source")); im = J["images"][s]
    raw = k.blobs[im["_blob"]] if "_blob" in im else k.raw(im["bufferView"]); a = np.asarray(Image.open(io.BytesIO(raw)).convert("RGB")).astype(float) * gain; b = io.BytesIO(); Image.fromarray(np.clip(a, 0, 255).astype("u1")).save(b, "PNG"); k.blobs["own_" + new] = b.getvalue(); J["images"].append({"name": new, "mimeType": "image/png", "_blob": "own_" + new}); t.pop("extensions", 0); t["source"] = len(J["images"]) - 1; J["textures"].append(t); m["pbrMetallicRoughness"]["baseColorTexture"]["index"] = len(J["textures"]) - 1; J["materials"].append(m); n = 0
    for p in k.prims:
        if p.node in nodes and p.src.get("material") == i: p.src["material"] = len(J["materials"]) - 1; p.mat = new; n += 1
    print("own", new, "prims", n, a.mean((0, 1)).round())
own("tread", "tread_se", .50, ("se",)); own("concrete", "concrete_se", .54, ("se",)); own("render_cream", "render_se", np.array([.46, .49, .56]), ("se",)); own("bench", "bench_old", .43, ("se_bench", "letitia_bench", "lewis_bench"))      # weathered planks under the roofs, darker than their steps are light in both photos
recolour("roof_gor", np.array([1.21, .98, .99]))      # its red in the aerial; the 2023 photos show it thirty years duller
# the wall in Ryde Street follows the ground's own edge, 1.9 m above the yard
STB = unary_union([q.buffer(-.4) for q in STAND.values()])
def edge_wall(px, up_street, up_yard, dy, inner):
    """a wall along the ground's edge: at least up_street above the footpath outside and up_yard above the land inside"""
    X = drawn(px); w = along(X[:, [0, 2]], 5.0); top = []
    for i in range(len(w)):
        d = w[min(i + 1, len(w) - 1)] - w[max(i - 1, 0)]; n = np.array([d[1], -d[0]]) / np.linalg.norm(d); n = n if n @ (inner - w[i]) > 0 else -n; a, b = land_h(*np.array([w[i] + n * 1.6, w[i] - n * 1.6]).T); top.append((b - .3, max(b + up_street, a + up_yard)))
    for i in range(len(w) - 1):
        m = (w[i] + w[i + 1]) / 2
        if STB.contains(Point(m)): continue
        prism(w[i], w[i + 1], .22, top[i][0], top[i + 1][0], top[i][1], top[i + 1][1], "nh_hard", CREAM, "nh_ground")
    print("wall: foot", np.round([t[0] for t in top], 1).tolist(), "top", np.round([t[1] for t in top], 1).tolist())
_c0 = np.array(FENCE.centroid.coords[0]); edge_wall(R.RYDE_WALL, 3.0, 1.1, 0, _c0); edge_wall(R.BOWL_WALL[2:], 3.2, 1.1, 0, _c0)
# the two light poles in the yard: 8.3 m by their shadows, a cross-arm with three lamps toward the field
for u, v in R.YARDPOLES:
    q = drawn([(u, v)])[0]; h = 8.3; t = q + UP * h; f = np.array(FENCE.centroid.coords[0]) - q[[0, 2]]; f /= np.linalg.norm(f); s = np.array([-f[1], f[0]]); put("nh_plain", tube(q - UP * .3, t, .10, .06, 8), (150, 152, 150), node="nh_ground"); put("nh_plain", beam(t - v3(s, 0) * .62 - UP * .1, t + v3(s, 0) * .62 - UP * .1, .07, .07), (150, 152, 150), node="nh_ground")
    for a in (-.52, 0, .52): c = t + v3(s, 0) * a + v3(f, 0) * .16 + UP * .08; F = v3(f, -.45); F /= np.linalg.norm(F); S = v3(s, 0); put("nh_plain", box(c, S * .17, np.cross(F, S) * .13, F * .09), (196, 196, 188), node="nh_ground")
# the tall box above the shrubs: 8.8 m by its shadow on the yard
yb = float(land_h(*P2X([(2700, 3225)], 5.5)[0])); yt = yb + 8.8; c = P2X(R.SB_N, yt); print("box: yard", round(yb, 2), "top", round(yt, 2))
for a, b, n, L in ring_edges(Polygon(c)): lo_ = float(np.min(land_h([a[0], b[0]], [a[1], b[1]]))) - .4; sq("nh_board", a, b, lo_, yt, (208, 200, 178), "nh_ground")
C3 = [v3(p, yt) for p in c]; m = np.mean(C3, 0); O_ = [m + (p - m) * np.array([1.05, 1, 1.05]) for p in C3]; pane("nh_iron", [p + UP * .10 for p in O_], (208, 208, 198), v3(AX, 0), v3(AZ, 0), node="nh_ground"); put("nh_plain", quad(*O_), (170, 166, 152), node="nh_ground")
for i in range(4): put("nh_plain", quad(O_[i], O_[(i + 1) % 4], O_[(i + 1) % 4] + UP * .12, O_[i] + UP * .12), (214, 210, 196), node="nh_ground")
# the red board on posts beside the scoreboard (that one is built in stand1990.py): 4.3 to 8.3 m by the broadcast
f = drawn(R.SB_BOARD); a, b = f[0], f[1]; t = b - a; t[1] = 0; L = np.linalg.norm(t); t /= L; n = np.array([-t[2], 0, t[0]]); n = n if n @ (v3(np.array(FENCE.centroid.coords[0]), 0) - v3(a[[0, 2]], 0)) > 0 else -n; g0 = max(a[1], b[1])
for i in range(4): q = a + (b - a) * i / 3; q = np.array([q[0], float(ground_y(q[0], q[2])[0]), q[2]]); put("nh_plain", box((q[0], (q[1] - .3 + g0 + 8.2) / 2, q[2]), (.07, 0, 0), (0, (g0 + 8.2 - q[1] + .3) / 2, 0), (0, 0, .07)), (92, 82, 74), node="nh_ground")
p0, p1 = a - t * .3 + n * .12, b + t * .3 + n * .12; put("nh_plain", box(np.r_[(p0[0] + p1[0]) / 2, g0 + 6.25, (p0[2] + p1[2]) / 2], t * (L / 2 + .3), UP * 2.0, n * .05), (150, 34, 36), node="nh_ground"); print("board on posts", round(L, 1), "m wide at", a.round(1), b.round(1))
json.dump({a: [list(map(lambda v: v if isinstance(v, str) else float(v), q)) for q in b] for a, b in MARK.items()}, open(OUT + "marks.json", "w"))
print("inside", COUNT, sum(COUNT.values()))

