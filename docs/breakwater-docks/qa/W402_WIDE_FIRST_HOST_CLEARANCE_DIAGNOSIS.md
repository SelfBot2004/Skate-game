# W402 first inherited host: interior clearance probe correction

The first optional closed-host run mounted and activated the exact wide overlay. It reached +150.114 s and logged 1,004 checks; three failures were all the old undifferentiated bidirectional clearance sweep. It is not an approval. The run also reported 14 missing derived textures belonging to four unrelated GLBs; restored only derivatives and their import sidecars from byte-identical tracked GLB parents in the disposable warmed tree. No visual or device claim.

Using the **six physical guard footprints emitted by that full run**, the compact Godot control reconstructs only the native held box shapes. At each s14.85, s15.75 and s16.65, the unchanged 180 mm-radius, 1.72m capsule returns exactly one blocked reverse sweep on OuterFence, from u−7.10 to −7.15. The older sweep range started at u−7.30, just 20 mm from the exact fence edge u−7.32, so the capsule could not appropriately fit there. Running the same 50 mm interval, shape and directions within the correctly centred band −7.10..−1.95 encounters no guard (six lane/direction controls). No fence, threshold, rider setup or collision geometry changes.

The corrected full test uses the true interior band and **keeps all three reverse contacts as mandatory named negative controls**, separately checking unchanged original caps and current six physical guards. It now includes s, u interval and direction in any unexpected support-clearance error. Published evidence is the identified first failure and compact diagnosis only; a corrected full retest must be observed before saying this host passed, and even that is not permission to open holds.

Replay the diagnostic on a full report containing actual emitted panel footprints:
```sh
W402_WIDE_CAGE_PLAN=/tmp/w402-wide-cage-plan.json \
 W402_WIDE_HOST_REPORT="$PWD/docs/breakwater-docks/qa/w402-wide-first-host-withheld.json" \
 godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/w402_wide_outer_clearance_controls.gd
```

For the corrected opt-in host, generate the exact fixture from
`W402_WIDE_PATCH_COMPACT.md` and run the following in a warmed disposable
checkout. Do not add the inherited overlay to the default scene.

```sh
/usr/bin/python3 -B tools/breakwater_qa/w402_wide_cage_plan.py >/tmp/w402-wide-cage-plan.json
W402_WIDE_FIXTURE=/tmp/w402-fixture.json W402_WIDE_CAGE_PLAN=/tmp/w402-wide-cage-plan.json \
 W402_WIDE_FULL_REPORT=/tmp/w402-wide-host-report.json \
 godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/w402_wide_closed_host.gd
/usr/bin/python3 -B tools/breakwater_qa/w402_wide_cage_plan.py --audit /tmp/w402-wide-host-report.json
```
