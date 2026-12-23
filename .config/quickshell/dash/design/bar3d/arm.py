"""Bar armour as a real 3D model (Blender, headless, CPU only).

Run:  blender -b --factory-startup -P arm.py -- <out_dir> [scale]

The bar is an arm laid along the top screen edge (hand at the left, shoulder
at the right), seen from the front with an orthographic camera:
  * folded lames: each a band around the arm with a crisp ridge along the arm's
    crest, V-shaped ends pointing toward the hand, real plate thickness; each
    lame's hand-side edge flares out over the previous one (overlap toward the
    shoulder), and the band wraps under the arm at the bottom
  * gauntlet: small tapering scales at the hand
  * pauldron: one solid shell with nested V layers at its crest, a battle-
    damaged lower edge (bites), dents and hammer marks
  * steel material: metallic, hammered bump, scratches, grime in the cavities,
    polished edges
Units: 1 Blender unit = 1 logical px of the bar. Screen x -> X, screen y -> -Z.
"""
import bpy, bmesh, math, random, sys, os
from mathutils import noise as mnoise
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else "/tmp/arm"
SCALE = int(argv[1]) if len(argv) > 1 else 2
os.makedirs(OUT, exist_ok=True)
W, H = 540, 66
rnd = random.Random(7)

# ---------------------------------------------------------------- scene
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.device = "CPU"
sc.cycles.samples = 420
sc.cycles.use_denoising = False          # avoid any GPU denoiser probing
sc.render.film_transparent = True
sc.render.resolution_x, sc.render.resolution_y = W * SCALE, H * SCALE
sc.render.image_settings.file_format = "PNG"
sc.render.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "Standard"


def arm_r(x):          # arm radius along its length: thin at the wrist, full toward the shoulder
    t = max(0.0, min(1.0, x / 120.0))
    return 12 + 10 * (t * t * (3 - 2 * t)) + 1.5 * max(0.0, (x - 120) / 260)


def arm_zc(x):         # arm axis height (screen y = -z); the crest sits near the top of the bar
    return -(arm_r(x) * 0.95 + 1.0)


# cross-section of a folded lame: angles around the arm axis (0 = facing camera,
# + = up). Two flat faces meeting at a crisp ridge, wrapping under at the bottom.
RIDGE = 12.0
SECTION = [85, 60, 36, RIDGE, -20, -48, -76, -100, -122]


def section_pt(x, ang_deg, r):
    a = math.radians(ang_deg)
    return Vector((x, -r * math.cos(a), arm_zc(x) + r * math.sin(a)))


def lame_mesh(name, x0, w, vdepth, flare, thick=1.1, seg_u=10, seg_v=6):
    """A folded band: flat faces between section angles, V-shaped ends."""
    verts, faces = [], []
    angs = []
    for a0, a1 in zip(SECTION, SECTION[1:]):            # subdivide each flat face, keep it flat
        for k in range(seg_v):
            angs.append((a0, a1, k / seg_v))
    angs.append((SECTION[-2], SECTION[-1], 1.0))
    dmax = max(abs(a - RIDGE) for a in SECTION)
    rows = len(angs)
    for j, (a0, a1, t) in enumerate(angs):
        for i in range(seg_u + 1):
            u = i / seg_u
            ang_here = a0 + (a1 - a0) * t
            vshift = vdepth * abs(ang_here - RIDGE) / dmax  # V: the ridge point leads toward the hand
            x = x0 + vshift + u * w
            r = arm_r(x) + flare * (1 - u)                 # hand-side edge stands proud, over the previous lame
            p0, p1 = section_pt(x, a0, r), section_pt(x, a1, r)
            verts.append(p0.lerp(p1, t))
    for j in range(rows - 1):
        for i in range(seg_u):
            a = j * (seg_u + 1) + i
            faces.append((a, a + 1, a + seg_u + 2, a + seg_u + 1))
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    sol = ob.modifiers.new("thick", "SOLIDIFY"); sol.thickness = thick; sol.offset = 1.0
    bev = ob.modifiers.new("edge", "BEVEL"); bev.width = 0.25; bev.segments = 2; bev.limit_method = "ANGLE"
    return ob


