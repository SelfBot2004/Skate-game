# B03 common notch, both owners

The shared binary32 notch was emitted on both candidate owners using
their own original planes: exactly one apron triangle (zero-based 4091
among positive-area triangles) and original source face 4416 change.
Neighboring source facets are left verbatim. The emitted apron exactly
matches the revised plan footprint. Comparing complete local union
sets in face 4416 gives zero new gap area and zero new double-owner
area, although earlier binary32 gaps (3.715582e-6 m²) and overlap
(6.404415e-7 m²) remain. This is not a globally conforming cut.

The unchanged pinned compact native probe tested terrain only, before
introducing the apron. It still rejects all 11 exact protected centre
signatures, including the two named height differences of +0.001907 mm
and -0.001907 mm and nonidentical normals. The second normal changed
but is not the original. The apron therefore was not mounted, no
fixture changed, and nothing was credited. This notch is insufficient;
a real conforming candidate must also remove existing rounding slivers
and restore the original terrain signatures.

Generate the original plan, full-source replacements and lattice report
per [the source reproducer](N05_B03_NATIVE_EDGE_KERNEL.md) and
[lattice audit](N05_B03_CONFORMING_LATTICE.md), then:

```sh
/usr/bin/python3 -B "$q/n05_b03_common_notch_dual.py" /tmp/b03-plan.json \
  /tmp/b03-repl.json "$q/n05-b03-conforming-lattice-audit.json" >/tmp/b03-dual.json
```

Repeat the original compact Godot command using `/tmp/b03-dual.json`
instead of `/tmp/b03-repl.json`. See [OGR](n05-b03-common-notch-dual-ogr.json)
and [native](n05-b03-common-notch-dual-native.json) output.
