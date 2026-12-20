# E05 shared PC18 approach: parent-first source-plane partition

The 1.58 m K3-18 approach intersects K3-07 and nested K3-08. Direct GEOS
clipping against the already subtracted region mislabelled all 0.00025 m²
of source facet (69, 153, 1). Clip to the parent region first per source
triangle, cut the nested fragment from that result and subtract it once
to form the double-share area.

On 22,120 source triangles, both shared regions reproduce their reference
geometry with no detected projected spill or missing area. 992 clipped
vertex samples (233 packed XZ keys after deduplicating polygon closure)
agree in packed height at shared keys. Maximum sampled source-plane grade
3.259734%. These are source-plane ownership polygons, not final
triangulated and packed native cut collision. The original guards,
crossing hold, geometry and mileage remain unchanged.

```sh
/usr/bin/python3 -B tools/breakwater_qa/e05_pc18_parent_first_partition.py
```
