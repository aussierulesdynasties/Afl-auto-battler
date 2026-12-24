# Tier fronts, painted last (after paint4.py), from the photos of the empty bowl: the director's photo of the MCC tiers
# under the MELBOURNE CRICKET CLUB sign (10 Dec 2026) and Commons "MCG stands 2.jpg" (2015). Under each tier lip: a
# clean pale band (white at the MCC; elsewhere a pale parapet over a thin dark ribbon), then the dark glazed boxes,
# with pale posts and thin mullions. Clean, never streaked: no photo shows rain streaks or blotches on these walls.
# A black rail stands on every tier lip in front of the first row (both photos).
# Image row 0 is the top of the tile; the wall's v runs from its foot (v = 0) to its top.
import numpy as np, json, os
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, 'tex') + '/'
TILE = json.load(open(OUT + 'tiles.json'))
R = np.random.default_rng(55)


def img(w_m, h_m, ppm=128):
    return np.zeros((int(h_m * ppm), int(w_m * ppm), 4)), ppm


def rows(a, ppm, top_m, bot_m, col):  # paint a horizontal band, measured down from the top of the tile
    a[int(top_m * ppm):int(bot_m * ppm), :, :3] = col; a[int(top_m * ppm):int(bot_m * ppm), :, 3] = 255


def save(n, a, tile, alpha=False):
    # a little grain, no weathering, fading out on dark paint: the recess's (30, 32, 35), lifted about 2x in the game
    # (GroundModels.gd), rendered its 1.2 levels as a +-5 mosaic of 2-3 px blocks (t61e, x 780-1000 y 525-555; the
    # same with its shadows off, t62g). Same draw either way, so the other tiles keep their grain
    g = R.normal(0, 1.2, a.shape[:2]) * np.clip(a[:, :, :3].mean(2) / 160.0, 0, 1)
    a[:, :, :3] += g[:, :, None] * (a[:, :, 3:] > 0)
    out = np.clip(a if alpha else a[:, :, :3], 0, 255).astype(np.uint8)
    Image.fromarray(out, 'RGBA' if alpha else 'RGB').save(OUT + n + '.png'); TILE[n] = tile


def glazing(a, ppm, top_m, bot_m, post_every=None, mullions=True):
    """dark glazed box fronts: slate glass, a mullion every 2 m, a pale post every post_every metres, the boxes'
    balustrade rail 1.1 m above the foot"""
    h, w = a.shape[:2]; y0, y1 = int(top_m * ppm), int(bot_m * ppm)
    g = np.linspace(0, 1, y1 - y0)[:, None, None]
    a[y0:y1, :, :3] = np.array((34, 40, 46)) * (1 - 0.25 * g) + np.array((26, 31, 36)) * 0.25 * g; a[y0:y1, :, 3] = 255
    for x in (np.arange(0, w / ppm, 2.0) if mullions else ()):  # mullions
        xi = int(x * ppm); a[y0:y1, xi:xi + max(2, int(0.04 * ppm)), :3] = (52, 56, 60)
    for x in (np.arange(0, w / ppm, post_every) if post_every else ()):  # posts
        xi = int(x * ppm); a[y0:y1, xi:xi + int(0.6 * ppm), :3] = (150, 152, 150)
    yr = y1 - int(1.1 * ppm); a[yr:yr + max(2, int(0.04 * ppm)), :, :3] = (58, 62, 66)


# the MCC: white band 0.9 m, a shadow line, then the glazed boxes (posts about every 8 m in the photo)
a, p = img(8.0, 3.0); rows(a, p, 0, 0.9, (226, 228, 224)); rows(a, p, 0, 0.04, (150, 152, 150))
glazing(a, p, 0.9, 3.0, 8.0); rows(a, p, 0.9, 0.95, (70, 72, 74)); save('fascia_mcc', a, (8.0, 3.0))
# every other stand: the same pale band (the 2015 photo's band, signage there), then the glazed boxes. (C, 43fdc94f
# 21:50) main's paint: R2's dark band (j2) was a night read, not paint evidence
a, p = img(8.0, 3.0); rows(a, p, 0, 0.9, (204, 206, 206)); rows(a, p, 0, 0.04, (140, 142, 142))
glazing(a, p, 0.9, 3.0, 8.0); rows(a, p, 0.9, 0.95, (70, 72, 74)); save('tier_fascia', a, (8.0, 3.0))
# the metre below (down to the lower tier's back row): the same glass, a dark sill at its foot
a, p = img(2.0, 1.0); glazing(a, p, 0, 1.0, mullions=False); rows(a, p, 0.85, 1.0, (40, 43, 47)); save('tier_wall', a, (2.0, 1.0))
# the rail on each tier lip, the front-row seats seen through it. Cut out (mb.py: glTF MASK), never blended: blended
# it drew as a grey veil. Alpha 0 = the gaps.
def bar(a, p, x0, w, col=(16, 18, 20)):
    xi = int(x0 * p); a[:, xi:xi + max(2, int(w * p)), :3] = col; a[:, xi:xi + max(2, int(w * p)), 3] = 255
# every stand but the MCC (2015 photo): open post-and-rail, a post every 1.5 m, top, middle and bottom rails, no bars
a, p = img(1.5, 1.0); bar(a, p, 0, 0.05)
rows(a, p, 0, 0.05, (20, 22, 24)); rows(a, p, 0.47, 0.51, (20, 22, 24)); rows(a, p, 0.93, 1.0, (20, 22, 24))
save('tier_rail', a, (1.5, 1.0), alpha=True)
# (b3) the Ponsford's L3 front (photo R2, display y 1324-1326 at x 2300-2620): one thin dark rail 0.27-0.31 m over the
# sign's top, ~3 px (0.06 m), no posts R2 can tell from the seat gaps; a 0.03 m post every 1.5 m (a named choice, under
# 1 px at R2's spot) so it does not float in close views. (b3r2) R2's ticks along it are the seat gaps: 22.4 px apart =
# 0.50 m by rays (b 254.49-255.64 at r 114.1), the seat pitch, one width (3-5 px) above and below the rail; the only
# stronger ones are the aisles' edges (display x 2097/2149, 2645/2699) and the row-end seat beside each (b3/posts.py)
# so no posts (43fdc94f 11:09): the rail alone, held at the aisles
a, p = img(1.5, 0.30); rows(a, p, 0, 0.06, (16, 18, 20))
save('tier_rail_po', a, (1.5, 0.30), alpha=True)
# (b5 B) R2's balustrade at the concourse edge behind L1's top row (display y 1932-1950 over the lit doors, x 1500/1525/
# 1700/1740, 0.0205 m per px): a black top rail 2-3 px (0.05 m), a 2 px gap (0.04), a dark line 2 px (0.04), then a
# dark panel down to where L1's top seat backs hide it (0.6-0.8x the lit doors behind it)
# (b5 B2, check A 17:47) re-zeroed on each image's own grass line, R2's top rail stands 7.5 / 9.6 px (x 1500 / 1700) over
# i6's: the top 0.18 m higher (1.28 m from L1's back), the rail 0.07 m (R2's 3-4 px), gap 0.04, line 0.03, then the panel
a, p = img(1.5, 1.28); rows(a, p, 0, 0.07, (16, 18, 20)); rows(a, p, 0.11, 0.14, (18, 20, 22)); rows(a, p, 0.14, 1.28, (40, 42, 46))
save('tier_balus_po', a, (1.5, 1.28), alpha=True)
# the MCC (photo 01 at 1:1): uprights every 0.57 m (28 px at the L2 rail), top and bottom rails, a club badge every
# 4 m (195 px). The badge here is a small placeholder: the real one (about 0.5 m) is step 4 of the MCC plan.
a, p = img(4.0, 1.0); C = (40, 42, 45)
for x in np.arange(0, 4.0, 4.0 / 7): bar(a, p, x, 0.04, C)
rows(a, p, 0, 0.05, C); rows(a, p, 0.92, 1.0, C)
yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]] / p; d = np.hypot(xx - 2.0, yy - 0.45)
a[d < 0.07, :3] = (170, 172, 168); a[d < 0.07, 3] = 255; a[(d < 0.045) & (d > 0.03), :3] = (60, 62, 64)  # badge plate
save('tier_rail_mcc', a, (4.0, 1.0), alpha=True)
# the bank's low rail either side of the plate (photo 01 at x 140-800, y 690-800 and x 2300-3008, y 300-560, 2x:
# step1/zph_rail.png, zph_rrail.png): black posts every 1.25 m, a black top rail and a bottom rail just off the slab,
# clear glass between (the seats seen through it; cut out here, so open), and a round club badge 0.5 m across every
# third panel, pale blue-grey (photo (149-160, 173-184, 203-211)) with a dark rim and monogram ring. (t60h's solid
# panel under it is gone: the stalks it hid are fixed at the seat, step1/mcc_seat.py)
# Painted at the rail's own height (build.py MCC bank_f, 0.55 m; v runs foot to top) so the badge stays round; the
# photo's badge is about 0.73 of the rail's height across.
a, p = img(3.75, 0.55); K = (22, 24, 28)
for x in (0.0, 1.25, 2.5): bar(a, p, x, 0.035, K)
rows(a, p, 0, 0.035, K); rows(a, p, 0.47, 0.505, K)
yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]] / p; d = np.hypot(xx - 1.875, yy - 0.26)
a[d < 0.2, :3] = (165, 178, 212); a[d < 0.2, 3] = 255; a[(d < 0.2) & (d > 0.18), :3] = (40, 44, 52)
a[(d < 0.12) & (d > 0.1), :3] = (60, 66, 80)
save('tier_rail_mcc2', a, (3.75, 1.0), alpha=True)
# L4's front rail (photo 01 at x 1500-2700, 1:1): low, about 0.45 m above the slab edge, dark posts about 1.4 m apart,
# a top rail and a second just above the slab, no badges
a, p = img(2.8, 0.45); C3 = (50, 56, 60)
bar(a, p, 0.0, 0.05, C3); rows(a, p, 0.02, 0.08, C3); rows(a, p, 0.27, 0.32, C3)
save('tier_rail_l4', a, (2.8, 0.45), alpha=True)
# the MCC centre's own stack (build.py MCC): its white slab edges and L4 front, the dark soffits and recess, and the
# glazed storey above L2 (photo 01: slate glass, a mullion every 1.5 m, a transom at door height)
# (t60) the photo's whites are cool, (229, 239, 249) on the walkway wall; (226, 228, 224) rendered them green-white
# (210, 227, 219), so the paint leans blue to cancel the light's green
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (246, 240, 255)); save('mcc_white', a, (2.0, 1.0))
# (t66b) L1's walkway wall and its stair heads: a dimmer lilac grey than the slab whites, photo 01 about 214 in
# luminance at x 1500-1700 y 1759-1792 where mcc_white rendered 236 (step1/colprof.py)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (209, 214, 240)); save('mcc_l1wall', a, (2.0, 1.0))
# the infill panel under the bank's front rail: the shadow under the front row's seats, photo 01 (91, 104, 118) at
# x 300-400, y 762-778 (the panel's own band); (135, 141, 157) rendered (138, 161, 176) there, a pale board (t60g)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (89, 91, 105)); save('mcc_infill', a, (2.0, 1.0))
# the bank's slab edge under its rail: a grey concrete, not the walls' white (photo 01 (203, 215, 224) at x 250-520,
# y 772-790; mcc_white rendered (218, 230, 236) there, t60c)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (229, 224, 242)); save('mcc_slab', a, (2.0, 1.0))
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (30, 32, 35)); save('mcc_dark', a, (2.0, 1.0))
# the drums' return walls and the slots' flight sides, in L4's shade (photo 01: about (172, 181, 189) right of drum 1
# against the drum's own (227, 237, 246); mcc_white rendered them as bright as the drum, t31 218, 236, 227; drums 2
# and 3's walls (151, 158, 165) and (163, 171, 180); t32's (178, 175, 187) rendered x1.0, x1.10, x1.07). Cool grey,
# not lilac: the stair core's box reads (144, 152, 162) in the photo, (166, 157, 168) a lilac prism (t46)
# (t63d) less green: t63c's pier (168, 189, 193) against photo 01's (174, 184, 192) at x 1200-1240 y 420-460
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (164, 160, 171)); save('mcc_wall', a, (2.0, 1.0))
# (t63e) the recess wall behind a drum's slot: photo 01 (69, 74, 85) at x 1290-1330 y 460-500, mcc_wall's shade ratio
# (t64) warmer: (68, 65, 77) rendered (75, 91, 112), blue (t63e), so scaled by photo over game
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (62, 51, 57)); save('mcc_well', a, (2.0, 1.0))
# (t64) the drums' cylinders: photo 01 (221, 231, 241) at x 1075-1170 y 507-533, where mcc_white rendered them clipped
# (242, 249, 255); the L4 fascia beside them stays mcc_white, which matches (236, 243, 255 against 235, 242, 248)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (232, 221, 242)); save('mcc_drum', a, (2.0, 1.0))
# the core's stair housing: neutral pale concrete (photo 01: its faces 0.69-0.80 of the white soffit beside it, with no
# tint of their own; mcc_wall rendered it (158, 178, 179) against the white's (204, 224, 209), blue-grey, t50)
# (t61c) rendered x(0.98, 1.05, 1.03) at t61b, green against the photo's blue-lit front (178, 194, 214); its side in
# shade (128, 134, 145) and its lit top (215, 219, 224, the top rendered x(1.10, 1.17, 1.20)) their own paints
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (182, 185, 208)); save('mcc_box', a, (2.0, 1.0))
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (131, 128, 141)); save('mcc_box_s', a, (2.0, 1.0))
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (196, 187, 187)); save('mcc_box_t', a, (2.0, 1.0))
# the far-left bank's end wall: a cooler pale concrete, photo 01 (175, 185, 195) at x 20-120, y 680-760, where
# mcc_box rendered (160, 175, 166) (t57); (179, 175, 190) rendered (170, 183, 182) (t58)
# (t60) (182, 176, 204) read lilac (t59); less blue. Its undersides, risers and front end a shade darker, as the photo's
# (t60d) measured on the wall's own face (step1/fpx.py at 317.11: x 55-150, y 688-772; t60b's box was on the rails
# and treads): the photo (175, 184, 194), (185, 186, 222) rendered (177, 198, 223), far too blue
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (183, 173, 193)); save('mcc_cheek', a, (2.0, 1.0))
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (110, 108, 122)); save('mcc_cheek_d', a, (2.0, 1.0))
# the bank aisle's and the dog-leg's steps: pale blue-grey concrete (photo 01 at x 365-410, y 662-710: (209, 223, 236)
# lit, (181, 199, 215) in shade); mcc_white rendered (225, 237, 242) there (t60)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (213, 213, 237)); save('mcc_step', a, (2.0, 1.0))
# (t61) their risers a shade darker, so the steps read as steps (photo 01: the dog-leg's risers (155, 180, 190) under
# the landing's (220, 232, 245), 0.72; t60h's one colour on riser and tread read as a ramp)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (153, 153, 171)); save('mcc_step_r', a, (2.0, 1.0))
# L4's far-left aisle's risers: a light neutral grey under white nosings (photo 01 along the aisle: risers (180, 194, 200)
# under (222, 232, 240); mcc_step rendered (191, 209, 221) there, t61)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (196, 192, 209)); save('mcc_step_m', a, (2.0, 1.0))
# the bank's slab edge's dark band under its white (photo 01 at x 400-600, y 784-797: (87, 89, 84), neutral; (97, 91,
# 90) rendered (95, 102, 108), t61b; this rendered (87, 92, 87), t61c)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (89, 79, 70)); save('mcc_slab_d', a, (2.0, 1.0))
# the MCC's treads and risers between its seat rows: pale concrete (photo 01 at x 360-640, y 260-480, between L4's
# rows; the bowl's dark tread made 40% of the tier navy, t45)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (200, 202, 198)); save('mcc_tread', a, (2.0, 2.0))
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (176, 178, 176)); save('mcc_tread_riser', a, (2.0, 2.0))
# (17 Dec G5 paint, fec7e660) his G5 "these floor textutes are bad, very difficult to tell the depth": the MCC's treads and
# risers were one flat colour, and a plane with no texture shows no perspective. Photo 09 (MCG, Sep 2026, public domain,
# USMC/DVIDS; its stepped concrete aisle): pale concrete with a fine even grain, faint stains, soft dark scuffs, specks, a
# hairline crack. Each tile keeps its colour above as its mean and takes that variation: 2 m square at 256 px a metre
# (his camera is 4-9 m off these treads: 4 mm a texel), seamless, from its own fixed seed.
_N, _M = 512, 2.0
_f = np.fft.fftfreq(_N); _F2 = _f[:, None] ** 2 + _f[None, :] ** 2


def _blur(a, sig):  # periodic Gaussian blur, sig in texels (FFT: the tile stays seamless)
    return np.real(np.fft.ifft2(np.fft.fft2(a) * np.exp(-2 * np.pi ** 2 * sig ** 2 * _F2)))


# photo 09's concrete, octave by octave (band std as % of the mean, at our 4 mm texel; its 1 mm pixels box-averaged):
# 4-8 mm 1.2, 8-16 mm 0.6, 16-32 mm 0.45, 32-64 mm 0.42; past that the photo's light falls off, so the stains (its aisle:
# faint darker patches a hand to a stride across) are set on its aisle by eye: 6-13 cm 0.45-0.5, 26 cm 1.2, 51 cm 2.0
_BANDS = ((1, 1.2), (2, 0.6), (4, 0.45), (8, 0.42), (16, 0.45), (32, 0.5), (64, 1.2), (128, 2.0))


def _concrete(base, seed):
    rng = np.random.default_rng(seed)
    m = np.ones((_N, _N))
    for sg, pc in _BANDS:  # each octave: white noise, band-passed (blur sg / 2 minus blur sg), set to photo 09's std
        w = rng.normal(0, 1, (_N, _N)); b = (w - _blur(w, 1)) if sg == 1 else (_blur(w, sg / 2) - _blur(w, sg))
        m += b * (pc / 100 / b.std())
    sc = np.zeros((_N, _N))  # scuffs (photo 09: soft dark marks 1-3 cm, shoe rubber), ~20 a square metre, up to ~10% darker
    for _ in range(80):
        y, x = rng.uniform(0, _N, 2); ang = rng.uniform(0, np.pi); ln = rng.uniform(1, 3.5); k = rng.uniform(0.5, 1.0)
        for t in np.linspace(-ln, ln, 8):
            sc[int(y + t * np.sin(ang)) % _N, int(x + t * np.cos(ang)) % _N] = k
    sc = _blur(sc, 1.3); m -= sc * (0.10 / sc.max())
    sp = rng.random((_N, _N)) < 0.003; m[sp] -= rng.uniform(0.05, 0.15, sp.sum())  # dark specks
    y, x = rng.uniform(0, _N, 2); ang = rng.uniform(0, np.pi)  # a hairline crack: a walk 0.5-1.5 m, 1 texel, -6% (one a tile)
    for _s in range(int(rng.uniform(0.5, 1.5) * _N / _M)):
        ang += rng.normal(0, 0.18); y = (y + np.sin(ang)) % _N; x = (x + np.cos(ang)) % _N
        m[int(y), int(x)] *= 0.94
    m /= m.mean()
    return np.clip(np.array(base, float)[None, None, :] * m[..., None], 0, 255).round().astype(np.uint8)


for _n, _base, _seed in (('mcc_tread', (200, 202, 198), 1705), ('mcc_tread_riser', (176, 178, 176), 1706)):
    Image.fromarray(_concrete(_base, _seed), 'RGB').save(OUT + _n + '.png'); TILE[_n] = (_M, _M)
