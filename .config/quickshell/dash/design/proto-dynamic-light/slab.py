#!/usr/bin/env python3
"""Lit stone slab (no tiling): a height field (rock noise + carved cracks)
lit from the upper left, damage concentrated in the bottom-right corner with a
chipped-off corner.  slab.py <out.png> <W> <H> [seed]"""
import math, random, subprocess, sys

def value_noise(cells, seed):
    rnd = random.Random(seed); g = {}
    def r(i, j):
        if (i, j) not in g: g[(i, j)] = rnd.random()
        return g[(i, j)]
    def f(u, v):
        i, j = math.floor(u), math.floor(v); fu, fv = u - i, v - j
        fu, fv = fu * fu * (3 - 2 * fu), fv * fv * (3 - 2 * fv)
        a, b, c, d = r(i, j), r(i + 1, j), r(i, j + 1), r(i + 1, j + 1)
        return (a + (b - a) * fu) * (1 - fv) + (c + (d - c) * fu) * fv
    return lambda x, y: f(x / cells, y / cells)

def main(out, W, H, seed=11):
    rnd = random.Random(seed)
    octs = [(value_noise(s, seed + i), a) for i, (s, a) in enumerate(((180, .45), (70, .25), (28, .15), (11, .1), (4, .05)))]
    hgt = [[sum(n(x, y) * a for n, a in octs) for x in range(W)] for y in range(H)]
    # damage weight: strongest at the bottom-right corner
    dmg = lambda x, y: max(0.0, 1 - math.hypot((W - x) / (W * 0.75), (H - y) / (H * 0.55)))
    def carve(x, y, depth, rad):
        for yy in range(int(y - rad - 1), int(y + rad + 2)):
            for xx in range(int(x - rad - 1), int(x + rad + 2)):
                if 0 <= xx < W and 0 <= yy < H:
                    d = math.hypot(xx - x, yy - y)
                    if d < rad + 0.5: hgt[yy][xx] -= depth * (1 - d / (rad + 0.5))
    def crack(x, y, ang, steps, depth, rad):
        for s in range(steps):
            ang += rnd.uniform(-0.38, 0.38)
            x += math.cos(ang) * 1.3; y += math.sin(ang) * 1.3
            if not (0 <= x < W and 0 <= y < H): return
            carve(x, y, depth * (1 - s / steps * 0.6), rad)
            if rnd.random() < 0.035 and steps - s > 15:
                crack(x, y, ang + rnd.choice((-1, 1)) * rnd.uniform(0.5, 1.1), rnd.randint(10, 45), depth * 0.7, max(0.6, rad * 0.7))
    # many cracks in the damaged corner, a few long ones elsewhere
    for _ in range(26):
        x, y = W - rnd.expovariate(1 / (W * 0.18)), H - rnd.expovariate(1 / (H * 0.14))
        crack(x, y, rnd.uniform(math.pi * 0.8, math.pi * 1.5), rnd.randint(30, 140), 0.22, rnd.choice((0.8, 1.2, 1.6)))
    for _ in range(5):
        crack(rnd.uniform(0, W), rnd.uniform(0, H), rnd.uniform(0, 2 * math.pi), rnd.randint(60, 220), 0.14, 0.8)
    # chipped corner: an irregular bite out of the top-right
    chip = []; wob = 1.0
    for i in range(40):            # a clean break: a few facets, not noise
        t = i / 39
        if i % 8 == 0: wob = 0.82 + 0.3 * rnd.random()
        chip.append((W - 46 * math.sin(t * math.pi / 2) * wob, 34 * math.cos(t * math.pi / 2) * wob))
    def chipped(x, y):
        y = H - 1 - y                      # chip sits on the bottom-right corner
        if x < W - 50 or y > 40: return False
        a = math.atan2(y, W - x); t = a / (math.pi / 2)
        i = min(39, max(0, round((1 - t) * 39)))
        cx, cy = chip[i]; return math.hypot(W - x, y) < math.hypot(W - cx, cy)
    L = (-0.5, -0.65, 0.58); ln = math.sqrt(sum(c * c for c in L)); L = tuple(c / ln for c in L)
    lightpos = (W * 0.18, -H * 0.15)
    base = (46, 48, 66) if "--maps" not in sys.argv else (58, 61, 84)   # albedo is unlit: a bit brighter
    if "--maps" in sys.argv:
        # unlit maps for runtime lighting: albedo (colour + cavity darkening) and
        # a tangent-space normal map (rgb = n * 0.5 + 0.5, z up)
        alb, nrm = bytearray(), bytearray()
        for y in range(H):
            for x in range(W):
                if chipped(x, y): alb += b"\0\0\0\0"; nrm += b"\x80\x80\xff\0"; continue
                hx = hgt[y][max(x - 1, 0)] - hgt[y][min(x + 1, W - 1)]
                hy = hgt[max(y - 1, 0)][x] - hgt[min(y + 1, H - 1)][x]
                k = 8.0 + 6.0 * dmg(x, y)
                nx, ny, nz = hx * k, hy * k, 1.0
                nl = math.sqrt(nx * nx + ny * ny + nz * nz); nx, ny, nz = nx / nl, ny / nl, nz / nl
                cav = 0.82 + 0.3 * hgt[y][x]
                alb += bytes((*(max(0, min(255, round(c * cav))) for c in base), 255))
                nrm += bytes((round((nx * 0.5 + 0.5) * 255), round((ny * 0.5 + 0.5) * 255), round((nz * 0.5 + 0.5) * 255), 255))
        stem = out[:-4]
        for suffix, buf in (("-albedo.png", alb), ("-normal.png", nrm)):
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{W}x{H}",
                            "-i", "-", "-frames:v", "1", stem + suffix], input=bytes(buf), check=True)
        return
    px = bytearray()
    for y in range(H):
        for x in range(W):
            if chipped(x, y): px += b"\0\0\0\0"; continue
            hx = hgt[y][max(x - 1, 0)] - hgt[y][min(x + 1, W - 1)]
            hy = hgt[max(y - 1, 0)][x] - hgt[min(y + 1, H - 1)][x]
            k = 8.0 + 6.0 * dmg(x, y)                     # rougher where damaged
            nx, ny, nz = hx * k, hy * k, 1.0
            nl = math.sqrt(nx * nx + ny * ny + nz * nz)
            lam = max(0.0, (nx * L[0] + ny * L[1] + nz * L[2]) / nl)
            fall = 1 / (1 + (math.hypot(x - lightpos[0], y - lightpos[1]) / (H * 0.9)) ** 2)
            s = (0.30 + 1.0 * lam) * (0.42 + 0.85 * fall)
            s *= 0.9 + 0.2 * hgt[y][x]                   # cavities a touch darker
            px += bytes((*(max(0, min(255, round(c * s))) for c in base), 255))
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{W}x{H}",
                    "-i", "-", "-frames:v", "1", out], input=bytes(px), check=True)

if __name__ == "__main__":
    main(sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]) if len(sys.argv) > 4 else 11)
