"""Bar armour v2 in 3D: a few large overlapping plates, battle-worn.

Run: blender -b --factory-startup -P armour3d.py -- <out_dir> [scale]

All plates are cut from ONE folded surface (a crisp ridge running the length of
the bar, faces sloping away above and below it), so the series reads as one
armour stack; the last, largest plate is the shoulder. Each plate's leading
(hand-side) edge is a V and stands proud; it tucks under the next plate.
Damage is structural: torn jagged bites with bent-out lips, buckling dents, a
slash with burrs crossing a seam, a split, a bent corner; light hammering.
Units: 1 = 1 logical px. Screen x -> X, screen y -> -Z, camera looks along +Y.
"""
import bpy, math, random, sys, os
from mathutils import Vector, noise as mn

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else "/tmp/armour3d"
SCALE = int(argv[1]) if len(argv) > 1 else 2
os.makedirs(OUT, exist_ok=True)
W, H = 540, 66
rnd = random.Random(5)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
GPU = os.environ.get("ARMOUR_GPU") == "1"     # user-approved: Blender renders may use the dGPU
if GPU:
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for kind in ("OPTIX", "CUDA"):
        try:
            prefs.compute_device_type = kind
            prefs.get_devices()
            devs = [d for d in prefs.devices if d.type == kind]
            if devs:
                for d in prefs.devices:
                    d.use = d.type == kind
                print("GPU", kind, [d.name for d in devs])
                break
        except Exception as e:
            print("no", kind, e)
    sc.cycles.device = "GPU"
    sc.cycles.samples = 256
    sc.cycles.use_denoising = True
    try:
        sc.cycles.denoiser = "OPTIX"
    except Exception:
        pass
else:
    sc.cycles.device = "CPU"
    sc.cycles.samples = 420
    sc.cycles.use_denoising = False
sc.render.film_transparent = True
sc.render.resolution_x, sc.render.resolution_y = W * SCALE, H * SCALE
sc.render.image_settings.file_format = "PNG"
sc.render.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "Standard"


def smooth(t):
    t = max(0.0, min(1.0, t)); return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- the shared folded surface
def ridge_z(x):            # the crest line: high near the hand, settling lower toward the shoulder
    return -14 - 6 * smooth(x / 300)


def depth(x):              # how far the crest stands toward the camera (grows toward the shoulder)
    return 16 + 10 * smooth(x / 420)


def base_y(x, z):
    zr = ridge_z(x)
    if z >= zr:
        y = -depth(x) + 0.55 * (z - zr) + 0.012 * (z - zr) ** 2       # upper face, sloping back
    else:
        y = -depth(x) + 0.42 * (zr - z) + 0.020 * (zr - z) ** 2       # lower face, wrapping under
    if x > 440:                                                         # the shoulder rounds away at its end
        y += 0.0016 * (x - 440) ** 2
    return y


def lower_edge(x):         # the bottom of the stack: shallow at the hand, deep at the shoulder
    return -24 - 26 * smooth((x - 10) / 430) - 6 * smooth((x - 430) / 110)


# plates: leading-edge x at the ridge; the last one is the shoulder
LEADS = [0, 16, 38, 96, 158, 222, 282, 340, 392]
V_SLOPE = 0.42            # V edge: x shifts back this much per unit away from the ridge
OVER = 12                 # each plate runs this far under the next
FLARE = 2.6               # leading edge stands proud of the trailing part


def lead_x(i, z):
    return LEADS[i] + V_SLOPE * abs(z - ridge_z(LEADS[i]))


# ---------------------------------------------------------------- damage (structural, shared coordinates)
def jag_r(cx, cz, x, z, r0, seed):
    a = math.atan2(z - cz, x - cx)
    return r0 * (1 + 0.45 * mn.noise(Vector((math.cos(a) * 1.7 + seed, math.sin(a) * 1.7, seed))))


BITES = [   # (x, z offset from that plate's lower edge, radius, seed) torn chunks
    (205, 1.0, 5.5, 1.3), (300, 0.5, 3.0, 4.1), (470, 2.0, 8.5, 2.2), (520, 1.0, 4.0, 7.7), (60, 0.4, 2.5, 5.5)]
DENTS = [   # (x, z, radius, depth) buckles
    (120, -22, 7, 1.6), (250, -12, 5, 1.1), (430, -30, 10, 2.4), (505, -16, 6, 1.4), (360, -36, 5, 1.0)]
SLASHES = [  # (x0, z0, x1, z1) sword cuts, continuous across seams
    (300, -6, 372, -30), (150, -34, 188, -20), (448, -8, 500, -24)]
