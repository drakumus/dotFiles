"""ONE plate: the top shoulder plate, close up (Blender, headless).

Run: ARMOUR_GPU=1 blender -b --factory-startup -P plate.py -- <out_dir> [px_per_unit]

Built after a judged comparison with ~/Pictures/abyss.jpg (rotated, shoulder right):
  * face: a low asymmetric hammered dome (no crease), broken into soft planishing facets
  * outline: exact analytic bat-wing scallops (centre cusp at mid height, deep arcs,
    smaller cusps at the limb edges); the mesh follows the outline so it is clean
  * edge: a rolled half-round lip with an incised groove inboard; a rim at the far end
  * wear: nicks cut into the lip, mottle, pitting clustered at edges and the lower half,
    engraved scroll lines only in a band near the edges, rubbed away in patches
  * light: cold grazing key from the upper right, very little fill
Units: 1 = 1 logical bar px. x right, screen y -> -Z, camera looks along +Y.
"""
import bpy, math, random, sys, os
from mathutils import Vector, noise as mn

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else "/tmp/plate"
PPU = int(argv[1]) if len(argv) > 1 else 8
os.makedirs(OUT, exist_ok=True)
rnd = random.Random(int(os.environ.get("PLATE_SEED", "4")))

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
    sc.cycles.device = "CPU"; sc.cycles.samples = 300; sc.cycles.use_denoising = False
sc.render.film_transparent = True
sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "Standard"


def smooth(t):
    t = max(0.0, min(1.0, t)); return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ outline
Z_TOP, Z_MID = 2.0, -22.0          # the screen edge cuts the plate at z = 0; centre cusp at mid height
S_LEN = 116.0                      # plate length behind its leading edge
SAG, TOP_CUSP, BOT_CUSP = 13.0, (5.0, 12.0), (-50.0, 10.0)   # (z, x offset) of the outer cusps


DINGS = [(-9.0, 1.6, 2.6), (-31.0, 2.2, 3.4), (-41.0, 1.3, 2.2), (-17.5, 0.9, 1.8), (-36.0, 0.8, 1.4)]   # (z, depth, half-width)
DINGS_B = [(38.0, 1.8, 3.2), (77.0, 1.2, 2.4), (58.0, 0.7, 1.6)]


def ding_amt(v, table):
    a = 0.0
    for c, dep, hw in table:
        d = abs(v - c) / hw
        if d < 1:
            a = max(a, dep * (1 - d * d) ** 1.5 * (1 + 0.35 * mn.noise(Vector((v * 1.3, c, 0.0)))))
    return a


def lead(z):
    zb, xb = TOP_CUSP if z >= Z_MID else BOT_CUSP
    t = max(0.0, min(1.0, (z - Z_MID) / (zb - Z_MID)))
    return xb * t + SAG * math.sin(math.pi * t) ** 0.9 + ding_amt(z, DINGS) + 0.25 * mn.noise(Vector((z * 0.5, 4.0, 0.0)))


def z_bottom(s):                   # lower edge: hangs in a lobe
    return BOT_CUSP[0] - 5.0 * math.sin(math.pi * smooth(s / S_LEN)) ** 1.2 + ding_amt(s, DINGS_B) + 0.25 * mn.noise(Vector((s * 0.4, 8.0, 0.0)))


# ------------------------------------------------------------------ surface
APEX = (0.60 * S_LEN + 8.0, -19.0)
FACETS = []
for _ in range(12):                # planishing facets: soft-edged patches, each tilted a few degrees
    a = rnd.uniform(0, 2 * math.pi); sl = rnd.uniform(0.035, 0.065)
    FACETS.append((rnd.uniform(14, S_LEN - 14), rnd.uniform(-44, -3), rnd.uniform(7, 13), math.cos(a) * sl, math.sin(a) * sl))
