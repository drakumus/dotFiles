#!/usr/bin/env python3
"""Armoured bar band: a steel plate with repousse (embossed) swirling
scrollwork, hammered texture, a rolled bottom edge, lit from the upper left.
Height field -> normals -> shading.  bargen.py <out.png> <W> <H> <metal> [seed]
metal: silver | gold.  Sockets for the tab crystals are left as shallow dishes
at the x positions given in the SOCKETS env var (comma list), if any."""
import math, os, random, subprocess, sys


def main(out, W, H, metal, seed):
    rnd = random.Random(seed)
    hgt = [[0.0] * W for _ in range(H)]

    def stamp(x, y, rad, amp):                      # a soft raised dot (ridge segment)
        for yy in range(max(0, int(y - rad - 1)), min(H, int(y + rad + 2))):
            for xx in range(max(0, int(x - rad - 1)), min(W, int(x + rad + 2))):
                d = math.hypot(xx - x, yy - y)
                if d < rad:
                    hgt[yy][xx] = max(hgt[yy][xx], amp * (1 - (d / rad) ** 2))

    def scroll(cx, cy, r0, turns, dirn, thick):    # a tapering spiral: the repousse swirl
        n = int(70 * turns)
        for i in range(n):
            t = i / n
            a = dirn * t * turns * 2 * math.pi
            r = r0 * (1 - 0.82 * t)
            stamp(cx + math.cos(a) * r, cy + math.sin(a) * r * 0.75, thick * (1 - 0.5 * t), 1.0)

    def stem(x0, x1, y0, amp):                      # a flowing stem linking scrolls
        n = int(abs(x1 - x0) * 1.2)
        for i in range(n):
            t = i / n
            stamp(x0 + (x1 - x0) * t, y0 + math.sin(t * math.pi * 2) * amp, 1.6, 0.9)

    top, bot = 3, H - 6
    for y in range(H):                              # plate
        for x in range(W):
            if top <= y <= bot:
                hgt[y][x] = 0.25
    for _ in range(W * H // 40):                    # hammer dimples
        dx, dy, dr = rnd.uniform(0, W), rnd.uniform(top, bot), rnd.uniform(1.5, 3.5)
        for yy in range(max(top, int(dy - dr)), min(bot, int(dy + dr) + 1)):
            for xx in range(max(0, int(dx - dr)), min(W, int(dx + dr) + 1)):
                d = math.hypot(xx - dx, yy - dy)
                if d < dr: hgt[yy][xx] -= 0.035 * (1 - d / dr)
    for x in range(W):                              # rolled bead along the bottom
        for y in range(bot, H):
            u = (y - bot) / (H - bot)
            hgt[y][x] = 0.55 * math.sin(u * math.pi)

    sockets = [float(v) for v in os.environ.get("SOCKETS", "").split(",") if v]
    mid = (top + bot) / 2
    def leaf(x0, y0, ang, ln, wd):                  # a filled lens-shaped leaf with a midrib
        for i in range(int(ln * 3)):
            t = i / (ln * 3); w = math.sin(t * math.pi) * wd
            cx, cy = x0 + math.cos(ang) * ln * t, y0 + math.sin(ang) * ln * t
            stamp(cx, cy, max(0.6, w), 0.75)
            stamp(cx, cy, 0.7, 0.95)
    x = 26.0
    up = True
    amp = (bot - top) * 0.22
    while x < W - 26:
        if any(abs(x - s) < 26 for s in sockets):
            x += 6; continue
        seg = 34 + rnd.random() * 16                 # one wave of the vine
        n = int(seg * 1.5)
        for i in range(n):                           # the stem
            t = i / n
            stamp(x + seg * t, mid + math.sin(t * math.pi) * amp * (1 if up else -1), 1.5, 0.95)
        # a big spiral curling off the crest, toward the band edge
        r = (bot - top) * (0.24 + rnd.random() * 0.06)
        cxs, cys = x + seg * 0.55, mid + (amp + r * 0.35) * (1 if up else -1)
        scroll(cxs, cys, r, 1.55, 1 if up else -1, 1.7)
        # a leaf in the trough, pointing back
        leaf(x + seg * 0.15, mid - amp * 0.4 * (1 if up else -1), math.pi + (0.5 if up else -0.5), seg * 0.32, 2.1)
        x += seg
        up = not up
    for s in sockets:                               # shallow dish + raised ring for each crystal
        for y in range(H):
            for xx in range(max(0, int(s - 18)), min(W, int(s + 19))):
                d = math.hypot(xx - s, y - mid)
                if d < 13:
                    hgt[y][xx] = 0.05
                elif d < 15.5:
                    hgt[y][xx] = max(hgt[y][xx], 0.7 * (1 - abs(d - 14.2) / 1.3))

    pal = {"silver": [(10, 11, 15), (40, 44, 54), (84, 90, 104), (150, 158, 174), (225, 230, 242)],
           "gold":   [(14, 10, 5), (58, 42, 18), (118, 90, 44), (196, 160, 96), (250, 232, 186)]}[metal]

    def ramp(v):
        v = max(0.0, min(1.0, v)) * 4
        i = min(int(v), 3)
        t = v - i
        return tuple(round(pal[i][k] + (pal[i + 1][k] - pal[i][k]) * t) for k in range(3))

    L = (-0.55, -0.7, 0.45)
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
            nx, ny, nz = hx * 3.2, hy * 3.2, 1.0
            nl = math.sqrt(nx * nx + ny * ny + nz * nz)
            lam = (nx * L[0] + ny * L[1] + nz * L[2]) / nl
            v = 0.02 + 0.58 * lam + 0.42 * max(0.0, hgt[y][x] - 0.2)
            v *= 0.82 + 0.18 * (1 - x / W)
            px += bytes((*ramp(v), 255))
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{W}x{H}",
                    "-i", "-", "-frames:v", "1", out], input=bytes(px), check=True)


if __name__ == "__main__":
    main(sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4], int(sys.argv[5]) if len(sys.argv) > 5 else 3)
