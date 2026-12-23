"""Shoulder + upper arm for the bar, in 3D (Blender, headless).

Run: ARMOUR_GPU=1 blender -b --factory-startup -P shoulder_arm.py -- <out_dir> [px_per_unit]

Read from ~/Pictures/abyss.jpg (rotated so the shoulder is at the right):
  * every plate edge is a bat-wing scallop: a sharp cusp on the arm's crest,
    concave arcs sweeping back either side, sweeping forward again to smaller
    points at the limb's edges
  * every plate is a tilted shingle: its visible band rises toward its own
    edge, then drops in shadow onto the plate beneath (shoulder side on top)
  * a soft ridge runs through the cusps: lit upper face, darker lower face
  * key light from the shoulder side so each edge shadows the plate below
  * steel: dark patina, fine damask + pits only near edges, chipped edges
Units: 1 = 1 logical bar px. Screen x -> X, screen y -> -Z, camera along +Y.
"""
import bpy, math, random, sys, os
from mathutils import Vector, noise as mn

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else "/tmp/shoulder_arm"
PPU = int(argv[1]) if len(argv) > 1 else 6
os.makedirs(OUT, exist_ok=True)
W, H = 540, 62
STEP = 0.3

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
if os.environ.get("ARMOUR_GPU") == "1":            # user-approved dGPU use for Blender renders
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "OPTIX"; prefs.get_devices()
    for d in prefs.devices:
        d.use = d.type == "OPTIX"
    sc.cycles.device = "GPU"; sc.cycles.samples = 200; sc.cycles.use_denoising = True
else:
    sc.cycles.device = "CPU"; sc.cycles.samples = 300; sc.cycles.use_denoising = False
sc.render.film_transparent = True
sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "Standard"
sc.render.resolution_x, sc.render.resolution_y = W * PPU, H * PPU


def smooth(t):
    t = max(0.0, min(1.0, t)); return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ the limb surface
CREST = -19.0            # the ridge through the cusps (screen y = 19 of a 46 px bar)
Z_TOP, Z_BOT = 2.0, -47.0


def bulk(x):              # the shoulder is bulkier than the arm
    return smooth((x - 370.0) / 70.0)


def z_bot(x):             # ...and hangs lower
    return Z_BOT - 9.0 * bulk(x) + 5.5 * smooth((x - 492.0) / 44.0)      # a lobe, rising again toward the end


def base_y(x, z, crease=0.30, crest=CREST, flat=0.0):
    """A rounded limb with a soft ridge along the crest: lit upper face, lower face rolling under."""
    R = (36.0 + 8.0 * bulk(x)) * (1.0 + 1.3 * flat)
    dz = max(-R + 0.01, min(R - 0.01, z - (crest - 3.0 - 3.0 * bulk(x))))
    y = -20.0 - 4.0 * bulk(x) + (R - math.sqrt(R * R - dz * dz)) * 1.1
    d = z - crest
    y += crease * (math.sqrt(d * d + 30.0) - 5.48)         # soft ridge, not a hard fold
    return y


