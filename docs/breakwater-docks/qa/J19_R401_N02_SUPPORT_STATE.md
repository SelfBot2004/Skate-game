# J19 / R401 / N02 stock support timing diagnostic

On the held public Godot preview, the test adds observers at physics
priorities -100 and +100 around the normal priority-0 stock rider. It never
sets floor state, sweep thresholds, snap, position, or motion inputs. Test
drivers use the existing stock protocols. Four wheel rays remain separate
from the independent native capsule sweeps. Qualified traces are sampled
on fall/recovery and every eighth retained-floor control tick.

```sh
godot --headless --disable-render-loop --fixed-fps 60 --path . \
  -s tests/diagnostics/j19_r401_n02_support_state.gd > /tmp/road-support.log
python3 tools/breakwater_qa/road_support_state_summary.py /tmp/road-support.log
```

This replay's 36 floor-state flags were all on rising-world-Y frames
and all reacquired on the next frame; the 34 without slide collisions
retained identical stock post-move Y and reconstructed pre-move intent.
Every flag independently found the exact pavement through all wheel rays
and a 3 mm capsule sweep, with actual travel 0.844–1.272 mm. Two flags
coincided with exact gate impacts, not unimpeded rolling. Millimetre-scale
contact evidence does not waive strict failures. Rising velocity itself
does not guarantee a flag (62 of 155 sparse retained-floor controls also
rose). See the [Godot floor snap property](https://docs.godotengine.org/en/stable/classes/class_characterbody3d.html#class-characterbody3d-property-floor-snap-length).

A narrowly scoped next experiment would independently compare the already
implemented 3 mm same-body rolling recovery on only these fixture bodies,
separating the two cap-hit events. Controls must include downhill rolling,
actual pop, side-wall contact, and lack of same-pavement support. Do not
change production mode or accept closure based on the diagnostic.
