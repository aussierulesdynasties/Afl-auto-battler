"""The Michael Long Centre at the northern end (September 2025 photos 09, 10, 18; plan off the satellite picture): two storeys of glass under one deep dark eave, the cream west end,
the slatted west wing, the brown-framed low wing, the white hall east of it, the terrace with its white walls and stairs. The sheds behind are roofs off the satellite picture."""
from parts import *
from stand import rail
F0 = 1.5
def shed(k, poly, y0, h, wall, roof, fall=None):
    """A plain building: upright walls round the plan, a flat roof with a little eave. fall: roof height as a function of x, z."""
    P_ = Polygon(poly); P_ = P_ if P_.exterior.is_ccw else Polygon(P_.exterior.coords[::-1]); C = np.array(P_.exterior.coords)[:-1]; f = fall or (lambda x, z: np.full(np.shape(x), h))
    for a, b in zip(C, np.roll(C, -1, 0)): k.wall(wall, a, b, y0, float(f(a[0], a[1])), "stand", y1b=float(f(b[0], b[1])))
    R = P_.buffer(.35, join_style="mitre"); D = np.array(R.exterior.coords)[:-1]; k.floor(roof, R, lambda x, z: f(x, z) + .14, "roof")
    for a, b in zip(D, np.roll(D, -1, 0)): k.wall("mr_flash", a, b, float(f(a[0], a[1])) - .12, float(f(a[0], a[1])) + .15, "roof", float(f(b[0], b[1])) - .12, float(f(b[0], b[1])) + .15)
def glaze(k, x0, x1, y0, y1, z, nx, ny=2, m="mr_lcpane", fr="mr_grey"):
    """A run of windows facing the oval: panes, frame and bars."""
    k.put(m, quad((x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)), node="glass"); g = []; o = np.array([0, 0, .04])
    for y in [y0, y1, *(y0 + (y1 - y0) * np.array({1: [], 2: [.32], 3: [.28, .8]}[ny]))]: g.append(beam(np.array([x0, y, z]) + o, np.array([x1, y, z]) + o, .07, .08))
    for x in np.linspace(x0, x1, nx + 1): g.append(beam(np.array([x, y0, z]) + o, np.array([x, y1, z]) + o, .07, .08))
    k.add(fr, np.concatenate(g), node="frames")
