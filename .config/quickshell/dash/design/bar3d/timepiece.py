"""The Time tab's timepiece in 3D (Blender, headless), sharing the shoulder generator's metal recipe
and light rig (bar3d/plate2.py, locked-bar-2026-12-22/bar.py).

Run: ARMOUR_GPU=1 blender -b --factory-startup -P timepiece.py -- <out_dir> [px_per_unit]
     TP_NIGHT=1 for the silver night version.  TP_TIME=13:42:17 to set the hands.

Everything on it shows something real: minute pips lit to the minute, Roman numerals, a 24 h ring with
the daylight gilded and a sun bead, a moon window, a seconds gear with a crystal marker, a weekday dial,
a date window. Units: 1 = 1 px of a 300 px dial. x right, screen y -> -Z, camera looks along +Y.
"""
import bpy, math, random, sys, os
from mathutils import Vector, noise as mn

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else "/tmp/timepiece"
PPU = int(argv[1]) if len(argv) > 1 else 3
os.makedirs(OUT, exist_ok=True)
NIGHT = os.environ.get("TP_NIGHT") == "1"
HH, MM, SS = [int(v) for v in os.environ.get("TP_TIME", "21:10:48" if NIGHT else "13:42:17").split(":")]
# Layers for the live dash (TP_LAYER): base = no hands, nothing lit; lit = no hands, every pip and crystal lit
# (the dash reveals it by angle); hour / minute / second / hub = that part alone, pointing at 12, on transparency.
LAYER = os.environ.get("TP_LAYER", "")
LIT_MM = 59 if LAYER == "lit" else (-1 if LAYER else MM)
LIT_H = 12 if LAYER == "lit" else (0 if LAYER else (HH % 12 or 12))
if LAYER:
    HH = MM = SS = 0
WEEKDAY, DATE, MOON = 1, 22, 0.42
SUNRISE, SUNSET = 7 + 41 / 60, 16 + 28 / 60
FONT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "fonts", "Metamorphous-Regular.ttf")
TAU = math.pi * 2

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
COL = bpy.context.collection


