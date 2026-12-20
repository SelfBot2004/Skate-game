# W402 alternate east return location (plan only)

GDAL/OGR on fca50b64 surveyed context, guard set and exact captured binary32 physical atlas. New 3m return at s14.25–17.25 (u−4.50 to −1.50 terrain band) avoids any change in the rejected old cut and all six captured native macro faces, including face19073. No overlap with original W402 caps; 3.190013m clearance. Nearest other guard is 4.138036m. Entire terrain band is inside land. The old source capture ends at approximately s14.188, so this is **not** proof of clean physical terrain in the new location. The new stem projection is also screened; keep its macro collision untouched and treat it as a route on existing formation, not a new overlay.

Run from an isolated checkout with the tracked examples and GDAL:
/usr/bin/python3 -B tools/breakwater_qa/w402_east_relocation_screen.py

The existing s10.75–13.75 native hard-edge extraction and cage cannot authorize the relocated join. Next capture the relevant original physical terrain and exact preserved pavement/kerb rings from the new coordinates, grade the welded return, construct and sweep the relocated closed cage, and repeat native same-owner checks. No road length, playable opening, or release.

## Optional Debug Draw 3D proof

Copy w402_debug_draw_native_ray_controls.gd to the isolated cached Debug Draw 3D 1.7.3 smoke project. Run `godot --headless --path <isolated-project> --disable-render-loop --fixed-fps 60 -s <script>`; repeat without the extension registration. Current Godot 4.8.0 stable official (6b1d9928d) returned native [true,false,true] both times (two boxes separated by 200mm), with overlay present only in the plugin arm. Red/green display merely reports native results; no pixels rendered, no game dependencies changed, and no W402 native mount executed. In W402 color the recorded actual ray miss red and control hits green against their recorded collider/face IDs; a visible seam with continuous hits is not evidence of lost collision and a missing ray cannot be dismissed as a visual seam.
