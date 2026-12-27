# ------------------------------------------------------------------------------------------------ the west stand: its own building (photos 00, 67, 14, 16)
WA0 = 128.8
aS = lambda d: np.interp(d, [7.29, 10.52, 13.75, 16.97, 20.19, 23.41, 26.63, 29.85], [199.10, 198.87, 198.65, 198.45, 198.27, 198.09, 197.92, 197.76])       # the building's south end: one plane, square to the frames (photos 00, 16, 67 agree within .3 m)
aR = lambda d: aS(d) - .43       # behind the balconies' ends the wall stands .8 m further in
AS = lambda a, d, e=0.: A(a, float(aS(d)) - e, 1.3)
WH = [130.1, 137.0, 144.0, 152.0, 160.2, 168.6, 176.5, 183.7, 190.6, 197.3]           # the frame lines, under the roof's hubs
CLUB_A = [133.6, 140.4, 148.0, 156.0, 164.3, 172.6, 180.6, 187.4, 194.3]
BOX_A = [136.0, 143.4, 150.6, 165.8, 171.5, 177.6, 184.7, 191.9]
def stair_aisle(a, ds, ys, w=.55):      # half steps up an aisle: ds the rows' front edges, ys their treads
    w = step(a, ds[0], w); q = lambda da, d, y: P(a + da, d, y)
    for k in range(1, len(ds)):
        f, y, r = ds[k], ys[k], ys[k] - ys[k - 1]
        pc('tread', quad(q(-w, f - .38, y - r / 2), q(w, f - .38, y - r / 2), q(w, f, y - r / 2), q(-w, f, y - r / 2)), quad(q(-w, f - .38, y - r), q(w, f - .38, y - r), q(w, f - .38, y - r / 2), q(-w, f - .38, y - r / 2)))
        for e, yy in ((f, y), (f - .38, y - r / 2)): pc('nosing', quad(q(-w, e - .004, yy + .006), q(w, e - .004, yy + .006), q(w, e + .036, yy + .006), q(-w, e + .036, yy + .006)))
def endrail(a, dy, h=1.0):       # an open rail up the end of a stepped tier
    q = np.array(dy, float); fa = a if callable(a) else (lambda d: a + 0 * np.asarray(d, float))
    for k in ((1., .66, .33) if h > .6 else (1.,)): pc('steel', pipe(P(fa(q[:, 0]), q[:, 0], q[:, 1] + h * k), .024, 4))
    for (d0, y0), (d1, y1) in zip(q, q[1:]):
        n = max(1, int((d1 - d0) / 1.5)); pc('steel', *[beam(P(fa(lerp(d0, d1, t)), lerp(d0, d1, t), lerp(y0, y1, t)), P(fa(lerp(d0, d1, t)), lerp(d0, d1, t), lerp(y0, y1, t) + h), .045) for t in np.linspace(0, 1, n + 1)])
def terrace(a0, a1, front, ds, ys, back, colf, ais, yfront=None, cuts=()):     # stepped rows: front wall line, row fronts ds, treads ys, floor on to back
    prof = [(front, ys[0])]; cols = []
    for k in range(1, len(ds)): prof += [(ds[k], ys[k - 1]), (ds[k], ys[k])]; cols += ['tread', 'riser']
    prof += [(back, ys[-1])]; cols += ['tread']
    if callable(a0): slant(a0, lambda d: 131. + 0 * np.asarray(d), prof, cols, 3); a0 = 131.
    if callable(a1): slant(lambda d: 197. + 0 * np.asarray(d), a1, prof, cols, 3); a1 = 197.
    sw(None, A(a0, a1, 1.3), prof, cols)
    for a in ais:
        if a0 < a < a1: stair_aisle(a, ds, ys)
def band(a0, a1, d, y0, y1, cols, th=.16, floor=None):      # a balcony front with its LED face
    az = A(a0, a1, 1.3); g = sweep(az, [(d, y0 + .12), (d, y1 - .10)]); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P(az, d, 0), axis=0), axis=1))]; U = np.stack([np.stack([u, 0 * u + 1], 1), np.stack([u, 0 * u], 1)], 1); a_, b_, c_, d_ = U[:-1, :-1], U[1:, :-1], U[1:, 1:], U[:-1, 1:]
    put('pf_ledw', g.reshape(-1, 3, 3), np.stack([np.stack([a_, b_, c_], 2), np.stack([a_, c_, d_], 2)], 2).reshape(-1, 3, 2))      # ribbed grey by day (photo 14), a blue ribbon at night (photo 17)
    az = A(a0, a1, 1.3); sw(None, az, [(d, y0 + .12), (d, y0), (d + th, y0)], ['white', 'white']); sw(None, az, [(d, y1 - .10), (d, y1), (d + th, y1), (d + th, floor if floor else y0)], ['white'] * 3)
def glazed(az, d, y0, y1, d2=None, every=2.4, frame='steeld'):     # a glass wall with its frame
    d2 = d if d2 is None else d2; put('pf_glass', sweep(az, [(d, y0), (d2, y1)]).reshape(-1, 3, 3)); n = max(1, int(math.radians(az[-1] - az[0]) * 100 / every)); e = np.linspace(az[0], az[-1], n + 1)
    pc(frame, *[beam(P(a, d - .04, y0), P(a, d2 - .04, y1), .07, .1) for a in e]); pc(frame, *[pipe(P(az, dd - .04, y), .045, 4) for dd, y in ((d, y0 + .04), (d2, y1 - .04))])

def slant(a0, a1, prof, cols, n=2):       # a strip whose two ends are az as functions of depth
    t = np.linspace(0, 1, n); g = grid(np.stack([P(a0(d) + (a1(d) - a0(d)) * t, d, y) for d, y in prof], 1))
    for j, c in enumerate(cols):
        if c: pc(c, g[:, j].reshape(-1, 3, 3))
def slantwall(col, a, dy, th=.12):
    f = np.array(dy, float); x = a(f[:, 0]); poly(col, P(x, f[:, 0], f[:, 1])); poly(col, P(x + th, f[:, 0], f[:, 1])[::-1])
aE = lambda d: np.interp(d, [8, 15.8, 28], [127.4, 128.67, 130.5])       # the building's north end: one plane, slanting back (photo 67, aerial)
def swE(prof, cols, a1=None):       # a strip along the building that starts on the slanting end
    slant(aE, lambda d: 131. + 0 * np.asarray(d), prof, cols, 3); sw(None, A(131., 197. if a1 is None else a1, 1.3), prof, cols); slant(lambda d: 197. + 0 * np.asarray(d), aS, prof, cols, 3) if a1 is None else None
def fwall(col, fn, dy, th=.2):       # endwall on a slanting line
    dy = np.array(dy, float); T = [dy[list(t)] for t in ears(dy)]; h = th / 2 / 105 * 57.3; q = np.vstack([dy, dy[:1]])
    for s in (-h, h): pc(col, np.stack([P(fn(t[:, 0]) + s, t[:, 0], t[:, 1]) for t in T]))
    pc(col, grid(np.stack([P(fn(q[:, 0]) - h, q[:, 0], q[:, 1]), P(fn(q[:, 0]) + h, q[:, 0], q[:, 1])], 1)).reshape(-1, 3, 3))
def west():
    yb = 2.18; WP = lambda a: [*WH[1:-1], a]      # the last frame's white posts, as photos 00 and 16 have them
    # under the club tier: walkway, dark recess, wall with the race doors
    swE([(8.16, 4.15), (9.4, 4.15), (13.0, 5.7)], ['conc', 'concd'])
    sw('grey', AS(128.2, 13.), [(13.0, .03), (13.0, 5.7)]); glazed(A(131, 170, 1.3), 12.96, 2.6, 4.4)
    sw(None, A(float(aS(13.)) + .02, 203.4, 1.3), [(13.0, .03), (13.0, 4.4), (13.3, 4.4), (13.3, .03)], ['grey'] * 3)
    for a in WP(198.6): pc('white', beam(P(a, 9.7, yb), P(a, 9.7, 4.2), .34))
    # the club tier: 9 rows
    ds = [8.15 + .85 * k for k in range(9)]; ys = [4.5 + .3125 * k for k in range(9)]; terrace(aE, aS, 8.16, ds, ys, 20.2, None, CLUB_A)
    band(127.4, float(aS(8.)), 8.0, 4.15, 5.36, [(120, 146, 'fpal'), (146, 200, 'sky')], floor=4.5); rail(AS(127.5, 8.), 8.08, 5.36, .4, mid=0, every=2.0)
    for k in range(9):
        cf = allred if k < 7 else (lambda s: np.where(RNG.rand(len(s)) < .42, 'pf_grey', 'pf_red')); seat_row(float(aE(ds[k] + .45)) + .4, float(aS(ds[k] + .45)) - .35, ds[k] + .45, ys[k], [(a, .62) for a in CLUB_A], cf)
    rail(AS(128.8, 15.8), 15.8, 7.0, .95, gaps=[(a, .6) for a in CLUB_A], mid=1)
    glazed(AS(129.5, 20.2, .43), 20.2, 7.0, 10.2); swE([(15.96, 10.2), (20.2, 10.2)], ['conc'])
    for a in WP(198.05): pc('white', beam(P(a, 16.02, 7.0), P(a, 16.02, 10.2), .38))
    # the box tier: 4 rows, glazed rooms behind
    ds = [16.15 + .8 * k for k in range(4)]; ys = [10.6 + .4 * k for k in range(4)]; terrace(aE, aS, 15.96, ds, ys, 20.9, None, BOX_A)
    band(128.67, float(aS(15.8)), 15.8, 10.2, 11.38, [(120, 146, 'fpal'), (146, 200, 'sky')], floor=10.6); rail(AS(128.8, 15.9), 15.88, 11.38, .3, mid=0, every=2.0)
    for k in range(4): seat_row(float(aE(ds[k] + .45)) + .4, float(aS(ds[k] + .45)) - .5, ds[k] + .45, ys[k], [(a, .62) for a in BOX_A], lambda s: np.where(RNG.rand(len(s)) < .16, 'pf_red', 'pf_grey'))
    glazed(AS(129.6, 20.9, .43), 20.9, 11.8, 14.35, every=3.2)
    # the open terrace over the south third: band 3, 5 grey rows, standing deck and the low red room at its back
    t0 = 177.05; taz = AS(t0, 16.1); ds = [16.55 + .75 * k for k in range(5)]; ys = [14.35 + .2625 * k for k in range(5)]
    sw('conc', A(t0, 197., 1.3), [(16.16, 14.1), (20.9, 14.1)]); slant(lambda d: 197. + 0 * np.asarray(d), aS, [(16.16, 14.1), (20.9, 14.1)], ['conc'], 3); terrace(t0, aS, 16.16, ds, ys, 27.6, None, [180.6, 187.4, 194.3])
    sw(None, np.array([176.3, t0]), [(19.75, 14.1), (19.75, 15.4), (27.6, 15.4)], ['conc', 'conc']); endwall('conc', t0, [(16.0, 14.1), (16.0, 14.98), (17.4, 15.0), (19.8, 15.7), (19.8, 14.1)], .16)
    band(t0, float(aS(16.)), 16.0, 14.1, 14.98, [(120, 200, 'sky')], floor=14.35); rail(taz, 16.08, 14.98, .35, mid=0, every=2.0)
    for k in range(5): seat_row(178.9, float(aS(ds[k] + .42)) - .5, ds[k] + .42, ys[k], [(a, .62) for a in (180.6, 187.4, 194.3)], lambda s: np.full(len(s), 'pf_grey'))
    rail(AS(t0 + 2.4, 20.7), 20.75, 15.4, 1.05, gaps=[(a, .7) for a in (180.6, 187.4, 194.3)]); rail(AS(178.7, 27.4, .45), 27.4, 15.4, 1.1)
    hq = np.array([(-99.4, 9.65), (-98.4, 18.8), (-101.8, 19.17), (-102.8, 10.02)]); hv = lambda i, y, o=0.: np.array([hq[i][0] + (o if i < 2 else 0.), y, hq[i][1]])      # north front, south front, south back, north back (x, z)
    pc('ink', quad(hv(1, 15.2), hv(0, 15.2), hv(0, 18.65), hv(1, 18.65))); pc('red', quad(hv(1, 18.65, .4), hv(0, 18.65, .4), hv(0, 20.1, .4), hv(1, 20.1, .4))); pc('redd', quad(hv(1, 18.65), hv(0, 18.65), hv(0, 18.65, .4), hv(1, 18.65, .4)))
    for i, j in ((2, 1), (0, 3)): pc('redd', quad(hv(i, 15.2), hv(j, 15.2), hv(j, 20.1), hv(i, 20.1)))
    pc('redd', quad(hv(3, 15.2), hv(2, 15.2), hv(2, 20.1), hv(3, 20.1)), *[np.array([hv(i, 18.65), hv(i, 18.65, .4), hv(i, 20.1, .4)])[::k] for i, k in ((0, -1), (1, 1))], *[np.array([hv(i, 18.65), hv(i, 20.1, .4), hv(i, 20.1)])[::k] for i, k in ((0, -1), (1, 1))])
    pc('dark', quad(hv(1, 20.1, .4), hv(0, 20.1, .4), hv(3, 20.1), hv(2, 20.1)))
    # the long red box on top: the face leans in going down, a glazed slot runs its whole length
    dl = lambda y: 18.0 + (20.05 - y) / 5.7 * 1.6; bN, b1, bl = (lambda d: 128.85 + (np.asarray(d) - 18.) * .145), 178.8, 176.3; bs = lambda d: 178.8 - (np.asarray(d) - 18.) * .30; b9 = lambda d: 131. + 0 * np.asarray(d); up_, lo_ = A(131., b1, 1.3), A(131., bl, 1.3)
    for f_ in (lambda q, c: slant(bN, b9, q, c, 2), lambda q, c: sw(None, up_, q, c)): f_([(dl(18.45) + .62, 18.45), (dl(18.45), 18.45), (18.0, 20.05)], ['redd', 'red'])
    slant(bN, bs, [(18.0, 20.05), (18.3, 20.05), (18.3, 19.8), (28.0, 19.8)], ['red', 'red', 'dark'], 40)
    for f_ in (lambda q, c: slant(bN, b9, q, c, 2), lambda q, c: sw(None, lo_, q, c)): f_([(20.9, 14.35), (dl(14.35), 14.35), (dl(16.3), 16.3), (dl(16.3) + .55, 16.3)], ['concd', 'red', 'redd'])
    sw('redd', A(bl, 176.6, .4), [(dl(16.3), 16.3), (dl(16.3) + .55, 16.3)]); endwall('redd', 176.6, [(dl(16.3) + .02, 15.4), (dl(16.3) + .02, 16.3), (dl(18.45) + .02, 18.45), (28.0, 18.45), (28.0, 15.4)], .16); slant(lambda d: 176.6 + 0 * np.asarray(d), bs, [(dl(18.45), 18.45), (27.9, 18.45)], ['redd'], 2)       # the slot stops short; the top band runs on as a hood (photo 00)
    glazed(A(129.32, 176.6, 1.3), dl(16.3) + .5, 16.3, 18.45, dl(18.45) + .5, every=3.6)
    fwall('red', bN, [(22.0, 14.35), (dl(14.35), 14.35), (18.0, 20.05), (28.0, 20.05), (28.0, 13.6), (24.0, 14.2), (24.0, 18.9), (22.0, 18.9)], .24); fwall('red', bN, [(22.0, 14.35), (22.0, 16.5), (24.0, 16.5), (24.0, 14.2)], .24)      # the end, with its door on to the stair's top landing (photo 67)
    sw('ink', np.array([132.2, 132.4]), [(21.4, 16.5), (24.6, 16.5)]); fwall('ink', lambda d: 131.6 + 0 * np.asarray(d), [(21.4, 16.4), (21.4, 19.2), (24.6, 19.2), (24.6, 16.4)], .1); slant(bN, lambda d: 131.6 + 0 * np.asarray(d), [(21.4, 19.2), (21.4, 16.5), (24.6, 16.5), (24.6, 19.2), (21.4, 19.2)], ['ink', 'concd', 'ink', 'ink'], 2)
    fwall('dark', bN, [(20.9, 13.6), (20.9, 14.35), (22.0, 14.35), (24.0, 14.2), (28.0, 13.6)], .2)
    slantwall('red', bs, [(dl(18.45), 18.45), (18.0, 20.05), (28.0, 20.05), (28.0, 18.45)], .2); endwall('red', bl, [(20.9, 14.35), (dl(14.35), 14.35), (dl(16.3), 16.3), (20.9, 16.3)], .16)
    sw(None, A(142.6, 165.0, 1.3), [(22.2, 19.8), (22.2, 20.95), (24.0, 20.95), (24.0, 19.8)], ['ink', 'dark', 'ink']); [endwall('ink', a, [(22.2, 19.8), (22.2, 20.95), (24.0, 20.95), (24.0, 19.8)], .06) for a in (142.6, 165.0)]       # the long low plant room on the roof, thin aerials on it (photo 00)
    pc('steeld', *[beam(P(a, 23.1, 20.95), P(a, 23.1, h), .05) for a, h in ((145.0, 22.6), (150.5, 22.2), (156.8, 22.9), (162.6, 22.3))])
    # the building's back
    glazed(A(132.6, 137.3, 1.2), 28.1, 11.6, 13.55, every=2.9); pc('wsky', quad(*[P(a, 28.14, y) for a, y in ((132.75, 11.75), (134.1, 11.75), (134.1, 13.45), (132.75, 13.45))])); sw(None, A(130.5, 141.5, 1.2), [(28.0, 11.4), (28.0, 13.6), (28.0, 16.7), (28.0, 17.5), (28.0, 20.05)], ['grey', 'red', 'black', 'red']); sw(None, A(141.5, 150.0, 1.2), [(28.0, 11.6), (28.0, 20.05)], ['dark']); sw(None, A(150.0, float(bs(28.)), 1.2), [(28.0, 14.8), (28.0, 17.4), (28.0, 20.05)], ['fgry', 'red'])
    sw('dark', AS(b1, 27.6, .43), [(27.6, 11.4), (27.6, 15.4)]); sw('grey', A(130.5, 131.2, .7), [(28.0, 3.0), (28.0, 11.6)])
    # both ends: the sloping blades under the balcony fronts, the solid walls and the stair towers
    fwall('taupe', aE, [(8.0, 4.1), (8.0, 5.4), (12.05, 7.71), (17.6, 7.9), (17.6, 10.3), (15.8, 10.2), (15.8, 11.54), (17.1, 12.5), (21.0, 12.6), (21.0, .03), (13.4, .03), (13.4, 5.8), (12.05, 5.75), (8.6, 4.1)], .3)
    endrail(aE, [(8.2, 5.5), (12.05, 7.71), (17.4, 7.9)], .42); endrail(aE, [(15.9, 11.6), (17.1, 12.5), (20.9, 12.6)], .42)
    for a in (129.1, WH[0]): pc('white', tube(P(a, 16.45, 7.0), P(a, 16.45, 10.2), .21, None, 10))
    northstair()
    fwall('taupe', aS, [(8.0, 4.15), (8.0, 5.45), (13.2, 8.3), (18.1, 8.3), (18.1, .03), (14.9, .03), (14.9, 6.25), (12.9, 6.25), (9.4, 4.15)], .3)
    fwall('taupe', aS, [(15.8, 10.2), (15.8, 11.48), (17.3, 12.95), (18.1, 12.95), (18.1, 8.3), (17.2, 8.3), (17.2, 10.2)], .3)
    fwall('taupe', aS, [(16.0, 14.1), (16.0, 15.1), (18.1, 16.75), (18.5, 16.75), (18.5, 14.1)], .3)
    southstair()