# ------------------------------------------------------------------ materials (the shoulder's recipe)
def metal(name, base, rough=(0.16, 0.32), grime=True):
    """Mottled roughness, dark grime in the recesses, worn bright edges: as on the shoulder plate."""
    m = bpy.data.materials.new(name)
    nt = m.node_tree; N = nt.nodes; Lk = nt.links
    for n in list(N):
        N.remove(n)
    out = N.new("ShaderNodeOutputMaterial"); bsdf = N.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = 1.0
    tc = N.new("ShaderNodeTexCoord")
    n1 = N.new("ShaderNodeTexNoise"); n1.inputs["Scale"].default_value = 0.30; n1.inputs["Detail"].default_value = 3
    Lk.new(tc.outputs["Object"], n1.inputs["Vector"])
    r1 = N.new("ShaderNodeMapRange"); r1.inputs["From Min"].default_value = 0.3; r1.inputs["From Max"].default_value = 0.7
    r1.inputs["To Min"].default_value, r1.inputs["To Max"].default_value = rough[1], rough[0]
    Lk.new(n1.outputs["Fac"], r1.inputs["Value"]); Lk.new(r1.outputs["Result"], bsdf.inputs["Roughness"])
    col = N.new("ShaderNodeRGB"); col.outputs[0].default_value = (*base, 1)
    last = col.outputs[0]
    if grime:
        ao = N.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = 2.5
        ramp = N.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].position = 0.3; ramp.color_ramp.elements[0].color = (0.16, 0.14, 0.12, 1)
        ramp.color_ramp.elements[1].position = 0.93; ramp.color_ramp.elements[1].color = (1, 1, 1, 1)
        Lk.new(ao.outputs["AO"], ramp.inputs["Fac"])
        mul = N.new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"; mul.inputs["Factor"].default_value = 1.0
        Lk.new(last, mul.inputs[6]); Lk.new(ramp.outputs["Color"], mul.inputs[7]); last = mul.outputs[2]
    geo = N.new("ShaderNodeNewGeometry")
    wear = N.new("ShaderNodeMapRange")
    wear.inputs["From Min"].default_value, wear.inputs["From Max"].default_value = 0.52, 0.60
    wear.inputs["To Min"].default_value, wear.inputs["To Max"].default_value = 0.0, 0.6
    Lk.new(geo.outputs["Pointiness"], wear.inputs["Value"])
    scr = N.new("ShaderNodeMix"); scr.data_type = "RGBA"; scr.blend_type = "SCREEN"
    Lk.new(wear.outputs["Result"], scr.inputs["Factor"]); Lk.new(last, scr.inputs[6]); scr.inputs[7].default_value = (0.95, 0.95, 0.95, 1)
    Lk.new(scr.outputs[2], bsdf.inputs["Base Color"])
    n2 = N.new("ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = 1.6; n2.inputs["Detail"].default_value = 2
    Lk.new(tc.outputs["Object"], n2.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.05; bump.inputs["Distance"].default_value = 0.4
    Lk.new(n2.outputs["Fac"], bump.inputs["Height"]); Lk.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    Lk.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return m


def enamel(name, base, rough=0.28, spec=0.5):
    m = bpy.data.materials.new(name)
    b = m.node_tree.nodes.get("Principled BSDF") or m.node_tree.nodes.new("ShaderNodeBsdfPrincipled")
    b.inputs["Base Color"].default_value = (*base, 1); b.inputs["Roughness"].default_value = rough
    b.inputs["Specular IOR Level"].default_value = spec
    return m


def glow(name, color, strength):
    m = bpy.data.materials.new(name)
    nt = m.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial"); em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*color, 1); em.inputs["Strength"].default_value = strength
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return m


MAIN = metal("main", (0.66, 0.72, 0.82) if NIGHT else (1.0, 0.66, 0.22))       # silver by night, gold by day
GOLD = metal("gold", (1.0, 0.78, 0.36))
SILV = metal("silver", (0.66, 0.72, 0.82))
BLUED = metal("blued", (0.050, 0.065, 0.11), rough=(0.26, 0.46))
FACE = enamel("face", (0.006, 0.012, 0.045), 0.22)
DARK = enamel("dark", (0.004, 0.005, 0.008), 0.6)
WHITE = glow("white", (0.90, 0.95, 1.0), 2.6)
BLUE = glow("blue", (0.25, 0.55, 1.0), 5.0)
MOONLIT = glow("moonlit", (0.85, 0.90, 1.0), 1.5)
font = bpy.data.fonts.load(FONT)


# ------------------------------------------------------------------ builders
def lathe(name, profile, mat, seg=192, a0=0.0, a1=TAU, centre=(0.0, 0.0)):
    """Revolve a (radius, y) profile round the dial axis; y negative = toward the camera."""
    full = abs(a1 - a0 - TAU) < 1e-6
    n = seg if full else seg + 1
    verts, faces = [], []
    for i in range(n):
        a = a0 + (a1 - a0) * i / seg
        for r, y in profile:
            verts.append((centre[0] + math.cos(a) * r, y, centre[1] + math.sin(a) * r))
    P = len(profile)
    for i in range(n - 1 if not full else n):
        j = (i + 1) % n
        for k in range(P - 1):
            faces.append((i * P + k, j * P + k, j * P + k + 1, i * P + k + 1))
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(name, me); COL.objects.link(ob); me.materials.append(mat)
    return ob


def bead_profile(r, w, h, y=0.0, n=10):                 # a half-round bead of width w at radius r
    return [(r - w / 2 + w * i / n, y - h * math.sin(math.pi * i / n)) for i in range(n + 1)]


def bead_ring(r, w, h, mat, y=0.0, centre=(0.0, 0.0), seg=192):
    return lathe("bead", bead_profile(r, w, h, y), mat, seg, centre=centre)


def plate_ring(r0, r1, mat, y=0.0, dome=0.5):
    return lathe("plate", [(r0, y), ((r0 + r1) / 2, y - dome), (r1, y)], mat)


def curve2d(name, outlines, mat, depth, bevel, loc, angle=0.0):
    """Flat part cut from outlines (holes = extra loops), with thickness and bevelled edges, facing the camera.
    Outline coordinates: x right, y up. angle = clockwise turn from 12 o'clock."""
    cu = bpy.data.curves.new(name, "CURVE"); cu.dimensions = "2D"; cu.fill_mode = "BOTH"
    cu.extrude = depth / 2; cu.bevel_depth = bevel; cu.bevel_resolution = 2
    for pts in outlines:
        sp = cu.splines.new("POLY"); sp.points.add(len(pts) - 1)
        for i, (x, y) in enumerate(pts):
            sp.points[i].co = (x, y, 0, 1)
        sp.use_cyclic_u = True
    cu.materials.append(mat)
    ob = bpy.data.objects.new(name, cu); COL.objects.link(ob)
    ob.rotation_euler = (math.pi / 2, angle, 0); ob.location = (loc[0], loc[2], loc[1])
    return ob


def text(body, size, mat, x, z, y, angle=0.0):
    fc = bpy.data.curves.new("txt", "FONT"); fc.body = body; fc.font = font; fc.size = size
    fc.align_x = "CENTER"; fc.align_y = "CENTER"; fc.extrude = 0.12
    fc.materials.append(mat)
    ob = bpy.data.objects.new("txt", fc); COL.objects.link(ob)
    ob.rotation_euler = (math.pi / 2, angle, 0); ob.location = (x, y, z)
    return ob


def sphere(r, mat, x, z, y, squash=1.0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=10, radius=r, location=(x, y, z))
    ob = bpy.context.active_object; ob.scale = (1, squash, 1); ob.data.materials.append(mat)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def box(w, h, d, mat, x, z, y, angle=0.0):               # a small bar, turned clockwise from 12
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z))
    ob = bpy.context.active_object; ob.scale = (w, d, h); ob.rotation_euler = (0, angle, 0); ob.data.materials.append(mat)
    return ob


def on_dial(frac, r):                                   # position at a clock fraction (0 = 12, clockwise)
    a = frac * TAU
    return math.sin(a) * r, math.cos(a) * r


def circle(r, n=48, cx=0.0, cy=0.0):
    return [(cx + math.cos(TAU * i / n) * r, cy + math.sin(TAU * i / n) * r) for i in range(n)]


# ------------------------------------------------------------------ the dial: pure metal, no embedded information
def wire(pts, mat, radius, y=-0.9):
    """A raised filigree wire along (x, z) points."""
    cu = bpy.data.curves.new("wire", "CURVE"); cu.dimensions = "3D"; cu.bevel_depth = radius; cu.bevel_resolution = 3; cu.use_fill_caps = True
    sp = cu.splines.new("POLY"); sp.points.add(len(pts) - 1)
    for i, (x, z) in enumerate(pts):
        sp.points[i].co = (x, y, z, 1)
    cu.materials.append(mat)
    ob = bpy.data.objects.new("wire", cu); COL.objects.link(ob)
    return ob


