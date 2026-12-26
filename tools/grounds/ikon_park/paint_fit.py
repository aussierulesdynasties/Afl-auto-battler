"""paint_fit.py SLUG IN.glb OUT.glb : the big painted surfaces fitted to the ground's own photo. Last step for a ground's own glb, after its polish.py; run it once on that result, never twice on its own.
A sunlit flat surface films at about (2.1, 2.0, 1.7) times its linear paint (the sun is warm), a wall that faces the sun at about 3 times. PAINT: material -> factor on its linear paint (red, green, blue).
  ikon_park   Robert Heathcote Stand's brick (165,100,60) in the sun on the 1994 aerial; concrete (188,184,178) against a roof of (239,239,229); the pale seats are SEAT_COLOURS "seat_ip_pale" in GroundModels.gd: grey-green (austadiums' photo of the Legends Stand, 2022)
  moorabbin   the junior pavilion's roof a brown tan (old-grandstands1);  the risers of the outer terrace face the sun, so a darker brown grey, to film near the 1997 aerial (168,155,118) from the field too; the steps under the blue seats weathered dark, so its two aisles do not read as white chairs
  windy_hill  terrace concrete weathered grey (the 1984 aerial: 133 against 217 for the white roofs), roofs off pure white
  whitten     standing area and terraces a neutral grey-pink (the 1986 aerial, colour of 193,179,168 and 163,156,149); the long walkway's roof (175,112,100) and the red boards on the south side a
              faded rust (205,150,136) with pale posts between the panels, and on the short one pale rails too (230,198,184), all off the same aerial"""
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb_edit import Ed, dec, enc
PAINT = {"ikon_park": dict(brick=(.36, .37, .32), timber=(.34, .29, .26), concrete=(.44, .45, .52), ip_step=(.46, .48, .58)),
         "moorabbin": dict(mb_tan=(.66, .58, .59), mb_kerb=(.38, .38, .305)),
         "windy_hill": dict(tread=(.50, .53, .63), steps=(.50, .53, .63), wh_conc=(.77, .83, 1.), wh_roofpale=(.61, .62, .71), wh_roofgrey=(.66, .67, .76)),
         "whitten": dict(apron_mat=(.75, .83, 1.05), rings_nw_mat=(.62, .63, .72), rings_se_mat=(.60, .60, .68), north_terrace_mat=(.62, .63, .72), south_bank_mat=(.58, .69, .90), bank_earth=(.80, .88, 1.05), ms_rust=(1.25, 1.32, 1.37))}
TIER = {"moorabbin": ("mb_conc", "mb_tier", (92, 91, 90), (12.3, 41.0, -16.0, -5.5))}      # steps under a block of seats: from, to, colour, box (stand's own t, t, s, s)
slug, src, dst = sys.argv[1:4]; e = Ed(src); done = []
for n, k in PAINT[slug].items():
    if n in e.names(): e.gain(n, k); done.append(n)
if slug in TIER and TIER[slug][0] in e.names():
    a, b, c, box = TIER[slug]; j = e.j; ka = e.names().index(a); np_ = 0
    O, U = np.array([-19.0, -93.1]), np.array([-48.1, 25.5]); U /= np.linalg.norm(U); V = np.array([-U[1], U[0]])      # the G.G. Huggins Stand's own axes (moorabbin/polish.py R0, tv, no), model x and z
    for nd in j["nodes"]:
        if "mesh" not in nd: continue
        m = j["meshes"][nd["mesh"]]
        for p in list(m["primitives"]):
            if p.get("material") != ka: continue
            P = e.acc(p["attributes"]["POSITION"]) + np.array(nd.get("translation", [0, 0, 0])); I = e.acc(p["indices"]).ravel() if "indices" in p else np.arange(len(P)); T = I.reshape(-1, 3); q = P[T].mean(1)[:, [0, 2]] - O; t, s = q @ U, q @ V; y = P[T].mean(1)[:, 1]
            hit = (t > box[0] - .02) & (t < box[1] + .02) & (s > box[2] - .02) & (s < box[3] + .02) & (y < 3.02) & (y > .3) | (abs(y - 3.01) < .003) & (s > -5.6) & (s < 6.1) & (t > -2) & (t < 56)      # the steps, and the walk behind the last row
            if not hit.any(): continue
            if b not in e.names(): j["materials"].append(dict(e.mat(a), name=b, pbrMetallicRoughness={"baseColorFactor": [round(float(x), 5) for x in dec(np.array(c))] + [1], "metallicFactor": 0, "roughnessFactor": .95}))
            for part, mat in ((T[~hit], ka), (T[hit], len(j["materials"]) - 1)):
                if not len(part): continue
                e.v.append(bytearray(part.astype("<u4").tobytes())); j["bufferViews"].append({"buffer": 0, "byteLength": part.size * 4, "target": 34963}); j["accessors"].append({"bufferView": len(e.v) - 1, "componentType": 5125, "count": int(part.size), "type": "SCALAR"}); m["primitives"].append(dict(p, indices=len(j["accessors"]) - 1, material=mat))
            m["primitives"].remove(p); np_ += int(hit.sum())
    done.append("%s %d triangles" % (b, np_))
if slug == "whitten" and "north_wall_1_mat" in e.names():
    for n, rails in (("north_wall_1_mat", 0), ("north_wall_2_mat", 3)):
        L = dec(np.asarray(e.tex(n).convert("RGB")).astype(float)); h, w = L.shape[:2]; red = L[..., 0] > 3 * L[..., 1]; L[red] *= np.array([1.05, 4.1, 5.0]); post = np.array([.66, .47, .41]); k = e.names().index(n); np_ = 0
        for p in (p for m in e.j["meshes"] for p in m["primitives"] if p.get("material") == k):
            P, N, uv, I = [e.acc(i) for i in (p["attributes"]["POSITION"], p["attributes"]["NORMAL"], p["attributes"]["TEXCOORD_0"], p["indices"])]; I = I.ravel().astype(int).reshape(-1, 3)
            for t in I:      # the street side of each panel: a post at both edges, rails across
                e_ = np.sort(np.linalg.norm(P[t] - P[np.roll(t, 1)], axis=1))
                if N[t, 2].mean() > -.9 or e_[0] < 2: continue
                q = uv[t] * [w, h]; x0, y0 = np.floor(q.min(0)).astype(int) - 1; x1, y1 = np.ceil(q.max(0)).astype(int) + 1; x0, y0 = max(x0, 0), max(y0, 0); yy, xx = np.mgrid[y0:min(y1, h), x0:min(x1, w)] + .5
                M = np.linalg.inv(np.c_[q, np.ones(3)].T); B = np.einsum("ij,jkl->ikl", M, np.stack([xx, yy, np.ones_like(xx)])); r = (B > -.02).all(0) & red[y0:y1, x0:x1]; c = P[t][:, 0]; c = (c - c.min()) / np.ptp(c); f, g = np.einsum("i,ikl->kl", c, B), np.einsum("i,ikl->kl", P[t][:, 1], B)
                ln = (f < .10) | (f > .90)
                if rails: ln |= (abs(f - .5) < .045) | np.any([abs(g - v) < .1 for v in (.3, 1.7, 3.2, 4.7)], 0)
                L[y0:y1, x0:x1][ln & r] = post; np_ += 1
        e.settex(n, __import__("PIL.Image", fromlist=["x"]).fromarray(np.clip(enc(L), 0, 255).round().astype("u1")), 92); done.append("%s %d panel halves" % (n, np_))
e.save(dst); print(slug, os.path.basename(dst), "fitted:", ", ".join(done))
