# J08 independent native replay: exact s393 retained, macro gate still held

Source b80c3105e80b82ec0ff488d630ee5c18bdd0b4ca, Godot
4.8.stable.official.6b1d9928d, fixed 60 Hz. Candidate and original each
mounted in a fresh process, in order, with a 600 s wall limit per host.
Candidate reached ready at 314.407 s / complete at 319.551 s. Baseline
reached ready at 179.230 s. Both collectors exited 0; the exact comparison
exited 1. Collector success does not approve the road.

- Candidate: 393 checks passed, including 304 new full-width support
  rays and 84 two-way physical barrier hits. All 90 original cap states
  exactly match the baseline.
- All 11 protected exterior entries at s393 exactly match, including
  the former centre-normal mismatch. This is native evidence for the
  carriageway-only shape split, not approval of the macro splice.
- 13/98 exact arrays still differ, all on the same original
  MacroFormationCollision owner with no missing floor. Worst Y change
  0.001907348633 mm; worst normal-vector delta 9.06073246e-8.
  First differing row 76: s396/+5.1; no thresholds were relaxed.
- All seven mounted OGR gates passed on the 40 emitted cut quads,
  including unique ownership, no shared hard asphalt, and prior N12
  clearance .445442355 m. Shared reservation 1.263355969 m², plan
  delta .000253782 m² and uncovered external plan .003038131 m².

The replay patch is unapplied. Apply the witness, split-BVH,
carriageway-only, two-host-checkpoint, then independent-hosts patches, in
that order. Set the same J08_CAPTURE_ID to a fingerprint of the exact
source, patches and pinned engine, then run:

```sh
for h in candidate baseline; do
  timeout 600s godot --headless --path . --disable-render-loop --fixed-fps 60 \
    -s tests/j08_one_owner_mounted.gd -- --"${h}"-only > "$h.log" 2>&1 || exit
done
/usr/bin/python3 tools/breakwater_qa/j08_compare_hosts.py candidate.log baseline.log
```

The final line should reject this checked-in candidate and baseline.
Candidate and baseline JSON are the complete respective checkpoint
marker payloads. Keep original macro source faces intact outside the cut;
do not enlarge the aperture or accept precision-only changes merely
because they are small. No route opened, no new road credit.