def sector(theta, r, t):                                # local (radial, tangential) -> world (x, z); theta clockwise from 12
    return math.sin(theta) * r + math.cos(theta) * t, math.cos(theta) * r - math.sin(theta) * t


def scroll(c, start, turns, n=40):                      # a spiral from `start` curling in toward centre `c`
    r0 = math.hypot(start[0] - c[0], start[1] - c[1]); a0 = math.atan2(start[1] - c[1], start[0] - c[0])
    sgn = 1 if c[1] >= 0 else -1
    return [(c[0] + math.cos(a0 + sgn * turns * TAU * k / n) * r0 * (1 - 0.82 * k / n),
             c[1] + math.sin(a0 + sgn * turns * TAU * k / n) * r0 * (1 - 0.82 * k / n)) for k in range(n + 1)]


R = 108.0
INK = enamel("ink", (0.0015, 0.0015, 0.002), 0.9, 0.0)        # the black filling of the engraving
PLATE = metal("plate", (0.70, 0.76, 0.86) if NIGHT else (1.0, 0.64, 0.20), rough=(0.18, 0.40), grime=True)
PLATE.node_tree.nodes["Bump"].inputs["Strength"].default_value = 0.03


def add_pits(m, worn=None):                             # sparse clustered dark pits, as on the shoulder plate
    nt = m.node_tree; N = nt.nodes; Lk = nt.links
    bsdf = next(n for n in N if n.type == "BSDF_PRINCIPLED")
    src = bsdf.inputs["Base Color"].links[0].from_socket
    tc = N.new("ShaderNodeTexCoord")
    def nr(scale, p0, p1):
        n = N.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = 3
        Lk.new(tc.outputs["Object"], n.inputs["Vector"])
        r = N.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].position = p0; r.color_ramp.elements[0].color = (0, 0, 0, 1)
        r.color_ramp.elements[1].position = p1; r.color_ramp.elements[1].color = (1, 1, 1, 1)
        Lk.new(n.outputs["Fac"], r.inputs["Fac"]); return r.outputs["Color"]
    mul = N.new("ShaderNodeMath"); mul.operation = "MULTIPLY"
    Lk.new(nr(1.3, 0.66, 0.71), mul.inputs[0]); Lk.new(nr(0.10, 0.46, 0.62), mul.inputs[1])
    mix = N.new("ShaderNodeMix"); mix.data_type = "RGBA"
    Lk.new(mul.outputs[0], mix.inputs["Factor"]); Lk.new(src, mix.inputs[6]); mix.inputs[7].default_value = (0.01, 0.01, 0.012, 1)
    Lk.new(mix.outputs[2], bsdf.inputs["Base Color"])
    tarn = N.new("ShaderNodeMix"); tarn.data_type = "RGBA"; tarn.blend_type = "MULTIPLY"       # broad uneven tarnish
    Lk.new(nr(0.045, 0.35, 0.75), tarn.inputs["Factor"]); Lk.new(mix.outputs[2], tarn.inputs[6]); tarn.inputs[7].default_value = (0.55, 0.55, 0.58, 1)
    Lk.new(tarn.outputs[2], bsdf.inputs["Base Color"])
    if worn:                                            # heavier, blotchy tarnish at two scales; rubbed bright patches; duller sheen
        t2 = N.new("ShaderNodeMix"); t2.data_type = "RGBA"; t2.blend_type = "MULTIPLY"
        Lk.new(nr(0.07, 0.38, 0.62), t2.inputs["Factor"]); Lk.new(tarn.outputs[2], t2.inputs[6]); t2.inputs[7].default_value = (*worn, 1)
        t3 = N.new("ShaderNodeMix"); t3.data_type = "RGBA"; t3.blend_type = "MULTIPLY"
        Lk.new(nr(0.26, 0.44, 0.60), t3.inputs["Factor"]); Lk.new(t2.outputs[2], t3.inputs[6]); t3.inputs[7].default_value = (*[min(1.0, c * 1.7) for c in worn], 1)
        rub = N.new("ShaderNodeMix"); rub.data_type = "RGBA"; rub.blend_type = "SCREEN"
        rubf = N.new("ShaderNodeMath"); rubf.operation = "MULTIPLY"; rubf.inputs[1].default_value = 0.22
        Lk.new(nr(0.12, 0.60, 0.72), rubf.inputs[0]); Lk.new(rubf.outputs[0], rub.inputs["Factor"])
        Lk.new(t3.outputs[2], rub.inputs[6]); rub.inputs[7].default_value = (0.9, 0.9, 0.9, 1)
        Lk.new(rub.outputs[2], bsdf.inputs["Base Color"])
        rsrc = bsdf.inputs["Roughness"].links[0].from_socket
        rm = N.new("ShaderNodeMix"); rm.data_type = "RGBA"
        Lk.new(nr(0.07, 0.38, 0.62), rm.inputs["Factor"]); Lk.new(rsrc, rm.inputs[6]); rm.inputs[7].default_value = (0.46, 0.46, 0.46, 1)
        Lk.new(rm.outputs[2], bsdf.inputs["Roughness"])


add_pits(PLATE); add_pits(MAIN)
PLATE_IN = metal("plate_in", (0.70, 0.76, 0.86) if NIGHT else (1.0, 0.64, 0.20), rough=(0.22, 0.42), grime=True)   # the inner face: tarnished, worn
PLATE_IN.node_tree.nodes["Bump"].inputs["Strength"].default_value = 0.03
add_pits(PLATE_IN, worn=(0.30, 0.33, 0.40) if NIGHT else (0.34, 0.33, 0.30))