# (17 Dec G5 nose paint, fec7e660) his G5, fix round: the step edges' own tiles, in the treads' concrete: the pale line on
# each MCC row's front edge (also an aisle nosing's pale metal edge) and the aisle steps' dark grip strip (photo 09)
for _n, _base, _seed in (('mcc_tread_nose', (236, 238, 234), 1707), ('mcc_grip', (124, 123, 127), 1708)):
    Image.fromarray(_concrete(_base, _seed), 'RGB').save(OUT + _n + '.png'); TILE[_n] = (_M, _M)
# the recess's back wall behind the bank (photo 01: the dark rooms behind the drums, about (56, 56, 59)). Its own
# material: it faces the ground, not down, so the soffits' fit turned it maroon (s2: 70, 53, 70)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (30, 32, 35)); save('mcc_recess', a, (2.0, 1.0))
# L3's soffit over the glazed storey: lighter in photo 01 (about (62, 65, 58)) than the concourse's ceiling (45, 44, 45),
# so its own material for its own fit
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (30, 32, 35)); save('mcc_soffit', a, (2.0, 1.0))
# the solid slate balustrade on L2's front right of the plate (photo 01, x 2496 on: about (88, 104, 129) at x 2900)
# (painted warmer than that: the shade there renders it greener and bluer, round 3 85,127,159 against the photo's 90,106,132)
# (own F35, 16 Dec) 2x lighter: f35 rendered (93, 86, 107) as (34, 39, 52) against photo 01's (92, 106, 130) there
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (189, 178, 200)); save('mcc_panel', a, (2.0, 1.0))
# the grey strip under L2's white band (photo 01, about (85, 88, 87))
# (painted warmer than that: the shade renders it cyan, t4 99,117,120 against the photo's 90,94,87 under L3)
# (t64c) less green: t64b rendered it (86, 92, 87) against the photo's (88, 88, 86) (pxcol.py)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (82, 67, 57)); save('mcc_grey', a, (2.0, 1.0))
# The glazed storey over L2 and the lounge's glass behind L3, as photo 01 shows them (t65, Round C): not one pattern
# repeated pane to pane (t64c: an even speckled reflection, pale pixels 4-6% where the photo has 26-42%), but each thing
# at its own bearing, as the concourse's back wall: the stand across mirrored in the glass, brightest where the photo is,
# and through it the rooms: their dark ceilings and downlights, pale wall returns and door frames, the lobby's doors and
# exit sign, framed pictures on a green wall; in panes 1.25 m wide, each a little tilted from the next, between thin
# pale frames. Empty rooms: (t65b) people, banners and loose shapes read as cut-outs and blocks, and the crowd is gone.
# One tile spans an eleventh of the wall's circle (u = bearing x radius, build.py run), so each lands where the photo has
# it. Read off the photo at the fence camera (step1/glbox.py on gl2_tab.txt, gl3_tab.txt: boxes in bearing and height,
# each its photo median; reflmeas.py: the mirrored stand's median in bands, bucket by bucket, its 10th and 90th
# percentile L). The photo's storey is 2.55 m sill to head where the game's is 2.28 (build.py MCC glaze), so its heights
# are scaled to the game's. Painted in the photo's colours, then through the glass's response (glassfit2.py: the
# darkest tenth, median and top tenth knots) and each bearing's own gain (the light under the slab differs along it:
# t64c rendered x0.93 at 319.5, x0.81 at 333.5, x0.70 at 345 of the fit; the bay right of the centre pier x1.12-1.29).
GSPAN = 360.0 / 11; GB0 = 315.5  # the tile's bearings: GB0 to GB0 + GSPAN
_RK = ((6, 35, 69, 155), (18, 37, 75, 162), (38, 76, 170)); _PK = ((0, 15, 67, 195), (0, 8, 53, 167), (0, 31, 167))
def gpaint(T):  # render-space colour (photo 01) to the glass's paint, per channel; above the top knot on its last slope
    out = np.empty_like(T)
    for ch in range(3):
        r, q = np.array(_RK[ch], float), np.array(_PK[ch], float); s = (q[-1] - q[-2]) / (r[-1] - r[-2])
        out[..., ch] = np.where(T[..., ch] > r[-1], q[-1] + (T[..., ch] - r[-1]) * s, np.interp(T[..., ch], r, q))
    return np.clip(out, 0, 255)
