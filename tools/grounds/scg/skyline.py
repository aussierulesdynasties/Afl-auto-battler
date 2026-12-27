"""skyline.py [IN_JSON...] OUT.glb: Sydney over the two pavilions, as SCG_members.jpg (2000s) and the photo of January 2020 show it: one mesh for the game's backdrop (scg_backdrop.glb).
Every tower at its own map place with OpenStreetMap's outline and height (skyline.json, kept with --keep from the map's own answer); the three photos put them there to a pixel or two once their
cameras were solved with the towers in them. Only what can be seen from the ground or the air above it is kept, and of that only the walls that face it.
Sydney Tower, the lattice on Deutsche Bank Place and the dark floor of 25 Martin Place are read off the first photo. Material "city_towers": the game's tower shader (colours sRGB, alpha the wall: 1 glass, .5 windows, 0 plain; uv metres)."""
import sys, os, json, struct, math, re, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); LAT, LON = -33.8916, 151.2248; SRC = os.path.join(HERE, 'skyline.json')
num = lambda v: (lambda m: float(m[0]) if m else None)(re.findall(r'[\d.]+', v or ''))


def keep(files):
    """The map's answer cut down to what matters: outline (metres), top, foot, name."""
    from shapely.geometry import Polygon
    B = {}
    for f in files:
        for e in json.load(open(f, encoding='utf8'))['elements']:
            t = e.get('tags', {}); h = num(t.get('height') or t.get('building:height')); l = num(t.get('building:levels')); h = h or (l * 3.5 + 2 if l else None)
            if not h or h < 45: continue
            for k, g in enumerate([e['geometry']] if e['type'] == 'way' and 'geometry' in e else [m['geometry'] for m in e.get('members', []) if m.get('role') == 'outer' and 'geometry' in m]):
                if len(g) < 4: continue
                P = Polygon([((p['lon'] - LON) * 111320 * math.cos(math.radians(LAT)), -(p['lat'] - LAT) * 110540) for p in g]).buffer(0)
                if P.is_empty: continue
                P = max(getattr(P, 'geoms', [P]), key=lambda q: q.area); q = P.simplify(2.5); q = P.simplify(5.) if len(q.exterior.coords) > 9 else q; q = q.convex_hull if len(q.exterior.coords) > 13 else q
                if P.area > 60 or h > 150: B[(e['id'], k)] = dict(p=np.round(np.array(q.exterior.coords)[:-1], 1).tolist(), h=round(h, 1), lo=round(num(t.get('min_height')) or (num(t.get('building:min_level')) or 0) * 3.5, 1), part='building:part' in t, name=t.get('name', ''))
    B = list(B.values()); pt = [b for b in B if b['part']]; out = []; from shapely.geometry import Point
    for b in B:      # an outline whose parts are mapped gives way to them
        if not b['part']:
            P = Polygon(b['p']).buffer(1.); s = sum(Polygon(q['p']).area for q in pt if P.contains(Point(np.mean(q['p'], 0))) and q['h'] > .8 * b['h'])
            if s > .3 * P.area: continue
        out.append(b)
    json.dump(out, open(SRC, 'w'), separators=(',', ':')); print(len(out), 'towers kept')


GLASS = [(84, 100, 114), (76, 92, 106), (96, 110, 120), (70, 84, 98), (104, 116, 126), (80, 96, 100)]; CONC = [(146, 150, 152), (160, 158, 152), (150, 154, 156), (138, 136, 132), (166, 164, 160), (128, 132, 138)]; PALE = (206, 206, 202)
# from SCG_members.jpg and the 2014 photo: which are pale, which glass
LOOK = {'25 Martin Place': (PALE, .5), 'Horizon': ((214, 212, 206), .5), 'Aurora Place': ((188, 196, 202), 1.), 'Chifley': ((150, 142, 140), .5), 'Governor Phillip': ((158, 156, 152), .5), 'Deutsche Bank': ((176, 184, 192), 1.)}


