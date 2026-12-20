# E05 s31: mounted terminal-fade replacement diagnostic

This test works inside the actual unchanged held E05 host. It imports no
runtime extension, persists no scene edits and does not remove any road
cap. It reads the original held E05 generator's emitted parts and verifies
that the existing TieInCaps collider has the exact source triangle array.

The diagnostic splits the original terminal collision into an unchanged
lower prefix and a separate replacement upper shape under the same body.
The upper shape retains the exact projected fan and all s31 boundary
vertices, changing heights only for the old fade's s31–32.25 interval.
This deliberately tests a limited hard-end trial, not the PC18 route or
the full K3-18 approaches. Holding the s31 physical cap is mandatory in
both versions. No metre credit follows from a held diagnostic.

All upstream original floor probes and both caps' bidirectional rays and
capsule sweeps are compared before and after the change. Candidate triangle
centroids must find the replacement shape rather than any second supporting
body. Independently, the test rejects a direct butt joint to the unchanged
macro land if its hard edge differs by 3 mm or more. The test does not relax
any prior mounted gate. Only a full single-owner terrain extension can solve
this discontinuity; do not layer the hard continuation over existing macro
collision or count this held coupon as verified new road.

    godot --headless --path . --disable-render-loop --fixed-fps 60       -s tests/e05_pc18_mounted_terminal.gd

## Result: rejected, not applied

Godot 4.8.stable.official.6b1d9928d completed the full held host and
exited 1 on two of 1,320 assertions. All 2,128 original upstream floor
hit arrays and 15 fixed seam points were preserved. All 308 candidate
triangle probes hit the replacement, with no alternate nearby contact
from another body and 0.031591 mm maximum floor-height residual.

All 20 original physical cap rays were exactly unchanged. **One of the
20 capsule sweep travel pairs differed** despite the cap body being
left intact. Do not claim complete cap equivalence. The outgoing 97.219
mm step to unchanged land independently vetoes this bounded trial.
The [raw native result](e05-pc18-mounted-terminal-native.json) records
both failures. No route, scene or ledger changed.

The next full trial must preserve this split and exact s31 join, sample
the changed capsule trial's first collision and exact travel values to
distinguish road vs cap interaction, then replace macro collision once
over the whole correctly graded footprint. Keep both original caps
until every strict check is satisfied.
