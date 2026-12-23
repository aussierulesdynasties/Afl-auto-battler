"""The marks the game writes and ARD Signwriter 0.3 could not draw (2026-12-23):
0.4 from 0.3.

    python tools/typeface/more_marks.py assets/fonts/ARDSignwriter-{Regular,Bold,Display}.ttf

Why: "Kev Pollard's opinion of you: Wary → Neutral" and "Setanta Ó hAilpín" fell
back to another typeface for one character, mid line.

What it adds, all three cuts, from outlines the font already has:
  → ←            the up arrow, its stem shortened, laid on its side at the height
                 of the minus sign
  Á É Í Ó Ú ú    the letter under the accent of ó; a capital is painted shorter,
                 so the accent stays inside the line's height

What it mends: the nick 0.3 left in the top edge of Display's B and D, which
showed on the start-up sign. No other glyph changes, and line heights and widths
are untouched. Run once: the version becomes 0.4, and a font already at 0.4 is
skipped. Needs fontTools and ttfautohint-py.
"""

import sys
import tempfile
from pathlib import Path

from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

DONE = "Version 0.4"
# How long the arrow is, and the air at each end of it.
ARROW, AIR = 500, 40
# An accented capital's own height, and where its accent sits.
SHORT, ACCENT_AT, TOP = 600, 628, 760


def contours(font, ch) -> list:
    """The outlines of one character as lists of points (straight sides only)."""
    pen = DecomposingRecordingPen(font.getGlyphSet())
    font.getGlyphSet()[font.getBestCmap()[ord(ch)]].draw(pen)
    out = []
    for kind, args in pen.value:
        if kind == "moveTo":
            out.append([args[0]])
        elif kind == "lineTo":
            out[-1].append(args[0])
        elif kind == "qCurveTo":
            # Kept as its points: a curve becomes its own on-curve and control points.
            out[-1].append(("curve", args))
    return out


def moved(outline: list, how) -> list:
    return [[("curve", [how(q) for q in p[1]]) if p[0] == "curve" else how(p) for p in c] for c in outline]


def box(outline: list) -> tuple:
    pts = [q for c in outline for p in c for q in (p[1] if p[0] == "curve" else [p])]
    return min(p[0] for p in pts), min(p[1] for p in pts), max(p[0] for p in pts), max(p[1] for p in pts)


def add(font, ch: str, name: str, outline: list, advance: int) -> None:
    pen = TTGlyphPen(None)
    for c in outline:
        pen.moveTo(tuple(round(v) for v in c[0]))
        for p in c[1:]:
            if p[0] == "curve":
                pen.qCurveTo(*[tuple(round(v) for v in q) for q in p[1]])
            else:
                pen.lineTo(tuple(round(v) for v in p))
        pen.closePath()
    glyph = pen.glyph()
    order = font.getGlyphOrder()
    if name not in order:
        font.setGlyphOrder(order + [name])
    font["glyf"][name] = glyph
    glyph.recalcBounds(font["glyf"])
    font["hmtx"][name] = (round(advance), glyph.xMin)
    for table in font["cmap"].tables:
        if table.isUnicode():
            table.cmap[ord(ch)] = name


def arrows(font) -> None:
    up = contours(font, "↑")
    x0, y0, x1, y1 = box(up)
    cut = (y1 - y0) - ARROW
    # The stem's foot moves up; the head stays as drawn.
    up = moved(up, lambda p: (p[0], p[1] + (cut if p[1] < y0 + 60 else 0)))
    y0 += cut
    m = box(contours(font, "−"))
    middle, cx = (m[1] + m[3]) / 2.0, (x0 + x1) / 2.0
    right = moved(up, lambda p: (p[1] - y0 + AIR, middle - (p[0] - cx)))
    long = y1 - y0 + 2 * AIR
    add(font, "→", "arrowright", right, long)
    # Turned the other way round, points in the other order so it stays filled.
    left = [[c[0]] + c[:0:-1] for c in moved(right, lambda p: (long - p[0], p[1]))]
    add(font, "←", "arrowleft", left, long)


def accents(font) -> None:
    hmtx, cmap = font["hmtx"], font.getBestCmap()
    accent = max(contours(font, "ó"), key=lambda c: box([c])[1])
    ax0, ay0, ax1, ay1 = box([accent])
    for base, ch, name in (("A", "Á", "Aacute"), ("E", "É", "Eacute"), ("I", "Í", "Iacute"),
                           ("O", "Ó", "Oacute"), ("U", "Ú", "Uacute"), ("u", "ú", "uacute")):
        letter = contours(font, base)
        lx0, ly0, lx1, ly1 = box(letter)
        cx = (lx0 + lx1) / 2.0 - (ax0 + ax1) / 2.0
        if base.isupper():
            squash = SHORT / ly1
            letter = moved(letter, lambda p: (p[0], p[1] * squash))
            tall = (TOP - ACCENT_AT) / (ay1 - ay0)
            mark = moved([accent], lambda p: (p[0] + cx, ACCENT_AT + (p[1] - ay0) * tall))
        else:
            mark = moved([accent], lambda p: (p[0] + cx, p[1]))
        add(font, ch, name, letter + mark, hmtx[cmap[ord(base)]][0])


def flat_tops(font) -> set:
    """B and D with one straight top edge; the glyphs it touched."""
    touched = set()
    for ch in "BD":
        name = font.getBestCmap()[ord(ch)]
        outline = contours(font, ch)
        top = box(outline)[3]
        for c in outline:
            near = [p for p in c if p[0] != "curve" and p[1] > top - 8]
            if len(near) < 3:
                continue
            ends = (min(p[0] for p in near), max(p[0] for p in near))
            c[:] = [p for p in c if p not in near or p[0] in ends]
            touched.add(name)
        if name in touched:
            add(font, ch, name, outline, font["hmtx"][name][0])
    return touched


def mark(path: str) -> None:
    font = TTFont(path)
    names = font["name"]
    was = names.getDebugName(5) or ""
    if was.startswith(DONE):
        print("%s is already at 0.4" % path)
        return
    assert was.startswith("Version 0.3"), "run reading_cut.py first: %s is %s" % (path, was)
    before = {g: (font["hmtx"][g], font["glyf"][g].getCoordinates(font["glyf"])[0]) for g in font.getGlyphOrder()}
    touched = flat_tops(font) if names.getDebugName(2) == "Display" else set()
    arrows(font)
    accents(font)
    for g, (metric, points) in before.items():
        assert font["hmtx"][g] == metric, g
        assert g in touched or font["glyf"][g].getCoordinates(font["glyf"])[0] == points, g
    for rec in names.names:
        if rec.nameID in (3, 5):
            names.setName(rec.toUnicode().split(";")[0].replace("0.3", "0.4"),
                          rec.nameID, rec.platformID, rec.platEncID, rec.langID)
    # The old hints go; the whole font is hinted again as one.
    for table in ("fpgm", "prep", "cvt ", "gasp", "TTFA"):
        if table in font:
            del font[table]
    for g in font.getGlyphOrder():
        glyph = font["glyf"][g]
        if hasattr(glyph, "program"):
            glyph.program.fromBytecode(b"")
    from ttfautohint import ttfautohint
    with tempfile.TemporaryDirectory() as tmp:
        plain = Path(tmp) / "plain.ttf"
        font.save(str(plain))
        ttfautohint(in_file=str(plain), out_file=path)
    print("%s: 8 marks added, %d mended, %d glyphs as they were" % (path, len(touched), len(before) - len(touched)))


if __name__ == "__main__":
    for arg in sys.argv[1:]:
        mark(arg)