HOLLOWS = [(46.0, -33.0, 15.0, 7.0, 0.4, 0.55), (88.0, -10.0, 11.0, 5.0, -0.3, 0.4)]   # broad shallow hollows
NICKS = [(-9.0, 2.3), (-31.0, 3.0), (-41.0, 1.9), (-17.5, 1.4)]                           # (z on the leading lip, size)
NICKS_BOTTOM = [(38.0, 2.6), (77.0, 1.8)]                                                 # (s along the lower lip, size)


CELL = 8.5
CELLS = {}
for ci in range(-2, 22):
    for cj in range(-10, 3):
        a = rnd.uniform(0, 2 * math.pi); sl = rnd.uniform(0.012, 0.034)
        CELLS[(ci, cj)] = ((ci + rnd.uniform(0.15, 0.85)) * CELL, (cj + rnd.uniform(0.15, 0.85)) * CELL,
                           math.cos(a) * sl, math.sin(a) * sl, rnd.uniform(-0.03, 0.03))


def hammer(x, z):
    """Planishing: each cell is a slightly tilted flat; boundaries are soft creases."""
    ci, cj = int(math.floor(x / CELL)), int(math.floor(z / CELL))
    best = []
    for di in (-1, 0, 1):
        for dj in (-1, 0, 1):
            c = CELLS.get((ci + di, cj + dj))
            if c:
                d = math.hypot(x - c[0], z - c[1])
                best.append((d, c))
    if len(best) < 2:
        return 0.0
    best.sort(key=lambda t: t[0])
    (d1, c1), (d2, c2) = best[0], best[1]
    h1 = c1[2] * (x - c1[0]) + c1[3] * (z - c1[1]) + c1[4]
    h2 = c2[2] * (x - c2[0]) + c2[3] * (z - c2[1]) + c2[4]
    w = smooth((d2 - d1) / 3.2)
    return (h1 + h2) / 2 * (1 - w) + h1 * w


def bead(d, w, h, c=0.9):          # forged border: flat top, chamfered sides
    if d >= w or d < 0:
        return 0.0
    return h * min(1.0, d / c, (w - d) / c)


def surf(x, z, s, zb):
    dx, dz = x - APEX[0], z - APEX[1]
    y = -24.0 + 0.0015 * dx * dx * (1.25 if dx < 0 else 0.8) + 0.0105 * dz * dz * (0.75 if dz > 0 else 1.0)
    y += hammer(x, z)
    y -= 0.6 * math.exp(-((z - Z_MID - 1.0) / 12.0) ** 2) * (0.35 + 0.65 * (1 - smooth(s / S_LEN)))   # soft crown from the point
    for hx, hz, rx, rz, ang, dep in HOLLOWS:
        ca, sa = math.cos(ang), math.sin(ang)
        d = math.hypot(((x - hx) * ca + (z - hz) * sa) / rx, (-(x - hx) * sa + (z - hz) * ca) / rz)
        if d < 1:
            y += dep * (1 - d * d) ** 2
    y += 0.05 * mn.noise(Vector((x * 0.35, z * 0.35, 2.0)))
    # lips: leading edge, lower edge; groove inboard of each
    eb = z - zb
    wv = 1 + 0.22 * mn.noise(Vector((z * 0.16, s * 0.16, 12.0)))                # the border wanders in width and height
    hv = 1 + 0.22 * mn.noise(Vector((z * 0.21, s * 0.21, 31.0)))
    squash_l = 1 - 0.75 * min(1.0, ding_amt(z, DINGS) / 1.4)                    # dings flatten the border
    squash_b = 1 - 0.75 * min(1.0, ding_amt(s, DINGS_B) / 1.4)
    y -= max(bead(s, 5.2 * wv, 1.05 * hv * squash_l), bead(eb, 4.6 * wv, 0.9 * hv * squash_b))
    # rim at the far end: the same forged border, heavier
    er = S_LEN - s
    y -= bead(er, 7.5 * wv, 1.5 * hv, 1.2)
    return y