def foot(x, z):      # how the city lies against the turf: Darlinghurst's ridge about 10 m over it, the CBD about 10 m under it (both read off the photos)
    return float(np.interp(math.hypot(x, z), [1000, 1900, 2500], [10, 10, -10])) if x < 0 and z < 0 else 0.


class Mesh:
    def __init__(s): s.v, s.n, s.c, s.u = [], [], [], []
    def tri(s, T, col, kind=0., uv=None, out=None):
        T = np.array(T, float); n = np.cross(T[1] - T[0], T[2] - T[0]); L = np.linalg.norm(n)
        if L < 1e-6: return
        n /= L; uv = np.zeros((3, 2)) if uv is None else np.array(uv, float)
        if out is not None and n @ out < 0: T, uv, n = T[[0, 2, 1]], uv[[0, 2, 1]], -n
        s.v += T.tolist(); s.n += [n.tolist()] * 3; s.u += uv.tolist(); s.c += [[*(np.array(col) / 255.), kind]] * 3
    def quad(s, A, B, C, D, col, kind=0., uv=None, out=None): uv = [(0, 0)] * 4 if uv is None else uv; s.tri((A, B, C), col, kind, [uv[0], uv[1], uv[2]], out); s.tri((A, C, D), col, kind, [uv[0], uv[2], uv[3]], out)
    def tower(s, P, y0, y1, col, kind, roof=True, all_=False):
        from matplotlib.tri import Triangulation
        P = np.array(P, float); q = np.roll(P, -1, 0); a = (P[:, 0] * q[:, 1] - q[:, 0] * P[:, 1]).sum(); P = P if a > 0 else P[::-1]; c = P.mean(0); d = 0.
        for p, q in zip(P, np.roll(P, -1, 0)):
            e = q - p; L = np.hypot(*e); n = np.array([e[1], -e[0]]) / max(L, 1e-6); m = (p + q) / 2
            if all_ or n @ -m > -.12 * np.hypot(*m): s.quad((p[0], y0, p[1]), (q[0], y0, q[1]), (q[0], y1, q[1]), (p[0], y1, p[1]), col, kind, [(d, y0), (d + L, y0), (d + L, y1), (d, y1)], np.array([n[0], 0, n[1]]))
            d += L
        if roof:
            from rake import earclip
            r = np.array(col) * .8
            for t in earclip(P): s.tri([(P[i][0], y1, P[i][1]) for i in t], r, 0., None, np.array([0, 1., 0]))
    def ring(s, c, r0, y0, r1, y1, col, n=12, kind=0.):
        a = np.linspace(0, 2 * math.pi, n + 1); X = lambda r, y, t: (c[0] + r * math.cos(t), y, c[1] + r * math.sin(t)); f = -np.array(c) / np.hypot(*c)
        for t0, t1 in zip(a[:-1], a[1:]):
            m = (t0 + t1) / 2; o = np.array([math.cos(m), 0, math.sin(m)])
            if o[[0, 2]] @ f > -.3: s.quad(X(r0, y0, t0), X(r0, y0, t1), X(r1, y1, t1), X(r1, y1, t0), col, kind, None, o + [0, (r0 - r1) / max(abs(y1 - y0), .1), 0])
    def bar(s, A, B, w, col, side):      # seen from the ground: a flat strip across the view
        A, B = np.array(A, float), np.array(B, float); d = (B - A) / np.linalg.norm(B - A); k = np.cross(d, [side[1], 0, -side[0]]); k = k / np.linalg.norm(k) * w / 2; s.quad(A - k, B - k, B + k, A + k, col, 0., None, np.array([-A[0], 0, -A[2]]))


