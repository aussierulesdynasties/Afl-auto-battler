# The town behind the Ryde Street stand as the 1990 broadcast shows it (frame 3186, eye 12.2 m, solved from the stand and the field's lines): houses close together with grey, red, green and
# cream roofs up to the frame's top edge, a big pale green hall at the left, few trees. Today's flat-roofed blocks, offices and roof-top plant in that view go; copies of the town's own houses
# stand in their place on free ground, along the same street grid. Needs polish.py's names; TB, TK are the trees.
EYE3 = np.array([-58.634, -58.321]); EH3 = 12.172; F3 = 893 / 2 / math.tan(math.radians(14.374 / 2)); DIR3 = math.atan2(6.814, 7.208); TILT3 = math.atan2(1.275, math.hypot(6.814, 7.208)); r90 = np.random.default_rng(3186)
def at3(u, r): a = DIR3 + math.atan((u - 595) / F3); return EYE3 + r * np.array([math.cos(a), math.sin(a)])
def y3(v, r): return EH3 - r * math.tan(TILT3 + math.atan((v - 446) / F3))
def u3(q): q = np.asarray(q, float) - EYE3; a = np.arctan2(q[..., 1], q[..., 0]) - DIR3; return 595 + F3 * np.tan((a + math.pi) % (2 * math.pi) - math.pi), np.hypot(q[..., 0], q[..., 1])
def dist3(u, v, h):          # where a roof edge h over the land shows at row v
    for r in np.arange(250, 1500, 4.0):
        if y3(v, r) - lie(at3(u, r)) < h: return r
    return 1500.0
IN3 = lambda q, m=70: (lambda u, r: (u > -m) & (u < 1190 + m) & (r > 285) & (r < 4500) & (np.abs(u) < 1e5))(*u3(q))
MODERN = ("bg_bld_block", "bg_roof_block", "bg_roof_plant", "bg_flash_block", "bg_bld_tower")
_pl = B1.drop("bg_roof_plant", "")
_ps = [p for p in B1.prims if p.node.startswith(MODERN) and p.keep.any()]; _V = np.concatenate([p.V[p.keep] for p in _ps]); _, _inv = np.unique((_V.reshape(-1, 3)[:, [0, 2]] * 20).round().astype(int), axis=0, return_inverse=True); _inv = _inv.reshape(-1, 3)
_l = connected_components(coo_matrix((np.ones(2 * len(_inv)), (np.r_[_inv[:, 0], _inv[:, 1]], np.r_[_inv[:, 1], _inv[:, 2]])), shape=(_inv.max() + 1,) * 2), directed=False)[1][_inv[:, 0]]; _n = np.bincount(_l); _tw = np.concatenate([np.full(int(p.keep.sum()), p.node.startswith("bg_bld_tower")) for p in _ps]); _go = (np.bincount(_l, IN3(_V[:, :, [0, 2]].mean(1), 0) | (_tw & IN3(_V[:, :, [0, 2]].mean(1), 480))) > 0)[_l]; o_ = 0      # the towers just past the frame go with their neighbours: parts of them would hang in the air
for p in _ps: n_ = int(p.keep.sum()); i_ = np.flatnonzero(p.keep); p.keep[i_[_go[o_:o_ + n_]]] = False; o_ += n_
print("today's blocks out of frame 3186's view", int(_go.sum()), "triangles, roof plant", _pl)
# the town's own houses, taken as patterns: walls and roof together
_ps = [p for p in B1.prims if p.node.startswith(("bg_bld_house", "bg_roof_house")) and p.keep.any()]; _V = np.concatenate([p.V[p.keep] for p in _ps]); _w = np.concatenate([np.full(int(p.keep.sum()), i) for i, p in enumerate(_ps)]); _t = np.concatenate([np.flatnonzero(p.keep) for p in _ps])
_, _inv = np.unique((_V.reshape(-1, 3)[:, [0, 2]] * 20).round().astype(int), axis=0, return_inverse=True); _inv = _inv.reshape(-1, 3); _l = connected_components(coo_matrix((np.ones(2 * len(_inv)), (np.r_[_inv[:, 0], _inv[:, 1]], np.r_[_inv[:, 1], _inv[:, 2]])), shape=(_inv.max() + 1,) * 2), directed=False)[1][_inv[:, 0]]
_col = [B1.acc(p.src["attributes"]["COLOR_0"]).astype(float) for p in _ps]; _col = [c[:, :3] / (65535. if c.max() > 255 else 255. if c.max() > 1 else 1.) for c in _col]; _uv = [B1.acc(p.src["attributes"]["TEXCOORD_0"]).astype(float) for p in _ps]; _od = np.argsort(_l, kind="stable"); DON = []; _isr = np.array([p.node.startswith("bg_roof") for p in _ps])
_gs = np.split(_od, np.flatnonzero(np.diff(_l[_od])) + 1); _bx = np.array([np.r_[_V[g][:, :, [0, 2]].reshape(-1, 2).min(0), _V[g][:, :, [0, 2]].reshape(-1, 2).max(0)] for g in _gs]); _mc = (_bx[:, :2] + _bx[:, 2:]) / 2; _rk = np.array([_isr[_w[g]].any() for g in _gs]); _wi = np.flatnonzero(~_rk); _dd, _nn = cKDTree(_mc[_wi]).query(_mc)
for ri in np.flatnonzero(_rk):          # a roof and the walls right under it
    if _dd[ri] > .45: continue
    wi = _wi[_nn[ri]]; g = np.r_[_gs[ri], _gs[wi]]; P = _V[g].reshape(-1, 3); m = _mc[ri]
    if not (10 <= len(g) <= 40) or np.hypot(*m) > 1100 or np.abs((_bx[ri, 2:] - _bx[ri, :2]) - (_bx[wi, 2:] - _bx[wi, :2])).max() > 2.2: continue
    (cx, cz), (bw, bd), an = cv2.minAreaRect(P[:, [0, 2]].astype("f4"))
    if not (6.5 < min(bw, bd) < 14 and 8 < max(bw, bd) < 20): continue
    g0 = lie(np.array([cx, cz])); top = P[:, 1].max() - g0; th = math.radians(an) if bw >= bd else math.radians(an + 90)
    if not 3.0 < top < 11: continue
    DON.append((g, np.array([cx, g0, cz]), th, max(bw, bd), min(bw, bd)))