TY = 5.1       # the terrace's floor
def northstair():       # the stair tower on the north end: landings by the door, one wall, a flight out to a half landing on two round columns and back (photo 67, aerial)
    N0, NM = 127.35, 128.8; S = [TY, 7.0, 11.8, 16.5]
    def slab(y, l0, l1, a0, a1, t=.35, col='conc'):
        q = [P(a0(l0), l0, 0), P(a1, l0, 0), P(a1, l1, 0), P(a0(l1), l1, 0)]; prism(col, [(v[0], -v[2]) for v in q], y - t, y, col); pc('concd', quad(*[v + [0, y - t, 0] for v in q]))
    def flight_(a0, a1, d0, y0, d1, y1):
        n = max(2, int(math.ceil(abs(y1 - y0) / .175))); az = np.array([a0, a1]); pr = [(d0, y0)]
        for k in range(1, n + 1): pr += [(lerp(d0, d1, (k - 1) / n), lerp(y0, y1, k / n)), (lerp(d0, d1, k / n), lerp(y0, y1, k / n))]
        sw('conc', az, pr); sw('concd', az, [(d0, y0 - .34), (d1, y1 - .34)])
        for a in (a0, a1): poly('conc', P(a, np.array([d0, d1, d1, d0]), np.array([y0 - .34, y1 - .34, y1, y0]))); pc('steel', pipe(P(a, np.array([d0, d1]), np.array([y0, y1]) + 1.), .03, 5), pipe(P(a, np.array([d0, d1]), np.array([y0, y1]) + .5), .02, 4), *[beam(P(a, lerp(d0, d1, t), lerp(y0, y1, t)), P(a, lerp(d0, d1, t), lerp(y0, y1, t) + 1.), .045) for t in (0, .33, .67, 1)])
    fc = lambda d: float(aE(d)) + .1
    for y in S[1:]:
        slab(y, 21.5, 24.0, fc, N0); e = [P(fc(21.55), 21.55, y), P(N0 + .03, 21.55, y)]; put('pf_glass', quad(e[0], e[1], e[1] + [0, 1.05, 0], e[0] + [0, 1.05, 0])); pc('steel', beam(e[0] + [0, 1.08, 0], e[1] + [0, 1.08, 0], .06))
    fwall('taupe', lambda d: N0 + 0 * np.asarray(d), [(21.9, TY), (21.9, 16.2), (23.8, 16.2), (23.8, TY)], .28); pc('steel', beam(P(N0 + .05, 21.6, 17.55), P(N0 + .05, 24., 17.55), .05), *[beam(P(N0 + .05, d, 16.5), P(N0 + .05, d, 17.55), .05) for d in (21.6, 22.8, 24.)])
    for a, d, y in ((N0 + .1, 24.35, 18.5), (N0 + .1, 27.9, 15.3)): pc('white', tube(P(a, d, TY - .1), P(a, d, y), .24, None, 12))
    HL = [(16.5, 13.9, 11.8), (11.8, 9.4, 7.0)]
    for y0, ym, y1 in HL:
        flight_(N0 + .28, NM - .1, 24.0, y0, 27.6, ym); slab(ym, 27.6, 29.2, lambda d: 130.2, N0 + .2, .25); flight_(NM + .1, 129.95, 27.6, ym, 24.0, y1)
        q = [P(130.2, 27.65, ym), P(130.2, 29.15, ym), P(N0 + .2, 29.15, ym), P(N0 + .2, 27.65, ym)]
        for u, v in zip(q, q[1:]): put('pf_wire', quad(u, v, v + [0, 1.1, 0], u + [0, 1.1, 0]), np.array([[(0, 0), (4, 0), (4, 2.4)], [(0, 0), (4, 2.4), (0, 2.4)]])); pc('steel', beam(u + [0, 1.1, 0], v + [0, 1.1, 0], .05), beam(u, u + [0, 1.1, 0], .05), beam(v, v + [0, 1.1, 0], .05))
    flight_(N0 + .28, NM - .1, 24.0, 7.0, 26.8, TY)
    # behind the landings: the wall of the rooms, set back dark corridors at both floors
    fwall('grey', lambda d: aE(d) + .25, [(22.3, .03), (22.3, 14.0), (28.0, 13.6), (28.0, .03)], .2); fwall('ink', lambda d: 132.3 + 0 * np.asarray(d), [(20.3, TY), (20.3, 14.3), (22.3, 14.25), (27.9, 13.62), (27.9, TY)], .1); slant(aE, lambda d: 132.3 + 0 * np.asarray(d), [(20.9, 14.33), (24.0, 14.18), (27.95, 13.6)], ['dark', 'dark'], 2)
    for y in (7.0, 11.8): slant(aE, lambda d: 132.3 + 0 * np.asarray(d), [(20.2, y), (22.3, y)], ['concd'], 2)
    # the deck behind the fins ends in a wall and a rail above the terrace
    a, b = P(127.9, 28.95, 0), P(130.45, 28.0, 0); pc('grey', quad(a + [0, TY - .1, 0], b + [0, TY - .1, 0], b + [0, 11.4, 0], a + [0, 11.4, 0])); pc('steel', *[beam(a + [0, 11.4 + h, 0], b + [0, 11.4 + h, 0], .045) for h in (.5, 1.05)], *[beam(lerp(a, b, t) + [0, 11.4, 0], lerp(a, b, t) + [0, 12.45, 0], .05) for t in np.linspace(0, 1, 4)])

def southstair():       # the stair tower on the south end (photos 00 and 16; its back and the fins' corner on the air photo): three landings to the field, one wall between the flights, half landings behind
    S = lambda s, w, y: np.array([-82.7 - .9748 * s + .2232 * w, y, 29.8 + .2232 * s + .9748 * w]); W0, W1, WL, WR = -.75, 3.3, 1.62, 1.9; LV = [5.15, 9.9, 14.9]; F0, F1, F2, F3 = 9.85, 11.45, 15.2, 16.7; F4 = 17.7
    def slab(s0, s1, w0, w1, y, t=.4, col='conc'):
        c = lambda h: [S(s0, w0, h), S(s1, w0, h), S(s1, w1, h), S(s0, w1, h)]; a, b = c(y - t), c(y); pc(col, quad(*b), *[quad(a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i]) for i in range(4)]); pc('concd', quad(*a[::-1]))
    def guard(pts, h=1.08):      # mesh between a top rail and posts
        for u, v in zip(pts, pts[1:]):
            L = np.linalg.norm(v - u); up = np.array([0, h, 0]); put('pf_wire', quad(u, v, v + up, u + up), np.array([[(0, 0), (L * 2, 0), (L * 2, 2.2)], [(0, 0), (L * 2, 2.2), (0, 2.2)]])); pc('steel', beam(u + up, v + up, .05), *[beam(lerp(u, v, t), lerp(u, v, t) + up, .045) for t in np.linspace(0, 1, max(2, int(L / 1.4) + 1))])
    def go(w0, w1, s0, y0, s1, y1):       # one flight with its raking soffit, solid sides and rails
        n = max(2, int(math.ceil(abs(y1 - y0) / .175))); pr = [(s0, y0)]
        for k in range(1, n + 1): pr += [(lerp(s0, s1, (k - 1) / n), lerp(y0, y1, k / n)), (lerp(s0, s1, k / n), lerp(y0, y1, k / n))]
        for (a, ya), (b, yb) in zip(pr, pr[1:]): pc('conc', quad(S(a, w0, ya), S(b, w0, yb), S(b, w1, yb), S(a, w1, ya)))
        pc('concd', quad(S(s0, w0, y0 - .36), S(s1, w0, y1 - .36), S(s1, w1, y1 - .36), S(s0, w1, y0 - .36)))
        for w in (w0, w1): poly('conc', [S(s0, w, y0 - .36), S(s1, w, y1 - .36), S(s1, w, y1), S(s0, w, y0)]); pc('steel', beam(S(s0, w, y0 + 1.), S(s1, w, y1 + 1.), .05), beam(S(s0, w, y0 + .5), S(s1, w, y1 + .5), .035), *[beam(S(lerp(s0, s1, t), w, lerp(y0, y1, t)), S(lerp(s0, s1, t), w, lerp(y0, y1, t) + 1.), .045) for t in (0, .33, .67, 1)])
    for y in LV:
        slab(F0, F1, W0, W1, y); guard([S(F0 + .05, W0, y), S(F0 + .05, W1 - .05, y), S(F1, W1 - .05, y)]); guard([S(F1 - .05, W0, y), S(F1 - .05, .1, y)])
    ups = [2.03] + LV; HL = [lerp(a, b, .5) for a, b in zip(ups, LV)] + [16.2]
    for k, (y, h) in enumerate(zip(ups, HL)):
        go(.1, WL - .08, F1, y, F2, h); slab(F2, F3 if k < 3 else F4, W0, W1, h, .25); guard([S(F2 + .05, .1, h), S(F2 + .05, W0, h)])
        if k < 3: go(WR + .08, W1 - .15, F2, h, F1, LV[k]); guard([S(F3 - .05, W0, h), S(F3 - .05, W1 - .05, h), S(F2, W1 - .05, h)]); pc('steeld', beam(S(16.0, W1, h - .15), S(16.0, 3.7, h - .15), .14))
    slab(12.55, F3 - .1, WL, WR, 17.35, 17.35 - 2.03, 'taupe')       # the wall between the flights
    # the way off the top: a walk with a solid parapet round it and steps down to the terrace's standing deck
    slab(F4 - .18, F4, W0, W1, 17.2, 1.0, 'taupe'); slab(F2, F4 - .18, W1 - .18, W1, 17.2, 1.0, 'taupe'); slab(F2, F2 + .18, WR, W1 - .18, 17.2, 1.0, 'taupe')
    n = 6; y0, y1 = 16.2, float(P(195., 26., 15.4)[1])
    for k in range(n):
        a, b = W0 - 1.6 * k / n, W0 - 1.6 * (k + 1) / n; ya, yb = lerp(y0, y1, k / n), lerp(y0, y1, (k + 1) / n); pc('conc', quad(S(F2 + .9, a, ya), S(F4 - .3, a, ya), S(F4 - .3, a, yb), S(F2 + .9, a, yb)), quad(S(F2 + .9, a, yb), S(F4 - .3, a, yb), S(F4 - .3, b, yb), S(F2 + .9, b, yb)))
    for s in (F2 + .9, F4 - .3): poly('conc', [S(s, W0, y0), S(s, W0 - 1.6, y1), S(s, W0, y1)]); pc('steel', beam(S(s, W0, y0 + 1.), S(s, W0 - 1.6, y1 + 1.), .05), *[beam(S(s, W0 - 1.6 * t, lerp(y0, y1, t)), S(s, W0 - 1.6 * t, lerp(y0, y1, t) + 1.), .045) for t in (0, .5, 1)])
    # white: two round columns outside the flights and the thin pole up the landings' front
    for s, w, y, r in ((12.4, 3.84, 16.0, .22), (16.0, 3.84, 15.9, .2)): pc('white', tube(S(s, w, 2.03), S(s, w, y), r, None, 12))
    pc('white', tube(S(F0 - .1, 2.1, LV[0] - .4), S(F0 - .1, 2.1, LV[2] + .1), .1, None, 8))
    # the building's own wall behind the landings, .8 m further in than the balconies' ends; open beside the boxes, cut down where the top walk goes in
    dd = lambda s: 7.29 + s * 22.56 / 21; q = 1 / .987
    fwall('taupe', aR, [(17.9, .03), (17.9, 12.95), (19.0, 12.95), (19.0, 14.2), (17.9, 14.2), (17.9, 16.75), (dd(F2 + .9), 16.75), (dd(F2 + .9), 16.2 * q), (dd(F4 - .3), 16.2 * q), (dd(F4 - .3), 16.75), (27.7, 16.75), (27.7, .03)], .3)
    for d, y0, y1 in ((18.1, .03, 8.3), (18.1, 8.3, 12.95), (18.5, 14.1, 16.75)): pc('taupe', quad(P(aS(d), d, y0), P(aR(d), d, y0), P(aR(d), d, y1), P(aS(d), d, y1)))
    slant(aR, aS, [(17.3, 12.95), (19.0, 12.95)], ['conc'], 2); slant(aR, aS, [(16.2, 14.1), (18.5, 14.1)], ['conc'], 2); slant(aR, aS, [(18.1, 16.75), (18.5, 16.75)], ['taupe'], 2)

