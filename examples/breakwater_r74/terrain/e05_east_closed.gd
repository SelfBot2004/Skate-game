extends "res://examples/breakwater_r74/terrain/e05_west_recovered.gd"
## Full footways east of the PC50 hold. Not a freight connection.
const EAST_SPAN := Vector2(122.,155.25)

func _e05_span_stat() -> String:
	return "e05_east_closed_span_m"

func _e05_west_prepare() -> bool:
	e05_west_spans = [EAST_SPAN]
	for row:Dictionary in load_json(TERRAIN).get("road_profiles",[]):
		if row.id=="E05":
			_e05_west_profile=row.stations_m_x_z_y
	if _e05_west_profile.size()<2:
		return false
	var traffic:=load_json(P75_TRAFFIC)
	var covered := 0.
	var lo:=EAST_SPAN.x-N02_CAP_M
	var hi:=EAST_SPAN.y+N02_CAP_M
	for row:Dictionary in traffic.get("roads",[]):
		if row.road!="E05" or not is_equal_approx(float(row.width_m),2.*E05_HALF):
			continue
		for section:Dictionary in row.sections:
			var length:=minf(hi,float(section.to_m))-maxf(lo,float(section.from_m))
			if length<=0.:
				continue
			if section.type=="hold":
				return false
			covered+=length
	if not is_equal_approx(covered,hi-lo):
		return false
	var paths:=0
	var building:=false
	for row:Dictionary in load_json(PLAN).get("items",[]):
		if row.id in ["W6-B24","ACC-B24","E02","W3-10"]:
			if not _east_guard(row.points,float(row.width)*.5+.25):
				return false
			paths+=1
		if row.id=="B09" and row.get("bounds",[]).size()==4:
			var q:Array=row.bounds
			var a:=Vector2(q[0],q[1])-Vector2.ONE*.25
			var z:=Vector2(q[2],q[3])+Vector2.ONE*.25
			_e05_west_add_exclusion(PackedVector2Array([a,Vector2(a.x,z.y),z,Vector2(z.x,a.y)]))
			building=true
	var crossings:=0
	for row:Dictionary in traffic.get("physical_crossing_candidates",[]):
		if row.road!="E05":
			continue
		for ends:Array in row.ends:
			if not _east_guard(ends,6.):
				return false
		crossings+=1
	var junctions:=0
	for row:Dictionary in traffic.get("junctions",[]):
		if "E05" not in row.roads:
			continue
		var polar:=PackedVector2Array()
		for i in 96:
			polar.append(Vector2(row.point_xz[0],row.point_xz[1])+Vector2.from_angle(TAU*float(i)/96.)*8.)
		_e05_west_add_exclusion(polar)
		junctions+=1
	return building and paths==4 and crossings==4 and junctions==3

func _east_guard(points:Array,radius:float) -> bool:
	var line:=PackedVector2Array()
	for xy:Array in points:
		line.append(Vector2(xy[0],xy[1]))
	if line.size()<2:
		return false
	var shapes:=Geometry2D.offset_polyline(line,radius,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND)
	for outline:PackedVector2Array in shapes:
		_e05_west_add_exclusion(outline)
	return not shapes.is_empty()
