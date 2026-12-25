"""What goes out of the old model."""
import numpy as np


def clear(k, k2, parts):
    import plan
    from shapely.geometry import Polygon
    from shapely import contains_xy
    C = plan.RC; ring = Polygon(np.concatenate([C[n].p for n in ('N_back', 'O_back', 'T_back', 'W_back')])).buffer(0)
    H = lambda c: (c[:, 0] < -33) & (c[:, 2] < -3)      # the two heritage pavilions
    def keep(c):        # the street side of the two east stands: its low dark wall, columns, slab edge and glazing (no photo shows it, so it stays as it was)
        k = np.zeros(len(c), bool)
        for n, a, z in (('O_back', -2.6, 7.), ('T_back', -5.6, 8.)):
            s, d = C[n].at(c[:, [0, 2]]); k |= (s > (5. if n == 'O_back' else 9.)) & (s < C[n].L + 3) & (d > a) & (d < z)
        k |= (c[:, 0] > 92.5) & (c[:, 2] > 55) & (c[:, 2] < 84)        # the corner where the two meet, whole
        return k & (c[:, 0] > -20) & (c[:, 2] > -34)
    far = lambda c: ~H(c)
    LOW = dict(conc=5.9, dark=5.6, slab=8.1, glassm=17.); held = lambda m: (lambda c: ~H(c) & ~(keep(c) & (c[:, 1] < LOW[m]) & ((m != 'conc') | (c[:, 2] < 74)))) if m in LOW else far      # but for the row of posts that stood free in front of the Trumper with nothing on them
    def deep(c):        # well inside the backs of the four big stands: the old walls across the stands, the old screen
        s, d = C['W_back'].at(c[:, [0, 2]]); return contains_xy(ring.buffer(-.3), c[:, 0], c[:, 2]) & far(c) & ~((np.abs(d) < 3.5) & (c[:, 0] < -15))
    for kk in (k, k2):
        for p in list(kk.prims):
            if p.mat in ('conc', 'slab', 'dark', 'ribbon', 'roof', 'roofu', 'fascia', 'soffit', 'steel', 'glassroof', 'lamp', 'tower', 'headback', 'sbback', 'sbface', 'sbad', 'podium', 'fence', 'glassm', 'skyglass'): kk.drop(p.node, p.mat, held(p.mat))
        kk.drop('', 'wall', lambda c: (c[:, 2] < -30) & far(c)); kk.drop('', 'brick', lambda c: (c[:, 2] < -30) & far(c) | (c[:, 0] > -36) & (c[:, 2] < -84))
        for m in ('facade', 'facade2'): kk.drop('', m, deep)
        kk.drop('', 'wall', lambda c: (c[:, 0] < -22.2) & (c[:, 0] > -30) & (c[:, 2] > 125))       # half of the old pier between the Trumper and the Churchill, left hanging as a torn sheet
        kk.drop('', 'wall', lambda c: (c[:, 2] > 60) & (c[:, 1] > 19) & (np.abs(C['T_back'].at(c[:, [0, 2]])[1]) < 3.2) & (C['T_back'].at(c[:, [0, 2]])[0] > 11.2) & (C['T_back'].at(c[:, [0, 2]])[0] < 151))      # lay in the very plane of the Trumper's top windows, which flickered through it
        kk.drop('', 'facade', lambda c: (c[:, 0] > 102) & (np.abs(c[:, 2] + 21.6) < .4))       # what was left of the old end wall beside the screen
        kk.drop('', 'facade2', lambda c: (c[:, 0] > 84) & (c[:, 0] < 95) & (c[:, 2] > -62) & (c[:, 2] < -48))       # a fin of the old screen, left standing on its own
        for p in kk.prims:      # by its whole name: drop() goes by how a name starts, and glasst, glassd are the street glass of the two south stands
            if p.mat == 'glass': p.keep[:] = False
    # the Brewongle's outside wall stands a hand further out, clear of its top row
    W = C['W_front']
    def out(V): s, d = W.at(V[:, [0, 2]]); i = (d > 14) & (d < 16.4) & (s > 74) & (s < 146) & (V[:, 1] > 9); V = V.copy(); V[i][:, 0]; n = W.N(s) * (np.where(i, 16.4 - d, 0))[:, None]; V[:, 0] += n[:, 0]; V[:, 2] += n[:, 1]; return V
    k.bend('', 'wall', out)
    # the Trumper's street wall stops under its roof, whose back edge curves down over it
    def low(V): s, d = C['T_back'].at(V[:, [0, 2]]); i = (V[:, 2] > 60) & (V[:, 1] > 19) & (d > -4.6) & (d < 1.6) & (s > -3) & (s < C['T_back'].L + 3); V = V.copy(); V[i, 1] = np.minimum(V[i, 1], np.interp(d[i], [-4.6, -3.2, -1.9, -.8, 0.], [25.2, 24.8, 23.8, 22.3, 20.6]) - .12); return V
    for kk in (k, k2):
        for m in ('glasst', 'glassblk', 'cladl', 'spand', 'wall', 'facade'): kk.bend('SCG_exterior', m, low)
    if 'outside' in parts:          # the street side of the two west stands
        B = C['W_back']
        def street(c): s, d = B.at(c[:, [0, 2]]); return (d > -7) & (d < 14) & (c[:, 2] > -9) & (s > -1) & (s < 200) & (c[:, 0] < -15)
        for kk in (k, k2):
            for p in list(kk.prims): kk.drop(p.node, p.mat, street)
            kk.drop('', 'facade', lambda c: (c[:, 0] > -103) & (c[:, 0] < -78) & (c[:, 2] > -9) & (c[:, 2] < 0) & (c[:, 1] < 13))       # the old north end wall, which cut through the front rows two seats in from their end
            for m in ('wall', 'buff'): kk.drop('', m, lambda c: (c[:, 0] < -95) & (c[:, 2] > -9) & (c[:, 2] < 25))       # the old back wall that stood inside, across the open landings
    if 'heritage' in parts:         # both old pavilions, their rows, roofs and street walls
        old = lambda c: H(c) & ((c[:, 2] < -9) | (c[:, 0] > -84))
        for kk in (k, k2):
            for p in list(kk.prims):
                if p.mat in ('facade', 'wall', 'buff', 'glassm'): kk.drop(p.node, p.mat, old)
                elif p.mat.startswith(('hw', 'hroof', 'trim', 'btrim', 'hped', 'hgab', 'hfriz', 'hbal', 'hgreen', 'seath', 'colL', 'colM', 'ashlar')): kk.drop(p.node, p.mat)
                elif p.mat not in ('s_none',): kk.drop(p.node, p.mat, H)