def gwall(d, top, foot, ppm, grid, hband, hmap, boxes, ceil=0.0, seed=7):
    """the wall d m behind the fence, its v fitted from foot(b) to top: (render-space image, column bearings).
    grid: (bearing, band colours top first..., p10, p90) from reflmeas.py over photo heights hband; hmap: photo height
    to the game's; ceil: the dark ceiling strip's depth under the head (m), a downlight in it each pane"""
    rr = 74.51 + d; W = 2 * np.pi * rr / 11; w = int(W * ppm); fmin = min(foot(b) for b in np.arange(GB0, GB0 + GSPAN, 0.5))
    h = int((top - fmin) * ppm); rg = np.random.default_rng(seed)
    bc = GB0 + (((np.arange(w) + 0.5) / w * GSPAN - GB0) % GSPAN)  # each column's bearing
    fb = np.array([foot(b) for b in bc]); H = top - (np.arange(h)[:, None] + 0.5) / h * (top - fb[None, :])  # each pixel's height
    S = bc * np.pi / 180 * rr; B = np.broadcast_to(bc, (h, w))  # metres along the wall
    # the mirrored stand: each band's median, bearing to bearing and up the wall
    G = np.array([g[0] for g in grid]); nb = len(grid[0]) - 3
    cols = np.array([[g[1 + k] for k in range(nb)] for g in grid], float)[:, ::-1]  # (n, nb, 3), foot first
    cb = np.stack([np.stack([np.interp(bc, G, cols[:, k, ch]) for ch in range(3)], -1) for k in range(nb)])  # (nb, w, 3)
    hc = [hmap(hband[0] + (k + 0.5) * (hband[1] - hband[0]) / nb) for k in range(nb)]
    t = np.clip((H - hc[0]) / (hc[-1] - hc[0]) * (nb - 1), 0, nb - 1); i0 = np.minimum(t.astype(int), nb - 2); f = (t - i0)[..., None]
    X = np.arange(w)[None, :].repeat(h, 0)
    T = cb[i0, X] * (1 - f) + cb[i0 + 1, X] * f
    # its rows at one slant, a dark gap under each, the seats' pale tops, a head here and there; as strong as the
    # photo's spread there (p90 - p10 over the median)
    spread = np.interp(bc, G, [(g[-1] - g[-2]) / max(30.0, np.mean(g[1:1 + nb])) for g in grid])
    # (t65 look) soft: at full strength the rows read as hatching and the heads as a barcode (gtest/look_l2.png)
    amp = np.clip(spread / 2.2, 0.2, 0.7)[None, :]
    # (t65b) each seat or person across its own shade, a seat wide (0.075 m) by a row (0.16 m), rows offset half a seat,
    # a dark gap under half of them, in fuller and emptier patches 0.7 m by 0.5 m: t65's one dark gap and pale top a row,
    # unbroken along the wall, read as diagonal hatching (t65_glR.png) where photo 01's mirrored stand is mottled
    # (t65b) in panes 1.25 m wide (photo 01: a thin pale frame every 60-80 px at the frame's scale, 57 px/m at L2), each
    # pane a little tilted from the next: its reflection shifted and its brightness off by up to 12%, edge to hard edge
    PW = 1.25; pn = (S // PW).astype(int); po = rg.uniform(-0.12, 0.12, 4000)[pn % 4000]
    pt = 0.16; yr = H - 0.12 * S[None, :] + rg.uniform(0, 0.5, 4000)[pn % 4000][None, :]
    v = (yr % pt) / pt; ri = (yr // pt).astype(int) + 4000
    S2 = np.broadcast_to(S, (h, w)); ci = ((S2 + 0.0375 * (ri % 2)) // 0.075).astype(int)
    key = (ri % 400, ci % 2000); m = rg.normal(0, 0.28, (400, 2000))[key]
    m = np.where((v < 0.22) & (rg.random((400, 2000)) < 0.5)[key], -0.3, m)
    m += rg.uniform(-0.2, 0.2, (100, 300))[(yr // 0.5).astype(int) % 100, (S2 // 0.7).astype(int) % 300]
    inn = np.zeros((h, w), bool)  # what is inside, seen through the glass: the reflection over it fainter
    def at(b0, b1, h0, h1):
        return (B >= b0) & (B < b1) & (H >= h0) & (H < h1)
    mdeg = 180 / (np.pi * rr)  # one metre along the wall, in degrees
    # (t65b) no people, banners or loose shapes: t65's read as paper cut-outs, white streaks and placeholder blocks
    for k, b0, b1, h0, h1, col in boxes:
        h0, h1 = hmap(h0), hmap(h1)
        if k == 'fr':  # a door frame seen through the glass, half its colour over the room's (t65: hard white lines on
            b1 = max(b1, b0 + 0.035 * mdeg); s = at(b0, b1, h0, h1)  # black that read as goalposts)
            T[s] = 0.55 * np.array(col, float) + 0.45 * T[s]; inn |= s; continue
        T[at(b0, b1, h0, h1)] = col; inn |= at(b0, b1, h0, h1)
        if k == 'dl':  # downlights along the ceiling, every 0.6 m
            hm = 0.5 * (h0 + h1); n = (S - b0 / mdeg) % 0.6
            T[at(b0, b1, h0, h1) & (np.hypot(n - 0.3, (H - hm) * 2.0) < 0.05)] = (240, 230, 200)
    T = T * ((1 + amp * m * np.where(inn, 0.35, 1.0)) * (1 + po[None, :]))[..., None]
    if ceil > 0:  # the room's dark ceiling under the head, a downlight in it mid-pane
        cs = H > top - ceil; T[cs] = (36, 37, 39)
        T[cs & (np.hypot((S % PW) - PW / 2, (H - (top - ceil / 2)) * 1.6) < 0.06)] = (240, 230, 200)
    T[np.broadcast_to((S % PW) < 0.045, (h, w))] = (150, 152, 150)  # the pane frames, thin and pale
    return T, bc, W, (top - fmin)
# (w3 glass, ORCH 16 Dec 08:15) the MCC's glass as the photos' (photo 01 / R2): dark glass and the room behind it at
# true scale, not gwall's mirrored stand (its seat cells shipped at 3 x 6 texels and drew as a blocky mosaic, lit by the
# rooms' lamps orange-brown; the lounge's mirrored sky one bright blotch). Bottom to top: a dark floor zone, the back
# wall (a panel joint every 2.4 m), the dark ceiling with rows of light strips running along the room (fittings 1.2 m
# long, 0.3 m apart; a deeper row reads lower and thinner from the field); photo 01's rooms, doors, frames, exit signs
# and downlights (the glbox.py boxes) where it has them; the pane frames sharp. Painted straight in render terms over
# GROOM_K, what patch A's lamps give back per channel (w3 g1: the box's wall painted 108, 54, 25 drew 73, 45, 18), not
# through gpaint and the bearing gains (fit to the mirrored stand under the old light: orange, mauve and gold panels).
GROOM_K = (0.70, 0.80, 0.72)
# the lounge measured on its own (w3 g2, F26 under patch A: wall painted 71, 60, 62 drew 78, 67, 74; floor 40, 35, 40
# drew 50, 40, 48): render = paint x slope + offset per channel (its MATERIAL_FIX colour 1.38, 1.46, 1.66 tips it blue)
GROOM_FIT = {'mcc_lounge': ((0.903, 1.08, 1.18), (13.9, 2.2, 0.7))}
def gsave_room(n, T, bc, W, th, gain=None):  # (w3 glass) groom's render-space colours, one level all along
    k, o = GROOM_FIT.get(n, (GROOM_K, (0, 0, 0)))
    P = (T - np.array(o)[None, None, :]) / np.array(k)[None, None, :]
    Image.fromarray(np.clip(P, 0, 255).astype(np.uint8), 'RGB').save(OUT + n + '.png'); TILE[n] = (W, th)
def groom(d, top, foot, ppm, hmap, boxes, cz=0.25, seed=7):
    rr = 74.51 + d; W = 2 * np.pi * rr / 11; w = int(W * ppm); fmin = min(foot(b) for b in np.arange(GB0, GB0 + GSPAN, 0.5))
    h = int((top - fmin) * ppm)
    bc = GB0 + (((np.arange(w) + 0.5) / w * GSPAN - GB0) % GSPAN)
    fb = np.array([foot(b) for b in bc]); H = top - (np.arange(h)[:, None] + 0.5) / h * (top - fb[None, :])
    S = bc * np.pi / 180 * rr; B = np.broadcast_to(bc, (h, w)); S2 = np.broadcast_to(S, (h, w))
    U = (H - fb[None, :]) / (top - fb[None, :])  # 0 at the foot, 1 at the head
    T = np.empty((h, w, 3)); T[:] = (50, 48, 45)  # the back wall
    T[U < 0.30] = (28, 28, 29)  # the floor zone: furniture and floor in shade
    T[(U >= 0.30) & (U < 0.33)] = (38, 37, 36)  # the wall's skirting line
    T[((S2 % 2.4) < 0.03) & (U >= 0.30) & (U < 1 - cz)] = (38, 37, 35)  # its panel joints
    T[U >= 1 - cz] = (26, 27, 29)  # the ceiling
    def at(b0, b1, h0, h1):
        return (B >= b0) & (B < b1) & (H >= h0) & (H < h1)
    mdeg = 180 / (np.pi * rr)
    for k, b0, b1, h0, h1, col in boxes:  # photo 01's own: rooms, doors, frames, signs, downlights, at their bearings
        h0, h1 = hmap(h0), hmap(h1)
        if k == 'fr':
            b1 = max(b1, b0 + 0.035 * mdeg); T[at(b0, b1, h0, h1)] = col; continue
        T[at(b0, b1, h0, h1)] = col
        if k == 'dl':
            hm = 0.5 * (h0 + h1); n = (S - b0 / mdeg) % 0.6
            T[at(b0, b1, h0, h1) & (np.hypot(n - 0.3, (H - hm) * 2.0) < 0.05)] = (240, 230, 200)
    # the ceiling's light strips, three rows: (height under the head as a share of the ceiling zone, thickness m, colour)
    ceil_h = cz * (top - fb[None, :])
    for f_, th_, col_, off_ in ((0.18, 0.055, (236, 231, 214), 0.0), (0.50, 0.042, (214, 209, 194), 0.5), (0.78, 0.032, (188, 184, 172), 0.25)):
        zc = top - f_ * ceil_h
        on = ((S2 + off_ * 1.5) % 1.5) < 1.2
        T[(np.abs(H - zc) < th_ / 2) & on] = col_
    T[np.broadcast_to((S % 1.25) < 0.045, (h, w))] = (118, 120, 118)  # the pane frames, thin and pale
    return T, bc, W, (top - fmin)
def gsave(n, T, bc, W, th, gain):  # render-space image over each column's gain (bearings, (r, g, b) ratios), painted
    Gb = np.array([g[0] for g in gain]); gr = np.stack([np.interp(bc, Gb, [g[1][ch] for g in gain]) for ch in range(3)], -1)
    P_ = gpaint(T / gr[None, :, :])
    Image.fromarray(P_.astype(np.uint8), 'RGB').save(OUT + n + '.png'); TILE[n] = (W, th)
# the mirrored stand in the storey (reflmeas.py 26.8 13.35 15.8 3: bearing, top, middle, foot band, p10, p90 of L)
G2 = ((318.78, (67, 68, 79), (148, 150, 163), (105, 118, 116), 54, 182), (319.43, (102, 100, 104), (95, 101, 103), (84, 89, 86), 67, 186),
      (320.10, (133, 130, 135), (64, 72, 65), (59, 68, 64), 51, 182), (320.76, (105, 112, 120), (82, 91, 78), (87, 103, 99), 61, 154),
      (322.75, (90, 93, 88), (108, 111, 109), (114, 102, 91), 43, 121), (323.41, (82, 85, 78), (106, 109, 106), (118, 120, 119), 46, 123),
      (324.08, (55, 58, 54), (48, 48, 51), (53, 57, 61), 38, 121), (324.74, (75, 78, 65), (49, 50, 53), (63, 69, 73), 38, 140),
      (325.40, (72, 76, 64), (44, 45, 49), (33, 33, 39), 32, 136), (326.05, (84, 92, 92), (154, 163, 169), (72, 84, 84), 57, 196),
      (326.70, (78, 83, 84), (123, 131, 135), (97, 110, 106), 63, 202), (327.35, (83, 87, 83), (99, 106, 106), (139, 154, 154), 62, 202),
      (329.96, (69, 73, 73), (99, 103, 99), (90, 92, 89), 50, 127), (330.61, (80, 83, 78), (87, 89, 86), (106, 112, 111), 59, 134),
      (331.26, (80, 83, 79), (80, 78, 78), (97, 104, 109), 55, 127), (331.91, (78, 81, 82), (106, 107, 95), (107, 113, 116), 61, 133),
      (332.55, (66, 70, 74), (80, 83, 89), (82, 86, 94), 51, 121), (333.18, (62, 67, 72), (66, 69, 81), (70, 70, 76), 46, 110),
      (333.82, (75, 78, 84), (68, 72, 80), (81, 84, 95), 49, 132), (334.45, (66, 63, 61), (56, 58, 67), (73, 73, 80), 41, 126),
      (335.08, (51, 49, 45), (40, 40, 42), (67, 73, 74), 35, 107), (336.97, (49, 53, 56), (85, 99, 111), (55, 59, 66), 42, 117),
      (337.60, (60, 68, 69), (82, 95, 107), (59, 63, 71), 44, 108), (338.23, (61, 68, 70), (81, 90, 97), (64, 73, 90), 47, 111),
      (338.85, (71, 82, 94), (72, 77, 81), (65, 67, 77), 48, 107), (339.46, (59, 63, 64), (73, 76, 74), (76, 83, 91), 45, 106),
      (340.07, (63, 70, 75), (70, 80, 91), (78, 80, 87), 46, 107), (340.68, (63, 69, 70), (69, 78, 87), (56, 61, 64), 43, 100),
      (341.28, (66, 74, 72), (66, 73, 80), (69, 68, 72), 48, 104), (341.89, (43, 46, 44), (46, 48, 46), (38, 38, 41), 34, 91),
      (343.68, (66, 74, 77), (84, 91, 94), (75, 79, 81), 46, 113), (344.27, (66, 74, 73), (67, 75, 77), (70, 75, 79), 47, 111),
      (344.87, (67, 77, 80), (58, 63, 67), (56, 58, 65), 38, 101), (345.45, (45, 47, 45), (35, 36, 36), (44, 46, 51), 28, 79),
      (346.04, (45, 47, 44), (30, 29, 31), (55, 59, 67), 27, 87), (346.61, (47, 49, 46), (30, 30, 32), (47, 50, 50), 27, 62),
      (347.16, (49, 49, 46), (38, 40, 36), (54, 56, 55), 27, 131))
# what is in it (glbox.py on gl2_tab.txt): kind, bearings, photo heights (a band: two ends and its depth), photo colour
GB2 = (('b', 318.573, 321.716, 13.345, 14.488, (87, 93, 86)),  # the left bay's room: its green wall, framed pictures
       ('pic', 318.700, 319.173, 13.899, 14.424, (94, 104, 95)), ('pic', 320.161, 320.437, 13.882, 14.461, (99, 112, 102)),
       ('pic', 320.459, 320.713, 13.862, 14.440, (108, 119, 108)), ('pic', 320.769, 321.012, 13.826, 14.402, (105, 121, 114)),
       ('pic', 321.066, 321.321, 13.834, 14.394, (114, 123, 109)),
       ('b', 322.413, 323.524, 13.150, 15.969, (101, 102, 98)), ('b', 322.390, 322.844, 13.177, 14.428, (44, 45, 49)),  # a pale wall, its doorway
       # the lobby: a pale bulkhead, dark glass, the exit sign, the transom, the glass doors and their frames
       ('b', 323.492, 325.703, 15.417, 15.847, (78, 81, 68)), ('b', 323.512, 325.721, 14.342, 15.417, (42, 43, 46)),
       ('b', 323.968, 324.168, 14.420, 14.622, (93, 129, 102)), ('b', 323.528, 325.735, 14.170, 14.342, (175, 180, 182)),
       ('b', 323.565, 325.749, 13.197, 14.169, (53, 57, 61)),
       ('fr', 324.066, 324.088, 13.243, 14.220, (160, 165, 168)), ('fr', 324.551, 324.573, 13.204, 15.424, (160, 165, 168)),
       ('fr', 324.655, 324.678, 13.197, 14.169, (160, 165, 168)), ('fr', 325.136, 325.158, 13.160, 15.368, (160, 165, 168)),
       ('b', 327.553, 328.315, 13.080, 15.720, (111, 116, 104)), ('b', 328.057, 328.253, 14.030, 15.487, (46, 45, 46)),  # pale wall, dark slot
       ('b', 328.965, 329.367, 13.181, 15.722, (77, 79, 79)), ('fr', 329.378, 329.400, 13.161, 15.696, (150, 152, 150)),
       ('b', 334.666, 335.488, 13.336, 15.336, (50, 49, 47)), ('dl', 334.676, 335.456, 14.936, 15.168, (54, 47, 43)),  # a dark room, its lights
       ('b', 341.710, 342.671, 13.230, 14.768, (43, 43, 44)), ('dl', 341.733, 342.485, 14.660, 14.838, (39, 40, 40)),  # the right bay's dark room
       ('fr', 342.512, 342.572, 13.184, 14.655, (150, 152, 150)),
       ('b', 345.358, 346.884, 14.037, 14.373, (33, 34, 34)), ('dl', 345.358, 346.884, 14.127, 14.351, (31, 32, 33)))  # far right's ceiling
h2 = lambda h: float(np.clip(13.30 + (h - 13.30) * 2.28 / 2.55, 13.30, 15.58))  # the photo's storey to the game's
T, bc, W, th = groom(26.8, 15.58, lambda b: 13.30, 80, h2, GB2)  # (w3 glass) was gwall(..., G2, (13.35, 15.8), h2, GB2, ceil=0.22)
# (17 Dec A7, fec7e660) his A7 "wtf are these window textures": photo 01 (2025) shows the L2 glass as a mirror of the
# far stand, a crowd in clumps (dark coats, navy, brown, a few pale, gold and blue ones; ~10-15 cm soft blobs on the glass) on pale
# grey seat rows about 0.15 m apart, whole bays empty, the rooms behind barely seen, small warm downlights in their ceilings. The three rows of light strips
# out (flat pale-blue bars across every ceiling); the room kept faintly (20% over the wall zone, 35% at the ceiling and
# floor) under G2's mirrored stand (per bearing, its top, middle and foot colours read off photo 01) as that crowd.
_h, _w = T.shape[:2]; _U = 1 - (np.arange(_h)[:, None] + 0.5) / _h + 0 * np.arange(_w)[None, :]
_cz = lambda _c: np.all(np.abs(T - np.array(_c, float)) < 0.5, axis=2)
# (fix round) photo 01 at b 322.4-325.75 and 327.55-328.3 is not glass over a room: pale walls with a dark doorway each,
# and between them the lobby's entrance (pale bulkhead, dark panes, a pale door head, glass doors in pale frames). A wall
# mirrors no crowd, and the photo shows none in the lobby's dark panes either: no mirror over them (_sol, below). The door
# head was painted 1.7 times paler than the wall it is part of (a floating bar from his camera): it, the bulkhead and
# whatever room paint (ceiling, back wall, floor) shows in those spans are the wall's own tone.
_Bb = bc[None, :] % 360 + 0 * _U
_lob = (_Bb >= 322.413) & (_Bb < 325.749); _wr = (_Bb >= 327.553) & (_Bb < 328.315); _sol = _lob | _wr
_s0 = (_cz((236, 231, 214)) | _cz((214, 209, 194)) | _cz((188, 184, 172))); _st = _s0 & _sol
for _k in range(1, 16):  # a light strip over a wall or a pane there: whatever is under it (the paint just below)
    _ok = _st & ~np.roll(_s0, -_k, 0); T[_ok] = np.roll(T, -_k, 0)[_ok]; _st &= ~_ok
T[_s0 & ~_sol] = (26, 27, 29)
for _zn, _wc in ((_lob, (101, 102, 98)), (_wr, (111, 116, 104))):
    for _c in ((26, 27, 29), (50, 48, 45), (28, 28, 29), (38, 37, 36), (38, 37, 35), (175, 180, 182), (78, 81, 68)):
        T[_zn & _cz(_c)] = _wc
_pm = _w / W; _S = (np.arange(_w)[None, :] + 0.5) / _pm + 0 * _U; _Z = _U * th
_pl = np.all(np.abs(T - np.array((26, 27, 29), float)) < 0.5, axis=2)[..., None]
for _u, _off in ((0.88, 0.0), (0.80, 0.6)):  # downlights 1.2 m apart in two rows, only on the plain ceiling
    # (polish) each a soft glow (was a hard 6-texel disc: a blocky octagon from 3 m)
    _d = np.exp(-(np.hypot((_S + _off) % 1.2 - 0.6, _Z - _u * th) / 0.032) ** 2)[..., None] * _pl
    T[:] = T * (1 - _d) + np.array((230.0, 215.0, 180.0)) * _d
_gb = np.array([g[0] for g in G2]); _bb = bc % 360
_col = [np.stack([np.interp(_bb, _gb, [g[k][ch] for g in G2]) for ch in range(3)], -1) for k in (1, 2, 3)]  # top, middle, foot
_col = [np.stack([np.convolve(np.pad(c[:, ch], 120, mode='wrap'), np.ones(241) / 241, 'valid') for ch in range(3)], -1) for c in _col]  # over 3 m: photo 01's point samples jump 3x between rooms and mirror
_R = np.where(_U[..., None] >= 0.33, _col[1][None] * (1 - np.clip((_U[..., None] - 0.5) / 0.33, 0, 1)) + _col[0][None] * np.clip((_U[..., None] - 0.5) / 0.33, 0, 1),
              _col[2][None] * (1 - np.clip(_U[..., None] / 0.33, 0, 1)) + _col[1][None] * np.clip(_U[..., None] / 0.33, 0, 1))
_rg = np.random.default_rng(1217)
# photo 01: each 1.25 m pane mirrors the stand at its own slight angle, so the seat rows run up to the right at a slant
# that steps at every joint (about 27 degrees); at his A7 camera a pane is as big on screen as in photo 01, so photo 01's sizes on the glass:
# pale seat rows ~15 cm apart, people ~10-15 cm soft dark blobs, in clumps with whole bays of grey empty seats; all of it soft (a mirror
# through the pane), muted (dark coats, navy, brown, a few pale, faint gold and blue)
_np_ = int(_S.max() / 1.25) + 2; _pi = np.floor(_S / 1.25).astype(int)
_sl = _rg.uniform(0.38, 0.62, _np_)[_pi]; _of = _rg.uniform(0.0, 0.14, _np_)[_pi]; _pb = _rg.uniform(0.93, 1.07, _np_)[_pi]
_RP, _SP = 0.15, 0.10  # photo 01 at his A7 camera's scale (a pane ~175 px wide on a 1080p screen in both): rows 15 cm, seats 10 cm
_zr = _Z - _sl * (_S - _pi * 1.25) + _of; _ri = np.floor(_zr / _RP).astype(int); _fz = _zr / _RP - _ri
_si = np.floor(_S / _SP).astype(int); _fx = _S / _SP - _si
_ri -= _ri.min(); _nr, _ns = _ri.max() + 1, _si.max() + 1
def _blur(_a, _sy, _sx):  # a Gaussian blur, _sy x _sx texels (in frequency; the picture wraps, as the tile does)
    _g = np.exp(-2 * np.pi ** 2 * ((_sy * np.fft.fftfreq(_a.shape[0])[:, None]) ** 2 + (_sx * np.fft.rfftfreq(_a.shape[1])[None, :]) ** 2))
    return np.fft.irfft2(np.fft.rfft2(_a, axes=(0, 1)) * (_g[..., None] if _a.ndim == 3 else _g), s=_a.shape[:2], axes=(0, 1))
_cl = _blur(_rg.standard_normal((_nr, _ns)), 1.8, 4.5)  # clumps: soft patches ~5 rows x 10 seats, taken inside, empty grey seats between
_occ = np.clip(0.5 + 2.5 * (_cl - np.quantile(_cl, 0.42)) / _cl.std(), 0.04, 0.96)  # photo 01: over half the seats taken, in clumps
_J = _rg.uniform(-0.22, 0.22, (_nr, _ns)); _A = _rg.uniform(0.34, 0.50, (_nr, _ns)); _H = _rg.uniform(0.16, 0.22, (_nr, _ns))
_pal = np.array(((0.28, 0.28, 0.31), (0.34, 0.36, 0.48), (0.44, 0.38, 0.34), (0.60, 0.60, 0.62), (0.92, 0.92, 0.92), (0.84, 0.76, 0.52), (0.46, 0.54, 0.80)))
_K = np.searchsorted(np.cumsum((0.42, 0.22, 0.14, 0.09, 0.05, 0.04, 0.04)), _rg.random((_nr, _ns)) * 0.9999)  # dark, navy, brown, grey, pale, gold, blue
_on = _rg.random((_nr, _ns)) < _occ; _px = _fx - 0.5 - _J[_ri, _si]; _tp = _rg.uniform(0.70, 0.95, (_nr, _ns))
_who = _on[_ri, _si] & (np.abs(_px) < _A[_ri, _si] * np.clip(1.25 - _fz, 0.75, 1.0)) & (_fz < _tp[_ri, _si])  # a seated body over its seat's back
_pc = np.zeros(_who.shape + (3,)); _pc[_who] = _pal[_K[_ri, _si]][_who]
_rb = np.maximum(_ri - 1, 0); _hz = _fz + 1 - 0.92  # the head: above the shoulders, in the bottom of the row behind
_hd = (_ri > 0) & _on[_rb, _si] & ((_fx - 0.5 - _J[_rb, _si]) ** 2 / _H[_rb, _si] ** 2 + (_hz * 1.5) ** 2 / _H[_rb, _si] ** 2 < 1) & (_fz < 0.3)
_hd |= _on[_ri, _si] & (_px ** 2 / _H[_ri, _si] ** 2 + ((_fz - 0.92) * 1.5) ** 2 / _H[_ri, _si] ** 2 < 1) & (_fz >= 0.8)
_pc[_hd] = (0.36, 0.31, 0.28)  # hair and faces, dark at this distance
# (fix round) the people were hard cells on the seat grid: 12 px squares from his camera. Photo 01: soft clumps, no single
# seat resolved. So the people are their own layer, blurred 4.5 cm (3.6 texels) before they go over the row bands, which
# keep a light 1.5 cm blur: bodies run together into soft dark masses, a lone person is a soft blob.
# (polish, ORCH 17 Dec 21:49: from the A1 stair, 3 m off, the glass "reads as a big blurry crowd picture made of soft
# blocks, covering the whole pane ... dark glass with a faint hint, no visible blocks at 3 m") a body was a soft 10 cm
# block there (50 px of a 4K frame). So the people run together over 11 cm (9 texels): clumps only, no single body;
# the seat-row bands soft and low (they were 77 px stripes at 3 m); the mirror 36% over the wall zone and 26% at the
# ceiling and floor (were 80 / 65), over the room dimmed to 0.6 (daylit glass: the room behind it is dark)
_cv = _blur((_who | _hd).astype(float), 9.0, 9.0); _pc = _blur(_pc, 9.0, 9.0) / np.maximum(_cv, 1e-4)[..., None]
_cv = np.clip(1.3 * _cv, 0, 1)[..., None]
_m = _blur(np.where(_fz < 0.30, 0.80, 1.07), 3.0, 3.0)[..., None] * (1 - _cv) + _pc * _cv  # photo 01: pale seat-row bands, each row's riser dark at its foot
_lo = np.kron(_rg.uniform(0.92, 1.08, (4, _w // 240 + 2)), np.ones((_h // 3 + 1, 240)))[:_h, :_w]  # light and shade, ~3 m
_lo = sum(np.roll(_lo, _dx, 1) for _dx in range(-60, 61, 10)) / 13; _lo = (_lo + np.roll(_lo, 30, 0)) / 2 * _pb
_R = _R * _m * _lo[..., None]
T[~_sol] = T[~_sol] * 0.6
_wt = (0.26 + 0.10 * np.clip((_U - 0.22) / 0.12, 0, 1) * np.clip((0.83 - _U) / 0.12, 0, 1))[..., None]  # 0.36 over the wall, 0.26 ceiling and floor
_wt = np.where(_sol[..., None], 0.0, _wt)  # the walls and the lobby: no mirror
T[:] = T * (1 - _wt) + _R * _wt
gsave_room('mcc_glaze', T, bc, W, th, ((319.5, (0.93, 0.89, 0.86)), (331.0, (0.87, 0.83, 0.79)), (333.5, (0.81, 0.77, 0.74)), (345.0, (0.70, 0.65, 0.63))))
gsave_room('mcc_glaze_b', T, bc, W, th, ((339.0, (1.12, 1.15, 1.29)),))  # the bay right of the centre pier (build.py MCC glaze_b)
# the lounge behind L3 (reflmeas.py 29.2 18.9 20.9 2; glbox.py on gl3_tab.txt): dark rooms and ceilings, the bar's glass
# doors with pale frames and transom, exit signs, downlights; on the left the pale sky mirrored
G3 = ((317.62, (112, 123, 140), (116, 125, 139), 85, 157), (318.27, (109, 124, 133), (115, 129, 135), 80, 165),
      (318.92, (105, 112, 109), (114, 119, 118), 72, 138), (319.57, (135, 144, 145), (155, 167, 175), 84, 179),
      (320.22, (73, 77, 72), (80, 79, 76), 57, 165), (320.87, (61, 60, 57), (37, 38, 42), 34, 89),
      (321.53, (64, 64, 59), (72, 70, 65), 51, 90), (322.18, (70, 71, 60), (40, 41, 44), 36, 96),
      (322.83, (91, 93, 77), (44, 45, 45), 36, 113), (323.49, (89, 90, 76), (48, 58, 54), 37, 119),
      (324.14, (83, 86, 73), (39, 40, 42), 36, 103), (324.80, (83, 92, 89), (46, 61, 55), 39, 120),
      (325.44, (57, 67, 76), (59, 64, 70), 36, 106), (326.08, (50, 56, 67), (64, 65, 71), 36, 104),
      (326.73, (47, 50, 50), (56, 57, 61), 38, 102), (327.37, (83, 85, 73), (99, 100, 89), 47, 111),
      (328.01, (54, 54, 51), (59, 65, 61), 44, 103), (328.65, (70, 66, 54), (80, 89, 96), 43, 111),
      (329.29, (57, 55, 50), (87, 96, 102), 45, 179), (329.93, (50, 51, 49), (94, 102, 108), 44, 195),
      (330.57, (48, 50, 48), (92, 94, 95), 42, 192), (331.20, (48, 51, 50), (79, 84, 85), 40, 189),
      (331.84, (47, 47, 45), (46, 54, 50), 36, 192), (332.47, (40, 39, 42), (86, 89, 79), 36, 185),
      (333.09, (38, 38, 41), (52, 53, 54), 34, 103), (333.71, (41, 41, 44), (46, 47, 49), 35, 85),
      (334.33, (77, 80, 68), (100, 100, 85), 41, 108), (334.95, (47, 48, 47), (56, 64, 60), 42, 99),
      (335.57, (43, 44, 44), (82, 95, 102), 35, 113), (336.19, (44, 46, 44), (53, 60, 54), 35, 95),
      (336.80, (42, 45, 43), (77, 90, 99), 34, 99), (337.42, (37, 37, 40), (74, 87, 97), 34, 102),
      (338.03, (42, 42, 41), (52, 56, 58), 34, 90), (338.64, (41, 41, 42), (78, 87, 95), 34, 108),
      (339.24, (39, 37, 39), (79, 88, 95), 33, 103), (339.84, (37, 37, 39), (76, 86, 96), 33, 120),
      (340.43, (39, 40, 40), (73, 83, 91), 34, 98), (341.03, (42, 44, 42), (66, 72, 74), 35, 111),
      (341.62, (59, 61, 54), (69, 57, 53), 34, 88), (342.20, (38, 40, 39), (41, 44, 42), 31, 69),
      (342.79, (48, 46, 42), (50, 57, 54), 36, 87), (343.37, (42, 43, 39), (39, 42, 41), 33, 75),
      (343.95, (41, 43, 39), (67, 75, 83), 36, 92), (344.53, (41, 42, 39), (50, 49, 43), 35, 85),
      (345.10, (41, 43, 40), (48, 47, 39), 33, 83), (345.67, (42, 42, 39), (47, 49, 43), 25, 75))
GB3 = (('b', 320.115, 321.750, 18.943, 20.458, (65, 64, 59)), ('b', 320.661, 321.097, 18.949, 20.313, (35, 35, 40)),  # a dark room, its door
       ('b', 320.088, 327.046, 20.111, 20.630, (67, 73, 72)),  # the dark ceiling across
       ('b', 321.773, 324.486, 18.985, 19.848, (42, 44, 45)), ('b', 321.761, 324.476, 19.848, 19.907, (150, 152, 150)),  # the doors, their transom
       ('fr', 321.801, 321.823, 19.143, 20.347, (150, 152, 150)), ('fr', 322.205, 322.227, 19.143, 20.347, (150, 152, 150)),
       ('fr', 322.730, 322.752, 19.143, 20.347, (150, 152, 150)), ('fr', 323.223, 323.245, 19.143, 20.347, (150, 152, 150)),
       ('fr', 323.277, 323.299, 19.143, 20.347, (150, 152, 150)), ('fr', 323.792, 323.814, 18.901, 20.084, (150, 152, 150)),
       ('b', 322.571, 322.768, 20.278, 20.428, (72, 116, 73)), ('b', 323.852, 324.071, 19.177, 19.369, (68, 99, 66)),  # exit signs
       ('b', 324.482, 327.063, 19.087, 19.378, (57, 57, 58)),  # the bar's counter
       ('b', 327.726, 333.199, 19.932, 20.350, (50, 51, 48)), ('dl', 328.851, 329.172, 20.251, 20.449, (69, 57, 47)),  # ceiling, a light
       ('b', 333.203, 334.189, 18.624, 19.967, (46, 46, 48)),  # a dark room
       ('b', 334.740, 336.495, 19.950, 20.543, (42, 44, 43)), ('b', 336.481, 341.024, 20.293, 21.056, (60, 59, 56)),  # the right's ceilings
       ('b', 336.490, 341.028, 19.786, 20.293, (37, 36, 39)), ('b', 341.707, 345.293, 19.762, 20.837, (42, 43, 39)),
       ('dl', 344.429, 344.717, 20.294, 20.436, (40, 42, 37)), ('dl', 343.611, 343.852, 19.998, 20.141, (61, 52, 41)),
       ('b', 341.715, 342.302, 19.129, 20.102, (42, 43, 42)))
_L3B = ((322.4, 17.9), (332.1, 18.05), (338.7, 18.15), (342.6, 17.95))  # build.py MCC L3back: the lounge's foot
T, bc, W, th = groom(29.2, 20.98, lambda b: float(np.interp(b, *zip(*_L3B))), 80,  # (w3 glass) was gwall(..., G3, (18.9, 20.9),
                     lambda h: float(np.clip(h, 17.9, 20.98)), GB3, cz=0.22, seed=11)
# (t65c) its gain, as t65b rendered it against photo 01 (step1/gainfix2.py on reflmeas.py 29.2 18.9 20.9 2, both bands,
# in the paint's own terms since the response bends: t65's x0.3-0.55 at the right end painted it gold, 145,108,31
# where the photo is 44,45,40), buckets clear of the pier and the V-struts
gsave_room('mcc_lounge', T, bc, W, th, ((320.6, (0.62, 0.76, 0.76)), (321.9, (0.74, 0.77, 0.77)), (323.2, (0.67, 0.66, 0.71)),
                                   (324.5, (0.83, 0.82, 0.77)), (325.8, (0.88, 0.84, 0.77)), (327.1, (0.88, 0.90, 0.83)),
                                   (328.3, (0.96, 0.90, 0.80)), (329.6, (0.84, 0.80, 0.77)), (330.9, (0.78, 0.76, 0.73)),
                                   (332.2, (0.77, 0.78, 0.70)), (333.4, (0.75, 0.72, 0.71)), (335.9, (0.78, 0.78, 0.74)),
                                   (337.1, (0.76, 0.76, 0.73)), (338.3, (0.78, 0.77, 0.74)), (339.5, (0.90, 0.85, 0.77)),
                                   (341.9, (0.80, 0.70, 0.59)), (343.1, (0.72, 0.66, 0.56)), (344.2, (0.78, 0.68, 0.57)),
                                   (345.4, (0.75, 0.66, 0.50))))
# (16 Dec F26, ORCH: "the blocky pixel mosaic behind the glass ... reads as noise, not a room or a crowd; make it read as
# the photos' glass box") photo 01's lounge up close: a soft, faint reflection of the far stand over a dark room. The seat
# cells (0.075 x 0.16 m, each its own shade) ship at 47% (ship_mcg.py's strip cap), 3 x 6 texels, magnified into blocks
# at a close camera: blurred a cell's size (its mean kept, so far cameras see the same tone), the pale frame columns
# taken out first and put back sharp
def soften_glass(n, rad=3.0):
    from PIL import ImageFilter
    im = Image.open(OUT + n + '.png').convert('RGB'); A_ = np.asarray(im).astype(float); L_ = A_.mean(2)
    med_ = np.median(L_, 0); fr_ = ((np.abs(L_ - med_[None, :]) < 10).mean(0) > 0.85) & (med_ > 110)
    ok_ = np.where(~fr_)[0]; P_ = A_.copy(); P_[:, fr_] = A_[:, ok_[np.clip(np.searchsorted(ok_, np.where(fr_)[0]), 0, len(ok_) - 1)]]
    B_ = np.asarray(Image.fromarray(P_.astype(np.uint8), 'RGB').filter(ImageFilter.GaussianBlur(rad))).astype(float); B_[:, fr_] = A_[:, fr_]
    Image.fromarray(np.clip(B_, 0, 255).astype(np.uint8), 'RGB').save(OUT + n + '.png')
# soften_glass('mcc_lounge')  # (w3 glass) off: groom's room is drawn in metres, sharp
def lounge_strips(n, w_m):  # (17 Dec L3 glass, fec7e660) the director's A7 "wtf are these window textures" was L2's glass:
    # rows of long pale light strips across the ceiling. L3's lounge glass (his A8 and A11 cameras) wore the same three
    # rows: out (what is painted just over each takes its place), small soft warm downlights instead, in two rows 1.2 m
    # apart, on the plain ceiling only. A tile with no strip left is not touched (a second run changes nothing)
    A_ = np.asarray(Image.open(OUT + n + '.png').convert('RGB')).astype(float); h_, w_ = A_.shape[:2]; z_ = h_ // 4
    s_ = np.zeros((h_, w_), bool); s_[:z_] = (A_[:z_].min(2) > 135) & (A_[:z_, :, 0] - A_[:z_, :, 2] > 30)  # the strips' peach
    run_ = s_.copy()
    for k_ in range(1, 8): run_ &= np.roll(s_, -k_, 1) | np.roll(s_, k_, 1)
    rows_ = np.nonzero(s_.sum(1) > 0.2 * w_)[0]
    if len(rows_) < 3 or not run_.any(): return False
    lit_ = s_.copy()
    for k_ in range(1, 12):  # a strip's pixel: the paint just over the strip
        ok_ = lit_ & ~np.roll(s_, k_, 0); A_[ok_] = np.roll(A_, k_, 0)[ok_]; lit_ &= ~ok_
    cl_ = np.all(np.abs(A_ - np.array((13.0, 22.0, 23.0))) < 3, axis=2)  # the plain ceiling
    fr_ = ~cl_ & np.all(A_ == A_[h_ - 5][None], axis=2)  # the glass's frame lines (they run the tile's whole height)
    ppm_ = w_ / w_m; r0_ = rows_[0]; r1_ = rows_[rows_ > r0_ + 10][0]  # the top two strip rows' heights
    for cy_, off_ in ((np.mean(rows_[rows_ < r0_ + 10]) + 0.5, 0.0), (np.mean(rows_[(rows_ >= r1_) & (rows_ < r1_ + 10)]) + 0.5, 0.6)):
        for cx_ in (np.arange(0.6 - off_, w_m, 1.2)) * ppm_:  # a light only where its whole glow is on the plain ceiling
            x0_, x1_, y0_, y1_ = int(cx_ - 7), int(cx_ + 8), int(cy_ - 7), int(cy_ + 8)
            if x0_ < 0 or x1_ > w_ or y0_ < 0 or not (cl_ | fr_)[y0_:y1_, x0_:x1_].all(): continue
            yy_, xx_ = np.mgrid[y0_:y1_, x0_:x1_]
            g_ = (np.exp(-(np.hypot(xx_ + 0.5 - cx_, yy_ + 0.5 - cy_) / (0.032 * ppm_)) ** 2) * cl_[y0_:y1_, x0_:x1_])[..., None]
            A_[y0_:y1_, x0_:x1_] = A_[y0_:y1_, x0_:x1_] * (1 - g_) + np.array((245.0, 211.0, 180.0)) * g_
    Image.fromarray(np.clip(A_ + 0.5, 0, 255).astype(np.uint8), 'RGB').save(OUT + n + '.png'); return True
lounge_strips('mcc_lounge', W)
# The concourse's back wall (build.py MCC conc: 30 m behind the fence, from 6.0 m up to its top, mcc_ctop: 9.6 m on the
# left, 9.0 m on the right), painted with what photo 01 shows there and nothing else, each at its own bearing
# (step1/conc_boxes2.txt, read off the photo at the fence camera, box2bh.py; colours step1/boxph2.py): the dark wall,
# grey panels, the shop and the bar lit inside, the club's badge, a doorway, the exit sign, a poster, a navy door, the
# warm wall behind the TV with its counter and glass doors, a dark room, the Express sign. One tile spans an eleventh of
# the wall's circle, u = bearing x radius as build.py lays it, so each lands where the photo has it. No grain: t9's
# grained, kiosk-spotted wall read as dither and loose squares. Each colour is the photo's, painted through the wall's
# response measured at t12 (step1/concfit.py: render = A + B x paint per channel).
CR = 74.51 + 30.0; CW = 2 * np.pi * CR / 11; CTOP = 9.6  # the fence's radius at 333 (build.py MCC R0) + the wall's depth
A_, B_ = np.array((-0.07, 4.64, 23.09)), np.array((1.334, 1.575, 1.072))
pc = lambda o: np.clip((np.array(o, float) - A_) / B_, 0, 255)
a, p = img(CW, CTOP - 6.0, ppm=48); h_, w_ = a.shape[:2]; a[:, :, :3] = pc((37, 36, 40)); a[:, :, 3] = 255
bx = lambda b: (b * np.pi / 180 * CR) % CW * p  # bearing to the tile's x (pixels)
def cbox(b0, b1, h0, h1, col):  # bearings and heights to the tile's pixels, wrapping round its seam
    y0, y1 = int((CTOP - h1) * p), int((CTOP - h0) * p); x0 = int(bx(b0))
    n = max(1, int(round((b1 - b0) * np.pi / 180 * CR * p))); xs = (x0 + np.arange(n)) % w_
    a[max(0, y0):max(0, y1), xs, :3] = pc(col)
def cdisc(bc, hc, r, col, r0=0.0):  # a disc (or a ring from r0) of radius r metres
    yy, xx = np.mgrid[0:h_, 0:w_]; dx = (xx - bx(bc) + w_ / 2) % w_ - w_ / 2
    d = np.hypot(dx / p, (yy - (CTOP - hc) * p) / p); a[(d < r) & (d >= r0), :3] = pc(col)
mb_ = 1 / (np.pi / 180 * CR)  # one metre along the wall, in degrees
for b0, b1, h0, h1, col in (
        # the left: a dark FOOD STORE board, then the shop lit inside (a pale back wall, white menu panels, the counter)
        (325.34, 325.86, 8.96, 9.25, (30, 31, 33)), (325.40, 325.80, 9.14, 9.17, (80, 80, 80)),
        (325.40, 325.70, 9.04, 9.07, (80, 80, 80)),
        (325.34, 326.55, 8.20, 8.78, (117, 105, 100)), (325.34, 326.55, 7.95, 8.20, (114, 95, 77)),
        (325.88, 326.20, 8.50, 8.77, (125, 129, 137)), (326.23, 326.53, 8.50, 8.77, (125, 129, 137)),
        (325.34, 326.55, 7.52, 7.95, (68, 60, 55)), (325.34, 326.55, 7.88, 7.95, (98, 83, 72)),
        # the bar: dark, warm-lit shelves, a pale post up to the ceiling, the dark counter
        (327.67, 328.45, 7.95, 8.74, (58, 44, 42)), (327.70, 328.10, 8.30, 8.36, (160, 112, 82)),
        (327.70, 328.10, 8.12, 8.16, (140, 100, 76)), (327.85, 327.98, 8.40, 8.60, (167, 118, 86)),
        (327.67, 328.45, 7.58, 7.95, (43, 38, 42)), (328.30, 328.30 + 0.06 * mb_, 7.74, 9.40, (175, 140, 105)),
        (329.80, 330.59, 6.0, 9.6, (60, 58, 57)),  # a grey panel
        # a doorway, lit warm inside, someone in a pale coat in it
        (329.49, 329.80, 7.56, 8.33, (150, 100, 78)), (329.49, 329.80, 8.18, 8.33, (82, 55, 44)),
        (329.62, 329.62 + 0.15 * mb_, 7.56, 8.10, (200, 190, 185)),
        # the exit sign, green with its white figure; a dark green poster, tan writing; a navy door
        (330.90, 331.28, 9.27, 9.53, (34, 95, 60)), (331.06, 331.11, 9.33, 9.47, (190, 215, 200)),
        (331.01, 331.34, 8.48, 9.05, (40, 58, 48)), (331.03, 331.32, 8.52, 9.01, (58, 56, 52)),
        (331.06, 331.29, 8.80, 8.86, (100, 85, 65)), (331.06, 331.29, 8.66, 8.71, (100, 85, 65)),
        (331.73, 332.41, 7.70, 9.12, (38, 40, 47)),
        (332.41, 333.38, 6.0, 9.6, (52, 53, 49)),  # grey panels
        # the warm wall behind the TV and the counter, its ceiling's bulkhead along the top
        (335.11, 339.12, 6.0, 9.6, (70, 62, 54)), (335.11, 335.90, 6.0, 8.88, (52, 45, 42)), (336.72, 339.21, 8.88, 9.6, (85, 78, 72)),
        (335.91, 336.98, 7.82, 8.14, (100, 84, 70)), (335.91, 336.98, 7.92, 8.06, (110, 90, 75)),  # the counter
        (337.18, 338.14, 7.56, 8.24, (122, 130, 104)),  # glass doors lit behind: their frames, a mullion
        (337.18, 337.18 + 0.05 * mb_, 7.56, 8.24, (60, 58, 52)), (337.64, 337.64 + 0.05 * mb_, 7.56, 8.24, (60, 58, 52)),
        (338.11, 338.14, 7.56, 8.24, (60, 58, 52)), (337.18, 338.14, 8.20, 8.24, (60, 58, 52)),
        (338.24, 338.46, 7.84, 8.12, (40, 40, 44)),    # a small dark screen
        (338.14, 339.12, 7.60, 8.84, (62, 60, 58)), (338.14, 339.12, 6.0, 7.60, (54, 54, 51)),  # grey wall
        # a dark room, a lit pole in it, the pale lit band over it
        (339.12, 340.67, 6.0, 8.82, (37, 30, 36)), (340.10, 340.10 + 0.04 * mb_, 7.60, 8.80, (120, 100, 80)),
        (339.12, 340.40, 8.85, 9.6, (122, 108, 92)),
        # the Express sign: a navy panel, its name in red and blue
        (341.54, 342.36, 8.04, 8.27, (30, 28, 50)), (341.70, 342.05, 8.13, 8.18, (110, 30, 40)),
        (342.08, 342.22, 8.13, 8.18, (50, 60, 140))):  # (t14 drew it (84, 47, 74) against the photo's (45, 39, 53))
    cbox(b0, b1, h0, h1, col)
# the club's badge over the doorway: a lit white disc, its crest, the club's name under it
cdisc(329.615, 9.0, 0.14, (225, 220, 222)); cdisc(329.615, 9.0, 0.06, (140, 70, 80))
cbox(329.46, 329.77, 8.74, 8.86, (150, 160, 200))
# (A6w, ORCH 17 Dec 22:46, his A6 "textures are horrible": "make the whole strip read as a real unlit concourse wall: the
# same plain dark wall as beside your A3 doors ... nothing lit, no coloured panels") the tile is its plain dark alone: all
# that was painted on it above is painted over. Its doors are built at the aisle heads (build.py a6w_doors, a3d_wall)
a[:, :, :3] = pc((37, 36, 40))
Image.fromarray(np.clip(a[:, :, :3], 0, 255).astype(np.uint8), 'RGB').save(OUT + 'mcc_conc.png'); TILE['mcc_conc'] = (CW, CTOP - 6.0)
# the concourse's ceiling, rising from L2's slab to the back wall (photo 01: (38, 36, 39) on the left, (63, 60, 58) on
# the right, a downlight here and there); flat UVs (world x y), so one downlight per 4 m square. Its own material: it
# faces down (mcc_dark's fit). Painted down from (60, 56, 50), which rendered (69, 62, 57) and (73, 62, 59) at t12.
# (17 Dec A7 paint, fec7e660) his A5 "ugly splotchy poo texture": at 32 px a metre the downlight was an 8 px stepped
# octagon, smeared by the WebP's chroma blocks over his camera; 128 px a metre, its edge anti-aliased.
a, p = img(4.0, 4.0, ppm=128); rows(a, p, 0, 4.0, (45, 46, 44))
yy, xx = (np.mgrid[0:a.shape[0], 0:a.shape[1]] + 0.5) / p
_cov = np.clip((0.12 - np.hypot(xx - 2.0, yy - 2.0)) * p + 0.5, 0, 1)[..., None]
a[:, :, :3] = a[:, :, :3] * (1 - _cov) + np.array((255.0, 240.0, 210.0)) * _cov
Image.fromarray(np.clip(a[:, :, :3], 0, 255).astype(np.uint8), 'RGB').save(OUT + 'mcc_ceil.png'); TILE['mcc_ceil'] = (4.0, 4.0)
# the concourse's piers: grey concrete in the shade (photo 01, (79, 78, 70) to (85, 84, 77)); (85, 67, 58) rendered
# (80, 72, 75) at t12, so greener and less blue
a, p = img(2.0, 2.0); rows(a, p, 0, 2.0, (83, 71, 57)); save('mcc_pier', a, (2.0, 2.0))
# the glazed storey's and the lounge's piers: grey concrete in the shade (photo 01, about (124, 127, 118) on their
# fronts); the bowl's pale concrete (202, 199, 189) rendered them (200, 208, 194) at t15
a, p = img(2.0, 2.0); rows(a, p, 0, 2.0, (126, 121, 115)); save('mcc_gpier', a, (2.0, 2.0))
# the drum stairs' balustrade panels (photo 01 at full size, step1/drum_photo_0/_1): over the drum's top clear glass,
# the white behind barely dimmed (mb.py: blended); on the flight's rake a steel mesh with the dark recess through it
# (photo 01: ~100 over the recess's ~72; the game draws this paint about 1.15 times brighter beside a recess of ~59).
# Opaque: the match view's film redraws the screen as it was before see-through surfaces, so a blended mesh never
# shows (t21, a magenta test). A flat 128 read as a pale plank (t22): now the recess's dark, crossed by fine lighter
# wires every 8 cm, about 78 on average
# (t62d) drawn dithered (GroundModels: alpha hash, smoothed by the edge sampling), which the film keeps: 35% of a pale
# grey, as the photo's cage glass greys the seats behind it (x 300-440, y 530-600)
# (t62e) half cover of a cool grey: the photo's glass darkens and cools the seats behind it (0.83, 0.85, 0.88 of their
# colour beside it); t62d's 35% of pale grey did not show (Baggins's item 4: the cage read as a bare frame)
# (t62i) blended now, drawn after the film (GroundModels): the dither read as TV static (t62h)
# (t63) tinted perspex: photo 01's cage (149, 156, 164) at x 1120-1180 y 452-480 with the treads behind it light, where
# t62m's (120, 136, 152) at 128 read as a flat dark pane (85, 98, 106) over L4's soffit; t63b's (176, 186, 196) at 56
# over the opened stair well (215, 223, 234), too bright; t63d's (105, 112, 122) at 110 still (184, 191, 200)
a, p = img(1.0, 1.0); rows(a, p, 0, 1.0, (100, 106, 116)); a[:, :, 3] = 155; save('mcc_mesh', a, (1.0, 1.0), alpha=True)
# L3's front rail glass (t62i): photo 01 reads the front row through it paler and bluer than the row over it (106, 138,
# 153) against (73, 112, 106) at x 1340-1440, y 850-935: the sky in the glass
# (t62k) paler, lifted in GroundModels: t62j's dimmed the rows behind it, (87, 123, 132) against the row over it (96, 138,
# 148) at x 600-700, where photo 01 has them lighter (103, 137, 147) against (65, 108, 99)
# (t62l) a faint neutral tint, no lift: t62k's read as a milky veil, (170, 183, 194) at x 200-280 y 1000-1040 where photo 01
# has (95, 114, 134); at 12% the rows behind (96, 138, 148) blend to about (98, 136, 147), photo (103, 137, 147)
a, p = img(1.0, 1.0); rows(a, p, 0, 1.0, (110, 125, 140)); a[:, :, 3] = 30; save('mcc_rglass', a, (1.0, 1.0), alpha=True)
a, p = img(1.0, 1.0); rows(a, p, 0, 1.0, (64, 67, 69))
for k in range(0, 128, 4): a[k, :, :3] = (84, 88, 90); a[:, k, :3] = (84, 88, 90)  # a fine mesh (10 cm wires read as a grid, t23)
save('mcc_mesh_d', a, (1.0, 1.0))
# (t62) the landing cage: its steel blue-grey (photo 01 posts (100, 120, 144); steel_dark rendered (57, 86, 106)), its glass
# pale where it catches the light (the panes' edges, the left end pane x 303-320 y 540-590), and L4's soffit over the
# deepened recess (photo (91, 94, 101) lit, darker inside: the game lifts it 2x)
a, p = img(1.0, 1.0); rows(a, p, 0, 1.0, (100, 118, 140)); save('mcc_cage', a, (1.0, 1.0))
a, p = img(1.0, 1.0); rows(a, p, 0, 1.0, (176, 186, 196)); save('mcc_cagegl', a, (1.0, 1.0))
a, p = img(1.0, 1.0); rows(a, p, 0, 1.0, (46, 48, 52)); save('mcc_l4sof', a, (1.0, 1.0))
# (t62) the left end's void and its slab (build.py, the bank's back-row wall): photo 01 (80, 87, 101) and (133, 134, 125),
# over the render/paint ratios measured there at t61e ((1.69, 1.76, 1.88) in the void, (0.87, 0.93, 0.89) on the slab)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (47, 49, 54)); save('mcc_void', a, (2.0, 1.0))
# (t62c) L4's grab hoops galvanised grey (photo 01, step1/paisle_62b.png: thin grey hoops against the seats)
a, p = img(1.0, 1.0); rows(a, p, 0, 1.0, (120, 128, 132)); save('mcc_hoop', a, (1.0, 1.0))
# (t62c) the void's ceiling, the same paint lifted red in GroundModels (lit by the turf's green alone it read teal)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (47, 49, 54)); save('mcc_void_c', a, (2.0, 1.0))
# (t62l) x photo / t62k: (150, 158, 153) at x 0-90 y 840-865, photo 01's trim (128, 129, 115)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (136, 124, 112)); save('mcc_slab_l', a, (2.0, 1.0))
# (t62d) the end's dark under the cheek steps and the soffit under the left zones' void: mcc_void's and mcc_soffit's
# paints, each with its own lift in GroundModels (facing the sky the one read navy, past the end the other pink)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (47, 49, 54)); save('mcc_void_e', a, (2.0, 1.0))
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (30, 32, 35)); save('mcc_soffit_e', a, (2.0, 1.0))
# (t62e) L3's left end (build.py mcc_l3end; photo 01 at x 0-620, y 780-1100, step1/l3end_ph.png): the glazed box, the
# angled wall beside the stair, the corridor seen past it, the lounge's pier, door and wall. Each the photo's colour over
# the render/paint ratio its old end wall showed in the same shade (mcc_wall (158, 164, 172) drew (150, 170, 175), t62d)
# (t62f) six retuned by paint x photo / t62e render (step1/pl3end_62e.png): the slab, the glass, the box's tan wall, the
# angled wall, the door and the brown wall; (t62i) the stair head x photo / t62h (83,92,95 vs 116,135,157 at 330-380 x 930-960)
# (t62l) the timber lit (photo 01 (100-117, 85-96, 71-74) at x 127-177, y 850-940), the room's dark neutral: t62k (49, 56,
# 57) at x 20-80 y 870-930 through the glass, photo (58, 62, 57); the column over the box (photo 01 (169, 178, 188) at
# x 15-45 y 795-830, build.py mcc_features)
for n, c in (('mcc_bx_w', (203, 201, 225)), ('mcc_bx_e', (158, 155, 175)), ('mcc_bx_tan', (135, 100, 76)),
             ('mcc_bx_in', (76, 60, 44)), ('mcc_bx_c', (53, 57, 61)), ('mcc_bx_b', (135, 130, 140)),
             ('mcc_col_w', (182, 180, 182)),
             # (t62m) the box's wall over 19.6 m and the angled wall's back column, each x photo / t62l's render
             # ((99, 103, 113) vs mcc_bx_in's (75, 77, 67); (128, 141, 158) vs mcc_swall's face (118, 128, 140))
             ('mcc_bx_up', (100, 80, 50)), ('mcc_swedge', (133, 127, 144)),
             # (t62m) the counter along the glass's foot: photo 01 (114, 122, 120) at x 10-80 y 945-962, mcc_bx_b's
             # (135, 130, 140) read (105, 117, 124)
             ('mcc_bx_ct', (147, 136, 135)),
             # (t62m) the lounge floor's end over the box: photo 01 (80, 88, 102), on the end's plane mcc_bx_fr's (87, 86,
             # 86) read (75, 93, 98)
             ('mcc_bx_sof', (93, 81, 90)),
             ('mcc_bx_gl', (88, 84, 83)), ('mcc_swall', (123, 115, 128)), ('mcc_cwall', (125, 122, 128)),
             ('mcc_lpier', (155, 152, 161)), ('mcc_door', (62, 53, 40)), ('mcc_lwall', (73, 58, 49)),
             ('mcc_soffit_b', (30, 32, 35)), ('mcc_cwall_d', (68, 60, 56)), ('mcc_hstep', (87, 83, 86)),
             # (t62k) the box end's frosted pane: photo 01 (78, 94, 100) at x 110-170, y 905-955, x photo / t62k's
             # render (74, 100, 117) of (83, 91, 101)
             ('mcc_bx_fr', (87, 86, 86))):
    a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, c); save(n, a, (2.0, 1.0))
# (t62g) the box's glass clear: photo 01 at x 0-190, y 865-965 shows the dark room and its people through it, t62f's
# opaque pane read as a grey wall (alpha hashed in GroundModels, as mcc_mesh)
# (t62i) saved with its alpha (without alpha=True the pane was solid), blended after the film; photo 01's frosted
# parapet (84, 96, 101) at x 105-170, y 905-940
# (t62l) clearer (alpha 90): t62k's read as an opaque olive block where photo 01 shows the lit room through it
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (96, 110, 116)); a[:, :, 3] = 90; save('mcc_bx_gl', a, (2.0, 1.0), alpha=True)
# (own F08/F09) the NE gap's stepped glass boxes: the same tint, alpha 150 (at 90 the panes vanished seen from above)
# (own F09, r52) photo 10's pale sky-lit panes (136,161,187 sunlit), near opaque: the stair inside unseen, no cage
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (230, 222, 255)); a[:, :, 3] = 220; save('ne_gl', a, (2.0, 1.0), alpha=True)
# under the box's slab, in its shade (t62i): photo 01's soffit (78, 83, 85) at x 20-160 y 1035-1075, mcc_void's
# (47, 49, 54) read navy (36, 53, 70) there, so x photo / game
# (t62k) x photo / t62j: (92, 81, 74) read brown there
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (86, 79, 75)); save('mcc_slot', a, (2.0, 1.0))
# the L3 end stair's black rails (t62i)
a, p = img(1.0, 1.0); rows(a, p, 0, 1.0, (22, 22, 24)); save('mcc_rail_k', a, (1.0, 1.0))
# L3's risers (t62i): the pale riser showed as cream ticks between the front row's seats (Baggins, t62h: x 1700-2550 of
# pl3end), where photo 01 has the dark under the seats
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (88, 89, 88)); save('mcc_riser_d', a, (2.0, 2.0))
# the blue row plates on the aisle's end seats (photo 01: bright blue, white lettering) and the small white sign on the
# return wall beside each drum
a, p = img(0.4, 0.14); rows(a, p, 0, 0.14, (38, 122, 204)); rows(a, p, 0.04, 0.06, (230, 236, 242)); rows(a, p, 0.08, 0.10, (230, 236, 242))
a[:, :3, :3] = (38, 122, 204); a[:, -3:, :3] = (38, 122, 204); save('mcc_plate', a, (0.4, 0.14))
# (t63d) cool white: (242, 242, 238) rendered pale yellow in L4's shade (t63c, pd1 x 1695-1780)
a, p = img(0.5, 0.4); rows(a, p, 0, 0.4, (230, 238, 250)); save('mcc_sign', a, (0.5, 0.4))
# the sign plate on the stair housing's side (photo 01 at x 495-525, y 562-580): near-black, a thin pale frame and two
# lines of pale lettering (t54's steel_dark read blue)
a, p = img(0.65, 0.24); rows(a, p, 0, 0.24, (24, 25, 27))
w_ = a.shape[1]; L_ = slice(int(0.12 * w_), int(0.88 * w_))
for y0_, y1_ in ((0.06, 0.09), (0.14, 0.17)):
    a[int(y0_ * p):int(y1_ * p), L_, :3] = (196, 198, 196)
a[:2, :, :3] = a[-2:, :, :3] = a[:, :2, :3] = a[:, -2:, :3] = (150, 152, 150)
save('mcc_hplate', a, (0.65, 0.24))
# the recess's back wall where the core's lights fall on it (photo 01 at x 570-740: about (68, 71, 80) against the
# dark's (45, 48, 53)); its own material for its own lift (GroundModels.gd)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (30, 32, 35)); save('mcc_rback', a, (2.0, 1.0))
# the same wall left of the diagonal edge in it (photo 01 from (725, 535) to (665, 600)): blue-grey (68, 71, 83)
# where right of it is neutral (69, 69, 74)
save('mcc_rback2', a, (2.0, 1.0))
# the round pier by the TV, lit warm by the downlight over it: brightest just under the ceiling, fading down to the
# wall's grey (photo 01 down its middle, step1/rprof.py), each height through its render at t13 (about x (0.94, 0.99,
# 1.04)). A 6 m tile, v = world height (mb.py), so the fade lands at its height: image row r is h = 10.2 - 6 r / H.
a, p = img(2.0, 6.0); hh = 10.2 - 6.0 * (np.arange(a.shape[0]) + 0.5) / a.shape[0]
H_ = [7.35, 7.6, 7.85, 8.1, 8.35, 8.6, 8.8, 9.0]
C_ = np.array([(49, 45, 43), (55, 48, 41), (68, 56, 43), (73, 62, 49), (81, 65, 49), (90, 69, 49), (106, 78, 55), (90, 72, 52)])
a[:, :, :3] = np.stack([np.interp(hh, H_, C_[:, k]) for k in range(3)], 1)[:, None, :]; a[:, :, 3] = 255
save('mcc_rpier', a, (2.0, 6.0))
# the concourse's two hanging screens (photo 01): the TV (x 1910-2035: a dark blue broadcast page, its title bar, two
# round club crests) in u 0-0.5, the MCG screen (x 2190-2230: a grey-blue panel, a pale ring) in u 0.5-1. Lit (mb.py
# GLOW). Painted darker and less green than t12, which rendered the TV (60, 89, 88) against the photo's (53, 57, 66) and
# the MCG screen (91, 109, 132) against (82, 87, 108).
# (t13 rendered the TV (50, 72, 103) against the photo's (46, 48, 56): its page painted at that ratio again)
a, p = img(4.0, 1.0); rows(a, p, 0, 1.0, (11, 8, 8))
a[int(0.08 * p):int(0.92 * p), int(0.08 * p):int(1.92 * p), :3] = (20, 15, 28)
a[int(0.08 * p):int(0.22 * p), int(0.08 * p):int(1.92 * p), :3] = (37, 28, 38)
yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]] / p
for xc, col in ((0.45, (28, 35, 16)), (1.0, (55, 40, 48)), (1.55, (28, 35, 16))):
    a[np.hypot(xx - xc, yy - 0.6) < 0.18, :3] = col
