"""last_touches.py SLUG IN.glb OUT.glb : small things the last look at the suburban grounds found, put on the finished model.
Plain python, once, after the ground's own polish.py; then face_right.py. Refuses to run twice on one file.
- traeger: the two teams' dugouts under the front of the stand (photos 06 and 07): a glazed screen in a white frame over a dark panel at each end, black
  posts and a black beam along the front; places read off photo 06 with its solved camera (screens at z 6.7, -4.0, -11.0 and -21.8, 1.1 m deep). The near
  dead gum's trunk bleached almost white up to its fork, its limbs grey (photo 07)
- riverway: the two dugouts by the race stand wholly on the field's side of the sign boards, which ran through them
- cazalys: the four vents in the plant hut show, their sloped sills catching the light (photo 03)
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glbkit import Kit, quad, box, beam
slug, IN, OUT = sys.argv[1:4]; k = Kit(IN); assert not any(m["name"].startswith("lt_") for m in k.j["materials"]), "already there"
def bx(x0, x1, y0, y1, z0, z1): return box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (abs(x1 - x0) / 2, 0, 0), (0, abs(y1 - y0) / 2, 0), (0, 0, abs(z1 - z0) / 2))
if slug == "traeger":
    k.paint("lt_black", (30, 30, 32), .6); k.paint("lt_frame", (214, 214, 208), .5); k.paint("lt_glass", (58, 68, 70), .12, .1); k.paint("lt_panel", (44, 44, 46), .8); k.paint("lt_bleached", (214, 205, 188), .95)
    SH = lambda V: np.stack([V[..., 0] + (V[..., 2] - 7.66) * .012, V[..., 1], V[..., 2]], -1)      # the stand stands 0.7 degrees off the model's north
    def add(m, *V): V = SH(np.concatenate(V)); k.add(m, V, uv=np.stack([V[..., 0] + V[..., 2], -V[..., 1]], -1), node="polish")
    B, F_, T = -71.88, -70.58, 2.10                       # the wall, the front posts, the underside of the stand's front step
    for a, b in ((6.55, -3.95), (-11.0, -21.8)):
        add("lt_black", beam((F_, T + .05, a), (F_, T + .05, b), .09, .12))
        for z in (a, b):
            add("lt_black", bx(F_ - .05, F_ + .05, 0, T + .1, z - .05, z + .05), bx(B, B + .06, 0, T, z - .03, z + .03), bx(B, F_, T - .04, T + .04, z - .03, z + .03), bx(B, F_, 1.02, 1.08, z - .03, z + .03))
            add("lt_panel", bx(B + .06, F_ - .05, .06, 1.02, z - .015, z + .015)); x0, x1, y0, y1 = B + .1, F_ - .09, 1.11, T - .07; add("lt_glass", bx(x0, x1, y0, y1, z - .008, z + .008))
            add("lt_frame", *[bx(x0, x1, y - .018, y + .018, z - .022, z + .022) for y in (y0, y1)], *[bx(x - .018, x + .018, y0, y1, z - .022, z + .022) for x in (x0, x1)])
    add("lt_black", bx(F_ - .035, F_ + .035, 0, T + .1, -7.33, -7.26))
    p = k.find("polish", "tr_pale")[0]; c = p.V.mean(1); print("trunk", k.move("polish", "tr_pale", lambda c: c[:, 1] < 4.05, "lt_bleached"), "of", len(c))
elif slug == "riverway":
    D = np.array([.68, 0, 0]); n = 0; assert k.find("stands", "lime")[0].V[..., 0].min() < -74, "already moved"
    def shift(V):
        global n; g = (V[:, 0] > -74.6) & (V[:, 0] < -71.8) & (V[:, 1] < 2.8) & (((V[:, 2] > -2.0) & (V[:, 2] < .56)) | ((V[:, 2] > 5.39) & (V[:, 2] < 8.0))); n += g.sum(); V[g] += D; return V
    for m in ("roof_cream", "lime"): k.bend("stands", m, shift)
    def posts(V):      # the shelters' posts, beams and benches lie between these depths, the race's frame does not
        global n; g = (V[:, 0] > -74.6) & (V[:, 0] < -71.85) & (V[:, 1] < 2.7) & (((V[:, 2] > -1.82) & (V[:, 2] < .42)) | ((V[:, 2] > 5.53) & (V[:, 2] < 7.77))); n += g.sum(); V[g] += D; return V
    k.bend("stands", "steel_dk", posts); print("moved", n)
elif slug == "cazalys":
    k.paint("lt_sill", (118, 121, 124), .7); print("sills", k.move("club", "cz_black", lambda c: (c[:, 0] > 71.8) & (c[:, 0] < 73.4) & (c[:, 2] > 62.6) & (c[:, 2] < 64.9) & (c[:, 1] > 2.3) & (c[:, 1] < 2.6), "lt_sill"))
k.save(OUT)
