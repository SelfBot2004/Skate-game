# J19 surveyed shared-grade outline

**Carry forward the 2 m rounded return with an 8 m asphalt-grade blend.** This is a held design candidate, not an installed road, a native ground test, a pass for walking or traffic, or permission to remove any cap.

The earlier [J19 native portal preflight](J19_MINI_PREFLIGHT.md) captured 33 exact portal pins across the three surveyed arms, plus 33 matching pins 0.25 m inside their original held pavement. This pass archives the latter as compact numeric witnesses so the signed inward derivatives can be reproduced. The original maximum carrier plane errors (77.99 mm asphalt, 97.24 mm kerb/footway) still rule out the flat weld.

The outline keeps the original eased crown and interpolates only the residual between asphalt rays. Its weighted field uses each measured inward grade so other arms vanish quadratically toward the exact portal. Kerb and footway values are carried as separate pins, never smoothed into the asphalt. All 12 combinations were checked against the same four previous plan footprints and swept-centreline proxies.

- **2 m / 8 m:** 201.5761 m², 4,975 derivative columns at .20 m; maximum gradient **2.340217%**, p95 **2.032802%**. The 10 mm inward sample slopes differed by at most **0.0012398 percentage points** from the native signed edge witnesses. Exact pinned seam discrepancy was **0.00000357 mm** at most (floating-point rounding, not a construction tolerance).
- **Why not 4 or 6 m blends:** the corresponding peak gradients are 3.982424% and 2.858471%. Wider rounded returns offered no reduction to that peak and used more paving; a larger domain can trivially dilute the percentile, so the smallest nonzero return wins when peak gradients match. All eight earlier van/rigid centreline proxies remain fitted.
- **Protected paths:** actual preserved formation envelope has 1.551163 m to K3-10, 11.739995 m to W3-09 and 21.67556 m to ACC-B23. The native kerb and walk pins still range from approximately 0.673 m to 0.758 m. Those are fixed interfaces for a separate walk-return grade, not permission to change the paths.

Next, resolve curb returns/footway levels and local drainage (including a low-speed rider trajectory), then build one closed junction fixture using these height witnesses. Match the exact crown, check contact on old/new same-owner seams, verify actual lane-based wheel paths, and keep outer caps until their own later test.

```sh
# Optional: re-capture the inboard signed-grade witnesses from the existing native script.
godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/j19_native_portals.gd >/tmp/j19-portals.log
/usr/bin/python3 tools/breakwater_qa/j19_shared_grade.py --capture /tmp/j19-portals.log

# No Godot or terrain writes needed to repeat the analytic result.
/usr/bin/python3 tools/breakwater_qa/j19_shared_grade.py --verify
```
