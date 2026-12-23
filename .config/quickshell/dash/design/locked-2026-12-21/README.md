# Dash crafted theme — locked design reference (2026-12-21)

The look agreed for the dash restyle, as a standalone mockup. Not loaded by
the dash; it's the spec the real components get built from.

- `reference.png` — the locked look: gold (day) and silver (night) panels.
- `reference.qml` — the mockup source. Re-render offscreen:
  `QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software qml6 reference.qml`
  (writes reference.png here).
- `slab.py` — the lit stone generator: `python3 slab.py slab.png <W> <H> [seed]`
  (height-field rock + carved cracks, light from the upper left, damage and a
  chipped corner at the bottom-right). Needs ffmpeg.

Materials: stone body (slab), forged vector metal for borders/accents (gold by
day, silver by night; brass rivets/hubs in both), enamel blue for live/selected.
Lighting: one light, upper left; the metal uses the slab's falloff
(lightpos 0.18W,-0.15H; fall = 1/(1+(d/0.9H)^2)).

Metal pieces (all Canvas, see MetalRim in reference.qml):
- rim: keyline + rope outer bead + groove + inner band, cast shadow, tarnish
  variation, irregular brass rivets; broken at the bottom-right (snapped rail,
  bent end, vine fragment).
- top-left: corner guard bent around the corner (covers the rim's corner),
  rivet row round the bend, fluted roundel with brass star, etched band with
  three rivets, cable on the concave edge, flat ends with slim ferrule caps
  flush with the outer edge.
- top-right: rim corner + one rivet. Left rail: S-scroll clasp + celestial dial.
  Bottom-left: small scroll sprig.
- section titles: navy-enamel cartouche between fine metal rails (no swords).
- buttons/chips: the plain slim metal rim (as on "Record") on every button for
  now; MetalRim also has `style: "wrapped"` (bent corner brackets) and
  `"band"` (engraved band) as options. Each button/chip takes its light from
  its final position (computed after layout) with a GENTLER falloff than the
  panel (0.3 vs 0.62 on metal, 0.25 on faces) so low buttons stay readable --
  provisional, to revisit when tuning lighting. Chips enamel when on.
- BUTTON FACE = ebonised (charcoal) oak inside the gilded rim; selected/hover
  = deep cobalt paint soaked into the grain, worn at edges/corners (woodgen.py
  makes wood-<size>[-painted].png per button size). Enamel pips (e.g. network
  dots) unchanged. Glass and crystal gems were tried and rejected.
- TEXT = printed: JetBrains Mono only, set like a letterpress title page --
  section titles in letter-spaced capitals between thick/thin double rules with
  fleurons (replace the enamel cartouches), labels in small caps, secondary
  lines italic, data plain mono. Ink is MATTE paint (no sheen/emboss/glow),
  slightly absorbed (surface shows through), seeded wear specks; on wood it
  thins along the grain. Icons painted flat too. PrintedText / PrintedRule in
  reference.qml.
- HOVER (revised 2026-12-22): controls WITH an icon -> the icon's symbol
  crystal kindles and is the light (design/symbol-crystals/). Controls WITHOUT
  -> the top-middle seal fades in and radiates light across the face; no edge
  ring, no forming animation. Crystal light = intense core + a wide soft fill
  under it. The raised rim CONTAINS the light: face lit inside the rim, the
  rim's inner wall catches it, a faint graze over the lip, nothing beyond
  (design/hover-runes/mock44-contained-light.qml, RimLight).
  Superseded: a ring of cool abyss light (#78bdff-ish) traced just inside the
  gilded rim, lighting the whole face; its source is a small "covenant ring"
  seal at the TOP MIDDLE, a loop tied into the light line. Animation (~300ms):
  the seal blooms from a point (~80ms), two arms run round both ways and meet
  at the bottom (ease-out, bright leading tips), the wash fades in as it
  closes; leaving = quick fade. In the real build the ring + seal feed the
  shader's hover light. Spec + video: ../hover-runes/ (mock39,
  hover-animation.mp4).
- INKS = the existing Theme text tokens (keep coloring text per panel):
  textMain bone #d6cfbd, textBright #ebe5d6, textDim #8f8a7e, accentText cobalt
  ink #8eaee6, criticalText madder #d07a6e, title bone. In the real build the T
  component applies the printed treatment to any role/color.
- reference.v3.* = before printed type. reference.v2.* = before the wood button faces.
- reference.v1.* = the first locked version (before the button lighting fix).
