# run by polish.py: the seats, each one's colour read off the architects' photo of the front (Q/hands/colours.npy: 0 warm grey, 1 grey, 2 green), kept here as a string so the model can be made again
HERE = os.path.dirname(os.path.abspath(__file__)); CF = HERE + "/seat_colours.txt"; COL = open(CF).read().split() if os.path.exists(CF) else None
BLK = [(5.9, 12.75, range(4, 7)), (15.05, 28.15, range(7)), (30.25, 43.95, range(7)), (45.95, 59.75, range(7)), (61.85, 68.95, range(7))]; PIT = .516
SEAT, KEY = {}, []
def seat(c, p, face):
    face = np.array(face, float); face /= np.linalg.norm(face); t = np.cross(up, face); SEAT.setdefault(c, []).append([t[0], 0, face[0], p[0], 0, 1, 0, p[1], t[2], 0, face[2], p[2]])
    for s in (-.14, .14): q = np.asarray(p) + face * .36 + t * s; add("hd_leg", quad(q - t * .02, q + t * .02, q + t * .02 + up * .4, q - t * .02 + up * .4), quad(q - face * .02, q + face * .02, q + face * .02 + up * .4, q - face * .02 + up * .4), node="seat_posts")
n_ = 0; NAME = ["seat_hands", "seat_hands_grey", "seat_hands_green"]
for a, b, R_ in BLK:
    for i in R_:
        for p, q in spans(a, b, i):
            n = int((q - p + 1e-6) / PIT); u0 = (p + q) / 2 - n * PIT / 2
            if p != a: u0 = p + .06
            elif q != b: u0 = q - .06 - n * PIT
            for j in range(n): w_ = W(u0 + (j + .5) * PIT, V(i) + .02, Y(i)); KEY.append(w_); seat(NAME[int(COL[0][n_])] if COL else NAME[0], w_, f); n_ += 1
np.save(OUT + "/keys.npy", np.array(KEY))
for u0, n in ((27.55 - 4 * .55, 4), (31.9, 4), (36.0, 4), (40.1, 4), (46.3, 3), (32.0 + 2.05, 0)):
    for j in range(n): seat("seat_hands_orange", W(u0 + j * .55, VD - 1.15, YD), f)
for x, y in ((-93.48, SYY[0]), (-94.43, SYY[1])): [seat("seat_hands_green", np.array([x, y, z]), (1, 0, 0)) for z in np.arange(9.2, 19.9, .52)]
for x, y in ((-91.88, ty), (-92.98, ty + .36)): [seat("seat_hands_green", np.array([x, y, z]), (1, 0, 0)) for z in np.arange(s0 + .3, tz1 - .3, .52)]
for c, s in SEAT.items(): np.array(s, "<f4").tofile(OUT + "/seats_%s.bin" % c)
print("seats", {c: len(s) for c, s in SEAT.items()}, "in the stand", n_)