# ------------------------------------------------------------------------------------------------ the north end: screen, its legs, the frame, the dark house (photos 13, 14, 16)
def north():
    a, b = np.array([15.4, 0, -102.9]), np.array([46.6, 0, -92.4]); ux = (b - a) / np.linalg.norm(b - a); n = np.array([-ux[2], 0, ux[0]]); n = n if n @ (a + b) < 0 else -n; W_ = np.linalg.norm(b - a); y0, y1 = 8.71, 21.55; q = lambda u, y, f=0.: a + ux * u * W_ + [0, y, 0] + n * f
    fs = lambda u0, u1, v0, v1, f: quad(q(u0, y0 + (y1 - y0) * v0, f), q(u1, y0 + (y1 - y0) * v0, f), q(u1, y0 + (y1 - y0) * v1, f), q(u0, y0 + (y1 - y0) * v1, f))
    uvq = lambda x0, x1, t0, t1: np.array([[(x0, t1), (x1, t1), (x1, t0)], [(x0, t1), (x1, t0), (x0, t0)]])     # t: 0 the picture's top
    put('pf_sign', fs(0, 1, .745, 1, .03), uvq(0, 1, 0, 200 / 1024.)); put('pf_sign', fs(0, .145, 0, .745, .03), uvq(0, 220 / 1024., 200 / 1024., 640 / 1024.)); put('pf_sign', fs(.89, 1, 0, .745, .03), uvq(0, 220 / 1024., 200 / 1024., 640 / 1024.))
    put('pf_sign', fs(.145, .89, 0, .06, .03), uvq(0, 1, 870 / 1024., 930 / 1024.)); put('scorefront', fs(.145, .89, .06, .745, .05), uvq(0, 1, .02, .92))
    pc('steel', box(q(.5, (y0 + y1) / 2, -.42), ux * (W_ / 2 + .12), [0, (y1 - y0) / 2 + .12, 0], n * .40))
    ch = lambda u, y, f: q(u, y, f)
    for u in np.linspace(.03, .97, 7):
        for f in (-1.0, -2.6): pc('steel', beam(ch(u, y0 - .3, f), ch(u, y1, f), .16))
        for k, y in enumerate(np.linspace(y0 - .3, y1, 5)): pc('steel', beam(ch(u, y, -1.0), ch(u, y, -2.6), .1))
    for y in np.linspace(y0 - .3, y1, 5): pc('steel', beam(ch(.03, y, -2.6), ch(.97, y, -2.6), .14))
    ys = np.linspace(y0 - .3, y1, 5); us = np.linspace(.03, .97, 7)
    for i in range(6):
        for k in range(4): pc('steel', beam(ch(us[i], ys[k], -2.6), ch(us[i + 1], ys[k + 1], -2.6), .08))
    for u in (.336, .70):           # the two white lattice legs
        c = [q(u + s * .024, 0, f) for s in (-1, 1) for f in (-.3, -2.3)]; c = [c[0], c[1], c[3], c[2]]
        for p in c: pc('white', beam(p + [0, .3, 0], p + [0, y0, 0], .2))
        lv = np.linspace(.5, y0, 6)
        for k in range(5):
            for i in range(4): p, r = c[i], c[(i + 1) % 4]; pc('white', beam(p + [0, lv[k], 0], r + [0, lv[k + 1], 0], .1), beam(p + [0, lv[k + 1], 0], r + [0, lv[k + 1], 0], .1))
        m = sum(c) / 4; pc('conc', box(m + [0, 1.2, 0], ux * 1.6, [0, 1.2, 0], n * 1.9))
    s = [q(.37, 4.55, -.8), q(.675, 4.55, -.8), q(.675, 6.85, -.8), q(.37, 6.85, -.8)]; put('pf_sign', quad(*s), uvq(240 / 1024., 1, 210 / 1024., 420 / 1024.)); pc('steel', box((s[0] + s[2]) / 2 - n * .12, ux * W_ * .1525, [0, 1.16, 0], n * .1)); pc('white', beam(q(.336, 5.7, -1), q(.70, 5.7, -1), .16))
    # the dark two-storey house between the screen and the east stand: wide flat roof, a deep balcony front, windows above, open below (photos 13, 14, 16)
    p0, p1, HT = np.array([47.98, 91.48]), np.array([58.75, 81.39]), 8.25; e = (p1 - p0) / np.linalg.norm(p1 - p0); o = np.array([-e[1], e[0]]); o = o if o @ (p0 + p1) > 0 else -o; w = np.linalg.norm(p1 - p0); X = lambda u, y, f: np.array([p0[0] + e[0] * u * w + o[0] * f, y, -(p0[1] + e[1] * u * w + o[1] * f)]); ex, oz = np.array([e[0], 0, -e[1]]), np.array([o[0], 0, -o[1]])
    bx = lambda c, u0, u1, y0, y1, f0, f1: pc(c, box((X(u0, y0, f0) + X(u1, y1, f1)) / 2, ex * (u1 - u0) * w / 2, [0, (y1 - y0) / 2, 0], oz * (f1 - f0) / 2)); D9 = 5.0
    bx('dark', -.015, 1.015, HT - .16, HT, -.6, D9 + .4); bx('black', -.01, 1.01, HT - .42, HT - .16, -.3, D9 + .2)       # roof slab
    bx('ink', 0, 1, .03, 2.05, .2, D9); bx('ink', 0, 1, 4.45, 4.75, 0, D9); bx('ink', 0, 1, 4.75, 6.3, 0, .12); bx('ink', -.0, .008, 4.75, 6.3, 0, 1.7); bx('ink', .992, 1., 4.75, 6.3, 0, 1.7)
    for u in (.03, .27, .50, .735, .965): bx('black', u - .006, u + .006, 2.05, 4.45, .1, .3); bx('black', u - .005, u + .005, 6.3, HT - .4, .05, .2)
    for y0, y1, wins in ((4.75, HT - .4, ((.30, .52), (.60, .74), (.80, .87))), (2.05, 4.45, ((.12, .40), (.50, .92)))):
        u = 0.; 
        for a_, b_ in wins + ((1., 1.),):
            if a_ > u: bx('ink', u + (.02 if u == 0 else 0), a_ - (.02 if a_ == 1 else 0), y0, y1, 1.7, 1.85)
            if b_ > a_: bx('ink', a_, b_, y0, y0 + .5, 1.7, 1.85); bx('ink', a_, b_, y1 - .3, y1, 1.7, 1.85); put('pf_glass', quad(X(a_, y0 + .5, 1.8), X(b_, y0 + .5, 1.8), X(b_, y1 - .3, 1.8), X(a_, y1 - .3, 1.8))); [bx('black', t - .003, t + .003, y0 + .5, y1 - .3, 1.68, 1.84) for t in np.linspace(a_, b_, max(2, int((b_ - a_) * w / 1.1) + 1))]
            u = b_
    bx('ink', .02, .03, 2.05, HT - .4, 1.8, D9); bx('ink', .97, .98, 2.05, HT - .4, 1.8, D9); bx('ink', .02, .98, 2.05, HT - .4, D9 - .15, D9)
    # the pale wall along the walk's outer edge, the white panels behind the race and the MARLIN BAR boards at the stand's end (photo 13)
    w0, w1 = np.array([60.3, 0, -80.2]), np.array([67.2, 0, -71.2]); wv = w1 - w0; wl = np.linalg.norm(wv); wo = np.array([-wv[2], 0, wv[0]]) / wl; wo = wo if wo @ w0 < 0 else -wo; hz = lambda t: 4.55 + .7 * t; wq = lambda t, y, f=0.: w0 + wv * t + wo * f + [0, y, 0]
    for t0, t1, sp in ((0., .55, .5), (.55, 1.2, 0.)):
        pc('panel', quad(wq(t0, 2.05), wq(t1, 2.05), wq(t1, hz(t1) - sp), wq(t0, hz(t0) - sp))); pc('conc', quad(wq(t0, 2.05, -.15), wq(t1, 2.05, -.15), wq(t1, hz(t1) - sp, -.15), wq(t0, hz(t0) - sp, -.15)), quad(wq(t0, hz(t0) - sp, -.15), wq(t1, hz(t1) - sp, -.15), wq(t1, hz(t1) - sp), wq(t0, hz(t0) - sp)))
    for t in np.arange(.02, .55, .5 / wl): pc('corrd', beam(wq(t, 2.1, .03), wq(t, hz(t) - .55, .03), .10, .05))
    for t in (.335, 1.13): h_ = .32 / wl; pc('fblu', quad(wq(t - h_, 2.9, .08), wq(t + h_, 2.9, .08), wq(t + h_, 4.5, .08), wq(t - h_, 4.5, .08)))
    q0, q1 = np.array([65.5, 0, -66.0]), np.array([69.7, 0, -60.2]); v = q1 - q0; k = np.cross(v / np.linalg.norm(v), [0, 1, 0]); k = -k if k @ q0 > 0 else k       # k: toward the field
    prism('slate', [(65.75, 66.2), (70.0, 69.4), (74.6, 63.9), (69.95, 60.4)], .03, 4.7, 'groof')       # the flat roof behind them (aerial)
    pl = lambda c, u0, u1, y0, y1, f=0., t=.08: pc(c, box(q0 + v * (u0 + u1) / 2 + [0, (y0 + y1) / 2, 0] + k * f, v * (u1 - u0) / 2, [0, (y1 - y0) / 2, 0], k * t))
    pl('panel', 0, 1, .03, 4.75); pl('steeld', 0, 1, 4.95, 5.07); pl('cream', .10, .92, 1.75, 2.75, .1, .03); pl('black', .10, .19, 3.0, 3.45, .1, .02); pl('black', .24, .33, 3.0, 3.45, .1, .02)
    for u in (0., .32, .66, 1.): pl('steeld', u - .006, u + .006, .03, 5.05, .1, .06)
    q0, q1 = np.array([69.3, 0, -59.0]), np.array([71.7, 0, -54.7]); v = q1 - q0; k = np.cross(v / np.linalg.norm(v), [0, 1, 0]); k = -k if k @ q0 > 0 else k
    pl('wood', 0, 1, .03, 6.0, -.12, .06); pl('mgreen', .01, .99, .1, 1.35, 0, .05); [pl('slat', .01, .99, y, y + .15, 0, .05) for y in np.arange(1.42, 3.0, .2)]; pl('cream', .02, .98, 3.1, 4.4, 0, .05); pl('cream', .02, .98, 4.6, 5.8, 0, .05); [pl('slat', u - .008, u + .008, .03, 6.05, .02, .09) for u in (0, 1)]
    f = lambda u, y: q0 + v * u + [0, y, 0] + k * .07; put('pf_sign', quad(f(.03, 4.62), f(.97, 4.62), f(.97, 5.78), f(.03, 5.78)), uvq(0, 512 / 1024., 640 / 1024., 760 / 1024.))
    pc('white', tube([61.9, 0., -80.4], [61.9, 16.2, -80.4], .1, .05, 7))      # flagpole (photos 13, 16)
    # the two open sheds on the river side behind the house: grey roofs on posts, dark inside (aerial, photos 16, 19)
    for f0, f1, dp, ev, rg_ in (((67.5, 111.7), (73.6, 100.4), 8.6, 3.2, 4.9), ((79.5, 103.1), (86.1, 93.1), 7.6, 3.2, 4.7)):
        f0, f1 = np.array([f0[0], 0, -f0[1]]), np.array([f1[0], 0, -f1[1]]); v = f1 - f0; L_ = np.linalg.norm(v); v = v / L_; k = np.array([-v[2], 0, v[0]]); k = k if k @ np.array([1., 0, -.6]) > 0 else -k; g = lambda a, b, y: f0 + v * a + k * b + [0, y, 0]
        for b0, b1, y0_, y1_ in ((-.4, dp / 2, ev, rg_), (dp + .4, dp / 2, ev, rg_)):
            pc('corrd', quad(g(-.5, b0, y0_), g(L_ + .5, b0, y0_), g(L_ + .5, b1, y1_), g(-.5, b1, y1_))); pc('concd', quad(g(-.5, b0, y0_ - .06), g(L_ + .5, b0, y0_ - .06), g(L_ + .5, b1, y1_ - .06), g(-.5, b1, y1_ - .06))); pc('dark', beam(g(-.5, b0, y0_ - .1), g(L_ + .5, b0, y0_ - .1), .06, .2))
        for a_ in (-.3, L_ + .3): poly('corrd', [g(a_, 0, ev), g(a_, dp, ev), g(a_, dp / 2, rg_ - .1)])
        pc('dark', *[beam(g(a_, b, .02), g(a_, b, ev), .14) for a_ in np.linspace(0, L_, 5) for b in (0., dp)]); pc('ink', box(g(L_ / 2, dp * .72, 1.5), v * L_ / 2, [0, 1.5, 0], k * dp * .27))
    # the steel frame on the terrace: two bays by one, two storeys, a railed deck on top, a ladder at its west end (photos 14 and 16 together)
    fu = np.array([math.cos(-.66), 0, math.sin(-.66)]); fw = np.array([-fu[2], 0, fu[0]]); F0 = np.array([-55.73, 0, -80.19]); p_ = lambda i, j, y: F0 + fu * 5.99 * i + fw * 2.93 * j + [0, y, 0]; Y = (6.55, 9.5, 12.21)
    for i in range(3):
        pc('steeld', *[beam(p_(i, j, TY), p_(i, j, Y[2]), .2) for j in (0, 1)], *[beam(p_(i, 0, y), p_(i, 1, y), .14) for y in Y])
    for j in (0, 1): pc('steeld', *[beam(p_(0, j, y), p_(2, j, y), t) for y, t in zip(Y, (.14, .14, .24))])
    pc('steeld', box(p_(1, .5, Y[2] + .1), fu * 6.15, [0, .05, 0], fw * 1.62)); q = [p_(-.02, -.03, Y[2] + .15), p_(2.02, -.03, Y[2] + .15), p_(2.02, 1.03, Y[2] + .15), p_(-.02, 1.03, Y[2] + .15)]
    for a, b in zip(q, q[1:] + q[:1]): pc('steel', *[beam(a + [0, h, 0], b + [0, h, 0], .05) for h in (.55, 1.1)], *[beam(lerp(a, b, t), lerp(a, b, t) + [0, 1.1, 0], .05) for t in np.linspace(0, 1, max(2, int(np.linalg.norm(b - a) / 1.5) + 1))])
    for i in (0, 1): pc('steel', beam(p_(i, 1, Y[1]), p_(i + 1, 1, Y[2]), .035), beam(p_(i + 1, 1, Y[1]), p_(i, 1, Y[2]), .035))
    c = lambda s, y: p_(0, .62, y) + fu * .55 + fw * s; pc('steel', *[beam(c(s, TY), c(s, Y[2] + 1.2), .06) for s in (-.25, .25)], *[beam(c(-.25, y), c(.25, y), .035) for y in np.arange(TY + .3, Y[2], .3)])

def lrail(L, y, h=1.0):      # a steel rail along plan points (x, north)
    L = np.array([[p[0], y, -p[1]] for p in L]); pc('steel', pipe(L + [0, h, 0], .03, 5), pipe(L + [0, h * .55, 0], .022, 4), pipe(L + [0, h * .2, 0], .022, 4), *[beam(lerp(a, b, t), lerp(a, b, t) + [0, h, 0], .045) for a, b in zip(L, L[1:]) for t in np.linspace(0, 1, max(2, int(round(np.linalg.norm(b - a) / 2.1)) + 1))])
def rowsback(a0, a1, n, k=.05):      # plan points along the back of the rows
    with squared(): return [tuple((P(a, float(KF(a)) + LP * n + k, 0) * [1, 1, -1])[[0, 2]]) for a in np.linspace(a0, a1, max(2, int((a1 - a0) / 1.2)))]
