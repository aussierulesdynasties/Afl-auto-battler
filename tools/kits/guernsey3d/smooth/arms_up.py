"""arms_up.py DIR CODE[,CODE...]: a finished cut with the arms up. DIR/<CODE>.json, .bin (arms_up.gd out) -> .new.json, .new.bin (arms_up.gd in).
1. The cloth's hold round the armholes, evened. Arms up, the armhole's edge ran in kinks: neighbouring points of the cloth followed the
   arm by unequal shares, and armhole.py's own evening (point to neighbour, 8 times) reaches nothing where the cut has a run of points
   under a millimetre apart. Here the shares spread like heat through the cloth, by the metre and not by the point. The collar keeps the
   body's own hold (no gap round the neck), and so does everything SOFT[1] from the armholes.
   Over the shoulder the strap takes the hold of the skin it lies on. It followed the upper arm by a tenth and the skin by four tenths, so
   with the arm up the shoulder dropped away and the strap stood 2 to 5 cm off it, with its far side showing through the gap.
2. The body's own skin steps up 11 mm where its own jumper began, at the armholes and at the neck. Our armholes and necks are wider, so
   the step stood on the bare shoulder as a ledge, in the armpit as torn folds with pale lines, and across the neck's edge as notches.
   BAND either side of that line the surface is laid the smoothest way that meets the rest (least bending), in every build."""
import sys, json, numpy as np
from scipy.sparse import coo_matrix, diags
from scipy.sparse.csgraph import connected_components
from scipy.sparse.linalg import splu
from scipy.spatial import cKDTree
SPREAD = .018           # how far a share spreads along the cloth (m)
SOFT = (.015, .04)      # full this near an armhole's edge, nothing from here on (m)
NECK = (.012, .05)      # nothing this near the neck's edge, full from here on (m)
TOP = (1.44, 1.6)       # the strap holds to the shoulder: not at all this high, fully from there up (m, standing)
STRAP = (.03, .10)      # fully this near an armhole's edge, not at all from here on (m)
COLLAR = (.005, .03)    # not at all this near the neck's edge, fully from here on (m)
RIDE = .035             # and how far that hold spreads along the cloth (m)
BAND = .022             # the skin laid anew this far either side of the body's own armhole (m)
def smst(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def read(d, c):
    at = json.load(open(f'{d}/{c}.json')); raw = open(f'{d}/{c}.bin', 'rb').read()
    def take(k):
        i = k.endswith('_i') or k.endswith('_b'); z = k.lstrip('c') if k[-1].isdigit() else k; vec = z[0] in 'vn' if z[-1].isdigit() else z[-1] == 'v'; m = 3 if vec or k.endswith('_i') else 4; p, n = at[k]; n = int(n) * (3 if vec else 1)
        return np.frombuffer(raw, '<i4' if i else '<f4', n, int(p)).reshape(-1, m)
    return {k: take(k) for k in at if k != 'shapes'}, int(at['shapes'])
def weld(v):
    k = np.round(v * 1e5).astype(np.int64); _, first, w = np.unique(k, axis=0, return_index=True, return_inverse=True); return first, w.ravel()
def rings(t):
    """The cloth's open edges, each the set of its points: two armholes, the neck and the hem."""
    e = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1); e = e[e[:, 0] != e[:, 1]]; u, c = np.unique(e, axis=0, return_counts=True); nb = {}
    for a, d in u[c == 1]: nb.setdefault(a, []).append(d); nb.setdefault(d, []).append(a)
    seen = set(); out = []
    for s in nb:
        if s in seen: continue
        todo = [s]; got = []
        while todo:
            x = todo.pop()
            if x not in seen: seen.add(x); got.append(x); todo += nb[x]
        if len(got) > 20: out.append(np.array(got))
    return out
