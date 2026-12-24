"""The middle plate: the forged steel bar that carries the workspace pips (Blender, headless).

Run: ARMOUR_GPU=1 blender -b --factory-startup -P midplate.py -- <out_dir> [px_per_unit]

Same steel, hammering and light as the clock plate (plate3.py, whose steel() it borrows). A long bar with a sunk
dark field for the pips; each end is a crescent whose corners are drawn out into small horns. It is rendered at
its longest; the dash shows its left half and right half, pulled together to the width it needs.
Units: 1 = 1 logical bar px. x right, screen y -> -Z, camera looks along +Y.
"""
import bpy, math, random, sys, os, re
from mathutils import Vector, noise as mn

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else "/tmp/midplate"
PPU = int(argv[1]) if len(argv) > 1 else 2
os.makedirs(OUT, exist_ok=True)
rnd = random.Random(11)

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


def smooth(t):
    t = max(0.0, min(1.0, t)); return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ shape
CX, CZ = 228.0, -26.0          # centre
LH = 215.0                     # half length of the body; the horns reach REACH further
HB, HT, REACH = 19.5, 24.0, 13.0     # half height of the body, of the horn tips; how far the horns sweep out
FH, FEND = 10.5, LH - 23.0           # the sunk field: half height, half length (its ends are half rounds)
FR = FH


def hh(ax):                    # half height at |x|: the edges lift, slowly then faster, into the horns
    return HB + (HT - HB) * smooth((ax - (LH - 30.0)) / (30.0 + REACH)) ** 1.6


def xend(adz):                 # where the end is at |z|: a deep crescent
    return LH - 3.0 + (REACH + 3.0) * (adz / HT) ** 2.4


def zcres(ax):                 # the crescent the other way round: |z| of the end at |x|
    return HT * max(0.0, (ax - (LH - 3.0)) / (REACH + 3.0)) ** (1 / 2.4)


CELL = 3.0
CELLS = {}
for ci in range(-80, 81):
    for cj in range(-10, 11):
        a = rnd.uniform(0, 2 * math.pi); sl = rnd.uniform(0.012, 0.038)
        CELLS[(ci, cj)] = ((ci + rnd.uniform(0.1, 0.9)) * CELL, (cj + rnd.uniform(0.1, 0.9)) * CELL, math.cos(a) * sl, math.sin(a) * sl)


def hammer(x, z):
    ci, cj = int(math.floor(x / CELL)), int(math.floor(z / CELL))
    best = []
    for di in (-1, 0, 1):
        for dj in (-1, 0, 1):
            c = CELLS.get((ci + di, cj + dj))
            if c:
                best.append((math.hypot(x - c[0], z - c[1]), c))
    if len(best) < 2:
        return 0.0
    best.sort(key=lambda t: t[0])
    (d1, c1), (d2, c2) = best[0], best[1]
    h1 = c1[2] * (x - c1[0]) + c1[3] * (z - c1[1])
    h2 = c2[2] * (x - c2[0]) + c2[3] * (z - c2[1])
    w = smooth((d2 - d1) / 1.7)
    return (h1 + h2) / 2 * (1 - w) + h1 * w


def bead(d, w, h):
    return h * math.sqrt(max(0.0, 1 - ((d - w / 2) / (w / 2)) ** 2)) if 0 <= d < w else 0.0


def field_sd(ax, az):          # signed distance to the field's edge (negative inside)
    qx, qz = ax - (FEND - FR), az - (FH - FR)
    return math.hypot(max(qx, 0.0), max(qz, 0.0)) + min(max(qx, qz), 0.0) - FR


# ------------------------------------------------------------------ the chasing
# One raised line per horn, worked the way a knight's plate is: it starts as the spine of the horn at its tip, runs
# back down the horn into the end of the plate and winds up there into a scroll. The two scrolls of an end face each
# other across the centre line, so each end reads as a pair of volutes whose tails are the horns. A leaf springs from
# each scroll toward the crescent, and a short tendril runs on along the rail. Curves are in (|x|, |z|): every
# quarter of the plate gets the same.
SC = (LH - 13.5, 7.6)          # the scroll's eye
CURVES = []                    # lists of (ax, az, weight)


