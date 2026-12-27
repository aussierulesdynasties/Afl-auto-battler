"""unbuilt.py : 126 The Parade is on OpenStreetMap as eight storeys of flats, but it is a building site (one pale slab, dirt and a crane on the aerial;
due 2028), and drawn it was a 27 m blank block across the TV view. Its block in buildings.bin is the slab, 1 m high, until it is built. Safe to run twice."""
import os, numpy as np
F = os.path.join(os.path.dirname(__file__), "..", "..", "..", "assets", "grounds", "norwood", "buildings.bin"); B = np.fromfile(F, "<f4"); i = 0; done = 0
while i + 1 < len(B):
    n = int(B[i]); q = B[i + 2:i + 2 + 2 * n].reshape(-1, 2)
    if B[i + 1] > 20 and np.hypot(*(q.mean(0) - (203, 210))) < 8: B[i + 1] = 1.0; done += 1
    i += 2 + 2 * n
if done: B.tofile(F + ".new"); os.replace(F + ".new", F)
print("lowered", done)
