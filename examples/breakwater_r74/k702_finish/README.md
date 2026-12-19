# K7-02 basin promenade — surveyed slab and kerb finish

Optional scene `K702FinishQA.tscn` skins the previously accepted 60 m of K7-02 only. It uses the mesh's survey UV2 for saw cuts and kerb joints rather than projecting a straight texture through the curved alignment. Across 60 m the pattern has 22 theoretical saw cuts spaced about 2.47–3.08 m apart. Muted uneven concrete panels and edge staining reuse the existing project concrete scan; no added art files, raised overlays, gameplay geometry, or claims of accessible crossing status. The earlier protected routes and both temporary end screens stay unchanged.

Run `godot --headless --path . --script res://tests/k702_finish_gate.gd` for the native mount, collision-face equality, ray controls and localized material checks. Actual GPU-rendered appearance and Android remain unverified by the headless gate.
