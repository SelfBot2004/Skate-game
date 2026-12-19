# E02 eastern freight spine, closed engineering review
Open `review/BreakwaterE02Review.tscn` in Godot 4.8. It has one new
view for both sections and their unfinished intervening gap. The
sixteen previous review stations and live map menu are unchanged.

Two separated E02 road surfaces follow the pinned R7.1 profile and
width: 27 m at s52–79 and 49 m at s96–145. Each has a crowned 7.3 m
carriageway, kerbs, two 1.8 m footways, formed shoulders and two
native tie-ins. Source chainage is distance along the surveyed road,
not a straight endpoint distance. No new runtime route connection.

- WST15 workshop waste clearance interrupts the road; neither its gate,
  vehicle sweep, enclosure nor collection operations were built.
- J17, J18 and J07 remain unbuilt; PC03 and PC35 remain held. Sixteen
  floor owners share one native formation. Four separate screens
  physically close the two stretches.
- Four visual-only patch variants and a sealed service cover are
  fitted into the new carriageways only. They do not change collision
  or add usable utility service, through traffic, road-control logic,
  bulk objects, shortcuts, live map entries, or route permissions.
- Native wheel-side grade was measured in 86 places: approximately
  1.931–1.934% crossfall and 120.46–120.58 mm from running edge to the
  footway sample. That measurement is not engineering certification.
- Three injected bad alignment proposals (J17, WST15 area merger and
  J18) produced no E02 terrain or gate and retained all 43 prior
  concave shape arrays exactly. The road owner's 26,951 checks pass.
  Current checkpoint evidence records separate strict stock rider
  outcomes, which can differ from static geometry verification.

The offline preview uses actual exported Godot meshes, with illustrative
materials and lighting. The separate gap is intentional. No phone
timings or final shaders were verified on device.

Exact integrated native results: 92,330 assertions, 530 unchanged inherited
collision fingerprints, 20,328 true triangle rays. The two footprints are
14.5 m apart along the unbuilt centreline and 11.296 m apart at their closest
plan corners, overlapped area zero; WST15 remains 1.152 m clear of new formation.
All 475 closure checks passed, including 104 true capsule contacts.

All 196 intended stock ride actions completed, including 36 attempted
overruns that settled against real caps without active braking. Strict
contact passed 88/196 (19/98 on the 27 m section and 69/98 on the 49 m section).
The other 108 runs remain failures of the strict release criteria. All
483 transient floor flags had physical contact with the exact same
carriageway under a read-only 3 mm query; there were no missing rays or
full-board lift gaps across 12,045 instrumented wheel frames. No controller
option was installed and both sections stay closed.
