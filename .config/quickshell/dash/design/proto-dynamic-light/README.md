# Dynamic lighting prototype (2026-12-21)

Two lights at the active tab (top edge): an intense KEY (radius 300, height 70) for the glow under the tab, and a wide soft FILL behind it (radius 900, height 260, 0.55) that spreads light across the whole panel. Lit at runtime on
the GPU (lighting.frag): stone from an albedo + normal map (slab.py --maps),
metal + button rims/faces drawn UNLIT (MetalRim.qml, unlit: true) and lit by
the same falloff; the metal layer casts soft shadows away from the light.
Text stays unlit on top.

Cost: the stone maps and the metal drawing are made once per panel size; the
lighting pass runs only when the light moves (tab switch) or the size changes.

Render (never on the real screen): a headless output placed off-screen, e.g.
  hyprctl eval 'hl.monitor({ output = "HEADLESS-PROTO", mode = "1600x1240@60", position = "20000x20000", scale = 1 })'
  hyprctl output create headless HEADLESS-PROTO
  qs -p shell.qml &   # shell.qml only shows on HEADLESS-PROTO
  grim -o HEADLESS-PROTO proto.png; kill %1; hyprctl output remove HEADLESS-PROTO
Rebuild the shader after edits:
  /usr/lib/qt6/bin/qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o lighting.frag.qsb lighting.frag
