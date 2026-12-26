"""Marrara Oval (TIO Stadium), Darwin, September 2025: the whole ground in one go. python build.py OUT_DIR [part ...]"""
from parts import *
import time
if __name__ == "__main__":
    OUT = sys.argv[1]; want = sys.argv[2:] or ["stand", "rear", "longcentre", "field", "outside"]; os.makedirs(OUT, exist_ok=True); t = time.time(); k = Model(OUT + "/_empty.glb"); paints(k); Z = Seats(); Z.places = []
    for m in want: n = sum(len(v[0]) for w in k.new.values() for v in w); __import__(m).build(k, Z); print(m, round(time.time() - t, 1), sum(len(v[0]) for w in k.new.values() for v in w) - n, flush=True)
    k.save(OUT + "/marrara.glb"); __import__("sign_backs").run(OUT + "/marrara.glb", ["mr_f_"]); os.remove(OUT + "/_empty.glb"); print(Z.save(OUT), sum(len(v[0]) for w in k.new.values() for v in w), "triangles", os.path.getsize(OUT + "/marrara.glb") // 1024, "KB")
