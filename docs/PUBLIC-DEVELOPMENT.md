# Public development snapshot

The public development branch is the original playable ramp prototype. This update ports independently reviewable work from later experiments without replacing the public game with a different private build:

- Fitted [Tevy Street Skateboard, CC0](https://tevy.dev/models/street-skateboard), 15 mm visible deck, independently rolling wheels, and a visual lean. The prototype rider remains the default.
- More gradual small steering inputs at high speed and a narrow fix for floor snap swallowing downhill ollies.
- Chase grade/aim smoothing, and wall/corner clearance with a bounded close view. Legacy QA keeps its existing view and does not depend on camera clearance.
- Source and deterministic smoke tests, not signed or unsigned APKs. Private operational files and assets not cleared for redistribution are not part of this update. This is not the complete private preview: the full private animation system, rail/bail implementations and course expansion are not included.

The prototype requires Godot 4.8 for the tested import path. To verify offline, run `godot --headless --editor --import --quit` followed by `godot --headless --fixed-fps 60 --script tests/public_runtime_gate.gd`. The CC0 asset source, terms and conversion are recorded in `models/board/TEVY-CC0.md`.

The public `--qa` sweep now verifies one post-kicker landing on each of the 3, 15, 35, 80 and 150 m ramps. Rolling velocity follows changes in the floor normal without overriding wall, ceiling, jump or landing reactions. The test drives normal push, ollie and (on the 150 m approach) brake inputs so it can use the existing runout. No course collision or finish line was changed. Run `godot --headless --fixed-fps 60 -- --qa` after import. The board/steering/bank-pop, landing grades, skater selection, and ramp collision checks pass separately.

The [optional asset shelf](../assets/library/CREDITS.md) adds four credited dock props and a brick texture. There is also a [neutral athletic display mesh](../models/skaters/CREDITS.md). These are importable art files, not new selectable characters or rebuilt maps in the public prototype.

The three [TRELLIS skaters](../models/skaters/TRELLIS.md) are standalone skinned GLBs and [playable rider options](PUBLIC-PLAYABLE-SKATERS.md); verify their imports with `godot --headless --script tests/public_trellis_asset_gate.gd`.

Landing grades now show clean, sketchy or hard contact in the HUD without changing physics. The [ramp collision QA](PUBLIC-RAMP-COLLISION-QA.md) checks all five public ramps; it does not replace the older gameplay sweep. The [procedural dock crane](../assets/library/dock/procedural/README.md) is a standalone art asset and is not placed in the public ramps.
