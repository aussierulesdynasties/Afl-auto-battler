"""North Hobart's painted line, goals and fence as they stood in 1990-92, for tools/grounds/boundary/fit_boundary.py.

Fence: the model's own 1992 fence (world.json, traced from the 16 Feb 1992 aerial), evenly spaced all the way round.
Goals and line: the June 1990 Tasmania v Victoria broadcast at North Hobart Oval. Frames of the one high camera were
solved together (one camera spot; a turn, tilt and zoom a frame) from the scoreboard, two stands, the fence, the edges
of the boards on it, the centre square, the 40 m arcs and the posts. RUNOFF is how far the line's middle stood inside
the fence at each bearing (degrees round from the north-east goals towards Ryde Street), read off those frames.
Run: python boundary1990.py   then   python tools/grounds/boundary/fit_boundary.py
"""
import json, os
import numpy as np
from scipy.optimize import least_squares
from shapely.geometry import Polygon, Point, LineString
H = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.normpath(os.path.join(H, "..", "boundary", "traced", "north_hobart.json"))
GOALS = np.array([(48.9, -53.0), (-63.1, 54.1)]); N = 1440
# bearing, metres inside the fence, frame (seconds into the broadcast), how sure (m)
RUNOFF = [(22.6, 3.2, 3000, 0.6), (25.6, 2.9, 3000, 0.6), (28.9, 3.3, 3000, 0.6), (38.2, 3.1, 1100, 0.5), (39.4, 3.2, 1100, 0.5), (41.0, 3.4, 1100, 0.5),
 (42.5, 3.6, 1100, 0.5), (87.6, 4.4, 1046, 0.8), (90.0, 3.3, 1046, 0.8), (92.2, 2.3, 1046, 0.8), (126.2, 5.1, 476, 0.6), (126.3, 4.5, 1500, 0.5),
 (127.1, 5.2, 476, 0.6), (128.9, 5.0, 476, 0.6), (129.3, 4.6, 1500, 0.5), (130.0, 4.8, 476, 0.6), (131.7, 4.6, 1500, 0.5), (131.7, 4.7, 476, 0.6),
 (132.6, 4.7, 476, 0.6), (133.6, 4.3, 3310, 0.5), (133.8, 5.0, 476, 0.6), (135.3, 4.3, 3310, 0.5), (135.4, 4.5, 1500, 0.5), (137.3, 4.4, 3310, 0.5),
 (137.8, 4.4, 1500, 0.5), (139.1, 3.9, 3310, 0.5), (139.8, 4.6, 1500, 0.5), (141.1, 3.9, 3310, 0.5), (143.7, 3.7, 3310, 0.5), (152.1, 3.5, 3124, 0.6),
 (153.2, 3.8, 3124, 0.6), (154.0, 4.1, 3124, 0.6), (162.0, 4.0, 2576, 0.6), (163.1, 4.3, 2576, 0.6), (165.0, 4.4, 2576, 0.6), (166.5, 4.4, 2576, 0.6),
 (167.4, 3.7, 2576, 0.6), (188.1, 3.3, 4960, 0.4), (190.5, 3.2, 4960, 0.4), (193.7, 3.4, 4960, 0.4), (198.6, 3.8, 4960, 0.4), (202.3, 3.7, 4960, 0.4),
 (207.5, 3.7, 4960, 0.4), (212.2, 3.6, 4960, 0.4), (217.1, 3.4, 4960, 0.4), (220.5, 3.5, 4960, 0.4), (225.0, 3.4, 4960, 0.4), (227.8, 3.4, 4960, 0.4),
 (230.4, 3.3, 4960, 0.4), (232.0, 3.2, 4960, 0.4), (254.8, 3.4, 2505, 0.6), (256.1, 3.3, 2505, 0.6), (258.5, 3.0, 2505, 0.6), (260.3, 3.2, 2505, 0.6),
 (262.6, 3.1, 2505, 0.6), (263.9, 3.1, 2505, 0.6)]
SEEN = [(-8, 8), (20, 46), (85, 95), (123, 170), (173, 231), (252, 267)]   # bearings the broadcast shows; the rest is filled in
AT_GOAL = .4        # the line passes this far behind the middle of each goal line, as on the other traced grounds
f = json.load(open(os.path.join(H, "world.json")))["fences"][0]["xy"]; ring = Polygon([(p[0], -p[1]) for p in f]).exterior
mid = GOALS.mean(0); d = GOALS[0] - GOALS[1]; gx = np.hypot(*d) / 2; a = np.arctan2(d[1], d[0]); u = np.array([np.cos(a), np.sin(a)]); v = np.array([-u[1], u[0]])
def reach(t):       # the fence along a bearing
    D = np.cos(t) * u + np.sin(t) * v; g = LineString([mid, mid + 300 * D]).intersection(ring); g = min([g] if g.geom_type == "Point" else list(g.geoms), key=lambda p: p.distance(Point(mid))); return np.hypot(g.x - mid[0], g.y - mid[1])
