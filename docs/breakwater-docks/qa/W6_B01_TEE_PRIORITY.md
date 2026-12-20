# W6-B01 staff-exit tee: exact inputs captured

The [plan screen](w6-b01-tee-priority.json) identifies a 3.00 m gap
between the verified 8.25 m north and 8.00 m south leaves. Joining
them would produce a 19.25 m footway behind the original outside
stops. The candidate keeps the 2.00 m clear width at x −327, between
z −61.50 and −58.50. The only projected overlap is the intended
W6-P01 reserve; that reserve is not a built connection. No unrelated
guard fails the 0.40 m minimum.

The [unmodified native reference](w6-b01-tee-terminal-native.json)
records each end's 16 distinct source vertices, packed XYZ, and 12
original end-wall faces. All four original panels passed six two-way
rays apiece. The original closed door was still the first hit on its
normal, and 80 old road stops remained installed. Godot 4.8, fixed
60 Hz, clean exit.

The [later isolated floor test](W6_B01_PROTECTED_GAP_NATIVE.md)
matched the native top rings while preserving the original end walls
and all four panels. Any separate traversal trial still needs a clear
old toe/edge and independently verified alternate closure. No
traversal or release is implied by this source capture.

```sh
/usr/bin/python3 -B tools/breakwater_qa/w6_b01_tee_plan_screen.py
B01_TERMINAL_OUT=/tmp/b01-terminal-source.json godot --headless --path . \
 --disable-render-loop --fixed-fps 60 -s tests/diagnostics/w6_b01_terminal_capture.gd
```
