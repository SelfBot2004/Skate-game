# J08 carriageway-only: candidate mounted, old baseline timed out
The three published J08 witness, split-BVH and carriageway-only patches
were replayed at `7b401a8728bb0f1112d118d98dd5363c85f254fa`, pinned Godot
4.8.stable.official.6b1d9928d and fixed 60 Hz, with writable XDG paths and
a 530-second bound. Only phase logging was active for this run.

The candidate completed native mounting with no reserve-rejection marker;
it reached the post-candidate phase, which the original runner only reaches
after the initial native reserve and closed-hold assertions pass. The
timings below are Godot's wall-clock offsets:
- Candidate mount entered at 39.035 s and returned at 372.811 s.
- Candidate ray and panel loop reached its end at 380.802 s.
- Original baseline mount entered at 382.565 s.
- Timeout (wrapper exit 124) before baseline mount returned or the final
  `J08_MOUNTED` JSON was printed.

The candidate loop reaching its end is **not** an assertion that all its
individual rays passed. The exact s393 normal, full cap comparison and
macro exterior comparison remain unverified. No source or road credit
was released. The original raw phase log is associated with this report.

The unapplied [checkpoint delta](j08-two-host-checkpoint-reproducer.patch)
passed Godot check-only and adds candidate and baseline JSON checkpoints
without changing a comparison, scope, gate or release threshold. Apply it
after the three existing patches. Candidate snapshots are emitted before
mounting the old baseline. A replay must allow more wall time (or emit
pinned per-host snapshots separately with identical exact comparisons)
and still requires the final native gate for any approval.
