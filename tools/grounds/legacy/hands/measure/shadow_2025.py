"""Grandstand roof and light tower heights from the 30 Oct 2025 Google Earth aerial (straight down, 970 m eye,
0.3062 m a pixel; ge_history.js capture, reference only). Pixel picks were read off 5x zoomed, gridded crops.

python3 tools/grounds/legacy/hands/measure/shadow_2025.py
"""
import math

LAT, DATE = -33.346, (2025, 10, 30)
S = 0.3062                                  # m a pixel
# north-east tower (the one beside the east car park): base, image of its head, its head's shadow on the turf
BASE, HEAD, HSHADOW = (1261, 900), (1288, 843), (1213, 947)
# grandstand: south-west corner of the roof and that corner's shadow on the paving south of the stand
ROOF_SW, ROOF_SW_SHADOW = (651, 910), (628, 949)


def sun_el(az):
    import datetime
    lat = math.radians(LAT); n = datetime.date(*DATE).timetuple().tm_yday; g = 2 * math.pi / 365 * (n - 1)
    dec = (0.006918 - 0.399912 * math.cos(g) + 0.070257 * math.sin(g) - 0.006758 * math.cos(2 * g)
           + 0.000907 * math.sin(2 * g) - 0.002697 * math.cos(3 * g) + 0.00148 * math.sin(3 * g))
    best = None
    for i in range(-7200, 7201):
        h = math.radians(i / 40)
        el = math.asin(math.sin(lat) * math.sin(dec) + math.cos(lat) * math.cos(dec) * math.cos(h))
        A = math.degrees(math.atan2(-math.sin(h), math.tan(dec) * math.cos(lat) - math.sin(lat) * math.cos(h))) % 360
        e = abs((A - az + 180) % 360 - 180)
        if el > 0 and (best is None or e < best[0]): best = (e, math.degrees(el))
    return best[1]


sx, sy = HSHADOW[0] - BASE[0], HSHADOW[1] - BASE[1]          # image y runs south
az = (math.degrees(math.atan2(sx, -sy)) + 180) % 360          # sun azimuth, deg from north (east positive)
el = sun_el(az)
L = math.hypot(sx, sy) * S
H = L * math.tan(math.radians(el))
lean = ((HEAD[0] - BASE[0]) / H, (HEAD[1] - BASE[1]) / H)     # px a metre of height
shad = (sx / H, sy / H)                                         # px a metre of height
print(f'sun azimuth {az:.1f} deg, elevation {el:.1f} deg; tower {H:.1f} m; lean {math.hypot(*lean) * S:.2f} m a metre')
d = (shad[0] - lean[0], shad[1] - lean[1]); u = (d[0] / math.hypot(*d), d[1] / math.hypot(*d))
v = (ROOF_SW_SHADOW[0] - ROOF_SW[0], ROOF_SW_SHADOW[1] - ROOF_SW[1])
along = v[0] * u[0] + v[1] * u[1]; across = -v[0] * u[1] + v[1] * u[0]
print(f'grandstand roof, south-west corner: {along / math.hypot(*d):.1f} m above the paving '
      f'(pick off the sun-minus-lean line by {across * S:.1f} m)')
for e in (-3, 3):   # a 3 px error in the tower base moves everything by this much
    L2 = (math.hypot(sx, sy) + e) * S; H2 = L2 * math.tan(math.radians(el)); r = H2 / H
    print(f'  base off by {e:+d} px: tower {H2:.1f} m, roof {along / math.hypot(*d) * r:.1f} m')
