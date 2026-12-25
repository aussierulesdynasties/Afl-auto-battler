# seat_clear.py also takes out groups of one or two "with nobody round them": the table boxes' pairs and the two-seat columns the photos do show. Those not in a wall go back.
import sys, os, subprocess, re, numpy as np
from scipy.spatial import cKDTree as K
A, B = sys.argv[1:3]; n = 0      # A: before, B: the ground's folder, after
new = {c: np.fromfile(B + '/seats_seat_gabba_%s.bin' % c, '<f4').reshape(-1, 12) for c in ('gold', 'teal', 'maroon')}; t = K(np.concatenate([v[:, [3, 7, 11]] for v in new.values()]))
for c in new:
    a = np.fromfile(A + '/seats_seat_gabba_%s.bin' % c, '<f4').reshape(-1, 12); d = t.query(a[:, [3, 7, 11]])[0] > .3; n += d.sum()
    np.concatenate([new[c], a[d]]).tofile(B + '/seats_seat_gabba_%s.bin' % c)
print('put back', n)
