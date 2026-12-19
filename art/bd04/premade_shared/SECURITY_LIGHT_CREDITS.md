# Security Light

**Security Light** by Maximilian Schuster, from [Poly Haven](https://polyhaven.com/a/security_light), [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The source is the 4K glTF in Breakwater Docks Pack 06. `security-light-lod.glb` incorporates the two original mesh components with unchanged mesh topology and embeds texture maps resized to a maximum of 512 pixels. No source maps are needed beside this GLB; Godot may extract the embedded maps on first import. 371,320 bytes; SHA-256 `40cb3a0e7da426fa212ddc9072552e8ccf5f95c1a4fbf29172ea485479554f36`.

R7 plan match: **A287 wall luminaire**. This fixture is shared; use `res://art/bd04/premade_shared/security-light-lod.glb` rather than storing another copy. Its local +Z is the wall-outward axis; origin is the screw plate nominal pivot. Reproduce using `tools/breakwater_qa/import_security_light_pack06.py`.
