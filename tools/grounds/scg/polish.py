"""SCG, 26 Dec 2026: from the untouched files (BASE) to the finished ones (OUT). Run with plain python (numpy, scipy, matplotlib).
    python polish.py [BASE OUT] [part ...]        parts: north screen oreilly trumper west heritage towers land (all without)
The stands are laid out again on the plan read off the satellite picture (plan.py) with the heights solved from the photos; see rake.py for how a rake is made."""
import sys, os, shutil
import numpy as np
H = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [H, os.path.dirname(H)]
from glbkit import Kit
Q = 'D:/Temp/claude/s/650216572181/scratchpad/two/'; a = [x for x in sys.argv[1:] if '/' in x]; BASE, OUT = (a + [Q + 'base/scg', Q + 'scg/o/scg'][len(a):])[:2]; ONLY = [x for x in sys.argv[1:] if '/' not in x and x[0] != '-']
PAINT = dict(s_tread=((150, 149, 144), .95), s_riser=((128, 127, 123), .95), s_step=((196, 191, 178), .95), s_floor=((140, 139, 135), .95), s_wall=((186, 183, 173), .9), s_conc=((176, 172, 162), .9), s_white=((236, 236, 232), .7), s_roof=((170, 175, 186), .75), s_roofl=((175, 180, 191), .75), s_roofd=((164, 169, 180), .75), s_clear=((152, 143, 133), .6), s_clearr=((132, 122, 111), .6),
    s_under=((186, 188, 188), .85), s_soffit=((120, 122, 122), .95), s_panel=((196, 197, 197), .85), s_led=((20, 22, 27), .5), s_dark=((26, 27, 29), .95), s_black=((22, 22, 24), .7), s_glaz=((52, 62, 68), .25), s_glazl=((104, 126, 138), .3), s_mull=((92, 97, 99), .7), s_rail=((120, 126, 128), .5),
    s_post=((52, 56, 60), .6), s_grey=((112, 122, 134), .8), s_bronze=((66, 54, 46), .7), s_bronzed=((44, 36, 31), .75), s_grey2=((142, 144, 144), .9), s_plant=((112, 114, 114), .95), s_deck=((166, 164, 158), .95), s_blue=((70, 170, 230), .6), s_letter=((60, 64, 68), .8), s_land=((67, 66, 68), .95), s_sgnr=((226, 66, 62), .6), s_sgnw=((240, 240, 238), .6), s_lampw=((235, 238, 240), .4),
    s_bronzer=((64, 51, 43), .7), s_slat=((88, 83, 82), .85), s_stone=((156, 140, 130), .9), s_green=((38, 74, 60), .8), s_olive=((74, 84, 72), .7), s_beige=((196, 184, 154), .9), s_tan=((150, 134, 104), .9), s_maroon=((106, 44, 48), .7), s_dgrey=((88, 90, 94), .85), s_brown=((92, 80, 66), .9), s_ribs=((44, 36, 34), .8), s_clad=((70, 68, 70), .8), s_orange=((178, 66, 50), .8), s_awning=((190, 40, 40), .85), s_kblue=((52, 96, 170), .7), s_timber=((150, 96, 52), .8),
    h_roof=((70, 111, 68), .6), h_sheet=((126, 158, 152), .6), h_brick=((118, 71, 59), .9), h_quoin=((192, 134, 98), .9), h_cream=((226, 214, 176), .8), h_cream2=((214, 202, 166), .9), h_red=((118, 62, 52), .75), h_dome=((84, 142, 106), .5), h_dgreen=((38, 66, 54), .7), h_gut=((150, 164, 146), .7), h_under=((74, 80, 72), .95),
    h_pale=((164, 190, 156), .7), h_yellow=((206, 176, 104), .75), h_lace=((224, 216, 188), .7), h_iron=((34, 38, 40), .7), h_inner=((122, 114, 92), .9), h_board=((112, 128, 112), .85), h_boardl=((88, 102, 90), .85), h_maroon=((104, 40, 44), .75), h_marl=((78, 28, 32), .75), h_ramp=((132, 128, 130), .95),
    h_corb=((112, 164, 108), .7), h_scroll=((132, 92, 48), .75), h_letter=((74, 78, 84), .8), h_flagr=((170, 44, 50), .85), h_flagb=((36, 48, 110), .85),
    t_pole=((86, 104, 86), .8), t_polew=((150, 146, 134), .9), t_head=((112, 118, 114), .7), t_can=((98, 102, 100), .6), lamp=((232, 236, 238), .4),
    w_brick=((196, 164, 126), .9), w_sheet=((176, 181, 189), .6), w_soff=((108, 102, 90), .95), w_slot=((66, 46, 46), .8), w_door=((40, 46, 44), .7), w_glass=((56, 84, 112), .2), w_slab=((198, 201, 202), .7), w_panel=((132, 138, 136), .8), w_louv=((170, 176, 178), .6), w_steel=((176, 180, 182), .35), w_plant=((104, 110, 118), .8), w_seam=((126, 130, 137), .8))
