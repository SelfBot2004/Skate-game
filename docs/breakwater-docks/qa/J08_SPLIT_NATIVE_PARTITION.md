# J08 shape split: full-host preflight
The all-part split failed on the actual held candidate before any retained
floor, original cap or macro comparisons could run. Godot 4.8 twice exited
1 on exact source 21b7d490. The second run printed the first rejected part:
`TieInCaps` has 336 pre-splice vertices/coordinates but 588 in the original
complete part. This means the old TieInCaps part includes 84 triangles beyond
the split and cannot be restored wholesale using the proposed unchanged-prefix
emitter. The reported barrier error is downstream of aborted mounting, not
evidence that the original held barrier failed.

The new **unapplied** continuation restricts the separate-shape strategy to
the original `Carriageway` owner of the exact s393 ray. It still requires
the entire original carriageway's ordered faces and source coordinates,
all prior part-prefix comparisons, no straddling candidate triangles, exact
original native ray/cap gates and disjoint new carriageway shape hits. It does
not restore old terminal blend over new asphalt or change the prior macro
cut. Apply after the diagnostic source witness patch and the all-part split
patch, then rerun the original full native fixture:

```sh
q=docs/breakwater-docks/qa
git apply "$q/j08-source-face-witness-reproducer.patch"
git apply "$q/j08-split-bvh-reproducer.patch"
git apply "$q/j08-split-carriageway-only-reproducer.patch"
godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/j08_one_owner_mounted.gd
```

Neither native support at the centre vertex nor the macro exterior is approved
by the all-part rejection. No route opened or new road credit earned.

The carriageway-only full-host attempt reached its 145 s budget (exit 124)
after the engine banner and before any result marker. Treat it as
inconclusive, not a geometry failure or pass. Use a longer 300–560 s
budget and mount phase logs for the next isolated replay.
