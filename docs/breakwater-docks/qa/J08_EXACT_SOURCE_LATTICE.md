# J08 exact-on-source lattice coupon: 13/13 in compact native replay

Source d44e47898ebda0723b58c910fd4d12ccd78e0bdd, Godot
4.8.stable.official.6b1d9928d at 60 Hz. Local-origin changes to the
already accepted 11/13 assembly produced no improvements. This
separate constructive method succeeds without rounding a vertex
off the original source plane: face 33082 has exact float32 height
slope 174483 ULP per metre in z-x. Restrict sample sites to integer
z-x offsets, snap in-plane lattice coordinates at 1/16m intervals,
and reject any geometry outside the original source face, inside the
downstream cutter, or competing with the seven preserved coupons.

The GIS screen found 112 sites and 8,955 alternatives including cyclic
winding orders. A deterministic bounded 384-case native test gives
47 exact results for row 76 and 94 for row 77. Case 257 fixes both in
the same triangle. In the assembled eight-triangle shape all 13
original world ray positions and normals match exactly, with all 13
hits. Pairwise and cutter projected intersections are exactly zero.
Nothing here models the non-coupon remainder, validates the whole
surrounding terrain, changes a route or earns road credit.

From repository root (scripts in tool directories or adjust paths):
```sh
export PYTHONPATH="$PWD/tools/breakwater_qa"
/usr/bin/python3 tools/breakwater_qa/j08_lattice_options.py >/tmp/lattice-subset.json
J08_BISECTION_INPUT=/tmp/lattice-subset.json godot --headless --path . \
 --disable-render-loop --fixed-fps 60 -s tests/j08_lattice_native.gd \
 | sed -n 's/^J08_BISECTION_OPTIONS //p' >/tmp/lattice-subset-singles.json
/usr/bin/python3 tools/breakwater_qa/j08_lattice_join.py \
 /tmp/lattice-subset.json /tmp/lattice-subset-singles.json >/tmp/j08-lattice-selected.json
J08_BISECTION_INPUT=/tmp/j08-lattice-selected.json godot --headless --path . \
 --disable-render-loop --fixed-fps 60 -s tests/j08_lattice_native.gd
/usr/bin/python3 tools/breakwater_qa/j08_lattice_verify.py docs/breakwater-docks/qa
```
Use /usr/bin/python3 for the OGR scripts. Expected Godot marker
J08_BISECTION_COMBINED with the same ordered list of all 13 indexes
under hit and exact; evidence checker exits zero. Fit the surrounding
mesh to the immutable coupon boundaries with exact projected coverage
and before/after native full-host comparisons before considering release.

## Whole affected-window offline result

`j08_lattice_remainder.py` keeps the eight native-proven coupons as
literal ordered faces, cuts exactly once per original affected face,
and constructs only the non-coupon remainder by lossless WKB constrained
triangulation. Nominal XZ symmetric difference is zero per changed
source face (18 total). However, the float32 replay has 0.000020031828 m²
of holes, 0.000031923936 m² excess and 0.000015828909 m² cutter overlap
(zero mutual triangle overlap). It is rejected, not runnable output.

The face33082 boundary has 13 incompatible cutter vertices with no
exactly representable world float32 height on the old affine plane.
Indeed float32 heights in its range are multiples of 2^-26, and a
dyadic XZ coordinate stays exactly on that plane only if z-x offset
is an integer: the slope numerator 174483 is odd. Actual incompatible
cut vertices are .025–.332 m from the nearest such lattice line.
A fully exact old-plane lattice is impossible with this unchanged
arbitrary cut; do not snap the road to the lattice. Pin the verified
coupons as real triangles, and use a shared physically continuous
road/terrain ownership boundary with rounded heights only outside
protected coupons. Keep all exact exterior and road gates.

```sh
/usr/bin/python3 -B tools/breakwater_qa/j08_lattice_remainder.py \
  docs/breakwater-docks/qa/j08-native-exact-lattice-selection.json |
  cmp - docs/breakwater-docks/qa/j08-native-exact-lattice-remainder.json
```