GLASS = dict(s_glass=((176, 200, 206), .3), s_glassb=((120, 168, 205), .62), h_pane=((58, 74, 86), .72))


class Out:
    def __init__(s): s.t = {}; s.seats = {}
    def add(s, m, T): T = np.asarray(T, float).reshape(-1, 3, 3); s.t.setdefault(m, []).append(T)
    def many(s, G): [s.add('s_' + k, v) for k, v in G.items() if len(v)]
    def seat(s, c, M): s.seats.setdefault(c, []).append(M)


OUT_OF_ROOM = ((-74.58, -53.56, .62, 9.5), (-39.46, -79.03, .3, 9.5))      # x, z, radius, from this height up: rows that would run in under the plant room, one chair against the wall, five in the corners of the Members' roof


def tidy(seats):
    """No chair without head room under the plant room, none standing alone."""
    from scipy.spatial import cKDTree
    S = {c: np.concatenate(M) for c, M in seats.items()}
    for x, z, r, y in OUT_OF_ROOM: S = {c: M[~((np.hypot(M[:, 0, 3] - x, M[:, 2, 3] - z) < r) & (M[:, 1, 3] > y))] for c, M in S.items()}
    while True:
        P = np.concatenate([M[:, :, 3] for M in S.values()]); near = np.array([len(q) for q in cKDTree(P).query_ball_point(P, .95)]); i = 0; bad = 0
        for c, M in list(S.items()): k = near[i:i + len(M)] > 1; i += len(M); bad += (~k).sum(); S[c] = M[k]
        if not bad: return {c: [M] for c, M in S.items()}


def merge(O, near=13.):
    """Paints that nobody could tell apart become one: every material is a draw call on the phone."""
    N = sorted((m for m in O.t if m in PAINT and m not in ('lamp', 's_led', 's_lampw', 's_sgnr', 's_sgnw', 's_land', 's_roof', 's_roofl', 's_roofd', 's_clear')), key=lambda m: -sum(map(len, O.t[m]))); host = []
    for m in N:
        c, r = np.array(PAINT[m][0], float), PAINT[m][1]; h = next((x for x in host if np.linalg.norm(np.array(PAINT[x][0], float) - c) < near and abs(PAINT[x][1] - r) < .26), None)
        if h: O.t[h] += O.t.pop(m)
        else: host.append(m)
    print(len(N), 'paints made', len(host))


