"""Optus seats: build.py's seat positions -> the instanced seat files the game draws (GroundModels.gd).

  python tools/grounds/optus/seat_export.py OUT_seats.npz OUT_DIR [lo,mid] [--keep SHIPPED_DIR]

Reads the <glb>_seats.npz that build.py writes beside its GLB (per seat: Blender x, y, floor z, facing x, y; and its
plastic; per stand station: its line and whether the suite build changed it) and writes OUT_DIR/seats_seat_<plastic>.bin:
one row-major 3x4 transform per seat, float32, glTF frame (x east, y up, z south), the seat template's local x = the
seat's side, local -z = the way it faces. Only the tiers named (default lo,mid) are written; files of other tiers are
left alone. Colours are build.py's own (its plastic per seat).

--keep SHIPPED_DIR: only the suite zones change (north long side, south 290-330). A seat belongs to the station whose
line it sits on; outside the zones the shipped seats of SHIPPED_DIR are kept byte for byte, inside them build.py's.
The shipped upper tier (seats_seat_up_*.bin) is the director's approved pattern: never overwrite it; drop only upper
seats that new geometry covers. Then run tools/grounds/seat_check.gd --write optus for the shared seat rule, and
publish with tools/ground_assets.sh (never git add).
"""
import os, sys, numpy as np


def rows(se):
    x, y, z, fx, fy = se.T
    o, l = np.zeros(len(se)), np.ones(len(se))
    # columns: local x -> side (fy, 0, fx); local y -> up; local z -> -forward (-fx, 0, fy); origin (x, z, -y)
    return np.round(np.stack([fy, o, -fx, x, o, l, o, z, fx, o, fy, -y], 1), 3).astype('<f4')


def station(xy, ld, en):
    """the stand station each point (Blender x, y) sits on: the station line (through ld along en) nearest it sideways"""
    out = np.zeros(len(xy), int)
    for a in range(0, len(xy), 4000):
        d = xy[a:a + 4000, None, :] - ld[None]
        side = np.abs(d[..., 0] * en[None, :, 1] - d[..., 1] * en[None, :, 0])
        along = d[..., 0] * en[None, :, 0] + d[..., 1] * en[None, :, 1]
        out[a:a + 4000] = np.argmin(np.where(np.abs(along) < 60, side, 1e9), 1)
    return out


if __name__ == '__main__':
    a = sys.argv[1:]
    keep = None
    if '--keep' in a:
        k = a.index('--keep'); keep = a[k + 1]; a = a[:k] + a[k + 2:]
    src, out = a[0], a[1]
    tiers = a[2].split(',') if len(a) > 2 else ['lo', 'mid']
    d = np.load(src)
    se, cls = d['seat'], d['cls'].astype(str)
    os.makedirs(out, exist_ok=True)
    zone = None
    if keep:
        ld, en, zone = d['ld'], d['en'], d['zone'].astype(bool)
        inz = zone[station(se[:, :2], ld, en)]
    for c in sorted(set(cls)):
        if c.split('_')[1] not in tiers:
            continue
        m = cls == c
        if keep is None:
            r = rows(se[m])
        else:
            new = rows(se[m & inz])
            old = np.fromfile(os.path.join(keep, 'seats_%s.bin' % c), '<f4').reshape(-1, 12)
            # shipped glTF origin (x, y, z) -> Blender (x, -z)
            old = old[~zone[station(np.stack([old[:, 3], -old[:, 11]], 1).astype(float), ld, en)]]
            r = np.r_[old, new]
            print('%s: shipped kept %d, new in the zones %d' % (c, len(old), len(new)))
        r.tofile(os.path.join(out, 'seats_%s.bin' % c))
        print('%s %d seats' % (c, len(r)))
