"""paving.py IN.glb OUT.glb: the brick paving round Accor Stadium set right in the backdrop (accor_backdrop_part1.glb), 26 Dec 2026. Needs trimesh (np_venv).
- the land came up through the paving in patches: every point of the paving within 420 m lies at least 7 cm over it now.
- the paving had bright tan stripes 11 m wide all over; today's aerial and the two photos from the air (roof_above_006, _008) have plum brown bricks, with
  paler bands you hardly see. Recoloured in its own picture, brick by brick.
- the light masts along the boulevard stood in zigzags, their tops 18 m from their feet: out, polish.py builds them straight on the same feet.
- the street south east of it ended up to 4 m short of its real kerb, with a wedge of grass between: asphalt, gutter, kerb and bricks up to it now (backs_065,
  today's aerial).
- face_right.py last: a few of the landmarks' faces ran against their own normals.
Also writes work/ring.npz, the brick red road round the bowl and the grey strips beside it (r and angles read off the aerial), for polish.py to lay on it."""
import sys, os, json, struct, io, math
import numpy as np, trimesh
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from face_right import fix
from PIL import Image
A, O = sys.argv[1:3]; HERE = os.path.dirname(os.path.abspath(__file__)); b = open(A, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); B = bytearray(b[28 + n:]); BV = j['bufferViews']
lin = lambda v: np.where(np.asarray(v, float) < .04045, np.asarray(v, float) / 12.92, ((np.asarray(v, float) + .055) / 1.055) ** 2.4); enc = lambda v: np.where(v < .0031308, v * 12.92, 1.055 * np.clip(v, 0, None) ** (1 / 2.4) - .055)
def acc(i): a = j['accessors'][i]; v = BV[a['bufferView']]; k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]; t = {5126: '<f4', 5125: '<u4', 5123: '<u2'}[a['componentType']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); assert v.get('byteStride', 0) in (0, k * np.dtype(t).itemsize); return np.frombuffer(bytes(B), t, a['count'] * k, o).reshape(-1, k), o
def mesh(name): p = j['meshes'][[x for x in j['nodes'] if x.get('name') == name][0]['mesh']]['primitives'][0]; return p, *acc(p['attributes']['POSITION']), acc(p['indices'])[0].reshape(-1, 3)
p, V, o, F = mesh('bg_paved'); _, G, _, GF = mesh('bg_near_ground'); g = trimesh.Trimesh(G, GF, process=False); V = V.copy()
def top(m, X, Z): y = np.full(len(X), np.nan); L, i, _ = m.ray.intersects_location(np.c_[X, np.full(len(X), 200.), Z], np.tile([0, -1., 0], (len(X), 1)), multiple_hits=False); y[i] = L[:, 1]; return y
i = np.flatnonzero(np.abs(V[:, [0, 2]]).max(1) < 420); y = top(g, V[i, 0], V[i, 2]); up = np.nan_to_num(y + .07 - V[i, 1], nan=0.).clip(0, .6); V[i, 1] += up; print('raised', (up > 0).sum(), 'of', len(i), 'by up to', up.max().round(2)); B[o:o + V.nbytes] = V.astype('<f4').tobytes()
a = j['accessors'][p['attributes']['POSITION']]; a['min'], a['max'] = V.min(0).tolist(), V.max(0).tolist()
m = trimesh.Trimesh(V, F, process=False)
def under(name, by=.16):      # the land and the old asphalt lie clear below the paving wherever there is paving (they came up through it in patches)
    q, W, o_, F_ = mesh(name); W = W.copy(); i = np.flatnonzero(np.abs(W[:, [0, 2]]).max(1) < 640); y = top(m, W[i, 0], W[i, 2]); d = np.nan_to_num(W[i, 1] - (y - by), nan=0.).clip(0, 1.2); W[i, 1] -= d; B[o_:o_ + W.nbytes] = W.astype('<f4').tobytes(); a = j['accessors'][q['attributes']['POSITION']]; a['min'], a['max'] = W.min(0).tolist(), W.max(0).tolist(); print(name, 'lowered', int((d > 0).sum()))
