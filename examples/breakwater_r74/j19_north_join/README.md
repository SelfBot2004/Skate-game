# Closed J19–E03 West north portal trial

Open **BreakwaterJ19NorthTieQA.tscn** in Godot. It composes the previously separate E03 West approach with the existing E05–J19 joined preview, in one macro terrain fixture. It does not change the previous scenes or game start.

The independent E03 West hard strip s28–69.75 (41.75 m) is carried forward, not counted as new length. Its short inward feather from s69.75 to 71.00 is replaced by the pinned extension of the grade pad. The same 2 m kerb-return outline, surveyed profile, and 8 m crown blend remain. The north seam has the original section ordinates at asphalt, kerb and walk; it restores 1.30 m of hard approach to the seam (+9.10 m² of hard asphalt area, largely regraded old feather). The E03 West outside construction guard near s28.16, the E05 east outside guard near s27.59, and the J19 south guard remain. The internal north guard is omitted only in this opt-in, connected engineering fixture. No crossing or E03 South approach opens.

Validation is geometry and physics ownership only, not a stock rider, vehicle swept-path, drainage or Android approval. No already staged road is added to the ledger.

    /usr/bin/python3 tools/breakwater_qa/j19_surface_export.py --north-join --verify
    godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/j19_north_tie_gate.gd