_hr = random.Random(4)
HCELL = 3.0
HCELLS = {(ci, cj): ((ci + _hr.uniform(0.1, 0.9)) * HCELL, (cj + _hr.uniform(0.1, 0.9)) * HCELL,
                     math.cos(a_) * sl_, math.sin(a_) * sl_)
          for ci in range(-40, 40) for cj in range(-40, 40)
          for a_, sl_ in [(_hr.uniform(0, TAU), _hr.uniform(0.012, 0.038))]}


def hammer(x, z):
    """Planishing, ported from the shoulder plate: small tilted flats with soft creases between."""
    ci, cj = int(math.floor(x / HCELL)), int(math.floor(z / HCELL))
    best = []
    for di in (-1, 0, 1):
        for dj in (-1, 0, 1):
            c = HCELLS.get((ci + di, cj + dj))
            if c:
                best.append((math.hypot(x - c[0], z - c[1]), c))
    best.sort(key=lambda t: t[0])
    (d1, c1), (d2, c2) = best[0], best[1]
    h1 = c1[2] * (x - c1[0]) + c1[3] * (z - c1[1]); h2 = c2[2] * (x - c2[0]) + c2[3] * (z - c2[1])
    t = max(0.0, min(1.0, (d2 - d1) / 1.7)); w = t * t * (3 - 2 * t)
    return (h1 + h2) / 2 * (1 - w) + h1 * w


def hammered(name, r0, r1, mat, yfun, amp=1.0):
    """A hammered annular plate (dense mesh so the facets are real geometry)."""
    nr_, na = int((r1 - r0) / 0.45) + 1, int(TAU * r1 / 0.55)
    verts, faces = [], []
    for i in range(na):
        a = TAU * i / na
        for k in range(nr_ + 1):
            t = k / nr_; r = r0 + (r1 - r0) * t
            x, z = math.cos(a) * r, math.sin(a) * r
            verts.append((x, yfun(t) + hammer(x, z) * amp, z))
    for i in range(na):
        j = (i + 1) % na
        for k in range(nr_):
            faces.append((i * (nr_ + 1) + k, j * (nr_ + 1) + k, j * (nr_ + 1) + k + 1, i * (nr_ + 1) + k + 1))
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update(); me.materials.append(mat)
    for pl in me.polygons:
        pl.use_smooth = True
    COL.objects.link(bpy.data.objects.new(name, me))


INK_R = bpy.data.materials.new("ink_rubbed")            # the engraving's filling, rubbed thin in patches
_n = INK_R.node_tree
for _x in list(_n.nodes):
    _n.nodes.remove(_x)
_o2 = _n.nodes.new("ShaderNodeOutputMaterial"); _m2 = _n.nodes.new("ShaderNodeMixShader")
_t2 = _n.nodes.new("ShaderNodeBsdfTransparent"); _d2 = _n.nodes.new("ShaderNodeBsdfDiffuse"); _d2.inputs["Color"].default_value = (0.0015, 0.0015, 0.002, 1)
_c2 = _n.nodes.new("ShaderNodeTexCoord"); _z2 = _n.nodes.new("ShaderNodeTexNoise"); _z2.inputs["Scale"].default_value = 0.11; _z2.inputs["Detail"].default_value = 4
_r2 = _n.nodes.new("ShaderNodeValToRGB"); _r2.color_ramp.elements[0].position = 0.34; _r2.color_ramp.elements[0].color = (0.22, 0.22, 0.22, 1)
_r2.color_ramp.elements[1].position = 0.54; _r2.color_ramp.elements[1].color = (1, 1, 1, 1)
_n.links.new(_c2.outputs["Object"], _z2.inputs["Vector"]); _n.links.new(_z2.outputs["Fac"], _r2.inputs["Fac"])
_n.links.new(_r2.outputs["Color"], _m2.inputs["Fac"]); _n.links.new(_t2.outputs[0], _m2.inputs[1]); _n.links.new(_d2.outputs[0], _m2.inputs[2])
_n.links.new(_m2.outputs[0], _o2.inputs["Surface"])


def inlay(pts, w0, w1, y=-0.26):
    """An engraved, black-filled stroke along (x, z) points, tapering from w0 to w1."""
    n = len(pts); left, right = [], []
    for i, (x, z) in enumerate(pts):
        ax, az = pts[max(i - 1, 0)]; bx, bz = pts[min(i + 1, n - 1)]
        L = math.hypot(bx - ax, bz - az) or 1.0
        nx, nz = -(bz - az) / L, (bx - ax) / L
        w = (w0 + (w1 - w0) * i / (n - 1)) / 2 * 0.78
        left.append((x + nx * w, z + nz * w)); right.append((x - nx * w, z - nz * w))
    return curve2d("inlay", [left + right[::-1]], INK_R, 0.1, 0.0, (0.0, 0.0, y))


def leaf(x, z, ang, length, width, y=-0.26):            # a teardrop leaf, pointing along ang (maths angle in x-z)
    pts = []
    length *= 0.72; width *= 0.72
    for i in range(21):
        t = i / 20
        w = width * math.sin(math.pi * t) ** 0.7 * (1 - 0.35 * t)
        pts.append((t * length, w / 2))
    pts += [(px, -py) for px, py in reversed(pts[1:-1])]
    ca, sa = math.cos(ang), math.sin(ang)
    return curve2d("leaf", [[(x + px * ca - py * sa, z + px * sa + py * ca) for px, py in pts]], INK_R, 0.1, 0.0, (0.0, 0.0, y))


