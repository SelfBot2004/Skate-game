# E05 PC18: bounded two-dimensional approach surface

For the negative-side K3-18 approach, the 1.58 m candidate matches
authored road and original macro endpoint heights and estimates both
endpoint directional derivatives from the existing profiles. It blends
longitudinal grade with an integrated trapezoidal derivative and checks
both planar triangles in each 50 mm × 10 mm cell across the full width.

The 100 mm transition peaks at 5.020674% in authored coordinates and
5.023725% after packing to binary32. All 22,120 packed faces stay below
5.3%; the 200 mm transition fails 2,468 packed faces. The results record
all variants rather than assuming a slower blend is always gentler.

This is not a native weld. The prior plan audit places all of the K3-08
overlap inside the K3-07 overlap in this corner. Publish one shared mesh
there, lock its boundary height and grade before fitting approach fans,
and retain the original PC18 closure and W3 reserves. No change or credit
until the integrated shared seam, support and closures are tested.

```sh
/usr/bin/python3 -B tools/breakwater_qa/e05_pc18_approach_grade.py |
  cmp - docs/breakwater-docks/qa/e05-pc18-approach-grade.json
```
