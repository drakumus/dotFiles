"""One armour piece at a time, rendered close up.

Run: ARMOUR_GPU=1 blender -b --factory-startup -P piece.py -- <out_dir> [px_per_unit]

PIECES lists what to build (start: a single chevron lame). The camera frames
just those pieces so each can be judged in detail before the next is added.
Units: 1 = 1 logical bar px. Screen x -> X, screen y -> -Z, camera along +Y.
"""
import bpy, math, random, sys, os
from mathutils import Vector, noise as mn

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else "/tmp/piece"
PPU = int(argv[1]) if len(argv) > 1 else 8
os.makedirs(OUT, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
if os.environ.get("ARMOUR_GPU") == "1":           # user-approved dGPU use for renders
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

BAR_H = 46


def smooth(t):
    t = max(0.0, min(1.0, t)); return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ the chevron lame
def chevron_lame(name, x0, w=44, zr=-17.0, D=18.0, v_slope=0.55, flare=2.2, inset=3.2, seed=1,
                 nicks=(), dents=(), scratches=(), step=0.25, point=(2.2, 1.22, 0.55),
                 echoes=((6.0, 9.5),), dome_x=None):
    """A band laid along the bar: V leading edge (apex at the ridge, pointing toward the hand),
    parallel V trailing edge (tucks under the next piece), folded along the ridge."""
    rnd = random.Random(seed)

    def lead(z):                       # soft point: rounded apex, concave curved sides
        dz = abs(z - zr)
        pr, pe, pk = point
        sa = math.sqrt(dz * dz + pr ** 2) - pr
        return x0 + v_slope * pk * sa ** pe

    def chip(z, side):                 # battle-worn edge: ragged noise + occasional bigger chips
        n = mn.noise(Vector((z * 0.55, side * 7.3, seed)))
        c = max(0.0, n) * 1.3 + max(0.0, mn.noise(Vector((z * 1.7, side * 3.1, seed + 2)))) * 0.5
        for cz, cr in nicks:
            if side == 0 and abs(z - cz) < cr:
                c = max(c, cr * math.sqrt(1 - ((z - cz) / cr) ** 2) * (0.8 + 0.4 * mn.noise(Vector((z, cz, 1)))))
        return c

    z_bot_edge = -(BAR_H + 1)

    def bottom_chip(x):
        return max(0.0, mn.noise(Vector((x * 0.5, 9.1, seed)))) * 1.4

    def surf_y(x, z):
        R = 31.0                                                       # the arm is a cylinder: lit on top, rolling under
        dz = max(-R + 0.01, min(R - 0.01, z - (zr - 2.0)))
        return -D + (R - math.sqrt(R * R - dz * dz)) * 1.15

    z_top, z_bot = 2.0, -(BAR_H + 2)
    xs0, xs1 = x0 - 1, x0 + w + v_slope * 40 + 2
    nx, nz = int((xs1 - xs0) / step) + 1, int((z_top - z_bot) / step) + 1
    idx, verts, edist = {}, [], []
    for j in range(nz):
        z = z_top - j * step
        for i in range(nx):
            x = xs0 + i * step
            xl = lead(z)
            xr = xl + w
            if not (xl + chip(z, 0) <= x <= xr):
                continue
            if z < z_bot_edge + bottom_chip(x):
                continue
            e = x - xl                                                  # distance from the leading edge
            ed = min(e, xr - x, z - z_bot_edge, 99)                     # distance to the nearest edge
            y = surf_y(x, z)
            lip = math.sqrt(max(0.0, 1 - ((e - 1.6) / 1.8) ** 2)) if e < 3.4 else 0.0   # heavy rolled lip
            groove = math.exp(-((e - 4.2) / 0.75) ** 2)                               # dark groove behind it
            y -= flare * lip
            y += 1.0 * groove
            for k_, (r0, r1) in enumerate(echoes):                                    # nested raised ridges echoing the point
                ridge = smooth((e - r0) / 0.9) * (1 - smooth((e - r1) / 0.9))
                y -= (1.4 - 0.25 * k_) * ridge
                y += 0.8 * math.exp(-((e - r1 - 1.2) / 0.9) ** 2)
            if dome_x:
                cx_, k2 = dome_x
                y += k2 * max(0.0, x - cx_) ** 2
            y += 0.02 * mn.noise(Vector((x * 0.4, z * 0.4, seed))) + 0.012 * mn.noise(Vector((x * 1.8, z * 1.8, seed + 3)))
            for dx, dz, dr, dd in dents:
                d = math.hypot(x - dx, z - dz)
                if d < dr:
                    y += dd * (1 - d / dr) ** 0.8 * (1 + 0.3 * mn.noise(Vector((x * 0.6, z * 0.6, 4))))
            for sx0, sz0, sx1, sz1, sd in scratches:
                vx, vz = sx1 - sx0, sz1 - sz0; L = math.hypot(vx, vz)
                t = ((x - sx0) * vx + (z - sz0) * vz) / (L * L)
                if 0 <= t <= 1:
                    d = abs((x - sx0) * vz - (z - sz0) * vx) / L
                    wd = 0.35 * math.sin(t * math.pi) + 0.08
                    if d < wd:
                        y += sd * (1 - d / wd)
            idx[(i, j)] = len(verts); verts.append(Vector((x, y, z))); edist.append(ed)
    faces = []
    for j in range(nz - 1):
        for i in range(nx - 1):
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            if all(p in idx for p in q):
                faces.append(tuple(idx[p] for p in q))
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    at = me.attributes.new("edgedist", "FLOAT", "POINT")
    at.data.foreach_set("value", edist)
    ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob)
    sol = ob.modifiers.new("thick", "SOLIDIFY"); sol.thickness = 1.6; sol.offset = 1.0
    bev = ob.modifiers.new("edge", "BEVEL"); bev.width = 0.6; bev.segments = 3; bev.limit_method = "ANGLE"
    for p in me.polygons:
        p.use_smooth = True
    return ob


