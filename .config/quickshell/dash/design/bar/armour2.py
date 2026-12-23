#!/usr/bin/env python3
"""Layered, mixed-material armour piece for the bar (after Artorias: angled
overlapping arm lames, belt medallions, leather straps, tattered cobalt cape).

Layers back to front:
  cloth   cobalt weave, folds, frayed hang below the lames + trailing tails
  lames   angled overlapping steel plates (slanted seams, pointed lower edge,
          rolled rims), drawn right-to-left so each overlaps the next
  relief  ONE continuous design: two vines interlacing across the lames, each
          wrapping over one gem and under the next, crossing mid-gap, with a
          spiral curling into each free space (varied per gap)
  roundel steel belt medallions holding the crystals (all one material)
  straps  stitched leather straps with steel buckles at the joins
  plaque  slate in a riveted steel frame (the clock)
Writes <stem>-lit.png (pre-lit preview) and <stem>-{height,normal,albedo,mat}.png.

armour2.py <stem> <spec.json>
"""
import json, math, random, subprocess, sys

STEEL, LEATHER, CLOTH, STONE, BRASS = 1, 2, 3, 4, 5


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
    W, H = int(spec["w"] * S), int(spec.get("h", 56) * S)
    rnd = random.Random(spec.get("seed", 1))
    nz = Noise(spec.get("seed", 1))
    top, bot = 3 * S, 45 * S                 # the bar band; cloth may hang below bot
    mid = (top + bot) / 2
    hgt = [[0.0] * W for _ in range(H)]
    mat = [[0] * W for _ in range(H)]
    alb = [[(0, 0, 0)] * W for _ in range(H)]
    sockets = [s * S for s in spec["sockets"]]
    straps = [s * S for s in spec.get("straps", [])]
    plaque = [p * S for p in spec["plaque"]] if spec.get("plaque") else None
    slant = 0.32

    # ---------------- cloth ----------------
    tails = spec.get("tails", [])                      # [[x0, x1, depth], ...] logical
    clump = Noise(spec.get("seed", 1) + 31)
    for x in range(W):
        hang = bot - 1 * S                              # hidden behind the lames except in the notches
        for t0, t1, dep in tails:
            if t0 * S <= x <= t1 * S:
                u = (x - t0 * S) / max(1, (t1 - t0) * S)
                hang = max(hang, bot + dep * S * math.sin(u * math.pi) ** 0.7 * (0.55 + 0.45 * clump(x / (4 * S), 9)))
        hang += 4.0 * S * clump(x / (3.5 * S), 1.7) ** 2.2   # a ragged, clumped hem
        c2 = clump(x / (0.9 * S), 5.1)
        strand = (c2 ** 4) * 6 * S if c2 > 0.55 else 0  # the odd loose thread
        hang += strand
        for y in range(top, min(H, int(hang))):
            fold = nz.fbm(x / (9 * S), 0.5, 3)
            weave = math.sin(x * 2.1 / S * 1.6) * math.sin(y * 2.1 / S * 1.6)
            hgt[y][x] = 0.02 + 0.08 * fold + 0.012 * weave
            fray = 1.0 if y < hang - strand else 0.7
            k = (0.55 + 0.6 * fold) * (0.9 + 0.1 * weave) * fray
            alb[y][x] = (26 * k, 52 * k, 122 * k)
            mat[y][x] = CLOTH

    # ---------------- lames ----------------
    # boundaries: seams at the midpoints between sockets (+ the piece's ends)
    ends = spec["lames"]                               # [left_end, right_end] logical
    seams = [ends[0] * S] + [(a + b) / 2 for a, b in zip(sockets, sockets[1:])] + [ends[1] * S]
    ov = 4 * S
    dimple = Noise(spec.get("seed", 1) + 7)
    lame_rects = []
    for i in range(len(sockets) - 1, -1, -1):          # right to left: each overlaps its right neighbour
        xl, xr = seams[i], seams[i + 1] + (ov if i < len(sockets) - 1 else 0)
        xc, hw = (xl + xr) / 2, (xr - xl) / 2
        lame_rects.append((xl, xr))
        for y in range(top, min(H, bot + 4 * S)):
            off = slant * (y - mid)
            l, r = xl + off, xr + off
            for x in range(max(0, int(l)), min(W, int(r) + 1)):
                tip = 1 - abs(x - xc) / hw                       # pointed lower edge
                ybot = bot - 3 * S + 5.5 * S * max(0.0, tip) ** 1.3
                if y > ybot:
                    continue
                e = min((x - l) * 0.95, (r - x) * 0.95, y - top, ybot - y)
                u = e / (2.6 * S)
                if u < 1:
                    h = 0.60 + 0.12 * math.sin(u * math.pi * 0.9)        # thick rolled rim
                elif u < 1.25:
                    h = 0.40                                              # groove inside the rim
                else:
                    h = 0.44 - 0.03 * dimple.fbm(x / (2.2 * S), y / (2.2 * S), 2)   # hammered field
                hgt[y][x] = h
                mat[y][x] = STEEL
                g = 0.8 + 0.2 * nz.fbm(x / (14 * S), y / (14 * S) + 40, 3)
                alb[y][x] = (96 * g, 104 * g, 122 * g)

    # ---------------- relief: the interlacing vines ----------------
    R = spec.get("roundel", 14.5) * S
    Rv = R + 2.8 * S
    rel = [[0.0] * W for _ in range(H)]

    def tube(x, y, r, amp=0.26):
        for yy in range(max(0, int(y - r - 1)), min(H, int(y + r + 2))):
            for xx in range(max(0, int(x - r - 1)), min(W, int(x + r + 2))):
                d = math.hypot(xx - x, yy - y)
                if d < r:
                    v = amp * 1.2 * math.sqrt(1 - (d / r) ** 2)
                    if v > rel[yy][xx]:
                        rel[yy][xx] = v

    def bez(p0, p1, p2, p3, n):
        for k in range(n + 1):
            t = k / n; m = 1 - t
            yield (m ** 3 * p0[0] + 3 * m * m * t * p1[0] + 3 * m * t * t * p2[0] + t ** 3 * p3[0],
                   m ** 3 * p0[1] + 3 * m * m * t * p1[1] + 3 * m * t * t * p2[1] + t ** 3 * p3[1])

    def pt(c, ang):
        return (c + math.cos(ang) * Rv, mid + math.sin(ang) * Rv)

    def spiral(cx, cy, r0, turns, dirn, a0, w):
        n = int(120 * turns)
        for k in range(n):
            t = k / n
            a = a0 + dirn * t * turns * 2 * math.pi
            rr = r0 * (1 - 0.85 * t)
            tube(cx + math.cos(a) * rr, cy + math.sin(a) * rr, w * (1 - 0.45 * t))
        tube(cx, cy, w * 0.9)

    vw = 1.6 * S
    deg = math.pi / 180
    for vine in (0, 1):
        for i, c in enumerate(sockets):
            over = (i + vine) % 2 == 0                         # this vine wraps over the top of this gem
            a0, a1 = (200 * deg, 340 * deg) if over else (160 * deg, 20 * deg)
            n = 90
            for k in range(n + 1):                             # the wrap around the roundel
                a = a0 + (a1 - a0) * k / n
                tube(*pt(c, a), vw)
            if i + 1 < len(sockets):                           # S-curve to the next gem
                c2 = sockets[i + 1]
                p0 = pt(c, a1)
                b0 = 200 * deg if not over else 160 * deg      # next gem: the opposite side
                p3 = pt(c2, b0)
                t0 = (-math.sin(a1), math.cos(a1)) if over else (math.sin(a1), -math.cos(a1))
                L = (c2 - c) * 0.46
                p1 = (p0[0] + abs(t0[0]) * L + 0.3 * L, p0[1] + t0[1] * L)
                p2 = (p3[0] - abs(t0[0]) * L - 0.3 * L, p3[1] + t0[1] * L)
                for q in bez(p0, p1, p2, p3, 160):
                    tube(q[0], q[1], vw)
    # spirals curling into the free spaces above and below each crossing, varied per gap
    for i in range(len(sockets) - 1):
        gx = (sockets[i] + sockets[i + 1]) / 2
        for side in (-1, 1):
            r0 = (4.2 + rnd.random() * 2.2) * S
            cy = mid + side * (10.5 * S)
            cx = gx + (rnd.random() - 0.5) * 6 * S
            dirn = rnd.choice([-1, 1])
            # a tendril from the crossing out to the spiral
            for q in bez((gx, mid), (gx + dirn * 2 * S, mid + side * 4 * S), (cx - dirn * r0, cy - side * 1 * S),
                         (cx + math.cos(math.pi if dirn > 0 else 0) * r0, cy), 60):
                tube(q[0], q[1], 0.9 * S, 0.22)
            spiral(cx, cy, r0, 1.6 + rnd.random() * 0.7, dirn, math.pi if dirn > 0 else 0, 0.95 * S)
            if rnd.random() < 0.5:                                    # a small leaf off the tendril
                lx, ly = gx + dirn * 3 * S, mid + side * 5 * S
                ang = math.atan2(side, -dirn)
                for k in range(30):
                    t = k / 30
                    tube(lx + math.cos(ang) * 6 * S * t, ly + math.sin(ang) * 6 * S * t * 0.6,
                         max(0.5 * S, 1.6 * S * math.sin(t * math.pi)), 0.2)
    # ends: the vines spiral out beyond the first and last gem
    for c, dirx in ((sockets[0], -1), (sockets[-1], 1)):
        for side in (-1, 1):
            spiral(c + dirx * (R + 7 * S), mid + side * 8 * S, 4.5 * S, 1.5, side * dirx, math.pi / 2 * -side, 0.95 * S)
    for y in range(H):
        for x in range(W):
            if mat[y][x] == STEEL and rel[y][x] > 0:
                hgt[y][x] += rel[y][x]

    # ---------------- roundels ----------------
    for c in sockets:
        for y in range(max(0, int(mid - R - 2)), min(H, int(mid + R + 3))):
            for x in range(max(0, int(c - R - 2)), min(W, int(c + R + 3))):
                d = math.hypot(x - c, y - mid)
                if d > R + 0.5:
                    continue
                if d < R - 3.6 * S:
                    h = 0.42 + 0.06 * (d / R)                          # the seat
                elif d < R - 2.8 * S:
                    h = 0.72                                           # inner bead
                else:
                    u = (d - (R - 2.8 * S)) / (2.8 * S)
                    h = 0.62 + 0.30 * math.sin((1 - u) * math.pi * 0.5 + 0.35)
                hgt[y][x] = h
                mat[y][x] = STEEL
                alb[y][x] = (104, 112, 130)
        for k in range(4):                                             # rivets on the ring
            a = (45 + 90 * k) * deg
            rx, ry = c + math.cos(a) * (R - 1.4 * S), mid + math.sin(a) * (R - 1.4 * S)
            for y in range(int(ry - 2 * S), int(ry + 2 * S) + 1):
                for x in range(int(rx - 2 * S), int(rx + 2 * S) + 1):
                    d = math.hypot(x - rx, y - ry)
                    if d < 1.15 * S and 0 <= y < H and 0 <= x < W:
                        hgt[y][x] = max(hgt[y][x], 0.95 + 0.12 * math.sqrt(1 - (d / (1.15 * S)) ** 2))

    # ---------------- leather straps with buckles ----------------
    sw = 9 * S
    for sx in straps:
        for y in range(max(0, top - 1 * S), min(H, bot + 2 * S)):
            off = slant * (y - mid)
            for x in range(int(sx + off), int(sx + sw + off) + 1):
                if not 0 <= x < W:
                    continue
                u = (x - sx - off) / sw
                v = (y - top) / (bot - top)
                h = 0.66 + 0.06 * math.sin(u * math.pi) - 0.08 * max(0, abs(v - 0.5) - 0.45) * 10   # curls over the edges
                grain = nz.fbm(x / (1.3 * S), y / (1.3 * S) + 70, 3)
                h += 0.015 * grain
                st = (abs(u - 0.14) < 0.05 or abs(u - 0.86) < 0.05) and (int(y / (2.6 * S)) % 2 == 0)
                if st:
                    h -= 0.03
                hgt[y][x] = h
                mat[y][x] = LEATHER
                k = 0.75 + 0.5 * grain - 0.25 * max(0, abs(v - 0.5) - 0.35) * 4
                alb[y][x] = (150, 128, 96) if st else (54 * k, 38 * k, 28 * k)
        # buckle: a steel frame with a prong, across the strap at mid height
        bx0, bx1 = sx - 2 * S, sx + sw + 2 * S
        by0, by1 = mid - 7 * S, mid + 7 * S
        for y in range(int(by0), int(by1) + 1):
            off = slant * (y - mid)
            for x in range(int(bx0 + off), int(bx1 + off) + 1):
                e = min(x - (bx0 + off), (bx1 + off) - x, y - by0, by1 - y)
                prong = abs(y - mid) < 0.8 * S and x < (bx0 + bx1) / 2 + off + 2 * S
                if e < 1.8 * S or prong:
                    hgt[y][x] = 0.9 + 0.12 * math.sin(min(1, e / (1.8 * S)) * math.pi) if not prong else 0.88
                    mat[y][x] = STEEL
                    alb[y][x] = (110, 116, 132)

    # ---------------- slate plaque in a steel frame ----------------
    if plaque:
        p0, p1 = plaque
        for y in range(top + 1 * S, bot - 1 * S):
            off = slant * (y - mid)
            for x in range(int(p0 + off), int(p1 + off) + 1):
                if not 0 <= x < W:
                    continue
                e = min(x - (p0 + off), (p1 + off) - x, y - top - 1 * S, bot - 1 * S - y)
                if e < 3 * S:
                    u = e / (3 * S)
                    hgt[y][x] = 0.55 + 0.2 * math.sin(u * math.pi)
                    mat[y][x] = STEEL
                    alb[y][x] = (98, 106, 124)
                else:
                    s_ = nz.fbm(x / (4 * S) + 200, y / (4 * S), 4)
                    crack = abs(nz.fbm(x / (11 * S) + 300, y / (40 * S), 3) - 0.5) < 0.012
                    hgt[y][x] = 0.42 + 0.05 * s_ - (0.04 if crack else 0)
                    mat[y][x] = STONE
                    k = 0.65 + 0.5 * s_
                    alb[y][x] = (40 * k, 42 * k, 50 * k) if not crack else (14, 14, 18)
        for px_ in (p0 + 4.5 * S, p1 - 4.5 * S):
            for py_ in (top + 5.5 * S, bot - 5.5 * S):
                pxx = px_ + slant * (py_ - mid)
                for y in range(int(py_ - 2 * S), int(py_ + 2 * S) + 1):
                    for x in range(int(pxx - 2 * S), int(pxx + 2 * S) + 1):
                        d = math.hypot(x - pxx, y - py_)
                        if d < 1.2 * S:
                            hgt[y][x] = 0.85 + 0.12 * math.sqrt(1 - (d / (1.2 * S)) ** 2)
                            mat[y][x] = STEEL
                            alb[y][x] = (110, 118, 136)

    # ---------------- shading ----------------
    def Hs(x, y):
        x = min(max(int(x), 0), W - 1); y = min(max(int(y), 0), H - 1)
        return hgt[y][x]
    L3 = (-0.5, -0.72, 0.48); n_ = math.sqrt(sum(c * c for c in L3)); L3 = tuple(c / n_ for c in L3)
    l2 = math.hypot(L3[0], L3[1]); dx_, dy_ = L3[0] / l2, L3[1] / l2
    lightx = spec.get("light")
    hp, npx, ap, lp, mp = bytearray(), bytearray(), bytearray(), bytearray(), bytearray()
    for y in range(H):
        for x in range(W):
            m = mat[y][x]
            if not m:
                hp += b"\0\0\0\0"; npx += b"\x80\x80\xff\0"; ap += b"\0\0\0\0"; lp += b"\0\0\0\0"; mp += b"\0\0\0\0"
                continue
            h = hgt[y][x]
            gx = Hs(x - 1, y) - Hs(x + 1, y); gy = Hs(x, y - 1) - Hs(x, y + 1)
            nx, ny, nzv = gx * 5.5, gy * 5.5, 1.0
            nl = math.sqrt(nx * nx + ny * ny + nzv * nzv); nx, ny, nzv = nx / nl, ny / nl, nzv / nl
            # cast shadow: march toward the light
            sh = 1.0
            for k in range(1, 9 * S, 2):
                if Hs(x + dx_ * k, y + dy_ * k) > h + k * 0.055 / S + 0.03:
                    sh = 0.42; break
            # cavity / grime
            avg = (Hs(x - 3 * S, y) + Hs(x + 3 * S, y) + Hs(x, y - 3 * S) + Hs(x, y + 3 * S)) / 4
            cav = max(0.0, min(1.0, (avg - h) * 6))
            a = alb[y][x]
            if m == STEEL:
                pol = max(0.0, min(1.0, (h - 0.6) * 2.5))
                a = tuple(c * (1 - 0.6 * cav) * (1 + 0.25 * pol) for c in a)
                sp_pow, sp_str = 26, 0.35 + 0.5 * pol
            elif m == LEATHER:
                sp_pow, sp_str = 8, 0.10
            elif m == STONE:
                a = tuple(c * (1 - 0.4 * cav) for c in a); sp_pow, sp_str = 6, 0.04
            else:
                sp_pow, sp_str = 4, 0.0
            lam = max(0.0, nx * L3[0] + ny * L3[1] + nzv * L3[2])
            hx_, hy_, hz_ = L3[0], L3[1], L3[2] + 1; hn = math.sqrt(hx_ * hx_ + hy_ * hy_ + hz_ * hz_)
            spc = max(0.0, (nx * hx_ + ny * hy_ + nzv * hz_) / hn) ** sp_pow * sp_str
            amb = 0.10
            col = [a[k] * (amb + 0.95 * lam * sh) + 255 * spc * sh for k in range(3)]
            if lightx is not None:
                lx = lightx * S
                ddx, ddy = lx - x, mid - y
                d = math.hypot(ddx, ddy, 16 * S)
                lamc = max(0.0, (nx * ddx + ny * ddy + nzv * 16 * S) / d)
                r_ = math.hypot(ddx, ddy)
                fall = 1 / (1 + (r_ / (22 * S)) ** 2) + 0.25 / (1 + (r_ / (60 * S)) ** 2)
                k2 = lamc * fall * (1.0 if m != CLOTH else 0.6)
                col = [col[0] + a[0] / 120 * 70 * k2 + 30 * k2, col[1] + a[1] / 120 * 110 * k2 + 50 * k2, col[2] + a[2] / 120 * 160 * k2 + 90 * k2]
            lp += bytes(max(0, min(255, int(c))) for c in col) + b"\xff"
            hp += bytes((max(0, min(255, int(h * 200))),) * 3) + b"\xff"
            npx += bytes((int((nx * .5 + .5) * 255), int((ny * .5 + .5) * 255), int((nzv * .5 + .5) * 255), 255))
            ap += bytes(max(0, min(255, int(c))) for c in a) + b"\xff"
            mp += bytes((m * 40, 0, 0, 255))
    for suf, buf in (("lit", lp), ("height", hp), ("normal", npx), ("albedo", ap), ("mat", mp)):
        save(f"{stem}-{suf}.png", W, H, buf)


if __name__ == "__main__":
    main(sys.argv[1], json.load(open(sys.argv[2])))