SPLITS = [(176, -1)]       # (x along a plate's lower edge, which plate) a crack running up from the edge
BENT = [(5, 1.8)]          # (plate index, amount) lower leading corner bent outward


def damage(i, x, z, low):
    """Returns (dy, keep). dy > 0 pushes into the plate (dents), < 0 out (bent lips)."""
    dy = 0.05 * mn.noise(Vector((x * 0.6, z * 0.6, 1.0))) + 0.03 * mn.noise(Vector((x * 1.6, z * 1.6, 2.0)))
    for bx, off, r0, sd in BITES:
        bz = lower_edge(bx) + off
        d = math.hypot(x - bx, z - bz)
        r = jag_r(bx, bz, x, z, r0, sd)
        if d < r:
            return 0, False
        if d < r + 3.0:                                  # torn lip bends outward
            dy -= 1.1 * (1 - (d - r) / 3.0) ** 2
    for dx, dz, dr, dd in DENTS:
        d = math.hypot(x - dx, (z - dz) * 1.2)
        if d < dr:
            crumple = 1 + 0.35 * mn.noise(Vector((x * 0.5 + dx, z * 0.5, 9.0)))
            dy += dd * crumple * (1 - d / dr) ** 0.7     # buckled: steep walls, creased floor
    for x0, z0, x1, z1 in SLASHES:
        vx, vz = x1 - x0, z1 - z0
        L = math.hypot(vx, vz)
        t = ((x - x0) * vx + (z - z0) * vz) / (L * L)
        if 0 <= t <= 1:
            d = abs((x - x0) * vz - (z - z0) * vx) / L
            w = 0.9 * math.sin(t * math.pi) + 0.15
            if d < w:
                dy += 1.0 * (1 - d / w)                  # the cut
            elif d < 2.2 * w:
                dy -= 0.25 * math.sin((d - w) / (1.2 * w) * math.pi)   # burr thrown up beside it
    for sx, si in SPLITS:
        if si == i and abs(x - sx) < 0.45 + 0.5 * max(0.0, (z - low) * -0.0 + 1 - (z - low) / 9) and z - low < 9:
            return 0, False
    for bi, amt in BENT:
        if bi == i:
            cx, cz = lead_x(i, low), low
            d = math.hypot(x - cx, z - cz)
            if d < 14:
                dy -= amt * (1 - d / 14) ** 2
    return dy, True


# ---------------------------------------------------------------- plate meshes
def plate(i, step=0.5):
    last = i == len(LEADS) - 1
    x_end = 540 if last else LEADS[i + 1] + OVER
    xs = int((x_end + 30 - LEADS[i]) / step) + 1
    z_top, z_bot = 4, -66
    nz = int((z_top - z_bot) / step) + 1
    idx, verts = {}, []
    for j in range(nz):
        z = z_top - j * step
        for k in range(xs):
            x = LEADS[i] + k * step
            xl = lead_x(i, z)
            xr = x_end if last else lead_x(i + 1, z) + OVER
            if not (xl <= x <= xr):
                continue
            # lower edge: each plate's hand-side corner hangs a little lower (the slanted ends)
            u = (x - xl) / max(1.0, xr - xl)
            low = lower_edge(x) - 3.0 * (1 - u)
            if z < low:
                continue
            dy, keep = damage(i, x, z, low)
            if not keep:
                continue
            y = base_y(x, z) - FLARE * (1 - smooth(u * 1.6)) + dy
            idx[(k, j)] = len(verts); verts.append(Vector((x, y, z)))
    faces = []
    for j in range(nz - 1):
        for k in range(xs - 1):
            q = [(k, j), (k + 1, j), (k + 1, j + 1), (k, j + 1)]
            if all(p in idx for p in q):
                faces.append(tuple(idx[p] for p in q))
    me = bpy.data.meshes.new(f"plate{i}"); me.from_pydata(verts, [], faces); me.update()
    ob = bpy.data.objects.new(f"plate{i}", me); bpy.context.collection.objects.link(ob)
    sol = ob.modifiers.new("thick", "SOLIDIFY"); sol.thickness = 1.7 if not last else 2.2; sol.offset = 1.0
    bev = ob.modifiers.new("edge", "BEVEL"); bev.width = 0.3; bev.segments = 2; bev.limit_method = "ANGLE"
    for p in me.polygons:
        p.use_smooth = True
    return ob