def build(step=0.3):
    ns = int(S_LEN / step) + 1
    nt = int(58.0 / step) + 1
    idx, verts, edist = {}, [], []
    for j in range(nt):
        t = j / (nt - 1)
        for i in range(ns):
            s = S_LEN * i / (ns - 1)
            zb = z_bottom(s)
            z = Z_TOP - t * (Z_TOP - zb)
            x = lead(z) * (1 - smooth(s / S_LEN)) + s          # scalloped at the front, straight rim at the back
            idx[(i, j)] = len(verts)
            verts.append(Vector((x, surf(x, z, s, zb), z)))
            edist.append(min(s, z - zb, S_LEN - s))
    faces = []
    for j in range(nt - 1):
        for i in range(ns - 1):
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            if all(k in idx for k in q):
                faces.append(tuple(idx[k] for k in q))
    me = bpy.data.meshes.new("plate"); me.from_pydata(verts, [], faces); me.update()
    at = me.attributes.new("edgedist", "FLOAT", "POINT"); at.data.foreach_set("value", edist)
    ob = bpy.data.objects.new("plate", me); bpy.context.collection.objects.link(ob)
    sol = ob.modifiers.new("thick", "SOLIDIFY"); sol.thickness = 2.2; sol.offset = 1.0
    bev = ob.modifiers.new("edge", "BEVEL"); bev.width = 0.5; bev.segments = 3; bev.limit_method = "ANGLE"
    for p in me.polygons:
        p.use_smooth = True
    return ob


