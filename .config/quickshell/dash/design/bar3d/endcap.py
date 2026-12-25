"""The steel cap on a stone's end, and the knob the band of runes floats round (Blender, headless).

Run: ARMOUR_GPU=1 blender -b --factory-startup -P endcap.py -- <out_dir> [px_per_unit]

IN USE: KNOB_ONLY=2, which writes knob2.png -> bar/end-knob.png: no cap, just the knob set into the stone with a
collar where it meets it, drawn under the stone (CraftedBar.qml). The band's middle is then at image x 45.5.
The capped version described below (no KNOB_ONLY) was tried and dropped; KNOB_ONLY=1 is the knob without its collar.

The stones' ends are ragged; each is shod with a steel cap, like the chape on a scabbard: the metal comes over
the stone's face and rolls away round its end and over its top and bottom edges, so it reads as a shell over the end, not a plate
on it. Where it grips the stone it has a plain forged trim, straight down the stone. A round knob
stands out of the cap's end along the bar's centre line, toward the plate; the band of runes (RuneBand.qml) is
centred on the knob's shaft, between the collar at its root and the bead near its tip. The steel is the plates'
(plate3.py's steel()), and so is the hammering and the forged bead (midplate.py's).
Rendered for the left stone; the right one is this image mirrored.
HEAD=spear (with KNOB_ONLY=2), the day bar's: in the knob's place the head of Ornstein's spear, cross, guard and blade, pointing at the
plate -> bar/day/spear.png. Its shape is spear.npz, cut out of the wallpaper's model (solidt, Thingiverse 1458990, CC Attribution;
not in the repository). The model's blade is cut off at its base, so its point is made here.
Units: 1 = 1 logical bar px. The image is W x 62 px, laid over the bar window like the other pieces (y = -2).
In image px: the cap covers x CAP0..CAP1 (the stone's end belongs at STONE_X), the knob's shaft runs CAP1..TIP,
the band's middle is at BAND_X.
"""
import bpy, bmesh, math, random, sys, os
from mathutils import Vector, Matrix, noise as mn

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else "/tmp/endcap"
PPU = int(argv[1]) if len(argv) > 1 else 4
os.makedirs(OUT, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
if os.environ.get("ARMOUR_GPU") == "1":            # user-approved dGPU use for Blender renders
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "OPTIX"; prefs.get_devices()
    for d in prefs.devices:
        d.use = d.type == "OPTIX"
    sc.cycles.device = "GPU"; sc.cycles.samples = 256; sc.cycles.use_denoising = True
else:
    sc.cycles.device = "CPU"; sc.cycles.samples = 200; sc.cycles.use_denoising = True
sc.render.film_transparent = True
sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "Standard"

src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "plate3.py")).read()
exec(src[src.index("def steel():"):src.index("STEEL = steel()")])      # the plates' steel, so they cannot drift apart
STEEL = steel()

SPEAR = os.environ.get("HEAD") == "spear"
X0, W = 200.0, 150.0 if SPEAR else 76.0            # where the image's left edge is in the scene; its width
CZ = -26.0                     # the bar's centre line
CAP0, CAP1 = 12.0, 33.0        # the cap: its trimmed edge and its end, in image px
ROLL = 7.5                     # the radius of the corner between the cap's end and its bottom edge
STONE_X = 24.0                 # where the stone's ragged end belongs, under the cap
CAPT, CAPB = 0.0, -52.0        # its top and bottom: the bar's own, so the knob on the centre line (-26) is in the middle of it
KR = 9.5                       # the knob's radius
TIP = 66.0                     # where its shaft ends and its domed tip begins
BAND_X = 50.5                  # the middle of the band of runes


