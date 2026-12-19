extends "res://examples/breakwater_r74/p75_approach_holds/p75_approach_holds.gd"
## Reuse the original district isolation hardware; the new silhouettes stay
## separate from earlier N02 groups, and cannot appear without the native strip.
const E02_GROUP := &"e02_terminal_guard"
const E02_IDS := [["E02SouthOuterHold","E02SouthReserveHold"],["E02NorthReserveHold","E02NorthOuterHold"]]
const E02_SPANS := [Vector2(52.,79.),Vector2(96.,145.)]
const E02_CAP_FEATHER := 1.25

func _install() -> void:
	if closed_ready or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var terrain:=get_parent().get_node_or_null("R74Terrain")
	if terrain==null or not terrain.has_method("e02_center_at") or not terrain.has_method("e02_right_at") or not terrain.has_method("e02_surface_y") or terrain.get("e02_installed")!=true:
		return
	var visible_spans:Variant=terrain.get("e02_spans")
	if not visible_spans is Array or visible_spans.size()!=E02_SPANS.size():
		return
	for i in E02_SPANS.size():
		if visible_spans[i]!=E02_SPANS[i] or visible_spans[i].x<49.063+E02_CAP_FEATHER or visible_spans[i].y>153.68-E02_CAP_FEATHER:
			push_error("E02 closure would expose a held junction section.")
			return
	if not is_equal_approx(terrain.n02_cut_half_m,HALF_CUT):
		push_error("E02 closure would not fit changed road assembly.")
		return
	var plan:Variant=JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	var register:Variant=JSON.parse_string(FileAccess.get_file_as_string(REG))
	if not plan is Dictionary or not register is Dictionary:
		return
	var reserves:Dictionary={}
	for row:Dictionary in plan.get("items",[]):
		if row.layer in ["buildings","yards","parking","stunt_envelopes"] or row.id=="WST15":
			if row.has("bounds") and row.bounds.size()==4:
				var a:=Vector2(row.bounds[0],row.bounds[1])
				var b:=Vector2(row.bounds[2],row.bounds[3])
				reserves[row.id]=PackedVector2Array([a,Vector2(a.x,b.y),b,Vector2(b.x,a.y)])
			elif row.get("geometry",{}).get("type")=="Polygon":
				reserves[row.id]=_polygon(row.geometry.coordinates[0])
		elif row.id=="ACC-B22":
			reserves[row.id]=_road_reservation(row)
	var retained_crossings:=0
	for crossing:Dictionary in register.get("physical_crossing_candidates",[]):
		if crossing.road=="E02":
			retained_crossings+=1
			for span:Vector2 in E02_SPANS:
				if float(crossing.chainage_m)>=span.x-E02_CAP_FEATHER and float(crossing.chainage_m)<=span.y+E02_CAP_FEATHER:
					push_error("E02 closure footprint contains a reserved crossing.")
					return
	if retained_crossings!=2 or not reserves.has("ACC-B22") or not reserves.has("WST15"):
		return
	var specs:Array[Dictionary]=[]
	for group_id in E02_SPANS.size():
		var actual_span:Vector2=E02_SPANS[group_id]
		for i in 2:
			var s:=actual_span.x+INSET if i==0 else actual_span.y-INSET
			var c:Vector3=terrain.call("e02_center_at",s)
			var n:Vector2=terrain.call("e02_right_at",s)
			if not c.is_finite() or absf(n.length()-1.)>.005:
				return
			var xz:=Vector2(c.x,c.z)
			var t:=Vector2(-n.y,n.x)
			var poly:=PackedVector2Array()
			for p:Vector2 in [Vector2(-HALF_CUT-.05,-DEPTH*.5),Vector2(HALF_CUT+.05,-DEPTH*.5),Vector2(HALF_CUT+.05,DEPTH*.5),Vector2(-HALF_CUT-.05,DEPTH*.5)]:
				poly.append(xz+n*p.x+t*p.y)
			for id:String in reserves:
				if not Geometry2D.intersect_polygons(poly,reserves[id]).is_empty():
					push_error("E02 screen invades " + id)
					return
			var bottom:=INF
			for u:float in [-6.26,-5.61,-3.65,-2.,0.,2.,3.65,5.61,6.26]:
				var y:float=terrain.call("e02_surface_y",s,u)
				bottom=minf(bottom,y)
			if not is_finite(bottom):
				return
			specs.append({"id":E02_IDS[group_id][i],"xz":xz,"axis":n,"station":s,"bottom":bottom-.195,"terminal":actual_span.x if i==0 else actual_span.y,"offset_sign":1. if i==0 else -1.,"inner":false,"footprint":poly})
	_material(_metal,Color("#465657"),.50,.73)
	_material(_zinc,Color("#94a4a7"),.62,.60)
	_material(_warning,Color("#d0a457"),.05,.71)
	_material(_dark,Color("#303b3d"),.20,.62)
	for spec:Dictionary in specs:
		_make_panel(spec)
		var panel:StaticBody3D=installed[spec.id].body
		for child:Node in panel.get_children():
			if child is Label3D:
				child.text="E02 • CLOSED FOR WORKS"
		panel.remove_from_group("p75_road_terminal_guard")
		panel.add_to_group(E02_GROUP)
	closed_ready=installed.size()==4
