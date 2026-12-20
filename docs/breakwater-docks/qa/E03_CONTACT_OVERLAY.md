# E03 contact overlay pilot

Opt-in diagnostics only. Use a disposable checkout with Debug Draw 3D 1.7.3 installed from the [pinned setup record](../../../tools/toolchain-setup-lock.json). The unmodified game does not need the addon. Export nothing from this workspace. Configure an isolated XDG data/cache directory for headless imports as necessary.

```sh
godot --headless --editor --import --path . --quit
# Re-run each command with E03_DEBUG_DRAW_QA=0 to compare the original report.
E03_CONTACT_QA=1 E03_DEBUG_DRAW_QA=1 godot --headless --disable-render-loop --fixed-fps 60 --path . --script res://tests/breakwater_r74_e02_native_ride.gd -- res://examples/breakwater_r74/BreakwaterR74E03CentralRecoveredQA.tscn e03_central_center_at e03_central_right_at E03CentralCarriageway/Collision e03_central_terminal_guard 140.25 176.5 3.5 --unbraked-hold
E03_CONTACT_QA=1 E03_DEBUG_DRAW_QA=1 godot --headless --disable-render-loop --fixed-fps 60 --path . --script res://tests/breakwater_r74_n04_native_ride.gd -- res://examples/breakwater_r74/BreakwaterR74E03J17ApproachRecoveredQA.tscn e03_j17_approach_center_at e03_j17_approach_right_at E03J17ApproachCarriageway/Collision e03_j17_approach_terminal_guard e03_j17_approach_spans 0 3.5 --spot --unbraked-hold
```

These recorded runs deliberately used the pre-existing **assisted** comparator (`E03_CONTACT_QA=1`), not the stock rider. For stock, run with `E03_CONTACT_QA=0`. Headless tests prove API calls and trace preservation, not rendered pixels.

The [reduced assisted evidence](e03-contact-overlay-assist-evidence.json) retains exact report hashes. Central 47/48 and East 28/30 strict outcomes were byte-identical with the overlay disabled and enabled; the remaining failures stayed failures. At tick 58, two events coincide with end-barrier contacts with asphalt still below. East s210.256 at tick 91 is separate: no side or barrier contact, but the diagnostic found the same floor at 3.000000026 mm of travel in a 6 mm sweep. This distinguishes the cases; it does not justify changing a contact threshold, snapping or opening either road.

The test-only overlay logs each floor flag and draws the rider position, underfoot support normal and actual lateral contact normals. Orange means a terminal contact and magenta means no terminal contact; cyan is the expected paving owner. With the overlay unset, the optional plugin is never called. The separate gameplay entry point, physics and closure geometry are unchanged.

## Targeted true-stock follow-up
The [full evidence](e03-contact-overlay-full-evidence.json) adds three selected true-stock trials (same harness, narrowed trial list, assist disabled), separate from the 78 assisted trials. The baseline and overlay reports were byte-identical for all three. Central held lower center recorded four flags; East lower coast and held trials recorded ten combined. All 14 were on the expected paving with zero simultaneous terminal or side contacts in the captured witnesses. None of these three selected trials passed the strict gate. This keeps the contact defect open and distinct from the assisted terminal cases; the 10 physical cap rays in each fixture still passed.
