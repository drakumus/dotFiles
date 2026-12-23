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
    cloth_bot = spec.get("cloth", 56) * S
    for x in range(W):
        out = max(0.0, X0 - x, x - X1)
        hang = cloth_bot - 6 * S * clump(x / (6 * S), 1.7) ** 1.5 - out * 0.35
        c2 = clump(x / (0.8 * S), 5.1)
        hang += (c2 ** 3) * 7 * S if c2 > 0.5 else 0      # loose fibres
        ystart = 4 * S + out * 0.9
        for y in range(int(ystart), min(H, int(hang))):
            fold = nz.fbm(x / (7 * S), y / (30 * S), 3)
            fib = math.sin(x * 2.4 / S) * 0.5 + 0.5
            hgt[y][x] = 0.05 * fold
            mat[y][x] = CLOTH
            tint[y][x] = (0.45 + 0.9 * fold) * (0.85 + 0.15 * fib) * (0.75 if y > hang - 3 * S else 1.0)

    # ---------------- lames: stacked, each over the one below ----------------
    lames = [(2, 18), (15, 31), (28, 44)]            # logical y ranges; drawn bottom first
    segs = [X0] + gems + [X1]

    def lame_bounds(k, x, y):
        """x-extent for lame k at row y: narrower going down, pointed ends."""
        yt, yb = lames[k][0] * S, lames[k][1] * S
        v = (y - yt) / (yb - yt)
        point = 5 * S * (1 - abs(v - 0.5) * 2)
        return X0 + k * 7 * S - point, X1 - k * 7 * S + point

    def lame_bottom(k, x):
        yb = lames[k][1] * S
        # gently arched between gems (edge lifts in the middle of each run)
        for a, b in zip(segs, segs[1:]):
            if a <= x <= b:
                t = (x - a) / max(1, b - a)
                return yb - 2.2 * S * math.sin(t * math.pi)
        return yb

    for k in range(len(lames) - 1, -1, -1):
        yt = lames[k][0] * S
        for x in range(W):
            yb = lame_bottom(k, x)
            # shingle tilt: each run between gems tilts a little differently
            ti = 0.0
            for i, (a, b) in enumerate(zip(segs, segs[1:])):
                if a <= x <= b:
                    ti = (0.05 if (i + k) % 2 else -0.05) * ((x - a) / max(1, b - a) - 0.5)
            for y in range(int(yt), min(H, int(yb) + 1)):
                l, r = lame_bounds(k, x, y)
                if not (l <= x <= r):
                    continue
                bead = 2.4 * S
                v = (y - yt) / max(1, (yb - bead - yt))
                if y > yb - bead:                          # rolled bead on the lower edge
                    d = (y - (yb - bead / 2)) / (bead / 2)
                    h = 0.62 + 0.16 * math.sqrt(max(0.0, 1 - d * d))
                else:
                    c = math.sqrt(max(0.0, 1 - (2 * v - 1) ** 2))
                    h = 0.22 + 0.30 * c + 0.12 * v       # convex shell rising toward the bead
                # end bevel
                e = min(x - l, r - x)
                if e < 2 * S:
                    h -= 0.25 * (1 - e / (2 * S))
                put(x, y, h + ti, STEEL, 0.95 - 0.06 * k)

    # ---------------- filigree on lames 0 and 1, mirrored about each gem ----------------
    rel = [[0.0] * W for _ in range(H)]

    def stroke(x, y, r):                           # sharp plateau
        for yy in range(max(0, int(y - r - 2)), min(H, int(y + r + 3))):
            for xx in range(max(0, int(x - r - 2)), min(W, int(x + r + 3))):
                d = math.hypot(xx - x, yy - y)
                v = 0.075 * max(0.0, min(1.0, (r - d) / (0.45 * S) + 0.5))
                if v > rel[yy][xx]:
                    rel[yy][xx] = v

    boss_hw = 16 * S
    for gi, g in enumerate(gems):
        prng = random.Random(seed * 100 + gi)
        left_room = (g - segs[gi]) / 2 if gi > 0 else g - X0
        right_room = (segs[gi + 2] - g) / 2 if gi + 2 < len(segs) - 1 else X1 - g
        for k in (0, 1):
            yt, yb = lames[k][0] * S, lames[k][1] * S - 2.6 * S
            yc = (yt + yb) / 2
            amp = (yb - yt) * 0.22
            sc_r = (yb - yt) * (0.30 + 0.08 * prng.random())
            sc_dir = prng.choice([-1, 1])
            leaf_at = 0.3 + 0.3 * prng.random()
            for side, room in ((-1, left_room), (1, right_room)):
                u0, u1 = boss_hw + 1.5 * S, room - 1 * S
                if u1 - u0 < 6 * S:
                    continue
                n = int((u1 - u0) * 1.5)
                pts = []
                for i in range(n + 1):                 # the stem: one gentle wave
                    t = i / n
                    pts.append((u0 + (u1 - u0 - sc_r) * t, yc + amp * math.sin(t * math.pi) * sc_dir))
                for (u, y) in pts:
                    stroke(g + side * u, y, 0.75 * S)
                # C-scroll at the outer end, curling toward the lame edge
                cx, cy = u1 - sc_r, yc
                for i in range(140):
                    t = i / 140
                    a = math.pi * (1 - 1.7 * t) * 1.0
                    rr = sc_r * (1 - 0.72 * t)
                    stroke(g + side * (cx + math.cos(a) * rr * -1 + sc_r), cy + sc_dir * -math.sin(a) * rr, (0.75 - 0.3 * t) * S)
                # a tapered leaf tendril off the stem toward the other edge
                lu = u0 + (u1 - u0) * leaf_at
                ly = yc + amp * math.sin(leaf_at * math.pi) * sc_dir
                for i in range(40):
                    t = i / 40
                    stroke(g + side * (lu + 5 * S * t), ly - sc_dir * (yb - yt) * 0.38 * math.sin(t * 1.4),
                           max(0.35 * S, 1.1 * S * math.sin(t * math.pi) * (1 - 0.3 * t)))
    for y in range(H):
        for x in range(W):
            if rel[y][x] > 0 and mat[y][x] == STEEL:
                hgt[y][x] += rel[y][x]

    # ---------------- gem bosses: heater shapes with a crest ridge ----------------
    ytop_b, yshoulder, ytip = 1 * S, 26 * S, 47 * S
    Rg = spec.get("gem_r", 11.5) * S
    for g in gems:
        for y in range(int(ytop_b), int(ytip) + 1):
            if y <= yshoulder:
                hw = boss_hw
            else:
                t = (y - yshoulder) / (ytip - yshoulder)
                hw = boss_hw * math.sqrt(max(0.0, 1 - t ** 1.7))
            for x in range(int(g - hw) - 1, int(g + hw) + 2):
                dx = x - g
                if abs(dx) > hw or not 0 <= x < W or y >= H:
                    continue
                e = min(hw - abs(dx), y - ytop_b, (ytip - y) * 0.7 if y > yshoulder else 99)
                q = dx / max(1, hw)
                h = 0.80 + 0.32 * math.sqrt(max(0.0, 1 - q * q))
                h += 0.10 * max(0.0, 1 - abs(dx) / (2.2 * S))                      # crest ridge
                if e < 2.2 * S:
                    h = 0.80 + 0.22 * math.sin(e / (2.2 * S) * math.pi * 0.9)      # rolled rim
                elif e < 3.2 * S:
                    h -= 0.06                                                   # inset groove
                d = math.hypot(dx, y - gy)
                if d < Rg + 3 * S:                                              # the bezel
                    if d < Rg:
                        h = 0.62
                    else:
                        h = 1.08 + 0.10 * math.sin((d - Rg) / (3 * S) * math.pi)
                put(x, y, h, STEEL, 1.0)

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
            if m == STEEL:
                # reflection of a dim environment with a bright overhead band
                ry, rz = 2 * nzv * ny, 2 * nzv * nzv - 1
                env = 0.03 + 0.55 * max(0.0, -ry - 0.05) ** 1.6 + 0.10 * max(0.0, rz) ** 4
                polish = 0.55 + 0.45 * cvx
                sc = scratch(x / (9 * S), y / (0.35 * S))
                spc = (ndh ** 70) * 2.4 * polish * (0.8 + 0.4 * sc)
                st = stain.fbm(x / (26 * S), y / (26 * S), 3)
                base = (0.58, 0.61, 0.66)
                warm = max(0.0, st - 0.55) * 1.4 * cav
                alb = (base[0] + 0.10 * warm, base[1] + 0.03 * warm, base[2] - 0.06 * warm)
                dirt = 1 - 0.85 * cav
                col = [255 * tint[y][x] * dirt * (alb[c] * (0.06 + 0.32 * lam * sh) + (env * sh * 0.85 + spc * sh) * (0.85 + 0.15 * alb[c]))
                       for c in range(3)]
                # cool cast from the cloth
                col[2] += 10 * env
            elif m == CLOTH:
                t_ = tint[y][x]
                col = [255 * t_ * c * (0.25 + 0.75 * lam * sh) for c in (0.10, 0.20, 0.52)]
            else:
                t_ = tint[y][x]
                col = [255 * t_ * c * (0.2 + 0.7 * lam * sh) * (1 - 0.6 * cav) for c in (0.16, 0.17, 0.20)]
            if lightx is not None and m != CLOTH:
                lx = lightx * S
                ddx, ddy = lx - x, gy - y
                dist = math.hypot(ddx, ddy, 14 * S)
                lamc = max(0.0, (nx * ddx + ny * ddy + nzv * 14 * S) / dist)
                rr = math.hypot(ddx, ddy)
                fall = 1 / (1 + (rr / (20 * S)) ** 2) + 0.2 / (1 + (rr / (55 * S)) ** 2)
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
