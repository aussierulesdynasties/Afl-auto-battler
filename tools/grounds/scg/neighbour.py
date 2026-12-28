"""Allianz Stadium's roof as it stands now (opened 2022): the white shell traced off the overhead photo, low round its outer edge and rising to the four corners of the opening, the
open white truss round the opening. allianz.py had a flat ring 33.7 m high at its outer edge, so its wall stood over the Members' Pavilion where the photos of 2022 on show sky
(from the south-east wing at field level the shell clears the bronze stair tower by a sliver only: photos w_04 and w_09, .9 degrees lower than the ring).

    neighbour.py SRC.glb OUT.glb      SRC = the file allianz.py wrote (its wall, floors, bowl and pitch are kept)
"""
import sys, os, json, math, struct, numpy as np; sys.path[:0] = [os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')]
from glbkit import box, beam
UP = np.array([0., 1., 0.]); C = np.array([25.7, -274.]); LEAN = np.array([.088, .244]); HO, HI = 28.8, 36.7
# the overhead: the shell's outer edge and the opening, x and z as they lie in the picture (it leans with height)
OUTER = np.array([(0, -381), (20, -381.5), (40, -380), (60, -376), (80, -367), (100, -353), (115, -335), (124, -318), (129, -300), (129.5, -280), (127, -260), (123, -240), (117, -220), (109, -200), (101, -183), (90, -171), (77, -163.5), (60, -158.5), (40, -157), (20, -158.5), (0, -162), (-20, -167.5), (-40, -175.5), (-55, -185), (-67, -198), (-75, -212), (-79, -230), (-78.5, -250), (-76, -270), (-72, -290), (-67, -310), (-60, -330), (-50, -347), (-38, -360), (-22, -371), (-10, -377.5)], float)
INNER = [[(3, -343), (25, -340.5), (46, -335), (68, -327.5), (87, -319)], [(87, -319), (87.5, -297), (86, -275), (81, -250), (73.5, -227), (62, -206), (49, -190)], [(49, -190), (28, -192.5), (7, -197), (-14, -204), (-35, -213)], [(-35, -213), (-35.5, -235), (-33, -258), (-27.5, -282), (-19, -305), (-8.5, -326), (3, -343)]]
FACE = [np.array(q, float) for q in ([(3.5, -338), (82, -318)], [(82, -318), (44, -192.5)], [(44, -192.5), (-29, -211.)], [(-29, -211.), (3.5, -338)])]        # the truss's edge over the pitch


def v3(p, y): p = np.atleast_2d(p); return np.c_[p[:, 0], np.broadcast_to(y, len(p)), p[:, 1]]
def quads(a, b, c, d): return np.concatenate([np.stack([a, b, c], 1), np.stack([a, c, d], 1)])


def at(P, ang):
    """The closed outline P at these bearings from the middle."""
    r = P - C; a = np.arctan2(r[:, 1], r[:, 0]); o = np.argsort(a); a, r = a[o], r[o]; a = np.r_[a[-1] - 2 * math.pi, a, a[0] + 2 * math.pi]; r = np.r_[r[-1:], r, r[:1]]; q = np.searchsorted(a, ang).clip(1, len(a) - 1); p0, p1 = r[q - 1], r[q]; d = np.c_[np.cos(ang), np.sin(ang)]; e = p1 - p0
    return C + d * ((p0[:, 0] * e[:, 1] - p0[:, 1] * e[:, 0]) / (d[:, 0] * e[:, 1] - d[:, 1] * e[:, 0]))[:, None]


def dense(P, n, closed):
    from scipy.interpolate import CubicSpline
    P = np.r_[P, P[:1]] if closed else P; s = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; return CubicSpline(s, P, bc_type='periodic' if closed else 'natural')(np.linspace(0, s[-1], n + 1))[:-1]


def rise(t): return HO + (HI - HO) * (1 - (1 - t) ** 3.3)


def shell():
    """-> {paint: triangles}"""
    out = dense(OUTER, 144, 1) - LEAN * HO; inn = np.concatenate([dense(np.array(q), 14, 0) for q in INNER]) - LEAN * HI; k = np.array([np.arctan2(*(q[0] - LEAN * HI - C)[::-1]) for q in map(np.array, INNER)])
    a = np.sort(np.r_[np.linspace(-math.pi, math.pi, 145)[:-1], k]); A, B = at(out, a), at(inn, a); T = [0, .12, .3, .52, .76, 1.]; R = [v3(A + (B - A) * t, rise(t)) for t in T]; n = lambda P: np.roll(P, -1, 0); G = dict(roof=[], under=[], rib=[], glass=[])
    for p, q in zip(R[:-1], R[1:]): G['roof'].append(quads(p, n(p), n(q), q)); G['under'].append(quads(p - UP * .7, n(p) - UP * .7, n(q) - UP * .7, q - UP * .7))
    for p in (R[0], R[-1]): G['roof'].append(quads(p, n(p), n(p) - UP * .7, p - UP * .7))
    # the truss: two chords, posts and diagonals, its inner edge over the pitch
    for q, f in zip(INNER, FACE):
        e = np.r_[dense(np.array(q, float), 11, 0), [q[-1]]]; L = len(e) - 1; g = f[0] + (f[1] - f[0]) * np.linspace(0, 1, L + 1)[:, None]
        P, Q = v3(e - LEAN * HI, HI - .4), v3(g - LEAN * HI, HI - 1.2); b = lambda x, y, w: G['rib'].append(beam(x, y, w, w).reshape(-1, 3, 3))
        for i in range(L): b(P[i], P[i + 1], .5); b(Q[i], Q[i + 1], .6); b(Q[i], P[i + 1], .28); b((Q[i] + Q[i + 1]) / 2, P[i + 1], .28); b(P[i], Q[i], .3)
    # the two joints across the shell, north-west and south-east
    for p, q in (((-47., -348.), (-13., -316.)), ((102., -182.), (65., -209.))):
        s = np.linspace(.02, .98, 9); p, q = np.array(p) - LEAN * HO, np.array(q) - LEAN * HI; X = v3(p + (q - p) * s[:, None], rise(s) + .12); w = np.cross((X[-1] - X[0]) / np.linalg.norm(X[-1] - X[0]), UP) * .35; G['glass'].append(quads(X[:-1] - w, X[1:] - w, X[1:] + w, X[:-1] + w))
    return {m: np.concatenate(v) for m, v in G.items()}


def stand_in(src, tmp):
    """The outer wall, its fins, glass and the upper tier brought under the roof's own edge: the wall followed a map outline that takes in the plaza, so it stood up to 14 m outside the roof on the SCG's side,
    over the paving the overhead shows between the two grounds. The lower bowl and the pitch stay; from the bowl's back outward everything is moved along its bearing from the middle."""
    from glbkit import Kit
    K = Kit(src); ring = lambda m, f: (lambda V: V[np.unique(V.round(2), axis=0, return_index=True)[1]])(np.concatenate([p.V.reshape(-1, 3) for p in K.prims if p.mat == m and f(p.V)])[:, [0, 2]])
    W = ring('allianz_wall', lambda V: True); B = ring('allianz_slab', lambda V: True); out = dense(OUTER, 144, 1) - LEAN * HO; R = lambda P, a: np.hypot(*(at(P, a) - C).T)
    def fn(V):
        d = V[:, [0, 2]] - C; r = np.hypot(*d.T); a = np.arctan2(d[:, 1], d[:, 0]); r0, r1, r2 = R(B, a), R(W, a), R(out, a) - 1.3; k = np.where(r > r0, (r0 + (r - r0) * (r2 - r0) / (r1 - r0)) / np.maximum(r, 1e-6), 1.); V[:, [0, 2]] = C + d * k[:, None]; return V
    K.bend('', '', fn); K.save(tmp)


def build(src, out):
    stand_in(src, out + '.tmp'); src = out + '.tmp'
    b = open(src, 'rb').read(); n = struct.unpack_from('<I', b, 12)[0]; j = json.loads(b[20:20 + n]); raw = bytearray(b[28 + n:]); G = shell(); mats = [m['name'] for m in j['materials']]
    j['materials'][mats.index('allianz_roof')]['pbrMetallicRoughness'].update(baseColorFactor=[.462, .491, .552, 1.], roughnessFactor=1.)      # the same pale silver as the SCG's own sheets: the overhead shows the two roofs alike; .84 filmed flat white
    def put(a, comp, typ, tgt):
        while len(raw) % 4: raw.append(0)
        j['bufferViews'].append(dict(buffer=0, byteOffset=len(raw), byteLength=a.nbytes, target=tgt)); d = dict(bufferView=len(j['bufferViews']) - 1, componentType=comp, count=len(a) if typ != 'SCALAR' else a.size, type=typ); raw.extend(a.tobytes())
        if typ == 'VEC3': d.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        j['accessors'].append(d); return len(j['accessors']) - 1
    def prim(T, m):
        T = T.astype('<f4'); N = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); l = np.linalg.norm(N, axis=1); T, N = T[l > 1e-6], (N / np.maximum(l, 1e-9)[:, None])[l > 1e-6]
        if m == 'roof': f = N[:, 1] < -.02; T[f] = T[f][:, ::-1]; N[f] *= -1; o = T.mean(1)[:, [0, 2]] - C; g = (np.abs(N[:, 1]) <= .02) & ((N[:, [0, 2]] * o).sum(1) < 0); T[g] = T[g][:, ::-1]; N[g] *= -1
        if m == 'under': f = N[:, 1] > 0; T[f] = T[f][:, ::-1]; N[f] *= -1
        if m == 'glass': f = N[:, 1] < 0; T[f] = T[f][:, ::-1]; N[f] *= -1
        return dict(attributes=dict(POSITION=put(T.reshape(-1, 3), 5126, 'VEC3', 34962), NORMAL=put(np.repeat(N, 3, 0).astype('<f4'), 5126, 'VEC3', 34962)), indices=put(np.arange(3 * len(T), dtype='<u4'), 5125, 'SCALAR', 34963), material=mats.index('allianz_' + m), mode=4)
    top = lambda p: j['accessors'][p['attributes']['POSITION']]['max'][1]; keep = []
    for i, m in enumerate(j['meshes']):
        old = m['primitives']; m['primitives'] = [p for p in old if not (mats[p['material']] in ('allianz_roof', 'allianz_rib', 'allianz_clear') or (mats[p['material']] == 'allianz_under' and top(p) > 20))]; keep.append(len(m['primitives']))
    e = next(i for i, k in enumerate(keep) if not k); j['meshes'][e]['primitives'] = [prim(T, m) for m, T in G.items()]; dead = {i for i, m in enumerate(j['meshes']) if not m['primitives']}
    for x in j['nodes']:
        if x.get('mesh') in dead: del x['mesh']
    new = {o: k for k, o in enumerate(i for i in range(len(j['meshes'])) if i not in dead)}; j['meshes'] = [m for i, m in enumerate(j['meshes']) if i not in dead]
    for x in j['nodes']:
        if 'mesh' in x: x['mesh'] = new[x['mesh']]
    while len(raw) % 4: raw.append(0)
    j['buffers'][0]['byteLength'] = len(raw); t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
    open(out, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(raw)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(raw), b'BIN\0') + bytes(raw)); os.remove(src); print('allianz.glb', {m: len(T) for m, T in G.items()})


if __name__ == '__main__': build(*sys.argv[1:3])
