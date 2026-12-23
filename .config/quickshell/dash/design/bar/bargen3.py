#!/usr/bin/env python3
"""Artorias' helm turned sideways into a bar: a horizontal midrib spine with
nested, overlapping leaf/feather vanes sweeping off it above and below, angled
AWAY from the screen centre (the bar unfolds from the middle like his crest);
a pointed helm-shaped crest boss at the centre; tab crystals in roundels.
Height field -> polished steel (bright ridges, dark between).

bargen3.py <out.png> <W> <H> <metal> [seed]      env SOCKETS="x1,x2,..."
metal: silver | gold
"""
import math, os, random, subprocess, sys


def main(out, W, H, metal, seed):
    rnd = random.Random(seed)
    hgt = [[0.0] * W for _ in range(H)]
    top, bot = 4, H - 5
    mid = (top + bot) / 2
    half = (bot - top) / 2
    cx0 = W / 2

    def put(x, y, v):
        if 0 <= x < W and 0 <= y < H and v > hgt[y][x]:
            hgt[y][x] = v

    def stamp(x, y, rad, amp):
        for yy in range(max(0, int(y - rad - 1)), min(H, int(y + rad + 2))):
            for xx in range(max(0, int(x - rad - 1)), min(W, int(x + rad + 2))):
                d = math.hypot(xx - x, yy - y)
                if d < rad:
                    put(xx, yy, amp * (1 - (d / rad) ** 2))

    sockets = sorted(float(v) for v in os.environ.get("SOCKETS", "").split(",") if v)

    for y in range(top, bot + 1):                  # base plate, dark between the ridges
        for x in range(W):
            hgt[y][x] = 0.12

    def blocked(x, pad=22):
        return any(abs(x - s) < pad for s in sockets) or abs(x - cx0) < 46

    # the vanes: curved, tapered blades from the spine toward the edge, sweeping away from centre
    def vane(x0, up, side, length, width):
        n = int(length * 2.2)
        for i in range(n):
            t = i / n
            # leaves the spine at a shallow angle, curls outward toward the band edge
            dx = side * (length * 0.75 * t + length * 0.25 * t * t)
            dy = (half - 1.5) * (1 - (1 - t) ** 1.7) * (-1 if up else 1)
            wdt = width * math.sin(min(1, t * 1.25) * math.pi * 0.5) * (1 - t * 0.55)   # swells, then tapers
            stamp(x0 + dx, mid + dy, max(0.7, wdt), 0.55 + 0.4 * (1 - t))
            stamp(x0 + dx, mid + dy, 0.75, 0.98 - 0.25 * t)                              # the vane's own crest

    x = 6.0
    step = 7.5
    while x < W - 6:
        side = -1 if x < cx0 else 1
        if not blocked(x):
            ln = 16 + rnd.random() * 5
            for up in (True, False):
                vane(x, up, side, ln, 2.3 + rnd.random() * 0.6)
        x += step + rnd.random() * 1.5

    # the midrib spine, polished
    for xx in range(W):
        if blocked(xx, 16):
            continue
        for dy, v in ((0, 1.0), (-1, 0.78), (1, 0.78), (-2, 0.4), (2, 0.4)):
            put(xx, int(round(mid)) + dy, v)

    # the crest boss at the centre: a pointed helm shape with nested chevrons
    for yy in range(top, bot + 1):
        for xx in range(int(cx0 - 46), int(cx0 + 47)):
            u = (xx - cx0) / 44.0                        # -1..1 across
            v = (yy - top) / (bot - top)                 # 0 top .. 1 bottom
            edge = 1 - abs(u) ** 1.6                     # pointed toward the sides
            if abs(yy - mid) < half * edge + 0.5:
                hgt[yy][xx] = 0.3
                rim = half * edge - abs(yy - mid)
                if rim < 1.6:
                    put(xx, yy, 0.85)
                # nested chevrons pointing outward from the centre
                ch = (abs(u) * 10 + abs(yy - mid) / half * 3) % 2.2
                if ch < 0.55 and abs(u) > 0.12:
                    put(xx, yy, 0.62)

    # roundels for the crystals
    for s in sockets:
        for yy in range(H):
            for xx in range(max(0, int(s - 20)), min(W, int(s + 21))):
                d = math.hypot(xx - s, yy - mid)
                if d < 13.5:
                    hgt[yy][xx] = 0.05
                elif d < 16.5:
                    put(xx, yy, 0.85 * (1 - abs(d - 15) / 1.8))

    for xx in range(W):                               # raised rims top and bottom, rolled lower edge
        put(xx, top, 0.7); put(xx, top + 1, 0.55)
        for yy in range(bot + 1, H):
            u = (yy - bot) / (H - bot)
            hgt[yy][xx] = 0.5 * math.sin(u * math.pi)

    pal = {"silver": [(6, 7, 10), (28, 32, 42), (74, 82, 100), (152, 162, 184), (232, 240, 255)],
           "gold":   [(10, 7, 3), (46, 33, 13), (110, 84, 38), (196, 160, 94), (252, 236, 190)]}[metal]

    def ramp(v):
        v = max(0.0, min(1.0, v)) * 4
        i = min(int(v), 3)
        t = v - i
        return tuple(pal[i][k] + (pal[i + 1][k] - pal[i][k]) * t for k in range(3))

    L = (-0.5, -0.75, 0.42)
    ln_ = math.sqrt(sum(c * c for c in L))
    L = tuple(c / ln_ for c in L)
    px = bytearray()
    for y in range(H):
        for x in range(W):
            if y < top - 1:
                px += b"\0\0\0\0"
                continue
            hx = hgt[y][max(x - 1, 0)] - hgt[y][min(x + 1, W - 1)]
            hy = hgt[max(y - 1, 0)][x] - hgt[min(y + 1, H - 1)][x]
            nx, ny, nz = hx * 3.6, hy * 3.6, 1.0
            nl = math.sqrt(nx * nx + ny * ny + nz * nz)
            lam = (nx * L[0] + ny * L[1] + nz * L[2]) / nl
            v = 0.0 + 0.55 * lam + 0.55 * max(0.0, hgt[y][x] - 0.1)   # polished ridges, dark between
            c = ramp(v)
            if metal == "silver":
                c = (c[0] * 0.95, c[1] * 0.99, min(255, c[2] * 1.07))
            px += bytes(round(max(0, min(255, ch))) for ch in c) + b"\xff"
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{W}x{H}",
                    "-i", "-", "-frames:v", "1", out], input=bytes(px), check=True)


if __name__ == "__main__":
    main(sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4], int(sys.argv[5]) if len(sys.argv) > 5 else 3)
