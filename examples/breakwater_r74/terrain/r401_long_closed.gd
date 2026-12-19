extends "res://examples/breakwater_r74/terrain/r401_central_recovered.gd"
## Separate, capped R401 long section. Reuses the proven single-owner cut;
## chooses an independent register interval and leaves the central fixture alone.
const LONG_SPAN := Vector2(123.75,203.25)
const PATH_GUARDS := ["W404","K5-03","K5-02"]

func _closed_span() -> Vector2:
	return LONG_SPAN

func _closed_path_guards() -> Array:
	return PATH_GUARDS

func _closed_stat_key() -> String:
	return "r401_long_closed_span_m"

func _ready() -> void:
	r401_central_spans = [_closed_span()]
	super._ready()
	if r401_central_installed:
		stats.erase("r401_central_closed_span_m")
		stats[_closed_stat_key()] = _closed_span().y-_closed_span().x

func _covered_by_marking_sections(sections:Array,lo:float,hi:float) -> bool:
	for sec:Dictionary in sections:
		if sec.type!="hold" and float(sec.from_m)<lo and float(sec.to_m)>hi:
			return true
	return false

func _r401_central_prepare() -> bool:
	if r401_central_spans != [_closed_span()] or not is_equal_approx(n02_half_width_m,3.65) or not is_equal_approx(n02_cut_half_m,6.26):
		return false
	var plan_witness := false
	var guards := {}
	for rec:Dictionary in load_json(PLAN).get("items",[]):
		if rec.id=="R401":
			plan_witness = is_equal_approx(float(rec.width),7.3)
		if rec.id not in _closed_path_guards():
			continue
		var points := PackedVector2Array()
		for p:Array in rec.points:
			points.append(Vector2(p[0],p[1]))
		for contour:PackedVector2Array in Geometry2D.offset_polyline(points,float(rec.width)*.5+.25,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND):
			_r401_central_add_exclusion(contour)
			guards[rec.id] = true
	if not plan_witness or guards.size()!=_closed_path_guards().size():
		return false
	for rec:Dictionary in load_json(TERRAIN).get("road_profiles",[]):
		if rec.id=="R401":
			_r401_central_profile=rec.stations_m_x_z_y
	if _r401_central_profile.size()<2:
		return false
	var traffic:=load_json(P75_TRAFFIC)
	var safe_interval := false
	for rec:Dictionary in traffic.get("roads",[]):
		if rec.road!="R401" or not is_equal_approx(float(rec.width_m),7.3):
			continue
		for sec:Dictionary in rec.sections:
			var overlaps := float(sec.from_m)<_closed_span().y+N02_CAP_M and float(sec.to_m)>_closed_span().x-N02_CAP_M
			if overlaps and sec.type=="hold":
				return false
		safe_interval = _covered_by_marking_sections(rec.sections,_closed_span().x-N02_CAP_M,_closed_span().y+N02_CAP_M)
	var crossing_witness := false
	for rec:Dictionary in traffic.get("physical_crossing_candidates",[]):
		if rec.road!="R401":
			continue
		for segment:Array in rec.ends:
			var points := PackedVector2Array()
			for xy:Array in segment:
				points.append(Vector2(xy[0],xy[1]))
			var contours := Geometry2D.offset_polyline(points,6.,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND)
			if contours.is_empty():
				return false
			for contour:PackedVector2Array in contours:
				_r401_central_add_exclusion(contour)
			crossing_witness = crossing_witness or rec.id=="PC41"
	return safe_interval and crossing_witness