lathe("backing", [(0.0, 1.2), (R + 4, 1.2)], DARK)
# centre: polished metal engraved with black-filled scrollwork that carries twelve hour diamonds
HALO = bpy.data.materials.new("halo")                    # a soft blue bloom round a lit crystal
_nt = HALO.node_tree
for _n in list(_nt.nodes):
    _nt.nodes.remove(_n)
_o = _nt.nodes.new("ShaderNodeOutputMaterial"); _mx = _nt.nodes.new("ShaderNodeMixShader")
_tr = _nt.nodes.new("ShaderNodeBsdfTransparent"); _em = _nt.nodes.new("ShaderNodeEmission")
_em.inputs["Color"].default_value = (0.10, 0.38, 1.0, 1); _em.inputs["Strength"].default_value = 1.6
_tc = _nt.nodes.new("ShaderNodeTexCoord"); _gr = _nt.nodes.new("ShaderNodeTexGradient"); _gr.gradient_type = "SPHERICAL"
_pw = _nt.nodes.new("ShaderNodeMath"); _pw.operation = "POWER"; _pw.inputs[1].default_value = 1.8
_ml = _nt.nodes.new("ShaderNodeMath"); _ml.operation = "MULTIPLY"; _ml.inputs[1].default_value = 0.55
_nt.links.new(_tc.outputs["Object"], _gr.inputs["Vector"]); _nt.links.new(_gr.outputs["Fac"], _pw.inputs[0]); _nt.links.new(_pw.outputs[0], _ml.inputs[0])
_nt.links.new(_ml.outputs[0], _mx.inputs["Fac"]); _nt.links.new(_tr.outputs[0], _mx.inputs[1]); _nt.links.new(_em.outputs[0], _mx.inputs[2])
_nt.links.new(_mx.outputs[0], _o.inputs["Surface"])


def gem_mat(name, lit):
    """Cut crystal: deep blue, mirror-glossy facets; lit ones glow from inside, brighter on the facets facing the light."""
    m = bpy.data.materials.new(name); nt = m.node_tree
    b = nt.nodes.get("Principled BSDF") or nt.nodes.new("ShaderNodeBsdfPrincipled")
    b.inputs["Base Color"].default_value = (0.012, 0.03, 0.12, 1); b.inputs["Roughness"].default_value = 0.04
    b.inputs["Coat Weight"].default_value = 1.0; b.inputs["Coat Roughness"].default_value = 0.02
    if lit:
        geo = nt.nodes.new("ShaderNodeNewGeometry"); dot = nt.nodes.new("ShaderNodeVectorMath"); dot.operation = "DOT_PRODUCT"
        dot.inputs[1].default_value = (-0.55, -0.45, 0.70)
        mr = nt.nodes.new("ShaderNodeMapRange"); mr.inputs["From Min"].default_value = -0.2; mr.inputs["From Max"].default_value = 0.95
        mr.inputs["To Min"].default_value = 0.5; mr.inputs["To Max"].default_value = 3.4
        nt.links.new(geo.outputs["True Normal"], dot.inputs[0]); nt.links.new(dot.outputs["Value"], mr.inputs["Value"])
        ramp = nt.nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].position = 0.0; ramp.color_ramp.elements[0].color = (0.03, 0.16, 0.85, 1)
        ramp.color_ramp.elements[1].position = 1.0; ramp.color_ramp.elements[1].color = (0.55, 0.82, 1.0, 1)
        nt.links.new(dot.outputs["Value"], ramp.inputs["Fac"])
        nt.links.new(ramp.outputs["Color"], b.inputs["Emission Color"]); nt.links.new(mr.outputs["Result"], b.inputs["Emission Strength"])
    return m


def gem(L, w, h, x, z, y, th, mat):
    """A faceted lozenge gem: 8-point girdle, a raised table, twelve flat facets."""
    c = [(0.0, -L / 2), (w / 2, 0.0), (0.0, L / 2), (-w / 2, 0.0)]
    girdle = []
    for i in range(4):
        a, b2 = c[i], c[(i + 1) % 4]
        girdle += [a, ((a[0] + b2[0]) / 2 * 1.10, (a[1] + b2[1]) / 2 * 1.10)]
    table = [(px * 0.42, py * 0.42) for px, py in c]
    def W(pt, yy):
        dx, dz = sector(th, pt[1], pt[0]); return Vector((x + dx, yy, z + dz))
    verts = [W(pt, y) for pt in girdle] + [W(pt, y - h) for pt in table]
    faces = [(8, 9, 10, 11)]
    for i in range(4):
        ci, mi, cn, ti, tn = 2 * i, 2 * i + 1, (2 * i + 2) % 8, 8 + i, 8 + (i + 1) % 4
        faces += [(ci, mi, ti), (mi, tn, ti), (mi, cn, tn)]
    fixed = []
    for f in faces:                                       # wind every facet to face the camera
        n = (verts[f[1]] - verts[f[0]]).cross(verts[f[2]] - verts[f[0]])
        fixed.append(f if n.y < 0 else tuple(reversed(f)))
    me = bpy.data.meshes.new("gem"); me.from_pydata(verts, [], fixed); me.update(); me.materials.append(mat)
    ob = bpy.data.objects.new("gem", me); COL.objects.link(ob)
    return ob