def add(name, bm, bevel=0.0, split=40):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    at = me.attributes.new("edgedist", "FLOAT", "POINT"); at.data.foreach_set("value", [99.0] * len(me.vertices))
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob); me.materials.append(STEEL)
    if bevel:
        b = ob.modifiers.new("bevel", "BEVEL"); b.width = bevel; b.segments = 4; b.limit_method = "ANGLE"; b.angle_limit = math.radians(40)
    else:
        e = ob.modifiers.new("split", "EDGE_SPLIT"); e.split_angle = math.radians(split)
    return ob


def box(name, x0, x1, z0, z1, y0, y1, bevel):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(x1 - x0, y1 - y0, z1 - z0), verts=bm.verts)
    bmesh.ops.translate(bm, vec=(X0 + (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), verts=bm.verts)
    return add(name, bm, bevel)


def rod(name, axis, a0, a1, r, centre, bevel=0.0, r1=None):          # a round bar along x or z
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=96, radius1=r, radius2=r if r1 is None else r1, depth=a1 - a0)
    if axis == "x":
        bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(90), 3, "Y"), verts=bm.verts)
        bmesh.ops.translate(bm, vec=(X0 + (a0 + a1) / 2, centre[0], centre[1]), verts=bm.verts)
    else:
        bmesh.ops.translate(bm, vec=(X0 + centre[0], centre[1], (a0 + a1) / 2), verts=bm.verts)
    return add(name, bm, bevel)


# the plates' hammering and forged bead, taken from the middle plate's generator
rnd = random.Random(23)


def smooth(v):
    v = max(0.0, min(1.0, v)); return v * v * (3 - 2 * v)


mid_src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "midplate.py")).read()
exec(mid_src[mid_src.index("CELL = 3.0"):mid_src.index("def field_sd(")])

FACE = -28.0                                                          # the cap's face (the plates' is at -25)


def cap(step=0.2):
    x_lo, x_hi = CAP0 - 1.0, CAP1 + 4.0
    nu, nv = int((x_hi - x_lo) / step) + 1, int((CAPT - CAPB + 2.0) / step) + 1
    verts, edist, inside = [], [], []
    for j in range(nv):
        z = CAPB - 1.0 + (CAPT - CAPB + 2.0) * j / (nv - 1)
        for i in range(nu):
            x = x_lo + (x_hi - x_lo) * i / (nu - 1)
            xin = CAP0                                                                           # the trimmed edge: straight
            xout = CAP1 + 2.5 * (1 - ((z - CZ) / 30.0) ** 2)                                     # the end: bowed out a little
            dr, db = xout - x, min(z - CAPB, CAPT - z)                                           # in from the end; in from the nearer of top and bottom
            dout = ROLL - math.hypot(ROLL - dr, ROLL - db) if dr < ROLL and db < ROLL else min(dr, db)      # ...round the corner between them
            din = x - xin
            inside.append(dout > 0 and din > 0)
            # the whole face is one curve, not a flat with a rounded edge: from the lip it swells and turns away over
            # the end (a quarter of an ellipse 17 wide and 11 deep), and likewise over the top and bottom edges
            prof = lambda dd, wd, depth: depth * (1 - math.sqrt(max(0.0, 1 - (1 - max(0.0, min(dd, wd)) / wd) ** 2)))
            roll = min(13.0, prof(dr, 17.0, 11.0) + prof(db, 10.0, 8.0))
            y = FACE + roll + hammer(x - 20.0, z - CZ) * 0.55 * smooth(dout / 4.0) - bead(max(din, 0.0), 2.8, 1.5) + 0.6 * math.exp(-((din - 3.4) / 0.5) ** 2)
            verts.append(Vector((X0 + x, y, z))); edist.append(din if din < 5.2 else 99.0)
    faces = [(j * nu + i, j * nu + i + 1, (j + 1) * nu + i + 1, (j + 1) * nu + i) for j in range(nv - 1) for i in range(nu - 1)
             if inside[j * nu + i] and inside[j * nu + i + 1] and inside[(j + 1) * nu + i + 1] and inside[(j + 1) * nu + i]]
    me = bpy.data.meshes.new("cap"); me.from_pydata(verts, [], faces); me.update()
    at = me.attributes.new("edgedist", "FLOAT", "POINT"); at.data.foreach_set("value", edist)
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new("cap", me); bpy.context.collection.objects.link(ob); me.materials.append(STEEL)


