# roads.py: run by polish.py after the land is cut. Half the streets round the ground had no surface of their own, only a blurred dark stripe in the land's picture, broken at every
# junction: they get the same asphalt as their neighbours, laid on the land's own triangles, out to 460 m from the middle.
import cv2
_g = np.asarray(Image.open(io.BytesIO(open(Q + "north_hobart/road_paint.png", "rb").read()))).astype(int) if os.path.exists(Q + "north_hobart/road_paint.png") else None
if _g is None: raise SystemExit("run road_paint first")
_h = _g.shape[0]; _s = 3000 / 4096; mask = (_g.mean(2) < 92) & (_g.max(2) - _g.min(2) < 14); mask = cv2.morphologyEx(mask.astype("u1"), cv2.MORPH_CLOSE, np.ones((5, 5), "u1")); mask = cv2.morphologyEx(mask, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7)))
_cn, _hi = cv2.findContours(cv2.resize(mask * 255, None, fx=4, fy=4, interpolation=cv2.INTER_CUBIC) // 128 * 255, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE); _P = []
for i, c in enumerate(_cn):
    if _hi[0][i][3] >= 0 or len(c) < 12: continue
    hol = []; j = _hi[0][i][2]
    while j >= 0:
        if len(_cn[j]) > 40: hol.append(_cn[j][:, 0])
        j = _hi[0][j][0]
    q = Polygon(c[:, 0], hol).buffer(0); _P += [x for x in shapely.get_parts(q) if x.geom_type == "Polygon"]
def _w(A): A = np.asarray(A, float); return T2M(((A + .5) / 4 - .5 + .5 - _h / 2) * _s)
PAINTED = unary_union([shapely.transform(x, _w) for x in _P]); near_c = Polygon([(460 * math.sin(a), 460 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 73)[:-1]])
_rd = [p for p in B1.prims if p.node == "bg_roads"]; _rt = np.concatenate([p.V[p.keep][:, :, [0, 2]] for p in _rd]); _rt = _rt[(np.abs(_rt).max((1, 2)) < 560)]; _tp = shapely.polygons(_rt); MESHED = unary_union(_tp[shapely.area(_tp) > 1e-3])
_bt = [p.V[p.keep][:, :, [0, 2]] for p in B1.prims if p.node.startswith("bg_roof_")]; _bt = np.concatenate(_bt); _bt = _bt[np.abs(_bt).max((1, 2)) < 520]; _tb = shapely.polygons(_bt); BUILT = unary_union(_tb[shapely.area(_tb) > 1e-3])
GAPS = PAINTED.simplify(.5).buffer(-2.5).buffer(3.6).buffer(-1.1).intersection(near_c).difference(MESHED.buffer(-.05)).difference(REGION.buffer(-.05)).difference(BUILT.buffer(.6)); GAPS = unary_union([g.simplify(.3) for g in shapely.get_parts(GAPS) if g.geom_type == "Polygon" and g.buffer(-1.5).area > 20]); shapely.prepare(GAPS)
print("streets with no surface", round(GAPS.area), "m2 in", len(shapely.get_parts(GAPS)), "pieces")
LT3 = np.concatenate([p.V[p.keep] for p in B1.prims if p.node == "bg_near_ground"] + [V_ for (n_, m_, h_), L_ in B1.new.items() if n_ == "bg_near_ground_cut" for V_, *_ in L_]); LT3 = LT3[(np.abs(LT3[:, :, [0, 2]]).min((1, 2)) < 520) & (np.abs(LT3[:, :, [0, 2]]).max(2).min(1) < 520)]; _t = shapely.polygons(LT3[:, :, [0, 2]]); _ok = shapely.area(_t) > 1e-3; LT3, _t = LT3[_ok], _t[_ok]
_i = np.flatnonzero(shapely.intersects(GAPS, _t)); O = []
for i in _i:
    d = _t[i].intersection(GAPS); S = shapely.get_parts(shapely.constrained_delaunay_triangles(shapely.geometrycollections([x for x in shapely.get_parts(d) if x.geom_type == "Polygon"]) if d.geom_type != "Polygon" else d)); S = S[shapely.area(S) > .02]
    if not len(S): continue
    c = shapely.get_coordinates(shapely.get_exterior_ring(S)).reshape(-1, 4, 2)[:, :3]; a, b, e = LT3[i][:, [0, 2]]; D = x2(b - a, e - a); u, v = x2(c - a, e - a) / D, x2(b - a, c - a) / D; V = np.stack([1 - u - v, u, v], -1) @ LT3[i]; f = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])[:, 1] < 0; V[f] = V[f][:, ::-1]; O.append(V)
O = np.concatenate(O); O[..., 1] += .10; XZ_ = O[..., [0, 2]]; _gp = shapely.get_parts(GAPS); _w9 = shapely.STRtree(_gp).nearest(shapely.points(XZ_.mean(1))); UV9 = np.zeros(XZ_.shape)
for i, g in enumerate(_gp):          # the sheet runs along each street: 8 m across, 40 m along
    e = np.array(g.minimum_rotated_rectangle.exterior.coords); a, b = e[1] - e[0], e[2] - e[1]; u = a if np.linalg.norm(a) > np.linalg.norm(b) else b; u = u / np.linalg.norm(u); v = np.array([-u[1], u[0]]); j = _w9 == i; UV9[j] = np.stack([(XZ_[j] - e[0]) @ v / 8, (XZ_[j] - e[0]) @ u / 40], -1)
B1.add("road_asphalt", O, UV9, "bg_roads_fill", np.full((len(O), 3, 3), 246.0)); print("asphalt laid", len(O), "triangles")
