"""The timepiece's stones for the day theme: garnet, the red of Ornstein's plume, with white light in them. The locked
timepiece (design/locked-timepiece-2026-12-22/timepiece.py) is run as it is; only the colours of its stones are changed.

  TP_LAYER=base|lit TP_LIGHT=crystal blender -b --factory-startup -P garnet.py -- timepiece <out_dir> 3     (timepiece2/tp-day-base.png, tp-day-lit.png)
  GEM_LIT=1|0 blender -b --factory-startup -P garnet.py -- crystal <out_dir> 12                             (panel/day/row-stone.png, row-stone-dark.png)
"""
import builtins, io, os, sys
i = sys.argv.index("--"); what = sys.argv[i + 1]; sys.argv = sys.argv[:i + 1] + sys.argv[i + 2:]
HERE = os.path.dirname(os.path.abspath(__file__)); D = os.path.join(HERE, "..")
SWAP = (("(0.012, 0.03, 0.12, 1)", "(0.16, 0.006, 0.008, 1)"),                                            # the hour crystals: body,
        ("(0.03, 0.16, 0.85, 1)", "(0.60, 0.014, 0.008, 1)"), ("(0.55, 0.82, 1.0, 1)", "(1.0, 0.27, 0.16, 1)"),      # and what burns in them, deep and bright
        ("(0.08, 0.30, 1.0), 1.25", "(0.85, 0.05, 0.03), 1.25"), ("(0.80, 0.93, 1.0), 2.6", "(1.0, 0.95, 0.90), 2.6"),
        ("(0.010, 0.018, 0.05)", "(0.060, 0.006, 0.006)"),
        ("(0.25, 0.32, 0.45, 1)", "(0.42, 0.30, 0.28, 1)"), ("(0.10, 0.30, 0.95, 1)", "(1.0, 0.66, 0.56, 1)"), ("(0.92, 0.96, 1.0, 1)", "(1.0, 0.97, 0.93, 1)"),    # the minute stones, lit: white, veined red
        ("(0.010, 0.012, 0.018, 1)", "(0.050, 0.005, 0.005, 1)"), ("(0.045, 0.052, 0.075, 1)", "(0.17, 0.016, 0.014, 1)"),                          # and dark
        ("(0.55, 0.75, 1.0, 1)", "(1.0, 0.93, 0.86, 1)"))                                                # the white bloom
_open = builtins.open


def redden(s):
    if os.environ.get("GARNET", "1") == "0":
        return s
    for a, b in SWAP:
        assert a in s, a
        s = s.replace(a, b)
    a = s.index('HALO = bpy.data.materials.new("halo")'); b = s.index("def gem_mat(", a); h = s[a:b]           # the blue bloom round a lit crystal
    import re
    m = re.search(r'_em\.inputs\["Color"\]\.default_value = \(([^)]*)\)', h); assert m, "halo colour"
    h = h.replace(m.group(0), '_em.inputs["Color"].default_value = (0.95, 0.10, 0.05, 1)')
    return s[:a] + h + s[b:]


def open_(path, *a, **k):
    return io.StringIO(redden(_open(path).read())) if str(path).endswith("timepiece.py") else _open(path, *a, **k)


builtins.open = open_
gen = os.path.abspath(os.path.join(D, "locked-timepiece-2026-12-22", "timepiece.py") if what == "timepiece" else os.path.join(D, "search3d", "crystal.py"))
src = open(gen).read()
if what == "crystal":
    src = src.replace('os.environ["TP_NIGHT"] = "1"; ', "")                                              # day: it lies in the gold face's light
exec(compile(src, gen, "exec"), {"__name__": "__main__", "__file__": gen})
