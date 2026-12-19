# N02 K3-19 closed freight approach

This separate QA fixture adds **2.75 m** of full 7.30 m road at
**s217.25–220.00**, joining existing hard sections into **31.25 m**
between s207.75 and s239.00. Original outside approach barriers
and both J05-facing stops remain physical. No planner junction,
crossing, access, or gameplay change is authorized.

The survey alignment and width stay fixed. The positive apron remains
at maintenance width beside K3-19 and returns near s237.50. The
opposite apron temporarily narrows past L-N02-08. This is not a
continuous pedestrian path on either side. The source comparison
exports old and changed apron polygons; the new bridge has a separate
clearance test and every pre-existing P73/P75 interface is held. No
new contact with any mapped reserve on the reprofile is allowed.

```sh
N02_K319_EXACT=/tmp/n02-k319-exact.json \
  godot --headless --disable-render-loop --fixed-fps 60 --script tests/n02_k319_join_gate.gd
/usr/bin/python3 tools/breakwater_qa/n02_k319_join_footprint.py /tmp/n02-k319-exact.json
```
