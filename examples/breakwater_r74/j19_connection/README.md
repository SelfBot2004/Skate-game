# J19 east/E05 bounded single-portal tie-in

Open **BreakwaterJ19EastJoinQA.tscn** only for engineering review. The earlier fully separated J19 grade pad, default game, E03 fixtures and existing road batch still load as before.

- E05's real hard road begins at s12.25. The prototype removes only the **inward terminal terrain feather s11.00–12.25**, whose collision occupied the strip the first pad deliberately left out. E05's original hard triangles and s27.59 outer barrier stay intact. Separate E03 north/south approaches and both of the pad's E03-facing barriers remain held.
- The pad's east face extends to the measured E05 portal instead of ending 1.30 m short. The exported profile is pinned to the existing piecewise-linear native pavement, kerb and footway heights at the exact join, then blends into the existing 8 m grade field. The remaining independent terminal faces and the 2 m returns are unchanged.
- The former inward barriers are absent only after the statically bounded grade sections prepare in this opt-in scene. The **three outer barriers remain**. No other street, crossing, player route, navigation or default game setting changes.
- Carriageway layer area increases by **9.10 m²**; the last 1.30 m endpoint reach includes regrading previously formed E05 feather, not a new 32 m junction, and no duplicate road ledger entry is created. The projection must be inspected with native rays; a simple chainage completion count would overstate it.
- The analytic asphalt has no interior strict local minimum on the .25 m scan. Curb runoff and outlet assignment still need actual drainage design; existing walk geometry is not a certified crossing. Rider acceptance and Android performance are separate from seam and floor proof.

From repo root:

    /usr/bin/python3 tools/breakwater_qa/j19_surface_export.py --east-join --verify
    godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/j19_east_join_gate.gd
