# W402 east side approach to existing hard deck

The original s9–10 terminal blend peaks at 14.446880%, so preserve it
and bypass it with a side entry. The preferred offline plan starts its
separate formation at s6.75 in the negative-offset corridor u−6 to
u−3, then turns into an east-side mouth centred at s12.25, spanning
s10.75–13.75. The plan has 3.00 m formation width, 25.49925 m² of
formation, zero overlap with the old W402 envelope, and an approximate
0.225 mm separation from the old side. That tiny gap is a planning
result, not a native weld. The true interface must use the existing
projected source edges and native heights.

The preferred side is fully on land and passes 1,128 published guards:
nearest distance 3.741710 m to the R401 formation and 3.741713 m to the
actual existing road cuts, with old road caps 4.717796 m away. Mirroring
the proposal invades the existing road/caps. An earlier side mouth at
s11.75 conflicts with the original W402 stop envelope, so do not build
it. Plan metadata and the two negative controls replay using
`w402_side_dropped_kerb_screen.py`.

The side-entry mouth's current east pieces are named `SouthTie`,
`SouthKerb` and the negative-offset half of `Pavement` in
`W402LowerFootway` (north/south are historical part names rather
than map headings here). Regrade only the side shoulder and the
kerb bands locally using the original sampled station and offset
vertices; tie to the genuinely supported old hard pavement edge at
u−1.25. Keep existing deck source faces and retained rays unchanged
outside the agreed tiny dropped-kerb strip; do not keep or stack the old
tall kerb beneath the ramp. Grade production must prove actual local
land-plane support, kerb transition, new/old exact seam terrain and
one collision owner everywhere before riding.

Both original physical stops at s10.22 and s20.53 stay installed,
including while proving the new approach. They lie on the original
longitudinal route, not across the new side branch. Install a new,
separately proven outside test stop on the east approach itself (for
example centred near its s7.97, u−4.50 screening position) before any
test traverse, and enforce alternate negative/swept checks. The prior
s7.97 centred W402 temporary-stop evidence is at a different offset
and cannot be reused as approval. No opening, metres or route credit.

## Original side triangles now captured

The untouched Godot source emitter reproduced all 62 old native cut
quads exactly. Its full s10.75–13.75 negative-offset source vertices
and ordered local face indices are in `w402-east-original-source.json`:
26 shoulder triangles (`SouthTie`, u−1.500 to −1.375),
78 raised edge triangles (`SouthKerb`, u−1.375, −1.356, −1.290, −1.250),
and 26 protected adjacent old deck triangles (`Pavement`, u−1.250–0).
There are 14 source rings, including a real grid knot at s12.161906242;
do not replace this with only a quarter-metre sample grid.

Planning macro-to-inner-edge rise is 103.644–104.088 mm over 3.25 m
(mean-grade bound 3.203%). That is promising room for a continuous
grade, not a proof of maximum local grade, wheel clearance, or
remaining support at either end. Use the exact source ring and
retain shoulders/raised kerb outside the small mouth. Fence the
controlled side passage where it approaches the guard sides so an
unverified bypass isn't available around the new stop. Test both
existing panels before and after adding the new outer one; apply
no original panel disable/retirement in the side-access harness.

```sh
git apply docs/breakwater-docks/qa/w402-east-original-source-reproducer.patch
godot --headless --path . --disable-render-loop -s tests/w402_original_east_mouth_source.gd
```
