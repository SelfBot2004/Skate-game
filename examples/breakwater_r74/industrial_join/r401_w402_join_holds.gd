extends "res://examples/breakwater_r74/network_holds/network_road_holds.gd"
## Each outer cap has the correct independently measured cross-section.
func _install() -> void:
	if closed_ready or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var t:=get_parent().get_node_or_null("R74Terrain")
	if t==null or t.get("r401_central_installed")!=true or t.r401_central_spans!=[Vector2(255.75,318.75)]:
		return
	var pending:Array[Dictionary]=[]
	for ending:bool in [false,true]:
		var s:=318.59 if ending else 255.91
		var n:Vector2=t.r401_central_right_at(s)
		if absf(n.length()-1.)>.005:return
		var base:Vector3=t.r401_central_center_at(s)
		var q:=Vector2(n.y,-n.x)*DEPTH*.5
		var no:float=t._closed_cut_half_at(s,-1.)+.05
		var yes:float=t._closed_cut_half_at(s,1.)+.05
		var xz:=Vector2(base.x,base.z)
		var bottom:=INF
		for i in 33:
			var u:=lerpf(-no,yes,float(i)/32.)
			bottom=minf(bottom,t.r401_central_surface_y(s,u))
		if not is_finite(bottom):return
		var quad:=PackedVector2Array([xz-no*n-q,xz+yes*n-q,xz+yes*n+q,xz-no*n+q])
		var id:="R401W402EndHold" if ending else "R401W402StartHold"
		pending.append({"id":id,"xz":xz+(yes-no)*.5*n,"axis":n,"station":s,"bottom":bottom-.195,
			"terminal":318.75 if ending else 255.75,"inset_m":.16,"footprint":quad,"width":yes+no})
	_material(_metal,Color("#435354"),.51,.71)
	_material(_zinc,Color("#96a4a7"),.61,.59)
	_material(_warning,Color("#cd9c4f"),.06,.73)
	_material(_dark,Color("#303b3c"),.21,.65)
	route="R401"
	native_prefix="r401_central"
	for spec:Dictionary in pending:_network_panel(spec)
	closed_ready=installed.size()==2
