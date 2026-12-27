"""roof_sheets.py: roof_sheets.json off the overhead picture: for each sheet of the big roofs, front to back in a few pieces, whether it is darker (0), usual (1) or paler (2) than its roof.
    python roof_sheets.py [tile cache]"""
import json, os, sys
import numpy as np, cv2
H = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [H, os.path.dirname(H)]
import near_land as N, plan
from common import Roof
HALF, PX = 130., 4096; src = cv2.cvtColor(N.aerial(-33.8916, 151.2248, HALF, PX, sys.argv[1] if len(sys.argv) > 1 else 'D:/Temp/claude/gtiles20'), cv2.COLOR_BGR2GRAY).astype('f4'); C = plan.RC; f = [(0, 0)]
RF = dict(O=(Roof(C['O_front'], C['O_back'], f, f, n=900), None, 1.24, (0, .25, .55, .895, 1)), T=(Roof(C['T_front'], C['T_back'], f, f, n=900), 4.05 - 1.6125, 1.6125, (0, .15, .5, .86, 1)),
          W=(Roof(C['W_front'], C['W_back'], f, f, n=1800, s=(-2.2, C['W_front'].L - 2.05), b=(-2.2, C['W_back'].L + 3.8)), .6, 1.555, (0, .15, .45, .7, 1))); out = {}
for k, (r, s0, st, z) in RF.items():
    L = np.r_[0, np.cumsum(np.hypot(*np.diff(r.F, axis=0).T))]; n = round(L[-1] / st); S = np.linspace(0, L[-1], n + 1) if s0 is None else np.r_[0, np.arange(s0 % st, L[-1] - .3, st), L[-1]]; S = S[np.r_[True, np.diff(S) > .2]]; T = np.zeros((len(S) - 1, len(z) - 1))
    for i in range(len(S) - 1):
        for j in range(len(z) - 1):
            a = np.linspace(S[i] + .15 * st, S[i + 1] - .15 * st, 9); b = np.linspace(z[j] + .03, z[j + 1] - .03, 40); F, B = [np.c_[np.interp(a, L, X[:, 0]), np.interp(a, L, X[:, 1])] for X in (r.F, r.B)]; P = (F[:, None] + (B - F)[:, None] * b[None, :, None] + HALF) * PX / 2 / HALF; T[i, j] = np.median(cv2.remap(src, P[..., 0].astype('f4'), P[..., 1].astype('f4'), cv2.INTER_LINEAR))
    from scipy.ndimage import median_filter
    base = np.array([median_filter(T[:, j], 21, mode='nearest') for j in range(T.shape[1])]).T; q = T / base; K = np.where(q < .985, 0, np.where(q > 1.012, 2, 1)); out[k] = dict(s=[round(float(x), 2) for x in S], z=list(z), k=K.tolist()); print(k, len(S) - 1, 'sheets', [int((K == v).sum()) for v in range(3)], 'spread', q.std().round(3)); print('  ', ''.join(str(v) for v in K[:, 1]))
json.dump(out, open(os.path.join(H, 'roof_sheets.json'), 'w'), separators=(',', ':'))
