# E05 end-panel sweep contact

A repeat of the mounted terminal trial added only diagnostic collision
exclusions. The ordinary ray and sweep gates ran unchanged. There was
exactly one changed sweep: the outward-corner sample at -0.44 panel
width and side -1 on `E05Section01EndHold` (1.50 m travel). These are
the raw Godot safe/unsafe travel fractions:

| Sweep | Original fade | Candidate fade |
| --- | --- | --- |
| Ordinary | 0.115234375 / 0.12109375 | 0.29296875 / 0.296875 |
| Exclude end panel | 0.115234375 / 0.12109375 | 0.359375 / 0.36328125 |
| Exclude tie-in surface | 0.29296875 / 0.296875 | 0.29296875 / 0.296875 |

The original tie-in intercepted the sweep first (about 0.173 m safe
travel). Removing that owner from the query exposes the same panel stop
before and after, about 0.439 m along the sweep. The candidate tie-in
intercepts later than the panel in the panel-excluded query. The panel
has not moved; the changed witness is a floor-before-panel interaction.

Still rejected: all 20 original cap rays and all 2,128 upstream floor
witnesses match exactly, but the original absolute sweep requirement
still rejects one sample, and the proposed hard end still stands
97.219 mm above its old tie in the worst sample. Do not remove the
ordinary assertion or the physical barrier. No route or ledger change.

Replay `tests/e05_pc18_mounted_terminal.gd` in the held host with the
pinned Godot 4.8 binary, 60 Hz and disabled render loop. A rejection
exit (1) is expected; compare both JSON markers to
[e05-pc18-cap-sweep-witness.json](e05-pc18-cap-sweep-witness.json).
