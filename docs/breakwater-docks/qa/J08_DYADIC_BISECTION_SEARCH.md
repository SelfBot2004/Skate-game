# J08 non-isotropic source-plane witness coupons

Pinned source bef2b0ec312d53293e2f4cfb8ed91f316fd3342e and Godot
4.8.stable.official.6b1d9928d at fixed 60 Hz. No full terrain mount.
Split one of the three source-triangle edges at its midpoint at each
step (bounded depth five); evaluate cyclic winding-preserving orders
only for nondegenerate, projected-safe triangles containing one or
more original world-coordinate witnesses strictly inside. Earlier
eight mixed-rotation coupons remain eligible as controls.

5,240 native single-coupon alternatives were measured, 158 report
at least one bit-exact original world ray contact and 11 unique
witnesses have an exact candidate. A disjoint selection of nine
coupons was replayed in one concave shape: all thirteen rays hit,
eleven exactly reproduce original world positions and normals.
New exact witnesses: 80, 81, 84, 87, 91. Remaining: 76 and 77.
The emitted float32 triangles have exactly zero pairwise and cutter
intersection area by GDAL. Remaining territory has not been meshed
by this kernel and no full-coverage result is claimed. The two
remaining witnesses have no exact hit in this bounded search, not
a global impossibility proof.

```sh
p=tools/breakwater_qa/j08_bisection_search.py
/usr/bin/python3 "$p" >/tmp/j08-bisection-options.json
J08_BISECTION_INPUT=/tmp/j08-bisection-options.json godot --headless --path . \
 --disable-render-loop --fixed-fps 60 -s tests/j08_bisection_search.gd \
 | sed -n 's/^J08_BISECTION_OPTIONS //p' >/tmp/j08-bisection-results.json
/usr/bin/python3 "$p" /tmp/j08-bisection-options.json /tmp/j08-bisection-results.json \
 > /tmp/j08-bisection-selection.json
J08_BISECTION_INPUT=/tmp/j08-bisection-selection.json godot --headless --path . \
 --disable-render-loop --fixed-fps 60 -s tests/j08_bisection_search.gd
```

Keep the successful eleven witnesses fixed in any later precision
study, and fit the rest only after all thirteen signatures can be
reproduced. Do not install coupons as a surface, change caps, open a
route, or count any road footage.
