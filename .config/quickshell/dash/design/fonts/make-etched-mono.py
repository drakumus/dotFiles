"""Make a monospaced cut of the etched serif: every glyph in one cell, narrow ones centred, wide ones narrowed to fit.
Under the OFL the result may not carry the reserved name, so it is called "Etched Mono"."""
import sys
from fontTools.ttLib import TTFont
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
src, dst, CELL = sys.argv[1], sys.argv[2], int(sys.argv[3])
SB = 70                                            # least room each side of a glyph in its cell
f = TTFont(src); gs = f.getGlyphSet(); glyf = f["glyf"]; hmtx = f["hmtx"]
new = {}
for name in f.getGlyphOrder():
    bp = BoundsPen(gs); gs[name].draw(bp); b = bp.bounds
    pen = TTGlyphPen(None)
    if b is None:
        new[name] = (pen.glyph(), 0); continue
    w = b[2] - b[0]
    k = min(1.0, (CELL - 2 * SB) / w) if w > 0 else 1.0
    dx = (CELL - w * k) / 2 - b[0] * k             # centred in the cell
    gs[name].draw(TransformPen(pen, (k, 0, 0, 1, dx, 0)))
    new[name] = (pen.glyph(), int(round(b[0] * k + dx)))
for name, (g, lsb) in new.items():
    glyf[name] = g; hmtx[name] = (CELL, lsb)
f["hhea"].advanceWidthMax = CELL
f["post"].isFixedPitch = 1
if "OS/2" in f:
    f["OS/2"].xAvgCharWidth = CELL; f["OS/2"].panose.bProportion = 9
for t in ("fpgm", "prep", "cvt ", "hdmx", "VDMX", "LTSH", "kern", "GPOS", "GSUB", "DSIG"):
    if t in f: del f[t]
for rec in f["name"].names:
    if rec.nameID in (1, 4, 16): rec.string = "Etched Mono"
    elif rec.nameID == 6: rec.string = "EtchedMono-Regular"
    elif rec.nameID == 3: rec.string = "EtchedMono-Regular;derived"
f.save(dst); print("wrote", dst, "cell", CELL, "of", f["head"].unitsPerEm)