for x in j['nodes']:
    if x.get('name', '').startswith(('bg_roads_s', 'bg_near_ground')): under(x['name'])
_, G, _, GF = mesh('bg_near_ground'); g = trimesh.Trimesh(G, GF, process=False)
v = BV[j['images'][15]['bufferView']]; assert j['images'][15]['name'] == 'pavers_paved'; im = np.asarray(Image.open(io.BytesIO(bytes(B[v['byteOffset']:v['byteOffset'] + v['byteLength']]))).convert('RGB')).astype(float) / 255; L = lin(im); c = L.mean(0).sum(1); st = c > (c.min() + c.max()) / 2; st[:200] = st[-200:] = False; print('band', np.flatnonzero(st)[[0, -1]])
for m, want in ((~st, (99, 81, 78)), (st, (109, 91, 84))): L[:, m] *= lin(np.array(want) / 255.) / L[:, m].mean((0, 1)); L[:, m] = lin(np.array(want) / 255.) * (L[:, m] / lin(np.array(want) / 255.)) ** .9
q = io.BytesIO(); Image.fromarray((enc(L).clip(0, 1) * 255 + .5).astype('u1')).save(q, 'WEBP', quality=82, method=5); q = q.getvalue(); print('picture', v['byteLength'], '->', len(q)); Q = O[:-4] + '_pavers_paved.webp'; open(Q, 'wb').write(q)
while len(B) % 4: B += b'\0'
v['byteOffset'], v['byteLength'] = len(B), len(q); B += q
while len(B) % 4: B += b'\0'
out = [i for i, x in enumerate(j['nodes']) if x.get('name') in ('bg_blvd_towers', 'bg_blvd_tower_caps', 'bg_blvd_tower_pv', 'bg_blvd_tower_bases')]; assert len(out) == 4      # the light masts stood in zigzags, their concrete feet 4 m off; polish.py towers() has both (forecourt.py: their places)
for x in j['scenes'] + j['nodes']: k = 'nodes' if x in j['scenes'] else 'children'; x.update({k: [i for i in x[k] if i not in out]} if k in x else {})
# the street's north kerb (today's aerial, 15 points of it within .8 m of this line): new asphalt over the whole street (the land came up through the old in patches), the gutter, the kerb 15 cm high, and bricks falling back to the plaza
SL = -.4428; KZ = lambda x: 120.85 + SL * (x - 220); nx, nz = -SL / math.hypot(1, SL), 1 / math.hypot(1, SL); road = trimesh.util.concatenate([trimesh.Trimesh(mesh(x['name'])[1], mesh(x['name'])[3], process=False) for x in j['nodes'] if x.get('name', '').startswith('bg_roads_s')])
kx = np.linspace(150., 294.8, 110); at = lambda d: (kx + nx * d, KZ(kx) + nz * d); ds = np.arange(.6, 11.6, .1); hit = ~np.isnan(np.array([top(road, *at(d)) for d in ds])); assert hit.any(0).all(); w0 = ds[np.argmax(hit, 0)]; w = ds[len(ds) - 1 - np.argmax(hit[::-1], 0)] - .05; print('street short of its kerb by %.1f to %.1f m; its far edge %.1f to %.1f m' % (w0.min(), w0.max(), w.min(), w.max()))
gy = lambda d: top(g, *at(d)); y0 = np.maximum(gy(.45), gy(0.)) + .07; sm = lambda a: np.convolve(np.r_[a[0], a[0], a, a[-1], a[-1]], np.ones(5) / 5, 'valid'); y0 = np.maximum(sm(y0), y0 - .02); row = lambda d, y: np.stack([at(d)[0], y, at(d)[1]], -1)
quads = lambda R_: np.concatenate([np.stack([np.stack([a_[:-1], b_[:-1], b_[1:]], 1), np.stack([a_[:-1], b_[1:], a_[1:]], 1)], 1).reshape(-1, 3, 3) for a_, b_ in zip(R_[:-1], R_[1:])]); f_ = np.linspace(0, 1, 12)
def asph(f): d = .45 + (w - .45) * f; r_ = top(road, *at(d)); return y0 if f == 0 else np.fmax(np.fmax(r_ + .015, gy(d) + .04), np.where(np.isnan(r_), y0 - .1 * f, -99.))
AS = quads([row(.45 + (w - .45) * f, asph(f)) for f in f_]); c_ = np.cross(AS[:, 1] - AS[:, 0], AS[:, 2] - AS[:, 0]); AS[c_[:, 1] < 0] = AS[c_[:, 1] < 0][:, ::-1]; c_ *= np.sign(c_[:, 1:2]); c_ /= np.linalg.norm(c_, axis=1)[:, None]
KERB = dict(gutter=quads([row(0., y0), row(.45, y0)]), kerbface=quads([row(0., y0 - .1), row(0., y0 + .15)]), kerbtop=quads([row(0., y0 + .15), row(-.3, y0 + .16)]), edge=quads([row(-d, np.maximum(gy(-d) + .13, (y0 + .16) * (1 - f) + (gy(-d) + .13) * f)) for d, f in ((.3, 0.), (1.5, .3), (3., .65), (4.6, 1.), (6.2, 1.))]))
def put(a, k, tg): 
    while len(B) % 4: B.append(0)
    BV.append(dict(buffer=0, byteOffset=len(B), byteLength=a.nbytes, target=tg)); B.extend(a.tobytes()); e = dict(bufferView=len(BV) - 1, componentType={'<f4': 5126, '<u4': 5125, '<u2': 5123}[a.dtype.str], count=len(a), type=k)
    if k == 'VEC3': e.update(min=a.min(0).tolist(), max=a.max(0).tolist())
    if a.dtype.str == '<u2': e['normalized'] = True
    j['accessors'].append(e); return len(j['accessors']) - 1
