"""forecourt.py PART1.glb: what stands on the plaza east of Accor Stadium, for polish.py: work/forecourt.npz (27 Dec 2026). Needs trimesh (np_venv).
- masts: the 19 light masts of Olympic Boulevard, the middle of each one's top plate read off today's aerial (all 19 plates found), and the paving under its foot.
- poles: the field of painted poles south east of the bowl, each from its own shadow in the same aerial (work/poles.json: foot x, z and the shadow's length; a pole
  is its shadow over 1.11 high). Two aerial cuts were read, west and east of x 228; streaks found twice are one pole.
- blocks: the concrete blocks beside the southern mast, their corners read in backs_065 (camera solved)."""
import sys, os, json, struct
import numpy as np, trimesh
HERE = os.path.dirname(os.path.abspath(__file__))
b = open(sys.argv[1], 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]; R = np.load(os.path.join(HERE, 'work', 'ring.npz'))
def acc(i): a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; return np.frombuffer(B, {5126: '<f4', 5125: '<u4', 5123: '<u2'}[a['componentType']], a['count'] * {'SCALAR': 1, 'VEC3': 3}[a['type']], v.get('byteOffset', 0) + a.get('byteOffset', 0))
def V(name): p = j['meshes'][[x for x in j['nodes'] if x.get('name') == name][0]['mesh']]['primitives'][0]; return acc(p['attributes']['POSITION']).reshape(-1, 3)[acc(p['indices'])].reshape(-1, 3, 3).astype(float)
T = np.concatenate([V('bg_paved'), V('bg_near_ground'), R['fill'].astype(float)]); T = T[np.abs(T[..., [0, 2]]).max((1, 2)) < 700]; m = trimesh.Trimesh(T.reshape(-1, 3), np.arange(len(T) * 3).reshape(-1, 3), process=False)
def top(X, Z): X, Z = np.asarray(X, float), np.asarray(Z, float); y = np.full(len(X), np.nan); L, i, _ = m.ray.intersects_location(np.c_[X, np.full(len(X), 200.), Z], np.tile([0, -1., 0], (len(X), 1)), multiple_hits=False); y[i] = L[:, 1]; return y
M = np.array([(-77.5, -466.1), (-134., -459.), (-45.2, -416.4), (-101.7, -409.1), (-12.8, -366.8), (19.4, -317.1), (51.8, -267.5), (-4.7, -260.2), (84., -217.8), (27.5, -210.7), (116.2, -168.2), (148.6, -118.6), (180.9, -68.8), (213.1, -19.1), (277., 78.6), (222.2, 85.9), (245.7, 30.6), (189.1, 37.9), (-109.1, -515.)])
M = np.c_[M, top(M[:, 0] - .9, M[:, 1] + 7.)]; print('masts', M.round(1).tolist())
w, e = [np.array(a, float) for a in json.load(open(os.path.join(HERE, 'work', 'poles.json')))][::-1]; P = np.concatenate([w[w[:, 0] < 228], e[e[:, 0] >= 228]]); P = P[(P[:, 2] >= 1.2)]; d = np.array([np.cos(np.radians(20.8)), np.sin(np.radians(20.8))]); q = P[:, :2] @ np.stack([d, [-d[1], d[0]]], 1)      # along the shadows, across them
keep = []
for i in np.argsort(q[:, 0]):      # the west end of a streak is the pole's foot; what lies on along the same streak is the same pole
    if not any(abs(q[i, 1] - q[k, 1]) < .34 and q[i, 0] - q[k, 0] < min(P[k, 2], 3.2) for k in keep): keep.append(i)
P = P[keep]; P = P[~((P[:, 0] > 216.6) & (P[:, 0] < 238.5) & (P[:, 1] > 75.5) & (P[:, 1] < 93))]; P = P[np.hypot(P[:, 0] - 193.6, P[:, 1] - 80.7) > 5.6]; h = np.clip(P[:, 2] / 1.11, 1.9, 6.6); S = np.array([(182., 71.2), (178.4, 72.), (180.7, 73.1), (178.2, 73.8), (182., 72.5), (181.5, 75.9), (183.7, 75.4), (177.8, 76.4), (181., 78.1), (183.1, 78.7), (179., 81.3), (179.2, 83.5), (174.3, 77.2), (176.1, 73.7), (173.1, 72.9), (173., 74.5), (172.6, 83.), (171.3, 74.7), (170.1, 73.4), (173.8, 85.2)])      # those in the bowl's shade that morning, by their pale tops: no shadow to measure, so the others' middling heights
P = np.r_[P[:, :2], S]; y = top(P[:, 0], P[:, 1]); d = np.hypot(P[:, 0] - 268.7, P[:, 1] - 116.6)      # heights: the shadows run into each other, so from backs_065 (eye 268.7, 3.3, 116.6, solved): all their tops lie within ten pixels of one line, .021 above the level of the eye
h = np.clip(3.3 + d * .021 + np.random.default_rng(5).normal(0, .36, len(d)) - y, 2.6, 6.); P = np.c_[P[:, 0], y, P[:, 1], h]; P = P[~np.isnan(P[:, 1])]; print('poles', len(P), 'high', np.percentile(h, [5, 25, 50, 75, 95]).round(1), 'ground', P[:, 1].min().round(1), P[:, 1].max().round(1), 'nearest two', np.percentile(np.sort(np.hypot(P[:, None, 0] - P[None, :, 0], P[:, None, 2] - P[None, :, 2]), 1)[:, 1], [1, 10, 50]).round(2))
C = np.array([(231.5, 110.3), (232.5, 109.1), (233.2, 107.9), (234.3, 106.6), (235.1, 105.3), (235.4, 104.), (236.3, 102.8), (236.9, 101.5), (238., 100.2), (238.6, 98.9), (229.6, 108.6), (230.9, 106.2), (232., 104.2), (233.4, 101.4), (234.9, 99.2)])      # a front row of ten, a looser one behind it (backs_072)
np.savez_compressed(os.path.join(HERE, 'work', 'forecourt.npz'), masts=M, poles=P, blocks=np.c_[C[:, 0], top(C[:, 0], C[:, 1]), C[:, 1]], tent=np.r_[193.6, top([193.6], [80.7])[0], 80.7])