def hammer(ob, amp=0.18, dents=6, dent_r=(1.2, 3.0), dent_d=(0.2, 0.5)):
    """Hammer marks + a few dents, pushed along the vertex normals (before modifiers)."""
    me = ob.data
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1, use_grid_fill=True)
    bm.normal_update()
    pts = [v.co.copy() for v in bm.verts]
    centres = [rnd.choice(pts) for _ in range(dents)]
    for v in bm.verts:
        n = v.normal
        d = amp * 2 * mnoise.noise(v.co * 0.5)
        for c in centres:
            r = rnd.uniform(*dent_r)
            dist = (v.co - c).length
            if dist < r:
                d -= rnd.uniform(*dent_d) * (1 - (dist / r) ** 2)
        v.co += n * d * 0.5
    bm.to_mesh(me); bm.free()


# ---------------------------------------------------------------- materials
def steel(name, base=(0.50, 0.52, 0.56), rough=(0.22, 0.48), grime=0.75):
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree; N = nt.nodes; Lk = nt.links
    for n in list(N):
        N.remove(n)
    out = N.new("ShaderNodeOutputMaterial")
    bsdf = N.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = 1.0
    tc = N.new("ShaderNodeTexCoord")
    # roughness: mottled
    nr = N.new("ShaderNodeTexNoise"); nr.inputs["Scale"].default_value = 0.35; nr.inputs["Detail"].default_value = 6
    Lk.new(tc.outputs["Object"], nr.inputs["Vector"])
    mr = N.new("ShaderNodeMapRange")
    mr.inputs["To Min"].default_value, mr.inputs["To Max"].default_value = rough
    Lk.new(nr.outputs["Fac"], mr.inputs["Value"]); Lk.new(mr.outputs["Result"], bsdf.inputs["Roughness"])
    # hammered bump + fine scratches
    nh = N.new("ShaderNodeTexNoise"); nh.inputs["Scale"].default_value = 1.6; nh.inputs["Detail"].default_value = 3
    Lk.new(tc.outputs["Object"], nh.inputs["Vector"])
    ws = N.new("ShaderNodeTexWave"); ws.inputs["Scale"].default_value = 0.9; ws.inputs["Distortion"].default_value = 9
    ws.inputs["Detail"].default_value = 4
    Lk.new(tc.outputs["Object"], ws.inputs["Vector"])
    add = N.new("ShaderNodeMath"); add.operation = "ADD"
    mul = N.new("ShaderNodeMath"); mul.operation = "MULTIPLY"; mul.inputs[1].default_value = 0.08
    Lk.new(ws.outputs["Fac"], mul.inputs[0])
    Lk.new(nh.outputs["Fac"], add.inputs[0]); Lk.new(mul.outputs[0], add.inputs[1])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.22
    Lk.new(add.outputs[0], bump.inputs["Height"]); Lk.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    # grime in cavities, polish on convex edges
    ao = N.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = 4.0
    geo = N.new("ShaderNodeNewGeometry")
    ramp = N.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.25; ramp.color_ramp.elements[0].color = (0.05, 0.055, 0.065, 1)
    ramp.color_ramp.elements[1].position = 0.95; ramp.color_ramp.elements[1].color = (*base, 1)
    Lk.new(ao.outputs["AO"], ramp.inputs["Fac"])
    edge = N.new("ShaderNodeMapRange")
    edge.inputs["From Min"].default_value, edge.inputs["From Max"].default_value = 0.52, 0.62
    edge.inputs["To Min"].default_value, edge.inputs["To Max"].default_value = 0.0, 0.5
    Lk.new(geo.outputs["Pointiness"], edge.inputs["Value"])
    mix = N.new("ShaderNodeMix"); mix.data_type = "RGBA"; mix.blend_type = "SCREEN"
    Lk.new(edge.outputs["Result"], mix.inputs["Factor"])
    Lk.new(ramp.outputs["Color"], mix.inputs[6]); mix.inputs[7].default_value = (0.9, 0.92, 0.95, 1)
    Lk.new(mix.outputs[2], bsdf.inputs["Base Color"])
    Lk.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return m


