# B03: exact packed plane limits near original floor contacts

For the original faces 4411 and 4416, integer scaling of the captured packed
XYZ gives the exact source planes. Solving a divisibility constraint on
each X column finds zero exactly coplanar packed vertices in a ±128 ULP
XZ rectangle near either protected ray and the proposed notch centre.
Face 4411 has no solution for any Z residue inside the wider ±125 mm X
search on this local lattice. For face 4416 the nearest algebraic solution
in that X search lies 0.3358 m away and is already an original source
corner. Preserve whole original facets or their original vertices where
the footprint and mount allow; a tiny interpolated patch cannot generally
preserve the packed plane exactly. This does not determine whether a
specific alternative mesh can preserve native contact signatures.

```sh
/usr/bin/python3 -B tools/breakwater_qa/n05_b03_plane_lattice.py |
  cmp - docs/breakwater-docks/qa/n05-b03-plane-lattice.json
```