a[int(0.06 * p):int(0.94 * p), int(2.1 * p):int(3.9 * p), :3] = (48, 44, 60)
d = np.hypot(xx - 3.0, yy - 0.45); a[(d < 0.32) & (d > 0.24), :3] = (140, 138, 150); save('mcc_tv', a, (4.0, 1.0))
# The Shane Warne Stand (photo 07 from its own spot): its recesses (under L2a, under L2b's front, behind L2b's back row)
# and the roof's underside over it are near black in the photo, (18, 48, 17) and (28, 39, 34); flat dark paint, each
# lifted to the photo in GroundModels.gd. Its soffit's lamp row: white lamps, lit (mb.py GLOW).
for n in ('sw_soffit', 'sw_tread', 'sw_tread_riser', 'sw_tread2', 'sw_tread2_riser'):
    a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (30, 32, 35)); save(n, a, (2.0, 1.0))
# (e3) its recesses in their true colours from photo R2 (2022, overcast), no lift in GroundModels.gd: 07's dark green
# (r3's lift 0.46, 0.86, 0.08 and 0.37, 0.58, 0.36 on 30, 32, 35) was a light cast, not paint. The recess left of the
# box under L3 (x 5-100, y 1395-1470): brown-black 30, 26, 23 (sw_recess, sw_recess_lo); the glazed wall under L2b's
# ledge behind L2a's top row (x 200-600, y 1655-1700): 11, 14, 18 (sw_recess_glz); L2b's ledge face, a plain dark
# ribbon board (x 150-600, y 1605-1640): 52, 49, 51 (sw_ribbon, no lettering); (e5) L2a's front band is the same board
# (x 40-600, y 1836-1862: 47, 45, 51, within 10%) and takes this paint (warne_deck.py's boards)
for n, c in (('sw_recess', (30, 26, 23)), ('sw_recess_lo', (30, 26, 23)), ('sw_recess_glz', (11, 14, 18)), ('sw_ribbon', (52, 49, 51))):
    a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, c); save(n, a, (2.0, 1.0))