def walk():      # the wide paved walk round the north end, its steps, its long ramp and the lawn's bank; the open roads through the rows (aerial)
    y = 2.05; I_ = rowsback(45.3, 97.9, 10); prism('conc', I_ + [(-14.8, 98.5), (-12.6, 98.6), (-6.6, 99.6), (8, 101.3), (11, 102), (20.2, 108.9), (25, 106.4), (46, 100.1), (48.4, 94.4), (48.4, 91.8), (59., 81.9), (60.4, 80.2), (68.5, 69.6), (65.6, 66.1)], .03, y, 'pave')
    lrail([I_[-1], (-14.7, 98.4), (-12.7, 98.5)], y); lrail([(-6.5, 99.5), (8, 101.2), (11, 101.9), (20.1, 108.8)], y); lrail([(25, 106.3), (45.9, 100), (48.3, 94.4), (48.2, 92.0)], y); lrail([I_[0], (65.4, 66.0)], y); lrail([(59., 81.7), (60.3, 80.3)], y)
    flight((-12.6, 98.6), (-6.6, 99.6), (-13.5, 107.8), (-7.2, 109.0), y, -.12)
    ramp([(20.2, 108.9), (22.5, 111.0), (26.0, 111.4), (30, 110.4), (40, 107), (47, 104.3), (53.6, 105.2)], [(25, 106.45), (25.6, 106.35), (26.6, 106.05), (29, 105.3), (38.5, 102.45), (46, 100.2), (54.4, 101.2)], y)
    p = np.array([(-6.4, 99.7), (8, 101.4), (11, 102.1), (20.1, 109.0)]); q = p + [(-.4, 3.6), (-.5, 3.7), (-1.6, 3.4), (-1.6, 3.0)]; f = lambda v, yy: np.stack([v[:, 0], np.full(len(v), yy), -v[:, 1]], 1); pc('grass', grid(np.stack([f(p, 1.85), f(q, .0)], 1)).reshape(-1, 3, 3))
    flat('pave', [(64.6, 76.2), (67.5, 79.4), (71.2, 75.7), (68.0, 72.0)], .05)
    e = lambda a, d: tuple((P(a, d, 0) * [1, 1, -1])[[0, 2]])
    with plain():
        flat('asph', [e(a, float(FX(a)) - .2) for a in np.linspace(97.9, 102.9, 5)] + [e(_s(102.9, 3.), 3.), e(_s(102.9, 7.), 7.), e(_s(102.9, 9.8), 9.8), (-21.4, 90.2), (-25.2, 101.8), (-26.7, 107.2), (-14.2, 107.2), (-14.8, 98.5), e(_s(97.9, 9.8), 9.8), e(_s(97.9, 7.), 7.)], .035); flat('asph', [e(41., float(FX(41.)) - .2), e(43.2, float(FX(43.2)) - .2), e(45.3, float(FX(45.3)) - .2), (65.5, 66.0), (69.7, 60.2), e(_s(41., 7.9), 7.9)], .035)
        flat('asph', [e(a, float(FX(a)) - .2) for a in np.linspace(276.8, 281., 4)] + [e(_s(281., 8.), 8.), e(_s(281., 9.6), 9.6), e(282.7, 36.5), e(279.3, 36.5), e(278.3, 11.), e(_s(276.8, 9.6), 9.6), e(_s(276.8, 8.), 8.)], .035)
        # the navy board on the road wall's face, cut along the wall's slope (photo 14)
        G_ = lambda d: P(_s(97.9, d) + step(97.9, d, .13), d, 0.); f0, f1 = G_(3.9), G_(7.); F_ = lambda d, y: f0 + (f1 - f0) * (d - 3.9) / 3.1 + [0, y, 0]; u0, u1, t0, t1 = cell('panel'); tp = lambda d: min(2.6, .7 + (d + 1.895) / 8.9 * 2.33 - .06); uv = lambda d, y: (u0 + (u1 - u0) * (8.6 - d) / 4.7, t1 + (t0 - t1) * (y - .9) / 1.7)
        for d0, d1 in ((8.6, 5.59), (5.59, 3.9)): q_ = [(d0, .9), (d1, .9), (d1, tp(d1)), (d0, tp(d0))]; put('pf_sign2', quad(*[F_(d, y) for d, y in q_]), np.array([[uv(*q_[k]) for k in t] for t in ((0, 1, 2), (0, 2, 3))]))

# ------------------------------------------------------------------------------------------------ outside, west: the fin walls, the dark club block, the podium roofs, the red drum (aerial, photo 84)
FINT = 'BWRYWBYR'; FINN = {'R': 'B', 'B': 'Y', 'Y': 'W', 'W': 'R'}; FINC = dict(R='finr', B='finb', Y='finy', W='finw')       # photo 84: four colours in turn down each blade, the first one by the blade's place, the joints stepping up and down by a sixth
def finwall(path, y0, y1, seed, every=.5, side=1, k0=0, joints=None, tilt=0):       # blades 0.45 m deep in stacked lengths of colour, on rails, along a line (x, north)
    r = np.random.RandomState(seed); p = np.array(path, float); seg = np.linalg.norm(np.diff(p, axis=0), axis=1); cum = np.r_[0, np.cumsum(seg)]; n = int(cum[-1] / every); nseg = 5
    for k in range(n):
        s = (k + .5) * cum[-1] / n; i = min(np.searchsorted(cum, s) - 1, len(seg) - 1); i = max(i, 0); e = (p[i + 1] - p[i]) / seg[i]; c = p[i] + e * (s - cum[i]); o = np.array([e[1], -e[0]]); o = (o if o @ c > 0 else -o) * side; e, o = e * math.cos(math.radians(tilt)) - o * math.sin(math.radians(tilt)), o * math.cos(math.radians(tilt)) + e * math.sin(math.radians(tilt)); off = (k * 2 % 5) / 5.
        t0 = (1 / 6., 2 / 6.)[k % 2]; ys = [0.] + [v for v in (joints[k % 2] if joints else (t0, t0 + 1 / 3., t0 + 2 / 3.)) if v < .999] + [1.]; col = FINT[(k + k0) % 8]
        for ta, tb in zip(ys, ys[1:]):
            ya, yb = y1 - (y1 - y0) * tb, y1 - (y1 - y0) * ta; m = np.array([c[0] + o[0] * .22, (ya + yb) / 2, -(c[1] + o[1] * .22)]); pc(FINC[col], box(m, [o[0] * .22, 0, -o[1] * .22], [0, (yb - ya) / 2, 0], [e[0] * .055, 0, -e[1] * .055])); col = FINN[col]
    for y in (y0 + .1, (y0 + y1) / 2, y1 - 1.0): pc('white', pipe(np.stack([p[:, 0], np.full(len(p), y), -p[:, 1]], 1), .07, 5))
def podium():
    B = [(-106.8, 42.9), (-124.6, 25.3), (-133.3, 16.6), (-136.1, 13.2), (-137.4, 9.8), (-137.9, 6.2), (-137.4, 2.4), (-135.9, -.6), (-132.8, -4.4), (-125.4, -11.6), (-115.7, -21.3), (-107.6, -28.7), (-102.1, -34.2), (-98.3, -38.3)]; A_ = [(-65.7, 84.2), (-87.6, 61.4)]       # the air photo, foot and top of the blades alike
    inn = lambda p, t: [(x * (1 - t / math.hypot(x, z)), z * (1 - t / math.hypot(x, z))) for x, z in p]
    finwall(B, 3.2, 13.5, 5); finwall([(-92.8, -36.32), (-98.3, -37.65)], 3.2, 13.5, 8, .56, 1, 0, ((2 / 6., .5, 5 / 6.), (1 / 6., .5, 4 / 6.))); BT = B[:-1]; finwall(A_, 3.6, 13.5, 6); finwall([(-64.22, 79.62), (-65.55, 83.98)], 5.45, 13.5, 8, 4.56 / 16, -1, 4, ((1 / 6., .5, 4 / 6.), (2 / 6., .5, 5 / 6.)), 15)      # the fins turn the corner and come back to the stair's first white column: colours, joints and spacing off photo 67
    bk = lambda a, d=27.9: tuple((P(a, d, 0) * [1, 1, -1])[[0, 2]])
    # lower podium: glazed ground floor set back behind round white columns, dark wall above, pale flat roof with a dark parapet
    IB = inn(BT, 1.0); G_ = inn(BT[1:-1], 4.5); R_ = [bk(a) for a in np.arange(196, 150, -2.)]
    line = lambda col, p, y0, y1: pc(col, grid(np.stack([np.stack([np.array(p)[:, 0], np.full(len(p), y), -np.array(p)[:, 1]], 1) for y in (y0, y1)], 1)).reshape(-1, 3, 3))
    line('fback', IB, 3.4, 13.2); line('dark', inn(BT, 1.75), 11.6, 13.25); line('dark', IB, 3.4, 3.41)
    q0, q1 = np.array(inn(BT, .55)), np.array(inn(BT, 1.75)); f = lambda q, y: np.stack([q[:, 0], np.full(len(q), y), -q[:, 1]], 1); pc('dark', grid(np.stack([f(q0, 13.25), f(q1, 13.25)], 1)).reshape(-1, 3, 3)); L_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q0, axis=0), axis=1))]      # the flat dark top of the wall with its pale brackets (both aerials)
    for s in np.arange(1., L_[-1], 2.2): u, v = (np.array([np.interp(s, L_, q[:, 0]), 13.29, -np.interp(s, L_, q[:, 1])]) for q in (q0, q1)); pc('white', beam(u, v, .1))
    prism(None, IB + R_, 0, 11.6, 'roofp'); prism(None, IB + R_, 0, 3.4, 'conc')
    g = np.array(G_); put('pf_glass', grid(np.stack([np.stack([g[:, 0], np.full(len(g), y), -g[:, 1]], 1) for y in (.03, 3.4)], 1)).reshape(-1, 3, 3)); line('grey', [G_[0], bk(152, 24)], .03, 3.4); line('grey', [G_[-1], bk(192, 24)], .03, 3.4)
    b = np.array(inn(BT, 1.6)); seg = np.r_[0, np.cumsum(np.linalg.norm(np.diff(b, axis=0), axis=1))]
    for s in np.arange(1.5, seg[-1], 6.4): x, z = np.interp(s, seg, b[:, 0]), np.interp(s, seg, b[:, 1]); pc('white', tube([x, .03, -z], [x, 3.4, -z], .26, None, 10))
    # the upper podium roof, 3.9 m higher, behind a dark wall with a slot
    U = [(-104.6, 28.6), (-108.9, -1.0), (-110.9, -21.9), (-100.75, -32.75)]; RU = [bk(a) for a in np.arange(196, 164, -2.)]
    line('ddeck', U, 11.6, 15.9); prism(None, U + RU, 0, 15.5, 'roofp'); line('black', [(-104.75, 28.5), (-108.62, 1.6)], 13.2, 13.9)
    # the red drum
    D1 = [bk(184.9, 27.4), (-100.0, -7.1), (-104.1, -8.0), (-107.8, -9.1), (-109.4, -10.2), (-110.2, -11.3), (-110.7, -13.4), (-110.0, -15.3), (-109.2, -16.2), (-107.8, -16.9), (-105.0, -18.0), (-102.7, -18.6), bk(190.4, 27.4)]
    line('red', D1, 15.5, 18.4); line('redd', inn(D1, .3), 17.4, 18.4); prism(None, D1, 0, 17.4, 'dark'); pc('red', grid(np.stack([np.stack([np.array(q)[:, 0], np.full(len(q), 18.4), -np.array(q)[:, 1]], 1) for q in (D1, inn(D1, .3))], 1)).reshape(-1, 3, 3))
    for x, z in ((-108.2, -11.4), (-108.6, -12.9), (-108.4, -14.4), (-101.6, -13.6), (-101.2, -15.2), (-100.8, -16.8)): pc('white', box([x, 17.75, -z], [.5, 0, 0], [0, .35, 0], [0, 0, .4]))
    # the dark club block, with the tall glazed slot in its face
    K = [(-87.7, 61.0), (-103.3, 45.6), (-105.3, 43.4), (-106.0, 41.2), (-101.9, 37.3), (-104.9, 28.6), (-93.7, 25.7)]; KB = [bk(a) for a in (164, 160, 156, 152, 148, 144, 142)]
    line('dark', [KB[-1]] + K + [KB[0]], 3.1, 20.5); prism(None, K + KB, 0, 20.0, 'dark'); line('dark', inn([KB[-1]] + K + [KB[0]], .3), 20.0, 20.5); line('conc', K[:4], .03, 3.1)
    e = np.array([-1, -1]) / 2 ** .5; o = np.array([-1, 1]) / 2 ** .5; m = np.array([-103.0, 45.9]); s0, s1 = m - e * .8 + o * .06, m + e * 1.0 + o * .06; put('pf_glass', quad([s0[0], 3.1, -s0[1]], [s1[0], 3.1, -s1[1]], [s1[0], 18.4, -s1[1]], [s0[0], 18.4, -s0[1]]))
    for x, z, ex, ez, ey in ((-91.4, 52.0, 1.6, 1.1, .8), (-95.0, 48.0, 2.2, 1.3, .9), (-93.6, 43.0, 1.8, 1.2, .8), (-98.6, 44.5, 1.4, 1.0, .6), (-97.0, 39.5, 1.2, .9, .9)): pc('steel', box([x, 20.0 + ey, -z], [ex, 0, 0], [0, ey, 0], [0, 0, ez]))
    tx, tz = G['towers'][4]; pc('white', tube([tx, 20.0, tz], [tx, 20.7, tz], 3.0, None, 18)); prism(None, [(tx + 3 * math.cos(x), -tz + 3 * math.sin(x)) for x in np.linspace(0, 6.283, 19)[:-1]], 0, 20.7, 'white')
    # north part: the wall under the fins, the open terrace with its dark parapet, the curved ramp and the steps
    line('fback', inn(A_, 1.0), 3.2, 12.9); line('dark', inn(A_, 1.02), 11.4, 12.95); line('conc', inn(A_, 1.0), .03, 3.2); prism(None, inn(A_, 1.0) + [bk(a) for a in (141, 138, 135, 132, 129.5)], 0, 11.4, 'roofp')
    T0, T1, T2, TQ = (-41.2, 87.2), (-50.2, 99.4), (-66.8, 83.5), bk(128.55, 15.4); E_ = [TQ, T0, T1, T2]; top = 6.2       # the open terrace: photos 14 and 16 for its front, the aerial for the rest
    ins = lambda q, t: [tuple(np.array(v) + t * (np.array(c_) - np.array(v)) / np.linalg.norm(np.array(c_) - np.array(v))) for v, c_ in zip(q, [(-54.5, 84.)] * len(q))]; I_ = ins(E_, .45)
    line('dark', E_, TY - .3, top); line('dark', I_, TY, top); pc('dark', grid(np.stack([np.stack([np.array(q)[:, 0], np.full(len(q), top), -np.array(q)[:, 1]], 1) for q in (E_, I_)], 1)).reshape(-1, 3, 3))
    line('conc', E_[2:], .03, TY - .3); prism(None, [TQ, T0, T1, T2, bk(130.4, 27.95), bk(129.45, 21.)], 0, TY, 'roofp')
    v0, v1 = (np.array([x, 0, -z]) for x, z in (TQ, T0)); t = (v1 - v0) / np.linalg.norm(v1 - v0); LN = np.linalg.norm(v1 - v0); o = np.array([-t[2], 0, t[0]]); o = o if o @ v0 < 0 else -o; Y = lambda s, y, f: v0 + t * s + o * f + [0, y, 0]       # o: toward the field
    pc('ink', box(Y(LN / 2 + .3, TY - .42, .1), t * (LN / 2 + .3), [0, .12, 0], o * .9)); pc('steel', beam(Y(.2, top + .55, -.2), Y(LN, top + .55, -.2), .05), *[beam(Y(s, top, -.2), Y(s, top + .55, -.2), .05) for s in np.linspace(.2, LN, 12)])
    put('pf_glass', quad(Y(0, 2.05, -.9), Y(LN - .3, 2.05, -.9), Y(LN - .3, TY - .5, -.9), Y(0, TY - .5, -.9))); pc('ink', *[beam(Y(s, 2.05, -.85), Y(s, TY - .5, -.85), .09) for s in np.linspace(0, LN - .3, 9)]); pc('ink', quad(Y(LN - .3, 2.05, -.9), np.array([T1[0], 2.05, -T1[1]]), np.array([T1[0], TY - .3, -T1[1]]), Y(LN - .3, TY - .3, -.9)))
    s = float((np.array([-46.1, 0, -83.0]) - v0) @ t); f = lambda u, y: Y(s + u * 4.0, 5.2 + y * .8, .03); put('pf_sign', quad(f(0, 0), f(1, 0), f(1, 1), f(0, 1)), np.array([[(0, 860 / 1024.), (.5, 860 / 1024.), (.5, 768 / 1024.)], [(0, 860 / 1024.), (.5, 768 / 1024.), (0, 768 / 1024.)]]))
    # the plaza between the rows and the terrace, its steps, the kiosk and the ramp that curls up to it (aerial; the floor's height from photo 14)
    y = 2.41; cr = lambda p, q: p[0] * q[1] - p[1] * q[0]; TV = (T0[0] - TQ[0], T0[1] - TQ[1]); fr = lambda a: cr(TQ, TV) / cr((math.cos(math.radians(a)), math.sin(math.radians(a))), TV); g_ = lambda a: (fr(a) * math.cos(math.radians(a)), fr(a) * math.sin(math.radians(a)))
    I_ = rowsback(102.9, 121., 10); prism('conc', I_ + [g_(121.), T0, T1, (-50.3, 99.9), (-46.9, 102.6), (-43.4, 106.3), (-41.2, 107.8), (-39.8, 107.9), (-38.4, 107.2), (-37.5, 105.6), (-34.2, 107.6), (-32.9, 104.6), (-31.4, 99.7), (-25.2, 101.8), (-21.4, 90.2)], .03, y, 'pave')
    with plain(): az = np.linspace(121., _s(128.3, 9.) + .06, 8); sw('pave', az, [(KF(az) + LP * 10 + .02, HF(az)), (np.array([fr(a) for a in az]) - rg(az) + 1.0, HF(az))])
    lrail([I_[0], (-21.3, 90.2), (-25.1, 101.7)], y); lrail([(-31.4, 99.8), (-32.9, 104.6), (-34.2, 107.5)], y); flight((-31.4, 99.7), (-25.2, 101.8), (-32.9, 104.6), (-26.6, 106.9), y, -.05)
    kc = [(-43.2, 102.6), (-37.6, 104.8), (-35.0, 98.1), (-40.3, 96.0)]; prism('slate', kc, y, 5.2, 'taupe'); aw = [(-35.9, 102.0), (-33.2, 103.4), (-31.6, 98.9), (-34.4, 97.6)]; prism('cream', aw, 4.6, 4.75, 'cream'); pc('steeld', *[beam(np.array([x, y, -n]), np.array([x, 4.6, -n]), .09) for x, n in (aw[1], aw[2])])
    ramp([(-34.2, 107.6), (-36.2, 109.6), (-38.7, 111.2), (-41.6, 111.5), (-44.1, 110.6), (-50.0, 104.7), (-53.4, 101.5), (-64.4, 91.0)], [(-37.5, 105.6), (-38.4, 107.2), (-39.8, 107.9), (-41.2, 107.8), (-43.4, 106.3), (-47.6, 101.9), (-50.7, 99.4), (-62.5, 88.5)], y)

