"""Accor's fence and boundary in the oval lay-out, and the match's own entry for them (data/ground_boundaries.json "accor").

    python tools/grounds/accor/fence.py            (writes only the accor entry; the file is re-read just before)

The fence: a superellipse on the solved photo of the AFL game of 2011 (its east side), and today's aerial (the front rows, .75 m behind it). The painted line in the
same photo measures 160 x 120 m, so the match plays on the published 160 x 118 m.
"""
import json, math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); T = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
A, B, PW, ORDER = 84.35, 64.4, 2.45, 16      # half axes along and across, the power
OWN = lambda t: (np.abs(np.cos(t) / A) ** PW + np.abs(np.sin(t) / B) ** PW) ** (-1 / PW)      # t from the north goal towards the east
def series(f, order):
    t = np.linspace(0, 2 * math.pi, 4000, endpoint=False); D = np.stack([np.ones_like(t)] + [g(k * t) for k in range(1, order + 1) for g in (np.cos, np.sin)], 1); c = np.linalg.lstsq(D, f(t), rcond=None)[0]; c[2::2] = 0; e = D @ c - f(t)
    return [round(float(v), 4) for v in c], round(float(np.sqrt((e ** 2).mean())), 4), round(float(np.abs(e).max()), 4)
FC, F_RMS, F_MAX = series(OWN, ORDER)
def R(t): t = np.asarray(t, float); return FC[0] + sum(FC[2 * k - 1] * np.cos(k * t) for k in range(1, ORDER + 1))
def line(n=721): t = np.linspace(0, 2 * math.pi, n); r = R(t); return np.stack([r * np.sin(t), r * np.cos(t)], 1)      # (v, u): across, along
if __name__ == '__main__':
    row = [-0.4, 1.85, -80.0]; el = lambda t: 1 / np.sqrt((np.cos(t) / 80.) ** 2 + (np.sin(t) / 59.) ** 2); bc, b_rms, b_max = series(el, 12); t = np.radians(np.arange(0, 360, 10)); gap = R(t) - el(t); q = line(3601); s = np.abs(np.hypot(*np.diff(q, axis=0).T)).sum()
    e = {"frame": row, "goal_x": 78.7, "boundary": bc, "boundary_fit": {"order": 12, "rms_m": b_rms, "max_m": b_max}, "fence": FC, "fence_fit": {"order": ORDER, "rms_m": F_RMS, "max_m": F_MAX}, "runoff_m": {"min": round(float(gap.min()), 2), "max": round(float(gap.max()), 2)},
        "source": "The line: the published 160 x 118 m oval; the painted one in the solved photo of the AFL game of 2011 measures the same to 1 m or 2. Fence: a superellipse fitted to that photo and to the front rows on today's aerial (half axes %.2f and %.2f m, power %.2f; tools/grounds/accor/fence.py), so the boards stand on the real fence at the corners." % (A, B, PW)}
    p = os.path.join(T, 'data', 'ground_boundaries.json'); s0 = open(p, encoding='utf-8', newline='').read(); d = json.loads(s0); nl = '\r\n' if '\r\n' in s0 else '\n'
    dump = lambda d: (json.dumps(d, indent=1, ensure_ascii=ASC) + ('\n' if s0.endswith('\n') else '')).replace('\n', nl)
    ASC = True
    if dump(d) != s0: ASC = False
    assert dump(d) == s0, 'the file is not laid out as expected: nothing written'
    d['grounds']['accor'] = e; open(p, 'w', encoding='utf-8', newline='').write(dump(d)); print({k: v for k, v in e.items() if k != 'source'}); print('fence length', round(float(s), 1))
