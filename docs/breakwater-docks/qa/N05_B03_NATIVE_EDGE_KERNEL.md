# B03 small native seam reproducer

The [12 actual source faces](n05-b03-full-source-export.json) suffice.
In Godot 4.8.stable.official.6b1d9928d the isolated no-apron kernel reproduced
both **11/11 original and 11/11 candidate centre height+normal signatures**
from the full mounted native host. It additionally samples ±2 mm laterally.
No cutter was accepted and no full fixture or route changed.

The [float32 plane audit](n05-b03-source-edge-audit.json) associates seven
exact shared-edge normal switches with original face 4418→4411; a lower
endpoint at z=-40 switches 4406→4418. Both competing planes are still
present. A ninth mismatch, x=-195.000061 m, is strictly off that edge and
remains on original face 4416, but a replacement facet has a different
normal. The two named retained witnesses are also separate exact
signature failures. The rounded mesh has no additional zero-area triangles.
A lateral miss at the narrow residual is not a protected miss: the -2 mm
sample crosses into the intended cutter, while the named centre stays
outside by 1.268 μm and must remain protected.

Reversing the replacement facet order, reversing the original source input
order, or both left only two of eleven centres within the old numeric
tolerance and zero exact signatures. None changed any bilateral native
result from the rejected candidate. Do not spend another full host run on
these simple order changes. A useful next candidate would preserve a larger
far-field uncut shape and use a local conforming cut near the true boundary;
this kernel provides a fast exact comparison before the mandatory full
2,075-control replay. Do not move the protected ray positions.

```sh
q=docs/breakwater-docks/qa
/usr/bin/python3 -B "$q/n05_b03_source_edge_audit.py"
/usr/bin/python3 -B "$q/plan_n05_b03_curved_apron.py" >/tmp/b03-plan.json
/usr/bin/python3 -B "$q/n05_b03_full_source_plan.py" /tmp/b03-plan.json \
  "$q/n05-b03-full-source-export.json" >/tmp/b03-repl.json
godot --headless --path . --fixed-fps 60 --disable-render-loop \
  -s "$q/n05_b03_source_edge_kernel.gd" -- "$q/n05-b03-full-source-export.json" \
  /tmp/b03-repl.json "$q/n05-b03-full-source-replay-native.json"
```
