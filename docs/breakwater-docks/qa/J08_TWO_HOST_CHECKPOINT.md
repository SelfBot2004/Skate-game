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

## Independent replay

After the four patches described above, apply the
[independent-mount delta](j08-independent-hosts-reproducer.patch). Set
`J08_CAPTURE_ID` to the same fingerprint of the exact source tree,
applied patch set and engine binary for **both** invocations. Use a fresh
Godot process for each, preserving both exit statuses and output logs.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/j08_one_owner_mounted.gd -- --candidate-only >candidate.log
godot --headless --path . --disable-render-loop --fixed-fps 60 -s tests/j08_one_owner_mounted.gd -- --baseline-only >baseline.log
/usr/bin/python3 tools/breakwater_qa/j08_compare_hosts.py candidate.log baseline.log
```

The comparator keeps full-precision ray signatures and the exact cap
records. It requires the candidate's 393 checks, 84 physical cap hits
and native cut vertices, then compares all 98 exterior/upstream rows.
Parser and synthetic comparisons passed; this is a replay improvement,
not full-host evidence. Check both process exits and the actual emitted
footprint before proposing any road credit.
