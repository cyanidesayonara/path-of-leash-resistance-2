"""Cuts view/fonts/BarriLetters.ttf, the barris' names in raised letters
(view/barri_sign.gd), out of Bricolage Grotesque's extra bold: capitals only,
each outline in one piece, as Godot's TextMesh cannot triangulate strokes that
cross. Every letter has a fatter twin at BACKING + its code, the dark backing
that stands behind it.

    pip install fonttools skia-pathops && python tools/cut_letters.py
"""

import pathops
from fontTools import subset
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

SOURCE = "ui/fonts/BricolageGrotesque.ttf"
OUT = "view/fonts/BarriLetters.ttf"
LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZÀÈÉÍÏÒÓÚÜÇ·- "
BACKING = 0xE000  # private use
FATTER = 0.075  # of the em, each way
STUBBORN = {"J": 0.078}  # an outline the engine cannot fill at FATTER


def outline(glyphs, name, fatter=0.0):
    path = pathops.Path()
    glyphs[name].draw(path.getPen(glyphSet=glyphs))
    path.simplify(fix_winding=True)
    if fatter:
        edge = pathops.Path(path)
        edge.stroke(fatter * 2, pathops.LineCap.BUTT_CAP, pathops.LineJoin.ROUND_JOIN, 4)
        edge.convertConicsToQuads()
        path = pathops.op(path, edge, pathops.PathOp.UNION, fix_winding=True)
        path.simplify(fix_winding=True)
    pen = TTGlyphPen(None)
    # coarse enough that no two points sit on top of each other
    path.draw(Cu2QuPen(pen, 2.0, reverse_direction=False))
    return pen.glyph()


def main():
    font = TTFont(SOURCE)
    font = instantiateVariableFont(font, {"wght": 800, "opsz": 96, "wdth": 100})
    options = subset.Options()
    options.layout_features = []
    options.name_IDs = ["*"]
    options.hinting = False
    cutter = subset.Subsetter(options)
    cutter.populate(text=LETTERS)
    cutter.subset(font)
    glyphs = font.getGlyphSet()
    cmap = font.getBestCmap()
    em = font["head"].unitsPerEm
    made = {}
    for code, name in cmap.items():
        fatter = STUBBORN.get(chr(code), FATTER) * em
        made[name] = (code, outline(glyphs, name), outline(glyphs, name, fatter))
    order = font.getGlyphOrder()
    glyf = font["glyf"]
    for name, (code, plain, fat) in made.items():
        twin = name + ".back"
        order.append(twin)
        glyf.glyphs[name] = plain
        glyf.glyphs[twin] = fat
        font["hmtx"][twin] = font["hmtx"][name]
        for table in font["cmap"].tables:
            if table.isUnicode():
                table.cmap[BACKING + code] = twin
    font.setGlyphOrder(order)
    glyf.glyphOrder = order
    for name in list(made) + [n + ".back" for n in made]:
        glyf[name].recalcBounds(glyf)
        width = font["hmtx"][name][0]
        font["hmtx"][name] = (width, getattr(glyf[name], "xMin", 0) or 0)
    for record in font["name"].names:
        if record.nameID in (1, 3, 4, 6, 16):
            record.string = "BarriLetters" if record.nameID == 6 else "Barri Letters"
    font.save(OUT)


if __name__ == "__main__":
    main()
