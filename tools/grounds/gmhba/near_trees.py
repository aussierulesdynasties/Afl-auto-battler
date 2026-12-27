"""near_trees.py IN_DIR OUT_DIR : the last hand on GMHBA's near trees after tools/grounds/near_land.py --trees (which set them by the aerial at the model's
own origin): the two clumps close against the stands, which that tool skips, put in crown by crown from the same aerial, and the few shrubs it read on the
two playing fields and the cricket nets taken out. 26 Dec: the small shrubs of the
lawns before gate 1 taken out (January 2025 photo: mown grass, two rows of posts), and the round crowns where polish.py builds the palms; the big tree there 10 m high as in that photo. trees.bin is x, z, height, radius, shade; trees_col.bin red, green, blue."""
import os, sys
import numpy as np
if sys.argv[1] == "--buildings":          # IN.bin OUT.bin: the plain 9 m block where polish.py now has the low building with the folded roof goes (0.1 m high, the count stays)
    b = np.fromfile(sys.argv[2], "<f4"); i = 0
    while i + 1 < len(b):
        n = int(abs(b[i])); h = 4 if b[i] < 0 else 2; c = b[i + h:i + h + 2 * n].reshape(-1, 2).mean(0)
        if np.hypot(c[0] - 94, c[1] + 153) < 6: b[i + 1] = .1; print("block out", c)
        i += h + 2 * n
    b.tofile(sys.argv[3]); sys.exit()
A, B = sys.argv[1:3]; t = np.fromfile(A + "/trees.bin", "<f4").reshape(-1, 5); c = np.fromfile(A + "/trees_col.bin", "<f4").reshape(-1, 3); x, z = t[:, 0], t[:, 1]
field = (np.hypot(x + 38, z + 209) < 71) | (np.hypot((x + 236) / 47, (z + 102) / 84) < 1) | ((x > 38) & (x < 72) & (z > -196) & (z < -148) & (t[:, 3] < 3))
clump = (np.abs(x + 113) < 26) & (np.abs(z - 126) < 27) | (np.abs(x + 97) < 15) & (np.abs(z + 86) < 12); lawn = (np.abs(x - 101) < 13.4) & (np.abs(z + 125) < 15.5) & (x * .69 - z * .72 > 0) & (x + z < -8) | (np.hypot(x - 109.5, z + 100) < 3.4) & (t[:, 3] < 3); row = (x > 52) & (x < 92) & (z > -2) & (z < 82) & (t[:, 3] < 3); palms = np.min([np.hypot(x - a, z - b) for a, b in ((126.8, -116), (131.8, -139), (115.6, -95.2))], 0) < 3.2; k = ~(field | clump | lawn | row | palms); new = np.array([
    # north-west, beside the entrance's terrace (12 m high in the entrance photo)
    (-107.5, -89, 11, 4.6), (-94.5, -91, 12, 5.4), (-97.5, -82.6, 12, 5.2), (-102, -86.5, 11, 4.2), (-88.5, -89, 10, 3.6),
    # south-west, between the pool and the stand's lane
    (-127, 107, 12, 5), (-119, 104, 12, 5.4), (-110, 103.5, 11, 4.4), (-105, 108.5, 10, 4), (-127, 119, 13, 5.8), (-117, 113, 13, 5.8), (-107, 114.5, 13, 5.6), (-131, 125, 11, 4.8), (-124, 127, 12, 5.4),
    (-114, 122.5, 13, 5.8), (-104, 121, 12, 4.8), (-101, 128, 12, 4.8), (-109, 131, 13, 5.8), (-117, 134, 10, 3.8), (-98.5, 136, 12, 5), (-106, 140, 12, 5.2), (-97, 143.5, 11, 4.2), (-95, 150, 10, 3.8),
    # the lawns before gate 1
    (94.4, -131.6, 4.7, 1.7)])
rng = np.random.default_rng(3); near = [int(np.argmin(np.hypot(x - a, z - b) + 99 * (t[:, 3] < 3))) for a, b in new[:, :2]]
big = np.hypot(x - 112.6, z + 105) < 1.5; t[big, 1] = -103.6; t[big, 0] = 111.4; t[big, 2] = 10; T = np.r_[t[k], np.c_[new, t[near, 4]]].astype("<f4"); C = np.r_[c[k], c[near] * rng.uniform(.9, 1.1, (len(new), 1))].astype("<f4"); os.makedirs(B, exist_ok=True); T.tofile(B + "/trees.bin"); C.tofile(B + "/trees_col.bin")
print("off the fields", int(field.sum()), "clumps redone", int((clump & ~field).sum()), "->", len(new), "now", len(T))