def prune(path):
    """Leave out the materials nothing uses any more, with their pictures."""
    import json, struct
    b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]
    P = [q for m in j['meshes'] for q in m['primitives']]; use = sorted({q['material'] for q in P if 'material' in q}); mm = {o: i for i, o in enumerate(use)}; j['materials'] = [j['materials'][i] for i in use]
    for q in P:
        if 'material' in q: q['material'] = mm[q['material']]
    T = []
    def walk(x):
        if isinstance(x, dict):
            for k, v in x.items():
                if k.endswith('Texture') and isinstance(v, dict) and 'index' in v: T.append(v)
                walk(v)
        elif isinstance(x, list): [walk(v) for v in x]
    walk(j['materials']); tx = sorted({t['index'] for t in T}); tm = {o: i for i, o in enumerate(tx)}
    for t in T: t['index'] = tm[t['index']]
    j['textures'] = [j['textures'][i] for i in tx]; srcs = []
    for t in j['textures']: srcs += [(t, 'source')] if 'source' in t else []; srcs += [(e, 'source') for e in t.get('extensions', {}).values() if 'source' in e]
    im = sorted({t[k] for t, k in srcs}); i2 = {o: i for i, o in enumerate(im)}
    for t, k in srcs: t[k] = i2[t[k]]
    j['images'] = [j['images'][i] for i in im]; refs = []
    def views(x):
        if isinstance(x, dict):
            if 'bufferView' in x: refs.append(x)
            [views(v) for v in x.values()]
        elif isinstance(x, list): [views(v) for v in x]
    views({k: v for k, v in j.items() if k != 'bufferViews'}); keep = sorted({r['bufferView'] for r in refs}); vm = {}; out = bytearray(); V = []
    for o in keep:
        v = dict(j['bufferViews'][o]); a = v.get('byteOffset', 0); d = B[a:a + v['byteLength']]; out.extend(b'\0' * (-len(out) % 4)); v['byteOffset'] = len(out); out.extend(d); vm[o] = len(V); V.append(v)
    for r in refs: r['bufferView'] = vm[r['bufferView']]
    out.extend(b'\0' * (-len(out) % 4)); j['bufferViews'] = V; j['buffers'] = [dict(byteLength=len(out))]
    for k in ('textures', 'images', 'samplers'):
        if k in j and not j[k]: del j[k]
    h = json.dumps(j, separators=(',', ':')).encode(); h += b' ' * (-len(h) % 4); open(path, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(h) + len(out)) + struct.pack('<II', len(h), 0x4E4F534A) + h + struct.pack('<II', len(out), 0x004E4942) + bytes(out)); print(os.path.basename(path), len(b) // 1000000, 'MB to', (28 + len(h) + len(out)) // 1000000, 'MB')


def text(word, font='Arial', weight='bold'):
    """Letters as triangles (n, 3, 2), 1 high."""
    from matplotlib.textpath import TextPath; from matplotlib.font_manager import FontProperties; from shapely.geometry import Polygon; from shapely.ops import triangulate, unary_union
    P = [Polygon(p) for p in TextPath((0, 0), word, size=100, prop=FontProperties(family=font, weight=weight)).to_polygons() if len(p) > 3]; P = sorted((p.buffer(0) for p in P), key=lambda p: -p.area); g = []
    for p in P:
        for i, q in enumerate(g):
            if q.contains(p.representative_point()): g[i] = q.difference(p); break
        else: g.append(p)
    T = []
    for p in g:
        for q in (p.geoms if hasattr(p, 'geoms') else [p]):
            q = q.simplify(.8); T += [np.array(t.exterior.coords)[:3] for t in triangulate(q) if q.buffer(.05).contains(t)]
            miss = q.difference(unary_union([t for t in triangulate(q) if q.buffer(.05).contains(t)])); T += [np.array(t.exterior.coords)[:3] for r in getattr(miss, 'geoms', [miss]) if r.area > .5 for t in triangulate(r) if r.buffer(.05).contains(t)]
    T = np.array(T); return (T - T.min((0, 1))) / (T[..., 1].max() - T[..., 1].min())


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); O = Out(); parts = ONLY or ['north', 'screen', 'oreilly', 'trumper', 'west', 'outside', 'heritage', 'towers', 'land']; info = {}
    for p in parts:
        m = __import__(p); info[p] = m.build(O, text); print(p, {k: sum(map(len, v)) for k, v in O.t.items()} if '-v' in sys.argv else sum(len(x) for v in O.t.values() for x in v), 'triangles so far', sum(len(x) for v in O.seats.values() for x in v), 'seats')
    k = Kit(BASE + '/scg_part1.glb'); k2 = Kit(BASE + '/scg_part2.glb'); import old; old.clear(k, k2, parts)
    merge(O)
    for m, T in O.t.items():
        if m in GLASS: k2.paint(m, GLASS[m][0], .15, alpha=GLASS[m][1])
        elif m in PAINT: k2.paint(m, PAINT[m][0], PAINT[m][1], em=.7 if m[:5] == 's_sgn' else None)
        k2.add(m, np.concatenate(T), node='SCG_stands')
    k.save(OUT + '/scg_part1.glb'); k2.save(OUT + '/scg_part2.glb')
    [prune(OUT + '/scg_part%d.glb' % i) for i in (1, 2)]
    O.seats = tidy(O.seats)
    for c, M in O.seats.items(): np.concatenate(M).astype('<f4').tofile(OUT + '/seats_seat_scg_%s.bin' % c)
    if 'land' in parts: __import__('land').near(OUT + '/facades.bin'); __import__('town').city(BASE + '/city.glb', OUT + '/city.glb', BASE + '/buildings.bin', os.path.join(H, 'roofs_city.bin')); __import__('neighbour').build(BASE + '/allianz.glb', OUT + '/allianz.glb'); import town, skyline; town.wide_map(BASE + '/surrounds.webp', OUT + '/surrounds.webp'); town.bowl(BASE + '/relief.bin', OUT + '/relief.bin', OUT + '/allianz.glb'); skyline.build(OUT + '/scg_backdrop.glb')