STEEL = steel("steel")
DARK = steel("steel_dark", base=(0.32, 0.34, 0.38), rough=(0.32, 0.6))

# ---------------------------------------------------------------- the arm
objs = []
x = 1.0
for k, w in enumerate((5, 5.5, 6, 6.5, 7, 7.5)):                 # gauntlet scales
    ob = lame_mesh(f"gauntlet{k}", x, w + 3, vdepth=6.0, flare=0.8, thick=0.9)
    objs.append((ob, STEEL)); x += w
while x < 378:                                                  # forearm / upper-arm lames
    w = 12 + rnd.random() * 4
    ob = lame_mesh(f"lame{len(objs)}", x, w + 4, vdepth=12.0 + rnd.random() * 2.5, flare=1.4)
    objs.append((ob, STEEL)); x += w

# ---------------------------------------------------------------- pauldron
PC = dict(cx=560.0, cy=-10.0, cz=-6.0, rx=200.0, ry=40.0, rz=62.0)


def ell_y(x, z, lift=0.0):
    q = 1 - ((x - PC["cx"]) / PC["rx"]) ** 2 - ((z - PC["cz"]) / PC["rz"]) ** 2
    return PC["cy"] - PC["ry"] * math.sqrt(max(q, 0.0)) - lift


def p_lower(x):                     # lower edge sweeping down toward the shoulder
    return -30 - 28 * (max(0.0, x - 372) / 168) ** 0.8


def p_left(z):                      # convex leading edge
    return 366 + 0.012 * (z + 22) ** 2


def grid_mesh(name, ok, pos, x0, x1, z0, z1, step=0.5):
    nx, nz = int((x1 - x0) / step) + 1, int((z1 - z0) / step) + 1
    idx, verts = {}, []
    for j in range(nz):
        z = z0 + j * step
        for i in range(nx):
            x = x0 + i * step
            if ok(x, z):
                idx[(i, j)] = len(verts); verts.append(pos(x, z))
    faces = []
    for j in range(nz - 1):
        for i in range(nx - 1):
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            if all(k in idx for k in q):
                faces.append(tuple(idx[k] for k in q))
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob)
    return ob


BITES = []
_dr = random.Random(11)
DENTS_SMALL = [(_dr.uniform(372, 540), _dr.uniform(-58, 2), _dr.uniform(1.2, 2.6), _dr.uniform(0.15, 0.35)) for _ in range(70)]
DENTS = DENTS_SMALL + [(440, -30, 4.5, 0.9), (478, -40, 3.5, 0.7), (512, -20, 4.0, 0.7), (465, -14, 3.0, 0.5), (398, -38, 2.5, 0.5)]


def dent_off(x, z):
    d = 0.09 * mnoise.noise(Vector((x * 0.45, z * 0.45, 3.1))) + 0.03 * mnoise.noise(Vector((x * 1.3, z * 1.3, 7.7)))
    for dx, dz, dr, dd in DENTS:
        dist = math.hypot(x - dx, z - dz)
        if dist < dr:
            d -= dd * (1 - (dist / dr) ** 2)
    return d


BITES[:] = [(bx, p_lower(bx) + off, br) for bx, off, br in ((452, 2.5, 6.0), (503, 1.2, 3.6), (420, 0.8, 2.4), (388, 0.5, 1.8))]


