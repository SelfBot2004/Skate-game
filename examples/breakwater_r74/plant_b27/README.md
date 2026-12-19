# B27 marine-waste utility yard

Two inland utility skids on the north side of B27 (Marine Waste
Reception), outside the public south arrival route. The taller
three-spool transfer manifold and separate two-spool sampling skid
are blanked inspection equipment, not network plumbing, drive
obstacles in the lane, or additions to a skate route. Level above-ground
tops sit on sloping individual plinth toes supported by the existing
native formation. Each plinth has one convex collision volume; open
under-header spaces remain visible, and steel legs, headers and spool
bodies have bounded shape proxies. No terrain, crossings, roads, doors,
outer barriers or route logic were changed.

The plan shield preserves a 2.4 m staff strip along the north wall,
with the nearest pad 3.640 m from the B27 wall and 4.570 m from the
RT29 stunt envelope. Southern candidates were rejected because they
would interfere with E05 and B27 protected circulation. The two
pads are only instantiated in the optional QA preview (or as a
standalone root child of a guarded district review).

## Premade model and rights

Pack05 Architectural Systems: [Modular Industrial Pipes 01](https://polyhaven.com/a/modular_industrial_pipes_01)
by Jorge Camacho, [CC0](https://polyhaven.com/license).
[Canonical spool derivative and original SHA receipts](../../../art/bd04/plant_b27/industrial-pipe-spools.ASSET_SOURCE.json).
Only the short/long straight flanged spools and matching material were retained,
recentred as modular parts and embedded with the three reduced 768px maps.
Mesh vertices, UVs and index data were not simplified. One GLB serves all
five placements, without bundling the atlas staging layout or other systems.
The supports, headers and individual concrete foundations are local
game construction, not separate sourced scenery.

Run from repo root after native Godot import:

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/b27_pipe_plant_gate.gd
```

Native controls cover the same Pass2 host with/without the instance;
this is not an Android performance or real-world plant certification.
