"""roof_tones.py SLUG LAT LON [--half 1024] [--cache DIR] : each of the map's houses takes the tone of the real roof under it (assets/grounds/SLUG/buildings.bin -> roofs.bin).
The aerial is measured, one tone a roof, never copied. The game reads roofs.bin as linear light and a sunlit roof films at FILM times its paint (measured on the Gabba, 26 Dec), so the
tone is stored that much darker: without it every pale town burnt out to white. An aerial with a blue haze is brought back to grey first: iron roofs, most of a town, have no colour."""
import argparse, os, sys
import cv2, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import near_land as N
FILM = 2.1; W = np.array([.2126, .7152, .0722]); lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
a = argparse.ArgumentParser(); a.add_argument("slug"); a.add_argument("lat", type=float); a.add_argument("lon", type=float); a.add_argument("--half", type=float, default=1024); a.add_argument("--cache", default="near_cache"); a = a.parse_args()
D = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "grounds", a.slug); B = np.fromfile(os.path.join(D, "buildings.bin"), "<f4"); i = 0; R = []
while i < len(B): n = int(B[i]); assert n > 0; R.append(B[i + 2:i + 2 + 2 * n].reshape(-1, 2)); i += 2 + 2 * n
px = int(a.half * 4); N.SRC["g"] = (18, N.SRC["g"][1]); im = N.aerial(a.lat, a.lon, a.half, px, a.cache); s = px / 2 / a.half; L = lin(im[..., ::-1].astype("f4") / 255); T = np.full((len(R), 3), np.nan)
for k, P in enumerate(R):
    q = (P + a.half) * s; x0, y0 = np.floor(q.min(0)).astype(int) - 1; x1, y1 = np.ceil(q.max(0)).astype(int) + 2
    if x0 < 0 or y0 < 0 or x1 > px or y1 > px: continue
    M = np.zeros((y1 - y0, x1 - x0), "u1"); cv2.fillPoly(M, [(q - (x0, y0)).round().astype("i4")], 1); E = cv2.erode(M, np.ones((3, 3), "u1")); M = E if E.sum() > 12 else M; c = L[y0:y1, x0:x1][M > 0]; l = c @ W
    if len(c) < 6: continue
    lo, hi = np.percentile(l, [40, 88]); T[k] = np.median(c[(l >= lo) & (l <= hi)], 0)      # the upper middle: clear of the trees over the eaves, their shade and the glints
ok = ~np.isnan(T[:, 0]); l = T @ W; m = np.median(T[ok] / l[ok, None], 0); print(a.slug, len(R), "roofs,", ok.sum(), "seen; haze", m.round(3)); T /= m; T *= (l / np.maximum(T @ W, 1e-5))[:, None]
r = np.random.default_rng(3); T[~ok] = T[ok][r.integers(0, ok.sum(), (~ok).sum())]; o = np.clip(T, .02, .82) / FILM; o.astype("<f4").tofile(os.path.join(D, "roofs.bin")); print("lightness 10, 50, 90 %:", np.percentile(o @ W * FILM, [10, 50, 90]).round(3))
