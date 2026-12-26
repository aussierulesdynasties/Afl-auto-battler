# Run inside polish.py (its Kit, helpers and heights): what stands on the ground. Clubrooms' roof and north end, name on the tower, light towers' heads,
# machine shed, shelter, trees.
exec(open(HERE + "/north_end.py", encoding="utf8").read())      # 1. the clubrooms
exec(open(HERE + "/south_end.py", encoding="utf8").read())      # 1b. their south end, the terraces, the pavilion, the garden and the shed

# ---------------------------------------------------------------- 2. the light towers (aus_air: each a round tapering pole, two bars across it, lamps in pairs above and below each bar)
print("old towers", k.drop("towers", ""))
def light(x, z, foot=0.0, aim=(0, 0)):
    d_ = np.array([aim[0] - x, 0, aim[1] - z], float); d_ /= np.linalg.norm(d_); s = np.array([-d_[2], 0, d_[0]]); y0 = foot; top = y0 + 34.2; n = "light_towers"
    k.add("concrete", tube((x, y0 - .5, z), (x, y0 + .18, z), .75, n=16), node=n); k.add("concrete", np.array([[(x + .75 * np.cos(a), y0 + .18, z + .75 * np.sin(a)), (x, y0 + .18, z), (x + .75 * np.cos(b_), y0 + .18, z + .75 * np.sin(b_))] for a, b_ in zip(np.linspace(0, 6.2832, 17)[:-1], np.linspace(0, 6.2832, 17)[1:])]), node=n)
    k.add("steel_galv", pipe([(x, y0 + .15, z), (x, y0 + 12, z), (x, y0 + 24, z), (x, top, z)], [.36, .29, .21, .13], n=14), node=n); k.add("steel_dark", box(np.array([x, y0 + 4.4, z]) + s * .42, s * .12, (0, .3, 0), d_ * .16), node=n)
    for h_, w_, m_ in ((top - .35, 5.4, 4), (top - 2.35, 4.4, 3)):
        c = np.array([x, h_, z]) + d_ * .16; k.add("steel_galv", tube(c - s * w_ / 2, c + s * w_ / 2, .07, n=8), node=n)
        for e in np.linspace(-w_ / 2 + .3, w_ / 2 - .3, m_ * 2 if m_ == 3 else 7):
            for up_ in (.42, -.42):
                g_ = c + s * e + d_ * .28 + [0, up_, 0]; f = d_ * .82 - np.array([0, .57, 0]); r_ = np.cross(s, f); k.add("steel_dark", box(g_, s * .23, r_ * .33, f * .07), node=n); q = g_ + f * .075; k.add("led", quad(q - s * .19 - r_ * .28, q + s * .19 - r_ * .28, q + s * .19 + r_ * .28, q - s * .19 + r_ * .28), node=n); k.add("steel_galv", beam(c + s * e, g_, .04), node=n)
light(34.4, -75.6, at([(34.4, -75.6)])[0]); light(71.8, 31.9, at([(71.8, 31.9)])[0]); light(-56.4, -62.4, at([(-56.4, -62.4)])[0]); light(-40.0, 74.6, at([(-40.0, 74.6)], False)[0])

# ---------------------------------------------------------------- 3. what stood in the wrong place, and the trees
print("shelter", len([0 for q in k.find("others", "roof_white") for _ in q.V])); sl = lambda V: np.where(((V[:, 0] > 84) & (V[:, 0] < 92) & (V[:, 2] > 48.5) & (V[:, 2] < 55.5))[:, None], V + [5.2, at([(93.2, 53.0)])[0] - at([(88, 52)])[0], 1.2], V)
for m in ("roof_white", "white_render"): k.bend("others", m, sl)
print("house on the lawn", l.drop("houses", "", lambda c: (c[:, 0] > 18) & (c[:, 0] < 44) & (c[:, 2] > 98) & (c[:, 2] < 122)))
t0 = np.fromfile(BASE + "/trees.bin", "<f4").reshape(-1, 6).copy(); t0[:, 1] += lift_(t0[:, 0], t0[:, 2]); q_ = (np.abs(t0[:, [0, 2]]) < 179).all(1); t0[q_, 1] = at(t0[q_][:, [0, 2]]) - .05; g_ = shapely.points(t0[:, 0], t0[:, 2])
REAL = [(-47, -185, 5), (-34, -174, 5), (-26, -166, 5), (-43, -164, 5), (-39, -154, 5), (-17.5, -157, 5), (-30, -148, 5), (-9, -151, 5), (-22, -139, 5), (-2.5, -140, 5), (7.5, -132.5, 5), (17.5, -125, 5), (26, -108, 9), (37, -102, 10), (47, -93, 9), (33, -88, 5), (39, -88, 6), (59, -82.5, 5), (67.5, -73, 4.5), (76, -64, 5.5), (85, -56, 5), (94, -48, 6),
        (102.5, -40, 5), (110, -31, 6), (121, -19, 7), (130, -11, 6), (147, 4, 6.5), (159, 17, 6.5), (173, 30, 6), (120, 8, 5.5), (78, 52, 6), (-7, 123, 12), (7, 128, 9), (-15, 117, 6), (-112, 30, 8), (-102, 38, 9), (-97, 47, 8), (-83, 57, 5), (138, 90, 9), (137, 142, 11)]      # off the 2025 aerial: x, z, crown's radius
corr = Polygon(E([(-80, -215), (-8, -140), (105, -28), (215, 82), (190, 105), (140, 60), (150, 175), (60, 178), (10, 142), (-62, 82), (-128, 26), (-128, -24), (-110, -84), (-118, -160), (-90, -215)])).union(LineString(E(p.BVW)).buffer(19)); gone = shapely.contains(corr, g_) | shapely.contains(done.buffer(1.0), g_)
r2 = np.random.default_rng(16); new = []
for x, z, r in REAL:
    x, z = x + .54, z + .8; new.append((x, at([(x, z)])[0] - .1, z, min(17.5, 5.5 + r * 1.35) * r2.uniform(.94, 1.06), r * .93, r2.random()))
np.concatenate([t0[~gone], np.array(new, "<f4")]).astype("<f4").tofile(OUT + "/trees.bin"); print("trees", len(t0), "out", int(gone.sum()), "in", len(new))
n_t = int((~gone).sum()) + len(new); r3 = np.random.default_rng(31); u = r3.random((n_t, 1)); c_t = (np.array([56, 64, 40.]) * (1 - u) + np.array([70, 66, 34.]) * u) * np.exp(r3.normal(0, .13, (n_t, 1))) / 255      # each gum its own olive (aerial and builder's photos: 40 to 110 over the crowns)
np.where(c_t <= .04045, c_t / 12.92, ((c_t + .055) / 1.055) ** 2.4).astype("<f4").tofile(OUT + "/trees_col.bin")
