# J16: keep the carriageway, regrade the positive curb and footway

The original positive curb's upper edge peaks at 7.5662%
longitudinally across the captured five-quads section. A fully
continuous walking surface cannot meet the unchanged 5.3% grade limit
with every old upper-edge height frozen. The submitted offline
alternative retains every projected vertex, all six hard-side curb
points, all six outer verge points and all five original terminal pins.
It changes only ten nonterminal upper curb Y coordinates to match the
new pedestrian edge, within the existing 0.199966 m² curb footprint.

In the three existing bands, exactly 20 curb, 10 walk and 10 verge
triangles are labelled for replacement, not overlay. The walking
surface is 1.588% peak in these five quads; the verge is 15.491% and
nontravel. The 68–120 mm curb rise and steep bevel are also nontravel.
Each band retains its projected footprint with zero overlap into the
original terminal barrier.

This is an **unmounted height proposal on the earlier captured host**.
Extend the new curb through the upstream blend without a lip across the
walk, and cut the prefix from the actual macro owner only once. The
fixed first existing curb foot is Y=0.221388 m, while the separate
full-width road-fade design would give Y=0.169300 m, a 52.088 mm
mismatch. Do not combine those two designs unchanged. Preserve the
original stop and require a native owner/clearance/stock check before
any acceptance. No metre credit.

```sh
/usr/bin/python3 -B tools/breakwater_qa/j16_p71d_literal_toe.py \
 docs/breakwater-docks/qa/j16-p71d-native-source-capture.json
```
Use `--xyz` only to emit diagnostic face indices and world vertices.

## Actual upstream terrain owner

A second unchanged-host capture preserved 36 original macro faces
around the proposed prefix and the active terminal cap. The packed
14.085417 m² prefix is entirely supported in projection by seven
original macro faces and stays 1.319729 m clear of the old cap.
The exact rational intersection check finds **12 boundary
intersections that cannot be represented as world float32**.
Consequently, the current footprint cannot be implemented by
rounding clipped vertices. It needs a deliberately shared packed
boundary or another topology while retaining the original road and
cap. This is a source/plan diagnostic, not a native replacement.

```sh
q=docs/breakwater-docks/qa
/usr/bin/python3 -B tools/breakwater_qa/j16_p71d_macro_owner_screen.py \
 "$q/j16-p71d-native-macro-capture.json" "$q/j16-p71d-native-source-capture.json" \
 --emit-ring >/tmp/j16-prefix-ring.json
J16_PREFIX_RING=/tmp/j16-prefix-ring.json godot --headless --path . \
 --disable-render-loop --fixed-fps 60 -s tests/j16_p71d_native_macro_capture.gd
/usr/bin/python3 -B tools/breakwater_qa/j16_p71d_macro_owner_screen.py \
 "$q/j16-p71d-native-macro-capture.json" "$q/j16-p71d-native-source-capture.json"
```

The [packed rim rejection screen](j16-p71d-literal-rim-screen.json)
finds eight crossings with exact on-edge pins within 2.25 µm, three
clipped edges whose nearest exact pins are 0.230–0.767 m away, and
one near the immutable terminal seam. Snapping all of them produces a
self-intersection. The nearest alternative at the inward rim leaves
only about 1.19 m of the 1.80 m walk. Keep the terminal seam and width
unchanged; a new scoped source-plane transition must pass exact
ownership and guard checks before any mount.
