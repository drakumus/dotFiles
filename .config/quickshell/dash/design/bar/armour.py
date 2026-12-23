#!/usr/bin/env python3
"""Armour pieces for the bar, after Artorias' armour (chest-plate whorls with
combed ridges flowing around them, helm vanes, gauntlet lames, belt roundels).

Each piece is unique (no tiling): overlapping riveted lames, a rolled edge all
round, shaped ends (a curling scroll / the helm's crest point), one crystal
roundel per lame, an optional riveted nameplate (the clock). Inside each lame a
different composition of whorls + vane fans, with streamlines traced around
them (the valleys). Worn steel: polished high points, grime in the valleys,
scratches, dents.

Writes <stem>-height.png, <stem>-normal.png, <stem>-albedo.png (for the runtime
shader) and <stem>-lit.png (a pre-lit preview: light from the upper left plus an
optional crystal light).

armour.py <stem> <spec.json>
spec: {"w": logical px, "h": logical px, "scale": 2, "seed": n,
       "lames": [x0, x1, ...] (lame boundaries, logical, local),
       "sockets": [x, ...], "plate": [x0, x1] or null (nameplate),
       "left_end": "scroll"|"crest"|"flush", "right_end": ...,
       "metal": "silver"|"gold", "light": x (crystal light, logical, local) or null}
"""
import json, math, random, subprocess, sys


def save(path, W, H, px):
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{W}x{H}",
                    "-i", "-", "-frames:v", "1", path], input=bytes(px), check=True)


