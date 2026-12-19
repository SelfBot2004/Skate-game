# J25 held inbound revision

Use `J25InboundClosedQA.tscn` instead of, not alongside, `J25ClosedSharedPadQA.tscn`. This option brings the R401 inbound approach 2.254451 m further toward the previous road while retaining its own isolated physical stop. The nearer end feather moves out with the works screen; the opposing end, R405 length and the older interior geometry are unchanged. The earlier independent R401 road fixture and the R401–J25 gap are not opened.

An attempt to push the formation to world z=201.50 left only ~0.368 m to the guarded previous R401 formation; retaining z=201.75 provides ~0.606 m. The nearest W402 clearance remains ~1.289 m and PC45 reserve ~0.962 m outside the formation. This does not claim a road opening, turning/swept path approval, new R405 distance, playtest or Android validation.

Reproduce: `/usr/bin/python3 tools/breakwater_qa/j25_inbound_export.py --verify` and `godot --headless --path . --script res://tests/j25_inbound_gate.gd`.