# ------------------------------------------------------------------ abyss steel
def steel(name):
    """Mottled, corroded steel: worm-like patches of polished vs dull metal, corrosion cell
    lines, dark pits/specks; grime in cavities, polish on edges."""
    m = bpy.data.materials.new(name)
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
        r.color_ramp.elements[0].position = p0; r.color_ramp.elements[0].color = c0
        r.color_ramp.elements[1].position = p1; r.color_ramp.elements[1].color = c1
        Lk.new(src, r.inputs["Fac"]); return r

    # mottle: distorted noise -> sharp patches
    mot = node("ShaderNodeTexNoise", Scale=0.32, Detail=8.0, Roughness=0.62, Distortion=2.2)
    Lk.new(tc.outputs["Object"], mot.inputs["Vector"])
    M0 = ramp(mot.outputs["Fac"], 0.47, (0, 0, 0, 1), 0.56, (1, 1, 1, 1))
    att = N.new("ShaderNodeAttribute"); att.attribute_name = "edgedist"
    EM = node("ShaderNodeMapRange", **{"From Min": 2.0, "From Max": 7.0, "To Min": 1.0, "To Max": 0.0})
    Lk.new(att.outputs["Fac"], EM.inputs["Value"])                  # 1 near edges -> 0 inside
    M = N.new("ShaderNodeMix"); M.data_type = "RGBA"                  # inside: plain mid steel (0.5)
    Lk.new(EM.outputs["Result"], M.inputs["Factor"]); M.inputs[6].default_value = (0.5, 0.5, 0.5, 1)
    Lk.new(M0.outputs["Color"], M.inputs[7])
    # corrosion cells
    vor = N.new("ShaderNodeTexVoronoi"); vor.feature = "DISTANCE_TO_EDGE"; vor.inputs["Scale"].default_value = 0.17
    Lk.new(tc.outputs["Object"], vor.inputs["Vector"])
    V = ramp(vor.outputs["Distance"], 0.0, (1, 1, 1, 1), 0.06, (0, 0, 0, 1))          # 1 on cell lines
    # pits / specks: small voronoi dots, gated by a sparse noise
    pv = N.new("ShaderNodeTexVoronoi"); pv.inputs["Scale"].default_value = 0.8
    Lk.new(tc.outputs["Object"], pv.inputs["Vector"])
    P0 = ramp(pv.outputs["Distance"], 0.08, (1, 1, 1, 1), 0.16, (0, 0, 0, 1))
    gate = node("ShaderNodeTexNoise", Scale=0.2, Detail=2.0)
    Lk.new(tc.outputs["Object"], gate.inputs["Vector"])
    G = ramp(gate.outputs["Fac"], 0.46, (0, 0, 0, 1), 0.56, (1, 1, 1, 1))
    P1 = N.new("ShaderNodeMath"); P1.operation = "MULTIPLY"
    Lk.new(P0.outputs["Color"], P1.inputs[0]); Lk.new(G.outputs["Color"], P1.inputs[1])
    P = N.new("ShaderNodeMath"); P.operation = "MULTIPLY"
    Lk.new(P1.outputs[0], P.inputs[0])

    Lk.new(EM.outputs["Result"], P.inputs[1])
    # base colour: dull dark <-> polished, minus cell lines and pits, minus cavity grime
    col = N.new("ShaderNodeMix"); col.data_type = "RGBA"
    Lk.new(M.outputs[2], col.inputs["Factor"])
    col.inputs[6].default_value = (0.14, 0.15, 0.17, 1); col.inputs[7].default_value = (0.62, 0.65, 0.70, 1)
    vl = N.new("ShaderNodeMix"); vl.data_type = "RGBA"; vl.blend_type = "MULTIPLY"
    Lk.new(V.outputs["Color"], vl.inputs["Factor"]); Lk.new(col.outputs[2], vl.inputs[6])
    vl.inputs[7].default_value = (1, 1, 1, 1)          # (cell lines off: read as tiles)
    pk = N.new("ShaderNodeMix"); pk.data_type = "RGBA"
    Lk.new(P.outputs[0], pk.inputs["Factor"]); Lk.new(vl.outputs[2], pk.inputs[6])
    pk.inputs[7].default_value = (0.01, 0.01, 0.012, 1)
    ao = node("ShaderNodeAmbientOcclusion", Distance=3.0)
    gr = N.new("ShaderNodeMix"); gr.data_type = "RGBA"; gr.blend_type = "MULTIPLY"
    aor = ramp(ao.outputs["AO"], 0.3, (0.1, 0.1, 0.11, 1), 0.9, (1, 1, 1, 1))
    gr.inputs["Factor"].default_value = 1.0
    Lk.new(pk.outputs[2], gr.inputs[6]); Lk.new(aor.outputs["Color"], gr.inputs[7])
    # polished convex edges
    geo = N.new("ShaderNodeNewGeometry")
    edge = node("ShaderNodeMapRange", **{"From Min": 0.52, "From Max": 0.6, "To Min": 0.0, "To Max": 0.5})
    Lk.new(geo.outputs["Pointiness"], edge.inputs["Value"])
    ed = N.new("ShaderNodeMix"); ed.data_type = "RGBA"; ed.blend_type = "SCREEN"
    Lk.new(edge.outputs["Result"], ed.inputs["Factor"]); Lk.new(gr.outputs[2], ed.inputs[6])
    ed.inputs[7].default_value = (0.9, 0.93, 0.97, 1)
    Lk.new(ed.outputs[2], bsdf.inputs["Base Color"])

    # roughness: polished patches shiny, dull patches matte, pits rough
    rg = node("ShaderNodeMapRange", **{"To Min": 0.55, "To Max": 0.16})
    Lk.new(M.outputs[2], rg.inputs["Value"])
    rp = N.new("ShaderNodeMath"); rp.operation = "MAXIMUM"
    Lk.new(rg.outputs["Result"], rp.inputs[0]); Lk.new(P.outputs[0], rp.inputs[1])
    Lk.new(rp.outputs[0], bsdf.inputs["Roughness"])

    # relief: patches slightly raised, cell lines and pits sunk
    h1 = N.new("ShaderNodeMath"); h1.operation = "MULTIPLY"; h1.inputs[1].default_value = 0.5
    Lk.new(M.outputs[2], h1.inputs[0])
    h2 = N.new("ShaderNodeMath"); h2.operation = "MULTIPLY_ADD"; h2.inputs[1].default_value = 0.0
    Lk.new(V.outputs["Color"], h2.inputs[0]); Lk.new(h1.outputs[0], h2.inputs[2])
    h3 = N.new("ShaderNodeMath"); h3.operation = "MULTIPLY_ADD"; h3.inputs[1].default_value = -1.2
    Lk.new(P.outputs[0], h3.inputs[0]); Lk.new(h2.outputs[0], h3.inputs[2])
    bump = node("ShaderNodeBump", Strength=0.3, Distance=0.5)
    Lk.new(h3.outputs[0], bump.inputs["Height"]); Lk.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    Lk.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return m


