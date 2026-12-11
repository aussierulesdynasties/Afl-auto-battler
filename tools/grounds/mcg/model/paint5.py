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
# every other stand: the same pale band (the 2015 photo's band, signage there), then the glazed boxes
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
# the recess's back wall behind the bank (photo 01: the dark rooms behind the drums, about (56, 56, 59)). Its own
# material: it faces the ground, not down, so the soffits' fit turned it maroon (s2: 70, 53, 70)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (30, 32, 35)); save('mcc_recess', a, (2.0, 1.0))
# L3's soffit over the glazed storey: lighter in photo 01 (about (62, 65, 58)) than the concourse's ceiling (45, 44, 45),
# so its own material for its own fit
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (30, 32, 35)); save('mcc_soffit', a, (2.0, 1.0))
# the solid slate balustrade on L2's front right of the plate (photo 01, x 2496 on: about (88, 104, 129) at x 2900)
# (painted warmer than that: the shade there renders it greener and bluer, round 3 85,127,159 against the photo's 90,106,132)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (93, 86, 107)); save('mcc_panel', a, (2.0, 1.0))
# the grey strip under L2's white band (photo 01, about (85, 88, 87))
# (painted warmer than that: the shade renders it cyan, t4 99,117,120 against the photo's 90,94,87 under L3)
# (t64c) less green: t64b rendered it (86, 92, 87) against the photo's (88, 88, 86) (pxcol.py)
a, p = img(2.0, 1.0); rows(a, p, 0, 1.0, (82, 67, 57)); save('mcc_grey', a, (2.0, 1.0))
# The glazed storey (photo 01: median about (85, 87, 87), its darkest tenth about 55, its brightest 130): dark glass
# mirroring the bowl across, so soft bands of reflected seats and stands in it, pale frames every 1.5 m and a transom
# at door height. The walls deep under the slabs take only part of the sky's light (mb.py OCC), so the tile is
# painted brighter than it renders. Fitted on rounds 4-5 (the light there renders R x1.24, G x1.51, B x1.69, plus the
# sky's reflection): these are the albedos that land on the photo's tenth, median and top tenth.
def glass(n, tw, th, rooms=(3,), lit=0.0, crowd=1.0, pitch=(0.1, 0.15), frame=0.12):
    # Photo 01 at 1:1: most panes mirror the stand across the ground, its seat rows running across the pane at a slant
    # (each pane at its own angle), brighter at the top where the upper tiers and roof show; the rest show the room
    # behind: its ceiling and downlights along the top, a lit back wall at counter height. No noise: random speckle
    # and pale panes (t9) read as grey camouflage blotches; rooms painted near black (t10) read as black boxes.
    # A room in each pane of `rooms`, `lit` lifting it: (t64b) the L2 storey rendered median (71, 78, 85), top tenth
    # (132, 142, 141), fine contrast 19.1 (step1 pct.py, x 1150-2650 y 1030-1110) where photo 01 has (96, 103, 113),
    # (229, 238, 247) and 8.2: lit rooms between soft reflections, not a crowd of crisp heads. `crowd` scales the heads'
    # contrast, `pitch` the mirrored rows' spacing (m).
    a, p = img(tw, th); h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w] / p; up = 1 - yy / th  # up: 0 at the pane's foot, 1 at its top (row 0 is the top)
    slant = R.choice([-1, 1]) * R.uniform(0.25, 0.45); fline = R.uniform(0.35, 0.65)
    t = np.zeros((h, w))
    tint = np.ones((h, w, 3))
    for i, x0 in enumerate(np.arange(0, tw, 1.5)):
        c = (xx >= x0) & (xx < x0 + 1.5); u = xx - x0
        if i in rooms:  # the room behind: the ceiling 0.35 m with a downlight every 0.75 m, the back wall lit
            t[c] = 0.24 + lit + 0.08 * up[c]  # from 0.6 to 1.1 m
            t[c & (up > 1 - 0.35 / th)] = 0.45 + lit; t[c & (yy > th - 1.1) & (yy < th - 0.6)] = 0.42 + lit
            # (t64b) a door's dark frame in the lit room (photo 01's L3 lounge: dark-framed glass doors, x 700-950
            # y 760-860), 0.9 m wide from the floor to 2.1 m
            if lit or frame != 0.12:  # (t64c) 3 cm wide, mid grey (t64b's 6 cm near-black read as a corridor's outlines)
                fr = (np.abs(u - 0.3) < 0.015) | (np.abs(u - 1.2) < 0.015) | ((np.abs(yy - (th - 2.1)) < 0.015) & (u > 0.3) & (u < 1.2))
                t[c & fr & (yy > th - 2.115)] = frame
            for lx in (0.375, 1.125):
                d = np.hypot(u - lx, (yy - 0.2) * 1.6); t[c & (d < 0.05)] = 1.0
        else:  # the stand mirrored: its rows small and many (0.1-0.15 m apart in the glass) at the pane's own slant
            # (photo 01: about 0.5 either way, pane to pane), a dark gap under each, and the dark line of a tier front
            # across it. On the rows the crowd: a head and shoulders every 0.075 m or so, each its own shade (dark hair
            # and coats, pale shirts and faces, a club's yellow, a red scarf), round, at random along each row. Seats
            # drawn as even blocks a half seat apart row to row (t15) read as a brick wall.
            # (t64c) one slant and one tier line running on across the panes, as one stand mirrored in one wall (photo
            # 01 at 1:1, step1/pgl2_64b.png); each pane its own slant made chevrons pane to pane, read as bookshelves
            s = slant + R.uniform(-0.04, 0.04); pt = R.uniform(*pitch); ph = 0.0
            yf = fline * th; lift = R.uniform(-0.03, 0.03)  # each pane a little lighter or darker
            yr = yy + s * xx + ph; v = (yr % pt) / pt; ri = (yr // pt).astype(int) + 60
            sh = R.uniform(0, 0.075, 400); su = u + sh[ri % 400]; ci = (su // 0.075).astype(int) + 60; key = (ri % 400, ci % 60)
            cx, cv = R.uniform(0.03, 0.045, (400, 60)), R.uniform(0.45, 0.65, (400, 60))
            rx, rv = R.uniform(0.024, 0.036, (400, 60)), R.uniform(0.3, 0.45, (400, 60))
            pal = np.array([-0.26, -0.13, 0.02, 0.13, 0.2, 0.06, 0.04]); k = R.choice(7, (400, 60), p=[.35, .22, .17, .14, .06, .04, .02])
            k[R.random((400, 60)) > 0.85] = -1  # an empty seat
            head = (((su % 0.075) - cx[key]) / rx[key]) ** 2 + ((v - cv[key]) / rv[key]) ** 2 < 1
            who = np.where(head, k[key], -1)
            t[c] = (0.33 + 0.5 * lit + 0.38 * up + lift + crowd * np.where(v < 0.3, -0.08, 0.02)
                    + crowd * np.where(who >= 0, pal[np.maximum(who, 0)], 0) - 0.08 * (abs(yr - s * x0 - yf) < 0.05))[c]
            tint[c & (who == 5)] = (1.15, 1.05, 0.75); tint[c & (who == 6)] = (1.2, 0.88, 0.82)  # yellow, red
    t = np.clip(t, 0, 1)[:, :, None]  # 0 the darkest tenth, 0.5 the median, 1 the top tenth
    # Solved through the film (step1 glassfit2.py) from two renders, this ramp's (32, 26, 12) / (80, 67, 53) /
    # (142, 137, 167) and one with the glass painted black (it rendered near black, 6, 18, 28: no light floor), for the
    # photo's darkest tenth (35, 37, 38), median (69, 75, 76) and top tenth (155, 162, 170)
    dk, md, br = np.array((15, 8, 0)), np.array((67, 53, 31)), np.array((195, 167, 167))
    a[:, :, :3] = np.where(t < 0.5, dk + (md - dk) * t * 2, md + (br - md) * (t - 0.5) * 2); a[:, :, 3] = 255
    a[:, :, :3] *= tint
    # (t64c) thin neutral pale mullions (photo 01: hairline pale grey; the 6 cm warm ones read as beige bars)
    for x in np.arange(0, tw, 1.5): bar(a, p, x, 0.035, (140, 136, 140))
    rows(a, p, max(0.0, th - 2.13), max(0.05, th - 2.1), (140, 136, 140)); rows(a, p, 0.0, 0.05, (140, 136, 140))
    save(n, a, (tw, th))
# (t64c) photo 01's true medians (t64b's were read off the unscaled 6016 photo, a wrong spot): the L2 storey (72, 77, 81),
# top tenth 126, fine contrast 14.4 (x 1150-2650 y 1025-1100), where t64 (no rooms lit, crowd 1) rendered (72, 79, 85)
# and 19.1, t64b (102, 108, 117) and 14.0. So unlit, the crowd between the two, and only one room in eight: the photo's
# storey is mirror nearly pane to pane. The L3 lounge (56, 61, 64), top tenth 99 (x 700-1100 y 760-830): dark glass
# doors, a little of the room behind, frames mid grey.
glass('mcc_glaze', 12.0, 2.0, rooms=(3,), crowd=0.7, pitch=(0.13, 0.2))
glass('mcc_glaze_b', 12.0, 2.0, rooms=(5,), crowd=0.7, pitch=(0.13, 0.2))  # the bay right of the centre pier (build.py MCC glaze_b)
glass('mcc_lounge', 12.0, 2.8, rooms=(1, 4), crowd=0.7, pitch=(0.13, 0.2), frame=0.3)  # the lounge's glass behind L3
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
Image.fromarray(np.clip(a[:, :, :3], 0, 255).astype(np.uint8), 'RGB').save(OUT + 'mcc_conc.png'); TILE['mcc_conc'] = (CW, CTOP - 6.0)
# the concourse's ceiling, rising from L2's slab to the back wall (photo 01: (38, 36, 39) on the left, (63, 60, 58) on
# the right, a downlight here and there); flat UVs (world x y), so one downlight per 4 m square. Its own material: it
# faces down (mcc_dark's fit). Painted down from (60, 56, 50), which rendered (69, 62, 57) and (73, 62, 59) at t12.
a, p = img(4.0, 4.0, ppm=32); rows(a, p, 0, 4.0, (45, 46, 44))
yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]] / p; a[np.hypot(xx - 2.0, yy - 2.0) < 0.12, :3] = (255, 240, 210)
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
for n, v in (('mcc_conc', 0.3), ('mcc_ceil', 0.3),('mcc_glaze', 0.35), ('mcc_glaze_b', 0.35), ('mcc_lounge', 0.35)):  # occlusion maps (mb.py OCC)
    Image.fromarray(np.full((4, 4, 3), int(round(v * 255)), np.uint8), 'RGB').save(OUT + 'occ_' + n + '.png')  # RGB: the glb's webp takes no 1-channel image
json.dump(TILE, open(OUT + 'tiles.json', 'w'))
print('tier fronts painted')
