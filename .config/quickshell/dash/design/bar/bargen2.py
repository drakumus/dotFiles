#!/usr/bin/env python3
"""Artorias-style armoured bar: plate segments (lames) divided by raised seams,
each segment framed by raised rims and filled with packed whorls + combed flow
lines streaming between them (after his chest plate); tab crystals sit in raised
roundels (after his belt medallions). Height field -> lit steel.

bargen2.py <out.png> <W> <H> <metal> [seed]      env SOCKETS="x1,x2,..."
metal: silver | gold | steel-gold (steel plate, gold rims/roundels)
"""
import math, os, random, subprocess, sys


def main(out, W, H, metal, seed):
    rnd = random.Random(seed)
    hgt = [[0.0] * W for _ in range(H)]
    acc = [[0.0] * W for _ in range(H)]      # 1 where the "accent" metal applies (rims, roundels)
    top, bot = 4, H - 5
    mid = (top + bot) / 2

    def put(x, y, v, accent=False):
        if 0 <= x < W and 0 <= y < H and v > hgt[y][x]:
            hgt[y][x] = v
            if accent:
                acc[y][x] = 1.0

    def stamp(x, y, rad, amp, accent=False):
        for yy in range(max(0, int(y - rad - 1)), min(H, int(y + rad + 2))):
            for xx in range(max(0, int(x - rad - 1)), min(W, int(x + rad + 2))):
                d = math.hypot(xx - x, yy - y)
                if d < rad:
                    put(xx, yy, amp * (1 - (d / rad) ** 2), accent)

    sockets = sorted(float(v) for v in os.environ.get("SOCKETS", "").split(",") if v)

    # base plate (slightly domed across its height)
    for y in range(top, bot + 1):
        dome = 0.22 + 0.08 * math.sin((y - top) / (bot - top) * math.pi)
        for x in range(W):
            hgt[y][x] = dome

    # segment boundaries: irregular lame widths, never through a socket
    cuts, x = [0], 0.0
    while x < W:
        x += 150 + rnd.random() * 110
        if any(abs(x - s) < 30 for s in sockets):
            x += 34
        if x < W - 60:
            cuts.append(x)
    cuts.append(W)

    whorl_cells = []
    for a, b in zip(cuts, cuts[1:]):
        # raised rims top and bottom of the segment
        for xx in range(int(a) + 2, int(b) - 1):
            for yy, h in ((top + 1, 0.62), (top + 2, 0.5), (bot - 1, 0.62), (bot - 2, 0.5)):
                put(xx, yy, h, True)
        # the seam: a dark gap then a raised lip
        for yy in range(top, bot + 1):
            hgt[yy][int(a)] = 0.0
            if int(a) + 1 < W:
                hgt[yy][int(a) + 1] = 0.05
            put(int(a) + 2, yy, 0.7, True)
            put(int(b) - 1, yy, 0.55, True)
        # packed whorls inside the segment (skip roundel areas)
        xx = a + 10
        while xx < b - 10:
            if any(abs(xx - s) < 24 for s in sockets):
                xx += 6
                continue
            r = 5.5 + rnd.random() * 5.5
            cy = top + 4 + r * 0.8 + rnd.random() * max(0.1, (bot - top - 8 - r * 1.6))
            whorl_cells.append((xx + r, cy, r))
            xx += r * 2 + 3 + rnd.random() * 8

    # whorls: tight spirals, 2-3 turns, raised ridge
    for cx, cy, r in whorl_cells:
        turns = 2.0 + rnd.random() * 0.8
        dirn = 1 if rnd.random() < 0.5 else -1
        a0 = rnd.random() * 2 * math.pi
        n = int(60 * turns)
        for i in range(n):
            t = i / n
            ang = a0 + dirn * t * turns * 2 * math.pi
            rr = r * (1 - 0.88 * t)
            stamp(cx + math.cos(ang) * rr, cy + math.sin(ang) * rr * 0.85, 1.35, 0.95)
        stamp(cx, cy, 1.4, 1.0)                     # the curl's tight centre

    def near_whorl(x, y, pad):
        for cx, cy, r in whorl_cells:
            if abs(cx - x) < r + pad and math.hypot(cx - x, (cy - y) / 0.85) < r + pad:
                return True
        return False

    # combed flow lines streaming between the whorls (parallel, wavy, broken around curls)
    phase = rnd.random() * 6
    for k, y0 in enumerate(range(top + 5, bot - 3, 3)):
        for xx in range(W):
            y = y0 + 1.6 * math.sin(xx * 0.035 + phase + k * 0.6) + 1.0 * math.sin(xx * 0.011 + k)
            yi = int(round(y))
            if top + 3 < yi < bot - 3 and not near_whorl(xx, yi, 1.6) and not any(abs(xx - s) < 18 for s in sockets) \
                    and not any(abs(xx - c) < 4 for c in cuts):
                put(xx, yi, 0.48)
                put(xx, yi - 1, 0.36)

    # roundels for the crystals: raised ring + a lobed collar (belt medallions)
    for s in sockets:
        for yy in range(H):
            for xx in range(max(0, int(s - 20)), min(W, int(s + 21))):
                d = math.hypot(xx - s, (yy - mid) * 1.0)
                ang = math.atan2(yy - mid, xx - s)
                lobe = 1.2 * math.cos(ang * 4)
                if d < 13.5:
                    hgt[yy][xx] = 0.06                 # the seat the crystal sits in
                elif d < 16 + lobe:
                    put(xx, yy, 0.82 * (1 - abs(d - (14.8 + lobe * 0.5)) / 2.2), True)
                elif d < 18 + lobe:
                    put(xx, yy, 0.3, True)

    # rolled bottom edge
    for xx in range(W):
        for yy in range(bot + 1, H):
            u = (yy - bot) / (H - bot)
            hgt[yy][xx] = 0.5 * math.sin(u * math.pi)
            acc[yy][xx] = 1.0

    pals = {"silver": [(8, 9, 13), (34, 38, 50), (78, 86, 104), (150, 160, 182), (220, 230, 248)],
            "gold":   [(12, 9, 4), (52, 38, 16), (112, 86, 40), (192, 156, 92), (248, 230, 182)]}

    def ramp(pal, v):
        v = max(0.0, min(1.0, v)) * 4
        i = min(int(v), 3)
        t = v - i
        return tuple(pal[i][k] + (pal[i + 1][k] - pal[i][k]) * t for k in range(3))

    L = (-0.55, -0.72, 0.42)
    ln = math.sqrt(sum(c * c for c in L))
    L = tuple(c / ln for c in L)
    px = bytearray()
    for y in range(H):
        for x in range(W):
            if y < top - 1:
                px += b"\0\0\0\0"
                continue
            hx = hgt[y][max(x - 1, 0)] - hgt[y][min(x + 1, W - 1)]
            hy = hgt[max(y - 1, 0)][x] - hgt[min(y + 1, H - 1)][x]
            nx, ny, nz = hx * 3.4, hy * 3.4, 1.0
            nl = math.sqrt(nx * nx + ny * ny + nz * nz)
            lam = (nx * L[0] + ny * L[1] + nz * L[2]) / nl
            v = 0.02 + 0.6 * lam + 0.45 * max(0.0, hgt[y][x] - 0.18)
            if metal == "steel-gold":
                c = ramp(pals["gold"], v) if acc[y][x] else ramp(pals["silver"], v * 0.92)
            else:
                c = ramp(pals[metal], v)
            if metal != "gold":                         # cool blue cast on steel highlights (cloth reflections)
                c = (c[0] * 0.96, c[1] * 0.99, min(255, c[2] * 1.06))
            px += bytes(round(max(0, min(255, ch))) for ch in c) + b"\xff"
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{W}x{H}",
                    "-i", "-", "-frames:v", "1", out], input=bytes(px), check=True)


if __name__ == "__main__":
    main(sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4], int(sys.argv[5]) if len(sys.argv) > 5 else 3)