MAT = steel("steel")

# ------------------------------------------------------------------ what to build
FRAME = (-6, 126, -(BAR_H + 4), 4)
pieces = [
    # bottom of the stack: points step out down the arm; each sits under the next
    chevron_lame("shoulder_c", x0=0, w=40, seed=21, flare=2.4, D=18.0,
                 v_slope=1.0, point=(0.9, 0.78, 2.4), echoes=(),
                 nicks=[(-31.0, 1.6), (-12.0, 1.1)]),
    chevron_lame("shoulder_b", x0=9, w=46, seed=17, flare=2.4, D=19.8,
                 v_slope=1.0, point=(0.9, 0.78, 2.4), echoes=(),
                 nicks=[(-4.0, 1.3), (-38.0, 1.8)]),
    chevron_lame("shoulder_a", x0=18, w=140, seed=11, flare=2.6, D=21.6,
                 v_slope=1.0, point=(0.9, 0.78, 2.4), echoes=(),
                 dome_x=(58.0, 0.0035),
                 nicks=[(-36.0, 2.2), (-9.0, 1.6), (-27.0, 1.2)]),
]
for ob in pieces:
    ob.data.materials.append(MAT)

# ------------------------------------------------------------------ light + camera (same rig as the bar)
world = bpy.data.worlds.new("w"); sc.world = world
bg = world.node_tree.nodes.get("Background") or world.node_tree.nodes.new("ShaderNodeBackground")
bg.inputs["Color"].default_value = (0.015, 0.017, 0.024, 1)
wo = world.node_tree.nodes.get("World Output") or world.node_tree.nodes.new("ShaderNodeOutputWorld")
world.node_tree.links.new(bg.outputs["Background"], wo.inputs["Surface"])


