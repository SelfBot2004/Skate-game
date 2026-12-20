# E03 synthetic contact: built-in physics backend control

**Keep Godot Physics.** An isolated switch to built-in Jolt made stock uphill grounding materially worse even on the uniform crossfall controls, and failed the flat negative-heading ollie control. No backend, rider, scene, QA threshold or map change was shipped.

- Source: `8cb8b9e85e159c873c8f002a92e3e3eb60587196`; official Linux Godot `4.8.stable.official.6b1d9928d`, Compatibility, headless, 60 Hz fixed physics and 60 fixed FPS.
- Default project configuration (`DEFAULT`) and explicit `GodotPhysics3D` returned byte-identical test records. Runtime backend witness: a vertical ray hit the expected static concave triangle for each arm; `face_index=0` for both Godot Physics arms, `-1` for built-in `Jolt Physics` with its face-index setting off. See [Jolt's documented face-index behavior](https://docs.godotengine.org/en/stable/tutorials/physics/using_jolt_physics.html#ray-cast-face-index).
- No optional extension or Jolt-specific setting was installed or tuned. The only A/B input was the backend selection at process startup. Two independent processes per explicit arm produced matching results byte-for-byte.

| Synthetic profile (576 triangles each) | Godot Physics unsupported ticks | Jolt unsupported ticks |
|---|---:|---:|
| 1.2% longitudinal grade + left uniform 2.2% crossfall | 0 / 1,575 | 402 / 1,572 |
| Same grade + mirrored right uniform crossfall | 0 / 1,575 | 405 / 1,571 |
| Same grade + sharp 2.2% crown | 48 / 1,575 | 404 / 1,571 |

The fixture runs the same two headings, two speeds (2.17 and 4.15 m/s), and three offsets (−1.505, 0, +1.505 m) per profile. The sample budget is identical; a trial ends on travelling 6 m or reaching 180 samples, so totals can differ. An unsupported tick is `!is_on_floor()` after physics. All unsupported ticks in these runs were transitions from grounded on the uphill heading. Godot Physics crown drops were confined to the centre; Jolt dropped at all offsets on all three profiles. Both crossed all 135 calibration-ray checks and registered zero wall ticks. Jolt also had one post-step ray that did not confirm the intended support on the right crossfall (4.15 m/s, −1.505 m, zero-based tick 88); the unchanged harness reports its generic support ownership/side error and exits 1. The other 1,210 Jolt drops had the expected ray-owned paving.

| Release controls (one test per heading) | Godot Physics − / + | Jolt − / + |
|---|---|---|
| Flat stock ollie | 59 / 59 airborne ticks, both landed | negative heading not grounded at input, no release or landing; positive 59, landed |
| Sharp crown stock ollie | 59 / 59, both landed | 59 / 59, both landed |
| Convex crest, no jump input | 48 / 48, both landed | 48 / 48, both landed |
| Dense sharp, 100 mm blend, 300 mm blend stock ollies | 59 / 59 for each, all landed | 59 / 59 for each, all landed |

The unchanged release gate passes all 12 controls on Godot Physics and fails one on Jolt, exit 1. On Jolt's failed negative-heading flat control, the support-owner and wall flag counts were both zero; the failure is lack of grounded state at input and no sustained release. These are unchanged synthetic fixtures, including real stock ollie and genuine uncommanded crest release inputs. They establish a no-go for this backend swap on the current stock controller, **not** the cause of the actual E03 loss or a comparison of tuned Jolt. No actual dockyard route, production performance, Android or visual QA was run; no road credit.

## Repeat in a disposable checkout

Import the pinned source with the same Godot version, then from that checkout run the stock scripts without patching them. An imported board GLB and its cache are sufficient for these headless fixtures. Do not add an override to the production tree.

```bash
mkdir -p results
export E03_CONTACT_QA=0 E03_TRACE_ORDER=0 E03_RIDGE_WITNESS=0
export E03_SPLIT_GRADE_CROWN=ridge E03_BLEND_RELEASE=1
run_pair() {
  for spec in ridge:e03_synthetic_support_ab release:e03_stock_release_controls; do
    log="results/$1.${spec%%:*}.log"
    rc=0
    godot --headless --disable-render-loop --fixed-fps 60 --path . \
      --script "res://tests/diagnostics/${spec#*:}.gd" >"$log" 2>&1 || rc=$?
    printf '%s\n' "$rc" >"$log.exit"
  done
}
test ! -e override.cfg || exit 2
trap 'rm -f override.cfg' EXIT
run_pair default
for backend in GodotPhysics3D 'Jolt Physics'; do
  printf '[physics]\n3d/physics_engine="%s"\n' "$backend" >override.cfg
  run_pair "$backend.1"
  run_pair "$backend.2"
done
```

To verify backend selection independently, in each arm ray-cast from `(-0.5,1,-0.5)` to `(-0.5,-1,-0.5)` against a `StaticBody3D` with a `ConcavePolygonShape3D` containing the triangles `[(-1,0,-1),(1,0,-1),(-1,0,1)]` and `[(1,0,1),(-1,0,1),(1,0,-1)]`. Use `hit_back_faces=true`, wait two physics frames after adding the body, and check the returned collider and `face_index`.

Hashes below are SHA-256 of the complete record line, including the `E03_…` prefix and excluding the newline. The strict synthetic test exits 0 on Godot Physics because it requires valid substrate and no side contact, while recording the diagnostic floor-drop counts separately. It exits 1 on Jolt for the ownership-check failure above.

| Arm | `E03_SYNTHETIC_SUPPORT_AB` | `E03_STOCK_RELEASE_CONTROLS` |
|---|---|---|
| DEFAULT / Godot Physics | `11b5549c2eb070bfe244b15f3fd8536babbd66b1582d7177867b07638bcadda8` | `6e5b9f0aef1ee7b9e5d2206d647c405e49c8b86e56c4b86f021a5bf99e4b985b` |
| Jolt | `49dfdbdc65f241ead8400e67d14643f2ca3f396e3ee697e4708f4f16c5e0223d` | `af517cb5c7c79fc779cf0f805c5777db97850223893ad111d33677f3c04feef0` |
