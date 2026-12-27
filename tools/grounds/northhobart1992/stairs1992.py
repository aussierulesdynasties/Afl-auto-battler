# The stairs up the open north terrace (1992 aerial, unrolled along the fence): the step shadows break into half-height steps at six aisles about 20 m apart, 1.0 to 1.5 m wide, and at the
# terrace's end by the bowling greens. Each is a half step of the terrace's own concrete at the foot of every row. Needs polish.py's names, after the terrace's last bend.
AISLES = [((-78.17, 21.05), (-.998, .067)), ((-77.83, 1.73), (-.987, -.159)), ((-70.51, -16.80), (-.834, -.551)), ((-58.28, -31.64), (-.681, -.732)), ((-43.90, -45.08), (-.679, -.734)), ((-25.84, -60.11), (-.581, -.814))]      # where the fence is, and straight out from it
def terrace_stairs(wide=1.2):
    lv = {}
    for p in k.prims:
        if p.node == "north_terrace" and p.mat == "tread_nt":
            for t in p.V[p.keep]:
                if np.ptp(t[:, 1]) < .02 and Polygon(t[:, [0, 2]]).area > 1e-4: lv.setdefault(round(float(t[:, 1].mean()) / .34) * .34, []).append(Polygon(t[:, [0, 2]]))
    lv = {h: unary_union([q.buffer(.004) for q in v]) for h, v in sorted(lv.items())}; hs = sorted(lv); strips = [LineString([np.array(a) + np.array(n) * .3, np.array(a) + np.array(n) * 11]).buffer(wide / 2, cap_style=2) for a, n in AISLES]
    e = np.array([6.80, -76.2]); al = np.array([-.03, -1.0]); al /= np.linalg.norm(al); inw = np.array([-1.0, .03]); strips.append(Polygon([e - al * 6 + inw * -.5, e + al * 6 + inw * -.5, e + al * 6 + inw * .95, e - al * 6 + inw * .95]))
    V, UV, S, SU, made = [], [], [], [], []
    for a_, s in enumerate(strips):
        m = 0
        for n, h in enumerate(hs):
            up = lv[h]; under = lv[hs[n - 1]] if n else None; zone = up.buffer(.37, join_style=2).difference(up.buffer(.003)).intersection(s)
            zone = zone.intersection(under) if n else zone.difference(unary_union([lv[x] for x in hs]))
            for q in getattr(zone, "geoms", [zone]):
                if q.geom_type != "Polygon" or q.area < .12: continue
                q = shapely.geometry.polygon.orient(q.simplify(.01)); y0, y1 = (hs[n - 1] if n else -.05), h - .17; m += 1
                for t in shapely.delaunay_triangles(q).geoms:
                    if not q.buffer(.002).contains(t): continue
                    c = np.array(t.exterior.coords)[:3]; w = np.c_[c[:, 0], np.full(3, y1), c[:, 1]]; V.append(w); UV.append(np.c_[w[:, 0] / 4, w[:, 2]])
                c = np.array(q.exterior.coords)
                for a, b in zip(c[:-1], c[1:]):
                    l = np.hypot(*(b - a))
                    if l < .02 or up.distance(shapely.Point((a + b) / 2)) < .02: continue      # the side against the row behind
                    A_, B_, C_, D_ = (np.array([a[0], y0, a[1]]), np.array([b[0], y0, b[1]]), np.array([b[0], y1, b[1]]), np.array([a[0], y1, a[1]])); S += [[A_, C_, B_], [A_, D_, C_]]; u = l / 4; SU += [[(0, y0 / 4), (u, y1 / 4), (u, y0 / 4)], [(0, y0 / 4), (0, y1 / 4), (u, y1 / 4)]]
        made.append(m)
    V, S = np.array(V), np.array(S); up_ = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])[:, 1]; V[up_ < 0] = V[up_ < 0][:, ::-1]; UV = np.array(UV); UV[up_ < 0] = UV[up_ < 0][:, ::-1]
    k.add("tread_nt", V, UV, "north_terrace"); k.add("concrete", S, np.array(SU), "north_terrace"); print("terrace stairs: half steps each", made, "triangles", len(V) + len(S))
terrace_stairs()