# ------------------------------------------------------------------ plates
class Plate:
    def __init__(self, name, x, sag=8.0, tilt=4.5, top=(5.0, 5.0), bot=(-48.0, 6.5),
                 bites=(), crease=0.30, seed=1, dome=None, chip=1.0, blunt=0.0,
                 ridge=0.0, rim=None, dents=(), cracks=(), curls=(), flat=0.0, lip=(0.45, 1.6)):
        self.name, self.x, self.sag, self.tilt = name, x, sag, tilt
        self.crest = CREST + random.Random(seed * 13).uniform(-2.2, 2.2)
        self.top, self.bot, self.blunt = top, bot, blunt
        self.ridge, self.rim, self.dents, self.cracks, self.curls = ridge, rim, dents, cracks, curls
        self.flat, self.lip = flat, lip
        self.bites, self.crease, self.seed, self.dome, self.chip_amt = bites, crease, seed, dome, chip

    def lead(self, z):
        """Bat-wing edge: a main cusp on the crest, circular-ish arcs bowing into the plate,
        sweeping forward again to smaller points at the limb's edges."""
        c = self.crest
        zb, xb = self.top if z >= c else self.bot
        t = max(0.0, min(1.0, (z - c) / (zb - c)))
        x = xb * t + self.sag * math.sin(math.pi * t) ** 0.85
        if self.blunt:                                           # a worn-down point
            x = max(x, self.blunt * (1 - abs(z - c) / 3.0))
        return self.x + x

    def chip(self, z):
        s = self.seed
        c = max(0.0, mn.noise(Vector((z * 0.45, s * 3.7, 0.0)))) ** 1.6 * 1.3
        c += max(0.0, mn.noise(Vector((z * 1.6, s * 1.3, 5.0)))) * 0.3
        return c * self.chip_amt


# hand end at the left, shoulder at the right; later plates lie over earlier ones
PLATES = [
    Plate("arm0", 13, seed=1, bites=[(-33.0, 2.0)]),
    Plate("arm1", 89, seed=2, sag=8.5, bites=[(-8.0, 1.6), (-40.0, 1.4)]),
    Plate("arm2", 165, seed=3, sag=7.5, blunt=2.2),                                 # broken point
    Plate("arm3", 241, seed=4, sag=8.5, bites=[(-28.0, 1.8)]),
    Plate("arm4", 317, seed=5, sag=8.0, bites=[(-4.0, 1.4), (-37.0, 2.2)]),
    Plate("shoulder_c", 379, seed=6, sag=9.5, tilt=5.0, bot=(-54.0, 9.0), top=(5.0, 7.0), bites=[(-30.0, 1.6)],
          curls=[(-44.0, -34.0, 1.4)]),
    Plate("shoulder_b", 401, seed=7, sag=10.5, tilt=5.0, bot=(-56.0, 10.0), top=(5.0, 8.0), bites=[(-9.0, 1.5)],
          cracks=[(-31.0, 9.0, 0.35)], dents=[(424.0, -38.0, 6.0, 3.0, 0.5, 1.0)]),
    Plate("shoulder_a", 424, seed=8, sag=11.5, tilt=5.5, bot=(-56.5, 11.0), top=(5.0, 9.0), crease=0.62, ridge=1.3, flat=1.0, lip=(1.0, 2.6),
          dome=(486.0, 0.0030), rim=533.0, bites=[(-40.0, 2.0)],
          dents=[(472.0, -30.0, 13.0, 6.0, 0.45, 1.7), (503.0, -8.0, 8.0, 3.5, -0.3, 1.0),
                 (456.0, -5.0, 4.5, 2.5, 0.9, 0.6), (512.0, -41.0, 6.0, 3.0, 0.1, 0.9)],
          cracks=[(-12.0, 11.0, -0.25)], curls=[(-30.0, -22.0, 1.6)]),
]
OVER = 12.0


