# Breakwater Docks road handoff

This branch contains the complete recovered Checkpoint 22 source and the three subsequent closed road infills. It is a continuation point for development, not a release. The separate `development` branch has two newer isolated hero-ramp prototypes; they are not part of this recovered test baseline.

## Run from the repository root

Use Godot 4.8. Import first, then run the combined collision gate:

```sh
godot --headless --editor --import --path . --quit
godot --headless --path . --disable-render-loop --fixed-fps 60 --script res://tests/cp22_recovered_three_gate.gd
godot --path . res://examples/breakwater_r74/BreakwaterR74RecoveredThreeQA.tscn
```

See [combined fixture and test scope](examples/breakwater_r74/RECOVERED_THREE_QA.md) and the [road staging ledger](docs/breakwater-docks/R7.1/R74_Road_Staging_CP22.json). The ledger records 593.4 m staged at CP22, plus 41.5 m reconstructed afterward (N03 P03, E01 East, E05 West). The 3.83 km survey is not a finished network. Junctions and crossings remain closed. The 41,596-assertion combined gate covers geometry/collision, not stock-rider acceptance or Android performance.

## Continue here

1. Stage only source-valid road sections against the ledger and surveyed reserves. R401 Central and E03 Central now have independent capped fixtures; neither is an accepted connection.
2. Prove the native terrain seams, preserved clearance and physical caps before integrating any additional piece into the preview. Keep one terrain collision owner.
3. Run stock-rider acceptance before claiming a span is ride-ready. Design and validate junctions and crossings separately; leave them closed until then.
4. Keep the default game and Android release unchanged. Commit the test and evidence with each meaningful pass. Use checked-in notices for asset provenance; don't add restricted downloads or unpublished source references.

### R401 Central (separate fixture)

An additional 11.5 m of full-width carriageway and two footways is staged in a separate capped QA scene. This does not add an open connection or change the three-road preview. The Godot gate passed 14,922 checks; neither stock-rider nor phone acceptance has been run. See [R401 fixture notes](examples/breakwater_r74/R401_CENTRAL_RECOVERED_QA.md).

### E03 Central (separate fixture)

The capped E03 section adds 36.25 m of 7 m-wide hard carriageway with a south footway and a narrower north maintenance shoulder. It does not connect to the combined preview or open either protected crossing.

```sh
godot --headless --path . --disable-render-loop --fixed-fps 60 --script res://tests/e03_central_recovered_gate.gd
python3 tools/breakwater_qa/e03_central_recovered_survey.py # GDAL/OGR Python bindings
```

The [native gate result](docs/breakwater-docks/qa/e03-central-native.json) records 31,039 passing assertions. This is not a stock-rider or Android test.