P_ = AS.reshape(-1, 3); q = [x for x in j['nodes'] if x.get('name') == 'bg_roads_s03'][0]; q = j['meshes'][q['mesh']]['primitives']; assert j['accessors'][q[0]['attributes']['COLOR_0']].get('normalized'), 'road colours'      # the backdrop's own asphalt: its picture lies flat over the land, 105 m wide
q.append(dict(attributes=dict(POSITION=put(P_.astype('<f4'), 'VEC3', 34962), NORMAL=put(np.repeat(c_, 3, 0).astype('<f4'), 'VEC3', 34962), TEXCOORD_0=put(np.stack([P_[:, 0] * .0096 - .006, P_[:, 2] * .0095 + 1.0402], -1).astype('<f4'), 'VEC2', 34962), COLOR_0=put(np.tile(np.array([60900, 60900, 60900, 65535], '<u2'), (len(P_), 1)), 'VEC4', 34962)), indices=put(np.arange(len(P_), dtype='<u4'), 'SCALAR', 34963), material=q[0]['material']))
_, W, o_, LF = mesh('bg_road_lines'); W = W.copy(); LF = np.asarray(LF).reshape(-1, 3); i = np.flatnonzero((np.abs(W[:, 0] - 222) < 76) & (np.abs((W[:, 2] - KZ(W[:, 0])) * nz - 6) < 7)); am = trimesh.Trimesh(P_, np.arange(len(P_)).reshape(-1, 3), process=False); y = top(am, W[i, 0], W[i, 2]); ok = ~np.isnan(y); W[i[ok], 1] = np.maximum(W[i[ok], 1], y[ok] + .025)
LF = LF[np.isin(LF, i).all(1)]; bc = np.array([(a, b, 1 - a - b) for a in np.linspace(0, 1, 13) for b in np.linspace(0, 1, 13) if a + b < 1.001]); tw = [np.flatnonzero(np.hypot(*(W[i][:, [0, 2]] - W[k_][[0, 2]]).T) < .06) for k_ in i]      # a painted line is 5 m a piece: lifted until the asphalt between its ends is under it too
for _ in range(6):
    q_ = np.einsum('kc,tcx->tkx', bc, W[LF]); lack = np.nan_to_num(top(am, q_[..., 0].ravel(), q_[..., 2].ravel()).reshape(q_.shape[:2]) + .012 - q_[..., 1], nan=0.).max(1); np.maximum.at(up := np.zeros(len(W)), LF.ravel(), np.repeat(np.maximum(lack, 0), 3)); W[:, 1] += up
    y_ = W[i, 1].copy(); W[i, 1] = [y_[t].max() for t in tw]
