# The day theme: gold (2026-12-25)

Gold from sunrise to sunset, silver at night. `Theme.day` decides; `qs -c dash ipc call dash theme auto|day|night` holds it
(remembered in `~/.local/state/dash/theme-mode`). `theme-apply.sh` carries it to Hyprland's borders and to kitty.

- **Light.** Everything is written for the night. By day every painted or shader light colour goes through one mapping,
  `Craft.js lc()` / the shaders' `day` uniform: (r, g, b) -> (b, 0.6 g + 0.4 b, r), for metal and stone; magic light becomes white; a gem's body
  goes through `gem()` to garnet, the red of Ornstein's plume.
- **To change next** (the user is deciding): the arrival's smoke (`Smoke.qml`, `shaders/smoke.frag`) and the magic that holds
  the bar's middle plate (`MidPlate.qml`), probably to lightning. The white light is a stand-in until then. A lightning
  generator is described in `~/Pictures/ornstein/HANDOFF.md`.
- **Stones in pictures** (the clock's, the window corners', the search selector's) come from `garnet.py`; its usage is in its header.
- **Metal in pictures** is rendered again by `day.py`, which runs the night generators unchanged with gold's colours and warm lights.
  `Theme.art("bar/x.png")` gives `bar/day/x.png` by day.

```sh
cd ~/.config/quickshell/dash; export ARMOUR_GPU=1
D="blender -b --factory-startup --python-exit-code 1 -P design/gold/day.py --"      # (use bash: zsh does not split $D)
BAR=1 $D design/bar3d/plate3.py OUT 2                 # bar/day/right-v8.png
BAR=1 BAR_CLAWS=1 $D design/bar3d/plate3.py OUT 2     # crop 180x124+620+0 -> bar/day/right-claws-v7.png
BAR=1 BAR_LEFT=1 $D design/bar3d/plate3.py OUT 2      # bar/day/left-hollow2.png
$D design/bar3d/midplate.py OUT 4                     # bar/day/mid-plate-v2.png
KNOB_ONLY=2 $D design/bar3d/endcap.py OUT 4           # bar/day/end-knob.png
RIM_PASS=flat $D design/panel3d/rim.py OUT 2          # panel/rim/day/rim.png; RIM_PART=clasp|rune for the two loose parts
RIM_PASS=flat RIM_KIND=search RIM_W=624 RIM_H=464 $D design/panel3d/rim.py OUT 2      # panel/rim/day/rim-search.png
RIM_TOP=leo RIM_SIDES=helm RIM_BOTTOM=hall RIM_WOLF=wolf-rock RIM_FINE=4 RIM_KIND=lock RIM_PASS=lit RIM_W=1351 RIM_H=753 $D design/panel3d/rim.py OUT 1.875   # lock frame-gold-6.png (RIM_HELM=out, the default, is the approved helm; in and up were tried)
RIM_STUDIO=1.3 RIM_FINE=4 RIM_KIND=field RIM_PASS=lit RIM_W=532 RIM_H=99 $D design/panel3d/rim.py OUT 1.6667      # lock field-gold-1.png
```

The lion (`panel3d/lion-lit.npy`) is made from "Heraldic leopard's head.svg", Wikimedia Commons, public domain.
The lock's day wallpaper is not in the repository; see `~/Pictures/ornstein/HANDOFF.md` (model by solidt, Thingiverse 1458990, CC Attribution).

The lock frame's top is the lion of the Leo Ring, traced from the user's screenshot (`panel3d/leo-ring.npy`), and its sides are
Ornstein's helm, measured from the same model as the wallpaper (`panel3d/helm-front.npz`). Both files stay out of the repository.

## Lightning on the bar (live since 2026-12-25)
By day the bar's centre magic is lightning, not the line, V and rune rings, and the knobs are the heads of Ornstein's
spears. At rest there is no light at all (the user's choice). `MidPlate.qml` waits 25 ms for the workspace list to settle, then picks one:
- **made**: `Bolt.qml`, both spears charge and strike inward, meeting mid-plate together. The blaze sits at the cross, the
  spear's root, and the blade stands inside the beam (as in the user's screenshots of the fight), not on the point
- **closed**: `Bolt.qml` with `undo`, the charge leaves the plate and runs out into the spears
- **moved**: `Zap.qml`, a streak along the pips' line that rides with the frame (`xk`), a small ball at the frame's centre,
  nothing ahead of it and the tail behind, inside the plate's opening
  (380 ms). As strong for one step as for many. A knot of loops round the frame was tried: too chaotic, covered the plate

Hyprland closes an empty workspace when you leave it, so that plays "closed". When one is made and another closed
at once (an empty workspace left for a new one), both play as one swing: out into the spears, then the strike back 330 ms
later (`swingMs`). If the closing is reported up to 200 ms after the making, the strike is put out and waits its turn.
To put an effect out early hide it (`out`): a stopped UniformAnimator leaves the shader the `t` it had reached.

`hold` and `holdKind` on MidPlate freeze an
effect for testing. After editing `shaders/bolt.frag` or `zap.frag` give the .qsb a new name.

Spear picture: `HEAD=spear KNOB_ONLY=2 $D design/bar3d/endcap.py OUT 4`, then `python3 design/bar3d/sink.py OUT/spear.png
bar/day/spear-v2.png 35`: the stone's shade where the metal goes in (35 = 20 + the 15 px it is set back; the cross rests in
the broken edge). Its geometry
(`design/bar3d/spear.npz`) is cut from the wallpaper's third-party model: do not commit the npz or the pngs.

## A panel arriving by day
A thrown bolt in place of the smoke, after Ornstein's (the user's reference): `Spear.qml` + `shaders/spear.frag`, on the same clock
(`Arrival.qml`). It charges on the clicked crystal and is thrown at the garnet in the middle of the bottom rail: white strands
twisted together at the point, a tangled gold body with ends lifting off it, a long trail of gold light. It bursts there; light spreads
from the strike back up to the crystal, making the slab as it goes, and is then drawn into the crystal, uncovering the finished panel.
The light is one soft body, not beams (the user's call). The shader draws the real stone and rail from the panel's own maps, so the
hand-over does not show; the panel under it is fully lit from the start (`Arrival.lightFront`).
The setting is the top rail's boss again, larger and hollowed: `panel/rim/day/seat-v5{,-n}.png` (tone, surface data), laid on the rail by
RimStack, by day only: `RIM_FINE=6 RIM_PART=seat-boss RIM_PASS=flat|data $D design/panel3d/rim.py OUT 3`. In it sits the clock's garnet hour
diamond, `seat-v5-lit.png` (`seat.py`, usage in its header), laid over the rail by Slab: the bolt leaves it white-hot, it cools to red and
stays lit while the panel is open (the user's call). Their place is written in RimStack.qml, Slab.qml and Spear.qml.
It is a small light source: `GemLight.qml` + `shaders/gemlight.frag` add the warm white light the controls' small gems cast to the stone, the
rail and the setting, from their surface maps. `spear.frag` carries the same light functions (keep them alike), so the hand-over is seamless.
Tried: a flat-drawn amber gem (cartoonish, says the user), a rune tablet, a rough stone; and before the bolt a golden burst,
a branching bolt, bolts down the rails (`~/.local/state/dash-lightning-wip/`).
