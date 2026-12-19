extends "res://examples/breakwater_r74/terrain/closed_asymmetric_road_terrain.gd"
## Full roadway plus west walk. No connection to the basin skate strip or workshop.
const N04_ACCESS := "res://docs/breakwater-docks/R7.1/R7_3_Whole_Map_Corrections.json"
var n04_spans: Array[Vector2] = [Vector2(17,26),Vector2(35,65),Vector2(76,110),Vector2(139,165)]
var n04_installed := false

func _ready() -> void:
	super._ready()
	n04_installed = _basin_road_installed
	if n04_installed: stats["n04_closed_span_m"] = stats["extra_basin_road_span_m"]

func n04_center_at(s:float)->Vector3:
	return basin_road_center_at(s)

func n04_right_at(s:float)->Vector2:
	return basin_road_right_at(s)

func n04_surface_y(s:float,u:float)->float:
	return basin_road_y_at(s,u)

func n04_pave_extent_at(s:float,side:float)->float:
	return _basin_pave(s,side)

func n04_cut_extent_at(s:float,side:float)->float:
	return _basin_cut(s,side)

func _basin_pave(s:float,side:float)->float:
	if side<0.0 and s>30.0 and s<125.0: return 3.76
	return super._basin_pave(s,side)

func _basin_cut(s:float,side:float)->float:
	if side<0.0 and s>30.0 and s<125.0: return 3.91
	if side>0.0 and s>=74. and s<=111.5:
		# The retained WST05 enclosure remains off the formation; shorten only the blending shoulder.
		var weight := smoothstep(76.,79.,s)*(1.-smoothstep(93.,97.,s))
		return lerpf(6.11,5.71,weight)
	return super._basin_cut(s,side)

func _basin_road_configuration()->Dictionary:
	return {"id":"N04","width":7.0,"spans":n04_spans,"length":179.865,
		"prefixes":["N04Arm1","N04Arm2","N04Arm3","N04Arm4"],
		"junctions":["J05","J08"],"crossings":["PC20","PC26","PC30"],
		"reservations":["N02","N03","Y04","Y05","WST05","K3-19","K3-24","W3-06",
			"ENV-T29","ENV-T31","ENV-T47","ENV-T49","ENV-FT14"],
		"hold_count":4}

func _basin_external_reservations() -> bool:
	var document := load_json(N04_ACCESS)
	for key in document:
		if not document[key] is Array: continue
		for row in document[key]:
			if not row is Dictionary or row.get("id") != "VA-Y04" or row.get("road") != "N04":
				continue
			if row.get("width") != 6 or row.get("points",[]).size()!=2:
				return false
			var points := PackedVector2Array()
			for p: Array in row.points: points.append(Vector2(p[0],p[1]))
			for band: PackedVector2Array in Geometry2D.offset_polyline(points,3.,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND):
				_basin_add_exclusion(band)
				return true
	return false
