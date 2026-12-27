"""The land's close-up grain (assets/oval3d/turf/land_detail.png), made from numbers, no photo: a map at 0.7 to 1 m a pixel reads as a
smear of colour from the street. Four grains in one tiling 512 px picture, 0.5 = leave the map's colour as it is:
red grass clumps, green asphalt's stones and old patches, blue pavers with their joints, alpha broad soft patches.
Drawn by scripts/ui/match/land_detail.gdshader.    python tools/grounds/land_detail.py"""
import os
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(11)


def noise(beta, lo=0.0, hi=1e9):
    """tiling noise: every wave from lo to hi cycles a tile, weaker the finer it is"""
    f = np.fft.fftfreq(N) * N; r = np.hypot(f[:, None], f[None]); a = np.where((r >= max(lo, 1)) & (r <= hi), np.maximum(r, 1) ** -beta, 0)
    x = np.fft.ifft2(np.fft.fft2(rng.normal(size=(N, N))) * a).real; return x / x.std()


grass = .09 * noise(.6, 12, 200) + .07 * noise(1.0, 3, 24)
road = .035 * noise(.1, 60, 256) + .03 * noise(1.2, 2, 14); st = rng.random((N, N)); road += np.where(st > .985, .12, 0) - np.where(st < .012, .1, 0)
# pavers in running bond: 16 courses of 8 to a tile
y, x = np.mgrid[0:N, 0:N]; c = y // 32; xx = (x + (c % 2) * 32) % N; p = xx // 64; tone = rng.normal(0, .045, (16, 8))[c, p]
jy, jx = np.minimum(y % 32, 31 - y % 32), np.minimum(xx % 64, 63 - xx % 64); j = np.minimum(jx, jy); pave = tone + .03 * noise(.3, 30, 256) - np.where(j < 1, .16, np.where(j < 2, .05, 0))
broad = .10 * noise(1.4, 1, 20)
im = np.stack([grass, road, pave, broad], -1); im -= im.mean((0, 1)); out = np.clip((.5 + im) * 255, 0, 255).astype(np.uint8)
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "oval3d", "turf", "land_detail.png"); Image.fromarray(out, "RGBA").save(p); print(p, os.path.getsize(p) >> 10, "KB")
