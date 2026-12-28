"""Optus Stadium's street furniture, on the finished glb (after outside.py): NP plaza.py IN.glb OUT.glb

Photo 4a (east plaza): slim grey lamps 10 m high with one or two flat heads, two tall poles with a camera on a swan neck, the dark "GATES A B" pylon
and the small "i" one, "Tickets" over each ticket window with its row of lit squares, the gate's letter in white at the end of the wall. Photo 4d
(gate E, newer): the same wall close up, "GATE E" on the lip. Photo 4b: the lamps along the south road, behind the arbour. Every lamp stands where
its own foot or head sits in the photo (the photos' solved cameras f4a and f4b in the film lists; a hidden foot is found from a 10.3 m pole).
"""
import io, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(HERE), HERE]
from glbkit import Kit, box, pipe, quad
import front as F

LAMP = 10.3
CAM = {"4a": ((280.98, 5.0, -28.76), (84.984, 38.37, -7.034), 37.4, 0.0, 2400, 1600.0, 880.0), "4b": ((259.73, -1.71, 173.86), (95.005, 41.223, 68.865), 43.31, .69, 2200, 2200 * 3421 / 5132, 2200 * 3421 / 5132 / 2)}      # eye, aim, field of view, roll, the measured crop's width, the whole picture's height at that width, the crop's top
FEET = [("4a", 230, 455, 1), ("4a", 800, 430, 2), ("4a", 905, 440, 1), ("4a", 1632, 425, 2)]      # picture, x, y of the foot, heads
HEADS = [("4a", 1107, 238, 2), ("4a", 1652, 240, 1), ("4a", 2165, 228, 2), ("4a", 85, 226, 1), ("4b", 218, 192, 1), ("4b", 298, 232, 2), ("4b", 372, 252, 1), ("4b", 708, 231, 2), ("4b", 1285, 226, 2)]      # y of the head


def ray(cam, x, y):
    eye, aim, fov, roll, w, H, off = CAM[cam]; eye = np.array(eye); f = np.array(aim) - eye; f /= np.linalg.norm(f); r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r); u = np.cross(r, f); t = math.tan(math.radians(fov / 2)); a = math.radians(roll)
    sx, sy = (x / w * 2 - 1) * w / H * t, (1 - (y + off) / H * 2) * t; sx, sy = sx * math.cos(a) - sy * math.sin(a), sx * math.sin(a) + sy * math.cos(a); return eye, f + r * sx + u * sy


def at_height(cam, x, y, h): e, d = ray(cam, x, y); p = e + d * (h - e[1]) / d[1]; return np.array([p[0], 0, p[2]])


def lamp(p, heads, to):
    """A slim lamp: a tapered pole and one or two flat heads on short arms."""
    d = (to - p) * [1, 0, 1]; d /= np.linalg.norm(d); s = np.array([-d[2], 0, d[0]]); T = [pipe([p, p + [0, LAMP - .1, 0]], [.11, .06], 7)]
    for g in ((1, -1) if heads == 2 else (1,)): a = p + [0, LAMP - .12, 0]; T += [pipe([a, a + s * g * .9 + [0, .1, 0]], .035, 5), box(a + s * g * 1.35 + [0, .12, 0], s * .5, [0, .045, 0], d * .16)]
    return np.concatenate(T)


def tall(p, h, heads, to):
    """The tall pole by the road (4a): a thick tapered pole, flat heads, a camera on a swan neck above them."""
    d = (to - p) * [1, 0, 1]; d /= np.linalg.norm(d); s = np.array([-d[2], 0, d[0]]); t = np.linspace(-.5 * np.pi, .62 * np.pi, 12); a = p + [0, h, 0]
    T = [pipe([p, a], [.24, .15], 10), pipe([a, a + [0, .9, 0]] + [a + [0, 1.75, 0] - s * .85 * np.cos(q) + np.array([0, .85, 0]) * np.sin(q) for q in t], .045, 6), box(a + [0, 2.05, 0] + s * .32, s * .16, [0, .16, 0], d * .16)]
    for g in ((1, -1) if heads == 2 else (1,)): T += [pipe([a - [0, .4, 0], a + s * g * 1.2 - [0, .2, 0]], .05, 5), box(a + s * g * 1.8 - [0, .17, 0], s * .65, [0, .06, 0], d * .2)]
    return np.concatenate(T)


def signs():
    """The white lettering, on nothing: letters A to E, Tickets, GATE E, GATES / <A / B>, i. (picture, {name: (u0, v0, u1, v1, wide over high)})"""
    im = Image.new("RGBA", (1024, 512), (240, 240, 236, 0)); d = ImageDraw.Draw(im); f = lambda s: ImageFont.truetype("C:/Windows/Fonts/bahnschrift.ttf", s); R = {}; W = (240, 240, 236, 255)

    def put(name, x, y, txt, size, bold=3):
        l, t, r, b = d.textbbox((x, y), txt, font=f(size), stroke_width=bold); d.text((x + x - l, y + y - t), txt, font=f(size), fill=W, stroke_width=bold, stroke_fill=W); r, b = r + x - l, b + y - t; R[name] = (x / 1024, y / 512, r / 1024, b / 512, (r - x) / (b - y))
    for k, c in enumerate("ABCDE"): put(c, 10 + k * 140, 10, c, 190, 5)
    put("Tickets", 10, 220, "Tickets", 90, 1); put("GATE E", 360, 220, "GATE E", 90, 3); put("GATES", 10, 340, "GATES", 60, 1); put("PA", 260, 340, "\u2039A", 120, 1); put("PB", 420, 340, "B\u203a", 120, 1); put("i", 740, 20, "i", 120, 3)
    d.rectangle((900, 20, 1000, 120), fill=(196, 202, 214, 255)); R["square"] = (902 / 1024, 22 / 512, 998 / 1024, 118 / 512, 1.0); d.rectangle((900, 140, 1000, 380), fill=(58, 142, 104, 255)); R["map"] = (902 / 1024, 142 / 512, 998 / 1024, 378 / 512, .4)
    b = io.BytesIO(); im.save(b, "PNG", optimize=True); return b.getvalue(), R