print("house patterns", len(DON))
# free ground: a map of a metre a cell of what stands and of the streets
S3 = np.array([-120., -120.]); N3 = 2100; busy = np.zeros((N3, N3), "u1")
def ink(P, grow=0):
    for t in P: cv2.fillPoly(busy, [np.round((t - S3) * 1).astype("i4")], 1)
for p in B1.prims:
    if p.node.startswith(("bg_bld", "bg_roof", "bg_road")) and p.keep.any(): q = p.V[p.keep][:, :, [0, 2]]; ink(q[(q.min((1)) > S3).all(1) & (q.max(1) < S3 + N3).all(1)])
for (n_, m_, h_), L_ in B1.new.items():
    if n_.startswith(("bg_road", "bg_far_house")): [ink(V_[:, :, [0, 2]][(np.abs(V_[:, :, [0, 2]]) < 1950).all((1, 2))]) for V_, *_ in L_]
busy = cv2.dilate(busy, np.ones((3, 3), "u1")); [cv2.fillPoly(busy, [np.round((np.array(g.exterior.coords) - S3)).astype("i4")], 1) for o in OBST + [REGION.buffer(3)] for g in shapely.get_parts(o) if g.geom_type == "Polygon"]
def free(c, th, L, W, pad=1.2, mark=True):
    a, b = np.array([math.cos(th), math.sin(th)]), np.array([-math.sin(th), math.cos(th)]); q = np.array([c + a * s * (L / 2 + pad) + b * t * (W / 2 + pad) for s, t in ((1, 1), (-1, 1), (-1, -1), (1, -1))]) - S3
    if q.min() < 2 or q.max() > N3 - 3: return False
    x0, y0 = np.floor(q.min(0)).astype(int); x1, y1 = np.ceil(q.max(0)).astype(int) + 1; m = np.zeros((y1 - y0, x1 - x0), "u1"); cv2.fillPoly(m, [np.round(q - (x0, y0)).astype("i4")], 1)
    if (busy[y0:y1, x0:x1] & m).any(): return False
    if mark: busy[y0:y1, x0:x1] |= m
    return True
