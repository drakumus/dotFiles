#!/usr/bin/env python3
"""Bar armour v4, after a critique against the Artorias reference:
convex overlapping lames (cylinder sections that rise to a rolled bead, each over
the next, black occlusion gaps), each gem on its own heater-shaped boss with a
crest ridge, continuous filigree (stem + C-scrolls + leaf tendrils) mirrored
about each gem and raised as sharp plateaus on the curved plates, worn steel
(curvature-driven polish/grime, stains, scratches), a large frayed cobalt cloth.
Shaded as metal: env reflection + tight specular, tone-mapped hard.

armour4.py <stem> <spec.json>   (logical units; scale S)
"""
import json, math, random, subprocess, sys

STEEL, CLOTH, STONE = 1, 3, 4


def save(path, W, H, px):
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{W}x{H}",
                    "-i", "-", "-frames:v", "1", path], input=bytes(px), check=True)


class Noise:
    def __init__(self, seed):
        r = random.Random(seed)
        self.p = [r.random() for _ in range(4096)]

    def lat(self, i, j):
        return self.p[(i * 73856093 ^ j * 19349663) & 4095]

    def __call__(self, x, y):
        i, j = math.floor(x), math.floor(y)
        fx, fy = x - i, y - j
        fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
        a, b = self.lat(i, j), self.lat(i + 1, j)
        c, d = self.lat(i, j + 1), self.lat(i + 1, j + 1)
        return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy

    def fbm(self, x, y, o=4):
        v, a, f, t = 0.0, 0.5, 1.0, 0.0
        for _ in range(o):
            v += a * self(x * f, y * f); t += a; a *= 0.5; f *= 2.03
        return v / t


