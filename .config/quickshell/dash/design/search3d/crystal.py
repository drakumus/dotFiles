"""Single stones from the timepiece, each alone on a clear ground, for use elsewhere in the dash. They are not redrawn
here: the locked timepiece is built as it is (design/locked-timepiece-2026-12-22/timepiece.py, night) and everything
but the one stone is hidden from the camera, so it is the same cut stone, lit and reflecting the same face.

  GEM=stone    (default) the long white minute stone at the quarter hour: the search's row selector, and the gems in
               the window frames' corners. Lit -> row-stone.png; GEM_LIT=0, dark -> row-stone-dark.png. 20 x 20 units.
  GEM=diamond  the blue hour diamond at 3 o'clock in its steel collar, lying on its side: the window frame's corner
               gem. GEM_LIT=1 (default) lit, with its bloom -> corner-gem-lit.png; GEM_LIT=0 dark -> corner-gem.png.
               34 x 34 units.

Run: ARMOUR_GPU=1 blender -b --factory-startup -P crystal.py -- <out_dir> [px_per_unit]
"""
import bpy, os, sys, math
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__))
GEM = os.environ.get("GEM", "stone")
GEM_LIT = os.environ.get("GEM_LIT", "1") == "1"
os.environ["TP_NIGHT"] = "1"; os.environ["TP_LAYER"] = "lit" if GEM_LIT else "base"
src = open(os.path.join(HERE, "..", "locked-timepiece-2026-12-22", "timepiece.py")).read()
exec(src[:src.index("span = 2 * (R + 12)")])           # the whole timepiece, up to its own camera and render

if GEM == "diamond":
    gx, gz = on_dial(3 / 12, 62.5); NEAR, BIG, SPAN = 6.0, 60.0, 34.0
    NAME = "corner-gem-lit.png" if GEM_LIT else "corner-gem.png"
else:
    gx, gz = on_dial(15 / 60, 91.2); NEAR, BIG, SPAN = 3.0, 30.0, 20.0
    NAME = "row-stone.png" if GEM_LIT else "row-stone-dark.png"
for o in bpy.data.objects:
    if o.type not in ("MESH", "CURVE"):
        continue
    cs = [o.matrix_world @ Vector(c) for c in o.bound_box]
    c = sum(cs, Vector()) / 8; size = max((a - b).length for a in cs for b in cs)
    if not (math.hypot(c.x - gx, c.z - gz) < NEAR and size < BIG):
        o.visible_camera = False                       # still lights and is reflected, but is not drawn

cam_d = bpy.data.cameras.new("cam"); cam_d.type = "ORTHO"; cam_d.ortho_scale = SPAN; cam_d.clip_end = 3000
cam = bpy.data.objects.new("cam", cam_d); cam.location = (gx, -900, gz); cam.rotation_euler = (math.radians(90), 0, 0)
sc.collection.objects.link(cam); sc.camera = cam
sc.render.resolution_x = sc.render.resolution_y = int(SPAN * PPU)
sc.render.filepath = os.path.join(OUT, NAME)
bpy.ops.render.render(write_still=True)
print("WROTE", sc.render.filepath)
