# The MCG's outside wall by Gate 1 (bearings 250-297), drawn to the 2019 aerial (reference photo 25; its camera solved
# from the six light towers, 0.8 px of 1980) unrolled along the model's own wall: every edge below is read off it in
# metres. u runs with the bearing (right to left from outside), z up from the plaza. Paints are set so the sunlit wall
# reads as the photo's in the game. No photo pixels. Run it, then wallcols.py.
import json
import os

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tex') + '/'
R = np.random.default_rng(22)
PPM = 48
TAN, LINE, PLINTH = (139, 130, 123), (163, 161, 160), (112, 108, 104)
CLAD, GRILLE, JOINT = (107, 111, 118), (92, 92, 96), (94, 98, 105)
FRAME, HEAD, GLASS, DARK = (158, 156, 152), (100, 100, 105), (30, 46, 50), (24, 28, 36)
WHITE, TAUPE, SOFFIT, BEAM = (169, 172, 177), (98, 90, 86), (106, 98, 93), (96, 98, 102)


class Wall:
    def __init__(s, w, col, z0=0.0, z1=24.0):
        s.W, s.z0, s.z1 = w, z0, z1
        s.a = np.ones((int((z1 - z0) * PPM), int(w * PPM), 3)) * np.array(col, float)
        s.a += R.normal(0, 1.6, s.a.shape[:2] + (1,))
        s.wins = []

    def rect(s, u0, u1, z0, z1, col):
        y0, y1 = (int(round((s.z1 - z) * PPM)) for z in (z1, z0))
        x0, x1 = (int(round(u * PPM)) for u in (u0, u1))
        y0, x0 = max(0, y0), max(0, x0)
        p = s.a[y0:y1, x0:x1]
        p[:] = np.array(col, float) + R.normal(0, 1.2, p.shape[:2] + (1,))

    def joints(s, us, zs=(), col=None, t=0.05, z0=None, z1=None):
        z0, z1 = s.z0 if z0 is None else z0, s.z1 if z1 is None else z1
        for u in us:
            s.rect(u - t / 2, u + t / 2, z0, z1, col)
        for z in zs:
            s.rect(0, s.W, z - t / 2, z + t / 2, col)

    def window(s, u0, u1, z0, z1, nx, rails=(), glass=GLASS, fw=0.12):
        s.rect(u0, u1, z0, z1, glass)
        for k in range(nx + 1):
            u = u0 + (u1 - u0) * k / nx
            s.rect(u - fw / 2, u + fw / 2, z0, z1, FRAME)
        for z in (z0, *rails, z1):
            s.rect(u0, u1, z - fw / 2, z + fw / 2, FRAME)

    def save(s, name, tile_h=None):
        Image.fromarray(np.clip(s.a, 0, 255).astype(np.uint8)).save(OUT + name + '.png')
        for f, v in (('tiles.json', [s.W, tile_h or (s.z1 - s.z0)]), ('winspans.json', s.wins)):
            j = json.load(open(OUT + f))
            j[name] = v
            json.dump(j, open(OUT + f, 'w', newline=''))


def tan(w):
    t = Wall(w, TAN)
    t.joints(np.arange(1.3, w, 1.3), (), (132, 123, 116), 0.04)
    return t


def windows3(t, u0, u1, banner):
    """The tan blocks' window column: three floors, each a grey head panel over glass; a white banner hides part of the
    lowest (photo 25)."""
    for zw0, zw1, zh, rail in ((14.6, 18.2, 19.7, 15.6), (10.0, 12.7, 13.9, 10.9), (3.9, 8.1, 9.2, 4.8)):
        t.window(u0, u1, zw0, zw1, 3, (rail,))
        t.rect(u0, u1, zw1 + 0.06, zh, HEAD)
        for k in range(4):
            u = u0 + (u1 - u0) * k / 3
            t.rect(u - 0.05, u + 0.05, zw1, zh + 0.1, FRAME)
        t.rect(u0, u1, zh, zh + 0.12, FRAME)
    t.rect(*banner, 3.9, 8.1, WHITE)
    t.wins = [[u0 - 0.2, u1 + 0.2]]


def ground_floor(t, u0, u1):
    """Under the slab at 2.9 m: grey concrete with the row of dark ticket windows (photo 25)."""
    t.rect(0, t.W, 0, 2.9, PLINTH)
    t.rect(u0, u1, 1.5, 2.8, DARK)
    for u in np.arange(u0, u1, 1.15):
        t.rect(u, u + 0.18, 1.5, 2.8, HEAD)
    t.rect(0, t.W, 2.9, 3.35, LINE)