def build(i):
    P = PLATES[i]
    nxt = PLATES[i + 1] if i + 1 < len(PLATES) else None
    x_lo = P.x - 1
    x_hi = (nxt.x + OVER + 26) if nxt else W + 2
    nx, nz = int((x_hi - x_lo) / STEP) + 1, int((Z_TOP - Z_BOT + 9) / STEP) + 1
    idx, verts, edist = {}, [], []
    for j in range(nz):
        z = Z_TOP - j * STEP
        lead = P.lead(z)
        xl = lead + P.chip(z)
        xr = (nxt.lead(z) + OVER) if nxt else W + 2
        vis = (nxt.lead(z) - lead) if nxt else 90.0            # width of the visible band at this height
        for ii in range(nx):
            x = x_lo + ii * STEP
            if not (xl <= x <= xr):
                continue
            zb = z_bot(x) + max(0.0, mn.noise(Vector((x * 0.4, P.seed * 2.1, 3.0)))) * 1.6    # worn lower edge
            if z < zb:
                continue
            if any(math.hypot(x - P.lead(bz), z - bz) < br * (1 + 0.45 * mn.noise(Vector((x * 0.6, z * 0.6, P.seed))))
                   for bz, br in P.bites):
                continue
            e = x - lead
            u = e / max(1.0, vis)
            # cracks: thin slits running in from the leading edge
            cracked = False
            for cz, clen, cang in P.cracks:
                ox, oz = P.lead(cz), cz
                dx_, dz_ = math.cos(cang), math.sin(cang)
                t = ((x - ox) * dx_ + (z - oz) * dz_) / clen
                if 0 <= t <= 1:
                    wob = 0.5 * mn.noise(Vector((t * 5.0, cz, P.seed)))
                    d = abs((x - ox) * dz_ - (z - oz) * dx_ + wob)
                    if d < 0.42 * (1 - t) + 0.10:
                        cracked = True
            if cracked:
                continue
            y = base_y(x, z, P.crease, P.crest, P.flat)
            if P.ridge:                                         # a raised spine running back from the point, fading out
                dzr = z - P.crest
                y -= P.ridge * math.exp(-(dzr / 3.2) ** 2) * (1 - 0.75 * smooth((x - P.x - 8.0) / 100.0))
            y -= P.tilt * (1 - smooth(u)) ** 1.3                # the shingle: proud at its edge, tucked at its tail
            y += 1.6 * smooth((u - 0.72) / 0.28)                # the tail dives under the next plate
            y -= P.lip[0] * (1 - smooth(e / P.lip[1]))          # edge rolled outward
            # hand-forged unevenness (broad) + fine hammering
            y += 0.22 * mn.noise(Vector((x * 0.10, z * 0.10, P.seed * 9.0)))
            y += 0.035 * mn.noise(Vector((x * 0.9, z * 0.9, P.seed + 40.0)))
            if P.dome and x > P.dome[0]:
                y += P.dome[1] * (x - P.dome[0]) ** 2           # the shoulder cap rounds away at its end
            ed_extra = 99.0
            if P.rim:                                           # a turned-up rim along the far end
                xr_ = P.rim - 0.006 * (z - P.crest) ** 2
                y -= 1.9 * math.exp(-((x - xr_) / 3.2) ** 2)
                y += 0.7 * math.exp(-((x - (xr_ - 6.0)) / 1.3) ** 2)
                ed_extra = abs(x - xr_) * 0.8
            for dx0, dz0, rx_, rz_, ang, dd in P.dents:         # dents: lopsided, elongated, crumpled
                wx = x + 1.6 * mn.noise(Vector((x * 0.22, z * 0.22, dx0)))
                wz = z + 1.6 * mn.noise(Vector((x * 0.22, z * 0.22, dz0 + 50.0)))
                ca, sa = math.cos(ang), math.sin(ang)
                lx = ((wx - dx0) * ca + (wz - dz0) * sa) / rx_
                lz = (-(wx - dx0) * sa + (wz - dz0) * ca) / rz_
                d = math.hypot(lx * (1.35 if lx > 0 else 0.8), lz)      # steeper on the side the blow came from
                if d < 1.0:
                    y += dd * (1 - d) ** 1.6 * (1 + 0.3 * mn.noise(Vector((x * 0.7, z * 0.7, dx0 + 9.0))))
            for c0, c1, camt in P.curls:                        # a stretch of edge bent outward
                if c0 <= z <= c1 and e < 5.0:
                    y -= camt * (1 - e / 5.0) ** 2 * math.sin((z - c0) / (c1 - c0) * math.pi)
            idx[(ii, j)] = len(verts)
            verts.append(Vector((x, y, z)))
            edist.append(min(e, z - zb + 0.5, ed_extra, 99.0))
    faces = []
    for j in range(nz - 1):
        for ii in range(nx - 1):
            q = [(ii, j), (ii + 1, j), (ii + 1, j + 1), (ii, j + 1)]
            if all(k in idx for k in q):
                faces.append(tuple(idx[k] for k in q))
    me = bpy.data.meshes.new(P.name); me.from_pydata(verts, [], faces); me.update()
    at = me.attributes.new("edgedist", "FLOAT", "POINT"); at.data.foreach_set("value", edist)
    ob = bpy.data.objects.new(P.name, me); bpy.context.collection.objects.link(ob)
    sol = ob.modifiers.new("thick", "SOLIDIFY"); sol.thickness = 1.9; sol.offset = 1.0
    bev = ob.modifiers.new("edge", "BEVEL"); bev.width = 0.45; bev.segments = 3; bev.limit_method = "ANGLE"
    for poly in me.polygons:
        poly.use_smooth = True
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

    def noise(scale, detail=4.0, rough=0.6, dist=0.0):
        n = node("ShaderNodeTexNoise", Scale=scale, Detail=detail, Roughness=rough, Distortion=dist)
        Lk.new(tc.outputs["Object"], n.inputs["Vector"]); return n.outputs["Fac"]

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

    def edge_mask(d0, d1):
        a = N.new("ShaderNodeAttribute"); a.attribute_name = "edgedist"
        mr = node("ShaderNodeMapRange", **{"From Min": d0, "From Max": d1, "To Min": 1.0, "To Max": 0.0})
        mr.interpolation_type = "SMOOTHSTEP"
        Lk.new(a.outputs["Fac"], mr.inputs["Value"]); return mr.outputs["Result"]

    EM, EM2 = edge_mask(1.5, 8.0), edge_mask(2.0, 11.0)
    damask = math_("MULTIPLY", ramp(noise(0.3, 6.0, 0.6, 2.4), 0.47, 0.0, 0.56, 1.0), EM)     # fine, edges only
    patina = ramp(noise(0.13, 5.0, 0.55, 0.0), 0.30, 0.0, 0.75, 1.0)                           # broad dull/bright blotches
    vor = N.new("ShaderNodeTexVoronoi"); vor.inputs["Scale"].default_value = 0.9
    Lk.new(tc.outputs["Object"], vor.inputs["Vector"])
    pits = math_("MULTIPLY", math_("MULTIPLY", ramp(vor.outputs["Distance"], 0.07, 1.0, 0.15, 0.0),
                                   ramp(noise(0.18, 2.0), 0.48, 0.0, 0.58, 1.0)), EM2)

    col = mix(patina, (0.20, 0.21, 0.24), (0.36, 0.38, 0.43))
    col = mix(math_("MULTIPLY", damask, 0.85), col, (0.72, 0.75, 0.80))
    col = mix(pits, col, (0.008, 0.008, 0.01))
    ao = node("ShaderNodeAmbientOcclusion", Distance=4.0)
    col = mix(1.0, col, ramp(ao.outputs["AO"], 0.25, 0.08, 0.9, 1.0), "MULTIPLY")
    geo = N.new("ShaderNodeNewGeometry")
    wear = node("ShaderNodeMapRange", **{"From Min": 0.52, "From Max": 0.60, "To Min": 0.0, "To Max": 0.6})
    Lk.new(geo.outputs["Pointiness"], wear.inputs["Value"])
    col = mix(wear.outputs["Result"], col, (0.90, 0.93, 0.97), "SCREEN")
    Lk.new(col, bsdf.inputs["Base Color"])

    r1 = node("ShaderNodeMapRange", **{"To Min": 0.58, "To Max": 0.36})
    Lk.new(patina, r1.inputs["Value"])
    rough = mix(damask, r1.outputs["Result"], (0.17, 0.17, 0.17))
    rough = mix(pits, rough, (0.9, 0.9, 0.9))
    mp = N.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (0.10, 1.0, 2.2)
    Lk.new(tc.outputs["Object"], mp.inputs["Vector"])
    hn = node("ShaderNodeTexNoise", Scale=3.0, Detail=2.0)
    Lk.new(mp.outputs["Vector"], hn.inputs["Vector"])
    hair = ramp(hn.outputs["Fac"], 0.63, 0.0, 0.67, 1.0)
    rough = mix(math_("MULTIPLY", hair, 0.25), rough, (0.14, 0.14, 0.14))
    h = math_("MULTIPLY_ADD", damask, 0.5, math_("MULTIPLY", noise(2.5, 2.0), 0.15))
    h = math_("MULTIPLY_ADD", hair, -0.04, h)
    h = math_("MULTIPLY_ADD", pits, -1.2, h)
    Lk.new(rough, bsdf.inputs["Roughness"])
    bump = node("ShaderNodeBump", Strength=0.3, Distance=0.5)
    Lk.new(h, bump.inputs["Height"]); Lk.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    Lk.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return m