def build(src, dst):
    k = Kit(src); C = np.array([-27.32, 0, 5.16]); png, R = signs(); up = lambda p, y: np.array([p[0], y, p[1]])
    k.paint("plaza_steel", (158, 166, 172), .5); k.paint("plaza_dark", (44, 40, 38), .55); k.paint("plaza_lens", (226, 230, 232), .4); k.paint("plaza_signs", tex=png, rough=.5, cut=True); S, U = [], []

    def sign(name, m, t, h, w=None):      # its middle, the way the text runs, its height
        u0, v0, u1, v1, r = R[name]; w = w or h * r; a, b = np.array(t) * w / 2, np.array([0, h / 2, 0]); S.append(quad(m - a - b, m + a - b, m + a + b, m - a + b)); U.append(np.array([[[u0, v1], [u1, v1], [u1, v0]], [[u0, v1], [u1, v0], [u0, v0]]], float))
    L = [(at_height(c, x, y, 0.0), n) for c, x, y, n in FEET] + [(at_height(c, x, y, LAMP), n) for c, x, y, n in HEADS]
    for p, n in L: print("lamp", p.round(1), n); k.add("plaza_steel", lamp(p, n, C))
    k.add("plaza_steel", tall(at_height("4a", 497, 440, 0.0), 12.6, 1, C)); k.add("plaza_steel", tall(at_height("4a", 1715, 555, 0.0), 10.4, 2, C))
    for g, P in enumerate(F.GATES):      # the ticket wall of each gate pavilion: the same wall front.py glazed
        lip, wall = np.array(P, float), F.inset(P, 1.7); n = len(P); far = lambda j: ((wall[(j + 1) % n] + wall[j]) / 2 - F.C) @ ((wall[(j + 1) % n] + wall[j]) / 2 - lip.mean(0)) > 0
        j = max((j for j in range(n) if far(j)), key=lambda j: np.linalg.norm(wall[(j + 1) % n] - wall[j])); a, b = wall[j], wall[(j + 1) % n]; l = np.linalg.norm(b - a); t = (b - a) / l; o = (a + b) / 2 - lip.mean(0); o -= t * (o @ t); o /= np.linalg.norm(o); m = (a + b) / 2; h = min(6.8, l * .3)
        if np.cross(np.array([t[0], 0, t[1]]), [0, 1, 0]) @ np.array([o[0], 0, o[1]]) < 0: t = -t      # the text runs left to right for someone outside
        T = np.array([t[0], 0, t[1]]); q = m + o * .07; e = {0: -1, 1: 1, 4: 1, 3: 1, 2: 1}[g]
        sign("Tickets", up(q, 2.85), T, .42); sign("ABCED"[g] if g > 2 else "ABC"[g], up(q + t * e * (l / 2 - 1.55), 1.65), T, 2.1)
        for s in np.linspace(-.8, .8, 8): sign("square", up(q + t * h * s, 2.3), T, .4)
        if g == 3: d = lip[j] - wall[j]; sign("GATE E", up(m + o * (abs((lip[j] - m) @ o) + .06), 3.61), T, .62)
    p = at_height("4a", 1427, 425, 0.0); d = np.array(CAM["4a"][0]) - p; d[1] = 0; d /= np.linalg.norm(d); s = -np.cross(d, [0, 1, 0]); w = .78      # the GATES pylon faces the road
    k.add("plaza_dark", box(p + [0, 4.9, 0], s * w, [0, 4.3, 0], d * .16)); k.add("plaza_steel", box(p + [0, .32, 0], s * w * .7, [0, .32, 0], d * .12)); f = p + d * .18
    for nm, y, hh in (("GATES", 8.72, .3), ("PA", 8.0, .85), ("PB", 7.05, .85)): sign(nm, f + [0, y, 0], s, hh)
    sign("map", f + [0, 1.75, 0], s, 1.7, .72)
    for y in (3.05, 3.35): k.add("plaza_lens", box(p + [0, y, 0] + s * .1, s * (w + .25), [0, .07, 0], d * .2))
    p = at_height("4a", 1890, 520, 0.0); k.add("plaza_dark", box(p + [0, 1.9, 0], s * .5, [0, 1.9, 0], d * .12)); sign("i", p + d * .14 + [0, 3.3, 0], s, .55); sign("map", p + d * .14 + [0, .9, 0], s, 1.2, .5)
    for y in (2.1, 2.4): k.add("plaza_lens", box(p + [0, y, 0] + s * .3, s * .85, [0, .07, 0], d * .16))
    k.add("plaza_signs", np.concatenate(S), np.concatenate(U)); k.save(dst); print(dst, os.path.getsize(dst) >> 20, "MB")


if __name__ == "__main__":
    build(sys.argv[1], sys.argv[2])
