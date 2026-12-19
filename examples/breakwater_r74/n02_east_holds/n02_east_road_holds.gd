extends "res://examples/breakwater_r74/p75_approach_holds/p75_approach_holds.gd"
## Shares the existing physical district screen design; does not edit old
## holds or add a link to P75 road, K3-20 or the reserved J07 junction.
const EAST_SPAN := Vector2(288.,345.)
const EAST_IDS := ["N02EastWestEndStop","N02EastEastEndStop"]
const EAST_GROUP := &"n02_east_terminal_guard"

func _install() -> void:
	if closed_ready or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var terrain:=get_parent().get_node_or_null("R74Terrain")
	if terrain==null or not terrain.has_method("n02_east_center_at") or not terrain.has_method("n02_east_right_at") or not terrain.has_method("n02_east_surface_y"):
		return
	if terrain.get("n02_east_installed") != true:
		return
	var span:Variant=terrain.get("n02_east_span")
	if not span is Vector2 or span!=EAST_SPAN:
		push_error("N02 east termination requires a surveyed strip.")
		return
	var map:Variant=JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	var reg:Variant=JSON.parse_string(FileAccess.get_file_as_string(REG))
	if not map is Dictionary or not reg is Dictionary:
		return
	var reserves:Dictionary={}
	var adjacent_route:=PackedVector2Array()
	for row:Dictionary in map.get("items",[]):
		if row.id in ["P75","P75-REAR"]:
			reserves[row.id]=_polygon(row.geometry.coordinates[0])
		elif row.id=="P75-D":
			reserves[row.id]=_road_reservation(row)
		elif row.id=="K3-20":
			adjacent_route=_polygon(row.points)
	if reserves.size()!=3 or adjacent_route.size()<2:
		return
	var crossing_count:=0
	for row:Dictionary in reg.get("physical_crossing_candidates",[]):
		if row.road=="N02":
			if float(row.chainage_m)>=span.x-1.25 and float(row.chainage_m)<=span.y+1.25:
				push_error("N02 east approach crosses an unresolved crossing register entry.")
				return
			crossing_count+=1
	if crossing_count!=4:
		return
	var specs:Array[Dictionary]=[]
	for i in 2:
		var s:=EAST_SPAN.x+INSET if i==0 else EAST_SPAN.y-INSET
		var c:Vector3=terrain.call("n02_east_center_at",s)
		var n:Vector2=terrain.call("n02_east_right_at",s)
		if not c.is_finite() or absf(n.length()-1.)>.005:
			return
		var at:=Vector2(c.x,c.z)
		var t:=Vector2(-n.y,n.x)
		var poly:=PackedVector2Array()
		for p:Vector2 in [Vector2(-HALF_CUT-.05,-DEPTH*.5),Vector2(HALF_CUT+.05,-DEPTH*.5),Vector2(HALF_CUT+.05,DEPTH*.5),Vector2(-HALF_CUT-.05,DEPTH*.5)]:
			poly.append(at+n*p.x+t*p.y)
		for key:String in reserves:
			if not Geometry2D.intersect_polygons(poly,reserves[key]).is_empty():
				push_error("N02 East screen invades " + key)
				return
		var route_margin:=INF
		for v:Vector2 in poly:
			for j in adjacent_route.size()-1:
				var nearest:=Geometry2D.get_closest_point_to_segment(v,adjacent_route[j],adjacent_route[j+1])
				route_margin=minf(route_margin,v.distance_to(nearest))
		if route_margin<2.2:
			push_error("N02 east screen invades the K3-20 route envelope.")
			return
		var bottom:=INF
		for u:float in [-6.26,-5.61,-3.65,-2.,0.,2.,3.65,5.61,6.26]:
			var h:float=terrain.call("n02_east_surface_y",s,u)
			bottom=minf(bottom,h)
		if not is_finite(bottom):
			return
		specs.append({"id":EAST_IDS[i],"xz":at,"axis":n,"station":s,"bottom":bottom-.195,"terminal":EAST_SPAN.x if i==0 else EAST_SPAN.y,"offset_sign":1. if i==0 else -1.,"inner":false,"footprint":poly,"route_margin":route_margin})
	_material(_metal,Color("#424d4e"),.50,.73)
	_material(_zinc,Color("#95a4a1"),.62,.60)
	_material(_warning,Color("#cf9a48"),.05,.71)
	_material(_dark,Color("#303b3c"),.20,.62)
	for spec:Dictionary in specs:
		_make_panel(spec)
		var body:StaticBody3D=installed[spec.id].body
		body.remove_from_group("p75_road_terminal_guard")
		body.add_to_group(EAST_GROUP)
	closed_ready=installed.size()==2