BARE = os.environ.get("KNOB_ONLY", "")                                 # "1": no cap, the knob set straight into the stone; "2": the same with a collar at the stone
if not BARE:
    cap()
else:                                                                 # the stone, unseen, so it shades the knob's root and shows in its polish
    st = box("stone", -60.0, STONE_X - 4.5, CAPB - 4.0, CAPT + 4.0, -29.0, 30.0, 0.0); st.visible_camera = False
KY = -15.0                                                            # the knob's axis: set back in the stone's thickness, behind the cap's face (-28), so it comes out of the rolled end
if not BARE:
    rod("collar", "x", CAP1 + 1.5, CAP1 + 5.5, KR + 2.6, (KY, CZ), 1.5)
elif BARE == "2" and not SPEAR:
    rod("collar", "x", STONE_X - 6.0, STONE_X + 5.0, KR + 2.4, (KY, CZ), 1.5)   # the collar at the knob's root
if SPEAR:
    import numpy as np
    SK, CROSS_X, PT0, PT1 = 1.60, 41.0, 30.0, 50.0                     # px per model unit; where the cross stands; the blade narrows to its point from PT0 to PT1
    z = np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), "spear.npz")); V, F = z["V"].copy(), z["F"]
    t = np.clip((V[:, 0] - PT0) / (PT1 - PT0), 0, 1); V[:, 1:] *= (1 - t ** 1.5)[:, None]
    F = F[(V[F, 0].min(1) > -30) & (V[F, 0].max(1) < PT1)]
    bm = bmesh.new(); vs = [bm.verts.new((X0 + CROSS_X + (a + 11.9) * SK, KY - d * SK, CZ + b * SK)) for a, b, d in V]
    for f in F:
        try: bm.faces.new([vs[i] for i in f])
        except ValueError: pass
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.002)
    for _ in range(3): bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.4, use_axis_x=True, use_axis_y=True, use_axis_z=True)      # the print's ripples
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); add("spear", bm, 0.0, 38)
elif BARE:                                                            # past the collar the knob is as long as the capped one's was; the band's middle (45.5) is the middle of that length
    TIP = 58.0
    rod("shaft", "x", 4.0, TIP, KR, (KY, CZ))
    rod("ringlet", "x", TIP - 2.4, TIP + 0.2, KR + 1.3, (KY, CZ), 1.1)
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=64, v_segments=32, radius=KR)
    bmesh.ops.scale(bm, vec=(0.42, 1, 1), verts=bm.verts); bmesh.ops.translate(bm, vec=(X0 + TIP, KY, CZ), verts=bm.verts)
    add("tip", bm, 0.0, 80)
else:
    rod("shaft", "x", (4.0 if BARE else CAP1 - 8.0), TIP, KR, (KY, CZ))
    rod("ringlet", "x", TIP - 3.6, TIP - 0.6, KR + 1.3, (KY, CZ), 1.2)    # a bead near the tip
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=64, v_segments=32, radius=KR)      # the domed tip
    bmesh.ops.scale(bm, vec=(0.42, 1, 1), verts=bm.verts); bmesh.ops.translate(bm, vec=(X0 + TIP, KY, CZ), verts=bm.verts)
    add("tip", bm, 0.0, 80)

