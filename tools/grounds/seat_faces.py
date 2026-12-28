"""Turns the seat templates (seat_tmpl*.bin, leg_tmpl.bin, far_*.bin) the right way out.

A closed chair or bench whose triangles wind the wrong way is drawn inside out: the game leaves out the faces that
turn from the camera (GroundModels._instances, cull back), so up close you see the inside of the shell. This finds each
closed piece of each template by its volume's sign and swaps two corners of its triangles where it is wrong. Shape,
points and seat places stay as they are; open sheets are left alone (the game draws those from both sides).

    python tools/grounds/seat_faces.py [--check] [SLUG ...]      all grounds when none is named

Run it last, after face_right.py. Files are replaced, never written in place (work folders share them by hard link).
"""
import glob, os, sys
from collections import defaultdict
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "grounds")


def pieces(t):
    """Triangle numbers of each connected piece of t (n x 3 corners x xyz)."""
    _, i = np.unique(np.round(t.reshape(-1, 3), 4), axis=0, return_inverse=True)
    f = i.reshape(-1, 3); up = list(range(int(i.max()) + 1))
    def top(a):
        while up[a] != a:
            up[a] = up[up[a]]; a = up[a]
        return a
    for a, b, c in f:
        up[top(a)] = top(b); up[top(b)] = top(c)
    g = defaultdict(list)
    for n, (a, _b, _c) in enumerate(f):
        g[top(a)].append(n)
    return list(g.values())


def wrong(t):
    """The triangles of t that belong to a closed piece wound inside out (Godot's front face is clockwise)."""
    n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); area = np.linalg.norm(n, axis=1); real = np.where(area > 1e-9)[0]
    out = []
    if len(real) == 0 or np.linalg.norm(n[real].sum(0)) > .3 * area[real].sum():
        return out                                         # an open sheet (GroundModels._is_sheet): seen from both sides
    for p in pieces(t[real]):
        k = real[p]
        if np.linalg.norm(n[k].sum(0)) > .05 * area[k].sum():
            continue                                       # not closed: no inside
        m = t[k].reshape(-1, 3).mean(0)
        if np.einsum("ij,ij->i", t[k, 0] - m, np.cross(t[k, 1] - m, t[k, 2] - m)).sum() > 0:
            out += list(k)
    return out


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]; check = "--check" in sys.argv; bad = 0
    for g in args or sorted(os.listdir(ROOT)):
        for f in sorted(glob.glob(os.path.join(ROOT, g, "*tmpl*.bin"))):
            t = np.fromfile(f, "<f4").reshape(-1, 3, 3); w = wrong(t)
            if not w:
                continue
            bad += 1; print("%s/%s: %d of %d triangles inside out%s" % (g, os.path.basename(f), len(w), len(t), "" if check else ", turned"))
            if not check:
                t = t.copy(); t[w] = t[w][:, [0, 2, 1]]; assert not wrong(t)
                t.astype("<f4").tofile(f + ".new"); os.replace(f + ".new", f)
    print("seat_faces: %d template(s) %s" % (bad, "inside out" if check else "turned")); return 1 if check and bad else 0


if __name__ == "__main__":
    sys.exit(main())
