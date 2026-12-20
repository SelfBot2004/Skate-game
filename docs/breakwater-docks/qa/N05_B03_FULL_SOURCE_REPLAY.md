# B03 full native source replay harness

Unrun full-host harness; no new road or route. The existing external
controls stay at 2,075 and retain their original owner/height/normal gate.
The two named witnesses require their full native hit signatures unchanged.
No mode instantiates apron collision. Existing source tiles are patched
only in the transient QA process and unchanged local face triplets are
copied in original order. Index and original world vertices are checked
before replacement. Each intersecting face is clipped once by the union
of the true float32 apron support, using lossless WKB.

Run from an imported isolated checkout with writable XDG scratch:

```sh
q=docs/breakwater-docks/qa
/usr/bin/python3 "$q/plan_n05_b03_curved_apron.py" >/tmp/b03-shape.json
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s "$q/n05_b03_source_replay.gd" -- export /tmp/b03-shape.json /tmp/b03-source.json
/usr/bin/python3 "$q/n05_b03_full_source_plan.py" /tmp/b03-shape.json \
  /tmp/b03-source.json >/tmp/b03-replacement.json
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s "$q/n05_b03_source_replay.gd" -- verify /tmp/b03-shape.json /tmp/b03-replacement.json
# Only after exterior verification passes, test representable interior clearance:
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s "$q/n05_b03_source_replay.gd" -- interior /tmp/b03-shape.json /tmp/b03-replacement.json
```

The isolated harness parses under Godot 4.8.stable.official.6b1d9928d.
An empty or mismatched native source is a hard stop. Interior mode first
reruns the full exterior gate, and if it passes, checks all 9,172
positive-area face probes; the two degenerate projected faces have no
interior. It rejects on any remaining occupied support, before showing
the separate apron or assigning any road metres.

## Original source export

The full unmodified held host exported 12 bounding-window faces from
`MacroFormationCollision/@CollisionShape3D@15` with Godot exit 0.
The [native export](n05-b03-full-source-export.json) is the complete
candidate window, not a reduced host. Feeding it to the planner
again yields nine changed originals, 371 replacement triangles and
9,172 strict interior probes. The final float32 overlap remains
1.310551 × 10⁻⁶ m²; export success is not a retention pass.

## Native no-apron result: rejected

The [full host replay](n05-b03-full-source-replay-native.json) exited 1
after testing all 2,075 protected inputs. Nine failed the unchanged
owner/height/normal gate (previously 13); no protected hit vanished.
Eight mismatches lie exactly on the x=-195 m edge and the ninth is
0.057 mm away. The original two named witnesses both preserve
the original owner and hit, but their heights drift by ±0.001907 mm,
so neither meets the additional exact signature check. The strictly
interior replay was withheld. No candidate is applied to a map.

Next: disambiguate the original shared-edge triangle choices using
bilateral probes and incident face ownership, then preserve native
triangle tie ordering at the lock without removing the original rays
or loosening thresholds. The 1.268 µm residual still belongs to the
protected exterior; do not recategorize it as an interior leak.