print('lines still under the asphalt', int((lack > .002).sum()), 'of', len(LF)); B[o_:o_ + W.nbytes] = W.astype('<f4').tobytes(); print('lines on it', int(ok.sum()))
j['buffers'][0]['byteLength'] = len(B); s = json.dumps(j, separators=(',', ':')).encode(); s += b' ' * (-len(s) % 4); open(O, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(s) + len(B)) + struct.pack('<I4s', len(s), b'JSON') + s + struct.pack('<I4s', len(B), b'BIN\0') + bytes(B))
fix(O); m = trimesh.Trimesh(V, F, process=False); R = dict(KERB)      # angles from east towards south, metres from the model's origin
for k, bits in dict(red=((178, 190, 47, 174), (178, 187, 196, 252), (155, 171, 172, 206)), grey=((171.4, 177.4, 160, 208), (171, 177, 83, 90), (171, 177, 107, 117))).items():
    T = []
    for r0, r1, t0, t1 in bits:
        t = np.radians(np.linspace(t0, t1, int((t1 - t0) * 3.1) + 1)); r = np.linspace(r0, r1, max(2, int((r1 - r0) / 3) + 1)); x, z = r[None] * np.cos(t)[:, None], r[None] * np.sin(t)[:, None]; h = top(m, x.ravel(), z.ravel()).reshape(x.shape); gg = top(g, x.ravel(), z.ravel()).reshape(x.shape); h = np.fmax(h, gg)
        h = np.where(np.isnan(h), np.nanmedian(h), h); P = np.stack([x, h + .1, z], -1); a_, b_, c_, d_ = P[:-1, :-1], P[1:, :-1], P[1:, 1:], P[:-1, 1:]; T.append(np.stack([np.stack([a_, c_, b_], 2), np.stack([a_, d_, c_], 2)], 2).reshape(-1, 3, 3)); print(k, r0, r1, 'height', h.min().round(2), h.max().round(2))
    R[k] = np.concatenate(T)
q = np.arange(-320., 321.); X, Z = np.meshgrid(q, q, indexing='ij'); hp, hg = [top(o, X.ravel(), Z.ravel()).reshape(X.shape) for o in (m, g)]; h = np.where(np.isnan(hp), hg + .08, np.fmax(hp - .04, hg)); r = np.hypot(X, Z); t = np.degrees(np.arctan2(Z, X)) % 360
no = np.isnan(hp) & (np.isnan(hg) & (r > 149) & (X < -100) & (Z < -80) | (r > 149) & (t > 47) & (t < 252) & (r < np.where(t < 174, 186, np.where(t < 196, 174.5, 183))))      # inside the ring all is paved (today's aerial); the backdrop left lawn there, and one hole with nothing in it north west of the bowl
rd = np.concatenate([a_[f_].reshape(-1, 3) for a_, f_ in ((mesh(x['name'])[1], mesh(x['name'])[3]) for x in j['nodes'] if x.get('name', '').startswith('bg_roads_s'))]); rd = trimesh.Trimesh(rd, np.arange(len(rd)).reshape(-1, 3), process=False); hr = top(rd, X.ravel(), Z.ravel()).reshape(X.shape)
no |= np.isnan(hp) & np.isnan(hr) & (X > 150) & (X < 300) & (Z > 40) & (Z < KZ(X) - 4.6) & (r > 180)
def spread(a, n, f):
    for _ in range(n): t = np.stack([np.roll(a, d, (0, 1)) for d in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1))]); a = f(a, t)
    return a
