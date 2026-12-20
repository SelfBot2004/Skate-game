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
