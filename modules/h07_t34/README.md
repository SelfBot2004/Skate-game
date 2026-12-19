# Breakwater R7.4 / H07 T34 — container terrace step-up

Standalone fixture for the named H07 subfeature, not a full Container Canyon or a placement approval. Uses original procedural ramp geometry. Preserves the R7.1 T34 specification retained under R7.4: **3 m feature width × 3 m feature length, 0.35 m maximum rise, 4 m approach and 5 m recovery**. No original feature was displaced or duplicate map instance added.

- Takeoff rises smoothly to 0.25 m; 0.65 m clear gap; terrace deck top is 0.35 m. Eased drop back to grade consumes 2.5 m of recovery, leaving 2.5 m to the survey limit. Runtime debug/analysis markers are not geometry.
- Independent ride collision and visual geometry. A level site pad is required and a separate ground bypass must remain physically unobstructed. Tested bypass center is local z=+2.5 m with a 2 m strip (z=1.5…3.5); preserve an equivalent unobstructed strip at the installed site.
- No compulsory trick. Setup tested approaching from local -X; no reverse transfer or drop-in promise. Surface underside and sides are supported by drawn fascia; no invisible landing assist, physics injections after spawn or player-speed cap.
- Instance only after verifying actual finished pad datum, local slope, side circulation, protected terrace layout, and both H07 access reservations; do not use the macro terrain grid alone. No H07 map marker/coordinates have been set. This fixture is compatible with a future independent container support treatment rather than attaching loads to unverified props or a live freight lane.
- Before release: review board-height camera visibility/blocking, low-speed failure recovery, accessibility/circulation, browser/Android visuals and actual frame time. Art pass is schematic concrete, not a final surface or fully modelled container structure.

## Verify in a SkateLab project

Copy `modules/h07_t34` into the project and run:

```sh
godot --headless --editor --import --path . --quit
godot --headless --path . --disable-render-loop --fixed-fps 60 --script modules/h07_t34/gate.gd
```

Headless Godot 4.8, unchanged SkateRider at source `ac189258663ff54ea7cfc9088d47e712a3dbc767`: 327 collision probes (worst deviation **0.430 mm**), 9/9 genuine catch contacts and grounded rollouts at 4.0/4.5/5.0 m/s across -0.7/0/+0.7 m with no catch-face contact. Baseline 3 m/s ground bypass passed with no catch contact. At 5 m/s start, brake commanded from x=5.5 m stopped at x=6.729 m, with 1.271 m left before runout limit. See `qa_result.json`. Flat standalone fixture only.
