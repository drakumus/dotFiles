"""ONE plate: the top shoulder plate, close up (Blender, headless). Plane-based version.

Run: ARMOUR_GPU=1 blender -b --factory-startup -P plate2.py -- <out_dir> [px_per_unit]

Shaped by judged comparisons with ~/Pictures/abyss.jpg (rotated, shoulder right):
  * face: a few broad planes -- a soft ridge from the point back to the rim, planes falling
    away above and below, a faint transverse break; shallow oval hammer dimples
  * outline: taut analytic bat-wing arcs (centre cusp at mid height), a few nicks only
  * edge: a wide flat-topped forged bevel with a crisp inner step and groove; same on the rim
  * wear: dark crud in the step and at the cusps, pitting near edges, shallow worn engraving
    confined to a band inboard of the bevel
  * light: a large cold source up-right that the upper plane mirrors (near-white bloom);
    the lower plane falls to near-black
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


def softabs(v, r):
    return math.sqrt(v * v + r * r) - r


BAR = os.environ.get("BAR") == "1"       # full bar: stone + this plate as the clock
LEFT = os.environ.get("BAR_LEFT") == "1"   # the short left piece: slate only
RING = BAR and not LEFT                    # v3 right piece: one plate, round end wrapping the stone, the time gem claw-set in it
CLAWS_ONLY = os.environ.get("BAR_CLAWS") == "1"   # render just the claws, to lay over the live crystal
CAP_R, GXL, GZ, GR = 32.0, 32.0, -26.0, 20.0             # round end radius; gem centre (plate-local x, z); crystal radius: the same 40px crystal, on the same line, as the rest of the bar


def lozd(x, z):                            # signed distance to the crystal's edge, plate-local x
    return math.hypot(x - GXL, z - GZ) - GR


# ------------------------------------------------------------------ outline
RIGHT_W = 494.0        # v4: the right piece ends here; the clock sits centred between the crystal's collar and the end rim
Z_TOP, Z_MID = (0.0 if RING else 2.0), (-26.0 if RING else -22.0)     # v4: 0..-52, centred on the crystals' line
S_LEN = 116.0
SAG, TOP_CUSP, BOT_CUSP = 13.0, (5.0, 12.0), ((-51.0 if RING else -45.5), 10.0)     # as deep as the stone
NICKS = [(-30.0, 1.0, 1.4), (-10.0, 0.8, 1.2), (-40.0, 0.6, 0.9), (-16.0, 0.5, 0.8)]        # (z, depth, half-width) on the leading bevel
NICKS_B = [(41.0, 0.8, 1.3), (83.0, 0.6, 1.0), (62.0, 0.5, 0.8)]                            # along the lower bevel


def nick(v, table):
    a = 0.0
    for c, dep, hw in table:
        d = abs(v - c) / hw
        if d < 1:
            a = max(a, dep * (1 - d * d) * (1 + 0.4 * mn.noise(Vector((v * 2.0, c, 0.0)))))
    return a


def lead(z):
    if RING:                                # a round end, concentric with the gem it carries
        return CAP_R - math.sqrt(max(0.0, CAP_R ** 2 - (z - GZ) ** 2)) + nick(z, NICKS)
    zb, xb = TOP_CUSP if z >= Z_MID else BOT_CUSP
    t = max(0.0, min(1.0, (z - Z_MID) / (zb - Z_MID)))
    return xb * t + SAG * math.sin(math.pi * t) ** 0.9 + nick(z, NICKS)


def z_bottom(s):
    return BOT_CUSP[0] - (1.0 if RING else 3.0) * math.sin(math.pi * s / S_LEN) + nick(s, NICKS_B)


# ------------------------------------------------------------------ surface
RIDGE_Z0, RIDGE_Z1 = Z_MID, Z_MID + 5.0            # the ridge climbs slightly toward the rim
X_BREAK = 62.0                                      # faint transverse break: four planes in all
DIMPLES = []
for _ in range(22):
    edge_bias = rnd.random() < 0.55
    sx = rnd.uniform(10, S_LEN - 12)
    zz = rnd.choice([rnd.uniform(-44, -36), rnd.uniform(-8, -1)]) if edge_bias else rnd.uniform(-40, -3)
    DIMPLES.append((sx + 12, zz, rnd.uniform(3.2, 5.8), rnd.uniform(2.4, 4.2), rnd.uniform(0, math.pi), rnd.uniform(0.05, 0.11)))


CELL = 3.0
CELLS = {}
for ci in range(-3, 80):
    for cj in range(-22, 3):
        a = rnd.uniform(0, 2 * math.pi); sl = rnd.uniform(0.012, 0.038)
        CELLS[(ci, cj)] = ((ci + rnd.uniform(0.1, 0.9)) * CELL, (cj + rnd.uniform(0.1, 0.9)) * CELL, math.cos(a) * sl, math.sin(a) * sl)


def hammer(x, z):
    """Planishing: small flat-ish facets, each tilted a few degrees, with tight soft creases between."""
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


def bead(d, w, h):                 # rounded forged bead
    return h * math.sqrt(max(0.0, 1 - ((d - w / 2) / (w / 2)) ** 2)) if 0 <= d < w else 0.0


def bevel(d, w, h, tilt=0.35, c_out=0.7, c_in=0.45):
    """Forged border: quick rise, wide flat top leaning inward, crisp inner step."""
    if d < 0 or d >= w:
        return 0.0
    top = h * (1 - tilt * d / w)
    return top * min(1.0, d / c_out, (w - d) / c_in)


# ------------------------------------------------------------------ the figuring round the clock (v8)
# The middle plate's work, on this one: the clock keeps a plain hammered tablet, and round it the ground is sunk a
# little and chased. At each end of the tablet a pair of scrolls face each other across the centre line; each one's
# tail sweeps round the tablet's corner and runs on along its top (or bottom) as a thin raised line to a bud at the
# middle. (The clock is 30 px tall, so there is only room for that one line above and below it.) Curves are in (|x - TCX|, |z - GZ|): every quarter gets the same.
FIG = os.environ.get("PLATE_FIGURE", "1") == "1"
TCX = 433.5 - (355.0 - 32.0)           # the clock's centre, plate-local (Dims.clockX)
TAB_X, TAB_Z, TAB_R = 40.0, 15.5, 6.0  # the tablet: half length, half height, corner radius
EYE = (46.4, 8.2)                      # a scroll's eye


def _arc(p0, p1, p2, w0, w1, n=30):
    return [((1 - i / n) ** 2 * p0[0] + 2 * (i / n) * (1 - i / n) * p1[0] + (i / n) ** 2 * p2[0],
             (1 - i / n) ** 2 * p0[1] + 2 * (i / n) * (1 - i / n) * p1[1] + (i / n) ** 2 * p2[1], w0 + (w1 - w0) * i / n) for i in range(n + 1)]


def _leaf(p0, p1, p2, fat, n=18):
    return [(x, z, 0.10 + fat * math.sin(math.pi * (i / n)) ** 0.8) for i, (x, z, _) in enumerate(_arc(p0, p1, p2, 0, 0, n))]


def _scroll():
    pts = [(6.5 + 32.5 * i / 30, 18.0, 0.3 + 0.45 * i / 30) for i in range(31)]            # the line along the tablet
    pts += _arc((39.0, 18.0), (51.2, 18.0), (50.8, 9.0), 0.75, 1.0)[1:]                     # round the corner
    r0 = math.hypot(50.8 - EYE[0], 9.0 - EYE[1]); t0 = math.atan2(9.0 - EYE[1], 50.8 - EYE[0])
    for i in range(1, 141):                                                                # and wound up
        t = 2.25 * math.pi * i / 140; r = r0 * math.exp(-0.29 * t)
        pts.append((EYE[0] + r * math.cos(t0 - t), EYE[1] + r * math.sin(t0 - t), 1.0 - 0.45 * i / 140))
    return pts


FCURVES = [_scroll(),
           _leaf((38.5, 17.8), (42.8, 15.8), (42.4, 11.6), 0.85),         # a leaf curling down between tablet and scroll
           _leaf((0.0, 18.0), (2.6, 18.0), (5.2, 18.0), 0.8),             # the bud at the middle of the line
           _leaf((43.4, 0.0), (47.0, 0.0), (50.6, 0.0), 1.15)]            # the bud between the two scrolls
FSEGS = {}
for _c in FCURVES:
    for _i in range(len(_c) - 1):
        for _b in range(int(min(_c[_i][0], _c[_i + 1][0]) // 4) - 1, int(max(_c[_i][0], _c[_i + 1][0]) // 4) + 2):
            FSEGS.setdefault(_b, []).append((_c[_i], _c[_i + 1]))


def figure(x, z, edge, d):
    """(height of the raised work, how far inside the chased ground 0..1); edge = distance in from the rims, d = from the crystal"""
    ax, az = abs(x - TCX), abs(z - GZ)
    qx, qz = ax - (TAB_X - TAB_R), az - (TAB_Z - TAB_R)
    sd = math.hypot(max(qx, 0.0), max(qz, 0.0)) + min(max(qx, qz), 0.0) - TAB_R
    zone = smooth((edge - 5.8) / 0.6) * smooth((d - 4.6) / 0.8) * smooth(sd / 0.6) * smooth((x - GXL - 12.0) / 4.0)
    if zone <= 0:
        return 0.0, 0.0
    best, bw = 99.0, 0.0
    for (x0, z0, w0), (x1, z1, w1) in FSEGS.get(int(ax // 4), ()):
        dx, dz = x1 - x0, z1 - z0
        t = max(0.0, min(1.0, ((ax - x0) * dx + (az - z0) * dz) / (dx * dx + dz * dz + 1e-9)))
        dd = math.hypot(ax - x0 - t * dx, az - z0 - t * dz)
        if dd < best:
            best, bw = dd, w0 + (w1 - w0) * t
    if best > 4.0:
        return 0.0, zone
    return 0.92 * min(1.0, 0.5 + 0.6 * bw) * math.exp(-(best / (0.42 + 0.46 * bw)) ** 2) * zone, zone


def surf(x, z, s, zb):
    ridge_z = RIDGE_Z0 + (RIDGE_Z1 - RIDGE_Z0) * smooth(s / S_LEN)
    dz = z - ridge_z
    if RING:                                                             # v4: a nearly flat face. Tilted planes mirrored the sky card
        y = -25.5 + 0.12 * (Z_TOP - z)                                   # and read as a light of their own above the plate. One plane, leaning
                                                                         # the way the old lower plane did, so it takes the same even mid tone
    else:
        y = -24.0 + (0.13 if dz > 0 else 0.18) * softabs(dz, 5.0)       # two planes off a soft ridge
        if dz < -12:
            y += 0.012 * (dz + 12) ** 2                                  # the lower plane rolls under
    dxb = x - X_BREAK
    if not RING:
        y += (0.07 - 0.015 * math.tanh(dz / 5.0)) * softabs(max(0.0, dxb), 4.0)   # rear planes turn away a little
    y += 0.0009 * min(0.0, x - 32.0) ** 2                                # the nose dips toward the point
    if RING:                                                             # a flat boss for the setting
        # No boss and no step: the steel swells gradually up to the crystal's collar, like metal raised from behind.
        # The rise starts well out on the face (about 30 px from the collar) and is still under way at the rim on the
        # left, top and bottom, so there it simply meets the rim raised.
        d = lozd(x, z); w = 1 - smooth((d - 2.6) / 30.0)
        y -= 1.5 * w * w
    y += hammer(x, z)
    eb, er = z - zb, S_LEN - s
    wv = 1 + 0.22 * mn.noise(Vector((z * 0.10, s * 0.10, 12.0)))          # the bead swells and thins
    pinch = 0.55 + 0.45 * min(1.0, abs(z - Z_MID) / 7.0)                  # ...and pinches at the point
    flat_l = 1 - 0.7 * min(1.0, nick(z, NICKS) * 1.4)
    flat_b = 1 - 0.7 * min(1.0, nick(s, NICKS_B) * 1.4)
    wl, wb, wr = 4.6 * wv * pinch, 4.2 * wv, 5.6 * wv
    if not RIM:
        er = 999.0
    et = (Z_TOP - z) if RING else 999.0                                   # v4: a rim along the top too, so the face is framed evenly
    if RING and FIG:
        rel, zone = figure(x, z, min(eb, et, er - 1.6), d)
        y += 0.42 * zone * (1 - smooth(rel / 0.3)) - rel                 # the ground is sunk a little and the work stands up out of it
    y -= max(bead(s, wl, 1.5 * flat_l), bead(eb, wb, 1.3 * flat_b), bead(er, wr, 1.6), bead(et, wb, 1.3))
    dg = min(abs(s - wl - 0.5), abs(eb - wb - 0.5), abs(er - wr - 0.5), abs(et - wb - 0.5))
    y += 0.55 * math.exp(-(dg / 0.5) ** 2)                                # deep groove where the bead meets the face
    if RING:
        if d < 0:
            y += 1.1 * min(1.0, -d / 0.6)                                # the seat
        else:
            y -= bead(d, 2.6, 1.25)                                      # a thin raised collar round the seat
            y += 0.4 * math.exp(-((d - 3.0) / 0.45) ** 2)
    return y


XOFF = 424.0 if BAR else 0.0
if RING:
    XOFF, S_LEN, X_BREAK = 355.0 - GXL, RIGHT_W - (355.0 - GXL), 62.0 + 424.0 - (355.0 - GXL)
YOFF, RIM = 0.0, True
GEMS = [34.0, 110.0] if LEFT else [51.0, 127.0, 203.0, 279.0]
GEM_Z, GEM_R = -26.0, 20.0


def finish(ob, thick, bevel_w=0.4):
    sol = ob.modifiers.new("thick", "SOLIDIFY"); sol.thickness = thick; sol.offset = 1.0
    bev = ob.modifiers.new("edge", "BEVEL"); bev.width = bevel_w; bev.segments = 3; bev.limit_method = "ANGLE"
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


CHIPS = [(82.0, 7.0, 3.4), (99.0, 3.5, 1.6), (166.0, 13.0, 5.0), (184.0, 4.0, 2.0), (238.0, 5.5, 2.4),
         (300.0, 9.0, 3.8), (321.0, 3.5, 1.5)]                # (x, half-width, depth) bites out of the lower edge
CRACK = [(166.0, -48.5), (160.0, -41.0), (163.0, -34.0), (154.0, -26.0), (157.0, -17.0), (150.0, -9.0)]


def chip_depth(x):
    d = 0.0
    for cx, hw, dep in CHIPS:
        t = abs(x - cx) / hw
        if t < 1:
            d = max(d, dep * (1 - t ** 2.4) * (1 + 0.35 * mn.noise(Vector((x * 0.6, cx, 0.0)))))   # flat-bottomed, ragged
    return d


CRACKS = [CRACK,
          [(21.0, -3.5), (30.0, -2.2), (41.0, -4.0), (52.0, -2.6), (64.0, -4.4)],          # along the top margin from the break
          [(20.0, -47.0), (31.0, -49.2), (44.0, -47.8), (57.0, -49.6), (70.0, -48.4)],     # along the bottom margin
          [(30.0, -2.2), (33.0, 1.5)], [(44.0, -47.8), (46.5, -52.0)]]                     # short branches
THROUGH = [(24.0, 3.0), (20.0, -9.0), (26.0, -19.0), (19.5, -30.0), (23.5, -41.0), (18.0, -53.0)]   # a crack right through: a loose fragment


def through_x(z):
    for (ax, az), (bx, bz) in zip(THROUGH, THROUGH[1:]):
        if bz <= z <= az:
            return ax + (bx - ax) * (az - z) / (az - bz)
    return THROUGH[-1][0]


def crack_dist(x, z):
    best = 99.0
    for line in CRACKS:
        for (ax, az), (bx, bz) in zip(line, line[1:]):
            vx, vz = bx - ax, bz - az
            t = max(0.0, min(1.0, ((x - ax) * vx + (z - az) * vz) / (vx * vx + vz * vz)))
            best = min(best, math.hypot(x - ax - vx * t, z - az - vz * t))
    return best


def build_stone(step=0.5):
    """The slate bar. Damage is the PANEL's (locked-2026-12-21/slab.py): branching random-walk cracks carved
    into the face, dense toward one damaged end and thinning out, a few long ones elsewhere; one clean,
    faceted chipped corner. Plus the carved moulding and the edge chips."""
    x0, x1, zt, zb0 = (-6.0, 236.0, 2.0, -52.0) if LEFT else (5.0, 541.0, 2.0, -52.0)
    nx, nz = int((x1 - x0) / step) + 1, int((zt - zb0) / step) + 1
    crng = random.Random(11)
    ck = [[0.0] * nx for _ in range(nz)]

    def carve(px, pz, depth, rad):                     # px/pz in bar px; rad in px
        ci, cj, r = (px - x0) / step, (zt - pz) / step, rad / step
        for jj in range(int(cj - r - 1), int(cj + r + 2)):
            for ii in range(int(ci - r - 1), int(ci + r + 2)):
                if 0 <= ii < nx and 0 <= jj < nz:
                    d = math.hypot(ii - ci, jj - cj)
                    if d < r + 0.5:
                        ck[jj][ii] = max(ck[jj][ii], depth * (1 - d / (r + 0.5)))

    def crack(px, pz, ang, steps, depth, rad):
        for st in range(steps):
            ang += crng.uniform(-0.38, 0.38)
            px += math.cos(ang) * 0.6; pz += math.sin(ang) * 0.6
            if not (x0 <= px <= (x1 - 5 if LEFT else 400) and zb0 <= pz <= zt):
                return
            carve(px, pz, depth * (1 - st / steps * 0.6), rad)
            if crng.random() < 0.03 and steps - st > 18:
                crack(px, pz, ang + crng.choice((-1, 1)) * crng.uniform(0.5, 1.1), crng.randint(14, 55), depth * 0.75, max(0.75, rad * 0.75))

    for _ in range(5 if LEFT else 13):                 # many in the damaged end (bottom-left), thinning out
        px = (x1 - 9 - crng.expovariate(1 / 38.0)) if LEFT else (x0 + 6 + crng.expovariate(1 / 46.0))
        pz = zb0 + 3 + crng.expovariate(1 / 15.0)
        ang_ = crng.uniform(-0.25 * math.pi, 0.6 * math.pi)
        crack(px, pz, math.pi - ang_ if LEFT else ang_, crng.randint(35, 150), 1.3, crng.choice((0.8, 1.0, 1.3)))
    for _ in range(1 if LEFT else 4):                  # a few long ones elsewhere
        crack(crng.uniform(15, 150) if LEFT else crng.uniform(90, 380), crng.uniform(zb0 + 4, zt - 4), crng.uniform(0, 2 * math.pi), crng.randint(80, 240), 1.0, 0.8)

    chip, wob = [], 1.0                                # the chipped corner: a clean break, a few facets
    for i in range(40):
        t = i / 39
        if i % 8 == 0:
            wob = 0.82 + 0.3 * crng.random()
        chip.append((24 * math.sin(t * math.pi / 2) * wob, 17 * math.cos(t * math.pi / 2) * wob))

    def chipped(x, z):
        dx, dz = x - (x0 + 3.0), z - zb0
        if dx > 27 or dz > 20 or dx < 0 or dz < 0:
            return False
        t = math.atan2(dz, dx) / (math.pi / 2)
        cx, cz = chip[min(39, max(0, round((1 - t) * 39)))]
        return math.hypot(dx, dz) < math.hypot(cx, cz)

    # worn edges: nothing evenly spaced, nothing the same size
    erng = random.Random(29)
    spalls, x = [], 14.0
    while x < 380:                                            # irregular gaps (some clustered, some long bare runs)
        hw = min(16.0, 1.2 * math.exp(erng.gauss(0.9, 0.75)))       # mostly small, a few broad
        spalls.append((x, hw, min(4.6, hw * erng.uniform(0.22, 0.5)), erng.uniform(-0.6, 0.6), erng.uniform(1.2, 3.0)))
        x += hw + erng.expovariate(1 / 30.0) * erng.choice((0.25, 1.0, 1.0, 2.2))
    spalls_l = [(erng.uniform(-48, -2), erng.uniform(3.5, 8.0), erng.uniform(0.5, 1.3), erng.uniform(-0.4, 0.4), erng.uniform(2.0, 3.2)) for _ in range(4)]
    scars = [(erng.uniform(30, 370), erng.uniform(5, 15), erng.uniform(2.5, 6.5), erng.uniform(0.35, 0.7)) for _ in range(5)]

    def spall(v, table):
        d = 0.0
        for c, hw, dep, skew, pw in table:
            t = (v - c) / hw
            if abs(t) < 1:
                t2 = max(-1.0, min(1.0, t + skew * (1 - t * t) * 0.5))          # lopsided
                d = max(d, dep * (1 - abs(t2) ** pw) * (1 + 0.3 * mn.noise(Vector((v * 1.1, c, 0.0)))))
        return d

    def edge_bottom(x):
        w = 1.3 * mn.noise(Vector((x * 0.028, 2.0, 0.0))) + 0.7 * mn.noise(Vector((x * 0.11, 3.0, 0.0))) + 0.3 * mn.noise(Vector((x * 0.47, 4.0, 0.0)))
        return zb0 + max(-0.4, w) + spall(x, spalls)

    def edge_left(z):
        w = 1.7 * mn.noise(Vector((z * 0.055, 12.0, 0.0))) + 0.6 * mn.noise(Vector((z * 0.2, 13.0, 0.0))) + 0.15 * mn.noise(Vector((z * 0.7, 14.0, 0.0)))   # weathered, not toothed
        round_corner = 0.55 * max(0.0, 7.0 - (z - zb0))       # the bottom corner crumbled round, not a clean chunk
        return x0 + 4.5 + w + spall(z, spalls_l) + round_corner

    idx, verts, crk, mat = {}, [], [], []
    for j in range(nz):
        z = zt - j * step
        for i in range(nx):
            x = x0 + i * step
            xl = -99.0 if LEFT else edge_left(z)
            xr = x1 - 8.0 - (edge_left(z) - x0) if LEFT else 1e9          # the left piece weathers at its right end
            if x > xr:
                continue
            taper = 0.0 if LEFT else 11.0 * smooth((x - 290.0) / 40.0)                 # the stone narrows into the shoulder, which wraps round it
            zb = edge_bottom(x) + taper
            if z < zb:
                continue
            crumb = False
            if x < xl:                                                # loose crumbs just off the broken end
                continue
            y = -14.0 + 0.9 * mn.noise(Vector((x * 0.05, z * 0.05, 5.0))) + 0.35 * mn.noise(Vector((x * 0.2, z * 0.2, 6.0))) \
                + 0.12 * mn.noise(Vector((x * 0.8, z * 0.8, 7.0)))
            e = 0.6 if crumb else min(x - xl, z - zb, xr - x)
            ww = 2.2 + 1.9 * mn.noise(Vector((x * 0.07, z * 0.07, 15.0)))               # worn rounding, uneven in width
            ww += 2.4 * max(0.0, 1 - min(x - xl, xr - x) / 9.0)                                    # the end is eroded more
            y += 1.9 * (1 - min(1.0, e / max(1.0, ww))) ** 1.5
            y += 0.28 * mn.noise(Vector((x * 1.3, z * 1.3, 9.0))) * max(0.0, 1 - e / 5.0)   # rougher toward the edge
            for sx, rx_, rz_, sd in scars:                            # flake scars: a surface layer broken away at the edge
                d = math.hypot((x - sx) / rx_, (z - (edge_bottom(sx) + taper)) / rz_) * (1 + 0.18 * mn.noise(Vector((x * 0.3, z * 0.3, sx))))
                if d < 1:
                    y += sd * min(1.0, (1 - d) / 0.14)
            for g in GEMS:                                            # a carved dish for each crystal
                r = math.hypot(x - g, z - GEM_Z)
                if r < GEM_R + 1.5:
                    y += 1.5 * (1 - smooth((r - GEM_R + 1.5) / 3.0))
            gv = 0.0; mt = 0.0
            if LEFT:                                                  # a ring carved into the stone: the workspace number's seat
                rr = math.hypot(x - 186.0, z - GEM_Z)                 # a hollow cut by hand: no ring, no flat floor, shadows only
                an = math.atan2(z - GEM_Z, x - 186.0)
                R = 19.0 * (1 + 0.045 * mn.noise(Vector((math.cos(an) * 1.3, math.sin(an) * 1.3, 31.0)))
                            + 0.02 * mn.noise(Vector((math.cos(an) * 4.0, math.sin(an) * 4.0, 33.0))))
                t = rr / R
                if t < 1:
                    bowl = (1 - t ** 2.3) ** 1.25                    # same depth all round; an even curve, no steep wall to catch glare
                    y += 7.5 * bowl * (1 + 0.06 * mn.noise(Vector((x * 0.22, z * 0.22, 35.0))))
                    y += 0.22 * bowl ** 0.3 * mn.noise(Vector((x * 0.9, z * 0.9, 37.0)))   # tool marks
                    mt = min(1.0, bowl * 4.0)                        # the cut face is matte: no sheen pooling on the lit wall
            y += ck[j][i]                                             # the carved cracks
            idx[(i, j)] = len(verts); verts.append(Vector((x, y, z))); crk.append(min(1.0, (ck[j][i] + gv * 0.16) / 0.22)); mat.append(mt)
    faces = []
    for j in range(nz - 1):
        for i in range(nx - 1):
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            if all(k in idx for k in q):
                faces.append(tuple(idx[k] for k in q))
    me = bpy.data.meshes.new("stone"); me.from_pydata(verts, [], faces); me.update()
    at = me.attributes.new("crack", "FLOAT", "POINT"); at.data.foreach_set("value", crk)
    at = me.attributes.new("matte", "FLOAT", "POINT"); at.data.foreach_set("value", mat)
    ob = bpy.data.objects.new("stone", me); bpy.context.collection.objects.link(ob)
    for pol in me.polygons:                        # no solidify: its normal-extruded shell pokes out at fracture faces
        pol.use_smooth = True
    return ob


def build_shield(cx, nu=72, nt=120):
    """A steel shield mount for one jewel: flat top at the screen edge, pointed below the stone."""
    HW, ZT, ZP = 15.0, 2.0, -46.5
    verts, edist = [], []
    for j in range(nt + 1):
        t = j / nt
        z = ZT + (ZP - ZT) * t
        hw = HW if t < 0.46 else HW * max(0.0, 1 - ((t - 0.46) / 0.54) ** 1.55)
        for i in range(nu + 1):
            u = -1 + 2 * i / nu
            x = cx + u * hw
            d = min((1 - abs(u)) * hw, (z - ZP) * 0.55)                # distance to the outline
            y = -19.0 - 1.6 * math.sqrt(max(0.0, 1 - (u * 0.92) ** 2)) + hammer(x, z) * 0.7
            if z < GEM_Z - GEM_R - 3:                                  # keel running down to the point
                y -= 0.7 * math.exp(-((x - cx) / 1.5) ** 2)
            y -= bead(d, 2.4, 0.9)
            y += 0.35 * math.exp(-((d - 2.9) / 0.5) ** 2)
            r = math.hypot(x - cx, z - GEM_Z)
            if r < GEM_R:
                y += 1.3                                               # the seat
            y -= bead(r - GEM_R, 2.2, 1.0)                             # the socket's ring
            verts.append(Vector((x, y, z))); edist.append(99.0)
    faces = [(j * (nu + 1) + i, j * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i)
             for j in range(nt) for i in range(nu)]
    me = bpy.data.meshes.new("shield"); me.from_pydata(verts, [], faces); me.update()
    at = me.attributes.new("edgedist", "FLOAT", "POINT"); at.data.foreach_set("value", edist)
    ob = bpy.data.objects.new("shield", me); bpy.context.collection.objects.link(ob)
    return finish(ob, 2.0, 0.35)


def build_rail():
    """A thin half-round rail with rivets, like the panel's rim: along the stone's lower edge and up its left end."""
    verts, faces = [], []
    R, YS = 1.35, -14.6
    path = [(8.0, 2.0)] + [(8.0, -36.5 + 0.0)] + [(8.0 + 0.0, -38.0)] + [(436.0, -38.0)]
    pts = [(8.0, z) for z in [2.0 - 0.5 * k for k in range(102)]]                  # down the left end
    pts += [(8.0 + 1.5 * math.sin(a), -48.5 - 1.5 * (1 - math.cos(a)) ) for a in [math.pi / 2 * k / 6 for k in range(1, 7)]]
    pts += [(9.5 + 0.5 * k, -50.0) for k in range(1, 856)]                         # along the bottom
    ring = 8
    for i, (px, pz) in enumerate(pts):
        nx_, nz_ = (pts[min(i + 1, len(pts) - 1)][0] - pts[max(i - 1, 0)][0]), (pts[min(i + 1, len(pts) - 1)][1] - pts[max(i - 1, 0)][1])
        L = math.hypot(nx_, nz_) or 1.0
        ox, oz = -nz_ / L, nx_ / L                                              # across the rail
        for k in range(ring + 1):
            a = math.pi * k / ring
            verts.append(Vector((px + ox * R * math.cos(a), YS - R * math.sin(a), pz + oz * R * math.cos(a))))
    for i in range(len(pts) - 1):
        for k in range(ring):
            a = i * (ring + 1) + k
            faces.append((a, a + 1, a + ring + 2, a + ring + 1))
    me = bpy.data.meshes.new("rail"); me.from_pydata(verts, [], faces); me.update()
    at = me.attributes.new("edgedist", "FLOAT", "POINT"); at.data.foreach_set("value", [99.0] * len(verts))
    ob = bpy.data.objects.new("rail", me); bpy.context.collection.objects.link(ob)
    for p in me.polygons:
        p.use_smooth = True
    obs = [ob]
    rivet_x = [g + 38 for g in GEMS[:-1]] + [GEMS[0] - 24, 8.0]
    for rx in rivet_x:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=10, radius=1.5, location=(rx, YS - 0.9, -50.0 if rx > 9 else -24.0))
        rv = bpy.context.active_object; rv.scale = (1, 0.7, 1)
        rv.data.attributes.new("edgedist", "FLOAT", "POINT").data.foreach_set("value", [99.0] * len(rv.data.vertices))
        for p in rv.data.polygons:
            p.use_smooth = True
        obs.append(rv)
    return obs


def stone_mat():
    m = bpy.data.materials.new("slate")
    nt = m.node_tree; N = nt.nodes; Lk = nt.links
    for n in list(N):
        N.remove(n)
    out = N.new("ShaderNodeOutputMaterial"); bsdf = N.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = 0.78
    tc = N.new("ShaderNodeTexCoord")
    n1 = N.new("ShaderNodeTexNoise"); n1.inputs["Scale"].default_value = 0.07; n1.inputs["Detail"].default_value = 8
    Lk.new(tc.outputs["Object"], n1.inputs["Vector"])
    cr = N.new("ShaderNodeValToRGB")
    cr.color_ramp.elements[0].position = 0.3; cr.color_ramp.elements[0].color = (0.007, 0.008, 0.017, 1)
    cr.color_ramp.elements[1].position = 0.75; cr.color_ramp.elements[1].color = (0.022, 0.025, 0.048, 1)
    Lk.new(n1.outputs["Fac"], cr.inputs["Fac"])
    cn = N.new("ShaderNodeTexNoise"); cn.inputs["Scale"].default_value = 0.022; cn.inputs["Detail"].default_value = 5
    cn.inputs["Roughness"].default_value = 0.65; cn.inputs["Distortion"].default_value = 1.6
    Lk.new(tc.outputs["Object"], cn.inputs["Vector"])
    sb = N.new("ShaderNodeMath"); sb.operation = "SUBTRACT"; sb.inputs[1].default_value = 0.5
    ab = N.new("ShaderNodeMath"); ab.operation = "ABSOLUTE"
    Lk.new(cn.outputs["Fac"], sb.inputs[0]); Lk.new(sb.outputs[0], ab.inputs[0])
    ck = N.new("ShaderNodeValToRGB")                    # winding cracks along the field's contour
    ck.color_ramp.elements[0].position = 0.0; ck.color_ramp.elements[0].color = (1, 1, 1, 1)
    ck.color_ramp.elements[1].position = 0.011; ck.color_ramp.elements[1].color = (0, 0, 0, 1)
    ca = N.new("ShaderNodeAttribute"); ca.attribute_name = "crack"   # darkness follows the carved cracks
    ck.color_ramp.elements[0].color = (0, 0, 0, 1); ck.color_ramp.elements[1].position = 1.0; ck.color_ramp.elements[1].color = (1, 1, 1, 1)
    Lk.new(ca.outputs["Fac"], ck.inputs["Fac"])
    mixc = N.new("ShaderNodeMix"); mixc.data_type = "RGBA"
    Lk.new(ck.outputs["Color"], mixc.inputs["Factor"]); Lk.new(cr.outputs["Color"], mixc.inputs[6])
    mixc.inputs[7].default_value = (0.005, 0.006, 0.008, 1)
    ao = N.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = 5.0
    mula = N.new("ShaderNodeMix"); mula.data_type = "RGBA"; mula.blend_type = "MULTIPLY"; mula.inputs["Factor"].default_value = 1.0
    Lk.new(mixc.outputs[2], mula.inputs[6]); Lk.new(ao.outputs["Color"], mula.inputs[7])
    Lk.new(mula.outputs[2], bsdf.inputs["Base Color"])
    ma = N.new("ShaderNodeAttribute"); ma.attribute_name = "matte"   # freshly cut faces carry no sheen
    sp = N.new("ShaderNodeMath"); sp.operation = "MULTIPLY_ADD"; sp.inputs[1].default_value = -0.5; sp.inputs[2].default_value = 0.5
    Lk.new(ma.outputs["Fac"], sp.inputs[0]); Lk.new(sp.outputs[0], bsdf.inputs["Specular IOR Level"])
    n2 = N.new("ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = 0.6; n2.inputs["Detail"].default_value = 6
    Lk.new(tc.outputs["Object"], n2.inputs["Vector"])
    hsum = N.new("ShaderNodeMath"); hsum.operation = "MULTIPLY_ADD"; hsum.inputs[1].default_value = -1.5
    Lk.new(ck.outputs["Color"], hsum.inputs[0]); Lk.new(n2.outputs["Fac"], hsum.inputs[2])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.6; bump.inputs["Distance"].default_value = 0.6
    Lk.new(hsum.outputs[0], bump.inputs["Height"]); Lk.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    Lk.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return m


def build(step=0.25):
    ns, nt = int(S_LEN / step) + 1, int(52.0 / step) + 1
    verts, edist, ground = [], [], []
    for j in range(nt):
        t = j / (nt - 1)
        for i in range(ns):
            s = S_LEN * i / (ns - 1)
            zb = z_bottom(s)
            z = Z_TOP - t * (Z_TOP - zb)
            x = lead(z) * (1 - smooth(s / S_LEN)) + s
            verts.append(Vector((x + XOFF, surf(x, z, s, zb) + YOFF, z)))
            edist.append(min(s, z - zb, S_LEN - s, (Z_TOP - z) if RING else 999.0))
            if RING and FIG:
                rel, zone = figure(x, z, min(z - zb, Z_TOP - z, S_LEN - s - 1.6), lozd(x, z))
                ground.append(zone * (1 - smooth(rel / 0.3)))
            else:
                ground.append(0.0)
    faces = [(j * ns + i, j * ns + i + 1, (j + 1) * ns + i + 1, (j + 1) * ns + i)
             for j in range(nt - 1) for i in range(ns - 1)]
    me = bpy.data.meshes.new("plate"); me.from_pydata(verts, [], faces); me.update()
    at = me.attributes.new("edgedist", "FLOAT", "POINT"); at.data.foreach_set("value", edist)
    me.attributes.new("ground", "FLOAT", "POINT").data.foreach_set("value", ground)     # the chased ground: can be blackened (PLATE_GROUND_DARK, 0..1); left as plain steel, like the middle plate's
    ob = bpy.data.objects.new("plate", me); bpy.context.collection.objects.link(ob)
    sol = ob.modifiers.new("thick", "SOLIDIFY"); sol.thickness = 2.4; sol.offset = 1.0
    bev = ob.modifiers.new("edge", "BEVEL"); bev.width = 0.4; bev.segments = 3; bev.limit_method = "ANGLE"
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

    def edge_band(d0, d1, d2, d3):
        a = N.new("ShaderNodeAttribute"); a.attribute_name = "edgedist"
        up = node("ShaderNodeMapRange", **{"From Min": d0, "From Max": d1}); up.interpolation_type = "SMOOTHSTEP"
        dn = node("ShaderNodeMapRange", **{"From Min": d2, "From Max": d3, "To Min": 1.0, "To Max": 0.0}); dn.interpolation_type = "SMOOTHSTEP"
        Lk.new(a.outputs["Fac"], up.inputs["Value"]); Lk.new(a.outputs["Fac"], dn.inputs["Value"])
        return math_("MULTIPLY", up.outputs["Result"], dn.outputs["Result"])

    band = edge_band(6.2, 7.0, 12.5, 14.0)          # engraving: a constant band inboard of the bead
    step_ = edge_band(3.6, 4.6, 5.8, 7.2)           # the foot of the step: where the crud collects
    near = edge_band(-1.0, 0.0, 7.0, 15.0)
    scroll = ramp(math_("ABSOLUTE", math_("SUBTRACT", noise(0.24, 2.0, 0.45, 3.6), 0.5)), 0.0, 1.0, 0.03, 0.0)
    rubbed = ramp(noise(0.09, 3.0, 0.6, 0.0, 30.0), 0.30, 0.25, 0.52, 1.0)
    engr = math_("MULTIPLY", math_("MULTIPLY", scroll, band), rubbed)
    mottle = noise(0.16, 4.0, 0.55, 0.3, 11.0)       # roughness / tone variation at ~1/8 plate height
    crud = math_("MULTIPLY", step_, ramp(noise(0.28, 3.0, 0.6, 0.0, 44.0), 0.25, 0.35, 0.7, 1.0))
    pits = math_("MULTIPLY", math_("MULTIPLY", ramp(noise(1.2, 3.0, 0.7, 0.0, 90.0), 0.67, 0.0, 0.72, 1.0),
                                   ramp(noise(0.14, 3.0, 0.6, 0.0, 70.0), 0.45, 0.0, 0.62, 1.0)), near)

    col = mix(ramp(mottle, 0.3, 0.0, 0.7, 1.0), (0.60, 0.66, 0.76), (0.66, 0.72, 0.82))
    col = mix(math_("MULTIPLY", engr, 0.85), col, (0.02, 0.025, 0.035))
    col = mix(math_("MULTIPLY", crud, 0.9), col, (0.010, 0.012, 0.018))
    col = mix(pits, col, (0.006, 0.007, 0.010))
    ga = N.new("ShaderNodeAttribute"); ga.attribute_name = "ground"                     # 0 on every piece that has no chased ground
    col = mix(math_("MULTIPLY", ga.outputs["Fac"], float(os.environ.get("PLATE_GROUND_DARK", "0.0"))), col, (0.03, 0.04, 0.065))
    ao = node("ShaderNodeAmbientOcclusion", Distance=3.0)
    col = mix(1.0, col, ramp(ao.outputs["AO"], 0.4, 0.03, 0.93, 1.0), "MULTIPLY")
    geo = N.new("ShaderNodeNewGeometry")
    wear = node("ShaderNodeMapRange", **{"From Min": 0.52, "From Max": 0.60, "To Min": 0.0, "To Max": 0.75})
    Lk.new(geo.outputs["Pointiness"], wear.inputs["Value"])
    col = mix(wear.outputs["Result"], col, (0.86, 0.93, 1.0), "SCREEN")
    Lk.new(col, bsdf.inputs["Base Color"])

    r1 = node("ShaderNodeMapRange", **{"From Min": 0.3, "From Max": 0.7, "To Min": 0.36, "To Max": 0.20})
    Lk.new(noise(0.30, 3.0, 0.55, 0.0, 17.0), r1.inputs["Value"])                    # smooth roughness variation, facet-sized
    rough = mix(engr, r1.outputs["Result"], (0.6, 0.6, 0.6))
    rough = mix(crud, rough, (0.85, 0.85, 0.85))
    rough = mix(pits, rough, (0.9, 0.9, 0.9))
    Lk.new(rough, bsdf.inputs["Roughness"])

    h = math_("MULTIPLY", noise(1.4, 2.0, 0.5, 0.0, 5.0), 0.05)
    h = math_("MULTIPLY_ADD", engr, -0.6, h)
    h = math_("MULTIPLY_ADD", pits, -0.45, h)
    bump = node("ShaderNodeBump", Strength=0.35, Distance=0.5)
    Lk.new(h, bump.inputs["Height"]); Lk.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    Lk.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return m


STEEL = steel()
if not LEFT:
    build().data.materials.append(STEEL)
if BAR:
    _S = S_LEN
    if RING:
        gx = XOFF + GXL
        for k in range(4):                                            # four claws on the diagonals, like a ring's setting
            an = math.pi / 4 + k * math.pi / 2
            bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=1.0,
                                                 location=(gx + math.cos(an) * (GR + 0.4), -25.6, GZ + math.sin(an) * (GR + 0.4)), rotation=(0, -an, 0))
            cl = bpy.context.active_object; cl.name = "claw"; cl.scale = (4.4, 2.4, 1.9)
            cl.data.attributes.new("edgedist", "FLOAT", "POINT").data.foreach_set("value", [99.0] * len(cl.data.vertices))
            for pol in cl.data.polygons:
                pol.use_smooth = True
            cl.data.materials.append(STEEL)
    build_stone().data.materials.append(stone_mat())
    for g in GEMS:                                                   # a thin steel ring round each inlaid crystal
        bpy.ops.mesh.primitive_torus_add(major_radius=GEM_R + 0.6, minor_radius=1.0, major_segments=96, minor_segments=12,
                                         location=(g, -13.6, GEM_Z), rotation=(math.pi / 2, 0, 0))
        rg = bpy.context.active_object
        rg.data.attributes.new("edgedist", "FLOAT", "POINT").data.foreach_set("value", [99.0] * len(rg.data.vertices))
        for pol in rg.data.polygons:
            pol.use_smooth = True
        rg.data.materials.append(STEEL)

if CLAWS_ONLY:
    for o_ in bpy.data.objects:
        if o_.type == "MESH" and not o_.name.startswith("claw"):
            o_.visible_camera = False                                 # still lights and reflects, just not drawn

# ------------------------------------------------------------------ light + camera
world = bpy.data.worlds.new("w"); sc.world = world
bg = world.node_tree.nodes.get("Background") or world.node_tree.nodes.new("ShaderNodeBackground")
bg.inputs["Color"].default_value = (0.006, 0.009, 0.016, 1)
wo = world.node_tree.nodes.get("World Output") or world.node_tree.nodes.new("ShaderNodeOutputWorld")
world.node_tree.links.new(bg.outputs["Background"], wo.inputs["Surface"])
E = float(os.environ.get("ARMOUR_EXPOSURE", "1.0"))


def area(name, loc, target, size, energy, color):
    ld = bpy.data.lights.new(name, "AREA"); ld.shape = "RECTANGLE"; ld.size, ld.size_y = size
    ld.energy = energy; ld.color = color
    lo = bpy.data.objects.new(name, ld); lo.location = loc
    lo.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(lo)


sun_d = bpy.data.lights.new("sun", "SUN"); sun_d.energy = 6.0 * E; sun_d.angle = math.radians(4); sun_d.color = (0.72, 0.87, 1.0)
sun = bpy.data.objects.new("sun", sun_d)
sun.rotation_euler = Vector(((0.62 if BAR else -0.62), 0.57, -0.54)).to_track_quat("-Z", "Y").to_euler()   # bar: from the upper left, like the panel
sc.collection.objects.link(sun)
if BAR:
    def strip(name, off, size, energy, color):
        """A card stretched along the bar: every point sees it in the same relative direction."""
        w = 540 + size[0]
        ld = bpy.data.lights.new(name, "AREA"); ld.shape = "RECTANGLE"; ld.size, ld.size_y = w, size[1]
        ld.energy = energy * w / size[0]; ld.color = color
        lo = bpy.data.objects.new(name, ld); lo.location = (270 + off[0], off[1], off[2])
        lo.rotation_euler = (Vector((0, 0, -22)) - Vector((0, off[1], off[2]))).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(lo)
    strip("sky", (-270, -640, 215), (210, 150), 0.42e6 * E, (0.78, 0.88, 1.0))
    strip("low", (200, -640, -120), (260, 160), 0.22e6 * E, (0.40, 0.58, 0.75))
    strip("fill", (120, -260, -160), (260, 160), 0.15e5 * E, (0.30, 0.50, 0.62))
else:
    area("sky", (330, -640, 215), (60, 0, -22), (210, 150), 0.85e6 * E, (0.72, 0.88, 1.0))
    area("low", (-140, -640, -120), (60, 0, -30), (260, 160), 0.22e6 * E, (0.40, 0.58, 0.75))
    area("fill", (-60, -260, -160), (60, 0, -25), (260, 160), 0.15e5 * E, (0.30, 0.50, 0.62))

X0, X1, ZT, ZB = ((0.0, 236.0, 2.0, -60.0) if LEFT else (0.0, RIGHT_W, 2.0, -60.0)) if BAR else (-14.0, 126.0, 2.0, -60.0)
cam_d = bpy.data.cameras.new("cam"); cam_d.type = "ORTHO"; cam_d.ortho_scale = X1 - X0; cam_d.clip_end = 3000
cam = bpy.data.objects.new("cam", cam_d); cam.location = ((X0 + X1) / 2, -900, (ZT + ZB) / 2)
cam.rotation_euler = (math.radians(90), 0, 0)
sc.collection.objects.link(cam); sc.camera = cam
sc.render.resolution_x, sc.render.resolution_y = int((X1 - X0) * PPU), int((ZT - ZB) * PPU)

sc.render.filepath = os.path.join(OUT, "plate.png")
bpy.ops.render.render(write_still=True)
print("WROTE", sc.render.filepath)
