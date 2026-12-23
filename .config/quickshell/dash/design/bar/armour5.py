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
        out = max(0.0, X0 - x, x - X1)
        dg = min([abs(x - g) for g in gems] or [99 * S])
        sag = 4 * S * min(1.0, dg / (30 * S)) - 3 * S          # pinches up under gems, sags between
        hem = cloth_bot + sag + 2.5 * S * (clump.fbm(x / (9 * S), 1.7, 3) - 0.5) * 2 - out * 0.3 + tatter[x]
        ystart = 4 * S + out * 0.9
        for y in range(int(ystart), min(H, int(hem))):
            fold = 0.5 + 0.5 * math.sin(x / (4.5 * S) + 3 * clump(x / (14 * S), 7.7))
            hgt[y][x] = 0.03 * fold
            mat[y][x] = CLOTH
            fray = 0.7 if y > hem - tatter[x] - 2 * S else 1.0
            tint[y][x] = (0.55 + 0.45 * fold) * fray

    # ---------------- lames: stacked, tilted outward, each sitting over the next ----------------
    lames = [(2, 19), (14, 32), (27, 45)]
    Z = [0.55, 0.28, 0.0]
    segs = [X0] + gems + [X1]
    edge_n = Noise(seed + 3)

    def lame_bounds(k, y):
        yt, yb = lames[k][0] * S, lames[k][1] * S
        v = (y - yt) / (yb - yt)
        point = 3 * S * math.sin(max(0.0, min(1.0, v)) * math.pi)
        return X0 + (2 - k) * 6 * S - point * 0 - 6 * S * (1 - v) * 0, X1 - (2 - k) * 6 * S + point * 0

    def lame_bottom(k, x):
        yb = lames[k][1] * S
        dg = min([abs(x - g) for g in gems] or [99 * S])
        tab = 2.2 * S * max(0.0, 1 - dg / (14 * S))          # a tab dipping under each gem
        return yb + tab - 1.5 * S + 3 * S * (edge_n(x / (20 * S), k * 3.1) - 0.5)

    for k in range(len(lames) - 1, -1, -1):
        yt = lames[k][0] * S
        for x in range(W):
            yb = lame_bottom(k, x)
            for y in range(int(yt), min(H, int(yb) + 1)):
                l, r = lame_bounds(k, y)
                # rounded ends stepping out plate by plate
                cr = 5 * S
                if x < l + cr or x > r - cr:
                    ex = (l + cr - x) if x < l + cr else (x - (r - cr))
                    ey = max(0.0, cr - (yb - y))
                    if math.hypot(ex, ey) > cr:
                        continue
                if not (l <= x <= r):
                    continue
                bead = 2.4 * S
                v = (y - yt) / max(1, (yb - bead - yt))
                if y > yb - bead:
                    d = (y - (yb - bead / 2)) / (bead / 2)
                    h = Z[k] + 0.55 + 0.10 * math.sqrt(max(0.0, 1 - d * d))
                else:
                    c = math.sqrt(max(0.0, 1 - (2 * v - 1) ** 2))
                    h = Z[k] + 0.10 * c + 0.48 * v             # tilted shell: recessed top, proud bottom
                e = min(x - l, r - x)
                if e < 2 * S:
                    h -= 0.2 * (1 - e / (2 * S))
                put(x, y, h, STEEL, 1.0)

    # ---------------- cartouche panels of spiral relief on the top lame ----------------
    boss_hw = 14 * S
    warp = Noise(seed + 13)
    yt0, yb0 = lames[0][0] * S + 2 * S, lames[0][1] * S - 4.5 * S
    runs = list(zip(segs, segs[1:]))
    for pi_, (a_, b_) in enumerate(runs):
        p0 = a_ + (boss_hw + 3 * S if a_ in gems else 8 * S)
        p1 = b_ - (boss_hw + 3 * S if b_ in gems else 8 * S)
        if p1 - p0 < 10 * S:
            continue
        prng = random.Random(seed * 50 + pi_)
        seeds = []
        for _ in range(max(2, int((p1 - p0) / (9 * S)))):
            seeds.append((p0 + prng.random() * (p1 - p0), yt0 + prng.random() * (yb0 - yt0),
                          prng.choice([-1, 1]) * (2.2 + prng.random() * 1.5), prng.random() * 6.28))
        for y in range(int(yt0), int(yb0) + 1):
            for x in range(int(p0), int(p1) + 1):
                if mat[y][x] != STEEL:
                    continue
                e = min(x - p0, p1 - x, y - yt0, yb0 - y)
                if e < 1.4 * S:                                   # the cartouche's plain raised frame
                    hgt[y][x] += 0.12 * math.sin(e / (1.4 * S) * math.pi)
                    continue
                wx = x + 2.5 * S * (warp(x / (6 * S), y / (6 * S)) - 0.5)
                wy = y + 2.5 * S * (warp(x / (6 * S) + 9, y / (6 * S)) - 0.5)
                best = -1.0
                for sx, sy, kk, ph in seeds:
                    dx, dy = wx - sx, wy - sy
                    rr = math.hypot(dx, dy) + 0.5
                    v = math.sin(math.atan2(dy, dx) + kk * math.log(rr / S) * 2.2 + ph) * math.exp(-rr / (9 * S))
                    best = max(best, v)
                ridge = max(0.0, min(1.0, (best - 0.25) * 4))
                hgt[y][x] += -0.05 + 0.11 * ridge               # recessed ground, raised scroll

    # ---------------- gem bosses: faceted chest-plate shape with a keel, forged ring, rivets ----------------
    ytop_b, yshoulder, ytip = 1 * S, 24 * S, 42 * S
    Rg = spec.get("gem_r", 11.5) * S
    for g in gems:
        for y in range(int(ytop_b), int(ytip) + 1):
            if y <= yshoulder:
                hw = boss_hw
            else:
                hw = boss_hw * (1 - (y - yshoulder) / (ytip - yshoulder))
            for x in range(int(g - hw) - 1, int(g + hw) + 2):
                dx = x - g
                if abs(dx) > hw or not 0 <= x < W or y >= H:
                    continue
                e = min(hw - abs(dx), y - ytop_b) if y <= yshoulder else min((hw - abs(dx)) * 0.85, y - ytop_b)
                h = 1.25 - 0.22 * abs(dx) / boss_hw - 0.10 * (y - ytop_b) / (ytip - ytop_b)   # planar facets + keel
                if e < 1.8 * S:
                    h = 1.05 + 0.18 * math.sin(e / (1.8 * S) * math.pi * 0.9)
                d = math.hypot(dx, y - gy)
                if d < Rg:
                    h = 0.85
                elif d < Rg + 3.4 * S:
                    u = (d - Rg) / (3.4 * S)
                    h = 1.30 + 0.16 * math.sin(u * math.pi)                   # thick torus ring
                put(x, y, h, STEEL, 1.0)
        for rx in (g - 8 * S, g + 8 * S):                                    # two rivets low on the boss
            ry = gy + Rg + 6.5 * S
            for y in range(int(ry - 2 * S), int(ry + 2 * S) + 1):
                for x in range(int(rx - 2 * S), int(rx + 2 * S) + 1):
                    d = math.hypot(x - rx, y - ry)
                    if d < 1.4 * S and 0 <= y < H and mat[y][x] == STEEL:
                        hgt[y][x] = max(hgt[y][x], 1.25 + 0.16 * math.sqrt(1 - (d / (1.4 * S)) ** 2))

    # pits
    prng = random.Random(seed + 404)
    for _ in range(int(W * H / 900)):
        px_, py_ = prng.uniform(0, W), prng.uniform(0, H)
        r = prng.uniform(0.5, 1.2) * S
        for y in range(int(py_ - r), int(py_ + r) + 1):
            for x in range(int(px_ - r), int(px_ + r) + 1):
                if 0 <= x < W and 0 <= y < H and mat[y][x] == STEEL and math.hypot(x - px_, y - py_) < r:
                    hgt[y][x] -= 0.03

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
                env = 0.03 + 0.50 * max(0.0, -ry - 0.10) ** 1.8
                polish = 0.15 + 0.85 * cvx
                sc = scratch(x / (9 * S), y / (0.3 * S))
                env *= 0.4 + 0.6 * polish
                spc = (ndh ** 90) * 2.6 * polish * (0.6 + 0.8 * sc)
                st = stain.fbm(x / (26 * S), y / (26 * S), 3)
                base = (0.32, 0.34, 0.38)
                warm = max(0.0, st - 0.55) * 1.4 * cav
                alb = (base[0] + 0.10 * warm, base[1] + 0.03 * warm, base[2] - 0.06 * warm)
                dirt = 1 - 0.9 * cav
                col = [255 * tint[y][x] * dirt * (alb[c] * (0.10 + 0.45 * lam * sh) + (env * sh * 0.85 + spc * sh) * (0.85 + 0.15 * alb[c]))
                       for c in range(3)]
                # cool cast from the cloth
                col[2] += 10 * env
            elif m == CLOTH:
                t_ = tint[y][x]
                for k in range(1, 5 * S):
                    if y - k >= 0 and mat[y - k][x] == STEEL:
                        t_ *= 0.35 + 0.65 * k / (5 * S); break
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
