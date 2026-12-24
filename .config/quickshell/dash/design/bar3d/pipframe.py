"""The gold frame round the current workspace's pip (Blender, headless).

Run: ARMOUR_GPU=1 blender -b --factory-startup -P pipframe.py -- <out_dir> [px_per_unit]

The old frame (bar/tab_selected.png) remade in the round, to the middle plate's measurements (midplate.py).
The frame IS the knot, and it keeps the old frame's outline: a bar standing out on each side with a loop at each
corner and a notch between. One heavy round gold band runs along a side as its bar (top and bottom on the plate's
rim), slants down and outward at the bar's end so the bar is a trapezoid, runs out to the corner, winds round an open eye, crosses itself and
runs on to the next bar. Inside it, lower down, a second rod of darker gold mirrors the bars: under each bar a
trapezoid pointing inward, so the two enclose a six-sided opening (top and bottom, over the plate's seat), with its
flat lying on the plate's inner bar and hiding it. The middle is open (FRAME_BED=1 puts a blackened bed in it).
One quarter is worked out and mirrored.
Lit by the bar's lights (warmed). Units: 1 = 1 logical bar px; the image is SIZE px square, frame in the centre.
"""
import bpy, math, sys, os
import numpy as np
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else "/tmp/pipframe"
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

# ------------------------------------------------------------------ shape (the plate's numbers)
CX, CZ = 228.0, -26.0          # where the plate's centre is, so the light falls the same
SIZE = 44.0
BW = float(os.environ.get("FRAME_BW", "3.7")); BH = BW * 0.48     # the band: width, height (a full round)
RO = float(os.environ.get("FRAME_RO", "17.2"))     # centre line of a side's bar: on the plate's rim
FT = float(os.environ.get("FRAME_FT", "4.6"))      # half a bar's length along its outer edge...
FB = float(os.environ.get("FRAME_FB", "8.0"))      # ...and where its slanting end lands on the corner's level: a trapezoid
FIL = 1.5                      # how far back each bend of the band is rounded
KZ = float(os.environ.get("FRAME_KZ", "12.3"))     # the level the band runs out to the corner at
KR = float(os.environ.get("FRAME_KR", "2.9"))      # it winds round the corner's eye at this radius
RI = float(os.environ.get("FRAME_RI", "9.6"))      # the inner line: centre line of its trapezoid's flat, on the plate's inner bar
KI = float(os.environ.get("FRAME_KI", "12.0"))     # ...and of its base and corners, further out, tucked under the band
IT, IB = 3.9, 6.5              # ...half its trapezoid's flat, and where the slant lands
IW = float(os.environ.get("FRAME_IW", "0")) or BW; IH = BH * 0.8      # ...the same round rod as the band (the plate's inner bar is 3.75 wide, from 7.75 to 11.5), sitting lower
BED = os.environ.get("FRAME_BED", "0") == "1"      # a blackened bed inside the inner line


def pdist(Q, poly):            # distance of points Q (N,2) to an open polyline
    d = np.full(len(Q), 1e9)
    for i in range(len(poly) - 1):
        s0 = np.array(poly[i], float); sv = np.array(poly[i + 1], float) - s0; qv = Q - s0
        u = np.clip((qv @ sv) / (sv @ sv + 1e-12), 0, 1)
        d = np.minimum(d, np.hypot(qv[:, 0] - u * sv[0], qv[:, 1] - u * sv[1]))
    return d


def beadh(d, w, h):
    return h * np.sqrt(np.clip(1 - (d / (w / 2)) ** 2, 0, 1))      # a half round


