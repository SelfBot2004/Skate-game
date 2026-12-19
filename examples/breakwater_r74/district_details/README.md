# Closed district site inspection markers

Original, optional guard-mounted enamel registration plates; these are asset
inventory details, not public signs, route arrows, safety certificates or access
instructions. Closed scene only. No imports or external licence dependencies.

The three 0.78–0.88 m plates identify H03's east survey panel, the LU02 dispatch
compound's north fence and Y04's south workshop boundary. They use slate-green
enamel, cast amber accent, metal carrier and four recessed simulated rivets,
with engraved-style approval-neutral IDs. All parts are mounted from actual
locked fence dimensions and are fully inside those blocker envelopes.
The module refuses to mount unless all three named guards match their
expected short extents and the underlying closed site has installed.

| Plate | World XZ (m) | Host |
| --- | --- | --- |
| H03/E10 | −161.65, 191.54 | H03 east HeldPanel_1_10 |
| LU02/N01 | −458.00, −13.94 | LU02 north West-to-East fence |
| Y04/S04 | −122.67, 252.78 | Y04 SouthBoundary Screen04 |

Instance `DistrictInspectionMarkers.tscn` as a direct root sibling in
`BreakwaterR74WholeDistrictQA.tscn` only. No physics, obstacle, material,
pavement, gate, freight or camera ownership changes. Native Godot 4.8 gate:
1,471 checks, 1,247 unchanged ray hits, 21 meshes plus six labels within
existing guards with a minimum 0.796 mm containment. No mobile or public
route test.

    godot --headless --path . --disable-render-loop --fixed-fps 60 --script tests/breakwater_r74_district_inspection_gate.gd