# ------------------------------------------------------------------ steel
def steel():
    m = bpy.data.materials.new("abyss_steel")
    nt = m.node_tree; N = nt.nodes; Lk = nt.links
    for n in list(N):
        N.remove(n)
    out = N.new("ShaderNodeOutputMaterial"); bsdf = N.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = 1.0
    tc = N.new("ShaderNodeTexCoord")

    def node(kind, **inp):
        n = N.new(kind)
        for k, v in inp.items():
            n.inputs[k].default_value = v
        return n

    def ramp(src, p0, c0, p1, c1):
        r = N.new("ShaderNodeValToRGB")
        r.color_ramp.elements[0].position = p0; r.color_ramp.elements[0].color = (c0, c0, c0, 1)
        r.color_ramp.elements[1].position = p1; r.color_ramp.elements[1].color = (c1, c1, c1, 1)
        Lk.new(src, r.inputs["Fac"]); return r.outputs["Color"]

    def noise(scale, detail=4.0, rough=0.6, dist=0.0, off=0.0):
        n = node("ShaderNodeTexNoise", Scale=scale, Detail=detail, Roughness=rough, Distortion=dist)
        mp = N.new("ShaderNodeMapping"); mp.inputs["Location"].default_value = (off, off * 0.7, off * 1.3)
        Lk.new(tc.outputs["Object"], mp.inputs["Vector"]); Lk.new(mp.outputs["Vector"], n.inputs["Vector"])
        return n.outputs["Fac"]

    def math_(op, a, b=None, c=None):
        n = N.new("ShaderNodeMath"); n.operation = op
        for k, v in enumerate((a, b, c)):
            if v is None:
                continue
            if isinstance(v, (int, float)):
                n.inputs[k].default_value = v
            else:
                Lk.new(v, n.inputs[k])
        return n.outputs[0]

    def mix(fac, a, b, blend="MIX"):
        n = N.new("ShaderNodeMix"); n.data_type = "RGBA"; n.blend_type = blend
        for sock, v in ((n.inputs["Factor"], fac), (n.inputs[6], a), (n.inputs[7], b)):
            if isinstance(v, (int, float)):
                sock.default_value = v
            elif isinstance(v, tuple):
                sock.default_value = (*v, 1)
            else:
                Lk.new(v, sock)
        return n.outputs[2]

    def edge_band(d0, d1, d2, d3):                 # 0 outside, 1 between d1..d2
        a = N.new("ShaderNodeAttribute"); a.attribute_name = "edgedist"
        up = node("ShaderNodeMapRange", **{"From Min": d0, "From Max": d1}); up.interpolation_type = "SMOOTHSTEP"
        dn = node("ShaderNodeMapRange", **{"From Min": d2, "From Max": d3, "To Min": 1.0, "To Max": 0.0}); dn.interpolation_type = "SMOOTHSTEP"
        Lk.new(a.outputs["Fac"], up.inputs["Value"]); Lk.new(a.outputs["Fac"], dn.inputs["Value"])
        return math_("MULTIPLY", up.outputs["Result"], dn.outputs["Result"])

    band = edge_band(5.6, 6.6, 11.5, 14.5)         # engraving lives just inboard of the border
    near = edge_band(-1.0, 0.0, 6.0, 16.0)         # pitting favours the edges
    # engraved scroll lines: contour lines of a distorted noise field, rubbed away in patches
    scroll = ramp(math_("ABSOLUTE", math_("SUBTRACT", noise(0.14, 3.0, 0.5, 3.2), 0.5)), 0.0, 1.0, 0.07, 0.0)
    rubbed = ramp(noise(0.09, 3.0, 0.6, 0.0, 30.0), 0.44, 0.0, 0.60, 1.0)
    engr = math_("MULTIPLY", math_("MULTIPLY", scroll, band), rubbed)
    mottle = ramp(noise(0.075, 5.0, 0.62, 0.6, 11.0), 0.30, 0.0, 0.72, 1.0)       # cloudy blotches
    sep = N.new("ShaderNodeSeparateXYZ"); Lk.new(tc.outputs["Object"], sep.inputs["Vector"])
    low = node("ShaderNodeMapRange", **{"From Min": -20.0, "From Max": -48.0, "To Min": 0.15, "To Max": 1.0})
    Lk.new(sep.outputs["Z"], low.inputs["Value"])                                 # more in the lower half
    where = math_("MAXIMUM", near, math_("MULTIPLY", low.outputs["Result"], 0.5))
    cluster = ramp(noise(0.12, 3.0, 0.6, 0.0, 70.0), 0.42, 0.0, 0.62, 1.0)
    pits = math_("MAXIMUM", ramp(noise(1.1, 3.0, 0.7, 0.0, 90.0), 0.66, 0.0, 0.71, 1.0),          # several sizes
                 ramp(noise(2.6, 2.0, 0.6, 0.0, 95.0), 0.70, 0.0, 0.74, 1.0))
    pits = math_("MULTIPLY", math_("MULTIPLY", pits, cluster), where)
    grime = math_("MULTIPLY", edge_band(4.2, 5.2, 6.4, 9.0), ramp(noise(0.3, 3.0, 0.6, 0.0, 44.0), 0.30, 0.3, 0.70, 1.0))
    fine = noise(0.42, 4.0, 0.6, 0.0, 51.0)                                       # mottle at ~1/20 plate height

    col = mix(mottle, (0.13, 0.16, 0.22), (0.62, 0.68, 0.78))                   # dark steel blue
    col = mix(1.0, col, ramp(fine, 0.25, 0.62, 0.75, 1.15), "MULTIPLY")
    col = mix(engr, col, (0.015, 0.018, 0.026))
    col = mix(math_("MULTIPLY", grime, 0.85), col, (0.012, 0.014, 0.02))
    col = mix(pits, col, (0.004, 0.005, 0.007))
    ao = node("ShaderNodeAmbientOcclusion", Distance=3.0)
    col = mix(1.0, col, ramp(ao.outputs["AO"], 0.35, 0.05, 0.92, 1.0), "MULTIPLY")
    geo = N.new("ShaderNodeNewGeometry")
    wear = node("ShaderNodeMapRange", **{"From Min": 0.52, "From Max": 0.60, "To Min": 0.0, "To Max": 0.7})
    Lk.new(geo.outputs["Pointiness"], wear.inputs["Value"])
    col = mix(wear.outputs["Result"], col, (0.86, 0.92, 1.0), "SCREEN")
    Lk.new(col, bsdf.inputs["Base Color"])

    r1 = node("ShaderNodeMapRange", **{"To Min": 0.40, "To Max": 0.20})           # bright blotches are the polished ones
    Lk.new(mottle, r1.inputs["Value"])
    rough = mix(engr, r1.outputs["Result"], (0.7, 0.7, 0.7))
    rough = mix(grime, rough, (0.8, 0.8, 0.8))
    rough = mix(pits, rough, (0.9, 0.9, 0.9))
    Lk.new(rough, bsdf.inputs["Roughness"])

    h = math_("MULTIPLY", noise(1.6, 2.0, 0.5, 0.0, 5.0), 0.10)
    h = math_("MULTIPLY_ADD", engr, -0.9, h)
    h = math_("MULTIPLY_ADD", pits, -0.5, h)
    bump = node("ShaderNodeBump", Strength=0.35, Distance=0.5)
    Lk.new(h, bump.inputs["Height"]); Lk.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    Lk.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return m


