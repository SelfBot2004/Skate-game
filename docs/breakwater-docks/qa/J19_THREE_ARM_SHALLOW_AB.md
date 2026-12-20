# J19: bounded shallow-force experiment against unchanged stock

Same held native J19 host, 18 identical approach cases and unchanged road
or barrier geometry. In a disposable checkout, the E03 shallow-force
witness adds the existing downward gravity's normal component while
already grounded, not popping, requesting upward velocity and on weak
previous grade (<3.5%). This is a diagnostic controller variant only.
No stock code or approved scene changed.

| Check | Stock | Experimental |
|---|---:|---:|
| Crossed portals | 18/18 | 18/18 |
| Strict grounding and collision rules | 7/18 | 16/18 |
| Ticks with lost floor flag | 49 | 2 |
| Missing independent surface or wheel probes | 0 | 0 |
| Original cap witness hits | 30/30 | 30/30 |

The east outgoing centre trial adds one non-floor slide contact despite
having no lost floor flags; the south outgoing centre trial still loses
its floor flag for two supported ticks, 40–77 mm beyond the seam. The
candidate is **not** cleared. Local QA next: identify that east contact's
owner and normal and compare the south solver contact at those two ticks.
Repeat speed, crest, land and bail controls before considering production.
The original full visual host is not certified by this collision test.

To reproduce in a disposable imported checkout, run
`tools/breakwater_qa/e03_normal_probe_prepare.py`, then copy
`tests/j19_three_arm_stock_crossing.gd` to a scratch trial script with only
its stock Rider preload pointed at
`res://tests/diagnostics/e03_normal_load_candidate.gd`. Run both using
Godot 4.8.stable.official.6b1d9928d, 60 Hz fixed, rendering disabled, with
`E03_NORMAL_MODE=normal_load_shallow_witness` for the trial. Both provide
the same native payload marker and exit 1 because strict gates still
fail. Summarize using `tools/breakwater_qa/j19_three_arm_ab.py`.