# ------------------------------------------------------------------------------------------------ outside, ground: missing paving, the amenity blocks and tanks, gate 1 (aerial, photos 18, 78, 90)
def block(xn, y1, lid=None, col='corr'):      # corrugated wall with a shadow gap, eave and flat roof
    from shapely.geometry import Polygon
    p = Polygon(xn).buffer(-1.0).buffer(1.0, quad_segs=3).simplify(.03); c = np.array(p.exterior.coords)[:-1]; prism(None, c, .03, y1, 'roofp'); q = np.vstack([c, c[:1]]); s_ = 1 if p.exterior.is_ccw else -1
    for a, b in zip(q, q[1:]):       # the side towards the field stands in the shade under the roof (photo 13: dark grey), the outer side pale
        m = (a + b) / 2; n = np.array([b[1] - a[1], a[0] - b[0]]) * s_; pc('corrs' if n @ m < 0 else col, quad([a[0], .03, -a[1]], [b[0], .03, -b[1]], [b[0], y1, -b[1]], [a[0], y1, -a[1]]))
    for a, b in zip(q, q[1:]):
        m = (a + b) / 2; n = np.array([b[1] - a[1], a[0] - b[0]]) * s_; u = n / (np.linalg.norm(n) + 1e-9) * .02
        if n @ m > 0: pc('corrd', *[quad([a[0] + u[0], y, -a[1] - u[1]], [b[0] + u[0], y, -b[1] - u[1]], [b[0] + u[0], y + .1, -b[1] - u[1]], [a[0] + u[0], y + .1, -a[1] - u[1]]) for y in np.arange(.5, y1 - .2, .45)])
    w = np.array(p.buffer(.04).exterior.coords); pc('black', *[grid(np.stack([np.stack([w[i:i + 2, 0], np.full(2, yy), -w[i:i + 2, 1]], 1) for yy in (y1 - 1.75, y1 - 1.15)], 1)).reshape(-1, 3, 3) for i in range(len(w) - 1) if np.linalg.norm(w[i + 1] - w[i]) > 5])
    k = Polygon(xn).centroid; i_ = [((x - k.x) * .5 + k.x, (z - k.y) * .5 + k.y) for x, z in np.array(Polygon(xn).exterior.coords)[:-1]]; prism('corr', i_, y1, y1 + .5, 'roofp')
def tank(x, z, r, h): pc('dark', tube([x, .03, -z], [x, h, -z], r, None, 20), *[tube([x, y, -z], [x, y + .1, -z], r + .05, None, 20) for y in (h * .35, h * .7, h - .1)]); prism(None, [(x + r * math.cos(t), z + r * math.sin(t)) for t in np.linspace(0, 6.283, 21)[:-1]], 0, h, 'dark')
def flat(col, xn, y): prism(None, xn, 0, y, col)
def island(xn, y=0.):        # a lawn island in the asphalt with its pale kerb
    from shapely.geometry import Polygon
    p = Polygon(xn); r_ = .5; q_ = p.buffer(-r_).buffer(r_, quad_segs=3).simplify(.05); p = q_ if q_.geom_type == 'Polygon' else p; c = np.array(p.exterior.coords)[:-1]; k = np.array(p.buffer(-.28, join_style=2).exterior.coords)[:-1] if p.buffer(-.28, join_style=2).geom_type == 'Polygon' else c      # the lawn inside is the land's own map
    q = np.vstack([c, c[:1]]); f = lambda y: np.stack([q[:, 0], np.full(len(q), y), -q[:, 1]], 1); pc('kerb', grid(np.stack([f(y - .1), f(y + .17)], 1)).reshape(-1, 3, 3)); y += .17
    for a, b in zip(q, q[1:]):       # kerb top
        t = (b - a) / (np.linalg.norm(b - a) + 1e-9); n = np.array([-t[1], t[0]]); m = (a + b) / 2; n = n if p.contains(__import__('shapely').geometry.Point(*(m + n * .1))) else -n; u, v = a + n * .28, b + n * .28; pc('kerb', quad([a[0], y, -a[1]], [b[0], y, -b[1]], [v[0], y, -v[1]], [u[0], y, -u[1]]))
def flight(t0, t1, b0, b1, y0, y1=.04):       # steps from the top edge t0-t1 down to the bottom edge b0-b1, plan (x, north), amber edges, rails at the sides
    t0, t1, b0, b1 = (np.array([p[0], 0, -p[1]], float) for p in (t0, t1, b0, b1)); n = max(2, int(math.ceil((y0 - y1) / .165)))
    for k in range(n):
        a, b = lerp(t0, b0, k / n), lerp(t1, b1, k / n); c, d = lerp(t0, b0, (k + 1) / n), lerp(t1, b1, (k + 1) / n); y = y0 - (y0 - y1) * k / n; z = y0 - (y0 - y1) * (k + 1) / n; u = lambda p, h: p + [0, h, 0]
        pc('pave', quad(u(a, y), u(b, y), u(b, z), u(a, z)), quad(u(a, z), u(b, z), u(d, z), u(c, z))); pc('nosing', quad(u(a, y + .005), u(b, y + .005), u(lerp(b, d, .2), z + .004), u(lerp(a, c, .2), z + .004)) if k in (0, n - 1) else quad(u(a, z + .001), u(b, z + .001), u(a, z + .001), u(a, z + .001)))
    for a, b in ((t0, b0), (t1, b1)):
        pc('conc', np.stack([[a + [0, .0, 0], a + [0, y0, 0], b + [0, y1, 0]]])); pc('steel', beam(a + [0, y0 + .95, 0], b + [0, y1 + .95, 0], .05), *[beam(lerp(a, b, t) + [0, lerp(y0, y1, t), 0], lerp(a, b, t) + [0, lerp(y0, y1, t) + .95, 0], .05) for t in (0, .5, 1)])
def ramp(ro, ri, y0, y1=.05, wall=.9):        # a ramp between two lines, falling along its length
    ro, ri = np.array(ro, float), np.array(ri, float); c = (ro + ri) / 2; L_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]; y = lerp(y0, y1, L_ / L_[-1]); f = lambda p, dy: np.stack([p[:, 0], y + dy, -p[:, 1]], 1); z = lambda p: np.stack([p[:, 0], 0 * y, -p[:, 1]], 1)
    pc('pave', grid(np.stack([f(ro, 0), f(ri, 0)], 1)).reshape(-1, 3, 3))
    for p in (ro, ri): pc('conc', grid(np.stack([z(p), f(p, .15)], 1)).reshape(-1, 3, 3)); pc('steel', pipe(f(p, 1.0), .03, 5), pipe(f(p, .55), .022, 4), *[beam(lerp(a, b, t) , lerp(a, b, t) + [0, 1., 0], .045) for a, b in zip(f(p, 0), f(p, 0)[1:]) for t in np.arange(0, .99, 2.2 / max(2.3, np.linalg.norm(b - a)))])
HOLES = [('grass', -8, 15.5, -112.5, -94.5), ('asph', -53.5, -8, -112.5, -94.5), ('grass', 88.5, 112.5, -75.5, 21.5), ('asph', -.5, 52.5, 115.5, 127.5), ('asph', -115, -106, 104, 115)]        # the paving the surrounds leave out: laid just under them, so it shows only in the gap
ISLES = [[(-109, -98.5), (-107.6, -96.7), (-105.5, -96.4), (-94, -98.8), (-91, -101.5), (-90.5, -104), (-94.5, -106.4), (-100, -105), (-106, -101), (-109, -101)],
    [(-94.8, -110), (-88.9, -109.4), (-85.5, -121), (-83.3, -129.5), (-84.3, -133.5), (-86, -135.2), (-97.6, -141.5), (-98.8, -140.8), (-111.8, -124), (-113.5, -121), (-104, -120.6), (-97, -117.5), (-95.2, -114)],
    [(-75.2, -128.6), (-73.9, -127.9), (-72.6, -128.3), (-67.7, -132.6), (-67.5, -134), (-68.3, -135.3), (-76.3, -136), (-77.1, -135)],
    [(-78.8, -145), (-78.8, -140.6), (-65, -138.8), (-63, -139.3), (-61.8, -141.2), (-62.3, -150), (-65, -152.6), (-74, -157.5), (-66, -160), (-61, -164.5), (-60, -168), (-60, -177), (-66, -177.5), (-70, -178.8), (-75, -178), (-80, -175.8), (-92, -167), (-98.8, -155.5), (-98, -152), (-90, -146), (-86.5, -145.8), (-83, -148)],
    [(-54.3, -139.6), (-52.5, -138.8), (-44.3, -137.2), (-38, -147.4), (-41, -146.8), (-49.5, -151.8), (-52.5, -152), (-56, -150.4), (-59, -150.8)],
    [(-27.6, -149.5), (-25.5, -146.5), (-22, -145), (-19.5, -145), (-17.5, -146.8), (-12.5, -147.8), (-10.6, -150.2), (-14.4, -160.5), (-14.8, -164.8), (-17, -166.2), (-22, -165), (-23.2, -163), (-25.4, -155), (-27.7, -151.5)],
    [(35.3, -134.5), (24, -141), (20.4, -144.4), (14.3, -157.4), (23.5, -154), (27, -149.5)],
    [(-62.8, -122.3), (-62.4, -124.3), (-61, -125.5), (-49.8, -127.2), (-49.7, -121)],
    [(-32.5, -125), (-33.5, -130), (-25.5, -131.4), (-16, -135.6), (-10, -135.9), (4.5, -131), (7, -128), (7.6, -126.5), (2.6, -127.8), (-9, -130.8), (-24, -130)],
    [(-155, -58), (-135, -57.3), (-128.5, -53.2), (-126.6, -53.1), (-125.2, -54.8), (-123.6, -60), (-131, -65.6), (-136.8, -67.4), (-139.3, -74), (-143, -69), (-149, -65.5)],
    [(-95.6, -86), (-92.5, -84), (-89.5, -84.3), (-88.8, -91.5), (-92, -91), (-95, -88.5)],
    [(-81.5, -97.5), (-82.8, -100), (-82.6, -102.5), (-75, -114.6), (-70, -117), (-64.8, -117.6), (-66, -115.6), (-73.5, -111), (-79.6, -103)],
    [(-146.5, -22), (-144.8, -18.6), (-141.5, -17.2), (-138.2, -18.6), (-136.9, -22), (-137.4, -26), (-139.6, -30.3), (-142.5, -32), (-145.4, -30.6), (-147, -27)],
    [(-137, -8.5), (-133.8, -13.5), (-128, -23.5), (-124.6, -30.3), (-122.5, -31.8), (-118.5, -31.2), (-124.3, -26), (-130, -16)],
    [(-17, -203.5), (-15.8, -201.2), (-13, -199.8), (-10.2, -201.2), (-8, -204.5), (-6.6, -208.5), (-7.3, -212), (-9.5, -214), (-12.5, -214.5), (-15.5, -212.8), (-17.4, -209)],
    [(-55, -205), (-50, -198.5), (-43, -197.8), (-38.2, -201.4), (-37.2, -205), (-38.5, -207.4), (-42, -209.5), (-53, -211)],
    [(110, 52), (106.5, 56), (112, 52.5), (114, 43), (112.4, 42.5)],
    [(113.5, 37.2), (117.5, 35.4), (122.4, 28), (123.2, 18), (118.4, 4), (115.4, 2.2), (113.2, 4.8), (116, 5.5), (119.6, 16.8), (119, 26.5)],
    [(111.5, -4), (114.5, -4.4), (116.2, -7), (118.2, -18), (117.8, -22.5), (113.2, -38), (110, -47), (106, -56.5), (98.2, -65), (94.2, -67.6), (92, -65.6), (95.4, -65.2), (103.4, -56), (99.5, -50), (110.4, -36), (110, -22.5), (115.6, -21.5), (115.6, -10)],
    [(89, -72), (92, -77), (92.2, -83.5), (88.5, -91), (84, -95.6), (79, -95.6), (85.2, -93), (85.4, -87.5), (88.6, -77)],
    [(101, -72.5), (102, -70), (103.8, -69.4), (110.4, -71.5), (110.4, -73.5), (104.8, -91.5), (103.6, -92.8), (102, -91.5)],
    [(-41.5, 110.8), (-44.7, 110.7), (-49, 108.4), (-55.5, 104.7), (-57.9, 102.4), (-58.6, 100.1), (-60, 96.6), (-60.4, 95.4), (-59, 94.7), (-48.8, 104.2), (-42.3, 109.4)],
    [(-121.6, 50.8), (-121.3, 47.5), (-131.8, 36.7), (-151.2, 18.1), (-158, 22.3), (-156.7, 27.8), (-139.8, 41.8)],
    [(-128.9, 26.8), (-139.1, 16.4), (-138.5, 19.2), (-133.4, 24.4)],
    [(-58, 122.6), (-30, 121.2), (-27.5, 130), (-40, 137.5), (-46, 143), (-59, 130)],
    [(-22, 126), (-16, 125), (-6, 132.5), (-8, 134), (-14, 134), (-21, 130.5)],
    [(-3.5, 126.5), (3, 126.5), (14, 131.5), (5, 136), (0, 133)]]      # their kerbs, on the current aerial
BLOCKS = [[(-111, -49.3), (-104.5, -48.8), (-101.5, -52), (-103, -58), (-99, -62), (-96.5, -70), (-93.8, -74.5), (-95, -78), (-98, -78.4), (-105.6, -71.2), (-106, -70), (-110, -64.5), (-111, -61.5)], [(-79.6, -98), (-78.6, -102), (-75.2, -107), (-73.3, -108.8), (-68.5, -107), (-67.5, -103), (-71, -98.5), (-75, -95.5)], [(-65.8, -111.3), (-64.3, -113.6), (-60, -115.2), (-54, -116), (-54, -111), (-57, -107), (-62.5, -107)], [(-13.6, -123), (-15.8, -129.7), (-16.6, -130.2), (-22.2, -128.9), (-23.6, -124), (-21.5, -119.5), (-14.5, -119.5)], [(0.4, -122.5), (2.3, -127.2), (-8.2, -130.3), (-9.6, -129.6), (-10.2, -123), (-9.5, -119.5), (-1, -119.5)], [(107, 35), (110, 36.3), (113.4, 35.9), (118.4, 26.2), (117.2, 24.6), (111.5, 22.2), (106, 23.5)], [(106.5, 20), (113, 19.1), (118.6, 17.3), (119.1, 16), (115.6, 5.4), (113, 5.1), (106.5, 6.5)], [(105.5, -7.6), (110.5, -6.9), (113.6, -7.5), (115.1, -10.5), (115.1, -20.5), (114.2, -21.3), (107.5, -21.6), (102.5, -20.5)], [(94.5, -50.3), (98.4, -49.4), (102.9, -55), (102.3, -57.5), (99, -60.6), (95.2, -64.8), (92, -63.1), (88.5, -60)], [(80, -76.5), (84.5, -74.7), (87.9, -75.3), (88.1, -77), (85.3, -86.5), (84, -87.6), (78, -86.2), (75.5, -83.5)], [(73, -87.2), (75.7, -89.4), (78.9, -94), (78.5, -95.6), (66.6, -99.6), (65.2, -98.4), (62.5, -94.5), (66.5, -90.5)]]      # on the current aerial, their inner sides in under the roof
PLAZA = [[(-125.3, -158.1), (-103, -184.2), (-88, -202), (-80, -207.5), (-70, -213.2), (-60, -217.8), (-45, -222.8), (-33, -226.8), (-20, -233), (-8, -241), (3, -236), (9, -215), (9, -190), (7.1, -173), (3.5, -168), (.2, -163), (.7, -159.7), (3.2, -157.5), (9.9, -160.2), (16.2, -163.6), (26, -164), (33, -157), (40, -146), (44, -134), (46, -126), (62, -121), (62, -112), (40, -112), (0, -120), (-60, -140), (-104, -112), (-121, -108), (-134, -120), (-134, -147)],
    [(-116, 90), (-107, 80), (-60, 90), (-30, 95), (-22, 100), (-15, 110), (-7, 114), (-6, 120.5), (13, 122), (19, 130), (18, 152), (-2, 166), (-32, 158), (-46, 148), (-64, 124), (-72, 116)]]