# (r2) its fascias and board row: plain light-grey concrete, lifted to photo 07 in GroundModels.gd (sw_fascia3 the L3
# fascia and the roof's inner edge, in the upper stand's shade; sw_board the board row over L2b; sw_fascia the sunlit
# ledges)
for n in ('sw_fascia', 'sw_board'):
    a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (200, 200, 196)); save(n, a, (2.0, 1.0))
# (e1) L3's beam: its true grey, photo R2's median over the beam face (overcast, x 20-670 y 1350-1388: 154, 143, 141),
# no lift in GroundModels.gd (the teal was a lift on a light grey); its darkness in shade is the light's, not the paint's
# (ORCH 15 Dec 21:32) photos 05, 06, 07: L3's front is a thin fascia carrying the stand's LED sign ribbon, not a wide pale
# strip. Photo 06 (2022, plain stretch x 150-450, y 58-80): the fascia's pale line 5 px, the ribbon 10 px, a dark lower
# edge 4 px (0.26 / 0.53 / 0.21 of the band); the ribbon's base dark navy as its SHANE WARNE STAND panel (05, 06). The
# tile 1.08 m high: the bowl's L3 face is 1.077 m on its 0.4 m lean (v = slant length / tile height, from its foot)
a, p = img(2.0, 1.08); rows(a, p, 0, 0.28, (150, 152, 152)); rows(a, p, 0.28, 0.85, (30, 40, 62)); rows(a, p, 0.85, 1.08, (62, 66, 72))
save('sw_fascia3', a, (2.0, 1.08))
# (b3) the Warne's L3 front balustrade (photo R2, display y 1350-1380 at x 200-460): a pale solid panel as the fascia
# (R2 158, 148, 147 v the fascia's 154, 143, 141 paint), a pale post every 0.765 m (rays at R2's posts, display x 174
# and 403 at y 1365: b 229.44-232.00 over 6 gaps at r 102.6) 0.06 m wide, and a pale top rail 0.08 m, both 1.18x the
# panel (R2's brightest 8 px per row)
a, p = img(0.765, 0.70); rows(a, p, 0, 0.70, (154, 143, 141)); rows(a, p, 0, 0.08, (182, 169, 166))
a[:, :int(0.06 * p), :3] = (182, 169, 166); save('sw_balus', a, (0.765, 0.70))
# (e1) the box storey under L3 at the SW end (build.py WARNE_BOX, b228.67-235.68), one picture across the whole box:
# R2's grey-beige concrete (its spandrel's median 145, 135, 133) from L2b's back floor (14.15) to the beam (17.95), the
# head 17.3-17.95 included; dark tinted glass 16.0-17.3 (R2 median 82, 80, 83) between the first and last mullions,
# a transom at 16.4, mullions at R2's bearings (42, 41, 42), a dark sill line 15.94-16.0 (R2's darkest row, 52, 51, 52);
# (e2) the wall stands 2.4 m further back, under L3's slab (build.py WARNE_HEAD: one setback fits both photos' lines,
# rms 0.07 m), so its lines are their true heights there, not the face-plane heights e1 painted: concrete head 17.66 to
# the slab (17.95; its darkness in R2 is the slab's shade, the light's), glass 16.31-17.66 in two pane rows (R2's lower
# row, not 07's 2013 sign: fittings follow R2), transom 16.82, sill line 16.25-16.31, concrete below; mullions at R2's
# x on the set-back wall (box/mull2.py), the picture 12.9 m wide there
BOXB = (228.67, 235.68); BOXH = (14.15, 17.95); BOXW = 12.9
a, p = img(BOXW, BOXH[1] - BOXH[0], 100); y = lambda h: (BOXH[1] - h) / (BOXH[1] - BOXH[0]) * a.shape[0]
x = lambda b: (b - BOXB[0]) / (BOXB[1] - BOXB[0]) * a.shape[1]
MUL = (228.86, 230.56, 231.34, 232.18, 232.97, 233.8, 234.59, 235.38)
def box(h0, h1, b0, b1, col):  # paint heights h0-h1 (m) over bearings b0-b1
    a[int(round(y(h1))):int(round(y(h0))), int(round(x(b0))):int(round(x(b1))), :3] = col
a[:, :, 3] = 255; a[:, :, :3] = (145, 135, 133)
box(16.31, 17.66, MUL[0], MUL[-1], (82, 80, 83)); box(16.79, 16.85, MUL[0], MUL[-1], (42, 41, 42))
dm = 0.04 / (BOXW / (BOXB[1] - BOXB[0]))  # half a mullion's 8 cm, in degrees
for m in MUL: box(16.31, 17.66, m - dm, m + dm, (42, 41, 42))
box(16.25, 16.31, MUL[0], MUL[-1], (52, 51, 52))
# (e5) the head over the glass (17.66 to the slab) is a dark material, not concrete: in R2 (2022) the one dark band runs
# from the beam's bottom edge straight down to the glass top (x 300: 1383-1413, x 450: 1388-1419; flat 20-22, a lamp
# fitting on it), where e4 rendered the slab's underside dark (12 px) over a lit concrete head (12 px, 131-158 at x2.9);
# R2's own colour there, as the box's other lines (glass, mullions, sill) took theirs: 21, 22, 24
# (s2) fitted after the film on R2's own frame (43fdc94f; a2463daa's card: 1.25x the beam's light there): 21 rendered
# 0-6 raw where R2 reads 20-22 (display x2.339 -> raw 9); the same face's glass, sill and concrete render at ~0.15 of their
# paint (linear), so raw 9 needs 36: the photo's black level and flare are in its 20-22, the film's toe crushes 21 to 0
# (b2, 13 Dec) paints <= 1: the s2 fit (36, 37, 41) was against the current light; back to R2's own 21, 22, 24. Refit after the light
box(17.66, BOXH[1], BOXB[0], BOXB[1], (21, 22, 24))
save('sw_box', a, (BOXW, BOXH[1] - BOXH[0]))
# (C, ORCH 15 Dec 20:48: g5's blank bands) the box storey's glazing all along the stand, as photos 07 (2013) and 05
# (2024) show it under L3's front: sw_box's lines at their heights (the wall's v is its height: tile 20 m tall from
# model z 0), concrete under the board row, a sill, the glass to 17.66 with its transom, the dark head to the beam; a
# mullion every 1.4 m (sw_box's spacing). L2a's back wall (sw_recess_glz) the same glass and mullions. The wall is the
# section's face from L2a's back floor (point 8, h 9.85), its v 0 there (sw_recess_glz's v from model z 0)
WARNE_L2A_BACK = 9.85  # build.py WARNE['L2a'][3]
# (ORCH 21:52) the glazing's foot at the board row's top, turf 15.70 (hb 14.15 + WARNE_BRD_H 1.55): dark glass over the boards
SWV = 20.0; yz = lambda a, h, h0: int(round((1 - (h - h0) / SWV) * a.shape[0]))
def swglass(n, rows_, hv=4.2):  # rows_: (h0, h1, colour) bands over the glass; hv: the height at the tile's v 0
    a, p = img(1.4, SWV, 64); a[:, :, 3] = 255; a[:, :, :3] = (82, 80, 83)
    for h0, h1, c in rows_: a[max(0, yz(a, h1, hv)):yz(a, h0, hv), :, :3] = c
    a[:, :int(0.04 * p), :3] = (42, 41, 42); a[:, a.shape[1] - int(0.04 * p):, :3] = (42, 41, 42); save(n, a, (1.4, SWV))
