"""pitch.py IN.webp OUT.webp: the training pitch west of Accor Stadium one even green, and the worn grass south of it one even olive, as in today's aerial (26 Dec 2026).
near_land.py broke them into a dozen patches: the gums' shadows lie over them. The colours are the ones it found itself in the open middle of each."""
import sys
import numpy as np, cv2
from PIL import Image
a = np.array(Image.open(sys.argv[1]).convert('RGBA')); k = a.shape[0] / 2048
for P, at in ((((346, 812), (470, 826), (443, 984), (318, 962)), (420, 900)), (((380, 971), (441, 985), (427, 1072), (352, 1056)), (415, 985))):
    m = np.zeros((a.shape[0] * 4,) * 2, 'u1'); cv2.fillPoly(m, [np.array(np.array(P) * k * 4, 'i4')], 255); w = cv2.resize(m, a.shape[1::-1], interpolation=cv2.INTER_AREA)[..., None] / 255.; c = a[int(at[1] * k), int(at[0] * k), :3].astype(float); print(c); a[..., :3] = a[..., :3] * (1 - w) + c * w
Image.fromarray(a, 'RGBA').save(sys.argv[2], 'WEBP', quality=88, alpha_quality=90, method=6, exact=True)
