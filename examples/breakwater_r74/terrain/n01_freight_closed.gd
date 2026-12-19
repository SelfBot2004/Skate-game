extends "res://examples/breakwater_r74/terrain/r401_long_closed.gd"
## Independent N01 road preview; no adjoining section or junction is opened.
const N01_SPAN := Vector2(136.5,162.)
const PRESERVED_LAMPS := ["L-N01-05","L-N01-06"]

func _closed_span() -> Vector2:
	return N01_SPAN

func _preserved_lamps() -> Array:
	return PRESERVED_LAMPS

func _closed_stat_key() -> String:
	return "n01_freight_closed_span_m"

func _closed_paving_prefix(_i:int) -> String:
	return "N01Freight"

func _r401_central_prepare() -> bool:
	if r401_central_spans != [_closed_span()] or not is_equal_approx(n02_half_width_m,3.65) or not is_equal_approx(n02_cut_half_m,6.26):
		return false
	var plan_witness := false
	var lamps := {}
	for rec:Dictionary in load_json(PLAN).get("items",[]):
		if rec.id=="N01":
			plan_witness=is_equal_approx(float(rec.width),7.3)
		elif rec.id in _preserved_lamps():
			_n01_circle(Vector2(rec.point[0],rec.point[1]),.65)
			lamps[rec.id]=true
	for rec:Dictionary in load_json(TERRAIN).get("road_profiles",[]):
		if rec.id=="N01":
			_r401_central_profile=rec.stations_m_x_z_y
	if not plan_witness or lamps.size()!=_preserved_lamps().size() or _r401_central_profile.size()<2:
		return false
	var lo := _closed_span().x-N02_CAP_M
	var hi := _closed_span().y+N02_CAP_M
	var valid := false
	var traffic := load_json(P75_TRAFFIC)
	for road:Dictionary in traffic.get("roads",[]):
		if road.road!="N01" or not is_equal_approx(float(road.width_m),7.3):
			continue
		for segment:Dictionary in road.sections:
			if segment.type=="hold" and float(segment.from_m)<hi and float(segment.to_m)>lo:
				return false
			if segment.type!="hold" and float(segment.from_m)<lo and float(segment.to_m)>hi:
				valid=true
	var crossings := 0
	for row:Dictionary in traffic.get("physical_crossing_candidates",[]):
		if row.road!="N01":
			continue
		for segment:Array in row.ends:
			var points := PackedVector2Array()
			for xy:Array in segment: points.append(Vector2(xy[0],xy[1]))
			var rings := Geometry2D.offset_polyline(points,6.,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND)
			if rings.is_empty(): return false
			for ring:PackedVector2Array in rings: _r401_central_add_exclusion(ring)
		crossings+=1
	var junctions := 0
	for row:Dictionary in traffic.get("junctions",[]):
		if "N01" in row.roads:
			_n01_circle(Vector2(row.point_xz[0],row.point_xz[1]),8.)
			junctions+=1
	return valid and crossings==3 and junctions==4

func _n01_circle(at:Vector2,radius:float) -> void:
	var circle := PackedVector2Array()
	for i in 96:
		circle.append(at+radius*Vector2.from_angle(TAU*float(i)/96.))
	_r401_central_add_exclusion(circle)
