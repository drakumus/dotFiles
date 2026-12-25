"""The body font with a plain zero: the dot inside 0 is taken out. Everything else is untouched.
The family is renamed ("Dash Mono") so it installs beside the original and nothing else on the system changes."""
import sys, os, glob
from fontTools.ttLib import TTFont
from fontTools.pens.recordingPen import RecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.boundsPen import BoundsPen
out = sys.argv[1]
for path in sorted(glob.glob("/usr/share/fonts/TTF/JetBrainsMonoNerdFont-*.ttf")):
    f = TTFont(path); gs = f.getGlyphSet(); glyf = f["glyf"]; done = []
    for name in ("zero", "zero.dnom", "zero.numr"):
        if name not in glyf: continue
        rec = RecordingPen(); gs[name].draw(rec)
        contours, cur = [], []
        for op in rec.value:
            cur.append(op)
            if op[0] in ("closePath", "endPath"): contours.append(cur); cur = []
        if len(contours) != 3: continue                       # outer, counter, dot
        def area(c):
            p = RecordingPen(); p.value = c; b = BoundsPen(None); p.replay(b); x0, y0, x1, y1 = b.bounds; return (x1 - x0) * (y1 - y0)
        dot = min(contours, key=area)
        pen = TTGlyphPen(None); keep = RecordingPen(); keep.value = [op for c in contours if c is not dot for op in c]; keep.replay(pen)
        adv, lsb = f["hmtx"][name]; glyf[name] = pen.glyph(); f["hmtx"][name] = (adv, lsb); done.append(name)
    for rec_ in f["name"].names:
        s = rec_.toUnicode()
        s2 = s.replace("JetBrainsMono Nerd Font", "Dash Mono").replace("JetBrainsMono NF", "Dash Mono").replace("JetBrainsMonoNF", "DashMono").replace("JetBrainsMonoNerdFont", "DashMono")
        if s2 != s: rec_.string = s2
    dst = os.path.join(out, os.path.basename(path).replace("JetBrainsMonoNerdFont", "DashMono")); f.save(dst)
    print(os.path.basename(dst), done)
