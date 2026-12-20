# J08 separate-shape retention trial
The existing rejected splice grew the face array of the original collision shape.
An identical local six-face s393 vertex star could select a different normal
after the shape's BVH changed. This compact Godot 4.8 test instantiates the six
exact captured source triangles and then adds a disjoint surrogate downstream
shape to the **same** static body. All three original rays retained their exact
hit dictionaries and shape slot 0, the original array was unchanged, and the
new ray hit shape slot 1 of that body. This is a mechanism test, not proof that
the real native splice passes.

Replay from repo root:
```sh
J08_SHAPE_WITNESS="$PWD/docs/breakwater-docks/qa/j08-source-face-witness-native.json" \
 godot --headless --path . --disable-render-loop --fixed-fps 60 \
 -s tests/j08_shape_split_kernel.gd
```

The unapplied delta below replaces each inherited candidate road part's full
new collision array with the whole original authored collision array in slot 0
and the new downstream-only triangles in slot 1 under the same body. It rejects
station-straddling triangles and any old prefix that does not exactly equal the
whole old collision array. The original exact ray and cap gates remain; three
s393 protected probes additionally require slot 0, and each new interior ray
requires slot 1. The enlarged visual mesh and terrain cutter are unchanged.
The candidate emitter passed Godot check-only with warmed imports. No complete
map mount was performed for this delta; full old floor/cap replay, XZ footprint,
and the independent macro-support correction remain mandatory. No length or
opening is credited.

```sh
git apply docs/breakwater-docks/qa/j08-source-face-witness-reproducer.patch
git apply docs/breakwater-docks/qa/j08-split-bvh-reproducer.patch
```