T = np.radians(np.arange(0, 360, .5)); K = 12
def design(t): t = np.atleast_1d(t); return np.stack([np.ones_like(t)] + [q(k * t) for k in range(1, K + 1) for q in (np.cos, np.sin)], 1)
def d1(t): t = np.atleast_1d(t); return np.stack([0 * t] + [q for k in range(1, K + 1) for q in (-k * np.sin(k * t), k * np.cos(k * t))], 1)
def d2(t): t = np.atleast_1d(t); return np.stack([0 * t] + [q for k in range(1, K + 1) for q in (-k * k * np.cos(k * t), -k * k * np.sin(k * t))], 1)
A, A1, A2 = design(T), d1(T), d2(T); Tm = np.radians([r[0] for r in RUNOFF]); Rf = np.array([reach(t) for t in T])
B, B1 = design(Tm), d1(Tm); Rm = np.array([reach(t) for t in Tm]); dm = np.array([r[1] for r in RUNOFF]); sm = np.array([r[3] for r in RUNOFF])
slope = np.gradient(np.unwrap(np.r_[Rf, Rf, Rf]))[len(Rf):2 * len(Rf)] / np.radians(.5)
import scipy.ndimage as nd
slope = nd.gaussian_filter1d(slope, 8, mode="wrap"); cosf = np.cos(np.arctan2(slope, Rf)); cm = np.interp(np.degrees(Tm), np.degrees(T), cosf)   # along the bearing -> square to the fence
seen = np.zeros(len(T), bool); deg = np.degrees(T)
for p, q in SEEN: seen |= ((deg - p) % 360) <= (q - p)
fill = ~seen; mean = float(np.average(dm, weights=1 / sm ** 2))
def res(c):
    r = A @ c; rm = B @ c; r1, r2 = A1 @ c, A2 @ c; bend = (r * r + 2 * r1 * r1 - r * r2) / r ** 2            # below 0 = bends inwards
    g = (Rf - r) * cosf
    return np.r_[((Rm - rm) * cm - dm) / sm, (g[fill] - mean) / 1.0 * .25, np.minimum(bend - .12, 0) * 40, (A[0] @ c - gx - AT_GOAL) / .03, (A[len(T) // 2] @ c - gx - AT_GOAL) / .03, np.minimum(g - 1.6, 0) * 10]
s = least_squares(res, np.linalg.lstsq(A, Rf - 3, rcond=None)[0]); c = s.x; g = (Rf - A @ c) * cosf
print("mean run-off %.2f m; misses at the measured points: rms %.2f, worst %.2f m" % (mean, np.sqrt(np.mean(((Rm - B @ c) * cm - dm) ** 2)), np.abs((Rm - B @ c) * cm - dm).max()))
print("run-off every 15 deg from the north-east goals:", np.interp(np.arange(0, 360, 15), deg, g).round(1).tolist(), "narrowest %.2f at %.0f" % (g.min(), deg[g.argmin()]))
t = np.radians(np.arange(N) * 360 / N); r = design(t) @ c; line = mid + (r * np.cos(t))[:, None] * u + (r * np.sin(t))[:, None] * v
fence = np.array([ring.interpolate(i / N, normalized=True).coords[0][:2] for i in range(N)]); td = np.degrees(t); ls = np.zeros(N, bool)
for p, q in SEEN: ls |= ((td - p) % 360) <= (q - p)
J = {"slug": "north_hobart", "line": line.round(3).tolist(), "line_seen": [True] * N, "goals": GOALS.tolist(), "goals_how": ["measured", "measured"], "fence": fence.round(3).tolist(), "fence_seen": [True] * N,
 "source": "The ground as it stood in 1990-92. Goals and painted line: the June 1990 Tasmania v Victoria television broadcast at North Hobart Oval, 19 frames of its one high camera solved together from the scoreboard, two stands, the fence, "
           "the edges of the boards on it, the centre square, the 40 m arcs and the posts. Fence: the model's own 1992 fence, traced from the Land Tasmania aerial 1182_185 of 16 Feb 1992. That aerial shows no painted line (cricket season), but the "
           "straight edge of the mown grass across each end lies parallel to these goal lines, 155.0 m apart (these goals: %.1f m). Replaces the Google Earth trace of 8 Feb 2022, whose goals were turned about 8 degrees from the 1990 ones." % (2 * gx),
 "error_m": {"goals": "1 to 1.5 m", "line": "about 0.5 m where measured", "measured_bearings_deg": SEEN, "measured_share": round(float(ls.mean()), 3),
             "filled_in": "Everywhere else no frame shows the line: it runs smoothly between the measured stretches at about their mean run-off (%.1f m). Bearings are degrees round from the north-east goals towards Ryde Street." % mean},
 "frame": "The model's own metres (x east, z south), the 1992 aerial's frame.", "fence_how": "world.json fences[0], evenly spaced along its length."}
json.dump(J, open(OUT, "w", encoding="utf-8")); print("wrote", OUT)
