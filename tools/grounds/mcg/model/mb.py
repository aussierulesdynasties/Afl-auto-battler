# Mesh builder used by build.py (runs inside Blender). Faces carry a material name and optional explicit UVs;
# otherwise UVs are world metres / the material's tile size (walls: along-wall x height; flat: x y).
import bpy, math, json, os
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
TILE = json.load(open(os.path.join(HERE, 'tex', 'tiles.json')))
# Materials that share another's painted texture, so the game can tint them apart: the Northern Stand's roof sheet
# and mint band all the way round the north, the MCC's roof top too (Google Earth 2026: one pale band), and the walkways
# along its masts; the roof's underside (photo R2): its sheet each side, the clear band, rafters and lamps.
ALIAS = {'roof_north': 'roof_white', 'roof_mint': 'roof_teal', 'roof_walk': 'roof_white', 'roof_soffit_n': 'roof_soffit',
         'roof_soffit_s0': 'roof_soffit', 'roof_soffit_s1': 'roof_soffit', 'roof_soffit_s2': 'roof_soffit',
         'roof_soffit_s3': 'roof_soffit', 'roof_soffit_c': 'roof_soffit', 'roof_rafter': 'steel_dark', 'roof_rafter_n': 'steel_dark', 'roof_lamp': 'roof_white',
         'roof_strip': 'roof_white', 'roof_lamp_slat': 'roof_white',
         'roof_end': 'steel_dark', 'roof_pa': 'steel_dark', 'roof_cab': 'steel_galv',  # the end truss, its hung box, the cabinet,
         'roof_strut': 'steel_galv', 'tower_steel': 'steel_white',  # (22 Dec) the light towers' frames (steel_white casts no shadow at the MCG)
         'fac_swpale_sof': 'fac_swpale'}  # (17 Dec C8, builder 2) the SW blend overhang's underside, clad as its walls  # the box's guy struts: main's paints, untinted (R2 is night: held until the P02 fit)
for _k, _v in ALIAS.items():
    TILE.setdefault(_k, TILE[_v])
TILE.setdefault('conc_floor', TILE['conc_grey'])  # (16 Dec F16) paint_l6.py: conc_grey's tile without its rain streaks
MATS = {}
SOF_GLOW = 0.28  # (17 Dec C8, builder 2) fac_swpale_sof's glow: its paint at the shaded walls' brightness round it
GLOW = {'fac_swpale_sof': SOF_GLOW, 'mcc_conc': 0.1, 'mcc_ceil': 0.1, 'mcc_tv': 0.15, 'roof_lamp': 14.0, 'roof_strip': 14.0, 'roof_lamp_slat': 0.1}  # (C 21:50: the Warne's portal lamps unlit, sw_lamp out) round 2: the glass glowed to 5x the photo's brightness, so
# only the concourse glows: its shopfronts, downlights and screens
# The share of the sky's light that reaches a wall deep under the MCC's slabs (glTF occlusion; the game's stand shader
# and material multiply the sky light and its reflection by it). Without it the walls took the open sky's blue as if
# nothing hung over them (round 5: concourse 60,72,88 against photo 01's 45,47,46; the glass's darkest tenth could
# not get below the sky's reflection). Each reads tex/occ_<name>.png (paint5.py).
OCC = {'mcc_conc': 0.3, 'mcc_ceil': 0.3,'mcc_glaze': 0.35, 'mcc_glaze_b': 0.35, 'mcc_lounge': 0.35}
SPECIAL = {'glass': dict(rough=0.08, metal=0.0), 'steel_galv': dict(rough=0.35, metal=0.6),
           'steel_white': dict(rough=0.4), 'tower_steel': dict(rough=0.4), 'mast_grey': dict(rough=0.5), 'roof_grey': dict(rough=0.45, metal=0.35),
           'roof_tan': dict(rough=0.5, metal=0.2), 'roof_white': dict(rough=0.45, metal=0.25), 'roof_north': dict(rough=0.45, metal=0.25),
           'roof_strut': dict(rough=0.35, metal=0.6), 'roof_cab': dict(rough=0.35, metal=0.6),  # = steel_galv
           'roof_dkgrey': dict(rough=0.45, metal=0.35), 'roof_deck': dict(rough=0.5, metal=0.2)}


