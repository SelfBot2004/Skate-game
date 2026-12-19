# N02 lamp 12 closed eastern link

This independent native QA preview adds **2.50 m** of full-width surveyed
7.30 m asphalt at **s345.00–347.50**. It links already-built N02 East
(s288.00–345.00) to NorthService N02 (s347.50–355.25), yielding **67.25 m**
inside one closed road envelope. It does not co-mount the distinct N02
s16.75–19.75 or s280–288 prototypes.

The outer verge on the lamp side starts narrowing at s342.50 and reaches
maintenance width by s344.10. The opposing verge tapers between s345.00
and s347.50 to the inherited maintenance cross-section. The separation
protects L-N02-12 without moving the lamp, changing asphalt or kerb
width, using another terrain owner, or opening K3-20. No continuous
pedestrian route is inferred through the maintenance shoulder.

The old inward work stops and inward feather are replaced only here,
while the original east N02 west-end and maintenance north-stage
far-end remain in place. No released mode, Android, rider or drainage
approval is claimed.

```sh
N02_LAMP12_EXACT=/tmp/n02-lamp12-exact.json \
  godot --headless --disable-render-loop --fixed-fps 60 --script tests/n02_lamp12_join_gate.gd
/usr/bin/python3 tools/breakwater_qa/n02_lamp12_join_footprint.py /tmp/n02-lamp12-exact.json
```
