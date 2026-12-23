# Timepiece — locked 2026-12-22

The Time tab's clock: a small, intricate, all-metal face. Gold by day, silver by night.
Companion to `../locked-2026-12-21/` (panel) and `../locked-bar-2026-12-22/` (bar).

`reference.png` shows day, night and 120 px sizes. `reference-crystals.png` is a close-up
of two lit hour crystals. `timepiece-day.png` / `timepiece-night.png` are the raw renders
(960 px, transparent).

## Reproduce

```sh
ARMOUR_GPU=1 blender -b --factory-startup -P timepiece.py -- <out_dir> 4            # day, gold
TP_NIGHT=1 ARMOUR_GPU=1 blender -b --factory-startup -P timepiece.py -- <out_dir> 4 # night, silver
```

About 11 s each on the dGPU. `TP_TIME=HH:MM:SS` sets the hands. The script loads
`../fonts/Metamorphous-Regular.ttf`. The renders here were reproduced from this copy of the
script to PSNR 96 dB.

## What is on the face (units: px of a 216 px dial, radius 108)

| Part | Where | Notes |
|---|---|---|
| Bezel | r 101.5–114.5 | heavy rolled ring, its crown cut with 60 V notches (a coin edge), one per minute |
| Minute pips | r 91, 60 of them | rough-cut stones, each different; dark slate unlit, glowing pale with blue veins up to the current minute |
| Beaded ring | r 79 | separates the pips from the centre |
| Hour crystals | r 62.5, 12 of them | faceted gems in metal collars; lit abyssal blue up to the current hour (all twelve at 12) |
| Scrollwork | r 15–49 | engraved and filled black, rubbed thin in patches: six large sprays, six small, each running out to a crystal |
| Hub | centre | a sixteen-ray sun |
| Hands | hour 77, minute 97, second 99 | blued steel, pierced; the hour hand passes over the hour crystals |

## Weathering (revised 2026-12-22)

The first locked version looked too fresh beside the shoulder plate. It now shares the plate's wear:

- **Pip ring:** hammered with the shoulder's facet pattern, as real geometry.
- **Centre face:** only a trace of hammering (0.22 strength); blotchy neutral-dark tarnish at two
  scales, duller sheen in the tarnish, lighter rubbed patches. Full hammering here was overdone.
- **Everywhere:** clustered dark pits and grime gathered round collars, rings and hub.
- **Bezel:** the roll swells and thins, has five flattened dings, and its notches are cut to
  different depths.
- **Kept clean:** the hour crystals, the lit stones and their glow.

## Rules it follows

- **No embedded information.** No date, weekday, 24-hour ring, numerals or moon.
- **No gears unless they show a function.** There are none.
- **Pure metal.** No enamel face.
- Lit things are crystal light: white for the minute pips, abyssal blue for the hour crystals.

## How it is built

Shares the shoulder's metal recipe and light rig (`../locked-bar-2026-12-22/bar.py`):
mottled roughness, grime in the recesses, worn bright edges; sun from the upper left and a
large soft card behind the camera that the metal mirrors.

- `lathe()` turns the bezel, rings and plates from a profile.
- `curve2d()` cuts the hands, collars and hub from outlines, with thickness and bevels.
- `inlay()` / `leaf()` lay the black-filled engraving as flat strokes just above the plate.
- `gem()` builds each hour crystal: an 8-point girdle, a raised table, twelve flat facets.
  Lit gems glow from inside, brighter on the facets facing the light; `halo()` adds the
  soft bloom on the metal around them.

## Tried and dropped

- A blue enamel celestial face with moon window, date window, weekday dial, 24-hour ring
  and a seconds gear: too much information, too large.
- Raised filigree wires on a stippled ground: mushy next to engraving.
- Engraved radial Roman numerals: replaced by moving the pips inward.
- An embedded moon at 6: too small in practice.
- Flat lozenge hour markers: did not read as crystals.
- Flat white rectangular minute pips: replaced by glowing stones.
- A warm tarnish colour on the gold centre: turned it orange and rusty; use a neutral dark.
- A row of rivet beads on the bezel: replaced by the notched crown, which gives the rim more presence.

## Not done yet

- **Layers for the live dash.** This is one frozen moment. The real clock needs a static
  base render plus the hands, the lit pips and the lit crystals as separate layers.
- The gold reads slightly olive under the cold light.
- Its size in the Time tab. It holds up at 120 px; the current slot is about 99 px.
