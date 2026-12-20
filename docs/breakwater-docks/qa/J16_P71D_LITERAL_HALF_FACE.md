# J16 P71-D: exact source-plane collar, partial only

The existing positive-side source capture allows a small exact collar,
but it does not support replacing the whole nominal 14.085417 m² prefix
without either changing a native source plane or violating the keepout.

The float32 lattice test enumerates every representable point on the
original plane of mesh face 5633 inside its projected triangle. The only
additional point beyond the three existing vertices is the exact midpoint
of the edge shared with face 5632. No rounding, tolerance, or sampled
approximation is used for this enumeration.

- The half containing the retained northern edge is safe. Together with
  face 5632 and east faces 5634/5635 it forms a valid 9.055189 m² collar.
  Its minimum clearances to P71-D, J16 and the original cap are 1.096100,
  1.058963 and 1.319726 m, with zero overlap.
- This collar only covers 7.710966 m² of the nominal transition; 6.374451
  m² remain. Its 1.344222 m² outside the nominal boundary must not be
  credited. The other exact half contains 2.190187 m² of the nominal area
  but approaches P71-D to 0.053114 m, below the 0.40 m hold.
- The obstruction is the outgoing edge in the blocked half, not the
  surviving corner alone. Whole-face replacement is not a safe shortcut.

This is an offline geometry proof, not a mounted surface. Keep the
original cap, source, and cut unchanged until an in-guard transition
with complete width and native contact has passed. No roads or
footways were credited or opened here.

Replay:

```sh
/usr/bin/python3 -B tools/breakwater_qa/j16_p71d_literal_half_face.py
```

[Exact result](j16-p71d-literal-half-face.json).
