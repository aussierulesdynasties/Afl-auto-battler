"""birchall.py IN.glb OUT.glb : the "Birchall Suites" board over the west stand's stair at York Park, letters drawn here from the 2022 photo (University of Tasmania Stadium 2022 06). After polish.py, before face_right.py."""
import io, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from glbkit import Kit, box
S = 4; im = Image.new("RGB", (512 * S, 172 * S), (22, 16, 20)); d = ImageDraw.Draw(im); f = lambda n: ImageFont.truetype("C:/Windows/Fonts/ariblk.ttf", n * S); GOLD, DK = (226, 172, 64), (22, 16, 20)
def right(t, y, n, x1, w, fill, line):          # set to end at x1, squeezed to w wide
    b = f(n).getbbox(t); q = Image.new("RGBA", (b[2] - b[0] + 20 * S, b[3] - b[1] + 20 * S)); ImageDraw.Draw(q).text((10 * S - b[0], 10 * S - b[1]), t, font=f(n), fill=fill, stroke_width=line, stroke_fill=GOLD); q = q.resize((w * S, q.size[1])); im.paste(q, (x1 * S - w * S, y * S), q)
right("BIRCHALL", 14, 50, 348, 330, DK, 2 * S); right("SUITES", 74, 54, 348, 236, GOLD, 0)
s = lambda *p: [(x * S, y * S) for x, y in p]; d.rectangle([384 * S, 22 * S, 476 * S, 36 * S], fill=GOLD); d.polygon(s((388, 42), (472, 42), (466, 84), (430, 112), (394, 84)), fill=GOLD); d.polygon(s((398, 50), (462, 50), (457, 80), (430, 100), (403, 80)), fill=(74, 40, 24)); d.polygon(s((404, 54), (440, 58), (434, 74), (444, 92), (430, 98), (416, 78)), fill=(236, 206, 140)); d.rectangle([392 * S, 128 * S, 478 * S, 134 * S], fill=(222, 216, 206))
b = io.BytesIO(); im.resize((512, 172), Image.LANCZOS).save(b, "PNG", optimize=True)
k = Kit(sys.argv[1]); assert not any(m["name"] == "yp_birchall" for m in k.j["materials"]), "already there"; k.paint("yp_birchall", rough=.7, tex=b.getvalue())
c, u = np.array([-73.42, 93.42]), np.array([.807, .590]); n = np.array([-u[1], u[0]]); p = lambda s_, y, o=0.0: np.array([c[0] + u[0] * s_ + n[0] * o, y, c[1] + u[1] * s_ + n[1] * o]); y0, y1, w = 2.80, 3.62, 1.22
k.add("yp_steel_dk", box((p(0, (y0 + y1) / 2, .02)), (u[0] * w, 0, u[1] * w), (0, (y1 - y0) / 2, 0), (n[0] * .03, 0, n[1] * .03)), None, "yp_board"); o = .055
k.add("yp_birchall", [[p(-w, y0, o), p(w, y0, o), p(w, y1, o)], [p(-w, y0, o), p(w, y1, o), p(-w, y1, o)]], [[(0, 1), (1, 1), (1, 0)], [(0, 1), (1, 0), (0, 0)]], "yp_board"); k.save(sys.argv[2])