swglass('sw_recess', [(0.0, 15.70, (145, 135, 133)), (15.70, 15.76, (52, 51, 52)), (17.66, 29.85, (21, 22, 24))],
        hv=WARNE_L2A_BACK)  # (ORCH 21:32) over the raised board row: its sill at the row's top, no transom
swglass('sw_recess_glz', [])
# the board row over L2b's back row (07 and 05: mixed sponsor boards, mostly white, some blue, one red, on the dark
# recess); (ORCH 21:32) raised to photo 05's height, the boards most of the recess: the row 2.5 m (build.py
# WARNE_BRD_H), boards h 15.0-16.6 (L2b's back seats hide the row's foot); v 0-1 up the row, u by arc length
# (24 Dec) by the December 2025 photos (c_stand, a_straight) and 09: the boards stand edge to edge and fill the strip's 0.8 m
# (warne_deck.py STRIP), 2.4 to 3.6 m wide, white, near-black, blue and red ones, a thin pale line round each
BRD_H, BRD_P = 0.80, 124
BRD = [(3.0, (238, 238, 234)), (2.4, (30, 36, 52)), (2.6, (190, 40, 45)), (3.0, (238, 238, 234)), (2.6, (40, 90, 170)), (2.4, (30, 36, 52))]
BW = sum(w for w, _ in BRD); a, p = img(BW, BRD_H, BRD_P); a[:, :, 3] = 255; a[:, :, :3] = (120, 124, 128); u = 0.0
for w, c in BRD:
    a[int(0.03 * p):int((BRD_H - 0.03) * p), int((u + 0.015) * p):int((u + w - 0.015) * p), :3] = c; u += w
save('sw_board', a, (BW, BRD_H))
# (e2) the slab's underside over the set-back wall: the box's true concrete (its darkness is the light's)
a, p = img(2.0, 2.0); rows(a, p, 0, 1.0, (145, 135, 133)); save('sw_conc', a, (2.0, 2.0))
a, p = img(1.0, 1.0); rows(a, p, 0, 1.0, (250, 248, 240)); save('sw_lamp', a, (1.0, 1.0))
for n, v in (('mcc_conc', 0.3), ('mcc_ceil', 0.3),('mcc_glaze', 0.35), ('mcc_glaze_b', 0.35), ('mcc_lounge', 0.35)):  # occlusion maps (mb.py OCC)
    Image.fromarray(np.full((4, 4, 3), int(round(v * 255)), np.uint8), 'RGB').save(OUT + 'occ_' + n + '.png')  # RGB: the glb's webp takes no 1-channel image
# (j1) the two video screens' housings, from photo R2 (sRGB medians): the frame (54, 53, 58), the mullions and ledge
# (34, 40, 50) and (30, 31, 38), the open bays over the face (35, 41, 50) low to (49, 57, 66) high; the stair towers'
# louvres pale slats on dark gaps (the zone reads 72-92 grey), their glass the overcast sky's near white (233-240)
# between thin dark mullions
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (54, 53, 58)); save('scr_frame', a, (2.0, 1.0))
# (j3) the head over the face a deep black hood (Sonnet's j2 review of R2: no grey louvre box): its posts, ledge and
# bays near black, the bays 3.5 m deep (mcg.json bay_d)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (22, 23, 27)); save('scr_dark', a, (2.0, 1.0))
a, p = img(4.0, 8.0, 32); hh = np.linspace(0, 1, a.shape[0])[:, None]  # u 4 m, v 0-1 up the bay (mb UVs)
a[:, :, :3] = (np.array([18, 19, 22]) * (1 - hh) + np.array([10, 10, 12]) * hh)[:, None, :]; a[:, :, 3] = 255
save('scr_bay', a, (4.0, 1.0))
a, p = img(2.0, 0.35); rows(a, p, 0, 0.35, (48, 50, 56)); rows(a, p, 0.05, 0.17, (196, 196, 200)); save('scr_louvre', a, (2.0, 0.35))
# (j2) R2's tower column (x 730-790): pale glass (230-245) with a thin dark transom about every 1.2 m and a dark
# floor band about 1 m deep every few storeys (rows 790-840, 1040-1100), not one clean white sheet
a, p = img(1.5, 3.6); rows(a, p, 0, 3.6, (220, 222, 226)); rows(a, p, 0, 0.9, (50, 52, 56))
for z in (1.5, 2.6): rows(a, p, z, z + 0.07, (62, 64, 70))
a[:, :int(0.08 * p), :3] = (62, 64, 70); save('scr_glass', a, (1.5, 3.6))
# (sb, 15 Dec) the screens' side walls: clear glass. Photo 07's left wall: its panes against the sky read 0.6-0.75 of the
# open sky beside them (linear); a slate tint at 30% over the sky gives that (fit). Its frame is scr_frame's own beams.
a, p = img(1.0, 1.0); rows(a, p, 0, 1.0, (40, 55, 60)); a[:, :, 3] = 77; save('scr_cheek', a, (1.0, 1.0), alpha=True)
# (j3) the box storeys under L3 (build.py BOX), photo R2's sRGB medians x 1.25 (the j2 render's ratio there). Image row 0
# is each band's top; the banded ones fit their band exactly (v 0-1).
# (b2, 13 Dec) paints <= 1: the x1.25 lift reversed in the space it was applied (sRGB tile values), BK = 1.0, every
# lifted value below back to R2's median. Refit after the light.
BK = 1.0
for n, c in (('tier_band', (47, 45, 50)), ('recess_soffit', (38, 36, 35)),
             ('void_ceil', (22, 21, 22)), ('recess_col', (81, 78, 75)), ('void_col', (23, 22, 23))):
    a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, tuple(int(BK * v) for v in c)); save(n, a, (2.0, 1.0))
# (k) L3's lip the red sign ribbon right across the stand (R2 rows 1346-1380, x 846-2500: red (178, 86, 89), white
# lettering about a fifth of it, one sign every 4.75 m), x 1.25 as the bands round it. Our own words on it, no sponsor:
# a ringed dot and the game's name (Dynasties), as R2's logo and name
from PIL import ImageDraw, ImageFont
a, p = img(4.75, 1.0); rows(a, p, 0, 1.0, tuple(min(255, int(BK * v)) for v in (178, 86, 89)))
im = Image.fromarray(a.astype(np.uint8), 'RGBA'); d = ImageDraw.Draw(im); H = a.shape[0]
f = ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../../assets/fonts/BarlowCondensed-Bold.ttf'), int(0.62 * H))
cx, cy, rr = int(0.32 * p), H // 2, int(0.26 * H)
d.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), fill=(250, 250, 250)); d.ellipse((cx - rr // 2, cy - rr // 2, cx + rr // 2, cy + rr // 2), fill=tuple(int(BK * v) for v in (178, 86, 89)))
d.text((cx + rr + int(0.12 * p), cy), 'DYNASTIES', font=f, fill=(250, 250, 250), anchor='lm')
save('tier_ribbon', np.asarray(im).astype(float), (4.75, 1.0))
# the glazed boxes, 2.44 m: a dark transom 0.5 m, dark glass (22, 24, 25) framed every 4.6 m, a pale balustrade at its foot
a, p = img(4.6, 2.44); rows(a, p, 0, 2.44, (22, 24, 25)); rows(a, p, 0, 0.5, (46, 45, 45))
a[int(0.5 * p):, :int(0.12 * p), :3] = (46, 45, 45); rows(a, p, 2.3, 2.38, (120, 120, 117)); save('box_glass', a, (4.6, 1.0))
# their floor slab, 0.8 m of pale concrete (124, 111, 103), a shadow line under its top edge
a, p = img(4.6, 0.8); rows(a, p, 0, 0.8, (124, 111, 103)); rows(a, p, 0, 0.05, (88, 80, 75)); save('box_slab', a, (4.6, 1.0))
# the recess's back wall, 2.9 m: dark (60, 57, 51) with the lit windows (194, 205, 196) of the rooms behind
a, p = img(4.6, 2.9); rows(a, p, 0, 2.9, (60, 57, 51)); a[int(0.9 * p):int(2.3 * p), int(0.5 * p):int(3.9 * p), :3] = (190, 200, 192)
a[int(0.9 * p):int(2.3 * p), int(2.15 * p):int(2.25 * p), :3] = (60, 57, 51); save('recess_wall', a, (4.6, 1.0))
# the lower recess's back, 3.3 m: near black (22, 21, 22), lit glass doors in it
a, p = img(6.0, 3.3); rows(a, p, 0, 3.3, (22, 21, 22)); a[int(0.9 * p):, int(1.0 * p):int(3.4 * p), :3] = (120, 126, 120)
a[int(0.9 * p):, int(2.15 * p):int(2.25 * p), :3] = (22, 21, 22); save('void_back', a, (6.0, 1.0))
# (k2) the SW stair tower's front (build.py screens_all), one tile its whole width (3.9 m) from z 6.3 (row bottom) to
# 40.6 (row 0), louvres over it. Bands from photo R2 down the tower's centre (screens: profile on its face plane, the
# solved R2 camera; sRGB medians, x 1.25 as the box bands): glass in two columns with transoms (rows 1.15, 1.4, 1.2, 0.65 m
# in its four runs; R2 236-250 there, the sky through it), dark spandrels 36.8-38.3, 30.4-31.7, 24.0-25.5 (55, 52, 60), then the
# base: slab 17.3-19.7 (106, 96, 93), the glazed lobby 15.0-17.3 (grey (150, 152, 147) over bright (235, 239, 242)),
# the dark lobby 12.0-15.0 (55, 50, 48), a pale balustrade 11.0-12.0 (213, 211, 217), shaded concrete 9.2-11.0
# (78, 70, 68) over a shadow line (50, 44, 41), the lit soffit 7.3-8.6 (227, 214, 208), black 6.3-7.3 (23, 22, 26)
# (b1) one atlas for both R2 towers' fronts (build.py screens_all UVs): u 0-TW the SW (slot) tower, TW-TW+TR the short
# tower at the housing's other end (its v from z 26.3). From photo R2, heights on each front's plane anchored on the
# face's foot (z 26.3), true sRGB medians (no lift): ONE frosted pane across (no centre mullion), 5 cm transoms every
# ~1.31 m, 0.2 m dark rails at 39.8 and 33.1 on both; the SW tower a dark floor band 30.6-31.9 and base band 24.2-25.7,
# one mullion 0.75 m in from its left in the glass; the short tower a base band 26.3-27.9. Below 24 the k2 bands stand
# (R2 agrees there; their x1.25 lift waits for the paint refit)
def paint_twr(TOP):  # (b2) the atlas from z 6.3 to TOP: 40.6 here (its old size, so the tiles after it keep their grain), 41.0 at the
    # file's end (R2: both towers' glass and dark band up to the louvres' foot at 41.0, rays on the slot tower's front)
    global a, p, Z, L_, R_, K, STEEL, XS, TW, TR, TH
    TW, TR = 3.9, 3.17; TH = TOP - 6.3; a, p = img(TW + TR, TH, 48); Z = lambda z: TOP - z  # metres down from the tile's top
    K = lambda c: tuple(min(255, int(BK * v)) for v in c); STEEL = (62, 58, 58)
    L_, R_ = slice(0, int(TW * p)), slice(int(TW * p), a.shape[1])
    def band(xs, z0, z1, c): a[int(Z(z1) * p):max(int(Z(z1) * p) + 1, int(Z(z0) * p)), xs, :3] = c; a[:, :, 3] = 255
    for z0, z1, c in ((39.9, min(TOP, 41.0), (243, 243, 241)), (41.0, TOP, (45, 44, 49)), (33.2, 39.7, (243, 242, 240)), (31.9, 33.0, (232, 229, 228)),
                      (25.7, 30.6, (233, 231, 231)), (39.7, 39.9, (60, 58, 61)), (33.0, 33.2, (62, 56, 55)),
                      (30.6, 31.9, (43, 43, 48)), (24.24, 25.77, (57, 55, 61))): band(L_, z0, z1, c)
    # (b3 tower) R2's band edges down the front (b3/twr_prof.py, display x 780-800 on the face plane r 120.93): base band
    # 24.24-25.77 (b3i3f drew 23.89-25.67: the tile's 24.0-24.2 was unpainted black); transoms ~3 px (0.07 m), the game's
    # 0.05 m drew 1 px and three of seven fell under the threshold
    for z in (38.5, 37.2, 35.85, 34.5, 29.3, 27.97, 26.67): band(L_, z - 0.035, z + 0.035, STEEL)
    for z0, z1 in ((25.7, 30.6), (31.9, 33.0), (33.2, 39.7), (39.9, min(TOP, 41.0))):
        a[int(Z(z1) * p):int(Z(z0) * p), int(0.75 * p):int(0.82 * p), :3] = STEEL
    # (b1d) re-measured on R2's whole display frame (rays on the short tower's front, z = h - 4.2): the glass runs 27.3-40.1
    # (b1 had 27.9-40.6, ~32 display px high), dark (45, 44, 49) over it to the louvres, a base band 26.3-27.3; ten panes,
    # transoms every ~1.27 m (photo display y 495-917); no 0.2 m rail at 33.1 (the photo's glass is unbroken there)
    for z0, z1, c in ((33.0, 40.1, (238, 232, 227)), (27.3, 33.0, (247, 245, 242)), (40.1, TOP, (45, 44, 49)),
                      (27.05, 27.3, (114, 109, 106)), (26.3, 27.05, (128, 114, 105))): band(R_, z0, z1, c)
    # (b2r2) the foot: R2 display y 972-983 a grey sill, 984-1016 a cream face (medians) across the column's whole width
    for z in (38.89, 37.61, 36.38, 35.10, 33.82, 32.61, 31.26, 30.03, 28.70): band(R_, z - 0.025, z + 0.025, STEEL)
    # (b1d) the SW tower's top run: R2 shows its left part (display x 700-750 over y 400-500, z 39.0-40.6) as the dark frame
    # (98, 96, 104) and a pale grid facade (136, 135, 144) beside the glass, not glass; below z 39 the Warne roof's end hides it
    XS = lambda u0, u1: slice(int(u0 * p), int(u1 * p))
    if TOP <= 40.6: band(XS(0.0, 1.35), 39.0, 40.6, (136, 135, 144)); band(XS(1.35, 1.6), 39.0, 40.6, (98, 96, 104))
    # (b2) gone at TOP 41.0: R2's 'grid facade' there is the Warne roof's end truss (a diagonal lattice with the sky through it,
    # display x 690-750, y 350-500) in front of the tower, the roof's to build; the tower's own front there is its glass
    def tglass(z0, z1, row):  # k2's lowest glass run, SW tower only
        t0, t1 = Z(z1), Z(z0); i0, i1 = int(t0 * p), int(t1 * p); a[i0:i1, L_, :3] = (150, 154, 160)
        a[i0:i1, L_, :3] += (np.linspace(34, -6, i1 - i0)[:, None, None] * np.linspace(1.0, 0.6, int(TW * p))[None, :, None])
        for k in range(int((z1 - z0) / row) + 1): a[int((t0 + k * row) * p):int(min(t1, t0 + k * row + 0.06) * p), L_, :3] = (68, 70, 74)
        for x in (0.0, TW / 2 - 0.04, TW - 0.08): a[i0:i1, int(x * p):int((x + 0.08) * p), :3] = (68, 70, 74)
    # (b3 tower) R2's lowest run measured (display y 1107-1279, z 24.24 down past 20.0): frosted glass as bright as the
    # runs over it (R2 250 v run 2's 233), transoms every 0.565 m from 24.24 (0.65 drew 6 v R2's 7 over z 20-24), no
    # centre mullion, the glass only to u 2.86 (R2's right edge x 793 on the face by rays, b3/twr_u.py: visible u 2.45 +
    # the 0.41 the left corner column hid), R2's dark (94, 90, 88) beyond it to the right column
    i0, i1 = int(Z(24.24) * p), int(Z(19.7) * p)
    a[i0:i1, L_, :3] = (94, 90, 88); a[i0:i1, :int(2.86 * p), :3] = (250, 250, 250)
    for z in np.arange(24.24 - 0.565, 19.7, -0.565): band(XS(0.0, 2.86), z - 0.025, z + 0.025, STEEL)
    a[i0:i1, int(2.86 * p):int(2.92 * p), :3] = STEEL
    for z0, z1, c in ((17.3, 19.7, (106, 96, 93)), (16.0, 17.3, (150, 152, 147)), (15.0, 16.0, (192, 195, 197)),
                      (12.0, 15.0, (55, 50, 48)), (11.0, 12.0, (190, 188, 193)), (9.2, 11.0, (78, 70, 68)),
                      (8.6, 9.2, (50, 44, 41)), (7.3, 8.6, (196, 186, 181)), (6.3, 7.3, (23, 22, 26))):
        band(L_, z0, z1, K(c))
    for x in (0.0, TW / 2 - 0.05, TW - 0.1): a[int(Z(17.3) * p):int(Z(15.0) * p), int(x * p):int((x + 0.1) * p), :3] = K((60, 58, 56))
    save('twr_front', a, (TW + TR, 1.0))
paint_twr(40.6)
# (b1d) the fascia under each face was R2's grey louvred band here; (sb r3d, ruling 3) it is now photo 07's window band,
# painted at the end of this file. This draw is the old tile's grain draw from R, kept so every tile after it keeps its
# seeded grain
R.normal(0, 1.2, (int(1.6 * 32), int(28.0 * 32)))
# (b2, 13 Dec, painted last so every tile above keeps its seeded grain) the Ponsford box band's detail from photo R2 (display
# x 1000-1600, y 1383-1575; the zoom at ~2x shows a mullion every ~4.6 m, as the tile). Colours are R2's own medians (no lift).
# The glazed boxes: the interior behind the glass, low in it (2.05-2.3 m down the 2.44 m band, ~17% of that strip lit
# above 80): seat groups (40, 52, 48) with pale frames (175, 178, 168), at fixed spots (no random draw)
a, p = img(4.6, 2.44); rows(a, p, 0, 2.44, (22, 24, 25)); rows(a, p, 0, 0.5, (46, 45, 45))
for u0, u1 in ((0.45, 1.55), (2.35, 2.95), (3.45, 4.25)):
    a[int(1.75 * p):int(2.3 * p), int(u0 * p):int(u1 * p), :3] = (40, 52, 48)
    a[int(1.75 * p):int(1.8 * p), int(u0 * p):int(u1 * p), :3] = (175, 178, 168)
    for u in np.arange(u0, u1 - 0.05, 0.55): a[int(1.75 * p):int(2.05 * p), int(u * p):int((u + 0.05) * p), :3] = (175, 178, 168)
a[int(0.5 * p):, :int(0.12 * p), :3] = (46, 45, 45); rows(a, p, 2.3, 2.38, (120, 120, 117))
# (ORCH 15 Dec, g3's flat dark band) photo 02 (day): pale mullions about every 1.15 m across the boxes' glass
for u in (1.15, 2.3, 3.45): a[int(0.5 * p):int(2.3 * p), int(u * p):int((u + 0.06) * p), :3] = (150, 150, 147)
save('box_glass', a, (4.6, 1.0))
# the floor slab: one sign every 13.8 m (R2: ~0.6 m panels, one per 8-15 m, ~3.2 m wide), the game's own name on it, no sponsor
a, p = img(13.8, 0.8); rows(a, p, 0, 0.8, (124, 111, 103)); rows(a, p, 0, 0.05, (88, 80, 75))
x0, x1, y0, y1 = int(1.0 * p), int(4.2 * p), int(0.12 * p), int(0.72 * p); a[y0:y1, x0:x1, :3] = (32, 84, 160)
im = Image.fromarray(a.astype(np.uint8), 'RGBA'); d = ImageDraw.Draw(im)
# the game's ringed-dot mark (the ribbon's) alone: R2 shows the panel ~42 render px wide, too small for a word (b2r2: 'DYNASTIES'
# read as a smudge)
# (b2r2b: a thin ring blurred away in the shipped 512 px tile's mips) a broad ring: white disc 0.5 m, a 0.16 m dot
cx, cy, rr = (x0 + x1) // 2, (y0 + y1) // 2, int(0.25 * p); ri = int(0.08 * p)
d.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), fill=(240, 240, 240)); d.ellipse((cx - ri, cy - ri, cx + ri, cy + ri), fill=(32, 84, 160))
save('box_slab', np.asarray(im).astype(float), (13.8, 1.0))
# the soffit (build.py box_faces: u metres along the bowl, v metres up its slope from the back wall, image bottom = the back):
# R2's dark concrete (38, 36, 35), a row of round downlights ~0.8 m out from the back about every 3.75 m (display ~155 px
# apart), small dark speaker boxes further out between them
a, p = img(3.75, 7.0, 64); rows(a, p, 0, 7.0, (38, 36, 35)); H = a.shape[0]
yy, xx = np.mgrid[0:H, 0:a.shape[1]]; m = (xx - 0.3 * p) ** 2 + (yy - (H - 0.8 * p)) ** 2 < (0.13 * p) ** 2  # (b2r2: 0.09 m did not show)
# (b2r2) the downlights are real lamps now (build.py box_lamps, box_lamp emissive in GroundModels.gd), not paint
a[H - int(2.75 * p):H - int(2.45 * p), int(2.0 * p):int(2.35 * p), :3] = (20, 20, 22)
save('recess_soffit', a, (3.75, 7.0))
# (b2) the stair towers' fronts up to 41.42 (build.py TWR_TOP): both towers' glass to the louvres' foot at 41.0 (R2), dark
# over it to 41.42 where the louvre tile's first dark band starts
paint_twr(41.42)
# the louvres (build.py: wall v = z / 1.22, absolute height): R2 both towers, a pale pair (0.245 m, a 0.12 m dark line, 0.245 m)
# every 1.22 m centred at z 42.33 + 1.22 k (photo pale ~200-238, dark ~46-59), dark 0.61 m between
a, p = img(2.0, 1.22); rows(a, p, 0, 1.22, (50, 50, 56)); c = 1.22 - (42.33 % 1.22)  # the pair's centre, metres down from the top
for t0, t1 in ((c - 0.305, c - 0.06), (c + 0.06, c + 0.305)): rows(a, p, t0, t1, (215, 215, 218))
save('scr_louvre', a, (2.0, 1.22))
# (b2r2, 13 Dec, painted last) the box level as photo R2 shows it (build.py BOX_U_R: u = bearing in radians x R, metres;
# R2 display x to u by rays on the model, +30 px for the model's box columns; b2r2/maps.py). One long tile each, 45 m:
# R2's own run where R2 sees it (u 487-532 wall, 463-505 slab), the same run on round the rest of the stand.
LW = 45.0
def ucols(u0, u1, ppm):  # absolute u metres -> this tile's columns (wrapping)
    return [int(((u0 + i / ppm) % LW) * ppm) for i in range(max(1, int(round((u1 - u0) * ppm))))]
