extends "res://examples/breakwater_r74/terrain/e03_mid_closed.gd"
## An unattached source-only builder. Only the original inward terminal
## feather is omitted; no extra ground or duplicate owner is instantiated.
func _e03_central_stations(span:Vector2)->Array[float]:
	var original:=super._e03_central_stations(span)
	var filtered:Array[float]=[]
	for s:float in original:
		if s>=span.x:filtered.append(s)
	return filtered

func prepare_source(base_grid:Dictionary)->bool:
	grid=base_grid
	if not _e03_central_prepare():return false
	var proposal:=_e03_central_build(_closed_span())
	if proposal.is_empty():return false
	_e03_central_cuts.assign(proposal.cuts)
	_e03_central_parts.assign([proposal.parts])
	_e03_central_bounds=_e03_central_cuts[0].bounds
	for cut:Dictionary in _e03_central_cuts:
		_e03_central_bounds=_e03_central_bounds.merge(cut.bounds)
	return true
