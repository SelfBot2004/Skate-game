# E03 finite-facet query control

This isolated experiment uses native Godot Physics on the pinned 4.8.stable.official.6b1d9928d engine and stock capsule dimensions (0.24 m radius, 0.60 m height, 1 mm safe margin). It is not a replay of the mounted E03 rider. Both concave triangles have identical XZ vertices in each arm; the shared seam is X=0. The incoming grade is 1%, and every requested motion advances 68 mm tangent to that grade, crossing the seam on the centre path for each of the three starting offsets. Six starting vertical gaps are tested per offset. The sole geometric change is the outgoing grade delta. Initial ray owner is checked for every sample.

| Outgoing grade delta | Initial static recovery | Ordinary forward hit | Recovery-reported forward hit | Endpoint static recovery | Initial+endpoint recovery, both forward queries miss |
|---|---:|---:|---:|---:|---:|
| Coplanar | 12/18 | 0/18 | 9/18 | 12/18 | 3/18 |
| −0.015 percentage points | 12/18 | 0/18 | 6/18 | 12/18 | 6/18 |
| −0.06 percentage points | 12/18 | 0/18 | 2/18 | 10/18 | 8/18 |
| +0.06 percentage points | 12/18 | 0/18 | 10/18 | 15/18 | 2/18 |

The same 12 starting poses qualify in all four profiles (all three offsets at 0.81, 0.87, 0.94 and 0.99 mm gaps). Two independent processes gave byte-identical records. The isolated collider can exhibit the same query pattern as the selected E03 losses even when perfectly coplanar. A shallow fold changes how often it occurs without changing the set of initial static recovery hits, but isn't necessary. This establishes neither the cause of losing the stock rider's floor state nor a corrective classifier. In particular the samples do not re-create exact E03 triangle vertices, poses or neighboring geometry. No rider behavior, release controls, pavement or route approval changed.

## Reproduce

Copy `tests/diagnostics/e03_finite_facet_control.gd` into a new disposable Godot project as `fixture.gd`; use the project config below and run `godot --headless --fixed-fps 60 --path . --script fixture.gd` with the pinned build. The query record after `FACET_CONTROL` is saved in [e03-finite-facet-control.json](e03-finite-facet-control.json). Each arm is `[grade_delta, rows]`; rows are `[start_x, vertical_gap, start_static_recovery, ordinary_forward, reporting_forward, endpoint_static_recovery, start_ray_face_index]`.

```ini
config_version=5
[application]
config/name="FacetReplay"
[physics]
3d/physics_engine="GodotPhysics3D"
```
