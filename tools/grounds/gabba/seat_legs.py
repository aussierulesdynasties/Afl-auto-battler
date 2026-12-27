"""The Gabba's seat legs, made from the seats that are drawn (assets/grounds/gabba/seats_seat_*.bin).

    python tools/grounds/gabba/seat_legs.py [ASSET_DIR]

The seats were laid again on the 36 real rows; the legs in the game were still those of the older 28-row stand, so they
stood on the stairs and through the backrests. Run this after any change of the seats. The rule is build.py's: one leg
under the gap between two neighbours, a half-width leg flush under the end of a run. All four sides are drawn, as the
rows are seen from in front, behind and along the aisles.
"""
import glob
import os
import sys

import numpy as np
from scipy.spatial import cKDTree

GAP = 0.5       # from seat to seat
W, TOP, Z0, Z1 = 0.04, 0.40, -0.04, 0.22

d = sys.argv[1] if len(sys.argv) > 1 else "assets/grounds/gabba"
seats = np.vstack([np.fromfile(f, "<f4").reshape(-1, 3, 4) for f in sorted(glob.glob(os.path.join(d, "seats_seat_*.bin")))])
pos, rot = seats[:, :, 3].astype(float), seats[:, :, :3].astype(float)
side = rot[:, :, 0] / np.linalg.norm(rot[:, :, 0], axis=1)[:, None]
tree = cKDTree(pos)
right = tree.query(pos + GAP * side)[0] < 0.1
left = tree.query(pos - GAP * side)[0] < 0.1


def legs(which, off, half):
    m = seats[which].copy()
    m[:, :, 3] = pos[which] + off * side[which]
    if half:
        m[:, :, 0] *= 0.5
    return m


out = np.vstack([legs(right, 0.25, False), legs(~right, 0.18, True), legs(~left, -0.18, True)]).astype("<f4")
out.reshape(-1, 12).tofile(os.path.join(d, "legs_gabba_steel.bin"))
c = [(-W, Z0), (W, Z0), (W, Z1), (-W, Z1)]
tri = []
for (x0, z0), (x1, z1) in zip(c, c[1:] + c[:1]):
    a, b, e, f = (x0, 0, z0), (x0, TOP, z0), (x1, TOP, z1), (x1, 0, z1)
    tri += [a, b, e, a, e, f]
np.array(tri, "<f4").tofile(os.path.join(d, "leg_tmpl.bin"))
print(len(seats), "seats,", len(out), "legs")
