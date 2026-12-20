# J19 south: two-face crown flip rejected

Source pad face 2512 crosses the crown: two exact seam vertices
are on the centre and +0.0492 m lateral offset, but its interior
vertex is −0.1161 m over the crown and only 0.0414 m inboard.
Its steep ~−5.75% inward derivative is not due to missing asphalt.
A bounded height blend toward the receiving derivative did not
solve the side of crown that this triangle spans.

An adjacent flip across faces 2512 and 2515 is valid in exact
projected area and boundary (no holes/duplicate floor) and retains
all four original binary32 XYZ vertices. It lowered peak resultant
grade locally from 5.84% to 1.75%, but changed the middle of the
quad by 0.542 mm. Every other face, approach, footway, kerb and cap
source remains literal. This is a single local counterfactual,
not permission to change the pad.

On the unchanged stock rider at fixed 60, exact compact J19 southern
pad and original Mid faces, all six cases crossed with no support
rays missing, no wheel misses and no side hits. However, the three
original lanes have respectively 6/7/8 existing upstream floor
flags and zero within ±0.10 m of the seam. The flipped lanes have
7/8/9 flags: each gains a new contact loss at tick 64, 3.05–3.75 mm
beyond the seam despite the true E03MidJoinCarriageway under the
rider. **Rejected, do not install.**

This compact stock replay is not the separate full-host experimental
force cohort with losses 40–77 mm after the seam. It does not mount a
macro host or caps, does not certify routes or Android, and adds no
metres. The next candidate should demonstrate the same native contact
and source ownership across baseline and treatment, not just a
better derivative number. No force threshold or holding state changed.

```sh
/usr/bin/python3 -B tools/breakwater_qa/j19_south_crown_flip_audit.py |
  cmp - docs/breakwater-docks/qa/j19-south-crown-flip-audit.json
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/j19_south_crown_flip_compact.gd |
  sed -n 's/^J19_CROWN_FLIP //p' | /usr/bin/python3 -m json.tool --sort-keys |
  cmp - docs/breakwater-docks/qa/j19-south-crown-flip-compact.json
```
