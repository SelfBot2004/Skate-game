# Welfare to Warehouse footway QA
This closed optional scene builds two sections of surveyed W3-03 at world x −150 m: z34–59 and z69.50–89. New pedestrian pavement totals 44.50 m at 2.50 m clear width. Each side adds an 11 cm modeled concrete edge with a shallow beveled rise. The inherited terrain supplies the exact central path levels; no flat overlay hovers above it. The visual material adds recessed slab joints and diffuse aggregate without introducing vertical joint collisions.

The open gap is intentional: it leaves the existing ACC-B06 access reservation, ground, routes and future connection intact. Both pieces end at temporary barriers inside their own footprint, not at a new road crossing. W3-02 was not double-built over the existing K3-02/K5-10 corridors. No road distance, layout, collision, hold, crossing, default game, or release is changed.

Open WelfareWarehouseFootwayQA.tscn or run:
```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/welfare_footway_gate.gd
/usr/bin/python3 tools/breakwater_qa/welfare_footway_plan.py
```
The paired check verifies native full-width support, thin true modeled edging, no hidden duplicate macro support, nearby old floor owners, inherited road/collider signatures and exact closed end panel rays. This is not a live crossing or device acceptance.