# what the frame shows one by one: (left, right, ridge row, eave row, height of the eave over the land, roof, walls, ridge runs across the view?, metres deep)
# the street grid of this quarter, from the streets' own edges
_rd = [p.V[p.keep][:, :, [0, 2]] for p in B1.prims if p.node == "bg_roads" and p.keep.any()]; _rd = np.concatenate(_rd); _rc = _rd.mean(1); _rd = _rd[(np.hypot(_rc[:, 0], _rc[:, 1]) < 600) & (_rc[:, 0] > 60) & (_rc[:, 1] > 0)]; _e = np.concatenate([_rd[:, 1] - _rd[:, 0], _rd[:, 2] - _rd[:, 1]]); _L = np.linalg.norm(_e, axis=1); _an = np.degrees(np.arctan2(_e[:, 1], _e[:, 0])) % 90; _hh = np.histogram(_an, 90, (0, 90), weights=_L * (_L > 9))[0]; _hh = np.convolve(np.r_[_hh[-2:], _hh, _hh[:2]], np.ones(5), "valid"); G3 = math.radians(float(np.argmax(_hh)) + .5); U3 = np.array([math.cos(G3), math.sin(G3)]); W3 = np.array([-U3[1], U3[0]]); print("street grid behind Ryde Street", round(math.degrees(G3), 1))
SHOWN = [(-40, 300, 63, 119, 10.0, (150, 164, 146), (186, 192, 166), 0, 34), (297, 386, 104, 112, 7.0, (170, 168, 140), (176, 174, 146), 1, 12), (87, 224, 163, 205, 3.6, (66, 132, 96), (178, 176, 162), 1, 11), (236, 322, 148, 178, 3.8, (160, 174, 178), (186, 188, 184), 0, 12), (352, 442, 146, 186, 3.8, (150, 158, 134), (182, 178, 156), 1, 10), (-10, 36, 138, 180, 4.0, (84, 90, 94), (180, 178, 168), 0, 12),
    (522, 640, 40, 52, 8.5, (150, 164, 152), (172, 184, 172), 1, 14), (610, 752, 66, 94, 5.0, (152, 172, 160), (178, 180, 166), 1, 13), (772, 862, 70, 94, 4.4, (184, 180, 174), (182, 178, 166), 1, 11), (872, 1000, 8, 66, 5.0, (150, 172, 158), (184, 182, 170), 0, 16), (850, 985, 72, 98, 4.0, (74, 98, 78), (170, 164, 146), 1, 12), (1040, 1150, 72, 104, 4.2, (140, 112, 78), (176, 166, 140), 1, 12), (716, 812, -6, 8, 9.5, (166, 166, 160), (190, 188, 180), 1, 13),
    (415, 520, 70, 92, 4.4, (166, 168, 150), (180, 176, 156), 1, 12), (560, 720, 16, 40, 4.6, (150, 74, 58), (178, 168, 146), 1, 12), (430, 545, 18, 44, 4.6, (146, 66, 54), (178, 166, 146), 1, 12), (1010, 1110, 30, 60, 4.6, (142, 62, 52), (180, 172, 150), 1, 12), (1128, 1195, 0, 30, 5.0, (128, 162, 152), (176, 180, 170), 1, 12)]
