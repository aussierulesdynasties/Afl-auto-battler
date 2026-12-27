# The MCG's outside wall from the north-east glass box round by Gates 4, 5, 6 and 7 to the city end (bearings 52-248):
# the pictures south_wall.py lays on it. Every edge below is read off Google Earth captures of January 2026 laid flat on
# the measured walls (Gate 7's front against its wall lamps: 5 cm), in metres; the colours and the frames are the ground
# photos' (Gates 5, 6 and 7, 2023-2025). u runs left to right as seen from outside, z up from the plaza. No photo pixels.
# Run it, then wallcols.py.
import json
import os

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tex') + '/'
R = np.random.default_rng(48)
CONC, PALE, STAIN, JOINT = (131, 128, 121), (143, 141, 135), (112, 107, 99), (106, 103, 97)
DARK, PANE, PANE2, BLACK = (24, 29, 36), (47, 58, 67), (62, 76, 86), (17, 18, 21)
TEAL, TEAL_D, LEAD = (44, 98, 108), (34, 74, 84), (72, 76, 80)
DONE = {}


class Pic:
    def __init__(s, w, h, col, ppm, z0=0.0, noise=1.6):
        s.w, s.h, s.p, s.z0 = w, h, ppm, z0
        s.W, s.H = int(round(w * ppm)), int(round(h * ppm))
        s.a = np.ones((s.H, s.W, 3)) * np.array(col, float) + R.normal(0, noise, (s.H, s.W, 1))

    def _ix(s, u0, u1, z0, z1):
        x0, x1 = (int(round(u * s.p)) for u in (u0, u1))
        y0, y1 = (s.H - int(round((z - s.z0) * s.p)) for z in (z1, z0))
        if x1 == x0: x1 += 1
        if y1 == y0: y1 += 1
        return max(0, y0), max(0, y1), max(0, x0), max(0, x1)

    def rect(s, u0, u1, z0, z1, col, noise=1.0):
        y0, y1, x0, x1 = s._ix(u0, u1, z0, z1)
        q = s.a[y0:y1, x0:x1]; q[:] = np.array(col, float) + R.normal(0, noise, q.shape[:2] + (1,))

    def shade(s, u0, u1, z0, z1, k):
        y0, y1, x0, x1 = s._ix(u0, u1, z0, z1); s.a[y0:y1, x0:x1] *= k

    def disc(s, u, z, d, col, rim=None):
        yy, xx = np.mgrid[0:s.H, 0:s.W]; r = np.hypot((xx + .5) / s.p - u, s.z0 + (s.H - yy - .5) / s.p - z)
        if rim is not None: s.a[r < d / 2 + 0.1] = rim
        s.a[r < d / 2] = col

    def slope(s, u0, za, u1, zb, t, col, every=None, col2=None, w=0.62):
        """a strip t high whose top runs from za at u0 to zb at u1; every: a window col2 that often along it"""
        xs = np.arange(int(round(u0 * s.p)), min(s.W, int(round(u1 * s.p))))
        for x in xs:
            u = (x + .5) / s.p; z = za + (zb - za) * (u - u0) / (u1 - u0)
            y0, y1, _, _ = s._ix(u, u, z - t, z)
            s.a[y0:y1, x] = col if every is None or ((u - u0) / every) % 1.0 > w / every else col2

    def weather(s, z_top, n, k=0.9, depth=2.2):
        """rain runs down from a concrete edge (the photos' weathered concrete): soft, narrow, uneven"""
        for _ in range(n):
            u = R.uniform(0, s.w); w = R.uniform(0.08, 0.3); d = R.uniform(0.3, 1.0) * depth
            y0, y1, x0, x1 = s._ix(u, u + w, z_top - d, z_top)
            f = np.linspace(k, 1.0, max(1, y1 - y0))[:, None, None]; s.a[y0:y1, x0:x1] *= f

    def glaze(s, u0, u1, z0, z1, nx, nz, frame=TEAL, fw=0.09, pane=PANE, lit=0.25, every_wide=None):
        """a framed window wall: nx by nz panes, some a shade lighter (the photos' sky in them)"""
        s.rect(u0, u1, z0, z1, pane)
        for i in range(nx):
            for j in range(nz):
                a, c = u0 + (u1 - u0) * i / nx, u0 + (u1 - u0) * (i + 1) / nx
                e, g = z0 + (z1 - z0) * j / nz, z0 + (z1 - z0) * (j + 1) / nz
                t = R.uniform(); s.rect(a, c, e, g, tuple(np.array(pane) * (0.8 + 0.35 * t)) if t > lit else tuple(np.array(pane) * 0.68))
        for i in range(nx + 1):
            u = u0 + (u1 - u0) * i / nx; k = 1.6 if every_wide and i % every_wide == 0 else 1.0
            s.rect(u - fw * k / 2, u + fw * k / 2, z0, z1, frame)
        for j in range(nz + 1):
            z = z0 + (z1 - z0) * j / nz; s.rect(u0, u1, z - fw / 2, z + fw / 2, frame)

    def save(s, name, tile=None):
        Image.fromarray(np.clip(s.a, 0, 255).astype(np.uint8)).save(OUT + name + '.png')
        DONE[name] = list(tile or (s.w, s.h)); print(name, s.W, s.H)


