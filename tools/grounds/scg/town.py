"""town.py: the tone of every building round the SCG, measured off the aerial (looked at, never copied), as tools/grounds/roof_tones.py does for the other grounds.
A sunlit roof films at about 2.1 times its paint and a sunlit wall at about 1.7 times (measured on the Gabba and here, 26 Dec 2026), so the paint is stored that much darker: without it the
town burnt out to cream. The SCG's town is built whole (facades.bin near, city.glb far), so the tones are laid on their triangles here."""
import sys, os, json, struct, numpy as np, cv2
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE), HERE]
LAT, LON, HALF = -33.8916, 151.2248, 1024.; ROOF, WALL = 2.1, 1.7; W = np.array([.2126, .7152, .0722])
lin = lambda c: np.where(np.asarray(c, float) <= .04045, np.asarray(c, float) / 12.92, ((np.asarray(c, float) + .055) / 1.055) ** 2.4)
srgb = lambda c: lin(np.asarray(c, float) / 255.)      # 0..255 as a photo has it -> light
CACHE = 'D:/Temp/claude/gtiles18'; _im = []


def aerial():
    if not _im:
        import near_land as N
        z = N.SRC['g']; N.SRC['g'] = (18, z[1]); _im.append(lin(N.aerial(LAT, LON, HALF, int(HALF * 4), CACHE)[..., ::-1].astype('f4') / 255)); N.SRC['g'] = z
    return _im[0]


def tones(F, grey=(1.053, .993, .892)):
    """One tone a footprint: the upper middle of what is seen there (clear of trees over the eaves, their shade, glints). grey: the aerial's haze, as roof_tones.py found it over all 1,196 roofs."""
    L = aerial(); px = L.shape[0]; s = px / 2 / HALF; T = np.full((len(F), 3), np.nan)
    for k, P in enumerate(F):
        q = (np.asarray(P) + HALF) * s; x0, y0 = np.floor(q.min(0)).astype(int) - 1; x1, y1 = np.ceil(q.max(0)).astype(int) + 2
        if x0 < 0 or y0 < 0 or x1 > px or y1 > px: continue
        M = np.zeros((y1 - y0, x1 - x0), 'u1'); cv2.fillPoly(M, [(q - (x0, y0)).round().astype('i4')], 1); E = cv2.erode(M, np.ones((3, 3), 'u1')); M = E if E.sum() > 12 else M; c = L[y0:y1, x0:x1][M > 0]
        if len(c) < 6: continue
        l = c @ W; lo, hi = np.percentile(l, [40, 88]); T[k] = np.median(c[(l >= lo) & (l <= hi)], 0)
    l = T @ W; T = T / np.array(grey); T *= (l / np.maximum(T @ W, 1e-5))[:, None]; ok = ~np.isnan(l); T[~ok] = np.median(T[ok], 0); return np.clip(T, .02, .82)


def lay(C, up, X, F, T):
    """C (n, 3) the triangles' colours, up: which look at the sky, X (n, 2) their middles; F, T the footprints and their tones. Returns the paint."""
    s = 2.; px = int(HALF * 2 * s); id_ = np.zeros((px, px), 'i4')
    for k, P in enumerate(F): cv2.fillPoly(id_, [((np.asarray(P) + HALF) * s).round().astype('i4')], k + 1)
    g = cv2.dilate(id_.astype('f4'), np.ones((5, 5), 'u1')).astype('i4'); id_ = np.where(id_ > 0, id_, g); q = np.clip(((X + HALF) * s).astype(int), 0, px - 1); i = id_[q[:, 1], q[:, 0]] - 1
    glass = C.max(1) < .24; r = up & (i >= 0) & ~glass; N = np.where(glass[:, None], C, C * .58); N[r] = T[i[r]] / ROOF; return N, r