def area(name, loc, rot, size, energy, color=(1, 1, 1)):
    ld = bpy.data.lights.new(name, "AREA"); ld.size = size[0]; ld.shape = "RECTANGLE"; ld.size_y = size[1]
    ld.energy = energy; ld.color = color
    lo = bpy.data.objects.new(name, ld); lo.location = loc; lo.rotation_euler = [math.radians(r) for r in rot]
    sc.collection.objects.link(lo)


area("key", (-80, -300, 170), (58, 0, -18), (320, 160), 2.6e5, (0.86, 0.91, 1.0))
area("rim", (220, -120, 140), (45, 0, 40), (200, 60), 2.2e5, (0.35, 0.55, 1.0))
area("top", (40, -90, 150), (30, 0, 0), (600, 70), 1.0e5)
area("bounce", (40, -220, -200), (130, 0, 0), (500, 160), 2.2e5, (0.3, 0.45, 0.95))

xmin, xmax, zmin, zmax = FRAME
cam_d = bpy.data.cameras.new("cam"); cam_d.type = "ORTHO"; cam_d.ortho_scale = xmax - xmin; cam_d.clip_end = 2000
cam = bpy.data.objects.new("cam", cam_d); cam.location = ((xmin + xmax) / 2, -800, (zmin + zmax) / 2)
cam.rotation_euler = (math.radians(90), 0, 0)
sc.collection.objects.link(cam); sc.camera = cam
sc.render.resolution_x = (xmax - xmin) * PPU; sc.render.resolution_y = (zmax - zmin) * PPU

sc.render.filepath = os.path.join(OUT, "piece.png")
bpy.ops.render.render(write_still=True)
print("WROTE", sc.render.filepath)