MAT = steel()
ONLY = [n for n in os.environ.get("ARMOUR_ONLY", "").split(",") if n]
for i in range(len(PLATES)):
    if not ONLY or PLATES[i].name in ONLY:
        build(i).data.materials.append(MAT)

# ------------------------------------------------------------------ light + camera
world = bpy.data.worlds.new("w"); sc.world = world
bg = world.node_tree.nodes.get("Background") or world.node_tree.nodes.new("ShaderNodeBackground")
bg.inputs["Color"].default_value = (0.012, 0.014, 0.022, 1)
wo = world.node_tree.nodes.get("World Output") or world.node_tree.nodes.new("ShaderNodeOutputWorld")
world.node_tree.links.new(bg.outputs["Background"], wo.inputs["Surface"])


def area(name, loc, target, size, energy, color=(1, 1, 1)):
    ld = bpy.data.lights.new(name, "AREA"); ld.shape = "RECTANGLE"; ld.size, ld.size_y = size
    ld.energy = energy; ld.color = color
    lo = bpy.data.objects.new(name, ld); lo.location = loc
    lo.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(lo)


E = float(os.environ.get("ARMOUR_EXPOSURE", "1.0"))
sun_d = bpy.data.lights.new("sun", "SUN"); sun_d.energy = 6.0 * E; sun_d.angle = math.radians(6); sun_d.color = (0.90, 0.94, 1.0)
sun = bpy.data.objects.new("sun", sun_d)
sun.rotation_euler = Vector((-1.15, 1.0, -0.38)).to_track_quat("-Z", "Y").to_euler()   # travels left, in, down
sc.collection.objects.link(sun)
area("top", (270, -70, 170), (270, -10, -20), (900, 60), 0.15e5 * E, (0.9, 0.94, 1.0))        # faint band along the crest
area("rim", (-140, -220, -20), (200, 0, -24), (160, 120), 1.2e5 * E, (0.35, 0.55, 1.0))      # blue glints from the hand side
area("bounce", (270, -240, -230), (270, 0, -30), (700, 160), 0.85e5 * E, (0.5, 0.62, 0.95))   # cold fill underneath

FX0, FX1 = [float(v) for v in os.environ.get("ARMOUR_FRAME", f"0,{W}").split(",")]
sc.render.resolution_x = int((FX1 - FX0) * PPU)
cam_d = bpy.data.cameras.new("cam"); cam_d.type = "ORTHO"; cam_d.ortho_scale = FX1 - FX0; cam_d.clip_end = 3000
cam = bpy.data.objects.new("cam", cam_d); cam.location = ((FX0 + FX1) / 2, -900, Z_TOP - H / 2)
cam.rotation_euler = (math.radians(90), 0, 0)
sc.collection.objects.link(cam); sc.camera = cam

sc.render.filepath = os.path.join(OUT, "shoulder_arm.png")
bpy.ops.render.render(write_still=True)
print("WROTE", sc.render.filepath)