# ---- the three corner blocks' fronts: 49.5 m, two walls folded in at 24.4 (0-24.4 and 24.4-49.5), four floors of ramp
# windows that fall 0.4 m in 5 from one end to the other, wide dark landings at both ends, a slim window stack in the fold
t = Pic(49.5, 19.5, CONC, 32)
for u in np.concatenate([np.arange(3.8, 23.4, 2.45), np.arange(25.6, 45.6, 2.45)]): t.rect(u - 0.03, u + 0.03, 0, 19.5, JOINT)
for z in (15.9, 11.75, 7.6, 3.5): t.rect(0, 3.5, z + 0.35, z + 0.41, JOINT); t.rect(45.3, 49.5, z + 0.35, z + 0.41, JOINT)
t.weather(19.5, 70, 0.9)
for k in range(5):
    d = 4.15 * k
    if k < 4:
        t.slope(3.7, 17.75 - d, 23.2, 16.15 - d, 0.55, LEAD, 1.24, BLACK)
        t.slope(25.6, 15.85 - d, 45.2, 13.95 - d, 0.55, LEAD, 1.24, BLACK)
        t.slope(3.7, 17.2 - d, 23.2, 15.6 - d, 0.07, PALE); t.slope(25.6, 15.3 - d, 45.2, 13.4 - d, 0.07, PALE)
    if k < 4:
        t.rect(23.25, 24.25, 14.75 - d, 16.75 - d, BLACK); t.rect(24.6, 25.5, 14.65 - d, 16.65 - d, BLACK)
t.rect(23.6, 24.1, 0, 17.0, (120, 118, 112)); t.rect(24.1, 24.4, 0, 17.2, PALE); t.rect(24.4, 24.75, 0, 17.2, DARK)
for k in range(4): t.rect(23.25, 24.1, 14.75 - 4.15 * k, 16.75 - 4.15 * k, BLACK)
for z0, z1 in ((12.3, 14.45), (8.15, 10.3), (4.0, 6.15), (0.75, 2.55)):   # the open landings' edges (south_wall.OPEN)
    for a, b in ((0, 3.55), (45.95, 49.5)): t.rect(a, b, z0 - 0.25, z0, PALE); t.rect(a, b, z1, z1 + 0.1, PALE)
for u, z in ((1.6, 17.9), (47.4, 18.1)): t.disc(u, z, 1.0, PANE, PALE)
t.rect(0, 49.5, 0, 0.6, STAIN)
t.save('sth_blk')
# ---- their short ends, front corner at u 0: three dark floors, two round windows over them, a small square one behind;
# A has a tall dark slot between (the ends by Gates 4 and 5), B none
for nm, slot in (('sth_enda', True), ('sth_endb', False)):
    t = Pic(13.5, 19.5, CONC, 24); t.weather(19.5, 26, 0.9)
    for z0, z1 in ((12.3, 14.45), (8.15, 10.3), (4.0, 6.15), (0.75, 2.55)): t.rect(0, 8.5, z0 - 0.28, z0, PALE); t.rect(0, 8.5, z1, z1 + 0.12, PALE)
    for u in (2.1, 6.1): t.disc(u, 17.3, 0.95, DARK, PALE)
    if slot: t.rect(8.2, 9.1, 7.2, 18.9, DARK)
    t.rect(9.95, 11.5, 13.4, 14.9, PANE); t.rect(9.95, 11.5, 14.1, 14.18, TEAL)
    t.rect(9.55, 9.62, 0, 19.5, JOINT); t.save(nm)
