"""More of a ground's far trees drawn leafy: takes the single lumps left in its backdrop out to REACH m and adds them to backdrop_trees.bin.

    python far_crowns.py SLUG PART.glb REACH OUTDIR      e.g. summit summit_backdrop_part2.glb 1500 D:/tmp/out

For a ground whose near trees were already lifted (leafy_trees.py lift) and whose match camera still sees plain lumps on a hill further out.
Writes PART.glb, backdrop_trees.bin and backdrop_trees_col.bin to OUTDIR; look, then copy them in. Run it once: the lumps are gone after.
"""
import os, sys
import numpy as np
import leafy_trees as L

slug, part, reach, out = sys.argv[1], sys.argv[2], float(sys.argv[3]), sys.argv[4]
src = os.path.join(L.ROOT, slug); L.ROOT = os.path.join(out, "_new"); os.makedirs(os.path.join(L.ROOT, slug), exist_ok=True)
L.lift(slug, os.path.join(src, part), os.path.join(out, part), reach); L.colours(slug)
for f, c in (("backdrop_trees.bin", 6), ("backdrop_trees_col.bin", 3)):
    a, b = (np.fromfile(os.path.join(d, f), "<f4").reshape(-1, c) for d in (src, os.path.join(L.ROOT, slug)))
    np.r_[a, b].astype("<f4").tofile(os.path.join(out, f)); print(f, len(a), "+", len(b))
