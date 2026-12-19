# Held N06 compact service pilot
The opt-in scene retains the complete prior road preview, with all its existing terminal barriers, and adds two closed full-width sections. The nominal corridor cannot fit its existing parallel skate reservations, two standard edges and 7.0 m of asphalt. A checked 0.75 m northward alignment on this part and 0.54 m edges each side retain both skate ribbons. Each side consists of a 160 mm kerb, 180 mm service strip and 200 mm terrain blend; no new walking route is claimed.

The hard windows are s148.75–163.50 and s168.75–176.75, 22.75 m of new asphalt in total. The physical light-column reservation between those windows is retained. PC14/PC15 and ACC-B10 remain unchanged. Neither section touches the previous N06 pavement. The road does not open, connect to the stunts or alter the default game.

The terrain extends the common batch builder. All sections share one macro owner, so the new formation replaces old ground rather than stacking a second collider. Native asphalt/grade and paired protected-floor controls use `tests/n06_reprofile_terrain_gate.gd`; physical barriers and stock rider checks use the existing batch gates and the two span IDs. Plan evidence is reproducible with `tools/breakwater_qa/n06_reprofile_plan.py`.

R405's earlier alignment cannot be advanced as a separate road strip: its first 22 m overlaps R401/J25, followed by the two protected crossings (K5-07/PC45 and K5-06/PC44). A coordinated junction and crossing design must precede any connected pavement there.
