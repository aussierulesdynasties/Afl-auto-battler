"""far_tone.py LAT LON IN.glb OUT.glb NODE [--tone .72] : a far land painted by corner, brought to the real land's tone (far_land.py's own rule, for a backdrop
whose land has another name: Norwood's `land` had the Adelaide Hills at twice their real lightness, sand-coloured, and they are bush). LAT LON is the model's own origin."""
import argparse, os, shutil, sys
import cv2, numpy as np
from scipy.ndimage import distance_transform_edt
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE]
import near_land as N
from far_land import aerial, wet, recolour
q = argparse.ArgumentParser(); q.add_argument("lat", type=float); q.add_argument("lon", type=float); q.add_argument("src"); q.add_argument("out"); q.add_argument("node"); q.add_argument("--tone", type=float, default=.72); q.add_argument("--cache", default="D:/Temp/claude/gtiles20"); a = q.parse_args()
half = 16000; px = 3200; im = aerial(a, half, px, 14); w = wet(im); i = distance_transform_edt(w, return_distances=False, return_indices=True); c = N.lin(im[tuple(i)][..., ::-1].astype("f4") / 255); S = [cv2.GaussianBlur(c, (0, 0), s) for s in (4, 7, 20)]; mean = c[~w].mean(0)
def fn(P):
    r = np.hypot(P[:, 0], P[:, 2]); u = ((P[:, [2, 0]] + half) / 2 / half * px).clip(0, px - 1).astype(int); o = np.where((r < 5000)[:, None], S[0][u[:, 0], u[:, 1]], np.where((r < 10000)[:, None], S[1][u[:, 0], u[:, 1]], S[2][u[:, 0], u[:, 1]])); f = np.clip((r - 12500) / 3300, 0, 1)[:, None]; return (o * (1 - f) + mean * f) * a.tone
shutil.copyfile(a.src, a.out); recolour(a.out, a.node, fn)