def city(src, out, buildings, roofs):
    """city.glb with a colour a building: walls as they were, 0.58 as bright; each roof its own tone. Its thirteen paints become one material (the glass stays another)."""
    b = np.fromfile(buildings, '<f4'); i = 0; F = []
    while i + 1 < len(b): n = int(b[i]); F.append(b[i + 2:i + 2 + 2 * n].reshape(-1, 2)); i += 2 + 2 * n
    T = np.fromfile(roofs, '<f4').reshape(-1, 3) * ROOF if os.path.exists(roofs) else tones(F); assert len(T) == len(F), (len(T), len(F))
    d = open(src, 'rb').read(); n = struct.unpack_from('<I', d, 12)[0]; j = json.loads(d[20:20 + n]); B = bytearray(d[28 + n:]); done = 0
    def arr(k):
        a = j['accessors'][k]; v = j['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); m = {'SCALAR': 1, 'VEC3': 3}[a['type']]; t = {5126: '<f4', 5125: '<u4', 5123: '<u2'}[a['componentType']]; assert 'byteStride' not in v; return np.frombuffer(bytes(B[o:o + a['count'] * m * np.dtype(t).itemsize]), t).reshape(-1, m)
    for m in j['meshes']:
        for p in m['primitives']:
            V = arr(p['attributes']['POSITION']); I = arr(p['indices']).ravel() if 'indices' in p else np.arange(len(V)); c = np.array(j['materials'][p['material']]['pbrMetallicRoughness']['baseColorFactor'][:3]); G = c.max() < .06; t = V[I].reshape(-1, 3, 3); nn = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); nn /= np.maximum(np.linalg.norm(nn, axis=1), 1e-9)[:, None]
            L = c @ [.3, .6, .1]; c = c * [.66, .55, .66] if c[0] > 1.75 * c[1] else (L * .4 + c * .6) * [.86, .85, .88]; C = np.tile(c, (len(t), 1)); N = np.tile(np.array(j['materials'][p['material']]['pbrMetallicRoughness']['baseColorFactor'][:3]), (len(t), 1)) if G else lay(np.maximum(C, .2401), np.abs(nn[:, 1]) > .3, t.mean(1)[:, [0, 2]], F, T)
            if not G: N, r = N; N[~r] = c * .58; done += r.sum()
            K = np.zeros((len(V), 3)); K[I] = np.repeat(N, 3, 0); q = np.c_[np.round(np.clip(K, 0, 1) * 65535), np.full(len(K), 65535)].astype('<u2').tobytes(); B += b'\0' * (-len(B) % 4); j['bufferViews'].append(dict(buffer=0, byteOffset=len(B), byteLength=len(q), target=34962)); B += q
            j['accessors'].append(dict(bufferView=len(j['bufferViews']) - 1, componentType=5123, normalized=True, count=len(K), type='VEC4')); p['attributes']['COLOR_0'] = len(j['accessors']) - 1; p['material'] = 1 if G else 0
    j['materials'] = [dict(name='town_paint', doubleSided=False, pbrMetallicRoughness=dict(baseColorFactor=[1, 1, 1, 1], metallicFactor=0., roughnessFactor=.95)), dict(name='town_glass', doubleSided=False, pbrMetallicRoughness=dict(baseColorFactor=[1, 1, 1, 1], metallicFactor=0., roughnessFactor=.4))]
    B += b'\0' * (-len(B) % 4); j['buffers'][0]['byteLength'] = len(B); t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
    open(out, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(B)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(B), b'BIN\0') + bytes(B)); print('city.glb: %d roof triangles toned, tone 10/50/90%%' % done, np.percentile(T @ W, [10, 50, 90]).round(3))


def wide_map(src, out, tint=(.5, .49, .5), film=2.1, edge=110.):
    """surrounds.webp with its outer edge led into one tone, the mean of the aerial there: past the map the land takes the edge's own pixels, which ran out to the horizon as stripes."""
    from PIL import Image
    L = aerial(); n = L.shape[0]; b = np.ones((n, n), bool); w = int(edge * 2 * n / (4 * HALF)); b[w:-w, w:-w] = False; tone = L[b].mean(0) / film / np.array(tint)
    A = lin(np.array(Image.open(src).convert('RGB')).astype('f4') / 255); m = A.shape[0]; c = (np.arange(m) + .5) / m * 2 * HALF - HALF; X, Z = np.meshgrid(c, c); t = np.clip((HALF - 6 - np.maximum(np.abs(X), np.abs(Z))) / edge, 0, 1); t = (t * t * (3 - 2 * t))[..., None]
    A = A * t + tone * (1 - t); e = np.where(A <= .0031308, A * 12.92, 1.055 * np.maximum(A, 1e-6) ** (1 / 2.4) - .055); Image.fromarray((np.clip(e, 0, 1) * 255 + .5).astype('u1')).save(out, 'WEBP', quality=88, method=6); print('surrounds.webp: edge tone', (np.clip(e[0, 0], 0, 1) * 255).round())


def bowl(src, out, glb):
    """relief.bin with no hill inside Allianz Stadium: the heights there were its old roofs', and the land stood up through its lower seats. Down to its floor from two metres inside the outer wall."""
    from glbkit import Kit
    from scipy.spatial import ConvexHull
    r = np.fromfile(src, '<f4'); N, span = int(r[0]), float(r[1]); G = r[2:].reshape(N, N).copy(); W = np.concatenate([p.V.reshape(-1, 3)[:, [0, 2]] for p in Kit(glb).prims if p.mat == 'allianz_wall']); h = ConvexHull(W); c = (np.arange(N) / (N - 1) - .5) * span; X, Z = np.meshgrid(c, c)
    d = -(h.equations[:, 0] * X[..., None] + h.equations[:, 1] * Z[..., None] + h.equations[:, 2]).max(-1); t = np.clip((d - 2.) / 16., 0, 1); low = np.minimum(G, .2); G = G * (1 - t) + low * t
    # the paving between the two grounds: one reading there was off the north stand's deck, and the land stood 12 m high against its street front. The photo of that front (front.py) puts the street 17.3 m under the deck, level from one end to the other
    lev = np.interp(X, [-60, -30, -18, 55, 75], [1.3, 2.2, 3.23, 3.23, 4.2]); f = np.clip(np.minimum((X + 62) / 12, (82 - X) / 12), 0, 1) * np.clip(np.minimum((Z + 190) / 8, (-98 - Z) / 8), 0, 1); G = G - np.maximum(G - lev, 0) * f; k = (X > -16) & (X < 52) & (Z > -162) & (Z < -142); G[k] = 3.23
    r[2:] = G.ravel(); r.astype('<f4').tofile(out); print('relief.bin: %d heights brought down inside Allianz Stadium' % (t > 0).sum())
