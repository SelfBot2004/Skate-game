extends "res://tests/e01_customs_join_gate.gd"
const TRIAL:="res://examples/breakwater_r74/n02_lamp12_join/N02Lamp12JoinQA.tscn"
const OUTER:="NorthServiceN02S34750"
const BATCH=preload("res://examples/breakwater_r74/road_batch/road_batch_holds.gd")

func signature(spec:Dictionary)->Dictionary:
	var v:=spec.duplicate(true)
	v.erase("body")
	return v

func run()->void:
	var sc:Node3D=load(TRIAL).instantiate()
	root.add_child(sc)
	for _i in 36:await physics_frame
	var t:=sc.get_node("R74Terrain")
	var old:=sc.get_node("N02EastRoadHolds")
	var far:=sc.get_node("RoadBatchHolds")
	check(t.lamp12_ready and t.batch_rejected.is_empty(),["joined route generated",t.batch_rejected])
	check(old.closed_ready and far.closed_ready and old.installed.size()==1 and far.installed.size()==t.road_rows.size()*2-1,
		["only inside stops removed",old.installed.size(),far.installed.size()])
	if not t.lamp12_ready:
		print("N02_LAMP12_JOIN ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors}))
		quit(1)
		return
	var max_error:=0.
	var native:=0
	for i in 138:
		var at:=lerpf(342.34,347.82,i/137.)
		for u:float in [-3.93,-3.67,-3.51,-2.8,-.063,.09,.43,2.41,3.53,3.72,3.92]:
			var p:Vector3=t._lamp12_xyz(at,u) if at<=347.50 else road_point(t,OUTER,at,u)
			var h:=ray(p+Vector3.UP*.055,p-Vector3.UP*.04)
			var owner:=String(h.collider.get_parent().name) if not h.is_empty() else ""
			var err:=absf(h.position.y-p.y) if not h.is_empty() else INF
			check(err<=.008 and (owner.begins_with("N02East") or owner.begins_with(OUTER)),["native pavement and both kerbs",at,u,owner,err])
			if not h.is_empty():
				check(ray(p+Vector3.UP*.055,p-Vector3.UP*.135,h.rid).is_empty(),["no duplicate/old feather floor",at,u])
				max_error=maxf(max_error,err)
			native+=1
	var max_seam:=0.
	for u:float in [-4.28,-3.67,-3.2,-1.82,0.045,.42,1.84,3.52,3.90,4.28]:
		var a:Vector3=t._lamp12_xyz(347.492,u);var b:=road_point(t,OUTER,347.508,u)
		var ra:=ray(a+Vector3.UP*.055,a-Vector3.UP*.05);var rb:=ray(b+Vector3.UP*.055,b-Vector3.UP*.05)
		var d:=absf(ra.position.y-rb.position.y) if not ra.is_empty() and not rb.is_empty() else INF
		check(d<.003,["16mm station fabric seam",u,d])
		max_seam=maxf(max_seam,d)
	var rays:=0
	var spec_owner:=BATCH.new()
	for cap_pair:Array in [["N02EastWestEndStop",old.installed.get("N02EastWestEndStop",{})],
		[OUTER+"EndHold",far.installed.get(OUTER+"EndHold",{})]]:
		var key:String=cap_pair[0]
		var cap:Dictionary=cap_pair[1]
		check(not cap.is_empty(),["authentic outside hold retained",key])
		if cap.is_empty():continue
		var ax:Vector2=cap.axis
		var width:float=cap.width if cap.has("width") else 12.62
		if key==OUTER+"EndHold":
			var expected:=spec_owner._cap_spec(t,t._batch_by_id[OUTER],355.25,1.,key)
			check(signature(expected)==signature(cap),"outside maintenance cap exact")
		else:
			check(is_equal_approx(float(cap.terminal),288.) and is_equal_approx(float(cap.station),288.16),
				["outside east legacy cap exact stations",cap.terminal,cap.station])
		var v:=Vector3(ax.y,0.,-ax.x)*.37
		for a:float in [-.43,-.20,0.,.20,.43]:
			var xy:Vector2=cap.xz+ax*width*a
			var p:=Vector3(xy.x,float(cap.bottom)+.62,xy.y)
			for dir:float in [-1.,1.]:
				var hit:=ray(p+v*dir,p-v*dir)
				check(not hit.is_empty() and hit.collider==cap.body,["original end stop",key,a,dir])
				rays+=1
	spec_owner.free()
	for u:float in [-3.3,-2.,0.,2.,3.3]:
		var a:Vector3=t._lamp12_xyz(344.24,u)+Vector3.UP*.65
		var b:=road_point(t,OUTER,348.23,u)+Vector3.UP*.65
		check(ray(a,b).is_empty() and ray(b,a).is_empty(),["removed inside construction stops only",u])
	var q:=OS.get_environment("N02_LAMP12_EXACT")
	if not q.is_empty():
		var rings:Dictionary={}
		for key:String in ["native_join","reprofiled_existing"]:
			var polys:Array=[]
			for c:Dictionary in (t.lamp12_bridge_cuts if key=="native_join" else t.lamp12_transition_cuts):
				var row:Array=[]
				for p:Vector3 in c.verts:row.append([p.x,p.z])
				polys.append(row)
			rings[key]=polys
		var f:=FileAccess.open(q,FileAccess.WRITE)
		check(f!=null,"exact OGR witness writable")
		if f!=null:f.store_string(JSON.stringify(rings))
	print("N02_LAMP12_JOIN ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,20),
		"new_hard_m":2.5,"continuous_hard_m":67.25,"native_floor_samples":native,"max_floor_delta_mm":max_error*1000.,
		"seam_pair_max_mm":max_seam*1000.,"outside_cap_rays":rays,"old_batch_caps_retained":far.installed.size()}))
	quit(int(not errors.is_empty()))
