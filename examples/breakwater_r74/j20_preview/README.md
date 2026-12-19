# J20 bounded workshop stub

Open **BreakwaterJ20WorkshopPreviewQA.tscn** for native review. This is an opt-in J20 grade pad with one connection to the existing E06 workshop approach at s9.75. It removes only the obsolete inward terrain taper s8.50–9.75 in this new composite, not the existing hard workshop strip or its far stop near s36.34. No E03 street is opened: the two E03-facing sides terminate 1.30 m inside their analytical portals and carry physical construction barriers.

The full-width new local grade comes from the roadway surveys with a 2 m rounded return and controlled crowns, and is screened against mapped reservations including W6-B21. The joined E06 face uses the same piecewise section as the existing workshop road; separate toe, kerb, footway and feather grades remain distinct. A short portion of the apron replaces a soft terminal component, not a new road length claim. No junction authorization, crossing or vehicle/rider performance claim follows from this only.

    /usr/bin/python3 tools/breakwater_qa/j20_surface.py --verify
    godot --headless --disable-render-loop --fixed-fps 60 --path . -s tests/j20_workshop_preview_gate.gd