def build(k, S):
    k.node = "stand"; T = lambda x, z: 11.12 + (np.asarray(z) + 97.4) * .07      # the main roof falls to the north
    # ---- the main block
    k.wall("mr_cream2", (-40.3, -98.3), (-36.5, -98.3), F0, 8.9, "stand"); k.wall("mr_clad", (-40.3, -98.32), (-36.5, -98.32), 8.9, 10.3, "stand"); k.wall("mr_cream2", (-40.3, -117.6), (-40.3, -98.3), -.4, 9.4, "stand", y1b=10.3); k.wall("mr_cream2", (-36.5, -98.3), (-36.5, -100.5), F0, 10.3, "stand")
    k.wall("mr_cream2", (-1.7, -117.6), (-40.6, -117.6), -.4, 9.5, "stand"); k.wall("mr_grey", (-1.7, -99.8), (-1.7, -117.6), 5.6, 10.3, "stand", y1b=9.5)
    z = -100.5; k.wall("mr_clad", (-36.5, z - .06), (-25.4, z - .06), F0, 10.5, "stand"); k.wall("mr_clad", (-25.4, z - .06), (-1.7, z - .06), F0, 5.45, "stand"); glaze(k, -36.4, -30.6, 5.72, 9.1, z, 5); glaze(k, -30.4, -25.5, 5.72, 9.1, z, 4)
    glaze(k, -36.4, -30.0, F0 + .02, 5.0, z, 5); glaze(k, -29.4, -22.6, F0 + .02, 5.0, z, 9, 1, fr="mr_white"); glaze(k, -22.0, -16.6, F0 + .02, 5.0, z, 5); glaze(k, -16.2, -9.8, F0 + .02, 5.0, z, 5); glaze(k, -9.6, -6.7, F0 + .02, 4.9, z, 3, 2, fr="mr_white")
    k.add("mr_black", bx(-36.5, -1.6, 5.05, 5.62, -100.6, -100.32), node="stand")
    # the balcony in its recess, a grey box at its east end
    k.wall("mr_clad", (-25.4, -103.9), (-8.9, -103.9), 5.6, 10.4, "stand"); k.wall("mr_clad", (-25.4, -100.5), (-25.4, -103.9), 5.6, 10.4, "stand"); glaze(k, -25.2, -19.2, 5.65, 8.7, -103.85, 6, 1); glaze(k, -14.6, -9.4, 5.65, 8.7, -103.85, 4, 1)
    k.floor("mr_walk", rect(-26.0, -103.9, -8.3, -98.7), 5.62, "stand"); k.floor("mr_deckedge", rect(-26.0, -100.4, -8.3, -98.7), 5.3, "stand")
    for a, b in (((-26.0, -98.7), (-8.3, -98.7)), ((-26.0, -100.5), (-26.0, -98.7)), ((-8.3, -98.7), (-8.3, -99.7))): k.wall("mr_deckedge", a, b, 5.3, 5.66, "stand"); k.put("mr_glassclear", quad((a[0], 5.7, a[1]), (b[0], 5.7, b[1]), (b[0], 6.68, b[1]), (a[0], 6.68, a[1])), node="glass"); rail(k, [(a[0], 5.62, a[1]), (b[0], 5.62, b[1])], 1.08, None, 1.6, "mr_grey", ())
    k.wall("mr_sheetgrey", (-8.9, -103.9), (-8.9, -99.75), 5.45, 10.4, "stand"); k.wall("mr_sheetgrey", (-8.9, -99.75), (-1.7, -99.75), 5.45, 10.4, "stand"); k.floor("mr_deckedge", rect(-8.9, -103.9, -1.7, -99.75), 5.45, "stand"); glaze(k, -8.5, -2.0, 6.5, 8.9, -99.68, 7, 1, fr="mr_black")
    # the roof: one sheet, a deep black fascia, a pale lining under the eave; the raked dark end wall
    A, B, C, D = -41.3, -.5, -97.3, -118.2; k.put("mr_roofw", quad((A, float(T(0, C)), C), (B, float(T(0, C)), C), (B, float(T(0, D)), D), (A, float(T(0, D)), D)), node="roof"); k.put("mr_terr", quad((A, 10.32, C), (B, 10.32, C), (B, 10.25, -104), (A, 10.25, -104)), node="roof")
    for a, b in (((A, C), (B, C)), ((B, C), (B, D)), ((B, D), (A, D)), ((A, D), (A, C))): k.wall("mr_black", a, b, float(T(0, a[1])) - .86, float(T(0, a[1])), "roof", float(T(0, b[1])) - .86, float(T(0, b[1])))
    for x in (-1.5, -.75): k.put("mr_clad", quad((x - 1.5, F0, -97.9), (x - 1.5, F0, -100.6), (x, 10.4, -100.6), (x, 10.4, -97.5)), node="stand")
    k.put("mr_clad", quad((-3.0, F0, -97.9), (-2.25, F0, -97.9), (-.75, 10.4, -97.5), (-1.5, 10.4, -97.5)), node="stand")
    for x0, n in ((-39.4, 22), (-15.4, 11)):      # the sun panels
        for za, zb in ((-117.4, -114.4), (-113.0, -111.6), (-110.7, -109.3), (-107.1, -105.7), (-104.8, -103.4), (-102.4, -99.2)): k.put("mr_solar", quad((x0, float(T(0, za)) + .12, za), (x0 + n, float(T(0, za)) + .12, za), (x0 + n, float(T(0, zb)) + .12, zb), (x0, float(T(0, zb)) + .12, zb)), node="roof")
    # ---- the brown-framed glass: under the end of the main block, then the low wing
    for x0, x1, zf, n in ((-6.4, -2.7, -98.7, 3), (-.6, 16.2, -98.9, 12)):
        k.add("mr_brownframe", np.concatenate([bx(x0, x1, 5.05, 5.85, zf - .5, zf), bx(x0, x0 + .5, F0, 5.05, zf - 1.7, zf), bx(x1 - .5, x1, F0, 5.05, zf - 1.7, zf)]), node="stand"); glaze(k, x0 + .5, x1 - .5, F0 + .02, 5.05, zf - .55, n, 2, fr="mr_grey"); k.floor("mr_deckedge", rect(x0, zf - 1.8, x1, zf - .1), 5.86, "stand")
    shed(k, [(-1.6, -117.6), (16.4, -117.6), (16.4, -99.5), (-1.6, -99.5)], -.4, 5.75, "mr_cream2", "mr_roofw")
    shed(k, [(16.7, -118.2), (33.7, -118.2), (33.7, -94.6), (16.7, -94.6)], -.4, 6.7, "mr_cream2", "mr_roofw", lambda x, z: 6.95 + (np.asarray(z) + 94.6) * .035); k.wall("mr_sheetgrey", (18.6, -94.55), (33.75, -94.55), -.4, 6.8, "stand")
    k.put("mr_white", quad((16.65, 1.2, -97.6), (16.65, 1.2, -96.6), (16.65, 3.3, -96.6), (16.65, 3.3, -97.6)), node="stand")
    # ---- the slatted west wing: boards over glass under a dark roof edge
    W = [(-41.3, -100.3), (-52.4, -100.3), (-46.2, -118.0), (-41.3, -131.0)]; zt = -99.9
    k.wall("mr_timber", (-51.4, zt - .5), (-43.7, zt - .5), 5.3, 8.05, "stand"); k.wall("mr_clad", (-43.7, zt - .5), (-40.6, zt - .5), 5.3, 8.05, "stand"); glaze(k, -43.6, -40.7, 5.5, 7.9, zt - .42, 4, 1); k.wall("mr_clad", (-51.4, zt - .9), (-40.3, zt - .9), F0 - .3, 5.35, "stand"); glaze(k, -51.2, -47.2, F0 + .02, 4.9, zt - .8, 6, 1, fr="mr_white"); glaze(k, -46.6, -40.9, F0 + .02, 4.9, zt - .8, 6, 1, fr="mr_white"); k.floor("mr_deckedge", rect(-51.4, zt - .95, -40.3, zt - .5), 5.3, "stand")
    P_ = Polygon([(-41.2, -99.2), (-52.4, -99.2), (-46.4, -118.0), (-41.8, -131.4), (-41.2, -131.4)]); k.floor("mr_roofw", P_, 8.55, "roof"); k.floor("mr_terr", P_, 8.1, "roof"); q = np.array(P_.exterior.coords)
    for a, b in zip(q[:-1], q[1:]): k.wall("mr_black", a, b, 8.08, 8.58, "roof")
    for a, b in (((-51.4, -100.4), (-45.8, -118.0)), ((-45.8, -118.0), (-41.4, -131.0))): k.wall("mr_cream2", a, b, -.5, 8.1, "stand")
    # ---- behind: roofs off the satellite picture
    shed(k, [(-46.0, -141.4), (-22.0, -141.4), (-22.0, -132.2), (-46.0, -132.2)], -.5, 6.6, "mr_cream2", "mr_roofw"); shed(k, [(-41.0, -132.1), (-35.4, -132.1), (-35.4, -117.7), (-41.0, -117.7)], -.5, 7.4, "mr_cream2", "mr_roofw"); shed(k, [(-34.6, -131.8), (-13.6, -131.8), (-13.6, -125.0), (-34.6, -125.0)], -.5, 7.8, "mr_cream2", "mr_roofw"); shed(k, [(-27.6, -124.9), (-11.4, -124.9), (-11.4, -117.7), (-27.6, -117.7)], -.5, 7.2, "mr_cream2", "mr_roofw")
    shed(k, [(-10.2, -138.2), (17.3, -138.2), (17.3, -127.6), (-10.2, -127.6)], -.5, 4.6, "mr_sheetgrey", "mr_roofg"); shed(k, [(35.6, -114.8), (45.4, -114.8), (45.4, -109.0), (35.6, -109.0)], -.5, 3.4, "mr_sheetgrey", "mr_roofg"); shed(k, [(35.6, -107.6), (45.4, -107.6), (45.4, -95.8), (35.6, -95.8)], -.5, 3.6, "mr_sheetgrey", "mr_roofg")
    for c, a, l, w in (((38.8, -125.8), 20, 10.5, 7.6), ((49.5, -119.5), 33, 14, 7.2), ((58.0, -111.0), 38, 13, 7.2)): a = np.radians(a); d = np.array([np.cos(a), np.sin(a)]); n = np.array([-d[1], d[0]]); c = np.array(c); shed(k, [c + d * s * l / 2 + n * t * w / 2 for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))], -.4, 3.6, "mr_sheetgrey", "mr_roofg")
    terrace(k)
