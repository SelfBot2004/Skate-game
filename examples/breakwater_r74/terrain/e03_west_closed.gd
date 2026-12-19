extends "res://examples/breakwater_r74/terrain/e03_central_recovered.gd"
## West rail-side section with two full footways, isolated from J15/J19.
const WEST_SPAN := Vector2(28.,69.75)
const PATHS := ["ENV-CV14","ENV-CV26","K3-17","W3-04","E05"]

func _closed_span() -> Vector2:
	return WEST_SPAN

func _closed_paths() -> Array:
	return PATHS

func _e03_span_stat() -> String:
	return "e03_west_closed_span_m"

func _e03_negative_pave() -> float:
	return E03_PAVE

func _e03_negative_cut() -> float:
	return E03_CUT

func _e03_central_prepare() -> bool:
	e03_central_spans = [_closed_span()]
	for row:Dictionary in load_json(TERRAIN).get("road_profiles",[]):
		if row.id=="E03":
			_e03_central_profile=row.stations_m_x_z_y
	if _e03_central_profile.size()<2:
		return false
	var traffic:=load_json(P75_TRAFFIC)
	var clear_section:=false
	var lo:=_closed_span().x-N02_CAP_M
	var hi:=_closed_span().y+N02_CAP_M
	for row:Dictionary in traffic.get("roads",[]):
		if row.road!="E03" or not is_equal_approx(float(row.width_m),2.*E03_HALF):
			continue
		for section:Dictionary in row.sections:
			if section.type=="hold" and float(section.from_m)<hi and float(section.to_m)>lo:
				return false
			if section.type!="hold" and float(section.from_m)<lo and float(section.to_m)>hi:
				clear_section=true
	var paths:=0
	for row:Dictionary in load_json(PLAN).get("items",[]):
		if row.id not in _closed_paths():
			continue
		var line:=PackedVector2Array()
		for xy:Array in row.points:
			line.append(Vector2(xy[0],xy[1]))
		if not _closed_line_guard(line,float(row.width)*.5+.25):
			return false
		paths+=1
	var crossings:=0
	for row:Dictionary in traffic.get("physical_crossing_candidates",[]):
		if row.road!="E03":
			continue
		for ends:Array in row.ends:
			var line:=PackedVector2Array()
			for xy:Array in ends:
				line.append(Vector2(xy[0],xy[1]))
			if not _closed_line_guard(line,6.):
				return false
		crossings+=1
	var junctions:=0
	for row:Dictionary in traffic.get("junctions",[]):
		if "E03" not in row.roads:
			continue
		var polar:=PackedVector2Array()
		for i in 96:
			polar.append(Vector2(row.point_xz[0],row.point_xz[1])+Vector2.from_angle(TAU*float(i)/96.)*8.)
		_e03_central_add_exclusion(polar)
		junctions+=1
	return clear_section and paths==_closed_paths().size() and crossings==4 and junctions==4

func _closed_line_guard(line:PackedVector2Array,radius:float) -> bool:
	if line.size()<2:
		return false
	var shapes:=Geometry2D.offset_polyline(line,radius,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND)
	for outline:PackedVector2Array in shapes:
		_e03_central_add_exclusion(outline)
	return not shapes.is_empty()