def shown():
    for ul, ur, vr, ve, h, rc, wc, across, dp in SHOWN:
        um = (ul + ur) / 2; r = dist3(um, ve, h)
        if r > 1000: continue
        c0 = at3(um, r); vd = (c0 - EYE3) / np.linalg.norm(c0 - EYE3); ax = max((U3, W3, -U3, -W3), key=lambda a: a @ vd); sd = np.array([-ax[1], ax[0]]); w = (ur - ul) / F3 * r; w = max((w - dp * abs(sd @ vd)) / max(abs(ax @ vd), .5), w * .6); g = lie(c0); e = y3(ve, r); t = max(e + 1.2, min(y3(vr, r + dp / 2), e + max(1.6, .5 * min(w, dp) * math.tan(math.radians(34)))))
        c = c0 + ax * dp / 2; bl = [c0 - sd * w / 2, c0 + sd * w / 2, c0 + sd * w / 2 + ax * dp, c0 - sd * w / 2 + ax * dp]; th = math.atan2(sd[1], sd[0]); free(c, th, w, dp, .5)
        for i, n9 in enumerate((-ax, sd, ax, -sd)):
            L9 = np.linalg.norm(bl[(i + 1) % 4] - bl[i]); fl = max(1, int((e - g) / 3.4)); k_ = max(1, int(L9 / 3.6)); ops = [((j + .5) * L9 / k_ - .75, (j + .5) * L9 / k_ + .75, e - .9 - 3.3 * f - 1.5, e - .9 - 3.3 * f, "win") for f in range(fl) for j in range(k_)] if i in (0, 1, 3) and r < 1300 and not (dp > 30 and i) else []
            wall(bl[i], bl[(i + 1) % 4], n9, g - 1.5, e, "nh_plain", wc, ops, (196, 196, 188))
        o = .45; a_, s_ = (ax, sd); E_ = [v3(p, e + .02) for p in (bl[0] - sd * o - ax * o, bl[1] + sd * o - ax * o, bl[2] + sd * o + ax * o, bl[3] - sd * o + ax * o)]
        if across: R_ = [v3(c - sd * max(w / 2 - dp * .45, w * .12), t), v3(c + sd * max(w / 2 - dp * .45, w * .12), t)]; F_ = [([E_[0], E_[1], R_[1], R_[0]], sd), ([E_[2], E_[3], R_[0], R_[1]], sd), ([E_[1], E_[2], R_[1]], ax), ([E_[3], E_[0], R_[0]], ax)]
        else: k_ = min(w * .42, dp * .4); R_ = [v3(c - ax * (dp / 2 - k_), t), v3(c + ax * (dp / 2 - k_), t)]; F_ = [([E_[1], E_[2], R_[1], R_[0]], ax), ([E_[3], E_[0], R_[0], R_[1]], ax), ([E_[0], E_[1], R_[0]], sd), ([E_[2], E_[3], R_[1]], sd)]
        for f, d_ in F_: pane("nh_iron", f, rc, v3(d_, 0), UP * 1.0)
        print("  shown", (ul, ur), "at", round(r), "m, wide", round(w, 1), "eave", round(e - g, 1), "ridge", round(t - g, 1))
shown()
g1, g2 = np.meshgrid(np.arange(0, 2050, 15.5), np.arange(-1100, 1100, 19.0)); q3 = EYE3 + g1.ravel()[:, None] * U3 + g2.ravel()[:, None] * W3; q3 = np.r_[q3, EYE3 + g2.ravel()[:, None] * U3 + g1.ravel()[:, None] * W3]; q3 = q3 + r90.uniform(-3, 3, q3.shape); _u, _r = u3(q3); q3 = q3[(_u > -110) & (_u < 1300) & (_r > 250) & (_r < 1950)]; q3 = q3[np.argsort(np.linalg.norm(q3 - EYE3, axis=1))]; NEWH = {}; nh = 0
for q in q3:
    g, c0, th, L_, W_ = DON[r90.integers(len(DON))]; tt = G3 + r90.integers(4) * math.pi / 2
    if not free(q, tt, L_, W_): continue
    da = tt - th; ca, sa_ = math.cos(da), math.sin(da); V = _V[g] - c0; V = np.stack([V[..., 0] * ca - V[..., 2] * sa_, V[..., 1], V[..., 0] * sa_ + V[..., 2] * ca], -1) + np.array([q[0], lie(q), q[1]]); nh += 1; rc = RF[r90.integers(len(RF))]; wc = PALE[r90.integers(len(PALE))]
    for i in np.unique(_w[g]):
        s = _w[g] == i; ti = _ps[i].T[_t[g][s]]; C = np.zeros(ti.shape + (3,)) + (rc if _isr[i] else wc)
        NEWH.setdefault((_ps[i].node, _ps[i].mat), []).append((V[s], _uv[i][ti], C))
for (n_, m_), L_ in NEWH.items(): B1.add(m_, np.concatenate([x[0] for x in L_]), np.concatenate([x[1] for x in L_]), node="bg_view_" + ("roof_house" if "roof" in n_ else "bld_house"), col=np.concatenate([x[2] for x in L_]).clip(0, 255))
print("houses set into the view", nh, "triangles", sum(len(x[0]) for L_ in NEWH.values() for x in L_))
def far_trees3(n=620):          # dark crowns between the far houses, as at the frame's top edge
    from scipy.interpolate import LinearNDInterpolator
    F = next(p for p in B1.prims if p.node == "bg_far_terrain"); V = F.V.reshape(-1, 3); V = V[np.hypot(V[:, 0], V[:, 2]) < 6000]; V = np.unique(V.round(2), axis=0); L = LinearNDInterpolator(V[:, [0, 2]], V[:, 1]); q = np.array([at3(u, r) for u, r in zip(r90.uniform(-80, 1270, n), 900 + 2300 * r90.random(n) ** .8)]); Y = np.where(np.abs(M2T(q)).max(1) < 1480, np.asarray(G0.height(q[:, 0], -q[:, 1]), float), L(q[:, 0], q[:, 1])); q8 = np.round(q - S3).astype(int); b = (q8 < N3).all(1) & (busy[np.clip(q8[:, 1], 0, N3 - 1), np.clip(q8[:, 0], 0, N3 - 1)] > 0); i = np.isfinite(Y) & (Y > -62) & ~b; q, Y = q[i], Y[i]; m = len(q); h = r90.uniform(6, 11, m); return np.c_[q[:, 0], Y - .4, q[:, 1], h, h * r90.uniform(.42, .5, m), r90.random(m) * .98].astype("<f4"), (tolin(np.array((52, 62, 46))) * r90.uniform(.7, 1.2, (m, 1))).astype("<f4")