def halo(x, z, r, y):
    bpy.ops.mesh.primitive_circle_add(vertices=40, radius=1.0, fill_type="NGON", location=(x, y, z), rotation=(math.pi / 2, 0, 0))
    ob = bpy.context.active_object; ob.scale = (r, r, r); ob.data.materials.append(HALO)
    ob.visible_shadow = False
    return ob


hammered("ground", 0.01, 77.0, PLATE_IN, lambda t: 0.0, 0.22)
CRY_ON = glow("crystal_on", (0.08, 0.30, 1.0), 1.25)
CRY_CORE = glow("crystal_core", (0.80, 0.93, 1.0), 2.6)
CRY_OFF = enamel("crystal_off", (0.010, 0.018, 0.05), 0.12, 1.0)
GEM_ON, GEM_OFF = gem_mat("gem_on", True), gem_mat("gem_off", False)
H12 = HH % 12 or 12                                     # diamonds lit: 1 .. the current hour (all twelve at 12)
K = 0.72
for i in range(12):
    th = i / 12 * TAU
    S = lambda pts: [sector(th, r * K, t * K) for r, t in pts]
    if i % 2 == 0:                                      # the big sprays
        inlay(S([(22.0, 0.0), (31.0, 0.0), (38.0, 0.0), (46.0, 0.0)]), 3.0, 1.9)
        for sg in (-1, 1):
            inlay(S(scroll((53.0, sg * 13.0), (46.0, 0.0), 1.45, 48)), 3.0, 0.7)
            inlay(S(scroll((35.0, sg * 10.0), (28.0, 0.0), 1.25, 36)), 2.4, 0.6)
            inlay(S([(46.0, 0.0), (54.0, sg * 1.5), (61.0, sg * 5.0), (66.0, sg * 11.0), (68.5, sg * 19.0)]), 2.0, 0.6)
            x, z = sector(th, 62.0 * K, sg * 20.0 * K); leaf(x, z, math.atan2(*reversed(sector(th, 1.0, sg * 0.6))), 8.0, 4.2)
            x, z = sector(th, 40.0 * K, sg * 18.5 * K); leaf(x, z, math.atan2(*reversed(sector(th, 0.4, sg * 1.0))), 7.0, 3.6)
        inlay(S([(46.0, 0.0), (58.0, 0.0), (68.0, 0.0)]), 1.9, 1.2)
    else:                                               # the small sprays between them
        inlay(S([(50.0, 0.0), (58.0, 0.0), (68.0, 0.0)]), 2.2, 1.2)
        for sg in (-1, 1):
            inlay(S(scroll((62.0, sg * 6.5), (56.0, 0.0), 1.3, 36)), 2.2, 0.5)
            x, z = sector(th, 50.0 * K, 0.0); leaf(x, z, math.atan2(*reversed(sector(th, -1.0, sg * 0.9))), 8.0, 3.6)
    # the hour diamond: a crystal in a gold collar at the spray's tip
    lit = (i if i else 12) <= LIT_H
    x, z = on_dial(i / 12, 62.5)
    dia = lambda L, w: [[(0.0, -L / 2), (w / 2, 0.0), (0.0, L / 2), (-w / 2, 0.0)]]
    curve2d("collar", dia(22.0, 11.0), MAIN, 1.2, 0.5, (x, z, -0.9), th)
    gem(18.0, 8.0, 3.2, x, z, -1.4, th, GEM_ON if lit else GEM_OFF)
    if lit:
        halo(x, z, 15.0, -4.9)
bead_ring(15.5, 2.0, 1.1, MAIN)
lathe("line", [(74.6, -0.24), (75.4, -0.24)], INK_R)
bead_ring(79.0, 3.0, 1.7, MAIN)
# pip ring: 60 engraved pips, lit up to the minute
hammered("pipring", 81.0, 101.5, PLATE, lambda t: -0.2 - 0.6 * math.sin(math.pi * t))
# the minute pips are rough-cut stones set in the ring: dark slate, glowing from inside up to the minute
def stone_mat(name, lit):
    m = bpy.data.materials.new(name); nt = m.node_tree
    b = nt.nodes.get("Principled BSDF") or nt.nodes.new("ShaderNodeBsdfPrincipled")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    nz = nt.nodes.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 1.7; nz.inputs["Detail"].default_value = 5; nz.inputs["Roughness"].default_value = 0.65
    nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
    bump = nt.nodes.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.5; bump.inputs["Distance"].default_value = 0.25
    nt.links.new(nz.outputs["Fac"], bump.inputs["Height"]); nt.links.new(bump.outputs["Normal"], b.inputs["Normal"])
    b.inputs["Roughness"].default_value = 0.55 if lit else 0.7
    ramp = nt.nodes.new("ShaderNodeValToRGB"); nt.links.new(nz.outputs["Fac"], ramp.inputs["Fac"])
    if lit:
        b.inputs["Base Color"].default_value = (0.25, 0.32, 0.45, 1)
        ramp.color_ramp.elements[0].position = 0.40; ramp.color_ramp.elements[0].color = (0.10, 0.30, 0.95, 1)     # veins of deeper light
        ramp.color_ramp.elements[1].position = 0.62; ramp.color_ramp.elements[1].color = (0.92, 0.96, 1.0, 1)
        st = nt.nodes.new("ShaderNodeMapRange"); st.inputs["From Min"].default_value = 0.3; st.inputs["From Max"].default_value = 0.7
        st.inputs["To Min"].default_value = 0.35; st.inputs["To Max"].default_value = 1.5
        nt.links.new(nz.outputs["Fac"], st.inputs["Value"])
        nt.links.new(ramp.outputs["Color"], b.inputs["Emission Color"]); nt.links.new(st.outputs["Result"], b.inputs["Emission Strength"])
    else:
        ramp.color_ramp.elements[0].position = 0.3; ramp.color_ramp.elements[0].color = (0.010, 0.012, 0.018, 1)
        ramp.color_ramp.elements[1].position = 0.7; ramp.color_ramp.elements[1].color = (0.045, 0.052, 0.075, 1)
        nt.links.new(ramp.outputs["Color"], b.inputs["Base Color"])
    return m


