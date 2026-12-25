"""Norfolk pines, after the 2023 harbour photo at Marvel Stadium (Wikimedia Commons "Docklands Stadium, Melbourne, southwest view 20230219 1"):
a thin straight trunk that runs out to nothing, open whorls about 6 in 100 of the height apart, each whorl a shallow bowl of five to seven boughs whose
needles stand up off the branch, a leader with small stars at the top. pines(kit, [(x, y, z, height), ...], node) adds them (about 400 triangles each)."""
import io
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from glbkit import tube


def _edge(im):
    """The colour runs on past the needles' edge, so no dark rim shows when the cut-out is made small."""
    a = np.asarray(im).copy(); bl = np.asarray(Image.fromarray(a).filter(ImageFilter.GaussianBlur(9))).astype(float); fill = bl[..., :3] / np.maximum(bl[..., 3:4], 1) * 255
    a[..., :3] = np.where(a[..., 3:4] > 0, a[..., :3], np.where(bl[..., 3:4] > 2, np.clip(fill, 0, 255), (58, 70, 40))).astype("u1"); return Image.fromarray(a)


def _green(t): t = np.clip(t, 0, 1); a, b = np.array((38, 48, 28)), np.array((96, 110, 62)); return tuple((a + (b - a) * t).astype(int)) + (255,)


def boughs():
    """One picture: the bough from the side (upper half: the branch rises left to right, needles stand up to a level top) and from above (lower half)."""
    rng = np.random.default_rng(11); W, H = 1024, 512; im = Image.new("RGBA", (W, 2 * H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); low = lambda u: H * (.95 - .52 * u ** .85); top = lambda u: H * (.42 - .16 * u)
    for layer in range(3):
        for u in np.sort(rng.uniform(0, 1, 150)):
            x, y = u * W * .95, low(u); h = max(12, (y - top(u)) * rng.uniform(.55, 1.05) * (1 - .55 * max(0, u - .8) / .2)); lean = rng.uniform(.25, .95); p = np.array((x, y)); q = p + np.array((lean * h, -h)); tone = .12 + .2 * layer + rng.uniform(-.1, .1)
            for s in np.linspace(0, 1, 16):
                c = p + (q - p) * s + np.array((h * .1 * np.sin(s * 3), 0)); l = 20 * (1.1 - .5 * s)
                for g in (-1, 1): d.line([tuple(c), tuple(c + np.array((g * .7 + .35, -.8)) * l * rng.uniform(.7, 1.2))], fill=_green(tone + .5 * s), width=5)
    U = np.linspace(0, .95, 40); d.line([(u * W, low(u) + 3) for u in U], fill=(74, 62, 46, 255), width=9)
    for s in np.linspace(.03, .97, 40):      # from above: a feather
        for sg in (-1, 1):
            L = (.95 - .5 * s) * min(1, .5 + s * 3) * rng.uniform(.8, 1.05) * H * .5; th = np.radians(rng.uniform(46, 58) - 20 * s); a = np.array((s * W * .96, 1.5 * H)); tone = rng.uniform(.25, .6); u = np.array((np.cos(th), sg * np.sin(th))); v = np.array((-u[1], u[0]))
            for q in np.linspace(0, 1, 40):
                for g in (-1, 1): d.line([tuple(a + u * L * q), tuple(a + u * L * q + (u * .75 + v * g * .8) * 17 * (1.05 - .5 * q))], fill=_green(tone + .35 * q + rng.uniform(-.1, .1)), width=5)
    d.line([(0, 1.5 * H), (W * .96, 1.5 * H)], fill=(74, 62, 46, 255), width=8); b = io.BytesIO(); _edge(im).resize((512, 512), Image.LANCZOS).save(b, "PNG"); return b.getvalue()


def pines(k, P, node="pines", seed=57):
    rng = np.random.default_rng(seed); k.paint("pine_bough_leaf", rough=1.0, tex=boughs(), cut=True); k.paint("pine_trunk", (86, 74, 62), rough=.95); T, UV, B = [], [], []

    def card(a, b, c, d, u, v0, v1): T.append(np.array([[a, b, c], [a, c, d]])); UV.append(np.array([[[u[0], v1], [u[1], v1], [u[1], v0]], [[u[0], v1], [u[1], v0], [u[0], v0]]]))
    for x, y, z, h in P:
        base = np.array((x, y, z), float); z0 = h * rng.uniform(.17, .23); R = h * rng.uniform(.24, .28); n = int(rng.integers(13, 16)); a0 = rng.uniform(0, 6.28); r = h * .0135; H = np.linspace(z0, h * .95, n)
        B += [tube(base - (0, .3, 0), base + (0, h * .55, 0), r, r * .55, 7), tube(base + (0, h * .55, 0), base + (0, h, 0), r * .55, .015, 6)]
        for i, yy in enumerate(H):
            f = 1 - (yy - z0) / (h - z0); L0 = max(.28, R * min(1, 1.12 * f ** .82)); nb = 7 if f > .55 else 6 if f > .25 else 5; a0 += np.pi / nb + rng.uniform(-.2, .2); c = base + (0, yy + rng.uniform(-.1, .1), 0)
            for j in range(nb):
                a = a0 + 2 * np.pi * j / nb + rng.uniform(-.12, .12); q = np.array((np.cos(a), 0, np.sin(a))); s = np.array((-q[2], 0, q[0])); L = L0 * rng.uniform(.86, 1.1); e = L * (.42 + .12 * (1 - f)); lift = L * (-.03 if f > .7 else .06) + rng.uniform(-.05, .05); up = np.array((0, e, 0)); t = c + q * L + np.array((0, lift, 0))
                card(c - up * .08, t - up * .08, t + up * .92, c + up * .92, (0, 1), .004, .498)      # from the side
                w = s * max(.22, .36 * L); m = c + np.array((0, e * .10, 0)); g = t + np.array((0, e * .42, 0)); card(m - w, g - w, g + w, m + w, (0, 1), .502, .996)      # from above, along the rise of the branch
    k.add("pine_bough_leaf", np.concatenate(T), uv=np.concatenate(UV), node=node); k.add("pine_trunk", np.concatenate(B), node=node); print("pines", len(P), "triangles", 2 * len(T) + sum(len(b) for b in B))


if __name__ == "__main__": open("boughs.png", "wb").write(boughs())
