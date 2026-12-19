extends "res://examples/breakwater_r74/network_holds/network_road_holds.gd"
## Same hardware, measured asymmetric N04 underside and expressed offset center.

func _install() -> void:
	if approved_spans.is_empty() or closed_ready or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var surface:=get_parent().get_node_or_null("R74Terrain")
	if surface==null or surface.get(native_prefix+"_installed")!=true:
		return
	for method:String in ["_center_at","_right_at","_surface_y","_cut_extent_at"]:
		if not surface.has_method(native_prefix+method):
			return
	var actual:Variant=surface.get(native_prefix+"_spans")
	if actual is Vector2:
		actual=[actual]
	if not actual is Array:
		var item:Variant=surface.get(native_prefix+"_span")
		actual=[item] if item is Vector2 else null
	if not actual is Array or actual != approved_spans:
		push_error(route + " hold needs the exact approved road spans.")
		return
	var plan:Variant=JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	var register:Variant=JSON.parse_string(FileAccess.get_file_as_string(REG))
	if not plan is Dictionary or not register is Dictionary:
		return
	var reserves:Dictionary={}
	for row:Dictionary in plan.get("items",[]):
		if row.layer in ["buildings","yards","parking","stunt_envelopes","waste"]:
			if row.has("bounds") and row.bounds.size()==4:
				var a:=Vector2(row.bounds[0],row.bounds[1])
				var b:=Vector2(row.bounds[2],row.bounds[3])
				reserves[row.id]=PackedVector2Array([a,Vector2(a.x,b.y),b,Vector2(b.x,a.y)])
			elif row.get("geometry",{}).get("type")=="Polygon":
				reserves[row.id]=_polygon(row.geometry.coordinates[0])
	for cross:Dictionary in register.get("physical_crossing_candidates",[]):
		if cross.road==route:
			var station:=float(cross.chainage_m)
			for span:Vector2 in approved_spans:
				if station>=span.x-cap_feather and station<=span.y+cap_feather:
					push_error(route + " hold includes crossing candidate " + str(cross.id))
					return
	var specs: Array[Dictionary]=[]
	for i in approved_spans.size():
		var span:=approved_spans[i]
		for j in 2:
			# Allow a small measured margin on every N04 cap. Bank-normal
			# at the end can differ across a tapered service shoulder.
			var inset:=.18
			var s:=span.x+inset if j==0 else span.y-inset
			var c:Vector3=surface.call(native_prefix+"_center_at",s)
			var n:Vector2=surface.call(native_prefix+"_right_at",s)
			if not c.is_finite() or absf(n.length()-1.)>.005:
				return
			var lo:float=-float(surface.call("n04_cut_extent_at",s,-1.))
			var hi:float=float(surface.call("n04_cut_extent_at",s,1.))
			if lo < -6.112 or lo > -3.50 or hi < 3.50 or hi > 6.112:
				push_error("N04 unexpected shoulder or formation width.")
				return
			var offset_mid:=(lo+hi)*.5
			var xz:=Vector2(c.x,c.z)+n*offset_mid
			var front:=Vector2(-n.y,n.x)
			var half:=(hi-lo)*.5+.05
			var quad:=PackedVector2Array([xz-n*half-front*DEPTH*.5,xz+n*half-front*DEPTH*.5,xz+n*half+front*DEPTH*.5,xz-n*half+front*DEPTH*.5])
			for key:String in reserves:
				if not Geometry2D.intersect_polygons(quad,reserves[key]).is_empty():
					push_error(route+" cap intersects "+key)
					return
			var bottom:=INF
			for ratio:float in [-1.,-.85,-.60,-.30,0.,.30,.60,.85,1.]:
				var y:float=surface.call(native_prefix+"_surface_y",s,offset_mid+(hi-lo)*.5*ratio)
				bottom=minf(bottom,y)
			if not is_finite(bottom):
				return
			var id:=route+"Section%02d"%int(i+1)+("StartHold" if j==0 else "EndHold")
			specs.append({"id":id,"xz":xz,"axis":n,"station":s,"bottom":bottom-.195,"terminal":span.x if j==0 else span.y,"offset_sign":1. if j==0 else -1.,"inset_m":inset,"offset_mid":offset_mid,"formed_min_u":lo,"formed_max_u":hi,"footprint":quad,"width":half*2.0})
	_material(_metal,Color("#435354"),.51,.71)
	_material(_zinc,Color("#96a4a7"),.61,.59)
	_material(_warning,Color("#cd9c4f"),.06,.73)
	_material(_dark,Color("#303b3c"),.21,.65)
	for spec:Dictionary in specs:
		_network_panel(spec)
	closed_ready=installed.size()==2*approved_spans.size()