def _scroll():
    pts = []
    x1 = LH - 3.5                                                      # the spine: midway between the horn's two edges
    n = 60
    for i in range(n + 1):
        ax = LH + REACH - 1.0 - (LH + REACH - 1.0 - x1) * i / n
        pts.append((ax, (hh(ax) + zcres(ax)) / 2, 0.55 + 0.45 * i / n))
    ex, ez = pts[-1][0], pts[-1][1]
    r0 = math.hypot(ex - SC[0], ez - SC[1]); t0 = math.atan2(ez - SC[1], ex - SC[0])
    turns = 2.25 * math.pi
    for i in range(1, 141):
        t = turns * i / 140; r = r0 * math.exp(-0.29 * t)
        pts.append((SC[0] + r * math.cos(t0 + t), SC[1] + r * math.sin(t0 + t), 1.0 - 0.45 * i / 140))
    return pts


def _arc(p0, p1, p2, w0, w1, n=30):                                    # a quadratic curve through a control point
    out = []
    for i in range(n + 1):
        t = i / n
        out.append(((1 - t) ** 2 * p0[0] + 2 * t * (1 - t) * p1[0] + t * t * p2[0],
                    (1 - t) ** 2 * p0[1] + 2 * t * (1 - t) * p1[1] + t * t * p2[1], w0 + (w1 - w0) * t))
    return out


CURVES.append(_scroll())
CURVES.append(_arc((LH - 6.0, 11.2), (LH - 2.5, 6.5), (LH - 7.2, 1.4), 0.8, 0.35))            # the leaf, curling in toward the centre line

# Parade-armour work (reference: an embossed and gilded breastplate): the decoration is raised bright steel on a
# sunk, gilded, matted ground, and it is foliage -- a running vine with a leaf curling back from every wave along the
# rails, leaves springing from the big scrolls, a bud on the centre line between them.
def _leaf(p0, p1, p2, fat, n=18):                                      # a stroke that swells in the middle and comes to a point
    return [(x, z, 0.10 + fat * math.sin(math.pi * (i / n)) ** 0.8) for i, (x, z, _) in enumerate(_arc(p0, p1, p2, 0, 0, n))]


# The rails are plain. What they carry is a seat for the gold frame at every workspace station: a shallow gilded
# recess the width of the frame's flat top, cut from the field's edge out to the bead. Stations are PITCH apart,
# counted from the field's flat end, so the left and right halves of the plate always meet on a station boundary or
# in the middle of one.
PITCH = 36.0
SEAT_W = 6.6                   # half width of a seat at the field's edge; it narrows a little toward the bead


def seat(ax, az, ed, sd):      # 0..1: inside a seat
    e = FEND - FR
    if sd <= 0 or ax > e - 4.0 or az < FH - 1.0:
        return 0.0
    cx = e - PITCH / 2 - PITCH * round((e - PITCH / 2 - ax) / PITCH)
    hw = SEAT_W - 1.6 * smooth((az - FH) / (HB - 2.6 - FH))
    return smooth((hw - abs(ax - cx)) / 0.35) * smooth((ed - 2.7) / 0.35)


CURVES.append(_leaf((LH - 20.5, 14.2), (LH - 27.0, 17.0), (LH - 31.5, 13.4), 1.0))            # leaves round the big scrolls
CURVES.append(_leaf((LH - 22.5, 9.5), (LH - 25.5, 6.0), (LH - 21.5, 2.2), 0.9))
CURVES.append(_leaf((LH - 19.0, 0.0), (LH - 12.0, 0.0), (LH - 5.5, 0.0), 1.25))               # the bud on the centre line
CUTS = []


