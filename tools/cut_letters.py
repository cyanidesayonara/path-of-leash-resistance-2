"""Cuts world/fonts/BarriLetters.ttf, the barris' names in raised letters
(view/barri_sign.gd), out of Bricolage Grotesque's bold: capitals only, each
outline in one piece, as Godot's TextMesh cannot triangulate strokes that cross.

    pip install fonttools skia-pathops && python tools/cut_letters.py
"""

import pathops
from fontTools import subset
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

SOURCE = "ui/fonts/BricolageGrotesque.ttf"
OUT = "world/fonts/BarriLetters.ttf"
LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZÀÈÉÍÏÒÓÚÜÇ·-' "


def outline(glyphs, name):
    path = pathops.Path()
    glyphs[name].draw(path.getPen(glyphSet=glyphs))
    path.simplify(fix_winding=True)
    pen = TTGlyphPen(None)
    # coarse enough that no two points sit on top of each other
    path.draw(Cu2QuPen(pen, 2.0, reverse_direction=False))
    return pen.glyph()


def main():
    font = TTFont(SOURCE)
    font = instantiateVariableFont(font, {"wght": 700, "opsz": 48, "wdth": 100})
    options = subset.Options()
    options.layout_features = []
    options.name_IDs = ["*"]
    options.hinting = False
    cutter = subset.Subsetter(options)
    cutter.populate(text=LETTERS)
    cutter.subset(font)
    glyphs = font.getGlyphSet()
    glyf = font["glyf"]
    for name in font.getBestCmap().values():
        glyf.glyphs[name] = outline(glyphs, name)
        glyf[name].recalcBounds(glyf)
        width = font["hmtx"][name][0]
        font["hmtx"][name] = (width, getattr(glyf[name], "xMin", 0) or 0)
    for record in font["name"].names:
        if record.nameID in (1, 3, 4, 6, 16):
            record.string = "BarriLetters" if record.nameID == 6 else "Barri Letters"
    font.save(OUT)


if __name__ == "__main__":
    main()
