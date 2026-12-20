# E05 s31 terminal: actual source-face export and overlap veto

The Godot diagnostic builds the unchanged held E05 s10–31 terrain recipe
using its original native source and actual authored terrain grid. It
exports the old upper terminal fade without mounting a scene. Its 308
triangles are a separable section of TieInCaps and span s31–32.25; no
source face straddles s31. The cut line exposes all 15 exact source s31
profile vertices. There are 2,128 earlier or seam-ending source triangles
to retain, including the untouched lower fade.

The old upper fade covers 15.243488 m². GDAL finds 13.621446 m² overlap
with the proposed hard ribbon alone. At s32.25 the sampled old fade is
97.219 mm below the proposed hard footway at +5.46 m and 78.821 mm above
the proposed asphalt edge at −3.50 m. Neither overlaying the ribbons
nor directly joining at the end of the fade is an exact weld.

Future one-owner trial: remove only those 308 old upper fade triangles,
never the original hard faces or lower fade. Reuse the 15 exact seam
coordinates, not independently recomputed section samples. Continue
from s31 in a separate owner shape without overlapping old floor,
keep and retest the original s31 barrier, and union the macro terrain
cut only once. A full native host still needs to prove old collider and
cap witnesses, exact new ownership, outer shoulder and approach welds.
Nothing was installed or credited.

    godot --headless --path . --disable-render-loop --fixed-fps 60 \
      -s tests/e05_pc18_terminal_fade_source.gd |
      sed -n 's/^E05_TERMINAL_SOURCE //p'
    /usr/bin/python3 tools/breakwater_qa/e05_pc18_terminal_source.py
