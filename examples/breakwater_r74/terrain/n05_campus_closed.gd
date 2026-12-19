extends "res://examples/breakwater_r74/terrain/e06_workshop_closed.gd"
## Unmarked campus access: same section dimensions as E06, independent survey.
const CAMPUS_SPAN := Vector2(47.75,69.50)

func _closed_span() -> Vector2:
	return CAMPUS_SPAN

func _closed_paving_prefix(_i:int) -> String:
	return "N05Campus"

func _closed_stat_key() -> String:
	return "n05_campus_closed_span_m"

func _circle_guard(at:Vector2,radius:float) -> void:
	var ring:=PackedVector2Array()
	for i in 96:ring.append(at+radius*Vector2.from_angle(TAU*float(i)/96.))
	_r401_central_add_exclusion(ring)

func _r401_central_prepare() -> bool:
	if r401_central_spans != [CAMPUS_SPAN]:return false
	var width_ok:=false
	var lamps:=0
	for rec:Dictionary in load_json(PLAN).get("items",[]):
		if rec.id=="N05":
			width_ok=is_equal_approx(float(rec.width),2.*_closed_half_width())
		elif rec.id in ["L-N05-02","L-N05-03"]:
			_circle_guard(Vector2(rec.point[0],rec.point[1]),.65)
			lamps+=1
	for rec:Dictionary in load_json(TERRAIN).get("road_profiles",[]):
		if rec.id=="N05":_r401_central_profile=rec.stations_m_x_z_y
	var traffic:=load_json(P75_TRAFFIC)
	var lo:=CAMPUS_SPAN.x-N02_CAP_M
	var hi:=CAMPUS_SPAN.y+N02_CAP_M
	var clear_interval:=false
	for rec:Dictionary in traffic.get("roads",[]):
		if rec.road!="N05" or not is_equal_approx(float(rec.width_m),2.*_closed_half_width()):continue
		for sec:Dictionary in rec.sections:
			if float(sec.from_m)>=hi or float(sec.to_m)<=lo:continue
			if sec.type=="hold":return false
			if sec.type=="unmarked" and float(sec.from_m)<=lo and float(sec.to_m)>=hi:clear_interval=true
	var crossings:=0
	for rec:Dictionary in traffic.get("physical_crossing_candidates",[]):
		if rec.road!="N05":continue
		if rec.ends.is_empty():return false
		for segment:Array in rec.ends:
			var points:=PackedVector2Array()
			for xy:Array in segment:points.append(Vector2(xy[0],xy[1]))
			var contours:=Geometry2D.offset_polyline(points,6.,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND)
			if contours.is_empty():return false
			for contour:PackedVector2Array in contours:_r401_central_add_exclusion(contour)
		crossings+=1
	var junctions:=0
	for rec:Dictionary in traffic.get("junctions",[]):
		if "N05" not in rec.roads:continue
		_circle_guard(Vector2(rec.point_xz[0],rec.point_xz[1]),8.)
		junctions+=1
	return width_ok and lamps==2 and _r401_central_profile.size()>1 and clear_interval and crossings==3 and junctions==4
