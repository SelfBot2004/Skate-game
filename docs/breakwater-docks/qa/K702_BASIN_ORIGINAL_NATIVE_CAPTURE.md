# K7-02 basin: capture of the original hard end and terminal fade

Mounted the original opt-in K702PromenadeQA without adding anything. The
host has 43 road sections and 645 m of separately measured old road,
**86 road barriers and 10 footway barriers**. All 96 live box signatures
were captured; the two local basin boxes are included explicitly. The
expanded join envelope contains 75 original macro collision faces, and
no old road cut. The 132 first-hit rays capture the ownership contrast
between basin pavement and the retained macro.

The hard pavement has **three** exact native points at x = −252.363006592,
z = 340.25, 342.084991455, and 343.75. The middle point is offset from the
survey centreline. All five native component slices are recorded. The
existing 1.00 m fade is four original cut quads, 285–288, not unoccupied
terrain. A candidate must match the literal three-point hard edge without
using a symmetric five-point reconstruction and replace that old fade
once, rather than layer another owner over it. Retain the original
physical basin barriers.

```sh
K702_BASIN_SOURCE_OUT=/tmp/k702-basin-local-raw.json godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/diagnostics/k702_basin_native_source_capture.gd
/usr/bin/python3 -B tools/breakwater_qa/k702_basin_original_source_reduce.py /tmp/k702-basin-local-raw.json
```

[Reduced exact capture](k702-basin-original-native.json) and the prior
[plan-only interface screen](K702_BASIN_INTERFACE_SCREEN.md). This is not a
common-host geometry approval. The two N08 variants are still incompatible;
no second fixture was layered into this scene and no connection or length
was credited.