def sydney_tower(M):
    """Heights and widths off SCG_members.jpg (1 pixel = .23 m there), the spire's tip at the 309 m it is known to have."""
    c = np.array([-1465.5, -2333.5]); b = foot(*c); f = -c / np.hypot(*c); r = np.array([-f[1], f[0]]); D, G, W_ = (70, 74, 84), (168, 132, 84), (196, 188, 176); Y = lambda h: b + h
    M.ring(c, 3.7, Y(20), 3.35, Y(200), D, 8); M.ring(c, 3.35, Y(200), 3.9, Y(240), D, 8); [M.ring(c, q, Y(h), q, Y(h + 1.6), D, 8) for q, h in ((4.4, 199.5), (8.6, 149.5))]
    for t in np.linspace(0, 2 * math.pi, 12, endpoint=False):      # the net of cables: wide at the turret, in at the waist, out again to the roof below
        X = lambda q, h, t=t: (c[0] + q * math.cos(t), Y(h), c[1] + q * math.sin(t)); H = [(8.4, 239.), (4.2, 200.), (8.4, 150.), (14.5, 70.)]; [M.bar(X(*p), X(*q), .32, (112, 114, 120), (r[0], r[1])) for p, q in zip(H[:-1], H[1:])]
    P = [(8.6, 238.6), (9.4, 240.2), (12., 241.4), (12.5, 244.6), (12.7, 246.), (13.1, 248.8), (13.3, 250.2), (13.8, 253.), (14., 254.4), (14.5, 257.8), (14.7, 258.4), (14.7, 261.4)]
    for i, (p, q) in enumerate(zip(P[:-1], P[1:])): M.ring(c, p[0], Y(p[1]), q[0], Y(q[1]), D if i in (0, 4, 6, 8) else G if i < 10 else W_)
    M.ring(c, 14.7, Y(261.4), 8.3, Y(262.4), (150, 146, 140)); M.ring(c, 8.3, Y(262.4), 8., Y(270.6), G); M.ring(c, 8., Y(270.6), 8., Y(272.2), D); M.ring(c, 8.8, Y(272.2), 8.8, Y(276.4), W_); M.ring(c, 8.8, Y(276.4), 5., Y(279.4), (120, 118, 116))
    M.ring(c, 1.1, Y(279.), .7, Y(296.), W_, 6); M.ring(c, .7, Y(296.), .25, Y(309.), W_, 6); M.ring(c, 1.5, Y(303.), 1.5, Y(305.), W_, 6)


def lattice(M):
    """The open steel frame and two masts on Deutsche Bank Place, off the same photo."""
    c = np.array([-1215., -2734.]); b = foot(*c); f = -c / np.hypot(*c); r = np.array([-f[1], f[0]]); r = r if r[0] > 0 else -r; C = (178, 186, 196); X = lambda u, h: (c[0] + r[0] * u, b + h, c[1] + r[1] * u); u0, u1 = -6., 12.; l = lambda h: u0 - max(0., (213. - h)) * 27. / 79.
    for A, B, w in ((X(u1, 134), X(u1, 240), 1.3), (X(u0, 205), X(u0, 240), .7), (X(l(134), 134), X(u0, 213), 1.5), (X(u0, 134), X(u0, 213), 1.)): M.bar(A, B, w, C, r)
    H = [213., 201., 189., 177., 166.]
    for h in H: M.bar(X(l(h), h), X(u1, h), 1.1, C, r)
    for h, g in zip(H[:-1], H[1:]): M.bar(X(u0, h), X(u1, g), .8, C, r); M.bar(X(u1, h), X(u0, g), .8, C, r)


def seen(B, eyes=((0, 8, 0), (70, 25, 80), (-90, 25, -60), (0, 45, 110), (0, 160, 0), (150, 120, -150), (-150, 120, 150)), da=.05, de=.05):
    """How much of each tower the ground can see (cells of a twentieth of a degree over the trees' and stands' line, 1.2 degrees)."""
    n = np.zeros(len(B), int)
    for e in np.array(eyes, float):
        Z = np.full((int(360 / da), int(16 / de)), 1e9); I = np.full(Z.shape, -1)
        for k, b in enumerate(B):
            P = np.array(b['p']) - e[[0, 2]]; r = np.hypot(*P.T); m = P.mean(0); a0 = math.atan2(*m); a = np.degrees((np.arctan2(P[:, 0], P[:, 1]) - a0 + math.pi) % (2 * math.pi) - math.pi + a0); d = r.min(); y = foot(*np.mean(b['p'], 0)) - e[1]
            i = np.arange(int(a.min() / da), int(a.max() / da) + 1) % Z.shape[0]; lo, hi = [math.degrees(math.atan2(v + y, d)) for v in (b['lo'], b['h'])]; cut = 1.2 if e[1] < 100 else -6.; j = np.arange(max(0, int((max(lo, cut) + 8) / de)), max(0, min(Z.shape[1], int((hi + 8) / de)))); G = np.ix_(i, j)
            if len(j): t = Z[G] > d; Z[G] = np.where(t, d, Z[G]); I[G] = np.where(t, k, I[G])
        n += np.bincount(I[I >= 0], minlength=len(B))
    return n