STEP = 0.1
n = int(SIZE / STEP) + 1
g = np.linspace(-SIZE / 2, SIZE / 2, n)
X, Z = np.meshgrid(g, g); P = np.stack([X.ravel(), Z.ravel()], 1)
ax, az = np.abs(P[:, 0]), np.abs(P[:, 1])
Q = np.stack([ax, az], 1)                                             # one quarter
c = KZ + KR                                                           # the corner's eye is at (c, c)
def bend(p, q, r, fil=None):   # the corner at q, rounded: a curve from fil before it to fil after it
    p, q, r = np.array(p, float), np.array(q, float), np.array(r, float)
    fil = fil or FIL
    s0 = q + (p - q) / np.linalg.norm(p - q) * fil; s1 = q + (r - q) / np.linalg.norm(r - q) * fil
    return [tuple((1 - s) ** 2 * s0 + 2 * s * (1 - s) * q + s * s * s1) for s in np.linspace(0, 1, 9)]


drop = bend((0, RO), (FT, RO), (FB, KZ)) + bend((FT, RO), (FB, KZ), (c, KZ))      # the bar's end slants down and out, then turns toward the corner
half = [(0.0, RO)] + drop + [(c + KR * math.sin(th), c - KR * math.cos(th)) for th in np.linspace(0, 0.75 * math.pi, 25)]     # a bar, its drop, and round the eye as far as the corner's diagonal
dA = pdist(Q, half)                                                   # the strand coming from the top side
dU = pdist(Q[:, ::-1], half)                                          # the same going on down the next side
hA = beadh(dA, BW, BH)
hU = beadh(dU, BW, BH)
ipts = [(0, RI), (IT, RI), (IB, KI), (KI, KI), (KI, IB), (RI, IT), (RI, 0)]      # the inner line, one quarter: the band's outline again, smaller
iline = [ipts[0]] + [q for i in range(1, len(ipts) - 1) for q in bend(ipts[i - 1], ipts[i], ipts[i + 1], 1.0)] + [ipts[-1]]
dIn = pdist(Q, iline)
hI = beadh(dIn, IW, IH)
band = (dA < BW / 2) | (dU < BW / 2)
inner = (dIn < IW / 2) & ~band
bed = BED & (np.maximum(ax, az) < KI) & ~band & ~inner
solid = band | inner | bed
h = np.where(band, 0.9 + np.maximum(hA, hU), np.where(inner, 0.25 + hI, 0.0))      # three levels: bed, inner square, band
print("reach", c + KR + BW / 2, "eye", KR - BW / 2)
kind = np.where(band, 0, np.where(inner, 1, 2))
verts = [Vector((CX + P[i, 0], -27.0 - h[i], CZ + P[i, 1])) for i in range(len(P))]
S = solid.reshape(n, n)
keep = S[:-1, :-1] & S[:-1, 1:] & S[1:, 1:] & S[1:, :-1]
faces = [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j, i in zip(*np.nonzero(keep))]
me = bpy.data.meshes.new("pipframe"); me.from_pydata(verts, [], faces); me.update()
ob = bpy.data.objects.new("pipframe", me); bpy.context.collection.objects.link(ob)
for p in me.polygons:
    p.use_smooth = True
    p.material_index = int(max(kind[vi] for vi in p.vertices))


def metal(name, base, rough, bump_s):
    m = bpy.data.materials.new(name); nt = m.node_tree; N = nt.nodes
    bs = N.get("Principled BSDF") or N.new("ShaderNodeBsdfPrincipled")
    bs.inputs["Metallic"].default_value = 1.0; bs.inputs["Base Color"].default_value = base; bs.inputs["Roughness"].default_value = rough
    tc = N.new("ShaderNodeTexCoord"); nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 1.6; nz.inputs["Detail"].default_value = 3.0
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = bump_s; bump.inputs["Distance"].default_value = 0.4
    nt.links.new(tc.outputs["Object"], nz.inputs["Vector"]); nt.links.new(nz.outputs["Fac"], bump.inputs["Height"]); nt.links.new(bump.outputs["Normal"], bs.inputs["Normal"])
    out = N.get("Material Output") or N.new("ShaderNodeOutputMaterial"); nt.links.new(bs.outputs["BSDF"], out.inputs["Surface"])
    return m


