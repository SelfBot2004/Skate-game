extends "res://tests/e01_customs_join_gate.gd"
const TRIAL := "res://examples/breakwater_r74/n02_early_join/N02EarlyJoinQA.tscn"
const WEST := "ReserveN02Lower"
const EAST := "NorthN02S01975"
const HOLDER=preload("res://examples/breakwater_r74/road_batch/road_batch_holds.gd")

func signature(spec:Dictionary)->Dictionary:
	var value:=spec.duplicate(true)
	value.erase("body")
	return value

func run() -> void:
	var s:Node3D=load(TRIAL).instantiate()
	root.add_child(s)
	for _i in 36:await physics_frame
	var t:=s.get_node("R74Terrain")
	var closed:=s.get_node("RoadBatchHolds")
	check(t.early_ready and t.batch_rejected.is_empty(),["bridge installed",t.batch_rejected])
	check(closed.closed_ready and closed.installed.size()==t.road_rows.size()*2-2,["only internal caps replaced",closed.installed.size()])
	if not t.early_ready:
		print("N02_EARLY_JOIN ",JSON.stringify({"checks":checks,"failures":errors,"failure_count":errors.size()}))
		quit(1)
		return
	var bridge_samples:=0
	var max_error:=0.
	for k in 96:
		var x:=lerpf(16.53,19.97,k/95.)
		for u:float in [-3.54,-2.88,-.15,.012,.42,2.67,3.52,3.75,-3.75]:
			var p:Vector3=road_point(t,WEST,x,u) if x<16.75 else (
				road_point(t,EAST,x,u) if x>19.75 else t.bridge_point(x,u))
			var hit:=ray(p+Vector3.UP*.065,p-Vector3.UP*.035)
			var who:=String(hit.collider.get_parent().name) if not hit.is_empty() else ""
			var d:=absf(hit.position.y-p.y) if not hit.is_empty() else INF
			check((who.begins_with(WEST) or who.begins_with(EAST)) and d<=.008,["native tie surfaces",x,u,d,who])
			if is_finite(d):max_error=maxf(max_error,d)
			if not hit.is_empty():
				var lower:=ray(p+Vector3.UP*.065,p-Vector3.UP*.13,hit.rid)
				check(lower.is_empty(),["no double floor or inward feather",x,u])
			bridge_samples+=1
	var rays:=0
	var helper:=HOLDER.new()
	for entry:Array in [[WEST,"StartHold",9.75,-1.],[EAST,"EndHold",72.25,1.]]:
		var cap:Dictionary=closed.installed.get(entry[0]+entry[1],{})
		var old:Dictionary=helper._cap_spec(t,t._batch_by_id[entry[0]],entry[2],entry[3],entry[0]+entry[1])
		check(not cap.is_empty() and signature(cap)==signature(old),["exact original outside panel",entry[0]])
		if cap.is_empty():continue
		var ax:Vector2=cap.axis
		var heading:=Vector3(ax.y,0.,-ax.x)*.40
		for q:float in [-.43,-.22,0.,.22,.43]:
			var pt:Vector2=cap.xz+ax*q*float(cap.width)
			var p:=Vector3(pt.x,float(cap.bottom)+.61,pt.y)
			for sign_dir:float in [-1.,1.]:
				var h:=ray(p+heading*sign_dir,p-heading*sign_dir)
				check(not h.is_empty() and h.collider==cap.body,["original end panel stop",entry[0],q,sign_dir])
				rays+=1
	helper.free()
	for u:float in [-3.3,-2.,0.,2.,3.3]:
		var a:Vector3=road_point(t,WEST,16.10,u)+Vector3.UP*.62
		var b:Vector3=road_point(t,EAST,20.35,u)+Vector3.UP*.62
		check(ray(a,b).is_empty() and ray(b,a).is_empty(),["no leftover inside construction panel",u])
	var exported:Array=[]
	for cut:Dictionary in t.bridge_cuts:
		var poly:Array=[]
		for v:Vector3 in cut.verts:poly.append([v.x,v.z])
		exported.append(poly)
	var path:=OS.get_environment("N02_EARLY_EXACT")
	if not path.is_empty():
		var file:=FileAccess.open(path,FileAccess.WRITE)
		check(file!=null,"exact bridge footprint written")
		if file!=null:file.store_string(JSON.stringify(exported))
	print("N02_EARLY_JOIN ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,20),
		"new_hard_m":3.,"continuous_hard_m":62.5,"hard_station_m":[9.75,72.25],"new_station_m":[16.75,19.75],
		"native_floor_samples":bridge_samples,"max_floor_delta_mm":max_error*1000.,"outside_cap_rays":rays,
		"interior_cap_shots":10,"new_cut_polygons":exported.size(),"all_other_caps":closed.installed.size()-2}))
	quit(int(not errors.is_empty()))
