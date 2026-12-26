"""far_hills.py IN.glb OUT.glb : kunanyi / Mount Wellington, 11 km west of Bellerive Oval, in the dark blue of distance. Its bare summit was painted sandstone and stood pale beige over the Ponting Stand;
the 24 April 2022 photo from the hill has it (73, 105, 151), darker than the sky. The same tone as North Hobart's mountain, a little bluer for the longer way."""
import os, shutil, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from far_land import recolour
from glbkit import Kit
src, out = sys.argv[1:3]; k = Kit(src); p = next(p for p in k.prims if p.mat == "far_land"); C = k.acc(p.src["attributes"]["COLOR_0"]).astype(float)[:, :3]; C /= 65535. if C.max() > 300 else 255. if C.max() > 1.5 else 1.
ss = lambda x: np.clip(x, 0, 1) ** 2 * (3 - 2 * np.clip(x, 0, 1)); blue = (np.array([34, 46, 60]) / 255.) ** 2.2
def fn(P): w = (ss((P[:, 1] - 180) / 320) * ss((np.hypot(P[:, 0], P[:, 2]) - 4000) / 3500))[:, None]; return C * (1 - w) + blue * w
shutil.copyfile(src, out); recolour(out, p.node, fn)
