# R7.4 hero construction checkpoint 01

Parallel work while Coda's private road build is unavailable. No live scene or rider code changed.

Run in Godot editor: scenes/r74_hero_fixture.tscn. Headless smoke test:
`godot --headless --path . --script res://tests/r74_hero_fixture_gate.gd`.

A15 reuses the original 137m profile at the exact reserved longitudinal extent (100..237), 22m ride strip. H01 has a 28m flat approach, R10 circular transition and 2m vertical extension, 18m width. H02 has R6.5 transitions, 1.5m vertical extensions, 12m flat, 24m width and 3m decks. Its vertical extension adds height, not longitudinal length; actual deck-to-deck extent is 31m. Geometry and collision share meshes. These are isolated ride-surface fixtures, not finished attractions: structural supports (except legacy A15 supports), coping, edge protection, access, recovery, terrain blending and actual rider tests remain open. H01 orientation and H02 orientation are provisional within reserved bounds. No terrain or road duplication. No runtime test executed in authoring environment.

Next: survey road/terrain handoff, construct supports and access, then H03/H03D excavations, H06 loading plinth, H07 container structure, H04 hull and H05 roof. H08 stays isolated until inverted-contact tests. Preserve all 87 ground stunt reservations and their host roles.