PATH = [[(-118.9, -158.2), (-111.5, -167.9), (-102.8, -177.8), (-97.5, -184.5), (-83, -201.5)], [(-125.3, -158.1), (-117.4, -167.7), (-109.1, -177.6), (-103, -184.2), (-88.5, -201.5)]]
TANKS = [(-69.6, -112.0, 2.9), (-12.7, -130.8, 3.1), (118.5, 21.0, 3.5), (81.3, -91.0, 3.0)]
def dome():      # the white tent by the south-west gate: dark walls, a tight white skin rising to the middle (aerial)
    p = np.array([(-106.5 + 10. * math.cos(t), -110.2 + 10. * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 41)[:-1]]); c = p.mean(0); prism('dark', c + (p - c) * .93, .03, 3.0); q = np.vstack([p, p[:1]]); R = []
    for t in np.linspace(0, 1, 9): R.append(np.stack([lerp(q[:, 0], c[0], t), np.full(len(q), 3.0 + 3.5 * math.sin(t * math.pi / 2) ** .9), -lerp(q[:, 1], c[1], t)], 1))
    pc('white', grid(np.stack(R, 1)).reshape(-1, 3, 3))
def ground():
    for c, x0, x1, z0, z1 in HOLES: pc(c, quad([x0, -.17, z0], [x1, -.17, z0], [x1, -.17, z1], [x0, -.17, z1]))
    a, b = (np.array(q, float) for q in PATH); f = lambda p, y: np.stack([p[:, 0], np.full(len(p), y), -p[:, 1]], 1); pc('conc', grid(np.stack([f(b, .22), f(a, .02)], 1)).reshape(-1, 3, 3), grid(np.stack([f(a, -.06), f(a, .02)], 1)).reshape(-1, 3, 3))
    fence(PATH[0], 1.1, None); fence([(-114.5, -122.5), (-116.7, -127), (-110.6, -134.6), (-104.6, -142.6), (-98.3, -150)], 2.3)
    for i in ISLES: island(i)
    from polish_land import BEDS
    for (_, p), y in zip(BEDS, (.15, .13, .28, .14, .19, .09)): island([(x, -z) for x, z in p], y)      # the beds in the west's asphalt, traced on the aerial
    a, b = np.array([-65.2, .06, -90.2]), np.array([-62.9, .06, -88.1]); o = np.array([-.66, 0, .75]) * .6; pc('fyel', quad(a, b, b + o, a + o))      # the yellow strip across the ramp's foot (aerial)
    # the club's shed on the big bed: dark walls, a pale roof of two slopes; the black gate houses at the west gates; the advertising screen's frame (aerial)
    A_, B_, C_, D_ = (np.array([x, 0, -n]) for x, n in ((-74.6, -143.0), (-66.2, -153.0), (-78.7, -161.8), (-85.2, -150.9))); m0, m1 = (A_ + B_) / 2, (C_ + D_) / 2; u = lambda p, y: p + [0, y, 0]
    prism('dark', [(p[0], -p[2]) for p in (lerp(A_, m0, .04), lerp(B_, m0, .04), lerp(C_, m1, .04), lerp(D_, m1, .04))], .0, 4.2); pc('clubr', quad(u(A_, 4.2), u(D_, 4.2), u(m1, 5.5), u(m0, 5.5)), quad(u(B_, 4.2), u(C_, 4.2), u(m1, 5.5), u(m0, 5.5))); pc('dark', np.stack([[u(A_, 4.2), u(B_, 4.2), u(m0, 5.5)], [u(C_, 4.2), u(D_, 4.2), u(m1, 5.5)]]))
    for c in ([(-170.2, -3.0), (-158, -17.0), (-164.8, -22.7), (-176.8, -9.2)], [(-158.2, -33.4), (-159.2, -60), (-170, -60), (-169, -33.5)], [(-41.0, -168.5), (-41.2, -178.8), (-59.6, -178.8), (-59.8, -168.5)]): gatehouse(c)
    a, b = np.array([-109.2, 0, 134.6]), np.array([-103.9, 0, 141.4]); e = (b - a) / np.linalg.norm(b - a); pc('black', box((a + b) / 2 + [0, 6.2, 0], (b - a) / 2, [0, 3.2, 0], np.array([-e[2], 0, e[0]]) * .35), *[beam(p, p + [0, 3.2, 0], .5) for p in (lerp(a, b, .2), lerp(a, b, .8))])
    # the raised way in at the west: a low concrete terrace along the club block's foot, steps at its south end, a ramp of two legs with rails, and the little gate box across the road (both aerials)
    from shapely.geometry import Polygon
    d_ = np.array([.6986, .7155]); o_ = np.array([-.7155, .6986]); A0 = np.array([-112.3, 41.4]); B_ = lambda u, v: A0 + d_ * u + o_ * v; tr = Polygon([(-118.6, 37.7), (-97.2, 59.5), (-93.4, 55.6), (-114.7, 33.9)]).difference(Polygon([B_(-.0, -.02), B_(8.84, -.02), B_(8.84, 6), B_(-.0, 6)]))
    prism('conc', np.array(tr.exterior.coords)[:-1], 0, .9, 'pave'); flight((-118.6, 37.7), (-115.4, 34.6), (-119.9, 36.4), (-116.7, 33.3), .9)
    ramp([B_(0, 2.15), B_(7.2, 2.15)], [B_(0, 0), B_(7.2, 0)], .9, .45); ramp([B_(7.2, 4.4), B_(0, 4.4)], [B_(7.2, 2.25), B_(0, 2.25)], .45, .04); prism('conc', [B_(7.2, 0), B_(8.84, 0), B_(8.84, 4.4), B_(7.2, 4.4)], 0, .45, 'pave')
    def rail(L, y):
        L = np.array([[p[0], y, -p[1]] for p in L]); pc('steel', pipe(L + [0, 1., 0], .03, 5), pipe(L + [0, .55, 0], .022, 4), *[beam(lerp(a, b, t), lerp(a, b, t) + [0, 1., 0], .045) for a, b in zip(L, L[1:]) for t in np.linspace(0, 1, max(2, int(round(np.linalg.norm(b - a) / 2.1)) + 1))])
    rail([(-118.5, 37.7), B_(-.1, 1.85)], .9); rail([B_(8.95, -.1), B_(8.95, 1.85), (-97.2, 59.4), (-95.6, 57.8)], .9); rail([B_(7.2, 4.35), B_(8.78, 4.35), B_(8.78, 0)], .45)
    h = [(-127.6, 54.7), (-126.1, 53.2), (-121.2, 57.6), (-122.8, 59.2)]; prism('pole', h, 0, 2.7, 'groof'); hc = np.mean(h, 0); prism('dark', [tuple(hc + (np.array(p) - hc) * 1.004) for p in h], 1.0, 2.1)
    # the cars parked beside the members' gate, on the current aerial
    for x, n in ((-95.5, 88.2), (-92.2, 90.0), (-89.1, 92.3), (-104.6, 71.6), (-103.3, 74.5), (-101.0, 76.9), (-98.7, 78.9)): car(x, n, -40)
    # the staff carport by the west stand, open under a thin dark roof with round corners, and the small white shed at the north-west lot (aerial)
    from shapely.geometry import Polygon
    c = np.array([(-118.6, 71.2), (-111.9, 64.5), (-104.6, 71.6), (-111.3, 78.3)]); r_ = np.array(Polygon(c).buffer(-1.5).buffer(1.5, quad_segs=4).exterior.coords)[:-1]; prism('dark', r_, 2.75, 3.05, 'groof'); pc('pave', beam(np.array([-115.0, 3.09, -68.2]), np.array([-108.2, 3.09, -74.8]), .3, .06)); q = lambda s, t: lerp(lerp(c[0], c[1], s), lerp(c[3], c[2], s), t)
    for s_ in (.06, .5, .94):
        for t_ in (.12, .88): x, n = q(s_, t_); pc('steeld', beam(np.array([x, -.03, -n]), np.array([x, 2.8, -n]), .14))
    for s_ in (.17, .38, .62, .83): car(*q(s_, .5), -44.2 + 180)
    c = np.array([-28.2, 0, -133.2]); u = np.array([.96, 0, -.28]) * 3.8; v = np.array([.28, 0, .96]) * 3.3; g = lambda a, b, y: c + u * a + v * b + [0, y, 0]
    prism('white', [(p[0], -p[2]) for p in (g(-1, -1, 0), g(1, -1, 0), g(1, 1, 0), g(-1, 1, 0))], 0, 2.7, 'white'); pc('white', *[quad(g(-1.05, b * 1.05, 2.66), g(1.05, b * 1.05, 2.66), g(1.05, 0, 3.6), g(-1.05, 0, 3.6)) for b in (-1, 1)], *[np.stack([[g(a, -1, 2.7), g(a, 1, 2.7), g(a, 0, 3.6)]]) for a in (-1, 1)])
    for x, z in G['towers']: pc('conc', tube([x, 0, z], [x, .5, z], 2.5, None, 20)); prism(None, [(x + 2.5 * math.cos(t), -z + 2.5 * math.sin(t)) for t in np.linspace(0, 6.283, 21)[:-1]], 0, .5, 'conc')
    for b in BLOCKS: block(b, 5.0)
    for x, z, r in TANKS: tank(x, z, r, 7.2)
    dome()
    # steps and ramps up to the concourse in the south-west (aerial)
    PLAIN[0] += 1; e_ = {a: tuple((P(a, float(CE(a)) - .05, 0) * [1, 1, -1])[[0, 2]]) for a in (201.1, 202.75, 202.85, 204.35, 226.4, 230.8, 247.8, 250.4)}; PLAIN[0] -= 1; e = lambda a: e_[a]; 
    flight(e(201.1), e(202.75), (-104.7, -40.0), (-104.4, -42.3), FL); ramp([e(202.85), (-105.5, -43.0), (-110.0, -45.2), (-112.9, -48.2), (-114.4, -52.5), (-114.2, -66.0), (-112.3, -70.2), (-101.0, -80.2)], [e(204.35), (-104.5, -45.3), (-108.0, -47.0), (-110.6, -49.6), (-112.0, -53.0), (-111.9, -65.4), (-110.4, -68.6), (-99.3, -78.5)], FL)
    a0, a1 = e(226.4), e(230.8); flight(a0, a1, (-84.4, -86.6), (-80.2, -91.6), FL)
    ramp([e(247.8), (-51.6, -117.2), (-63.0, -118.2)], [e(250.4), (-50.2, -121.0), (-62.7, -122.4)], FL)
    gate1()
def fence(L, h=2.3, mesh='pf_wire', gates=False):      # steel posts and rails with see-through wire, plan points (x, north); gates: two framed leaves a bay and a thin bollard before each (photo 18)
    for (x0, n0), (x1, n1) in zip(L, L[1:]):
        a, b = np.array([x0, -.03, -n0]), np.array([x1, -.03, -n1]); L_ = np.linalg.norm(b - a); k = max(1, int(round(L_ / 2.45))); up = np.array([0, h, 0]); T = (b - a) / L_; o = np.cross([0, 1, 0], T); o = o if o @ a > 0 else -o
        pc('steel', *[beam(lerp(a, b, t), lerp(a, b, t) + up, .10 if gates else .06) for t in np.linspace(0, 1, k + 1)], beam(a + up, b + up, .10 if gates else .05), beam(a + up * .5, b + up * .5, .05), beam(a + up * .05, b + up * .05, .05))
        if gates: 
            for j in range(k):
                c = lerp(a, b, (j + .5) / k); w2 = L_ / k / 2; pc('steel', *[beam(c + T * s, c + T * s + up * .97, .05) for s in (-w2 + .1, -.04, .04, w2 - .1)], beam(c - T * (w2 - .1) + up * .95, c + T * (w2 - .1) + up * .95, .05), tube(c + o * 1.0, c + o * 1.0 + [0, 1.05, 0], .045, None, 7))
        if mesh: put(mesh, quad(a, b, b + up, a + up), np.array([[(0, 0), (L_ * 2, 0), (L_ * 2, h * 2)], [(0, 0), (L_ * 2, h * 2), (0, h * 2)]]))
def gatehouse(c, y=3.05):      # the west and south gates: a thin black roof with round corners over a pale ribbed room at each end, shutters between (aerial, photo 18)
    from shapely.geometry import Polygon
    c = np.array(c, float); p = np.array(Polygon(c).buffer(-1.4).buffer(1.4, quad_segs=3).simplify(.03).exterior.coords)[:-1]; prism('black', p, y, y + .4, 'groof'); prism(None, p, 0, y, 'dark')
    if np.linalg.norm(c[1] - c[0]) < np.linalg.norm(c[2] - c[1]): c = np.roll(c, -1, 0)
    q = lambda s, t: tuple(lerp(lerp(c[0], c[1], s), lerp(c[3], c[2], s), t))
    r0, r1 = (np.array([v[0], y + .44, -v[1]]) for v in (q(.05, .5), q(.95, .5))); pc('pave', beam(r0, r1, .3, .06))
    for s0, s1 in ((.07, .3), (.72, .93)):
        r = np.array(Polygon([q(s0, .2), q(s1, .2), q(s1, .8), q(s0, .8)]).buffer(-.7).buffer(.7, quad_segs=3).exterior.coords); f = lambda yy: np.stack([r[:, 0], np.full(len(r), yy), -r[:, 1]], 1); pc('corr', grid(np.stack([f(-.04), f(y)], 1)).reshape(-1, 3, 3)); o = np.array(Polygon(r).buffer(.02).exterior.coords)
        for yy in np.arange(.3, y - .1, .32): pc('corrd', grid(np.stack([np.stack([o[:, 0], np.full(len(o), z), -o[:, 1]], 1) for z in (yy, yy + .07)], 1)).reshape(-1, 3, 3))
    for t in (.22, .78): a, b = (np.array([*q(s, t)]) for s in (.3, .72)); pc('steel', quad([a[0], -.04, -a[1]], [b[0], -.04, -b[1]], [b[0], y, -b[1]], [a[0], y, -a[1]]))
CARS = []
def car(x, n, turn):      # a plain parked car: body, cabin with dark glass, wheels
    CARS.append((x, n))
    t = math.radians(turn); f, r = np.array([math.cos(t), 0, -math.sin(t)]), np.array([math.sin(t), 0, math.cos(t)]); c = np.array([x, .05, -n]); col = ('white', 'pole', 'steel', 'steeld', 'dark', 'black', 'navy', 'redd', 'red')[int(RNG.choice(9, p=[.3, .1, .16, .1, .1, .1, .05, .05, .04]))]
    g = lambda a, b, y: c + f * a + r * b + [0, y, 0]; pc(col, box(c + [0, .58, 0], f * 2.2, [0, .27, 0], r * .88))
    lo = [g(-2.0, -.8, .85), g(-2.0, .8, .85), g(1.15, .8, .85), g(1.15, -.8, .85)]; hi = [g(-1.5, -.66, 1.42), g(-1.5, .66, 1.42), g(.3, .66, 1.42), g(.3, -.66, 1.42)]; pc(col, quad(*hi)); pc('ink', *[quad(lo[k], lo[(k + 1) % 4], hi[(k + 1) % 4], hi[k]) for k in range(4)])
    pc('black', *[box(g(a, b, .3), f * .32, [0, .3, 0], r * .1) for a in (-1.35, 1.4) for b in (-.82, .82)])