def _bucket(curves):
    out = {}
    for c in curves:
        for i in range(len(c) - 1):
            for bx in range(int(min(c[i][0], c[i + 1][0]) // 4) - 1, int(max(c[i][0], c[i + 1][0]) // 4) + 2):
                out.setdefault(bx, []).append((c[i], c[i + 1]))
    return out


RAISED, INCISED = _bucket(CURVES), _bucket(CUTS)


def chase(ax, az, segs):
    """(distance to the nearest line of that set, its weight there)"""
    best, bw = 99.0, 0.0
    for (x0, z0, w0), (x1, z1, w1) in segs.get(int(ax // 4), ()):
        dx, dz = x1 - x0, z1 - z0
        t = max(0.0, min(1.0, ((ax - x0) * dx + (az - z0) * dz) / (dx * dx + dz * dz + 1e-9)))
        d = math.hypot(ax - x0 - t * dx, az - z0 - t * dz)
        if d < best:
            best, bw = d, w0 + (w1 - w0) * t
    return best, bw


def relief(ax, az, ed, sd):
    """(height of the raised work here, how far inside the decorated zone this is 0..1)"""
    zone = smooth((ed - 3.0) / 0.5) * smooth((sd - 0.5) / 0.5) * smooth((ax - (LH - 37.0)) / 3.0)      # the worked ground is the end blocks only
    if zone <= 0:
        return 0.0, 0.0
    d, w = chase(ax, az, RAISED)
    if d > 4.0:
        return 0.0, zone
    return 0.92 * min(1.0, 0.5 + 0.6 * w) * math.exp(-(d / (0.42 + 0.46 * w)) ** 2) * zone, zone


def surf(x, z, ed):
    """Height toward the camera (-Y is nearer). x, z from the centre; ed = distance in from the outline."""
    ax, az = abs(x), abs(z)
    y = -25.0 + 0.02 * (HT - z)
    y += hammer(x, z) * 1.25
    wv = 1 + 0.07 * mn.noise(Vector((x * 0.10, z * 0.10, 5.0)))        # the bead swells and thins a little
    wb = 2.4 * wv
    y -= bead(ed, wb, 1.3)                                             # forged bead round the whole outline
    y += 0.55 * math.exp(-((ed - wb - 0.5) / 0.5) ** 2)                # groove inside it
    sd = field_sd(ax, az)
    if sd < 0:
        y += 1.5 * min(1.0, -sd / 0.45)                                # the sunk field
        y -= hammer(x, z) * 0.7                                        # ...its floor is flatter
    else:
        rel, zone = relief(ax, az, ed, sd)
        y += 0.42 * zone * (1 - smooth(rel / 0.3))                     # the ground is sunk a little...
        y -= rel                                                       # ...and the work stands up out of it
        y += 0.55 * seat(ax, az, ed, sd)
    return y


def build(step=0.25):
    nu, nv = int((2 * (LH + REACH)) / step) + 1, int((2 * HT) / step) + 1
    verts, edist, infield, gilt = [], [], [], []
    for j in range(nv):
        v = 2 * j / (nv - 1) - 1
        for i in range(nu):
            u = 2 * i / (nu - 1) - 1
            x = u * LH; z = v * hh(abs(x))
            for _ in range(3):                                         # settle the pair: the ends depend on z, the edges on x
                x = u * xend(abs(z)); z = v * hh(abs(x))
            ed = min(hh(abs(x)) - abs(z), xend(abs(z)) - abs(x))
            verts.append(Vector((CX + x, surf(x, z, max(ed, 0.0)), CZ + z)))
            fs = field_sd(abs(x), abs(z))
            rel, zone = relief(abs(x), abs(z), max(ed, 0.0), fs) if fs > 0 else (0.0, 0.0)
            gilt.append((zone > 0.55 and rel < 0.22) or (fs > 0 and seat(abs(x), abs(z), max(ed, 0.0), fs) > 0.6))
            edist.append(max(ed, 0.0) if ed < 5.2 else 99.0); infield.append(fs)
    faces = [(j * nu + i, j * nu + i + 1, (j + 1) * nu + i + 1, (j + 1) * nu + i)
             for j in range(nv - 1) for i in range(nu - 1)]
    if GROUND == "open":                                               # pierced work: the ground and the seats are cut right through
        faces = [f for f in faces if not all(gilt[vi] for vi in f)]
    if os.environ.get("PLATE_FIELD", "open") == "open":                # and the field too, leaving a frame (PLATE_FIELD=solid keeps a blackened floor)
        faces = [f for f in faces if not all(infield[vi] < -0.35 for vi in f)]
    me = bpy.data.meshes.new("midplate"); me.from_pydata(verts, [], faces); me.update()
    at = me.attributes.new("edgedist", "FLOAT", "POINT"); at.data.foreach_set("value", edist)
    ob = bpy.data.objects.new("midplate", me); bpy.context.collection.objects.link(ob)
    me.materials.append(STEEL); me.materials.append(FIELD); me.materials.append(GILT)
    for p in me.polygons:
        p.use_smooth = True
        if all(infield[vi] < -0.35 for vi in p.vertices):
            p.material_index = 1
        elif all(gilt[vi] for vi in p.vertices):
            p.material_index = 2
    sol = ob.modifiers.new("thick", "SOLIDIFY"); sol.thickness = 2.4; sol.offset = 1.0
    return ob


# the clock plate's steel, taken from its generator so the two cannot drift apart
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "plate3.py")).read()
steel_src = src[src.index("def steel():"):src.index("STEEL = steel()")]
METAL = os.environ.get("PLATE_METAL", "steel")       # steel (night) | gold (day)
GROUND = os.environ.get("PLATE_GROUND", "open")      # the ground between the raised work, and the seats: open (cut through) | gold | black | blue
if METAL == "gold":                                  # the same worked metal, in gold
    for a_, b_ in (("(0.60, 0.66, 0.76)", "(0.72, 0.50, 0.17)"), ("(0.66, 0.72, 0.82)", "(0.83, 0.61, 0.24)"), ("(0.86, 0.93, 1.0)", "(1.0, 0.90, 0.62)")):
        assert a_ in steel_src; steel_src = steel_src.replace(a_, b_)
exec(steel_src)
STEEL = steel()


def field_mat():               # the floor of the field: blackened, so the gold pips read
    m = bpy.data.materials.new("blackened"); nt = m.node_tree; N = nt.nodes
    b = N.get("Principled BSDF") or N.new("ShaderNodeBsdfPrincipled")
    b.inputs["Metallic"].default_value = 1.0; b.inputs["Base Color"].default_value = (0.010, 0.012, 0.018, 1); b.inputs["Roughness"].default_value = 0.72
    tc = N.new("ShaderNodeTexCoord"); n = N.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = 1.1; n.inputs["Detail"].default_value = 3.0
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.25; bump.inputs["Distance"].default_value = 0.5
    nt.links.new(tc.outputs["Object"], n.inputs["Vector"]); nt.links.new(n.outputs["Fac"], bump.inputs["Height"]); nt.links.new(bump.outputs["Normal"], b.inputs["Normal"])
    out = N.get("Material Output") or N.new("ShaderNodeOutputMaterial"); nt.links.new(b.outputs["BSDF"], out.inputs["Surface"])
    return m


bpy.data.materials.new  # (materials need node trees)
FIELD = field_mat()


GROUNDS = {"gold": ((0.78, 0.52, 0.17, 1), 0.46),          # fire-gilt
           "black": ((0.014, 0.016, 0.022, 1), 0.58),       # blackened, like the field
           "blue": ((0.07, 0.17, 0.42, 1), 0.38)}           # heat-blued steel


def gilt_mat():                # the ground between the raised work: fire-gilt, matted with a punch
    m = bpy.data.materials.new("gilt"); nt = m.node_tree; N = nt.nodes
    b = N.get("Principled BSDF") or N.new("ShaderNodeBsdfPrincipled")
    b.inputs["Metallic"].default_value = 1.0; b.inputs["Base Color"].default_value = GROUNDS.get(GROUND, GROUNDS["black"])[0]; b.inputs["Roughness"].default_value = GROUNDS.get(GROUND, GROUNDS["black"])[1]
    tc = N.new("ShaderNodeTexCoord"); n = N.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = 3.2; n.inputs["Detail"].default_value = 2.0
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.5; bump.inputs["Distance"].default_value = 0.4
    nt.links.new(tc.outputs["Object"], n.inputs["Vector"]); nt.links.new(n.outputs["Fac"], bump.inputs["Height"]); nt.links.new(bump.outputs["Normal"], b.inputs["Normal"])
    out = N.get("Material Output") or N.new("ShaderNodeOutputMaterial"); nt.links.new(b.outputs["BSDF"], out.inputs["Surface"])
    return m


GILT = gilt_mat()
build()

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

X0, X1, ZT, ZB = -4.0, 460.0, 2.0, -60.0
cam_d = bpy.data.cameras.new("cam"); cam_d.type = "ORTHO"; cam_d.ortho_scale = X1 - X0; cam_d.clip_end = 3000
cam = bpy.data.objects.new("cam", cam_d); cam.location = ((X0 + X1) / 2, -900, (ZT + ZB) / 2)
cam.rotation_euler = (math.radians(90), 0, 0)
sc.collection.objects.link(cam); sc.camera = cam
sc.render.resolution_x, sc.render.resolution_y = int((X1 - X0) * PPU), int((ZT - ZB) * PPU)
sc.render.filepath = os.path.join(OUT, os.environ.get("PLATE_NAME", "midplate") + ".png")
bpy.ops.render.render(write_still=True)
print("WROTE", sc.render.filepath)
