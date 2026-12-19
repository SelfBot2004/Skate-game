# East closed rehearsal witness frames

Use these stationary screenshot/reproduction positions only while
reviewing the opt-in EastClosedRoadLinksQA fixture. Do not use this
table as an automatic driving route or teleport through a barrier.
The native evidence verifies an original pavement owner at every eye
anchor and an unobstructed sightline to the joins (or the matching
physical box at a closure target).

- **Customs join:** E01 eye s137, first filled seam witness s143.25.
- **Quay join:** E01 eye s147.75, second filled seam witness s152.75.
- **Quay far closure:** E01 eye s162, physical end at s170.25.
- **Lower E02 joint:** independently enter the E02 fixture; eye s13,
  seam witness s19.625.
- **Lower E02 far hold:** eye s25.50, physical end at s31.

Use the JSON's exact XYZ coordinates for fixed screenshots or
bug reproduction, together with **route, direction, chainage, test
seed, time elapsed, symptom**. Suggested field of view: 67 degrees.
This does not mount or take over a camera. It makes no change to the
playtest rider, elapsed-duration harness, route controls, props,
collision or release/default scene. Do not join E01 and E02.

    godot --headless --path . --script res://tests/east_rehearsal_witness.gd
