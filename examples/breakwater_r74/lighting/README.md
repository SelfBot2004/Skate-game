# Private whole-district coastal daylight

WholeDistrictQA uses a static procedural cloud sky and a single matched
warm directional key over a cool ambient fill. The existing world light
and environment are overridden, not duplicated. All previous standalone
review scenes keep their original environment. No shader changes geometry,
weather gameplay, phase/time, shadows or performance on live maps.

The CPU/headless gate checks resource attachment, proper environment
isolation, light and sun direction, brightness/fog settings and unchanged
light roster. That is not a GPU screenshot, native Android frame benchmark
or confirmation of exact colour in every renderer. The sky has no licensed
third-party textures. Static radiance refreshes only on resource change.
