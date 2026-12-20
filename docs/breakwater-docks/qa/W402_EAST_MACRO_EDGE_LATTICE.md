# W402: exact full-edge binary32 pin search

The previous screen searched only ±13 ULP around each intersection of the
held V3 mouth boundary and the original pre-east macro output. This replay
counts **every** binary32 point on each crossed source edge in the captured
normal, same-binade XZ domain. X and Z use their own exact dyadic strides.
Dividing the integer edge deltas by their greatest common divisor gives the
primitive collinear lattice step; exact rational projection selects the nearest
feasible point without scanning floats or accepting a tolerance. Inputs crossing
a binary32 binade or zero fail closed rather than silently using the wrong grid.

The 17 strict crossings are reproduced from the same 298 source edges.
For **all 14** previously blocked crossings, the nearest representable point is
an original edge endpoint in the retained source, **0.435633 to 1.722707 m**
away. Expanding the ±13 ULP search therefore cannot solve these crossings by
a small snap. The unperturbed long atlas diagonal is different: its two
nearest pins move by 0.527 and 18.314 µm. Do not confuse that edge with
one of the nearby clipped fragment edges.

The checkpoint is diagnostic only: no surface installed, grade or rider
acceptance, build change, public route opening, or ledger credit.
Keep both original holds. Route any revised design through the original-support,
full emitted-ownership and native fan gates before stock testing.

## Replay

Use the decoded original macro payload and the V3 exact cutter generated
as described in [the V3 report](W402_EAST_MOUTH_V3_MACRO_REJECTION.md).
The V3 payload must hash to
`d2cace22c9e676c42b75ec9ab4a0b898708cc28afcaf2da607b588815c97d730`.

```sh
/usr/bin/python3 -B -m unittest discover -s tools/breakwater_qa \
  -p 'test_w402_east_macro_edge_lattice.py'
/usr/bin/python3 -B tools/breakwater_qa/w402_east_macro_edge_lattice.py \
  /tmp/w402-original-macro.json /tmp/w402-east-v3.json |
  cmp - docs/breakwater-docks/qa/w402-east-macro-edge-lattice.json
```