# ---------------------------------------------------------------- material
def steel(name, base=(0.50, 0.52, 0.56), rough=(0.22, 0.5)):
    m = bpy.data.materials.new(name)
    nt = m.node_tree; N = nt.nodes; Lk = nt.links
    for n in list(N):
        N.remove(n)
    out = N.new("ShaderNodeOutputMaterial"); bsdf = N.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = 1.0
    tc = N.new("ShaderNodeTexCoord")
    nr = N.new("ShaderNodeTexNoise"); nr.inputs["Scale"].default_value = 0.3; nr.inputs["Detail"].default_value = 6
    Lk.new(tc.outputs["Object"], nr.inputs["Vector"])
    mr = N.new("ShaderNodeMapRange"); mr.inputs["To Min"].default_value, mr.inputs["To Max"].default_value = rough
    Lk.new(nr.outputs["Fac"], mr.inputs["Value"]); Lk.new(mr.outputs["Result"], bsdf.inputs["Roughness"])
    ws = N.new("ShaderNodeTexWave"); ws.inputs["Scale"].default_value = 0.8; ws.inputs["Distortion"].default_value = 10
    Lk.new(tc.outputs["Object"], ws.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.06
    Lk.new(ws.outputs["Fac"], bump.inputs["Height"]); Lk.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    ao = N.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = 5.0
    ramp = N.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.3; ramp.color_ramp.elements[0].color = (0.04, 0.045, 0.055, 1)
    ramp.color_ramp.elements[1].position = 0.95; ramp.color_ramp.elements[1].color = (*base, 1)
    Lk.new(ao.outputs["AO"], ramp.inputs["Fac"])
    geo = N.new("ShaderNodeNewGeometry")
    edge = N.new("ShaderNodeMapRange")
    edge.inputs["From Min"].default_value, edge.inputs["From Max"].default_value = 0.52, 0.6
    edge.inputs["To Min"].default_value, edge.inputs["To Max"].default_value = 0.0, 0.55
    Lk.new(geo.outputs["Pointiness"], edge.inputs["Value"])
    mix = N.new("ShaderNodeMix"); mix.data_type = "RGBA"; mix.blend_type = "SCREEN"
    Lk.new(edge.outputs["Result"], mix.inputs["Factor"])
    Lk.new(ramp.outputs["Color"], mix.inputs[6]); mix.inputs[7].default_value = (0.92, 0.94, 0.97, 1)
    Lk.new(mix.outputs[2], bsdf.inputs["Base Color"])
    Lk.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return m


MAT = steel("steel")
for i in range(len(LEADS)):
    ob = plate(i)
    ob.data.materials.append(MAT)

# ---------------------------------------------------------------- light + camera
world = bpy.data.worlds.new("w"); sc.world = world
bg = world.node_tree.nodes.get("Background") or world.node_tree.nodes.new("ShaderNodeBackground")
bg.inputs["Color"].default_value = (0.012, 0.014, 0.02, 1)
wo = world.node_tree.nodes.get("World Output") or world.node_tree.nodes.new("ShaderNodeOutputWorld")
world.node_tree.links.new(bg.outputs["Background"], wo.inputs["Surface"])


def area(name, loc, rot, size, energy, color=(1, 1, 1)):
    ld = bpy.data.lights.new(name, "AREA"); ld.size = size[0]; ld.shape = "RECTANGLE"; ld.size_y = size[1]
    ld.energy = energy; ld.color = color
    lo = bpy.data.objects.new(name, ld); lo.location = loc; lo.rotation_euler = [math.radians(r) for r in rot]
    sc.collection.objects.link(lo)


area("key", (180, -300, 170), (58, 0, -18), (320, 160), 3.2e5)
area("top", (300, -90, 150), (30, 0, 0), (1000, 70), 1.2e5)
area("shoulder", (520, -260, 120), (60, 0, 25), (200, 120), 1.6e5)
area("bounce", (270, -260, -170), (125, 0, 0), (700, 120), 9.0e4, (0.8, 0.86, 1.0))
area("fill", (560, -320, -60), (100, 0, 25), (320, 220), 5.0e4, (0.75, 0.82, 1.0))

cam_d = bpy.data.cameras.new("cam"); cam_d.type = "ORTHO"; cam_d.ortho_scale = W; cam_d.clip_end = 2000
cam = bpy.data.objects.new("cam", cam_d); cam.location = (W / 2, -800, -H / 2)
cam.rotation_euler = (math.radians(90), 0, 0)
sc.collection.objects.link(cam); sc.camera = cam

sc.render.filepath = os.path.join(OUT, "armour-lit.png")
bpy.ops.render.render(write_still=True)
print("WROTE", sc.render.filepath)