# ------------------------------------------------------------------ light + camera: as the bar's
world = bpy.data.worlds.new("w"); sc.world = world; world.use_nodes = True
bg = world.node_tree.nodes.get("Background") or world.node_tree.nodes.new("ShaderNodeBackground")
bg.inputs["Color"].default_value = (0.006, 0.009, 0.016, 1)
wo = world.node_tree.nodes.get("World Output") or world.node_tree.nodes.new("ShaderNodeOutputWorld")
world.node_tree.links.new(bg.outputs["Background"], wo.inputs["Surface"])
E = float(os.environ.get("ARMOUR_EXPOSURE", "1.0"))
sun_d = bpy.data.lights.new("sun", "SUN"); sun_d.energy = 6.0 * E; sun_d.angle = math.radians(4); sun_d.color = (0.72, 0.87, 1.0)
sun = bpy.data.objects.new("sun", sun_d)
sun.rotation_euler = Vector((0.62, 0.57, -0.54)).to_track_quat("-Z", "Y").to_euler()
sc.collection.objects.link(sun)


def strip(name, off, size, energy, color):
    w = 540 + size[0]
    ld = bpy.data.lights.new(name, "AREA"); ld.shape = "RECTANGLE"; ld.size, ld.size_y = w, size[1]
    ld.energy = energy * w / size[0]; ld.color = color
    lo = bpy.data.objects.new(name, ld); lo.location = (270 + off[0], off[1], off[2])
    lo.rotation_euler = (Vector((0, 0, -22)) - Vector((0, off[1], off[2]))).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(lo)


strip("sky", (-270, -640, 215), (210, 150), 0.42e6 * E, (0.78, 0.88, 1.0))
strip("low", (200, -640, -120), (260, 160), 0.22e6 * E, (0.40, 0.58, 0.75))
strip("fill", (120, -260, -160), (260, 160), 0.15e5 * E, (0.30, 0.50, 0.62))
# One light of the cap's own: a tall narrow one out beyond its end, a little in front. A polished curve is read by
# what it reflects: this puts a bright line down the roll, with the dark of the turn after it, so the metal is seen
# to bend over the end.
ed = bpy.data.lights.new("edge", "AREA"); ed.shape = "RECTANGLE"; ed.size, ed.size_y = 14, 220
ed.energy = (0.35 if SPEAR else 1.0) * float(os.environ.get("CAP_EDGE", "9e4")) * E; ed.color = (0.80, 0.90, 1.0)
eo = bpy.data.objects.new("edge", ed); eo.location = (X0 + CAP1 + 150, -150, CZ)
eo.rotation_euler = (Vector((X0 + CAP1, -24, CZ)) - eo.location).to_track_quat("-Z", "Z").to_euler()
sc.collection.objects.link(eo)

if SPEAR:                                                              # the blade is two long flats that face half up and half down: they mirror what is straight above and below
    for nm, dz, en in (("over", 260, 2.6e6), ("under", -260, 0.9e6)):
        ld = bpy.data.lights.new(nm, "AREA"); ld.shape = "RECTANGLE"; ld.size, ld.size_y = 420, 260
        ld.energy = float(os.environ.get("SPEAR_LIGHT", "0.25")) * en * E; ld.color = (0.78, 0.88, 1.0)
        lo = bpy.data.objects.new(nm, ld); lo.location = (X0 + 75, -70, CZ + dz); lo.rotation_euler = (Vector((X0 + 75, KY, CZ)) - lo.location).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(lo)

ZT, ZB = 2.0, -60.0
cam_d = bpy.data.cameras.new("cam"); cam_d.type = "ORTHO"; cam_d.ortho_scale = W; cam_d.clip_end = 3000
cam = bpy.data.objects.new("cam", cam_d); cam.location = (X0 + W / 2, -900, (ZT + ZB) / 2)
cam.rotation_euler = (math.radians(90), 0, 0)
sc.collection.objects.link(cam); sc.camera = cam
sc.render.resolution_x, sc.render.resolution_y = int(W * PPU), int((ZT - ZB) * PPU)
sc.render.filepath = os.path.join(OUT, ("spear.png" if SPEAR else "knob%s.png" % BARE) if BARE else "endcap.png")
bpy.ops.render.render(write_still=True)
print("WROTE", sc.render.filepath)
