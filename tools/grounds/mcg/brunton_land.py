"""(16 Dec, ORCH F34) brunton_land.py [NPZ BIN OUT_NPZ OUT_BIN]: the land under Brunton Avenue flattened to the road's
own level (gates.py BRUNTON_Z / brunton_z, 8 cm under it). The 5 m LiDAR smears the plaza's wall over the road's
stand-side lanes (up to 5 m over the real road), and the game's land ring (GroundModels _ring_mesh, follow_land) lies on
it: without this it shows through the road. Lowered: every 5 m node whose nearest point on the road's centre line is
within the road's width plus one cell (7.1 m, the cell's diagonal) past the rail-side edge; past the stand-side wall
(under the plaza) the same, but only the smear under 0.5 m, and the plaza's own nodes only where the deck's level reading
(gates.Deck) stays as it was, so its level, edge and extent do not move. Lowers only (min), never raises: running it
again changes nothing. Defaults: tools/grounds/terrain/grids/mcg.npz and assets/grounds/mcg/terrain.bin, in place
(needs assets/grounds/mcg/mcg.glb for Deck). Rerun it after either is rebuilt (terrain.py build / godot)."""
import os, sys, json, math, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
NPZ = os.path.join(HERE, "..", "terrain", "grids", "mcg.npz"); BIN = os.path.join(ROOT, "assets", "grounds", "mcg", "terrain.bin")
on, ob, nn, nb = (sys.argv[1:5] if len(sys.argv) >= 5 else (NPZ, BIN, NPZ, BIN))
gp = os.path.join(HERE, "gates.py")
src = open(gp, encoding='utf-8').read().replace('\r\n', '\n')
blk = src[src.index('BRUNTON_C = '):src.index('\ndef brunton(g)')]
ns = {'np': np, 'math': math}; exec(blk, ns)
C = [np.array(p, float) for p in ns['BRUNTON_C']]; NE, SW = ns['BRUNTON_NE'], ns['BRUNTON_SW']
ST = ns['brunton_line'](2.0)
e_ = np.array(ns['BRUNTON_PORTAL'][1]) - np.array(ns['BRUNTON_PORTAL'][0]); P0 = np.array(ns['BRUNTON_PORTAL'][0])
s_portal = next(s for s, c, _u, _n in ST if e_[0] * (c - P0)[1] - e_[1] * (c - P0)[0] < 0)
s_end = s_portal + ns['BRUNTON_TUNNEL']; TURF = -4.1; PAD = 7.1; RING = 12.8
WB = [240, 246, 248, 250, 252, 254, 256, 258, 260, 262]; WE = [145.0, 145.0, 145.6, 147.5, 147.8, 148.3, 148.9, 150.1, 157.5, 166.5]
def so(p):
    best = None; s0 = 0.0
    for a, b in zip(C, C[1:]):
        L = np.linalg.norm(b - a); u = (b - a) / L; n = np.array([-u[1], u[0]])
        if n @ np.array([-0.585, -0.811]) < 0: n = -n
        k = min(max((p - a) @ u, 0.0), L); d = p - (a + u * k)
        if best is None or np.linalg.norm(d) < best[0]:
            best = (np.linalg.norm(d), s0 + k, float(d @ n))
        s0 += L
    return best[1], best[2]