# ---- the gate towers: front 5.3 m, flank 3.3 m of the front block, and the taller block behind (plain, three round windows)
FL = ((14.7, 17.1), (11.05, 13.45), (7.5, 9.85))
def tower(w, name, front):
    t = Pic(w, 18.2, CONC, 40); t.weather(17.9, int(w * 8), 0.86, 0.8); t.rect(0, w, 17.8, 18.2, PALE)
    for z0, z1 in FL:
        t.glaze(0, w, z0, z1, 8 if front else 5, 3, BLACK, 0.06, PANE, 0.45)
        t.rect(0, w, z0 - 0.42, z0, PALE); t.rect(0, w, z0 - 0.55, z0 - 0.42, STAIN); t.rect(0, w, z1, z1 + 0.1, PALE)
        if front: t.rect(w / 2 - 0.22, w / 2 + 0.22, z0, z1, BLACK)                             # the dark post between the halves
        y = z0 - 0.55; t.weather(y, int(w * 5), 0.86, 1.0)
    if front:
        t.rect(w / 2 - 0.62, w / 2 + 0.62, 4.75, 6.05, TEAL); t.rect(w / 2 - 0.52, w / 2 + 0.52, 4.85, 5.95, PANE2)
        for u in (0.9, w - 1.17): t.disc(u, 5.35, 0.42, BLACK)                             # the flagpoles' brackets
        t.rect(0.35, w - 0.35, 0, 3.6, (30, 33, 40)); t.rect(0, w, 0, 0.9, CONC)            # under the name slab (gates.py's): dark, a post each side
    else: t.rect(0, w, 3.1, 3.75, PALE); t.rect(0, w, 0, 0.5, STAIN)
    t.save(name)
tower(5.3, 'sth_twf', True); tower(3.3, 'sth_tws', False)
for nm, dots in (('sth_twp', False), ('sth_twr', True)):
    t = Pic(8.0, 19.8, CONC, 24); t.weather(19.8, 26, 0.88)
    for z in (3.9, 7.4, 10.9, 14.4, 17.9): t.rect(0, 8, z - 0.025, z + 0.025, JOINT)
    for u in (2.65, 5.3): t.rect(u - 0.025, u + 0.025, 0, 19.8, JOINT)
    if dots:
        for z in (14.3, 11.2, 8.2): t.disc(1.4, z, 0.7, DARK, PALE)
    t.rect(0, 8, 0, 0.5, STAIN); t.save(nm)
# ---- the concourse wall behind and between the gate towers, z measured down from its top (16.2 m)
def recess(name, bands, w=12.4):
    t = Pic(w, 16.2, CONC, 32)
    for k, (d0, d1, kind, nx, nz) in enumerate(bands):
        z1, z0 = 16.2 - d0, 16.2 - d1
        if kind == 'c': t.rect(0, w, z0, z1, CONC if k else PALE); t.weather(z1, 30, 0.86, z1 - z0); t.rect(0, w, z0, z0 + 0.1, STAIN)
        else: t.glaze(0, w, z0, z1, nx, nz, TEAL, 0.09, PANE if kind == 'g' else PANE2, 0.3, 2)
    t.save(name)