def mat(name):
    if name in MATS:
        return MATS[name]
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    im = bpy.data.images.load(os.path.join(HERE, 'tex', ALIAS.get(name, name) + '.png'))
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = im; t.interpolation = 'Cubic'
    nt.links.new(t.outputs['Color'], b.inputs['Base Color'])
    o = SPECIAL.get(name, {})
    b.inputs['Roughness'].default_value = o.get('rough', 0.85)
    b.inputs['Metallic'].default_value = o.get('metal', 0.0)
    if name in ('pickets', 'mesh'):
        nt.links.new(t.outputs['Alpha'], b.inputs['Alpha'])
        for attr, val in (('blend_method', 'CLIP'), ('surface_render_method', 'DITHERED')):
            try:
                setattr(m, attr, val)
            except Exception:
                pass
        m.use_backface_culling = False
    if name in ('mcc_mesh', 'mcc_bx_gl', 'ne_gl', 'mcc_rglass', 'scr_cheek'):  # the MCC's glass (drum stairs, the L3 box, L3's rail), the screens' side walls:
        # see-through (glTF BLEND), the texture's alpha
        nt.links.new(t.outputs['Alpha'], b.inputs['Alpha'])
        for attr, val in (('blend_method', 'BLEND'), ('surface_render_method', 'BLENDED')):
            try:
                setattr(m, attr, val)
            except Exception:
                pass
        m.use_backface_culling = False
    if name in ('tier_rail', 'tier_rail_mcc', 'tier_rail_mcc2', 'tier_rail_l4', 'tier_rail_po', 'tier_balus_po'):  # cut-out (glTF MASK): each pixel solid or gone. Blended, the rail drew as a grey veil
        rd = nt.nodes.new('ShaderNodeMath'); rd.operation = 'ROUND'
        nt.links.new(t.outputs['Alpha'], rd.inputs[0]); nt.links.new(rd.outputs[0], b.inputs['Alpha'])
        m.use_backface_culling = False
    if name in GLOW:  # lit from within (photo 01's MCC concourse and glass): the texture as emission, GLOW its strength
        nt.links.new(t.outputs['Color'], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = GLOW[name]
    if name == 'fac_swpale_sof':  # (17 Dec C8, builder 2) lit by its glow only: a glowing paint keeps its own material in
        # the game, out of the stand shader, so the sky's light from below (the sunlit grass) drew its paint green (c8c 99, 127, 91)
        for l_ in list(t.outputs['Color'].links):
            if l_.to_socket == b.inputs['Base Color']: nt.links.remove(l_)
        b.inputs['Base Color'].default_value = (0.02, 0.02, 0.02, 1.0)
    if name in OCC:  # glTF occlusion: the exporter reads the R channel linked into a 'glTF Material Output' group
        g = bpy.data.node_groups.get('glTF Material Output')
        if g is None:
            g = bpy.data.node_groups.new('glTF Material Output', 'ShaderNodeTree')
            g.interface.new_socket(name='Occlusion', in_out='INPUT', socket_type='NodeSocketFloat')
        gn = nt.nodes.new('ShaderNodeGroup'); gn.node_tree = g
        ot = nt.nodes.new('ShaderNodeTexImage'); ot.image = bpy.data.images.load(os.path.join(HERE, 'tex', 'occ_' + name + '.png'))
        ot.image.colorspace_settings.name = 'Non-Color'
        sp = nt.nodes.new('ShaderNodeSeparateColor')
        nt.links.new(ot.outputs['Color'], sp.inputs['Color']); nt.links.new(sp.outputs['Red'], gn.inputs['Occlusion'])
    MATS[name] = m
    return m


def sarea(p):
    return sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p))) / 2


def ccw(p):
    p = [tuple(x[:2]) for x in p]
    return p if sarea(p) > 0 else p[::-1]


def rect(c, L, W, a):
    ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); u = (ca, sa); v = (-sa, ca)
    return [(c[0] + su * L / 2 * u[0] + sv * W / 2 * v[0], c[1] + su * L / 2 * u[1] + sv * W / 2 * v[1])
            for su, sv in ((-1, -1), (1, -1), (1, 1), (-1, 1))]


