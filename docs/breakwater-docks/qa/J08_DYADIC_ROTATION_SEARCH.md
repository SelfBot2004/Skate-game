# J08 compact dyadic rotation search — 6 of 13 exact

Pinned source 2fc20900d46a050f88252ceff2389765278e293f, Godot
4.8.stable.official.6b1d9928d fixed 60 Hz, OGR double on actual float32
projected vertices. No full mount. The untouched 46-face original
control reproduces all 13 positions and normals; once-per-face clipping
reproduces none of them exactly.

Scanned 21 dyadic cover variants (minimum depths 1–7, each of three
cyclic winding-preserving orders). At minimum depth 1, uniform orders
preserve respectively 5, 4, and 2 exact witnesses; minimum depths
2–7 preserve none. Combining the best rotation per one of the eight
unchanged projected depth-1 coupon triangles preserves six |
82, 83, 86, 90, 94, 95 | on the assembled compact mount without losing
any prior result. All rays still hit. These triangles have exactly zero
mutual or cutter overlap in projected OGR. The unmodeled remainder is
neither a hole-free surface nor release evidence; seven native
signatures still fail.

Reproduce from repository root:
```sh
p=tools/breakwater_qa/j08_dyadic_exact_options.py
/usr/bin/python3 "$p" >/tmp/j08-opt.json
J08_DYADIC_VARIANTS=/tmp/j08-opt.json godot --headless --path . \
 --disable-render-loop --fixed-fps 60 -s tests/j08_dyadic_cover_search.gd \
 | sed -n 's/^J08_MACRO_COMPACT //p' >/tmp/j08-raw.json
/usr/bin/python3 "$p" /tmp/j08-opt.json /tmp/j08-raw.json >/tmp/j08-mix.json
J08_DYADIC_VARIANTS=/tmp/j08-mix.json godot --headless --path . \
 --disable-render-loop --fixed-fps 60 -s tests/j08_dyadic_cover_search.gd
```

Don't retest the same depth or vertex orders. A non-isotropic
power-of-two split may be a different compact experiment if proofs
remain exact. Do not count or install geometry from this diagnostic.
