# J25 shared grade pad — isolated R401/R405 preview

Open J25ClosedSharedPadQA.tscn to view the surveyed acute merge; the normal game and existing R401/R405 closures are unchanged. The pad covers R401 hard chainage s324.397755–352.919 and the start of R405 s0–19.657290. Those hard witnesses share the central surface, so use the actual asphalt union, 280.615 m², rather than double-counting common area. A single macro cut owns the 333.002 m² formation. The 7.3 m and 6.0 m hard road envelopes retain a low common-grade transition plane, modelled 120 mm kerb toes, 160 mm kerbs, maintenance shoulders and feathers. There is no new pedestrian route, intersection control or verified vehicle turn.

R405 stays too close to R401 to fit an independent cap before the six-metre PC45 exclusion. This fixture uses one temporary barrier across the paired throat and one across R401's other approach. Existing cap groups remain physically intact. Guard clearances are 0.962 m past the six-metre PC45 buffer, 1.289 m to W402, 2.854 m to the preceding R401 formation and 4.581 m to the staged reserve spur. PC44 and K5-06/K5-07 remain held. Extending unmodified R405 to s26 fails the PC45 guard. The inner road surface must remain opt-in until swept turns, operational scale, visibility, priority treatment, crossings and stock rider checks are complete.

    /usr/bin/python3 tools/breakwater_qa/j25_pad_export.py --verify
    godot --headless --path . --script tests/j25_closed_pad_gate.gd