def build(out, budget=5900, least=45.):
    B = json.load(open(SRC)); B = [b for b in B if b['h'] >= least and 'Sydney Tower' not in b['name'] and not (np.hypot(*(np.mean(b['p'], 0) - [-1465.5, -2333.5])) < 22 and b['h'] > 200) and 700 < np.hypot(*np.mean(b['p'], 0)) < 6900]
    n = seen(B); order = [k for k in np.argsort(-n) if n[k] > 5]; M = Mesh(); sydney_tower(M); lattice(M); used = 0
    for k in order:
        b = B[k]; P = np.array(b['p']); c = P.mean(0); y = foot(*c); g = np.random.default_rng(int(abs(c[0]) * 7 + abs(c[1]))); near = [w for w in LOOK if w in b['name']]
        if near: col, kind = LOOK[near[0]]
        elif g.random() < .5: col, kind = GLASS[g.integers(6)], 1.
        else: col, kind = CONC[g.integers(6)], .5
        if len(M.v) // 3 + 3 * len(P) > budget: break
        lo = y + b['lo'] if b['lo'] > 5 else -14.
        if '25 Martin' in b['name'] and b['h'] > 200: D = 171. + y; M.tower(P, lo, D, col, kind, False); M.tower(c + (P - c) * .97, D, D + 5.5, (62, 66, 72), 0., False); M.tower(P, D + 5.5, y + b['h'], col, kind)
        else: M.tower(P, lo, y + b['h'], col, kind)
        used += 1
    v, n_, u, col = np.array(M.v, '<f4'), np.array(M.n, '<f4'), np.array(M.u, '<f4'), np.round(np.array(M.c) * 255).astype('u1'); bl = [v.tobytes(), n_.tobytes(), u.tobytes(), col.tobytes()]; off = np.cumsum([0] + [len(q) for q in bl])
    acc = [dict(bufferView=0, componentType=5126, count=len(v), type='VEC3', min=v.min(0).tolist(), max=v.max(0).tolist()), dict(bufferView=1, componentType=5126, count=len(v), type='VEC3'), dict(bufferView=2, componentType=5126, count=len(v), type='VEC2'), dict(bufferView=3, componentType=5121, normalized=True, count=len(v), type='VEC4')]
    j = dict(asset=dict(version='2.0', generator='skyline.py'), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(name='bg_city', mesh=0)], meshes=[dict(name='bg_city', primitives=[dict(attributes=dict(POSITION=0, NORMAL=1, TEXCOORD_0=2, COLOR_0=3), material=0)])],
        materials=[dict(name='city_towers', doubleSided=True, pbrMetallicRoughness=dict(baseColorFactor=[1, 1, 1, 1], metallicFactor=0., roughnessFactor=.8))], accessors=acc, bufferViews=[dict(buffer=0, byteOffset=int(o), byteLength=len(q), target=34962) for o, q in zip(off, bl)], buffers=[dict(byteLength=int(off[-1]))])
    t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4); q = b''.join(bl); q += b'\0' * (-len(q) % 4); open(out, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(q)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(q), b'BIN\0') + q)
    print('skyline: %d towers of %d seen, %d triangles' % (used, len(order), len(v) // 3))


if __name__ == '__main__':
    sys.path[:0] = [HERE, os.path.dirname(HERE)]; a = sys.argv[1:]
    if '--keep' in a: keep([x for x in a if x.endswith('.json')])
    [build(x) for x in a if x.endswith('.glb')]