SILVER = os.environ.get("FRAME_METAL", "gold") == "silver"            # silver: bright polished silver, to stand off the plate's hammered steel
if SILVER:
    SB = tuple(float(v) for v in os.environ.get("FRAME_SILVER", "0.95,0.97,1.0").split(","))
    me.materials.append(metal("silver", SB + (1,), 0.32, 0.18))         # the band
    me.materials.append(metal("old_silver", (0.34, 0.38, 0.45, 1), 0.44, 0.30))     # the inner rod: darker, duller
else:
    me.materials.append(metal("gold", (0.95, 0.80, 0.44, 1), 0.30, 0.22))            # the band: pale gold
    me.materials.append(metal("old_gold", (0.42, 0.33, 0.14, 1), 0.46, 0.30))       # the inner rod: darker, duller
me.materials.append(metal("bed", (0.035, 0.035, 0.04, 1), 0.60, 0.25))          # the blackened bed

# ------------------------------------------------------------------ light + camera: as the bar's
world = bpy.data.worlds.new("w"); sc.world = world; world.use_nodes = True
bg = world.node_tree.nodes.get("Background") or world.node_tree.nodes.new("ShaderNodeBackground")
bg.inputs["Color"].default_value = (0.006, 0.009, 0.016, 1)
wo = world.node_tree.nodes.get("World Output") or world.node_tree.nodes.new("ShaderNodeOutputWorld")
world.node_tree.links.new(bg.outputs["Background"], wo.inputs["Surface"])
E = float(os.environ.get("ARMOUR_EXPOSURE", "1.0"))
WARM = os.environ.get("FRAME_LIGHT", "cold" if SILVER else "warm") == "warm"                # gold under the bar's cold light goes green; warm the lights for it
tint = (lambda c: (1.0, 0.93, 0.80)) if WARM else (lambda c: c)
sun_d = bpy.data.lights.new("sun", "SUN"); sun_d.energy = 6.0 * E; sun_d.angle = math.radians(4); sun_d.color = tint((0.72, 0.87, 1.0))
sun = bpy.data.objects.new("sun", sun_d)
sun.rotation_euler = Vector((0.62, 0.57, -0.54)).to_track_quat("-Z", "Y").to_euler()
sc.collection.objects.link(sun)


def strip(name, off, size, energy, color):
    w = 540 + size[0]
    ld = bpy.data.lights.new(name, "AREA"); ld.shape = "RECTANGLE"; ld.size, ld.size_y = w, size[1]
    ld.energy = energy * w / size[0]; ld.color = tint(color)
    lo = bpy.data.objects.new(name, ld); lo.location = (270 + off[0], off[1], off[2])
    lo.rotation_euler = (Vector((0, 0, -22)) - Vector((0, off[1], off[2]))).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(lo)


strip("sky", (-270, -640, 215), (210, 150), 0.42e6 * E, (0.78, 0.88, 1.0))
strip("low", (200, -640, -120), (260, 160), 0.22e6 * E, (0.40, 0.58, 0.75))
strip("fill", (120, -260, -160), (260, 160), 0.15e5 * E, (0.30, 0.50, 0.62))

cam_d = bpy.data.cameras.new("cam"); cam_d.type = "ORTHO"; cam_d.ortho_scale = SIZE; cam_d.clip_end = 3000
cam = bpy.data.objects.new("cam", cam_d); cam.location = (CX, -900, CZ)
cam.rotation_euler = (math.radians(90), 0, 0)
sc.collection.objects.link(cam); sc.camera = cam
sc.render.resolution_x = sc.render.resolution_y = int(SIZE * PPU)
sc.render.filepath = os.path.join(OUT, os.environ.get("FRAME_NAME", "pipframe") + ".png")
bpy.ops.render.render(write_still=True)
print("WROTE", sc.render.filepath)