def earclip(P):
    P = list(P); out = []
    def inside(p, a, b, c):
        d1 = (p[0]-b[0])*(a[1]-b[1])-(a[0]-b[0])*(p[1]-b[1]); d2 = (p[0]-c[0])*(b[1]-c[1])-(b[0]-c[0])*(p[1]-c[1])
        d3 = (p[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(p[1]-a[1])
        return not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0))
    guard = 0
    while len(P) > 3 and guard < 10000:
        guard += 1; n = len(P)
        for i in range(n):
            a, b, c = P[i-1], P[i], P[(i+1) % n]
            if (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]) <= 1e-9:
                continue
            if any(inside(p, a, b, c) for p in P if p not in (a, b, c)):
                continue
            out.append([a, b, c]); P.pop(i); break
        else:
            out.append(P[:3]); P.pop(1)
    out.append(P)
    return out


STEP_NOSE = 0.05  # (18 Dec step edges, fec7e660) the pale line on a tread's front edge, m (photo 09)


def step_edges(s, nose=STEP_NOSE, paint='mcc_tread_nose'):
    # (18 Dec step edges, fec7e660) his A1 "weird horizontal dark rectangles on the stairs"; the stair standard's rule 6
    # (photo 09): a thin pale line about 50 mm deep on the very front edge of every tread, the full width of the tread.
    # Found from the mesh, whoever built the stair: a tread is a level up-facing face 0.20-0.65 m deep; its front edge
    # (0.5 m or longer) has the next walking surface 0.10-0.26 m lower right in front of it (8 cm out, at 15, 50 and
    # 85% of the edge, the same level at all three, nothing over it within 0.5 m). The tread is cut in its own plane
    # into the front strip and the rest: no overlay. Seat rows (deeper, or a bigger drop) and landings are not treads
    if getattr(s, '_edged', False) or s.name.startswith('nocast'): return 0
    s._edged = True; H = []; grid = {}; fl = math.floor; cwn = [0]; cwl = []; tw = set()  # (SE2) clockwise twins
    for i, f in enumerate(s.F):
        P = [s.V[j] for j in f]; n = len(P)
        if n < 3 or max(p[2] for p in P) - min(p[2] for p in P) > 0.003: continue
        ar = sum(P[k][0] * P[(k + 1) % n][1] - P[(k + 1) % n][0] * P[k][1] for k in range(n))
        if abs(ar) < 1e-4: continue
        Q = [(p[0], p[1]) for p in P]; kq = (round(P[0][2], 3), frozenset((round(x, 3), round(y, 3)) for x, y in Q))
        if ar < 0: cwl.append((i, P[0][2], Q[::-1], kq)); continue  # (SE2) drawn clockwise: kept below if it is a twin
        tw.add(kq); h = len(H); H.append((i, P[0][2], Q))
        for gx in range(fl(min(q[0] for q in Q)), fl(max(q[0] for q in Q)) + 1):
            for gy in range(fl(min(q[1] for q in Q)), fl(max(q[1] for q in Q)) + 1): grid.setdefault((gx, gy), []).append(h)
    for i, z, Q, kq in cwl:  # (SE2) a two-sided step's clockwise twin: its outline anticlockwise, cut as its twin is
        if kq not in tw: continue
        cwn[0] += 1; h = len(H); H.append((i, z, Q))
        for gx in range(fl(min(q[0] for q in Q)), fl(max(q[0] for q in Q)) + 1):
            for gy in range(fl(min(q[1] for q in Q)), fl(max(q[1] for q in Q)) + 1): grid.setdefault((gx, gy), []).append(h)

    def inside(Q, x, y):
        c = False; n = len(Q)
        for k in range(n):
            (x0, y0), (x1, y1) = Q[k], Q[(k + 1) % n]
            if (y0 > y) != (y1 > y) and x < x0 + (y - y0) * (x1 - x0) / (y1 - y0): c = not c
        return c

    def clip(P, a, nx, ny, d, keep_near):  # the part of P within (or beyond) d of the edge line through a, inward
        out = []; n = len(P); dist = [-((p[0] - a[0]) * nx + (p[1] - a[1]) * ny) - d for p in P]
        for k in range(n):
            p, q, dp, dq = P[k], P[(k + 1) % n], dist[k], dist[(k + 1) % n]
            if (dp <= 0) == keep_near or dp == 0: out.append(p)
            if dp * dq < 0: t = dp / (dp - dq); out.append(tuple(u + (v - u) * t for u, v in zip(p, q)))
        return out

    cand_n = {}  # (SE2) each qualifying edge's outward side
    cuts = 0; by = {}; kept = 0  # (SE1) kept: tread edges that already had their own pale strip

    def strip(x, y, z, i):  # (SE1) a level face at z, not face i, at (x, y), at most 0.08 m deep across the edge
        for h in grid.get((fl(x), fl(y)), ()):
            hi, hz, hQ = H[h]
            if hi != i and abs(hz - z) < 0.003 and inside(hQ, x, y): return hQ
        return None
    cand = {}; info = {}; par = {}; ends = {}  # (SE2) qualifying front edges; a front's pieces joined end to end

    def fd(u):
        while par[u] != u: par[u] = par[par[u]]; u = par[u]
        return u
    for i, z, Q in list(H):
        if s.UV[i] is not None or s.M[i] == paint: continue
        n = len(Q); ce = []
        for k in range(n):
            a, b = Q[k], Q[(k + 1) % n]; ex, ey = b[0] - a[0], b[1] - a[1]; L = math.hypot(ex, ey)
            if L < 0.02: continue  # (SE2) the 0.5 m is the whole front's (below)
            nx, ny = ey / L, -ex / L  # outward: on the right of a -> b (the face runs anticlockwise seen from above)
            if not 0.20 <= max(-((q[0] - a[0]) * nx + (q[1] - a[1]) * ny) for q in Q) <= 0.65: continue
            low = []
            for t in (0.15, 0.5, 0.85):
                x, y = a[0] + ex * t + nx * 0.08, a[1] + ey * t + ny * 0.08
                zz = [H[h][1] for h in grid.get((fl(x), fl(y)), ()) if H[h][1] < z + 0.5 and inside(H[h][2], x, y)]
                if not zz or not 0.10 <= z - max(zz) <= 0.26: break
                low.append(max(zz))
            if len(low) < 3 or max(low) - min(low) > 0.005: continue
            sq = [strip(a[0] + ex * t + nx * 0.025, a[1] + ey * t + ny * 0.025, z, i) for t in (0.15, 0.5, 0.85)]
            if any(q is not None and max(p[0] * nx + p[1] * ny for p in q) - min(p[0] * nx + p[1] * ny for p in q) <= 0.08 for q in sq):
                kept += 1; ce = None; break  # (SE1) its own pale strip is already on its front: no second line
            u = (i, len(ce)); ce.append((a, nx, ny)); par[u] = u
            ka, kb = [(round(p[0], 3), round(p[1], 3), round(z, 3)) for p in (a, b)]
            info[u] = (L, (min(ka, kb), max(ka, kb))); cand_n[u] = (nx, ny)
            for kk in (ka, kb):  # (SE2) another qualifying edge ending here, facing the same way: the same front
                for w in ends.get(kk, ()):
                    if cand_n[w][0] * nx + cand_n[w][1] * ny > 0.95: par[fd(w)] = fd(u)
                ends.setdefault(kk, []).append(u)
        if ce: cand[i] = ce
    tot = {}; segs = set()
    for u, (L, sk) in info.items():  # (SE2) each front's length, a segment drawn twice (a face and its twin) once
        r = fd(u)
        if (r, sk) not in segs: segs.add((r, sk)); tot[r] = tot.get(r, 0.0) + L
    short = pcs = 0
    for i, ce in cand.items():
        for e, (a, nx, ny) in enumerate(ce):
            if tot[fd((i, e))] < 0.5: short += 1; continue  # (SE2) a front under 0.5 m: not a tread's
            P = [s.V[j] for j in s.F[i]]; A = clip(P, a, nx, ny, nose, True); B = clip(P, a, nx, ny, nose, False)
            if len(A) < 3 or len(B) < 3: continue
            if info[(i, e)][0] < 0.5: pcs += 1
            i0 = len(s.V); s.V += B; s.F[i] = list(range(i0, i0 + len(B)))
            i0 = len(s.V); s.V += A; s.F.append(list(range(i0, i0 + len(A)))); s.M.append(paint); s.UV.append(None)
            cuts += 1; by[s.M[i]] = by.get(s.M[i], 0) + 1; break
    if cuts: print('step_edges %s: %d tread front edges, %.2f m deep, by tread paint %s' % (s.name, cuts, nose, sorted(by.items())))
    if kept: print('step_edges %s (SE1): %d tread edges already had their own pale strip, left alone' % (s.name, kept))
    if cuts: print('step_edges %s (SE2): %d level faces drawn clockwise looked at; %d cut pieces under 0.5 m on a longer front; %d edges on fronts under 0.5 m left' % (s.name, cwn[0], pcs, short))
    return cuts


