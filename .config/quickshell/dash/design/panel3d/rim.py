"""The panel's forged rim, in the bar's steel (Blender, headless).

Run: ARMOUR_GPU=1 blender -b --factory-startup -P rim.py -- <out_dir> [px_per_unit]      (RIM_PART=base|boss|rune|seat-boss)

The rim round the dropdown panel's stone slab, in the bar's steel (plate3.py's steel(), midplate.py's hammering and
bead) and decorated the way the bar's plates are, so panel and bar read as one set of armour. It replaces the rim
MetalRim.qml drew on a canvas; from that it keeps the layout (a big guard top left, the break bottom right, the vine
snapped off at the break) and drops what was too fine to read at this size (cable twists, rows of small rivets,
etched bands, the fluted roundel and the dial, which all read as gear teeth).
  * the rail: a round outer bead, a groove, a flat hammered band, a finer inner bead
  * every corner different. Top left, a cushioned corner plate with a rolled outer edge and a beaded concave inner
    edge, chased symmetrically about its diagonal (a scroll off each rail, facing each other, buds between), a ferrule
    across the rail at each end. Top right, a loop over the rail's corner, as at the corners of the bar's pip
    frame, with a leaf off it along each rail. Bottom left, a sprout: a bud, a shoot waving along the bottom rail
    and a shorter one up the side that ends in a big open flower set on the rail. Bottom right, the break: the corner was blasted
    away and the rails' ends with it. They are warped the way thin sheet is (reference: a cuirass holed by a
    cannonball): each end wanders, twists, is crushed flat and thins to a ragged tip, and each tears lengthwise
    into two tongues that go separate ways. The vine is torn off with them
  * on the rails: a cushioned diamond like the bar's pips, a leaf running out each side, in the middle of the top
    rail and on the left rail; on the right rail a small tablet with a rune cut in it
RIM_PART=base renders the rim at the tallest panel (W x H). The dash shows its top half at the panel's top and its
bottom half at the bottom, pulled together (RimSteel.qml), so the base holds only what sits within 62 px of the top
or bottom. The side rails' pieces sit at a fraction of the panel's height, so they are rendered alone (RIM_PART=boss,
RIM_PART=rune) and laid over the rails by RimSteel.
Units: 1 = 1 px of MetalRim's canvas (the slab plus 12 px all round). Image y down = scene -Z; camera along +Y.
"""
import bpy, math, random, sys, os
from mathutils import Vector, noise as mn

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else "/tmp/rim"
PPU = float(argv[1]) if len(argv) > 1 else 2
os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
if os.environ.get("ARMOUR_GPU") == "1":            # user-approved dGPU use for Blender renders
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "OPTIX"; prefs.get_devices()
    for d in prefs.devices:
        d.use = d.type == "OPTIX"
    sc.cycles.device = "GPU"; sc.cycles.samples = 192; sc.cycles.use_denoising = True
else:
    sc.cycles.device = "CPU"; sc.cycles.samples = 128; sc.cycles.use_denoising = True
sc.render.film_transparent = True
sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "Standard"

os.environ["PLATE_GROUND_DARK"] = "1"       # the steel's "ground" attribute darkens here (the corner plate's etched band)
src = open(os.path.join(HERE, "..", "bar3d", "plate3.py")).read()
exec(src[src.index("def steel():"):src.index("STEEL = steel()")])      # the plates' steel, so they cannot drift apart
STEEL = steel()
PASS = os.environ.get("RIM_PASS", "flat")      # flat: the steel under an even, directionless light (the dash's shader adds the crystal's);
                                                # data: no picture, the surface's direction and occlusion for that shader; lit: the bar's upper-left light
if PASS == "data":
    STEEL = bpy.data.materials.new("data"); _nt = STEEL.node_tree; _N = _nt.nodes
    for _n in list(_N):
        _N.remove(_n)
    _out = _N.new("ShaderNodeOutputMaterial"); _em = _N.new("ShaderNodeEmission"); _nt.links.new(_em.outputs[0], _out.inputs["Surface"])
    _geo = _N.new("ShaderNodeNewGeometry"); _sep = _N.new("ShaderNodeSeparateXYZ"); _comb = _N.new("ShaderNodeCombineColor"); _nt.links.new(_geo.outputs["Normal"], _sep.inputs[0])
    def _half(sock, sign):
        a = _N.new("ShaderNodeMath"); a.operation = "MULTIPLY_ADD"; _nt.links.new(sock, a.inputs[0]); a.inputs[1].default_value = 0.5 * sign; a.inputs[2].default_value = 0.5; return a.outputs[0]
    _ao = _N.new("ShaderNodeAmbientOcclusion"); _ao.inputs["Distance"].default_value = 5.0; _ao.samples = 16
    # the image's x is the scene's x, its y (down) is the scene's -z; the map stores (nx, ny) as the stone's does
    _nt.links.new(_half(_sep.outputs["X"], 1), _comb.inputs[0]); _nt.links.new(_half(_sep.outputs["Z"], -1), _comb.inputs[1]); _nt.links.new(_ao.outputs["AO"], _comb.inputs[2])
    _nt.links.new(_comb.outputs[0], _em.inputs["Color"])
    sc.view_settings.view_transform = "Raw"; sc.cycles.samples = 48; sc.cycles.use_denoising = False
rnd = random.Random(23)


def smooth(v):
    v = max(0.0, min(1.0, v)); return v * v * (3 - 2 * v)


mid_src = open(os.path.join(HERE, "..", "bar3d", "midplate.py")).read()
exec(mid_src[mid_src.index("CELL = 3.0"):mid_src.index("def field_sd(")])      # hammer(), bead()

PART = os.environ.get("RIM_PART", "base")
KIND = os.environ.get("RIM_KIND", "panel")        # panel: the dropdown's rim. search: the search slab's, smaller and whole; window: a frame for a window; lock: the lock screen's, ornate, round the whole screen; field: a plain rail, for the lock screen's password box
W, H = float(os.environ.get("RIM_W", "664")), (float(os.environ.get("RIM_H", "994")) if PART == "base" else 200.0)
ZC = 100.0                     # where a loose part sits (its own image is cut round it)
OUTER, RW, RO = 11.0, 11.0, 9.0          # the rail: its outer edge in from the image's edge, its width, its corner radius
MID = OUTER + RW / 2                     # the rail's middle line (MetalRim's inset)
GX = 10.0                                # the corner guard's corner
ENAMEL = bpy.data.materials.new("enamel")
_b = ENAMEL.node_tree.nodes.get("Principled BSDF") if ENAMEL.use_nodes or setattr(ENAMEL, "use_nodes", True) is None else None
_b = ENAMEL.node_tree.nodes.get("Principled BSDF")
_b.inputs["Base Color"].default_value = (0.012, 0.022, 0.075, 1); _b.inputs["Roughness"].default_value = 0.22; _b.inputs["Metallic"].default_value = 0.0


def _arc(p0, p1, p2, w0, w1, n=30):
    return [((1 - i / n) ** 2 * p0[0] + 2 * (i / n) * (1 - i / n) * p1[0] + (i / n) ** 2 * p2[0],
             (1 - i / n) ** 2 * p0[1] + 2 * (i / n) * (1 - i / n) * p1[1] + (i / n) ** 2 * p2[1], w0 + (w1 - w0) * i / n) for i in range(n + 1)]


def _leaf(p0, p1, p2, fat, n=18):
    return [(x, z, 0.10 + fat * math.sin(math.pi * (i / n)) ** 0.8) for i, (x, z, _) in enumerate(_arc(p0, p1, p2, 0, 0, n))]


def _wind(start, eye, turns=2.25, w0=1.0, sgn=-1):                     # a scroll wound up round its eye
    r0 = math.hypot(start[0] - eye[0], start[1] - eye[1]); t0 = math.atan2(start[1] - eye[1], start[0] - eye[0])
    return [(start[0], start[1], w0)] + [(eye[0] + r0 * math.exp(-0.29 * t) * math.cos(t0 + sgn * t), eye[1] + r0 * math.exp(-0.29 * t) * math.sin(t0 + sgn * t), w0 - 0.45 * t / (turns * math.pi))
                                         for t in (turns * math.pi * i / 140 for i in range(1, 141))]


def _segs(curves):
    return [(c[i], c[i + 1]) for c in curves for i in range(len(c) - 1)]


def chase(u, v, segs):                                                 # the height of raised chased lines at (u, v)
    best, bw = 99.0, 0.0
    for (x0, z0, w0), (x1, z1, w1) in segs:
        dx, dz = x1 - x0, z1 - z0
        t = max(0.0, min(1.0, ((u - x0) * dx + (v - z0) * dz) / (dx * dx + dz * dz + 1e-9)))
        d = math.hypot(u - x0 - t * dx, v - z0 - t * dz)
        if d < best:
            best, bw = d, w0 + (w1 - w0) * t
    return 0.9 * min(1.0, 0.5 + 0.6 * bw) * math.exp(-(best / (0.42 + 0.46 * bw)) ** 2) if best < 4.0 else 0.0


def cubic(p0, p1, p2, p3, n=24):
    return [tuple((1 - t) ** 3 * a + 3 * t * (1 - t) ** 2 * b + 3 * t * t * (1 - t) * c + t ** 3 * d for a, b, c, d in zip(p0, p1, p2, p3)) for t in (i / n for i in range(n + 1))]


