# J08 west portal: focused native stock witness, still held

This checks the existing N03 compact N12-side approach, not a new road
or an opened junction. The script runs the published compact kernel with
its original maintenance-row manifest, N03 profile/overrides, traffic
guard polygons and elevation grid. It instantiates only the generated
local concave road parts and the actual generated end-panel body. It
does not mount the district, attach another terrain owner, change any
cap, replace a route, or add ledger credit.

## Existing N03 geometry at the west portal

- At hard station **394.25 m**, native XYZ is **(-87.217087, 0.187550,
  327.525055) m**. The last 0.25 m of centreline is at **-0.339645%**.
- The cap sits at **394.09 m** (0.16 m inset), is **8.48 m** wide
  and its closest edge remains **70.196 mm** inside the hard end.
  The ordinary independent approach stays physically blocked.
- Across the hard terminal, native side feather, kerb, service apron and
  carriageway owners give way to **TieInCaps**. The old collision continues
  through the 1.25 m outer feather to **395.50 m**, where the centre
  is **0.186571 m** high. Do not mistake the hard end or panel centre
  for an empty geometry boundary.

## What the 14 m +2 m to zero plan still needs

The independent OGR draft agrees with the sampled hard terminal
within 0.3 mm in plan, and its centreline grade is about -0.340% at
the tie. This is an encouraging hard-edge match, not a surface approval:
slicing a second road in at that point would overlay the old native
feather beyond it, and that second owner must not be built independently.
A future shared transition needs one collision owner across this patch,
retained approach stops outside the test, native kerb and walk grades,
drainage and freight clearances.

In the focused fixture, the projected draft overlaps the old tie-in at
19 of 20 sampled positions; one outside-edge sample exits this local
stock slice. Where both have coverage, the projected asphalt is
**0.159–59.141 mm below** the existing feather. This quantifies the risk
of leaving two surfaces in place. No draft mesh or collision was
installed to get that measurement.

The next N03 hold begins at **399.939 m**. There are only **4.439 m**
of chainage after the old feather, leaving **1.939 m** of hard length
after the normal new pair of 1.25 m end feathers. This is below the
existing 4 m admission minimum. There is no safe separate short road
to insert with the stock construction rules. No cap or hold is released.

The stock witness found all 66 sampled floor rays within 0.477 mm of the
published kernel and all 21 cap-traverse rays stopped at the actual panel.
It does not test stock rider contact, protected surrounding floor
in a district mount, junction controls, rendered appearance or phone
performance.

## Reproduce

Use the pinned Godot 4.8 build in the handoff. From an already imported
checkout:

```sh
godot --headless --disable-render-loop --fixed-fps 60 \
  -s tests/j08_west_portal_topology.gd >/tmp/j08-portal.log
python3 -c 'import json,sys; p="J08_WEST_PORTAL_TOPOLOGY "; print(json.dumps(next(json.loads(x[len(p):]) for x in open(sys.argv[1]) if x.startswith(p)),indent=2,sort_keys=True))' /tmp/j08-portal.log
```