M = 0.01745 * 160.4      # metres a degree along the tan blocks
# the grey clad block on its columns, 250-262.13 (its open floor is build.py's undercroft: slab at 6.0, top 16.6)
t = Wall(31.4, CLAD)
t.joints(np.arange(1.25, 31.4, 1.25), (7.4, 9.7, 12.1, 15.0), JOINT)
for b0, b1 in ((250.3, 252.7), (258.0, 260.8)):
    k = 31.4 / 12.13
    t.rect((b0 - 250) * k, (b1 - 250) * k, 12.2, 14.9, GRILLE)
    t.joints([(b0 - 250) * k + i * 1.25 for i in range(1, int((b1 - b0) * k / 1.25))], (), JOINT, 0.08, 12.2, 14.9)
t.save('fac_wclad')
# tan block A, 262.49-269.15
t = tan(6.66 * M)
ground_floor(t, 1.4 * M, 6.0 * M)
for z in (9.45, 14.25):
    t.rect(0, t.W, z - 0.17, z + 0.17, LINE)
windows3(t, 2.25 * M, 4.4 * M, (3.0 * M, 4.45 * M))
t.save('fac_tan_a')
# behind Gate 1's frame, 269.15-281.95: dark glazing (the frame, canopy and doors are gates.py's)
t = Wall(1.5, GLASS)
t.joints((0.75,), (6.4, 9.1, 12.1, 15.1, 18.1), (66, 70, 74), 0.08)
t.save('fac_g1glass')
# tan block B, 281.95-289.0
t = tan(7.05 * M)
ground_floor(t, 0.9 * M, 5.5 * M)
for z in (9.45, 14.25):
    t.rect(0, t.W, z - 0.17, z + 0.17, HEAD)
windows3(t, 2.5 * M, 4.65 * M, (2.6 * M, 4.05 * M))
t.save('fac_tan_b')
# the slot between B and C, 289.0-290.1: grey-green cladding, one dark window
t = Wall(1.1 * M, (100, 106, 104))
t.joints((), (8.5, 11.3, 14.2, 17.1, 20.0), JOINT, 0.06)
t.rect(0.15 * M, 0.72 * M, 8.6, 11.2, GLASS)
t.wins = [[0.1 * M, 0.75 * M]]
t.save('fac_slot')
# tan block C, 290.1-297.08, over an open floor (slab at 5.2)
t = tan(6.98 * M)
for z in (11.95, 16.4):
    t.rect(0, t.W, z - 0.15, z + 0.15, HEAD)
u0, u1 = 3.3 * M, 6.75 * M
t.rect(u0, u1, 10.4, 14.4, HEAD)
t.joints(np.linspace(u0, u1, 6)[1:-1], (), JOINT, 0.06, 10.4, 14.4)
t.rect(u0, u1, 12.38, 12.44, JOINT)
t.window(u0, u1, 7.7, 10.4, 5)
t.wins = [[u0 - 0.1, u1 + 0.1]]
t.save('fac_tan_c')
t = tan(6.5)
t.save('fac_tan')
# the wall behind the masts, 250-282.3: one mast bay a tile, z 16-36
B = 15.8
t = Wall(B, WHITE, 16.0, 36.0)
t.rect(0, B, 16.0, 18.0, CLAD)
t.window(0.35, B - 0.35, 18.0, 21.9, 11, (20.2,), (44, 54, 60), 0.1)
t.joints((), (23.2, 24.5), (160, 163, 168), 0.04)
t.window(0.35, B - 0.35, 25.8, 28.2, 9, (26.9,), (72, 82, 86), 0.12)
# (from here up the model's wall and roof stand 1.9 m over the photo's: the underside's band takes the difference)
t.window(0.35, B - 0.35, 28.2, 29.6, 9, (), TAUPE, 0.12)
t.rect(0, B, 29.6, 34.7, SOFFIT)
for z in np.arange(30.0, 34.7, 0.5):
    t.rect(0, B, z, z + 0.1, (92, 85, 81))
t.rect(0, B, 34.7, 36.0, BEAM)
for u in (0, B - 0.3):
    t.rect(u, u + 0.3, 16.0, 28.5, (150, 150, 148))
    t.rect(u, u + 0.3, 28.5, 34.7, DARK)
t.save('bk_bay', 20.0)
# the grey sheet box standing out of it, 256.2-262.3
t = Wall(6.0, (88, 99, 108), 0.0, 24.0)
t.joints((), np.arange(0.6, 24, 0.6), (84, 94, 103), 0.04)
t.save('fac_sheet')
# the two leaning louvred covers on the roof behind Gate 1, five panels each
t = Wall(2.9, (122, 122, 124), 0.0, 4.8)
t.joints((), np.arange(0.15, 4.8, 0.15), (112, 112, 114), 0.05)
t.rect(0, 0.09, 0, 4.8, (150, 150, 150))
t.save('fac_cover')
