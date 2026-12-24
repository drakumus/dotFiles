"""The search selector's crystal: one of the timepiece's lit white minute stones (the long one at the quarter hour, so
it lies along a row), alone on a clear ground, with its bloom. It is not redrawn here: the locked timepiece is
built as it is (design/locked-timepiece-2026-12-22/timepiece.py, night, every crystal lit) and everything but that
one crystal is hidden from the camera, so it is the same cut stone, lit and reflecting the same face.

Run: ARMOUR_GPU=1 blender -b --factory-startup -P crystal.py -- <out_dir> [px_per_unit]
Writes <out_dir>/row-stone.png, 20 x 20 units. The dash mirrors it for the row's other end.
"""
import bpy, os, sys, math
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__))
os.environ["TP_NIGHT"] = "1"; os.environ["TP_LAYER"] = "lit"
src = open(os.path.join(HERE, "..", "locked-timepiece-2026-12-22", "timepiece.py")).read()
exec(src[:src.index("span = 2 * (R + 12)")])           # the whole timepiece, up to its own camera and render

gx, gz = on_dial(15 / 60, 91.2)                        # the minute stone at the quarter
for o in bpy.data.objects:
    if o.type not in ("MESH", "CURVE"):
        continue
    cs = [o.matrix_world @ Vector(c) for c in o.bound_box]
    c = sum(cs, Vector()) / 8; size = max((a - b).length for a in cs for b in cs)
    if not (math.hypot(c.x - gx, c.z - gz) < 3.0 and size < 30.0):
        o.visible_camera = False                       # still lights and is reflected, but is not drawn

SPAN = 20.0
cam_d = bpy.data.cameras.new("cam"); cam_d.type = "ORTHO"; cam_d.ortho_scale = SPAN; cam_d.clip_end = 3000
cam = bpy.data.objects.new("cam", cam_d); cam.location = (gx, -900, gz); cam.rotation_euler = (math.radians(90), 0, 0)
sc.collection.objects.link(cam); sc.camera = cam
sc.render.resolution_x = sc.render.resolution_y = int(SPAN * PPU)
sc.render.filepath = os.path.join(OUT, "row-stone.png")
bpy.ops.render.render(write_still=True)
print("WROTE", sc.render.filepath)