def gate1():      # photo 18: corrugated house with curved corners, thin black canopy, two roller shutters, the red GATE 1 on the canopy
    c = np.array([-22.92, 0, 185.3]); e = np.array([.9507, 0, .3102]); SC1 = .777; e /= np.linalg.norm(e); o = np.array([-e[2], 0, e[0]]); o = o if o @ c > 0 else -o; X = lambda u, y, f: c + (e * u + [0, y, 0] + o * f) * SC1
    bx1 = lambda p, a, b, c_: box(p, np.asarray(a) * SC1, np.asarray(b, float) * SC1, np.asarray(c_) * SC1); fence([(-41.0, -174.0), (-31.2, -177.0)], gates=True); fence([(-11.4, -183.3), (0, -184.1), (10.8, -184.8)], gates=True)
    def rr(u0, u1, f0, f1, r, n=5): 
        q = []
        for cu, cf, a0 in ((u1 - r, f1 - r, 0), (u0 + r, f1 - r, 90), (u0 + r, f0 + r, 180), (u1 - r, f0 + r, 270)): q += [(cu + r * math.cos(math.radians(a0 + 90 * k / n)), cf + r * math.sin(math.radians(a0 + 90 * k / n))) for k in range(n + 1)]
        return q + q[:1]
    def wall(q, y0, y1, col): pc(col, grid(np.stack([np.stack([X(u, y, f) for u, f in q]) for y in (y0, y1)], 1)).reshape(-1, 3, 3))
    def cap(q, y, col): poly(col, [X(u, y, f) for u, f in q[:-1]])
    for u0, u1 in ((-10.4, -8.6), (6.5, 12.2)):
        q = rr(u0, u1, -5.5, 0, .85); wall(q, .03, 4.4, 'corr')
        for y in np.arange(.4, 4.3, .4): wall([(u * 1.0 + (.02 if u > (u0 + u1) / 2 else -.02), f + (.02 if f > -2.7 else -.02)) for u, f in q], y, y + .08, 'corrd')
    q = rr(-12.4, 13.6, -10.5, 2.4, 1.8); wall(q, 4.45, 4.95, 'black'); cap(q, 4.95, 'groof'); cap(q, 4.45, 'dark'); pc('pave', beam(X(-11.4, 4.98, -4.05), X(12.6, 4.98, -4.05), .3, .05))
    pc('corr', bx1(X(-.9, 3.85, -.45), e * 7.0, [0, .6, 0], o * .1), bx1(X(-1.52, 1.65, -.45), e * .3, [0, 1.65, 0], o * .14))
    for u0, u1 in ((-8.5, -1.85), (-1.2, 6.4)):
        for y in np.arange(.1, 3.2, .14): pc('steel', quad(X(u0, y, -.42), X(u1, y, -.42), X(u1, y + .1, -.40), X(u0, y + .1, -.40)))
        put('pf_glass', quad(X(u0, .03, -.5), X(u1, .03, -.5), X(u1, 3.3, -.5), X(u0, 3.3, -.5)))
    pc('black', bx1(X(-1.0, 3.85, -.28), e * 3.35, [0, .62, 0], o * .06))
    one = [(7.0, 3.3), (8.0, 4.25), (8.9, 4.25), (8.9, .05), (7.9, .05), (7.9, 3.0), (7.55, 2.7)]; ear = [(0, 1, 5), (0, 5, 6), (1, 2, 5), (2, 3, 4), (2, 4, 5)]; v = [X(u, y, .05) for u, y in one]; pc('black', np.array([[v[i], v[j], v[k]] for i, j, k in ear]))
    pc('black', bx1(X(9.9, 1.75, .02), e * .6, [0, 1.0, 0], o * .05)); pc('fblu', bx1(X(9.9, 3.1, .02), e * .7, [0, .4, 0], o * .05))
    f = ImageFont.truetype('C:/Windows/Fonts/ariblk.ttf', 60)       # GATE 1 as standing letters cut from the font's shape
    def letters(txt, h, u0, y0, th=.12, f=1.4):
        ff = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 64); b = ff.getbbox(txt); im = Image.new('L', (b[2] - b[0] + 2, b[3] - b[1] + 2)); ImageDraw.Draw(im).text((1 - b[0], 1 - b[1]), txt, font=ff, fill=255); a = np.asarray(im) > 110; k = h / a.shape[0]; bx = []
        for r in range(0, a.shape[0], 3):
            row = a[min(r + 1, a.shape[0] - 1)]; e_ = np.flatnonzero(np.diff(np.r_[0, row.astype(int), 0]))
            for l, m in zip(e_[::2], e_[1::2]): bx.append(bx1(X(u0 + (l + m) / 2 * k, y0 + h - (r + 1.5) * k, f), e * (m - l) / 2 * k, [0, 1.5 * k, 0], o * th))
        pc('fred', *bx); return a.shape[1] * k
    letters('GATE', .78, -4.7, 4.95); letters('1', 1.7, -1.6, 4.5, f=2.5)

# ------------------------------------------------------------------------------------------------ paints and what stays of the base
def sign_tex():
    im = Image.new('RGB', (1024, 1024), (30, 32, 88)); d = ImageDraw.Draw(im); F = lambda s, n='seguisb': ImageFont.truetype('C:/Windows/Fonts/%s.ttf' % n, s)
    # the title strip (photo 14): the mark and one line of white letters on navy. The strip is 32 m by 3.3 m on 1024 x 200 px: the letters are drawn wide for it
    t = Image.new('RGB', (1960, 200), (30, 32, 88)); q = ImageDraw.Draw(t); l = Image.new('RGBA', (2400, 260), (0, 0, 0, 0)); ld = ImageDraw.Draw(l); x = 10
    for ch, gap in [(c, 0) for c in 'People'] + [('F', 6)] + [(c, 0) for c in 'irst'] + [('S', 6)] + [(c, 0) for c in 'tadium']: x += gap; ld.text((x, 10), ch, font=F(150, 'segoeuib'), fill=(246, 248, 252, 255)); x += F(150, 'segoeuib').getlength(ch) - 7
    l = l.crop(l.getbbox()).resize((1172, 148), Image.LANCZOS); t.paste(l, (500, 34), l); q.rounded_rectangle((352, 84, 384, 168), 10, fill=(110, 176, 204)); q.rectangle((352, 40, 384, 66), fill=(84, 104, 196)); q.pieslice((352, 34, 458, 140), -90, 90, fill=(110, 190, 218)); im.paste(t.resize((1024, 200), Image.LANCZOS), (0, 0))
    # side panel: orange, the SIXT name top and bottom, small line between (photo 14)
    d.rectangle((0, 200, 219, 639), fill=(208, 96, 62)); s = Image.new('RGBA', (400, 150), (0, 0, 0, 0)); q = ImageDraw.Draw(s); q.text((10, 0), 'SIXT', font=F(120, 'ariblk'), fill=(24, 16, 16, 255)); q.polygon([(70, 34), (190, 14), (230, 26), (130, 46)], fill=(244, 236, 230, 255)); s = s.crop(s.getbbox()).resize((176, 62), Image.LANCZOS)
    for y in (216, 560): im.paste(s, (22, y), s)
    d.text((44, 410), 'CAR AND', font=F(26, 'arialbd'), fill=(60, 24, 18)); d.text((26, 438), 'TRUCK RENTAL', font=F(22, 'arialbd'), fill=(60, 24, 18))
    d.rectangle((240, 210, 1023, 419), fill=(66, 168, 146)); d.text((420, 226), 'HARBOUR TOWN', font=F(74, 'arialbd'), fill=(236, 246, 240)); d.text((424, 322), 'OUTLET SHOPPING', font=F(58, 'arial'), fill=(236, 246, 240)); d.rectangle((280, 240, 300, 390), fill=(236, 246, 240)); d.rectangle((370, 240, 390, 390), fill=(236, 246, 240)); d.rectangle((300, 305, 370, 325), fill=(236, 246, 240))
    t = Image.new('RGB', (512, 120), PAL['cream']); q = ImageDraw.Draw(t); q.text((26, 26), 'MARLIN BAR', font=F(62, 'ariblk'), fill=(30, 28, 28)); t = t.transform((512, 120), Image.AFFINE, (1, .22, -13, 0, 1, 0), fillcolor=PAL['cream']); im.paste(t, (0, 640))
    d.rectangle((0, 768, 511, 859), fill=(48, 50, 56)); d.text((14, 772), 'Zambrero', font=F(76, 'segoeuib'), fill=(52, 196, 104)); d.polygon([(420, 846), (450, 790), (470, 780), (452, 846)], fill=(236, 238, 238))
    d.rectangle((0, 870, 1023, 930), fill=(208, 96, 62)); [d.text((x, 874), 'CAR & TRUCK RENTAL', font=F(44, 'arialbd'), fill=(60, 24, 18)) for x in (40, 550)]
    return png(im)
def sign2_tex():       # the boards' lettering, redrawn from photos 13, 14, 16 (2026)
    im = Image.new('RGB', (1024, 1024), (40, 40, 84)); F = lambda s, n='segoeuib': ImageFont.truetype('C:/Windows/Fonts/%s.ttf' % n, s)
    def cellim(n): x0, x1, y0, y1 = CELL[n]; return Image.new('RGB', ((x1 - x0) * 2, (y1 - y0) * 2)), (x0, y0, x1 - x0, y1 - y0)
    def done(t, b): im.paste(t.resize(b[2:], Image.LANCZOS), b[:2])
    def fit(t, txt, font, box_, col):     # the words stretched to the width and height the photo gives them
        b = font.getbbox(txt); l = Image.new('L', (b[2] - b[0] + 4, b[3] - b[1] + 4)); ImageDraw.Draw(l).text((2 - b[0], 2 - b[1]), txt, font=font, fill=255); l = l.resize((box_[2] - box_[0], box_[3] - box_[1]), Image.LANCZOS); t.paste(Image.new('RGB', l.size, col), box_[:2], l)
    def mark(d, x, y, s, a=(116, 196, 224), b=(170, 206, 232)): d.rounded_rectangle((x, y + s * .42, x + s * .24, y + s), int(s * .08), fill=a); d.ellipse((x, y + s * .02, x + s * .24, y + s * .26), fill=b); d.pieslice((x - s * .2, y, x + s * .8, y + s * .84), -90, 90, fill=a); d.pieslice((x + s * .16, y + s * .24, x + s * .5, y + s * .6), -90, 90, fill=(40, 40, 84))
    t, b = cellim('host'); d = ImageDraw.Draw(t); d.rectangle((0, 0, *t.size), fill=(36, 48, 96)); fit(t, 'HOSTPLUS', F(120, 'arialbd'), (304, 36, 880, 108), (246, 248, 252))
    d.rectangle((108, 34, 140, 110), fill=(246, 248, 252)); d.polygon([(140, 72), (178, 34), (214, 34), (176, 72), (214, 110), (178, 110)], fill=(246, 248, 252)); [d.ellipse((x, y, x + 30, y + 30), fill=(246, 248, 252)) for x in (236,) for y in (34, 80)]
    d.rectangle((960, 14, 1056, 130), fill=(84, 178, 214)); d.polygon([(1008, 26), (1036, 54), (1008, 82), (980, 54)], outline=(236, 246, 250), width=8); d.rectangle((976, 96, 1040, 112), fill=(236, 246, 250)); done(t, b)
    t, b = cellim('gc'); w_, h_ = t.size; g = np.linspace(0, 1, h_)[:, None, None]; t = Image.fromarray(np.broadcast_to((np.array([176, 204, 236]) * (1 - g) + np.array([240, 196, 220]) * g), (h_, w_, 3)).astype('uint8').copy()); fit(t, 'GoldCoaster', F(130, 'seguisb'), (60, 28, 770, 118), (40, 44, 60)); done(t, b)
    t, b = cellim('sixt'); d = ImageDraw.Draw(t); d.rectangle((0, 0, *t.size), fill=(232, 100, 78)); fit(t, 'CAR & TRUCK RENTAL', F(110, 'arialbd'), (520, 40, 1530, 104), (52, 26, 24))
    for x in (90, 1650): fit(t, 'SIXT', F(120, 'ariblk'), (x, 30, x + 290, 116), (26, 16, 16)); d.polygon([(x + 60, 34), (x + 180, 16), (x + 216, 26), (x + 112, 46)], fill=(248, 236, 230))
    done(t, b)
    t, b = cellim('mac'); w_, h_ = t.size; g = np.linspace(0, 1, h_)[:, None, None]; t = Image.fromarray(np.broadcast_to((np.array([150, 224, 150]) * (1 - g) + np.array([84, 206, 214]) * g), (h_, w_, 3)).astype('uint8').copy()); fit(t, 'DISCOVERMACKAY.COM.AU', F(100, 'segoeui'), (36, 42, 828, 104), (38, 120, 128)); done(t, b)
    t, b = cellim('hsign'); d = ImageDraw.Draw(t); d.rectangle((0, 0, *t.size), fill=(26, 34, 70)); [d.rectangle((x, 8, x + w - 6, 103), fill=(110, 190, 232)) for x0 in (8, 780) for x, w in ((x0, 112), (x0 + 118, 100), (x0 + 224, 60))]; fit(t, 'PeopleFirstStadium', F(100), (330, 26, 750, 86), (246, 248, 252)); done(t, b)
    for nm, m_, a_, b_ in (('bank2', (150, 48, 84), (256, 44, 452, 96), (256, 104, 336, 146)), ('door', (34, 58, 92), (112, 46, 322, 104), (112, 112, 206, 158))):
        t, b = cellim(nm); d = ImageDraw.Draw(t); d.rectangle((0, 0, *t.size), fill=(42, 42, 88)); mark(d, *m_); fit(t, 'PeopleFirst', F(140), a_, (246, 248, 252)); fit(t, 'Bank', F(140), b_, (246, 248, 252))
        if nm == 'bank2': [d.arc((cx - 40, cy - 40, cx + 40, cy + 40), s0, s0 + 90, fill=(110, 122, 170), width=9) for cx, cy, s0 in ((20, 60, 0), (100, 60, 90), (20, 130, 270), (100, 130, 180))]
        done(t, b)
    t, b = cellim('panel'); d = ImageDraw.Draw(t); d.rectangle((0, 0, *t.size), fill=(42, 42, 88)); l = Image.new('RGB', (240, 300), (42, 42, 88)); mark(ImageDraw.Draw(l), 0, 0, 300); t.paste(l.resize((136, 300), Image.LANCZOS), (62, 178)); fit(t, 'PeopleFirst', F(140), (232, 184, 830, 318), (246, 248, 252)); fit(t, 'Stadium', F(140), (240, 366, 672, 486), (246, 248, 252)); done(t, b)      # photo 14 at full size
    return png(im)
def ledw_tex():
    im = Image.new('RGB', (64, 64), (196, 200, 203)); d = ImageDraw.Draw(im)
    for x in range(0, 64, 8): d.rectangle((x, 0, x + 1, 63), fill=(168, 172, 176))
    d.rectangle((0, 0, 63, 3), fill=(150, 154, 158)); d.rectangle((0, 60, 63, 63), fill=(150, 154, 158)); return png(im)
PAINT = {
    'pf_paint': lambda k: k.paint('pf_paint', rough=.72, tex=pal_png()), 'pf_led': lambda k: k.paint('pf_led', rough=.7, tex=pal_png(), col=(222, 222, 222)), 'pf_membrane': lambda k: k.paint('pf_membrane', (238, 238, 234), rough=.8),
    'pf_soffit': lambda k: k.paint('pf_soffit', (232, 227, 214), rough=.85, em=.14), 'pf_band': lambda k: k.paint('pf_band', rough=.55, tex=band_tex(), cut=True), 'pf_ledw': lambda k: k.paint('pf_ledw', rough=.55, tex=ledw_tex()), 'pf_mesh': lambda k: k.paint('pf_mesh', rough=.6, metal=.3, tex=mesh_tex(), alpha=1.0),
    'pf_wire': lambda k: k.paint('pf_wire', rough=.5, metal=.4, tex=wire_tex(), alpha=1.0), 'pf_screen': lambda k: k.paint('pf_screen', (236, 238, 234), rough=.5, alpha=.6), 'pf_glass': lambda k: k.paint('pf_glass', (32, 40, 46), rough=.14, metal=.2), 'pf_lamp': lambda k: k.paint('pf_lamp', (250, 250, 244), rough=.3, em=.9),
    'pf_sign2': lambda k: k.paint('pf_sign2', rough=.7, tex=sign2_tex(), col=(215, 215, 215)), 'pf_sign': lambda k: k.paint('pf_sign', rough=.5, tex=sign_tex(), em=.12), 'lamps': lambda k: [m.update(name='lamps_old') for m in k.j['materials'] if m['name'] == 'lamps'] + [k.paint('lamps', (232, 236, 238), rough=.4)], 'scorefront': lambda k: k.paint('scorefront', (22, 25, 33), rough=.4), 'pfsign': lambda k: None}