# the back wall, 2.9 m (image row 0 its top): R2 medians (display y 1588-1665): cream (82, 79, 72); doors 2.35 m high, a
# poster panel 1.95 m (R2's own picture there: its median, no picture), a dark screen high up, the lit glass run (a dark
# 0.36 m transom, panes (193, 204, 196), mullions at R2's own places), dark glass boxes (27, 30, 26)
a, p = img(LW, 2.9, 12); rows(a, p, 0, 2.9, (82, 79, 72)); H = a.shape[0]; T = lambda m: int(m * p)
def wsec(u0, u1, c, top=0.0, bot=2.9):
    for x in ucols(u0, u1, p): a[T(top):T(bot), x, :3] = c
for u0, u1, c in ((486.964, 487.668, (203, 212, 212)), (487.668, 488.607, (167, 132, 90)), (490.838, 491.707, (20, 20, 22)),
                  (492.438, 493.433, (64, 64, 64)), (495.085, 496.916, (75, 75, 74))): wsec(u0, u1, c, 0.55)
wsec(495.95, 496.03, (50, 50, 50), 0.55); wsec(493.504, 495.014, (41, 52, 65), 0.95); wsec(499.453, 500.255, (29, 29, 33), 0.05, 0.9)
wsec(502.802, 509.921, (193, 204, 196), 0.36); wsec(502.802, 509.921, (37, 39, 33), 0.0, 0.36)
for u0, u1 in ((502.802, 502.872), (503.273, 503.297), (504.003, 504.285), (505.506, 505.576), (506.868, 507.056), (508.37, 508.441),
               (509.587, 509.611), (509.754, 509.921)): wsec(u0, u1, (40, 40, 40), 0.36)
wsec(509.921, 529.441, (27, 30, 26)); wsec(529.441, 530.018, (193, 204, 196), 0.36); wsec(529.441, 530.018, (37, 39, 33), 0.0, 0.36)
wsec(530.018, 531.632, (27, 30, 26))
# (ORCH 15 Dec, the survey's g3: the Ponsford's middle level read as a blank slot) photo 02 (2016, day, the Ponsford's
# glazed suites behind the middle tier): pale frames about every 1.5 m across the glass, a pale head line over it
for g0, g1 in ((509.921, 529.441), (530.018, 531.632)):
    for u in np.arange(g0 + 0.75, g1 - 0.3, 1.5): wsec(u, u + 0.1, (150, 150, 147), 0.3)
    wsec(g0, g1, (150, 150, 147), 0.3, 0.38)
a[:, :, 3] = 255
save('recess_wall', a, (LW, 1.0))
# the slab, 0.8 m: R2's signs at their own places and widths (display y 1480-1505 medians), the game's ringed mark centred
# on each (no sponsor): dark (37, 35, 39), blue (0, 78, 137), blue (16, 84, 121), red (110, 40, 52), grey (59, 56, 57),
# pink (157, 90, 93)
# (16 Dec, ORCH F16) 80 px a metre, not 12: up close the 0.6 m signs and their mark blurred (paint_l6.py draws it so)
a, p = img(LW, 0.8, 80); rows(a, p, 0, 0.8, (124, 111, 103)); rows(a, p, 0, 0.05, (88, 80, 75))
signs = ((463.039, 466.75, (37, 35, 39)), (476.869, 480.488, (0, 78, 137)), (481.41, 485.087, (16, 84, 121)),
         (494.153, 497.807, (110, 40, 52)), (498.227, 501.93, (59, 56, 57)), (502.299, 504.738, (157, 90, 93)))
y0, y1 = int(0.12 * p), int(0.72 * p)
for u0, u1, c in signs:
    for x in ucols(u0, u1, p): a[y0:y1, x, :3] = c
    xc, yc = int((((u0 + u1) / 2) % LW) * p), (y0 + y1) / 2
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]; rr = (xx + 0.5 - xc) ** 2 + (yy + 0.5 - yc) ** 2
    a[rr < (0.25 * p) ** 2, :3] = (240, 240, 240); a[rr < (0.08 * p) ** 2, :3] = c
save('box_slab', a, (LW, 1.0))
# the downlights' own colour (R2: their lit pixels' median (253, 217, 183)); GroundModels.gd lights them
a, p = img(1.0, 1.0, 16); rows(a, p, 0, 1.0, (253, 217, 183)); save('box_lamp', a, (1.0, 1.0))
# (C) the Warne lamp row's three round lamps: white (GroundModels.gd lights them)
a, p = img(1.0, 1.0, 16); rows(a, p, 0, 1.0, (255, 255, 255)); save('globe_lamp', a, (1.0, 1.0))
# (b3 i3r2) the Ponsford's L3 mid portal from photo R2's zoom (display x 2035-2240, y 1125-1212, ~42 px/m), each paint
# its R2 median over the lid's (201, 196, 200) times paint_white's 235 (the same face, the same shade):
# the doorway (x 2087-2180, y 1161-1203 -> 2.26 x 1.19 m): a dark-grey recess (R2 34 -> 40) with a framed glass panel
# each side, left x 2090-2105 (0.36 m), right x 2157-2179 (0.52 m, a mullion at 2167), a transom 11 px (0.31 m) under
# its top, frame lines R2 p90 50 -> 58; between them the opening, darker (R2 31 -> 36)
a, p = img(2.26, 1.19); rows(a, p, 0, 1.19, (40, 38, 41))
M = lambda m: int(m * p); FR = (58, 54, 58)
a[:, M(0.44):M(1.70), :3] = (36, 34, 38)
for x in (0.07, 0.44, 1.70, 1.95, 2.24): a[M(0.05):, M(x) - 2:M(x) + 3, :3] = FR
a[M(0.29):M(0.33), M(0.07):M(0.44), :3] = FR; a[M(0.29):M(0.33), M(1.70):M(2.24), :3] = FR
save('pon_door', a, (2.26, 1.19))
# the pale ribbed box either side of it (left x 2035-2087, y 1125-1203 -> 1.37 x 2.05 m, outer edge at u 0; the right box
# takes it mirrored): R2 median (135, 123, 119) -> (158, 145, 141), ribs every 5.5 px (0.145 m) R2 p90 165 / p10 80 ->
# light 0.10 m (176, 162, 157) over dark 0.045 m (110, 101, 98); a framed panel at its foot (x 2040-2085, y 1173-1200:
# 0.13-1.32 m in, 1.26-1.97 m down), a dark sign in it (x 2063-2073, y 1185-1190) and a round dark lamp near its top
# outer corner (x 2040, y 1142: 0.13 m in, 0.45 m down, ~8 px = 0.2 m across, R2 47 -> 55)
a, p = img(1.37, 2.05); rows(a, p, 0, 2.05, (176, 162, 157))
for y in np.arange(0.10, 2.05, 0.145): a[M(y):M(y + 0.045), :, :3] = (110, 101, 98)
FB = (70, 64, 62)
a[M(1.26):M(1.30), M(0.13):M(1.32), :3] = FB; a[M(1.93):M(1.97), M(0.13):M(1.32), :3] = FB
a[M(1.26):M(1.97), M(0.13):M(0.17), :3] = FB; a[M(1.26):M(1.97), M(1.28):M(1.32), :3] = FB
a[M(1.58):M(1.71), M(0.74):M(1.00), :3] = (49, 46, 50)
yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]; a[(yy - M(0.45)) ** 2 + (xx - M(0.13)) ** 2 < M(0.10) ** 2, :3] = (55, 50, 50)
save('pon_sidebox', a, (1.37, 2.05))
for n, c in (('pon_box', (158, 145, 141)), ('pon_dot', (55, 50, 50))):
    a, p = img(1.0, 1.0, 16); rows(a, p, 0, 1.0, c); save(n, a, (1.0, 1.0))
# (C, 43fdc94f 13 Dec 21:50) PAINTS = MAIN for every new stand tile. Photo R2 is a night photo: its STRUCTURE (panes,
# transoms, bands, mullions, doors, ribs) is geometry evidence, its COLOURS are not paint evidence. Each tile above keeps
# its drawn structure; its colours are re-mapped here, one rule for all: every drawn colour has a KIND (the surface it
# is) and a reference (the base of that kind in that tile). Its new colour is main's paint for that kind (paint.py /
# paint5.py on main, untinted, main's hue and chroma) times its brightness ratio to the reference in linear light (the
# detail's contrast, taken from R2: structure, not paint). Lit glass, lit doors and lit soffits (lit from inside at night)
# take their kind's main paint flat (ratio 1); lamps are unlit. The G2 tiles (20:33 list) take one flat main paint.
MAINP = {'CONC': (150, 152, 152),   # paint.py conc_grey
         'DARK': (62, 66, 72),      # paint.py steel_dark
         'BLACK': (18, 20, 24),     # paint.py screen: openings, hoods, voids
         'PALE': (238, 238, 234),   # paint.py paint_white
         'GLASS': (34, 40, 46),     # glazing(): slate glass
         'MULL': (52, 56, 60),      # glazing(): mullions
         'RAIL': (20, 22, 24),      # tier_rail's bars
         'TREAD': (150, 152, 152), 'RISER': (150, 152, 152),  # paint.py tread_dark, tread_dark_riser (17 Dec F11, fec7e660: the bowl's concrete)
         'BAND': (204, 206, 206),   # main's pale band under each tier lip (tier_fascia)
         'LED': (62, 66, 80),       # (23 Dec) the Warne's LED boards switched off: December 2025 photo, sunlit, against our own face there
         'GLASS07': (160, 170, 184)}  # (sb r3c) the stair towers' glass by day: photo 07's grey-blue, its level (see twr_front)
# tier_ribbon (43fdc94f 22:38, option a): main's dark steel, the white ring + DYNASTIES kept (the real one is an LED ad
# ribbon; the game's fence boards have no red of their own, each is drawn in the clubs' colours)


def _lin(c):
    c = np.asarray(c, float) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def _srgb(l):
    l = np.clip(l, 0, 1)
    return 255.0 * np.where(l <= 0.0031308, l * 12.92, 1.055 * l ** (1 / 2.4) - 0.055)


def _Y(l): return l[..., 0] * 0.2126 + l[..., 1] * 0.7152 + l[..., 2] * 0.0722


def recolour(name, pal, default=None):
    """pal: [(drawn sRGB, kind, ref sRGB or None)], ref None = flat. Each pixel takes its nearest drawn colour's entry
    (grain and gradients ride along by the pixel's own brightness); default the same for colours over 40 away."""
    im = Image.open(OUT + name + '.png'); mode = im.mode; a = np.asarray(im).astype(float); rgb = a[..., :3]
    P = np.array([p[0] for p in pal], float); d = np.linalg.norm(rgb[..., None, :] - P[None, None], axis=-1)
    k = d.argmin(-1); far = d.min(-1) > 40
    lp = _lin(rgb); out = np.zeros_like(rgb)
    for i, (c, kind, ref) in enumerate(pal + ([default] if default else [])):
        m = (k == i) & ~far if i < len(pal) else far
        if not m.any(): continue
        base = _lin(MAINP[kind])
        f = 1.0 if ref is None else (_Y(lp[m]) / max(_Y(_lin(ref)), 1e-5))[:, None]
        out[m] = _srgb(base * f)
    if far.any() and not default:
        out[far] = rgb[far]; u, n = np.unique(np.round(rgb[far] / 4) * 4, axis=0, return_counts=True)
        print('RECOLOUR', name, 'unmapped px', int(far.sum()), [(tuple(int(x) for x in u[i]), int(n[i])) for i in np.argsort(-n)[:6]])
    a[..., :3] = out; Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), mode).save(OUT + name + '.png')


def flat(name, kind):  # a G2 tile: one main paint, alpha kept
    im = Image.open(OUT + name + '.png'); a = np.asarray(im).copy(); a[..., :3] = MAINP[kind]
    Image.fromarray(a, im.mode).save(OUT + name + '.png')


G = 'GLASS'
# the stair towers' fronts: glass lit at night -> main's glass; dark bands, transoms, frames by their ratio to the dark
# band over the glass; the base storeys' concrete by its ratio to the slab; the pale balustrade paint_white; the lit soffit
# and the short tower's foot band (G2) flat concrete
DK, CN = (45, 44, 49), (106, 96, 93)
# (sb r3c, 43fdc94f 15 Dec 08:05 #1) the columns beside the LED (these towers' fronts) by day as photo 07: grey-blue
# glass at 07's level (its right column 135 mean over panes and mullions), no lift; this replaces PAINTS=MAIN for this
# tile and scr_glass. R2 (an evening photo, lights on) is their lit look: GroundModels LIT_ROOMS lights them after dark.
# The glass's darker runs by their ratio to it.
GP, GW = 'GLASS07', (243, 243, 241)
recolour('twr_front', [((243, 243, 241), GP, None), ((243, 242, 240), GP, None), ((232, 229, 228), GP, GW),
    ((233, 231, 231), GP, GW), ((238, 232, 227), GP, GW), ((247, 245, 242), GP, None), ((250, 250, 250), GP, None),
    ((150, 152, 147), GP, GW), ((192, 195, 197), GP, GW), ((190, 188, 193), 'PALE', None),
    ((196, 186, 181), 'CONC', None), ((128, 114, 105), 'CONC', None), ((114, 109, 106), 'CONC', None),
    ((106, 96, 93), 'CONC', CN), ((78, 70, 68), 'CONC', CN), ((50, 44, 41), 'DARK', DK), ((55, 50, 48), 'DARK', DK),
    ((45, 44, 49), 'DARK', DK), ((43, 43, 48), 'DARK', DK), ((57, 55, 61), 'DARK', DK), ((60, 58, 61), 'DARK', DK),
    ((62, 56, 55), 'DARK', DK), ((62, 58, 58), 'DARK', DK), ((94, 90, 88), 'DARK', DK), ((60, 58, 56), 'DARK', DK),
    ((23, 22, 26), 'BLACK', None), ((0, 0, 0), 'BLACK', None)])
# the Ponsford boxes' glass: panes main's glass; the lit rooms behind (seat groups, frames) are night light -> glass too;
# the transom and frames main's mullion; the balustrade at the foot paint_white by its ratio to R2's pale (158, 145, 141)
recolour('box_glass', [((22, 24, 25), G, None), ((40, 52, 48), G, None), ((175, 178, 168), G, None),
    ((46, 45, 45), 'MULL', None), ((120, 120, 117), 'PALE', (158, 145, 141)), ((150, 150, 147), 'CONC', None)])
# the screen housing: frame / hood / bays dark steel by their ratio to the frame (54, 53, 58) (the fascia: 07's band, below); the hood and bays
# are openings (main's screen black, by their ratio to the hood); louvre slats paint_white; tower glass main's glass
FR = (54, 53, 58)
recolour('scr_frame', [(FR, 'DARK', None)])
recolour('scr_dark', [((22, 23, 27), 'BLACK', None)])
recolour('scr_bay', [((18, 19, 22), 'BLACK', (22, 23, 27)), ((10, 10, 12), 'BLACK', (22, 23, 27))])
recolour('scr_louvre', [((50, 50, 56), 'DARK', None), ((215, 215, 218), 'PALE', None)])
# (sb r3c #1) the towers' other glass faces (and Punt Road's) the same 07 grey-blue as the city end's fronts
recolour('scr_glass', [((220, 222, 226), GP, None), ((50, 52, 56), 'DARK', None), ((62, 64, 70), 'DARK', (50, 52, 56))])
# the Warne's tiles (sw_*): their GroundModels tints go to 1.0 (untinted)
recolour('sw_box', [((145, 135, 133), 'CONC', None), ((82, 80, 83), G, None), ((42, 41, 42), 'MULL', None),
    ((52, 51, 52), 'MULL', None), ((21, 22, 24), 'DARK', None)])  # its head (G2): flat dark steel
