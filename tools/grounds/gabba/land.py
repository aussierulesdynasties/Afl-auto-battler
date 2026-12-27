"""Vulture and Stanley Streets beside the Gabba: road, kerbs, footpaths, the lines painted on them (26 Dec 2026).

    python tools/grounds/gabba/land.py BASE_DIR OUT_DIR        # OUT_DIR/gabba_land.glb

The kerbs were followed by eye along Queensland's straight-down photo; road_marks.json holds every lane line, stop line and
crossing in it as a rectangle (middle x, z, half length, half width, angle), measured. levels.py says how high the ground
stands; a bank runs down from the far edges to the map around.
"""
import io, json, os, sys
import numpy as np, shapely
from shapely.geometry import Point, Polygon, LineString, box as sbox
from shapely.ops import unary_union
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, "..")]
from glbkit import Kit
from polish import P, N
from levels import G, ROAD, KN, KS, ground
from near_trees import plant

KN2 = [(-150, -138.5), (-128, -137), (-112, -135), (-90, -131.6), (-70, -126), (-50, -125), (-38, -123.4), (-34.6, -127), (-33.5, -145)]; KN3 = [(-26.8, -145), (-28.2, -127), (-28.6, -122.4), (-20, -120.5), (0, -117.), (16, -114.2), (32, -111.7), (45, -109.8), (60, -107.2), (76, -103.6), (92, -101.6), (110, -99), (124, -96), (137, -94), (155, -91.2), (178, -87.6), (200, -83.)]
KS2 = [(-196.4, 154), (-196.3, 112), (-195.2, 102), (-191.5, 95), (-185, 90.8), (-177, 89.4), (-165, 91.4), (-150, 94.6), (-120, 96.6), (-104, 101.6), (-92, 104.), (-86.4, 106.4), (-84, 109.4), (-82.6, 114), (-62, 150)]; KS3 = [(-46, 150), (-61.6, 116.4), (-61.8, 112.4), (-59.6, 110.2), (-52, 109.8), (-38, 113.), (-20, 116.4), (0, 119.6), (24, 124), (40, 127), (60, 130), (72, 131.6), (88, 135), (104, 137), (137, 142), (152, 144.4)]
KM = [(-221.8, 5), (-221.6, 44), (-223.6, 58), (-226, 62), (-240, 58), (-262, 52.4)]; KM2 = [(-262, 69.4), (-242, 73.4), (-235, 77), (-227, 90), (-222.4, 104), (-221.4, 154)]      # Main Street's west side
T = {}; ROADS = []


def bits(q):
    for g in getattr(q, "geoms", [q]):
        if g.geom_type == "Polygon" and g.area > 1e-4:
            for t in shapely.constrained_delaunay_triangles(g).geoms:
                c = np.array(t.exterior.coords)[:3]
                yield c[::-1] if (c[1, 0] - c[0, 0]) * (c[2, 1] - c[0, 1]) - (c[1, 1] - c[0, 1]) * (c[2, 0] - c[0, 0]) > 0 else c


def tri(mat, poly, dh=0., cell=6.):
    """A flat piece laid on the ground (dh over it), cut into squares so it follows the slope."""
    if poly.is_empty: return
    x0, z0, x1, z1 = poly.bounds
    for a in np.arange(np.floor(x0 / cell) * cell, x1, cell):
        for b in np.arange(np.floor(z0 / cell) * cell, z1, cell):
            for c in bits(poly.intersection(sbox(a, b, a + cell, b + cell))):
                V = np.stack([c[:, 0], ground(c[:, 0], c[:, 1]) + dh, c[:, 1]], -1); T.setdefault(mat, []).append((V, c / 4))
                if mat == "land_road": ROADS.append((Polygon(c), V))