TDIR = dict(A=(.61, .79), B=(.39, -.92), C=(.80, -.60), D=(-.95, .30), E=(-.35, .94), F=(-.66, -.76))       # along each head, (x, z), from the base's lamps
def towers():        # six the same: white tapered pole, a head of five decks leaning to the field, lamps on the top two (photos 13, 18, 83, 88)
    PT, HH, HW, LEAN, DP = 54.5, 10.6, 6.9, 4.0, 2.5
    for (x, z), nm in zip(G['towers'], 'ABCDEF'):
        c = np.array([x, 0., z]); e = np.array([TDIR[nm][0], 0, TDIR[nm][1]]); e /= np.linalg.norm(e); n = np.array([-e[2], 0, e[0]]); n = n if n @ c < 0 else -n; up = np.array([0, 1., 0])
        pc('pole', tube(c, c + up * PT, 2.1, 1.08, 20), tube(c + up * (PT - .3), c + up * PT, 1.25, 1.25, 16)); prism(None, [(x + 1.25 * math.cos(t), -z + 1.25 * math.sin(t)) for t in np.linspace(0, 6.283, 17)[:-1]], 0, PT, 'pole')
        half = lambda t: HW * np.interp(t, [0, .48, 1], [.74, 1, 1]); Fp = lambda u, t, b=0.: c + up * (PT + .35 + HH * t) + n * (1.7 + LEAN * t - b) + e * u * half(t)      # u -1..1 along, t 0 bottom to 1 top, b back from the face
        T5 = (0., .25, .49, .75, 1.); g = lambda a, b, w=.13: pc('steelt', beam(a, b, w)); gg = .10
        for t in T5:
            for b in (0., DP): g(Fp(-1, t, b), Fp(1, t, b), .16)
            for u in (-1, -gg, gg, 1): g(Fp(u, t, 0), Fp(u, t, DP))
            for u in (-.55, .55): g(Fp(u, t, 0), Fp(u, t, DP), .09)
            pc('steelt', quad(Fp(-1, t, DP - .1), Fp(1, t, DP - .1), Fp(1, t, DP - .9), Fp(-1, t, DP - .9)))        # the walkway
            for h in (.55, 1.1): pc('steelt', pipe(np.stack([Fp(-1, t, .9), Fp(-1, t, DP), Fp(1, t, DP), Fp(1, t, .9)]) + up * h, .035, 4))
            for u in np.linspace(-1, 1, 8): g(Fp(u, t, DP), Fp(u, t, DP) + up * 1.1, .06)
        for a, b in zip(T5, T5[1:]):
            for u in (-1, -gg, gg, 1): g(Fp(u, a), Fp(u, b), .15 if abs(u) == 1 else .11)
            for u in (-gg, gg): g(Fp(u, a, DP), Fp(u, b, DP), .2); g(Fp(u, a, DP), Fp(u, b, 0), .1)
            for u in (-1, 1): g(Fp(u, a, DP), Fp(u, b, 0), .09)
            for k in range(1, 4): t = a + (b - a) * k / 4; g(Fp(-1 if b < .6 else -gg, t), Fp(1 if b < .6 else gg, t), .06)
            if b < .6:
                for s in (-1, 1): g(Fp(s * gg, a), Fp(s, b), .08); g(Fp(s * .55, a), Fp(s * .55, b), .08)
        for s in (-1, 1): g(c + up * PT + e * s * .9, Fp(s * .5, 0, DP / 2), .2)
        fn = np.cross(e, Fp(0, 1) - Fp(0, 0)); fn /= np.linalg.norm(fn); fn = fn if fn @ n > 0 else -fn; dn = n * .86 - up * .5; dn /= np.linalg.norm(dn); v = np.cross(e, dn); v = v if v[1] > 0 else -v
        for t, m in ((.955, 5), (.865, 5), (.70, 5), (.61, 5), (.44, 3)):       # rows of round floodlights either side of the ladder
            for s in (-1, 1):
                for k in range(m):
                    p = Fp(s * (.20 + .175 * (k + (.5 if m == 3 else 0))), t) + n * .32; r = np.array([p + (e * math.cos(q) + v * math.sin(q)) * .36 for q in np.linspace(0, 2 * math.pi, 9)]); bk_ = p - dn * .42
                    put('lamps', np.stack([np.stack([p, r[i], r[i + 1]]) for i in range(8)])); pc('steeld', np.stack([np.stack([bk_, r[i + 1], r[i]]) - dn * .02 for i in range(8)]))
GONE = [(-121, -101, 63, 82), (-30, -20, 130, 141), (46, 62, 82, 98), (-179, -156, -23, 0), (-173, -156, -60, -31), (-87, -64, -164, -141), (-63, -39, -180, -165), (-34, -9, -191, -173), (-90, -68, -160, -138)]        # x, north boxes: rebuilt above from the aerial and photo 18
inbox = lambda c: np.any([(c[:, 0] > a) & (c[:, 0] < b) & (-c[:, 2] > n0) & (-c[:, 2] < n1) for a, b, n0, n1 in GONE], axis=0)
NETS = [(-20, 173), (0, 152.5), (-19, 134), (-30, 128), (-32, 122), (-57, 123), (-61, 130.5)]      # the lawn and practice nets north of the ground (current aerial): no parking there
def round_cars(K):     # the parked cars of the surrounds had been thinned down to bent wedges: each is a car again, in its own place, row and colour
    p = K.find('bg_cars')[0]; V = p.V.reshape(-1, 3); u, inv = np.unique(V.round(2), axis=0, return_inverse=True); T = inv.reshape(-1, 3); lab = np.arange(len(u))
    while True:
        m = lab[T].min(1); new = lab.copy()
        for k in range(3): np.minimum.at(new, T[:, k], m)
        if (new == lab).all(): break
        lab = new
    C = p.C if hasattr(p, 'C') else K.acc(p.src['attributes']['COLOR_0'])[p.T.ravel()].astype(float)[:, :3] / 65535; tl = lab[T[:, 0]]; L = []
    for q in np.unique(tl):
        h = V.reshape(-1, 3, 3)[tl == q].reshape(-1, 3); c = C.reshape(-1, 3, 3)[tl == q].reshape(-1, 3).mean(0); xz = h[:, [0, 2]]; best = None
        for t in np.radians(np.arange(0, 90, 2.)):
            R = np.array([[math.cos(t), math.sin(t)], [-math.sin(t), math.cos(t)]]); w = xz @ R.T; lo, hi = w.min(0), w.max(0); a = np.prod(hi - lo)
            if best is None or a < best[0]: best = (a, t + (0 if hi[0] - lo[0] > hi[1] - lo[1] else math.pi / 2), (lo + hi) / 2 @ R)
        L.append((*best[2], h[:, 1].min(), best[1], *c))
    L = np.array(L); own = np.array(CARS) * [1, -1]; L = L[np.linalg.norm(L[:, None, :2] - own[None], axis=2).min(1) > 4.6]; from shapely.geometry import Polygon; from shapely import contains_xy; L = L[~contains_xy(Polygon(NETS), L[:, 0], -L[:, 1])]; R_ = np.random.default_rng(5); O = [[], []]
    print('cars of the surrounds', len(L)); p.keep[:] = False
    for i, (x, z, y, t, *c) in enumerate(L):
        nb = np.hypot(L[:, 0] - x, L[:, 1] - z) < 14; d2 = np.exp(2j * L[nb, 3]); t = np.angle(d2[np.argmax([np.cos(np.angle(d2 / q)).clip(.9).sum() for q in d2])]) / 2 + (math.pi if R_.random() < .5 else 0)       # the way most of its row points
        f, r = np.array([math.cos(t), 0, math.sin(t)]), np.array([-math.sin(t), 0, math.cos(t)]); g = lambda a, b, h: np.array([x, y + .03, z]) + f * a + r * b + [0, h, 0]; near_ = math.hypot(x, z) < 330
        lin = np.array(c); srgb = np.where(lin <= .0031308, lin * 12.92, 1.055 * lin ** (1 / 2.4) - .055) * 255
        def put_(q, col): O[0].append(q); O[1].append(np.broadcast_to(np.asarray(col, float), (len(q), 1, 3)))
        side = [(-2.2, .32), (-2.2, .92), (-1.75, .98), (1.0, .98), (2.0, .80), (2.2, .62), (2.2, .32)] if near_ else [(-2.2, .2), (-2.2, .95), (1.0, .95), (2.2, .7), (2.2, .2)]
        A_, B_ = (np.array([g(a, s * .87, h) for a, h in side]) for s in (-1, 1)); put_(grid(np.stack([A_, B_], 1)).reshape(-1, 3, 3), srgb)
        for Q in (A_, B_): put_(np.stack([np.stack([Q[0], Q[k], Q[k + 1]]) for k in range(1, len(Q) - 1)]), srgb)
        lo = [g(-1.95, -.8, .95), g(-1.95, .8, .95), g(1.05, .8, .95), g(1.05, -.8, .95)]; hi = [g(-1.5, -.66, 1.42), g(-1.5, .66, 1.42), g(.25, .66, 1.42), g(.25, -.66, 1.42)]
        put_(quad(*hi), srgb); put_(np.concatenate([quad(lo[k], lo[(k + 1) % 4], hi[(k + 1) % 4], hi[k]) for k in range(4)]), (26, 30, 36))
        if near_: put_(np.concatenate([box(g(a, b, .3), f * .32, [0, .3, 0], r * .1) for a in (-1.35, 1.4) for b in (-.80, .80)]), (20, 20, 22))
    K.add('cars', np.concatenate(O[0]), None, 'bg_cars_b', np.concatenate(O[1]))
def backdrop(K):       # the surrounds: the same houses out, and the loose ground let down under the new paving
    from shapely.geometry import Polygon; from shapely import contains_xy
    print('backdrop houses out', K.drop('bg_bld_hut', '', inbox), K.drop('bg_roof_hut', '', inbox)); Z = [Polygon(p) for p in PLAZA]; near = Z[0].buffer(9).union(Z[1].buffer(5)); flat_ = Z[0].union(Z[1])
    def low(V): m = contains_xy(near, V[:, 0], -V[:, 2]); V[m, 1] = -.02; return V
    prec = Polygon([(-185, 60), (-185, -75), (-150, -150), (-100, -205), (-40, -235), (30, -235), (60, -110), (60, -60), (-20, 0), (-60, 165), (-160, 165)]); print('round lawns out', K.drop('bg_lawn_islands', '', lambda c: contains_xy(prec, c[:, 0], -c[:, 2])))
    # the pale paving round the stand: the land's own traced map (lawn, asphalt, mulch, as from the air) wherever that map shows ground; plain asphalt under the roof's edge
    import cv2; nl = cv2.imread(os.path.join(LAND, 'near_land.webp'))[..., ::-1].astype(float); A_ = [m for m in K.j['materials'] if m['name'] == 'bg_apron'][0]; A_['pbrMetallicRoughness']['baseColorFactor'] = [.5, .5, .51, 1.]
    for p in K.find('bg_paved', 'bg_apron'):
        c = p.V.mean(1); s = nl[np.clip(((320 + c[:, 2]) * 3.2).astype(int), 0, 2047), np.clip(((c[:, 0] + 320) * 3.2).astype(int), 0, 2047)]; go = p.keep & ~((s @ [.3, .59, .11] > 140) & (np.hypot(c[:, 0], c[:, 2]) < 190)); V_ = p.V[go]
        up = np.cross(V_[:, 1] - V_[:, 0], V_[:, 2] - V_[:, 0])[:, 1] < 0; V_[up] = V_[up][:, ::-1]; K.add('ground', V_, np.stack([V_[..., 0] / 3000 + .5, V_[..., 2] / 3000 + .5], -1), 'bg_paved_land'); p.keep = p.keep & ~go; print('paving now land', int(go.sum()), 'asphalt', int(p.keep.sum()))
    # the made-up round lawns, their kerbs and the kerb lines that crossed the asphalt are out: the traced land has the real beds
    from polish_land import AREA; ar = Polygon(AREA[0]).buffer(12); in_ = lambda c: contains_xy(ar, c[:, 0], c[:, 2]); print('round lawns and loose kerbs out', K.drop('bg_lawn_islands', '', in_), K.drop('bg_kerbs', '', in_))
    # the two big sheds north-west: pale painted steel, 241 236 233 in the air photo against the stand's 248. Their sheet is drawn as it is (no tint), so the sheet itself is toned: the pale steel down, the dark panels left
    im = next(x for x in K.j['images'] if x['name'] == 'roof_solar'); a = np.asarray(Image.open(io.BytesIO(K.raw(im['bufferView']))).convert('RGB')) / 255.; li = np.where(a < .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4)
    w = np.clip((li.mean(2, keepdims=True) - .22) / .2, 0, 1); li = li * (1 - .31 * w); a = np.where(li < .0031308, li * 12.92, 1.055 * li ** (1 / 2.4) - .055); q = io.BytesIO(); Image.fromarray(np.uint8(np.round(a * 255))).save(q, 'WEBP', quality=90, method=6); q = q.getvalue()
    open(os.path.join(OUT, 'people_first_backdrop_part1_roof_solar.webp'), 'wb').write(q); K.j['bufferViews'].append(dict(buffer=0, byteOffset=len(K.b), byteLength=len(q))); K.b = K.b + q + b'\0' * (-len(q) % 4); im['bufferView'] = len(K.j['bufferViews']) - 1
    print('parking off the practice nets', K.drop('bg_carparks', 'park_asphalt', lambda c: contains_xy(Polygon(NETS).buffer(.6), c[:, 0], -c[:, 2])))
    round_cars(K); K.bend('bg_near_ground', '', low); ins = lambda c: contains_xy(flat_, c[:, 0], -c[:, 2])
    print('roads, kerbs, lawns out', [K.drop(n, '', ins) for n in ('bg_roads', 'bg_road_lines', 'bg_lawn_islands', 'bg_kerbs')])
def signlamps():      # small lamps along the foot of the south sign (photo 18: at .15, .39, .63 and .87 of each half)
    E3 = np.array([[-57.3, 0, 108.6], [-39.1, 0, 116.0], [-20.0, 0, 120.95]])
    for k in (0, 1):
        a, b = E3[k], E3[k + 1]; u = (b - a) / np.linalg.norm(b - a); n = np.array([-u[2], 0, u[0]]); n = n if n @ a > 0 else -n
        for f in (.15, .39, .63, .87):
            c = lerp(a, b, f) + [0, 12.72, 0] + n * .42; pc('steeld', beam(c - n * .6, c, .05), box(c, u * .13, [0, .07, 0], n * .09)); put('pf_lamp', quad(c + [0, .075, 0] - u * .12 + n * .08, c + [0, .075, 0] + u * .12 + n * .08, c + [0, .075, 0] + u * .12 - n * .08, c + [0, .075, 0] - u * .12 - n * .08), None); put('pf_lamp', quad(c - u * .11 - [0, .05, 0] + n * .095, c + u * .11 - [0, .05, 0] + n * .095, c + u * .11 + [0, .05, 0] + n * .095, c - u * .11 + [0, .05, 0] + n * .095))
def base_edits(K1, K2):
    for k in (K1, K2):
        for m in ('render', 'roof_'): k.drop('', m, inbox); k.drop('', m, lambda c: (c[:, 0] > 62) & (c[:, 0] < 98) & (-c[:, 2] > 90) & (-c[:, 2] < 120)); k.bend('', m, lambda V: V * np.where(((V[:, 0] > -12) & (V[:, 0] < 43) & (V[:, 2] < -156))[:, None], [1, .5, 1], 1.))
    # the south sign: at the height photo 18 gives its board, 13.2 to 19.8 m, on a navy backing
    for m in K2.j['materials']:
        if m['name'] == 'scorefront': m['name'] = 'scorefront_old'
    for p in K2.find('', 'pfsign'): p.keep[:] = False
    E3 = np.array([[-57.3, 0, 108.6], [-39.1, 0, 116.0], [-20.0, 0, 120.95]]); YS, h = 15.68, 5.37; K1.paint('pf_board', (12, 9, 66), rough=.5)      # hung on the columns' outside, bent once at the middle post (photo 18's corners)
    for k, (s0, s1) in enumerate(((0., .498), (.498, 1.))):
        a, b = E3[k], E3[k + 1]; u = (b - a) / np.linalg.norm(b - a); n = np.array([-u[2], 0, u[0]]); n = n if n @ a > 0 else -n; q = lambda p, y, f=.02: p + [0, y, 0] + n * f
        K2.add('pfsign', quad(q(a, YS - h / 2), q(b, YS - h / 2), q(b, YS + h / 2), q(a, YS + h / 2)), np.array([[(s0, 1), (s1, 1), (s1, 0)], [(s0, 1), (s1, 0), (s0, 0)]]), NODE)
        K1.add('pf_board', np.concatenate([box((a + b) / 2 + [0, YS, 0] - n * .2, (b - a) / 2, [0, 2.93, 0], n * .2)]), None, NODE)