def targets(h, half, step):
    """{(x, y): new land} for the grid's nodes (land = grid + TURF): the road's width plus one cell each side, then, past
    the stand-side wall, the plaza's own nodes nearest the wall first, each only if the deck's level reading stays as it
    was (Deck: the land's top across the walk, 0.9 m+; its level, edge and extent are checked unchanged)."""
    sys.path[:0] = [HERE, os.path.join(HERE, "..", "terrain")]; import terrain, gates
    hm = h / 100.0; G = terrain.Grid(hm, half, step, {}); gates._TERRAIN = G
    walls = gates.wall_radius(); D0 = gates.Deck(walls); E = D0.E_
    # Deck's level, as Deck() reads it: the land's top across the walk (0.9 m+), filled, eased over 7 degrees
    R = [np.arange(walls(b) + 0.3, E[b] + 0.01, 1.0) for b in range(360)]; K = np.cumsum([0] + [len(r) for r in R])
    X = np.concatenate([r * math.sin(math.radians(b)) for b, r in enumerate(R)])
    Y = np.concatenate([r * math.cos(math.radians(b)) for b, r in enumerate(R)])
    bs = np.arange(360); win = lambda a, k: np.array([a[[(b + i) % 360 for i in range(-k, k + 1)]] for b in bs])
    def level():
        v = G.height(X, Y) + TURF; zw = np.array([v[K[b]:K[b + 1]].max() for b in bs]); zw[zw < 0.9] = np.nan
        ok = ~np.isnan(zw); zw = np.interp(bs, np.r_[bs[ok] - 360, bs[ok], bs[ok] + 360], np.r_[zw[ok], zw[ok], zw[ok]])
        return np.maximum(win(win(zw, 3).max(1), 3).mean(1), zw)
    ref = level()
    n = h.shape[0]; out = {}; later = []
    for j in range(n):
        y = -half + j * step
        if not (-110 < y < 45): continue
        for i in range(n):
            x = -half + i * step
            if not (-270 < x < -85): continue
            s, o = so(np.array([x, y]))
            if not (0.0 <= s <= s_end and NE - PAD <= o <= SW + PAD): continue
            z = math.floor((ns['brunton_z'](s, min(max(o, NE), SW)) - 0.08 - TURF) * 100 + 1e-9) / 100 + TURF
            if z >= hm[j, i] + TURF - 1e-9: continue
            if o < NE and hm[j, i] + TURF >= 0.5: later.append((NE - o, j, i, x, y, z)); continue
            out[(x, y)] = z; hm[j, i] = z - TURF
    ref1 = level(); assert np.abs(ref1 - ref).max() < 0.002, "the road's own width moved the deck's level"   # 0.8 mm
    later.sort(); more = True
    while more:   # again until none more can go, so a second run changes nothing
        more = False
        for k, (_d, j, i, x, y, z) in enumerate(later):
            if (x, y) in out: continue
            old = hm[j, i]; hm[j, i] = z - TURF
            if np.abs(level() - ref1).max() < 1e-6: out[(x, y)] = z; more = True
            else: hm[j, i] = old
    # The game's land ring (GroundModels _ring_mesh) lays a point every degree and every 5 m and joins them in flat
    # triangles: a point on the plaza behind the road's wall sloped its triangles down into the road (the mounds along
    # the wall). For the ring only (terrain.bin), the plaza's land within 12.8 m of the wall (a ring step and a degree,
    # 5.7 m, plus a cell's diagonal) goes down to the road too, where the deck covers it (its paving hides it), and
    # past the tunnel's dark end the same. gates.py's own land (mcg.npz) keeps it, so the deck reads as it did.
    ring = {}
    for j in range(n):
        y = -half + j * step
        if not (-110 < y < 45): continue
        for i in range(n):
            x = -half + i * step
            if not (-270 < x < -85): continue
            s, o = so(np.array([x, y])); b = int(round(math.degrees(math.atan2(x, y)) % 360))
            back = ns['BRUNTON_WALL_S'] <= s <= s_end + RING and NE - RING <= o < NE
            end = s_end < s <= s_end + RING and NE <= o <= SW + PAD
            if not (back or end) or not (D0.on_[b] or 248 <= b <= 266) or (x, y) in out: continue
            z = math.floor((ns['brunton_z'](min(s, s_end), min(max(o, NE), SW)) - 0.08 - TURF) * 100 + 1e-9) / 100 + TURF
            if z < hm[j, i] + TURF - 1e-9: ring[(x, y)] = z
    return out, ring
def burn(h, half, step, T):
    n = h.shape[0]; cnt = 0; dmax = 0.0
    for (x, y), z in T.items():
        i = int(round((x + half) / step)); j = int(round((y + half) / step))
        new = math.floor((z - TURF) * 100 + 1e-9)
        if 0 <= i < n and 0 <= j < n and new < h[j, i]:
            dmax = max(dmax, (h[j, i] - new) / 100.0); cnt += 1; h[j, i] = new
    return cnt, dmax
z = np.load(on); meta = json.loads(str(z['meta'])); hc = z['h_cm'].copy()
T, T_ring = targets(hc.astype(np.float64), meta['half_m'], meta['step_m'])
print('npz', burn(hc, meta['half_m'], meta['step_m'], T), 'nodes lowered (count, most m)')
np.savez_compressed(nn, h_cm=hc, meta=json.dumps(meta))
d = bytearray(open(ob, 'rb').read()); hd = np.frombuffer(bytes(d[:32]), np.float32)
FH, FS, FN = float(hd[0]), float(hd[1]), int(hd[2])
fine = np.frombuffer(bytes(d[32:32 + FN * FN * 2]), '<i2').reshape(FN, FN).astype(np.int32).copy()
print('bin', burn(fine, FH, FS, T), '+ the ring only', burn(fine, FH, FS, T_ring))
d[32:32 + FN * FN * 2] = fine.astype('<i2').tobytes()
open(nb, 'wb').write(bytes(d)); print('s_portal', s_portal, 's_end', s_end)