def slopes(p, T, least=.02):
    """The surface's own slopes (cotangents) and each point's share of its area."""
    n = len(p); area = np.zeros(n); I = []; J = []; K = []; ar = np.linalg.norm(np.cross(p[T[:, 1]] - p[T[:, 0]], p[T[:, 2]] - p[T[:, 0]]), axis=1) / 2
    for i in range(3):
        o, u, v = T[:, i], T[:, (i + 1) % 3], T[:, (i + 2) % 3]; d1, d2 = p[u] - p[o], p[v] - p[o]
        cot = np.clip((d1 * d2).sum(1) / np.maximum(np.linalg.norm(np.cross(d1, d2), axis=1), 1e-12), least, 1 / least) / 2
        I += [u, v]; J += [v, u]; K += [cot, cot]; np.add.at(area, o, ar / 3)
    C = coo_matrix((np.concatenate(K), (np.concatenate(I), np.concatenate(J))), shape=(n, n)).tocsr()
    return diags(np.asarray(C.sum(1)).ravel()) - C, area
def solid(t): return t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
def even(p, T, X, pull, far=SPREAD):
    """X spread along the surface: (A + pull far^2 L) Y = A X."""
    L, A = slopes(p, solid(T)); A = np.maximum(A, 1e-10); lu = splu((diags(A) + diags(pull * far ** 2) @ L).tocsc()); Y = X.copy()
    for j in np.flatnonzero(X.any(0)): Y[:, j] = lu.solve(A * X[:, j])
    return Y
def shares(b, w, first): W = np.zeros((len(first), 64)); [np.add.at(W, (np.arange(len(first)), b[first, j]), w[first, j]) for j in range(4)]; return W
def four(Y):
    """The four strongest bones, all a point can hold."""
    q = np.argsort(-Y, 1, kind='stable')[:, :4]; z = np.maximum(np.take_along_axis(Y, q, 1), 0); return q.astype('<i4'), (z / z.sum(1, keepdims=True)).astype('<f4')
def under(q, v, t, W, k=12):
    """The shares W of the surface v, t at its nearest place to each point q."""
    c = cKDTree(v[t].mean(1)).query(q, k)[1]; best = np.full(len(q), np.inf); out = np.zeros((len(q), W.shape[1]))
    for j in range(k):
        x = t[c[:, j]]; a = v[x[:, 0]]; ab, ac, ap = v[x[:, 1]] - a, v[x[:, 2]] - a, q - a; dot = lambda i, o: (i * o).sum(1); den = np.maximum(dot(ab, ab) * dot(ac, ac) - dot(ab, ac) ** 2, 1e-18)
        y = (dot(ac, ac) * dot(ap, ab) - dot(ab, ac) * dot(ap, ac)) / den; z = (dot(ab, ab) * dot(ap, ac) - dot(ab, ac) * dot(ap, ab)) / den; b = np.clip(np.c_[1 - y - z, y, z], 0, None); b /= b.sum(1, keepdims=True)
        d = np.linalg.norm((v[x] * b[..., None]).sum(1) - q, axis=1); m = d < best; best[m] = d[m]; out[m] = (W[x[m]] * b[m][..., None]).sum(1)
    return out
def worn(first, k, T):
    """first, but of the points in one place one that T draws: the body's own may lie there undrawn, with another hold."""
    first = first.copy(); u = np.unique(T)[::-1]; first[k[u]] = u; return first