recess('sth_rec', ((0, 1.3, 'c', 0, 0), (1.3, 4.2, 'g', 8, 4), (4.2, 5.45, 'c', 0, 0), (5.45, 10.0, 'g', 8, 5), (10.0, 11.1, 'c', 0, 0), (11.1, 16.2, 'g', 8, 4)))
recess('sth_rec4', ((0, 0.8, 'g', 8, 1), (0.8, 3.1, 'c', 0, 0), (3.1, 5.4, 'g', 8, 3), (5.4, 7.4, 'c', 0, 0), (7.4, 12.1, 'l', 6, 3), (12.1, 16.2, 'g', 8, 3)))
# ---- the wall between the glass box and Gate 4 (16.5 m, top 19): its two window floors read pale in the captures
t = Pic(16.5, 19.0, CONC, 24)
t.rect(0, 16.5, 17.3, 19.0, PALE); t.weather(17.6, 24, 0.9)
t.glaze(0, 16.5, 14.0, 17.3, 8, 3, (118, 128, 132), 0.1, (92, 104, 110), 0.08, 2)
t.rect(0, 16.5, 12.0, 14.0, PALE); t.glaze(0, 16.5, 6.6, 12.0, 8, 4, (118, 128, 132), 0.1, (92, 104, 110), 0.08, 2)
t.rect(0, 16.5, 4.75, 6.6, PALE); t.rect(0, 16.5, 4.4, 4.75, BLACK); t.rect(0, 16.5, 0.6, 4.4, CONC); t.rect(0, 16.5, 0, 0.6, STAIN)
t.save('sth_new')
# ---- Gate 7 to the city end, 48.5 m unrolled (0 = the city end): floors of glass and grey panel between three pale bands
t = Pic(48.5, 17.0, (70, 78, 84), 24)
def band(t, zf, d, col): # a pale band whose top follows zf(u), d deep
    for x in range(t.W):
        u = (x + .5) / t.p; y0, y1, _, _ = t._ix(u, u, zf(u) - d, zf(u)); t.a[y0:y1, x] = np.array(col, float) + R.normal(0, 1.2)
bow = lambda u: 0.0   # (the wall's steps are built, so its bands are straight)
GR, PN = (88, 96, 101), (52, 62, 70)
t.rect(0, 13, 12.3, 15.2, PN)
for z in np.arange(12.6, 15.1, 0.62): t.rect(0, 13, z, z + 0.25, DARK)
t.rect(0, 13, 6.4, 11.0, (74, 82, 86)); t.rect(3.0, 5.2, 10.0, 10.5, PALE); t.rect(9.3, 11.3, 10.0, 10.5, PALE)
t.rect(0, 13, 1.7, 5.2, (76, 84, 88)); t.rect(3.1, 5.0, 3.8, 4.4, PALE); t.rect(0, 13, 1.2, 1.7, PALE)
t.rect(14.2, 22.4, 12.3, 15.4, (98, 104, 106)); t.rect(14.2, 22.4, 6.5, 11.5, (90, 97, 100)); t.rect(16.5, 20.1, 8.2, 8.7, DARK)
t.glaze(22.4, 39.2, 12.4, 15.2, 13, 4, TEAL_D, 0.12, PN, 0.6, 2); t.glaze(40.2, 48.5, 12.4, 15.2, 6, 4, TEAL_D, 0.12, PN, 0.6, 2)
t.rect(22.4, 33.8, 9.5, 11.5, GR); t.glaze(22.4, 33.6, 6.8, 9.5, 9, 4, TEAL_D, 0.12, PN, 0.6, 2)
t.rect(33.9, 39.2, 6.5, 11.4, (58, 67, 74)); t.rect(40.2, 48.5, 6.5, 11.4, (58, 67, 74))
t.glaze(13.2, 48.5, 1.2, 5.5, 26, 5, TEAL_D, 0.12, PN, 0.5, 2)
for zf, d in ((lambda u: 16.2 + bow(u) * 0.3 + 0.012 * u, 1.1), (lambda u: 12.1 + bow(u) + 0.006 * u, 1.05), (lambda u: 6.2 + bow(u) * 0.8 + 0.008 * u, 0.95)): band(t, zf, d, PALE)
t.weather(15.4, 60, 0.9, 0.8)
t.rect(12.95, 14.25, 5.3, 15.6, (124, 134, 138)); t.rect(39.4, 40.0, 6.5, 11.2, (124, 134, 138)); t.rect(26.5, 26.85, 5.3, 12.4, BLACK)
t.rect(0, 48.5, 16.25, 17.0, PALE); t.rect(0, 48.5, 0, 1.2, STAIN); t.rect(0, 0.25, 0, 17, STAIN)
t.save('sth_sw')
# ---- the city end under the big screen, 28.5 m (0 = its far end): pale concrete, a white panel, a window grid, slots in pairs
t = Pic(28.5, 24.0, (122, 121, 117), 24)
t.rect(0, 28.5, 23.2, 24.0, (34, 40, 48)); t.weather(23.2, 60, 0.92, 3.0)
for u in (11.5, 20.4, 24.3): t.rect(u - 0.03, u + 0.03, 5.2, 23.2, JOINT)
t.rect(0, 9.9, 19.45, 23.15, (172, 172, 170)); t.rect(9.9, 10.9, 19.45, 23.15, (154, 154, 152)); t.rect(0, 10.6, 18.95, 19.45, DARK)
t.rect(9.9, 11.5, 19.2, 20.8, (70, 76, 80))
for z0, z1 in ((13.7, 16.5), (9.0, 12.2), (5.2, 5.5)): t.rect(0, 9.1, z0, z1, (46, 52, 60))
for u in (0.0, 3.5, 6.8): t.rect(u, u + 0.75, 5.2, 18.6, (52, 58, 66))
t.rect(0, 9.1, 13.65, 13.85, LEAD); t.rect(4.2, 6.7, 5.6, 9.0, (104, 116, 116)); t.rect(0.8, 3.5, 5.6, 9.0, (100, 112, 112))
for u in (10.1, 11.0): t.rect(u, u + 0.45, 13.6, 16.6, (66, 72, 78))
for z in (16.8, 12.4, 8.0): t.rect(17.75, 18.35, z, z + 2.05, (64, 70, 76)); t.rect(19.15, 19.8, z, z + 2.05, (50, 55, 62))
for z in (18.7, 14.4, 10.2, 5.7): t.rect(24.6, 25.1, z, z + 2.2, (84, 90, 94)); t.rect(26.2, 26.85, z, z + 2.2, (56, 62, 68))
t.rect(20.0, 24.6, 5.2, 5.5, (70, 74, 78))
for u in (20.9, 22.4, 23.3): t.disc(u, 3.9, 0.7, (60, 64, 70))
t.rect(0, 28.5, 0, 0.9, STAIN); t.save('sth_city')
# ---- the north-east glass box: fluted pale glass, 1.3 m a flute
t = Pic(7.8, 6.6, (128, 142, 145), 32)
for k in range(6):
    t.rect(1.3 * k, 1.3 * k + 1.3, 0, 6.6, tuple(np.array((132, 147, 150)) * R.uniform(0.95, 1.05)))
    t.rect(1.3 * k + 0.86, 1.3 * k + 1.3, 0, 6.6, (106, 122, 127)); t.rect(1.3 * k + 0.80, 1.3 * k + 0.88, 0, 6.6, (150, 162, 164))
