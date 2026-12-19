# B10 high-detail closed transaction frontage

Original scene-local fitout for the private CP16 held B10/Y08 scene. Place
`B10WindowFitout.tscn` as root sibling after `B10Y08Finish` (which itself
checks the closed Y08 guards). It fails closed unless the exact commissioned
B10 east-left jamb and held work stage exist; it does not modify the base
architecture scene or the staff door/window-access geometry.

The former flat painted panel is replaced in the render only: four matching
brick planes, solid cream white rails, dark butyl seals, drip channels, stone
sill, two transparent safety panes, partial shade louvers, wall intercom,
and a closed service tray. The original continuous BoxShape stays intact
behind the glazing with no outline, body, mesh array or access changes.
The rear is left visually open toward the separate non-operational office
interior. No duplicate terminal, floor, queue hardware, sign, canopy,
operations, prompt, audio or rentable inventory. The existing staff-only
sign and locked doorway are untouched.

Survey view: east plane X −185 m, pane X≈−185.049, aperture Z158.94–161.26
and Y1.769–2.899. Both transparent panes occupy 1.973 m² combined, with
actual mesh thickness; all 37 new render mesh bounds within original
jamb X[−185.32,−185], Z[157.7,163], Y[0.874,3.824]. StandardMaterial3D
transparency plus replace-only façade shader; no added assets or import cache.
Uses the original engine material already in CP16 / credited CC0 texture:
[Poly Haven Worn Brick Wall](https://polyhaven.com/a/worn_brick_wall), see
`art/bd04/TEXTURE_CREDITS.txt`.

Godot 4.8 headless passed 306 assertions including 703 exact physical ray
pairs and 487 existing physical shape identities. All local visible mesh
bounds within the retained solid wall. Script re-enable fallback restores
the old single painted jamb when removed. This checks native resource
parameters and real collisions; no GPU screenshot or mobile performance
claim and no PC37 or access change.

    godot --headless --path . --disable-render-loop --fixed-fps 60 --script tests/breakwater_r74_b10_window_fitout_gate.gd