STONE_ON, STONE_OFF = stone_mat("stone_on", True), stone_mat("stone_off", False)
HALO_W = HALO.copy()
for _n in HALO_W.node_tree.nodes:
    if _n.type == "EMISSION":
        _n.inputs["Color"].default_value = (0.55, 0.75, 1.0, 1); _n.inputs["Strength"].default_value = 0.9


def stone(w, L, h, x, z, y, angle, mat, seed):
    """A rough-cut elongated stone: a lumpy, slightly lopsided pebble, flat underneath."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=10, radius=1.0, location=(x, y, z))
    ob = bpy.context.active_object
    for v in ob.data.vertices:
        k = 1 + 0.26 * mn.noise(v.co * 1.9 + Vector((seed * 3.1, seed * 1.7, 0.0))) + 0.10 * mn.noise(v.co * 4.5 + Vector((0.0, seed, seed)))
        v.co = Vector((v.co.x * k, max(v.co.y, -0.25) if v.co.y > 0 else v.co.y * k, v.co.z * k * (1 + 0.10 * mn.noise(Vector((seed, 0.0, v.co.x))))))
    ob.scale = (w / 2, h, L / 2); ob.rotation_euler = (0, angle, 0); ob.data.materials.append(mat)
    for pl in ob.data.polygons:
        pl.use_smooth = True
    return ob


for i in range(60):
    major = i % 5 == 0
    x, z = on_dial(i / 60, 91.2)
    lit = i <= LIT_MM
    stone(3.6 if major else 2.5, 14.0 if major else 8.6, 1.5 if major else 1.1, x, z, -0.75, i / 60 * TAU, STONE_ON if lit else STONE_OFF, i + 1)
    if lit:
        hl = halo(x, z, 6.5 if major else 4.5, -2.6); hl.data.materials.clear(); hl.data.materials.append(HALO_W)
# bezel: a heavy rolled ring, its crown cut with notches like a coin edge
NOTCHES, SEGB = 60, 1440
bz_v, bz_f = [], []
prof = [(101.5, 0.0, 0.0)] + [(r, y, math.sin(math.pi * i / 16)) for i, (r, y) in enumerate(bead_profile(108.0, 11.0, 5.5, 0.0, 16))] + [(114.5, 1.2, 0.0)]
for i in range(SEGB):
    a = TAU * i / SEGB
    u = (a * NOTCHES / TAU + 0.5) % 1.0                    # 0..1 across one notch pitch (offset so pips fall between notches)
    cut = max(0.0, 1 - abs(u - 0.5) / 0.20)                # a V groove taking 40% of the pitch
    ni = int(a * NOTCHES / TAU + 0.5)
    cut *= 0.55 + 0.75 * mn.noise(Vector((ni * 1.7, 3.0, 0.0))) ** 2 + 0.25      # every notch cut to a different depth
    hv = 1 + 0.16 * mn.noise(Vector((math.cos(a) * 2.2, math.sin(a) * 2.2, 5.0)))  # the roll swells and thins, like the plate's bead
    for da, dw, dd in ((0.62, 0.05, 0.55), (2.30, 0.035, 0.4), (3.55, 0.06, 0.6), (4.80, 0.03, 0.35), (5.70, 0.045, 0.5)):   # dings: flattened spots
        t_ = abs(((a - da + math.pi) % TAU) - math.pi) / dw
        if t_ < 1:
            hv *= 1 - dd * (1 - t_ * t_)
    for r, y, crown in prof:
        yy = y * hv * (1 - 0.42 * cut * crown ** 1.5) if y < 0 else y
        bz_v.append((math.cos(a) * r, yy, math.sin(a) * r))
P_ = len(prof)
for i in range(SEGB):
    j = (i + 1) % SEGB
    for k in range(P_ - 1):
        bz_f.append((i * P_ + k, j * P_ + k, j * P_ + k + 1, i * P_ + k + 1))
bz_me = bpy.data.meshes.new("bezel"); bz_me.from_pydata(bz_v, [], bz_f); bz_me.update(); bz_me.materials.append(MAIN)
for pl in bz_me.polygons:
    pl.use_smooth = True
COL.objects.link(bpy.data.objects.new("bezel", bz_me))


# ---- hands: blued steel, forged and pierced
def hand_outline(length, tail, w):
    pts = [(-w * 0.5, -tail), (-w * 0.5, length * 0.50)]
    for i in range(1, 9):
        t = i / 8
        bx = (1 - t) ** 2 * (-w * 0.5) + 2 * (1 - t) * t * (-w * 2.3) + t * t * (-w * 0.3)
        by = (1 - t) ** 2 * (length * 0.50) + 2 * (1 - t) * t * (length * 0.64) + t * t * (length * 0.84)
        pts.append((bx, by))
    pts.append((0.0, length))
    pts += [(-x, y) for x, y in reversed(pts[:-1])]
    eye = [(math.sin(i / 16 * TAU) * w * 0.62, length * 0.67 + math.cos(i / 16 * TAU) * length * 0.10) for i in range(16)]
    return [pts, eye]


HANDS = metal("hands", (0.10, 0.16, 0.34), rough=(0.14, 0.26), grime=False)
_before_hands = set(bpy.data.objects)
curve2d("hour", hand_outline(77.0, 12.0, 5.0), HANDS, 1.8, 0.5, (0.0, 0.0, -6.4), ((HH % 12) + MM / 60) / 12 * TAU)
curve2d("minute", hand_outline(97.0, 16.0, 3.4), HANDS, 1.6, 0.45, (0.0, 0.0, -8.4), (MM + SS / 60) / 60 * TAU)
curve2d("second", [[(-0.5, -22.0), (0.5, -22.0), (0.28, 99.0), (-0.28, 99.0)], circle(2.8, 20, 0.0, -15.0)], HANDS, 0.8, 0.2, (0.0, 0.0, -9.8), SS / 60 * TAU)
sun_pts = []
for i in range(16):                                     # sixteen rays, alternately long and short, each slightly waved
    a0 = TAU * i / 16; tip = 13.5 if i % 2 == 0 else 9.5
    sun_pts += [(math.cos(a0 - 0.13) * 5.5, math.sin(a0 - 0.13) * 5.5),
                (math.cos(a0 - 0.02) * tip * 0.6, math.sin(a0 - 0.02) * tip * 0.6),
                (math.cos(a0 + 0.05) * tip, math.sin(a0 + 0.05) * tip),
                (math.cos(a0 + 0.10) * tip * 0.6, math.sin(a0 + 0.10) * tip * 0.6)]
curve2d("hub", [sun_pts], MAIN, 1.6, 0.45, (0.0, 0.0, -10.8))
sphere(3.8, MAIN, 0, 0, -11.6, 0.7)
if LAYER:
    _top = [o for o in bpy.data.objects if o not in _before_hands]          # the three hands, the hub and its cap
    _keep = {"hour": ["hour"], "minute": ["minute"], "second": ["second"], "hub": None}.get(LAYER, [])
    for o in _top:
        solo = (LAYER == "hub" and o.name not in ("hour", "minute", "second")) or (_keep and o.name in _keep)
        if not solo:
            o.hide_render = True
    if LAYER not in ("base", "lit"):
        for o in bpy.data.objects:
            if o.type in ("MESH", "CURVE") and not o.hide_render and o not in _top:
                o.visible_camera = False                                    # the face still lights and reflects, but is not drawn

# ------------------------------------------------------------------ light + camera (the shoulder's rig)
world = bpy.data.worlds.new("w"); sc.world = world
bg = world.node_tree.nodes.get("Background") or world.node_tree.nodes.new("ShaderNodeBackground")
bg.inputs["Color"].default_value = (0.006, 0.009, 0.016, 1)
wo = world.node_tree.nodes.get("World Output") or world.node_tree.nodes.new("ShaderNodeOutputWorld")
world.node_tree.links.new(bg.outputs["Background"], wo.inputs["Surface"])
E = float(os.environ.get("ARMOUR_EXPOSURE", "1.0"))


def area(name, loc, size, energy, color):
    ld = bpy.data.lights.new(name, "AREA"); ld.shape = "RECTANGLE"; ld.size, ld.size_y = size
    ld.energy = energy; ld.color = color
    lo = bpy.data.objects.new(name, ld); lo.location = loc
    lo.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(lo)


sun_d = bpy.data.lights.new("sun", "SUN"); sun_d.energy = 5.0 * E; sun_d.angle = math.radians(4); sun_d.color = (0.80, 0.90, 1.0)
sun = bpy.data.objects.new("sun", sun_d)
CRYSTAL_LIT = os.environ.get("TP_LIGHT") == "crystal"   # live dash: lit from where the Time tab's bar crystal is (upper right, lowish)
sun.rotation_euler = Vector(((-0.80, 0.50, -0.40) if CRYSTAL_LIT else (0.62, 0.57, -0.54))).to_track_quat("-Z", "Y").to_euler()
sc.collection.objects.link(sun)
area("sky", ((330, -640, 150) if CRYSTAL_LIT else (-270, -640, 215)), (360, 260), 1.2e6 * E, (0.80, 0.90, 1.0))                       # the big soft source the metal mirrors
area("low", ((-200, -640, -120) if CRYSTAL_LIT else (200, -640, -120)), (300, 200), 0.30e6 * E, (0.45, 0.60, 0.78))
area("fill", (120, -260, -160), (260, 160), 0.2e5 * E, (0.30, 0.50, 0.62))

span = 2 * (R + 12)
cam_d = bpy.data.cameras.new("cam"); cam_d.type = "ORTHO"; cam_d.ortho_scale = span; cam_d.clip_end = 3000
cam = bpy.data.objects.new("cam", cam_d); cam.location = (0, -900, 0); cam.rotation_euler = (math.radians(90), 0, 0)
sc.collection.objects.link(cam); sc.camera = cam
sc.render.resolution_x = sc.render.resolution_y = int(span * PPU)
sc.render.filepath = os.path.join(OUT, ("tp-" + ("night" if NIGHT else "day") + "-" + LAYER + ".png") if LAYER else ("timepiece-night.png" if NIGHT else "timepiece-day.png"))
bpy.ops.render.render(write_still=True)
print("WROTE", sc.render.filepath)
