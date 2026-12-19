extends "res://examples/breakwater_r74/terrain/e05_west_recovered.gd"
## Reuse the full-width cutter with an independent N08 survey and physical holds.
const N08_SPAN := Vector2(47.5,72.25)
const N08_PATHS := ["W6-B14","ACC-B14","ENV-T28"]
const N08_LAMPS := ["L-N08-02","L-N08-03"]

var n08_south_spans: Array[Vector2] = [N08_SPAN]
var n08_south_installed := false

func _ready() -> void:
	super._ready()
	n08_south_installed = e05_west_installed

func _e05_paving_prefix() -> String:
	return "N08South"

func _e05_span_stat() -> String:
	return "n08_south_closed_span_m"

func n08_south_center_at(s:float) -> Vector3:
	return e05_west_center_at(s)

func n08_south_right_at(s:float) -> Vector2:
	return e05_west_right_at(s)

func n08_south_surface_y(s:float,u:float) -> float:
	return e05_west_surface_y(s,u)

func _n08_span() -> Vector2:
	return N08_SPAN

func _n08_lamps() -> Array:
	return N08_LAMPS

func _e05_west_prepare() -> bool:
	e05_west_spans = n08_south_spans.duplicate()
	if e05_west_spans != [_n08_span()]:
		return false
	for row:Dictionary in load_json(TERRAIN).get("road_profiles",[]):
		if row.id=="N08":
			_e05_west_profile=row.stations_m_x_z_y
	if _e05_west_profile.size()<2:
		return false
	var traffic:=load_json(P75_TRAFFIC)
	var clear_section:=false
	var lo:=_n08_span().x-N02_CAP_M
	var hi:=_n08_span().y+N02_CAP_M
	for row:Dictionary in traffic.get("roads",[]):
		if row.road!="N08" or not is_equal_approx(float(row.width_m),2.*E05_HALF):
			continue
		for section:Dictionary in row.sections:
			if section.type=="hold" and float(section.from_m)<hi and float(section.to_m)>lo:
				return false
			if section.type!="hold" and float(section.from_m)<lo and float(section.to_m)>hi:
				clear_section=true
	var paths:=0
	var lamps:=0
	for row:Dictionary in load_json(PLAN).get("items",[]):
		if row.id in N08_PATHS:
			if not _n08_guard(row.points,float(row.width)*.5+.25):
				return false
			paths+=1
		elif row.id in _n08_lamps():
			_n08_point(Vector2(row.point[0],row.point[1]),.65)
			lamps+=1
	var crossings:=0
	for row:Dictionary in traffic.get("physical_crossing_candidates",[]):
		if row.road!="N08":
			continue
		for ends:Array in row.ends:
			if not _n08_guard(ends,6.):
				return false
		crossings+=1
	var junctions:=0
	for row:Dictionary in traffic.get("junctions",[]):
		if "N08" not in row.roads:
			continue
		_n08_point(Vector2(row.point_xz[0],row.point_xz[1]),8.)
		junctions+=1
	return clear_section and paths==3 and lamps==_n08_lamps().size() and crossings==2 and junctions==2

func _n08_point(at:Vector2,radius:float) -> void:
	var ring:=PackedVector2Array()
	for i in 96:
		ring.append(at+Vector2.from_angle(TAU*float(i)/96.)*radius)
	_e05_west_add_exclusion(ring)

func _n08_guard(points:Array,radius:float) -> bool:
	var axis:=PackedVector2Array()
	for xy:Array in points:
		axis.append(Vector2(xy[0],xy[1]))
	if axis.size()<2:
		return false
	var shapes:=Geometry2D.offset_polyline(axis,radius,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND)
	for outline:PackedVector2Array in shapes:
		_e05_west_add_exclusion(outline)
	return not shapes.is_empty()

func _n08_retriangulate_south(span:Vector2) -> bool:
	return span == N08_SPAN

func _e05_west_build(span:Vector2) -> Dictionary:
	var built := super._e05_west_build(span)
	if built.is_empty() or not _n08_retriangulate_south(span):
		return built
	# Retriangulate only the two mirrored 14 mm asphalt quads implicated by
	# the stock s60.995 coast contacts. No change to the survey, cut rings,
	# footways or holds. Leave other raster cuts and lanes untouched.
	var part: Dictionary = built.parts["Carriageway"]
	var faces: PackedVector3Array = part.faces
	var uv: PackedVector2Array = part.coords
	for i in range(0,faces.size(),6):
		if absf(minf(uv[i].x,minf(uv[i+1].x,uv[i+2].x))-61.0)>.0001:
			continue
		if absf(maxf(uv[i].x,maxf(uv[i+1].x,uv[i+2].x))-61.014)>.0001:
			continue
		var min_u := minf(uv[i].y,minf(uv[i+1].y,uv[i+2].y))
		var max_u := maxf(uv[i].y,maxf(uv[i+1].y,uv[i+2].y))
		if not ((is_equal_approx(min_u,-1.85) and is_equal_approx(max_u,-.24)) or (is_equal_approx(min_u,.24) and is_equal_approx(max_u,1.85))):
			continue
		# Same quadrilateral boundary and plane; only flip the interior diagonal.
		var old := faces.slice(i,i+6)
		var old_uv := uv.slice(i,i+6)
		var map := [0,1,5,1,4,5] if old[2]==old[4] else [0,4,2,4,1,2]
		for j in 6:
			faces[i+j]=old[map[j]]
			uv[i+j]=old_uv[map[j]]
	part.faces=faces
	part.coords=uv
	return built