build().data.materials.append(steel())

# ------------------------------------------------------------------ light + camera
world = bpy.data.worlds.new("w"); sc.world = world
bg = world.node_tree.nodes.get("Background") or world.node_tree.nodes.new("ShaderNodeBackground")
bg.inputs["Color"].default_value = (0.006, 0.009, 0.016, 1)
wo = world.node_tree.nodes.get("World Output") or world.node_tree.nodes.new("ShaderNodeOutputWorld")
world.node_tree.links.new(bg.outputs["Background"], wo.inputs["Surface"])

E = float(os.environ.get("ARMOUR_EXPOSURE", "1.0"))
sun_d = bpy.data.lights.new("sun", "SUN"); sun_d.energy = 9.0 * E; sun_d.angle = math.radians(5); sun_d.color = (0.72, 0.87, 1.0)
sun = bpy.data.objects.new("sun", sun_d)
sun.rotation_euler = Vector((-0.62, 0.57, -0.54)).to_track_quat("-Z", "Y").to_euler()    # from the upper right, grazing
sc.collection.objects.link(sun)


def area(name, loc, target, size, energy, color):
    ld = bpy.data.lights.new(name, "AREA"); ld.shape = "RECTANGLE"; ld.size, ld.size_y = size
    ld.energy = energy; ld.color = color
    lo = bpy.data.objects.new(name, ld); lo.location = loc
    lo.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(lo)


area("fill", (-60, -260, -160), (60, 0, -25), (260, 160), 0.22e5 * E, (0.30, 0.50, 0.62))   # faint steel-teal fill
area("sky", (260, -640, 185), (60, 0, -22), (300, 210), 1.5e6 * E, (0.72, 0.88, 1.0))      # compact cold source behind the camera, up-right
area("sky2", (-180, -640, 60), (60, 0, -22), (160, 120), 0.18e6 * E, (0.55, 0.72, 0.9))    # weak second source so the far side is not dead

X0, X1, ZT, ZB = -14.0, 126.0, 2.0, -60.0
cam_d = bpy.data.cameras.new("cam"); cam_d.type = "ORTHO"; cam_d.ortho_scale = X1 - X0; cam_d.clip_end = 3000
cam = bpy.data.objects.new("cam", cam_d); cam.location = ((X0 + X1) / 2, -900, (ZT + ZB) / 2)
cam.rotation_euler = (math.radians(90), 0, 0)
sc.collection.objects.link(cam); sc.camera = cam
sc.render.resolution_x, sc.render.resolution_y = int((X1 - X0) * PPU), int((ZT - ZB) * PPU)

sc.render.filepath = os.path.join(OUT, "plate.png")
bpy.ops.render.render(write_still=True)
print("WROTE", sc.render.filepath)