def trees3(T_):      # the frame shows next to no trees over the houses: a few low ones stay
    u, r = u3(T_[:, [0, 2]]); i = (u > -120) & (u < 1310) & (r > 212) & (r < 1250); keep = ~i | (r90.random(len(T_)) < .22); T_ = T_.copy(); T_[i, 3] = np.minimum(T_[i, 3], 5.2); T_[i, 4] = np.minimum(T_[i, 4], 2.5)
    q = np.round(T_[:, [0, 2]] - S3).astype(int); s = (q >= 0).all(1) & (q < N3).all(1) & i; b = np.zeros(len(T_), bool); b[s] = busy[q[s, 1], q[s, 0]] > 0; keep &= ~b; print("trees out of the view", int((~keep).sum())); return T_, keep
def far_view(n=900):          # past the edge of the near land: the same small houses as the other far suburbs, on the far land down to the water
    from scipy.interpolate import LinearNDInterpolator
    F = next(p for p in B1.prims if p.node == "bg_far_terrain"); V = F.V.reshape(-1, 3); V = V[np.hypot(V[:, 0], V[:, 2]) < 6000]; V = np.unique(V.round(2), axis=0); L = LinearNDInterpolator(V[:, [0, 2]], V[:, 1]); g1, g2 = np.meshgrid(np.arange(1000, 4300, 21.0), np.arange(-1700, 1700, 34.0)); q = EYE3 + g1.ravel()[:, None] * U3 + g2.ravel()[:, None] * W3 + r90.uniform(-16, 16, (g1.size, 2)); u, r = u3(q); ok = (u > -90) & (u < 1280) & (r < 4200) & (np.abs(M2T(q)).max(1) > 1490); q = q[ok]; Y = L(q[:, 0], q[:, 1]); ok = np.isfinite(Y) & (Y > -62) & (r90.random(len(q)) < .8); q, Y = q[ok], Y[ok]; i = np.argsort(np.linalg.norm(q - EYE3, axis=1))[:n]; O, K_ = [], []
    for (x, z), y in zip(q[i], Y[i]):
        w_, l_, h_ = r90.uniform(4.6, 6.2), r90.uniform(6.5, 9.5), r90.uniform(3.6, 6.4); f = r90.integers(2); u, v = (U3, W3) if f else (W3, U3); c = np.array([x, z]); A = lambda a, b_, h: v3(c + u * a * l_ + v * b_ * w_, y + h); wc, rc = PALE[r90.integers(len(PALE))], RF[r90.integers(len(RF))]
        e = [A(1, 1, h_), A(-1, 1, h_), A(-1, -1, h_), A(1, -1, h_)]; g = [A(1, 1, -2), A(-1, 1, -2), A(-1, -1, -2), A(1, -1, -2)]; r0, r1 = A(-.5, 0, h_ + 2.8), A(.5, 0, h_ + 2.8)
        wl = np.concatenate([quad(g[j], g[(j + 1) % 4], e[(j + 1) % 4], e[j]) for j in range(4)]); rf = np.concatenate([quad(e[0], e[1], r0, r1), quad(e[2], e[3], r1, r0), np.array([[e[1], e[2], r0], [e[3], e[0], r1]])]); O += [wl, rf]; K_ += [np.repeat(wc[None], len(wl), 0), np.repeat(rc[None], len(rf), 0)]
    B1.add("bg_bld_tower_slabs", np.concatenate(O), node="bg_far_houses", col=np.repeat(np.concatenate(K_)[:, None], 3, 1)); print("far houses in frame 3186's view", len(i))
far_view()
