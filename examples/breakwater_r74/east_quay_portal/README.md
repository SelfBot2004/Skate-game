# East quay recovery entry (closed QA only)

This opt-in scene co-mounts the existing east road preview and its validated wayfinding signs and exposes a single recovery point, `e01-quay-recovery` at E01 **s166.75**, facing inward toward customs. It is separate from the ordinary stock navigation harness and its s164.15 reverse-route start. The original E01 quay end barrier remains closed; there is no path to E02, no teleport link, and no outside entry. The scene does not change roads, barriers, wayfinding, input, saves or the default game scene.

The portal is a local support API, not a second gameplay controller. Inside the derived scene, call `QuayReturnPortal.resolve_portal("e01-quay-recovery")` after physics has populated the native world. It returns a pose only when both original E01 far barriers are installed, the full board envelope and 2.50 m inward runout have native E01 road support, and the stock capsule is not obstructed. Consumers may use the pose or call `spawn_return_rider()` for one stock rider; neither call chooses a fallback road or changes an existing rider.

```sh
godot --headless --path . -s tests/east_quay_portal_gate.gd
```

The short cold-start/runout test does not replace separate bidirectional rider acceptance or phone testing.