for z in (2.2, 4.4): t.shade(0, 7.8, z, z + 0.08, 0.86)
t.save('sth_ne')
# ---- the top tier's underside over the walls: one rib a tile (0.86 m), dark under the rib over it, its lower edge pale
t = Pic(4.0, 0.86, (104, 97, 88), 48)
for x in range(t.W):
    z = np.linspace(0.86, 0, t.H); t.a[:, x] *= np.interp(z, (0, 0.1, 0.5, 0.86), (1.22, 1.08, 0.92, 0.45))[:, None]
t.a += R.normal(0, 2.2, (1, t.W, 1)); t.rect(3.97, 4.0, 0, 0.86, (72, 67, 61)); t.save('sth_rake')
# ---- the slanted louvre strip between the underside and the concourse wall's top: teal bars and posts over dark
t = Pic(6.2, 2.75, (48, 60, 66), 32)
for z in np.arange(0.95, 2.7, 0.25): t.rect(0, 6.2, z, z + 0.09, TEAL)
t.rect(0, 6.2, 0, 0.9, (34, 40, 44))
for z in (0.3, 0.6, 0.88): t.rect(0, 6.2, z, z + 0.05, (70, 80, 84))
for u in np.arange(0, 6.2, 1.55): t.rect(u, u + 0.12, 0, 2.75, TEAL)
t.rect(0, 6.2, 2.65, 2.75, TEAL); t.save('sth_louvre')
# ---- plant boxes, block roofs, the entrance roofs
t = Pic(10.0, 5.0, (134, 132, 124), 24)
for u in np.arange(0, 10, 1.25): t.rect(u - 0.02, u + 0.03, 0, 5, (118, 116, 110))
t.rect(0, 10, 4.85, 5.0, PALE); t.rect(0, 10, 0, 0.2, (104, 100, 94)); t.save('sth_plant')
t = Pic(4.0, 4.0, (122, 110, 100), 24, noise=3.0); t.save('sth_roof')
t = Pic(6.0, 6.0, (96, 96, 95), 24, noise=1.5)
for u in (0.0, 3.0): t.rect(u, u + 0.06, 0, 6, (74, 74, 74))
t.save('sth_pod')
for nm, c in (('sth_shade', (46, 42, 38)), ('sth_white', (158, 159, 158)), ('sth_teal', (78, 132, 138)), ('sth_steel', (30, 33, 38)), ('sth_podr', (112, 111, 108))): t = Pic(1.0, 1.0, c, 16); t.save(nm)
t = Pic(4.0, 4.0, PANE, 24); t.glaze(0, 4, 0, 4, 3, 2, (38, 42, 46), 0.1, (52, 62, 68), 0.4); t.save('sth_glass')
t = Pic(2.0, 2.0, CONC, 24); t.save('sth_conc'); t = Pic(2.0, 2.0, (30, 34, 40), 24); t.save('sth_dark')
t = Pic(2.0, 2.0, (150, 149, 145), 24); t.save('sth_cap')
# ---- north_wall.py's: behind the masts (b 250-54), one bay of the wall from mast to mast a tile, six panes across. The
# Members' terrace photo (Feb 2023) and, for the white cladding, the ground photo under light tower 6 (2023)
LOUV, PANE_N, MULL, CLAD_N, WHITE_N = (47, 47, 44), (50, 57, 61), (128, 132, 133), (117, 121, 124), (168, 170, 167)
for nm, low in (('nth_wall', CLAD_N), ('nth_wallw', WHITE_N)):   # its top is z 28.0 (north_wall.Z_WALL)
    t = Pic(15.0, 12.2, WHITE_N, 28, z0=15.8)
    for u in np.arange(0, 15, 2.5): t.rect(u - 0.02, u + 0.02, 15.8, 24.7, (150, 152, 150))
    t.rect(0, 15, 22.8, 24.7, low)
    if low is CLAD_N:
        for u in np.arange(0, 15, 0.3): t.rect(u, u + 0.05, 22.8, 24.7, (108, 112, 115))
    t.rect(0, 15, 26.9, 28.0, LOUV)
    for z in np.arange(26.95, 28.0, 0.12): t.rect(0, 15, z, z + 0.05, (60, 59, 55))
    t.glaze(0, 15, 24.75, 26.9, 6, 2, MULL, 0.09, PANE_N, 0.3)
    for u in np.arange(0, 15, 2.5): t.rect(u - 0.045, u + 0.045, 26.9, 28.0, MULL)
    t.rect(0, 15, 24.66, 24.78, MULL); t.rect(0, 15, 27.85, 28.0, (24, 23, 21)); t.save(nm)