def drape(mat, poly, up=.03, uv=lambda c: c / 4):
    """Paint on the road: cut by the road's own triangles, so it lies on them everywhere."""
    global TREE
    if "TREE" not in globals(): TREE = shapely.STRtree([q for q, _ in ROADS])
    for i in TREE.query(poly):
        q, V = ROADS[i]; k = np.linalg.solve(np.c_[V[:, [0, 2]], np.ones(3)], V[:, 1]) if q.area > 1e-3 else np.array([0, 0, V[:, 1].mean()])
        for c in bits(q.intersection(poly)): T.setdefault(mat, []).append((np.stack([c[:, 0], np.c_[c, np.ones(3)] @ k + up, c[:, 1]], -1), uv(c)))


def sides(poly, low=.5):
    """The kerb's face: the piece's own edges carried down."""
    for g in getattr(poly, "geoms", [poly]):
        if g.geom_type != "Polygon": continue
        for ring in [g.exterior, *g.interiors]:
            c = np.array(ring.segmentize(6.).coords); y = ground(c[:, 0], c[:, 1])
            for a, b, ya, yb in zip(c[:-1], c[1:], y[:-1], y[1:]):
                L = np.hypot(*(b - a)); q = np.array([[a[0], ya, a[1]], [b[0], yb, b[1]], [b[0], yb - low, b[1]], [a[0], ya - low, a[1]]]); u = np.array([[0, 0], [L, 0], [L, .5], [0, .5]]) / 4
                T.setdefault("land_kerb", []).extend([(q[[0, 1, 2]], u[[0, 1, 2]]), (q[[0, 2, 3]], u[[0, 2, 3]])])


def strip(L, w, road): return LineString(L).buffer(w, cap_style="flat").difference(road)


def lines():
    """The lines of the two ends the measured list does not reach: Main Street's crossing and the streets' last stretches, read off the same photo."""
    o = []; one = lambda a, b, w=.07: o.append((np.array(a, float), np.array(b, float), w))
    def dash(a, b, on=3., off=9., w=.07, t=0.):
        a, b = np.array(a, float), np.array(b, float); L = np.hypot(*(b - a)); v = (b - a) / L
        while t < L: one(a + v * t, a + v * min(t + on, L), w); t += on + off
    for d in (3.5, 7., 10.4): dash((139, -79.8 - d), (196, -69.8 - d))
    one((195.6, -69.8), (193.8, -80.6), .15)
    for d in (3.2, 6.4, 9.6): dash((138, 129.2 + d), (152, 131.4 + d))
    # Stanley Street up to Main Street: the stop line, the lanes standing at it, the far lanes
    one((-191.7, 68.4), (-192., 84.2), .15); one((-191.7, 68.4), (-150, 78.), .07)
    for k in range(1, 5): z = 68.4 + k * 3.25; one((-191.8, z), (-172, z + 3.6)); dash((-168, z + 4.3), (-150, z + 8.))
    for z in (61.6, 65.): dash((-190, z), (-150, z + 8.6))
    for a, b in (((-194.2, 60), (-194.8, 85)), ((-197.2, 60), (-197.8, 85)), ((-222, 49), (-198, 52.4)), ((-222, 52), (-198, 55.4)), ((-221, 87), (-197.4, 88.4)), ((-221, 84), (-197.4, 85.4)), ((-224.6, 62), (-224.2, 78)), ((-221.4, 62), (-221., 78))): dash(a, b, .6, .6, .1)
    one((-221.4, 45.2), (-198.4, 49.), .15); one((-209.4, 5), (-209.6, 47)); one((-206.8, 87), (-206.8, 154)); one((-205.6, 87), (-205.6, 154)); one((-217.8, 90), (-207., 90.6), .15)
    for x in (-218.2, -215.2, -212.2, -205.6, -202): dash((x, 6), (x + .3, 45))
    for x in (-217.6, -214.2, -210.4, -201.2): dash((x, 93), (x, 154))
    for z in np.arange(92, 154, 2.4): one((-206.7, z), (-205.7, z + .8))
    for z in (58.4, 61.6, 64.8): dash((-262, z - 2.4), (-226, z + 5.))
    return o