recolour('sw_balus', [((154, 143, 141), 'CONC', None), ((182, 169, 166), 'CONC', (154, 143, 141))])
for n in ('sw_conc', 'sw_recess_lo'): flat(n, 'CONC')
# (23 Dec) the fronts' faces behind the LED boards (warne_deck.py): what shows of them under a board is the dark gap over
# the glass in both new photos, so the void's black, not concrete
for n in ('sw_fascia', 'sw_fascia3'): flat(n, 'BLACK')
# (C) the box storey's glazing and the board row: drawn lines, main's paints; the boards' colours as drawn
SWG = [((145, 135, 133), 'CONC', None), ((82, 80, 83), G, None), ((42, 41, 42), 'MULL', None), ((52, 51, 52), 'MULL', None),
       ((21, 22, 24), 'DARK', None)]
recolour('sw_recess', SWG); recolour('sw_recess_glz', SWG)
recolour('sw_board', [((238, 238, 234), 'PALE', None)])
# (16 Dec F05, his "why are there random rectangles of red and blue?") the board row's boards were bare colour blocks;
# photo 05's boards all carry lettering. Ours carry the game's own mark, no sponsor (as the slab signs and the ribbon): the
# white boards the ringed mark and DYNASTIES in dark, the near-black ones the same in white, the coloured ones the ringed mark
# alone in white. Drawn on the recoloured tile, so the boards' colours stay as drawn; ship_mcg.py ships the tile as painted
def mark_boards(n='sw_board'):
    from PIL import ImageDraw, ImageFont
    im = Image.open(OUT + n + '.png').convert('RGB'); A_ = np.asarray(im); d = ImageDraw.Draw(im); p = BRD_P
    y0, y1 = int(0.03 * p), int((BRD_H - 0.03) * p); hb = y1 - y0; cy = (y0 + y1) / 2; rr = 0.20 * hb; ri = 0.4 * rr
    f = ImageFont.truetype(os.path.join(HERE, '../../../../assets/fonts/BarlowCondensed-Bold.ttf'), int(0.55 * hb))
    u = 0.0
    for w, c in BRD:
        x0, x1 = int(u * p), int((u + w) * p); u += w; white = c == (238, 238, 234)
        bg = tuple(int(v) for v in np.median(A_[y0 + 2:y1 - 2, x0 + 2:x1 - 2].reshape(-1, 3), 0))
        ink = (30, 36, 52) if white else (238, 238, 234); cx = (x0 + x1) / 2
        if white or c == (30, 36, 52):
            tw = d.textlength('DYNASTIES', font=f); gap = 0.25 * hb; cx -= (2 * rr + gap + tw) / 2 - rr
            d.text((cx + rr + gap, cy), 'DYNASTIES', font=f, fill=ink, anchor='lm')
        d.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), fill=ink); d.ellipse((cx - ri, cy - ri, cx + ri, cy + ri), fill=bg)
    im.save(OUT + n + '.png')


# (16 Dec F05, his "bizarre, seemingly random geometries in the glass behind the white seats") the Olympic's suite storey
# (build.py oly_suite, BOX_FIT: v 0 at L2's back floor, 1 at L3's lip). (24 Dec) Measured on photo 03 from its own spot (E end)
# and the same in photos 10 (2023) and b_wide_dec2025: ONE concrete pier a metre wide to each bay of seats (every 7.1 degrees,
# 1.5 before the aisle), wide dark glass between, a plain wall at its foot behind the last row, a 0.85 m beam over it with
# plates 3.7 m by 0.55 m, dark up to L3's lip. The game's ringed mark on the plates (no sponsor), two to a tile. A tile is two bays,
# 14.2 degrees (26.86 m), its u 0 at bearing 0: piers at u 0.28 and 0.78 stand at bearings 46.6, 53.7, 60.8 and 67.9 as in photo 03.
# Was a pier every 4.6 m and glass to the floor.
def paint_oly_suite():
    from PIL import ImageDraw
    W_M, H_M, PPM = 26.86, 6.3, 40; W, H = int(W_M * PPM), int(H_M * PPM); rg = np.random.default_rng(31)
    a = np.zeros((H, W, 3)); Y = lambda v: int(round((1 - v) * H)); FOOT, HEAD, BEAM = 0.374, 0.690, 0.826
    def band(v0, v1, c): a[Y(v1):Y(v0)] = c
    band(0.0, FOOT, (150, 152, 152))  # the wall behind the last row
    g0, g1 = Y(HEAD), Y(FOOT); t = np.linspace(1, 0, g1 - g0)[:, None, None]
    a[g0:g1] = np.array((36, 41, 47)) * (1 - t) + np.array((48, 54, 60)) * t  # the glass, a little lighter at its head
    for c in (0.28, 0.78):
        for i in range(1, 5): xi = int((c + 0.1 * i) % 1.0 * W); a[g0:g1, xi:xi + 2] = (58, 62, 66)  # its frames
    for c in (0.28, 0.78): a[g0:g1, int((c * W_M - 0.48) * PPM):int((c * W_M + 0.48) * PPM)] = (150, 152, 152)  # the piers
    band(HEAD - 0.012, HEAD, (40, 42, 46))  # the glass's head, in the beam's shadow
    band(HEAD, BEAM, (150, 152, 152))  # the beam (main's concrete)
    band(BEAM, BEAM + 0.015, (52, 54, 58))  # its top edge
    band(BEAM + 0.015, 1.0, (28, 30, 34))  # dark under L3's fascia
    im = Image.fromarray(np.clip(a + rg.normal(0, 1.5, (H, W, 1)), 0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    p0 = Y(HEAD + 0.10); p1 = Y(HEAD + 0.013)
    for u0, w, c, ink in ((9.4, 3.7, (232, 232, 228), (30, 36, 52)), (22.6, 3.7, (30, 44, 80), (238, 238, 234))):
        x0, x1 = int(u0 * PPM), int((u0 + w) * PPM); d.rectangle((x0, p0, x1 - 1, p1 - 1), fill=c)
        cx, cy = (x0 + x1) / 2, (p0 + p1) / 2; rr = 0.3 * (p1 - p0); ri = 0.4 * rr
        d.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), fill=ink); d.ellipse((cx - ri, cy - ri, cx + ri, cy + ri), fill=c)
    im.save(OUT + 'oly_suite.png'); TILE['oly_suite'] = (W_M, 1.0)


mark_boards(); paint_oly_suite()
for n in ('sw_tread', 'sw_tread2'): flat(n, 'TREAD')
for n in ('sw_tread_riser', 'sw_tread2_riser'): flat(n, 'RISER')
flat('sw_soffit', 'DARK'); flat('sw_ribbon', 'LED')
for n in ('sw_lamp', 'box_lamp', 'globe_lamp'): flat(n, 'PALE')  # lamps unlit (G2: no glow)
# the box storeys' bands and recesses: concrete (their night darkness is the light's), the L2 front band main's pale band
recolour('recess_soffit', [((38, 36, 35), 'CONC', None), ((20, 20, 22), 'CONC', (38, 36, 35))])
for n in ('recess_col', 'void_ceil', 'void_col'): flat(n, 'CONC')
flat('tier_band', 'BAND')
recolour('void_back', [((22, 21, 22), 'CONC', None), ((120, 126, 120), G, None)])
# (ORCH 15 Dec 20:48, was G2 flat: the blank back wall and slab of the survey's g3) the box level's drawn structure kept,
# main's paints: the wall concrete, its glass (lit run and dark boxes) main's glass, frames and head concrete, doors and
# screens dark; the slab concrete, its signs as drawn (the game's mark)
recolour('recess_wall', [((82, 79, 72), 'CONC', None), ((193, 204, 196), G, None), ((27, 30, 26), G, None),
    ((37, 39, 33), 'MULL', None), ((40, 40, 40), 'MULL', None), ((150, 150, 147), 'CONC', None), ((203, 212, 212), 'PALE', None),
    ((20, 20, 22), 'BLACK', None), ((29, 29, 33), 'BLACK', None), ((64, 64, 64), 'DARK', None), ((75, 75, 74), 'DARK', None),
    ((50, 50, 50), 'DARK', None), ((41, 52, 65), 'DARK', None), ((167, 132, 90), 'DARK', None)])
recolour('box_slab', [((124, 111, 103), 'CONC', None), ((88, 80, 75), 'CONC', (124, 111, 103))])
# the Ponsford L3 portal: the doorway dark steel by its ratio to the recess; the side boxes and lids paint_white
recolour('pon_door', [((40, 38, 41), 'DARK', None), ((36, 34, 38), 'DARK', (40, 38, 41)), ((58, 54, 58), 'DARK', (40, 38, 41))])
PB = (176, 162, 157)
recolour('pon_sidebox', [(PB, 'PALE', None), ((110, 101, 98), 'PALE', PB), ((70, 64, 62), 'PALE', PB),
    ((49, 46, 50), 'PALE', PB), ((55, 50, 50), 'PALE', PB)])
flat('pon_box', 'PALE'); flat('pon_dot', 'DARK')
# rails: main's tier_rail bars; the Ponsford balustrade (G2) the same, flat
recolour('tier_rail_po', [((16, 18, 20), 'RAIL', None)]); flat('tier_balus_po', 'RAIL')
# the ribbon: its structure and the game's mark kept, its base main's dark steel (22:38)
recolour('tier_ribbon', [((178, 86, 89), 'DARK', None), ((250, 250, 250), 'PALE', None)],
         ((0, 0, 0), 'PALE', (250, 250, 250)))  # the letters' soft edges by their brightness to the white
# (sb band_r2: 43fdc94f 15 Dec 11:50, AGY) the band under each LED, between the top row and the screen's foot, as photo
# R2 (2022; the screens were replaced after photo 07's 2013 windows, and the newer photo rules what exists): a solid dark
# wall of 1.5 m panels with louvred vents. Measured on R2 (LED face x 862-1905 = 25.24 m, 41.3 px/m, rows 1026-1086):
# panel joints at e = 0.75 + 1.5 k (dips at +-2.27, +-3.77, +-8.27), five vents 1.4 m wide filling the panels at e 0,
# +-6.0, +-10.5 (edges x 917-974, 1104-1161, 1354-1410, 1601-1661, 1786-1848), their tops 0.25 m under the face
# (10-11 px), running down behind the seats (kept to 1.6 m, the b1d read); a door 1.05 m wide in each end panel
# (e +-11.41 to +-12.45), its head groove 0.2 m under the face. Structure from R2, colour not: R2 is an evening photo,
# so its medians (wall 55, 53, 55; joints 47, 46, 49; vents 39, 37, 42; door 67, 65, 67) are drawn, then recoloured by
# kind (below, the PAINTS=MAIN rule): main's dark steel by each one's ratio to the wall, so by day it is the dark panel
# the day photos read (62 painted, 07's dark housing 60-67), the same paint as the frame above it (R2: wall 55 v frame
# 54). Row 0 = the LED's foot; u centred on the LED (build.py screens_all: u = (e - lc + 14) / 28,
# v = (z - (zf - 3)) / 3), so the stands' wall under it carries the same panels. Punt Road: NO PHOTO, the same tile
# (the pattern is symmetric about the LED's centre, so mirrored it is the same)
FW, FJ, FV, FS, FD, FG = (55, 53, 55), (47, 46, 49), (39, 37, 42), (30, 29, 33), (67, 65, 67), (41, 40, 43)
a, p = img(28.0, 3.0, 64); X = lambda e: int((14.0 + e) * p)
rows(a, p, 0, 3.0, FW)
for k in range(-10, 10): a[:, X(0.75 + 1.5 * k) - 1:X(0.75 + 1.5 * k) + 1, :3] = FJ
for e in (-10.5, -6.0, 0.0, 6.0, 10.5):
    a[int(0.25 * p):int(1.6 * p), X(e - 0.7):X(e + 0.7), :3] = FV
    for k in range(int(0.25 * p) + 2, int(1.6 * p), 6): a[k:k + 2, X(e - 0.7):X(e + 0.7), :3] = FS  # the slats
for s in (-1, 1):
    x0, x1 = sorted((X(s * 11.41), X(s * 12.45)))
    a[int(0.2 * p):int(1.6 * p), x0:x1, :3] = FD; a[int(0.2 * p):int(0.24 * p), x0:x1, :3] = FG
save('scr_fascia', a, (28.0, 3.0))
recolour('scr_fascia', [(c, 'DARK', FW) for c in (FW, FJ, FV, FS, FD, FG)])
# (sb r3g, 43fdc94f 19:29 #1) the louvred band's underside outboard of each side of the slab (build.py screen_setback,
# 3.25 m across x 16.9 m front to face; u 0 by the slab, 1 outboard; row 0 = the front edge). R2's pale runs (rows
# 154-420 at x 811 and 1962) cast onto the underside plane (z 41.55), offset-corrected, metres back from R2's front edge,
# both sides alike within 0.1 m: a single slat then four pairs, 0.7 m deep each; across it a dark strip by the slab
# (0.4 m), the slats 2.05 m, a dark outer frame 0.8 m. Pale and dark as scr_louvre's (the towers' louvres)
a, p = img(3.25, 16.9, 32); rows(a, p, 0, 16.9, (50, 50, 56)); X = lambda e: int(e * p)
for t0, t1 in ((0.46, 1.14), (2.71, 3.48), (3.90, 4.62), (6.21, 6.96), (7.43, 8.12), (9.74, 10.48), (10.95, 11.64),
               (13.30, 14.02), (14.51, 15.16)):
    a[int(t0 * p):int(t1 * p), X(0.4):X(2.45), :3] = (215, 215, 218)
save('scr_corner', a, (3.25, 16.9))
recolour('scr_corner', [((50, 50, 56), 'DARK', None), ((215, 215, 218), 'PALE', None)])
# (F18E) the drum stairs' light mesh panel: light grey, the gaps 82% clear, 1 px wires every 6 px at 60% (stands 17 Dec)
a = np.zeros((128, 128, 4)); a[:, :, :3] = (205, 210, 216); a[:, :, 3] = 45; a[::6, :, 3] = 150; a[:, ::6, 3] = 150
save('mcc_mesh_l', a, (1.0, 1.0), alpha=True)
# (A9, his 17 Dec "should be reflective black glass box here") the L3 box's glass and ends: black glass, opaque; the
# game mirrors the sky in it by its name (*glass*)
# (A9) as reflective glass: flat (22, 24, 28) rendered (0, 0, 5), a hole. Its reflection painted in: dark at the foot,
# lighter to the head (build.py maps it once from foot to head), a dark joint every 1.9 m
a, p = img(1.9, 1.63); v_ = (np.linspace(1.0, 0.0, a.shape[0]) ** 1.5)[:, None, None]
a[:, :, :3] = np.array((44.0, 48.0, 55.0)) + np.array((74.0, 78.0, 83.0)) * v_; a[:, :2, :3] = (12, 13, 15); a[:, :, 3] = 255
save('mcc_bx_blkglass', a, (1.9, 1.63))
def exit_sign():  # (A1x, ORCH 17 Dec 21:20: "the EXIT sign over the A1 glass doors (green running-man style sign as in the
    # real lounge photos, lit)") build.py's sign box over the A1 doors: 0.60 x 0.24 m, a white running figure and doorway on
    # green. Drawn 4x and reduced (smooth edges), no grain: GroundModels.gd draws it unshaded (lit)
    from PIL import ImageDraw
    S = 4; im = Image.new('RGB', (320 * S, 128 * S), (14, 128, 70)); d = ImageDraw.Draw(im); wh = (246, 252, 246)
    def limb(pts, w):
        pts = [(x * S, y * S) for x, y in pts]; d.line(pts, fill=wh, width=w * S)
        for x, y in pts: d.ellipse((x - w * S / 2, y - w * S / 2, x + w * S / 2, y + w * S / 2), fill=wh)
    d.rectangle((6 * S, 6 * S, 314 * S - 1, 122 * S - 1), outline=wh, width=2 * S)  # the face's thin white edge
    d.rectangle((204 * S, 16 * S, 272 * S, 112 * S), fill=wh)  # the doorway
    d.ellipse((120 * S, 14 * S, 146 * S, 40 * S), fill=wh)  # the head
    limb([(126, 48), (104, 78)], 17)  # the trunk, leaning into the run
    limb([(128, 48), (152, 60), (172, 50)], 9); limb([(124, 48), (96, 50), (82, 66)], 9)  # the arms
    limb([(106, 78), (136, 88), (140, 112), (152, 112)], 11); limb([(102, 78), (80, 96), (52, 102)], 11)  # the legs
    im.resize((320, 128), Image.LANCZOS).save(OUT + 'exit_sign.png'); TILE['exit_sign'] = (0.60, 0.24)


exit_sign()
def warne_paints():
    """(23 Dec) the Shane Warne Stand since December 2025: a step of a stair (a yellow bar on the upper half of its
    riser, a dark line under that, concrete below; photos of December 2025 and 2026) and the red panel over each doorway, plain: no lettering on it; behind its lower tier the beige
    walls and the windows with their dark frames, one pane to a tile"""
    a, p = img(1.2, 0.16, 200); rows(a, p, 0, 0.16, (150, 151, 150)); rows(a, p, 0, 0.075, (170, 142, 62)); rows(a, p, 0.075, 0.09, (58, 56, 50)); save('sw_aisle_nose', a, (1.2, 0.16))
    a, p = img(1.0, 0.5, 64); rows(a, p, 0, 0.5, (196, 32, 62)); save('sw_exit_sign', a, (1.0, 0.5))
    a, p = img(1.0, 1.0, 32); rows(a, p, 0, 1.0, (178, 156, 124)); save('sw_beige', a, (1.0, 1.0))
    a, p = img(1.2, 1.6, 80); rows(a, p, 0, 1.6, (222, 230, 238)); a[:, :6, :3] = a[:, -3:, :3] = (38, 41, 45); rows(a, p, 0.52, 0.58, (38, 41, 45)); save('sw_day', a, (1.2, 1.6))


warne_paints()

def daylight():
    """(24 Dec) the glass beside the two screens as photos 03, 10 (2023) and the 2026 one from the boundary show it from the field: white with the
    day behind it (scr_day, GroundModels.DAY_WINDOWS), a dark pane seen from the air (photo 25). And the city end's tower under it, storey by storey off
    the 2026 photo: two open storeys with the day through them, a slab and a wall between; under them the trees outside"""
    a, p = img(1.0, 1.0, 32); rows(a, p, 0, 1.0, (59, 64, 69)); save('scr_day', a, (1.0, 1.0))
    im = np.asarray(Image.open(OUT + 'twr_front.png').convert('RGB')).copy(); p = 48; Y = lambda z: int((41.42 - z) * p); w = int(3.9 * p); conc, dark = (im[Y(z), w // 2 + 20].copy() for z in (18.5, 13.4))
    wall = np.clip(conc * 1.12, 0, 255)
    for z0, z1, c in ((15.7, 17.3, conc), (13.95, 15.7, dark), (13.5, 13.95, wall), (12.3, 13.5, dark), (11.65, 12.3, wall), (9.75, 11.65, dark), (8.6, 9.75, conc), (8.1, 8.6, dark), (6.9, 8.1, (74, 84, 80)), (6.3, 6.9, dark)): im[Y(z1):Y(z0), :w] = c
    Image.fromarray(im).save(OUT + 'twr_front.png')


daylight()
json.dump(TILE, open(OUT + 'tiles.json', 'w'))
print('tier fronts painted')