def hold(m, skin):
    na = len(m['shared_v']); v, b, w = (np.concatenate([m['shared_' + k], m['own_' + k]]) for k in 'vbw'); v = v.astype(float); w = w.astype(float); T = m['cloth_i']
    first, k = weld(v); first = worn(first, k, T); p = v[first]; used = np.unique(k[T]); W = shares(b, w, first)
    edge = rings(k[T]); arms = [r for r in edge if abs(p[r].mean(0)[0]) > .1]; neck = [r for r in edge if abs(p[r].mean(0)[0]) < .1 and p[r].mean(0)[1] > 1.4]
    assert len(arms) == 2 and len(neck) == 1, [p[r].mean(0) for r in edge]
    pull = (1 - smst(*SOFT, cKDTree(p[np.concatenate(arms)]).query(p)[0])) * smst(*NECK, cKDTree(p[neck[0]]).query(p)[0])
    n = np.full(len(p), -1); n[used] = np.arange(len(used)); Y = W.copy(); Y[used] = even(p[used], n[k[T]], W[used], pull[used])
    ride = smst(*TOP, p[:, 1]) * (1 - smst(*STRAP, cKDTree(p[np.concatenate(arms)]).query(p)[0])) * smst(*COLLAR, cKDTree(p[neck[0]]).query(p)[0]); ride = ride[used][:, None]
    S = under(p[used], m['v0'].astype(float), m['skin_i'], shares(*skin, np.arange(len(skin[0])))); Y[used] = even(p[used], n[k[T]], Y[used] * (1 - ride) + S * ride, ride[:, 0], RIDE); pull[used] = np.maximum(pull[used], ride[:, 0])
    q, z = four(Y); B = q[k]; Z = z[k]; keep = (pull < 1e-4)[k]; B[keep] = b[keep]; Z[keep] = w[keep]; moved = np.abs(Y - W).sum(1) / 2
    assert not ((moved[k][:na] > 1e-4) & np.isin(np.arange(na), T)).any(), 'a point the shared body owns would change'
    return B[na:], Z[na:], (moved[used] > 1e-3).sum(), moved[used].max()
def normals(v, w, T):
    N = np.zeros((w.max() + 1, 3)); c = np.cross(v[T[:, 1]] - v[T[:, 0]], v[T[:, 2]] - v[T[:, 0]]); [np.add.at(N, w[T[:, j]], c) for j in range(3)]; N = N[w]
    return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)
def calm(p, T, new, old, far=.004, most=.978):
    """new, but where one point's direction stands 12 degrees off those around it, and did not before, theirs: a triangle a millimetre
    wide has none worth keeping (a dark wedge at the back of the neck)."""
    unit = lambda a: a / np.maximum(np.linalg.norm(a, axis=1, keepdims=True), 1e-12); use = np.unique(T); n = np.full(len(p), -1); n[use] = np.arange(len(use)); one = np.ones(len(use))
    mean, was = (unit(even(p[use], n[T], x[use], one, far)) for x in (new, old)); odd = ((mean * new[use]).sum(1) < most) & ((was * old[use]).sum(1) > most); out = new.copy(); out[use[odd]] = mean[odd]; return out
def laid(p, t, d):
    """The points of the surface p, t nearer than BAND to the line (d: how near), as the smoothest surface that meets the rest:
    (which points move, their new places from any build's places)."""
    t = solid(t); t = t[(d[t] < BAND * 2.2).all(1)]; ids = np.unique(t); n = np.full(len(p), -1); n[ids] = np.arange(len(ids)); t = n[t]; s = p[ids]
    e = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1); u, c = np.unique(e, axis=0, return_counts=True)
    free = d[ids] < BAND; free[u[c == 1].ravel()] = False; free, fix = np.flatnonzero(free), np.flatnonzero(~free); now = s
    # measured a second time on the smooth surface: the step's own thin triangles would keep half of it
    for _ in range(2):
        L, A = slopes(now, t, .05); K = (L @ diags(1 / np.maximum(A, 1e-8)) @ L).tocsc()[free]; lu = splu(K[:, free]); now = s.copy(); now[free] = lu.solve(-(K[:, fix] @ s[fix]))
    return ids[free], lambda x: lu.solve(-(K[:, fix] @ x[ids[fix]]))
