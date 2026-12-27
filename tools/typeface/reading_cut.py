"""The reading cut (UI readability pass, 2026-12-23): ARD Signwriter 0.3 from 0.2,
glyph by glyph on the art agent's own outlines, like refine_numerals.py.

    python tools/typeface/reading_cut.py assets/fonts/ARDSignwriter-{Regular,Bold,Display}.ttf

Why: Regular's strokes were 106 units and Bold's 131, so a bold name hardly stood
out from the line under it, every block of text read as one grey mass, and the
counters of a, e, s and 8 closed up at 13 to 15 px. The capital B (its top corner
cut on the brush's slant, no waist) read as an 8.

What it changes, in font units (1000 per em):
  Regular  every stroke shaved to about 88, back to the letter's own height, then
           5% wider with 6 units more air: open counters, and Bold is half as
           heavy again beside it
  Bold     the same 5% wider and 4 units more air; its weight stays
  Display  its widths stay (the scoreboard's fits are made for them)
  B, D     all three cuts: the left corners squared; B gets a waist, so it is not an 8

Line heights are untouched. Run once: the version becomes 0.3, and a font already
at 0.3 is skipped. Needs fontTools, skia-pathops and ttfautohint-py.
"""

import sys
import tempfile
from pathlib import Path

import pathops
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

DONE = "Version 0.3"
# (units shaved off each side of a stroke, how much wider, extra air per letter)
CUTS = {"Regular": (10.5, 1.05, 6), "Bold": (0.0, 1.05, 4), "Display": (0.0, 1.0, 0)}


def poly(pts) -> pathops.Path:
    p = pathops.Path()
    pen = p.getPen()
    pen.moveTo(pts[0])
    for q in pts[1:]:
        pen.lineTo(q)
    pen.closePath()
    return p


def op(a, b, kind) -> pathops.Path:
    return pathops.op(a, b, kind, fix_winding=True, keep_starting_points=False)


def squared(p: pathops.Path, waist: bool) -> pathops.Path:
    """The left corners of B and D squared; `waist` nips B between its bowls."""
    x0, y0, x1, y1 = p.bounds
    arm = (x1 - x0) * 0.3
    for a, b in ((y1 - 60, y1), (y0, y0 + 60)):
        p = op(p, poly([(x0, a), (x0 + arm, a), (x0 + arm, b), (x0, b)]), pathops.PathOp.UNION)
    if waist:
        mid = y0 + (y1 - y0) * 0.555
        deep = (x1 - x0) * 0.135
        p = op(p, poly([(x1 + 4, mid + 62), (x1 - deep, mid), (x1 + 4, mid - 62)]), pathops.PathOp.DIFFERENCE)
    return p


def shaved(p: pathops.Path, d: float) -> pathops.Path:
    """`d` units off both sides of every stroke."""
    edge = pathops.Path(p)
    edge.stroke(2 * d, pathops.LineCap.BUTT_CAP, pathops.LineJoin.MITER_JOIN, 4)
    out = op(p, edge, pathops.PathOp.DIFFERENCE)
    return out if list(out.contours) else p


def recut(path: str) -> None:
    font = TTFont(path)
    names = font["name"]
    if (names.getDebugName(5) or "").startswith(DONE):
        print("%s is already at 0.3" % path)
        return
    style = str(names.getDebugName(2))
    shave, wide, air = CUTS[style]
    glyphs, glyf, hmtx = font.getGlyphSet(), font["glyf"], font["hmtx"]
    corner = {font.getBestCmap()[ord("B")]: True, font.getBestCmap()[ord("D")]: False}
    drawn, advance = {}, {}
    for g in font.getGlyphOrder():
        adv, _ = hmtx[g]
        if g == ".notdef":
            continue
        p = pathops.Path()
        glyphs[g].draw(p.getPen(glyphSet=glyphs))
        if not list(p.contours):
            advance[g] = round(adv * wide) + air if adv else adv
            continue
        p = pathops.simplify(p, fix_winding=True)
        x0, y0, x1, y1 = p.bounds
        if g in corner:
            p = squared(p, corner[g])
        # A full stop, comma or middle dot keeps its size: shaved, it would vanish.
        dot = min(x1 - x0, y1 - y0) < 150 and max(x1 - x0, y1 - y0) < 260
        if shave and not dot:
            p = shaved(p, shave)
        a0, b0, a1, b1 = p.bounds
        w = (x1 - x0) * (1.0 if dot else wide)
        new_adv = round(adv * wide) + air
        # The letter keeps the share of air it had on each side.
        left, right = x0, adv - x1
        room = new_adv - w
        at = room * (left / (left + right)) if left + right > 1 else room / 2.0
        sx, sy = w / (a1 - a0), (y1 - y0) / (b1 - b0)
        pen = TTGlyphPen(None)
        p.draw(TransformPen(Cu2QuPen(pen, max_err=0.8), (sx, 0, 0, sy, at - a0 * sx, y0 - b0 * sy)))
        drawn[g] = pen.glyph()
        advance[g] = new_adv
    for g, glyph in drawn.items():
        glyf[g] = glyph
    for g, adv in advance.items():
        glyph = glyf[g]
        if glyph.numberOfContours:
            glyph.recalcBounds(glyf)
        hmtx[g] = (adv, glyph.xMin if glyph.numberOfContours else 0)
    cmap = font.getBestCmap()
    figures = {advance[cmap[ord(c)]] for c in "0123456789"}
    assert len(figures) == 1, "the figures are no longer one width: %s" % figures
    for rec in names.names:
        if rec.nameID in (3, 5):
            names.setName(rec.toUnicode().split(";")[0].replace("0.2", "0.3"),
                          rec.nameID, rec.platformID, rec.platEncID, rec.langID)
    for table in ("fpgm", "prep", "cvt ", "gasp", "TTFA"):
        if table in font:
            del font[table]
    from ttfautohint import ttfautohint
    with tempfile.TemporaryDirectory() as tmp:
        plain = Path(tmp) / "plain.ttf"
        font.save(str(plain))
        ttfautohint(in_file=str(plain), out_file=path)
    print("%s: %d glyphs recut, figures %d wide" % (path, len(drawn), figures.pop()))


if __name__ == "__main__":
    for arg in sys.argv[1:]:
        recut(arg)
