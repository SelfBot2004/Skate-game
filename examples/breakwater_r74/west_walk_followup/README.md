# Western repair and heritage footway follow-up

WestFootwayFollowupQA is an opt-in extension of the 111.25 m western preview. It keeps all prior seams and terminal panels, mounts on the same single native terrain owner and retains the 645 m of existing batch road collision.

| Plan path | Hard chainage | Extra pavement |
| --- | ---: | ---: |
| W403 HeritageArm | 16.25–34.25 m | 18.00 m |
| W402 RepairNorthApproach | 70.25–77.25 m | 7.00 m |
| W402 MarineUpper | 92.75–103.25 m | 10.50 m |
| W402 MarineSouth | 106.75–117.75 m | 11.00 m |

Extra concrete totals 46.50 m excluding all end feathers. Both plans retain their original 2.50 m clear width, modelled 125 mm kerbs, scanned concrete slab finish and 1.2% formed crossfall. The W403 heritage piece follows the independent western viewing arm only. The shared W404 corner, B26 access threshold and any future protected crossing remain unbuilt here. All W402 links remain separate with eight additional physical end screens; no repair-district through route, stock rider approval or public opening is inferred.

Verification uses the eight-path native deck, kerb, exterior macro seam and closure checks with all earlier road controls; and OGR audits the exact native cut polygons and cap footprints against eight-metre junction/six-metre crossing buffers, prior western footways, actual nearby road cuts/caps, the independent J23/J25 envelopes, and the applicable route/access/asset reservations.

    WEST_FOLLOWUP_FOOTPRINT=/tmp/west-followup.json godot --headless --path . --script tests/west_footway_followup_gate.gd
    /usr/bin/python3 tools/breakwater_qa/west_followup_footprint.py /tmp/west-followup.json --verify

The W402 MarineUpper interior pavement cross-division is rephased by 85 mm to avoid a reproduced exact zero-radius ray miss at s96.45/u0. It changes neither the formed concrete surface nor any perimeter/cut/cap or test threshold. The original failing probe is retained.