h = spread(h, 14, lambda a, t: np.where(np.isnan(a), np.nan_to_num(t).sum(0) / np.maximum((~np.isnan(t)).sum(0), 1) + np.where(np.isnan(t).all(0), np.nan, 0), a)) - .05 * np.isnan(h); k = spread(no, 2, lambda a, t: t.any(0)); k = k[:-1, :-1] | k[1:, 1:]; P = np.stack([X, h, Z], -1); a_, b_, c_, d_ = P[:-1, :-1][k], P[1:, :-1][k], P[1:, 1:][k], P[:-1, 1:][k]; R['fill'] = np.concatenate([np.stack([a_, c_, b_], 1), np.stack([a_, d_, c_], 1)]); print('hole', int(no.sum()), 'm2')
# Olympic Boulevard: blue grey bricks 19 m wide, a red line of them down its middle, an orange crossing every 39 m (today's aerial)
C0, d_, n_ = np.array([222.5, -40.]), np.array([.5457, .838]), np.array([.838, -.5457]); zc = -270 + np.array([118, 285, 452, 614, 777, 935, 1108, 1262, 1432, 1592]) / 5.; sc = (zc + 40) / .838; sc = np.r_[sc[0] - 39.05 * np.arange(1, 9)[::-1], sc]; e = np.sort(np.r_[sc - 5.3, sc + 5.3]); e = np.r_[-468., e[(e > -467) & (e < 145)], 146.]; S = np.concatenate([np.linspace(a_, b_, max(2, int((b_ - a_) / 1.5) + 1))[:-1] for a_, b_ in zip(e[:-1], e[1:])] + [[146.]]); w = np.array([-9., -5.6, -2.2, 0., 2.2, 6.1, 10.]); XZ = C0 + S[:, None, None] * d_ + w[None, :, None] * n_
roads = [trimesh.Trimesh(mesh(x['name'])[1], mesh(x['name'])[3], process=False) for x in j['nodes'] if x.get('name', '').startswith('bg_roads_s')]; hs = [top(k_, XZ[..., 0].ravel(), XZ[..., 1].ravel()).reshape(XZ.shape[:2]) for k_ in [m, g] + roads]; h = np.fmax.reduce(hs[:1] + [np.where(np.isnan(hs[0]), x, np.nan) for x in hs[1:]]); print('boulevard, no paving under', int(np.isnan(hs[0]).sum()), 'of', h.size); ok = ~np.isnan(hs[0]); P = np.stack([XZ[..., 0], h + .07, XZ[..., 1]], -1)
mid = (S[1:] + S[:-1]) / 2; cr = (np.abs(mid[:, None] - sc[None]) < 5.3).any(1); wm = np.abs((w[1:] + w[:-1]) / 2) < 2.2; q4 = ok[:-1, :-1] & ok[1:, :-1] & ok[1:, 1:] & ok[:-1, 1:]
for k, on in dict(orange=cr[:, None] & np.ones(6, bool), red=~cr[:, None] & wm, grey=~cr[:, None] & ~wm).items():
    a_, b_, c_, d4 = [x[on & q4] for x in (P[:-1, :-1], P[1:, :-1], P[1:, 1:], P[:-1, 1:])]; T = np.concatenate([np.stack([a_, c_, b_], 1), np.stack([a_, d4, c_], 1)]); up = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])[:, 1]; T[up < 0] = T[up < 0][:, ::-1]; R[k] = np.concatenate([R[k], T]) if k in R else T
np.savez_compressed(os.path.join(HERE, 'work', 'ring.npz'), **R); print({k: len(v) for k, v in R.items()}, os.path.getsize(O) / 1e6)