def main(stem, spec):
    S = spec.get("scale", 2)
    W, H = int(spec["w"] * S), int(spec["h"] * S)
    rnd = random.Random(spec.get("seed", 1))
    hgt = [[0.0] * W for _ in range(H)]
    mask = [[0] * W for _ in range(H)]                   # 1 inside the piece
    wear = [[0.0] * W for _ in range(H)]                 # scratches / dents (albedo)
    top, bot = 3 * S, H - 3 * S
    mid = (top + bot) / 2
    half = (bot - top) / 2
    sockets = [s * S for s in spec.get("sockets", [])]
    lames = [l * S for l in spec.get("lames", [])]
    plate = [p * S for p in spec["plate"]] if spec.get("plate") else None

    def raise_(x, y, v):
        if 0 <= x < W and 0 <= y < H and mask[y][x] and v > hgt[y][x]:
            hgt[y][x] = v

    def stamp(x, y, rad, amp):
        for yy in range(max(0, int(y - rad - 1)), min(H, int(y + rad + 2))):
            for xx in range(max(0, int(x - rad - 1)), min(W, int(x + rad + 2))):
                d = math.hypot(xx - x, yy - y)
                if d < rad:
                    raise_(xx, yy, amp * (1 - (d / rad) ** 2))

    # ---- silhouette: a rounded body with shaped ends ----
    def end_profile(u, kind):          # u: 0 at the tip .. 1 inward; returns half-height factor
        if kind == "crest":            # the helm's point: a curved taper to a point
            return min(1.0, (u * 1.15) ** 0.6)
        if kind == "scroll":
            return min(1.0, 0.55 + 0.45 * u ** 0.5)
        return 1.0
    endlen = 26 * S
    for x in range(W):
        f = 1.0
        if x < endlen:
            f = min(f, end_profile(x / endlen, spec.get("left_end", "flush")))
        if x > W - endlen:
            f = min(f, end_profile((W - x) / endlen, spec.get("right_end", "flush")))
        for y in range(top, bot + 1):
            if abs(y - mid) <= half * f:
                mask[y][x] = 1
                hgt[y][x] = 0.20 + 0.10 * math.cos((y - mid) / half * math.pi / 2)   # domed across its height

    # ---- lames: each steps up over the previous; rivets at the overlap ----
    for i, lx in enumerate(lames):
        for y in range(H):
            for x in range(int(lx), min(W, int(lx + 3 * S))):
                if mask[y][x]:
                    hgt[y][x] += 0.10 * (1 - (x - lx) / (3 * S))      # the raised overlap lip
            if mask[y][int(lx) - 1 if lx >= 1 else 0]:
                hgt[y][max(0, int(lx) - 1)] -= 0.18                   # dark gap under the lip
        for yy in (top + 4.5 * S, bot - 4.5 * S):
            stamp(lx + 1.6 * S, yy, 1.6 * S, 0.95)

    # ---- per-lame compositions: whorls + vane fans, never the same twice ----
    bounds = [0] + lames + [W]
    whorls = []
    for a, b in zip(bounds, bounds[1:]):
        if plate and a >= plate[0] - 1:
            continue
        sock = [s for s in sockets if a < s < b]
        sx = sock[0] if sock else (a + b) / 2
        # place 2-4 whorls around the socket, varied sizes and turns
        n = rnd.choice([2, 3, 3, 4])
        tries = 0
        while n and tries < 80:
            tries += 1
            r = (4.5 + rnd.random() * 6.5) * S
            x = a + r + 2 * S + rnd.random() * max(1, (b - a) - 2 * r - 4 * S)
            y = top + r * 0.85 + 1.5 * S + rnd.random() * max(1, (bot - top) - 1.7 * r - 3 * S)
            if abs(x - sx) < r + 16 * S and abs(y - mid) < r + 9 * S:
                continue
            if any(math.hypot(x - wx, y - wy) < r + wr + 2 * S for wx, wy, wr, _ in whorls):
                continue
            whorls.append((x, y, r, rnd.choice([-1, 1])))
            n -= 1
        # a helm-vane fan off one side of the socket in some lames
        if rnd.random() < 0.55:
            side = rnd.choice([-1, 1])
            for k in range(5 + rnd.randint(0, 3)):
                ang0 = (-0.9 + k * 0.32) * side
                ln = (8 + rnd.random() * 4) * S
                for i in range(int(ln * 1.4)):
                    t = i / (ln * 1.4)
                    ang = ang0 + side * 0.5 * t
                    x = sx + side * (15 * S + math.cos(ang) * ln * t)
                    y = mid + math.sin(ang) * ln * t * 1.1
                    stamp(x, y, max(0.6 * S, 1.6 * S * (1 - t)), 0.82 - 0.3 * t)

    for wx, wy, wr, dirn in whorls:                   # tight spirals in high relief
        turns = 1.8 + rnd.random()
        a0 = rnd.random() * 2 * math.pi
        steps = int(90 * turns)
        for i in range(steps):
            t = i / steps
            ang = a0 + dirn * t * turns * 2 * math.pi
            rr = wr * (1 - 0.86 * t)
            stamp(wx + math.cos(ang) * rr, wy + math.sin(ang) * rr * 0.88, (1.25 - 0.35 * t) * S, 0.95)
        stamp(wx, wy, 1.6 * S, 1.0)

    # ---- the valleys: streamlines flowing around whorls and sockets ----
    def field(x, y):
        vx, vy = 1.0, 0.0
        for wx, wy, wr, dirn in whorls:              # swirl around each whorl
            dx, dy = x - wx, y - wy
            d2 = dx * dx + dy * dy + 1
            k = (wr * 1.9) ** 2 / d2
            vx += -dy * dirn * k / math.sqrt(d2) * 0.9
            vy += dx * dirn * k / math.sqrt(d2) * 0.9
        for s in sockets:                            # part around the roundels
            dx, dy = x - s, y - mid
            d2 = dx * dx + dy * dy + 1
            k = (20 * S) ** 2 / d2
            vy += (dy / math.sqrt(d2)) * k * 0.7
        n = math.hypot(vx, vy) or 1
        return vx / n, vy / n

    def blocked(x, y):
        if not (0 <= int(x) < W and 0 <= int(y) < H) or not mask[int(y)][int(x)]:
            return True
        if plate and plate[0] - 2 * S <= x <= plate[1] + 2 * S:
            return True
        if any(math.hypot(x - wx, (y - wy) / 0.88) < wr + 1.6 * S for wx, wy, wr, _ in whorls):
            return True
        return any(math.hypot(x - s, y - mid) < 19 * S for s in sockets)

    spacing = 2.0 * S
    yy = top + 2.5 * S
    while yy < bot - 2.5 * S:
        for x0 in (1 * S, ) + tuple(l + 4 * S for l in lames):
            x, y = x0, yy + rnd.random() * S
            for _ in range(int(W * 1.2)):
                if blocked(x, y):
                    x += 1.0
                    if x >= W:
                        break
                    continue
                stamp(x, y, 0.95 * S, 0.44)
                vx, vy = field(x, y)
                x += vx * 0.5
                y += vy * 0.5
                if any(abs(x - l) < 2 for l in lames):
                    break
                if x >= W - 1:
                    break
        yy += spacing

    # ---- roundels (belt medallions) ----
    for s in sockets:
        for y in range(H):
            for x in range(max(0, int(s - 22 * S)), min(W, int(s + 22 * S))):
                if not mask[y][x]:
                    continue
                d = math.hypot(x - s, y - mid)
                ang = math.atan2(y - mid, x - s)
                lobe = 0.0
                if d < 12.2 * S:
                    hgt[y][x] = 0.06 - 0.03 * (d / (12.2 * S))       # the seat
                elif d < 13.6 * S:
                    hgt[y][x] = 0.55 * (1 - abs(d - 12.9 * S) / (0.8 * S))   # inner bead ring
                elif d < 16.5 * S + lobe:
                    ring = 1 - abs(d - (15 * S + lobe * 0.5)) / (2.2 * S)
                    hgt[y][x] = max(hgt[y][x], 0.5 + 0.48 * ring)
                elif d < 18.5 * S + lobe:
                    hgt[y][x] = max(hgt[y][x], 0.42)

    # ---- the nameplate: plain polished, riveted at the corners ----
    if plate:
        for y in range(H):
            for x in range(int(plate[0]), int(plate[1])):
                if mask[y][x] and top + 3 * S <= y <= bot - 3 * S:
                    e = min(x - plate[0], plate[1] - x, y - top - 3 * S, bot - 3 * S - y)
                    hgt[y][x] = 0.45 + 0.05 * min(1, e / (2 * S))
        for px_ in (plate[0] + 2.5 * S, plate[1] - 2.5 * S):
            for py_ in (top + 5.5 * S, bot - 5.5 * S):
                stamp(px_, py_, 1.3 * S, 0.98)

    # ---- the rolled edge all round + a scroll curling at a "scroll" end ----
    for y in range(H):
        for x in range(W):
            if not mask[y][x]:
                continue
            near = min(abs(y - (top if y < mid else bot)), 99)
            # distance to the silhouette edge (cheap: scan a few px)
            e = 99
            for d in range(0, 4 * S):
                if not (0 <= y - d and mask[y - d][x]) or not (y + d < H and mask[y + d][x]) \
                        or not (x - d >= 0 and mask[y][x - d]) or not (x + d < W and mask[y][x + d]):
                    e = d
                    break
            if e < 3 * S:
                u = e / (3 * S)
                hgt[y][x] = max(hgt[y][x] * u, 0.55 * math.sin(u * math.pi * 0.95) + 0.25 * u)
    for side, kind in ((0, spec.get("left_end")), (1, spec.get("right_end"))):
        if kind != "scroll":
            continue
        cx = 8 * S if side == 0 else W - 8 * S
        dirn = 1 if side == 0 else -1
        for i in range(260):
            t = i / 260
            ang = dirn * t * 2.6 * math.pi - math.pi / 2
            rr = 7.5 * S * (1 - 0.85 * t)
            stamp(cx + math.cos(ang) * rr, mid + math.sin(ang) * rr, (1.7 - 0.6 * t) * S, 1.0)

    # ---- wear: scratches + dents (albedo + a little height) ----
    for _ in range(int(W * H / 1500)):
        x, y = rnd.uniform(0, W), rnd.uniform(top, bot)
        ang, ln = rnd.uniform(0, math.pi), rnd.uniform(3, 14) * S
        for i in range(int(ln)):
            xi, yi = int(x + math.cos(ang) * i), int(y + math.sin(ang) * i * 0.4)
            if 0 <= xi < W and 0 <= yi < H:
                wear[yi][xi] = max(wear[yi][xi], 0.5 + rnd.random() * 0.5)
    for _ in range(int(W * H / 4000)):
        x, y, r = rnd.uniform(0, W), rnd.uniform(top, bot), rnd.uniform(1, 2.5) * S
        for yy2 in range(max(0, int(y - r)), min(H, int(y + r) + 1)):
            for xx2 in range(max(0, int(x - r)), min(W, int(x + r) + 1)):
                d = math.hypot(xx2 - x, yy2 - y)
                if d < r and mask[yy2][xx2]:
                    hgt[yy2][xx2] -= 0.05 * (1 - d / r)

    # ---- maps ----
    def H_(x, y):
        x = min(max(x, 0), W - 1); y = min(max(y, 0), H - 1)
        return hgt[y][x]
    # ambient occlusion-ish: how far below its neighbourhood a pixel sits
    ao = [[0.0] * W for _ in range(H)]
    R = 3 * S
    for y in range(H):
        for x in range(W):
            if mask[y][x]:
                acc = 0.0; n = 0
                for dy in (-R, 0, R):
                    for dx in (-R, 0, R):
                        acc += H_(x + dx, y + dy); n += 1
                ao[y][x] = max(0.0, acc / n - hgt[y][x])
    metal = spec.get("metal", "silver")
    base = {"silver": (92, 100, 118), "gold": (150, 116, 62)}[metal]
    hp, npx, ap, lp = bytearray(), bytearray(), bytearray(), bytearray()
    lightx = spec.get("light")
    Lk = (-0.5, -0.72, 0.48); ln_ = math.sqrt(sum(c * c for c in Lk)); Lk = tuple(c / ln_ for c in Lk)
    for y in range(H):
        for x in range(W):
            if not mask[y][x]:
                hp += b"\0\0\0\0"; npx += b"\x80\x80\xff\0"; ap += b"\0\0\0\0"; lp += b"\0\0\0\0"
                continue
            h = hgt[y][x]
            hx = H_(x - 1, y) - H_(x + 1, y); hy = H_(x, y - 1) - H_(x, y + 1)
            nx, ny, nz = hx * 6.0, hy * 6.0, 1.0
            nl = math.sqrt(nx * nx + ny * ny + nz * nz); nx, ny, nz = nx / nl, ny / nl, nz / nl
            g = min(1.0, ao[y][x] * 7)                                      # grime in the valleys
            pol = max(0.0, min(1.0, (h - 0.55) * 2.2))                       # polished high points
            alb = tuple(base[k] * (1 - 0.55 * g) * (1 + 0.25 * pol) * (1 + 0.18 * wear[y][x]) for k in range(3))
            hp += bytes((max(0, min(255, int(h * 200))),) * 3) + b"\xff"
            npx += bytes((int((nx * 0.5 + 0.5) * 255), int((ny * 0.5 + 0.5) * 255), int((nz * 0.5 + 0.5) * 255), 255))
            ap += bytes(min(255, int(c)) for c in alb) + b"\xff"
            # preview lighting: diffuse + blinn spec from the upper left, plus the crystal light
            lam = max(0.0, nx * Lk[0] + ny * Lk[1] + nz * Lk[2])
            hv = (Lk[0], Lk[1], Lk[2] + 1); hn = math.sqrt(sum(c * c for c in hv))
            spec_ = max(0.0, (nx * hv[0] + ny * hv[1] + nz * hv[2]) / hn) ** 24
            col = [alb[k] * (0.08 + 0.9 * lam) + 255 * spec_ * (0.3 + 0.55 * pol) for k in range(3)]
            if lightx is not None:
                lx, ly = lightx * S, mid
                dx, dy = lx - x, ly - y
                d = math.hypot(dx, dy, 18 * S)
                Lc = (dx / d, dy / d, 18 * S / d)
                lamc = max(0.0, nx * Lc[0] + ny * Lc[1] + nz * Lc[2])
                r_ = math.hypot(dx, dy)
                fall = 1 / (1 + (r_ / (22 * S)) ** 2) + 0.25 / (1 + (r_ / (60 * S)) ** 2)
                col = [col[0] + 70 * lamc * fall, col[1] + 130 * lamc * fall, col[2] + 210 * lamc * fall]
            lp += bytes(max(0, min(255, int(c))) for c in col) + b"\xff"
    for suf, buf in (("height", hp), ("normal", npx), ("albedo", ap), ("lit", lp)):
        save(f"{stem}-{suf}.png", W, H, buf)


if __name__ == "__main__":
    main(sys.argv[1], json.load(open(sys.argv[2])))