t = Pic(15.0, 3.9, (27, 46, 45), 28)   # one row of tall panes: the eave's shade in the upper part, the sky below (photo 21)
for k, u in enumerate(np.arange(0, 15, 2.5)): t.rect(u, u + 2.5, 0, 1.7, [(84, 112, 104), (74, 102, 95), (92, 121, 112)][k % 3])
for u in np.arange(0, 15, 2.5): t.rect(u - 0.04, u + 0.04, 0, 3.9, (150, 154, 152))
t.rect(0, 15, 0, 0.08, (132, 138, 136)); t.save('nth_glass')
t = Pic(9.0, 5.0, (131, 144, 152), 24)
for z in np.arange(1.0, 5, 1.0): t.rect(0, 9, z - 0.015, z + 0.015, (114, 126, 134))
for u in np.arange(0, 9, 3.0): t.rect(u, u + 0.03, 0, 5, (114, 126, 134))
t.rect(0, 9, 4.9, 5.0, (150, 160, 166)); t.save('nth_box')
for nm, c in (('nth_boxr', (142, 147, 150)), ('nth_raker', (60, 58, 54)), ('nth_eave', (196, 194, 188))): t = Pic(1.0, 1.0, c, 16); t.save(nm)
# ---- the flat roof of the black-windowed block by Gate 1 (b 269-282): dark membrane between two pale ones, half as light
# as they are in the 2019 aerial (124, 122, 123 against 171, 162, 155 and 152, 149, 145)
a = np.asarray(Image.open(OUT + 'deck_roof.png').convert('RGB')).astype(float); a = (a - a.mean((0, 1))) * 0.8 + (113, 112, 112)
Image.fromarray(np.clip(a, 0, 255).round().astype(np.uint8)).save(OUT + 'deck_dark.png'); DONE['deck_dark'] = [8.0, 8.0]

