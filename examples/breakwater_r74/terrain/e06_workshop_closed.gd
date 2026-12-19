extends "res://examples/breakwater_r74/terrain/r401_long_closed.gd"
## Surveyed staff workshop approach. Independent capped test fixture only.
const WORKSHOP_SPAN := Vector2(9.75,36.5)

func _closed_span() -> Vector2:
	return WORKSHOP_SPAN

func _closed_half_width() -> float:
	return 2.75

func _closed_pave_half() -> float:
	return _closed_half_width()+N02_KERB_M+N02_FOOTWAY_M

func _closed_cut_half() -> float:
	return _closed_pave_half()+N02_FEATHER_M

func _closed_paving_prefix(_i:int) -> String:
	return "E06Workshop"

func _closed_stat_key() -> String:
	return "e06_workshop_closed_span_m"

func _r401_central_prepare() -> bool:
	var guards:={}
	var width_ok:=false
	for rec:Dictionary in load_json(PLAN).get("items",[]):
		if rec.id=="E06":
			width_ok=is_equal_approx(float(rec.width),2.*_closed_half_width())
		elif rec.id=="E03":
			var line:=PackedVector2Array()
			for xy:Array in rec.points:line.append(Vector2(xy[0],xy[1]))
			for ring:PackedVector2Array in Geometry2D.offset_polyline(line,float(rec.width)*.5+.25,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND):
				_r401_central_add_exclusion(ring)
				guards[rec.id]=true
		elif rec.id=="P72":
			var ring:=PackedVector2Array()
			for xy:Array in rec.geometry.coordinates[0]:ring.append(Vector2(xy[0],xy[1]))
			if ring.size()<4 or ring[0]!=ring[-1]:return false
			ring.resize(ring.size()-1)
			_r401_central_add_exclusion(ring)
			guards[rec.id]=true
	for rec:Dictionary in load_json(TERRAIN).get("road_profiles",[]):
		if rec.id=="E06":
			_r401_central_profile=rec.stations_m_x_z_y
	var traffic:=load_json(P75_TRAFFIC)
	var lo:=WORKSHOP_SPAN.x-N02_CAP_M
	var hi:=WORKSHOP_SPAN.y+N02_CAP_M
	var marked_clear:=false
	for rec:Dictionary in traffic.get("roads",[]):
		if rec.road!="E06" or not is_equal_approx(float(rec.width_m),2.*_closed_half_width()):continue
		for row:Dictionary in rec.sections:
			if float(row.from_m)>=hi or float(row.to_m)<=lo:continue
			if row.type=="hold":return false
			if row.type=="unmarked" and float(row.from_m)<=lo and float(row.to_m)>=hi:marked_clear=true
	for row:Dictionary in traffic.get("physical_crossing_candidates",[]):
		if row.road=="E06":return false # This fixture has no crossing records; review before expanding.
	var junctions:=0
	for row:Dictionary in traffic.get("junctions",[]):
		if "E06" not in row.roads:continue
		var ring:=PackedVector2Array()
		var center:=Vector2(row.point_xz[0],row.point_xz[1])
		for i in 96:ring.append(center+8.*Vector2.from_angle(TAU*float(i)/96.))
		_r401_central_add_exclusion(ring)
		junctions+=1
	return width_ok and guards.size()==2 and _r401_central_profile.size()>1 and marked_clear and junctions==2