def build():
    vulture = Polygon(KN + KN3[::-1] + KN2[::-1]).buffer(0); stanley = Polygon(KS + KS3[::-1] + KS2[::-1] + KM2[::-1] + KM[::-1]).buffer(0); road = vulture.union(stanley)
    s = np.arange(0, N, .25); p = P(s, -.95, 0.); stand = Polygon(p[:, [0, 2]])
    kerbs = {k: strip(L, .32, road) for k, L in (("n", KN), ("s", KS), ("n2", KN2), ("n3", KN3), ("s2", KS2), ("s3", KS3), ("m", KM), ("m2", KM2))}
    # Stanley Street's islands: pale concrete, kerbed
    isl = unary_union([LineString([(-142, 77.8), (-133.5, 79.2), (-122.6, 82.2)]).buffer(.55), LineString([(57.6, 115.5), (62.6, 116.3)]).buffer(.6), LineString([(75.4, 118.3), (79.6, 119.3)]).buffer(.6), LineString([(95, 121.7), (137, 128.5), (151, 131)]).buffer(.35), Polygon([(-194.6, 87.), (-187.6, 85.8), (-191, 90.4), (-195.2, 97)]).buffer(.4), Polygon([(-226.8, 77.6), (-221.4, 77.2), (-221.4, 88)]).buffer(.4)])
    tri("land_road", road.difference(isl), ROAD); tri("land_kerb", isl); sides(isl)
    n = Polygon(KN + [(200, -64.6), (175, -69.2), (155, -73), (137, -75.8), (118, -78), (112, -62), (60, -60), (-60, -60), (-80, -86), (-80, -108), (-90, -113.4), (-112, -116.6), (-128, -121), (-150, -125.6)]).buffer(0).difference(stand).difference(road)
    s_ = Polygon(KS + [(152, 118.4), (137, 116.4), (118, 113.6), (100, 110.6), (90, 108.5), (88.4, 106), (88.4, 60), (-90, 40), (-134, 5)]).buffer(0).difference(stand).difference(road)
    lawn = Polygon([(-192.8, 5), (-146.6, 5), (-146.6, 62.6), (-150, 62.4), (-170, 57.2), (-186, 53.4), (-192.4, 48)]); drive = Polygon([(-146.6, 5), (-134, 5), (-134.4, 66), (-142.6, 66.6), (-146.6, 64.4)])
    pave = [Polygon([(131, -80.6), (131, -76), (118, -76), (112, -60), (100, -66), (99.4, -84), (110, -83.4), (118, -82.4)]), Polygon([(77.2, 109.2), (79.2, 96), (88.4, 90), (88.4, 109.6)])]
    conc = [Polygon([(-142.6, 69.8), (-138.6, 66.6), (-134, 69.4), (-131.8, 72.4)]), Polygon([(78.6, 114.6), (77.6, 109.2), (88.4, 109.6), (89, 113.4)]), Polygon([(133.4, -81), (134, -70), (140, -70), (139.6, -79.4)])]
    walk = n.union(s_).difference(kerbs["n"]).difference(kerbs["s"]).difference(road)
    for q in pave: tri("land_pave", q.intersection(walk))
    for q in conc: tri("land_conc", q.intersection(walk))
    tri("land_grass", lawn.intersection(walk)); tri("land_road", drive.intersection(walk).difference(unary_union(conc)))
    tri("land_path", walk.difference(unary_union(pave + conc + [lawn, drive])))
    for q in (n, s_): sides(q)
    # the far sides
    far = {k: strip(L, 4.2, road).difference(kerbs[k]) for k, L in (("n2", KN2), ("n3", KN3), ("s2", KS2), ("s3", KS3), ("m", KM), ("m2", KM2))}; verge = strip([q for q in KN3 if 40 < q[0] < 95], 2., road).difference(kerbs["n3"]).union(strip([(108, -99.3), (124, -96), (137, -94)], 1.8, road).difference(kerbs["n3"]))
    tri("land_grass", verge); tri("land_conc", far["n3"].difference(verge)); tri("land_conc", far["n2"].intersection(sbox(-160, -150, -80, 0))); tri("land_path", far["n2"].difference(sbox(-160, -150, -80, 0)))
    for k in ("s2", "m", "m2"): tri("land_path", far[k])
    tri("land_path", far["s3"].intersection(sbox(-70, 90, 23, 160))); tri("land_conc", far["s3"].difference(sbox(-70, 90, 23, 160)))
    for k, q in far.items(): sides(q.union(kerbs[k]))
    for q in kerbs.values(): tri("land_kerb", q)
    # the bank from the paving's outer edge down to the map; the roads' own ends run down as road
    have = unary_union([road, n, s_, *kerbs.values(), *far.values()]).buffer(.02).buffer(-.02); inside = unary_union([have, stand.buffer(.02)]); ends = []
    for a, b in ((KN[0], KN2[0]), (KN2[-1], KN3[0]), (KN3[-1], KN[-1]), (KS[-1], KS3[-1]), (KS3[0], KS2[-1]), (KS2[0], KM2[-1]), (KM2[0], KM[-1]), (KM[0], KS[0])):
        a, b = np.array(a, float), np.array(b, float); o = np.array([(b - a)[1], -(b - a)[0]]) / np.linalg.norm(b - a); o = -o if have.contains(Point(*((a + b) / 2 + o))) else o; ends.append(Polygon([a - o * .1, b - o * .1, b + o * 9, a + o * 9]))
    ends = unary_union(ends); ring = have.buffer(5., join_style="mitre", mitre_limit=1.5).union(ends).difference(inside); edge = have.boundary; rb = road.boundary
    for mat, q in (("land_road", ring.intersection(ends)), ("land_grass", ring.difference(ends))):
        for g in getattr(q, "geoms", [q]):
            if g.geom_type != "Polygon" or g.area < .05: continue
            for c in bits(shapely.segmentize(g, 6.)):
                y = np.array([float(ground(*k)) + (ROAD if mat == "land_road" else 0) if edge.distance(Point(*k)) < .06 or stand.boundary.distance(Point(*k)) < .06 and have.distance(Point(*k)) < 1 else -.06 for k in c]); T.setdefault(mat, []).append((np.stack([c[:, 0], y, c[:, 1]], -1), c / 4))
    # the lines; the green lane; the two red school patches with their words
    for x, z, l, w, t in json.load(open(os.path.join(HERE, "road_marks.json"))):
        m, a, b = np.array([x, z]), np.array([np.cos(t), np.sin(t)]), np.array([-np.sin(t), np.cos(t)]); drape("land_mark", Polygon([m - a * l - b * w, m + a * l - b * w, m + a * l + b * w, m - a * l + b * w]))
    for a, b, w in lines(): drape("land_mark", LineString([a, b]).buffer(w, cap_style="flat"))
    drape("land_green", LineString([(-186.6, 86.2), (-176, 87.4), (-165, 89.2), (-157.4, 91.4)]).buffer(.95, cap_style="flat"), .02)
    for q, v in (([(72.9, -91.8), (74.8, -104.3), (82., -103.4), (79.8, -90.7)], 1.), ([(20.3, 110.1), (20.4, 105.), (27.6, 105.9), (27.2, 110.9)], .5)):      # corners: west-near, west-far, east-far, east-near; read by someone driving east
        uv = np.array([[v, 1], [0, 1], [0, 0], [v, 0]], float); k = np.linalg.lstsq(np.c_[np.array(q), np.ones(4)], uv, rcond=None)[0]; drape("land_school", Polygon(q), .02, lambda c: np.clip(np.c_[c, np.ones(3)] @ k, .004, .996))


