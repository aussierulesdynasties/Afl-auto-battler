"""Victoria Park, Abbotsford (2026): the whole ground in one go. python build.py OUT_DIR [part ...]"""
from parts import *
import time
if __name__ == "__main__":
    OUT = sys.argv[1]; want = sys.argv[2:] or ["field", "sherrin", "bobrose", "ryder", "outside"]; os.makedirs(OUT, exist_ok=True); t = time.time(); k = Model(OUT + "/_empty.glb"); paints(k); Z = Seats()
    k.P("vp_rib", (150, 142, 128), .75); k.P("vp_under", tex=grain((112, 112, 110), .06, [(6, .8), (50, .8)], 256, 71), size=3.0, rough=.95); k.P("vp_endbeam", (214, 218, 222), .6); k.P("vp_ply", tex=grain((112, 92, 74), .13, [(6, 1), (30, .7), (128, .6)], 256, 73), size=2.0, rough=.9)
    for m in want: __import__(m).build(k, Z); print(m, round(time.time() - t, 1), flush=True)
    used = {b for a, b, c in k.new}; k.j["materials"] = [m for m in k.j["materials"]]; k.save(OUT + "/victoria_park.glb"); os.remove(OUT + "/_empty.glb"); print(Z.save(OUT), sum(len(v[0]) for w in k.new.values() for v in w), "triangles", os.path.getsize(OUT + "/victoria_park.glb") // 1024, "KB")
