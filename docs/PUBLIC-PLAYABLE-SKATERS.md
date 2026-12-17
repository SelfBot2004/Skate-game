# Public prototype skater visuals

Open **Settings** in the ramp prototype and choose **Blue skater**, **Goth skater**, or **Draft skater** (if bundled). **Prototype skater** remains the default. The choice is saved locally. No gameplay inputs or physics parameters are changed.

The imported skeletons use a small render-only procedural stance with board-relative feet, leaning during steering and a crouch during an ollie. This is not the private build's foot-plant, animation, trick, ragdoll, or outfit systems. Missing or incompatible assets leave the prototype visuals available.

Desktop check (Godot 4.8, use a fresh data directory):

```sh
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --editor --import --quit
godot --headless --fixed-fps 60 --script tests/public_playable_skater_gate.gd
godot --headless --fixed-fps 60 --script tests/public_runtime_gate.gd
```
