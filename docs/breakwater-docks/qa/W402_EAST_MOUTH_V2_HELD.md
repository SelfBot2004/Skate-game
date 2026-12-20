# W402 east mouth V2: full physical pass, exact exterior cutter withheld

V2's local outside macro pin leaves all 14 original hard-edge rings
untouched. Keeping the original end-ring offsets removes the previous
old shoulder gap. Float32 input projection: 1,401 new mouth physical
faces, zero protected old-pavement intersection, zero uncovered
replacement kerb/shoulder, and 5.100274% maximum grade. The compact
Godot fixture passed 4,542 checks unchanged.

The same pinned Godot host, mounted with the original terrain and
all original W402 closures plus six temporary cage boxes, passed
4,464 mouth/floor/seam checks and 681 cage/support checks. 162 actual
floor probes connect the inside stem to the temporary mouth stop, with
5.083228% sampled running grade. Both original caps passed 20 two-way
physical capsule sweeps and all 28 exact native ray dictionaries. The
older NearMouth reverse start remains intentionally blocked by
the original s10.22 cap (named native owner); a clear replacement
start each way passed the actual floor-relative closed-cage oracle.
The six emitted actual box projections pass 1,128 guards and all
positive corner welds. Both old gate boxes match original float32
footprints. All 1,233 unaffected locked old native witnesses match,
including 609 exact hard-pavement rays; only 224 face ordinals on
explicitly repaired owners change. All panels remain installed.
No rider traverse was conducted.

The exact exterior cutter still fails V2: 13 emitted macro polygons,
one pentagon, overlap neither protected old pavement nor the old
replacement envelope, but differ from the required exterior projection
by 0.0000116999128738 m² uncut and 0.0000116999128740 m² overcut.
Both are longitudinal side-ring slivers, not a rounding waiver.
The actual macro cutter must be derived from the emitted float32
mouth face union minus the untouched original 104 face projections.
No route opening or credits from V2.

Apply only `w402-east-mouth-native-v2-reproducer.patch`, not V1 first.
Use the companion compact guard-plan generator for the six-polygon
plan, then run the V2 held cage with both W402 payload and guard plan.
The full JSON and macro audit preserve all source/native polygons and
both rejection supports.
