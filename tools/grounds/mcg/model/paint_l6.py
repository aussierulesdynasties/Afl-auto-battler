# (16 Dec, ORCH 43fdc94f F16 x 1224-1788 y 1236-1356) two paints for the concourse under the boxes, run after paint5.py:
#   python tools/grounds/mcg/model/paint_l6.py
# 1. box_slab: the slab's signs drawn at 80 px a metre (paint5 drew the 45 m tile at 12, so a 0.6 m sign was 7 texels tall
#    and its 0.5 m mark 6 wide: up close in F16 the red board and its mark read as a blur). Same signs, places, colours and
#    mark as paint5.py; ship_mcg.py ships it whole (3600 x 64 is inside a 512 square's area).
# 2. conc_floor: conc_grey is a wall paint (paint4.py runs rain streaks down from every joint); laid flat on the concourse
#    and gangway floors the streaks read as smears (F16's floor). conc_floor is the same tile with the streaks taken out:
#    conc_grey's own joints kept pixel for pixel, the faces between them its plain concrete (its median colour, paint4's two
#    blotch sizes, the same mean). mb.py gives every upward conc_grey face this paint; same tile, same UVs.
import numpy as np, os
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, 'tex') + '/'
R = np.random.default_rng(616)


def _lin(c): c = np.asarray(c, float) / 255.0; return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
def _srgb(l): l = np.clip(l, 0, 1); return 255.0 * np.where(l <= 0.0031308, l * 12.92, 1.055 * l ** (1 / 2.4) - 0.055)
def _Y(l): return l[..., 0] * 0.2126 + l[..., 1] * 0.7152 + l[..., 2] * 0.0722


# ---- 1. box_slab (paint5.py's slab block at 80 px a metre, then its recolour: concrete flat CONC, the lip CONC by ratio) ----
LW, p = 45.0, 80
CONC = np.array((150.0, 152.0, 152.0))   # paint5.py MAINP['CONC'] (paint.py conc_grey)
a = np.zeros((int(0.8 * p), int(LW * p), 3)); a[:] = CONC
lip = _srgb(_lin(CONC) * (_Y(_lin((88, 80, 75))) / _Y(_lin((124, 111, 103)))))
a[:int(0.05 * p)] = lip
def ucols(u0, u1):
    return [int(((u0 + i / p) % LW) * p) for i in range(max(1, int(round((u1 - u0) * p))))]
signs = ((463.039, 466.75, (37, 35, 39)), (476.869, 480.488, (0, 78, 137)), (481.41, 485.087, (16, 84, 121)),
         (494.153, 497.807, (110, 40, 52)), (498.227, 501.93, (59, 56, 57)), (502.299, 504.738, (157, 90, 93)))
y0, y1 = int(0.12 * p), int(0.72 * p); sg = np.zeros(a.shape[:2], bool)
yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
for u0, u1, c in signs:
    for x in ucols(u0, u1): a[y0:y1, x] = c; sg[y0:y1, x] = True
    xc, yc = int((((u0 + u1) / 2) % LW) * p), (y0 + y1) / 2; rr = (xx + 0.5 - xc) ** 2 + (yy + 0.5 - yc) ** 2
    a[rr < (0.25 * p) ** 2] = (240, 240, 240); a[rr < (0.08 * p) ** 2] = c
g = R.normal(0, 1.2, a.shape[:2]) * np.clip(a.mean(2) / 160.0, 0, 1)   # paint5's grain, kept on the signs only
a[sg] += g[sg][:, None]
Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGB').save(OUT + 'box_slab.png'); print('box_slab', a.shape[1], 'x', a.shape[0])

# ---- 2. conc_floor ----
src = np.asarray(Image.open(OUT + 'conc_grey.png').convert('RGB'), float); h, w = src.shape[:2]
J = np.zeros((h, w), bool)   # conc_grey's joints: 3 m along u (cols 0-2, 512-514 of 1024), 1.5 m along v (rows every 256)
for k in range(2): J[:, k * w // 2:k * w // 2 + 3] = True
for k in range(4): J[k * h // 4:k * h // 4 + 3, :] = True


def blot(cells, amp):   # paint4.py's seamless blotches
    f = np.fft.fft2(R.normal(0, 1, (h, w)))
    ky = np.fft.fftfreq(h)[:, None] * h / cells; kx = np.fft.fftfreq(w)[None, :] * w / cells
    g = np.real(np.fft.ifft2(f * np.exp(-(kx ** 2 + ky ** 2) * 1.5))); return g / (np.abs(g).max() + 1e-9) * amp


b = np.median(src[~J], 0) * (1 + blot(4, 0.10) + blot(15, 0.04))[:, :, None] + R.normal(0, 1.2, (h, w))[:, :, None]
b *= src[~J].mean(0) / b[~J].mean(0)   # conc_grey's own mean between the joints
b[J] = src[J]
Image.fromarray(np.clip(b, 0, 255).astype(np.uint8), 'RGB').save(OUT + 'conc_floor.png'); print('conc_floor', w, 'x', h)