PRE_BUILD = []  # (MCCBAY 18 Dec) functions run on each MB at the very start of build(), before step_edges


class MB:
    def __init__(s, name):
        s.name = name; s.V = []; s.F = []; s.M = []; s.UV = []

    def face(s, pts, m, uv=None):
        i0 = len(s.V); s.V += [tuple(map(float, p)) for p in pts]
        s.F.append(list(range(i0, i0 + len(pts)))); s.M.append(m); s.UV.append(uv)

    def wall(s, p, q, z0, z1, m):  # outward normal on the right of p->q (CCW polygons)
        s.face([(p[0], p[1], z0), (q[0], q[1], z0), (q[0], q[1], z1), (p[0], p[1], z1)], m)

    def prism(s, poly, z0, z1, m, top=None, bot=None):
        poly = ccw(poly)
        for i in range(len(poly)):
            s.wall(poly[i], poly[(i + 1) % len(poly)], z0, z1, m)
        if top:
            s.cap(poly, z1, top)
        if bot:
            s.cap(poly, z0, bot, down=True)

    def cap(s, poly, z, m, down=False):
        for c in earclip(ccw(poly)):
            if down:
                c = c[::-1]
            s.face([(x, y, z) for x, y in c], m)

    def box(s, c, L, W, H, a, m, z0=0.0, mtop=None):
        s.prism(rect(c, L, W, a), z0, z0 + H, m, top=mtop or m, bot=m)

    def cyl(s, c, r, z0, z1, m, n=24, top=None):
        poly = [(c[0] + r * math.cos(2 * math.pi * k / n), c[1] + r * math.sin(2 * math.pi * k / n)) for k in range(n)]
        s.prism(poly, z0, z1, m, top=top)

    def beam(s, p, q, w, h, m):  # rectangular member from 3D p to q
        p = np.array(p, float); q = np.array(q, float); d = q - p; d /= np.linalg.norm(d)
        a = np.cross(d, [0, 0, 1.0])
        a = a / np.linalg.norm(a) if np.linalg.norm(a) > 1e-6 else np.array([1.0, 0, 0])
        b = np.cross(a, d); cs = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        P = [p + a * x * w / 2 + b * y * h / 2 for x, y in cs]; Q = [q + a * x * w / 2 + b * y * h / 2 for x, y in cs]
        for i in range(4):
            j = (i + 1) % 4; s.face([P[i], P[j], Q[j], Q[i]], m)
        s.face(P[::-1], m); s.face(Q, m)

    def build(s, col=None):
        for _f in PRE_BUILD: _f(s)  # (MCCBAY 18 Dec) the MCC face rebuilt to his words (mccbay.py)
        step_edges(s)  # (18 Dec step edges, fec7e660) the pale front-edge line on every tread, before the mesh is made
        # (step 1, 12 Dec; Boards A/B) the MCC's 'backglass' faces (bearings 305-16) go into their own
        # mesh 'nocast_mccglass_<name>', which GroundModels renders with no sun shadow (clear glass passes the sun)
        import os
        if os.environ.get('NOCAST_MCC_GLASS', '1') != '0' and not s.name.startswith('nocast'):
            g = MB('nocast_mccglass_' + s.name); keep = []
            for f, m, uv in zip(s.F, s.M, s.UV):
                cx = sum(s.V[i][0] for i in f) / len(f); cy = sum(s.V[i][1] for i in f) / len(f)
                b = math.degrees(math.atan2(cx, cy)) % 360
                if m == 'backglass' and (b >= 317.1 or b < 16.0):  # (SEAM) was 305.0
                    g.face([s.V[i] for i in f], m, uv)
                else:
                    keep.append((f, m, uv))
            if g.F:
                print('NOCAST_MCC_GLASS', s.name, len(g.F), 'faces')
                s.F = [k[0] for k in keep]; s.M = [k[1] for k in keep]; s.UV = [k[2] for k in keep]
                g.build(col)
        # (16 Dec, ORCH F16) conc_grey is a wall paint, its rain streaks run down from each joint: laid flat they read as
        # smears across the concourse and gangway floors. Its upward faces (the flat-UV rule's |n.z| > 0.7, facing up)
        # take conc_floor, the same tile with the streaks out (paint_l6.py), same UVs
        def _up(f):
            nz = sum(s.V[f[i]][0] * s.V[f[(i + 1) % len(f)]][1] - s.V[f[(i + 1) % len(f)]][0] * s.V[f[i]][1] for i in range(len(f)))
            nx = sum((s.V[f[i]][1] - s.V[f[(i + 1) % len(f)]][1]) * (s.V[f[i]][2] + s.V[f[(i + 1) % len(f)]][2]) for i in range(len(f)))
            ny = sum((s.V[f[i]][2] - s.V[f[(i + 1) % len(f)]][2]) * (s.V[f[i]][0] + s.V[f[(i + 1) % len(f)]][0]) for i in range(len(f)))
            return nz > 0.7 * math.sqrt(nx * nx + ny * ny + nz * nz)
        s.M = ['conc_floor' if m == 'conc_grey' and _up(f) else m for f, m in zip(s.F, s.M)]
        me = bpy.data.meshes.new(s.name); me.from_pydata(s.V, [], s.F); me.update()
        names = sorted(set(s.M))
        for n in names:
            me.materials.append(mat(n))
        idx = {n: i for i, n in enumerate(names)}
        uvl = me.uv_layers.new(name='UVMap')
        for f, poly in enumerate(me.polygons):
            m = s.M[f]; poly.material_index = idx[m]; poly.use_smooth = False
            tu, tv = TILE.get(m, (1, 1)); n = poly.normal; uvx = s.UV[f]
            if uvx is None and abs(n.z) <= 0.7:  # wall: whole bays from the face's own edge, so no window wraps a corner
                h = math.hypot(n.x, n.y); tx, ty = (-n.y / h, n.x / h) if h > 1e-6 else (1, 0)
                pr = [me.vertices[me.loops[li].vertex_index].co for li in poly.loop_indices]
                pr = [c.x * tx + c.y * ty for c in pr]; p0 = min(pr); wd = max(pr) - p0; nb = round(wd / tu)
                tw, off = (wd / nb, 0.0) if nb >= 1 else (tu, 0.5 - 0.5 * wd / tu)
            for k, li in enumerate(poly.loop_indices):
                v = me.vertices[me.loops[li].vertex_index].co
                if uvx is not None:
                    uv = uvx[k]
                elif abs(n.z) > 0.7:
                    uv = (v.x / tu, v.y / tv)
                else:
                    uv = ((v.x * tx + v.y * ty - p0) / tw + off, v.z / tv)
                uvl.data[li].uv = uv
        ob = bpy.data.objects.new(s.name, me)
        (col or bpy.context.scene.collection).objects.link(ob)
        return ob