# ---- the four blocks beside Gate 3 (gate3_blocks.py). Laid flat from Google Earth (three captures of the west block, two of
# the east) in metres across and up the leaning wall; colours, the louvred vents over every window and the two-by-two panes
# from the ground photos of September 2026. The posters change with each event: their three sheets are left blank
G3, G3_W, SHEET = (126, 125, 123), 18.6, (166, 168, 167)
def g3(name, flip):
    """u from the plain end to the poster's end; heights up from the foot at 4.1"""
    t = Pic(G3_W, 18.0, G3, 40); X = (lambda a, b: (G3_W - b, G3_W - a)) if flip else (lambda a, b: (a, b)); r = lambda a, b, z0, z1, c: t.rect(*X(a, b), z0, z1, c)
    t.weather(18.0, 40, 0.92); t.weather(10.2, 25, 0.93); t.weather(5.2, 25, 0.93)
    for a in (2.1, 8.4):
        b = a + 4.2; r(a, b, 15.75, 17.75, (106, 106, 108))   # the panel over the top row
        for c in (a + 1.05, a + 2.1, a + 3.15): r(c - .015, c + .015, 15.75, 17.75, JOINT)
        for zt, zg, zb in ((15.75, 14.5, 10.95), (10.4, 9.15, 5.95), (5.35, 4.1, 0.65)):
            r(a, b, zg, zt, (60, 64, 68))
            for z in np.arange(zg + .1, zt, .16): r(a, b, z, z + .06, (36, 39, 42))
            u0, u1 = X(a, b); t.glaze(u0, u1, zb + .3, zg, 2, 2, (52, 60, 64), 0.09, (38, 52, 58), 0.3); r(a, b, zb, zb + .3, (112, 118, 122))
            r(a + 2.06, a + 2.14, zg, zt, (52, 60, 64))
    r(12.75, 18.6, 0.4, 18.0, (150, 150, 147))
    for z0, z1 in ((10.95, 17.8), (5.95, 10.0), (0.5, 5.0)): r(12.95, 18.45, z0, z1, SHEET)
    t.save(name, (1.0, 1.0))
g3('g3_east', False); g3('g3_west', True)
t = Pic(5.4, 6.0, (106, 109, 111), 32)   # the west box: ribbed sheet, a rib every 0.9 m
for u in np.arange(0, 5.4, 0.9): t.rect(u, u + .06, 0, 6, (84, 87, 90)); t.rect(u + .06, u + .11, 0, 6, (120, 123, 125))
t.save('g3_rib')
t = Pic(5.4, 6.0, (106, 108, 109), 32)   # the east box: flat panels 1.8 m wide
for u in np.arange(0, 5.4, 1.8): t.rect(u, u + .04, 0, 6, (74, 77, 80)); t.shade(u + .04, u + 1.8, 0, 6, R.uniform(0.97, 1.03))
t.save('g3_panel')
t = Pic(6.0, 24.0, (146, 150, 151), 20)   # the pale recess between block and box
for z in range(0, 24, 4): t.rect(0, 6, z, z + .05, (120, 124, 126))
t.save('g3_recess')
t = Pic(5.0, 1.6, (30, 38, 54), 40)   # solar panels, their frames
for u in np.arange(0, 5.01, 1.0): t.rect(u - .03, u + .03, 0, 1.6, (120, 124, 130))
for z in (0, 0.8, 1.56): t.rect(0, 5, z, z + .04, (120, 124, 130))
t.save('g3_solar', (1.0, 1.0))
t = Pic(8.0, 2.8, (34, 46, 52), 40); t.glaze(0, 8, 0, 2.8, 4, 1, (150, 154, 156), 0.1, (34, 46, 52), 0.3); t.save('g3_strip', (1.0, 1.0))
for nm, c in (('g3_white', (204, 206, 204)), ('g3_conc', G3), ('g3_soffit', (118, 110, 100)), ('g3_dark', (26, 30, 34)), ('g3_roof', (132, 130, 126))): t = Pic(2.0, 2.0, c, 16); t.save(nm)
j = json.load(open(OUT + 'tiles.json')); j.update(DONE); json.dump(j, open(OUT + 'tiles.json', 'w', newline=''))
print(len(DONE), 'pictures,', '%.2f Mpx' % (sum(np.prod(Image.open(OUT + k + '.png').size) for k in DONE) / 1e6))
