# N04 lower macro catchment and rejected full A/T/B split

Read-only full Godot on d44e47898, capture x[-85.25,-80.15],
z[219.95,220.75], exit 0: 247 native checks, all 10 gate and 12
exterior stop hits, all 220 old perimeter records exactly equal the
earlier capture, no failures. The raw JSON's 245 is before the two
final export assertions. Captured 27 whole original macro triangles,
8 right feather triangles, and 4 tie-in caps. The earlier A/T/B face
indices 18/19/20 are byte-value identical to new 14/15/16.

Exact binary32 rational clipping confirms **zero** positive overlap of
the entire A/T/B band with any captured old floor owner (10 macro
candidate pairs, none in other captured owners). The confirmed band's
area is 99839/8589934592 m². This proves the band under these captured
original support owners, not release clearance.

The exact projected same-owner split of face 16 into B→T→C and T→A→C
adds exactly that band, preserving the old projected face area with no
double ownership. In independent compact masks all 56 representable
strict band probes miss the old macro and hit the new owner (max
0.000184 mm Y error to exact plane prediction). All 1,656 exterior
support pairs remain supported, but only 1,430 signatures are exact:
maximum drift 0.000298 mm Y and 6.75e-8 normal vector. The hardened
probe exits 1 by design. Do not install this split unchanged or relax
the identity gate.

The existing plan ledger screened 903 guarded shapes. The whole band
fails the 0.40 m keepout: nearest lamp L-N04-03 is 0.352381 m away.
Only the local collar x[-80.95,-80.625] spanning the proposed x=-80.65
rim passes the plan screen (0.407028 m to the same lamp); extending it
to x=-80.60 fails again (0.399414 m). That bounded option leaves
1.113098e-5 m² of the original band **outside its scope**. Author a
local, one-owner collar replacing only an exact affected macro subregion,
using the captured A/T/B planes with preserved original outside witnesses,
and independently reproduce original gate/cap/reserve hit results.
Do not treat this plan screen as proof that the collar packs without
micro slivers or closes any full-host seam. The exact binary32 lattice
has no interior stored pin on A→B or T→B. A→T has one at
x=−83.3650131225586, outside the bounded collar. A collar bounded by
simply interpolating new points through those original edges therefore
cannot use an exact shared source seam; a different shared topology is
required.

No terrain mounted with new collision, no route opened and zero mileage.

```sh
N04_VA_MOUNTED_EXPORT=/tmp/n04-lower-catchment.json godot --headless \
  --path . --disable-render-loop --fixed-fps 60 \
  -s tests/n04_va_y04_s81_lower_catchment_source.gd
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_lower_catchment.py
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_lower_gap_guards.py
/usr/bin/python3 tools/breakwater_qa/n04_va_y04_s81_lower_split_plan.py
# Expected rejection with exact deterministic marker:
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/n04_s81_lower_macro_split_compact.gd
```
