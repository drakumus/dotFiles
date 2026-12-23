#!/usr/bin/env python3
"""Procedural wood for dash buttons: dark stained oak, optionally painted
(cobalt) with wear at the edges showing the grain.
woodgen.py <out.png> <W> <H> [--paint] [seed]"""
import math, random, subprocess, sys

def vnoise(cells, seed):
    rnd = random.Random(seed); g = {}
    def r(i, j):
        if (i, j) not in g: g[(i, j)] = rnd.random()
        return g[(i, j)]
    def f(u, v):
        i, j = math.floor(u), math.floor(v); fu, fv = u - i, v - j
        fu, fv = fu * fu * (3 - 2 * fu), fv * fv * (3 - 2 * fv)
        a, b, c, d = r(i, j), r(i + 1, j), r(i, j + 1), r(i + 1, j + 1)
        return (a + (b - a) * fu) * (1 - fv) + (c + (d - c) * fu) * fv
    return f

def main(out, W, H, paint, seed):
    warp = vnoise(1, seed); fine = vnoise(1, seed + 1); knot = vnoise(1, seed + 2); wear = vnoise(1, seed + 3); brush = vnoise(1, seed + 4)
    oak_dark, oak_light = (13, 13, 16), (62, 62, 68)     # ebonised oak: charcoal, neutral
    paint_c = (34, 52, 96)           # muted, deep cobalt
    px = bytearray()
    for y in range(H):
        for x in range(W):
            # grain runs along x; rings bend with a slow warp
            u = x / W * 3.0; v = y / 9.0 + 3.2 * warp(x / 70, y / 40)
            ring = 0.5 + 0.5 * math.sin(v * 2.3 + 1.7 * knot(x / 50, y / 30))
            streak = fine(x / 3.5, y / 0.9)                  # fine fibres
            t = 0.32 * ring + 0.5 * (streak ** 1.6) + 0.18 * warp(x / 18, y / 6)   # crisper fibres
            wood = tuple(oak_dark[k] + (oak_light[k] - oak_dark[k]) * t for k in range(3))
            c = wood
            if paint:
                # paint worn through near the edges + corners, plus a few scuffs
                d = min(x, y, W - 1 - x, H - 1 - y)
                edge = max(0.0, 1 - d / 16.0)
                wv = wear(x / 9, y / 6)
                scratch = 0.5 if abs(math.sin(x * 0.11 + y * 0.9 + 3 * wear(x / 30, y / 30))) < 0.03 and wv > 0.55 else 0
                worn = edge * 1.1 + (wv - 0.5) * 0.9 + scratch - 0.42
                stroke = 0.85 + 0.25 * brush(x / 40, y / 2.2)      # brush marks along x
                lum = sum(wood) / 3 / 60                            # grain shows through thin paint
                pc = tuple(paint_c[k] * stroke * (0.55 + 0.6 * lum) for k in range(3))
                if worn < 0: c = tuple(pc[k] * 0.7 + wood[k] * 0.3 for k in range(3))     # paint soaked into the grain
                elif worn < 0.18: c = tuple(pc[k] * 0.55 + wood[k] * 0.45 for k in range(3))   # thin paint
                else: c = wood
            px += bytes((*(max(0, min(255, round(v))) for v in c), 255))
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{W}x{H}",
                    "-i", "-", "-frames:v", "1", out], input=bytes(px), check=True)

if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    main(args[0], int(args[1]), int(args[2]), "--paint" in sys.argv, int(args[3]) if len(args) > 3 else 5)