def png(a):
    f = io.BytesIO(); (a if isinstance(a, Image.Image) else Image.fromarray(np.clip(a, 0, 255).astype("u1"))).save(f, "PNG"); return f.getvalue()


def main(base, out):
    build(); k = Kit(os.path.join(base, "gabba.glb")); k.prims = []; k.new = {}
    for a in ("materials", "images", "textures", "samplers", "meshes", "nodes"): k.j[a] = []
    k.j["scenes"] = [dict(nodes=[])]; k.j["scene"] = 0
    r = np.random.RandomState(11); n = 256
    def cloud(o):
        g = np.zeros((n, n))
        for q in o: x = r.rand(q, q); g += np.asarray(Image.fromarray(np.pad(x, 2, mode="wrap").astype("f4")).resize((n + 4 * n // q, n + 4 * n // q), Image.BICUBIC))[2 * n // q:2 * n // q + n, 2 * n // q:2 * n // q + n] - .5
        return g / g.std()
    tar = 236 + cloud((4, 8, 16))[..., None] * 6 + r.normal(0, 8, (n, n, 1)) + np.zeros(3); con = 238 + cloud((4, 8, 16, 32))[..., None] * 5 + np.zeros(3); y, x = np.mgrid[:n, :n]; con[(y % 128 < 2) | (x % 128 < 2)] -= 46
    pav = 236 + cloud((8, 32))[..., None] * 4 + r.normal(0, 7, (10, 10, 1))[y // 26, x // 26] + np.zeros(3); pav[(y % 26 < 1) | (x % 26 < 1)] -= 40; gr = np.array([232., 236, 220]) + cloud((4, 8, 16, 64))[..., None] * 12
    try: f = ImageFont.truetype("bahnschrift.ttf", 160)
    except OSError: f = ImageFont.load_default()
    # the sheet's up is east (the far end for a driver), its across is south; two lanes side by side
    im = Image.new("RGB", (1024, 512), (150, 84, 80)); d = ImageDraw.Draw(im); d.rectangle((0, 0, 1023, 511), outline=(214, 182, 118), width=20)
    for i in (0, 1):
        for wd, y0 in (("SCHOOL", 60), ("ZONE", 280)):
            b = d.textbbox((0, 0), wd, font=f); t = Image.new("L", (b[2] - b[0], b[3] - b[1])); ImageDraw.Draw(t).text((-b[0], -b[1]), wd, font=f, fill=255); w = 340 if wd == "SCHOOL" else 250; t = t.resize((w, 170), Image.LANCZOS); im.paste(Image.new("RGB", t.size, (226, 222, 216)), (90 + i * 480 + (340 - w) // 2, y0), t)
    p = k.paint
    p("land_road", (99, 101, 103), .95, tex=png(tar)); p("land_path", (106, 105, 103), .95, tex=png(tar)); p("land_conc", (134, 131, 125), .92, tex=png(con)); p("land_kerb", (127, 124, 118), .92); p("land_pave", (131, 130, 126), .92, tex=png(pav)); p("land_grass", (112, 128, 76), .95, tex=png(gr)); p("land_mark", (170, 170, 166), .8); p("land_green", (62, 104, 76), .9); p("land_school", (255, 255, 255), .9, tex=png(im))
    for m, q in T.items(): k.add(m, np.array([a for a, _ in q]), np.array([b for _, b in q]), node=m)
    plant(k, ground)      # the figs and street trees that stand near
    # how high it stands, in half-metre cells from -300, -300 (around.py stands the trees on it)
    L = np.zeros((1200, 1200), np.float32)
    for m, q in T.items():
        for V, _ in q if m not in ("land_mark", "land_school", "land_green") else ():
            p = V[:, [0, 2]] * 2 + 600; i0, j0 = np.floor(p.min(0)).astype(int).clip(0, 1199); i1, j1 = np.ceil(p.max(0)).astype(int).clip(0, 1199); x, z = np.meshgrid(np.arange(i0, i1 + 1), np.arange(j0, j1 + 1)); M = np.c_[p, np.ones(3)]
            if abs(np.linalg.det(M)) < 1e-6: continue
            b = np.stack([x + .5, z + .5, np.ones(x.shape)], -1) @ np.linalg.inv(M); ok = (b > -.02).all(-1); L[z[ok], x[ok]] = np.maximum(L[z[ok], x[ok]], (b @ V[:, 1])[ok])
    np.save(os.path.join(out, "land_level.npy"), L); print({m: len(q) for m, q in T.items()}); k.save(os.path.join(out, "gabba_land.glb"))


if __name__ == "__main__": main(*sys.argv[1:3])
