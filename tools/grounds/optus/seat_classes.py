"""Optus seat classes, re-dealt over the shipped seat files (positions unchanged; GroundModels.gd paints each file).

  python tools/grounds/optus/seat_classes.py [assets/grounds/optus]

Upper tier (seats_seat_up_dark/pale.bin): one independent coin per seat, 5% dark (photo 2a counted per seat in the
nearest upper tier, seats 6 px, the spectators and bags taken out at 1:1: 29 dark of ~538 seats, 5.4%, singles 0.79 and
pairs 0.21; 2.8% if its quarter-seat specks are gap shadow; PROVISIONAL until a held-out close view agrees).
The director's form for the dark seats is singles, pairs and short runs (S3 r2b); a coin this sparse gives that (on
this tier's own seat layout: 75% singles, 19% pairs, no cluster of 5 or more), where the old 42% field joined them
into blobs up to 123 seats.
Lower tier (seats_seat_lo_blue/tan.bin -> seats_seat_lo_grey.bin): one grey-blue class. Photo 2a in shade and the
2022 photo's near seats show one seat colour; the tan in 2a's sunlit lower tier is sun between the roof's shadow
stripes, not tan seats.
"""
import os, sys, numpy as np

D = sys.argv[1] if len(sys.argv) > 1 else 'assets/grounds/optus'
UP_DARK = 0.05


def load(name):
    p = os.path.join(D, 'seats_%s.bin' % name)
    return np.fromfile(p, '<f4').reshape(-1, 12) if os.path.exists(p) else np.zeros((0, 12), '<f4')


def save(name, rows):
    rows.astype('<f4').tofile(os.path.join(D, 'seats_%s.bin' % name))


up = np.r_[load('seat_up_dark'), load('seat_up_pale')]
up = up[np.lexsort((up[:, 11], up[:, 7], up[:, 3]))]   # a fixed seat order (x, y, z), so the deal repeats exactly
dark = np.random.default_rng(2026).random(len(up)) < UP_DARK
save('seat_up_dark', up[dark]); save('seat_up_pale', up[~dark])
lo = np.r_[load('seat_lo_blue'), load('seat_lo_tan')]
if len(lo):
    save('seat_lo_grey', lo)
    for n in ('seat_lo_blue', 'seat_lo_tan'):
        p = os.path.join(D, 'seats_%s.bin' % n)
        if os.path.exists(p): os.remove(p)
print('upper %d seats, %d dark (%.1f%%); lower %d seats, one class' % (len(up), dark.sum(), 100 * dark.mean(), len(lo)))
