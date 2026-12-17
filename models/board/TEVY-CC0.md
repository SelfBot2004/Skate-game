# Tevy Street Skateboard (CC0 1.0)
Original: Tevy, Street Skateboard v1 LOD1, https://tevy.dev/models/street-skateboard
Source GLB: https://tevy.dev/models/street-skateboard/v1/lod1.glb
License: https://creativecommons.org/publicdomain/zero/1.0/
Pinned original SHA-256: 974c2ee486aca3c68a4522f57905e044d8e28cd8297c9401a2c169d534700f3e

SkateLab changes: decoded meshopt/quantization and KTX2 for Godot; refitted deck footprint, stance surface and wheelbase; split deck for reversible top/bottom artwork; removed duplicate hardware from the deck mesh. The standing surface stays in the gameplay envelope but the visible maple is 15 mm thick. Truck upper fittings bridge the new underside and the board and skater presentation lower together only for a boardslide. This fit is not a manufacturing-accurate board. No imported collisions or dependencies at runtime. Desktop GPU timing and Galaxy A15 performance were not measured.

Rebuild in a disposable directory with node/npm and Python 3. Copy the adjacent source scripts from tools/board into the directory. Install project dependencies from its package.json/package-lock.json (npm ci --ignore-scripts for the conversion shown, using the platform's published sharp optional dependencies). Copy node_modules/three/examples/jsm/libs/basis/basis_transcoder.js to basis.cjs. Run node decode_tevy.mjs ORIGINAL.glb decoded.glb, python3 fit_tevy.py decoded.glb fitted.glb, and node compact_tevy.mjs fitted.glb tevy_street.glb. Godot imports the final asset offline.

Public prototype variant: embedded PNGs were capped at 512 px with `tools/board/resize_glb_images.py` (Python 3 with Pillow), preserving geometry, moving parts and UVs. After producing the offline fitted GLB above, run that script with source and destination GLB paths. The public prototype currently demonstrates rolling wheels and does not implement boardslides.