def unslid(old, new, ids, T):
    """new, its points ids moved in or out of the surface T and not along it: slid, the print on the cloth bends (Port's 1870).
    The corners of a triangle that this would turn over keep the whole move."""
    side = lambda x: np.cross(x[T[:, 1]] - x[T[:, 0]], x[T[:, 2]] - x[T[:, 0]]); n = normals(new, np.arange(len(new)), T)[ids]; d = (new - old)[ids]
    out = new.copy(); out[ids] = old[ids] + n * (d * n).sum(1, keepdims=True)
    for _ in range(8):
        over = np.unique(T[((side(out) * side(new)).sum(1) < 0)]); over = over[(out[over] != new[over]).any(1)]
        if not len(over): break
        out[over] = new[over]
    return out
def step(m, count):
    """The body's own skin stands 11 mm lower where its own jumper ended. Laid smooth round the armholes (bare skin) and round the neck
    (bare skin and the cloth on it, one surface): {'skin' or 'cloth': (rows that change, [points, normals, tangents] a build)}, the furthest."""
    f, w = weld(m['was_v']); q = m['was_v'][f].astype(float); e = np.sort(np.concatenate([w[m['was_i']][:, x] for x in ([0, 1], [1, 2], [2, 0])]), 1); u, c = np.unique(e, axis=0, return_counts=True)
    b = u[c == 1]; mid = q[b].mean(1); arm = (abs(mid[:, 0]) > .13) & (mid[:, 1] > 1.25) & (mid[:, 1] < 1.62); neck = (abs(mid[:, 0]) < .13) & (mid[:, 1] > 1.5) & (mid[:, 1] < 1.625)
    near = [cKDTree(np.concatenate([q[r[:, 0]] + (q[r[:, 1]] - q[r[:, 0]]) * x for x in np.linspace(0, 1, 5)])) for r in (b[arm], b[neck])]
    ns = len(m['v0']); na = len(m['shared_v']); v = np.concatenate([m['v0'], m['cv0']]).astype(float); f, w = weld(v); p = v[f]; skin = m['skin_i']; cloth = m['cloth_i'] - na + ns
    assert m['cloth_i'].min() >= na
    # the skin in pieces: the one with the head carries the bare neck; the rest near the neck lies under the cloth
    t = solid(w[skin]); g = coo_matrix((np.ones(2 * len(t)), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), shape=(len(p),) * 2); piece = connected_components(g, directed=False)[1]
    head = np.isin(piece, np.unique(piece[t.ravel()[p[t.ravel(), 1] > 1.7]])); d = [k.query(p)[0] for k in near]; inside = p[:, 1] > 1.4
    jobs = [laid(p, t[~head[t].any(1)], np.where(abs(p[:, 0]) > .12, d[0], 1)), laid(p, np.r_[t[head[t].all(1)], w[cloth][inside[w[cloth]].all(1)]], np.where(p[:, 1] < 1.64, d[1], 1))]
    round_neck = solid(np.r_[t[head[t].all(1)], w[cloth][inside[w[cloth]].all(1)]]); hit = np.zeros(len(p), bool)
    for ids, _ in jobs: hit[ids] = True
    # the bare skin's own hold, evened along the same line (its shares jump there: dimples with the arm up)
    bs, ws = m['skin_b'].copy(), m['skin_w'].copy(); sf, sw = weld(m['v0']); sf = worn(sf, sw, skin); W = shares(bs, ws, sf); st = solid(sw[skin]); st = st[(d[0][w[sf][st]] < BAND * 2.2).all(1) & ~head[w[sf][st]].any(1)]; use = np.unique(st); n = np.full(len(sf), -1); n[use] = np.arange(len(use))
    pull = 1 - smst(BAND * .8, BAND * 2, d[0][w[sf]]); pull[abs(p[w[sf], 0]) < .12] = 0; e = np.sort(np.concatenate([n[st][:, x] for x in ([0, 1], [1, 2], [2, 0])]), 1); u, c = np.unique(e, axis=0, return_counts=True); pull[use[u[c == 1].ravel()]] = 0
    Y = W.copy(); Y[use] = even(p[w[sf[use]]], n[st], W[use], pull[use]); q, z = four(Y); new = (pull > 1e-4)[sw] & (n >= 0)[sw]; bs[new] = q[sw][new]; ws[new] = z[sw][new]
    # under the cloth round the neck the skin goes where the cloth over it goes
    top = jobs[1][0]; under = np.setdiff1d(np.unique(t[~head[t].any(1)]), np.concatenate([jobs[0][0], top])); far, who = cKDTree(p[top]).query(p[under], 4); ok = far[:, 0] < .009; under, far, who = under[ok], far[ok], who[ok]
    share = 1 / (far + 1e-3) ** 2; share = share / share.sum(1, keepdims=True); hit[under] = True
    out = {}; tri = np.r_[skin, cloth]; touch = hit.copy(); a = w[tri]; touch[a[hit[a].any(1)]] = True; D = np.minimum(*d); fade = smst(BAND * .5, BAND, D)[w][:, None]; most = 0
    parts = (('skin', slice(0, ns), skin, '', 0), ('cloth', slice(ns, None), cloth, 'c', ns)); rows = {k: np.flatnonzero(touch[w[r]]) for k, r, *_ in parts}; res = {k: [] for k in rows}
    for k in range(count):
        x = np.concatenate([m[f'v{k}'], m[f'cv{k}']]).astype(float); y = x[f].copy(); old = y.copy()
        for ids, go in jobs: y[ids] = go(old)
        y = unslid(old, y, jobs[1][0], round_neck)
        y[under] += ((y - old)[top][who] * share[:, :, None]).sum(1); y = np.where(hit[w][:, None], y[w], x); most = max(most, np.linalg.norm(y - x, axis=1).max())
        for nm, r, tr, c, off in parts:
            i = rows[nm] + off; was, new = normals(x, w, tr)[i], normals(y, w, tr)[i]; n0 = m[f'{c}n{k}'][rows[nm]].astype(float); side = np.sign((was * n0).sum(1, keepdims=True))
            nn = side * new + (n0 - side * was) * fade[i]; nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-12)
            if nm == 'cloth':
                old = np.zeros((len(p), 3)); old[w[off:]] = m[f'cn{k}']; at = w[i]; now = old.copy(); now[at] = nn; same = (now[at] == nn).all(1, keepdims=True); nn = np.where(same, calm(p, solid(w[tr]), now, old)[at], nn)
            t0 = m[f'{c}t{k}'][rows[nm]].astype(float)
            tt = t0[:, :3] - nn * (t0[:, :3] * nn).sum(1, keepdims=True); tt /= np.maximum(np.linalg.norm(tt, axis=1, keepdims=True), 1e-12); res[nm].append((y[i], nn, np.c_[tt, t0[:, 3]]))
    return {k: (rows[k], res[k]) for k in rows}, (bs, ws), most
if __name__ == '__main__':
    d = sys.argv[1]
    for c in sys.argv[2].split(','):
        m, count = read(d, c); new, skin, far = step(m, count); B, Z, points, most = hold(m, skin); at = {}
        with open(f'{d}/{c}.new.bin', 'wb') as f:
            def put(k, a, t): a = np.ascontiguousarray(a, t); at[k] = [f.tell(), a.nbytes]; f.write(a.tobytes())
            put('own_b', B, '<i4'); put('own_w', Z, '<f4'); put('skin_b', skin[0], '<i4'); put('skin_w', skin[1], '<f4')
            for nm, p in (('skin', ''), ('cloth', 'c')):
                put(p + 'rows', new[nm][0], '<i4')
                for k, (v, n, t) in enumerate(new[nm][1]): put(f'{p}v{k}', v, '<f4'); put(f'{p}n{k}', n, '<f4'); put(f'{p}t{k}', t, '<f4')
        json.dump(at, open(f'{d}/{c}.new.json', 'w'))
        print(f"{c}: {points} cloth points follow the arm by a new share, the most by {most:.2f}; laid smooth: {len(new['skin'][0])} skin and {len(new['cloth'][0])} cloth points, the most by {far * 1e3:.0f} mm")