class Frame:  # local building frame: u along length, v across, origin at the footprint box centre
    def __init__(s, o):
        s.c = o['c']; s.a = math.radians(o['a']); s.L = o['L']; s.W = o['W']

    def P(s, u, v, z=None):
        ca, sa = math.cos(s.a), math.sin(s.a); x = s.c[0] + u * ca - v * sa; y = s.c[1] + u * sa + v * ca
        return (x, y) if z is None else (x, y, z)


def roof(mb, F, u0, u1, v0, v1, kind, eave, ridge, m, over=0.4, gm='brick_red', soffit='paint_white',
         fascia='paint_white', ridge_axis='u'):
    """Roof on local box u0..u1 x v0..v1 (before overhang). kind hip/gable/flat/skillion; ridge along u
    unless ridge_axis='v'. Skillion: high side at v1."""
    u0 -= over; u1 += over; v0 -= over; v1 += over
    if ridge_axis == 'v':
        P = lambda u, v, z: F.P(v, u, z); u0, u1, v0, v1 = v0, v1, u0, u1
    else:
        P = lambda u, v, z: F.P(u, v, z)
    Q = [P(u0, v0, eave), P(u1, v0, eave), P(u1, v1, eave), P(u0, v1, eave)]
    vm = (v0 + v1) / 2; hw = (v1 - v0) / 2
    if kind == 'hip':
        ri = max((u1 - u0) / 2 - hw, 0.01); um = (u0 + u1) / 2; A = P(um - ri, vm, ridge); B = P(um + ri, vm, ridge)
        mb.face([Q[0], Q[1], B, A], m); mb.face([Q[2], Q[3], A, B], m)
        mb.face([Q[3], Q[0], A], m); mb.face([Q[1], Q[2], B], m)
    elif kind == 'hip0':  # hip at the u0 end, gable at the u1 end
        A = P(min(u0 + hw, u1), vm, ridge); B = P(u1, vm, ridge)
        mb.face([Q[0], Q[1], B, A], m); mb.face([Q[2], Q[3], A, B], m)
        mb.face([Q[3], Q[0], A], m); mb.face([Q[1], Q[2], B], gm)
    elif kind == 'gable':
        A = P(u0, vm, ridge); B = P(u1, vm, ridge)
        mb.face([Q[0], Q[1], B, A], m); mb.face([Q[2], Q[3], A, B], m)
        mb.face([Q[3], Q[0], A], gm); mb.face([Q[1], Q[2], B], gm)
    elif kind == 'skillion':
        R = [P(u0, v0, eave), P(u1, v0, eave), P(u1, v1, ridge), P(u0, v1, ridge)]; mb.face(R, m)
        D = [P(u0, v0, eave - 0.2), P(u1, v0, eave - 0.2), P(u1, v1, ridge - 0.2), P(u0, v1, ridge - 0.2)]
        for i in range(4):
            j = (i + 1) % 4; mb.face([D[i], D[j], R[j], R[i]], fascia)
        mb.face(D[::-1], soffit); return
    elif kind == 'flat':
        T = [P(u0, v0, ridge), P(u1, v0, ridge), P(u1, v1, ridge), P(u0, v1, ridge)]; mb.face(T, m)
        for i in range(4):
            j = (i + 1) % 4; mb.face([Q[i], Q[j], T[j], T[i]], fascia)
        mb.face(Q[::-1], soffit); return
    D = [P(u0, v0, eave - 0.22), P(u1, v0, eave - 0.22), P(u1, v1, eave - 0.22), P(u0, v1, eave - 0.22)]
    for i in range(4):
        j = (i + 1) % 4; mb.face([D[i], D[j], Q[j], Q[i]], fascia)
    mb.face(D[::-1], soffit)


def window(mb, p, q, a, b, sill, head, glass='glass', frame='paint_white', out=0.04, fw=0.07):
    """Window on wall p->q (outward normal to the right), from a to b metres along it."""
    p = np.array(p[:2], float); q = np.array(q[:2], float); d = (q - p) / np.linalg.norm(q - p); n = np.array([d[1], -d[0]])
    A = p + d * a + n * out; B = p + d * b + n * out
    mb.face([(*A, sill), (*B, sill), (*B, head), (*A, head)], glass)
    for (x0, x1, z0, z1) in ((a, b, sill - fw, sill), (a, b, head, head + fw), (a - fw, a, sill - fw, head + fw),
                             (b, b + fw, sill - fw, head + fw)):
        P0 = p + d * x0 + n * (out + 0.03); P1 = p + d * x1 + n * (out + 0.03)
        mb.face([(*P0, z0), (*P1, z0), (*P1, z1), (*P0, z1)], frame)
