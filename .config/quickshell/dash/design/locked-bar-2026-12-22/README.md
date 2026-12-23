# Bar styling — locked 2026-12-22

The right-hand group of the top bar: a worn slate bar with the tab crystals inlaid
in it, running into a steel shoulder that carries the clock. Companion to the panel
lock in `../locked-2026-12-21/`.

`reference-bar-3x.png` is the bar at 3×. `reference-over-panel.png` is the bar above
the panel at real size. `reference.png` is the full 2048×760 composite.

## Reproduce

```sh
# 1. the bar itself: stone + shoulder, one Blender scene (about 18 s, uses the dGPU)
BAR=1 ARMOUR_GPU=1 blender -b --factory-startup -P bar.py -- <out_dir> 6
cp <out_dir>/plate.png bar-lit.png

# 2. crystals + clock + panel over it (offscreen; writes reference.png)
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software qml6 reference.qml
```

`bar-lit.png` here was reproduced from `bar.py` to PSNR 95 dB. Without `ARMOUR_GPU=1`
the script renders on the CPU. Without `BAR=1` it renders the shoulder plate alone.

## Layout (logical px, origin at the group's top-left, group is 540 wide)

| Thing | Value |
|---|---|
| Render frame | x 0–540, y −2–60 (the image is placed at y = −2) |
| Stone | x 8–541, top at the screen edge, lower edge about y 52 |
| Stone taper | lower edge rises 11 px over x 372–434, into the shoulder |
| Crystals | 40 px, centres at x 51 / 127 / 203 / 279 / 355, y 26 |
| Crystal seat | carved dish + thin steel ring, radius 20.6 |
| Shoulder plate | point at x 424, rim at x 540; lower edge about y 48 |
| Nested plates | two more, stepped 15 and 30 px toward the hand, set 2.7 / 5.4 back |
| Clock | Metamorphous 29 px, 94×46 box at x 440, y 0 |

The bar is about 52 px deep, 6 px more than the old 46 px waybar.

## Stone

- Dark indigo slate, matched to the panel's stone by eye.
- **Surface damage is the panel's.** `build_stone()` ports `slab.py`: branching
  random-walk cracks carved into the mesh and darkened through a `crack` vertex
  attribute. Thirteen are dense at the left end and thin out; four long ones run
  elsewhere.
- **Edges are worn, not designed.** The lower edge wanders at three scales, with
  spalls of very different sizes at irregular gaps. The edge is rounded over, with
  the rounding varying in width. No moulding, no incised line, no rail.
- **Left end is weathered:** a broad soft undulation, four shallow rounded hollows,
  wider erosion. No corner chunk.
- The stone runs behind the shoulder to the right end and narrows into it, so the
  plates hang below it and read as wrapping the stone.

## Shoulder

- Three stacked plates, each its own piece. Outline: a sharp point at mid height,
  concave arcs either side, smaller points at the top and bottom.
- Face: soft planes off a low ridge, fine hammering, a rounded bead of uneven width
  with a deep groove behind it, a few nicks, a rim at the far end.
- Steel: bright reflectance (darkness comes from the light, not the albedo),
  engraving only in a band inboard of the bead, dark crud at the foot of the bead,
  pitting near the edges.
- Scored 5/10 against the top shoulder plate in `~/Pictures/abyss.jpg` by a fresh
  judge. Good enough as a base; the single continuous scar is still to come.

## Clock (revised 2026-12-22)

Set in **Metamorphous** (`../fonts/Metamorphous-Regular.ttf`, OFL), the "glyph" face
for big bright text etched on metal. 29 px, centred in a 94×46 box at x 440, y 0.

- **Default:** glows white (core `#f6f9ff`, soft white halo).
- **Active** (its Time tab is open): abyssal blue (core `#a9daff`, halo `#3f8cff`).
- `Etched` in `reference.qml`: two rings of low-opacity copies for the halo, then the
  core with a thin dark outline so it reads as cut into the steel.
- `reference-clock-active.png` shows the active state.

Replaced the first version: hand-drawn straight-stroke numerals, which read as sharp
Norse runes rather than medieval-magical. A bright white-core-plus-wide-halo version
of those was also rejected as too much.

Body text everywhere stays printed JetBrains Mono (see the panel lock).

## Light

From the upper left, like the panel: a sun raking from the upper left, plus soft
cards stretched along the bar so every piece sees the same source. Polished metal
mirrors what is behind the camera, so the broad highlight comes from the `sky` card
up and behind, not from a side light.

## Decided against

- Steel shields round the crystals: crystals must be as big as possible.
- A metal rail with rivets round the stone, and an incised line along its edge.
- Evenly spaced flat-bottomed chips (read as a pattern).
- A jagged saw-tooth end, a loose broken-off fragment, a clean chunk out of the
  corner (not the panel's kind of damage, or "looks like something bit it").
- The lone shoulder plate with nothing under it (looked sloppy without context).
- Arm lames, a gauntlet and a forearm: the bar is shoulder + stone only.

## Not done yet

- The left group (bell, keys).
- Gold by day. Everything here is the silver/night version.
- The lit crystal does not light the stone or steel in this mockup.
- Height and normal maps for the live shader. `bar.py` only writes the lit render.
- The real Quickshell bar. This is a design reference; waybar is still running.
