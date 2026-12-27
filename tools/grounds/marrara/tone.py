"""tone.py FROM_DIR TO_DIR: the pale paints of the land round Marrara taken down, from town.py's and near_land.py's own files to the ground's. In the first film (26 Dec 2026) the pale
concrete of the car parks and every sheet roof burnt out white: the brightness over 118 of the two land maps is pressed to 0.42 of itself, the roofs' paints to 0.7."""
import os, sys, numpy as np
from PIL import Image
A, B = sys.argv[1:3]
def press(a, k=118.0, s=.42): y = a[..., :3] @ [.2126, .7152, .0722]; g = np.where(y > k, (k + (y - k) * s) / np.maximum(y, 1), 1.0); a[..., :3] *= g[..., None]; return a
for f, o in (("near_land_drawn.webp", "near_land.webp"), ("surrounds.webp", "surrounds.webp")):
    im = Image.open(os.path.join(A, f)); a = press(np.asarray(im).astype(float)); Image.fromarray((a + .5).clip(0, 255).astype("u1"), im.mode).save(os.path.join(B, o), quality=90, method=6)
(np.fromfile(os.path.join(A, "roofs.bin"), "<f4") * .7).astype("<f4").tofile(os.path.join(B, "roofs.bin"))
