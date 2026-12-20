# W404: independent projected ownership check and mounted acceptance contract

Run from the exact repository root (GDAL-enabled system Python), using
the emitter's real candidate output, not manually recomputed vertices:

```sh
/usr/bin/python3 -B tools/breakwater_qa/w404_emit_held_miter.py \
 docs/breakwater-docks/qa/w404-native-join-source.json > /tmp/w404-candidate.json
/usr/bin/python3 -B tools/breakwater_qa/w404_verify_native_join.py \
 docs/breakwater-docks/qa/w404-native-join-source.json /tmp/w404-candidate.json
```

On 6ea6fb8, the packed candidate and original retained macro have zero
missing or extra projected area or borders; retained macro has no
duplicate residual and no coverage inside the join. Nine actual local
source IDs are replaced, and the other 163 are exactly retained. Both
arms retain 20 hard incident triangles and share all 11 literal XYZ rim
pins. The supplied 94 names and four W404 panel records are unchanged.
Removing a cap ID, changing a hard vertex by 1 mm, removing a retained
triangle, and claiming an unrelated source face all fail the relevant
source gate. The closure list is input evidence only, not newly verified
runtime collision.

## Full host acceptance (pending)

The [first full-host collision trial](W404_FULL_MITER_COLLISION_REJECTED.md)
failed exact exterior support. It does not satisfy this independent
acceptance contract or its separate traversal guards.

The CLI accepts distinct `--before baseline.json --after held.json`
from a future opt-in collector. It deliberately refuses nonzero projected
differences even if capsule tests have good first hits. Do not use
duplicate candidate-generated captures or open the host to obtain data.
Capture a true before and after in the same engine and with the same
procedural inputs, prior to any separate controlled traversal:

- `parts`: the 10 named arm parts, using `faces_world_xyz` from
  `w404_native_source_capture.gd`, unfiltered and in actual native
  face order. `macro` uses the same record without the local BOX crop;
  scan every actual native face, preserve all unauthorized rows.
  `join_parts` in the held snapshot uses the same rows keyed
  `new_deck`, `new_kerbs`, and `new_ties`. Native winding may be
  cyclically reordered but not reversed.
- `cap_state`: every actual runtime old road or footway cap, keyed by
  the exact sorted list of 94 names, with node path, position/isometry,
  collision layer/mask, shape transform/type/dimensions and disabled
  status. Save wide-zone guard evidence separately. On any failure retain
  original closure or immediately restore it. Never substitute a count.
- `exterior_samples`: `macro:<native ordinal>` for the 163 untouched local
  macro faces; `<arm name><part>:<old native ordinal>` for original hard
  incident faces with positive projected area. At each face's original
  binary32 centroid XZ fire a vertical downward ray with fixed mask,
  excluding only the test capsule if present. Save point, normal and
  named owner, not new compressed ordinal. If shared-edge or occulted
  due to legitimately higher retained geometry, save the actual baseline
  top-hit signature and repeat exactly; a missing hit is a failure.
- `closure_sweeps`: all four original W404 guards, separately `inbound`
  and `outbound`, with actual `hit_owner`, `safe_fraction` and an
  exclusion-only negative proving the intended box caused the stop.
  Use floor-relative capsule dimensions on both mirror approaches,
  plus explicit overlap for any originally occupied sample; don't
  turn off or remove a collider to test erosion. The unchanged nominal
  0.130 m gap at the inner panels is smaller than the stock radius and
  is not automatically a clear crossing.
- Before any separate temporary two-way walk attempt, trace a clear
  turning capsule envelope (not straight-through the inside kerb),
  cover each held seam with both floor-side observations, exclude real
  accidental duplicate floor owners, measure grades/actual wall hits,
  retain certified outer holds and verify available recovery. Inner
  guard removal is forbidden without independent alternate closure
  and explicit authorization in a separate harness. After any such
  future trial restore the inner guards and rerun exact unchanged
  snapshot + eight directional controls. This CLI runs neither traversal
  nor guard removal; it checks captured geometry and closure evidence.

Do not count 8.25 m connected or change the default/release on compact
evidence.
