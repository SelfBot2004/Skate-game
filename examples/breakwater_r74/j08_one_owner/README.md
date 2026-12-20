# J08 single-owner reduced trial

This scratch trial uses the committed compact generator with the existing
+2 m N03 offset. It extends the hard interval to station 398.25 using the
same owner, rather than layering new asphalt over the existing feather.
The reduced test builds the former terminal barrier using the exact old
394.25 endpoint and checks its native obstruction across the width.

```sh
timeout 420 godot --headless --path . --disable-render-loop --fixed-fps 60 \
  -s tests/j08_one_owner_reduced.gd
```

The reduced native run passed all 82 checks: 55 asphalt rays and 21
obstruction rays on the original cap at s394.09. Maximum asphalt ray
error was 0.00319 mm. The generator accepted 39 cut quads. The longer
run completed with exit 0; the initial 90-second run timed out.

No scene currently uses this trial. There is no full host, no GDAL
comparison against emitted native cuts, no approved replacement,
and no credited length.