def pauldron():
    def ok(x, z):
        return x >= p_left(z) and z >= p_lower(x) and not any((x - bx) ** 2 + (z - bz) ** 2 < br * br for bx, bz, br in BITES)
    ob = grid_mesh("pauldron", ok, lambda x, z: Vector((x, ell_y(x, z) - dent_off(x, z), z)), 360, 540, -64, 4)
    sol = ob.modifiers.new("thick", "SOLIDIFY"); sol.thickness = 2.2; sol.offset = 1.0
    bev = ob.modifiers.new("edge", "BEVEL"); bev.width = 0.35; bev.segments = 2; bev.limit_method = "ANGLE"
    return ob


def crest_layer(base, k):
    ax, zr, s_, bw = 368 + k * 11, -22.0, 0.55, 13.0
    lift = (3 - k) * 1.5
    def ok(x, z):
        xl = ax + s_ * abs(z - zr)
        return xl <= x <= xl + bw and z >= p_lower(x) + 1.5 and x >= p_left(z) - 2
    ob = grid_mesh(f"crest{k}", ok, lambda x, z: Vector((x, ell_y(x, z, lift), z)), 360, 470, -64, 4)
    sol = ob.modifiers.new("thick", "SOLIDIFY"); sol.thickness = 1.5; sol.offset = 1.0
    bev = ob.modifiers.new("edge", "BEVEL"); bev.width = 0.3; bev.segments = 2; bev.limit_method = "ANGLE"
    return ob


P = pauldron()
objs.append((P, STEEL))
for k in (2, 1, 0):
    objs.append((crest_layer(P, k), STEEL))

for ob, mat in objs:
    if ob.name.startswith(("lame", "gauntlet")):
        hammer(ob, amp=0.10, dents=rnd.randint(0, 2))
    ob.data.materials.clear(); ob.data.materials.append(mat)
    for p in ob.data.polygons:
        p.use_smooth = True

# ---------------------------------------------------------------- lights + world
world = bpy.data.worlds.new("w"); sc.world = world
try:
    world.use_nodes = True
except Exception:
    pass
bg = world.node_tree.nodes.get("Background") or world.node_tree.nodes.new("ShaderNodeBackground")
bg.inputs["Color"].default_value = (0.012, 0.014, 0.02, 1); bg.inputs["Strength"].default_value = 1.0
wo = world.node_tree.nodes.get("World Output") or world.node_tree.nodes.new("ShaderNodeOutputWorld")
world.node_tree.links.new(bg.outputs["Background"], wo.inputs["Surface"])


def area(name, loc, rot, size, energy, color=(1, 1, 1)):
    ld = bpy.data.lights.new(name, "AREA"); ld.size = size[0]; ld.shape = "RECTANGLE"; ld.size_y = size[1]
    ld.energy = energy; ld.color = color
    lo = bpy.data.objects.new(name, ld); lo.location = loc; lo.rotation_euler = [math.radians(r) for r in rot]
    sc.collection.objects.link(lo)


# key from the upper left/front, a broad strip above for the metal's highlight band, a cool fill
area("key", (180, -300, 170), (58, 0, -18), (320, 160), 3.2e5)
area("top", (300, -90, 150), (30, 0, 0), (1000, 70), 1.2e5)
area("shoulder", (520, -260, 120), (60, 0, 25), (200, 120), 1.6e5)
area("fill", (560, -320, -60), (100, 0, 25), (320, 220), 5.0e4, (0.75, 0.82, 1.0))

cam_d = bpy.data.cameras.new("cam"); cam_d.type = "ORTHO"; cam_d.ortho_scale = W
cam = bpy.data.objects.new("cam", cam_d); cam.location = (W / 2, -800, -H / 2)
cam.rotation_euler = (math.radians(90), 0, 0)
sc.collection.objects.link(cam); sc.camera = cam
cam_d.clip_end = 2000

sc.render.filepath = os.path.join(OUT, "arm-lit.png")
bpy.ops.render.render(write_still=True)
print("WROTE", sc.render.filepath)