def main(stem, spec):
    S = spec.get("scale", 2)
    W, H = int(spec["w"] * S), int(spec.get("h", 60) * S)
    seed = spec.get("seed", 1)
    rnd = random.Random(seed)
    nz = Noise(seed)
    hgt = [[0.0] * W for _ in range(H)]
    mat = [[0] * W for _ in range(H)]
    tint = [[1.0] * W for _ in range(H)]          # albedo multiplier (stains etc.)
    gems = [g * S for g in spec["sockets"]]
    gy = spec.get("gem_y", 20) * S
    X0, X1 = spec["ends"][0] * S, spec["ends"][1] * S

    def put(x, y, h, m, t=1.0):
        if 0 <= x < W and 0 <= y < H:
            hgt[y][x] = h; mat[y][x] = m; tint[y][x] = t

    # ---------------- cloth (behind everything) ----------------
    clump = Noise(seed + 31)
    cloth_bot = spec.get("cloth", 54) * S
    trng = random.Random(seed + 5)
    tatter = [0.0] * W
    x = 0
    while x < W:                                       # sparse long tatters
        w_ = int((2 + trng.random() * 3) * S)
        if trng.random() < 0.22:
            ln = (4 + trng.random() * 9) * S
            for i in range(w_):
                if x + i < W:
                    tatter[x + i] = ln * math.sin((i + 0.5) / w_ * math.pi) ** 0.5
        x += w_ + int(trng.random() * 4 * S)
    for x in range(W):
        if x < spec.get("cloth_x0", -1e9) * S:
            continue
        out = max(0.0, X0 - x, x - X1)
        dg = min([abs(x - g) for g in gems] or [99 * S])
        sag = 4 * S * min(1.0, dg / (30 * S)) - 3 * S          # pinches up under gems, sags between
        strand = 0.0
        if trng.random() < 0.12:
            strand = trng.random() ** 2 * 4 * S
        for tx, tl, tw in spec.get("tatters", []):
            dxt = abs(x - tx * S) / (tw * S / 2)
            if dxt < 1:
                strand = max(strand, tl * S * (1 - dxt ** 1.5) * (0.8 + 0.2 * clump(x / (1.5 * S), 2.2)))
        hem = strand + cloth_bot + sag + 2.5 * S * (clump.fbm(x / (9 * S), 1.7, 3) - 0.5) * 2 - out * 0.3 + tatter[x]
        ystart = 4 * S + out * 0.9
        for y in range(int(ystart), min(H, int(hem))):
            fold = 0.5 + 0.5 * math.sin(x / (4.5 * S) + 3 * clump(x / (14 * S), 7.7))
            weave = clump.fbm(x / (0.6 * S), y / (3 * S), 2)
            hgt[y][x] = 0.03 * fold
            mat[y][x] = CLOTH
            fold *= 0.8 + 0.4 * weave
            fray = 0.7 if y > hem - tatter[x] - 2 * S else 1.0
            tint[y][x] = (0.55 + 0.45 * fold) * fray

    # ---------------- plate system: outlines from the spec, z-ordered ----------------
    Rg = spec.get("gem_r", 11.5) * S

    def seg_d(px, py, ax, ay, bx, by):
        vx, vy = bx - ax, by - ay
        t = max(0.0, min(1.0, ((px - ax) * vx + (py - ay) * vy) / (vx * vx + vy * vy + 1e-9)))
        return math.hypot(px - ax - vx * t, py - ay - vy * t)

    def inside(px, py, poly):
        c = False
        n = len(poly)
        for i in range(n):
            ax, ay = poly[i]; bx, by = poly[(i + 1) % n]
            if (ay > py) != (by > py) and px < ax + (py - ay) * (bx - ax) / (by - ay):
                c = not c
        return c

    def smooth_poly(pts, n=6):                       # chaikin rounding for organic outlines
        for _ in range(n // 3):
            out = []
            for i in range(len(pts)):
                ax, ay = pts[i]; bx, by = pts[(i + 1) % len(pts)]
                out += [(ax * 0.75 + bx * 0.25, ay * 0.75 + by * 0.25), (ax * 0.25 + bx * 0.75, ay * 0.25 + by * 0.75)]
            pts = out
        return pts

    rel = [[0.0] * W for _ in range(H)]

    def dab(x, y, r, amp=0.2):
        for yy in range(max(0, int(y - r - 1)), min(H, int(y + r + 2))):
            for xx in range(max(0, int(x - r - 1)), min(W, int(x + r + 2))):
                d = math.hypot(xx - x, yy - y)
                if d < r:
                    v = amp * math.sqrt(1 - (d / r) ** 2)
                    if v > rel[yy][xx]:
                        rel[yy][xx] = v

    arm_k = spec.get("arm_knots")

    def arm_bot(xl):
        ks = arm_k
        if xl <= ks[0][0]:
            return ks[0][1]
        for (a0, b0), (a1, b1) in zip(ks, ks[1:]):
            if a0 <= xl <= a1:
                t = (xl - a0) / (a1 - a0)
                return b0 + (b1 - b0) * (t * t * (3 - 2 * t))
        return ks[-1][1]

    for pi_, pl in enumerate(spec["plates"]):
        poly = [(px * S, py * S) for px, py in pl["poly"]]
        if pl.get("round", False):
            poly = smooth_poly(poly, 3)
        z, A = pl.get("z", 0.3), pl.get("dome", 0.35)
        rimw = pl.get("rim", 2.4) * S
        xs = [p[0] for p in poly]; ys = [p[1] for p in poly]
        bx0, bx1, by0, by1 = int(min(xs)), int(max(xs)) + 1, int(min(ys)), int(max(ys)) + 1
        # depth scale: half the plate's smaller extent
        E = max(4 * S, min(bx1 - bx0, by1 - by0) * 0.5)
        field = []
        for y in range(max(0, by0), min(H, by1)):
            for x in range(max(0, bx0), min(W, bx1)):
                if not inside(x + 0.5, y + 0.5, poly):
                    continue
                e = min(seg_d(x, y, *poly[i], *poly[(i + 1) % len(poly)]) for i in range(len(poly)))
                dome = A * (1 - (1 - min(1.0, e / E)) ** 2)
                if e < rimw:                                   # plain polished rolled rim
                    h = z + dome + 0.14 * math.sin(e / rimw * math.pi * 0.9) + 0.06
                elif e < rimw + 1.3 * S:
                    h = z + dome - 0.04                        # groove
                else:
                    h = z + dome - 0.07                        # sunken field
                    field.append((x, y))
                if arm_k:
                    yb_ = arm_bot(x / S) * S
                    yc_, r_ = yb_ * 0.38, yb_ * 0.66
                    q = max(-1.0, min(1.0, (y - yc_) / r_))
                    h += spec.get("arm_amp", 0.55) * math.sqrt(1 - q * q) * pl.get("arm", 1.0)
                put(x, y, h, 6 if pl.get("dark") else STEEL, pl.get("shade", 1.0))
        # a few bold scrolls in the field, mirrored about the plate's axis
        cx = pl.get("axis", (bx0 + bx1) / 2 / S) * S
        prng = random.Random(seed * 77 + pi_)
        fy0 = by0 + rimw + 2 * S; fy1 = by1 - rimw - 2 * S
        gems_here = pl.get("gems", [pl["gem"]] if pl.get("gem") else [])
        for sc in pl.get("scrolls", []):                      # [u, v, r, turns, dir] in plate-relative units
            u, v, r, turns, dirn = sc
            for side in ((-1, 1) if pl.get("mirror", True) else (1,)):
                sx = cx + side * u * S; sy = by0 + v * S
                a0 = prng.random() * 6.28
                n = int(160 * turns)
                for i in range(n):
                    t = i / n
                    ang = a0 + side * dirn * t * turns * 6.283
                    rr = r * S * (1 - 0.82 * t)
                    dab(sx + math.cos(ang) * rr, sy + math.sin(ang) * rr, (1.6 - 0.9 * t) * S)
                # tail sweeping back toward the axis
                ex, ey = sx + math.cos(a0) * r * S, sy + math.sin(a0) * r * S
                for i in range(80):
                    t = i / 80
                    dab(ex + (cx - ex) * t * 0.8, ey + (sy - ey) * 0 + 3 * S * math.sin(t * math.pi) * dirn, (1.6 - 0.8 * t) * S)
        if pl.get("keel"):
            ky0, ky1 = pl["keel"]
            for i in range(200):
                t = i / 200
                dab(cx, (ky0 + (ky1 - ky0) * t) * S, (1.4 - 0.6 * t) * S, 0.16)
        for (x, y) in field:
            if rel[y][x] > 0:
                hgt[y][x] += rel[y][x]
        for (x, y) in field:
            rel[y][x] = 0.0
        for gem in gems_here:                                  # bezel set into this plate
            gx_, gy_ = gem[0] * S, gem[1] * S
            for y in range(int(gy_ - Rg - 4 * S), int(gy_ + Rg + 4 * S)):
                for x in range(int(gx_ - Rg - 4 * S), int(gx_ + Rg + 4 * S)):
                    if not (0 <= x < W and 0 <= y < H):
                        continue
                    d = math.hypot(x - gx_, y - gy_)
                    if d < Rg:
                        put(x, y, z + A - 0.12, STEEL, 1.0)
                    elif d < Rg + 1.7 * S:
                        u = (d - Rg) / (1.7 * S)
                        put(x, y, z + A + 0.02 + 0.06 * math.sin(u * math.pi), STEEL, 1.0)   # thin, seated flush
            for k in range(4):                                   # claw prongs gripping the gem
                ang = (45 + 90 * k) * math.pi / 180
                for i in range(30):
                    t = i / 30
                    rr = Rg + 2.6 * S - 3.6 * S * t
                    px_, py_ = gx_ + math.cos(ang) * rr, gy_ + math.sin(ang) * rr
                    r = (1.3 - 0.7 * t) * S
                    for yy in range(int(py_ - r - 1), int(py_ + r + 2)):
                        for xx in range(int(px_ - r - 1), int(px_ + r + 2)):
                            dd = math.hypot(xx - px_, yy - py_)
                            if dd < r and 0 <= xx < W and 0 <= yy < H:
                                hgt[yy][xx] = max(hgt[yy][xx], z + A + 0.12 + 0.1 * math.sqrt(1 - (dd / r) ** 2))
                                mat[yy][xx] = STEEL
        for rv in pl.get("rivets", []):
            rx, ry = rv[0] * S, rv[1] * S
            for y in range(int(ry - 2 * S), int(ry + 2 * S) + 1):
                for x in range(int(rx - 2 * S), int(rx + 2 * S) + 1):
                    d = math.hypot(x - rx, y - ry)
                    if d < 1.5 * S and 0 <= x < W and 0 <= y < H:
                        hgt[y][x] = max(hgt[y][x], z + A + 0.15 + 0.15 * math.sqrt(1 - (d / (1.5 * S)) ** 2))

    # ---------------- global relief: vines flowing across plate boundaries ----------------
    vrel = [[0.0] * W for _ in range(H)]
    for vn in spec.get("vines", []):
        pts = [(px * S, py * S) for px, py in vn["pts"]]
        w0, w1, amp = vn.get("w0", 2.2) * S, vn.get("w1", 0.8) * S, vn.get("amp", 0.13)
        tot = sum(math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]) for i in range(len(pts) - 1)) or 1
        acc = 0.0
        for i in range(len(pts) - 1):
            (ax, ay), (bx, by) = pts[i], pts[i + 1]
            L = math.hypot(bx - ax, by - ay)
            for k in range(int(L * 2) + 1):
                t = k / max(1, int(L * 2))
                r = w0 + (w1 - w0) * (acc + L * t) / tot
                cx_, cy_ = ax + (bx - ax) * t, ay + (by - ay) * t
                for yy in range(max(0, int(cy_ - r - 1)), min(H, int(cy_ + r + 2))):
                    for xx in range(max(0, int(cx_ - r - 1)), min(W, int(cx_ + r + 2))):
                        d = math.hypot(xx - cx_, yy - cy_)
                        if d < r:
                            v = amp * (1 - (d / r) ** 2) ** 0.8
                            if v > vrel[yy][xx]:
                                vrel[yy][xx] = v
            acc += L
    for y in range(H):
        for x in range(W):
            if vrel[y][x] > 0 and mat[y][x] == STEEL and min(math.hypot(x - g, y - gy) for g in gems) > Rg + 2.5 * S:
                hgt[y][x] += vrel[y][x]

    # pits
    prng = random.Random(seed + 404)
    for _ in range(int(W * H / 500)):
        px_, py_ = prng.uniform(0, W), prng.uniform(0, H)
        r = prng.uniform(0.3, 0.7) * S
        for y in range(int(py_ - r), int(py_ + r) + 1):
            for x in range(int(px_ - r), int(px_ + r) + 1):
                if 0 <= x < W and 0 <= y < H and mat[y][x] == STEEL and math.hypot(x - px_, y - py_) < r:
                    hgt[y][x] -= 0.012

    # ---------------- clock plaque: slate in a convex steel frame ----------------
    if spec.get("plaque"):
        p0, p1 = [p * S for p in spec["plaque"]]
        for y in range(2 * S, 43 * S):
            for x in range(int(p0), int(p1) + 1):
                e = min(x - p0, p1 - x, y - 2 * S, 43 * S - y)
                if e < 3.2 * S:
                    put(x, y, 0.62 + 0.28 * math.sin(e / (3.2 * S) * math.pi * 0.85), STEEL, 1.0)
                else:
                    s_ = nz.fbm(x / (4 * S) + 200, y / (4 * S), 4)
                    put(x, y, 0.50 + 0.04 * s_, STONE, 0.6 + 0.6 * s_)

    # ---------------- shading ----------------
    def Hs(x, y):
        return hgt[min(max(y, 0), H - 1)][min(max(x, 0), W - 1)]
    Ld = (-0.35, -0.78, 0.52); n_ = math.sqrt(sum(c * c for c in Ld)); Ld = tuple(c / n_ for c in Ld)
    l2 = math.hypot(Ld[0], Ld[1]); sdx, sdy = Ld[0] / l2, Ld[1] / l2
    stain = Noise(seed + 77); scratch = Noise(seed + 91)
    lightx = spec.get("light")
    K = spec.get("bump", 26.0)
    out_lit, out_h, out_n, out_m = bytearray(), bytearray(), bytearray(), bytearray()
    for y in range(H):
        for x in range(W):
            m = mat[y][x]
            if not m:
                out_lit += b"\0\0\0\0"; out_h += b"\0\0\0\0"; out_n += b"\x80\x80\xff\0"; out_m += b"\0\0\0\0"
                continue
            h = hgt[y][x]
            gx = (Hs(x - 1, y) - Hs(x + 1, y)) / 2 * K
            gyv = (Hs(x, y - 1) - Hs(x, y + 1)) / 2 * K
            nl = math.sqrt(gx * gx + gyv * gyv + 1); nx, ny, nzv = gx / nl, gyv / nl, 1 / nl
            # cast shadow + occlusion
            sh = 1.0
            for k in range(1, 10 * S):
                if Hs(int(x + sdx * k), int(y + sdy * k)) > h + k * 0.03 / S + 0.02:
                    sh = 0.15; break
            r3 = 3 * S
            avg = (Hs(x - r3, y) + Hs(x + r3, y) + Hs(x, y - r3) + Hs(x, y + r3)) / 4
            curv = avg - h                                 # + concave, - convex
            cav = max(0.0, min(1.0, curv * 7))
            cvx = max(0.0, min(1.0, -curv * 9))
            lam = max(0.0, nx * Ld[0] + ny * Ld[1] + nzv * Ld[2])
            hx_, hy_, hz_ = Ld[0], Ld[1], Ld[2] + 1; hn = math.sqrt(hx_ ** 2 + hy_ ** 2 + hz_ ** 2)
            ndh = max(0.0, (nx * hx_ + ny * hy_ + nzv * hz_) / hn)
            if m in (STEEL, 6):
                dk = (m == 6)
                # reflection of a dim environment with a bright overhead band
                ry, rz = 2 * nzv * ny, 2 * nzv * nzv - 1
                rough = nz.fbm(x / (8 * S) + 500, y / (8 * S), 3)
                env = (0.02 + 0.30 * max(0.0, -ry - 0.10) ** 1.8) * (0.55 + 0.6 * rough) * (0.45 if dk else 1.25)
                polish = (0.08 + 0.92 * cvx) * (0.35 if dk else 1.0)
                sc = scratch(x / (9 * S), y / (0.3 * S))
                env *= 0.4 + 0.6 * polish
                spc = (ndh ** 60) * 1.8 * polish * (0.6 + 0.8 * sc) * (0.5 + rough)
                st = stain.fbm(x / (26 * S), y / (26 * S), 3)
                blot = 0.85 + 0.3 * stain.fbm(x / (12 * S) + 70, y / (12 * S), 3)
                clean = max(0.0, min(1.0, 1 - cav * 1.6))
                base = tuple((0.10 + (0.58 - 0.10) * clean) * blot * f * (0.5 if dk else 1.15) for f in ((1.0, 1.0, 1.06) if dk else (0.98, 1.0, 1.04)))
                warm = max(0.0, st - 0.55) * 1.4 * cav
                alb = (base[0] + 0.10 * warm, base[1] + 0.03 * warm, base[2] - 0.06 * warm)
                dirt = 1 - 0.9 * cav
                for k in range(1, 4 * S):                       # contact shadow under an overlapping edge
                    if y - k >= 0 and hgt[y - k][x] - h > 0.22:
                        dirt *= 0.2 + 0.8 * k / (4 * S); break
                hi = max(Hs(x - 2 * S, y), Hs(x + 2 * S, y), Hs(x, y - 2 * S), Hs(x, y + 2 * S))
                if hi - h > 0.3:
                    dirt *= 0.35
                dirt *= 1 + 0.35 * cvx                          # edge wear
                col = [255 * tint[y][x] * dirt * (alb[c] * (0.10 + 0.45 * lam * sh) + (env * sh * 0.85 + spc * sh) * (0.85 + 0.15 * alb[c]))
                       for c in range(3)]
                # cool cast from the cloth
            elif m == CLOTH:
                t_ = tint[y][x]
                for k in range(1, 5 * S):
                    if y - k >= 0 and mat[y - k][x] == STEEL:
                        t_ *= 0.35 + 0.65 * k / (5 * S); break
                col = [255 * t_ * c * (0.25 + 0.75 * lam * sh) for c in (0.165, 0.227, 0.416)]
            else:
                t_ = tint[y][x]
                col = [255 * t_ * c * (0.2 + 0.7 * lam * sh) * (1 - 0.6 * cav) for c in (0.16, 0.17, 0.20)]
            if lightx is not None and m != CLOTH:
                lx = lightx * S
                ddx, ddy = lx - x, gy - y
                dist = math.hypot(ddx, ddy, 14 * S)
                lamc = max(0.0, (nx * ddx + ny * ddy + nzv * 14 * S) / dist)
                rr = math.hypot(ddx, ddy)
                fall = 1 / (1 + (rr / (11 * S)) ** 2)
                k2 = lamc * fall
                col = [col[0] + 40 * k2, col[1] + 95 * k2, col[2] + 190 * k2]
            # hard tone map: crests clip, margins go black
            col = [255 * (1 - math.exp(-max(0.0, c) / 255 * 1.6)) / (1 - math.exp(-1.6)) for c in col]
            out_lit += bytes(max(0, min(255, int(c))) for c in col) + b"\xff"
            out_h += bytes((max(0, min(255, int(h * 180))),) * 3) + b"\xff"
            out_n += bytes((int((nx * .5 + .5) * 255), int((ny * .5 + .5) * 255), int((nzv * .5 + .5) * 255), 255))
            out_m += bytes((m * 40, 0, 0, 255))
    for suf, buf in (("lit", out_lit), ("height", out_h), ("normal", out_n), ("mat", out_m)):
        save(f"{stem}-{suf}.png", W, H, buf)


if __name__ == "__main__":
    main(sys.argv[1], json.load(open(sys.argv[2])))
