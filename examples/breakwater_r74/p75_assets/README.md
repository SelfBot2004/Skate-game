# P75 held ordinary-bay precast stops

Four original static precast wheel stops, placed in the actual R7.1
ordinary-bay polygons P75-01 through P75-04. Each has a chamfered concrete
profile, weathered finish, low reflective insets and recessed fasteners.
No replacement of R7.1 marking, curb, grades or land-use. No wheel stop in
P75-05/transfer, the 2 m rear strip, P75-W connection, P75-D or turning aisle.
Setback is 1.36197 m minimum from the rear strip's edge, distinct from a
certificate of swept path, bumper overhang or accessible transfer.

Mount the scene P75OrdinaryBayStops.tscn directly under the private P75 held
root or its R74Terrain. Requires the native P75 surface-height provider
p75_surface_y(x,z) (or equivalent p75_ground_y). It does not occupy a map
without the validated authored provider. Four corners are sampled before
mounting. It has 44 visible mesh pieces and four deliberately plain bounded
static blockers, oriented to the actual bay frame. Nothing intrudes into
public road or creates a trick route. No traffic, drainage, certification
or opening.

Concrete/normal reuses [Poly Haven Concrete](https://polyhaven.com/a/concrete)
CC0 from art/bd04/phase22/SOURCES.md. Everything else is original.
Supplied Pack 07 (Breakwater_Docks_Acquired_07_Street_Furniture_and_Barriers_4K.zip,
SHA-256 3a523823047a9992b838cc0ee22a76fdb62553502d053d71dc5de2977f734395)
contains real CC0 metal_trash_can, modular_street_seating,
concrete_road_barrier_02, and street_lamp_01, verified from each
models/<id>/ASSET_SOURCE.json. None are imported: the 2 m protected
strip explicitly prohibits objects, nominal margins around marked bays
are not safe service sockets, and a barrier would duplicate the hold.
The bin may be useful in a future separately surveyed verge, not implied
placed or selected for current parking.

Native macro-grade prototype: 358 checks, 1,353 exact existing court ray pairs
with newly added prop RIDs excluded, 322 unfiltered unchanged protected
strip and transfer pairs, and exact existing shape records. Use the
actual integrated scene to confirm, with no release claim:

    godot --headless --path . --disable-render-loop --fixed-fps 60 --script tests/breakwater_r74_p75_wheel_stops_gate.gd -- <private P75 scene>
