"""swamp.py PART1.glb AERIAL.png HALF OUT.glb : the Big Swamp west of the ground was one bare brown sheet in the backdrop's ground picture. The aerial and photo 370 show bush, reeds,
dry clearings and open water. Each kind is found in the aerial (measured only) and painted with ONE plain tone of our own, soft at its edges; the walking paths drawn there stay."""
import io, json, struct, sys
import cv2, numpy as np
from PIL import Image
IN, AER, HALF, OUT = sys.argv[1], sys.argv[2], float(sys.argv[3]), sys.argv[4]
R, SPAN = 4096, 3000.0                                                       # the ground picture: 4096 px over 3,000 m, middle on the oval
b = open(IN, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]
raw = [B[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in j["bufferViews"]]; im = next(i for i in j["images"] if i.get("name") == "ground_baked")
g = np.asarray(Image.open(io.BytesIO(raw[im["bufferView"]])).convert("RGB")).astype("f4"); assert g.shape[:2] == (R, R)
l = cv2.blur(cv2.cvtColor(g / 255, cv2.COLOR_RGB2Lab), (5, 5)); ok = ((l[..., 2] > 9.5) & (l[..., 1] > -.6) & (l[..., 0] < 43)).astype("u1"); ok = cv2.morphologyEx(ok, cv2.MORPH_OPEN, np.ones((7, 7), "u1"))
c, lab, st, _ = cv2.connectedComponentsWithStats(cv2.morphologyEx(ok, cv2.MORPH_CLOSE, np.ones((13, 13), "u1"))); big = lab[1150, 833]; assert big, "no swamp at the seed"; m = lab == big      # the brown sheet round one point in the middle of it: the grey roads close it in
print("swamp", round(m.sum() * (SPAN / R) ** 2 / 1e4, 1), "ha, box", ((st[big, :4] * SPAN / R)[:2] - 1500).round(), (st[big, 2:4] * SPAN / R).round())
a = cv2.imread(AER); s = a.shape[0] / 2 / HALF; h = int(SPAN / 2 * s); o = a.shape[0] // 2; A = cv2.resize(a[o - h:o + h, o - h:o + h], (R, R), interpolation=cv2.INTER_AREA)
q = cv2.cvtColor(A.astype("f4") / 255, cv2.COLOR_BGR2Lab); L = q[..., 0]; sd = np.sqrt(np.maximum(cv2.blur(L * L, (7, 7)) - cv2.blur(L, (7, 7)) ** 2, 0)); S = cv2.GaussianBlur(q, (0, 0), 3)
water = cv2.morphologyEx(((S[..., 0] < 33) & (sd < 2.6)).astype("u1"), cv2.MORPH_OPEN, np.ones((7, 7), "u1")) > 0; dry = (S[..., 0] > 56) & ~water; bush = (S[..., 0] < 40) & ~water & ~dry
G = cv2.blur(cv2.cvtColor(g / 255, cv2.COLOR_RGB2Lab), (5, 5)); grn = cv2.morphologyEx(((G[..., 1] < -9) & (G[..., 2] > 12)).astype("u1"), cv2.MORPH_OPEN, np.ones((9, 9), "u1")); c, lab, st, _ = cv2.connectedComponentsWithStats(cv2.morphologyEx(grn, cv2.MORPH_CLOSE, np.ones((9, 9), "u1"))); sand = (S[..., 0] > 56) & (S[..., 1] > -3) & (S[..., 2] > 8); park = np.zeros((R, R), bool)
for x in range(1, c):                                                        # whole parks drawn bright green that are mostly dry sand in the aerial (a hectare or more)
    if st[x, 4] * (SPAN / R) ** 2 > 1e4:
        z = lab == x; f = sand[z].mean(); print("green field", ((st[x, 0] + st[x, 2] / 2) * SPAN / R - 1500).round(), ((st[x, 1] + st[x, 3] / 2) * SPAN / R - 1500).round(), "sand", f.round(2)); park |= z & (f > .4)
print("dry parks", round((park & ~m).sum() * (SPAN / R) ** 2 / 1e4, 1), "ha"); m = m | park
TONE = {"reed": (92, 88, 58), "bush": (48, 56, 38), "dry": (142, 126, 92), "water": (78, 88, 100)}; k = np.zeros((R, R, 3), "f4"); k[:] = TONE["reed"]; k[bush] = TONE["bush"]; k[dry] = TONE["dry"]; k[water] = TONE["water"]
for t, x in (("water", water), ("dry", dry), ("bush", bush)): print(t, round((x & m).sum() / m.sum(), 3))
k = cv2.GaussianBlur(k, (0, 0), 1.2); y = g @ np.array([.299, .587, .114], "f4"); path = cv2.GaussianBlur(((y > cv2.GaussianBlur(y, (0, 0), 25) + 12) & m).astype("f4"), (0, 0), .7)[..., None]
w = cv2.GaussianBlur(cv2.erode(m.astype("f4"), np.ones((3, 3))), (0, 0), 1.2)[..., None] * (1 - path.clip(0, 1)); out = (g * (1 - w) + k * w).clip(0, 255).astype("u1"); t = io.BytesIO(); Image.fromarray(out).save(t, "WEBP", quality=88, method=6); raw[im["bufferView"]] = t.getvalue()
bin_ = bytearray()
for v, r in zip(j["bufferViews"], raw): bin_ += b"\0" * (-len(bin_) % 16); v["byteOffset"] = len(bin_); v["byteLength"] = len(r); bin_ += r
bin_ += b"\0" * (-len(bin_) % 4); j["buffers"][0]["byteLength"] = len(bin_); J = json.dumps(j, separators=(",", ":")).encode(); J += b" " * (-len(J) % 4)
open(OUT, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(J) + len(bin_)) + struct.pack("<I4s", len(J), b"JSON") + J + struct.pack("<I4s", len(bin_), b"BIN\0") + bin_); print("picture", len(t.getvalue()), "bytes")
if len(sys.argv) > 5: cv2.imwrite(sys.argv[5], np.hstack([A[600:2100, 0:1500], out[600:2100, 0:1500, ::-1]]))
