# J22 is a coupled junction and two-crossing design, not a road weld

Scope: surveyed R401 s98.75 (proposed south approach), R401 s123.75 (existing southern end of R401LongClosed, the north approach to J22), R402 s19.25 (proposed west approach). Analytic portal profiles, not newly measured native colliders: the proposed industrial strips must pass their own native and cap checks. Nothing here changes terrain, artwork, access or route status.

## What the survey allows and what it does not

- The R401 and R402 survey centrelines almost meet at J22 (R401 projects 9.45 mm off the plan point, R402 meets it). Center heights there are 0.985811 m (R401) and 0.986 m (R402). Of the three portal chords the largest vertical separation is 18.05 mm over 23.05686 m. A flat plane through those centers still misses the authored carriageway cross-section by 72.94799 mm and a sampled kerb/footway by 82.57522 mm. Preserve crowned approaches instead of welding a flat T.
- The R402-carriageway edge projection meets R401's edge around R402 s3.30–4.03, depending on side. An idealized smooth blend of the branch's survey crown into that retained edge was tested over 4/8/12 m. Even 4 m continues through PC36 at s7.097 for every tested cross-section offset; 8/12 m also include PC40 at s10.138. This is not an accessibility claim or a local drainage design. It shows that even mildly sloping feasible ordinates cannot be picked separately from walking/skating crossing levels and kerb return geometry.
- PC36 preserves W404 and PC40 preserves K5-02. Their surveys are only 3.041 m apart on R402, and the existing 6 m protection envelopes have 140.80066 m² of shared area. The nominal T pavement already overlaps the two protected route corridors by 18.24972 m² and 25.54960 m², before any curb lowering, approach detail or traffic controls.
- Four turn variants (0, 2, 4 and 6 m fillet proxies) fit each of the four van centreline turns on their proposed pavement; none fit the rigid freight proxy, with a maximum sampled outside-paving body area of 0.37379 m². This cannot substitute for lane-based swept vehicle paths or establish safe access. Parametric test envelopes use sample-error inflation and the same vehicle parameters as the existing J17/J19 plan probes.
- A **25 m R401-only** geometrical join, capping the R402 branch, was also screened, not built. A full or left footway conflicts with W404 (6.99431 m²). A right footway clears W404 by 0.91700 m and K5-02 by 3.21288 m, but still overlaps reserved PC36/PC40 by 50.51136/3.99537 m². Do not narrow those buffers to claim 25 m.

## Next design gate

1. Preserve all three caps and treat PC36/PC40 crossing levels and J22 conflict controls as a single versioned drawing. Do not treat the two protected corridors as one without proving both tie-ins and a suitable revised crossing layout.
2. First produce a through-spine crown and shared T breakline surface with unchanged portal rails and explicit protected walk/skate crossings. Then redo outbound and inbound lane-based rigid freight sweeps, visibility and kerbs; the centreline proxy alone is insufficient.
3. Require geometric no-gap/no-double-owner mesh and native floor/collision tests with unchanged entrance holds before any gameplay release. If actual road gains are needed before this design is available, prioritize independently held routes or the native-surveyed J19 grade design, not a shortcut at J22.

```sh
/usr/bin/python3 tools/breakwater_qa/j22_shared_approach.py --verify
```
