# B10 weighbridge office and Y08 inactive process equipment

Use only as an optional root child of the private held B10/Y08 Godot scene,
after its four physical perimeter/divider closures. The mast is an unpowered
weighing-area prop behind a real locked perimeter, not a highway signal.
It models nothing about actual truck flow, traffic priority, driver sign-in,
operating rules, an approved crossing or a calibrated weighbridge.

- **B10 cell**: the R7.1 B10 footprint stays X[−202,−185] Z[151,163], east
  door at (−185,157), slab datum +0.874 m. Refinish the nine existing
  visual masonry/jamb/reveal meshes, not the closed door. Original shader
  uses credited worn red masonry with concrete plinth, and white trim around a
  *closed painted transaction panel* at east Z160.1. Its visible finish stays
  inside the already drawn wall; it is not a new transparent hole or
  walk-up counter. Native window, roof, door and threshold colliders untouched.
  A protruding canopy remains unbuilt pending a real protected envelope.
- **Y08 safe strip**: Pack 11 compatible Tevy v1 CC0 mast at
  (−160.30,162.20), inside the locally surveyed perimeter, off the protected
  through/swept lane. Its exact transformed art bounds in metres are
  X[−160.440,−159.714] and Z[161.910,162.490]. Allow its one deliberately
  simple solid blocker (11.5 mm padding). All three lamp materials are
  original replacements with emission disabled, and its tiny face reads
  `UNIT ISOLATED`. No Light3D, animation, active controls or live event code.

## Provenance and asset shortlisting

- **Placed**: supplied `Breakwater_Docks_Acquired_11_Port_and_Warehouse_Models_Compatible.zip`
  SHA-256 a7a314ebfefe8fd55bdebe97e526fd98e36313d8be836247f72f2a25ef35ef2b,
  path `tevy/traffic-light/compatible/lod0.glb`; [Tevy traffic light](https://tevy.dev/models/traffic-light),
  CC0-1.0. Compatible payload SHA-256
  f6646ecba21f160ed59d6537974773130fa40effc44f00bec04fe9fa3aa663ed.
  Versioned original source URL / original individual payload hashes and
  actual compatible SHA are next to the copied GLB in `ASSET_SOURCE.json`.
  Godot's local extracted image cache is not a deliverable.
- **Placed existing**: [Poly Haven Worn Brick Wall](https://polyhaven.com/a/worn_brick_wall),
  CC0; already credited recolored diffuse variant in
  `art/bd04/TEXTURE_CREDITS.txt`. New material and drawn transaction fit are original.
- **Not installed**: Pack 07 CC0 concrete barrier duplicates the real closed
  divider and would need an independent envelope; Pack 07 metal bin is a
  potential future locked staff-side item, not an authorized obstacle or
  staging request. Pack 22 delivery van and wheel loader would falsely
  suggest operation or occupy the queued design sweep. Existing shared
  Pack 11 drainage channel was not copied into the square: a visual grate
  does not prove Y08 drainage and would duplicate the LU02 dispatch motif.
  No loose props, independent traffic logic or duplicate yard collider.

## Native verification

    godot --headless --path . --disable-render-loop --fixed-fps 60 --script tests/breakwater_r74_weigh_art_gate.gd -- res://examples/breakwater_r74/BreakwaterR74WeighbridgeQA.tscn

With the four inherited holds from the real combined QA scene, all 178
assertions passed, including 997 exactly retained terrain/door/yard ray
samples, 486 pre-existing shape records and 165 clear queue-grid probes.
No public release or device test.