class Strands:
    """Round forged strands lying on the work: polylines with a width, tapering along their length."""
    def __init__(self):
        self.cells = {}

    def add(self, pts, w0, w1, lift=1.15):
        n = len(pts) - 1
        for k in range(n):
            a, b = pts[k], pts[k + 1]; wa, wb = (w0 + (w1 - w0) * k / n) / 2, (w0 + (w1 - w0) * (k + 1) / n) / 2
            for cx in range(int((min(a[0], b[0]) - 3) // 8), int((max(a[0], b[0]) + 3) // 8) + 1):
                for cz in range(int((min(a[1], b[1]) - 3) // 8), int((max(a[1], b[1]) + 3) // 8) + 1):
                    self.cells.setdefault((cx, cz), []).append((a, b, wa, wb, lift, 0.85, 0.0))

    def blade(self, pts, widths, lift, dome, rib):
        """A petal or a leaf: a broad embossed shape along pts, with its own width at every point, a low dome across
        it (dome = height per unit of half width) and a creased midrib (rib = its depth)."""
        for k in range(len(pts) - 1):
            a, b = pts[k], pts[k + 1]; m = max(widths[k], widths[k + 1]) / 2 + 1
            for cx in range(int((min(a[0], b[0]) - m) // 8), int((max(a[0], b[0]) + m) // 8) + 1):
                for cz in range(int((min(a[1], b[1]) - m) // 8), int((max(a[1], b[1]) + m) // 8) + 1):
                    self.cells.setdefault((cx, cz), []).append((a, b, widths[k] / 2, widths[k + 1] / 2, lift, dome, rib))

    def height(self, x, z):
        best = 0.0
        for a, b, wa, wb, lift, dome, rib in self.cells.get((int(x // 8), int(z // 8)), ()):
            dx, dz = b[0] - a[0], b[1] - a[1]
            t = max(0.0, min(1.0, ((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz + 1e-9)))
            hw = wa + (wb - wa) * t; d = math.hypot(x - a[0] - t * dx, z - a[1] - t * dz)
            if d < hw:
                best = max(best, lift + dome * hw * math.sqrt(1 - (d / hw) ** 2) - rib * math.exp(-(d / 0.5) ** 2))
        return best


STR = Strands()
RIVETS = []                    # (x, zd, radius, height of the metal under it)


def spiral(lead, cx, cy, r0, r1, a0, sweep, sgn, n=18):
    return list(lead) + [(cx + math.cos(a0 + sgn * sweep * k / n) * r0 * (r1 / r0) ** (k / n), cy + math.sin(a0 + sgn * sweep * k / n) * r0 * (r1 / r0) ** (k / n)) for k in range(n + 1)]


def dense(pts, per=4):         # more points along a polyline, so a taper is smooth
    out = []
    for a, b in zip(pts, pts[1:]):
        out += [(a[0] + (b[0] - a[0]) * k / per, a[1] + (b[1] - a[1]) * k / per) for k in range(per)]
    return out + [pts[-1]]


def lozenge(dx, dz, a, b):     # a cushioned diamond boss, a wide and b tall (half sizes): its height, or 0 outside
    q = abs(dx) / a + abs(dz) / b
    return 1.5 + 1.3 * (1 - q) ** 0.55 if q < 1 else 0.0


BOSSES = []                    # (x, zd, half width, half height)
ROUNDS = []                    # domes: (x, zd, radius, height of what it stands on, its own height)
TABLETS = []                   # (x, zd, half width, half height, rune strokes)
SHAPES = []                    # free shapes: (height at (x, zd) or 0, material: 0 steel, 1 black enamel, 3 steel with a painted ground)
ETCHES = []                    # those steels, one to a painted plate
OVERLAYS = []                  # (x0, x1, z0, z1, material): plain steel inside the box wears this painted steel instead (the chasing on the curls)


def leafy(p0, p1, p2, w=2.4, lift=1.0):          # a leaf as a strand: a curved stroke, fat at its root, drawn to a point
    STR.add(dense([p0, ((p0[0] + 2 * p1[0] + p2[0]) / 4, (p0[1] + 2 * p1[1] + p2[1]) / 4), p2], 6), w, 0.9, lift)


if PART == "base" and KIND == "search":
    # The search slab is a formal, whole thing: the corner plate at both top corners, mirrored; in the middle of the
    # top rail a round collar for the slab's crystal (drawn by the dash), a leaf running out along the rail each side
    # of it; a cushioned diamond in the middle of the bottom rail with its own two leaves; a bud in each bottom corner.
    cx_, cz_ = W / 2, MID
    STR.add([(cx_ + 12.5 * math.cos(a), cz_ + 12.5 * math.sin(a)) for a in (2 * math.pi * k / 72 for k in range(73))], 3.4, 3.4, 1.6)
    for sg in (-1, 1):
        leafy((cx_ + sg * 15.0, cz_), (cx_ + sg * 25.0, cz_ - 3.2), (cx_ + sg * 37.0, cz_), 3.0)
        leafy((cx_ + sg * 14.0, cz_ + 4.0), (cx_ + sg * 21.0, cz_ + 8.0), (cx_ + sg * 29.0, cz_ + 6.0), 2.0)
    BOSSES.append((W / 2, H - MID, 9.5, 5.6))
    for sg in (-1, 1):
        leafy((W / 2 + sg * 10.0, H - MID), (W / 2 + sg * 19.0, H - MID + 2.6), (W / 2 + sg * 29.0, H - MID), 2.6)
        BOSSES.append((MID + 2.5 if sg < 0 else W - MID - 2.5, H - MID - 2.5, 5.2, 5.2))
if PART == "base" and KIND == "lock":
    # The lock screen's frame, round the whole screen. The chased plate in all four corners; on the rails, emblems
    # for the knight on the wallpaper and the wolf that kept his grave, each our own drawing of the idea:
    #   top     a wolf's mask, face on
    #   sides   the silver pendant, in relief, one each side
    #   bottom  the grave: a tall stone and the swords planted round it
    # each etched on a plate that stands on its rail
    cx, top, bot = W / 2, MID, H - MID

    def emboss(pts, lift, rise, bevel, extra=None):
        """A raised plaque with the outline pts (a closed polygon): cushioned in from its edge; extra(x, zd, d) adds detail."""
        x0_, x1_ = min(p[0] for p in pts), max(p[0] for p in pts); z0_, z1_ = min(p[1] for p in pts), max(p[1] for p in pts)
        edges = list(zip(pts, pts[1:] + pts[:1]))
        def h(x, zd):
            if x < x0_ or x > x1_ or zd < z0_ or zd > z1_:
                return 0.0
            ins = False; d = 1e9
            for (ax, az), (bx, bz) in edges:
                if (az > zd) != (bz > zd) and x < ax + (zd - az) * (bx - ax) / (bz - az):
                    ins = not ins
                ex, ez = bx - ax, bz - az
                t = max(0.0, min(1.0, ((x - ax) * ex + (zd - az) * ez) / (ex * ex + ez * ez + 1e-9)))
                d = min(d, math.hypot(x - ax - t * ex, zd - az - t * ez))
            if not ins:
                return 0.0
            return max(0.4, lift + rise * min(1.0, d / bevel) ** 0.55 + (extra(x, zd, d) if extra else 0.0))
        return h

    # -- Etched plates (after etched and gilt parade armour: a darkened ground, the picture left bright).
    #    The pictures are PAINTED, not modelled: at this size (about 2 screen px to a unit) relief cannot hold them. A
    #    mask is drawn at 10 px to a unit and the plate's steel takes its darkened ground from it.
    import numpy as np
    ETCHES = []

    class Paint:
        """A picture in a plate's own (u, v), v down: lit is how bright each point is left, 0 the dark ground .. 1."""
        def __init__(self, u0, u1, v0, v1, px=10):
            self.box = (u0, u1, v0, v1)
            self.U, self.V = np.meshgrid(u0 + (np.arange(int((u1 - u0) * px)) + 0.5) / px, v0 + (np.arange(int((v1 - v0) * px)) + 0.5) / px)
            self.lit = np.zeros(self.U.shape)
        def dseg(self, a, b):
            ex, ez = b[0] - a[0], b[1] - a[1]
            t = np.clip(((self.U - a[0]) * ex + (self.V - a[1]) * ez) / (ex * ex + ez * ez + 1e-9), 0.0, 1.0)
            return np.hypot(self.U - a[0] - t * ex, self.V - a[1] - t * ez)
        def dline(self, pts):
            d = np.full(self.U.shape, 1e9)
            for a, b in zip(pts, pts[1:]):
                d = np.minimum(d, self.dseg(a, b))
            return d
        def inside(self, poly):
            ins = np.zeros(self.U.shape, bool)
            for (ax, az), (bx, bz) in zip(poly, poly[1:] + poly[:1]):
                if az != bz:
                    ins ^= ((az > self.V) != (bz > self.V)) & (self.U < ax + (self.V - az) * (bx - ax) / (bz - az))
            return ins
        @staticmethod
        def aa(d, w):
            return np.clip((w - d) / 0.14 + 0.5, 0.0, 1.0)
        def bright(self, d, w, k=1.0):
            self.lit = np.maximum(self.lit, k * self.aa(d, w))
        def dark(self, d, w, k=0.9, where=None):
            cut = np.minimum(self.lit, 1.0 - k * self.aa(d, w))
            self.lit = cut if where is None else np.where(where, cut, self.lit)

    def ground_slot(name, ground, x0, wx, z0, wz, relief=None, depth=1.0, polish=None, mirror=False, worn=None, late=0.0):
        """A copy of the steel whose darkened ground is the picture `ground` (rows top down, 1 dark .. 0 bright), laid
        over the box x0.., z0.. of the work; returns the value a shape gives as its material to wear it. relief (same
        layout, 0 low .. 1 high) is chasing too fine for the mesh: the steel takes its surface direction from it."""
        g = np.flipud(ground).astype(np.float32)                           # image rows run bottom up
        img = bpy.data.images.new("etch-" + name, g.shape[1], g.shape[0], alpha=False); img.colorspace_settings.name = "Non-Color"
        img.pixels.foreach_set(np.repeat(g[:, :, None], 4, axis=2).ravel())
        img.filepath_raw = os.path.join(OUT, "etch-%s.png" % name); img.file_format = "PNG"; img.save()
        mat = STEEL
        if PASS != "data":
            mat = STEEL.copy(); nt = mat.node_tree
            gn = [n for n in nt.nodes if n.type == "ATTRIBUTE" and n.attribute_name == "ground"][0]
            pos = nt.nodes.new("ShaderNodeNewGeometry"); sp = nt.nodes.new("ShaderNodeSeparateXYZ"); cb = nt.nodes.new("ShaderNodeCombineXYZ")
            nt.links.new(pos.outputs["Position"], sp.inputs[0])
            for k, (ax, lo, span) in enumerate((("X", x0, wx), ("Z", -(z0 + wz), wz))):
                m = nt.nodes.new("ShaderNodeMath"); m.operation = "MULTIPLY_ADD"; m.inputs[1].default_value = 1.0 / span; m.inputs[2].default_value = -lo / span
                nt.links.new(sp.outputs[ax], m.inputs[0]); nt.links.new(m.outputs[0], cb.inputs[k])
            tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = img; tx.extension = "EXTEND"; tx.interpolation = "Cubic"
            nt.links.new(cb.outputs[0], tx.inputs["Vector"])
            for l in list(gn.outputs["Fac"].links):
                nt.links.new(tx.outputs["Color"], l.to_socket)
            if late > 0:
                # The steel brightens its own convex edges (wear) after it darkens its ground, which on a round strand
                # wipes the darkening out. So here the picture darkens it once more, last of all.
                for bs in [n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"]:
                    if bs.inputs["Base Color"].links:
                        src = bs.inputs["Base Color"].links[0].from_socket
                        fc = nt.nodes.new("ShaderNodeMath"); fc.operation = "MULTIPLY"; fc.inputs[1].default_value = late; nt.links.new(tx.outputs["Color"], fc.inputs[0])
                        lm = nt.nodes.new("ShaderNodeMixRGB"); lm.inputs[2].default_value = (0.03, 0.04, 0.065, 1)
                        nt.links.new(fc.outputs[0], lm.inputs[0]); nt.links.new(src, lm.inputs[1]); nt.links.new(lm.outputs[0], bs.inputs["Base Color"])
            if mirror:
                # Truly polished metal, where the picture is bright; where it is dark, a dark satin steel (the figure).
                # (The face must be a little domed, or every point of it would show the same spot of the room.)
                out = [n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"][0]
                N_ = nt.nodes; L_ = nt.links
                def nd(kind, **kw):
                    n_ = N_.new(kind)
                    for k_, v_ in kw.items():
                        if k_ in n_.inputs: n_.inputs[k_].default_value = v_
                        else: setattr(n_, k_, v_)
                    return n_
                def mth(op, a_, b_=None, c_=None):
                    n_ = N_.new("ShaderNodeMath"); n_.operation = op
                    for i_, v_ in enumerate((a_, b_, c_)):
                        if v_ is None: continue
                        if isinstance(v_, (int, float)): n_.inputs[i_].default_value = v_
                        else: L_.new(v_, n_.inputs[i_])
                    return n_.outputs[0]
                def sst(lo_, hi_, v_):                                     # 0 below lo_, 1 above hi_, eased between
                    n_ = N_.new("ShaderNodeMapRange"); n_.interpolation_type = "SMOOTHSTEP"
                    n_.inputs["From Min"].default_value = lo_; n_.inputs["From Max"].default_value = hi_; L_.new(v_, n_.inputs["Value"])
                    return n_.outputs[0]
                geo = N_.new("ShaderNodeNewGeometry")
                wear = None
                if worn is not None:
                    # An old, hand-kept mirror: its face is not quite true (the reflection's edges waver), hairline scratches
                    # cross it two ways, it is pitted here and there, cloudy in patches, and tarnished toward its rim.
                    wx_, wz_, wr_ = worn
                    def streaks(turn_, seed_):
                        mp = nd("ShaderNodeMapping"); mp.vector_type = "TEXTURE"; mp.inputs["Rotation"].default_value = (0.0, math.radians(turn_), 0.0); mp.inputs["Scale"].default_value = (22.0, 1.0, 0.16); mp.inputs["Location"].default_value = (seed_, 0.0, seed_ * 0.7)
                        L_.new(geo.outputs["Position"], mp.inputs["Vector"])
                        nz = nd("ShaderNodeTexNoise", Scale=1.0, Detail=1.5); L_.new(mp.outputs[0], nz.inputs["Vector"])
                        return sst(0.68, 0.74, nz.outputs["Fac"])
                    scr = mth("MAXIMUM", streaks(28.0, 3.1), streaks(-52.0, 11.7))
                    vo = nd("ShaderNodeTexVoronoi", Scale=0.33); L_.new(geo.outputs["Position"], vo.inputs["Vector"])
                    pit = mth("SUBTRACT", 1.0, sst(0.05, 0.13, vo.outputs["Distance"]))
                    cl = nd("ShaderNodeTexNoise", Scale=0.085, Detail=4.0); L_.new(geo.outputs["Position"], cl.inputs["Vector"])
                    cloud = sst(0.50, 0.72, cl.outputs["Fac"])
                    wv = nd("ShaderNodeTexNoise", Scale=0.045, Detail=1.0); L_.new(geo.outputs["Position"], wv.inputs["Vector"])
                    cen = nd("ShaderNodeVectorMath", operation="SUBTRACT"); L_.new(geo.outputs["Position"], cen.inputs[0]); cen.inputs[1].default_value = (wx_, -27.0, -wz_)
                    ln = nd("ShaderNodeVectorMath", operation="LENGTH"); L_.new(cen.outputs[0], ln.inputs[0])
                    edge = mth("MULTIPLY", sst(wr_ - 15.0, wr_ - 4.0, ln.outputs["Value"]), mth("ADD", 0.45, cl.outputs["Fac"]))
                    wear = mth("MULTIPLY", mth("MULTIPLY", mth("SUBTRACT", 1.0, mth("MULTIPLY", scr, 0.38)), mth("SUBTRACT", 1.0, mth("MULTIPLY", pit, 0.7))),
                               mth("MULTIPLY", mth("SUBTRACT", 1.0, mth("MULTIPLY", cloud, 0.30)), mth("SUBTRACT", 1.0, mth("MULTIPLY", edge, 0.62))))
                # The mirror itself: plainly polished steel. What it shows is the scene's own surroundings (the studio
                # the world is given, below), the same that every other piece of the frame reflects.
                gl = nd("ShaderNodeBsdfPrincipled", Metallic=1.0, Roughness=0.05); gl.inputs["Base Color"].default_value = (0.80, 0.86, 0.96, 1)
                if wear is not None:
                    tn = nd("ShaderNodeMixRGB", blend_type="MULTIPLY"); tn.inputs[0].default_value = 1.0; tn.inputs[1].default_value = (0.80, 0.86, 0.96, 1)
                    L_.new(wear, tn.inputs[2]); L_.new(tn.outputs[0], gl.inputs["Base Color"])
                    bp = nd("ShaderNodeBump", Strength=float(os.environ.get("RIM_WAVER", "0.05")), Distance=1.0); L_.new(wv.outputs["Fac"], bp.inputs["Height"])   # the face is not quite true
                    L_.new(bp.outputs["Normal"], gl.inputs["Normal"])
                fig = nd("ShaderNodeBsdfPrincipled", Metallic=1.0, Roughness=0.42); fig.inputs["Base Color"].default_value = (0.035, 0.05, 0.09, 1)
                mxs = N_.new("ShaderNodeMixShader"); L_.new(tx.outputs["Color"], mxs.inputs[0]); L_.new(gl.outputs[0], mxs.inputs[1]); L_.new(fig.outputs[0], mxs.inputs[2])
                L_.new(mxs.outputs[0], out.inputs["Surface"])
            elif polish is not None:                                       # a flat, polished face: no hammering, no mottle, one even roughness; only the picture darkens it
                for bs in [n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"]:
                    for inp in ("Roughness", "Normal", "Base Color"):
                        for l in list(bs.inputs[inp].links):
                            nt.links.remove(l)
                    bs.inputs["Roughness"].default_value = polish
                    mx = nt.nodes.new("ShaderNodeMixRGB"); mx.inputs[1].default_value = (0.80, 0.86, 0.96, 1); mx.inputs[2].default_value = (0.03, 0.04, 0.065, 1)
                    nt.links.new(tx.outputs["Color"], mx.inputs[0]); nt.links.new(mx.outputs[0], bs.inputs["Base Color"])
            if relief is not None:
                r_ = np.flipud(relief).astype(np.float32)
                im2 = bpy.data.images.new("relief-" + name, r_.shape[1], r_.shape[0], alpha=False, float_buffer=True); im2.colorspace_settings.name = "Non-Color"
                im2.pixels.foreach_set(np.repeat(r_[:, :, None], 4, axis=2).ravel())
                im2.filepath_raw = os.path.join(OUT, "relief-%s.exr" % name); im2.file_format = "OPEN_EXR"; im2.save()
                t2 = nt.nodes.new("ShaderNodeTexImage"); t2.image = im2; t2.extension = "EXTEND"; t2.interpolation = "Cubic"
                nt.links.new(cb.outputs[0], t2.inputs["Vector"])
                for bs in [n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"]:
                    bp = nt.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = 1.0; bp.inputs["Distance"].default_value = depth
                    if bs.inputs["Normal"].links:
                        nt.links.new(bs.inputs["Normal"].links[0].from_socket, bp.inputs["Normal"])
                    nt.links.new(t2.outputs["Color"], bp.inputs["Height"]); nt.links.new(bp.outputs["Normal"], bs.inputs["Normal"])
        ETCHES.append(mat)
        return 2 + len(ETCHES)                                             # the mesh's materials: steel, enamel, then these

    def etched_plate(name, ox, oz, outline, P, polish=None, raised=None, lift=0.9, mirror=False, dome=0.0, dome_r=1.0, worn=False):
        """Stand a plate with the outline (its own u, v) at (ox, oz): a rolled rim, a fine line inside it, P's picture on its face.
        raised: what stands up out of the face, so the light plays on the picture: "lit" for the bright work, or a picture of its own (0..1) on P's grid."""
        d_in = P.dline(outline + outline[:1])
        P.lit = np.where(d_in < 4.8, 0.0, P.lit)                           # nothing in the margin between the rim and its line
        P.bright(np.abs(d_in - 4.8), 0.42)
        u0, u1, v0, v1 = P.box
        rel = None
        if raised is not None:
            rel = np.clip(P.lit * 1.15, 0.0, 1.0) if isinstance(raised, str) else np.clip(raised, 0.0, 1.0)
            def bx(a, k):
                p_ = np.pad(a, k, mode="edge"); c = np.pad(p_.cumsum(0).cumsum(1), ((1, 0), (1, 0))); n = 2 * k + 1
                return (c[n:, n:] - c[:-n, n:] - c[n:, :-n] + c[:-n, :-n]) / (n * n)
            rel = np.where(d_in < 4.0, 0.0, bx(rel, 1)); broad = bx(bx(rel, 3), 2)       # fine, for the steel's surface direction; broad, for the mesh
            px_ = rel.shape[1] / (u1 - u0)
        slot = ground_slot(name, 1.0 - P.lit, ox + u0, u1 - u0, oz + v0, v1 - v0, relief=rel, depth=1.1, polish=polish, mirror=mirror, worn=(ox + (u0 + u1) / 2, oz + (v0 + v1) / 2, dome_r) if worn else None)
        world = [(ox + u, oz + v) for u, v in outline]
        pl = emboss(world, 1.7, 2.0, 4.5, lambda x, zd, d: (1.5 * math.sqrt(max(0.0, 1.0 - ((d - 1.1) / 1.1) ** 2)) if d < 2.2 else 0.3 * math.sqrt(min(1.0, d / 30.0))) - 2.0 * min(1.0, d / 4.5) ** 0.55)
        rimd = emboss(world, 1.0, 0.0, 1.0, lambda x, zd, d: 1.0 if d < 2.4 else -9.0)      # over 1 only on the rolled rim
        SHAPES.append((lambda x, zd: pl(x, zd) if rimd(x, zd) > 1.0 else 0.0, 0))
        def face(x, zd):
            if not 0.0 < rimd(x, zd) <= 1.0:
                return 0.0
            h_ = pl(x, zd)
            if dome:                                                       # a polished face is a little domed, so that it has something to show
                h_ += dome * max(0.0, 1.0 - ((x - ox - (u0 + u1) / 2) ** 2 + (zd - oz - (v0 + v1) / 2) ** 2) / dome_r ** 2)
            if rel is not None:
                h_ += lift * float(broad[min(broad.shape[0] - 1, max(0, int((zd - oz - v0) * px_))), min(broad.shape[1] - 1, max(0, int((x - ox - u0) * px_)))])
            return h_
        SHAPES.append((face, slot))                                        # the face: painted, and its picture raised a little

    ARCH = [(60.0, 4.0), (60.0, -22.0), (56.0, -32.0), (46.0, -39.0), (34.0, -43.0), (22.0, -50.0), (10.0, -62.0), (0.0, -70.0)]     # half the plates' outline: its foot on the rail, a stepped arch
    def arch(k, turn):             # the outline at scale k: turn 0 standing up from the bottom rail, 1 hanging from the top, 2 out from the left, 3 out from the right
        o = [(u * k, v * k) for u, v in ARCH] + [(-u * k, v * k) for u, v in reversed(ARCH[:-1])]
        return [(u, v) if turn == 0 else (u, -v) if turn == 1 else (-v, u) if turn == 2 else (v, u) for u, v in o]
    def volutes(zr, inward, x0, upright=False, sides=(-1, 1), short=False, patina=False):
        """The scrollwork beside a plate, each side: a run of curls laid ON the rail, its middle line through their
        eyes, the largest against the plate and each one after it smaller until they are no wider than the rail and
        are lost in it.
        x0 = how far from the plate's middle the first curl's eye sits; inward = +1 where the screen is at larger zd.
        upright: the run lies on a side rail whose middle line is x = zr, above and below a plate at mid height; inward = +1 where the screen is at larger x."""
        put = (lambda sg, u, v: (zr + inward * v, H / 2 + sg * u)) if upright else (lambda sg, u, v: (cx + sg * u, zr + inward * v))
        KC = 1.0                                                           # the curls' size: large enough that their chasing is more than a pixel wide
        radii = [KC * r_ for r_ in ([7.6, 5.7, 4.3, 3.2] if short else [10.0, 7.6, 5.7, 4.3, 3.2])]
        x0 += (KC - 1.0) * radii[0] / KC
        runs = {}
        x_ = x0
        # After the user's drawing (2026-12-25): the swirls turn opposite ways by turns and nest like the two halves of
        # an S. Each curls out from its eye into one big round turn, over its crown and down to the rail's line, where
        # it touches the next swirl's back; from there its tail lies on that swirl's back, hugging it a short way over
        # ITS crown (which is on the other side of the rail), and thins to nothing. No straight runs anywhere.
        for k, r_ in enumerate(radii):
            s_ = 1 if k % 2 == 0 else -1                                   # the first one's crown is toward the screen
            nr = radii[k + 1] if k + 1 < len(radii) else 0.0
            w_, wn = 0.30 * r_ + 0.5, 0.30 * nr + 0.5
            n_ = 84; th0 = math.radians(180.0 + 1.3 * 360.0); th1 = math.radians(200.0)
            curl = []
            for i in range(n_ + 1):
                th = th0 * (1 - i / n_)
                rad = r_ if th <= th1 else 1.6 * (r_ / 1.6) ** ((th0 - th) / (th0 - th1))
                curl.append((x_ + rad * math.cos(th), s_ * rad * math.sin(th)))
            cwd_ = [1.0 + (w_ - 1.0) * min(1.0, i / (0.55 * n_)) for i in range(n_ + 1)]
            if nr:
                Rt = nr + 0.5 * wn + 0.18 * w_                             # the ring the tail lies on, round the next swirl
                gap = r_ + Rt                                              # so the swirl's turn and that ring touch on the rail's line
                tail = [(x_ + gap + (Rt - 0.45 * t) * math.cos(math.radians(180.0 - 64.0 * t)), -s_ * (Rt - 0.45 * t) * math.sin(math.radians(180.0 - 64.0 * t))) for t in (i / 24 for i in range(25))]
            else:                                                          # the last one's turn runs on a little way and is lost in the rail
                gap = 0.0
                tail = [(x_ + r_ * math.cos(math.radians(-38.0 * t)), s_ * r_ * math.sin(math.radians(-38.0 * t))) for t in (i / 12 for i in range(13))]
            twd_ = [0.72 * w_ + (0.4 - 0.72 * w_) * i / (len(tail) - 1) for i in range(len(tail))]
            for sg in sides:
                cw_ = [put(sg, u, v) for u, v in curl]; tw_ = [put(sg, u, v) for u, v in tail]
                STR.blade(cw_, cwd_, 1.7, 0.85, 0.32)                      # creased down its spine
                STR.add(tw_, 0.72 * w_, 0.4, 1.45)                         # the tail is slighter and lower than the swirl it lies on, so the join does not stand up as a knot
                runs.setdefault(sg, []).append((cw_, cwd_, tw_, twd_, put(sg, x_, 0.0), r_))
            x_ += gap
        # The chasing on the curls, to stand beside the medallions': it is painted, as theirs is. Down each curl's spine
        # a dark line; from the spine, barbs raked back toward the curl's root, like a feather's; a dark ring round its eye;
        # and the hollow where one curl meets the next, darkened.
        for sg, parts in runs.items():
            xs = [q[0] for c_ in parts for q in c_[0] + c_[2]]; zs = [q[1] for c_ in parts for q in c_[0] + c_[2]]
            C = Paint(min(xs) - 6.0, max(xs) + 6.0, min(zs) - 6.0, max(zs) + 6.0)
            inside_ = np.zeros(C.U.shape); near_ = np.zeros(C.U.shape); aged = np.zeros(C.U.shape); edge_ = np.zeros(C.U.shape)
            fade = [1.0, 0.72, 0.44, 0.20, 0.05]                            # patina: how aged each swirl is, the one against the piece most, the last not at all
            for k_, (cw_, cwd, tw_, twd, eye, r_) in enumerate(parts):     # where the strands are, and the hollow just outside them
                for pts_, wd_ in ((cw_, cwd), (tw_, twd)):
                    for i in range(0, len(pts_) - 1, 4):
                        d_ = C.dline(pts_[i:i + 5]); hw = max(wd_[i:i + 5]) / 2
                        in_ = C.aa(d_, hw); nr_ = np.clip(1.0 - (d_ - hw) / 1.9, 0.0, 1.0)
                        inside_ = np.maximum(inside_, in_); near_ = np.maximum(near_, nr_)
                        if patina:
                            aged = np.maximum(aged, fade[min(k_, 4)] * np.maximum(in_, nr_))
                            edge_ = np.maximum(edge_, in_ * np.clip((d_ / hw - 0.30) / 0.70, 0.0, 1.0))
            C.lit = (0.42 + 0.50 * aged) * near_ * (1.0 - inside_)          # the hollows between and beside the curls, dark, as on antiqued silver
            if patina:
                # Beside an antiqued piece the swirls are antiqued too, most where they touch it and less with each
                # swirl away from it, so the one metal passes into the other: dull toward each strand's edges, its
                # crown left bright, and clouded unevenly.
                cloud_ = 0.75 + 0.25 * np.sin(C.U * 0.9 + 1.7 * np.sin(C.V * 0.7)) * np.sin(C.V * 1.1 + 1.3 * np.sin(C.U * 0.6))
                C.lit = np.maximum(C.lit, aged * inside_ * (0.55 + 0.40 * edge_) * cloud_)
            for cw_, cwd, tw_, twd, eye, r_ in parts:
                C.lit = np.maximum(C.lit, 0.8 * C.aa(C.dline(cw_[6:] + tw_[:14]), 0.3))
                acc = 0.0
                for i in range(8, len(cw_) - 1):
                    (ax, az), (bx, bz) = cw_[i], cw_[i + 1]; seg = math.hypot(bx - ax, bz - az); acc += seg
                    if acc < 1.9 or cwd[i] < 2.3:
                        continue
                    acc = 0.0; tx_, tz_ = (bx - ax) / seg, (bz - az) / seg; hw = cwd[i] / 2
                    for side_ in (-1, 1):                                  # a barb each side of the spine
                        nx, nz = -tz_ * side_, tx_ * side_
                        C.lit = np.maximum(C.lit, 0.8 * C.aa(C.dseg((ax + nx * 0.2 * hw, az + nz * 0.2 * hw), (ax + nx * 1.0 * hw - tx_ * 0.8 * hw, az + nz * 1.0 * hw - tz_ * 0.8 * hw)), 0.27))
                C.lit = np.maximum(C.lit, 0.8 * C.aa(np.abs(np.hypot(C.U - eye[0], C.V - eye[1]) - (0.9 + 0.2 * r_)), 0.3))
            u0, u1, v0, v1 = C.box
            OVERLAYS.append((u0, u1, v0, v1, ground_slot("curls%d" % len(OVERLAYS), C.lit, u0, u1 - u0, v0, v1 - v0, late=0.6 if patina else 0.0)))

    # -- top: the wolf of the ring that remembers him: a round plate with a bright field, and dark on it the wolf
    #    howling, upright on level ground. The silhouette is wolf-mask.npy (400 x 400 over the circle, 1 = wolf or ground),
    #    traced from the user's screenshot of that ring at their request, turned upright, its hind legs redrawn.
    P = Paint(-37.0, 37.0, -14.0, 58.0)
    vc, RP = 22.0, 34.0                                                    # the medallion's middle and radius
    rr = np.hypot(P.U, P.V - vc)
    P.lit = np.where(rr < RP - 4.8, 1.0, 0.0)                              # the face: bright all over, plain steel
    wm = np.load(os.path.join(HERE, os.environ.get("RIM_WOLF", "wolf-mask") + ".npy"))
    fx_ = np.clip((P.U / 31.5 + 1.0) * 199.5, 0.0, 398.999); fy_ = np.clip(((P.V - vc) / 31.5 + 1.0) * 199.5, 0.0, 398.999)
    ix, iy = fx_.astype(int), fy_.astype(int); tx_, ty_ = fx_ - ix, fy_ - iy
    wolf = (wm[iy, ix] * (1 - tx_) + wm[iy, ix + 1] * tx_) * (1 - ty_) + (wm[iy + 1, ix] * (1 - tx_) + wm[iy + 1, ix + 1] * tx_) * ty_
    wolf = np.clip((wolf - 0.5) * 4.0 + 0.5, 0.0, 1.0)
    P.lit = np.where(rr < RP - 4.8, wolf, 0.0)                             # the wolf and its rock bright, on a dark ground, as the grave is
    if os.environ.get("RIM_TOP") in ("lion", "leo"):
        # The day frame (gold) is Ornstein's: the lion of his helm and ring in the wolf's place, face on and roaring.
        # lion-lit.npy is how bright each point is, from a public-domain heraldic drawing (see gold/README.md).
        # leo: the running lion of his own ring instead, traced from the user's screenshot of it, as the wolf was from
        # the other knight's ring (leo-ring.npy; kept out of the repository).
        lm = np.load(os.path.join(HERE, "leo-ring.npy" if os.environ["RIM_TOP"] == "leo" else "lion-lit.npy")); LN = lm.shape[0] - 1; LR = 28.8 if os.environ["RIM_TOP"] == "leo" else 27.6
        fx_ = np.clip((P.U / LR + 1.0) * LN / 2, 0.0, LN - 0.002); fy_ = np.clip(((P.V - vc) / LR + 1.0) * LN / 2, 0.0, LN - 0.002)
        ix, iy = fx_.astype(int), fy_.astype(int); tx_, ty_ = fx_ - ix, fy_ - iy
        lion = (lm[iy, ix] * (1 - tx_) + lm[iy, ix + 1] * tx_) * (1 - ty_) + (lm[iy + 1, ix] * (1 - tx_) + lm[iy + 1, ix + 1] * tx_) * ty_
        P.lit = np.where(rr < RP - 4.8, lion, 0.0)
    etched_plate("wolf", cx, top, [(RP * math.sin(a), vc - RP * math.cos(a)) for a in (2 * math.pi * k / 72 for k in range(72))], P, raised=("lit" if os.environ.get("RIM_WOLF_RAISED", "1") == "1" else None), lift=1.0, mirror=os.environ.get("RIM_WOLF_MIRROR") == "1", dome=1.3 if os.environ.get("RIM_WOLF_MIRROR") == "1" else 0.0, dome_r=RP, worn=True)      # the face is the frame's own steel, flat; the mirror-polished face (RIM_WOLF_MIRROR=1) was tried and dropped
    volutes(top, 1, 40.2)

    # -- left: the silver pendant he carried against the Dark, in relief, standing out from the rail at a right angle,
    #    its foot on the rail and its head toward the middle of the screen. The user's test for it is that it looks like their reference photograph,
    #    so it is taken from that photograph: pendant-mask.npy is its outline and pendant-lum.npy the photograph's
    #    brightness, which on antiqued silver is close to height (the hollows are dark). The brightness raises the
    #    relief and also darkens the hollows. Both files are kept out of the repository.
    #    One on each side rail, the right the mirror of the left. Each is turned with its head toward the middle of the
    #    screen and drawn back until the rail crosses it at its lower spurs, the second widest part; what lies beyond
    #    the rail's outer edge is cut off. The two files are already squared up: turned 5 degrees to the pendant's true
    #    axis and made alike on both sides of it.
    PK = 40.0
    pm = np.load(os.path.join(HERE, "pendant-mask.npy")).astype(float); pl = np.load(os.path.join(HERE, "pendant-lum.npy"))
    def blur(a, k):
        p_ = np.pad(a, k, mode="edge"); c = np.pad(p_.cumsum(0).cumsum(1), ((1, 0), (1, 0))); n = 2 * k + 1
        return (c[n:, n:] - c[:-n, n:] - c[n:, :-n] + c[:-n, :-n]) / (n * n)
    lo_, hi_ = np.percentile(pl[pm > 0.5], [4, 97])
    pL = np.clip((blur(pl, 1) - lo_) / (hi_ - lo_), 0.0, 1.0) * (pm > 0.5)          # the relief, 0..1
    pE = blur(blur(pm, 5), 3)                                              # how far inside the outline, softly: 0.5 at the edge
    PR = float(os.environ.get("RIM_PEND_RELIEF", "0.0"))                   # the chasing as real height: OFF. Tried twice (2026-12-24) and it comes out as pebbles at any mesh grain: a photograph's brightness is light and shadow as much as height, so it is not a true height map
    pH = (1.0 + 1.3 * np.clip((pE - 0.5) * 2.6, 0.0, 1.0) ** 0.6 + 0.8 * blur(blur(pL, 9), 7) + PR * (blur(blur(pL, 1), 1) - blur(blur(pL, 9), 7))) * (pm > 0.5)      # the broad form; the chasing is in the material
    # The chasing is kept faint as relief: under the frame's slanting light strong relief made the two halves look
    # unlike. The darkened hollows carry it instead: wherever the photograph is dark, and more where a spot is darker
    # than what is round it (a shadow that does not depend on where the light is).
    pG = np.clip(np.clip(1.0 - (blur(pL, 1) - 0.24) / 0.42, 0.0, 1.0) ** 0.7 + 0.75 * np.clip((blur(pL, 5) - pL) * 3.2, 0.0, 1.0), 0.0, 1.0) ** float(os.environ.get("RIM_PEND_GAMMA", "1.45"))      # the detail as first approved, then eased (the power) so the middle tones sit nearer the swirls' silver while the hollows stay dark
    pB = blur(pL, 2)
    PX0, PY0, PS = 216.0, 300.0, 204.0 / PK                                # the photograph's px for the pendant's middle; px per unit
    pcz = H / 2

    def hang(name, s_, rail_x, edge):                                      # s_ = +1 where the screen is at larger x (the left rail)
        pcx = rail_x + s_ * 0.32 * PK
        def photo(a, wx, wz):                                              # a photograph-space picture, read at a place on the work
            fx_ = np.clip(PX0 + (wz - pcz) * PS, 0.0, a.shape[1] - 1.001); fy_ = np.clip(PY0 - s_ * (wx - pcx) * PS, 0.0, a.shape[0] - 1.001)
            ix, iy = np.floor(fx_).astype(int), np.floor(fy_).astype(int); tx_, ty_ = fx_ - ix, fy_ - iy
            return (a[iy, ix] * (1 - tx_) + a[iy, ix + 1] * tx_) * (1 - ty_) + (a[iy + 1, ix] * (1 - tx_) + a[iy + 1, ix + 1] * tx_) * ty_
        gx, gz = np.meshgrid(pcx - PK - 2 + (np.arange(int((2 * PK + 4) * 10)) + 0.5) / 10, pcz - 0.75 * PK + (np.arange(int(1.5 * PK * 10)) + 0.5) / 10)
        slot = ground_slot(name, photo(pG, gx, gz), pcx - PK - 2, 2 * PK + 4, pcz - 0.75 * PK, 1.5 * PK, photo(pB, gx, gz), 0.42)
        # Its own mesh, eight points to a unit, twice as fine as the frame's, for a clean outline.
        PF = 8
        mx_, mz_ = np.meshgrid(pcx - PK - 1 + np.arange(int((2 * PK + 2) * PF)) / PF, pcz - 0.75 * PK + np.arange(int(1.5 * PK * PF)) / PF)
        mh = photo(pH, mx_, mz_); mk = (photo(pm, mx_, mz_) > 0.5) & (s_ * (mx_ - edge) >= 0.4)
        ids = np.full(mk.shape, -1, dtype=np.int64); ids[mk] = np.arange(int(mk.sum()))
        qa, qb, qc, qd = ids[:-1, :-1], ids[:-1, 1:], ids[1:, 1:], ids[1:, :-1]
        okq = (qa >= 0) & (qb >= 0) & (qc >= 0) & (qd >= 0)
        pme = bpy.data.meshes.new(name)
        pme.from_pydata(np.column_stack((mx_[mk], -25.0 - mh[mk], -mz_[mk])).tolist(), [], np.column_stack((qa[okq], qd[okq], qc[okq], qb[okq])).tolist()); pme.update()
        pme.polygons.foreach_set("use_smooth", [True] * len(pme.polygons))
        pme.attributes.new("edgedist", "FLOAT", "POINT").data.foreach_set("value", [99.0] * len(pme.vertices))
        pme.attributes.new("ground", "FLOAT", "POINT").data.foreach_set("value", [0.0] * len(pme.vertices))
        pme.materials.append(ETCHES[slot - 3])
        pob = bpy.data.objects.new(name, pme); bpy.context.collection.objects.link(pob)
        psol = pob.modifiers.new("thick", "SOLIDIFY"); psol.thickness = 2.2; psol.offset = 1.0
        volutes(rail_x, s_, 30.4, True, (-1, 1), True, patina=True)

    # -- the day frame's sides: Ornstein's helm, face on, in relief. helm-front.npz is measured from the model the day
    #    wallpaper is made with (solidt, Thingiverse 1458990, CC Attribution): h = height 0..1, mask = the outline,
    #    cav = its hollows. The model's left half is used for both, so it is symmetrical. RIM_HELM=in: on its side, the chin toward the middle of the screen, the rail crossing it at the peak of the V
    #    on its brow, the crown beyond that cut off by the rail's outer edge, a curl against the crest each side; up: upright, beside the rail;
    #    out (the default, the user's choice): turned about, the crown into the screen, between the first two curls, its lowest spikes along the rail's outer edge, the tip of the chin hanging off.
    def helm(name, s_, rail_x, edge):
        hz = np.load(os.path.join(HERE, "helm-front.npz")); hh, hm, hc = hz["h"].astype(float), hz["mask"].astype(float), hz["cav"].astype(float)
        up = os.environ.get("RIM_HELM", "out") == "up"; out = os.environ.get("RIM_HELM", "out") == "out"
        HL = float(os.environ.get("RIM_HELM_L", "50" if out else "72"))                     # its length, crest tip to chin
        k = 769.0 / HL                                                     # the file's px per unit; the crest's tip is at row 22, its axis at column 370
        if up:
            ox, oz = edge + s_ * (351.0 / k + 0.3), H / 2 - HL / 2
            look = lambda a, wx, wz: grid(a, 370.0 + (wx - ox) * k, 22.0 + (wz - oz) * k)
            bx = (ox - 34, 68.0, oz - 2, HL + 4)
        elif out:                                                          # the chin on the rail, the crown into the screen, the horns between the two first curls
            ox, oz = edge - s_ * (791.0 - 711.0) / k, H / 2                   # its lowest pair of spikes along the rail's outer edge: only the tip of the chin hangs off
            look = lambda a, wx, wz: grid(a, 370.0 + (wz - oz) * k, 791.0 - s_ * (wx - ox) * k)
            hw_ = 354.0 / k + 1.0; bx = (min(ox, ox + s_ * (HL + 2)) - 1, HL + 4, oz - hw_, 2 * hw_)
        else:
            ox, oz = rail_x - s_ * (float(os.environ.get("RIM_HELM_V", "308")) - 22.0) / k, H / 2      # the rail's middle crosses it at the peak of the V on its brow
            look = lambda a, wx, wz: grid(a, 370.0 + (wz - oz) * k, 22.0 + s_ * (wx - ox) * k)
            hw_ = 354.0 / k + 1.0; bx = (min(ox, ox + s_ * (HL + 2)) - 1, HL + 4, oz - hw_, 2 * hw_)
        def grid(a, c_, r_):
            ok = (c_ >= 0) & (c_ < a.shape[1] - 1.001) & (r_ >= 0) & (r_ < a.shape[0] - 1.001)
            c_ = np.clip(c_, 0, a.shape[1] - 1.001); r_ = np.clip(r_, 0, a.shape[0] - 1.001)
            ic, ir = c_.astype(int), r_.astype(int); tc, tr = c_ - ic, r_ - ir
            return ok * ((a[ir, ic] * (1 - tc) + a[ir, ic + 1] * tc) * (1 - tr) + (a[ir + 1, ic] * (1 - tc) + a[ir + 1, ic + 1] * tc) * tr)
        gx, gz = np.meshgrid(bx[0] + (np.arange(int(bx[1] * 10)) + 0.5) / 10, bx[2] + (np.arange(int(bx[3] * 10)) + 0.5) / 10)
        # its hollows are darkened, and what stands farther back a little, so that the face reads at this size
        gd = look(hc, gx, gz) ** 0.6 * float(os.environ.get("RIM_HELM_CAV", "1.0")) + float(os.environ.get("RIM_HELM_FAR", "0")) * (1.0 - look(hh, gx, gz)) ** 1.6
        slot = ground_slot(name, np.clip(gd, 0, 1), *bx, late=float(os.environ.get("RIM_HELM_LATE", "0.75")))
        PF = 10
        mx_, mz_ = np.meshgrid(bx[0] + np.arange(int(bx[1] * PF)) / PF, bx[2] + np.arange(int(bx[3] * PF)) / PF)
        mk = (look(hm, mx_, mz_) > 0.5) & (s_ * (mx_ - edge) >= (-OUTER + 0.2 if out else 0.4))
        mh = 1.6 + float(os.environ.get("RIM_HELM_H", "13")) * min(1.0, HL / 66.0) * look(hh, mx_, mz_)
        ids = np.full(mk.shape, -1, dtype=np.int64); ids[mk] = np.arange(int(mk.sum()))
        qa, qb, qc, qd = ids[:-1, :-1], ids[:-1, 1:], ids[1:, 1:], ids[1:, :-1]
        okq = (qa >= 0) & (qb >= 0) & (qc >= 0) & (qd >= 0)
        pme = bpy.data.meshes.new(name)
        pme.from_pydata(np.column_stack((mx_[mk], -25.0 - mh[mk], -mz_[mk])).tolist(), [], np.column_stack((qa[okq], qd[okq], qc[okq], qb[okq])).tolist()); pme.update()
        pme.polygons.foreach_set("use_smooth", [True] * len(pme.polygons))
        pme.attributes.new("edgedist", "FLOAT", "POINT").data.foreach_set("value", [99.0] * len(pme.vertices))
        pme.attributes.new("ground", "FLOAT", "POINT").data.foreach_set("value", [0.0] * len(pme.vertices))
        pme.materials.append(ETCHES[slot - 3])
        pob = bpy.data.objects.new(name, pme); bpy.context.collection.objects.link(pob)
        psol = pob.modifiers.new("thick", "SOLIDIFY"); psol.thickness = 2.2; psol.offset = 1.0
        if up:                                                             # a curl above, against the crest's shoulder; one below, under the horn
            volutes(rail_x, s_, 23.0, True, (-1,), True, patina=True); volutes(rail_x, s_, 35.0, True, (1,), True, patina=True)
        else:
            volutes(rail_x, s_, float(os.environ.get("RIM_HELM_CURL", "31.5" if out else "28.0")), True, (-1, 1), True, patina=True)
    if os.environ.get("RIM_SIDES") == "helm":
        helm("helm-l", 1, MID, OUTER)
        helm("helm-r", -1, W - MID, W - OUTER)
    else:
        hang("pendant-l", 1, MID, OUTER)
        hang("pendant-r", -1, W - MID, W - OUTER)

    # -- bottom: the grave. A tall rough-hewn monolith with rows of scrawled writing, on a mound of earth with a hammered
    #    fill; three swords planted at a lean each side.
    P = Paint(-62.0, 62.0, -72.0, 6.0)
    mound = lambda u: -4.0 - 5.0 * math.cos(math.pi * u / 100.0)
    for sg in (-1, 1):                                                     # the swords: blade, guard, grip, pommel
        for (rx_, ang, ln) in ((17.0, 9.0, 27.0), (27.5, 26.0, 24.0), (36.5, 43.0, 15.5)):
            ux, uz = sg * math.sin(math.radians(ang)), -math.cos(math.radians(ang))
            at = lambda f: (sg * rx_ + ux * ln * f, mound(rx_) + 0.5 + uz * ln * f)
            g0 = at(0.64)
            P.bright(P.dseg(at(0.0), at(0.62)), 0.88)
            P.bright(P.dseg((g0[0] - uz * 3.7, g0[1] + ux * 3.7), (g0[0] + uz * 3.7, g0[1] - ux * 3.7)), 0.68)
            P.bright(P.dseg(at(0.64), at(0.92)), 0.55)
            P.bright(P.dseg(at(0.985), at(1.0)), 1.12)
            P.dark(P.dseg(at(0.06), at(0.56)), 0.17, 0.8)                  # the fuller, a dark line down the blade
    earth = P.V > (-4.0 - 5.0 * np.cos(np.pi * P.U / 100.0))               # everything under the mound's line is earth, so nothing shows below it
    fill = np.full(P.U.shape, 0.50)
    er = random.Random(11)
    for _ in range(420):                                                   # hammer marks: small dark dimples, each with a bright lip under it
        eu, ev, r_ = er.uniform(-58.0, 58.0), er.uniform(-10.0, 2.0), er.uniform(0.55, 1.0)
        q = np.hypot(P.U - eu, (P.V - ev) * 1.25)
        fill = np.where(q < r_, 0.30, fill); fill = np.maximum(fill, 0.74 * P.aa(np.abs(np.hypot(P.U - eu, (P.V - ev - 0.3) * 1.25) - r_), 0.14) * (P.V > ev))
    P.lit = np.where(earth, fill, P.lit)
    P.bright(P.dline([(u, mound(u)) for u in [-58.0 + 116.0 * k / 46 for k in range(47)]]), 0.5)
    stone = [(-9.4, -8.2), (-8.6, -29.0), (-7.4, -47.0), (-5.0, -55.5), (-0.8, -60.0), (3.4, -57.0), (6.6, -49.5), (8.2, -29.0), (9.6, -8.2)]
    st_in = P.inside(stone)
    P.lit = np.where(st_in, 0.66, P.lit)                                   # the monolith: a pale stone...
    P.bright(P.dline(stone + stone[:1]), 0.6)                              # ...with a bright edge...
    wr = random.Random(7)
    for k in range(11):                                                    # ...and rows of scrawl, dark on it
        v_ = -12.5 - 4.1 * k
        hw_ = 6.6 - 0.07 * max(0.0, -v_ - 30.0) ** 1.35
        if hw_ < 2.0:
            break
        u_ = -hw_ + wr.uniform(0.0, 0.8)
        while u_ < hw_ - 1.0:
            n_ = wr.randint(2, 5); word = [(u_, v_ + wr.uniform(-0.3, 0.3))]
            for _ in range(n_):
                u_ = min(hw_, u_ + wr.uniform(0.6, 1.0)); word.append((u_, v_ + wr.uniform(-1.25, 1.25)))
            P.dark(P.dline(word), 0.3, 0.9, st_in)
            u_ += wr.uniform(0.9, 1.6)
    if os.environ.get("RIM_BOTTOM") == "hall":
        # The day frame's: the cathedral hall he guards. Columns stand back in pairs down a paved floor to a pointed
        # arch with the sun in it.
        P = Paint(-62.0, 62.0, -72.0, 6.0)
        eye = (0.0, -17.0)                                                 # where the hall's lines run to
        floor = lambda u: -1.5 - 9.5 * (1.0 - abs(u) / 56.0) ** 1.3        # the foot of what stands at u
        for u in (-40.0, -23.0, -8.0, 8.0, 23.0, 40.0):                    # the paving's joints
            P.bright(P.dseg((u, 0.0), (u * 0.24, -8.6)), 0.42, 0.8)
        P.bright(P.dseg((-27.0, -4.6), (27.0, -4.6)), 0.36, 0.7)
        for sg in (-1, 1):
            cols = ((46.5, 3.5, -27.5), (32.5, 2.7, -31.0), (21.8, 2.0, -34.0))        # each column: where, half width, its head
            for k, (u, w, hd) in enumerate(cols):
                ft = floor(u); k_ = 1.0 - 0.13 * k
                body = [(sg * (u - w), ft), (sg * (u - 0.86 * w), hd), (sg * (u + 0.86 * w), hd), (sg * (u + w), ft)]
                P.lit = np.where(P.inside(body), 0.70 * k_, P.lit)
                for q in (-0.42, 0.42):                                    # flutes
                    P.dark(P.dseg((sg * (u + q * w), ft - 1.6), (sg * (u + q * 0.86 * w), hd + 1.2)), 0.11 * w, 0.75)
                P.bright(P.dseg((sg * (u - 1.35 * w), ft), (sg * (u + 1.35 * w), ft)), 0.30 * w, 0.95 * k_)            # base
                P.bright(P.dseg((sg * (u - 1.35 * w), hd), (sg * (u + 1.35 * w), hd)), 0.28 * w, k_)                  # head
            def rib(u0, v0, u1, v1, rise, w_):                             # a pointed arch from one head to the next
                um, vm = (u0 + u1) / 2, min(v0, v1) - rise
                for a_, b_ in (((u0, v0), (u0 + (um - u0) * 0.10, vm + rise * 0.30)), ((u1, v1), (u1 + (um - u1) * 0.10, vm + rise * 0.30))):
                    P.bright(P.dline([((1 - t) ** 2 * a_[0] + 2 * t * (1 - t) * b_[0] + t * t * um, (1 - t) ** 2 * a_[1] + 2 * t * (1 - t) * b_[1] + t * t * vm) for t in (i_ / 14 for i_ in range(15))]), w_, 0.9)
            rib(sg * 46.5, -28.5, sg * 32.5, -32.0, 5.2, 0.55)
            rib(sg * 32.5, -32.0, sg * 21.8, -35.0, 6.0, 0.48)
            rib(sg * 21.8, -35.0, sg * 13.2, -36.0, 7.5, 0.42)
        # the arch at the end: two mouldings, and the sun standing in it
        def pointed(w, foot, spring, tip):
            side = lambda sg: [(sg * w, foot), (sg * w, spring)] + [(sg * w * math.cos(t * math.pi / 2) ** 0.72, spring + (tip - spring) * math.sin(t * math.pi / 2) ** 1.12) for t in (i_ / 16 for i_ in range(1, 17))]
            return side(-1) + side(1)[::-1]
        outer_, inner_ = pointed(13.2, -9.6, -34.0, -61.0), pointed(10.4, -9.6, -33.0, -56.5)
        P.bright(P.dline(outer_), 0.85); P.bright(P.dline(inner_), 0.40, 0.85)
        opening = P.inside(inner_)
        sv = -33.0; rs_ = np.hypot(P.U, P.V - sv)
        for k in range(24):                                                # its rays, long and short by turns
            a_ = 2 * math.pi * k / 24; r1 = 21.0 if k % 2 == 0 else 12.5
            ray = P.aa(P.dseg((7.0 * math.sin(a_), sv - 7.0 * math.cos(a_)), (r1 * math.sin(a_), sv - r1 * math.cos(a_))), 0.5 if k % 2 == 0 else 0.36)
            P.lit = np.where(opening, np.maximum(P.lit, 0.9 * ray), P.lit)
        P.bright(rs_, 5.2)
        P.bright(P.dseg((-13.6, -9.4), (13.6, -9.4)), 0.7)
    etched_plate("grave", cx, bot + 7.0, arch(1.0, 0), P, raised="lit", lift=1.0)
    volutes(bot, -1, 71.6)
if PART == "base" and KIND == "panel":
    # Each corner is its own thing.
    # Top right: a loop, as at the corners of the bar's pip frame: a round rod ringed over the rail's corner, a leaf off it along each rail
    lx, lz = W - OUTER - RW + 2.0, OUTER + RW - 2.0
    STR.add([(lx + 7.0 * math.cos(a), lz + 7.0 * math.sin(a)) for a in (2 * math.pi * k / 48 for k in range(49))], 3.0, 3.0, 1.5)
    leafy((lx - 8.0, lz - 5.5), (lx - 15.0, lz - 7.5), (lx - 23.0, lz - 5.5)); leafy((lx + 5.5, lz + 8.0), (lx + 7.5, lz + 15.0), (lx + 5.5, lz + 23.0))
    # Bottom left: a bud in the corner, and a vine growing out of it along the whole bottom rail to the break, where it
    # is torn off with the rail. It is never the same twice: its waves lengthen and shorten and deepen, and what it
    # throws into the panel changes along the way: a leaf, a pair of leaves, a curled tendril, a small bud. A shorter
    # shoot runs up the left rail.
    bx, bz = MID + 2.0, H - MID - 2.0
    BOSSES.append((bx + 0.5, bz - 0.5, 6.4, 6.4))
    vr = random.Random(11)
    x_end = W - 162.0                                                 # where the old torn piece takes over
    run, ph, x, crests = [], 0.0, bx + 6.0, []
    while x < x_end:
        t = (x - bx - 6.0)
        lam = 40.0 + 14.0 * mn.noise(Vector((t * 0.012, 2.3, 0.0))) + 6.0 * math.sin(t * 0.021)
        amp = (2.5 + 1.1 * mn.noise(Vector((t * 0.017, 9.1, 0.0)))) * min(1.0, t / 10.0) * min(1.0, (x_end - x) / 14.0)
        prev = math.sin(ph); ph += 2 * math.pi * 1.5 / lam; cur = math.sin(ph)
        zz = bz + 1.6 + amp * cur
        if prev > cur and prev > 0.985 and (not crests or x - crests[-1][0] > 18):      # just past a crest on the outer side: nothing grows there
            pass
        if prev < cur and prev < -0.985 and (not crests or x - crests[-1][0] > 18):     # just past a crest on the panel's side: something grows
            crests.append((x, zz))
        run.append((x, zz)); x += 1.5
    run.append((x_end, bz))
    STR.add(run, 2.6, 1.8, 1.0)
    for n, (cx_, cz_) in enumerate(crests):
        kind = ("leaf", "pair", "tendril", "leaf", "bud", "leaf", "tendril", "pair")[n % 8] if n else "leaf"
        ln, lean = vr.uniform(7.5, 12.0), vr.choice((1, 1, -1))
        if kind in ("leaf", "pair"):
            leafy((cx_ - 1.5 * lean, cz_ + 0.6), (cx_ + 3.0 * lean, cz_ - ln * 0.75), (cx_ + ln * 0.9 * lean, cz_ - ln), vr.uniform(2.2, 3.0))
        if kind == "pair":
            leafy((cx_ + 1.0 * lean, cz_ + 0.6), (cx_ - 3.5 * lean, cz_ - ln * 0.5), (cx_ - ln * 0.8 * lean, cz_ - ln * 0.62), 2.0)
        if kind == "tendril":
            cc = (cx_ + 3.2 * lean, cz_ - 6.5)
            P = [(cx_, cz_)] + [(cc[0] + r * math.cos(a), cc[1] + r * math.sin(a)) for r, a in ((3.4 * (0.36 ** (k / 16)), math.pi * (1 if lean > 0 else 0) - lean * (0.3 + 1.75 * math.pi * k / 16)) for k in range(17))]
            STR.add(dense(P, 3), 1.7, 1.1, 1.0)
        if kind == "bud":
            STR.add([(cx_, cz_), (cx_ + 0.8 * lean, cz_ - 5.0)], 1.5, 1.3, 1.0); BOSSES.append((cx_ + 1.0 * lean, cz_ - 8.4, 3.0, 4.2))
    up = [(bx - 2.0 - 2.4 * math.sin(2 * math.pi * t / 30.0) * min(1.0, t / 8.0), bz - 6.0 - t) for t in (44.0 * k / 30 for k in range(31))]
    # ...and it does not climb the rail because it ends there: the shoot ends in a flower set right on the rail, a big open bloom
    # embossed the way flowers are on parade armour (reference: an embossed copper breastplate): six broad petals round
    # a domed heart, every petal creased down its middle, three lying over the other three; lance leaves on the stem.
    fx, fz, FR = MID + 6.5, bz - 62.0, 13.5                            # the bloom's heart: on the rail, set toward the panel so it spills onto the stone and not off the outside; its radius
    # the shoot leaves its wave in one easy curve and runs up into the bloom between its two lowest petals, swelling
    # into a little cup where it meets the heart
    stem = cubic(up[-1], (up[-1][0] - 0.5, up[-1][1] - 6.0), (fx - 1.5, fz + FR + 3.0), (fx, fz + 4.5), 14)
    STR.add(up, 2.4, 2.4, 1.0); STR.add(stem, 2.4, 4.4, 1.0)
    leafy((bx + 0.4, bz - 26.0), (bx + 7.0, bz - 30.0), (bx + 9.0, bz - 37.0), 2.2)

    def lance(p0, p1, p2, w):                                           # a leaf: pointed both ends, widest before its middle
        P = [((1 - t) ** 2 * p0[0] + 2 * t * (1 - t) * p1[0] + t * t * p2[0], (1 - t) ** 2 * p0[1] + 2 * t * (1 - t) * p1[1] + t * t * p2[1]) for t in (k / 16 for k in range(17))]
        STR.blade(P, [max(0.5, w * math.sin(math.pi * (k / 16) ** 0.8) ** 0.75) for k in range(17)], 1.0, 0.42, 0.4)
    lance(stem[2], (stem[2][0] + 9.5, stem[2][1] + 1.5), (stem[2][0] + 19.0, stem[2][1] - 5.0), 5.2)      # one leaf off the stem, into the panel
    for k in range(6):
        ang = math.radians(-60 + 60 * k + (4, -5, 3, -3, 5, -4)[k])           # turned so a gap, not a petal, faces down the stem; ln = FR * (1.0, 0.93, 1.03, 0.96, 1.0, 0.92)[k]
        P = [(fx + (2.2 + (ln - 2.2) * t) * math.cos(ang), fz + (2.2 + (ln - 2.2) * t) * math.sin(ang)) for t in (i / 14 for i in range(15))]
        Wd = [9.6 * (0.30 + 0.70 * math.sin(math.pi * min(1.0, (i / 14) / 0.72) / 2) ** 1.2) * (1.0 if i < 12 else (1.0, 0.86, 0.6)[i - 12]) for i in range(15)]
        STR.blade(P, Wd, 1.45 if k % 2 == 0 else 1.0, 0.30, 0.5)
    ROUNDS.append((fx, fz, 3.9, 1.9, 1.9))                              # its heart: a dome, ringed
    # the vine's end at the break, torn off with the rail, and its last tendril
    vx, vz = W - 162.0, H - MID - 2.0
    V = cubic((0, 0), (14, -10), (26, 4), (40, -4))[:-1] + cubic((40, -4), (52, -11), (60, -2), (70, -6))
    T = cubic((26, -1), (28, -12), (36, -14), (37, -9))[:-1] + cubic((37, -9), (37, -6), (33, -6), (33, -8), 8)
    STR.add([(vx + p, vz + q) for p, q in V], 1.8, 1.5); STR.add([(vx + p, vz + q) for p, q in T], 1.5, 0.9)
    # the boss in the middle of the top rail: a diamond, like the bar's pips, with a leaf running out along the rail each side
    BOSSES.append((W / 2, MID, 11.0, 6.6))
    for sgn in (-1, 1):
        leafy((W / 2 + sgn * 11.5, MID), (W / 2 + sgn * 20.0, MID - 1.2), (W / 2 + sgn * 30.0, MID), 3.2, 1.3)
if PART == "boss":             # the same boss, upright, for the left rail
    BOSSES.append((MID, ZC, 6.6, 11.0))
    for sgn in (-1, 1):
        leafy((MID, ZC + sgn * 11.5), (MID - 1.2, ZC + sgn * 20.0), (MID, ZC + sgn * 30.0), 3.2, 1.3)
RUNES = {"algiz": [((0, -7.0), (0, 7.0)), ((0, 1.0), (-4.2, -5.6)), ((0, 1.0), (4.2, -5.6))],
         "othala": [((0, -7.2), (4.0, -2.4)), ((4.0, -2.4), (0, 2.4)), ((0, 2.4), (-4.0, -2.4)), ((-4.0, -2.4), (0, -7.2)), ((0, 2.4), (-3.8, 7.2)), ((0, 2.4), (3.8, 7.2))],
         "tiwaz": [((0, -7.0), (0, 7.0)), ((0, -7.0), (-4.2, -2.2)), ((0, -7.0), (4.2, -2.2))]}
if PART in RUNES:              # a tablet with another rune, for trying on the left rail
    TABLETS.append((MID, ZC, 6.4, 11.5, RUNES[PART]))
if PART == "clasp":            # the drawn rim's clasp, in the round: two S-scrolls, one up, one down, round a boss on the rail
    for sgn in (1, -1):
        S_ = cubic((0, -2), (9, -2), (12, -9), (7, -14))[:-1] + cubic((7, -14), (3, -18), (0, -24), (5, -28))[:-1] + cubic((5, -28), (8, -30), (11, -27), (9, -25), 10)
        STR.add([(MID + 1 + a_, ZC + sgn * b_) for a_, b_ in S_], 2.4, 1.8, 1.2)
    ROUNDS.append((MID + 3.0, ZC, 3.3, 1.2, 1.7))
if PART == "rune":             # for the right rail: a small tablet with a rune cut in it, as on the bands that float by the bar
    TABLETS.append((MID, ZC, 6.4, 11.5, [((0, -7.0), (0, 7.0)), ((0, 1.0), (-4.2, -5.6)), ((0, 1.0), (4.2, -5.6))]))


# The piece in the middle of the panel's bottom rail that the day theme's bolt strikes (Spear.qml), centred on (100, ZC), the rail running
# across it. seat-boss: the top rail's boss again, a little larger, hollowed for a garnet; seat-rune: a tablet with the day rune, not used. SEAT_GLOW(x, zd): what of it glows when struck, 0..1 (written beside the picture as <name>-g).
SEAT_GLOW = None
if PART.startswith("seat-"):
    for sgn in (-1, 1):
        leafy((100 + sgn * 11.0, ZC), (100 + sgn * 22.0, ZC - 1.4), (100 + sgn * 34.0, ZC), 3.6, 1.3)
if PART == "seat-boss":
    def _dq(x, zd): return abs(x - 100) / 12.8 + abs(zd - ZC) / 9.2
    def _boss(x, zd):
        q = _dq(x, zd)
        if q >= 1: return 0.0
        pit = 1 - smooth((q - 0.60) / 0.07); lip = math.exp(-((q - 0.72) / 0.055) ** 2)         # a recess for the garnet (design/gold/seat.py), and a rolled lip round it
        return 1.7 + 1.9 * (1 - q) ** 0.5 + 0.45 * lip - 1.9 * pit, 0.95 * pit
    SHAPES.append((_boss, 0))
if PART == "seat-rune":
    _st = [((-5.6, -5.4), (-5.6, 5.4)), ((5.6, -5.4), (5.6, 5.4)), ((-5.6, -5.4), (5.6, 5.4)), ((-5.6, 5.4), (5.6, -5.4))]
    TABLETS.append((100, ZC, 13.0, 10.0, _st))
    def SEAT_GLOW(x, zd):
        d = 9.0
        for (ax, az), (bx, bz) in _st:
            t = max(0.0, min(1.0, ((x - 100 - ax) * (bx - ax) + (zd - ZC - az) * (bz - az)) / ((bx - ax) ** 2 + (bz - az) ** 2)))
            d = min(d, math.hypot(x - 100 - ax - t * (bx - ax), zd - ZC - az - t * (bz - az)))
        return math.exp(-(d / 0.85) ** 2)


def tablet(dx, dz, a, b, strokes):
    qx, qz = abs(dx) - (a - 3.0), abs(dz) - (b - 3.0)
    sd = math.hypot(max(qx, 0.0), max(qz, 0.0)) + min(max(qx, qz), 0.0) - 3.0
    if sd >= 0:
        return None
    h = 1.5 + 1.0 * min(1.0, -sd / 2.2) ** 0.5
    cut = 0.0
    for (x0, z0), (x1, z1) in strokes:
        ex, ez = x1 - x0, z1 - z0
        t = max(0.0, min(1.0, ((dx - x0) * ex + (dz - z0) * ez) / (ex * ex + ez * ez)))
        cut = max(cut, math.exp(-(math.hypot(dx - x0 - t * ex, dz - z0 - t * ez) / 0.6) ** 2))
    return h - 0.8 * cut, 99.0, 0, 0.9 * cut


# Corner plates. Each is a cushioned plate in the corner with a concave inner edge, chased like the bar's plates: a
# stem comes in along one rail, sweeps into the plate and winds up into a scroll that fills it; a leaf runs out along
# the other rail. In (u, v): u along the top or bottom rail from the corner, v along the side rail.
# (side of the square it fills, how far beyond that square the concave edge's centre is, the chasing)
def _plate(g, k, half, own):
    """half: curves on the top rail's side of the diagonal, mirrored across it; own: curves on the diagonal itself"""
    return g, k, math.hypot(k, g + k - RW), _segs(half + [[(v, u, w) for u, v, w in c] for c in half] + own)


# The top-left plate is symmetrical about its diagonal: a stem comes in along each rail and winds up into a scroll, the
# two scrolls facing each other across the diagonal as the pairs on the bar's plates do; a leaf under each stem; on
# the diagonal a bud in the outer corner and another between the scrolls.
PLATES = {"tl": _plate(44.0, 18.0,
                       [_arc((40.0, 6.6), (31.0, 5.4), (23.6, 10.2), 0.5, 1.0)[:-1] + _wind((23.6, 10.2), (18.5, 10.6), 2.25, 1.0, 1),
                        _leaf((27.0, 10.2), (31.0, 11.4), (35.0, 10.0), 0.65)],
                       [_leaf((5.9, 5.9), (8.6, 8.6), (11.6, 11.6), 1.2), _leaf((14.6, 14.6), (16.6, 16.6), (18.4, 18.4), 0.9)])}
if KIND in ("search", "window", "lock"):      # window: a plain rail with the corner plate at both top corners (a window frame)
    PLATES["tr"] = PLATES["tl"]
if KIND == "lock":
    PLATES["bl"] = PLATES["br"] = PLATES["tl"]
if KIND == "field":                           # a plain rail and nothing else: the border of the lock screen's password box
    PLATES = {}
GB = 9.0                       # the plates' outer corner radius


def guard(u, v, plate):
    """A corner plate at (u, v): (height, edge distance, material, darkened ground), or None off it."""
    g, k, R, segs = plate
    for (a0, a1, b0, b1) in ((g - 1.8, g + 2.0, 0.4, 11.8), (0.4, 11.8, g - 1.8, g + 2.0)):          # a ferrule across the rail at each end
        if a0 <= u <= a1 and b0 <= v <= b1:
            ed = min(u - a0, a1 - u, v - b0, b1 - v); across = (u - g - 0.1) if a0 > 20 else (v - g - 0.1)
            return 2.0 * min(1.0, ed / 0.7) ** 0.5 + 0.15 - 0.45 * math.exp(-(across / 0.4) ** 2), ed, 0, 0.0
    if not (0 <= u <= g and 0 <= v <= g):
        return None
    ein = math.hypot(u - g - k, v - g - k) - R
    do = GB - math.hypot(u - GB, v - GB) if (u < GB and v < GB) else min(u, v)
    if ein <= 0 or do <= 0:
        return None
    h = 0.95 - hammer(u, v + 40.0) * 0.12                              # a polished piece: hardly a hammer mark on it
    h += bead(do, 2.8, 0.9) + bead(ein, 3.0, 1.05)                    # the rolled outer edge; a round bead on the concave one
    h += 0.6 * smooth(min(do, ein) / 8.0)                             # cushioned: it swells toward its middle
    field = smooth((do - 4.3) / 0.5) * smooth((ein - 4.5) / 0.5)      # inside the two beads the ground is sunk, with a crisp step...
    rel = chase(u, v, segs) * smooth((do - 3.4) / 0.6) * smooth((ein - 3.6) / 0.6)
    h += -0.5 * field * (1 - smooth(rel / 0.3)) + 1.6 * rel           # ...and the chasing stands up out of it
    return h, 99.0, 0, 0.0


def rail(x, zd, dout, e):        # the rail's section: a round outer bead, a groove, a lightly hammered band, a finer inner bead
    h = -hammer(x, zd) * 0.35 * smooth((min(dout, e) - 3.0) / 1.5)
    h += bead(dout, 2.8, 1.3) + bead(e, 2.0, 0.85)
    return h - 0.5 * math.exp(-((dout - 3.3) / 0.45) ** 2) - 0.35 * math.exp(-((e - 2.45) / 0.4) ** 2)


class Warp:
    """A length of rail torn loose and warped, as sheet metal is by a blast: not one tidy bend. Along its length it
    wanders, twists about its own axis (seen from above it narrows as it turns edge-on, then shows its duller
    underside), is crushed flat so its beads die away and it spreads a little wider, lifts, and thins to a ragged tip.
    keys: (t, x, zd, twist in degrees, flatness 0..1, lift) at points along it; lo..hi: which part of the rail's
    section it is (0..RW across, from the outer edge), so a rail can tear lengthwise into tongues that go separate ways."""
    def __init__(self, keys, lo=0.0, hi=RW, seed=1.0):
        self.lo, self.hi, self.seed = lo, hi, seed
        P = []
        for k in range(len(keys) - 1):                                   # Catmull-Rom through the keys, so the path has no corners
            k0, k1, k2, k3 = keys[max(k - 1, 0)], keys[k], keys[k + 1], keys[min(k + 2, len(keys) - 1)]
            for i in range(12):
                u = i / 12
                cr = lambda a, b, c, d: 0.5 * ((2 * b) + (-a + c) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (-a + 3 * b - 3 * c + d) * u ** 3)
                P.append(tuple(cr(k0[m], k1[m], k2[m], k3[m]) for m in range(6)))
        P.append(tuple(keys[-1])); self.P = P
        self.box = (min(p[1] for p in P) - 9, max(p[1] for p in P) + 9, min(p[2] for p in P) - 9, max(p[2] for p in P) + 9)

    def at(self, x, zd):
        if not (self.box[0] < x < self.box[1] and self.box[2] < zd < self.box[3]):
            return None
        best = None
        for a, b in zip(self.P, self.P[1:]):
            dx, dz = b[1] - a[1], b[2] - a[2]; ln = math.hypot(dx, dz) + 1e-9
            u = max(0.0, min(1.0, ((x - a[1]) * dx + (zd - a[2]) * dz) / (ln * ln)))
            q = ((x - a[1]) * dz - (zd - a[2]) * dx) / ln                # signed distance across; positive = the outer-edge side
            d = math.hypot(x - a[1] - u * dx, zd - a[2] - u * dz)
            t, tw, fl, lift = (a[m] + (b[m] - a[m]) * u for m in (0, 3, 4, 5))
            full = (self.hi - self.lo) * (1 + 0.28 * fl)                 # crushed flat it spreads
            c, sn = math.cos(math.radians(tw)), math.sin(math.radians(tw))
            hw = 0.5 * full * abs(c) + 0.55 * abs(sn)                    # turned edge-on, only its thickness shows
            hw *= (1 - 0.30 * t * t) * (1 + 0.07 * t * mn.noise(Vector((t * 9.0, self.seed, 0.0))))      # it thins toward the tip; at its root it is the rail exactly
            if d > hw + 0.6 or abs(q) > hw or hw < 0.35:
                continue
            across = q / hw                                              # -1..1
            sec = self.lo + (self.hi - self.lo) * (0.5 - 0.5 * across * (1 if c >= 0 else -1))      # where in the rail's section
            # the torn end: not square. It tore furthest back along the groove beside the outer bead, leaving the bead
            # standing as the longer point and the band as a shorter, blunter one
            end = 1.0 - 0.30 * math.exp(-((sec - 3.4) / 1.1) ** 2) - (0.16 if sec > 3.4 else 0.0) + 0.035 * mn.noise(Vector((sec * 1.9, self.seed, 4.0)))
            if t > end or (u >= 1.0 and b is self.P[-1]) or (u <= 0.0 and a is self.P[0] and t <= 0.0 and d > 0.05 and ((x - a[1]) * dx + (zd - a[2]) * dz) < 0):
                continue
            prof = rail(x, zd, sec, RW - sec)
            if c >= 0:
                h = lift + prof * (1 - fl) + 0.3 * fl + across * hw * sn * 0.9
                dark = 0.0
            else:                                                        # its underside: the beads show as hollows, and it is dull
                h = lift - 0.45 * prof * (1 - fl) + 0.3 + across * hw * sn * 0.9
                dark = 0.45
            if best is None or h > best[0]:
                best = (h, min(hw - abs(q), 2.0), 0, dark)
        return best


# The break, bottom right. The corner was blasted away. Each rail runs sound up to the gap in the stone, and what is
# left of it beyond is a short warped stub, as the drawn rim had, but warped the way thin metal warps.
#        t     x            zd           twist  flat  lift
RB = W - MID; BB = H - MID
WARPS = [] if PART != "base" or KIND != "panel" else [
    # The right rail runs sound to where the stone under it is gone; the stub left hanging over the gap sags outward in
    # one simple sweep, twisting, crushed flatter and lifted as it goes, and its tip kicks back in. (The same recipe as
    # the bottom rail's stub: a more involved bend here did not read.)
    Warp([(0.00, RB, H - 62.0, 0, 0.0, 0.0), (0.30, RB + 0.5, H - 56.0, -6, 0.15, 0.3), (0.60, RB + 2.4, H - 50.0, -20, 0.50, 1.0),
          (0.85, RB + 4.2, H - 45.5, -34, 0.80, 1.6), (1.00, RB + 3.6, H - 43.0, -46, 0.90, 2.0)], 0.0, RW, 3.0),
    # The bottom rail likewise: its stub sags down and out, twisting the other way, and its tip kicks back up.
    Warp([(0.00, W - 76.0, BB, 0, 0.0, 0.0), (0.30, W - 70.0, BB + 0.5, -6, 0.15, 0.3), (0.60, W - 64.0, BB + 2.4, -20, 0.50, 1.0),
          (0.85, W - 59.5, BB + 4.2, -34, 0.80, 1.6), (1.00, W - 57.0, BB + 3.6, -46, 0.90, 2.0)], 0.0, RW, 7.0)]


def rim(x, zd):
    """(height toward the camera, distance in from the nearest edge, material, darkened ground) at image (x, zd), or None."""
    best = None
    for bx, bz, ba, bb in BOSSES:
        hb = lozenge(x - bx, zd - bz, ba, bb)
        if hb > 0:
            best = (hb, 99.0, 0, 0.0)
    for rx_, rz_, rr_, rb_, rh_ in ROUNDS:
        dd = math.hypot(x - rx_, zd - rz_)
        if dd < rr_:
            best = (rb_ + rh_ * math.sqrt(1 - (dd / rr_) ** 2) - 0.35 * math.exp(-((dd - rr_ * 0.62) / 0.4) ** 2), 99.0, 0, 0.0)
    for fn_, mat_ in SHAPES:
        hs_ = fn_(x, zd); dk_ = 0.0
        if isinstance(hs_, tuple):                                       # a shape may say how dark its ground is, too
            hs_, dk_ = hs_
        if hs_ > 0 and (best is None or hs_ > best[0]):
            best = (hs_, 99.0, mat_, dk_)
    for tx, tz, ta, tb, strokes in TABLETS:
        best = tablet(x - tx, zd - tz, ta, tb, strokes) or best
    if PART == "base":
        g = None
        for key, plate in PLATES.items():
            u = x - GX if key[1] == "l" else W - GX - x
            v = zd - GX if key[0] == "t" else H - GX - zd
            g = g or guard(u, v, plate)
        if g is not None:
            best = g if best is None or g[0] > best[0] else best
        else:
            hx, hz = (W - 2 * OUTER) / 2, (H - 2 * OUTER) / 2
            qx, qz = abs(x - W / 2) - (hx - RO), abs(zd - H / 2) - (hz - RO)
            dout = RO - (math.hypot(max(qx, 0.0), max(qz, 0.0)) + min(max(qx, qz), 0.0))
            along = x if qz > qx else zd
            e = RW - dout
            gone = KIND == "panel" and ((x > W - 40.0 and zd > H - 62.0) or (zd > H - 40.0 and x > W - 76.0))     # past here the rails are the warped ends below
            if dout > 0 and e > 0 and best is None and not gone:
                best = (rail(x, zd, dout, e), min(dout, e), 0, 0.0)
    for w_ in WARPS:
        r_ = w_.at(x, zd)
        if r_ is not None and (best is None or r_[0] > best[0]):
            best = r_
    hs = STR.height(x, zd)
    if hs > 0 and (best is None or hs > best[0]):
        best = (hs, 99.0 if best is not None else 1.0, 0, 0.0)
    if best is not None and best[2] == 0:
        for ox0, ox1, oz0, oz1, om in OVERLAYS:
            if ox0 < x < ox1 and oz0 < zd < oz1:
                best = (best[0], best[1], om, best[3])
    return best


def build(step=1 / float(os.environ.get("RIM_FINE", "3"))):
    verts, edist, mats, dark, index, faces = [], [], [], [], {}, []
    if PART == "base":
        x0, x1, z0, z1 = 0.0, W, 0.0, H
    else:
        x0, x1, z0, z1 = MID - 12, MID + 24, ZC - 36, ZC + 36
        if PART.startswith("seat-"):
            x0, x1, z0, z1 = 64.0, 136.0, ZC - 28, ZC + 28
    band = 82.0 if KIND == "lock" else 62.0
    for j in range(int(z0 / step), int(z1 / step) + 1):
        zd = j * step
        full = PART != "base" or zd < band or zd > H - 116.0
        side = (116.0 if abs(zd - H / 2) < 46.0 else 32.0 if abs(zd - H / 2) < 135.0 else 26.0) if KIND == "lock" else 26.0      # the side plates, and the curls beside them, stand wider than the rail
        cols = range(int(x0 / step), int(x1 / step) + 1) if full else list(range(int(2 / step), int(side / step))) + list(range(int((W - side) / step), int((W - 2) / step)))
        for i in cols:
            r = rim(i * step, zd)
            if r is not None:
                index[(i, j)] = len(verts); verts.append(Vector((i * step, -25.0 - r[0], -zd)))
                edist.append(r[1] if r[1] < 5.2 else 99.0); mats.append(r[2]); dark.append(r[3])
    for (i, j), a in index.items():
        b, c, d = index.get((i + 1, j)), index.get((i + 1, j + 1)), index.get((i, j + 1))
        if b is not None and c is not None and d is not None:
            faces.append((a, d, c, b))
    if faces:
        me = bpy.data.meshes.new("rim"); me.from_pydata(verts, [], faces); me.update()
        me.attributes.new("edgedist", "FLOAT", "POINT").data.foreach_set("value", edist)
        me.attributes.new("ground", "FLOAT", "POINT").data.foreach_set("value", dark)
        me.materials.append(STEEL); me.materials.append(ENAMEL); [me.materials.append(m_) for m_ in ETCHES]
        for p in me.polygons:
            p.use_smooth = True
            m0 = mats[p.vertices[0]]
            if m0 >= 3 and all(mats[vi] == m0 for vi in p.vertices):
                p.material_index = m0 - 1
            elif all(mats[vi] == 1 for vi in p.vertices):
                p.material_index = 1
        ob = bpy.data.objects.new("rim", me); bpy.context.collection.objects.link(ob)
        sol = ob.modifiers.new("thick", "SOLIDIFY"); sol.thickness = 2.2; sol.offset = 1.0
    for x, zd, r, base in RIVETS:                                       # domed rivet heads
        bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=14, radius=1.0, location=(x, -25.0 - base, -zd))
        rv = bpy.context.active_object; rv.scale = (r, r * 0.62, r)
        rv.data.attributes.new("edgedist", "FLOAT", "POINT").data.foreach_set("value", [99.0] * len(rv.data.vertices))
        for pol in rv.data.polygons:
            pol.use_smooth = True
        rv.data.materials.append(STEEL)


build()

# ------------------------------------------------------------------ light + camera: the bar's, moved far off so the whole rim is lit alike
world = bpy.data.worlds.new("w"); sc.world = world; world.use_nodes = True
bg = world.node_tree.nodes.get("Background") or world.node_tree.nodes.new("ShaderNodeBackground")
bg.inputs["Color"].default_value = (0.006, 0.009, 0.016, 1)
wo = world.node_tree.nodes.get("World Output") or world.node_tree.nodes.new("ShaderNodeOutputWorld")
world.node_tree.links.new(bg.outputs["Background"], wo.inputs["Surface"])
STUDIO = float(os.environ.get("RIM_STUDIO", "1.3" if KIND == "lock" else "0"))
if STUDIO > 0 and PASS == "lit":
    # One room for the whole frame to stand in, so that every piece reflects the same surroundings: dark, with one
    # long soft box of light in front of the work and a little up and to the left of it (a polished face shows it as a
    # slanting bar), a dim glow beyond the box on that side, and nothing on the other. The camera does not see the room.
    wn, wl = world.node_tree.nodes, world.node_tree.links
    w_tc = wn.new("ShaderNodeTexCoord"); w_sx = wn.new("ShaderNodeSeparateXYZ"); wl.new(w_tc.outputs["Generated"], w_sx.inputs[0])
    w_d1 = wn.new("ShaderNodeMath"); w_d1.operation = "SUBTRACT"; wl.new(w_sx.outputs["Z"], w_d1.inputs[0]); wl.new(w_sx.outputs["X"], w_d1.inputs[1])
    w_d2 = wn.new("ShaderNodeMath"); w_d2.operation = "MULTIPLY_ADD"; w_d2.inputs[1].default_value = 1.8; w_d2.inputs[2].default_value = 0.5; wl.new(w_d1.outputs[0], w_d2.inputs[0])
    w_rp = wn.new("ShaderNodeValToRGB"); w_el = w_rp.color_ramp.elements
    w_stops = [(0.00, 0.03), (0.40, 0.13), (0.56, 0.26), (0.60, 1.00), (0.76, 0.86), (0.80, 0.24), (1.00, float(os.environ.get("RIM_STUDIO_SIDE", "0.30")))]
    w_el[0].position, w_el[0].color = w_stops[0][0], (w_stops[0][1],) * 3 + (1,); w_el[1].position, w_el[1].color = w_stops[-1][0], (w_stops[-1][1],) * 3 + (1,)
    for pos_, v_ in w_stops[1:-1]:
        e_ = w_el.new(pos_); e_.color = (v_,) * 3 + (1,)
    wl.new(w_d2.outputs[0], w_rp.inputs["Fac"])
    w_tn = wn.new("ShaderNodeMixRGB"); w_tn.blend_type = "MULTIPLY"; w_tn.inputs[0].default_value = 1.0; w_tn.inputs[2].default_value = (0.80, 0.88, 1.0, 1)
    wl.new(w_rp.outputs["Color"], w_tn.inputs[1]); wl.new(w_tn.outputs[0], bg.inputs["Color"]); bg.inputs["Strength"].default_value = STUDIO
E = float(os.environ.get("ARMOUR_EXPOSURE", "1.0")) * (float(os.environ.get("RIM_LAMPS", "0.8")) if STUDIO > 0 else 1.0)      # the lamps are turned down a little when the room adds its own light
if PASS == "lit":
    sun_d = bpy.data.lights.new("sun", "SUN"); sun_d.energy = 6.0 * E; sun_d.angle = math.radians(4); sun_d.color = (0.72, 0.87, 1.0)
    sun = bpy.data.objects.new("sun", sun_d)
    sun.rotation_euler = Vector((0.62, 0.57, -0.54)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(sun)
    K = 7.0                                                              # how much farther off (and larger) than the bar's lights
    CEN = Vector((W / 2, 0.0, -H / 2))


    def strip(name, off, size, energy, color):                           # off = where the bar's light is from the bar's own middle (0, 0, -22)
        w = 540 + size[0]
        ld = bpy.data.lights.new(name, "AREA"); ld.shape = "RECTANGLE"; ld.size, ld.size_y = w * K, size[1] * K
        ld.energy = energy * w / size[0] * K * K; ld.color = color
        lo = bpy.data.objects.new(name, ld); lo.location = CEN + K * Vector((off[0], off[1], off[2] + 22.0))
        lo.rotation_euler = (Vector((0, 0, -22)) - Vector((0, off[1], off[2]))).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(lo)


    strip("sky", (-270, -640, 215), (210, 150), 0.42e6 * E, (0.78, 0.88, 1.0))
    strip("low", (200, -640, -120), (260, 160), 0.22e6 * E, (0.40, 0.58, 0.75))
    strip("fill", (120, -260, -160), (260, 160), 0.15e5 * E, (0.30, 0.50, 0.62))
if PASS == "flat":             # one very broad light straight on, and a bright surround: form without a direction
    bg.inputs["Color"].default_value = (0.10, 0.12, 0.15, 1)
    fd = bpy.data.lights.new("front", "AREA"); fd.shape = "DISK"; fd.size = 9000.0; fd.energy = float(os.environ.get("RIM_FLAT", "1.2e8")) * E; fd.color = (0.80, 0.90, 1.0)
    fo = bpy.data.objects.new("front", fd); fo.location = (W / 2, -5000.0, -H / 2); fo.rotation_euler = (math.radians(90), 0, 0); sc.collection.objects.link(fo)

# what the image shows: the whole rim, or a box round a loose part (x0, x1, zd0, zd1)
BOX = {"base": (0.0, W, 0.0, H), "boss": (MID - 9, MID + 9, ZC - 32, ZC + 32), "rune": (MID - 9, MID + 9, ZC - 14, ZC + 14), "othala": (MID - 9, MID + 9, ZC - 14, ZC + 14),
       "tiwaz": (MID - 9, MID + 9, ZC - 14, ZC + 14), "clasp": (MID - 7, MID + 21, ZC - 34, ZC + 34)}.get(PART, (64.0, 136.0, ZC - 28, ZC + 28))
cam_d = bpy.data.cameras.new("cam"); cam_d.type = "ORTHO"; cam_d.ortho_scale = max(BOX[1] - BOX[0], BOX[3] - BOX[2]); cam_d.clip_end = 30000
cam = bpy.data.objects.new("cam", cam_d); cam.location = ((BOX[0] + BOX[1]) / 2, -900, -(BOX[2] + BOX[3]) / 2)
cam.rotation_euler = (math.radians(90), 0, 0)
sc.collection.objects.link(cam); sc.camera = cam
sc.render.resolution_x, sc.render.resolution_y = int(round((BOX[1] - BOX[0]) * PPU)), int(round((BOX[3] - BOX[2]) * PPU))
sc.render.filepath = os.path.join(OUT, (("rim" if KIND == "panel" else "rim-" + KIND) if PART == "base" else "rim-%s" % PART) + {"flat": "", "data": "-n", "lit": "-lit"}[PASS] + ".png")
if os.environ.get("RIM_BLEND"):                                           # keep the whole scene as a project to open and look round
    bpy.ops.file.pack_all(); bpy.ops.wm.save_as_mainfile(filepath=os.environ["RIM_BLEND"])
bpy.ops.render.render(write_still=True)
if SEAT_GLOW and PASS == "flat":
    w_, h_ = sc.render.resolution_x, sc.render.resolution_y
    open(sc.render.filepath[:-4] + "-g.pgm", "wb").write(b"P5 %d %d 255\n" % (w_, h_) + bytes(int(255 * max(0.0, min(1.0, SEAT_GLOW(64 + (i + 0.5) / PPU, ZC - 28 + (j + 0.5) / PPU)))) for j in range(h_) for i in range(w_)))
print("WROTE", sc.render.filepath)