def terrace(k):
    """The terrace before the glass: its curved white wall and rail, two stairs down to the fence path between raked white cheeks, and the pink square with its three wide white steps."""
    f = lambda a, b, n: [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n)]; cv = LineString([(-34.35, -87.0), (-29.5, -88.9), (-24.0, -90.7), (-18.0, -92.3), (-11.6, -93.6)]); ce = LineString([(-8.4, -93.9), (0.0, -94.2), (6.0, -93.8), (12.0, -92.8), (17.0, -91.4)])
    T = Polygon([(-40.0, -90.4), (-36.95, -85.55), *cv.coords, *ce.coords, (17.0, -94.5), (16.7, -99.6), (-40.6, -100.6)]); k.floor("mr_terr2", T, F0, "stand"); k.floor("mr_terr2", Polygon([(-51.6, -100.9), (-40.1, -100.9), (-40.0, -90.4), (-37.8, -83.5), (-45.2, -78.85), (-51.6, -83.6), (-53.1, -88.2), (-52.3, -94.6)]), F0, "stand")
    for L, z in ((cv, 0), (ce, 0)):
        q = [L.interpolate(s, True).coords[0] for s in np.linspace(0, 1, 9)]
        for a, b in zip(q[:-1], q[1:]): k.block("mr_white", a, b, .22, -.5, F0 + .06, "stand")
        rail(k, [(x, F0 + .05, y) for x, y in q], 1.0, .14, 1.9, "mr_grey")
    k.block("mr_white", (17.0, -91.4), (17.0, -94.5), .22, -.5, F0 + .06, "stand"); rail(k, [(17.0, F0 + .05, -91.4), (17.0, F0 + .05, -94.5)], 1.0, .14, 1.6, "mr_grey")
    def stair(a, b, w, y0=0.0):      # a: the middle of its top edge, b: of its foot
        a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.hypot(*(b - a)); s = np.array([-d[1], d[0]]) * w / 2; n = 9; g = .29; h = (F0 - y0) / n; V = lambda p, y: np.array([p[0], y, p[1]])
        for i in range(n):
            p, q = a + d * g * i, a + d * g * (i + 1); y = F0 - h * i; k.put("mr_terr2", quad(V(p - s, y), V(p + s, y), V(q + s, y), V(q - s, y)), node="stand"); k.put("mr_white", quad(V(q - s, y - h), V(q + s, y - h), V(q + s, y), V(q - s, y)), node="stand"); k.put("mr_nose", quad(V(q - s - d * .05, y + .004), V(q + s - d * .05, y + .004), V(q + s, y + .004), V(q - s, y + .004)), node="lines")
        for e in (-1, 1):      # the raked cheek walls, thick, their tops falling with the stair, a handrail inside each
            o = s * (1 + .22 / w) * e; c0, c1, c2, c3 = a + o - d * 1.1, a + o - d * .1, a + o + d * g * (n - .3), a + o + d * (g * n + .5)
            for p, q, u, v in ((c0, c1, F0 + .92, F0 + .92), (c1, c2, F0 + .92, y0 + .85), (c2, c3, y0 + .85, y0 + .85)): k.block("mr_white", p, q, .22, y0 - .5, u, "stand", y1b=v)
            i_ = s * (1 - .14 / w) * e; rail(k, [V(a + i_, F0), V(a + i_ + d * g * n, y0 + .02), V(a + i_ + d * (g * n + .28), y0 + .02)], .92, None, 1.3, "mr_grey", ())
    stair((-35.65, -86.3), (-33.9, -82.85), 2.75); stair((-10.0, -93.75), (-10.05, -88), 3.0)
    # four broad steps off the square, white faces, half steps cut in beside the stair's wall
    a0, b0 = np.array([-45.2, -78.85]), np.array([-37.75, -83.55]); d = np.array([.533, .846]); h = F0 / 4
    for i in range(4):
        y = F0 - h * i; a, b = a0 + d * .66 * i, b0 + d * .66 * i; c = b0 + (a0 - b0) / np.hypot(*(a0 - b0)) * 2.0 + d * .66 * i; V = lambda p, y: (p[0], y, p[1])
        if i: k.put("mr_terr2", quad(V(a - d * .66, y), V(b - d * .66, y), V(b, y), V(a, y)), node="stand")
        k.wall("mr_white", a, b, y - h, y, "stand"); k.put("mr_terr2", quad(V(c, y - h / 2), V(b, y - h / 2), V(b + d * .33, y - h / 2), V(c + d * .33, y - h / 2)), node="stand"); k.wall("mr_white", c + d * .33, b + d * .33, y - h, y - h / 2, "stand"); k.wall("mr_white", c, c + d * .33, y - h, y - h / 2, "stand")
        for q, e, yy in ((b, c, y), (b + d * .33, c + d * .33, y - h / 2)): k.put("mr_nose", quad(V(q - d * .05, yy + .004), V(e - d * .05, yy + .004), V(e, yy + .004), V(q, yy + .004)), node="lines")
    k.block("mr_panel", (-51.7, -83.8), (-44.5, -76.4), .16, -.6, 2.0, "stand"); k.block("mr_white", (-39.95, -90.5), (-37.2, -85.05), .22, -.5, F0 + .92, "stand"); rail(k, [(-51.5, F0, -83.7), (-53.0, F0, -88.2), (-52.2, F0, -94.6), (-51.7, F0, -99.6)], 1.0, .14, 1.8, "mr_grey")
    q = [(-51.6, -83.6), (-53.1, -88.2), (-52.3, -94.6), (-51.6, -100.9)]
    for a, b in zip(q[:-1], q[1:]): k.block("mr_white", a, b, .2, -.8, F0 + .02, "stand")
