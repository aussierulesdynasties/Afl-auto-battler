"""The ground outside the Gabba: metres over the grass, and the two streets' kerbs on the stadium's side (26 Dec 2026).

Heights are from the fences' tops and the doors' sills in the solved street photos. Vulture Street from the photo along it and the drone photo over it. Both streets dip in the middle: Vulture
Street climbs west, four metres by the light tower; Stanley
Street climbs east past gate 9 and west to Main Street. Past the last house the photos show, the paving runs down to the
map's own level.
"""
import numpy as np
GS = np.array([(-262, 0), (-236, 3.), (-190, 3.1), (-150, 2.55), (-121, 2.55), (-103, 2.35), (-86, 2.1), (-60, 1.6), (0, .8), (45, .32), (57, .38), (64, .95), (72, 1.85), (79, 2.6), (84, 2.9), (88.5, 3.2), (96, 3.7), (106, 3.9), (114, 3.8), (152, 0)], float)
GN = np.array([(-150, .3), (-128, 1.), (-108, 2.3), (-84, 4.2), (-72, 4.7), (-57, 4.4), (-40, 3.5), (-21, 2.85), (0, 2.25), (24, 1.65), (45, .97), (58, .61), (76, .85), (89, 1.1), (99, 1.36), (106, 1.5), (113, 1.52), (116, 1.6), (123, 1.95), (132, 2.35), (138, 2.55), (156, 2.55), (200, 0)], float)
G, ROAD = 0., -.13      # the footpath's height is ground(); the road lies a kerb lower
KN = [(-150, -131.), (-137, -130), (-128, -125.6), (-112, -121.3), (-90, -117.3), (-80, -117.), (-74, -119), (-69, -118.6), (-55, -116), (-40, -113.4), (-20, -110.2), (0, -108.4), (20, -105.5), (40, -101.5), (56, -96.5), (68, -93.2), (80, -90.8), (90, -88.6), (100, -86.7), (110, -84.), (118, -82.7), (137, -80.), (155, -77.2), (175, -73.4), (200, -68.8)]      # Vulture Street
KS = [(-198.2, 5.), (-197.6, 30), (-197., 49), (-195.4, 54), (-190, 57), (-170, 61.2), (-150, 66.4), (-143.5, 69.2), (-131.6, 72.), (-120, 75.4), (-103, 80.2), (-86, 84.2), (-80, 90), (-73, 94.), (-60, 97.5), (-40, 101), (-20, 102.8), (0, 103.6), (20, 104.6), (35, 106.), (47, 109.5), (60, 112), (70, 113.2), (79, 114.4), (88, 113.), (100, 114.6), (137, 120.), (152, 122.4)]      # Main Street's corner, then Stanley Street


def ground(x, z):
    """How high the paving stands at plan x, z."""
    x, z = np.asarray(x, float), np.asarray(z, float); gs, gn = np.interp(x, GS[:, 0], GS[:, 1]), np.interp(x, GN[:, 0], GN[:, 1]); c = lambda v: np.clip(v, 0, 1)
    west, east = c((z - 5) / 32), c((z - 86) / 8); ks = np.where(x < 0, west, east) * (1 - c((-x - 30) / 14) * c((z - 118) / 36)); kn = np.where(x > 60, c((-z - 56) / 6), np.where(x < -40, c((-z - 30) / 30), c((-z - 50) / 10))); inner = np.where(x > 60, np.minimum(gs, 2.5), gs)
    return gn * kn + (inner + (gs - inner) * c((z - 104) / 9)) * ks
