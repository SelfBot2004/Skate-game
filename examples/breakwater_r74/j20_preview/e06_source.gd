extends "res://examples/breakwater_r74/terrain/e06_workshop_closed.gd"
func _r401_central_stations(span:Vector2)->Array[float]:
	var stations:Array[float]=[]
	for s:float in super._r401_central_stations(span):
		if s>=span.x:stations.append(s)
	return stations
func prepare_source(base_grid:Dictionary)->bool:
	grid=base_grid
	r401_central_spans=[WORKSHOP_SPAN]
	if not _r401_central_prepare():return false
	var p:=_r401_central_build(WORKSHOP_SPAN)
	if p.is_empty():return false
	_r401_central_cuts.assign(p.cuts)
	_r401_central_parts.assign([p.parts])
	_r401_central_bounds=_r401_central_cuts[0].bounds
	for cut:Dictionary in _r401_central_cuts:
		_r401_central_bounds=_r401_central_bounds.merge(cut.bounds)
	return true
