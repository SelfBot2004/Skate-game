# E03 full-gravity component on actual compact asphalt

Exact f6916f40c87a34c3542093d4dceca721919bc0f2; Godot 4.8
6b1d9928d, 60 Hz. The Central source builder supplies the actual
1,188 asphalt triangles, not a newly idealized road. No map host,
barriers or inherited geometry are mounted. Held stock-style input
is applied on the lower-chainage approach for 52 pre-terminal
steps; this is not the original full-host case or a substitute for
its four loss flags.

Stock has a loss at tick 43. On the same exact asphalt and inputs,
normal gravity applied only while already grounded, not popping and
requesting upward world Y yields zero losses. Stock reports 51 direct
floor-contact ticks and all candidate arms report 52, each on the real
asphalt owner. No candidate floor bit lacks a direct matching solver
contact. All arms have 52 independent rider-excluded asphalt rays.
Both candidate snap-length settings agree; the zero setting still
retains Godot’s internal margin fallback and is not asserted to
turn the engine fallback off.

The general uphill-force version changes both no-input convex
releases from 48 to 47 air ticks and moves their release point, so
it fails exact release regression even though both still land. A
separate witness limits the same input force to previous support
angles with grade below 3.5%. It removes the compact loss with the
same 52 direct floor contacts and preserves all 12 stock release
controls byte-for-byte (eb7d7b4f88bc9725175b117946356e9a84845f36a552ff12caa02c459fbd0f85).
That scope is experimental, not a proved production classifier.
Do not deploy or open the route.

Replay only in a disposable imported checkout: install the compact
script as tests/diagnostics/e03_normal_load_compact.gd and run
tools/breakwater_qa/e03_normal_probe_prepare.py in that checkout to derive scratch
candidate scripts from the actual stock rider without editing it.
Run Godot with --headless --path . --disable-render-loop --fixed-fps 60
and these script/environment combinations:

- tests/diagnostics/e03_normal_load_compact.gd → e03-normal-load-shallow.log
- tests/diagnostics/e03_stock_release_controls.gd with E03_BLEND_RELEASE=1 → e03-normal-load-stock-release.log
- tests/diagnostics/e03_load_release.gd with E03_BLEND_RELEASE=1 and E03_NORMAL_MODE=normal_load_min_snap_margin → e03-normal-load-release2.log
- Same release script and E03_BLEND_RELEASE=1 with E03_NORMAL_MODE=normal_load_shallow_witness → e03-normal-load-shallow-release.log

Run tools/breakwater_qa/e03_normal_probe_reduce.py on that log folder and compare JSON.
Nothing in the game was modified; a native closed-host replay,
neighboring grade and contact regressions, and original barriers
remain mandatory before considering any change.
