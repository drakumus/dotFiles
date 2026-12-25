"""Run any of the theme's Blender generators in GOLD, for the day theme. The generators themselves are not changed.

  ARMOUR_GPU=1 [the generator's own env] blender -b --factory-startup --python-exit-code 1 -P day.py -- <generator.py> <its args...>

Three things differ from the silver render:
  * the shared steel recipe (plate3.py's steel(), which every generator borrows) takes gold's colours, and its dark
    grounds go from blue-black to brown-black;
  * every light, and the world, is turned from the bar's cold light to the same strength of warm light, much as
    the live theme does it (Craft.js lc(), the shaders' `day`): here (r, g, b) -> (b, (g + b) / 2, r). Gold under cold
    light goes green;
  * nothing else: same models, same seeds, so the gold pieces lie exactly over the silver ones.
"""
import builtins, io, os, sys
import bpy

i = sys.argv.index("--")
gen = os.path.abspath(sys.argv[i + 1])
sys.argv = sys.argv[:i + 1] + sys.argv[i + 2:]

GOLD = (("(0.60, 0.66, 0.76)", "(0.74, 0.50, 0.17)"), ("(0.66, 0.72, 0.82)", "(0.86, 0.62, 0.25)"), ("(0.86, 0.93, 1.0)", "(0.94, 0.72, 0.36)"),
        ("(0.02, 0.025, 0.035)", "(0.030, 0.020, 0.010)"), ("(0.010, 0.012, 0.018)", "(0.016, 0.010, 0.006)"),
        ("(0.006, 0.007, 0.010)", "(0.010, 0.006, 0.004)"), ("(0.03, 0.04, 0.065)", "(0.050, 0.026, 0.012)"))


def gild(src):
    a = src.index("def steel():"); b = src.index("STEEL = steel()", a)
    s = src[a:b]
    for x, y in GOLD:
        assert x in s, x
        s = s.replace(x, y)
    return src[:a] + s + src[b:]


_open = builtins.open


def open_(path, *a, **k):
    if str(path).endswith("plate3.py"):
        return io.StringIO(gild(_open(path).read()))
    return _open(path, *a, **k)


builtins.open = open_
warm = lambda c: (c[2], (c[1] + c[2]) / 2, c[0])


def render(**k):
    for l in bpy.data.lights:
        l.color = warm(l.color)
    for w in bpy.data.worlds:
        for n in w.node_tree.nodes:
            if n.type == "BACKGROUND" and not n.inputs["Color"].links:
                c = n.inputs["Color"].default_value; n.inputs["Color"].default_value = (*warm(c), 1)
            if n.type in ("MIX_RGB", "MIX") and n.blend_type == "MULTIPLY":
                c = n.inputs[2].default_value; n.inputs[2].default_value = (*warm(c), 1)
    if os.environ.get("RIM_BLEND_GOLD"):
        bpy.ops.file.pack_all(); bpy.ops.wm.save_as_mainfile(filepath=os.environ["RIM_BLEND_GOLD"])
    return bpy.ops.render.render(**k)


src = _open(gen).read()
if gen.endswith("plate3.py"):
    src = gild(src)
assert "bpy.ops.render.render(" in src
src = src.replace("(0.03, 0.04, 0.065, 1)", "(0.050, 0.026, 0.012, 1)")      # rim.py's own copies of the dark ground (patina, polish)
src = src.replace("bpy.ops.render.render(", "_day_render(")
exec(compile(src, gen, "exec"), {"__name__": "__main__", "__file__": gen, "_day_render": render})
