"""The band of runes that floats round each stone's end, unwrapped: bar/rune-band.png.

Run: python3 runeband.py <out.png>

Ten runes, one per workspace, between two filaments of light, as it would look peeled off the stone and laid flat.
x = along the stone toward the plate (the runes' feet point that way), y = round the stone, wrapping top to bottom.
It is light, not paint: each stroke has a white-hot core that wanders in strength, a tight blue glow and a wide soft
halo, with a few sparks adrift in it. shaders/runeband.frag wraps it round the stone and turns it.
Needs numpy and ffmpeg (for the glyphs; there is no PIL here).
"""
import numpy as np, subprocess, sys, os, tempfile

OUT = sys.argv[1] if len(sys.argv) > 1 else "rune-band.png"
S = 6                                    # texture px per bar px
BAND, R = 48, 26                         # bar px: the texture's width along the stone; the band's radius
W, H = BAND * S, int(round(2 * np.pi * R * S / 10)) * 10
RUNES = "\u16a0\u16b1\u16c9\u16df\u16c7\u16d2\u16a8\u16be\u16c3\u16de"      # workspace 1 .. 10
FONT = "/usr/share/fonts/noto/NotoSansRunic-Regular.ttf"
RING = 9.5 * S                           # the filaments: this far either side of the middle
rng = np.random.default_rng(5)


def glyph(ch, size, box):                # one rune, turned so its feet point right (+x), as a float mask
    with tempfile.NamedTemporaryFile("w", suffix=".txt", delete=False) as f:
        f.write(ch)
    vf = f"drawtext=fontfile={FONT}:textfile={f.name}:fontsize={size}:fontcolor=white:x=(w-text_w)/2:y=(h-text_h)/2,transpose=2,format=gray"
    raw = subprocess.run(["ffmpeg", "-v", "error", "-f", "lavfi", "-i", f"color=c=black:s={box}x{box}", "-vf", vf, "-frames:v", "1", "-f", "rawvideo", "-"], capture_output=True).stdout
    os.unlink(f.name)
    return np.frombuffer(raw, np.uint8).reshape(box, box).astype(float) / 255


def blur(a, sigma):                      # gaussian, wrapping (the band is a loop)
    fy, fx = np.fft.fftfreq(a.shape[0])[:, None], np.fft.rfftfreq(a.shape[1])[None, :]
    return np.fft.irfft2(np.fft.rfft2(a) * np.exp(-2 * (np.pi * sigma) ** 2 * (fx ** 2 + fy ** 2)), s=a.shape)


def fbm(shape, cells):                   # smooth wrapping noise, 0..1
    out = np.zeros(shape); amp = 1.0
    for c in cells:
        out += amp * blur(rng.standard_normal(shape), min(shape) / c); amp *= 0.5
    out -= out.min(); return out / out.max()


M = np.zeros((H, W)); pitch = H // 10; box = pitch
for i, ch in enumerate(RUNES):
    g = glyph(ch, int(15.5 * S), box)
    y0 = int((i + 0.5) * pitch - box / 2) % H; x0 = (W - box) // 2
    M[y0:y0 + box, x0:x0 + box] = np.maximum(M[y0:y0 + box, x0:x0 + box], g)
x = np.arange(W)[None, :] - W / 2
rings = np.exp(-((np.abs(x) - RING) / (0.55 * S)) ** 2) + 0.35 * np.exp(-((np.abs(x) - RING + 2.4 * S) / (0.28 * S)) ** 2)      # a filament each side, and a finer one inside it
M = np.maximum(M, np.broadcast_to(rings, (H, W)))
energy = 0.55 + 0.9 * fbm((H, W), (10, 22, 46))                   # the light is not even: it runs hotter and cooler along the strokes
core = M * energy
hot = np.clip(blur(M, 0.20 * S) * 1.7 - 0.62, 0, 1) * energy      # the middle of each stroke: white-hot
sparks = (rng.random((H, W)) > 0.99965) * rng.random((H, W)) * (np.abs(x) < RING + 3 * S)
sparks = blur(sparks.astype(float), 0.22 * S) * 60

light = np.zeros((H, W, 3))
for col, src, sig, gain in (((0.55, 0.80, 1.00), core, 0, 0.85), ((1.0, 1.0, 1.0), hot, 0, 0.9), ((0.36, 0.64, 1.0), core, 0.55 * S, 1.5),
                            ((0.10, 0.30, 1.0), core, 1.9 * S, 1.7), ((0.26, 0.20, 0.95), core, 4.5 * S, 0.7), ((0.75, 0.88, 1.0), sparks, 0, 1.0)):
    layer = blur(src, sig) if sig else src
    light += np.array(col)[None, None, :] * (layer * gain)[:, :, None]
light *= (0.85 + 0.3 * fbm((H, W), (6, 14)))[:, :, None]            # and the whole band breathes a little from place to place
edge = np.clip((W / 2 - np.abs(x)) / (5.0 * S), 0, 1); light *= (edge * edge * (3 - 2 * edge))[:, :, None]      # the halo dies away before the texture's sides, so no edge shows
img = (255 * (1 - np.exp(-1.6 * np.clip(light, 0, None))) + 0.5).astype(np.uint8)
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-i", "-", "-frames:v", "1", "-update", "1", OUT], input=img.tobytes(), check=True)
print("WROTE", OUT, W, H)
